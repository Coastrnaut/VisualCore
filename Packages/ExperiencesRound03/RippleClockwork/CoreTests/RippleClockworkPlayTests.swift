// RippleClockworkPlayTests — feature R03-G02-01 T-R03G0201-007 (agent B) (FR-R03G0201-007, 008, 009, 011;
// clarification 5 and the second pass; research D6, D8; contracts/ripple-clockwork-core.md). The play of a Ripple
// Clockwork level: a fixed script of 59 actions gives exactly the expected states and rejections (every rejection
// reason, each with its cue, and every rejection leaves the fingerprint unchanged); a turn wraps 31 → 0 and 0 → 31; a
// shift stops at both ends; a commit gives solved, blocked(missedNode), blocked(touchedVolume), failed(.noMovesLeft)
// and, on a certifiedImpossible level, failed(.impossible); undo, redo and restart restore exact fingerprints (at least
// 10 cases, undo from failed and an undone restart among them); the state and actions code and decode exactly.
//
// The fixture level (`ClockPlayFixture`) is built from the contract only. Gear 0: radius 8,192, lift 0, ratio 1, its
// phase owned by dial 0 (32 steps, start 0, so step s gives phase 2,048 · s). Gear 1: radius 1, lift 4,096, its ratio
// owned by selector 0 (allowed [1, 2, 3], start index 0), phase 0. One node (order 0, tick 0, radius 500) and one
// capsule (radius 150). The positions were computed independently by a Python port of the integer CORDIC of
// `HarmonicKernel` with round-half-away-from-zero from Q30 and are checked through the field before the script relies
// on them:
// - setting (step 2, ratio index 1) puts the particle at ticks 0 … 4 at (7569, 3135, 0), (7530, 3228, 101),
//   (7490, 3320, 201), (7449, 3411, 301), (7406, 3503, 401); the node centre is the tick-2 point (7490, 3320, 201).
//   At step 2 every ratio index holds the node (largest distance 447.8 at index 2); every other step stays more than
//   700 grid units from the centre at ticks 0 … 4, so it misses the node at its first hold tick 0.
// - setting (step 2, ratio index 0) is at (−3135, 7569, 4096) at tick 128; the capsule runs from there to
//   (−3135, 7569, 4608). Its chord 125 → 126 passes 201.5 from the capsule axis and chord 126 → 127 passes 100.5, so
//   with S_0 = 2 (depth 0, since 2 ≤ ⌊150 / 4⌋) the first contact is tick 126, sub-tick 0, volume 0. Index 1 stays
//   at least 2,950 and index 2 at least 5,784 from the axis, so (2, 1) and (2, 2) solve and (2, 0) is blocked by the
//   volume.
// - setting (step 1, ratio index 0) misses the node and also touches the capsule (first at chord 142 → 143, 121.9 from
//   the axis; chord 141 at 210.2), so the block reports the missed node: the node wins over the volume.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
@testable import RippleClockworkCore

/// The fixture level of the play and puzzle tests (see the file header of `RippleClockworkPlayTests`).
enum ClockPlayFixture {
    /// The node centre: the particle at tick 2 of setting (step 2, ratio index 1).
    static let centre: GridPoint = GridPoint(x: 7_490, y: 3_320, z: 201)
    /// The capsule's first end: the particle at tick 128 of setting (step 2, ratio index 0).
    static let capsuleA: GridPoint = GridPoint(x: -3_135, y: 7_569, z: 4_096)
    /// The capsule's second end, 512 grid units above the first.
    static let capsuleB: GridPoint = GridPoint(x: -3_135, y: 7_569, z: 4_608)
    /// The witness dial step.
    static let witnessStep: Int = 2
    /// The first volume contact of setting (step 2, ratio index 0).
    static let contact: VolumeContact = VolumeContact(tick: 126, subTick: 0, volume: 0)

    /// The fixture level with the given id, budget and impossibility flag.
    static func level(id: String, budget: Int, impossible: Bool = false) throws -> RippleClockworkLevel {
        let gears: [ClockGear] = [
            ClockGear(radius: 8_192, lift: 0, ratio: 1, phase: 0),
            ClockGear(radius: 1, lift: 4_096, ratio: 1, phase: 0),
        ]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 32, start: 0)]
        let ratios: [RatioSelector] = [RatioSelector(gear: 1, allowed: [1, 2, 3], start: 0)]
        let nodes: [ClockNode] = [ClockNode(order: 0, centre: centre, radius: 500, tick: 0)]
        let volumes: [ClockVolume] = [ClockVolume(a: capsuleA, b: capsuleB, radius: 150)]
        return try RippleClockworkLevel(id: id, gears: gears, dials: dials, ratios: ratios, nodes: nodes,
                                        volumes: volumes, budget: budget, certifiedImpossible: impossible)
    }

    /// The settings of dial step `step` and ratio index `ratio`.
    static func settings(_ step: Int, _ ratio: Int) -> ClockSettings {
        ClockSettings(dialSteps: [step], ratioIndices: [ratio])
    }
}

@Suite struct RippleClockworkPlayTests {
    typealias Action = RippleClockworkAction
    typealias Play = RippleClockworkPlay
    typealias State = RippleClockworkState
    typealias Level = RippleClockworkLevel
    typealias Fixture = ClockPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with this dial step, ratio index, moves spent, status and last tick.
        case state(step: Int, ratio: Int, moves: Int, status: ClockStatus, tick: Int)
        /// Refused with this reason and cue.
        case rejected(RejectReason, RejectCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// The block a commit at a dial step other than 2 gives.
    static let missed: ClockStatus = .blocked(.missedNode(order: 0, tick: 0))
    /// The block a commit at (step 2, ratio index 0) gives while moves remain.
    static let touched: ClockStatus = .blocked(.touchedVolume(ClockPlayFixture.contact))

    /// An accepted scripted action.
    static func accept(_ action: Action, _ step: Int, _ ratio: Int, _ moves: Int, _ status: ClockStatus,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(step: step, ratio: ratio, moves: moves, status: status, tick: tick))
    }

    /// A refused scripted action.
    static func reject(_ action: Action, _ reason: RejectReason, _ cue: RejectCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The fixed script on the fixture level of budget 8 (comments give the stacks where they matter).
    static func script() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        s.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        s.append(accept(.turn(dial: 0, by: 1, tick: 1), 1, 0, 1, .playing, 1))
        s.append(accept(.turn(dial: 0, by: -2, tick: 2), 31, 0, 2, .playing, 2))
        s.append(accept(.turn(dial: 0, by: 1, tick: 3), 0, 0, 3, .playing, 3))
        s.append(reject(.turn(dial: 1, by: 1, tick: 4), .unknownControl, .shakeDial))
        s.append(reject(.turn(dial: -1, by: 1, tick: 4), .unknownControl, .shakeDial))
        s.append(reject(.set(dial: 1, step: 0, tick: 4), .unknownControl, .shakeDial))
        s.append(reject(.shift(selector: 1, by: 1, tick: 4), .unknownControl, .lockGear))
        s.append(reject(.shift(selector: -1, by: 1, tick: 4), .unknownControl, .lockGear))
        s.append(reject(.turn(dial: 0, by: 0, tick: 4), .invalidAmount, .shakeDial))
        s.append(reject(.turn(dial: 0, by: 33, tick: 4), .invalidAmount, .shakeDial))
        s.append(reject(.turn(dial: 0, by: -33, tick: 4), .invalidAmount, .shakeDial))
        s.append(reject(.shift(selector: 0, by: 2, tick: 4), .invalidAmount, .lockGear))
        s.append(reject(.shift(selector: 0, by: 0, tick: 4), .invalidAmount, .lockGear))
        s.append(reject(.set(dial: 0, step: 32, tick: 4), .stepOutOfRange, .shakeDial))
        s.append(reject(.set(dial: 0, step: -1, tick: 4), .stepOutOfRange, .shakeDial))
        s.append(reject(.shift(selector: 0, by: -1, tick: 4), .ratioOutOfRange, .lockGear))
        s.append(reject(.turn(dial: 0, by: 1, tick: 2), .staleTick, .none))
        s.append(accept(.commit(tick: 4), 0, 0, 3, missed, 4))
        s.append(accept(.shift(selector: 0, by: 1, tick: 5), 0, 1, 4, .playing, 5))
        s.append(accept(.shift(selector: 0, by: 1, tick: 5), 0, 2, 5, .playing, 5))
        s.append(reject(.shift(selector: 0, by: 1, tick: 6), .ratioOutOfRange, .lockGear))
        s.append(accept(.undo(tick: 6), 0, 1, 4, .playing, 6))
        s.append(accept(.undo(tick: 6), 0, 0, 3, missed, 6))
        s.append(accept(.redo(tick: 7), 0, 1, 4, .playing, 7))
        s.append(accept(.set(dial: 0, step: 2, tick: 8), 2, 1, 5, .playing, 8))
        s.append(accept(.commit(tick: 9), 2, 1, 5, .solved, 9))
        s.append(reject(.turn(dial: 0, by: 1, tick: 9), .levelEnded, .none))
        s.append(reject(.shift(selector: 0, by: 1, tick: 10), .levelEnded, .none))
        s.append(reject(.commit(tick: 10), .levelEnded, .none))
        s.append(reject(.turn(dial: 7, by: 0, tick: 1), .levelEnded, .none))
        s.append(reject(.undo(tick: 3), .staleTick, .none))
        s.append(accept(.undo(tick: 10), 2, 1, 5, .playing, 10))
        s.append(accept(.shift(selector: 0, by: -1, tick: 11), 2, 0, 6, .playing, 11))
        s.append(accept(.commit(tick: 11), 2, 0, 6, touched, 11))
        s.append(accept(.turn(dial: 0, by: 32, tick: 12), 2, 0, 7, .playing, 12))
        s.append(accept(.set(dial: 0, step: 2, tick: 12), 2, 0, 8, .playing, 12))
        s.append(reject(.turn(dial: 0, by: 1, tick: 13), .budgetExhausted, .flashBudget))
        s.append(reject(.shift(selector: 0, by: 1, tick: 13), .budgetExhausted, .flashBudget))
        s.append(reject(.set(dial: 0, step: 5, tick: 13), .budgetExhausted, .flashBudget))
        s.append(reject(.shift(selector: 0, by: -1, tick: 13), .ratioOutOfRange, .lockGear))
        s.append(reject(.turn(dial: 0, by: 0, tick: 13), .invalidAmount, .shakeDial))
        s.append(accept(.commit(tick: 13), 2, 0, 8, .failed(.noMovesLeft), 13))
        s.append(reject(.turn(dial: 0, by: 1, tick: 14), .levelEnded, .none))
        // Undo from failed, redo back, then an undone restart.
        s.append(accept(.undo(tick: 14), 2, 0, 8, .playing, 14))
        s.append(accept(.redo(tick: 14), 2, 0, 8, .failed(.noMovesLeft), 14))
        s.append(reject(.redo(tick: 14), .nothingToRedo, .none))
        s.append(accept(.restart(tick: 15), 0, 0, 0, .playing, 15))
        s.append(accept(.undo(tick: 15), 2, 0, 8, .failed(.noMovesLeft), 15))
        s.append(accept(.redo(tick: 15), 0, 0, 0, .playing, 15))
        s.append(accept(.set(dial: 0, step: 31, tick: 16), 31, 0, 1, .playing, 16))
        s.append(accept(.turn(dial: 0, by: 1, tick: 16), 0, 0, 2, .playing, 16))
        s.append(accept(.turn(dial: 0, by: 2, tick: 17), 2, 0, 3, .playing, 17))
        s.append(accept(.shift(selector: 0, by: 1, tick: 17), 2, 1, 4, .playing, 17))
        s.append(accept(.commit(tick: 18), 2, 1, 4, .solved, 18))
        s.append(accept(.restart(tick: 19), 0, 0, 0, .playing, 19))
        s.append(reject(.redo(tick: 19), .nothingToRedo, .none))
        s.append(reject(.turn(dial: 0, by: 1, tick: 1), .staleTick, .none))
        return s
    }

    @Test func levelGeometryIsAsTheScriptAssumes() throws {
        let level: Level = try Fixture.level(id: "play-geometry", budget: 8)
        let witness: [GridPoint] = RippleClockworkField.cycle(level, Fixture.settings(2, 1))
        #expect(witness.count == 512)
        let expected: [GridPoint] = [
            GridPoint(x: 7_569, y: 3_135, z: 0), GridPoint(x: 7_530, y: 3_228, z: 101),
            GridPoint(x: 7_490, y: 3_320, z: 201), GridPoint(x: 7_449, y: 3_411, z: 301),
            GridPoint(x: 7_406, y: 3_503, z: 401),
        ]
        for tick in 0..<expected.count {
            #expect(witness[tick] == expected[tick], "tick \(tick)")
        }
        let blocked: [GridPoint] = RippleClockworkField.cycle(level, Fixture.settings(2, 0))
        #expect(blocked[128] == Fixture.capsuleA)

        for ratio in [1, 2] {
            let judgement: ClockJudgement = RippleClockworkField.judge(level, Fixture.settings(2, ratio))
            #expect(judgement.isSolved, "ratio \(ratio)")
            #expect(judgement.nodeHolds == [5], "ratio \(ratio)")
        }

        let volume: ClockJudgement = RippleClockworkField.judge(level, Fixture.settings(2, 0))
        #expect(!volume.isSolved)
        #expect(volume.nodeHolds == [5])
        #expect(volume.firstMiss == nil)
        #expect(volume.contact == Fixture.contact)
        #expect(volume.depth == 0)
        #expect(Play.block(of: volume, in: level) == .touchedVolume(Fixture.contact))

        let both: ClockJudgement = RippleClockworkField.judge(level, Fixture.settings(1, 0))
        #expect(both.firstMiss?.order == 0)
        #expect(both.firstMiss?.tick == 0)
        #expect(both.contact == VolumeContact(tick: 142, subTick: 0, volume: 0))
        #expect(Play.block(of: both, in: level) == .missedNode(order: 0, tick: 0))

        let missing: [Int] = [0, 1, 3, 16, 31]
        for step in missing {
            for ratio in 0..<3 {
                let judgement: ClockJudgement = RippleClockworkField.judge(level, Fixture.settings(step, ratio))
                #expect(!judgement.isSolved, "step \(step) ratio \(ratio)")
                #expect(judgement.nodeHolds == [0], "step \(step) ratio \(ratio)")
                let block: ClockBlock = Play.block(of: judgement, in: level)
                #expect(block == .missedNode(order: 0, tick: 0), "step \(step) ratio \(ratio)")
            }
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.level(id: "play-start", budget: 8)
        let play: Play = Play(level: level)
        #expect(play.state.levelFingerprint == level.fingerprint)
        #expect(play.state.settings == Fixture.settings(0, 0))
        #expect(play.state.settings == level.startSettings)
        #expect(play.state.movesSpent == 0)
        #expect(play.state.lastTick == 0)
        #expect(play.state.status == .playing)
        #expect(play.state.fingerprint.count == 64)
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let level: Level = try Fixture.level(id: "play-script", budget: 8)
        let script: [ScriptStep] = Self.script()
        #expect(script.count >= 40)
        var play: Play = Play(level: level)
        var reasons: Set<RejectReason> = []
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: String = play.state.fingerprint
            let result: Result<State, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let dial, let ratio, let moves, let status, let tick):
                let accepted: State? = try? result.get()
                #expect(accepted == play.state, "action \(index)")
                #expect(play.state.settings == Fixture.settings(dial, ratio), "action \(index)")
                #expect(play.state.movesSpent == moves, "action \(index)")
                #expect(play.state.status == status, "action \(index)")
                #expect(play.state.lastTick == tick, "action \(index)")
                #expect(play.state.levelFingerprint == level.fingerprint, "action \(index)")
            case .rejected(let reason, let cue):
                let expected: Result<State, ActionRejected> = .failure(ActionRejected(reason: reason, cue: cue))
                #expect(result == expected, "action \(index)")
                let after: String = play.state.fingerprint
                #expect(after == before, "action \(index)")
                reasons.insert(reason)
            }
        }
        let all: Set<RejectReason> = [.unknownControl, .stepOutOfRange, .ratioOutOfRange, .invalidAmount,
                                      .budgetExhausted, .levelEnded, .staleTick, .nothingToUndo, .nothingToRedo]
        #expect(reasons == all)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let level: Level = try Fixture.level(id: "play-script", budget: 8)
        let script: [ScriptStep] = Self.script()
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        for step in script {
            let a: Result<State, ActionRejected> = first.apply(step.action)
            let b: Result<State, ActionRejected> = second.apply(step.action)
            #expect(a == b)
            let fa: String = first.state.fingerprint
            let fb: String = second.state.fingerprint
            #expect(fa == fb)
        }
    }

    @Test func turnWrapsBothWays() throws {
        let level: Level = try Fixture.level(id: "play-wrap", budget: 50)
        var play: Play = Play(level: level)
        let toLast: Result<State, ActionRejected> = play.apply(.set(dial: 0, step: 31, tick: 0))
        let last: State? = try? toLast.get()
        #expect(last?.settings.dialSteps == [31])
        let up: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: 1, tick: 0))
        let wrapped: State? = try? up.get()
        #expect(wrapped?.settings.dialSteps == [0])
        let down: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: -1, tick: 0))
        let back: State? = try? down.get()
        #expect(back?.settings.dialSteps == [31])
        let far: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: -32, tick: 0))
        let same: State? = try? far.get()
        #expect(same?.settings.dialSteps == [31])
        let big: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: 30, tick: 0))
        let around: State? = try? big.get()
        #expect(around?.settings.dialSteps == [29])
        #expect(play.state.movesSpent == 5)
    }

    @Test func shiftStopsAtBothEnds() throws {
        let level: Level = try Fixture.level(id: "play-shift", budget: 50)
        var play: Play = Play(level: level)
        let lockGear: ActionRejected = ActionRejected(reason: .ratioOutOfRange, cue: .lockGear)
        let below: Result<State, ActionRejected> = play.apply(.shift(selector: 0, by: -1, tick: 0))
        #expect(below == .failure(lockGear))
        var indices: [Int] = []
        for _ in 0..<2 {
            let result: Result<State, ActionRejected> = play.apply(.shift(selector: 0, by: 1, tick: 0))
            let state: State? = try? result.get()
            indices.append(state?.settings.ratioIndices.first ?? -1)
        }
        #expect(indices == [1, 2])
        let atTop: String = play.state.fingerprint
        let above: Result<State, ActionRejected> = play.apply(.shift(selector: 0, by: 1, tick: 0))
        #expect(above == .failure(lockGear))
        let unchanged: String = play.state.fingerprint
        #expect(unchanged == atTop)
        #expect(play.state.settings.ratioIndices == [2])
        #expect(play.state.movesSpent == 2)
        let downOne: Result<State, ActionRejected> = play.apply(.shift(selector: 0, by: -1, tick: 0))
        let lower: State? = try? downOne.get()
        #expect(lower?.settings.ratioIndices == [1])
    }

    @Test func commitOnCertifiedImpossibleLevelFails() throws {
        let level: Level = try Fixture.level(id: "play-impossible", budget: 8, impossible: true)
        var play: Play = Play(level: level)
        _ = play.apply(.set(dial: 0, step: Fixture.witnessStep, tick: 1))
        let shift: Result<State, ActionRejected> = play.apply(.shift(selector: 0, by: 1, tick: 1))
        let afterShift: State? = try? shift.get()
        #expect(afterShift?.settings == Fixture.settings(2, 1))
        let setPrint: String = play.state.fingerprint
        let commit: Result<State, ActionRejected> = play.apply(.commit(tick: 1))
        let failed: State? = try? commit.get()
        #expect(failed?.status == .failed(.impossible))
        let failedPrint: String = play.state.fingerprint
        let turn: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: 1, tick: 1))
        #expect(turn == .failure(ActionRejected(reason: .levelEnded, cue: .none)))
        let undo: Result<State, ActionRejected> = play.apply(.undo(tick: 1))
        let undone: State? = try? undo.get()
        #expect(undone?.status == .playing)
        let undonePrint: String = play.state.fingerprint
        #expect(undonePrint == setPrint)
        let redo: Result<State, ActionRejected> = play.apply(.redo(tick: 1))
        let redone: State? = try? redo.get()
        #expect(redone?.status == .failed(.impossible))
        let redonePrint: String = play.state.fingerprint
        #expect(redonePrint == failedPrint)
    }

    @Test func commitGivesEveryOutcome() throws {
        let level: Level = try Fixture.level(id: "play-outcomes", budget: 3)
        var play: Play = Play(level: level)
        var statuses: [ClockStatus] = []
        let actions: [Action] = [
            .commit(tick: 0), .set(dial: 0, step: 2, tick: 0), .commit(tick: 0), .shift(selector: 0, by: 1, tick: 0),
            .commit(tick: 0), .undo(tick: 0), .turn(dial: 0, by: 1, tick: 0), .commit(tick: 0),
        ]
        for action in actions {
            let result: Result<State, ActionRejected> = play.apply(action)
            let state: State? = try? result.get()
            statuses.append(state?.status ?? .playing)
        }
        let expected: [ClockStatus] = [
            Self.missed, .playing, Self.touched, .playing, .solved, .playing, .playing, .failed(.noMovesLeft),
        ]
        #expect(statuses == expected)
        #expect(play.state.settings == Fixture.settings(3, 1))
        #expect(play.state.movesSpent == 3)
    }

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        // Every action at tick 0, so the last tick never differs between the states compared.
        let level: Level = try Fixture.level(id: "play-undo", budget: 2)
        var play: Play = Play(level: level)
        var cases: Int = 0
        let start: String = play.state.fingerprint

        _ = play.apply(.turn(dial: 0, by: 1, tick: 0))
        let one: String = play.state.fingerprint
        _ = play.apply(.commit(tick: 0))
        let blocked: String = play.state.fingerprint
        #expect(play.state.status == Self.missed)

        _ = play.apply(.undo(tick: 0))
        let undoCommit: String = play.state.fingerprint
        #expect(undoCommit == one)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        let undoTurn: String = play.state.fingerprint
        #expect(undoTurn == start)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        let redoTurn: String = play.state.fingerprint
        #expect(redoTurn == one)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        let redoCommit: String = play.state.fingerprint
        #expect(redoCommit == blocked)
        cases += 1

        _ = play.apply(.restart(tick: 0))
        let restarted: String = play.state.fingerprint
        #expect(restarted == start)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        let undoRestart: String = play.state.fingerprint
        #expect(undoRestart == blocked)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        let redoRestart: String = play.state.fingerprint
        #expect(redoRestart == start)
        cases += 1

        _ = play.apply(.turn(dial: 0, by: 2, tick: 0))
        _ = play.apply(.turn(dial: 0, by: 3, tick: 0))
        let spent: String = play.state.fingerprint
        #expect(play.state.settings == Fixture.settings(5, 0))
        _ = play.apply(.commit(tick: 0))
        let failed: String = play.state.fingerprint
        #expect(play.state.status == .failed(.noMovesLeft))

        _ = play.apply(.undo(tick: 0))
        let undoFailed: String = play.state.fingerprint
        #expect(undoFailed == spent)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        let redoFailed: String = play.state.fingerprint
        #expect(redoFailed == failed)
        cases += 1
        _ = play.apply(.restart(tick: 0))
        let restartFailed: String = play.state.fingerprint
        #expect(restartFailed == start)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        let undoRestartFailed: String = play.state.fingerprint
        #expect(undoRestartFailed == failed)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        let undoTwice: String = play.state.fingerprint
        #expect(undoTwice == spent)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        #expect(play.state.settings == Fixture.settings(2, 0))
        #expect(play.state.movesSpent == 1)

        _ = play.apply(.shift(selector: 0, by: 1, tick: 0))
        #expect(play.state.movesSpent == 2)
        let solving: String = play.state.fingerprint
        _ = play.apply(.commit(tick: 0))
        #expect(play.state.status == .solved)
        let solved: String = play.state.fingerprint
        _ = play.apply(.undo(tick: 0))
        let undoSolved: String = play.state.fingerprint
        #expect(undoSolved == solving)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        let redoSolved: String = play.state.fingerprint
        #expect(redoSolved == solved)
        cases += 1

        #expect(cases >= 10)
        #expect(play.level == level)
    }

    @Test func fingerprintIgnoresLastTickOnly() throws {
        let level: Level = try Fixture.level(id: "play-print", budget: 8)
        var early: Play = Play(level: level)
        var late: Play = Play(level: level)
        _ = early.apply(.turn(dial: 0, by: 1, tick: 3))
        _ = late.apply(.turn(dial: 0, by: 1, tick: 900))
        #expect(early.state.lastTick != late.state.lastTick)
        let earlyPrint: String = early.state.fingerprint
        let latePrint: String = late.state.fingerprint
        #expect(earlyPrint == latePrint)
        _ = late.apply(.commit(tick: 900))
        let committedPrint: String = late.state.fingerprint
        #expect(committedPrint != earlyPrint)
    }

    @Test func newActionClearsRedo() throws {
        let level: Level = try Fixture.level(id: "play-redo", budget: 8)
        var play: Play = Play(level: level)
        _ = play.apply(.shift(selector: 0, by: 1, tick: 0))
        _ = play.apply(.undo(tick: 0))
        _ = play.apply(.turn(dial: 0, by: 2, tick: 0))
        let redo: Result<State, ActionRejected> = play.apply(.redo(tick: 0))
        #expect(redo == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))
        #expect(play.state.settings == Fixture.settings(2, 0))
    }

    @Test func statesAndActionsCodeExactly() throws {
        let statuses: [ClockStatus] = [
            .playing, .solved, .blocked(.missedNode(order: 3, tick: 17)),
            .blocked(.touchedVolume(VolumeContact(tick: 126, subTick: 1, volume: 2))),
            .failed(.noMovesLeft), .failed(.impossible),
        ]
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder: JSONDecoder = JSONDecoder()
        var prints: Set<String> = []
        let settings: ClockSettings = ClockSettings(dialSteps: [1, 2], ratioIndices: [0])
        for status in statuses {
            let state: State = State(levelFingerprint: "abc", settings: settings, movesSpent: 3, lastTick: 4,
                                     status: status)
            let data: Data = try encoder.encode(state)
            let decoded: State = try decoder.decode(State.self, from: data)
            #expect(decoded == state)
            prints.insert(state.fingerprint)
        }
        #expect(prints.count == statuses.count)

        let actions: [Action] = [
            .turn(dial: 1, by: -3, tick: 2), .set(dial: 0, step: 5, tick: 3), .shift(selector: 0, by: 1, tick: 4),
            .undo(tick: 5), .redo(tick: 6), .restart(tick: 7), .commit(tick: 8),
        ]
        var ticks: [Int] = []
        for action in actions {
            let data: Data = try encoder.encode(action)
            let decoded: Action = try decoder.decode(Action.self, from: data)
            #expect(decoded == action)
            ticks.append(action.tick)
        }
        #expect(ticks == [2, 3, 4, 5, 6, 7, 8])
        let badTexts: [String] = ["\"blocked nowhere 1\"", "\"blocked node 1\"", "\"failed sometimes\"", "\"won\""]
        for text in badTexts {
            let refused: ClockStatus? = try? decoder.decode(ClockStatus.self, from: Data(text.utf8))
            #expect(refused == nil, "\(text)")
        }
    }
}
