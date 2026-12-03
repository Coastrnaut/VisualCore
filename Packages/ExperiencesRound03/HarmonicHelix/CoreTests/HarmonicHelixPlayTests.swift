// HarmonicHelixPlayTests — feature R03-G01-01 T-R03G0101-007 (agent B) (FR-R03G0101-008, 009, 011;
// SC-R03G0101-003, 005; clarification Q5; research D5; contracts/harmonic-helix-core.md). The play of a Harmonic Helix
// level: a fixed script of 55 actions gives exactly the expected states and rejections (every rejection reason, each
// with its cue, and every rejection leaves the fingerprint unchanged); a turn wraps 63 → 0 and 0 → 63; a commit gives
// solved, blocked, failed(.noMovesLeft) and, on a certifiedImpossible level, failed(.impossible); undo, redo and
// restart restore exact fingerprints (at least 10 cases, undo from failed and an undone restart among them); the state
// and actions code and decode exactly. The levels are built here from the contract only: one nearly straight spiral
// (x and y harmonics of amplitude 4,096 and frequency 1, so the dial on x moves the whole spiral sideways), a dial of
// 64 steps on x, and one ring of radius 200 centred on sample 32 of the spiral at dial step 16. With the x phase at
// 16,384, step s puts the spiral at x ≈ 4,096 · cos(2π s / 64): steps 16 and 48 pass the ring, every other step
// misses it by about 400 grid units or more; the tests check that through the judgement before relying on it.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixPlayTests {
    typealias Action = HarmonicHelixAction
    typealias Play = HarmonicHelixPlay
    typealias State = HarmonicHelixState
    typealias Level = HarmonicHelixLevel

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with these steps, moves spent, status and last tick.
        case state(steps: [Int], moves: Int, status: HelixStatus, tick: Int)
        /// Refused with this reason and cue.
        case rejected(RejectReason, RejectCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// The dial step whose spiral passes the ring.
    static let target: Int = 16
    /// The other dial step whose spiral passes the ring (x mirrored to within 25 grid units).
    static let mirror: Int = 48
    /// The block a commit at a step that misses the ring gives.
    static let missed: HelixStatus = .blocked(.ringMissed(spiral: 0, order: 0))

    /// The nearly straight spiral of every test level.
    static func spiral() -> HelixSpiral {
        let x: [Harmonic] = [Harmonic(amplitude: 4_096, frequency: 1, phase: 16_384)]
        let y: [Harmonic] = [Harmonic(amplitude: 4_096, frequency: 1, phase: 0)]
        return HelixSpiral(x: x, y: y, rise: 64, samples: 64)
    }

    /// A level of one spiral, one dial of `steps` steps on harmonic x 0 (start 0) and one ring of radius 200 centred
    /// on sample 32 of the spiral at dial step `target`, spin 0.
    static func level(id: String, steps: Int = 64, target: Int = 16, budget: Int,
                      impossible: Bool = false) throws -> Level {
        let spirals: [HelixSpiral] = [spiral()]
        let dials: [HelixDial] = [HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: steps, start: 0)]
        let probeRing: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 0), radius: 1)
        let probe: Level = try Level(id: id, spirals: spirals, dials: dials, rings: [probeRing], volumes: [],
                                     budget: budget, spin: 0)
        let points: [GridPoint] = HarmonicHelixField.samples(probe, spiral: 0, steps: [target], spinTick: 0)
        let centre: GridPoint = points[32]
        let ring: HelixRing = HelixRing(spiral: 0, order: 0, centre: centre, radius: 200)
        return try Level(id: id, spirals: spirals, dials: dials, rings: [ring], volumes: [], budget: budget, spin: 0,
                         certifiedImpossible: impossible)
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ steps: [Int], _ moves: Int, _ status: HelixStatus,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(steps: steps, moves: moves, status: status, tick: tick))
    }

    /// A refused scripted action.
    static func reject(_ action: Action, _ reason: RejectReason, _ cue: RejectCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The fixed script on the level of budget 6 (comments give the stacks where they matter).
    static func script() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        s.append(accept(.turn(dial: 0, by: 1, tick: 1), [1], 1, .playing, 1))
        s.append(accept(.turn(dial: 0, by: -2, tick: 2), [63], 2, .playing, 2))
        s.append(accept(.turn(dial: 0, by: 1, tick: 3), [0], 3, .playing, 3))
        s.append(reject(.turn(dial: 1, by: 1, tick: 4), .unknownDial, .shakeDial))
        s.append(reject(.turn(dial: -1, by: 1, tick: 4), .unknownDial, .shakeDial))
        s.append(reject(.turn(dial: 0, by: 0, tick: 4), .invalidAmount, .shakeDial))
        s.append(reject(.turn(dial: 0, by: 65, tick: 4), .invalidAmount, .shakeDial))
        s.append(reject(.turn(dial: 0, by: -65, tick: 4), .invalidAmount, .shakeDial))
        s.append(reject(.set(dial: 0, step: 64, tick: 4), .stepOutOfRange, .shakeDial))
        s.append(reject(.set(dial: 0, step: -1, tick: 4), .stepOutOfRange, .shakeDial))
        s.append(reject(.set(dial: 2, step: 64, tick: 4), .unknownDial, .shakeDial))
        s.append(reject(.turn(dial: 0, by: 1, tick: 2), .staleTick, .none))
        s.append(reject(.redo(tick: 4), .nothingToRedo, .none))
        s.append(accept(.commit(tick: 4), [0], 3, missed, 4))
        s.append(accept(.turn(dial: 0, by: 16, tick: 5), [16], 4, .playing, 5))
        s.append(accept(.undo(tick: 5), [0], 3, missed, 5))
        s.append(accept(.redo(tick: 5), [16], 4, .playing, 5))
        s.append(accept(.commit(tick: 6), [16], 4, .solved, 6))
        s.append(reject(.turn(dial: 0, by: 1, tick: 6), .levelEnded, .none))
        s.append(reject(.set(dial: 0, step: 3, tick: 7), .levelEnded, .none))
        s.append(reject(.commit(tick: 7), .levelEnded, .none))
        s.append(reject(.turn(dial: 5, by: 0, tick: 1), .levelEnded, .none))
        s.append(reject(.undo(tick: 2), .staleTick, .none))
        s.append(accept(.undo(tick: 7), [16], 4, .playing, 7))
        s.append(accept(.set(dial: 0, step: 20, tick: 8), [20], 5, .playing, 8))
        s.append(accept(.set(dial: 0, step: 30, tick: 8), [30], 6, .playing, 8))
        s.append(reject(.turn(dial: 0, by: 1, tick: 9), .budgetExhausted, .flashBudget))
        s.append(reject(.set(dial: 0, step: 1, tick: 9), .budgetExhausted, .flashBudget))
        s.append(reject(.turn(dial: 1, by: 1, tick: 9), .unknownDial, .shakeDial))
        s.append(reject(.turn(dial: 0, by: 0, tick: 9), .invalidAmount, .shakeDial))
        s.append(reject(.set(dial: 0, step: 64, tick: 9), .stepOutOfRange, .shakeDial))
        s.append(accept(.commit(tick: 9), [30], 6, .failed(.noMovesLeft), 9))
        s.append(reject(.turn(dial: 0, by: 1, tick: 10), .levelEnded, .none))
        s.append(accept(.undo(tick: 10), [30], 6, .playing, 10))
        s.append(accept(.undo(tick: 10), [20], 5, .playing, 10))
        s.append(accept(.redo(tick: 11), [30], 6, .playing, 11))
        s.append(accept(.redo(tick: 11), [30], 6, .failed(.noMovesLeft), 11))
        s.append(reject(.redo(tick: 11), .nothingToRedo, .none))
        s.append(accept(.restart(tick: 12), [0], 0, .playing, 12))
        s.append(accept(.undo(tick: 12), [30], 6, .failed(.noMovesLeft), 12))
        s.append(accept(.redo(tick: 12), [0], 0, .playing, 12))
        s.append(accept(.turn(dial: 0, by: -16, tick: 13), [48], 1, .playing, 13))
        s.append(accept(.commit(tick: 13), [48], 1, .solved, 13))
        s.append(accept(.restart(tick: 14), [0], 0, .playing, 14))
        s.append(accept(.turn(dial: 0, by: 64, tick: 14), [0], 1, .playing, 14))
        s.append(accept(.undo(tick: 15), [0], 0, .playing, 15))
        s.append(accept(.undo(tick: 15), [48], 1, .solved, 15))
        s.append(reject(.turn(dial: 0, by: 1, tick: 16), .levelEnded, .none))
        s.append(accept(.restart(tick: 16), [0], 0, .playing, 16))
        s.append(reject(.redo(tick: 16), .nothingToRedo, .none))
        s.append(accept(.set(dial: 0, step: 63, tick: 17), [63], 1, .playing, 17))
        s.append(accept(.turn(dial: 0, by: 1, tick: 17), [0], 2, .playing, 17))
        s.append(accept(.commit(tick: 17), [0], 2, missed, 17))
        s.append(reject(.turn(dial: 0, by: 1, tick: 3), .staleTick, .none))
        return s
    }

    @Test func levelGeometryIsAsTheScriptAssumes() throws {
        let level: Level = try Self.level(id: "play-script", budget: 6)
        let solving: [Int] = [Self.target, Self.mirror]
        for step in solving {
            let judgement: HelixJudgement = HarmonicHelixField.judge(level, steps: [step])
            #expect(judgement.isSolved, "step \(step)")
        }
        let missing: [Int] = [0, 1, 15, 17, 20, 30, 47, 49, 63]
        for step in missing {
            let judgement: HelixJudgement = HarmonicHelixField.judge(level, steps: [step])
            #expect(!judgement.isSolved, "step \(step)")
            #expect(judgement.ringPasses == [[false]], "step \(step)")
            let block: HelixBlock = Play.block(of: judgement)
            #expect(block == .ringMissed(spiral: 0, order: 0), "step \(step)")
        }
    }

    @Test func startState() throws {
        let level: Level = try Self.level(id: "play-start", budget: 6)
        let play: Play = Play(level: level)
        #expect(play.state.levelFingerprint == level.fingerprint)
        #expect(play.state.steps == [0])
        #expect(play.state.movesSpent == 0)
        #expect(play.state.lastTick == 0)
        #expect(play.state.status == .playing)
        #expect(play.state.fingerprint.count == 64)
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let level: Level = try Self.level(id: "play-script", budget: 6)
        let script: [ScriptStep] = Self.script()
        #expect(script.count >= 40)
        var play: Play = Play(level: level)
        var reasons: Set<RejectReason> = []
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: String = play.state.fingerprint
            let result: Result<State, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let steps, let moves, let status, let tick):
                let accepted: State? = try? result.get()
                #expect(accepted == play.state, "action \(index)")
                #expect(play.state.steps == steps, "action \(index)")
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
        let all: Set<RejectReason> = [.unknownDial, .stepOutOfRange, .budgetExhausted, .levelEnded, .staleTick,
                                      .nothingToUndo, .nothingToRedo, .invalidAmount]
        #expect(reasons == all)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let level: Level = try Self.level(id: "play-script", budget: 6)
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
        let level: Level = try Self.level(id: "play-wrap", budget: 50)
        var play: Play = Play(level: level)
        let toLast: Result<State, ActionRejected> = play.apply(.set(dial: 0, step: 63, tick: 0))
        let last: State? = try? toLast.get()
        #expect(last?.steps == [63])
        let up: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: 1, tick: 0))
        let wrapped: State? = try? up.get()
        #expect(wrapped?.steps == [0])
        let down: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: -1, tick: 0))
        let back: State? = try? down.get()
        #expect(back?.steps == [63])
        let far: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: -64, tick: 0))
        let same: State? = try? far.get()
        #expect(same?.steps == [63])
        #expect(play.state.movesSpent == 4)
    }

    @Test func commitOnCertifiedImpossibleLevelFails() throws {
        let level: Level = try Self.level(id: "play-impossible", budget: 6, impossible: true)
        var play: Play = Play(level: level)
        let set: Result<State, ActionRejected> = play.apply(.set(dial: 0, step: Self.target, tick: 1))
        let afterSet: State? = try? set.get()
        #expect(afterSet?.steps == [Self.target])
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

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        // Every action at tick 0, so the last tick never differs between the states compared.
        let level: Level = try Self.level(id: "play-undo", budget: 2)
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
        #expect(play.state.steps == [5])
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
        #expect(play.state.steps == [2])
        #expect(play.state.movesSpent == 1)

        _ = play.apply(.set(dial: 0, step: Self.target, tick: 0))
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

    @Test func newActionClearsRedo() throws {
        let level: Level = try Self.level(id: "play-redo", budget: 6)
        var play: Play = Play(level: level)
        _ = play.apply(.turn(dial: 0, by: 1, tick: 0))
        _ = play.apply(.undo(tick: 0))
        _ = play.apply(.turn(dial: 0, by: 2, tick: 0))
        let redo: Result<State, ActionRejected> = play.apply(.redo(tick: 0))
        #expect(redo == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))
        #expect(play.state.steps == [2])
    }

    @Test func statesAndActionsCodeExactly() throws {
        let statuses: [HelixStatus] = [
            .playing, .solved, .blocked(.ringMissed(spiral: 2, order: 1)), .blocked(.outOfOrder(spiral: 1)),
            .blocked(.volume(HelixContact(spiral: 0, segment: 17, volume: 3))), .blocked(.heldOnly(4)),
            .failed(.noMovesLeft), .failed(.impossible),
        ]
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder: JSONDecoder = JSONDecoder()
        var prints: Set<String> = []
        for status in statuses {
            let state: State = State(levelFingerprint: "abc", steps: [1, 2], movesSpent: 3, lastTick: 4, status: status)
            let data: Data = try encoder.encode(state)
            let decoded: State = try decoder.decode(State.self, from: data)
            #expect(decoded == state)
            prints.insert(state.fingerprint)
        }
        #expect(prints.count == statuses.count)

        let actions: [Action] = [
            .turn(dial: 1, by: -3, tick: 2), .set(dial: 0, step: 5, tick: 3), .undo(tick: 4), .redo(tick: 5),
            .restart(tick: 6), .commit(tick: 7),
        ]
        for action in actions {
            let data: Data = try encoder.encode(action)
            let decoded: Action = try decoder.decode(Action.self, from: data)
            #expect(decoded == action)
        }
        let bad: Data = Data("\"blocked nowhere 1\"".utf8)
        let refused: HelixStatus? = try? decoder.decode(HelixStatus.self, from: bad)
        #expect(refused == nil)
    }
}
