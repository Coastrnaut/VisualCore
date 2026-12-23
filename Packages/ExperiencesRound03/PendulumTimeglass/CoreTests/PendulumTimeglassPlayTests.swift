// PendulumTimeglassPlayTests — feature R03-G19-01 T-R03G1901-011 (agent C) (FR-R03G1901-008, 009, 011; User Stories
// 2 and 4; SC-R03G1901-003, 005; spec §Replay, invalid actions, UI and limits and its edge cases;
// contracts/pendulum-timeglass-core.md). The play of a Pendulum Timeglass level: a fixed script of 79 actions (46 on
// `r03-g19-fx-small`, 22 on `r03-g19-locked` and 11 on counterexample 1 `r03-g19-cx-swap`) gives exactly the expected
// schedules and rejections — all 8 rejection reasons, each with the cue of spec §Replay, invalid actions, every
// rejection leaving the play and its fingerprint unchanged: `unknownPendulum` for `p3`, `p01`, `x` and the empty id;
// `badSlot` for slots 4 and −1 (and 3 on a loop of 3, 2 on a loop of 2); `lockedPendulum` for `p1` on
// `r03-g19-locked`; `budgetExhausted`; `levelEnded` for a toggle, undo, redo, restart and commit after `solved` and
// after `impossible`; `staleTick` for an equal tick, a lower tick and a negative first tick; `nothingToUndo`;
// `nothingToRedo` — and the validation order (ended, stale, pendulum, slot, lock, budget); US2 AS1–AS3 and US4
// AS1–AS2 exactly as written; the commit outcomes (solved after the 3-edit witness p2 slot 2, p1 slot 3, p2 slot 3; a
// failed commit that leaves the schedule, the edits and the undo and redo lists unchanged and play open; a commit with
// the budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible` level); a
// toggle that makes the run collide earlier is accepted and judged at commit only; a toggle costs 1 edit, the other
// actions none; undo, redo and restart restore exact fingerprints (18 cases, among them an undone restart, a restart
// at the start, redo cleared by a new toggle and by a restart); the same accepted actions on different ticks give the
// same fingerprints. The SHA-256 of the script's fingerprints, each followed by LF, is pinned (FR-R03G1901-011):
// "RECORD" until two host runs agree; `TimeglassFixtures.checkPin` then prints the value and records an issue.
//
// Every schedule, judgement and rejection below was computed by agent C's Python play model on top of the lead's
// model.py (2026-12-23); that model predicts the script chain
// 4a37b57bafbbd7a42256b4a498f2553ee04e34abe6b66c0adf09e087cb5ef2d9 if the level fingerprints equal pins.py's (not
// pinned blindly: compared with the first host run).
//
// ASSUMPTIONS (agent B writes the fixtures, the level and the run in parallel; names per the brief's binding fixture
// API and contracts/pendulum-timeglass-core.md): `TimeglassFixtures.fxSmall()`, `.locked()`, `.cxSwap()`,
// `.cxRepeat()` throw `PendulumTimeglassError`; `.plainJudge(_:_:)`, `.plainToggled(_:pendulum:slot:)`,
// `.checkPin(_:_:_:)`; `PendulumTimeglassRun.pendulum(_:id:)` returns k for the canonical `p<k>` of every pendulum
// 0 … n − 1 (locked pendulums included) and nil for any other text, `pendulumID(_:pendulum:)` inverts it.
//
// Fixture levels (a schedule line lists the held pendulums per slot, `-` for an empty slot):
// - `r03-g19-fx-small`: 3 pendulums, loop 4, budget 6, nothing locked, start `-|-|-|-` (`contact:6:0,1`); the only
//   synced schedule `-|-|2|1,2` (`synced:11`).
// - `r03-g19-locked`: 3 pendulums, loop 3, budget 5, p1 locked and held in slot 0, start `1|-|-` (`unsynced`);
//   `0,1|2|-` is `synced:10`.
// - `r03-g19-cx-swap`: 2 pendulums, loop 2, budget 4, certified impossible; start physically `contact:3:0,1`.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

@Suite struct PendulumTimeglassPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G1901-011, FR-R03G1901-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue. Agent C's model predicts 4a37b57b… (file header).
    static let pinnedScriptChain: String =
        "4a37b57bafbbd7a42256b4a498f2553ee04e34abe6b66c0adf09e087cb5ef2d9"

    typealias Action = PendulumTimeglassAction
    typealias Play = PendulumTimeglassPlay
    typealias Outcome = PendulumTimeglassPlay.Outcome
    typealias Level = PendulumTimeglassLevel
    typealias Run = PendulumTimeglassRun
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    typealias Fixture = TimeglassFixtures

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the schedule line, edits spent, outcome and last tick.
        case state(line: String, edits: Int, outcome: Outcome, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A toggle of pendulum `pendulum` in `slot` on `tick`.
    static func tg(_ pendulum: String, _ slot: Int, _ tick: Int) -> Action {
        .toggle(pendulum: pendulum, slot: slot, tick: tick)
    }

    /// The failed-commit outcome of `judgement`.
    static func fc(_ judgement: TimeglassJudgement) -> Outcome {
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
    static let smallStart: String = "-|-|-|-"
    /// The only synced schedule of fx-small.
    static let smallSolution: String = "-|-|2|1,2"
    /// The judgement of fx-small's start (and of `-|-|2|-`): bobs 0 and 1 share position 5 at tick 6.
    static let startContact: TimeglassJudgement = .contact(tick: 6, first: 0, second: 1)

    /// The fx-small witness (p2 slot 2, p1 slot 3, p2 slot 3) on ticks `from` … `from + 2`.
    static func witness(from tick: Int) -> [Action] {
        [tg("p2", 2, tick), tg("p1", 3, tick + 1), tg("p2", 3, tick + 2)]
    }

    /// The fixed script on fx-small (budget 6). In order: empty undo and redo before the first tick; a failed commit
    /// on tick 0 and an equal stale tick; unknown pendulums (a pendulum past the last, a leading zero, other text, an
    /// empty id); bad slots (4 and −1); pendulum before slot; stale before pendulum; p2 slot 2 (US2 AS1) and its
    /// failed commit, p2 slot 2 again (the hold removed for a second edit); undo, redo, undo; p1 slot 3; redo cleared
    /// by it; p2 slot 3 and its undo; a restart and its undo; four toggles spending the budget, a failed commit
    /// repeated; the budget refused, pendulum and slot reported before it; four undos; the witness's last edit, a
    /// stale tick, the solving commit and the level-ended refusals of every action kind (ended before stale).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "-|-|-|-", 0, fc(.contact(tick: 6, first: 0, second: 1)), 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(tg("p3", 0, 1), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("p01", 0, 1), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("x", 0, 1), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("", 0, 1), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("p2", 4, 1), .badSlot, .shakePendulum))
        r.append(reject(tg("p2", -1, 1), .badSlot, .shakePendulum))
        r.append(reject(tg("p3", 4, 1), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("p3", 0, 0), .staleTick, .none))
        r.append(accept(tg("p2", 2, 1), "-|-|2|-", 1, .open, 1))
        r.append(accept(.commit(tick: 2), "-|-|2|-", 1, fc(.contact(tick: 6, first: 0, second: 1)), 2))
        r.append(accept(tg("p2", 2, 3), "-|-|-|-", 2, .open, 3))
        r.append(accept(.undo(tick: 4), "-|-|2|-", 1, .open, 4))
        r.append(accept(.redo(tick: 5), "-|-|-|-", 2, .open, 5))
        r.append(accept(.undo(tick: 6), "-|-|2|-", 1, .open, 6))
        r.append(accept(tg("p1", 3, 7), "-|-|2|1", 2, .open, 7))
        r.append(reject(.redo(tick: 8), .nothingToRedo, .none))
        r.append(accept(tg("p2", 3, 8), "-|-|2|1,2", 3, .open, 8))
        r.append(accept(.undo(tick: 9), "-|-|2|1", 2, .open, 9))
        r.append(accept(.restart(tick: 10), "-|-|-|-", 0, .open, 10))
        r.append(accept(.undo(tick: 11), "-|-|2|1", 2, .open, 11))
        r.append(accept(tg("p0", 0, 12), "0|-|2|1", 3, .open, 12))
        r.append(accept(tg("p0", 1, 13), "0|0|2|1", 4, .open, 13))
        r.append(accept(tg("p1", 1, 14), "0|0,1|2|1", 5, .open, 14))
        r.append(accept(tg("p2", 0, 15), "0,2|0,1|2|1", 6, .open, 15))
        r.append(accept(.commit(tick: 16), "0,2|0,1|2|1", 6, fc(.contact(tick: 6, first: 0, second: 2)), 16))
        r.append(accept(.commit(tick: 17), "0,2|0,1|2|1", 6, fc(.contact(tick: 6, first: 0, second: 2)), 17))
        r.append(reject(tg("p0", 0, 18), .budgetExhausted, .flashBudget))
        r.append(reject(tg("p3", 0, 18), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("p0", 5, 18), .badSlot, .shakePendulum))
        r.append(accept(.undo(tick: 18), "0|0,1|2|1", 5, .open, 18))
        r.append(accept(.undo(tick: 19), "0|0|2|1", 4, .open, 19))
        r.append(accept(.undo(tick: 20), "0|-|2|1", 3, .open, 20))
        r.append(accept(.undo(tick: 21), "-|-|2|1", 2, .open, 21))
        r.append(accept(tg("p2", 3, 22), "-|-|2|1,2", 3, .open, 22))
        r.append(reject(.undo(tick: 22), .staleTick, .none))
        r.append(accept(.commit(tick: 23), "-|-|2|1,2", 3, .solved, 23))
        r.append(reject(tg("p2", 3, 24), .levelEnded, .none))
        r.append(reject(.undo(tick: 24), .levelEnded, .none))
        r.append(reject(.redo(tick: 24), .levelEnded, .none))
        r.append(reject(.restart(tick: 25), .levelEnded, .none))
        r.append(reject(.commit(tick: 25), .levelEnded, .none))
        r.append(reject(tg("x", 9, 0), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g19-locked` (p1 locked, loop 3, budget 5): the locked pendulum
    /// refused, slot before lock, a fourth pendulum on a three-pendulum level; five toggles spending the budget, a
    /// failed commit (`unsynced`), the budget refused (lock and slot before it); an undone restart, a restart that
    /// clears redo; the two-edit solution, the solving commit and the level-ended refusals.
    static func lockedScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(tg("p1", 0, 0), .lockedPendulum, .lockPendulum))
        r.append(reject(tg("p1", 3, 0), .badSlot, .shakePendulum))
        r.append(reject(tg("p3", 0, 0), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("p1", 1, 0), .lockedPendulum, .lockPendulum))
        r.append(accept(tg("p0", 0, 0), "0,1|-|-", 1, .open, 0))
        r.append(accept(tg("p0", 1, 1), "0,1|0|-", 2, .open, 1))
        r.append(accept(tg("p0", 2, 2), "0,1|0|0", 3, .open, 2))
        r.append(accept(tg("p2", 0, 3), "0,1,2|0|0", 4, .open, 3))
        r.append(accept(tg("p2", 2, 4), "0,1,2|0|0,2", 5, .open, 4))
        r.append(accept(.commit(tick: 5), "0,1,2|0|0,2", 5, fc(.unsynced), 5))
        r.append(reject(tg("p2", 1, 6), .budgetExhausted, .flashBudget))
        r.append(reject(tg("p1", 1, 6), .lockedPendulum, .lockPendulum))
        r.append(reject(tg("p2", 3, 6), .badSlot, .shakePendulum))
        r.append(accept(.restart(tick: 6), "1|-|-", 0, .open, 6))
        r.append(accept(.undo(tick: 7), "0,1,2|0|0,2", 5, .open, 7))
        r.append(accept(.restart(tick: 8), "1|-|-", 0, .open, 8))
        r.append(reject(.redo(tick: 9), .nothingToRedo, .none))
        r.append(accept(tg("p0", 0, 9), "0,1|-|-", 1, .open, 9))
        r.append(accept(tg("p2", 1, 10), "0,1|2|-", 2, .open, 10))
        r.append(accept(.commit(tick: 11), "0,1|2|-", 2, .solved, 11))
        r.append(reject(tg("p1", 0, 12), .levelEnded, .none))
        r.append(reject(.restart(tick: 12), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, a third
    /// pendulum, slot 2 on a loop of 2; p0 slot 0 (accepted), the impossible commit and the level-ended refusals
    /// (ended before stale).
    static func swapScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(tg("p2", 0, 0), .unknownPendulum, .shakePendulum))
        r.append(reject(tg("p0", 2, 0), .badSlot, .shakePendulum))
        r.append(accept(tg("p0", 0, 0), "0|-", 1, .open, 0))
        r.append(accept(.commit(tick: 1), "0|-", 1, .impossible, 1))
        r.append(reject(tg("p0", 1, 2), .levelEnded, .none))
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
                #expect(play.schedule.line == line, "\(label) action \(index)")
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

    /// The schedule of `holds`.
    static func sched(_ holds: [[Int]]) -> TimeglassSchedule {
        TimeglassSchedule(holds: holds)
    }

    @Test func fixtureStatesAreAsTheTestsAssume() throws {
        let small: Level = try Fixture.fxSmall()
        #expect(small.startSchedule.line == Self.smallStart)
        #expect(small.budget == 6)
        #expect(small.loop == 4)
        #expect(small.pendulumCount == 3)
        #expect(small.locked.isEmpty)
        #expect(!small.certifiedImpossible)
        let holds: [[[Int]]] = [
            [[], [], [], []], [[], [], [2], []], [[], [], [2], [1]], [[], [], [2], [1, 2]], [[0], [], [2], [1]],
            [[0], [0], [2], [1]], [[0], [0, 1], [2], [1]], [[0, 2], [0, 1], [2], [1]], [[], [0], [2], [1]],
        ]
        let texts: [String] = [
            "contact:6:0,1", "contact:6:0,1", "contact:10:0,2", "synced:11", "contact:5:0,2", "contact:4:0,2",
            "contact:4:0,2", "contact:6:0,2", "contact:8:0,1",
        ]
        for index in 0..<holds.count {
            let schedule: TimeglassSchedule = Self.sched(holds[index])
            #expect(Run.judge(small, schedule).canonicalText == texts[index], "\(index)")
            #expect(Run.physicalJudge(small, schedule).canonicalText == texts[index], "\(index)")
            #expect(Fixture.plainJudge(small, schedule) == texts[index], "\(index)")
        }
        #expect(Self.sched(holds[3]).line == Self.smallSolution)
        #expect(Run.judge(small, small.startSchedule) == Self.startContact)
        let locked: Level = try Fixture.locked()
        #expect(locked.budget == 5)
        #expect(locked.loop == 3)
        #expect(locked.locked == [1])
        #expect(locked.freePendulums == [0, 2])
        #expect(locked.startSchedule.line == "1|-|-")
        #expect(Run.judge(locked, locked.startSchedule) == .unsynced)
        #expect(Run.judge(locked, Self.sched([[0, 1, 2], [0], [0, 2]])) == .unsynced)
        #expect(Run.judge(locked, Self.sched([[0, 1], [2], []])) == .synced(tick: 10))
        let swap: Level = try Fixture.cxSwap()
        #expect(swap.certifiedImpossible)
        #expect(swap.budget == 4)
        #expect(swap.startSchedule.line == "-|-")
        #expect(Run.judge(swap, swap.startSchedule) == .impossible)
        #expect(Run.physicalJudge(swap, swap.startSchedule) == .contact(tick: 3, first: 0, second: 1))
        let held: TimeglassSchedule = Self.sched([[0], []])
        #expect(Run.judge(swap, held) == .impossible)
        #expect(Run.physicalJudge(swap, held) == .contact(tick: 1, first: 0, second: 1))
    }

    @Test func startState() throws {
        let level: Level = try Fixture.fxSmall()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.schedule == level.startSchedule)
        #expect(play.schedule.line == Self.smallStart)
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
        // The locked level starts with its locked hold.
        let locked: Play = Play(level: try Fixture.locked())
        #expect(locked.schedule.line == "1|-|-")
        #expect(locked.schedule.holds == [[1], [], []])
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 46)
        #expect(parts[1].0.count == 22)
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
        #expect(total == 79)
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
        #expect(total == 79)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        print("PendulumTimeglassPlayTests script chain: \(digest) (model 4a37b57b…)")
        Fixture.checkPin("play-chain", digest, Self.pinnedScriptChain)
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1ToggleP2InSlot2AndAgain() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.tg("p2", 2, 0)) == .success(.open))
        #expect(play.schedule.holds == [[], [], [2], []])
        #expect(play.schedule.isHeld(2, atTick: 2, loop: 4))
        #expect(play.schedule.isHeld(2, atTick: 6, loop: 4))
        #expect(!play.schedule.isHeld(2, atTick: 3, loop: 4))
        #expect(play.edits == 1)
        #expect(Run.judge(level, play.schedule) == Self.startContact)
        #expect(Run.judge(level, play.schedule).canonicalText == "contact:6:0,1")
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(Self.startContact)))
        #expect(play.apply(Self.tg("p2", 2, 2)) == .success(.open))
        #expect(play.schedule.holds == [[], [], [], []])
        #expect(play.schedule == level.startSchedule)
        #expect(play.edits == 2)
        // The same schedule with other edits spent has another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every toggle of the start (12 of them) switches exactly one hold for one edit.
        let after: [String] = [
            "0|-|-|-", "-|0|-|-", "-|-|0|-", "-|-|-|0", "1|-|-|-", "-|1|-|-", "-|-|1|-", "-|-|-|1", "2|-|-|-",
            "-|2|-|-", "-|-|2|-", "-|-|-|2",
        ]
        let toggles: [TimeglassToggle] = Run.moves(level, level.startSchedule)
        #expect(toggles.count == after.count)
        for index in 0..<toggles.count {
            let toggle: TimeglassToggle = toggles[index]
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.tg("p\(toggle.pendulum)", toggle.slot, 0))
            #expect(result == .success(.open), "\(toggle)")
            #expect(one.schedule.line == after[index], "\(toggle)")
            let plain: TimeglassSchedule = Fixture.plainToggled(level.startSchedule, pendulum: toggle.pendulum,
                                                                slot: toggle.slot)
            #expect(one.schedule == plain, "\(toggle)")
            #expect(one.edits == 1, "\(toggle)")
        }
    }

    @Test func us2AS2RefusalsLeaveTheFingerprintUnchanged() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [
            Self.tg("p3", 0, 1), Self.tg("x", 0, 1), Self.tg("p0", 4, 1), Self.tg("p0", -1, 1), Self.tg("p2", 4, 1),
            Self.tg("p1", -1, 1),
        ]
        let reasons: [Reason] = [.unknownPendulum, .unknownPendulum, .badSlot, .badSlot, .badSlot, .badSlot]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == .shakePendulum, "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // The locked pendulum of `r03-g19-locked` refuses every slot; the free ones toggle.
        let lockedLevel: Level = try Fixture.locked()
        var locked: Play = Play(level: lockedLevel)
        let lockedBefore: Play = locked
        let lockedPrint: String = locked.fingerprint
        for slot in 0..<lockedLevel.loop {
            let result: Result<Outcome, ActionRejected> = locked.apply(Self.tg("p1", slot, 0))
            #expect(result == .failure(ActionRejected(reason: .lockedPendulum)), "slot \(slot)")
            #expect(Self.rejection(result)?.cue == .lockPendulum, "slot \(slot)")
            #expect(locked == lockedBefore, "slot \(slot)")
            #expect(locked.fingerprint == lockedPrint, "slot \(slot)")
        }
        #expect(locked.apply(Self.tg("p0", 0, 0)) == .success(.open))
        #expect(locked.apply(Self.tg("p2", 2, 1)) == .success(.open))
        #expect(locked.schedule.line == "0,1|-|2")
    }

    @Test func us2UnknownPendulumsAndBadSlotsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.fxSmall())
        let smallBefore: Play = small
        let ids: [String] = [
            "p3", "p4", "p9", "p10", "p01", "p00", "p-1", "p+1", "P1", "p 1", "p1 ", " p1", "p", "x", "", "p1p0", "1",
            "pendulum1", "q1", "p１",
        ]
        for id in ids {
            let actions: [Action] = [Self.tg(id, 0, 1), Self.tg(id, 9, 1), Self.tg(id, -1, 1)]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownPendulum)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakePendulum, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Slots outside 0 … 3 on every pendulum.
        let slots: [Int] = [4, -1, 5, 8, 100, Int.max, Int.min]
        for slot in slots {
            for pendulum in ["p0", "p1", "p2"] {
                let result: Result<Outcome, ActionRejected> = small.apply(Self.tg(pendulum, slot, 1))
                #expect(result == .failure(ActionRejected(reason: .badSlot)), "\(pendulum) \(slot)")
                #expect(Self.rejection(result)?.cue == .shakePendulum, "\(pendulum) \(slot)")
                #expect(small == smallBefore, "\(pendulum) \(slot)")
            }
        }
        // A locked pendulum with a bad slot is a bad slot, not a locked pendulum (slot before lock).
        var locked: Play = Play(level: try Fixture.locked())
        #expect(locked.apply(Self.tg("p1", 3, 0)) == .failure(ActionRejected(reason: .badSlot)))
        #expect(locked.apply(Self.tg("p1", -1, 0)) == .failure(ActionRejected(reason: .badSlot)))
        // A third pendulum on a two-pendulum level.
        var swap: Play = Play(level: try Fixture.cxSwap())
        let swapBefore: Play = swap
        for id in ["p2", "p3", "p02"] {
            let result: Result<Outcome, ActionRejected> = swap.apply(Self.tg(id, 0, 0))
            #expect(result == .failure(ActionRejected(reason: .unknownPendulum)), "\(id)")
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
            #expect(play.apply(Self.tg("p0", 0, tick)) == .success(.open))
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 6)
        #expect(play.schedule.line == Self.smallStart)
        let before: Play = play
        // Every toggle of every pendulum and slot is refused for the budget.
        var refused: Int = 0
        for pendulum in 0..<3 {
            for slot in 0..<4 {
                let over: Result<Outcome, ActionRejected> = play.apply(Self.tg("p\(pendulum)", slot, 7))
                #expect(over == .failure(ActionRejected(reason: .budgetExhausted)), "p\(pendulum) \(slot)")
                #expect(Self.rejection(over)?.cue == .flashBudget, "p\(pendulum) \(slot)")
                #expect(play == before, "p\(pendulum) \(slot)")
                refused += 1
            }
        }
        #expect(refused == 12)
        // Pendulum and slot are reported before the budget.
        #expect(play.apply(Self.tg("p3", 0, 7)) == .failure(ActionRejected(reason: .unknownPendulum)))
        #expect(play.apply(Self.tg("p0", 4, 7)) == .failure(ActionRejected(reason: .badSlot)))
        #expect(Cue(reason: .budgetExhausted) == .flashBudget)
        // Commit, undo, redo and restart still work.
        #expect(play.apply(.commit(tick: 7)) == .success(.failedCommit(Self.startContact)))
        #expect(play.apply(.undo(tick: 8)) == .success(.open))
        #expect(play.edits == 5)
        #expect(play.fingerprint == prints[5])
        #expect(play.schedule.line == "0|-|-|-")
        #expect(play.apply(Self.tg("p0", 0, 9)) == .success(.open))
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
        for tick in 0..<5 { _ = locked.apply(Self.tg("p0", 0, tick)) }
        #expect(locked.edits == 5)
        #expect(locked.apply(Self.tg("p1", 0, 5)) == .failure(ActionRejected(reason: .lockedPendulum)))
        #expect(locked.apply(Self.tg("p2", 0, 5)) == .failure(ActionRejected(reason: .budgetExhausted)))
    }

    @Test func us4AS1UndoingEveryActionReachesTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        var prints: [String] = []
        for action in Self.witness(from: 1) {
            #expect(play.apply(action) == .success(.open), "\(action)")
            prints.append(play.fingerprint)
        }
        #expect(play.schedule.line == Self.smallSolution)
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
        #expect(play.schedule.line == Self.smallSolution)
        #expect(play.edits == 3)
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        let solved: Play = play
        let later: [Action] = [
            Self.tg("p2", 3, 5), Self.tg("p0", 0, 5), Self.tg("x", 9, 5), Self.tg("p1", -1, 5), .undo(tick: 5),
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

    @Test func failedCommitLeavesScheduleEditsAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        _ = play.apply(Self.tg("p2", 2, 1))
        let first: String = play.fingerprint
        _ = play.apply(Self.tg("p1", 3, 2))
        let second: String = play.fingerprint
        _ = play.apply(.undo(tick: 3))
        let committed: Result<Outcome, ActionRejected> = play.apply(.commit(tick: 4))
        #expect(committed == .success(.failedCommit(Self.startContact)))
        #expect(play.schedule.line == "-|-|2|-")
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
        #expect(play.apply(.commit(tick: 9)) == .success(.failedCommit(Self.startContact)))
        #expect(play.apply(Self.tg("p0", 0, 10)) == .success(.open))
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
        #expect(once == .success(.failedCommit(Self.startContact)))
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
        #expect(play.schedule.line == Self.smallSolution)
        #expect(Run.judge(level, play.schedule) == .synced(tick: 11))
        #expect(play.apply(.commit(tick: 10)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.edits == 3)

        // A failed commit with the budget spent keeps play open (p0 slot 0 on and off three times).
        var tight: Play = Play(level: level)
        for round in 0..<3 {
            _ = tight.apply(Self.tg("p0", 0, 2 * round))
            _ = tight.apply(Self.tg("p0", 0, 2 * round + 1))
        }
        #expect(tight.edits == 6)
        #expect(tight.schedule == level.startSchedule)
        #expect(tight.apply(.commit(tick: 6)) == .success(.failedCommit(Self.startContact)))
        #expect(!tight.outcome.hasEnded)
        #expect(tight.apply(Self.tg("p2", 2, 7)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.commit(tick: 7)) == .success(.failedCommit(Self.startContact)))
        #expect(tight.apply(.undo(tick: 8)) == .success(.open))
        #expect(tight.edits == 5)
        #expect(tight.schedule.line == "0|-|-|-")
        // That schedule collides earlier (tick 3, bobs 0 and 2); the toggle was accepted, the commit judges it.
        let earlier: TimeglassJudgement = .contact(tick: 3, first: 0, second: 2)
        #expect(tight.apply(.commit(tick: 9)) == .success(.failedCommit(earlier)))
        #expect(tight.outcome.canonicalText == "failedCommit:contact:3:0,2")

        // An unsynced failed commit on the locked level, then its solution.
        var locked: Play = Play(level: try Fixture.locked())
        #expect(locked.apply(.commit(tick: 0)) == .success(.failedCommit(.unsynced)))
        #expect(locked.outcome.canonicalText == "failedCommit:unsynced")
        _ = locked.apply(Self.tg("p0", 0, 1))
        _ = locked.apply(Self.tg("p2", 1, 2))
        #expect(locked.schedule.line == "0,1|2|-")
        #expect(locked.apply(.commit(tick: 3)) == .success(.solved))
        #expect(locked.edits == 2)
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let level: Level = try Fixture.cxSwap()
        #expect(level.certifiedImpossible)
        // At the start and after each of the 4 toggles of the start.
        var starts: [Play] = [Play(level: level)]
        let toggles: [TimeglassToggle] = Run.moves(level, level.startSchedule)
        #expect(toggles.count == 4)
        for toggle in toggles {
            var play: Play = Play(level: level)
            #expect(play.apply(Self.tg("p\(toggle.pendulum)", toggle.slot, 0)) == .success(.open), "\(toggle)")
            starts.append(play)
        }
        #expect(starts.count == 5)
        var commits: Int = 0
        for var play in starts {
            #expect(play.apply(.commit(tick: 1)) == .success(.impossible))
            #expect(play.outcome.hasEnded)
            #expect(play.outcome.canonicalText == "impossible")
            #expect(play.apply(.undo(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(Self.tg("p0", 0, 2)) == .failure(ActionRejected(reason: .levelEnded)))
            #expect(play.apply(.commit(tick: 2)) == .failure(ActionRejected(reason: .levelEnded)))
            commits += 1
        }
        #expect(commits == 5)
        // Counterexample 2 reports impossible at its start too.
        let repeating: Level = try Fixture.cxRepeat()
        #expect(repeating.certifiedImpossible)
        var play: Play = Play(level: repeating)
        #expect(play.apply(.commit(tick: 0)) == .success(.impossible))
        #expect(play.apply(.restart(tick: 1)) == .failure(ActionRejected(reason: .levelEnded)))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        let start: String = play.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.tg("p2", 2, 1))
        let a1: String = play.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.fingerprint == start)  // 1: undo of a toggle
        #expect(play.edits == 0)
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.fingerprint == a1)  // 2: redo of the toggle
        cases += 1
        _ = play.apply(Self.tg("p1", 3, 4))
        let a2: String = play.fingerprint
        _ = play.apply(Self.tg("p0", 1, 5))
        let a3: String = play.fingerprint
        #expect(play.schedule.line == "-|0|2|1")
        #expect(play.apply(Self.tg("p3", 0, 6)) == .failure(ActionRejected(reason: .unknownPendulum)))
        #expect(play.fingerprint == a3)  // 3: an unknown pendulum changes nothing
        cases += 1
        #expect(play.apply(Self.tg("p0", 4, 6)) == .failure(ActionRejected(reason: .badSlot)))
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
        #expect(play.outcome == .failedCommit(.contact(tick: 8, first: 0, second: 1)))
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
        _ = play.apply(Self.tg("p2", 0, 20))
        #expect(play.schedule.line == "2|0|2|1")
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
            Self.tg("p2", 2, 0), .commit(tick: 0), Self.tg("p0", 0, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .undo(tick: 0), Self.tg("p1", 3, 0), .commit(tick: 0),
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
        #expect(first.schedule == second.schedule)
        #expect(first.schedule.line == "0|-|2|1")
        #expect(first.edits == 3)
        #expect(first.outcome == .failedCommit(.contact(tick: 5, first: 0, second: 2)))
        // Schedule, edits and outcome each change the fingerprint.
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
        case .toggle(let pendulum, let slot, _): .toggle(pendulum: pendulum, slot: slot, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [
            .open, .solved, .impossible, Self.fc(Self.startContact), Self.fc(.unsynced),
            Self.fc(.contact(tick: 10, first: 0, second: 2)), Self.fc(.contact(tick: 0, first: 1, second: 3)),
        ]
        let texts: [String] = [
            "open", "solved", "impossible", "failedCommit:contact:6:0,1", "failedCommit:unsynced",
            "failedCommit:contact:10:0,2", "failedCommit:contact:0:1,3",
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
            Self.tg("p1", 2, 2), Self.tg("x", -1, 3), .undo(tick: 5), .redo(tick: 6), .restart(tick: 7),
            .commit(tick: 8),
        ]
        let ticks: [Int] = [2, 3, 5, 6, 7, 8]
        for index in 0..<actions.count {
            #expect(actions[index].tick == ticks[index])
        }
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownPendulum, .badSlot, .lockedPendulum, .budgetExhausted, .nothingToUndo,
            .nothingToRedo,
        ]
        #expect(Reason.allCases == reasons)
        let cues: [Cue] = [.none, .none, .shakePendulum, .shakePendulum, .lockPendulum, .flashBudget, .none, .none]
        for index in 0..<reasons.count {
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).cue == cues[index], "\(reasons[index])")
            #expect(ActionRejected(reason: reasons[index]).reason == reasons[index])
        }
        // The pendulum ids the play accepts are exactly the canonical ids of pendulums 0, 1 and 2.
        let level: Level = try Fixture.locked()
        let names: [String] = ["p0", "p1", "p2"]
        let expected: [Reason?] = [nil, .lockedPendulum, nil]
        for pendulum in 0..<names.count {
            #expect(Run.pendulumID(level, pendulum: pendulum) == names[pendulum], "pendulum \(pendulum)")
            #expect(Run.pendulum(level, id: names[pendulum]) == pendulum, "pendulum \(pendulum)")
            var play: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = play.apply(Self.tg(names[pendulum], 1, 0))
            #expect(Self.rejection(result)?.reason == expected[pendulum], "pendulum \(pendulum)")
        }
        #expect(Run.pendulumID(level, pendulum: 3) == nil)
        #expect(Run.pendulumID(level, pendulum: -1) == nil)
        // Codable round trip of every action kind.
        for action in actions {
            let data: Data = try JSONEncoder().encode(action)
            #expect(try JSONDecoder().decode(Action.self, from: data) == action)
        }
    }
}
