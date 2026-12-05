// ColorAlchemySpiresSolutionsTests — feature R03-G05-08 T-R03G0508-020 (agent G) (FR-R03G0508-005, 006, 011; US3;
// clarification 5; counterexample 3; research §0, D2; data-model "Kept solution"; contracts/persistence.md). Written
// before the code it proves (agent E's `ColorAlchemySpiresAction: TraceableAction`, `SpireKeptSolution`, `SpireTrace`
// and `SpireSolutions`).
// - The trace (`SpireTrace`, the shared `ActionTrace`) keeps the effective places and lifts since the last restart
//   across places, lifts, undo, redo, restart and blocked commits; ticks are renumbered 1 … n; the kept solution
//   replays to a solve (`SpireSolutions.verifies`). A play restored from a save keeps no solution (its trace never saw
//   the moves before the restore).
// - The keep rule through the shared `KeptSolutions` (fewer moves keeps; a tie keeps the old one).
// - Counterexample 3: cas-006's witness kept for cas-005 is refused by the replay (cas-005's c5 lift is accepted, the
//   commit is blocked) and reconciliation drops it with count 1. That the level stays solved belongs to the save,
//   which holds the progress: the reconciling decode leaves the progress untouched and is checked in the Scene suite
//   (`SceneTests`, the save tests); here the reconciliation is shown to touch only the kept list.
// - A stored solution of 65 actions is dropped; one of exactly 64 is kept. Wrong move counts, unknown levels, refused
//   actions, a missing commit, an empty list and a second solution of the same level are dropped.
// - Kept actions encode as the action's own synthesized JSON with sorted keys (`{"place":{"cell":0,"kind":0,
//   "tick":1}}`).
// - 100 of 100 catalog witnesses, played and traced, give a kept solution that verifies, and reconcile with none
//   dropped.
// Catalog facts used (Core/Resources/ColorAlchemySpiresCurriculum.json, 2026-12-05; re-checked by the tests where they
// are relied on): cas-041 is 3 × 4, height 1, budget 7, c1 and c6 fixed [2], c8 and c10 rocks, c3, c5, c7 and c11 empty
// plinths, tray kinds 0 × 1, 1 × 3, 2 × 3, witness lift c0, lift c2, place kind 2 on c3, place kind 1 on c11 (4 moves);
// its start and its start with kind 0 on c5 or with c0 lifted all commit `blocked hue 0`. cas-005 and cas-006 are
// 2 × 3, height 1, all plinths; cas-006's witness is the one lift of c5; cas-005's c5 holds one disc and its start
// without it commits `blocked hue 0`. cas-001's witness is the one place of kind 0 on c1. Witnesses hold 1 … 11 moves.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresSolutionsTests {
    typealias Action = ColorAlchemySpiresAction
    typealias Play = ColorAlchemySpiresPlay
    typealias State = ColorAlchemySpiresState
    typealias Level = ColorAlchemySpiresLevel
    typealias Plays = SpireCatalogPlays
    typealias Reconciled = (kept: [SpireKeptSolution], dropped: Int)

    /// The result of driving a play and a trace with the same actions.
    struct Driven: Sendable {
        let play: Play
        let trace: SpireTrace
        let refused: Int
    }

    /// Applies `actions` to a fresh play of `level`, recording each accepted one in a trace.
    static func drive(_ level: Level, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var trace: SpireTrace = SpireTrace()
        var refused: Int = 0
        for action in actions {
            switch play.apply(action) {
            case .success: trace.record(action)
            case .failure: refused += 1
            }
        }
        return Driven(play: play, trace: trace, refused: refused)
    }

    /// The kept solution of a play of `level` driven by `actions`; throws unless every action is accepted and the play
    /// ends solved with a solution.
    static func solution(_ level: Level, _ actions: [Action]) throws -> SpireKeptSolution {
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

    /// The canonical JSON of `value` (sorted keys, slashes unescaped).
    static func json<T: Encodable>(_ value: T) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    /// cas-041's witness as a kept solution: lift c0, lift c2, place kind 2 on c3, place kind 1 on c11, commit.
    static let witness41: [Action] = [
        .lift(cell: 0, tick: 1), .lift(cell: 2, tick: 2), .place(cell: 3, kind: 2, tick: 3),
        .place(cell: 11, kind: 1, tick: 4), .commit(tick: 5),
    ]

    /// Checks the cas-041 facts the trace tests rely on.
    static func level41() throws -> Level {
        let entry: SpireCurriculumEntry = try Plays.entry("cas-041")
        let level: Level = entry.level
        #expect(level.budget == 7 && level.heights == 1 && level.tray.count == 3 && level.tray[0].count == 1)
        #expect(level.cells[8].kind == .rock && level.cells[1].kind == .fixed)
        for cell in [3, 5, 7, 11] {
            #expect(level.cells[cell].kind == .plinth && level.startStacks.cells[cell].isEmpty, "c\(cell)")
        }
        #expect(Plays.witnessSolve(entry) == witness41, "cas-041's witness")
        return level
    }

    // MARK: - Trace

    @Test func traceKindsAndRenumbering() {
        let cases: [(Action, TraceKind)] = [
            (.place(cell: 4, kind: 1, tick: 7), .move), (.lift(cell: 3, tick: 7), .move), (.undo(tick: 8), .undo),
            (.redo(tick: 9), .redo), (.restart(tick: 10), .restart), (.commit(tick: 11), .commit),
        ]
        for (action, kind) in cases {
            #expect(action.traceKind == kind, "\(action)")
            #expect(action.renumbered(tick: 3).tick == 3, "\(action)")
            #expect(action.renumbered(tick: 3).controlID == action.controlID, "\(action) keeps its control")
        }
        #expect(Action.place(cell: 4, kind: 1, tick: 7).renumbered(tick: 1) == .place(cell: 4, kind: 1, tick: 1))
        #expect(Action.lift(cell: 3, tick: 7).renumbered(tick: 2) == .lift(cell: 3, tick: 2))
        #expect(Action.undo(tick: 8).renumbered(tick: 1) == .undo(tick: 1))
        #expect(Action.redo(tick: 9).renumbered(tick: 1) == .redo(tick: 1))
        #expect(Action.restart(tick: 10).renumbered(tick: 1) == .restart(tick: 1))
        #expect(Action.commit(tick: 11).renumbered(tick: 4) == .commit(tick: 4))
        let commit: Action = Action.commit(tick: 5)
        #expect(commit == .commit(tick: 5) && commit.traceKind == .commit)
    }

    @Test func traceKeepsTheEffectiveActions() throws {
        let level: Level = try Self.level41()
        // A wrong place of kind 0 on c5 and a blocked commit, cleared by a restart; a lift and a blocked commit that
        // is undone; a lift; a place of kind 0 on c7 undone, redone and undone again; then the two places and the
        // solving commit.
        let blocks: [SpireStacks] = [
            Plays.stacks(level, cell: 5, [0]), Plays.stacks(level, cell: 0, []),
        ]
        for stacks in blocks {
            #expect(ColorAlchemySpiresField.judge(level, stacks: stacks).reason == .wrongHue(beam: 0))
        }
        let actions: [Action] = Self.renumbered([
            .place(cell: 5, kind: 0, tick: 0), .commit(tick: 0), .restart(tick: 0),
            .lift(cell: 0, tick: 0), .commit(tick: 0), .undo(tick: 0),
            .lift(cell: 2, tick: 0), .place(cell: 7, kind: 0, tick: 0), .undo(tick: 0), .redo(tick: 0), .undo(tick: 0),
            .place(cell: 3, kind: 2, tick: 0), .place(cell: 11, kind: 1, tick: 0), .commit(tick: 0),
        ])
        #expect(actions.count == 14 && actions[13] == .commit(tick: 14))
        let driven: Driven = Self.drive(level, actions)
        #expect(driven.refused == 0)
        #expect(driven.play.state.status == .solved && driven.play.state.movesSpent == 4)
        let kept: SpireKeptSolution = try Self.solution(level, actions)
        #expect(kept == SpireKeptSolution(level: "cas-041", actions: Self.witness41, moves: 4))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(SpireSolutions.verifies(kept, level: level))
        // A blocked commit that stays in the history is left out of the solution.
        let kept2: SpireKeptSolution = try Self.solution(level, Self.renumbered([
            .lift(cell: 0, tick: 0), .commit(tick: 0), .lift(cell: 2, tick: 0), .place(cell: 3, kind: 2, tick: 0),
            .place(cell: 11, kind: 1, tick: 0), .commit(tick: 0),
        ]))
        #expect(kept2 == kept)
        // An undone restart brings back the place before it; its lift is then a move of the solution too.
        let kept3: SpireKeptSolution = try Self.solution(level, Self.renumbered([
            .place(cell: 5, kind: 0, tick: 0), .restart(tick: 0), .undo(tick: 0), .lift(cell: 5, tick: 0),
            .lift(cell: 0, tick: 0), .lift(cell: 2, tick: 0), .place(cell: 3, kind: 2, tick: 0),
            .place(cell: 11, kind: 1, tick: 0), .commit(tick: 0),
        ]))
        let expected3: [Action] = Self.renumbered([
            .place(cell: 5, kind: 0, tick: 0), .lift(cell: 5, tick: 0), .lift(cell: 0, tick: 0),
            .lift(cell: 2, tick: 0), .place(cell: 3, kind: 2, tick: 0), .place(cell: 11, kind: 1, tick: 0),
            .commit(tick: 0),
        ])
        #expect(kept3 == SpireKeptSolution(level: "cas-041", actions: expected3, moves: 6))
        #expect(SpireSolutions.verifies(kept3, level: level))
        // Equal ticks are accepted by the play; the kept solution is renumbered all the same.
        var sameTick: [Action] = []
        for action in Self.witness41 { sameTick.append(action.renumbered(tick: 9)) }
        #expect(try Self.solution(level, sameTick) == kept)
    }

    @Test func traceGivesNoSolutionBeforeASolveOrAcrossARestore() throws {
        let level: Level = try Self.level41()
        let driven: Driven = Self.drive(level, [.lift(cell: 0, tick: 1)])
        #expect(driven.play.state.status == .playing)
        #expect(SpireTrace() == SpireTrace())
        // cas-041 restored after the 2 witness lifts and solved by the 2 places: the trace saw 2 of the 4 moves.
        let saved: State = try Plays.played(level, Array(Self.witness41.prefix(2))).state
        var play: Play = try #require(Play(level: level, restoring: saved))
        var trace: SpireTrace = SpireTrace()
        for action in Self.witness41.suffix(3) {
            if case .success = play.apply(action) { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.status == .solved && play.state.movesSpent == 4)
        #expect(trace.solution(level: "cas-041", movesSpent: play.state.movesSpent) == nil)
    }

    // MARK: - Keep rule

    @Test func keepRuleTakesFewerMovesAndATieKeepsTheOld() throws {
        let level: Level = try Self.level41()
        let four: SpireKeptSolution = try Self.solution(level, Self.witness41)
        // The same four moves in another order (c2 first, c11 before c3).
        let otherFour: SpireKeptSolution = try Self.solution(level, Self.renumbered([
            .lift(cell: 2, tick: 0), .lift(cell: 0, tick: 0), .place(cell: 11, kind: 1, tick: 0),
            .place(cell: 3, kind: 2, tick: 0), .commit(tick: 0),
        ]))
        // Six moves: kind 0 placed on c7 and lifted again on the way.
        let six: SpireKeptSolution = try Self.solution(level, Self.renumbered([
            .lift(cell: 0, tick: 0), .lift(cell: 2, tick: 0), .place(cell: 3, kind: 2, tick: 0),
            .place(cell: 7, kind: 0, tick: 0), .lift(cell: 7, tick: 0), .place(cell: 11, kind: 1, tick: 0),
            .commit(tick: 0),
        ]))
        #expect(four.moves == 4 && otherFour.moves == 4 && six.moves == 6)
        #expect(four != otherFour)
        #expect(KeptSolutions.keeps(six, over: nil))
        #expect(KeptSolutions.keeps(four, over: six), "fewer moves keeps")
        #expect(!KeptSolutions.keeps(six, over: four), "more moves does not")
        #expect(!KeptSolutions.keeps(otherFour, over: four), "a tie keeps the old")
        var kept: SpireKeptSolution? = nil
        let sequence: [SpireKeptSolution] = [six, four, otherFour]
        for candidate in sequence where KeptSolutions.keeps(candidate, over: kept) { kept = candidate }
        #expect(kept == four)
        var list: [SpireKeptSolution] = []
        let mergedSix: Bool = KeptSolutions.merge(six, into: &list)
        let mergedFour: Bool = KeptSolutions.merge(four, into: &list)
        let mergedOther: Bool = KeptSolutions.merge(otherFour, into: &list)
        #expect(mergedSix && mergedFour && !mergedOther, "the shared merge keeps the same rule")
        #expect(list == [four])
    }

    // MARK: - Reconciliation

    @Test func counterexampleThreeIsDroppedWithCountOne() throws {
        let curriculum: SpireCurriculum = try Plays.loaded.get()
        let fiveEntry: SpireCurriculumEntry = try Plays.entry("cas-005")
        let sixEntry: SpireCurriculumEntry = try Plays.entry("cas-006")
        let five: Level = fiveEntry.level
        let six: Level = sixEntry.level
        #expect(sixEntry.moves == [.lift(cell: 5)], "cas-006's witness is the lift of c5")
        #expect(five.cells[5].kind == .plinth && five.startStacks.cells[5].count == 1)
        let sixKept: SpireKeptSolution = try Self.solution(six, Plays.witnessSolve(sixEntry))
        #expect(SpireSolutions.verifies(sixKept, level: six))
        let foreign: SpireKeptSolution = SpireKeptSolution(level: "cas-005", actions: sixKept.actions,
                                                           moves: sixKept.moves)
        // Replayed on cas-005, the lift of c5 is accepted and the commit is blocked: the replay does not end solved.
        let replay: Driven = Self.drive(five, foreign.actions)
        #expect(replay.refused == 0 && replay.play.state.status == .blocked(.wrongHue(beam: 0)))
        #expect(!SpireSolutions.verifies(foreign, level: five))
        let alone: Reconciled = SpireSolutions.reconcile([foreign], catalog: curriculum)
        #expect(alone.kept.isEmpty && alone.dropped == 1)
        // Beside cas-006's own solution, the foreign one is dropped and the honest one stays.
        let mixed: Reconciled = SpireSolutions.reconcile([sixKept, foreign], catalog: curriculum)
        #expect(mixed.kept == [sixKept] && mixed.dropped == 1)
        let fiveKept: SpireKeptSolution = try Self.solution(five, Plays.witnessSolve(fiveEntry))
        let both: Reconciled = SpireSolutions.reconcile([sixKept, fiveKept], catalog: curriculum)
        #expect(both.kept == [fiveKept, sixKept] && both.dropped == 0, "sorted by level id")
        // The reconciliation reads only the kept list: the solved record of cas-005 lives in the progress, which the
        // save keeps as it is (checked in the Scene suite's save tests).
        let again: Reconciled = SpireSolutions.reconcile([foreign, fiveKept], catalog: curriculum)
        #expect(again.kept == [fiveKept] && again.dropped == 1, "an honest cas-005 solution after the foreign one")
    }

    @Test func solutionsAboveSixtyFourActionsAreDropped() throws {
        let curriculum: SpireCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level41()
        #expect(KeptSolutions.maxActions == 64)
        // Lift c0, 29 undo and redo pairs (free), a blocked commit (free), the other three witness moves and the
        // solving commit: 1 + 58 + 1 + 3 + 1 = 64 actions, all accepted, 4 moves.
        var head: [Action] = [.lift(cell: 0, tick: 0)]
        for _ in 0..<29 {
            head.append(.undo(tick: 0))
            head.append(.redo(tick: 0))
        }
        head.append(.commit(tick: 0))
        let tail: [Action] = [
            .lift(cell: 2, tick: 0), .place(cell: 3, kind: 2, tick: 0), .place(cell: 11, kind: 1, tick: 0),
            .commit(tick: 0),
        ]
        let exact: [Action] = Self.renumbered(head + tail)
        // The long one commits once more while blocked: 65 actions, the same 4 moves.
        var longHead: [Action] = head
        longHead.append(.commit(tick: 0))
        let long: [Action] = Self.renumbered(longHead + tail)
        #expect(exact.count == 64 && long.count == 65)
        let exactPlay: Play = try Plays.played(level, exact)
        #expect(exactPlay.state.status == .solved && exactPlay.state.movesSpent == 4)
        let longPlay: Play = try Plays.played(level, long)
        #expect(longPlay.state.status == .solved && longPlay.state.movesSpent == 4)
        let atLimit: SpireKeptSolution = SpireKeptSolution(level: "cas-041", actions: exact, moves: 4)
        let overLimit: SpireKeptSolution = SpireKeptSolution(level: "cas-041", actions: long, moves: 4)
        #expect(SpireSolutions.verifies(atLimit, level: level))
        #expect(!SpireSolutions.verifies(overLimit, level: level))
        let dropped: Reconciled = SpireSolutions.reconcile([overLimit], catalog: curriculum)
        #expect(dropped.kept.isEmpty && dropped.dropped == 1)
        let kept: Reconciled = SpireSolutions.reconcile([atLimit], catalog: curriculum)
        #expect(kept.kept == [atLimit] && kept.dropped == 0)
        // The trace of the 64-action play keeps only its effective moves.
        #expect(try Self.solution(level, exact) == SpireKeptSolution(level: "cas-041", actions: Self.witness41,
                                                                     moves: 4))
        // An honest trace never reaches the bound: the largest budget is 13, so 14 actions at most.
        var largestBudget: Int = 0
        for entry in curriculum.entries { largestBudget = max(largestBudget, entry.level.budget) }
        #expect(largestBudget + 1 <= 14 && largestBudget + 1 < KeptSolutions.maxActions)
    }

    @Test func wrongMovesUnknownLevelsRefusalsAndEmptySolutionsAreDropped() throws {
        let curriculum: SpireCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level41()
        let good: SpireKeptSolution = try Self.solution(level, Self.witness41)
        let miscounted: SpireKeptSolution = SpireKeptSolution(level: "cas-041", actions: good.actions,
                                                              moves: good.moves + 1)
        let unknown: SpireKeptSolution = SpireKeptSolution(level: "cas-101", actions: good.actions, moves: good.moves)
        let empty: SpireKeptSolution = SpireKeptSolution(level: "cas-041", actions: [], moves: 0)
        // An action the play refuses (a place on rock c8) before an otherwise solving replay.
        var refusedActions: [Action] = [.place(cell: 8, kind: 0, tick: 1)]
        for action in good.actions { refusedActions.append(action.renumbered(tick: action.tick + 1)) }
        let refused: SpireKeptSolution = SpireKeptSolution(level: "cas-041", actions: refusedActions,
                                                           moves: good.moves)
        // A replay that does not end solved (the commit left out).
        let unsolved: SpireKeptSolution = SpireKeptSolution(level: "cas-041", actions: Array(good.actions.dropLast()),
                                                            moves: good.moves)
        let bad: [SpireKeptSolution] = [miscounted, empty, refused, unsolved]
        for solution in bad { #expect(!SpireSolutions.verifies(solution, level: level), "\(solution)") }
        // A solution of another level checked against cas-041 (a level id mismatch).
        let otherID: SpireKeptSolution = SpireKeptSolution(level: "cas-042", actions: good.actions, moves: good.moves)
        #expect(!SpireSolutions.verifies(otherID, level: level))
        let result: Reconciled = SpireSolutions.reconcile([miscounted, unknown, empty, refused, unsolved],
                                                          catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 5)
        let clean: Reconciled = SpireSolutions.reconcile([good], catalog: curriculum)
        #expect(clean.kept == [good] && clean.dropped == 0)
        // A second solution of the same level is dropped (the first in list order stays).
        let twice: Reconciled = SpireSolutions.reconcile([good, good], catalog: curriculum)
        #expect(twice.kept == [good] && twice.dropped == 1)
    }

    @Test func everyCatalogWitnessVerifies() throws {
        let curriculum: SpireCurriculum = try Plays.loaded.get()
        #expect(curriculum.entries.count == 100)
        var kept: [SpireKeptSolution] = []
        var verified: Int = 0
        var longest: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Plays.witnessSolve(entry)
            let solution: SpireKeptSolution = try Self.solution(entry.level, actions)
            let moves: Int = entry.moves.count
            #expect(solution == SpireKeptSolution(level: entry.level.id, actions: Self.renumbered(actions),
                                                  moves: moves), "\(entry.level.id)")
            #expect(solution.actions.count <= entry.level.budget + 1, "\(entry.level.id)")
            if SpireSolutions.verifies(solution, level: entry.level) {
                verified += 1
            } else {
                Issue.record("\(entry.level.id)'s witness does not verify")
            }
            longest = max(longest, solution.actions.count)
            kept.append(solution)
        }
        print("PROBE spires-witness-solutions verified=\(verified) of=\(kept.count) longest=\(longest)")
        #expect(verified == 100, "100 of 100 witnesses verify")
        #expect(longest <= 14, "an honest trace holds at most 13 moves and a commit in this catalog")
        let result: Reconciled = SpireSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept == kept && result.dropped == 0)
    }

    // MARK: - Coding

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        let firstPlace: String = "{\"place\":{\"cell\":0,\"kind\":0,\"tick\":1}}"
        #expect(try Self.json(Action.place(cell: 0, kind: 0, tick: 1)) == firstPlace)
        let entry: SpireCurriculumEntry = try Plays.entry("cas-001")
        #expect(entry.moves == [.place(cell: 1, kind: 0)], "cas-001's witness is kind 0 placed on c1")
        // Ticks 4 and 9 in the play are renumbered 1 and 2 in the kept solution.
        let kept: SpireKeptSolution = try Self.solution(entry.level, [
            .place(cell: 1, kind: 0, tick: 4), .commit(tick: 9),
        ])
        var expected: String = "{\"actions\":["
        expected += "{\"place\":{\"cell\":1,\"kind\":0,\"tick\":1}},"
        expected += "{\"commit\":{\"tick\":2}}],\"level\":\"cas-001\",\"moves\":1}"
        #expect(try Self.json(kept) == expected)
        let decoded: SpireKeptSolution = try JSONDecoder().decode(SpireKeptSolution.self, from: Data(expected.utf8))
        #expect(decoded == kept)
        let others: [(Action, String)] = [
            (.place(cell: 4, kind: 1, tick: 2), "{\"place\":{\"cell\":4,\"kind\":1,\"tick\":2}}"),
            (.lift(cell: 3, tick: 3), "{\"lift\":{\"cell\":3,\"tick\":3}}"),
            (.commit(tick: 4), "{\"commit\":{\"tick\":4}}"),
            (.undo(tick: 5), "{\"undo\":{\"tick\":5}}"),
            (.redo(tick: 6), "{\"redo\":{\"tick\":6}}"),
            (.restart(tick: 7), "{\"restart\":{\"tick\":7}}"),
        ]
        for (action, text) in others {
            #expect(try Self.json(action) == text, "\(action)")
            let back: Action = try JSONDecoder().decode(Action.self, from: Data(text.utf8))
            #expect(back == action, "\(text) decodes back")
        }
    }
}
