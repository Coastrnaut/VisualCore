// ColorVaultsSave — feature R03-G16-08 T-R03G1608-015 (agent C) (FR-R03G1608-001, 002, 003, 008, 011, 012; research
// D1, D2, D6; data-model.md §Saved state; contract
// specs/r03-g16-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Color Vaults
// (payload schema 2): the game's code prefix, the per-process cache of the bundled catalog (on the shared
// `BundledCatalogCache`) and ``ColorVaultsGame``, which supplies the shared `PuzzleSave` (canonical bytes, checked
// decode, migration from schema 1, all generic code in VisualCore) with the Color Vaults play object, levels, catalog,
// play and kept-solution replay. ``ColorVaultsSave`` is `PuzzleSave<ColorVaultsGame>`.
//
// Form: one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain dictionaries:
// {"kept":[{"actions":[…],"level":"cv-…","moves":n},…],"level":"cv-…","play":{"aided":false,"lastTick":n|null,
// "moves":n,"outcome":"<canonical outcome text>","shifts":[…]},"progress":{<R03-G16-07 progress object>},
// "settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `shifts` holds one value per chamber in stored
// order. `lastTick` is `null` before the play's first accepted action (a fresh play, so a migrated save too). The
// outcome is `ColorVaultsPlay.Outcome.canonicalText` (`open`, `solved`, `impossible`,
// `failedCommit:unmatched:<rooms>:<rooms>:<walls>`). `kept` is sorted by level id; each action is the JSON object
// `ColorVaultsAction`'s own `Codable` gives. Neither the undo history, the trace, the hint ladder's level, the watching
// position, the selection, a pending turn, the camera, the light tubes' beat, the celebration nor the quality tier is
// saved; no time, identifier or device field exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict): more than 65,536 raw bytes (the shared limit; Color Vaults
// declares no `maxSaveBytes`, research D6) → `tooLarge` (before any parsing); not a JSON object or keys other than
// exactly the five → `damaged`; `level` not a string → `damaged`, not a catalog id → `unknownLevel(id)`; a progress
// that fails `VaultProgress.decode` → `damaged`; a level the progress does not open → `lockedLevel(id)`; a play object
// whose keys are not exactly the five or whose `aided` is not a boolean → `damaged` (the shared decode), then
// ``ColorVaultsGame/state(from:level:)``: mistyped shifts, moves, outcome or last tick → `damaged`; an outcome string
// that is not a canonical outcome text, or a play `ColorVaultsPlay.restoreCheck` finds out of range → `invalidPlay`;
// an outcome a commit there does not give → `statusMismatch`; then the shared kept and settings checks
// (`badSolution(id)`, `badSettings`). A newer schema is refused by the shared migration chain.
//
// Reconciling decode (`PuzzleSave.decodeReconciling(_:catalog:)`, used by the experience core's restore): the same
// checks, except that a kept solution failing a `badSolution` check is dropped and counted
// (`VaultSolutions.reconcile`). The level stays solved either way.
//
// Migration 1 → 2 (`PuzzleSave.migrateOneToTwo`, no game code): the R03-G16-07 progress object becomes a schema 2 save
// with that progress unchanged, the level `last` (or "cv-001") at its start setting (0 moves, tick `null`, `open`), not
// aided, the standard settings and no kept solutions; a progress that fails `VaultProgress.decode` fails the step.
//
// Integers, booleans, null and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import ColorVaultsCore
import Foundation
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Color Vaults' refusals: "r03-g16" (save refusals `r03-g16.save.<case>`, rule refusals
/// `r03-g16.<code>`).
///
/// Range: fixed. Cost: O(1). Deterministic.
public enum VaultCodes: PuzzleCodePrefix {
    /// "r03-g16". Range: fixed. Cost: O(1). Deterministic.
    public static var codePrefix: String { "r03-g16" }
}

/// Why a saved Color Vaults state was refused: the shared taxonomy under ``VaultCodes`` (codes
/// `r03-g16.save.<case name>`, for example "r03-g16.save.statusMismatch"). Range: the shared cases. Cost: O(1).
/// Deterministic.
public typealias VaultSaveRefusal = PuzzleSaveRefusal<VaultCodes>

/// The bundled 100-level catalog, loaded and checked once per process (the shared `BundledCatalogCache`), and its id
/// lookups. Internal to the scene target: only the save and the experience core use it.
///
/// Range: the bundled catalog only. Cost: the first use loads and checks the bundled resource; later calls are O(1).
/// Deterministic. Thread-safe (a `static let`).
enum VaultCatalogCache {
    /// The one load of the bundled catalog and its result. Cost: the load at the first use, then O(1). Deterministic.
    private static let loaded: BundledCatalogCache<ColorVaultsCurriculum, VaultCurriculumError> =
        BundledCatalogCache<ColorVaultsCurriculum, VaultCurriculumError>(
            load: { () throws(VaultCurriculumError) -> ColorVaultsCurriculum in try ColorVaultsCurriculum.load() })

    /// The bundled catalog of this process (100 levels).
    ///
    /// Cost: O(1) after the first call. Deterministic.
    /// - Throws: the load's `VaultCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(VaultCurriculumError) -> ColorVaultsCurriculum {
        try loaded.catalog()
    }

    /// The level of `catalog` whose id is `id` (any text), or nil. Cost: O(levels). Deterministic.
    static func level(_ id: String, in catalog: ColorVaultsCurriculum) -> ColorVaultsLevel? {
        BundledCatalogCache<ColorVaultsCurriculum, VaultCurriculumError>.level(
            id, in: catalog.entries, level: { (entry: VaultCurriculumEntry) in entry.level },
            id: { (level: ColorVaultsLevel) in level.id })
    }
}

/// Color Vaults as a round-three level puzzle of the shared `PuzzleSave` and `PuzzleSession`: its codes, progress
/// rules, actions, levels, bundled catalog, play and play state, the five-key play object (see the file header) and how
/// a play action is carried out. It keeps the shared save limit of 65,536 bytes (research D6).
///
/// Range: see each member. Cost: see each member. Every member is pure and deterministic.
public enum ColorVaultsGame: PuzzleSessionGame {
    /// The code prefix "r03-g16".
    public typealias Codes = VaultCodes
    /// The R03-G16-07 progression rules.
    public typealias Rules = VaultLevelRules
    /// One normalized play action.
    public typealias Action = ColorVaultsAction
    /// One catalog level.
    public typealias Level = ColorVaultsLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = ColorVaultsCurriculum
    /// A play of one level.
    public typealias Play = ColorVaultsPlay
    /// The saved part of a play.
    public typealias State = VaultPlayState

    /// The keys of the play object, exactly: "aided", "lastTick", "moves", "outcome", "shifts".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static var playKeys: Set<String> {
        ["aided", "lastTick", "moves", "outcome", "shifts"]
    }

    /// The bundled catalog of this process (``VaultCatalogCache``). Cost: O(1) after the first call. Deterministic.
    /// - Throws: the catalog's `VaultCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> ColorVaultsCurriculum {
        try VaultCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id` (any text), or nil. Cost: O(levels). Deterministic.
    public static func level(_ id: String, in catalog: ColorVaultsCurriculum) -> ColorVaultsLevel? {
        VaultCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the last tick (`null` before the first accepted action,
    /// `PuzzleSaveParts.tickValue`), the moves spent, the canonical outcome text and the shifts (chamber order); the
    /// level fingerprint is not stored (the level id names it). Range: any state. Cost: O(chambers). Deterministic.
    public static func playObject(_ state: VaultPlayState, aided: Bool) -> [String: Any] {
        ["aided": aided, "lastTick": PuzzleSaveParts.tickValue(state.lastTick), "moves": state.moves,
         "outcome": state.outcome.canonicalText, "shifts": state.setting.shifts]
    }

    /// The play stored in `object` (exactly ``playKeys``, a boolean "aided"), checked through
    /// `ColorVaultsPlay.restoreCheck`. Shifts that are not an array of JSON integers (`PuzzleSaveParts.integers`), a
    /// move count that is not an integer, an outcome that is not a string, or a tick that is neither `null` nor an
    /// integer (`PuzzleSaveParts.tick`) is `damaged`; a string that is not a canonical outcome text is `invalidPlay`.
    ///
    /// Range: any object. Cost: O(chambers²) plus the level fingerprint. Deterministic.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for an unknown outcome text or a play out of range,
    ///   `statusMismatch` for an outcome a commit there would not give.
    public static func state(from object: [String: Any], level: ColorVaultsLevel)
        throws(VaultSaveRefusal) -> VaultPlayState {
        guard let shifts = PuzzleSaveParts.integers(object["shifts"]),
              let moves = StrictJSON.integer(object["moves"]),
              let text = object["outcome"] as? String else {
            throw .damaged
        }
        let lastTick: Int? = try PuzzleSaveParts.tick(object["lastTick"], codes: VaultCodes.self)
        guard let outcome = ColorVaultsPlay.Outcome(canonicalText: text) else { throw .invalidPlay }
        let state: VaultPlayState = VaultPlayState(
            levelFingerprint: level.fingerprint, setting: VaultSetting(shifts: shifts), moves: moves,
            lastTick: lastTick, outcome: outcome)
        try VaultSaveRefusal.check(ColorVaultsPlay.restoreCheck(level: level, state: state))
        return state
    }

    /// A fresh play of `level` at its start (start setting, 0 moves, no tick, `open`). Cost: O(chambers) plus the level
    /// fingerprint. Deterministic.
    public static func freshPlay(_ level: ColorVaultsLevel) -> ColorVaultsPlay {
        ColorVaultsPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it (`ColorVaultsPlay(level:restoring:)`). Cost: O(chambers²) plus the level fingerprint. Deterministic.
    public static func restoredPlay(_ level: ColorVaultsLevel, _ state: VaultPlayState) -> ColorVaultsPlay? {
        ColorVaultsPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1). Deterministic.
    public static func state(of play: ColorVaultsPlay) -> VaultPlayState {
        play.state
    }

    /// The level `play` plays. Cost: O(1). Deterministic.
    public static func level(of play: ColorVaultsPlay) -> ColorVaultsLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`VaultSolutions.verifies`; 1 … 64 actions). Cost: O(actions · chambers) plus one judgement per commit.
    /// Deterministic.
    public static func verifies(_ solution: VaultKeptSolution, level: ColorVaultsLevel) -> Bool {
        VaultSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`VaultSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k). Deterministic.
    public static func reconcile(_ kept: [VaultKeptSolution], catalog: ColorVaultsCurriculum)
        -> (kept: [VaultKeptSolution], dropped: Int) {
        VaultSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play` through the shared `PuzzleMoveResult` builder: the play's refusal as its
    /// `ActionRejected.Reason` raw value, a commit as `committed(solved:)` (solved when the outcome is `solved`), any
    /// other accepted action as `moved`. Cost: O(chambers) plus a commit's judgement. Deterministic.
    public static func perform(_ action: ColorVaultsAction, on play: inout ColorVaultsPlay) -> PuzzleMoveResult {
        PuzzleMoveResult(action, play.apply(action),
                         reason: { (rejection: ActionRejected) in rejection.reason.rawValue },
                         solved: { (outcome: ColorVaultsPlay.Outcome) in outcome == .solved })
    }

    /// `solved` while `state` is solved, `failed` once it is impossible, nil while open or after a failed check.
    /// Cost: O(1). Deterministic.
    public static func end(of state: VaultPlayState) -> PuzzleEnd? {
        switch state.outcome {
        case .solved: PuzzleEnd.solved
        case .impossible: PuzzleEnd.failed
        case .open, .failedCommit: nil
        }
    }

    /// The moves `state` has spent, 0 … the level's budget for a valid state. Cost: O(1). Deterministic.
    public static func movesSpent(_ state: VaultPlayState) -> Int {
        state.moves
    }

    /// The fingerprint of `state` (level, shifts, moves and outcome; not the tick), 64 lower-case hex digits.
    /// Cost: O(chambers). Deterministic.
    public static func fingerprint(_ state: VaultPlayState) -> String {
        state.fingerprint
    }
}

/// The saved state of Color Vaults, payload schema 2 (see the file header for its exact form and the order of the
/// checks): the shared `PuzzleSave` over ``ColorVaultsGame``, at most 65,536 bytes. Its migration chain
/// (`ColorVaultsSave.migrations`) has the one step 1 → 2, `ColorVaultsSave.migrateOneToTwo(_:)`, which opens the
/// progress's `last` level or "cv-001".
///
/// Cost: O(save size) to encode or decode, plus one replay per kept solution when decoding. Deterministic.
public typealias ColorVaultsSave = PuzzleSave<ColorVaultsGame>

/// The watching mode of Color Vaults: a kept solution (1 … 64 actions) played action by action on a fresh copy of its
/// level (the shared `PuzzleWatching`). Cost: the shared type's. Deterministic.
public typealias VaultWatching = PuzzleWatching<ColorVaultsAction, ColorVaultsPlay>
