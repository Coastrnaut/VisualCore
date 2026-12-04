// PrismSymphonySave — feature R03-G03-08 T-R03G0308-014, T-R03G0308-018 (agent G) (clarifications 1 … 5; research
// D1, D4, D5, D10; data-model.md §PrismSymphonySave; contract specs/r03-g03-08-persistence-privacy-and-offline-pai/
// contracts/persistence.md; plan.md §Fail-closed paths). The saved state of Prism Symphony (payload schema 2), its
// canonical bytes, its checked decode, the migration from schema 1, the game's code prefix and the per-process cache
// of the bundled catalog. The Prism twin of Ripple Clockwork's save, built on the shared `PuzzleSaveParts`,
// `StrictJSON`, `PuzzleSaveRefusal`, `KeptSolution` and guide settings form instead of a copy of Ripple's helpers.
//
// Form (clarification 1): one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain
// dictionaries: {"kept":[{"actions":[…],"level":"ps-…","moves":n},…],"level":"ps-…","play":{"aided":false,
// "indices":[…],"lastTick":n,"movesSpent":n,"status":"<canonical status text>"},"progress":{<R03-G03-07 progress
// object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `indices` are the prism settings in prism
// order; the status is `PrismStatus.canonicalText` (`playing`, `solved`, `blocked chord 2`, `blocked conflict 0 3 1 3`,
// `failed noMovesLeft`, `failed impossible`). `kept` is sorted by level id; each action is the JSON object
// `PrismSymphonyAction`'s own `Codable` gives (for example {"set":{"index":1,"prism":2,"tick":3}}). The progress is
// embedded as the object parsed from its own canonical bytes. Neither the undo history, the trace, the hint ladder's
// level nor the watching position is saved; no time, identifier or device field exists.
//
// Decode order (`decode(_:catalog:)`, strict): more than 65,536 raw bytes → `tooLarge` (before any parsing); not a
// JSON object, keys other than exactly the five → `damaged` (both through `PuzzleSaveParts.object`); `level` not a
// string → `damaged`, not a catalog id → `unknownLevel(id)`; a progress that fails `PrismProgress.decode` → `damaged`;
// a level the progress does not open → `lockedLevel(id)`; a play object whose keys are not exactly the five or whose
// values are mistyped → `damaged`; a status string that is not a canonical status text, or a play that
// `PrismSymphonyPlay.restoreCheck` finds out of range → `invalidPlay`; a status a commit there does not give →
// `statusMismatch` (clarification 2); a kept list or entry of the wrong shape → `damaged`
// (`PuzzleSaveParts.keptEntries`); settings of the wrong shape → `damaged`, a wrong value → `badSettings`
// (`PuzzleSaveParts.settings`); then the kept screening (`PuzzleSaveParts.screenKept`, Ripple's order: order,
// validity, replay): an entry out of order or repeated, for a level not solved in the progress or outside the
// catalog, with 0 or more than 64 actions, negative moves or a replay that does not solve → `badSolution(id)`. A save
// of a newer schema never reaches this decode: the shared migration chain refuses it.
//
// Reconciling decode (`decodeReconciling(_:catalog:)`, used by the experience core's restore): the same checks,
// except that a well-formed kept entry failing a `badSolution` check is dropped and counted, and the survivors are
// replayed by `PrismSolutions.reconcile`, whose drops are added to the count. The level stays solved either way.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import PrismSymphonyCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Prism Symphony's refusals: "r03-g03" (save refusals `r03-g03.save.<case>`, rule refusals
/// `r03-g03.<code>`; research D4, D6).
///
/// Cost: O(1). Deterministic.
public enum PrismCodes: PuzzleCodePrefix {
    /// "r03-g03".
    public static var codePrefix: String { "r03-g03" }
}

/// Why a saved Prism Symphony state was refused: the shared taxonomy under ``PrismCodes`` (codes
/// `r03-g03.save.<case name>`, for example "r03-g03.save.statusMismatch").
public typealias PrismSaveRefusal = PuzzleSaveRefusal<PrismCodes>

/// The bundled 100-level catalog, loaded and checked once per process, and its id lookups. Internal to the scene
/// target: only the save and the experience core use it.
///
/// Cost: the first call loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum PrismCatalogCache {
    /// The result of the one load of the bundled catalog.
    private static let loaded: Result<PrismCurriculum, PrismCurriculumError> = {
        () -> Result<PrismCurriculum, PrismCurriculumError> in
        do throws(PrismCurriculumError) {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The bundled catalog of this process.
    ///
    /// - Throws: the load's `PrismCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(PrismCurriculumError) -> PrismCurriculum {
        switch loaded {
        case .success(let catalog): return catalog
        case .failure(let error): throw error
        }
    }

    /// The level id of catalog number `number`: "ps-" and the number in at least three digits (1 → "ps-001"), the
    /// shared progress rule. Cost: O(1).
    static func id(number: Int) -> String {
        PrismProgress.id(of: number)
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: PrismCurriculum) -> PrismSymphonyLevel? {
        for entry in catalog.entries where entry.level.id == id { return entry.level }
        return nil
    }
}

/// The saved state of Prism Symphony, payload schema 2 (clarification 1; see the file header for its exact form).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public struct PrismSymphonySave: Sendable, Equatable {
    /// The payload schema: 2 (schema 1 is the R03-G03-07 progress value alone).
    public static let schema: Int = 2
    /// The largest accepted payload in bytes: 65,536, checked on the raw bytes before parsing.
    public static let maxBytes: Int = 65_536
    /// The keys of the save object, exactly.
    public static let keys: Set<String> = ["kept", "level", "play", "progress", "settings"]
    /// The keys of the play object, exactly.
    static let playKeys: Set<String> = ["aided", "indices", "lastTick", "movesSpent", "status"]

    /// The open level id ("ps-001" … "ps-100").
    public let level: String
    /// The current play of the open level (prism indices, moves spent, last tick, status).
    public let play: PrismSymphonyState
    /// Whether the current play is aided (hint level 3 was reached in it; clarification 5). Saved as `play.aided`.
    public let aided: Bool
    /// The R03-G03-07 progress value.
    public let progress: PrismProgress
    /// The kept solutions, sorted by level id.
    public let kept: [PrismKeptSolution]
    /// The tutorial and clue settings.
    public let settings: GuideSettings

    /// A save of the given values; `kept` is sorted by level id. Values are not checked here (``decode(_:catalog:)``
    /// checks a stored form). Cost: O(k log k) for k kept solutions.
    public init(level: String, play: PrismSymphonyState, aided: Bool, progress: PrismProgress,
                kept: [PrismKeptSolution], settings: GuideSettings) {
        self.level = level
        self.play = play
        self.aided = aided
        self.progress = progress
        self.kept = kept.sorted { (lhs: PrismKeptSolution, rhs: PrismKeptSolution) -> Bool in lhs.level < rhs.level }
        self.settings = settings
    }

    // MARK: Encoding

    /// The canonical bytes: the save object serialised with sorted keys and no whitespace (clarification 1).
    ///
    /// Deterministic and identical on every platform. Cost: O(save size).
    public func encoded() -> Data {
        StrictJSON.canonical(jsonObject())
    }

    /// The save as a JSON object of plain values (the shape `encoded()` serialises and a migration step returns).
    func jsonObject() -> [String: Any] {
        ["kept": PuzzleSaveParts.keptList(kept), "level": level, "play": Self.playObject(play, aided: aided),
         "progress": Self.progressObject(progress), "settings": settings.jsonObject]
    }

    /// The play object: the aided flag, the prism indices, the last tick, the moves spent and the canonical status
    /// text (the level fingerprint is not stored: the level id names it).
    static func playObject(_ state: PrismSymphonyState, aided: Bool) -> [String: Any] {
        ["aided": aided, "indices": state.settings.indices, "lastTick": state.lastTick,
         "movesSpent": state.movesSpent, "status": state.status.canonicalText]
    }

    /// The progress object parsed from the progress's own canonical bytes.
    static func progressObject(_ progress: PrismProgress) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: progress.encoded(), options: [])) as? [String: Any] ?? [:]
    }

    // MARK: Decoding

    /// Decodes and checks a stored save strictly (see the file header for the order of the checks).
    ///
    /// Cost: O(save size) plus one catalog lookup per level id, one play check and one replay of at most 64 actions
    /// per kept solution. Deterministic.
    /// - Throws: `PrismSaveRefusal`; a kept solution that fails its checks refuses the whole save (`badSolution`).
    public static func decode(_ data: Data, catalog: PrismCurriculum)
        throws(PrismSaveRefusal) -> PrismSymphonySave {
        try parse(data, catalog: catalog, strict: true).save
    }

    /// Decodes and checks a stored save like ``decode(_:catalog:)``, except that kept solutions failing their checks
    /// are dropped and counted, and the survivors are replayed through `PrismSolutions.reconcile`. The experience
    /// core's restore uses this decode.
    ///
    /// Cost: as ``decode(_:catalog:)``. Deterministic.
    /// - Returns: the save and the number of kept solutions dropped.
    /// - Throws: `PrismSaveRefusal` for every refusal but `badSolution`.
    public static func decodeReconciling(_ data: Data, catalog: PrismCurriculum)
        throws(PrismSaveRefusal) -> (save: PrismSymphonySave, dropped: Int) {
        try parse(data, catalog: catalog, strict: false)
    }

    /// The shared decode of both modes.
    static func parse(_ data: Data, catalog: PrismCurriculum, strict: Bool)
        throws(PrismSaveRefusal) -> (save: PrismSymphonySave, dropped: Int) {
        let object: [String: Any] = try PuzzleSaveParts.object(data, maxBytes: maxBytes, keys: keys,
                                                               codes: PrismCodes.self)
        guard let id = object["level"] as? String else { throw .damaged }
        guard let level = PrismCatalogCache.level(id, in: catalog) else { throw .unknownLevel(id) }
        let progress: PrismProgress = try progressValue(object["progress"])
        if case .failure = progress.open(id) { throw .lockedLevel(id) }
        let played: (state: PrismSymphonyState, aided: Bool) = try playState(object["play"], level: level)
        let entries: [PrismKeptSolution] = try PuzzleSaveParts.keptEntries(object["kept"], codes: PrismCodes.self)
        let settings: GuideSettings = try PuzzleSaveParts.settings(object["settings"], codes: PrismCodes.self)
        let screened: (kept: [PrismKeptSolution], dropped: Int) = try PuzzleSaveParts.screenKept(
            entries, strict: strict, codes: PrismCodes.self,
            isValid: { (solution: PrismKeptSolution) -> Bool in
                isValid(solution, progress: progress, catalog: catalog)
            },
            verifies: { (solution: PrismKeptSolution) -> Bool in
                PrismCatalogCache.level(solution.level, in: catalog).map { (level: PrismSymphonyLevel) -> Bool in
                    PrismSolutions.verifies(solution, level: level)
                } ?? false
            },
            reconcile: { (list: [PrismKeptSolution]) -> (kept: [PrismKeptSolution], dropped: Int) in
                PrismSolutions.reconcile(list, catalog: catalog)
            })
        let save: PrismSymphonySave = PrismSymphonySave(level: id, play: played.state, aided: played.aided,
                                                        progress: progress, kept: screened.kept, settings: settings)
        return (save: save, dropped: screened.dropped)
    }

    /// Whether a kept solution passes the structural checks: a catalog level solved in `progress`, 1 … 64 actions,
    /// moves not negative.
    static func isValid(_ solution: PrismKeptSolution, progress: PrismProgress, catalog: PrismCurriculum) -> Bool {
        guard progress.solved.contains(solution.level),
              PrismCatalogCache.level(solution.level, in: catalog) != nil else { return false }
        guard (1...KeptSolutions.maxActions).contains(solution.actions.count) else { return false }
        return solution.moves >= 0
    }

    /// The progress embedded as an object, through `PrismProgress.decode`.
    static func progressValue(_ value: Any?) throws(PrismSaveRefusal) -> PrismProgress {
        guard let object = value as? [String: Any] else { throw .damaged }
        let data: Data = StrictJSON.canonical(object)
        guard !data.isEmpty, let progress = try? PrismProgress.decode(data) else { throw .damaged }
        return progress
    }

    /// The play object, rebuilt and checked through `PrismSymphonyPlay.restoreCheck` (research D3, D4). A status
    /// string that is not a canonical status text is `invalidPlay` (data-model.md §Play status text).
    static func playState(_ value: Any?, level: PrismSymphonyLevel)
        throws(PrismSaveRefusal) -> (state: PrismSymphonyState, aided: Bool) {
        guard let object = StrictJSON.object(value, keys: playKeys),
              let aided = StrictJSON.boolean(object["aided"]),
              let indices = PuzzleSaveParts.integers(object["indices"]),
              let lastTick = StrictJSON.integer(object["lastTick"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let text = object["status"] as? String else {
            throw .damaged
        }
        guard let status = PrismStatus(canonicalText: text) else { throw .invalidPlay }
        let state: PrismSymphonyState = PrismSymphonyState(
            levelFingerprint: level.fingerprint, settings: PrismSettings(indices: indices),
            movesSpent: movesSpent, lastTick: lastTick, status: status)
        switch PrismSymphonyPlay.restoreCheck(level: level, state: state) {
        case .valid: return (state: state, aided: aided)
        case .invalidPlay: throw .invalidPlay
        case .statusMismatch: throw .statusMismatch
        }
    }

    // MARK: Migration

    /// Migration step 1 → 2 (research D5, clarification 3): the R03-G03-07 progress object becomes a schema 2 save
    /// with that progress unchanged, the level `last` (or "ps-001") at its start (start settings, 0 moves, tick 0,
    /// `playing`), not aided, the standard settings (clues system, tutorial on) and no kept solutions.
    ///
    /// Cost: one progress decode and one catalog lookup (the per-process cache). Deterministic.
    /// - Throws: `PrismSaveRefusal.damaged` for an object that is not JSON, the progress's own `LevelProgressError`
    ///   when it fails `PrismProgress.decode`, the catalog's `PrismCurriculumError`, or
    ///   `PrismSaveRefusal.unknownLevel` when the level is not in the catalog.
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard JSONSerialization.isValidJSONObject(object) else { throw PrismSaveRefusal.damaged }
        let progress: PrismProgress = try PrismProgress.decode(StrictJSON.canonical(object))
        let catalog: PrismCurriculum = try PrismCatalogCache.catalog()
        let id: String = progress.last ?? PrismCatalogCache.id(number: 1)
        guard let level = PrismCatalogCache.level(id, in: catalog) else { throw PrismSaveRefusal.unknownLevel(id) }
        let save: PrismSymphonySave = PrismSymphonySave(level: id, play: PrismSymphonyPlay(level: level).state,
                                                        aided: false, progress: progress, kept: [],
                                                        settings: GuideSettings.standard)
        return save.jsonObject()
    }
}
