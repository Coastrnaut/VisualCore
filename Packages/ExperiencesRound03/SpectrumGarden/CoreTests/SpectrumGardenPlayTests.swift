// SpectrumGardenPlayTests — feature R03-G13-01 T-R03G1301-012 (agent C) (FR-R03G1301-008, 009, 011; User Stories 2
// and 4; spec §Replay, invalid actions, UI and limits and edge cases "non-increasing tick", "budget spent", "restart
// at the start" and "repeated commit"; contracts/spectrum-garden-core.md). The play of a Spectrum Garden level: a fixed
// script of 72 actions (53 on `r03-g13-fx-small`, 12 on counterexample 3 and 7 on counterexample 1) gives exactly the
// expected states and rejections — all 8 rejection reasons, each with the cue of spec §Replay, invalid actions, every
// rejection leaving the play and its fingerprint unchanged: `unknownLamp` for `r3c0` on a 3 × 3 garden, a flower's id
// (`r0c1`, `r1c0`), a soil id (`r1c0` on counterexample 3), `r01c0`, `x`, the empty id and `r9c9`; `badDirection` for
// 0, 2, −2 and 3; `pinnedLamp`; `budgetExhausted`; `levelEnded` for a turn, undo, redo, restart and commit after
// `solved` and after `impossible`; `staleTick` for an equal tick, a lower tick and a negative first tick;
// `nothingToUndo`; `nothingToRedo` — and the validation order (ended, stale, lamp, direction, pin, budget); US2 AS1–AS4
// and US4 AS1–AS2 exactly as written; the commit outcomes (solved after the 5-step witness r0c0 +1 ×3, r0c2 −1 ×2; a
// failed commit that leaves the setting, the moves and the undo and redo lists unchanged and play open; a commit with
// the budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible` level); a turn
// that closes a blooming flower is accepted and judged at commit only (FR-R03G1301-008); a turn costs 1 move, the
// other actions none; undo, redo and restart restore exact fingerprints (16 cases); the same accepted actions on
// different ticks give the same fingerprints. The SHA-256 of the script's fingerprints, each followed by LF, is pinned
// (FR-R03G1301-011): "RECORD" until two host runs agree; `GardenFixtures.checkPin` then prints the value and records an
// issue; the lead pins the value after two host runs agree, each equal to the Python prediction.
//
// Fixture levels (agent B's shared `GardenFixtures`, SpectrumGardenTestFixtures.swift); every state and judgement below
// was checked by agent C's independent Python play model (2026-12-22). Settings list the hue of every lamp in lamp
// order.
// - `r03-g13-fx-small`: 3 × 3, lamps r0c0 r0c2 r1c1 r2c0 r2c2 (beds 0, 2, 4, 6, 8; r1c1 and r2c2 pinned), flowers
//   r0c1 r1c0 r1c2 r2c1 (beds 1, 3, 5, 7), start 10 2 1 7 5, budget 9; start `mismatched(closed: [1, 5], stray: [])`;
//   the only solution 1 0 1 7 5.
// - counterexample 3 `r03-g13-cx-wrap`: 2 × 2, lamps r0c0 r1c1 (7 8), flower r0c1, soil r1c0, budget 6; start
//   `mismatched(closed: [1], stray: [])`; r1c1 +1 solves (7 + 9 wraps to 4).
// - counterexample 1 `r03-g13-cx-twins`: 2 × 2, lamps r0c0 r1c1 (3 8), certified impossible.
// Copies of fx-small with another id or budget are built with `SpectrumGardenLevel(version:id:rows:columns:lamps:
// flowers:lampHues:pinned:blooms:pattern:panes:budget:certifiedImpossible:)`. Explicit types, plain loops,
// data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

/// The fixture levels of the play tests (file header).
private enum GardenPlayFixture {
    typealias Level = SpectrumGardenLevel

    /// `r03-g13-fx-small` (agent B's shared fixture), or a copy with another id or budget.
    static func small(id: String = "r03-g13-fx-small", budget: Int = 9) throws -> Level {
        if id == "r03-g13-fx-small" && budget == 9 { return try GardenFixtures.fxSmall() }
        return try Level(version: 1, id: id, rows: 3, columns: 3, lamps: [0, 2, 4, 6, 8], flowers: [1, 3, 5, 7],
                         lampHues: [10, 2, 1, 7, 5], pinned: [4, 8], blooms: [1, 5, 4, 3], pattern: [1, 5, 7],
                         panes: [5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3], budget: budget, certifiedImpossible: false)
    }

    /// Counterexample 1, certified impossible (agent B's shared fixture).
    static func twins() throws -> Level {
        try GardenFixtures.cxTwins()
    }

    /// Counterexample 2, certified impossible (agent B's shared fixture).
    static func shadow() throws -> Level {
        try GardenFixtures.cxShadow()
    }

    /// Counterexample 3, the wrapping mix (agent B's shared fixture).
    static func wrap() throws -> Level {
        try GardenFixtures.cxWrap()
    }
}

@Suite struct SpectrumGardenPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1301-012, FR-R03G1301-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue. Agent C's Python prediction (2026-12-22), valid if the level encodes its 13 stored
    /// fields under their contract names: a15319cb3e2624bfcdc412b31609627724e7e8f98081a514e2ed750aa2e61c7d.
    static let pinnedScriptChain: String = "a15319cb3e2624bfcdc412b31609627724e7e8f98081a514e2ed750aa2e61c7d"

    typealias Action = SpectrumGardenAction
    typealias Play = SpectrumGardenPlay
    typealias Outcome = SpectrumGardenPlay.Outcome
    typealias Level = SpectrumGardenLevel
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = GardenPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the lamp hues, moves, outcome and last tick.
        case state(hues: [Int], moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A turn of the lamp `lamp` by `direction` on `tick`.
    static func tn(_ lamp: String, _ direction: Int, _ tick: Int) -> Action {
        .turn(lamp: lamp, direction: direction, tick: tick)
    }

    /// The failed-commit outcome of a mismatch with `closed` marked flowers closed and `stray` flowers open.
    static func mm(_ closed: [Int], _ stray: [Int]) -> Outcome {
        .failedCommit(.mismatched(closed: closed, stray: stray))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ hues: [Int], _ moves: Int, _ outcome: Outcome, _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(hues: hues, moves: moves, outcome: outcome, tick: tick))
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

    /// The start of fx-small.
    static let smallStart: [Int] = [10, 2, 1, 7, 5]
    /// The only solution of fx-small.
    static let smallSolution: [Int] = [1, 0, 1, 7, 5]

    /// The fixed script on fx-small (budget 9). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown lamps (off the garden, a flower, leading zero, other text, empty);
    /// bad directions (0, 2, −2); pinned lamps; direction before pin; lamp before direction; stale before lamp; the
    /// witness with a failed commit, an undo and a redo; four more turns to spend the budget at the solution; the
    /// budget, then pin, direction and lamp before the budget; undo and a failed commit with the budget spent,
    /// repeated; redo and nothing to redo; an undone restart, a restart at the start, redo cleared by a restart, the
    /// restart undone; a lower stale tick; the solving commit and the level-ended refusals of every action kind (ended
    /// before stale and lamp).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), [10, 2, 1, 7, 5], 0, mm([1, 5], []), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tn("r3c0", 1, 1), .unknownLamp, .shakeLamp))
        r.append(reject(tn("r0c1", 1, 1), .unknownLamp, .shakeLamp))
        r.append(reject(tn("r01c0", 1, 1), .unknownLamp, .shakeLamp))
        r.append(reject(tn("x", 1, 1), .unknownLamp, .shakeLamp))
        r.append(reject(tn("", 1, 1), .unknownLamp, .shakeLamp))
        r.append(reject(tn("r0c0", 0, 1), .badDirection, .shakeLamp))
        r.append(reject(tn("r0c0", 2, 1), .badDirection, .shakeLamp))
        r.append(reject(tn("r0c0", -2, 1), .badDirection, .shakeLamp))
        r.append(reject(tn("r1c1", 1, 1), .pinnedLamp, .lockLamp))
        r.append(reject(tn("r2c2", -1, 1), .pinnedLamp, .lockLamp))
        r.append(reject(tn("r1c1", 0, 1), .badDirection, .shakeLamp))
        r.append(reject(tn("r1c0", 5, 1), .unknownLamp, .shakeLamp))
        r.append(reject(tn("x", 1, 0), .staleTick, .none))
        r.append(accept(tn("r0c0", 1, 1), [11, 2, 1, 7, 5], 1, .open, 1))
        r.append(accept(.commit(tick: 2), [11, 2, 1, 7, 5], 1, mm([5], []), 2))
        r.append(accept(tn("r0c0", 1, 3), [0, 2, 1, 7, 5], 2, .open, 3))
        r.append(accept(tn("r0c0", 1, 4), [1, 2, 1, 7, 5], 3, .open, 4))
        r.append(accept(.undo(tick: 5), [0, 2, 1, 7, 5], 2, .open, 5))
        r.append(accept(.redo(tick: 6), [1, 2, 1, 7, 5], 3, .open, 6))
        r.append(accept(tn("r0c2", -1, 7), [1, 1, 1, 7, 5], 4, .open, 7))
        r.append(accept(tn("r0c2", -1, 8), [1, 0, 1, 7, 5], 5, .open, 8))
        r.append(accept(tn("r2c0", 1, 9), [1, 0, 1, 8, 5], 6, .open, 9))
        r.append(accept(tn("r2c0", -1, 10), [1, 0, 1, 7, 5], 7, .open, 10))
        r.append(accept(tn("r2c0", -1, 11), [1, 0, 1, 6, 5], 8, .open, 11))
        r.append(accept(tn("r2c0", 1, 12), [1, 0, 1, 7, 5], 9, .open, 12))
        r.append(reject(tn("r2c0", 1, 13), .budgetExhausted, .flashBudget))
        r.append(reject(tn("r1c1", 1, 13), .pinnedLamp, .lockLamp))
        r.append(reject(tn("r0c0", 3, 13), .badDirection, .shakeLamp))
        r.append(reject(tn("r9c9", 1, 13), .unknownLamp, .shakeLamp))
        r.append(accept(.undo(tick: 13), [1, 0, 1, 6, 5], 8, .open, 13))
        r.append(accept(.commit(tick: 14), [1, 0, 1, 6, 5], 8, mm([7], []), 14))
        r.append(accept(.commit(tick: 15), [1, 0, 1, 6, 5], 8, mm([7], []), 15))
        r.append(accept(.redo(tick: 16), [1, 0, 1, 7, 5], 9, .open, 16))
        r.append(reject(.redo(tick: 17), .nothingToRedo, .none))
        r.append(accept(.restart(tick: 18), [10, 2, 1, 7, 5], 0, .open, 18))
        r.append(accept(.undo(tick: 19), [1, 0, 1, 7, 5], 9, .open, 19))
        r.append(accept(.redo(tick: 20), [10, 2, 1, 7, 5], 0, .open, 20))
        r.append(accept(.restart(tick: 21), [10, 2, 1, 7, 5], 0, .open, 21))
        r.append(reject(.redo(tick: 22), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 23), [10, 2, 1, 7, 5], 0, .open, 23))
        r.append(accept(.undo(tick: 24), [1, 0, 1, 7, 5], 9, .open, 24))
        r.append(reject(.commit(tick: 24), .staleTick, .none))
        r.append(accept(.commit(tick: 25), [1, 0, 1, 7, 5], 9, .solved, 25))
        r.append(reject(tn("r2c0", 1, 26), .levelEnded, .none))
        r.append(reject(.undo(tick: 26), .levelEnded, .none))
        r.append(reject(.redo(tick: 26), .levelEnded, .none))
        r.append(reject(.restart(tick: 26), .levelEnded, .none))
        r.append(reject(.commit(tick: 26), .levelEnded, .none))
        r.append(reject(tn("x", 0, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on counterexample 3: a negative first tick, the soil bed's id, the
    /// flower's id, a bad direction; a failed commit, a turn that keeps the mismatch, its undo, the wrapping turn that
    /// solves and its commit, and the level-ended refusals.
    static func wrapScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tn("r1c0", 1, 0), .unknownLamp, .shakeLamp))
        r.append(reject(tn("r0c1", 1, 0), .unknownLamp, .shakeLamp))
        r.append(reject(tn("r1c1", -2, 0), .badDirection, .shakeLamp))
        r.append(accept(.commit(tick: 0), [7, 8], 0, mm([1], []), 0))
        r.append(accept(tn("r1c1", -1, 1), [7, 7], 1, .open, 1))
        r.append(accept(.commit(tick: 2), [7, 7], 1, mm([1], []), 2))
        r.append(accept(.undo(tick: 3), [7, 8], 0, .open, 3))
        r.append(accept(tn("r1c1", 1, 4), [7, 9], 1, .open, 4))
        r.append(accept(.commit(tick: 5), [7, 9], 1, .solved, 5))
        r.append(reject(tn("r0c0", 1, 6), .levelEnded, .none))
        r.append(reject(.commit(tick: 6), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): one turn, the impossible commit
    /// and the level-ended refusals (ended before stale).
    static func impossibleScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(accept(tn("r0c0", 1, 0), [4, 8], 1, .open, 0))
        r.append(accept(.commit(tick: 1), [4, 8], 1, .impossible, 1))
        r.append(reject(tn("r1c1", 1, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.redo(tick: 2), .levelEnded, .none))
        r.append(reject(.restart(tick: 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (wrapScript(), try Fixture.wrap()), (impossibleScript(), try Fixture.twins())]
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
            case .state(let hues, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.setting.hues == hues, "\(label) action \(index)")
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
        #expect(small.startSetting == GardenSetting(hues: Self.smallStart))
        #expect(small.budget == 9)
        #expect(small.turnableLamps == [0, 2, 6])
        let cases: [([Int], GardenJudgement)] = [
            (Self.smallStart, .mismatched(closed: [1, 5], stray: [])),
            ([11, 2, 1, 7, 5], .mismatched(closed: [5], stray: [])),
            ([1, 0, 1, 6, 5], .mismatched(closed: [7], stray: [])),
            ([1, 0, 1, 8, 5], .mismatched(closed: [7], stray: [])),
            ([10, 2, 1, 8, 5], .mismatched(closed: [1, 5, 7], stray: [])),
            ([6, 2, 1, 7, 5], .mismatched(closed: [1, 5], stray: [3])),
            ([11, 1, 1, 8, 5], .mismatched(closed: [1, 5, 7], stray: [])),
            (Self.smallSolution, .solved),
        ]
        for item in cases {
            let setting: GardenSetting = GardenSetting(hues: item.0)
            #expect(SpectrumGardenLight.judge(small, setting) == item.1, "\(item.0)")
            #expect(GardenFixtures.plainJudge(small, item.0) == item.1.canonicalText, "\(item.0)")
        }
        let wrap: Level = try Fixture.wrap()
        #expect(SpectrumGardenLight.judge(wrap, wrap.startSetting) == .mismatched(closed: [1], stray: []))
        #expect(SpectrumGardenLight.judge(wrap, GardenSetting(hues: [7, 7])) == .mismatched(closed: [1], stray: []))
        #expect(SpectrumGardenLight.judge(wrap, GardenSetting(hues: [7, 9])) == .solved)
        #expect(SpectrumGardenLight.bed(wrap, id: "r1c0") == 2)
        #expect(!wrap.lamps.contains(2))
        #expect(!wrap.flowers.contains(2))
        let twins: Level = try Fixture.twins()
        #expect(twins.certifiedImpossible)
        #expect(SpectrumGardenLight.judge(twins, twins.startSetting) == .impossible)
        #expect(SpectrumGardenLight.judge(twins, GardenSetting(hues: [4, 8])) == .impossible)
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small(id: "r03-g13-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.setting == level.startSetting)
        #expect(play.setting.hues == Self.smallStart)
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
        #expect(parts[0].0.count == 53)
        #expect(parts[1].0.count == 12)
        #expect(parts[2].0.count == 7)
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
        #expect(total == 72)
        #expect(total >= 40)
        #expect(rejections == 40)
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
        #expect(total == 72)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        GardenFixtures.checkPin("play script chain", digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1TurnWrapsRoundTheRingForOneMove() throws {
        var play: Play = Play(level: try Fixture.small())
        #expect(play.apply(Self.tn("r0c0", 1, 0)) == .success(.open))
        #expect(play.setting.hues[0] == 11)
        #expect(play.moves == 1)
        // Given an unpinned lamp of hue 11: +1 gives 0 for one move, −1 brings it back to 11.
        #expect(play.apply(Self.tn("r0c0", 1, 1)) == .success(.open))
        #expect(play.setting.hues == [0, 2, 1, 7, 5])
        #expect(play.moves == 2)
        #expect(play.apply(Self.tn("r0c0", -1, 2)) == .success(.open))
        #expect(play.setting.hues == [11, 2, 1, 7, 5])
        #expect(play.moves == 3)
        // And −1 on hue 0 gives 11 (r0c2 from 2).
        for tick in 3...4 {
            #expect(play.apply(Self.tn("r0c2", -1, tick)) == .success(.open))
        }
        #expect(play.setting.hues[1] == 0)
        #expect(play.apply(Self.tn("r0c2", -1, 5)) == .success(.open))
        #expect(play.setting.hues == [11, 11, 1, 7, 5])
        #expect(play.moves == 6)
        // Every turn of the start changes exactly its lamp's hue by one step for one move.
        let level: Level = try Fixture.small()
        let lamps: [String] = ["r0c0", "r0c2", "r2c0"]
        let indices: [Int] = [0, 1, 3]
        let directions: [Int] = [1, -1]
        for index in 0..<lamps.count {
            for direction in directions {
                var one: Play = Play(level: level)
                #expect(one.apply(Self.tn(lamps[index], direction, 0)) == .success(.open), "\(lamps[index])")
                var hues: [Int] = Self.smallStart
                hues[indices[index]] = (hues[indices[index]] + direction + 12) % 12
                #expect(one.setting.hues == hues, "\(lamps[index]) \(direction)")
                #expect(one.moves == 1, "\(lamps[index]) \(direction)")
            }
        }
    }

    @Test func us2AS2PinnedLampIsRefusedWithALockCue() throws {
        var play: Play = Play(level: try Fixture.small())
        _ = play.apply(Self.tn("r0c0", 1, 1))
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let pinned: [String] = ["r1c1", "r2c2"]
        let directions: [Int] = [1, -1]
        for lamp in pinned {
            for direction in directions {
                let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(lamp, direction, 2))
                #expect(result == .failure(ActionRejected(reason: .pinnedLamp)), "\(lamp) \(direction)")
                #expect(Self.rejection(result)?.cue == .lockLamp, "\(lamp) \(direction)")
                #expect(play == before, "\(lamp) \(direction)")
                #expect(play.fingerprint == beforePrint, "\(lamp) \(direction)")
            }
        }
    }

    @Test func us2AS3FlowerSoilAndOutsideIdsAndBadDirectionsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.small())
        let smallBefore: Play = small
        // Every flower of fx-small and ids outside the garden.
        let ids: [String] = ["r0c1", "r1c0", "r1c2", "r2c1", "r3c0", "r0c3", "r9c9"]
        for id in ids {
            let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(id, 1, 1))
            #expect(result == .failure(ActionRejected(reason: .unknownLamp)), "\(id)")
            #expect(Self.rejection(result)?.cue == .shakeLamp, "\(id)")
            #expect(small == smallBefore, "\(id)")
        }
        // Directions other than +1 or −1, on a turnable and on a pinned lamp (direction before pin).
        let directions: [Int] = [0, 2, -2, 12, -12, Int.max, Int.min]
        for direction in directions {
            for lamp in ["r0c0", "r1c1"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(lamp, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .badDirection)), "\(lamp) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakeLamp, "\(lamp) \(direction)")
                #expect(small == smallBefore, "\(lamp) \(direction)")
            }
        }
        // The soil bed of counterexample 3.
        var wrap: Play = Play(level: try Fixture.wrap())
        let wrapBefore: Play = wrap
        let soil: Result<Outcome, ActionRejected> = wrap.apply(Self.tn("r1c0", -1, 0))
        #expect(soil == .failure(ActionRejected(reason: .unknownLamp)))
        #expect(Self.rejection(soil)?.cue == .shakeLamp)
        #expect(wrap == wrapBefore)
        #expect(wrap.fingerprint == wrapBefore.fingerprint)
    }

    @Test func us2AS4BudgetSpentRefusesEveryTurnAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 9)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...9 {
            #expect(play.apply(Self.tn("r0c0", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 9)
        #expect(play.setting.hues == [7, 2, 1, 7, 5])
        let before: Play = play
        // Every turn of every turnable lamp is refused for the budget.
        let lamps: [String] = ["r0c0", "r0c2", "r2c0"]
        let directions: [Int] = [1, -1]
        for lamp in lamps {
            for direction in directions {
                let over: Result<Outcome, ActionRejected> = play.apply(Self.tn(lamp, direction, 10))
                #expect(over == .failure(ActionRejected(reason: .budgetExhausted)), "\(lamp) \(direction)")
                #expect(Self.rejection(over)?.cue == .flashBudget, "\(lamp) \(direction)")
                #expect(play == before, "\(lamp) \(direction)")
            }
        }
        // Lamp, direction and pin are reported before the budget.
        #expect(play.apply(Self.tn("r0c1", 1, 10)) == .failure(ActionRejected(reason: .unknownLamp)))
        #expect(play.apply(Self.tn("r0c0", 2, 10)) == .failure(ActionRejected(reason: .badDirection)))
        #expect(play.apply(Self.tn("r1c1", 1, 10)) == .failure(ActionRejected(reason: .pinnedLamp)))
        #expect(play.apply(.undo(tick: 10)) == .success(.open))
        #expect(play.moves == 8)
        #expect(play.fingerprint == prints[8])
        #expect(play.setting.hues == [6, 2, 1, 7, 5])
        #expect(play.apply(.commit(tick: 11)) == .success(Self.mm([1, 5], [3])))
        #expect(play.apply(.redo(tick: 12)) == .success(.open))
        #expect(play.moves == 9)
        #expect(play.fingerprint == prints[9])
    }

    @Test func us4AS1ThreeUndosReachTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        let turns: [Action] = [Self.tn("r0c0", 1, 1), Self.tn("r0c2", -1, 2), Self.tn("r2c0", 1, 3)]
        var prints: [String] = []
        for action in turns {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.setting.hues == [11, 1, 1, 8, 5])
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
        for action in Self.witness(from: 1) { _ = play.apply(action) }
        #expect(play.setting.hues == Self.smallSolution)
        #expect(play.moves == 5)
        #expect(play.apply(.commit(tick: 6)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.tn("r2c0", 1, 7), Self.tn("x", 9, 7), .undo(tick: 7), .redo(tick: 7), .restart(tick: 7),
            .commit(tick: 7), .commit(tick: 2),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    /// The fx-small witness (r0c0 +1 three times, then r0c2 −1 twice) on ticks `from` … `from + 4`.
    static func witness(from tick: Int) -> [Action] {
        [Self.tn("r0c0", 1, tick), Self.tn("r0c0", 1, tick + 1), Self.tn("r0c0", 1, tick + 2),
         Self.tn("r0c2", -1, tick + 3), Self.tn("r0c2", -1, tick + 4)]
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesSettingMovesAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        _ = play.apply(Self.tn("r0c0", 1, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.tn("r0c0", 1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.mm([5], [])))
        #expect(play.setting.hues == [11, 2, 1, 7, 5])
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
        #expect(play.apply(.commit(tick: 9)) == .success(Self.mm([1, 5], [])))
        #expect(play.apply(Self.tn("r2c0", -1, 10)) == .success(.open))
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g13-play-commit", budget: 5)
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
        #expect(once == .success(Self.mm([1, 5], [])))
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
        #expect(play.setting.hues == Self.smallSolution)
        #expect(play.apply(Self.tn("r2c0", 1, 12)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(play.apply(.commit(tick: 12)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.moves == 5)

        // A failed commit with the budget spent keeps play open.
        var tight: Play = Play(level: try Fixture.small(id: "r03-g13-play-tight", budget: 1))
        _ = tight.apply(Self.tn("r0c0", 1, 1))
        #expect(tight.apply(.commit(tick: 2)) == .success(Self.mm([5], [])))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.tn("r0c2", -1, 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 3)) == .success(Self.mm([5], [])))
        #expect(tight.apply(.undo(tick: 4)) == .success(.open))
        #expect(tight.moves == 0)
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let levels: [Level] = [try Fixture.twins(), try Fixture.shadow()]
        var commits: Int = 0
        for level in levels {
            #expect(level.certifiedImpossible)
            // At the start and after each turn of the start.
            var starts: [Play] = [Play(level: level)]
            for turn in SpectrumGardenLight.turns(level) {
                guard let id = SpectrumGardenLight.bedID(level, bed: turn.control) else {
                    Issue.record("turn \(turn) has no id")
                    continue
                }
                var play: Play = Play(level: level)
                #expect(play.apply(Self.tn(id, turn.direction, 0)) == .success(.open), "\(turn)")
                starts.append(play)
            }
            #expect(starts.count == 5)
            for var play in starts {
                #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
                #expect(play.outcome.hasEnded)
                #expect(play.outcome.canonicalText == "impossible")
                #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
                commits += 1
            }
        }
        #expect(commits == 10)
    }

    @Test func turnsThatCloseABloomingFlowerAreAcceptedAndJudgedAtCommit() throws {
        // At the start r2c1 blooms (mix 3); r2c0 +1 closes it. Accepted; judged at commit only.
        var play: Play = Play(level: try Fixture.small())
        #expect(SpectrumGardenLight.openFlowers(play.level, play.setting).contains(7))
        #expect(play.apply(Self.tn("r2c0", 1, 0)) == .success(.open))
        #expect(play.setting.hues == [10, 2, 1, 8, 5])
        #expect(!SpectrumGardenLight.openFlowers(play.level, play.setting).contains(7))
        #expect(play.apply(.commit(tick: 1)) == .success(Self.mm([1, 5, 7], [])))
        #expect(!play.outcome.hasEnded)
        // From the solution, r2c0 +1 closes r2c1 again; −1 reopens it and solves.
        var solved: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 0) { #expect(solved.apply(action) == .success(.open), "\(action)") }
        #expect(solved.apply(Self.tn("r2c0", 1, 5)) == .success(.open))
        #expect(solved.setting.hues == [1, 0, 1, 8, 5])
        #expect(solved.apply(.commit(tick: 6)) == .success(Self.mm([7], [])))
        // A turn that opens an unmarked flower (r1c0) is accepted too and reported as stray at commit.
        #expect(solved.apply(.restart(tick: 7)) == .success(.open))
        for tick in 8...11 {
            #expect(solved.apply(Self.tn("r0c0", -1, tick)) == .success(.open))
        }
        #expect(solved.setting.hues == [6, 2, 1, 7, 5])
        #expect(solved.apply(.commit(tick: 12)) == .success(Self.mm([1, 5], [3])))
        #expect(solved.apply(.restart(tick: 13)) == .success(.open))
        for action in Self.witness(from: 14) { _ = solved.apply(action) }
        #expect(solved.apply(.commit(tick: 19)) == .success(.solved))
        #expect(solved.moves == 5)
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g13-play-undo", budget: 20)
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.tn("r0c0", 1, 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a turn
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the turn
        cases += 1
        _ = play.apply(Self.tn("r0c2", -1, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tn("r2c0", 1, 5))
        let a3: String = play.fingerprint
        #expect(play.setting.hues == [11, 1, 1, 8, 5])
        #expect(play.apply(Self.tn("r1c1", 1, 6)) == .failure(ActionRejected(reason: .pinnedLamp)))
        #expect(play.fingerprint == a3)  // 3: a pinned turn changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a2)  // 4: undo of the second turn
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == a3)  // 5: redo of it
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == Self.mm([1, 5, 7], []))
        #expect(play.fingerprint != a3)
        _ = play.apply(.undo(tick: 10))
        #expect(play.fingerprint == a2)  // 6: undo after a failed commit undoes the last turn
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.fingerprint == a3)  // 7: redo returns the turn with the outcome open
        cases += 1
        _ = play.apply(.restart(tick: 12))
        #expect(play.fingerprint == start)  // 8: restart restores the start
        cases += 1
        _ = play.apply(.undo(tick: 13))
        #expect(play.fingerprint == a3)  // 9: an undone restart returns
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
        #expect(play.fingerprint == a3)
        _ = play.apply(Self.tn("r0c2", -1, 20))
        #expect(play.setting.hues == [11, 0, 1, 8, 5])
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 13: by a turn
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == a3)  // 14: undo of the turn that cleared redo
        cases += 1
        _ = play.apply(.undo(tick: 23))
        #expect(play.fingerprint == a2)
        _ = play.apply(.restart(tick: 24))
        #expect(play.apply(.redo(tick: 25)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 15: by a restart
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 26))
        #expect(play.fingerprint == a2)
        _ = play.apply(.undo(tick: 27))
        #expect(play.fingerprint == a1)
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
        let level: Level = try Fixture.small(id: "r03-g13-play-tick")
        let actions: [Action] = [
            Self.tn("r0c0", 1, 0), .commit(tick: 0), Self.tn("r0c2", -1, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tn("r2c0", 1, 0), .commit(tick: 0),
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
        #expect(first.setting.hues == [11, 1, 1, 8, 5])
        #expect(first.outcome == Self.mm([1, 5, 7], []))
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
        // The same setting with other moves has another fingerprint: r2c0 +1 then −1 returns to the start setting.
        var round: Play = Play(level: level)
        _ = round.apply(Self.tn("r2c0", 1, 0))
        _ = round.apply(Self.tn("r2c0", -1, 1))
        #expect(round.setting == level.startSetting)
        #expect(round.moves == 2)
        #expect(round.fingerprint != Play(level: level).fingerprint)
        // Another level at the same setting has another fingerprint.
        let other: Play = Play(level: try Fixture.small(id: "r03-g13-play-other"))
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .turn(let lamp, let direction, _): .turn(lamp: lamp, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.mm([1, 5], []), Self.mm([], [2]), Self.mm([1], [3, 7]),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit mismatched:1,5:", "failedCommit mismatched::2",
            "failedCommit mismatched:1:3,7",
        ]
        let ended: [Bool] = [false, true, true, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func ticksCuesAndCodable() throws {
        let actions: [Action] = [
            Self.tn("r0c0", 1, 3), Self.tn("x", 0, 4), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8),
        ]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownLamp, .badDirection, .pinnedLamp, .budgetExhausted, .nothingToUndo,
            .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeLamp, .shakeLamp, .lockLamp, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The lamp ids the play accepts are exactly the canonical ids of the lamp beds.
        let level: Level = try Fixture.small(id: "r03-g13-play-ids")
        for bed in 0..<9 {
            let id: String? = SpectrumGardenLight.bedID(level, bed: bed)
            #expect(id != nil, "bed \(bed)")
            guard let id else { continue }
            #expect(SpectrumGardenLight.bed(level, id: id) == bed, "bed \(bed)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(id, 1, 0))
            if !level.lamps.contains(bed) {
                #expect(result == .failure(ActionRejected(reason: .unknownLamp)), "bed \(bed)")
            } else if level.pinned.contains(bed) {
                #expect(result == .failure(ActionRejected(reason: .pinnedLamp)), "bed \(bed)")
            } else {
                #expect(result == .success(.open), "bed \(bed)")
            }
        }
        let refused: [String] = [
            "r3c0", "r0c3", "r01c0", "r0c01", "r-1c0", "r+0c0", "R0c0", "r0C0", "r0c0 ", " r0c0", "r0", "c0", "rc",
            "x", "", "r00c0",
        ]
        for id in refused {
            #expect(SpectrumGardenLight.bed(level, id: id) == nil, "\(id)")
            var play: Play = Play(level: level)
            #expect(play.apply(Self.tn(id, 1, 0)) == .failure(ActionRejected(reason: .unknownLamp)), "\(id)")
            #expect(play.apply(Self.tn(id, 5, 0)) == .failure(ActionRejected(reason: .unknownLamp)), "\(id)")
        }
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
