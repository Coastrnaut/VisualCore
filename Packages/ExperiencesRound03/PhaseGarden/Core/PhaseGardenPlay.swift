// PhaseGardenPlay — feature R03-G21-01 T-R03G2101-009 (agent B) (FR-R03G2101-008, 009, 011; User Stories 2 and 4;
// spec §Replay, invalid actions, UI and limits and its edge cases; data-model.md §Play state and §State transitions;
// contracts/phase-garden-core.md). One play of a Phase Garden level: the gust loop (the level's start loop at first),
// the edits spent, the tick of the last accepted action (none before the first), the outcome and the undo and redo
// lists of (gusts, edits) snapshots.
// An action — `setGust` of one slot of the loop to calm or a flower, `undo`, `redo`, `restart`, `commit` — is
// validated in this order (spec §Replay, invalid actions): 1 level ended (any action once the outcome is solved or
// impossible), 2 stale tick (a tick at or below the last accepted tick; the first action may carry any tick ≥ 0),
// 3 unknown slot (the id is not the canonical `s<k>` of a slot 0 … loop − 1), 4 unknown flower (neither `calm` nor the
// canonical `f<k>` of a flower 0 … n − 1), 5 locked slot, 6 unchanged (the slot already holds that value), 7 budget
// exhausted (an edit with every edit spent; commit, undo, redo and restart are never refused for the budget); undo and
// redo with an empty list are refused as nothing to undo or redo. A refused action changes nothing and carries the cue
// of spec §Replay, invalid actions.
// An accepted edit goes through `PhaseGardenRun.applied`, the one transition rule the puzzle also uses (so play and
// puzzle agree), spends 1 edit, sets the outcome back to `open` and is recorded in `SnapshotHistory` (which clears
// redo). An edit is never refused for what the run then shows: a wilt or a missed sync is judged at commit only. Undo
// and redo exchange (gusts, edits) snapshots and set the outcome to `open`. Restart is always accepted while play is
// open: it records, returns to the start loop with 0 edits and `open` (an undoable step, also at the start). Commit
// judges the loop with `PhaseGardenRun.judge`: synced and impossible end play; wilted or unsynced is `failedCommit`
// and leaves the loop, the edits and the history unchanged (commit records nothing), so a repeated commit returns the
// same judgement. Every accepted action sets the last tick to its tick. The play is fingerprinted with
// `CanonicalJSON.fingerprint` without the last tick (as in Time-Lock Labyrinth).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G2101-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Slot ids are `s<k>` (slot k, 0 … loop − 1) and flower ids are
/// `calm` or `f<k>` (flower k, 0 … n − 1), k decimal with no sign and no leading zero, checked only by
/// ``PhaseGardenPlay/apply(_:)``.
public enum PhaseGardenAction: Sendable, Hashable, Codable {
    /// Sets the gust of slot `slot` of the loop to `flower` (`calm` or `f<k>`); costs 1 edit.
    case setGust(slot: String, flower: String, tick: Int)
    /// Restores the snapshot before the last accepted edit, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start loop with no edit spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the loop: synced or impossible end play, wilted or unsynced leaves it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .setGust(_, _, let tick): tick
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
        /// An edit whose slot id is not the canonical `s<k>` of a slot 0 … loop − 1 of the level.
        case unknownSlot
        /// An edit whose flower id is neither `calm` nor the canonical `f<k>` of a flower 0 … n − 1 of the level.
        case unknownFlower
        /// An edit of a locked slot.
        case lockedSlot
        /// An edit that sets a slot to the value it already holds.
        case unchanged
        /// An edit with every edit of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The slot shakes (an unknown slot, an unknown flower).
        case shakeSlot
        /// The slot shows its lock (a locked slot).
        case lockSlot
        /// The edit budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, unchanged value, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeSlot` for unknownSlot and unknownFlower, `lockSlot` for lockedSlot,
        /// `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownSlot, .unknownFlower: self = .shakeSlot
            case .lockedSlot: self = .lockSlot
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

/// One play of a Phase Garden level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(loop + |id|) and, for a commit, one run (at most 120 ticks of 4 growth steps,
/// 4 blooms and 12 pushes each).
public struct PhaseGardenPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted edit, undo, redo or restart.
        case open
        /// The last commit did not sync; its judgement (always `wilted` or `unsynced`, never `synced` or
        /// `impossible`). Play stays open.
        case failedCommit(BloomJudgement)
        /// A commit whose loop syncs every flower and holds the sync without a wilt; play has ended.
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
        /// `impossible`, or `failedCommit:` followed by the judgement's ``BloomJudgement/canonicalText``, for example
        /// `failedCommit:wilted:8:2` or `failedCommit:unsynced`. Distinct per outcome; exact; cost O(1).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G2101-009): the loop and the edits spent.
    private struct Snapshot: Sendable, Equatable {
        let gusts: GustLoop
        let edits: Int
    }

    /// The level being played; never changed by the play.
    public let level: PhaseGardenLevel
    /// The gust loop; at first the level's start loop. Always well formed: `loop` values 0 … n, locked slots as
    /// stored.
    public private(set) var gusts: GustLoop
    /// The edits spent, 0 … the level's budget; at first 0.
    public private(set) var edits: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (gusts, edits) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start loop, no edit spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(loop) plus the level fingerprint.
    public init(level: PhaseGardenLevel) {
        self.level = level
        self.gusts = level.startGusts
        self.levelFingerprint = level.fingerprint
    }

    /// Whether an undo would be accepted on a later tick while play is open (the undo list is not empty). Exact;
    /// cost O(1).
    public var canUndo: Bool { history.canUndo }

    /// Whether a redo would be accepted on a later tick while play is open (the redo list is not empty). Exact;
    /// cost O(1).
    public var canRedo: Bool { history.canRedo }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint (key `levelFingerprint`), the loop's ``GustLoop/line`` (key `gusts`), the edits spent (key
    /// `edits`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the undo and redo lists
    /// are excluded, so the same accepted actions on different ticks give the same fingerprints and undo restores an
    /// earlier fingerprint exactly. Deterministic on every platform; cost O(loop).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let gusts: String
            let edits: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, gusts: gusts.line, edits: edits,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownSlot, unknownFlower, lockedSlot, unchanged,
    /// budgetExhausted (edits only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(loop + |id|), plus one run for a commit.
    public mutating func apply(_ action: PhaseGardenAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .setGust(let slot, let flower, _):
            switch Self.checkEdit(level, gusts, slot, flower) {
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
            restore(Snapshot(gusts: level.startGusts, edits: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, gusts: gusts), tick: now)
        }
        return .success(outcome)
    }

    /// The canonical slot index named by `id`, or nil unless it is `s<k>` of a slot 0 … loop − 1 of `level`
    /// (``PhaseGardenRun/slot(_:id:)``, checked against the loop length again). Deterministic; cost O(|id|).
    static func slotIndex(_ level: PhaseGardenLevel, _ id: String) -> Int? {
        guard let slot = PhaseGardenRun.slot(level, id: id), slot >= 0, slot < level.loop else { return nil }
        return slot
    }

    /// The gust value named by `id` (0 for `calm`, k + 1 for `f<k>`), or nil unless it is `calm` or the canonical
    /// `f<k>` of a flower 0 … n − 1 of `level` (``PhaseGardenRun/value(_:flowerID:)``, checked against the flower
    /// count again). Deterministic; cost O(|id|).
    static func gustValue(_ level: PhaseGardenLevel, _ id: String) -> Int? {
        guard let value = PhaseGardenRun.value(level, flowerID: id), value >= 0, value <= level.flowerCount else {
            return nil
        }
        return value
    }

    /// The loop after setting slot `slotID` of `gusts` to `flowerID`, or the refusal of the first failed check in the
    /// order unknownSlot, unknownFlower, lockedSlot, unchanged. The budget is not checked here. Deterministic; cost
    /// O(|id| + loop).
    static func checkEdit(_ level: PhaseGardenLevel, _ gusts: GustLoop, _ slotID: String,
                          _ flowerID: String) -> Result<GustLoop, ActionRejected> {
        guard let slot = slotIndex(level, slotID) else { return .failure(ActionRejected(reason: .unknownSlot)) }
        guard let value = gustValue(level, flowerID) else {
            return .failure(ActionRejected(reason: .unknownFlower))
        }
        if level.locked.contains(slot) { return .failure(ActionRejected(reason: .lockedSlot)) }
        if slot < gusts.values.count, gusts.values[slot] == value {
            return .failure(ActionRejected(reason: .unchanged))
        }
        guard let next = PhaseGardenRun.applied(level, gusts, GustEdit(slot: slot, value: value)) else {
            // `applied` refuses an edit only for an unknown or locked slot, a value outside 0 … n or an unchanged
            // value, all refused above; kept defensively.
            return .failure(ActionRejected(reason: .unchanged))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `gusts`: ``PhaseGardenRun/judge(_:_:)`` mapped as synced → `solved`,
    /// impossible → `impossible`, wilted or unsynced → `failedCommit` of it. Deterministic; cost one run.
    static func committedOutcome(level: PhaseGardenLevel, gusts: GustLoop) -> Outcome {
        let judgement: BloomJudgement = PhaseGardenRun.judge(level, gusts)
        switch judgement {
        case .synced: return .solved
        case .impossible: return .impossible
        case .wilted, .unsynced: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked edit to `next`: refuses it as budgetExhausted when every edit is spent, otherwise records
    /// the current snapshot, spends 1 edit and opens the outcome.
    private mutating func spend(_ next: GustLoop, tick now: Int) -> Result<Outcome, ActionRejected> {
        if edits >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
        history.record(current)
        restore(Snapshot(gusts: next, edits: edits + 1), outcome: .open, tick: now)
        return .success(outcome)
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(gusts: gusts, edits: edits)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        gusts = snapshot.gusts
        edits = snapshot.edits
        self.outcome = outcome
        self.tick = tick
    }
}
