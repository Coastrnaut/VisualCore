// GeodeLocksmithCounterexampleTests — feature R03-G25-01 T-R03G2501-015 (agent D) (User Stories 3 and 5;
// SC-R03G2501-007; spec §Counterexamples 1–3; data-model §Fixed levels; contracts/geode-locksmith-core.md
// §Constraint form; analyze amendments A1 and A4). The certified fixture and the three counterexamples, each checked
// twice: by the kernel (`GeodeLocksmithGeode`, `GeodeLocksmithPlay`, `ProductSearch`, `RefutationChecker`) and by the
// independent evaluation of the shared fixtures (`GeodeLocksmithPlain`: a literal normal table, its own turn
// arithmetic, its own inequality, sort and judgement), over every state and every full assignment of the constraint
// form.
//
// `r03-g25-fx-small`: the start `51/1/1` is `missing:2.-1` with 8 moves; 1,080 reachable states, the farthest 12
// edits away, 9 / 40 / 118 / 260 / 457 within 1 … 5 edits (cumulative, the start included); 1,071 missing, 8 excess
// (all `excess:-2.2`) and exactly one solving state `43/2/1`, 4 edits away by 12 shortest sequences; `ProductSearch`
// with the constraint form (domains 6, 5, 6, 6) finds exactly [2, 3, 4, 3].
// Counterexample 1 `r03-g25-cx-mass`: 864 `missing:1.0` and 216 `missing:-1.1`; 0 solutions, the refutation checks
// (SC-R03G2501-007); a commit reports `impossible`; the variant with target `1.0 -2.1 0.1` and start `51/1/1`
// (`missing:1.0`) has exactly one solving state `20/0/1`, 5 edits away by 40 sequences.
// Counterexample 2 `r03-g25-cx-shape`: 972 `missing:2.-2` and 108 `missing:0.2`; ring 2's two placed crystals are
// neighbours under every turn; 0 solutions; the variant with target `2.-2 2.-1 1.0` and start `00/0/0`
// (`missing:2.-2`) has 14 solving states, the nearest 2 edits away (`00/0/2`, `00/2/0`, `00/4/0` by 1 sequence each,
// `00/1/1` by 2).
// Counterexample 3 `r03-g25-cx-cleave`: 960 missing (864 `missing:2.-2`, 96 `missing:-2.2`) and 120 excess (72
// `excess:0.-1`, 44 `excess:1.-1`, 4 `excess:1.0`); the 120 states whose key holds both target cells are exactly the
// excess states, each with offset ≥ 0 and a ring-1 crystal in the key; 0 solutions; the variant with the single
// target `2.-2` and the stored start `01/0/0` (`missing:2.-2`, amendment A1) has 24 solving states, the nearest
// `00/2/-2`, 5 edits away by 30 sequences.
//
// NOTE for the lead (work counts): the `ProductSearch` work, dead ends per constraint and kept entries of each search
// are printed and read from the first host run through `checkPin("search.<level>", …, "RECORD")` (research S4: not
// predicted by the model; compare the two host runs, do not copy blindly).
//
// Every number was produced by the lead's independent Python model (model.py, levels.py, pins.py) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

@Suite struct GeodeLocksmithCounterexampleTests {
    typealias Geode = GeodeLocksmithGeode
    typealias Level = GeodeLocksmithLevel
    typealias Play = GeodeLocksmithPlay
    typealias State = GeodeLocksmithState
    typealias Cell = HexCell
    typealias Judgement = GeodeLocksmithJudgement
    typealias Fixture = GeodeLocksmithFixtures
    typealias Plain = GeodeLocksmithPlain

    /// The ProductSearch work pins ("work <w> dead <constraint:count,…> entries <n>"): "RECORD" until the first host
    /// run; then the lead pins them (file header).
    static let pinnedSearchSmall: String = "work 145 dead 0:111,1:8 entries 120"
    static let pinnedSearchMass: String = "work 121 dead 0:100 entries 100"
    static let pinnedSearchShape: String = "work 121 dead 0:44,1:56 entries 100"
    static let pinnedSearchCleave: String = "work 97 dead 0:20,1:60 entries 80"

    /// The number of states of an R = 2 level whose rings are both free.
    static let stateCount: Int = 1080

    /// The 3-cell target of counterexample 1's variant (row-major).
    static let massVariantTarget: String = "1.0 -2.1 0.1"

    /// The 3-cell target of counterexample 2's variant (row-major).
    static let shapeVariantTarget: String = "2.-2 2.-1 1.0"

    /// The 14 states solving counterexample 2's variant, ascending.
    static let shapeVariantSolutions: [String] = [
        "00/0/2", "00/1/1", "00/1/2", "00/2/0", "00/2/1", "00/2/2", "00/3/-1", "00/3/0", "00/3/1", "00/3/2",
        "00/4/0", "00/4/1", "00/4/2", "00/5/2",
    ]

    /// The single-cell target of counterexample 3's variant.
    static let cleaveVariantTarget: String = "2.-2"

    /// The 24 states solving counterexample 3's variant, ascending.
    static let cleaveVariantSolutions: [String] = [
        "00/2/-2", "00/3/-2", "03/2/-2", "03/3/-2", "10/2/-2", "10/3/-2", "13/2/-2", "13/3/-2", "20/2/-2", "20/3/-2",
        "23/2/-2", "23/3/-2", "30/2/-2", "30/3/-2", "33/2/-2", "33/3/-2", "40/2/-2", "40/3/-2", "43/2/-2", "43/3/-2",
        "50/2/-2", "50/3/-2", "53/2/-2", "53/3/-2",
    ]

    // MARK: - Helpers

    /// The cells of a space-separated `q.r` list, in the given order; an unreadable word is recorded as an issue.
    static func cells(_ text: String) -> [Cell] {
        var result: [Cell] = []
        for word in text.split(separator: " ") {
            let parts: [Substring] = word.split(separator: ".")
            guard parts.count == 2, let q = Int(parts[0]), let r = Int(parts[1]) else {
                Issue.record("unreadable cell \(word)")
                continue
            }
            result.append(Cell(q: q, r: r))
        }
        return result
    }

    /// The constraint-form values of `state`: the normal, the offset index (offset + R), then the free rings' turns
    /// inside out.
    static func values(_ level: Level, _ state: State) -> [Int] {
        var result: [Int] = [state.cutNormal, state.cutOffset + level.rings]
        for ring in level.freeRings where ring >= 0 && ring < state.turns.count { result.append(state.turns[ring]) }
        return result
    }

    /// Whether `judgement` is `solved`.
    static func isSolved(_ judgement: Judgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// The kind of a judgement text: `missing`, `excess`, `solved` or `impossible`.
    static func kind(_ text: String) -> String {
        if let colon = text.firstIndex(of: ":") { return String(text[..<colon]) }
        return text
    }

    /// The constraint a full prefix violates first under the contract: 0 when missing, 1 when excess, nil when
    /// solved.
    static func expectedViolation(_ judgement: Judgement) -> Int? {
        switch judgement {
        case .solved: return nil
        case .missing: return 0
        case .excess: return 1
        case .impossible:
            Issue.record("a physical judgement reported impossible")
            return nil
        }
    }

    /// The plain first violation of a judgement text: 0 for `missing`, 1 for `excess`, nil for `solved`.
    static func plainViolation(_ text: String) -> Int? {
        if text.hasPrefix("missing:") { return 0 }
        if text.hasPrefix("excess:") { return 1 }
        return nil
    }

    /// Breadth-first search over `moves` / `applied` from `start`: the states in visit order, each reachable state's
    /// depth and the number of shortest edit sequences reaching it.
    static func shortestPaths(_ level: Level, from start: State) -> (order: [State], depths: [State: Int],
                                                                     paths: [State: Int]) {
        var order: [State] = [start]
        var depths: [State: Int] = [start: 0]
        var paths: [State: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let state: State = order[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for edit in Geode.moves(level, state) {
                guard let next = Geode.applied(level, state, edit) else {
                    Issue.record("listed edit refused: \(edit)")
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

    /// Checks every state of `level` (the fixtures' `allStates`): the physical judgement's text equals the
    /// independent judgement and the readout's; the readout's placed crystals, key and target equal the independent
    /// ones; `judge` is `impossible` exactly on a certified level; `state(values:)` round-trips; the full-prefix
    /// `firstViolation` follows the contract and `violates` is true exactly for the failing conditions (read from the
    /// independent key). Returns the states with their physical judgements, in `allStates` order.
    static func judged(_ level: Level) -> [(state: State, judgement: Judgement)] {
        var result: [(state: State, judgement: Judgement)] = []
        var differences: Int = 0
        let target: Set<Cell> = Set(level.target)
        #expect(Geode.constraintCount(level) == 2)
        for state in Fixture.allStates(level) {
            let line: String = state.line
            let physical: Judgement = Geode.physicalJudge(level, state)
            let plain: String = Plain.judgeText(level, state)
            let readout: GeodeLocksmithReadout = Geode.readout(level, state)
            if physical.canonicalText != plain || readout.judgement != physical {
                differences += 1
                Issue.record("\(line): \(physical.canonicalText) against \(plain)")
            }
            let plainKey: [Cell] = Plain.key(level, state)
            if readout.key != plainKey || readout.target != level.target || readout.placed.count != level.rings {
                differences += 1
                Issue.record("\(line): key, target or ring count differs from the independent evaluation")
            }
            for ring in 0..<min(readout.placed.count, level.rings) {
                if readout.placed[ring] != Plain.placed(level, state, ring: ring) {
                    differences += 1
                    Issue.record("\(line): ring \(ring) placed crystals differ from the independent evaluation")
                }
            }
            let judgement: Judgement = Geode.judge(level, state)
            let expectedJudgement: Judgement = level.certifiedImpossible ? .impossible : physical
            if judgement != expectedJudgement {
                differences += 1
                Issue.record("\(line): judge \(judgement.canonicalText)")
            }
            let values: [Int] = Self.values(level, state)
            if Geode.state(level, values: values) != state {
                differences += 1
                Issue.record("\(line): state(values:) does not round-trip")
            }
            if Geode.firstViolation(level, prefix: values) != Self.expectedViolation(physical) {
                differences += 1
                Issue.record("\(line): firstViolation differs from the judgement")
            }
            // A full prefix violates every constraint whose condition fails (contract §Constraint form), each read
            // here from the independent key, not only the first one the judgement reports.
            let key: Set<Cell> = Set(plainKey)
            var missing: Bool = false
            for cell in level.target where !key.contains(cell) { missing = true }
            var excess: Bool = false
            for cell in plainKey where !target.contains(cell) { excess = true }
            let conditions: [Bool] = [missing, excess]
            for constraint in 0..<conditions.count {
                let violates: Bool = Geode.violates(level, prefix: values, constraint: constraint)
                if violates != conditions[constraint] {
                    differences += 1
                    Issue.record("\(line): constraint \(constraint) differs")
                }
            }
            result.append((state: state, judgement: physical))
        }
        #expect(differences == 0, "\(level.id)")
        return result
    }

    /// How often each judgement text occurs, by the kernel and, separately, by the independent evaluation; the two
    /// tallies are compared and the kernel's is returned.
    static func tally(_ level: Level, _ judgements: [(state: State, judgement: Judgement)]) -> [String: Int] {
        var kernel: [String: Int] = [:]
        var plain: [String: Int] = [:]
        for entry in judgements {
            kernel[entry.judgement.canonicalText, default: 0] += 1
            plain[Plain.judgeText(level, entry.state), default: 0] += 1
        }
        #expect(kernel == plain, "\(level.id)")
        return kernel
    }

    /// How often each kind of judgement text occurs (`missing`, `excess`, `solved`).
    static func kinds(_ tally: [String: Int]) -> [String: Int] {
        var result: [String: Int] = [:]
        for (text, count) in tally { result[Self.kind(text), default: 0] += count }
        return result
    }

    /// The lines of the states whose physical judgement is solved, ascending.
    static func solvedLines(_ judgements: [(state: State, judgement: Judgement)]) -> [String] {
        var result: [String] = []
        for entry in judgements where Self.isSolved(entry.judgement) { result.append(entry.state.line) }
        result.sort()
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest): the kernel's
    /// `firstViolation` equals the contract's reading of the independent judgement on each; returns the assignments
    /// that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Geode.domainSizes(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var disagreements: Int = 0
        while true {
            let kernel: Int? = Geode.firstViolation(level, prefix: values)
            if let state = Geode.state(level, values: values) {
                let plain: Int? = Self.plainViolation(Plain.judgeText(level, state))
                if kernel != plain {
                    disagreements += 1
                    let kernelText: String = String(describing: kernel)
                    let plainText: String = String(describing: plain)
                    Issue.record("\(values): kernel \(kernelText), independent \(plainText)")
                }
            } else {
                disagreements += 1
                Issue.record("\(values): no state")
            }
            if kernel == nil { result.append(values) }
            var position: Int = sizes.count - 1
            while position >= 0 && values[position] + 1 >= sizes[position] {
                values[position] = 0
                position -= 1
            }
            if position < 0 { break }
            values[position] += 1
        }
        #expect(disagreements == 0, "\(level.id)")
        return result
    }

    /// The search's work, solutions, dead ends per constraint and kept entries.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
        let entries: [RefutationEntry]
    }

    /// An exhaustive `ProductSearch` with the constraint form `Geode.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Geode.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Geode.firstViolation(level, prefix: prefix) },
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
                Geode.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let state = Geode.state(level, values: values) else { return false }
                return Self.isSolved(Geode.physicalJudge(level, state))
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds, entries: refutation.entries)
    }

    /// The pin text of a search: "work <w> dead <constraint:count,…> entries <n>", constraints ascending.
    static func searchText(_ result: SearchResult) -> String {
        var parts: [String] = []
        for constraint in result.deadEnds.keys.sorted() {
            parts.append("\(constraint):\(result.deadEnds[constraint] ?? 0)")
        }
        let dead: String = parts.joined(separator: ",")
        return "work \(result.work) dead \(dead) entries \(result.entries.count)"
    }

    /// The lines of the states a search's solutions name, in search order.
    static func lines(_ level: Level, _ solutions: [[Int]]) -> [String] {
        var result: [String] = []
        for values in solutions { result.append(Geode.state(level, values: values)?.line ?? "?") }
        return result
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [GeodeLocksmithAction]) -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    /// The re-validated copy of `level` with `target` and the start `start` (a model line); nil (with an issue
    /// recorded) when the fixtures refuse it.
    static func variant(_ level: Level, target: String, start: String) -> Level? {
        do {
            return try Fixture.variant(level, target: Self.cells(target), start: Fixture.state(start))
        } catch {
            Issue.record("the variant of \(level.id) with target \(target) was refused: \(error)")
            return nil
        }
    }

    /// The lines of the states of `level` whose kernel physical judgement is solved, ascending; each judgement
    /// compared with the independent one, and the list compared with an exhaustive `ProductSearch`.
    static func solvingLines(_ level: Level) throws -> [String] {
        var result: [String] = []
        let states: [State] = Fixture.allStates(level)
        #expect(states.count == Self.stateCount, "\(level.id)")
        for state in states {
            let physical: Judgement = Geode.physicalJudge(level, state)
            #expect(physical.canonicalText == Plain.judgeText(level, state), "\(state.line)")
            if Self.isSolved(physical) { result.append(state.line) }
        }
        result.sort()
        let search: SearchResult = try Self.searchAndVerify(level)
        #expect(Self.lines(level, search.solutions).sorted() == result, "\(level.id)")
        return result
    }

    /// The depth and shortest-sequence count of the state named `line` from the start of `level`, as "d/n"; "?" when
    /// it is not reached.
    static func distance(_ level: Level, _ line: String) -> String {
        let search: (order: [State], depths: [State: Int], paths: [State: Int]) =
            Self.shortestPaths(level, from: level.startState)
        let target: State = Fixture.state(line)
        guard let depth = search.depths[target], let paths = search.paths[target] else { return "?" }
        return "\(depth)/\(paths)"
    }

    // MARK: - r03-g25-fx-small

    @Test func smallFixtureStartIsMissingWithEightMoves() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.id == "r03-g25-fx-small")
        #expect(!level.certifiedImpossible)
        let start: State = level.startState
        #expect(start.line == "51/1/1")
        #expect(Geode.moves(level, start).count == 8)
        #expect(Geode.judge(level, start) == .missing(Cell(q: 2, r: -1)))
        #expect(Geode.physicalJudge(level, start).canonicalText == "missing:2.-1")
        #expect(Plain.judgeText(level, start) == "missing:2.-1")
        let play: Play = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:missing:2.-1")
        #expect(!play.outcome.hasEnded)
    }

    @Test func smallFixtureSolvesExactlyOneOfOneThousandEightyStates() throws {
        let level: Level = try Fixture.fxSmall()
        let judgements: [(state: State, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.stateCount)
        let tally: [String: Int] = Self.tally(level, judgements)
        let expectedTally: [String: Int] = [
            "missing:2.-1": 972, "missing:-2.0": 48, "missing:-1.0": 40, "missing:-1.1": 11, "excess:-2.2": 8,
            "solved": 1,
        ]
        #expect(tally == expectedTally)
        let expectedKinds: [String: Int] = ["missing": 1071, "excess": 8, "solved": 1]
        #expect(Self.kinds(tally) == expectedKinds)
        #expect(Self.solvedLines(judgements) == ["43/2/1"])
    }

    @Test func smallFixtureFewestEditsIsFourWithTwelveShortestSequences() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        let search: (order: [State], depths: [State: Int], paths: [State: Int]) =
            Self.shortestPaths(level, from: level.startState)
        #expect(search.order.count == Self.stateCount)
        var farthest: Int = 0
        var within: [Int] = Array(repeating: 0, count: 13)
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            for limit in 0..<within.count where depth <= limit { within[limit] += 1 }
        }
        #expect(farthest == 12)
        // Cumulative, the start included: the start plus its 8 moves is 9.
        let expectedWithin: [Int] = [1, 9, 40, 118, 260, 457, 671, 855, 980, 1046, 1072, 1079, 1080]
        #expect(within == expectedWithin)
        let solution: State = State(turns: [4, 3], cutNormal: 2, cutOffset: 1)
        #expect(solution.line == "43/2/1")
        #expect(search.depths[solution] == 4)
        #expect(search.paths[solution] == 12)
        // The witness: g1 −1, g2 +1, g2 +1, cut +1; then commit.
        let play: Play = Self.played(level, [
            .turnRing(ring: "g1", step: -1, tick: 1), .turnRing(ring: "g2", step: 1, tick: 2),
            .turnRing(ring: "g2", step: 1, tick: 3), .turnCut(step: 1, tick: 4), .commit(tick: 5)])
        #expect(play.state.line == "43/2/1")
        #expect(play.edits == 4)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.outcome.hasEnded)
    }

    @Test func smallFixtureProductSearchFindsExactlyTheSolution() throws {
        let level: Level = try Fixture.fxSmall()
        let sizes: [Int] = [6, 5, 6, 6]
        #expect(Geode.domainSizes(level) == sizes)
        #expect(Geode.constraintCount(level) == 2)
        #expect(level.freeRings == [0, 1])
        // Prefixes of length 0 and 1 violate nothing (amendment A4).
        #expect(Geode.firstViolation(level, prefix: []) == nil)
        for normal in 0..<6 { #expect(Geode.firstViolation(level, prefix: [normal]) == nil, "\(normal)") }
        let result: SearchResult = try Self.searchAndVerify(level)
        let expected: [[Int]] = [[2, 3, 4, 3]]
        #expect(result.solutions == expected)
        #expect(Geode.state(level, values: [2, 3, 4, 3])?.line == "43/2/1")
        // Work units and dead ends: read from the first run (not predicted, research S4).
        let text: String = Self.searchText(result)
        print("GeodeLocksmithCounterexampleTests fx-small search: \(text)")
        checkPin("search.fx-small", text, Self.pinnedSearchSmall)
    }

    // MARK: - Counterexample 1: mass (SC-R03G2501-007)

    @Test func massMissesATargetCellInEveryState() throws {
        let level: Level = try Fixture.cxMass()
        #expect(level.id == "r03-g25-cx-mass")
        #expect(level.certifiedImpossible)
        #expect(Geode.domainSizes(level) == [6, 5, 6, 6])
        #expect(level.startState.line == "51/1/1")
        #expect(Geode.moves(level, level.startState).count == 8)
        let judgements: [(state: State, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.stateCount)
        #expect(Self.solvedLines(judgements).isEmpty)
        let expectedTally: [String: Int] = ["missing:1.0": 864, "missing:-1.1": 216]
        #expect(Self.tally(level, judgements) == expectedTally)
    }

    @Test func massProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try Fixture.cxMass()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("GeodeLocksmithCounterexampleTests cx-mass search: \(text)")
        checkPin("search.cx-mass", text, Self.pinnedSearchMass)
    }

    @Test func counterexamplesCommitReportsImpossible() throws {
        let levels: [Level] = [try Fixture.cxMass(), try Fixture.cxShape(), try Fixture.cxCleave()]
        let startLines: [String] = ["51/1/1", "00/0/0", "01/0/0"]
        let startTexts: [String] = ["missing:1.0", "missing:2.-2", "missing:2.-2"]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let start: State = level.startState
            #expect(start.line == startLines[index], "\(level.id)")
            #expect(level.certifiedImpossible, "\(level.id)")
            #expect(Geode.judge(level, start) == .impossible, "\(level.id)")
            #expect(Geode.physicalJudge(level, start).canonicalText == startTexts[index], "\(level.id)")
            #expect(Plain.judgeText(level, start) == startTexts[index], "\(level.id)")
            let play: Play = Self.played(level, [.commit(tick: 1)])
            #expect(play.outcome.canonicalText == "impossible", "\(level.id)")
            #expect(play.outcome.hasEnded, "\(level.id)")
            // `certifiedImpossible` is not a constraint: the start's full prefix fails on its physical judgement.
            let values: [Int] = Self.values(level, start)
            let expected: Int? = Self.expectedViolation(Geode.physicalJudge(level, start))
            #expect(Geode.firstViolation(level, prefix: values) == expected, "\(level.id)")
            // An ended level refuses every further action.
            var ended: Play = play
            let after: Result<Play.Outcome, ActionRejected> = ended.apply(.commit(tick: 2))
            #expect(after == .failure(ActionRejected(reason: .levelEnded)), "\(level.id)")
            #expect(ended == play, "\(level.id)")
        }
    }

    @Test func massVariantSolvesExactlyOneFiveEditsAway() throws {
        let level: Level = try Fixture.cxMass()
        #expect(Self.cells(Self.massVariantTarget).count == 3)
        guard let copy = Self.variant(level, target: Self.massVariantTarget, start: "51/1/1") else { return }
        #expect(!copy.certifiedImpossible)
        #expect(copy.target == Self.cells(Self.massVariantTarget))
        #expect(Geode.physicalJudge(copy, copy.startState).canonicalText == "missing:1.0")
        #expect(try Self.solvingLines(copy) == ["20/0/1"])
        #expect(Self.distance(copy, "20/0/1") == "5/40")
    }

    // MARK: - Counterexample 2: shape

    @Test func shapeKeepsRingTwoCrystalsAdjacent() throws {
        let level: Level = try Fixture.cxShape()
        #expect(level.id == "r03-g25-cx-shape")
        #expect(level.certifiedImpossible)
        #expect(level.startState.line == "00/0/0")
        #expect(Geode.moves(level, level.startState).count == 8)
        let judgements: [(state: State, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.stateCount)
        let expectedTally: [String: Int] = ["missing:2.-2": 972, "missing:0.2": 108]
        let tally: [String: Int] = Self.tally(level, judgements)
        #expect(tally == expectedTally)
        let expectedKinds: [String: Int] = ["missing": 1080]
        #expect(Self.kinds(tally) == expectedKinds)
        // Ring 2 (index 1) places its two crystals on neighbouring cells under every one of the six turns.
        var adjacent: Int = 0
        for turn in 0..<6 {
            let state: State = State(turns: [0, turn], cutNormal: 0, cutOffset: 0)
            let placed: [Cell] = Geode.placed(level, state, ring: 1)
            #expect(placed == Plain.placed(level, state, ring: 1), "turn \(turn)")
            guard placed.count == 2 else {
                Issue.record("turn \(turn): \(placed.count) crystals on ring 2")
                continue
            }
            let first: Cell = placed[0]
            let second: Cell = placed[1]
            let dq: Int = first.q - second.q
            let dr: Int = first.r - second.r
            // Independent adjacency: hex distance 1 written out.
            let apart: Int = max(abs(dq), abs(dr), abs(dq + dr))
            #expect(apart == 1, "turn \(turn)")
            if first.neighbours().contains(second) && first != second { adjacent += 1 }
        }
        #expect(adjacent == 6)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("GeodeLocksmithCounterexampleTests cx-shape search: \(text)")
        checkPin("search.cx-shape", text, Self.pinnedSearchShape)
    }

    @Test func shapeVariantSolvesFourteenTheNearestTwoEditsAway() throws {
        let level: Level = try Fixture.cxShape()
        #expect(Self.cells(Self.shapeVariantTarget).count == 3)
        guard let copy = Self.variant(level, target: Self.shapeVariantTarget, start: "00/0/0") else { return }
        #expect(!copy.certifiedImpossible)
        #expect(Geode.physicalJudge(copy, copy.startState).canonicalText == "missing:2.-2")
        let found: [String] = try Self.solvingLines(copy)
        #expect(found == Self.shapeVariantSolutions)
        // The nearest solving states: 2 edits away; `00/1/1` by 2 sequences, the others by 1.
        let search: (order: [State], depths: [State: Int], paths: [State: Int]) =
            Self.shortestPaths(copy, from: copy.startState)
        var nearest: [String] = []
        var nearestDepth: Int = Int.max
        for line in found {
            guard let depth = search.depths[Fixture.state(line)] else {
                Issue.record("\(line) not reached")
                continue
            }
            if depth < nearestDepth {
                nearestDepth = depth
                nearest = []
            }
            if depth == nearestDepth { nearest.append(line) }
        }
        #expect(nearestDepth == 2)
        #expect(nearest == ["00/0/2", "00/1/1", "00/2/0", "00/4/0"])
        let expectedPaths: [String: Int] = ["00/0/2": 1, "00/1/1": 2, "00/2/0": 1, "00/4/0": 1]
        for (line, count) in expectedPaths {
            #expect(search.paths[Fixture.state(line)] == count, "\(line)")
        }
    }

    // MARK: - Counterexample 3: cleave

    @Test func cleaveHoldsBothTargetCellsOnlyWithARingOneCrystal() throws {
        let level: Level = try Fixture.cxCleave()
        #expect(level.id == "r03-g25-cx-cleave")
        #expect(level.certifiedImpossible)
        #expect(level.startState.line == "01/0/0")
        let judgements: [(state: State, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.stateCount)
        let expectedTally: [String: Int] = [
            "missing:2.-2": 864, "missing:-2.2": 96, "excess:0.-1": 72, "excess:1.-1": 44, "excess:1.0": 4,
        ]
        let tally: [String: Int] = Self.tally(level, judgements)
        #expect(tally == expectedTally)
        let expectedKinds: [String: Int] = ["missing": 960, "excess": 120]
        #expect(Self.kinds(tally) == expectedKinds)
        // The states whose key holds both target cells: 120, each with offset ≥ 0 and a ring-1 crystal (distance 1,
        // written out) in the key; they are exactly the excess states.
        let target: [Cell] = level.target
        #expect(target == Self.cells("2.-2 -2.2"))
        var both: Int = 0
        var bothExcess: Int = 0
        var excessStates: Int = 0
        for entry in judgements {
            let key: [Cell] = Geode.key(level, entry.state)
            #expect(key == Plain.key(level, entry.state), "\(entry.state.line)")
            let isExcess: Bool = entry.judgement.canonicalText.hasPrefix("excess:")
            if isExcess { excessStates += 1 }
            var holdsBoth: Bool = true
            for cell in target where !key.contains(cell) { holdsBoth = false }
            guard holdsBoth else { continue }
            both += 1
            #expect(entry.state.cutOffset >= 0, "\(entry.state.line)")
            var ringOne: Bool = false
            for cell in key where max(abs(cell.q), abs(cell.r), abs(cell.q + cell.r)) == 1 { ringOne = true }
            #expect(ringOne, "\(entry.state.line)")
            if isExcess { bothExcess += 1 }
        }
        #expect(both == 120)
        #expect(bothExcess == 120)
        #expect(excessStates == 120)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("GeodeLocksmithCounterexampleTests cx-cleave search: \(text)")
        checkPin("search.cx-cleave", text, Self.pinnedSearchCleave)
    }

    @Test func cleaveVariantWithOneTargetCellSolvesTwentyFour() throws {
        let level: Level = try Fixture.cxCleave()
        // Amendment A1: the variant keeps the level's stored start `01/0/0`.
        guard let copy = Self.variant(level, target: Self.cleaveVariantTarget, start: "01/0/0") else { return }
        #expect(!copy.certifiedImpossible)
        #expect(copy.target == [Cell(q: 2, r: -2)])
        #expect(copy.startState.line == "01/0/0")
        #expect(Geode.physicalJudge(copy, copy.startState).canonicalText == "missing:2.-2")
        let found: [String] = try Self.solvingLines(copy)
        #expect(found == Self.cleaveVariantSolutions)
        // The nearest is `00/2/-2`, 5 edits away by 30 sequences; every other solving state is farther.
        let search: (order: [State], depths: [State: Int], paths: [State: Int]) =
            Self.shortestPaths(copy, from: copy.startState)
        #expect(search.depths[Fixture.state("00/2/-2")] == 5)
        #expect(search.paths[Fixture.state("00/2/-2")] == 30)
        var nearer: Int = 0
        for line in found where line != "00/2/-2" {
            let depth: Int = search.depths[Fixture.state(line)] ?? 0
            if depth <= 5 {
                nearer += 1
                Issue.record("\(line) is \(depth) edits away")
            }
        }
        #expect(nearer == 0)
    }
}
