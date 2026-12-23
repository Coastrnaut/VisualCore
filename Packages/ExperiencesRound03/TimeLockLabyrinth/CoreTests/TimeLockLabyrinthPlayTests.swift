// TimeLockLabyrinthPlayTests — feature R03-G20-01 T-R03G2001-008 (agent B) (FR-R03G2001-008, 009, 011; User Stories
// 2 and 4; SC-R03G2001-003, 005; spec §Replay, invalid actions, UI and limits and its edge cases;
// contracts/time-lock-labyrinth-core.md). The play of a Time-Lock Labyrinth level: a fixed script of 80 actions (46 on
// `r03-g20-fx-small`, 23 on `r03-g20-locked` and 11 on counterexample 1 `r03-g20-cx-swap`) gives exactly the expected
// patterns and rejections — all 8 rejection reasons, each with the cue of spec §Replay, invalid actions, every
// rejection leaving the play and its fingerprint unchanged: `unknownGate` for `g3`, `g01`, `x` and the empty id;
// `badSlot` for slots 4 and −1 (and 3 on a loop of 3, 2 on a loop of 2); `lockedGate` for `g1` on `r03-g20-locked`;
// `budgetExhausted`; `levelEnded` for a toggle, undo, redo, restart and commit after `solved` and after `impossible`;
// `staleTick` for an equal tick, a lower tick and a negative first tick; `nothingToUndo`; `nothingToRedo` — and the
// validation order (ended, stale, gate, slot, lock, budget); US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the
// commit outcomes (solved after the 3-edit witness g0 slot 3, g1 slot 0, g2 slot 2; a failed commit that leaves the
// patterns, the edits and the undo and redo lists unchanged and play open; a commit with the budget spent; a repeated
// commit with the same judgement; `impossible` on a `certifiedImpossible` level); a toggle that makes the traveler
// caught is accepted and judged at commit only; a toggle costs 1 edit, the other actions none; undo, redo and restart
// restore exact fingerprints (18 cases, among them an undone restart, a restart at the start, redo cleared by a new
// toggle and by a restart); the same accepted actions on different ticks give the same fingerprints. The SHA-256 of
// the script's fingerprints, each followed by LF, is pinned (FR-R03G2001-011): "RECORD" until two host runs agree;
// `LabyrinthFixtures.checkPin` then prints the value and records an issue.
//
// Every pattern line, judgement and rejection below was computed by agent B's Python play model on top of the lead's
// model.py (2026-12-23); that model predicts the script chain
// 844b818cfef71c8028f58b1738706586e36d474d74f5d97b82c628a8fdf757ea if the level fingerprints equal research S7's
// (not pinned blindly: compared with the first host run).
//
// ASSUMPTIONS (agent A writes the fixtures, the level and the run in parallel; names per the brief's binding fixture
// API and contracts/time-lock-labyrinth-core.md): `LabyrinthFixtures.fxSmall()`, `.locked()`, `.cxSwap()`,
// `.cxHold()` throw `TimeLockLabyrinthError`; `.plainJudge(_:_:)`, `.plainToggled(_:gate:slot:)`, `.patterns(_:)`,
// `.checkPin(_:_:_:)`; `TimeLockLabyrinthRun.gate(_:id:)` returns k for the canonical `g<k>` of every gate
// 0 … g − 1 (locked gates included) and nil for any other text, `gateID(_:gate:)` inverts it.
//
// Fixture levels (a patterns line lists each gate's slots as digits, 1 open, gates joined by `|`):
// - `r03-g20-fx-small`: 3 gates, loop 4, budget 6, nothing locked, start `0000|0000|0000` (`stranded`); the nearest
//   escaping patterns `0001|1000|0010` (`escaped:15`); `0001|0000|0000` is `stranded` (the traveler waits at gate 1).
// - `r03-g20-locked`: 3 gates, loop 3, budget 5, g1 locked open in slots 1 and 2, start `000|011|000` (`stranded`);
//   `001|011|010` is `escaped:9`.
// - `r03-g20-cx-swap`: 1 gate, loop 2, budget 4, certified impossible; start physically `caught:3:0` (a swap).
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

@Suite struct TimeLockLabyrinthPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G2001-008, FR-R03G2001-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue. Agent B's model predicts 844b818c… (file header).
    static let pinnedScriptChain: String = "844b818cfef71c8028f58b1738706586e36d474d74f5d97b82c628a8fdf757ea"

    typealias Action = TimeLockLabyrinthAction
    typealias Play = TimeLockLabyrinthPlay
    typealias Outcome = TimeLockLabyrinthPlay.Outcome
    typealias Level = TimeLockLabyrinthLevel
    typealias Run = TimeLockLabyrinthRun
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    typealias Fixture = LabyrinthFixtures

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the patterns line, edits spent, outcome and last tick.
        case state(line: String, edits: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A toggle of gate `gate` in `slot` on `tick`.
    static func tg(_ gate: String, _ slot: Int, _ tick: Int) -> Action {
        .toggle(gate: gate, slot: slot, tick: tick)
    }

    /// The failed-commit outcome of `judgement`.
    static func fc(_ judgement: LabyrinthJudgement) -> Outcome {
        .failedCommit(judgement)
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ line: String, _ edits: Int, _ outcome: Outcome,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(line: line, edits: edits, outcome: outcome, tick: tick))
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
    static let smallStart: String = "0000|0000|0000"
    /// The nearest escaping patterns of fx-small (3 edits).
    static let smallSolution: String = "0001|1000|0010"
    /// The judgement of fx-small's start (and of every single toggle of it).
    static let startStranded: LabyrinthJudgement = .stranded

    /// The fx-small witness (g0 slot 3, g1 slot 0, g2 slot 2) on ticks `from` … `from + 2`.
    static func witness(from tick: Int) -> [Action] {
        [tg("g0", 3, tick), tg("g1", 0, tick + 1), tg("g2", 2, tick + 2)]
    }

    /// The fixed script on fx-small (budget 6). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown gates (a gate past the last, a leading zero, other text, an empty
    /// id); bad slots (4 and −1); gate before slot; stale before gate; g0 slot 3 (US2 AS1) and its failed commit
    /// (`stranded`), g0 slot 3 again (the slot closed for a second edit); undo, redo, undo; g1 slot 0; redo cleared by
    /// it; g2 slot 2 and its undo; a restart and its undo; four toggles spending the budget, a failed commit repeated
    /// (`caught:6:0`); the budget refused, gate and slot reported before it; four undos; the witness's last edit, a
    /// stale tick, the solving commit and the level-ended refusals of every action kind (ended before stale).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "0000|0000|0000", 0, fc(.stranded), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tg("g3", 0, 1), .unknownGate, .shakeGate))
        r.append(reject(tg("g01", 0, 1), .unknownGate, .shakeGate))
        r.append(reject(tg("x", 0, 1), .unknownGate, .shakeGate))
        r.append(reject(tg("", 0, 1), .unknownGate, .shakeGate))
        r.append(reject(tg("g2", 4, 1), .badSlot, .shakeGate))
        r.append(reject(tg("g2", -1, 1), .badSlot, .shakeGate))
        r.append(reject(tg("g3", 4, 1), .unknownGate, .shakeGate))
        r.append(reject(tg("g3", 0, 0), .staleTick, .none))
        r.append(accept(tg("g0", 3, 1), "0001|0000|0000", 1, .open, 1))
        r.append(accept(.commit(tick: 2), "0001|0000|0000", 1, fc(.stranded), 2))
        r.append(accept(tg("g0", 3, 3), "0000|0000|0000", 2, .open, 3))
        r.append(accept(.undo(tick: 4), "0001|0000|0000", 1, .open, 4))
        r.append(accept(.redo(tick: 5), "0000|0000|0000", 2, .open, 5))
        r.append(accept(.undo(tick: 6), "0001|0000|0000", 1, .open, 6))
        r.append(accept(tg("g1", 0, 7), "0001|1000|0000", 2, .open, 7))
        r.append(reject(.redo(tick: 8), .nothingToRedo, .none))
        r.append(accept(tg("g2", 2, 8), "0001|1000|0010", 3, .open, 8))
        r.append(accept(.undo(tick: 9), "0001|1000|0000", 2, .open, 9))
        r.append(accept(.restart(tick: 10), "0000|0000|0000", 0, .open, 10))
        r.append(accept(.undo(tick: 11), "0001|1000|0000", 2, .open, 11))
        r.append(accept(tg("g0", 0, 12), "1001|1000|0000", 3, .open, 12))
        r.append(accept(tg("g0", 1, 13), "1101|1000|0000", 4, .open, 13))
        r.append(accept(tg("g1", 1, 14), "1101|1100|0000", 5, .open, 14))
        r.append(accept(tg("g2", 0, 15), "1101|1100|1000", 6, .open, 15))
        r.append(accept(.commit(tick: 16), "1101|1100|1000", 6, fc(.caught(tick: 6, sentinel: 0)), 16))
        r.append(accept(.commit(tick: 17), "1101|1100|1000", 6, fc(.caught(tick: 6, sentinel: 0)), 17))
        r.append(reject(tg("g0", 0, 18), .budgetExhausted, .flashBudget))
        r.append(reject(tg("g3", 0, 18), .unknownGate, .shakeGate))
        r.append(reject(tg("g0", 5, 18), .badSlot, .shakeGate))
        r.append(accept(.undo(tick: 18), "1101|1100|0000", 5, .open, 18))
        r.append(accept(.undo(tick: 19), "1101|1000|0000", 4, .open, 19))
        r.append(accept(.undo(tick: 20), "1001|1000|0000", 3, .open, 20))
        r.append(accept(.undo(tick: 21), "0001|1000|0000", 2, .open, 21))
        r.append(accept(tg("g2", 2, 22), "0001|1000|0010", 3, .open, 22))
        r.append(reject(.undo(tick: 22), .staleTick, .none))
        r.append(accept(.commit(tick: 23), "0001|1000|0010", 3, .solved, 23))
        r.append(reject(tg("g2", 2, 24), .levelEnded, .none))
        r.append(reject(.undo(tick: 24), .levelEnded, .none))
        r.append(reject(.redo(tick: 24), .levelEnded, .none))
        r.append(reject(.restart(tick: 25), .levelEnded, .none))
        r.append(reject(.commit(tick: 25), .levelEnded, .none))
        r.append(reject(tg("x", 9, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g20-locked` (g1 locked, loop 3, budget 5): the locked gate
    /// refused, slot before lock, a fourth gate on a three-gate level; five toggles spending the budget, a failed
    /// commit (`caught:3:0`), the budget refused (lock and slot before it); an undone restart, a restart that clears
    /// redo; a failed commit (`stranded`), the two-edit solution, the solving commit and the level-ended refusals.
    static func lockedScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(tg("g1", 0, 0), .lockedGate, .lockGate))
        r.append(reject(tg("g1", 3, 0), .badSlot, .shakeGate))
        r.append(reject(tg("g3", 0, 0), .unknownGate, .shakeGate))
        r.append(reject(tg("g1", 1, 0), .lockedGate, .lockGate))
        r.append(accept(tg("g0", 0, 0), "100|011|000", 1, .open, 0))
        r.append(accept(tg("g0", 1, 1), "110|011|000", 2, .open, 1))
        r.append(accept(tg("g0", 2, 2), "111|011|000", 3, .open, 2))
        r.append(accept(tg("g2", 0, 3), "111|011|100", 4, .open, 3))
        r.append(accept(tg("g2", 2, 4), "111|011|101", 5, .open, 4))
        r.append(accept(.commit(tick: 5), "111|011|101", 5, fc(.caught(tick: 3, sentinel: 0)), 5))
        r.append(reject(tg("g2", 1, 6), .budgetExhausted, .flashBudget))
        r.append(reject(tg("g1", 1, 6), .lockedGate, .lockGate))
        r.append(reject(tg("g2", 3, 6), .badSlot, .shakeGate))
        r.append(accept(.restart(tick: 6), "000|011|000", 0, .open, 6))
        r.append(accept(.undo(tick: 7), "111|011|101", 5, .open, 7))
        r.append(accept(.restart(tick: 8), "000|011|000", 0, .open, 8))
        r.append(reject(.redo(tick: 9), .nothingToRedo, .none))
        r.append(accept(tg("g0", 2, 9), "001|011|000", 1, .open, 9))
        r.append(accept(.commit(tick: 10), "001|011|000", 1, fc(.stranded), 10))
        r.append(accept(tg("g2", 1, 11), "001|011|010", 2, .open, 11))
        r.append(accept(.commit(tick: 12), "001|011|010", 2, .solved, 12))
        r.append(reject(tg("g1", 0, 13), .levelEnded, .none))
        r.append(reject(.restart(tick: 13), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, a
    /// second gate, slot 2 on a loop of 2; g0 slot 0 (accepted), the impossible commit and the level-ended refusals
    /// (ended before stale).
    static func swapScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tg("g1", 0, 0), .unknownGate, .shakeGate))
        r.append(reject(tg("g0", 2, 0), .badSlot, .shakeGate))
        r.append(accept(tg("g0", 0, 0), "10", 1, .open, 0))
        r.append(accept(.commit(tick: 1), "10", 1, .impossible, 1))
        r.append(reject(tg("g0", 1, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.redo(tick: 2), .levelEnded, .none))
        r.append(reject(.restart(tick: 3), .levelEnded, .none))
        r.append(reject(.commit(tick: 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        let small: Level = try Fixture.fxSmall()
        let locked: Level = try Fixture.locked()
        let swap: Level = try Fixture.cxSwap()
        return [(script(), small), (lockedScript(), locked), (swapScript(), swap)]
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
            case .state(let line, let edits, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.patterns.line == line, "\(label) action \(index)")
                #expect(play.edits == edits, "\(label) action \(index)")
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

    /// The patterns of `line` (``LabyrinthFixtures/patterns(_:)``).
    static func pats(_ line: String) -> LabyrinthPatterns {
        Fixture.patterns(line)
    }

    @Test func fixtureStatesAreAsTheTestsAssume() throws {
        let small: Level = try Fixture.fxSmall()
        #expect(small.startPatterns.line == Self.smallStart)
        #expect(small.budget == 6)
        #expect(small.loop == 4)
        #expect(small.gateCount == 3)
        #expect(small.locked.isEmpty)
        #expect(!small.certifiedImpossible)
        let lines: [String] = [
            "0000|0000|0000", "0001|0000|0000", "0001|1000|0000", "0001|1000|0010", "1001|1000|0000",
            "1101|1000|0000", "1101|1100|0000", "1101|1100|1000", "1111|1111|1111", "1000|0000|0000",
            "0001|1000|1000",
        ]
        let texts: [String] = [
            "stranded", "stranded", "caught:14:0", "escaped:15", "caught:6:0", "caught:6:0", "caught:6:0",
            "caught:6:0", "caught:10:1", "stranded", "stranded",
        ]
        for index in 0..<lines.count {
            let patterns: LabyrinthPatterns = Self.pats(lines[index])
            #expect(patterns.line == lines[index], "\(index)")
            #expect(Run.judge(small, patterns).canonicalText == texts[index], "\(index)")
            #expect(Run.physicalJudge(small, patterns).canonicalText == texts[index], "\(index)")
            #expect(Fixture.plainJudge(small, patterns) == texts[index], "\(index)")
        }
        #expect(Run.judge(small, small.startPatterns) == Self.startStranded)
        let locked: Level = try Fixture.locked()
        #expect(locked.budget == 5)
        #expect(locked.loop == 3)
        #expect(locked.locked == [1])
        #expect(locked.freeGates == [0, 2])
        #expect(locked.startPatterns.line == "000|011|000")
        #expect(Run.judge(locked, locked.startPatterns) == .stranded)
        #expect(Run.judge(locked, Self.pats("111|011|101")) == .caught(tick: 3, sentinel: 0))
        #expect(Run.judge(locked, Self.pats("001|011|000")) == .stranded)
        #expect(Run.judge(locked, Self.pats("001|011|010")) == .escaped(tick: 9))
        let swap: Level = try Fixture.cxSwap()
        #expect(swap.certifiedImpossible)
        #expect(swap.budget == 4)
        #expect(swap.startPatterns.line == "00")
        #expect(Run.judge(swap, swap.startPatterns) == .impossible)
        #expect(Run.physicalJudge(swap, swap.startPatterns) == .caught(tick: 3, sentinel: 0))
        let open: LabyrinthPatterns = Self.pats("10")
        #expect(Run.judge(swap, open) == .impossible)
        #expect(Run.physicalJudge(swap, open) == .caught(tick: 3, sentinel: 0))
    }

    @Test func startState() throws {
        let level: Level = try Fixture.fxSmall()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.patterns == level.startPatterns)
        #expect(play.patterns.line == Self.smallStart)
        #expect(play.edits == 0)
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
        // The locked level starts with its locked gate's stored pattern.
        let locked: Play = Play(level: try Fixture.locked())
        #expect(locked.patterns.line == "000|011|000")
        #expect(locked.patterns.gates == [[0, 0, 0], [0, 1, 1], [0, 0, 0]])
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 46)
        #expect(parts[1].0.count == 23)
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
        #expect(total == 80)
        #expect(total >= 40)
        #expect(rejections == 41)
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
        #expect(total == 80)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        print("TimeLockLabyrinthPlayTests script chain: \(digest) (model 844b818c…)")
        Fixture.checkPin("play-chain", digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1ToggleG0InSlot3AndAgain() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.tg("g0", 3, 0)) == .success(.open))
        #expect(play.patterns.gates == [[0, 0, 0, 1], [0, 0, 0, 0], [0, 0, 0, 0]])
        #expect(play.patterns.isOpen(0, atTick: 3, loop: 4))
        #expect(play.patterns.isOpen(0, atTick: 7, loop: 4))
        #expect(!play.patterns.isOpen(0, atTick: 2, loop: 4))
        #expect(play.edits == 1)
        // Judged again: stranded, the traveler now waits at gate 1.
        #expect(Run.judge(level, play.patterns) == .stranded)
        #expect(Run.judge(level, play.patterns).canonicalText == "stranded")
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(.stranded)))
        #expect(play.apply(Self.tg("g0", 3, 2)) == .success(.open))
        #expect(play.patterns.gates == [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        #expect(play.patterns == level.startPatterns)
        #expect(play.edits == 2)
        // The same patterns with other edits spent have another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every toggle of the start (12 of them) switches exactly one slot for one edit.
        let after: [String] = [
            "1000|0000|0000", "0100|0000|0000", "0010|0000|0000", "0001|0000|0000", "0000|1000|0000",
            "0000|0100|0000", "0000|0010|0000", "0000|0001|0000", "0000|0000|1000", "0000|0000|0100",
            "0000|0000|0010", "0000|0000|0001",
        ]
        let toggles: [LabyrinthToggle] = Run.moves(level, level.startPatterns)
        #expect(toggles.count == after.count)
        for index in 0..<toggles.count {
            let toggle: LabyrinthToggle = toggles[index]
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.tg("g\(toggle.gate)", toggle.slot, 0))
            #expect(result == .success(.open), "\(toggle)")
            #expect(one.patterns.line == after[index], "\(toggle)")
            let plain: LabyrinthPatterns = Fixture.plainToggled(level.startPatterns, gate: toggle.gate,
                                                                slot: toggle.slot)
            #expect(one.patterns == plain, "\(toggle)")
            #expect(one.edits == 1, "\(toggle)")
        }
    }

    @Test func us2AS2RefusalsLeaveTheFingerprintUnchanged() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [
            Self.tg("g3", 0, 1), Self.tg("x", 0, 1), Self.tg("g0", 4, 1), Self.tg("g0", -1, 1), Self.tg("g2", 4, 1),
            Self.tg("g1", -1, 1),
        ]
        let reasons: [Reason] = [.unknownGate, .unknownGate, .badSlot, .badSlot, .badSlot, .badSlot]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == .shakeGate, "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // The locked gate of `r03-g20-locked` refuses every slot; the free ones toggle.
        let lockedLevel: Level = try Fixture.locked()
        var locked: Play = Play(level: lockedLevel)
        let lockedBefore: Play = locked
        let lockedPrint: String = locked.fingerprint
        for slot in 0..<lockedLevel.loop {
            let result: Result<Outcome, ActionRejected> = locked.apply(Self.tg("g1", slot, 0))
            #expect(result == .failure(ActionRejected(reason: .lockedGate)), "slot \(slot)")
            #expect(Self.rejection(result)?.cue == .lockGate, "slot \(slot)")
            #expect(locked == lockedBefore, "slot \(slot)")
            #expect(locked.fingerprint == lockedPrint, "slot \(slot)")
        }
        #expect(locked.apply(Self.tg("g0", 2, 0)) == .success(.open))
        #expect(locked.apply(Self.tg("g2", 1, 1)) == .success(.open))
        #expect(locked.patterns.line == "001|011|010")
    }

    @Test func us2UnknownGatesAndBadSlotsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.fxSmall())
        let smallBefore: Play = small
        let ids: [String] = [
            "g3", "g4", "g9", "g10", "g01", "g00", "g-1", "g+1", "G1", "g 1", "g1 ", " g1", "g", "x", "", "g1g0", "1",
            "gate1", "p1", "g１",
        ]
        for id in ids {
            let actions: [Action] = [Self.tg(id, 0, 1), Self.tg(id, 9, 1), Self.tg(id, -1, 1)]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownGate)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeGate, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Slots outside 0 … 3 on every gate.
        let slots: [Int] = [4, -1, 5, 8, 100, Int.max, Int.min]
        for slot in slots {
            for gate in ["g0", "g1", "g2"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tg(gate, slot, 1))
                #expect(result == .failure(ActionRejected(reason: .badSlot)), "\(gate) \(slot)")
                #expect(Self.rejection(result)?.cue == .shakeGate, "\(gate) \(slot)")
                #expect(small == smallBefore, "\(gate) \(slot)")
            }
        }
        // A locked gate with a bad slot is a bad slot, not a locked gate (slot before lock).
        var locked: Play = Play(level: try Fixture.locked())
        #expect(locked.apply(Self.tg("g1", 3, 0)) == .failure(ActionRejected(reason: .badSlot)))
        #expect(locked.apply(Self.tg("g1", -1, 0)) == .failure(ActionRejected(reason: .badSlot)))
        // A second gate on a one-gate level.
        var swap: Play = Play(level: try Fixture.cxSwap())
        let swapBefore: Play = swap
        for id in ["g1", "g2", "g01"] {
            let result: Result<Outcome, ActionRejected> = swap.apply(Self.tg(id, 0, 0))
            #expect(result == .failure(ActionRejected(reason: .unknownGate)), "\(id)")
            #expect(swap == swapBefore, "\(id)")
            #expect(swap.fingerprint == swapBefore.fingerprint, "\(id)")
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryToggleAndUndoStillWorks() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            #expect(play.apply(Self.tg("g0", 0, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 6)
        #expect(play.patterns.line == Self.smallStart)
        let before: Play = play
        // Every toggle of every gate and slot is refused for the budget.
        var refused: Int = 0
        for gate in 0..<3 {
            for slot in 0..<4 {
                let over: Result<Outcome, ActionRejected> = play.apply(Self.tg("g\(gate)", slot, 7))
                #expect(over == .failure(ActionRejected(reason: .budgetExhausted)), "g\(gate) \(slot)")
                #expect(Self.rejection(over)?.cue == .flashBudget, "g\(gate) \(slot)")
                #expect(play == before, "g\(gate) \(slot)")
                refused += 1
            }
        }
        #expect(refused == 12)
        // Gate and slot are reported before the budget.
        #expect(play.apply(Self.tg("g3", 0, 7)) == .failure(ActionRejected(reason: .unknownGate)))
        #expect(play.apply(Self.tg("g0", 4, 7)) == .failure(ActionRejected(reason: .badSlot)))
        #expect(Cue(reason: .budgetExhausted) == .flashBudget)
        // Commit, undo, redo and restart still work.
        #expect(play.apply(.commit(tick: 7)) == .success(.failedCommit(Self.startStranded)))
        #expect(play.apply(.undo(tick: 8)) == .success(.open))
        #expect(play.edits == 5)
        #expect(play.fingerprint == prints[5])
        #expect(play.patterns.line == "1000|0000|0000")
        #expect(play.apply(Self.tg("g0", 0, 9)) == .success(.open))
        #expect(play.fingerprint == prints[6])
        #expect(play.apply(.undo(tick: 10)) == .success(.open))
        #expect(play.apply(.redo(tick: 11)) == .success(.open))
        #expect(play.edits == 6)
        #expect(play.fingerprint == prints[6])
        #expect(play.apply(.restart(tick: 12)) == .success(.open))
        #expect(play.edits == 0)
        #expect(play.fingerprint == prints[0])
        // On the locked level the lock is reported before the budget.
        var locked: Play = Play(level: try Fixture.locked())
        for tick in 0..<5 { _ = locked.apply(Self.tg("g0", 0, tick)) }
        #expect(locked.edits == 5)
        #expect(locked.apply(Self.tg("g1", 0, 5)) == .failure(ActionRejected(reason: .lockedGate)))
        #expect(locked.apply(Self.tg("g2", 0, 5)) == .failure(ActionRejected(reason: .budgetExhausted)))
    }

    @Test func us4AS1UndoingEveryActionReachesTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        var prints: [String] = []
        for action in Self.witness(from: 1) {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.patterns.line == Self.smallSolution)
        #expect(play.edits == 3)
        for index in 0..<3 {
            #expect(play.apply(.undo(tick: 4 + index)) == .success(.open))
            let back: Int = 1 - index
            let expected: String = back >= 0 ? prints[back] : start
            #expect(play.fingerprint == expected, "undo \(index)")
        }
        #expect(play.fingerprint == start)
        #expect(play.edits == 0)
        #expect(!play.canUndo)
        for index in 0..<3 {
            #expect(play.apply(.redo(tick: 7 + index)) == .success(.open))
            #expect(play.fingerprint == prints[index], "redo \(index)")
        }
        #expect(play.edits == 3)
        #expect(!play.canRedo)
    }

    @Test func us4AS2EveryActionAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        for action in Self.witness(from: 1) { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.patterns.line == Self.smallSolution)
        #expect(play.edits == 3)
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.tg("g2", 2, 5), Self.tg("g0", 0, 5), Self.tg("x", 9, 5), Self.tg("g1", -1, 5), .undo(tick: 5),
            .redo(tick: 5), .restart(tick: 5), .commit(tick: 5), .commit(tick: 2),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesPatternsEditsAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        _ = play.apply(Self.tg("g0", 3, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.tg("g1", 0, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(.failedCommit(.stranded)))
        #expect(play.patterns.line == "0001|0000|0000")
        #expect(play.edits == 1)
        #expect(!play.outcome.hasEnded)
        #expect(play.tick == 4)
        #expect(play.fingerprint != first)
        #expect(play.canUndo)
        #expect(play.canRedo)
        // The redo list survived the commit.
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == second)
        // The undo list holds exactly the two toggles: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == start)
        #expect(play.apply(.undo(tick: 8)) == .failure(ActionRejected(reason: .nothingToUndo)))
        // A toggle after a failed commit is accepted and returns the outcome to open.
        #expect(play.apply(.commit(tick: 9)) == .success(.failedCommit(Self.startStranded)))
        #expect(play.apply(Self.tg("g0", 0, 10)) == .success(.open))
        #expect(play.outcome == .open)
        #expect(play.edits == 1)
    }

    @Test func commitOutcomesAndToggleCosts() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        // Commit, undo, redo and restart are free.
        let free: [Action] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4)]
        for action in free {
            _ = play.apply(action)
            #expect(play.edits == 0, "\(action) is free")
        }
        // A repeated commit without a change returns the same judgement and fingerprint.
        let once: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 5))
        let printOnce: String = play.fingerprint
        let twice: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 6))
        #expect(once == .success(.failedCommit(Self.startStranded)))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every toggle costs exactly 1 edit; the witness spends 3 of the 6 and solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.edits == spent, "\(action)")
        }
        #expect(play.edits == 3)
        #expect(play.patterns.line == Self.smallSolution)
        #expect(Run.judge(level, play.patterns) == .escaped(tick: 15))
        #expect(play.apply(.commit(tick: 10)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.edits == 3)

        // A failed commit with the budget spent keeps play open (g0 slot 0 on and off three times).
        var tight: Play = Play(level: level)
        for round in 0..<3 {
            _ = tight.apply(Self.tg("g0", 0, 2 * round))
            _ = tight.apply(Self.tg("g0", 0, 2 * round + 1))
        }
        #expect(tight.edits == 6)
        #expect(tight.patterns == level.startPatterns)
        #expect(tight.apply(.commit(tick: 6)) == .success(.failedCommit(Self.startStranded)))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.tg("g2", 2, 7)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 7)) == .success(.failedCommit(Self.startStranded)))
        #expect(tight.apply(.undo(tick: 8)) == .success(.open))
        #expect(tight.edits == 5)
        #expect(tight.patterns.line == "1000|0000|0000")

        // A toggle that gets the traveler caught is accepted; the commit judges it (g0 slot 3, g1 slot 0: the
        // traveler passes gate 1 and sentinel 0 catches it at tick 14).
        var caught: Play = Play(level: level)
        #expect(caught.apply(Self.tg("g0", 3, 0)) == .success(.open))
        #expect(caught.apply(Self.tg("g1", 0, 1)) == .success(.open))
        let late: LabyrinthJudgement = .caught(tick: 14, sentinel: 0)
        #expect(caught.apply(.commit(tick: 2)) == .success(.failedCommit(late)))
        #expect(caught.outcome.canonicalText == "failedCommit:caught:14:0")

        // A stranded failed commit on the locked level, then its solution.
        var locked: Play = Play(level: try Fixture.locked())
        #expect(locked.apply(.commit(tick: 0)) == .success(.failedCommit(.stranded)))
        #expect(locked.outcome.canonicalText == "failedCommit:stranded")
        _ = locked.apply(Self.tg("g0", 2, 1))
        _ = locked.apply(Self.tg("g2", 1, 2))
        #expect(locked.patterns.line == "001|011|010")
        #expect(locked.apply(.commit(tick: 3)) == .success(.solved))
        #expect(locked.edits == 2)
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let level: Level = try Fixture.cxSwap()
        #expect(level.certifiedImpossible)
        // At the start and after each of the 2 toggles of the start.
        var starts: [Play] = [Play(level: level)]
        let toggles: [LabyrinthToggle] = Run.moves(level, level.startPatterns)
        #expect(toggles.count == 2)
        for toggle in toggles {
            var play: Play = Play(level: level)
            #expect(play.apply(Self.tg("g\(toggle.gate)", toggle.slot, 0)) == .success(.open), "\(toggle)")
            starts.append(play)
        }
        #expect(starts.count == 3)
        var commits: Int = 0
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.outcome.canonicalText == "impossible")
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(Self.tg("g0", 0, 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(.commit(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 3)
        // Counterexample 2 reports impossible at its start too.
        let holding: Level = try Fixture.cxHold()
        #expect(holding.certifiedImpossible)
        var play: Play = Play(level: holding)
        #expect(play.apply(.commit(tick: 0)) == .success(.impossible))
        #expect(play.apply(.restart(tick: 1)) == .failure(ActionRejected(reason: .levelEnded)))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.tg("g0", 3, 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a toggle
        #expect(play.edits == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the toggle
        cases += 1
        _ = play.apply(Self.tg("g1", 0, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tg("g0", 0, 5))
        let a3: String = play.fingerprint
        #expect(play.patterns.line == "1001|1000|0000")
        #expect(play.apply(Self.tg("g3", 0, 6)) == .failure(ActionRejected(reason: .unknownGate)))
        #expect(play.fingerprint == a3)  // 3: an unknown gate changes nothing
        cases += 1
        #expect(play.apply(Self.tg("g0", 4, 6)) == .failure(ActionRejected(reason: .badSlot)))
        #expect(play.fingerprint == a3)  // 4: a bad slot changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a2)  // 5: undo of the last toggle
        #expect(play.edits == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == a3)  // 6: redo of it
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome == .failedCommit(.caught(tick: 6, sentinel: 0)))
        #expect(play.fingerprint != a3)
        _ = play.apply(.undo(tick: 10))
        #expect(play.fingerprint == a2)  // 7: undo after a failed commit undoes the last toggle
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.fingerprint == a3)  // 8: redo returns the toggle with the outcome open
        cases += 1
        _ = play.apply(.restart(tick: 12))
        #expect(play.fingerprint == start)  // 9: restart restores the start
        cases += 1
        _ = play.apply(.undo(tick: 13))
        #expect(play.fingerprint == a3)  // 10: an undone restart returns
        #expect(play.edits == 3)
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
        _ = play.apply(Self.tg("g2", 0, 20))
        #expect(play.patterns.line == "1001|1000|1000")
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 14: by a toggle
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == a3)  // 15: undo of the toggle that cleared redo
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
        let level: Level = try Fixture.fxSmall()
        let actions: [Action] = [
            Self.tg("g0", 3, 0), .commit(tick: 0), Self.tg("g2", 0, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tg("g1", 0, 0), .commit(tick: 0),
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
        #expect(first.patterns == second.patterns)
        #expect(first.patterns.line == "0001|1000|1000")
        #expect(first.edits == 3)
        #expect(first.outcome == .failedCommit(.stranded))
        // Patterns, edits and outcome each change the fingerprint.
        var play: Play = Play(level: level)
        var seen: Set<String> = [play.fingerprint]
        _ = play.apply(.commit(tick: 0))
        seen.insert(play.fingerprint)
        for action in Self.witness(from: 1) {
            _ = play.apply(action)
            seen.insert(play.fingerprint)
        }
        _ = play.apply(.commit(tick: 4))
        seen.insert(play.fingerprint)
        #expect(play.outcome == .solved)
        #expect(seen.count == 6)
        // Another level has another fingerprint.
        let other: Play = Play(level: try Fixture.locked())
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .toggle(let gate, let slot, _): .toggle(gate: gate, slot: slot, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.fc(.stranded), Self.fc(.caught(tick: 10, sentinel: 1)),
            Self.fc(.caught(tick: 6, sentinel: 0)), Self.fc(.caught(tick: 0, sentinel: 2)),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:stranded", "failedCommit:caught:10:1",
            "failedCommit:caught:6:0", "failedCommit:caught:0:2",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
        var distinct: Set<String> = []
        for outcome in outcomes { distinct.insert(outcome.canonicalText) }
        #expect(distinct.count == outcomes.count)
    }

    @Test func ticksCuesIdsAndCodable() throws {
        let actions: [Action] = [
            Self.tg("g1", 2, 2), Self.tg("x", -1, 3), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8),
        ]
        let ticks: [Int] = [2, 3, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownGate, .badSlot, .lockedGate, .budgetExhausted, .nothingToUndo,
            .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakeGate, .shakeGate, .lockGate, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The gate ids the play accepts are exactly the canonical ids of gates 0, 1 and 2.
        let level: Level = try Fixture.locked()
        let names: [String] = ["g0", "g1", "g2"]
        let expected: [Reason?] = [nil, .lockedGate, nil]
        for gate in 0..<names.count {
            #expect(Run.gateID(level, gate: gate) == names[gate], "gate \(gate)")
            #expect(Run.gate(level, id: names[gate]) == gate, "gate \(gate)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tg(names[gate], 1, 0))
            #expect(Self.rejection(result)?.reason == expected[gate], "gate \(gate)")
        }
        #expect(Run.gateID(level, gate: 3) == nil)
        #expect(Run.gateID(level, gate: -1) == nil)
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
