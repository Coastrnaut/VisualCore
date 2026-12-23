// PhaseGardenPlayTests — feature R03-G21-01 T-R03G2101-008 (agent B) (FR-R03G2101-008, 009, 011; User Stories 2 and
// 4; spec §Replay, invalid actions, UI and limits and its edge cases; contracts/phase-garden-core.md). The play of a
// Phase Garden level: a fixed script of 77 actions (49 on `r03-g21-fx-small`, 17 on `r03-g21-locked` and 11 on
// counterexample 2 `r03-g21-cx-wilt`) gives exactly the expected loops and rejections — all 9 rejection reasons, each
// with the cue of spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged:
// `unknownSlot` for `s6`, `s01`, `x` and the empty id; `unknownFlower` for `f3`, `y` and `f01`; `lockedSlot` for `s1`
// and `s3` on `r03-g21-locked`; `unchanged`; `budgetExhausted`; `levelEnded` for a set, undo, redo, restart and commit
// after `solved` and after `impossible`; `staleTick` for an equal tick, a lower tick and a negative first tick;
// `nothingToUndo`; `nothingToRedo` — and the check order (ended, stale, slot, flower, lock, unchanged, budget); US2
// AS1–AS3 and US4 AS1–AS2 exactly as written; the commit outcomes (solved after the 3-edit witness `s1`, `s3`, `s5` to
// `f1`; a failed commit that leaves the loop, the edits and the undo and redo lists unchanged and play open; a commit
// with the budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible` level);
// an edit costs 1 edit, the other actions none; undo, redo and restart restore exact fingerprints (18 cases, among
// them an undone restart, a restart at the start, redo cleared by a new edit and by a restart); the same accepted
// actions on different ticks give the same fingerprints. The SHA-256 of the script's fingerprints, each followed by
// LF, is pinned (FR-R03G2101-011): "RECORD" until two host runs agree; `checkPin` then prints the value and records an
// issue.
//
// Every loop line, judgement and rejection below was computed by agent B's Python play model (an independent run and
// judgement written from data-model.md §Run and §Judgement, which reproduces the spec's facts: fx-small 68 syncing
// loops, `010101` wilted:8:2, `020202` synced:8; locked 16 syncing loops, `02102` synced:2; tight 5 syncing loops)
// on 2026-12-23. The script chain depends on the level fingerprints, so it is read from the first host run.
//
// ASSUMPTIONS (agent A writes the fixtures, the level and the run in parallel; names per the brief's binding fixture
// API and contracts/phase-garden-core.md): `PhaseGardenFixtures.fxSmall()`, `.locked()`, `.cxWilt()`, `.cxLate()`,
// `.tight()` throw `PhaseGardenError`; the top-level `checkPin(_:_:_:)`; `PhaseGardenRun.slot(_:id:)` returns k for
// the canonical `s<k>` of every slot 0 … loop − 1 (locked slots included) and nil for any other text;
// `value(_:flowerID:)` returns 0 for `calm`, k + 1 for the canonical `f<k>` of a flower 0 … n − 1, nil otherwise.
//
// Fixture levels (a loop line lists each slot's value as a digit, 0 calm, k a gust on flower k − 1):
// - `r03-g21-fx-small`: 3 flowers, loop 6, budget 6, nothing locked, start `010101` (wilted:8:2); the nearest
//   syncing loop `020202` (synced:8, 3 edits).
// - `r03-g21-locked`: 3 flowers, loop 5, budget 6, slots 1 and 3 locked, start `22102` (wilted:1:1); `02102` is
//   synced:2 (1 edit).
// - `r03-g21-cx-wilt`: 2 flowers, loop 2, budget 3, certified impossible; every loop physically wilted:1:1.
// - `r03-g21-tight`: 2 flowers, loop 3, budget 1, start `102` (wilted:8:1); `112` is unsynced, `100` synced:4.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

@Suite struct PhaseGardenPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G2101-008, FR-R03G2101-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "dd36c9940be1ad1b4f0ae6c59f5706c71226ab492ff5be92c29323b831e99451"

    typealias Action = PhaseGardenAction
    typealias Play = PhaseGardenPlay
    typealias Outcome = PhaseGardenPlay.Outcome
    typealias Level = PhaseGardenLevel
    typealias Run = PhaseGardenRun
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    typealias Fixture = PhaseGardenFixtures

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the loop line, edits spent, outcome and last tick.
        case state(line: String, edits: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A set of slot `slot` to flower `flower` on `tick`.
    static func sg(_ slot: String, _ flower: String, _ tick: Int) -> Action {
        .setGust(slot: slot, flower: flower, tick: tick)
    }

    /// The failed-commit outcome of `judgement`.
    static func fc(_ judgement: BloomJudgement) -> Outcome {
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

    /// The loop of `line`, one decimal digit per slot (written here, independent of the kernel).
    static func loop(_ line: String) -> GustLoop {
        var values: [Int] = []
        for character in line {
            values.append(Int(String(character)) ?? -1)
        }
        return GustLoop(values: values)
    }

    /// The flower id of gust value `value` (written here): `calm` for 0, `f<k>` for k + 1.
    static func flowerName(_ value: Int) -> String {
        value == 0 ? "calm" : "f\(value - 1)"
    }

    /// The start line of fx-small.
    static let smallStart: String = "010101"
    /// The nearest syncing loop of fx-small (3 edits).
    static let smallSolution: String = "020202"
    /// The judgement of fx-small's start (and of `020101`).
    static let startWilted: BloomJudgement = .wilted(tick: 8, flower: 2)

    /// The fx-small witness (`s1`, `s3`, `s5` to `f1`) on ticks `from` … `from + 2`.
    static func witness(from tick: Int) -> [Action] {
        [sg("s1", "f1", tick), sg("s3", "f1", tick + 1), sg("s5", "f1", tick + 2)]
    }

    /// The fixed script on fx-small (budget 6). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown slots (a slot past the last, a leading zero, other text, an empty
    /// id); unknown flowers (a flower past the last, other text, a leading zero); slot before flower; stale before
    /// slot; unchanged values (`s1` already `f0`, `s0` already calm); `s1` to `f1` (US2 AS1) and its failed commit
    /// (wilted:8:2), `s1` back to `f0` (a second edit); undo, redo, undo; `s3` to `f1`; redo cleared by it; `s5` to
    /// `f1` and its undo; a restart and its undo; four edits spending the budget, a failed commit repeated
    /// (wilted:6:2); the budget refused, unchanged and slot reported before it; four undos; the witness's last edit,
    /// a stale tick, the solving commit and the level-ended refusals of every action kind (ended before stale).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "010101", 0, fc(.wilted(tick: 8, flower: 2)), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(sg("s6", "f1", 1), .unknownSlot, .shakeSlot))
        r.append(reject(sg("s01", "f1", 1), .unknownSlot, .shakeSlot))
        r.append(reject(sg("x", "f1", 1), .unknownSlot, .shakeSlot))
        r.append(reject(sg("", "calm", 1), .unknownSlot, .shakeSlot))
        r.append(reject(sg("s1", "f3", 1), .unknownFlower, .shakeSlot))
        r.append(reject(sg("s1", "y", 1), .unknownFlower, .shakeSlot))
        r.append(reject(sg("s1", "f01", 1), .unknownFlower, .shakeSlot))
        r.append(reject(sg("s6", "f3", 1), .unknownSlot, .shakeSlot))
        r.append(reject(sg("s6", "f3", 0), .staleTick, .none))
        r.append(reject(sg("s1", "f0", 1), .unchanged, .none))
        r.append(reject(sg("s0", "calm", 1), .unchanged, .none))
        r.append(accept(sg("s1", "f1", 1), "020101", 1, .open, 1))
        r.append(accept(.commit(tick: 2), "020101", 1, fc(.wilted(tick: 8, flower: 2)), 2))
        r.append(accept(sg("s1", "f0", 3), "010101", 2, .open, 3))
        r.append(accept(.undo(tick: 4), "020101", 1, .open, 4))
        r.append(accept(.redo(tick: 5), "010101", 2, .open, 5))
        r.append(accept(.undo(tick: 6), "020101", 1, .open, 6))
        r.append(accept(sg("s3", "f1", 7), "020201", 2, .open, 7))
        r.append(reject(.redo(tick: 8), .nothingToRedo, .none))
        r.append(accept(sg("s5", "f1", 8), "020202", 3, .open, 8))
        r.append(accept(.undo(tick: 9), "020201", 2, .open, 9))
        r.append(accept(.restart(tick: 10), "010101", 0, .open, 10))
        r.append(accept(.undo(tick: 11), "020201", 2, .open, 11))
        r.append(accept(sg("s0", "f2", 12), "320201", 3, .open, 12))
        r.append(accept(sg("s2", "f0", 13), "321201", 4, .open, 13))
        r.append(accept(sg("s4", "f2", 14), "321231", 5, .open, 14))
        r.append(accept(sg("s5", "calm", 15), "321230", 6, .open, 15))
        r.append(accept(.commit(tick: 16), "321230", 6, fc(.wilted(tick: 6, flower: 2)), 16))
        r.append(accept(.commit(tick: 17), "321230", 6, fc(.wilted(tick: 6, flower: 2)), 17))
        r.append(reject(sg("s0", "calm", 18), .budgetExhausted, .flashBudget))
        r.append(reject(sg("s0", "f2", 18), .unchanged, .none))
        r.append(reject(sg("s9", "f2", 18), .unknownSlot, .shakeSlot))
        r.append(accept(.undo(tick: 18), "321231", 5, .open, 18))
        r.append(accept(.undo(tick: 19), "321201", 4, .open, 19))
        r.append(accept(.undo(tick: 20), "320201", 3, .open, 20))
        r.append(accept(.undo(tick: 21), "020201", 2, .open, 21))
        r.append(accept(sg("s5", "f1", 22), "020202", 3, .open, 22))
        r.append(reject(.undo(tick: 22), .staleTick, .none))
        r.append(accept(.commit(tick: 23), "020202", 3, .solved, 23))
        r.append(reject(sg("s5", "f1", 24), .levelEnded, .none))
        r.append(reject(.undo(tick: 24), .levelEnded, .none))
        r.append(reject(.redo(tick: 24), .levelEnded, .none))
        r.append(reject(.restart(tick: 25), .levelEnded, .none))
        r.append(reject(.commit(tick: 25), .levelEnded, .none))
        r.append(reject(sg("x", "y", 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g21-locked` (slots 1 and 3 locked, loop 5, budget 6): the locked
    /// slots refused (also with the value they hold: lock before unchanged), flower before lock, a sixth slot on a
    /// loop of 5; a failed commit (wilted:1:1); two edits and a failed commit (wilted:1:0); an undone restart, a
    /// restart that clears redo; the one-edit solution, the solving commit and the level-ended refusals.
    static func lockedScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(sg("s1", "f0", 0), .lockedSlot, .lockSlot))
        r.append(reject(sg("s3", "calm", 0), .lockedSlot, .lockSlot))
        r.append(reject(sg("s1", "f3", 0), .unknownFlower, .shakeSlot))
        r.append(reject(sg("s5", "f0", 0), .unknownSlot, .shakeSlot))
        r.append(reject(sg("s1", "f1", 0), .lockedSlot, .lockSlot))
        r.append(accept(.commit(tick: 0), "22102", 0, fc(.wilted(tick: 1, flower: 1)), 0))
        r.append(accept(sg("s0", "f0", 1), "12102", 1, .open, 1))
        r.append(accept(sg("s2", "f2", 2), "12302", 2, .open, 2))
        r.append(accept(.commit(tick: 3), "12302", 2, fc(.wilted(tick: 1, flower: 0)), 3))
        r.append(accept(.restart(tick: 4), "22102", 0, .open, 4))
        r.append(accept(.undo(tick: 5), "12302", 2, .open, 5))
        r.append(accept(.restart(tick: 6), "22102", 0, .open, 6))
        r.append(reject(.redo(tick: 7), .nothingToRedo, .none))
        r.append(accept(sg("s0", "calm", 7), "02102", 1, .open, 7))
        r.append(accept(.commit(tick: 8), "02102", 1, .solved, 8))
        r.append(reject(sg("s0", "f0", 9), .levelEnded, .none))
        r.append(reject(.restart(tick: 9), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 2 (certified impossible): a negative first tick, a
    /// third slot on a loop of 2, a third flower on a two-flower level; `s0` to `f0` (accepted), the impossible commit
    /// and the level-ended refusals (ended before stale).
    static func wiltScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(sg("s2", "f0", 0), .unknownSlot, .shakeSlot))
        r.append(reject(sg("s0", "f2", 0), .unknownFlower, .shakeSlot))
        r.append(accept(sg("s0", "f0", 0), "10", 1, .open, 0))
        r.append(accept(.commit(tick: 1), "10", 1, .impossible, 1))
        r.append(reject(sg("s1", "f1", 2), .levelEnded, .none))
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
        let wilt: Level = try Fixture.cxWilt()
        return [(script(), small), (lockedScript(), locked), (wiltScript(), wilt)]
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
                #expect(play.gusts.line == line, "\(label) action \(index)")
                #expect(play.gusts == Self.loop(line), "\(label) action \(index)")
                #expect(play.edits == edits, "\(label) action \(index)")
                #expect(play.outcome == outcome, "\(label) action \(index)")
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
        #expect(small.startGusts.line == Self.smallStart)
        #expect(small.budget == 6)
        #expect(small.loop == 6)
        #expect(small.flowerCount == 3)
        #expect(small.locked.isEmpty)
        #expect(small.freeSlots == [0, 1, 2, 3, 4, 5])
        #expect(!small.certifiedImpossible)
        let lines: [String] = [
            "010101", "020101", "020201", "020202", "320201", "321201", "321231", "321230", "000000", "220202",
        ]
        let texts: [String] = [
            "wilted:8:2", "wilted:8:2", "wilted:8:2", "synced:8", "wilted:7:2", "wilted:7:2", "wilted:6:2",
            "wilted:6:2", "wilted:8:2", "wilted:7:2",
        ]
        for index in 0..<lines.count {
            let gusts: GustLoop = Self.loop(lines[index])
            #expect(gusts.line == lines[index], "\(index)")
            #expect(Run.judge(small, gusts).canonicalText == texts[index], "\(index)")
            #expect(Run.physicalJudge(small, gusts).canonicalText == texts[index], "\(index)")
        }
        #expect(Run.judge(small, small.startGusts) == Self.startWilted)
        let locked: Level = try Fixture.locked()
        #expect(locked.budget == 6)
        #expect(locked.loop == 5)
        #expect(locked.flowerCount == 3)
        #expect(locked.locked == [1, 3])
        #expect(locked.freeSlots == [0, 2, 4])
        #expect(locked.startGusts.line == "22102")
        #expect(Run.judge(locked, locked.startGusts) == .wilted(tick: 1, flower: 1))
        #expect(Run.judge(locked, Self.loop("12302")) == .wilted(tick: 1, flower: 0))
        #expect(Run.judge(locked, Self.loop("02102")) == .synced(tick: 2))
        let wilt: Level = try Fixture.cxWilt()
        #expect(wilt.certifiedImpossible)
        #expect(wilt.budget == 3)
        #expect(wilt.flowerCount == 2)
        #expect(wilt.startGusts.line == "00")
        #expect(Run.judge(wilt, wilt.startGusts) == .impossible)
        #expect(Run.physicalJudge(wilt, wilt.startGusts) == .wilted(tick: 1, flower: 1))
        let gusted: GustLoop = Self.loop("10")
        #expect(Run.judge(wilt, gusted) == .impossible)
        #expect(Run.physicalJudge(wilt, gusted) == .wilted(tick: 1, flower: 1))
        let tight: Level = try Fixture.tight()
        #expect(tight.budget == 1)
        #expect(tight.startGusts.line == "102")
        #expect(Run.judge(tight, tight.startGusts) == .wilted(tick: 8, flower: 1))
        #expect(Run.judge(tight, Self.loop("112")) == .unsynced)
        #expect(Run.judge(tight, Self.loop("100")) == .synced(tick: 4))
    }

    @Test func startState() throws {
        let level: Level = try Fixture.fxSmall()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.gusts == level.startGusts)
        #expect(play.gusts.line == Self.smallStart)
        #expect(play.gusts.values == [0, 1, 0, 1, 0, 1])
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
        // The locked level starts with its locked slots' stored values.
        let locked: Play = Play(level: try Fixture.locked())
        #expect(locked.gusts.line == "22102")
        #expect(locked.gusts.values == [2, 2, 1, 0, 2])
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 49)
        #expect(parts[1].0.count == 17)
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
        #expect(total == 77)
        #expect(total >= 40)
        #expect(rejections == 42)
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
        #expect(total == 77)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        print("PhaseGardenPlayTests script chain: \(digest)")
        checkPin("play-chain", digest, Self.pinnedScriptChain)
    }

    @Test func rejectionOrderAndCues() {
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownSlot, .unknownFlower, .lockedSlot, .unchanged, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        let cues: [Cue] = [.none, .none, .shakeSlot, .shakeSlot, .lockSlot, .none, .flashBudget, .none, .none]
        #expect(Reason.allCases == reasons)
        for index in 0..<reasons.count {
            let rejected: ActionRejected = ActionRejected(reason: reasons[index])
            #expect(rejected.reason == reasons[index])
            #expect(rejected.cue == cues[index], "\(reasons[index])")
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
        }
        let ticks: [Int] = [
            Self.sg("s0", "f0", 7).tick, Action.undo(tick: 8).tick, Action.redo(tick: 9).tick,
            Action.restart(tick: 10).tick, Action.commit(tick: 11).tick,
        ]
        #expect(ticks == [7, 8, 9, 10, 11])
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1SetS1ToF1AndBack() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.sg("s1", "f1", 0)) == .success(.open))
        #expect(play.gusts.values == [0, 2, 0, 1, 0, 1])
        #expect(play.gusts.gust(atTick: 1) == 2)
        #expect(play.gusts.gust(atTick: 7) == 2)
        #expect(play.gusts.gust(atTick: 3) == 1)
        #expect(play.edits == 1)
        // Judged again: still wilted(8, 2), flower 2 blooms alone at tick 8.
        #expect(Run.judge(level, play.gusts) == Self.startWilted)
        #expect(Run.judge(level, play.gusts).canonicalText == "wilted:8:2")
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(Self.startWilted)))
        #expect(play.apply(Self.sg("s1", "f0", 2)) == .success(.open))
        #expect(play.gusts == level.startGusts)
        #expect(play.edits == 2)
        // The same loop with other edits spent has another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every edit of the start (18 of them, in the order of `moves`) sets exactly one slot for one edit.
        let after: [String] = [
            "110101", "210101", "310101", "000101", "020101", "030101", "011101", "012101", "013101", "010001",
            "010201", "010301", "010111", "010121", "010131", "010100", "010102", "010103",
        ]
        let texts: [String] = [
            "wilted:8:2", "wilted:8:2", "wilted:7:2", "wilted:8:2", "wilted:8:2", "wilted:7:2", "wilted:8:2",
            "wilted:8:2", "wilted:7:2", "wilted:8:2", "wilted:8:2", "wilted:7:2", "wilted:8:2", "wilted:8:2",
            "wilted:7:2", "wilted:8:2", "wilted:8:2", "wilted:7:2",
        ]
        let edits: [GustEdit] = Run.moves(level, level.startGusts)
        #expect(edits.count == after.count)
        for index in 0..<min(edits.count, after.count) {
            let edit: GustEdit = edits[index]
            var one: Play = Play(level: level)
            let action: Action = Self.sg("s\(edit.slot)", Self.flowerName(edit.value), 0)
            let result: Result<Outcome, ActionRejected> = one.apply(action)
            #expect(result == .success(.open), "\(edit)")
            #expect(one.gusts.line == after[index], "\(edit)")
            #expect(one.gusts == Run.applied(level, level.startGusts, edit), "\(edit)")
            #expect(one.edits == 1, "\(edit)")
            let committed: Result<Outcome, ActionRejected> = one.apply(.commit(tick: 1))
            let text: String = (try? committed.get())?.canonicalText ?? ""
            #expect(text == "failedCommit:" + texts[index], "\(edit)")
        }
    }

    @Test func us2AS2RefusalsLeaveTheFingerprintUnchanged() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [
            Self.sg("s6", "f1", 1), Self.sg("x", "f1", 1), Self.sg("s1", "f3", 1), Self.sg("s1", "y", 1),
            Self.sg("s1", "f0", 1), Self.sg("s2", "calm", 1),
        ]
        let reasons: [Reason] = [.unknownSlot, .unknownSlot, .unknownFlower, .unknownFlower, .unchanged, .unchanged]
        let cues: [Cue] = [.shakeSlot, .shakeSlot, .shakeSlot, .shakeSlot, .none, .none]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == cues[index], "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // The locked slots of `r03-g21-locked` refuse every value, the held one too; the free ones edit.
        let lockedLevel: Level = try Fixture.locked()
        var locked: Play = Play(level: lockedLevel)
        let lockedBefore: Play = locked
        let lockedPrint: String = locked.fingerprint
        var refused: Int = 0
        for slot in [1, 3] {
            for value in 0...lockedLevel.flowerCount {
                let action: Action = Self.sg("s\(slot)", Self.flowerName(value), 0)
                let result: Result<Outcome, ActionRejected> = locked.apply(action)
                #expect(result == .failure(ActionRejected(reason: .lockedSlot)), "s\(slot) \(value)")
                #expect(Self.rejection(result)?.cue == .lockSlot, "s\(slot) \(value)")
                #expect(locked == lockedBefore, "s\(slot) \(value)")
                #expect(locked.fingerprint == lockedPrint, "s\(slot) \(value)")
                refused += 1
            }
        }
        #expect(refused == 8)
        #expect(locked.apply(Self.sg("s0", "calm", 0)) == .success(.open))
        #expect(locked.gusts.line == "02102")
        #expect(locked.apply(.commit(tick: 1)) == .success(.solved))
    }

    @Test func us2UnknownSlotsAndFlowersAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.fxSmall())
        let smallBefore: Play = small
        let slotIDs: [String] = [
            "s6", "s7", "s9", "s10", "s01", "s00", "s-1", "s+1", "S1", "s 1", "s1 ", " s1", "s", "x", "", "s1s0", "1",
            "slot1", "f1", "calm", "s１",
        ]
        for id in slotIDs {
            let actions: [Action] = [Self.sg(id, "f1", 1), Self.sg(id, "f9", 1), Self.sg(id, "calm", 1)]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownSlot)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeSlot, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        let flowerIDs: [String] = [
            "f3", "f4", "f9", "f10", "f01", "f00", "f-1", "f+1", "F1", "f 1", "f1 ", " f1", "f", "y", "", "f1f0", "1",
            "0", "Calm", "CALM", "calm ", "s1", "flower1", "none", "f１",
        ]
        for id in flowerIDs {
            for slot in ["s0", "s1", "s5"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.sg(slot, id, 1))
                #expect(result == .failure(ActionRejected(reason: .unknownFlower)), "\(slot) \(id)")
                #expect(Self.rejection(result)?.cue == .shakeSlot, "\(slot) \(id)")
                #expect(small == smallBefore, "\(slot) \(id)")
            }
        }
        // A locked slot with an unknown flower is an unknown flower, not a locked slot (flower before lock).
        var locked: Play = Play(level: try Fixture.locked())
        #expect(locked.apply(Self.sg("s1", "f3", 0)) == .failure(ActionRejected(reason: .unknownFlower)))
        #expect(locked.apply(Self.sg("s3", "y", 0)) == .failure(ActionRejected(reason: .unknownFlower)))
        // A third slot and a third flower on the two-flower, two-slot counterexample.
        var wilt: Play = Play(level: try Fixture.cxWilt())
        let wiltBefore: Play = wilt
        let wiltActions: [Action] = [Self.sg("s2", "f0", 0), Self.sg("s01", "f0", 0), Self.sg("s0", "f2", 0)]
        let wiltReasons: [Reason] = [.unknownSlot, .unknownSlot, .unknownFlower]
        for index in 0..<wiltActions.count {
            let result: Result<Outcome, ActionRejected> = wilt.apply(wiltActions[index])
            #expect(result == .failure(ActionRejected(reason: wiltReasons[index])), "\(wiltActions[index])")
            #expect(wilt == wiltBefore, "\(wiltActions[index])")
            #expect(wilt.fingerprint == wiltBefore.fingerprint, "\(wiltActions[index])")
        }
    }

    @Test func us2AS3BudgetSpentRefusesEveryEditAndUndoStillWorks() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        for tick in 1...6 {
            let flower: String = tick % 2 == 1 ? "f0" : "calm"
            #expect(play.apply(Self.sg("s0", flower, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 6)
        #expect(play.gusts.line == Self.smallStart)
        let before: Play = play
        // Every other value of every slot is refused for the budget; the held value is unchanged (checked first).
        var overBudget: Int = 0
        var unchanged: Int = 0
        for slot in 0..<6 {
            for value in 0...3 {
                let action: Action = Self.sg("s\(slot)", Self.flowerName(value), 7)
                let over: Result<Outcome, ActionRejected> = play.apply(action)
                let held: Bool = play.gusts.values[slot] == value
                let reason: Reason = held ? .unchanged : .budgetExhausted
                let cue: Cue = held ? .none : .flashBudget
                #expect(over == .failure(ActionRejected(reason: reason)), "s\(slot) \(value)")
                #expect(Self.rejection(over)?.cue == cue, "s\(slot) \(value)")
                #expect(play == before, "s\(slot) \(value)")
                if held { unchanged += 1 } else { overBudget += 1 }
            }
        }
        #expect(overBudget == 18)
        #expect(unchanged == 6)
        // Slot and flower are reported before the budget.
        #expect(play.apply(Self.sg("s6", "f0", 7)) == .failure(ActionRejected(reason: .unknownSlot)))
        #expect(play.apply(Self.sg("s0", "f3", 7)) == .failure(ActionRejected(reason: .unknownFlower)))
        #expect(Cue(reason: .budgetExhausted) == .flashBudget)
        // Commit, undo, redo and restart still work.
        #expect(play.apply(.commit(tick: 7)) == .success(.failedCommit(Self.startWilted)))
        #expect(play.apply(.undo(tick: 8)) == .success(.open))
        #expect(play.edits == 5)
        #expect(play.fingerprint == prints[5])
        #expect(play.gusts.line == "110101")
        #expect(play.apply(Self.sg("s0", "calm", 9)) == .success(.open))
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
        for tick in 0..<6 {
            let flower: String = tick % 2 == 0 ? "f0" : "f1"
            #expect(locked.apply(Self.sg("s0", flower, tick)) == .success(.open))
        }
        #expect(locked.edits == 6)
        #expect(locked.apply(Self.sg("s1", "f0", 6)) == .failure(ActionRejected(reason: .lockedSlot)))
        #expect(locked.apply(Self.sg("s2", "f0", 6)) == .failure(ActionRejected(reason: .unchanged)))
        #expect(locked.apply(Self.sg("s2", "calm", 6)) == .failure(ActionRejected(reason: .budgetExhausted)))
        // On `r03-g21-tight` (budget 1) one edit spends the whole budget.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.sg("s1", "f0", 0)) == .success(.open))
        #expect(tight.apply(Self.sg("s2", "calm", 1)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 1)) == .success(.open))
        #expect(tight.apply(Self.sg("s2", "calm", 2)) == .success(.open))
        #expect(tight.gusts.line == "100")
        #expect(tight.apply(.commit(tick: 3)) == .success(.solved))
    }

    @Test func us4AS1UndoingEveryEditReachesTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        var prints: [String] = []
        for action in Self.witness(from: 1) {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.gusts.line == Self.smallSolution)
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
        #expect(play.gusts.line == Self.smallSolution)
        #expect(play.edits == 3)
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.sg("s5", "f1", 5), Self.sg("s0", "f0", 5), Self.sg("x", "y", 5), Self.sg("s1", "f9", 5),
            .undo(tick: 5), .redo(tick: 5), .restart(tick: 5), .commit(tick: 5), .commit(tick: 2),
        ]
        for action in later {
            let ended: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(ended == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(ended)?.cue == Cue.none, "\(action)")
            #expect(play == solved, "\(action)")
        }
    }

    // MARK: Commit outcomes and costs

    @Test func failedCommitLeavesLoopEditsAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        _ = play.apply(Self.sg("s1", "f1", 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.sg("s3", "f1", 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(.failedCommit(Self.startWilted)))
        #expect(play.gusts.line == "020101")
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
        #expect(play.apply(.commit(tick: 9)) == .success(.failedCommit(Self.startWilted)))
        #expect(play.apply(Self.sg("s0", "f0", 10)) == .success(.open))
        #expect(play.outcome == .open)
        #expect(play.edits == 1)
    }

    @Test func commitOutcomesAndEditCosts() throws {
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
        #expect(once == .success(.failedCommit(Self.startWilted)))
        #expect(twice == once)
        #expect(play.fingerprint == printOnce)
        #expect(play.tick == 6)
        // Every edit costs exactly 1 edit; the witness spends 3 of the 6 and solves.
        var spent: Int = 0
        for action in Self.witness(from: 7) {
            _ = play.apply(action)
            spent += 1
            #expect(play.edits == spent, "\(action)")
        }
        #expect(play.edits == 3)
        #expect(play.gusts.line == Self.smallSolution)
        #expect(Run.judge(level, play.gusts) == .synced(tick: 8))
        #expect(play.apply(.commit(tick: 10)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.edits == 3)

        // A failed commit with the budget spent keeps play open (`s0` to `f0` and back three times).
        var spentPlay: Play = Play(level: level)
        for round in 0..<3 {
            _ = spentPlay.apply(Self.sg("s0", "f0", 2 * round))
            _ = spentPlay.apply(Self.sg("s0", "calm", 2 * round + 1))
        }
        #expect(spentPlay.edits == 6)
        #expect(spentPlay.gusts == level.startGusts)
        #expect(spentPlay.apply(.commit(tick: 6)) == .success(.failedCommit(Self.startWilted)))
        #expect(!spentPlay.outcome.hasEnded)
        let overBudget: Result<Outcome, ActionRejected> = spentPlay.apply(Self.sg("s5", "f1", 7))
        #expect(overBudget == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(spentPlay.apply(.commit(tick: 7)) == .success(.failedCommit(Self.startWilted)))
        #expect(spentPlay.apply(.undo(tick: 8)) == .success(.open))
        #expect(spentPlay.edits == 5)
        #expect(spentPlay.gusts.line == "110101")

        // An edit that makes the garden wilt earlier is accepted; the commit judges it (`s0` to `f2`).
        var early: Play = Play(level: level)
        #expect(early.apply(Self.sg("s0", "f2", 0)) == .success(.open))
        #expect(early.gusts.line == "310101")
        let earlier: BloomJudgement = .wilted(tick: 7, flower: 2)
        #expect(early.apply(.commit(tick: 1)) == .success(.failedCommit(earlier)))
        #expect(early.outcome.canonicalText == "failedCommit:wilted:7:2")

        // An unsynced failed commit on `r03-g21-tight` (`112` syncs too late for the hold), then its solution.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.sg("s1", "f0", 0)) == .success(.open))
        #expect(tight.gusts.line == "112")
        #expect(tight.apply(.commit(tick: 1)) == .success(.failedCommit(.unsynced)))
        #expect(tight.outcome.canonicalText == "failedCommit:unsynced")
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(.undo(tick: 2)) == .success(.open))
        #expect(tight.apply(Self.sg("s2", "calm", 3)) == .success(.open))
        #expect(tight.apply(.commit(tick: 4)) == .success(.solved))
        #expect(tight.edits == 1)

        // A wilted failed commit on the locked level, then its one-edit solution.
        var locked: Play = Play(level: try Fixture.locked())
        let lockedStart: BloomJudgement = .wilted(tick: 1, flower: 1)
        #expect(locked.apply(.commit(tick: 0)) == .success(.failedCommit(lockedStart)))
        #expect(locked.outcome.canonicalText == "failedCommit:wilted:1:1")
        _ = locked.apply(Self.sg("s0", "calm", 1))
        #expect(locked.gusts.line == "02102")
        #expect(locked.apply(.commit(tick: 2)) == .success(.solved))
        #expect(locked.edits == 1)
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let level: Level = try Fixture.cxWilt()
        #expect(level.certifiedImpossible)
        // At the start and after each of the 4 edits of the start.
        var starts: [Play] = [Play(level: level)]
        let edits: [GustEdit] = Run.moves(level, level.startGusts)
        #expect(edits.count == 4)
        for edit in edits {
            var play: Play = Play(level: level)
            let action: Action = Self.sg("s\(edit.slot)", Self.flowerName(edit.value), 0)
            #expect(play.apply(action) == .success(.open), "\(edit)")
            starts.append(play)
        }
        #expect(starts.count == 5)
        var commits: Int = 0
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.outcome.canonicalText == "impossible")
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(Self.sg("s0", "f1", 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(.commit(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 5)
        // Counterexample 3 reports impossible at its start too.
        let late: Level = try Fixture.cxLate()
        #expect(late.certifiedImpossible)
        var play: Play = Play(level: late)
        #expect(play.apply(.commit(tick: 0)) == .success(.impossible))
        #expect(play.apply(.restart(tick: 1)) == .failure(ActionRejected(reason: .levelEnded)))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.sg("s1", "f1", 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of an edit
        #expect(play.edits == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the edit
        cases += 1
        _ = play.apply(Self.sg("s3", "f1", 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.sg("s0", "f2", 5))
        let a3: String = play.fingerprint
        #expect(play.gusts.line == "320201")
        #expect(play.apply(Self.sg("s9", "f0", 6)) == .failure(ActionRejected(reason: .unknownSlot)))
        #expect(play.fingerprint == a3)  // 3: an unknown slot changes nothing
        cases += 1
        #expect(play.apply(Self.sg("s0", "f2", 6)) == .failure(ActionRejected(reason: .unchanged)))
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
        #expect(play.outcome == .failedCommit(.wilted(tick: 7, flower: 2)))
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
        _ = play.apply(Self.sg("s2", "f0", 20))
        #expect(play.gusts.line == "321201")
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
            Self.sg("s1", "f1", 0), .commit(tick: 0), Self.sg("s3", "f1", 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.sg("s5", "f1", 0), .commit(tick: 0),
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
        #expect(first.gusts == second.gusts)
        #expect(first.gusts.line == Self.smallSolution)
        #expect(first.edits == 3)
        #expect(first.outcome == .solved)
        // Loop, edits and outcome each change the fingerprint.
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
        case .setGust(let slot, let flower, _): .setGust(slot: slot, flower: flower, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.fc(.unsynced), Self.fc(.wilted(tick: 8, flower: 2)),
            Self.fc(.wilted(tick: 6, flower: 2)), Self.fc(.wilted(tick: 1, flower: 0)),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:unsynced", "failedCommit:wilted:8:2",
            "failedCommit:wilted:6:2", "failedCommit:wilted:1:0",
        ]
        let ended: [Bool] = [false, true, true, false, false, false, false]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
    }

    @Test func actionsRoundTripThroughJSON() throws {
        let actions: [Action] = [
            Self.sg("s1", "f1", 3), Self.sg("x", "calm", 0), .undo(tick: 4), .redo(tick: 5), .restart(tick: 6),
            .commit(tick: 7),
        ]
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            let back: Action = try JSONDecoder().decode(Action.self, from: data)
            #expect(back == action, "\(action)")
        }
    }
}
