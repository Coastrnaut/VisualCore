// SnowflakeFoundryOracleTests — feature R03-G24-03 T-R03G2403-035 (agent G) (User Story 3; FR-R03G2403-006;
// SC-R03G2403-002; research D8; contracts/compiler.md §Tests). Oracles over the stored catalog, one case per
// ``ProofRange`` (band indices 0 … 3 whole, 4 at band-order positions 0 … 4, 5 … 9, 10 … 14, 15 … 16, 17 … 19). None
// calls the compiler's counter, its acceptance or the solver.
//
// Two kinds of oracle, kept apart:
//   - Independent of the game's code. `SnowflakeFoundrySolverFixtures.plainCount` grows the ice with the tests' code
//     (`SnowflakeFoundryPlain`: a literal ring, six written-out inequalities, a `Set` of cells). ``PlainFoundry`` is a
//     second rule set made of nothing but the solving rules that the plain growth finds, with its own move list and
//     edit; the shared breadth-first search and `PuzzleValidator.certify` run on it. No growth, lattice, judgement,
//     move or solver code of the game takes part.
//   - On the committed rules. `SnowflakeFoundrySolverFixtures.breadthFirst` and `PuzzleValidator.certify` over
//     `SnowflakeFoundryPuzzle` judge with the committed growth. They prove the shortest length under the rules that a
//     player meets, and give the explored counts that the model predicts.
//
// Seconds and the largest explored count are printed (`PROBE oracle-seconds`, `PROBE oracle-explored-max`), never
// asserted against the model.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

/// The puzzle of one level as the plain growth sees it: a rule is solved when it is in ``solving``, the rules that
/// `SnowflakeFoundryPlain.judgeText` calls "solved"; the moves set one free dial to another value 0 … 2.
struct PlainFoundry: PuzzleRules {
    typealias State = [Int]
    typealias Move = [Int]

    let rulesID: String = "r03-g24-plain-foundry"
    /// The dials that no lock holds, ascending.
    let free: [Int]
    /// The solving rules over the free dials, by plain growth.
    let solving: Set<[Int]>

    /// The plain puzzle of `level`. Cost: one plain growth per rule of the free dials (at most 729).
    init(level: SnowflakeFoundryLevel) {
        var open: [Int] = []
        for dial in 0..<6 where !level.locked.contains(dial) { open.append(dial) }
        var found: Set<[Int]> = []
        for rule in SnowflakeFoundryFixtures.allRules(level)
        where SnowflakeFoundryPlain.judgeText(level, rule.dials) == "solved" {
            found.insert(rule.dials)
        }
        free = open
        solving = found
    }

    /// Every [dial, value] with a free dial and a value other than the current one.
    func moves(in state: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for dial in free {
            for value in 0..<3 where value != state[dial] { result.append([dial, value]) }
        }
        return result
    }

    /// `state` with the move's dial set, or nil for a move that is not listed.
    func apply(_ move: [Int], to state: [Int]) -> [Int]? {
        guard move.count == 2, free.contains(move[0]), (0...2).contains(move[1]), state[move[0]] != move[1] else {
            return nil
        }
        var next: [Int] = state
        next[move[0]] = move[1]
        return next
    }

    /// Whether plain growth solves `state`.
    func isSolved(_ state: [Int]) -> Bool { solving.contains(state) }
}

/// The oracle suite.
@Suite struct SnowflakeFoundryOracleTests {
    typealias Entry = SnowflakeFoundryCurriculumEntry
    typealias Fixtures = SnowflakeFoundrySolverFixtures

    /// The most rules a search may discover: 3⁶.
    static let ruleBound: Int = 729
    /// The most moves a rule offers: six free dials, two other values each.
    static let branching: Int = 12
    /// The model's largest explored count per band (research D6, out.txt), printed only.
    static let modelExplored: [Int] = [9, 24, 124, 231, 687]

    /// The certificate of `solution` from `start` with one promised goal, a shortest length of at least 1 and a longest
    /// of `solution.count`; nil with an issue when the input is refused.
    static func certificate<Rules: PuzzleRules>(_ rules: Rules, start: Rules.State, solution: [Rules.Move],
                                                id: String) -> PuzzleCertificate? {
        do {
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: solution.count,
                                                            maxBranching: branching, nodeBudget: ruleBound)
            let level: PuzzleLevel<Rules> = try PuzzleLevel<Rules>(rulesID: rules.rulesID, start: start,
                                                                   solution: solution, uniqueness: .goal,
                                                                   budget: budget)
            return PuzzleValidator.certify(level, rules: rules)
        } catch {
            Issue.record("\(id): the certification input is refused: \(error)")
            return nil
        }
    }

    /// Whether `certificate` is valid with one solved state at the shortest length `moves` within ``ruleBound``.
    static func proves(_ certificate: PuzzleCertificate?, moves: Int) -> Bool {
        guard let certificate else { return false }
        return certificate.verdict == .valid && certificate.solvedStates == 1 && certificate.shortest == moves
            && certificate.explored <= ruleBound
    }

    /// The plain shortest path of `foundry` from `start`: its length and the rule it ends at; nil when there is none.
    static func plainPath(_ foundry: PlainFoundry, from start: [Int]) -> (length: Int, target: [Int])? {
        do {
            let outcome: ShortestPathOutcome<PlainFoundry> = try PuzzleShortestPath.search(
                foundry, from: start, budget: ruleBound, isGoal: { foundry.isSolved($0) })
            if case let .found(moves, target, _) = outcome { return (length: moves.count, target: target) }
        } catch {
            Issue.record("the plain search is refused: \(error)")
        }
        return nil
    }

    /// FR-R03G2403-006, SC-R03G2403-002: for every entry of the range the plain count is 1 and its rule the stored
    /// target; the plain and the committed breadth-first searches reach that target in exactly the stored number of
    /// moves; `PuzzleValidator.certify` finds one solved state at that distance under both rule sets.
    @Test(arguments: SnowflakeFoundryCurriculumTests.proofRanges)
    func plainOraclesAndCertifyAgree(range: ProofRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let band: [Entry] = try SnowflakeFoundryCurriculumTests.storedBand(range.band)
        var exploredMax: Int = 0
        var proven: Int = 0
        for position in range.slots {
            let entry: Entry = band[position]
            let level: SnowflakeFoundryLevel = entry.level
            let id: String = level.id
            let target: [Int] = entry.target.dials
            let count: Int = entry.moves.count
            try #require(count >= 1, "\(id) has no move")
            let foundry: PlainFoundry = PlainFoundry(level: level)
            let plain: Int = Fixtures.plainCount(level)
            #expect(plain == 1, "\(id): plain count \(plain)")
            #expect(foundry.solving == [target], "\(id): plain solving rules \(foundry.solving)")
            // Independent: plain growth, own moves.
            let path: (length: Int, target: [Int])? = Self.plainPath(foundry, from: level.dials)
            #expect(path?.length == count, "\(id): plain depth \(String(describing: path?.length)) moves \(count)")
            #expect(path?.target == target, "\(id): the plain search ends at another rule")
            var edits: [[Int]] = []
            for edit in entry.moves { edits.append([edit.dial, edit.value]) }
            let own: PuzzleCertificate? = Self.certificate(foundry, start: level.dials, solution: edits, id: id)
            #expect(Self.proves(own, moves: count), "\(id): plain certificate \(String(describing: own))")
            // On the committed rules.
            let found: (length: Int, target: SnowflakeFoundryRule, explored: Int)? = Fixtures.breadthFirst(level)
            #expect(found?.length == count, "\(id): depth \(String(describing: found?.length)) moves \(count)")
            #expect(found?.target == entry.target, "\(id): the search ends at another rule")
            let explored: Int = found?.explored ?? Self.ruleBound + 1
            #expect(explored <= Self.ruleBound, "\(id): explored \(explored)")
            exploredMax = max(exploredMax, explored)
            let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: level)
            let certified: PuzzleCertificate? = Self.certificate(puzzle, start: puzzle.start, solution: entry.moves,
                                                                 id: id)
            #expect(Self.proves(certified, moves: count), "\(id): certificate \(String(describing: certified))")
            let plainAgrees: Bool = plain == 1 && foundry.solving == [target] && path?.length == count
                && path?.target == target && Self.proves(own, moves: count)
            let rulesAgree: Bool = found?.length == count && found?.target == entry.target
                && Self.proves(certified, moves: count)
            if plainAgrees && rulesAgree { proven += 1 }
        }
        let elapsed: String = SnowflakeFoundryCurriculumTests.seconds(clock.now - started)
        #expect(proven == range.slots.count, "\(range.testDescription): \(proven) entries proven")
        print("PROBE oracle-explored-max \(exploredMax) model \(Self.modelExplored[range.band]) "
              + "\(range.testDescription)")
        print("PROBE oracle-seconds \(range.testDescription) proof - oracle \(elapsed)")
    }

    /// The plain oracle can say no: on the committed fixture with two solving rules it counts 2 and its certificate is
    /// `notUnique`; on one without a solving rule it finds no path.
    @Test func plainOracleRefusesOtherCounts() throws {
        let twice: SnowflakeFoundryLevel = try SnowflakeFoundryFixtures.plain()
        let foundry: PlainFoundry = PlainFoundry(level: twice)
        #expect(foundry.solving.count == 2)
        var solution: [[Int]] = []
        for step in [[0, 1], [1, 0], [2, 0]] { solution.append(step) }
        let certified: PuzzleCertificate? = Self.certificate(foundry, start: twice.dials,
                                                             solution: solution + [[3, 0], [3, twice.dials[3]]],
                                                             id: twice.id)
        #expect(certified?.verdict == .notUnique, "\(String(describing: certified))")
        #expect(!Self.proves(certified, moves: solution.count))
        let never: SnowflakeFoundryLevel = try SnowflakeFoundryFixtures.cxSymmetry()
        let empty: PlainFoundry = PlainFoundry(level: never)
        #expect(empty.solving.isEmpty)
        #expect(Self.plainPath(empty, from: never.dials) == nil)
    }
}
