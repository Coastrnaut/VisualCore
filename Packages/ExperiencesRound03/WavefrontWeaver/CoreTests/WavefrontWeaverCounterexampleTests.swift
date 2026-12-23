// WavefrontWeaverCounterexampleTests — feature R03-G18-01 T-R03G1801-015 (agent D) (User Stories 3 and 5;
// SC-R03G1801-007; spec §Certified fixture, §Counterexamples 1–3; contracts/wavefront-weaver-core.md).
// The certified fixture and the three counterexamples, each checked twice: by the kernel (`WavefrontWeaverField`,
// `WavefrontWeaverPlay`, `ProductSearch`, `RefutationChecker`) and by the plain evaluation of the shared fixtures
// (`WeaverFixtures.plainJudge`, `plainArrivals`, `plainIntensity`, `plainReachable`, `plainDepths`,
// `plainFirstViolation`: its own distance, cosine values, modulo 12 and offset triples), over every reachable state
// and every full assignment of the constraint form. The judgement variants (a bright threshold, equal arrivals, a
// dial that stops at its ends) are written here, from the plain evaluation, never from the kernel.
//
// `r03-g18-fx-small`: the start is `unwoven(missing: [0, 1, 2], burning: [])` with 7 moves; 3,264 reachable states;
// exactly one woven (source 0 at (0,0,1) phase 4, source 1 at (2,2,0) phase 0); by (missing, any burning): woven 1,
// (1, none) 39, (2, none) 215, (2, burning) 24, (3, none) 2,929, (3, burning) 56. Fewest steps 4 with 6 shortest
// sequences, farthest 16, 2,680 within the budget of 10. `ProductSearch`: 253 units, 25 dead ends on constraint 0
// and 207 on 1, the one solution [9, 8, 0]. Bright at intensity ≥ 15 of 16 would weave 3 states.
// Counterexample 1 `r03-g18-cx-parity`: 36 reachable states, none woven ((1, none) 6, (2, none) 30); the start
// reports `unwoven(missing: [0], burning: [])` with nodes (0,0,0) and (2,0,0); 40 units, 0 solutions (36 dead ends
// on 1), the refutation checks; a commit reports `impossible`; equal arrivals would weave all 36.
// Counterexample 2 `r03-g18-cx-coherence`: the start's target receives indices 0 and 1, intensity 15 of 16, and is
// not a node; one of 144 states woven (phases 11, 11), one step away; 25 units, [11, 11] (22 dead ends on 1); the
// threshold calls the start woven (and weaves 5 of the 144).
// Counterexample 3 `r03-g18-cx-wrap`: the start is `unwoven(missing: [0], burning: [])`; one of 12 states woven
// (phase 11) one step away by turn −1; 13 units, [11] (11 dead ends on 1); a dial that stops at its ends needs 11
// steps, beyond the budget of 5.
// Every number was confirmed by the independent Python model (lead scripts g1801: model, fx, cons) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

@Suite struct WavefrontWeaverCounterexampleTests {
    typealias Field = WavefrontWeaverField
    typealias Level = WavefrontWeaverLevel

    // MARK: - Judgement variants, written here from the plain evaluation

    /// Whether `cell` is bright under a threshold: plain intensity at least 8 · sources − 1 (15 of 16 for two).
    static func thresholdBright(_ level: Level, _ state: WeaveState, cell: [Int]) -> Bool {
        let bright: Int = 8 * level.sourceCells.count - 1
        return WeaverFixtures.plainIntensity(level, state, cell: cell) >= bright
    }

    /// Whether `cell` is bright under "equal arrivals": every source's plain arrival index is the same.
    static func equalArrivals(_ level: Level, _ state: WeaveState, cell: [Int]) -> Bool {
        let arrivals: [Int] = WeaverFixtures.plainArrivals(level, state, cell: cell)
        guard let first = arrivals.first else { return false }
        for arrival in arrivals where arrival != first { return false }
        return true
    }

    /// Whether every target is bright and no forbidden cell is, with `bright` deciding each cell.
    static func wovenUnder(_ level: Level, _ state: WeaveState,
                           _ bright: (Level, WeaveState, [Int]) -> Bool) -> Bool {
        for cell in level.targetCells where !bright(level, state, cell) { return false }
        for cell in level.forbiddenCells where bright(level, state, cell) { return false }
        return true
    }

    /// How many of `states` the variant `bright` calls woven.
    static func countWoven(_ level: Level, _ states: [WeaveState],
                           _ bright: (Level, WeaveState, [Int]) -> Bool) -> Int {
        var count: Int = 0
        for state in states where Self.wovenUnder(level, state, bright) { count += 1 }
        return count
    }

    /// For a level of one anchored source: the fewest turns from the start phase to a phase the plain evaluation
    /// calls woven when the dial stops at 0 and 11 (no wrap), or nil when none is reachable.
    static func stoppingDialSteps(_ level: Level) -> Int? {
        let start: WeaveState = level.startState
        let cell: [Int] = level.sourceCells[0]
        var depth: [Int: Int] = [start.phases[0]: 0]
        var queue: [Int] = [start.phases[0]]
        var head: Int = 0
        while head < queue.count {
            let phase: Int = queue[head]
            head += 1
            let here: Int = depth[phase] ?? 0
            let state: WeaveState = WeaverFixtures.state([cell], [phase])
            if WeaverFixtures.plainJudge(level, state) == "woven" { return here }
            var next: [Int] = []
            if phase < 11 { next.append(phase + 1) }
            if phase > 0 { next.append(phase - 1) }
            for candidate in next where depth[candidate] == nil {
                depth[candidate] = here + 1
                queue.append(candidate)
            }
        }
        return nil
    }

    // MARK: - Helpers

    /// The constraint-form values of `state` in `domainSizes` order: per source its cell index (if movable), then
    /// its phase (if tunable).
    static func values(_ level: Level, _ state: WeaveState) -> [Int] {
        var result: [Int] = []
        for source in 0..<level.sourceCells.count {
            if !level.anchored.contains(source) {
                guard let index = level.cellIndex(state.positions[source]) else {
                    Issue.record("cell of source \(source) outside the lattice in \(state.line)")
                    return result
                }
                result.append(index)
            }
            if !level.locked.contains(source) { result.append(state.phases[source]) }
        }
        return result
    }

    /// The state of `values`, recording an issue when the kernel refuses them.
    static func state(_ level: Level, _ values: [Int]) -> WeaveState {
        guard let result = Field.state(level, values: values) else {
            Issue.record("state(values: \(values)) refused")
            return level.startState
        }
        return result
    }

    /// `move` applied to `state`, or nil (an issue is recorded) when it is not one of `moves(level, state)`.
    static func step(_ level: Level, _ state: WeaveState, _ move: WeaveMove) -> WeaveState? {
        guard Field.moves(level, state).contains(move) else {
            Issue.record("\(move) not listed from \(state.line)")
            return nil
        }
        guard let next = Field.applied(level, state, move) else {
            Issue.record("listed \(move) refused from \(state.line)")
            return nil
        }
        return next
    }

    /// The turn of source `source` by `direction`; records an issue when `DialTurn` refuses it.
    static func turn(_ source: Int, _ direction: Int) -> WeaveMove {
        guard let dial = DialTurn(control: source, direction: direction) else {
            Issue.record("DialTurn(control: \(source), direction: \(direction)) refused")
            return WeaveMove.move(source: source, axis: .plusX)
        }
        return WeaveMove.turn(dial)
    }

    /// Breadth-first search over `moves` / `applied` from the start: the states in visit order, each reachable
    /// state's depth and the number of shortest move sequences reaching it.
    static func shortestPaths(_ level: Level) -> (order: [WeaveState], depths: [WeaveState: Int],
                                                   paths: [WeaveState: Int]) {
        let start: WeaveState = level.startState
        var order: [WeaveState] = [start]
        var depths: [WeaveState: Int] = [start: 0]
        var paths: [WeaveState: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let state: WeaveState = order[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for move in Field.moves(level, state) {
                guard let next = Field.applied(level, state, move) else {
                    Issue.record("listed move refused: \(move)")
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

    /// Checks every reachable state of `level`: the kernel's breadth-first order and depths equal the plain ones,
    /// the physical judgement's text equals the plain judgement, `judge` is `impossible` exactly on a certified
    /// level, `state(values:)` round-trips, the full-prefix `firstViolation` equals the plain one and is nil exactly
    /// on woven states (otherwise 1 for a missing target, 2 for a burning forbidden cell), and `violates` is true
    /// exactly for those. Returns the physical judgements.
    static func judged(_ level: Level) -> [WeaveState: WeaveJudgement] {
        let search: (order: [WeaveState], depths: [WeaveState: Int], paths: [WeaveState: Int]) =
            Self.shortestPaths(level)
        let plainOrder: [WeaveState]? = WeaverFixtures.plainReachable(level, limit: Level.digestLimit)
        #expect(plainOrder == search.order)
        #expect(WeaverFixtures.plainDepths(level) == search.depths)
        var result: [WeaveState: WeaveJudgement] = [:]
        for state in search.order {
            let line: String = state.line
            let physical: WeaveJudgement = Field.physicalJudge(level, state)
            let plain: String = WeaverFixtures.plainJudge(level, state)
            #expect(physical.canonicalText == plain, "\(line)")
            let judgement: WeaveJudgement = Field.judge(level, state)
            #expect(judgement == (level.certifiedImpossible ? WeaveJudgement.impossible : physical), "\(line)")
            let values: [Int] = Self.values(level, state)
            #expect(Field.state(level, values: values) == state, "\(line)")
            var failing: [Bool] = [false, false, false]
            if case let .unwoven(missing, burning) = physical {
                failing = [false, !missing.isEmpty, !burning.isEmpty]
            }
            let expected: Int? = failing.firstIndex(of: true)
            let violation: Int? = Field.firstViolation(level, prefix: values)
            #expect(violation == expected, "\(line)")
            #expect(WeaverFixtures.plainFirstViolation(level, prefix: values) == expected, "\(line)")
            #expect((violation == nil) == (plain == "woven"), "\(line)")
            for constraint in 0..<3 {
                let violates: Bool = Field.violates(level, prefix: values, constraint: constraint)
                #expect(violates == failing[constraint], "\(line) constraint \(constraint)")
            }
            result[state] = physical
        }
        return result
    }

    /// How often each kind of outcome occurs: `woven`, or `m<missing count>` with `+burning` when any forbidden
    /// cell burns.
    static func kinds(_ judgements: [WeaveState: WeaveJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .woven:
                result["woven", default: 0] += 1
            case .unwoven(let missing, let burning):
                var key: String = "m" + String(missing.count)
                if !burning.isEmpty { key += "+burning" }
                result[key, default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The states whose physical judgement is woven, as lines, ascending.
    static func wovenLines(_ judgements: [WeaveState: WeaveJudgement]) -> [String] {
        var result: [String] = []
        for (state, judgement) in judgements where judgement == .woven { result.append(state.line) }
        result.sort()
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest): the kernel's and
    /// the plain `firstViolation` agree on each; returns the assignments that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Field.domainSizes(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        while true {
            let kernel: Int? = Field.firstViolation(level, prefix: values)
            let plain: Int? = WeaverFixtures.plainFirstViolation(level, prefix: values)
            #expect(kernel == plain, "\(values)")
            if kernel == nil { result.append(values) }
            var position: Int = sizes.count - 1
            while position >= 0 && values[position] + 1 >= sizes[position] {
                values[position] = 0
                position -= 1
            }
            if position < 0 { break }
            values[position] += 1
        }
        return result
    }

    /// The search's work, solutions and dead ends per constraint.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
    }

    /// An exhaustive `ProductSearch` with the constraint form `Field.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Field.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Field.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        #expect(Self.bruteForce(level) == found)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return SearchResult(work: outcome.work, solutions: found, deadEnds: [:])
        }
        #expect(refutation.solutions == found)
        var deadEnds: [Int: Int] = [:]
        for entry in refutation.entries {
            if case .deadEnd(_, let constraint) = entry { deadEnds[constraint, default: 0] += 1 }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Field.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let state = Field.state(level, values: values) else { return false }
                return Field.physicalJudge(level, state) == .woven
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [WavefrontWeaverAction]) -> WavefrontWeaverPlay {
        var play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    /// The lattice point of `cell`.
    static func point(_ cell: [Int]) -> GridPoint {
        GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    // MARK: - r03-g18-fx-small

    @Test func smallFixtureStartHasNoNodeAndMissesEveryTarget() throws {
        let level: Level = try WeaverFixtures.fxSmall()
        #expect(level.id == "r03-g18-fx-small")
        #expect(!level.certifiedImpossible)
        let start: WeaveState = level.startState
        #expect(start == WeaverFixtures.state([[0, 0, 1], [2, 0, 0]], [4, 10]))
        #expect(Field.moves(level, start).count == 7)
        #expect(WeaverFixtures.plainMoves(level, start).count == 7)
        #expect(Field.readout(level, start).nodes.isEmpty)
        for cell in level.cells {
            #expect(!WeaverFixtures.plainIsNode(level, start, cell: [cell.x, cell.y, cell.z]))
        }
        let expected: WeaveJudgement = .unwoven(missing: [0, 1, 2], burning: [])
        #expect(Field.judge(level, start) == expected)
        #expect(expected.canonicalText == "unwoven:0,1,2:")
        #expect(WeaverFixtures.plainJudge(level, start) == "unwoven:0,1,2:")
        let play: WavefrontWeaverPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:unwoven:0,1,2:")
    }

    @Test func smallFixtureWeavesExactlyOneOfThreeThousandTwoHundredSixtyFourStates() throws {
        let level: Level = try WeaverFixtures.fxSmall()
        let judgements: [WeaveState: WeaveJudgement] = Self.judged(level)
        #expect(judgements.count == 3_264)
        let solution: WeaveState = WeaverFixtures.state([[0, 0, 1], [2, 2, 0]], [4, 0])
        #expect(Self.wovenLines(judgements) == [solution.line])
        #expect(Self.kinds(judgements) == ["woven": 1, "m1": 39, "m2": 215, "m2+burning": 24, "m3": 2_929,
                                           "m3+burning": 56])
        #expect(Field.judge(level, solution) == .woven)
        // Source 0 reaches the targets at distances 5, 2, 2 (indices 24, 12, 12); source 1 at 0, 3, 3.
        for cell in level.targetCells {
            #expect(WeaverFixtures.plainArrivals(level, solution, cell: cell) == [0, 0])
            #expect(Field.cell(level, solution, at: Self.point(cell)).isNode)
        }
        // At the forbidden cell (2,1,1) source 0 arrives at index 16 mod 12 = 4.
        let forbidden: WeaveCellReadout = Field.cell(level, solution, at: GridPoint(x: 2, y: 1, z: 1))
        #expect(forbidden.arrivals[0] == 4)
        #expect(!forbidden.isNode)
        #expect(WeaverFixtures.plainArrivals(level, solution, cell: [2, 1, 1])[0] == 4)
    }

    @Test func smallFixtureFewestStepsIsFourWithSixShortestSequences() throws {
        let level: Level = try WeaverFixtures.fxSmall()
        #expect(level.budget == 10)
        let search: (order: [WeaveState], depths: [WeaveState: Int], paths: [WeaveState: Int]) =
            Self.shortestPaths(level)
        #expect(search.order.count == 3_264)
        var farthest: Int = 0
        var withinBudget: Int = 0
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            if depth <= level.budget { withinBudget += 1 }
        }
        #expect(farthest == 16)
        #expect(withinBudget == 2_680)
        let solution: WeaveState = WeaverFixtures.state([[0, 0, 1], [2, 2, 0]], [4, 0])
        #expect(search.depths[solution] == 4)
        #expect(search.paths[solution] == 6)
        // The witness: source 1 +y twice, its phase +1 twice (10 → 0); 6 = 4! / (2! 2!) orders.
        let witness: [WeaveMove] = [.move(source: 1, axis: .plusY), .move(source: 1, axis: .plusY),
                                    Self.turn(1, 1), Self.turn(1, 1)]
        var state: WeaveState = level.startState
        for move in witness {
            guard let next = Self.step(level, state, move) else { return }
            state = next
        }
        #expect(state == solution)
        let play: WavefrontWeaverPlay = Self.played(level, [
            .move(source: "s1", axis: 1, tick: 1), .move(source: "s1", axis: 1, tick: 2),
            .turn(source: "s1", direction: 1, tick: 3), .turn(source: "s1", direction: 1, tick: 4),
            .commit(tick: 5)])
        #expect(play.state == solution)
        #expect(play.outcome.canonicalText == "solved")
    }

    @Test func smallFixtureProductSearchDoesTwoHundredFiftyThreeUnits() throws {
        let level: Level = try WeaverFixtures.fxSmall()
        #expect(Field.domainSizes(level) == [18, 18, 12])
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[9, 8, 0]])
        #expect(result.work == 253)
        #expect(result.deadEnds == [0: 25, 1: 207])
        #expect(Self.state(level, [9, 8, 0]) == WeaverFixtures.state([[0, 0, 1], [2, 2, 0]], [4, 0]))
    }

    @Test func smallFixtureBrightThresholdWouldWeaveThreeStates() throws {
        let level: Level = try WeaverFixtures.fxSmall()
        let order: [WeaveState] = Self.shortestPaths(level).order
        #expect(Self.countWoven(level, order, Self.thresholdBright) == 3)
        // The three: source 1 on (2,2,0) with phase 11, 0 or 1 (target intensities 15 or 16).
        for phase in [11, 0, 1] {
            let state: WeaveState = WeaverFixtures.state([[0, 0, 1], [2, 2, 0]], [4, phase])
            #expect(Self.wovenUnder(level, state, Self.thresholdBright), "phase \(phase)")
        }
        #expect(!Self.wovenUnder(level, level.startState, Self.thresholdBright))
    }

    // MARK: - Counterexample 1: neighbours cannot both peak (SC-R03G1801-007)

    @Test func parityWeavesNoneOfThirtySixStates() throws {
        let level: Level = try WeaverFixtures.cxParity()
        #expect(level.id == "r03-g18-cx-parity")
        #expect(level.certifiedImpossible)
        #expect(Field.domainSizes(level) == [3, 12])
        let judgements: [WeaveState: WeaveJudgement] = Self.judged(level)
        #expect(judgements.count == 36)
        #expect(Self.wovenLines(judgements).isEmpty)
        #expect(Self.kinds(judgements) == ["m1": 6, "m2": 30])
        let start: WeaveState = level.startState
        #expect(Field.physicalJudge(level, start) == .unwoven(missing: [0], burning: []))
        #expect(WeaverFixtures.plainJudge(level, start) == "unwoven:0:")
        let nodes: [GridPoint] = [GridPoint(x: 0, y: 0, z: 0), GridPoint(x: 2, y: 0, z: 0)]
        #expect(Field.readout(level, start).nodes == nodes)
        #expect(WeaverFixtures.plainIsNode(level, start, cell: [0, 0, 0]))
        #expect(!WeaverFixtures.plainIsNode(level, start, cell: [1, 0, 0]))
        #expect(WeaverFixtures.plainIsNode(level, start, cell: [2, 0, 0]))
    }

    @Test func parityProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try WeaverFixtures.cxParity()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 40)
        #expect(result.deadEnds == [1: 36])
    }

    @Test func parityCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try WeaverFixtures.cxParity()
        #expect(Field.judge(level, level.startState) == .impossible)
        let play: WavefrontWeaverPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the missing target 0.
        let values: [Int] = Self.values(level, level.startState)
        #expect(values == [0, 0])
        #expect(Field.firstViolation(level, prefix: values) == 1)
        #expect(Field.violates(level, prefix: values, constraint: 1))
        #expect(!Field.violates(level, prefix: values, constraint: 0))
    }

    @Test func parityEqualArrivalsWouldWeaveAllThirtySix() throws {
        let level: Level = try WeaverFixtures.cxParity()
        let order: [WeaveState] = Self.shortestPaths(level).order
        #expect(order.count == 36)
        #expect(Self.countWoven(level, order, Self.equalArrivals) == 36)
        #expect(Self.wovenUnder(level, level.startState, Self.equalArrivals))
    }

    // MARK: - Counterexample 2: peak interference is exact coherence, not a bright threshold

    @Test func coherenceStartTargetHasIntensityFifteenAndIsNoNode() throws {
        let level: Level = try WeaverFixtures.cxCoherence()
        #expect(level.id == "r03-g18-cx-coherence")
        #expect(!level.certifiedImpossible)
        let start: WeaveState = level.startState
        #expect(Field.physicalJudge(level, start) == .unwoven(missing: [0], burning: []))
        #expect(WeaverFixtures.plainJudge(level, start) == "unwoven:0:")
        let target: WeaveCellReadout = Field.cell(level, start, at: GridPoint(x: 1, y: 0, z: 0))
        #expect(target.distances == [1, 1])
        #expect(target.arrivals == [0, 1])
        #expect(target.intensity == 15)
        #expect(!target.isNode)
        #expect(WeaverFixtures.plainArrivals(level, start, cell: [1, 0, 0]) == [0, 1])
        #expect(WeaverFixtures.plainIntensity(level, start, cell: [1, 0, 0]) == 15)
        #expect(!WeaverFixtures.plainIsNode(level, start, cell: [1, 0, 0]))
    }

    @Test func coherenceWeavesExactlyOneOfOneHundredFortyFourStatesOneStepAway() throws {
        let level: Level = try WeaverFixtures.cxCoherence()
        #expect(Field.domainSizes(level) == [12, 12])
        let judgements: [WeaveState: WeaveJudgement] = Self.judged(level)
        #expect(judgements.count == 144)
        let solution: WeaveState = WeaverFixtures.state([[0, 0, 0], [2, 0, 0]], [11, 11])
        #expect(Self.wovenLines(judgements) == [solution.line])
        let search: (order: [WeaveState], depths: [WeaveState: Int], paths: [WeaveState: Int]) =
            Self.shortestPaths(level)
        #expect(search.depths[solution] == 1)
        #expect(search.paths[solution] == 1)
        guard let state = Self.step(level, level.startState, Self.turn(1, -1)) else { return }
        #expect(state == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[11, 11]])
        #expect(result.work == 25)
        #expect(result.deadEnds == [1: 22])
    }

    @Test func coherenceBrightThresholdWouldCallTheStartWoven() throws {
        let level: Level = try WeaverFixtures.cxCoherence()
        #expect(Self.wovenUnder(level, level.startState, Self.thresholdBright))
        let order: [WeaveState] = Self.shortestPaths(level).order
        #expect(Self.countWoven(level, order, Self.thresholdBright) == 5)
    }

    // MARK: - Counterexample 3: the phase dial wraps

    @Test func wrapWeavesExactlyOneOfTwelveStatesOneTurnDownAway() throws {
        let level: Level = try WeaverFixtures.cxWrap()
        #expect(level.id == "r03-g18-cx-wrap")
        #expect(!level.certifiedImpossible)
        #expect(level.budget == 5)
        #expect(Field.domainSizes(level) == [12])
        let start: WeaveState = level.startState
        #expect(Field.physicalJudge(level, start) == .unwoven(missing: [0], burning: []))
        #expect(WeaverFixtures.plainJudge(level, start) == "unwoven:0:")
        let judgements: [WeaveState: WeaveJudgement] = Self.judged(level)
        #expect(judgements.count == 12)
        let solution: WeaveState = WeaverFixtures.state([[0, 0, 0]], [11])
        #expect(Self.wovenLines(judgements) == [solution.line])
        let search: (order: [WeaveState], depths: [WeaveState: Int], paths: [WeaveState: Int]) =
            Self.shortestPaths(level)
        #expect(search.depths[solution] == 1)
        #expect(search.paths[solution] == 1)
        // 0 − 1 wraps to 11.
        guard let state = Self.step(level, start, Self.turn(0, -1)) else { return }
        #expect(state == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[11]])
        #expect(result.work == 13)
        #expect(result.deadEnds == [1: 11])
    }

    @Test func wrapStoppingDialWouldNeedElevenStepsBeyondTheBudget() throws {
        let level: Level = try WeaverFixtures.cxWrap()
        let steps: Int? = Self.stoppingDialSteps(level)
        #expect(steps == 11)
        if let steps { #expect(steps > level.budget) }
    }
}
