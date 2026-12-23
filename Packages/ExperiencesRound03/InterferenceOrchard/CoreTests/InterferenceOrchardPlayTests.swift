// InterferenceOrchardPlayTests — feature R03-G15-01 T-R03G1501-012 (agent C) (FR-R03G1501-008, 009, 011; User
// Stories 2 and 4; spec §Replay, invalid actions, UI and limits and edge cases "power stop", "off emitter",
// "non-increasing tick", "budget spent", "restart at the start" and "repeated commit";
// contracts/interference-orchard-core.md). The play of an Interference Orchard level: a fixed script of 85 actions (59
// on `r03-g15-fx-small`, 14 on counterexample 1 and 12 on counterexample 3) gives exactly the expected states and
// rejections — all 9 rejection reasons, each with the cue of spec §Replay, invalid actions, every rejection leaving the
// play and its fingerprint unchanged: `unknownDial` for `a3` on a three-emitter level, `p01`, `x`, the empty id, `a`,
// `a7` and `a2`/`p2` on a two-emitter level; `badDirection` for 0, 2, −2 and 3; `pinnedEmitter` for `a2` and `p2` on
// the fixture; `powerStop` for emitter 1 at power 3 turned +1 and an emitter at power 0 turned −1; `budgetExhausted`;
// `levelEnded` for a turn, undo, redo, restart and commit after `solved` and after `impossible`; `staleTick` for an
// equal tick, a lower tick and a negative first tick; `nothingToUndo`; `nothingToRedo` — and the validation order
// (ended, stale, dial, direction, pin, stop, budget); US2 AS1–AS5 and US4 AS1–AS2 exactly as written; the commit
// outcomes (solved after the 4-step witness a0 +1, a1 −1, p1 +1 twice; a failed commit that leaves the setting, the
// moves and the undo and redo lists unchanged and play open; a commit with the budget spent; a repeated commit with
// the same judgement; `impossible` on a `certifiedImpossible` level); a turn that scorches a spot is accepted and
// judged at commit only (FR-R03G1501-008); an off emitter's phase turn is accepted, costs a move and changes no
// intensity; a turn costs 1 move, the other actions none; undo, redo and restart restore exact fingerprints (18
// cases); the same accepted actions on different ticks give the same fingerprints. The SHA-256 of the script's
// fingerprints, each followed by LF, is pinned (FR-R03G1501-011): "RECORD" until two host runs agree; the fixture
// file's `checkPin` then prints the value and records an issue; the lead pins the value after two host runs agree.
//
// ASSUMPTIONS for the lead (agent B writes the fixtures, the level and the field in parallel; align names in one
// place):
// - `OrchardFixtures.fxSmall()`, `.cxScorch()`, `.cxOff()` throw `InterferenceOrchardError`; they are read only in
//   `OrchardPlayFixture` below. `OrchardFixtures.checkPin(_:_:_:)` takes (label, actual, pinned).
// - `InterferenceOrchardLevel.init(version:id:width:height:emitterCells:powers:phases:pinned:spotCells:growth:
//   waveNumber:lightThreshold:scorchCap:budget:certifiedImpossible:)` in the contract's field order; called only in
//   `OrchardPlayFixture.small`.
// - `OrchardSetting(powers:phases:)` is the memberwise initializer.
// - `InterferenceOrchardField.control(_:id:)` returns the control (2k or 2k + 1) for the canonical id of every
//   emitter, pinned emitters included (a pinned emitter is `pinnedEmitter`, not `unknownDial`); `dialID(_:control:)`
//   inverts it.
// - `cxScorch` carries `certifiedImpossible: true` (spec §Counterexamples 1), `cxOff` false.
//
// Fixture levels; every state and judgement below was checked by agent C's independent Python play model on top of
// the lead's model.py (2026-12-22). Settings list powers, then phases, in emitter order.
// - `r03-g15-fx-small`: 6 × 6, wave number 2, T 24, S 40, budget 8; emitters (5, 0), (4, 3), (1, 2) with powers 1 3 2
//   and phases 3 4 8, emitter 2 pinned; growth spots (0, 0), (2, 0), dormant spots (4, 5), (3, 0); start intensities
//   62 12 −32 −6, `unripe(scorched: [0], unlit: [1], woken: [])`; the only solution powers 2 2 2, phases 3 6 8
//   (intensities 40 24 0 20).
// - counterexample 1 `r03-g15-cx-scorch`: emitters (2, 3) power 2 phase 11 and (3, 0) power 1 phase 2 (pinned),
//   growth spots (1, 2), (3, 2), T 20, S 24, certified impossible, budget 6.
// - counterexample 3 `r03-g15-cx-off`: emitters (0, 2) power 3 phase 8 and (2, 0) power 2 phase 0 (pinned), growth
//   spots (0, 0), (3, 1), dormant spot (2, 3), T 12, S 28, budget 6; the start scorches all three spots (40 64 42);
//   every setting with emitter 0 at power 0 solves (16 16 0).
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

/// The fixture levels of the play tests (file header); the only place that names agent B's fixture API.
private enum OrchardPlayFixture {
    typealias Level = InterferenceOrchardLevel

    /// `r03-g15-fx-small` (agent B's shared fixture), or a copy with another id or budget.
    static func small(id: String = "r03-g15-fx-small", budget: Int = 8) throws -> Level {
        if id == "r03-g15-fx-small" && budget == 8 { return try OrchardFixtures.fxSmall() }
        return try Level(version: 1, id: id, width: 6, height: 6, emitterCells: [[5, 0], [4, 3], [1, 2]],
                         powers: [1, 3, 2], phases: [3, 4, 8], pinned: [2],
                         spotCells: [[0, 0], [2, 0], [4, 5], [3, 0]], growth: [true, true, false, false],
                         waveNumber: 2, lightThreshold: 24, scorchCap: 40, budget: budget,
                         certifiedImpossible: false)
    }

    /// Counterexample 1, certified impossible (agent B's shared fixture).
    static func scorch() throws -> Level {
        try OrchardFixtures.cxScorch()
    }

    /// Counterexample 3, an off emitter's 12 phases all solve (agent B's shared fixture).
    static func off() throws -> Level {
        try OrchardFixtures.cxOff()
    }

    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ actual: String, _ pinned: String) {
        OrchardFixtures.checkPin("play", actual, pinned)
    }
}

@Suite struct InterferenceOrchardPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1501-012, FR-R03G1501-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "0bccff849162c5846c2010d9b030ef779d4291637b97943bebbaa862ed9430be"

    typealias Action = InterferenceOrchardAction
    typealias Play = InterferenceOrchardPlay
    typealias Outcome = InterferenceOrchardPlay.Outcome
    typealias Level = InterferenceOrchardLevel
    typealias Field = InterferenceOrchardField
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = OrchardPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the powers, phases, moves, outcome and last tick.
        case state(powers: [Int], phases: [Int], moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A turn of the dial `dial` by `direction` on `tick`.
    static func tn(_ dial: String, _ direction: Int, _ tick: Int) -> Action {
        .turn(dial: dial, direction: direction, tick: tick)
    }

    /// The failed-commit outcome of an unripe orchard with these scorched, unlit and woken spots.
    static func unr(_ scorched: [Int], _ unlit: [Int], _ woken: [Int]) -> Outcome {
        .failedCommit(.unripe(scorched: scorched, unlit: unlit, woken: woken))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ powers: [Int], _ phases: [Int], _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(powers: powers, phases: phases, moves: moves, outcome: outcome,
                                                    tick: tick))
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

    /// The setting of `powers` and `phases`.
    static func s(_ powers: [Int], _ phases: [Int]) -> OrchardSetting {
        OrchardSetting(powers: powers, phases: phases)
    }

    /// The start of fx-small.
    static let smallStart: OrchardSetting = s([1, 3, 2], [3, 4, 8])
    /// The only solution of fx-small.
    static let smallSolution: OrchardSetting = s([2, 2, 2], [3, 6, 8])

    /// The fx-small witness (a0 +1, a1 −1, p1 +1 twice) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [tn("a0", 1, tick), tn("a1", -1, tick + 1), tn("p1", 1, tick + 2), tn("p1", 1, tick + 3)]
    }

    /// The fixed script on fx-small (budget 8). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown dials (a fourth emitter, leading zero, other text, empty, no index);
    /// bad directions (0, 2, −2); pinned dials; direction before pin; dial before direction; the power stop of
    /// emitter 1 at power 3; direction before stop; stale before dial; emitter 0 off and its power stop at 0; an off
    /// emitter's phase turn and its failed commit; two undos and a redo; redo cleared by a new turn; the witness with
    /// a failed commit one step short; two more turns to spend the budget at the solution; the budget, then pin,
    /// direction and dial before the budget; undo and a failed commit with the budget spent, repeated; redo and
    /// nothing to redo; an undone restart, a restart at the start, redo cleared by a restart, the restart undone; a
    /// stale tick; the solving commit and the level-ended refusals of every action kind (ended before stale and dial).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), [1, 3, 2], [3, 4, 8], 0, unr([0], [1], []), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tn("a3", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("p01", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("x", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("a", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("a0", 0, 1), .badDirection, .shakeDial))
        r.append(reject(tn("a0", 2, 1), .badDirection, .shakeDial))
        r.append(reject(tn("a0", -2, 1), .badDirection, .shakeDial))
        r.append(reject(tn("a2", 1, 1), .pinnedEmitter, .lockDial))
        r.append(reject(tn("p2", -1, 1), .pinnedEmitter, .lockDial))
        r.append(reject(tn("a2", 0, 1), .badDirection, .shakeDial))
        r.append(reject(tn("a3", 5, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("a1", 1, 1), .powerStop, .bumpStop))
        r.append(reject(tn("a1", 2, 1), .badDirection, .shakeDial))
        r.append(reject(tn("x", 1, 0), .staleTick, .none))
        r.append(accept(tn("a0", -1, 1), [0, 3, 2], [3, 4, 8], 1, .open, 1))
        r.append(reject(tn("a0", -1, 2), .powerStop, .bumpStop))
        r.append(accept(tn("p0", 1, 2), [0, 3, 2], [4, 4, 8], 2, .open, 2))
        r.append(accept(.commit(tick: 3), [0, 3, 2], [4, 4, 8], 2, unr([0], [], []), 3))
        r.append(accept(.undo(tick: 4), [0, 3, 2], [3, 4, 8], 1, .open, 4))
        r.append(accept(.undo(tick: 5), [1, 3, 2], [3, 4, 8], 0, .open, 5))
        r.append(accept(.redo(tick: 6), [0, 3, 2], [3, 4, 8], 1, .open, 6))
        r.append(accept(tn("a0", 1, 7), [1, 3, 2], [3, 4, 8], 2, .open, 7))
        r.append(reject(.redo(tick: 8), .nothingToRedo, .none))
        r.append(accept(tn("a0", 1, 8), [2, 3, 2], [3, 4, 8], 3, .open, 8))
        r.append(accept(tn("a1", -1, 9), [2, 2, 2], [3, 4, 8], 4, .open, 9))
        r.append(accept(tn("p1", 1, 10), [2, 2, 2], [3, 5, 8], 5, .open, 10))
        r.append(accept(.commit(tick: 11), [2, 2, 2], [3, 5, 8], 5, unr([0], [1], []), 11))
        r.append(accept(tn("p1", 1, 12), [2, 2, 2], [3, 6, 8], 6, .open, 12))
        r.append(accept(tn("p1", -1, 13), [2, 2, 2], [3, 5, 8], 7, .open, 13))
        r.append(accept(tn("p1", 1, 14), [2, 2, 2], [3, 6, 8], 8, .open, 14))
        r.append(reject(tn("p0", 1, 15), .budgetExhausted, .flashBudget))
        r.append(reject(tn("p2", 1, 15), .pinnedEmitter, .lockDial))
        r.append(reject(tn("a0", 3, 15), .badDirection, .shakeDial))
        r.append(reject(tn("a7", 1, 15), .unknownDial, .shakeDial))
        r.append(accept(.undo(tick: 15), [2, 2, 2], [3, 5, 8], 7, .open, 15))
        r.append(accept(.commit(tick: 16), [2, 2, 2], [3, 5, 8], 7, unr([0], [1], []), 16))
        r.append(accept(.commit(tick: 17), [2, 2, 2], [3, 5, 8], 7, unr([0], [1], []), 17))
        r.append(accept(.redo(tick: 18), [2, 2, 2], [3, 6, 8], 8, .open, 18))
        r.append(reject(.redo(tick: 19), .nothingToRedo, .none))
        r.append(accept(.restart(tick: 20), [1, 3, 2], [3, 4, 8], 0, .open, 20))
        r.append(accept(.undo(tick: 21), [2, 2, 2], [3, 6, 8], 8, .open, 21))
        r.append(accept(.redo(tick: 22), [1, 3, 2], [3, 4, 8], 0, .open, 22))
        r.append(accept(.restart(tick: 23), [1, 3, 2], [3, 4, 8], 0, .open, 23))
        r.append(reject(.redo(tick: 24), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 25), [1, 3, 2], [3, 4, 8], 0, .open, 25))
        r.append(accept(.undo(tick: 26), [2, 2, 2], [3, 6, 8], 8, .open, 26))
        r.append(reject(.commit(tick: 26), .staleTick, .none))
        r.append(accept(.commit(tick: 27), [2, 2, 2], [3, 6, 8], 8, .solved, 27))
        r.append(reject(tn("p0", 1, 28), .levelEnded, .none))
        r.append(reject(.undo(tick: 28), .levelEnded, .none))
        r.append(reject(.redo(tick: 28), .levelEnded, .none))
        r.append(reject(.restart(tick: 28), .levelEnded, .none))
        r.append(reject(.commit(tick: 28), .levelEnded, .none))
        r.append(reject(tn("x", 0, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, the
    /// pinned emitter's dials, a third emitter on a two-emitter level; a power turn to 3 that scorches both spots
    /// (accepted), its power stop, the impossible commit and the level-ended refusals (ended before stale).
    static func scorchScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tn("a1", 1, 0), .pinnedEmitter, .lockDial))
        r.append(reject(tn("p1", -1, 0), .pinnedEmitter, .lockDial))
        r.append(reject(tn("a2", 1, 0), .unknownDial, .shakeDial))
        r.append(reject(tn("p2", -1, 0), .unknownDial, .shakeDial))
        r.append(accept(tn("a0", 1, 0), [3, 1], [11, 2], 1, .open, 0))
        r.append(reject(tn("a0", 1, 1), .powerStop, .bumpStop))
        r.append(accept(.commit(tick: 1), [3, 1], [11, 2], 1, .impossible, 1))
        r.append(reject(tn("p0", 1, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.redo(tick: 2), .levelEnded, .none))
        r.append(reject(.restart(tick: 3), .levelEnded, .none))
        r.append(reject(.commit(tick: 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 3: emitter 0 down from power 3 with a failed commit on
    /// the way, its power stop at 0, three phase turns of the off emitter, the budget, the solving commit and the
    /// level-ended refusals.
    static func offScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(accept(tn("a0", -1, 0), [2, 2], [8, 0], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [2, 2], [8, 0], 1, unr([0, 1], [], [2]), 1))
        r.append(accept(tn("a0", -1, 2), [1, 2], [8, 0], 2, .open, 2))
        r.append(accept(tn("a0", -1, 3), [0, 2], [8, 0], 3, .open, 3))
        r.append(reject(tn("a0", -1, 4), .powerStop, .bumpStop))
        r.append(accept(tn("p0", 1, 4), [0, 2], [9, 0], 4, .open, 4))
        r.append(accept(tn("p0", -1, 5), [0, 2], [8, 0], 5, .open, 5))
        r.append(accept(tn("p0", -1, 6), [0, 2], [7, 0], 6, .open, 6))
        r.append(reject(tn("p0", 1, 7), .budgetExhausted, .flashBudget))
        r.append(accept(.commit(tick: 7), [0, 2], [7, 0], 6, .solved, 7))
        r.append(reject(tn("p0", 1, 8), .levelEnded, .none))
        r.append(reject(.commit(tick: 9), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (scorchScript(), try Fixture.scorch()), (offScript(), try Fixture.off())]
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
            case .state(let powers, let phases, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.setting.powers == powers, "\(label) action \(index)")
                #expect(play.setting.phases == phases, "\(label) action \(index)")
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
        #expect(small.startSetting == Self.smallStart)
        #expect(small.budget == 8)
        #expect(small.turnableEmitters == [0, 1])
        #expect(!small.certifiedImpossible)
        let settings: [OrchardSetting] = [
            Self.smallStart, Self.s([0, 3, 2], [3, 4, 8]), Self.s([0, 3, 2], [4, 4, 8]), Self.s([2, 3, 2], [3, 4, 8]),
            Self.s([2, 2, 2], [3, 4, 8]), Self.s([2, 2, 2], [3, 5, 8]), Self.smallSolution,
            Self.s([1, 3, 2], [10, 4, 8]), Self.s([2, 2, 2], [4, 6, 8]), Self.s([1, 2, 2], [2, 5, 8]),
            Self.s([1, 3, 2], [2, 4, 8]),
        ]
        let judgements: [OrchardJudgement] = [
            .unripe(scorched: [0], unlit: [1], woken: []),
            .unripe(scorched: [0], unlit: [], woken: []),
            .unripe(scorched: [0], unlit: [], woken: []),
            .unripe(scorched: [0], unlit: [1], woken: []),
            .unripe(scorched: [], unlit: [1], woken: []),
            .unripe(scorched: [0], unlit: [1], woken: []),
            .solved,
            .unripe(scorched: [0, 1], unlit: [], woken: [3]),
            .unripe(scorched: [0], unlit: [], woken: []),
            .unripe(scorched: [0], unlit: [], woken: [3]),
            .unripe(scorched: [0], unlit: [1], woken: []),
        ]
        let intensities: [[Int]] = [
            [62, 12, -32, -6], [70, 28, -32, 8], [70, 28, -32, 8], [54, -4, -32, -20], [40, -4, -16, -12],
            [44, 12, -12, 4], [40, 24, 0, 20], [70, 42, -40, 24], [56, 28, 16, 16], [46, 30, -20, 24],
            [56, 14, -40, 0],
        ]
        for index in 0..<settings.count {
            #expect(Field.judge(small, settings[index]) == judgements[index], "\(index)")
            #expect(Field.physicalJudge(small, settings[index]) == judgements[index], "\(index)")
            #expect(Field.intensities(small, settings[index]) == intensities[index], "\(index)")
        }
        let scorch: Level = try Fixture.scorch()
        #expect(scorch.certifiedImpossible)
        #expect(scorch.budget == 6)
        #expect(scorch.startSetting == Self.s([2, 1], [11, 2]))
        #expect(Field.judge(scorch, scorch.startSetting) == .impossible)
        #expect(Field.physicalJudge(scorch, scorch.startSetting) == .unripe(scorched: [], unlit: [0], woken: []))
        #expect(Field.intensities(scorch, scorch.startSetting) == [12, 20])
        #expect(Field.judge(scorch, Self.s([3, 1], [11, 2])) == .impossible)
        #expect(Field.physicalJudge(scorch, Self.s([3, 1], [11, 2]))
                == .unripe(scorched: [0, 1], unlit: [], woken: []))
        #expect(Field.intensities(scorch, Self.s([3, 1], [11, 2])) == [26, 34])
        let off: Level = try Fixture.off()
        #expect(!off.certifiedImpossible)
        #expect(off.budget == 6)
        #expect(off.startSetting == Self.s([3, 2], [8, 0]))
        #expect(Field.judge(off, off.startSetting) == .unripe(scorched: [0, 1, 2], unlit: [], woken: []))
        #expect(Field.intensities(off, off.startSetting) == [40, 64, 42])
        #expect(Field.judge(off, Self.s([2, 2], [8, 0])) == .unripe(scorched: [0, 1], unlit: [], woken: [2]))
        for phase in 0..<12 {
            #expect(Field.judge(off, Self.s([0, 2], [phase, 0])) == .solved, "phase \(phase)")
            #expect(Field.intensities(off, Self.s([0, 2], [phase, 0])) == [16, 16, 0], "phase \(phase)")
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small(id: "r03-g15-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.setting == level.startSetting)
        #expect(play.setting == Self.smallStart)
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
        #expect(parts[0].0.count == 59)
        #expect(parts[1].0.count == 14)
        #expect(parts[2].0.count == 12)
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
        #expect(total == 85)
        #expect(total >= 40)
        #expect(rejections == 49)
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
        #expect(total == 85)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        Fixture.checkPin(digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1PhaseWrapsRoundTheRingForOneMove() throws {
        var play: Play = Play(level: try Fixture.small())
        // Emitter 0's phase 3 → 2 → 1 → 0 → 11 (−1 on 0 gives 11).
        for tick in 0...3 {
            #expect(play.apply(Self.tn("p0", -1, tick)) == .success(.open))
        }
        #expect(play.setting == Self.s([1, 3, 2], [11, 4, 8]))
        #expect(play.moves == 4)
        // Given an unpinned emitter of phase 11: +1 gives 0 for one move, −1 brings it back to 11.
        #expect(play.apply(Self.tn("p0", 1, 4)) == .success(.open))
        #expect(play.setting == Self.s([1, 3, 2], [0, 4, 8]))
        #expect(play.moves == 5)
        #expect(play.apply(Self.tn("p0", -1, 5)) == .success(.open))
        #expect(play.setting == Self.s([1, 3, 2], [11, 4, 8]))
        #expect(play.moves == 6)
        // Every allowed turn of the start (7 of them) changes exactly its dial by one step for one move.
        let level: Level = try Fixture.small()
        let dials: [String] = ["a0", "a0", "p0", "p0", "a1", "p1", "p1"]
        let directions: [Int] = [1, -1, 1, -1, -1, 1, -1]
        let after: [OrchardSetting] = [
            Self.s([2, 3, 2], [3, 4, 8]), Self.s([0, 3, 2], [3, 4, 8]), Self.s([1, 3, 2], [4, 4, 8]),
            Self.s([1, 3, 2], [2, 4, 8]), Self.s([1, 2, 2], [3, 4, 8]), Self.s([1, 3, 2], [3, 5, 8]),
            Self.s([1, 3, 2], [3, 3, 8]),
        ]
        #expect(Field.turns(level, level.startSetting).count == 7)
        for index in 0..<dials.count {
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.tn(dials[index], directions[index], 0))
            #expect(result == .success(.open), "\(dials[index]) \(directions[index])")
            #expect(one.setting == after[index], "\(dials[index]) \(directions[index])")
            #expect(one.moves == 1, "\(dials[index]) \(directions[index])")
        }
    }

    @Test func us2AS2PowerStopsAreRefusedWithABumpCue() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: Play = play
        // Emitter 1 at power 3 turned +1.
        let up: Result<Outcome, ActionRejected> = play.apply(Self.tn("a1", 1, 0))
        #expect(up == .failure(ActionRejected(reason: .powerStop)))
        #expect(Self.rejection(up)?.cue == .bumpStop)
        #expect(play == start)
        #expect(play.fingerprint == start.fingerprint)
        // Emitter 0 down to power 0, then turned −1: refused, never clamped.
        #expect(play.apply(Self.tn("a0", -1, 0)) == .success(.open))
        let off: Play = play
        let down: Result<Outcome, ActionRejected> = play.apply(Self.tn("a0", -1, 1))
        #expect(down == .failure(ActionRejected(reason: .powerStop)))
        #expect(Self.rejection(down)?.cue == .bumpStop)
        #expect(play == off)
        #expect(play.fingerprint == off.fingerprint)
        // Emitter 0 up to 3 and emitter 1 down to 0 (7 moves of 8), then the other stops.
        var tick: Int = 1
        for _ in 0..<3 {
            #expect(play.apply(Self.tn("a0", 1, tick)) == .success(.open))
            #expect(play.apply(Self.tn("a1", -1, tick + 1)) == .success(.open))
            tick += 2
        }
        #expect(play.setting == Self.s([3, 0, 2], [3, 4, 8]))
        #expect(play.moves == 7)
        let turned: Play = play
        let otherStops: [(String, Int)] = [("a0", 1), ("a1", -1)]
        for stop in otherStops {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(stop.0, stop.1, tick))
            #expect(result == .failure(ActionRejected(reason: .powerStop)), "\(stop.0)")
            #expect(Self.rejection(result)?.cue == .bumpStop, "\(stop.0)")
            #expect(play == turned, "\(stop.0)")
            #expect(play.fingerprint == turned.fingerprint, "\(stop.0)")
        }
        // The other way round is allowed.
        #expect(play.apply(Self.tn("a1", 1, tick)) == .success(.open))
        #expect(play.setting == Self.s([3, 1, 2], [3, 4, 8]))
        #expect(play.moves == 8)
    }

    @Test func us2AS3PinnedEmitterIsRefusedWithALockCue() throws {
        var play: Play = Play(level: try Fixture.small())
        _ = play.apply(Self.tn("p0", 1, 1))
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let pinned: [String] = ["a2", "p2"]
        let directions: [Int] = [1, -1]
        for dial in pinned {
            for direction in directions {
                let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(dial, direction, 2))
                #expect(result == .failure(ActionRejected(reason: .pinnedEmitter)), "\(dial) \(direction)")
                #expect(Self.rejection(result)?.cue == .lockDial, "\(dial) \(direction)")
                #expect(play == before, "\(dial) \(direction)")
                #expect(play.fingerprint == beforePrint, "\(dial) \(direction)")
            }
        }
    }

    @Test func us2AS4UnknownDialsAndBadDirectionsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.small())
        let smallBefore: Play = small
        let ids: [String] = [
            "a3", "p3", "a9", "p01", "a00", "a-0", "a+1", "A0", "P0", "a 0", "a0 ", " p0", "a", "p", "x", "", "a1p1",
            "q0", "ap0", "0", "f0", "a１",
        ]
        for id in ids {
            for direction in [1, 5] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(id, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .unknownDial)), "\(id) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakeDial, "\(id) \(direction)")
                #expect(small == smallBefore, "\(id) \(direction)")
            }
        }
        // Directions other than +1 or −1 on a turnable dial, a pinned dial and a stopped dial (direction first).
        let directions: [Int] = [0, 2, -2, 12, -12, Int.max, Int.min]
        for direction in directions {
            for dial in ["p0", "a2", "a1"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(dial, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .badDirection)), "\(dial) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakeDial, "\(dial) \(direction)")
                #expect(small == smallBefore, "\(dial) \(direction)")
            }
        }
        // A third emitter on a two-emitter level.
        var off: Play = Play(level: try Fixture.off())
        let offBefore: Play = off
        for dial in ["a2", "p2"] {
            let result: Result<Outcome, ActionRejected> = off.apply(Self.tn(dial, -1, 0))
            #expect(result == .failure(ActionRejected(reason: .unknownDial)), "\(dial)")
            #expect(Self.rejection(result)?.cue == .shakeDial, "\(dial)")
            #expect(off == offBefore, "\(dial)")
            #expect(off.fingerprint == offBefore.fingerprint, "\(dial)")
        }
    }

    @Test func us2AS5BudgetSpentRefusesEveryTurnAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 8)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...8 {
            #expect(play.apply(Self.tn("p0", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 8)
        #expect(play.setting == Self.s([1, 3, 2], [11, 4, 8]))
        let before: Play = play
        // Every allowed turn is refused for the budget; dial, direction, pin and stop are reported before it.
        let dials: [String] = ["p0", "p0", "a0", "a0", "a1", "p1", "p1", "a1", "a2", "p2", "a3", "p0"]
        let directions: [Int] = [1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 2]
        let reasons: [Reason] = [
            .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted,
            .budgetExhausted, .budgetExhausted, .powerStop, .pinnedEmitter, .pinnedEmitter, .unknownDial,
            .badDirection,
        ]
        for index in 0..<dials.count {
            let label: String = "\(dials[index]) \(directions[index])"
            let over: Result<Outcome, ActionRejected> = play.apply(Self.tn(dials[index], directions[index], 9))
            #expect(over == .failure(ActionRejected(reason: reasons[index])), "\(label)")
            #expect(Self.rejection(over)?.cue == Cue(reason: reasons[index]), "\(label)")
            #expect(play == before, "\(label)")
        }
        #expect(Cue(reason: .budgetExhausted) == .flashBudget)
        #expect(play.apply(.undo(tick: 10)) == .success(.open))
        #expect(play.moves == 7)
        #expect(play.fingerprint == prints[7])
        #expect(play.setting == Self.s([1, 3, 2], [10, 4, 8]))
        #expect(play.apply(.commit(tick: 11)) == .success(Self.unr([0, 1], [], [3])))
        #expect(play.apply(.redo(tick: 12)) == .success(.open))
        #expect(play.moves == 8)
        #expect(play.fingerprint == prints[8])
        #expect(play.apply(.restart(tick: 13)) == .success(.open))
        #expect(play.moves == 0)
        #expect(play.fingerprint == prints[0])
    }

    @Test func us4AS1ThreeUndosReachTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        let turns: [Action] = [Self.tn("a0", 1, 1), Self.tn("a1", -1, 2), Self.tn("p1", 1, 3)]
        var prints: [String] = []
        for action in turns {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting == Self.s([2, 2, 2], [3, 5, 8]))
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

    @Test func us4AS2TurnAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 1) { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.setting == Self.smallSolution)
        #expect(play.moves == 4)
        #expect(play.apply(.commit(tick: 5)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.tn("p1", 1, 6), Self.tn("x", 9, 6), Self.tn("a2", 1, 6), .undo(tick: 6), .redo(tick: 6),
            .restart(tick: 6), .commit(tick: 6), .commit(tick: 2),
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
        _ = play.apply(Self.tn("p0", -1, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.tn("a1", -1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.unr([0], [1], [])))
        #expect(play.setting == Self.s([1, 3, 2], [2, 4, 8]))
        #expect(play.moves == 1)
        #expect(!play.outcome.hasEnded)
        #expect(play.tick == 4)
        #expect(play.fingerprint != first)
        #expect(play.canUndo)
        #expect(play.canRedo)
        // The redo list survived the commit.
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == second)
        // The undo list holds exactly the two turns: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == start)
        #expect(play.apply(.undo(tick: 8)) == .failure(ActionRejected(reason: .nothingToUndo)))
        // A turn after a failed commit is accepted and returns the outcome to open.
        #expect(play.apply(.commit(tick: 9)) == .success(Self.unr([0], [1], [])))
        #expect(play.apply(Self.tn("p1", 1, 10)) == .success(.open))
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g15-play-commit", budget: 4)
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
        #expect(once == .success(Self.unr([0], [1], [])))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every turn costs exactly 1 move; the witness spends the whole budget and still solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.moves == spent, "\(action)")
        }
        #expect(play.moves == level.budget)
        #expect(play.setting == Self.smallSolution)
        #expect(play.apply(Self.tn("p0", 1, 11)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(play.apply(.commit(tick: 11)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.moves == 4)

        // A failed commit with the budget spent keeps play open.
        var tight: Play = Play(level: try Fixture.small(id: "r03-g15-play-tight", budget: 1))
        _ = tight.apply(Self.tn("p0", -1, 1))
        #expect(tight.apply(.commit(tick: 2)) == .success(Self.unr([0], [1], [])))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.tn("a1", -1, 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 3)) == .success(Self.unr([0], [1], [])))
        #expect(tight.apply(.undo(tick: 4)) == .success(.open))
        #expect(tight.moves == 0)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.scorch()
        #expect(level.certifiedImpossible)
        // At the start and after each allowed turn of the start.
        var starts: [Play] = [Play(level: level)]
        for turn in Field.turns(level, level.startSetting) {
            guard let id = Field.dialID(level, control: turn.control) else {
                Issue.record("turn \(turn) has no id")
                continue
            }
            var play: Play = Play(level: level)
            #expect(play.apply(Self.tn(id, turn.direction, 0)) == .success(.open), "\(turn)")
            starts.append(play)
        }
        #expect(starts.count == 5)
        var commits: Int = 0
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.outcome.canonicalText == "impossible")
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 5)
    }

    @Test func turnThatScorchesASpotIsAcceptedAndJudgedAtCommit() throws {
        // From the solution, p0 +1 lifts spot 0 to 56, above the scorch cap 40: accepted, judged at commit.
        var play: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 0) { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.apply(Self.tn("p0", 1, 4)) == .success(.open))
        #expect(play.setting == Self.s([2, 2, 2], [4, 6, 8]))
        #expect(Field.intensities(play.level, play.setting) == [56, 28, 16, 16])
        let scorched: OrchardJudgement = .unripe(scorched: [0], unlit: [], woken: [])
        #expect(Field.physicalJudge(play.level, play.setting) == scorched)
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(scorched)))
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit:unripe:0::")
        #expect(play.apply(Self.tn("p0", -1, 6)) == .success(.open))
        #expect(play.apply(.commit(tick: 7)) == .success(.solved))
        #expect(play.moves == 6)
        // Counterexample 1: power 3 scorches both spots (26 and 34 above 24); the turn is accepted.
        var scorch: Play = Play(level: try Fixture.scorch())
        #expect(scorch.apply(Self.tn("a0", 1, 0)) == .success(.open))
        #expect(Field.physicalJudge(scorch.level, scorch.setting) == .unripe(scorched: [0, 1], unlit: [], woken: []))
        #expect(scorch.moves == 1)
    }

    @Test func offEmitterPhaseTurnIsAcceptedCostsAMoveAndChangesNoIntensity() throws {
        let level: Level = try Fixture.small(id: "r03-g15-play-off", budget: 20)
        var play: Play = Play(level: level)
        #expect(play.apply(Self.tn("a0", -1, 0)) == .success(.open))
        #expect(play.setting == Self.s([0, 3, 2], [3, 4, 8]))
        let quiet: [Int] = Field.intensities(level, play.setting)
        #expect(quiet == [70, 28, -32, 8])
        var seen: Set<String> = [play.fingerprint]
        // Twelve phase turns of the off emitter: each accepted for one move, no intensity changes, every
        // contribution of emitter 0 stays 0, and the phase comes round to 3 again.
        for step in 1...12 {
            #expect(play.apply(Self.tn("p0", 1, step)) == .success(.open), "step \(step)")
            #expect(play.moves == 1 + step, "step \(step)")
            #expect(play.setting.phases[0] == (3 + step) % 12, "step \(step)")
            #expect(Field.intensities(level, play.setting) == quiet, "step \(step)")
            let readout: OrchardReadout = Field.readout(level, play.setting)
            for spot in readout.spots {
                #expect(spot.contributions[0] == 0, "step \(step)")
            }
            seen.insert(play.fingerprint)
        }
        #expect(play.setting == Self.s([0, 3, 2], [3, 4, 8]))
        #expect(seen.count == 13)
        // Counterexample 3: the off emitter's phases all solve.
        var off: Play = Play(level: try Fixture.off())
        for tick in 0...2 { #expect(off.apply(Self.tn("a0", -1, tick)) == .success(.open)) }
        #expect(off.apply(Self.tn("p0", 1, 3)) == .success(.open))
        #expect(off.setting == Self.s([0, 2], [9, 0]))
        #expect(off.moves == 4)
        #expect(off.apply(.commit(tick: 4)) == .success(.solved))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g15-play-undo", budget: 20)
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.tn("p0", -1, 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a turn
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the turn
        cases += 1
        _ = play.apply(Self.tn("a1", -1, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tn("p1", 1, 5))
        let a3: String = play.fingerprint
        #expect(play.setting == Self.s([1, 2, 2], [2, 5, 8]))
        #expect(play.apply(Self.tn("a2", 1, 6)) == .failure(ActionRejected(reason: .pinnedEmitter)))
        #expect(play.fingerprint == a3)  // 3: a pinned turn changes nothing
        cases += 1
        #expect(play.apply(Self.tn("a1", 2, 6)) == .failure(ActionRejected(reason: .badDirection)))
        #expect(play.fingerprint == a3)  // 4: a bad direction changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a2)  // 5: undo of the second turn
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == a3)  // 6: redo of it
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == Self.unr([0], [], [3]))
        #expect(play.fingerprint != a3)
        _ = play.apply(.undo(tick: 10))
        #expect(play.fingerprint == a2)  // 7: undo after a failed commit undoes the last turn
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.fingerprint == a3)  // 8: redo returns the turn with the outcome open
        cases += 1
        _ = play.apply(.restart(tick: 12))
        #expect(play.fingerprint == start)  // 9: restart restores the start
        cases += 1
        _ = play.apply(.undo(tick: 13))
        #expect(play.fingerprint == a3)  // 10: an undone restart returns
        #expect(play.moves == 3)
        cases += 1
        _ = play.apply(.redo(tick: 14))
        #expect(play.fingerprint == start)  // 11: redo of a restart
        cases += 1
        #expect(play.apply(.restart(tick: 15)) == .success(.open))
        #expect(play.fingerprint == start)  // 12: a restart at the start is accepted
        cases += 1
        _ = play.apply(.undo(tick: 16))
        #expect(play.fingerprint == start)  // 13: undo of the restart at the start
        cases += 1
        _ = play.apply(.redo(tick: 17))
        _ = play.apply(.undo(tick: 18))
        _ = play.apply(.undo(tick: 19))
        #expect(play.fingerprint == a3)
        _ = play.apply(Self.tn("p0", -1, 20))
        #expect(play.setting == Self.s([1, 2, 2], [1, 5, 8]))
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 14: by a turn
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == a3)  // 15: undo of the turn that cleared redo
        cases += 1
        _ = play.apply(.undo(tick: 23))
        #expect(play.fingerprint == a2)
        _ = play.apply(.restart(tick: 24))
        #expect(play.apply(.redo(tick: 25)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 16: by a restart
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 26))
        #expect(play.fingerprint == a2)  // 17: the restart undone
        cases += 1
        _ = play.apply(.undo(tick: 27))
        #expect(play.fingerprint == a1)
        _ = play.apply(.undo(tick: 28))
        #expect(play.fingerprint == start)  // 18: undo all the way to the start
        #expect(play.apply(.undo(tick: 29)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(play.fingerprint == start)
        cases += 1
        #expect(cases >= 10)
        #expect(cases == 18)
        #expect(play.level == level)
    }

    @Test func sameActionsOnDifferentTicksGiveTheSameFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g15-play-tick")
        let actions: [Action] = [
            Self.tn("p0", -1, 0), .commit(tick: 0), Self.tn("a1", -1, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tn("p1", 1, 0), .commit(tick: 0),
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
        #expect(first.setting == Self.s([1, 2, 2], [2, 5, 8]))
        #expect(first.outcome == Self.unr([0], [], [3]))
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
        // The same setting with other moves has another fingerprint: p1 +1 then −1 returns to the start setting.
        var round: Play = Play(level: level)
        _ = round.apply(Self.tn("p1", 1, 0))
        _ = round.apply(Self.tn("p1", -1, 1))
        #expect(round.setting == level.startSetting)
        #expect(round.moves == 2)
        #expect(round.fingerprint != Play(level: level).fingerprint)
        // Another level at the same setting has another fingerprint.
        let other: Play = Play(level: try Fixture.small(id: "r03-g15-play-other"))
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .turn(let dial, let direction, _): .turn(dial: dial, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.unr([0], [1], []), Self.unr([0, 1], [], [3]), Self.unr([], [], [3]),
            Self.unr([0, 1, 2], [], []), Self.unr([], [0, 1], []),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:unripe:0:1:", "failedCommit:unripe:0,1::3",
            "failedCommit:unripe:::3", "failedCommit:unripe:0,1,2::", "failedCommit:unripe::0,1:",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func ticksCuesIdsAndCodable() throws {
        let actions: [Action] = [
            Self.tn("p0", 1, 3), Self.tn("x", 0, 4), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8),
        ]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownDial, .badDirection, .pinnedEmitter, .powerStop, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .bumpStop, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The dial ids the play accepts are exactly the canonical ids of the emitters' dials.
        let level: Level = try Fixture.small(id: "r03-g15-play-ids")
        let names: [String] = ["a0", "p0", "a1", "p1", "a2", "p2"]
        let expected: [Reason?] = [nil, nil, .powerStop, nil, .pinnedEmitter, .pinnedEmitter]
        for control in 0..<names.count {
            #expect(Field.dialID(level, control: control) == names[control], "control \(control)")
            #expect(Field.control(level, id: names[control]) == control, "control \(control)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(names[control], 1, 0))
            #expect(Self.rejection(result)?.reason == expected[control], "control \(control)")
        }
        #expect(Field.dialID(level, control: 6) == nil)
        #expect(Field.dialID(level, control: -1) == nil)
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
