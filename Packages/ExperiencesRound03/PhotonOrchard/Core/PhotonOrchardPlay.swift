// PhotonOrchardPlay — feature R03-G17-01 T-R03G1701-013 (agent C) (FR-R03G1701-008, 009, 011; User Stories 2 and 4;
// spec §Replay, invalid actions, UI and limits, edge cases "non-increasing tick", "budget spent", "restart at the
// start" and "repeated commit"; data-model.md §PhotonOrchardPlay; contracts/photon-orchard-core.md). One play of a
// Photon Orchard level: the direction of every prism (the level's start setting at first), the moves spent, the tick
// of the last accepted action (none before the first), the outcome and the undo and redo lists of (setting, moves)
// snapshots.
// An action — `turn` of one prism, `undo`, `redo`, `restart`, `commit` — is validated in this order (spec §Replay,
// invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick at or
// below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown prism (the id is not the
// canonical `p<k>` of a prism 0 … n − 1 of the level: a prism past the last, a sign or leading zero, any other text),
// 4 bad direction (a direction other than +1 or −1), 5 pinned prism, 6 budget exhausted (a turn with every move
// spent; commit, undo, redo and restart are never refused for the budget); undo and redo with an empty list are
// refused as nothing to undo or redo. A refused action changes nothing and carries the cue of spec §Replay, invalid
// actions.
// An accepted turn steps one prism's direction through `PhotonOrchardField.turned`, the one turn rule the puzzle also
// uses (the fixed order +x, +y, +z, −x, −y, −z, wrapping −z ↔ +x; no prism dial stops), spends 1 move, sets the
// outcome back to `open` and is recorded in `SnapshotHistory` (which clears redo). A turn is never refused for where
// the beams then go (FR-R03G1701-008): a beam it loses or a fruit it bruises or darkens is judged at commit only.
// Undo and redo exchange (setting, moves) snapshots and set the outcome to `open`. Restart is always accepted while
// play is open: it records, returns to the start setting with 0 moves and `open` (an undoable step, also at the
// start). Commit judges the setting with `PhotonOrchardField.judge`: solved and impossible end play; `unripe` is
// `failedCommit` and leaves the setting, the moves and the history unchanged (commit records nothing), so a repeated
// commit returns the same judgement. Every accepted action sets the last tick to its tick. The play is fingerprinted
// with `CanonicalJSON.fingerprint` without the last tick (as in Color Vaults). Integers only; no clock, no random
// source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G1701-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Prism ids are `p<k>` (prism k, 0 … n − 1), k decimal with no
/// sign and no leading zero, checked only by ``PhotonOrchardPlay/apply(_:)``.
public enum PhotonOrchardAction: Sendable, Hashable, Codable {
    /// Turns the unpinned prism `prism` one direction step: `direction` +1 or −1; costs 1 move.
    case turn(prism: String, direction: Int, tick: Int)
    /// Restores the snapshot before the last accepted turn, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start setting with no move spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the setting: solved or impossible end play, an unripe orchard leaves it open; free.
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
        /// A turn id that is not the canonical `p<k>` of a prism 0 … n − 1 of the level.
        case unknownPrism
        /// A turn whose direction is not +1 or −1.
        case badDirection
        /// A turn of a pinned prism.
        case pinnedPrism
        /// A turn with every move of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The prism shakes (an unknown prism, a bad direction).
        case shakePrism
        /// The prism shows its lock (a pinned prism).
        case lockPrism
        /// The move budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakePrism` for unknownPrism and badDirection, `lockPrism` for pinnedPrism,
        /// `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownPrism, .badDirection: self = .shakePrism
            case .pinnedPrism: self = .lockPrism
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

/// One play of a Photon Orchard level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(1) plus the setting copy, O(prisms), and one judgement (at most 4 beams of at
/// most 2,885 cells each) for a commit.
public struct PhotonOrchardPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted turn, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (always `unripe`, never `solved` or `impossible`). Play
        /// stays open.
        case failedCommit(PhotonJudgement)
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
        /// `impossible`, or `failedCommit:` followed by the judgement's ``PhotonJudgement/canonicalText``
        /// (`unripe:<dark>:<bruised>:<lost>`), for example `failedCommit:unripe:1:0:0`. Distinct per outcome; exact;
        /// cost O(fruits + emitters).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G1701-009): every prism's direction and the moves spent.
    private struct Snapshot: Sendable, Equatable {
        let setting: PhotonSetting
        let moves: Int
    }

    /// The level being played; never changed by the play.
    public let level: PhotonOrchardLevel
    /// The direction of every prism, one per prism in stored order; at first the level's start setting.
    public private(set) var setting: PhotonSetting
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
    /// Cost O(prisms) plus the level fingerprint.
    public init(level: PhotonOrchardLevel) {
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
    /// level fingerprint (key `levelFingerprint`), the direction of every prism in stored order (key `directions`),
    /// the moves spent (key `moves`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and
    /// the undo and redo lists are excluded, so the same accepted actions on different ticks give the same
    /// fingerprints and undo restores an earlier fingerprint exactly. Deterministic on every platform; cost
    /// O(prisms + fruits + emitters).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let directions: [Int]
            let moves: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, directions: setting.directions,
                                       moves: moves, outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownPrism, badDirection, pinnedPrism,
    /// budgetExhausted (turns only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(prisms + |id|), plus one judgement for a commit.
    public mutating func apply(_ action: PhotonOrchardAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .turn(let prism, let direction, _):
            let checked: Result<PhotonSetting, ActionRejected> = Self.checkTurn(level, setting, prism, direction)
            let next: PhotonSetting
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

    /// The setting after turning the prism `prism` by `direction` from `setting`, or the refusal of the first failed
    /// check in the order unknownPrism (``PhotonOrchardField/control(_:id:)`` names no prism 0 … n − 1 of the level),
    /// badDirection (not +1 or −1), pinnedPrism (the prism is pinned). The budget is not checked here.
    /// Deterministic; cost O(|id| + prisms).
    static func checkTurn(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, _ prism: String,
                          _ direction: Int) -> Result<PhotonSetting, ActionRejected> {
        guard let control = PhotonOrchardField.control(level, id: prism), control >= 0,
              control < level.prismCells.count else {
            return .failure(ActionRejected(reason: .unknownPrism))
        }
        guard let turn = DialTurn(control: control, direction: direction) else {
            return .failure(ActionRejected(reason: .badDirection))
        }
        if level.pinned.contains(control) { return .failure(ActionRejected(reason: .pinnedPrism)) }
        guard let next = PhotonOrchardField.turned(level, setting, turn) else {
            // `turned` refuses only a pinned or unknown prism, both refused above; kept as a defensive refusal.
            return .failure(ActionRejected(reason: .unknownPrism))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `setting`: ``PhotonOrchardField/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, unripe → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: PhotonOrchardLevel, setting: PhotonSetting) -> Outcome {
        let judgement: PhotonJudgement = PhotonOrchardField.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .unripe: return .failedCommit(judgement)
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
