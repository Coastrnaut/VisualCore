// PolarWaveglassPlayTests — feature R03-G09-01 T-R03G0901-010 (agent C) (FR-R03G0901-008, 009, 011; User Stories 2
// and 4; SC-R03G0901-003, 005; clarifications 2 and 3; spec §Invalid action, §Replay and edge cases "non-increasing
// tick", "budget spent", "restart at the start" and "repeated commit"; contracts/polar-waveglass-core.md). The play of
// a Polar Waveglass level: a fixed script of 69 actions (57 on `r03-g09-fx-small`, then 12 on counterexample 1)
// gives exactly the expected states and rejections — all 8 rejection reasons, each with the cue of spec §Invalid
// action, every rejection leaving the play and its fingerprint unchanged: `unknownControl` for `lens4.petals`,
// `lens2.twist`, `lens0.colour`, `lens-1.twist`, `lens00.petals` and the empty id, `badDirection` for 0, 2 and 5,
// `fixedDial` for a one-entry petal list, a one-entry amplitude list and a fixed twist, `budgetExhausted`,
// `levelEnded` for a step, undo, redo, restart and commit after `solved` and after `impossible`, `staleTick` for an
// equal tick, a lower tick and a negative first tick, `nothingToUndo`, `nothingToRedo` — and the validation order
// (ended, stale, control, direction, lock, budget); US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the commit
// outcomes (solved; a failed commit that leaves the setting, the moves and the undo and redo lists unchanged and play
// open; a commit with the budget spent; a repeated commit with the same judgement; `impossible` on a
// `certifiedImpossible` level); a step onto a rim that crosses a shard is accepted (clarification 2); a dial step
// costs 1 move, the others none; petals and amplitude wrap over their allowed lists and the twist over 24; undo, redo
// and restart restore exact fingerprints (15 cases); the same accepted actions on different ticks give the same
// fingerprints. The SHA-256 of the script's fingerprints, each followed by LF, is pinned (FR-R03G0901-011 replay).
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed value and records an issue; the lead
// pins the value after two host runs agree.
//
// Fixture levels (`PolarPlayFixture`), from spec §Certified fixture and §Counterexamples; every judgement below was
// checked by an independent enumeration of the rim (2026-12-11):
// - `small`: `r03-g09-fx-small` (base 72, budget 6; lens 0 petals [2, 3, 4] start 4, amplitude [1, 2, 3] start 2,
//   twist adjustable start 10; lens 1 fixed at petals 1, amplitude 1, twist 23; gates (3, 94 … 98), (11, 70 … 74),
//   (19, 94 … 98); shard (6, 60 … 64)). Start: gateMissed(0). The only solution is lens 0 at (3, 1, 9). Judgements
//   used: (3, 2, 9) crestOutsideWindow(0, 112); (3, 2, 10) crestOutsideWindow(0, 110); (3, 1, 10) gateMissed(1);
//   (2, 1, 9) gateMissed(0).
// - `shardSweep` (counterexample 3): fx-small with a second shard (sector 1, 88 … 92); at (3, 1, 9) it reports
//   shardCrossed(1, 86, 94).
// - `counterexample1`: `r03-g09-cx-one-lens` (base 64, budget 6; one lens petals [2], amplitude [1, 2] start 1, twist
//   adjustable start 0; gates (1, 90 … 94), (11, 68 … 72); no shard), every setting refuted, so `certifiedImpossible`.
//
// Levels are built with agent B's initializers `PolarWaveglassLevel(id:base:lenses:gates:shards:budget:
// certifiedImpossible:)` (version defaulted to 1), `Lens(petals:allowedPetals:amplitude:allowedAmplitudes:twist:
// twistAdjustable:)`, `Gate(spoke:lo:hi:)`, `Shard(sector:lo:hi:)` and `PolarSetting(petals:amplitudes:twists:)`;
// only `PolarPlayFixture` builds levels. Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

/// The fixture levels of the play tests (file header).
private enum PolarPlayFixture {
    /// A lens with its start values and allowed lists.
    static func lens(_ petals: Int, _ allowedPetals: [Int], _ amplitude: Int, _ allowedAmplitudes: [Int],
                     _ twist: Int, adjustable: Bool) -> PolarWaveglassLevel.Lens {
        PolarWaveglassLevel.Lens(petals: petals, allowedPetals: allowedPetals, amplitude: amplitude,
                                 allowedAmplitudes: allowedAmplitudes, twist: twist, twistAdjustable: adjustable)
    }

    /// `r03-g09-fx-small` with the given id, budget and lens-0 start twist; with the second shard of
    /// counterexample 3 when `sweepShard`.
    static func small(id: String = "r03-g09-fx-small", budget: Int = 6, twist: Int = 10,
                      sweepShard: Bool = false) throws -> PolarWaveglassLevel {
        let lenses: [PolarWaveglassLevel.Lens] = [
            lens(4, [2, 3, 4], 2, [1, 2, 3], twist, adjustable: true), lens(1, [1], 1, [1], 23, adjustable: false),
        ]
        let gates: [PolarWaveglassLevel.Gate] = [
            PolarWaveglassLevel.Gate(spoke: 3, lo: 94, hi: 98), PolarWaveglassLevel.Gate(spoke: 11, lo: 70, hi: 74),
            PolarWaveglassLevel.Gate(spoke: 19, lo: 94, hi: 98),
        ]
        var shards: [PolarWaveglassLevel.Shard] = [PolarWaveglassLevel.Shard(sector: 6, lo: 60, hi: 64)]
        if sweepShard { shards.append(PolarWaveglassLevel.Shard(sector: 1, lo: 88, hi: 92)) }
        return try PolarWaveglassLevel(id: id, base: 72, lenses: lenses, gates: gates, shards: shards, budget: budget,
                                       certifiedImpossible: false)
    }

    /// Counterexample 3: fx-small with the second shard (sector 1, 88 … 92).
    static func shardSweep() throws -> PolarWaveglassLevel {
        try small(id: "r03-g09-cx-shard-sweep", sweepShard: true)
    }

    /// Counterexample 1 with its impossibility certificate.
    static func counterexample1(id: String = "r03-g09-cx-one-lens") throws -> PolarWaveglassLevel {
        let gates: [PolarWaveglassLevel.Gate] = [
            PolarWaveglassLevel.Gate(spoke: 1, lo: 90, hi: 94), PolarWaveglassLevel.Gate(spoke: 11, lo: 68, hi: 72),
        ]
        return try PolarWaveglassLevel(id: id, base: 64, lenses: [lens(2, [2], 1, [1, 2], 0, adjustable: true)],
                                       gates: gates, shards: [], budget: 6, certifiedImpossible: true)
    }
}

@Suite struct PolarWaveglassPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G0901-010, FR-R03G0901-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "bce02eda91e13c092b49352763db5e48b0379a651b7afa1e764b076e96e4e93e"

    typealias Action = PolarWaveglassAction
    typealias Play = PolarWaveglassPlay
    typealias Outcome = PolarWaveglassPlay.Outcome
    typealias Level = PolarWaveglassLevel
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = PolarPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the setting, moves, outcome and last tick.
        case state(setting: PolarSetting, moves: Int, outcome: Outcome, tick: Int)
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

    /// The setting of the given petals, amplitudes and twists.
    static func setting(_ petals: [Int], _ amplitudes: [Int], _ twists: [Int]) -> PolarSetting {
        PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
    }

    /// A setting of fx-small: lens 0 at (`petals`, `amplitude`, `twist`), lens 1 at its fixed (1, 1, 23).
    static func fx(_ petals: Int, _ amplitude: Int, _ twist: Int) -> PolarSetting {
        setting([petals, 1], [amplitude, 1], [twist, 23])
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ setting: PolarSetting, _ moves: Int, _ outcome: Outcome,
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

    /// The fixed script on fx-small (budget 6; start lens 0 at (4, 2, 10)). In order: empty undo and redo before the
    /// first tick; a failed commit on tick 0 and an equal stale tick; unknown controls; bad directions; the three
    /// fixed dials; direction before lock, control before direction and stale before control; counterexample 2's
    /// commit; the amplitude ring 3 → 1 with undo and redo; the petal ring 3 → 4 → 2; the budget spent (lock and
    /// direction before the budget); a failed commit with the budget spent, repeated; redo cleared by steps; an undone
    /// restart, a restart at the start, redo cleared by a restart; undo back to one move; a lower stale tick; the
    /// solving commit and the level-ended refusals of every action kind (ended before stale and control).
    static func script() -> [ScriptStep] {
        let start: PolarSetting = fx(4, 2, 10)
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        s.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        s.append(accept(.commit(tick: 0), start, 0, .failedCommit(.gateMissed(gate: 0)), 0))
        s.append(reject(.commit(tick: 0), .staleTick, .none))
        s.append(reject(st("lens4.petals", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("lens2.twist", -1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("lens0.colour", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("lens-1.twist", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("lens00.petals", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("", 1, 1), .unknownControl, .shakeDial))
        s.append(reject(st("lens0.petals", 0, 1), .badDirection, .shakeDial))
        s.append(reject(st("lens0.twist", 2, 1), .badDirection, .shakeDial))
        s.append(reject(st("lens1.petals", 1, 1), .fixedDial, .lockDial))
        s.append(reject(st("lens1.amplitude", -1, 1), .fixedDial, .lockDial))
        s.append(reject(st("lens1.twist", 1, 1), .fixedDial, .lockDial))
        s.append(reject(st("lens1.twist", 5, 1), .badDirection, .shakeDial))
        s.append(reject(st("lens9.twist", 0, 1), .unknownControl, .shakeDial))
        s.append(reject(st("lens9.twist", 0, 0), .staleTick, .none))
        s.append(accept(st("lens0.petals", -1, 1), fx(3, 2, 10), 1, .open, 1))
        s.append(accept(st("lens0.twist", -1, 2), fx(3, 2, 9), 2, .open, 2))
        s.append(accept(.commit(tick: 3), fx(3, 2, 9), 2, .failedCommit(.crestOutsideWindow(gate: 0, radius: 112)), 3))
        s.append(accept(st("lens0.amplitude", 1, 4), fx(3, 3, 9), 3, .open, 4))
        s.append(accept(st("lens0.amplitude", 1, 5), fx(3, 1, 9), 4, .open, 5))
        s.append(accept(.undo(tick: 6), fx(3, 3, 9), 3, .open, 6))
        s.append(accept(.redo(tick: 7), fx(3, 1, 9), 4, .open, 7))
        s.append(accept(st("lens0.petals", 1, 8), fx(4, 1, 9), 5, .open, 8))
        s.append(accept(st("lens0.petals", 1, 9), fx(2, 1, 9), 6, .open, 9))
        s.append(reject(st("lens0.twist", 1, 10), .budgetExhausted, .flashBudget))
        s.append(reject(st("lens0.petals", 1, 10), .budgetExhausted, .flashBudget))
        s.append(reject(st("lens1.petals", 1, 10), .fixedDial, .lockDial))
        s.append(reject(st("lens0.twist", 2, 10), .badDirection, .shakeDial))
        s.append(accept(.commit(tick: 10), fx(2, 1, 9), 6, .failedCommit(.gateMissed(gate: 0)), 10))
        s.append(accept(.commit(tick: 11), fx(2, 1, 9), 6, .failedCommit(.gateMissed(gate: 0)), 11))
        s.append(reject(.redo(tick: 12), .nothingToRedo, .none))
        s.append(accept(.undo(tick: 12), fx(4, 1, 9), 5, .open, 12))
        s.append(accept(.undo(tick: 13), fx(3, 1, 9), 4, .open, 13))
        s.append(accept(.restart(tick: 14), start, 0, .open, 14))
        s.append(accept(.undo(tick: 15), fx(3, 1, 9), 4, .open, 15))
        s.append(accept(.redo(tick: 16), start, 0, .open, 16))
        s.append(accept(.restart(tick: 17), start, 0, .open, 17))
        s.append(reject(.redo(tick: 18), .nothingToRedo, .none))
        s.append(accept(.undo(tick: 18), start, 0, .open, 18))
        s.append(accept(.undo(tick: 19), fx(3, 1, 9), 4, .open, 19))
        s.append(accept(.undo(tick: 20), fx(3, 3, 9), 3, .open, 20))
        s.append(accept(.undo(tick: 21), fx(3, 2, 9), 2, .open, 21))
        s.append(accept(.undo(tick: 22), fx(3, 2, 10), 1, .open, 22))
        s.append(accept(st("lens0.amplitude", -1, 23), fx(3, 1, 10), 2, .open, 23))
        s.append(accept(.commit(tick: 24), fx(3, 1, 10), 2, .failedCommit(.gateMissed(gate: 1)), 24))
        s.append(accept(st("lens0.twist", -1, 25), fx(3, 1, 9), 3, .open, 25))
        s.append(reject(.commit(tick: 24), .staleTick, .none))
        s.append(accept(.commit(tick: 26), fx(3, 1, 9), 3, .solved, 26))
        s.append(reject(st("lens0.twist", 1, 27), .levelEnded, .none))
        s.append(reject(.undo(tick: 27), .levelEnded, .none))
        s.append(reject(.redo(tick: 27), .levelEnded, .none))
        s.append(reject(.restart(tick: 27), .levelEnded, .none))
        s.append(reject(.commit(tick: 27), .levelEnded, .none))
        s.append(reject(st("lens9.twist", 0, 0), .levelEnded, .none))
        return s
    }

    /// The second part of the fixed script, on counterexample 1 (certified impossible; start (2, 1, 0)): a negative
    /// first tick, the one-entry petal list both ways, lens 1 unknown, the twist wrapping 0 → 23 on tick 0, an
    /// amplitude step, the impossible commit and the level-ended refusals.
    static func impossibleScript() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(.commit(tick: -1), .staleTick, .none))
        s.append(reject(st("lens0.petals", 1, 0), .fixedDial, .lockDial))
        s.append(reject(st("lens0.petals", -1, 0), .fixedDial, .lockDial))
        s.append(reject(st("lens1.twist", 1, 0), .unknownControl, .shakeDial))
        s.append(accept(st("lens0.twist", -1, 0), setting([2], [1], [23]), 1, .open, 0))
        s.append(accept(st("lens0.amplitude", 1, 1), setting([2], [2], [23]), 2, .open, 1))
        s.append(accept(.commit(tick: 2), setting([2], [2], [23]), 2, .impossible, 2))
        s.append(reject(st("lens0.twist", 1, 3), .levelEnded, .none))
        s.append(reject(.undo(tick: 3), .levelEnded, .none))
        s.append(reject(.redo(tick: 3), .levelEnded, .none))
        s.append(reject(.restart(tick: 3), .levelEnded, .none))
        s.append(reject(.commit(tick: 3), .levelEnded, .none))
        return s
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
        #expect(small.startSetting == Self.fx(4, 2, 10))
        #expect(small.settingCount == 216)
        let cases: [(PolarSetting, PolarJudgement)] = [
            (Self.fx(4, 2, 10), .gateMissed(gate: 0)),
            (Self.fx(3, 2, 9), .crestOutsideWindow(gate: 0, radius: 112)),
            (Self.fx(3, 2, 10), .crestOutsideWindow(gate: 0, radius: 110)),
            (Self.fx(3, 1, 10), .gateMissed(gate: 1)),
            (Self.fx(2, 1, 9), .gateMissed(gate: 0)),
            (Self.fx(3, 1, 9), .solved),
        ]
        for item in cases {
            #expect(PolarWaveglassRim.judge(small, item.0) == item.1, "\(item.0.line)")
        }
        var solved: Int = 0
        for petals in [2, 3, 4] {
            for amplitude in [1, 2, 3] {
                for twist in 0..<24 where PolarWaveglassRim.judge(small, Self.fx(petals, amplitude, twist)) == .solved {
                    solved += 1
                }
            }
        }
        #expect(solved == 1)
        let sweep: Level = try Fixture.shardSweep()
        #expect(PolarWaveglassRim.judge(sweep, Self.fx(3, 1, 9)) == .shardCrossed(shard: 1, low: 86, high: 94))
        let cx1: Level = try Fixture.counterexample1()
        #expect(cx1.certifiedImpossible)
        #expect(cx1.settingCount == 48)
        for amplitude in [1, 2] {
            for twist in 0..<24 {
                let board: PolarSetting = Self.setting([2], [amplitude], [twist])
                #expect(PolarWaveglassRim.judge(cx1, board) == .impossible, "\(board.line)")
            }
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small(id: "r03-g09-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.setting == level.startSetting)
        #expect(play.setting == Self.fx(4, 2, 10))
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
        let main: [ScriptStep] = Self.script()
        let tail: [ScriptStep] = Self.impossibleScript()
        #expect(main.count == 57)
        #expect(tail.count == 12)
        #expect(main.count + tail.count >= 40)
        var reasons: Set<Reason> = []
        let mainPrints: [String] = Self.run(main, on: try Fixture.small(), label: "script", reasons: &reasons)
        let tailPrints: [String] = Self.run(tail, on: try Fixture.counterexample1(), label: "cx1", reasons: &reasons)
        #expect(mainPrints.count == main.count)
        #expect(tailPrints.count == tail.count)
        var rejections: Int = 0
        for step in main + tail {
            if case .rejected = step.expected { rejections += 1 }
        }
        #expect(rejections == 39)
        #expect(reasons == Set(Reason.allCases))
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let parts: [([ScriptStep], Level)] = [
            (Self.script(), try Fixture.small()), (Self.impossibleScript(), try Fixture.counterexample1()),
        ]
        var prints: [String] = []
        var total: Int = 0
        for part in parts {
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
        #expect(total == 69)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("PolarWaveglassPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1TwistAt23StepsToZeroForOneMove() throws {
        let level: Level = try Fixture.small(id: "r03-g09-play-twist", twist: 23)
        var play: Play = Play(level: level)
        #expect(play.setting.twists[0] == 23)
        #expect(level.lenses[0].twistAdjustable)
        let result: Result<Outcome, ActionRejected> = play.apply(Self.st("lens0.twist", 1, 1))
        #expect(result == .success(.open))
        #expect(play.setting.twists[0] == 0)
        #expect(play.setting == Self.fx(4, 2, 0))
        #expect(play.moves == 1)
        #expect(play.outcome == .open)
    }

    @Test func us2AS2FixedDialsAreRefusedWithALockCue() throws {
        var fixed: Play = Play(level: try Fixture.small())
        var single: Play = Play(level: try Fixture.counterexample1())
        let fixedBefore: Play = fixed
        let singleBefore: Play = single
        let fixedControls: [String] = ["lens1.petals", "lens1.amplitude", "lens1.twist"]
        var tick: Int = 1
        for direction in [1, -1] {
            for control in fixedControls {
                let a: Result<Outcome, ActionRejected> = fixed.apply(Self.st(control, direction, tick))
                #expect(a == .failure(ActionRejected(reason: .fixedDial)), "\(control)")
                #expect(Self.rejection(a)?.cue == .lockDial, "\(control)")
                #expect(fixed == fixedBefore, "\(control)")
                #expect(fixed.fingerprint == fixedBefore.fingerprint, "\(control)")
            }
            // A petal list of one entry on a lens whose other dials turn.
            let b: Result<Outcome, ActionRejected> = single.apply(Self.st("lens0.petals", direction, tick))
            #expect(b == .failure(ActionRejected(reason: .fixedDial)))
            #expect(Self.rejection(b)?.cue == .lockDial)
            #expect(single == singleBefore)
            #expect(single.fingerprint == singleBefore.fingerprint)
            tick += 1
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryDialAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            #expect(play.apply(Self.st("lens0.twist", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 6)
        #expect(play.setting == Self.fx(4, 2, 16))
        let before: Play = play
        let controls: [String] = ["lens0.petals", "lens0.amplitude", "lens0.twist"]
        for control in controls {
            for direction in [1, -1] {
                let over: Result<Outcome, ActionRejected> = play.apply(Self.st(control, direction, 7))
                #expect(over == .failure(ActionRejected(reason: .budgetExhausted)), "\(control) \(direction)")
                #expect(Self.rejection(over)?.cue == .flashBudget, "\(control) \(direction)")
                #expect(play == before, "\(control) \(direction)")
            }
        }
        // The lock comes before the budget.
        let locked: Result<Outcome, ActionRejected> = play.apply(Self.st("lens1.twist", 1, 7))
        #expect(locked == .failure(ActionRejected(reason: .fixedDial)))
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
        let steps: [Action] = [Self.st("lens0.petals", -1, 1), Self.st("lens0.amplitude", -1, 2),
                               Self.st("lens0.twist", -1, 3)]
        var prints: [String] = []
        for action in steps {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting == Self.fx(3, 1, 9))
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
        let witness: [Action] = [Self.st("lens0.petals", -1, 1), Self.st("lens0.amplitude", -1, 2),
                                 Self.st("lens0.twist", -1, 3)]
        for action in witness { _ = play.apply(action) }
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.st("lens0.twist", 1, 5), Self.st("lens0.petals", -1, 5), .undo(tick: 5), .redo(tick: 5),
            .restart(tick: 5), .commit(tick: 5),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesSettingMovesAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        _ = play.apply(Self.st("lens0.petals", -1, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.st("lens0.twist", -1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(.failedCommit(.crestOutsideWindow(gate: 0, radius: 110))))
        #expect(play.setting == Self.fx(3, 2, 10))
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
        #expect(play.apply(.commit(tick: 9)) == .success(.failedCommit(.gateMissed(gate: 0))))
        #expect(play.apply(Self.st("lens0.amplitude", 1, 10)) == .success(.open))
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g09-play-commit", budget: 3)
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
        #expect(once == .success(.failedCommit(.gateMissed(gate: 0))))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every dial step costs exactly 1 move; the witness spends the whole budget and still solves.
        let witness: [Action] = [Self.st("lens0.twist", -1, 7), Self.st("lens0.petals", -1, 8),
                                 Self.st("lens0.amplitude", -1, 9)]
        var spent: Int = 0
        for action in witness {
            _ = play.apply(action)
            spent += 1
            #expect(play.moves == spent, "\(action)")
        }
        #expect(play.moves == level.budget)
        #expect(play.apply(.commit(tick: 10)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.moves == 3)

        // A failed commit with the budget spent keeps play open.
        var tight: Play = Play(level: try Fixture.small(id: "r03-g09-play-tight", budget: 1))
        _ = tight.apply(Self.st("lens0.petals", -1, 1))
        #expect(tight.apply(.commit(tick: 2)) == .success(.failedCommit(.crestOutsideWindow(gate: 0, radius: 110))))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.st("lens0.twist", -1, 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 3)) == .success(.open))
        #expect(tight.moves == 0)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.counterexample1()
        #expect(level.certifiedImpossible)
        for twist in [0, 1, 5, 23] {
            var play: Play = Play(level: level)
            var tick: Int = 0
            if twist > 0 {
                let direction: Int = twist <= 12 ? 1 : -1
                let turns: Int = twist <= 12 ? twist : 24 - twist
                for _ in 0..<turns {
                    _ = play.apply(Self.st("lens0.twist", direction, tick))
                    tick += 1
                }
            }
            #expect(play.setting.twists == [twist])
            #expect(play.apply(.commit(tick: tick)) == .success(.impossible), "twist \(twist)")
            #expect(play.outcome.hasEnded)
            #expect(play.apply(.undo(tick: tick + 1)) == .failure(ActionRejected(reason: .levelEnded)))
        }
    }

    @Test func stepOntoAShardCrossingIsAcceptedAndJudgedAtCommit() throws {
        let level: Level = try Fixture.shardSweep()
        var play: Play = Play(level: level)
        _ = play.apply(Self.st("lens0.petals", -1, 1))
        _ = play.apply(Self.st("lens0.amplitude", -1, 2))
        // The step that makes sector 1 sweep 86 … 94 through the band 88 … 92 is not refused.
        let crossing: Result<Outcome, ActionRejected> = play.apply(Self.st("lens0.twist", -1, 3))
        #expect(crossing == .success(.open))
        #expect(play.setting == Self.fx(3, 1, 9))
        #expect(play.moves == 3)
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(.failedCommit(.shardCrossed(shard: 1, low: 86, high: 94))))
        #expect(!play.outcome.hasEnded)
        // Stepping off the crossing is accepted too.
        #expect(play.apply(Self.st("lens0.twist", 1, 5)) == .success(.open))
    }

    @Test func dialsWrapOverTheirListsAndTheRing() throws {
        var play: Play = Play(level: try Fixture.small(id: "r03-g09-play-wrap", budget: 60))
        var tick: Int = 1
        let petalsUp: [Int] = [2, 3, 4]
        for value in petalsUp {
            _ = play.apply(Self.st("lens0.petals", 1, tick))
            tick += 1
            #expect(play.setting.petals == [value, 1])
        }
        let petalsDown: [Int] = [3, 2, 4]
        for value in petalsDown {
            _ = play.apply(Self.st("lens0.petals", -1, tick))
            tick += 1
            #expect(play.setting.petals == [value, 1])
        }
        let amplitudesUp: [Int] = [3, 1, 2]
        for value in amplitudesUp {
            _ = play.apply(Self.st("lens0.amplitude", 1, tick))
            tick += 1
            #expect(play.setting.amplitudes == [value, 1])
        }
        let amplitudesDown: [Int] = [1, 3, 2]
        for value in amplitudesDown {
            _ = play.apply(Self.st("lens0.amplitude", -1, tick))
            tick += 1
            #expect(play.setting.amplitudes == [value, 1])
        }
        #expect(play.setting == Self.fx(4, 2, 10))
        #expect(play.moves == 12)
        // The twist wraps on the ring of 24 both ways: 10 + 14 = 0, then 0 − 1 = 23.
        for _ in 0..<14 {
            _ = play.apply(Self.st("lens0.twist", 1, tick))
            tick += 1
        }
        #expect(play.setting.twists == [0, 23])
        _ = play.apply(Self.st("lens0.twist", -1, tick))
        #expect(play.setting.twists == [23, 23])
        #expect(play.moves == 27)
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g09-play-undo", budget: 20)
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.st("lens0.petals", 1, 1))
        let wrapped: String = play.fingerprint
        #expect(play.setting == Self.fx(2, 2, 10))
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a petal step that wrapped (4 → 2)
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == wrapped)  // 2: redo of the wrapping step
        cases += 1
        _ = play.apply(Self.st("lens0.amplitude", 1, 4))
        let three: String = play.fingerprint
        _ = play.apply(Self.st("lens0.amplitude", 1, 5))
        let one: String = play.fingerprint
        #expect(play.setting.amplitudes == [1, 1])
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == three)  // 3: undo of an amplitude step that wrapped (3 → 1)
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 7))
        #expect(play.fingerprint == one)  // 4: redo of the wrapping amplitude step
        cases += 1
        _ = play.apply(.commit(tick: 8))
        #expect(play.outcome == .failedCommit(.gateMissed(gate: 0)))
        #expect(play.fingerprint != one)
        _ = play.apply(.undo(tick: 9))
        #expect(play.fingerprint == three)  // 5: undo after a failed commit undoes the last step
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 10))
        #expect(play.fingerprint == one)  // 6: redo returns the step with the outcome open
        cases += 1
        _ = play.apply(.restart(tick: 11))
        #expect(play.fingerprint == start)  // 7: restart restores the start
        cases += 1
        _ = play.apply(.undo(tick: 12))
        #expect(play.fingerprint == one)  // 8: an undone restart returns
        #expect(play.moves == 3)
        cases += 1
        _ = play.apply(.redo(tick: 13))
        #expect(play.fingerprint == start)  // 9: redo of a restart
        cases += 1
        #expect(play.apply(.restart(tick: 14)) == .success(.open))
        #expect(play.fingerprint == start)  // 10: a restart at the start is accepted
        cases += 1
        _ = play.apply(.undo(tick: 15))
        #expect(play.fingerprint == start)  // 11: undo of the restart at the start
        cases += 1
        _ = play.apply(.redo(tick: 16))
        _ = play.apply(.undo(tick: 17))
        _ = play.apply(.undo(tick: 18))
        #expect(play.fingerprint == one)
        _ = play.apply(Self.st("lens0.twist", -1, 19))
        #expect(play.apply(.redo(tick: 20)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 12: by a step
        cases += 1
        _ = play.apply(.undo(tick: 21))
        #expect(play.fingerprint == one)  // 13: undo of the step that cleared redo
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == three)
        _ = play.apply(.restart(tick: 23))
        #expect(play.apply(.redo(tick: 24)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 14: by a restart
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 25))
        #expect(play.fingerprint == three)
        _ = play.apply(.undo(tick: 26))
        #expect(play.fingerprint == wrapped)
        _ = play.apply(.undo(tick: 27))
        #expect(play.fingerprint == start)  // 15: undo all the way to the start
        #expect(play.apply(.undo(tick: 28)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(play.fingerprint == start)
        cases += 1
        #expect(cases >= 10)
        #expect(cases == 15)
        #expect(play.level == level)
    }

    @Test func sameActionsOnDifferentTicksGiveTheSameFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g09-play-tick")
        let actions: [Action] = [
            Self.st("lens0.petals", -1, 0), .commit(tick: 0), Self.st("lens0.twist", 1, 0), .undo(tick: 0),
            .redo(tick: 0), .restart(tick: 0), .undo(tick: 0), Self.st("lens0.amplitude", -1, 0), .commit(tick: 0),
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
        #expect(first.outcome == .failedCommit(.gateMissed(gate: 1)))
        // Setting, moves and outcome each change the fingerprint.
        let witness: [Action] = [Self.st("lens0.petals", -1, 1), Self.st("lens0.amplitude", -1, 2),
                                 Self.st("lens0.twist", -1, 3), .commit(tick: 4)]
        var play: Play = Play(level: level)
        var seen: Set<String> = [play.fingerprint]
        _ = play.apply(.commit(tick: 0))
        seen.insert(play.fingerprint)
        for action in witness {
            _ = play.apply(action)
            seen.insert(play.fingerprint)
        }
        #expect(seen.count == 6)
        // Another level at the same setting has another fingerprint.
        let other: Play = Play(level: try Fixture.small(id: "r03-g09-play-other"))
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
            .open, .solved, .impossible, .failedCommit(.gateMissed(gate: 0)),
            .failedCommit(.crestOutsideWindow(gate: 2, radius: 112)), .failedCommit(.strayCrest(spoke: 15, radius: 92)),
            .failedCommit(.shardCrossed(shard: 1, low: 86, high: 94)),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit gateMissed:0", "failedCommit crestOutsideWindow:2,112",
            "failedCommit strayCrest:15,92", "failedCommit shardCrossed:1,86,94",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func controlIDsTicksAndCues() throws {
        let actions: [Action] = [
            Self.st("lens0.twist", 1, 3), Self.st("lens9.colour", -1, 4), .undo(tick: 5), .redo(tick: 6),
            .restart(tick: 7), .commit(tick: 8),
        ]
        let controls: [String] = ["lens0.twist", "lens9.colour", "undo", "redo", "restart", "commit"]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].controlID == controls[index])
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownControl, .badDirection, .fixedDial, .budgetExhausted, .nothingToUndo,
            .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The control ids the play accepts are exactly the contract's, matching PolarVariable.controlID.
        let level: Level = try Fixture.small(id: "r03-g09-play-ids")
        let accepted: [String] = ["lens0.petals", "lens0.amplitude", "lens0.twist", "lens1.petals",
                                  "lens1.amplitude", "lens1.twist"]
        for control in accepted {
            let variable: PolarVariable? = Play.variable(control, lensCount: level.lenses.count)
            #expect(variable?.controlID == control, "\(control)")
        }
        let refused: [String] = ["lens2.petals", "lens0.Petals", "lens0.petals ", " lens0.petals", "lens+0.twist",
                                 "lens0twist", "lens0.", "lens.petals", "undo"]
        for control in refused {
            #expect(Play.variable(control, lensCount: level.lenses.count) == nil, "\(control)")
        }
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
