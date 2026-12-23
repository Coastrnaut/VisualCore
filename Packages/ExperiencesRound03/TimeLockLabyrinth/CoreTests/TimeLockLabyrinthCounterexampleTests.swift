// TimeLockLabyrinthCounterexampleTests — feature R03-G20-01 T-R03G2001-012 (agent D) (User Stories 3 and 5;
// SC-R03G2001-007; spec §Clarifications, §Certified fixture, §Counterexamples 1–3; contracts/time-lock-labyrinth-
// core.md §Constraint form). The certified fixture and the three counterexamples, each checked twice: by the kernel
// (`TimeLockLabyrinthRun`, `TimeLockLabyrinthPlay`, `ProductSearch`, `RefutationChecker`) and by the plain evaluation
// of the shared fixtures (`LabyrinthFixtures.plainSteps`, `plainWaited`, `plainJudge`, `plainVerdict`,
// `plainReachable`, `plainDepths`, `plainWays`, `plainAllPatterns`, `plainPatterns`, `plainFirstViolation`: its own
// route walk, sentinel stepping, `t % loop` and pairwise scan), over every reachable pattern set and every full
// assignment of the constraint form. The rejected rule variants (shared cells only, hold 0, contacts over the whole
// horizon, gates on the loop's first pass only) come from the plain judgement's options, never from the kernel.
//
// `r03-g20-fx-small`: the start is `stranded` with 12 moves (gate 0 never opens); every slot open arrives at tick 8
// and is `caught(10, 1)`; 4,096 reachable pattern sets; exactly 4 escape, all `escaped(15)`: `0001|1000|0010` at 3
// edits by 6 shortest sequences, then `0001|1000|0011`, `0001|1000|1010` (4 edits) and `0001|1000|1011` (5): gate
// 2's slots 0 and 3 are never consulted; 3,593 caught and 499 stranded; farthest 12, 2,510 within 6 edits.
// `ProductSearch` finds the 4 solutions; its work and dead ends are read from the first run (a replica of its odometer
// walk over the model's constraint form gives 7,111 units, 499 dead ends on constraint 0 and 3,053 on 1). Hold 0
// escapes 1,383; first-pass-only gates escape none; shared cells only and whole-horizon contacts keep the 4.
// Counterexample 1 `r03-g20-cx-swap`: 4 pattern sets, all `caught(3, 0)` by a swap (traveler 0, 1, 2, 3 against
// sentinel 5, 4, 3, 2 at ticks 0 … 3); the search's root is already a dead end on constraint 1 (the swap at tick 3
// comes before the traveler stands in front of the gate): 1 unit, 0 solutions, the refutation checks; a commit
// reports `impossible`; shared cells only would escape 2 (`01`, `11`, `escaped(5)`).
// Counterexample 2 `r03-g20-cx-hold`: `00` stranded, `10` caught at 4, `01` caught at 6, `11` caught at 4; 7 units,
// 0 solutions (1 dead end on 0, 3 on 1); hold 0 would escape `01` (`escaped(5)`).
// Counterexample 3 `r03-g20-cx-after`: the start is `stranded`; one of 8 pattern sets escapes (`001`, `escaped(7)`, 1
// edit by 1 sequence; 6 caught at 6, 1 stranded); the sentinel steps onto the exit at tick 10, after the hold ended
// at 9; 15 units, the one solution [0, 0, 1] (1 dead end on 0, 6 on 1); whole-horizon contacts would escape none.
// Every number was confirmed by the independent Python model (lead scripts g2001: model, fx, cx, cons, with a replica
// of `ProductSearch`'s odometer walk for the work units) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

@Suite struct TimeLockLabyrinthCounterexampleTests {
    typealias Run = TimeLockLabyrinthRun
    typealias Level = TimeLockLabyrinthLevel
    typealias Fixture = LabyrinthFixtures

    /// The fixture search's work units: "RECORD" until the first host run is compared with the replica's 7,111.
    static let pinnedSmallWork: String = "6151"

    /// The fixture search's dead ends per constraint (`<constraint>:<count>` joined by `,`): "RECORD" until the first
    /// host run is compared with the replica's `0:499,1:3053`.
    static let pinnedSmallDeadEnds: String = "0:19,1:3053"

    /// The four escaping pattern sets of fx-small with their judgement, ascending.
    static let smallEscapes: [String] = [
        "0001|1000|0010 escaped:15", "0001|1000|0011 escaped:15", "0001|1000|1010 escaped:15",
        "0001|1000|1011 escaped:15",
    ]

    /// The nearest solution's run, per tick 0 … 17 `<route index>@<traveler cell>,<sentinel cells>` (research).
    static let solutionTicks: String = "0@6,9,17;0@6,15,23;0@6,21,29;0@6,27,23;1@7,21,17;2@8,15,23;2@8,9,29;"
        + "2@8,3,23;2@8,9,17;3@9,15,23;3@9,21,29;4@10,27,23;5@16,21,17;6@22,15,23;7@28,9,29;8@29,3,23;8@29,9,17;"
        + "8@29,15,23"

    // MARK: - Rule variants, from the plain judgement's options

    /// The pattern sets of `states` (as `<line> <judgement text>`, ascending) that a variant judgement escapes.
    static func variantEscapes(_ level: Level, _ states: [LabyrinthPatterns], swaps: Bool = true, hold: Int? = nil,
                               wholeHorizon: Bool = false, firstPassOnly: Bool = false) -> [String] {
        var result: [String] = []
        for state in states {
            let text: String = Fixture.plainJudge(level, state, swaps: swaps, hold: hold, wholeHorizon: wholeHorizon,
                                                  firstPassOnly: firstPassOnly)
            if text.hasPrefix("escaped:") { result.append(state.line + " " + text) }
        }
        result.sort()
        return result
    }

    // MARK: - Helpers

    /// The constraint-form values of `patterns` in `domainSizes` order: per free gate, per slot 0 ..< loop, 1 when
    /// the gate is open in that slot.
    static func values(_ level: Level, _ patterns: LabyrinthPatterns) -> [Int] {
        var result: [Int] = []
        for gate in level.freeGates {
            for slot in 0..<level.loop {
                var open: Bool = false
                if gate < patterns.gates.count && slot < patterns.gates[gate].count {
                    open = patterns.gates[gate][slot] == 1
                }
                result.append(open ? 1 : 0)
            }
        }
        return result
    }

    /// The pattern set of `values`, recording an issue when the kernel refuses them.
    static func patterns(_ level: Level, _ values: [Int]) -> LabyrinthPatterns {
        guard let result = Run.patterns(level, values: values) else {
            Issue.record("patterns(values: \(values)) refused")
            return level.startPatterns
        }
        return result
    }

    /// The readout's ticks as `<route index>@<cells joined by ,>` joined by `;` (the readout hash's tick line).
    static func tickLine(_ readout: LabyrinthReadout) -> String {
        var parts: [String] = []
        for tick in readout.ticks {
            var cells: [String] = []
            for cell in tick.cells { cells.append(String(cell)) }
            parts.append(String(tick.routeIndex) + "@" + cells.joined(separator: ","))
        }
        return parts.joined(separator: ";")
    }

    /// Breadth-first search over `moves` / `applied` from the start: the pattern sets in visit order, each reachable
    /// set's depth and the number of shortest toggle sequences reaching it.
    static func shortestPaths(_ level: Level) -> (order: [LabyrinthPatterns], depths: [LabyrinthPatterns: Int],
                                                   paths: [LabyrinthPatterns: Int]) {
        let start: LabyrinthPatterns = level.startPatterns
        var order: [LabyrinthPatterns] = [start]
        var depths: [LabyrinthPatterns: Int] = [start: 0]
        var paths: [LabyrinthPatterns: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let state: LabyrinthPatterns = order[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for toggle in Run.moves(level, state) {
                guard let next = Run.applied(level, state, toggle) else {
                    Issue.record("listed toggle refused: \(toggle)")
                    continue
                }
                if let known = depths[next] {
                    if known == depth + 1 { paths[next, default: 0] += count }
                } else {
                    depths[next] = depth + 1
                    paths[next] = count
                    order.append(next)
                }
            }
        }
        return (order, depths, paths)
    }

    /// The constraint a full prefix violates first under the contract: none when escaped, 1 when caught, 0 when
    /// stranded.
    static func expectedViolation(_ judgement: LabyrinthJudgement) -> Int? {
        switch judgement {
        case .escaped: return nil
        case .caught: return 1
        case .stranded: return 0
        case .impossible:
            Issue.record("a physical judgement reported impossible")
            return nil
        }
    }

    /// Checks every reachable pattern set of `level`: the kernel's breadth-first order, depths and shortest-sequence
    /// counts equal the plain ones; its readout ticks (route index, cells, waited) and `steps` equal the plain run;
    /// the physical judgement's text equals the plain judgement and the readout's; `judge` is `impossible` exactly on
    /// a certified level and its text equals the plain verdict; `patterns(values:)` round-trips and equals the plain
    /// pattern set; the full-prefix `firstViolation` equals the plain one and the contract (nil when escaped, 1 when
    /// caught, 0 when stranded), and `violates` is true exactly for it. Returns the physical judgements.
    static func judged(_ level: Level) -> [LabyrinthPatterns: LabyrinthJudgement] {
        let search: (order: [LabyrinthPatterns], depths: [LabyrinthPatterns: Int],
                     paths: [LabyrinthPatterns: Int]) = Self.shortestPaths(level)
        let plainOrder: [LabyrinthPatterns]? = Fixture.plainReachable(level, limit: Level.digestLimit)
        #expect(plainOrder == search.order)
        #expect(Fixture.plainDepths(level) == search.depths)
        #expect(Fixture.plainWays(level) == search.paths)
        var result: [LabyrinthPatterns: LabyrinthJudgement] = [:]
        for state in search.order {
            let line: String = state.line
            let rows: [[Int]] = Fixture.plainSteps(level, state)
            let waited: [Bool] = Fixture.plainWaited(level, state)
            let readout: LabyrinthReadout = Run.readout(level, state)
            let steps: [[Int]] = Run.steps(level, state)
            #expect(readout.ticks.count == level.horizon + 1, "\(line)")
            #expect(rows.count == level.horizon + 1, "\(line)")
            #expect(steps.count == rows.count, "\(line)")
            let ticks: Int = min(readout.ticks.count, min(rows.count, min(steps.count, waited.count)))
            for tick in 0..<ticks {
                let row: [Int] = rows[tick]
                let entry: LabyrinthTick = readout.ticks[tick]
                #expect(entry.tick == tick, "\(line) tick \(tick)")
                #expect([entry.routeIndex] + entry.cells == row, "\(line) tick \(tick)")
                #expect(entry.waited == waited[tick], "\(line) tick \(tick)")
                let stepRow: [Int] = [row[0]] + Array(row.dropFirst(2))
                #expect(steps[tick] == stepRow, "\(line) tick \(tick)")
            }
            let physical: LabyrinthJudgement = Run.physicalJudge(level, state)
            #expect(physical.canonicalText == Fixture.plainJudge(level, state), "\(line)")
            #expect(readout.judgement == physical, "\(line)")
            let judgement: LabyrinthJudgement = Run.judge(level, state)
            let expectedJudgement: LabyrinthJudgement = level.certifiedImpossible ? .impossible : physical
            #expect(judgement == expectedJudgement, "\(line)")
            #expect(judgement.canonicalText == Fixture.plainVerdict(level, state), "\(line)")
            let values: [Int] = Self.values(level, state)
            #expect(Run.patterns(level, values: values) == state, "\(line)")
            #expect(Fixture.plainPatterns(level, values: values) == state, "\(line)")
            let expected: Int? = Self.expectedViolation(physical)
            let violation: Int? = Run.firstViolation(level, prefix: values)
            #expect(violation == expected, "\(line)")
            #expect(Fixture.plainFirstViolation(level, prefix: values) == expected, "\(line)")
            for constraint in 0..<Run.constraintCount(level) {
                let violates: Bool = Run.violates(level, prefix: values, constraint: constraint)
                #expect(violates == (expected == constraint), "\(line) constraint \(constraint)")
            }
            result[state] = physical
        }
        return result
    }

    /// How often each kind of outcome occurs: `escaped`, `caught` or `stranded`.
    static func kinds(_ judgements: [LabyrinthPatterns: LabyrinthJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .escaped:
                result["escaped", default: 0] += 1
            case .caught:
                result["caught", default: 0] += 1
            case .stranded:
                result["stranded", default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The pattern sets whose physical judgement is escaped, as `<line> <judgement text>`, ascending.
    static func escapedLines(_ judgements: [LabyrinthPatterns: LabyrinthJudgement]) -> [String] {
        var result: [String] = []
        for (state, judgement) in judgements {
            if case .escaped = judgement { result.append(state.line + " " + judgement.canonicalText) }
        }
        result.sort()
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest): the kernel's and
    /// the plain `firstViolation` agree on each, and the kernel's pattern set equals the plain enumeration's at the
    /// same position; returns the assignments that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Run.domainSizes(level)
        let plainAll: [LabyrinthPatterns] = Fixture.plainAllPatterns(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var index: Int = 0
        while true {
            let kernel: Int? = Run.firstViolation(level, prefix: values)
            let plain: Int? = Fixture.plainFirstViolation(level, prefix: values)
            #expect(kernel == plain, "\(values)")
            if index < plainAll.count {
                #expect(Run.patterns(level, values: values) == plainAll[index], "\(values)")
            }
            index += 1
            if kernel == nil { result.append(values) }
            var position: Int = sizes.count - 1
            while position >= 0 && values[position] + 1 >= sizes[position] {
                values[position] = 0
                position -= 1
            }
            if position < 0 { break }
            values[position] += 1
        }
        #expect(index == plainAll.count)
        return result
    }

    /// The search's work, solutions, dead ends per constraint and kept entries.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
        let entries: [RefutationEntry]
    }

    /// An exhaustive `ProductSearch` with the constraint form `Run.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Run.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Run.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        #expect(Self.bruteForce(level) == found)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return SearchResult(work: outcome.work, solutions: found, deadEnds: [:], entries: [])
        }
        #expect(refutation.solutions == found)
        var deadEnds: [Int: Int] = [:]
        for entry in refutation.entries {
            if case .deadEnd(_, let constraint) = entry { deadEnds[constraint, default: 0] += 1 }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Run.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let patterns = Run.patterns(level, values: values) else { return false }
                if case .escaped = Run.physicalJudge(level, patterns) { return true }
                return false
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds, entries: refutation.entries)
    }

    /// `deadEnds` as `<constraint>:<count>` joined by `,`, constraints ascending.
    static func deadEndText(_ deadEnds: [Int: Int]) -> String {
        var parts: [String] = []
        for constraint in deadEnds.keys.sorted() { parts.append("\(constraint):\(deadEnds[constraint] ?? 0)") }
        return parts.joined(separator: ",")
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [TimeLockLabyrinthAction]) -> TimeLockLabyrinthPlay {
        var play: TimeLockLabyrinthPlay = TimeLockLabyrinthPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g20-fx-small

    @Test func smallFixtureStartIsStrandedWithTwelveMoves() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.id == "r03-g20-fx-small")
        #expect(!level.certifiedImpossible)
        let start: LabyrinthPatterns = level.startPatterns
        #expect(start == Fixture.patterns("0000|0000|0000"))
        #expect(Run.moves(level, start).count == 12)
        #expect(Fixture.plainToggles(level).count == 12)
        #expect(Run.judge(level, start) == .stranded)
        #expect(Fixture.plainJudge(level, start) == "stranded")
        // Gate 0 never opens: the traveler stays on the entry for the whole run.
        let readout: LabyrinthReadout = Run.readout(level, start)
        #expect(readout.ticks.count == 18)
        for tick in readout.ticks { #expect(tick.routeIndex == 0, "tick \(tick.tick)") }
        let play: TimeLockLabyrinthPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:stranded")
        // Every slot open: the traveler walks the route in 8 ticks and sentinel 1 meets it on the exit at tick 10.
        let open: LabyrinthPatterns = Fixture.patterns("1111|1111|1111")
        let openReadout: LabyrinthReadout = Run.readout(level, open)
        #expect(openReadout.ticks[7].routeIndex == 7)
        #expect(openReadout.ticks[8].routeIndex == 8)
        #expect(openReadout.ticks[10].cells == [29, 21, 29])
        #expect(openReadout.ticks[10].contact == BodyContact(first: 0, second: 2, swapped: false))
        #expect(openReadout.judgement == .caught(tick: 10, sentinel: 1))
        #expect(Fixture.plainJudge(level, open) == "caught:10:1")
    }

    @Test func smallFixtureEscapesExactlyFourOfFourThousandNinetySixPatternSets() throws {
        let level: Level = try Fixture.fxSmall()
        let judgements: [LabyrinthPatterns: LabyrinthJudgement] = Self.judged(level)
        #expect(judgements.count == 4_096)
        #expect(Self.escapedLines(judgements) == Self.smallEscapes)
        let expectedKinds: [String: Int] = ["escaped": 4, "caught": 3_593, "stranded": 499]
        #expect(Self.kinds(judgements) == expectedKinds)
        // The nearest solution's run, tick by tick; the traveler waits at gates 0, 1 and 2.
        let solution: LabyrinthPatterns = Fixture.patterns("0001|1000|0010")
        let readout: LabyrinthReadout = Run.readout(level, solution)
        #expect(Self.tickLine(readout) == Self.solutionTicks)
        #expect(readout.judgement == .escaped(tick: 15))
        var waitedTicks: [Int] = []
        for tick in readout.ticks where tick.waited { waitedTicks.append(tick.tick) }
        #expect(waitedTicks == [1, 2, 3, 6, 7, 8, 10])
    }

    @Test func smallFixtureFewestEditsIsThreeWithSixShortestSequences() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        let search: (order: [LabyrinthPatterns], depths: [LabyrinthPatterns: Int],
                     paths: [LabyrinthPatterns: Int]) = Self.shortestPaths(level)
        #expect(search.order.count == 4_096)
        var farthest: Int = 0
        var withinBudget: Int = 0
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            if depth <= level.budget { withinBudget += 1 }
        }
        #expect(farthest == 12)
        #expect(withinBudget == 2_510)
        // The four solutions at 3, 4, 4 and 5 edits; the nearest by 6 = 3! sequences.
        let lines: [String] = ["0001|1000|0010", "0001|1000|0011", "0001|1000|1010", "0001|1000|1011"]
        let depths: [Int] = [3, 4, 4, 5]
        for index in 0..<lines.count {
            #expect(search.depths[Fixture.patterns(lines[index])] == depths[index], "\(lines[index])")
        }
        let solution: LabyrinthPatterns = Fixture.patterns(lines[0])
        #expect(search.paths[solution] == 6)
        #expect(Fixture.plainWays(level)[solution] == 6)
        let play: TimeLockLabyrinthPlay = Self.played(level, [
            .toggle(gate: "g0", slot: 3, tick: 1), .toggle(gate: "g1", slot: 0, tick: 2),
            .toggle(gate: "g2", slot: 2, tick: 3), .commit(tick: 4)])
        #expect(play.patterns == solution)
        #expect(play.edits == 3)
        #expect(play.outcome.canonicalText == "solved")
    }

    @Test func smallFixtureProductSearchFindsTheFourSolutions() throws {
        let level: Level = try Fixture.fxSmall()
        let sizes: [Int] = Array(repeating: 2, count: 12)
        #expect(Run.domainSizes(level) == sizes)
        #expect(Run.constraintCount(level) == 2)
        let result: SearchResult = try Self.searchAndVerify(level)
        let settings: [[Int]] = [
            [0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 0], [0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 1],
            [0, 0, 0, 1, 1, 0, 0, 0, 1, 0, 1, 0], [0, 0, 0, 1, 1, 0, 0, 0, 1, 0, 1, 1],
        ]
        #expect(result.solutions == settings)
        var lines: [String] = []
        for setting in result.solutions { lines.append(Self.patterns(level, setting).line) }
        #expect(lines == ["0001|1000|0010", "0001|1000|0011", "0001|1000|1010", "0001|1000|1011"])
        // Work units and dead ends: read from the first run (the replica predicts 7,111 and 0:499,1:3053).
        let deadEnds: String = Self.deadEndText(result.deadEnds)
        print("TimeLockLabyrinthCounterexampleTests fx-small search: work \(result.work) (replica 7111), "
              + "dead ends \(deadEnds) (replica 0:499,1:3053)")
        Fixture.checkPin("fx-small-search-work", String(result.work), Self.pinnedSmallWork)
        Fixture.checkPin("fx-small-search-dead-ends", deadEnds, Self.pinnedSmallDeadEnds)
    }

    @Test func smallFixtureRuleVariants() throws {
        let level: Level = try Fixture.fxSmall()
        let order: [LabyrinthPatterns] = Self.shortestPaths(level).order
        #expect(order.count == 4_096)
        // Hold 0 (escape at the arrival itself): 1,383.
        let noHold: [String] = Self.variantEscapes(level, order, hold: 0)
        #expect(noHold.count == 1_383)
        // Gates on the loop's first pass only: none.
        let firstPass: [String] = Self.variantEscapes(level, order, firstPassOnly: true)
        #expect(firstPass.isEmpty)
        // Shared cells only and whole-horizon contacts change nothing on the fixture.
        let noSwap: [String] = Self.variantEscapes(level, order, swaps: false)
        #expect(noSwap == Self.smallEscapes)
        let whole: [String] = Self.variantEscapes(level, order, wholeHorizon: true)
        #expect(whole == Self.smallEscapes)
    }

    // MARK: - Counterexample 1: a swap is a contact (SC-R03G2001-007)

    @Test func swapCatchesAllFourPatternSets() throws {
        let level: Level = try Fixture.cxSwap()
        #expect(level.id == "r03-g20-cx-swap")
        #expect(level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [2, 2])
        let judgements: [LabyrinthPatterns: LabyrinthJudgement] = Self.judged(level)
        #expect(judgements.count == 4)
        #expect(Self.escapedLines(judgements).isEmpty)
        let expectedKinds: [String: Int] = ["caught": 4]
        #expect(Self.kinds(judgements) == expectedKinds)
        for (state, judgement) in judgements {
            #expect(judgement == .caught(tick: 3, sentinel: 0), "\(state.line)")
        }
        let start: LabyrinthPatterns = level.startPatterns
        #expect(Fixture.plainJudge(level, start) == "caught:3:0")
        // The traveler and the sentinel pass through each other: 2 and 3 at tick 2, 3 and 2 at tick 3.
        let readout: LabyrinthReadout = Run.readout(level, start)
        let cells: [[Int]] = [[0, 5], [1, 4], [2, 3], [3, 2]]
        for tick in 0..<cells.count { #expect(readout.ticks[tick].cells == cells[tick], "tick \(tick)") }
        #expect(readout.ticks[2].contact == nil)
        #expect(readout.ticks[3].contact == BodyContact(first: 0, second: 1, swapped: true))
    }

    @Test func swapProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try Fixture.cxSwap()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        // The root is a dead end on constraint 1: the swap at tick 3 comes before the traveler reaches the gate.
        #expect(result.work == 1)
        #expect(result.deadEnds == [1: 1])
        #expect(result.entries == [.deadEnd(prefix: [], constraint: 1)])
        #expect(Run.firstViolation(level, prefix: []) == 1)
        #expect(Fixture.plainFirstViolation(level, prefix: []) == 1)
    }

    @Test func swapCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try Fixture.cxSwap()
        #expect(Run.judge(level, level.startPatterns) == .impossible)
        #expect(Fixture.plainVerdict(level, level.startPatterns) == "impossible")
        let play: TimeLockLabyrinthPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the contact alone.
        let values: [Int] = Self.values(level, level.startPatterns)
        #expect(values == [0, 0])
        #expect(Run.firstViolation(level, prefix: values) == 1)
        #expect(!Run.violates(level, prefix: values, constraint: 0))
        #expect(Run.violates(level, prefix: values, constraint: 1))
    }

    @Test func swapSharedCellsOnlyWouldEscapeTwo() throws {
        let level: Level = try Fixture.cxSwap()
        let order: [LabyrinthPatterns] = Self.shortestPaths(level).order
        #expect(order.count == 4)
        let noSwap: [String] = Self.variantEscapes(level, order, swaps: false)
        #expect(noSwap == ["01 escaped:5", "11 escaped:5"])
    }

    // MARK: - Counterexample 2: the hold counts

    @Test func holdEscapesNoneOfFourPatternSets() throws {
        let level: Level = try Fixture.cxHold()
        #expect(level.id == "r03-g20-cx-hold")
        #expect(level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [2, 2])
        let judgements: [LabyrinthPatterns: LabyrinthJudgement] = Self.judged(level)
        #expect(judgements.count == 4)
        #expect(Self.escapedLines(judgements).isEmpty)
        let expectedKinds: [String: Int] = ["caught": 3, "stranded": 1]
        #expect(Self.kinds(judgements) == expectedKinds)
        let lines: [String] = ["00", "10", "01", "11"]
        let texts: [String] = ["stranded", "caught:4:0", "caught:6:0", "caught:4:0"]
        for index in 0..<lines.count {
            let state: LabyrinthPatterns = Fixture.patterns(lines[index])
            #expect(Run.physicalJudge(level, state).canonicalText == texts[index], "\(lines[index])")
        }
        #expect(Run.physicalJudge(level, level.startPatterns) == .stranded)
        let play: TimeLockLabyrinthPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 7)
        #expect(result.deadEnds == [0: 1, 1: 3])
    }

    @Test func holdZeroWouldEscapeOne() throws {
        let level: Level = try Fixture.cxHold()
        let order: [LabyrinthPatterns] = Self.shortestPaths(level).order
        let noHold: [String] = Self.variantEscapes(level, order, hold: 0)
        #expect(noHold == ["01 escaped:5"])
    }

    // MARK: - Counterexample 3: a contact after the hold does not count

    @Test func afterEscapesExactlyOneOfEightPatternSetsOneEditAway() throws {
        let level: Level = try Fixture.cxAfter()
        #expect(level.id == "r03-g20-cx-after")
        #expect(!level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [2, 2, 2])
        let start: LabyrinthPatterns = level.startPatterns
        #expect(Run.physicalJudge(level, start) == .stranded)
        #expect(Fixture.plainJudge(level, start) == "stranded")
        let judgements: [LabyrinthPatterns: LabyrinthJudgement] = Self.judged(level)
        #expect(judgements.count == 8)
        #expect(Self.escapedLines(judgements) == ["001 escaped:7"])
        let expectedKinds: [String: Int] = ["escaped": 1, "caught": 6, "stranded": 1]
        #expect(Self.kinds(judgements) == expectedKinds)
        for (state, judgement) in judgements {
            if case .caught = judgement {
                #expect(judgement == .caught(tick: 6, sentinel: 0), "\(state.line)")
            }
        }
        let solution: LabyrinthPatterns = Fixture.patterns("001")
        let search: (order: [LabyrinthPatterns], depths: [LabyrinthPatterns: Int],
                     paths: [LabyrinthPatterns: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 1)
        #expect(search.paths[solution] == 1)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[0, 0, 1]])
        #expect(result.work == 15)
        #expect(result.deadEnds == [0: 1, 1: 6])
        let play: TimeLockLabyrinthPlay = Self.played(level, [.toggle(gate: "g0", slot: 2, tick: 1), .commit(tick: 2)])
        #expect(play.outcome.canonicalText == "solved")
    }

    @Test func afterSentinelReachesTheExitAfterTheHoldAndWholeHorizonEscapesNone() throws {
        let level: Level = try Fixture.cxAfter()
        let solution: LabyrinthPatterns = Fixture.patterns("001")
        let readout: LabyrinthReadout = Run.readout(level, solution)
        #expect(readout.judgement == .escaped(tick: 7))
        #expect(readout.ticks.count == 11)
        #expect(readout.ticks[7].routeIndex == 5)
        #expect(readout.ticks[6].routeIndex == 4)
        // The sentinel steps onto the exit (cell 17) at tick 10, after the hold ended at tick 9.
        #expect(readout.ticks[10].cells == [17, 17])
        #expect(readout.ticks[10].contact == BodyContact(first: 0, second: 1, swapped: false))
        for tick in 0...9 { #expect(readout.ticks[tick].contact == nil, "tick \(tick)") }
        #expect(Fixture.plainJudge(level, solution, wholeHorizon: true) == "caught:10:0")
        let order: [LabyrinthPatterns] = Self.shortestPaths(level).order
        let whole: [String] = Self.variantEscapes(level, order, wholeHorizon: true)
        #expect(whole.isEmpty)
    }
}
