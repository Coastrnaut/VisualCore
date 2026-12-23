// MoireObservatoryPlayTests — feature R03-G22-01 T-R03G2201-008 (agent B) (FR-R03G2201-008, 009, 011; User Stories 2
// and 4; spec §Replay, invalid actions, UI and limits; contracts/moire-observatory-core.md). The play of a Moire
// Observatory level: a fixed script of 91 actions (54 on `r03-g22-fx-small`, 26 on `r03-g22-locked` and 11 on
// counterexample 1 `r03-g22-cx-parity`) gives exactly the expected settings and rejections — all 9 rejection reasons,
// each with the cue of spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged:
// `unknownLayer` for `l3`, `l01`, `x` and the empty id; `valueOutOfRange` for rotation 8 and −1, offset 3 on `l1`
// (period 3), offset 2 on the locked `l0` (value before lock); `lockedLayer` for `l0`, and `l0` and `l1` on
// `r03-g22-locked` (also with the value they hold: lock before unchanged); `unchanged`; `budgetExhausted`;
// `levelEnded` for a set, undo, redo, restart and commit after `solved` and after `impossible`; `staleTick` for an
// equal tick, a lower tick and a negative first tick; `nothingToUndo`; `nothingToRedo` — and the check order (ended,
// stale, layer, value, lock, unchanged, budget); US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the commit outcomes
// (solved after the 4-edit witness `l1` rotation 0, `l1` offset 1, `l2` rotation 2, `l2` offset 1; failed commits
// `missing:5.2`, `strays:3` and `forbidden:6.5` that leave the setting, the edits and the undo and redo lists
// unchanged and play open; a commit with the budget spent; a repeated commit with the same judgement; `impossible` on
// a `certifiedImpossible` level); an edit costs 1 edit, the other actions none; undo, redo and restart restore exact
// fingerprints (18 cases, among them an undone restart, a restart at the start, redo cleared by a new edit and by a
// restart); the same accepted actions on different ticks give the same fingerprints. The SHA-256 of the script's
// fingerprints, each followed by LF, is pinned (FR-R03G2201-011): "RECORD" until two host runs agree; `checkPin`
// then prints the value and records an issue.
//
// Every setting line, judgement text and rejection below was printed on 2026-12-23 by agent B's Python play model
// (the validation order of spec §Replay over the lead's independent sky model in
// `.autonomy/private/lead-scripts/g2201/`), never typed from memory. The script chain depends on the level
// fingerprints, so it is read from the first host run.
//
// Fixture levels (a setting line lists per layer `rotation/offset`):
// - `r03-g22-fx-small`: 8 × 7, layers (period, rotation, offset) (2,2,1) (3,7,0) (4,5,3), `l0` locked, budget 6,
//   start `2/1,7/0,5/3` (`missing:5.2`); the only solving setting `2/1,0/1,2/1` (`solved:2`, 4 edits);
//   `2/1,1/0,2/1` is `strays:3`, `2/1,4/1,2/1` is `forbidden:6.5`.
// - `r03-g22-locked`: 7 × 7, (3,4,2) (2,5,0) (5,7,1), `l0` and `l1` locked, budget 3, start `4/2,5/0,7/1`
//   (`missing:4.1`); `4/2,5/0,0/1` is `solved:0` (1 edit).
// - `r03-g22-cx-parity`: 4 × 4, (2,2,1) (2,3,1), `l0` locked, budget 3, certified impossible; every setting
//   physically `missing:2.2`.
// - `r03-g22-tight`: 3 × 4, (2,1,0) (4,2,2), `l0` locked, budget 1, start `1/0,2/2` (`missing:1.0`); `1/0,1/2` is
//   `strays:2` and `1/0,2/3` `solved:0`.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

@Suite struct MoireObservatoryPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G2201-008, FR-R03G2201-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "14526eac4b0b99cde443d4d96112b88733abe61ce008de1864e1710ca5244241"

    typealias Action = MoireObservatoryAction
    typealias Play = MoireObservatoryPlay
    typealias Outcome = MoireObservatoryPlay.Outcome
    typealias Level = MoireObservatoryLevel
    typealias Sky = MoireObservatorySky
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    typealias Fixture = MoireObservatoryFixtures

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

    /// A rotation edit of layer `layer` to `value` on `tick`.
    static func sr(_ layer: String, _ value: Int, _ tick: Int) -> Action {
        .setRotation(layer: layer, value: value, tick: tick)
    }

    /// An offset edit of layer `layer` to `value` on `tick`.
    static func so(_ layer: String, _ value: Int, _ tick: Int) -> Action {
        .setOffset(layer: layer, value: value, tick: tick)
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

    /// The play action of `edit` on `tick` (layer id `l<k>` written here).
    static func action(_ edit: MoireDialEdit, _ tick: Int) -> Action {
        switch edit.dial {
        case .rotation: sr("l\(edit.layer)", edit.value, tick)
        case .offset: so("l\(edit.layer)", edit.value, tick)
        }
    }

    /// The start line of fx-small.
    static let smallStart: String = "2/1,7/0,5/3"
    /// The only solving setting of fx-small (4 edits).
    static let smallSolution: String = "2/1,0/1,2/1"
    /// The judgement text of fx-small's start (and of every setting 1 … 3 edits along the witness).
    static let startMissing: String = "missing:5.2"

    /// The fx-small witness (`l1` rotation 0, `l1` offset 1, `l2` rotation 2, `l2` offset 1) on ticks
    /// `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [sr("l1", 0, tick), so("l1", 1, tick + 1), sr("l2", 2, tick + 2), so("l2", 1, tick + 3)]
    }

    /// The setting lines along the witness, after each of its 4 edits.
    static let witnessLines: [String] = ["2/1,0/0,5/3", "2/1,0/1,5/3", "2/1,0/1,2/3", "2/1,0/1,2/1"]

    /// The fixed script on fx-small (budget 6, `l0` locked). In order: empty undo and redo before the first tick; a
    /// failed commit on tick 0 and an equal stale tick; unknown layers (a layer past the last, a leading zero, other
    /// text, an empty id); values out of range (rotation 8 and −1, offset 3 on period 3); the locked `l0`, offset 2 on
    /// `l0` (value before lock), layer before value, stale before layer; unchanged values (`l1` rotation 7, `l2`
    /// offset 3); `l1` rotation 0 (US2 AS1) and its failed commit; undo, redo, undo; `l1` offset 1 again, redo
    /// cleared by it; `l2` rotation 2 and its undo; a restart and its undo; four edits spending the budget, a failed
    /// commit repeated; the budget refused, unchanged, lock and value reported before it; four undos; the witness's
    /// last two edits, a stale tick, the solving commit and the level-ended refusals of every action kind (ended
    /// before stale).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "2/1,7/0,5/3", 0, "failedCommit:missing:5.2", 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(sr("l3", 0, 1), .unknownLayer, .shakeDial))
        r.append(reject(sr("l01", 0, 1), .unknownLayer, .shakeDial))
        r.append(reject(so("x", 0, 1), .unknownLayer, .shakeDial))
        r.append(reject(sr("", 0, 1), .unknownLayer, .shakeDial))
        r.append(reject(sr("l1", 8, 1), .valueOutOfRange, .shakeDial))
        r.append(reject(sr("l1", -1, 1), .valueOutOfRange, .shakeDial))
        r.append(reject(so("l1", 3, 1), .valueOutOfRange, .shakeDial))
        r.append(reject(sr("l0", 0, 1), .lockedLayer, .lockDial))
        r.append(reject(so("l0", 2, 1), .valueOutOfRange, .shakeDial))
        r.append(reject(so("l0", 0, 1), .lockedLayer, .lockDial))
        r.append(reject(sr("l3", 8, 1), .unknownLayer, .shakeDial))
        r.append(reject(sr("l3", 8, 0), .staleTick, .none))
        r.append(reject(sr("l1", 7, 1), .unchanged, .none))
        r.append(reject(so("l2", 3, 1), .unchanged, .none))
        r.append(accept(sr("l1", 0, 1), "2/1,0/0,5/3", 1, "open", 1))
        r.append(accept(.commit(tick: 2), "2/1,0/0,5/3", 1, "failedCommit:missing:5.2", 2))
        r.append(accept(so("l1", 1, 3), "2/1,0/1,5/3", 2, "open", 3))
        r.append(accept(.undo(tick: 4), "2/1,0/0,5/3", 1, "open", 4))
        r.append(accept(.redo(tick: 5), "2/1,0/1,5/3", 2, "open", 5))
        r.append(accept(.undo(tick: 6), "2/1,0/0,5/3", 1, "open", 6))
        r.append(accept(so("l1", 1, 7), "2/1,0/1,5/3", 2, "open", 7))
        r.append(reject(.redo(tick: 8), .nothingToRedo, .none))
        r.append(accept(sr("l2", 2, 8), "2/1,0/1,2/3", 3, "open", 8))
        r.append(accept(.undo(tick: 9), "2/1,0/1,5/3", 2, "open", 9))
        r.append(accept(.restart(tick: 10), "2/1,7/0,5/3", 0, "open", 10))
        r.append(accept(.undo(tick: 11), "2/1,0/1,5/3", 2, "open", 11))
        r.append(accept(sr("l2", 4, 12), "2/1,0/1,4/3", 3, "open", 12))
        r.append(accept(so("l2", 0, 13), "2/1,0/1,4/0", 4, "open", 13))
        r.append(accept(sr("l1", 3, 14), "2/1,3/1,4/0", 5, "open", 14))
        r.append(accept(so("l1", 2, 15), "2/1,3/2,4/0", 6, "open", 15))
        r.append(accept(.commit(tick: 16), "2/1,3/2,4/0", 6, "failedCommit:missing:5.2", 16))
        r.append(accept(.commit(tick: 17), "2/1,3/2,4/0", 6, "failedCommit:missing:5.2", 17))
        r.append(reject(so("l2", 1, 18), .budgetExhausted, .flashBudget))
        r.append(reject(so("l2", 0, 18), .unchanged, .none))
        r.append(reject(sr("l0", 1, 18), .lockedLayer, .lockDial))
        r.append(reject(sr("l2", 9, 18), .valueOutOfRange, .shakeDial))
        r.append(accept(.undo(tick: 18), "2/1,3/1,4/0", 5, "open", 18))
        r.append(accept(.undo(tick: 19), "2/1,0/1,4/0", 4, "open", 19))
        r.append(accept(.undo(tick: 20), "2/1,0/1,4/3", 3, "open", 20))
        r.append(accept(.undo(tick: 21), "2/1,0/1,5/3", 2, "open", 21))
        r.append(accept(sr("l2", 2, 22), "2/1,0/1,2/3", 3, "open", 22))
        r.append(accept(so("l2", 1, 23), "2/1,0/1,2/1", 4, "open", 23))
        r.append(reject(.undo(tick: 23), .staleTick, .none))
        r.append(accept(.commit(tick: 24), "2/1,0/1,2/1", 4, "solved", 24))
        r.append(reject(sr("l1", 1, 25), .levelEnded, .none))
        r.append(reject(.undo(tick: 25), .levelEnded, .none))
        r.append(reject(.redo(tick: 25), .levelEnded, .none))
        r.append(reject(.restart(tick: 26), .levelEnded, .none))
        r.append(reject(.commit(tick: 26), .levelEnded, .none))
        r.append(reject(sr("x", 9, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g22-locked` (`l0` and `l1` locked, `l2` period 5, budget 3): the
    /// locked layers refused (also with the value they hold: lock before unchanged), value before lock, an offset
    /// equal to the period, a fourth layer on a level of 3; a failed commit (`missing:4.1`); two edits and a failed
    /// commit; an undone restart, a restart that clears redo; three edits spending the budget, the budget refused and
    /// the lock reported before it; three undos; the one-edit solution, the solving commit and the level-ended
    /// refusals.
    static func lockedScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(sr("l0", 0, 0), .lockedLayer, .lockDial))
        r.append(reject(so("l1", 1, 0), .lockedLayer, .lockDial))
        r.append(reject(so("l1", 2, 0), .valueOutOfRange, .shakeDial))
        r.append(reject(sr("l1", 5, 0), .lockedLayer, .lockDial))
        r.append(reject(so("l2", 5, 0), .valueOutOfRange, .shakeDial))
        r.append(reject(sr("l3", 0, 0), .unknownLayer, .shakeDial))
        r.append(accept(.commit(tick: 0), "4/2,5/0,7/1", 0, "failedCommit:missing:4.1", 0))
        r.append(accept(so("l2", 0, 1), "4/2,5/0,7/0", 1, "open", 1))
        r.append(accept(sr("l2", 3, 2), "4/2,5/0,3/0", 2, "open", 2))
        r.append(accept(.commit(tick: 3), "4/2,5/0,3/0", 2, "failedCommit:missing:4.1", 3))
        r.append(accept(.restart(tick: 4), "4/2,5/0,7/1", 0, "open", 4))
        r.append(accept(.undo(tick: 5), "4/2,5/0,3/0", 2, "open", 5))
        r.append(accept(.restart(tick: 6), "4/2,5/0,7/1", 0, "open", 6))
        r.append(reject(.redo(tick: 7), .nothingToRedo, .none))
        r.append(accept(sr("l2", 1, 7), "4/2,5/0,1/1", 1, "open", 7))
        r.append(accept(sr("l2", 2, 8), "4/2,5/0,2/1", 2, "open", 8))
        r.append(accept(sr("l2", 3, 9), "4/2,5/0,3/1", 3, "open", 9))
        r.append(reject(sr("l2", 4, 10), .budgetExhausted, .flashBudget))
        r.append(reject(sr("l0", 4, 10), .lockedLayer, .lockDial))
        r.append(accept(.undo(tick: 10), "4/2,5/0,2/1", 2, "open", 10))
        r.append(accept(.undo(tick: 11), "4/2,5/0,1/1", 1, "open", 11))
        r.append(accept(.undo(tick: 12), "4/2,5/0,7/1", 0, "open", 12))
        r.append(accept(sr("l2", 0, 13), "4/2,5/0,0/1", 1, "open", 13))
        r.append(accept(.commit(tick: 14), "4/2,5/0,0/1", 1, "solved", 14))
        r.append(reject(so("l2", 0, 15), .levelEnded, .none))
        r.append(reject(.restart(tick: 15), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, a third
    /// layer on a level of 2, an offset equal to the period 2; `l1` rotation 0 (accepted), the impossible commit and
    /// the level-ended refusals (ended before stale).
    static func parityScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(sr("l2", 0, 0), .unknownLayer, .shakeDial))
        r.append(reject(so("l1", 2, 0), .valueOutOfRange, .shakeDial))
        r.append(accept(sr("l1", 0, 0), "2/1,0/1", 1, "open", 0))
        r.append(accept(.commit(tick: 1), "2/1,0/1", 1, "impossible", 1))
        r.append(reject(so("l1", 0, 2), .levelEnded, .none))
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
        let parity: Level = try Fixture.cxParity()
        return [(script(), small), (lockedScript(), locked), (parityScript(), parity)]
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
                #expect(play.setting == IndependentSky.setting(line), "\(label) action \(index)")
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
        #expect(small.startSetting.line == Self.smallStart)
        #expect(small.budget == 6)
        #expect(small.layerCount == 3)
        #expect(small.periods == [2, 3, 4])
        #expect(small.locked == [0])
        #expect(small.freeLayers == [1, 2])
        #expect(!small.certifiedImpossible)
        let lines: [String] = [
            "2/1,7/0,5/3", "2/1,0/0,5/3", "2/1,0/1,5/3", "2/1,0/1,2/3", "2/1,0/1,4/3", "2/1,0/1,4/0", "2/1,3/1,4/0",
            "2/1,3/2,4/0", "2/1,0/1,2/1", "2/1,1/0,2/1", "2/1,4/1,2/1", "2/1,1/0,5/3", "2/1,1/0,2/3", "2/1,4/0,5/3",
            "2/1,4/1,5/3", "2/1,4/1,2/3",
        ]
        let texts: [String] = [
            "missing:5.2", "missing:5.2", "missing:5.2", "missing:5.2", "missing:5.2", "missing:5.2", "missing:5.2",
            "missing:5.2", "solved:2", "strays:3", "forbidden:6.5", "missing:5.2", "missing:5.2", "missing:5.2",
            "missing:5.2", "missing:5.2",
        ]
        #expect(lines.count == texts.count)
        for index in 0..<lines.count {
            let setting: MoireSetting = IndependentSky.setting(lines[index])
            #expect(setting.line == lines[index], "\(index)")
            #expect(Sky.judge(small, setting).canonicalText == texts[index], "\(index)")
            #expect(Sky.physicalJudge(small, setting).canonicalText == texts[index], "\(index)")
            #expect(IndependentSky.judgement(small, setting) == texts[index], "\(index)")
        }
        let locked: Level = try Fixture.locked()
        #expect(locked.budget == 3)
        #expect(locked.periods == [3, 2, 5])
        #expect(locked.locked == [0, 1])
        #expect(locked.freeLayers == [2])
        #expect(locked.startSetting.line == "4/2,5/0,7/1")
        let lockedLines: [String] = [
            "4/2,5/0,7/1", "4/2,5/0,7/0", "4/2,5/0,3/0", "4/2,5/0,1/1", "4/2,5/0,2/1", "4/2,5/0,3/1", "4/2,5/0,0/1",
        ]
        let lockedTexts: [String] = [
            "missing:4.1", "missing:4.1", "missing:4.1", "missing:4.4", "missing:4.1", "missing:4.1", "solved:0",
        ]
        for index in 0..<lockedLines.count {
            let setting: MoireSetting = IndependentSky.setting(lockedLines[index])
            #expect(Sky.judge(locked, setting).canonicalText == lockedTexts[index], "locked \(index)")
            #expect(IndependentSky.judgement(locked, setting) == lockedTexts[index], "locked \(index)")
        }
        let parity: Level = try Fixture.cxParity()
        #expect(parity.certifiedImpossible)
        #expect(parity.budget == 3)
        #expect(parity.startSetting.line == "2/1,3/1")
        let turned: MoireSetting = IndependentSky.setting("2/1,0/1")
        #expect(Sky.judge(parity, parity.startSetting) == .impossible)
        #expect(Sky.physicalJudge(parity, parity.startSetting).canonicalText == "missing:2.2")
        #expect(Sky.judge(parity, turned) == .impossible)
        #expect(Sky.physicalJudge(parity, turned).canonicalText == "missing:2.2")
        let tight: Level = try Fixture.tight()
        #expect(tight.budget == 1)
        #expect(tight.startSetting.line == "1/0,2/2")
        #expect(Sky.judge(tight, tight.startSetting).canonicalText == "missing:1.0")
        #expect(Sky.judge(tight, IndependentSky.setting("1/0,1/2")).canonicalText == "strays:2")
        #expect(Sky.judge(tight, IndependentSky.setting("1/0,2/3")).canonicalText == "solved:0")
    }

    @Test func startState() throws {
        let level: Level = try Fixture.fxSmall()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.setting == level.startSetting)
        #expect(play.setting.line == Self.smallStart)
        #expect(play.setting.rotations == [2, 7, 5])
        #expect(play.setting.offsets == [1, 0, 3])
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
        // The locked level starts with its locked layers' stored values.
        let locked: Play = Play(level: try Fixture.locked())
        #expect(locked.setting.line == "4/2,5/0,7/1")
        #expect(locked.setting.rotations == [4, 5, 7])
        #expect(locked.setting.offsets == [2, 0, 1])
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 54)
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
        #expect(total == 91)
        #expect(total >= 40)
        #expect(rejections == 49)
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
        #expect(total == 91)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        print("MoireObservatoryPlayTests script chain: \(digest)")
        checkPin("play-chain", digest, Self.pinnedScriptChain)
    }

    @Test func rejectionOrderAndCues() {
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownLayer, .valueOutOfRange, .lockedLayer, .unchanged, .budgetExhausted,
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
            Self.sr("l0", 0, 6).tick, Self.so("l0", 0, 7).tick, Action.undo(tick: 8).tick, Action.redo(tick: 9).tick,
            Action.restart(tick: 10).tick, Action.commit(tick: 11).tick,
        ]
        #expect(ticks == [6, 7, 8, 9, 10, 11])
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1TurningL1ToRotation0SpendsOneEditAndStaysMissing() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.sr("l1", 0, 0)) == .success(.open))
        #expect(play.setting.line == "2/1,0/0,5/3")
        #expect(play.setting.rotations == [2, 0, 5])
        #expect(play.setting.offsets == [1, 0, 3])
        #expect(play.edits == 1)
        let missing: MoireJudgement = .missing(MoirePoint(x: 5, y: 2))
        #expect(Sky.judge(level, play.setting) == missing)
        #expect(Sky.judge(level, play.setting).canonicalText == Self.startMissing)
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(missing)))
        #expect(play.apply(Self.sr("l1", 7, 2)) == .success(.open))
        #expect(play.setting == level.startSetting)
        #expect(play.edits == 2)
        // The same setting with other edits spent has another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every edit of the start (19 of them, in the order of `moves`) sets exactly one dial for one edit.
        let after: [String] = [
            "2/1,0/0,5/3", "2/1,1/0,5/3", "2/1,2/0,5/3", "2/1,3/0,5/3", "2/1,4/0,5/3", "2/1,5/0,5/3", "2/1,6/0,5/3",
            "2/1,7/1,5/3", "2/1,7/2,5/3", "2/1,7/0,0/3", "2/1,7/0,1/3", "2/1,7/0,2/3", "2/1,7/0,3/3", "2/1,7/0,4/3",
            "2/1,7/0,6/3", "2/1,7/0,7/3", "2/1,7/0,5/0", "2/1,7/0,5/1", "2/1,7/0,5/2",
        ]
        let edits: [MoireDialEdit] = Sky.moves(level, level.startSetting)
        #expect(edits.count == 19)
        #expect(edits.count == after.count)
        for index in 0..<min(edits.count, after.count) {
            let edit: MoireDialEdit = edits[index]
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.action(edit, 0))
            #expect(result == .success(.open), "\(edit)")
            #expect(one.setting.line == after[index], "\(edit)")
            #expect(one.setting == Sky.applied(level, level.startSetting, edit), "\(edit)")
            #expect(one.edits == 1, "\(edit)")
            let committed: Result<Outcome, ActionRejected> = one.apply(.commit(tick: 1))
            #expect(Self.outcomeText(committed) == "failedCommit:" + Self.startMissing, "\(edit)")
        }
    }

    @Test func us2AS2RefusalsLeaveTheFingerprintUnchanged() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [
            Self.sr("l3", 0, 1), Self.sr("l0", 0, 1), Self.sr("l1", 8, 1), Self.so("l1", 3, 1), Self.sr("l1", 7, 1),
            Self.so("l1", 0, 1), Self.so("l0", 0, 1), Self.so("l3", 0, 1), Self.sr("l2", -1, 1), Self.so("l2", 4, 1),
        ]
        let reasons: [Reason] = [
            .unknownLayer, .lockedLayer, .valueOutOfRange, .valueOutOfRange, .unchanged, .unchanged, .lockedLayer,
            .unknownLayer, .valueOutOfRange, .valueOutOfRange,
        ]
        let cues: [Cue] = [
            .shakeDial, .lockDial, .shakeDial, .shakeDial, .none, .none, .lockDial, .shakeDial, .shakeDial, .shakeDial,
        ]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == cues[index], "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // The locked layers of `r03-g22-locked` refuse every in-range value, the held one too; layer 2 edits.
        let lockedLevel: Level = try Fixture.locked()
        var locked: Play = Play(level: lockedLevel)
        let lockedBefore: Play = locked
        let lockedPrint: String = locked.fingerprint
        var refused: Int = 0
        for layer in [0, 1] {
            var dialActions: [Action] = []
            for value in 0..<8 { dialActions.append(Self.sr("l\(layer)", value, 0)) }
            for value in 0..<lockedLevel.periods[layer] { dialActions.append(Self.so("l\(layer)", value, 0)) }
            for action in dialActions {
                let result: Result<Outcome, ActionRejected> = locked.apply(action)
                #expect(result == .failure(ActionRejected(reason: .lockedLayer)), "\(action)")
                #expect(Self.rejection(result)?.cue == .lockDial, "\(action)")
                #expect(locked == lockedBefore, "\(action)")
                #expect(locked.fingerprint == lockedPrint, "\(action)")
                refused += 1
            }
        }
        #expect(refused == 21)
        #expect(locked.apply(Self.sr("l2", 0, 0)) == .success(.open))
        #expect(locked.setting.line == "4/2,5/0,0/1")
        #expect(locked.apply(.commit(tick: 1)) == .success(.solved))
    }

    @Test func us2UnknownLayersAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.fxSmall())
        let smallBefore: Play = small
        let layerIDs: [String] = [
            "l3", "l4", "l9", "l10", "l01", "l00", "l-1", "l+1", "L1", "l 1", "l1 ", " l1", "l", "x", "", "l1l0", "1",
            "layer1", "s1", "f1", "l１",
        ]
        for id in layerIDs {
            let actions: [Action] = [
                Self.sr(id, 0, 1), Self.sr(id, 9, 1), Self.so(id, 0, 1), Self.so(id, 7, 1), Self.sr(id, -1, 1),
            ]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownLayer)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeDial, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Values outside each dial, on every layer (the locked `l0` too: value before lock).
        let level: Level = try Fixture.fxSmall()
        for layer in 0..<level.layerCount {
            let actions: [Action] = [
                Self.sr("l\(layer)", 8, 1), Self.sr("l\(layer)", -1, 1), Self.sr("l\(layer)", 100, 1),
                Self.so("l\(layer)", level.periods[layer], 1), Self.so("l\(layer)", -1, 1), Self.so("l\(layer)", 6, 1),
            ]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .valueOutOfRange)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeDial, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // A third layer and an offset equal to the period on the two-layer counterexample.
        var parity: Play = Play(level: try Fixture.cxParity())
        let parityBefore: Play = parity
        let parityActions: [Action] = [Self.sr("l2", 0, 0), Self.so("l01", 0, 0), Self.so("l1", 2, 0)]
        let parityReasons: [Reason] = [.unknownLayer, .unknownLayer, .valueOutOfRange]
        for index in 0..<parityActions.count {
            let result: Result<Outcome, ActionRejected> = parity.apply(parityActions[index])
            #expect(result == .failure(ActionRejected(reason: parityReasons[index])), "\(parityActions[index])")
            #expect(parity == parityBefore, "\(parityActions[index])")
            #expect(parity.fingerprint == parityBefore.fingerprint, "\(parityActions[index])")
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryEditAndUndoStillWorks() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            let value: Int = tick % 2 == 1 ? 0 : 7
            #expect(play.apply(Self.sr("l1", value, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 6)
        #expect(play.setting.line == Self.smallStart)
        let before: Play = play
        // Every in-range value of every dial: the locked layer is refused first, then the held value (unchanged),
        // then the budget.
        var overBudget: Int = 0
        var unchanged: Int = 0
        var lockedCount: Int = 0
        for layer in 0..<level.layerCount {
            var dialActions: [Action] = []
            var heldFlags: [Bool] = []
            for value in 0..<8 {
                dialActions.append(Self.sr("l\(layer)", value, 7))
                heldFlags.append(play.setting.rotations[layer] == value)
            }
            for value in 0..<level.periods[layer] {
                dialActions.append(Self.so("l\(layer)", value, 7))
                heldFlags.append(play.setting.offsets[layer] == value)
            }
            for index in 0..<dialActions.count {
                let over: Result<Outcome, ActionRejected> = play.apply(dialActions[index])
                let isLocked: Bool = level.locked.contains(layer)
                let reason: Reason = isLocked ? .lockedLayer : (heldFlags[index] ? .unchanged : .budgetExhausted)
                #expect(over == .failure(ActionRejected(reason: reason)), "\(dialActions[index])")
                #expect(Self.rejection(over)?.cue == Cue(reason: reason), "\(dialActions[index])")
                #expect(play == before, "\(dialActions[index])")
                if isLocked {
                    lockedCount += 1
                } else if heldFlags[index] {
                    unchanged += 1
                } else {
                    overBudget += 1
                }
            }
        }
        #expect(overBudget == 19)
        #expect(unchanged == 4)
        #expect(lockedCount == 10)
        // Layer and value are reported before the budget.
        #expect(play.apply(Self.sr("l3", 0, 7)) == .failure(ActionRejected(reason: .unknownLayer)))
        #expect(play.apply(Self.so("l1", 3, 7)) == .failure(ActionRejected(reason: .valueOutOfRange)))
        #expect(Cue(reason: .budgetExhausted) == .flashBudget)
        // Commit, undo, redo and restart still work.
        let missing: MoireJudgement = .missing(MoirePoint(x: 5, y: 2))
        #expect(play.apply(.commit(tick: 7)) == .success(.failedCommit(missing)))
        #expect(play.apply(.undo(tick: 8)) == .success(.open))
        #expect(play.edits == 5)
        #expect(play.fingerprint == prints[5])
        #expect(play.setting.line == "2/1,0/0,5/3")
        #expect(play.apply(Self.sr("l1", 7, 9)) == .success(.open))
        #expect(play.fingerprint == prints[6])
        #expect(play.apply(.undo(tick: 10)) == .success(.open))
        #expect(play.apply(.redo(tick: 11)) == .success(.open))
        #expect(play.edits == 6)
        #expect(play.fingerprint == prints[6])
        #expect(play.apply(.restart(tick: 12)) == .success(.open))
        #expect(play.edits == 0)
        #expect(play.fingerprint == prints[0])
        // On the locked level (budget 3) the lock and the unchanged value are reported before the budget.
        var locked: Play = Play(level: try Fixture.locked())
        for tick in 0..<3 {
            #expect(locked.apply(Self.sr("l2", tick + 1, tick)) == .success(.open))
        }
        #expect(locked.edits == 3)
        #expect(locked.setting.line == "4/2,5/0,3/1")
        #expect(locked.apply(Self.sr("l1", 0, 3)) == .failure(ActionRejected(reason: .lockedLayer)))
        #expect(locked.apply(Self.sr("l2", 3, 3)) == .failure(ActionRejected(reason: .unchanged)))
        #expect(locked.apply(Self.sr("l2", 0, 3)) == .failure(ActionRejected(reason: .budgetExhausted)))
        // On `r03-g22-tight` (budget 1) one edit spends the whole budget.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.sr("l1", 1, 0)) == .success(.open))
        #expect(tight.setting.line == "1/0,1/2")
        #expect(tight.apply(Self.so("l1", 3, 1)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 1)) == .success(.open))
        #expect(tight.apply(Self.so("l1", 3, 2)) == .success(.open))
        #expect(tight.setting.line == "1/0,2/3")
        #expect(tight.apply(.commit(tick: 3)) == .success(.solved))
    }

    @Test func us4AS1UndoingTwoEditsRestoresTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        var prints: [String] = []
        let actions: [Action] = Self.witness(from: 1)
        for index in 0..<2 {
            #expect(play.apply(actions[index]) == .success(.open), "\(actions[index])")
            #expect(play.setting.line == Self.witnessLines[index], "\(index)")
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 2)
        #expect(play.apply(.undo(tick: 3)) == .success(.open))
        #expect(play.fingerprint == prints[0])
        #expect(play.apply(.undo(tick: 4)) == .success(.open))
        #expect(play.fingerprint == start)
        #expect(play.setting.line == Self.smallStart)
        #expect(play.edits == 0)
        #expect(!play.canUndo)
        for index in 0..<2 {
            #expect(play.apply(.redo(tick: 5 + index)) == .success(.open))
            #expect(play.fingerprint == prints[index], "redo \(index)")
        }
        #expect(play.edits == 2)
        #expect(!play.canRedo)
    }

    @Test func us4AS2FailedCommitLeavesSettingEditsAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        _ = play.apply(Self.sr("l1", 0, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.so("l1", 1, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let missing: MoireJudgement = .missing(MoirePoint(x: 5, y: 2))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(.failedCommit(missing)))
        #expect(play.outcome.canonicalText == "failedCommit:missing:5.2")
        #expect(play.setting.line == "2/1,0/0,5/3")
        #expect(play.edits == 1)
        #expect(!play.outcome.hasEnded)
        #expect(play.tick == 4)
        #expect(play.fingerprint != first)
        #expect(play.canUndo)
        #expect(play.canRedo)
        // The redo list survived the commit.
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == second)
        // The undo list holds exactly the two edits: the commit recorded nothing.
        _ = play.apply(.undo(tick: 6))
        #expect(play.fingerprint == first)
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == start)
        #expect(play.apply(.undo(tick: 8)) == .failure(ActionRejected(reason: .nothingToUndo)))
        // An edit after a failed commit is accepted and returns the outcome to open.
        #expect(play.apply(.commit(tick: 9)) == .success(.failedCommit(missing)))
        #expect(play.apply(Self.sr("l2", 0, 10)) == .success(.open))
        #expect(play.outcome == .open)
        #expect(play.edits == 1)
    }

    @Test func everyActionAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        for action in Self.witness(from: 1) { #expect(play.apply(action) == .success(.open), "\(action)") }
        #expect(play.setting.line == Self.smallSolution)
        #expect(play.edits == 4)
        #expect(play.apply(.commit(tick: 5)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.sr("l1", 1, 6), Self.so("l2", 0, 6), Self.sr("x", 9, 6), Self.sr("l0", 0, 6), Self.so("l1", 3, 6),
            .undo(tick: 6), .redo(tick: 6), .restart(tick: 6), .commit(tick: 6), .commit(tick: 2),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    // MARK: Commit outcomes and costs

    @Test func commitOutcomesAndEditCosts() throws {
        let level: Level = try Fixture.fxSmall()
        let missing: MoireJudgement = .missing(MoirePoint(x: 5, y: 2))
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
        #expect(once == .success(.failedCommit(missing)))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every edit costs exactly 1 edit; the witness spends 4 of the 6 and solves.
        var spent: Int = 0
        let witness: [Action] = Self.witness(from: 7)
        for index in 0..<witness.count {
            _ = play.apply(witness[index])
            spent += 1
            #expect(play.edits == spent, "\(witness[index])")
            #expect(play.setting.line == Self.witnessLines[index], "\(witness[index])")
        }
        #expect(play.edits == 4)
        #expect(play.setting.line == Self.smallSolution)
        #expect(Sky.judge(level, play.setting) == .solved(strays: 2))
        #expect(Sky.judge(level, play.setting).canonicalText == "solved:2")
        #expect(play.apply(.commit(tick: 11)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.edits == 4)

        // A failed commit with the budget spent keeps play open (`l1` rotation 0 and back three times).
        var spentPlay: Play = Play(level: level)
        for round in 0..<3 {
            _ = spentPlay.apply(Self.sr("l1", 0, 2 * round))
            _ = spentPlay.apply(Self.sr("l1", 7, 2 * round + 1))
        }
        #expect(spentPlay.edits == 6)
        #expect(spentPlay.setting == level.startSetting)
        #expect(spentPlay.apply(.commit(tick: 6)) == .success(.failedCommit(missing)))
        #expect(!spentPlay.outcome.hasEnded)
        let overBudget: Result<Outcome, ActionRejected> = spentPlay.apply(Self.so("l2", 1, 7))
        #expect(overBudget == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(spentPlay.apply(.commit(tick: 7)) == .success(.failedCommit(missing)))
        #expect(spentPlay.apply(.undo(tick: 8)) == .success(.open))
        #expect(spentPlay.edits == 5)
        #expect(spentPlay.setting.line == "2/1,0/0,5/3")

        // A strays failed commit: `l1` rotation 1, `l2` rotation 2, `l2` offset 1 give `2/1,1/0,2/1` (strays:3).
        var strays: Play = Play(level: level)
        let straysLines: [String] = ["2/1,1/0,5/3", "2/1,1/0,2/3", "2/1,1/0,2/1"]
        let straysActions: [Action] = [Self.sr("l1", 1, 0), Self.sr("l2", 2, 1), Self.so("l2", 1, 2)]
        for index in 0..<straysActions.count {
            #expect(strays.apply(straysActions[index]) == .success(.open), "\(straysActions[index])")
            #expect(strays.setting.line == straysLines[index], "\(straysActions[index])")
        }
        #expect(strays.apply(.commit(tick: 3)) == .success(.failedCommit(.strays(count: 3))))
        #expect(strays.outcome.canonicalText == "failedCommit:strays:3")
        #expect(!strays.outcome.hasEnded)
        #expect(strays.edits == 3)

        // A forbidden failed commit: `l1` rotation 4, `l1` offset 1, `l2` rotation 2, `l2` offset 1 give
        // `2/1,4/1,2/1` (forbidden:6.5), repeated with the same judgement.
        var forbidden: Play = Play(level: level)
        let forbiddenLines: [String] = ["2/1,4/0,5/3", "2/1,4/1,5/3", "2/1,4/1,2/3", "2/1,4/1,2/1"]
        let forbiddenActions: [Action] = [
            Self.sr("l1", 4, 0), Self.so("l1", 1, 1), Self.sr("l2", 2, 2), Self.so("l2", 1, 3),
        ]
        for index in 0..<forbiddenActions.count {
            #expect(forbidden.apply(forbiddenActions[index]) == .success(.open), "\(forbiddenActions[index])")
            #expect(forbidden.setting.line == forbiddenLines[index], "\(forbiddenActions[index])")
        }
        let forbiddenJudgement: MoireJudgement = .forbidden(MoirePoint(x: 6, y: 5))
        #expect(forbidden.apply(.commit(tick: 4)) == .success(.failedCommit(forbiddenJudgement)))
        let forbiddenPrint: String = forbidden.fingerprint
        #expect(forbidden.apply(.commit(tick: 5)) == .success(.failedCommit(forbiddenJudgement)))
        #expect(forbidden.fingerprint == forbiddenPrint)
        #expect(forbidden.outcome.canonicalText == "failedCommit:forbidden:6.5")
        #expect(forbidden.edits == 4)

        // A strays failed commit on `r03-g22-tight` (`1/0,1/2` is strays:2), then its solution.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(.commit(tick: 0)) == .success(.failedCommit(.missing(MoirePoint(x: 1, y: 0)))))
        #expect(tight.apply(Self.sr("l1", 1, 1)) == .success(.open))
        #expect(tight.apply(.commit(tick: 2)) == .success(.failedCommit(.strays(count: 2))))
        #expect(tight.outcome.canonicalText == "failedCommit:strays:2")
        #expect(tight.apply(.undo(tick: 3)) == .success(.open))
        #expect(tight.apply(Self.so("l1", 3, 4)) == .success(.open))
        #expect(tight.apply(.commit(tick: 5)) == .success(.solved))
        #expect(tight.edits == 1)

        // A missing failed commit on the locked level, then its one-edit solution.
        var locked: Play = Play(level: try Fixture.locked())
        let lockedStart: MoireJudgement = .missing(MoirePoint(x: 4, y: 1))
        #expect(locked.apply(.commit(tick: 0)) == .success(.failedCommit(lockedStart)))
        #expect(locked.outcome.canonicalText == "failedCommit:missing:4.1")
        _ = locked.apply(Self.sr("l2", 0, 1))
        #expect(locked.setting.line == "4/2,5/0,0/1")
        #expect(locked.apply(.commit(tick: 2)) == .success(.solved))
        #expect(locked.edits == 1)
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let level: Level = try Fixture.cxParity()
        #expect(level.certifiedImpossible)
        // At the start and after each of the 8 edits of the start.
        var starts: [Play] = [Play(level: level)]
        let edits: [MoireDialEdit] = Sky.moves(level, level.startSetting)
        #expect(edits.count == 8)
        for edit in edits {
            var play: Play = Play(level: level)
            #expect(play.apply(Self.action(edit, 0)) == .success(.open), "\(edit)")
            #expect(Sky.physicalJudge(level, play.setting).canonicalText == "missing:2.2", "\(edit)")
            starts.append(play)
        }
        #expect(starts.count == 9)
        var commits: Int = 0
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.outcome.canonicalText == "impossible")
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(Self.sr("l1", 1, 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(.commit(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 9)
        // The other two counterexamples report impossible at their start too, although they read forbidden and
        // strays physically.
        let others: [Level] = [try Fixture.cxForbidden(), try Fixture.cxStrays()]
        for other in others {
            #expect(other.certifiedImpossible)
            var play: Play = Play(level: other)
            #expect(play.apply(.commit(tick: 0)) == .success(.impossible), "\(other.id)")
            #expect(play.apply(.restart(tick: 1)) == .failure(ActionRejected(reason: .levelEnded)), "\(other.id)")
        }
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.sr("l1", 0, 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of an edit
        #expect(play.edits == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the edit
        cases += 1
        _ = play.apply(Self.so("l1", 1, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.sr("l2", 2, 5))
        let a3: String = play.fingerprint
        #expect(play.setting.line == "2/1,0/1,2/3")
        #expect(play.apply(Self.sr("l9", 0, 6)) == .failure(ActionRejected(reason: .unknownLayer)))
        #expect(play.fingerprint == a3)  // 3: an unknown layer changes nothing
        cases += 1
        #expect(play.apply(Self.sr("l2", 2, 6)) == .failure(ActionRejected(reason: .unchanged)))
        #expect(play.fingerprint == a3)  // 4: an unchanged value changes nothing
        cases += 1
        _ = play.apply(.undo(tick: 7))
        #expect(play.fingerprint == a2)  // 5: undo of the last edit
        #expect(play.edits == 2)
        cases += 1
        _ = play.apply(.redo(tick: 8))
        #expect(play.fingerprint == a3)  // 6: redo of it
        cases += 1
        _ = play.apply(.commit(tick: 9))
        #expect(play.outcome.canonicalText == "failedCommit:missing:5.2")
        #expect(play.fingerprint != a3)
        _ = play.apply(.undo(tick: 10))
        #expect(play.fingerprint == a2)  // 7: undo after a failed commit undoes the last edit
        #expect(play.outcome == .open)
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.fingerprint == a3)  // 8: redo returns the edit with the outcome open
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
        _ = play.apply(Self.sr("l1", 3, 20))
        #expect(play.setting.line == "2/1,3/1,2/3")
        #expect(play.apply(.redo(tick: 21)) == .failure(ActionRejected(reason: .nothingToRedo)))  // 14: by an edit
        cases += 1
        _ = play.apply(.undo(tick: 22))
        #expect(play.fingerprint == a3)  // 15: undo of the edit that cleared redo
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
            Self.sr("l1", 0, 0), .commit(tick: 0), Self.so("l1", 1, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.sr("l2", 2, 0), Self.so("l2", 1, 0), .commit(tick: 0),
        ]
        let early: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
        let late: [Int] = [17, 90, 91, 400, 1_000, 1_001, 5_555, 70_000, 70_001, 1_000_000]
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
        #expect(first.setting.line == Self.smallSolution)
        #expect(first.edits == 4)
        #expect(first.outcome == .solved)
        // Setting, edits and outcome each change the fingerprint.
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
        let other: Play = Play(level: try Fixture.locked())
        #expect(other.fingerprint != Play(level: level).fingerprint)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .setRotation(let layer, let value, _): .setRotation(layer: layer, value: value, tick: tick)
        case .setOffset(let layer, let value, _): .setOffset(layer: layer, value: value, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, .failedCommit(.missing(MoirePoint(x: 5, y: 2))),
            .failedCommit(.forbidden(MoirePoint(x: 6, y: 5))), .failedCommit(.strays(count: 3)),
            .failedCommit(.missing(MoirePoint(x: 4, y: 1))),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:missing:5.2", "failedCommit:forbidden:6.5",
            "failedCommit:strays:3", "failedCommit:missing:4.1",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func actionsRoundTripThroughJSON() throws {
        let actions: [Action] = [
            Self.sr("l1", 0, 3), Self.so("l2", 1, 4), Self.sr("x", -1, 0), .undo(tick: 4), .redo(tick: 5),
            .restart(tick: 6), .commit(tick: 7),
        ]
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            let back: Action = try JSONDecoder().decode(Action.self, from: data)
            #expect(back == action, "\(action)")
        }
    }
}
