// PrismSymphonySave — feature R03-G03-08 T-R03G0308-014, T-R03G0308-018 (agent G) (clarifications 1 … 5; research
// D1, D4, D5, D10; data-model.md §PrismSymphonySave; contract specs/r03-g03-08-persistence-privacy-and-offline-pai/
// contracts/persistence.md; plan.md §Fail-closed paths). The saved state of Prism Symphony (payload schema 2), its
// canonical bytes, its checked decode, the migration from schema 1, the game's code prefix and the per-process cache
// of the bundled catalog. The Prism twin of Ripple Clockwork's save, built on the shared `PuzzleSaveParts`,
// `StrictJSON`, `PuzzleSaveRefusal`, `KeptSolution` and guide settings form instead of a copy of Ripple's helpers.
// Adoption — feature R03-G04-08 T-R03G0408-006 (agent C): the progress object, the progress value and the kept
// solutions' structural check are the shared `PuzzleSaveParts.progressObject`, `progressValue(_:codes:)` and
// `keptIsValid(_:progress:known:)`, with the same bytes and refusals.
// Adoption — feature R03-G04-08 T-R03G0408-030 (agent J): the generic save (encoding, both decodes, the migration)
// was lifted into VisualCore's `PuzzleSave`; `PrismSymphonySave` is now `PuzzleSave<PrismSymphonyGame>`, and
// `PrismSymphonyGame` supplies the Prism parts (the play object, its reader, the catalog, the play and the kept
// solutions' replay), with the same bytes, digests and refusals.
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
// Decode order (`decode(_:catalog:)`, strict; the shared `PuzzleSave.parse` with the Prism reader
// `PrismSymphonyGame.state(from:level:)`): more than 65,536 raw bytes → `tooLarge` (before any parsing); not a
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
/// target: only the save, the experience core and the scenarios use it.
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

/// Prism Symphony as a shared round-three level puzzle: the parts ``PrismSymphonySave`` (VisualCore's `PuzzleSave`)
/// and the experience core's `PuzzleSession` need — the code prefix, the progress rules, the bundled catalog, the
/// play object and its checked reader, the play, its actions and the kept solutions' replay.
///
/// Every member is pure and deterministic. Caseless.
public enum PrismSymphonyGame: PuzzleSessionGame {
    /// The code prefix: ``PrismCodes`` ("r03-g03").
    public typealias Codes = PrismCodes
    /// The R03-G03-07 progression rules.
    public typealias Rules = PrismLevelRules
    /// One normalized play action.
    public typealias Action = PrismSymphonyAction
    /// One catalog level.
    public typealias Level = PrismSymphonyLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = PrismCurriculum
    /// A play of one level.
    public typealias Play = PrismSymphonyPlay
    /// The saved part of a play: prism indices, moves spent, last tick, status and the level fingerprint.
    public typealias State = PrismSymphonyState

    /// The keys of the play object, exactly: "aided", "indices", "lastTick", "movesSpent", "status".
    public static var playKeys: Set<String> { ["aided", "indices", "lastTick", "movesSpent", "status"] }

    /// The bundled catalog, loaded and checked once per process (`PrismCatalogCache`).
    /// - Throws: the load's `PrismCurriculumError` (a damaged bundle).
    public static func loadCatalog() throws -> PrismCurriculum {
        try PrismCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: PrismCurriculum) -> PrismSymphonyLevel? {
        PrismCatalogCache.level(id, in: catalog)
    }

    /// The play object: the aided flag, the prism indices, the last tick, the moves spent and the canonical status
    /// text (the level fingerprint is not stored: the level id names it). Cost: O(prisms).
    public static func playObject(_ state: PrismSymphonyState, aided: Bool) -> [String: Any] {
        ["aided": aided, "indices": state.settings.indices, "lastTick": state.lastTick,
         "movesSpent": state.movesSpent, "status": state.status.canonicalText]
    }

    /// The state stored in `object` (keys exactly ``playKeys``, a boolean "aided", both checked by the shared
    /// parse), rebuilt and checked through `PrismSymphonyPlay.restoreCheck` (research D3, D4). Cost: O(prisms) plus
    /// one judgement.
    /// - Throws: `damaged` for mistyped indices, tick, moves or status; `invalidPlay` for a status string that is not a
    ///   canonical status text (data-model.md §Play status text) or a play out of range; `statusMismatch` for a status
    ///   a commit there does not give.
    public static func state(from object: [String: Any], level: PrismSymphonyLevel)
        throws(PrismSaveRefusal) -> PrismSymphonyState {
        guard let indices = PuzzleSaveParts.integers(object["indices"]),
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
        case .valid: return state
        case .invalidPlay: throw .invalidPlay
        case .statusMismatch: throw .statusMismatch
        }
    }

    /// A fresh play of `level` at its start settings (0 moves, tick 0, `playing`). Cost: O(prisms).
    public static func freshPlay(_ level: PrismSymphonyLevel) -> PrismSymphonyPlay {
        PrismSymphonyPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when
    /// `PrismSymphonyPlay.restoreCheck` refuses `state`. Cost: O(prisms) plus one judgement.
    public static func restoredPlay(_ level: PrismSymphonyLevel, _ state: PrismSymphonyState) -> PrismSymphonyPlay? {
        PrismSymphonyPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: PrismSymphonyPlay) -> PrismSymphonyState {
        play.state
    }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: PrismSymphonyPlay) -> PrismSymphonyLevel {
        play.level
    }

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves
    /// (`PrismSolutions.verifies`). Cost: O(actions × prisms) plus the commits' judgements.
    public static func verifies(_ solution: PrismKeptSolution, level: PrismSymphonyLevel) -> Bool {
        PrismSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (`PrismSolutions.reconcile`). Cost: O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [PrismKeptSolution], catalog: PrismCurriculum)
        -> (kept: [PrismKeptSolution], dropped: Int) {
        PrismSolutions.reconcile(kept, catalog: catalog)
    }

    /// Carries out `action` on `play`: the play's refusal as its `RejectReason` raw value (nothing changed), an
    /// accepted commit as `committed` (solved when the new status is `solved`), any other accepted action as `moved`.
    /// Cost: O(prisms), plus one judgement for a commit.
    public static func perform(_ action: PrismSymphonyAction, on play: inout PrismSymphonyPlay) -> PuzzleMoveResult {
        switch play.apply(action) {
        case .failure(let rejected):
            return .rejected(rejected.reason.rawValue)
        case .success(let state):
            if case .commit = action { return .committed(solved: state.status == .solved) }
            return .moved
        }
    }

    /// `solved` for a solved status, `failed` for a failed one, nil while playing or blocked. Cost: O(1).
    public static func end(of state: PrismSymphonyState) -> PuzzleEnd? {
        switch state.status {
        case .solved: .solved
        case .failed: .failed
        case .playing, .blocked: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: PrismSymphonyState) -> Int {
        state.movesSpent
    }

    /// The play fingerprint of `state` (not the last tick, not the undo history). Cost: O(prisms).
    public static func fingerprint(_ state: PrismSymphonyState) -> String {
        state.fingerprint
    }
}

/// The saved state of Prism Symphony, payload schema 2 (clarification 1; see the file header for its exact form):
/// the shared `PuzzleSave` over ``PrismSymphonyGame`` (schema 2, at most 65,536 bytes, the five keys, the memberwise
/// `init(level:play:aided:progress:kept:settings:)`, `encoded()`, `jsonObject()`, `decode(_:catalog:)`,
/// `decodeReconciling(_:catalog:)` and `migrateOneToTwo(_:)`).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias PrismSymphonySave = PuzzleSave<PrismSymphonyGame>
