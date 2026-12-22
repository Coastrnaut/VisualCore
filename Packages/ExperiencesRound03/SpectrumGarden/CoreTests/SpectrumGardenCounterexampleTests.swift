// SpectrumGardenCounterexampleTests — feature R03-G13-01 T-R03G1301-016 (agent D) (User Stories 3 and 5;
// FR-R03G1301-005, -007; SC-R03G1301-007; spec §Certified fixture, §Counterexamples 1–3;
// contracts/spectrum-garden-core.md). The certified fixture and the three counterexamples, each checked twice: by the
// kernel (light, play, puzzle, `ProductSearch`, `RefutationChecker`) and by the plain-integer judgement of the shared
// test fixtures (`GardenFixtures.plainJudge`, its own adjacency loop and `% 12`, never the kernel), over every setting
// of `GardenFixtures.allSettings`.
//
// `r03-g13-fx-small`: 3 × 3, lamps r0c0 r0c2 r1c1 r2c0 r2c2 (hues 10 2 1 7 5, r1c1 and r2c2 pinned), flowers r0c1
// r1c0 r1c2 r2c1 (blooms 1 5 4 3), marked r0c1 r1c2 r2c1, budget 9. The start mixes 0 9 6 3 and reports
// `mismatched(closed: [1, 5], stray: [])`. All 1,728 settings are reachable; exactly one solves (1 0 1 7 5, mixes
// 1 0 4 3); by the number of wrong flowers the others split 30 / 336 / 1,250 / 111 (one / two / three / four). The
// fewest steps are 5, with 10 shortest sequences; the farthest setting is 18 steps away. Variables r0c0, r0c2, r2c0:
// the prefix search does 169 units of work, refutes 154 prefixes on constraint 0 and keeps the one solution [1, 0, 7].
// Counterexample 1 `r03-g13-cx-twins`: none of 144 settings solves (120 close both flowers, 12 only r0c1, 12 only
// r1c0); the exhaustive search does 157 units, 144 dead ends on constraint 0, 0 solutions, and `RefutationChecker`
// accepts it; a commit on the certified level reports `impossible`.
// Counterexample 2 `r03-g13-cx-shadow`: 12 settings `mismatched(closed: [], stray: [2])`, 132 `mismatched(closed:
// [1], stray: [])`; the search does 157 units, 132 dead ends on constraint 0 and 12 on constraint 1, 0 solutions.
// Counterexample 3 `r03-g13-cx-wrap`: the start (7 + 8 = 3) reports `mismatched(closed: [1], stray: [])`; 12 of 144
// settings solve (lamp sum 4 mod 12), two of them one step away (r0c0 +1 and r1c1 +1); the search does 157 units,
// 132 dead ends on constraint 0, and finds the 12 solutions [k, (4 − k) mod 12] in odometer order.
// Every number was confirmed by an independent exact enumeration (agent D's Python model) on 2026-12-22. Explicit
// types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

@Suite struct SpectrumGardenCounterexampleTests {
    typealias Light = SpectrumGardenLight
    typealias Puzzle = SpectrumGardenPuzzle
    typealias Level = SpectrumGardenLevel

    /// A dial turn known to be well formed (direction ±1).
    static func turn(_ control: Int, _ direction: Int) -> DialTurn {
        guard let result = DialTurn(control: control, direction: direction) else {
            Issue.record("bad turn \(control) \(direction)")
            return DialTurn(control: control, direction: 1)!
        }
        return result
    }

    /// The prefix values (hues) of `setting` in `Light.variables` order (-1 for a bed that is not a lamp).
    static func values(_ level: Level, _ setting: GardenSetting) -> [Int] {
        var result: [Int] = []
        for bed in Light.variables(level) {
            guard let index = level.lamps.firstIndex(of: bed) else {
                result.append(-1)
                continue
            }
            result.append(setting.hues[index])
        }
        return result
    }

    /// Breadth-first search over `Puzzle.moves` from the start: each reachable setting's depth and the number of
    /// shortest turn sequences reaching it.
    static func shortestPaths(_ level: Level) -> (depths: [GardenSetting: Int], paths: [GardenSetting: Int]) {
        let puzzle: Puzzle = Puzzle(level: level)
        var queue: [GardenSetting] = [puzzle.start]
        var depths: [GardenSetting: Int] = [puzzle.start: 0]
        var paths: [GardenSetting: Int] = [puzzle.start: 1]
        var head: Int = 0
        while head < queue.count {
            let state: GardenSetting = queue[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("listed turn refused: \(move)")
                    continue
                }
                if let known = depths[next] {
                    if known == depth + 1 { paths[next, default: 0] += count }
                } else {
                    depths[next] = depth + 1
                    paths[next] = count
                    queue.append(next)
                }
            }
        }
        return (depths, paths)
    }

    /// Checks every setting of `level` (the plain enumeration, of `level.settingCount`, all reachable) against the
    /// plain judgement: the physical judgement's text, `judge` (`impossible` on a certified level),
    /// `setting(values:)`, the full-prefix `firstViolation` (nil exactly on solving settings) and `violates`; returns
    /// the judgements.
    static func judged(_ level: Level) -> [GardenSetting: GardenJudgement] {
        let reachable: [GardenSetting: Int] = Self.shortestPaths(level).depths
        let enumerated: [GardenSetting] = GardenFixtures.allSettings(level)
        #expect(enumerated.count == level.settingCount)
        #expect(reachable.count == enumerated.count)
        var result: [GardenSetting: GardenJudgement] = [:]
        for setting in enumerated {
            let line: String = setting.line
            #expect(reachable[setting] != nil, "unreachable \(line)")
            let physical: GardenJudgement = Light.physicalJudge(level, setting)
            let plain: String = GardenFixtures.plainJudge(level, setting.hues)
            #expect(physical.canonicalText == plain, "\(line)")
            let judgement: GardenJudgement = Light.judge(level, setting)
            #expect(judgement == (level.certifiedImpossible ? GardenJudgement.impossible : physical), "\(line)")
            let values: [Int] = Self.values(level, setting)
            #expect(Light.setting(level, values: values) == setting, "\(line)")
            let violation: Int? = Light.firstViolation(level, prefix: values)
            #expect((violation == nil) == (plain == "solved"), "\(line)")
            if let constraint = violation {
                #expect(Light.violates(level, prefix: values, constraint: constraint), "\(line)")
            }
            result[setting] = physical
        }
        return result
    }

    /// How often each canonical text occurs.
    static func tally(_ judgements: [GardenSetting: GardenJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values { result[judgement.canonicalText, default: 0] += 1 }
        return result
    }

    /// How often each number of wrong flowers (closed plus stray; 0 when solved) occurs.
    static func wrongFlowers(_ judgements: [GardenSetting: GardenJudgement]) -> [Int: Int] {
        var result: [Int: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .solved: result[0, default: 0] += 1
            case .mismatched(let closed, let stray): result[closed.count + stray.count, default: 0] += 1
            case .impossible: Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The solving settings, sorted by their line.
    static func solving(_ judgements: [GardenSetting: GardenJudgement]) -> [GardenSetting] {
        var result: [GardenSetting] = []
        for (setting, judgement) in judgements where judgement == .solved { result.append(setting) }
        result.sort { (a: GardenSetting, b: GardenSetting) -> Bool in a.line < b.line }
        return result
    }

    /// The search's work, solutions (prefix values) and dead ends per constraint.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
    }

    /// An exhaustive `ProductSearch` with the prefix judgement, its refutation checked by `RefutationChecker`
    /// against `violates` and the kernel's physical judgement.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        var sizes: [Int] = []
        for _ in Light.variables(level) { sizes.append(Light.domainSize) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Light.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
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
                Light.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (setting: [Int]) -> Bool in
                guard let garden = Light.setting(level, values: setting) else { return false }
                return Light.physicalJudge(level, garden) == .solved
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [SpectrumGardenAction]) -> SpectrumGardenPlay {
        var play: SpectrumGardenPlay = SpectrumGardenPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g13-fx-small

    @Test func smallFixtureStartClosesTwoMarkedFlowers() throws {
        let level: Level = try GardenFixtures.fxSmall()
        #expect(level.id == "r03-g13-fx-small")
        #expect(level.startSetting == GardenSetting(hues: [10, 2, 1, 7, 5]))
        var mixes: [Int] = []
        for flower in level.flowers { mixes.append(Light.mix(level, level.startSetting, flower: flower) ?? -1) }
        #expect(mixes == [0, 9, 6, 3])
        let expected: GardenJudgement = .mismatched(closed: [1, 5], stray: [])
        #expect(Light.judge(level, level.startSetting) == expected)
        #expect(expected.canonicalText == "mismatched:1,5:")
        #expect(GardenFixtures.plainJudge(level, level.startSetting.hues) == "mismatched:1,5:")
        let play: SpectrumGardenPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func smallFixtureSolvesAtExactlyOneOfSeventeenHundredTwentyEightSettings() throws {
        let level: Level = try GardenFixtures.fxSmall()
        #expect(Light.variables(level) == [0, 2, 6])
        #expect(Light.domainSize == 12)
        #expect(level.settingCount == 1_728)
        let judgements: [GardenSetting: GardenJudgement] = Self.judged(level)
        #expect(judgements.count == 1_728)
        #expect(Self.solving(judgements) == [GardenFixtures.fxSolution])
        #expect(Self.wrongFlowers(judgements) == [0: 1, 1: 30, 2: 336, 3: 1_250, 4: 111])
        var mixes: [Int] = []
        for flower in level.flowers {
            mixes.append(Light.mix(level, GardenFixtures.fxSolution, flower: flower) ?? -1)
            #expect(Light.mix(level, GardenFixtures.fxSolution, flower: flower)
                        == GardenFixtures.plainMix(level, GardenFixtures.fxSolution.hues, flower: flower))
        }
        #expect(mixes == [1, 0, 4, 3])
        #expect(Light.judge(level, GardenFixtures.fxSolution) == .solved)
    }

    @Test func smallFixtureFewestStepsIsFiveWithTenShortestSequences() throws {
        let level: Level = try GardenFixtures.fxSmall()
        let search: (depths: [GardenSetting: Int], paths: [GardenSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths.count == 1_728)
        var farthest: Int = 0
        for depth in search.depths.values { farthest = max(farthest, depth) }
        #expect(farthest == 18)
        #expect(search.depths[GardenFixtures.fxSolution] == 5)
        #expect(search.paths[GardenFixtures.fxSolution] == 10)
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.moves(in: puzzle.start) == Light.turns(level))
        #expect(puzzle.moves(in: puzzle.start) == [Self.turn(0, 1), Self.turn(0, -1), Self.turn(2, 1),
                                                   Self.turn(2, -1), Self.turn(6, 1), Self.turn(6, -1)])
        // One of the 10 shortest sequences is the witness: r0c0 +1 three times, then r0c2 −1 twice.
        var state: GardenSetting = puzzle.start
        for move in GardenFixtures.fxWitness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness turn refused: \(move)")
                return
            }
            #expect(Light.turned(level, state, move) == next)
            state = next
        }
        #expect(GardenFixtures.fxWitness.count == 5)
        #expect(state == GardenFixtures.fxSolution)
        #expect(puzzle.isSolved(state))
    }

    @Test func smallFixtureProductSearchDoesOneHundredSixtyNineUnits() throws {
        let level: Level = try GardenFixtures.fxSmall()
        let result: SearchResult = try Self.searchAndVerify(level)
        // r0c0 1, r0c2 0, r2c0 7 (the pinned r1c1 1 and r2c2 5 are no variables).
        #expect(result.solutions == [[1, 0, 7]])
        #expect(Self.values(level, GardenFixtures.fxSolution) == [1, 0, 7])
        #expect(Light.setting(level, values: [1, 0, 7]) == GardenFixtures.fxSolution)
        #expect(result.work == 169)
        #expect(result.deadEnds == [0: 154])
    }

    // MARK: - Counterexample 1: twin flowers that ask for different light (SC-R03G1301-007)

    @Test func twinsRefuseEveryOneOfOneHundredFortyFourSettings() throws {
        let level: Level = try GardenFixtures.cxTwins()
        #expect(level.id == "r03-g13-cx-twins")
        #expect(level.certifiedImpossible)
        #expect(Light.variables(level) == [0, 3])
        #expect(level.settingCount == 144)
        let judgements: [GardenSetting: GardenJudgement] = Self.judged(level)
        #expect(judgements.count == 144)
        #expect(Self.solving(judgements).isEmpty)
        #expect(Self.tally(judgements) == ["mismatched:1,2:": 120, "mismatched:1:": 12, "mismatched:2:": 12])
        #expect(Light.physicalJudge(level, level.startSetting) == .mismatched(closed: [1, 2], stray: []))
    }

    @Test func twinsProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try GardenFixtures.cxTwins()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 157)
        #expect(result.deadEnds == [0: 144])
    }

    @Test func twinsCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try GardenFixtures.cxTwins()
        #expect(Light.judge(level, level.startSetting) == .impossible)
        let play: SpectrumGardenPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .impossible)
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on a closed marked flower.
        let values: [Int] = Self.values(level, level.startSetting)
        #expect(values == [3, 8])
        #expect(Light.firstViolation(level, prefix: values) == 0)
        #expect(Light.violates(level, prefix: values, constraint: 0))
    }

    // MARK: - Counterexample 2: the pattern the light cannot separate

    @Test func shadowStrayBloomsWheneverTheMarkedFlowerOpens() throws {
        let level: Level = try GardenFixtures.cxShadow()
        #expect(level.id == "r03-g13-cx-shadow")
        #expect(level.settingCount == 144)
        let judgements: [GardenSetting: GardenJudgement] = Self.judged(level)
        #expect(judgements.count == 144)
        #expect(Self.solving(judgements).isEmpty)
        #expect(Self.tally(judgements) == ["mismatched::2": 12, "mismatched:1:": 132])
        var strays: Int = 0
        for judgement in judgements.values where judgement == .mismatched(closed: [], stray: [2]) { strays += 1 }
        #expect(strays == 12)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 157)
        #expect(result.deadEnds == [0: 132, 1: 12])
    }

    // MARK: - Counterexample 3: the mix wraps, and one flower is not a unique puzzle

    @Test func wrapStartIsClosedAndOneStepOnR1c1Solves() throws {
        let level: Level = try GardenFixtures.cxWrap()
        #expect(level.id == "r03-g13-cx-wrap")
        #expect(!level.certifiedImpossible)
        #expect(Light.mix(level, level.startSetting, flower: 1) == 3)
        #expect(Light.judge(level, level.startSetting) == .mismatched(closed: [1], stray: []))
        #expect(GardenFixtures.plainJudge(level, level.startSetting.hues) == "mismatched:1:")
        guard let stepped = Light.turned(level, level.startSetting, Self.turn(3, 1)) else {
            Issue.record("r1c1 +1 refused")
            return
        }
        // 7 + 9 = 16, and 16 mod 12 = 4, the bloom hue.
        #expect(stepped == GardenSetting(hues: [7, 9]))
        #expect(Light.mix(level, stepped, flower: 1) == 4)
        #expect(Light.judge(level, stepped) == .solved)
        let play: SpectrumGardenPlay = Self.played(level, [.turn(lamp: "r1c1", direction: 1, tick: 1),
                                                           .commit(tick: 2)])
        #expect(play.moves == 1)
        #expect(play.outcome == .solved)
    }

    @Test func wrapTwelveOfOneHundredFortyFourSettingsSolve() throws {
        let level: Level = try GardenFixtures.cxWrap()
        let judgements: [GardenSetting: GardenJudgement] = Self.judged(level)
        #expect(judgements.count == 144)
        #expect(Self.tally(judgements) == ["solved": 12, "mismatched:1:": 132])
        let search: (depths: [GardenSetting: Int], paths: [GardenSetting: Int]) = Self.shortestPaths(level)
        var oneStep: Int = 0
        for setting in Self.solving(judgements) where search.depths[setting] == 1 { oneStep += 1 }
        #expect(oneStep == 2)
        let result: SearchResult = try Self.searchAndVerify(level)
        var expected: [[Int]] = []
        for first in 0..<12 { expected.append([first, (16 - first) % 12]) }
        #expect(result.solutions == expected)
        #expect(result.work == 157)
        #expect(result.deadEnds == [0: 132])
    }
}
