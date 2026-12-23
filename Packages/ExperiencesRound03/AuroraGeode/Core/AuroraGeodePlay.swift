// AuroraGeodePlay — feature R03-G23-01 T-R03G2301-012 (agent C) (FR-R03G2301-008, 009, 011; User Stories 2 and 4;
// spec §Replay, invalid actions, UI and limits; data-model.md §Play state and §State transitions;
// contracts/aurora-geode-core.md). One play of an Aurora Geode level: the setting (the level's stored sources at
// first), the edits spent, the tick of the last accepted action (none before the first), the outcome and the undo and
// redo lists of (setting, edits) snapshots.
// An action — `turn` or `step` of one source, `undo`, `redo`, `restart`, `commit` — is validated in this order (spec
// §Replay, invalid actions): 1 level ended (any action once the outcome is solved or impossible), 2 stale tick (a tick
// at or below the last accepted tick; the first action may carry any tick ≥ 0), 3 unknown source (the id is not the
// canonical `s<k>` of a source 0 … n − 1), 4 value out of range (an aim or a step direction outside 0 … 7; checked
// before the lock), 5 locked source, 6 unchanged (a turn to the aim the source already has), 7 outside the crystal (a
// step whose target point is not strictly inside every facet), 8 occupied (a step onto the point of another source),
// 9 budget exhausted (an edit with every edit spent; commit, undo, redo and restart are never refused for the budget);
// undo and redo with an empty list are refused as nothing to undo or redo. A refused action changes nothing and
// carries the cue of spec §Replay, invalid actions.
// An accepted edit goes through `AuroraGeodeCrystal.applied`, the one transition rule the puzzle also uses (so play and
// puzzle agree; a turn keeps the point, a step keeps the aim), spends 1 edit, sets the outcome back to `open` and is
// recorded in `SnapshotHistory` (which clears redo). An edit is never refused for what the aurora then shows: the
// judgement is made at commit only. Undo and redo exchange (setting, edits) snapshots and set the outcome to `open`.
// Restart is always accepted while play is open: it records, returns to the start setting with 0 edits and `open` (an
// undoable step, also at the start). Commit judges the setting with `AuroraGeodeCrystal.judge`: solved and impossible
// end play; dark or stray is `failedCommit` and leaves the setting, the edits and the history unchanged (commit
// records nothing), so a repeated commit returns the same judgement. Every accepted action sets the last tick to its
// tick. The play is fingerprinted with `CanonicalJSON.fingerprint` without the last tick (as in Moire Observatory).
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A normalized player action (FR-R03G2301-008). `tick` is the input tick it was made on, checked only for strict
/// increase (the first action may carry any tick ≥ 0). Source ids are `s<k>` (source k, 0 … n − 1), k decimal with no
/// sign and no leading zero, checked only by ``AuroraGeodePlay/apply(_:)``.
public enum AuroraGeodeAction: Sendable, Hashable, Codable {
    /// Turns source `source` to aim `aim` (a compass index 0 … 7); the point is kept; costs 1 edit.
    case turn(source: String, aim: Int, tick: Int)
    /// Moves source `source` one lattice step along compass direction `direction` (0 … 7) to an interior point no
    /// other source holds; the aim is kept; costs 1 edit.
    case step(source: String, direction: Int, tick: Int)
    /// Restores the snapshot before the last accepted edit, restart or redo; free.
    case undo(tick: Int)
    /// Restores the snapshot the last undo left; free.
    case redo(tick: Int)
    /// Returns to the level's start setting with no edit spent; free, one undoable step, clears redo.
    case restart(tick: Int)
    /// Judges the setting: solved or impossible end play, dark or stray leave it open; free.
    case commit(tick: Int)

    /// The tick the action was made on. Exact; cost O(1).
    public var tick: Int {
        switch self {
        case .turn(_, _, let tick), .step(_, _, let tick): tick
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
        /// An edit whose source id is not the canonical `s<k>` of a source 0 … n − 1 of the level.
        case unknownSource
        /// An edit whose value lies outside its dial: an aim or a step direction outside 0 … 7.
        case valueOutOfRange
        /// An edit of a locked source.
        case lockedSource
        /// A turn to the aim the source already has.
        case unchanged
        /// A step whose target point is not strictly inside the crystal.
        case outsideCrystal
        /// A step onto the point another source holds.
        case occupied
        /// An edit with every edit of the budget spent.
        case budgetExhausted
        /// An undo with an empty undo list.
        case nothingToUndo
        /// A redo with an empty redo list.
        case nothingToRedo
    }

    /// The visual cue shown for a refused action.
    public enum Cue: String, Sendable, Hashable, Codable {
        /// The source shakes (an unknown source, a value out of range).
        case shakeSource
        /// The source shows its lock (a locked source).
        case lockSource
        /// The facet in the way bumps (a step outside the crystal or onto another source).
        case bumpFacet
        /// The edit budget flashes (budget exhausted).
        case flashBudget
        /// No cue (level ended, stale tick, unchanged aim, nothing to undo or redo).
        case none

        /// The cue of `reason`: `shakeSource` for unknownSource and valueOutOfRange, `lockSource` for lockedSource,
        /// `bumpFacet` for outsideCrystal and occupied, `flashBudget` for budgetExhausted, `none` otherwise. Exact;
        /// cost O(1).
        public init(reason: Reason) {
            switch reason {
            case .unknownSource, .valueOutOfRange: self = .shakeSource
            case .lockedSource: self = .lockSource
            case .outsideCrystal, .occupied: self = .bumpFacet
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

/// One play of an Aurora Geode level (see the file header for the validation order and the rules).
/// Deterministic; every action costs O(n + |id|) and, for a step, one interior test against at most 8 facets, and for
/// a commit one judgement (at most 12 bands against at most 8 facets).
public struct AuroraGeodePlay: Sendable, Equatable {
    /// The outcome of a play.
    public enum Outcome: Sendable, Hashable {
        /// The player may act; no commit since the last accepted edit, undo, redo or restart.
        case open
        /// The last commit did not solve; its judgement (always `dark` or `stray`, never `solved` or `impossible`).
        /// Play stays open.
        case failedCommit(AuroraGeodeJudgement)
        /// A commit whose aurora matches every facet's target; play has ended.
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
        /// `impossible`, or `failedCommit:` followed by the judgement's ``AuroraGeodeJudgement/canonicalText``, for
        /// example `failedCommit:dark:4.1` or `failedCommit:stray:6.2`. Distinct per outcome; exact; cost O(1).
        public var canonicalText: String {
            switch self {
            case .open: "open"
            case .failedCommit(let judgement): "failedCommit:" + judgement.canonicalText
            case .solved: "solved"
            case .impossible: "impossible"
            }
        }
    }

    /// What undo and redo restore (FR-R03G2301-009): the setting and the edits spent.
    private struct Snapshot: Sendable, Equatable {
        let setting: AuroraGeodeSetting
        let edits: Int
    }

    /// The level being played; never changed by the play.
    public let level: AuroraGeodeLevel
    /// The sources; at first the level's start setting. Always well formed: one source per level source, aims 0 … 7,
    /// points strictly inside the crystal and pairwise distinct, locked sources as stored.
    public private(set) var setting: AuroraGeodeSetting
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
    public init(level: AuroraGeodeLevel) {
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
    /// level fingerprint (key `levelFingerprint`), the setting's ``AuroraGeodeSetting/line`` (key `setting`), the
    /// edits spent (key `edits`) and the outcome's ``Outcome/canonicalText`` (key `outcome`); the last tick and the
    /// undo and redo lists are excluded, so the same accepted actions on different ticks give the same fingerprints
    /// and undo restores an earlier fingerprint exactly. Deterministic on every platform; cost O(n).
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
    /// spec §Replay, invalid actions: levelEnded, staleTick, unknownSource, valueOutOfRange, lockedSource, unchanged,
    /// outsideCrystal, occupied, budgetExhausted (edits only); then nothingToUndo or nothingToRedo for an undo or
    /// redo with an empty list. Deterministic; cost O(n + |id|), plus one judgement for a commit.
    public mutating func apply(_ action: AuroraGeodeAction) -> Result<Outcome, ActionRejected> {
        if outcome.hasEnded { return .failure(ActionRejected(reason: .levelEnded)) }
        if action.tick < 0 { return .failure(ActionRejected(reason: .staleTick)) }
        if let last = tick, action.tick <= last { return .failure(ActionRejected(reason: .staleTick)) }
        let now: Int = action.tick
        switch action {
        case .turn(let source, let aim, _):
            switch Self.checkEdit(level, setting, source, .turn, aim) {
            case .success(let next): return spend(next, tick: now)
            case .failure(let rejection): return .failure(rejection)
            }
        case .step(let source, let direction, _):
            switch Self.checkEdit(level, setting, source, .step, direction) {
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

    /// The canonical source index named by `id`, or nil unless it is `s<k>` of a source 0 … n − 1 of `level`
    /// (``AuroraGeodeCrystal/source(_:id:)``, checked against the source count again). Deterministic; cost O(|id|).
    static func sourceIndex(_ level: AuroraGeodeLevel, _ id: String) -> Int? {
        guard let source = AuroraGeodeCrystal.source(level, id: id), source >= 0, source < level.sourceCount else {
            return nil
        }
        return source
    }

    /// The source `source` of `setting`, or nil when the setting has no such entry. Exact; cost O(1).
    static func held(_ setting: AuroraGeodeSetting, source: Int) -> AuroraGeodeSource? {
        guard source >= 0, source < setting.sources.count else { return nil }
        return setting.sources[source]
    }

    /// The point one step along compass `direction` (0 … 7) from (`x`, `y`), or nil for a direction outside
    /// 0 … 7 or a coordinate that would overflow. Exact; cost O(1).
    static func stepped(x: Int, y: Int, direction: Int) -> (x: Int, y: Int)? {
        let compass: [(dx: Int, dy: Int)] = AuroraGeodeCrystal.compass
        guard direction >= 0, direction < compass.count else { return nil }
        let (nx, xOverflow): (Int, Bool) = x.addingReportingOverflow(compass[direction].dx)
        let (ny, yOverflow): (Int, Bool) = y.addingReportingOverflow(compass[direction].dy)
        if xOverflow || yOverflow { return nil }
        return (nx, ny)
    }

    /// The setting after the edit of `kind` with `value` (a turn's new aim or a step's compass direction) of source
    /// `sourceID` in `setting`, or the refusal of the first failed check in the order unknownSource, valueOutOfRange,
    /// lockedSource, unchanged (turns), outsideCrystal, occupied (steps). The budget is not checked here.
    /// Deterministic; cost O(|id| + n) plus one interior test.
    static func checkEdit(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, _ sourceID: String,
                          _ kind: AuroraGeodeEditKind, _ value: Int) -> Result<AuroraGeodeSetting, ActionRejected> {
        guard let source = sourceIndex(level, sourceID) else {
            return .failure(ActionRejected(reason: .unknownSource))
        }
        guard value >= 0, value < AuroraGeodeLevel.compassCount else {
            return .failure(ActionRejected(reason: .valueOutOfRange))
        }
        if level.locked.contains(source) { return .failure(ActionRejected(reason: .lockedSource)) }
        guard let current = held(setting, source: source) else {
            // A well-formed setting holds every source of the level; kept defensively.
            return .failure(ActionRejected(reason: .unknownSource))
        }
        switch kind {
        case .turn:
            if current.aim == value { return .failure(ActionRejected(reason: .unchanged)) }
        case .step:
            guard let target = stepped(x: current.x, y: current.y, direction: value),
                  AuroraGeodeCrystal.isInterior(level, x: target.x, y: target.y) else {
                return .failure(ActionRejected(reason: .outsideCrystal))
            }
            for index in 0..<setting.sources.count where index != source {
                let other: AuroraGeodeSource = setting.sources[index]
                if other.x == target.x && other.y == target.y {
                    return .failure(ActionRejected(reason: .occupied))
                }
            }
        }
        let edit: AuroraGeodeEdit = AuroraGeodeEdit(source: source, kind: kind, direction: value)
        guard let next = AuroraGeodeCrystal.applied(level, setting, edit) else {
            // `applied` refuses an edit only for an unknown or locked source, a value outside 0 … 7, a turn to the
            // current aim or a step to a point outside the crystal or held by another source, all refused above;
            // kept defensively.
            let reason: ActionRejected.Reason = kind == .turn ? .unchanged : .outsideCrystal
            return .failure(ActionRejected(reason: reason))
        }
        return .success(next)
    }

    /// The outcome a commit gives at `setting`: ``AuroraGeodeCrystal/judge(_:_:)`` mapped as solved → `solved`,
    /// impossible → `impossible`, dark or stray → `failedCommit` of it. Deterministic; cost one judgement.
    static func committedOutcome(level: AuroraGeodeLevel, setting: AuroraGeodeSetting) -> Outcome {
        let judgement: AuroraGeodeJudgement = AuroraGeodeCrystal.judge(level, setting)
        switch judgement {
        case .solved: return .solved
        case .impossible: return .impossible
        case .dark, .stray: return .failedCommit(judgement)
        }
    }

    /// Accepts a checked edit to `next`: refuses it as budgetExhausted when every edit is spent, otherwise records
    /// the current snapshot, spends 1 edit and opens the outcome.
    private mutating func spend(_ next: AuroraGeodeSetting, tick now: Int) -> Result<Outcome, ActionRejected> {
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
