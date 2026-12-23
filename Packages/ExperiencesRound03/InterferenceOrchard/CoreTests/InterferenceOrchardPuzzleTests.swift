// InterferenceOrchardPuzzleTests — feature R03-G15-01 T-R03G1501-014 (agent C) (FR-R03G1501-010; User Story 5;
// SC-R03G1501-006; research S4; contracts/interference-orchard-core.md). Interference Orchard as a puzzle contract:
// the rules id and start; the moves in their fixed order (`InterferenceOrchardField.turns`: each turnable emitter in
// order, power +1, −1, phase +1, −1, a power step past 0 or 3 left out) on every reachable state, equal to an
// independent list written here; `apply` returns nil exactly where the play refuses the turn of that dial (a pinned
// emitter, a power stop; a control of no emitter has no id and is refused too) and otherwise the play's setting;
// `isSolved` equals the judgement on all 2,304 reachable settings of `r03-g15-fx-small` (the same set as the
// fixtures' `allSettings`), exactly one of which solves (powers 2 2 2, phases 3 6 8), equals it on the 48 of
// counterexample 2 (one solves: emitter 0 power 3 phase 9) and counterexample 3 (12 solve: emitter 0 at power 0) and
// is never true on the 48 of counterexample 1; the test's own breadth-first search finds the solution 4 steps away by
// exactly 12 shortest sequences, the farthest setting 17 steps away and 1,152 settings within 8 steps;
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 8)` and the witness
// control 0 +1, control 2 −1, control 3 +1 twice gives `valid` with shortest 4, one solved setting, branching 8 and a
// saturated path count of 2 (SC-R03G1501-006); `.solution` is `notUnique` (12 shortest sequences); counterexample 2
// certifies with one shortest path, counterexample 3 is `notUnique` under `.goal`; an illegal move is named and a
// witness that does not solve is refused.
//
// NOTE for the lead (explored count, research S4): `explored` is the number of settings the validator discovers within
// `maxLength` steps (a solved setting is not expanded, but every neighbour of the solution is reached another way).
// Agent C's Python model of `PuzzleValidator.certify` over the lead's model.py (2026-12-22) gives 1,152 at maxLength 8,
// equal to the model's breadth-first count within 8 steps, and 2,304 at maxLength 17. The maxLength 8 value is read
// from the first host run through `checkPin("explored", …, "RECORD")` and compared with 1,152 there; a difference is
// traced, not pinned blindly. The maxLength 17 certification asserts 2,304 (the whole space, spec §Certified fixture).
//
// ASSUMPTIONS (agent B's fixtures): `OrchardFixtures.fxSmall()`, `.cxScorch()`, `.cxDelay()`, `.cxOff()` throw
// `InterferenceOrchardError`, read only in `OrchardPuzzleFixture`; `OrchardFixtures.allSettings(_:)` lists every
// setting of a level; `OrchardFixtures.checkPin(_:_:_:)` takes (label, actual, pinned). Settings with
// `OrchardSetting(powers:phases:)`, moves with `DialTurn(control:direction:)`. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

/// The fixture levels of the puzzle tests; the only place that names agent B's fixture API.
private enum OrchardPuzzleFixture {
    /// `r03-g15-fx-small`.
    static func small() throws -> InterferenceOrchardLevel { try OrchardFixtures.fxSmall() }
    /// Counterexample 1, certified impossible.
    static func scorch() throws -> InterferenceOrchardLevel { try OrchardFixtures.cxScorch() }
    /// Counterexample 2, one setting solves.
    static func delay() throws -> InterferenceOrchardLevel { try OrchardFixtures.cxDelay() }
    /// Counterexample 3, the 12 settings with emitter 0 off solve.
    static func off() throws -> InterferenceOrchardLevel { try OrchardFixtures.cxOff() }
    /// Every setting of `level` (agent B's shared enumeration).
    static func allSettings(_ level: InterferenceOrchardLevel) -> [OrchardSetting] {
        OrchardFixtures.allSettings(level)
    }
    /// Checks `actual` against `pinned` by the "RECORD" rule (agent B's shared `checkPin`).
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        OrchardFixtures.checkPin(label, actual, pinned)
    }
}

@Suite struct InterferenceOrchardPuzzleTests {
    typealias Puzzle = InterferenceOrchardPuzzle
    typealias Level = InterferenceOrchardLevel
    typealias Field = InterferenceOrchardField
    private typealias Fixture = OrchardPuzzleFixture

    /// The validator's explored count on fx-small at maxLength 8: "RECORD" until the first host run is compared with
    /// the model's 1,152 (file header); then the lead pins it.
    static let pinnedExplored: String = "1152"

    /// The dial step of `control` by `direction` (+1 or −1); traps on any other direction.
    static func d(_ control: Int, _ direction: Int) -> DialTurn {
        guard let turn = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return turn
    }

    /// The setting of `powers` and `phases`.
    static func s(_ powers: [Int], _ phases: [Int]) -> OrchardSetting {
        OrchardSetting(powers: powers, phases: phases)
    }

    /// The only solution of fx-small.
    static let smallSolution: OrchardSetting = s([2, 2, 2], [3, 6, 8])

    /// The fx-small witness written out: control 0 (a0) +1, control 2 (a1) −1, control 3 (p1) +1 twice.
    static let witness: [DialTurn] = [d(0, 1), d(2, -1), d(3, 1), d(3, 1)]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [OrchardSetting] {
        var seen: Set<OrchardSetting> = [puzzle.start]
        var queue: [OrchardSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: OrchardSetting = queue[head]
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

    /// The dial steps of `level` in `state`, written independently: every emitter that is not pinned, in order;
    /// power +1 unless at 3, power −1 unless at 0, phase +1, phase −1.
    static func expectedTurns(_ level: Level, _ state: OrchardSetting) -> [DialTurn] {
        var result: [DialTurn] = []
        for emitter in 0..<state.powers.count where !level.pinned.contains(emitter) {
            if state.powers[emitter] < 3 { result.append(d(2 * emitter, 1)) }
            if state.powers[emitter] > 0 { result.append(d(2 * emitter, -1)) }
            result.append(d(2 * emitter + 1, 1))
            result.append(d(2 * emitter + 1, -1))
        }
        return result
    }

    /// The breadth-first distance of every reachable state and the number of shortest move sequences to it, counted
    /// independently of the validator (no saturation, solved states expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([OrchardSetting: Int], [OrchardSetting: Int]) {
        var distance: [OrchardSetting: Int] = [puzzle.start: 0]
        var count: [OrchardSetting: Int] = [puzzle.start: 1]
        var queue: [OrchardSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: OrchardSetting = queue[head]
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

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        #expect(puzzle.rulesID == "r03-g15-interference-orchard")
        #expect(puzzle.start == Self.s([1, 3, 2], [3, 4, 8]))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.off())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == Self.s([3, 2], [8, 0]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        // At the start emitter 0 is at power 1 (both power steps) and emitter 1 at power 3 (no +1): 7 moves.
        let startMoves: [DialTurn] = [
            Self.d(0, 1), Self.d(0, -1), Self.d(1, 1), Self.d(1, -1), Self.d(2, -1), Self.d(3, 1), Self.d(3, -1),
        ]
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Self.expectedTurns(small.level, small.start) == startMoves)
        #expect(Field.turns(small.level, small.start) == startMoves)
        let states: [OrchardSetting] = Self.reachable(small)
        #expect(states.count == 2_304)
        #expect(states.count == small.level.settingCount)
        #expect(Set(states) == Set(Fixture.allSettings(small.level)))
        var eight: Int = 0
        for state in states {
            let moves: [DialTurn] = small.moves(in: state)
            #expect(moves == Self.expectedTurns(small.level, state), "state \(state.line)")
            #expect(moves.count >= 6 && moves.count <= 8, "state \(state.line)")
            if moves.count == 8 { eight += 1 }
            // Pinned emitter 2 keeps its dials in every reachable state.
            #expect(state.powers[2] == 2 && state.phases[2] == 8, "state \(state.line)")
        }
        // Powers 1 or 2 on both emitters give 8 moves: 2 · 2 · 12 · 12 = 576 states.
        #expect(eight == 576)
        // Counterexample 3: one turnable emitter at power 3, 48 states.
        let off: Puzzle = Puzzle(level: try Fixture.off())
        #expect(off.moves(in: off.start) == [Self.d(0, -1), Self.d(1, 1), Self.d(1, -1)])
        let offStates: [OrchardSetting] = Self.reachable(off)
        #expect(offStates.count == 48)
        for state in offStates {
            #expect(off.moves(in: state) == Self.expectedTurns(off.level, state), "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: OrchardSetting = small.start
        // Explicit refusals: the pinned emitter, the power stop, controls of no emitter.
        let refused: [DialTurn] = [
            Self.d(4, 1), Self.d(4, -1), Self.d(5, 1), Self.d(5, -1), Self.d(2, 1), Self.d(-1, 1), Self.d(6, 1),
            Self.d(7, -1), Self.d(100, 1),
        ]
        for turn in refused {
            #expect(small.apply(turn, to: start) == nil, "\(turn)")
        }
        #expect(small.apply(Self.d(0, -1), to: start) == Self.s([0, 3, 2], [3, 4, 8]))
        #expect(small.apply(Self.d(1, 1), to: start) == Self.s([1, 3, 2], [4, 4, 8]))
        #expect(small.apply(Self.d(3, -1), to: start) == Self.s([1, 3, 2], [3, 3, 8]))
        // A power stop at 0: emitter 0 off, then −1 again.
        let dark: OrchardSetting = Self.s([0, 3, 2], [3, 4, 8])
        #expect(small.apply(Self.d(0, -1), to: dark) == nil)
        #expect(small.apply(Self.d(1, -1), to: Self.s([0, 3, 2], [0, 4, 8])) == Self.s([0, 3, 2], [11, 4, 8]))

        // After several prefixes, every dial in both directions is accepted by the play exactly when `apply` gives a
        // setting, and then with that setting and one more move.
        let prefixes: [[DialTurn]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        #expect(accepted == 23)
        #expect(refusedCount == 13)

        // Counterexample 3: the pinned emitter and the stop are refused by both.
        let off: Puzzle = Puzzle(level: try Fixture.off())
        let offCounts: (Int, Int) = Self.compareWithPlay(off, prefix: [])
        #expect(offCounts.0 == 3)
        #expect(offCounts.1 == 5)
        #expect(off.apply(Self.d(4, 1), to: off.start) == nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every dial of the level in both directions with the play:
    /// the play accepts the turn exactly when `apply` gives a setting, and then reaches it with one more move.
    /// Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [DialTurn]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: InterferenceOrchardPlay = InterferenceOrchardPlay(level: level)
        var tick: Int = 0
        for turn in prefix {
            let id: String = Field.dialID(level, control: turn.control) ?? "?"
            let result: Result<InterferenceOrchardPlay.Outcome, ActionRejected> =
                base.apply(.turn(dial: id, direction: turn.direction, tick: tick))
            #expect(result == .success(.open), "\(turn)")
            tick += 1
        }
        #expect(base.moves == prefix.count)
        let state: OrchardSetting = base.setting
        var accepted: Int = 0
        var refused: Int = 0
        let directions: [Int] = [1, -1]
        for control in 0..<(2 * level.emitterCells.count) {
            for direction in directions {
                let turn: DialTurn = Self.d(control, direction)
                let applied: OrchardSetting? = puzzle.apply(turn, to: state)
                guard let id = Field.dialID(level, control: control) else {
                    Issue.record("control \(control) has no id")
                    continue
                }
                var play: InterferenceOrchardPlay = base
                let result: Result<InterferenceOrchardPlay.Outcome, ActionRejected> =
                    play.apply(.turn(dial: id, direction: direction, tick: tick))
                switch result {
                case .success:
                    #expect(play.setting == applied, "\(control) \(direction)")
                    #expect(play.moves == prefix.count + 1, "\(control) \(direction)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(control) \(direction)")
                    let reasons: Set<ActionRejected.Reason> = [.pinnedEmitter, .powerStop]
                    #expect(reasons.contains(rejection.reason), "\(control) \(direction)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let states: [OrchardSetting] = Self.reachable(puzzle)
        #expect(states.count == 2_304)
        var solved: [OrchardSetting] = []
        for state in states {
            let judged: Bool = Field.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            let physical: Bool = Field.physicalJudge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == physical, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.smallSolution])

        // Counterexample 2: exactly one of its 48 settings solves.
        let delay: Puzzle = Puzzle(level: try Fixture.delay())
        var delaySolved: [OrchardSetting] = []
        let delayStates: [OrchardSetting] = Self.reachable(delay)
        #expect(delayStates.count == 48)
        for state in delayStates {
            #expect(delay.isSolved(state) == (Field.judge(delay.level, state) == .solved), "\(state.line)")
            if delay.isSolved(state) { delaySolved.append(state) }
        }
        #expect(delaySolved == [Self.s([3, 3], [9, 5])])

        // Counterexample 3: the 12 settings with emitter 0 off solve, whatever its phase.
        let off: Puzzle = Puzzle(level: try Fixture.off())
        var offSolved: Set<OrchardSetting> = []
        for state in Self.reachable(off) {
            #expect(off.isSolved(state) == (Field.judge(off.level, state) == .solved), "\(state.line)")
            if off.isSolved(state) { offSolved.insert(state) }
        }
        var expectedOff: Set<OrchardSetting> = []
        for phase in 0..<12 { expectedOff.insert(Self.s([0, 2], [phase, 0])) }
        #expect(offSolved == expectedOff)

        // Counterexample 1 is never solved, whatever the orchard shows.
        let scorch: Puzzle = Puzzle(level: try Fixture.scorch())
        let scorchStates: [OrchardSetting] = Self.reachable(scorch)
        #expect(scorchStates.count == 48)
        for state in scorchStates {
            #expect(!scorch.isSolved(state), "state \(state.line)")
            #expect(Field.physicalJudge(scorch.level, state) != .solved, "state \(state.line)")
        }
    }

    @Test func ownSearchCountsTwelveShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let result: ([OrchardSetting: Int], [OrchardSetting: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 2_304)
        #expect(result.0[Self.smallSolution] == 4)
        #expect(result.1[Self.smallSolution] == 12)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 17)
        var withinEight: Int = 0
        for value in result.0.values where value <= 8 { withinEight += 1 }
        #expect(withinEight == 1_152)
        // The witness replays to the solution.
        var state: OrchardSetting = puzzle.start
        for turn in Self.witness {
            guard let next = puzzle.apply(turn, to: state) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            state = next
        }
        #expect(state == Self.smallSolution)
        #expect(puzzle.isSolved(state))
    }

    @Test func certifyValidWithShortestFour() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 8)
        let promises: [PuzzleUniqueness] = [.goal, .none]
        var explored: [Int] = []
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: Self.witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 4, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 2, "promise \(promise)")
            #expect(certificate.maxBranching == 8, "promise \(promise)")
            explored.append(certificate.explored)
        }
        #expect(explored.count == 2)
        #expect(explored[0] == explored[1])
        // The model gives 1,152 (file header); read from the first host run and compared there.
        print("InterferenceOrchardPuzzleTests explored at maxLength 8: \(explored[0]) (model 1152)")
        Fixture.checkPin("explored", String(explored[0]), Self.pinnedExplored)
        // The whole setting space: maxLength 17 (the farthest setting) explores all 2,304 settings.
        let whole: FairnessBudget = try FairnessBudget(maxLength: 17)
        let wholeLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                       solution: Self.witness, uniqueness: .goal,
                                                                       budget: whole)
        let wholeCertificate: PuzzleCertificate = PuzzleValidator.certify(wholeLevel, rules: puzzle)
        #expect(wholeCertificate.verdict == .valid)
        #expect(wholeCertificate.explored == 2_304)
        #expect(wholeCertificate.shortest == 4)
        #expect(wholeCertificate.solvedStates == 1)
        #expect(wholeCertificate.shortestPaths == 2)
        #expect(wholeCertificate.maxBranching == 8)
        // Twelve sequences share the shortest length, so the solution promise does not hold.
        let solution: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: Self.witness, uniqueness: .solution,
                                                                     budget: budget)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(solution, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 4)
    }

    @Test func certifyCounterexamplesTwoAndThree() throws {
        let budget: FairnessBudget = try FairnessBudget(maxLength: 8)
        // Counterexample 2: five phase steps down (2 → 9 through 0 and 11), the only shortest path.
        let delay: Puzzle = Puzzle(level: try Fixture.delay())
        let delayWitness: [DialTurn] = [Self.d(1, -1), Self.d(1, -1), Self.d(1, -1), Self.d(1, -1), Self.d(1, -1)]
        let delayLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: delay.rulesID, start: delay.start,
                                                                       solution: delayWitness, uniqueness: .solution,
                                                                       budget: budget)
        let delayCertificate: PuzzleCertificate = PuzzleValidator.certify(delayLevel, rules: delay)
        #expect(delayCertificate.verdict == .valid)
        #expect(delayCertificate.shortest == 5)
        #expect(delayCertificate.solvedStates == 1)
        #expect(delayCertificate.shortestPaths == 1)
        #expect(delayCertificate.maxBranching == 4)
        #expect(delayCertificate.explored == 47)
        // Counterexample 3: power 3 → 0 in three steps; 12 solved settings, so the goal promise fails, while the
        // nearest solution has one shortest path (decision 7: the compiler must certify with `.goal`).
        let off: Puzzle = Puzzle(level: try Fixture.off())
        let offWitness: [DialTurn] = [Self.d(0, -1), Self.d(0, -1), Self.d(0, -1)]
        let goal: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: off.rulesID, start: off.start,
                                                                 solution: offWitness, uniqueness: .goal,
                                                                 budget: budget)
        let goalCertificate: PuzzleCertificate = PuzzleValidator.certify(goal, rules: off)
        #expect(goalCertificate.verdict == .notUnique)
        #expect(goalCertificate.shortest == 3)
        #expect(goalCertificate.solvedStates == 2)
        let path: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: off.rulesID, start: off.start,
                                                                 solution: offWitness, uniqueness: .solution,
                                                                 budget: budget)
        let pathCertificate: PuzzleCertificate = PuzzleValidator.certify(path, rules: off)
        #expect(pathCertificate.verdict == .valid)
        #expect(pathCertificate.shortest == 3)
        #expect(pathCertificate.shortestPaths == 1)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 8)
        // A pinned emitter, a power stop and a control of no emitter are not moves of the start.
        let illegal: [DialTurn] = [Self.d(4, 1), Self.d(5, -1), Self.d(2, 1), Self.d(6, 1)]
        for turn in illegal {
            var solution: [DialTurn] = [turn]
            for move in Self.witness { solution.append(move) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(turn)")
        }
        // Three of the four witness steps do not solve; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(3)),
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // A certified-impossible level certifies no witness, not even the one-step power 3 that would solve if
        // scorching were ignored.
        let scorch: Puzzle = Puzzle(level: try Fixture.scorch())
        let first: [DialTurn] = scorch.moves(in: scorch.start)
        #expect(first.count == 4)
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: scorch.rulesID, start: scorch.start,
                                                                    solution: [Self.d(0, 1)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: scorch).verdict == .notSolved)
    }
}
