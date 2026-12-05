// ColorAlchemySpiresPlay — feature R03-G05-01 T-R03G0501-012 (agent C) (FR-R03G0501-008, 009, 011; User Stories 2
// and 4; spec decisions "Move cost" and "Commit outcome", §Invalid action, edge cases "Stale actions" and "Ended
// level"; analysis amendment A1; contracts/color-alchemy-spires-core.md). One play of a Color Alchemy Spires level: the
// stacks (the level's start stacks at first), the tray counts left, the moves spent, the tick of the last accepted
// action, the status and the undo and redo stacks of snapshots (stacks, tray left, moves spent, status).
// An action — `place`, `lift`, `undo`, `redo`, `restart`, `commit` — is validated in this order (FR-R03G0501-008):
// level ended (place, lift or commit after solved or failed; undo, redo and restart remain allowed), stale tick (tick
// below the last accepted tick; an equal tick is allowed), control id (a cell outside the board is `unknownControl`),
// cell (a rock, then a fixed spire), kind (a place of a kind outside the tray), tray (a place of a kind with none
// left), stack (a place on a full stack, a lift from an empty one), budget (a place or lift with every move spent);
// undo and redo with an empty stack are refused as nothing to undo or redo. A refused action changes nothing and
// carries the cue of spec §Invalid action. A place or lift goes through `ColorAlchemySpiresField.apply` and costs
// 1 move; undo, redo, restart and commit are free. Every accepted action sets the last tick to its own tick. Place,
// lift, restart and commit push the previous snapshot to the undo stack and clear the redo stack; undo and redo
// exchange snapshots between the stacks (so an undone restart returns, and undo from solved or failed works).
// A commit judges the stacks with `ColorAlchemySpiresField.judge`, with this precedence: a level marked
// `certifiedImpossible` fails with `.impossible` (its certificate says no stacking solves); else a solving board is
// `solved`; else with no move left the level fails with `.noMovesLeft`; else it is `blocked` with the judgement's one
// reason. A blocked play goes on. The state is fingerprinted as the SHA-256 of its canonical JSON (sorted keys)
// without the last tick. Integers only; no clock, no random source.
//
// Additions — feature R03-G05-08 T-R03G0508-011 (agent E) (research D3; clarification 2; contracts/persistence.md):
// the commit judgement is also a static function of the level, the stacks and the moves spent
// (`committedStatus(level:stacks:movesSpent:)`), which `apply` and the restore check share; a stored state is
// checked by `restoreCheck(level:state:)` (a shared `PlayRestoreCheck` verdict) and restored by
// `init?(level:restoring:)` with empty undo and redo stacks; `SpireStatus(canonicalText:)` is the exact inverse of
// `canonicalText`, so a save can store the status as text.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action; `tick` is the input tick it was made on (0 … Int.max), checked only for monotonicity.
public enum ColorAlchemySpiresAction: Sendable, Equatable, Codable {
    /// Places a disc of tray kind `kind` (0 … kinds − 1) on top of plinth `cell` (0 … rows · columns − 1); costs
    /// 1 move.
    case place(cell: Int, kind: Int, tick: Int)
    /// Lifts the top disc of plinth `cell` back into the tray; costs 1 move.
    case lift(cell: Int, tick: Int)
    /// Restores the snapshot before the last accepted place, lift, restart, commit or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start stacks and full tray with no move spent; free, undoable, clears redo.
    case restart(tick: Int)
    /// Judges the stacks; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .place(_, _, let tick), .lift(_, let tick): tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }

    /// The stable control id of the action: `cell.<cell>.place.<kind>`, `cell.<cell>.lift`, `undo`, `redo`,
    /// `restart` or `commit` (integers in decimal, a negative one with its sign). Exact; cost O(1).
    public var controlID: String {
        switch self {
        case .place(let cell, let kind, _): "cell.\(cell).place.\(kind)"
        case .lift(let cell, _): "cell.\(cell).lift"
        case .undo: "undo"
        case .redo: "redo"
        case .restart: "restart"
        case .commit: "commit"
        }
    }
}

/// Why an action was refused (spec §US2; analysis amendment A1: a cell outside the board is `unknownControl`).
public enum SpireRejectReason: String, Sendable, Codable {
    /// A place, lift or commit after the level was solved or failed.
    case levelEnded
    /// The tick is below the tick of the last accepted action.
    case staleTick
    /// A place or lift names a cell outside the board (below 0 or at least rows · columns).
    case unknownControl
    /// A place or lift names a rock.
    case rock
    /// A place or lift names a fixed spire.
    case fixedSpire
    /// A place names a disc kind outside 0 … kinds − 1.
    case unknownKind
    /// A place of a kind with no disc left in the tray.
    case trayEmpty
    /// A place on a stack that already holds one disc per height.
    case stackFull
    /// A lift from an empty stack.
    case stackEmpty
    /// A place or lift with every move of the budget spent.
    case budgetExhausted
    /// An undo with an empty undo stack.
    case nothingToUndo
    /// A redo with an empty redo stack.
    case nothingToRedo
}

/// The visual cue shown for a refused action (spec §Invalid action).
public enum SpireCue: String, Sendable, Codable {
    /// The spire shakes (a cell outside the board, a rock, a full stack, a lift from an empty stack).
    case shakeSpire
    /// The spire shows its lock (a fixed spire).
    case lockSpire
    /// The tray flashes (an unknown disc kind, a kind with none left).
    case flashTray
    /// The move budget flashes (budget exhausted).
    case flashBudget
    /// No cue (stale tick, level ended, nothing to undo or redo).
    case none
}

/// A refused action: the reason and its cue. The play's state is unchanged.
public struct ActionRejected: Error, Sendable, Equatable {
    /// Why the action was refused.
    public let reason: SpireRejectReason
    /// The cue for the reason.
    public let cue: SpireCue

    /// A refusal of the given reason and cue. Exact; cost O(1).
    public init(reason: SpireRejectReason, cue: SpireCue) {
        self.reason = reason
        self.cue = cue
    }
}

/// Why a level failed.
public enum SpireFailure: String, Sendable, Equatable {
    /// A commit did not solve and no move remained.
    case noMovesLeft
    /// The level carries an impossibility certificate; any commit fails.
    case impossible
}

/// The status of a play.
public enum SpireStatus: Sendable, Equatable {
    /// The player may act.
    case playing
    /// A commit solved the level; only undo, redo and restart remain.
    case solved
    /// A commit did not solve, with moves left; play continues.
    case blocked(SpireBlock)
    /// The level failed; only undo, redo and restart remain.
    case failed(SpireFailure)
}

/// The state of a play. The fingerprint covers the level, the stacks, the tray left, the moves spent and the status,
/// not `lastTick` (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct ColorAlchemySpiresState: Sendable, Equatable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// Every cell's stack, disc kinds bottom to top.
    public let stacks: SpireStacks
    /// The discs left in the tray, one count per disc kind in kind order (0 … the kind's count).
    public let trayLeft: [Int]
    /// The moves spent, 0 … the level's budget.
    public let movesSpent: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The status.
    public let status: SpireStatus

    /// A state of the given values (unchecked; ``ColorAlchemySpiresPlay`` makes only valid ones). Exact; cost O(1).
    public init(levelFingerprint: String, stacks: SpireStacks, trayLeft: [Int], movesSpent: Int, lastTick: Int,
                status: SpireStatus) {
        self.levelFingerprint = levelFingerprint
        self.stacks = stacks
        self.trayLeft = trayLeft
        self.movesSpent = movesSpent
        self.lastTick = lastTick
        self.status = status
    }

    /// The SHA-256 hex (``StableHash``, 64 lower-case digits) of the canonical JSON (sorted keys, no whitespace) of the
    /// level fingerprint, the stacks (bottom to top, never sorted), the tray left, the moves spent and the status
    /// text; `lastTick` is excluded. Deterministic on every platform; cost O(cells · heights + kinds).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let stacks: [[Int]]
            let trayLeft: [Int]
            let movesSpent: Int
            let status: String
        }
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, stacks: stacks.cells, trayLeft: trayLeft,
                                       movesSpent: movesSpent, status: status.canonicalText)
        let data: Data = (try? encoder.encode(covered)) ?? Data()
        return StableHash.sha256Hex(Array(data))
    }
}

/// One play of a Color Alchemy Spires level. Deterministic; every action costs O(cells · heights + kinds) plus a
/// commit's judgement.
public struct ColorAlchemySpiresPlay: Sendable, Equatable {
    /// What undo and redo restore.
    private struct Snapshot: Sendable, Equatable {
        let stacks: SpireStacks
        let trayLeft: [Int]
        let movesSpent: Int
        let status: SpireStatus
    }

    /// The level being played; never changed by the play.
    public let level: ColorAlchemySpiresLevel
    /// The current state.
    public private(set) var state: ColorAlchemySpiresState
    /// Snapshots before the accepted places, lifts, restarts, commits and redos, most recent last.
    private var undoStack: [Snapshot] = []
    /// Snapshots the undos left, most recent last.
    private var redoStack: [Snapshot] = []

    /// A play at the level's start: its start stacks, the tray those leave, no move spent, tick 0, `playing`. Cost
    /// O(cells · heights + kinds) plus the level fingerprint.
    public init(level: ColorAlchemySpiresLevel) {
        self.level = level
        let stacks: SpireStacks = level.startStacks
        self.state = ColorAlchemySpiresState(levelFingerprint: level.fingerprint, stacks: stacks,
                                             trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: stacks),
                                             movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// The judgement of the current stacks (every beam's arrival hue and match, every conflict, the one reason), as a
    /// commit would see it; independent of the status, the budget and the tick. Deterministic; cost of one judgement.
    public var judgement: SpireJudgement {
        ColorAlchemySpiresField.judge(level, stacks: state.stacks)
    }

    /// Applies `action` and returns the new state, or refuses it without any change (see the file header for the
    /// validation order and the rules). Deterministic; cost O(cells · heights + kinds), plus one judgement for a
    /// commit.
    public mutating func apply(_ action: ColorAlchemySpiresAction) -> Result<ColorAlchemySpiresState, ActionRejected> {
        if let rejection = validate(action) { return .failure(rejection) }
        let tick: Int = action.tick
        switch action {
        case .place(let cell, let kind, _):
            guard let next = ColorAlchemySpiresField.apply(.place(cell: cell, kind: kind), to: state.stacks,
                                                           in: level) else {
                // Unreachable after `validate`; refused without a change rather than trusted.
                return .failure(ActionRejected(reason: .unknownControl, cue: .shakeSpire))
            }
            record(moved(to: next), tick: tick)
        case .lift(let cell, _):
            guard let next = ColorAlchemySpiresField.apply(.lift(cell: cell), to: state.stacks, in: level) else {
                // Unreachable after `validate`; refused without a change rather than trusted.
                return .failure(ActionRejected(reason: .unknownControl, cue: .shakeSpire))
            }
            record(moved(to: next), tick: tick)
        case .undo:
            let previous: Snapshot = undoStack.removeLast()
            redoStack.append(current)
            restore(previous, tick: tick)
        case .redo:
            let next: Snapshot = redoStack.removeLast()
            undoStack.append(current)
            restore(next, tick: tick)
        case .restart:
            let stacks: SpireStacks = level.startStacks
            record(Snapshot(stacks: stacks, trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: stacks),
                            movesSpent: 0, status: .playing), tick: tick)
        case .commit:
            record(Snapshot(stacks: state.stacks, trayLeft: state.trayLeft, movesSpent: state.movesSpent,
                            status: committedStatus()), tick: tick)
        }
        return .success(state)
    }

    /// The first rule `action` breaks, or nil when it is accepted (order of FR-R03G0501-008).
    private func validate(_ action: ColorAlchemySpiresAction) -> ActionRejected? {
        switch action {
        case .place, .lift, .commit:
            if hasEnded { return ActionRejected(reason: .levelEnded, cue: .none) }
        case .undo, .redo, .restart:
            break
        }
        if action.tick < state.lastTick { return ActionRejected(reason: .staleTick, cue: .none) }
        switch action {
        case .place(let cell, let kind, _):
            if let refusal = cellCheck(cell) { return refusal }
            guard kind >= 0 && kind < level.tray.count else {
                return ActionRejected(reason: .unknownKind, cue: .flashTray)
            }
            if kind >= state.trayLeft.count || state.trayLeft[kind] <= 0 {
                return ActionRejected(reason: .trayEmpty, cue: .flashTray)
            }
            if state.stacks.cells[cell].count >= level.heights {
                return ActionRejected(reason: .stackFull, cue: .shakeSpire)
            }
            return budgetCheck()
        case .lift(let cell, _):
            if let refusal = cellCheck(cell) { return refusal }
            if state.stacks.cells[cell].isEmpty { return ActionRejected(reason: .stackEmpty, cue: .shakeSpire) }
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

    /// The control and cell refusal of a cell index (outside the board, then a rock, then a fixed spire), or nil for
    /// a plinth.
    private func cellCheck(_ cell: Int) -> ActionRejected? {
        guard cell >= 0 && cell < level.cells.count && cell < state.stacks.cells.count else {
            return ActionRejected(reason: .unknownControl, cue: .shakeSpire)
        }
        switch level.cells[cell].kind {
        case .plinth: return nil
        case .rock: return ActionRejected(reason: .rock, cue: .shakeSpire)
        case .fixed: return ActionRejected(reason: .fixedSpire, cue: .lockSpire)
        }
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
        Snapshot(stacks: state.stacks, trayLeft: state.trayLeft, movesSpent: state.movesSpent, status: state.status)
    }

    /// The snapshot after a place or lift that gives `stacks`: its tray, one more move spent, `playing`.
    private func moved(to stacks: SpireStacks) -> Snapshot {
        Snapshot(stacks: stacks, trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: stacks),
                 movesSpent: state.movesSpent + 1, status: .playing)
    }

    /// Pushes the current snapshot to undo, clears redo and moves to `next`.
    private mutating func record(_ next: Snapshot, tick: Int) {
        undoStack.append(current)
        redoStack.removeAll()
        restore(next, tick: tick)
    }

    /// Moves to `snapshot` with `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, tick: Int) {
        state = ColorAlchemySpiresState(levelFingerprint: state.levelFingerprint, stacks: snapshot.stacks,
                                        trayLeft: snapshot.trayLeft, movesSpent: snapshot.movesSpent,
                                        lastTick: tick, status: snapshot.status)
    }

    /// The status a commit of the current stacks gives (precedence in the file header).
    private func committedStatus() -> SpireStatus {
        Self.committedStatus(level: level, stacks: state.stacks, movesSpent: state.movesSpent)
    }

    /// The status a commit of `stacks` with `movesSpent` moves spent gives on `level`: `failed impossible` on a
    /// certified-impossible level, else `solved` when the judgement solves, else `failed noMovesLeft` with every move
    /// of the budget spent, else `blocked` with the judgement's one reason. Never `playing`: a commit that does not
    /// solve with moves left is `blocked`. The one commit rule of the play, shared by ``apply(_:)`` and
    /// ``restoreCheck(level:state:)`` (R03-G05-08). Deterministic; cost one judgement (none on a certified-impossible
    /// level).
    public static func committedStatus(level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                                       movesSpent: Int) -> SpireStatus {
        if level.certifiedImpossible { return .failed(.impossible) }
        let judgement: SpireJudgement = ColorAlchemySpiresField.judge(level, stacks: stacks)
        if judgement.isSolved { return .solved }
        if movesSpent >= level.budget { return .failed(.noMovesLeft) }
        // A judgement that does not solve always carries its reason; beam 0 is the defensive fallback.
        return .blocked(judgement.reason ?? .wrongHue(beam: 0))
    }
}

// MARK: - Canonical text

extension SpireBlock {
    /// The block's canonical text: `hue <beam>` or `conflict <first> <second> <height>`. Exact; cost O(1).
    public var canonicalText: String {
        switch self {
        case .wrongHue(let beam): "hue \(beam)"
        case .conflict(let conflict):
            "conflict \(conflict.pair.first) \(conflict.pair.second) \(conflict.height)"
        }
    }
}

extension SpireStatus {
    /// The status's canonical text, covered by the state fingerprint: `playing`, `solved`, `blocked hue <beam>`,
    /// `blocked conflict <first> <second> <height>`, `failed noMovesLeft` or `failed impossible`. Distinct per status;
    /// exact; cost O(1).
    public var canonicalText: String {
        switch self {
        case .playing: "playing"
        case .solved: "solved"
        case .blocked(let block): "blocked " + block.canonicalText
        case .failed(let failure): "failed " + failure.rawValue
        }
    }
}

// MARK: - Canonical text, inverse (R03-G05-08)

// Feature R03-G05-08 T-R03G0508-011 (agent E) (research D3; data-model.md; contracts/persistence.md). The save form
// stores the status as its canonical text; `SpireStatus(canonicalText:)` gives the status whose `canonicalText` is
// exactly the given string and nil for any other string (an unknown word, a missing or extra field, a sign, a leading
// zero, a non-decimal digit, an integer beyond `Int`, a double or edge space). A `hue b` or `conflict f s h` the judge
// of the level would never give is still parsed here; the restore check refuses it as a status mismatch.

extension SpireStatus {
    /// The status whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: `playing`,
    /// `solved`, `failed noMovesLeft`, `failed impossible`, `blocked hue <beam>` or
    /// `blocked conflict <first> <second> <height>`, integers decimal with no sign and no leading zero ("0" itself
    /// allowed, ``CurriculumText/canonicalInteger(_:)``), single spaces, no leading or trailing space. Exact inverse
    /// of ``canonicalText``. Deterministic; cost O(text length).
    public init?(canonicalText: String) {
        let parts: [Substring] = canonicalText.split(separator: " ", omittingEmptySubsequences: false)
        let status: SpireStatus
        switch parts.count {
        case 1:
            switch parts[0] {
            case "playing": status = .playing
            case "solved": status = .solved
            default: return nil
            }
        case 2:
            guard parts[0] == "failed", let failure = SpireFailure(rawValue: String(parts[1])) else { return nil }
            status = .failed(failure)
        case 3:
            guard parts[0] == "blocked", parts[1] == "hue",
                  let beam = CurriculumText.canonicalInteger(parts[2]) else { return nil }
            status = .blocked(.wrongHue(beam: beam))
        case 5:
            guard parts[0] == "blocked", parts[1] == "conflict",
                  let first = CurriculumText.canonicalInteger(parts[2]),
                  let second = CurriculumText.canonicalInteger(parts[3]),
                  let height = CurriculumText.canonicalInteger(parts[4]) else { return nil }
            status = .blocked(.conflict(SpireConflict(pair: CellPair(first: first, second: second), height: height)))
        default:
            return nil
        }
        guard status.canonicalText == canonicalText else { return nil }
        self = status
    }
}

// MARK: - Restore (R03-G05-08)

// Feature R03-G05-08 T-R03G0508-011 (agent E) (research D3; clarification 2; contracts/persistence.md). A play is
// restored from a stored state only when the state is a valid play of the level: the level fingerprint matches; one
// stack per cell, a rock's stack empty, a fixed spire's stack equal to the level's, a plinth's stack 0 … heights
// discs, each a tray kind 0 … tray count − 1; for every kind, the discs of that kind on plinths at most its count; the
// stored tray left equal to `ColorAlchemySpiresField.trayLeft(level, stacks:)`; 0 ≤ moves spent ≤ budget; the last
// tick ≥ 0 (each failure: `invalidPlay`). Then the status is `playing` or exactly the status the play's own commit
// rule (`committedStatus(level:stacks:movesSpent:)`, reused, not copied) gives at those stacks and moves spent (else
// `statusMismatch`). The restored play's undo and redo stacks start empty; its history before the save is not kept.

extension ColorAlchemySpiresPlay {
    /// Checks whether `state` can be restored as a play of `level`. Range checks first
    /// (``PlayRestoreCheck/invalidPlay``), in order: the level fingerprint equals `level.fingerprint`; one stack per
    /// cell; a rock's stack is empty; a fixed spire's stack equals the level's; a plinth's stack holds 0 … heights
    /// discs, each a tray kind 0 … tray count − 1; for every kind, the discs of that kind on plinths are at most the
    /// kind's count; the stored tray left equals ``ColorAlchemySpiresField/trayLeft(_:stacks:)``;
    /// 0 ≤ moves spent ≤ budget; last tick ≥ 0. Then the status (``PlayRestoreCheck/statusMismatch`` otherwise):
    /// `playing` is always valid; any other status must equal ``committedStatus(level:stacks:movesSpent:)`` at those
    /// stacks and moves spent. Deterministic; cost O(cells · heights + kinds) plus the level fingerprint, plus one
    /// judgement for a status other than `playing`.
    public static func restoreCheck(level: ColorAlchemySpiresLevel,
                                    state: ColorAlchemySpiresState) -> PlayRestoreCheck {
        guard state.levelFingerprint == level.fingerprint,
              state.stacks.cells.count == level.cells.count else { return .invalidPlay }
        let kinds: Int = level.tray.count
        for (index, cell) in level.cells.enumerated() {
            let stack: [Int] = state.stacks.cells[index]
            switch cell.kind {
            case .rock:
                if !stack.isEmpty { return .invalidPlay }
            case .fixed:
                if stack != cell.stack { return .invalidPlay }
            case .plinth:
                if stack.count > level.heights { return .invalidPlay }
                for disc in stack where disc < 0 || disc >= kinds { return .invalidPlay }
            }
        }
        let derived: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: state.stacks)
        if derived.contains(where: { (left: Int) -> Bool in left < 0 }) { return .invalidPlay }
        guard state.trayLeft == derived,
              state.movesSpent >= 0, state.movesSpent <= level.budget,
              state.lastTick >= 0 else { return .invalidPlay }
        if state.status == .playing { return .valid }
        let committed: SpireStatus = committedStatus(level: level, stacks: state.stacks,
                                                     movesSpent: state.movesSpent)
        return state.status == committed ? .valid : .statusMismatch
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``PlayRestoreCheck/valid``. The state is kept exactly as given, its last tick included, and the undo and redo
    /// stacks start empty (the history before the save is not kept), so an undo or redo right after a restore is
    /// refused, and an action with a tick below `state.lastTick` is refused as a stale tick, as in any play.
    /// Deterministic; cost as ``restoreCheck(level:state:)``.
    public init?(level: ColorAlchemySpiresLevel, restoring state: ColorAlchemySpiresState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.state = state
    }
}
