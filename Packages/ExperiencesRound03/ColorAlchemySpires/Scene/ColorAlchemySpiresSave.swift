// ColorAlchemySpiresSave — feature R03-G05-08 T-R03G0508-013, T-R03G0508-017 (agent F) (clarifications 1 … 4;
// research D1, D3, D4, D5; data-model.md §ColorAlchemySpiresSave; contract
// specs/r03-g05-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Color Alchemy
// Spires (payload schema 2): the game's code prefix, the per-process cache of the bundled catalog and
// ``ColorAlchemySpiresGame``, which supplies the shared `PuzzleSave` (canonical bytes, checked decode, migration from
// schema 1, all generic code in VisualCore) with the Spires play object, levels, catalog, play and kept-solution
// replay. ``ColorAlchemySpiresSave`` is `PuzzleSave<ColorAlchemySpiresGame>`.
//
// Form (clarification 1): one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain
// dictionaries: {"kept":[{"actions":[…],"level":"cas-…","moves":n},…],"level":"cas-…","play":{"aided":false,
// "lastTick":n,"movesSpent":n,"stacks":[[…],…],"status":"<canonical status text>"},"progress":{<R03-G05-07 progress
// object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `stacks` holds one array of disc kind
// indices per cell, in row-major cell order, each bottom to top and never sorted; the tray left is not stored (the
// restore derives it with `ColorAlchemySpiresField.trayLeft`). The status is `SpireStatus.canonicalText` (`playing`,
// `solved`, `blocked hue 2`, `blocked conflict 3 4 1`, `failed noMovesLeft`, `failed impossible`). `kept` is sorted
// by level id; each action is the JSON object `ColorAlchemySpiresAction`'s own `Codable` gives. Neither the undo
// history, the trace, the hint ladder's level, the watching position, the camera nor the selection is saved; no time,
// identifier or device field exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict; research D4): more than 65,536 raw bytes → `tooLarge`
// (before any parsing); not a JSON object or keys other than exactly the five → `damaged`; `level` not a string →
// `damaged`, not a catalog id → `unknownLevel(id)`; a progress that fails `SpireProgress.decode` → `damaged`; a level
// the progress does not open → `lockedLevel(id)`; a play object whose keys are not exactly the five or whose `aided`
// is not a boolean → `damaged` (the shared decode), then ``ColorAlchemySpiresGame/state(from:level:)``: mistyped
// values (stacks that are not an array of integer arrays, a status that is not a string) → `damaged`; a status string
// that is not a canonical status text, or a play `ColorAlchemySpiresPlay.restoreCheck` finds out of range →
// `invalidPlay`; a status a commit there does not give → `statusMismatch` (clarification 2); then the shared kept and
// settings checks (`badSolution(id)`, `badSettings`). A newer schema is refused by the shared migration chain.
//
// Reconciling decode (`PuzzleSave.decodeReconciling(_:catalog:)`, used by the experience core's restore): the same
// checks, except that a kept solution failing a `badSolution` check is dropped and counted (`SpireSolutions
// .reconcile`). The level stays solved either way.
//
// Migration 1 → 2 (`PuzzleSave.migrateOneToTwo`; research D5): the R03-G05-07 progress object becomes a schema 2 save
// with that progress unchanged, the level `last` (or "cas-001") at its start stacks (0 moves, tick 0, `playing`), not
// aided, the standard settings and no kept solutions; a progress that fails `SpireProgress.decode` fails the step.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import ColorAlchemySpiresCore
import Foundation
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Color Alchemy Spires' refusals: "r03-g05" (save refusals `r03-g05.save.<case>`, rule refusals
/// `r03-g05.<code>`; research D4, D6).
///
/// Cost: O(1). Deterministic.
public enum SpireCodes: PuzzleCodePrefix {
    /// "r03-g05".
    public static var codePrefix: String { "r03-g05" }
}

/// Why a saved Color Alchemy Spires state was refused: the shared taxonomy under ``SpireCodes`` (codes
/// `r03-g05.save.<case name>`, for example "r03-g05.save.statusMismatch").
public typealias SpireSaveRefusal = PuzzleSaveRefusal<SpireCodes>

/// The bundled 100-level catalog, loaded and checked once per process, and its id lookups. Internal to the scene
/// target: only the save and the experience core use it.
///
/// Cost: the first call loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum SpireCatalogCache {
    /// The result of the one load of the bundled catalog.
    private static let loaded: Result<SpireCurriculum, SpireCurriculumError> = {
        () -> Result<SpireCurriculum, SpireCurriculumError> in
        do throws(SpireCurriculumError) {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The bundled catalog of this process.
    ///
    /// Cost: O(1) after the first call. Deterministic.
    /// - Throws: the load's `SpireCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(SpireCurriculumError) -> SpireCurriculum {
        switch loaded {
        case .success(let catalog): return catalog
        case .failure(let error): throw error
        }
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: SpireCurriculum) -> ColorAlchemySpiresLevel? {
        for entry in catalog.entries where entry.level.id == id { return entry.level }
        return nil
    }
}

/// Color Alchemy Spires as a round-three level puzzle of the shared `PuzzleSave` and `PuzzleSession`: its codes,
/// progress rules, actions, levels, bundled catalog, play and play state, the five-key play object (see the file
/// header) and how a play action is carried out.
///
/// Every member is pure and deterministic.
public enum ColorAlchemySpiresGame: PuzzleSessionGame {
    /// The code prefix "r03-g05".
    public typealias Codes = SpireCodes
    /// The R03-G05-07 progression rules.
    public typealias Rules = SpireLevelRules
    /// One normalized play action.
    public typealias Action = ColorAlchemySpiresAction
    /// One catalog level.
    public typealias Level = ColorAlchemySpiresLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = SpireCurriculum
    /// A play of one level.
    public typealias Play = ColorAlchemySpiresPlay
    /// The saved part of a play.
    public typealias State = ColorAlchemySpiresState

    /// The keys of the play object, exactly: "aided", "lastTick", "movesSpent", "stacks", "status".
    public static var playKeys: Set<String> { ["aided", "lastTick", "movesSpent", "stacks", "status"] }

    /// The bundled catalog of this process (``SpireCatalogCache``). Cost: O(1) after the first call.
    /// - Throws: the catalog's `SpireCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> SpireCurriculum {
        try SpireCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: SpireCurriculum) -> ColorAlchemySpiresLevel? {
        SpireCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the last tick, the moves spent, the stacks (per cell in row-major order,
    /// bottom to top, never sorted) and the canonical status text (neither the level fingerprint, which the level id
    /// names, nor the tray left, which the stacks give, is stored). Cost: O(cells · heights).
    public static func playObject(_ state: ColorAlchemySpiresState, aided: Bool) -> [String: Any] {
        ["aided": aided, "lastTick": state.lastTick, "movesSpent": state.movesSpent, "stacks": state.stacks.cells,
         "status": state.status.canonicalText]
    }

    /// The play stored in `object` (exactly ``playKeys``, a boolean "aided"), rebuilt with the tray left derived by
    /// `ColorAlchemySpiresField.trayLeft` and checked through `ColorAlchemySpiresPlay.restoreCheck` (research D3,
    /// D4). Stacks that are not an array of integer arrays, or a status that is not a string, are `damaged`; a string
    /// that is not a canonical status text is `invalidPlay` (data-model.md §Play status text). Cost: O(cells ·
    /// heights + kinds) plus one commit judgement.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for an unknown status text or a play out of range,
    ///   `statusMismatch` for a status a commit there would not give.
    public static func state(from object: [String: Any], level: ColorAlchemySpiresLevel)
        throws(SpireSaveRefusal) -> ColorAlchemySpiresState {
        guard let lastTick = StrictJSON.integer(object["lastTick"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let rawStacks = object["stacks"] as? [Any],
              let text = object["status"] as? String else {
            throw .damaged
        }
        var cells: [[Int]] = []
        cells.reserveCapacity(rawStacks.count)
        for raw in rawStacks {
            guard let stack = PuzzleSaveParts.integers(raw) else { throw .damaged }
            cells.append(stack)
        }
        guard let status = SpireStatus(canonicalText: text) else { throw .invalidPlay }
        let stacks: SpireStacks = SpireStacks(cells: cells)
        let state: ColorAlchemySpiresState = ColorAlchemySpiresState(
            levelFingerprint: level.fingerprint, stacks: stacks,
            trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: stacks), movesSpent: movesSpent,
            lastTick: lastTick, status: status)
        try SpireSaveRefusal.check(ColorAlchemySpiresPlay.restoreCheck(level: level, state: state))
        return state
    }

    /// A fresh play of `level` at its start (start stacks, 0 moves, tick 0, `playing`). Cost: O(cells · heights +
    /// kinds).
    public static func freshPlay(_ level: ColorAlchemySpiresLevel) -> ColorAlchemySpiresPlay {
        ColorAlchemySpiresPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it (`ColorAlchemySpiresPlay(level:restoring:)`). Cost: O(cells · heights + kinds) plus one commit judgement.
    public static func restoredPlay(_ level: ColorAlchemySpiresLevel,
                                    _ state: ColorAlchemySpiresState) -> ColorAlchemySpiresPlay? {
        ColorAlchemySpiresPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: ColorAlchemySpiresPlay) -> ColorAlchemySpiresState {
        play.state
    }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: ColorAlchemySpiresPlay) -> ColorAlchemySpiresLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`SpireSolutions.verifies`). Cost: O(actions × (cells · heights + kinds)) plus one judgement per commit.
    public static func verifies(_ solution: SpireKeptSolution, level: ColorAlchemySpiresLevel) -> Bool {
        SpireSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`SpireSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [SpireKeptSolution], catalog: SpireCurriculum)
        -> (kept: [SpireKeptSolution], dropped: Int) {
        SpireSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play`: the play's refusal as its `SpireRejectReason` raw value, a commit as
    /// `committed(solved:)` (solved when the play's status is `solved`), any other accepted action as `moved`.
    /// Cost: O(cells · heights + kinds) plus a commit's judgement.
    public static func perform(_ action: ColorAlchemySpiresAction,
                               on play: inout ColorAlchemySpiresPlay) -> PuzzleMoveResult {
        switch play.apply(action) {
        case .failure(let rejected):
            return .rejected(rejected.reason.rawValue)
        case .success(let state):
            if case .commit = action { return .committed(solved: state.status == .solved) }
            return .moved
        }
    }

    /// `solved` while `state` is solved, `failed` while it has failed, nil while playing or blocked. Cost: O(1).
    public static func end(of state: ColorAlchemySpiresState) -> PuzzleEnd? {
        switch state.status {
        case .solved: PuzzleEnd.solved
        case .failed: PuzzleEnd.failed
        case .playing, .blocked: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: ColorAlchemySpiresState) -> Int {
        state.movesSpent
    }

    /// The fingerprint of `state` (level, stacks, tray left, moves and status; not the tick). Cost: O(cells ·
    /// heights + kinds).
    public static func fingerprint(_ state: ColorAlchemySpiresState) -> String {
        state.fingerprint
    }
}

/// The saved state of Color Alchemy Spires, payload schema 2 (clarification 1; see the file header for its exact form
/// and the order of the checks): the shared `PuzzleSave` over ``ColorAlchemySpiresGame``. Its migration chain
/// (`ColorAlchemySpiresSave.migrations`) has the one step 1 → 2, `ColorAlchemySpiresSave.migrateOneToTwo(_:)`
/// (research D5).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias ColorAlchemySpiresSave = PuzzleSave<ColorAlchemySpiresGame>

/// The watching mode of Color Alchemy Spires: a kept solution played action by action on a fresh copy of its level
/// (the shared `PuzzleWatching`).
public typealias SpireWatching = PuzzleWatching<ColorAlchemySpiresAction, ColorAlchemySpiresPlay>
