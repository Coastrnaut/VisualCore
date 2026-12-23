// PendulumTimeglassPlay — feature R03-G19-01 T-R03G1901-012 (agent C) (FR-R03G1901-008, 009, 011; User Stories 2 and
// 4; SC-R03G1901-003, 005; spec §Replay, invalid actions, UI and limits and its edge cases; data-model.md §Play state
// and §State transitions; contracts/pendulum-timeglass-core.md). One play of a Pendulum Timeglass level: the schedule
// of holds (the level's start schedule at first), the edits spent, the tick of the last accepted action (none before
// the first), the outcome and the undo and redo lists of (schedule, edits) snapshots.
// An action — `toggle` of one pendulum's hold in one slot of the loop, `undo`, `redo`, `restart`, `commit` — is
// validated in this order (spec §Replay, invalid actions): 1 level ended (any action once the outcome is solved or
// impossible), 2 stale tick (a tick at or below the last accepted tick; the first action may carry any tick ≥ 0),
// 3 unknown pendulum (the id is not the canonical `p<k>` of a pendulum 0 … n − 1 of the level), 4 bad slot (a slot
// outside 0 … loop − 1), 5 locked pendulum, 6 budget exhausted (a toggle with every edit spent; commit, undo, redo and
// restart are never refused for the budget); undo and redo with an empty list are refused as nothing to undo or redo.
// A refused action changes nothing and carries the cue of spec §Replay, invalid actions.
// An accepted toggle goes through `PendulumTimeglassRun.applied`, the one transition rule the puzzle also uses (so play
// and puzzle agree), spends 1 edit, sets the outcome back to `open` and is recorded in `SnapshotHistory` (which clears
// redo). A toggle is never refused for what the run then shows: a contact or a missed window is judged at commit only.
// Undo and redo exchange (schedule, edits) snapshots and set the outcome to `open`. Restart is always accepted while
// play is open: it records, returns to the start schedule with 0 edits and `open` (an undoable step, also at the
// start). Commit judges the schedule with `PendulumTimeglassRun.judge`: synced and impossible end play; a contact or
// `unsynced` is `failedCommit` and leaves the schedule, the edits and the history unchanged (commit records nothing),
// so a repeated commit returns the same judgement. Every accepted action sets the last tick to its tick. The play is
// fingerprinted with `CanonicalJSON.fingerprint` without the last tick (as in Wavefront Weaver).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G1901-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Pendulum ids are `p<k>` (pendulum k, 0 … n − 1), k decimal with
/// no sign and no leading zero, checked only by ``PendulumTimeglassPlay/apply(_:)``.
public enum PendulumTimeglassAction: Sendable, Hashable, Codable {
    /// Toggles whether pendulum `pendulum` is held in slot `slot` of the loop (0 … loop − 1); costs 1 edit.
    case toggle(pendulum: String, slot: Int, tick: Int)
    /// Restores the snapshot before the last accepted toggle, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start schedule with no edit spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the schedule: synced or impossible end play, a contact or a missed window leaves it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .toggle(_, _, let tick): tick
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
        /// A toggle id that is not the canonical `p<k>` of a pendulum 0 … n − 1 of the level.
        case unknownPendulum
        /// A toggle whose slot is outside 0 … loop − 1.
        case badSlot
        /// A toggle of a locked pendulum.
        case lockedPendulum
        /// A toggle with every edit of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The pendulum shakes (an unknown pendulum, a bad slot).
        case shakePendulum
        /// The pendulum shows its lock (a locked pendulum).
        case lockPendulum
        /// The edit budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakePendulum` for unknownPendulum and badSlot, `lockPendulum` for lockedPendulum,
        /// `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownPendulum, .badSlot: self = .shakePendulum
            case .lockedPendulum: self = .lockPendulum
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

/// One play of a Pendulum Timeglass level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(pendulums · loop + |id|) and, for a commit, one run (at most 4 · 120 = 480 bob
/// steps and 6 · 121 = 726 pair tests).
public struct PendulumTimeglassPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted toggle, undo, redo or restart.
        case open
        /// The last commit did not synchronize; its judgement (always `contact` or `unsynced`, never `synced` or
        /// `impossible`). Play stays open.
        case failedCommit(TimeglassJudgement)
        /// A commit synchronized every bob on its mark; play has ended.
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
        /// `impossible`, or `failedCommit:` followed by the judgement's ``TimeglassJudgement/canonicalText``, for
        /// example `failedCommit:contact:6:0,1` or `failedCommit:unsynced`. Distinct per outcome; exact; cost O(1).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G1901-009): the schedule and the edits spent.
    private struct Snapshot: Sendable, Equatable {
        let schedule: TimeglassSchedule
        let edits: Int
    }

    /// The level being played; never changed by the play.
    public let level: PendulumTimeglassLevel
    /// The holds of every slot of the loop; at first the level's start schedule. Always well formed: `loop` sorted,
    /// distinct lists, locked pendulums' holds as at the start.
    public private(set) var schedule: TimeglassSchedule
    /// The edits spent, 0 … the level's budget; at first 0.
    public private(set) var edits: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (schedule, edits) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start schedule, no edit spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(pendulums · loop) plus the level fingerprint.
    public init(level: PendulumTimeglassLevel) {
        self.level = level
        self.schedule = level.startSchedule
        self.levelFingerprint = level.fingerprint
    }

    /// Whether an undo would be accepted on a later tick while play is open (the undo list is not empty). Exact;
    /// cost O(1).
    public var canUndo: Bool { history.canUndo }

    /// Whether a redo would be accepted on a later tick while play is open (the redo list is not empty). Exact;
    /// cost O(1).
    public var canRedo: Bool { history.canRedo }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint (key `levelFingerprint`), the schedule's ``TimeglassSchedule/line`` (key `schedule`), the
    /// edits spent (key `edits`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the
    /// undo and redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints and
    /// undo restores an earlier fingerprint exactly. Deterministic on every platform; cost O(pendulums · loop).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let schedule: String
            let edits: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, schedule: schedule.line, edits: edits,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownPendulum, badSlot, lockedPendulum, budgetExhausted
    /// (toggles only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list. Deterministic; cost
    /// O(pendulums · loop + |id|), plus one run for a commit.
    public mutating func apply(_ action: PendulumTimeglassAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .toggle(let pendulum, let slot, _):
            switch Self.checkToggle(level, schedule, pendulum, slot) {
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
            restore(Snapshot(schedule: level.startSchedule, edits: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, schedule: schedule), tick: now)
        }
        return .success(outcome)
    }

    /// The canonical pendulum index named by `id`, or nil unless it is `p<k>` of a pendulum 0 … n − 1 of `level`
    /// (``PendulumTimeglassRun/pendulum(_:id:)``, checked against the pendulum count again). Deterministic; cost
    /// O(|id|).
    static func pendulumIndex(_ level: PendulumTimeglassLevel, _ id: String) -> Int? {
        guard let pendulum = PendulumTimeglassRun.pendulum(level, id: id), pendulum >= 0,
              pendulum < level.pendulumCount else { return nil }
        return pendulum
    }

    /// The schedule after toggling the pendulum `id` in `slot` of `schedule`, or the refusal of the first failed check
    /// in the order unknownPendulum, badSlot (outside 0 … loop − 1), lockedPendulum. The budget is not checked here.
    /// Deterministic; cost O(|id| + pendulums · loop).
    static func checkToggle(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule, _ id: String,
                            _ slot: Int) -> Result<TimeglassSchedule, ActionRejected> {
        guard let pendulum = pendulumIndex(level, id) else {
            return .failure(ActionRejected(reason: .unknownPendulum))
        }
        guard slot >= 0, slot < level.loop else { return .failure(ActionRejected(reason: .badSlot)) }
        if level.locked.contains(pendulum) { return .failure(ActionRejected(reason: .lockedPendulum)) }
        let toggle: TimeglassToggle = TimeglassToggle(pendulum: pendulum, slot: slot)
        guard let next = PendulumTimeglassRun.applied(level, schedule, toggle) else {
            // `applied` refuses a toggle only for an unknown or locked pendulum or a bad slot, all refused above; kept
            // defensively.
            return .failure(ActionRejected(reason: .lockedPendulum))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `schedule`: ``PendulumTimeglassRun/judge(_:_:)`` mapped as synced → `solved`,
    /// impossible → `impossible`, contact or unsynced → `failedCommit` of it. Deterministic; cost one run.
    static func committedOutcome(level: PendulumTimeglassLevel, schedule: TimeglassSchedule) -> Outcome {
        let judgement: TimeglassJudgement = PendulumTimeglassRun.judge(level, schedule)
        switch judgement {
        case .synced: return .solved
        case .impossible: return .impossible
        case .contact, .unsynced: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked toggle to `next`: refuses it as budgetExhausted when every edit is spent, otherwise records
    /// the current snapshot, spends 1 edit and opens the outcome.
    private mutating func spend(_ next: TimeglassSchedule, tick now: Int) -> Result<Outcome, ActionRejected> {
        if edits >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
        history.record(current)
        restore(Snapshot(schedule: next, edits: edits + 1), outcome: .open, tick: now)
        return .success(outcome)
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(schedule: schedule, edits: edits)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        schedule = snapshot.schedule
        edits = snapshot.edits
        self.outcome = outcome
        self.tick = tick
    }
}
