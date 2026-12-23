// GeodeLocksmithPlay — feature R03-G25-01 T-R03G2501-012 (agent B) (FR-R03G2501-008, 009, 011; User Stories 2 and
// 4; spec §Replay, invalid actions, UI and limits; data-model.md §Play state and §State transitions;
// contracts/geode-locksmith-core.md). One play of a Geode Locksmith level: the state (the level's stored ring turns
// and cut at first), the edits spent, the tick of the last accepted action (none before the first), the outcome and
// the undo and redo lists of (state, edits) snapshots.
// An action — `turnRing`, `turnCut`, `shiftCut`, `undo`, `redo`, `restart`, `commit` — is validated in this order
// (spec §Replay, invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick
// (a tick at or below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown ring (a ring turn
// whose id is not the canonical `g<n>` of a ring n = 1 … R), 4 step out of range (an edit whose step is not +1 or −1;
// checked before the lock), 5 locked ring, 6 cut out of range (an offset shift beyond −R or R; checked before the
// budget), 7 budget exhausted (an edit with every edit spent; commit, undo, redo and restart are never refused for the
// budget); undo and redo with an empty list are refused as nothing to undo or redo. A refused action changes nothing
// and carries the cue of spec §Replay, invalid actions. A turn of the cut's normal wraps (0 … 5) and is never out of
// range; ring turns wrap too.
// An accepted edit goes through `GeodeLocksmithGeode.applied`, the one transition rule the puzzle also uses (so play
// and puzzle agree), spends 1 edit, sets the outcome back to `open` and is recorded in `SnapshotHistory` (which clears
// redo). An edit is never refused for the key it then cuts: the judgement is made at commit only. Undo and redo
// exchange (state, edits) snapshots and set the outcome to `open`. Restart is always accepted while play is open: it
// records, returns to the start state with 0 edits and `open` (an undoable step, also at the start). Commit judges the
// state with `GeodeLocksmithGeode.judge`: solved and impossible end play; missing or excess is `failedCommit` and
// leaves the state, the edits and the history unchanged (commit records nothing), so a repeated commit returns the
// same judgement. Every accepted action sets the last tick to its tick. The play is fingerprinted with
// `CanonicalJSON.fingerprint` without the last tick (as in Snowflake Foundry).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G2501-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Ring ids are `g<n>` (ring index n − 1, n = 1 … R), checked
/// only by ``GeodeLocksmithPlay/apply(_:)`` through ``GeodeLocksmithGeode/ring(id:rings:)``.
public enum GeodeLocksmithAction: Sendable, Hashable, Codable {
    /// Turns ring `ring` (`g1` … `gR`) by `step` sixth-turns (+1 or −1, wrapping); costs 1 edit.
    case turnRing(ring: String, step: Int, tick: Int)
    /// Turns the cut's normal by `step` (+1 or −1, wrapping over the six normals); costs 1 edit.
    case turnCut(step: Int, tick: Int)
    /// Shifts the cut's offset by `step` (+1 or −1, refused beyond −R or R); costs 1 edit.
    case shiftCut(step: Int, tick: Int)
    /// Restores the snapshot before the last accepted edit, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start state with no edit spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the state: solved or impossible end play, missing or excess leave it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .turnRing(_, _, let tick), .turnCut(_, let tick), .shiftCut(_, let tick): tick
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
        /// A ring turn whose id is not the canonical `g<n>` of a ring n = 1 … R.
        case unknownRing
        /// An edit (ring turn, cut turn or offset shift) whose step is not +1 or −1.
        case stepOutOfRange
        /// A turn of a locked ring.
        case lockedRing
        /// An offset shift that would leave −R … R.
        case cutOutOfRange
        /// An edit with every edit of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The ring shakes (an unknown ring, a step other than ±1).
        case shakeRing
        /// The ring shows its lock (a locked ring).
        case lockRing
        /// The cut bumps against the geode's rim (an offset shift beyond −R or R).
        case bumpCut
        /// The edit budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeRing` for unknownRing and stepOutOfRange, `lockRing` for lockedRing, `bumpCut`
        /// for cutOutOfRange, `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownRing, .stepOutOfRange: self = .shakeRing
            case .lockedRing: self = .lockRing
            case .cutOutOfRange: self = .bumpCut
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

/// One play of a Geode Locksmith level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(|id|) plus O(R) for an edit, and a commit one judgement (at most 36 placed
/// crystals, each tested against one half-plane).
public struct GeodeLocksmithPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted edit, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (always `missing` or `excess`, never `solved` or
        /// `impossible`). Play stays open.
        case failedCommit(GeodeLocksmithJudgement)
        /// A commit whose key is exactly the target; play has ended.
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
        /// `impossible`, or `failedCommit:` followed by the judgement's ``GeodeLocksmithJudgement/canonicalText``,
        /// for example `failedCommit:missing:2.-1` or `failedCommit:excess:-2.2`. Distinct per outcome; exact;
        /// cost O(1).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G2501-009): the state and the edits spent.
    private struct Snapshot: Sendable, Equatable {
        let state: GeodeLocksmithState
        let edits: Int
    }

    /// The level being played; never changed by the play.
    public let level: GeodeLocksmithLevel
    /// The ring turns and the cut; at first the level's start state. Always well formed: R turns 0 … 5 (locked rings
    /// as stored), a normal 0 … 5 and an offset −R … R.
    public private(set) var state: GeodeLocksmithState
    /// The edits spent, 0 … the level's budget; at first 0.
    public private(set) var edits: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (state, edits) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start state, no edit spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(1) plus the level fingerprint.
    public init(level: GeodeLocksmithLevel) {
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
    /// level fingerprint (key `levelFingerprint`), the state's ``GeodeLocksmithState/line`` (key `state`), the edits
    /// spent (key `edits`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the undo and
    /// redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints and undo
    /// restores an earlier fingerprint exactly. Deterministic on every platform; cost O(R).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let state: String
            let edits: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, state: state.line, edits: edits,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownRing, stepOutOfRange, lockedRing, cutOutOfRange,
    /// budgetExhausted (edits only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(|id|) plus O(R), plus one judgement for a commit.
    public mutating func apply(_ action: GeodeLocksmithAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .turnRing(let ringID, let step, _):
            return accept(Self.checkRingTurn(level, state, ringID, step), tick: now)
        case .turnCut(let step, _):
            return accept(Self.checkCutTurn(level, state, step), tick: now)
        case .shiftCut(let step, _):
            return accept(Self.checkCutShift(level, state, step), tick: now)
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
            restore(Snapshot(state: level.startState, edits: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, state: state), tick: now)
        }
        return .success(outcome)
    }

    /// The state after turning ring `ringID` by `step` in `state`, or the refusal of the first failed check in the
    /// order unknownRing, stepOutOfRange, lockedRing. The budget is not checked here. Deterministic; cost O(|id|)
    /// plus O(R).
    static func checkRingTurn(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, _ ringID: String,
                              _ step: Int) -> Result<GeodeLocksmithState, ActionRejected> {
        guard let ring = GeodeLocksmithGeode.ring(id: ringID, rings: level.rings), ring >= 0,
              ring < level.rings else {
            return .failure(ActionRejected(reason: .unknownRing))
        }
        guard step == 1 || step == -1 else { return .failure(ActionRejected(reason: .stepOutOfRange)) }
        if level.locked.contains(ring) { return .failure(ActionRejected(reason: .lockedRing)) }
        let edit: GeodeLocksmithEdit = .turnRing(ring: ring, step: step)
        guard let next = GeodeLocksmithGeode.applied(level, state, edit) else {
            // `applied` refuses a ring turn only for a ring outside 0 … R − 1, a locked ring or a step other than
            // ±1, all refused above; kept defensively.
            return .failure(ActionRejected(reason: .lockedRing))
        }
        return .success(next)
    }

    /// The state after turning the cut's normal by `step` (wrapping over 0 … 5), or stepOutOfRange for a step other
    /// than ±1. The budget is not checked here. Deterministic; cost O(R).
    static func checkCutTurn(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState,
                             _ step: Int) -> Result<GeodeLocksmithState, ActionRejected> {
        guard step == 1 || step == -1,
              let next = GeodeLocksmithGeode.applied(level, state, .turnCut(step: step)) else {
            return .failure(ActionRejected(reason: .stepOutOfRange))
        }
        return .success(next)
    }

    /// The state after shifting the cut's offset by `step`, or the refusal of the first failed check in the order
    /// stepOutOfRange, cutOutOfRange (an offset beyond −R or R). The budget is not checked here. Deterministic;
    /// cost O(R).
    static func checkCutShift(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState,
                              _ step: Int) -> Result<GeodeLocksmithState, ActionRejected> {
        guard step == 1 || step == -1 else { return .failure(ActionRejected(reason: .stepOutOfRange)) }
        let offset: Int = state.cutOffset + step
        guard offset >= -level.rings, offset <= level.rings,
              let next = GeodeLocksmithGeode.applied(level, state, .shiftCut(step: step)) else {
            return .failure(ActionRejected(reason: .cutOutOfRange))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `state`: ``GeodeLocksmithGeode/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, missing or excess → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: GeodeLocksmithLevel, state: GeodeLocksmithState) -> Outcome {
        let judgement: GeodeLocksmithJudgement = GeodeLocksmithGeode.judge(level, state)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .missing, .excess: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked edit: forwards a refusal, refuses as budgetExhausted when every edit is spent, otherwise
    /// records the current snapshot, spends 1 edit and opens the outcome.
    private mutating func accept(_ checked: Result<GeodeLocksmithState, ActionRejected>,
                                 tick now: Int) -> Result<Outcome, ActionRejected> {
        switch checked {
        case .failure(let rejection):
            return .failure(rejection)
        case .success(let next):
            if edits >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
            history.record(current)
            restore(Snapshot(state: next, edits: edits + 1), outcome: .open, tick: now)
            return .success(outcome)
        }
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(state: state, edits: edits)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        state = snapshot.state
        edits = snapshot.edits
        self.outcome = outcome
        self.tick = tick
    }
}
