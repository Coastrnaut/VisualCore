// PhasePrismSave — feature R03-G08-08 T-R03G0808-011, T-R03G0808-015 (agent D) (spec clarifications; research D3,
// D4, D5, D8; data-model.md §PhasePrismSave; contract
// specs/r03-g08-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Phase Prism
// (payload schema 2): the game's code prefix, the per-process cache of the bundled catalog (on the shared
// `BundledCatalogCache`) and ``PhasePrismGame``, which supplies the shared `PuzzleSave` (canonical bytes, checked
// decode, migration from schema 1, all generic code in VisualCore) with the Prism play object, levels, catalog, play
// and kept-solution replay. ``PhasePrismSave`` is `PuzzleSave<PhasePrismGame>`.
//
// Form: one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain dictionaries:
// {"kept":[{"actions":[…],"level":"pp-…","moves":n},…],"level":"pp-…","play":{"aided":false,"harmonics":[…],
// "lastTick":n,"moves":n,"outcome":"<canonical outcome text>","phases":[…]},"progress":{<R03-G08-07 progress
// object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `phases` holds one phase per chamber in
// chamber order, `harmonics` one harmonic per packet in packet order. The outcome is `PrismOutcome.canonicalText`
// (`open`, `solved`, `impossible`, `failedCommit beadDim:<packet>,<layer>,<lane>,<n>/<d>`, `failedCommit
// trapLit:<trap>,<packet>,<n>/<d>`). `kept` is sorted by level id; each action is the JSON object
// `PhasePrismAction`'s own `Codable` gives. Neither the undo history, the trace, the hint ladder's level, the watching
// position, the camera nor the selection is saved; no time, identifier or device field exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict; research D4): more than 65,536 raw bytes (the shared limit;
// Phase Prism declares no `maxSaveBytes`, research D8) → `tooLarge` (before any parsing); not a JSON object or keys
// other than exactly the five → `damaged`; `level` not a string → `damaged`, not a catalog id → `unknownLevel(id)`; a
// progress that fails `PrismProgress.decode` → `damaged`; a level the progress does not open → `lockedLevel(id)`; a
// play object whose keys are not exactly the six or whose `aided` is not a boolean → `damaged` (the shared decode),
// then ``PhasePrismGame/state(from:level:)``: mistyped values (phases or harmonics not an array of integers, a tick or
// move count that is not an integer, an outcome that is not a string) → `damaged`; an outcome string that is not a
// canonical outcome text, or a play `PhasePrismPlay.restoreCheck` finds out of range (research D3) → `invalidPlay`;
// an outcome a commit there does not give → `statusMismatch`; then the shared kept and settings checks
// (`badSolution(id)`, `badSettings`). A newer schema is refused by the shared migration chain.
//
// Reconciling decode (`PuzzleSave.decodeReconciling(_:catalog:)`, used by the experience core's restore): the same
// checks, except that a kept solution failing a `badSolution` check is dropped and counted (`PrismSolutions
// .reconcile`). The level stays solved either way.
//
// Migration 1 → 2 (`PuzzleSave.migrateOneToTwo`; research D5, T-R03G0808-015, no game code): the R03-G08-07 progress
// object becomes a schema 2 save with that progress unchanged, the level `last` (or "pp-001") at its start setting
// (0 moves, tick 0, `open`), not aided, the standard settings and no kept solutions; a progress that fails
// `PrismProgress.decode` fails the step.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import PhasePrismCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Phase Prism's refusals: "r03-g08" (save refusals `r03-g08.save.<case>`, rule refusals
/// `r03-g08.<code>`; research D4, D6).
///
/// Cost: O(1). Deterministic.
public enum PrismCodes: PuzzleCodePrefix {
    /// "r03-g08".
    public static var codePrefix: String { "r03-g08" }
}

/// Why a saved Phase Prism state was refused: the shared taxonomy under ``PrismCodes`` (codes
/// `r03-g08.save.<case name>`, for example "r03-g08.save.statusMismatch").
public typealias PrismSaveRefusal = PuzzleSaveRefusal<PrismCodes>

/// The bundled 100-level catalog, loaded and checked once per process (the shared `BundledCatalogCache`), and its id
/// lookups. Internal to the scene target: only the save and the experience core use it.
///
/// Cost: the first use loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum PrismCatalogCache {
    /// The one load of the bundled catalog and its result.
    private static let loaded: BundledCatalogCache<PrismCurriculum, PrismCurriculumError> =
        BundledCatalogCache<PrismCurriculum, PrismCurriculumError>(
            load: { () throws(PrismCurriculumError) -> PrismCurriculum in try PrismCurriculum.load() })

    /// The bundled catalog of this process.
    ///
    /// Cost: O(1) after the first call. Deterministic.
    /// - Throws: the load's `PrismCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(PrismCurriculumError) -> PrismCurriculum {
        try loaded.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: PrismCurriculum) -> PhasePrismLevel? {
        BundledCatalogCache<PrismCurriculum, PrismCurriculumError>.level(
            id, in: catalog.entries, level: { (entry: PrismCurriculumEntry) in entry.level },
            id: { (level: PhasePrismLevel) in level.id })
    }
}

/// Phase Prism as a round-three level puzzle of the shared `PuzzleSave` and `PuzzleSession`: its codes, progress
/// rules, actions, levels, bundled catalog, play and play state, the six-key play object (see the file header) and how
/// a play action is carried out. It keeps the shared save limit of 65,536 bytes (research D8).
///
/// Every member is pure and deterministic.
public enum PhasePrismGame: PuzzleSessionGame {
    /// The code prefix "r03-g08".
    public typealias Codes = PrismCodes
    /// The R03-G08-07 progression rules.
    public typealias Rules = PrismLevelRules
    /// One normalized play action.
    public typealias Action = PhasePrismAction
    /// One catalog level.
    public typealias Level = PhasePrismLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = PrismCurriculum
    /// A play of one level.
    public typealias Play = PhasePrismPlay
    /// The saved part of a play.
    public typealias State = PrismPlayState

    /// The keys of the play object, exactly: "aided", "harmonics", "lastTick", "moves", "outcome", "phases".
    ///
    /// Cost: O(1). Deterministic.
    public static var playKeys: Set<String> { ["aided", "harmonics", "lastTick", "moves", "outcome", "phases"] }

    /// The bundled catalog of this process (``PrismCatalogCache``). Cost: O(1) after the first call.
    /// - Throws: the catalog's `PrismCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> PrismCurriculum {
        try PrismCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: PrismCurriculum) -> PhasePrismLevel? {
        PrismCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the harmonics (packet order), the last tick, the moves spent, the canonical
    /// outcome text and the phases (chamber order); the level fingerprint is not stored (the level id names it).
    /// Cost: O(chambers + packets). Deterministic.
    public static func playObject(_ state: PrismPlayState, aided: Bool) -> [String: Any] {
        ["aided": aided, "harmonics": state.setting.harmonics, "lastTick": state.lastTick, "moves": state.moves,
         "outcome": state.outcome.canonicalText, "phases": state.setting.phases]
    }

    /// The play stored in `object` (exactly ``playKeys``, a boolean "aided"), checked through
    /// `PhasePrismPlay.restoreCheck` (research D3, D4). Phases or harmonics that are not an array of JSON integers
    /// (`PuzzleSaveParts.integers`), a tick or move count that is not an integer, or an outcome that is not a string
    /// is `damaged`; a string that is not a canonical outcome text is `invalidPlay` (data-model.md §Outcome text).
    /// Cost: O(chambers + packets) plus one commit judgement. Deterministic.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for an unknown outcome text or a play out of range,
    ///   `statusMismatch` for an outcome a commit there would not give.
    public static func state(from object: [String: Any], level: PhasePrismLevel)
        throws(PrismSaveRefusal) -> PrismPlayState {
        guard let phases = PuzzleSaveParts.integers(object["phases"]),
              let harmonics = PuzzleSaveParts.integers(object["harmonics"]),
              let lastTick = StrictJSON.integer(object["lastTick"]),
              let moves = StrictJSON.integer(object["moves"]),
              let text = object["outcome"] as? String else {
            throw .damaged
        }
        guard let outcome = PrismOutcome(canonicalText: text) else { throw .invalidPlay }
        let state: PrismPlayState = PrismPlayState(
            levelFingerprint: level.fingerprint, setting: PrismSetting(phases: phases, harmonics: harmonics),
            moves: moves, lastTick: lastTick, outcome: outcome)
        try PrismSaveRefusal.check(PhasePrismPlay.restoreCheck(level: level, state: state))
        return state
    }

    /// A fresh play of `level` at its start (start setting, 0 moves, tick 0, `open`). Cost: O(chambers + packets).
    public static func freshPlay(_ level: PhasePrismLevel) -> PhasePrismPlay {
        PhasePrismPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it (`PhasePrismPlay(level:restoring:)`). Cost: O(chambers + packets) plus one commit judgement.
    public static func restoredPlay(_ level: PhasePrismLevel, _ state: PrismPlayState) -> PhasePrismPlay? {
        PhasePrismPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: PhasePrismPlay) -> PrismPlayState {
        play.state
    }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: PhasePrismPlay) -> PhasePrismLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`PrismSolutions.verifies`). Cost: O(actions × (chambers + packets)) plus one judgement per commit.
    public static func verifies(_ solution: PrismKeptSolution, level: PhasePrismLevel) -> Bool {
        PrismSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`PrismSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [PrismKeptSolution], catalog: PrismCurriculum)
        -> (kept: [PrismKeptSolution], dropped: Int) {
        PrismSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play` through the shared `PuzzleMoveResult` builder: the play's refusal as its
    /// `PrismRejectReason` raw value, a commit as `committed(solved:)` (solved when the outcome is `solved`), any
    /// other accepted action as `moved`. Cost: O(chambers + packets) plus a commit's judgement.
    public static func perform(_ action: PhasePrismAction, on play: inout PhasePrismPlay) -> PuzzleMoveResult {
        PuzzleMoveResult(action, play.apply(action),
                         reason: { (rejection: PrismRejection) in rejection.reason.rawValue },
                         solved: { (state: PrismPlayState) in state.outcome == .solved })
    }

    /// `solved` while `state` is solved, `failed` once it is impossible, nil while open or after a failed commit.
    /// Cost: O(1).
    public static func end(of state: PrismPlayState) -> PuzzleEnd? {
        switch state.outcome {
        case .solved: PuzzleEnd.solved
        case .impossible: PuzzleEnd.failed
        case .open, .failedCommit: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: PrismPlayState) -> Int {
        state.moves
    }

    /// The fingerprint of `state` (level, phases, harmonics, moves and outcome; not the tick).
    /// Cost: O(chambers + packets).
    public static func fingerprint(_ state: PrismPlayState) -> String {
        state.fingerprint
    }
}

/// The saved state of Phase Prism, payload schema 2 (see the file header for its exact form and the order of the
/// checks): the shared `PuzzleSave` over ``PhasePrismGame``, at most 65,536 bytes. Its migration chain
/// (`PhasePrismSave.migrations`) has the one step 1 → 2, `PhasePrismSave.migrateOneToTwo(_:)`, which opens the
/// progress's `last` level or "pp-001" (research D5).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias PhasePrismSave = PuzzleSave<PhasePrismGame>

/// The watching mode of Phase Prism: a kept solution played action by action on a fresh copy of its level (the
/// shared `PuzzleWatching`).
public typealias PrismWatching = PuzzleWatching<PhasePrismAction, PhasePrismPlay>
