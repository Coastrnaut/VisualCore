// HarmonicArchipelagoPlay — feature R03-G04-01 T-R03G0401-012 (agent C) (FR-R03G0401-008, 009, 011; clarification 3;
// edge cases "Mode and phase wrap", "Stale actions", "Ended level"; data-model.md "Play" and "State transitions";
// contracts/harmonic-archipelago-core.md). One play of a Harmonic Archipelago level: the island settings (each
// island's start mode index and start step at first), the moves spent, the tick of the last accepted action, the
// status and the undo and redo stacks of snapshots (settings, moves spent, status).
//
// An action — `tuneMode`, `tunePhase`, `setMode`, `setPhase`, `undo`, `redo`, `restart`, `commit` — is validated in
// the order of FR-R03G0401-008, and a refused action returns before any change:
// 1. level ended: a tune, set or commit while the status is solved or failed (`levelEnded`, cue none); undo, redo and
//    restart stay allowed;
// 2. stale tick: a tick below the last accepted tick (`staleTick`, cue none); an equal tick is allowed;
// 3. control id: an island index outside the level (`unknownControl`, cue shakeIsland);
// 4. fixed island: a mode tune or set on an island with one mode, or a phase tune or set on an island with one step
//    (`fixedIsland`, cue lockIsland), so each island offers only the controls it has;
// 5. amount: a tune by anything but ±1 (`amount`, cue shakeIsland);
// 6. range: a mode set outside 0 … modes − 1 (`indexOutOfRange`) or a phase set outside 0 … steps − 1
//    (`stepOutOfRange`), cue shakeIsland;
// 7. budget: a tune or set with every move of the budget spent (`budgetExhausted`, cue flashBudget);
// then an undo or redo with an empty stack (`nothingToUndo`, `nothingToRedo`, cue none).
//
// A tune wraps round the island's mode list or phase ring; a tune and a set cost 1 move each (a set to the current
// value too); undo, redo, restart and commit are free. Every accepted action sets the last tick to its own tick.
// Tune, set, restart and commit push the previous snapshot to the undo stack and clear the redo stack; undo and redo
// exchange snapshots between the stacks, so undo restores the previous snapshot from any status, moves spent
// included. A tune or set gives `playing` (from `blocked` too). A commit judges the settings with
// `HarmonicArchipelagoField.judge`, with this precedence: a level marked `certifiedImpossible` fails with
// `.impossible`; else a solving setting is `solved`; else with no move left the level fails with `.noMovesLeft`; else
// it is `blocked` with the judgement's one reason (missed stone, else touched volume, else crossing). The state is
// fingerprinted as the SHA-256 of its canonical JSON (sorted keys) without the last tick. Integers only; no clock, no
// random source.
//
// Additions — feature R03-G04-08 T-R03G0408-010 (agent E) (research D3; clarification 2; contracts/persistence.md):
// the commit judgement is also a static function of the level, the settings and the moves spent
// (`committedStatus(level:settings:movesSpent:)`), which `apply` and the restore check share; a stored state is
// checked by `restoreCheck(level:state:)` and restored by `init?(level:restoring:)` with empty undo and redo stacks;
// `ArchipelagoStatus(canonicalText:)` is the exact inverse of `canonicalText`, so a save can store the status as text.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level failed.
public enum ArchipelagoFailure: String, Sendable, Equatable, Codable {
    /// A commit did not solve and no move remained.
    case noMovesLeft
    /// The level carries an impossibility certificate; any commit fails.
    case impossible
}

/// The status of a play.
public enum ArchipelagoStatus: Sendable, Equatable {
    /// The player may act.
    case playing
    /// A commit solved the level; only undo, redo and restart remain.
    case solved
    /// A commit did not solve while moves remained; play continues (a tune or set returns to `playing`).
    case blocked(ArchipelagoReason)
    /// The level failed; only undo, redo and restart remain.
    case failed(ArchipelagoFailure)
}

/// A normalized player action; `tick` is the input tick it was made on, checked only for monotonicity (the membrane
/// clock is the level's own ticks 0 … 6, never this tick).
public enum HarmonicArchipelagoAction: Sendable, Equatable, Codable {
    /// Tunes island `island`'s mode by `by` places round its allowed list (exactly ±1; wraps); costs 1 move.
    case tuneMode(island: Int, by: Int, tick: Int)
    /// Tunes island `island`'s phase by `by` steps round its ring (exactly ±1; wraps); costs 1 move.
    case tunePhase(island: Int, by: Int, tick: Int)
    /// Sets island `island`'s mode index to `index` (0 … modes − 1; the current index too); costs 1 move.
    case setMode(island: Int, index: Int, tick: Int)
    /// Sets island `island`'s phase step to `step` (0 … steps − 1; the current step too); costs 1 move.
    case setPhase(island: Int, step: Int, tick: Int)
    /// Restores the snapshot before the last accepted tune, set, restart, commit or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start settings with no move spent and `playing`; free, undoable, clears redo.
    case restart(tick: Int)
    /// Judges the settings; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .tuneMode(_, _, let tick), .tunePhase(_, _, let tick), .setMode(_, _, let tick),
             .setPhase(_, _, let tick):
            tick
        case .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick):
            tick
        }
    }

    /// The stable control id of the action: `island.<n>.mode` for a mode tune or set, `island.<n>.phase` for a phase
    /// tune or set (n is the island index as given, unchecked), else `undo`, `redo`, `restart` or `commit`. Exact;
    /// cost O(digits).
    public var controlID: String {
        switch self {
        case .tuneMode(let island, _, _), .setMode(let island, _, _): "island.\(island).mode"
        case .tunePhase(let island, _, _), .setPhase(let island, _, _): "island.\(island).phase"
        case .undo: "undo"
        case .redo: "redo"
        case .restart: "restart"
        case .commit: "commit"
        }
    }
}

/// Why an action was refused (FR-R03G0401-008).
public enum ArchipelagoRejection: String, Sendable, Equatable, Codable {
    /// The island index is not one of the level's islands.
    case unknownControl
    /// The island has no such control: one mode for a mode tune or set, one step for a phase tune or set.
    case fixedIsland
    /// A tune by anything but ±1.
    case amount
    /// A mode set outside 0 … modes − 1.
    case indexOutOfRange
    /// A phase set outside 0 … steps − 1.
    case stepOutOfRange
    /// A tune, set or commit after the level was solved or failed.
    case levelEnded
    /// The tick is below the tick of the last accepted action.
    case staleTick
    /// A tune or set with every move of the budget spent.
    case budgetExhausted
    /// An undo with an empty undo stack.
    case nothingToUndo
    /// A redo with an empty redo stack.
    case nothingToRedo
}

/// The visual cue shown for a refused action (presented by later features).
public enum ArchipelagoCue: String, Sendable, Equatable, Codable {
    /// The island shakes (unknown island, invalid amount, index or step out of range).
    case shakeIsland
    /// The island shows its lock (a fixed control).
    case lockIsland
    /// The move budget flashes (budget exhausted).
    case flashBudget
    /// No cue (level ended, stale tick, nothing to undo or redo).
    case none
}

/// A refused action: the reason and its cue. The play's state is unchanged.
public struct ActionRejected: Error, Sendable, Equatable {
    /// Why the action was refused.
    public let reason: ArchipelagoRejection
    /// The cue for the reason.
    public let cue: ArchipelagoCue

    /// A refusal of the given reason and cue. Exact; cost O(1).
    public init(reason: ArchipelagoRejection, cue: ArchipelagoCue) {
        self.reason = reason
        self.cue = cue
    }
}

/// The state of a play. The fingerprint covers the level, the settings, the moves spent and the status, not
/// `lastTick` (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct HarmonicArchipelagoState: Sendable, Equatable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// One mode index and one phase step per island, in island order (a fixed control stays 0).
    public let settings: ArchipelagoSettings
    /// The moves spent, 0 … the level's budget.
    public let movesSpent: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The status.
    public let status: ArchipelagoStatus

    /// A state of the given values (unchecked; ``HarmonicArchipelagoPlay`` makes only valid ones). Exact; cost O(1).
    public init(levelFingerprint: String, settings: ArchipelagoSettings, movesSpent: Int, lastTick: Int,
                status: ArchipelagoStatus) {
        self.levelFingerprint = levelFingerprint
        self.settings = settings
        self.movesSpent = movesSpent
        self.lastTick = lastTick
        self.status = status
    }

    /// The SHA-256 hex (``StableHash``, 64 lower-case digits) of the canonical JSON (sorted keys, no whitespace) of
    /// the level fingerprint, the mode indices, the phase steps, the moves spent and the status's canonical text;
    /// `lastTick` is excluded. Deterministic on every platform; cost O(islands).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let modes: [Int]
            let steps: [Int]
            let movesSpent: Int
            let status: String
        }
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, modes: settings.modes,
                                       steps: settings.steps, movesSpent: movesSpent, status: status.canonicalText)
        let data: Data = (try? encoder.encode(covered)) ?? Data()
        return StableHash.sha256Hex(Array(data))
    }
}

/// One play of a Harmonic Archipelago level. Deterministic; every action costs O(islands) plus a commit's judgement.
public struct HarmonicArchipelagoPlay: Sendable, Equatable {
    /// What undo and redo restore.
    private struct Snapshot: Sendable, Equatable {
        let settings: ArchipelagoSettings
        let movesSpent: Int
        let status: ArchipelagoStatus
    }

    /// The level being played; never changed by the play.
    public let level: HarmonicArchipelagoLevel
    /// The current state.
    public private(set) var state: HarmonicArchipelagoState
    /// Snapshots before the accepted tunes, sets, restarts, commits and redos, most recent last.
    private var undoStack: [Snapshot] = []
    /// Snapshots the undos left, most recent last.
    private var redoStack: [Snapshot] = []

    /// A play at the level's start: each island's start mode index and start step, no move spent, tick 0,
    /// `playing`. Cost O(islands) plus the level fingerprint.
    public init(level: HarmonicArchipelagoLevel) {
        self.level = level
        self.state = HarmonicArchipelagoState(levelFingerprint: level.fingerprint, settings: Self.start(of: level),
                                              movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// The start settings of `level`: per island its `startMode` index and its `startStep`, in island order. Exact;
    /// cost O(islands).
    public static func start(of level: HarmonicArchipelagoLevel) -> ArchipelagoSettings {
        var modes: [Int] = []
        var steps: [Int] = []
        for island in level.islands {
            modes.append(island.startMode)
            steps.append(island.startStep)
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
    }

    /// The current settings (one mode index and one phase step per island). Exact; cost O(1).
    public var settings: ArchipelagoSettings { state.settings }
    /// The moves spent, 0 … the level's budget. Exact; cost O(1).
    public var movesSpent: Int { state.movesSpent }
    /// The current status. Exact; cost O(1).
    public var status: ArchipelagoStatus { state.status }
    /// The state fingerprint (``HarmonicArchipelagoState/fingerprint``, without the last tick). Deterministic; cost
    /// O(islands).
    public var fingerprint: String { state.fingerprint }

    /// Applies `action` and returns the new status, or refuses it without any change (see the file header for the
    /// validation order and the rules). Deterministic; cost O(islands), plus one judgement for a commit.
    public mutating func apply(_ action: HarmonicArchipelagoAction) -> Result<ArchipelagoStatus, ActionRejected> {
        if let rejection = validate(action) { return .failure(rejection) }
        let tick: Int = action.tick
        switch action {
        case .tuneMode(let island, let by, _):
            let value: Int = Self.wrapped(state.settings.modes[island] + by, count: level.islands[island].modes.count)
            record(moved(island: island, mode: value, step: nil), tick: tick)
        case .tunePhase(let island, let by, _):
            let value: Int = Self.wrapped(state.settings.steps[island] + by, count: level.islands[island].steps)
            record(moved(island: island, mode: nil, step: value), tick: tick)
        case .setMode(let island, let index, _):
            record(moved(island: island, mode: index, step: nil), tick: tick)
        case .setPhase(let island, let step, _):
            record(moved(island: island, mode: nil, step: step), tick: tick)
        case .undo:
            let previous: Snapshot = undoStack.removeLast()
            redoStack.append(current)
            restore(previous, tick: tick)
        case .redo:
            let next: Snapshot = redoStack.removeLast()
            undoStack.append(current)
            restore(next, tick: tick)
        case .restart:
            record(Snapshot(settings: Self.start(of: level), movesSpent: 0, status: .playing), tick: tick)
        case .commit:
            record(Snapshot(settings: state.settings, movesSpent: state.movesSpent, status: committedStatus()),
                   tick: tick)
        }
        return .success(state.status)
    }

    /// The first rule `action` breaks, or nil when it is accepted.
    private func validate(_ action: HarmonicArchipelagoAction) -> ActionRejected? {
        switch action {
        case .tuneMode, .tunePhase, .setMode, .setPhase, .commit:
            if hasEnded { return ActionRejected(reason: .levelEnded, cue: .none) }
        case .undo, .redo, .restart:
            break
        }
        if action.tick < state.lastTick { return ActionRejected(reason: .staleTick, cue: .none) }
        switch action {
        case .tuneMode(let island, let by, _):
            if let refusal = controlCheck(island, phase: false) { return refusal }
            if let refusal = amountCheck(by) { return refusal }
            return budgetCheck()
        case .tunePhase(let island, let by, _):
            if let refusal = controlCheck(island, phase: true) { return refusal }
            if let refusal = amountCheck(by) { return refusal }
            return budgetCheck()
        case .setMode(let island, let index, _):
            if let refusal = controlCheck(island, phase: false) { return refusal }
            if index < 0 || index >= level.islands[island].modes.count {
                return ActionRejected(reason: .indexOutOfRange, cue: .shakeIsland)
            }
            return budgetCheck()
        case .setPhase(let island, let step, _):
            if let refusal = controlCheck(island, phase: true) { return refusal }
            if step < 0 || step >= level.islands[island].steps {
                return ActionRejected(reason: .stepOutOfRange, cue: .shakeIsland)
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

    /// The control refusal of an island's mode (`phase` false) or phase (`phase` true) control: unknown island, then
    /// a fixed control (one mode, or one step); nil for a control the island has.
    private func controlCheck(_ island: Int, phase: Bool) -> ActionRejected? {
        guard island >= 0 && island < level.islands.count else {
            return ActionRejected(reason: .unknownControl, cue: .shakeIsland)
        }
        let count: Int = phase ? level.islands[island].steps : level.islands[island].modes.count
        if count <= 1 { return ActionRejected(reason: .fixedIsland, cue: .lockIsland) }
        return nil
    }

    /// The amount refusal of a tune, or nil for ±1.
    private func amountCheck(_ by: Int) -> ActionRejected? {
        by == 1 || by == -1 ? nil : ActionRejected(reason: .amount, cue: .shakeIsland)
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

    /// The snapshot after one move on `island`: its mode index or phase step replaced (nil keeps it), one more move
    /// spent, `playing`.
    private func moved(island: Int, mode: Int?, step: Int?) -> Snapshot {
        var modes: [Int] = state.settings.modes
        var steps: [Int] = state.settings.steps
        if let mode { modes[island] = mode }
        if let step { steps[island] = step }
        return Snapshot(settings: ArchipelagoSettings(modes: modes, steps: steps), movesSpent: state.movesSpent + 1,
                        status: .playing)
    }

    /// `value` reduced into 0 … count − 1 (a wrap round a list or ring of `count` > 0 entries). Exact; cost O(1).
    static func wrapped(_ value: Int, count: Int) -> Int {
        let raw: Int = value % count
        return raw < 0 ? raw + count : raw
    }

    /// Pushes the current snapshot to undo, clears redo and moves to `next`.
    private mutating func record(_ next: Snapshot, tick: Int) {
        undoStack.append(current)
        redoStack.removeAll()
        restore(next, tick: tick)
    }

    /// Moves to `snapshot` with `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, tick: Int) {
        state = HarmonicArchipelagoState(levelFingerprint: state.levelFingerprint, settings: snapshot.settings,
                                         movesSpent: snapshot.movesSpent, lastTick: tick, status: snapshot.status)
    }

    /// The status a commit of the current settings gives (precedence in the file header).
    private func committedStatus() -> ArchipelagoStatus {
        Self.committedStatus(level: level, settings: state.settings, movesSpent: state.movesSpent)
    }

    /// The status a commit of `settings` with `movesSpent` moves spent gives on `level`: `failed impossible` on a
    /// certified-impossible level, else `solved` when the judgement solves, else `failed noMovesLeft` with every move
    /// of the budget spent, else `blocked` with the judgement's one reason. The one commit rule of the play, shared
    /// by ``apply(_:)`` and ``restoreCheck(level:state:)`` (R03-G04-08). Deterministic; cost one judgement (none on
    /// a certified-impossible level).
    static func committedStatus(level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings,
                                movesSpent: Int) -> ArchipelagoStatus {
        if level.certifiedImpossible { return .failed(.impossible) }
        let judgement: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: settings)
        if judgement.isSolved { return .solved }
        if movesSpent >= level.budget { return .failed(.noMovesLeft) }
        return .blocked(Self.reason(of: judgement))
    }

    /// The one reason of a judgement that does not solve: the judgement's own reason (missed stone, else touched
    /// volume, else crossing, clarification 6). A judgement without a reason (it solves, so a commit never asks)
    /// gives the first stone of bridge 0, so the answer is always a reason. Exact; cost O(1).
    static func reason(of judgement: ArchipelagoJudgement) -> ArchipelagoReason {
        judgement.reason ?? .missedStone(bridge: 0, stone: 0)
    }
}

// MARK: - Canonical text

extension ArchipelagoStatus {
    /// The status's canonical text, covered by the state fingerprint: `playing`, `solved`,
    /// `blocked missedStone <bridge> <stone>`, `blocked touchedVolume <bridge> <volume>`,
    /// `blocked crossing <first> <second>`, `failed noMovesLeft` or `failed impossible`. Text-describable for later
    /// presentation. Exact; cost O(1).
    public var canonicalText: String {
        switch self {
        case .playing:
            return "playing"
        case .solved:
            return "solved"
        case .failed(let failure):
            return "failed " + failure.rawValue
        case .blocked(let reason):
            switch reason {
            case .missedStone(let bridge, let stone): return "blocked missedStone \(bridge) \(stone)"
            case .touchedVolume(let bridge, let volume): return "blocked touchedVolume \(bridge) \(volume)"
            case .crossing(let first, let second): return "blocked crossing \(first) \(second)"
            }
        }
    }
}

// MARK: - Canonical text, inverse (R03-G04-08)

// Feature R03-G04-08 T-R03G0408-010 (agent E) (research D3; data-model.md "Play status text";
// contracts/persistence.md). The save form stores the status as its canonical text; `ArchipelagoStatus(canonicalText:)`
// gives the status whose `canonicalText` is exactly the given string and nil for any other string (an unknown word, a
// missing or extra field, a sign, a leading zero, a non-decimal digit, an integer beyond `Int`, a double or edge
// space).

extension ArchipelagoStatus {
    /// The status whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: `playing`,
    /// `solved`, `failed noMovesLeft`, `failed impossible`, `blocked missedStone <bridge> <stone>`,
    /// `blocked touchedVolume <bridge> <volume>` or `blocked crossing <first> <second>`, integers decimal with no
    /// sign and no leading zero ("0" itself allowed), single spaces, no leading or trailing space. Exact inverse of
    /// ``canonicalText``. Deterministic; cost O(text length).
    public init?(canonicalText: String) {
        let parts: [Substring] = canonicalText.split(separator: " ", omittingEmptySubsequences: false)
        let status: ArchipelagoStatus
        switch parts.count {
        case 1:
            switch parts[0] {
            case "playing": status = .playing
            case "solved": status = .solved
            default: return nil
            }
        case 2:
            guard parts[0] == "failed", let failure = ArchipelagoFailure(rawValue: String(parts[1])) else {
                return nil
            }
            status = .failed(failure)
        case 4:
            guard parts[0] == "blocked",
                  let first = Self.canonicalInteger(parts[2]),
                  let second = Self.canonicalInteger(parts[3]) else { return nil }
            switch parts[1] {
            case "missedStone": status = .blocked(.missedStone(bridge: first, stone: second))
            case "touchedVolume": status = .blocked(.touchedVolume(bridge: first, volume: second))
            case "crossing": status = .blocked(.crossing(first: first, second: second))
            default: return nil
            }
        default:
            return nil
        }
        guard status.canonicalText == canonicalText else { return nil }
        self = status
    }

    /// The integer of `part` when it is a canonical decimal: ASCII digits only, no sign, no leading zero (except
    /// "0" itself) and within `Int`; nil otherwise. Exact; cost O(part length).
    static func canonicalInteger(_ part: Substring) -> Int? {
        CurriculumText.canonicalInteger(part)
    }
}

// MARK: - Restore (R03-G04-08)

// Feature R03-G04-08 T-R03G0408-010 (agent E) (research D3; clarification 2; contracts/persistence.md). A play is
// restored from a stored state only when the state is a valid play of the level: the level fingerprint matches, one
// mode index and one phase step per island, each in 0 … modes − 1 and 0 … steps − 1 (a fixed control at 0),
// 0 ≤ moves spent ≤ budget, the last tick ≥ 0 (each failure: `invalidPlay`); and the status is `playing` or exactly
// the status the play's own commit rule (`committedStatus(level:settings:movesSpent:)`, reused, not copied) gives at
// those settings and moves spent (else `statusMismatch`). The restored play's undo and redo stacks start empty; its
// history before the save is not kept.

/// The verdict of ``HarmonicArchipelagoPlay/restoreCheck(level:state:)`` on a stored state (R03-G04-08 research D3).
public enum ArchipelagoRestoreCheck: Sendable, Equatable {
    /// The state is a valid play of the level; ``HarmonicArchipelagoPlay/init(level:restoring:)`` accepts it.
    case valid
    /// A value is out of range: the level fingerprint differs, the mode or step count is not the island count, a mode
    /// index is outside 0 … modes − 1, a step is outside 0 … steps − 1, the moves spent are outside 0 … budget, or
    /// the last tick is negative.
    case invalidPlay
    /// The values are in range but the status is neither `playing` nor exactly what a commit at those settings and
    /// moves spent gives.
    case statusMismatch
}

extension HarmonicArchipelagoPlay {
    /// Checks whether `state` can be restored as a play of `level`. Range checks first
    /// (``ArchipelagoRestoreCheck/invalidPlay``): the level fingerprint equals `level.fingerprint`; one mode index and
    /// one phase step per island, each in 0 … modes − 1 and 0 … steps − 1 (so a fixed control is at 0);
    /// 0 ≤ moves spent ≤ budget; last tick ≥ 0. Then the status (``ArchipelagoRestoreCheck/statusMismatch``
    /// otherwise): `playing` is always valid; any other status must equal the status the play's own commit rule gives
    /// at those settings and moves spent — `failed impossible` on a certified-impossible level, else `solved` when the
    /// judgement solves, else `failed noMovesLeft` with every move spent, else `blocked` with exactly the judgement's
    /// one reason. Deterministic; cost O(islands) plus the level fingerprint, plus one judgement for a status other
    /// than `playing`.
    public static func restoreCheck(level: HarmonicArchipelagoLevel,
                                    state: HarmonicArchipelagoState) -> ArchipelagoRestoreCheck {
        let islands: [ArchipelagoIsland] = level.islands
        guard state.levelFingerprint == level.fingerprint,
              state.settings.modes.count == islands.count,
              state.settings.steps.count == islands.count,
              state.movesSpent >= 0, state.movesSpent <= level.budget,
              state.lastTick >= 0 else { return .invalidPlay }
        for (index, island) in islands.enumerated() {
            let mode: Int = state.settings.modes[index]
            let step: Int = state.settings.steps[index]
            if mode < 0 || mode >= island.modes.count { return .invalidPlay }
            if step < 0 || step >= island.steps { return .invalidPlay }
        }
        if state.status == .playing { return .valid }
        let committed: ArchipelagoStatus = committedStatus(level: level, settings: state.settings,
                                                           movesSpent: state.movesSpent)
        return state.status == committed ? .valid : .statusMismatch
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``ArchipelagoRestoreCheck/valid``. The state is kept exactly as given, its last tick included, and the undo and
    /// redo stacks start empty (the history before the save is not kept), so an undo or redo right after a restore is
    /// refused, and an action with a tick below `state.lastTick` is refused as a stale tick, as in any play.
    /// Deterministic; cost as ``restoreCheck(level:state:)``.
    public init?(level: HarmonicArchipelagoLevel, restoring state: HarmonicArchipelagoState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.state = state
    }
}
