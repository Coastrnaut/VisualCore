// PrismSymphonyPlay — feature R03-G03-01 T-R03G0301-011 (agent C) (FR-R03G0301-008, 009, 011; clarification 4, the
// second pass and its clarifications 4 and 5; research D7, D9; contracts/prism-symphony-core.md "Action rules"). One
// play of a Prism Symphony level: the prism settings (the level's start settings at first), the moves spent, the tick
// of the last accepted action, the status and the undo and redo stacks of snapshots (settings, moves spent, status).
// An action — `turn`, `set`, `undo`, `redo`, `restart`, `commit` — is validated in this order: level ended (status
// solved or failed; undo, redo and restart remain allowed), stale tick (tick below the last accepted tick; an equal
// tick is allowed), unknown control (prism index outside the level), fixed prism (a prism with one transfer), invalid
// amount (turn by anything but ±1), index out of range (set outside the allowed list), budget exhausted (turn or set
// with every move spent); undo and redo with an empty stack are refused as nothing to undo or redo. A refused action
// changes nothing. A turn wraps round the allowed list (a prism rotates); a turn and a set cost 1 move each (a set to
// the current index too); undo, redo, restart and commit are free. Every accepted action sets the last tick to its own
// tick. Turn, set, restart and commit push the previous snapshot to the undo stack and clear the redo stack; undo and
// redo exchange snapshots between the stacks. A commit judges the settings with `PrismSymphonyField.judge`, with this
// precedence: a level marked `certifiedImpossible` fails with `.impossible` (its certificate says no setting solves);
// else a solving setting is `solved`; else with no move left the level fails with `.noMovesLeft`; else it is `blocked`
// with one reason: the first unsounded junction in junction order, otherwise the first equal-hue neighbour pair in the
// judgement's order (listed pairs, then implied pairs). A blocked play goes on: turns, sets and commits stay allowed.
// The state is fingerprinted as the SHA-256 of its canonical JSON (sorted keys) without the last tick. Integers only;
// no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a commit did not solve while moves remain: exactly one reason, chosen deterministically.
public enum PrismBlock: Sendable, Equatable {
    /// The first junction (0 … junctions − 1, in junction order) whose three hues do not sound its target chord.
    case unsoundedChord(junction: Int)
    /// Every junction sounds, but this neighbour pair (the first in listed-then-implied order) carries one hue twice.
    case conflict(NeighbourPair)
}

/// Why a level failed.
public enum PrismFailure: String, Sendable, Equatable {
    /// A commit did not solve and no move remained.
    case noMovesLeft
    /// The level carries an impossibility certificate; any commit fails.
    case impossible
}

/// The status of a play.
public enum PrismStatus: Sendable, Equatable {
    /// The player may act.
    case playing
    /// A commit solved the level; only undo, redo and restart remain.
    case solved
    /// A commit did not solve, with moves left; play continues.
    case blocked(PrismBlock)
    /// The level failed; only undo, redo and restart remain.
    case failed(PrismFailure)
}

/// A normalized player action; `tick` is the input tick it was made on (0 … Int.max), checked only for monotonicity.
public enum PrismSymphonyAction: Sendable, Equatable, Codable {
    /// Turns prism `prism` by `by` places round its allowed list (exactly ±1; wraps); costs 1 move.
    case turn(prism: Int, by: Int, tick: Int)
    /// Sets prism `prism` to `index` (0 … allowed count − 1; the current index too); costs 1 move.
    case set(prism: Int, index: Int, tick: Int)
    /// Restores the snapshot before the last accepted turn, set, restart, commit or redo; free.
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
        case .turn(_, _, let tick), .set(_, _, let tick): tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }
}

/// Why an action was refused.
public enum RejectReason: String, Sendable, Codable {
    /// The prism index is not one of the level's prisms.
    case unknownControl
    /// A turn or set names a fixed prism (one transfer, no control).
    case fixedPrism
    /// A set names an index outside 0 … allowed count − 1.
    case indexOutOfRange
    /// A turn by anything but ±1.
    case invalidAmount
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
}

/// The visual cue shown for a refused action.
public enum RejectCue: String, Sendable, Codable {
    /// The prism shakes (unknown prism, invalid turn amount, index out of range).
    case shakePrism
    /// The prism shows its lock (a fixed prism).
    case lockPrism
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
public struct PrismSymphonyState: Sendable, Equatable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// One allowed-list index per prism, in prism order (fixed prisms stay 0).
    public let settings: PrismSettings
    /// The moves spent, 0 … the level's budget.
    public let movesSpent: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The status.
    public let status: PrismStatus

    /// A state of the given values (unchecked; ``PrismSymphonyPlay`` makes only valid ones). Exact; cost O(1).
    public init(levelFingerprint: String, settings: PrismSettings, movesSpent: Int, lastTick: Int,
                status: PrismStatus) {
        self.levelFingerprint = levelFingerprint
        self.settings = settings
        self.movesSpent = movesSpent
        self.lastTick = lastTick
        self.status = status
    }

    /// The SHA-256 hex (``StableHash``, 64 lower-case digits) of the canonical JSON (sorted keys, no whitespace) of the
    /// level fingerprint, the prism indices, the moves spent and the status text; `lastTick` is excluded.
    /// Deterministic on every platform; cost O(prisms).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let indices: [Int]
            let movesSpent: Int
            let status: String
        }
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, indices: settings.indices,
                                       movesSpent: movesSpent, status: status.text)
        let data: Data = (try? encoder.encode(covered)) ?? Data()
        return StableHash.sha256Hex(Array(data))
    }
}

/// One play of a Prism Symphony level. Deterministic; every action costs O(prisms) plus a commit's judgement.
public struct PrismSymphonyPlay: Sendable {
    /// What undo and redo restore.
    private struct Snapshot: Sendable, Equatable {
        let settings: PrismSettings
        let movesSpent: Int
        let status: PrismStatus
    }

    /// The level being played; never changed by the play.
    public let level: PrismSymphonyLevel
    /// The current state.
    public private(set) var state: PrismSymphonyState
    /// Snapshots before the accepted turns, sets, restarts, commits and redos, most recent last.
    private var undoStack: [Snapshot] = []
    /// Snapshots the undos left, most recent last.
    private var redoStack: [Snapshot] = []

    /// A play at the level's start: its start settings, no move spent, tick 0, `playing`. Cost O(prisms) plus the
    /// level fingerprint.
    public init(level: PrismSymphonyLevel) {
        self.level = level
        self.state = PrismSymphonyState(levelFingerprint: level.fingerprint, settings: level.startSettings,
                                        movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// Applies `action` and returns the new state, or refuses it without any change (see the file header for the
    /// validation order and the rules). Deterministic; cost O(prisms), plus one judgement for a commit.
    public mutating func apply(_ action: PrismSymphonyAction) -> Result<PrismSymphonyState, ActionRejected> {
        if let rejection = validate(action) { return .failure(rejection) }
        let tick: Int = action.tick
        switch action {
        case .turn(let prism, let by, _):
            let count: Int = level.prisms[prism].allowed.count
            var next: PrismSettings = state.settings
            let raw: Int = (next.indices[prism] + by) % count
            next.indices[prism] = raw < 0 ? raw + count : raw
            record(Snapshot(settings: next, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
        case .set(let prism, let index, _):
            var next: PrismSettings = state.settings
            next.indices[prism] = index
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
    private func validate(_ action: PrismSymphonyAction) -> ActionRejected? {
        switch action {
        case .turn, .set, .commit:
            if hasEnded { return ActionRejected(reason: .levelEnded, cue: .none) }
        case .undo, .redo, .restart:
            break
        }
        if action.tick < state.lastTick { return ActionRejected(reason: .staleTick, cue: .none) }
        switch action {
        case .turn(let prism, let by, _):
            if let refusal = controlCheck(prism) { return refusal }
            if by != 1 && by != -1 { return ActionRejected(reason: .invalidAmount, cue: .shakePrism) }
            return budgetCheck()
        case .set(let prism, let index, _):
            if let refusal = controlCheck(prism) { return refusal }
            if index < 0 || index >= level.prisms[prism].allowed.count {
                return ActionRejected(reason: .indexOutOfRange, cue: .shakePrism)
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

    /// The control refusal of a prism index (unknown, then fixed), or nil for an adjustable prism.
    private func controlCheck(_ prism: Int) -> ActionRejected? {
        guard prism >= 0 && prism < level.prisms.count else {
            return ActionRejected(reason: .unknownControl, cue: .shakePrism)
        }
        if !level.prisms[prism].isAdjustable { return ActionRejected(reason: .fixedPrism, cue: .lockPrism) }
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
        state = PrismSymphonyState(levelFingerprint: state.levelFingerprint, settings: snapshot.settings,
                                   movesSpent: snapshot.movesSpent, lastTick: tick, status: snapshot.status)
    }

    /// The status a commit of the current settings gives (precedence in the file header).
    private func committedStatus() -> PrismStatus {
        if level.certifiedImpossible { return .failed(.impossible) }
        let judgement: PrismJudgement = PrismSymphonyField.judge(level, state.settings)
        if judgement.isSolved { return .solved }
        if state.movesSpent >= level.budget { return .failed(.noMovesLeft) }
        return .blocked(Self.block(of: judgement))
    }

    /// The one reason of a judgement that does not solve (research D9): the first unsounded junction, else the first
    /// conflicting neighbour pair. A judgement with neither (it solves, so a commit never asks) gives junction 0, so
    /// the answer is always a block. Exact; cost O(1).
    static func block(of judgement: PrismJudgement) -> PrismBlock {
        if let junction = judgement.firstUnsounded { return .unsoundedChord(junction: junction) }
        if let pair = judgement.conflicts.first { return .conflict(pair) }
        return .unsoundedChord(junction: 0)
    }
}

// MARK: - Canonical text

extension PrismBlock {
    /// The block's canonical text: `chord <junction>` or `conflict <voice> <k> <voice> <k>`.
    var text: String {
        switch self {
        case .unsoundedChord(let junction): "chord \(junction)"
        case .conflict(let pair): "conflict \(pair.a.voice) \(pair.a.k) \(pair.b.voice) \(pair.b.k)"
        }
    }
}

extension PrismStatus {
    /// The status's canonical text, used by the state fingerprint: `playing`, `solved`, `blocked <block text>` or
    /// `failed <failure>`.
    var text: String {
        switch self {
        case .playing: "playing"
        case .solved: "solved"
        case .blocked(let block): "blocked " + block.text
        case .failed(let failure): "failed " + failure.rawValue
        }
    }
}

// MARK: - Canonical text, public (R03-G03-08)

// Feature R03-G03-08 T-R03G0308-012 (agent F) (research D3, D4; contracts/persistence.md). The save form stores the
// status as its canonical text, so the text is public and has an exact inverse: `PrismStatus(canonicalText:)` gives
// the status whose `canonicalText` is exactly the given string and nil for any other string (an unknown word, a
// missing or extra field, a sign, a leading zero, a non-decimal digit, an integer beyond `Int`).

extension PrismBlock {
    /// The block of a canonical text (`chord <junction>` or `conflict <voice> <k> <voice> <k>`), or nil unless
    /// `text` is exactly the text of a block. Integers are decimal with no sign and no leading zero. Exact; cost
    /// O(text length).
    init?(text: String) {
        let parts: [Substring] = text.split(separator: " ", omittingEmptySubsequences: false)
        guard let kind = parts.first else { return nil }
        var numbers: [Int] = []
        for part in parts.dropFirst() {
            guard let number = PrismStatus.canonicalInteger(part) else { return nil }
            numbers.append(number)
        }
        switch (kind, numbers.count) {
        case ("chord", 1):
            self = .unsoundedChord(junction: numbers[0])
        case ("conflict", 4):
            self = .conflict(NeighbourPair(a: VoicePosition(voice: numbers[0], k: numbers[1]),
                                           b: VoicePosition(voice: numbers[2], k: numbers[3])))
        default:
            return nil
        }
    }
}

extension PrismStatus {
    /// The status's canonical text, as stored by a save and covered by the state fingerprint: `playing`, `solved`,
    /// `blocked chord <junction>`, `blocked conflict <voice> <k> <voice> <k>`, `failed noMovesLeft` or
    /// `failed impossible`. The same string as the internal `text`. Exact; cost O(1).
    public var canonicalText: String { text }

    /// The status whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: integers decimal,
    /// no sign, no leading zero, single spaces, no leading or trailing space. Exact inverse of ``canonicalText``;
    /// cost O(text length).
    public init?(canonicalText: String) {
        switch canonicalText {
        case "playing":
            self = .playing
            return
        case "solved":
            self = .solved
            return
        default:
            break
        }
        if canonicalText.hasPrefix("blocked ") {
            guard let block = PrismBlock(text: String(canonicalText.dropFirst("blocked ".count))) else { return nil }
            self = .blocked(block)
        } else if canonicalText.hasPrefix("failed ") {
            guard let failure = PrismFailure(rawValue: String(canonicalText.dropFirst("failed ".count))) else {
                return nil
            }
            self = .failed(failure)
        } else {
            return nil
        }
        guard text == canonicalText else { return nil }
    }

    /// The status of an internal canonical text; the same as ``init(canonicalText:)``. Exact; cost O(text length).
    init?(text: String) {
        self.init(canonicalText: text)
    }

    /// The integer of `part` when it is a canonical decimal: ASCII digits only, no sign, no leading zero (except
    /// "0" itself) and within `Int`; nil otherwise. Exact; cost O(part length).
    static func canonicalInteger(_ part: Substring) -> Int? {
        CurriculumText.canonicalInteger(part)
    }
}

// MARK: - Restore (R03-G03-08)

// Feature R03-G03-08 T-R03G0308-012 (agent F) (research D3; clarification 2; contracts/persistence.md). A play is
// restored from a stored state only when the state is a valid play of the level: the level fingerprint matches, one
// index per prism in 0 … allowed count − 1 (a fixed prism, one transfer, is at 0), 0 ≤ moves spent ≤ budget, the last
// tick ≥ 0 (each failure: `invalidPlay`); and the status is `playing` or exactly the status the play's own commit
// judgement (`committedStatus`, reused, not copied) gives at those settings and moves spent (else `statusMismatch`).
// The restored play's undo and redo stacks start empty; its history before the save is not kept.

/// The verdict of ``PrismSymphonyPlay/restoreCheck(level:state:)`` on a stored state (R03-G03-08 research D3): the
/// shared `PlayRestoreCheck` of VisualCoreSimulation (R03-G05-08 research D1 L3). `valid`: the state is a valid play
/// of the level, ``PrismSymphonyPlay/init(level:restoring:)`` accepts it. `invalidPlay`: a value is out of range (the
/// level fingerprint differs, the index count is not the prism count, an index is outside 0 … allowed count − 1, the
/// moves spent are outside 0 … budget, or the last tick is negative). `statusMismatch`: the values are in range but
/// the status is neither `playing` nor exactly what a commit at those settings and moves spent gives.
public typealias PrismRestoreCheck = PlayRestoreCheck

extension PrismSymphonyPlay {
    /// Checks whether `state` can be restored as a play of `level`. Range checks first
    /// (``PrismRestoreCheck/invalidPlay``): the level fingerprint equals `level.fingerprint`; one index per prism,
    /// each in 0 … allowed count − 1 (so a fixed prism is at 0); 0 ≤ moves spent ≤ budget; last tick ≥ 0. Then the
    /// status (``PrismRestoreCheck/statusMismatch`` otherwise): `playing` is always valid; any other status must equal
    /// the status the play's own commit rule gives at those settings and moves spent — `failed impossible` on a
    /// certified-impossible level, else `solved` when the judge solves, else `failed noMovesLeft` with every move
    /// spent, else `blocked` with exactly the judge's first reason. Deterministic; cost O(prisms) plus the level
    /// fingerprint, plus one judgement for a status other than `playing`.
    public static func restoreCheck(level: PrismSymphonyLevel, state: PrismSymphonyState) -> PrismRestoreCheck {
        guard state.levelFingerprint == level.fingerprint,
              state.settings.indices.count == level.prisms.count,
              PlayRestoreCheck.countersInRange(movesSpent: state.movesSpent, budget: level.budget,
                                               lastTick: state.lastTick) else { return .invalidPlay }
        for (index, prism) in level.prisms.enumerated() {
            let value: Int = state.settings.indices[index]
            if value < 0 || value >= prism.allowed.count { return .invalidPlay }
        }
        return PlayRestoreCheck.status(state.status, playing: .playing) {
            var probe: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
            probe.state = state
            return probe.committedStatus()
        }
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``PrismRestoreCheck/valid``. The undo and redo stacks start empty (the history before the save is not kept), so
    /// an undo or redo right after a restore is refused, and an action with a tick below `state.lastTick` is refused
    /// as a stale tick, as in any play. Deterministic; cost as ``restoreCheck(level:state:)``.
    public init?(level: PrismSymphonyLevel, restoring state: PrismSymphonyState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.state = state
    }
}
