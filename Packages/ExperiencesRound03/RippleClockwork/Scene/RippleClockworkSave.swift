// RippleClockworkSave — feature R03-G02-08 T-R03G0208-014, T-R03G0208-018 (agent G) (FR-R03G0208-001 … 003, 006,
// 011; SC-R03G0208-001 … 003; clarifications 1 … 4, 6, 7, 9; research D5, D6; data-model.md §RippleClockworkSave;
// contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Ripple
// Clockwork (payload schema 2), its canonical bytes, its checked decode, the migration from schema 1, the game's code
// prefix and the per-process cache of the bundled catalog. The Ripple twin of Harmonic Helix's save, over the shared
// `StrictJSON`, `PuzzleSaveRefusal`, `KeptSolution` and guide settings form.
//
// Form (clarification 2): one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain
// dictionaries: {"kept":[{"actions":[…],"level":"rc-…","moves":n},…],"level":"rc-…","play":{"aided":false,
// "lastTick":n,"movesSpent":n,"ratioIndices":[…],"status":"<canonical status text>","steps":[…]},"progress":
// {<R03-G02-07 progress object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `steps` are the dial
// steps in dial order, `ratioIndices` the ratio indices in selector order; the status is its canonical text
// (`playing`, `solved`, `blocked node 0 96`, `blocked volume 215 3 1`, `failed noMovesLeft`, `failed impossible`).
// `kept` is sorted by level id; each action is the JSON object `RippleClockworkAction`'s own `Codable` gives (for
// example {"shift":{"by":1,"selector":0,"tick":3}}). The progress is embedded as the object parsed from its own
// canonical bytes, so re-serialising with sorted keys gives those bytes again. Neither the undo history, the trace,
// the hint ladder's level nor the watching position is saved (clarifications 1, 3 and 9); no time, identifier or
// device field exists.
//
// Decode order (`decode(_:catalog:)`, strict): more than 65,536 raw bytes → `tooLarge` (before any parsing); not a
// JSON object, keys other than exactly the five → `damaged`; `level` not a string → `damaged`, not a catalog id →
// `unknownLevel(id)`; a progress that fails `ClockProgress.decode` → `damaged`; a level that the progress does not
// open → `lockedLevel(id)`; a play object whose keys are not exactly the six or whose values are mistyped, or a status
// text that is not canonical → `damaged`; a play that `RippleClockworkPlay.restoreCheck` refuses → `invalidPlay` for
// a value out of range, `statusMismatch` for a status a commit there does not give (clarification 6); a kept list or
// entry of the wrong shape (keys exactly `actions`, `level`, `moves`; actions decodable) → `damaged`; a kept entry out
// of order or repeated, for a level not solved in the progress or outside the catalog, with 0 or more than 64
// actions, negative moves or a replay that does not solve → `badSolution(id)`; settings not an object with exactly
// `clues` and `tutorial` → `damaged`, a clue choice other than system, on or off or a tutorial value that is not a
// JSON boolean → `badSettings`. A save of a newer schema never reaches this decode: the shared migration chain refuses
// it.
//
// Reconciling decode (`decodeReconciling(_:catalog:)`, used by the experience core's restore, FR-R03G0208-006): the
// same checks, except that a well-formed kept entry that fails a `badSolution` check is dropped and counted instead of
// refusing the save (a later duplicate is the one dropped), and the survivors are then replayed by
// `ClockSolutions.reconcile`, whose drops are added to the count. The level stays solved either way.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import RippleClockworkCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Ripple Clockwork's refusals: "r03-g02" (save refusals `r03-g02.save.<case>`, rule refusals
/// `r03-g02.<code>`; research D1).
///
/// Cost: O(1). Deterministic.
public enum ClockCodes: PuzzleCodePrefix {
    /// "r03-g02".
    public static var codePrefix: String { "r03-g02" }
}

/// Why a saved Ripple Clockwork state was refused: the shared taxonomy under ``ClockCodes`` (codes
/// `r03-g02.save.<case name>`, for example "r03-g02.save.statusMismatch"; clarification 7).
public typealias ClockSaveRefusal = PuzzleSaveRefusal<ClockCodes>

/// The bundled 100-level catalog, loaded and checked once per process (FR-R03G0208-009), and its id lookups. Internal
/// to the scene target: only the save and the experience core use it.
///
/// Cost: the first call loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum ClockCatalogCache {
    /// The result of the one load of the bundled catalog.
    private static let loaded: Result<ClockCurriculum, ClockCurriculumError> = {
        () -> Result<ClockCurriculum, ClockCurriculumError> in
        do throws(ClockCurriculumError) {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The bundled catalog of this process.
    ///
    /// - Throws: the load's `ClockCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(ClockCurriculumError) -> ClockCurriculum {
        switch loaded {
        case .success(let catalog): return catalog
        case .failure(let error): throw error
        }
    }

    /// The level id of catalog number `number`: "rc-" and the number in at least three digits (1 → "rc-001"), the
    /// shared progress rule. Cost: O(1).
    static func id(number: Int) -> String {
        ClockProgress.id(of: number)
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: ClockCurriculum) -> RippleClockworkLevel? {
        for entry in catalog.entries where entry.level.id == id { return entry.level }
        return nil
    }
}

/// The saved state of Ripple Clockwork, payload schema 2 (FR-R03G0208-001; see the file header for its exact form).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public struct RippleClockworkSave: Sendable, Equatable {
    /// The payload schema: 2 (schema 1 is the R03-G02-07 progress value alone).
    public static let schema: Int = 2
    /// The largest accepted payload in bytes: 65,536 (FR-R03G0208-011), checked on the raw bytes before parsing.
    public static let maxBytes: Int = 65_536
    /// The keys of the save object, exactly.
    public static let keys: Set<String> = ["kept", "level", "play", "progress", "settings"]
    /// The keys of the play object, exactly.
    static let playKeys: Set<String> = ["aided", "lastTick", "movesSpent", "ratioIndices", "status", "steps"]
    /// The keys of a kept solution object, exactly.
    static let keptKeys: Set<String> = ["actions", "level", "moves"]

    /// The open level id ("rc-001" … "rc-100").
    public let level: String
    /// The current play of the open level (dial steps, ratio indices, moves spent, last tick, status).
    public let play: RippleClockworkState
    /// Whether the current play is aided (hint level 3 was reached in it; clarification 9). Saved as `play.aided`.
    public let aided: Bool
    /// The R03-G02-07 progress value.
    public let progress: ClockProgress
    /// The kept solutions, sorted by level id.
    public let kept: [ClockKeptSolution]
    /// The tutorial and clue settings.
    public let settings: GuideSettings

    /// A save of the given values; `kept` is sorted by level id. Values are not checked here (``decode(_:catalog:)``
    /// checks a stored form). Cost: O(k log k) for k kept solutions.
    public init(level: String, play: RippleClockworkState, aided: Bool, progress: ClockProgress,
                kept: [ClockKeptSolution], settings: GuideSettings) {
        self.level = level
        self.play = play
        self.aided = aided
        self.progress = progress
        self.kept = kept.sorted { (lhs: ClockKeptSolution, rhs: ClockKeptSolution) -> Bool in lhs.level < rhs.level }
        self.settings = settings
    }

    // MARK: Encoding

    /// The canonical bytes: the save object serialised with sorted keys and no whitespace (clarification 2).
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
        return ["kept": keptList, "level": level, "play": Self.playObject(play, aided: aided),
                "progress": Self.progressObject(progress), "settings": settings.jsonObject]
    }

    /// The encoder of the JSON forms of actions and statuses: sorted keys, unescaped slashes.
    static func encoder() -> JSONEncoder {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// The actions as the JSON objects their own `Codable` gives (each one's sorted-key JSON, parsed).
    static func actionObjects(_ actions: [RippleClockworkAction]) -> [Any] {
        var objects: [Any] = []
        for action in actions {
            guard let data = try? encoder().encode(action),
                  let object = try? JSONSerialization.jsonObject(with: data, options: []) else { continue }
            objects.append(object)
        }
        return objects
    }

    /// One action's canonical JSON text (sorted keys), as the digest covers it.
    static func actionText(_ action: RippleClockworkAction) -> String {
        String(decoding: (try? encoder().encode(action)) ?? Data(), as: UTF8.self)
    }

    /// The canonical text of `status`, as the status's own `Codable` writes it (for example "blocked node 0 96").
    static func statusText(_ status: ClockStatus) -> String {
        guard let data = try? encoder().encode([status]),
              let list = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String],
              let text = list.first else { return "" }
        return text
    }

    /// The status of a canonical text, or nil when `text` is not exactly the canonical text of a status (a text the
    /// status's decoder accepts but writes differently, such as "blocked node 00 96", is refused too).
    static func parsedStatus(_ text: String) -> ClockStatus? {
        guard let data = try? JSONSerialization.data(withJSONObject: [text], options: []),
              let list = try? JSONDecoder().decode([ClockStatus].self, from: data),
              let parsed = list.first, statusText(parsed) == text else { return nil }
        return parsed
    }

    /// The play object: the dial steps, the ratio indices, the moves spent, the last tick, the canonical status text
    /// and the aided flag (the level fingerprint is not stored: the level id names it).
    static func playObject(_ state: RippleClockworkState, aided: Bool) -> [String: Any] {
        ["aided": aided, "lastTick": state.lastTick, "movesSpent": state.movesSpent,
         "ratioIndices": state.settings.ratioIndices, "status": statusText(state.status),
         "steps": state.settings.dialSteps]
    }

    /// The progress object parsed from the progress's own canonical bytes.
    static func progressObject(_ progress: ClockProgress) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: progress.encoded(), options: [])) as? [String: Any] ?? [:]
    }

    // MARK: Decoding

    /// Decodes and checks a stored save strictly (see the file header for the order of the checks).
    ///
    /// Cost: O(save size) plus one catalog lookup per level id, one play check and one replay of at most 64 actions
    /// per kept solution. Deterministic.
    /// - Throws: `ClockSaveRefusal`; a kept solution that fails its checks refuses the whole save (`badSolution`).
    public static func decode(_ data: Data, catalog: ClockCurriculum)
        throws(ClockSaveRefusal) -> RippleClockworkSave {
        try parse(data, catalog: catalog, strict: true).save
    }

    /// Decodes and checks a stored save like ``decode(_:catalog:)``, except that kept solutions failing their checks
    /// are dropped and counted, and the survivors are replayed through `ClockSolutions.reconcile` (FR-R03G0208-006).
    /// The experience core's restore uses this decode.
    ///
    /// Cost: as ``decode(_:catalog:)``. Deterministic.
    /// - Returns: the save and the number of kept solutions dropped.
    /// - Throws: `ClockSaveRefusal` for every refusal but `badSolution`.
    public static func decodeReconciling(_ data: Data, catalog: ClockCurriculum)
        throws(ClockSaveRefusal) -> (save: RippleClockworkSave, dropped: Int) {
        try parse(data, catalog: catalog, strict: false)
    }

    /// The shared decode of both modes.
    static func parse(_ data: Data, catalog: ClockCurriculum, strict: Bool)
        throws(ClockSaveRefusal) -> (save: RippleClockworkSave, dropped: Int) {
        let object: [String: Any]
        switch StrictJSON.parseObject(data, maxBytes: maxBytes) {
        case .success(let parsed): object = parsed
        case .failure(.tooLarge): throw .tooLarge
        case .failure(.notObject): throw .damaged
        }
        guard Set(object.keys) == keys else { throw .damaged }
        guard let id = object["level"] as? String else { throw .damaged }
        guard let level = ClockCatalogCache.level(id, in: catalog) else { throw .unknownLevel(id) }
        let progress: ClockProgress = try progressValue(object["progress"])
        if case .failure = progress.open(id) { throw .lockedLevel(id) }
        let played: (state: RippleClockworkState, aided: Bool) = try playState(object["play"], level: level)
        let entries: [ClockKeptSolution] = try keptEntries(object["kept"])
        let settings: GuideSettings = try settingsValue(object["settings"])
        var dropped: Int = 0
        var accepted: [ClockKeptSolution] = []
        var previous: String? = nil
        for solution in entries {
            let ordered: Bool = previous.map { (last: String) -> Bool in last < solution.level } ?? true
            let valid: Bool = isValid(solution, progress: progress, catalog: catalog)
            if strict {
                // Strict decode replays each kept solution too (data model: badSolution comes from strict decode).
                let replays: Bool = ClockCatalogCache.level(solution.level, in: catalog).map {
                    (kept: RippleClockworkLevel) -> Bool in ClockSolutions.verifies(solution, level: kept)
                } ?? false
                guard ordered, valid, replays else { throw .badSolution(solution.level) }
                accepted.append(solution)
                previous = solution.level
            } else if valid && !accepted.contains(where: { (other: ClockKeptSolution) -> Bool in
                other.level == solution.level
            }) {
                accepted.append(solution)
            } else {
                dropped += 1
            }
        }
        if !strict {
            let reconciled: (kept: [ClockKeptSolution], dropped: Int) =
                ClockSolutions.reconcile(accepted, catalog: catalog)
            accepted = reconciled.kept
            dropped += reconciled.dropped
        }
        let save: RippleClockworkSave = RippleClockworkSave(level: id, play: played.state, aided: played.aided,
                                                            progress: progress, kept: accepted, settings: settings)
        return (save: save, dropped: dropped)
    }

    /// Whether a kept solution passes the structural checks: a catalog level solved in `progress`, 1 … 64 actions,
    /// moves not negative.
    static func isValid(_ solution: ClockKeptSolution, progress: ClockProgress, catalog: ClockCurriculum) -> Bool {
        guard progress.solved.contains(solution.level),
              ClockCatalogCache.level(solution.level, in: catalog) != nil else { return false }
        guard (1...KeptSolutions.maxActions).contains(solution.actions.count) else { return false }
        return solution.moves >= 0
    }

    /// The progress embedded as an object, through `ClockProgress.decode`.
    static func progressValue(_ value: Any?) throws(ClockSaveRefusal) -> ClockProgress {
        guard let object = value as? [String: Any] else { throw .damaged }
        let data: Data = StrictJSON.canonical(object)
        guard !data.isEmpty, let progress = try? ClockProgress.decode(data) else { throw .damaged }
        return progress
    }

    /// The play object, rebuilt and checked through `RippleClockworkPlay.restoreCheck` (research D4).
    static func playState(_ value: Any?, level: RippleClockworkLevel)
        throws(ClockSaveRefusal) -> (state: RippleClockworkState, aided: Bool) {
        guard let object = StrictJSON.object(value, keys: playKeys),
              let aided = StrictJSON.boolean(object["aided"]),
              let lastTick = StrictJSON.integer(object["lastTick"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let ratioIndices = integers(object["ratioIndices"]), let steps = integers(object["steps"]),
              let text = object["status"] as? String, let status = parsedStatus(text) else {
            throw .damaged
        }
        let state: RippleClockworkState = RippleClockworkState(
            levelFingerprint: level.fingerprint, settings: ClockSettings(dialSteps: steps, ratioIndices: ratioIndices),
            movesSpent: movesSpent, lastTick: lastTick, status: status)
        switch RippleClockworkPlay.restoreCheck(level: level, state: state) {
        case .valid: return (state: state, aided: aided)
        case .invalidPlay: throw .invalidPlay
        case .statusMismatch: throw .statusMismatch
        }
    }

    /// A JSON array of integers, or nil when it is not an array or an element is not a JSON integer.
    static func integers(_ value: Any?) -> [Int]? {
        guard let list = value as? [Any] else { return nil }
        var numbers: [Int] = []
        for raw in list {
            guard let number = StrictJSON.integer(raw) else { return nil }
            numbers.append(number)
        }
        return numbers
    }

    /// The kept list's entries, shape-checked (keys exactly `actions`, `level`, `moves`; actions decodable).
    static func keptEntries(_ value: Any?) throws(ClockSaveRefusal) -> [ClockKeptSolution] {
        guard let list = value as? [Any] else { throw .damaged }
        var entries: [ClockKeptSolution] = []
        for raw in list {
            guard let object = StrictJSON.object(raw, keys: keptKeys),
                  let level = object["level"] as? String, let moves = StrictJSON.integer(object["moves"]),
                  let rawActions = object["actions"] as? [Any] else {
                throw .damaged
            }
            let data: Data = StrictJSON.canonical(rawActions)
            guard !data.isEmpty,
                  let actions = try? JSONDecoder().decode([RippleClockworkAction].self, from: data) else {
                throw .damaged
            }
            entries.append(ClockKeptSolution(level: level, actions: actions, moves: moves))
        }
        return entries
    }

    /// The settings object through the shared form: a wrong shape is `damaged`, a wrong value `badSettings`.
    static func settingsValue(_ value: Any?) throws(ClockSaveRefusal) -> GuideSettings {
        switch GuideSettings.decode(jsonObject: value) {
        case .success(let settings): return settings
        case .failure(.shape): throw .damaged
        case .failure(.value): throw .badSettings
        }
    }

    // MARK: Migration

    /// Migration step 1 → 2 (research D6): the R03-G02-07 progress object becomes a schema 2 save with that progress
    /// unchanged, the level `last` (or "rc-001") at its start (start settings, 0 moves, tick 0, `playing`), not aided,
    /// the standard settings and no kept solutions.
    ///
    /// Cost: one progress decode and one catalog lookup (the per-process cache). Deterministic.
    /// - Throws: `ClockSaveRefusal.damaged` for an object that is not JSON, the progress's own `LevelProgressError`
    ///   when it fails `ClockProgress.decode`, the catalog's `ClockCurriculumError`, or `ClockSaveRefusal.unknownLevel`
    ///   when the level is not in the catalog.
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard JSONSerialization.isValidJSONObject(object) else { throw ClockSaveRefusal.damaged }
        let progress: ClockProgress = try ClockProgress.decode(StrictJSON.canonical(object))
        let catalog: ClockCurriculum = try ClockCatalogCache.catalog()
        let id: String = progress.last ?? ClockCatalogCache.id(number: 1)
        guard let level = ClockCatalogCache.level(id, in: catalog) else { throw ClockSaveRefusal.unknownLevel(id) }
        let save: RippleClockworkSave = RippleClockworkSave(level: id, play: RippleClockworkPlay(level: level).state,
                                                            aided: false, progress: progress, kept: [],
                                                            settings: GuideSettings.standard)
        return save.jsonObject()
    }
}
