// StarlightSurveyorsPlayTests — feature 541 (R02-G25-01) T-R02G2501-004 (agent B) (FR-R02G2501-005 … 008, 011, 014;
// SC-R02G2501-001, 002, 004; clarifications Q3, Q4; research R9 … R11). The play of a Starlight Surveyors level: the
// full stage table of `handle(_:)` with the recorded event kinds and the tutorial flag; the known pose sequences of 500
// seeded fixtures keep the report equal to the judge's report after every action and win on the commit
// (SC-R02G2501-001); `viewport` (depth and edge), `aperture`, `glare` and `unfinished` each named on the commit with
// checkpoint, star, lens and value; one unit beyond the right edge fails with overshoot 1/(4d); a star on the near
// plane fails `viewport`; the budget refusal on the exact turn or zoom with lock, unlock and commit still allowed; the
// validation order stage, stale, action, budget, with every refusal reachable, spending nothing and leaving the play
// unchanged; x and z wrap, y stops at ±17; the fingerprint is the SHA-256 of its canonical text (research R11); undo
// restores exact fingerprints, undo from failed returns to playing with the pose and locks before the commit and a redo
// commits again to the same failure, a won level is final, nothing but resume is accepted while paused, a new action
// clears redo; 500 seeded random traces replay to the same records, fingerprints and outcome, and tampered traces are
// refused. Explicit types, plain loops, short traces; each test well under 10 s; no clock. Seed 2_541.
//
// The hand level (all at pose (0, 0, 0), where the camera coordinates equal the star directions exactly): stars
// 1 designated (100, 0, 400), 2 bright (50, 0, 100), 3 designated (0, 0, 300) and, in the glaring variant, 4 bright
// (101, 0, 400); lenses 1 (128, 0, r 16) and 2 (0, 0, r 16); near 16; zooms 4 and 8 (start 4); gimbals x and y
// turnable; checkpoint 1 pairs star 1 with lens 1, checkpoint 2 star 3 with lens 2. At zoom 4 star 1 projects to
// u = 1/4, N = 25600² against (400·16)² (aperture, residual 1/16 of 1/256 allowed); at zoom 8 it projects to u = 1/2,
// the centre of lens 1 (N = 0), star 3 stays at the centre of lens 2 and star 2 lies outside both lenses, so the known
// sequence is zoom up, lock, lock, commit. Star 4 projects inside lens 1 at zoom 8 (N = 512² = 262144, residual
// 1/40000) and glares. The edge level: a designated star (101·dx, 101·dy, 126), a plain star (0, −300, 500), one lens
// (200·dx, 200·dy, r 56), zooms 4 and 5 (start 5), gimbal y turnable: at zoom 5, 5·101 = 505 = 4·126 + 1, one unit
// beyond the edge (overshoot 1/504); at zoom 4 the star sits inside the lens. With near 126 the star lies on the near
// plane (depth 126, not beyond near 126).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsPlayTests {
    typealias Play = StarlightSurveyorsPlay
    typealias Action = StarlightSurveyorsAction
    typealias Level = StarlightSurveyorsLevel
    typealias Pose = StarlightSurveyorsPose
    typealias Star = StarlightSurveyorsStar
    typealias Lens = StarlightSurveyorsLens
    typealias Pair = StarlightSurveyorsPair
    typealias Axis = StarlightSurveyorsAxis
    typealias Fraction = StarlightSurveyorsFraction
    typealias Record = StarlightSurveyorsRecord
    typealias Sky = StarlightSurveyorsSky
    typealias Failure = StarlightSurveyorsFailure
    typealias Stage = StarlightSurveyorsStage
    typealias Event = StarlightSurveyorsEvent
    typealias Fixture = StarlightSurveyorsFixture

    /// The test seed of the feature.
    static let seed: UInt64 = 2_541

    /// The 500 fixtures of the feature seed, built once.
    static let fixtures: [Fixture] = Fixture.all(count: 500)

    /// The first 25 fixtures, built on their own so the shorter tests need not wait for all 500.
    static let few: [Fixture] = Fixture.all(count: 25)

    /// The known pose of each checkpoint of `fixture`, in checkpoint order (the fixture's winning pose sequence).
    static func knownPoses(_ fixture: Fixture) -> [Pose] { fixture.locks }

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
    static func act(_ play: inout Play, _ action: Action) throws(StarlightSurveyorsError) {
        try play.apply(action, expecting: play.fingerprint)
    }

    /// Runs `operation` on a copy of `play`; returns the refusal (nil when accepted) and expects a refused copy to be
    /// unchanged.
    static func refusal(_ play: Play, _ operation: Operation) -> StarlightSurveyorsError? {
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
    static func playing(_ level: Level) throws(StarlightSurveyorsError) -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if level.tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The record kinds of `play`, in order.
    static func kinds(_ play: Play) -> [Record.Kind] {
        var kinds: [Record.Kind] = []
        for record in play.records { kinds.append(record.kind) }
        return kinds
    }

    /// The turns of one gimbal from `from` to `to` by the shorter way (x and z wrap modulo 72; y never wraps).
    static func turns(_ axis: Axis, from: Int, to: Int) -> [Action] {
        var actions: [Action] = []
        var delta: Int = to - from
        if axis != .y {
            delta = ((delta % 72) + 72) % 72
            if delta > 36 { delta -= 72 }
        }
        let step: StarlightSurveyorsStep = delta < 0 ? .down : .up
        var count: Int = abs(delta)
        while count > 0 {
            actions.append(.turn(axis, step))
            count -= 1
        }
        return actions
    }

    /// The actions that walk from the level's start to each pose of `poses` in turn (gimbals x, y, z, then the zoom
    /// along the level's list), lock each and commit.
    static func path(_ level: Level, poses: [Pose]) -> [Action] {
        var actions: [Action] = []
        var current: Pose = level.start
        for pose in poses {
            actions.append(contentsOf: turns(.x, from: current.x, to: pose.x))
            actions.append(contentsOf: turns(.y, from: current.y, to: pose.y))
            actions.append(contentsOf: turns(.z, from: current.z, to: pose.z))
            let from: Int = level.zooms.firstIndex(of: current.zoom) ?? 0
            let to: Int = level.zooms.firstIndex(of: pose.zoom) ?? 0
            var index: Int = from
            while index != to {
                actions.append(.zoom(to > index ? .up : .down))
                index += to > index ? 1 : -1
            }
            actions.append(.lock)
            current = pose
        }
        actions.append(.commit)
        return actions
    }

    /// The hand level (see the header) with the given budget, tutorial flag, turnable gimbals, id, seed and the
    /// glaring bright star 4.
    static func hand(budget: Int = 6, tutorial: Bool = false, turnable: [Axis] = [.x, .y], id: String = "hand",
                     seed: UInt64 = 1, glaring: Bool = false) throws(StarlightSurveyorsError) -> Level {
        var stars: [Star] = [Star(x: 100, y: 0, z: 400, kind: .designated), Star(x: 50, y: 0, z: 100, kind: .bright),
                             Star(x: 0, y: 0, z: 300, kind: .designated)]
        if glaring { stars.append(Star(x: 101, y: 0, z: 400, kind: .bright)) }
        let lenses: [Lens] = [Lens(x: 128, y: 0, radius: 16), Lens(x: 0, y: 0, radius: 16)]
        let checkpoints: [[Pair]] = [[Pair(star: 0, lens: 0)], [Pair(star: 2, lens: 1)]]
        return try Level(id: id, seed: seed, difficulty: 1, stars: stars, lenses: lenses, near: 16, zooms: [4, 8],
                         zoom: 4, start: (x: 0, y: 0, z: 0), turnable: turnable, checkpoints: checkpoints,
                         budget: budget, tutorial: tutorial)
    }

    /// The edge level (see the header) for the direction (dx, dy) and the near depth.
    static func edge(dx: Int, dy: Int, near: Int = 16) throws(StarlightSurveyorsError) -> Level {
        let stars: [Star] = [Star(x: 101 * dx, y: 101 * dy, z: 126, kind: .designated),
                             Star(x: 0, y: -300, z: 500, kind: .plain)]
        let lenses: [Lens] = [Lens(x: 200 * dx, y: 200 * dy, radius: 56)]
        return try Level(id: "edge", seed: 2, difficulty: 1, stars: stars, lenses: lenses, near: near, zooms: [4, 5],
                         zoom: 5, start: (x: 0, y: 0, z: 0), turnable: [.y], checkpoints: [[Pair(star: 0, lens: 0)]],
                         budget: 3, tutorial: false)
    }

    /// The known winning actions of the hand level: zoom up, lock both checkpoints, commit.
    static let winningActions: [Action] = [.zoom(.up), .lock, .lock, .commit]

    /// Every action, for stage refusals.
    static let everyAction: [Action] = [.turn(.x, .up), .turn(.y, .down), .turn(.z, .up), .zoom(.up), .zoom(.down),
                                        .lock, .unlock, .commit]

    /// A play of `level` in each stage: loading, tutorial (when the level has one), playing, paused, won, failed and
    /// result (won from the known sequence, failed from committing the start).
    static func plays(_ level: Level) throws(StarlightSurveyorsError) -> [Stage: Play] {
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
        #expect(Self.refusal(tutorial, .act(.zoom(.up), nil)) == .stage)
        #expect(Self.refusal(tutorial, .act(.commit, nil)) == .stage)
        try tutorial.handle(.dismissTutorial)
        #expect(tutorial.stage == .playing)
        #expect(Self.kinds(tutorial) == [.begin, .dismissTutorial])

        var plain = Play(level: try Self.hand())
        #expect(plain.stage == .loading)
        #expect(plain.actionsSpent == 0)
        #expect(plain.actionsLeft == 6)
        #expect(plain.failure == nil)
        #expect(plain.pose == plain.level.start)
        #expect(plain.pose == Pose(x: 0, y: 0, z: 0, zoom: 4))
        #expect(plain.locks.isEmpty)
        #expect(plain.report == plain.level.startReport)
        #expect(plain.report == Sky.report(plain.level, pose: plain.level.start, locks: []))
        #expect(!plain.canUndo)
        #expect(!plain.canRedo)
        try plain.handle(.begin)
        #expect(plain.stage == .playing)
        #expect(Self.refusal(plain, .event(.dismissTutorial)) == .stage)
        #expect(plain.records.count == 1)
        #expect(plain.records[0].kind == .begin)
    }

    @Test func pauseRefusesEverythingButResume() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .zoom(.up))
        try play.undo()
        try play.handle(.pause)
        #expect(play.stage == .paused)
        for action in Self.everyAction {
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
        #expect(play.pose.zoom == 8)
    }

    // MARK: Known pose sequences (SC-R02G2501-001)

    @Test func theKnownPoseSequencesOfFiveHundredFixturesWinOnTheCommit() throws {
        #expect(Self.fixtures.count == 500)
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            let poses: [Pose] = Self.knownPoses(fixture)
            #expect(poses.count == level.checkpoints.count)
            var play = Play(level: level)
            #expect(play.report.wins == false)
            try play.handle(.begin)
            #expect(play.stage == (level.tutorial ? Stage.tutorial : Stage.playing))
            if level.tutorial { try play.handle(.dismissTutorial) }
            let actions: [Action] = Self.path(level, poses: poses)
            for action in actions {
                try Self.act(&play, action)
                if action != .commit {
                    #expect(play.report == Sky.report(level, pose: play.pose, locks: play.locks))
                }
            }
            #expect(play.stage == .won)
            #expect(play.failure == nil)
            #expect(play.locks == poses)
            #expect(play.actionsSpent <= level.budget)
            #expect(play.actionsLeft == level.budget - play.actionsSpent)
            #expect(play.records.last!.kind == .commit)
            #expect(play.records.last!.action == .commit)
            #expect(Self.refusal(play, .undo) == .stage)
        }
    }

    @Test func theHandLevelWinsWithTheKnownSequence() throws {
        var play: Play = try Self.playing(try Self.hand())
        #expect(play.report.failure == .unfinished(checkpoint: 0, locked: 0, total: 2))
        #expect(play.report.preview != nil)
        try Self.act(&play, .zoom(.up))
        #expect(play.pose == Pose(x: 0, y: 0, z: 0, zoom: 8))
        try Self.act(&play, .lock)
        #expect(play.locks == [Pose(x: 0, y: 0, z: 0, zoom: 8)])
        #expect(play.report.failure == .unfinished(checkpoint: 1, locked: 1, total: 2))
        try Self.act(&play, .lock)
        #expect(play.locks.count == 2)
        #expect(play.report.wins)
        #expect(play.report.failure == nil)
        #expect(play.report.preview == nil)
        #expect(play.report.checkpoints.count == 2)
        try Self.act(&play, .commit)
        #expect(play.stage == .won)
        #expect(play.actionsSpent == 1)
        #expect(play.actionsLeft == 5)
        #expect(Self.kinds(play) == [.begin, .zoom, .lock, .lock, .commit])
    }

    // MARK: Failures (FR-R02G2501-005; clarification Q3)

    @Test func eachFailureIsNamedOnTheCommitWithCheckpointStarLensAndValue() throws {
        let hand: Level = try Self.hand()
        let glaring: Level = try Self.hand(glaring: true)
        let right: Level = try Self.edge(dx: 1, dy: 0)
        let onNear: Level = try Self.edge(dx: 1, dy: 0, near: 126)
        let levels: [Level] = [hand, hand, glaring, right, onNear]
        let traces: [[Action]] = [
            [.lock, .lock],
            [.zoom(.up), .lock],
            [.zoom(.up), .lock, .lock],
            [.lock],
            [.zoom(.down), .lock],
        ]
        let failures: [Failure] = [
            .aperture(checkpoint: 0, star: 0, lens: 0, residual: Fraction(1, 16), allowed: Fraction(1, 256)),
            .unfinished(checkpoint: 1, locked: 1, total: 2),
            .glare(checkpoint: 0, star: 3, lens: 0, residual: Fraction(1, 40_000), allowed: Fraction(1, 256)),
            .edge(checkpoint: 0, star: 0, edge: .right, overshoot: Fraction(1, 504)),
            .depth(checkpoint: 0, star: 0, depth: 126, near: 126),
        ]
        let codes: [String] = ["aperture", "unfinished", "glare", "viewport", "viewport"]
        let spent: [Int] = [0, 1, 1, 0, 1]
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
        #expect(hand.failureDescription(failures[1]) == "checkpoint 2 not locked: 1 of 2 locked")
    }

    @Test func oneUnitBeyondAnEdgeFailsWithOvershootOneOverFourDepthAndTheEdgeIsNamed() throws {
        let directions: [(dx: Int, dy: Int, edge: StarlightSurveyorsEdge)] = [(1, 0, .right), (-1, 0, .left),
                                                                               (0, 1, .top), (0, -1, .bottom)]
        for direction in directions {
            var play: Play = try Self.playing(try Self.edge(dx: direction.dx, dy: direction.dy))
            try Self.act(&play, .lock)
            let pair: StarlightSurveyorsPairReport = play.report.checkpoints[0].pairs[0]
            #expect(pair.camera == StarlightSurveyorsCamera(x: 101 * direction.dx, y: 101 * direction.dy, z: 126))
            #expect(pair.projected)
            #expect(!pair.insideViewport)
            #expect(pair.edge == direction.edge)
            #expect(pair.overshoot == Fraction(1, 504))
            try Self.act(&play, .commit)
            #expect(play.failure == .edge(checkpoint: 0, star: 0, edge: direction.edge, overshoot: Fraction(1, 504)))

            var inside: Play = try Self.playing(try Self.edge(dx: direction.dx, dy: direction.dy))
            try Self.act(&inside, .zoom(.down))
            try Self.act(&inside, .lock)
            #expect(inside.report.checkpoints[0].pairs[0].insideViewport)
            #expect(inside.report.checkpoints[0].pairs[0].insideLens)
            try Self.act(&inside, .commit)
            #expect(inside.stage == .won)
        }
    }

    @Test func aStarOnTheNearPlaneFailsViewport() throws {
        var play: Play = try Self.playing(try Self.edge(dx: 1, dy: 0, near: 126))
        try Self.act(&play, .zoom(.down))
        try Self.act(&play, .lock)
        let pair: StarlightSurveyorsPairReport = play.report.checkpoints[0].pairs[0]
        #expect(pair.camera.z == 126)
        #expect(!pair.projected)
        #expect(!pair.insideLens)
        #expect(pair.n == 0)
        try Self.act(&play, .commit)
        #expect(play.failure == .depth(checkpoint: 0, star: 0, depth: 126, near: 126))
        #expect(play.failure?.code == "viewport")

        var beyond: Play = try Self.playing(try Self.edge(dx: 1, dy: 0, near: 125))
        try Self.act(&beyond, .zoom(.down))
        try Self.act(&beyond, .lock)
        #expect(beyond.report.checkpoints[0].pairs[0].projected, "depth 126 is beyond near 125")
        try Self.act(&beyond, .commit)
        #expect(beyond.stage == .won)
    }

    // MARK: Budget (FR-R02G2501-006, 007; clarification Q4)

    @Test func theBudgetRefusesTheExactTurnOrZoomAndStillAllowsLockUnlockAndCommit() throws {
        var play: Play = try Self.playing(try Self.hand(budget: 2))
        try Self.act(&play, .turn(.x, .up))
        #expect(play.actionsLeft == 1)
        #expect(play.pose == Pose(x: 1, y: 0, z: 0, zoom: 4))
        try Self.act(&play, .turn(.x, .down))
        #expect(play.actionsLeft == 0)
        #expect(play.actionsSpent == 2)
        #expect(play.pose == play.level.start)
        #expect(play.report == play.level.startReport, "turning back restores the report, not the actions")
        #expect(Self.refusal(play, .act(.zoom(.up), nil)) == .budget)
        #expect(Self.refusal(play, .act(.turn(.y, .up), nil)) == .budget)
        #expect(Self.refusal(play, .act(.turn(.x, .down), nil)) == .budget)
        #expect(Self.refusal(play, .act(.turn(.z, .up), nil)) == .action("axis"), "the action is checked first")
        #expect(Self.refusal(play, .act(.zoom(.down), nil)) == .action("zoom"), "the action is checked first")
        #expect(Self.refusal(play, .act(.zoom(.up), "stale")) == .stale)
        #expect(Self.refusal(play, .act(.unlock, nil)) == .action("unlock"))
        #expect(Self.refusal(play, .act(.lock, nil)) == nil, "locking spends nothing")
        try Self.act(&play, .lock)
        #expect(Self.refusal(play, .act(.unlock, nil)) == nil, "unlocking spends nothing")
        try Self.act(&play, .unlock)
        try Self.act(&play, .lock)
        #expect(play.actionsSpent == 2)
        try Self.act(&play, .commit)
        #expect(play.stage == .failed)
        #expect(play.actionsSpent == 2)
        #expect(play.failure?.code == "aperture")
    }

    @Test func unlockNeverRefunds() throws {
        var play: Play = try Self.playing(try Self.hand(budget: 1))
        try Self.act(&play, .zoom(.up))
        try Self.act(&play, .lock)
        try Self.act(&play, .unlock)
        #expect(play.locks.isEmpty)
        #expect(play.actionsSpent == 1)
        #expect(play.actionsLeft == 0)
        #expect(Self.refusal(play, .act(.zoom(.down), nil)) == .budget)
        try Self.act(&play, .lock)
        try Self.act(&play, .lock)
        try Self.act(&play, .commit)
        #expect(play.stage == .won)
    }

    // MARK: Turns and zooms (research R2, R10)

    @Test func xAndZWrapAndYStopsAtSeventeenSteps() throws {
        var play: Play = try Self.playing(try Self.hand(budget: 24, turnable: [.x, .y, .z]))
        try Self.act(&play, .turn(.x, .down))
        #expect(play.pose.x == 71)
        try Self.act(&play, .turn(.x, .up))
        #expect(play.pose.x == 0)
        try Self.act(&play, .turn(.z, .down))
        #expect(play.pose.z == 71)
        try Self.act(&play, .turn(.z, .up))
        #expect(play.pose.z == 0)
        #expect(play.actionsSpent == 4)

        var up: Play = try Self.playing(try Self.hand(budget: 24))
        for _ in 0..<17 { try Self.act(&up, .turn(.y, .up)) }
        #expect(up.pose.y == 17)
        #expect(Self.refusal(up, .act(.turn(.y, .up), nil)) == .action("range"))
        #expect(Self.refusal(up, .act(.turn(.y, .down), nil)) == nil)
        #expect(up.report == Sky.report(up.level, pose: up.pose, locks: up.locks))

        var down: Play = try Self.playing(try Self.hand(budget: 24))
        for _ in 0..<17 { try Self.act(&down, .turn(.y, .down)) }
        #expect(down.pose.y == -17)
        #expect(Self.refusal(down, .act(.turn(.y, .down), nil)) == .action("range"))
        #expect(Self.refusal(down, .act(.turn(.y, .up), nil)) == nil)
    }

    @Test func zoomMovesAlongTheListAndStopsAtBothEnds() throws {
        var play: Play = try Self.playing(try Self.hand())
        #expect(Self.refusal(play, .act(.zoom(.down), nil)) == .action("zoom"))
        try Self.act(&play, .zoom(.up))
        #expect(play.pose.zoom == 8)
        #expect(Self.refusal(play, .act(.zoom(.up), nil)) == .action("zoom"))
        try Self.act(&play, .zoom(.down))
        #expect(play.pose.zoom == 4)
        #expect(play.actionsSpent == 2)
    }

    // MARK: Validation order and refusals (FR-R02G2501-006 … 008)

    @Test func everyActionReasonIsReachableAndChangesNothing() throws {
        var play: Play = try Self.playing(try Self.hand())
        #expect(Self.refusal(play, .act(.turn(.z, .up), nil)) == .action("axis"))
        #expect(Self.refusal(play, .act(.turn(.z, .down), nil)) == .action("axis"))
        #expect(Self.refusal(play, .act(.zoom(.down), nil)) == .action("zoom"))
        #expect(Self.refusal(play, .act(.unlock, nil)) == .action("unlock"))
        #expect(Self.refusal(play, .undo) == .action("undo"))
        #expect(Self.refusal(play, .redo) == .action("redo"))
        try Self.act(&play, .lock)
        try Self.act(&play, .lock)
        #expect(play.locks == [play.level.start, play.level.start], "the same pose may be locked again")
        #expect(Self.refusal(play, .act(.lock, nil)) == .action("lock"))
        #expect(throws: StarlightSurveyorsError.action("commit")) {
            _ = try Play.changed(play.level, pose: play.pose, locks: play.locks, by: .commit)
        }
        #expect(Self.kinds(play) == [.begin, .lock, .lock])
        #expect(play.actionsSpent == 0)
    }

    @Test func theStageIsRefusedInEveryStageButPlayingAndStaleBeforeTheAction() throws {
        let plays: [Stage: Play] = try Self.plays(try Self.hand(tutorial: true))
        for stage in Stage.allCases where stage != .playing {
            let play: Play = plays[stage]!
            for action in Self.everyAction {
                #expect(Self.refusal(play, .act(action, nil)) == .stage)
                #expect(Self.refusal(play, .act(action, "stale")) == .stage)
            }
            #expect(Self.refusal(play, .redo) == .stage)
            if stage != .failed {
                #expect(Self.refusal(play, .undo) == .stage)
            }
        }
        let playing: Play = plays[.playing]!
        #expect(Self.refusal(playing, .act(.turn(.z, .up), "stale")) == .stale)
        #expect(Self.refusal(playing, .act(.unlock, "stale")) == .stale)
        #expect(Self.refusal(playing, .act(.commit, "stale")) == .stale)
        #expect(Self.refusal(playing, .act(.zoom(.up), nil)) == nil)

        var spentOut: Play = try Self.playing(try Self.hand(budget: 1))
        try Self.act(&spentOut, .zoom(.up))
        #expect(Self.refusal(spentOut, .act(.zoom(.up), nil)) == .action("zoom"), "action before budget")
        #expect(Self.refusal(spentOut, .act(.zoom(.down), nil)) == .budget)
        #expect(Self.refusal(spentOut, .act(.zoom(.down), "stale")) == .stale, "stale before budget")
    }

    // MARK: Fingerprint (research R11)

    @Test func theFingerprintIsTheHashOfItsCanonicalText() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .lock)
        try Self.act(&play, .lock)
        try Self.act(&play, .commit)
        #expect(play.stage == .failed)
        let text: String = "{\"actions\":0,\"failure\":\"aperture 0 0 0 655360000 40960000\",\"level\":\""
            + play.level.fingerprint + "\",\"locks\":[[0,0,0,4],[0,0,0,4]],\"pose\":[0,0,0,4],\"schema\":1,"
            + "\"stage\":\"failed\"}"
        #expect(play.fingerprint == StableHash.sha256Hex(Array(text.utf8)))

        var turned: Play = try Self.playing(try Self.hand())
        try Self.act(&turned, .turn(.x, .down))
        try Self.act(&turned, .turn(.y, .down))
        try Self.act(&turned, .zoom(.up))
        try Self.act(&turned, .lock)
        let turnedText: String = "{\"actions\":3,\"failure\":\"none\",\"level\":\"" + turned.level.fingerprint
            + "\",\"locks\":[[71,-1,0,8]],\"pose\":[71,-1,0,8],\"schema\":1,\"stage\":\"playing\"}"
        #expect(turned.fingerprint == StableHash.sha256Hex(Array(turnedText.utf8)))

        let level: Level = play.level
        let none: [Pose] = []
        let report: StarlightSurveyorsReport = level.startReport
        #expect(Play.failureText(nil, level: level, locks: none, report: report) == "none")
        #expect(Play.failureText(.depth(checkpoint: 0, star: 0, depth: 126, near: 126), level: level, locks: none,
                                 report: report) == "depth 0 0 126 126")
        #expect(Play.failureText(.depth(checkpoint: 1, star: 2, depth: -40, near: 16), level: level, locks: none,
                                 report: report) == "depth 1 2 -40 16")
        #expect(Play.failureText(.edge(checkpoint: 0, star: 0, edge: .right, overshoot: Fraction(1, 504)),
                                 level: level, locks: none, report: report) == "edge 0 0 right 1 504")
        #expect(Play.failureText(.edge(checkpoint: 2, star: 1, edge: .bottom, overshoot: Fraction(3, 8)),
                                 level: level, locks: none, report: report) == "edge 2 1 bottom 3 8")
        #expect(Play.failureText(.unfinished(checkpoint: 1, locked: 1, total: 2), level: level, locks: none,
                                 report: report) == "unfinished 1 2")

        var glaring: Play = try Self.playing(try Self.hand(glaring: true))
        for action in Self.winningActions { try Self.act(&glaring, action) }
        #expect(glaring.stage == .failed)
        #expect(Play.failureText(glaring.failure, level: glaring.level, locks: glaring.locks,
                                 report: glaring.report) == "glare 0 3 0 262144 40960000")
        #expect(Play.failureText(glaring.failure, level: glaring.level, locks: glaring.locks,
                                 report: glaring.level.startReport) == "glare 0 3 0 262144 40960000",
                "recomputed at the locked pose when the report does not hold the checkpoint")

        var unfinished: Play = try Self.playing(try Self.hand())
        try Self.act(&unfinished, .commit)
        var other: Play = try Self.playing(try Self.hand())
        try Self.act(&other, .lock)
        try Self.act(&other, .unlock)
        try Self.act(&other, .commit)
        #expect(unfinished.fingerprint == other.fingerprint, "the same moment fingerprints the same")
        #expect(unfinished.fingerprint != play.fingerprint, "two failures fingerprint differently")
        let budgetSeven: Play = try Self.playing(try Self.hand(budget: 7))
        #expect(budgetSeven.fingerprint != (try Self.playing(try Self.hand())).fingerprint)
    }

    // MARK: Undo and redo (FR-R02G2501-008)

    @Test func undoAndRedoRestoreExactFingerprints() throws {
        for fixture in Self.few {
            var play: Play = try Self.playing(fixture.level)
            var prints: [String] = [play.fingerprint]
            var poses: [Pose] = [play.pose]
            var locks: [[Pose]] = [play.locks]
            var spent: [Int] = [0]
            for action in Self.path(fixture.level, poses: Self.knownPoses(fixture)) where action != .commit {
                try Self.act(&play, action)
                prints.append(play.fingerprint)
                poses.append(play.pose)
                locks.append(play.locks)
                spent.append(play.actionsSpent)
            }
            var index: Int = prints.count - 1
            while index > 0 {
                try play.undo()
                index -= 1
                #expect(play.fingerprint == prints[index])
                #expect(play.pose == poses[index])
                #expect(play.locks == locks[index])
                #expect(play.actionsSpent == spent[index])
                #expect(play.report == Sky.report(fixture.level, pose: play.pose, locks: play.locks))
            }
            #expect(play.pose == fixture.level.start)
            #expect(play.locks.isEmpty)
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

    @Test func anUndoneTurnReturnsItsActionAndTurningBackSpendsOne() throws {
        var play: Play = try Self.playing(try Self.hand())
        let start: String = play.fingerprint
        try Self.act(&play, .turn(.y, .up))
        try play.undo()
        #expect(play.actionsSpent == 0)
        #expect(play.fingerprint == start)
        try play.redo()
        try Self.act(&play, .turn(.y, .down))
        #expect(play.pose == play.level.start)
        #expect(play.actionsSpent == 2)
        #expect(play.fingerprint != start)
    }

    @Test func undoFromFailedReturnsToPlayingAndRedoFailsAgain() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .zoom(.up))
        try Self.act(&play, .lock)
        let beforeCommit: String = play.fingerprint
        try Self.act(&play, .commit)
        let afterCommit: String = play.fingerprint
        let failure: Failure = .unfinished(checkpoint: 1, locked: 1, total: 2)
        #expect(play.stage == .failed)
        #expect(play.failure == failure)
        #expect(play.canUndo)
        #expect(!play.canRedo)
        try play.undo()
        #expect(play.stage == .playing)
        #expect(play.failure == nil)
        #expect(play.pose == Pose(x: 0, y: 0, z: 0, zoom: 8))
        #expect(play.locks == [Pose(x: 0, y: 0, z: 0, zoom: 8)])
        #expect(play.actionsSpent == 1)
        #expect(play.fingerprint == beforeCommit)
        #expect(play.records.last!.kind == .undo)
        try play.redo()
        #expect(play.stage == .failed)
        #expect(play.failure == failure)
        #expect(play.fingerprint == afterCommit)
        #expect(play.records.last!.kind == .redo)
        try play.undo()
        try Self.act(&play, .lock)
        #expect(!play.canRedo)
        #expect(Self.refusal(play, .redo) == .action("redo"))
        try Self.act(&play, .commit)
        #expect(play.stage == .won)
        #expect(!play.canUndo)
        #expect(Self.refusal(play, .undo) == .stage)
        try play.handle(.showResult)
        #expect(play.stage == .result)
        #expect(Self.kinds(play) == [.begin, .zoom, .lock, .commit, .undo, .redo, .undo, .lock, .commit, .showResult])
    }

    // MARK: Replay (FR-R02G2501-008; SC-R02G2501-002)

    /// A seeded random trace of up to 20 operations on `level`, refusals ignored; turns name every axis (turnable or
    /// not) and both steps.
    static func randomTrace(_ level: Level, _ random: inout SeededRandom) -> Play {
        var play = Play(level: level)
        try? play.handle(.begin)
        try? play.handle(.dismissTutorial)
        for _ in 0..<20 {
            let roll: Int = random.int(0...15)
            let axis: Axis = Axis(rawValue: random.int(0...2)) ?? .x
            let step: StarlightSurveyorsStep = random.int(0...1) == 0 ? .down : .up
            switch roll {
            case 0, 1, 2, 3: try? act(&play, .turn(axis, step))
            case 4, 5: try? act(&play, .zoom(step))
            case 6, 7: try? act(&play, .lock)
            case 8: try? act(&play, .unlock)
            case 9: try? act(&play, .commit)
            case 10, 11: try? play.undo()
            case 12: try? play.redo()
            case 13:
                try? play.handle(.pause)
                try? play.handle(.resume)
            case 14: try? play.handle(.showResult)
            default: try? act(&play, .turn(axis, step))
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
            #expect(replayed.pose == play.pose)
            #expect(replayed.locks == play.locks)
            #expect(replayed.actionsSpent == play.actionsSpent)
            #expect(replayed.report == play.report)
        }
    }

    /// The refusal of replaying `records` on `level`, or nil when the replay is accepted.
    static func replayRefusal(_ level: Level, _ records: [Record]) -> StarlightSurveyorsError? {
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
        try Self.act(&play, .zoom(.up))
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
        wrongKind[1] = Self.changed(second, kind: .turn)
        #expect(Self.replayRefusal(level, wrongKind) == .malformed("record 1"))

        var eventWithAction: [Record] = records
        eventWithAction[0] = Self.changed(records[0], action: .some(Action.commit))
        #expect(Self.replayRefusal(level, eventWithAction) == .malformed("record 0"))

        var wrongNext: [Record] = records
        let lastIndex: Int = records.count - 1
        wrongNext[lastIndex] = Self.changed(records[lastIndex], next: "wrong")
        #expect(Self.replayRefusal(level, wrongNext) == .malformed("record \(lastIndex)"))

        var otherAction: [Record] = records
        otherAction[1] = Self.changed(second, kind: .turn, action: .some(Action.turn(.x, .up)))
        #expect(Self.replayRefusal(level, otherAction) == .malformed("record 1"))

        var refusedAction: [Record] = records
        refusedAction[1] = Self.changed(second, action: .some(Action.zoom(.down)))
        #expect(Self.replayRefusal(level, refusedAction) == .action("zoom"))

        var refusedTurn: [Record] = records
        refusedTurn[1] = Self.changed(second, kind: .turn, action: .some(Action.turn(.z, .up)))
        #expect(Self.replayRefusal(level, refusedTurn) == .action("axis"))
    }

    // MARK: Stored records

    @Test func recordsRoundTripThroughJSON() throws {
        var play: Play = try Self.playing(try Self.hand())
        try Self.act(&play, .turn(.x, .up))
        try Self.act(&play, .turn(.x, .down))
        try Self.act(&play, .lock)
        try Self.act(&play, .unlock)
        for action in Self.winningActions { try Self.act(&play, action) }
        let data: Data = try JSONEncoder().encode(play.records)
        let decoded: [Record] = try JSONDecoder().decode([Record].self, from: data)
        #expect(decoded == play.records)
        #expect(try Play.replay(level: play.level, records: decoded) == play)
        #expect(play.stage == .won)
    }
}
