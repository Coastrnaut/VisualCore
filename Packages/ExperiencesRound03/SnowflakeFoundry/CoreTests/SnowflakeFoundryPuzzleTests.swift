// SnowflakeFoundryPuzzleTests — feature R03-G24-01 T-R03G2401-009 (agent D) (User Story 5; SC-R03G2401-006; research
// S5; contracts/snowflake-foundry-core.md). Snowflake Foundry as a puzzle contract: the rules id and start; the moves
// in their fixed order (`SnowflakeFoundryMould.moves`: every free dial in order, values 0 … 2 with the current value
// skipped; 12 on every one of the fixture's 729 rules, 8 on every one of `r03-g24-locked`'s 81, whose dials 0 and 1
// keep their stored values); `apply` returns nil exactly where the play refuses the edit (an unknown dial, a value
// outside 0 … 2, a locked dial, an unchanged value) and otherwise gives the play's rule (the budget belongs to the
// play, not to the rules); `isSolved` equals "`physicalJudge` is solved" and the independent judgement
// (`SnowflakeFoundryPlain`) on every rule of the fixture (1 of 729: `112021`) and of the nine other fixed levels;
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 4)` and the 4-edit
// witness (k2 → 1, k3 → 2, k4 → 0, k6 → 1) gives `valid` with shortest 4, 1 solved state, 2 shortest paths
// (saturated) and branching 12 (SC-R03G2401-006); `.solution` gives `notUnique` (the four edits are independent, so
// 24 shortest sequences reach `112021`); an illegal move is named and a witness that does not solve is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of rules the validator discovers within
// `maxLength` edits (a solved rule is counted but not expanded; the only one lies at depth 4, so nothing is cut off
// below). The model gives 473 rules within 4 edits (the start included); the value is printed and read from the first
// host run through `checkPin("explored-4", …, "RECORD")` and compared with 473 there (soft: printed with the model
// value and bounded by 729); a difference is traced, not pinned blindly.
//
// Every number was produced by the lead's independent Python model (model.py, levels.py, pins.py) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundryPuzzleTests {
    typealias Puzzle = SnowflakeFoundryPuzzle
    typealias Level = SnowflakeFoundryLevel
    typealias Mould = SnowflakeFoundryMould
    typealias Play = SnowflakeFoundryPlay
    typealias Rule = SnowflakeFoundryRule
    typealias Edit = SnowflakeFoundryEdit
    typealias Fixture = SnowflakeFoundryFixtures
    typealias Plain = SnowflakeFoundryPlain

    /// The validator's explored count on fx-small at maxLength 4: "RECORD" until the first host run is compared with
    /// the model's 473 (file header); then the lead pins it.
    static let pinnedExploredFour: String = "473"

    /// The model's number of rules within 4 edits of the fixture's start (the start included).
    static let modelExplored: Int = 473

    /// The number of rules of a level whose six dials are all free.
    static let ruleCount: Int = 729

    /// The edit setting `dial` to `value`.
    static func edit(_ dial: Int, _ value: Int) -> Edit {
        Edit(dial: dial, value: value)
    }

    /// The fx-small solving rule.
    static let smallSolution: String = "112021"

    /// The fx-small witness from `100220`: k2 → 1, k3 → 2, k4 → 0, k6 → 1 (k5 already holds 2).
    static let witness: [Edit] = [edit(1, 1), edit(2, 2), edit(3, 0), edit(5, 1)]

    /// The play action of `edit` on `tick`, with the dial id `k<dial + 1>` (also out of range: `k0`, `k7`).
    static func action(_ edit: Edit, tick: Int) -> SnowflakeFoundryAction {
        .set(dial: "k\(edit.dial + 1)", value: edit.value, tick: tick)
    }

    /// Whether `judgement` is `solved`.
    static func isSolvedJudgement(_ judgement: SnowflakeFoundryJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// Every rule reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [Rule] {
        var seen: Set<Rule> = [puzzle.start]
        var queue: [Rule] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: Rule = queue[head]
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

    /// The moves of `state` written out by the contract: every free dial in order, values 0 … 2 with the current
    /// value skipped.
    static func expectedMoves(_ level: Level, _ state: Rule) -> [Edit] {
        var result: [Edit] = []
        for dial in level.freeDials where dial >= 0 && dial < state.dials.count {
            for value in 0..<3 where value != state.dials[dial] { result.append(Self.edit(dial, value)) }
        }
        return result
    }

    /// The rule `state` with dial `dial` set to `value`, built directly (never through the kernel).
    static func direct(_ state: Rule, dial: Int, value: Int) -> Rule {
        var dials: [Int] = state.dials
        dials[dial] = value
        return Rule(dials: dials)
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(puzzle.rulesID == "r03-g24-snowflake-foundry")
        #expect(puzzle.start.line == "100220")
        #expect(puzzle.start == puzzle.level.startRule)
        #expect(puzzle.start.dials.count == 6)
        #expect(puzzle.level.freeDials == [0, 1, 2, 3, 4, 5])
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "101202")
        #expect(other.level.locked == [0, 1])
        #expect(other.level.freeDials == [2, 3, 4, 5])
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        // The start `100220`: k1 → 0, 2; k2 → 1, 2; k3 → 1, 2; k4 → 0, 1; k5 → 0, 1; k6 → 1, 2.
        let startMoves: [Edit] = [
            Self.edit(0, 0), Self.edit(0, 2), Self.edit(1, 1), Self.edit(1, 2), Self.edit(2, 1), Self.edit(2, 2),
            Self.edit(3, 0), Self.edit(3, 1), Self.edit(4, 0), Self.edit(4, 1), Self.edit(5, 1), Self.edit(5, 2),
        ]
        #expect(startMoves.count == 12)
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Mould.moves(small.level, small.start) == startMoves)
        let startReached: [String] = [
            "000220", "200220", "110220", "120220", "101220", "102220", "100020", "100120", "100200", "100210",
            "100221", "100222",
        ]
        var reachedLines: [String] = []
        for move in startMoves {
            if let next = small.apply(move, to: small.start) { reachedLines.append(next.line) }
        }
        #expect(reachedLines == startReached)
        let states: [Rule] = Self.reachable(small)
        #expect(states.count == Self.ruleCount)
        var mismatches: Int = 0
        for state in states {
            let moves: [Edit] = small.moves(in: state)
            if moves != Self.expectedMoves(small.level, state) {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves != Mould.moves(small.level, state) {
                mismatches += 1
                Issue.record("puzzle and mould moves differ at \(state.line)")
            }
            if moves.count != 12 {
                mismatches += 1
                Issue.record("\(moves.count) moves at \(state.line)")
            }
            // The rules the moves reach, in order, equal the rules built directly.
            for move in moves {
                let next: Rule? = small.apply(move, to: state)
                if next != Self.direct(state, dial: move.dial, value: move.value) {
                    mismatches += 1
                    Issue.record("apply differs at \(state.line) \(move)")
                }
            }
        }
        #expect(mismatches == 0)
        // The reachable rules are exactly the fixtures' 729 rules.
        var reachableLines: Set<String> = []
        for state in states { reachableLines.insert(state.line) }
        var allLines: Set<String> = []
        for rule in Fixture.allRules(small.level) { allLines.insert(rule.line) }
        #expect(reachableLines == allLines)

        // `r03-g24-locked` (start `101202`, dials 0 and 1 locked): k3 → 0, 2; k4 → 0, 1; k5 → 1, 2; k6 → 0, 1.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedMoves: [Edit] = [
            Self.edit(2, 0), Self.edit(2, 2), Self.edit(3, 0), Self.edit(3, 1), Self.edit(4, 1), Self.edit(4, 2),
            Self.edit(5, 0), Self.edit(5, 1),
        ]
        #expect(locked.moves(in: locked.start) == lockedMoves)
        let lockedReached: [String] = [
            "100202", "102202", "101002", "101102", "101212", "101222", "101200", "101201",
        ]
        var lockedLines: [String] = []
        for move in lockedMoves {
            if let next = locked.apply(move, to: locked.start) { lockedLines.append(next.line) }
        }
        #expect(lockedLines == lockedReached)
        let lockedStates: [Rule] = Self.reachable(locked)
        #expect(lockedStates.count == 81)
        for state in lockedStates {
            let moves: [Edit] = locked.moves(in: state)
            #expect(moves == Self.expectedMoves(locked.level, state), "state \(state.line)")
            #expect(moves.count == 8, "state \(state.line)")
            #expect(state.line.hasPrefix("10"), "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let start: Rule = small.start
        // Explicit refusals at the start `100220`: dials outside 0 … 5, values outside 0 … 2, unchanged values.
        let refused: [Edit] = [
            Self.edit(6, 0), Self.edit(-1, 0), Self.edit(0, 3), Self.edit(0, -1), Self.edit(0, 1), Self.edit(3, 2),
            Self.edit(5, 0), Self.edit(Int.max, 1), Self.edit(Int.min, 0), Self.edit(1, Int.max),
            Self.edit(2, Int.min),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
            #expect(Mould.applied(small.level, start, move) == nil, "\(move)")
        }
        #expect(small.apply(Self.edit(1, 1), to: start)?.line == "110220")
        #expect(small.apply(Self.edit(0, 2), to: start)?.line == "200220")
        // Setting a dial back restores the rule.
        let raised: Rule? = small.apply(Self.edit(5, 2), to: start)
        #expect(raised?.line == "100222")
        if let raised {
            #expect(small.apply(Self.edit(5, 0), to: raised) == start)
            #expect(small.apply(Self.edit(5, 2), to: raised) == nil)
        }

        // After several prefixes, every dial −1 … 6 and every value −1 … 3 is accepted by the play exactly when
        // `apply` gives a rule, and then with that rule and one more edit.
        let prefixes: [[Edit]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        // Per prefix: 8 dials × 5 values = 40 probes; 12 accepted each (6 free dials × 2 other values).
        #expect(accepted == 36)
        #expect(refusedCount == 84)

        // `r03-g24-locked` (dials 0 and 1 locked): 40 probes, 8 accepted; counterexample 1: 40 probes, 12 accepted
        // (a certified level still takes edits; only a commit reports `impossible`).
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedCounts: (Int, Int) = Self.compareWithPlay(locked, prefix: [])
        #expect(lockedCounts.0 == 8)
        #expect(lockedCounts.1 == 32)
        #expect(locked.apply(Self.edit(0, 0), to: locked.start) == nil)
        #expect(locked.apply(Self.edit(1, 1), to: locked.start) == nil)
        let symmetry: Puzzle = Puzzle(level: try Fixture.cxSymmetry())
        let symmetryCounts: (Int, Int) = Self.compareWithPlay(symmetry, prefix: [])
        #expect(symmetryCounts.0 == 12)
        #expect(symmetryCounts.1 == 28)

        // The budget belongs to the play: with all 6 edits spent the play refuses an edit the rules still allow.
        #expect(small.level.budget == 6)
        var spent: Play = Play(level: small.level)
        let toggles: [Int] = [1, 0, 1, 0, 1, 0]
        for tick in 0..<toggles.count { _ = spent.apply(Self.action(Self.edit(1, toggles[tick]), tick: tick)) }
        #expect(spent.edits == 6)
        #expect(spent.rule == start)
        let over: Result<Play.Outcome, ActionRejected> = spent.apply(Self.action(Self.edit(0, 2), tick: 6))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(small.apply(Self.edit(0, 2), to: spent.rule) != nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every dial −1 … 6 and every value −1 … 3 with the play
    /// (budget left): the play accepts exactly when `apply` gives a rule, and then reaches it with one more edit; a
    /// refusal is an unknown dial, a value out of range, a locked dial or an unchanged value. Returns (accepted,
    /// refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [Edit]) -> (Int, Int) {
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
        let state: Rule = base.rule
        #expect(Mould.dialID(6) == nil)
        #expect(Mould.dialID(-1) == nil)
        let refusals: Set<ActionRejected.Reason> = [.unknownDial, .valueOutOfRange, .lockedDial, .unchanged]
        let legal: [Edit] = puzzle.moves(in: state)
        var probes: [Edit] = []
        for dial in -1...6 {
            for value in -1...3 { probes.append(Self.edit(dial, value)) }
        }
        var accepted: Int = 0
        var refused: Int = 0
        for move in probes {
            let applied: Rule? = puzzle.apply(move, to: state)
            #expect((applied != nil) == legal.contains(move), "\(move)")
            #expect(Mould.applied(level, state, move) == applied, "\(move)")
            var play: Play = base
            let result: Result<Play.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
            switch result {
            case .success:
                #expect(play.rule == applied, "\(move)")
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

    @Test func isSolvedEqualsPhysicalJudgementOnEveryRule() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let rules: [Rule] = Fixture.allRules(puzzle.level)
        #expect(rules.count == Self.ruleCount)
        var solvedLines: [String] = []
        var mismatches: Int = 0
        for state in rules {
            let physical: Bool = Self.isSolvedJudgement(Mould.physicalJudge(puzzle.level, state))
            let plain: Bool = Plain.judgeText(puzzle.level, state.dials) == "solved"
            if puzzle.isSolved(state) != physical || puzzle.isSolved(state) != plain {
                mismatches += 1
                Issue.record("isSolved differs at \(state.line)")
            }
            if puzzle.isSolved(state) { solvedLines.append(state.line) }
        }
        #expect(mismatches == 0)
        #expect(solvedLines == [Self.smallSolution])
        #expect(puzzle.isSolved(Rule(dials: [1, 1, 2, 0, 2, 1])))

        // Every fixed level, in data-model order: its rules (3 ^ free dials) and its solving rules, ascending.
        let levels: [Level] = try Fixture.all()
        let ids: [String] = [
            "r03-g24-fx-small", "r03-g24-cx-symmetry", "r03-g24-cx-reach", "r03-g24-cx-twins", "r03-g24-solo",
            "r03-g24-locked", "r03-g24-plain", "r03-g24-thaw", "r03-g24-wide", "r03-g24-tight",
        ]
        let counts: [Int] = [729, 729, 729, 729, 729, 81, 729, 729, 729, 729]
        let solving: [[String]] = [
            ["112021"], [], [], [], ["100122"], ["100102"], ["100121", "120121"], ["102122"], ["112021"],
            ["110220", "111220"],
        ]
        #expect(levels.count == ids.count)
        for index in 0..<min(levels.count, ids.count) {
            let rulesOfLevel: Puzzle = Puzzle(level: levels[index])
            #expect(rulesOfLevel.level.id == ids[index])
            let all: [Rule] = Fixture.allRules(rulesOfLevel.level)
            #expect(all.count == counts[index], "\(ids[index])")
            var found: [String] = []
            for state in all {
                let physical: Bool = Self.isSolvedJudgement(Mould.physicalJudge(rulesOfLevel.level, state))
                let plain: Bool = Plain.judgeText(rulesOfLevel.level, state.dials) == "solved"
                #expect(rulesOfLevel.isSolved(state) == physical, "\(ids[index]) \(state.line)")
                #expect(rulesOfLevel.isSolved(state) == plain, "\(ids[index]) \(state.line)")
                if rulesOfLevel.isSolved(state) { found.append(state.line) }
                if rulesOfLevel.level.certifiedImpossible {
                    #expect(Mould.judge(rulesOfLevel.level, state) == .impossible, "\(ids[index]) \(state.line)")
                }
            }
            found.sort()
            #expect(found == solving[index], "\(ids[index])")
        }
    }

    @Test func certifyGoalAtFourIsValidAndSolutionIsNotUnique() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let four: FairnessBudget = try FairnessBudget(maxLength: 4)
        // The witness replays to the solving rule.
        var state: Rule = puzzle.start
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
        #expect(certificate.maxBranching == 12)
        // The model gives 473 rules within 4 edits (file header); read from the first host run and compared.
        let explored: Int = certificate.explored
        let agrees: String = explored == Self.modelExplored ? "agrees" : "DIFFERS, trace it"
        print("SnowflakeFoundryPuzzleTests explored at maxLength 4: \(explored) (model 473, \(agrees))")
        checkPin("explored-4", String(explored), Self.pinnedExploredFour)
        #expect(explored <= Self.ruleCount)
        // `.none` certifies the same way.
        let open: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .none,
                                                                 budget: four)
        #expect(PuzzleValidator.certify(open, rules: puzzle).verdict == .valid)
        // Another order of the same four independent edits is another witness of the same rule.
        let reordered: [Edit] = [Self.witness[3], Self.witness[2], Self.witness[1], Self.witness[0]]
        let other: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: reordered, uniqueness: .goal,
                                                                  budget: four)
        #expect(PuzzleValidator.certify(other, rules: puzzle).verdict == .valid)
        // `.solution` never holds: 24 shortest sequences (the orders of four independent edits).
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
        // Dials outside 0 … 5, values outside 0 … 2 and unchanged values are not moves of the start `100220`.
        let illegal: [Edit] = [
            Self.edit(6, 0), Self.edit(-1, 0), Self.edit(0, 1), Self.edit(0, 3), Self.edit(3, 2), Self.edit(2, -1),
        ]
        for move in illegal {
            var solution: [Edit] = [move]
            for edit in Self.witness { solution.append(edit) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // The witness's first edit repeated: k2 already holds 1, the move at index 1.
        let repeated: [Edit] = [Self.witness[0], Self.witness[0], Self.witness[1], Self.witness[2], Self.witness[3]]
        let repeatedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                          start: puzzle.start, solution: repeated,
                                                                          budget: budget)
        #expect(PuzzleValidator.certify(repeatedLevel, rules: puzzle).verdict == .illegalMove(1))
        // A locked dial is not a move of `r03-g24-locked`.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                        solution: [Self.edit(0, 0)], budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: locked).verdict == .illegalMove(0))
        // Three of the four witness edits do not solve; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(3)),
                                                                    uniqueness: .none, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 1 certifies no witness: no rule breaks the hexagon's symmetry.
        let symmetry: Puzzle = Puzzle(level: try Fixture.cxSymmetry())
        #expect(symmetry.start.line == "100000")
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: symmetry.rulesID, start: symmetry.start,
                                                                    solution: [Self.edit(1, 1)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: symmetry).verdict == .notSolved)
    }
}
