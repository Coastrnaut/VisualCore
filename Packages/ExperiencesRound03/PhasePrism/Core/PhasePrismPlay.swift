// PhasePrismPlay — feature R03-G08-01 T-R03G0801-011 (agent C) (FR-R03G0801-008, 009, 011; User Stories 2 and 4;
// clarifications 1, 2, 3 and 4; spec §Invalid action, §Replay, edge cases "non-increasing tick", "budget spent",
// "restart at the start" and "repeated commit"; contracts/phase-prism-core.md). One play of a Phase Prism level: every
// chamber's phase and every packet's harmonic (the level's start setting at first), the moves spent, the tick of the
// last accepted action, the outcome and the undo and redo lists of snapshots (setting, moves spent).
// An action — `phase`, `harmonic`, `undo`, `redo`, `restart`, `commit` — is validated in this order (FR-R03G0801-008):
// 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick at or below the last
// accepted tick), 3 unknown control (a chamber outside the level's chambers, a packet outside its packets), 4 bad
// direction (a dial step whose direction is neither +1 nor −1), 5 fixed chamber or locked harmonic (a packet with one
// allowed harmonic), 6 budget exhausted (a dial step with every move spent; commit, undo, redo and restart are never
// refused for the budget, clarification 2); undo and redo with an empty list are refused as nothing to undo or redo.
// A refused action changes nothing and carries the cue of spec §Invalid action. An accepted dial step moves to
// `PhasePrismCrystal.stepped` (a phase wraps on the ring of 4, a harmonic moves cyclically in the sorted allowed list,
// clarification 4), spends 1 move, sets the outcome back to `open` and is recorded in `SnapshotHistory` (which clears
// redo). Undo and redo exchange (setting, moves) snapshots and set the outcome to `open`. Restart is always accepted
// while play is open: it records, returns to the start setting with 0 moves and `open` (an undoable step, also at the
// start, clarification 3). Commit judges the setting with `PhasePrismCrystal.judge`: solved and impossible end play;
// any other judgement is `failedCommit` and leaves the setting, the moves and the history unchanged (commit records
// nothing, clarification 1), so a repeated commit returns the same judgement. Every accepted action sets the last tick
// to its tick. The state is fingerprinted with `CanonicalJSON.fingerprint` without the last tick. Integers only; no
// clock, no random source.
// Feature R03-G08-08 T-R03G0808-009 (research D3; contracts/persistence.md): the state's initializer is public, so a
// save can build a state to check; at the end of the file `PrismOutcome(canonicalText:)` and
// `PrismJudgement(canonicalText:)`, the exact inverses of `canonicalText`, and the restore check
// `restoreCheck(level:state:)` (closed form, with the parity rule) with `init?(level:restoring:)`.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G0801-008). `tick` is the input tick it was made on, checked only for strict
/// increase; a dial step's `direction` must be +1 or −1.
public enum PhasePrismAction: Hashable, Sendable, Codable {
    /// Steps the phase dial of chamber `chamber` (an index into the level's chambers) by `direction`; costs 1 move.
    /// Control `chamber.<chamber>`.
    case phase(chamber: Int, direction: Int, tick: Int)
    /// Steps the harmonic dial of packet `packet` (an index into the level's packets) by `direction`; costs 1 move.
    /// Control `harmonic.<packet>`.
    case harmonic(packet: Int, direction: Int, tick: Int)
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
        case .phase(_, _, let tick), .harmonic(_, _, let tick): tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }

    /// The stable control id: `chamber.<i>` or `harmonic.<p>` (the index in decimal, a negative one with its sign),
    /// else `undo`, `redo`, `restart` or `commit`. Exact; cost O(digits).
    public var control: String {
        switch self {
        case .phase(let chamber, _, _): "chamber.\(chamber)"
        case .harmonic(let packet, _, _): "harmonic.\(packet)"
        case .undo: "undo"
        case .redo: "redo"
        case .restart: "restart"
        case .commit: "commit"
        }
    }
}

/// Why an action was refused (spec §Invalid action; FR-R03G0801-008), in validation order.
public enum PrismRejectReason: String, Error, Sendable, Codable, CaseIterable {
    /// Any action after the level was solved or reported impossible.
    case levelEnded
    /// The tick is at or below the tick of the last accepted action.
    case staleTick
    /// A dial step names a chamber outside the level's chambers or a packet outside its packets.
    case unknownControl
    /// A dial step whose direction is neither +1 nor −1.
    case badDirection
    /// A phase step of a chamber that is not adjustable.
    case fixedChamber
    /// A harmonic step of a packet with one allowed harmonic.
    case harmonicLocked
    /// A dial step with every move of the budget spent.
    case budgetExhausted
    /// An undo with an empty undo list.
    case nothingToUndo
    /// A redo with an empty redo list.
    case nothingToRedo
}

/// The visual cue shown for a refused action (spec §Invalid action).
public enum PrismCue: String, Sendable, Codable {
    /// The dial shakes (an unknown control, a direction other than ±1).
    case shakeDial
    /// The dial shows its lock (a fixed chamber, a locked harmonic).
    case lockDial
    /// The move budget flashes (budget exhausted).
    case flashBudget
    /// No cue (level ended, stale tick, nothing to undo or redo).
    case none

    /// The cue of `reason`: `shakeDial` for unknownControl and badDirection; `lockDial` for fixedChamber and
    /// harmonicLocked; `flashBudget` for budgetExhausted; `none` otherwise. Exact; cost O(1).
    public init(reason: PrismRejectReason) {
        switch reason {
        case .unknownControl, .badDirection: self = .shakeDial
        case .fixedChamber, .harmonicLocked: self = .lockDial
        case .budgetExhausted: self = .flashBudget
        case .levelEnded, .staleTick, .nothingToUndo, .nothingToRedo: self = .none
        }
    }
}

/// A refused action: the reason and its cue. The play's state is unchanged.
public struct PrismRejection: Error, Sendable, Equatable {
    /// Why the action was refused.
    public let reason: PrismRejectReason
    /// The cue of the reason (``PrismCue/init(reason:)``).
    public let cue: PrismCue

    /// A refusal of `reason` with its cue of spec §Invalid action. Exact; cost O(1).
    public init(reason: PrismRejectReason) {
        self.reason = reason
        self.cue = PrismCue(reason: reason)
    }
}

/// The outcome of a play.
public enum PrismOutcome: Hashable, Sendable {
    /// The player may act; no commit since the last accepted dial step, undo, redo or restart.
    case open
    /// The last commit did not solve; its judgement. Play stays open (clarification 1).
    case failedCommit(PrismJudgement)
    /// A commit solved the level; play has ended.
    case solved
    /// A commit on a level marked `certifiedImpossible`; play has ended.
    case impossible

    /// The outcome's canonical text, covered by the state fingerprint: `open`, `solved`, `impossible`, or
    /// `failedCommit ` followed by the judgement's ``PrismJudgement/canonicalText``. Distinct per outcome; exact;
    /// cost O(1).
    public var canonicalText: String {
        switch self {
        case .open: "open"
        case .failedCommit(let judgement): "failedCommit " + judgement.canonicalText
        case .solved: "solved"
        case .impossible: "impossible"
        }
    }

    /// Whether play has ended (solved or impossible); every action is then refused as `levelEnded`. Exact; cost O(1).
    public var hasEnded: Bool {
        switch self {
        case .solved, .impossible: true
        case .open, .failedCommit: false
        }
    }
}

/// The state of a play. The fingerprint covers the level, the setting, the moves spent and the outcome, not
/// `lastTick` (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct PrismPlayState: Hashable, Sendable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// Every chamber's phase and every packet's harmonic.
    public let setting: PrismSetting
    /// The moves spent, 0 … the level's budget.
    public let moves: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The outcome.
    public let outcome: PrismOutcome

    /// A state of the given values, unchecked: ``PhasePrismPlay`` makes only valid ones, and a state built elsewhere
    /// (for example from a save) is checked by ``PhasePrismPlay/restoreCheck(level:state:)`` before a play restores
    /// it. Public since R03-G08-08. Exact; deterministic; cost O(1).
    public init(levelFingerprint: String, setting: PrismSetting, moves: Int, lastTick: Int, outcome: PrismOutcome) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.moves = moves
        self.lastTick = lastTick
        self.outcome = outcome
    }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint, every chamber's phase and every packet's harmonic in index order, the moves spent and the
    /// outcome's canonical text; `lastTick` is excluded. Deterministic on every platform; cost O(chambers + packets).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let phases: [Int]
            let harmonics: [Int]
            let moves: Int
            let outcome: String
        }
        return CanonicalJSON.fingerprint(Covered(levelFingerprint: levelFingerprint, phases: setting.phases,
                                                 harmonics: setting.harmonics, moves: moves,
                                                 outcome: outcome.canonicalText))
    }
}

/// One play of a Phase Prism level (see the file header for the validation order and the rules). Deterministic;
/// every action costs O(chambers + packets), plus one judgement for a commit.
public struct PhasePrismPlay: Sendable, Equatable {
    /// What undo and redo restore (FR-R03G0801-009).
    private struct Snapshot: Sendable, Equatable {
        let setting: PrismSetting
        let moves: Int
    }

    /// The level being played; never changed by the play.
    public let level: PhasePrismLevel
    /// The current state; at first the level's start setting, 0 moves, last tick 0, outcome `open`.
    public private(set) var state: PrismPlayState
    /// The undo and redo lists of (setting, moves) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()

    /// A play at the level's start: its start setting, no move spent, tick 0, `open`, empty undo and redo lists.
    /// Cost O(chambers + packets) plus the level fingerprint.
    public init(level: PhasePrismLevel) {
        self.level = level
        self.state = PrismPlayState(levelFingerprint: level.fingerprint, setting: level.startSetting, moves: 0,
                                    lastTick: 0, outcome: .open)
    }

    /// Applies `action` and returns the new state, or refuses it without any change, in the validation order of
    /// FR-R03G0801-008: levelEnded, staleTick, unknownControl, badDirection, fixedChamber or harmonicLocked,
    /// budgetExhausted (dial steps only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(chambers + packets), plus one judgement for a commit.
    public mutating func apply(_ action: PhasePrismAction) -> Result<PrismPlayState, PrismRejection> {
        if state.outcome.hasEnded { return .failure(PrismRejection(reason: .levelEnded)) }
        if action.tick <= state.lastTick { return .failure(PrismRejection(reason: .staleTick)) }
        let tick: Int = action.tick
        switch action {
        case .phase(let chamber, let direction, _):
            guard chamber >= 0 && chamber < level.chambers.count else {
                return .failure(PrismRejection(reason: .unknownControl))
            }
            if direction != 1 && direction != -1 { return .failure(PrismRejection(reason: .badDirection)) }
            if !level.chambers[chamber].adjustable { return .failure(PrismRejection(reason: .fixedChamber)) }
            return step(.chamber(chamber), direction: direction, tick: tick)
        case .harmonic(let packet, let direction, _):
            guard packet >= 0 && packet < level.packets.count else {
                return .failure(PrismRejection(reason: .unknownControl))
            }
            if direction != 1 && direction != -1 { return .failure(PrismRejection(reason: .badDirection)) }
            if !level.packets[packet].isAdjustable { return .failure(PrismRejection(reason: .harmonicLocked)) }
            return step(.harmonic(packet: packet), direction: direction, tick: tick)
        case .undo:
            guard let previous = history.undo(from: current) else {
                return .failure(PrismRejection(reason: .nothingToUndo))
            }
            restore(previous, outcome: .open, tick: tick)
        case .redo:
            guard let next = history.redo(from: current) else {
                return .failure(PrismRejection(reason: .nothingToRedo))
            }
            restore(next, outcome: .open, tick: tick)
        case .restart:
            history.record(current)
            restore(Snapshot(setting: level.startSetting, moves: 0), outcome: .open, tick: tick)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, setting: state.setting), tick: tick)
        }
        return .success(state)
    }

    /// The outcome a commit gives at `setting` (shared by ``apply(_:)`` and ``restoreCheck(level:state:)``): the
    /// judgement `PhasePrismCrystal.judge` mapped as solved → `solved`, impossible → `impossible`, any other →
    /// `failedCommit` of it. Deterministic; cost one judgement.
    private static func committedOutcome(level: PhasePrismLevel, setting: PrismSetting) -> PrismOutcome {
        let judgement: PrismJudgement = PhasePrismCrystal.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .beadDim, .trapLit: return .failedCommit(judgement)
        }
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(setting: state.setting, moves: state.moves)
    }

    /// A dial step of `variable` by `direction` whose control, direction and lock were already checked:
    /// the budget, then `PhasePrismCrystal.stepped`; records the current snapshot (clearing redo) and moves on with
    /// one more move and the outcome `open`.
    private mutating func step(_ variable: PrismVariable, direction: Int,
                               tick: Int) -> Result<PrismPlayState, PrismRejection> {
        if state.moves >= level.budget { return .failure(PrismRejection(reason: .budgetExhausted)) }
        guard let setting = PhasePrismCrystal.stepped(level, state.setting, variable: variable,
                                                      direction: direction) else {
            // Unreachable after the checks above (index, direction and lock); refused rather than trusted.
            return .failure(PrismRejection(reason: .unknownControl))
        }
        history.record(current)
        restore(Snapshot(setting: setting, moves: state.moves + 1), outcome: .open, tick: tick)
        return .success(state)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: PrismOutcome, tick: Int) {
        state = PrismPlayState(levelFingerprint: state.levelFingerprint, setting: snapshot.setting,
                               moves: snapshot.moves, lastTick: tick, outcome: outcome)
    }
}

// MARK: - Canonical text, inverse (R03-G08-08)

// Feature R03-G08-08 T-R03G0808-009 (research D3; data-model.md; contracts/persistence.md). The save form stores the
// outcome as its canonical text; `PrismOutcome(canonicalText:)` gives the outcome whose `canonicalText` is exactly the
// given string and nil for any other string (an unknown word, a missing or extra field, a sign, a leading zero, a
// non-decimal digit, an integer beyond `Int`, a double or edge space). Indices, layers, lanes and intensities are
// never negative, so no sign is accepted. A `failedCommit` judgement the judge of the level would never give (for
// example `failedCommit solved`) is still parsed here; the restore check refuses it as a status mismatch.

extension PrismJudgement {
    /// The judgement whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: `solved`,
    /// `impossible`, `beadDim:<packet>,<layer>,<lane>,<n>/<d>` or `trapLit:<trap>,<packet>,<n>/<d>`, integers decimal
    /// with no sign and no leading zero ("0" itself allowed, ``CurriculumText/canonicalInteger(_:)``), no space.
    /// Exact inverse of ``canonicalText``. Deterministic; cost O(text length).
    public init?(canonicalText: String) {
        let judgement: PrismJudgement
        switch canonicalText {
        case "solved":
            judgement = .solved
        case "impossible":
            judgement = .impossible
        default:
            let head: [Substring] = canonicalText.split(separator: ":", omittingEmptySubsequences: false)
            guard head.count == 2 else { return nil }
            let fields: [Substring] = head[1].split(separator: ",", omittingEmptySubsequences: false)
            guard let last = fields.last else { return nil }
            let ratio: [Substring] = last.split(separator: "/", omittingEmptySubsequences: false)
            guard ratio.count == 2, let numerator = CurriculumText.canonicalInteger(ratio[0]),
                  let denominator = CurriculumText.canonicalInteger(ratio[1]) else { return nil }
            var values: [Int] = []
            for field in fields.dropLast() {
                guard let value = CurriculumText.canonicalInteger(field) else { return nil }
                values.append(value)
            }
            switch head[0] {
            case "beadDim":
                guard values.count == 3 else { return nil }
                judgement = .beadDim(packet: values[0], layer: values[1], lane: values[2], numerator: numerator,
                                     denominator: denominator)
            case "trapLit":
                guard values.count == 2 else { return nil }
                judgement = .trapLit(trap: values[0], packet: values[1], numerator: numerator,
                                     denominator: denominator)
            default:
                return nil
            }
        }
        guard judgement.canonicalText == canonicalText else { return nil }
        self = judgement
    }
}

extension PrismOutcome {
    /// The outcome whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: `open`, `solved`,
    /// `impossible`, or `failedCommit ` (one space) followed by a judgement's text that
    /// ``PrismJudgement/init(canonicalText:)`` reads. Exact inverse of ``canonicalText``. Deterministic; cost O(text
    /// length).
    public init?(canonicalText: String) {
        let outcome: PrismOutcome
        switch canonicalText {
        case "open": outcome = .open
        case "solved": outcome = .solved
        case "impossible": outcome = .impossible
        default:
            let prefix: String = "failedCommit "
            guard canonicalText.hasPrefix(prefix),
                  let judgement = PrismJudgement(canonicalText: String(canonicalText.dropFirst(prefix.count))) else {
                return nil
            }
            outcome = .failedCommit(judgement)
        }
        guard outcome.canonicalText == canonicalText else { return nil }
        self = outcome
    }
}

// MARK: - Restore (R03-G08-08)

// Feature R03-G08-08 T-R03G0808-009 (research D3; spec clarification Q1; contracts/persistence.md). A play is restored
// from a stored state only when the state is one the play can hold. Every snapshot the play holds is the start setting
// followed by exactly `moves` ±1 dial turns on adjustable variables (undo and redo restore such snapshots; restart
// returns to the start with 0 moves). On a ring of even size (a chamber's ring of 4; a packet with 2 or 4 allowed
// harmonics) a walk of w turns ends at a distance d_i ≤ w with w − d_i even; only a ring of 3 (a packet with 3 allowed
// harmonics) changes the parity: an odd excess needs d_p = 1 (excess 1 from w = 2), or d_p = 0 with an excess of at
// least 3. So with d the dial distance from the start (`PhasePrismCrystal.dialSteps`) and m the moves, the setting is
// held at m moves exactly when (a) the level has no adjustable variable and m = 0; (b) d ≤ m ≤ budget and m − d is
// even; or (c) d ≤ m ≤ budget, m − d is odd, and some adjustable packet with 3 allowed harmonics has d_p = 1, or
// d_p = 0 with m − d ≥ 3. A closed form; no search. Every move is an accepted step at its own tick and a commit comes
// after them at a later tick, so lastTick ≥ m, and ≥ m + 1 when the outcome is not `open`. Then the outcome is `open`
// or exactly the outcome the play's own commit rule (`committedOutcome(level:setting:)`, reused, not copied) gives at
// that setting (else `statusMismatch`). The restored play's undo and redo lists start empty.

extension PhasePrismPlay {
    /// Checks whether `state` can be restored as a play of `level`. Range checks first
    /// (``PlayRestoreCheck/invalidPlay``), in order: the level fingerprint equals `level.fingerprint`; one phase per
    /// chamber and one harmonic per packet; every phase in 0 … 3 (not reduced modulo 4) and a fixed chamber at its
    /// start phase; every harmonic in its packet's allowed list (a one-harmonic packet thus at its start harmonic);
    /// 0 ≤ moves ≤ budget and lastTick ≥ 0 (``PlayRestoreCheck/countersInRange(movesSpent:budget:lastTick:)``);
    /// moves ≥ d = `PhasePrismCrystal.dialSteps` from the start setting, with the parity rule of the section comment
    /// ((a) no adjustable variable: moves = 0; (b) moves − d even; (c) moves − d odd only with a 3-harmonic adjustable
    /// packet at ring distance 1 from its start, or at distance 0 with moves − d ≥ 3); lastTick ≥ moves, and
    /// lastTick ≥ moves + 1 when the outcome is not `open`. Then the outcome (``PlayRestoreCheck/statusMismatch``
    /// otherwise): `open` is always valid; any other outcome must equal what a commit gives at the stored setting.
    /// Deterministic; cost O(chambers + packets · |allowed|) plus the level fingerprint, plus one judgement for an
    /// outcome other than `open`.
    public static func restoreCheck(level: PhasePrismLevel, state: PrismPlayState) -> PlayRestoreCheck {
        let setting: PrismSetting = state.setting
        guard state.levelFingerprint == level.fingerprint, setting.phases.count == level.chambers.count,
              setting.harmonics.count == level.packets.count else { return .invalidPlay }
        for (index, chamber) in level.chambers.enumerated() {
            let phase: Int = setting.phases[index]
            guard phase >= 0 && phase <= 3 else { return .invalidPlay }
            if !chamber.adjustable && phase != chamber.phase { return .invalidPlay }
        }
        for (index, packet) in level.packets.enumerated() where !packet.allowed.contains(setting.harmonics[index]) {
            return .invalidPlay
        }
        let moves: Int = state.moves
        guard PlayRestoreCheck.countersInRange(movesSpent: moves, budget: level.budget, lastTick: state.lastTick),
              let distance = PhasePrismCrystal.dialSteps(level, from: level.startSetting, to: setting),
              moves >= distance, reachable(level: level, setting: setting, moves: moves, distance: distance),
              state.lastTick >= moves else { return .invalidPlay }
        if state.outcome != .open && state.lastTick <= moves { return .invalidPlay }
        return PlayRestoreCheck.status(state.outcome, playing: .open) {
            committedOutcome(level: level, setting: setting)
        }
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``PlayRestoreCheck/valid``. The state is kept exactly as given, its last tick included, and the undo and redo
    /// lists start empty (the history before the save is not kept), so an undo or redo right after a restore is
    /// refused, and an action with a tick at or below `state.lastTick` is refused as a stale tick, as in any play.
    /// Deterministic; cost as ``restoreCheck(level:state:)``.
    public init?(level: PhasePrismLevel, restoring state: PrismPlayState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.state = state
    }

    /// The parity rule of the section comment, given `moves ≥ distance` and a setting whose values passed the range
    /// checks: (a) with no adjustable chamber and no adjustable packet only 0 moves; (b) an even excess
    /// `moves − distance`; (c) an odd excess only with an adjustable packet of 3 allowed harmonics whose ring distance
    /// from its start harmonic is 1, or 0 with an excess of at least 3. Decided by the shared `RingTurns.holds`
    /// (R03-G09-08 L1) on one ring per adjustable variable: a chamber's ring of 4 phases and a packet's ring of
    /// |allowed| harmonics, each at its `RingTurns.distance` from the start as `PhasePrismCrystal.dialSteps` measures
    /// it, so `distance` (that sum, checked by the caller) is not read again. False when a harmonic is not in its
    /// allowed list (the caller has already refused that). Deterministic; cost O(chambers + packets · |allowed|).
    private static func reachable(level: PhasePrismLevel, setting: PrismSetting, moves: Int,
                                  distance: Int) -> Bool {
        var sizes: [Int] = []
        var distances: [Int] = []
        for (index, chamber) in level.chambers.enumerated() where chamber.adjustable {
            sizes.append(4)
            distances.append(RingTurns.distance(from: chamber.phase, to: setting.phases[index], count: 4))
        }
        for (index, packet) in level.packets.enumerated() where packet.isAdjustable {
            guard let start = packet.allowed.firstIndex(of: packet.harmonic),
                  let end = packet.allowed.firstIndex(of: setting.harmonics[index]) else { return false }
            sizes.append(packet.allowed.count)
            distances.append(RingTurns.distance(from: start, to: end, count: packet.allowed.count))
        }
        return RingTurns.holds(moves: moves, sizes: sizes, distances: distances)
    }
}
