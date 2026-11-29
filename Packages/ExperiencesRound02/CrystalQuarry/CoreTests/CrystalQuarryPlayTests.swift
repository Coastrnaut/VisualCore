// CrystalQuarryPlayTests — feature 531 (R02-G24-01) T-R02G2401-004 (FR-R02G2401-002, 005 … 011, 014;
// SC-R02G2401-001, 002, 004; clarifications Q4, Q5; research R7, R11, R12). The play of a Crystal Quarry level: the
// full stage table of `handle(_:)` with the recorded event kinds and the tutorial flag; the 500 fixtures' known plans
// keep the report equal to the commit report after every action and win on the commit (SC-R02G2401-001); each failure
// named on the commit (`energy`, `gem` cleaved and carried, `collapse`, `buried`); the budget refusal on the exact
// action with the commit still allowed; unsplit and unlift never refund; the selection starts at the level's first
// plane, rotates through the directions present and is part of the fingerprint but not of the plan; the validation
// order stage, stale, action, budget, with every refusal reachable (each action reason, the budget, the stage in every
// stage, a stale fingerprint), spending nothing and leaving the play unchanged; the fingerprint is the SHA-256 of its
// canonical text; undo restores exact fingerprints, undo from failed returns to playing with the plan before the
// commit (recorded) and a redo commits again to the same failure, a won level is final, nothing but resume is accepted
// while paused, a new action clears redo; 500 seeded random traces replay to the same records, fingerprints and
// outcome, and tampered traces are refused. Explicit types, plain loops, short traces; each test well under 10 s; no
// clock.
//
// The hand level is the 6 × 4 level of `CrystalQuarryLevelTests`: chunks the four 3 × 2 quadrants named (0, 0),
// (3, 0), (0, 2) and (3, 2) (bedrock); nodes (1, 0) plain, (1, 1) target, (2, 1) plain, (4, 1) critical; seams 0
// (1, 0)–(1, 1), 1 critical (1, 1)–(2, 1), 2 (2, 1)–(4, 1); planes horizontal 1, vertical 1, 2 and 4, rising 2,
// falling 1 (horizontal 1 selected at first). Its known plan splits (0, 0) by horizontal 1 (cost 3) and lifts the top
// strip (0, 0).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import CrystalQuarryCore

@Suite struct CrystalQuarryPlayTests {
    typealias Play = CrystalQuarryPlay
    typealias Action = CrystalQuarryAction
    typealias Level = CrystalQuarryLevel
    typealias Cell = CrystalQuarryCell
    typealias Plane = CrystalQuarryPlane
    typealias Node = CrystalQuarryNode
    typealias Seam = CrystalQuarrySeam
    typealias Split = CrystalQuarrySplit
    typealias Plan = CrystalQuarryPlan
    typealias Record = CrystalQuarryRecord
    typealias Rock = CrystalQuarryRock
    typealias Failure = CrystalQuarryFailure
    typealias Stage = CrystalQuarryStage
    typealias Event = CrystalQuarryEvent

    /// The test seed of the feature.
    static let seed: UInt64 = 2_531

    /// The 500 fixtures of the feature seed, built once.
    static let fixtures: [CrystalQuarryFixture] = CrystalQuarryFixture.all(count: 500)

    /// The first 25 fixtures, built on their own so the shorter tests need not wait for all 500.
    static let few: [CrystalQuarryFixture] = CrystalQuarryFixture.all(count: 25)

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
    static func act(_ play: inout Play, _ action: Action) throws(CrystalQuarryError) {
        try play.apply(action, expecting: play.fingerprint)
    }

    /// Runs `operation` on a copy of `play`; returns the refusal (nil when accepted) and expects a refused copy to be
    /// unchanged.
    static func refusal(_ play: Play, _ operation: Operation) -> CrystalQuarryError? {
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
    static func playing(_ level: Level) throws(CrystalQuarryError) -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if level.tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// A cell.
    static func c(_ column: Int, _ row: Int) -> Cell { Cell(column: column, row: row) }

    /// Horizontal plane 1.
    static let h1 = Plane(direction: .horizontal, offset: 1)
    /// Vertical plane 1.
    static let v1 = Plane(direction: .vertical, offset: 1)
    /// Vertical plane 2.
    static let v2 = Plane(direction: .vertical, offset: 2)
    /// Vertical plane 4.
    static let v4 = Plane(direction: .vertical, offset: 4)
    /// Rising plane 2.
    static let r2 = Plane(direction: .rising, offset: 2)
    /// Falling plane 1.
    static let f1 = Plane(direction: .falling, offset: 1)
    /// The hand level's cleavage set.
    static let handPlanes: [Plane] = [h1, v1, v2, v4, r2, f1]

    /// The hand level (see the header) with the given energy, budget, planes, tutorial flag, id and seed.
    static func hand(energy: Int = 3, budget: Int = 6, planes: [Plane] = CrystalQuarryPlayTests.handPlanes,
                     tutorial: Bool = false, id: String = "hand", seed: UInt64 = 1) throws(CrystalQuarryError)
        -> Level {
        let seeds: [Cell] = [c(1, 0), c(4, 0), c(1, 3), c(4, 3)]
        let nodes: [Node] = [Node(cell: c(1, 0), kind: .plain), Node(cell: c(1, 1), kind: .target),
                             Node(cell: c(2, 1), kind: .plain), Node(cell: c(4, 1), kind: .critical)]
        let seams: [Seam] = [Seam(a: 0, b: 1, critical: false), Seam(a: 1, b: 2, critical: true),
                             Seam(a: 2, b: 3, critical: false)]
        return try Level(id: id, seed: seed, difficulty: 1, width: 6, height: 4, seeds: seeds, bedrock: [3],
                         nodes: nodes, seams: seams, planes: planes, energy: energy, budget: budget,
                         tutorial: tutorial)
    }

    /// The winning actions of the hand level: split (0, 0) by the selected horizontal 1, lift the top strip, commit.
    static let winningActions: [Action] = [.split(c(0, 0)), .lift(c(0, 0)), .commit]

    /// A play of `level` in each stage: loading, tutorial (when the level has one), playing, paused, won, failed and
    /// result (won from the known plan, failed from committing the start).
    static func plays(_ level: Level) throws(CrystalQuarryError) -> [Stage: Play] {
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
        try act(&failed, .commit)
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
        #expect(Self.refusal(tutorial, .act(.split(Self.c(0, 0)), nil)) == .stage)
        #expect(Self.refusal(tutorial, .act(.commit, nil)) == .stage)
        try tutorial.handle(.dismissTutorial)
        #expect(tutorial.stage == .playing)
        var kinds: [Record.Kind] = []
        for record in tutorial.records { kinds.append(record.kind) }
        #expect(kinds == [.begin, .dismissTutorial])

        var plain = Play(level: try Self.hand())
        #expect(plain.stage == .loading)
        #expect(plain.actionsSpent == 0)
        #expect(plain.failure == nil)
        #expect(plain.plan == plain.level.start)
        #expect(plain.selected == plain.level.planes[0])
        #expect(plain.selected == Self.h1)
        #expect(plain.report == plain.level.startReport)
        try plain.handle(.begin)
        #expect(plain.stage == .playing)
        #expect(Self.refusal(plain, .event(.dismissTutorial)) == .stage)
        #expect(plain.records.count == 1)
        #expect(plain.records[0].kind == .begin)
    }

    @Test func pauseRefusesEverythingButResume() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .split(Self.c(0, 0)))
        try play.undo()
        try play.handle(.pause)
        #expect(play.stage == .paused)
        let actions: [Action] = [.select(Self.v1), .rotate, .split(Self.c(0, 0)), .unsplit, .lift(Self.c(0, 0)),
                                 .unlift(Self.c(0, 0)), .commit]
        for action in actions {
            #expect(Self.refusal(play, .act(action, nil)) == .stage)
        }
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
        #expect(play.plan.splits == [Split(piece: Self.c(0, 0), plane: Self.h1)])
    }

    // MARK: Known plans (SC-R02G2401-001)

    @Test func theKnownPlansOfFiveHundredFixturesWinOnTheCommit() throws {
        #expect(Self.fixtures.count == 500)
        for fixture in Self.fixtures {
            var play = Play(level: fixture.level)
            #expect(play.report.wins == false)
            #expect(play.selected == fixture.level.planes[0])
            try play.handle(.begin)
            #expect(play.stage == (fixture.level.tutorial ? Stage.tutorial : Stage.playing))
            if fixture.level.tutorial { try play.handle(.dismissTutorial) }
            for action in fixture.actions {
                try Self.act(&play, action)
                if action != .commit {
                    #expect(play.report == Rock.report(fixture.level, plan: play.plan))
                }
            }
            #expect(play.stage == .won)
            #expect(play.failure == nil)
            #expect(play.plan == fixture.winning)
            #expect(play.actionsSpent == fixture.winningActions)
            #expect(play.actionsLeft == fixture.level.budget - fixture.winningActions)
            #expect(play.records.last!.kind == .commit)
            #expect(play.records.last!.action == .commit)
            #expect(Self.refusal(play, .undo) == .stage)
        }
    }

    @Test func theHandLevelWinsWithTheKnownPlan() throws {
        var play: Play = try Self.playing(try Self.hand())
        #expect(play.report.failure == .buried(node: 1))
        try Self.act(&play, .split(Self.c(1, 1)))
        #expect(play.plan.splits == [Split(piece: Self.c(0, 0), plane: Self.h1)], "the split stores the piece name")
        #expect(play.report.failure == .buried(node: 1))
        #expect(play.report.energyLeft == 0)
        try Self.act(&play, .lift(Self.c(2, 0)))
        #expect(play.plan.lifts == [Self.c(0, 0)], "the lift stores the piece name after the splits")
        #expect(play.report.wins)
        #expect(play.report == Rock.report(play.level, plan: Plan(splits: [Split(piece: Self.c(0, 0),
                                                                                 plane: Self.h1)],
                                                                  lifts: [Self.c(0, 0)])))
        try Self.act(&play, .commit)
        #expect(play.stage == .won)
        #expect(play.actionsSpent == 2)
        #expect(play.actionsLeft == 4)
        var kinds: [Record.Kind] = []
        for record in play.records { kinds.append(record.kind) }
        #expect(kinds == [.begin, .split, .lift, .commit])
    }

    // MARK: Failures (FR-R02G2401-005)

    @Test func eachFailureIsNamedOnTheCommit() throws {
        let rich: Level = try Self.hand()
        let poor: Level = try Self.hand(energy: 2)
        let levels: [Level] = [poor, rich, rich, rich, rich]
        let traces: [[Action]] = [
            [.split(Self.c(0, 0)), .lift(Self.c(0, 0))],
            [.select(Self.v2), .split(Self.c(0, 0))],
            [.lift(Self.c(3, 0))],
            [.select(Self.v4), .split(Self.c(3, 0)), .lift(Self.c(3, 0)), .lift(Self.c(0, 2))],
            [],
        ]
        let failures: [Failure] = [
            .energy(step: 0, plane: Self.h1, piece: Self.c(0, 0), cost: 3, energyLeft: 2),
            .cleaved(step: 0, seam: 1),
            .carried(piece: Self.c(3, 0), node: 3),
            .collapse(piece: Self.c(0, 0)),
            .buried(node: 1),
        ]
        let codes: [String] = ["energy", "gem", "gem", "collapse", "buried"]
        let spent: [Int] = [2, 1, 1, 3, 0]
        for index in 0..<levels.count {
            var play: Play = try Self.playing(levels[index])
            for action in traces[index] { try Self.act(&play, action) }
            #expect(play.report.failure == failures[index])
            try Self.act(&play, .commit)
            #expect(play.stage == .failed)
            #expect(play.failure == failures[index])
            #expect(play.failure?.code == codes[index])
            #expect(play.actionsSpent == spent[index])
            #expect(play.records.last!.kind == .commit)
            #expect(play.records.last!.action == .commit)
        }
        #expect(rich.failureDescription(failures[3]) == "piece (0, 0) unsupported")
        #expect(rich.failureDescription(failures[4]) == "target (1, 1) buried")
    }

    // MARK: Budget and no refund (FR-R02G2401-006, 007; research R11)

    @Test func theBudgetRefusesTheExactActionAndStillAllowsTheCommit() throws {
        var play: Play = try Self.playing(try Self.hand(budget: 2))
        try Self.act(&play, .split(Self.c(0, 0)))
        #expect(play.actionsLeft == 1)
        try Self.act(&play, .lift(Self.c(0, 0)))
        #expect(play.actionsLeft == 0)
        #expect(Self.refusal(play, .act(.split(Self.c(3, 0)), nil)) == .budget)
        #expect(Self.refusal(play, .act(.lift(Self.c(0, 2)), nil)) == .budget)
        #expect(Self.refusal(play, .act(.lift(Self.c(4, 3)), nil)) == .action("bedrock"))
        #expect(Self.refusal(play, .act(.split(Self.c(-1, 0)), nil)) == .action("cell"))
        #expect(Self.refusal(play, .act(.split(Self.c(3, 0)), "stale")) == .stale)
        #expect(Self.refusal(play, .act(.select(Self.v4), nil)) == nil, "selecting spends nothing")
        #expect(Self.refusal(play, .act(.rotate, nil)) == nil, "rotating spends nothing")
        #expect(Self.refusal(play, .act(.unlift(Self.c(0, 0)), nil)) == nil, "removing spends nothing")
        try Self.act(&play, .commit)
        #expect(play.stage == .won)
        #expect(play.actionsSpent == 2)
    }

    @Test func unsplitAndUnliftNeverRefund() throws {
        var play: Play = try Self.playing(try Self.hand(budget: 3))
        try Self.act(&play, .split(Self.c(0, 0)))
        try Self.act(&play, .lift(Self.c(0, 0)))
        try Self.act(&play, .unlift(Self.c(0, 0)))
        try Self.act(&play, .unsplit)
        #expect(play.plan == play.level.start)
        #expect(play.report == play.level.startReport)
        #expect(play.actionsSpent == 2)
        #expect(play.actionsLeft == 1)
        try Self.act(&play, .split(Self.c(0, 0)))
        #expect(Self.refusal(play, .act(.lift(Self.c(0, 0)), nil)) == .budget)
        try Self.act(&play, .commit)
        #expect(play.failure == .buried(node: 1))
    }

    // MARK: Selection (research R12)

    @Test func theSelectionRotatesThroughTheDirectionsAndIsNotPartOfThePlan() throws {
        var play: Play = try Self.playing(try Self.hand())
        let order: [Plane] = [Self.v1, Self.r2, Self.f1, Self.h1]
        for plane in order {
            let before: String = play.fingerprint
            try Self.act(&play, .rotate)
            #expect(play.selected == plane)
            #expect(play.fingerprint != before)
            #expect(play.plan == play.level.start)
            #expect(play.actionsSpent == 0)
        }
        try Self.act(&play, .select(Self.v4))
        try Self.act(&play, .rotate)
        #expect(play.selected == Self.r2, "rotate takes the first plane of the next direction")
        try Self.act(&play, .select(Self.v2))
        try Self.act(&play, .split(Self.c(0, 0)))
        #expect(play.plan.splits == [Split(piece: Self.c(0, 0), plane: Self.v2)], "a split uses the selected plane")

        let noTutorial: Play = try Self.playing(try Self.hand())
        var selected: Play = noTutorial
        try Self.act(&selected, .select(Self.v1))
        #expect(selected.plan == noTutorial.plan)
        #expect(selected.report == noTutorial.report)
        #expect(selected.fingerprint != noTutorial.fingerprint, "the selection is part of the fingerprint")
        #expect(selected.records.last!.kind == .select)

        let skipping: Play = try Self.playing(try Self.hand(planes: [Self.h1, Self.f1, Self.v2]))
        var rotated: Play = skipping
        try Self.act(&rotated, .rotate)
        #expect(rotated.selected == Self.v2)
        try Self.act(&rotated, .rotate)
        #expect(rotated.selected == Self.f1, "a direction not in the set is skipped")
        try Self.act(&rotated, .rotate)
        #expect(rotated.selected == Self.h1, "falling wraps to horizontal")
    }

    // MARK: Validation order and refusals (FR-R02G2401-006 … 009)

    @Test func everyActionReasonIsReachableAndChangesNothing() throws {
        var play: Play = try Self.playing(try Self.hand())
        let offLattice: [Cell] = [Self.c(-1, 0), Self.c(6, 0), Self.c(0, 4), Self.c(0, -1)]
        for cell in offLattice {
            #expect(Self.refusal(play, .act(.split(cell), nil)) == .action("cell"))
            #expect(Self.refusal(play, .act(.lift(cell), nil)) == .action("cell"))
            #expect(Self.refusal(play, .act(.unlift(cell), nil)) == .action("cell"))
        }
        #expect(Self.refusal(play, .act(.select(Plane(direction: .horizontal, offset: 2)), nil)) == .action("plane"))
        #expect(Self.refusal(play, .act(.select(Self.h1), nil)) == .action("selected"))
        #expect(Self.refusal(play, .act(.split(Self.c(4, 3)), nil)) == .action("bedrock"))
        #expect(Self.refusal(play, .act(.lift(Self.c(5, 2)), nil)) == .action("bedrock"))
        #expect(Self.refusal(play, .act(.unsplit, nil)) == .action("unsplit"))
        #expect(Self.refusal(play, .act(.unlift(Self.c(0, 0)), nil)) == .action("not lifted"))
        #expect(Self.refusal(play, .undo) == .action("undo"))
        #expect(Self.refusal(play, .redo) == .action("redo"))

        try Self.act(&play, .select(Self.v4))
        #expect(Self.refusal(play, .act(.split(Self.c(0, 0)), nil)) == .action("empty side"))
        try Self.act(&play, .select(Self.h1))
        try Self.act(&play, .split(Self.c(0, 0)))
        #expect(Self.refusal(play, .act(.split(Self.c(2, 0)), nil)) == .action("repeated"))
        try Self.act(&play, .lift(Self.c(0, 0)))
        #expect(Self.refusal(play, .act(.lift(Self.c(2, 0)), nil)) == .action("lifted"))
        #expect(Self.refusal(play, .act(.split(Self.c(1, 0)), nil)) == .action("lifted"))
        #expect(Self.refusal(play, .act(.unsplit, nil)) == .action("unsplit lifted"))
        #expect(Self.refusal(play, .act(.unlift(Self.c(1, 1)), nil)) == .action("not lifted"))
        try Self.act(&play, .unlift(Self.c(1, 0)))
        try Self.act(&play, .lift(Self.c(3, 0)))
        #expect(Self.refusal(play, .act(.unsplit, nil)) == nil, "a lift of another piece does not block the unsplit")
        try Self.act(&play, .unsplit)
        #expect(play.plan == Plan(splits: [], lifts: [Self.c(3, 0)]))
        #expect(play.actionsSpent == 3)
        var kinds: [Record.Kind] = []
        for record in play.records { kinds.append(record.kind) }
        #expect(kinds == [.begin, .select, .select, .split, .lift, .unlift, .lift, .unsplit])

        let oneDirection: Play = try Self.playing(try Self.hand(planes: [Self.v1, Self.v2]))
        #expect(oneDirection.selected == Self.v1)
        #expect(Self.refusal(oneDirection, .act(.rotate, nil)) == .action("rotate"))
        #expect(Self.refusal(oneDirection, .act(.select(Self.v2), nil)) == nil)
        #expect(throws: CrystalQuarryError.action("commit")) {
            _ = try Play.changed(oneDirection.level, plan: oneDirection.plan, selected: oneDirection.selected,
                                 by: .commit)
        }
    }

    @Test func theStageIsRefusedInEveryStageButPlaying() throws {
        let plays: [Stage: Play] = try Self.plays(try Self.hand(tutorial: true))
        let actions: [Action] = [.select(Self.v1), .rotate, .split(Self.c(0, 0)), .unsplit, .lift(Self.c(0, 0)),
                                 .unlift(Self.c(0, 0)), .commit]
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
        #expect(Self.refusal(playing, .act(.split(Self.c(-1, 0)), "stale")) == .stale)
        #expect(Self.refusal(playing, .act(.commit, "stale")) == .stale)
        #expect(Self.refusal(playing, .act(.split(Self.c(0, 0)), nil)) == nil)
    }

    // MARK: Fingerprint (research R14)

    @Test func theFingerprintIsTheHashOfItsCanonicalText() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .split(Self.c(0, 0)))
        try Self.act(&play, .lift(Self.c(3, 0)))
        try Self.act(&play, .select(Self.f1))
        try Self.act(&play, .commit)
        #expect(play.stage == .failed)
        let text: String = "{\"actions\":2,\"failure\":\"carried 3 0 3\",\"level\":\"" + play.level.fingerprint
            + "\",\"lifts\":[[3,0]],\"schema\":1,\"selected\":[3,1],\"splits\":[[0,0,0,1]],\"stage\":\"failed\"}"
        #expect(play.fingerprint == StableHash.sha256Hex(Array(text.utf8)))
        #expect(Play.text(nil) == "none")
        #expect(Play.text(.energy(step: 0, plane: Self.h1, piece: Self.c(0, 0), cost: 3, energyLeft: 2))
                == "energy 0 0 1 0 0 3 2")
        #expect(Play.text(.energy(step: 1, plane: Plane(direction: .falling, offset: -2), piece: Self.c(4, 2),
                                  cost: 5, energyLeft: -1)) == "energy 1 3 -2 4 2 5 -1")
        #expect(Play.text(.cleaved(step: 0, seam: 1)) == "cleaved 0 1")
        #expect(Play.text(.carried(piece: Self.c(3, 0), node: 3)) == "carried 3 0 3")
        #expect(Play.text(.collapse(piece: Self.c(0, 2))) == "collapse 0 2")
        #expect(Play.text(.buried(node: 1)) == "buried 1")
        let other: Play = try Self.playing(try Self.hand(budget: 7))
        #expect(other.fingerprint != (try Self.playing(try Self.hand())).fingerprint)
    }

    // MARK: Undo and redo (FR-R02G2401-008)

    @Test func undoAndRedoRestoreExactFingerprints() throws {
        for fixture in Self.few {
            var play: Play = try Self.playing(fixture.level)
            var prints: [String] = [play.fingerprint]
            var plans: [Plan] = [play.plan]
            var spent: [Int] = [0]
            for action in fixture.actions where action != .commit {
                try Self.act(&play, action)
                prints.append(play.fingerprint)
                plans.append(play.plan)
                spent.append(play.actionsSpent)
            }
            var index: Int = prints.count - 1
            while index > 0 {
                try play.undo()
                index -= 1
                #expect(play.fingerprint == prints[index])
                #expect(play.plan == plans[index])
                #expect(play.actionsSpent == spent[index])
                #expect(play.report == Rock.report(fixture.level, plan: play.plan))
            }
            #expect(play.plan == fixture.level.start)
            #expect(play.selected == fixture.level.planes[0])
            #expect(Self.refusal(play, .undo) == .action("undo"))
            for next in 1..<prints.count {
                try play.redo()
                #expect(play.fingerprint == prints[next])
            }
            #expect(Self.refusal(play, .redo) == .action("redo"))
            try Self.act(&play, .commit)
            #expect(play.stage == .won)
        }
    }

    @Test func undoFromFailedReturnsToPlayingAndRedoFailsAgain() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .split(Self.c(0, 0)))
        let beforeCommit: String = play.fingerprint
        try Self.act(&play, .commit)
        let afterCommit: String = play.fingerprint
        #expect(play.stage == .failed)
        #expect(play.failure == .buried(node: 1))
        #expect(play.canUndo)
        #expect(!play.canRedo)
        try play.undo()
        #expect(play.stage == .playing)
        #expect(play.failure == nil)
        #expect(play.plan.splits == [Split(piece: Self.c(0, 0), plane: Self.h1)])
        #expect(play.actionsSpent == 1)
        #expect(play.fingerprint == beforeCommit)
        #expect(play.records.last!.kind == .undo)
        try play.redo()
        #expect(play.stage == .failed)
        #expect(play.failure == .buried(node: 1))
        #expect(play.fingerprint == afterCommit)
        #expect(play.records.last!.kind == .redo)
        try play.undo()
        try Self.act(&play, .lift(Self.c(0, 0)))
        #expect(!play.canRedo)
        #expect(Self.refusal(play, .redo) == .action("redo"))
        try Self.act(&play, .commit)
        #expect(play.stage == .won)
        #expect(!play.canUndo)
        #expect(Self.refusal(play, .undo) == .stage)
        try play.handle(.showResult)
        #expect(play.stage == .result)
        var kinds: [Record.Kind] = []
        for record in play.records { kinds.append(record.kind) }
        #expect(kinds == [.begin, .split, .commit, .undo, .redo, .undo, .lift, .commit, .showResult])
    }

    @Test func undoRestoresTheSelection() throws {
        var play: Play = try Self.playing(try Self.hand())
        let start: String = play.fingerprint
        try Self.act(&play, .rotate)
        try Self.act(&play, .select(Self.v4))
        try play.undo()
        #expect(play.selected == Self.v1)
        try play.undo()
        #expect(play.selected == Self.h1)
        #expect(play.fingerprint == start)
        try play.redo()
        #expect(play.selected == Self.v1)
    }

    // MARK: Replay (FR-R02G2401-008; SC-R02G2401-002)

    /// A seeded random trace of up to 20 operations on `level`, refusals ignored; cells drawn half from the current
    /// piece names and half anywhere on or just off the lattice.
    static func randomTrace(_ level: Level, _ random: inout SeededRandom) -> Play {
        var play = Play(level: level)
        try? play.handle(.begin)
        try? play.handle(.dismissTutorial)
        for _ in 0..<20 {
            let roll: Int = random.int(0...15)
            var cell = Cell(column: random.int(-1...level.width), row: random.int(-1...level.height))
            let names: [Cell] = play.report.pieceNames
            if random.int(0...1) == 0 && !names.isEmpty { cell = names[random.int(0...(names.count - 1))] }
            switch roll {
            case 0, 1:
                var plane: Plane = level.planes[random.int(0...(level.planes.count - 1))]
                if random.int(0...4) == 0 { plane = Plane(direction: .horizontal, offset: 0) }
                try? act(&play, .select(plane))
            case 2: try? act(&play, .rotate)
            case 3, 4, 5: try? act(&play, .split(cell))
            case 6: try? act(&play, .unsplit)
            case 7, 8: try? act(&play, .lift(cell))
            case 9:
                let lifted: [Cell] = play.plan.lifts
                let target: Cell = lifted.isEmpty ? cell : lifted[random.int(0...(lifted.count - 1))]
                try? act(&play, .unlift(target))
            case 10: try? act(&play, .commit)
            case 11, 12: try? play.undo()
            case 13: try? play.redo()
            case 14:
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
            #expect(replayed.plan == play.plan)
            #expect(replayed.selected == play.selected)
            #expect(replayed.actionsSpent == play.actionsSpent)
            #expect(replayed.report == play.report)
        }
    }

    /// The refusal of replaying `records` on `level`, or nil when the replay is accepted.
    static func replayRefusal(_ level: Level, _ records: [Record]) -> CrystalQuarryError? {
        do {
            _ = try Play.replay(level: level, records: records)
        } catch {
            return error
        }
        return nil
    }

    /// `record` with the given fields replaced.
    static func changed(_ record: Record, schema: Int? = nil, index: Int? = nil, kind: Record.Kind? = nil,
                        action: Action?? = nil, previous: String? = nil, next: String? = nil) -> Record {
        Record(schema: schema ?? record.schema, levelSeed: record.levelSeed, index: index ?? record.index,
               kind: kind ?? record.kind, action: action ?? record.action, previous: previous ?? record.previous,
               next: next ?? record.next)
    }

    @Test func tamperedTracesAreRefused() throws {
        let level: Level = try Self.hand()
        var play: Play = try Self.playing(level)
        try Self.act(&play, .split(Self.c(0, 0)))
        try Self.act(&play, .commit)
        try play.undo()
        let records: [Record] = play.records
        #expect(try Play.replay(level: level, records: records) == play)

        let otherBudget: Level = try Self.hand(budget: 7, seed: 1)
        #expect(Self.replayRefusal(otherBudget, records) == .malformed("chain 0"))
        let otherSeed: Level = try Self.hand(id: "other", seed: 8)
        #expect(Self.replayRefusal(otherSeed, records) == .malformed("seed 0"))

        let second: Record = records[1]
        var broken: [Record] = records
        broken[1] = Self.changed(second, previous: "broken")
        #expect(Self.replayRefusal(level, broken) == .malformed("chain 1"))

        var reindexed: [Record] = records
        reindexed[1] = Self.changed(second, index: 5)
        #expect(Self.replayRefusal(level, reindexed) == .malformed("index 1"))

        var schemaChanged: [Record] = records
        schemaChanged[1] = Self.changed(second, schema: 2)
        #expect(Self.replayRefusal(level, schemaChanged) == .malformed("schema 1"))

        var noAction: [Record] = records
        let none: Action? = nil
        noAction[1] = Self.changed(second, action: .some(none))
        #expect(Self.replayRefusal(level, noAction) == .malformed("record 1"))

        var wrongKind: [Record] = records
        wrongKind[1] = Self.changed(second, kind: .lift)
        #expect(Self.replayRefusal(level, wrongKind) == .malformed("record 1"))

        var eventWithAction: [Record] = records
        eventWithAction[0] = Self.changed(records[0], action: .some(Action.commit))
        #expect(Self.replayRefusal(level, eventWithAction) == .malformed("record 0"))

        var wrongNext: [Record] = records
        let lastIndex: Int = records.count - 1
        wrongNext[lastIndex] = Self.changed(records[lastIndex], next: "wrong")
        #expect(Self.replayRefusal(level, wrongNext) == .malformed("record \(lastIndex)"))

        var otherAction: [Record] = records
        otherAction[1] = Self.changed(second, action: .some(Action.split(Self.c(3, 0))))
        #expect(Self.replayRefusal(level, otherAction) == .malformed("record 1"))

        var refusedAction: [Record] = records
        refusedAction[1] = Self.changed(second, action: .some(Action.split(Self.c(4, 3))))
        #expect(Self.replayRefusal(level, refusedAction) == .action("bedrock"))
    }

    // MARK: Stored records

    @Test func recordsRoundTripThroughJSON() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .rotate)
        try Self.act(&play, .select(Self.h1))
        for action in Self.winningActions { try Self.act(&play, action) }
        let data: Data = try JSONEncoder().encode(play.records)
        let decoded: [Record] = try JSONDecoder().decode([Record].self, from: data)
        #expect(decoded == play.records)
        #expect(try Play.replay(level: play.level, records: decoded) == play)
    }
}
