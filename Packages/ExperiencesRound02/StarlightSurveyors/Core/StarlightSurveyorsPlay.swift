// StarlightSurveyorsPlay — feature 541 (R02-G25-01) T-R02G2501-004 (agent B) (FR-R02G2501-005 … 008, 011, 014;
// SC-R02G2501-001, 002, 004; clarifications Q3, Q4; research R9 … R11). One play of a Starlight Surveyors level: the
// life stage, the observatory's pose (gimbals x, y, z in 5° steps and the zoom in quarters; the level's start at
// first), the locked poses (one per locked checkpoint, in lock order), the actions spent, the alignment report
// (recomputed after every action), the failure, the append-only records and the undo and redo stacks. An action —
// `turn(axis, step)`, `zoom(step)`, `lock`, `unlock` — is validated in this order: stage (not playing), previous
// fingerprint, action (turn of an axis not turnable ("axis") or of y beyond ±17 ("range"); zoom past either end of the
// list ("zoom"); lock with every checkpoint locked ("lock"); unlock with none locked ("unlock")), budget (turn or zoom
// with no action left; `lock`, `unlock` and `commit` never check the budget); it is refused without any change, or
// applied and recorded. Turn and zoom spend one action each; lock and unlock spend nothing. `commit` is checked by
// stage and fingerprint only, spends nothing and ends the level: won when the report wins, else failed with the
// judge's first failure. Every accepted action and commit can be undone and redone exactly (snapshots, actions spent
// included); a new action clears the redo stack. Undo and redo work in playing; undo also from failed (playing with
// the pose and locks before the commit); a redo after it commits again to the same failure; a won level is final;
// nothing but resume is accepted while paused. The events begin, dismissTutorial, pause, resume and showResult are
// recorded with their own kinds. Each record carries the schema, the level seed, its 0-based position, the kind, the
// action and the play fingerprints (research R11) before and after; a trace replays to the same records, fingerprints
// and outcome ("a replayed chain must start at the initial fingerprint and link every next to the following
// previous"). Integers only; no clock, no random source. Modelled on `CrystalQuarryPlay` (feature 531).
import Foundation
import VisualCoreMath

/// An action of the player: a turn, a zoom, a lock, an unlock or the commit (spends nothing, ends the level).
public enum StarlightSurveyorsAction: Sendable, Hashable, Codable {
    /// Turns a turnable gimbal one 5° step (x and z wrap modulo 72; y stays inside ±17); spends one action.
    case turn(StarlightSurveyorsAxis, StarlightSurveyorsStep)
    /// Moves the zoom to the neighbouring listed setting; spends one action.
    case zoom(StarlightSurveyorsStep)
    /// Records the current pose as the next checkpoint's pose; spends nothing.
    case lock
    /// Removes the last lock; spends nothing, refunds nothing.
    case unlock
    /// Commits the locked checkpoints and ends the level won or failed; spends nothing.
    case commit
}

/// The life stage of a play.
public enum StarlightSurveyorsStage: String, Sendable, Codable, CaseIterable {
    /// The level is loading; `begin` starts it.
    case loading
    /// The tutorial is shown; `dismissTutorial` starts play.
    case tutorial
    /// Actions, the commit, undo and redo are accepted.
    case playing
    /// Play is paused; only `resume` is accepted.
    case paused
    /// The commit won; `showResult` shows the result. Final: undo is refused.
    case won
    /// The commit failed; undo returns to playing before the commit, `showResult` shows the result.
    case failed
    /// The result is shown; the play is over.
    case result
}

/// An event that moves a play between life stages.
public enum StarlightSurveyorsEvent: Sendable, Equatable {
    /// `loading` → `tutorial` (when the level asks for one) or `playing`.
    case begin
    /// `tutorial` → `playing`.
    case dismissTutorial
    /// `playing` → `paused`.
    case pause
    /// `paused` → `playing`.
    case resume
    /// `won` or `failed` → `result`.
    case showResult
}

/// The append-only record of one accepted action or event.
public struct StarlightSurveyorsRecord: Sendable, Equatable, Codable {
    /// The kind of an accepted action or event.
    public enum Kind: String, Sendable, Codable, CaseIterable {
        /// A gimbal turned.
        case turn
        /// The zoom changed.
        case zoom
        /// A checkpoint locked.
        case lock
        /// The last lock removed.
        case unlock
        /// The commit that ended the level.
        case commit
        /// An undo of the latest action or commit.
        case undo
        /// A redo of the latest undone action or commit.
        case redo
        /// The `begin` event.
        case begin
        /// The `dismissTutorial` event.
        case dismissTutorial
        /// The `pause` event.
        case pause
        /// The `resume` event.
        case resume
        /// The `showResult` event.
        case showResult
    }

    /// The record schema (``StarlightSurveyorsPlay/schema``).
    public let schema: Int
    /// The level's seed.
    public let levelSeed: UInt64
    /// The record's 0-based position in the trace.
    public let index: Int
    /// The kind of action or event.
    public let kind: Kind
    /// The action applied; nil for an undo, a redo or an event.
    public let action: StarlightSurveyorsAction?
    /// The play fingerprint before the action or event.
    public let previous: String
    /// The play fingerprint after the action or event (and its stage change).
    public let next: String

    /// A record of the given values (used by the play, by stored traces and by tests that tamper with a trace).
    public init(schema: Int, levelSeed: UInt64, index: Int, kind: Kind, action: StarlightSurveyorsAction?,
                previous: String, next: String) {
        self.schema = schema
        self.levelSeed = levelSeed
        self.index = index
        self.kind = kind
        self.action = action
        self.previous = previous
        self.next = next
    }
}

/// One play of a Starlight Surveyors level.
public struct StarlightSurveyorsPlay: Sendable, Equatable {
    /// The play and record schema.
    public static var schema: Int { 1 }

    /// The lowest and highest step of the middle gimbal y (±85°); y never wraps.
    static let yRange: ClosedRange<Int> = -17...17

    /// The number of steps in a full turn of the gimbals x and z (5° each).
    static let stepsPerTurn: Int = 72

    /// A restorable moment of the play, held by the undo and redo stacks.
    struct Snapshot: Sendable, Equatable {
        /// The life stage.
        let stage: StarlightSurveyorsStage
        /// The pose.
        let pose: StarlightSurveyorsPose
        /// The locked poses, in lock order.
        let locks: [StarlightSurveyorsPose]
        /// The actions spent.
        let actionsSpent: Int
        /// The report.
        let report: StarlightSurveyorsReport
        /// The failure, or nil.
        let failure: StarlightSurveyorsFailure?
    }

    /// The level played.
    public let level: StarlightSurveyorsLevel
    /// The life stage.
    public private(set) var stage: StarlightSurveyorsStage
    /// The observatory's pose: the level's start at first.
    public private(set) var pose: StarlightSurveyorsPose
    /// The locked poses, one per locked checkpoint, in lock order (none at first).
    public private(set) var locks: [StarlightSurveyorsPose]
    /// The turns and zooms accepted (restored by undo and redo); nothing else spends and nothing refunds.
    public private(set) var actionsSpent: Int
    /// The alignment report of ``pose`` and ``locks`` in the level, recomputed after every action.
    public private(set) var report: StarlightSurveyorsReport
    /// Why the commit failed, or nil (nil before the commit and after a winning one).
    public private(set) var failure: StarlightSurveyorsFailure?
    /// The append-only records of every accepted action and event.
    public private(set) var records: [StarlightSurveyorsRecord]
    /// Moments that undo can restore, latest last.
    private(set) var undoStack: [Snapshot]
    /// Moments that redo can restore, latest last.
    private(set) var redoStack: [Snapshot]

    /// A play of `level` in stage `loading`: the level's start pose, no locks, no action spent, no failure.
    public init(level: StarlightSurveyorsLevel) {
        self.level = level
        stage = .loading
        pose = level.start
        locks = []
        actionsSpent = 0
        report = StarlightSurveyorsSky.report(level, pose: level.start, locks: [])
        failure = nil
        records = []
        undoStack = []
        redoStack = []
    }

    /// The actions left in the budget.
    public var actionsLeft: Int { level.budget - actionsSpent }

    /// Whether ``undo()`` would be accepted.
    public var canUndo: Bool { (stage == .playing || stage == .failed) && !undoStack.isEmpty }

    /// Whether ``redo()`` would be accepted.
    public var canRedo: Bool { stage == .playing && !redoStack.isEmpty }

    /// The SHA-256 hex (``StableHash``) of the canonical JSON with sorted keys and no whitespace (research R11):
    /// `{"actions":<spent>,"failure":"<f>","level":"<level fingerprint>","locks":[[x,y,z,q],…],"pose":[x,y,z,q],
    /// "schema":1,"stage":"<stage>"}`, locks in lock order, where the failure is `"none"`,
    /// `"depth <k> <star> <depth> <near>"`, `"edge <k> <star> <edge> <overshoot numerator> <overshoot denominator>"`,
    /// `"aperture <k> <star> <lens> <N> <(d·r)²>"`, `"glare <k> <star> <lens> <N> <(d·r)²>"` or
    /// `"unfinished <k> <n>"` (0-based numbers; the edge as `right`, `left`, `top` or `bottom`).
    public var fingerprint: String {
        var lockParts: [String] = []
        for lock in locks { lockParts.append(Self.poseText(lock)) }
        let text: String = "{\"actions\":" + String(actionsSpent) + ",\"failure\":\""
            + Self.failureText(failure, level: level, locks: locks, report: report) + "\",\"level\":\""
            + level.fingerprint + "\",\"locks\":[" + lockParts.joined(separator: ",") + "],\"pose\":"
            + Self.poseText(pose) + ",\"schema\":" + String(Self.schema) + ",\"stage\":\"" + stage.rawValue + "\"}"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// "[x,y,z,q]".
    static func poseText(_ pose: StarlightSurveyorsPose) -> String {
        "[" + words([pose.x, pose.y, pose.z, pose.zoom], separator: ",") + "]"
    }

    /// The values joined by `separator` ("<a> <b> …" by default).
    static func words(_ values: [Int], separator: String = " ") -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: separator)
    }

    /// The N and (d·r)² of star `star` against lens `lens` at checkpoint `checkpoint`: taken from the report's
    /// checkpoint reports (the pair, then the glare entries), or recomputed at the locked pose when the report does
    /// not hold them; (0, 0) when neither is possible.
    static func measures(checkpoint: Int, star: Int, lens: Int, level: StarlightSurveyorsLevel,
                         locks: [StarlightSurveyorsPose], report: StarlightSurveyorsReport) -> (n: Int, limit: Int) {
        var candidates: [StarlightSurveyorsCheckpointReport] = []
        for item in report.checkpoints where item.checkpoint == checkpoint { candidates.append(item) }
        if candidates.isEmpty && checkpoint >= 0 && checkpoint < locks.count
            && checkpoint < level.checkpoints.count {
            candidates.append(StarlightSurveyorsSky.checkpointReport(level, checkpoint: checkpoint,
                                                                     pose: locks[checkpoint], locked: true))
        }
        for item in candidates {
            for pair in item.pairs where pair.star == star && pair.lens == lens { return (pair.n, pair.limit) }
            for glare in item.glare where glare.star == star && glare.lens == lens { return (glare.n, glare.limit) }
        }
        return (0, 0)
    }

    /// The canonical text of a failure (see ``fingerprint``); N and (d·r)² come from
    /// ``measures(checkpoint:star:lens:level:locks:report:)``.
    static func failureText(_ failure: StarlightSurveyorsFailure?, level: StarlightSurveyorsLevel,
                            locks: [StarlightSurveyorsPose], report: StarlightSurveyorsReport) -> String {
        switch failure {
        case nil:
            return "none"
        case .depth(let checkpoint, let star, let depth, let near):
            return "depth " + words([checkpoint, star, depth, near])
        case .edge(let checkpoint, let star, let edge, let overshoot):
            return "edge " + words([checkpoint, star]) + " " + edge.rawValue + " "
                + words([overshoot.numerator, overshoot.denominator])
        case .aperture(let checkpoint, let star, let lens, _, _):
            let values: (n: Int, limit: Int) = measures(checkpoint: checkpoint, star: star, lens: lens, level: level,
                                                        locks: locks, report: report)
            return "aperture " + words([checkpoint, star, lens, values.n, values.limit])
        case .glare(let checkpoint, let star, let lens, _, _):
            let values: (n: Int, limit: Int) = measures(checkpoint: checkpoint, star: star, lens: lens, level: level,
                                                        locks: locks, report: report)
            return "glare " + words([checkpoint, star, lens, values.n, values.limit])
        case .unfinished(let checkpoint, _, let total):
            return "unfinished " + words([checkpoint, total])
        }
    }

    /// Moves between life stages: `loading` --begin--> `tutorial` (when the level asks for one) or `playing`;
    /// `tutorial` --dismissTutorial--> `playing`; `playing` --pause--> `paused` --resume--> `playing`; `won` or
    /// `failed` --showResult--> `result`. Every accepted event is recorded with its own kind.
    ///
    /// - Throws: `.stage` for any other event in a stage; the play is then unchanged.
    public mutating func handle(_ event: StarlightSurveyorsEvent) throws(StarlightSurveyorsError) {
        let before: String = fingerprint
        let kind: StarlightSurveyorsRecord.Kind
        switch (stage, event) {
        case (.loading, .begin):
            stage = level.tutorial ? .tutorial : .playing
            kind = .begin
        case (.tutorial, .dismissTutorial):
            stage = .playing
            kind = .dismissTutorial
        case (.playing, .pause):
            stage = .paused
            kind = .pause
        case (.paused, .resume):
            stage = .playing
            kind = .resume
        case (.won, .showResult), (.failed, .showResult):
            stage = .result
            kind = .showResult
        default:
            throw .stage
        }
        append(kind: kind, action: nil, previous: before)
    }

    /// The record kind of `action`.
    static func kind(of action: StarlightSurveyorsAction) -> StarlightSurveyorsRecord.Kind {
        switch action {
        case .turn: .turn
        case .zoom: .zoom
        case .lock: .lock
        case .unlock: .unlock
        case .commit: .commit
        }
    }

    /// Whether `action` spends one action of the budget (turn and zoom only).
    static func spends(_ action: StarlightSurveyorsAction) -> Bool {
        switch action {
        case .turn, .zoom: true
        case .lock, .unlock, .commit: false
        }
    }

    /// The pose and locks after `action` from `pose` and `locks` in `level`, ignoring stage and budget. A turn moves
    /// one gimbal one step (x and z modulo 72); a zoom moves to the neighbouring listed setting; a lock appends the
    /// pose (the same pose may be locked for consecutive checkpoints); an unlock drops the last lock.
    ///
    /// - Throws: `.action("axis")` for a turn of an axis the level does not let turn; `.action("range")` for a turn
    ///   of y beyond ±17; `.action("zoom")` for a zoom past either end of the level's list (or from a setting not in
    ///   it); `.action("lock")` for a lock with every checkpoint locked; `.action("unlock")` for an unlock with none
    ///   locked; `.action("commit")` for the commit, which changes neither pose nor locks.
    static func changed(_ level: StarlightSurveyorsLevel, pose: StarlightSurveyorsPose,
                        locks: [StarlightSurveyorsPose], by action: StarlightSurveyorsAction)
        throws(StarlightSurveyorsError) -> (pose: StarlightSurveyorsPose, locks: [StarlightSurveyorsPose]) {
        switch action {
        case .turn(let axis, let step):
            guard level.turnable.contains(axis) else { throw .action("axis") }
            switch axis {
            case .x:
                let x: Int = ((pose.x + step.rawValue) % stepsPerTurn + stepsPerTurn) % stepsPerTurn
                return (StarlightSurveyorsPose(x: x, y: pose.y, z: pose.z, zoom: pose.zoom), locks)
            case .y:
                let y: Int = pose.y + step.rawValue
                guard yRange.contains(y) else { throw .action("range") }
                return (StarlightSurveyorsPose(x: pose.x, y: y, z: pose.z, zoom: pose.zoom), locks)
            case .z:
                let z: Int = ((pose.z + step.rawValue) % stepsPerTurn + stepsPerTurn) % stepsPerTurn
                return (StarlightSurveyorsPose(x: pose.x, y: pose.y, z: z, zoom: pose.zoom), locks)
            }
        case .zoom(let step):
            guard let index = level.zooms.firstIndex(of: pose.zoom) else { throw .action("zoom") }
            let next: Int = index + step.rawValue
            guard next >= 0 && next < level.zooms.count else { throw .action("zoom") }
            return (StarlightSurveyorsPose(x: pose.x, y: pose.y, z: pose.z, zoom: level.zooms[next]), locks)
        case .lock:
            guard locks.count < level.checkpoints.count else { throw .action("lock") }
            var more: [StarlightSurveyorsPose] = locks
            more.append(pose)
            return (pose, more)
        case .unlock:
            guard !locks.isEmpty else { throw .action("unlock") }
            return (pose, Array(locks.dropLast()))
        case .commit:
            throw .action("commit")
        }
    }

    /// Applies an action that names the current fingerprint as its previous one. A turn or zoom changes the pose and
    /// spends one action; a lock or unlock changes the locks and spends nothing; the report is recomputed. The commit
    /// spends nothing and ends the level: `won` when the report wins, else `failed` with the judge's first failure.
    /// The action is recorded and the redo stack cleared.
    ///
    /// - Throws: `.stage` outside `playing`; `.stale` when `previous` is not ``fingerprint``; `.action(name)` for an
    ///   action the rules refuse (see ``changed(_:pose:locks:by:)``); `.budget` for a turn or zoom with no action left
    ///   (lock, unlock and the commit are still allowed). A refused action spends nothing, records nothing and leaves
    ///   the play unchanged.
    public mutating func apply(_ action: StarlightSurveyorsAction,
                               expecting previous: String) throws(StarlightSurveyorsError) {
        guard stage == .playing else { throw .stage }
        let before: String = fingerprint
        guard previous == before else { throw .stale }
        switch action {
        case .turn, .zoom, .lock, .unlock:
            let next: (pose: StarlightSurveyorsPose, locks: [StarlightSurveyorsPose]) =
                try Self.changed(level, pose: pose, locks: locks, by: action)
            let spent: Int = Self.spends(action) ? 1 : 0
            guard actionsSpent + spent <= level.budget else { throw .budget }
            undoStack.append(moment)
            pose = next.pose
            locks = next.locks
            actionsSpent += spent
            report = StarlightSurveyorsSky.report(level, pose: pose, locks: locks)
        case .commit:
            undoStack.append(moment)
            if let refused = report.failure {
                stage = .failed
                failure = refused
            } else {
                stage = .won
            }
        }
        redoStack.removeAll()
        append(kind: Self.kind(of: action), action: action, previous: before)
    }

    /// Restores the moment before the latest action or commit (pose, locks, actions spent, report, failure) and
    /// records the undo; from `failed` the play returns to `playing` with the pose and locks before the commit.
    ///
    /// - Throws: `.stage` outside `playing` and `failed` (a won level is final; nothing is undone while paused);
    ///   `.action("undo")` when nothing can be undone. A refused undo leaves the play unchanged.
    public mutating func undo() throws(StarlightSurveyorsError) {
        guard stage == .playing || stage == .failed else { throw .stage }
        guard let earlier = undoStack.last else { throw .action("undo") }
        let before: String = fingerprint
        redoStack.append(moment)
        undoStack.removeLast()
        restore(earlier)
        append(kind: .undo, action: nil, previous: before)
    }

    /// Restores the moment of the latest undone action or commit and records the redo (a redone commit ends the
    /// level again with the same outcome).
    ///
    /// - Throws: `.stage` outside `playing`; `.action("redo")` when nothing was undone. A refused redo leaves the play
    ///   unchanged.
    public mutating func redo() throws(StarlightSurveyorsError) {
        guard stage == .playing else { throw .stage }
        guard let later = redoStack.last else { throw .action("redo") }
        let before: String = fingerprint
        undoStack.append(moment)
        redoStack.removeLast()
        restore(later)
        append(kind: .redo, action: nil, previous: before)
    }

    /// Replays a record trace on a new play of `level` (stage `loading`): each record by kind (an event, an action or
    /// the commit with the record's previous fingerprint, an undo or a redo). The chain must start at the initial
    /// fingerprint and link every next to the following previous, and every produced record must equal the given
    /// one, so the trace reproduces every fingerprint and the outcome.
    ///
    /// - Throws: `.malformed("schema <i>")`, `.malformed("seed <i>")` or `.malformed("index <i>")` when record `i` has
    ///   another schema, level seed or position; `.malformed("chain <i>")` when record `i`'s previous fingerprint is
    ///   not the replayed play's (a trace of another level breaks the chain at record 0); `.malformed("record <i>")`
    ///   when record `i` lacks its action, names an action of another kind, carries an action it should not or is not
    ///   reproduced; any refusal of the replayed action.
    public static func replay(level: StarlightSurveyorsLevel,
                              records: [StarlightSurveyorsRecord]) throws(StarlightSurveyorsError)
        -> StarlightSurveyorsPlay {
        var play = StarlightSurveyorsPlay(level: level)
        for index in records.indices {
            let record: StarlightSurveyorsRecord = records[index]
            guard record.schema == schema else { throw .malformed("schema \(index)") }
            guard record.levelSeed == level.seed else { throw .malformed("seed \(index)") }
            guard record.index == index else { throw .malformed("index \(index)") }
            guard record.previous == play.fingerprint else { throw .malformed("chain \(index)") }
            switch record.kind {
            case .turn, .zoom, .lock, .unlock, .commit:
                guard let action = record.action, kind(of: action) == record.kind else {
                    throw .malformed("record \(index)")
                }
                try play.apply(action, expecting: record.previous)
            case .undo, .redo, .begin, .dismissTutorial, .pause, .resume, .showResult:
                guard record.action == nil else { throw .malformed("record \(index)") }
                switch record.kind {
                case .undo: try play.undo()
                case .redo: try play.redo()
                case .begin: try play.handle(.begin)
                case .dismissTutorial: try play.handle(.dismissTutorial)
                case .pause: try play.handle(.pause)
                case .resume: try play.handle(.resume)
                default: try play.handle(.showResult)
                }
            }
            guard play.records.count == index + 1, play.records[index] == record else {
                throw .malformed("record \(index)")
            }
        }
        return play
    }

    /// The current moment.
    private var moment: Snapshot {
        Snapshot(stage: stage, pose: pose, locks: locks, actionsSpent: actionsSpent, report: report,
                 failure: failure)
    }

    /// Restores `snapshot`; a moment taken while playing comes back as `playing`; a won or failed moment (a redone
    /// commit) keeps its stage.
    private mutating func restore(_ snapshot: Snapshot) {
        pose = snapshot.pose
        locks = snapshot.locks
        actionsSpent = snapshot.actionsSpent
        report = snapshot.report
        failure = snapshot.failure
        stage = (snapshot.stage == .won || snapshot.stage == .failed) ? snapshot.stage : .playing
    }

    /// Appends the record of an accepted action or event; its next fingerprint is taken after the stage change.
    private mutating func append(kind: StarlightSurveyorsRecord.Kind, action: StarlightSurveyorsAction?,
                                 previous: String) {
        let record = StarlightSurveyorsRecord(schema: Self.schema, levelSeed: level.seed, index: records.count,
                                              kind: kind, action: action, previous: previous, next: fingerprint)
        records.append(record)
    }
}
