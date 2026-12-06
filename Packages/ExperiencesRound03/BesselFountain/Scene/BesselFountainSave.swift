// BesselFountainSave — feature R03-G07-08 T-R03G0708-010, T-R03G0708-014 (agent D) (spec clarifications; research
// D3, D4, D5, D8; data-model.md §BesselFountainSave; contract
// specs/r03-g07-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Bessel Fountain
// (payload schema 2): the game's code prefix, the per-process cache of the bundled catalog (on the shared
// `BundledCatalogCache`) and ``BesselFountainGame``, which supplies the shared `PuzzleSave` (canonical bytes, checked
// decode, migration from schema 1, all generic code in VisualCore) with the Fountain play object, levels, catalog,
// play and kept-solution replay. ``BesselFountainSave`` is `PuzzleSave<BesselFountainGame>`.
//
// Form: one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain dictionaries:
// {"kept":[{"actions":[…],"level":"bf-…","moves":n},…],"level":"bf-…","play":{"aided":false,"lastTick":n,
// "movesSpent":n,"setting":[[mode,level],…],"status":"<canonical status text>"},"progress":{<R03-G07-07 progress
// object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `setting` holds one `[mode, level]` pair
// per slot, in slot order. The status is `FountainStatus.canonicalText` (`playing`, `solved`, `blocked crownUnmet
// <ring>`, `blocked lidContact <lid> <ring>`, `failed noMovesLeft`, `failed impossible`). `kept` is sorted by level
// id; each action is the JSON object `BesselFountainAction`'s own `Codable` gives. Neither the undo history, the
// trace, the hint ladder's level, the watching position, the camera nor the selection is saved; no time, identifier or
// device field exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict; research D4): more than 131,072 raw bytes (Bessel
// Fountain's own `maxSaveBytes`, research D8) → `tooLarge` (before any parsing); not a JSON object or keys other than
// exactly the five → `damaged`; `level` not a string → `damaged`, not a catalog id → `unknownLevel(id)`; a progress
// that fails `FountainProgress.decode` → `damaged`; a level the progress does not open → `lockedLevel(id)`; a play
// object whose keys are not exactly the five or whose `aided` is not a boolean → `damaged` (the shared decode), then
// ``BesselFountainGame/state(from:level:)``: mistyped values (a setting that is not an array of two-integer arrays,
// a tick or move count that is not an integer, a status that is not a string) → `damaged`; a status string that is not
// a canonical status text, or a play `BesselFountainPlay.restoreCheck` finds out of range (research D3) →
// `invalidPlay`; a status a commit there does not give → `statusMismatch`; then the shared kept and settings checks
// (`badSolution(id)`, `badSettings`). A newer schema is refused by the shared migration chain.
//
// Reconciling decode (`PuzzleSave.decodeReconciling(_:catalog:)`, used by the experience core's restore): the same
// checks, except that a kept solution failing a `badSolution` check is dropped and counted (`FountainSolutions
// .reconcile`). The level stays solved either way.
//
// Migration 1 → 2 (`PuzzleSave.migrateOneToTwo`; research D5, T-R03G0708-014, no game code): the R03-G07-07 progress
// object becomes a schema 2 save with that progress unchanged, the level `last` (or "bf-001") at its start setting
// (0 moves, tick 0, `playing`), not aided, the standard settings and no kept solutions; a progress that fails
// `FountainProgress.decode` fails the step.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import BesselFountainCore
import VisualCoreExperience
import VisualCoreMath
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Bessel Fountain's refusals: "r03-g07" (save refusals `r03-g07.save.<case>`, rule refusals
/// `r03-g07.<code>`; research D4, D6).
///
/// Cost: O(1). Deterministic.
public enum FountainCodes: PuzzleCodePrefix {
    /// "r03-g07".
    public static var codePrefix: String { "r03-g07" }
}

/// Why a saved Bessel Fountain state was refused: the shared taxonomy under ``FountainCodes`` (codes
/// `r03-g07.save.<case name>`, for example "r03-g07.save.statusMismatch").
public typealias FountainSaveRefusal = PuzzleSaveRefusal<FountainCodes>

/// The bundled 100-level catalog, loaded and checked once per process (the shared `BundledCatalogCache`), and its id
/// lookups. Internal to the scene target: only the save and the experience core use it.
///
/// Cost: the first use loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum FountainCatalogCache {
    /// The one load of the bundled catalog and its result.
    private static let loaded: BundledCatalogCache<FountainCurriculum, FountainCurriculumError> =
        BundledCatalogCache<FountainCurriculum, FountainCurriculumError>(
            load: { () throws(FountainCurriculumError) -> FountainCurriculum in try FountainCurriculum.load() })

    /// The bundled catalog of this process.
    ///
    /// Cost: O(1) after the first call. Deterministic.
    /// - Throws: the load's `FountainCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(FountainCurriculumError) -> FountainCurriculum {
        try loaded.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: FountainCurriculum) -> BesselFountainLevel? {
        BundledCatalogCache<FountainCurriculum, FountainCurriculumError>.level(
            id, in: catalog.entries, level: { (entry: FountainCurriculumEntry) in entry.level },
            id: { (level: BesselFountainLevel) in level.id })
    }
}

/// Bessel Fountain as a round-three level puzzle of the shared `PuzzleSave` and `PuzzleSession`: its codes, progress
/// rules, actions, levels, bundled catalog, play and play state, the five-key play object (see the file header), its
/// own save size limit and how a play action is carried out.
///
/// Every member is pure and deterministic.
public enum BesselFountainGame: PuzzleSessionGame {
    /// The code prefix "r03-g07".
    public typealias Codes = FountainCodes
    /// The R03-G07-07 progression rules.
    public typealias Rules = FountainLevelRules
    /// One normalized play action.
    public typealias Action = BesselFountainAction
    /// One catalog level.
    public typealias Level = BesselFountainLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = FountainCurriculum
    /// A play of one level.
    public typealias Play = BesselFountainPlay
    /// The saved part of a play.
    public typealias State = BesselFountainState

    /// The largest save Bessel Fountain accepts: 131,072 raw bytes (research D8). The largest honest save (100 levels
    /// solved, every kept solution at its full step budget, every step in its longest form) measures 68,831 bytes
    /// (801 kept actions), above the shared 65,536, so the game doubles the limit; a larger input is refused as
    /// `tooLarge` before any parsing.
    ///
    /// Cost: O(1). Deterministic.
    public static var maxSaveBytes: Int { 131_072 }

    /// The keys of the play object, exactly: "aided", "lastTick", "movesSpent", "setting", "status".
    public static var playKeys: Set<String> { ["aided", "lastTick", "movesSpent", "setting", "status"] }

    /// The bundled catalog of this process (``FountainCatalogCache``). Cost: O(1) after the first call.
    /// - Throws: the catalog's `FountainCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> FountainCurriculum {
        try FountainCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: FountainCurriculum) -> BesselFountainLevel? {
        FountainCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the last tick, the moves spent, the setting (one `[mode, level]` pair per
    /// slot, slot order) and the canonical status text (the level fingerprint is not stored: the level id names it).
    /// Cost: O(slots).
    public static func playObject(_ state: BesselFountainState, aided: Bool) -> [String: Any] {
        let setting: [[Int]] = state.setting.slots.map { (term: DrumTerm) in [term.mode, term.level] }
        return ["aided": aided, "lastTick": state.lastTick, "movesSpent": state.movesSpent, "setting": setting,
                "status": state.status.canonicalText]
    }

    /// The play stored in `object` (exactly ``playKeys``, a boolean "aided"), checked through
    /// `BesselFountainPlay.restoreCheck` (research D3, D4). A setting that is not an array of arrays of exactly two
    /// integers, an integer field that is not an integer, or a status that is not a string is `damaged`; a string that
    /// is not a canonical status text is `invalidPlay` (data-model.md §Play status text). Cost: O(slots) plus one
    /// commit judgement.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for an unknown status text or a play out of range,
    ///   `statusMismatch` for a status a commit there would not give.
    public static func state(from object: [String: Any], level: BesselFountainLevel)
        throws(FountainSaveRefusal) -> BesselFountainState {
        guard let lastTick = StrictJSON.integer(object["lastTick"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let slots = settingTerms(object["setting"]),
              let text = object["status"] as? String else {
            throw .damaged
        }
        guard let status = FountainStatus(canonicalText: text) else { throw .invalidPlay }
        let state: BesselFountainState = BesselFountainState(
            levelFingerprint: level.fingerprint, setting: FountainSetting(slots: slots), movesSpent: movesSpent,
            lastTick: lastTick, status: status)
        try FountainSaveRefusal.check(BesselFountainPlay.restoreCheck(level: level, state: state))
        return state
    }

    /// The terms of a stored setting: one `[mode, level]` pair of JSON integers per slot (each element through
    /// `PuzzleSaveParts.integers`, so `StrictJSON.integer`), or nil when `value` is not an array, an element is not an
    /// array, or a pair does not hold exactly two integers. Ranges are left to `restoreCheck`. Cost: O(slots).
    private static func settingTerms(_ value: Any?) -> [DrumTerm]? {
        guard let list = value as? [Any] else { return nil }
        var terms: [DrumTerm] = []
        for raw in list {
            guard let pair = PuzzleSaveParts.integers(raw), pair.count == 2 else { return nil }
            terms.append(DrumTerm(mode: pair[0], level: pair[1]))
        }
        return terms
    }

    /// A fresh play of `level` at its start (start setting, 0 moves, tick 0, `playing`). Cost: O(slots).
    public static func freshPlay(_ level: BesselFountainLevel) -> BesselFountainPlay {
        BesselFountainPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it (`BesselFountainPlay(level:restoring:)`). Cost: O(slots) plus one commit judgement.
    public static func restoredPlay(_ level: BesselFountainLevel,
                                    _ state: BesselFountainState) -> BesselFountainPlay? {
        BesselFountainPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: BesselFountainPlay) -> BesselFountainState {
        play.state
    }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: BesselFountainPlay) -> BesselFountainLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`FountainSolutions.verifies`). Cost: O(actions × slots) plus one judgement per commit.
    public static func verifies(_ solution: FountainKeptSolution, level: BesselFountainLevel) -> Bool {
        FountainSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`FountainSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [FountainKeptSolution], catalog: FountainCurriculum)
        -> (kept: [FountainKeptSolution], dropped: Int) {
        FountainSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play`: the play's refusal as its `FountainRejectReason` raw value, a commit as
    /// `committed(solved:)` (solved when the play's status is `solved`), any other accepted action as `moved`.
    /// Cost: O(slots) plus a commit's judgement.
    public static func perform(_ action: BesselFountainAction,
                               on play: inout BesselFountainPlay) -> PuzzleMoveResult {
        switch play.apply(action) {
        case .failure(let rejected):
            return .rejected(rejected.reason.rawValue)
        case .success(let state):
            if case .commit = action { return .committed(solved: state.status == .solved) }
            return .moved
        }
    }

    /// `solved` while `state` is solved, `failed` while it has failed, nil while playing or blocked. Cost: O(1).
    public static func end(of state: BesselFountainState) -> PuzzleEnd? {
        switch state.status {
        case .solved: PuzzleEnd.solved
        case .failed: PuzzleEnd.failed
        case .playing, .blocked: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: BesselFountainState) -> Int {
        state.movesSpent
    }

    /// The fingerprint of `state` (level, setting, moves and status; not the tick). Cost: O(slots).
    public static func fingerprint(_ state: BesselFountainState) -> String {
        state.fingerprint
    }
}

/// The saved state of Bessel Fountain, payload schema 2 (see the file header for its exact form and the order of the
/// checks): the shared `PuzzleSave` over ``BesselFountainGame``, at most 131,072 bytes. Its migration chain
/// (`BesselFountainSave.migrations`) has the one step 1 → 2, `BesselFountainSave.migrateOneToTwo(_:)`, which opens the
/// progress's `last` level or "bf-001" (research D5).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias BesselFountainSave = PuzzleSave<BesselFountainGame>

/// The watching mode of Bessel Fountain: a kept solution played action by action on a fresh copy of its level (the
/// shared `PuzzleWatching`).
public typealias FountainWatching = PuzzleWatching<BesselFountainAction, BesselFountainPlay>
