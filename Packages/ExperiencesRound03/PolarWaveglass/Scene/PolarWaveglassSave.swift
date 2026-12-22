// PolarWaveglassSave — feature R03-G09-08 T-R03G0908-011, T-R03G0908-015 (agent D) (spec clarifications; research D3,
// D4, D5, D8; data-model.md §PolarWaveglassSave; contract
// specs/r03-g09-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Polar Waveglass
// (payload schema 2): the game's code prefix, the per-process cache of the bundled catalog (on the shared
// `BundledCatalogCache`) and ``PolarWaveglassGame``, which supplies the shared `PuzzleSave` (canonical bytes, checked
// decode, migration from schema 1, all generic code in VisualCore) with the Polar play object, levels, catalog, play
// and kept-solution replay. ``PolarWaveglassSave`` is `PuzzleSave<PolarWaveglassGame>`.
//
// Form: one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain dictionaries:
// {"kept":[{"actions":[…],"level":"pw-…","moves":n},…],"level":"pw-…","play":{"aided":false,"amplitudes":[…],
// "lastTick":n|null,"moves":n,"outcome":"<canonical outcome text>","petals":[…],"twists":[…]},"progress":{<R03-G09-07
// progress object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `petals`, `amplitudes` and
// `twists` hold one value per lens in lens order. `lastTick` is `null` before the play's first accepted action (a
// fresh play, so a migrated save too). The outcome is `PolarWaveglassPlay.Outcome.canonicalText` (`open`, `solved`,
// `impossible`, `failedCommit gateMissed:<gate>`, `failedCommit crestOutsideWindow:<gate>,<radius>`, `failedCommit
// strayCrest:<spoke>,<radius>`, `failedCommit shardCrossed:<shard>,<low>,<high>`). `kept` is sorted by level id; each
// action is the JSON object `PolarWaveglassAction`'s own `Codable` gives. Neither the undo history, the trace, the
// hint ladder's level, the watching position, the camera nor the selection is saved; no time, identifier or device
// field exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict; research D4): more than 65,536 raw bytes (the shared limit;
// Polar Waveglass declares no `maxSaveBytes`, research D8) → `tooLarge` (before any parsing); not a JSON object or
// keys other than exactly the five → `damaged`; `level` not a string → `damaged`, not a catalog id →
// `unknownLevel(id)`; a progress that fails `PolarProgress.decode` → `damaged`; a level the progress does not open →
// `lockedLevel(id)`; a play object whose keys are not exactly the seven or whose `aided` is not a boolean → `damaged`
// (the shared decode), then ``PolarWaveglassGame/state(from:level:)``: mistyped values (petals, amplitudes or twists
// not an array of integers, a move count that is not an integer, a tick that is neither `null` nor an integer, an
// outcome that is not a string) → `damaged`; an outcome string that is not a canonical outcome text, or a play
// `PolarWaveglassPlay.restoreCheck` finds out of range (research D3) → `invalidPlay`; an outcome a commit there does
// not give → `statusMismatch`; then the shared kept and settings checks (`badSolution(id)`, `badSettings`). A newer
// schema is refused by the shared migration chain.
//
// Reconciling decode (`PuzzleSave.decodeReconciling(_:catalog:)`, used by the experience core's restore): the same
// checks, except that a kept solution failing a `badSolution` check is dropped and counted (`PolarSolutions
// .reconcile`). The level stays solved either way.
//
// Migration 1 → 2 (`PuzzleSave.migrateOneToTwo`; research D5, T-R03G0908-015, no game code): the R03-G09-07 progress
// object becomes a schema 2 save with that progress unchanged, the level `last` (or "pw-001") at its start setting
// (0 moves, tick `null`, `open`), not aided, the standard settings and no kept solutions; a progress that fails
// `PolarProgress.decode` fails the step.
//
// Integers, booleans, null and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import PolarWaveglassCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Polar Waveglass's refusals: "r03-g09" (save refusals `r03-g09.save.<case>`, rule refusals
/// `r03-g09.<code>`; research D4, D6).
///
/// Cost: O(1). Deterministic.
public enum PolarCodes: PuzzleCodePrefix {
    /// "r03-g09".
    public static var codePrefix: String { "r03-g09" }
}

/// Why a saved Polar Waveglass state was refused: the shared taxonomy under ``PolarCodes`` (codes
/// `r03-g09.save.<case name>`, for example "r03-g09.save.statusMismatch").
public typealias PolarSaveRefusal = PuzzleSaveRefusal<PolarCodes>

/// The bundled 100-level catalog, loaded and checked once per process (the shared `BundledCatalogCache`), and its id
/// lookups. Internal to the scene target: only the save and the experience core use it.
///
/// Cost: the first use loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum PolarCatalogCache {
    /// The one load of the bundled catalog and its result.
    private static let loaded: BundledCatalogCache<PolarCurriculum, PolarCurriculumError> =
        BundledCatalogCache<PolarCurriculum, PolarCurriculumError>(
            load: { () throws(PolarCurriculumError) -> PolarCurriculum in try PolarCurriculum.load() })

    /// The bundled catalog of this process.
    ///
    /// Cost: O(1) after the first call. Deterministic.
    /// - Throws: the load's `PolarCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(PolarCurriculumError) -> PolarCurriculum {
        try loaded.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: PolarCurriculum) -> PolarWaveglassLevel? {
        BundledCatalogCache<PolarCurriculum, PolarCurriculumError>.level(
            id, in: catalog.entries, level: { (entry: PolarCurriculumEntry) in entry.level },
            id: { (level: PolarWaveglassLevel) in level.id })
    }
}

/// Polar Waveglass as a round-three level puzzle of the shared `PuzzleSave` and `PuzzleSession`: its codes, progress
/// rules, actions, levels, bundled catalog, play and play state, the seven-key play object (see the file header) and
/// how a play action is carried out. It keeps the shared save limit of 65,536 bytes (research D8).
///
/// Every member is pure and deterministic.
public enum PolarWaveglassGame: PuzzleSessionGame {
    /// The code prefix "r03-g09".
    public typealias Codes = PolarCodes
    /// The R03-G09-07 progression rules.
    public typealias Rules = PolarLevelRules
    /// One normalized play action.
    public typealias Action = PolarWaveglassAction
    /// One catalog level.
    public typealias Level = PolarWaveglassLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = PolarCurriculum
    /// A play of one level.
    public typealias Play = PolarWaveglassPlay
    /// The saved part of a play.
    public typealias State = PolarPlayState

    /// The keys of the play object, exactly: "aided", "amplitudes", "lastTick", "moves", "outcome", "petals",
    /// "twists".
    ///
    /// Cost: O(1). Deterministic.
    public static var playKeys: Set<String> {
        ["aided", "amplitudes", "lastTick", "moves", "outcome", "petals", "twists"]
    }

    /// The bundled catalog of this process (``PolarCatalogCache``). Cost: O(1) after the first call.
    /// - Throws: the catalog's `PolarCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> PolarCurriculum {
        try PolarCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: PolarCurriculum) -> PolarWaveglassLevel? {
        PolarCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the amplitudes (lens order), the last tick (`null` before the first accepted
    /// action), the moves spent, the canonical outcome text, the petals and the twists (lens order); the level
    /// fingerprint is not stored (the level id names it). Cost: O(lenses). Deterministic.
    public static func playObject(_ state: PolarPlayState, aided: Bool) -> [String: Any] {
        let lastTick: Any = state.lastTick.map { (tick: Int) -> Any in tick } ?? NSNull()
        return ["aided": aided, "amplitudes": state.setting.amplitudes, "lastTick": lastTick, "moves": state.moves,
                "outcome": state.outcome.canonicalText, "petals": state.setting.petals,
                "twists": state.setting.twists]
    }

    /// The play stored in `object` (exactly ``playKeys``, a boolean "aided"), checked through
    /// `PolarWaveglassPlay.restoreCheck` (research D3, D4). Petals, amplitudes or twists that are not an array of
    /// JSON integers (`PuzzleSaveParts.integers`), a move count that is not an integer, a tick that is neither `null`
    /// nor an integer, or an outcome that is not a string is `damaged`; a string that is not a canonical outcome text
    /// is `invalidPlay` (data-model.md §Outcome text).
    /// Cost: O(lenses) plus one commit judgement. Deterministic.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for an unknown outcome text or a play out of range,
    ///   `statusMismatch` for an outcome a commit there would not give.
    public static func state(from object: [String: Any], level: PolarWaveglassLevel)
        throws(PolarSaveRefusal) -> PolarPlayState {
        guard let petals = PuzzleSaveParts.integers(object["petals"]),
              let amplitudes = PuzzleSaveParts.integers(object["amplitudes"]),
              let twists = PuzzleSaveParts.integers(object["twists"]),
              let moves = StrictJSON.integer(object["moves"]),
              let text = object["outcome"] as? String else {
            throw .damaged
        }
        let lastTick: Int?
        if object["lastTick"] is NSNull {
            lastTick = nil
        } else if let tick = StrictJSON.integer(object["lastTick"]) {
            lastTick = tick
        } else {
            throw .damaged
        }
        guard let outcome = PolarWaveglassPlay.Outcome(canonicalText: text) else { throw .invalidPlay }
        let state: PolarPlayState = PolarPlayState(
            levelFingerprint: level.fingerprint,
            setting: PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists),
            moves: moves, lastTick: lastTick, outcome: outcome)
        try PolarSaveRefusal.check(PolarWaveglassPlay.restoreCheck(level: level, state: state))
        return state
    }

    /// A fresh play of `level` at its start (start setting, 0 moves, no tick, `open`). Cost: O(lenses).
    public static func freshPlay(_ level: PolarWaveglassLevel) -> PolarWaveglassPlay {
        PolarWaveglassPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it (`PolarWaveglassPlay(level:restoring:)`). Cost: O(lenses) plus one commit judgement.
    public static func restoredPlay(_ level: PolarWaveglassLevel, _ state: PolarPlayState) -> PolarWaveglassPlay? {
        PolarWaveglassPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: PolarWaveglassPlay) -> PolarPlayState {
        play.state
    }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: PolarWaveglassPlay) -> PolarWaveglassLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`PolarSolutions.verifies`). Cost: O(actions × lenses) plus one judgement per commit.
    public static func verifies(_ solution: PolarKeptSolution, level: PolarWaveglassLevel) -> Bool {
        PolarSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`PolarSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [PolarKeptSolution], catalog: PolarCurriculum)
        -> (kept: [PolarKeptSolution], dropped: Int) {
        PolarSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play` through the shared `PuzzleMoveResult` builder: the play's refusal as its
    /// `ActionRejected.Reason` raw value, a commit as `committed(solved:)` (solved when the outcome is `solved`), any
    /// other accepted action as `moved`. Cost: O(lenses) plus a commit's judgement.
    public static func perform(_ action: PolarWaveglassAction, on play: inout PolarWaveglassPlay) -> PuzzleMoveResult {
        PuzzleMoveResult(action, play.apply(action),
                         reason: { (rejection: ActionRejected) in rejection.reason.rawValue },
                         solved: { (outcome: PolarWaveglassPlay.Outcome) in outcome == .solved })
    }

    /// `solved` while `state` is solved, `failed` once it is impossible, nil while open or after a failed commit.
    /// Cost: O(1).
    public static func end(of state: PolarPlayState) -> PuzzleEnd? {
        switch state.outcome {
        case .solved: PuzzleEnd.solved
        case .impossible: PuzzleEnd.failed
        case .open, .failedCommit: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: PolarPlayState) -> Int {
        state.moves
    }

    /// The fingerprint of `state` (level, petals, amplitudes, twists, moves and outcome; not the tick).
    /// Cost: O(lenses).
    public static func fingerprint(_ state: PolarPlayState) -> String {
        state.fingerprint
    }
}

/// The saved state of Polar Waveglass, payload schema 2 (see the file header for its exact form and the order of the
/// checks): the shared `PuzzleSave` over ``PolarWaveglassGame``, at most 65,536 bytes. Its migration chain
/// (`PolarWaveglassSave.migrations`) has the one step 1 → 2, `PolarWaveglassSave.migrateOneToTwo(_:)`, which opens
/// the progress's `last` level or "pw-001" (research D5).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias PolarWaveglassSave = PuzzleSave<PolarWaveglassGame>

/// The watching mode of Polar Waveglass: a kept solution played action by action on a fresh copy of its level (the
/// shared `PuzzleWatching`).
public typealias PolarWatching = PuzzleWatching<PolarWaveglassAction, PolarWaveglassPlay>
