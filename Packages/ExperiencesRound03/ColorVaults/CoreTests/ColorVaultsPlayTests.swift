// ColorVaultsPlayTests — feature R03-G16-01 T-R03G1601-012 (agent C) (FR-R03G1601-008, 009, 011; User Stories 2 and
// 4; SC-R03G1601-003, 005; spec §Replay, invalid actions, UI and limits and edge cases "dark gate", "non-increasing
// tick", "budget spent", "restart at the start" and "repeated commit"; contracts/color-vaults-core.md). The play of a
// Color Vaults level: a fixed script of 88 actions (62 on `r03-g16-fx-small`, 14 on counterexample 1 and 12 on
// counterexample 3) gives exactly the expected states and rejections — all 8 rejection reasons, each with the cue of
// spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged: `unknownGate` for
// `g0`, `g7`, `g02`, `x` and `g9` on the fixture and `g5`, `g0` on a five-chamber level; `badDirection` for 0, 2, −2
// and 3; `pinnedGate` for `g1`, `g5` and `g6` on the fixture and `g1`, `g2`, `g4` on counterexample 1;
// `budgetExhausted`; `levelEnded` for a turn, undo, redo, restart and commit after `solved` and after `impossible`;
// `staleTick` for an equal tick, a lower tick and a negative first tick; `nothingToUndo`; `nothingToRedo` — and the
// validation order (ended, stale, gate, direction, pin, budget); US2 AS1–AS4 and US4 AS1–AS2 exactly as written; the
// commit outcomes (solved after the 5-step witness g2 −1 twice, g3 −1 three times; a failed commit that leaves the
// setting, the moves and the undo and redo lists unchanged and play open; a commit with the budget spent; a repeated
// commit with the same judgement; `impossible` on a `certifiedImpossible` level); a turn that causes a clash or
// darkens a target is accepted and judged at commit only (FR-R03G1601-008); a turn of a dark chamber's gate is accepted
// and costs a move (clarification 5); a turn costs 1 move, the other actions none; undo, redo and restart restore
// exact fingerprints (18 cases); the same accepted actions on different ticks give the same fingerprints. The SHA-256
// of the script's fingerprints, each followed by LF, is pinned (FR-R03G1601-011): "RECORD" until two host runs agree;
// the fixture file's `checkPin` then prints the value and records an issue; the lead pins the value after two host
// runs agree.
//
// ASSUMPTIONS for the lead (agent B writes the fixtures, the level and the field in parallel; names per the brief and
// contracts/color-vaults-core.md, read only through `VaultPlayFixture` below and the field calls):
// - `VaultFixtures.fxSmall()`, `.cxClash()`, `.cxNest()` throw `ColorVaultsError`; `VaultFixtures.checkPin(_:_:_:)`
//   takes (label, actual, pinned).
// - `VaultSetting(shifts:)` builds a setting; `ColorVaultsField.control(_:id:)` returns k for the canonical `g<k>` of
//   every chamber 1 … n − 1, pinned gates included (a pinned gate is `pinnedGate`, not `unknownGate`), and nil for any
//   other text; `gateID(_:control:)` inverts it and is nil for control 0 and controls past the last chamber.
// - `ColorVaultsField.hues` returns `[HueStep]` (compared through `rawValue`), `lit` returns `[Bool]`.
//
// Fixture levels; every state and judgement below was checked by agent C's independent Python play model on top of
// the lead's model.py (2026-12-23). Settings list every chamber's shift; the script lists the turnable gates' shifts.
// - `r03-g16-fx-small`: 7 chambers, source hue 9, budget 10; shifts 0 9 5 11 8 11 1, gates 1, 5, 6 pinned (turnable
//   2, 3, 4); start hues 9 6 2 5 1 4 6 with chamber 6 dark, `unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])`;
//   the only solution gates 2, 3, 4 = 3, 8, 8 (hues 9 6 0 2 10 1 3, chamber 5 dark).
// - counterexample 1 `r03-g16-cx-clash`: 5 chambers, gate 3 turnable at shift 1, gates 1, 2, 4 pinned, budget 6,
//   certified impossible; shift 0 clashes 0–3.
// - counterexample 3 `r03-g16-cx-nest`: 5 chambers, gate 2 turnable at shift 6 (chambers 2 and 3 dark), gates 1, 3, 4
//   pinned, budget 6; shift 1 solves (5 steps down).
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

/// The fixture levels of the play tests (file header); the only place that names agent B's fixture API.
private enum VaultPlayFixture {
    typealias Level = ColorVaultsLevel

    /// `r03-g16-fx-small` (agent B's shared fixture).
    static func small() throws -> Level {
        try VaultFixtures.fxSmall()
    }

    /// Counterexample 1, certified impossible (agent B's shared fixture).
    static func clash() throws -> Level {
        try VaultFixtures.cxClash()
    }

    /// Counterexample 3, one turn moves the nest (agent B's shared fixture).
    static func nest() throws -> Level {
        try VaultFixtures.cxNest()
    }

    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ actual: String, _ pinned: String) {
        VaultFixtures.checkPin("play", actual, pinned)
    }
}

@Suite struct ColorVaultsPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1601-012, FR-R03G1601-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "48a7398d6226f59bb8340e766fb46127e53845dca3429c3c58b62d4a89a52717"

    typealias Action = ColorVaultsAction
    typealias Play = ColorVaultsPlay
    typealias Outcome = ColorVaultsPlay.Outcome
    typealias Level = ColorVaultsLevel
    typealias Field = ColorVaultsField
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = VaultPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the turnable gates' shifts (in gate order), moves, outcome and last tick.
        case state(gates: [Int], moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A turn of the gate `gate` by `direction` on `tick`.
    static func tn(_ gate: String, _ direction: Int, _ tick: Int) -> Action {
        .turn(gate: gate, direction: direction, tick: tick)
    }

    /// The failed-commit outcome of an unmatched vault with these astray, leaking and clashing chambers.
    static func um(_ astray: [Int], _ leaks: [Int], _ clashes: [[Int]]) -> Outcome {
        .failedCommit(.unmatched(astray: astray, leaks: leaks, clashes: clashes))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ gates: [Int], _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(gates: gates, moves: moves, outcome: outcome, tick: tick))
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

    /// The shifts of the turnable gates of `play`'s level, in gate order.
    static func gates(_ play: Play) -> [Int] {
        var result: [Int] = []
        for gate in play.level.turnableGates { result.append(play.setting.shifts[gate]) }
        return result
    }

    /// The fx-small setting with gates 2, 3 and 4 at `g2`, `g3` and `g4` (the pinned gates at 9, 11 and 1).
    static func fx(_ g2: Int, _ g3: Int, _ g4: Int) -> VaultSetting {
        VaultSetting(shifts: [0, 9, g2, g3, g4, 11, 1])
    }

    /// The hues of `setting` on `level` as integers 0 … 11.
    static func hueValues(_ level: Level, _ setting: VaultSetting) -> [Int] {
        var result: [Int] = []
        for hue in Field.hues(level, setting) { result.append(hue.rawValue) }
        return result
    }

    /// The start of fx-small.
    static let smallStart: VaultSetting = fx(5, 11, 8)
    /// The only solution of fx-small.
    static let smallSolution: VaultSetting = fx(3, 8, 8)
    /// The judgement of fx-small's start.
    static let startJudgement: VaultJudgement = .unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])

    /// The fx-small witness (g2 −1 twice, g3 −1 three times) on ticks `from` … `from + 4`.
    static func witness(from tick: Int) -> [Action] {
        [tn("g2", -1, tick), tn("g2", -1, tick + 1), tn("g3", -1, tick + 2), tn("g3", -1, tick + 3),
         tn("g3", -1, tick + 4)]
    }

    /// The fixed script on fx-small (budget 10). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown gates (the outer vault, a chamber past the last, a leading zero,
    /// other text); bad directions (0, 2, −2); pinned gates; direction before pin; gate before direction; stale before
    /// gate; gate 3 +1 wrapping 11 → 0 (a clash 1–3, accepted) and back; a failed commit; two undos and a redo; redo
    /// cleared by a new turn; the witness with a failed commit one step short; a turn that leaves chamber 4 astray and
    /// its failed commit; turns that spend the budget one step off the solution; the budget, then pin, direction and
    /// gate before the budget; a failed commit with the budget spent, repeated; undo, redo and nothing to redo; an
    /// undone restart, a restart at the start, redo cleared by a restart, the restart undone; a stale tick; the solving
    /// commit and the level-ended refusals of every action kind (ended before stale and gate).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), [5, 11, 8], 0, um([2, 3, 4, 6], [5], []), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tn("g0", 1, 1), .unknownGate, .shakeGate))
        r.append(reject(tn("g7", 1, 1), .unknownGate, .shakeGate))
        r.append(reject(tn("g02", 1, 1), .unknownGate, .shakeGate))
        r.append(reject(tn("x", 1, 1), .unknownGate, .shakeGate))
        r.append(reject(tn("g2", 0, 1), .badDirection, .shakeGate))
        r.append(reject(tn("g2", 2, 1), .badDirection, .shakeGate))
        r.append(reject(tn("g2", -2, 1), .badDirection, .shakeGate))
        r.append(reject(tn("g1", 1, 1), .pinnedGate, .lockGate))
        r.append(reject(tn("g5", -1, 1), .pinnedGate, .lockGate))
        r.append(reject(tn("g6", 1, 1), .pinnedGate, .lockGate))
        r.append(reject(tn("g1", 0, 1), .badDirection, .shakeGate))
        r.append(reject(tn("g7", 5, 1), .unknownGate, .shakeGate))
        r.append(reject(tn("x", 1, 0), .staleTick, .none))
        r.append(accept(tn("g3", 1, 1), [5, 0, 8], 1, .open, 1))
        r.append(accept(tn("g3", -1, 2), [5, 11, 8], 2, .open, 2))
        r.append(accept(tn("g2", -1, 3), [4, 11, 8], 3, .open, 3))
        r.append(accept(.commit(tick: 4), [4, 11, 8], 3, um([2, 3, 4, 6], [5], []), 4))
        r.append(accept(.undo(tick: 5), [5, 11, 8], 2, .open, 5))
        r.append(accept(.undo(tick: 6), [5, 0, 8], 1, .open, 6))
        r.append(accept(.redo(tick: 7), [5, 11, 8], 2, .open, 7))
        r.append(accept(tn("g4", 1, 8), [5, 11, 9], 3, .open, 8))
        r.append(reject(.redo(tick: 9), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 9), [5, 11, 8], 2, .open, 9))
        r.append(accept(tn("g2", -1, 10), [4, 11, 8], 3, .open, 10))
        r.append(accept(tn("g2", -1, 11), [3, 11, 8], 4, .open, 11))
        r.append(accept(tn("g3", -1, 12), [3, 10, 8], 5, .open, 12))
        r.append(accept(tn("g3", -1, 13), [3, 9, 8], 6, .open, 13))
        r.append(accept(.commit(tick: 14), [3, 9, 8], 6, um([3, 4, 6], [], []), 14))
        r.append(accept(tn("g3", -1, 15), [3, 8, 8], 7, .open, 15))
        r.append(accept(tn("g4", 1, 16), [3, 8, 9], 8, .open, 16))
        r.append(accept(.commit(tick: 17), [3, 8, 9], 8, um([4], [], []), 17))
        r.append(accept(tn("g4", -1, 18), [3, 8, 8], 9, .open, 18))
        r.append(accept(tn("g2", 1, 19), [4, 8, 8], 10, .open, 19))
        r.append(reject(tn("g2", -1, 20), .budgetExhausted, .flashBudget))
        r.append(reject(tn("g5", 1, 20), .pinnedGate, .lockGate))
        r.append(reject(tn("g2", 3, 20), .badDirection, .shakeGate))
        r.append(reject(tn("g9", 1, 20), .unknownGate, .shakeGate))
        r.append(accept(.commit(tick: 20), [4, 8, 8], 10, um([2], [], []), 20))
        r.append(accept(.commit(tick: 21), [4, 8, 8], 10, um([2], [], []), 21))
        r.append(accept(.undo(tick: 22), [3, 8, 8], 9, .open, 22))
        r.append(accept(.redo(tick: 23), [4, 8, 8], 10, .open, 23))
        r.append(reject(.redo(tick: 24), .nothingToRedo, .none))
        r.append(accept(.restart(tick: 25), [5, 11, 8], 0, .open, 25))
        r.append(accept(.undo(tick: 26), [4, 8, 8], 10, .open, 26))
        r.append(accept(.redo(tick: 27), [5, 11, 8], 0, .open, 27))
        r.append(accept(.restart(tick: 28), [5, 11, 8], 0, .open, 28))
        r.append(reject(.redo(tick: 29), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 30), [5, 11, 8], 0, .open, 30))
        r.append(accept(.undo(tick: 31), [4, 8, 8], 10, .open, 31))
        r.append(accept(.undo(tick: 32), [3, 8, 8], 9, .open, 32))
        r.append(reject(.commit(tick: 32), .staleTick, .none))
        r.append(accept(.commit(tick: 33), [3, 8, 8], 9, .solved, 33))
        r.append(reject(tn("g2", 1, 34), .levelEnded, .none))
        r.append(reject(.undo(tick: 34), .levelEnded, .none))
        r.append(reject(.redo(tick: 34), .levelEnded, .none))
        r.append(reject(.restart(tick: 34), .levelEnded, .none))
        r.append(reject(.commit(tick: 34), .levelEnded, .none))
        r.append(reject(tn("x", 0, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, the
    /// pinned gates, a fifth gate and the outer vault on a five-chamber level; gate 3 to shift 0, which clashes 0–3
    /// (accepted), the impossible commit and the level-ended refusals (ended before stale).
    static func clashScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tn("g1", 1, 0), .pinnedGate, .lockGate))
        r.append(reject(tn("g2", -1, 0), .pinnedGate, .lockGate))
        r.append(reject(tn("g4", 1, 0), .pinnedGate, .lockGate))
        r.append(reject(tn("g5", 1, 0), .unknownGate, .shakeGate))
        r.append(reject(tn("g0", -1, 0), .unknownGate, .shakeGate))
        r.append(accept(tn("g3", -1, 0), [0], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [0], 1, .impossible, 1))
        r.append(reject(tn("g3", 1, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.redo(tick: 2), .levelEnded, .none))
        r.append(reject(.restart(tick: 3), .levelEnded, .none))
        r.append(reject(.commit(tick: 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 3: gate 2 of the dark chamber 2 down from 6 with a failed
    /// commit on the way, five steps to the solution and one more up, the budget, the undo, the solving commit and the
    /// level-ended refusals.
    static func nestScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(accept(tn("g2", -1, 0), [5], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [5], 1, um([2, 3], [], []), 1))
        r.append(accept(tn("g2", -1, 2), [4], 2, .open, 2))
        r.append(accept(tn("g2", -1, 3), [3], 3, .open, 3))
        r.append(accept(tn("g2", -1, 4), [2], 4, .open, 4))
        r.append(accept(tn("g2", -1, 5), [1], 5, .open, 5))
        r.append(accept(tn("g2", 1, 6), [2], 6, .open, 6))
        r.append(reject(tn("g2", -1, 7), .budgetExhausted, .flashBudget))
        r.append(accept(.undo(tick: 7), [1], 5, .open, 7))
        r.append(accept(.commit(tick: 8), [1], 5, .solved, 8))
        r.append(reject(tn("g2", 1, 9), .levelEnded, .none))
        r.append(reject(.commit(tick: 10), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (clashScript(), try Fixture.clash()), (nestScript(), try Fixture.nest())]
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
            case .state(let gates, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(Self.gates(play) == gates, "\(label) action \(index)")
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
        #expect(small.turnableGates == [2, 3, 4])
        #expect(small.chamberCount == 7)
        #expect(!small.certifiedImpossible)
        let settings: [VaultSetting] = [
            Self.smallStart, Self.fx(5, 0, 8), Self.fx(4, 11, 8), Self.fx(5, 11, 9), Self.fx(3, 11, 8),
            Self.fx(3, 10, 8), Self.fx(3, 9, 8), Self.smallSolution, Self.fx(3, 8, 9), Self.fx(4, 8, 8),
        ]
        let judgements: [VaultJudgement] = [
            Self.startJudgement,
            .unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [[1, 3]]),
            Self.startJudgement,
            Self.startJudgement,
            .unmatched(astray: [3, 4, 6], leaks: [5], clashes: []),
            .unmatched(astray: [3, 4, 6], leaks: [5], clashes: []),
            .unmatched(astray: [3, 4, 6], leaks: [], clashes: []),
            .solved,
            .unmatched(astray: [4], leaks: [], clashes: []),
            .unmatched(astray: [2], leaks: [], clashes: []),
        ]
        let hues: [[Int]] = [
            [9, 6, 2, 5, 1, 4, 6], [9, 6, 2, 6, 2, 5, 7], [9, 6, 1, 5, 1, 4, 6], [9, 6, 2, 5, 2, 4, 6],
            [9, 6, 0, 5, 1, 4, 6], [9, 6, 0, 4, 0, 3, 5], [9, 6, 0, 3, 11, 2, 4], [9, 6, 0, 2, 10, 1, 3],
            [9, 6, 0, 2, 11, 1, 3], [9, 6, 1, 2, 10, 1, 3],
        ]
        let darkAt: [[Int]] = [[6], [6], [6], [6], [6], [6], [5, 6], [5], [5], [5]]
        for index in 0..<settings.count {
            #expect(Field.judge(small, settings[index]) == judgements[index], "\(index)")
            #expect(Field.physicalJudge(small, settings[index]) == judgements[index], "\(index)")
            #expect(Self.hueValues(small, settings[index]) == hues[index], "\(index)")
            let lit: [Bool] = Field.lit(small, settings[index])
            var dark: [Int] = []
            for chamber in 0..<lit.count where !lit[chamber] { dark.append(chamber) }
            #expect(dark == darkAt[index], "\(index)")
        }
        let clash: Level = try Fixture.clash()
        #expect(clash.certifiedImpossible)
        #expect(clash.budget == 6)
        #expect(clash.turnableGates == [3])
        #expect(clash.startSetting == VaultSetting(shifts: [0, 11, 6, 1, 7]))
        #expect(Field.judge(clash, clash.startSetting) == .impossible)
        #expect(Field.physicalJudge(clash, clash.startSetting) == .unmatched(astray: [3], leaks: [], clashes: []))
        let echo: VaultSetting = VaultSetting(shifts: [0, 11, 6, 0, 7])
        #expect(Field.judge(clash, echo) == .impossible)
        #expect(Field.physicalJudge(clash, echo) == .unmatched(astray: [], leaks: [], clashes: [[0, 3]]))
        let nest: Level = try Fixture.nest()
        #expect(!nest.certifiedImpossible)
        #expect(nest.budget == 6)
        #expect(nest.turnableGates == [2])
        #expect(nest.startSetting == VaultSetting(shifts: [0, 7, 6, 1, 4]))
        #expect(Field.judge(nest, nest.startSetting) == .unmatched(astray: [2, 3], leaks: [], clashes: []))
        #expect(Field.lit(nest, nest.startSetting) == [true, true, false, false, false])
        #expect(Field.judge(nest, VaultSetting(shifts: [0, 7, 5, 1, 4]))
                == .unmatched(astray: [2, 3], leaks: [], clashes: []))
        #expect(Field.judge(nest, VaultSetting(shifts: [0, 7, 1, 1, 4])) == .solved)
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
        #expect(parts[0].0.count == 62)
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
        #expect(total == 88)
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
        #expect(total == 88)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        Fixture.checkPin(digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1GateWrapsAndMovesItsNestForOneMove() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        let start: [Int] = Self.hueValues(level, play.setting)
        #expect(start == [9, 6, 2, 5, 1, 4, 6])
        // Gate 3 at shift 11 turned +1: shift 0, chambers 3, 4, 5 and 6 one hue step on, one move.
        #expect(play.apply(Self.tn("g3", 1, 0)) == .success(.open))
        #expect(play.setting == Self.fx(5, 0, 8))
        #expect(play.moves == 1)
        let turned: [Int] = Self.hueValues(level, play.setting)
        #expect(turned == [9, 6, 2, 6, 2, 5, 7])
        for chamber in 0..<7 {
            let step: Int = chamber >= 3 ? 1 : 0
            #expect(turned[chamber] == (start[chamber] + step) % 12, "chamber \(chamber)")
        }
        // Turned −1: all of them back, for a second move.
        #expect(play.apply(Self.tn("g3", -1, 1)) == .success(.open))
        #expect(play.setting == Self.smallStart)
        #expect(Self.hueValues(level, play.setting) == start)
        #expect(play.moves == 2)
        // A shift 0 turned −1 gives 11: gate 2 down six steps from 5.
        var down: Play = Play(level: level)
        for tick in 0..<5 { #expect(down.apply(Self.tn("g2", -1, tick)) == .success(.open)) }
        #expect(down.setting == Self.fx(0, 11, 8))
        #expect(down.apply(Self.tn("g2", -1, 5)) == .success(.open))
        #expect(down.setting == Self.fx(11, 11, 8))
        #expect(down.moves == 6)
        // Every turn of the start (6 of them) changes exactly its gate by one step for one move.
        let ids: [String] = ["g2", "g2", "g3", "g3", "g4", "g4"]
        let directions: [Int] = [1, -1, 1, -1, 1, -1]
        let after: [VaultSetting] = [
            Self.fx(6, 11, 8), Self.fx(4, 11, 8), Self.fx(5, 0, 8), Self.fx(5, 10, 8), Self.fx(5, 11, 9),
            Self.fx(5, 11, 7),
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

    @Test func us2AS2PinnedGateIsRefusedWithALockCue() throws {
        var play: Play = Play(level: try Fixture.small())
        _ = play.apply(Self.tn("g4", 1, 1))
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let pinned: [String] = ["g1", "g5", "g6"]
        let directions: [Int] = [1, -1]
        for gate in pinned {
            for direction in directions {
                let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(gate, direction, 2))
                #expect(result == .failure(ActionRejected(reason: .pinnedGate)), "\(gate) \(direction)")
                #expect(Self.rejection(result)?.cue == .lockGate, "\(gate) \(direction)")
                #expect(play == before, "\(gate) \(direction)")
                #expect(play.fingerprint == beforePrint, "\(gate) \(direction)")
            }
        }
    }

    @Test func us2AS3UnknownGatesAndBadDirectionsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.small())
        let smallBefore: Play = small
        let ids: [String] = [
            "g0", "g7", "g8", "g12", "g02", "g00", "g-1", "g+2", "G2", "g 2", "g2 ", " g2", "g", "x", "", "g2g3", "2",
            "gate2", "h2", "g１",
        ]
        for id in ids {
            for direction in [1, 5] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(id, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .unknownGate)), "\(id) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakeGate, "\(id) \(direction)")
                #expect(small == smallBefore, "\(id) \(direction)")
            }
        }
        // Directions other than +1 or −1 on a turnable gate and a pinned gate (direction first).
        let directions: [Int] = [0, 2, -2, 12, -12, Int.max, Int.min]
        for direction in directions {
            for gate in ["g2", "g1"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(gate, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .badDirection)), "\(gate) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakeGate, "\(gate) \(direction)")
                #expect(small == smallBefore, "\(gate) \(direction)")
            }
        }
        // A sixth chamber's gate and the outer vault on a five-chamber level.
        var clash: Play = Play(level: try Fixture.clash())
        let clashBefore: Play = clash
        for gate in ["g5", "g6", "g0"] {
            let result: Result<Outcome, ActionRejected> = clash.apply(Self.tn(gate, -1, 0))
            #expect(result == .failure(ActionRejected(reason: .unknownGate)), "\(gate)")
            #expect(Self.rejection(result)?.cue == .shakeGate, "\(gate)")
            #expect(clash == clashBefore, "\(gate)")
            #expect(clash.fingerprint == clashBefore.fingerprint, "\(gate)")
        }
    }

    @Test func us2AS4BudgetSpentRefusesEveryTurnAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 10)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...10 {
            #expect(play.apply(Self.tn("g2", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 10)
        #expect(play.setting == Self.fx(3, 11, 8))
        let before: Play = play
        // Every turn of a turnable gate is refused for the budget; gate, direction and pin are reported before it.
        let ids: [String] = ["g2", "g2", "g3", "g3", "g4", "g4", "g1", "g6", "g7", "g0", "g2"]
        let directions: [Int] = [1, -1, 1, -1, 1, -1, 1, -1, 1, 1, 2]
        let reasons: [Reason] = [
            .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted, .budgetExhausted,
            .budgetExhausted, .pinnedGate, .pinnedGate, .unknownGate, .unknownGate, .badDirection,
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
        #expect(play.apply(.commit(tick: 11)) == .success(Self.um([3, 4, 6], [5], [])))
        #expect(play.apply(.undo(tick: 12)) == .success(.open))
        #expect(play.moves == 9)
        #expect(play.fingerprint == prints[9])
        #expect(play.setting == Self.fx(2, 11, 8))
        #expect(play.apply(.commit(tick: 13)) == .success(Self.um([2, 3, 4, 6], [5], [])))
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
        let turns: [Action] = [Self.tn("g2", -1, 1), Self.tn("g3", -1, 2), Self.tn("g4", 1, 3)]
        var prints: [String] = []
        for action in turns {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting == Self.fx(4, 10, 9))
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
            Self.tn("g2", 1, 7), Self.tn("x", 9, 7), Self.tn("g1", 1, 7), .undo(tick: 7), .redo(tick: 7),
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
        _ = play.apply(Self.tn("g2", -1, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.tn("g3", -1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.um([2, 3, 4, 6], [5], [])))
        #expect(play.setting == Self.fx(4, 11, 8))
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
        #expect(play.apply(.commit(tick: 9)) == .success(Self.um([2, 3, 4, 6], [5], [])))
        #expect(play.apply(Self.tn("g4", 1, 10)) == .success(.open))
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
        #expect(once == .success(Self.um([2, 3, 4, 6], [5], [])))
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

        // A failed commit with the budget spent keeps play open (gate 4 up and down five times).
        var tight: Play = Play(level: level)
        for round in 0..<5 {
            _ = tight.apply(Self.tn("g4", 1, 2 * round))
            _ = tight.apply(Self.tn("g4", -1, 2 * round + 1))
        }
        #expect(tight.moves == 10)
        #expect(tight.setting == Self.smallStart)
        #expect(tight.apply(.commit(tick: 10)) == .success(Self.um([2, 3, 4, 6], [5], [])))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.tn("g2", -1, 11)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 11)) == .success(Self.um([2, 3, 4, 6], [5], [])))
        #expect(tight.apply(.undo(tick: 12)) == .success(.open))
        #expect(tight.moves == 9)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.clash()
        #expect(level.certifiedImpossible)
        // At the start and after each allowed turn of the start.
        var starts: [Play] = [Play(level: level)]
        for turn in Field.turns(level, level.startSetting) {
            guard let id = Field.gateID(level, control: turn.control) else {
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
            #expect(play.apply(Self.tn("g3", 1, 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(.commit(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 3)
    }

    @Test func turnThatClashesOrDarkensIsAcceptedAndJudgedAtCommit() throws {
        let level: Level = try Fixture.small()
        // From the start, gate 3 +1 gives chambers 1 and 3 hue 6 (both lit): a clash, accepted, judged at commit.
        var play: Play = Play(level: level)
        #expect(play.apply(Self.tn("g3", 1, 0)) == .success(.open))
        let clashed: VaultJudgement = .unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [[1, 3]])
        #expect(Field.physicalJudge(level, play.setting) == clashed)
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(clashed)))
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit:unmatched:2,3,4,6:5:1-3")
        // From the solution, gate 3 +1 moves chamber 6 to hue 4 on its filter's arc 4 … 7: the target goes dark.
        var dark: Play = Play(level: level)
        for action in Self.witness(from: 0) { #expect(dark.apply(action) == .success(.open), "\(action)") }
        #expect(Field.lit(level, dark.setting)[6])
        #expect(dark.apply(Self.tn("g3", 1, 5)) == .success(.open))
        #expect(dark.setting == Self.fx(3, 9, 8))
        #expect(!Field.lit(level, dark.setting)[6])
        let darkened: VaultJudgement = .unmatched(astray: [3, 4, 6], leaks: [], clashes: [])
        #expect(dark.apply(.commit(tick: 6)) == .success(.failedCommit(darkened)))
        #expect(dark.outcome.canonicalText == "failedCommit:unmatched:3,4,6::")
        #expect(dark.apply(Self.tn("g3", -1, 7)) == .success(.open))
        #expect(dark.apply(.commit(tick: 8)) == .success(.solved))
        #expect(dark.moves == 7)
        // Counterexample 1: shift 0 echoes the outer vault's hue 4; the turn is accepted for one move.
        var clash: Play = Play(level: try Fixture.clash())
        #expect(clash.apply(Self.tn("g3", -1, 0)) == .success(.open))
        #expect(Field.physicalJudge(clash.level, clash.setting) == .unmatched(astray: [], leaks: [], clashes: [[0, 3]]))
        #expect(clash.moves == 1)
    }

    @Test func darkChamberGateTurnIsAcceptedAndCostsAMove() throws {
        let level: Level = try Fixture.nest()
        // Chamber 2 is dark at the start (hue 3 on its arc 3 … 6); turning its gate is accepted and costs a move.
        var up: Play = Play(level: level)
        #expect(!Field.lit(level, up.setting)[2])
        #expect(up.apply(Self.tn("g2", 1, 0)) == .success(.open))
        #expect(up.setting == VaultSetting(shifts: [0, 7, 7, 1, 4]))
        #expect(up.moves == 1)
        #expect(Self.hueValues(level, up.setting) == [2, 9, 4, 5, 1])
        #expect(Field.lit(level, up.setting) == [true, true, false, false, false])
        // Three more steps up light chambers 2 and 3 (hues 7 and 8).
        for tick in 1...3 { #expect(up.apply(Self.tn("g2", 1, tick)) == .success(.open)) }
        #expect(up.moves == 4)
        #expect(Self.hueValues(level, up.setting) == [2, 9, 7, 8, 1])
        #expect(Field.lit(level, up.setting) == [true, true, true, true, false])
        // Down from the dark start: the first step lights chamber 2; five steps solve (hues 10 and 11).
        var down: Play = Play(level: level)
        #expect(down.apply(Self.tn("g2", -1, 0)) == .success(.open))
        #expect(down.moves == 1)
        #expect(Field.lit(level, down.setting) == [true, true, true, false, false])
        for tick in 1...4 { #expect(down.apply(Self.tn("g2", -1, tick)) == .success(.open)) }
        #expect(Self.hueValues(level, down.setting) == [2, 9, 10, 11, 1])
        #expect(down.apply(.commit(tick: 5)) == .success(.solved))
        #expect(down.moves == 5)
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.tn("g2", -1, 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a turn
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the turn
        cases += 1
        _ = play.apply(Self.tn("g3", 1, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tn("g4", -1, 5))
        let a3: String = play.fingerprint
        #expect(play.setting == Self.fx(4, 0, 7))
        #expect(play.apply(Self.tn("g5", 1, 6)) == .failure(ActionRejected(reason: .pinnedGate)))
        #expect(play.fingerprint == a3)  // 3: a pinned turn changes nothing
        cases += 1
        #expect(play.apply(Self.tn("g3", 2, 6)) == .failure(ActionRejected(reason: .badDirection)))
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
        #expect(play.outcome == Self.um([2, 3, 4, 6], [5], [[1, 3]]))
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
        _ = play.apply(Self.tn("g2", -1, 20))
        #expect(play.setting == Self.fx(3, 0, 7))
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
            Self.tn("g2", -1, 0), .commit(tick: 0), Self.tn("g3", -1, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tn("g4", 1, 0), .commit(tick: 0),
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
        #expect(first.setting == Self.fx(4, 10, 9))
        #expect(first.moves == 3)
        #expect(first.outcome == Self.um([2, 3, 4, 6], [5], []))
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
        // The same setting with other moves has another fingerprint: g4 +1 then −1 returns to the start setting.
        var round: Play = Play(level: level)
        _ = round.apply(Self.tn("g4", 1, 0))
        _ = round.apply(Self.tn("g4", -1, 1))
        #expect(round.setting == level.startSetting)
        #expect(round.moves == 2)
        #expect(round.fingerprint != Play(level: level).fingerprint)
        // Another level has another fingerprint.
        let other: Play = Play(level: try Fixture.nest())
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .turn(let gate, let direction, _): .turn(gate: gate, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.um([2, 3, 4, 6], [5], []), Self.um([2, 3, 4, 6], [5], [[1, 3]]),
            Self.um([], [], [[0, 3]]), Self.um([4], [], []), Self.um([], [1, 4], [[0, 1], [2, 5]]),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:unmatched:2,3,4,6:5:",
            "failedCommit:unmatched:2,3,4,6:5:1-3", "failedCommit:unmatched:::0-3", "failedCommit:unmatched:4::",
            "failedCommit:unmatched::1,4:0-1,2-5",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func ticksCuesIdsAndCodable() throws {
        let actions: [Action] = [
            Self.tn("g2", 1, 3), Self.tn("x", 0, 4), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8),
        ]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownGate, .badDirection, .pinnedGate, .budgetExhausted, .nothingToUndo,
            .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeGate, .shakeGate, .lockGate, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The gate ids the play accepts are exactly the canonical ids of chambers 1 … 6.
        let level: Level = try Fixture.small()
        let names: [String] = ["g1", "g2", "g3", "g4", "g5", "g6"]
        let expected: [Reason?] = [.pinnedGate, nil, nil, nil, .pinnedGate, .pinnedGate]
        for index in 0..<names.count {
            let control: Int = index + 1
            #expect(Field.gateID(level, control: control) == names[index], "control \(control)")
            #expect(Field.control(level, id: names[index]) == control, "control \(control)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(names[index], 1, 0))
            #expect(Self.rejection(result)?.reason == expected[index], "control \(control)")
        }
        #expect(Field.gateID(level, control: 0) == nil)
        #expect(Field.gateID(level, control: 7) == nil)
        #expect(Field.gateID(level, control: -1) == nil)
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
