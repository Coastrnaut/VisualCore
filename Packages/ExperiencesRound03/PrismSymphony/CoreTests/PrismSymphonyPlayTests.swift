// PrismSymphonyPlayTests — feature R03-G03-01 T-R03G0301-010 (agent C) (FR-R03G0301-008, 009, 011; clarification 4
// and the second pass; research D7, D9; contracts/prism-symphony-core.md "Action rules"). The play of a Prism Symphony
// level: a fixed script of 58 actions gives exactly the expected states and rejections (every rejection reason, each
// with its cue, and every rejection leaves the state and its fingerprint unchanged); a turn wraps from the last index
// to 0 and from 0 to the last; a set to the current index costs 1 move; a commit gives solved,
// blocked(.unsoundedChord), blocked(.conflict), failed(.noMovesLeft) and, on a certifiedImpossible level,
// failed(.impossible); undo, redo and restart restore exact fingerprints (at least 10 cases: undo from failed and from
// solved, an undone restart, redo cleared by a new turn); the fingerprint ignores the last tick only.
//
// The fixture level (`PrismPlayFixture`) is built from the contract only. Prisms: P0 adjustable [2, 5, 9] (start 0),
// P1 adjustable [1, 4] (start 0), P2 fixed [5], P3 fixed [7]. Voices: A source 6, path [P0, P1]; B source 11, path
// [P2]; C source 0, path [P3]. One junction at the path ends [2, 1, 1]: major, root 0, so {A2, 4, 7} must be {0, 4, 7}.
// One listed neighbour pair (A, 1)–(B, 0); no prism is shared, so no pair is implied. B ends at 11 + 5 = 4 and C at 7;
// A1 = 6 + t0 and A2 = A1 + t1 (mod 12). The six settings (P0 index, P1 index):
// - (0, 0): A1 8, A2 9 → junction 0 unsounded;
// - (0, 1): A1 8, A2 0 → sounded, 8 ≠ 11 → solved (the only solving setting);
// - (1, 0): A1 11, A2 0 → sounded, but A1 = B0 = 11 → conflict (A, 1)–(B, 0);
// - (1, 1): A1 11, A2 3 → unsounded and conflicting → the unsounded junction is the reason (precedence);
// - (2, 0): A1 3, A2 4 → unsounded (repeated hue 4); (2, 1): A1 3, A2 7 → unsounded (repeated hue 7).
// `fixtureJudgementsAreAsTheScriptAssumes` checks all six through the field and an explicit recomputation first.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
@testable import PrismSymphonyCore

/// The fixture level of the play tests (see the file header of `PrismSymphonyPlayTests`).
enum PrismPlayFixture {
    /// The listed neighbour pair (A, 1)–(B, 0).
    static let pair: NeighbourPair = NeighbourPair(a: VoicePosition(voice: 0, k: 1), b: VoicePosition(voice: 1, k: 0))

    /// The fixture level with the given id, budget and impossibility flag.
    static func level(id: String, budget: Int, impossible: Bool = false) throws -> PrismSymphonyLevel {
        let prisms: [SpectralPrism] = [
            SpectralPrism(allowed: [2, 5, 9], start: 0),
            SpectralPrism(allowed: [1, 4], start: 0),
            SpectralPrism(allowed: [5], start: 0),
            SpectralPrism(allowed: [7], start: 0),
        ]
        let voices: [SpectralVoice] = [
            SpectralVoice(source: 6, path: [0, 1]),
            SpectralVoice(source: 11, path: [2]),
            SpectralVoice(source: 0, path: [3]),
        ]
        let junctions: [ChordJunction] = [ChordJunction(at: [2, 1, 1], kind: .major, root: 0)]
        return try PrismSymphonyLevel(id: id, prisms: prisms, voices: voices, junctions: junctions,
                                      neighbours: [pair], budget: budget, certifiedImpossible: impossible)
    }

    /// The settings of P0 index `first` and P1 index `second` (the fixed prisms at 0).
    static func settings(_ first: Int, _ second: Int) -> PrismSettings {
        PrismSettings(indices: [first, second, 0, 0])
    }
}

@Suite struct PrismSymphonyPlayTests {
    typealias Action = PrismSymphonyAction
    typealias Play = PrismSymphonyPlay
    typealias State = PrismSymphonyState
    typealias Level = PrismSymphonyLevel
    typealias Fixture = PrismPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with these P0 and P1 indices, moves spent, status and last tick.
        case state(first: Int, second: Int, moves: Int, status: PrismStatus, tick: Int)
        /// Refused with this reason and cue.
        case rejected(RejectReason, RejectCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// The block of a commit at an unsounded setting.
    static let unsounded: PrismStatus = .blocked(.unsoundedChord(junction: 0))
    /// The block of a commit at (1, 0) while moves remain.
    static let conflict: PrismStatus = .blocked(.conflict(PrismPlayFixture.pair))

    /// An accepted scripted action.
    static func accept(_ action: Action, _ first: Int, _ second: Int, _ moves: Int, _ status: PrismStatus,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(first: first, second: second, moves: moves, status: status,
                                                    tick: tick))
    }

    /// A refused scripted action.
    static func reject(_ action: Action, _ reason: RejectReason, _ cue: RejectCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The fixed script on the fixture level of budget 9.
    static func script() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        s.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        s.append(accept(.turn(prism: 0, by: 1, tick: 1), 1, 0, 1, .playing, 1))
        s.append(accept(.turn(prism: 0, by: 1, tick: 2), 2, 0, 2, .playing, 2))
        s.append(accept(.turn(prism: 0, by: 1, tick: 3), 0, 0, 3, .playing, 3))
        s.append(accept(.turn(prism: 0, by: -1, tick: 4), 2, 0, 4, .playing, 4))
        s.append(reject(.turn(prism: 4, by: 1, tick: 5), .unknownControl, .shakePrism))
        s.append(reject(.turn(prism: -1, by: 1, tick: 5), .unknownControl, .shakePrism))
        s.append(reject(.set(prism: 4, index: 0, tick: 5), .unknownControl, .shakePrism))
        s.append(reject(.turn(prism: 2, by: 1, tick: 5), .fixedPrism, .lockPrism))
        s.append(reject(.set(prism: 3, index: 0, tick: 5), .fixedPrism, .lockPrism))
        s.append(reject(.turn(prism: 2, by: 0, tick: 5), .fixedPrism, .lockPrism))
        s.append(reject(.turn(prism: 0, by: 0, tick: 5), .invalidAmount, .shakePrism))
        s.append(reject(.turn(prism: 0, by: 2, tick: 5), .invalidAmount, .shakePrism))
        s.append(reject(.turn(prism: 1, by: -2, tick: 5), .invalidAmount, .shakePrism))
        s.append(reject(.set(prism: 0, index: 3, tick: 5), .indexOutOfRange, .shakePrism))
        s.append(reject(.set(prism: 0, index: -1, tick: 5), .indexOutOfRange, .shakePrism))
        s.append(reject(.set(prism: 1, index: 2, tick: 5), .indexOutOfRange, .shakePrism))
        s.append(reject(.turn(prism: 0, by: 1, tick: 3), .staleTick, .none))
        // An equal tick is accepted; a blocked play goes on.
        s.append(accept(.commit(tick: 4), 2, 0, 4, unsounded, 4))
        s.append(accept(.set(prism: 0, index: 2, tick: 5), 2, 0, 5, .playing, 5))
        s.append(accept(.set(prism: 0, index: 1, tick: 6), 1, 0, 6, .playing, 6))
        s.append(accept(.commit(tick: 6), 1, 0, 6, conflict, 6))
        s.append(accept(.set(prism: 1, index: 1, tick: 7), 1, 1, 7, .playing, 7))
        s.append(accept(.commit(tick: 7), 1, 1, 7, unsounded, 7))
        s.append(accept(.undo(tick: 8), 1, 1, 7, .playing, 8))
        s.append(accept(.undo(tick: 8), 1, 0, 6, conflict, 8))
        s.append(accept(.redo(tick: 9), 1, 1, 7, .playing, 9))
        s.append(accept(.set(prism: 0, index: 0, tick: 10), 0, 1, 8, .playing, 10))
        s.append(reject(.redo(tick: 10), .nothingToRedo, .none))
        s.append(accept(.commit(tick: 11), 0, 1, 8, .solved, 11))
        s.append(reject(.turn(prism: 0, by: 1, tick: 12), .levelEnded, .none))
        s.append(reject(.set(prism: 1, index: 0, tick: 12), .levelEnded, .none))
        s.append(reject(.commit(tick: 12), .levelEnded, .none))
        s.append(reject(.turn(prism: 9, by: 0, tick: 1), .levelEnded, .none))
        s.append(reject(.undo(tick: 3), .staleTick, .none))
        s.append(accept(.undo(tick: 12), 0, 1, 8, .playing, 12))
        s.append(accept(.turn(prism: 1, by: 1, tick: 13), 0, 0, 9, .playing, 13))
        s.append(reject(.turn(prism: 0, by: 1, tick: 14), .budgetExhausted, .flashBudget))
        s.append(reject(.set(prism: 0, index: 1, tick: 14), .budgetExhausted, .flashBudget))
        s.append(reject(.turn(prism: 2, by: 1, tick: 14), .fixedPrism, .lockPrism))
        s.append(reject(.set(prism: 0, index: 5, tick: 14), .indexOutOfRange, .shakePrism))
        s.append(reject(.turn(prism: 0, by: 0, tick: 14), .invalidAmount, .shakePrism))
        s.append(accept(.commit(tick: 14), 0, 0, 9, .failed(.noMovesLeft), 14))
        s.append(reject(.turn(prism: 0, by: 1, tick: 15), .levelEnded, .none))
        s.append(reject(.set(prism: 0, index: 0, tick: 15), .levelEnded, .none))
        s.append(reject(.commit(tick: 15), .levelEnded, .none))
        // Undo from failed, redo back, then an undone restart.
        s.append(accept(.undo(tick: 15), 0, 0, 9, .playing, 15))
        s.append(accept(.redo(tick: 15), 0, 0, 9, .failed(.noMovesLeft), 15))
        s.append(reject(.redo(tick: 15), .nothingToRedo, .none))
        s.append(accept(.restart(tick: 16), 0, 0, 0, .playing, 16))
        s.append(accept(.undo(tick: 16), 0, 0, 9, .failed(.noMovesLeft), 16))
        s.append(accept(.redo(tick: 16), 0, 0, 0, .playing, 16))
        s.append(accept(.set(prism: 1, index: 1, tick: 17), 0, 1, 1, .playing, 17))
        s.append(accept(.commit(tick: 17), 0, 1, 1, .solved, 17))
        s.append(accept(.restart(tick: 18), 0, 0, 0, .playing, 18))
        s.append(reject(.redo(tick: 18), .nothingToRedo, .none))
        s.append(reject(.turn(prism: 0, by: 1, tick: 2), .staleTick, .none))
        return s
    }

    @Test func fixtureJudgementsAreAsTheScriptAssumes() throws {
        let level: Level = try Fixture.level(id: "play-fixture", budget: 9)
        let firsts: [Int] = [2, 5, 9]
        let seconds: [Int] = [1, 4]
        for first in 0..<3 {
            for second in 0..<2 {
                let a1: Int = (6 + firsts[first]) % 12
                let a2: Int = (a1 + seconds[second]) % 12
                let sounded: Bool = [a2, 4, 7].sorted() == [0, 4, 7]
                let conflicting: Bool = a1 == 11  // B's source hue, position (B, 0)
                let judgement: PrismJudgement = PrismSymphonyField.judge(level, Fixture.settings(first, second))
                let label: String = "setting (\(first), \(second))"
                #expect(judgement.isSolved == (sounded && !conflicting), "\(label)")
                #expect((judgement.firstUnsounded == nil) == sounded, "\(label)")
                #expect(judgement.conflicts == (conflicting ? [Fixture.pair] : []), "\(label)")
                let block: PrismBlock = Play.block(of: judgement)
                if !sounded {
                    #expect(block == .unsoundedChord(junction: 0), "\(label)")
                } else if conflicting {
                    #expect(block == .conflict(Fixture.pair), "\(label)")
                }
            }
        }
        let solving: Bool = PrismSymphonyField.judge(level, Fixture.settings(0, 1)).isSolved
        #expect(solving)
        let precedence: PrismJudgement = PrismSymphonyField.judge(level, Fixture.settings(1, 1))
        #expect(precedence.conflicts == [Fixture.pair])
        #expect(Play.block(of: precedence) == .unsoundedChord(junction: 0))
    }

    @Test func startState() throws {
        let level: Level = try Fixture.level(id: "play-start", budget: 9)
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
        let level: Level = try Fixture.level(id: "play-script", budget: 9)
        let script: [ScriptStep] = Self.script()
        #expect(script.count >= 40)
        var play: Play = Play(level: level)
        var reasons: Set<RejectReason> = []
        var rejections: Int = 0
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: State = play.state
            let beforePrint: String = play.state.fingerprint
            let result: Result<State, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let first, let second, let moves, let status, let tick):
                let accepted: State? = try? result.get()
                #expect(accepted == play.state, "action \(index)")
                #expect(play.state.settings == Fixture.settings(first, second), "action \(index)")
                #expect(play.state.movesSpent == moves, "action \(index)")
                #expect(play.state.status == status, "action \(index)")
                #expect(play.state.lastTick == tick, "action \(index)")
                #expect(play.state.levelFingerprint == level.fingerprint, "action \(index)")
            case .rejected(let reason, let cue):
                let expected: Result<State, ActionRejected> = .failure(ActionRejected(reason: reason, cue: cue))
                #expect(result == expected, "action \(index)")
                #expect(play.state == before, "action \(index)")
                let afterPrint: String = play.state.fingerprint
                #expect(afterPrint == beforePrint, "action \(index)")
                reasons.insert(reason)
                rejections += 1
            }
        }
        #expect(rejections >= 20)
        let all: Set<RejectReason> = [.unknownControl, .fixedPrism, .indexOutOfRange, .invalidAmount,
                                      .budgetExhausted, .levelEnded, .staleTick, .nothingToUndo, .nothingToRedo]
        #expect(reasons == all)
        #expect(play.level == level)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let level: Level = try Fixture.level(id: "play-script", budget: 9)
        let script: [ScriptStep] = Self.script()
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        var prints: [String] = []
        for step in script {
            let a: Result<State, ActionRejected> = first.apply(step.action)
            let b: Result<State, ActionRejected> = second.apply(step.action)
            #expect(a == b)
            let fa: String = first.state.fingerprint
            let fb: String = second.state.fingerprint
            #expect(fa == fb)
            prints.append(fa)
        }
        #expect(prints.count == script.count)
    }

    @Test func turnWrapsBothWays() throws {
        let level: Level = try Fixture.level(id: "play-wrap", budget: 50)
        var play: Play = Play(level: level)
        let toLast: Result<State, ActionRejected> = play.apply(.set(prism: 0, index: 2, tick: 0))
        let last: State? = try? toLast.get()
        #expect(last?.settings == Fixture.settings(2, 0))
        let up: Result<State, ActionRejected> = play.apply(.turn(prism: 0, by: 1, tick: 0))
        let wrapped: State? = try? up.get()
        #expect(wrapped?.settings == Fixture.settings(0, 0))
        let down: Result<State, ActionRejected> = play.apply(.turn(prism: 0, by: -1, tick: 0))
        let back: State? = try? down.get()
        #expect(back?.settings == Fixture.settings(2, 0))
        let twoUp: Result<State, ActionRejected> = play.apply(.turn(prism: 1, by: 1, tick: 0))
        let second: State? = try? twoUp.get()
        #expect(second?.settings == Fixture.settings(2, 1))
        let twoWrap: Result<State, ActionRejected> = play.apply(.turn(prism: 1, by: 1, tick: 0))
        let secondWrapped: State? = try? twoWrap.get()
        #expect(secondWrapped?.settings == Fixture.settings(2, 0))
        let twoDown: Result<State, ActionRejected> = play.apply(.turn(prism: 1, by: -1, tick: 0))
        let secondBack: State? = try? twoDown.get()
        #expect(secondBack?.settings == Fixture.settings(2, 1))
        #expect(play.state.movesSpent == 6)
        let outside: Result<State, ActionRejected> = play.apply(.set(prism: 0, index: 3, tick: 0))
        #expect(outside == .failure(ActionRejected(reason: .indexOutOfRange, cue: .shakePrism)))
    }

    @Test func setToCurrentIndexCostsOneMove() throws {
        let level: Level = try Fixture.level(id: "play-same", budget: 9)
        var play: Play = Play(level: level)
        let startPrint: String = play.state.fingerprint
        let same: Result<State, ActionRejected> = play.apply(.set(prism: 0, index: 0, tick: 0))
        let state: State? = try? same.get()
        #expect(state?.settings == Fixture.settings(0, 0))
        #expect(state?.movesSpent == 1)
        let samePrint: String = play.state.fingerprint
        #expect(samePrint != startPrint)
        let undo: Result<State, ActionRejected> = play.apply(.undo(tick: 0))
        let undone: State? = try? undo.get()
        #expect(undone?.movesSpent == 0)
        let undonePrint: String = play.state.fingerprint
        #expect(undonePrint == startPrint)
    }

    @Test func budgetSpentRefusesMovesButNotUndoOrRestart() throws {
        let level: Level = try Fixture.level(id: "play-budget", budget: 14)
        var play: Play = Play(level: level)
        for tick in 0..<14 {
            let result: Result<State, ActionRejected> = play.apply(.turn(prism: 0, by: 1, tick: tick))
            let state: State? = try? result.get()
            #expect(state?.movesSpent == tick + 1, "turn \(tick)")
        }
        #expect(play.state.settings == Fixture.settings(14 % 3, 0))
        let spentPrint: String = play.state.fingerprint
        let refused: Result<State, ActionRejected> = play.apply(.turn(prism: 0, by: 1, tick: 14))
        #expect(refused == .failure(ActionRejected(reason: .budgetExhausted, cue: .flashBudget)))
        let refusedPrint: String = play.state.fingerprint
        #expect(refusedPrint == spentPrint)
        let undo: Result<State, ActionRejected> = play.apply(.undo(tick: 14))
        let undone: State? = try? undo.get()
        #expect(undone?.movesSpent == 13)
        let restart: Result<State, ActionRejected> = play.apply(.restart(tick: 15))
        let restarted: State? = try? restart.get()
        #expect(restarted?.movesSpent == 0)
        #expect(restarted?.settings == level.startSettings)
    }

    @Test func commitOnCertifiedImpossibleLevelFails() throws {
        let level: Level = try Fixture.level(id: "play-impossible", budget: 9, impossible: true)
        var play: Play = Play(level: level)
        // Even the witness setting fails: the certificate takes precedence over the judgement.
        let set: Result<State, ActionRejected> = play.apply(.set(prism: 1, index: 1, tick: 1))
        let afterSet: State? = try? set.get()
        #expect(afterSet?.settings == Fixture.settings(0, 1))
        let setPrint: String = play.state.fingerprint
        let commit: Result<State, ActionRejected> = play.apply(.commit(tick: 1))
        let failed: State? = try? commit.get()
        #expect(failed?.status == .failed(.impossible))
        let failedPrint: String = play.state.fingerprint
        let turn: Result<State, ActionRejected> = play.apply(.turn(prism: 0, by: 1, tick: 1))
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
        // Budget 4: the fourth move (after an undone solve) spends the budget, so the last commit fails.
        let level: Level = try Fixture.level(id: "play-outcomes", budget: 4)
        var play: Play = Play(level: level)
        var statuses: [PrismStatus] = []
        let actions: [Action] = [
            .commit(tick: 0), .turn(prism: 0, by: 1, tick: 0), .commit(tick: 0), .turn(prism: 0, by: -1, tick: 0),
            .turn(prism: 1, by: 1, tick: 0), .commit(tick: 0), .undo(tick: 0), .turn(prism: 1, by: 1, tick: 0),
            .commit(tick: 0),
        ]
        for action in actions {
            let result: Result<State, ActionRejected> = play.apply(action)
            let state: State? = try? result.get()
            statuses.append(state?.status ?? .playing)
        }
        let expected: [PrismStatus] = [
            Self.unsounded, .playing, Self.conflict, .playing, .playing, .solved, .playing, .playing,
            .failed(.noMovesLeft),
        ]
        #expect(statuses == expected)
        #expect(play.state.settings == Fixture.settings(0, 0))
        #expect(play.state.movesSpent == 4)
    }

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        // Every action at tick 0, so the last tick never differs between the states compared.
        let level: Level = try Fixture.level(id: "play-undo", budget: 2)
        var play: Play = Play(level: level)
        var cases: Int = 0
        let start: String = play.state.fingerprint

        _ = play.apply(.turn(prism: 0, by: 1, tick: 0))
        let one: String = play.state.fingerprint
        _ = play.apply(.commit(tick: 0))
        let blocked: String = play.state.fingerprint
        #expect(play.state.status == Self.conflict)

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

        _ = play.apply(.turn(prism: 0, by: 1, tick: 0))
        _ = play.apply(.turn(prism: 0, by: 1, tick: 0))
        let spent: String = play.state.fingerprint
        #expect(play.state.settings == Fixture.settings(2, 0))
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
        #expect(play.state.settings == Fixture.settings(1, 0))
        #expect(play.state.movesSpent == 1)

        // From (1, 0) with one move left: a turn spends the budget; undo gives the move back.
        _ = play.apply(.turn(prism: 1, by: 1, tick: 0))
        #expect(play.state.settings == Fixture.settings(1, 1))
        _ = play.apply(.undo(tick: 0))
        _ = play.apply(.set(prism: 0, index: 0, tick: 0))
        #expect(play.state.settings == Fixture.settings(0, 0))
        #expect(play.state.movesSpent == 2)
        _ = play.apply(.restart(tick: 0))
        _ = play.apply(.set(prism: 1, index: 1, tick: 0))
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
        _ = play.apply(.undo(tick: 0))
        _ = play.apply(.undo(tick: 0))
        let undoSet: String = play.state.fingerprint
        #expect(undoSet == start)
        cases += 1

        #expect(cases >= 10)
        #expect(play.level == level)
    }

    @Test func newTurnClearsRedo() throws {
        let level: Level = try Fixture.level(id: "play-redo", budget: 9)
        var play: Play = Play(level: level)
        _ = play.apply(.turn(prism: 1, by: 1, tick: 0))
        _ = play.apply(.undo(tick: 0))
        let undonePrint: String = play.state.fingerprint
        _ = play.apply(.turn(prism: 0, by: 1, tick: 0))
        let redo: Result<State, ActionRejected> = play.apply(.redo(tick: 0))
        #expect(redo == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))
        #expect(play.state.settings == Fixture.settings(1, 0))
        _ = play.apply(.undo(tick: 0))
        let back: String = play.state.fingerprint
        #expect(back == undonePrint)
    }

    @Test func fingerprintIgnoresLastTickOnly() throws {
        let level: Level = try Fixture.level(id: "play-print", budget: 9)
        var early: Play = Play(level: level)
        var late: Play = Play(level: level)
        _ = early.apply(.turn(prism: 0, by: 1, tick: 3))
        _ = late.apply(.turn(prism: 0, by: 1, tick: 900))
        #expect(early.state.lastTick != late.state.lastTick)
        let earlyPrint: String = early.state.fingerprint
        let latePrint: String = late.state.fingerprint
        #expect(earlyPrint == latePrint)
        _ = late.apply(.commit(tick: 900))
        let committedPrint: String = late.state.fingerprint
        #expect(committedPrint != earlyPrint)

        let statuses: [PrismStatus] = [
            .playing, .solved, .blocked(.unsoundedChord(junction: 0)), .blocked(.unsoundedChord(junction: 1)),
            .blocked(.conflict(Fixture.pair)), .failed(.noMovesLeft), .failed(.impossible),
        ]
        var prints: Set<String> = []
        for status in statuses {
            let state: State = State(levelFingerprint: level.fingerprint, settings: Fixture.settings(0, 0),
                                     movesSpent: 1, lastTick: 4, status: status)
            prints.insert(state.fingerprint)
        }
        #expect(prints.count == statuses.count)
    }

    @Test func actionsCodeExactly() throws {
        let actions: [Action] = [
            .turn(prism: 1, by: -1, tick: 2), .set(prism: 0, index: 2, tick: 3), .undo(tick: 4), .redo(tick: 5),
            .restart(tick: 6), .commit(tick: 7),
        ]
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder: JSONDecoder = JSONDecoder()
        var ticks: [Int] = []
        for action in actions {
            let data: Data = try encoder.encode(action)
            let decoded: Action = try decoder.decode(Action.self, from: data)
            #expect(decoded == action)
            ticks.append(action.tick)
        }
        #expect(ticks == [2, 3, 4, 5, 6, 7])
    }
}
