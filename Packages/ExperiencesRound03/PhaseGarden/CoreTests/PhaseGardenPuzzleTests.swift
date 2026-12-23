// PhaseGardenPuzzleTests — feature R03-G21-01 T-R03G2101-010 (agent D) (User Story 5; SC-R03G2101-006; research
// S5; contracts/phase-garden-core.md). Phase Garden as a puzzle contract: the rules id and start; the moves in their
// fixed order (`PhaseGardenRun.moves`: every free slot in order, each value 0 … n in order with the current value
// skipped; 18 on every one of the 4,096 reachable loops of `r03-g21-fx-small`, 9 on `r03-g21-locked`, whose locked
// slots 1 and 3 keep 2 and 0); `apply` returns nil exactly where the play refuses the edit (an unknown slot, an
// unknown flower, a locked slot, an unchanged value) and otherwise gives the play's loop (the budget belongs to the
// play, not to the rules); `isSolved` equals "`physicalJudge` is synced" and the independent evaluation on every
// reachable loop of the nine levels with a judgement digest (68 of the fixture's 4,096); the test's own breadth-first
// search finds the nearest syncing loop `020202` 3 edits away by exactly 6 shortest sequences (3! orders of the
// witness's three edits on distinct slots), the farthest loop 6 edits away, C(6, k) · 3^k loops at k edits
// (19 / 154 / 694 / 1,909 within 1 / 2 / 3 / 4) and the syncing loops at 3, 4, 5 and 6 edits (1, 16, 33, 18);
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 3)` and the
// witness (slot 1, 3 and 5 to value 2) gives `valid` with shortest 3, one solved state, branching 18 and a saturated
// path count of 2 (SC-R03G2101-006); with uniqueness `.none` and maxLength 6 it is `valid` too (solved states
// saturated at 2); `.goal` at maxLength 6 and `.solution` are `notUnique`; counterexample 1 certifies at 2 edits; an
// illegal move is named and a witness that does not sync is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of loops the validator discovers within
// `maxLength` edits (a solved loop is not expanded). The model gives 694 loops within 3 edits and 4,096 within 6; the
// values are printed and read from the first host run through `checkPin("explored…", …, "RECORD")`, compared with
// 694 and 4,096 there; a difference is traced, not pinned blindly.
//
// ASSUMPTIONS (agent A's fixtures, binding names of the brief): `PhaseGardenFixtures.fxSmall()`, `.cxCascade()`,
// `.cxWilt()`, `.cxLate()`, `.pair()`, `.trio()`, `.quad()`, `.locked()`, `.wide()`, `.tight()` throw
// `PhaseGardenError`; `IndependentGarden.run(_:_:)` takes the whole loop's values (one per slot) and returns the
// judgement text; `checkPin(_:_:_:)` takes (label, actual, pinned). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

@Suite struct PhaseGardenPuzzleTests {
    typealias Puzzle = PhaseGardenPuzzle
    typealias Level = PhaseGardenLevel
    typealias Run = PhaseGardenRun
    typealias Play = PhaseGardenPlay
    typealias Fixture = PhaseGardenFixtures

    /// The validator's explored count on fx-small at maxLength 3: "RECORD" until the first host run is compared with
    /// the model's 694 (file header); then the lead pins it.
    static let pinnedExploredThree: String = "694"

    /// The validator's explored count on fx-small at maxLength 6: "RECORD" until the first host run is compared with
    /// the model's 4,096 (file header); then the lead pins it.
    static let pinnedExploredSix: String = "4096"

    /// The edit setting `slot` to `value`.
    static func ge(_ slot: Int, _ value: Int) -> GustEdit {
        GustEdit(slot: slot, value: value)
    }

    /// The nearest syncing loop of fx-small.
    static let smallSolution: String = "020202"

    /// The fx-small witness written out: slots 1, 3 and 5 to value 2 (a gust on flower 1).
    static let witness: [GustEdit] = [ge(1, 2), ge(3, 2), ge(5, 2)]

    /// The play's flower id for `value`: `calm` for 0, `f<k>` for value k + 1 (also out of range: `f-2` for −1).
    static func flowerText(_ value: Int) -> String {
        value == 0 ? "calm" : "f\(value - 1)"
    }

    /// The play action of `edit` on `tick`, with the canonical slot id `s<k>` (also out of range: `s-1`, `s<loop>`).
    static func action(_ edit: GustEdit, tick: Int) -> PhaseGardenAction {
        .setGust(slot: "s\(edit.slot)", flower: Self.flowerText(edit.value), tick: tick)
    }

    /// Whether `judgement` is `synced`.
    static func isSynced(_ judgement: BloomJudgement) -> Bool {
        if case .synced = judgement { return true }
        return false
    }

    /// Every loop reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [GustLoop] {
        var seen: Set<GustLoop> = [puzzle.start]
        var queue: [GustLoop] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: GustLoop = queue[head]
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

    /// The breadth-first distance of every reachable loop and the number of shortest edit sequences to it, counted
    /// independently of the validator (no saturation, solved loops expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([GustLoop: Int], [GustLoop: Int]) {
        var distance: [GustLoop: Int] = [puzzle.start: 0]
        var count: [GustLoop: Int] = [puzzle.start: 1]
        var queue: [GustLoop] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: GustLoop = queue[head]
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

    /// The moves of `state` written out by the contract: every free slot in order, each value 0 … n in order, the
    /// current value skipped.
    static func expectedMoves(_ level: Level, _ state: GustLoop) -> [GustEdit] {
        var result: [GustEdit] = []
        for slot in level.freeSlots {
            for value in 0...level.flowerCount where value != state.values[slot] {
                result.append(Self.ge(slot, value))
            }
        }
        return result
    }

    /// The loop of `line` (one digit per slot).
    static func loop(_ line: String) -> GustLoop {
        var values: [Int] = []
        for character in line { values.append(Int(String(character)) ?? -1) }
        return GustLoop(values: values)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(puzzle.rulesID == "r03-g21-phase-garden")
        #expect(puzzle.start.line == "010101")
        #expect(puzzle.start == puzzle.level.startGusts)
        #expect(puzzle.start.values == [0, 1, 0, 1, 0, 1])
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "22102")
        #expect(other.level.locked == [1, 3])
        #expect(other.level.freeSlots == [0, 2, 4])
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        var startMoves: [GustEdit] = []
        let startValues: [Int] = [0, 1, 0, 1, 0, 1]
        for slot in 0..<6 {
            for value in 0...3 where value != startValues[slot] { startMoves.append(Self.ge(slot, value)) }
        }
        #expect(startMoves.count == 18)
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Run.moves(small.level, small.start) == startMoves)
        let states: [GustLoop] = Self.reachable(small)
        #expect(states.count == 4_096)
        var mismatches: Int = 0
        var widest: Int = 0
        var narrowest: Int = Int.max
        for state in states {
            let moves: [GustEdit] = small.moves(in: state)
            if moves != Self.expectedMoves(small.level, state) {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves != Run.moves(small.level, state) {
                mismatches += 1
                Issue.record("puzzle and run moves differ at \(state.line)")
            }
            widest = max(widest, moves.count)
            narrowest = min(narrowest, moves.count)
            if state.values.count != 6 { Issue.record("state \(state.line) has \(state.values.count) slots") }
        }
        #expect(mismatches == 0)
        #expect(widest == 18)
        #expect(narrowest == 18)
        // `r03-g21-locked`: slots 0, 2 and 4, values 0 … 3 but the current; the locked slots 1 and 3 never.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedMoves: [GustEdit] = [
            Self.ge(0, 0), Self.ge(0, 1), Self.ge(0, 3), Self.ge(2, 0), Self.ge(2, 2), Self.ge(2, 3),
            Self.ge(4, 0), Self.ge(4, 1), Self.ge(4, 3),
        ]
        #expect(locked.moves(in: locked.start) == lockedMoves)
        let lockedStates: [GustLoop] = Self.reachable(locked)
        #expect(lockedStates.count == 64)
        for state in lockedStates {
            #expect(locked.moves(in: state) == Self.expectedMoves(locked.level, state), "state \(state.line)")
            #expect(locked.moves(in: state).count == 9, "state \(state.line)")
            #expect(state.values[1] == 2, "state \(state.line)")
            #expect(state.values[3] == 0, "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let start: GustLoop = small.start
        // Explicit refusals at the start: slots outside the loop, values outside 0 … 3, unchanged values.
        let refused: [GustEdit] = [
            Self.ge(6, 1), Self.ge(-1, 0), Self.ge(100, 2), Self.ge(0, 4), Self.ge(0, -1), Self.ge(1, 1),
            Self.ge(0, 0), Self.ge(Int.max, 1), Self.ge(Int.min, 0), Self.ge(2, Int.max),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
            #expect(Run.applied(small.level, start, move) == nil, "\(move)")
        }
        #expect(small.apply(Self.ge(1, 2), to: start)?.line == "020101")
        #expect(small.apply(Self.ge(0, 3), to: start)?.line == "310101")
        // Setting a slot back restores the loop.
        let edited: GustLoop? = small.apply(Self.ge(3, 0), to: start)
        #expect(edited?.line == "010001")
        if let edited {
            #expect(small.apply(Self.ge(3, 1), to: edited) == start)
            #expect(small.apply(Self.ge(3, 0), to: edited) == nil)
        }

        // After several prefixes, every slot −1 … loop and every value −1 … n + 1 is accepted by the play exactly when
        // `apply` gives a loop, and then with that loop and one more edit.
        let prefixes: [[GustEdit]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        // Per prefix: 8 slots × 6 values = 48 probes, 18 accepted.
        #expect(accepted == 54)
        #expect(refusedCount == 90)

        // `r03-g21-locked` (slots 1 and 3 locked): 7 × 6 probes, 9 accepted; counterexample 1: 4 × 5 probes, 4.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedCounts: (Int, Int) = Self.compareWithPlay(locked, prefix: [])
        #expect(lockedCounts.0 == 9)
        #expect(lockedCounts.1 == 33)
        #expect(locked.apply(Self.ge(1, 0), to: locked.start) == nil)
        #expect(locked.apply(Self.ge(3, 1), to: locked.start) == nil)
        let cascade: Puzzle = Puzzle(level: try Fixture.cxCascade())
        let cascadeCounts: (Int, Int) = Self.compareWithPlay(cascade, prefix: [])
        #expect(cascadeCounts.0 == 4)
        #expect(cascadeCounts.1 == 16)

        // The budget belongs to the play: with all 6 edits spent the play refuses an edit the rules still allow.
        var spent: Play = Play(level: small.level)
        let toggles: [Int] = [1, 0, 1, 0, 1, 0]
        for tick in 0..<toggles.count { _ = spent.apply(Self.action(Self.ge(0, toggles[tick]), tick: tick)) }
        #expect(spent.edits == 6)
        #expect(spent.gusts == start)
        let over: Result<Play.Outcome, ActionRejected> = spent.apply(Self.action(Self.ge(2, 2), tick: 6))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(small.apply(Self.ge(2, 2), to: spent.gusts) != nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every slot −1 … loop and every value −1 … n + 1 with the play
    /// (budget left): the play accepts exactly when `apply` gives a loop, and then reaches it with one more edit; a
    /// refusal is an unknown slot, an unknown flower, a locked slot or an unchanged value. Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [GustEdit]) -> (Int, Int) {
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
        let state: GustLoop = base.gusts
        let count: Int = level.flowerCount
        #expect(Run.slotID(level, slot: level.loop) == nil)
        #expect(Run.slotID(level, slot: -1) == nil)
        #expect(Run.flowerID(level, value: count + 1) == nil)
        #expect(Run.flowerID(level, value: -1) == nil)
        let refusals: Set<ActionRejected.Reason> = [.unknownSlot, .unknownFlower, .lockedSlot, .unchanged]
        let legal: [GustEdit] = puzzle.moves(in: state)
        var accepted: Int = 0
        var refused: Int = 0
        for slot in -1...level.loop {
            for value in -1...(count + 1) {
                let move: GustEdit = Self.ge(slot, value)
                let applied: GustLoop? = puzzle.apply(move, to: state)
                #expect((applied != nil) == legal.contains(move), "\(move)")
                #expect(Run.applied(level, state, move) == applied, "\(move)")
                var play: Play = base
                let result: Result<Play.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
                switch result {
                case .success:
                    #expect(play.gusts == applied, "\(move)")
                    #expect(play.edits == prefix.count + 1, "\(move)")
                    accepted += 1
                case .failure(let rejection):
                    #expect(applied == nil, "\(move)")
                    #expect(refusals.contains(rejection.reason), "\(move) \(rejection.reason)")
                    #expect(play == base, "\(move)")
                    refused += 1
                }
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsPhysicalJudgementOnEveryLoop() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let states: [GustLoop] = Self.reachable(puzzle)
        #expect(states.count == 4_096)
        var solved: Int = 0
        var mismatches: Int = 0
        for state in states {
            let physical: Bool = Self.isSynced(Run.physicalJudge(puzzle.level, state))
            let plainText: String = IndependentGarden.run(puzzle.level, state.values).judgement
            let plain: Bool = plainText.hasPrefix("synced:")
            if puzzle.isSolved(state) != physical || puzzle.isSolved(state) != plain {
                mismatches += 1
                Issue.record("isSolved differs at \(state.line)")
            }
            if puzzle.isSolved(state) { solved += 1 }
        }
        #expect(mismatches == 0)
        #expect(solved == 68)
        #expect(puzzle.isSolved(Self.loop(Self.smallSolution)))

        // The other levels with a judgement digest: reachable loops and syncing loops (data-model, fixed levels).
        let levels: [Level] = [
            try Fixture.cxCascade(), try Fixture.cxWilt(), try Fixture.cxLate(), try Fixture.pair(),
            try Fixture.trio(), try Fixture.quad(), try Fixture.locked(), try Fixture.tight(),
        ]
        let loops: [Int] = [9, 9, 9, 27, 256, 625, 64, 27]
        let syncing: [Int] = [1, 0, 0, 2, 3, 9, 16, 5]
        for index in 0..<levels.count {
            let rules: Puzzle = Puzzle(level: levels[index])
            let all: [GustLoop] = Self.reachable(rules)
            #expect(all.count == loops[index], "\(rules.level.id)")
            var count: Int = 0
            for state in all {
                let plainText: String = IndependentGarden.run(rules.level, state.values).judgement
                let plain: Bool = plainText.hasPrefix("synced:")
                #expect(rules.isSolved(state) == plain, "\(rules.level.id) \(state.line)")
                if rules.isSolved(state) { count += 1 }
            }
            #expect(count == syncing[index], "\(rules.level.id)")
        }

        // Counterexample 1: exactly `22`; counterexamples 2 and 3 never sync, physically or by the certificate.
        let cascade: Puzzle = Puzzle(level: try Fixture.cxCascade())
        var cascadeSolved: [String] = []
        for state in Self.reachable(cascade) where cascade.isSolved(state) { cascadeSolved.append(state.line) }
        #expect(cascadeSolved == ["22"])
        let impossibles: [Puzzle] = [Puzzle(level: try Fixture.cxWilt()), Puzzle(level: try Fixture.cxLate())]
        for rules in impossibles {
            #expect(rules.level.certifiedImpossible, "\(rules.level.id)")
            for state in Self.reachable(rules) {
                #expect(!rules.isSolved(state), "\(rules.level.id) \(state.line)")
                #expect(Run.judge(rules.level, state) == .impossible, "\(rules.level.id) \(state.line)")
            }
        }
    }

    @Test func ownSearchCountsSixShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let result: ([GustLoop: Int], [GustLoop: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 4_096)
        #expect(result.1.count == 4_096)
        let solution: GustLoop = Self.loop(Self.smallSolution)
        #expect(solution.line == Self.smallSolution)
        #expect(result.0[solution] == 3)
        #expect(result.1[solution] == 6)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 6)
        // Loops per distance 0 … 6: C(6, k) · 3^k (each changed slot takes one of 3 other values).
        var perDistance: [Int] = Array(repeating: 0, count: 7)
        for value in result.0.values where value < 7 { perDistance[value] += 1 }
        let expected: [Int] = [1, 18, 135, 540, 1_215, 1_458, 729]
        #expect(perDistance == expected)
        var within: [Int] = []
        var running: Int = 0
        for count in perDistance {
            running += count
            within.append(running)
        }
        let expectedWithin: [Int] = [1, 19, 154, 694, 1_909, 3_367, 4_096]
        #expect(within == expectedWithin)
        // Every loop at distance k is reached by k! shortest sequences (one edit per changed slot, in any order).
        let factorials: [Int] = [1, 1, 2, 6, 24, 120, 720]
        var wrongWays: Int = 0
        for (state, depth) in result.0 {
            let ways: Int = result.1[state] ?? 0
            if depth < 0 || depth > 6 || ways != factorials[depth] {
                wrongWays += 1
                Issue.record("\(state.line): depth \(depth), \(ways) sequences")
            }
        }
        #expect(wrongWays == 0)
        // The syncing loops per distance: 1 at 3, 16 at 4, 33 at 5, 18 at 6; none nearer.
        var syncing: [Int] = Array(repeating: 0, count: 7)
        var nearest: [String] = []
        for (state, depth) in result.0 where puzzle.isSolved(state) && depth < 7 {
            syncing[depth] += 1
            if depth == 3 { nearest.append(state.line) }
        }
        let expectedSyncing: [Int] = [0, 0, 0, 1, 16, 33, 18]
        #expect(syncing == expectedSyncing)
        #expect(nearest == [Self.smallSolution])
        // The witness replays to the solution.
        var state: GustLoop = puzzle.start
        for move in Self.witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move \(move) refused")
                return
            }
            state = next
        }
        #expect(state == solution)
        #expect(puzzle.isSolved(state))
        #expect(Run.physicalJudge(puzzle.level, state) == .synced(tick: 8))
    }

    @Test func certifyGoalAtThreeAndNoneAtSix() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        // `.goal` with maxLength 3: the only syncing loop within 3 edits.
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
        #expect(goalCertificate.maxBranching == 18)
        // `.none` with maxLength 6 (the budget): valid; 68 syncing loops within 6 edits, saturated at 2.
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
        #expect(noneCertificate.maxBranching == 18)
        // The model gives 694 and 4,096 (file header); read from the first host run and compared there.
        let exploredThree: Int = goalCertificate.explored
        let exploredSix: Int = noneCertificate.explored
        print("PhaseGardenPuzzleTests explored at maxLength 3: \(exploredThree) (model 694)")
        print("PhaseGardenPuzzleTests explored at maxLength 6: \(exploredSix) (model 4096)")
        checkPin("explored-3", String(exploredThree), Self.pinnedExploredThree)
        checkPin("explored-6", String(exploredSix), Self.pinnedExploredSix)
        #expect(exploredThree < exploredSix)
        #expect(exploredSix <= 4_096)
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

    @Test func certifyCounterexampleOne() throws {
        // Counterexample 1: `22`, two edits by two sequences (either slot first), the only syncing loop of 9.
        let cascade: Puzzle = Puzzle(level: try Fixture.cxCascade())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 3)
        let witness: [GustEdit] = [Self.ge(0, 2), Self.ge(1, 2)]
        let promises: [PuzzleUniqueness] = [.goal, .none]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: cascade.rulesID, start: cascade.start,
                                                                      solution: witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: cascade)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.shortest == 2, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 2, "promise \(promise)")
            #expect(certificate.maxBranching == 4, "promise \(promise)")
            #expect(certificate.explored == 9, "promise \(promise)")
        }
        // Two shortest sequences: `.solution` is not unique.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: cascade.rulesID, start: cascade.start,
                                                                   solution: witness, uniqueness: .solution,
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(unique, rules: cascade).verdict == .notUnique)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSyncingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 6)
        // Slots outside the loop, values outside 0 … 3 and unchanged values are not moves of the start.
        let illegal: [GustEdit] = [Self.ge(6, 1), Self.ge(-1, 0), Self.ge(0, 4), Self.ge(0, -1), Self.ge(1, 1)]
        for move in illegal {
            var solution: [GustEdit] = [move]
            for step in Self.witness { solution.append(step) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // A locked slot is not a move of `r03-g21-locked`.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                        solution: [Self.ge(1, 0)], budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: locked).verdict == .illegalMove(0))
        // Two of the three witness edits do not sync; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(2)),
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 2 certifies no witness: flower 1 blooms alone at tick 1 in every loop.
        let wilt: Puzzle = Puzzle(level: try Fixture.cxWilt())
        let wiltMoves: [GustEdit] = [Self.ge(0, 1), Self.ge(0, 2), Self.ge(1, 1), Self.ge(1, 2)]
        #expect(wilt.moves(in: wilt.start) == wiltMoves)
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: wilt.rulesID, start: wilt.start,
                                                                    solution: [Self.ge(1, 2)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: wilt).verdict == .notSolved)
    }
}
