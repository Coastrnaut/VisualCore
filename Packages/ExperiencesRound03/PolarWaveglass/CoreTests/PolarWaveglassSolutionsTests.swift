// PolarWaveglassSolutionsTests — feature R03-G09-08 T-R03G0908-018 (agent E) (FR-R03G0908-005, 006, 011; US3;
// clarification "Kept solution"; counterexample 3; research D2; contracts/persistence.md). Written before the code it
// proves (agent C's `PolarWaveglassAction: TraceableAction`, `PolarKeptSolution`, `PolarTrace` and `PolarSolutions`).
// - The trace (`PolarTrace`, the shared `ActionTrace`) keeps the effective dial steps since the last restart across
//   steps, undo, redo, restart and failed commits; ticks are renumbered 1 … n; the kept solution replays to a solve
//   (`PolarSolutions.verifies`). A play restored from a save keeps no solution (its trace never saw the steps before
//   the restore).
// - Polar's commit records nothing in the play's history (R03-G09-01: a failed commit leaves the setting, the moves
//   and the history unchanged), so `PolarWaveglassAction.commitEntersHistory` is false and the trace does not push
//   commits: an undo right after a failed commit undoes the step before it, and a redo after a failed commit redoes
//   the step undone before it; the kept solution is then the play's own effective steps.
// - The keep rule through the shared `KeptSolutions` on pw-021 (US3 scenario 1): a 5-move solve is kept, then a
//   3-move solve keeps 3; a later 4-move solve (the petal dial the long way round its ring of 3, 1 → 2 → 3) keeps 3; a
//   3-move tie in another order keeps the older.
// - Counterexample 3: pw-002's witness kept for pw-001 is refused by the replay (its first action, a step of
//   `lens0.amplitude`, is `fixedDial` on pw-001, whose amplitude list is [2]) and reconciliation drops it with count 1.
//   That the level stays solved belongs to the save, which holds the progress (Scene suite, the save tests); here the
//   reconciliation is shown to touch only the kept list.
// - A stored solution of 65 or 66 actions is dropped; one of exactly 64 is kept. Wrong move counts, unknown levels, a
//   missing commit, an empty list and a second solution of the same level are dropped.
// - Kept actions encode as the action's own synthesized JSON with sorted keys
//   (`{"step":{"control":"lens0.twist","direction":1,"tick":1}}`, `{"commit":{"tick":2}}`); `commit(tick:)` gives
//   `.commit`.
// - 100 of 100 catalog witnesses, played and traced, give a kept solution that verifies, and reconcile with none
//   dropped. Prints `PROBE kept-witnesses 100/100`.
// Catalog facts used (Core/Resources/PolarWaveglassCurriculum.json, 2026-12-22; re-checked where relied on): pw-001
// petals [1], amplitude [2], twist 2 adjustable, budget 6, witness lens0.twist −1 × 2; pw-002 amplitude 1 of
// [1, 2, 3, 4], witness lens0.amplitude +1 × 2; pw-021 petals 1 of [1, 2, 3], amplitude [2], twist 22 adjustable,
// budget 6, witness lens0.petals −1, lens0.twist +1 × 2, one solution (petals 3, twist 0). Witnesses reach 12 steps.
// Uses `PolarCatalogPlays` (PolarWaveglassPlayRestoreTests.swift). Explicit types, plain loops; no clock, no random
// source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassSolutionsTests {
    typealias Action = PolarWaveglassAction
    typealias Play = PolarWaveglassPlay
    typealias State = PolarPlayState
    typealias Level = PolarWaveglassLevel
    typealias Plays = PolarCatalogPlays
    typealias Reconciled = (kept: [PolarKeptSolution], dropped: Int)

    /// The result of driving a play and a trace with the same actions.
    struct Driven: Sendable {
        let play: Play
        let trace: PolarTrace
        let refused: Int
        /// The index and reason of the first refused action, if any.
        let firstRefusal: (index: Int, reason: ActionRejected.Reason)?
    }

    /// Applies `actions` to a fresh play of `level`, recording each accepted one in a trace (as the session does).
    static func drive(_ level: Level, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var trace: PolarTrace = PolarTrace()
        var refused: Int = 0
        var first: (index: Int, reason: ActionRejected.Reason)? = nil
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
    static func solution(_ level: Level, _ actions: [Action]) throws -> PolarKeptSolution {
        let driven: Driven = drive(level, actions)
        guard driven.refused == 0, driven.play.state.outcome == .solved else {
            let text: String = driven.play.state.outcome.canonicalText
            throw Plays.Failure.unexpected("\(level.id): refused \(driven.refused), \(text)")
        }
        guard let kept = driven.trace.solution(level: level.id, movesSpent: driven.play.state.moves) else {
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

    /// A step of lens 0's petal dial by `direction` at tick 0 (numbered by ``renumbered(_:)``).
    static func p(_ direction: Int) -> Action {
        .step(control: "lens0.petals", direction: direction, tick: 0)
    }

    /// A step of lens 0's twist by `direction` at tick 0.
    static func t(_ direction: Int) -> Action {
        .step(control: "lens0.twist", direction: direction, tick: 0)
    }

    /// A commit at tick 0.
    static let c: Action = .commit(tick: 0)
    /// An undo at tick 0.
    static let u: Action = .undo(tick: 0)
    /// A redo at tick 0.
    static let r: Action = .redo(tick: 0)
    /// A restart at tick 0.
    static let restart: Action = .restart(tick: 0)

    /// The canonical JSON of `value` (sorted keys, slashes unescaped).
    static func json<T: Encodable>(_ value: T) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    /// pw-021's witness as a kept solution: petals −1, twist +1 twice, commit.
    static let witness21: [Action] = [
        .step(control: "lens0.petals", direction: -1, tick: 1), .step(control: "lens0.twist", direction: 1, tick: 2),
        .step(control: "lens0.twist", direction: 1, tick: 3), .commit(tick: 4),
    ]

    /// Checks the pw-021 facts the trace tests rely on.
    static func level21() throws -> Level {
        let entry: PolarCurriculumEntry = try Plays.entry("pw-021")
        let level: Level = entry.level
        #expect(level.budget == 6 && level.lenses.count == 1 && entry.solutionCount == 1)
        #expect(level.startSetting == Plays.setting([1], [2], [22]) && entry.target == Plays.setting([3], [2], [0]))
        #expect(level.lenses[0].allowedPetals == [1, 2, 3] && level.lenses[0].twistAdjustable)
        #expect(Plays.witnessSolve(entry) == witness21, "pw-021's witness")
        return level
    }

    // MARK: - Trace

    @Test func traceKindsAndRenumbering() {
        let actions: [Action] = [
            .step(control: "lens0.twist", direction: 1, tick: 7),
            .step(control: "lens2.petals", direction: -1, tick: 7), .undo(tick: 8), .redo(tick: 9),
            .restart(tick: 10), .commit(tick: 11),
        ]
        let kinds: [TraceKind] = [.move, .move, .undo, .redo, .restart, .commit]
        for index in 0..<actions.count {
            let action: Action = actions[index]
            #expect(action.traceKind == kinds[index], "\(action)")
            #expect(action.renumbered(tick: 3).tick == 3, "\(action)")
            #expect(action.renumbered(tick: 3).controlID == action.controlID, "\(action) keeps its control")
        }
        #expect(Action.step(control: "lens2.petals", direction: -1, tick: 7).renumbered(tick: 1)
                    == .step(control: "lens2.petals", direction: -1, tick: 1), "control and direction kept")
        #expect(Action.step(control: "lens1.amplitude", direction: 1, tick: 7).renumbered(tick: 2)
                    == .step(control: "lens1.amplitude", direction: 1, tick: 2))
        #expect(Action.undo(tick: 8).renumbered(tick: 1) == .undo(tick: 1))
        #expect(Action.redo(tick: 9).renumbered(tick: 1) == .redo(tick: 1))
        #expect(Action.restart(tick: 10).renumbered(tick: 1) == .restart(tick: 1))
        #expect(Action.commit(tick: 11).renumbered(tick: 4) == .commit(tick: 4))
        // The protocol's commit(tick:) is the enum's commit case.
        let commit: Action = Self.protocolCommit(Action.self, tick: 5)
        #expect(commit.traceKind == .commit && commit.controlID == "commit" && commit.tick == 5)
        var isCommit: Bool = false
        if case .commit(let tick) = commit { isCommit = tick == 5 }
        #expect(isCommit)
        // Polar's commit records nothing in the play's history.
        #expect(Action.commitEntersHistory == false)
    }

    /// The commit the `TraceableAction` requirement builds (called through the protocol, not the enum case).
    static func protocolCommit<A: TraceableAction>(_ type: A.Type, tick: Int) -> A {
        A.commit(tick: tick)
    }

    @Test func traceKeepsTheEffectiveSteps() throws {
        let level: Level = try Self.level21()
        // A wrong step and a failed commit, cleared by a restart; a twist step and a petal step, the second undone,
        // redone and undone again; a failed commit that stays; then the solving steps and the commit.
        let actions: [Action] = Self.renumbered([
            Self.p(-1), Self.c, Self.restart,
            Self.t(1), Self.p(-1), Self.u, Self.r, Self.u, Self.c,
            Self.p(-1), Self.t(1), Self.c,
        ])
        #expect(actions.count == 12 && actions[11] == .commit(tick: 12))
        // The two early commits fail (pw-021 has one solution, petals 3 at twist 0).
        let first: State = try Plays.played(level, Array(actions.prefix(2))).state
        let second: State = try Plays.played(level, Array(actions.prefix(9))).state
        #expect(Plays.failedJudgement(first.outcome) != nil && first.moves == 1, "\(first.outcome.canonicalText)")
        #expect(Plays.failedJudgement(second.outcome) != nil && second.moves == 1, "\(second.outcome.canonicalText)")
        let driven: Driven = Self.drive(level, actions)
        #expect(driven.refused == 0)
        #expect(driven.play.state.outcome == .solved && driven.play.state.moves == 3)
        let kept: PolarKeptSolution = try Self.solution(level, actions)
        let expected: [Action] = Self.renumbered([Self.t(1), Self.p(-1), Self.t(1), Self.c])
        #expect(kept == PolarKeptSolution(level: "pw-021", actions: expected, moves: 3))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(PolarSolutions.verifies(kept, level: level))
        // An undone restart brings back the step before it; that step is then a move of the solution too.
        let kept2: PolarKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1), Self.restart, Self.u, Self.p(-1), Self.t(1), Self.c,
        ]))
        #expect(kept2 == PolarKeptSolution(level: "pw-021", actions: expected, moves: 3))
        #expect(PolarSolutions.verifies(kept2, level: level))
        // A step and its reverse both count as moves.
        let kept3: PolarKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1), Self.t(-1), Self.p(-1), Self.t(1), Self.t(1), Self.c,
        ]))
        #expect(kept3.moves == 5 && kept3.actions.count == 6)
        #expect(PolarSolutions.verifies(kept3, level: level))
    }

    @Test func failedCommitThenUndoOrRedoMirrorsThePlay() throws {
        let level: Level = try Self.level21()
        // A step, a failed commit, an undo (back to the start: the commit recorded nothing), then the witness.
        let undoActions: [Action] = Self.renumbered([
            Self.p(-1), Self.c, Self.u, Self.p(-1), Self.t(1), Self.t(1), Self.c,
        ])
        let afterCommit: State = try Plays.played(level, Array(undoActions.prefix(2))).state
        #expect(Plays.failedJudgement(afterCommit.outcome) != nil, "the commit at petals 3, twist 22 fails")
        let afterUndo: State = try Plays.played(level, Array(undoActions.prefix(3))).state
        #expect(afterUndo.setting == level.startSetting && afterUndo.moves == 0, "the undo took back the step")
        let undone: Driven = Self.drive(level, undoActions)
        #expect(undone.refused == 0)
        #expect(undone.play.state.outcome == .solved && undone.play.state.moves == 3, "the play undid the step")
        let undoKept: PolarKeptSolution? = undone.trace.solution(level: "pw-021", movesSpent: 3)
        #expect(undoKept == PolarKeptSolution(level: "pw-021", actions: Self.witness21, moves: 3))
        // A step undone, a failed commit at the start, a redo (the step again), then the rest of the witness.
        let redoActions: [Action] = Self.renumbered([
            Self.p(-1), Self.u, Self.c, Self.r, Self.t(1), Self.t(1), Self.c,
        ])
        let atStart: State = try Plays.played(level, Array(redoActions.prefix(3))).state
        #expect(Plays.failedJudgement(atStart.outcome) != nil && atStart.moves == 0, "the commit at the start fails")
        let redone: Driven = Self.drive(level, redoActions)
        #expect(redone.refused == 0)
        #expect(redone.play.state.outcome == .solved && redone.play.state.moves == 3, "the play redid the step")
        let redoKept: PolarKeptSolution? = redone.trace.solution(level: "pw-021", movesSpent: 3)
        #expect(redoKept == PolarKeptSolution(level: "pw-021", actions: Self.witness21, moves: 3))
    }

    @Test func traceGivesNoSolutionAcrossARestore() throws {
        let level: Level = try Self.level21()
        let driven: Driven = Self.drive(level, [.step(control: "lens0.petals", direction: -1, tick: 1)])
        #expect(driven.play.state.outcome == .open)
        // The trace does not judge (the caller checks the solve); it refuses a moves count it did not see.
        #expect(driven.trace.solution(level: "pw-021", movesSpent: driven.play.state.moves + 1) == nil)
        #expect(PolarTrace() == PolarTrace())
        // pw-021 restored after its first 2 witness steps and solved by the third: the trace saw 1 of 3.
        let saved: State = try Plays.played(level, Array(Self.witness21.prefix(2))).state
        var play: Play = try #require(Play(level: level, restoring: saved))
        var trace: PolarTrace = PolarTrace()
        for action in Self.witness21.suffix(2) {
            let applied: Result<PolarWaveglassPlay.Outcome, ActionRejected> = play.apply(action)
            if case .success = applied { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.outcome == .solved && play.state.moves == 3)
        #expect(trace.solution(level: "pw-021", movesSpent: play.state.moves) == nil)
    }

    // MARK: - Keep rule

    @Test func keepRuleOnPw021TakesFewerMovesAndATieKeepsTheOld() throws {
        let level: Level = try Self.level21()
        let five: PolarKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1), Self.t(-1), Self.p(-1), Self.t(1), Self.t(1), Self.c,
        ]))
        let three: PolarKeptSolution = try Self.solution(level, Self.witness21)
        // The petal dial the long way round its ring of 3 (1 → 2 → 3): 4 moves.
        let laterFour: PolarKeptSolution = try Self.solution(level, Self.renumbered([
            Self.p(1), Self.p(1), Self.t(1), Self.t(1), Self.c,
        ]))
        let tieThree: PolarKeptSolution = try Self.solution(level, Self.renumbered([
            Self.t(1), Self.t(1), Self.p(-1), Self.c,
        ]))
        #expect(five.moves == 5 && three.moves == 3 && laterFour.moves == 4 && tieThree.moves == 3)
        #expect(tieThree != three)
        var kept: [PolarKeptSolution] = []
        #expect(KeptSolutions.merge(five, into: &kept))
        #expect(kept == [five])
        #expect(KeptSolutions.merge(three, into: &kept))
        #expect(kept == [three])
        #expect(!KeptSolutions.merge(laterFour, into: &kept))
        #expect(kept == [three], "a later longer solve keeps the best")
        #expect(!KeptSolutions.merge(tieThree, into: &kept))
        #expect(kept == [three], "a tie keeps the older")
        #expect(KeptSolutions.keeps(three, over: nil) && !KeptSolutions.keeps(three, over: three))
        for solution in [five, three, laterFour, tieThree] {
            #expect(PolarSolutions.verifies(solution, level: level))
        }
    }

    // MARK: - Reconciliation

    @Test func counterexample3IsDroppedWithCountOne() throws {
        let curriculum: PolarCurriculum = try Plays.loaded.get()
        let one: Level = try Plays.entry("pw-001").level
        let two: PolarCurriculumEntry = try Plays.entry("pw-002")
        #expect(one.lenses.count == 1 && one.lenses[0].allowedAmplitudes == [2])
        #expect(two.moves.count == 2 && two.moves[0].variable == PolarVariable(lens: 0, dial: .amplitude))
        let stale: PolarKeptSolution = PolarKeptSolution(level: "pw-001", actions: Plays.witnessSolve(two),
                                                         moves: two.moves.count)
        #expect(!PolarSolutions.verifies(stale, level: one))
        let driven: Driven = Self.drive(one, stale.actions)
        #expect(driven.firstRefusal?.index == 0 && driven.firstRefusal?.reason == .fixedDial)
        // The same actions are pw-002's own solution.
        let own: PolarKeptSolution = PolarKeptSolution(level: "pw-002", actions: stale.actions, moves: stale.moves)
        #expect(PolarSolutions.verifies(own, level: two.level))
        let honest: PolarKeptSolution = try Self.solution(try Self.level21(), Self.witness21)
        let result: Reconciled = PolarSolutions.reconcile([stale, honest], catalog: curriculum)
        #expect(result.kept == [honest] && result.dropped == 1)
        // The kept list is the only thing reconciled: the honest solution is unchanged.
        #expect(result.kept.first?.actions == Self.witness21 && result.kept.first?.moves == 3)
    }

    @Test func overlongAndBrokenSolutionsAreDropped() throws {
        let curriculum: PolarCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level21()
        // 64 actions: a step, 30 undo/redo pairs, the other two witness steps and the commit.
        var long: [Action] = [Self.p(-1)]
        for _ in 0..<30 { long.append(contentsOf: [Self.u, Self.r]) }
        long.append(contentsOf: [Self.t(1), Self.t(1), Self.c])
        let sixtyFour: [Action] = Self.renumbered(long)
        #expect(sixtyFour.count == KeptSolutions.maxActions)
        let fits: PolarKeptSolution = PolarKeptSolution(level: "pw-021", actions: sixtyFour, moves: 3)
        #expect(PolarSolutions.verifies(fits, level: level))
        // 65 actions: a restart at the start first. 66 actions: one more undo/redo pair.
        var sixtyFiveActions: [Action] = [Self.restart]
        sixtyFiveActions.append(contentsOf: long)
        let sixtyFive: PolarKeptSolution = PolarKeptSolution(level: "pw-021",
                                                             actions: Self.renumbered(sixtyFiveActions), moves: 3)
        var sixtySixActions: [Action] = [Self.p(-1), Self.u, Self.r]
        sixtySixActions.append(contentsOf: long.dropFirst())
        let sixtySix: PolarKeptSolution = PolarKeptSolution(level: "pw-021",
                                                            actions: Self.renumbered(sixtySixActions), moves: 3)
        #expect(sixtyFive.actions.count == 65 && sixtySix.actions.count == 66)
        #expect(!PolarSolutions.verifies(sixtyFive, level: level))
        #expect(!PolarSolutions.verifies(sixtySix, level: level))
        let overlong: Reconciled = PolarSolutions.reconcile([sixtyFive], catalog: curriculum)
        #expect(overlong.kept.isEmpty && overlong.dropped == 1)
        let longest: Reconciled = PolarSolutions.reconcile([fits], catalog: curriculum)
        #expect(longest.kept == [fits] && longest.dropped == 0)
        let twice: Reconciled = PolarSolutions.reconcile([sixtySix, fits], catalog: curriculum)
        #expect(twice.kept == [fits] && twice.dropped == 1)
        // Wrong moves, an unknown level, a missing commit, an empty list, a second solution of the same level.
        let honest: PolarKeptSolution = PolarKeptSolution(level: "pw-021", actions: Self.witness21, moves: 3)
        let wrongMoves: PolarKeptSolution = PolarKeptSolution(level: "pw-021", actions: Self.witness21, moves: 4)
        let unknown: PolarKeptSolution = PolarKeptSolution(level: "pw-999", actions: Self.witness21, moves: 3)
        let noCommit: PolarKeptSolution = PolarKeptSolution(level: "pw-021", actions: Array(Self.witness21.prefix(3)),
                                                            moves: 3)
        let empty: PolarKeptSolution = PolarKeptSolution(level: "pw-021", actions: [], moves: 0)
        #expect(PolarSolutions.verifies(honest, level: level))
        for broken in [wrongMoves, noCommit, empty] {
            #expect(!PolarSolutions.verifies(broken, level: level), "\(broken.actions.count) \(broken.moves)")
        }
        let mixed: Reconciled = PolarSolutions.reconcile([wrongMoves, unknown, noCommit, empty, honest, honest],
                                                         catalog: curriculum)
        #expect(mixed.kept == [honest] && mixed.dropped == 5)
    }

    // MARK: - Encoding

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        #expect(try Self.json(Action.step(control: "lens0.twist", direction: 1, tick: 1))
                    == #"{"step":{"control":"lens0.twist","direction":1,"tick":1}}"#)
        #expect(try Self.json(Action.commit(tick: 2)) == #"{"commit":{"tick":2}}"#)
        #expect(try Self.json(Action.step(control: "lens3.amplitude", direction: -1, tick: 14))
                    == #"{"step":{"control":"lens3.amplitude","direction":-1,"tick":14}}"#)
        let actions: [Action] = [
            .step(control: "lens0.twist", direction: -1, tick: 1),
            .step(control: "lens0.twist", direction: -1, tick: 2), .commit(tick: 3),
        ]
        let kept: PolarKeptSolution = PolarKeptSolution(level: "pw-001", actions: actions, moves: 2)
        let text: String = try Self.json(kept)
        let expected: String = #"{"actions":[{"step":{"control":"lens0.twist","direction":-1,"tick":1}},"#
            + #"{"step":{"control":"lens0.twist","direction":-1,"tick":2}},{"commit":{"tick":3}}],"#
            + #""level":"pw-001","moves":2}"#
        #expect(text == expected)
        let decoded: PolarKeptSolution = try JSONDecoder().decode(PolarKeptSolution.self, from: Data(text.utf8))
        #expect(decoded == kept)
        #expect(PolarSolutions.verifies(kept, level: try Plays.entry("pw-001").level))
    }

    // MARK: - The whole catalog

    @Test func everyCatalogWitnessIsKeptAndVerifies() throws {
        let curriculum: PolarCurriculum = try Plays.loaded.get()
        var kept: [PolarKeptSolution] = []
        var verified: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Plays.witnessSolve(entry)
            let solution: PolarKeptSolution = try Self.solution(entry.level, actions)
            let expected: PolarKeptSolution = PolarKeptSolution(level: entry.level.id, actions: actions,
                                                                moves: entry.moves.count)
            #expect(solution == expected, "\(entry.level.id)")
            #expect(solution.actions.count <= 13, "\(entry.level.id): at most 12 steps and the commit")
            if PolarSolutions.verifies(solution, level: entry.level) { verified += 1 }
            KeptSolutions.merge(solution, into: &kept)
        }
        print("PROBE kept-witnesses \(verified)/\(curriculum.entries.count)")
        #expect(verified == 100 && curriculum.entries.count == 100)
        let result: Reconciled = PolarSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept.count == 100 && result.dropped == 0)
        #expect(result.kept == kept)
    }
}
