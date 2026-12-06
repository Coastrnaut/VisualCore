// BesselFountainPlay — feature R03-G07-01 T-R03G0701-011 (agent C) (FR-R03G0701-006, 008, 009, 011; User Stories 2
// and 4; clarifications 1, 2 and 3; spec §Invalid action, edge cases "Mode wrap", "Level bounds", "Pump", "Stale
// actions", "After a blocked commit" and "Ended level"; contracts/bessel-fountain-core.md). One play of a Bessel
// Fountain level: every slot's mode and level (the level's start setting at first), the moves spent, the tick of the
// last accepted action, the status and the undo and redo lists of snapshots (setting, moves spent, status).
// An action — `step`, `undo`, `redo`, `restart`, `commit` — is validated in this order (FR-R03G0701-008): level ended
// (a step or commit after solved or failed; undo, redo and restart remain allowed), stale tick (a tick below the last
// accepted tick; an equal tick is allowed), control id (a control other than the action's canonical id), slot (a slot
// outside the basin; both are `unknownControl`), slot kind (a fixed slot, then the mode dial of an amplitude slot),
// direction (other than +1 or −1), budget (a step with every move spent), level limit (a level beyond ±L), pump (a
// level step that raises Σ |level| above P); undo and redo with an empty list are refused as nothing to undo or redo.
// The slot, kind, direction, level-limit and pump rules live in one place, `stepped(_:setting:slot:dial:direction:)`
// (also the puzzle's `apply`); the play only places the budget between direction and level limit. A refused action
// changes nothing and carries the cue of spec §Invalid action. A step costs 1 move; undo, redo, restart and commit are
// free. Every accepted action sets the last tick to its own tick. Step, restart and commit push the previous snapshot
// to the undo list and clear the redo list (`SnapshotHistory`); undo and redo exchange snapshots between the lists (so
// an undone restart returns, and undo from solved or failed works). A step sets the status to `playing`, also when it
// raises the fountain (clarification 1) and when the status was `blocked`; only a commit leaves `playing`, with this
// precedence: a level marked `certifiedImpossible` fails with `.impossible`; else a rising fountain is `solved`; else
// with every move spent the level fails with `.noMovesLeft` (clarification 2); else it is `blocked` with the
// judgement's one reason. The state is fingerprinted with `CanonicalJSON.fingerprint` without the last tick. Integers
// only; no clock, no random source.
// Feature R03-G07-08 T-R03G0708-008 (agent C) (research D3; contracts/persistence.md) adds the save form's pieces at
// the end of the file: `FountainStatus(canonicalText:)`, the exact inverse of `canonicalText`, and the restore check
// `restoreCheck(level:state:)` with the restoring initializer `init?(level:restoring:)` (empty undo and redo lists).
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The dial of a slot that a step turns.
public enum FountainDial: String, Sendable, Codable {
    /// The mode dial: the next or previous mode of a full slot's allowed list, wrapping at both ends.
    case mode
    /// The level dial: the signed amplitude one step up or down, within −L … L and the pump.
    case level
}

/// A normalized player action. `control` is the stable id of the control it came from (see
/// ``controlID(slot:dial:)``); `tick` is the input tick it was made on (0 … Int.max), checked only for monotonicity.
public enum BesselFountainAction: Sendable, Equatable, Codable {
    /// Steps dial `dial` of slot `slot` (0 … slots − 1) by `direction` (+1 or −1); costs 1 move. The canonical control
    /// is `slot.<slot>.mode` or `slot.<slot>.level`.
    case step(slot: Int, dial: FountainDial, direction: Int, control: String, tick: Int)
    /// Restores the snapshot before the last accepted step, restart, commit or redo; free. Control `undo`.
    case undo(control: String, tick: Int)
    /// Restores the snapshot the last undo left; free. Control `redo`.
    case redo(control: String, tick: Int)
    /// Returns every slot to its start mode and level with no move spent; free, one undoable step, clears redo.
    /// Control `restart`.
    case restart(control: String, tick: Int)
    /// Judges the fountain and ends `playing` (solved, blocked or failed); free. Control `commit`.
    case commit(control: String, tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .step(_, _, _, _, let tick): tick
        case .undo(_, let tick), .redo(_, let tick), .restart(_, let tick), .commit(_, let tick): tick
        }
    }

    /// The control id the action carries (not checked here; the play refuses a non-canonical one). Exact; cost O(1).
    public var control: String {
        switch self {
        case .step(_, _, _, let control, _): control
        case .undo(let control, _), .redo(let control, _), .restart(let control, _), .commit(let control, _):
            control
        }
    }

    /// The canonical control id of a step of dial `dial` of slot `slot`: `slot.<slot>.mode` or `slot.<slot>.level`,
    /// the slot in decimal (a negative index with its sign). The other actions' ids are `undo`, `redo`, `restart`
    /// and `commit`. Exact; cost O(digits).
    public static func controlID(slot: Int, dial: FountainDial) -> String {
        "slot.\(slot).\(dial.rawValue)"
    }

    /// The canonical control id of this action: ``controlID(slot:dial:)`` for a step, else the action's name.
    var canonicalControl: String {
        switch self {
        case .step(let slot, let dial, _, _, _): Self.controlID(slot: slot, dial: dial)
        case .undo: "undo"
        case .redo: "redo"
        case .restart: "restart"
        case .commit: "commit"
        }
    }
}

/// Why an action was refused (spec §US2 and §Invalid action; FR-R03G0701-008). An `Error`, so that
/// ``BesselFountainPlay/stepped(_:setting:slot:dial:direction:)`` can return it as a `Result` failure.
public enum FountainRejectReason: String, Error, Sendable, Codable {
    /// A step or commit after the level was solved or failed.
    case levelEnded
    /// The tick is below the tick of the last accepted action.
    case staleTick
    /// The control is not the action's canonical id, or a step names a slot outside the basin (below 0 or at least
    /// the slot count).
    case unknownControl
    /// A step of a fixed slot (either dial).
    case fixedSlot
    /// A step of an amplitude slot's mode dial (its mode is fixed).
    case modeLocked
    /// A step whose direction is neither +1 nor −1.
    case badDirection
    /// A step with every move of the budget spent.
    case budgetExhausted
    /// A level step beyond −L … L (never clamped or wrapped).
    case levelLimit
    /// A level step that would raise Σ |level| over every slot above the pump.
    case pumpOverrun
    /// An undo with an empty undo list.
    case nothingToUndo
    /// A redo with an empty redo list.
    case nothingToRedo
}

/// The visual cue shown for a refused action (spec §Invalid action).
public enum FountainCue: String, Sendable, Codable {
    /// The slot shakes (an unknown control, a direction other than ±1, a level step beyond ±L).
    case shakeSlot
    /// The slot shows its lock (a fixed slot, the mode dial of an amplitude slot).
    case lockSlot
    /// The pump gauge flashes (a level step over the pump).
    case flashPump
    /// The move budget flashes (budget exhausted).
    case flashBudget
    /// No cue (stale tick, level ended, nothing to undo or redo).
    case none

    /// The cue of `reason` (spec §Invalid action): `shakeSlot` for unknownControl, badDirection and levelLimit;
    /// `lockSlot` for fixedSlot and modeLocked; `flashPump` for pumpOverrun; `flashBudget` for budgetExhausted;
    /// `none` otherwise. Exact; cost O(1).
    public init(reason: FountainRejectReason) {
        switch reason {
        case .unknownControl, .badDirection, .levelLimit: self = .shakeSlot
        case .fixedSlot, .modeLocked: self = .lockSlot
        case .pumpOverrun: self = .flashPump
        case .budgetExhausted: self = .flashBudget
        case .levelEnded, .staleTick, .nothingToUndo, .nothingToRedo: self = .none
        }
    }
}

/// A refused action: the reason and its cue. The play's state is unchanged.
public struct ActionRejected: Error, Sendable, Equatable {
    /// Why the action was refused.
    public let reason: FountainRejectReason
    /// The cue for the reason.
    public let cue: FountainCue

    /// A refusal of the given reason and cue. Exact; cost O(1).
    public init(reason: FountainRejectReason, cue: FountainCue) {
        self.reason = reason
        self.cue = cue
    }

    /// A refusal of `reason` with its cue of spec §Invalid action (``FountainCue/init(reason:)``). Exact; cost O(1).
    public init(reason: FountainRejectReason) {
        self.init(reason: reason, cue: FountainCue(reason: reason))
    }
}

/// Why a level failed.
public enum FountainFailure: String, Sendable, Equatable {
    /// A commit did not raise the fountain and no move remained.
    case noMovesLeft
    /// The level carries an impossibility certificate; any commit fails.
    case impossible
}

/// The status of a play.
public enum FountainStatus: Sendable, Equatable {
    /// The player may act; the fountain has not been committed since the last step or restart.
    case playing
    /// A commit raised the fountain; only undo, redo and restart remain.
    case solved
    /// A commit did not raise the fountain, with moves left; the judgement's one reason. The next step returns to
    /// `playing`.
    case blocked(FountainReason)
    /// The level failed; only undo, redo and restart remain.
    case failed(FountainFailure)
}

/// The state of a play. The fingerprint covers the level, the setting, the moves spent and the status, not
/// `lastTick` (input bookkeeping), so undo and redo restore the exact earlier fingerprint at any later tick.
public struct BesselFountainState: Sendable, Equatable {
    /// The fingerprint of the level being played.
    public let levelFingerprint: String
    /// Every slot's mode and level in slot order, fixed slots included.
    public let setting: FountainSetting
    /// The moves spent, 0 … the level's budget.
    public let movesSpent: Int
    /// The tick of the last accepted action (0 at the start).
    public let lastTick: Int
    /// The status.
    public let status: FountainStatus

    /// A state of the given values (unchecked; ``BesselFountainPlay`` makes only valid ones). Exact; cost O(1).
    public init(levelFingerprint: String, setting: FountainSetting, movesSpent: Int, lastTick: Int,
                status: FountainStatus) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.movesSpent = movesSpent
        self.lastTick = lastTick
        self.status = status
    }

    /// `CanonicalJSON.fingerprint` (SHA-256 hex, 64 lower-case digits, of the sorted JSON without whitespace) of the
    /// level fingerprint, every slot's mode and every slot's level in slot order, the moves spent and the status
    /// text; `lastTick` is excluded. Deterministic on every platform; cost O(slots).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let modes: [Int]
            let levels: [Int]
            let movesSpent: Int
            let status: String
        }
        var modes: [Int] = []
        var levels: [Int] = []
        for term in setting.slots {
            modes.append(term.mode)
            levels.append(term.level)
        }
        return CanonicalJSON.fingerprint(Covered(levelFingerprint: levelFingerprint, modes: modes, levels: levels,
                                                 movesSpent: movesSpent, status: status.canonicalText))
    }
}

/// One play of a Bessel Fountain level. Deterministic; every action costs O(slots), plus one judgement for a commit.
public struct BesselFountainPlay: Sendable, Equatable {
    /// What undo and redo restore.
    private struct Snapshot: Sendable, Equatable {
        let setting: FountainSetting
        let movesSpent: Int
        let status: FountainStatus
    }

    /// The level being played; never changed by the play.
    public let level: BesselFountainLevel
    /// The current state.
    public private(set) var state: BesselFountainState
    /// The undo and redo lists of snapshots (shared `SnapshotHistory`): before the accepted steps, restarts, commits
    /// and redos, and those the undos left.
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()

    /// A play at the level's start: its start setting, no move spent, tick 0, `playing`, empty undo and redo lists.
    /// Cost O(slots) plus the level fingerprint.
    public init(level: BesselFountainLevel) {
        self.level = level
        self.state = BesselFountainState(levelFingerprint: level.fingerprint, setting: level.startSetting,
                                         movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// The judgement of the current setting (every ring's height, every crown's height and state, every lid contact,
    /// the pump in use and the one reason), as a commit would see it; available after every step while the status
    /// stays `playing`, and independent of the status, the budget and the tick. Deterministic; cost of one judgement.
    public var judgement: FountainJudgement {
        BesselFountainBasin.judge(level, setting: state.setting)
    }

    /// Applies `action` and returns the new state, or refuses it without any change (see the file header for the
    /// validation order and the rules). Deterministic; cost O(slots), plus one judgement for a commit.
    public mutating func apply(_ action: BesselFountainAction) -> Result<BesselFountainState, ActionRejected> {
        switch action {
        case .step, .commit:
            if hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        case .undo, .redo, .restart:
            break
        }
        if action.tick < state.lastTick { return .failure(ActionRejected(reason: .staleTick)) }
        if action.control != action.canonicalControl { return .failure(ActionRejected(reason: .unknownControl)) }
        let tick: Int = action.tick
        switch action {
        case .step(let slot, let dial, let direction, _, _):
            let result: Result<FountainSetting, FountainRejectReason> = Self.stepped(
                level, setting: state.setting, slot: slot, dial: dial, direction: direction)
            switch result {
            case .failure(let reason):
                switch reason {
                case .unknownControl, .fixedSlot, .modeLocked, .badDirection:
                    return .failure(ActionRejected(reason: reason))
                default:
                    // The budget comes between direction and level limit (FR-R03G0701-008).
                    if state.movesSpent >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
                    return .failure(ActionRejected(reason: reason))
                }
            case .success(let setting):
                if state.movesSpent >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
                record(Snapshot(setting: setting, movesSpent: state.movesSpent + 1, status: .playing), tick: tick)
            }
        case .undo:
            guard let previous = history.undo(from: current) else {
                return .failure(ActionRejected(reason: .nothingToUndo))
            }
            restore(previous, tick: tick)
        case .redo:
            guard let next = history.redo(from: current) else {
                return .failure(ActionRejected(reason: .nothingToRedo))
            }
            restore(next, tick: tick)
        case .restart:
            record(Snapshot(setting: level.startSetting, movesSpent: 0, status: .playing), tick: tick)
        case .commit:
            let status: FountainStatus = Self.committedStatus(level: level, setting: state.setting,
                                                              movesSpent: state.movesSpent)
            record(Snapshot(setting: state.setting, movesSpent: state.movesSpent, status: status), tick: tick)
        }
        return .success(state)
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
        Snapshot(setting: state.setting, movesSpent: state.movesSpent, status: state.status)
    }

    /// Pushes the current snapshot to undo, clears redo and moves to `next`.
    private mutating func record(_ next: Snapshot, tick: Int) {
        history.record(current)
        restore(next, tick: tick)
    }

    /// Moves to `snapshot` with `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, tick: Int) {
        state = BesselFountainState(levelFingerprint: state.levelFingerprint, setting: snapshot.setting,
                                    movesSpent: snapshot.movesSpent, lastTick: tick, status: snapshot.status)
    }

    /// The status a commit of `setting` with `movesSpent` moves spent gives on `level`, by precedence:
    /// `failed(.impossible)` on a certified-impossible level, else `solved` when the judgement rises, else
    /// `failed(.noMovesLeft)` with every move of the budget spent, else `blocked` with the judgement's one reason.
    /// Never `playing`. The one commit rule of the play. Deterministic; cost one judgement (none on a
    /// certified-impossible level).
    public static func committedStatus(level: BesselFountainLevel, setting: FountainSetting,
                                       movesSpent: Int) -> FountainStatus {
        if level.certifiedImpossible { return .failed(.impossible) }
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        if judgement.rises { return .solved }
        if movesSpent >= level.budget { return .failed(.noMovesLeft) }
        // A judgement that does not rise always carries its reason; the first crown's ring is the defensive fallback.
        let fallback: FountainReason = .crownUnmet(ring: level.crowns.first?.ring ?? 0)
        return .blocked(judgement.reason ?? fallback)
    }

    /// The setting after one step of dial `dial` of slot `slot` by `direction` on `level`, or the first rule it
    /// breaks, in the order of FR-R03G0701-008 without the budget (which belongs to the play): `unknownControl` for a
    /// slot outside the basin or a `setting` that does not hold one term per slot (or whose mode is not in the
    /// slot's list); `fixedSlot` for a fixed slot; `modeLocked` for the mode dial of an amplitude slot;
    /// `badDirection` unless `direction` is +1 or −1; `levelLimit` for a level step to |level| > L; `pumpOverrun` for
    /// a level step that raises |level| and takes Σ |level| over every slot (fixed slots included) above the pump.
    /// A mode step moves to the next (+1) or previous (−1) mode of the full slot's allowed list, wrapping at both
    /// ends, and keeps the level (so the pump never refuses it); a level step adds `direction` to the level and keeps
    /// the mode; every other slot is unchanged. The one place for mode wrap, ±L and the pump (the puzzle's `apply`
    /// forwards here). Exact, integers only; cost O(slots + modes).
    public static func stepped(_ level: BesselFountainLevel, setting: FountainSetting, slot: Int, dial: FountainDial,
                               direction: Int) -> Result<FountainSetting, FountainRejectReason> {
        guard slot >= 0 && slot < level.slots.count && setting.slots.count == level.slots.count else {
            return .failure(.unknownControl)
        }
        let kind: SlotKind = level.slots[slot].kind
        switch kind {
        case .fixed:
            return .failure(.fixedSlot)
        case .amplitude:
            if dial == .mode { return .failure(.modeLocked) }
        case .full:
            break
        }
        if direction != 1 && direction != -1 { return .failure(.badDirection) }
        let term: DrumTerm = setting.slots[slot]
        var terms: [DrumTerm] = setting.slots
        switch dial {
        case .mode:
            let modes: [Int] = level.slots[slot].modes
            guard let index = modes.firstIndex(of: term.mode) else { return .failure(.unknownControl) }
            let count: Int = modes.count
            let next: Int = ((index + direction) % count + count) % count
            terms[slot] = DrumTerm(mode: modes[next], level: term.level)
        case .level:
            let raised: Int = term.level + direction
            if abs(raised) > level.limit { return .failure(.levelLimit) }
            if abs(raised) > abs(term.level) {
                var total: Int = 0
                for index in 0..<terms.count where index != slot { total += abs(terms[index].level) }
                total += abs(raised)
                if total > level.pump { return .failure(.pumpOverrun) }
            }
            terms[slot] = DrumTerm(mode: term.mode, level: raised)
        }
        return .success(FountainSetting(slots: terms))
    }
}

// MARK: - Canonical text

extension FountainStatus {
    /// The status's canonical text, covered by the state fingerprint: `playing`, `solved`, `blocked crownUnmet
    /// <ring>`, `blocked lidContact <lid> <ring>`, `failed noMovesLeft` or `failed impossible`. Distinct per status;
    /// exact; cost O(1).
    public var canonicalText: String {
        switch self {
        case .playing: "playing"
        case .solved: "solved"
        case .blocked(.crownUnmet(let ring)): "blocked crownUnmet \(ring)"
        case .blocked(.lidContact(let lid, let ring)): "blocked lidContact \(lid) \(ring)"
        case .failed(let failure): "failed " + failure.rawValue
        }
    }
}

// MARK: - Canonical text, inverse (R03-G07-08)

// Feature R03-G07-08 T-R03G0708-008 (research D3; data-model.md; contracts/persistence.md). The save form stores the
// status as its canonical text; `FountainStatus(canonicalText:)` gives the status whose `canonicalText` is exactly the
// given string and nil for any other string (an unknown word, a missing or extra field, a sign, a leading zero, a
// non-decimal digit, an integer beyond `Int`, a double or edge space). Rings and lids are never negative, so no sign
// is accepted. A `blocked` ring or lid the judge of the level would never give is still parsed here; the restore
// check refuses it as a status mismatch.

extension FountainStatus {
    /// The status whose ``canonicalText`` is exactly `canonicalText`, or nil for any other string: `playing`,
    /// `solved`, `failed noMovesLeft`, `failed impossible`, `blocked crownUnmet <ring>` or
    /// `blocked lidContact <lid> <ring>`, integers decimal with no sign and no leading zero ("0" itself allowed,
    /// ``CurriculumText/canonicalInteger(_:)``), single spaces, no leading or trailing space. Exact inverse of
    /// ``canonicalText``. Deterministic; cost O(text length).
    public init?(canonicalText: String) {
        let parts: [Substring] = canonicalText.split(separator: " ", omittingEmptySubsequences: false)
        let status: FountainStatus
        switch parts.count {
        case 1:
            switch parts[0] {
            case "playing": status = .playing
            case "solved": status = .solved
            default: return nil
            }
        case 2:
            guard parts[0] == "failed", let failure = FountainFailure(rawValue: String(parts[1])) else { return nil }
            status = .failed(failure)
        case 3:
            guard parts[0] == "blocked", parts[1] == "crownUnmet",
                  let ring = CurriculumText.canonicalInteger(parts[2]) else { return nil }
            status = .blocked(.crownUnmet(ring: ring))
        case 4:
            guard parts[0] == "blocked", parts[1] == "lidContact",
                  let lid = CurriculumText.canonicalInteger(parts[2]),
                  let ring = CurriculumText.canonicalInteger(parts[3]) else { return nil }
            status = .blocked(.lidContact(lid: lid, ring: ring))
        default:
            return nil
        }
        guard status.canonicalText == canonicalText else { return nil }
        self = status
    }
}

// MARK: - Restore (R03-G07-08)

// Feature R03-G07-08 T-R03G0708-008 (research D3; spec clarification Q1; contracts/persistence.md). A play is restored
// from a stored state only when the state is a valid play of the level: the level fingerprint matches; one term per
// slot; a fixed slot at its start term; an amplitude slot at its start mode; a full slot's mode in its allowed list;
// every level in −L … L; Σ |level| over every slot ≤ P; 0 ≤ moves spent ≤ budget; the last tick ≥ 0 (each failure:
// `invalidPlay`). This is exactly the set the steps reach: a step never changes a fixed slot or an amplitude mode,
// keeps modes in their lists and levels within ±L, and the pump refuses only raises above P. Then the status is
// `playing` or exactly the status the play's own commit rule (`committedStatus(level:setting:movesSpent:)`, reused,
// not copied) gives at that setting and moves spent (else `statusMismatch`). The restored play's undo and redo lists
// start empty; its history before the save is not kept.

extension BesselFountainPlay {
    /// Checks whether `state` can be restored as a play of `level`. Range checks first
    /// (``PlayRestoreCheck/invalidPlay``), in order: the level fingerprint equals `level.fingerprint`; one term per
    /// slot; for each slot in order, a fixed slot's term equals its start term, an amplitude slot's mode equals its
    /// start mode, a full slot's mode is one of its `modes`, and the level is in −L … L (L = `level.limit`);
    /// Σ |level| over every slot (fixed slots included) ≤ `level.pump`; 0 ≤ moves spent ≤ budget; last tick ≥ 0
    /// (``PlayRestoreCheck/countersInRange(movesSpent:budget:lastTick:)``). Then the status
    /// (``PlayRestoreCheck/statusMismatch`` otherwise): `playing` is always valid; any other status must equal
    /// ``committedStatus(level:setting:movesSpent:)`` at that setting and moves spent. Deterministic; cost
    /// O(slots · modes) plus the level fingerprint, plus one judgement for a status other than `playing`.
    public static func restoreCheck(level: BesselFountainLevel, state: BesselFountainState) -> PlayRestoreCheck {
        let terms: [DrumTerm] = state.setting.slots
        guard state.levelFingerprint == level.fingerprint, terms.count == level.slots.count else {
            return .invalidPlay
        }
        var total: Int = 0
        for (index, slot) in level.slots.enumerated() {
            let term: DrumTerm = terms[index]
            switch slot.kind {
            case .fixed:
                if term != DrumTerm(mode: slot.mode, level: slot.level) { return .invalidPlay }
            case .amplitude:
                if term.mode != slot.mode { return .invalidPlay }
            case .full:
                if !slot.modes.contains(term.mode) { return .invalidPlay }
            }
            // Checked before `abs`, so `abs` never sees `Int.min`.
            guard term.level >= -level.limit && term.level <= level.limit else { return .invalidPlay }
            total += abs(term.level)
        }
        guard total <= level.pump else { return .invalidPlay }
        guard PlayRestoreCheck.countersInRange(movesSpent: state.movesSpent, budget: level.budget,
                                               lastTick: state.lastTick) else { return .invalidPlay }
        return PlayRestoreCheck.status(state.status, playing: .playing) {
            committedStatus(level: level, setting: state.setting, movesSpent: state.movesSpent)
        }
    }

    /// A play restored at the stored `state` of `level`, or nil unless ``restoreCheck(level:state:)`` gives
    /// ``PlayRestoreCheck/valid``. The state is kept exactly as given, its last tick included, and the undo and redo
    /// lists start empty (the history before the save is not kept), so an undo or redo right after a restore is
    /// refused, and an action with a tick below `state.lastTick` is refused as a stale tick, as in any play.
    /// Deterministic; cost as ``restoreCheck(level:state:)``.
    public init?(level: BesselFountainLevel, restoring state: BesselFountainState) {
        guard Self.restoreCheck(level: level, state: state) == .valid else { return nil }
        self.init(level: level)
        self.state = state
    }
}
