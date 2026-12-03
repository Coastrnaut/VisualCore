// HarmonicHelixSave — feature R03-G01-08 T-R03G0108-006, T-R03G0108-010 (agent B) (FR-R03G0108-001 … 003, 006, 011;
// SC-R03G0108-001, 002; clarifications 1 … 3; research D2 … D5; data-model.md §HelixSave; contract
// specs/r03-g01-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Harmonic Helix
// (payload schema 2), its canonical bytes, its checked decode, the migration from schema 1 and the per-process cache of
// the bundled catalog. Since R03-G02-08 (research D2, D5) the strict readers, the canonical bytes, the settings object
// and the refusal codes are the shared `StrictJSON`, `GuideSettings` form and `PuzzleSaveRefusal`; every byte and code
// is unchanged.
//
// Form (clarification 2): one JSON object, keys sorted, no whitespace, written by `JSONSerialization` from plain
// dictionaries: {"kept":[{"actions":[…],"level":"hh-…","moves":n},…],"level":"hh-…","play":{"lastTick":n,
// "movesSpent":n,"status":"<canonical status text>","steps":[…]},"progress":{<R03-G01-07 progress object>},
// "settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `kept` is sorted by level id; each action is the
// JSON object `HarmonicHelixAction`'s own `Codable` gives (for example {"turn":{"by":1,"dial":0,"tick":1}}). The
// progress is embedded as the object parsed from its own canonical bytes, so re-serialising with sorted keys gives
// those bytes again. Neither the undo history nor the watching position is saved (clarifications 1 and 3); no time,
// identifier or device field exists.
//
// Decode order (`decode(_:catalog:)`, strict): more than 65,536 raw bytes → `tooLarge` (before any parsing); not a
// JSON object, keys other than exactly the five → `damaged`; `level` not a string → `damaged`, not a catalog id →
// `unknownLevel(id)`; a progress that fails `HelixProgress.decode` → `damaged`; a level that the progress does not open
// → `lockedLevel(id)`; a play object whose keys are not exactly the four or whose values are mistyped, or a status text
// that is not canonical → `damaged`; a play that `HarmonicHelixPlay(level:restoring:)` refuses → `statusMismatch` when
// the same play with status `playing` would be accepted (everything but the status is valid), else `invalidPlay`; a
// kept list or entry of the wrong shape (keys exactly `actions`, `level`, `moves`; actions decodable) → `damaged`; a
// kept entry out of order or repeated, for a level not solved in the progress or outside the catalog, with 0 or more
// than 64 actions, negative moves or a replay that does not solve → `badSolution(id)`; settings not an object with
// exactly `clues` and `tutorial` → `damaged`, a clue choice other than system, on or off or a tutorial value that
// is not a JSON boolean → `badSettings`. A save of a newer schema never reaches this decode: the shared migration
// chain refuses it.
//
// Reconciling decode (`decodeReconciling(_:catalog:)`, used by the experience core's restore, FR-R03G0108-006): the
// same checks, except that a well-formed kept entry that fails a `badSolution` check is dropped and counted instead of
// refusing the save (a later duplicate is the one dropped), and the survivors are then replayed by
// `HelixSolutions.reconcile`, whose drops are added to the count. The level stays solved either way.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import HarmonicHelixCore
import VisualCoreExperience
import VisualCorePersistence

/// Harmonic Helix's code prefix, "r03-g01", for its save and rule codes.
///
/// Cost: O(1). Deterministic.
public enum HelixCodes: PuzzleCodePrefix {
    /// "r03-g01".
    public static let codePrefix: String = "r03-g01"
}

/// Why a saved Harmonic Helix state was refused (data-model.md §HelixSave): the shared ``PuzzleSaveRefusal`` under
/// ``HelixCodes``. Codes are `r03-g01.save.<case name>`, for example "r03-g01.save.tooLarge"; `tooLarge` is more than
/// ``HelixSave/maxBytes`` raw bytes and `invalidPlay` a dial count or step, moves spent above the budget, a negative
/// tick or another level.
public typealias HelixSaveRefusal = PuzzleSaveRefusal<HelixCodes>

/// The bundled 100-level catalog, loaded and checked once per process (FR-R03G0108-009), and its id lookups. Internal
/// to the scene target (R03-G01-08 T-026): only the save and the experience core use it.
///
/// Cost: the first call loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum HelixCatalogCache {
    /// The result of the one load of the bundled catalog.
    private static let loaded: Result<HelixCurriculum, HelixCurriculumError> = {
        () -> Result<HelixCurriculum, HelixCurriculumError> in
        do throws(HelixCurriculumError) {
            return .success(try HelixCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The bundled catalog of this process.
    ///
    /// - Throws: the load's ``HelixCurriculumError`` (a damaged bundle), the same error on every call.
    static func catalog() throws(HelixCurriculumError) -> HelixCurriculum {
        switch loaded {
        case .success(let catalog): return catalog
        case .failure(let error): throw error
        }
    }

    /// The level id of catalog number `number`: "hh-" and the number in at least three digits (1 → "hh-001").
    ///
    /// Cost: O(1).
    static func id(number: Int) -> String {
        let digits: String = String(number)
        return "hh-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: HelixCurriculum) -> HarmonicHelixLevel? {
        for entry in catalog.entries where entry.level.id == id { return entry.level }
        return nil
    }
}

/// The saved state of Harmonic Helix, payload schema 2 (FR-R03G0108-001; see the file header for its exact form).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public struct HelixSave: Sendable, Equatable {
    /// The payload schema: 2 (schema 1 is the R03-G01-07 progress value alone).
    public static let schema: Int = 2
    /// The largest accepted payload in bytes: 65,536 (FR-R03G0108-011).
    public static let maxBytes: Int = 65_536
    /// The keys of the save object, exactly.
    public static let keys: Set<String> = ["kept", "level", "play", "progress", "settings"]
    /// The keys of the play object, exactly.
    static let playKeys: Set<String> = ["lastTick", "movesSpent", "status", "steps"]
    /// The keys of a kept solution object, exactly.
    static let keptKeys: Set<String> = ["actions", "level", "moves"]

    /// The open level id ("hh-001" … "hh-100").
    public let level: String
    /// The current play of the open level (steps, moves spent, last tick, status).
    public let play: HarmonicHelixState
    /// The R03-G01-07 progress value.
    public let progress: HelixProgress
    /// The kept solutions, sorted by level id.
    public let kept: [HelixKeptSolution]
    /// The tutorial and clue settings.
    public let settings: HelixGuideSettings

    /// A save of the given values; `kept` is sorted by level id. Values are not checked here (``decode(_:catalog:)``
    /// checks a stored form). Cost: O(k log k) for k kept solutions.
    public init(level: String, play: HarmonicHelixState, progress: HelixProgress, kept: [HelixKeptSolution],
                settings: HelixGuideSettings) {
        self.level = level
        self.play = play
        self.progress = progress
        self.kept = kept.sorted { (lhs: HelixKeptSolution, rhs: HelixKeptSolution) -> Bool in lhs.level < rhs.level }
        self.settings = settings
    }

    // MARK: Encoding

    /// The canonical bytes: the save object serialised with sorted keys, unescaped slashes and no whitespace
    /// (clarification 2; ``StrictJSON/canonical(_:)``).
    ///
    /// Deterministic and identical on every platform. Cost: O(save size).
    public func encoded() -> Data {
        StrictJSON.canonical(jsonObject())
    }

    /// The save as a JSON object of plain values (the shape `encoded()` serialises and a migration step returns).
    func jsonObject() -> [String: Any] {
        var keptList: [Any] = []
        for solution in kept {
            let entry: [String: Any] = ["actions": Self.actionObjects(solution.actions), "level": solution.level,
                                        "moves": solution.moves]
            keptList.append(entry)
        }
        return ["kept": keptList, "level": level, "play": Self.playObject(play),
                "progress": Self.progressObject(progress), "settings": settings.jsonObject]
    }

    /// The encoder of the JSON forms of actions and play states: sorted keys, unescaped slashes.
    static func encoder() -> JSONEncoder {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// The actions as the JSON objects their own `Codable` gives.
    static func actionObjects(_ actions: [HarmonicHelixAction]) -> [Any] {
        guard let data = try? encoder().encode(actions),
              let array = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [Any] else { return [] }
        return array
    }

    /// One action's canonical JSON text (sorted keys), as the digest covers it.
    static func actionText(_ action: HarmonicHelixAction) -> String {
        String(decoding: (try? encoder().encode(action)) ?? Data(), as: UTF8.self)
    }

    /// The play object: the state's own `Codable` form without the level fingerprint (the level id names it).
    static func playObject(_ state: HarmonicHelixState) -> [String: Any] {
        guard let data = try? encoder().encode(state),
              let object = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any] else {
            return [:]
        }
        return object.filter { playKeys.contains($0.key) }
    }

    /// The progress object parsed from the progress's own canonical bytes.
    static func progressObject(_ progress: HelixProgress) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: progress.encoded(), options: [])) as? [String: Any] ?? [:]
    }

    // MARK: Decoding

    /// Decodes and checks a stored save strictly (see the file header for the order of the checks).
    ///
    /// Cost: O(save size) plus one catalog lookup per level id and one play check. Deterministic.
    /// - Throws: ``HelixSaveRefusal``; a kept solution that fails its checks refuses the whole save
    ///   (``HelixSaveRefusal/badSolution(_:)``).
    public static func decode(_ data: Data, catalog: HelixCurriculum) throws(HelixSaveRefusal) -> HelixSave {
        try parse(data, catalog: catalog, strict: true).save
    }

    /// Decodes and checks a stored save like ``decode(_:catalog:)``, except that kept solutions failing their checks
    /// are dropped and counted, and the survivors are replayed through `HelixSolutions.reconcile` (FR-R03G0108-006).
    /// The experience core's restore uses this decode.
    ///
    /// Cost: as ``decode(_:catalog:)`` plus one replay of at most 64 actions per kept solution. Deterministic.
    /// - Returns: the save and the number of kept solutions dropped.
    /// - Throws: ``HelixSaveRefusal`` for every refusal but ``HelixSaveRefusal/badSolution(_:)``.
    public static func decodeReconciling(_ data: Data, catalog: HelixCurriculum)
        throws(HelixSaveRefusal) -> (save: HelixSave, dropped: Int) {
        try parse(data, catalog: catalog, strict: false)
    }

    /// The shared decode of both modes.
    static func parse(_ data: Data, catalog: HelixCurriculum, strict: Bool)
        throws(HelixSaveRefusal) -> (save: HelixSave, dropped: Int) {
        let parsed: [String: Any]
        switch StrictJSON.parseObject(data, maxBytes: maxBytes) {
        case .success(let value): parsed = value
        case .failure(.tooLarge): throw .tooLarge
        case .failure(.notObject): throw .damaged
        }
        guard let object = StrictJSON.object(parsed, keys: keys) else { throw .damaged }
        guard let id = object["level"] as? String else { throw .damaged }
        guard let level = HelixCatalogCache.level(id, in: catalog) else { throw .unknownLevel(id) }
        let progress: HelixProgress = try progressValue(object["progress"])
        if case .failure = progress.open(id) { throw .lockedLevel(id) }
        let play: HarmonicHelixState = try playState(object["play"], level: level)
        let entries: [HelixKeptSolution] = try keptEntries(object["kept"])
        let settings: HelixGuideSettings = try settingsValue(object["settings"])
        var dropped: Int = 0
        var accepted: [HelixKeptSolution] = []
        var previous: String? = nil
        for solution in entries {
            let ordered: Bool = previous.map { (last: String) -> Bool in last < solution.level } ?? true
            let valid: Bool = isValid(solution, progress: progress, catalog: catalog)
            if strict {
                // Strict decode replays each kept solution too (data model: badSolution comes from strict decode).
                let replays: Bool = HelixCatalogCache.level(solution.level, in: catalog).map {
                    (kept: HarmonicHelixLevel) -> Bool in HelixSolutions.verifies(solution, level: kept)
                } ?? false
                guard ordered, valid, replays else { throw .badSolution(solution.level) }
                accepted.append(solution)
                previous = solution.level
            } else if valid && !accepted.contains(where: { (other: HelixKeptSolution) -> Bool in
                other.level == solution.level
            }) {
                accepted.append(solution)
            } else {
                dropped += 1
            }
        }
        if !strict {
            let reconciled: (kept: [HelixKeptSolution], dropped: Int) =
                HelixSolutions.reconcile(accepted, catalog: catalog)
            accepted = reconciled.kept
            dropped += reconciled.dropped
        }
        let save: HelixSave = HelixSave(level: id, play: play, progress: progress, kept: accepted,
                                        settings: settings)
        return (save: save, dropped: dropped)
    }

    /// Whether a kept solution passes the structural checks: a catalog level solved in `progress`, 1 … 64 actions,
    /// moves not negative.
    static func isValid(_ solution: HelixKeptSolution, progress: HelixProgress, catalog: HelixCurriculum) -> Bool {
        guard progress.solved.contains(solution.level),
              HelixCatalogCache.level(solution.level, in: catalog) != nil else { return false }
        guard (1...HelixSolutions.maxActions).contains(solution.actions.count) else { return false }
        return solution.moves >= 0
    }

    /// The progress embedded as an object, through `HelixProgress.decode`. Re-serialised with sorted keys only (not
    /// ``StrictJSON/canonical(_:)``): the progress decode checks the byte count, which an escaped slash changes.
    static func progressValue(_ value: Any?) throws(HelixSaveRefusal) -> HelixProgress {
        guard let object = value as? [String: Any], JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              let progress = try? HelixProgress.decode(data) else { throw .damaged }
        return progress
    }

    /// The play object, rebuilt and checked through `HarmonicHelixPlay(level:restoring:)` (research D2).
    static func playState(_ value: Any?, level: HarmonicHelixLevel) throws(HelixSaveRefusal) -> HarmonicHelixState {
        guard let object = StrictJSON.object(value, keys: playKeys),
              let lastTick = StrictJSON.integer(object["lastTick"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let status = object["status"] as? String, let rawSteps = object["steps"] as? [Any] else {
            throw .damaged
        }
        var steps: [Int] = []
        for raw in rawSteps {
            guard let step = StrictJSON.integer(raw) else { throw .damaged }
            steps.append(step)
        }
        guard let state = makeState(level: level, steps: steps, movesSpent: movesSpent, lastTick: lastTick,
                                    status: status) else { throw .damaged }
        if HarmonicHelixPlay(level: level, restoring: state) != nil { return state }
        if let playing = makeState(level: level, steps: steps, movesSpent: movesSpent, lastTick: lastTick,
                                   status: "playing"),
           HarmonicHelixPlay(level: level, restoring: playing) != nil {
            throw .statusMismatch
        }
        throw .invalidPlay
    }

    /// A play state of the given values through the state's own decoder (its memberwise initializer is not public),
    /// or nil when the status text is not canonical. The intermediate bytes are only decoded again, so the canonical
    /// form serves (an empty result for an invalid object fails the decode).
    static func makeState(level: HarmonicHelixLevel, steps: [Int], movesSpent: Int, lastTick: Int,
                          status: String) -> HarmonicHelixState? {
        let object: [String: Any] = ["lastTick": lastTick, "levelFingerprint": level.fingerprint,
                                     "movesSpent": movesSpent, "status": status, "steps": steps]
        return try? JSONDecoder().decode(HarmonicHelixState.self, from: StrictJSON.canonical(object))
    }

    /// The kept list's entries, shape-checked (keys exactly `actions`, `level`, `moves`; actions decodable). The
    /// actions' intermediate bytes are only decoded again, so the canonical form serves.
    static func keptEntries(_ value: Any?) throws(HelixSaveRefusal) -> [HelixKeptSolution] {
        guard let list = value as? [Any] else { throw .damaged }
        var entries: [HelixKeptSolution] = []
        for raw in list {
            guard let object = StrictJSON.object(raw, keys: keptKeys),
                  let level = object["level"] as? String, let moves = StrictJSON.integer(object["moves"]),
                  let rawActions = object["actions"] as? [Any],
                  let actions = try? JSONDecoder().decode([HarmonicHelixAction].self,
                                                          from: StrictJSON.canonical(rawActions)) else {
                throw .damaged
            }
            entries.append(HelixKeptSolution(level: level, actions: actions, moves: moves))
        }
        return entries
    }

    /// The settings object: exactly `clues` (system, on or off) and `tutorial` (a JSON boolean), through
    /// ``GuideSettings/decode(jsonObject:)``: a wrong shape is `damaged`, a wrong value `badSettings`.
    static func settingsValue(_ value: Any?) throws(HelixSaveRefusal) -> HelixGuideSettings {
        switch HelixGuideSettings.decode(jsonObject: value) {
        case .success(let settings): return settings
        case .failure(.shape): throw .damaged
        case .failure(.value): throw .badSettings
        }
    }

    // MARK: Migration

    /// Migration step 1 → 2 (research D4): the R03-G01-07 progress object becomes a schema 2 save with that progress
    /// unchanged, the level `last` (or "hh-001") at its start (tick 0), the standard settings and no kept solutions.
    ///
    /// Cost: one progress decode and one catalog lookup (the per-process cache). Deterministic.
    /// - Throws: ``HelixSaveRefusal/damaged`` for an object that is not JSON, the progress's own
    ///   `HelixProgressError` when it fails `HelixProgress.decode`, the catalog's `HelixCurriculumError`, or
    ///   ``HelixSaveRefusal/unknownLevel(_:)`` when the level is not in the catalog.
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard JSONSerialization.isValidJSONObject(object) else { throw HelixSaveRefusal.damaged }
        let data: Data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        let progress: HelixProgress = try HelixProgress.decode(data)
        let catalog: HelixCurriculum = try HelixCatalogCache.catalog()
        let id: String = progress.last ?? HelixCatalogCache.id(number: 1)
        guard let level = HelixCatalogCache.level(id, in: catalog) else { throw HelixSaveRefusal.unknownLevel(id) }
        let save: HelixSave = HelixSave(level: id, play: HarmonicHelixPlay(level: level).state, progress: progress,
                                        kept: [], settings: HelixGuideSettings.standard)
        return save.jsonObject()
    }
}
