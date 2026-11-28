// ErosionPainterPlayTests — feature 521 (R02-G23-01) T-R02G2301-004 (FR-R02G2301-002, 006 … 009, 012, 013, 015;
// SC-R02G2301-001, 002, 004; research R11, R13). The play of an Erosion Painter level: the full stage table of
// `handle(_:)` with the recorded event kinds and the tutorial flag; the 500 fixtures' known actions keep the report
// equal to the erosion report after every arrangement action and win on the run (SC-R02G2301-001); each failure named
// on the run (`flood`, `ridge`, `drainage`, `depth`); the budget refusal on the exact action with the run still
// allowed; the validation order stage, stale, action, budget, with every refusal reachable (each action reason, the
// budget, the stage in every stage, a stale fingerprint), spending nothing and leaving the play unchanged; the edits
// stay sorted with one per cell and vanish at delta 0, the clouds stay sorted; the fingerprint is the SHA-256 of its
// canonical text; undo restores exact fingerprints, undo from failed returns to playing with the arrangement before the
// run (recorded) and a redo re-runs it to the same failure, a won run is final, nothing but resume is accepted while
// paused, a new action clears redo; 500 seeded random traces replay to the same records, fingerprints and outcome, and
// tampered traces are refused. Explicit types, plain loops, short traces; each test well under 10 s; no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ErosionPainterCore

@Suite struct ErosionPainterPlayTests {
    typealias Play = ErosionPainterPlay
    typealias Action = ErosionPainterAction
    typealias Level = ErosionPainterLevel
    typealias Cell = ErosionPainterCell
    typealias Direction = ErosionPainterDirection
    typealias Record = ErosionPainterRecord
    typealias Erosion = ErosionPainterErosion
    typealias Failure = ErosionPainterFailure
    typealias Stage = ErosionPainterStage
    typealias Event = ErosionPainterEvent
    typealias Arrangement = ErosionPainterArrangement
    typealias Edit = ErosionPainterEdit

    /// The test seed of the feature.
    static let seed: UInt64 = 2_521

    /// The 500 fixtures of the feature seed, built once.
    static let fixtures: [ErosionPainterFixture] = ErosionPainterFixture.all(count: 500)

    /// The first 25 fixtures, built on their own so the shorter tests need not wait for all 500.
    static let few: [ErosionPainterFixture] = ErosionPainterFixture.all(count: 25)

    /// An operation on a play, for refusal checks.
    enum Operation {
        /// Apply an action, naming the given previous fingerprint (nil: the current one).
        case act(Action, String?)
        /// Undo.
        case undo
        /// Redo.
        case redo
        /// Handle an event.
        case event(Event)
    }

    /// Applies `action` with the current fingerprint.
    static func act(_ play: inout Play, _ action: Action) throws(ErosionPainterError) {
        try play.apply(action, expecting: play.fingerprint)
    }

    /// Runs `operation` on a copy of `play`; returns the refusal (nil when accepted) and expects a refused copy to be
    /// unchanged.
    static func refusal(_ play: Play, _ operation: Operation) -> ErosionPainterError? {
        var copy: Play = play
        do {
            switch operation {
            case .act(let action, let previous): try copy.apply(action, expecting: previous ?? copy.fingerprint)
            case .undo: try copy.undo()
            case .redo: try copy.redo()
            case .event(let event): try copy.handle(event)
            }
        } catch {
            #expect(copy == play)
            return error
        }
        return nil
    }

    /// A play of `level` after `begin` (and `dismissTutorial` when the level has a tutorial).
    static func playing(_ level: Level) throws(ErosionPainterError) -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if level.tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The dam cell of the hand level.
    static let dam = Cell(column: 2, row: 1)

    /// The hand level: a 4 × 4 board, floor 0, ceiling 20, rows `10 10 10 10`, `9 8 10 6`, `10 10 10 10`,
    /// `20 0 1 10`; the outlet (3, 1); fixed rain on the ridge (0, 1) (guard `guardHeight`); the basin (1, 1); the
    /// canyon (2, 1) (target drain `drain`, target height `target`); drainage tolerance 0, depth tolerance 1; editable
    /// (2, 1), (0, 3), (1, 3) and (2, 3); rain 2, rate 1, capacity 4, 3 epochs. The dam (2, 1) at 10 makes the basin a
    /// pit, so the start floods on epoch 1 (flow 2). Cut to 7 (a spillway and a lower) the channel 9, 8, 7, 6 drains
    /// east to the outlet and erodes to 8, 7, 6, 4 · 7, 6, 4, 2 · 6, 4, 2, 0: the ridge ends at 6, the canyon cell at 2
    /// still draining east, so the run wins.
    static func hand(guardHeight: Int = 6, drain: Direction = .east, target: Int = 2, reserve: Int = 4,
                     maxClouds: Int = 1, budget: Int = 8, tutorial: Bool = false, id: String = "hand",
                     seed: UInt64 = 7) throws(ErosionPainterError) -> Level {
        let heights: [[Int]] = [[10, 10, 10, 10], [9, 8, 10, 6], [10, 10, 10, 10], [20, 0, 1, 10]]
        let editable: [Cell] = [dam, Cell(column: 0, row: 3), Cell(column: 1, row: 3), Cell(column: 2, row: 3)]
        return try Level(id: id, seed: seed, difficulty: 1, width: 4, height: 4, heights: heights, floor: 0,
                         ceiling: 20, outlets: [Cell(column: 3, row: 1)],
                         ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 1), guardHeight: guardHeight)],
                         basin: [Cell(column: 1, row: 1)],
                         canyon: [ErosionPainterCanyonCell(cell: dam, drain: drain, targetHeight: target)],
                         drainageTolerance: 0, depthTolerance: 1, editable: editable, reserve: reserve,
                         maxClouds: maxClouds, fixedRain: [Cell(column: 0, row: 1)], rainAmount: 2, erosionRate: 1,
                         capacity: 4, epochs: 3, budget: budget, tutorial: tutorial)
    }

    /// The winning actions of the hand level: a spillway and a lower on the dam (7), then the run.
    static let winningActions: [Action] = [.spillway(dam), .lower(dam), .run]

    /// A play of `level` in each stage: loading, tutorial (when the level has one), playing, paused, won, failed and
    /// result (won from cutting the dam to 7, failed from running the start).
    static func plays(_ level: Level) throws(ErosionPainterError) -> [Stage: Play] {
        var plays: [Stage: Play] = [:]
        var play = Play(level: level)
        plays[.loading] = play
        try play.handle(.begin)
        if level.tutorial {
            plays[.tutorial] = play
            try play.handle(.dismissTutorial)
        }
        plays[.playing] = play
        var paused: Play = play
        try paused.handle(.pause)
        plays[.paused] = paused
        var won: Play = play
        for action in winningActions { try act(&won, action) }
        plays[.won] = won
        var failed: Play = play
        try act(&failed, .run)
        plays[.failed] = failed
        var result: Play = failed
        try result.handle(.showResult)
        plays[.result] = result
        return plays
    }

    // MARK: Stages and events

    @Test func theStageTableAcceptsOnlyItsEventsAndRecordsTheirKinds() throws {
        let events: [Event] = [.begin, .dismissTutorial, .pause, .resume, .showResult]
        let kinds: [Record.Kind] = [.begin, .dismissTutorial, .pause, .resume, .showResult]
        let tutorialPlays: [Stage: Play] = try Self.plays(try Self.hand(tutorial: true))
        #expect(tutorialPlays.count == Stage.allCases.count)
        for stage in Stage.allCases {
            let play: Play = tutorialPlays[stage]!
            #expect(play.stage == stage)
            for e in 0..<events.count {
                let event: Event = events[e]
                let accepted: Bool = (stage == .loading && event == .begin)
                    || (stage == .tutorial && event == .dismissTutorial)
                    || (stage == .playing && event == .pause) || (stage == .paused && event == .resume)
                    || ((stage == .won || stage == .failed) && event == .showResult)
                if accepted {
                    var copy: Play = play
                    try copy.handle(event)
                    #expect(copy.records.count == play.records.count + 1)
                    #expect(copy.records.last!.kind == kinds[e])
                    #expect(copy.records.last!.action == nil)
                    #expect(copy.records.last!.previous == play.fingerprint)
                    #expect(copy.records.last!.next == copy.fingerprint)
                } else {
                    #expect(Self.refusal(play, .event(event)) == .stage)
                }
            }
        }
    }

    @Test func theTutorialFlagDecidesWhereBeginLeads() throws {
        var tutorial = Play(level: try Self.hand(tutorial: true))
        try tutorial.handle(.begin)
        #expect(tutorial.stage == .tutorial)
        #expect(Self.refusal(tutorial, .act(.spillway(Self.dam), nil)) == .stage)
        #expect(Self.refusal(tutorial, .act(.run, nil)) == .stage)
        try tutorial.handle(.dismissTutorial)
        #expect(tutorial.stage == .playing)
        #expect(tutorial.records.map { $0.kind } == [.begin, .dismissTutorial])

        var plain = Play(level: try Self.hand())
        #expect(plain.stage == .loading)
        #expect(plain.actionsSpent == 0)
        #expect(plain.failure == nil)
        #expect(plain.arrangement == plain.level.start)
        try plain.handle(.begin)
        #expect(plain.stage == .playing)
        #expect(Self.refusal(plain, .event(.dismissTutorial)) == .stage)
        #expect(plain.records.map { $0.kind } == [.begin])
    }

    @Test func pauseRefusesEverythingButResume() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .spillway(Self.dam))
        try play.undo()
        try play.handle(.pause)
        #expect(play.stage == .paused)
        #expect(Self.refusal(play, .act(.spillway(Self.dam), nil)) == .stage)
        #expect(Self.refusal(play, .act(.rain(Cell(column: 1, row: 0)), nil)) == .stage)
        #expect(Self.refusal(play, .act(.run, nil)) == .stage)
        #expect(Self.refusal(play, .undo) == .stage)
        #expect(Self.refusal(play, .redo) == .stage)
        #expect(Self.refusal(play, .event(.pause)) == .stage)
        #expect(Self.refusal(play, .event(.showResult)) == .stage)
        #expect(!play.canUndo)
        #expect(!play.canRedo)
        try play.handle(.resume)
        #expect(play.stage == .playing)
        #expect(play.canRedo)
        try play.redo()
        #expect(play.arrangement.edits == [Edit(cell: Self.dam, delta: -2)])
    }

    // MARK: Known arrangements (SC-R02G2301-001)

    @Test func theKnownActionsOfFiveHundredFixturesWinOnTheRun() throws {
        #expect(Self.fixtures.count == 500)
        for fixture in Self.fixtures {
            var play = Play(level: fixture.level)
            #expect(play.report.wins == false)
            try play.handle(.begin)
            #expect(play.stage == (fixture.level.tutorial ? Stage.tutorial : Stage.playing))
            if fixture.level.tutorial { try play.handle(.dismissTutorial) }
            for action in fixture.actions {
                try Self.act(&play, action)
                if action != .run {
                    #expect(play.report == Erosion.report(fixture.level, arrangement: play.arrangement))
                }
            }
            #expect(play.stage == .won)
            #expect(play.failure == nil)
            #expect(play.arrangement == fixture.winning)
            #expect(play.actionsSpent == fixture.actions.count - 1)
            #expect(play.records.last!.kind == .run)
            #expect(Self.refusal(play, .undo) == .stage)
        }
    }

    @Test func theHandLevelWinsWithTheDamCut() throws {
        var play: Play = try Self.playing(try Self.hand())
        #expect(play.report.failure == .flood(epoch: 1, cell: Cell(column: 1, row: 1), flow: 2))
        try Self.act(&play, .spillway(Self.dam))
        #expect(play.report.failure == .flood(epoch: 1, cell: Cell(column: 1, row: 1), flow: 2))
        try Self.act(&play, .lower(Self.dam))
        #expect(play.report.wins)
        #expect(play.report.finalHeights[1] == [6, 4, 2, 0])
        #expect(play.arrangement == Arrangement(edits: [Edit(cell: Self.dam, delta: -3)], clouds: []))
        try Self.act(&play, .run)
        #expect(play.stage == .won)
        #expect(play.actionsSpent == 2)
        #expect(play.actionsLeft == 6)
        #expect(play.records.map { $0.kind } == [.begin, .spillway, .lower, .run])
    }

    // MARK: Failures (FR-R02G2301-006)

    @Test func eachFailureIsNamedOnTheRun() throws {
        let floodLevel: Level = try Self.hand()
        let ridgeLevel: Level = try Self.hand(guardHeight: 7)
        let drainageLevel: Level = try Self.hand(drain: .south)
        let depthLevel: Level = try Self.hand(target: 4)
        let levels: [Level] = [floodLevel, ridgeLevel, drainageLevel, depthLevel]
        let cuts: [Bool] = [false, true, true, true]
        let failures: [Failure] = [
            .flood(epoch: 1, cell: Cell(column: 1, row: 1), flow: 2),
            .ridge(epoch: 3, cell: Cell(column: 0, row: 1), height: 6, guardHeight: 7),
            .drainage(cell: Self.dam, drain: .toward(.east), target: .south, mismatches: 1, tolerance: 0),
            .depth(cell: Self.dam, height: 2, target: 4, tolerance: 1),
        ]
        let codes: [String] = ["flood", "ridge", "drainage", "depth"]
        let cells: [Cell] = [Cell(column: 1, row: 1), Cell(column: 0, row: 1), Self.dam, Self.dam]
        for index in 0..<levels.count {
            var play: Play = try Self.playing(levels[index])
            if cuts[index] {
                try Self.act(&play, .spillway(Self.dam))
                try Self.act(&play, .lower(Self.dam))
            }
            #expect(play.report.failure == failures[index])
            try Self.act(&play, .run)
            #expect(play.stage == .failed)
            #expect(play.failure == failures[index])
            #expect(play.failure?.code == codes[index])
            #expect(levels[index].failureDescription(play.failure!).contains(cells[index].words))
            #expect(play.actionsSpent == (cuts[index] ? 2 : 0))
            #expect(play.records.last!.kind == .run)
            #expect(play.records.last!.action == .run)
        }
        #expect(ridgeLevel.failureDescription(failures[1]) == "ridge (0, 1) worn to 6, below its guard 7, on epoch 3")
        var rained: Play = try Self.playing(floodLevel)
        try Self.act(&rained, .spillway(Self.dam))
        try Self.act(&rained, .lower(Self.dam))
        try Self.act(&rained, .rain(Cell(column: 1, row: 0)))
        try Self.act(&rained, .run)
        #expect(rained.failure == .drainage(cell: Self.dam, drain: .pit, target: .east, mismatches: 1, tolerance: 0))
    }

    // MARK: Validation order and refusals (FR-R02G2301-007, 012)

    @Test func theBudgetRefusesTheExactActionAndStillAllowsTheRun() throws {
        var play: Play = try Self.playing(try Self.hand(budget: 2))
        try Self.act(&play, .spillway(Self.dam))
        #expect(play.actionsLeft == 1)
        try Self.act(&play, .lower(Self.dam))
        #expect(play.actionsLeft == 0)
        #expect(Self.refusal(play, .act(.raise(Self.dam), nil)) == .budget)
        #expect(Self.refusal(play, .act(.lower(Self.dam), nil)) == .budget)
        #expect(Self.refusal(play, .act(.rain(Cell(column: 1, row: 0)), nil)) == .budget)
        #expect(Self.refusal(play, .act(.clearRain(Cell(column: 1, row: 0)), nil)) == .action("clear rain"))
        #expect(Self.refusal(play, .act(.raise(Cell(column: -1, row: 0)), nil)) == .action("cell"))
        #expect(Self.refusal(play, .act(.raise(Self.dam), "stale")) == .stale)
        try Self.act(&play, .run)
        #expect(play.stage == .won)
        #expect(play.actionsSpent == 2)
    }

    @Test func everyActionReasonIsReachableAndChangesNothing() throws {
        var play: Play = try Self.playing(try Self.hand(reserve: 0))
        let lockedCells: [Cell] = [
            Cell(column: -1, row: 0), Cell(column: 4, row: 1), Cell(column: 0, row: 4), Cell(column: 2, row: -1),
            Cell(column: 0, row: 1), Cell(column: 3, row: 1), Cell(column: 1, row: 1), Cell(column: 0, row: 0),
        ]
        for cell in lockedCells {
            #expect(Self.refusal(play, .act(.raise(cell), nil)) == .action("cell"))
            #expect(Self.refusal(play, .act(.lower(cell), nil)) == .action("cell"))
            #expect(Self.refusal(play, .act(.spillway(cell), nil)) == .action("cell"))
        }
        #expect(Self.refusal(play, .act(.raise(Cell(column: 0, row: 3)), nil)) == .action("ceiling"))
        #expect(Self.refusal(play, .act(.raise(Self.dam), nil)) == .action("reserve"))
        #expect(Self.refusal(play, .act(.lower(Cell(column: 1, row: 3)), nil)) == .action("floor"))
        #expect(Self.refusal(play, .act(.spillway(Cell(column: 1, row: 3)), nil)) == .action("floor"))
        #expect(Self.refusal(play, .act(.spillway(Cell(column: 2, row: 3)), nil)) == .action("floor"))
        let noRain: [Cell] = [
            Cell(column: -1, row: 0), Cell(column: 4, row: 0), Cell(column: 0, row: 4), Cell(column: 3, row: 1),
            Cell(column: 0, row: 1),
        ]
        for cell in noRain {
            #expect(Self.refusal(play, .act(.rain(cell), nil)) == .action("rain"))
        }
        #expect(Self.refusal(play, .act(.clearRain(Cell(column: 1, row: 0)), nil)) == .action("clear rain"))
        #expect(Self.refusal(play, .act(.clearRain(Cell(column: 0, row: 1)), nil)) == .action("clear rain"))
        #expect(Self.refusal(play, .undo) == .action("undo"))
        #expect(Self.refusal(play, .redo) == .action("redo"))

        try Self.act(&play, .rain(Cell(column: 1, row: 0)))
        #expect(Self.refusal(play, .act(.rain(Cell(column: 1, row: 0)), nil)) == .action("rain"))
        #expect(Self.refusal(play, .act(.rain(Cell(column: 2, row: 0)), nil)) == .action("cloud limit"))
        try Self.act(&play, .clearRain(Cell(column: 1, row: 0)))
        try Self.act(&play, .lower(Self.dam))
        #expect(play.level.reserveLeft(with: play.arrangement) == 1)
        try Self.act(&play, .raise(Self.dam))
        #expect(play.arrangement.edits.isEmpty)
        #expect(Self.refusal(play, .act(.raise(Self.dam), nil)) == .action("reserve"))
        try Self.act(&play, .spillway(Self.dam))
        try Self.act(&play, .lower(Cell(column: 2, row: 3)))
        #expect(Self.refusal(play, .act(.lower(Cell(column: 2, row: 3)), nil)) == .action("floor"))
        #expect(play.arrangement == Arrangement(edits: [Edit(cell: Self.dam, delta: -2),
                                                        Edit(cell: Cell(column: 2, row: 3), delta: -1)],
                                                clouds: []))
        #expect(play.actionsSpent == 6)
        #expect(play.records.map { $0.kind } == [.begin, .rain, .clearRain, .lower, .raise, .spillway, .lower])

        let limited: Play = try Self.playing(try Self.hand(maxClouds: 0))
        #expect(Self.refusal(limited, .act(.rain(Cell(column: 1, row: 0)), nil)) == .action("cloud limit"))
    }

    @Test func theStageIsRefusedInEveryStageButPlaying() throws {
        let plays: [Stage: Play] = try Self.plays(try Self.hand(tutorial: true))
        let actions: [Action] = [.raise(Self.dam), .lower(Self.dam), .spillway(Self.dam),
                                 .rain(Cell(column: 1, row: 0)), .clearRain(Cell(column: 1, row: 0)), .run]
        for stage in Stage.allCases where stage != .playing {
            let play: Play = plays[stage]!
            for action in actions {
                #expect(Self.refusal(play, .act(action, nil)) == .stage)
                #expect(Self.refusal(play, .act(action, "stale")) == .stage)
            }
            #expect(Self.refusal(play, .redo) == .stage)
            if stage != .failed {
                #expect(Self.refusal(play, .undo) == .stage)
            }
        }
        let playing: Play = plays[.playing]!
        #expect(Self.refusal(playing, .act(.raise(Cell(column: -1, row: 0)), "stale")) == .stale)
        #expect(Self.refusal(playing, .act(.run, "stale")) == .stale)
        #expect(Self.refusal(playing, .act(.spillway(Self.dam), nil)) == nil)
    }

    // MARK: Arrangement (FR-R02G2301-002)

    @Test func theEditsStaySortedWithOnePerCellAndTheCloudsStaySorted() throws {
        let level: Level = try Self.hand(maxClouds: 2, budget: 12)
        var play: Play = try Self.playing(level)
        try Self.act(&play, .lower(Cell(column: 2, row: 3)))
        try Self.act(&play, .raise(Cell(column: 1, row: 3)))
        try Self.act(&play, .spillway(Self.dam))
        try Self.act(&play, .raise(Cell(column: 1, row: 3)))
        #expect(play.arrangement.edits == [Edit(cell: Self.dam, delta: -2),
                                           Edit(cell: Cell(column: 1, row: 3), delta: 2),
                                           Edit(cell: Cell(column: 2, row: 3), delta: -1)])
        #expect(level.heights(with: play.arrangement)[1][2] == 8)
        #expect(level.heights(with: play.arrangement)[3] == [20, 2, 0, 10])
        #expect(level.reserveLeft(with: play.arrangement) == 5)
        try Self.act(&play, .lower(Cell(column: 1, row: 3)))
        try Self.act(&play, .lower(Cell(column: 1, row: 3)))
        #expect(play.arrangement.edits == [Edit(cell: Self.dam, delta: -2),
                                           Edit(cell: Cell(column: 2, row: 3), delta: -1)])
        try Self.act(&play, .rain(Cell(column: 2, row: 0)))
        try Self.act(&play, .rain(Cell(column: 1, row: 0)))
        #expect(play.arrangement.clouds == [Cell(column: 1, row: 0), Cell(column: 2, row: 0)])
        try Self.act(&play, .clearRain(Cell(column: 1, row: 0)))
        #expect(play.arrangement.clouds == [Cell(column: 2, row: 0)])
        #expect(play.report == Erosion.report(level, arrangement: play.arrangement))
        #expect(play.actionsSpent == 9)
        #expect(play.actionsLeft == 3)
    }

    // MARK: Fingerprint

    @Test func theFingerprintIsTheHashOfItsCanonicalText() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .spillway(Self.dam))
        try Self.act(&play, .lower(Self.dam))
        try Self.act(&play, .rain(Cell(column: 1, row: 0)))
        try Self.act(&play, .run)
        #expect(play.stage == .failed)
        let text: String = "{\"actions\":3,\"clouds\":[[1,0]],\"edits\":[[2,1,-3]],"
            + "\"failure\":\"drainage 2 1 pit 1 1 0\",\"level\":\"" + play.level.fingerprint
            + "\",\"schema\":1,\"stage\":\"failed\"}"
        #expect(play.fingerprint == StableHash.sha256Hex(Array(text.utf8)))
        #expect(Play.text(nil) == "none")
        #expect(Play.text(.flood(epoch: 1, cell: Cell(column: 1, row: 1), flow: 2)) == "flood 1 1 1 2")
        #expect(Play.text(.ridge(epoch: 3, cell: Cell(column: 0, row: 1), height: 6, guardHeight: 7))
                == "ridge 3 0 1 6 7")
        #expect(Play.text(.drainage(cell: Self.dam, drain: .toward(.east), target: .south, mismatches: 1,
                                    tolerance: 0)) == "drainage 2 1 toward 1 2 1 0")
        #expect(Play.text(.drainage(cell: Self.dam, drain: .outlet(0), target: .west, mismatches: 3, tolerance: 2))
                == "drainage 2 1 outlet 0 3 3 2")
        #expect(Play.text(.depth(cell: Self.dam, height: 2, target: 4, tolerance: 1)) == "depth 2 1 2 4 1")
        let other: Play = try Self.playing(try Self.hand(budget: 9))
        #expect(other.fingerprint != (try Self.playing(try Self.hand())).fingerprint)
    }

    // MARK: Undo and redo (FR-R02G2301-008)

    @Test func undoAndRedoRestoreExactFingerprints() throws {
        for fixture in Self.few {
            var play: Play = try Self.playing(fixture.level)
            var prints: [String] = [play.fingerprint]
            for action in fixture.actions where action != .run {
                try Self.act(&play, action)
                prints.append(play.fingerprint)
            }
            var index: Int = prints.count - 1
            while index > 0 {
                try play.undo()
                index -= 1
                #expect(play.fingerprint == prints[index])
                #expect(play.actionsSpent == index)
                #expect(play.report == Erosion.report(fixture.level, arrangement: play.arrangement))
            }
            #expect(play.arrangement == fixture.level.start)
            #expect(Self.refusal(play, .undo) == .action("undo"))
            for next in 1..<prints.count {
                try play.redo()
                #expect(play.fingerprint == prints[next])
            }
            #expect(Self.refusal(play, .redo) == .action("redo"))
            try Self.act(&play, .run)
            #expect(play.stage == .won)
        }
    }

    @Test func undoFromFailedReturnsToPlayingAndRedoFailsAgain() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .spillway(Self.dam))
        let beforeRun: String = play.fingerprint
        try Self.act(&play, .run)
        let afterRun: String = play.fingerprint
        #expect(play.stage == .failed)
        #expect(play.canUndo)
        #expect(!play.canRedo)
        try play.undo()
        #expect(play.stage == .playing)
        #expect(play.failure == nil)
        #expect(play.arrangement.edits == [Edit(cell: Self.dam, delta: -2)])
        #expect(play.actionsSpent == 1)
        #expect(play.fingerprint == beforeRun)
        #expect(play.records.last!.kind == .undo)
        try play.redo()
        #expect(play.stage == .failed)
        #expect(play.failure == .flood(epoch: 1, cell: Cell(column: 1, row: 1), flow: 2))
        #expect(play.fingerprint == afterRun)
        #expect(play.records.last!.kind == .redo)
        try play.undo()
        try Self.act(&play, .lower(Self.dam))
        #expect(!play.canRedo)
        #expect(Self.refusal(play, .redo) == .action("redo"))
        try Self.act(&play, .run)
        #expect(play.stage == .won)
        #expect(!play.canUndo)
        #expect(Self.refusal(play, .undo) == .stage)
        try play.handle(.showResult)
        #expect(play.stage == .result)
        #expect(play.records.map { $0.kind }
                == [.begin, .spillway, .run, .undo, .redo, .undo, .lower, .run, .showResult])
    }

    // MARK: Replay (FR-R02G2301-008; SC-R02G2301-002)

    /// A seeded random trace of up to 16 operations on `level`, refusals ignored; half the cells drawn from the
    /// editable cells, half anywhere on or just off the board.
    static func randomTrace(_ level: Level, _ random: inout SeededRandom) -> Play {
        var play = Play(level: level)
        try? play.handle(.begin)
        try? play.handle(.dismissTutorial)
        for _ in 0..<16 {
            let roll: Int = random.int(0...13)
            var cell = Cell(column: random.int(-1...level.width), row: random.int(-1...level.height))
            if random.int(0...1) == 0 && !level.editable.isEmpty {
                cell = level.editable[random.int(0...(level.editable.count - 1))]
            }
            switch roll {
            case 0, 1: try? act(&play, .raise(cell))
            case 2, 3: try? act(&play, .lower(cell))
            case 4: try? act(&play, .spillway(cell))
            case 5, 6: try? act(&play, .rain(cell))
            case 7:
                let placed: [Cell] = play.arrangement.clouds
                let target: Cell = placed.isEmpty ? cell : placed[random.int(0...(placed.count - 1))]
                try? act(&play, .clearRain(target))
            case 8, 9: try? act(&play, .run)
            case 10: try? play.undo()
            case 11: try? play.redo()
            case 12:
                try? play.handle(.pause)
                try? play.handle(.resume)
            default: try? play.handle(.showResult)
            }
        }
        return play
    }

    @Test func fiveHundredSeededTracesReplayToTheSameFingerprints() throws {
        var random = SeededRandom(seed: Self.seed)
        for index in 0..<500 {
            let level: Level = Self.fixtures[index].level
            let play: Play = Self.randomTrace(level, &random)
            #expect(play.records.first!.previous == Play(level: level).fingerprint)
            for r in 1..<play.records.count {
                #expect(play.records[r].previous == play.records[r - 1].next)
            }
            #expect(play.records.last!.next == play.fingerprint)
            let replayed: Play = try Play.replay(level: level, records: play.records)
            #expect(replayed.records == play.records)
            #expect(replayed.fingerprint == play.fingerprint)
            #expect(replayed.stage == play.stage)
            #expect(replayed.failure == play.failure)
            #expect(replayed.arrangement == play.arrangement)
            #expect(replayed.actionsSpent == play.actionsSpent)
        }
    }

    @Test func tamperedTracesAreRefused() throws {
        let level: Level = try Self.hand()
        var play: Play = try Self.playing(level)
        try Self.act(&play, .spillway(Self.dam))
        try Self.act(&play, .run)
        try play.undo()
        let records: [Record] = play.records
        #expect(try Play.replay(level: level, records: records) == play)

        func refusal(_ level: Level, _ records: [Record]) -> ErosionPainterError? {
            do {
                _ = try Play.replay(level: level, records: records)
            } catch {
                return error
            }
            return nil
        }
        let otherSeed: Level = try Self.hand(reserve: 5, seed: 7)
        #expect(refusal(otherSeed, records) == .malformed("chain 0"))
        let otherLevel: Level = try Self.hand(id: "other", seed: 8)
        #expect(refusal(otherLevel, records) == .malformed("seed 0"))

        var broken: [Record] = records
        let second: Record = broken[1]
        broken[1] = Record(schema: second.schema, levelSeed: second.levelSeed, index: second.index, kind: second.kind,
                           action: second.action, previous: "broken", next: second.next)
        #expect(refusal(level, broken) == .malformed("chain 1"))

        var reindexed: [Record] = records
        reindexed[1] = Record(schema: second.schema, levelSeed: second.levelSeed, index: 5, kind: second.kind,
                              action: second.action, previous: second.previous, next: second.next)
        #expect(refusal(level, reindexed) == .malformed("index 1"))

        var schemaChanged: [Record] = records
        schemaChanged[1] = Record(schema: 2, levelSeed: second.levelSeed, index: second.index, kind: second.kind,
                                  action: second.action, previous: second.previous, next: second.next)
        #expect(refusal(level, schemaChanged) == .malformed("schema 1"))

        var noAction: [Record] = records
        noAction[1] = Record(schema: second.schema, levelSeed: second.levelSeed, index: second.index,
                             kind: second.kind, action: nil, previous: second.previous, next: second.next)
        #expect(refusal(level, noAction) == .malformed("record 1"))

        var wrongKind: [Record] = records
        wrongKind[1] = Record(schema: second.schema, levelSeed: second.levelSeed, index: second.index,
                              kind: .lower, action: second.action, previous: second.previous, next: second.next)
        #expect(refusal(level, wrongKind) == .malformed("record 1"))

        var eventWithAction: [Record] = records
        let first: Record = records[0]
        eventWithAction[0] = Record(schema: first.schema, levelSeed: first.levelSeed, index: first.index,
                                    kind: first.kind, action: .run, previous: first.previous, next: first.next)
        #expect(refusal(level, eventWithAction) == .malformed("record 0"))

        var wrongNext: [Record] = records
        let last: Record = records[records.count - 1]
        wrongNext[records.count - 1] = Record(schema: last.schema, levelSeed: last.levelSeed, index: last.index,
                                              kind: last.kind, action: nil, previous: last.previous, next: "wrong")
        #expect(refusal(level, wrongNext) == .malformed("record \(records.count - 1)"))

        var otherAction: [Record] = records
        otherAction[1] = Record(schema: second.schema, levelSeed: second.levelSeed, index: second.index,
                                kind: second.kind, action: .spillway(Cell(column: 0, row: 3)),
                                previous: second.previous, next: second.next)
        #expect(refusal(level, otherAction) == .malformed("record 1"))
    }
}
