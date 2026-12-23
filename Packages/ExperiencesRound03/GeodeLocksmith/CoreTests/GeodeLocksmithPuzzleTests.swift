// GeodeLocksmithPuzzleTests — feature R03-G25-01 T-R03G2501-013 (agent D) (User Story 5; SC-R03G2501-006; research
// S5; contracts/geode-locksmith-core.md). Geode Locksmith as a puzzle contract: the rules id and start; the moves in
// their fixed order (`GeodeLocksmithGeode.moves`: every free ring inside out with steps +1 and −1, the cut's normal
// +1 and −1, the cut's offset +1 and −1 where it stays in −R … R; 8 moves on the fixture's 648 states with an inner
// offset and 7 on its 432 states with the offset at −2 or 2; 6 and 5 on `r03-g25-locked`, whose ring 2 keeps its
// stored turn); `apply` returns nil exactly where the play refuses the edit (an unknown ring, a step other than +1 or
// −1, a locked ring, an offset beyond −R or R) and otherwise gives the play's state (the budget belongs to the play,
// not to the rules); `isSolved` equals "`physicalJudge` is solved" and the independent judgement
// (`GeodeLocksmithPlain`) on every state of the fixture (1 of 1,080: `43/2/1`) and of the nine other fixed levels;
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 4)` and the 4-edit
// witness (g1 −1, g2 +1, g2 +1, cut +1) gives `valid` with shortest 4, 1 solved state, 2 shortest paths (saturated)
// and branching 8 (SC-R03G2501-006); `.solution` gives `notUnique` (12 shortest sequences reach `43/2/1`); an
// illegal move is named and a witness that does not solve is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of states the validator discovers within
// `maxLength` edits (a solved state is counted but not expanded; the only one lies at depth 4, so nothing is cut off
// below). The model gives 260 states within 4 edits (the start included); the value is printed and read from the first
// host run through `checkPin("explored-4", …, "RECORD")` and compared with 260 there (soft: printed with the model
// value and bounded by 1,080); a difference is traced, not pinned blindly.
//
// Every number was produced by the lead's independent Python model (model.py, levels.py, pins.py) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

@Suite struct GeodeLocksmithPuzzleTests {
    typealias Puzzle = GeodeLocksmithPuzzle
    typealias Level = GeodeLocksmithLevel
    typealias Geode = GeodeLocksmithGeode
    typealias Play = GeodeLocksmithPlay
    typealias State = GeodeLocksmithState
    typealias Edit = GeodeLocksmithEdit
    typealias Fixture = GeodeLocksmithFixtures
    typealias Plain = GeodeLocksmithPlain

    /// The validator's explored count on fx-small at maxLength 4: "RECORD" until the first host run is compared with
    /// the model's 260 (file header); then the lead pins it.
    static let pinnedExploredFour: String = "260"

    /// The model's number of states within 4 edits of the fixture's start (the start included).
    static let modelExplored: Int = 260

    /// The number of states of an R = 2 level whose rings are both free: 6 · 6 turns, 6 normals, 5 offsets.
    static let stateCount: Int = 1080

    /// The fx-small solving state.
    static let smallSolution: String = "43/2/1"

    /// The fx-small witness from `51/1/1`: g1 −1, g2 +1, g2 +1, cut +1.
    static let witness: [Edit] = [
        .turnRing(ring: 0, step: -1), .turnRing(ring: 1, step: 1), .turnRing(ring: 1, step: 1), .turnCut(step: 1),
    ]

    /// The play action of `edit` on `tick`, with the ring id `g<ring + 1>` (also out of range: `g0`, `g3`).
    static func action(_ edit: Edit, tick: Int) -> GeodeLocksmithAction {
        switch edit {
        case .turnRing(let ring, let step):
            let id: String = ring >= 0 && ring < Int.max ? "g\(ring + 1)" : "g\(ring)"
            return .turnRing(ring: id, step: step, tick: tick)
        case .turnCut(let step):
            return .turnCut(step: step, tick: tick)
        case .shiftCut(let step):
            return .shiftCut(step: step, tick: tick)
        }
    }

    /// Whether `judgement` is `solved`.
    static func isSolvedJudgement(_ judgement: GeodeLocksmithJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [State] {
        var seen: Set<State> = [puzzle.start]
        var queue: [State] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: State = queue[head]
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

    /// The moves of `state` written out by the contract: every free ring inside out (+1, −1), the normal (+1, −1),
    /// the offset (+1, −1) where it stays in −R … R.
    static func expectedMoves(_ level: Level, _ state: State) -> [Edit] {
        var result: [Edit] = []
        let steps: [Int] = [1, -1]
        for ring in level.freeRings {
            for step in steps { result.append(.turnRing(ring: ring, step: step)) }
        }
        for step in steps { result.append(.turnCut(step: step)) }
        for step in steps where abs(state.cutOffset + step) <= level.rings { result.append(.shiftCut(step: step)) }
        return result
    }

    /// `value` modulo 6 in 0 … 5.
    static func sixth(_ value: Int) -> Int {
        ((value % 6) + 6) % 6
    }

    /// The state `state` after `edit`, built directly (never through the kernel).
    static func direct(_ state: State, _ edit: Edit) -> State {
        var turns: [Int] = state.turns
        var normal: Int = state.cutNormal
        var offset: Int = state.cutOffset
        switch edit {
        case .turnRing(let ring, let step): turns[ring] = Self.sixth(turns[ring] + step)
        case .turnCut(let step): normal = Self.sixth(normal + step)
        case .shiftCut(let step): offset += step
        }
        return State(turns: turns, cutNormal: normal, cutOffset: offset)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(puzzle.rulesID == "r03-g25-geode-locksmith")
        #expect(puzzle.start.line == "51/1/1")
        #expect(puzzle.start == puzzle.level.startState)
        #expect(puzzle.start.turns.count == 2)
        #expect(puzzle.level.freeRings == [0, 1])
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "00/2/0")
        #expect(other.level.locked == [1])
        #expect(other.level.freeRings == [0])
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        // The start `51/1/1`: g1 +1, −1; g2 +1, −1; cut +1, −1; shift +1, −1.
        let startMoves: [Edit] = [
            .turnRing(ring: 0, step: 1), .turnRing(ring: 0, step: -1), .turnRing(ring: 1, step: 1),
            .turnRing(ring: 1, step: -1), .turnCut(step: 1), .turnCut(step: -1), .shiftCut(step: 1),
            .shiftCut(step: -1),
        ]
        #expect(startMoves.count == 8)
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Geode.moves(small.level, small.start) == startMoves)
        let startReached: [String] = [
            "01/1/1", "41/1/1", "52/1/1", "50/1/1", "51/2/1", "51/0/1", "51/1/2", "51/1/0",
        ]
        var reachedLines: [String] = []
        for move in startMoves {
            if let next = small.apply(move, to: small.start) { reachedLines.append(next.line) }
        }
        #expect(reachedLines == startReached)
        let states: [State] = Self.reachable(small)
        #expect(states.count == Self.stateCount)
        var mismatches: Int = 0
        var eight: Int = 0
        var seven: Int = 0
        for state in states {
            let moves: [Edit] = small.moves(in: state)
            if moves != Self.expectedMoves(small.level, state) {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves != Geode.moves(small.level, state) {
                mismatches += 1
                Issue.record("puzzle and geode moves differ at \(state.line)")
            }
            if moves.count == 8 { eight += 1 }
            if moves.count == 7 { seven += 1 }
            // The states the moves reach, in order, equal the states built directly.
            for move in moves {
                let next: State? = small.apply(move, to: state)
                if next != Self.direct(state, move) {
                    mismatches += 1
                    Issue.record("apply differs at \(state.line) \(move)")
                }
            }
        }
        #expect(mismatches == 0)
        #expect(eight == 648)
        #expect(seven == 432)
        // The reachable states are exactly the fixtures' 1,080 states.
        var reachableLines: Set<String> = []
        for state in states { reachableLines.insert(state.line) }
        var allLines: Set<String> = []
        for state in Fixture.allStates(small.level) { allLines.insert(state.line) }
        #expect(reachableLines == allLines)

        // `r03-g25-locked` (start `00/2/0`, ring index 1 locked): g1 +1, −1; cut +1, −1; shift +1, −1.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedMoves: [Edit] = [
            .turnRing(ring: 0, step: 1), .turnRing(ring: 0, step: -1), .turnCut(step: 1), .turnCut(step: -1),
            .shiftCut(step: 1), .shiftCut(step: -1),
        ]
        #expect(locked.moves(in: locked.start) == lockedMoves)
        let lockedReached: [String] = ["10/2/0", "50/2/0", "00/3/0", "00/1/0", "00/2/1", "00/2/-1"]
        var lockedLines: [String] = []
        for move in lockedMoves {
            if let next = locked.apply(move, to: locked.start) { lockedLines.append(next.line) }
        }
        #expect(lockedLines == lockedReached)
        let lockedStates: [State] = Self.reachable(locked)
        #expect(lockedStates.count == 180)
        var lockedSix: Int = 0
        for state in lockedStates {
            let moves: [Edit] = locked.moves(in: state)
            #expect(moves == Self.expectedMoves(locked.level, state), "state \(state.line)")
            #expect(moves.count == 6 || moves.count == 5, "state \(state.line)")
            if moves.count == 6 { lockedSix += 1 }
            #expect(state.turns.count == 2 && state.turns[1] == 0, "state \(state.line)")
        }
        #expect(lockedSix == 108)
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let start: State = small.start
        // Explicit refusals at the start `51/1/1`: rings outside 0 … 1, steps other than ±1.
        let refused: [Edit] = [
            .turnRing(ring: 2, step: 1), .turnRing(ring: -1, step: 1), .turnRing(ring: 0, step: 0),
            .turnRing(ring: 0, step: 2), .turnRing(ring: 1, step: -2), .turnCut(step: 0), .turnCut(step: 2),
            .shiftCut(step: 0), .shiftCut(step: -2), .turnRing(ring: Int.max, step: 1),
            .turnRing(ring: Int.min, step: -1), .turnCut(step: Int.max), .shiftCut(step: Int.min),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
            #expect(Geode.applied(small.level, start, move) == nil, "\(move)")
        }
        #expect(small.apply(.turnRing(ring: 0, step: -1), to: start)?.line == "41/1/1")
        #expect(small.apply(.turnCut(step: -1), to: start)?.line == "51/0/1")
        // Shifting to the edge, then beyond it, is refused; shifting back restores the state.
        let raised: State? = small.apply(.shiftCut(step: 1), to: start)
        #expect(raised?.line == "51/1/2")
        if let raised {
            #expect(small.apply(.shiftCut(step: 1), to: raised) == nil)
            #expect(small.apply(.shiftCut(step: -1), to: raised) == start)
        }
        // Six +1 turns of a ring come back to the start.
        var around: State = start
        for _ in 0..<6 { around = small.apply(.turnRing(ring: 1, step: 1), to: around) ?? around }
        #expect(around == start)

        // After several prefixes, every ring −1 … 2 and every step −2 … 2 of each edit kind is accepted by the play
        // exactly when `apply` gives a state, and then with that state and one more edit.
        let prefixes: [[Edit]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        // Per prefix: 4 rings × 5 steps + 5 + 5 = 30 probes; 8 accepted each (2 rings × 2, 2 cut turns, 2 shifts).
        #expect(accepted == 24)
        #expect(refusedCount == 66)
        // At the edge `51/1/2` only one shift is a move: 7 accepted.
        let edge: (Int, Int) = Self.compareWithPlay(small, prefix: [.shiftCut(step: 1)])
        #expect(edge.0 == 7)
        #expect(edge.1 == 23)

        // `r03-g25-locked` (ring index 1 locked): 30 probes, 6 accepted; counterexample 1: 30 probes, 8 accepted (a
        // certified level still takes edits; only a commit reports `impossible`).
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedCounts: (Int, Int) = Self.compareWithPlay(locked, prefix: [])
        #expect(lockedCounts.0 == 6)
        #expect(lockedCounts.1 == 24)
        #expect(locked.apply(.turnRing(ring: 1, step: 1), to: locked.start) == nil)
        #expect(locked.apply(.turnRing(ring: 1, step: -1), to: locked.start) == nil)
        let mass: Puzzle = Puzzle(level: try Fixture.cxMass())
        let massCounts: (Int, Int) = Self.compareWithPlay(mass, prefix: [])
        #expect(massCounts.0 == 8)
        #expect(massCounts.1 == 22)

        // The budget belongs to the play: with all 6 edits spent the play refuses an edit the rules still allow.
        #expect(small.level.budget == 6)
        var spent: Play = Play(level: small.level)
        let toggles: [Int] = [1, -1, 1, -1, 1, -1]
        for index in 0..<toggles.count {
            _ = spent.apply(Self.action(.turnRing(ring: 0, step: toggles[index]), tick: index + 1))
        }
        #expect(spent.edits == 6)
        #expect(spent.state == start)
        let over: Result<Play.Outcome, ActionRejected> = spent.apply(Self.action(.turnCut(step: 1), tick: 7))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(small.apply(.turnCut(step: 1), to: spent.state) != nil)
    }

    /// Plays `prefix` on `puzzle`'s level (ticks 1, 2, …), then compares every ring −1 … 2 and every step −2 … 2 of
    /// each edit kind with the play (budget left): the play accepts exactly when `apply` gives a state, and then
    /// reaches it with one more edit; a refusal is an unknown ring, a step out of range, a locked ring or an offset
    /// beyond −R or R. Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [Edit]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: Play = Play(level: level)
        var tick: Int = 1
        for move in prefix {
            let result: Result<Play.Outcome, ActionRejected> = base.apply(Self.action(move, tick: tick))
            #expect(result == .success(.open), "\(move)")
            tick += 1
        }
        #expect(base.edits == prefix.count)
        #expect(base.edits < level.budget)
        let state: State = base.state
        #expect(Geode.ringID(2, rings: level.rings) == nil)
        #expect(Geode.ringID(-1, rings: level.rings) == nil)
        let refusals: Set<ActionRejected.Reason> = [.unknownRing, .stepOutOfRange, .lockedRing, .cutOutOfRange]
        let legal: [Edit] = puzzle.moves(in: state)
        var probes: [Edit] = []
        for ring in -1...2 {
            for step in -2...2 { probes.append(.turnRing(ring: ring, step: step)) }
        }
        for step in -2...2 { probes.append(.turnCut(step: step)) }
        for step in -2...2 { probes.append(.shiftCut(step: step)) }
        var accepted: Int = 0
        var refused: Int = 0
        for move in probes {
            let applied: State? = puzzle.apply(move, to: state)
            #expect((applied != nil) == legal.contains(move), "\(move)")
            #expect(Geode.applied(level, state, move) == applied, "\(move)")
            var play: Play = base
            let result: Result<Play.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
            switch result {
            case .success:
                #expect(play.state == applied, "\(move)")
                #expect(play.edits == prefix.count + 1, "\(move)")
                accepted += 1
            case .failure(let rejection):
                #expect(applied == nil, "\(move)")
                #expect(refusals.contains(rejection.reason), "\(move) \(rejection.reason)")
                #expect(play == base, "\(move)")
                refused += 1
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsPhysicalJudgementOnEveryState() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let states: [State] = Fixture.allStates(puzzle.level)
        #expect(states.count == Self.stateCount)
        var solvedLines: [String] = []
        var mismatches: Int = 0
        for state in states {
            let physical: Bool = Self.isSolvedJudgement(Geode.physicalJudge(puzzle.level, state))
            let plain: Bool = Plain.judgeText(puzzle.level, state) == "solved"
            if puzzle.isSolved(state) != physical || puzzle.isSolved(state) != plain {
                mismatches += 1
                Issue.record("isSolved differs at \(state.line)")
            }
            if puzzle.isSolved(state) { solvedLines.append(state.line) }
        }
        #expect(mismatches == 0)
        #expect(solvedLines == [Self.smallSolution])
        #expect(puzzle.isSolved(State(turns: [4, 3], cutNormal: 2, cutOffset: 1)))

        // Every fixed level, in data-model order: its states (6 · (2R + 1) · 6 ^ free rings) and its solving states,
        // ascending. A certified level is still solved by nothing physically.
        let levels: [Level] = try Fixture.all()
        let ids: [String] = [
            "r03-g25-fx-small", "r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave", "r03-g25-solo",
            "r03-g25-locked", "r03-g25-plain", "r03-g25-deep", "r03-g25-wide", "r03-g25-tight",
        ]
        let counts: [Int] = [1080, 1080, 1080, 1080, 180, 180, 1080, 9072, 9072, 1080]
        let solving: [[String]] = [
            ["43/2/1"], [], [], [], ["20/3/0"], ["10/4/0"], ["24/1/0"], ["335/3/1"], ["440/3/1"],
            ["12/0/0", "12/0/1"],
        ]
        #expect(levels.count == ids.count)
        for index in 0..<min(levels.count, ids.count) {
            let rulesOfLevel: Puzzle = Puzzle(level: levels[index])
            #expect(rulesOfLevel.level.id == ids[index])
            let all: [State] = Fixture.allStates(rulesOfLevel.level)
            #expect(all.count == counts[index], "\(ids[index])")
            var found: [String] = []
            var differences: Int = 0
            for state in all {
                let physical: Bool = Self.isSolvedJudgement(Geode.physicalJudge(rulesOfLevel.level, state))
                let plain: Bool = Plain.judgeText(rulesOfLevel.level, state) == "solved"
                let solved: Bool = rulesOfLevel.isSolved(state)
                if solved != physical || solved != plain {
                    differences += 1
                    Issue.record("\(ids[index]) \(state.line): isSolved differs")
                }
                if solved { found.append(state.line) }
                if rulesOfLevel.level.certifiedImpossible && Geode.judge(rulesOfLevel.level, state) != .impossible {
                    differences += 1
                    Issue.record("\(ids[index]) \(state.line): judge is not impossible")
                }
            }
            #expect(differences == 0, "\(ids[index])")
            found.sort()
            #expect(found == solving[index], "\(ids[index])")
        }
    }

    @Test func certifyGoalAtFourIsValidAndSolutionIsNotUnique() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let four: FairnessBudget = try FairnessBudget(maxLength: 4)
        // The witness replays to the solving state.
        var state: State = puzzle.start
        for move in Self.witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move \(move) refused at \(state.line)")
                break
            }
            state = next
        }
        #expect(state.line == Self.smallSolution)
        #expect(puzzle.isSolved(state))
        // `.goal` with maxLength 4: valid, shortest 4, one solved state, shortest paths saturated at 2.
        let goal: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .goal,
                                                                 budget: four)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(goal, rules: puzzle)
        #expect(certificate.verdict == .valid)
        #expect(certificate.isValid)
        #expect(certificate.shortest == 4)
        #expect(certificate.solvedStates == 1)
        #expect(certificate.shortestPaths == 2)
        #expect(certificate.maxBranching == 8)
        // The model gives 260 states within 4 edits (file header); read from the first host run and compared.
        let explored: Int = certificate.explored
        let agrees: String = explored == Self.modelExplored ? "agrees" : "DIFFERS, trace it"
        print("GeodeLocksmithPuzzleTests explored at maxLength 4: \(explored) (model 260, \(agrees))")
        checkPin("explored-4", String(explored), Self.pinnedExploredFour)
        #expect(explored <= Self.stateCount)
        // `.none` certifies the same way.
        let open: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .none,
                                                                 budget: four)
        #expect(PuzzleValidator.certify(open, rules: puzzle).verdict == .valid)
        // Another order of the same four edits is another witness of the same state.
        let reordered: [Edit] = [Self.witness[3], Self.witness[2], Self.witness[1], Self.witness[0]]
        let other: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: reordered, uniqueness: .goal,
                                                                  budget: four)
        #expect(PuzzleValidator.certify(other, rules: puzzle).verdict == .valid)
        // `.solution` never holds: 12 shortest sequences (the orders of g1 −1, g2 +1, g2 +1, cut +1).
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: four)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(unique, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 4)
        #expect(notUnique.solvedStates == 1)
        #expect(notUnique.shortestPaths == 2)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 6)
        // Rings outside 0 … 1 and steps other than ±1 are not moves of the start `51/1/1`.
        let illegal: [Edit] = [
            .turnRing(ring: 2, step: 1), .turnRing(ring: -1, step: 1), .turnRing(ring: 0, step: 0),
            .turnRing(ring: 1, step: 2), .turnCut(step: -2), .shiftCut(step: 2),
        ]
        for move in illegal {
            var solution: [Edit] = [move]
            for edit in Self.witness { solution.append(edit) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // Two shifts up from offset 1: the second would leave −2 … 2, the move at index 1.
        let beyond: [Edit] = [.shiftCut(step: 1), .shiftCut(step: 1)]
        let beyondLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                        solution: beyond, budget: budget)
        #expect(PuzzleValidator.certify(beyondLevel, rules: puzzle).verdict == .illegalMove(1))
        // A locked ring is not a move of `r03-g25-locked`.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                        solution: [.turnRing(ring: 1, step: 1)],
                                                                        budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: locked).verdict == .illegalMove(0))
        // Three of the four witness edits do not solve (`43/1/1` is `excess:-2.2`); neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(3)),
                                                                    uniqueness: .none, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 1 certifies no witness: no state of `r03-g25-cx-mass` solves.
        let mass: Puzzle = Puzzle(level: try Fixture.cxMass())
        #expect(mass.start.line == "51/1/1")
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: mass.rulesID, start: mass.start,
                                                                    solution: Self.witness, budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: mass).verdict == .notSolved)
    }
}
