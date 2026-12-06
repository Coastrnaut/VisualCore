// GradientLocksmithPlay — feature R03-G06-01 T-R03G0601-012 (agent C) (FR-R03G0601-008, 009, 011; User Stories 2
// and 4; clarifications 2, 3 and 4; spec §Invalid action, edge cases "Stale actions" and "Ended level";
// contracts/gradient-locksmith-core.md). One play of a Gradient Locksmith level: every wheel's offset (the level's
// start offsets at first), the moves spent, the tick of the last accepted action, the status and the undo and redo
// lists of snapshots (offsets, moves spent, status).
// An action — `turn`, `undo`, `redo`, `restart`, `commit` — is validated in this order (FR-R03G0601-008): level ended
// (a turn or commit after solved or failed; undo, redo and restart remain allowed), stale tick (a tick below the last
// accepted tick; an equal tick is allowed), control id (a control other than the action's canonical id), wheel (a
// wheel outside the lock; both are `unknownControl`), wheel kind (a fixed wheel, then a geared wheel), direction (a
// direction other than +1 or −1), budget (a turn with every move spent); undo and redo with an empty list are refused
// as nothing to undo or redo. A refused action changes nothing and carries the cue of spec §Invalid action. A turn
// goes through `GradientLocksmithLock.turned` (the drive tree drags every geared follower) and costs 1 move however
// many wheels it moves; undo, redo, restart and commit are free. Every accepted action sets the last tick to its own
// tick. Turn, restart and commit push the previous snapshot to the undo list and clear the redo list; undo and redo
// exchange snapshots between the lists (so an undone restart returns, and undo from solved or failed works). A turn
// sets the status to `playing`, also when it opens the lock (clarification 2); only a commit leaves `playing`, with
// this precedence: a level marked `certifiedImpossible` fails with `.impossible`; else an open lock is `solved`; else
// with every move spent the level fails with `.noMovesLeft` (clarification 3); else it is `blocked` with the
// judgement's one reason. The state is fingerprinted as the SHA-256 of its canonical JSON (sorted keys) without the
// last tick. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action. `control` is the stable id of the control it came from (see
/// ``controlID(wheel:)``); `tick` is the input tick it was made on (0 … Int.max), checked only for monotonicity.
public enum GradientLocksmithAction: Sendable, Equatable, Codable {
    /// Turns wheel `wheel` (0 … wheels − 1) by `direction` (+1 or −1) sectors; costs 1 move however many geared
    /// wheels it drags. The canonical control is `wheel.<wheel>`.
    case turn(wheel: Int, direction: Int, control: String, tick: Int)
    /// Restores the snapshot before the last accepted turn, restart, commit or redo; free. Control `undo`.
    case undo(control: String, tick: Int)
    /// Restores the snapshot the last undo left; free. Control `redo`.
    case redo(control: String, tick: Int)
    /// Returns every wheel to its start offset with no move spent; free, one undoable step, clears redo. Control
    /// `restart`.
    case restart(control: String, tick: Int)
    /// Judges the lock and ends `playing` (solved, blocked or failed); free. Control `commit`.
    case commit(control: String, tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .turn(_, _, _, let tick): tick
        case .undo(_, let tick), .redo(_, let tick), .restart(_, let tick), .commit(_, let tick): tick
        }
    }

    /// The control id the action carries (not checked here; the play refuses a non-canonical one). Exact; cost O(1).
    public var control: String {
        switch self {
        case .turn(_, _, let control, _): control
        case .undo(let control, _), .redo(let control, _), .restart(let control, _), .commit(let control, _):
            control
        }
    }

    /// The canonical control id of a turn of wheel `wheel`: `wheel.<wheel>` in decimal, a negative index with its
    /// sign. The other actions' ids are `undo`, `redo`, `restart` and `commit`. Exact; cost O(digits).
    public static func controlID(wheel: Int) -> String {
        "wheel.\(wheel)"
    }

    /// The canonical control id of this action: ``controlID(wheel:)`` for a turn, else the action's name.
    var canonicalControl: String {
        switch self {
        case .turn(let wheel, _, _, _): Self.controlID(wheel: wheel)
        case .undo: "undo"
        case .redo: "redo"
        case .restart: "restart"
        case .commit: "commit"
        }
    }
}

/// Why an action was refused (spec §US2 and §Invalid action; FR-R03G0601-008).
public enum LockRejectReason: String, Sendable, Codable {
    /// A turn or commit after the level was solved or failed.
    case levelEnded
    /// The tick is below the tick of the last accepted action.
    case staleTick
    /// The control is not the action's canonical id, or a turn names a wheel outside the lock (below 0 or at least
    /// the wheel count).
    case unknownControl
    /// A turn of the core or another fixed wheel.
    case fixedWheel
    /// A turn of a geared wheel (it has no handle; its driver turns it).
    case gearedWheel
    /// A turn whose direction is neither +1 nor −1.
    case badDirection
    /// A turn with every move of the budget spent.
    case budgetExhausted
    /// An undo with an empty undo list.
    case nothingToUndo
    /// A redo with an empty redo list.
    case nothingToRedo
}

/// The visual cue shown for a refused action (spec §Invalid action).
public enum LockCue: Sendable, Equatable, Codable {
    /// The wheel shakes (an unknown control, a direction other than ±1).
    case shakeWheel
    /// The wheel shows its lock (the core or another fixed wheel).
    case lockWheel
    /// The wheel that drives the turned geared wheel is shown (0 … wheels − 1).
    case showDriver(wheel: Int)
    /// The move budget flashes (budget exhausted).
    case flashBudget
    /// No cue (stale tick, level ended, nothing to undo or redo).
    case none
}

/// A refused action: the reason and its cue. The play's state is unchanged.
public struct ActionRejected: Error, Sendable, Equatable {
    /// Why the action was refused.
    public let reason: LockRejectReason
    /// The cue for the reason.
    public let cue: LockCue

    /// A refusal of the given reason and cue. Exact; cost O(1).
    public init(reason: LockRejectReason, cue: LockCue) {
        self.reason = reason
        self.cue = cue
    }
}

/// Why a level failed.
public enum LockFailure: String, Sendable, Equatable {
    /// A commit did not open the lock and no move remained.
    case noMovesLeft
    /// The level carries an impossibility certificate; any commit fails.
    case impossible
}

/// The status of a play.
public enum LockStatus: Sendable, Equatable {
    /// The player may act; the lock has not been committed since the last turn or restart.
    case playing
    /// A commit opened the lock; only undo, redo and restart remain.
    case solved
    /// A commit did not open the lock, with moves left; the judgement's one reason. Play continues.
    case blocked(LockReason)
    /// The level failed; only undo, redo and restart remain.
    case failed(LockFailure)
}

/// The state of a play. The fingerprint covers the level, the offsets, the moves spent and the status, not `lastTick`
/// (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct GradientLocksmithState: Sendable, Equatable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// Every wheel's offset in wheel order (0 … S − 1, wheel 0 always 0, geared wheels included).
    public let offsets: LockOffsets
    /// The moves spent, 0 … the level's budget.
    public let movesSpent: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The status.
    public let status: LockStatus

    /// A state of the given values (unchecked; ``GradientLocksmithPlay`` makes only valid ones). Exact; cost O(1).
    public init(levelFingerprint: String, offsets: LockOffsets, movesSpent: Int, lastTick: Int, status: LockStatus) {
        self.levelFingerprint = levelFingerprint
        self.offsets = offsets
        self.movesSpent = movesSpent
        self.lastTick = lastTick
        self.status = status
    }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint, the offsets in wheel order, the moves spent and the status text; `lastTick` is excluded.
    /// Deterministic on every platform; cost O(wheels).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let offsets: [Int]
            let movesSpent: Int
            let status: String
        }
        return CanonicalJSON.fingerprint(Covered(levelFingerprint: levelFingerprint, offsets: offsets.wheels,
                                                 movesSpent: movesSpent, status: status.canonicalText))
    }
}

/// One play of a Gradient Locksmith level. Deterministic; every action costs O(wheels · depth) plus a commit's
/// judgement.
public struct GradientLocksmithPlay: Sendable, Equatable {
    /// What undo and redo restore.
    private struct Snapshot: Sendable, Equatable {
        let offsets: LockOffsets
        let movesSpent: Int
        let status: LockStatus
    }

    /// The level being played; never changed by the play.
    public let level: GradientLocksmithLevel
    /// The current state.
    public private(set) var state: GradientLocksmithState
    /// The undo and redo lists of snapshots (shared `SnapshotHistory`): before the accepted turns, restarts, commits
    /// and redos, and those the undos left.
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()

    /// A play at the level's start: its start offsets, no move spent, tick 0, `playing`, empty undo and redo lists.
    /// Cost O(wheels) plus the level fingerprint.
    public init(level: GradientLocksmithLevel) {
        self.level = level
        self.state = GradientLocksmithState(levelFingerprint: level.fingerprint, offsets: level.startOffsets,
                                            movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// The judgement of the current offsets (every pin's hues and whether it holds, every conflict, the one reason),
    /// as a commit would see it; available after every turn while the status stays `playing`, and independent of the
    /// status, the budget and the tick. Deterministic; cost of one judgement.
    public var judgement: LockJudgement {
        GradientLocksmithLock.judge(level, offsets: state.offsets)
    }

    /// Applies `action` and returns the new state, or refuses it without any change (see the file header for the
    /// validation order and the rules). Deterministic; cost O(wheels · depth), plus one judgement for a commit.
    public mutating func apply(_ action: GradientLocksmithAction) -> Result<GradientLocksmithState, ActionRejected> {
        if let rejection = validate(action) { return .failure(rejection) }
        let tick: Int = action.tick
        switch action {
        case .turn(let wheel, let direction, _, _):
            let offsets: LockOffsets = GradientLocksmithLock.turned(level, offsets: state.offsets, wheel: wheel,
                                                                    by: direction)
            record(Snapshot(offsets: offsets, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
        case .undo:
            if let previous = history.undo(from: current) { restore(previous, tick: tick) }
        case .redo:
            if let next = history.redo(from: current) { restore(next, tick: tick) }
        case .restart:
            record(Snapshot(offsets: level.startOffsets, movesSpent: 0, status: .playing), tick: tick)
        case .commit:
            let status: LockStatus = Self.committedStatus(level: level, offsets: state.offsets,
                                                          movesSpent: state.movesSpent)
            record(Snapshot(offsets: state.offsets, movesSpent: state.movesSpent, status: status), tick: tick)
        }
        return .success(state)
    }

    /// The first rule `action` breaks, or nil when it is accepted (order of FR-R03G0601-008).
    private func validate(_ action: GradientLocksmithAction) -> ActionRejected? {
        switch action {
        case .turn, .commit:
            if hasEnded { return ActionRejected(reason: .levelEnded, cue: .none) }
        case .undo, .redo, .restart:
            break
        }
        if action.tick < state.lastTick { return ActionRejected(reason: .staleTick, cue: .none) }
        if action.control != action.canonicalControl {
            return ActionRejected(reason: .unknownControl, cue: .shakeWheel)
        }
        switch action {
        case .turn(let wheel, let direction, _, _):
            guard wheel >= 0 && wheel < level.wheels.count && wheel < state.offsets.wheels.count else {
                return ActionRejected(reason: .unknownControl, cue: .shakeWheel)
            }
            let lockWheel: LockWheel = level.wheels[wheel]
            switch lockWheel.kind {
            case .fixed:
                return ActionRejected(reason: .fixedWheel, cue: .lockWheel)
            case .geared:
                // A loaded level gives every geared wheel a driver; 0 is the defensive fallback.
                return ActionRejected(reason: .gearedWheel, cue: .showDriver(wheel: lockWheel.driver ?? 0))
            case .free:
                break
            }
            if direction != 1 && direction != -1 { return ActionRejected(reason: .badDirection, cue: .shakeWheel) }
            if state.movesSpent >= level.budget { return ActionRejected(reason: .budgetExhausted, cue: .flashBudget) }
        case .undo:
            if !history.canUndo { return ActionRejected(reason: .nothingToUndo, cue: .none) }
        case .redo:
            if !history.canRedo { return ActionRejected(reason: .nothingToRedo, cue: .none) }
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
        Snapshot(offsets: state.offsets, movesSpent: state.movesSpent, status: state.status)
    }

    /// Pushes the current snapshot to undo, clears redo and moves to `next`.
    private mutating func record(_ next: Snapshot, tick: Int) {
        history.record(current)
        restore(next, tick: tick)
    }

    /// Moves to `snapshot` with `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, tick: Int) {
        state = GradientLocksmithState(levelFingerprint: state.levelFingerprint, offsets: snapshot.offsets,
                                       movesSpent: snapshot.movesSpent, lastTick: tick, status: snapshot.status)
    }

    /// The status a commit of `offsets` with `movesSpent` moves spent gives on `level`, by precedence:
    /// `failed(.impossible)` on a certified-impossible level, else `solved` when the judgement opens the lock, else
    /// `failed(.noMovesLeft)` with every move of the budget spent, else `blocked` with the judgement's one reason.
    /// Never `playing`. The one commit rule of the play. Deterministic; cost one judgement (none on a
    /// certified-impossible level).
    public static func committedStatus(level: GradientLocksmithLevel, offsets: LockOffsets,
                                       movesSpent: Int) -> LockStatus {
        if level.certifiedImpossible { return .failed(.impossible) }
        let judgement: LockJudgement = GradientLocksmithLock.judge(level, offsets: offsets)
        if judgement.isOpen { return .solved }
        if movesSpent >= level.budget { return .failed(.noMovesLeft) }
        // A judgement that does not open always carries its reason; the first pin's place is the defensive fallback.
        let fallback: LockReason = .pinUnmet(seam: level.pins.first?.seam ?? 0, spoke: level.pins.first?.spoke ?? 0)
        return .blocked(judgement.reason ?? fallback)
    }
}

// MARK: - Canonical text

extension LockStatus {
    /// The status's canonical text, covered by the state fingerprint: `playing`, `solved`, `blocked pinUnmet <seam>
    /// <spoke>`, `blocked conflict <seam> <spoke>`, `failed noMovesLeft` or `failed impossible`. Distinct per status;
    /// exact; cost O(1).
    public var canonicalText: String {
        switch self {
        case .playing: "playing"
        case .solved: "solved"
        case .blocked(.pinUnmet(let seam, let spoke)): "blocked pinUnmet \(seam) \(spoke)"
        case .blocked(.conflict(let seam, let spoke)): "blocked conflict \(seam) \(spoke)"
        case .failed(let failure): "failed " + failure.rawValue
        }
    }
}

// MARK: - Canonical text, inverse (R03-G06-08)

// Feature R03-G06-08 (research D3; data-model.md; contracts/persistence.md). The save form stores the status as its
// canonical text; `LockStatus(canonicalText:)` gives the status whose `canonicalText` is exactly the given string and
// nil for any other string (an unknown word, a missing or extra field, a sign, a leading zero, a non-decimal digit,
// an integer beyond `Int`, a double or edge space). Seams and spokes are never negative, so no sign is accepted. A
// `blocked` place the judge of the level would never give is still parsed here; the restore check refuses it as a
// status mismatch.

extension LockStatus {
    /// The status whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: `playing`,
    /// `solved`, `failed noMovesLeft`, `failed impossible`, `blocked pinUnmet <seam> <spoke>` or
    /// `blocked conflict <seam> <spoke>`, integers decimal with no sign and no leading zero ("0" itself allowed,
    /// ``CurriculumText/canonicalInteger(_:)``), single spaces, no leading or trailing space. Exact inverse of
    /// ``canonicalText``. Deterministic; cost O(text length).
    public init?(canonicalText: String) {
        let parts: [Substring] = canonicalText.split(separator: " ", omittingEmptySubsequences: false)
        let status: LockStatus
        switch parts.count {
        case 1:
            switch parts[0] {
            case "playing": status = .playing
            case "solved": status = .solved
            default: return nil
            }
        case 2:
            guard parts[0] == "failed", let failure = LockFailure(rawValue: String(parts[1])) else { return nil }
            status = .failed(failure)
        case 4:
            guard parts[0] == "blocked",
                  let seam = CurriculumText.canonicalInteger(parts[2]),
                  let spoke = CurriculumText.canonicalInteger(parts[3]) else { return nil }
            switch parts[1] {
            case "pinUnmet": status = .blocked(.pinUnmet(seam: seam, spoke: spoke))
            case "conflict": status = .blocked(.conflict(seam: seam, spoke: spoke))
            default: return nil
            }
        default:
            return nil
        }
        guard status.canonicalText == canonicalText else { return nil }
        self = status
    }
}

// MARK: - Restore (R03-G06-08)

// Feature R03-G06-08 (research D3; clarification Q1; contracts/persistence.md). A play is restored from a stored state
// only when the state is a valid play of the level: the level fingerprint matches; one offset per wheel, each
// 0 … S − 1; a fixed wheel at its start; a geared wheel g at the closed form of its root r = drives.root(of: g),
// (start_g + drives.sign(of: g) · (offset_r − start_r)) mod S reduced non-negative, which is exactly what every turn of
// the root does to its followers; 0 ≤ moves spent ≤ budget; the last tick ≥ 0 (each failure: `invalidPlay`). Then the
// status is `playing` or exactly the status the play's own commit rule (`committedStatus(level:offsets:movesSpent:)`,
// reused, not copied) gives at those offsets and moves spent (else `statusMismatch`). The restored play's undo and redo
// lists start empty; its history before the save is not kept.

extension GradientLocksmithPlay {
    /// Checks whether `state` can be restored as a play of `level`. Range checks first
    /// (``PlayRestoreCheck/invalidPlay``), in order: the level fingerprint equals `level.fingerprint`; one offset per
    /// wheel, each 0 … S − 1 (S = `level.sectors`); a fixed wheel's offset equals its start; a geared wheel g with
    /// root r = `level.drives.root(of: g)` has offset (start_g + `level.drives.sign(of: g)` · (offset_r − start_r))
    /// mod S, reduced non-negative; 0 ≤ moves spent ≤ budget; last tick ≥ 0. Then the status
    /// (``PlayRestoreCheck/statusMismatch`` otherwise): `playing` is always valid; any other status must equal
    /// ``committedStatus(level:offsets:movesSpent:)`` at those offsets and moves spent. Deterministic; cost
    /// O(wheels · depth) plus the level fingerprint, plus one judgement for a status other than `playing`.
    public static func restoreCheck(level: GradientLocksmithLevel,
                                    state: GradientLocksmithState) -> PlayRestoreCheck {
        let sectors: Int = level.sectors
        let offsets: [Int] = state.offsets.wheels
        guard state.levelFingerprint == level.fingerprint,
              offsets.count == level.wheels.count,
              level.drives.count == level.wheels.count else { return .invalidPlay }
        for offset in offsets where offset < 0 || offset >= sectors { return .invalidPlay }
        for (index, wheel) in level.wheels.enumerated() {
            switch wheel.kind {
            case .fixed:
                if offsets[index] != wheel.start { return .invalidPlay }
            case .geared:
                let root: Int = level.drives.root(of: index)
                let turn: Int = level.drives.sign(of: index) * (offsets[root] - level.wheels[root].start)
                var expected: Int = (wheel.start + turn) % sectors
                if expected < 0 { expected += sectors }
                if offsets[index] != expected { return .invalidPlay }
            case .free:
                break
            }
        }
        guard state.movesSpent >= 0, state.movesSpent <= level.budget,
              state.lastTick >= 0 else { return .invalidPlay }
        if state.status == .playing { return .valid }
        let committed: LockStatus = committedStatus(level: level, offsets: state.offsets,
                                                    movesSpent: state.movesSpent)
        return state.status == committed ? .valid : .statusMismatch
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``PlayRestoreCheck/valid``. The state is kept exactly as given, its last tick included, and the undo and redo
    /// lists start empty (the history before the save is not kept), so an undo or redo right after a restore is
    /// refused, and an action with a tick below `state.lastTick` is refused as a stale tick, as in any play.
    /// Deterministic; cost as ``restoreCheck(level:state:)``.
    public init?(level: GradientLocksmithLevel, restoring state: GradientLocksmithState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.state = state
    }
}
