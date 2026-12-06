// GradientLocksmithSave — feature R03-G06-08 T-R03G0608-012, T-R03G0608-016 (agent F) (spec clarifications; research
// D1, D3, D4, D5; data-model.md §GradientLocksmithSave; contract
// specs/r03-g06-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Gradient
// Locksmith (payload schema 2): the game's code prefix, the per-process cache of the bundled catalog (on the shared
// `BundledCatalogCache`, research D1 L1) and ``GradientLocksmithGame``, which supplies the shared `PuzzleSave`
// (canonical bytes, checked decode, migration from schema 1, all generic code in VisualCore) with the Locksmith play
// object, levels, catalog, play and kept-solution replay. ``GradientLocksmithSave`` is
// `PuzzleSave<GradientLocksmithGame>`.
//
// Form: one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain dictionaries:
// {"kept":[{"actions":[…],"level":"gl-…","moves":n},…],"level":"gl-…","play":{"aided":false,"lastTick":n,
// "movesSpent":n,"offsets":[…],"status":"<canonical status text>"},"progress":{<R03-G06-07 progress object>},
// "settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `offsets` holds one offset per wheel, in wheel
// order (0 … S − 1 each). The status is `LockStatus.canonicalText` (`playing`, `solved`, `blocked pinUnmet <seam>
// <spoke>`, `blocked conflict <seam> <spoke>`, `failed noMovesLeft`, `failed impossible`). `kept` is sorted by level
// id; each action is the JSON object `GradientLocksmithAction`'s own `Codable` gives. Neither the undo history, the
// trace, the hint ladder's level, the watching position, the camera nor the selection is saved; no time, identifier or
// device field exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict; research D4): more than 65,536 raw bytes → `tooLarge`
// (before any parsing); not a JSON object or keys other than exactly the five → `damaged`; `level` not a string →
// `damaged`, not a catalog id → `unknownLevel(id)`; a progress that fails `LockProgress.decode` → `damaged`; a level
// the progress does not open → `lockedLevel(id)`; a play object whose keys are not exactly the five or whose `aided`
// is not a boolean → `damaged` (the shared decode), then ``GradientLocksmithGame/state(from:level:)``: mistyped values
// (offsets that are not an array of integers, a status that is not a string) → `damaged`; a status string that is not
// a canonical status text, or a play `GradientLocksmithPlay.restoreCheck` finds out of range (research D3) →
// `invalidPlay`; a status a commit there does not give → `statusMismatch`; then the shared kept and settings checks
// (`badSolution(id)`, `badSettings`). A newer schema is refused by the shared migration chain.
//
// Reconciling decode (`PuzzleSave.decodeReconciling(_:catalog:)`, used by the experience core's restore): the same
// checks, except that a kept solution failing a `badSolution` check is dropped and counted (`LockSolutions
// .reconcile`). The level stays solved either way.
//
// Migration 1 → 2 (`PuzzleSave.migrateOneToTwo`; research D5): the R03-G06-07 progress object becomes a schema 2 save
// with that progress unchanged, the level `last` (or "gl-001") at its start offsets (0 moves, tick 0, `playing`), not
// aided, the standard settings and no kept solutions; a progress that fails `LockProgress.decode` fails the step.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import GradientLocksmithCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Gradient Locksmith's refusals: "r03-g06" (save refusals `r03-g06.save.<case>`, rule refusals
/// `r03-g06.<code>`; research D4, D6).
///
/// Cost: O(1). Deterministic.
public enum LockCodes: PuzzleCodePrefix {
    /// "r03-g06".
    public static var codePrefix: String { "r03-g06" }
}

/// Why a saved Gradient Locksmith state was refused: the shared taxonomy under ``LockCodes`` (codes
/// `r03-g06.save.<case name>`, for example "r03-g06.save.statusMismatch").
public typealias LockSaveRefusal = PuzzleSaveRefusal<LockCodes>

/// The bundled 100-level catalog, loaded and checked once per process (the shared `BundledCatalogCache`), and its id
/// lookups. Internal to the scene target: only the save and the experience core use it.
///
/// Cost: the first use loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum LockCatalogCache {
    /// The one load of the bundled catalog and its result.
    private static let loaded: BundledCatalogCache<LockCurriculum, LockCurriculumError> =
        BundledCatalogCache<LockCurriculum, LockCurriculumError>(
            load: { () throws(LockCurriculumError) -> LockCurriculum in try LockCurriculum.load() })

    /// The bundled catalog of this process.
    ///
    /// Cost: O(1) after the first call. Deterministic.
    /// - Throws: the load's `LockCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(LockCurriculumError) -> LockCurriculum {
        try loaded.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: LockCurriculum) -> GradientLocksmithLevel? {
        BundledCatalogCache<LockCurriculum, LockCurriculumError>.level(
            id, in: catalog.entries, level: { (entry: LockCurriculumEntry) in entry.level },
            id: { (level: GradientLocksmithLevel) in level.id })
    }
}

/// Gradient Locksmith as a round-three level puzzle of the shared `PuzzleSave` and `PuzzleSession`: its codes,
/// progress rules, actions, levels, bundled catalog, play and play state, the five-key play object (see the file
/// header) and how a play action is carried out.
///
/// Every member is pure and deterministic.
public enum GradientLocksmithGame: PuzzleSessionGame {
    /// The code prefix "r03-g06".
    public typealias Codes = LockCodes
    /// The R03-G06-07 progression rules.
    public typealias Rules = LockLevelRules
    /// One normalized play action.
    public typealias Action = GradientLocksmithAction
    /// One catalog level.
    public typealias Level = GradientLocksmithLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = LockCurriculum
    /// A play of one level.
    public typealias Play = GradientLocksmithPlay
    /// The saved part of a play.
    public typealias State = GradientLocksmithState

    /// The keys of the play object, exactly: "aided", "lastTick", "movesSpent", "offsets", "status".
    public static var playKeys: Set<String> { ["aided", "lastTick", "movesSpent", "offsets", "status"] }

    /// The bundled catalog of this process (``LockCatalogCache``). Cost: O(1) after the first call.
    /// - Throws: the catalog's `LockCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> LockCurriculum {
        try LockCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: LockCurriculum) -> GradientLocksmithLevel? {
        LockCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the last tick, the moves spent, the wheel offsets (wheel order) and the
    /// canonical status text (the level fingerprint is not stored: the level id names it). Cost: O(wheels).
    public static func playObject(_ state: GradientLocksmithState, aided: Bool) -> [String: Any] {
        ["aided": aided, "lastTick": state.lastTick, "movesSpent": state.movesSpent, "offsets": state.offsets.wheels,
         "status": state.status.canonicalText]
    }

    /// The play stored in `object` (exactly ``playKeys``, a boolean "aided"), checked through
    /// `GradientLocksmithPlay.restoreCheck` (research D3, D4). Offsets that are not an array of integers, an integer
    /// field that is not an integer, or a status that is not a string are `damaged`; a string that is not a canonical
    /// status text is `invalidPlay` (data-model.md §Play status text). Cost: O(wheels · sectors) plus one commit
    /// judgement.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for an unknown status text or a play out of range,
    ///   `statusMismatch` for a status a commit there would not give.
    public static func state(from object: [String: Any], level: GradientLocksmithLevel)
        throws(LockSaveRefusal) -> GradientLocksmithState {
        guard let lastTick = StrictJSON.integer(object["lastTick"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let offsets = PuzzleSaveParts.integers(object["offsets"]),
              let text = object["status"] as? String else {
            throw .damaged
        }
        guard let status = LockStatus(canonicalText: text) else { throw .invalidPlay }
        let state: GradientLocksmithState = GradientLocksmithState(
            levelFingerprint: level.fingerprint, offsets: LockOffsets(wheels: offsets), movesSpent: movesSpent,
            lastTick: lastTick, status: status)
        try LockSaveRefusal.check(GradientLocksmithPlay.restoreCheck(level: level, state: state))
        return state
    }

    /// A fresh play of `level` at its start (start offsets, 0 moves, tick 0, `playing`). Cost: O(wheels · sectors).
    public static func freshPlay(_ level: GradientLocksmithLevel) -> GradientLocksmithPlay {
        GradientLocksmithPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it (`GradientLocksmithPlay(level:restoring:)`). Cost: O(wheels · sectors) plus one commit judgement.
    public static func restoredPlay(_ level: GradientLocksmithLevel,
                                    _ state: GradientLocksmithState) -> GradientLocksmithPlay? {
        GradientLocksmithPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: GradientLocksmithPlay) -> GradientLocksmithState {
        play.state
    }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: GradientLocksmithPlay) -> GradientLocksmithLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`LockSolutions.verifies`). Cost: O(actions × wheels) plus one judgement per commit.
    public static func verifies(_ solution: LockKeptSolution, level: GradientLocksmithLevel) -> Bool {
        LockSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`LockSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [LockKeptSolution], catalog: LockCurriculum)
        -> (kept: [LockKeptSolution], dropped: Int) {
        LockSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play`: the play's refusal as its `LockRejectReason` raw value, a commit as
    /// `committed(solved:)` (solved when the play's status is `solved`), any other accepted action as `moved`.
    /// Cost: O(wheels) plus a commit's judgement.
    public static func perform(_ action: GradientLocksmithAction,
                               on play: inout GradientLocksmithPlay) -> PuzzleMoveResult {
        switch play.apply(action) {
        case .failure(let rejected):
            return .rejected(rejected.reason.rawValue)
        case .success(let state):
            if case .commit = action { return .committed(solved: state.status == .solved) }
            return .moved
        }
    }

    /// `solved` while `state` is solved, `failed` while it has failed, nil while playing or blocked. Cost: O(1).
    public static func end(of state: GradientLocksmithState) -> PuzzleEnd? {
        switch state.status {
        case .solved: PuzzleEnd.solved
        case .failed: PuzzleEnd.failed
        case .playing, .blocked: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: GradientLocksmithState) -> Int {
        state.movesSpent
    }

    /// The fingerprint of `state` (level, offsets, moves and status; not the tick). Cost: O(wheels).
    public static func fingerprint(_ state: GradientLocksmithState) -> String {
        state.fingerprint
    }
}

/// The saved state of Gradient Locksmith, payload schema 2 (see the file header for its exact form and the order of
/// the checks): the shared `PuzzleSave` over ``GradientLocksmithGame``. Its migration chain
/// (`GradientLocksmithSave.migrations`) has the one step 1 → 2, `GradientLocksmithSave.migrateOneToTwo(_:)`, which
/// opens the progress's `last` level or "gl-001" (research D5).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias GradientLocksmithSave = PuzzleSave<GradientLocksmithGame>

/// The watching mode of Gradient Locksmith: a kept solution played action by action on a fresh copy of its level (the
/// shared `PuzzleWatching`).
public typealias LockWatching = PuzzleWatching<GradientLocksmithAction, GradientLocksmithPlay>
