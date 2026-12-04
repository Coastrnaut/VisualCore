// HarmonicArchipelagoSave — feature R03-G04-08 T-R03G0408-012, T-R03G0408-016 (agent F) (clarifications 1 … 5;
// research D1, D3, D4, D5, D10; data-model.md §HarmonicArchipelagoSave; contract specs/r03-g04-08-persistence-
// privacy-and-offline-pai/contracts/persistence.md; plan.md §Fail-closed paths). The saved state of Harmonic
// Archipelago (payload schema 2), its canonical bytes, its checked decode, the migration from schema 1, the game's code
// prefix and the per-process cache of the bundled catalog. The Archipelago twin of Prism Symphony's save, built on the
// shared `PuzzleSaveParts` (envelope, progress object and value, kept list, entries, structural check and screening,
// settings), `StrictJSON`, `PuzzleSaveRefusal`, `KeptSolution` and guide settings form instead of a copy of Prism's
// helpers.
//
// Form (clarification 1): one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain
// dictionaries: {"kept":[{"actions":[…],"level":"ha-…","moves":n},…],"level":"ha-…","play":{"aided":false,
// "lastTick":n,"modes":[…],"movesSpent":n,"status":"<canonical status text>","steps":[…]},"progress":{<R03-G04-07
// progress object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `modes` are the islands' mode
// indices and `steps` their phase steps, both in island order (the play's own `ArchipelagoSettings` split); the status
// is `ArchipelagoStatus.canonicalText` (`playing`, `solved`, `blocked missedStone 1 2`, `blocked touchedVolume 0 1`,
// `blocked crossing 0 2`, `failed noMovesLeft`, `failed impossible`). `kept` is sorted by level id; each action is the
// JSON object `HarmonicArchipelagoAction`'s own `Codable` gives (for example {"setPhase":{"island":1,"step":3,
// "tick":2}}). The progress is embedded as the object parsed from its own canonical bytes
// (`PuzzleSaveParts.progressObject`). Neither the undo history, the trace, the hint ladder's level, the watching
// position, the membrane tick, the camera nor the selection is saved; no time, identifier or device field exists.
//
// Decode order (`decode(_:catalog:)`, strict; research D4): more than 65,536 raw bytes → `tooLarge` (before any
// parsing); not a JSON object, keys other than exactly the five → `damaged` (both through `PuzzleSaveParts.object`);
// `level` not a string → `damaged`, not a catalog id → `unknownLevel(id)`; a progress that fails
// `ArchipelagoProgress.decode` → `damaged` (`PuzzleSaveParts.progressValue`); a level the progress does not open →
// `lockedLevel(id)`; a play object whose keys are not exactly the six or whose values are mistyped (a status that is
// not a string included) → `damaged`; a status string that is not a canonical status text, or a play that
// `HarmonicArchipelagoPlay.restoreCheck` finds out of range (fingerprint, one mode and one step per island in range,
// a fixed control at 0, moves within the budget, tick not negative) → `invalidPlay`; a status a commit there does not
// give → `statusMismatch` (clarification 2); a kept list or entry of the wrong shape → `damaged`
// (`PuzzleSaveParts.keptEntries`); settings of the wrong shape → `damaged`, a wrong value → `badSettings`
// (`PuzzleSaveParts.settings`); then the kept screening (`PuzzleSaveParts.screenKept`, Prism's order: order,
// validity, replay): an entry out of order or repeated, for a level not solved in the progress or outside the
// catalog, with 0 or more than 64 actions, negative moves (`PuzzleSaveParts.keptIsValid`) or a replay that does not
// solve (`ArchipelagoSolutions.verifies`) → `badSolution(id)`. A save of a newer schema never reaches this decode: the
// shared migration chain refuses it.
//
// Reconciling decode (`decodeReconciling(_:catalog:)`, used by the experience core's restore): the same checks,
// except that a well-formed kept entry failing a `badSolution` check is dropped and counted, and the survivors are
// replayed by `ArchipelagoSolutions.reconcile`, whose drops are added to the count. The level stays solved either way.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import HarmonicArchipelagoCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Harmonic Archipelago's refusals: "r03-g04" (save refusals `r03-g04.save.<case>`, rule refusals
/// `r03-g04.<code>`; research D4, D6).
///
/// Cost: O(1). Deterministic.
public enum ArchipelagoCodes: PuzzleCodePrefix {
    /// "r03-g04".
    public static var codePrefix: String { "r03-g04" }
}

/// Why a saved Harmonic Archipelago state was refused: the shared taxonomy under ``ArchipelagoCodes`` (codes
/// `r03-g04.save.<case name>`, for example "r03-g04.save.statusMismatch").
public typealias ArchipelagoSaveRefusal = PuzzleSaveRefusal<ArchipelagoCodes>

/// The bundled 100-level catalog, loaded and checked once per process, and its id lookups. Internal to the scene
/// target: only the save and the experience core use it.
///
/// Cost: the first call loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum ArchipelagoCatalogCache {
    /// The result of the one load of the bundled catalog.
    private static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = {
        () -> Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> in
        do throws(ArchipelagoCurriculumError) {
            return .success(try ArchipelagoCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The bundled catalog of this process.
    ///
    /// Cost: O(1) after the first call. Deterministic.
    /// - Throws: the load's `ArchipelagoCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculum {
        switch loaded {
        case .success(let catalog): return catalog
        case .failure(let error): throw error
        }
    }

    /// The level id of catalog number `number`: "ha-" and the number in at least three digits (1 → "ha-001"), the
    /// shared progress rule. Cost: O(1).
    static func id(number: Int) -> String {
        ArchipelagoProgress.id(of: number)
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: ArchipelagoCurriculum) -> HarmonicArchipelagoLevel? {
        for entry in catalog.entries where entry.level.id == id { return entry.level }
        return nil
    }
}

/// The saved state of Harmonic Archipelago, payload schema 2 (clarification 1; see the file header for its exact
/// form).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public struct HarmonicArchipelagoSave: Sendable, Equatable {
    /// The payload schema: 2 (schema 1 is the R03-G04-07 progress value alone).
    public static let schema: Int = 2
    /// The largest accepted payload in bytes: 65,536, checked on the raw bytes before parsing.
    public static let maxBytes: Int = 65_536
    /// The keys of the save object, exactly.
    public static let keys: Set<String> = ["kept", "level", "play", "progress", "settings"]
    /// The keys of the play object, exactly.
    static let playKeys: Set<String> = ["aided", "lastTick", "modes", "movesSpent", "status", "steps"]

    /// The open level id ("ha-001" … "ha-100").
    public let level: String
    /// The current play of the open level (mode indices, phase steps, moves spent, last tick, status).
    public let play: HarmonicArchipelagoState
    /// Whether the current play is aided (hint level 3 was reached in it; clarification 5). Saved as `play.aided`.
    public let aided: Bool
    /// The R03-G04-07 progress value.
    public let progress: ArchipelagoProgress
    /// The kept solutions, sorted by level id.
    public let kept: [ArchipelagoKeptSolution]
    /// The tutorial and clue settings.
    public let settings: GuideSettings

    /// A save of the given values; `kept` is sorted by level id. Values are not checked here (``decode(_:catalog:)``
    /// checks a stored form). Cost: O(k log k) for k kept solutions.
    public init(level: String, play: HarmonicArchipelagoState, aided: Bool, progress: ArchipelagoProgress,
                kept: [ArchipelagoKeptSolution], settings: GuideSettings) {
        self.level = level
        self.play = play
        self.aided = aided
        self.progress = progress
        self.kept = kept.sorted { (lhs: ArchipelagoKeptSolution, rhs: ArchipelagoKeptSolution) -> Bool in
            lhs.level < rhs.level
        }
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
    /// Cost: O(save size).
    func jsonObject() -> [String: Any] {
        ["kept": PuzzleSaveParts.keptList(kept), "level": level, "play": Self.playObject(play, aided: aided),
         "progress": PuzzleSaveParts.progressObject(progress), "settings": settings.jsonObject]
    }

    /// The play object: the aided flag, the last tick, the mode indices, the moves spent, the canonical status text
    /// and the phase steps (the level fingerprint is not stored: the level id names it). Cost: O(islands).
    static func playObject(_ state: HarmonicArchipelagoState, aided: Bool) -> [String: Any] {
        ["aided": aided, "lastTick": state.lastTick, "modes": state.settings.modes, "movesSpent": state.movesSpent,
         "status": state.status.canonicalText, "steps": state.settings.steps]
    }

    // MARK: Decoding

    /// Decodes and checks a stored save strictly (see the file header for the order of the checks).
    ///
    /// Cost: O(save size) plus one catalog lookup per level id, one play check and one replay of at most 64 actions
    /// per kept solution. Deterministic.
    /// - Throws: `ArchipelagoSaveRefusal`; a kept solution that fails its checks refuses the whole save
    ///   (`badSolution`).
    public static func decode(_ data: Data, catalog: ArchipelagoCurriculum)
        throws(ArchipelagoSaveRefusal) -> HarmonicArchipelagoSave {
        try parse(data, catalog: catalog, strict: true).save
    }

    /// Decodes and checks a stored save like ``decode(_:catalog:)``, except that kept solutions failing their checks
    /// are dropped and counted, and the survivors are replayed through `ArchipelagoSolutions.reconcile`. The
    /// experience core's restore uses this decode.
    ///
    /// Cost: as ``decode(_:catalog:)``. Deterministic.
    /// - Returns: the save and the number of kept solutions dropped.
    /// - Throws: `ArchipelagoSaveRefusal` for every refusal but `badSolution`.
    public static func decodeReconciling(_ data: Data, catalog: ArchipelagoCurriculum)
        throws(ArchipelagoSaveRefusal) -> (save: HarmonicArchipelagoSave, dropped: Int) {
        try parse(data, catalog: catalog, strict: false)
    }

    /// The shared decode of both modes, in research D4's order: size, object, keys, level, progress, open, play,
    /// kept entries, settings, kept screening. Cost: as ``decode(_:catalog:)``.
    static func parse(_ data: Data, catalog: ArchipelagoCurriculum, strict: Bool)
        throws(ArchipelagoSaveRefusal) -> (save: HarmonicArchipelagoSave, dropped: Int) {
        let object: [String: Any] = try PuzzleSaveParts.object(data, maxBytes: maxBytes, keys: keys,
                                                               codes: ArchipelagoCodes.self)
        guard let id = object["level"] as? String else { throw .damaged }
        guard let level = ArchipelagoCatalogCache.level(id, in: catalog) else { throw .unknownLevel(id) }
        let progress: ArchipelagoProgress = try PuzzleSaveParts.progressValue(object["progress"],
                                                                              codes: ArchipelagoCodes.self)
        if case .failure = progress.open(id) { throw .lockedLevel(id) }
        let played: (state: HarmonicArchipelagoState, aided: Bool) = try playState(object["play"], level: level)
        let entries: [ArchipelagoKeptSolution] = try PuzzleSaveParts.keptEntries(object["kept"],
                                                                                 codes: ArchipelagoCodes.self)
        let settings: GuideSettings = try PuzzleSaveParts.settings(object["settings"], codes: ArchipelagoCodes.self)
        let screened: (kept: [ArchipelagoKeptSolution], dropped: Int) = try PuzzleSaveParts.screenKept(
            entries, strict: strict, codes: ArchipelagoCodes.self,
            isValid: { (solution: ArchipelagoKeptSolution) -> Bool in
                PuzzleSaveParts.keptIsValid(solution, progress: progress, known: { (levelID: String) -> Bool in
                    ArchipelagoCatalogCache.level(levelID, in: catalog) != nil
                })
            },
            verifies: { (solution: ArchipelagoKeptSolution) -> Bool in
                ArchipelagoCatalogCache.level(solution.level, in: catalog).map {
                    (level: HarmonicArchipelagoLevel) -> Bool in
                    ArchipelagoSolutions.verifies(solution, level: level)
                } ?? false
            },
            reconcile: { (list: [ArchipelagoKeptSolution]) -> (kept: [ArchipelagoKeptSolution], dropped: Int) in
                ArchipelagoSolutions.reconcile(list, catalog: catalog)
            })
        let save: HarmonicArchipelagoSave = HarmonicArchipelagoSave(level: id, play: played.state,
                                                                    aided: played.aided, progress: progress,
                                                                    kept: screened.kept, settings: settings)
        return (save: save, dropped: screened.dropped)
    }

    /// The play object, rebuilt and checked through `HarmonicArchipelagoPlay.restoreCheck` (research D3, D4). A
    /// status that is not a string is `damaged`; a string that is not a canonical status text is `invalidPlay`
    /// (data-model.md §Play status text). Cost: O(islands) plus one commit judgement.
    static func playState(_ value: Any?, level: HarmonicArchipelagoLevel)
        throws(ArchipelagoSaveRefusal) -> (state: HarmonicArchipelagoState, aided: Bool) {
        guard let object = StrictJSON.object(value, keys: playKeys),
              let aided = StrictJSON.boolean(object["aided"]),
              let lastTick = StrictJSON.integer(object["lastTick"]),
              let modes = PuzzleSaveParts.integers(object["modes"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let text = object["status"] as? String,
              let steps = PuzzleSaveParts.integers(object["steps"]) else {
            throw .damaged
        }
        guard let status = ArchipelagoStatus(canonicalText: text) else { throw .invalidPlay }
        let state: HarmonicArchipelagoState = HarmonicArchipelagoState(
            levelFingerprint: level.fingerprint, settings: ArchipelagoSettings(modes: modes, steps: steps),
            movesSpent: movesSpent, lastTick: lastTick, status: status)
        switch HarmonicArchipelagoPlay.restoreCheck(level: level, state: state) {
        case .valid: return (state: state, aided: aided)
        case .invalidPlay: throw .invalidPlay
        case .statusMismatch: throw .statusMismatch
        }
    }

    // MARK: Migration

    /// Migration step 1 → 2 (research D5, clarification 3): the R03-G04-07 progress object becomes a schema 2 save
    /// with that progress unchanged, the level `last` (or "ha-001") at its start (start settings, 0 moves, tick 0,
    /// `playing`), not aided, the standard settings (clues system, tutorial on) and no kept solutions.
    ///
    /// Cost: one progress decode and one catalog lookup (the per-process cache). Deterministic.
    /// - Throws: `ArchipelagoSaveRefusal.damaged` for an object that is not JSON, the progress's own
    ///   `LevelProgressError` when it fails `ArchipelagoProgress.decode`, the catalog's `ArchipelagoCurriculumError`,
    ///   or `ArchipelagoSaveRefusal.unknownLevel` when the level is not in the catalog.
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard JSONSerialization.isValidJSONObject(object) else { throw ArchipelagoSaveRefusal.damaged }
        let progress: ArchipelagoProgress = try ArchipelagoProgress.decode(StrictJSON.canonical(object))
        let catalog: ArchipelagoCurriculum = try ArchipelagoCatalogCache.catalog()
        let id: String = progress.last ?? ArchipelagoCatalogCache.id(number: 1)
        guard let level = ArchipelagoCatalogCache.level(id, in: catalog) else {
            throw ArchipelagoSaveRefusal.unknownLevel(id)
        }
        let save: HarmonicArchipelagoSave = HarmonicArchipelagoSave(
            level: id, play: HarmonicArchipelagoPlay(level: level).state, aided: false, progress: progress,
            kept: [], settings: GuideSettings.standard)
        return save.jsonObject()
    }
}
