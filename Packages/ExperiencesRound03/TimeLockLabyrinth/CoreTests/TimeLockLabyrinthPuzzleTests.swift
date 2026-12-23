// TimeLockLabyrinthPuzzleTests — feature R03-G20-01 T-R03G2001-010 (agent D) (User Story 5; SC-R03G2001-006;
// research S5; contracts/time-lock-labyrinth-core.md). Time-Lock Labyrinth as a puzzle contract: the rules id and
// start; the moves in their fixed order (`TimeLockLabyrinthRun.moves`: every free gate in index order, each slot
// 0 ..< loop in order, the same 12 toggles in every one of the 4,096 reachable pattern sets of `r03-g20-fx-small`,
// equal to the fixtures' independent plain list; 6 on `r03-g20-locked`, whose locked gate 1 keeps `011`); `apply`
// returns nil exactly where the play refuses the toggle for its gate or slot (an unknown gate, a bad slot, a locked
// gate; gate −1 and the gate past the last have no id) and otherwise gives the play's patterns (the budget belongs to
// the play, not to the rules); `isSolved` equals "`physicalJudge` is escaped" (and the plain judgement) on all 4,096
// pattern sets of the fixture, exactly 4 of which escape, on the 64 of `r03-g20-locked` (4 escape), the 8 of
// counterexample 3 (one: `001`), and is never true on the 4 of counterexamples 1 and 2; the test's own breadth-first
// search finds the nearest solution `0001|1000|0010` 3 edits away by exactly 6 shortest sequences (3! orders of the
// witness's three distinct toggles; the plain count agrees, and the other three solutions at 4, 4 and 5 edits have 24,
// 24 and 120), the farthest pattern set 12 edits away and C(12, k) at k edits (299 within 3, 2,510 within 6);
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 3)` and the
// witness (g0 slot 3, g1 slot 0, g2 slot 2) gives `valid` with shortest 3, one solved state, branching 12 and a
// saturated path count of 2 (SC-R03G2001-006); with uniqueness `.none` and maxLength 6 it is `valid` too (solved
// states saturated at 2: four within 6 edits); `.goal` at maxLength 6 and `.solution` are `notUnique`; counterexample
// 3 certifies; an illegal move is named and a witness that does not escape is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of pattern sets the validator discovers
// within `maxLength` edits (a solved set is not expanded). The model's hypercube gives 299 at maxLength 3 (the sum of
// C(12, k) for k = 0 … 3) and 2,510 at maxLength 6 (k = 0 … 6; every neighbour of a solved set at 4 or 5 edits is
// reached through another parent), with maxBranching 12; counterexample 3 gives 8 at maxLength 3. The fixture values
// are printed and read from the first host run through `checkPin("explored…", …, "RECORD")`, compared with 299 and
// 2,510 there; a difference is traced, not pinned blindly.
//
// ASSUMPTIONS (agent A's fixtures, binding names of the brief): `LabyrinthFixtures.fxSmall()`, `.locked()`,
// `.cxSwap()`, `.cxHold()`, `.cxAfter()` throw `TimeLockLabyrinthError`; `.patterns(_:)` parses a line;
// `.plainToggles(_:)` lists (gate, slot) in contract move order, `.plainReachable(_:limit:)` every reachable pattern
// set in breadth-first order, `.plainDepths(_:)` / `.plainWays(_:)` the breadth-first depth and number of shortest
// sequences, `.plainJudge(_:_:)` the physical judgement text, `.checkPin(_:_:_:)` takes (label, actual, pinned).
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

@Suite struct TimeLockLabyrinthPuzzleTests {
    typealias Puzzle = TimeLockLabyrinthPuzzle
    typealias Level = TimeLockLabyrinthLevel
    typealias Run = TimeLockLabyrinthRun
    typealias Play = TimeLockLabyrinthPlay
    typealias Fixture = LabyrinthFixtures

    /// The validator's explored count on fx-small at maxLength 3: "RECORD" until the first host run is compared with
    /// the model's 299 (file header); then the lead pins it.
    static let pinnedExploredThree: String = "299"

    /// The validator's explored count on fx-small at maxLength 6: "RECORD" until the first host run is compared with
    /// the model's 2,510 (file header); then the lead pins it.
    static let pinnedExploredSix: String = "2510"

    /// The toggle of gate `gate` in `slot`.
    static func tt(_ gate: Int, _ slot: Int) -> LabyrinthToggle {
        LabyrinthToggle(gate: gate, slot: slot)
    }

    /// The nearest escaping pattern set of fx-small.
    static let smallSolution: String = "0001|1000|0010"

    /// The four escaping pattern sets of fx-small (gate 2's slots 0 and 3 free), ascending.
    static let smallSolutions: [String] = ["0001|1000|0010", "0001|1000|0011", "0001|1000|1010", "0001|1000|1011"]

    /// The fx-small witness written out: g0 slot 3, g1 slot 0, g2 slot 2.
    static let witness: [LabyrinthToggle] = [tt(0, 3), tt(1, 0), tt(2, 2)]

    /// `plain`'s (gate, slot) list as toggles.
    static func converted(_ plain: [(gate: Int, slot: Int)]) -> [LabyrinthToggle] {
        var result: [LabyrinthToggle] = []
        for entry in plain { result.append(Self.tt(entry.gate, entry.slot)) }
        return result
    }

    /// Every pattern set reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [LabyrinthPatterns] {
        var seen: Set<LabyrinthPatterns> = [puzzle.start]
        var queue: [LabyrinthPatterns] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: LabyrinthPatterns = queue[head]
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

    /// The breadth-first distance of every reachable pattern set and the number of shortest move sequences to it,
    /// counted independently of the validator (no saturation, solved sets expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([LabyrinthPatterns: Int], [LabyrinthPatterns: Int]) {
        var distance: [LabyrinthPatterns: Int] = [puzzle.start: 0]
        var count: [LabyrinthPatterns: Int] = [puzzle.start: 1]
        var queue: [LabyrinthPatterns] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: LabyrinthPatterns = queue[head]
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

    /// The play action of `move` on `tick`, with the canonical gate id (`g<k>`, also for a gate past the last; `g-1`
    /// for −1).
    static func action(_ move: LabyrinthToggle, tick: Int) -> TimeLockLabyrinthAction {
        .toggle(gate: "g\(move.gate)", slot: move.slot, tick: tick)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(puzzle.rulesID == "r03-g20-time-lock-labyrinth")
        #expect(puzzle.start.line == "0000|0000|0000")
        #expect(puzzle.start == puzzle.level.startPatterns)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "000|011|000")
        #expect(other.start.gates == [[0, 0, 0], [0, 1, 1], [0, 0, 0]])
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        var startMoves: [LabyrinthToggle] = []
        for gate in 0..<3 {
            for slot in 0..<4 { startMoves.append(Self.tt(gate, slot)) }
        }
        #expect(startMoves.count == 12)
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Run.moves(small.level, small.start) == startMoves)
        #expect(Self.converted(Fixture.plainToggles(small.level)) == startMoves)
        let states: [LabyrinthPatterns] = Self.reachable(small)
        #expect(states.count == 4_096)
        let plain: [LabyrinthPatterns]? = Fixture.plainReachable(small.level, limit: 4_096)
        #expect(plain?.count == 4_096)
        #expect(states == (plain ?? []))
        #expect(Set(states) == Set(plain ?? []))
        var mismatches: Int = 0
        var widest: Int = 0
        for state in states {
            let moves: [LabyrinthToggle] = small.moves(in: state)
            if moves != startMoves {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves.count > widest { widest = moves.count }
            #expect(state.gates.count == 3, "state \(state.line)")
        }
        #expect(mismatches == 0)
        #expect(widest == 12)
        // `r03-g20-locked`: g0 and g2 in every slot, the locked g1 never; its pattern `011` stays in every set.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedMoves: [LabyrinthToggle] = [
            Self.tt(0, 0), Self.tt(0, 1), Self.tt(0, 2), Self.tt(2, 0), Self.tt(2, 1), Self.tt(2, 2),
        ]
        #expect(Self.converted(Fixture.plainToggles(locked.level)) == lockedMoves)
        let lockedStates: [LabyrinthPatterns] = Self.reachable(locked)
        #expect(lockedStates.count == 64)
        for state in lockedStates {
            #expect(locked.moves(in: state) == lockedMoves, "state \(state.line)")
            #expect(state.gates[1] == [0, 1, 1], "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let start: LabyrinthPatterns = small.start
        // Explicit refusals at the start: gates of no index and slots outside the loop.
        let refused: [LabyrinthToggle] = [
            Self.tt(3, 0), Self.tt(-1, 0), Self.tt(100, 1), Self.tt(0, 4), Self.tt(0, -1), Self.tt(2, 8),
            Self.tt(1, Int.max), Self.tt(Int.min, 0),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
        }
        #expect(small.apply(Self.tt(2, 2), to: start)?.line == "0000|0000|0010")
        #expect(small.apply(Self.tt(0, 0), to: start)?.line == "1000|0000|0000")
        // A toggle twice closes the slot again.
        let opened: LabyrinthPatterns? = small.apply(Self.tt(0, 3), to: start)
        #expect(opened?.line == "0001|0000|0000")
        if let opened {
            #expect(small.apply(Self.tt(0, 3), to: opened) == start)
            #expect(small.apply(Self.tt(1, 0), to: opened)?.line == "0001|1000|0000")
        }

        // After several prefixes, every gate −1 … n and every slot −1 … loop is accepted by the play exactly when
        // `apply` gives a pattern set, and then with that set and one more edit.
        let prefixes: [[LabyrinthToggle]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        // Per prefix: 5 gates × 6 slots = 30 probes, 12 accepted.
        #expect(accepted == 36)
        #expect(refusedCount == 54)

        // `r03-g20-locked` (g1 locked): 5 × 5 probes, 6 accepted; counterexample 1: 3 × 4 probes, 2 accepted.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedCounts: (Int, Int) = Self.compareWithPlay(locked, prefix: [])
        #expect(lockedCounts.0 == 6)
        #expect(lockedCounts.1 == 19)
        #expect(locked.apply(Self.tt(1, 0), to: locked.start) == nil)
        let swap: Puzzle = Puzzle(level: try Fixture.cxSwap())
        let swapCounts: (Int, Int) = Self.compareWithPlay(swap, prefix: [])
        #expect(swapCounts.0 == 2)
        #expect(swapCounts.1 == 10)

        // The budget belongs to the play: with all 6 edits spent the play refuses a toggle the rules still allow.
        var spent: Play = Play(level: small.level)
        for tick in 0..<6 { _ = spent.apply(Self.action(Self.tt(0, 0), tick: tick)) }
        #expect(spent.edits == 6)
        let over: Result<Play.Outcome, ActionRejected> = spent.apply(Self.action(Self.tt(2, 2), tick: 6))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(small.apply(Self.tt(2, 2), to: spent.patterns) != nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every gate −1 … n and every slot −1 … loop with the play
    /// (budget left): the play accepts exactly when `apply` gives a pattern set, and then reaches it with one more
    /// edit; a refusal is an unknown gate, a bad slot or a locked gate. Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [LabyrinthToggle]) -> (Int, Int) {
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
        let state: LabyrinthPatterns = base.patterns
        let count: Int = level.gateCount
        #expect(Run.gateID(level, gate: count) == nil)
        #expect(Run.gateID(level, gate: -1) == nil)
        let refusals: Set<ActionRejected.Reason> = [.unknownGate, .badSlot, .lockedGate]
        let legal: [LabyrinthToggle] = puzzle.moves(in: state)
        var accepted: Int = 0
        var refused: Int = 0
        for gate in -1...count {
            for slot in -1...level.loop {
                let move: LabyrinthToggle = Self.tt(gate, slot)
                let applied: LabyrinthPatterns? = puzzle.apply(move, to: state)
                #expect((applied != nil) == legal.contains(move), "\(move)")
                var play: Play = base
                let result: Result<Play.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
                switch result {
                case .success:
                    #expect(play.patterns == applied, "\(move)")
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

    @Test func isSolvedEqualsPhysicalJudgementOnEveryPatternSet() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let states: [LabyrinthPatterns] = Self.reachable(puzzle)
        #expect(states.count == 4_096)
        var solved: [String] = []
        for state in states {
            var physical: Bool = false
            if case .escaped = Run.physicalJudge(puzzle.level, state) { physical = true }
            let plain: Bool = Fixture.plainJudge(puzzle.level, state).hasPrefix("escaped:")
            #expect(puzzle.isSolved(state) == physical, "state \(state.line)")
            #expect(puzzle.isSolved(state) == plain, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state.line) }
        }
        solved.sort()
        #expect(solved == Self.smallSolutions)

        // `r03-g20-locked`: 4 of its 64 pattern sets escape.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        var lockedSolved: Int = 0
        for state in Self.reachable(locked) {
            let plain: Bool = Fixture.plainJudge(locked.level, state).hasPrefix("escaped:")
            #expect(locked.isSolved(state) == plain, "state \(state.line)")
            if locked.isSolved(state) { lockedSolved += 1 }
        }
        #expect(lockedSolved == 4)

        // Counterexample 3 (a contact after the hold does not count): exactly `001` of its 8 pattern sets.
        let after: Puzzle = Puzzle(level: try Fixture.cxAfter())
        let afterStates: [LabyrinthPatterns] = Self.reachable(after)
        #expect(afterStates.count == 8)
        var afterSolved: [String] = []
        for state in afterStates where after.isSolved(state) { afterSolved.append(state.line) }
        #expect(afterSolved == ["001"])

        // Counterexamples 1 and 2 never escape, physically or by the certificate.
        let impossibles: [Puzzle] = [Puzzle(level: try Fixture.cxSwap()), Puzzle(level: try Fixture.cxHold())]
        for rules in impossibles {
            let all: [LabyrinthPatterns] = Self.reachable(rules)
            #expect(all.count == 4, "\(rules.level.id)")
            for state in all {
                #expect(!rules.isSolved(state), "\(rules.level.id) \(state.line)")
                #expect(Run.judge(rules.level, state) == .impossible, "\(rules.level.id) \(state.line)")
            }
        }
    }

    @Test func ownSearchCountsSixShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let result: ([LabyrinthPatterns: Int], [LabyrinthPatterns: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 4_096)
        let solution: LabyrinthPatterns = Fixture.patterns(Self.smallSolution)
        #expect(solution.line == Self.smallSolution)
        #expect(result.0[solution] == 3)
        #expect(result.1[solution] == 6)
        // The other three solutions: 4, 4 and 5 edits, by 4!, 4! and 5! sequences.
        let others: [String] = Array(Self.smallSolutions.dropFirst())
        let otherDepths: [Int] = [4, 4, 5]
        let otherWays: [Int] = [24, 24, 120]
        for index in 0..<others.count {
            let state: LabyrinthPatterns = Fixture.patterns(others[index])
            #expect(result.0[state] == otherDepths[index], "\(others[index])")
            #expect(result.1[state] == otherWays[index], "\(others[index])")
        }
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 12)
        var withinThree: Int = 0
        var withinSix: Int = 0
        for value in result.0.values {
            if value <= 3 { withinThree += 1 }
            if value <= 6 { withinSix += 1 }
        }
        #expect(withinThree == 299)
        #expect(withinSix == 2_510)
        // Pattern sets per distance 0 … 12: C(12, k).
        var perDistance: [Int] = Array(repeating: 0, count: 13)
        for value in result.0.values where value < 13 { perDistance[value] += 1 }
        let expected: [Int] = [1, 12, 66, 220, 495, 792, 924, 792, 495, 220, 66, 12, 1]
        #expect(perDistance == expected)
        // The independent depths and shortest-sequence counts agree on every pattern set.
        let plainDepths: [LabyrinthPatterns: Int] = Fixture.plainDepths(puzzle.level)
        let plainWays: [LabyrinthPatterns: Int] = Fixture.plainWays(puzzle.level)
        #expect(plainDepths.count == 4_096)
        #expect(plainWays.count == 4_096)
        var disagreements: Int = 0
        for (state, depth) in result.0 where plainDepths[state] != depth { disagreements += 1 }
        for (state, ways) in result.1 where plainWays[state] != ways { disagreements += 1 }
        #expect(disagreements == 0)
        #expect(plainWays[solution] == 6)
        // 6 = 3!: the orders of the witness's three distinct toggles.
        let orders: Int = 3 * 2 * 1
        #expect(orders == 6)
        // The witness replays to the solution.
        var state: LabyrinthPatterns = puzzle.start
        for move in Self.witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move \(move) refused")
                return
            }
            state = next
        }
        #expect(state == solution)
        #expect(puzzle.isSolved(state))
        #expect(Run.physicalJudge(puzzle.level, state) == .escaped(tick: 15))
    }

    @Test func certifyGoalAtThreeAndNoneAtSix() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        // `.goal` with maxLength 3: the only escaping pattern set within 3 edits.
        let three: FairnessBudget = try FairnessBudget(maxLength: 3)
        let goal: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .goal,
                                                                 budget: three)
        let goalCertificate: PuzzleCertificate = PuzzleValidator.certify(goal, rules: puzzle)
        #expect(goalCertificate.verdict == .valid)
        #expect(goalCertificate.isValid)
        #expect(goalCertificate.shortest == 3)
        #expect(goalCertificate.solvedStates == 1)
        #expect(goalCertificate.shortestPaths == 2)
        #expect(goalCertificate.maxBranching == 12)
        // `.none` with maxLength 6 (the budget): valid; 4 solved sets within 6 edits, saturated at 2.
        let six: FairnessBudget = try FairnessBudget(maxLength: 6)
        let none: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .none,
                                                                 budget: six)
        let noneCertificate: PuzzleCertificate = PuzzleValidator.certify(none, rules: puzzle)
        #expect(noneCertificate.verdict == .valid)
        #expect(noneCertificate.isValid)
        #expect(noneCertificate.shortest == 3)
        #expect(noneCertificate.solvedStates == 2)
        #expect(noneCertificate.shortestPaths == 2)
        #expect(noneCertificate.maxBranching == 12)
        // The model gives 299 and 2,510 (file header); read from the first host run and compared there.
        let exploredThree: Int = goalCertificate.explored
        let exploredSix: Int = noneCertificate.explored
        print("TimeLockLabyrinthPuzzleTests explored at maxLength 3: \(exploredThree) (model 299)")
        print("TimeLockLabyrinthPuzzleTests explored at maxLength 6: \(exploredSix) (model 2510)")
        Fixture.checkPin("explored-3", String(exploredThree), Self.pinnedExploredThree)
        Fixture.checkPin("explored-6", String(exploredSix), Self.pinnedExploredSix)
        #expect(exploredThree < exploredSix)
        // `.goal` holds only up to maxLength 3; `.solution` never (6 shortest sequences).
        let goalSix: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Self.witness, uniqueness: .goal,
                                                                    budget: six)
        #expect(PuzzleValidator.certify(goalSix, rules: puzzle).verdict == .notUnique)
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: three)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(unique, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 3)
    }

    @Test func certifyCounterexampleThree() throws {
        // Counterexample 3: the gate open in slot 2 only (`001`), one edit, one sequence, one escaping set.
        let after: Puzzle = Puzzle(level: try Fixture.cxAfter())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 3)
        let witness: [LabyrinthToggle] = [Self.tt(0, 2)]
        let promises: [PuzzleUniqueness] = [.goal, .solution, .none]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: after.rulesID, start: after.start,
                                                                      solution: witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: after)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.shortest == 1, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 3, "promise \(promise)")
            #expect(certificate.explored == 8, "promise \(promise)")
        }
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonEscapingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 6)
        // Gates of no index and slots outside the loop are not moves of the start.
        let illegal: [LabyrinthToggle] = [Self.tt(3, 0), Self.tt(-1, 0), Self.tt(0, 4), Self.tt(0, -1)]
        for move in illegal {
            var solution: [LabyrinthToggle] = [move]
            for step in Self.witness { solution.append(step) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // The locked gate is not a move of `r03-g20-locked`.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                        solution: [Self.tt(1, 0)], budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: locked).verdict == .illegalMove(0))
        // Two of the three witness edits do not escape; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(2)),
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 1 certifies no witness: the gate open in slot 1 is still caught by the swap at tick 3.
        let swap: Puzzle = Puzzle(level: try Fixture.cxSwap())
        #expect(swap.moves(in: swap.start) == [Self.tt(0, 0), Self.tt(0, 1)])
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: swap.rulesID, start: swap.start,
                                                                    solution: [Self.tt(0, 1)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: swap).verdict == .notSolved)
    }
}
