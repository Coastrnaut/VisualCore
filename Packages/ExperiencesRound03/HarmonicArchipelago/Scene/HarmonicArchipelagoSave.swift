// HarmonicArchipelagoSave — feature R03-G04-08 T-R03G0408-012, T-R03G0408-016 (agent F), T-R03G0408-030
// (convergence) (clarifications 1 … 5; research D1, D3, D4, D5, D10; data-model.md §HarmonicArchipelagoSave;
// contract specs/r03-g04-08-persistence-privacy-and-offline-pai/contracts/persistence.md; plan.md §Fail-closed
// paths). The saved state of Harmonic Archipelago (payload schema 2): the game's code prefix, the per-process cache
// of the bundled catalog and ``HarmonicArchipelagoGame``, which supplies the shared `PuzzleSave` (canonical bytes,
// checked decode, migration from schema 1, all generic code in VisualCore) with the Archipelago play object, levels,
// catalog, play and kept-solution replay. ``HarmonicArchipelagoSave`` is `PuzzleSave<HarmonicArchipelagoGame>`.
//
// Form (clarification 1): one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain
// dictionaries: {"kept":[{"actions":[…],"level":"ha-…","moves":n},…],"level":"ha-…","play":{"aided":false,
// "lastTick":n,"modes":[…],"movesSpent":n,"status":"<canonical status text>","steps":[…]},"progress":{<R03-G04-07
// progress object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `modes` are the islands' mode
// indices and `steps` their phase steps, both in island order (the play's own `ArchipelagoSettings` split); the
// status is `ArchipelagoStatus.canonicalText` (`playing`, `solved`, `blocked missedStone 1 2`, `blocked
// touchedVolume 0 1`, `blocked crossing 0 2`, `failed noMovesLeft`, `failed impossible`). `kept` is sorted by level
// id; each action is the JSON object `HarmonicArchipelagoAction`'s own `Codable` gives (for example
// {"setPhase":{"island":1,"step":3,"tick":2}}). The progress is embedded as the object parsed from its own canonical
// bytes (`PuzzleSaveParts.progressObject`). Neither the undo history, the trace, the hint ladder's level, the
// watching position, the membrane tick, the camera nor the selection is saved; no time, identifier or device field
// exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict; research D4): more than 65,536 raw bytes → `tooLarge`
// (before any parsing); not a JSON object, keys other than exactly the five → `damaged` (both through
// `PuzzleSaveParts.object`); `level` not a string → `damaged`, not a catalog id → `unknownLevel(id)`; a progress that
// fails `ArchipelagoProgress.decode` → `damaged` (`PuzzleSaveParts.progressValue`); a level the progress does not
// open → `lockedLevel(id)`; a play object whose keys are not exactly the six or whose `aided` is not a boolean →
// `damaged` (the shared decode), then ``HarmonicArchipelagoGame/state(from:level:)``: mistyped values (a status that
// is not a string included) → `damaged`; a status string that is not a canonical status text, or a play that
// `HarmonicArchipelagoPlay.restoreCheck` finds out of range (fingerprint, one mode and one step per island in range,
// a fixed control at 0, moves within the budget, tick not negative) → `invalidPlay`; a status a commit there does
// not give → `statusMismatch` (clarification 2); a kept list or entry of the wrong shape → `damaged`
// (`PuzzleSaveParts.keptEntries`); settings of the wrong shape → `damaged`, a wrong value → `badSettings`
// (`PuzzleSaveParts.settings`); then the kept screening (`PuzzleSaveParts.screenKept`, Prism's order: order,
// validity, replay): an entry out of order or repeated, for a level not solved in the progress or outside the
// catalog, with 0 or more than 64 actions, negative moves (`PuzzleSaveParts.keptIsValid`) or a replay that does not
// solve (`ArchipelagoSolutions.verifies`) → `badSolution(id)`. A save of a newer schema never reaches this decode:
// the shared migration chain refuses it.
//
// Reconciling decode (`PuzzleSave.decodeReconciling(_:catalog:)`, used by the experience core's restore): the same
// checks, except that a well-formed kept entry failing a `badSolution` check is dropped and counted, and the
// survivors are replayed by `ArchipelagoSolutions.reconcile`, whose drops are added to the count. The level stays
// solved either way.
//
// Migration 1 → 2 (`PuzzleSave.migrateOneToTwo`; research D5, clarification 3): the R03-G04-07 progress object
// becomes a schema 2 save with that progress unchanged, the level `last` (or "ha-001") at its start (start settings,
// 0 moves, tick 0, `playing`), not aided, the standard settings (clues system, tutorial on) and no kept solutions.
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

/// Harmonic Archipelago as a round-three level puzzle of the shared `PuzzleSave` and `PuzzleSession`: its codes,
/// progress rules, actions, levels, bundled catalog, play and play state, the six-key play object (see the file
/// header) and how a play action is carried out.
///
/// Every member is pure and deterministic.
public enum HarmonicArchipelagoGame: PuzzleSessionGame {
    /// The code prefix "r03-g04".
    public typealias Codes = ArchipelagoCodes
    /// The R03-G04-07 progression rules.
    public typealias Rules = ArchipelagoLevelRules
    /// One normalized play action.
    public typealias Action = HarmonicArchipelagoAction
    /// One catalog level.
    public typealias Level = HarmonicArchipelagoLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = ArchipelagoCurriculum
    /// A play of one level.
    public typealias Play = HarmonicArchipelagoPlay
    /// The saved part of a play.
    public typealias State = HarmonicArchipelagoState

    /// The keys of the play object, exactly: "aided", "lastTick", "modes", "movesSpent", "status", "steps".
    public static var playKeys: Set<String> { ["aided", "lastTick", "modes", "movesSpent", "status", "steps"] }

    /// The bundled catalog of this process (``ArchipelagoCatalogCache``). Cost: O(1) after the first call.
    /// - Throws: the catalog's `ArchipelagoCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> ArchipelagoCurriculum {
        try ArchipelagoCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: ArchipelagoCurriculum) -> HarmonicArchipelagoLevel? {
        ArchipelagoCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the last tick, the mode indices, the moves spent, the canonical status text
    /// and the phase steps (the level fingerprint is not stored: the level id names it). Cost: O(islands).
    public static func playObject(_ state: HarmonicArchipelagoState, aided: Bool) -> [String: Any] {
        ["aided": aided, "lastTick": state.lastTick, "modes": state.settings.modes, "movesSpent": state.movesSpent,
         "status": state.status.canonicalText, "steps": state.settings.steps]
    }

    /// The play stored in `object` (exactly ``playKeys``, a boolean "aided"), rebuilt and checked through
    /// `HarmonicArchipelagoPlay.restoreCheck` (research D3, D4). A status that is not a string is `damaged`; a string
    /// that is not a canonical status text is `invalidPlay` (data-model.md §Play status text). Cost: O(islands) plus
    /// one commit judgement.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for an unknown status text or a play out of range,
    ///   `statusMismatch` for a status a commit there would not give.
    public static func state(from object: [String: Any], level: HarmonicArchipelagoLevel)
        throws(ArchipelagoSaveRefusal) -> HarmonicArchipelagoState {
        guard let lastTick = StrictJSON.integer(object["lastTick"]),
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
        case .valid: return state
        case .invalidPlay: throw .invalidPlay
        case .statusMismatch: throw .statusMismatch
        }
    }

    /// A fresh play of `level` at its start (start settings, 0 moves, tick 0, `playing`). Cost: O(islands).
    public static func freshPlay(_ level: HarmonicArchipelagoLevel) -> HarmonicArchipelagoPlay {
        HarmonicArchipelagoPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it (`HarmonicArchipelagoPlay(level:restoring:)`). Cost: O(islands) plus one commit judgement.
    public static func restoredPlay(_ level: HarmonicArchipelagoLevel,
                                    _ state: HarmonicArchipelagoState) -> HarmonicArchipelagoPlay? {
        HarmonicArchipelagoPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: HarmonicArchipelagoPlay) -> HarmonicArchipelagoState {
        play.state
    }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: HarmonicArchipelagoPlay) -> HarmonicArchipelagoLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`ArchipelagoSolutions.verifies`). Cost: O(actions × islands).
    public static func verifies(_ solution: ArchipelagoKeptSolution, level: HarmonicArchipelagoLevel) -> Bool {
        ArchipelagoSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`ArchipelagoSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [ArchipelagoKeptSolution], catalog: ArchipelagoCurriculum)
        -> (kept: [ArchipelagoKeptSolution], dropped: Int) {
        ArchipelagoSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play`: the play's refusal as its `ArchipelagoRejection` raw value, a commit as
    /// `committed(solved:)` (solved when the play's status is `solved`), any other accepted action as `moved`.
    /// Cost: O(islands) plus a commit's judgement.
    public static func perform(_ action: HarmonicArchipelagoAction,
                               on play: inout HarmonicArchipelagoPlay) -> PuzzleMoveResult {
        switch play.apply(action) {
        case .failure(let rejected):
            return .rejected(rejected.reason.rawValue)
        case .success(let status):
            if case .commit = action { return .committed(solved: status == .solved) }
            return .moved
        }
    }

    /// `solved` while `state` is solved, `failed` while it has failed, nil while playing or blocked. Cost: O(1).
    public static func end(of state: HarmonicArchipelagoState) -> PuzzleEnd? {
        switch state.status {
        case .solved: PuzzleEnd.solved
        case .failed: PuzzleEnd.failed
        case .playing, .blocked: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: HarmonicArchipelagoState) -> Int {
        state.movesSpent
    }

    /// The fingerprint of `state` (level, settings, moves, tick and status). Cost: O(islands).
    public static func fingerprint(_ state: HarmonicArchipelagoState) -> String {
        state.fingerprint
    }
}

/// The saved state of Harmonic Archipelago, payload schema 2 (clarification 1; see the file header for its exact
/// form and the order of the checks): the shared `PuzzleSave` over ``HarmonicArchipelagoGame``.
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias HarmonicArchipelagoSave = PuzzleSave<HarmonicArchipelagoGame>
