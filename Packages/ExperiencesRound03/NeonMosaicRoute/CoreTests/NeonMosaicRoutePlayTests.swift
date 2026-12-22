// NeonMosaicRoutePlayTests — feature R03-G12-01 T-R03G1201-011 (agent C) (FR-R03G1201-008, 009, 011; User Stories
// 2 and 4; clarification "same hue refused"; spec decisions 3, 4 and 6, §Replay, invalid actions, UI and limits and
// edge cases "non-increasing tick", "budget spent", "restart at the start" and "repeated commit";
// contracts/neon-mosaic-route-core.md). The play of a Neon Mosaic Route level: a fixed script of 82 actions (52 on
// `r03-g12-fx-small`, 15 on a walled level, 8 on counterexample 1 and 7 on counterexample 2) gives exactly the
// expected states and rejections — all 9 rejection reasons, each with the cue of spec §Replay, invalid actions, every
// rejection leaving the play and its fingerprint unchanged: `unknownSquare` for `r3c0` on a 3 × 3 board, `r0c3`, a
// wall's id (`r1c1` on the walled level), `r01c0`, `x`, the empty id, a trailing space and `r9c9`; `notAdjacent` for a
// diagonal, a distant pair, the same square twice and a pair across a wall; `pinnedTile` (the source and another
// pinned tile); `sameHue`; `budgetExhausted`; `levelEnded` for a swap, undo, redo, restart and commit after `solved`
// and after `impossible`; `staleTick` for an equal tick, a lower tick and a negative first tick; `nothingToUndo`;
// `nothingToRedo` — and the validation order (ended, stale, square, adjacency, pin, hue, budget); US2 AS1–AS4 and US4
// AS1–AS2 exactly as written (a swap named (b, a) equals (a, b)); the commit outcomes (solved after the 4-swap
// witness; a failed commit that leaves the arrangement, the moves and the undo and redo lists unchanged and play open;
// a commit with the budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible`
// level); a swap that breaks the route is accepted and judged at commit only (FR-R03G1201-008); a swap costs 1 move,
// the other actions none; undo, redo and restart restore exact fingerprints (16 cases); the same accepted actions on
// different ticks give the same fingerprints; the SHA-256 of the script's fingerprints, each followed by LF, is pinned
// (FR-R03G1201-011 replay). Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an
// issue; the lead pins the value after two host runs agree, each equal to the Python prediction.
//
// Fixture levels (`MosaicPlayFixture`), from spec §Certified fixture and §Counterexamples; every state and judgement
// below was checked by agent C's independent Python play model (2026-12-22). Arrangements list the hue of every open
// square in row-major order.
// - `small`: `r03-g12-fx-small`, 3 × 3, no walls, δ 5, source 0, hues 0 5 3 / 1 8 4 / 10 6 11, pinned 0, 1, 4,
//   budget 8. Start `stalled(at: 1, covered: 2)`; the only solution 0 5 10 / 1 8 3 / 6 11 4 (route 0, 1, 2, 5, 4, 3,
//   6, 7, 8), reached by the witness r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2.
// - `walled`: `r03-g12-play-walled`, 2 × 3, wall 4 (r1c1), δ 6, source 3 (r1c0), hues 0 6 6 / 0 · 0 (open squares 0,
//   1, 2, 3, 5), pinned 3, budget 3. Start `stalled(at: 3, covered: 1)`; swapping r0c0 and r0c1 solves (route 3, 0, 1,
//   2, 5).
// - `parity`: counterexample 1 `r03-g12-cx-parity` (source 1, certified impossible).
// - `fork`: counterexample 2 `r03-g12-cx-fork`; start `forked(at: 0, squares: [1, 3])`.
//
// `small`, `parity` and `fork` forward to agent B's shared `MosaicFixtures` (NeonMosaicRouteTestFixtures.swift); the
// walled level and the fx-small copies with another id or budget are built with `NeonMosaicRouteLevel(version:id:rows:
// columns:walls:delta:source:hues:pinned:budget:certifiedImpossible:)`; arrangements with `MosaicArrangement(hues:)`;
// pins are checked by `MosaicFixtures.checkPin`. Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

/// The fixture levels of the play tests (file header).
private enum MosaicPlayFixture {
    typealias Level = NeonMosaicRouteLevel

    /// `r03-g12-fx-small` (agent B's shared fixture), or a copy with another id or budget.
    static func small(id: String = "r03-g12-fx-small", budget: Int = 8) throws -> Level {
        if id == "r03-g12-fx-small" && budget == 8 { return try MosaicFixtures.fxSmall() }
        return try Level(version: 1, id: id, rows: 3, columns: 3, walls: [], delta: 5, source: 0,
                  hues: [0, 5, 3, 1, 8, 4, 10, 6, 11], pinned: [0, 1, 4], budget: budget, certifiedImpossible: false)
    }

    /// The walled 2 × 3 level of the script.
    static func walled() throws -> Level {
        try Level(version: 1, id: "r03-g12-play-walled", rows: 2, columns: 3, walls: [4], delta: 6, source: 3,
                  hues: [0, 6, 6, 0, 0], pinned: [3], budget: 3, certifiedImpossible: false)
    }

    /// Counterexample 1 with its impossibility certificate (agent B's shared fixture).
    static func parity() throws -> Level {
        try MosaicFixtures.cxParity()
    }

    /// Counterexample 2 (agent B's shared fixture).
    static func fork() throws -> Level {
        try MosaicFixtures.cxFork()
    }
}

@Suite struct NeonMosaicRoutePlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1201-011, FR-R03G1201-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue. Agent C's Python prediction (2026-12-22):
    /// 3a0ae431fad0690be1605da1630e55b6bfa457017f2d77de15d0c3f3eabd1d3a.
    static let pinnedScriptChain: String = "3a0ae431fad0690be1605da1630e55b6bfa457017f2d77de15d0c3f3eabd1d3a"

    typealias Action = NeonMosaicRouteAction
    typealias Play = NeonMosaicRoutePlay
    typealias Outcome = NeonMosaicRoutePlay.Outcome
    typealias Level = NeonMosaicRouteLevel
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = MosaicPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the arrangement, moves, outcome and last tick.
        case state(arrangement: MosaicArrangement, moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A swap of the squares `first` and `second` on `tick`.
    static func sw(_ first: String, _ second: String, _ tick: Int) -> Action {
        .swap(first: first, second: second, tick: tick)
    }

    /// The arrangement of the given hues (one per open square, row-major).
    static func h(_ hues: [Int]) -> MosaicArrangement {
        MosaicArrangement(hues: hues)
    }

    /// The failed-commit outcome of a stall at `at` with `covered` squares lit.
    static func stalled(_ at: Int, _ covered: Int) -> Outcome {
        .failedCommit(.stalled(at: at, covered: covered))
    }

    /// The failed-commit outcome of a fork at `at` towards `squares`.
    static func forked(_ at: Int, _ squares: [Int]) -> Outcome {
        .failedCommit(.forked(at: at, squares: squares))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ arrangement: MosaicArrangement, _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(arrangement: arrangement, moves: moves, outcome: outcome,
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

    /// The start of fx-small.
    static let smallStart: [Int] = [0, 5, 3, 1, 8, 4, 10, 6, 11]
    /// The only solution of fx-small.
    static let smallSolution: [Int] = [0, 5, 10, 1, 8, 3, 6, 11, 4]

    /// The fixed script on fx-small (budget 8). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown squares (off the board, leading zero, other text, empty, a trailing
    /// space); not adjacent (diagonal with a pinned square: adjacency before pin; distant; the same square twice);
    /// pinned tiles; stale before square; the witness with a failed commit, an undo and a redo (the first swap named
    /// (b, a)); four more swaps to spend the budget at the solution; the budget, then pin, adjacency and square before
    /// the budget; undo and a failed commit with the budget spent, repeated; redo and nothing to redo; an undone
    /// restart, a restart at the start, redo cleared by a restart, the restart undone; a lower stale tick; the solving
    /// commit and the level-ended refusals of every action kind (ended before stale and square).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), h([0, 5, 3, 1, 8, 4, 10, 6, 11]), 0, stalled(1, 2), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(sw("r3c0", "r0c2", 1), .unknownSquare, .shakeTile))
        r.append(reject(sw("r01c0", "r0c2", 1), .unknownSquare, .shakeTile))
        r.append(reject(sw("x", "r0c2", 1), .unknownSquare, .shakeTile))
        r.append(reject(sw("r0c2", "", 1), .unknownSquare, .shakeTile))
        r.append(reject(sw("r0c2", "r0c3", 1), .unknownSquare, .shakeTile))
        r.append(reject(sw("r0c2 ", "r1c2", 1), .unknownSquare, .shakeTile))
        r.append(reject(sw("r0c0", "r1c1", 1), .notAdjacent, .shakeTile))
        r.append(reject(sw("r0c2", "r2c2", 1), .notAdjacent, .shakeTile))
        r.append(reject(sw("r0c2", "r0c2", 1), .notAdjacent, .shakeTile))
        r.append(reject(sw("r0c0", "r0c1", 1), .pinnedTile, .lockTile))
        r.append(reject(sw("r1c1", "r1c2", 1), .pinnedTile, .lockTile))
        r.append(reject(sw("r0c2", "r0c1", 1), .pinnedTile, .lockTile))
        r.append(reject(sw("x", "r0c0", 0), .staleTick, .none))
        r.append(accept(sw("r2c1", "r2c0", 1), h([0, 5, 3, 1, 8, 4, 6, 10, 11]), 1, .open, 1))
        r.append(accept(.commit(tick: 2), h([0, 5, 3, 1, 8, 4, 6, 10, 11]), 1, stalled(1, 2), 2))
        r.append(accept(sw("r2c1", "r2c2", 3), h([0, 5, 3, 1, 8, 4, 6, 11, 10]), 2, .open, 3))
        r.append(accept(sw("r1c2", "r2c2", 4), h([0, 5, 3, 1, 8, 10, 6, 11, 4]), 3, .open, 4))
        r.append(accept(.undo(tick: 5), h([0, 5, 3, 1, 8, 4, 6, 11, 10]), 2, .open, 5))
        r.append(accept(.redo(tick: 6), h([0, 5, 3, 1, 8, 10, 6, 11, 4]), 3, .open, 6))
        r.append(accept(sw("r0c2", "r1c2", 7), h([0, 5, 10, 1, 8, 3, 6, 11, 4]), 4, .open, 7))
        r.append(accept(sw("r1c0", "r2c0", 8), h([0, 5, 10, 6, 8, 3, 1, 11, 4]), 5, .open, 8))
        r.append(accept(sw("r2c0", "r1c0", 9), h([0, 5, 10, 1, 8, 3, 6, 11, 4]), 6, .open, 9))
        r.append(accept(sw("r0c2", "r1c2", 10), h([0, 5, 3, 1, 8, 10, 6, 11, 4]), 7, .open, 10))
        r.append(accept(sw("r1c2", "r0c2", 11), h([0, 5, 10, 1, 8, 3, 6, 11, 4]), 8, .open, 11))
        r.append(reject(sw("r1c0", "r2c0", 12), .budgetExhausted, .flashBudget))
        r.append(reject(sw("r0c1", "r0c2", 12), .pinnedTile, .lockTile))
        r.append(reject(sw("r0c2", "r2c2", 12), .notAdjacent, .shakeTile))
        r.append(reject(sw("r9c9", "r0c2", 12), .unknownSquare, .shakeTile))
        r.append(accept(.undo(tick: 12), h([0, 5, 3, 1, 8, 10, 6, 11, 4]), 7, .open, 12))
        r.append(accept(.commit(tick: 13), h([0, 5, 3, 1, 8, 10, 6, 11, 4]), 7, stalled(1, 2), 13))
        r.append(accept(.commit(tick: 14), h([0, 5, 3, 1, 8, 10, 6, 11, 4]), 7, stalled(1, 2), 14))
        r.append(accept(.redo(tick: 15), h([0, 5, 10, 1, 8, 3, 6, 11, 4]), 8, .open, 15))
        r.append(reject(.redo(tick: 16), .nothingToRedo, .none))
        r.append(accept(.restart(tick: 17), h([0, 5, 3, 1, 8, 4, 10, 6, 11]), 0, .open, 17))
        r.append(accept(.undo(tick: 18), h([0, 5, 10, 1, 8, 3, 6, 11, 4]), 8, .open, 18))
        r.append(accept(.redo(tick: 19), h([0, 5, 3, 1, 8, 4, 10, 6, 11]), 0, .open, 19))
        r.append(accept(.restart(tick: 20), h([0, 5, 3, 1, 8, 4, 10, 6, 11]), 0, .open, 20))
        r.append(reject(.redo(tick: 21), .nothingToRedo, .none))
        r.append(accept(.undo(tick: 22), h([0, 5, 3, 1, 8, 4, 10, 6, 11]), 0, .open, 22))
        r.append(accept(.undo(tick: 23), h([0, 5, 10, 1, 8, 3, 6, 11, 4]), 8, .open, 23))
        r.append(reject(.commit(tick: 23), .staleTick, .none))
        r.append(accept(.commit(tick: 24), h([0, 5, 10, 1, 8, 3, 6, 11, 4]), 8, .solved, 24))
        r.append(reject(sw("r1c0", "r2c0", 25), .levelEnded, .none))
        r.append(reject(.undo(tick: 25), .levelEnded, .none))
        r.append(reject(.redo(tick: 25), .levelEnded, .none))
        r.append(reject(.restart(tick: 25), .levelEnded, .none))
        r.append(reject(.commit(tick: 25), .levelEnded, .none))
        r.append(reject(sw("x", "r0c0", 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on the walled level: a negative first tick, the wall's id, a pair across
    /// the wall, the same hue, the pinned source; a failed commit, a swap that keeps the stall, its undo, the solving
    /// swap and commit and the level-ended refusals (ended before stale and square).
    static func walledScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(sw("r1c1", "r0c1", 0), .unknownSquare, .shakeTile))
        r.append(reject(sw("r1c0", "r1c2", 0), .notAdjacent, .shakeTile))
        r.append(reject(sw("r0c1", "r0c2", 0), .sameHue, .dimTile))
        r.append(reject(sw("r1c0", "r0c0", 0), .pinnedTile, .lockTile))
        r.append(accept(.commit(tick: 0), h([0, 6, 6, 0, 0]), 0, stalled(3, 1), 0))
        r.append(accept(sw("r1c2", "r0c2", 1), h([0, 6, 0, 0, 6]), 1, .open, 1))
        r.append(accept(.commit(tick: 2), h([0, 6, 0, 0, 6]), 1, stalled(3, 1), 2))
        r.append(accept(.undo(tick: 3), h([0, 6, 6, 0, 0]), 0, .open, 3))
        r.append(accept(sw("r0c1", "r0c0", 4), h([6, 0, 6, 0, 0]), 1, .open, 4))
        r.append(accept(.commit(tick: 5), h([6, 0, 6, 0, 0]), 1, .solved, 5))
        r.append(reject(sw("r0c1", "r0c2", 6), .levelEnded, .none))
        r.append(reject(.undo(tick: 6), .levelEnded, .none))
        r.append(reject(.commit(tick: 6), .levelEnded, .none))
        r.append(reject(sw("r1c1", "r1c0", 0), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): the pinned source, one swap,
    /// the impossible commit and the level-ended refusals (ended before stale).
    static func impossibleScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(sw("r0c0", "r0c1", 0), .pinnedTile, .lockTile))
        r.append(accept(sw("r0c0", "r1c0", 1), h([3, 0, 10, 5, 8, 1, 6, 11, 4]), 1, .open, 1))
        r.append(accept(.commit(tick: 2), h([3, 0, 10, 5, 8, 1, 6, 11, 4]), 1, .impossible, 2))
        r.append(reject(sw("r0c0", "r1c0", 3), .levelEnded, .none))
        r.append(reject(.undo(tick: 3), .levelEnded, .none))
        r.append(reject(.commit(tick: 3), .levelEnded, .none))
        r.append(reject(.restart(tick: 4), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The fourth part of the fixed script, on counterexample 2: the fork at the source, a swap, the same hue, a
    /// stall, the pinned source, a restart and the fork again.
    static func forkScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(accept(.commit(tick: 0), h([0, 6, 0, 6, 0, 6]), 0, forked(0, [1, 3]), 0))
        r.append(accept(sw("r0c1", "r0c2", 1), h([0, 0, 6, 6, 0, 6]), 1, .open, 1))
        r.append(reject(sw("r0c2", "r1c2", 2), .sameHue, .dimTile))
        r.append(accept(.commit(tick: 3), h([0, 0, 6, 6, 0, 6]), 1, stalled(5, 4), 3))
        r.append(reject(sw("r1c0", "r0c0", 4), .pinnedTile, .lockTile))
        r.append(accept(.restart(tick: 5), h([0, 6, 0, 6, 0, 6]), 0, .open, 5))
        r.append(accept(.commit(tick: 6), h([0, 6, 0, 6, 0, 6]), 0, forked(0, [1, 3]), 6))
        return r
    }

    /// The four parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (walledScript(), try Fixture.walled()),
         (impossibleScript(), try Fixture.parity()), (forkScript(), try Fixture.fork())]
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
            case .state(let arrangement, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.arrangement == arrangement, "\(label) action \(index)")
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
        #expect(small.startArrangement == Self.h(Self.smallStart))
        #expect(small.arrangementCount == 720)
        #expect(small.budget == 8)
        let cases: [([Int], MosaicJudgement)] = [
            (Self.smallStart, .stalled(at: 1, covered: 2)),
            ([0, 5, 3, 1, 8, 4, 6, 10, 11], .stalled(at: 1, covered: 2)),
            ([0, 5, 3, 1, 8, 10, 6, 11, 4], .stalled(at: 1, covered: 2)),
            ([0, 5, 10, 6, 8, 3, 1, 11, 4], .stalled(at: 4, covered: 5)),
            ([0, 5, 10, 1, 8, 3, 11, 6, 4], .stalled(at: 3, covered: 6)),
            (Self.smallSolution, .solved),
        ]
        for item in cases {
            #expect(NeonMosaicRouteWave.judge(small, Self.h(item.0)) == item.1, "\(item.0)")
        }
        let walled: Level = try Fixture.walled()
        #expect(walled.openSquares == [0, 1, 2, 3, 5])
        #expect(walled.arrangementCount == 6)
        #expect(NeonMosaicRouteWave.judge(walled, walled.startArrangement) == .stalled(at: 3, covered: 1))
        #expect(NeonMosaicRouteWave.judge(walled, Self.h([6, 0, 6, 0, 0])) == .solved)
        #expect(NeonMosaicRouteWave.squareID(walled, square: 4) == nil)
        let parity: Level = try Fixture.parity()
        #expect(parity.certifiedImpossible)
        #expect(NeonMosaicRouteWave.judge(parity, parity.startArrangement) == .impossible)
        let fork: Level = try Fixture.fork()
        #expect(NeonMosaicRouteWave.judge(fork, fork.startArrangement) == .forked(at: 0, squares: [1, 3]))
        #expect(NeonMosaicRouteWave.judge(fork, Self.h([0, 0, 6, 6, 0, 6])) == .stalled(at: 5, covered: 4))
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small(id: "r03-g12-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.arrangement == level.startArrangement)
        #expect(play.arrangement == Self.h(Self.smallStart))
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
        #expect(parts[3].0.count == 7)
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
        #expect(rejections == 46)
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
        MosaicFixtures.checkPin("play script chain", digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1SwapExchangesHuesForOneMoveInEitherOrder() throws {
        let level: Level = try Fixture.small()
        var forward: Play = Play(level: level)
        var backward: Play = Play(level: level)
        let a: Result<Outcome, ActionRejected> = forward.apply(Self.sw("r2c0", "r2c1", 1))
        let b: Result<Outcome, ActionRejected> = backward.apply(Self.sw("r2c1", "r2c0", 1))
        #expect(a == .success(.open))
        #expect(b == a)
        #expect(NeonMosaicRouteWave.hue(level, level.startArrangement, square: 6) == 10)
        #expect(NeonMosaicRouteWave.hue(level, level.startArrangement, square: 7) == 6)
        #expect(NeonMosaicRouteWave.hue(level, forward.arrangement, square: 6) == 6)
        #expect(NeonMosaicRouteWave.hue(level, forward.arrangement, square: 7) == 10)
        #expect(forward.arrangement == Self.h([0, 5, 3, 1, 8, 4, 6, 10, 11]))
        #expect(forward.moves == 1)
        #expect(forward == backward)
        #expect(forward.fingerprint == backward.fingerprint)
        // Every allowed swap of the start, named both ways, gives the same play.
        let pairs: [(String, String)] = [
            ("r0c2", "r1c2"), ("r1c0", "r2c0"), ("r1c2", "r2c2"), ("r2c0", "r2c1"), ("r2c1", "r2c2"),
        ]
        for item in pairs {
            var one: Play = Play(level: level)
            var other: Play = Play(level: level)
            #expect(one.apply(Self.sw(item.0, item.1, 0)) == .success(.open), "\(item)")
            #expect(other.apply(Self.sw(item.1, item.0, 0)) == .success(.open), "\(item)")
            #expect(one == other, "\(item)")
            #expect(one.moves == 1, "\(item)")
            #expect(one.arrangement != level.startArrangement, "\(item)")
        }
    }

    @Test func us2AS2PinnedTileIsRefusedWithALockCue() throws {
        var play: Play = Play(level: try Fixture.small())
        _ = play.apply(Self.sw("r2c0", "r2c1", 1))
        let before: Play = play
        let beforePrint: String = play.fingerprint
        // The source r0c0 and the pinned r0c1 and r1c1, with every neighbour.
        let pairs: [(String, String)] = [
            ("r0c0", "r0c1"), ("r0c0", "r1c0"), ("r0c1", "r0c2"), ("r0c1", "r1c1"), ("r1c1", "r1c0"),
            ("r1c1", "r1c2"), ("r1c1", "r2c1"), ("r2c1", "r1c1"),
        ]
        for item in pairs {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.sw(item.0, item.1, 2))
            #expect(result == .failure(ActionRejected(reason: .pinnedTile)), "\(item)")
            #expect(Self.rejection(result)?.cue == .lockTile, "\(item)")
            #expect(play == before, "\(item)")
            #expect(play.fingerprint == beforePrint, "\(item)")
        }
    }

    @Test func us2AS3PairsThatAreNotNeighboursAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.small())
        var walled: Play = Play(level: try Fixture.walled())
        let smallBefore: Play = small
        let walledBefore: Play = walled
        // Diagonal, distant and the same square twice on fx-small (movable squares, so adjacency is what fails).
        let pairs: [(String, String)] = [
            ("r1c2", "r2c1"), ("r1c0", "r2c1"), ("r0c2", "r2c2"), ("r1c0", "r1c2"), ("r2c0", "r2c2"), ("r0c2", "r2c0"),
            ("r2c2", "r2c2"),
        ]
        for item in pairs {
            let result: Result<Outcome, ActionRejected> = small.apply(Self.sw(item.0, item.1, 1))
            #expect(result == .failure(ActionRejected(reason: .notAdjacent)), "\(item)")
            #expect(Self.rejection(result)?.cue == .shakeTile, "\(item)")
            #expect(small == smallBefore, "\(item)")
        }
        // On the walled level: r1c0 and r1c2 lie across the wall r1c1 (adjacency is checked before the pinned source);
        // r0c0–r1c2 and r0c2–r1c0 are distant.
        let across: [(String, String)] = [("r1c0", "r1c2"), ("r1c2", "r1c0"), ("r0c0", "r1c2"), ("r0c2", "r1c0")]
        for item in across {
            let result: Result<Outcome, ActionRejected> = walled.apply(Self.sw(item.0, item.1, 1))
            #expect(result == .failure(ActionRejected(reason: .notAdjacent)), "\(item)")
            #expect(Self.rejection(result)?.cue == .shakeTile, "\(item)")
            #expect(walled == walledBefore, "\(item)")
        }
        // The wall itself has no id.
        let wall: Result<Outcome, ActionRejected> = walled.apply(Self.sw("r0c1", "r1c1", 1))
        #expect(wall == .failure(ActionRejected(reason: .unknownSquare)))
        #expect(Self.rejection(wall)?.cue == .shakeTile)
        #expect(walled == walledBefore)
    }

    @Test func us2AS4BudgetSpentRefusesEverySwapAndUndoStillWorks() throws {
        let level: Level = try Fixture.small(id: "r03-g12-play-budget", budget: 6)
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            #expect(play.apply(Self.sw("r2c0", "r2c1", tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 6)
        #expect(play.arrangement == level.startArrangement)
        #expect(play.fingerprint != prints[0])
        let before: Play = play
        // Every allowed swap is refused for the budget.
        let swaps: [(String, String)] = [
            ("r0c2", "r1c2"), ("r1c0", "r2c0"), ("r1c2", "r2c2"), ("r2c0", "r2c1"), ("r2c2", "r2c1"),
        ]
        for item in swaps {
            let over: Result<Outcome, ActionRejected> = play.apply(Self.sw(item.0, item.1, 7))
            #expect(over == .failure(ActionRejected(reason: .budgetExhausted)), "\(item)")
            #expect(Self.rejection(over)?.cue == .flashBudget, "\(item)")
            #expect(play == before, "\(item)")
        }
        // Square, adjacency and pin are reported before the budget.
        #expect(play.apply(Self.sw("r3c3", "r2c2", 7)) == .failure(ActionRejected(reason: .unknownSquare)))
        #expect(play.apply(Self.sw("r0c2", "r2c2", 7)) == .failure(ActionRejected(reason: .notAdjacent)))
        #expect(play.apply(Self.sw("r0c1", "r0c2", 7)) == .failure(ActionRejected(reason: .pinnedTile)))
        #expect(play.apply(.undo(tick: 7)) == .success(.open))
        #expect(play.moves == 5)
        #expect(play.fingerprint == prints[5])
        #expect(play.arrangement == Self.h([0, 5, 3, 1, 8, 4, 6, 10, 11]))
        #expect(play.apply(.redo(tick: 8)) == .success(.open))
        #expect(play.moves == 6)
        #expect(play.fingerprint == prints[6])
    }

    @Test func us4AS1ThreeUndosReachTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        let swaps: [Action] = [Self.sw("r2c0", "r2c1", 1), Self.sw("r2c1", "r2c2", 2), Self.sw("r1c2", "r2c2", 3)]
        var prints: [String] = []
        for action in swaps {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.arrangement == Self.h([0, 5, 3, 1, 8, 10, 6, 11, 4]))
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

    @Test func us4AS2SwapAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 1) { _ = play.apply(action) }
        #expect(play.arrangement == Self.h(Self.smallSolution))
        #expect(play.apply(.commit(tick: 5)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.sw("r1c0", "r2c0", 6), Self.sw("x", "r0c0", 6), .undo(tick: 6), .redo(tick: 6), .restart(tick: 6),
            .commit(tick: 6), .commit(tick: 2),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    /// The fx-small witness (r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [Self.sw("r2c0", "r2c1", tick), Self.sw("r2c1", "r2c2", tick + 1), Self.sw("r1c2", "r2c2", tick + 2),
         Self.sw("r0c2", "r1c2", tick + 3)]
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesArrangementMovesAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        _ = play.apply(Self.sw("r2c0", "r2c1", 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.sw("r2c1", "r2c2", 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(Self.stalled(1, 2)))
        #expect(play.arrangement == Self.h([0, 5, 3, 1, 8, 4, 6, 10, 11]))
        #expect(play.moves == 1)
        #expect(!play.outcome.hasEnded)
        #expect(play.tick == 4)
        #expect(play.fingerprint != first)
        #expect(play.canUndo)
        #expect(play.canRedo)
        // The redo list survived the commit.
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == second)
        // The undo list holds exactly the two swaps: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == start)
        #expect(play.apply(.undo(tick: 8)) == .failure(ActionRejected(reason: .nothingToUndo)))
        // A swap after a failed commit is accepted and returns the outcome to open.
        #expect(play.apply(.commit(tick: 9)) == .success(Self.stalled(1, 2)))
        #expect(play.apply(Self.sw("r1c0", "r2c0", 10)) == .success(.open))
        #expect(play.moves == 1)
    }

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "r03-g12-play-commit", budget: 4)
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
        #expect(once == .success(Self.stalled(1, 2)))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every swap costs exactly 1 move; the witness spends the whole budget and still solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.moves == spent, "\(action)")
        }
        #expect(play.moves == level.budget)
        #expect(play.arrangement == Self.h(Self.smallSolution))
        #expect(play.apply(.commit(tick: 11)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.moves == 4)

        // A failed commit with the budget spent keeps play open.
        var tight: Play = Play(level: try Fixture.small(id: "r03-g12-play-tight", budget: 1))
        _ = tight.apply(Self.sw("r2c0", "r2c1", 1))
        #expect(tight.apply(.commit(tick: 2)) == .success(Self.stalled(1, 2)))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.sw("r2c1", "r2c2", 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 3)) == .success(Self.stalled(1, 2)))
        #expect(tight.apply(.undo(tick: 4)) == .success(.open))
        #expect(tight.moves == 0)
    }

    @Test func certifiedImpossibleLevelReportsImpossible() throws {
        let level: Level = try Fixture.parity()
        #expect(level.certifiedImpossible)
        // At the start and after each allowed swap of the start.
        var commits: Int = 0
        var starts: [Play] = [Play(level: level)]
        for pair in NeonMosaicRouteWave.swaps(level, level.startArrangement) {
            guard let first = NeonMosaicRouteWave.squareID(level, square: pair.first),
                  let second = NeonMosaicRouteWave.squareID(level, square: pair.second) else {
                Issue.record("swap \(pair) has no ids")
                continue
            }
            var play: Play = Play(level: level)
            #expect(play.apply(Self.sw(first, second, 0)) == .success(.open), "\(pair)")
            starts.append(play)
        }
        #expect(starts.count >= 2)
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == starts.count)
    }

    @Test func swapsThatBreakTheRouteAreAcceptedAndJudgedAtCommit() throws {
        // From the solution, r1c0–r2c0 breaks the route at r1c1 (5 lit); it is accepted and judged at commit only.
        var play: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 1) { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.apply(Self.sw("r1c0", "r2c0", 5)) == .success(.open))
        #expect(play.arrangement == Self.h([0, 5, 10, 6, 8, 3, 1, 11, 4]))
        #expect(play.moves == 5)
        #expect(play.apply(.commit(tick: 6)) == .success(Self.stalled(4, 5)))
        #expect(!play.outcome.hasEnded)
        // r2c0–r2c1 then stalls at r1c0 with 6 lit.
        #expect(play.apply(Self.sw("r1c0", "r2c0", 7)) == .success(.open))
        #expect(play.apply(Self.sw("r2c0", "r2c1", 8)) == .success(.open))
        #expect(play.arrangement == Self.h([0, 5, 10, 1, 8, 3, 11, 6, 4]))
        #expect(play.apply(.commit(tick: 9)) == .success(Self.stalled(3, 6)))
        #expect(play.apply(Self.sw("r2c1", "r2c0", 10)) == .success(.open))
        #expect(play.apply(.commit(tick: 11)) == .success(.solved))
        #expect(play.moves == 8)
        // A swap into a fork is accepted too, and the fork is reported at commit.
        var fork: Play = Play(level: try Fixture.fork())
        #expect(fork.apply(Self.sw("r0c1", "r0c2", 0)) == .success(.open))
        #expect(fork.apply(Self.sw("r0c2", "r0c1", 1)) == .success(.open))
        #expect(fork.apply(.commit(tick: 2)) == .success(Self.forked(0, [1, 3])))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small(id: "r03-g12-play-undo", budget: 20)
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.sw("r2c0", "r2c1", 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a swap
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the swap
        cases += 1
        _ = play.apply(Self.sw("r2c1", "r2c2", 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.sw("r1c2", "r2c2", 5))
        let a3: String = play.fingerprint
        #expect(play.arrangement == Self.h([0, 5, 3, 1, 8, 10, 6, 11, 4]))
        #expect(play.apply(Self.sw("r0c1", "r1c1", 6)) == .failure(ActionRejected(reason: .pinnedTile)))
        #expect(play.fingerprint == a3)  // 3: a pinned swap changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a2)  // 4: undo of the second swap
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == a3)  // 5: redo of it
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == Self.stalled(1, 2))
        #expect(play.fingerprint != a3)
        _ = play.apply(.undo(tick: 10))
        #expect(play.fingerprint == a2)  // 6: undo after a failed commit undoes the last swap
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.fingerprint == a3)  // 7: redo returns the swap with the outcome open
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
        _ = play.apply(Self.sw("r0c2", "r1c2", 20))
        #expect(play.arrangement == Self.h(Self.smallSolution))
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 13: by a swap
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == a3)  // 14: undo of the swap that cleared redo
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
        let level: Level = try Fixture.small(id: "r03-g12-play-tick")
        let actions: [Action] = [
            Self.sw("r2c0", "r2c1", 0), .commit(tick: 0), Self.sw("r2c1", "r2c2", 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.sw("r1c2", "r2c2", 0), .commit(tick: 0),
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
        #expect(first.arrangement == second.arrangement)
        #expect(first.arrangement == Self.h([0, 5, 3, 1, 8, 10, 6, 11, 4]))
        #expect(first.outcome == Self.stalled(1, 2))
        // Arrangement, moves and outcome each change the fingerprint.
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
        // Another level at the same arrangement has another fingerprint.
        let other: Play = Play(level: try Fixture.small(id: "r03-g12-play-other"))
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .swap(let first, let second, _): .swap(first: first, second: second, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.stalled(1, 2), Self.stalled(35, 36), Self.forked(0, [1, 3]),
            Self.forked(7, [8, 13, 6]),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit stalled:1,2", "failedCommit stalled:35,36",
            "failedCommit forked:0:1,3", "failedCommit forked:7:8,13,6",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func ticksCuesAndCodable() throws {
        let actions: [Action] = [
            Self.sw("r0c2", "r1c2", 3), Self.sw("x", "", 4), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8),
        ]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownSquare, .notAdjacent, .pinnedTile, .sameHue, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeTile, .shakeTile, .lockTile, .dimTile, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The square ids the play accepts are exactly the canonical ids of the open squares.
        let level: Level = try Fixture.small(id: "r03-g12-play-ids")
        for square in 0..<9 {
            let id: String? = NeonMosaicRouteWave.squareID(level, square: square)
            #expect(id != nil, "square \(square)")
            if let id { #expect(NeonMosaicRouteWave.square(level, id: id) == square, "square \(square)") }
        }
        let refused: [String] = [
            "r3c0", "r0c3", "r01c0", "r0c01", "r-1c0", "r+0c0", "R0c0", "r0C0", "r0c0 ", " r0c0", "r0", "c0", "rc",
            "x", "", "r00c0",
        ]
        for id in refused {
            #expect(NeonMosaicRouteWave.square(level, id: id) == nil, "\(id)")
            var play: Play = Play(level: level)
            #expect(play.apply(Self.sw(id, "r0c2", 0)) == .failure(ActionRejected(reason: .unknownSquare)), "\(id)")
            #expect(play.apply(Self.sw("r0c2", id, 0)) == .failure(ActionRejected(reason: .unknownSquare)), "\(id)")
        }
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
