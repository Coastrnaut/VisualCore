// BesselFountainSolutionsTests — feature R03-G07-08 T-R03G0708-017 (agent E) (FR-R03G0708-005, 006, 011; US3;
// clarification "Kept solution"; counterexample 3; research D2; contracts/persistence.md). Written before the code it
// proves (agent C's `BesselFountainAction: TraceableAction` with `static func commit(tick:)`, `FountainKeptSolution`,
// `FountainTrace` and `FountainSolutions`).
// - The trace (`FountainTrace`, the shared `ActionTrace`) keeps the effective steps since the last restart across
//   steps, undo, redo, restart and blocked commits; ticks are renumbered 1 … n; the kept solution replays to a solve
//   (`FountainSolutions.verifies`). A play restored from a save keeps no solution (its trace never saw the steps
//   before the restore).
// - The keep rule through the shared `KeptSolutions` on bf-021: a 5-move solve is kept, then a 3-move solve keeps 3;
//   a later longer solve keeps 3; a 3-move tie keeps the older. Every bf-021 solve spends an odd number of moves (it
//   has no full slot, each step changes the signed level sum by ±1, and its one raising setting has sum 3), so the
//   "later 4" of the task is shown on bf-041 (one full slot, every solve even): 6, then 4 keeps 4; a later 6 keeps 4;
//   a 4-move tie keeps the older; and on bf-021 by a later 5.
// - Counterexample 3: bf-041's witness kept for bf-001 is refused by the replay (its first step, slot 0's level by −1,
//   is accepted; its second, slot 1's mode dial, is `unknownControl` on bf-001's one-slot basin) and reconciliation
//   drops it with count 1. That the level stays solved belongs to the save, which holds the progress: the reconciling
//   decode leaves the progress untouched and is checked in the Scene suite (SceneTests, the save tests); here the
//   reconciliation is shown to touch only the kept list.
// - A stored solution of 65 actions is dropped; one of exactly 64 is kept. Wrong move counts, unknown levels, refused
//   actions, a missing commit, an empty list, a non-canonical control and a second solution of the same level are
//   dropped.
// - Kept actions encode as the action's own synthesized JSON with sorted keys
//   (`{"step":{"control":"slot.0.level","dial":"level","direction":1,"slot":0,"tick":1}}`,
//   `{"commit":{"control":"commit","tick":2}}`); `commit(tick:)` gives the canonical control.
// - 100 of 100 catalog witnesses, played and traced, give a kept solution that verifies, and reconcile with none
//   dropped.
// Catalog facts used (Core/Resources/BesselFountainCurriculum.json, 2026-12-06; re-checked where relied on): bf-001 is
// one amplitude slot (mode 1, level 0), L 1, P 1, budget 5, witness [0 level +1]; bf-021 is amplitude (1, 0) and
// amplitude (3, 0), L 2, P 4, budget 6, witness [0 level +1] [1 level +1] [1 level +1], one raising setting (1, 1),
// (3, 2); bf-041 is amplitude (1, 1) and full (modes 2, 4; mode 4, level 1), L 2, P 4, budget 7, witness [0 level −1]
// [1 mode +1] [0 level −1] [1 level +1], one raising setting (1, −1), (2, 2). Budgets reach 14.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainSolutionsTests {
    typealias Action = BesselFountainAction
    typealias Play = BesselFountainPlay
    typealias State = BesselFountainState
    typealias Level = BesselFountainLevel
    typealias Plays = FountainCatalogPlays
    typealias Reconciled = (kept: [FountainKeptSolution], dropped: Int)

    /// The result of driving a play and a trace with the same actions.
    struct Driven: Sendable {
        let play: Play
        let trace: FountainTrace
        let refused: Int
        /// The index and reason of the first refused action, if any.
        let firstRefusal: (index: Int, reason: FountainRejectReason)?
    }

    /// Applies `actions` to a fresh play of `level`, recording each accepted one in a trace.
    static func drive(_ level: Level, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var trace: FountainTrace = FountainTrace()
        var refused: Int = 0
        var first: (index: Int, reason: FountainRejectReason)? = nil
        for (index, action) in actions.enumerated() {
            switch play.apply(action) {
            case .success:
                trace.record(action)
            case .failure(let rejection):
                refused += 1
                if first == nil { first = (index: index, reason: rejection.reason) }
            }
        }
        return Driven(play: play, trace: trace, refused: refused, firstRefusal: first)
    }

    /// The kept solution of a play of `level` driven by `actions`; throws unless every action is accepted and the play
    /// ends solved with a solution.
    static func solution(_ level: Level, _ actions: [Action]) throws -> FountainKeptSolution {
        let driven: Driven = drive(level, actions)
        guard driven.refused == 0, driven.play.state.status == .solved else {
            throw Plays.Failure.unexpected("\(level.id): refused \(driven.refused), \(driven.play.state.status)")
        }
        guard let kept = driven.trace.solution(level: level.id, movesSpent: driven.play.state.movesSpent) else {
            throw Plays.Failure.missing("no solution recorded on \(level.id)")
        }
        return kept
    }

    /// `actions` with ticks renumbered 1 … n (the scripts below write tick 0 and are numbered here).
    static func renumbered(_ actions: [Action]) -> [Action] {
        var result: [Action] = []
        for (index, action) in actions.enumerated() { result.append(action.renumbered(tick: index + 1)) }
        return result
    }

    /// A level step of `slot` by `direction` at tick 0 (numbered by ``renumbered(_:)``).
    static func l(_ slot: Int, _ direction: Int) -> Action { Plays.step(slot, .level, direction, tick: 0) }

    /// A mode step of `slot` by `direction` at tick 0.
    static func m(_ slot: Int, _ direction: Int) -> Action { Plays.step(slot, .mode, direction, tick: 0) }

    /// A commit at tick 0.
    static let c: Action = FountainCatalogPlays.commit(tick: 0)

    /// The canonical JSON of `value` (sorted keys, slashes unescaped).
    static func json<T: Encodable>(_ value: T) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    /// bf-021's witness as a kept solution: slot 0 level +1, slot 1 level +1 twice, commit.
    static let witness21: [Action] = [
        FountainCatalogPlays.step(0, .level, 1, tick: 1), FountainCatalogPlays.step(1, .level, 1, tick: 2),
        FountainCatalogPlays.step(1, .level, 1, tick: 3), FountainCatalogPlays.commit(tick: 4),
    ]

    /// Checks the bf-021 facts the trace tests rely on.
    static func level21() throws -> Level {
        let entry: FountainCurriculumEntry = try Plays.entry("bf-021")
        let level: Level = entry.level
        #expect(level.budget == 6 && level.limit == 2 && level.pump == 4 && level.slots.count == 2)
        #expect(level.slots[0].kind == .amplitude && level.slots[1].kind == .amplitude)
        #expect(level.startSetting == Plays.setting([[1, 0], [3, 0]]))
        #expect(Plays.witnessSolve(entry) == witness21, "bf-021's witness")
        return level
    }

    /// Checks the bf-041 facts the keep-rule and counterexample tests rely on.
    static func level41() throws -> FountainCurriculumEntry {
        let entry: FountainCurriculumEntry = try Plays.entry("bf-041")
        let level: Level = entry.level
        #expect(level.budget == 7 && level.limit == 2 && level.pump == 4 && level.slots.count == 2)
        #expect(level.slots[0].kind == .amplitude && level.slots[1].kind == .full && level.slots[1].modes == [2, 4])
        #expect(level.startSetting == Plays.setting([[1, 1], [4, 1]]))
        let expected: [FountainMove] = [
            FountainMove(slot: 0, dial: .level, direction: -1), FountainMove(slot: 1, dial: .mode, direction: 1),
            FountainMove(slot: 0, dial: .level, direction: -1), FountainMove(slot: 1, dial: .level, direction: 1),
        ]
        #expect(entry.steps == expected, "bf-041's witness")
        return entry
    }

    // MARK: - Trace

    @Test func traceKindsAndRenumbering() {
        let cases: [(Action, TraceKind)] = [
            (Plays.step(0, .level, 1, tick: 7), .move), (Plays.step(3, .mode, -1, tick: 7), .move),
            (Plays.undo(tick: 8), .undo), (Plays.redo(tick: 9), .redo), (Plays.restart(tick: 10), .restart),
            (Plays.commit(tick: 11), .commit),
        ]
        for (action, kind) in cases {
            #expect(action.traceKind == kind, "\(action)")
            #expect(action.renumbered(tick: 3).tick == 3, "\(action)")
            #expect(action.renumbered(tick: 3).control == action.control, "\(action) keeps its control")
        }
        #expect(Plays.step(1, .level, -1, tick: 7).renumbered(tick: 1) == Plays.step(1, .level, -1, tick: 1))
        #expect(Action.step(slot: 2, dial: .mode, direction: 1, control: "x", tick: 7).renumbered(tick: 2)
                    == .step(slot: 2, dial: .mode, direction: 1, control: "x", tick: 2),
                "slot, dial, direction and control kept")
        #expect(Plays.undo(tick: 8).renumbered(tick: 1) == Plays.undo(tick: 1))
        #expect(Plays.redo(tick: 9).renumbered(tick: 1) == Plays.redo(tick: 1))
        #expect(Plays.restart(tick: 10).renumbered(tick: 1) == Plays.restart(tick: 1))
        #expect(Plays.commit(tick: 11).renumbered(tick: 4) == Plays.commit(tick: 4))
        // The protocol's commit is the enum case with the canonical control.
        let commit: Action = Action.commit(tick: 5)
        #expect(commit == .commit(control: "commit", tick: 5) && commit.traceKind == .commit)
        #expect(commit.control == "commit" && commit.tick == 5)
    }

    @Test func traceKeepsTheEffectiveActions() throws {
        let level: Level = try Self.level21()
        // A wrong step and a blocked commit, cleared by a restart; a step and a blocked commit that is undone; a step
        // of slot 1; a step of slot 0 by +1 undone, redone and undone again; then slot 1's second step and the
        // solving commit.
        let actions: [Action] = Self.renumbered([
            Self.l(0, -1), Self.c, Plays.restart(tick: 0),
            Self.l(0, 1), Self.c, Plays.undo(tick: 0),
            Self.l(1, 1), Self.l(0, 1), Plays.undo(tick: 0), Plays.redo(tick: 0), Plays.undo(tick: 0),
            Self.l(1, 1), Self.c,
        ])
        #expect(actions.count == 13 && actions[12] == Plays.commit(tick: 13))
        // The two early commits are blocked (not the one raising setting, moves left).
        let first: State = try Plays.played(level, Array(actions.prefix(2))).state
        let second: State = try Plays.played(level, Array(actions.prefix(5))).state
        for state in [first, second] {
            var blocked: Bool = false
            if case .blocked = state.status { blocked = true }
            #expect(blocked && state.movesSpent == 1, "expected a blocked commit, got \(state.status)")
        }
        let driven: Driven = Self.drive(level, actions)
        #expect(driven.refused == 0)
        #expect(driven.play.state.status == .solved && driven.play.state.movesSpent == 3)
        let kept: FountainKeptSolution = try Self.solution(level, actions)
        #expect(kept == FountainKeptSolution(level: "bf-021", actions: Self.witness21, moves: 3))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(FountainSolutions.verifies(kept, level: level))
        // A blocked commit that stays in the history is left out of the solution.
        let kept2: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.l(0, 1), Self.c, Self.l(1, 1), Self.l(1, 1), Self.c,
        ]))
        #expect(kept2 == kept)
        // An undone restart brings back the step before it; that step is then a move of the solution too.
        let kept3: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.l(0, -1), Plays.restart(tick: 0), Plays.undo(tick: 0), Self.l(0, 1), Self.l(0, 1), Self.l(1, 1),
            Self.l(1, 1), Self.c,
        ]))
        let expected3: [Action] = Self.renumbered([
            Self.l(0, -1), Self.l(0, 1), Self.l(0, 1), Self.l(1, 1), Self.l(1, 1), Self.c,
        ])
        #expect(kept3 == FountainKeptSolution(level: "bf-021", actions: expected3, moves: 5))
        #expect(FountainSolutions.verifies(kept3, level: level))
        // Equal ticks are accepted by the play; the kept solution is renumbered all the same.
        var sameTick: [Action] = []
        for action in Self.witness21 { sameTick.append(action.renumbered(tick: 9)) }
        #expect(try Self.solution(level, sameTick) == kept)
    }

    @Test func traceKeepsModeStepsAndWraps() throws {
        let entry: FountainCurriculumEntry = try Self.level41()
        // A mode step undone and redone stays in the solution; a mode step and its reverse both count as moves.
        let actions: [Action] = Self.renumbered([
            Self.l(0, -1), Self.m(1, 1), Plays.undo(tick: 0), Plays.redo(tick: 0), Self.m(1, 1), Self.m(1, -1),
            Self.l(0, -1), Self.l(1, 1), Self.c,
        ])
        let kept: FountainKeptSolution = try Self.solution(entry.level, actions)
        let expected: [Action] = Self.renumbered([
            Self.l(0, -1), Self.m(1, 1), Self.m(1, 1), Self.m(1, -1), Self.l(0, -1), Self.l(1, 1), Self.c,
        ])
        #expect(kept == FountainKeptSolution(level: "bf-041", actions: expected, moves: 6))
        #expect(FountainSolutions.verifies(kept, level: entry.level))
    }

    @Test func traceGivesNoSolutionBeforeASolveOrAcrossARestore() throws {
        let level: Level = try Self.level21()
        let driven: Driven = Self.drive(level, [Plays.step(0, .level, 1, tick: 1)])
        #expect(driven.play.state.status == .playing)
        // The trace does not judge (the caller checks the solve); it refuses a moves count it did not see.
        #expect(driven.trace.solution(level: "bf-021", movesSpent: driven.play.state.movesSpent + 1) == nil)
        #expect(FountainTrace() == FountainTrace())
        // bf-021 restored after its first 2 witness steps and solved by the third: the trace saw 1 of 3.
        let saved: State = try Plays.played(level, Array(Self.witness21.prefix(2))).state
        var play: Play = try #require(Play(level: level, restoring: saved))
        var trace: FountainTrace = FountainTrace()
        for action in Self.witness21.suffix(2) {
            if case .success = play.apply(action) { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.status == .solved && play.state.movesSpent == 3)
        #expect(trace.solution(level: "bf-021", movesSpent: play.state.movesSpent) == nil)
    }

    // MARK: - Keep rule

    @Test func keepRuleOnBf021TakesFewerMovesAndATieKeepsTheOld() throws {
        let level: Level = try Self.level21()
        // Five moves: the witness with a +1/−1 pair on slot 0 (level 2 within L 2; 5 ≤ budget 6).
        let five: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.l(0, 1), Self.l(0, 1), Self.l(0, -1), Self.l(1, 1), Self.l(1, 1), Self.c,
        ]))
        let three: FountainKeptSolution = try Self.solution(level, Self.witness21)
        // A later five: slot 1 first, with a −1/+1 pair on it.
        let laterFive: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.l(1, 1), Self.l(1, -1), Self.l(1, 1), Self.l(1, 1), Self.l(0, 1), Self.c,
        ]))
        // The same three moves in another order (slot 1 first).
        let otherThree: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.l(1, 1), Self.l(0, 1), Self.l(1, 1), Self.c,
        ]))
        #expect(five.moves == 5 && three.moves == 3 && laterFive.moves == 5 && otherThree.moves == 3)
        #expect(three != otherThree && five != laterFive)
        #expect(KeptSolutions.keeps(five, over: nil))
        #expect(KeptSolutions.keeps(three, over: five), "fewer moves keeps")
        #expect(!KeptSolutions.keeps(laterFive, over: three), "a later longer solve keeps 3")
        #expect(!KeptSolutions.keeps(otherThree, over: three), "a tie keeps the old")
        let sequence: [FountainKeptSolution] = [five, three, laterFive, otherThree]
        var kept: FountainKeptSolution? = nil
        var history: [Int] = []
        for candidate in sequence {
            if KeptSolutions.keeps(candidate, over: kept) { kept = candidate }
            history.append(kept?.moves ?? -1)
        }
        #expect(history == [5, 3, 3, 3])
        #expect(kept == three)
        var list: [FountainKeptSolution] = []
        var merged: [Bool] = []
        for candidate in sequence { merged.append(KeptSolutions.merge(candidate, into: &list)) }
        #expect(merged == [true, true, false, false], "the shared merge keeps the same rule")
        #expect(list == [three])
        for solution in sequence { #expect(FountainSolutions.verifies(solution, level: level), "\(solution.moves)") }
    }

    @Test func keepRuleOnBf041KeepsFourOverALaterSix() throws {
        let entry: FountainCurriculumEntry = try Self.level41()
        let level: Level = entry.level
        // Six moves: a mode step of slot 1 and its reverse, then the witness.
        let six: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.m(1, 1), Self.m(1, -1), Self.l(0, -1), Self.m(1, 1), Self.l(0, -1), Self.l(1, 1), Self.c,
        ]))
        let four: FountainKeptSolution = try Self.solution(level, Plays.witnessSolve(entry))
        // A later six: the mode dial backward (4 wraps to 2), slot 0 down twice, slot 1 down, then up twice.
        let laterSix: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.m(1, -1), Self.l(0, -1), Self.l(0, -1), Self.l(1, -1), Self.l(1, 1), Self.l(1, 1), Self.c,
        ]))
        // The same four moves in another order.
        let otherFour: FountainKeptSolution = try Self.solution(level, Self.renumbered([
            Self.l(0, -1), Self.l(0, -1), Self.m(1, 1), Self.l(1, 1), Self.c,
        ]))
        #expect(six.moves == 6 && four.moves == 4 && laterSix.moves == 6 && otherFour.moves == 4)
        #expect(four != otherFour)
        var list: [FountainKeptSolution] = []
        var merged: [Bool] = []
        for candidate in [six, four, laterSix, otherFour] {
            merged.append(KeptSolutions.merge(candidate, into: &list))
        }
        #expect(merged == [true, true, false, false])
        #expect(list == [four])
        for solution in [six, four, laterSix, otherFour] {
            #expect(FountainSolutions.verifies(solution, level: level), "\(solution.moves)")
        }
        // Kept solutions of two levels stay one per level, sorted by level id.
        let level21: Level = try Self.level21()
        let three: FountainKeptSolution = try Self.solution(level21, Self.witness21)
        #expect(KeptSolutions.merge(three, into: &list))
        #expect(list == [three, four])
    }

    // MARK: - Reconciliation

    @Test func counterexampleThreeIsDroppedWithCountOne() throws {
        let curriculum: FountainCurriculum = try Plays.loaded.get()
        let oneEntry: FountainCurriculumEntry = try Plays.entry("bf-001")
        let fortyOneEntry: FountainCurriculumEntry = try Self.level41()
        let one: Level = oneEntry.level
        let fortyOne: Level = fortyOneEntry.level
        #expect(one.slots.count == 1 && fortyOne.slots.count == 2)
        let fortyOneKept: FountainKeptSolution = try Self.solution(fortyOne, Plays.witnessSolve(fortyOneEntry))
        #expect(fortyOneKept.moves == 4 && FountainSolutions.verifies(fortyOneKept, level: fortyOne))
        let foreign: FountainKeptSolution = FountainKeptSolution(level: "bf-001", actions: fortyOneKept.actions,
                                                                 moves: fortyOneKept.moves)
        // Replayed on bf-001, slot 0's level step by −1 is accepted and slot 1's mode step is refused.
        let replay: Driven = Self.drive(one, foreign.actions)
        let refusal: (index: Int, reason: FountainRejectReason)? = replay.firstRefusal
        #expect(refusal?.index == 1 && refusal?.reason == .unknownControl, "slot 1 is outside bf-001's basin")
        #expect(!FountainSolutions.verifies(foreign, level: one))
        let alone: Reconciled = FountainSolutions.reconcile([foreign], catalog: curriculum)
        #expect(alone.kept.isEmpty && alone.dropped == 1)
        // Beside bf-041's own solution, the foreign one is dropped and the honest one stays.
        let mixed: Reconciled = FountainSolutions.reconcile([fortyOneKept, foreign], catalog: curriculum)
        #expect(mixed.kept == [fortyOneKept] && mixed.dropped == 1)
        let oneKept: FountainKeptSolution = try Self.solution(one, Plays.witnessSolve(oneEntry))
        let both: Reconciled = FountainSolutions.reconcile([fortyOneKept, oneKept], catalog: curriculum)
        #expect(both.kept == [oneKept, fortyOneKept] && both.dropped == 0, "sorted by level id")
        // The reconciliation reads only the kept list: the solved record of bf-001 lives in the progress, which the
        // save keeps as it is (checked in the Scene suite's save tests).
        let again: Reconciled = FountainSolutions.reconcile([foreign, oneKept], catalog: curriculum)
        #expect(again.kept == [oneKept] && again.dropped == 1, "an honest bf-001 solution after the foreign one")
    }

    @Test func solutionsAboveSixtyFourActionsAreDropped() throws {
        let curriculum: FountainCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level21()
        #expect(KeptSolutions.maxActions == 64)
        // A step of slot 0, 29 undo and redo pairs (free), two blocked commits (free), slot 1's two witness steps and
        // the solving commit: 1 + 58 + 2 + 3 = 64 actions, all accepted, 3 moves.
        var head: [Action] = [Self.l(0, 1)]
        for _ in 0..<29 {
            head.append(Plays.undo(tick: 0))
            head.append(Plays.redo(tick: 0))
        }
        head.append(Self.c)
        head.append(Self.c)
        let tail: [Action] = [Self.l(1, 1), Self.l(1, 1), Self.c]
        let exact: [Action] = Self.renumbered(head + tail)
        // The long one commits once more while blocked: 65 actions, the same 3 moves.
        var longHead: [Action] = head
        longHead.append(Self.c)
        let long: [Action] = Self.renumbered(longHead + tail)
        #expect(exact.count == 64 && long.count == 65)
        let exactPlay: Play = try Plays.played(level, exact)
        #expect(exactPlay.state.status == .solved && exactPlay.state.movesSpent == 3)
        let longPlay: Play = try Plays.played(level, long)
        #expect(longPlay.state.status == .solved && longPlay.state.movesSpent == 3)
        let atLimit: FountainKeptSolution = FountainKeptSolution(level: "bf-021", actions: exact, moves: 3)
        let overLimit: FountainKeptSolution = FountainKeptSolution(level: "bf-021", actions: long, moves: 3)
        #expect(FountainSolutions.verifies(atLimit, level: level))
        #expect(!FountainSolutions.verifies(overLimit, level: level))
        let dropped: Reconciled = FountainSolutions.reconcile([overLimit], catalog: curriculum)
        #expect(dropped.kept.isEmpty && dropped.dropped == 1)
        let kept: Reconciled = FountainSolutions.reconcile([atLimit], catalog: curriculum)
        #expect(kept.kept == [atLimit] && kept.dropped == 0)
        // The trace of the 64-action play keeps only its effective steps.
        #expect(try Self.solution(level, exact) == FountainKeptSolution(level: "bf-021", actions: Self.witness21,
                                                                        moves: 3))
        // An honest trace never reaches the bound: the largest budget is 14, so 15 actions at most.
        var largestBudget: Int = 0
        for entry in curriculum.entries { largestBudget = max(largestBudget, entry.level.budget) }
        #expect(largestBudget == 14 && largestBudget + 1 < KeptSolutions.maxActions)
    }

    @Test func wrongMovesUnknownLevelsRefusalsAndEmptySolutionsAreDropped() throws {
        let curriculum: FountainCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level21()
        let good: FountainKeptSolution = try Self.solution(level, Self.witness21)
        let miscounted: FountainKeptSolution = FountainKeptSolution(level: "bf-021", actions: good.actions,
                                                                    moves: good.moves + 1)
        let unknown: FountainKeptSolution = FountainKeptSolution(level: "bf-101", actions: good.actions,
                                                                 moves: good.moves)
        let empty: FountainKeptSolution = FountainKeptSolution(level: "bf-021", actions: [], moves: 0)
        // An action the play refuses (the mode dial of amplitude slot 0) before an otherwise solving replay.
        var refusedActions: [Action] = [Plays.step(0, .mode, 1, tick: 1)]
        for action in good.actions { refusedActions.append(action.renumbered(tick: action.tick + 1)) }
        let refused: FountainKeptSolution = FountainKeptSolution(level: "bf-021", actions: refusedActions,
                                                                 moves: good.moves)
        // A replay that does not end solved (the commit left out).
        let unsolved: FountainKeptSolution = FountainKeptSolution(level: "bf-021",
                                                                  actions: Array(good.actions.dropLast()),
                                                                  moves: good.moves)
        // A step with a control other than its canonical id.
        var renamed: [Action] = good.actions
        renamed[0] = .step(slot: 0, dial: .level, direction: 1, control: "slot.1.level", tick: 1)
        let badControl: FountainKeptSolution = FountainKeptSolution(level: "bf-021", actions: renamed,
                                                                    moves: good.moves)
        let bad: [FountainKeptSolution] = [miscounted, empty, refused, unsolved, badControl]
        for solution in bad { #expect(!FountainSolutions.verifies(solution, level: level), "\(solution)") }
        // A solution of another level checked against bf-021 (a level id mismatch).
        let otherID: FountainKeptSolution = FountainKeptSolution(level: "bf-022", actions: good.actions,
                                                                 moves: good.moves)
        #expect(!FountainSolutions.verifies(otherID, level: level))
        let all: [FountainKeptSolution] = [miscounted, unknown, empty, refused, unsolved, badControl]
        let result: Reconciled = FountainSolutions.reconcile(all, catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 6)
        let clean: Reconciled = FountainSolutions.reconcile([good], catalog: curriculum)
        #expect(clean.kept == [good] && clean.dropped == 0)
        // A second solution of the same level is dropped (the first in list order stays).
        let twice: Reconciled = FountainSolutions.reconcile([good, good], catalog: curriculum)
        #expect(twice.kept == [good] && twice.dropped == 1)
    }

    @Test func everyCatalogWitnessVerifies() throws {
        let curriculum: FountainCurriculum = try Plays.loaded.get()
        #expect(curriculum.entries.count == 100)
        var kept: [FountainKeptSolution] = []
        var verified: Int = 0
        var longest: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Plays.witnessSolve(entry)
            let solution: FountainKeptSolution = try Self.solution(entry.level, actions)
            let moves: Int = entry.steps.count
            #expect(solution == FountainKeptSolution(level: entry.level.id, actions: Self.renumbered(actions),
                                                     moves: moves), "\(entry.level.id)")
            #expect(solution.actions.count <= entry.level.budget + 1, "\(entry.level.id)")
            if FountainSolutions.verifies(solution, level: entry.level) {
                verified += 1
            } else {
                Issue.record("\(entry.level.id)'s witness does not verify")
            }
            longest = max(longest, solution.actions.count)
            kept.append(solution)
        }
        print("PROBE fountain-witness-solutions verified=\(verified) of=\(kept.count) longest=\(longest)")
        #expect(verified == 100, "100 of 100 witnesses verify")
        #expect(longest <= 15, "an honest trace holds at most 14 steps and a commit in this catalog")
        let result: Reconciled = FountainSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept == kept && result.dropped == 0)
    }

    // MARK: - Coding

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        let firstStep: String = "{\"step\":{\"control\":\"slot.0.level\",\"dial\":\"level\",\"direction\":1,"
            + "\"slot\":0,\"tick\":1}}"
        #expect(try Self.json(Plays.step(0, .level, 1, tick: 1)) == firstStep)
        #expect(try Self.json(Action.commit(tick: 2)) == "{\"commit\":{\"control\":\"commit\",\"tick\":2}}")
        let entry: FountainCurriculumEntry = try Plays.entry("bf-001")
        #expect(entry.steps == [FountainMove(slot: 0, dial: .level, direction: 1)], "bf-001's witness")
        // Ticks 4 and 9 in the play are renumbered 1 and 2 in the kept solution.
        let kept: FountainKeptSolution = try Self.solution(entry.level, [
            Plays.step(0, .level, 1, tick: 4), Plays.commit(tick: 9),
        ])
        var expected: String = "{\"actions\":["
        expected += firstStep + ","
        expected += "{\"commit\":{\"control\":\"commit\",\"tick\":2}}],\"level\":\"bf-001\",\"moves\":1}"
        #expect(try Self.json(kept) == expected)
        let decoded: FountainKeptSolution = try JSONDecoder().decode(FountainKeptSolution.self,
                                                                     from: Data(expected.utf8))
        #expect(decoded == kept)
        let longest: String = "{\"step\":{\"control\":\"slot.3.level\",\"dial\":\"level\",\"direction\":-1,"
            + "\"slot\":3,\"tick\":14}}"
        let modeStep: String = "{\"step\":{\"control\":\"slot.1.mode\",\"dial\":\"mode\",\"direction\":1,"
            + "\"slot\":1,\"tick\":2}}"
        let others: [(Action, String)] = [
            (Plays.step(3, .level, -1, tick: 14), longest),
            (Plays.step(1, .mode, 1, tick: 2), modeStep),
            (Plays.commit(tick: 4), "{\"commit\":{\"control\":\"commit\",\"tick\":4}}"),
            (Plays.undo(tick: 5), "{\"undo\":{\"control\":\"undo\",\"tick\":5}}"),
            (Plays.redo(tick: 6), "{\"redo\":{\"control\":\"redo\",\"tick\":6}}"),
            (Plays.restart(tick: 7), "{\"restart\":{\"control\":\"restart\",\"tick\":7}}"),
        ]
        for (action, text) in others {
            #expect(try Self.json(action) == text, "\(action)")
            let back: Action = try JSONDecoder().decode(Action.self, from: Data(text.utf8))
            #expect(back == action, "\(text) decodes back")
        }
        // The longest step form in this catalog (4 slots, budget 14) is 84 bytes.
        #expect(longest.utf8.count == 84)
    }
}
