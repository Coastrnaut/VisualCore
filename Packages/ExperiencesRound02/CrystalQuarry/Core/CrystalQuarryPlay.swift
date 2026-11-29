// CrystalQuarryPlay — feature 531 (R02-G24-01) T-R02G2401-004 (FR-R02G2401-002, 005 … 011, 014; SC-R02G2401-001,
// 002, 004; clarifications Q4, Q5; research R7, R9 … R12, R14). One play of a Crystal Quarry level: the life stage, the
// plan (splits in plan order, lifts by piece name), the selected cleavage plane (the level's first plane at first),
// the actions spent, the commit report (the truth metric, recomputed after every change of the plan), the failure, the
// append-only records and the undo and redo stacks. A planning action — `select(plane)`, `rotate`, `split(cell)`,
// `unsplit`, `lift(cell)` and `unlift(cell)` — is validated in this order: stage (not playing), previous fingerprint,
// action (a plane not in the set or already selected; rotate with one direction in the set; split off the lattice, on
// a bedrock or lifted piece, repeating a planned split or with an empty side; unsplit with no split or while a lifted
// piece holds a cell of the piece the last split divided; lift off the lattice, on a bedrock piece or a piece already
// lifted; unlift off the lattice or of a piece not lifted), budget (only split and lift spend one action each, and only
// they are refused with no action left); it is refused without any change, or applied and recorded. `select`,
// `rotate`, `unsplit` and `unlift` spend nothing and never refund an action. `commit` is validated by stage and
// previous fingerprint only, never checks the budget, spends nothing and ends the level: won when the report wins,
// else failed with the judge's failure. The selection is part of the play's fingerprint but not of the plan. Every
// accepted action and commit can be undone and redone exactly (snapshots); a new action clears the redo stack. Undo
// and redo work in playing; undo also from failed (the commit is taken back: playing with the plan before the commit,
// recorded); a redo after it commits again to the same failure; a won level is final; nothing but resume is accepted
// while paused. The events begin, dismissTutorial, pause, resume and showResult are recorded with their own kinds. Each
// record carries the schema, the level seed, its 0-based position, the kind, the action and the fingerprints before
// and after; a trace replays to the same records, fingerprints and outcome ("a replayed chain must start at the
// initial fingerprint and link every next to the following previous"). Integers only; no clock, no random source.
// Modelled on `ErosionPainterPlay` (feature 521).
import Foundation
import VisualCoreMath

/// An action of the player: a planning action or the commit (spends nothing, ends the level).
public enum CrystalQuarryAction: Sendable, Hashable, Codable {
    /// Selects a cleavage plane of the level's set (spends nothing).
    case select(CrystalQuarryPlane)
    /// Moves the selection to the first plane of the next cleavage direction present in the set (horizontal →
    /// vertical → rising → falling → horizontal; spends nothing).
    case rotate
    /// Plans a split of the piece holding the cell by the selected plane (spends one action).
    case split(CrystalQuarryCell)
    /// Removes the last planned split (spends nothing, refunds nothing).
    case unsplit
    /// Plans a lift of the piece holding the cell after the planned splits (spends one action).
    case lift(CrystalQuarryCell)
    /// Removes the planned lift of the piece holding the cell (spends nothing, refunds nothing).
    case unlift(CrystalQuarryCell)
    /// Commits the plan ("commit path") and ends the level won or failed (spends nothing).
    case commit
}

/// The life stage of a play.
public enum CrystalQuarryStage: String, Sendable, Codable, CaseIterable {
    /// The level is loading; `begin` starts it.
    case loading
    /// The tutorial is shown; `dismissTutorial` starts play.
    case tutorial
    /// Planning actions, the commit, undo and redo are accepted.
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
public enum CrystalQuarryEvent: Sendable, Equatable {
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
public struct CrystalQuarryRecord: Sendable, Equatable, Codable {
    /// The kind of an accepted action or event.
    public enum Kind: String, Sendable, Codable, CaseIterable {
        /// A plane selected.
        case select
        /// The selection rotated to the next cleavage direction.
        case rotate
        /// A split planned.
        case split
        /// The last planned split removed.
        case unsplit
        /// A lift planned.
        case lift
        /// A planned lift removed.
        case unlift
        /// The commit that ended the level.
        case commit
        /// An undo of the latest planning action or commit.
        case undo
        /// A redo of the latest undone planning action or commit.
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

    /// The record schema (``CrystalQuarryPlay/schema``).
    public let schema: Int
    /// The level's seed.
    public let levelSeed: UInt64
    /// The record's 0-based position in the trace.
    public let index: Int
    /// The kind of action or event.
    public let kind: Kind
    /// The action applied; nil for an undo, a redo or an event.
    public let action: CrystalQuarryAction?
    /// The play fingerprint before the action or event.
    public let previous: String
    /// The play fingerprint after the action or event (and its stage change).
    public let next: String

    /// A record of the given values.
    public init(schema: Int, levelSeed: UInt64, index: Int, kind: Kind, action: CrystalQuarryAction?,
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

/// One play of a Crystal Quarry level.
public struct CrystalQuarryPlay: Sendable, Equatable {
    /// The play and record schema.
    public static var schema: Int { 1 }

    /// A restorable moment of the play, held by the undo and redo stacks.
    struct Snapshot: Sendable, Equatable {
        /// The life stage.
        let stage: CrystalQuarryStage
        /// The plan.
        let plan: CrystalQuarryPlan
        /// The selected plane.
        let selected: CrystalQuarryPlane
        /// The actions spent.
        let actionsSpent: Int
        /// The report.
        let report: CrystalQuarryReport
        /// The failure, or nil.
        let failure: CrystalQuarryFailure?
    }

    /// The level played.
    public let level: CrystalQuarryLevel
    /// The life stage.
    public private(set) var stage: CrystalQuarryStage
    /// The plan: the splits in plan order and the lifted piece names; the level's start (none) at first.
    public private(set) var plan: CrystalQuarryPlan
    /// The selected cleavage plane (the level's first plane at first); part of the fingerprint, not of the plan.
    public private(set) var selected: CrystalQuarryPlane
    /// The splits and lifts accepted (restored by undo and redo); nothing else spends and nothing refunds.
    public private(set) var actionsSpent: Int
    /// The commit report of ``plan`` in the level (the truth metric), recomputed after every change of the plan.
    public private(set) var report: CrystalQuarryReport
    /// Why the commit failed, or nil (nil before the commit and after a winning one).
    public private(set) var failure: CrystalQuarryFailure?
    /// The append-only records of every accepted action and event.
    public private(set) var records: [CrystalQuarryRecord]
    /// Moments that undo can restore, latest last.
    private(set) var undoStack: [Snapshot]
    /// Moments that redo can restore, latest last.
    private(set) var redoStack: [Snapshot]

    /// A play of `level` in stage `loading`: the level's starting plan, the level's first plane selected, no action
    /// spent, no failure.
    public init(level: CrystalQuarryLevel) {
        self.level = level
        stage = .loading
        plan = level.start
        selected = level.planes[0]
        actionsSpent = 0
        report = CrystalQuarryRock.report(level, plan: level.start)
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

    /// The SHA-256 hex (``StableHash``) of the canonical JSON with sorted keys and no whitespace:
    /// `{"actions":<spent>,"failure":"<f>","level":"<level fingerprint>","lifts":[[<column>,<row>],…],"schema":1,
    /// "selected":[<direction>,<offset>],"splits":[[<column>,<row>,<direction>,<offset>],…],"stage":"<stage>"}`,
    /// splits in plan order and lifts ascending, directions as their raw numbers, where the failure is `"none"`,
    /// `"energy <step> <direction> <offset> <column> <row> <cost> <energy left>"`, `"cleaved <step> <seam>"`,
    /// `"carried <column> <row> <node>"`, `"collapse <column> <row>"` or `"buried <node>"`.
    public var fingerprint: String {
        let text: String = "{\"actions\":" + String(actionsSpent) + ",\"failure\":\"" + Self.text(failure)
            + "\",\"level\":\"" + level.fingerprint + "\",\"lifts\":[" + Self.cells(plan.lifts) + "],\"schema\":"
            + String(Self.schema) + ",\"selected\":[" + Self.words([selected.direction.rawValue, selected.offset],
                                                                   separator: ",")
            + "],\"splits\":[" + Self.splits(plan.splits) + "],\"stage\":\"" + stage.rawValue + "\"}"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// "[<column>,<row>],…".
    static func cells(_ cells: [CrystalQuarryCell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append("[" + String(cell.column) + "," + String(cell.row) + "]") }
        return parts.joined(separator: ",")
    }

    /// "[<column>,<row>,<direction>,<offset>],…".
    static func splits(_ splits: [CrystalQuarrySplit]) -> String {
        var parts: [String] = []
        for split in splits {
            let values: [Int] = [split.piece.column, split.piece.row, split.plane.direction.rawValue,
                                 split.plane.offset]
            parts.append("[" + words(values, separator: ",") + "]")
        }
        return parts.joined(separator: ",")
    }

    /// The values joined by `separator` ("<a> <b> …" by default).
    static func words(_ values: [Int], separator: String = " ") -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: separator)
    }

    /// The canonical text of a failure (see ``fingerprint``).
    static func text(_ failure: CrystalQuarryFailure?) -> String {
        switch failure {
        case .energy(let step, let plane, let piece, let cost, let energyLeft):
            "energy " + words([step, plane.direction.rawValue, plane.offset, piece.column, piece.row, cost,
                               energyLeft])
        case .cleaved(let step, let seam): "cleaved " + words([step, seam])
        case .carried(let piece, let node): "carried " + words([piece.column, piece.row, node])
        case .collapse(let piece): "collapse " + words([piece.column, piece.row])
        case .buried(let node): "buried " + words([node])
        case nil: "none"
        }
    }

    /// Moves between life stages: `loading` --begin--> `tutorial` (when the level asks for one) or `playing`;
    /// `tutorial` --dismissTutorial--> `playing`; `playing` --pause--> `paused` --resume--> `playing`; `won` or
    /// `failed` --showResult--> `result`. Every accepted event is recorded with its own kind.
    ///
    /// - Throws: `.stage` for any other event in a stage; the play is then unchanged.
    public mutating func handle(_ event: CrystalQuarryEvent) throws(CrystalQuarryError) {
        let before: String = fingerprint
        let kind: CrystalQuarryRecord.Kind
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
    static func kind(of action: CrystalQuarryAction) -> CrystalQuarryRecord.Kind {
        switch action {
        case .select: .select
        case .rotate: .rotate
        case .split: .split
        case .unsplit: .unsplit
        case .lift: .lift
        case .unlift: .unlift
        case .commit: .commit
        }
    }

    /// Whether `action` spends one action of the budget (split and lift only).
    static func spends(_ action: CrystalQuarryAction) -> Bool {
        switch action {
        case .split, .lift: true
        case .select, .rotate, .unsplit, .unlift, .commit: false
        }
    }

    /// Whether the piece holding `cell` lies in a bedrock chunk of `level` (pieces never cross chunks).
    static func isBedrock(_ cell: CrystalQuarryCell, _ level: CrystalQuarryLevel, chunks: [[Int]]) -> Bool {
        level.isBedrock(chunk: chunks[cell.row][cell.column])
    }

    /// The plan and selection after the planning action `action` on `plan` with `selected` in `level`, ignoring stage
    /// and budget. A split stores the name of the piece holding the cell with the selected plane; a lift stores the
    /// name of the piece holding the cell after the planned splits (lifts stay ascending); unsplit drops the last
    /// split; unlift drops the lift of the piece holding the cell; select and rotate change only the selection.
    ///
    /// - Throws: `.action("plane")` for a select of a plane not in the cleavage set; `.action("selected")` for a select
    ///   of the selected plane; `.action("rotate")` for a rotate with one direction in the set; `.action("cell")` for a
    ///   split, lift or unlift off the lattice; `.action("bedrock")` for a split or lift of a bedrock piece;
    ///   `.action("lifted")` for a split or lift of a lifted piece; `.action("repeated")` for a split already planned;
    ///   `.action("empty side")` for a split leaving a side empty; `.action("unsplit")` for an unsplit with no split
    ///   planned; `.action("unsplit lifted")` for an unsplit while a lifted piece holds a cell of the piece the last
    ///   split divided; `.action("not lifted")` for an unlift of a piece not lifted; `.action("commit")` for the
    ///   commit, which is not a planning action.
    static func changed(_ level: CrystalQuarryLevel, plan: CrystalQuarryPlan, selected: CrystalQuarryPlane,
                        by action: CrystalQuarryAction) throws(CrystalQuarryError)
        -> (plan: CrystalQuarryPlan, selected: CrystalQuarryPlane) {
        switch action {
        case .select(let plane):
            guard level.planes.contains(plane) else { throw .action("plane") }
            guard plane != selected else { throw .action("selected") }
            return (plan, plane)
        case .rotate:
            var directions: [CrystalQuarryCleavage] = []
            for plane in level.planes where !directions.contains(plane.direction) { directions.append(plane.direction) }
            guard directions.count > 1 else { throw .action("rotate") }
            var next: CrystalQuarryCleavage = selected.direction
            repeat {
                next = CrystalQuarryCleavage(rawValue: (next.rawValue + 1) % CrystalQuarryCleavage.allCases.count)
                    ?? .horizontal
            } while !directions.contains(next)
            for plane in level.planes where plane.direction == next { return (plan, plane) }
            throw .action("rotate")
        case .split(let cell):
            guard level.contains(cell) else { throw .action("cell") }
            let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: plan.splits)
            guard !isBedrock(cell, level, chunks: CrystalQuarryRock.chunks(level)) else { throw .action("bedrock") }
            let name: CrystalQuarryCell = pieces[cell.row][cell.column]
            guard !plan.lifts.contains(name) else { throw .action("lifted") }
            let split = CrystalQuarrySplit(piece: name, plane: selected)
            guard !plan.splits.contains(split) else { throw .action("repeated") }
            let parts: (low: [CrystalQuarryCell], high: [CrystalQuarryCell]) =
                CrystalQuarryRock.sides(selected, piece: name, pieces: pieces)
            guard !parts.low.isEmpty && !parts.high.isEmpty else { throw .action("empty side") }
            var splits: [CrystalQuarrySplit] = plan.splits
            splits.append(split)
            return (CrystalQuarryPlan(splits: splits, lifts: plan.lifts), selected)
        case .unsplit:
            guard let last = plan.splits.last else { throw .action("unsplit") }
            let earlier: [CrystalQuarrySplit] = Array(plan.splits.dropLast())
            let before: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: earlier)
            let now: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: plan.splits)
            if level.contains(last.piece) {
                let divided: CrystalQuarryCell = before[last.piece.row][last.piece.column]
                for row in 0..<level.height {
                    for column in 0..<level.width where before[row][column] == divided {
                        if plan.lifts.contains(now[row][column]) { throw .action("unsplit lifted") }
                    }
                }
            }
            return (CrystalQuarryPlan(splits: earlier, lifts: plan.lifts), selected)
        case .lift(let cell):
            guard level.contains(cell) else { throw .action("cell") }
            guard !isBedrock(cell, level, chunks: CrystalQuarryRock.chunks(level)) else { throw .action("bedrock") }
            let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: plan.splits)
            let name: CrystalQuarryCell = pieces[cell.row][cell.column]
            guard !plan.lifts.contains(name) else { throw .action("lifted") }
            var lifts: [CrystalQuarryCell] = plan.lifts
            lifts.append(name)
            return (CrystalQuarryPlan(splits: plan.splits, lifts: lifts), selected)
        case .unlift(let cell):
            guard level.contains(cell) else { throw .action("cell") }
            let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: plan.splits)
            let name: CrystalQuarryCell = pieces[cell.row][cell.column]
            guard let index = plan.lifts.firstIndex(of: name) else { throw .action("not lifted") }
            var lifts: [CrystalQuarryCell] = plan.lifts
            lifts.remove(at: index)
            return (CrystalQuarryPlan(splits: plan.splits, lifts: lifts), selected)
        case .commit:
            throw .action("commit")
        }
    }

    /// Applies an action that names the current fingerprint as its previous one. A planning action changes the plan
    /// or the selection (split and lift spend one action; nothing refunds one) and recomputes the report; the commit
    /// spends nothing and ends the level: `won` when the report wins, else `failed` with the judge's failure. The
    /// action is recorded and the redo stack cleared.
    ///
    /// - Throws: `.stage` outside `playing`; `.stale` when `previous` is not ``fingerprint``; `.action(name)` for a
    ///   planning action the plan refuses (see ``changed(_:plan:selected:by:)``); `.budget` for a split or lift with no
    ///   action left (the commit, select, rotate, unsplit and unlift are still allowed). A refused action spends
    ///   nothing, records nothing and leaves the play unchanged.
    public mutating func apply(_ action: CrystalQuarryAction, expecting previous: String) throws(CrystalQuarryError) {
        guard stage == .playing else { throw .stage }
        let before: String = fingerprint
        guard previous == before else { throw .stale }
        switch action {
        case .select, .rotate, .split, .unsplit, .lift, .unlift:
            let next: (plan: CrystalQuarryPlan, selected: CrystalQuarryPlane) =
                try Self.changed(level, plan: plan, selected: selected, by: action)
            let spent: Int = Self.spends(action) ? 1 : 0
            guard actionsSpent + spent <= level.budget else { throw .budget }
            undoStack.append(moment)
            if next.plan != plan { report = CrystalQuarryRock.report(level, plan: next.plan) }
            plan = next.plan
            selected = next.selected
            actionsSpent += spent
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

    /// Restores the moment before the latest planning action or commit (plan, selection, actions spent, report,
    /// failure) and records the undo; from `failed` the play returns to `playing` with the plan before the commit.
    ///
    /// - Throws: `.stage` outside `playing` and `failed` (a won level is final; nothing is undone while paused);
    ///   `.action("undo")` when nothing can be undone. A refused undo leaves the play unchanged.
    public mutating func undo() throws(CrystalQuarryError) {
        guard stage == .playing || stage == .failed else { throw .stage }
        guard let earlier = undoStack.last else { throw .action("undo") }
        let before: String = fingerprint
        redoStack.append(moment)
        undoStack.removeLast()
        restore(earlier)
        append(kind: .undo, action: nil, previous: before)
    }

    /// Restores the moment of the latest undone planning action or commit and records the redo (a redone commit ends
    /// the level again with the same outcome).
    ///
    /// - Throws: `.stage` outside `playing`; `.action("redo")` when nothing was undone. A refused redo leaves the play
    ///   unchanged.
    public mutating func redo() throws(CrystalQuarryError) {
        guard stage == .playing else { throw .stage }
        guard let later = redoStack.last else { throw .action("redo") }
        let before: String = fingerprint
        undoStack.append(moment)
        redoStack.removeLast()
        restore(later)
        append(kind: .redo, action: nil, previous: before)
    }

    /// Replays a record trace on a new play of `level` (stage `loading`): each record by kind (an event, a planning
    /// action or commit with the record's previous fingerprint, an undo or a redo). The chain must start at the
    /// initial fingerprint and link every next to the following previous, and every produced record must equal the
    /// given one, so the trace reproduces every fingerprint and the outcome.
    ///
    /// - Throws: `.malformed("schema <i>")`, `.malformed("seed <i>")` or `.malformed("index <i>")` when record `i` has
    ///   another schema, level seed or position; `.malformed("chain <i>")` when record `i`'s previous fingerprint is
    ///   not the replayed play's (a trace of another level breaks the chain at record 0); `.malformed("record <i>")`
    ///   when record `i` lacks its action, names an action of another kind, carries an action it should not or is not
    ///   reproduced; any refusal of the replayed action.
    public static func replay(level: CrystalQuarryLevel,
                              records: [CrystalQuarryRecord]) throws(CrystalQuarryError) -> CrystalQuarryPlay {
        var play = CrystalQuarryPlay(level: level)
        for index in records.indices {
            let record: CrystalQuarryRecord = records[index]
            guard record.schema == schema else { throw .malformed("schema \(index)") }
            guard record.levelSeed == level.seed else { throw .malformed("seed \(index)") }
            guard record.index == index else { throw .malformed("index \(index)") }
            guard record.previous == play.fingerprint else { throw .malformed("chain \(index)") }
            switch record.kind {
            case .select, .rotate, .split, .unsplit, .lift, .unlift, .commit:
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
        Snapshot(stage: stage, plan: plan, selected: selected, actionsSpent: actionsSpent, report: report,
                 failure: failure)
    }

    /// Restores `snapshot`; a moment taken while playing comes back as `playing`; a won or failed moment (a redone
    /// commit) keeps its stage.
    private mutating func restore(_ snapshot: Snapshot) {
        plan = snapshot.plan
        selected = snapshot.selected
        actionsSpent = snapshot.actionsSpent
        report = snapshot.report
        failure = snapshot.failure
        stage = (snapshot.stage == .won || snapshot.stage == .failed) ? snapshot.stage : .playing
    }

    /// Appends the record of an accepted action or event; its next fingerprint is taken after the stage change.
    private mutating func append(kind: CrystalQuarryRecord.Kind, action: CrystalQuarryAction?, previous: String) {
        let record = CrystalQuarryRecord(schema: Self.schema, levelSeed: level.seed, index: records.count,
                                         kind: kind, action: action, previous: previous, next: fingerprint)
        records.append(record)
    }
}
