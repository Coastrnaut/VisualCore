// SinewaveSculptorPlayTests — feature R03-G11-01 T-R03G1101-011 (agent C) (FR-R03G1101-008, 009, 011; User Stories
// 2 and 4; clarifications 1 and 3; spec decisions 5 and 8, §Replay, invalid actions, UI and limits and edge cases
// "non-increasing tick", "budget spent", "restart at the start" and "repeated commit";
// contracts/sinewave-sculptor-core.md). The play of a Sinewave Sculptor level: a fixed script of 75 actions (52 on
// `r03-g11-fx-small`, 15 on counterexample 1, 8 on a loop whose harmonic 1 has one phase) gives exactly the expected
// states and rejections — all 9 rejection reasons, each with the cue of spec §Replay, invalid actions, every rejection
// leaving the play and its fingerprint unchanged: `unknownControl` for `harmonic3.phase` on a three-harmonic level,
// `harmonic0.colour`, `harmonic-1.phase`, `harmonic01.phase`, the empty id and `harmonic1.mode`, `badDirection` for 0
// and 2, `fixedDial` for a one-entry amplitude list and one-entry phase lists, `amplitudeStop` at both ends of an
// amplitude list, `budgetExhausted`, `levelEnded` for a step, undo, redo, restart and commit after `solved` and after
// `impossible`, `staleTick` for an equal tick, a lower tick and a negative first tick, `nothingToUndo`,
// `nothingToRedo` — and the validation order (ended, stale, control, direction, lock, stop, budget); US2 AS1–AS4 and
// US4 AS1–AS2 exactly as written; the commit outcomes (solved; a failed commit that leaves the setting, the moves and
// the undo and redo lists unchanged and play open; a commit with the budget spent; a repeated commit with the same
// judgement; `impossible` on a `certifiedImpossible` level); a step that makes an edge touch a void or loses a window
// is accepted (FR-R03G1101-008); turning a silent harmonic's phase is accepted and costs 1 move (clarification 1); a
// dial step costs 1 move, the others none; phases wrap over their allowed lists and amplitudes stop; undo, redo and
// restart restore exact fingerprints (16 cases); the same accepted actions on different ticks give the same
// fingerprints; the SHA-256 of the script's fingerprints, each followed by LF, is pinned (FR-R03G1101-011 replay).
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed value and records an issue; the lead
// pins the value after two host runs agree.
//
// Fixture levels (`SculptorPlayFixture`), from spec §Certified fixture and §Counterexamples; every judgement below was
// checked by the independent Python model of the specify step (2026-12-22):
// - `small`: `r03-g11-fx-small` (budget 6; harmonic 0 frequency 1, amplitude 6 and phase 0 fixed; harmonic 1
//   frequency −2, amplitudes 0 … 3, phases 0, 3, … 21; harmonic 2 frequency 3, amplitudes 0 … 2, phases 0, 4, … 20;
//   windows (208 … 240, −16 … 16), (−192 … −160, −128 … −96), (144 … 176, −64 … −32); void (−212 … −188, −68 … −44)).
//   Settings are written amplitudes; phases. Start 6,0,0; 0,0,0: missedWindow(0). The only solution is 6,1,1; 0,0,16.
//   Judgements used: 6,1,0; 0,0,0 and 6,1,2; 0,3,16: missedWindow(1); 6,1,1; 0,0,0 and 6,1,1; 0,0,20 and
//   6,1,2; 0,0,16 and 6,1,1; 0,3,16 and 6,2,0; 0,0,20: missedWindow(0); 6,1,1; 0,3,20: missedWindow(2);
//   6,1,1; 0,6,20: voidTouched(0, 13) (counterexample 2).
// - `fixedPhase`: fx-small with harmonic 1's phases [0] (72 settings); its start misses window 0.
// - `counterexample1`: harmonic 0 frequency 1, amplitude 6, phase 0 fixed; harmonic 1 frequency −2, amplitudes 0 … 2,
//   phases 0, 3, … 21; windows (160 … 224, −32 … 32), (−128 … −64, −192 … −128), (−128 … −64, 128 … 192); no void;
//   budget 6; every setting refuted, so `certifiedImpossible`.
//
// Levels are built with agent B's initializers `SinewaveSculptorLevel(version:id:harmonics:windows:voids:budget:
// certifiedImpossible:)`, `Harmonic(frequency:amplitude:allowedAmplitudes:phase:allowedPhases:)`,
// `Box(xLo:xHi:yLo:yHi:)` and `LoopSetting(amplitudes:phases:)`; only `SculptorPlayFixture` builds levels. Explicit
// types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

/// The fixture levels of the play tests (file header).
private enum SculptorPlayFixture {
    typealias Level = SinewaveSculptorLevel

    /// Harmonic 1's eight phases of fx-small.
    static let phases1: [Int] = [0, 3, 6, 9, 12, 15, 18, 21]

    /// `r03-g11-fx-small` with the given id, budget, start amplitudes and phases and harmonic 1's allowed phases.
    static func small(id: String = "r03-g11-fx-small", budget: Int = 6, amplitudes: [Int] = [6, 0, 0],
                      phases: [Int] = [0, 0, 0], phases1: [Int] = SculptorPlayFixture.phases1) throws -> Level {
        let harmonics: [Level.Harmonic] = [
            Level.Harmonic(frequency: 1, amplitude: amplitudes[0], allowedAmplitudes: [6], phase: phases[0],
                           allowedPhases: [0]),
            Level.Harmonic(frequency: -2, amplitude: amplitudes[1], allowedAmplitudes: [0, 1, 2, 3], phase: phases[1],
                           allowedPhases: phases1),
            Level.Harmonic(frequency: 3, amplitude: amplitudes[2], allowedAmplitudes: [0, 1, 2], phase: phases[2],
                           allowedPhases: [0, 4, 8, 12, 16, 20]),
        ]
        let windows: [Level.Box] = [
            Level.Box(xLo: 208, xHi: 240, yLo: -16, yHi: 16), Level.Box(xLo: -192, xHi: -160, yLo: -128, yHi: -96),
            Level.Box(xLo: 144, xHi: 176, yLo: -64, yHi: -32),
        ]
        let voids: [Level.Box] = [Level.Box(xLo: -212, xHi: -188, yLo: -68, yHi: -44)]
        return try Level(version: 1, id: id, harmonics: harmonics, windows: windows, voids: voids, budget: budget,
                         certifiedImpossible: false)
    }

    /// fx-small with harmonic 1's phase fixed at 0.
    static func fixedPhase() throws -> Level {
        try small(id: "r03-g11-play-fixed-phase", phases1: [0])
    }

    /// Counterexample 1 with its impossibility certificate.
    static func counterexample1(id: String = "r03-g11-play-cx-order") throws -> Level {
        let harmonics: [Level.Harmonic] = [
            Level.Harmonic(frequency: 1, amplitude: 6, allowedAmplitudes: [6], phase: 0, allowedPhases: [0]),
            Level.Harmonic(frequency: -2, amplitude: 0, allowedAmplitudes: [0, 1, 2], phase: 0, allowedPhases: phases1),
        ]
        let windows: [Level.Box] = [
            Level.Box(xLo: 160, xHi: 224, yLo: -32, yHi: 32), Level.Box(xLo: -128, xHi: -64, yLo: -192, yHi: -128),
            Level.Box(xLo: -128, xHi: -64, yLo: 128, yHi: 192),
        ]
        return try Level(version: 1, id: id, harmonics: harmonics, windows: windows, voids: [], budget: 6,
                         certifiedImpossible: true)
    }
}

@Suite struct SinewaveSculptorPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1101-011, FR-R03G1101-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "b31a71bc5b55052b0c75bcceffe070a12d8a3b75e20556741f8a7f9e46acce00"

    typealias Action = SinewaveSculptorAction
    typealias Play = SinewaveSculptorPlay
    typealias Outcome = SinewaveSculptorPlay.Outcome
    typealias Level = SinewaveSculptorLevel
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = SculptorPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the setting, moves, outcome and last tick.
        case state(setting: LoopSetting, moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A step of `control` by `direction` on `tick`.
    static func st(_ control: String, _ direction: Int, _ tick: Int) -> Action {
        .step(control: control, direction: direction, tick: tick)
    }

    /// The setting of the given amplitudes and phases.
    static func s(_ amplitudes: [Int], _ phases: [Int]) -> LoopSetting {
        LoopSetting(amplitudes: amplitudes, phases: phases)
    }

    /// The failed-commit outcome of a missed window.
    static func missed(_ window: Int) -> Outcome {
        .failedCommit(.missedWindow(window: window))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ setting: LoopSetting, _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(setting: setting, moves: moves, outcome: outcome, tick: tick))
    }

    /// A refused scripted action with the cue of its reason, written out.
    static func reject(_ action: Action, _ reason: Reason, _ cue: Cue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The rejection carried by `result`, or nil when it was accepted.
    static func rejection(_ result: Result<Outcome, ActionRejected>) -> ActionRejected? {
        switch result {
        case .success: nil
        case .failure(let rejection): rejection
        }
    }

    /// The fixed script on fx-small (budget 6; start 6,0,0; 0,0,0). In order: empty undo and redo before the first
    /// tick; a failed commit on tick 0 and an equal stale tick; unknown controls; bad directions (direction before
    /// lock); the fixed fundamental; the amplitude stop at the bottom; stale before control; harmonic 1 added and a
    /// failed commit; harmonic 2 added and a failed commit; harmonic 2's phase 0 → 20 → 16 (the solution) with undo and
    /// redo; harmonic 2's amplitude to its top and the stop; the last move; the budget, then stop, lock and direction
    /// before the budget; a failed commit with the budget spent, repeated; nothing to redo; undo back to the solution;
    /// an undone restart, a restart at the start, redo cleared by a restart; a lower stale tick; the solving commit and
    /// the level-ended refusals of every action kind (ended before stale and control).
    static func script() -> [ScriptStep] {
        let start: LoopSetting = s([6, 0, 0], [0, 0, 0])
        let solution: LoopSetting = s([6, 1, 1], [0, 0, 16])
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), start, 0, missed(0), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(st("harmonic3.phase", 1, 1), .unknownControl, .shakeCharm))
        r.append(reject(st("harmonic0.colour", 1, 1), .unknownControl, .shakeCharm))
        r.append(reject(st("harmonic-1.phase", 1, 1), .unknownControl, .shakeCharm))
        r.append(reject(st("harmonic01.phase", 1, 1), .unknownControl, .shakeCharm))
        r.append(reject(st("", 1, 1), .unknownControl, .shakeCharm))
        r.append(reject(st("harmonic1.mode", -1, 1), .unknownControl, .shakeCharm))
        r.append(reject(st("harmonic1.phase", 0, 1), .badDirection, .shakeCharm))
        r.append(reject(st("harmonic1.amplitude", 2, 1), .badDirection, .shakeCharm))
        r.append(reject(st("harmonic0.phase", 2, 1), .badDirection, .shakeCharm))
        r.append(reject(st("harmonic0.amplitude", 1, 1), .fixedDial, .lockCharm))
        r.append(reject(st("harmonic0.phase", -1, 1), .fixedDial, .lockCharm))
        r.append(reject(st("harmonic1.amplitude", -1, 1), .amplitudeStop, .stopCharm))
        r.append(reject(st("harmonic9.phase", 0, 0), .staleTick, .none))
        r.append(accept(st("harmonic1.amplitude", 1, 1), s([6, 1, 0], [0, 0, 0]), 1, .open, 1))
        r.append(accept(.commit(tick: 2), s([6, 1, 0], [0, 0, 0]), 1, missed(1), 2))
        r.append(accept(st("harmonic2.amplitude", 1, 3), s([6, 1, 1], [0, 0, 0]), 2, .open, 3))
        r.append(accept(.commit(tick: 4), s([6, 1, 1], [0, 0, 0]), 2, missed(0), 4))
        r.append(accept(st("harmonic2.phase", -1, 5), s([6, 1, 1], [0, 0, 20]), 3, .open, 5))
        r.append(accept(st("harmonic2.phase", -1, 6), solution, 4, .open, 6))
        r.append(accept(.undo(tick: 7), s([6, 1, 1], [0, 0, 20]), 3, .open, 7))
        r.append(accept(.redo(tick: 8), solution, 4, .open, 8))
        r.append(accept(st("harmonic2.amplitude", 1, 9), s([6, 1, 2], [0, 0, 16]), 5, .open, 9))
        r.append(reject(st("harmonic2.amplitude", 1, 10), .amplitudeStop, .stopCharm))
        r.append(accept(st("harmonic1.phase", 1, 10), s([6, 1, 2], [0, 3, 16]), 6, .open, 10))
        r.append(reject(st("harmonic1.phase", -1, 11), .budgetExhausted, .flashBudget))
        r.append(reject(st("harmonic2.amplitude", 1, 11), .amplitudeStop, .stopCharm))
        r.append(reject(st("harmonic0.phase", 1, 11), .fixedDial, .lockCharm))
        r.append(reject(st("harmonic1.amplitude", 0, 11), .badDirection, .shakeCharm))
        r.append(accept(.commit(tick: 11), s([6, 1, 2], [0, 3, 16]), 6, missed(1), 11))
        r.append(accept(.commit(tick: 12), s([6, 1, 2], [0, 3, 16]), 6, missed(1), 12))
        r.append(reject(.redo(tick: 13), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 13), s([6, 1, 2], [0, 0, 16]), 5, .open, 13))
        r.append(accept(.undo(tick: 14), solution, 4, .open, 14))
        r.append(accept(.restart(tick: 15), start, 0, .open, 15))
        r.append(accept(.undo(tick: 16), solution, 4, .open, 16))
        r.append(accept(.redo(tick: 17), start, 0, .open, 17))
        r.append(accept(.restart(tick: 18), start, 0, .open, 18))
        r.append(reject(.redo(tick: 19), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 19), start, 0, .open, 19))
        r.append(accept(.undo(tick: 20), solution, 4, .open, 20))
        r.append(reject(.commit(tick: 20), .staleTick, .none))
        r.append(accept(.commit(tick: 21), solution, 4, .solved, 21))
        r.append(reject(st("harmonic1.phase", 1, 22), .levelEnded, .none))
        r.append(reject(.undo(tick: 22), .levelEnded, .none))
        r.append(reject(.redo(tick: 22), .levelEnded, .none))
        r.append(reject(.restart(tick: 22), .levelEnded, .none))
        r.append(reject(.commit(tick: 22), .levelEnded, .none))
        r.append(reject(st("harmonic9.phase", 0, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on counterexample 1 (certified impossible; start 6,0; 0,0): a negative
    /// first tick, the fixed fundamental both ways, harmonic 2 unknown, the silent harmonic 1's phase turned 0 → 3 → 0
    /// → 21 on tick 0 … 2 (accepted, one move each), the amplitude stop at 0, harmonic 1 added, the impossible commit
    /// and the level-ended refusals.
    static func impossibleScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(st("harmonic0.amplitude", 1, 0), .fixedDial, .lockCharm))
        r.append(reject(st("harmonic0.phase", -1, 0), .fixedDial, .lockCharm))
        r.append(reject(st("harmonic2.phase", 1, 0), .unknownControl, .shakeCharm))
        r.append(accept(st("harmonic1.phase", 1, 0), s([6, 0], [0, 3]), 1, .open, 0))
        r.append(accept(st("harmonic1.phase", -1, 1), s([6, 0], [0, 0]), 2, .open, 1))
        r.append(accept(st("harmonic1.phase", -1, 2), s([6, 0], [0, 21]), 3, .open, 2))
        r.append(reject(st("harmonic1.amplitude", -1, 3), .amplitudeStop, .stopCharm))
        r.append(accept(st("harmonic1.amplitude", 1, 3), s([6, 1], [0, 21]), 4, .open, 3))
        r.append(accept(.commit(tick: 4), s([6, 1], [0, 21]), 4, .impossible, 4))
        r.append(reject(st("harmonic1.phase", 1, 5), .levelEnded, .none))
        r.append(reject(.undo(tick: 5), .levelEnded, .none))
        r.append(reject(.redo(tick: 5), .levelEnded, .none))
        r.append(reject(.restart(tick: 5), .levelEnded, .none))
        r.append(reject(.commit(tick: 5), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on the loop with harmonic 1's phase fixed at 0: the one-entry phase list
    /// both ways (also after an accepted step), direction before lock, harmonic 3 unknown, an undo and a failed
    /// commit.
    static func fixedPhaseScript() -> [ScriptStep] {
        let start: LoopSetting = s([6, 0, 0], [0, 0, 0])
        var r: [ScriptStep] = []
        r.append(reject(st("harmonic1.phase", 1, 0), .fixedDial, .lockCharm))
        r.append(reject(st("harmonic1.phase", -1, 0), .fixedDial, .lockCharm))
        r.append(reject(st("harmonic1.phase", 2, 0), .badDirection, .shakeCharm))
        r.append(reject(st("harmonic3.amplitude", 1, 0), .unknownControl, .shakeCharm))
        r.append(accept(st("harmonic1.amplitude", 1, 0), s([6, 1, 0], [0, 0, 0]), 1, .open, 0))
        r.append(reject(st("harmonic1.phase", -1, 1), .fixedDial, .lockCharm))
        r.append(accept(.undo(tick: 1), start, 0, .open, 1))
        r.append(accept(.commit(tick: 2), start, 0, missed(0), 2))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (impossibleScript(), try Fixture.counterexample1()),
         (fixedPhaseScript(), try Fixture.fixedPhase())]
    }

    /// Runs `script` on a fresh play of `level`, checking every expectation; returns the fingerprint after each
    /// action and adds every refusal's reason to `reasons`.
    static func run(_ script: [ScriptStep], on level: Level, label: String, reasons: inout Set<Reason>) -> [String] {
        var play: Play = Play(level: level)
        var prints: [String] = []
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: Play = play
            let beforePrint: String = play.fingerprint
            let result: Result<Outcome, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let setting, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.setting == setting, "\(label) action \(index)")
                #expect(play.moves == moves, "\(label) action \(index)")
                #expect(play.outcome == outcome, "\(label) action \(index)")
                #expect(play.tick == tick, "\(label) action \(index)")
            case .rejected(let reason, let cue):
                let refused: ActionRejected? = Self.rejection(result)
                #expect(refused?.reason == reason, "\(label) action \(index)")
                #expect(refused?.cue == cue, "\(label) action \(index)")
                #expect(result == .failure(ActionRejected(reason: reason)), "\(label) action \(index)")
                #expect(Cue(reason: reason) == cue, "\(label) action \(index)")
                #expect(play == before, "\(label) action \(index)")
                #expect(play.fingerprint == beforePrint, "\(label) action \(index)")
                reasons.insert(reason)
            }
            prints.append(play.fingerprint)
        }
        #expect(play.level == level)
        return prints
    }

    @Test func fixtureJudgementsAreAsTheTestsAssume() throws {
        let small: Level = try Fixture.small()
        #expect(small.startSetting == Self.s([6, 0, 0], [0, 0, 0]))
        #expect(small.settingCount == 576)
        #expect(small.budget == 6)
        let cases: [(LoopSetting, LoopJudgement)] = [
            (Self.s([6, 0, 0], [0, 0, 0]), .missedWindow(window: 0)),
            (Self.s([6, 1, 0], [0, 0, 0]), .missedWindow(window: 1)),
            (Self.s([6, 1, 1], [0, 0, 0]), .missedWindow(window: 0)),
            (Self.s([6, 1, 1], [0, 0, 20]), .missedWindow(window: 0)),
            (Self.s([6, 1, 2], [0, 0, 16]), .missedWindow(window: 0)),
            (Self.s([6, 1, 2], [0, 3, 16]), .missedWindow(window: 1)),
            (Self.s([6, 1, 1], [0, 3, 16]), .missedWindow(window: 0)),
            (Self.s([6, 2, 0], [0, 0, 20]), .missedWindow(window: 0)),
            (Self.s([6, 1, 1], [0, 3, 20]), .missedWindow(window: 2)),
            (Self.s([6, 1, 1], [0, 6, 20]), .voidTouched(void: 0, edge: 13)),
            (Self.s([6, 1, 1], [0, 0, 16]), .solved),
        ]
        for item in cases {
            #expect(SinewaveSculptorLoop.judge(small, item.0) == item.1, "\(item.0.line)")
        }
        let fixedPhase: Level = try Fixture.fixedPhase()
        #expect(fixedPhase.settingCount == 72)
        #expect(SinewaveSculptorLoop.judge(fixedPhase, fixedPhase.startSetting) == .missedWindow(window: 0))
        let cx1: Level = try Fixture.counterexample1()
        #expect(cx1.certifiedImpossible)
        #expect(cx1.settingCount == 24)
        for amplitude in [0, 1, 2] {
            for phase in SculptorPlayFixture.phases1 {
                let loop: LoopSetting = Self.s([6, amplitude], [0, phase])
                #expect(SinewaveSculptorLoop.judge(cx1, loop) == .impossible, "\(loop.line)")
            }
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small(id: "r03-g11-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.setting == level.startSetting)
        #expect(play.setting == Self.s([6, 0, 0], [0, 0, 0]))
        #expect(play.moves == 0)
        #expect(play.tick == nil)
        #expect(play.outcome == .open)
        #expect(!play.outcome.hasEnded)
        #expect(!play.canUndo)
        #expect(!play.canRedo)
        #expect(play.fingerprint.count == 64)
        // A negative first tick is stale; tick 0 is accepted as the first tick and then stale.
        var copy: Play = play
        #expect(copy.apply(.commit(tick: -1)) == .failure(ActionRejected(reason: .staleTick)))
        #expect(copy == play)
        #expect(copy.apply(.restart(tick: 0)) == .success(.open))
        #expect(copy.tick == 0)
        #expect(copy.canUndo)
        #expect(copy.fingerprint == play.fingerprint)
        #expect(copy.apply(.restart(tick: 0)) == .failure(ActionRejected(reason: .staleTick)))
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 52)
        #expect(parts[1].0.count == 15)
        #expect(parts[2].0.count == 8)
        var reasons: Set<Reason> = []
        var total: Int = 0
        var rejections: Int = 0
        for index in 0..<parts.count {
            let prints: [String] = Self.run(parts[index].0, on: parts[index].1, label: "part \(index)",
                                            reasons: &reasons)
            #expect(prints.count == parts[index].0.count)
            total += parts[index].0.count
            for step in parts[index].0 {
                if case .rejected = step.expected { rejections += 1 }
            }
        }
        #expect(total == 75)
        #expect(total >= 40)
        #expect(rejections == 45)
        #expect(reasons == Set(Reason.allCases))
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        var prints: [String] = []
        var total: Int = 0
        for part in try Self.parts() {
            var first: Play = Play(level: part.1)
            var second: Play = Play(level: part.1)
            for step in part.0 {
                let a: Result<Outcome, ActionRejected> = first.apply(step.action)
                let b: Result<Outcome, ActionRejected> = second.apply(step.action)
                #expect(a == b)
                let fa: String = first.fingerprint
                #expect(fa == second.fingerprint)
                prints.append(fa)
            }
            #expect(first == second)
            total += part.0.count
        }
        #expect(prints.count == total)
        #expect(total == 75)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("SinewaveSculptorPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1PhaseAtTheLastValueStepsToTheFirstForOneMove() throws {
        let level: Level = try Fixture.small(id: "r03-g11-play-phase-last", phases: [0, 21, 20])
        var play: Play = Play(level: level)
        #expect(play.setting.phases == [0, 21, 20])
        #expect(level.harmonics[1].allowedPhases.last == 21)
        let result: Result<Outcome, ActionRejected> = play.apply(Self.st("harmonic1.phase", 1, 1))
        #expect(result == .success(.open))
        #expect(play.setting.phases[1] == 0)
        #expect(play.setting == Self.s([6, 0, 0], [0, 0, 20]))
        #expect(play.moves == 1)
        #expect(play.outcome == .open)
        // The same on harmonic 2, whose last phase is 20.
        #expect(play.apply(Self.st("harmonic2.phase", 1, 2)) == .success(.open))
        #expect(play.setting == Self.s([6, 0, 0], [0, 0, 0]))
        #expect(play.moves == 2)
    }

    @Test func us2AS2AmplitudeAtTheLargestValueIsRefusedWithAStopCue() throws {
        let cases: [([Int], String)] = [([6, 3, 0], "harmonic1.amplitude"), ([6, 0, 2], "harmonic2.amplitude")]
        for item in cases {
            let level: Level = try Fixture.small(id: "r03-g11-play-amplitude-top", amplitudes: item.0)
            var play: Play = Play(level: level)
            let before: Play = play
            let beforePrint: String = play.fingerprint
            let result: Result<Outcome, ActionRejected> = play.apply(Self.st(item.1, 1, 1))
            #expect(result == .failure(ActionRejected(reason: .amplitudeStop)), "\(item.1)")
            #expect(Self.rejection(result)?.cue == .stopCharm, "\(item.1)")
            #expect(play == before, "\(item.1)")
            #expect(play.fingerprint == beforePrint, "\(item.1)")
            // The other way is accepted.
            #expect(play.apply(Self.st(item.1, -1, 1)) == .success(.open), "\(item.1)")
            #expect(play.moves == 1, "\(item.1)")
        }
    }

    @Test func us2AS3OneEntryPhaseListIsRefusedWithALockCue() throws {
        var fundamental: Play = Play(level: try Fixture.small())
        var fixed: Play = Play(level: try Fixture.fixedPhase())
        let fundamentalBefore: Play = fundamental
        let fixedBefore: Play = fixed
        var tick: Int = 1
        for direction in [1, -1] {
            let a: Result<Outcome, ActionRejected> = fundamental.apply(Self.st("harmonic0.phase", direction, tick))
            #expect(a == .failure(ActionRejected(reason: .fixedDial)))
            #expect(Self.rejection(a)?.cue == .lockCharm)
            #expect(fundamental == fundamentalBefore)
            #expect(fundamental.fingerprint == fundamentalBefore.fingerprint)
            // A one-entry phase list on another harmonic is locked the same way.
            let b: Result<Outcome, ActionRejected> = fixed.apply(Self.st("harmonic1.phase", direction, tick))
            #expect(b == .failure(ActionRejected(reason: .fixedDial)))
            #expect(Self.rejection(b)?.cue == .lockCharm)
            #expect(fixed == fixedBefore)
            #expect(fixed.fingerprint == fixedBefore.fingerprint)
            tick += 1
        }
    }

    @Test func us2AS4BudgetSpentRefusesEveryDialAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            #expect(play.apply(Self.st("harmonic1.phase", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 6)
        #expect(play.setting == Self.s([6, 0, 0], [0, 18, 0]))
        #expect(play.fingerprint != prints[0])
        let before: Play = play
        // Every step of an adjustable dial that neither stops nor is locked is refused for the budget.
        let steps: [(String, Int)] = [
            ("harmonic1.amplitude", 1), ("harmonic1.phase", 1), ("harmonic1.phase", -1), ("harmonic2.amplitude", 1),
            ("harmonic2.phase", 1), ("harmonic2.phase", -1),
        ]
        for item in steps {
            let over: Result<Outcome, ActionRejected> = play.apply(Self.st(item.0, item.1, 7))
            #expect(over == .failure(ActionRejected(reason: .budgetExhausted)), "\(item.0) \(item.1)")
            #expect(Self.rejection(over)?.cue == .flashBudget, "\(item.0) \(item.1)")
            #expect(play == before, "\(item.0) \(item.1)")
        }
        // A stop or a lock is reported before the budget.
        #expect(play.apply(Self.st("harmonic1.amplitude", -1, 7)) == .failure(ActionRejected(reason: .amplitudeStop)))
        #expect(play.apply(Self.st("harmonic0.amplitude", 1, 7)) == .failure(ActionRejected(reason: .fixedDial)))
        #expect(play.apply(.undo(tick: 7)) == .success(.open))
        #expect(play.moves == 5)
        #expect(play.fingerprint == prints[5])
        #expect(play.apply(.redo(tick: 8)) == .success(.open))
        #expect(play.moves == 6)
        #expect(play.fingerprint == prints[6])
    }

    @Test func us4AS1ThreeUndosReachTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        let steps: [Action] = [Self.st("harmonic1.amplitude", 1, 1), Self.st("harmonic2.amplitude", 1, 2),
                               Self.st("harmonic2.phase", -1, 3)]
        var prints: [String] = []
        for action in steps {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting == Self.s([6, 1, 1], [0, 0, 20]))
        #expect(play.moves == 3)
        for tick in 4...6 {
            #expect(play.apply(.undo(tick: tick)) == .success(.open))
        }
        #expect(play.fingerprint == start)
        #expect(play.moves == 0)
        #expect(!play.canUndo)
        for index in 0..<3 {
            #expect(play.apply(.redo(tick: 7 + index)) == .success(.open))
            #expect(play.fingerprint == prints[index], "redo \(index)")
        }
        #expect(play.moves == 3)
        #expect(!play.canRedo)
    }

    @Test func us4AS2StepAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 1) { _ = play.apply(action) }
        #expect(play.setting == Self.s([6, 1, 1], [0, 0, 16]))
        #expect(play.apply(.commit(tick: 5)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.st("harmonic1.amplitude", 1, 6), Self.st("harmonic2.phase", -1, 6), .undo(tick: 6), .redo(tick: 6),
            .restart(tick: 6), .commit(tick: 6),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    /// The fx-small witness (harmonic 1 amplitude +1, harmonic 2 amplitude +1, harmonic 2 phase −1 twice) on ticks
    /// `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [Self.st("harmonic1.amplitude", 1, tick), Self.st("harmonic2.amplitude", 1, tick + 1),
         Self.st("harmonic2.phase", -1, tick + 2), Self.st("harmonic2.phase", -1, tick + 3)]
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesSettingMovesAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        _ = play.apply(Self.st("harmonic1.amplitude", 1, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.st("harmonic2.amplitude", 1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.missed(1)))
        #expect(play.setting == Self.s([6, 1, 0], [0, 0, 0]))
        #expect(play.moves == 1)
        #expect(!play.outcome.hasEnded)
        #expect(play.tick == 4)
        #expect(play.fingerprint != first)
        #expect(play.canUndo)
        #expect(play.canRedo)
        // The redo list survived the commit.
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == second)
        // The undo list holds exactly the two steps: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == start)
        #expect(play.apply(.undo(tick: 8)) == .failure(ActionRejected(reason: .nothingToUndo)))
        // A dial step after a failed commit is accepted and returns the outcome to open.
        #expect(play.apply(.commit(tick: 9)) == .success(Self.missed(0)))
        #expect(play.apply(Self.st("harmonic1.phase", 1, 10)) == .success(.open))
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g11-play-commit", budget: 4)
        var play: Play = Play(level: level)
        // Commit, undo, redo and restart are free.
        let free: [Action] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4)]
        for action in free {
            _ = play.apply(action)
            #expect(play.moves == 0, "\(action) is free")
        }
        // A repeated commit without a change returns the same judgement and fingerprint.
        let once: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 5))
        let printOnce: String = play.fingerprint
        let twice: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 6))
        #expect(once == .success(Self.missed(0)))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every dial step costs exactly 1 move; the witness spends the whole budget and still solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.moves == spent, "\(action)")
        }
        #expect(play.moves == level.budget)
        #expect(play.apply(.commit(tick: 11)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.moves == 4)

        // A failed commit with the budget spent keeps play open.
        var tight: Play = Play(level: try Fixture.small(id: "r03-g11-play-tight", budget: 1))
        _ = tight.apply(Self.st("harmonic1.amplitude", 1, 1))
        #expect(tight.apply(.commit(tick: 2)) == .success(Self.missed(1)))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.st("harmonic2.amplitude", 1, 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 3)) == .success(.open))
        #expect(tight.moves == 0)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.counterexample1()
        #expect(level.certifiedImpossible)
        var commits: Int = 0
        for amplitude in [0, 1, 2] {
            for turns in 0..<8 {
                var play: Play = Play(level: level)
                var tick: Int = 0
                for _ in 0..<amplitude {
                    _ = play.apply(Self.st("harmonic1.amplitude", 1, tick))
                    tick += 1
                }
                // The shorter way round the ring of eight phases.
                let direction: Int = turns <= 4 ? 1 : -1
                let count: Int = turns <= 4 ? turns : 8 - turns
                for _ in 0..<count {
                    _ = play.apply(Self.st("harmonic1.phase", direction, tick))
                    tick += 1
                }
                let expected: LoopSetting = Self.s([6, amplitude], [0, SculptorPlayFixture.phases1[turns]])
                #expect(play.setting == expected)
                #expect(play.moves == amplitude + count)
                #expect(play.apply(.commit(tick: tick)) == .success(.impossible), "\(expected.line)")
                #expect(play.outcome.hasEnded)
                #expect(play.apply(.undo(tick: tick + 1)) == .failure(ActionRejected(reason: .levelEnded)))
                commits += 1
            }
        }
        #expect(commits == 24)
    }

    @Test func stepsThatTouchAVoidOrLoseAWindowAreAcceptedAndJudgedAtCommit() throws {
        // Counterexample 2: the steps to 6,1,1; 0,6,20, whose edge 13 cuts the void, are not refused.
        var cut: Play = Play(level: try Fixture.small())
        let steps: [Action] = [
            Self.st("harmonic1.amplitude", 1, 1), Self.st("harmonic2.amplitude", 1, 2),
            Self.st("harmonic1.phase", 1, 3), Self.st("harmonic1.phase", 1, 4), Self.st("harmonic2.phase", -1, 5),
        ]
        for action in steps { #expect(cut.apply(action) == .success(.open), "\(action)") }
        #expect(cut.setting == Self.s([6, 1, 1], [0, 6, 20]))
        #expect(cut.moves == 5)
        let touched: Result<Outcome, ActionRejected> = cut.apply(.commit(tick: 6))
        #expect(touched == .success(.failedCommit(.voidTouched(void: 0, edge: 13))))
        #expect(!cut.outcome.hasEnded)
        // The step that then loses window 2 is accepted too.
        #expect(cut.apply(Self.st("harmonic1.phase", -1, 7)) == .success(.open))
        #expect(cut.setting == Self.s([6, 1, 1], [0, 3, 20]))
        #expect(cut.apply(.commit(tick: 8)) == .success(Self.missed(2)))

        // From the solution, a step that loses window 0 is accepted and judged only at commit.
        var lost: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 1) { #expect(lost.apply(action) == .success(.open), "\(action)") }
        #expect(lost.apply(Self.st("harmonic1.phase", 1, 5)) == .success(.open))
        #expect(lost.setting == Self.s([6, 1, 1], [0, 3, 16]))
        #expect(lost.moves == 5)
        #expect(lost.apply(.commit(tick: 6)) == .success(Self.missed(0)))
        #expect(lost.apply(Self.st("harmonic1.phase", -1, 7)) == .success(.open))
        #expect(lost.apply(.commit(tick: 8)) == .success(.solved))
    }

    @Test func turningASilentHarmonicsPhaseIsAcceptedAndCostsAMove() throws {
        let level: Level = try Fixture.small(id: "r03-g11-play-silent")
        var play: Play = Play(level: level)
        let start: LoopSetting = play.setting
        #expect(start.amplitudes[2] == 0)
        let turned: Result<Outcome, ActionRejected> = play.apply(Self.st("harmonic2.phase", 1, 1))
        #expect(turned == .success(.open))
        #expect(play.setting == Self.s([6, 0, 0], [0, 0, 4]))
        #expect(play.moves == 1)
        #expect(play.canUndo)
        // The loop is the same (the harmonic is silent), so the judgement is too; the fingerprint is not.
        #expect(SinewaveSculptorLoop.samples(level, play.setting) == SinewaveSculptorLoop.samples(level, start))
        #expect(play.apply(.commit(tick: 2)) == .success(Self.missed(0)))
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Turning it back costs another move.
        #expect(play.apply(Self.st("harmonic2.phase", -1, 3)) == .success(.open))
        #expect(play.setting == start)
        #expect(play.moves == 2)
    }

    @Test func phasesWrapOverTheirListsAndAmplitudesStop() throws {
        var play: Play = Play(level: try Fixture.small(id: "r03-g11-play-wrap", budget: 60))
        var tick: Int = 1
        let phasesUp: [Int] = [3, 6, 9, 12, 15, 18, 21, 0]
        for value in phasesUp {
            #expect(play.apply(Self.st("harmonic1.phase", 1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.phases == [0, value, 0])
        }
        let phasesDown: [Int] = [21, 18, 15, 12, 9, 6, 3, 0]
        for value in phasesDown {
            #expect(play.apply(Self.st("harmonic1.phase", -1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.phases == [0, value, 0])
        }
        #expect(play.moves == 16)
        // Harmonic 2's amplitude climbs to 2 and stops; then down to 0 and stops; nothing wraps and the stops cost
        // nothing.
        for value in [1, 2] {
            #expect(play.apply(Self.st("harmonic2.amplitude", 1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.amplitudes == [6, 0, value])
        }
        let stop: Result<Outcome, ActionRejected> = .failure(ActionRejected(reason: .amplitudeStop))
        #expect(play.apply(Self.st("harmonic2.amplitude", 1, tick)) == stop)
        for value in [1, 0] {
            #expect(play.apply(Self.st("harmonic2.amplitude", -1, tick)) == .success(.open))
            tick += 1
            #expect(play.setting.amplitudes == [6, 0, value])
        }
        #expect(play.apply(Self.st("harmonic2.amplitude", -1, tick)) == stop)
        #expect(play.setting == Self.s([6, 0, 0], [0, 0, 0]))
        #expect(play.moves == 20)
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g11-play-undo", budget: 20)
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.st("harmonic2.phase", -1, 1))
        let wrapped: String = play.fingerprint
        #expect(play.setting == Self.s([6, 0, 0], [0, 0, 20]))
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a phase step that wrapped (0 → 20)
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == wrapped)  // 2: redo of the wrapping step
        cases += 1
        _ = play.apply(Self.st("harmonic1.amplitude", 1, 4))
        let a: String = play.fingerprint
        _ = play.apply(Self.st("harmonic1.amplitude", 1, 5))
        let b: String = play.fingerprint
        #expect(play.setting == Self.s([6, 2, 0], [0, 0, 20]))
        #expect(play.apply(Self.st("harmonic2.amplitude", -1, 6)) == .failure(ActionRejected(reason: .amplitudeStop)))
        #expect(play.fingerprint == b)  // 3: an amplitude stop changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a)  // 4: undo of an amplitude step
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == b)  // 5: redo of the amplitude step
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == Self.missed(0))
        #expect(play.fingerprint != b)
        _ = play.apply(.undo(tick: 10))
        #expect(play.fingerprint == a)  // 6: undo after a failed commit undoes the last step
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.fingerprint == b)  // 7: redo returns the step with the outcome open
        cases += 1
        _ = play.apply(.restart(tick: 12))
        #expect(play.fingerprint == start)  // 8: restart restores the start
        cases += 1
        _ = play.apply(.undo(tick: 13))
        #expect(play.fingerprint == b)  // 9: an undone restart returns
        #expect(play.moves == 3)
        cases += 1
        _ = play.apply(.redo(tick: 14))
        #expect(play.fingerprint == start)  // 10: redo of a restart
        cases += 1
        #expect(play.apply(.restart(tick: 15)) == .success(.open))
        #expect(play.fingerprint == start)  // 11: a restart at the start is accepted
        cases += 1
        _ = play.apply(.undo(tick: 16))
        #expect(play.fingerprint == start)  // 12: undo of the restart at the start
        cases += 1
        _ = play.apply(.redo(tick: 17))
        _ = play.apply(.undo(tick: 18))
        _ = play.apply(.undo(tick: 19))
        #expect(play.fingerprint == b)
        _ = play.apply(Self.st("harmonic2.amplitude", 1, 20))
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 13: by a step
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == b)  // 14: undo of the step that cleared redo
        cases += 1
        _ = play.apply(.undo(tick: 23))
        #expect(play.fingerprint == a)
        _ = play.apply(.restart(tick: 24))
        #expect(play.apply(.redo(tick: 25)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 15: by a restart
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 26))
        #expect(play.fingerprint == a)
        _ = play.apply(.undo(tick: 27))
        #expect(play.fingerprint == wrapped)
        _ = play.apply(.undo(tick: 28))
        #expect(play.fingerprint == start)  // 16: undo all the way to the start
        #expect(play.apply(.undo(tick: 29)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(play.fingerprint == start)
        cases += 1
        #expect(cases >= 10)
        #expect(cases == 16)
        #expect(play.level == level)
    }

    @Test func sameActionsOnDifferentTicksGiveTheSameFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g11-play-tick")
        let actions: [Action] = [
            Self.st("harmonic1.amplitude", 1, 0), .commit(tick: 0), Self.st("harmonic2.amplitude", 1, 0),
            .undo(tick: 0), .redo(tick: 0), .restart(tick: 0), .undo(tick: 0), Self.st("harmonic2.phase", -1, 0),
            .commit(tick: 0),
        ]
        let early: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
        let late: [Int] = [17, 90, 91, 400, 1_000, 1_001, 5_555, 70_000, 1_000_000]
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        for index in 0..<actions.count {
            let a: Result<Outcome, ActionRejected> = first.apply(Self.retimed(actions[index], early[index]))
            let b: Result<Outcome, ActionRejected> = second.apply(Self.retimed(actions[index], late[index]))
            #expect(Self.rejection(a) == nil, "action \(index)")
            #expect(a == b, "action \(index)")
            #expect(first.tick != second.tick, "action \(index)")
            #expect(first.fingerprint == second.fingerprint, "action \(index)")
        }
        #expect(first.setting == second.setting)
        #expect(first.setting == Self.s([6, 1, 1], [0, 0, 20]))
        #expect(first.outcome == Self.missed(0))
        // Setting, moves and outcome each change the fingerprint.
        var play: Play = Play(level: level)
        var seen: Set<String> = [play.fingerprint]
        _ = play.apply(.commit(tick: 0))
        seen.insert(play.fingerprint)
        for action in Self.witness(from: 1) {
            _ = play.apply(action)
            seen.insert(play.fingerprint)
        }
        _ = play.apply(.commit(tick: 5))
        seen.insert(play.fingerprint)
        #expect(play.outcome == .solved)
        #expect(seen.count == 7)
        // Another level at the same setting has another fingerprint.
        let other: Play = Play(level: try Fixture.small(id: "r03-g11-play-other"))
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .step(let control, let direction, _): .step(control: control, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.missed(0), Self.missed(4), .failedCommit(.voidTouched(void: 0, edge: 13)),
            .failedCommit(.voidTouched(void: 7, edge: 0)),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit missedWindow:0", "failedCommit missedWindow:4",
            "failedCommit voidTouched:0,13", "failedCommit voidTouched:7,0",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func controlIDsTicksAndCues() throws {
        let actions: [Action] = [
            Self.st("harmonic0.phase", 1, 3), Self.st("harmonic9.colour", -1, 4), .undo(tick: 5), .redo(tick: 6),
            .restart(tick: 7), .commit(tick: 8),
        ]
        let controls: [String] = ["harmonic0.phase", "harmonic9.colour", "undo", "redo", "restart", "commit"]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].controlID == controls[index])
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownControl, .badDirection, .fixedDial, .amplitudeStop, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeCharm, .shakeCharm, .lockCharm, .stopCharm, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The control ids the play accepts are exactly the contract's, matching LoopDial.controlID.
        let level: Level = try Fixture.small(id: "r03-g11-play-ids")
        let accepted: [String] = [
            "harmonic0.amplitude", "harmonic0.phase", "harmonic1.amplitude", "harmonic1.phase", "harmonic2.amplitude",
            "harmonic2.phase",
        ]
        for control in accepted {
            let dial: LoopDial? = Play.dial(control, level: level)
            #expect(dial?.controlID == control, "\(control)")
        }
        let refused: [String] = [
            "harmonic3.phase", "harmonic3.amplitude", "harmonic0.colour", "harmonic-1.phase", "harmonic01.phase",
            "Harmonic0.phase", "harmonic0.phase ", " harmonic0.phase", "harmonic+0.phase", "harmonic0phase",
            "harmonic.phase", "harmonic00.amplitude", "harmonic1.mode", "undo", "",
        ]
        for control in refused {
            #expect(Play.dial(control, level: level) == nil, "\(control)")
        }
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
