// MoireObservatoryPlay — feature R03-G22-01 T-R03G2201-009 (agent B) (FR-R03G2201-008, 009, 011; User Stories 2
// and 4; spec §Replay, invalid actions, UI and limits; data-model.md §Play state and §State transitions;
// contracts/moire-observatory-core.md). One play of a Moire Observatory level: the setting (the level's stored dials
// at first), the edits spent, the tick of the last accepted action (none before the first), the outcome and the undo
// and redo lists of (setting, edits) snapshots.
// An action — `setRotation` or `setOffset` of one layer, `undo`, `redo`, `restart`, `commit` — is validated in this
// order (spec §Replay, invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale
// tick (a tick at or below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown layer (the id
// is not the canonical `l<k>` of a layer 0 … n − 1), 4 value out of range (a rotation outside 0 … 7 or an offset
// outside 0 … p − 1 of the named layer; checked before the lock), 5 locked layer, 6 unchanged (the dial already holds
// that value), 7 budget exhausted (an edit with every edit spent; commit, undo, redo and restart are never refused for
// the budget); undo and redo with an empty list are refused as nothing to undo or redo. A refused action changes
// nothing and carries the cue of spec §Replay, invalid actions.
// An accepted edit goes through `MoireObservatorySky.applied`, the one transition rule the puzzle also uses (so play
// and puzzle agree; a rotation edit keeps the offset), spends 1 edit, sets the outcome back to `open` and is recorded
// in `SnapshotHistory` (which clears redo). An edit is never refused for what the sky then shows: the judgement is
// made at commit only. Undo and redo exchange (setting, edits) snapshots and set the outcome to `open`. Restart is
// always accepted while play is open: it records, returns to the start setting with 0 edits and `open` (an undoable
// step, also at the start). Commit judges the setting with `MoireObservatorySky.judge`: solved and impossible end
// play; missing, forbidden or strays is `failedCommit` and leaves the setting, the edits and the history unchanged
// (commit records nothing), so a repeated commit returns the same judgement. Every accepted action sets the last tick
// to its tick. The play is fingerprinted with `CanonicalJSON.fingerprint` without the last tick (as in Phase Garden).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G2201-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Layer ids are `l<k>` (layer k, 0 … n − 1), k decimal with no
/// sign and no leading zero, checked only by ``MoireObservatoryPlay/apply(_:)``.
public enum MoireObservatoryAction: Sendable, Hashable, Codable {
    /// Turns layer `layer` to rotation `value` (0 … 7, an index into the normal ring); costs 1 edit.
    case setRotation(layer: String, value: Int, tick: Int)
    /// Slides layer `layer` to offset `value` (0 … p − 1 of that layer's period); costs 1 edit.
    case setOffset(layer: String, value: Int, tick: Int)
    /// Restores the snapshot before the last accepted edit, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start setting with no edit spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the setting: solved or impossible end play, missing, forbidden or strays leave it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .setRotation(_, _, let tick), .setOffset(_, _, let tick): tick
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
        /// An edit whose layer id is not the canonical `l<k>` of a layer 0 … n − 1 of the level.
        case unknownLayer
        /// An edit whose value lies outside its dial: a rotation outside 0 … 7 or an offset outside 0 … p − 1.
        case valueOutOfRange
        /// An edit of a locked layer.
        case lockedLayer
        /// An edit that sets a dial to the value it already holds.
        case unchanged
        /// An edit with every edit of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The dial shakes (an unknown layer, a value out of range).
        case shakeDial
        /// The dial shows its lock (a locked layer).
        case lockDial
        /// The edit budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, unchanged value, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeDial` for unknownLayer and valueOutOfRange, `lockDial` for lockedLayer,
        /// `flashBudget` for budgetExhausted, `none` otherwise. Exact; cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownLayer, .valueOutOfRange: self = .shakeDial
            case .lockedLayer: self = .lockDial
            case .budgetExhausted: self = .flashBudget
            case .levelEnded, .staleTick, .unchanged, .nothingToUndo, .nothingToRedo: self = .none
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

/// One play of a Moire Observatory level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(n + |id|) and, for a commit, one judgement (at most 144 points of 4 layers).
public struct MoireObservatoryPlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted edit, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (always `missing`, `forbidden` or `strays`, never `solved`
        /// or `impossible`). Play stays open.
        case failedCommit(MoireJudgement)
        /// A commit whose setting lights every target, no forbidden point and at most the allowance of strays; play
        /// has ended.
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

        /// The outcome's canonical text, covered by the play's fingerprint (contract §Texts): `open`, `solved`,
        /// `impossible`, or `failedCommit:` followed by the judgement's ``MoireJudgement/canonicalText``, for example
        /// `failedCommit:missing:5.2` or `failedCommit:strays:3`. Distinct per outcome; exact; cost O(1).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G2201-009): the setting and the edits spent.
    private struct Snapshot: Sendable, Equatable {
        let setting: MoireSetting
        let edits: Int
    }

    /// The level being played; never changed by the play.
    public let level: MoireObservatoryLevel
    /// The dials; at first the level's start setting. Always well formed: one rotation 0 … 7 and one offset
    /// 0 … p − 1 per layer, locked layers as stored.
    public private(set) var setting: MoireSetting
    /// The edits spent, 0 … the level's budget; at first 0.
    public private(set) var edits: Int = 0
    /// The tick of the last accepted action; nil before the first accepted action.
    public private(set) var tick: Int?
    /// The outcome; at first `open`.
    public private(set) var outcome: Outcome = .open
    /// The undo and redo lists of (setting, edits) snapshots (shared `SnapshotHistory`).
    private var history: SnapshotHistory<Snapshot> = SnapshotHistory()
    /// The fingerprint of `level`, computed once.
    private let levelFingerprint: String

    /// A play at the level's start: its start setting, no edit spent, no tick, `open`, empty undo and redo lists.
    /// Cost O(n) plus the level fingerprint.
    public init(level: MoireObservatoryLevel) {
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
    /// level fingerprint (key `levelFingerprint`), the setting's ``MoireSetting/line`` (key `setting`), the edits
    /// spent (key `edits`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the undo and
    /// redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints and undo
    /// restores an earlier fingerprint exactly. Deterministic on every platform; cost O(n).
    public var fingerprint: String {
        struct Covered: Encodable {
            let levelFingerprint: String
            let setting: String
            let edits: Int
            let outcome: String
        }
        let covered: Covered = Covered(levelFingerprint: levelFingerprint, setting: setting.line, edits: edits,
                                       outcome: outcome.canonicalText)
        return CanonicalJSON.fingerprint(covered)
    }

    /// Applies `action` and returns the new outcome, or refuses it without any change, in the validation order of
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownLayer, valueOutOfRange, lockedLayer, unchanged,
    /// budgetExhausted (edits only); then nothingToUndo or nothingToRedo for an undo or redo with an empty list.
    /// Deterministic; cost O(n + |id|), plus one judgement for a commit.
    public mutating func apply(_ action: MoireObservatoryAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .setRotation(let layer, let value, _):
            switch Self.checkEdit(level, setting, layer, .rotation, value) {
            case .success(let next): return spend(next, tick: now)
            case .failure(let rejection): return .failure(rejection)
            }
        case .setOffset(let layer, let value, _):
            switch Self.checkEdit(level, setting, layer, .offset, value) {
            case .success(let next): return spend(next, tick: now)
            case .failure(let rejection): return .failure(rejection)
            }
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
            restore(Snapshot(setting: level.startSetting, edits: 0), outcome: .open, tick: now)
        case .commit:
            restore(current, outcome: Self.committedOutcome(level: level, setting: setting), tick: now)
        }
        return .success(outcome)
    }

    /// The canonical layer index named by `id`, or nil unless it is `l<k>` of a layer 0 … n − 1 of `level`
    /// (``MoireObservatorySky/layer(_:id:)``, checked against the layer count again). Deterministic; cost O(|id|).
    static func layerIndex(_ level: MoireObservatoryLevel, _ id: String) -> Int? {
        guard let layer = MoireObservatorySky.layer(level, id: id), layer >= 0, layer < level.layerCount else {
            return nil
        }
        return layer
    }

    /// Whether `value` lies on `dial` of `layer`: a rotation 0 … 7 or an offset 0 … p − 1 of the layer's period.
    /// Exact; cost O(1).
    static func inRange(_ level: MoireObservatoryLevel, layer: Int, dial: MoireDial, value: Int) -> Bool {
        switch dial {
        case .rotation:
            return value >= 0 && value < MoireObservatoryLevel.rotationCount
        case .offset:
            guard layer >= 0, layer < level.periods.count else { return false }
            return value >= 0 && value < level.periods[layer]
        }
    }

    /// The value `dial` of `layer` holds in `setting`, or nil when the setting has no such entry. Exact; cost O(1).
    static func held(_ setting: MoireSetting, layer: Int, dial: MoireDial) -> Int? {
        let values: [Int] = dial == .rotation ? setting.rotations : setting.offsets
        guard layer >= 0, layer < values.count else { return nil }
        return values[layer]
    }

    /// The setting after setting `dial` of layer `layerID` in `setting` to `value`, or the refusal of the first failed
    /// check in the order unknownLayer, valueOutOfRange, lockedLayer, unchanged. The budget is not checked here.
    /// Deterministic; cost O(|id| + n).
    static func checkEdit(_ level: MoireObservatoryLevel, _ setting: MoireSetting, _ layerID: String,
                          _ dial: MoireDial, _ value: Int) -> Result<MoireSetting, ActionRejected> {
        guard let layer = layerIndex(level, layerID) else {
            return .failure(ActionRejected(reason: .unknownLayer))
        }
        guard inRange(level, layer: layer, dial: dial, value: value) else {
            return .failure(ActionRejected(reason: .valueOutOfRange))
        }
        if level.locked.contains(layer) { return .failure(ActionRejected(reason: .lockedLayer)) }
        if held(setting, layer: layer, dial: dial) == value { return .failure(ActionRejected(reason: .unchanged)) }
        let edit: MoireDialEdit = MoireDialEdit(layer: layer, dial: dial, value: value)
        guard let next = MoireObservatorySky.applied(level, setting, edit) else {
            // `applied` refuses an edit only for an unknown or locked layer, a value outside its dial or an unchanged
            // value, all refused above; kept defensively.
            return .failure(ActionRejected(reason: .unchanged))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `setting`: ``MoireObservatorySky/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, missing, forbidden or strays → `failedCommit` of it. Deterministic; cost one
    /// judgement.
    static func committedOutcome(level: MoireObservatoryLevel, setting: MoireSetting) -> Outcome {
        let judgement: MoireJudgement = MoireObservatorySky.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .missing, .forbidden, .strays: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked edit to `next`: refuses it as budgetExhausted when every edit is spent, otherwise records
    /// the current snapshot, spends 1 edit and opens the outcome.
    private mutating func spend(_ next: MoireSetting, tick now: Int) -> Result<Outcome, ActionRejected> {
        if edits >= level.budget { return .failure(ActionRejected(reason: .budgetExhausted)) }
        history.record(current)
        restore(Snapshot(setting: next, edits: edits + 1), outcome: .open, tick: now)
        return .success(outcome)
    }

    /// The current snapshot.
    private var current: Snapshot {
        Snapshot(setting: setting, edits: edits)
    }

    /// Moves to `snapshot` with `outcome` and `tick` as the last tick.
    private mutating func restore(_ snapshot: Snapshot, outcome: Outcome, tick: Int) {
        setting = snapshot.setting
        edits = snapshot.edits
        self.outcome = outcome
        self.tick = tick
    }
}
