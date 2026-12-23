// SurfaceSonataPlay — feature R03-G14-01 T-R03G1401-013 (agent C) (FR-R03G1401-008, 009, 011; User Stories 2 and
// 4; spec §Replay, invalid actions, UI and limits, edge cases "frequency stop", "non-increasing tick", "budget spent",
// "restart at the start" and "repeated commit"; data-model.md §SurfaceSonataPlay; contracts/surface-sonata-core.md).
// One play of a Surface Sonata level: the frequency and phase of every patch (the level's start setting at first),
// the moves spent, the tick of the last accepted action (none before the first), the outcome and the undo and redo
// lists of (setting, moves) snapshots.
// An action — `turn` of one patch dial, `undo`, `redo`, `restart`, `commit` — is validated in this order (spec
// §Replay, invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick
// at or below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown dial (the id is not the
// canonical `f<k>` or `p<k>` of a patch of the level: a patch index past the last, a sign or leading zero, any other
// text), 4 bad direction (a direction other than +1 or −1), 5 pinned patch (either dial of a pinned patch), 6
// frequency stop (a frequency turn past 1 or 4), 7 budget exhausted (a turn with every move spent; commit, undo, redo
// and restart are never refused for the budget); undo and redo with an empty list are refused as nothing to undo or
// redo. A refused action changes nothing and carries the cue of spec §Replay, invalid actions.
// An accepted turn changes one dial through `SurfaceSonataMembrane.turned`, the one turn rule the puzzle also uses
// (a phase wraps 11 ↔ 0, a frequency stops at 1 and 4), spends 1 move, sets the outcome back to `open` and is recorded
// in `SnapshotHistory` (which clears redo). A turn is never refused for what the membrane then shows
// (FR-R03G1401-008): a bead that would teeter, leave its cradle or collide is judged at commit only. Undo and redo
// exchange (setting, moves) snapshots and set the outcome to `open`. Restart is always accepted while play is open: it
// records, returns to the start setting with 0 moves and `open` (an undoable step, also at the start). Commit judges
// the setting with `SurfaceSonataMembrane.judge`: solved and impossible end play; `unsettled` is `failedCommit` and
// leaves the setting, the moves and the history unchanged (commit records nothing), so a repeated commit returns the
// same judgement. Every accepted action sets the last tick to its tick. The play is fingerprinted with
// `CanonicalJSON.fingerprint` without the last tick (as in Spectrum Garden). Integers only; no clock, no random
// source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G1401-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Dial ids are `f<k>` (the frequency dial of patch k) and `p<k>`
/// (its phase dial), k decimal with no sign and no leading zero, checked only by ``SurfaceSonataPlay/apply(_:)``.
public enum SurfaceSonataAction: Sendable, Hashable, Codable {
    /// Turns the dial `dial` of an unpinned patch one step: `direction` +1 or −1; costs 1 move.
    case turn(dial: String, direction: Int, tick: Int)
    /// Restores the snapshot before the last accepted turn, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start setting with no move spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the setting: solved or impossible end play, an unsettled membrane leaves it open; free.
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
        /// A turn id that is not the canonical `f<k>` or `p<k>` of a patch of the level.
        case unknownDial
        /// A turn whose direction is not +1 or −1.
        case badDirection
        /// A turn of either dial of a pinned patch.
        case pinnedPatch
        /// A frequency turn past 1 or 4.
        case frequencyStop
        /// A turn with every move of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The dial shakes (an unknown dial, a bad direction).
        case shakeDial
        /// The dial shows its lock (a pinned patch).
        case lockDial
        /// The frequency dial bumps against its stop (a frequency stop).
        case bumpStop
        /// The move budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeDial` for unknownDial and badDirection, `lockDial` for pinnedPatch, `bumpStop`
        /// for frequencyStop, `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownDial, .badDirection: self = .shakeDial
            case .pinnedPatch: self = .lockDial
            case .frequencyStop: self = .bumpStop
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

/// One play of a Surface Sonata level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(1) plus the setting copy, O(patches), and one judgement (24 samples, at most
/// 4 beads rolling at most 23 steps each) for a commit.
public struct SurfaceSonataPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted turn, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (always `unsettled`, never `solved` or `impossible`). Play
        /// stays open.
        case failedCommit(SonataJudgement)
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
        /// `failedCommit ` followed by the judgement's ``SonataJudgement/canonicalText``
        /// (`unsettled:<teetering>:<outside>:<colliding>`, each list joined by `,`), for example
        /// `failedCommit unsettled::0:`. Distinct per outcome; exact; cost O(beads).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit " + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G1401-009): every patch's dials and the moves spent.
    private struct Snapshot: Sendable, Equatable {
        let setting: SonataSetting
        let moves: Int
    }

    /// The level being played; never changed by the play.
    public let level: SurfaceSonataLevel
    /// The frequency and phase of every patch, in patch order; at first the level's start setting.
    public private(set) var setting: SonataSetting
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
    /// Cost O(patches) plus the level fingerprint.
    public init(level: SurfaceSonataLevel) {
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
    /// level fingerprint (key `levelFingerprint`), the frequency and phase of every patch in patch order (keys
    /// `frequencies` and `phases`), the moves spent (key `moves`) and the outcome's ``Outcome/canonicalText`` (key
    /// `outcome`); the last tick and the undo and redo lists are excluded, so the same accepted actions on different
    /// ticks give the same fingerprints and undo restores an earlier fingerprint exactly. Deterministic on every
    /// platform; cost O(patches + beads).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let frequencies: [Int]
            let phases: [Int]
            let moves: Int
            let outcome: String
        }
        return CanonicalJSON.fingerprint(Covered(levelFingerprint: levelFingerprint,
                                                 frequencies: setting.frequencies, phases: setting.phases,
                                                 moves: moves, outcome: outcome.canonicalText))
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownDial, badDirection, pinnedPatch, frequencyStop,
    /// budgetExhausted (turns only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(patches + |id|), plus one judgement for a commit.
    public mutating func apply(_ action: SurfaceSonataAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .turn(let dial, let direction, _):
            let checked: Result<SonataSetting, ActionRejected> = Self.checkTurn(level, setting, dial, direction)
            let next: SonataSetting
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

    /// The setting after turning the dial `dial` by `direction` from `setting`, or the refusal of the first failed
    /// check in the order unknownDial (``SurfaceSonataMembrane/control(_:id:)`` names no dial of a patch of the
    /// level), badDirection (not +1 or −1), pinnedPatch (the patch is pinned), frequencyStop
    /// (``SurfaceSonataMembrane/turned(_:_:_:)`` refuses the step of an unpinned patch's dial: a frequency past 1 or
    /// 4). The budget is not checked here. Deterministic; cost O(|id| + patches).
    static func checkTurn(_ level: SurfaceSonataLevel, _ setting: SonataSetting, _ dial: String,
                          _ direction: Int) -> Result<SonataSetting, ActionRejected> {
        guard let control = SurfaceSonataMembrane.control(level, id: dial), control >= 0,
              control / 2 < level.amplitudes.count else {
            return .failure(ActionRejected(reason: .unknownDial))
        }
        guard let turn = DialTurn(control: control, direction: direction) else {
            return .failure(ActionRejected(reason: .badDirection))
        }
        if level.pinned.contains(control / 2) { return .failure(ActionRejected(reason: .pinnedPatch)) }
        guard let next = SurfaceSonataMembrane.turned(level, setting, turn) else {
            // A known dial of an unpinned patch with a valid direction is refused only at a frequency stop.
            return .failure(ActionRejected(reason: .frequencyStop))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `setting`: ``SurfaceSonataMembrane/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, unsettled → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: SurfaceSonataLevel, setting: SonataSetting) -> Outcome {
        let judgement: SonataJudgement = SurfaceSonataMembrane.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .unsettled: return .failedCommit(judgement)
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
