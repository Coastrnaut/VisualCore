// ColorVaultsPlay — feature R03-G16-01 T-R03G1601-013 (agent C) (FR-R03G1601-008, 009, 011; User Stories 2 and 4;
// spec §Replay, invalid actions, UI and limits, edge cases "dark gate", "non-increasing tick", "budget spent",
// "restart at the start" and "repeated commit"; data-model.md §ColorVaultsPlay; contracts/color-vaults-core.md). One
// play of a Color Vaults level: the shift of every gate (the level's start setting at first), the moves spent, the tick
// of the last accepted action (none before the first), the outcome and the undo and redo lists of (setting, moves)
// snapshots.
// An action — `turn` of one gate, `undo`, `redo`, `restart`, `commit` — is validated in this order (spec §Replay,
// invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick at or
// below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown gate (the id is not the canonical
// `g<k>` of a chamber 1 … n − 1 of the level: the outer vault `g0`, a chamber past the last, a sign or leading zero,
// any other text), 4 bad direction (a direction other than +1 or −1), 5 pinned gate, 6 budget exhausted (a turn with
// every move spent; commit, undo, redo and restart are never refused for the budget); undo and redo with an empty list
// are refused as nothing to undo or redo. A refused action changes nothing and carries the cue of spec §Replay,
// invalid actions.
// An accepted turn changes one gate's shift through `ColorVaultsField.turned`, the one turn rule the puzzle also uses
// (the shift wraps 11 ↔ 0; no gate dial stops), spends 1 move, sets the outcome back to `open` and is recorded in
// `SnapshotHistory` (which clears redo). A turn is never refused for what the vault then shows (FR-R03G1601-008): a
// clash it causes or a target it darkens is judged at commit only, and a turn of a dark chamber's gate is accepted and
// costs a move (clarification 5). Undo and redo exchange (setting, moves) snapshots and set the outcome to `open`.
// Restart is always accepted while play is open: it records, returns to the start setting with 0 moves and `open` (an
// undoable step, also at the start). Commit judges the setting with `ColorVaultsField.judge`: solved and impossible
// end play; `unmatched` is `failedCommit` and leaves the setting, the moves and the history unchanged (commit records
// nothing), so a repeated commit returns the same judgement. Every accepted action sets the last tick to its tick. The
// play is fingerprinted with `CanonicalJSON.fingerprint` without the last tick (as in Interference Orchard).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G1601-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Gate ids are `g<k>` (the gate into chamber k, 1 … n − 1), k
/// decimal with no sign and no leading zero, checked only by ``ColorVaultsPlay/apply(_:)``.
public enum ColorVaultsAction: Sendable, Hashable, Codable {
    /// Turns the gate `gate` of an unpinned chamber one hue step: `direction` +1 or −1; costs 1 move.
    case turn(gate: String, direction: Int, tick: Int)
    /// Restores the snapshot before the last accepted turn, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start setting with no move spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the setting: solved or impossible end play, an unmatched vault leaves it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .turn(_, _, let tick): tick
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
        /// A turn id that is not the canonical `g<k>` of a chamber 1 … n − 1 of the level.
        case unknownGate
        /// A turn whose direction is not +1 or −1.
        case badDirection
        /// A turn of a pinned gate.
        case pinnedGate
        /// A turn with every move of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The gate shakes (an unknown gate, a bad direction).
        case shakeGate
        /// The gate shows its lock (a pinned gate).
        case lockGate
        /// The move budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeGate` for unknownGate and badDirection, `lockGate` for pinnedGate,
        /// `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownGate, .badDirection: self = .shakeGate
            case .pinnedGate: self = .lockGate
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

/// One play of a Color Vaults level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(1) plus the setting copy, O(chambers), and one judgement (at most 12 chambers
/// and 21 wall pairs) for a commit.
public struct ColorVaultsPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted turn, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (always `unmatched`, never `solved` or `impossible`). Play
        /// stays open.
        case failedCommit(VaultJudgement)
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

        /// The outcome's canonical text, covered by the play's fingerprint (contract §Texts): `open`, `solved`,
        /// `impossible`, or `failedCommit:` followed by the judgement's ``VaultJudgement/canonicalText``
        /// (`unmatched:<astray>:<leaks>:<clashes>`), for example `failedCommit:unmatched:2,3,4,6:5:`. Distinct per
        /// outcome; exact; cost O(chambers).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G1601-009): every gate's shift and the moves spent.
    private struct Snapshot: Sendable, Equatable {
        let setting: VaultSetting
        let moves: Int
    }

    /// The level being played; never changed by the play.
    public let level: ColorVaultsLevel
    /// The shift of every gate, one per chamber in stored order; at first the level's start setting.
    public private(set) var setting: VaultSetting
    /// The moves spent, 0 … the level's budget; at first 0.
    public private(set) var moves: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (setting, moves) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start setting, no move spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(chambers) plus the level fingerprint.
    public init(level: ColorVaultsLevel) {
        self.level = level
        self.setting = level.startSetting
        self.levelFingerprint = level.fingerprint
    }

    /// Whether an undo would be accepted on a later tick while play is open (the undo list is not empty). Exact;
    /// cost O(1).
    public var canUndo: Bool { history.canUndo }

    /// Whether a redo would be accepted on a later tick while play is open (the redo list is not empty). Exact;
    /// cost O(1).
    public var canRedo: Bool { history.canRedo }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint (key `levelFingerprint`), the shift of every chamber in stored order (key `shifts`), the moves
    /// spent (key `moves`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the undo and
    /// redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints and undo
    /// restores an earlier fingerprint exactly. Deterministic on every platform; cost O(chambers).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let shifts: [Int]
            let moves: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, shifts: setting.shifts, moves: moves,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownGate, badDirection, pinnedGate, budgetExhausted
    /// (turns only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list. Deterministic; cost
    /// O(chambers + |id|), plus one judgement for a commit.
    public mutating func apply(_ action: ColorVaultsAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .turn(let gate, let direction, _):
            let checked: Result<VaultSetting, ActionRejected> = Self.checkTurn(level, setting, gate, direction)
            let next: VaultSetting
            switch checked {
            case .success(let value): next = value
            case .failure(let rejection): return .failure(rejection)
            }
            if moves >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
            history.record(current)
            restore(Snapshot(setting: next, moves: moves + 1), outcome: .open, tick: now)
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
            restore(Snapshot(setting: level.startSetting, moves: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, setting: setting), tick: now)
        }
        return .success(outcome)
    }

    /// The setting after turning the gate `gate` by `direction` from `setting`, or the refusal of the first failed
    /// check in the order unknownGate (``ColorVaultsField/control(_:id:)`` names no chamber 1 … n − 1 of the level),
    /// badDirection (not +1 or −1), pinnedGate (the gate is pinned). The budget is not checked here. Deterministic;
    /// cost O(|id| + chambers).
    static func checkTurn(_ level: ColorVaultsLevel, _ setting: VaultSetting, _ gate: String,
                          _ direction: Int) -> Result<VaultSetting, ActionRejected> {
        guard let control = ColorVaultsField.control(level, id: gate), control >= 1,
              control < level.chamberCount else {
            return .failure(ActionRejected(reason: .unknownGate))
        }
        guard let turn = DialTurn(control: control, direction: direction) else {
            return .failure(ActionRejected(reason: .badDirection))
        }
        if level.pinned.contains(control) { return .failure(ActionRejected(reason: .pinnedGate)) }
        guard let next = ColorVaultsField.turned(level, setting, turn) else {
            // `turned` refuses only a pinned or unknown gate, both refused above; kept as a defensive refusal.
            return .failure(ActionRejected(reason: .unknownGate))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `setting`: ``ColorVaultsField/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, unmatched → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: ColorVaultsLevel, setting: VaultSetting) -> Outcome {
        let judgement: VaultJudgement = ColorVaultsField.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .unmatched: return .failedCommit(judgement)
        }
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(setting: setting, moves: moves)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        setting = snapshot.setting
        moves = snapshot.moves
        self.outcome = outcome
        self.tick = tick
    }
}
