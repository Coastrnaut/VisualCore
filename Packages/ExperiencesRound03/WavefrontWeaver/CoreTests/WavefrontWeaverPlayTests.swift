// WavefrontWeaverPlayTests — feature R03-G18-01 T-R03G1801-011 (agent C) (FR-R03G1801-008, 009, 011; User Stories 2 and
// 4; SC-R03G1801-003, 005; spec §Replay, invalid actions, UI and limits and its edge cases;
// contracts/wavefront-weaver-core.md). The play of a Wavefront Weaver level: a fixed script of 111 actions (74 on
// `r03-g18-fx-small`, 26 on `r03-g18-line` and 11 on counterexample 1 `r03-g18-cx-parity`) gives exactly the expected
// states and rejections — all 10 rejection reasons, each with the cue of spec §Replay, invalid actions, every rejection
// leaving the play and its fingerprint unchanged: `unknownSource` for `s2`, `s01`, `x`, the empty id and `s3` on the
// fixture and `s1` on a one-source level; `badDirection` for axes 6 and −1 and turns 0 and 2; `anchoredSource` for a
// move of `r03-g18-line`'s anchored source; `lockedPhase` for a turn of `s0` on the fixture; `blockedCell` for the
// rock, the other source and the lattice edge; `budgetExhausted`; `levelEnded` for a move, turn, undo, redo, restart
// and commit after `solved` and after `impossible`; `staleTick` for an equal tick, a lower tick and a negative first
// tick; `nothingToUndo`; `nothingToRedo` — and the validation order (ended, stale, source, direction, anchor or lock,
// blocked cell, budget); US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the commit outcomes (solved after the 4-step
// witness s1 +y twice, s1 turn +1 twice; a failed commit that leaves the state, the steps and the undo and redo lists
// unchanged and play open; a commit with the budget spent; a repeated commit with the same judgement; `impossible` on a
// `certifiedImpossible` level); a move that sets the forbidden cell burning is accepted and judged at commit only; a
// move or turn costs 1 step, the other actions none; undo, redo and restart restore exact fingerprints (18 cases); the
// same accepted actions on different ticks give the same fingerprints. The SHA-256 of the script's fingerprints, each
// followed by LF, is pinned (FR-R03G1801-011): "RECORD" until two host runs agree; the fixture file's `checkPin` then
// prints the value and records an issue; the lead pins the value after two host runs agree.
//
// Every state, judgement and rejection below was computed by agent C's Python play model on top of the lead's model.py
// (2026-12-23); that model predicts the script chain 449d4350740d1868516ca42434a0f37dd2eed3c63f94bdef5867907d4c4ad880
// if the level fingerprints equal pins.py's (not pinned blindly: compared with the first host run).
//
// ASSUMPTIONS (agent B writes the fixtures, the level and the field in parallel; names per the brief's binding fixture
// API and contracts/wavefront-weaver-core.md, read only through `WeaverPlayFixture` below and the field calls):
// `WeaverFixtures.fxSmall()`, `.line()`, `.cxParity()`, `.tall()`, `.slab()`, `.cube()` throw `WavefrontWeaverError`;
// `WeaverFixtures.state(_:_:)`, `.plainJudge(_:_:)` and `.plainIsNode(_:_:cell:)`; `WavefrontWeaverField.source(_:id:)`
// returns k for the canonical `s<k>` of every source 0 … n − 1 (anchored and locked sources included) and nil for any
// other text, `sourceID(_:source:)` inverts it; `readout(_:_:).forbidden` lists `WeaveMarkState`s.
//
// Fixture levels (cells x,y,z; phases in twelfths; a state line lists `<x>,<y>,<z>p<φ>` per source):
// - `r03-g18-fx-small`: 3 × 3 × 2, λ 3; s0 (0,0,1) p4 movable, locked; s1 (2,0,0) p10 movable, tunable; rock (0,1,1);
//   targets (2,2,0), (0,1,0), (1,1,1); forbidden (2,1,1); budget 10. Every state the tests visit is
//   `unwoven(missing: [0, 1, 2], burning: [])` except the solution `0,0,1p4;2,2,0p0` (woven) and `1,0,1p4;2,1,0p8`
//   (`unwoven(missing: [0, 1, 2], burning: [0])`).
// - `r03-g18-line`: 3 × 1 × 1, λ 3; s0 (0,0,0) p0 anchored, tunable; target (2,0,0); budget 5; phase 4 weaves.
// - `r03-g18-cx-parity`: 3 × 1 × 1, λ 2; s0 (0,0,0) p0 movable, tunable; targets (1,0,0), (2,0,0); budget 10;
//   certified impossible.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

/// The fixture levels of the play tests (file header); the only place that names agent B's fixture API.
private enum WeaverPlayFixture {
    typealias Level = WavefrontWeaverLevel

    /// `r03-g18-fx-small` (agent B's shared fixture).
    static func small() throws -> Level { try WeaverFixtures.fxSmall() }
    /// `r03-g18-line`: one anchored, tunable source (agent B's shared fixture).
    static func line() throws -> Level { try WeaverFixtures.line() }
    /// Counterexample 1, certified impossible (agent B's shared fixture).
    static func parity() throws -> Level { try WeaverFixtures.cxParity() }
    /// The certified-impossible fixtures `r03-g18-tall`, `r03-g18-slab` and `r03-g18-cube`.
    static func impossibles() throws -> [Level] {
        [try WeaverFixtures.tall(), try WeaverFixtures.slab(), try WeaverFixtures.cube()]
    }
    /// A state from cells as [x, y, z] and phases (agent B's shared builder).
    static func state(_ cells: [[Int]], _ phases: [Int]) -> WeaveState { WeaverFixtures.state(cells, phases) }
    /// The independent judgement text of `state` (agent B's plain evaluation; physical).
    static func plainJudge(_ level: Level, _ state: WeaveState) -> String { WeaverFixtures.plainJudge(level, state) }
    /// Whether `cell` is a node, by agent B's plain evaluation.
    static func plainIsNode(_ level: Level, _ state: WeaveState, _ cell: [Int]) -> Bool {
        WeaverFixtures.plainIsNode(level, state, cell: cell)
    }
    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ actual: String, _ pinned: String) {
        WeaverFixtures.checkPin("play-chain", actual, pinned)
    }
}

@Suite struct WavefrontWeaverPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1801-011, FR-R03G1801-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "449d4350740d1868516ca42434a0f37dd2eed3c63f94bdef5867907d4c4ad880"

    typealias Action = WavefrontWeaverAction
    typealias Play = WavefrontWeaverPlay
    typealias Outcome = WavefrontWeaverPlay.Outcome
    typealias Level = WavefrontWeaverLevel
    typealias Field = WavefrontWeaverField
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    private typealias Fixture = WeaverPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the state line, steps spent, outcome and last tick.
        case state(line: String, moves: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A move of the source `source` along the axis of raw value `axis` on `tick`.
    static func mv(_ source: String, _ axis: Int, _ tick: Int) -> Action {
        .move(source: source, axis: axis, tick: tick)
    }

    /// A turn of the source `source`'s phase by `direction` on `tick`.
    static func tn(_ source: String, _ direction: Int, _ tick: Int) -> Action {
        .turn(source: source, direction: direction, tick: tick)
    }

    /// The failed-commit outcome of an unwoven contour with these missing targets and burning forbidden cells.
    static func uw(_ missing: [Int], _ burning: [Int]) -> Outcome {
        .failedCommit(.unwoven(missing: missing, burning: burning))
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ line: String, _ moves: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(line: line, moves: moves, outcome: outcome, tick: tick))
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

    /// The start line of fx-small.
    static let smallStart: String = "0,0,1p4;2,0,0p10"
    /// The only woven state of fx-small.
    static let smallSolution: String = "0,0,1p4;2,2,0p0"
    /// The fx-small state whose forbidden cell (2,1,1) burns: s0 +x, s1 +y, s1 turn −1 twice.
    static let burning: String = "1,0,1p4;2,1,0p8"
    /// The judgement of every fx-small state the tests visit except the solution and `burning`.
    static let allMissing: WeaveJudgement = .unwoven(missing: [0, 1, 2], burning: [])

    /// The fx-small witness (s1 +y twice, s1 turn +1 twice) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [mv("s1", 1, tick), mv("s1", 1, tick + 1), tn("s1", 1, tick + 2), tn("s1", 1, tick + 3)]
    }

    /// The fixed script on fx-small (budget 10). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown sources (a source past the last, a leading zero, other text, an
    /// empty id); bad directions (axes 6 and −1, turns 0 and 2); the locked phase; direction before lock and before
    /// the cell; blocked cells (the rock, the edge twice); source before direction; stale before source; s1 +y and −y
    /// back (US2 AS1), s1 −x twice to the far corner, s0 −z onto s1 and s1 −x off the edge refused; a failed commit;
    /// two undos and a redo; redo cleared by a new turn; a restart; four steps that set the forbidden cell burning and
    /// their failed commit; a restart and the witness with a failed commit one step short; six more steps spending the
    /// budget one step off the solution; a failed commit with the budget spent, repeated; the budget refused, the
    /// blocked cell, lock and source reported before it; undo, redo and undo back to the solution; a stale tick; the
    /// solving commit and the level-ended refusals of every action kind (ended before stale and source).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "0,0,1p4;2,0,0p10", 0, uw([0, 1, 2], []), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(mv("s2", 1, 1), .unknownSource, .shakeSource))
        r.append(reject(mv("s01", 1, 1), .unknownSource, .shakeSource))
        r.append(reject(mv("x", 1, 1), .unknownSource, .shakeSource))
        r.append(reject(tn("s2", 1, 1), .unknownSource, .shakeSource))
        r.append(reject(tn("", 1, 1), .unknownSource, .shakeSource))
        r.append(reject(mv("s1", 6, 1), .badDirection, .shakeSource))
        r.append(reject(mv("s1", -1, 1), .badDirection, .shakeSource))
        r.append(reject(tn("s1", 0, 1), .badDirection, .shakeSource))
        r.append(reject(tn("s1", 2, 1), .badDirection, .shakeSource))
        r.append(reject(tn("s0", 1, 1), .lockedPhase, .lockSource))
        r.append(reject(tn("s0", -1, 1), .lockedPhase, .lockSource))
        r.append(reject(tn("s0", 2, 1), .badDirection, .shakeSource))
        r.append(reject(mv("s0", 6, 1), .badDirection, .shakeSource))
        r.append(reject(mv("s0", 1, 1), .blockedCell, .bumpCell))
        r.append(reject(mv("s1", 4, 1), .blockedCell, .bumpCell))
        r.append(reject(mv("s1", 0, 1), .blockedCell, .bumpCell))
        r.append(reject(mv("s2", 9, 1), .unknownSource, .shakeSource))
        r.append(reject(mv("x", 6, 0), .staleTick, .none))
        r.append(accept(mv("s1", 1, 1), "0,0,1p4;2,1,0p10", 1, .open, 1))
        r.append(accept(mv("s1", 4, 2), "0,0,1p4;2,0,0p10", 2, .open, 2))
        r.append(accept(mv("s1", 3, 3), "0,0,1p4;1,0,0p10", 3, .open, 3))
        r.append(accept(mv("s1", 3, 4), "0,0,1p4;0,0,0p10", 4, .open, 4))
        r.append(reject(mv("s0", 5, 5), .blockedCell, .bumpCell))
        r.append(reject(mv("s1", 3, 5), .blockedCell, .bumpCell))
        r.append(accept(.commit(tick: 5), "0,0,1p4;0,0,0p10", 4, uw([0, 1, 2], []), 5))
        r.append(accept(.undo(tick: 6), "0,0,1p4;1,0,0p10", 3, .open, 6))
        r.append(accept(.undo(tick: 7), "0,0,1p4;2,0,0p10", 2, .open, 7))
        r.append(accept(.redo(tick: 8), "0,0,1p4;1,0,0p10", 3, .open, 8))
        r.append(accept(tn("s1", 1, 9), "0,0,1p4;1,0,0p11", 4, .open, 9))
        r.append(reject(.redo(tick: 10), .nothingToRedo, .none))
        r.append(accept(.restart(tick: 10), "0,0,1p4;2,0,0p10", 0, .open, 10))
        r.append(accept(mv("s0", 0, 11), "1,0,1p4;2,0,0p10", 1, .open, 11))
        r.append(accept(mv("s1", 1, 12), "1,0,1p4;2,1,0p10", 2, .open, 12))
        r.append(accept(tn("s1", -1, 13), "1,0,1p4;2,1,0p9", 3, .open, 13))
        r.append(accept(tn("s1", -1, 14), "1,0,1p4;2,1,0p8", 4, .open, 14))
        r.append(accept(.commit(tick: 15), "1,0,1p4;2,1,0p8", 4, uw([0, 1, 2], [0]), 15))
        r.append(accept(.restart(tick: 16), "0,0,1p4;2,0,0p10", 0, .open, 16))
        r.append(accept(mv("s1", 1, 17), "0,0,1p4;2,1,0p10", 1, .open, 17))
        r.append(accept(mv("s1", 1, 18), "0,0,1p4;2,2,0p10", 2, .open, 18))
        r.append(accept(tn("s1", 1, 19), "0,0,1p4;2,2,0p11", 3, .open, 19))
        r.append(accept(.commit(tick: 20), "0,0,1p4;2,2,0p11", 3, uw([0, 1, 2], []), 20))
        r.append(accept(tn("s1", 1, 21), "0,0,1p4;2,2,0p0", 4, .open, 21))
        r.append(accept(tn("s1", 1, 22), "0,0,1p4;2,2,0p1", 5, .open, 22))
        r.append(accept(tn("s1", -1, 23), "0,0,1p4;2,2,0p0", 6, .open, 23))
        r.append(accept(tn("s1", 1, 24), "0,0,1p4;2,2,0p1", 7, .open, 24))
        r.append(accept(tn("s1", -1, 25), "0,0,1p4;2,2,0p0", 8, .open, 25))
        r.append(accept(tn("s1", 1, 26), "0,0,1p4;2,2,0p1", 9, .open, 26))
        r.append(accept(mv("s1", 4, 27), "0,0,1p4;2,1,0p1", 10, .open, 27))
        r.append(accept(.commit(tick: 28), "0,0,1p4;2,1,0p1", 10, uw([0, 1, 2], []), 28))
        r.append(accept(.commit(tick: 29), "0,0,1p4;2,1,0p1", 10, uw([0, 1, 2], []), 29))
        r.append(reject(tn("s1", 1, 30), .budgetExhausted, .flashBudget))
        r.append(reject(mv("s1", 1, 30), .budgetExhausted, .flashBudget))
        r.append(reject(mv("s1", 0, 30), .blockedCell, .bumpCell))
        r.append(reject(mv("s0", 1, 30), .blockedCell, .bumpCell))
        r.append(reject(tn("s0", 1, 30), .lockedPhase, .lockSource))
        r.append(reject(mv("s1", 3, 30), .budgetExhausted, .flashBudget))
        r.append(reject(mv("s3", 1, 30), .unknownSource, .shakeSource))
        r.append(accept(.undo(tick: 30), "0,0,1p4;2,2,0p1", 9, .open, 30))
        r.append(accept(.undo(tick: 31), "0,0,1p4;2,2,0p0", 8, .open, 31))
        r.append(accept(.redo(tick: 32), "0,0,1p4;2,2,0p1", 9, .open, 32))
        r.append(accept(.undo(tick: 33), "0,0,1p4;2,2,0p0", 8, .open, 33))
        r.append(reject(.commit(tick: 33), .staleTick, .none))
        r.append(accept(.commit(tick: 34), "0,0,1p4;2,2,0p0", 8, .solved, 34))
        r.append(reject(mv("s1", 4, 35), .levelEnded, .none))
        r.append(reject(tn("s1", 1, 35), .levelEnded, .none))
        r.append(reject(.undo(tick: 35), .levelEnded, .none))
        r.append(reject(.redo(tick: 35), .levelEnded, .none))
        r.append(reject(.restart(tick: 36), .levelEnded, .none))
        r.append(reject(.commit(tick: 36), .levelEnded, .none))
        r.append(reject(tn("x", 0, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g18-line` (s0 anchored, budget 5): the anchored source refused,
    /// direction before anchor, a second source on a one-source level; the phase turned down five times spending the
    /// budget, a failed commit, the budget refused (anchor and direction before it); an undo, an undone restart, a
    /// restart that clears redo; the phase up four times to 4, the solving commit and the level-ended refusals.
    static func lineScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(mv("s0", 0, 0), .anchoredSource, .lockSource))
        r.append(reject(mv("s0", 6, 0), .badDirection, .shakeSource))
        r.append(reject(mv("s1", 0, 0), .unknownSource, .shakeSource))
        r.append(reject(tn("s1", 1, 0), .unknownSource, .shakeSource))
        r.append(reject(mv("s0", 3, 0), .anchoredSource, .lockSource))
        r.append(accept(tn("s0", -1, 0), "0,0,0p11", 1, .open, 0))
        r.append(accept(tn("s0", -1, 1), "0,0,0p10", 2, .open, 1))
        r.append(accept(tn("s0", -1, 2), "0,0,0p9", 3, .open, 2))
        r.append(accept(tn("s0", -1, 3), "0,0,0p8", 4, .open, 3))
        r.append(accept(tn("s0", -1, 4), "0,0,0p7", 5, .open, 4))
        r.append(accept(.commit(tick: 5), "0,0,0p7", 5, uw([0], []), 5))
        r.append(reject(tn("s0", 1, 6), .budgetExhausted, .flashBudget))
        r.append(reject(mv("s0", 0, 6), .anchoredSource, .lockSource))
        r.append(reject(tn("s0", 2, 6), .badDirection, .shakeSource))
        r.append(accept(.undo(tick: 6), "0,0,0p8", 4, .open, 6))
        r.append(accept(.restart(tick: 7), "0,0,0p0", 0, .open, 7))
        r.append(accept(.undo(tick: 8), "0,0,0p8", 4, .open, 8))
        r.append(accept(.restart(tick: 9), "0,0,0p0", 0, .open, 9))
        r.append(reject(.redo(tick: 10), .nothingToRedo, .none))
        r.append(accept(tn("s0", 1, 10), "0,0,0p1", 1, .open, 10))
        r.append(accept(tn("s0", 1, 11), "0,0,0p2", 2, .open, 11))
        r.append(accept(tn("s0", 1, 12), "0,0,0p3", 3, .open, 12))
        r.append(accept(tn("s0", 1, 13), "0,0,0p4", 4, .open, 13))
        r.append(accept(.commit(tick: 14), "0,0,0p4", 4, .solved, 14))
        r.append(reject(tn("s0", 1, 15), .levelEnded, .none))
        r.append(reject(.restart(tick: 15), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, the
    /// lattice edge, a second source; s0 +x (accepted), the impossible commit and the level-ended refusals (ended
    /// before stale).
    static func parityScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(mv("s0", 3, 0), .blockedCell, .bumpCell))
        r.append(reject(mv("s1", 0, 0), .unknownSource, .shakeSource))
        r.append(accept(mv("s0", 0, 0), "1,0,0p0", 1, .open, 0))
        r.append(accept(.commit(tick: 1), "1,0,0p0", 1, .impossible, 1))
        r.append(reject(mv("s0", 0, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.redo(tick: 2), .levelEnded, .none))
        r.append(reject(.restart(tick: 3), .levelEnded, .none))
        r.append(reject(.commit(tick: 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        [(script(), try Fixture.small()), (lineScript(), try Fixture.line()), (parityScript(), try Fixture.parity())]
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
            case .state(let line, let moves, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.state.line == line, "\(label) action \(index)")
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

    @Test func fixtureStatesAreAsTheTestsAssume() throws {
        let small: Level = try Fixture.small()
        #expect(small.startState.line == Self.smallStart)
        #expect(small.budget == 10)
        #expect(small.anchored.isEmpty)
        #expect(small.locked == [0])
        #expect(small.sourceCells.count == 2)
        #expect(!small.certifiedImpossible)
        let cells: [[[Int]]] = [
            [[0, 0, 1], [2, 0, 0]], [[0, 0, 1], [2, 2, 0]], [[1, 0, 1], [2, 1, 0]], [[0, 0, 1], [2, 2, 0]],
            [[0, 0, 1], [2, 1, 0]], [[1, 0, 1], [2, 1, 0]], [[0, 0, 1], [0, 0, 0]], [[0, 0, 1], [2, 0, 0]],
        ]
        let phases: [[Int]] = [[4, 10], [4, 0], [4, 8], [4, 1], [4, 1], [4, 9], [4, 10], [4, 8]]
        let judgements: [WeaveJudgement] = [
            Self.allMissing, .woven, .unwoven(missing: [0, 1, 2], burning: [0]), Self.allMissing, Self.allMissing,
            Self.allMissing, Self.allMissing, Self.allMissing,
        ]
        for index in 0..<cells.count {
            let state: WeaveState = Fixture.state(cells[index], phases[index])
            #expect(Field.judge(small, state) == judgements[index], "\(index)")
            #expect(Field.physicalJudge(small, state) == judgements[index], "\(index)")
            #expect(Fixture.plainJudge(small, state) == judgements[index].canonicalText, "\(index)")
        }
        #expect(Fixture.state(cells[1], phases[1]).line == Self.smallSolution)
        #expect(Fixture.state(cells[2], phases[2]).line == Self.burning)
        let line: Level = try Fixture.line()
        #expect(line.budget == 5)
        #expect(line.anchored == [0])
        #expect(line.locked.isEmpty)
        #expect(line.startState.line == "0,0,0p0")
        #expect(Field.judge(line, line.startState) == .unwoven(missing: [0], burning: []))
        #expect(Field.judge(line, Fixture.state([[0, 0, 0]], [4])) == .woven)
        let parity: Level = try Fixture.parity()
        #expect(parity.certifiedImpossible)
        #expect(parity.budget == 10)
        #expect(parity.startState.line == "0,0,0p0")
        #expect(Field.judge(parity, parity.startState) == .impossible)
        #expect(Field.physicalJudge(parity, parity.startState) == .unwoven(missing: [0], burning: []))
        let moved: WeaveState = Fixture.state([[1, 0, 0]], [0])
        #expect(Field.judge(parity, moved) == .impossible)
        #expect(Field.physicalJudge(parity, moved) == .unwoven(missing: [1], burning: []))
    }

    @Test func startState() throws {
        let level: Level = try Fixture.small()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.state == level.startState)
        #expect(play.state.line == Self.smallStart)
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
        #expect(parts[0].0.count == 74)
        #expect(parts[1].0.count == 26)
        #expect(parts[2].0.count == 11)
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
        #expect(total == 111)
        #expect(total >= 40)
        #expect(rejections == 59)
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
        #expect(total == 111)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        Fixture.checkPin(digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1SourceMovesUpAndBackForOneStepEach() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.mv("s1", LatticeAxis.plusY.rawValue, 0)) == .success(.open))
        #expect(play.state.positions[1] == GridPoint(x: 2, y: 1, z: 0))
        #expect(play.state.positions[0] == GridPoint(x: 0, y: 0, z: 1))
        #expect(play.state.phases == [4, 10])
        #expect(play.moves == 1)
        #expect(play.apply(Self.mv("s1", LatticeAxis.minusY.rawValue, 1)) == .success(.open))
        #expect(play.state.positions[1] == GridPoint(x: 2, y: 0, z: 0))
        #expect(play.state == level.startState)
        #expect(play.moves == 2)
        // The same state with other steps spent has another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every move and turn of the start (7 of them) changes exactly one source by one step for one step spent.
        let actions: [Action] = [
            Self.mv("s0", 0, 0), Self.mv("s0", 5, 0), Self.mv("s1", 1, 0), Self.mv("s1", 2, 0), Self.mv("s1", 3, 0),
            Self.tn("s1", 1, 0), Self.tn("s1", -1, 0),
        ]
        let after: [String] = [
            "1,0,1p4;2,0,0p10", "0,0,0p4;2,0,0p10", "0,0,1p4;2,1,0p10", "0,0,1p4;2,0,1p10", "0,0,1p4;1,0,0p10",
            "0,0,1p4;2,0,0p11", "0,0,1p4;2,0,0p9",
        ]
        #expect(Field.moves(level, level.startState).count == 7)
        for index in 0..<actions.count {
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(actions[index])
            #expect(result == .success(.open), "\(actions[index])")
            #expect(one.state.line == after[index], "\(actions[index])")
            #expect(one.moves == 1, "\(actions[index])")
        }
        // The dial wraps both ways: 10 + 2 = 0 and 0 − 1 = 11.
        var dial: Play = Play(level: level)
        _ = dial.apply(Self.tn("s1", 1, 0))
        _ = dial.apply(Self.tn("s1", 1, 1))
        #expect(dial.state.phases == [4, 0])
        _ = dial.apply(Self.tn("s1", -1, 2))
        #expect(dial.state.phases == [4, 11])
    }

    @Test func us2AS2FiveRefusalsLeaveTheStateUnchanged() throws {
        var play: Play = Play(level: try Fixture.small())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [
            Self.mv("s1", LatticeAxis.minusY.rawValue, 1), Self.mv("s0", LatticeAxis.plusY.rawValue, 1),
            Self.tn("s0", 1, 1), Self.mv("s2", 0, 1), Self.mv("s1", 6, 1), Self.tn("s1", 2, 1),
        ]
        let reasons: [Reason] = [.blockedCell, .blockedCell, .lockedPhase, .unknownSource, .badDirection, .badDirection]
        let cues: [Cue] = [.bumpCell, .bumpCell, .lockSource, .shakeSource, .shakeSource, .shakeSource]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == cues[index], "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // Another source blocks: s1 −x twice to (0,0,0), then s0 −z onto it.
        _ = play.apply(Self.mv("s1", 3, 1))
        _ = play.apply(Self.mv("s1", 3, 2))
        #expect(play.state.line == "0,0,1p4;0,0,0p10")
        let cornered: Play = play
        #expect(play.apply(Self.mv("s0", 5, 3)) == .failure(ActionRejected(reason: .blockedCell)))
        #expect(play.apply(Self.mv("s1", 2, 3)) == .failure(ActionRejected(reason: .blockedCell)))
        #expect(play == cornered)
        // The anchored source of `r03-g18-line` refuses every axis; its dial still turns.
        var line: Play = Play(level: try Fixture.line())
        let lineBefore: Play = line
        for axis in 0..<6 {
            let result: Result<Outcome, ActionRejected> = line.apply(Self.mv("s0", axis, 0))
            #expect(result == .failure(ActionRejected(reason: .anchoredSource)), "axis \(axis)")
            #expect(Self.rejection(result)?.cue == .lockSource, "axis \(axis)")
            #expect(line == lineBefore, "axis \(axis)")
        }
        #expect(line.apply(Self.tn("s0", 1, 0)) == .success(.open))
    }

    @Test func us2UnknownSourcesAndBadDirectionsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.small())
        let smallBefore: Play = small
        let ids: [String] = [
            "s2", "s3", "s9", "s10", "s01", "s00", "s-1", "s+1", "S1", "s 1", "s1 ", " s1", "s", "x", "", "s1s0", "1",
            "source1", "t1", "s１",
        ]
        for id in ids {
            let actions: [Action] = [Self.mv(id, 1, 1), Self.mv(id, 9, 1), Self.tn(id, 1, 1), Self.tn(id, 5, 1)]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownSource)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeSource, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Axes outside 0 … 5 on a movable source and the locked one (direction before the cell).
        let axes: [Int] = [6, -1, 7, 100, Int.max, Int.min]
        for axis in axes {
            for source in ["s0", "s1"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.mv(source, axis, 1))
                #expect(result == .failure(ActionRejected(reason: .badDirection)), "\(source) \(axis)")
                #expect(Self.rejection(result)?.cue == .shakeSource, "\(source) \(axis)")
                #expect(small == smallBefore, "\(source) \(axis)")
            }
        }
        // Turns other than +1 or −1 on a tunable and a locked dial (direction before lock).
        let directions: [Int] = [0, 2, -2, 12, Int.max, Int.min]
        for direction in directions {
            for source in ["s0", "s1"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tn(source, direction, 1))
                #expect(result == .failure(ActionRejected(reason: .badDirection)), "\(source) \(direction)")
                #expect(Self.rejection(result)?.cue == .shakeSource, "\(source) \(direction)")
                #expect(small == smallBefore, "\(source) \(direction)")
            }
        }
        // An anchored source with a bad axis is a bad direction, not an anchored source.
        var line: Play = Play(level: try Fixture.line())
        #expect(line.apply(Self.mv("s0", 6, 0)) == .failure(ActionRejected(reason: .badDirection)))
        // A second source on a one-source level.
        var parity: Play = Play(level: try Fixture.parity())
        let parityBefore: Play = parity
        for source in ["s1", "s2", "s01"] {
            let result: Result<Outcome, ActionRejected> = parity.apply(Self.mv(source, 0, 0))
            #expect(result == .failure(ActionRejected(reason: .unknownSource)), "\(source)")
            #expect(parity == parityBefore, "\(source)")
            #expect(parity.fingerprint == parityBefore.fingerprint, "\(source)")
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryMoveAndTurnAndUndoStillWorks() throws {
        let level: Level = try Fixture.small()
        #expect(level.budget == 10)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...10 {
            #expect(play.apply(Self.tn("s1", 1, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.moves == 10)
        #expect(play.state.line == "0,0,1p4;2,0,0p8")
        let before: Play = play
        // Every free move and every turn of the tunable dial is refused for the budget; blocked cells and the locked
        // dial are reported before it.
        var actions: [Action] = []
        for source in ["s0", "s1"] {
            for axis in 0..<6 { actions.append(Self.mv(source, axis, 11)) }
            actions.append(Self.tn(source, 1, 11))
            actions.append(Self.tn(source, -1, 11))
        }
        let reasons: [Reason] = [
            .budgetExhausted, .blockedCell, .blockedCell, .blockedCell, .blockedCell, .budgetExhausted,
            .lockedPhase, .lockedPhase,
            .blockedCell, .budgetExhausted, .budgetExhausted, .budgetExhausted, .blockedCell, .blockedCell,
            .budgetExhausted, .budgetExhausted,
        ]
        #expect(actions.count == reasons.count)
        for index in 0..<actions.count {
            let over: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(over == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(over)?.cue == Cue(reason: reasons[index]), "\(actions[index])")
            #expect(play == before, "\(actions[index])")
        }
        #expect(Cue(reason: .budgetExhausted) == .flashBudget)
        // Commit, undo, redo and restart still work.
        #expect(play.apply(.commit(tick: 11)) == .success(.failedCommit(Self.allMissing)))
        #expect(play.apply(.undo(tick: 12)) == .success(.open))
        #expect(play.moves == 9)
        #expect(play.fingerprint == prints[9])
        #expect(play.state.line == "0,0,1p4;2,0,0p7")
        #expect(play.apply(Self.tn("s1", 1, 13)) == .success(.open))
        #expect(play.fingerprint == prints[10])
        #expect(play.apply(.undo(tick: 14)) == .success(.open))
        #expect(play.apply(.redo(tick: 15)) == .success(.open))
        #expect(play.moves == 10)
        #expect(play.fingerprint == prints[10])
        #expect(play.apply(.restart(tick: 16)) == .success(.open))
        #expect(play.moves == 0)
        #expect(play.fingerprint == prints[0])
    }

    @Test func us4AS1UndoingEveryActionReachesTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        let actions: [Action] = [Self.mv("s1", 1, 1), Self.mv("s0", 0, 2), Self.tn("s1", -1, 3)]
        var prints: [String] = []
        for action in actions {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.state.line == "1,0,1p4;2,1,0p9")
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

    @Test func us4AS2EveryActionAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.small())
        for action in Self.witness(from: 1) { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.state.line == Self.smallSolution)
        #expect(play.moves == 4)
        #expect(play.apply(.commit(tick: 5)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.mv("s1", 4, 6), Self.tn("s1", 1, 6), Self.mv("x", 9, 6), Self.tn("s0", 1, 6), .undo(tick: 6),
            .redo(tick: 6), .restart(tick: 6), .commit(tick: 6), .commit(tick: 2),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesStateMovesAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.small())
        let start: String = play.fingerprint
        _ = play.apply(Self.mv("s1", 1, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.mv("s0", 0, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(.failedCommit(Self.allMissing)))
        #expect(play.state.line == "0,0,1p4;2,1,0p10")
        #expect(play.moves == 1)
        #expect(!play.outcome.hasEnded)
        #expect(play.tick == 4)
        #expect(play.fingerprint != first)
        #expect(play.canUndo)
        #expect(play.canRedo)
        // The redo list survived the commit.
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == second)
        // The undo list holds exactly the two moves: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == start)
        #expect(play.apply(.undo(tick: 8)) == .failure(ActionRejected(reason: .nothingToUndo)))
        // A move after a failed commit is accepted and returns the outcome to open.
        #expect(play.apply(.commit(tick: 9)) == .success(.failedCommit(Self.allMissing)))
        #expect(play.apply(Self.mv("s1", 2, 10)) == .success(.open))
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
        #expect(once == .success(.failedCommit(Self.allMissing)))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every move and turn costs exactly 1 step; the witness spends 4 of the 10 and solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.moves == spent, "\(action)")
        }
        #expect(play.moves == 4)
        #expect(play.state.line == Self.smallSolution)
        #expect(play.apply(.commit(tick: 11)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.moves == 4)

        // A failed commit with the budget spent keeps play open (s1's dial up and down five times).
        var tight: Play = Play(level: level)
        for round in 0..<5 {
            _ = tight.apply(Self.tn("s1", 1, 2 * round))
            _ = tight.apply(Self.tn("s1", -1, 2 * round + 1))
        }
        #expect(tight.moves == 10)
        #expect(tight.state == level.startState)
        #expect(tight.apply(.commit(tick: 10)) == .success(.failedCommit(Self.allMissing)))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.mv("s1", 1, 11)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 11)) == .success(.failedCommit(Self.allMissing)))
        #expect(tight.apply(.undo(tick: 12)) == .success(.open))
        #expect(tight.moves == 9)
        #expect(tight.state.line == "0,0,1p4;2,0,0p11")
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let level: Level = try Fixture.parity()
        #expect(level.certifiedImpossible)
        // At the start and after each allowed move or turn of the start (s0 +x, turn +1, turn −1).
        var starts: [Play] = [Play(level: level)]
        let actions: [Action] = [Self.mv("s0", 0, 0), Self.tn("s0", 1, 0), Self.tn("s0", -1, 0)]
        #expect(Field.moves(level, level.startState).count == actions.count)
        for action in actions {
            var play: Play = Play(level: level)
            #expect(play.apply(action) == .success(.open), "\(action)")
            starts.append(play)
        }
        #expect(starts.count == 4)
        var commits: Int = 0
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.outcome.canonicalText == "impossible")
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(Self.mv("s0", 0, 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(.commit(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 4)
        // The other certified-impossible fixtures report impossible at their start too.
        for other in try Fixture.impossibles() {
            #expect(other.certifiedImpossible, "\(other.id)")
            var play: Play = Play(level: other)
            #expect(play.apply(.commit(tick: 0)) == .success(.impossible), "\(other.id)")
            #expect(play.apply(.restart(tick: 1)) == .failure(ActionRejected(reason: .levelEnded)), "\(other.id)")
        }
    }

    @Test func moveThatSetsAForbiddenCellBurningIsAcceptedAndJudgedAtCommit() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        let actions: [Action] = [Self.mv("s0", 0, 0), Self.mv("s1", 1, 1), Self.tn("s1", -1, 2), Self.tn("s1", -1, 3)]
        for action in actions { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.state.line == Self.burning)
        #expect(play.moves == 4)
        #expect(Fixture.plainIsNode(level, play.state, [2, 1, 1]))
        #expect(Field.readout(level, play.state).forbidden == [.burning])
        let burnt: WeaveJudgement = .unwoven(missing: [0, 1, 2], burning: [0])
        #expect(Field.physicalJudge(level, play.state) == burnt)
        #expect(play.apply(.commit(tick: 4)) == .success(.failedCommit(burnt)))
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit:unwoven:0,1,2:0")
        // One more turn quiets the forbidden cell again; accepted for one step.
        #expect(play.apply(Self.tn("s1", -1, 5)) == .success(.open))
        #expect(!Fixture.plainIsNode(level, play.state, [2, 1, 1]))
        #expect(play.apply(.commit(tick: 6)) == .success(.failedCommit(Self.allMissing)))
        #expect(play.moves == 5)
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.mv("s1", 1, 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a move
        #expect(play.moves == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the move
        cases += 1
        _ = play.apply(Self.mv("s0", 0, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tn("s1", -1, 5))
        let a3: String = play.fingerprint
        #expect(play.state.line == "1,0,1p4;2,1,0p9")
        #expect(play.apply(Self.tn("s0", 1, 6)) == .failure(ActionRejected(reason: .lockedPhase)))
        #expect(play.fingerprint == a3)  // 3: a locked turn changes nothing
        cases += 1
        #expect(play.apply(Self.mv("s1", 0, 6)) == .failure(ActionRejected(reason: .blockedCell)))
        #expect(play.fingerprint == a3)  // 4: a blocked move changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a2)  // 5: undo of the turn
        #expect(play.moves == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == a3)  // 6: redo of it
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == .failedCommit(Self.allMissing))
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
        _ = play.apply(Self.mv("s1", 1, 20))
        #expect(play.state.line == "1,0,1p4;2,2,0p9")
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 14: by a move
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == a3)  // 15: undo of the move that cleared redo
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
            Self.mv("s1", 1, 0), .commit(tick: 0), Self.mv("s0", 0, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tn("s1", 1, 0), .commit(tick: 0),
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
        #expect(first.state == second.state)
        #expect(first.state.line == "1,0,1p4;2,1,0p11")
        #expect(first.moves == 3)
        #expect(first.outcome == .failedCommit(Self.allMissing))
        // State, steps and outcome each change the fingerprint.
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
        // Another level has another fingerprint.
        let other: Play = Play(level: try Fixture.line())
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .move(let source, let axis, _): .move(source: source, axis: axis, tick: tick)
        case .turn(let source, let direction, _): .turn(source: source, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.uw([0, 1, 2], []), Self.uw([0, 1, 2], [0]), Self.uw([], [0]),
            Self.uw([1], []), .failedCommit(.unwoven(missing: [0], burning: [1, 3])),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:unwoven:0,1,2:", "failedCommit:unwoven:0,1,2:0",
            "failedCommit:unwoven::0", "failedCommit:unwoven:1:", "failedCommit:unwoven:0:1,3",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func ticksCuesIdsAndCodable() throws {
        let actions: [Action] = [
            Self.mv("s1", 2, 2), Self.tn("s1", 1, 3), Self.tn("x", 0, 4), .undo(tick: 5), .redo(tick: 6),
            .restart(tick: 7), .commit(tick: 8),
        ]
        let ticks: [Int] = [2, 3, 4, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownSource, .badDirection, .anchoredSource, .lockedPhase, .blockedCell,
            .budgetExhausted, .nothingToUndo, .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [
            .none, .none, .shakeSource, .shakeSource, .lockSource, .lockSource, .bumpCell, .flashBudget, .none, .none,
        ]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The source ids the play accepts are exactly the canonical ids of sources 0 and 1.
        let level: Level = try Fixture.small()
        let names: [String] = ["s0", "s1"]
        let expected: [Reason?] = [.lockedPhase, nil]
        for source in 0..<names.count {
            #expect(Field.sourceID(level, source: source) == names[source], "source \(source)")
            #expect(Field.source(level, id: names[source]) == source, "source \(source)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tn(names[source], 1, 0))
            #expect(Self.rejection(result)?.reason == expected[source], "source \(source)")
        }
        #expect(Field.sourceID(level, source: 2) == nil)
        #expect(Field.sourceID(level, source: -1) == nil)
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
