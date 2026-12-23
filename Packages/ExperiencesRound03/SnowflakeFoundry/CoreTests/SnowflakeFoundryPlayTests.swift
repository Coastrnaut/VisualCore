// SnowflakeFoundryPlayTests — feature R03-G24-01 T-R03G2401-007 (agent B) (FR-R03G2401-008, 009, 011; User Stories
// 2 and 4; spec §Replay, invalid actions, UI and limits; contracts/snowflake-foundry-core.md). The play of a Snowflake
// Foundry level: a fixed script of 84 actions (46 on `r03-g24-fx-small`, 26 on `r03-g24-locked` and 12 on
// counterexample 1 `r03-g24-cx-symmetry`) gives exactly the expected rules and rejections — all 9 rejection reasons,
// each with the cue of spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged:
// `unknownDial` for `k7`, `k0`, `x`, the empty id, `k01` and `k9`; `valueOutOfRange` for 3 and −1 (and 3 on the
// locked `k1`: value before lock); `lockedDial` for `k1` and `k2` on `r03-g24-locked` (also a set to the value `k1`
// holds: lock before unchanged; and with the budget spent: lock before budget); `unchanged` (`k1` to 1 at the
// fixture's start; also with the budget spent: unchanged before budget); `budgetExhausted`; `levelEnded` for a set,
// undo, redo, restart and commit after `solved` and after `impossible`; `staleTick` for an equal tick, a lower tick and
// a negative first tick; `nothingToUndo`; `nothingToRedo` — and the check order (ended, stale, dial, value, lock,
// unchanged, budget); US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the commit outcomes (solved after the 4-edit
// witness `k2` 1, `k3` 2, `k4` 0, `k6` 1 from the start `100220`, giving `112021`; failed commits `missing:1.-2`,
// `missing:1.-3` and `missing:0.2` that leave the rule, the edits and the undo and redo lists unchanged and play open;
// a commit with the budget spent; a repeated commit with the same judgement; `impossible` on every
// `certifiedImpossible` level); an edit costs 1 edit, the other actions none; undo, redo and restart restore exact
// fingerprints (12 cases, among them an undone restart, a restart at the start, redo cleared by a new edit and by a
// restart); the same accepted actions on different ticks give the same fingerprints.
// The SHA-256 of the script's fingerprints, each followed by LF, is pinned (FR-R03G2401-011): "RECORD" until two host
// runs agree; `checkPin` then prints the value and records an issue.
//
// Every rule line, judgement text and rejection below was printed on 2026-12-23 by agent B's Python play model (the
// validation order of spec §Replay over the lead's independent model `judge` and `moves` in
// `.autonomy/private/lead-scripts/g2401/`), never typed from memory. The script chain depends on the level
// fingerprints, so it is read from the first host run.
//
// Fixture levels (a rule line lists dials k1 … k6):
// - `r03-g24-fx-small`: budget 6, no lock, start `100220` (`missing:1.-2`); the only solving rule `112021` (4 edits);
//   `110220` is `missing:1.-2`, `112220` `missing:1.-3`, `112020` `missing:0.2`, `101110` `excess:0.-3`.
// - `r03-g24-locked`: `k1` and `k2` locked, budget 3, start `101202` (`missing:0.1`); `100102` is solved (2 edits).
// - `r03-g24-cx-symmetry`: budget 4, certified impossible; start `100000` physically `excess:0.-2`, `110000` too.
// - `r03-g24-tight`: budget 1, start `110222` (`missing:-1.0`); `110220` is solved and `110221` `excess:1.-1`.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundryPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G2401-007, FR-R03G2401-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "ac6678144c238ee7f654ed47664bd3bc31664e43723405e46b170d88b0ac4918"

    typealias Action = SnowflakeFoundryAction
    typealias Play = SnowflakeFoundryPlay
    typealias Outcome = SnowflakeFoundryPlay.Outcome
    typealias Level = SnowflakeFoundryLevel
    typealias Rule = SnowflakeFoundryRule
    typealias Mould = SnowflakeFoundryMould
    typealias Judgement = SnowflakeFoundryJudgement
    typealias Cell = SnowflakeFoundryCell
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    typealias Fixture = SnowflakeFoundryFixtures
    typealias Plain = SnowflakeFoundryPlain

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the rule line, edits spent, outcome text and last tick.
        case state(line: String, edits: Int, outcome: String, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A set of dial `dial` to `value` on `tick`.
    static func se(_ dial: String, _ value: Int, _ tick: Int) -> Action {
        .set(dial: dial, value: value, tick: tick)
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ line: String, _ edits: Int, _ outcome: String,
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

    /// The canonical text of the accepted outcome of `result`, or "" when it was refused.
    static func outcomeText(_ result: Result<Outcome, ActionRejected>) -> String {
        switch result {
        case .success(let outcome): outcome.canonicalText
        case .failure: ""
        }
    }

    /// The play action of `edit` on `tick` (dial id `k<n>` written here, n = dial + 1).
    static func action(_ edit: SnowflakeFoundryEdit, _ tick: Int) -> Action {
        se("k\(edit.dial + 1)", edit.value, tick)
    }

    /// The rule written by `line` (six digits, dial k1 first); a non-digit reads as 0.
    static func rule(_ line: String) -> Rule {
        var dials: [Int] = []
        for character in line { dials.append(character.wholeNumberValue ?? 0) }
        return Rule(dials: dials)
    }

    /// The start line of fx-small.
    static let smallStart: String = "100220"
    /// The judgement text of fx-small's start.
    static let startMissing: String = "missing:1.-2"

    /// The fx-small witness (`k2` 1, `k3` 2, `k4` 0, `k6` 1) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [se("k2", 1, tick), se("k3", 2, tick + 1), se("k4", 0, tick + 2), se("k6", 1, tick + 3)]
    }

    /// The rule lines along the witness, after each of its 4 edits.
    static let witnessLines: [String] = ["110220", "112220", "112020", "112021"]

    /// The physical judgement texts along the witness, after each of its 4 edits.
    static let witnessTexts: [String] = ["missing:1.-2", "missing:1.-3", "missing:0.2", "solved"]

    /// The fixed script on fx-small (budget 6, no lock). In order: empty undo and redo before the first tick; a failed
    /// commit on tick 0 and an equal stale tick; unknown dials (`k7`, `k0`, other text, the empty id, a leading zero);
    /// values out of range (3 and −1); dial before value, stale before dial; the unchanged `k1`; `k2` to 1 (US2 AS1)
    /// and its failed commit; undo, redo, undo; `k3` to 2, redo cleared by it; `k2` to 1; a restart and its undo; four
    /// edits spending the budget, a failed commit repeated; the budget refused, unchanged and value reported before
    /// it, an unknown dial; three undos; the witness's last set, a stale tick, the solving commit and the level-ended
    /// refusals of every action kind (ended before stale).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "100220", 0, "failedCommit:missing:1.-2", 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(se("k7", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(se("k0", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(se("x", 1, 1), .unknownDial, .shakeDial))
        r.append(reject(se("", 0, 1), .unknownDial, .shakeDial))
        r.append(reject(se("k01", 0, 1), .unknownDial, .shakeDial))
        r.append(reject(se("k2", 3, 1), .valueOutOfRange, .shakeDial))
        r.append(reject(se("k2", -1, 1), .valueOutOfRange, .shakeDial))
        r.append(reject(se("k7", 3, 1), .unknownDial, .shakeDial))
        r.append(reject(se("k7", 3, 0), .staleTick, .none))
        r.append(reject(se("k1", 1, 1), .unchanged, .none))
        r.append(accept(se("k2", 1, 1), "110220", 1, "open", 1))
        r.append(accept(.commit(tick: 2), "110220", 1, "failedCommit:missing:1.-2", 2))
        r.append(accept(.undo(tick: 3), "100220", 0, "open", 3))
        r.append(accept(.redo(tick: 4), "110220", 1, "open", 4))
        r.append(accept(.undo(tick: 5), "100220", 0, "open", 5))
        r.append(accept(se("k3", 2, 6), "102220", 1, "open", 6))
        r.append(reject(.redo(tick: 7), .nothingToRedo, .none))
        r.append(accept(se("k2", 1, 7), "112220", 2, "open", 7))
        r.append(accept(.restart(tick: 8), "100220", 0, "open", 8))
        r.append(accept(.undo(tick: 9), "112220", 2, "open", 9))
        r.append(accept(se("k4", 0, 10), "112020", 3, "open", 10))
        r.append(accept(se("k5", 0, 11), "112000", 4, "open", 11))
        r.append(accept(se("k5", 1, 12), "112010", 5, "open", 12))
        r.append(accept(se("k5", 2, 13), "112020", 6, "open", 13))
        r.append(accept(.commit(tick: 14), "112020", 6, "failedCommit:missing:0.2", 14))
        r.append(accept(.commit(tick: 15), "112020", 6, "failedCommit:missing:0.2", 15))
        r.append(reject(se("k6", 1, 16), .budgetExhausted, .flashBudget))
        r.append(reject(se("k6", 0, 16), .unchanged, .none))
        r.append(reject(se("k6", 3, 16), .valueOutOfRange, .shakeDial))
        r.append(reject(se("k9", 1, 16), .unknownDial, .shakeDial))
        r.append(accept(.undo(tick: 16), "112010", 5, "open", 16))
        r.append(accept(.undo(tick: 17), "112000", 4, "open", 17))
        r.append(accept(.undo(tick: 18), "112020", 3, "open", 18))
        r.append(accept(se("k6", 1, 19), "112021", 4, "open", 19))
        r.append(reject(.undo(tick: 19), .staleTick, .none))
        r.append(accept(.commit(tick: 20), "112021", 4, "solved", 20))
        r.append(reject(se("k1", 0, 21), .levelEnded, .none))
        r.append(reject(.undo(tick: 21), .levelEnded, .none))
        r.append(reject(.redo(tick: 21), .levelEnded, .none))
        r.append(reject(.restart(tick: 22), .levelEnded, .none))
        r.append(reject(.commit(tick: 22), .levelEnded, .none))
        r.append(reject(se("x", 9, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g24-locked` (`k1` and `k2` locked, budget 3): the locked dials
    /// refused (also the value `k1` holds: lock before unchanged), value before lock, a seventh dial; a failed commit
    /// (`missing:0.1`); the 2-edit solution, an undone restart, a restart that clears redo; three edits spending the
    /// budget, the budget refused and the lock reported before it; three undos; the solution again, the solving commit
    /// and the level-ended refusals.
    static func lockedScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(se("k1", 0, 0), .lockedDial, .lockDial))
        r.append(reject(se("k2", 1, 0), .lockedDial, .lockDial))
        r.append(reject(se("k1", 1, 0), .lockedDial, .lockDial))
        r.append(reject(se("k1", 3, 0), .valueOutOfRange, .shakeDial))
        r.append(reject(se("k2", -1, 0), .valueOutOfRange, .shakeDial))
        r.append(reject(se("k7", 0, 0), .unknownDial, .shakeDial))
        r.append(accept(.commit(tick: 0), "101202", 0, "failedCommit:missing:0.1", 0))
        r.append(accept(se("k3", 0, 1), "100202", 1, "open", 1))
        r.append(accept(se("k4", 1, 2), "100102", 2, "open", 2))
        r.append(accept(.restart(tick: 3), "101202", 0, "open", 3))
        r.append(accept(.undo(tick: 4), "100102", 2, "open", 4))
        r.append(accept(.restart(tick: 5), "101202", 0, "open", 5))
        r.append(reject(.redo(tick: 6), .nothingToRedo, .none))
        r.append(accept(se("k5", 1, 6), "101212", 1, "open", 6))
        r.append(accept(se("k6", 0, 7), "101210", 2, "open", 7))
        r.append(accept(se("k6", 1, 8), "101211", 3, "open", 8))
        r.append(reject(se("k3", 0, 9), .budgetExhausted, .flashBudget))
        r.append(reject(se("k1", 0, 9), .lockedDial, .lockDial))
        r.append(accept(.undo(tick: 9), "101210", 2, "open", 9))
        r.append(accept(.undo(tick: 10), "101212", 1, "open", 10))
        r.append(accept(.undo(tick: 11), "101202", 0, "open", 11))
        r.append(accept(se("k3", 0, 12), "100202", 1, "open", 12))
        r.append(accept(se("k4", 1, 13), "100102", 2, "open", 13))
        r.append(accept(.commit(tick: 14), "100102", 2, "solved", 14))
        r.append(reject(se("k3", 1, 15), .levelEnded, .none))
        r.append(reject(.restart(tick: 15), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, a
    /// seventh dial, value 3, the unchanged `k1`; `k2` to 1 (accepted), the impossible commit and the level-ended
    /// refusals (ended before stale).
    static func symmetryScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(se("k7", 0, 0), .unknownDial, .shakeDial))
        r.append(reject(se("k2", 3, 0), .valueOutOfRange, .shakeDial))
        r.append(reject(se("k1", 1, 0), .unchanged, .none))
        r.append(accept(se("k2", 1, 0), "110000", 1, "open", 0))
        r.append(accept(.commit(tick: 1), "110000", 1, "impossible", 1))
        r.append(reject(se("k1", 0, 2), .levelEnded, .none))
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
        let symmetry: Level = try Fixture.cxSymmetry()
        return [(script(), small), (lockedScript(), locked), (symmetryScript(), symmetry)]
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
                #expect(play.rule.line == line, "\(label) action \(index)")
                #expect(play.rule == Self.rule(line), "\(label) action \(index)")
                #expect(play.edits == edits, "\(label) action \(index)")
                #expect(play.outcome.canonicalText == outcome, "\(label) action \(index)")
                #expect(play.tick == tick, "\(label) action \(index)")
            case .rejected(let reason, let cue):
                let refused: ActionRejected? = Self.rejection(result)
                let expected: Result<Outcome, ActionRejected> = .failure(ActionRejected(reason: reason))
                #expect(refused?.reason == reason, "\(label) action \(index)")
                #expect(refused?.cue == cue, "\(label) action \(index)")
                #expect(result == expected, "\(label) action \(index)")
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
        let small: Level = try Fixture.fxSmall()
        #expect(small.id == "r03-g24-fx-small")
        #expect(small.startRule.line == Self.smallStart)
        #expect(small.budget == 6)
        #expect(small.locked == [])
        #expect(small.freeDials == [0, 1, 2, 3, 4, 5])
        #expect(!small.certifiedImpossible)
        let lines: [String] = [
            "100220", "110220", "112220", "112020", "112021", "102220", "112000", "112010", "101110", "000220",
        ]
        let texts: [String] = [
            "missing:1.-2", "missing:1.-2", "missing:1.-3", "missing:0.2", "solved", "missing:1.-3", "missing:2.0",
            "missing:2.0", "excess:0.-3", "missing:1.-3",
        ]
        #expect(lines.count == texts.count)
        for index in 0..<lines.count {
            let rule: Rule = Self.rule(lines[index])
            #expect(rule.line == lines[index], "\(index)")
            #expect(Mould.judge(small, rule).canonicalText == texts[index], "\(index)")
            #expect(Mould.physicalJudge(small, rule).canonicalText == texts[index], "\(index)")
            #expect(Plain.judgeText(small, rule.dials) == texts[index], "\(index)")
        }
        let locked: Level = try Fixture.locked()
        #expect(locked.id == "r03-g24-locked")
        #expect(locked.budget == 3)
        #expect(locked.locked == [0, 1])
        #expect(locked.freeDials == [2, 3, 4, 5])
        #expect(locked.startRule.line == "101202")
        let lockedLines: [String] = ["101202", "100202", "100102", "101212", "101210", "101211"]
        let lockedTexts: [String] = [
            "missing:0.1", "missing:2.-1", "solved", "missing:0.1", "missing:0.1", "missing:0.1",
        ]
        for index in 0..<lockedLines.count {
            let rule: Rule = Self.rule(lockedLines[index])
            #expect(Mould.judge(locked, rule).canonicalText == lockedTexts[index], "locked \(index)")
            #expect(Plain.judgeText(locked, rule.dials) == lockedTexts[index], "locked \(index)")
        }
        let symmetry: Level = try Fixture.cxSymmetry()
        #expect(symmetry.certifiedImpossible)
        #expect(symmetry.budget == 4)
        #expect(symmetry.startRule.line == "100000")
        let turned: Rule = Self.rule("110000")
        #expect(Mould.judge(symmetry, symmetry.startRule) == .impossible)
        #expect(Mould.physicalJudge(symmetry, symmetry.startRule).canonicalText == "excess:0.-2")
        #expect(Mould.judge(symmetry, turned) == .impossible)
        #expect(Mould.physicalJudge(symmetry, turned).canonicalText == "excess:0.-2")
        let tight: Level = try Fixture.tight()
        #expect(tight.budget == 1)
        #expect(tight.startRule.line == "110222")
        #expect(Mould.judge(tight, tight.startRule).canonicalText == "missing:-1.0")
        #expect(Mould.judge(tight, Self.rule("110221")).canonicalText == "excess:1.-1")
        #expect(Mould.judge(tight, Self.rule("110220")) == .solved)
        #expect(Plain.judgeText(tight, [1, 1, 0, 2, 2, 1]) == "excess:1.-1")
    }

    @Test func startState() throws {
        let level: Level = try Fixture.fxSmall()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.rule == level.startRule)
        #expect(play.rule.line == Self.smallStart)
        #expect(play.rule.dials == [1, 0, 0, 2, 2, 0])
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
        // The locked level starts with its locked dials' stored values.
        let locked: Play = Play(level: try Fixture.locked())
        #expect(locked.rule.line == "101202")
        #expect(Array(locked.rule.dials.prefix(2)) == [1, 0])
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 46)
        #expect(parts[1].0.count == 26)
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
        #expect(total == 84)
        #expect(total >= 40)
        #expect(rejections == 46)
        #expect(reasons == Set(Reason.allCases))
        #expect(Reason.allCases.count == 9)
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
        #expect(total == 84)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        print("SnowflakeFoundryPlayTests script chain: \(digest)")
        checkPin("play-chain", digest, Self.pinnedScriptChain)
    }

    @Test func rejectionOrderAndCues() {
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownDial, .valueOutOfRange, .lockedDial, .unchanged, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        let cues: [Cue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .none, .flashBudget, .none, .none]
        #expect(Reason.allCases == reasons)
        for index in 0..<reasons.count {
            let rejected: ActionRejected = ActionRejected(reason: reasons[index])
            #expect(rejected.reason == reasons[index])
            #expect(rejected.cue == cues[index], "\(reasons[index])")
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
        }
        let ticks: [Int] = [
            Self.se("k1", 0, 6).tick, Action.undo(tick: 8).tick, Action.redo(tick: 9).tick,
            Action.restart(tick: 10).tick, Action.commit(tick: 11).tick,
        ]
        #expect(ticks == [6, 8, 9, 10, 11])
    }

    @Test func checkOrderBetweenNeighbouringReasons() throws {
        // Each action fails two checks; the earlier reason of spec §Replay is reported.
        var play: Play = Play(level: try Fixture.fxSmall())
        let missing: Judgement = .missing(Cell(q: 1, r: -2))
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(missing)))
        let before: Play = play
        let actions: [Action] = [
            Self.se("k9", 9, 5),   // stale and unknown: stale
            Self.se("k9", 9, 6),   // unknown and out of range: unknown
            Self.se("k1", -1, 6),  // out of range
            Self.se("k1", 1, 6),   // unchanged value
        ]
        let reasons: [Reason] = [.staleTick, .unknownDial, .valueOutOfRange, .unchanged]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(play == before, "\(actions[index])")
        }
        // Lock before unchanged and value before lock on `r03-g24-locked`.
        var locked: Play = Play(level: try Fixture.locked())
        let lockedBefore: Play = locked
        let lockedActions: [Action] = [Self.se("k1", 1, 0), Self.se("k2", 0, 0), Self.se("k1", 3, 0)]
        let lockedReasons: [Reason] = [.lockedDial, .lockedDial, .valueOutOfRange]
        for index in 0..<lockedActions.count {
            let result: Result<Outcome, ActionRejected> = locked.apply(lockedActions[index])
            #expect(result == .failure(ActionRejected(reason: lockedReasons[index])), "\(lockedActions[index])")
            #expect(locked == lockedBefore, "\(lockedActions[index])")
        }
        // Unchanged before budget on `r03-g24-tight` (budget 1) after its one edit.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.se("k6", 1, 0)) == .success(.open))
        let spent: Play = tight
        let spentActions: [Action] = [Self.se("k6", 1, 1), Self.se("k1", 1, 1), Self.se("k6", 0, 1)]
        let spentReasons: [Reason] = [.unchanged, .unchanged, .budgetExhausted]
        for index in 0..<spentActions.count {
            let result: Result<Outcome, ActionRejected> = tight.apply(spentActions[index])
            #expect(result == .failure(ActionRejected(reason: spentReasons[index])), "\(spentActions[index])")
            #expect(tight == spent, "\(spentActions[index])")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1DialK2ToOneSpendsOneEditAndStaysMissing() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.se("k2", 1, 0)) == .success(.open))
        #expect(play.rule.line == "110220")
        #expect(play.edits == 1)
        let missing: Judgement = .missing(Cell(q: 1, r: -2))
        #expect(Mould.judge(level, play.rule) == missing)
        #expect(Mould.judge(level, play.rule).canonicalText == Self.startMissing)
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(missing)))
        #expect(play.apply(Self.se("k2", 0, 2)) == .success(.open))
        #expect(play.rule == level.startRule)
        #expect(play.edits == 2)
        // The same rule with other edits spent has another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every edit of the start (12 of them, in the order of `moves`) changes exactly one dial for one edit.
        let after: [String] = [
            "000220", "200220", "110220", "120220", "101220", "102220", "100020", "100120", "100200", "100210",
            "100221", "100222",
        ]
        let texts: [String] = [
            "missing:1.-3", "missing:1.-3", "missing:1.-2", "missing:1.-2", "missing:1.-2", "missing:1.-3",
            "missing:1.-2", "missing:0.3", "missing:1.-2", "missing:-1.-1", "missing:1.-2", "missing:1.-2",
        ]
        let edits: [SnowflakeFoundryEdit] = Mould.moves(level, level.startRule)
        #expect(edits.count == 12)
        #expect(edits.count == after.count)
        #expect(texts.count == after.count)
        for index in 0..<min(edits.count, after.count, texts.count) {
            let edit: SnowflakeFoundryEdit = edits[index]
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.action(edit, 0))
            #expect(result == .success(.open), "\(edit)")
            #expect(one.rule.line == after[index], "\(edit)")
            #expect(one.rule == Mould.applied(level, level.startRule, edit), "\(edit)")
            #expect(one.edits == 1, "\(edit)")
            let committed: Result<Outcome, ActionRejected> = one.apply(.commit(tick: 1))
            #expect(Self.outcomeText(committed) == "failedCommit:" + texts[index], "\(edit)")
        }
    }

    @Test func us2AS2RefusalsLeaveTheFingerprintUnchanged() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [Self.se("k7", 0, 1), Self.se("k2", 3, 1), Self.se("k1", 1, 1)]
        let reasons: [Reason] = [.unknownDial, .valueOutOfRange, .unchanged]
        let cues: [Cue] = [.shakeDial, .shakeDial, .none]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == cues[index], "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // The locked `k1` and `k2` of `r03-g24-locked` refuse every in-range value, the held value too.
        var locked: Play = Play(level: try Fixture.locked())
        let lockedBefore: Play = locked
        let lockedPrint: String = locked.fingerprint
        var refused: Int = 0
        for id in ["k1", "k2"] {
            for value in 0..<3 {
                let result: Result<Outcome, ActionRejected> = locked.apply(Self.se(id, value, 0))
                #expect(result == .failure(ActionRejected(reason: .lockedDial)), "\(id) \(value)")
                #expect(Self.rejection(result)?.cue == .lockDial, "\(id) \(value)")
                #expect(locked == lockedBefore, "\(id) \(value)")
                #expect(locked.fingerprint == lockedPrint, "\(id) \(value)")
                refused += 1
            }
        }
        #expect(refused == 6)
    }

    @Test func us2UnknownDialsAndValuesAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.fxSmall())
        let smallBefore: Play = small
        let dialIDs: [String] = [
            "k7", "k0", "k9", "k10", "k01", "k00", "k-1", "k+1", "K1", "k 1", "k1 ", " k1", "k", "x", "", "k1k2", "1",
            "dial1", "s1", "k１",
        ]
        for id in dialIDs {
            let actions: [Action] = [Self.se(id, 0, 1), Self.se(id, 2, 1), Self.se(id, 3, 1), Self.se(id, -1, 1)]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownDial)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeDial, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Values outside 0 … 2 on every dial.
        for n in 1...6 {
            let values: [Int] = [3, -1, 100, Int.min, Int.max]
            for value in values {
                let action: Action = Self.se("k\(n)", value, 1)
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .valueOutOfRange)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeDial, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Every canonical id names its dial.
        for n in 1...6 {
            #expect(Mould.dial(id: "k\(n)") == n - 1)
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryEditAndUndoStillWorks() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            let value: Int = tick % 2 == 1 ? 0 : 1
            #expect(play.apply(Self.se("k1", value, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 6)
        #expect(play.rule.line == Self.smallStart)
        let before: Play = play
        // Every legal edit of the start is refused for the budget, with the flash cue.
        let edits: [SnowflakeFoundryEdit] = Mould.moves(level, play.rule)
        #expect(edits.count == 12)
        for edit in edits {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.action(edit, 7))
            #expect(result == .failure(ActionRejected(reason: .budgetExhausted)), "\(edit)")
            #expect(Self.rejection(result)?.cue == .flashBudget, "\(edit)")
            #expect(play == before, "\(edit)")
        }
        // Commit, restart, undo and redo are never refused for the budget; undo refunds one edit each.
        #expect(Self.outcomeText(play.apply(.commit(tick: 7))) == "failedCommit:" + Self.startMissing)
        #expect(play.edits == 6)
        for step in 0..<6 {
            #expect(play.apply(.undo(tick: 8 + step)) == .success(.open))
            #expect(play.edits == 5 - step)
            #expect(play.fingerprint == prints[5 - step])
        }
        #expect(play.apply(.undo(tick: 14)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(play.apply(.redo(tick: 14)) == .success(.open))
        #expect(play.edits == 1)
        #expect(play.fingerprint == prints[1])
    }

    @Test func us4AS1UndoingTwoEditsRestoresTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        #expect(play.apply(Self.se("k2", 1, 0)) == .success(.open))
        let one: String = play.fingerprint
        #expect(play.apply(Self.se("k3", 2, 1)) == .success(.open))
        let two: String = play.fingerprint
        #expect(play.rule.line == "112220")
        #expect(play.apply(.undo(tick: 2)) == .success(.open))
        #expect(play.fingerprint == one)
        #expect(play.apply(.undo(tick: 3)) == .success(.open))
        #expect(play.fingerprint == start)
        #expect(play.rule.line == Self.smallStart)
        #expect(play.edits == 0)
        #expect(!play.canUndo)
        #expect(play.canRedo)
        #expect(play.apply(.redo(tick: 4)) == .success(.open))
        #expect(play.fingerprint == one)
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == two)
        #expect(!play.canRedo)
    }

    @Test func us4AS2FailedCommitLeavesRuleEditsAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let witness: [Action] = Self.witness(from: 0)
        for index in 0..<3 {
            #expect(play.apply(witness[index]) == .success(.open))
            #expect(play.rule.line == Self.witnessLines[index])
        }
        #expect(play.apply(.undo(tick: 3)) == .success(.open))
        let before: Play = play
        let missing: Judgement = .missing(Cell(q: 1, r: -3))
        #expect(play.apply(.commit(tick: 4)) == .success(.failedCommit(missing)))
        #expect(play.rule == before.rule)
        #expect(play.edits == before.edits)
        #expect(play.canUndo == before.canUndo)
        #expect(play.canRedo == before.canRedo)
        #expect(play.canRedo)
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit:missing:1.-3")
        #expect(play.fingerprint != before.fingerprint)
        // A repeated commit gives the same judgement; the redo list survives both commits.
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(missing)))
        #expect(play.apply(.redo(tick: 6)) == .success(.open))
        #expect(play.rule.line == Self.witnessLines[2])
        #expect(play.apply(.commit(tick: 7)) == .success(.failedCommit(.missing(Cell(q: 0, r: 2)))))
        // The next accepted action reopens play.
        #expect(play.apply(.undo(tick: 8)) == .success(.open))
        #expect(play.fingerprint == before.fingerprint)
    }

    @Test func commitOutcomesAndEditCosts() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        let witness: [Action] = Self.witness(from: 0)
        for index in 0..<witness.count {
            let edits: Int = play.edits
            #expect(play.apply(witness[index]) == .success(.open))
            #expect(play.edits == edits + 1)
            #expect(play.rule.line == Self.witnessLines[index])
            #expect(Mould.physicalJudge(level, play.rule).canonicalText == Self.witnessTexts[index])
            #expect(Plain.judgeText(level, play.rule.dials) == Self.witnessTexts[index])
        }
        // A free action costs nothing: commit (failed or not), undo refunds, redo re-spends, restart resets.
        var copy: Play = play
        #expect(copy.apply(.undo(tick: 4)) == .success(.open))
        #expect(copy.edits == 3)
        #expect(copy.apply(.commit(tick: 5)) == .success(.failedCommit(.missing(Cell(q: 0, r: 2)))))
        #expect(copy.edits == 3)
        #expect(copy.apply(.redo(tick: 6)) == .success(.open))
        #expect(copy.edits == 4)
        #expect(copy.apply(.restart(tick: 7)) == .success(.open))
        #expect(copy.edits == 0)
        // The solving commit ends play.
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.edits == 4)
        #expect(play.rule.line == "112021")
        // An excess failed commit: `101110` reads `excess:0.-3` (US3 AS3), three edits from the start.
        var excess: Play = Play(level: level)
        let toExcess: [Action] = [Self.se("k3", 1, 0), Self.se("k4", 1, 1), Self.se("k5", 1, 2)]
        for action in toExcess { #expect(excess.apply(action) == .success(.open), "\(action)") }
        #expect(excess.rule.line == "101110")
        #expect(excess.apply(.commit(tick: 3)) == .success(.failedCommit(.excess(Cell(q: 0, r: -3)))))
        #expect(excess.outcome.canonicalText == "failedCommit:excess:0.-3")
        // A commit with the budget spent: `r03-g24-tight` (budget 1) fails, then solves after undo and a set.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.se("k6", 1, 0)) == .success(.open))
        #expect(tight.edits == 1)
        #expect(tight.apply(.commit(tick: 1)) == .success(.failedCommit(.excess(Cell(q: 1, r: -1)))))
        #expect(tight.apply(Self.se("k6", 0, 2)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 2)) == .success(.open))
        #expect(tight.apply(Self.se("k6", 0, 3)) == .success(.open))
        #expect(tight.rule.line == "110220")
        #expect(tight.edits == tight.level.budget)
        #expect(tight.apply(.commit(tick: 4)) == .success(.solved))
        // The locked level's 2-edit solution.
        var locked: Play = Play(level: try Fixture.locked())
        #expect(locked.apply(Self.se("k3", 0, 0)) == .success(.open))
        #expect(locked.apply(Self.se("k4", 1, 1)) == .success(.open))
        #expect(locked.rule.line == "100102")
        #expect(locked.apply(.commit(tick: 2)) == .success(.solved))
    }

    @Test func everyActionAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        for action in Self.witness(from: 0) { #expect(play.apply(action) == .success(.open)) }
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        let ended: Play = play
        let actions: [Action] = [
            Self.se("k1", 0, 5), .undo(tick: 5), .redo(tick: 5), .restart(tick: 5), .commit(tick: 5),
            Self.se("x", 9, -1), .commit(tick: 4),
        ]
        for action in actions {
            let result: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(result == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(result)?.cue == ActionRejected.Cue.none, "\(action)")
            #expect(play == ended, "\(action)")
        }
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let symmetry: Level = try Fixture.cxSymmetry()
        var play: Play = Play(level: symmetry)
        #expect(play.apply(.commit(tick: 0)) == .success(.impossible))
        #expect(play.outcome.hasEnded)
        #expect(play.edits == 0)
        let ended: Play = play
        let endedActions: [Action] = [
            Self.se("k2", 1, 1), .undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1),
        ]
        for action in endedActions {
            #expect(play.apply(action) == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(play == ended, "\(action)")
        }
        // The other two counterexamples report impossible at their start too.
        let others: [Level] = [try Fixture.cxReach(), try Fixture.cxTwins()]
        for level in others {
            #expect(level.certifiedImpossible, "\(level.id)")
            var other: Play = Play(level: level)
            #expect(other.apply(.commit(tick: 0)) == .success(.impossible), "\(level.id)")
            #expect(other.outcome.canonicalText == "impossible", "\(level.id)")
        }
    }

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.fxSmall()
        let start: String = Play(level: level).fingerprint
        var cases: Int = 0
        // 1. An edit and its undo.
        var p1: Play = Play(level: level)
        #expect(p1.apply(Self.se("k2", 1, 0)) == .success(.open))
        let afterEdit: String = p1.fingerprint
        #expect(p1.apply(.undo(tick: 1)) == .success(.open))
        #expect(p1.fingerprint == start)
        cases += 1
        // 2. Its redo.
        #expect(p1.apply(.redo(tick: 2)) == .success(.open))
        #expect(p1.fingerprint == afterEdit)
        cases += 1
        // 3. A restart at the start leaves the fingerprint and is one undoable step.
        var p3: Play = Play(level: level)
        #expect(p3.apply(.restart(tick: 0)) == .success(.open))
        #expect(p3.fingerprint == start)
        #expect(p3.canUndo)
        #expect(p3.apply(.undo(tick: 1)) == .success(.open))
        #expect(p3.fingerprint == start)
        #expect(p3.canRedo)
        cases += 1
        // 4. A restart after two edits, and the undone restart.
        var p4: Play = Play(level: level)
        #expect(p4.apply(Self.se("k2", 1, 0)) == .success(.open))
        #expect(p4.apply(Self.se("k3", 2, 1)) == .success(.open))
        let twoEdits: String = p4.fingerprint
        #expect(p4.apply(.restart(tick: 2)) == .success(.open))
        #expect(p4.fingerprint == start)
        #expect(p4.edits == 0)
        #expect(p4.apply(.undo(tick: 3)) == .success(.open))
        #expect(p4.fingerprint == twoEdits)
        #expect(p4.rule.line == "112220")
        cases += 1
        // 5. The redone restart.
        #expect(p4.apply(.redo(tick: 4)) == .success(.open))
        #expect(p4.fingerprint == start)
        cases += 1
        // 6. Redo cleared by a new edit.
        var p6: Play = Play(level: level)
        #expect(p6.apply(Self.se("k2", 1, 0)) == .success(.open))
        #expect(p6.apply(.undo(tick: 1)) == .success(.open))
        #expect(p6.canRedo)
        #expect(p6.apply(Self.se("k3", 2, 2)) == .success(.open))
        #expect(!p6.canRedo)
        #expect(p6.apply(.redo(tick: 3)) == .failure(ActionRejected(reason: .nothingToRedo)))
        cases += 1
        // 7. Redo cleared by a restart.
        var p7: Play = Play(level: level)
        #expect(p7.apply(Self.se("k2", 1, 0)) == .success(.open))
        #expect(p7.apply(.undo(tick: 1)) == .success(.open))
        #expect(p7.apply(.restart(tick: 2)) == .success(.open))
        #expect(p7.apply(.redo(tick: 3)) == .failure(ActionRejected(reason: .nothingToRedo)))
        #expect(p7.fingerprint == start)
        cases += 1
        // 8. Undo after a failed commit returns to the state before the last edit, outcome open.
        var p8: Play = Play(level: level)
        #expect(p8.apply(Self.se("k2", 1, 0)) == .success(.open))
        #expect(Self.outcomeText(p8.apply(.commit(tick: 1))) == "failedCommit:" + Self.startMissing)
        #expect(p8.fingerprint != afterEdit)
        #expect(p8.apply(.undo(tick: 2)) == .success(.open))
        #expect(p8.fingerprint == start)
        cases += 1
        // 9. Redo after it gives the open fingerprint, not the failed commit's.
        #expect(p8.apply(.redo(tick: 3)) == .success(.open))
        #expect(p8.fingerprint == afterEdit)
        cases += 1
        // 10 and 11. A chain of six edits undone one by one and redone one by one.
        var p10: Play = Play(level: level)
        let chain: [Action] = [
            Self.se("k2", 1, 0), Self.se("k3", 2, 1), Self.se("k4", 0, 2), Self.se("k5", 0, 3), Self.se("k5", 1, 4),
            Self.se("k5", 2, 5),
        ]
        let chainLines: [String] = ["110220", "112220", "112020", "112000", "112010", "112020"]
        var prints: [String] = [start]
        for index in 0..<chain.count {
            #expect(p10.apply(chain[index]) == .success(.open))
            #expect(p10.rule.line == chainLines[index])
            prints.append(p10.fingerprint)
        }
        // The same rule after 3 and after 6 edits has different fingerprints.
        #expect(prints[3] != prints[6])
        for step in 0..<6 {
            #expect(p10.apply(.undo(tick: 6 + step)) == .success(.open))
            #expect(p10.fingerprint == prints[5 - step])
        }
        cases += 1
        for step in 0..<6 {
            #expect(p10.apply(.redo(tick: 12 + step)) == .success(.open))
            #expect(p10.fingerprint == prints[step + 1])
        }
        cases += 1
        // 12. Empty lists at the start.
        var p12: Play = Play(level: level)
        #expect(p12.apply(.undo(tick: 0)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(p12.apply(.redo(tick: 0)) == .failure(ActionRejected(reason: .nothingToRedo)))
        #expect(p12.fingerprint == start)
        cases += 1
        #expect(cases == 12)
        #expect(cases >= 10)
    }

    @Test func sameActionsOnDifferentTicksGiveTheSameFingerprints() throws {
        // Map every tick of the two non-negative script parts through t ↦ 3t + 7 (strictly increasing, so every
        // acceptance and stale tick is kept): the fingerprints after each action are the same.
        let parts: [([ScriptStep], Level)] = try Self.parts()
        for partIndex in 0..<2 {
            let steps: [ScriptStep] = parts[partIndex].0
            var plain: Play = Play(level: parts[partIndex].1)
            var shifted: Play = Play(level: parts[partIndex].1)
            for step in steps {
                let moved: Action = Self.shifted(step.action)
                #expect(moved.tick == 3 * step.action.tick + 7)
                let a: Result<Outcome, ActionRejected> = plain.apply(step.action)
                let b: Result<Outcome, ActionRejected> = shifted.apply(moved)
                #expect(a == b, "\(step.action)")
                #expect(plain.fingerprint == shifted.fingerprint, "\(step.action)")
                if let tick = plain.tick { #expect(shifted.tick == 3 * tick + 7) }
            }
        }
        // Two plays reaching one rule by different ticks agree; another level's play differs.
        var early: Play = Play(level: try Fixture.fxSmall())
        var late: Play = Play(level: try Fixture.fxSmall())
        #expect(early.apply(Self.se("k2", 1, 0)) == .success(.open))
        #expect(late.apply(Self.se("k2", 1, 1_000)) == .success(.open))
        #expect(early.fingerprint == late.fingerprint)
        #expect(early != late)
        let other: Play = Play(level: try Fixture.locked())
        #expect(other.fingerprint != Play(level: try Fixture.fxSmall()).fingerprint)
    }

    /// `action` with its tick mapped through t ↦ 3t + 7.
    static func shifted(_ action: Action) -> Action {
        let tick: Int = 3 * action.tick + 7
        switch action {
        case .set(let dial, let value, _): return .set(dial: dial, value: value, tick: tick)
        case .undo: return .undo(tick: tick)
        case .redo: return .redo(tick: tick)
        case .restart: return .restart(tick: tick)
        case .commit: return .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .failedCommit(.missing(Cell(q: 1, r: -2))), .failedCommit(.excess(Cell(q: 0, r: -3))), .solved,
            .impossible,
        ]
        let texts: [String] = [
            "open", "failedCommit:missing:1.-2", "failedCommit:excess:0.-3", "solved", "impossible",
        ]
        let ended: [Bool] = [false, false, false, true, true]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
        #expect(Set(texts).count == texts.count)
    }

    @Test func actionsRoundTripThroughJSON() throws {
        let actions: [Action] = [
            Self.se("k1", 0, 0), Self.se("k6", 2, 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4),
            .commit(tick: 5), Self.se("", -1, 6),
        ]
        let data: Data = try JSONEncoder().encode(actions)
        let decoded: [Action] = try JSONDecoder().decode([Action].self, from: data)
        #expect(decoded == actions)
    }
}
