// RippleClockworkPlay — feature R03-G02-01 T-R03G0201-008 (agent B) (FR-R03G0201-007, 008, 009, 011; clarification 5
// and the second pass; research D6, D8; contracts/ripple-clockwork-core.md). One play of a Ripple Clockwork level: the
// control settings (the level's start settings at first), the moves spent, the tick of the last accepted action, the
// status and the undo and redo stacks of snapshots (settings, moves spent, status). An action — `turn`, `set`, `shift`,
// `undo`, `redo`, `restart`, `commit` — is validated in this order: level ended (status solved or failed; undo, redo
// and restart remain allowed), stale tick (tick below the last accepted tick; an equal tick is allowed), unknown
// control, invalid amount (turn by 0 or by more than the dial's steps either way; shift by anything but ±1), step out
// of range (set), ratio out of range (shift past either end; ratios do not wrap), budget exhausted (turn, set or shift
// with every move spent); undo and redo with an empty stack are refused as nothing to undo or redo. A refused action
// changes nothing. A turn wraps modulo the dial's steps; a turn, a set and a shift cost 1 move each; undo, redo,
// restart and commit are free. Every accepted action sets the last tick to its own tick. Turn, set, shift, restart and
// commit push the previous snapshot to the undo stack and clear the redo stack; undo and redo exchange snapshots
// between the stacks. A commit judges the settings with `RippleClockworkField.judge`: a level marked
// `certifiedImpossible` fails with `.impossible`; else a solving setting is `solved`; else with no move left the level
// fails with `.noMovesLeft`; else it is `blocked` with one reason: the first missed node in order (its first failing
// hold tick), otherwise the first volume contact. The state is fingerprinted as the SHA-256 of its canonical JSON
// (sorted keys) without the last tick. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a commit did not solve while moves remain: exactly one reason, chosen deterministically.
public enum ClockBlock: Sendable, Equatable {
    /// The first node in order that the particle does not hold, and the first of its hold ticks (0 … 511) outside it.
    case missedNode(order: Int, tick: Int)
    /// Every node is held, but the path touches a forbidden volume (the first contact by tick, sub-tick, volume).
    case touchedVolume(VolumeContact)
}

/// Why a level failed.
public enum ClockFailure: String, Sendable, Equatable, Codable {
    /// A commit did not solve and no move remained.
    case noMovesLeft
    /// The level carries an impossibility certificate; any commit fails.
    case impossible
}

/// The status of a play.
public enum ClockStatus: Sendable, Equatable {
    /// The player may act.
    case playing
    /// A commit solved the level; only undo, redo and restart remain.
    case solved
    /// A commit did not solve, with moves left; play continues.
    case blocked(ClockBlock)
    /// The level failed; only undo, redo and restart remain.
    case failed(ClockFailure)
}

/// A normalized player action; `tick` is the input tick it was made on (0 … Int.max).
public enum RippleClockworkAction: Sendable, Equatable, Codable {
    /// Turns dial `dial` by `by` steps (non-zero, |by| ≤ steps), wrapping modulo the dial's steps; costs 1 move.
    case turn(dial: Int, by: Int, tick: Int)
    /// Sets dial `dial` to `step` (0 … steps − 1); costs 1 move.
    case set(dial: Int, step: Int, tick: Int)
    /// Shifts ratio selector `selector` by `by` places (exactly ±1; no wrap past either end); costs 1 move.
    case shift(selector: Int, by: Int, tick: Int)
    /// Restores the snapshot before the last accepted turn, set, shift, restart, commit or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start settings with no move spent; free, undoable, clears redo.
    case restart(tick: Int)
    /// Judges the settings; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .turn(_, _, let tick), .set(_, _, let tick), .shift(_, _, let tick): tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }
}

/// Why an action was refused.
public enum RejectReason: String, Sendable, Codable {
    /// The dial or selector index is not one of the level's controls of that kind.
    case unknownControl
    /// A set names a step outside 0 … steps − 1.
    case stepOutOfRange
    /// A shift would move a ratio selector past its first or last allowed ratio (ratios do not wrap).
    case ratioOutOfRange
    /// A turn by 0 or by more than the dial's steps either way, or a shift by anything but ±1.
    case invalidAmount
    /// A turn, set or shift with every move of the budget spent.
    case budgetExhausted
    /// A turn, set, shift or commit after the level was solved or failed.
    case levelEnded
    /// The tick is below the tick of the last accepted action.
    case staleTick
    /// An undo with an empty undo stack.
    case nothingToUndo
    /// A redo with an empty redo stack.
    case nothingToRedo
}

/// The visual cue shown for a refused action.
public enum RejectCue: String, Sendable, Codable {
    /// The dial shakes (a dial problem: unknown dial, invalid turn amount, step out of range).
    case shakeDial
    /// The gear locks (a ratio problem: unknown selector, invalid shift amount, ratio out of range).
    case lockGear
    /// The move budget flashes (budget exhausted).
    case flashBudget
    /// No cue (level ended, stale tick, nothing to undo or redo).
    case none
}

/// A refused action: the reason and its cue. The play's state is unchanged.
public struct ActionRejected: Error, Sendable, Equatable {
    /// Why the action was refused.
    public let reason: RejectReason
    /// The cue for the reason.
    public let cue: RejectCue

    /// A refusal of the given reason and cue. Exact; cost O(1).
    public init(reason: RejectReason, cue: RejectCue) {
        self.reason = reason
        self.cue = cue
    }
}

/// The state of a play. The fingerprint covers the level, the settings, the moves spent and the status, not
/// `lastTick` (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct RippleClockworkState: Sendable, Equatable, Codable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// The dial steps in dial order and the ratio indices in selector order.
    public let settings: ClockSettings
    /// The moves spent, 0 … the level's budget.
    public let movesSpent: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The status.
    public let status: ClockStatus

    /// A state of the given values (unchecked; ``RippleClockworkPlay`` makes only valid ones). Exact; cost O(1).
    public init(levelFingerprint: String, settings: ClockSettings, movesSpent: Int, lastTick: Int,
                status: ClockStatus) {
        self.levelFingerprint = levelFingerprint
        self.settings = settings
        self.movesSpent = movesSpent
        self.lastTick = lastTick
        self.status = status
    }

    /// The SHA-256 hex (``StableHash``) of the canonical JSON (sorted keys, no whitespace) of the level fingerprint,
    /// the settings, the moves spent and the status; `lastTick` is excluded. Deterministic; cost O(controls).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let settings: ClockSettings
            let movesSpent: Int
            let status: ClockStatus
        }
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, settings: settings, movesSpent: movesSpent,
                                       status: status)
        let data: Data = (try? encoder.encode(covered)) ?? Data()
        return StableHash.sha256Hex(Array(data))
    }
}

/// One play of a Ripple Clockwork level. Deterministic; every action costs O(controls) plus a commit's judgement.
public struct RippleClockworkPlay: Sendable {
    /// What undo and redo restore.
    private struct Snapshot: Sendable, Equatable {
        let settings: ClockSettings
        let movesSpent: Int
        let status: ClockStatus
    }

    /// The level being played; never changed by the play.
    public let level: RippleClockworkLevel
    /// The current state.
    public private(set) var state: RippleClockworkState
    /// Snapshots before the accepted turns, sets, shifts, restarts, commits and redos, most recent last.
    private var undoStack: [Snapshot] = []
    /// Snapshots the undos left, most recent last.
    private var redoStack: [Snapshot] = []

    /// A play at the level's start: its start settings, no move spent, tick 0, `playing`. Cost O(controls) plus the
    /// level fingerprint.
    public init(level: RippleClockworkLevel) {
        self.level = level
        self.state = RippleClockworkState(levelFingerprint: level.fingerprint, settings: level.startSettings,
                                          movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// Applies `action` and returns the new state, or refuses it without any change (see the file header for the
    /// validation order and the rules). Deterministic; cost O(controls), plus one judgement for a commit.
    public mutating func apply(_ action: RippleClockworkAction) -> Result<RippleClockworkState, ActionRejected> {
        if let rejection = validate(action) { return .failure(rejection) }
        let tick: Int = action.tick
        switch action {
        case .turn(let dial, let by, _):
            let steps: Int = level.dials[dial].steps
            var next: ClockSettings = state.settings
            let raw: Int = (next.dialSteps[dial] + by) % steps
            next.dialSteps[dial] = raw < 0 ? raw + steps : raw
            record(Snapshot(settings: next, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
        case .set(let dial, let step, _):
            var next: ClockSettings = state.settings
            next.dialSteps[dial] = step
            record(Snapshot(settings: next, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
        case .shift(let selector, let by, _):
            var next: ClockSettings = state.settings
            next.ratioIndices[selector] += by
            record(Snapshot(settings: next, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
        case .undo:
            let previous: Snapshot = undoStack.removeLast()
            redoStack.append(current)
            restore(previous, tick: tick)
        case .redo:
            let next: Snapshot = redoStack.removeLast()
            undoStack.append(current)
            restore(next, tick: tick)
        case .restart:
            record(Snapshot(settings: level.startSettings, movesSpent: 0, status: .playing), tick: tick)
        case .commit:
            record(Snapshot(settings: state.settings, movesSpent: state.movesSpent, status: committedStatus()),
                   tick: tick)
        }
        return .success(state)
    }

    /// The first rule `action` breaks, or nil when it is accepted.
    private func validate(_ action: RippleClockworkAction) -> ActionRejected? {
        switch action {
        case .turn, .set, .shift, .commit:
            if hasEnded { return ActionRejected(reason: .levelEnded, cue: .none) }
        case .undo, .redo, .restart:
            break
        }
        if action.tick < state.lastTick { return ActionRejected(reason: .staleTick, cue: .none) }
        switch action {
        case .turn(let dial, let by, _):
            guard dial >= 0 && dial < level.dials.count else {
                return ActionRejected(reason: .unknownControl, cue: .shakeDial)
            }
            let steps: Int = level.dials[dial].steps
            if by == 0 || by > steps || by < -steps { return ActionRejected(reason: .invalidAmount, cue: .shakeDial) }
            return budgetCheck()
        case .set(let dial, let step, _):
            guard dial >= 0 && dial < level.dials.count else {
                return ActionRejected(reason: .unknownControl, cue: .shakeDial)
            }
            if step < 0 || step >= level.dials[dial].steps {
                return ActionRejected(reason: .stepOutOfRange, cue: .shakeDial)
            }
            return budgetCheck()
        case .shift(let selector, let by, _):
            guard selector >= 0 && selector < level.ratios.count else {
                return ActionRejected(reason: .unknownControl, cue: .lockGear)
            }
            if by != 1 && by != -1 { return ActionRejected(reason: .invalidAmount, cue: .lockGear) }
            let index: Int = state.settings.ratioIndices[selector] + by
            if index < 0 || index >= level.ratios[selector].allowed.count {
                return ActionRejected(reason: .ratioOutOfRange, cue: .lockGear)
            }
            return budgetCheck()
        case .undo:
            if undoStack.isEmpty { return ActionRejected(reason: .nothingToUndo, cue: .none) }
        case .redo:
            if redoStack.isEmpty { return ActionRejected(reason: .nothingToRedo, cue: .none) }
        case .restart, .commit:
            break
        }
        return nil
    }

    /// The budget refusal of a move, or nil while a move remains.
    private func budgetCheck() -> ActionRejected? {
        state.movesSpent >= level.budget ? ActionRejected(reason: .budgetExhausted, cue: .flashBudget) : nil
    }

    /// Whether the status is solved or failed.
    private var hasEnded: Bool {
        switch state.status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(settings: state.settings, movesSpent: state.movesSpent, status: state.status)
    }

    /// Pushes the current snapshot to undo, clears redo and moves to `next`.
    private mutating func record(_ next: Snapshot, tick: Int) {
        undoStack.append(current)
        redoStack.removeAll()
        restore(next, tick: tick)
    }

    /// Moves to `snapshot` with `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, tick: Int) {
        state = RippleClockworkState(levelFingerprint: state.levelFingerprint, settings: snapshot.settings,
                                     movesSpent: snapshot.movesSpent, lastTick: tick, status: snapshot.status)
    }

    /// The status a commit of the current settings gives.
    private func committedStatus() -> ClockStatus {
        if level.certifiedImpossible { return .failed(.impossible) }
        let judgement: ClockJudgement = RippleClockworkField.judge(level, state.settings)
        if judgement.isSolved { return .solved }
        if state.movesSpent >= level.budget { return .failed(.noMovesLeft) }
        return .blocked(Self.block(of: judgement, in: level))
    }

    /// The one reason of a judgement that does not solve (research D8): the first missed node in order with its first
    /// failing hold tick, else the first volume contact. A judgement with neither (it solves, so a commit never asks)
    /// gives the first node at its scheduled tick, so the answer is always a block. Exact; cost O(1).
    static func block(of judgement: ClockJudgement, in level: RippleClockworkLevel) -> ClockBlock {
        if let miss = judgement.firstMiss { return .missedNode(order: miss.order, tick: miss.tick) }
        if let contact = judgement.contact { return .touchedVolume(contact) }
        return .missedNode(order: 0, tick: level.nodes.first?.tick ?? 0)
    }
}

// MARK: - Restore (R03-G02-08)

extension RippleClockworkPlay {
    /// The verdict of ``restoreCheck(level:state:)`` on a stored state (R03-G02-08 research D4, clarification 6): the
    /// shared `PlayRestoreCheck` of VisualCoreSimulation (R03-G05-08 research D1 L3). `valid`: the state is a valid
    /// play of the level, ``init(level:restoring:)`` accepts it. `invalidPlay`: a value is out of range (the level
    /// fingerprint differs, a dial step or ratio index count or value is outside the level's controls, ratio indices
    /// not wrapping, the moves spent are outside 0 … budget, or the last tick is negative). `statusMismatch`: the
    /// values are in range but the status is neither `playing` nor exactly what a commit at those settings and moves
    /// spent gives.
    public typealias RestoreCheck = PlayRestoreCheck

    /// Checks whether `state` can be restored as a play of `level`. Range checks first (``RestoreCheck/invalidPlay``):
    /// the level fingerprint equals `level.fingerprint`; one dial step per dial, each in 0 … steps − 1; one ratio index
    /// per selector, each in 0 … allowed count − 1; 0 ≤ moves spent ≤ budget; last tick ≥ 0. Then the status
    /// (``RestoreCheck/statusMismatch`` otherwise): `playing` is always valid; any other status must equal the status
    /// the play's own commit rule gives at those settings and moves spent — `failed impossible` on a
    /// certified-impossible level, else `solved` when the judge solves, else `failed noMovesLeft` with every move
    /// spent, else `blocked` with exactly the judge's first reason. Deterministic; cost O(controls) plus the level
    /// fingerprint, plus one judgement for a status other than `playing`.
    public static func restoreCheck(level: RippleClockworkLevel, state: RippleClockworkState) -> RestoreCheck {
        guard state.levelFingerprint == level.fingerprint,
              state.settings.dialSteps.count == level.dials.count,
              state.settings.ratioIndices.count == level.ratios.count,
              PlayRestoreCheck.countersInRange(movesSpent: state.movesSpent, budget: level.budget,
                                               lastTick: state.lastTick) else { return .invalidPlay }
        for (index, dial) in level.dials.enumerated() {
            let step: Int = state.settings.dialSteps[index]
            if step < 0 || step >= dial.steps { return .invalidPlay }
        }
        for (index, selector) in level.ratios.enumerated() {
            let ratio: Int = state.settings.ratioIndices[index]
            if ratio < 0 || ratio >= selector.allowed.count { return .invalidPlay }
        }
        return PlayRestoreCheck.status(state.status, playing: .playing) {
            var probe: RippleClockworkPlay = RippleClockworkPlay(level: level)
            probe.state = state
            return probe.committedStatus()
        }
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``RestoreCheck/valid``. The undo and redo stacks start empty (the history before the save is not kept), and an
    /// action with a tick below `state.lastTick` is refused as a stale tick, as in any play. Deterministic; cost as
    /// ``restoreCheck(level:state:)``.
    public init?(level: RippleClockworkLevel, restoring state: RippleClockworkState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.state = state
    }
}

// MARK: - Coding

/// The status and the block are coded as one canonical text each, so the state's JSON stays flat and deterministic:
/// `playing`, `solved`, `blocked node <order> <tick>`, `blocked volume <tick> <subTick> <volume>`,
/// `failed noMovesLeft`, `failed impossible`.
extension ClockBlock: Codable {
    /// The block's canonical text: `node <order> <tick>` or `volume <tick> <subTick> <volume>`.
    var text: String {
        switch self {
        case .missedNode(let order, let tick): "node \(order) \(tick)"
        case .touchedVolume(let contact): "volume \(contact.tick) \(contact.subTick) \(contact.volume)"
        }
    }

    /// The block of a canonical text, or nil when the text is not one.
    init?(text: String) {
        let parts: [Substring] = text.split(separator: " ", omittingEmptySubsequences: false)
        guard let kind = parts.first else { return nil }
        var numbers: [Int] = []
        for part in parts.dropFirst() {
            guard let number = Int(part) else { return nil }
            numbers.append(number)
        }
        switch (kind, numbers.count) {
        case ("node", 2): self = .missedNode(order: numbers[0], tick: numbers[1])
        case ("volume", 3):
            self = .touchedVolume(VolumeContact(tick: numbers[0], subTick: numbers[1], volume: numbers[2]))
        default: return nil
        }
    }

    /// Encodes the canonical text. Deterministic; cost O(1).
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }

    /// Decodes a canonical text; refuses any other with a `DecodingError` described `r3-g02.encoding`.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text: String = try container.decode(String.self)
        guard let block = ClockBlock(text: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "r3-g02.encoding")
        }
        self = block
    }
}

extension ClockStatus: Codable {
    /// The status's canonical text: `playing`, `solved`, `blocked <block text>` or `failed <failure>`.
    var text: String {
        switch self {
        case .playing: "playing"
        case .solved: "solved"
        case .blocked(let block): "blocked " + block.text
        case .failed(let failure): "failed " + failure.rawValue
        }
    }

    /// The status of a canonical text, or nil when the text is not one.
    init?(text: String) {
        if text == "playing" { self = .playing; return }
        if text == "solved" { self = .solved; return }
        if text.hasPrefix("blocked "), let block = ClockBlock(text: String(text.dropFirst(8))) {
            self = .blocked(block)
            return
        }
        if text.hasPrefix("failed "), let failure = ClockFailure(rawValue: String(text.dropFirst(7))) {
            self = .failed(failure)
            return
        }
        return nil
    }

    /// Encodes the canonical text. Deterministic; cost O(1).
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }

    /// Decodes a canonical text; refuses any other with a `DecodingError` described `r3-g02.encoding`.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text: String = try container.decode(String.self)
        guard let status = ClockStatus(text: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "r3-g02.encoding")
        }
        self = status
    }
}
