// PolarWaveglassPlay — feature R03-G09-01 T-R03G0901-011 (agent C) (FR-R03G0901-008, 009, 011; User Stories 2 and 4;
// clarifications 2 and 3; spec §Invalid action, §Replay, edge cases "non-increasing tick", "budget spent", "restart at
// the start" and "repeated commit"; contracts/polar-waveglass-core.md). One play of a Polar Waveglass level: every
// lens's petals, amplitude and twist (the level's start setting at first), the moves spent, the tick of the last
// accepted action (none before the first), the outcome and the undo and redo lists of (setting, moves) snapshots.
// An action — `step` of a dial, `undo`, `redo`, `restart`, `commit` — is validated in this order (spec §Invalid
// action): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick at or below the
// last accepted tick; the first action may carry any tick ≥ 0), 3 unknown control (an id other than `lens<i>.petals`,
// `lens<i>.amplitude` or `lens<i>.twist` for an existing lens i, written in decimal without a sign or leading zero), 4
// bad direction (neither +1 nor −1), 5 fixed dial (a petal or amplitude list of one entry, a twist that is not
// adjustable), 6 budget exhausted (a dial step with every move spent; commit, undo, redo and restart are never refused
// for the budget); undo and redo with an empty list are refused as nothing to undo or redo. A refused action changes
// nothing and carries the cue of spec §Invalid action. An accepted dial step moves to `PolarWaveglassRim.stepped`
// (petals and amplitude move cyclically in their sorted allowed lists, the twist on the ring of 24, both through
// `RingTurns.stepped`), the one step rule the puzzle also uses, spends 1 move, sets the outcome back to `open` and is
// recorded in `SnapshotHistory` (which clears redo). A step is never refused for what the new rim crosses or misses
// (clarification 2): gates, windows and shards are judged at commit only. Undo and redo exchange (setting, moves)
// snapshots and set the outcome to `open`. Restart is always accepted while play is open: it records, returns to the
// start setting with 0 moves and `open` (an undoable step, also at the start). Commit judges the setting with
// `PolarWaveglassRim.judge`: solved and impossible end play; any other judgement is `failedCommit` and leaves the
// setting, the moves and the history unchanged (commit records nothing), so a repeated commit returns the same
// judgement. Every accepted action sets the last tick to its tick. The play is fingerprinted with
// `CanonicalJSON.fingerprint` without the last tick (as in Phase Prism). Control ids are read by
// `PolarVariable(controlID:)`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G0901-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0); a dial step's `direction` must be +1 or −1.
public enum PolarWaveglassAction: Sendable, Hashable, Codable {
    /// Steps the dial `control` (`lens<i>.petals`, `lens<i>.amplitude` or `lens<i>.twist`) by `direction`; costs
    /// 1 move.
    case step(control: String, direction: Int, tick: Int)
    /// Restores the snapshot before the last accepted dial step, restart or redo; free. Control `undo`.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free. Control `redo`.
    case redo(tick: Int)
    /// Returns to the level's start setting with no move spent; free, one undoable step, clears redo. Control
    /// `restart`.
    case restart(tick: Int)
    /// Judges the setting: solved or impossible end play, any other judgement leaves it open; free. Control `commit`.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .step(_, _, let tick): tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }

    /// The control id: a step's `control` as given (checked only by ``PolarWaveglassPlay/apply(_:)``), else `undo`,
    /// `redo`, `restart` or `commit`. Exact; cost O(1).
    public var controlID: String {
        switch self {
        case .step(let control, _, _): control
        case .undo: "undo"
        case .redo: "redo"
        case .restart: "restart"
        case .commit: "commit"
        }
    }
}

/// A refused action: the reason and its cue (spec §Invalid action). The play is unchanged.
public struct ActionRejected: Error, Sendable, Hashable {
    /// Why an action was refused, in validation order.
    public enum Reason: String, Sendable, Hashable, Codable, CaseIterable {
        /// Any action after the level was solved or reported impossible.
        case levelEnded
        /// The tick is at or below the tick of the last accepted action (or negative before the first).
        case staleTick
        /// A step names no dial of the level: not `lens<i>.petals|amplitude|twist` for an existing lens i.
        case unknownControl
        /// A step whose direction is neither +1 nor −1.
        case badDirection
        /// A step of a dial with one allowed value or of a twist that is not adjustable.
        case fixedDial
        /// A step with every move of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The dial shakes (an unknown control, a direction other than ±1).
        case shakeDial
        /// The dial shows its lock (a fixed dial).
        case lockDial
        /// The move budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeDial` for unknownControl and badDirection, `lockDial` for fixedDial,
        /// `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownControl, .badDirection: self = .shakeDial
            case .fixedDial: self = .lockDial
            case .budgetExhausted: self = .flashBudget
            case .levelEnded, .staleTick, .nothingToUndo, .nothingToRedo: self = .none
            }
        }
    }

    /// Why the action was refused.
    public let reason: Reason
    /// The cue of the reason (``Cue/init(reason:)``).
    public let cue: Cue

    /// A refusal of `reason` with its cue of spec §Invalid action. Exact; cost O(1).
    public init(reason: Reason) {
        self.reason = reason
        self.cue = Cue(reason: reason)
    }
}

/// One play of a Polar Waveglass level (see the file header for the validation order and the rules). Deterministic;
/// every action costs O(lenses), plus one judgement for a commit.
public struct PolarWaveglassPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted dial step, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (never `solved` or `impossible`). Play stays open.
        case failedCommit(PolarJudgement)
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
        /// `failedCommit ` followed by the judgement's ``PolarJudgement/canonicalText`` (for example
        /// `failedCommit crestOutsideWindow:0,112`). Distinct per outcome; exact; cost O(1).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit " + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G0901-009).
    private struct Snapshot: Sendable, Equatable {
        let setting: PolarSetting
        let moves: Int
    }

    /// The part of the play its fingerprint covers (the last tick excluded).
    private struct Covered: Encodable {
        let levelFingerprint: String
        let petals: [Int]
        let amplitudes: [Int]
        let twists: [Int]
        let moves: Int
        let outcome: String
    }

    /// The level being played; never changed by the play.
    public let level: PolarWaveglassLevel
    /// Every lens's petals, amplitude and twist; at first the level's start setting.
    public private(set) var setting: PolarSetting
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
    /// Cost O(lenses) plus the level fingerprint.
    public init(level: PolarWaveglassLevel) {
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

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits) of the level fingerprint, every lens's petals,
    /// amplitude and twist in lens order, the moves spent and the outcome's ``Outcome/canonicalText``; the last tick
    /// and the undo and redo lists are excluded, so the same accepted actions on different ticks give the same
    /// fingerprints and undo restores an earlier fingerprint exactly. Deterministic on every platform; cost O(lenses).
    public var fingerprint: String {
        CanonicalJSON.fingerprint(Covered(levelFingerprint: levelFingerprint, petals: setting.petals,
                                          amplitudes: setting.amplitudes, twists: setting.twists, moves: moves,
                                          outcome: outcome.canonicalText))
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Invalid action: levelEnded, staleTick, unknownControl, badDirection, fixedDial, budgetExhausted (dial
    /// steps only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list. Deterministic; cost
    /// O(lenses), plus one judgement for a commit.
    public mutating func apply(_ action: PolarWaveglassAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .step(let control, let direction, _):
            guard let variable = Self.variable(control, lensCount: level.lenses.count) else {
                return .failure(ActionRejected(reason: .unknownControl))
            }
            if direction != 1 && direction != -1 { return .failure(ActionRejected(reason: .badDirection)) }
            if !Self.isAdjustable(level.lenses[variable.lens], variable.dial) {
                return .failure(ActionRejected(reason: .fixedDial))
            }
            if moves >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
            guard let next = PolarWaveglassRim.stepped(level, setting, variable: variable,
                                                       direction: direction) else {
                // Unreachable after the checks above (control, direction and lock); refused rather than trusted.
                return .failure(ActionRejected(reason: .unknownControl))
            }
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

    /// The outcome a commit gives at `setting`: ``PolarWaveglassRim/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, any other → `failedCommit` of it. Deterministic; cost one judgement.
    private static func committedOutcome(level: PolarWaveglassLevel, setting: PolarSetting) -> Outcome {
        let judgement: PolarJudgement = PolarWaveglassRim.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .gateMissed, .crestOutsideWindow, .strayCrest, .shardCrossed: return .failedCommit(judgement)
        }
    }

    /// The dial named by `control` (``PolarVariable/init(controlID:)``: `lens<i>.petals`, `lens<i>.amplitude` or
    /// `lens<i>.twist`, i in decimal without sign or leading zero) when its lens i lies in 0 ..< `lensCount`; nil for
    /// any other string. Exact; cost O(|control|).
    static func variable(_ control: String, lensCount: Int) -> PolarVariable? {
        guard let variable = PolarVariable(controlID: control), variable.lens >= 0, variable.lens < lensCount else {
            return nil
        }
        return variable
    }

    /// Whether `dial` of `lens` can turn: petals and amplitude with more than one allowed value, the twist when
    /// `twistAdjustable`. Exact; cost O(1).
    static func isAdjustable(_ lens: PolarWaveglassLevel.Lens, _ dial: PolarDial) -> Bool {
        switch dial {
        case .petals: lens.petalsAdjustable
        case .amplitude: lens.amplitudeAdjustable
        case .twist: lens.twistAdjustable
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
