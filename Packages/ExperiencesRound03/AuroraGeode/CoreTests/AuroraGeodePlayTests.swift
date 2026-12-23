// AuroraGeodePlayTests — feature R03-G23-01 T-R03G2301-011 (agent C) (FR-R03G2301-008, 009, 011; User Stories 2
// and 4; spec §Replay, invalid actions, UI and limits; contracts/aurora-geode-core.md). The play of an Aurora Geode
// level: a fixed script of 90 actions (52 on `r03-g23-fx-small`, 26 on `r03-g23-locked` and 12 on counterexample 1
// `r03-g23-cx-opposite`) gives exactly the expected settings and rejections — all 11 rejection reasons, each with the
// cue of spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged:
// `unknownSource` for `s2`, `s01`, `x` and the empty id; `valueOutOfRange` for aim 8 and −1 and step direction 8 (and
// 9 on the locked `s0`: value before lock); `lockedSource` for `s0` on `r03-g23-locked` (also a turn to the aim it
// holds: lock before unchanged); `unchanged` (a turn to the current aim); `outsideCrystal` (`s0` north from (3, 3)
// onto the N facet, `s1` south from (3, 1) onto the S facet); `occupied` (`s0` south twice onto `s1`);
// `budgetExhausted`; `levelEnded` for a turn, step, undo, redo, restart and commit after `solved` and after
// `impossible`; `staleTick` for an equal tick, a lower tick and a negative first tick; `nothingToUndo`;
// `nothingToRedo` — and the check order (ended, stale, source, value, lock, unchanged, outside, occupied, budget);
// US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the commit outcomes (solved after the 4-edit witness `s1` step 4,
// `s0` step 6, `s0` step 6, `s0` turn 3; failed commits `dark:4.1` and `dark:2.0` that leave the setting, the edits
// and the undo and redo lists unchanged and play open; a commit with the budget spent; a repeated commit with the same
// judgement; `impossible` on every `certifiedImpossible` level); an edit costs 1 edit, the other actions none; undo,
// redo and restart restore exact fingerprints (12 cases, among them an undone restart, a restart at the start, redo
// cleared by a new edit and by a restart); the same accepted actions on different ticks give the same fingerprints.
// The SHA-256 of the script's fingerprints, each followed by LF, is pinned (FR-R03G2301-011): "RECORD" until two host
// runs agree; `checkPin` then prints the value and records an issue.
//
// Every setting line, judgement text and rejection below was printed on 2026-12-23 by agent C's Python play model
// (the validation order of spec §Replay over the lead's independent crystal model in
// `.autonomy/private/lead-scripts/g2301/`), never typed from memory. The script chain depends on the level
// fingerprints, so it is read from the first host run.
//
// Fixture levels (a setting line lists per source `x.y/aim`):
// - `r03-g23-fx-small`: 5 × 4, cuts 0,0,2,2, start `3.3/2,3.1/5` (`dark:4.1`), no lock, budget 6; the solving
//   settings `3.1/3,2.1/5` and `2.1/5,3.1/3` (4 edits each); `3.1/2,2.1/5` is `dark:2.0`, `2.2/3,3.1/5` `stray:4.2`.
// - `r03-g23-locked`: 6 × 5, cuts 0,2,0,0, `s0` locked, budget 3, start `5.1/5,4.3/5` (`dark:2.0`); `5.1/5,3.4/2` is
//   solved (2 edits).
// - `r03-g23-cx-opposite`: 5 × 4, one source, budget 3, certified impossible; start `2.2/0` physically `dark:4.1`,
//   `2.2/4` physically `dark:0.1`.
// - `r03-g23-tight`: 4 × 4, budget 1, start `1.2/7` (`dark:0.0`); `1.2/1` is solved and `1.2/0` `dark:0.0`.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodePlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G2301-011, FR-R03G2301-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "affc51d76fdd8f5ff441ba1ba5e58bf6abca4b3f907eca4d4bf34ee2ea7e10e0"

    typealias Action = AuroraGeodeAction
    typealias Play = AuroraGeodePlay
    typealias Outcome = AuroraGeodePlay.Outcome
    typealias Level = AuroraGeodeLevel
    typealias Crystal = AuroraGeodeCrystal
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    typealias Fixture = AuroraGeodeFixtures
    typealias Reference = AuroraGeodeReference

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the setting line, edits spent, outcome text and last tick.
        case state(line: String, edits: Int, outcome: String, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A turn of source `source` to aim `aim` on `tick`.
    static func tu(_ source: String, _ aim: Int, _ tick: Int) -> Action {
        .turn(source: source, aim: aim, tick: tick)
    }

    /// A step of source `source` along compass direction `direction` on `tick`.
    static func st(_ source: String, _ direction: Int, _ tick: Int) -> Action {
        .step(source: source, direction: direction, tick: tick)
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

    /// The play action of `edit` on `tick` (source id `s<k>` written here).
    static func action(_ edit: AuroraGeodeEdit, _ tick: Int) -> Action {
        switch edit.kind {
        case .turn: tu("s\(edit.source)", edit.direction, tick)
        case .step: st("s\(edit.source)", edit.direction, tick)
        }
    }

    /// The start line of fx-small.
    static let smallStart: String = "3.3/2,3.1/5"
    /// The judgement text of fx-small's start.
    static let startDark: String = "dark:4.1"

    /// The fx-small witness (`s1` step 4, `s0` step 6, `s0` step 6, `s0` turn 3) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [st("s1", 4, tick), st("s0", 6, tick + 1), st("s0", 6, tick + 2), tu("s0", 3, tick + 3)]
    }

    /// The setting lines along the witness, after each of its 4 edits.
    static let witnessLines: [String] = ["3.3/2,2.1/5", "3.2/2,2.1/5", "3.1/2,2.1/5", "3.1/3,2.1/5"]

    /// The physical judgement texts along the witness, after each of its 4 edits.
    static let witnessTexts: [String] = ["dark:4.1", "dark:4.1", "dark:2.0", "solved"]

    /// The fixed script on fx-small (budget 6, no lock). In order: empty undo and redo before the first tick; a failed
    /// commit on tick 0 and an equal stale tick; unknown sources (a source past the last, a leading zero, other text,
    /// an empty id); values out of range (aim 8 and −1, step direction 8); source before value, stale before source;
    /// the unchanged aim of `s0`; `s0` north and `s1` south outside the crystal; `s0` south and south again onto `s1`
    /// (occupied) and its undo; `s1` west (US2 AS1) and its failed commit; undo, redo, undo; `s1` west again, redo
    /// cleared by it; `s0` south; a restart and its undo; four edits spending the budget, a failed commit repeated; the
    /// budget refused, unchanged, outside, occupied and value reported before it; three undos; the witness's last
    /// turn, a stale tick, the solving commit and the level-ended refusals of every action kind (ended before stale).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "3.3/2,3.1/5", 0, "failedCommit:dark:4.1", 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tu("s2", 0, 1), .unknownSource, .shakeSource))
        r.append(reject(tu("s01", 0, 1), .unknownSource, .shakeSource))
        r.append(reject(st("x", 0, 1), .unknownSource, .shakeSource))
        r.append(reject(tu("", 0, 1), .unknownSource, .shakeSource))
        r.append(reject(tu("s0", 8, 1), .valueOutOfRange, .shakeSource))
        r.append(reject(tu("s0", -1, 1), .valueOutOfRange, .shakeSource))
        r.append(reject(st("s0", 8, 1), .valueOutOfRange, .shakeSource))
        r.append(reject(tu("s2", 8, 1), .unknownSource, .shakeSource))
        r.append(reject(tu("s2", 8, 0), .staleTick, .none))
        r.append(reject(tu("s0", 2, 1), .unchanged, .none))
        r.append(reject(st("s0", 2, 1), .outsideCrystal, .bumpFacet))
        r.append(reject(st("s1", 6, 1), .outsideCrystal, .bumpFacet))
        r.append(accept(st("s0", 6, 1), "3.2/2,3.1/5", 1, "open", 1))
        r.append(reject(st("s0", 6, 2), .occupied, .bumpFacet))
        r.append(accept(.undo(tick: 2), "3.3/2,3.1/5", 0, "open", 2))
        r.append(accept(st("s1", 4, 3), "3.3/2,2.1/5", 1, "open", 3))
        r.append(accept(.commit(tick: 4), "3.3/2,2.1/5", 1, "failedCommit:dark:4.1", 4))
        r.append(accept(.undo(tick: 5), "3.3/2,3.1/5", 0, "open", 5))
        r.append(accept(.redo(tick: 6), "3.3/2,2.1/5", 1, "open", 6))
        r.append(accept(.undo(tick: 7), "3.3/2,3.1/5", 0, "open", 7))
        r.append(accept(st("s1", 4, 8), "3.3/2,2.1/5", 1, "open", 8))
        r.append(reject(.redo(tick: 9), .nothingToRedo, .none))
        r.append(accept(st("s0", 6, 9), "3.2/2,2.1/5", 2, "open", 9))
        r.append(accept(.restart(tick: 10), "3.3/2,3.1/5", 0, "open", 10))
        r.append(accept(.undo(tick: 11), "3.2/2,2.1/5", 2, "open", 11))
        r.append(accept(st("s0", 6, 12), "3.1/2,2.1/5", 3, "open", 12))
        r.append(accept(tu("s0", 0, 13), "3.1/0,2.1/5", 4, "open", 13))
        r.append(accept(tu("s0", 1, 14), "3.1/1,2.1/5", 5, "open", 14))
        r.append(accept(tu("s0", 2, 15), "3.1/2,2.1/5", 6, "open", 15))
        r.append(accept(.commit(tick: 16), "3.1/2,2.1/5", 6, "failedCommit:dark:2.0", 16))
        r.append(accept(.commit(tick: 17), "3.1/2,2.1/5", 6, "failedCommit:dark:2.0", 17))
        r.append(reject(tu("s0", 3, 18), .budgetExhausted, .flashBudget))
        r.append(reject(tu("s0", 2, 18), .unchanged, .none))
        r.append(reject(st("s0", 6, 18), .outsideCrystal, .bumpFacet))
        r.append(reject(st("s0", 4, 18), .occupied, .bumpFacet))
        r.append(reject(tu("s1", 8, 18), .valueOutOfRange, .shakeSource))
        r.append(accept(.undo(tick: 18), "3.1/1,2.1/5", 5, "open", 18))
        r.append(accept(.undo(tick: 19), "3.1/0,2.1/5", 4, "open", 19))
        r.append(accept(.undo(tick: 20), "3.1/2,2.1/5", 3, "open", 20))
        r.append(accept(tu("s0", 3, 21), "3.1/3,2.1/5", 4, "open", 21))
        r.append(reject(.undo(tick: 21), .staleTick, .none))
        r.append(accept(.commit(tick: 22), "3.1/3,2.1/5", 4, "solved", 22))
        r.append(reject(tu("s0", 4, 23), .levelEnded, .none))
        r.append(reject(.undo(tick: 23), .levelEnded, .none))
        r.append(reject(.redo(tick: 23), .levelEnded, .none))
        r.append(reject(.restart(tick: 24), .levelEnded, .none))
        r.append(reject(.commit(tick: 24), .levelEnded, .none))
        r.append(reject(tu("x", 9, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g23-locked` (`s0` locked, budget 3): the locked source refused
    /// for a turn, a step and the aim it holds (lock before unchanged), value before lock, a third source on a level
    /// of 2; a failed commit (`dark:2.0`); the 2-edit solution, an undone restart, a restart that clears redo; three
    /// edits spending the budget, the budget refused and the lock reported before it; three undos; the solution
    /// again, the solving commit and the level-ended refusals.
    static func lockedScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(tu("s0", 0, 0), .lockedSource, .lockSource))
        r.append(reject(st("s0", 0, 0), .lockedSource, .lockSource))
        r.append(reject(tu("s0", 5, 0), .lockedSource, .lockSource))
        r.append(reject(tu("s0", 8, 0), .valueOutOfRange, .shakeSource))
        r.append(reject(st("s0", 9, 0), .valueOutOfRange, .shakeSource))
        r.append(reject(tu("s2", 0, 0), .unknownSource, .shakeSource))
        r.append(accept(.commit(tick: 0), "5.1/5,4.3/5", 0, "failedCommit:dark:2.0", 0))
        r.append(accept(tu("s1", 2, 1), "5.1/5,4.3/2", 1, "open", 1))
        r.append(accept(st("s1", 3, 2), "5.1/5,3.4/2", 2, "open", 2))
        r.append(accept(.restart(tick: 3), "5.1/5,4.3/5", 0, "open", 3))
        r.append(accept(.undo(tick: 4), "5.1/5,3.4/2", 2, "open", 4))
        r.append(accept(.restart(tick: 5), "5.1/5,4.3/5", 0, "open", 5))
        r.append(reject(.redo(tick: 6), .nothingToRedo, .none))
        r.append(accept(st("s1", 0, 6), "5.1/5,5.3/5", 1, "open", 6))
        r.append(accept(st("s1", 4, 7), "5.1/5,4.3/5", 2, "open", 7))
        r.append(accept(tu("s1", 0, 8), "5.1/5,4.3/0", 3, "open", 8))
        r.append(reject(tu("s1", 1, 9), .budgetExhausted, .flashBudget))
        r.append(reject(tu("s0", 1, 9), .lockedSource, .lockSource))
        r.append(accept(.undo(tick: 9), "5.1/5,4.3/5", 2, "open", 9))
        r.append(accept(.undo(tick: 10), "5.1/5,5.3/5", 1, "open", 10))
        r.append(accept(.undo(tick: 11), "5.1/5,4.3/5", 0, "open", 11))
        r.append(accept(tu("s1", 2, 12), "5.1/5,4.3/2", 1, "open", 12))
        r.append(accept(st("s1", 3, 13), "5.1/5,3.4/2", 2, "open", 13))
        r.append(accept(.commit(tick: 14), "5.1/5,3.4/2", 2, "solved", 14))
        r.append(reject(st("s1", 0, 15), .levelEnded, .none))
        r.append(reject(.restart(tick: 15), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, a second
    /// source on a level of 1, step direction 8, the unchanged aim; `s0` turn 4 (accepted), the impossible commit and
    /// the level-ended refusals (ended before stale).
    static func oppositeScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tu("s1", 0, 0), .unknownSource, .shakeSource))
        r.append(reject(st("s0", 8, 0), .valueOutOfRange, .shakeSource))
        r.append(reject(tu("s0", 0, 0), .unchanged, .none))
        r.append(accept(tu("s0", 4, 0), "2.2/4", 1, "open", 0))
        r.append(accept(.commit(tick: 1), "2.2/4", 1, "impossible", 1))
        r.append(reject(tu("s0", 0, 2), .levelEnded, .none))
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
        let opposite: Level = try Fixture.cxOpposite()
        return [(script(), small), (lockedScript(), locked), (oppositeScript(), opposite)]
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
                #expect(play.setting.line == line, "\(label) action \(index)")
                #expect(play.setting == Fixture.setting(line), "\(label) action \(index)")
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
        #expect(small.id == "r03-g23-fx-small")
        #expect(small.startSetting.line == Self.smallStart)
        #expect(small.budget == 6)
        #expect(small.sourceCount == 2)
        #expect(small.locked == [])
        #expect(small.freeSources == [0, 1])
        #expect(!small.certifiedImpossible)
        let lines: [String] = [
            "3.3/2,3.1/5", "3.2/2,3.1/5", "3.3/2,2.1/5", "3.2/2,2.1/5", "3.1/2,2.1/5", "3.1/0,2.1/5", "3.1/1,2.1/5",
            "3.1/3,2.1/5", "2.1/5,3.1/3", "2.2/3,3.1/5",
        ]
        let texts: [String] = [
            "dark:4.1", "dark:4.1", "dark:4.1", "dark:4.1", "dark:2.0", "dark:2.0", "dark:2.0", "solved", "solved",
            "stray:4.2",
        ]
        #expect(lines.count == texts.count)
        for index in 0..<lines.count {
            let setting: AuroraGeodeSetting = Fixture.setting(lines[index])
            #expect(setting.line == lines[index], "\(index)")
            #expect(Crystal.judge(small, setting).canonicalText == texts[index], "\(index)")
            #expect(Crystal.physicalJudge(small, setting).canonicalText == texts[index], "\(index)")
            #expect(Reference.judgeText(small, setting) == texts[index], "\(index)")
        }
        let locked: Level = try Fixture.locked()
        #expect(locked.id == "r03-g23-locked")
        #expect(locked.budget == 3)
        #expect(locked.locked == [0])
        #expect(locked.freeSources == [1])
        #expect(locked.startSetting.line == "5.1/5,4.3/5")
        let lockedLines: [String] = [
            "5.1/5,4.3/5", "5.1/5,4.3/2", "5.1/5,3.4/2", "5.1/5,5.3/5", "5.1/5,4.3/0",
        ]
        for index in 0..<lockedLines.count {
            let setting: AuroraGeodeSetting = Fixture.setting(lockedLines[index])
            let text: String = Crystal.judge(locked, setting).canonicalText
            #expect(text == Reference.judgeText(locked, setting), "locked \(index)")
        }
        #expect(Crystal.judge(locked, locked.startSetting).canonicalText == "dark:2.0")
        #expect(Crystal.judge(locked, Fixture.setting("5.1/5,3.4/2")) == .solved)
        let opposite: Level = try Fixture.cxOpposite()
        #expect(opposite.certifiedImpossible)
        #expect(opposite.budget == 3)
        #expect(opposite.startSetting.line == "2.2/0")
        let turned: AuroraGeodeSetting = Fixture.setting("2.2/4")
        #expect(Crystal.judge(opposite, opposite.startSetting) == .impossible)
        #expect(Crystal.physicalJudge(opposite, opposite.startSetting).canonicalText == "dark:4.1")
        #expect(Crystal.judge(opposite, turned) == .impossible)
        #expect(Crystal.physicalJudge(opposite, turned).canonicalText == "dark:0.1")
        let tight: Level = try Fixture.tight()
        #expect(tight.budget == 1)
        #expect(tight.startSetting.line == "1.2/7")
        #expect(Crystal.judge(tight, tight.startSetting).canonicalText == "dark:0.0")
        #expect(Crystal.judge(tight, Fixture.setting("1.2/0")).canonicalText == "dark:0.0")
        #expect(Crystal.judge(tight, Fixture.setting("1.2/1")) == .solved)
    }

    @Test func startState() throws {
        let level: Level = try Fixture.fxSmall()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.setting == level.startSetting)
        #expect(play.setting.line == Self.smallStart)
        let sources: [AuroraGeodeSource] = [
            AuroraGeodeSource(x: 3, y: 3, aim: 2), AuroraGeodeSource(x: 3, y: 1, aim: 5),
        ]
        #expect(play.setting.sources == sources)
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
        // The locked level starts with its locked source's stored values.
        let locked: Play = Play(level: try Fixture.locked())
        #expect(locked.setting.line == "5.1/5,4.3/5")
        #expect(locked.setting.sources.first == AuroraGeodeSource(x: 5, y: 1, aim: 5))
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 52)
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
        #expect(total == 90)
        #expect(total >= 40)
        #expect(rejections == 50)
        #expect(reasons == Set(Reason.allCases))
        #expect(Reason.allCases.count == 11)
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
        #expect(total == 90)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        print("AuroraGeodePlayTests script chain: \(digest)")
        checkPin("play-chain", digest, Self.pinnedScriptChain)
    }

    @Test func rejectionOrderAndCues() {
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownSource, .valueOutOfRange, .lockedSource, .unchanged, .outsideCrystal,
            .occupied, .budgetExhausted, .nothingToUndo, .nothingToRedo,
        ]
        let cues: [Cue] = [
            .none, .none, .shakeSource, .shakeSource, .lockSource, .none, .bumpFacet, .bumpFacet, .flashBudget, .none,
            .none,
        ]
        #expect(Reason.allCases == reasons)
        for index in 0..<reasons.count {
            let rejected: ActionRejected = ActionRejected(reason: reasons[index])
            #expect(rejected.reason == reasons[index])
            #expect(rejected.cue == cues[index], "\(reasons[index])")
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
        }
        let ticks: [Int] = [
            Self.tu("s0", 0, 6).tick, Self.st("s0", 0, 7).tick, Action.undo(tick: 8).tick, Action.redo(tick: 9).tick,
            Action.restart(tick: 10).tick, Action.commit(tick: 11).tick,
        ]
        #expect(ticks == [6, 7, 8, 9, 10, 11])
    }

    @Test func checkOrderBetweenNeighbouringReasons() throws {
        // Each action fails two checks; the earlier reason of spec §Replay is reported.
        var play: Play = Play(level: try Fixture.fxSmall())
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(.dark(facet: 4, band: 1))))
        let before: Play = play
        let actions: [Action] = [
            Self.tu("s9", 9, 5),   // stale and unknown: stale
            Self.tu("s9", 9, 6),   // unknown and out of range: unknown
            Self.st("s0", -1, 6),  // out of range (a step direction): out of range
            Self.tu("s0", 2, 6),   // unchanged aim
            Self.st("s0", 2, 6),   // outside the crystal (N facet)
        ]
        let reasons: [Reason] = [.staleTick, .unknownSource, .valueOutOfRange, .unchanged, .outsideCrystal]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(play == before, "\(actions[index])")
        }
        // Locked before out-of-crystal and unchanged on `r03-g23-locked`; value before lock.
        var locked: Play = Play(level: try Fixture.locked())
        let lockedBefore: Play = locked
        let lockedActions: [Action] = [Self.st("s0", 0, 0), Self.tu("s0", 5, 0), Self.tu("s0", 8, 0)]
        let lockedReasons: [Reason] = [.lockedSource, .lockedSource, .valueOutOfRange]
        for index in 0..<lockedActions.count {
            let result: Result<Outcome, ActionRejected> = locked.apply(lockedActions[index])
            #expect(result == .failure(ActionRejected(reason: lockedReasons[index])), "\(lockedActions[index])")
            #expect(locked == lockedBefore, "\(lockedActions[index])")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1SourceS1StepsWestSpendsOneEditAndStaysDark() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.st("s1", 4, 0)) == .success(.open))
        #expect(play.setting.line == "3.3/2,2.1/5")
        #expect(play.edits == 1)
        let dark: AuroraGeodeJudgement = .dark(facet: 4, band: 1)
        #expect(Crystal.judge(level, play.setting) == dark)
        #expect(Crystal.judge(level, play.setting).canonicalText == Self.startDark)
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(dark)))
        #expect(play.apply(Self.st("s1", 0, 2)) == .success(.open))
        #expect(play.setting == level.startSetting)
        #expect(play.edits == 2)
        // The same setting with other edits spent has another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every edit of the start (23 of them, in the order of `moves`) changes exactly one source for one edit.
        let after: [String] = [
            "3.3/0,3.1/5", "3.3/1,3.1/5", "3.3/3,3.1/5", "3.3/4,3.1/5", "3.3/5,3.1/5", "3.3/6,3.1/5", "3.3/7,3.1/5",
            "4.3/2,3.1/5", "2.3/2,3.1/5", "2.2/2,3.1/5", "3.2/2,3.1/5", "4.2/2,3.1/5", "3.3/2,3.1/0", "3.3/2,3.1/1",
            "3.3/2,3.1/2", "3.3/2,3.1/3", "3.3/2,3.1/4", "3.3/2,3.1/6", "3.3/2,3.1/7", "3.3/2,4.2/5", "3.3/2,3.2/5",
            "3.3/2,2.2/5", "3.3/2,2.1/5",
        ]
        let texts: [String] = [
            "dark:2.0", "dark:2.0", "dark:4.1", "dark:2.1", "dark:2.0", "dark:2.0", "dark:2.0", "dark:4.1", "dark:4.1",
            "dark:4.1", "dark:4.1", "dark:2.0", "dark:4.1", "dark:4.1", "dark:4.1", "dark:5.0", "dark:4.1", "dark:4.1",
            "dark:4.1", "dark:4.1", "dark:4.1", "dark:4.1", "dark:4.1",
        ]
        let edits: [AuroraGeodeEdit] = Crystal.moves(level, level.startSetting)
        #expect(edits.count == 23)
        #expect(edits.count == after.count)
        #expect(texts.count == after.count)
        for index in 0..<min(edits.count, after.count, texts.count) {
            let edit: AuroraGeodeEdit = edits[index]
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.action(edit, 0))
            #expect(result == .success(.open), "\(edit)")
            #expect(one.setting.line == after[index], "\(edit)")
            #expect(one.setting == Crystal.applied(level, level.startSetting, edit), "\(edit)")
            #expect(one.edits == 1, "\(edit)")
            let committed: Result<Outcome, ActionRejected> = one.apply(.commit(tick: 1))
            #expect(Self.outcomeText(committed) == "failedCommit:" + texts[index], "\(edit)")
        }
    }

    @Test func us2AS2RefusalsLeaveTheFingerprintUnchanged() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [Self.tu("s2", 0, 1), Self.tu("s0", 8, 1), Self.st("s0", 2, 1), Self.tu("s0", 2, 1)]
        let reasons: [Reason] = [.unknownSource, .valueOutOfRange, .outsideCrystal, .unchanged]
        let cues: [Cue] = [.shakeSource, .shakeSource, .bumpFacet, .none]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == cues[index], "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // (3, 4) lies on the N facet, so it is not interior.
        #expect(!Crystal.isInterior(play.level, x: 3, y: 4))
        // `s0` steps south to (3, 2); a further step south onto `s1` at (3, 1) is occupied.
        #expect(play.apply(Self.st("s0", 6, 1)) == .success(.open))
        #expect(play.setting.line == "3.2/2,3.1/5")
        let stepped: Play = play
        let occupied: Result<Outcome, ActionRejected> = play.apply(Self.st("s0", 6, 2))
        #expect(occupied == .failure(ActionRejected(reason: .occupied)))
        #expect(Self.rejection(occupied)?.cue == .bumpFacet)
        #expect(play == stepped)
        #expect(play.fingerprint == stepped.fingerprint)
        // The locked `s0` of `r03-g23-locked` refuses every in-range turn and step, the held aim too.
        var locked: Play = Play(level: try Fixture.locked())
        let lockedBefore: Play = locked
        var refused: Int = 0
        for value in 0..<8 {
            let pair: [Action] = [Self.tu("s0", value, 0), Self.st("s0", value, 0)]
            for action in pair {
                let result: Result<Outcome, ActionRejected> = locked.apply(action)
                #expect(result == .failure(ActionRejected(reason: .lockedSource)), "\(action)")
                #expect(Self.rejection(result)?.cue == .lockSource, "\(action)")
                #expect(locked == lockedBefore, "\(action)")
                refused += 1
            }
        }
        #expect(refused == 16)
    }

    @Test func us2UnknownSourcesAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.fxSmall())
        let smallBefore: Play = small
        let sourceIDs: [String] = [
            "s2", "s3", "s9", "s10", "s01", "s00", "s-1", "s+1", "S1", "s 1", "s1 ", " s1", "s", "x", "", "s1s0", "1",
            "source1", "l1", "f1", "s１",
        ]
        for id in sourceIDs {
            let actions: [Action] = [
                Self.tu(id, 0, 1), Self.tu(id, 9, 1), Self.st(id, 0, 1), Self.st(id, 7, 1), Self.tu(id, -1, 1),
            ]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownSource)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeSource, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Values outside 0 … 7 on both sources, for turns and steps.
        for source in ["s0", "s1"] {
            let actions: [Action] = [
                Self.tu(source, 8, 1), Self.tu(source, -1, 1), Self.tu(source, 100, 1), Self.tu(source, Int.min, 1),
                Self.st(source, 8, 1), Self.st(source, -1, 1), Self.st(source, Int.max, 1),
            ]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .valueOutOfRange)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeSource, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryEditAndUndoStillWorks() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            let aim: Int = tick % 2 == 1 ? 3 : 2
            #expect(play.apply(Self.tu("s0", aim, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 6)
        #expect(play.setting.line == Self.smallStart)
        let before: Play = play
        // Every legal edit of the start is refused for the budget, with the flash cue.
        let edits: [AuroraGeodeEdit] = Crystal.moves(level, play.setting)
        #expect(edits.count == 23)
        for edit in edits {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.action(edit, 7))
            #expect(result == .failure(ActionRejected(reason: .budgetExhausted)), "\(edit)")
            #expect(Self.rejection(result)?.cue == .flashBudget, "\(edit)")
            #expect(play == before, "\(edit)")
        }
        // Commit, restart, undo and redo are never refused for the budget; undo refunds one edit each.
        #expect(Self.outcomeText(play.apply(.commit(tick: 7))) == "failedCommit:" + Self.startDark)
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
        #expect(play.apply(Self.st("s1", 4, 0)) == .success(.open))
        let one: String = play.fingerprint
        #expect(play.apply(Self.st("s0", 6, 1)) == .success(.open))
        let two: String = play.fingerprint
        #expect(play.setting.line == "3.2/2,2.1/5")
        #expect(play.apply(.undo(tick: 2)) == .success(.open))
        #expect(play.fingerprint == one)
        #expect(play.apply(.undo(tick: 3)) == .success(.open))
        #expect(play.fingerprint == start)
        #expect(play.setting.line == Self.smallStart)
        #expect(play.edits == 0)
        #expect(!play.canUndo)
        #expect(play.canRedo)
        #expect(play.apply(.redo(tick: 4)) == .success(.open))
        #expect(play.fingerprint == one)
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == two)
        #expect(!play.canRedo)
    }

    @Test func us4AS2FailedCommitLeavesSettingEditsAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let witness: [Action] = Self.witness(from: 0)
        for index in 0..<3 {
            #expect(play.apply(witness[index]) == .success(.open))
            #expect(play.setting.line == Self.witnessLines[index])
        }
        #expect(play.apply(.undo(tick: 3)) == .success(.open))
        let before: Play = play
        let dark: AuroraGeodeJudgement = .dark(facet: 4, band: 1)
        #expect(play.apply(.commit(tick: 4)) == .success(.failedCommit(dark)))
        #expect(play.setting == before.setting)
        #expect(play.edits == before.edits)
        #expect(play.canUndo == before.canUndo)
        #expect(play.canRedo == before.canRedo)
        #expect(play.canRedo)
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit:dark:4.1")
        #expect(play.fingerprint != before.fingerprint)
        // A repeated commit gives the same judgement; the redo list survives both commits.
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(dark)))
        #expect(play.apply(.redo(tick: 6)) == .success(.open))
        #expect(play.setting.line == Self.witnessLines[2])
        #expect(play.apply(.commit(tick: 7)) == .success(.failedCommit(.dark(facet: 2, band: 0))))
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
            #expect(play.setting.line == Self.witnessLines[index])
            #expect(Crystal.physicalJudge(level, play.setting).canonicalText == Self.witnessTexts[index])
            #expect(Reference.judgeText(level, play.setting) == Self.witnessTexts[index])
        }
        // A free action costs nothing: commit (failed or not), undo refunds, redo re-spends, restart resets.
        var copy: Play = play
        #expect(copy.apply(.undo(tick: 4)) == .success(.open))
        #expect(copy.edits == 3)
        #expect(copy.apply(.commit(tick: 5)) == .success(.failedCommit(.dark(facet: 2, band: 0))))
        #expect(copy.edits == 3)
        #expect(copy.apply(.redo(tick: 6)) == .success(.open))
        #expect(copy.edits == 4)
        #expect(copy.apply(.restart(tick: 7)) == .success(.open))
        #expect(copy.edits == 0)
        // The solving commit ends play.
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.edits == 4)
        #expect(play.setting.line == "3.1/3,2.1/5")
        // The mirror solution is solved too (two solving settings on the fixture).
        #expect(Crystal.physicalJudge(level, Fixture.setting("2.1/5,3.1/3")) == .solved)
        // A commit with the budget spent: `r03-g23-tight` (budget 1) fails, then solves after undo and a turn.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.tu("s0", 0, 0)) == .success(.open))
        #expect(tight.edits == 1)
        #expect(tight.apply(.commit(tick: 1)) == .success(.failedCommit(.dark(facet: 0, band: 0))))
        #expect(tight.apply(Self.tu("s0", 1, 2)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 2)) == .success(.open))
        #expect(tight.apply(Self.tu("s0", 1, 3)) == .success(.open))
        #expect(tight.setting.line == "1.2/1")
        #expect(tight.edits == tight.level.budget)
        #expect(tight.apply(.commit(tick: 4)) == .success(.solved))
        // The locked level's 2-edit solution.
        var locked: Play = Play(level: try Fixture.locked())
        #expect(locked.apply(Self.tu("s1", 2, 0)) == .success(.open))
        #expect(locked.apply(Self.st("s1", 3, 1)) == .success(.open))
        #expect(locked.setting.line == "5.1/5,3.4/2")
        #expect(locked.apply(.commit(tick: 2)) == .success(.solved))
    }

    @Test func everyActionAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        for action in Self.witness(from: 0) { #expect(play.apply(action) == .success(.open)) }
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        let ended: Play = play
        let actions: [Action] = [
            Self.tu("s0", 4, 5), Self.st("s0", 0, 5), .undo(tick: 5), .redo(tick: 5), .restart(tick: 5),
            .commit(tick: 5), Self.tu("x", 9, -1), .commit(tick: 4),
        ]
        for action in actions {
            let result: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(result == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(result)?.cue == ActionRejected.Cue.none, "\(action)")
            #expect(play == ended, "\(action)")
        }
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let opposite: Level = try Fixture.cxOpposite()
        var play: Play = Play(level: opposite)
        #expect(play.apply(.commit(tick: 0)) == .success(.impossible))
        #expect(play.outcome.hasEnded)
        #expect(play.edits == 0)
        let ended: Play = play
        let endedActions: [Action] = [
            Self.tu("s0", 4, 1), .undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1),
        ]
        for action in endedActions {
            #expect(play.apply(action) == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(play == ended, "\(action)")
        }
        // The other two counterexamples report impossible at their start too.
        let others: [Level] = [try Fixture.cxSpill(), try Fixture.cxCollide()]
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
        #expect(p1.apply(Self.st("s1", 4, 0)) == .success(.open))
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
        #expect(p4.apply(Self.st("s1", 4, 0)) == .success(.open))
        #expect(p4.apply(Self.st("s0", 6, 1)) == .success(.open))
        let twoEdits: String = p4.fingerprint
        #expect(p4.apply(.restart(tick: 2)) == .success(.open))
        #expect(p4.fingerprint == start)
        #expect(p4.edits == 0)
        #expect(p4.apply(.undo(tick: 3)) == .success(.open))
        #expect(p4.fingerprint == twoEdits)
        #expect(p4.setting.line == "3.2/2,2.1/5")
        cases += 1
        // 5. The redone restart.
        #expect(p4.apply(.redo(tick: 4)) == .success(.open))
        #expect(p4.fingerprint == start)
        cases += 1
        // 6. Redo cleared by a new edit.
        var p6: Play = Play(level: level)
        #expect(p6.apply(Self.st("s1", 4, 0)) == .success(.open))
        #expect(p6.apply(.undo(tick: 1)) == .success(.open))
        #expect(p6.canRedo)
        #expect(p6.apply(Self.st("s0", 6, 2)) == .success(.open))
        #expect(!p6.canRedo)
        #expect(p6.apply(.redo(tick: 3)) == .failure(ActionRejected(reason: .nothingToRedo)))
        cases += 1
        // 7. Redo cleared by a restart.
        var p7: Play = Play(level: level)
        #expect(p7.apply(Self.st("s1", 4, 0)) == .success(.open))
        #expect(p7.apply(.undo(tick: 1)) == .success(.open))
        #expect(p7.apply(.restart(tick: 2)) == .success(.open))
        #expect(p7.apply(.redo(tick: 3)) == .failure(ActionRejected(reason: .nothingToRedo)))
        #expect(p7.fingerprint == start)
        cases += 1
        // 8. Undo after a failed commit returns to the state before the last edit, outcome open.
        var p8: Play = Play(level: level)
        #expect(p8.apply(Self.st("s1", 4, 0)) == .success(.open))
        #expect(Self.outcomeText(p8.apply(.commit(tick: 1))) == "failedCommit:" + Self.startDark)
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
            Self.st("s1", 4, 0), Self.st("s0", 6, 1), Self.st("s0", 6, 2), Self.tu("s0", 0, 3), Self.tu("s0", 1, 4),
            Self.tu("s0", 2, 5),
        ]
        let chainLines: [String] = [
            "3.3/2,2.1/5", "3.2/2,2.1/5", "3.1/2,2.1/5", "3.1/0,2.1/5", "3.1/1,2.1/5", "3.1/2,2.1/5",
        ]
        var prints: [String] = [start]
        for index in 0..<chain.count {
            #expect(p10.apply(chain[index]) == .success(.open))
            #expect(p10.setting.line == chainLines[index])
            prints.append(p10.fingerprint)
        }
        // The same setting after 3 and after 6 edits has different fingerprints.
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
        // Two plays reaching one setting by different ticks agree; another level's play differs.
        var early: Play = Play(level: try Fixture.fxSmall())
        var late: Play = Play(level: try Fixture.fxSmall())
        #expect(early.apply(Self.st("s1", 4, 0)) == .success(.open))
        #expect(late.apply(Self.st("s1", 4, 1_000)) == .success(.open))
        #expect(early.fingerprint == late.fingerprint)
        #expect(early != late)
        let other: Play = Play(level: try Fixture.locked())
        #expect(other.fingerprint != Play(level: try Fixture.fxSmall()).fingerprint)
    }

    /// `action` with its tick mapped through t ↦ 3t + 7.
    static func shifted(_ action: Action) -> Action {
        let tick: Int = 3 * action.tick + 7
        switch action {
        case .turn(let source, let aim, _): return .turn(source: source, aim: aim, tick: tick)
        case .step(let source, let direction, _): return .step(source: source, direction: direction, tick: tick)
        case .undo: return .undo(tick: tick)
        case .redo: return .redo(tick: tick)
        case .restart: return .restart(tick: tick)
        case .commit: return .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .failedCommit(.dark(facet: 4, band: 1)), .failedCommit(.stray(facet: 6, band: 2)), .solved,
            .impossible,
        ]
        let texts: [String] = ["open", "failedCommit:dark:4.1", "failedCommit:stray:6.2", "solved", "impossible"]
        let ended: [Bool] = [false, false, false, true, true]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
        #expect(Set(texts).count == texts.count)
    }

    @Test func actionsRoundTripThroughJSON() throws {
        let actions: [Action] = [
            Self.tu("s0", 3, 0), Self.st("s1", 4, 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4),
            .commit(tick: 5), Self.tu("", -1, 6),
        ]
        let data: Data = try JSONEncoder().encode(actions)
        let decoded: [Action] = try JSONDecoder().decode([Action].self, from: data)
        #expect(decoded == actions)
    }
}
