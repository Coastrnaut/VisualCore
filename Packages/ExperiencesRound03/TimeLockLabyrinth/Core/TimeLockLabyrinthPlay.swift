// TimeLockLabyrinthPlay — feature R03-G20-01 T-R03G2001-009 (agent B) (FR-R03G2001-008, 009, 011; User Stories 2 and
// 4; SC-R03G2001-003, 005; spec §Replay, invalid actions, UI and limits and its edge cases; data-model.md §Play state
// and §State transitions; contracts/time-lock-labyrinth-core.md). One play of a Time-Lock Labyrinth level: the gate
// patterns (the level's start patterns at first), the edits spent, the tick of the last accepted action (none before
// the first), the outcome and the undo and redo lists of (patterns, edits) snapshots.
// An action — `toggle` of one gate's slot of the loop, `undo`, `redo`, `restart`, `commit` — is validated in this
// order (spec §Replay, invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale
// tick (a tick at or below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown gate (the id
// is not the canonical `g<k>` of a gate 0 … g − 1 of the level), 4 bad slot (a slot outside 0 … loop − 1), 5 locked
// gate, 6 budget exhausted (a toggle with every edit spent; commit, undo, redo and restart are never refused for the
// budget); undo and redo with an empty list are refused as nothing to undo or redo. A refused action changes nothing
// and carries the cue of spec §Replay, invalid actions.
// An accepted toggle goes through `TimeLockLabyrinthRun.applied`, the one transition rule the puzzle also uses (so play
// and puzzle agree), spends 1 edit, sets the outcome back to `open` and is recorded in `SnapshotHistory` (which clears
// redo). A toggle is never refused for what the run then shows: a contact or a stranded traveler is judged at commit
// only. Undo and redo exchange (patterns, edits) snapshots and set the outcome to `open`. Restart is always accepted
// while play is open: it records, returns to the start patterns with 0 edits and `open` (an undoable step, also at the
// start). Commit judges the patterns with `TimeLockLabyrinthRun.judge`: escaped and impossible end play; caught or
// stranded is `failedCommit` and leaves the patterns, the edits and the history unchanged (commit records nothing), so
// a repeated commit returns the same judgement. Every accepted action sets the last tick to its tick. The play is
// fingerprinted with `CanonicalJSON.fingerprint` without the last tick (as in Pendulum Timeglass).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G2001-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Gate ids are `g<k>` (gate k, 0 … g − 1), k decimal with no
/// sign and no leading zero, checked only by ``TimeLockLabyrinthPlay/apply(_:)``.
public enum TimeLockLabyrinthAction: Sendable, Hashable, Codable {
    /// Toggles whether gate `gate` is open in slot `slot` of the loop (0 … loop − 1); costs 1 edit.
    case toggle(gate: String, slot: Int, tick: Int)
    /// Restores the snapshot before the last accepted toggle, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start patterns with no edit spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the patterns: escaped or impossible end play, caught or stranded leaves it open; free.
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
        /// A toggle id that is not the canonical `g<k>` of a gate 0 … g − 1 of the level.
        case unknownGate
        /// A toggle whose slot is outside 0 … loop − 1.
        case badSlot
        /// A toggle of a locked gate.
        case lockedGate
        /// A toggle with every edit of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The gate shakes (an unknown gate, a bad slot).
        case shakeGate
        /// The gate shows its lock (a locked gate).
        case lockGate
        /// The edit budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeGate` for unknownGate and badSlot, `lockGate` for lockedGate, `flashBudget` for
        /// budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownGate, .badSlot: self = .shakeGate
            case .lockedGate: self = .lockGate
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

/// One play of a Time-Lock Labyrinth level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(gates · loop + |id|) and, for a commit, one run (at most 120 traveler moves,
/// 3 · 120 = 360 sentinel steps and 6 · 121 = 726 pair tests).
public struct TimeLockLabyrinthPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted toggle, undo, redo or restart.
        case open
        /// The last commit did not escape; its judgement (always `caught` or `stranded`, never `escaped` or
        /// `impossible`). Play stays open.
        case failedCommit(LabyrinthJudgement)
        /// A commit let the traveler reach the exit and finish the hold untouched; play has ended.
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
        /// `impossible`, or `failedCommit:` followed by the judgement's ``LabyrinthJudgement/canonicalText``, for
        /// example `failedCommit:caught:10:1` or `failedCommit:stranded`. Distinct per outcome; exact; cost O(1).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G2001-009): the patterns and the edits spent.
    private struct Snapshot: Sendable, Equatable {
        let patterns: LabyrinthPatterns
        let edits: Int
    }

    /// The level being played; never changed by the play.
    public let level: TimeLockLabyrinthLevel
    /// The open slots of every gate; at first the level's start patterns. Always well formed: one list of `loop`
    /// values 0 or 1 per gate, locked gates' patterns as stored.
    public private(set) var patterns: LabyrinthPatterns
    /// The edits spent, 0 … the level's budget; at first 0.
    public private(set) var edits: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (patterns, edits) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start patterns, no edit spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(gates · loop) plus the level fingerprint.
    public init(level: TimeLockLabyrinthLevel) {
        self.level = level
        self.patterns = level.startPatterns
        self.levelFingerprint = level.fingerprint
    }

    /// Whether an undo would be accepted on a later tick while play is open (the undo list is not empty). Exact;
    /// cost O(1).
    public var canUndo: Bool { history.canUndo }

    /// Whether a redo would be accepted on a later tick while play is open (the redo list is not empty). Exact;
    /// cost O(1).
    public var canRedo: Bool { history.canRedo }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint (key `levelFingerprint`), the patterns' ``LabyrinthPatterns/line`` (key `patterns`), the
    /// edits spent (key `edits`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the
    /// undo and redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints and
    /// undo restores an earlier fingerprint exactly. Deterministic on every platform; cost O(gates · loop).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let patterns: String
            let edits: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, patterns: patterns.line, edits: edits,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownGate, badSlot, lockedGate, budgetExhausted
    /// (toggles only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list. Deterministic; cost
    /// O(gates · loop + |id|), plus one run for a commit.
    public mutating func apply(_ action: TimeLockLabyrinthAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .toggle(let gate, let slot, _):
            switch Self.checkToggle(level, patterns, gate, slot) {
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
            restore(Snapshot(patterns: level.startPatterns, edits: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, patterns: patterns), tick: now)
        }
        return .success(outcome)
    }

    /// The canonical gate index named by `id`, or nil unless it is `g<k>` of a gate 0 … g − 1 of `level`
    /// (``TimeLockLabyrinthRun/gate(_:id:)``, checked against the gate count again). Deterministic; cost O(|id|).
    static func gateIndex(_ level: TimeLockLabyrinthLevel, _ id: String) -> Int? {
        guard let gate = TimeLockLabyrinthRun.gate(level, id: id), gate >= 0, gate < level.gateCount else {
            return nil
        }
        return gate
    }

    /// The patterns after toggling the gate `id` in `slot` of `patterns`, or the refusal of the first failed check in
    /// the order unknownGate, badSlot (outside 0 … loop − 1), lockedGate. The budget is not checked here.
    /// Deterministic; cost O(|id| + gates · loop).
    static func checkToggle(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns, _ id: String,
                            _ slot: Int) -> Result<LabyrinthPatterns, ActionRejected> {
        guard let gate = gateIndex(level, id) else { return .failure(ActionRejected(reason: .unknownGate)) }
        guard slot >= 0, slot < level.loop else { return .failure(ActionRejected(reason: .badSlot)) }
        if level.locked.contains(gate) { return .failure(ActionRejected(reason: .lockedGate)) }
        let toggle: LabyrinthToggle = LabyrinthToggle(gate: gate, slot: slot)
        guard let next = TimeLockLabyrinthRun.applied(level, patterns, toggle) else {
            // `applied` refuses a toggle only for an unknown or locked gate or a bad slot, all refused above; kept
            // defensively.
            return .failure(ActionRejected(reason: .lockedGate))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `patterns`: ``TimeLockLabyrinthRun/judge(_:_:)`` mapped as escaped → `solved`,
    /// impossible → `impossible`, caught or stranded → `failedCommit` of it. Deterministic; cost one run.
    static func committedOutcome(level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> Outcome {
        let judgement: LabyrinthJudgement = TimeLockLabyrinthRun.judge(level, patterns)
        switch judgement {
        case .escaped: return .solved
        case .impossible: return .impossible
        case .caught, .stranded: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked toggle to `next`: refuses it as budgetExhausted when every edit is spent, otherwise records
    /// the current snapshot, spends 1 edit and opens the outcome.
    private mutating func spend(_ next: LabyrinthPatterns, tick now: Int) -> Result<Outcome, ActionRejected> {
        if edits >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
        history.record(current)
        restore(Snapshot(patterns: next, edits: edits + 1), outcome: .open, tick: now)
        return .success(outcome)
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(patterns: patterns, edits: edits)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        patterns = snapshot.patterns
        edits = snapshot.edits
        self.outcome = outcome
        self.tick = tick
    }
}
