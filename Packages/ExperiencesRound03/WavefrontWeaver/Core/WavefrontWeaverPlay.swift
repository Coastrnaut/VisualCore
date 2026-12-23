// WavefrontWeaverPlay — feature R03-G18-01 T-R03G1801-012 (agent C) (FR-R03G1801-008, 009, 011; User Stories 2 and
// 4; SC-R03G1801-003, 005; spec §Replay, invalid actions, UI and limits and its edge cases; data-model.md
// §WavefrontWeaverPlay; contracts/wavefront-weaver-core.md). One play of a Wavefront Weaver level: the cell and phase
// of every source (the level's start state at first), the steps spent, the tick of the last accepted action (none
// before the first), the outcome and the undo and redo lists of (state, steps) snapshots.
// An action — `move` of one source along an axis, `turn` of one source's phase, `undo`, `redo`, `restart`, `commit` —
// is validated in this order (spec §Replay, invalid actions): 1 level ended (any action once the outcome is solved or
// impossible), 2 stale tick (a tick at or below the last accepted tick; the first action may carry any tick ≥ 0),
// 3 unknown source (the id is not the canonical `s<k>` of a source 0 … n − 1 of the level), 4 bad direction (an axis
// outside 0 … 5 for a move, a step other than +1 or −1 for a turn), 5 anchored source (a move) or locked phase (a
// turn), 6 blocked cell (a move into a rock, another source or out of the lattice), 7 budget exhausted (a move or turn
// with every step spent; commit, undo, redo and restart are never refused for the budget); undo and redo with an empty
// list are refused as nothing to undo or redo. A refused action changes nothing and carries the cue of spec §Replay,
// invalid actions.
// An accepted move or turn goes through `WavefrontWeaverField.applied`, the one transition rule the puzzle also uses
// (so play and puzzle agree), spends 1 step, sets the outcome back to `open` and is recorded in `SnapshotHistory`
// (which clears redo). A move or turn is never refused for what the field then shows: a target it darkens or a
// forbidden cell it sets burning is judged at commit only. Undo and redo exchange (state, steps) snapshots and set the
// outcome to `open`. Restart is always accepted while play is open: it records, returns to the start state with 0
// steps and `open` (an undoable step, also at the start). Commit judges the state with `WavefrontWeaverField.judge`:
// woven and impossible end play; `unwoven` is `failedCommit` and leaves the state, the steps and the history unchanged
// (commit records nothing), so a repeated commit returns the same judgement. Every accepted action sets the last tick
// to its tick. The play is fingerprinted with `CanonicalJSON.fingerprint` without the last tick (as in Photon Orchard).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G1801-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Source ids are `s<k>` (source k, 0 … n − 1), k decimal with no
/// sign and no leading zero, checked only by ``WavefrontWeaverPlay/apply(_:)``.
public enum WavefrontWeaverAction: Sendable, Hashable, Codable {
    /// Moves the movable source `source` one cell along the axis whose `LatticeAxis` raw value is `axis` (0 … 5: +x,
    /// +y, +z, −x, −y, −z); costs 1 step.
    case move(source: String, axis: Int, tick: Int)
    /// Turns the tunable source `source`'s phase dial one twelfth: `direction` +1 or −1 (wrapping 11 ↔ 0); costs 1
    /// step.
    case turn(source: String, direction: Int, tick: Int)
    /// Restores the snapshot before the last accepted move, turn, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start state with no step spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the state: woven or impossible end play, an unwoven contour leaves it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .move(_, _, let tick), .turn(_, _, let tick): tick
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
        /// A move or turn id that is not the canonical `s<k>` of a source 0 … n − 1 of the level.
        case unknownSource
        /// A move whose axis is outside 0 … 5, or a turn whose direction is not +1 or −1.
        case badDirection
        /// A move of an anchored source.
        case anchoredSource
        /// A turn of a locked phase dial.
        case lockedPhase
        /// A move into a rock, onto another source or out of the lattice.
        case blockedCell
        /// A move or turn with every step of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The source shakes (an unknown source, a bad direction).
        case shakeSource
        /// The source shows its lock (an anchored source, a locked phase).
        case lockSource
        /// The blocked cell bumps (a rock, another source or the lattice edge).
        case bumpCell
        /// The step budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeSource` for unknownSource and badDirection, `lockSource` for anchoredSource and
        /// lockedPhase, `bumpCell` for blockedCell, `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost
        /// O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownSource, .badDirection: self = .shakeSource
            case .anchoredSource, .lockedPhase: self = .lockSource
            case .blockedCell: self = .bumpCell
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

/// One play of a Wavefront Weaver level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(sources + |id|) plus the free-cell test of a move (at most 32 candidate moves)
/// and, for a commit, one judgement (at most 8 + 8 marked cells of at most 4 arrivals each).
public struct WavefrontWeaverPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted move, turn, undo, redo or restart.
        case open
        /// The last commit did not weave the contour; its judgement (always `unwoven`, never `woven` or
        /// `impossible`). Play stays open.
        case failedCommit(WeaveJudgement)
        /// A commit wove the contour; play has ended.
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

        /// The outcome's canonical text, covered by the play's fingerprint (contract §Texts): `open`, `solved`,
        /// `impossible`, or `failedCommit:` followed by the judgement's ``WeaveJudgement/canonicalText``
        /// (`unwoven:<missing>:<burning>`), for example `failedCommit:unwoven:0,1,2:`. Distinct per outcome; exact;
        /// cost O(targets + forbidden cells).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G1801-009): every source's cell and phase and the steps spent.
    private struct Snapshot: Sendable, Equatable {
        let state: WeaveState
        let moves: Int
    }

    /// The level being played; never changed by the play.
    public let level: WavefrontWeaverLevel
    /// The cell and phase of every source, one each per source in stored order; at first the level's start state.
    public private(set) var state: WeaveState
    /// The steps spent, 0 … the level's budget; at first 0.
    public private(set) var moves: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (state, steps) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start state, no step spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(sources) plus the level fingerprint.
    public init(level: WavefrontWeaverLevel) {
        self.level = level
        self.state = level.startState
        self.levelFingerprint = level.fingerprint
    }

    /// Whether an undo would be accepted on a later tick while play is open (the undo list is not empty). Exact;
    /// cost O(1).
    public var canUndo: Bool { history.canUndo }

    /// Whether a redo would be accepted on a later tick while play is open (the redo list is not empty). Exact;
    /// cost O(1).
    public var canRedo: Bool { history.canRedo }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint (key `levelFingerprint`), the state's ``WeaveState/line`` (key `state`), the steps spent (key
    /// `moves`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the undo and redo lists
    /// are excluded, so the same accepted actions on different ticks give the same fingerprints and undo restores an
    /// earlier fingerprint exactly. Deterministic on every platform; cost O(sources + targets + forbidden cells).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let state: String
            let moves: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, state: state.line, moves: moves,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownSource, badDirection, anchoredSource or
    /// lockedPhase, blockedCell (moves only), budgetExhausted (moves and turns only); then nothingToUndo or
    /// nothingToRedo for an undo or redo with an empty list. Deterministic; cost O(sources + |id|), plus one
    /// judgement for a commit.
    public mutating func apply(_ action: WavefrontWeaverAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .move(let source, let axis, _):
            switch Self.checkMove(level, state, source, axis) {
            case .success(let next): return spend(next, tick: now)
            case .failure(let rejection): return .failure(rejection)
            }
        case .turn(let source, let direction, _):
            switch Self.checkTurn(level, state, source, direction) {
            case .success(let next): return spend(next, tick: now)
            case .failure(let rejection): return .failure(rejection)
            }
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
            restore(Snapshot(state: level.startState, moves: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, state: state), tick: now)
        }
        return .success(outcome)
    }

    /// The canonical source index named by `id`, or nil unless it is `s<k>` of a source 0 … n − 1 of `level`
    /// (``WavefrontWeaverField/source(_:id:)``, checked against the source count again). Deterministic; cost O(|id|).
    static func sourceIndex(_ level: WavefrontWeaverLevel, _ id: String) -> Int? {
        guard let source = WavefrontWeaverField.source(level, id: id), source >= 0,
              source < level.sourceCells.count else { return nil }
        return source
    }

    /// The state after moving the source `id` along the axis of raw value `axis` from `state`, or the refusal of the
    /// first failed check in the order unknownSource, badDirection (no `LatticeAxis` of that raw value),
    /// anchoredSource, blockedCell (``WavefrontWeaverField/applied(_:_:_:)`` refuses the move: a rock, another source
    /// or outside the lattice). The budget is not checked here. Deterministic; cost O(|id| + sources).
    static func checkMove(_ level: WavefrontWeaverLevel, _ state: WeaveState, _ id: String,
                          _ axis: Int) -> Result<WeaveState, ActionRejected> {
        guard let source = sourceIndex(level, id) else { return .failure(ActionRejected(reason: .unknownSource)) }
        guard let direction = LatticeAxis(rawValue: axis) else {
            return .failure(ActionRejected(reason: .badDirection))
        }
        if level.anchored.contains(source) { return .failure(ActionRejected(reason: .anchoredSource)) }
        let move: WeaveMove = .move(source: source, axis: direction)
        guard let next = WavefrontWeaverField.applied(level, state, move) else {
            return .failure(ActionRejected(reason: .blockedCell))
        }
        return .success(next)
    }

    /// The state after turning the phase of the source `id` by `direction` from `state`, or the refusal of the first
    /// failed check in the order unknownSource, badDirection (not +1 or −1), lockedPhase. The budget is not checked
    /// here. Deterministic; cost O(|id| + sources).
    static func checkTurn(_ level: WavefrontWeaverLevel, _ state: WeaveState, _ id: String,
                          _ direction: Int) -> Result<WeaveState, ActionRejected> {
        guard let source = sourceIndex(level, id) else { return .failure(ActionRejected(reason: .unknownSource)) }
        guard let turn = DialTurn(control: source, direction: direction) else {
            return .failure(ActionRejected(reason: .badDirection))
        }
        if level.locked.contains(source) { return .failure(ActionRejected(reason: .lockedPhase)) }
        guard let next = WavefrontWeaverField.applied(level, state, .turn(turn)) else {
            // `applied` refuses a turn only for a locked or unknown source, both refused above; kept defensively.
            return .failure(ActionRejected(reason: .lockedPhase))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `state`: ``WavefrontWeaverField/judge(_:_:)`` mapped as woven → `solved`,
    /// impossible → `impossible`, unwoven → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: WavefrontWeaverLevel, state: WeaveState) -> Outcome {
        let judgement: WeaveJudgement = WavefrontWeaverField.judge(level, state)
        switch judgement {
        case .woven: return .solved
        case .impossible: return .impossible
        case .unwoven: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked move or turn to `next`: refuses it as budgetExhausted when every step is spent, otherwise
    /// records the current snapshot, spends 1 step and opens the outcome.
    private mutating func spend(_ next: WeaveState, tick now: Int) -> Result<Outcome, ActionRejected> {
        if moves >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
        history.record(current)
        restore(Snapshot(state: next, moves: moves + 1), outcome: .open, tick: now)
        return .success(outcome)
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(state: state, moves: moves)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        state = snapshot.state
        moves = snapshot.moves
        self.outcome = outcome
        self.tick = tick
    }
}
