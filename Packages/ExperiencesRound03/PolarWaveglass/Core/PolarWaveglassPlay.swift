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
// Feature R03-G09-08 T-R03G0908-009 (research D3; contracts/persistence.md): `PolarPlayState` (public memberwise
// initializer, so a save can build a state to check) carries the fingerprint, which the play forwards to (same bytes);
// at the end of the file `Outcome(canonicalText:)`, the exact inverse of `canonicalText`, and the restore check
// `restoreCheck(level:state:)` (closed form through `RingTurns.holds`) with `init?(level:restoring:)`.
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

/// The state of a play. The fingerprint covers the level, the setting, the moves spent and the outcome, not
/// `lastTick` (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct PolarPlayState: Hashable, Sendable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// Every lens's petals, amplitude and twist.
    public let setting: PolarSetting
    /// The moves spent, 0 … the level's budget.
    public let moves: Int
    /// The tick of the last accepted action; nil before the first accepted action.
    public let lastTick: Int?
    /// The outcome.
    public let outcome: PolarWaveglassPlay.Outcome

    /// A state of the given values, unchecked: ``PolarWaveglassPlay`` makes only valid ones, and a state built
    /// elsewhere (for example from a save) is checked by ``PolarWaveglassPlay/restoreCheck(level:state:)`` before a
    /// play restores it. Exact; deterministic; cost O(1).
    public init(levelFingerprint: String, setting: PolarSetting, moves: Int, lastTick: Int?,
                outcome: PolarWaveglassPlay.Outcome) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.moves = moves
        self.lastTick = lastTick
        self.outcome = outcome
    }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint, every lens's petals, amplitude and twist in lens order (keys `petals`, `amplitudes`,
    /// `twists`), the moves spent and the outcome's ``PolarWaveglassPlay/Outcome/canonicalText``; `lastTick` is
    /// excluded. The same bytes as the play's fingerprint since R03-G09-01. Deterministic on every platform; cost
    /// O(lenses).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let petals: [Int]
            let amplitudes: [Int]
            let twists: [Int]
            let moves: Int
            let outcome: String
        }
        return CanonicalJSON.fingerprint(Covered(levelFingerprint: levelFingerprint, petals: setting.petals,
                                                 amplitudes: setting.amplitudes, twists: setting.twists,
                                                 moves: moves, outcome: outcome.canonicalText))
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

    /// The play's state: the level fingerprint, the setting, the moves spent, the last tick and the outcome (the undo
    /// and redo lists are not part of it). Exact; cost O(lenses) to copy the setting.
    public var state: PolarPlayState {
        PolarPlayState(levelFingerprint: levelFingerprint, setting: setting, moves: moves, lastTick: tick,
                       outcome: outcome)
    }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits) of the level fingerprint, every lens's petals,
    /// amplitude and twist in lens order, the moves spent and the outcome's ``Outcome/canonicalText``; the last tick
    /// and the undo and redo lists are excluded, so the same accepted actions on different ticks give the same
    /// fingerprints and undo restores an earlier fingerprint exactly. Equal to ``PolarPlayState/fingerprint`` of
    /// ``state`` (the bytes are unchanged since R03-G09-01). Deterministic on every platform; cost O(lenses).
    public var fingerprint: String { state.fingerprint }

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

    /// The outcome a commit gives at `setting` (shared by ``apply(_:)`` and ``restoreCheck(level:state:)``):
    /// ``PolarWaveglassRim/judge(_:_:)`` mapped as solved → `solved`, impossible → `impossible`, any other →
    /// `failedCommit` of it. Deterministic; cost one judgement.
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

extension PolarWaveglassPlay.Outcome {
    /// The outcome whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: `open`, `solved`,
    /// `impossible`, or `failedCommit ` (one space) followed by a judgement's text that the catalog's contrast parser
    /// (`PolarCurriculum.judgement(text:)`: `gateMissed`, `crestOutsideWindow`, `strayCrest` or `shardCrossed` with
    /// canonical decimals) reads. Exact inverse of ``canonicalText``. Deterministic; cost O(text length).
    public init?(canonicalText: String) {
        let outcome: PolarWaveglassPlay.Outcome
        switch canonicalText {
        case "open": outcome = .open
        case "solved": outcome = .solved
        case "impossible": outcome = .impossible
        default:
            let prefix: String = "failedCommit "
            guard canonicalText.hasPrefix(prefix),
                  let judgement = PolarCurriculum.judgement(text: String(canonicalText.dropFirst(prefix.count))) else {
                return nil
            }
            outcome = .failedCommit(judgement)
        }
        guard outcome.canonicalText == canonicalText else { return nil }
        self = outcome
    }
}

// MARK: - Restore (R03-G09-08)

// Feature R03-G09-08 T-R03G0908-009 (research D3; spec Session 2026-12-22 Q1; contracts/persistence.md). A play is
// restored from a stored state only when the state is one the play can hold. Every snapshot the play holds is the
// start setting followed by exactly `moves` ±1 dial steps on adjustable dials (undo and redo restore such snapshots;
// restart returns to the start with 0 moves; a commit changes neither). Each adjustable dial is an independent ring:
// petals and amplitude on the ring of their sorted allowed lists (sizes 2 … 6 and 2 … 4), the twist on the ring of 24;
// so the setting is held at m moves exactly when `RingTurns.holds(moves: m, sizes:, distances:)` holds over the
// adjustable dials (no adjustable dial: m = 0; else m ≥ d = Σ ring distances and m − d even, or some odd ring of size c
// with c − 2·distance ≤ m − d). A closed form; no search. Every accepted action has its own strictly increasing tick
// ≥ 0, so the last tick is nil only before the first action (0 moves, `open`), ≥ m − 1 after m steps, and ≥ m when a
// commit (a later action) gave the outcome. Then the outcome is `open` or exactly the outcome the play's own commit
// rule (`committedOutcome(level:setting:)`, reused, not copied) gives at that setting (else `statusMismatch`). The
// restored play's undo and redo lists start empty.

extension PolarWaveglassPlay {
    /// Checks whether `state` can be restored as a play of `level`. Range checks first
    /// (``PlayRestoreCheck/invalidPlay``), in order: the level fingerprint equals `level.fingerprint`; one petal
    /// count, amplitude and twist per lens; every petal count in its lens's `allowedPetals` and every amplitude in its
    /// `allowedAmplitudes` (a one-value dial thus at its start); every twist in 0 … 23 (not reduced modulo 24) and a
    /// twist that is not adjustable at its start twist; 0 ≤ moves ≤ budget; the dial distance from the start setting
    /// (``PolarWaveglassRim/dialSteps(_:from:to:)``) exists and `RingTurns.holds(moves:sizes:distances:)` holds over
    /// the adjustable dials (see the section comment); the last tick nil only with 0 moves and `open`, otherwise
    /// ≥ 0, ≥ moves − 1 when `open` and ≥ moves for any other outcome. Then the outcome
    /// (``PlayRestoreCheck/statusMismatch`` otherwise): `open` is always valid; any other outcome must equal what a
    /// commit gives at the stored setting. Deterministic; cost O(lenses · |allowed|) plus the level fingerprint, plus
    /// one judgement for an outcome other than `open`.
    public static func restoreCheck(level: PolarWaveglassLevel, state: PolarPlayState) -> PlayRestoreCheck {
        let setting: PolarSetting = state.setting
        let lensCount: Int = level.lenses.count
        guard state.levelFingerprint == level.fingerprint, setting.petals.count == lensCount,
              setting.amplitudes.count == lensCount, setting.twists.count == lensCount else { return .invalidPlay }
        var sizes: [Int] = []
        var distances: [Int] = []
        sizes.reserveCapacity(3 * lensCount)
        distances.reserveCapacity(3 * lensCount)
        for (index, lens) in level.lenses.enumerated() {
            guard let petalsStart = lens.allowedPetals.firstIndex(of: lens.petals),
                  let petalsNow = lens.allowedPetals.firstIndex(of: setting.petals[index]),
                  let amplitudeStart = lens.allowedAmplitudes.firstIndex(of: lens.amplitude),
                  let amplitudeNow = lens.allowedAmplitudes.firstIndex(of: setting.amplitudes[index]) else {
                return .invalidPlay
            }
            if lens.petalsAdjustable {
                let count: Int = lens.allowedPetals.count
                sizes.append(count)
                distances.append(RingTurns.distance(from: petalsStart, to: petalsNow, count: count))
            }
            if lens.amplitudeAdjustable {
                let count: Int = lens.allowedAmplitudes.count
                sizes.append(count)
                distances.append(RingTurns.distance(from: amplitudeStart, to: amplitudeNow, count: count))
            }
            let twist: Int = setting.twists[index]
            guard twist >= 0 && twist < PolarWaveglassLevel.spokes else { return .invalidPlay }
            if lens.twistAdjustable {
                sizes.append(PolarWaveglassLevel.spokes)
                distances.append(RingTurns.distance(from: lens.twist, to: twist, count: PolarWaveglassLevel.spokes))
            } else if twist != lens.twist {
                return .invalidPlay
            }
        }
        let moves: Int = state.moves
        guard moves >= 0, moves <= level.budget,
              PolarWaveglassRim.dialSteps(level, from: level.startSetting, to: setting) != nil,
              RingTurns.holds(moves: moves, sizes: sizes, distances: distances) else { return .invalidPlay }
        if let lastTick = state.lastTick {
            guard lastTick >= 0 else { return .invalidPlay }
            let least: Int = state.outcome == .open ? moves - 1 : moves
            if lastTick < least { return .invalidPlay }
        } else if moves != 0 || state.outcome != .open {
            return .invalidPlay
        }
        return PlayRestoreCheck.status(state.outcome, playing: .open) {
            committedOutcome(level: level, setting: setting)
        }
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``PlayRestoreCheck/valid``. The setting, the moves, the last tick and the outcome are kept exactly as given, and
    /// the undo and redo lists start empty (the history before the save is not kept), so an undo or redo right after a
    /// restore is refused, a restart still returns to the level's start setting, and an action with a tick at or
    /// below `state.lastTick` is refused as a stale tick, as in any play. Deterministic; cost as
    /// ``restoreCheck(level:state:)``.
    public init?(level: PolarWaveglassLevel, restoring state: PolarPlayState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.setting = state.setting
        self.moves = state.moves
        self.tick = state.lastTick
        self.outcome = state.outcome
    }
}
