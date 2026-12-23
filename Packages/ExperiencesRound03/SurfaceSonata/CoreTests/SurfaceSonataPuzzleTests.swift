// SurfaceSonataPuzzleTests — feature R03-G14-01 T-R03G1401-014 (agent C) (FR-R03G1401-010; User Story 5;
// SC-R03G1401-006; analyze amendment U1; contracts/surface-sonata-core.md). Surface Sonata as a puzzle contract: the
// rules id and start; the moves in their fixed order (`SurfaceSonataMembrane.turns`: each turnable patch in order,
// frequency +1, −1, phase +1, −1, a frequency step past 1 or 4 left out) on every reachable state, equal to an
// independent list written here; `apply` returns nil exactly where the play refuses the turn of that dial (a pinned
// patch, a frequency stop; a control of no patch has no id and is refused too) and otherwise the play's setting;
// `isSolved` equals the judgement on all 2,304 reachable settings of `r03-g14-fx-small`, exactly one of which solves
// (frequencies 4 3 2, phases 1 2 1), equals it on the 48 of counterexample 3 (one solves: patch 0 frequency 4 phase
// 9) and is never true on the 48 reachable settings of counterexamples 1 and 2; the test's own breadth-first search
// finds the solution 4 steps away by exactly 12 shortest sequences and the farthest setting 18 steps away;
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 8)` and the witness
// control 1 −1, control 2 +1 twice, control 3 −1 gives `valid` with shortest 4, one solved setting, branching 8 and
// a saturated path count of 2 (SC-R03G1401-006); `.solution` is `notUnique` (12 shortest sequences); an illegal move
// is named and a witness that does not solve is refused.
//
// NOTE for the lead (explored count): `explored` is the number of settings the validator discovers within
// `maxLength` steps. With `FairnessBudget(maxLength: 8)` (tasks.md T-014, amendment U1) that is 1,004, not 2,304:
// fx-small's settings lie 0 … 18 steps from the start (1 / 6 / 19 / 44 / 83 / 134 / 191 / 244 / 282 at 0 … 8 steps).
// The test asserts 1,004 at maxLength 8 and adds a certification at maxLength 18 that explores all 2,304. Both values
// come from agent C's Python model of `PuzzleValidator.certify` over the lead's model.py (2026-12-22).
//
// ASSUMPTIONS (agent B's fixtures): `SonataFixtures.fxSmall`, `.cxTeeter`, `.cxClash`, `.cxSteep` are static
// `SurfaceSonataLevel` values, read only in `SonataPuzzleFixture`. Settings with `SonataSetting(frequencies:phases:)`,
// moves with `DialTurn(control:direction:)`. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

/// The fixture levels of the puzzle tests; the only place that names agent B's fixture API.
private enum SonataPuzzleFixture {
    /// `r03-g14-fx-small`.
    static func small() throws -> SurfaceSonataLevel { try SonataFixtures.fxSmall() }
    /// Counterexample 1, certified impossible.
    static func teeter() throws -> SurfaceSonataLevel { try SonataFixtures.cxTeeter() }
    /// Counterexample 2, no setting solves.
    static func clash() throws -> SurfaceSonataLevel { try SonataFixtures.cxClash() }
    /// Counterexample 3, one setting solves.
    static func steep() throws -> SurfaceSonataLevel { try SonataFixtures.cxSteep() }
}

@Suite struct SurfaceSonataPuzzleTests {
    typealias Puzzle = SurfaceSonataPuzzle
    typealias Level = SurfaceSonataLevel
    private typealias Fixture = SonataPuzzleFixture

    /// The dial step of `control` by `direction` (+1 or −1); traps on any other direction.
    static func d(_ control: Int, _ direction: Int) -> DialTurn {
        guard let turn = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return turn
    }

    /// The setting of `frequencies` and `phases`.
    static func s(_ frequencies: [Int], _ phases: [Int]) -> SonataSetting {
        SonataSetting(frequencies: frequencies, phases: phases)
    }

    /// The only solution of fx-small.
    static let smallSolution: SonataSetting = s([4, 3, 2], [1, 2, 1])

    /// The fx-small witness written out: control 1 (p0) −1, control 2 (f1) +1 twice, control 3 (p1) −1.
    static let witness: [DialTurn] = [d(1, -1), d(2, 1), d(2, 1), d(3, -1)]

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [SonataSetting] {
        var seen: Set<SonataSetting> = [puzzle.start]
        var queue: [SonataSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: SonataSetting = queue[head]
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

    /// The dial steps of `level` in `state`, written independently: every patch that is not pinned, in order;
    /// frequency +1 unless at 4, frequency −1 unless at 1, phase +1, phase −1.
    static func expectedTurns(_ level: Level, _ state: SonataSetting) -> [DialTurn] {
        var result: [DialTurn] = []
        for patch in 0..<state.frequencies.count where !level.pinned.contains(patch) {
            if state.frequencies[patch] < 4 { result.append(d(2 * patch, 1)) }
            if state.frequencies[patch] > 1 { result.append(d(2 * patch, -1)) }
            result.append(d(2 * patch + 1, 1))
            result.append(d(2 * patch + 1, -1))
        }
        return result
    }

    /// The breadth-first distance of every reachable state and the number of shortest move sequences to it, counted
    /// independently of the validator (no saturation).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([SonataSetting: Int], [SonataSetting: Int]) {
        var distance: [SonataSetting: Int] = [puzzle.start: 0]
        var count: [SonataSetting: Int] = [puzzle.start: 1]
        var queue: [SonataSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: SonataSetting = queue[head]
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
        #expect(puzzle.rulesID == "r03-g14-surface-sonata")
        #expect(puzzle.start == Self.s([4, 1, 2], [2, 3, 1]))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.steep())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start == Self.s([4, 2], [1, 5]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        // At the start patch 0 is at frequency 4 (no +1) and patch 1 at frequency 1 (no −1): 6 moves.
        let startMoves: [DialTurn] = [
            Self.d(0, -1), Self.d(1, 1), Self.d(1, -1), Self.d(2, 1), Self.d(3, 1), Self.d(3, -1),
        ]
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Self.expectedTurns(small.level, small.start) == startMoves)
        #expect(SurfaceSonataMembrane.turns(small.level, small.start) == startMoves)
        let states: [SonataSetting] = Self.reachable(small)
        #expect(states.count == 2_304)
        #expect(states.count == small.level.settingCount)
        var eight: Int = 0
        for state in states {
            let moves: [DialTurn] = small.moves(in: state)
            #expect(moves == Self.expectedTurns(small.level, state), "state \(state.line)")
            #expect(moves.count >= 6 && moves.count <= 8, "state \(state.line)")
            if moves.count == 8 { eight += 1 }
            // Pinned patch 2 keeps its dials in every reachable state.
            #expect(state.frequencies[2] == 2 && state.phases[2] == 1, "state \(state.line)")
        }
        // Frequencies 2 or 3 on both patches give 8 moves: 2 · 2 · 12 · 12 = 576 states.
        #expect(eight == 576)
        // Counterexample 3: one turnable patch, 48 states.
        let steep: Puzzle = Puzzle(level: try Fixture.steep())
        #expect(steep.moves(in: steep.start) == [Self.d(0, -1), Self.d(1, 1), Self.d(1, -1)])
        let steepStates: [SonataSetting] = Self.reachable(steep)
        #expect(steepStates.count == 48)
        for state in steepStates {
            #expect(steep.moves(in: state) == Self.expectedTurns(steep.level, state), "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let start: SonataSetting = small.start
        // Explicit refusals: the pinned patch, both stops, controls of no patch.
        let refused: [DialTurn] = [
            Self.d(4, 1), Self.d(4, -1), Self.d(5, 1), Self.d(5, -1), Self.d(0, 1), Self.d(2, -1), Self.d(-1, 1),
            Self.d(6, 1), Self.d(7, -1), Self.d(100, 1),
        ]
        for turn in refused {
            #expect(small.apply(turn, to: start) == nil, "\(turn)")
        }
        #expect(small.apply(Self.d(0, -1), to: start) == Self.s([3, 1, 2], [2, 3, 1]))
        #expect(small.apply(Self.d(1, 1), to: start) == Self.s([4, 1, 2], [3, 3, 1]))
        #expect(small.apply(Self.d(3, -1), to: start) == Self.s([4, 1, 2], [2, 2, 1]))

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
        #expect(accepted == 20)
        #expect(refusedCount == 16)

        // Counterexample 3: the pinned patch and the stop are refused by both.
        let steep: Puzzle = Puzzle(level: try Fixture.steep())
        let steepCounts: (Int, Int) = Self.compareWithPlay(steep, prefix: [])
        #expect(steepCounts.0 == 3)
        #expect(steepCounts.1 == 5)
        #expect(steep.apply(Self.d(4, 1), to: steep.start) == nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every dial of the level in both directions with the play:
    /// the play accepts the turn exactly when `apply` gives a setting, and then reaches it with one more move.
    /// Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [DialTurn]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: SurfaceSonataPlay = SurfaceSonataPlay(level: level)
        var tick: Int = 0
        for turn in prefix {
            let id: String = SurfaceSonataMembrane.dialID(level, control: turn.control) ?? "?"
            let result: Result<SurfaceSonataPlay.Outcome, ActionRejected> =
                base.apply(.turn(dial: id, direction: turn.direction, tick: tick))
            #expect(result == .success(.open), "\(turn)")
            tick += 1
        }
        #expect(base.moves == prefix.count)
        let state: SonataSetting = base.setting
        var accepted: Int = 0
        var refused: Int = 0
        let directions: [Int] = [1, -1]
        for control in 0..<(2 * level.amplitudes.count) {
            for direction in directions {
                let turn: DialTurn = Self.d(control, direction)
                let applied: SonataSetting? = puzzle.apply(turn, to: state)
                guard let id = SurfaceSonataMembrane.dialID(level, control: control) else {
                    Issue.record("control \(control) has no id")
                    continue
                }
                var play: SurfaceSonataPlay = base
                let result: Result<SurfaceSonataPlay.Outcome, ActionRejected> =
                    play.apply(.turn(dial: id, direction: direction, tick: tick))
                switch result {
                case .success:
                    #expect(play.setting == applied, "\(control) \(direction)")
                    #expect(play.moves == prefix.count + 1, "\(control) \(direction)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(control) \(direction)")
                    let reasons: Set<ActionRejected.Reason> = [.pinnedPatch, .frequencyStop]
                    #expect(reasons.contains(rejection.reason), "\(control) \(direction)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let states: [SonataSetting] = Self.reachable(puzzle)
        #expect(states.count == 2_304)
        var solved: [SonataSetting] = []
        for state in states {
            let judged: Bool = SurfaceSonataMembrane.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.line)")
            let physical: Bool = SurfaceSonataMembrane.physicalJudge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == physical, "state \(state.line)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.smallSolution])

        // Counterexample 3: exactly one of its 48 settings solves.
        let steep: Puzzle = Puzzle(level: try Fixture.steep())
        var steepSolved: [SonataSetting] = []
        for state in Self.reachable(steep) {
            #expect(steep.isSolved(state) == (SurfaceSonataMembrane.judge(steep.level, state) == .solved))
            if steep.isSolved(state) { steepSolved.append(state) }
        }
        #expect(steepSolved == [Self.s([4, 2], [9, 5])])

        // Counterexamples 1 and 2 are never solved, whatever the membrane shows.
        let unsolvable: [Level] = [try Fixture.teeter(), try Fixture.clash()]
        for level in unsolvable {
            let impossible: Puzzle = Puzzle(level: level)
            let impossibleStates: [SonataSetting] = Self.reachable(impossible)
            #expect(impossibleStates.count == 48, "\(level.id)")
            for state in impossibleStates {
                #expect(!impossible.isSolved(state), "\(level.id) state \(state.line)")
                #expect(SurfaceSonataMembrane.physicalJudge(level, state) != .solved, "\(level.id) \(state.line)")
            }
        }
    }

    @Test func ownSearchCountsTwelveShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let result: ([SonataSetting: Int], [SonataSetting: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 2_304)
        #expect(result.0[Self.smallSolution] == 4)
        #expect(result.1[Self.smallSolution] == 12)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 18)
        var withinEight: Int = 0
        for value in result.0.values where value <= 8 { withinEight += 1 }
        #expect(withinEight == 1_004)
        // The witness replays to the solution.
        var state: SonataSetting = puzzle.start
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
            #expect(certificate.explored == 1_004, "promise \(promise)")
        }
        // The whole setting space: maxLength 18 (the farthest setting) explores all 2,304 settings.
        let whole: FairnessBudget = try FairnessBudget(maxLength: 18)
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

    @Test func certifyCounterexampleThreeHasOneShortestPath() throws {
        let steep: Puzzle = Puzzle(level: try Fixture.steep())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 8)
        let witness: [DialTurn] = [Self.d(1, -1), Self.d(1, -1), Self.d(1, -1), Self.d(1, -1)]
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: steep.rulesID, start: steep.start,
                                                                  solution: witness, uniqueness: .solution,
                                                                  budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: steep)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 4)
        #expect(certificate.solvedStates == 1)
        #expect(certificate.shortestPaths == 1)
        #expect(certificate.maxBranching == 4)
        #expect(certificate.explored == 47)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 8)
        // A pinned patch, a frequency stop and a control of no patch are not moves of the start.
        let illegal: [DialTurn] = [Self.d(4, 1), Self.d(0, 1), Self.d(2, -1), Self.d(6, 1)]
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
        // A certified-impossible level certifies no witness.
        let teeter: Puzzle = Puzzle(level: try Fixture.teeter())
        let first: [DialTurn] = teeter.moves(in: teeter.start)
        #expect(first.count == 4)
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: teeter.rulesID, start: teeter.start,
                                                                    solution: [first[0]], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: teeter).verdict == .notSolved)
    }
}
