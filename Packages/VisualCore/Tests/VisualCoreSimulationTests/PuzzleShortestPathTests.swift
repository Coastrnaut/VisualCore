// PuzzleShortestPathTests — feature R03-G12-02 T-R03G1202-003 (agent A) (SC-R03G1202-009; research S1, clarify Q1;
// contract specs/r03-g12-02-deterministic-solver-proof-and-repl/contracts/puzzle-shortest-path.md). The shared
// breadth-first shortest move list against a hand-written layer-by-layer search over explicit small directed graphs
// wrapped as `PuzzleRules` (node states, edge-index moves, some edges refused by `apply`): equal outcomes on 200 graphs
// from a fixed linear congruential generator at an ample budget and at budgets 1 … 8; the edge cases of the contract
// (start goal, isolated start, budget 1, budget 0 and below); and the found list checked as the first in move order
// among all shortest lists by enumerating every move list up to the shortest length on 200 graphs of ≤ 8 nodes.
// Two worked examples are computed by hand in comments. No clock; every generator has a literal seed.
import Testing
@testable import VisualCoreSimulation

/// An explicit directed graph as puzzle rules: a state is a node, a move is an index into the node's out-list;
/// `apply` refuses an edge flagged in `refused` (and any index outside the list).
private struct GraphRules: PuzzleRules {
    /// The target node of each out-edge, per node.
    let targets: [[Int]]
    /// Whether each out-edge is refused by `apply`, per node.
    let refused: [[Bool]]

    var rulesID: String { "test-graph" }

    func moves(in state: Int) -> [Int] {
        guard state >= 0, state < targets.count else { return [] }
        var list: [Int] = []
        for edge in 0..<targets[state].count { list.append(edge) }
        return list
    }

    func apply(_ move: Int, to state: Int) -> Int? {
        guard state >= 0, state < targets.count, move >= 0, move < targets[state].count else { return nil }
        return refused[state][move] ? nil : targets[state][move]
    }

    func isSolved(_ state: Int) -> Bool { false }
}

/// A graph with no refused edge.
private func plainGraph(_ targets: [[Int]]) -> GraphRules {
    var refused: [[Bool]] = []
    for list in targets { refused.append([Bool](repeating: false, count: list.count)) }
    return GraphRules(targets: targets, refused: refused)
}

/// A 64-bit linear congruential generator (Knuth's MMIX constants), literal seed, upper bits used.
private struct GraphLCG {
    var state: UInt64

    mutating func next(_ bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }
}

/// One random case: a graph, a start and a goal set.
private struct GraphCase {
    let rules: GraphRules
    let start: Int
    let goals: Set<Int>
}

/// A random graph of 1 … `maxNodes` nodes, 0 … 4 out-edges each (self-loops and repeated targets allowed), about one
/// edge in five refused; the goal set is empty in about a third of the cases, else each node is a goal with
/// probability 1/4.
private func randomCase(_ generator: inout GraphLCG, maxNodes: Int) -> GraphCase {
    let nodes: Int = 1 + generator.next(maxNodes)
    var targets: [[Int]] = []
    var refused: [[Bool]] = []
    for _ in 0..<nodes {
        let edges: Int = generator.next(5)
        var list: [Int] = []
        var flags: [Bool] = []
        for _ in 0..<edges {
            list.append(generator.next(nodes))
            flags.append(generator.next(5) == 0)
        }
        targets.append(list)
        refused.append(flags)
    }
    var goals: Set<Int> = []
    if generator.next(3) != 0 {
        for node in 0..<nodes where generator.next(4) == 0 { goals.insert(node) }
    }
    let start: Int = generator.next(nodes)
    return GraphCase(rules: GraphRules(targets: targets, refused: refused), start: start, goals: goals)
}

/// The hand-written reference: layer by layer, each discovered node keeping its whole move list (no parent chain),
/// the edges read straight from the graph. The same budget rule: a new node found when `budget` nodes are already
/// discovered ends the search unfinished.
private func referenceSearch(_ graph: GraphRules, start: Int, budget: Int,
                             goals: Set<Int>) -> ShortestPathOutcome<GraphRules> {
    if goals.contains(start) { return .found(moves: [], target: start, explored: 1) }
    var paths: [Int: [Int]] = [start: []]
    var discovered: Int = 1
    var layer: [Int] = [start]
    while !layer.isEmpty {
        var nextLayer: [Int] = []
        for node in layer {
            let path: [Int] = paths[node, default: []]
            for edge in 0..<graph.targets[node].count {
                if graph.refused[node][edge] { continue }
                let target: Int = graph.targets[node][edge]
                if paths[target] != nil { continue }
                if discovered >= budget { return .unfinished(explored: discovered) }
                discovered += 1
                var extended: [Int] = path
                extended.append(edge)
                paths[target] = extended
                if goals.contains(target) { return .found(moves: extended, target: target, explored: discovered) }
                nextLayer.append(target)
            }
        }
        layer = nextLayer
    }
    return .exhausted(explored: discovered)
}

/// The shared step under test with the goal set as its goal; nil when it throws. `calls` counts the goal calls.
private func shared(_ graph: GraphRules, start: Int, budget: Int, goals: Set<Int>,
                    calls: inout Int) -> ShortestPathOutcome<GraphRules>? {
    var count: Int = 0
    do {
        let outcome: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
            graph, from: start, budget: budget,
            isGoal: { (node: Int) -> Bool in
                count += 1
                return goals.contains(node)
            })
        calls = count
        return outcome
    } catch {
        calls = count
        return nil
    }
}

/// The discovered-state count of an outcome.
private func exploredCount(_ outcome: ShortestPathOutcome<GraphRules>) -> Int {
    switch outcome {
    case .found(_, _, let explored): explored
    case .exhausted(let explored): explored
    case .unfinished(let explored): explored
    }
}

/// What enumerating every move list up to a length saw.
private struct Enumeration {
    /// The first list (in move order) of exactly the length that ends on a goal.
    var first: [Int]?
    /// How many lists of exactly the length end on a goal (without passing one earlier).
    var atLength: Int = 0
    /// Whether some shorter list ends on a goal.
    var shorter: Bool = false
}

/// Depth-first enumeration of every accepted move list from `state`, in move-index order, up to `limit` moves; a
/// list is not extended past a goal. Visiting lists of one length depth-first in index order visits them in
/// lexicographic order.
private func enumerate(_ graph: GraphRules, state: Int, path: inout [Int], limit: Int, goals: Set<Int>,
                       into result: inout Enumeration) {
    if goals.contains(state) {
        if path.count < limit {
            result.shorter = true
        } else {
            result.atLength += 1
            if result.first == nil { result.first = path }
        }
        return
    }
    if path.count == limit { return }
    for edge in graph.moves(in: state) {
        guard let next: Int = graph.apply(edge, to: state) else { continue }
        path.append(edge)
        enumerate(graph, state: next, path: &path, limit: limit, goals: goals, into: &result)
        path.removeLast()
    }
}

@Suite struct PuzzleShortestPathTests {
    /// Worked by hand. 0 → [1, 2], 1 → [3], 2 → [3], goal {3}. Discovery: 0 (1), 1 by move 0 (2), 2 by move 1 (3);
    /// expanding 1: 3 by move 0 (4), a goal. Two shortest lists reach 3, [0, 0] and [1, 0]; the first in move order,
    /// [0, 0], is found, with 4 states explored. State 2 is never expanded.
    @Test func workedDiamondByHand() throws {
        let graph: GraphRules = plainGraph([[1, 2], [3], [3], []])
        let outcome: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
            graph, from: 0, budget: 100, isGoal: { (node: Int) -> Bool in node == 3 })
        #expect(outcome == .found(moves: [0, 0], target: 3, explored: 4))
        // With budget 3 the fourth discovery would exceed it.
        let tight: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
            graph, from: 0, budget: 3, isGoal: { (node: Int) -> Bool in node == 3 })
        #expect(tight == .unfinished(explored: 3))
    }

    /// Worked by hand. 0 → [1 (refused), 2], 2 → [1, 0], 1 → []; goal {1}. Move 0 from 0 is refused and skipped;
    /// move 1 discovers 2 (2); from 2, move 0 discovers 1 (3), a goal: found([1, 0], 1, 3). Move 1 from 2 (back to
    /// 0) is never looked at.
    @Test func refusedMovesAreSkippedByHand() throws {
        let graph: GraphRules = GraphRules(targets: [[1, 2], [], [1, 0]], refused: [[true, false], [], [false, false]])
        let outcome: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
            graph, from: 0, budget: 100, isGoal: { (node: Int) -> Bool in node == 1 })
        #expect(outcome == .found(moves: [1, 0], target: 1, explored: 3))
    }

    @Test func startGoalIsFoundWithNoMoves() throws {
        let graph: GraphRules = plainGraph([[1], [0]])
        for budget in 1...3 {
            let outcome: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
                graph, from: 1, budget: budget, isGoal: { (node: Int) -> Bool in node == 1 })
            #expect(outcome == .found(moves: [], target: 1, explored: 1))
        }
    }

    @Test func isolatedStartIsExhaustedAtOne() throws {
        let isolated: GraphRules = plainGraph([[], [0]])
        let outcome: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
            isolated, from: 0, budget: 1, isGoal: { (_: Int) -> Bool in false })
        #expect(outcome == .exhausted(explored: 1))
        // Only a self-loop and a refused edge: nothing new is reachable, so even budget 1 is exhausted.
        let closed: GraphRules = GraphRules(targets: [[0, 1], []], refused: [[false, true], []])
        let loop: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
            closed, from: 0, budget: 1, isGoal: { (_: Int) -> Bool in false })
        #expect(loop == .exhausted(explored: 1))
    }

    @Test func budgetOneWithAMoveIsUnfinished() throws {
        let graph: GraphRules = plainGraph([[1], []])
        var calls: Int = 0
        let outcome: ShortestPathOutcome<GraphRules> = try PuzzleShortestPath.search(
            graph, from: 0, budget: 1,
            isGoal: { (node: Int) -> Bool in
                calls += 1
                return node == 1
            })
        #expect(outcome == .unfinished(explored: 1))
        #expect(calls == 1)  // the new state 1 is neither recorded nor tested
    }

    @Test func budgetBelowOneThrowsBeforeAnyWork() {
        let graph: GraphRules = plainGraph([[1], []])
        for budget in [0, -1, -7] {
            var calls: Int = 0
            do {
                _ = try PuzzleShortestPath.search(
                    graph, from: 0, budget: budget,
                    isGoal: { (_: Int) -> Bool in
                        calls += 1
                        return true
                    })
                Issue.record("budget \(budget) did not throw")
            } catch {
                #expect(error == ShortestPathError.budget(budget))
                #expect(error.reasonCode == "vc.shortest.budget")
            }
            #expect(calls == 0)
        }
    }

    /// 200 graphs of 1 … 30 nodes: equal outcomes at an ample budget and at every budget 1 … 8, `isGoal` called
    /// once per discovered state, and every kind of outcome seen.
    @Test func randomGraphsAgreeWithTheLayeredReference() {
        var generator: GraphLCG = GraphLCG(state: 0x5EED_1202_0003)
        var mismatches: Int = 0
        var callMismatches: Int = 0
        var found: Int = 0
        var exhausted: Int = 0
        var unfinished: Int = 0
        for _ in 0..<200 {
            let item: GraphCase = randomCase(&generator, maxNodes: 30)
            var budgets: [Int] = [1_000]
            for budget in 1...8 { budgets.append(budget) }
            for budget in budgets {
                let expected: ShortestPathOutcome<GraphRules> = referenceSearch(
                    item.rules, start: item.start, budget: budget, goals: item.goals)
                var calls: Int = 0
                guard let actual: ShortestPathOutcome<GraphRules> = shared(
                    item.rules, start: item.start, budget: budget, goals: item.goals, calls: &calls) else {
                    mismatches += 1
                    continue
                }
                if actual != expected { mismatches += 1 }
                if calls != exploredCount(actual) || exploredCount(actual) > budget { callMismatches += 1 }
                switch actual {
                case .found: found += 1
                case .exhausted: exhausted += 1
                case .unfinished: unfinished += 1
                }
            }
        }
        #expect(mismatches == 0)
        #expect(callMismatches == 0)
        #expect(found > 0)
        #expect(exhausted > 0)
        #expect(unfinished > 0)
    }

    /// 200 graphs of 1 … 8 nodes: a found list has no shorter goal list, and it is the first in move order among
    /// every list of its length that ends on a goal; an exhausted search has no goal list of up to 7 moves. Ties
    /// (two or more shortest lists) occur.
    @Test func foundListIsFirstInMoveOrderAmongShortestLists() {
        var generator: GraphLCG = GraphLCG(state: 0x5EED_1202_0008)
        var failures: Int = 0
        var ties: Int = 0
        var foundCases: Int = 0
        for _ in 0..<200 {
            let item: GraphCase = randomCase(&generator, maxNodes: 8)
            var calls: Int = 0
            guard let outcome: ShortestPathOutcome<GraphRules> = shared(
                item.rules, start: item.start, budget: 1_000, goals: item.goals, calls: &calls) else {
                failures += 1
                continue
            }
            switch outcome {
            case .found(let moves, let target, _):
                foundCases += 1
                var seen: Enumeration = Enumeration()
                var path: [Int] = []
                enumerate(item.rules, state: item.start, path: &path, limit: moves.count, goals: item.goals,
                          into: &seen)
                if seen.shorter || seen.first != moves { failures += 1 }
                if seen.atLength >= 2 { ties += 1 }
                // The moves, replayed, reach the target.
                var state: Int = item.start
                for move in moves {
                    guard let next: Int = item.rules.apply(move, to: state) else {
                        failures += 1
                        break
                    }
                    state = next
                }
                if state != target || !item.goals.contains(target) { failures += 1 }
            case .exhausted:
                // At most 8 nodes means any reachable goal is within 7 moves.
                var seen: Enumeration = Enumeration()
                var path: [Int] = []
                enumerate(item.rules, state: item.start, path: &path, limit: 7, goals: item.goals, into: &seen)
                if seen.shorter || seen.atLength > 0 { failures += 1 }
            case .unfinished:
                failures += 1  // 8 nodes never exceed a budget of 1,000
            }
        }
        #expect(failures == 0)
        #expect(foundCases > 0)
        #expect(ties > 0)
    }
}
