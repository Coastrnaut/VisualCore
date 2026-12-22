// NeonMosaicRoutePlay — feature R03-G12-01 T-R03G1201-012 (agent C) (FR-R03G1201-008, 009, 011; User Stories 2 and
// 4; clarification "same hue refused"; spec decisions 3, 4 and 6, §Replay, invalid actions, UI and limits, edge cases
// "non-increasing tick", "budget spent", "restart at the start" and "repeated commit"; data-model.md §Play state;
// contracts/neon-mosaic-route-core.md). One play of a Neon Mosaic Route level: the hue on every open square (the
// level's start arrangement at first), the moves spent, the tick of the last accepted action (none before the first),
// the outcome and the undo and redo lists of (arrangement, moves) snapshots.
// An action — `swap` of two squares, `undo`, `redo`, `restart`, `commit` — is validated in this order (spec §Replay,
// invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick at or
// below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown square (either id is not the
// canonical `r<row>c<column>` of an open square: outside the board, a wall, a sign or leading zero, any other text),
// 4 not adjacent (the two squares are not orthogonal neighbours of `CellGrid.neighbours(of:)`: diagonal, distant,
// across a wall, the same square twice), 5 pinned tile (either square is pinned, the source included), 6 same hue
// (both tiles carry one hue, decision 4), 7 budget exhausted (a swap with every move spent; commit, undo, redo and
// restart are never refused for the budget); undo and redo with an empty list are refused as nothing to undo or redo.
// A refused action changes nothing and carries the cue of spec §Replay, invalid actions.
// An accepted swap exchanges the two hues through `NeonMosaicRouteWave.swapped`, the one swap rule the puzzle also
// uses (the pair normalized to (smaller, larger) square, so a swap named in either order is the same action), spends 1
// move, sets the outcome back to `open` and is recorded in `SnapshotHistory` (which clears redo). A swap is never
// refused for what the new wave does (FR-R03G1201-008): the wave is judged at commit only. Undo and redo exchange
// (arrangement, moves) snapshots and set the outcome to `open`. Restart is always accepted while play is open: it
// records, returns to the start arrangement with 0 moves and `open` (an undoable step, also at the start). Commit
// judges the arrangement with `NeonMosaicRouteWave.judge`: solved and impossible end play; a fork or a stall is
// `failedCommit` and leaves the arrangement, the moves and the history unchanged (commit records nothing), so a
// repeated commit returns the same judgement. Every accepted action sets the last tick to its tick. The play is
// fingerprinted with `CanonicalJSON.fingerprint` without the last tick (as in Sinewave Sculptor). Integers only; no
// clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G1201-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Square ids are `r<row>c<column>` (decimal, no sign, no leading
/// zero), checked only by ``NeonMosaicRoutePlay/apply(_:)``.
public enum NeonMosaicRouteAction: Sendable, Hashable, Codable {
    /// Swaps the tiles of the orthogonally adjacent, unpinned open squares `first` and `second` (ids in either order);
    /// costs 1 move.
    case swap(first: String, second: String, tick: Int)
    /// Restores the snapshot before the last accepted swap, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start arrangement with no move spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the arrangement: solved or impossible end play, a fork or a stall leaves it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .swap(_, _, let tick): tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }
}

/// A refused action: the reason and its cue (spec §Replay, invalid actions). The play is unchanged.
public struct ActionRejected: Error, Sendable, Hashable {
    /// Why an action was refused, in validation order.
    public enum Reason: String, Sendable, Hashable, Codable, CaseIterable {
        /// Any action after the level was solved or reported impossible.
        case levelEnded
        /// The tick is at or below the tick of the last accepted action (or negative before the first).
        case staleTick
        /// A swap id that is not the canonical `r<row>c<column>` of an open square of the level.
        case unknownSquare
        /// A swap of two squares that are not orthogonal neighbours (diagonal, distant, across a wall, the same
        /// square twice).
        case notAdjacent
        /// A swap that moves a pinned tile (the source tile is always pinned).
        case pinnedTile
        /// A swap of two tiles of the same hue (it would change nothing).
        case sameHue
        /// A swap with every move of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The tile shakes (an unknown square, a pair that is not adjacent).
        case shakeTile
        /// The tile shows its lock (a pinned tile).
        case lockTile
        /// The tiles dim (two tiles of the same hue).
        case dimTile
        /// The move budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeTile` for unknownSquare and notAdjacent, `lockTile` for pinnedTile, `dimTile`
        /// for sameHue, `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownSquare, .notAdjacent: self = .shakeTile
            case .pinnedTile: self = .lockTile
            case .sameHue: self = .dimTile
            case .budgetExhausted: self = .flashBudget
            case .levelEnded, .staleTick, .nothingToUndo, .nothingToRedo: self = .none
            }
        }
    }

    /// Why the action was refused.
    public let reason: Reason
    /// The cue of the reason (``Cue/init(reason:)``).
    public let cue: Cue

    /// A refusal of `reason` with its cue of spec §Replay, invalid actions. Exact; cost O(1).
    public init(reason: Reason) {
        self.reason = reason
        self.cue = Cue(reason: reason)
    }
}

/// One play of a Neon Mosaic Route level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(1) plus the arrangement copy, O(open squares), and one judgement (at most 36
/// wave steps) for a commit.
public struct NeonMosaicRoutePlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted swap, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (a fork or a stall, never `solved` or `impossible`). Play
        /// stays open.
        case failedCommit(MosaicJudgement)
        /// A commit solved the level; play has ended.
        case solved
        /// A commit on a level marked `certifiedImpossible`; play has ended.
        case impossible

        /// Whether play has ended (solved or impossible); every action is then refused as `levelEnded`. Exact;
        /// cost O(1).
        public var hasEnded: Bool {
            switch self {
            case .solved, .impossible: true
            case .open, .failedCommit: false
            }
        }

        /// The outcome's canonical text, covered by the play's fingerprint: `open`, `solved`, `impossible`, or
        /// `failedCommit ` followed by the judgement's ``MosaicJudgement/canonicalText`` (`forked:<at>:<squares
        /// joined by ,>` or `stalled:<at>,<covered>`), for example `failedCommit forked:0:1,3` or
        /// `failedCommit stalled:1,2`. Distinct per outcome; exact; cost O(squares).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit " + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G1201-009): every square's hue and the moves spent.
    private struct Snapshot: Sendable, Equatable {
        let arrangement: MosaicArrangement
        let moves: Int
    }

    /// The level being played; never changed by the play.
    public let level: NeonMosaicRouteLevel
    /// The hue on every open square; at first the level's start arrangement.
    public private(set) var arrangement: MosaicArrangement
    /// The moves spent, 0 … the level's budget; at first 0.
    public private(set) var moves: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (arrangement, moves) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start arrangement, no move spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(open squares) plus the level fingerprint.
    public init(level: NeonMosaicRouteLevel) {
        self.level = level
        self.arrangement = level.startArrangement
        self.levelFingerprint = level.fingerprint
    }

    /// Whether an undo would be accepted on a later tick while play is open (the undo list is not empty). Exact;
    /// cost O(1).
    public var canUndo: Bool { history.canUndo }

    /// Whether a redo would be accepted on a later tick while play is open (the redo list is not empty). Exact;
    /// cost O(1).
    public var canRedo: Bool { history.canRedo }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint (key `levelFingerprint`), the hue on every open square in row-major order (key `hues`), the
    /// moves spent (key `moves`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the
    /// undo and redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints
    /// and undo restores an earlier fingerprint exactly. Deterministic on every platform; cost O(open squares).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let hues: [Int]
            let moves: Int
            let outcome: String
        }
        return CanonicalJSON.fingerprint(Covered(levelFingerprint: levelFingerprint, hues: arrangement.hues,
                                                 moves: moves, outcome: outcome.canonicalText))
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownSquare, notAdjacent, pinnedTile, sameHue,
    /// budgetExhausted (swaps only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(open squares), plus one judgement for a commit.
    public mutating func apply(_ action: NeonMosaicRouteAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .swap(let first, let second, _):
            let checked: Result<CellPair, ActionRejected> = Self.checkSwap(level, arrangement, first, second)
            let pair: CellPair
            switch checked {
            case .success(let value): pair = value
            case .failure(let rejection): return .failure(rejection)
            }
            if moves >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
            guard let next = NeonMosaicRouteWave.swapped(level, arrangement, pair) else {
                // Unreachable after the checks above (ids, adjacency, pins and hues); refused rather than trusted.
                return .failure(ActionRejected(reason: .unknownSquare))
            }
            history.record(current)
            restore(Snapshot(arrangement: next, moves: moves + 1), outcome: .open, tick: now)
        case .undo:
            guard let previous = history.undo(from: current) else {
                return .failure(ActionRejected(reason: .nothingToUndo))
            }
            restore(previous, outcome: .open, tick: now)
        case .redo:
            guard let next = history.redo(from: current) else {
                return .failure(ActionRejected(reason: .nothingToRedo))
            }
            restore(next, outcome: .open, tick: now)
        case .restart:
            history.record(current)
            restore(Snapshot(arrangement: level.startArrangement, moves: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, arrangement: arrangement), tick: now)
        }
        return .success(outcome)
    }

    /// The swap named by the ids `first` and `second` at `arrangement`, normalized to (smaller, larger) square, or the
    /// refusal of the first failed check in the order unknownSquare (either id names no open square,
    /// ``NeonMosaicRouteWave/square(_:id:)``), notAdjacent (not orthogonal neighbours, the same square included),
    /// pinnedTile (either square pinned), sameHue (equal hues). The budget is not checked here. Deterministic; cost
    /// O(|ids| + pinned).
    static func checkSwap(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement, _ first: String,
                          _ second: String) -> Result<CellPair, ActionRejected> {
        guard let a = NeonMosaicRouteWave.square(level, id: first),
              let b = NeonMosaicRouteWave.square(level, id: second) else {
            return .failure(ActionRejected(reason: .unknownSquare))
        }
        guard a != b, level.grid.neighbours(of: a).contains(b) else {
            return .failure(ActionRejected(reason: .notAdjacent))
        }
        if level.pinned.contains(a) || level.pinned.contains(b) {
            return .failure(ActionRejected(reason: .pinnedTile))
        }
        let hueA: Int? = NeonMosaicRouteWave.hue(level, arrangement, square: a)
        let hueB: Int? = NeonMosaicRouteWave.hue(level, arrangement, square: b)
        if hueA == hueB { return .failure(ActionRejected(reason: .sameHue)) }
        return .success(CellPair(first: min(a, b), second: max(a, b)))
    }

    /// The outcome a commit gives at `arrangement`: ``NeonMosaicRouteWave/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, a fork or a stall → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: NeonMosaicRouteLevel, arrangement: MosaicArrangement) -> Outcome {
        let judgement: MosaicJudgement = NeonMosaicRouteWave.judge(level, arrangement)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .forked, .stalled: return .failedCommit(judgement)
        }
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(arrangement: arrangement, moves: moves)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        arrangement = snapshot.arrangement
        moves = snapshot.moves
        self.outcome = outcome
        self.tick = tick
    }
}
