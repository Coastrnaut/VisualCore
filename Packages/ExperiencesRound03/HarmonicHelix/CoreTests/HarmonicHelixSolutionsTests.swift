// HarmonicHelixSolutionsTests — feature R03-G01-08 T-R03G0108-005 and T-R03G0108-014 (agent C) (FR-R03G0108-002,
// 005, 006; SC-R03G0108-004; clarifications 1 and 4; research D2, D5; contracts/persistence.md). Written before the
// code it proves.
// - The checked play restore `HarmonicHelixPlay(level:restoring:)` accepts the play states of the 12 saved states of
//   US1 (each built here by playing the catalog level) and refuses counterexample 1 (hh-002 claimed solved at its start
//   dials: status mismatch), counterexample 2 (33 moves spent on hh-097, budget 32), steps out of range, a wrong steps
//   count, a wrong level fingerprint, a negative last tick and a failure the rules do not give; a restored play starts
//   with empty undo and redo, and an action below the stored last tick is refused `staleTick`.
// - The trace recorder keeps the effective actions (an undone action dropped, a redone one kept, a restart clearing,
//   a blocked commit ignored), renumbers the ticks 1 … n and the trace replays to a solve.
// - The keep rule: hh-005 solved in 6 then 4 keeps 4; a later 5 keeps 4; a later different 4 keeps the first 4.
// - Reconciliation: counterexample 3 (hh-006's solution kept for hh-005) is dropped with count 1; a trace of 65
//   actions is dropped while one of exactly 64 is kept; a wrong move count and an unknown level are dropped.
// Levels come from the bundled catalog (R03-G01-03). Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixSolutionsTests {
    typealias Action = HarmonicHelixAction
    typealias Play = HarmonicHelixPlay
    typealias State = HarmonicHelixState

    enum TestError: Error, Sendable {
        case missing(String)
        case refused(String)
        case unexpected(String)
    }

    /// One named play state of the 12 saved states of US1 and its level.
    struct NamedPlay: Sendable {
        let name: String
        let level: HarmonicHelixLevel
        let state: State
    }

    /// The result of driving a play and a recorder with the same actions.
    struct Driven: Sendable {
        let play: Play
        let recorder: HelixTraceRecorder
        let refused: Int
    }

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<HelixCurriculum, HelixCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<HelixCurriculum, HelixCurriculumError> {
        do {
            return .success(try HelixCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> HelixCurriculumEntry {
        let curriculum: HelixCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The catalog level `id`.
    static func level(_ id: String) throws -> HarmonicHelixLevel {
        try entry(id).level
    }

    /// The start steps of `level`.
    static func starts(_ level: HarmonicHelixLevel) -> [Int] {
        var steps: [Int] = []
        for dial in level.dials { steps.append(dial.start) }
        return steps
    }

    /// Applies `actions` to a fresh play of `level`; throws on the first refusal.
    static func played(_ level: HarmonicHelixLevel, _ actions: [Action]) throws -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                throw TestError.refused("\(level.id) \(action): \(rejection.reason)")
            }
        }
        return play
    }

    /// The witness of `entry` as dial sets (one per dial whose target differs from its start) at ticks
    /// `firstTick`, `firstTick` + 1, … and the commit after them.
    static func witnessSets(_ entry: HelixCurriculumEntry, firstTick: Int) -> [Action] {
        var actions: [Action] = []
        var tick: Int = firstTick
        for index in 0..<entry.level.dials.count where entry.target[index] != entry.level.dials[index].start {
            actions.append(.set(dial: index, step: entry.target[index], tick: tick))
            tick += 1
        }
        actions.append(.commit(tick: tick))
        return actions
    }

    /// Throws unless `steps` does not solve `level` (the states below rely on it).
    static func requireUnsolved(_ level: HarmonicHelixLevel, _ steps: [Int]) throws {
        if HarmonicHelixField.judge(level, steps: steps).isSolved {
            throw TestError.unexpected("\(level.id) \(steps) solves; pick other steps")
        }
    }

    /// The play states of the 12 saved states of US1, built by playing catalog levels. The settings-only states and
    /// the save made while watching hold the play they were made from (settings and watching are not play state).
    static func namedPlays() throws -> [NamedPlay] {
        let one: HarmonicHelixLevel = try level("hh-001")
        let five: HelixCurriculumEntry = try entry("hh-005")
        let last: HelixCurriculumEntry = try entry("hh-100")
        let mid: HarmonicHelixLevel = try level("hh-023")
        try requireUnsolved(one, [8])
        try requireUnsolved(one, [9])
        var out: [Action] = []
        for tick in 1...one.budget { out.append(.set(dial: 0, step: 8, tick: tick)) }
        out.append(.commit(tick: one.budget + 1))
        // "dial 2" of the spec is the second dial (index 1); hh-023 has two dials of 16 steps.
        let midActions: [Action] = [.turn(dial: 0, by: 1, tick: 1), .turn(dial: 0, by: 1, tick: 2),
                                    .set(dial: 1, step: 7, tick: 3), .turn(dial: 0, by: -1, tick: 4)]
        let solvedActions: [Action] = [.set(dial: 0, step: 5, tick: 1), .commit(tick: 2)]
        var restartActions: [Action] = solvedActions
        restartActions.append(.restart(tick: 3))
        let fresh: State = Play(level: one).state
        let keptFive: State = try played(five.level, witnessSets(five, firstTick: 1)).state
        var plays: [NamedPlay] = []
        plays.append(NamedPlay(name: "fresh", level: one, state: fresh))
        plays.append(NamedPlay(name: "mid-hh-023", level: mid, state: try played(mid, midActions).state))
        plays.append(NamedPlay(name: "out-of-moves", level: one, state: try played(one, out).state))
        let blocked: [Action] = [.turn(dial: 0, by: 1, tick: 1), .commit(tick: 2)]
        plays.append(NamedPlay(name: "blocked", level: one, state: try played(one, blocked).state))
        plays.append(NamedPlay(name: "solved", level: one, state: try played(one, solvedActions).state))
        plays.append(NamedPlay(name: "restarted", level: one, state: try played(one, restartActions).state))
        plays.append(NamedPlay(name: "kept-five", level: five.level, state: keptFive))
        let lastState: State = try played(last.level, witnessSets(last, firstTick: 1)).state
        plays.append(NamedPlay(name: "all-100", level: last.level, state: lastState))
        plays.append(NamedPlay(name: "tutorial-off", level: one, state: fresh))
        plays.append(NamedPlay(name: "clues-on", level: one, state: fresh))
        plays.append(NamedPlay(name: "clues-off", level: one, state: fresh))
        plays.append(NamedPlay(name: "watch-left", level: five.level, state: keptFive))
        return plays
    }

    /// A state of the given values (the memberwise initialiser).
    static func state(_ level: HarmonicHelixLevel, steps: [Int], moves: Int, tick: Int,
                      status: HelixStatus) -> State {
        State(levelFingerprint: level.fingerprint, steps: steps, movesSpent: moves, lastTick: tick, status: status)
    }

    /// Drives a fresh play of `level` and a recorder with `actions`: every accepted action is recorded with the
    /// state it gave; refused actions are counted and not recorded.
    static func drive(_ level: HarmonicHelixLevel, _ actions: [Action]) -> Driven {
        var play: Play = Play(level: level)
        var recorder: HelixTraceRecorder = HelixTraceRecorder()
        var refused: Int = 0
        for action in actions {
            switch play.apply(action) {
            case .success(let state): recorder.record(action, accepted: state)
            case .failure: refused += 1
            }
        }
        return Driven(play: play, recorder: recorder, refused: refused)
    }

    /// The kept solution of driving `actions` on `level`, which must end solved with every action accepted.
    static func solution(_ level: HarmonicHelixLevel, _ actions: [Action]) throws -> HelixKeptSolution {
        let driven: Driven = drive(level, actions)
        guard driven.refused == 0, driven.play.state.status == .solved else {
            throw TestError.unexpected("\(level.id): refused \(driven.refused), \(driven.play.state.status)")
        }
        guard let kept = driven.recorder.solution(level: level.id, solved: driven.play.state) else {
            throw TestError.missing("no solution recorded on \(level.id)")
        }
        return kept
    }

    /// Turns of dial 0 alternating +1 and −1 (`count` of them, from tick `firstTick`), then a set of dial 0 to
    /// `step` and a commit.
    static func wander(count: Int, startDelta: Int, step: Int) -> [Action] {
        var actions: [Action] = []
        var delta: Int = startDelta
        var tick: Int = 1
        for _ in 0..<count {
            actions.append(.turn(dial: 0, by: delta, tick: tick))
            delta = -delta
            tick += 1
        }
        actions.append(.set(dial: 0, step: step, tick: tick))
        actions.append(.commit(tick: tick + 1))
        return actions
    }

    // MARK: - Play restore (T-005)

    @Test func restoreAcceptsTheTwelvePlayStates() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        #expect(plays.count == 12)
        for named in plays {
            let restored: Play? = Play(level: named.level, restoring: named.state)
            #expect(restored != nil, "\(named.name) restores")
            guard var play = restored else { continue }
            #expect(play.state == named.state, "\(named.name) restores the same state")
            #expect(play.state.fingerprint == named.state.fingerprint, "\(named.name) fingerprint")
            // Undo and redo start empty after a restore.
            let tick: Int = named.state.lastTick
            let undo: Result<State, ActionRejected> = play.apply(.undo(tick: tick))
            #expect(undo == .failure(ActionRejected(reason: .nothingToUndo, cue: .none)), "\(named.name) undo")
            let redo: Result<State, ActionRejected> = play.apply(.redo(tick: tick))
            #expect(redo == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)), "\(named.name) redo")
            #expect(play.state == named.state, "\(named.name) unchanged by refused undo and redo")
        }
    }

    @Test func restoredPlayRefusesAStaleTick() throws {
        let plays: [NamedPlay] = try Self.namedPlays()
        var checked: Int = 0
        for named in plays where named.state.lastTick > 0 {
            guard var play = Play(level: named.level, restoring: named.state) else {
                Issue.record("\(named.name) does not restore")
                continue
            }
            // Restart passes the level-ended check, so the tick rule is what refuses it.
            let result: Result<State, ActionRejected> = play.apply(.restart(tick: named.state.lastTick - 1))
            #expect(result == .failure(ActionRejected(reason: .staleTick, cue: .none)), "\(named.name) stale")
            #expect(play.state == named.state)
            checked += 1
        }
        #expect(checked >= 6)
        // The mid-level state continues normally at its own tick.
        let mid: NamedPlay = try #require(plays.first { (named: NamedPlay) -> Bool in named.name == "mid-hh-023" })
        var play: Play = try #require(Play(level: mid.level, restoring: mid.state))
        let turn: Result<State, ActionRejected> = play.apply(.turn(dial: 0, by: 1, tick: mid.state.lastTick))
        if case .success(let next) = turn {
            #expect(next.movesSpent == 5)
        } else {
            Issue.record("a turn at the stored tick is accepted")
        }
    }

    @Test func restoreRefusesTheCounterexamplesAndBadStates() throws {
        let one: HarmonicHelixLevel = try Self.level("hh-001")
        let two: HarmonicHelixLevel = try Self.level("hh-002")
        let budget32: HarmonicHelixLevel = try Self.level("hh-097")
        #expect(budget32.budget == 32)
        // Counterexample 1: hh-002 claimed solved at its start dials.
        try Self.requireUnsolved(two, Self.starts(two))
        let claim: State = Self.state(two, steps: Self.starts(two), moves: 0, tick: 0, status: .solved)
        #expect(Play(level: two, restoring: claim) == nil, "status mismatch")
        // Counterexample 2: 33 moves spent on budget 32.
        let over: State = Self.state(budget32, steps: Self.starts(budget32), moves: 33, tick: 40, status: .playing)
        #expect(Play(level: budget32, restoring: over) == nil, "33 moves on budget 32")
        let atBudget: State = Self.state(budget32, steps: Self.starts(budget32), moves: 32, tick: 40,
                                         status: .playing)
        #expect(Play(level: budget32, restoring: atBudget) != nil, "32 moves on budget 32")
        // Steps out of range, a wrong steps count, negative moves.
        let high: State = Self.state(one, steps: [16], moves: 1, tick: 1, status: .playing)
        let low: State = Self.state(one, steps: [-1], moves: 1, tick: 1, status: .playing)
        let count: State = Self.state(one, steps: [8, 0], moves: 1, tick: 1, status: .playing)
        let negative: State = Self.state(one, steps: [8], moves: -1, tick: 1, status: .playing)
        #expect(Play(level: one, restoring: high) == nil, "step 16 of 16")
        #expect(Play(level: one, restoring: low) == nil, "step -1")
        #expect(Play(level: one, restoring: count) == nil, "two steps for one dial")
        #expect(Play(level: one, restoring: negative) == nil, "negative moves")
        // A wrong level fingerprint: hh-002's start state given to hh-001.
        let foreign: State = Play(level: two).state
        #expect(Play(level: one, restoring: foreign) == nil, "wrong level fingerprint")
        // A negative last tick.
        let tick: State = Self.state(one, steps: [8], moves: 0, tick: -1, status: .playing)
        #expect(Play(level: one, restoring: tick) == nil, "negative tick")
        // A failure the rules do not give: out of moves with moves left (a commit would block).
        try Self.requireUnsolved(one, [8])
        let early: State = Self.state(one, steps: [8], moves: 1, tick: 2, status: .failed(.noMovesLeft))
        #expect(Play(level: one, restoring: early) == nil, "noMovesLeft with moves left")
        let late: State = Self.state(one, steps: [8], moves: one.budget, tick: 9, status: .failed(.noMovesLeft))
        #expect(Play(level: one, restoring: late) != nil, "noMovesLeft at the budget")
    }

    // MARK: - Recorder (T-014)

    @Test func recorderKeepsTheEffectiveActions() throws {
        let five: HarmonicHelixLevel = try Self.level("hh-005")
        try Self.requireUnsolved(five, [14])
        // A blocked commit (ignored), a restart (clears), an undo and a redo (kept), then the solve.
        let actions: [Action] = [.turn(dial: 0, by: 1, tick: 1), .commit(tick: 2), .restart(tick: 3),
                                 .turn(dial: 0, by: -1, tick: 4), .turn(dial: 0, by: -1, tick: 5), .undo(tick: 6),
                                 .redo(tick: 7), .turn(dial: 0, by: -1, tick: 8), .commit(tick: 9)]
        let kept: HelixKeptSolution = try Self.solution(five, actions)
        let expected: [Action] = [.turn(dial: 0, by: -1, tick: 1), .turn(dial: 0, by: -1, tick: 2),
                                  .turn(dial: 0, by: -1, tick: 3), .commit(tick: 4)]
        #expect(kept == HelixKeptSolution(level: "hh-005", actions: expected, moves: 3))
        #expect(HelixSolutions.verifies(kept, level: five))
        // An undone set is dropped; the set that replaces it is kept.
        let undone: [Action] = [.set(dial: 0, step: 5, tick: 1), .undo(tick: 2), .set(dial: 0, step: 10, tick: 3),
                                .commit(tick: 4)]
        let second: HelixKeptSolution = try Self.solution(five, undone)
        let short: [Action] = [.set(dial: 0, step: 10, tick: 1), .commit(tick: 2)]
        #expect(second == HelixKeptSolution(level: "hh-005", actions: short, moves: 1))
        #expect(HelixSolutions.verifies(second, level: five))
    }

    @Test func recorderGivesNoSolutionBeforeASolve() throws {
        let five: HarmonicHelixLevel = try Self.level("hh-005")
        let driven: Driven = Self.drive(five, [.turn(dial: 0, by: 1, tick: 1)])
        #expect(driven.play.state.status == .playing)
        #expect(driven.recorder.solution(level: "hh-005", solved: driven.play.state) == nil)
        #expect(HelixTraceRecorder() == HelixTraceRecorder())
    }

    @Test func keepRuleTakesFewerMovesAndATieKeepsTheOld() throws {
        let five: HarmonicHelixLevel = try Self.level("hh-005")
        #expect(five.budget >= 6)
        let six: HelixKeptSolution = try Self.solution(five, Self.wander(count: 5, startDelta: 1, step: 10))
        let four: HelixKeptSolution = try Self.solution(five, Self.wander(count: 3, startDelta: 1, step: 10))
        let fiveMoves: HelixKeptSolution = try Self.solution(five, Self.wander(count: 4, startDelta: 1, step: 10))
        let otherFour: HelixKeptSolution = try Self.solution(five, Self.wander(count: 3, startDelta: -1, step: 10))
        #expect(six.moves == 6 && four.moves == 4 && fiveMoves.moves == 5 && otherFour.moves == 4)
        #expect(four != otherFour)
        #expect(HelixSolutions.keeps(six, over: nil))
        #expect(HelixSolutions.keeps(four, over: six))
        #expect(!HelixSolutions.keeps(fiveMoves, over: four))
        #expect(!HelixSolutions.keeps(otherFour, over: four), "a tie keeps the old")
        var kept: HelixKeptSolution? = nil
        let sequence: [HelixKeptSolution] = [six, four, fiveMoves, otherFour]
        for candidate in sequence where HelixSolutions.keeps(candidate, over: kept) { kept = candidate }
        #expect(kept == four)
    }

    // MARK: - Reconciliation (T-014)

    @Test func counterexampleThreeIsDroppedWithCountOne() throws {
        let curriculum: HelixCurriculum = try Self.loaded.get()
        let five: HarmonicHelixLevel = try Self.level("hh-005")
        let six: HarmonicHelixLevel = try Self.level("hh-006")
        let one: HelixCurriculumEntry = try Self.entry("hh-001")
        let witness: [Action] = Self.witnessSets(try Self.entry("hh-006"), firstTick: 1)
        let sixKept: HelixKeptSolution = try Self.solution(six, witness)
        #expect(HelixSolutions.verifies(sixKept, level: six))
        let foreign: HelixKeptSolution = HelixKeptSolution(level: "hh-005", actions: sixKept.actions,
                                                           moves: sixKept.moves)
        #expect(!HelixSolutions.verifies(foreign, level: five))
        let alone: (kept: [HelixKeptSolution], dropped: Int) = HelixSolutions.reconcile([foreign], catalog: curriculum)
        #expect(alone.kept.isEmpty && alone.dropped == 1)
        let good: HelixKeptSolution = try Self.solution(one.level, Self.witnessSets(one, firstTick: 1))
        let mixed: (kept: [HelixKeptSolution], dropped: Int) = HelixSolutions.reconcile([good, foreign],
                                                                                        catalog: curriculum)
        #expect(mixed.kept == [good] && mixed.dropped == 1)
    }

    @Test func tracesAboveSixtyFourActionsAreDropped() throws {
        let curriculum: HelixCurriculum = try Self.loaded.get()
        let one: HarmonicHelixLevel = try Self.level("hh-001")
        #expect(HelixSolutions.maxActions == 64)
        // A set, then undo and redo pairs (free), then the commit: 1 + 2k + 1 actions, all accepted, ending solved.
        var exact: [Action] = [.set(dial: 0, step: 5, tick: 1)]
        var tick: Int = 2
        for _ in 0..<31 {
            exact.append(.undo(tick: tick))
            exact.append(.redo(tick: tick + 1))
            tick += 2
        }
        var long: [Action] = exact
        long.append(.undo(tick: tick))
        exact.append(.commit(tick: tick))
        long.append(.redo(tick: tick + 1))
        long.append(.commit(tick: tick + 2))
        #expect(exact.count == 64 && long.count == 66)
        let atLimit: HelixKeptSolution = HelixKeptSolution(level: "hh-001", actions: exact, moves: 1)
        let overLimit: HelixKeptSolution = HelixKeptSolution(level: "hh-001", actions: long, moves: 1)
        #expect(try Self.played(one, exact).state.status == .solved)
        #expect(try Self.played(one, long).state.status == .solved)
        #expect(HelixSolutions.verifies(atLimit, level: one))
        #expect(!HelixSolutions.verifies(overLimit, level: one))
        let result: (kept: [HelixKeptSolution], dropped: Int) = HelixSolutions.reconcile([overLimit],
                                                                                         catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 1)
    }

    @Test func wrongMovesAndUnknownLevelsAreDropped() throws {
        let curriculum: HelixCurriculum = try Self.loaded.get()
        let one: HelixCurriculumEntry = try Self.entry("hh-001")
        let good: HelixKeptSolution = try Self.solution(one.level, Self.witnessSets(one, firstTick: 1))
        let miscounted: HelixKeptSolution = HelixKeptSolution(level: "hh-001", actions: good.actions,
                                                              moves: good.moves + 1)
        let unknown: HelixKeptSolution = HelixKeptSolution(level: "hh-101", actions: good.actions, moves: good.moves)
        #expect(!HelixSolutions.verifies(miscounted, level: one.level))
        let empty: HelixKeptSolution = HelixKeptSolution(level: "hh-001", actions: [], moves: 0)
        #expect(!HelixSolutions.verifies(empty, level: one.level))
        let result: (kept: [HelixKeptSolution], dropped: Int) = HelixSolutions.reconcile(
            [miscounted, unknown, empty], catalog: curriculum)
        #expect(result.kept.isEmpty && result.dropped == 3)
        let clean: (kept: [HelixKeptSolution], dropped: Int) = HelixSolutions.reconcile([good], catalog: curriculum)
        #expect(clean.kept == [good] && clean.dropped == 0)
    }

    @Test func everyCatalogWitnessAsSetsIsAKeptSolution() throws {
        let curriculum: HelixCurriculum = try Self.loaded.get()
        var kept: [HelixKeptSolution] = []
        for entry in curriculum.entries {
            let solution: HelixKeptSolution = try Self.solution(entry.level, Self.witnessSets(entry, firstTick: 1))
            #expect(solution.level == entry.level.id)
            #expect(solution.actions.count <= HelixSolutions.maxActions)
            #expect(solution.moves <= entry.moves, "\(entry.level.id): sets never exceed the witness turns")
            kept.append(solution)
        }
        #expect(kept.count == 100)
        let result: (kept: [HelixKeptSolution], dropped: Int) = HelixSolutions.reconcile(kept, catalog: curriculum)
        #expect(result.kept == kept && result.dropped == 0)
    }
}
