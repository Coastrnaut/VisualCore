// PendulumTimeglassPuzzleTests — feature R03-G19-01 T-R03G1901-013 (agent C) (FR-R03G1901-010; User Story 5;
// SC-R03G1901-006; research S5; contracts/pendulum-timeglass-core.md). Pendulum Timeglass as a puzzle contract: the
// rules id and start; the moves in their fixed order (`PendulumTimeglassRun.moves`: every free pendulum in index order,
// each slot 0 ..< loop in order, the same 12 toggles in every one of the 4,096 reachable schedules of
// `r03-g19-fx-small`, equal to the fixtures' independent plain list; 6 on `r03-g19-locked`, whose locked hold never
// changes); `apply` returns nil exactly where the play refuses the toggle for its pendulum or slot (an unknown
// pendulum, a bad slot, a locked pendulum; pendulum −1 and the pendulum past the last have no id) and otherwise gives
// the play's schedule (the budget belongs to the play, not to the rules); `isSolved` equals "`physicalJudge` is
// synced" (and the plain judgement) on all 4,096 schedules of the fixture, exactly one of which is synced
// (`-|-|2|1,2`), on the 64 of `r03-g19-locked` (13 synced), the 16 of counterexample 3 (one: `1|0`), and is never true
// on the 16 of counterexample 1 or the 4 of counterexample 2; the test's own breadth-first search finds the solution
// 3 edits away by exactly 6 shortest sequences (3! orders of the witness's three distinct toggles), the farthest
// schedule 12 edits away and C(12, k) schedules at k edits (2,510 within 6); `PuzzleValidator.certify` of a
// `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 6)` and the witness (p2 slot 2, p1 slot 3, p2 slot
// 3) gives `valid` with shortest 3, one solved state, branching 12 and a saturated path count of 2 (SC-R03G1901-006);
// `.solution` is `notUnique` (6 shortest sequences); counterexample 3 and `r03-g19-locked` certify; an illegal move is
// named and a witness that does not synchronize is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of schedules the validator discovers
// within `maxLength` edits (a solved schedule is not expanded). Agent C's Python port of `PuzzleValidator.certify`
// over the lead's model.py (2026-12-23) gives 2,510 at maxLength 6 (= the sum of C(12, k) for k = 0 … 6; the
// solution's neighbours at 4 edits are all reached another way), with maxBranching 12; counterexample 3 gives 16 at
// maxLength 4 and `r03-g19-locked` 62 at maxLength 5. The fixture value is read from the first host run through
// `checkPin("explored", …, "RECORD")` and compared with 2,510 there; a difference is traced, not pinned blindly.
//
// ASSUMPTIONS (agent B's fixtures, binding names of the brief): `TimeglassFixtures.fxSmall()`, `.locked()`,
// `.cxSwap()`, `.cxRepeat()`, `.cxAfter()` throw `PendulumTimeglassError`; `.plainToggles(_:)` lists (pendulum, slot)
// in contract move order, `.plainReachable(_:limit:)` every reachable schedule in breadth-first order,
// `.plainDepths(_:)` the breadth-first depth of every schedule, `.plainJudge(_:_:)` the physical judgement text,
// `.checkPin(_:_:_:)` takes (label, actual, pinned). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

@Suite struct PendulumTimeglassPuzzleTests {
    typealias Puzzle = PendulumTimeglassPuzzle
    typealias Level = PendulumTimeglassLevel
    typealias Run = PendulumTimeglassRun
    typealias Play = PendulumTimeglassPlay
    typealias Fixture = TimeglassFixtures

    /// The validator's explored count on fx-small at maxLength 6: "RECORD" until the first host run is compared with
    /// the model's 2,510 (file header); then the lead pins it.
    static let pinnedExplored: String = "2510"

    /// The toggle of pendulum `pendulum` in `slot`.
    static func tt(_ pendulum: Int, _ slot: Int) -> TimeglassToggle {
        TimeglassToggle(pendulum: pendulum, slot: slot)
    }

    /// The only synced schedule of fx-small.
    static let smallSolution: String = "-|-|2|1,2"

    /// The fx-small witness written out: p2 slot 2, p1 slot 3, p2 slot 3.
    static let witness: [TimeglassToggle] = [tt(2, 2), tt(1, 3), tt(2, 3)]

    /// `plain`'s (pendulum, slot) list as toggles.
    static func converted(_ plain: [(pendulum: Int, slot: Int)]) -> [TimeglassToggle] {
        var result: [TimeglassToggle] = []
        for entry in plain { result.append(Self.tt(entry.pendulum, entry.slot)) }
        return result
    }

    /// Every schedule reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [TimeglassSchedule] {
        var seen: Set<TimeglassSchedule> = [puzzle.start]
        var queue: [TimeglassSchedule] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: TimeglassSchedule = queue[head]
            head += 1
            for candidate in puzzle.moves(in: state) {
                guard let next = puzzle.apply(candidate, to: state) else { continue }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        return queue
    }

    /// The breadth-first distance of every reachable schedule and the number of shortest move sequences to it, counted
    /// independently of the validator (no saturation, solved schedules expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([TimeglassSchedule: Int], [TimeglassSchedule: Int]) {
        var distance: [TimeglassSchedule: Int] = [puzzle.start: 0]
        var count: [TimeglassSchedule: Int] = [puzzle.start: 1]
        var queue: [TimeglassSchedule] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: TimeglassSchedule = queue[head]
            head += 1
            let here: Int = distance[state] ?? 0
            let ways: Int = count[state] ?? 0
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else { continue }
                if let known = distance[next] {
                    if known == here + 1 { count[next] = (count[next] ?? 0) + ways }
                } else {
                    distance[next] = here + 1
                    count[next] = ways
                    queue.append(next)
                }
            }
        }
        return (distance, count)
    }

    /// The play action of `move` on `tick`, with the canonical pendulum id (`p<k>`, also for a pendulum past the last;
    /// `p-1` for −1).
    static func action(_ move: TimeglassToggle, tick: Int) -> PendulumTimeglassAction {
        .toggle(pendulum: "p\(move.pendulum)", slot: move.slot, tick: tick)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(puzzle.rulesID == "r03-g19-pendulum-timeglass")
        #expect(puzzle.start.line == "-|-|-|-")
        #expect(puzzle.start == puzzle.level.startSchedule)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "1|-|-")
        #expect(other.start.holds == [[1], [], []])
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        var startMoves: [TimeglassToggle] = []
        for pendulum in 0..<3 {
            for slot in 0..<4 { startMoves.append(Self.tt(pendulum, slot)) }
        }
        #expect(startMoves.count == 12)
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Run.moves(small.level, small.start) == startMoves)
        #expect(Self.converted(Fixture.plainToggles(small.level)) == startMoves)
        let states: [TimeglassSchedule] = Self.reachable(small)
        #expect(states.count == 4_096)
        let plain: [TimeglassSchedule]? = Fixture.plainReachable(small.level, limit: 4_096)
        #expect(plain?.count == 4_096)
        #expect(states == (plain ?? []))
        #expect(Set(states) == Set(plain ?? []))
        var mismatches: Int = 0
        var widest: Int = 0
        for state in states {
            let moves: [TimeglassToggle] = small.moves(in: state)
            if moves != startMoves {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves.count > widest { widest = moves.count }
            #expect(state.holds.count == 4, "state \(state.line)")
        }
        #expect(mismatches == 0)
        #expect(widest == 12)
        // `r03-g19-locked`: p0 and p2 in every slot, the locked p1 never; its hold in slot 0 stays in every schedule.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedMoves: [TimeglassToggle] = [
            Self.tt(0, 0), Self.tt(0, 1), Self.tt(0, 2), Self.tt(2, 0), Self.tt(2, 1), Self.tt(2, 2),
        ]
        #expect(Self.converted(Fixture.plainToggles(locked.level)) == lockedMoves)
        let lockedStates: [TimeglassSchedule] = Self.reachable(locked)
        #expect(lockedStates.count == 64)
        for state in lockedStates {
            #expect(locked.moves(in: state) == lockedMoves, "state \(state.line)")
            #expect(state.holds[0].contains(1), "state \(state.line)")
            #expect(!state.holds[1].contains(1) && !state.holds[2].contains(1), "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let start: TimeglassSchedule = small.start
        // Explicit refusals at the start: pendulums of no index and slots outside the loop.
        let refused: [TimeglassToggle] = [
            Self.tt(3, 0), Self.tt(-1, 0), Self.tt(100, 1), Self.tt(0, 4), Self.tt(0, -1), Self.tt(2, 8),
            Self.tt(1, Int.max), Self.tt(Int.min, 0),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
        }
        #expect(small.apply(Self.tt(2, 2), to: start)?.line == "-|-|2|-")
        #expect(small.apply(Self.tt(0, 0), to: start)?.line == "0|-|-|-")
        // A toggle twice removes the hold again; the hold list stays sorted.
        let held: TimeglassSchedule? = small.apply(Self.tt(2, 3), to: start)
        #expect(held?.line == "-|-|-|2")
        if let held {
            #expect(small.apply(Self.tt(2, 3), to: held) == start)
            #expect(small.apply(Self.tt(1, 3), to: held)?.holds[3] == [1, 2])
        }

        // After several prefixes, every pendulum −1 … n and every slot −1 … loop is accepted by the play exactly when
        // `apply` gives a schedule, and then with that schedule and one more edit.
        let prefixes: [[TimeglassToggle]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        #expect(accepted == 36)
        #expect(refusedCount == 54)

        // `r03-g19-locked` (p1 locked) and counterexample 1.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedCounts: (Int, Int) = Self.compareWithPlay(locked, prefix: [])
        #expect(lockedCounts.0 == 6)
        #expect(lockedCounts.1 == 19)
        #expect(locked.apply(Self.tt(1, 0), to: locked.start) == nil)
        let swap: Puzzle = Puzzle(level: try Fixture.cxSwap())
        let swapCounts: (Int, Int) = Self.compareWithPlay(swap, prefix: [])
        #expect(swapCounts.0 == 4)
        #expect(swapCounts.1 == 12)

        // The budget belongs to the play: with all 6 edits spent the play refuses a toggle the rules still allow.
        var spent: Play = Play(level: small.level)
        for tick in 0..<6 { _ = spent.apply(Self.action(Self.tt(0, 0), tick: tick)) }
        #expect(spent.edits == 6)
        let over: Result<Play.Outcome, ActionRejected> = spent.apply(Self.action(Self.tt(2, 2), tick: 6))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(small.apply(Self.tt(2, 2), to: spent.schedule) != nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every pendulum −1 … n and every slot −1 … loop with the play
    /// (budget left): the play accepts exactly when `apply` gives a schedule, and then reaches it with one more edit; a
    /// refusal is an unknown pendulum, a bad slot or a locked pendulum. Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [TimeglassToggle]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: Play = Play(level: level)
        var tick: Int = 0
        for move in prefix {
            let result: Result<Play.Outcome, ActionRejected> = base.apply(Self.action(move, tick: tick))
            #expect(result == .success(.open), "\(move)")
            tick += 1
        }
        #expect(base.edits == prefix.count)
        #expect(base.edits < level.budget)
        let state: TimeglassSchedule = base.schedule
        let count: Int = level.pendulumCount
        #expect(Run.pendulumID(level, pendulum: count) == nil)
        #expect(Run.pendulumID(level, pendulum: -1) == nil)
        let refusals: Set<ActionRejected.Reason> = [.unknownPendulum, .badSlot, .lockedPendulum]
        let legal: [TimeglassToggle] = puzzle.moves(in: state)
        var accepted: Int = 0
        var refused: Int = 0
        for pendulum in -1...count {
            for slot in -1...level.loop {
                let move: TimeglassToggle = Self.tt(pendulum, slot)
                let applied: TimeglassSchedule? = puzzle.apply(move, to: state)
                #expect((applied != nil) == legal.contains(move), "\(move)")
                var play: Play = base
                let result: Result<Play.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
                switch result {
                case .success:
                    #expect(play.schedule == applied, "\(move)")
                    #expect(play.edits == prefix.count + 1, "\(move)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(move)")
                    #expect(refusals.contains(rejection.reason), "\(move) \(rejection.reason)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsPhysicalJudgementOnEverySchedule() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let states: [TimeglassSchedule] = Self.reachable(puzzle)
        #expect(states.count == 4_096)
        var solved: [String] = []
        for state in states {
            var physical: Bool = false
            if case .synced = Run.physicalJudge(puzzle.level, state) { physical = true }
            let plain: Bool = Fixture.plainJudge(puzzle.level, state).hasPrefix("synced:")
            #expect(puzzle.isSolved(state) == physical, "state \(state.line)")
            #expect(puzzle.isSolved(state) == plain, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state.line) }
        }
        #expect(solved == [Self.smallSolution])

        // `r03-g19-locked`: 13 of its 64 schedules are synced.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        var lockedSolved: Set<String> = []
        for state in Self.reachable(locked) {
            let plain: Bool = Fixture.plainJudge(locked.level, state).hasPrefix("synced:")
            #expect(locked.isSolved(state) == plain, "state \(state.line)")
            if locked.isSolved(state) { lockedSolved.insert(state.line) }
        }
        let expectedLocked: Set<String> = [
            "1|2|0,2", "1,2|-|0,2", "1,2|2|0", "1|0,2|2", "1,2|0|2", "1,2|0,2|-", "1|0|0,2", "1|0,2|0", "0,1|-|2",
            "0,1|2|-", "0,1|2|2", "0,1,2|-|2", "0,1,2|2|-",
        ]
        #expect(lockedSolved == expectedLocked)

        // Counterexample 3 (contacts after the sync do not count): exactly `1|0` of its 16 schedules.
        let after: Puzzle = Puzzle(level: try Fixture.cxAfter())
        let afterStates: [TimeglassSchedule] = Self.reachable(after)
        #expect(afterStates.count == 16)
        var afterSolved: [String] = []
        for state in afterStates where after.isSolved(state) { afterSolved.append(state.line) }
        #expect(afterSolved == ["1|0"])

        // Counterexamples 1 and 2 are never synced, physically or by the certificate.
        let impossibles: [Puzzle] = [Puzzle(level: try Fixture.cxSwap()), Puzzle(level: try Fixture.cxRepeat())]
        let sizes: [Int] = [16, 4]
        for index in 0..<impossibles.count {
            let rules: Puzzle = impossibles[index]
            let all: [TimeglassSchedule] = Self.reachable(rules)
            #expect(all.count == sizes[index], "\(rules.level.id)")
            for state in all {
                #expect(!rules.isSolved(state), "\(rules.level.id) \(state.line)")
                #expect(Run.judge(rules.level, state) == .impossible, "\(rules.level.id) \(state.line)")
            }
        }
    }

    @Test func ownSearchCountsSixShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let result: ([TimeglassSchedule: Int], [TimeglassSchedule: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 4_096)
        var solution: TimeglassSchedule?
        for state in result.0.keys where state.line == Self.smallSolution { solution = state }
        guard let solution else {
            Issue.record("the solution is not reachable")
            return
        }
        #expect(result.0[solution] == 3)
        #expect(result.1[solution] == 6)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 12)
        var withinSix: Int = 0
        for value in result.0.values where value <= 6 { withinSix += 1 }
        #expect(withinSix == 2_510)
        // Schedules per distance 0 … 12: C(12, k).
        var perDistance: [Int] = Array(repeating: 0, count: 13)
        for value in result.0.values where value < 13 { perDistance[value] += 1 }
        let expected: [Int] = [1, 12, 66, 220, 495, 792, 924, 792, 495, 220, 66, 12, 1]
        #expect(perDistance == expected)
        // The independent depths agree on every schedule.
        let plainDepths: [TimeglassSchedule: Int] = Fixture.plainDepths(puzzle.level)
        #expect(plainDepths.count == 4_096)
        var disagreements: Int = 0
        for (state, depth) in result.0 where plainDepths[state] != depth { disagreements += 1 }
        #expect(disagreements == 0)
        // 6 = 3!: the orders of the witness's three distinct toggles.
        let orders: Int = 3 * 2 * 1
        #expect(orders == 6)
        // The witness replays to the solution.
        var state: TimeglassSchedule = puzzle.start
        for move in Self.witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move \(move) refused")
                return
            }
            state = next
        }
        #expect(state == solution)
        #expect(puzzle.isSolved(state))
        #expect(Run.physicalJudge(puzzle.level, state) == .synced(tick: 11))
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 6)
        let promises: [PuzzleUniqueness] = [.goal, .none]
        var explored: [Int] = []
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: Self.witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 3, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 2, "promise \(promise)")
            #expect(certificate.maxBranching == 12, "promise \(promise)")
            explored.append(certificate.explored)
        }
        #expect(explored.count == 2)
        #expect(explored[0] == explored[1])
        // The model gives 2,510 (file header); read from the first host run and compared there.
        print("PendulumTimeglassPuzzleTests explored at maxLength 6: \(explored[0]) (model 2510)")
        Fixture.checkPin("explored", String(explored[0]), Self.pinnedExplored)
        // 6 sequences share the shortest length, so the solution promise does not hold.
        let solution: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: Self.witness, uniqueness: .solution,
                                                                     budget: budget)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(solution, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 3)
    }

    @Test func certifyCounterexampleThreeAndTheLockedLevel() throws {
        // Counterexample 3: p1 held in slot 0, p0 in slot 1 (`1|0`), two orders; one synced schedule.
        let after: Puzzle = Puzzle(level: try Fixture.cxAfter())
        let afterBudget: FairnessBudget = try FairnessBudget(maxLength: 4)
        let afterWitness: [TimeglassToggle] = [Self.tt(1, 0), Self.tt(0, 1)]
        let afterLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: after.rulesID, start: after.start,
                                                                       solution: afterWitness, uniqueness: .goal,
                                                                       budget: afterBudget)
        let afterCertificate: PuzzleCertificate = PuzzleValidator.certify(afterLevel, rules: after)
        #expect(afterCertificate.verdict == .valid)
        #expect(afterCertificate.shortest == 2)
        #expect(afterCertificate.solvedStates == 1)
        #expect(afterCertificate.shortestPaths == 2)
        #expect(afterCertificate.maxBranching == 4)
        #expect(afterCertificate.explored == 16)
        // `r03-g19-locked`: p0 in slot 0, p2 in slot 1 (`0,1|2|-`); several synced schedules, so no goal promise.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedBudget: FairnessBudget = try FairnessBudget(maxLength: 5)
        let lockedWitness: [TimeglassToggle] = [Self.tt(0, 0), Self.tt(2, 1)]
        let promises: [PuzzleUniqueness] = [.none, .goal]
        let verdicts: [PuzzleVerdict] = [.valid, .notUnique]
        for index in 0..<promises.count {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                      solution: lockedWitness,
                                                                      uniqueness: promises[index],
                                                                      budget: lockedBudget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: locked)
            #expect(certificate.verdict == verdicts[index], "promise \(promises[index])")
            #expect(certificate.shortest == 2, "promise \(promises[index])")
            #expect(certificate.solvedStates == 2, "promise \(promises[index])")
            #expect(certificate.shortestPaths == 2, "promise \(promises[index])")
            #expect(certificate.maxBranching == 6, "promise \(promises[index])")
            #expect(certificate.explored == 62, "promise \(promises[index])")
        }
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSyncingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 6)
        // Pendulums of no index and slots outside the loop are not moves of the start.
        let illegal: [TimeglassToggle] = [Self.tt(3, 0), Self.tt(-1, 0), Self.tt(0, 4), Self.tt(0, -1)]
        for move in illegal {
            var solution: [TimeglassToggle] = [move]
            for step in Self.witness { solution.append(step) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // The locked pendulum is not a move of `r03-g19-locked`.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                        solution: [Self.tt(1, 0)], budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: locked).verdict == .illegalMove(0))
        // Two of the three witness edits do not synchronize; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(2)),
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 1 certifies no witness: p0 held in slot 0 collides at tick 1.
        let swap: Puzzle = Puzzle(level: try Fixture.cxSwap())
        #expect(swap.moves(in: swap.start) == [Self.tt(0, 0), Self.tt(0, 1), Self.tt(1, 0), Self.tt(1, 1)])
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: swap.rulesID, start: swap.start,
                                                                    solution: [Self.tt(0, 0)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: swap).verdict == .notSolved)
    }
}

// R03-G19-02 T-R03G1902-002 (FR-R03G1902-007, SC-R03G1902-003; clarify Q4): the board rule. No seed.
extension PendulumTimeglassPuzzleTests {
    @Test func boardRuleAcceptsEveryReachableSchedule() throws {
        let small: Level = try Fixture.fxSmall()
        let puzzle: Puzzle = Puzzle(level: small)
        #expect(puzzle.isBoard(puzzle.start))
        #expect(puzzle.isBoard(Fixture.fxSolution))
        let reachable: [TimeglassSchedule] = try #require(Fixture.plainReachable(small, limit: 4_096))
        #expect(reachable.count == 4_096)
        var refused: Int = 0
        for schedule in reachable where !puzzle.isBoard(schedule) { refused += 1 }
        #expect(refused == 0)
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(locked.isBoard(locked.start))
        #expect(locked.isBoard(Fixture.schedule([[1], [0], [2]])))
    }

    @Test func boardRuleRefusesTheFiveNonBoards() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(!puzzle.isBoard(Fixture.schedule([[], [], []])))
        #expect(!puzzle.isBoard(Fixture.schedule([[], [], [], [2, 1]])))
        #expect(!puzzle.isBoard(Fixture.schedule([[], [], [], [1, 1]])))
        #expect(!puzzle.isBoard(Fixture.schedule([[4], [], [], []])))
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(!locked.isBoard(Fixture.schedule([[], [], []])))
    }
}
