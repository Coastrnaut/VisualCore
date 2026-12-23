// PhotonOrchardPlayTests — feature R03-G17-01 T-R03G1701-012 (agent C) (FR-R03G1701-008, 009, 011; User Stories 2
// and 4; SC-R03G1701-005; spec §Replay, invalid actions, UI and limits and edge cases "non-increasing tick", "budget
// spent", "restart at the start" and "repeated commit"; contracts/photon-orchard-core.md). The play of a Photon
// Orchard level: a fixed script of 91 actions (61 on `r03-g17-fx-small`, 11 on counterexample 1 and 19 on
// counterexample 3) gives exactly the expected states and rejections — all 8 rejection reasons, each with the cue of
// spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged: `unknownPrism` for
// `p4`, `p02`, `x`, `p` and `p9` on the fixture, `p1` on a one-prism level and `p2` on a two-prism level;
// `badDirection` for 0, 2, −2 and 3; `pinnedPrism` for `p3` on the fixture and `p1` on counterexample 3;
// `budgetExhausted`; `levelEnded` for a turn, undo, redo, restart and commit after `solved` and after `impossible`;
// `staleTick` for an equal tick, a lower tick and a negative first tick; `nothingToUndo`; `nothingToRedo` — and the
// validation order (ended, stale, prism, direction, pin, budget); US2 AS1–AS4 and US4 AS1–AS2 exactly as written; the
// commit outcomes (solved after the 5-step witness p0 −1 twice, p1 +1 twice, p2 −1 once; a failed commit that leaves
// the setting, the moves and the undo and redo lists unchanged and play open; a commit with the budget spent; a
// repeated commit with the same judgement; `impossible` on a `certifiedImpossible` level); a turn that loses a beam
// (to the edge, to an emitter, to a loop) is accepted and judged at commit only (FR-R03G1701-008); a turn costs 1
// move, the other actions none; undo, redo and restart restore exact fingerprints (18 cases); the same accepted
// actions on different ticks give the same fingerprints. The SHA-256 of the script's fingerprints, each followed by
// LF, is pinned (FR-R03G1701-011): "RECORD" until two host runs agree; the fixture file's `checkPin` then prints the
// value and records an issue; the lead pins the value after two host runs agree.
//
// ASSUMPTIONS for the lead (agent B writes the fixtures, the level and the field in parallel; names per the brief and
// contracts/photon-orchard-core.md, read only through `OrchardPlayFixture` below and the field calls):
// - `OrchardFixtures.fxSmall()`, `.cxTwin()`, `.cxLoop()` throw `PhotonOrchardError`;
//   `OrchardFixtures.checkPin(_:_:_:)` takes (label, actual, pinned).
// - `PhotonSetting(directions:)` builds a setting; `PhotonOrchardField.control(_:id:)` returns k for the canonical
//   `p<k>` of every prism 0 … n − 1, pinned prisms included (a pinned prism is `pinnedPrism`, not `unknownPrism`), and
//   nil for any other text; `prismID(_:control:)` inverts it and is nil for controls outside 0 … n − 1.
// - `PhotonOrchardField.trace(_:_:emitter:)` returns a `BeamReadout` with `path: [GridPoint]` and `end: BeamEnd`;
//   `readout(_:_:).prisms[k].direction` is a `LatticeAxis`.
//
// Fixture levels; every state and judgement below was checked by agent C's independent Python play model on top of
// the lead's model.py (2026-12-23). Settings list every prism's direction (0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z); the
// script lists the turnable prisms' directions.
// - `r03-g17-fx-small`: 4 prisms, prism 3 pinned at −x (turnable 0, 1, 2), budget 10; start 3, 0, 0, 3 with
//   `unripe(dark: [1], bruised: [0], lost: [0])` (beam 0 sent back into emitter 0, beam 1 bruising fruit 0 with hue 7);
//   the only solution 1, 2, 5, 3.
// - counterexample 1 `r03-g17-cx-twin`: one prism, turnable, start +x, budget 6, certified impossible; the start
//   physically bruises fruit 0, every other direction loses beam 0.
// - counterexample 3 `r03-g17-cx-loop`: prism 0 turnable at −y (4), prism 1 pinned at −y, budget 6; +x (0) solves
//   (2 steps up), +y (1) loops beam 0, every other direction loses beam 0 too.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

/// The fixture levels of the play tests (file header); the only place that names agent B's fixture API.
private enum OrchardPlayFixture {
    typealias Level = PhotonOrchardLevel

    /// `r03-g17-fx-small` (agent B's shared fixture).
    static func small() throws -> Level {
        try OrchardFixtures.fxSmall()
    }

    /// Counterexample 1, certified impossible (agent B's shared fixture).
    static func twin() throws -> Level {
        try OrchardFixtures.cxTwin()
    }

    /// Counterexample 3, a beam caught between two prisms (agent B's shared fixture).
    static func loop() throws -> Level {
        try OrchardFixtures.cxLoop()
    }

    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ actual: String, _ pinned: String) {
        OrchardFixtures.checkPin("play", actual, pinned)
    }
}

@Suite struct PhotonOrchardPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1701-012, FR-R03G1701-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "ef0a8f39608f265793e543128e739a34cca9813b1b496f52aa4921808ab24087"

    typealias Action = PhotonOrchardAction
    typealias Play = PhotonOrchardPlay
    typealias Outcome = PhotonOrchardPlay.Outcome
    typealias Level = PhotonOrchardLevel
    typealias Field = PhotonOrchardField
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = OrchardPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the turnable prisms' directions (in prism order), moves, outcome and last tick.
        case state(prisms: [Int], moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A turn of the prism `prism` by `direction` on `tick`.
    static func tn(_ prism: String, _ direction: Int, _ tick: Int) -> Action {
        .turn(prism: prism, direction: direction, tick: tick)
    }

    /// The failed-commit outcome of an unripe orchard with these dark and bruised fruits and lost beams.
    static func ur(_ dark: [Int], _ bruised: [Int], _ lost: [Int]) -> Outcome {
        .failedCommit(.unripe(dark: dark, bruised: bruised, lost: lost))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ prisms: [Int], _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(prisms: prisms, moves: moves, outcome: outcome, tick: tick))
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

    /// The directions of the turnable prisms of `play`'s level, in prism order.
    static func prisms(_ play: Play) -> [Int] {
        var result: [Int] = []
        for prism in play.level.turnablePrisms { result.append(play.setting.directions[prism]) }
        return result
    }

    /// The fx-small setting with prisms 0, 1 and 2 at `p0`, `p1` and `p2` (the pinned prism 3 at −x, 3).
    static func fx(_ p0: Int, _ p1: Int, _ p2: Int) -> PhotonSetting {
        PhotonSetting(directions: [p0, p1, p2, 3])
    }

    /// A lattice cell.
    static func cell(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// The start of fx-small.
    static let smallStart: PhotonSetting = fx(3, 0, 0)
    /// The only solution of fx-small.
    static let smallSolution: PhotonSetting = fx(1, 2, 5)
    /// The judgement of fx-small's start.
    static let startJudgement: PhotonJudgement = .unripe(dark: [1], bruised: [0], lost: [0])

    /// The fx-small witness (p0 −1 twice, p1 +1 twice, p2 −1 once) on ticks `from` … `from + 4`.
    static func witness(from tick: Int) -> [Action] {
        [tn("p0", -1, tick), tn("p0", -1, tick + 1), tn("p1", 1, tick + 2), tn("p1", 1, tick + 3),
         tn("p2", -1, tick + 4)]
    }

    /// The fixed script on fx-small (budget 10). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown prisms (a prism past the last, a leading zero, other text, no
    /// digits); bad directions (0, 2, −2); the pinned prism; direction before pin; prism before direction; stale
    /// before prism; prism 2 −1 wrapping +x → −z and +1 back; a turn and a failed commit; two undos and a redo; redo
    /// cleared by a new turn; the witness with a failed commit one step short (fruit 1 dark); a turn that bruises fruit
    /// 1 and its failed commit; turns that spend the budget one step off the solution (beam 0 lost); the budget, then
    /// pin, direction and prism before the budget; a failed commit with the budget spent, repeated; undo, redo and
    /// nothing to redo; an undone restart, a restart at the start, redo cleared by a restart, the restart undone; a
    /// stale tick; the solving commit and the level-ended refusals of every action kind (ended before stale and
    /// prism).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), [3, 0, 0], 0, ur([1], [0], [0]), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tn("p4", 1, 1), .unknownPrism, .shakePrism))
        r.append(reject(tn("p02", 1, 1), .unknownPrism, .shakePrism))
        r.append(reject(tn("x", 1, 1), .unknownPrism, .shakePrism))
        r.append(reject(tn("p", 1, 1), .unknownPrism, .shakePrism))
        r.append(reject(tn("p0", 0, 1), .badDirection, .shakePrism))
        r.append(reject(tn("p0", 2, 1), .badDirection, .shakePrism))
        r.append(reject(tn("p0", -2, 1), .badDirection, .shakePrism))
        r.append(reject(tn("p3", 1, 1), .pinnedPrism, .lockPrism))
        r.append(reject(tn("p3", -1, 1), .pinnedPrism, .lockPrism))
        r.append(reject(tn("p3", 0, 1), .badDirection, .shakePrism))
        r.append(reject(tn("p4", 5, 1), .unknownPrism, .shakePrism))
        r.append(reject(tn("x", 1, 0), .staleTick, .none))
        r.append(accept(tn("p2", -1, 1), [3, 0, 5], 1, .open, 1))
        r.append(accept(tn("p2", 1, 2), [3, 0, 0], 2, .open, 2))
        r.append(accept(tn("p0", -1, 3), [2, 0, 0], 3, .open, 3))
        r.append(accept(.commit(tick: 4), [2, 0, 0], 3, ur([1], [0], [0]), 4))
        r.append(accept(.undo(tick: 5), [3, 0, 0], 2, .open, 5))
        r.append(accept(.undo(tick: 6), [3, 0, 5], 1, .open, 6))
        r.append(accept(.redo(tick: 7), [3, 0, 0], 2, .open, 7))
        r.append(accept(tn("p1", 1, 8), [3, 1, 0], 3, .open, 8))
        r.append(reject(.redo(tick: 9), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 9), [3, 0, 0], 2, .open, 9))
        r.append(accept(tn("p0", -1, 10), [2, 0, 0], 3, .open, 10))
        r.append(accept(tn("p0", -1, 11), [1, 0, 0], 4, .open, 11))
        r.append(accept(tn("p1", 1, 12), [1, 1, 0], 5, .open, 12))
        r.append(accept(tn("p1", 1, 13), [1, 2, 0], 6, .open, 13))
        r.append(accept(.commit(tick: 14), [1, 2, 0], 6, ur([1], [0], []), 14))
        r.append(accept(tn("p2", -1, 15), [1, 2, 5], 7, .open, 15))
        r.append(accept(tn("p1", 1, 16), [1, 3, 5], 8, .open, 16))
        r.append(accept(.commit(tick: 17), [1, 3, 5], 8, ur([0], [1], []), 17))
        r.append(accept(tn("p1", -1, 18), [1, 2, 5], 9, .open, 18))
        r.append(accept(tn("p0", 1, 19), [2, 2, 5], 10, .open, 19))
        r.append(reject(tn("p0", -1, 20), .budgetExhausted, .flashBudget))
        r.append(reject(tn("p3", 1, 20), .pinnedPrism, .lockPrism))
        r.append(reject(tn("p0", 3, 20), .badDirection, .shakePrism))
        r.append(reject(tn("p9", 1, 20), .unknownPrism, .shakePrism))
        r.append(accept(.commit(tick: 20), [2, 2, 5], 10, ur([0], [], [0]), 20))
        r.append(accept(.commit(tick: 21), [2, 2, 5], 10, ur([0], [], [0]), 21))
        r.append(accept(.undo(tick: 22), [1, 2, 5], 9, .open, 22))
        r.append(accept(.redo(tick: 23), [2, 2, 5], 10, .open, 23))
        r.append(reject(.redo(tick: 24), .nothingToRedo, .none))
        r.append(accept(.restart(tick: 25), [3, 0, 0], 0, .open, 25))
        r.append(accept(.undo(tick: 26), [2, 2, 5], 10, .open, 26))
        r.append(accept(.redo(tick: 27), [3, 0, 0], 0, .open, 27))
        r.append(accept(.restart(tick: 28), [3, 0, 0], 0, .open, 28))
        r.append(reject(.redo(tick: 29), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 30), [3, 0, 0], 0, .open, 30))
        r.append(accept(.undo(tick: 31), [2, 2, 5], 10, .open, 31))
        r.append(accept(.undo(tick: 32), [1, 2, 5], 9, .open, 32))
        r.append(reject(.commit(tick: 32), .staleTick, .none))
        r.append(accept(.commit(tick: 33), [1, 2, 5], 9, .solved, 33))
        r.append(reject(tn("p0", 1, 34), .levelEnded, .none))
        r.append(reject(.undo(tick: 34), .levelEnded, .none))
        r.append(reject(.redo(tick: 34), .levelEnded, .none))
        r.append(reject(.restart(tick: 34), .levelEnded, .none))
        r.append(reject(.commit(tick: 34), .levelEnded, .none))
        r.append(reject(tn("x", 0, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, a
    /// second prism on a one-prism level, a bad direction; prism 0 to −z, which loses beam 0 (accepted), the
    /// impossible commit and the level-ended refusals (ended before stale).
    static func twinScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tn("p1", 1, 0), .unknownPrism, .shakePrism))
        r.append(reject(tn("p0", 2, 0), .badDirection, .shakePrism))
        r.append(accept(tn("p0", -1, 0), [5], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [5], 1, .impossible, 1))
        r.append(reject(tn("p0", 1, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.redo(tick: 2), .levelEnded, .none))
        r.append(reject(.restart(tick: 3), .levelEnded, .none))
        r.append(reject(.commit(tick: 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 3: the pinned prism 1 and a third prism refused; prism 0
    /// up to −z with a failed commit (beam 0 lost), on to +x, then down to +z spending the budget, the budget
    /// refusal, an undo and a failed commit, a restart, the two steps up to +x, the solving commit and the
    /// level-ended refusals.
    static func loopScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(tn("p1", 1, 0), .pinnedPrism, .lockPrism))
        r.append(reject(tn("p2", -1, 0), .unknownPrism, .shakePrism))
        r.append(accept(tn("p0", 1, 0), [5], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [5], 1, ur([], [], [0]), 1))
        r.append(accept(tn("p0", 1, 2), [0], 2, .open, 2))
        r.append(accept(tn("p0", -1, 3), [5], 3, .open, 3))
        r.append(accept(tn("p0", -1, 4), [4], 4, .open, 4))
        r.append(accept(tn("p0", -1, 5), [3], 5, .open, 5))
        r.append(accept(tn("p0", -1, 6), [2], 6, .open, 6))
        r.append(accept(.commit(tick: 7), [2], 6, ur([], [], [0]), 7))
        r.append(reject(tn("p0", 1, 8), .budgetExhausted, .flashBudget))
        r.append(accept(.undo(tick: 8), [3], 5, .open, 8))
        r.append(accept(.commit(tick: 9), [3], 5, ur([], [], [0]), 9))
        r.append(accept(.restart(tick: 10), [4], 0, .open, 10))
        r.append(accept(tn("p0", 1, 11), [5], 1, .open, 11))
        r.append(accept(tn("p0", 1, 12), [0], 2, .open, 12))
        r.append(accept(.commit(tick: 13), [0], 2, .solved, 13))
        r.append(reject(tn("p0", 1, 14), .levelEnded, .none))
        r.append(reject(.commit(tick: 15), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (twinScript(), try Fixture.twin()), (loopScript(), try Fixture.loop())]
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
            case .state(let prisms, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(Self.prisms(play) == prisms, "\(label) action \(index)")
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
        #expect(small.budget == 10)
        #expect(small.turnablePrisms == [0, 1, 2])
        #expect(small.pinned == [3])
        #expect(small.prismCells.count == 4)
        #expect(!small.certifiedImpossible)
        let settings: [PhotonSetting] = [
            Self.smallStart, Self.fx(3, 0, 5), Self.fx(2, 0, 0), Self.fx(1, 2, 0), Self.fx(1, 3, 5), Self.smallSolution,
            Self.fx(2, 2, 5), Self.fx(2, 1, 5), Self.fx(2, 1, 1), Self.fx(3, 4, 0), Self.fx(3, 3, 0), Self.fx(3, 0, 1),
        ]
        let judgements: [PhotonJudgement] = [
            Self.startJudgement,
            .unripe(dark: [0], bruised: [], lost: [0]),
            Self.startJudgement,
            .unripe(dark: [1], bruised: [0], lost: []),
            .unripe(dark: [0], bruised: [1], lost: []),
            .solved,
            .unripe(dark: [0], bruised: [], lost: [0]),
            .unripe(dark: [0], bruised: [], lost: [0]),
            .unripe(dark: [0, 1], bruised: [], lost: [0, 1]),
            Self.startJudgement,
            Self.startJudgement,
            .unripe(dark: [0, 1], bruised: [], lost: [0, 1]),
        ]
        let ends0: [BeamEnd] = [
            .emitter, .emitter, .out, .fruit(0), .fruit(1), .fruit(0), .out, .out, .out, .emitter, .emitter, .emitter,
        ]
        let ends1: [BeamEnd] = [
            .fruit(0), .fruit(1), .fruit(0), .fruit(0), .fruit(1), .fruit(1), .fruit(1), .fruit(1), .emitter,
            .fruit(0), .fruit(0), .emitter,
        ]
        for index in 0..<settings.count {
            #expect(Field.judge(small, settings[index]) == judgements[index], "\(index)")
            #expect(Field.physicalJudge(small, settings[index]) == judgements[index], "\(index)")
            #expect(Field.trace(small, settings[index], emitter: 0).end == ends0[index], "\(index)")
            #expect(Field.trace(small, settings[index], emitter: 1).end == ends1[index], "\(index)")
        }
        let twin: Level = try Fixture.twin()
        #expect(twin.certifiedImpossible)
        #expect(twin.budget == 6)
        #expect(twin.turnablePrisms == [0])
        #expect(twin.startSetting == PhotonSetting(directions: [0]))
        #expect(Field.judge(twin, twin.startSetting) == .impossible)
        #expect(Field.physicalJudge(twin, twin.startSetting) == .unripe(dark: [], bruised: [0], lost: []))
        let lost: PhotonSetting = PhotonSetting(directions: [5])
        #expect(Field.judge(twin, lost) == .impossible)
        #expect(Field.physicalJudge(twin, lost) == .unripe(dark: [], bruised: [], lost: [0]))
        let loop: Level = try Fixture.loop()
        #expect(!loop.certifiedImpossible)
        #expect(loop.budget == 6)
        #expect(loop.turnablePrisms == [0])
        #expect(loop.pinned == [1])
        #expect(loop.startSetting == PhotonSetting(directions: [4, 4]))
        for direction in 1...5 {
            let setting: PhotonSetting = PhotonSetting(directions: [direction, 4])
            #expect(Field.judge(loop, setting) == .unripe(dark: [], bruised: [], lost: [0]), "\(direction)")
        }
        #expect(Field.judge(loop, PhotonSetting(directions: [0, 4])) == .solved)
        #expect(Field.trace(loop, PhotonSetting(directions: [1, 4]), emitter: 0).end == .loop)
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small()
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
        #expect(parts[0].0.count == 61)
        #expect(parts[1].0.count == 11)
        #expect(parts[2].0.count == 19)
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
        #expect(total == 91)
        #expect(total >= 40)
        #expect(rejections == 43)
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
        #expect(total == 91)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        Fixture.checkPin(digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1PrismWrapsAndReroutesItsBeamForOneMove() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        #expect(Field.readout(level, play.setting).prisms[2].direction == .plusX)
        let startPath: [GridPoint] = [Self.cell(1, 1, 1), Self.cell(2, 1, 1)]
        #expect(Field.trace(level, play.setting, emitter: 1).path == startPath)
        #expect(Field.trace(level, play.setting, emitter: 1).end == .fruit(0))
        // Prism 2 at +x turned −1: −z, beam 1 now runs down through prism 3 into fruit 1, one move.
        #expect(play.apply(Self.tn("p2", -1, 0)) == .success(.open))
        #expect(play.setting == Self.fx(3, 0, 5))
        #expect(play.moves == 1)
        #expect(Field.readout(level, play.setting).prisms[2].direction == .minusZ)
        let downPath: [GridPoint] = [Self.cell(1, 1, 1), Self.cell(1, 1, 0), Self.cell(0, 1, 0)]
        #expect(Field.trace(level, play.setting, emitter: 1).path == downPath)
        #expect(Field.trace(level, play.setting, emitter: 1).end == .fruit(1))
        // Prism 2 at −z turned +1: +x again across the wrap; beam 1 leaves prism 2 along +x, for a second move.
        #expect(LatticeAxis.minusZ.turned(by: 1) == .plusX)
        #expect(play.apply(Self.tn("p2", 1, 1)) == .success(.open))
        #expect(play.setting == Self.smallStart)
        #expect(play.moves == 2)
        #expect(Field.readout(level, play.setting).prisms[2].direction == .plusX)
        let back: [GridPoint] = Field.trace(level, play.setting, emitter: 1).path
        #expect(back == startPath)
        #expect(back.count == 2)
        if back.count == 2 {
            #expect(back[1].x == back[0].x + 1 && back[1].y == back[0].y && back[1].z == back[0].z)
        }
        // −x (3) turned −1 four times reaches −z (5) through +x (0); once more gives −y (4).
        var down: Play = Play(level: level)
        for tick in 0..<4 { #expect(down.apply(Self.tn("p0", -1, tick)) == .success(.open)) }
        #expect(down.setting == Self.fx(5, 0, 0))
        #expect(down.apply(Self.tn("p0", -1, 4)) == .success(.open))
        #expect(down.setting == Self.fx(4, 0, 0))
        #expect(down.moves == 5)
        // Every turn of the start (6 of them) changes exactly its prism by one step for one move.
        let ids: [String] = ["p0", "p0", "p1", "p1", "p2", "p2"]
        let directions: [Int] = [1, -1, 1, -1, 1, -1]
        let after: [PhotonSetting] = [
            Self.fx(4, 0, 0), Self.fx(2, 0, 0), Self.fx(3, 1, 0), Self.fx(3, 5, 0), Self.fx(3, 0, 1),
            Self.fx(3, 0, 5),
        ]
        #expect(Field.turns(level, level.startSetting).count == 6)
        for index in 0..<ids.count {
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.tn(ids[index], directions[index], 0))
            #expect(result == .success(.open), "\(ids[index]) \(directions[index])")
            #expect(one.setting == after[index], "\(ids[index]) \(directions[index])")
            #expect(one.moves == 1, "\(ids[index]) \(directions[index])")
        }
    }

    @Test func us2AS2PinnedPrismIsRefusedWithALockCue() throws {
        var play: Play = Play(level: try Fixture.small())
        _ = play.apply(Self.tn("p0", 1, 1))
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let directions: [Int] = [1, -1]
        for direction in directions {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn("p3", direction, 2))
            #expect(result == .failure(ActionRejected(reason: .pinnedPrism)), "p3 \(direction)")
            #expect(Self.rejection(result)?.cue == .lockPrism, "p3 \(direction)")
            #expect(play == before, "p3 \(direction)")
            #expect(play.fingerprint == beforePrint, "p3 \(direction)")
        }
        // Counterexample 3's pinned prism 1.
        var loop: Play = Play(level: try Fixture.loop())
        let loopBefore: Play = loop
        for direction in directions {
            let result: Result<Outcome, ActionRejected> = loop.apply(Self.tn("p1", direction, 0))
            #expect(result == .failure(ActionRejected(reason: .pinnedPrism)), "p1 \(direction)")
            #expect(Self.rejection(result)?.cue == .lockPrism, "p1 \(direction)")
            #expect(loop == loopBefore, "p1 \(direction)")
        }
    }

    @Test func us2AS3UnknownPrismsAndBadDirectionsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.small())
        let smallBefore: Play = small
        let ids: [String] = [
            "p4", "p5", "p8", "p12", "p02", "p00", "p-1", "p+1", "P2", "p 2", "p2 ", " p2", "p", "x", "", "p2p3", "2",
            "prism2", "q2", "p１",
        ]
        for id in ids {
            for direction in [1, 5] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(id, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .unknownPrism)), "\(id) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakePrism, "\(id) \(direction)")
                #expect(small == smallBefore, "\(id) \(direction)")
            }
        }
        // Directions other than +1 or −1 on a turnable prism and the pinned prism (direction first).
        let directions: [Int] = [0, 2, -2, 6, -6, Int.max, Int.min]
        for direction in directions {
            for prism in ["p0", "p3"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(prism, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .badDirection)), "\(prism) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakePrism, "\(prism) \(direction)")
                #expect(small == smallBefore, "\(prism) \(direction)")
            }
        }
        // A second prism on a one-prism level.
        var twin: Play = Play(level: try Fixture.twin())
        let twinBefore: Play = twin
        for prism in ["p1", "p2", "p01"] {
            let result: Result<Outcome, ActionRejected> = twin.apply(Self.tn(prism, -1, 0))
            #expect(result == .failure(ActionRejected(reason: .unknownPrism)), "\(prism)")
            #expect(Self.rejection(result)?.cue == .shakePrism, "\(prism)")
            #expect(twin == twinBefore, "\(prism)")
            #expect(twin.fingerprint == twinBefore.fingerprint, "\(prism)")
        }
    }

    @Test func us2AS4BudgetSpentRefusesEveryTurnAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 10)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...10 {
            #expect(play.apply(Self.tn("p1", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 10)
        #expect(play.setting == Self.fx(3, 4, 0))
        let before: Play = play
        // Every turn of a turnable prism is refused for the budget; prism, direction and pin are reported before it.
        let ids: [String] = ["p0", "p0", "p1", "p1", "p2", "p2", "p3", "p3", "p4", "x", "p0"]
        let directions: [Int] = [1, -1, 1, -1, 1, -1, 1, -1, 1, 1, 2]
        let reasons: [Reason] = [
            .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted,
            .budgetExhausted, .pinnedPrism, .pinnedPrism, .unknownPrism, .unknownPrism, .badDirection,
        ]
        for index in 0..<ids.count {
            let label: String = "\(ids[index]) \(directions[index])"
            let over: Result<Outcome, ActionRejected> = play.apply(Self.tn(ids[index], directions[index], 11))
            #expect(over == .failure(ActionRejected(reason: reasons[index])), "\(label)")
            #expect(Self.rejection(over)?.cue == Cue(reason: reasons[index]), "\(label)")
            #expect(play == before, "\(label)")
        }
        #expect(Cue(reason: .budgetExhausted) == .flashBudget)
        // Commit, undo, redo and restart still work.
        #expect(play.apply(.commit(tick: 11)) == .success(Self.ur([1], [0], [0])))
        #expect(play.apply(.undo(tick: 12)) == .success(.open))
        #expect(play.moves == 9)
        #expect(play.fingerprint == prints[9])
        #expect(play.setting == Self.fx(3, 3, 0))
        #expect(play.apply(.commit(tick: 13)) == .success(Self.ur([1], [0], [0])))
        #expect(play.apply(.redo(tick: 14)) == .success(.open))
        #expect(play.moves == 10)
        #expect(play.fingerprint == prints[10])
        #expect(play.apply(.restart(tick: 15)) == .success(.open))
        #expect(play.moves == 0)
        #expect(play.fingerprint == prints[0])
    }

    @Test func us4AS1ThreeUndosReachTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        let turns: [Action] = [Self.tn("p0", -1, 1), Self.tn("p1", 1, 2), Self.tn("p2", -1, 3)]
        var prints: [String] = []
        for action in turns {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting == Self.fx(2, 1, 5))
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
        #expect(play.moves == 5)
        #expect(play.apply(.commit(tick: 6)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.tn("p0", 1, 7), Self.tn("x", 9, 7), Self.tn("p3", 1, 7), .undo(tick: 7), .redo(tick: 7),
            .restart(tick: 7), .commit(tick: 7), .commit(tick: 2),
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
        _ = play.apply(Self.tn("p1", 1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.ur([1], [0], [0])))
        #expect(play.setting == Self.fx(2, 0, 0))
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
        #expect(play.apply(.commit(tick: 9)) == .success(Self.ur([1], [0], [0])))
        #expect(play.apply(Self.tn("p2", 1, 10)) == .success(.open))
        #expect(play.outcome == .open)
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small()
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
        #expect(once == .success(Self.ur([1], [0], [0])))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every turn costs exactly 1 move; the witness spends 5 of the 10 and solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.moves == spent, "\(action)")
        }
        #expect(play.moves == 5)
        #expect(play.setting == Self.smallSolution)
        #expect(play.apply(.commit(tick: 12)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.moves == 5)

        // A failed commit with the budget spent keeps play open (prism 2 up and down five times).
        var tight: Play = Play(level: level)
        for round in 0..<5 {
            _ = tight.apply(Self.tn("p2", 1, 2 * round))
            _ = tight.apply(Self.tn("p2", -1, 2 * round + 1))
        }
        #expect(tight.moves == 10)
        #expect(tight.setting == Self.smallStart)
        #expect(tight.apply(.commit(tick: 10)) == .success(Self.ur([1], [0], [0])))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.tn("p0", -1, 11)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 11)) == .success(Self.ur([1], [0], [0])))
        #expect(tight.apply(.undo(tick: 12)) == .success(.open))
        #expect(tight.moves == 9)
        #expect(tight.setting == Self.fx(3, 0, 1))
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.twin()
        #expect(level.certifiedImpossible)
        // At the start and after each allowed turn of the start.
        var starts: [Play] = [Play(level: level)]
        for turn in Field.turns(level, level.startSetting) {
            guard let id = Field.prismID(level, control: turn.control) else {
                Issue.record("turn \(turn) has no id")
                continue
            }
            var play: Play = Play(level: level)
            #expect(play.apply(Self.tn(id, turn.direction, 0)) == .success(.open), "\(turn)")
            starts.append(play)
        }
        #expect(starts.count == 3)
        var commits: Int = 0
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.outcome.canonicalText == "impossible")
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(Self.tn("p0", 1, 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(.commit(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 3)
    }

    @Test func turnThatLosesABeamIsAcceptedAndJudgedAtCommit() throws {
        let level: Level = try Fixture.small()
        // From the solution, prism 0 +1 (+y → +z) sends beam 0 out of the lattice: accepted, judged at commit.
        var play: Play = Play(level: level)
        for action in Self.witness(from: 0) { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.apply(Self.tn("p0", 1, 5)) == .success(.open))
        #expect(play.setting == Self.fx(2, 2, 5))
        #expect(Field.trace(level, play.setting, emitter: 0).end == .out)
        let lostEdge: PhotonJudgement = .unripe(dark: [0], bruised: [], lost: [0])
        #expect(Field.physicalJudge(level, play.setting) == lostEdge)
        #expect(play.apply(.commit(tick: 6)) == .success(.failedCommit(lostEdge)))
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit:unripe:0::0")
        #expect(play.apply(Self.tn("p0", -1, 7)) == .success(.open))
        #expect(play.apply(.commit(tick: 8)) == .success(.solved))
        #expect(play.moves == 7)
        // From the start, prism 2 +1 (+x → +y) sends beam 1 back into emitter 1: both beams lost, accepted.
        var both: Play = Play(level: level)
        #expect(both.apply(Self.tn("p2", 1, 0)) == .success(.open))
        #expect(Field.trace(level, both.setting, emitter: 1).end == .emitter)
        let lostBoth: PhotonJudgement = .unripe(dark: [0, 1], bruised: [], lost: [0, 1])
        #expect(both.apply(.commit(tick: 1)) == .success(.failedCommit(lostBoth)))
        #expect(both.outcome.canonicalText == "failedCommit:unripe:0,1::0,1")
        #expect(both.moves == 1)
        // Counterexample 3: prism 0 three steps down (−y → +y) catches beam 0 in a loop; each turn is accepted.
        var loop: Play = Play(level: try Fixture.loop())
        for tick in 0..<3 { #expect(loop.apply(Self.tn("p0", -1, tick)) == .success(.open)) }
        #expect(loop.setting == PhotonSetting(directions: [1, 4]))
        #expect(loop.moves == 3)
        #expect(Field.trace(loop.level, loop.setting, emitter: 0).end == .loop)
        #expect(loop.apply(.commit(tick: 3)) == .success(Self.ur([], [], [0])))
        #expect(loop.outcome.canonicalText == "failedCommit:unripe:::0")
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small()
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
        _ = play.apply(Self.tn("p1", 1, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tn("p2", -1, 5))
        let a3: String = play.fingerprint
        #expect(play.setting == Self.fx(2, 1, 5))
        #expect(play.apply(Self.tn("p3", 1, 6)) == .failure(ActionRejected(reason: .pinnedPrism)))
        #expect(play.fingerprint == a3)  // 3: a pinned turn changes nothing
        cases += 1
        #expect(play.apply(Self.tn("p1", 2, 6)) == .failure(ActionRejected(reason: .badDirection)))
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
        #expect(play.outcome == Self.ur([0], [], [0]))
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
        #expect(play.setting == Self.fx(1, 1, 5))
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
        let level: Level = try Fixture.small()
        let actions: [Action] = [
            Self.tn("p0", -1, 0), .commit(tick: 0), Self.tn("p1", 1, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tn("p2", 1, 0), .commit(tick: 0),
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
        #expect(first.setting == Self.fx(2, 1, 1))
        #expect(first.moves == 3)
        #expect(first.outcome == Self.ur([0, 1], [], [0, 1]))
        // Setting, moves and outcome each change the fingerprint.
        var play: Play = Play(level: level)
        var seen: Set<String> = [play.fingerprint]
        _ = play.apply(.commit(tick: 0))
        seen.insert(play.fingerprint)
        for action in Self.witness(from: 1) {
            _ = play.apply(action)
            seen.insert(play.fingerprint)
        }
        _ = play.apply(.commit(tick: 6))
        seen.insert(play.fingerprint)
        #expect(play.outcome == .solved)
        #expect(seen.count == 8)
        // The same setting with other moves has another fingerprint: p2 +1 then −1 returns to the start setting.
        var round: Play = Play(level: level)
        _ = round.apply(Self.tn("p2", 1, 0))
        _ = round.apply(Self.tn("p2", -1, 1))
        #expect(round.setting == level.startSetting)
        #expect(round.moves == 2)
        #expect(round.fingerprint != Play(level: level).fingerprint)
        // Another level has another fingerprint.
        let other: Play = Play(level: try Fixture.loop())
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .turn(let prism, let direction, _): .turn(prism: prism, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.ur([1], [0], [0]), Self.ur([1], [0], []), Self.ur([], [], [0]),
            Self.ur([0, 1], [], [0, 1]), Self.ur([], [0], []),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:unripe:1:0:0", "failedCommit:unripe:1:0:",
            "failedCommit:unripe:::0", "failedCommit:unripe:0,1::0,1", "failedCommit:unripe::0:",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func ticksCuesIdsAndCodable() throws {
        let actions: [Action] = [
            Self.tn("p2", 1, 3), Self.tn("x", 0, 4), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8),
        ]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownPrism, .badDirection, .pinnedPrism, .budgetExhausted, .nothingToUndo,
            .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakePrism, .shakePrism, .lockPrism, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The prism ids the play accepts are exactly the canonical ids of prisms 0 … 3.
        let level: Level = try Fixture.small()
        let names: [String] = ["p0", "p1", "p2", "p3"]
        let expected: [Reason?] = [nil, nil, nil, .pinnedPrism]
        for control in 0..<names.count {
            #expect(Field.prismID(level, control: control) == names[control], "control \(control)")
            #expect(Field.control(level, id: names[control]) == control, "control \(control)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(names[control], 1, 0))
            #expect(Self.rejection(result)?.reason == expected[control], "control \(control)")
        }
        #expect(Field.prismID(level, control: 4) == nil)
        #expect(Field.prismID(level, control: -1) == nil)
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
