// SnowflakeFoundryPlay — feature R03-G24-01 T-R03G2401-008 (agent B) (FR-R03G2401-008, 009, 011; User Stories 2 and
// 4; spec §Replay, invalid actions, UI and limits; data-model.md §Play state and §State transitions;
// contracts/snowflake-foundry-core.md). One play of a Snowflake Foundry level: the rule (the level's stored dials at
// first), the edits spent, the tick of the last accepted action (none before the first), the outcome and the undo and
// redo lists of (rule, edits) snapshots.
// An action — `set` of one dial, `undo`, `redo`, `restart`, `commit` — is validated in this order (spec §Replay,
// invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick at or
// below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown dial (the id is not the canonical
// `k<n>` of a dial n = 1 … 6), 4 value out of range (a value outside 0 … 2; checked before the lock), 5 locked dial,
// 6 unchanged (a set to the value the dial already has; checked before the budget), 7 budget exhausted (an edit with
// every edit spent; commit, undo, redo and restart are never refused for the budget); undo and redo with an empty list
// are refused as nothing to undo or redo. A refused action changes nothing and carries the cue of spec §Replay,
// invalid actions.
// An accepted edit goes through `SnowflakeFoundryMould.applied`, the one transition rule the puzzle also uses (so play
// and puzzle agree), spends 1 edit, sets the outcome back to `open` and is recorded in `SnapshotHistory` (which clears
// redo). An edit is never refused for the ice it then grows: the judgement is made at commit only. Undo and redo
// exchange (rule, edits) snapshots and set the outcome to `open`. Restart is always accepted while play is open: it
// records, returns to the start rule with 0 edits and `open` (an undoable step, also at the start). Commit judges the
// rule with `SnowflakeFoundryMould.judge`: solved and impossible end play; missing or excess is `failedCommit` and
// leaves the rule, the edits and the history unchanged (commit records nothing), so a repeated commit returns the
// same judgement. Every accepted action sets the last tick to its tick. The play is fingerprinted with
// `CanonicalJSON.fingerprint` without the last tick (as in Aurora Geode).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G2401-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Dial ids are `k<n>` (dial n − 1, n = 1 … 6), checked only by
/// ``SnowflakeFoundryPlay/apply(_:)`` through ``SnowflakeFoundryMould/dial(id:)``.
public enum SnowflakeFoundryAction: Sendable, Hashable, Codable {
    /// Sets dial `dial` (`k1` … `k6`) to `value` (0 inert, 1 freeze, 2 thaw); costs 1 edit.
    case set(dial: String, value: Int, tick: Int)
    /// Restores the snapshot before the last accepted edit, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start rule with no edit spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the rule: solved or impossible end play, missing or excess leave it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .set(_, _, let tick): tick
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
        /// A set whose dial id is not the canonical `k<n>` of a dial n = 1 … 6.
        case unknownDial
        /// A set whose value lies outside 0 … 2.
        case valueOutOfRange
        /// A set of a locked dial.
        case lockedDial
        /// A set to the value the dial already has.
        case unchanged
        /// A set with every edit of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The dial shakes (an unknown dial, a value out of range).
        case shakeDial
        /// The dial shows its lock (a locked dial).
        case lockDial
        /// The edit budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, unchanged value, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeDial` for unknownDial and valueOutOfRange, `lockDial` for lockedDial,
        /// `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownDial, .valueOutOfRange: self = .shakeDial
            case .lockedDial: self = .lockDial
            case .budgetExhausted: self = .flashBudget
            case .levelEnded, .staleTick, .unchanged, .nothingToUndo, .nothingToRedo: self = .none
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

/// One play of a Snowflake Foundry level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(|id|) plus O(6) for an edit, and a commit one judgement (at most 8 synchronous
/// steps over at most 127 cells with 6 neighbours each).
public struct SnowflakeFoundryPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted edit, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (always `missing` or `excess`, never `solved` or
        /// `impossible`). Play stays open.
        case failedCommit(SnowflakeFoundryJudgement)
        /// A commit whose final ice is exactly the target form; play has ended.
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
        /// `impossible`, or `failedCommit:` followed by the judgement's ``SnowflakeFoundryJudgement/canonicalText``,
        /// for example `failedCommit:missing:1.-2` or `failedCommit:excess:0.-3`. Distinct per outcome; exact;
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

    /// What undo and redo restore (FR-R03G2401-009): the rule and the edits spent.
    private struct Snapshot: Sendable, Equatable {
        let rule: SnowflakeFoundryRule
        let edits: Int
    }

    /// The level being played; never changed by the play.
    public let level: SnowflakeFoundryLevel
    /// The dials; at first the level's start rule. Always well formed: six dials 0 … 2, locked dials as stored.
    public private(set) var rule: SnowflakeFoundryRule
    /// The edits spent, 0 … the level's budget; at first 0.
    public private(set) var edits: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (rule, edits) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start rule, no edit spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(1) plus the level fingerprint.
    public init(level: SnowflakeFoundryLevel) {
        self.level = level
        self.rule = level.startRule
        self.levelFingerprint = level.fingerprint
    }

    /// Whether an undo would be accepted on a later tick while play is open (the undo list is not empty). Exact;
    /// cost O(1).
    public var canUndo: Bool { history.canUndo }

    /// Whether a redo would be accepted on a later tick while play is open (the redo list is not empty). Exact;
    /// cost O(1).
    public var canRedo: Bool { history.canRedo }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint (key `levelFingerprint`), the rule's ``SnowflakeFoundryRule/line`` (key `rule`), the edits
    /// spent (key `edits`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the undo and
    /// redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints and undo
    /// restores an earlier fingerprint exactly. Deterministic on every platform; cost O(1).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let rule: String
            let edits: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, rule: rule.line, edits: edits,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownDial, valueOutOfRange, lockedDial, unchanged,
    /// budgetExhausted (sets only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(|id|) plus O(6), plus one judgement for a commit.
    public mutating func apply(_ action: SnowflakeFoundryAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .set(let dial, let value, _):
            switch Self.checkEdit(level, rule, dial, value) {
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
            restore(Snapshot(rule: level.startRule, edits: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, rule: rule), tick: now)
        }
        return .success(outcome)
    }

    /// The rule after setting dial `dialID` to `value` in `rule`, or the refusal of the first failed check in the
    /// order unknownDial, valueOutOfRange, lockedDial, unchanged. The budget is not checked here. Deterministic;
    /// cost O(|id|) plus O(6).
    static func checkEdit(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule, _ dialID: String,
                          _ value: Int) -> Result<SnowflakeFoundryRule, ActionRejected> {
        guard let dial = SnowflakeFoundryMould.dial(id: dialID), dial >= 0,
              dial < SnowflakeFoundryLevel.dialCount else {
            return .failure(ActionRejected(reason: .unknownDial))
        }
        guard value >= 0, value < SnowflakeFoundryLevel.dialValues else {
            return .failure(ActionRejected(reason: .valueOutOfRange))
        }
        if level.locked.contains(dial) { return .failure(ActionRejected(reason: .lockedDial)) }
        if dial < rule.dials.count, rule.dials[dial] == value {
            return .failure(ActionRejected(reason: .unchanged))
        }
        let edit: SnowflakeFoundryEdit = SnowflakeFoundryEdit(dial: dial, value: value)
        guard let next = SnowflakeFoundryMould.applied(level, rule, edit) else {
            // `applied` refuses an edit only for a dial outside 0 … 5, a locked dial, a value outside 0 … 2 or the
            // current value, all refused above; kept defensively.
            return .failure(ActionRejected(reason: .unchanged))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `rule`: ``SnowflakeFoundryMould/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, missing or excess → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule) -> Outcome {
        let judgement: SnowflakeFoundryJudgement = SnowflakeFoundryMould.judge(level, rule)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .missing, .excess: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked edit to `next`: refuses it as budgetExhausted when every edit is spent, otherwise records
    /// the current snapshot, spends 1 edit and opens the outcome.
    private mutating func spend(_ next: SnowflakeFoundryRule, tick now: Int) -> Result<Outcome, ActionRejected> {
        if edits >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
        history.record(current)
        restore(Snapshot(rule: next, edits: edits + 1), outcome: .open, tick: now)
        return .success(outcome)
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(rule: rule, edits: edits)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        rule = snapshot.rule
        edits = snapshot.edits
        self.outcome = outcome
        self.tick = tick
    }
}
