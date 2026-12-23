// SurfaceSonataPlayTests — feature R03-G14-01 T-R03G1401-012 (agent C) (FR-R03G1401-008, 009, 011; User Stories 2
// and 4; spec §Replay, invalid actions, UI and limits and edge cases "frequency stop", "non-increasing tick", "budget
// spent", "restart at the start" and "repeated commit"; contracts/surface-sonata-core.md). The play of a Surface
// Sonata level: a fixed script of 82 actions (57 on `r03-g14-fx-small`, 15 on counterexample 3 and 10 on
// counterexample 1) gives exactly the expected states and rejections — all 9 rejection reasons, each with the cue of
// spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged: `unknownDial` for
// `f3` on a three-patch level, `p01`, `x`, the empty id, `f`, `f9` and `f2`/`p2` on a two-patch level;
// `badDirection` for 0, 2, −2 and 3; `pinnedPatch` for `f2` and `p2` on the fixture; `frequencyStop` for patch 0 at
// frequency 4 turned +1 and patch 1 at frequency 1 turned −1; `budgetExhausted`; `levelEnded` for a turn, undo, redo,
// restart and commit after `solved` and after `impossible`; `staleTick` for an equal tick, a lower tick and a
// negative first tick; `nothingToUndo`; `nothingToRedo` — and the validation order (ended, stale, dial, direction,
// pin, stop, budget); US2 AS1–AS5 and US4 AS1–AS2 exactly as written; the commit outcomes (solved after the 4-step
// witness p0 −1, f1 +1 twice, p1 −1; a failed commit that leaves the setting, the moves and the undo and redo lists
// unchanged and play open; a commit with the budget spent; a repeated commit with the same judgement; `impossible`
// on a `certifiedImpossible` level); a turn that makes a bead teeter is accepted and judged at commit only
// (FR-R03G1401-008); a turn costs 1 move, the other actions none; undo, redo and restart restore exact fingerprints
// (18 cases); the same accepted actions on different ticks give the same fingerprints. The SHA-256 of the script's
// fingerprints, each followed by LF, is pinned (FR-R03G1401-011): "RECORD" until two host runs agree; the fixture
// file's `checkPin` then prints the value and records an issue; the lead pins the value after two host runs agree.
//
// ASSUMPTIONS for the lead (agent B writes the fixtures and the level in parallel; align names in one place):
// - `SonataFixtures.fxSmall`, `.cxTeeter`, `.cxSteep` are static `SurfaceSonataLevel` values (not throwing
//   functions); they are read only in `SonataPlayFixture` below.
// - `SonataFixtures.checkPin(_:_:)` takes (actual, pinned); it is called only in `SonataPlayFixture.checkPin`.
// - `SurfaceSonataLevel.init(version:id:amplitudes:frequencies:phases:pinned:beads:cradleStarts:cradleLengths:
//   budget:certifiedImpossible:)` in the contract's field order; called only in `SonataPlayFixture.small`.
// - `SurfaceSonataMembrane.control(_:id:)` returns the control (2k or 2k + 1) for the canonical id of every patch,
//   pinned patches included (a pinned patch is `pinnedPatch`, not `unknownDial`); `dialID(_:control:)` inverts it.
// - `cxTeeter` carries `certifiedImpossible: true` (spec §Counterexamples 1), `cxSteep` false.
//
// Fixture levels; every state and judgement below was checked by agent C's independent Python play model on top of
// the lead's model.py (2026-12-22). Settings list frequencies, then phases, in patch order.
// - `r03-g14-fx-small`: amplitudes 2 1 4, frequencies 4 1 2, phases 2 3 1, patch 2 pinned, beads 7 14 20, cradles
//   8+4, 13+4, 17+3, budget 8; start `unsettled(teetering: [], outside: [0], colliding: [])`; the only solution
//   frequencies 4 3 2, phases 1 2 1.
// - counterexample 3 `r03-g14-cx-steep`: amplitudes 2 3, frequencies 4 2, phases 1 5, patch 1 pinned, bead 2, cradle
//   4+2, budget 6; start unsettled with bead 0 outside; phase 9 (four −1 steps, wrapping 1 → 0 → 11) solves.
// - counterexample 1 `r03-g14-cx-teeter`: amplitudes 4 4, frequencies 3 3, phases 2 9, patch 1 pinned, certified
//   impossible, budget 6.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

/// The fixture levels of the play tests (file header); the only place that names agent B's fixture API.
private enum SonataPlayFixture {
    typealias Level = SurfaceSonataLevel

    /// `r03-g14-fx-small` (agent B's shared fixture), or a copy with another id or budget.
    static func small(id: String = "r03-g14-fx-small", budget: Int = 8) throws -> Level {
        if id == "r03-g14-fx-small" && budget == 8 { return try SonataFixtures.fxSmall() }
        return try Level(version: 1, id: id, amplitudes: [2, 1, 4], frequencies: [4, 1, 2], phases: [2, 3, 1],
                         pinned: [2], beads: [7, 14, 20], cradleStarts: [8, 13, 17], cradleLengths: [4, 4, 3],
                         budget: budget, certifiedImpossible: false)
    }

    /// Counterexample 3, the steeper side (agent B's shared fixture).
    static func steep() throws -> Level {
        try SonataFixtures.cxSteep()
    }

    /// Counterexample 1, certified impossible (agent B's shared fixture).
    static func teeter() throws -> Level {
        try SonataFixtures.cxTeeter()
    }

    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ actual: String, _ pinned: String) {
        SonataFixtures.checkPin("play", actual, pinned)
    }
}

@Suite struct SurfaceSonataPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1401-012, FR-R03G1401-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "e20864814825685a26dd7bacc4d66c404f7ee653cd9412f9c16413b240c87b8d"

    typealias Action = SurfaceSonataAction
    typealias Play = SurfaceSonataPlay
    typealias Outcome = SurfaceSonataPlay.Outcome
    typealias Level = SurfaceSonataLevel
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = SonataPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the frequencies, phases, moves, outcome and last tick.
        case state(frequencies: [Int], phases: [Int], moves: Int, outcome: Outcome, tick: Int)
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

    /// The failed-commit outcome of an unsettled membrane with these teetering, outside and colliding beads.
    static func uns(_ teetering: [Int], _ outside: [Int], _ colliding: [Int]) -> Outcome {
        .failedCommit(.unsettled(teetering: teetering, outside: outside, colliding: colliding))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ frequencies: [Int], _ phases: [Int], _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(frequencies: frequencies, phases: phases, moves: moves,
                                                    outcome: outcome, tick: tick))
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

    /// The setting of `frequencies` and `phases`.
    static func s(_ frequencies: [Int], _ phases: [Int]) -> SonataSetting {
        SonataSetting(frequencies: frequencies, phases: phases)
    }

    /// The start of fx-small.
    static let smallStart: SonataSetting = s([4, 1, 2], [2, 3, 1])
    /// The only solution of fx-small.
    static let smallSolution: SonataSetting = s([4, 3, 2], [1, 2, 1])

    /// The fx-small witness (p0 −1, f1 +1 twice, p1 −1) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [tn("p0", -1, tick), tn("f1", 1, tick + 1), tn("f1", 1, tick + 2), tn("p1", -1, tick + 3)]
    }

    /// The fixed script on fx-small (budget 8). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown dials (a fourth patch, leading zero, other text, empty, no index);
    /// bad directions (0, 2, −2); pinned dials; direction before pin; dial before direction; both frequency stops;
    /// direction before stop; stale before dial; the witness with a failed commit, an undo and a redo; a stop at the
    /// solution; four more turns to spend the budget at the solution; the budget, then stop, pin, direction and dial
    /// before the budget; undo and a failed commit with the budget spent, repeated; redo and nothing to redo; an
    /// undone restart, a restart at the start, redo cleared by a restart, the restart undone; a stale tick; the solving
    /// commit and the level-ended refusals of every action kind (ended before stale and dial).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), [4, 1, 2], [2, 3, 1], 0, uns([], [0], []), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tn("f3", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("p01", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("x", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("f", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("p0", 0, 1), .badDirection, .shakeDial))
        r.append(reject(tn("p0", 2, 1), .badDirection, .shakeDial))
        r.append(reject(tn("p0", -2, 1), .badDirection, .shakeDial))
        r.append(reject(tn("f2", 1, 1), .pinnedPatch, .lockDial))
        r.append(reject(tn("p2", -1, 1), .pinnedPatch, .lockDial))
        r.append(reject(tn("f2", 0, 1), .badDirection, .shakeDial))
        r.append(reject(tn("f3", 5, 1), .unknownDial, .shakeDial))
        r.append(reject(tn("f0", 1, 1), .frequencyStop, .bumpStop))
        r.append(reject(tn("f1", -1, 1), .frequencyStop, .bumpStop))
        r.append(reject(tn("f0", 2, 1), .badDirection, .shakeDial))
        r.append(reject(tn("x", 1, 0), .staleTick, .none))
        r.append(accept(tn("p0", -1, 1), [4, 1, 2], [1, 3, 1], 1, .open, 1))
        r.append(accept(.commit(tick: 2), [4, 1, 2], [1, 3, 1], 1, uns([], [0], []), 2))
        r.append(accept(tn("f1", 1, 3), [4, 2, 2], [1, 3, 1], 2, .open, 3))
        r.append(accept(tn("f1", 1, 4), [4, 3, 2], [1, 3, 1], 3, .open, 4))
        r.append(accept(.undo(tick: 5), [4, 2, 2], [1, 3, 1], 2, .open, 5))
        r.append(accept(.redo(tick: 6), [4, 3, 2], [1, 3, 1], 3, .open, 6))
        r.append(accept(tn("p1", -1, 7), [4, 3, 2], [1, 2, 1], 4, .open, 7))
        r.append(reject(tn("f0", 1, 8), .frequencyStop, .bumpStop))
        r.append(accept(tn("p1", 1, 8), [4, 3, 2], [1, 3, 1], 5, .open, 8))
        r.append(accept(tn("p1", -1, 9), [4, 3, 2], [1, 2, 1], 6, .open, 9))
        r.append(accept(tn("f1", -1, 10), [4, 2, 2], [1, 2, 1], 7, .open, 10))
        r.append(accept(tn("f1", 1, 11), [4, 3, 2], [1, 2, 1], 8, .open, 11))
        r.append(reject(tn("p0", 1, 12), .budgetExhausted, .flashBudget))
        r.append(reject(tn("f0", 1, 12), .frequencyStop, .bumpStop))
        r.append(reject(tn("p2", 1, 12), .pinnedPatch, .lockDial))
        r.append(reject(tn("p0", 3, 12), .badDirection, .shakeDial))
        r.append(reject(tn("f9", 1, 12), .unknownDial, .shakeDial))
        r.append(accept(.undo(tick: 12), [4, 2, 2], [1, 2, 1], 7, .open, 12))
        r.append(accept(.commit(tick: 13), [4, 2, 2], [1, 2, 1], 7, uns([], [0, 2], [1, 2]), 13))
        r.append(accept(.commit(tick: 14), [4, 2, 2], [1, 2, 1], 7, uns([], [0, 2], [1, 2]), 14))
        r.append(accept(.redo(tick: 15), [4, 3, 2], [1, 2, 1], 8, .open, 15))
        r.append(reject(.redo(tick: 16), .nothingToRedo, .none))
        r.append(accept(.restart(tick: 17), [4, 1, 2], [2, 3, 1], 0, .open, 17))
        r.append(accept(.undo(tick: 18), [4, 3, 2], [1, 2, 1], 8, .open, 18))
        r.append(accept(.redo(tick: 19), [4, 1, 2], [2, 3, 1], 0, .open, 19))
        r.append(accept(.restart(tick: 20), [4, 1, 2], [2, 3, 1], 0, .open, 20))
        r.append(reject(.redo(tick: 21), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 22), [4, 1, 2], [2, 3, 1], 0, .open, 22))
        r.append(accept(.undo(tick: 23), [4, 3, 2], [1, 2, 1], 8, .open, 23))
        r.append(reject(.commit(tick: 23), .staleTick, .none))
        r.append(accept(.commit(tick: 24), [4, 3, 2], [1, 2, 1], 8, .solved, 24))
        r.append(reject(tn("p0", 1, 25), .levelEnded, .none))
        r.append(reject(.undo(tick: 25), .levelEnded, .none))
        r.append(reject(.redo(tick: 25), .levelEnded, .none))
        r.append(reject(.restart(tick: 25), .levelEnded, .none))
        r.append(reject(.commit(tick: 25), .levelEnded, .none))
        r.append(reject(tn("x", 0, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on counterexample 3: a negative first tick, the pinned patch's dials, a
    /// third patch on a two-patch level, the frequency stop; a frequency turn, its failed commit and undo; the four
    /// wrapping phase steps that solve and the commit; the level-ended refusals.
    static func steepScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tn("f1", 1, 0), .pinnedPatch, .lockDial))
        r.append(reject(tn("p1", -1, 0), .pinnedPatch, .lockDial))
        r.append(reject(tn("f2", 1, 0), .unknownDial, .shakeDial))
        r.append(reject(tn("f0", 1, 0), .frequencyStop, .bumpStop))
        r.append(accept(tn("f0", -1, 0), [3, 2], [1, 5], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [3, 2], [1, 5], 1, uns([], [0], []), 1))
        r.append(accept(.undo(tick: 2), [4, 2], [1, 5], 0, .open, 2))
        r.append(accept(tn("p0", -1, 3), [4, 2], [0, 5], 1, .open, 3))
        r.append(accept(tn("p0", -1, 4), [4, 2], [11, 5], 2, .open, 4))
        r.append(accept(tn("p0", -1, 5), [4, 2], [10, 5], 3, .open, 5))
        r.append(accept(tn("p0", -1, 6), [4, 2], [9, 5], 4, .open, 6))
        r.append(accept(.commit(tick: 7), [4, 2], [9, 5], 4, .solved, 7))
        r.append(reject(tn("p0", 1, 8), .levelEnded, .none))
        r.append(reject(.commit(tick: 8), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): pinned and unknown dials, one
    /// turn, the impossible commit and the level-ended refusals (ended before stale).
    static func impossibleScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(tn("f1", 1, 0), .pinnedPatch, .lockDial))
        r.append(reject(tn("p1", -1, 0), .pinnedPatch, .lockDial))
        r.append(reject(tn("p2", 1, 0), .unknownDial, .shakeDial))
        r.append(accept(tn("p0", 1, 0), [3, 3], [3, 9], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [3, 3], [3, 9], 1, .impossible, 1))
        r.append(reject(tn("p0", 1, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.redo(tick: 2), .levelEnded, .none))
        r.append(reject(.restart(tick: 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (steepScript(), try Fixture.steep()),
         (impossibleScript(), try Fixture.teeter())]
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
            case .state(let frequencies, let phases, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.setting.frequencies == frequencies, "\(label) action \(index)")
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
        #expect(small.turnablePatches == [0, 1])
        #expect(!small.certifiedImpossible)
        let settings: [SonataSetting] = [
            Self.smallStart, Self.s([4, 1, 2], [1, 3, 1]), Self.s([4, 2, 2], [1, 2, 1]),
            Self.s([4, 1, 2], [9, 3, 1]), Self.s([4, 1, 2], [0, 0, 1]), Self.s([4, 3, 2], [1, 3, 1]),
            Self.s([4, 2, 2], [2, 3, 1]), Self.smallSolution,
        ]
        let judgements: [SonataJudgement] = [
            .unsettled(teetering: [], outside: [0], colliding: []),
            .unsettled(teetering: [], outside: [0], colliding: []),
            .unsettled(teetering: [], outside: [0, 2], colliding: [1, 2]),
            .unsettled(teetering: [], outside: [0, 1], colliding: [1, 2]),
            .unsettled(teetering: [0], outside: [2], colliding: [1, 2]),
            .unsettled(teetering: [], outside: [2], colliding: [1, 2]),
            .unsettled(teetering: [], outside: [0], colliding: []),
            .solved,
        ]
        for index in 0..<settings.count {
            #expect(SurfaceSonataMembrane.judge(small, settings[index]) == judgements[index], "\(index)")
            #expect(SurfaceSonataMembrane.physicalJudge(small, settings[index]) == judgements[index], "\(index)")
        }
        let steep: Level = try Fixture.steep()
        #expect(!steep.certifiedImpossible)
        #expect(steep.budget == 6)
        #expect(steep.startSetting == Self.s([4, 2], [1, 5]))
        #expect(SurfaceSonataMembrane.judge(steep, steep.startSetting)
                == .unsettled(teetering: [], outside: [0], colliding: []))
        #expect(SurfaceSonataMembrane.judge(steep, Self.s([3, 2], [1, 5]))
                == .unsettled(teetering: [], outside: [0], colliding: []))
        #expect(SurfaceSonataMembrane.judge(steep, Self.s([4, 2], [9, 5])) == .solved)
        let teeter: Level = try Fixture.teeter()
        #expect(teeter.certifiedImpossible)
        #expect(teeter.startSetting == Self.s([3, 3], [2, 9]))
        #expect(SurfaceSonataMembrane.judge(teeter, teeter.startSetting) == .impossible)
        #expect(SurfaceSonataMembrane.judge(teeter, Self.s([3, 3], [3, 9])) == .impossible)
        #expect(SurfaceSonataMembrane.physicalJudge(teeter, teeter.startSetting)
                == .unsettled(teetering: [], outside: [0], colliding: []))
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small(id: "r03-g14-play-start")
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
        #expect(parts[0].0.count == 57)
        #expect(parts[1].0.count == 15)
        #expect(parts[2].0.count == 10)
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
        #expect(total == 82)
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
        #expect(total == 82)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        Fixture.checkPin(digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1PhaseWrapsRoundTheRingForOneMove() throws {
        var play: Play = Play(level: try Fixture.small())
        // Patch 0's phase 2 → 1 → 0 → 11 (−1 on 0 gives 11).
        for tick in 0...2 {
            #expect(play.apply(Self.tn("p0", -1, tick)) == .success(.open))
        }
        #expect(play.setting == Self.s([4, 1, 2], [11, 3, 1]))
        #expect(play.moves == 3)
        // Given an unpinned patch of phase 11: +1 gives 0 for one move, −1 brings it back to 11.
        #expect(play.apply(Self.tn("p0", 1, 3)) == .success(.open))
        #expect(play.setting == Self.s([4, 1, 2], [0, 3, 1]))
        #expect(play.moves == 4)
        #expect(play.apply(Self.tn("p0", -1, 4)) == .success(.open))
        #expect(play.setting == Self.s([4, 1, 2], [11, 3, 1]))
        #expect(play.moves == 5)
        // Every allowed turn of the start changes exactly its dial by one step for one move.
        let level: Level = try Fixture.small()
        let dials: [String] = ["f0", "p0", "p0", "f1", "p1", "p1"]
        let directions: [Int] = [-1, 1, -1, 1, 1, -1]
        let after: [SonataSetting] = [
            Self.s([3, 1, 2], [2, 3, 1]), Self.s([4, 1, 2], [3, 3, 1]), Self.s([4, 1, 2], [1, 3, 1]),
            Self.s([4, 2, 2], [2, 3, 1]), Self.s([4, 1, 2], [2, 4, 1]), Self.s([4, 1, 2], [2, 2, 1]),
        ]
        for index in 0..<dials.count {
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.tn(dials[index], directions[index], 0))
            #expect(result == .success(.open), "\(dials[index]) \(directions[index])")
            #expect(one.setting == after[index], "\(dials[index]) \(directions[index])")
            #expect(one.moves == 1, "\(dials[index]) \(directions[index])")
        }
    }

    @Test func us2AS2FrequencyStopsAreRefusedWithABumpCue() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: Play = play
        // Patch 0 at frequency 4 turned +1; patch 1 at frequency 1 turned −1.
        let stops: [(String, Int)] = [("f0", 1), ("f1", -1)]
        for stop in stops {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(stop.0, stop.1, 0))
            #expect(result == .failure(ActionRejected(reason: .frequencyStop)), "\(stop.0)")
            #expect(Self.rejection(result)?.cue == .bumpStop, "\(stop.0)")
            #expect(play == start, "\(stop.0)")
            #expect(play.fingerprint == start.fingerprint, "\(stop.0)")
        }
        // Patch 1 up to 4 and patch 0 down to 1, then the other stops; never clamped.
        var tick: Int = 0
        for _ in 0..<3 {
            #expect(play.apply(Self.tn("f1", 1, tick)) == .success(.open))
            #expect(play.apply(Self.tn("f0", -1, tick + 1)) == .success(.open))
            tick += 2
        }
        #expect(play.setting == Self.s([1, 4, 2], [2, 3, 1]))
        #expect(play.moves == 6)
        let turned: Play = play
        let otherStops: [(String, Int)] = [("f1", 1), ("f0", -1)]
        for stop in otherStops {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(stop.0, stop.1, tick))
            #expect(result == .failure(ActionRejected(reason: .frequencyStop)), "\(stop.0)")
            #expect(Self.rejection(result)?.cue == .bumpStop, "\(stop.0)")
            #expect(play == turned, "\(stop.0)")
            #expect(play.fingerprint == turned.fingerprint, "\(stop.0)")
        }
        // The other way round is allowed.
        #expect(play.apply(Self.tn("f1", -1, tick)) == .success(.open))
        #expect(play.apply(Self.tn("f0", 1, tick + 1)) == .success(.open))
        #expect(play.setting == Self.s([2, 3, 2], [2, 3, 1]))
    }

    @Test func us2AS3PinnedPatchIsRefusedWithALockCue() throws {
        var play: Play = Play(level: try Fixture.small())
        _ = play.apply(Self.tn("p0", 1, 1))
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let pinned: [String] = ["f2", "p2"]
        let directions: [Int] = [1, -1]
        for dial in pinned {
            for direction in directions {
                let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(dial, direction, 2))
                #expect(result == .failure(ActionRejected(reason: .pinnedPatch)), "\(dial) \(direction)")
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
            "f3", "p3", "f9", "p01", "f00", "f-0", "f+1", "F0", "P0", "f 0", "f0 ", " p0", "f", "p", "x", "", "f1p1",
            "q0", "fp0", "0", "f１",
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
            for dial in ["p0", "f2", "f0"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(dial, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .badDirection)), "\(dial) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakeDial, "\(dial) \(direction)")
                #expect(small == smallBefore, "\(dial) \(direction)")
            }
        }
        // A third patch on a two-patch level.
        var steep: Play = Play(level: try Fixture.steep())
        let steepBefore: Play = steep
        for dial in ["f2", "p2"] {
            let result: Result<Outcome, ActionRejected> = steep.apply(Self.tn(dial, -1, 0))
            #expect(result == .failure(ActionRejected(reason: .unknownDial)), "\(dial)")
            #expect(Self.rejection(result)?.cue == .shakeDial, "\(dial)")
            #expect(steep == steepBefore, "\(dial)")
            #expect(steep.fingerprint == steepBefore.fingerprint, "\(dial)")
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
        #expect(play.setting == Self.s([4, 1, 2], [10, 3, 1]))
        let before: Play = play
        // Every allowed turn is refused for the budget; dial, direction, pin and stop are reported before it.
        let dials: [String] = ["p0", "p0", "f0", "f1", "p1", "p1", "f0", "f1", "f2", "p2", "f3", "p0"]
        let directions: [Int] = [1, -1, -1, 1, 1, -1, 1, -1, 1, -1, 1, 2]
        let reasons: [Reason] = [
            .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted,
            .budgetExhausted, .frequencyStop, .frequencyStop, .pinnedPatch, .pinnedPatch, .unknownDial,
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
        #expect(play.setting == Self.s([4, 1, 2], [9, 3, 1]))
        #expect(play.apply(.commit(tick: 11)) == .success(Self.uns([], [0, 1], [1, 2])))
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
        let turns: [Action] = [Self.tn("p0", -1, 1), Self.tn("f1", 1, 2), Self.tn("p1", -1, 3)]
        var prints: [String] = []
        for action in turns {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting == Self.s([4, 2, 2], [1, 2, 1]))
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
            Self.tn("p1", 1, 6), Self.tn("x", 9, 6), Self.tn("f2", 1, 6), .undo(tick: 6), .redo(tick: 6),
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
        _ = play.apply(Self.tn("f1", 1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.uns([], [0], [])))
        #expect(play.setting == Self.s([4, 1, 2], [1, 3, 1]))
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
        #expect(play.apply(.commit(tick: 9)) == .success(Self.uns([], [0], [])))
        #expect(play.apply(Self.tn("p1", 1, 10)) == .success(.open))
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g14-play-commit", budget: 4)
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
        #expect(once == .success(Self.uns([], [0], [])))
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
        var tight: Play = Play(level: try Fixture.small(id: "r03-g14-play-tight", budget: 1))
        _ = tight.apply(Self.tn("p0", -1, 1))
        #expect(tight.apply(.commit(tick: 2)) == .success(Self.uns([], [0], [])))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.tn("f1", 1, 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 3)) == .success(Self.uns([], [0], [])))
        #expect(tight.apply(.undo(tick: 4)) == .success(.open))
        #expect(tight.moves == 0)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.teeter()
        #expect(level.certifiedImpossible)
        // At the start and after each allowed turn of the start.
        var starts: [Play] = [Play(level: level)]
        for turn in SurfaceSonataMembrane.turns(level, level.startSetting) {
            guard let id = SurfaceSonataMembrane.dialID(level, control: turn.control) else {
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

    @Test func turnThatMakesABeadTeeterIsAcceptedAndJudgedAtCommit() throws {
        // p0 −1 twice and p1 −1 three times: bead 0 teeters on a crest (5 moves, budget 8). Every turn is accepted.
        var play: Play = Play(level: try Fixture.small())
        let turns: [Action] = [
            Self.tn("p0", -1, 0), Self.tn("p0", -1, 1), Self.tn("p1", -1, 2), Self.tn("p1", -1, 3),
            Self.tn("p1", -1, 4),
        ]
        for action in turns {
            #expect(play.apply(action) == .success(.open), "\(action)")
        }
        #expect(play.setting == Self.s([4, 1, 2], [0, 0, 1]))
        let teeter: SonataJudgement = .unsettled(teetering: [0], outside: [2], colliding: [1, 2])
        #expect(SurfaceSonataMembrane.physicalJudge(play.level, play.setting) == teeter)
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(teeter)))
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit unsettled:0:2:1,2")
        // From the solution, p1 +1 moves bead 2 out of its cradle: accepted, judged at commit.
        var solved: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 0) { #expect(solved.apply(action) == .success(.open), "\(action)") }
        #expect(solved.apply(Self.tn("p1", 1, 4)) == .success(.open))
        #expect(solved.setting == Self.s([4, 3, 2], [1, 3, 1]))
        #expect(solved.apply(.commit(tick: 5)) == .success(Self.uns([], [2], [1, 2])))
        #expect(solved.apply(Self.tn("p1", -1, 6)) == .success(.open))
        #expect(solved.apply(.commit(tick: 7)) == .success(.solved))
        #expect(solved.moves == 6)
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g14-play-undo", budget: 20)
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
        _ = play.apply(Self.tn("f1", 1, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tn("p1", -1, 5))
        let a3: String = play.fingerprint
        #expect(play.setting == Self.s([4, 2, 2], [1, 2, 1]))
        #expect(play.apply(Self.tn("f2", 1, 6)) == .failure(ActionRejected(reason: .pinnedPatch)))
        #expect(play.fingerprint == a3)  // 3: a pinned turn changes nothing
        cases += 1
        #expect(play.apply(Self.tn("f0", 1, 6)) == .failure(ActionRejected(reason: .frequencyStop)))
        #expect(play.fingerprint == a3)  // 4: a stopped turn changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a2)  // 5: undo of the second turn
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == a3)  // 6: redo of it
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == Self.uns([], [0, 2], [1, 2]))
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
        #expect(play.setting == Self.s([4, 2, 2], [0, 2, 1]))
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
        let level: Level = try Fixture.small(id: "r03-g14-play-tick")
        let actions: [Action] = [
            Self.tn("p0", -1, 0), .commit(tick: 0), Self.tn("f1", 1, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tn("p1", -1, 0), .commit(tick: 0),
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
        #expect(first.setting == Self.s([4, 2, 2], [1, 2, 1]))
        #expect(first.outcome == Self.uns([], [0, 2], [1, 2]))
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
        let other: Play = Play(level: try Fixture.small(id: "r03-g14-play-other"))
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
            .open, .solved, .impossible, Self.uns([], [0], []), Self.uns([0], [2], [1, 2]),
            Self.uns([], [0, 2], [1, 2]), Self.uns([], [], [0, 1]),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit unsettled::0:", "failedCommit unsettled:0:2:1,2",
            "failedCommit unsettled::0,2:1,2", "failedCommit unsettled:::0,1",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false]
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
            .levelEnded, .staleTick, .unknownDial, .badDirection, .pinnedPatch, .frequencyStop, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .bumpStop, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The dial ids the play accepts are exactly the canonical ids of the patches' dials.
        let level: Level = try Fixture.small(id: "r03-g14-play-ids")
        let names: [String] = ["f0", "p0", "f1", "p1", "f2", "p2"]
        let expected: [Reason?] = [.frequencyStop, nil, nil, nil, .pinnedPatch, .pinnedPatch]
        for control in 0..<names.count {
            #expect(SurfaceSonataMembrane.dialID(level, control: control) == names[control], "control \(control)")
            #expect(SurfaceSonataMembrane.control(level, id: names[control]) == control, "control \(control)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(names[control], 1, 0))
            #expect(Self.rejection(result)?.reason == expected[control], "control \(control)")
        }
        #expect(SurfaceSonataMembrane.dialID(level, control: 6) == nil)
        #expect(SurfaceSonataMembrane.dialID(level, control: -1) == nil)
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
