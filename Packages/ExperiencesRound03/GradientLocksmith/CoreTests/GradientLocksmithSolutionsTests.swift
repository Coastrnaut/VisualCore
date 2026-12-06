// GradientLocksmithSolutionsTests — feature R03-G06-08 T-R03G0608-019 (agent G) (FR-R03G0608-005, 006, 011; US3;
// clarification "Kept solution"; counterexample 3; research §0, D2; data-model "Kept solution"). Written before the
// code it proves (agent E's `GradientLocksmithAction: TraceableAction` with `static func commit(tick:)`,
// `LockKeptSolution`, `LockTrace` and `LockSolutions`).
// - The trace (`LockTrace`, the shared `ActionTrace`) keeps the effective turns since the last restart across turns,
//   undo, redo, restart and blocked commits; ticks are renumbered 1 … n; the kept solution replays to a solve
//   (`LockSolutions.verifies`). A play restored from a save keeps no solution (its trace never saw the turns before
//   the restore).
// - The keep rule on gl-021 through the shared `KeptSolutions`: a 5-move solve is kept, then a 3-move solve keeps 3;
//   a later 4-move solve keeps 3; a 3-move tie keeps the older.
// - Counterexample 3: gl-041's witness kept for gl-005 is refused by the replay (its fourth action, a turn of wheel 3,
//   is `unknownControl` on gl-005's two-wheel lock) and reconciliation drops it with count 1. That the level stays
//   solved belongs to the save, which holds the progress: the reconciling decode leaves the progress untouched and is
//   checked in the Scene suite (`SceneTests`, the save tests); here the reconciliation is shown to touch only the kept
//   list.
// - A stored solution of 65 actions is dropped; one of exactly 64 is kept. Wrong move counts, unknown levels, refused
//   actions, a missing commit, an empty list and a second solution of the same level are dropped.
// - Kept actions encode as the action's own synthesized JSON with sorted keys
//   (`{"turn":{"control":"wheel.1","direction":1,"tick":1,"wheel":1}}`, `{"commit":{"control":"commit","tick":2}}`);
//   `commit(tick:)` gives the canonical control.
// - 100 of 100 catalog witnesses, played and traced, give a kept solution that verifies, and reconcile with none
//   dropped.
// Catalog facts used (Core/Resources/GradientLocksmithCurriculum.json, 2026-12-06; re-checked by the tests where they
// are relied on): gl-021 is S 5, budget 6, wheel 0 fixed, wheels 1 (start 1) and 2 (start 2) free, witness [1, +1]
// [1, +1] [2, −1] (3 turns), and every setting but its one opening setting commits `blocked`; gl-005 is S 4, budget
// 5, two wheels (0 fixed, 1 free at start 1), witness [1, −1]; gl-041's witness is [1, +1] × 3, [3, −1] (4 turns).
// gl-041's first three turns are accepted on gl-005 and leave wheel 1 at 0, gl-005's opening offset, so the replay
// must stop at the refused fourth action: a play that went on would open gl-005 at 3 moves, not 4. gl-001's witness is
// [1, +1]. Budgets reach 14 and witnesses 12 turns.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithSolutionsTests {
    typealias Action = GradientLocksmithAction
    typealias Play = GradientLocksmithPlay
    typealias State = GradientLocksmithState
    typealias Level = GradientLocksmithLevel
    typealias Plays = LockCatalogPlays
    typealias Reconciled = (kept: [LockKeptSolution], dropped: Int)

    /// The result of driving a play and a trace with the same actions.
    struct Driven: Sendable {
        let play: Play
        let trace: LockTrace
        let refused: Int
        /// The index and reason of the first refused action, if any.
        let firstRefusal: (index: Int, reason: LockRejectReason)?
    }

    /// Applies `actions` to a fresh play of `level`, recording each accepted one in a trace.
    static func drive(_ level: Level, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var trace: LockTrace = LockTrace()
        var refused: Int = 0
        var first: (index: Int, reason: LockRejectReason)? = nil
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
    static func solution(_ level: Level, _ actions: [Action]) throws -> LockKeptSolution {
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

    /// A turn of `wheel` by `direction` at tick 0 (numbered by ``renumbered(_:)``).
    static func t(_ wheel: Int, _ direction: Int) -> Action { Plays.turn(wheel, direction, tick: 0) }

    /// A commit at tick 0.
    static let c: Action = Plays.commit(tick: 0)

    /// The canonical JSON of `value` (sorted keys, slashes unescaped).
    static func json<T: Encodable>(_ value: T) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    /// gl-021's witness as a kept solution: wheel 1 by +1 twice, wheel 2 by −1, commit.
    static let witness21: [Action] = [
        LockCatalogPlays.turn(1, 1, tick: 1), LockCatalogPlays.turn(1, 1, tick: 2),
        LockCatalogPlays.turn(2, -1, tick: 3), LockCatalogPlays.commit(tick: 4),
    ]

    /// Checks the gl-021 facts the trace tests rely on.
    static func level21() throws -> Level {
        let entry: LockCurriculumEntry = try Plays.entry("gl-021")
        let level: Level = entry.level
        #expect(level.sectors == 5 && level.budget == 6 && level.wheels.count == 3)
        #expect(level.wheels[0].kind == .fixed && level.freeWheels == [1, 2])
        #expect(level.wheels[1].start == 1 && level.wheels[2].start == 2)
        #expect(Plays.witnessSolve(entry) == witness21, "gl-021's witness")
        return level
    }

    // MARK: - Trace

    @Test func traceKindsAndRenumbering() {
        let cases: [(Action, TraceKind)] = [
            (Plays.turn(1, 1, tick: 7), .move), (Plays.turn(3, -1, tick: 7), .move), (Plays.undo(tick: 8), .undo),
            (Plays.redo(tick: 9), .redo), (Plays.restart(tick: 10), .restart), (Plays.commit(tick: 11), .commit),
        ]
        for (action, kind) in cases {
            #expect(action.traceKind == kind, "\(action)")
            #expect(action.renumbered(tick: 3).tick == 3, "\(action)")
            #expect(action.renumbered(tick: 3).control == action.control, "\(action) keeps its control")
        }
        #expect(Plays.turn(1, -1, tick: 7).renumbered(tick: 1) == Plays.turn(1, -1, tick: 1))
        #expect(Action.turn(wheel: 2, direction: 1, control: "x", tick: 7).renumbered(tick: 2)
                    == .turn(wheel: 2, direction: 1, control: "x", tick: 2), "wheel, direction and control kept")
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
        // A wrong turn and a blocked commit, cleared by a restart; a turn and a blocked commit that is undone; a turn;
        // a turn of wheel 2 by +1 undone, redone and undone again; then the witness's last turn and the solving commit.
        let actions: [Action] = Self.renumbered([
            Self.t(1, -1), Self.c, Plays.restart(tick: 0),
            Self.t(1, 1), Self.c, Plays.undo(tick: 0),
            Self.t(1, 1), Self.t(2, 1), Plays.undo(tick: 0), Plays.redo(tick: 0), Plays.undo(tick: 0),
            Self.t(2, -1), Self.c,
        ])
        #expect(actions.count == 13 && actions[12] == Plays.commit(tick: 13))
        // The two early commits are blocked (not the opening setting, moves left).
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
        let kept: LockKeptSolution = try Self.solution(level, actions)
        #expect(kept == LockKeptSolution(level: "gl-021", actions: Self.witness21, moves: 3))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(LockSolutions.verifies(kept, level: level))
        // A blocked commit that stays in the history is left out of the solution.
        let kept2: LockKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1, 1), Self.c, Self.t(1, 1), Self.t(2, -1), Self.c,
        ]))
        #expect(kept2 == kept)
        // An undone restart brings back the turn before it; that turn is then a move of the solution too.
        let kept3: LockKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1, -1), Plays.restart(tick: 0), Plays.undo(tick: 0), Self.t(1, 1), Self.t(1, 1), Self.t(1, 1),
            Self.t(2, -1), Self.c,
        ]))
        let expected3: [Action] = Self.renumbered([
            Self.t(1, -1), Self.t(1, 1), Self.t(1, 1), Self.t(1, 1), Self.t(2, -1), Self.c,
        ])
        #expect(kept3 == LockKeptSolution(level: "gl-021", actions: expected3, moves: 5))
        #expect(LockSolutions.verifies(kept3, level: level))
        // Equal ticks are accepted by the play; the kept solution is renumbered all the same.
        var sameTick: [Action] = []
        for action in Self.witness21 { sameTick.append(action.renumbered(tick: 9)) }
        #expect(try Self.solution(level, sameTick) == kept)
    }

    @Test func traceGivesNoSolutionBeforeASolveOrAcrossARestore() throws {
        let level: Level = try Self.level21()
        let driven: Driven = Self.drive(level, [Plays.turn(1, 1, tick: 1)])
        #expect(driven.play.state.status == .playing)
        #expect(LockTrace() == LockTrace())
        // gl-021 restored after the 2 witness turns of wheel 1 and solved by the third turn: the trace saw 1 of 3.
        let saved: State = try Plays.played(level, Array(Self.witness21.prefix(2))).state
        var play: Play = try #require(Play(level: level, restoring: saved))
        var trace: LockTrace = LockTrace()
        for action in Self.witness21.suffix(2) {
            if case .success = play.apply(action) { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.status == .solved && play.state.movesSpent == 3)
        #expect(trace.solution(level: "gl-021", movesSpent: play.state.movesSpent) == nil)
    }

    // MARK: - Keep rule

    @Test func keepRuleOnGl021TakesFewerMovesAndATieKeepsTheOld() throws {
        let level: Level = try Self.level21()
        // Five moves: the witness with a +1/−1 pair on free wheel 1 (5 ≤ budget 6).
        let five: LockKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1, 1), Self.t(1, -1), Self.t(1, 1), Self.t(1, 1), Self.t(2, -1), Self.c,
        ]))
        let three: LockKeptSolution = try Self.solution(level, Self.witness21)
        // Four moves: wheel 1 the long way round (1 − 3 ≡ 3 mod 5), then wheel 2.
        let four: LockKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1, -1), Self.t(1, -1), Self.t(1, -1), Self.t(2, -1), Self.c,
        ]))
        // The same three moves in another order (wheel 2 first).
        let otherThree: LockKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(2, -1), Self.t(1, 1), Self.t(1, 1), Self.c,
        ]))
        #expect(five.moves == 5 && three.moves == 3 && four.moves == 4 && otherThree.moves == 3)
        #expect(three != otherThree)
        #expect(KeptSolutions.keeps(five, over: nil))
        #expect(KeptSolutions.keeps(three, over: five), "fewer moves keeps")
        #expect(!KeptSolutions.keeps(four, over: three), "a later 4 keeps 3")
        #expect(!KeptSolutions.keeps(otherThree, over: three), "a tie keeps the old")
        var kept: LockKeptSolution? = nil
        let sequence: [LockKeptSolution] = [five, three, four, otherThree]
        var history: [Int] = []
        for candidate in sequence {
            if KeptSolutions.keeps(candidate, over: kept) { kept = candidate }
            history.append(kept?.moves ?? -1)
        }
        #expect(history == [5, 3, 3, 3])
        #expect(kept == three)
        var list: [LockKeptSolution] = []
        var merged: [Bool] = []
        for candidate in sequence { merged.append(KeptSolutions.merge(candidate, into: &list)) }
        #expect(merged == [true, true, false, false], "the shared merge keeps the same rule")
        #expect(list == [three])
        for solution in sequence { #expect(LockSolutions.verifies(solution, level: level), "\(solution.moves)") }
    }

    // MARK: - Reconciliation

    @Test func counterexampleThreeIsDroppedWithCountOne() throws {
        let curriculum: LockCurriculum = try Plays.loaded.get()
        let fiveEntry: LockCurriculumEntry = try Plays.entry("gl-005")
        let fortyOneEntry: LockCurriculumEntry = try Plays.entry("gl-041")
        let five: Level = fiveEntry.level
        let fortyOne: Level = fortyOneEntry.level
        #expect(five.wheels.count == 2 && fortyOne.wheels.count == 4)
        let expectedTurns: [LockMove] = [
            LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: 1),
            LockMove(wheel: 3, direction: -1),
        ]
        #expect(fortyOneEntry.turns == expectedTurns, "gl-041's witness")
        let fortyOneKept: LockKeptSolution = try Self.solution(fortyOne, Plays.witnessSolve(fortyOneEntry))
        #expect(fortyOneKept.moves == 4 && LockSolutions.verifies(fortyOneKept, level: fortyOne))
        let foreign: LockKeptSolution = LockKeptSolution(level: "gl-005", actions: fortyOneKept.actions,
                                                         moves: fortyOneKept.moves)
        // Replayed on gl-005, the three turns of wheel 1 are accepted and the turn of wheel 3 is refused.
        let replay: Driven = Self.drive(five, foreign.actions)
        let refusal: (index: Int, reason: LockRejectReason)? = replay.firstRefusal
        #expect(refusal?.index == 3 && refusal?.reason == .unknownControl, "wheel 3 is outside gl-005's lock")
        #expect(!LockSolutions.verifies(foreign, level: five))
        let alone: Reconciled = LockSolutions.reconcile([foreign], catalog: curriculum)
        #expect(alone.kept.isEmpty && alone.dropped == 1)
        // Beside gl-041's own solution, the foreign one is dropped and the honest one stays.
        let mixed: Reconciled = LockSolutions.reconcile([fortyOneKept, foreign], catalog: curriculum)
        #expect(mixed.kept == [fortyOneKept] && mixed.dropped == 1)
        let fiveKept: LockKeptSolution = try Self.solution(five, Plays.witnessSolve(fiveEntry))
        let both: Reconciled = LockSolutions.reconcile([fortyOneKept, fiveKept], catalog: curriculum)
        #expect(both.kept == [fiveKept, fortyOneKept] && both.dropped == 0, "sorted by level id")
        // The reconciliation reads only the kept list: the solved record of gl-005 lives in the progress, which the
        // save keeps as it is (checked in the Scene suite's save tests).
        let again: Reconciled = LockSolutions.reconcile([foreign, fiveKept], catalog: curriculum)
        #expect(again.kept == [fiveKept] && again.dropped == 1, "an honest gl-005 solution after the foreign one")
    }

    @Test func solutionsAboveSixtyFourActionsAreDropped() throws {
        let curriculum: LockCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level21()
        #expect(KeptSolutions.maxActions == 64)
        // A turn of wheel 1, 29 undo and redo pairs (free), two blocked commits (free), the other two witness turns and
        // the solving commit: 1 + 58 + 2 + 3 = 64 actions, all accepted, 3 moves.
        var head: [Action] = [Self.t(1, 1)]
        for _ in 0..<29 {
            head.append(Plays.undo(tick: 0))
            head.append(Plays.redo(tick: 0))
        }
        head.append(Self.c)
        head.append(Self.c)
        let tail: [Action] = [Self.t(1, 1), Self.t(2, -1), Self.c]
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
        let atLimit: LockKeptSolution = LockKeptSolution(level: "gl-021", actions: exact, moves: 3)
        let overLimit: LockKeptSolution = LockKeptSolution(level: "gl-021", actions: long, moves: 3)
        #expect(LockSolutions.verifies(atLimit, level: level))
        #expect(!LockSolutions.verifies(overLimit, level: level))
        let dropped: Reconciled = LockSolutions.reconcile([overLimit], catalog: curriculum)
        #expect(dropped.kept.isEmpty && dropped.dropped == 1)
        let kept: Reconciled = LockSolutions.reconcile([atLimit], catalog: curriculum)
        #expect(kept.kept == [atLimit] && kept.dropped == 0)
        // The trace of the 64-action play keeps only its effective turns.
        #expect(try Self.solution(level, exact) == LockKeptSolution(level: "gl-021", actions: Self.witness21,
                                                                    moves: 3))
        // An honest trace never reaches the bound: the largest budget is 14, so 15 actions at most.
        var largestBudget: Int = 0
        for entry in curriculum.entries { largestBudget = max(largestBudget, entry.level.budget) }
        #expect(largestBudget == 14 && largestBudget + 1 < KeptSolutions.maxActions)
    }

    @Test func wrongMovesUnknownLevelsRefusalsAndEmptySolutionsAreDropped() throws {
        let curriculum: LockCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level21()
        let good: LockKeptSolution = try Self.solution(level, Self.witness21)
        let miscounted: LockKeptSolution = LockKeptSolution(level: "gl-021", actions: good.actions,
                                                            moves: good.moves + 1)
        let unknown: LockKeptSolution = LockKeptSolution(level: "gl-101", actions: good.actions, moves: good.moves)
        let empty: LockKeptSolution = LockKeptSolution(level: "gl-021", actions: [], moves: 0)
        // An action the play refuses (a turn of fixed wheel 0) before an otherwise solving replay.
        var refusedActions: [Action] = [Plays.turn(0, 1, tick: 1)]
        for action in good.actions { refusedActions.append(action.renumbered(tick: action.tick + 1)) }
        let refused: LockKeptSolution = LockKeptSolution(level: "gl-021", actions: refusedActions, moves: good.moves)
        // A replay that does not end solved (the commit left out).
        let unsolved: LockKeptSolution = LockKeptSolution(level: "gl-021", actions: Array(good.actions.dropLast()),
                                                          moves: good.moves)
        // A turn with a control other than its canonical id.
        var renamed: [Action] = good.actions
        renamed[0] = .turn(wheel: 1, direction: 1, control: "wheel.2", tick: 1)
        let badControl: LockKeptSolution = LockKeptSolution(level: "gl-021", actions: renamed, moves: good.moves)
        let bad: [LockKeptSolution] = [miscounted, empty, refused, unsolved, badControl]
        for solution in bad { #expect(!LockSolutions.verifies(solution, level: level), "\(solution)") }
        // A solution of another level checked against gl-021 (a level id mismatch).
        let otherID: LockKeptSolution = LockKeptSolution(level: "gl-022", actions: good.actions, moves: good.moves)
        #expect(!LockSolutions.verifies(otherID, level: level))
        let result: Reconciled = LockSolutions.reconcile([miscounted, unknown, empty, refused, unsolved, badControl],
                                                         catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 6)
        let clean: Reconciled = LockSolutions.reconcile([good], catalog: curriculum)
        #expect(clean.kept == [good] && clean.dropped == 0)
        // A second solution of the same level is dropped (the first in list order stays).
        let twice: Reconciled = LockSolutions.reconcile([good, good], catalog: curriculum)
        #expect(twice.kept == [good] && twice.dropped == 1)
    }

    @Test func everyCatalogWitnessVerifies() throws {
        let curriculum: LockCurriculum = try Plays.loaded.get()
        #expect(curriculum.entries.count == 100)
        var kept: [LockKeptSolution] = []
        var verified: Int = 0
        var longest: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Plays.witnessSolve(entry)
            let solution: LockKeptSolution = try Self.solution(entry.level, actions)
            let moves: Int = entry.turns.count
            #expect(solution == LockKeptSolution(level: entry.level.id, actions: Self.renumbered(actions),
                                                 moves: moves), "\(entry.level.id)")
            #expect(solution.actions.count <= entry.level.budget + 1, "\(entry.level.id)")
            if LockSolutions.verifies(solution, level: entry.level) {
                verified += 1
            } else {
                Issue.record("\(entry.level.id)'s witness does not verify")
            }
            longest = max(longest, solution.actions.count)
            kept.append(solution)
        }
        print("PROBE locksmith-witness-solutions verified=\(verified) of=\(kept.count) longest=\(longest)")
        #expect(verified == 100, "100 of 100 witnesses verify")
        #expect(longest <= 15, "an honest trace holds at most 14 turns and a commit in this catalog")
        let result: Reconciled = LockSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept == kept && result.dropped == 0)
    }

    // MARK: - Coding

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        let firstTurn: String = "{\"turn\":{\"control\":\"wheel.1\",\"direction\":1,\"tick\":1,\"wheel\":1}}"
        #expect(try Self.json(Plays.turn(1, 1, tick: 1)) == firstTurn)
        #expect(try Self.json(Action.commit(tick: 2)) == "{\"commit\":{\"control\":\"commit\",\"tick\":2}}")
        let entry: LockCurriculumEntry = try Plays.entry("gl-001")
        #expect(entry.turns == [LockMove(wheel: 1, direction: 1)], "gl-001's witness is wheel 1 by +1")
        // Ticks 4 and 9 in the play are renumbered 1 and 2 in the kept solution.
        let kept: LockKeptSolution = try Self.solution(entry.level, [Plays.turn(1, 1, tick: 4), Plays.commit(tick: 9)])
        var expected: String = "{\"actions\":["
        expected += "{\"turn\":{\"control\":\"wheel.1\",\"direction\":1,\"tick\":1,\"wheel\":1}},"
        expected += "{\"commit\":{\"control\":\"commit\",\"tick\":2}}],\"level\":\"gl-001\",\"moves\":1}"
        #expect(try Self.json(kept) == expected)
        let decoded: LockKeptSolution = try JSONDecoder().decode(LockKeptSolution.self, from: Data(expected.utf8))
        #expect(decoded == kept)
        let longest: String = "{\"turn\":{\"control\":\"wheel.5\",\"direction\":-1,\"tick\":14,\"wheel\":5}}"
        let others: [(Action, String)] = [
            (Plays.turn(5, -1, tick: 14), longest),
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
        // The longest turn form of research D8 is 65 bytes.
        #expect(longest.utf8.count == 65)
    }
}
