// PhasePrismSolutionsTests — feature R03-G08-08 T-R03G0808-018 (agent E) (FR-R03G0808-005, 006, 011; US3;
// clarification "Kept solution"; counterexample 3; research D2; contracts/persistence.md). Written before the code it
// proves (agent C's `PhasePrismAction: TraceableAction`, `PrismKeptSolution`, `PrismTrace` and `PrismSolutions`).
// - The trace (`PrismTrace`, the shared `ActionTrace`) keeps the effective turns since the last restart across turns,
//   undo, redo, restart and failed commits; ticks are renumbered 1 … n; the kept solution replays to a solve
//   (`PrismSolutions.verifies`). A play restored from a save keeps no solution (its trace never saw the turns before
//   the restore).
// - A failed commit records nothing in the play (R03-G08-01 clarification 1): an undo right after it undoes the turn
//   before it, and a redo after it redoes the turn undone before it. `failedCommitThenUndoOrRedoMirrorsThePlay`
//   requires the kept solution to be the play's own effective turns in those two cases too (see the note there).
// - The keep rule through the shared `KeptSolutions` on pp-021: a 5-move solve is kept, then a 3-move solve keeps 3; a
//   later 5 keeps 3; a 3-move tie keeps the older. Every pp-021 solve spends an odd number of moves (its two
//   adjustable chambers turn on rings of 4, so every turn changes the parity of the distance from its one solution
//   [2, 2], 3 turns from the start), so the "later 4" of the task cannot be played there; it is shown as "one more
//   than the best" on pp-081, whose packet turns on a ring of 3 harmonics ([1, 2, 4]): 10, then 8 keeps 8; a later 9
//   keeps 8; an 8-move tie keeps the older.
// - Counterexample 3: pp-041's witness kept for pp-001 is refused by the replay (its first action, a harmonic turn of
//   packet 0, is `harmonicLocked` on pp-001, whose packet has one allowed harmonic) and reconciliation drops it with
//   count 1. That the level stays solved belongs to the save, which holds the progress (Scene suite, the save tests);
//   here the reconciliation is shown to touch only the kept list.
// - A stored solution of 65 or 66 actions is dropped; one of exactly 64 is kept. Wrong move counts, unknown levels, a
//   missing commit, an empty list and a second solution of the same level are dropped.
// - Kept actions encode as the action's own synthesized JSON with sorted keys
//   (`{"phase":{"chamber":0,"direction":1,"tick":1}}`, `{"commit":{"tick":2}}`); `commit(tick:)` gives `.commit`.
// - 100 of 100 catalog witnesses, played and traced, give a kept solution that verifies, and reconcile with none
//   dropped. Prints `PROBE kept-witnesses 100/100`.
// Catalog facts used (Core/Resources/PhasePrismCurriculum.json, 2026-12-11; re-checked where relied on): pp-001 one
// adjustable chamber at phase 1, packet allowed [1], budget 5, witness [chamber.0 +1]; pp-021 chambers at [0, 1],
// budget 6, witness [chamber.0 +1] × 2 [chamber.1 +1], one solution [2, 2]; pp-041 witness [harmonic.0 +1]
// [chamber.1 +1] [chamber.2 +1] × 2; pp-081 budget 10, packet 0 at 4 of [1, 2, 4], an 8-turn witness starting
// harmonic.0 −1, chamber.0 −1, one solution. Budgets reach 12, witnesses 10 turns.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismSolutionsTests {
    typealias Action = PhasePrismAction
    typealias Play = PhasePrismPlay
    typealias State = PrismPlayState
    typealias Level = PhasePrismLevel
    typealias Plays = PrismCatalogPlays
    typealias Reconciled = (kept: [PrismKeptSolution], dropped: Int)

    /// The result of driving a play and a trace with the same actions.
    struct Driven: Sendable {
        let play: Play
        let trace: PrismTrace
        let refused: Int
        /// The index and reason of the first refused action, if any.
        let firstRefusal: (index: Int, reason: PrismRejectReason)?
    }

    /// Applies `actions` to a fresh play of `level`, recording each accepted one in a trace (as the session does).
    static func drive(_ level: Level, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var trace: PrismTrace = PrismTrace()
        var refused: Int = 0
        var first: (index: Int, reason: PrismRejectReason)? = nil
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
    static func solution(_ level: Level, _ actions: [Action]) throws -> PrismKeptSolution {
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

    /// A phase turn of `chamber` by `direction` at tick 0 (numbered by ``renumbered(_:)``).
    static func p(_ chamber: Int, _ direction: Int) -> Action {
        .phase(chamber: chamber, direction: direction, tick: 0)
    }

    /// A harmonic turn of `packet` by `direction` at tick 0.
    static func h(_ packet: Int, _ direction: Int) -> Action {
        .harmonic(packet: packet, direction: direction, tick: 0)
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

    /// pp-021's witness as a kept solution: chamber 0 +1 twice, chamber 1 +1, commit.
    static let witness21: [Action] = [
        .phase(chamber: 0, direction: 1, tick: 1), .phase(chamber: 0, direction: 1, tick: 2),
        .phase(chamber: 1, direction: 1, tick: 3), .commit(tick: 4),
    ]

    /// Checks the pp-021 facts the trace tests rely on.
    static func level21() throws -> Level {
        let entry: PrismCurriculumEntry = try Plays.entry("pp-021")
        let level: Level = entry.level
        #expect(level.budget == 6 && level.chambers.count == 2 && entry.solutionCount == 1)
        #expect(level.startSetting == Plays.setting([0, 1], [1]) && entry.target == Plays.setting([2, 2], [1]))
        #expect(Plays.witnessSolve(entry) == witness21, "pp-021's witness")
        return level
    }

    /// Checks the pp-081 facts the keep-rule test relies on.
    static func entry81() throws -> PrismCurriculumEntry {
        let entry: PrismCurriculumEntry = try Plays.entry("pp-081")
        #expect(entry.level.budget == 10 && entry.moves.count == 8 && entry.solutionCount == 1)
        #expect(entry.level.packets[0].allowed == [1, 2, 4] && entry.level.packets[0].harmonic == 4)
        #expect(entry.moves.first == PrismMove(variable: .harmonic(packet: 0), direction: -1), "pp-081's first turn")
        return entry
    }

    // MARK: - Trace

    @Test func traceKindsAndRenumbering() {
        let cases: [(Action, TraceKind)] = [
            (.phase(chamber: 0, direction: 1, tick: 7), .move), (.harmonic(packet: 2, direction: -1, tick: 7), .move),
            (.undo(tick: 8), .undo), (.redo(tick: 9), .redo), (.restart(tick: 10), .restart),
            (.commit(tick: 11), .commit),
        ]
        for (action, kind) in cases {
            #expect(action.traceKind == kind, "\(action)")
            #expect(action.renumbered(tick: 3).tick == 3, "\(action)")
            #expect(action.renumbered(tick: 3).control == action.control, "\(action) keeps its control")
        }
        #expect(Action.phase(chamber: 2, direction: -1, tick: 7).renumbered(tick: 1)
                    == .phase(chamber: 2, direction: -1, tick: 1), "chamber and direction kept")
        #expect(Action.harmonic(packet: 1, direction: 1, tick: 7).renumbered(tick: 2)
                    == .harmonic(packet: 1, direction: 1, tick: 2), "packet and direction kept")
        #expect(Action.undo(tick: 8).renumbered(tick: 1) == .undo(tick: 1))
        #expect(Action.redo(tick: 9).renumbered(tick: 1) == .redo(tick: 1))
        #expect(Action.restart(tick: 10).renumbered(tick: 1) == .restart(tick: 1))
        #expect(Action.commit(tick: 11).renumbered(tick: 4) == .commit(tick: 4))
        // The protocol's commit(tick:) is the enum's commit case.
        let commit: Action = Action.commit(tick: 5)
        #expect(commit.traceKind == .commit && commit.control == "commit" && commit.tick == 5)
        var isCommit: Bool = false
        if case .commit(let tick) = commit { isCommit = tick == 5 }
        #expect(isCommit)
    }

    @Test func traceKeepsTheEffectiveTurns() throws {
        let level: Level = try Self.level21()
        // A wrong turn and a failed commit (the lit trap), cleared by a restart; a turn of chamber 0 and one of chamber
        // 1, the second undone, redone and undone again; a failed commit that stays; then the solving turns and the
        // commit.
        let actions: [Action] = Self.renumbered([
            Self.p(1, -1), Self.c, Self.restart,
            Self.p(0, 1), Self.p(1, 1), Self.u, Self.r, Self.u, Self.c,
            Self.p(0, 1), Self.p(1, 1), Self.c,
        ])
        #expect(actions.count == 12 && actions[11] == .commit(tick: 12))
        // The two early commits fail (pp-021 has one solution, [2, 2]).
        let first: State = try Plays.played(level, Array(actions.prefix(2))).state
        let second: State = try Plays.played(level, Array(actions.prefix(9))).state
        #expect(Plays.isTrapLit(first.outcome) && first.moves == 1, "\(first.outcome.canonicalText)")
        var failed: Bool = false
        if case .failedCommit = second.outcome { failed = true }
        #expect(failed && second.moves == 1, "\(second.outcome.canonicalText)")
        let driven: Driven = Self.drive(level, actions)
        #expect(driven.refused == 0)
        #expect(driven.play.state.outcome == .solved && driven.play.state.moves == 3)
        let kept: PrismKeptSolution = try Self.solution(level, actions)
        #expect(kept == PrismKeptSolution(level: "pp-021", actions: Self.witness21, moves: 3))
        for (index, action) in kept.actions.enumerated() { #expect(action.tick == index + 1) }
        #expect(PrismSolutions.verifies(kept, level: level))
        // An undone restart brings back the turn before it; that turn is then a move of the solution too.
        let kept2: PrismKeptSolution = try Self.solution(level, Self.renumbered([
            Self.p(1, 1), Self.restart, Self.u, Self.p(0, 1), Self.p(0, 1), Self.c,
        ]))
        let expected2: [Action] = Self.renumbered([Self.p(1, 1), Self.p(0, 1), Self.p(0, 1), Self.c])
        #expect(kept2 == PrismKeptSolution(level: "pp-021", actions: expected2, moves: 3))
        #expect(PrismSolutions.verifies(kept2, level: level))
        // A turn and its reverse both count as moves.
        let kept3: PrismKeptSolution = try Self.solution(level, Self.renumbered([
            Self.p(0, 1), Self.p(0, -1), Self.p(0, 1), Self.p(0, 1), Self.p(1, 1), Self.c,
        ]))
        #expect(kept3.moves == 5 && kept3.actions.count == 6)
        #expect(PrismSolutions.verifies(kept3, level: level))
    }

    @Test func traceKeepsHarmonicTurns() throws {
        let entry: PrismCurriculumEntry = try Plays.entry("pp-041")
        let witness: [PrismMove] = [
            PrismMove(variable: .harmonic(packet: 0), direction: 1), PrismMove(variable: .chamber(1), direction: 1),
            PrismMove(variable: .chamber(2), direction: 1), PrismMove(variable: .chamber(2), direction: 1),
        ]
        #expect(entry.moves == witness, "pp-041's witness")
        // The harmonic turn undone and redone stays in the solution.
        let actions: [Action] = Self.renumbered([
            Self.h(0, 1), Self.u, Self.r, Self.p(1, 1), Self.p(2, 1), Self.p(2, 1), Self.c,
        ])
        let kept: PrismKeptSolution = try Self.solution(entry.level, actions)
        #expect(kept == PrismKeptSolution(level: "pp-041", actions: Plays.witnessSolve(entry), moves: 4))
        #expect(PrismSolutions.verifies(kept, level: entry.level))
    }

    /// Note for the lead (written before the code): the play's commit records no snapshot (R03-G08-01 clarification
    /// 1), while the shared `ActionTrace` pushes every `.commit` and clears its redo list. If Prism's commit is traced
    /// as `.commit`, an undo right after a failed commit pops the commit from the trace but the turn from the play, and
    /// a redo after a failed commit finds the trace's redo list cleared while the play's is intact; the trace then
    /// counts other moves than the play and the solve is not kept. This test requires the kept solution in both
    /// cases.
    @Test func failedCommitThenUndoOrRedoMirrorsThePlay() throws {
        let level: Level = try Self.level21()
        // A turn, a failed commit, an undo (back to the start), then the witness.
        let undoActions: [Action] = Self.renumbered([
            Self.p(0, 1), Self.c, Self.u, Self.p(0, 1), Self.p(0, 1), Self.p(1, 1), Self.c,
        ])
        let undone: Driven = Self.drive(level, undoActions)
        #expect(undone.refused == 0)
        #expect(undone.play.state.outcome == .solved && undone.play.state.moves == 3, "the play undid the turn")
        let undoKept: PrismKeptSolution? = undone.trace.solution(level: "pp-021", movesSpent: 3)
        #expect(undoKept == PrismKeptSolution(level: "pp-021", actions: Self.witness21, moves: 3))
        // A turn undone, a failed commit at the start, a redo (the turn again), then the rest of the witness.
        let redoActions: [Action] = Self.renumbered([
            Self.p(0, 1), Self.u, Self.c, Self.r, Self.p(0, 1), Self.p(1, 1), Self.c,
        ])
        let redone: Driven = Self.drive(level, redoActions)
        #expect(redone.refused == 0)
        #expect(redone.play.state.outcome == .solved && redone.play.state.moves == 3, "the play redid the turn")
        let redoKept: PrismKeptSolution? = redone.trace.solution(level: "pp-021", movesSpent: 3)
        #expect(redoKept == PrismKeptSolution(level: "pp-021", actions: Self.witness21, moves: 3))
    }

    @Test func traceGivesNoSolutionAcrossARestore() throws {
        let level: Level = try Self.level21()
        let driven: Driven = Self.drive(level, [.phase(chamber: 0, direction: 1, tick: 1)])
        #expect(driven.play.state.outcome == .open)
        // The trace does not judge (the caller checks the solve); it refuses a moves count it did not see.
        #expect(driven.trace.solution(level: "pp-021", movesSpent: driven.play.state.moves + 1) == nil)
        #expect(PrismTrace() == PrismTrace())
        // pp-021 restored after its first 2 witness turns and solved by the third: the trace saw 1 of 3.
        let saved: State = try Plays.played(level, Array(Self.witness21.prefix(2))).state
        var play: Play = try #require(Play(level: level, restoring: saved))
        var trace: PrismTrace = PrismTrace()
        for action in Self.witness21.suffix(2) {
            if case .success = play.apply(action) { trace.record(action) } else { Issue.record("\(action) refused") }
        }
        #expect(play.state.outcome == .solved && play.state.moves == 3)
        #expect(trace.solution(level: "pp-021", movesSpent: play.state.moves) == nil)
    }

    // MARK: - Keep rule

    @Test func keepRuleOnPp021TakesFewerMovesAndATieKeepsTheOld() throws {
        let level: Level = try Self.level21()
        let five: PrismKeptSolution = try Self.solution(level, Self.renumbered([
            Self.p(0, 1), Self.p(0, -1), Self.p(0, 1), Self.p(0, 1), Self.p(1, 1), Self.c,
        ]))
        let three: PrismKeptSolution = try Self.solution(level, Self.witness21)
        let laterFive: PrismKeptSolution = try Self.solution(level, Self.renumbered([
            Self.p(1, 1), Self.p(1, -1), Self.p(1, 1), Self.p(0, 1), Self.p(0, 1), Self.c,
        ]))
        let tieThree: PrismKeptSolution = try Self.solution(level, Self.renumbered([
            Self.p(1, 1), Self.p(0, 1), Self.p(0, 1), Self.c,
        ]))
        #expect(five.moves == 5 && three.moves == 3 && laterFive.moves == 5 && tieThree.moves == 3)
        #expect(tieThree != three && laterFive != five)
        var kept: [PrismKeptSolution] = []
        #expect(KeptSolutions.merge(five, into: &kept))
        #expect(kept == [five])
        #expect(KeptSolutions.merge(three, into: &kept))
        #expect(kept == [three])
        #expect(!KeptSolutions.merge(laterFive, into: &kept))
        #expect(kept == [three])
        #expect(!KeptSolutions.merge(tieThree, into: &kept))
        #expect(kept == [three], "a tie keeps the older")
        #expect(KeptSolutions.keeps(three, over: nil) && !KeptSolutions.keeps(three, over: three))
        for solution in [five, three, laterFive, tieThree] {
            #expect(PrismSolutions.verifies(solution, level: level))
        }
    }

    @Test func keepRuleOneMoreThanTheBestOnPp081() throws {
        let entry: PrismCurriculumEntry = try Self.entry81()
        let level: Level = entry.level
        let rest: [Action] = Array(Plays.witnessTurns(entry).dropFirst())
        // Eight: the witness. Nine: the harmonic turned +1 twice on its ring of 3 (4 → 1 → 2) instead of −1 once.
        // Ten: the witness with a chamber 0 +1/−1 pair before the commit. Tie: the harmonic turn moved to the end.
        let eight: PrismKeptSolution = try Self.solution(level, Plays.witnessSolve(entry))
        var nineActions: [Action] = [Self.h(0, 1), Self.h(0, 1)]
        nineActions.append(contentsOf: rest)
        nineActions.append(Self.c)
        let nine: PrismKeptSolution = try Self.solution(level, Self.renumbered(nineActions))
        var tenActions: [Action] = Plays.witnessTurns(entry)
        tenActions.append(contentsOf: [Self.p(0, 1), Self.p(0, -1), Self.c])
        let ten: PrismKeptSolution = try Self.solution(level, Self.renumbered(tenActions))
        var tieActions: [Action] = rest
        tieActions.append(contentsOf: [Self.h(0, -1), Self.c])
        let tie: PrismKeptSolution = try Self.solution(level, Self.renumbered(tieActions))
        #expect(eight.moves == 8 && nine.moves == 9 && ten.moves == 10 && tie.moves == 8 && tie != eight)
        var kept: [PrismKeptSolution] = []
        #expect(KeptSolutions.merge(ten, into: &kept))
        #expect(KeptSolutions.merge(eight, into: &kept))
        #expect(kept == [eight])
        #expect(!KeptSolutions.merge(nine, into: &kept), "a later one more than the best keeps the best")
        #expect(!KeptSolutions.merge(tie, into: &kept))
        #expect(kept == [eight], "a tie keeps the older")
        for solution in [eight, nine, ten, tie] {
            #expect(PrismSolutions.verifies(solution, level: level))
        }
    }

    // MARK: - Reconciliation

    @Test func counterexample3IsDroppedWithCountOne() throws {
        let curriculum: PrismCurriculum = try Plays.loaded.get()
        let one: Level = try Plays.entry("pp-001").level
        let fortyOne: PrismCurriculumEntry = try Plays.entry("pp-041")
        #expect(one.packets.count == 1 && one.packets[0].allowed == [1])
        let stale: PrismKeptSolution = PrismKeptSolution(level: "pp-001", actions: Plays.witnessSolve(fortyOne),
                                                         moves: fortyOne.moves.count)
        #expect(!PrismSolutions.verifies(stale, level: one))
        let driven: Driven = Self.drive(one, stale.actions)
        #expect(driven.firstRefusal?.index == 0 && driven.firstRefusal?.reason == .harmonicLocked)
        // The same actions are pp-041's own solution.
        let own: PrismKeptSolution = PrismKeptSolution(level: "pp-041", actions: stale.actions, moves: stale.moves)
        #expect(PrismSolutions.verifies(own, level: fortyOne.level))
        let honest: PrismKeptSolution = try Self.solution(try Self.level21(), Self.witness21)
        let result: Reconciled = PrismSolutions.reconcile([stale, honest], catalog: curriculum)
        #expect(result.kept == [honest] && result.dropped == 1)
        // The kept list is the only thing reconciled: the honest solution is unchanged.
        #expect(result.kept.first?.actions == Self.witness21 && result.kept.first?.moves == 3)
    }

    @Test func overlongAndBrokenSolutionsAreDropped() throws {
        let curriculum: PrismCurriculum = try Plays.loaded.get()
        let level: Level = try Self.level21()
        // 64 actions: a turn, 30 undo/redo pairs, the other two witness turns and the commit.
        var long: [Action] = [Self.p(0, 1)]
        for _ in 0..<30 { long.append(contentsOf: [Self.u, Self.r]) }
        long.append(contentsOf: [Self.p(0, 1), Self.p(1, 1), Self.c])
        let sixtyFour: [Action] = Self.renumbered(long)
        #expect(sixtyFour.count == KeptSolutions.maxActions)
        let fits: PrismKeptSolution = PrismKeptSolution(level: "pp-021", actions: sixtyFour, moves: 3)
        #expect(PrismSolutions.verifies(fits, level: level))
        // 65 actions: a restart at the start first. 66 actions: one more undo/redo pair.
        var sixtyFiveActions: [Action] = [Self.restart]
        sixtyFiveActions.append(contentsOf: long)
        let sixtyFive: PrismKeptSolution = PrismKeptSolution(level: "pp-021",
                                                             actions: Self.renumbered(sixtyFiveActions), moves: 3)
        var sixtySixActions: [Action] = [Self.p(0, 1), Self.u, Self.r]
        sixtySixActions.append(contentsOf: long.dropFirst())
        let sixtySix: PrismKeptSolution = PrismKeptSolution(level: "pp-021",
                                                            actions: Self.renumbered(sixtySixActions), moves: 3)
        #expect(sixtyFive.actions.count == 65 && sixtySix.actions.count == 66)
        #expect(!PrismSolutions.verifies(sixtyFive, level: level) && !PrismSolutions.verifies(sixtySix, level: level))
        let overlong: Reconciled = PrismSolutions.reconcile([sixtyFive], catalog: curriculum)
        #expect(overlong.kept.isEmpty && overlong.dropped == 1)
        let longest: Reconciled = PrismSolutions.reconcile([fits], catalog: curriculum)
        #expect(longest.kept == [fits] && longest.dropped == 0)
        let twice: Reconciled = PrismSolutions.reconcile([sixtySix, fits], catalog: curriculum)
        #expect(twice.kept == [fits] && twice.dropped == 1)
        // Wrong moves, an unknown level, a missing commit, an empty list, a second solution of the same level.
        let honest: PrismKeptSolution = PrismKeptSolution(level: "pp-021", actions: Self.witness21, moves: 3)
        let wrongMoves: PrismKeptSolution = PrismKeptSolution(level: "pp-021", actions: Self.witness21, moves: 4)
        let unknown: PrismKeptSolution = PrismKeptSolution(level: "pp-999", actions: Self.witness21, moves: 3)
        let noCommit: PrismKeptSolution = PrismKeptSolution(level: "pp-021", actions: Array(Self.witness21.prefix(3)),
                                                            moves: 3)
        let empty: PrismKeptSolution = PrismKeptSolution(level: "pp-021", actions: [], moves: 0)
        #expect(PrismSolutions.verifies(honest, level: level))
        for broken in [wrongMoves, noCommit, empty] {
            #expect(!PrismSolutions.verifies(broken, level: level), "\(broken.actions.count) \(broken.moves)")
        }
        let mixed: Reconciled = PrismSolutions.reconcile([wrongMoves, unknown, noCommit, empty, honest, honest],
                                                         catalog: curriculum)
        #expect(mixed.kept == [honest] && mixed.dropped == 5)
    }

    // MARK: - Encoding

    @Test func keptActionsEncodeAsTheActionsOwnJSON() throws {
        #expect(try Self.json(Action.phase(chamber: 0, direction: 1, tick: 1))
                    == #"{"phase":{"chamber":0,"direction":1,"tick":1}}"#)
        #expect(try Self.json(Action.commit(tick: 2)) == #"{"commit":{"tick":2}}"#)
        #expect(try Self.json(Action.harmonic(packet: 0, direction: -1, tick: 2))
                    == #"{"harmonic":{"direction":-1,"packet":0,"tick":2}}"#)
        let kept: PrismKeptSolution = PrismKeptSolution(
            level: "pp-001", actions: [.phase(chamber: 0, direction: 1, tick: 1), .commit(tick: 2)], moves: 1)
        let text: String = try Self.json(kept)
        let expected: String = #"{"actions":[{"phase":{"chamber":0,"direction":1,"tick":1}},"#
            + #"{"commit":{"tick":2}}],"level":"pp-001","moves":1}"#
        #expect(text == expected)
        let decoded: PrismKeptSolution = try JSONDecoder().decode(PrismKeptSolution.self, from: Data(text.utf8))
        #expect(decoded == kept)
        #expect(PrismSolutions.verifies(kept, level: try Plays.entry("pp-001").level))
    }

    // MARK: - The whole catalog

    @Test func everyCatalogWitnessIsKeptAndVerifies() throws {
        let curriculum: PrismCurriculum = try Plays.loaded.get()
        var kept: [PrismKeptSolution] = []
        var verified: Int = 0
        for entry in curriculum.entries {
            let actions: [Action] = Plays.witnessSolve(entry)
            let solution: PrismKeptSolution = try Self.solution(entry.level, actions)
            let expected: PrismKeptSolution = PrismKeptSolution(level: entry.level.id, actions: actions,
                                                                moves: entry.moves.count)
            #expect(solution == expected, "\(entry.level.id)")
            #expect(solution.actions.count <= 13, "\(entry.level.id): at most 12 turns and the commit")
            if PrismSolutions.verifies(solution, level: entry.level) { verified += 1 }
            KeptSolutions.merge(solution, into: &kept)
        }
        print("PROBE kept-witnesses \(verified)/\(curriculum.entries.count)")
        #expect(verified == 100 && curriculum.entries.count == 100)
        let result: Reconciled = PrismSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept.count == 100 && result.dropped == 0)
        #expect(result.kept == kept)
    }
}
