// ErosionPainterPlay — feature 521 (R02-G23-01) T-R02G2301-004 (FR-R02G2301-002, 006 … 009, 012, 013, 015;
// SC-R02G2301-001, 002, 004; research R11, R13). One play of an Erosion Painter level: the life stage, the arrangement
// (the height edits and the placed rain clouds), the actions spent, the erosion report (the truth metric, recomputed
// after every accepted arrangement action), the failure, the append-only records and the undo and redo stacks. An
// arrangement action — `raise(cell)` (+1), `lower(cell)` (−1), `spillway(cell)` (−2), `rain(cell)` and
// `clearRain(cell)` — is validated in this order: stage (not playing), previous fingerprint, action (raise, lower or
// spillway on a cell off the board or not editable; a raise above the ceiling or without reserve; a lower below the
// floor; a spillway below the floor (h − 2 < floor); rain off the board, on an outlet, on a cell with a fixed or placed
// cloud, or with the cloud count at its limit; clearRain on a cell without a placed cloud), budget (no action left); it
// is refused without any change, or applied and recorded, and spends 1 action. The run ("simulate erosion") is
// validated by stage and previous fingerprint only, never checks the budget, spends nothing and ends the level: won
// when the report wins, else failed with the judge's failure. Every accepted arrangement action and run can be undone
// and redone exactly (snapshots); a new action clears the redo stack. Undo and redo work in playing; undo also from
// failed (a failed run returns to playing with the arrangement before the run, actions spent unchanged, recorded); a
// redo after it re-runs and ends failed again the same way; a won run is final; nothing but resume is accepted while
// paused. The events begin, dismissTutorial, pause, resume and showResult are recorded with their own kinds. Each
// record carries the schema, the level seed, its 0-based position, the kind, the action and the fingerprints before and
// after; a trace replays to the same records, fingerprints and outcome ("a replayed chain must start at the initial
// fingerprint and link every next to the following previous"). Integers only; no clock, no random source. Modelled on
// `MyceliumArchitectPlay` (feature 511).
import Foundation
import VisualCoreMath

/// An action of the player: an arrangement action (spends 1 action) or the run (spends nothing, ends the level).
public enum ErosionPainterAction: Sendable, Hashable, Codable {
    /// Raises an editable cell by 1, taking one unit from the reserve.
    case raise(ErosionPainterCell)
    /// Lowers an editable cell by 1, returning one unit to the reserve.
    case lower(ErosionPainterCell)
    /// Digs a spillway: lowers an editable cell by 2, returning two units to the reserve.
    case spillway(ErosionPainterCell)
    /// Places a rain cloud on a cell.
    case rain(ErosionPainterCell)
    /// Clears a rain cloud the player placed.
    case clearRain(ErosionPainterCell)
    /// Runs the level's epochs ("simulate erosion") and ends the level won or failed.
    case run
}

/// The life stage of a play.
public enum ErosionPainterStage: String, Sendable, Codable, CaseIterable {
    /// The level is loading; `begin` starts it.
    case loading
    /// The tutorial is shown; `dismissTutorial` starts play.
    case tutorial
    /// Arrangement actions, the run, undo and redo are accepted.
    case playing
    /// Play is paused; only `resume` is accepted.
    case paused
    /// The run won; `showResult` shows the result. Final: undo is refused.
    case won
    /// The run failed; undo returns to playing before the run, `showResult` shows the result.
    case failed
    /// The result is shown; the play is over.
    case result
}

/// An event that moves a play between life stages.
public enum ErosionPainterEvent: Sendable, Equatable {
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
public struct ErosionPainterRecord: Sendable, Equatable, Codable {
    /// The kind of an accepted action or event.
    public enum Kind: String, Sendable, Codable, CaseIterable {
        /// A cell raised.
        case raise
        /// A cell lowered.
        case lower
        /// A spillway dug.
        case spillway
        /// A rain cloud placed.
        case rain
        /// A placed rain cloud cleared.
        case clearRain
        /// The run that ended the level.
        case run
        /// An undo of the latest arrangement action or run.
        case undo
        /// A redo of the latest undone arrangement action or run.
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

    /// The record schema (``ErosionPainterPlay/schema``).
    public let schema: Int
    /// The level's seed.
    public let levelSeed: UInt64
    /// The record's 0-based position in the trace.
    public let index: Int
    /// The kind of action or event.
    public let kind: Kind
    /// The action applied; nil for an undo, a redo or an event.
    public let action: ErosionPainterAction?
    /// The play fingerprint before the action or event.
    public let previous: String
    /// The play fingerprint after the action or event (and its stage change).
    public let next: String

    /// A record of the given values.
    public init(schema: Int, levelSeed: UInt64, index: Int, kind: Kind, action: ErosionPainterAction?,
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

/// One play of an Erosion Painter level.
public struct ErosionPainterPlay: Sendable, Equatable {
    /// The play and record schema.
    public static var schema: Int { 1 }

    /// A restorable moment of the play, held by the undo and redo stacks.
    struct Snapshot: Sendable, Equatable {
        /// The life stage.
        let stage: ErosionPainterStage
        /// The arrangement.
        let arrangement: ErosionPainterArrangement
        /// The actions spent.
        let actionsSpent: Int
        /// The report.
        let report: ErosionPainterReport
        /// The failure, or nil.
        let failure: ErosionPainterFailure?
    }

    /// The level played.
    public let level: ErosionPainterLevel
    /// The life stage.
    public private(set) var stage: ErosionPainterStage
    /// The arrangement: the height edits and the placed rain clouds; the level's start (none) at first.
    public private(set) var arrangement: ErosionPainterArrangement
    /// The arrangement actions accepted (restored by undo and redo); the run spends nothing.
    public private(set) var actionsSpent: Int
    /// The erosion report of ``arrangement`` in the level (the truth metric), recomputed after every arrangement
    /// action.
    public private(set) var report: ErosionPainterReport
    /// Why the run failed, or nil (nil before the run and after a winning one).
    public private(set) var failure: ErosionPainterFailure?
    /// The append-only records of every accepted action and event.
    public private(set) var records: [ErosionPainterRecord]
    /// Moments that undo can restore, latest last.
    private(set) var undoStack: [Snapshot]
    /// Moments that redo can restore, latest last.
    private(set) var redoStack: [Snapshot]

    /// A play of `level` in stage `loading`: the level's starting arrangement, no action spent, no failure.
    public init(level: ErosionPainterLevel) {
        self.level = level
        stage = .loading
        arrangement = level.start
        actionsSpent = 0
        report = ErosionPainterErosion.report(level, arrangement: level.start)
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
    /// `{"actions":<spent>,"clouds":[[<column>,<row>],…],"edits":[[<column>,<row>,<delta>],…],"failure":"<f>",
    /// "level":"<level fingerprint>","schema":1,"stage":"<stage>"}`, cells in the arrangement's sorted order, where the
    /// failure is `"none"`, `"flood <epoch> <column> <row> <flow>"`, `"ridge <epoch> <column> <row> <height> <guard>"`,
    /// `"drainage <column> <row> <drain> <target> <mismatches> <tolerance>"` (the drain `"toward <direction>"`,
    /// `"outlet <index>"` or `"pit"`; the target a direction number) or
    /// `"depth <column> <row> <height> <target> <tolerance>"`.
    public var fingerprint: String {
        let text: String = "{\"actions\":" + String(actionsSpent) + ",\"clouds\":[" + Self.cells(arrangement.clouds)
            + "],\"edits\":[" + Self.edits(arrangement.edits) + "],\"failure\":\"" + Self.text(failure)
            + "\",\"level\":\"" + level.fingerprint + "\",\"schema\":" + String(Self.schema) + ",\"stage\":\""
            + stage.rawValue + "\"}"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// "[<column>,<row>],…".
    static func cells(_ cells: [ErosionPainterCell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append("[" + String(cell.column) + "," + String(cell.row) + "]") }
        return parts.joined(separator: ",")
    }

    /// "[<column>,<row>,<delta>],…".
    static func edits(_ edits: [ErosionPainterEdit]) -> String {
        var parts: [String] = []
        for edit in edits {
            parts.append("[" + String(edit.cell.column) + "," + String(edit.cell.row) + "," + String(edit.delta) + "]")
        }
        return parts.joined(separator: ",")
    }

    /// "<a> <b> …".
    static func words(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: " ")
    }

    /// The canonical text of a drain: "toward <direction>", "outlet <index>" or "pit".
    static func text(_ drain: ErosionPainterDrain) -> String {
        switch drain {
        case .toward(let direction): "toward " + String(direction.rawValue)
        case .outlet(let index): "outlet " + String(index)
        case .pit: "pit"
        }
    }

    /// The canonical text of a failure (see ``fingerprint``).
    static func text(_ failure: ErosionPainterFailure?) -> String {
        switch failure {
        case .flood(let epoch, let cell, let flow): "flood " + words([epoch, cell.column, cell.row, flow])
        case .ridge(let epoch, let cell, let height, let guardHeight):
            "ridge " + words([epoch, cell.column, cell.row, height, guardHeight])
        case .drainage(let cell, let drain, let target, let mismatches, let tolerance):
            "drainage " + words([cell.column, cell.row]) + " " + text(drain) + " "
                + words([target.rawValue, mismatches, tolerance])
        case .depth(let cell, let height, let target, let tolerance):
            "depth " + words([cell.column, cell.row, height, target, tolerance])
        case nil: "none"
        }
    }

    /// Moves between life stages: `loading` --begin--> `tutorial` (when the level asks for one) or `playing`;
    /// `tutorial` --dismissTutorial--> `playing`; `playing` --pause--> `paused` --resume--> `playing`; `won` or
    /// `failed` --showResult--> `result`. Every accepted event is recorded with its own kind.
    ///
    /// - Throws: `.stage` for any other event in a stage; the play is then unchanged.
    public mutating func handle(_ event: ErosionPainterEvent) throws(ErosionPainterError) {
        let before: String = fingerprint
        let kind: ErosionPainterRecord.Kind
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
    static func kind(of action: ErosionPainterAction) -> ErosionPainterRecord.Kind {
        switch action {
        case .raise: .raise
        case .lower: .lower
        case .spillway: .spillway
        case .rain: .rain
        case .clearRain: .clearRain
        case .run: .run
        }
    }

    /// Whether `cell` lies on the board of `level`.
    static func isOnBoard(_ cell: ErosionPainterCell, _ level: ErosionPainterLevel) -> Bool {
        cell.column >= 0 && cell.column < level.width && cell.row >= 0 && cell.row < level.height
    }

    /// `edits` with `delta` added to the edit of `cell`: the edit is inserted in cell order when new, changed when
    /// present and removed when its delta returns to 0, so the edits stay sorted by cell with one per cell.
    static func adding(_ delta: Int, to cell: ErosionPainterCell, in edits: [ErosionPainterEdit])
        -> [ErosionPainterEdit] {
        var result: [ErosionPainterEdit] = []
        var placed: Bool = false
        for edit in edits {
            if !placed && edit.cell == cell {
                placed = true
                let sum: Int = edit.delta + delta
                if sum != 0 { result.append(ErosionPainterEdit(cell: cell, delta: sum)) }
                continue
            }
            if !placed && cell < edit.cell {
                placed = true
                result.append(ErosionPainterEdit(cell: cell, delta: delta))
            }
            result.append(edit)
        }
        if !placed { result.append(ErosionPainterEdit(cell: cell, delta: delta)) }
        return result
    }

    /// The arrangement after the arrangement action `action` on `arrangement` in `level`, ignoring stage and budget.
    /// A raise, lower or spillway adds +1, −1 or −2 to the cell's edit; rain adds the cell to the placed clouds and
    /// clearRain removes it (both kept sorted by cell).
    ///
    /// - Throws: `.action("cell")` for a raise, lower or spillway on a cell off the board or not editable;
    ///   `.action("ceiling")` for a raise above the ceiling; `.action("reserve")` for a raise without reserve left;
    ///   `.action("floor")` for a lower below the floor or a spillway with h − 2 below the floor; `.action("rain")`
    ///   for rain off the board, on an outlet or on a cell with a fixed or placed cloud; `.action("cloud limit")` for
    ///   rain with the placed clouds at their limit; `.action("not a rain site")` for rain off the level's rain sites
    ///   when it declares them (feature 522, checked after `"rain"` and before `"cloud limit"`);
    ///   `.action("clear rain")` for clearRain on a cell without a placed cloud; `.action("run")` for the run, which
    ///   is not an arrangement action.
    static func changed(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement,
                        by action: ErosionPainterAction) throws(ErosionPainterError) -> ErosionPainterArrangement {
        switch action {
        case .raise(let cell), .lower(let cell), .spillway(let cell):
            guard isOnBoard(cell, level), level.editable.contains(cell) else { throw .action("cell") }
            let height: Int = level.heights(with: arrangement)[cell.row][cell.column]
            let delta: Int
            switch action {
            case .raise:
                guard height + 1 <= level.ceiling else { throw .action("ceiling") }
                guard level.reserveLeft(with: arrangement) >= 1 else { throw .action("reserve") }
                delta = 1
            case .lower:
                guard height - 1 >= level.floor else { throw .action("floor") }
                delta = -1
            default:
                guard height - 2 >= level.floor else { throw .action("floor") }
                delta = -2
            }
            return ErosionPainterArrangement(edits: adding(delta, to: cell, in: arrangement.edits),
                                             clouds: arrangement.clouds)
        case .rain(let cell):
            guard isOnBoard(cell, level), !level.outlets.contains(cell), !level.fixedRain.contains(cell),
                  !arrangement.clouds.contains(cell) else { throw .action("rain") }
            guard level.isRainSite(cell) else { throw .action("not a rain site") }
            guard arrangement.clouds.count < level.maxClouds else { throw .action("cloud limit") }
            var clouds: [ErosionPainterCell] = arrangement.clouds
            clouds.append(cell)
            clouds.sort()
            return ErosionPainterArrangement(edits: arrangement.edits, clouds: clouds)
        case .clearRain(let cell):
            guard let index = arrangement.clouds.firstIndex(of: cell) else { throw .action("clear rain") }
            var clouds: [ErosionPainterCell] = arrangement.clouds
            clouds.remove(at: index)
            return ErosionPainterArrangement(edits: arrangement.edits, clouds: clouds)
        case .run:
            throw .action("run")
        }
    }

    /// Applies an action that names the current fingerprint as its previous one. An arrangement action raises, lowers
    /// or cuts a spillway into an editable cell, or places or clears a rain cloud, spends 1 action and recomputes the
    /// report; the run spends nothing and ends the level: `won` when the report wins, else `failed` with the judge's
    /// failure. The action is recorded and the redo stack cleared.
    ///
    /// - Throws: `.stage` outside `playing`; `.stale` when `previous` is not ``fingerprint``; `.action(name)` for an
    ///   arrangement action the arrangement refuses (see ``changed(_:_:by:)``); `.budget` for an arrangement action
    ///   with no action left (the run is still allowed). A refused action spends nothing, records nothing and leaves
    ///   the play unchanged.
    public mutating func apply(_ action: ErosionPainterAction, expecting previous: String) throws(ErosionPainterError) {
        guard stage == .playing else { throw .stage }
        let before: String = fingerprint
        guard previous == before else { throw .stale }
        switch action {
        case .raise, .lower, .spillway, .rain, .clearRain:
            let next: ErosionPainterArrangement = try Self.changed(level, arrangement, by: action)
            guard actionsSpent < level.budget else { throw .budget }
            undoStack.append(moment)
            arrangement = next
            actionsSpent += 1
            report = ErosionPainterErosion.report(level, arrangement: next)
        case .run:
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

    /// Restores the moment before the latest arrangement action or run (arrangement, actions spent, report, failure)
    /// and records the undo; from `failed` the play returns to `playing` with the arrangement before the run.
    ///
    /// - Throws: `.stage` outside `playing` and `failed` (a won run is final; nothing is undone while paused);
    ///   `.action("undo")` when nothing can be undone. A refused undo leaves the play unchanged.
    public mutating func undo() throws(ErosionPainterError) {
        guard stage == .playing || stage == .failed else { throw .stage }
        guard let earlier = undoStack.last else { throw .action("undo") }
        let before: String = fingerprint
        redoStack.append(moment)
        undoStack.removeLast()
        restore(earlier)
        append(kind: .undo, action: nil, previous: before)
    }

    /// Restores the moment of the latest undone arrangement action or run and records the redo (a redone run ends the
    /// level again with the same outcome).
    ///
    /// - Throws: `.stage` outside `playing`; `.action("redo")` when nothing was undone. A refused redo leaves the play
    ///   unchanged.
    public mutating func redo() throws(ErosionPainterError) {
        guard stage == .playing else { throw .stage }
        guard let later = redoStack.last else { throw .action("redo") }
        let before: String = fingerprint
        undoStack.append(moment)
        redoStack.removeLast()
        restore(later)
        append(kind: .redo, action: nil, previous: before)
    }

    /// Replays a record trace on a new play of `level` (stage `loading`): each record by kind (an event, an
    /// arrangement action or run with the record's previous fingerprint, an undo or a redo). The chain must start at
    /// the initial fingerprint and link every next to the following previous, and every produced record must equal the
    /// given one, so the trace reproduces every fingerprint and the outcome.
    ///
    /// - Throws: `.malformed("schema <i>")`, `.malformed("seed <i>")` or `.malformed("index <i>")` when record `i` has
    ///   another schema, level seed or position; `.malformed("chain <i>")` when record `i`'s previous fingerprint is
    ///   not the replayed play's (a trace of another level breaks the chain at record 0); `.malformed("record <i>")`
    ///   when record `i` lacks its action, names an action of another kind, carries an action it should not or is not
    ///   reproduced; any refusal of the replayed action.
    public static func replay(level: ErosionPainterLevel,
                              records: [ErosionPainterRecord]) throws(ErosionPainterError) -> ErosionPainterPlay {
        var play = ErosionPainterPlay(level: level)
        for index in records.indices {
            let record: ErosionPainterRecord = records[index]
            guard record.schema == schema else { throw .malformed("schema \(index)") }
            guard record.levelSeed == level.seed else { throw .malformed("seed \(index)") }
            guard record.index == index else { throw .malformed("index \(index)") }
            guard record.previous == play.fingerprint else { throw .malformed("chain \(index)") }
            switch record.kind {
            case .raise, .lower, .spillway, .rain, .clearRain, .run:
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
        Snapshot(stage: stage, arrangement: arrangement, actionsSpent: actionsSpent, report: report, failure: failure)
    }

    /// Restores `snapshot`; a moment taken while playing comes back as `playing`; a won or failed moment (a redone run)
    /// keeps its stage.
    private mutating func restore(_ snapshot: Snapshot) {
        arrangement = snapshot.arrangement
        actionsSpent = snapshot.actionsSpent
        report = snapshot.report
        failure = snapshot.failure
        stage = (snapshot.stage == .won || snapshot.stage == .failed) ? snapshot.stage : .playing
    }

    /// Appends the record of an accepted action or event; its next fingerprint is taken after the stage change.
    private mutating func append(kind: ErosionPainterRecord.Kind, action: ErosionPainterAction?, previous: String) {
        let record = ErosionPainterRecord(schema: Self.schema, levelSeed: level.seed, index: records.count,
                                          kind: kind, action: action, previous: previous, next: fingerprint)
        records.append(record)
    }
}
