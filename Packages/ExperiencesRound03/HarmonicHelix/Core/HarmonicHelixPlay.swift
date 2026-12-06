// HarmonicHelixPlay — feature R03-G01-01 T-R03G0101-008 (agent B) (FR-R03G0101-008, 009, 011; SC-R03G0101-003, 005;
// clarification Q5; research D5; contracts/harmonic-helix-core.md). One play of a Harmonic Helix level: the dial steps
// (the level's starts at first), the moves spent, the tick of the last accepted action, the status and the undo and
// redo stacks of snapshots (steps, moves spent, status). An action — `turn`, `set`, `undo`, `redo`, `restart`,
// `commit` — is validated in this order: level ended (status solved or failed; undo, redo and restart remain
// allowed), stale tick (tick below the last accepted tick), unknown dial, invalid amount (turn by 0 or by more than the
// dial's steps either way), step out of range (set), budget exhausted (turn or set with every move spent); undo and
// redo with an empty stack are refused as nothing to undo or redo. A refused action changes nothing. A turn wraps
// modulo the dial's steps; a turn and a set cost 1 move each; undo, redo, restart and commit are free. Every accepted
// action sets the last tick to its own tick. Turn, set, restart and commit push the previous snapshot to the undo
// stack and clear the redo stack; undo and redo exchange snapshots between the stacks. A commit judges the dials with
// `HarmonicHelixField.judge`: a level marked `certifiedImpossible` fails with `.impossible`; else a solving setting is
// `solved`; else with no move left the level fails with `.noMovesLeft`; else it is `blocked` with the judgement's first
// reason (ring missed, out of order, volume contact, held only). The state is fingerprinted as the SHA-256 of its
// canonical JSON (sorted keys). Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a commit did not solve while moves remain.
public enum HelixBlock: Sendable, Equatable {
    /// The spiral misses the ring of this order (the first missed ring of the first spiral that misses one).
    case ringMissed(spiral: Int, order: Int)
    /// The spiral passes every ring, but not in ascending order up the axis.
    case outOfOrder(spiral: Int)
    /// A spiral touches a forbidden volume (the first contact in the order spiral, segment, volume).
    case volume(HelixContact)
    /// Everything holds for only this many consecutive spin ticks from 0 (0 … hold − 1).
    case heldOnly(Int)
}

/// Why a level failed.
public enum HelixFailure: String, Sendable, Equatable, Codable {
    /// A commit did not solve and no move remained.
    case noMovesLeft
    /// The level carries an impossibility certificate; any commit fails.
    case impossible
}

/// The status of a play.
public enum HelixStatus: Sendable, Equatable {
    /// The player may act.
    case playing
    /// A commit solved the level; only undo, redo and restart remain.
    case solved
    /// A commit did not solve, with moves left; play continues.
    case blocked(HelixBlock)
    /// The level failed; only undo, redo and restart remain.
    case failed(HelixFailure)
}

/// A normalized player action; `tick` is the input tick it was made on.
public enum HarmonicHelixAction: Sendable, Equatable, Codable {
    /// Turns dial `dial` by `by` steps (non-zero, |by| ≤ steps), wrapping modulo the dial's steps; costs 1 move.
    case turn(dial: Int, by: Int, tick: Int)
    /// Sets dial `dial` to `step` (0 … steps − 1); costs 1 move.
    case set(dial: Int, step: Int, tick: Int)
    /// Restores the snapshot before the last accepted turn, set, restart, commit or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start dials with no move spent; free and undoable.
    case restart(tick: Int)
    /// Judges the dials; free.
    case commit(tick: Int)

    /// The tick the action was made on.
    public var tick: Int {
        switch self {
        case .turn(_, _, let tick), .set(_, _, let tick): tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }
}

/// Why an action was refused.
public enum RejectReason: String, Sendable, Codable {
    /// The dial index is not one of the level's dials.
    case unknownDial
    /// A set names a step outside 0 … steps − 1.
    case stepOutOfRange
    /// A turn or set with every move of the budget spent.
    case budgetExhausted
    /// A turn, set or commit after the level was solved or failed.
    case levelEnded
    /// The tick is below the tick of the last accepted action.
    case staleTick
    /// An undo with an empty undo stack.
    case nothingToUndo
    /// A redo with an empty redo stack.
    case nothingToRedo
    /// A turn by 0 or by more than the dial's steps either way.
    case invalidAmount
}

/// The visual cue shown for a refused action.
public enum RejectCue: String, Sendable, Codable {
    /// The dial shakes (unknown dial, step out of range, invalid amount).
    case shakeDial
    /// The move budget flashes (budget exhausted).
    case flashBudget
    /// No cue.
    case none
}

/// A refused action: the reason and its cue. The play's state is unchanged.
public struct ActionRejected: Error, Sendable, Equatable {
    /// Why the action was refused.
    public let reason: RejectReason
    /// The cue for the reason.
    public let cue: RejectCue
}

/// The state of a play. The fingerprint covers the level, the dial steps, the moves spent and the status, not
/// `lastTick` (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct HarmonicHelixState: Sendable, Equatable, Codable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// The dial steps in dial order, each 0 … steps − 1.
    public let steps: [Int]
    /// The moves spent, 0 … the level's budget.
    public let movesSpent: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The status.
    public let status: HelixStatus

    /// The SHA-256 hex (``StableHash``) of the canonical JSON (sorted keys, no whitespace) of the level fingerprint,
    /// the steps, the moves spent and the status; `lastTick` is excluded. Deterministic; cost O(dials).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let steps: [Int]
            let movesSpent: Int
            let status: HelixStatus
        }
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, steps: steps, movesSpent: movesSpent,
                                       status: status)
        let data: Data = (try? encoder.encode(covered)) ?? Data()
        return StableHash.sha256Hex(Array(data))
    }
}

/// One play of a Harmonic Helix level. Deterministic; every action costs O(dials) plus a commit's judgement.
public struct HarmonicHelixPlay: Sendable {
    /// What undo and redo restore.
    private struct Snapshot: Sendable, Equatable {
        let steps: [Int]
        let movesSpent: Int
        let status: HelixStatus
    }

    /// The level being played; never changed by the play.
    public let level: HarmonicHelixLevel
    /// The current state.
    public private(set) var state: HarmonicHelixState
    /// Snapshots before the accepted turns, sets, restarts, commits and redos, most recent last.
    private var undoStack: [Snapshot] = []
    /// Snapshots the undos left, most recent last.
    private var redoStack: [Snapshot] = []

    /// A play at the level's start: the dials' start steps, no move spent, tick 0, `playing`.
    public init(level: HarmonicHelixLevel) {
        self.level = level
        var steps: [Int] = []
        for dial in level.dials { steps.append(dial.start) }
        self.state = HarmonicHelixState(levelFingerprint: level.fingerprint, steps: steps, movesSpent: 0, lastTick: 0,
                                        status: .playing)
    }

    /// R03-G01-08 (research D2): a play at a stored `state` after re-checking it against `level`, or nil when the
    /// state could not come from the rules: the level fingerprint differs; the steps count is not the dial count or a
    /// step is outside 0 … steps − 1; the moves spent are outside 0 … budget; the last tick is negative; or the status
    /// is neither `playing` nor exactly the status a commit of those steps and moves gives. The undo and redo stacks
    /// start empty (the save keeps the state only), so the first undo is refused as nothing to undo, and an action
    /// with a tick below the stored last tick is refused as stale. Deterministic; cost O(dials) plus one judgement.
    public init?(level: HarmonicHelixLevel, restoring state: HarmonicHelixState) {
        guard state.levelFingerprint == level.fingerprint, state.steps.count == level.dials.count,
              PlayRestoreCheck.countersInRange(movesSpent: state.movesSpent, budget: level.budget,
                                               lastTick: state.lastTick) else { return nil }
        for (index, dial) in level.dials.enumerated() {
            if state.steps[index] < 0 || state.steps[index] >= dial.steps { return nil }
        }
        self.level = level
        self.state = state
        if state.status != .playing && state.status != committedStatus() { return nil }
    }

    /// Applies `action` and returns the new state, or refuses it without any change (see the file header for the
    /// validation order and the rules).
    public mutating func apply(_ action: HarmonicHelixAction) -> Result<HarmonicHelixState, ActionRejected> {
        if let rejection = validate(action) { return .failure(rejection) }
        let tick: Int = action.tick
        switch action {
        case .turn(let dial, let by, _):
            let steps: Int = level.dials[dial].steps
            var next: [Int] = state.steps
            let raw: Int = (next[dial] + by) % steps
            next[dial] = raw < 0 ? raw + steps : raw
            record(Snapshot(steps: next, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
        case .set(let dial, let step, _):
            var next: [Int] = state.steps
            next[dial] = step
            record(Snapshot(steps: next, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
        case .undo:
            let previous: Snapshot = undoStack.removeLast()
            redoStack.append(current)
            restore(previous, tick: tick)
        case .redo:
            let next: Snapshot = redoStack.removeLast()
            undoStack.append(current)
            restore(next, tick: tick)
        case .restart:
            var steps: [Int] = []
            for dial in level.dials { steps.append(dial.start) }
            record(Snapshot(steps: steps, movesSpent: 0, status: .playing), tick: tick)
        case .commit:
            record(Snapshot(steps: state.steps, movesSpent: state.movesSpent, status: committedStatus()), tick: tick)
        }
        return .success(state)
    }

    /// The first rule `action` breaks, or nil when it is accepted.
    private func validate(_ action: HarmonicHelixAction) -> ActionRejected? {
        switch action {
        case .turn, .set, .commit:
            if hasEnded { return ActionRejected(reason: .levelEnded, cue: .none) }
        case .undo, .redo, .restart:
            break
        }
        if action.tick < state.lastTick { return ActionRejected(reason: .staleTick, cue: .none) }
        switch action {
        case .turn(let dial, let by, _):
            guard dial >= 0 && dial < level.dials.count else {
                return ActionRejected(reason: .unknownDial, cue: .shakeDial)
            }
            let steps: Int = level.dials[dial].steps
            if by == 0 || by > steps || by < -steps { return ActionRejected(reason: .invalidAmount, cue: .shakeDial) }
            if state.movesSpent >= level.budget { return ActionRejected(reason: .budgetExhausted, cue: .flashBudget) }
        case .set(let dial, let step, _):
            guard dial >= 0 && dial < level.dials.count else {
                return ActionRejected(reason: .unknownDial, cue: .shakeDial)
            }
            if step < 0 || step >= level.dials[dial].steps {
                return ActionRejected(reason: .stepOutOfRange, cue: .shakeDial)
            }
            if state.movesSpent >= level.budget { return ActionRejected(reason: .budgetExhausted, cue: .flashBudget) }
        case .undo:
            if undoStack.isEmpty { return ActionRejected(reason: .nothingToUndo, cue: .none) }
        case .redo:
            if redoStack.isEmpty { return ActionRejected(reason: .nothingToRedo, cue: .none) }
        case .restart, .commit:
            break
        }
        return nil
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
        Snapshot(steps: state.steps, movesSpent: state.movesSpent, status: state.status)
    }

    /// Pushes the current snapshot to undo, clears redo and moves to `next`.
    private mutating func record(_ next: Snapshot, tick: Int) {
        undoStack.append(current)
        redoStack.removeAll()
        restore(next, tick: tick)
    }

    /// Moves to `snapshot` with `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, tick: Int) {
        state = HarmonicHelixState(levelFingerprint: state.levelFingerprint, steps: snapshot.steps,
                                   movesSpent: snapshot.movesSpent, lastTick: tick, status: snapshot.status)
    }

    /// The status a commit of the current dials gives.
    private func committedStatus() -> HelixStatus {
        if level.certifiedImpossible { return .failed(.impossible) }
        let judgement: HelixJudgement = HarmonicHelixField.judge(level, steps: state.steps)
        if judgement.isSolved { return .solved }
        if state.movesSpent >= level.budget { return .failed(.noMovesLeft) }
        return .blocked(Self.block(of: judgement))
    }

    /// The first reason of a judgement that does not solve: the first missed ring of the first spiral that misses
    /// one, else the first spiral out of order, else the volume contact, else the hold ticks.
    static func block(of judgement: HelixJudgement) -> HelixBlock {
        for spiral in 0..<judgement.ringPasses.count {
            let passes: [Bool] = judgement.ringPasses[spiral]
            for order in 0..<passes.count where !passes[order] {
                return .ringMissed(spiral: spiral, order: order)
            }
        }
        for spiral in 0..<judgement.inOrder.count where !judgement.inOrder[spiral] {
            return .outOfOrder(spiral: spiral)
        }
        if let contact = judgement.volumeContact { return .volume(contact) }
        return .heldOnly(judgement.holdTicks)
    }
}

// MARK: - Coding

/// The status and the block are coded as one canonical text each, so the state's JSON stays flat and deterministic:
/// `playing`, `solved`, `blocked ring <spiral> <order>`, `blocked order <spiral>`,
/// `blocked volume <spiral> <segment> <volume>`, `blocked held <ticks>`, `failed noMovesLeft`, `failed impossible`.
extension HelixBlock: Codable {
    /// The block's canonical text: `ring <s> <o>`, `order <s>`, `volume <s> <segment> <v>` or `held <ticks>`.
    var text: String {
        switch self {
        case .ringMissed(let spiral, let order): "ring \(spiral) \(order)"
        case .outOfOrder(let spiral): "order \(spiral)"
        case .volume(let contact): "volume \(contact.spiral) \(contact.segment) \(contact.volume)"
        case .heldOnly(let ticks): "held \(ticks)"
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
        case ("ring", 2): self = .ringMissed(spiral: numbers[0], order: numbers[1])
        case ("order", 1): self = .outOfOrder(spiral: numbers[0])
        case ("volume", 3):
            self = .volume(HelixContact(spiral: numbers[0], segment: numbers[1], volume: numbers[2]))
        case ("held", 1): self = .heldOnly(numbers[0])
        default: return nil
        }
    }

    /// Encodes the canonical text.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }

    /// Decodes a canonical text; refuses any other.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text: String = try container.decode(String.self)
        guard let block = HelixBlock(text: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "r3-g01.encoding")
        }
        self = block
    }
}

extension HelixStatus: Codable {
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
        if text.hasPrefix("blocked "), let block = HelixBlock(text: String(text.dropFirst(8))) {
            self = .blocked(block)
            return
        }
        if text.hasPrefix("failed "), let failure = HelixFailure(rawValue: String(text.dropFirst(7))) {
            self = .failed(failure)
            return
        }
        return nil
    }

    /// Encodes the canonical text.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }

    /// Decodes a canonical text; refuses any other.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text: String = try container.decode(String.self)
        guard let status = HelixStatus(text: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "r3-g01.encoding")
        }
        self = status
    }
}
