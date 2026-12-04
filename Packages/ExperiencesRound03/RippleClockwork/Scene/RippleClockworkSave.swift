// RippleClockworkSave — feature R03-G02-08 T-R03G0208-014, T-R03G0208-018 (agent G) (FR-R03G0208-001 … 003, 006,
// 011; SC-R03G0208-001 … 003; clarifications 1 … 4, 6, 7, 9; research D5, D6; data-model.md §RippleClockworkSave;
// contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The saved state of Ripple
// Clockwork (payload schema 2), its canonical bytes, its checked decode, the migration from schema 1, the game's code
// prefix and the per-process cache of the bundled catalog. The Ripple twin of Harmonic Helix's save, over the shared
// `StrictJSON`, `PuzzleSaveRefusal`, `KeptSolution` and guide settings form.
// Adoption — feature R03-G03-08 T-R03G0308-008 (agent D): the top object, kept list, kept screening, integers, action
// text and settings parts go through the shared `PuzzleSaveParts`, with the same bytes and refusals.
// Adoption — feature R03-G04-08 T-R03G0408-006 (agent C): the progress object, the progress value and the kept
// solutions' structural check are the shared `PuzzleSaveParts.progressObject`, `progressValue(_:codes:)` and
// `keptIsValid(_:progress:known:)`, with the same bytes and refusals.
//
// Adoption — feature R03-G04-08 T-R03G0408-030 (agent N): the save is the shared `PuzzleSave` over ``ClockGame``
// (`RippleClockworkSave` is `PuzzleSave<ClockGame>`), which is also the game of the shared `PuzzleSession` that holds
// the experience core's state; the same bytes, digests, refusals and refusal order.
//
// Form (clarification 2): one JSON object, keys sorted, no whitespace, written by `StrictJSON.canonical` from plain
// dictionaries: {"kept":[{"actions":[…],"level":"rc-…","moves":n},…],"level":"rc-…","play":{"aided":false,
// "lastTick":n,"movesSpent":n,"ratioIndices":[…],"status":"<canonical status text>","steps":[…]},"progress":
// {<R03-G02-07 progress object>},"settings":{"clues":"system"|"on"|"off","tutorial":true|false}}. `steps` are the dial
// steps in dial order, `ratioIndices` the ratio indices in selector order; the status is its canonical text
// (`playing`, `solved`, `blocked node 0 96`, `blocked volume 215 3 1`, `failed noMovesLeft`, `failed impossible`).
// `kept` is sorted by level id; each action is the JSON object `RippleClockworkAction`'s own `Codable` gives (for
// example {"shift":{"by":1,"selector":0,"tick":3}}). The progress is embedded as the object parsed from its own
// canonical bytes, so re-serialising with sorted keys gives those bytes again. Neither the undo history, the trace,
// the hint ladder's level nor the watching position is saved (clarifications 1, 3 and 9); no time, identifier or
// device field exists.
//
// Decode order (`PuzzleSave.decode(_:catalog:)`, strict): more than 65,536 raw bytes → `tooLarge` (before any parsing);
// not a JSON object, keys other than exactly the five → `damaged`; `level` not a string → `damaged`, not a catalog id →
// `unknownLevel(id)`; a progress that fails `ClockProgress.decode` → `damaged`; a level that the progress does not open
// → `lockedLevel(id)`; a play object whose keys are not exactly the six or whose `aided` is not a boolean (the shared
// check), or whose other values are mistyped or status text is not canonical (`ClockGame.state(from:level:)`) →
// `damaged`; a play that `RippleClockworkPlay.restoreCheck` refuses → `invalidPlay` for a value out of range,
// `statusMismatch` for a status a commit there does not give (clarification 6); a kept list or entry of the wrong shape
// (keys exactly `actions`, `level`, `moves`; actions decodable) → `damaged`; a kept entry out of order or repeated, for
// a level not solved in the progress or outside the catalog, with 0 or more than 64 actions, negative moves or a replay
// that does not solve → `badSolution(id)`; settings not an object with exactly `clues` and `tutorial` → `damaged`, a
// clue choice other than system, on or off or a tutorial value that is not a JSON boolean → `badSettings`. A save of a
// newer schema never reaches this decode: the shared migration chain refuses it.
//
// Reconciling decode (`decodeReconciling(_:catalog:)`, used by the experience core's restore, FR-R03G0208-006): the
// same checks, except that a well-formed kept entry that fails a `badSolution` check is dropped and counted instead of
// refusing the save (a later duplicate is the one dropped), and the survivors are then replayed by
// `ClockSolutions.reconcile`, whose drops are added to the count. The level stays solved either way.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file other than the bundled catalog.
import Foundation
import RippleClockworkCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The code prefix of Ripple Clockwork's refusals: "r03-g02" (save refusals `r03-g02.save.<case>`, rule refusals
/// `r03-g02.<code>`; research D1).
///
/// Cost: O(1). Deterministic.
public enum ClockCodes: PuzzleCodePrefix {
    /// "r03-g02".
    public static var codePrefix: String { "r03-g02" }
}

/// Why a saved Ripple Clockwork state was refused: the shared taxonomy under ``ClockCodes`` (codes
/// `r03-g02.save.<case name>`, for example "r03-g02.save.statusMismatch"; clarification 7).
public typealias ClockSaveRefusal = PuzzleSaveRefusal<ClockCodes>

/// The bundled 100-level catalog, loaded and checked once per process (FR-R03G0208-009), and its id lookups. Internal
/// to the scene target: only the save and the experience core use it.
///
/// Cost: the first call loads and checks the bundled resource; later calls are O(1). Thread-safe (a `static let`).
enum ClockCatalogCache {
    /// The result of the one load of the bundled catalog.
    private static let loaded: Result<ClockCurriculum, ClockCurriculumError> = {
        () -> Result<ClockCurriculum, ClockCurriculumError> in
        do throws(ClockCurriculumError) {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// The bundled catalog of this process.
    ///
    /// - Throws: the load's `ClockCurriculumError` (a damaged bundle), the same error on every call.
    static func catalog() throws(ClockCurriculumError) -> ClockCurriculum {
        switch loaded {
        case .success(let catalog): return catalog
        case .failure(let error): throw error
        }
    }

    /// The level id of catalog number `number`: "rc-" and the number in at least three digits (1 → "rc-001"), the
    /// shared progress rule. Cost: O(1).
    static func id(number: Int) -> String {
        ClockProgress.id(of: number)
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: ClockCurriculum) -> RippleClockworkLevel? {
        for entry in catalog.entries where entry.level.id == id { return entry.level }
        return nil
    }
}

/// Ripple Clockwork as a shared round-three level puzzle: its codes, progress rules, actions, levels, catalog and play,
/// how its play object is written and read, and how a play action is carried out (``PuzzleSave`` and
/// ``PuzzleSession`` are generic over it).
///
/// Every member is pure and deterministic. Cost: as each member states.
public enum ClockGame: PuzzleSessionGame {
    /// The code prefix, "r03-g02".
    public typealias Codes = ClockCodes
    /// The R03-G02-07 progress rules.
    public typealias Rules = ClockLevelRules
    /// A normalized play action.
    public typealias Action = RippleClockworkAction
    /// One catalog level.
    public typealias Level = RippleClockworkLevel
    /// The bundled 100-level catalog.
    public typealias Catalog = ClockCurriculum
    /// A play of one level.
    public typealias Play = RippleClockworkPlay
    /// The saved part of a play.
    public typealias State = RippleClockworkState

    /// The keys of the play object, exactly.
    public static var playKeys: Set<String> { ["aided", "lastTick", "movesSpent", "ratioIndices", "status", "steps"] }

    /// The bundled catalog of this process (``ClockCatalogCache``).
    /// - Throws: the load's `ClockCurriculumError`, the same error on every call.
    public static func loadCatalog() throws -> ClockCurriculum {
        try ClockCatalogCache.catalog()
    }

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    public static func level(_ id: String, in catalog: ClockCurriculum) -> RippleClockworkLevel? {
        ClockCatalogCache.level(id, in: catalog)
    }

    /// The play object: the dial steps, the ratio indices, the moves spent, the last tick, the canonical status text
    /// and the aided flag (the level fingerprint is not stored: the level id names it). Cost: O(controls).
    public static func playObject(_ state: RippleClockworkState, aided: Bool) -> [String: Any] {
        ["aided": aided, "lastTick": state.lastTick, "movesSpent": state.movesSpent,
         "ratioIndices": state.settings.ratioIndices, "status": statusText(state.status),
         "steps": state.settings.dialSteps]
    }

    /// The play stored in `object` (keys exactly ``playKeys``, `aided` a boolean: the shared checks), rebuilt and
    /// checked through `RippleClockworkPlay.restoreCheck` (research D4). Cost: O(controls).
    /// - Throws: `damaged` for a mistyped value or a status text that is not canonical, `invalidPlay` for a value out
    ///   of range, `statusMismatch` for a status a commit there does not give.
    public static func state(from object: [String: Any], level: RippleClockworkLevel)
        throws(ClockSaveRefusal) -> RippleClockworkState {
        guard let lastTick = StrictJSON.integer(object["lastTick"]),
              let movesSpent = StrictJSON.integer(object["movesSpent"]),
              let ratioIndices = PuzzleSaveParts.integers(object["ratioIndices"]),
              let steps = PuzzleSaveParts.integers(object["steps"]),
              let text = object["status"] as? String, let status = parsedStatus(text) else {
            throw .damaged
        }
        let state: RippleClockworkState = RippleClockworkState(
            levelFingerprint: level.fingerprint, settings: ClockSettings(dialSteps: steps, ratioIndices: ratioIndices),
            movesSpent: movesSpent, lastTick: lastTick, status: status)
        switch RippleClockworkPlay.restoreCheck(level: level, state: state) {
        case .valid: return state
        case .invalidPlay: throw .invalidPlay
        case .statusMismatch: throw .statusMismatch
        }
    }

    /// The encoder of the JSON forms of statuses: sorted keys, unescaped slashes (actions go through the shared
    /// `PuzzleSaveParts`, which uses the same form).
    static func encoder() -> JSONEncoder {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// The canonical text of `status`, as the status's own `Codable` writes it (for example "blocked node 0 96").
    static func statusText(_ status: ClockStatus) -> String {
        guard let data = try? encoder().encode([status]),
              let list = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String],
              let text = list.first else { return "" }
        return text
    }

    /// The status of a canonical text, or nil when `text` is not exactly the canonical text of a status (a text the
    /// status's decoder accepts but writes differently, such as "blocked node 00 96", is refused too).
    static func parsedStatus(_ text: String) -> ClockStatus? {
        guard let data = try? JSONSerialization.data(withJSONObject: [text], options: []),
              let list = try? JSONDecoder().decode([ClockStatus].self, from: data),
              let parsed = list.first, statusText(parsed) == text else { return nil }
        return parsed
    }

    /// A play of `level` at its start (start settings, 0 moves, tick 0, `playing`). Cost: O(controls).
    public static func freshPlay(_ level: RippleClockworkLevel) -> RippleClockworkPlay {
        RippleClockworkPlay(level: level)
    }

    /// A play of `level` continuing at `state` with empty undo and redo, or nil when `state` is not a valid play of
    /// it. Cost: O(controls).
    public static func restoredPlay(_ level: RippleClockworkLevel, _ state: RippleClockworkState)
        -> RippleClockworkPlay? {
        RippleClockworkPlay(level: level, restoring: state)
    }

    /// The current state of `play`. Cost: O(1).
    public static func state(of play: RippleClockworkPlay) -> RippleClockworkState { play.state }

    /// The level `play` plays. Cost: O(1).
    public static func level(of play: RippleClockworkPlay) -> RippleClockworkLevel { play.level }

    /// Whether `solution` replays on a fresh play of `level` to a solve (``ClockSolutions/verifies(_:level:)``).
    public static func verifies(_ solution: ClockKeptSolution, level: RippleClockworkLevel) -> Bool {
        ClockSolutions.verifies(solution, level: level)
    }

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed
    /// (``ClockSolutions/reconcile(_:catalog:)``).
    public static func reconcile(_ kept: [ClockKeptSolution], catalog: ClockCurriculum)
        -> (kept: [ClockKeptSolution], dropped: Int) {
        ClockSolutions.reconcile(kept, catalog: catalog)
    }

    /// Applies `action` to `play`: the play's refusal as its `RejectReason` raw value (nothing changed), an accepted
    /// commit as `committed` (solved when the play's status is `solved`), any other accepted action as `moved`.
    /// Cost: O(controls), plus one judgement for a commit.
    public static func perform(_ action: RippleClockworkAction, on play: inout RippleClockworkPlay)
        -> PuzzleMoveResult {
        switch play.apply(action) {
        case .failure(let rejected):
            return .rejected(rejected.reason.rawValue)
        case .success(let state):
            if case .commit = action { return .committed(solved: state.status == .solved) }
            return .moved
        }
    }

    /// `solved` for a solved play, `failed` for a failed one, nil while playing or blocked. Cost: O(1).
    public static func end(of state: RippleClockworkState) -> PuzzleEnd? {
        switch state.status {
        case .solved: .solved
        case .failed: .failed
        case .playing, .blocked: nil
        }
    }

    /// The moves `state` has spent. Cost: O(1).
    public static func movesSpent(_ state: RippleClockworkState) -> Int { state.movesSpent }

    /// The play fingerprint (level, settings, moves and status; not the last tick). Cost: O(controls).
    public static func fingerprint(_ state: RippleClockworkState) -> String { state.fingerprint }
}

/// The saved state of Ripple Clockwork, payload schema 2 (FR-R03G0208-001; see the file header for its exact form):
/// the shared ``PuzzleSave`` over ``ClockGame``, with `schema` 2, `maxBytes` 65,536, `keys`, the values `level`,
/// `play`, `aided`, `progress`, `kept` and `settings`, `encoded()`, `jsonObject()`, `decode(_:catalog:)`,
/// `decodeReconciling(_:catalog:)` and `migrateOneToTwo(_:)` (research D6).
///
/// Cost: O(save size) to encode or decode. Deterministic.
public typealias RippleClockworkSave = PuzzleSave<ClockGame>
