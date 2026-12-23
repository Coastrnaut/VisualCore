// SurfaceSonataCounterexampleTests — feature R03-G14-01 T-R03G1401-016 (agent D) (User Stories 3 and 5;
// FR-R03G1401-006, -007; SC-R03G1401-007, -008; spec §Certified fixture, §Counterexamples 1–3;
// contracts/surface-sonata-core.md). The certified fixture and the three counterexamples, each checked twice: by the
// kernel (`SurfaceSonataMembrane`, `SurfaceSonataPlay`, `ProductSearch`, `RefutationChecker`) and by a plain descent
// written here over the kernel's heights (`rollSteepest`, its own neighbour loop and ring wrap, never the kernel's
// descent), over every setting of `SonataFixtures.allSettings`.
//
// Assumption (agent B's shared fixtures, written in parallel): `enum SonataFixtures` provides the static levels
// `fxSmall`, `cxTeeter`, `cxClash` and `cxSteep` (`SurfaceSonataLevel`, exactly as spec §Certified fixture and
// §Counterexamples give them, `cxTeeter` with `certifiedImpossible: true`) and `allSettings(_ level:)`, every
// `SonataSetting` of the level (48 per turnable patch, pinned patches at the level's values).
//
// `r03-g14-fx-small`: the start reports `unsettled(teetering: [], outside: [0], colliding: [])`; all 2,304 settings
// are reachable; exactly one solves (patch 0 frequency 4 phase 1, patch 1 frequency 3 phase 2, values [37, 26]);
// solved 1, outside only 410, outside and collision 1,882, teeter 11 (8 with another bead outside, 3 with outside and
// a collision as well; a teetering bead is never also outside or colliding). Fewest steps 4, 12 shortest sequences,
// farthest 18. `ProductSearch`: 2,353 units, 11 dead ends on constraint 0 and 2,292 on 1, the one solution [37, 26].
// Counterexample 1 `r03-g14-cx-teeter`: 42 outside, 6 teeter, none solves; search 49 units (6 on 0, 42 on 1), the
// refutation checks; a commit reports `impossible`; a roll-right tie-break would solve frequency 2 phase 10 (5 steps).
// Counterexample 2 `r03-g14-cx-clash`: none solves; 5 settings put both beads on sample 22 inside both cradles; search
// 49 units (43 on 1, 5 on 2); a judgement ignoring collisions would solve those 5. The nearest of them is frequency 1
// phase 8, 2 steps from the start (phase 10 → 9 → 8); frequency 1 phase 1 is 3 steps away. (Spec §Counterexamples
// and T-R03G1401-016 call frequency 1 phase 1 the nearest; the independent model on 2026-12-22 gives the distances
// 1: 3, 6: 4, 7: 3, 8: 2, 20: 3 by value, so this file pins the model's numbers.)
// Counterexample 3 `r03-g14-cx-steep`: exactly one solution, frequency 4 phase 9 (value 45), 4 steps; search 49 units
// (47 on 1); a first-lower (left-first) rule solves none and rolls the bead to sample 23 there.
// Every number was confirmed by the independent Python model (lead scripts g1401) on 2026-12-22. Explicit types,
// plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

@Suite struct SurfaceSonataCounterexampleTests {
    typealias Membrane = SurfaceSonataMembrane
    typealias Level = SurfaceSonataLevel

    /// A descent rule over a closed profile: where a bead starting at a sample comes to rest, and whether it teeters.
    typealias Roll = (_ heights: [Int], _ start: Int) -> (rest: Int, teeters: Bool)

    // MARK: - Helpers

    /// A dial turn known to be well formed (direction ±1).
    static func turn(_ control: Int, _ direction: Int) -> DialTurn {
        guard let result = DialTurn(control: control, direction: direction) else {
            Issue.record("bad turn \(control) \(direction)")
            return DialTurn(control: control, direction: 1)!
        }
        return result
    }

    /// The sample index wrapped into 0 ..< 24.
    static func wrap(_ sample: Int) -> Int {
        let count: Int = SurfaceSonataLevel.samples
        return ((sample % count) + count) % count
    }

    /// The prefix values 12 · (f − 1) + φ of `setting` in `Membrane.variables` order.
    static func values(_ level: Level, _ setting: SonataSetting) -> [Int] {
        var result: [Int] = []
        for patch in Membrane.variables(level) {
            result.append(12 * (setting.frequencies[patch] - 1) + setting.phases[patch])
        }
        return result
    }

    /// The setting of `values`, recording an issue when the kernel refuses them.
    static func setting(_ level: Level, _ values: [Int]) -> SonataSetting {
        guard let result = Membrane.setting(level, values: values) else {
            Issue.record("setting(values: \(values)) refused")
            return level.startSetting
        }
        return result
    }

    /// The rule of this game, written here: move to the strictly lower neighbour, or to the lower of two lower
    /// neighbours; rest when neither is strictly lower; teeter when both are lower by the same amount.
    static func rollSteepest(_ heights: [Int], _ start: Int) -> (rest: Int, teeters: Bool) {
        var sample: Int = start
        for _ in 0..<heights.count {
            let left: Int = heights[sample] - heights[Self.wrap(sample - 1)]
            let right: Int = heights[sample] - heights[Self.wrap(sample + 1)]
            if left <= 0 && right <= 0 { return (sample, false) }
            if left > 0 && right > 0 && left == right { return (sample, true) }
            sample = left > right ? Self.wrap(sample - 1) : Self.wrap(sample + 1)
        }
        Issue.record("steepest descent from \(start) did not stop")
        return (sample, false)
    }

    /// A rejected rule (counterexample 1): like `rollSteepest`, but an equal drop on both sides rolls right.
    static func rollBreakingTiesRight(_ heights: [Int], _ start: Int) -> (rest: Int, teeters: Bool) {
        var sample: Int = start
        for _ in 0..<heights.count {
            let left: Int = heights[sample] - heights[Self.wrap(sample - 1)]
            let right: Int = heights[sample] - heights[Self.wrap(sample + 1)]
            if left <= 0 && right <= 0 { return (sample, false) }
            sample = left > right ? Self.wrap(sample - 1) : Self.wrap(sample + 1)
        }
        Issue.record("right-tie descent from \(start) did not stop")
        return (sample, false)
    }

    /// A rejected rule (counterexample 3): an equal drop still teeters, but otherwise the bead takes the first lower
    /// neighbour, looking left first, instead of the steeper one.
    static func rollFirstLowerLeft(_ heights: [Int], _ start: Int) -> (rest: Int, teeters: Bool) {
        var sample: Int = start
        for _ in 0..<heights.count {
            let left: Int = heights[sample] - heights[Self.wrap(sample - 1)]
            let right: Int = heights[sample] - heights[Self.wrap(sample + 1)]
            if left <= 0 && right <= 0 { return (sample, false) }
            if left > 0 && right > 0 && left == right { return (sample, true) }
            sample = left > 0 ? Self.wrap(sample - 1) : Self.wrap(sample + 1)
        }
        Issue.record("left-first descent from \(start) did not stop")
        return (sample, false)
    }

    /// Whether bead `bead` resting on `sample` lies in its cradle, from the level's stored cradle fields.
    static func inCradle(_ level: Level, bead: Int, sample: Int) -> Bool {
        Self.wrap(sample - level.cradleStarts[bead]) < level.cradleLengths[bead]
    }

    /// The judgement of `setting` under `roll` over the kernel's heights, as canonical text (`solved` or
    /// `unsettled:<teetering>:<outside>:<colliding>`); with `collisions` false, shared rests are ignored.
    static func ruleText(_ level: Level, _ setting: SonataSetting, roll: Roll, collisions: Bool = true) -> String {
        let heights: [Int] = Membrane.heights(level, setting)
        var rests: [Int] = []
        var teetering: [Int] = []
        var outside: [Int] = []
        for (bead, start) in level.beads.enumerated() {
            let result: (rest: Int, teeters: Bool) = roll(heights, start)
            rests.append(result.rest)
            if result.teeters {
                teetering.append(bead)
            } else if !Self.inCradle(level, bead: bead, sample: result.rest) {
                outside.append(bead)
            }
        }
        var colliding: [Int] = []
        if collisions {
            for bead in 0..<rests.count where !teetering.contains(bead) {
                for other in 0..<rests.count where other != bead && !teetering.contains(other) {
                    if rests[bead] == rests[other] {
                        colliding.append(bead)
                        break
                    }
                }
            }
        }
        if teetering.isEmpty && outside.isEmpty && colliding.isEmpty { return "solved" }
        let lists: [String] = [teetering, outside, colliding].map { (list: [Int]) -> String in
            list.map(String.init).joined(separator: ",")
        }
        return "unsettled:" + lists.joined(separator: ":")
    }

    /// The prefix values of every setting `roll` (with or without collisions) calls solved, ascending.
    static func solvingUnder(_ level: Level, roll: Roll, collisions: Bool = true) -> [[Int]] {
        var result: [[Int]] = []
        for setting in SonataFixtures.allSettings(level) {
            guard Self.ruleText(level, setting, roll: roll, collisions: collisions) == "solved" else { continue }
            result.append(Self.values(level, setting))
        }
        result.sort { (a: [Int], b: [Int]) -> Bool in a.lexicographicallyPrecedes(b) }
        return result
    }

    /// Breadth-first search over `turns` / `turned` from the start: each reachable setting's depth and the number of
    /// shortest turn sequences reaching it.
    static func shortestPaths(_ level: Level) -> (depths: [SonataSetting: Int], paths: [SonataSetting: Int]) {
        let start: SonataSetting = level.startSetting
        var queue: [SonataSetting] = [start]
        var depths: [SonataSetting: Int] = [start: 0]
        var paths: [SonataSetting: Int] = [start: 1]
        var head: Int = 0
        while head < queue.count {
            let state: SonataSetting = queue[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for move in Membrane.turns(level, state) {
                guard let next = Membrane.turned(level, state, move) else {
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

    /// Checks every setting of `level` (`level.settingCount` of them, all reachable): the physical judgement equals
    /// the plain steepest descent written here, the kernel's rolls agree with it bead by bead, `judge` is `impossible`
    /// exactly on a certified level, `setting(values:)` round-trips, and the full-prefix `firstViolation` is nil
    /// exactly on solving settings and otherwise the smallest violated constraint (0 teeter, 1 outside, 2 collision),
    /// confirmed by `violates`. Returns the physical judgements.
    static func judged(_ level: Level) -> [SonataSetting: SonataJudgement] {
        let reachable: [SonataSetting: Int] = Self.shortestPaths(level).depths
        let enumerated: [SonataSetting] = SonataFixtures.allSettings(level)
        #expect(enumerated.count == level.settingCount)
        #expect(reachable.count == enumerated.count)
        var result: [SonataSetting: SonataJudgement] = [:]
        for setting in enumerated {
            let line: String = setting.line
            #expect(reachable[setting] != nil, "unreachable \(line)")
            let physical: SonataJudgement = Membrane.physicalJudge(level, setting)
            let plain: String = Self.ruleText(level, setting, roll: Self.rollSteepest)
            #expect(physical.canonicalText == plain, "\(line)")
            let heights: [Int] = Membrane.heights(level, setting)
            let rolls: [CyclicDescent] = Membrane.rolls(level, setting)
            #expect(rolls.count == level.beads.count, "\(line)")
            for (bead, descent) in rolls.enumerated() where bead < level.beads.count {
                let mine: (rest: Int, teeters: Bool) = Self.rollSteepest(heights, level.beads[bead])
                #expect(descent.rest == mine.rest && descent.teeters == mine.teeters, "\(line) bead \(bead)")
            }
            let judgement: SonataJudgement = Membrane.judge(level, setting)
            #expect(judgement == (level.certifiedImpossible ? SonataJudgement.impossible : physical), "\(line)")
            let values: [Int] = Self.values(level, setting)
            #expect(Membrane.setting(level, values: values) == setting, "\(line)")
            let violation: Int? = Membrane.firstViolation(level, prefix: values)
            var expected: Int? = nil
            if case let .unsettled(teetering, outside, colliding) = physical {
                expected = !teetering.isEmpty ? 0 : (!outside.isEmpty ? 1 : (!colliding.isEmpty ? 2 : nil))
            }
            #expect(violation == expected, "\(line)")
            #expect((violation == nil) == (plain == "solved"), "\(line)")
            if let constraint = violation {
                #expect(Membrane.violates(level, prefix: values, constraint: constraint), "\(line)")
            }
            result[setting] = physical
        }
        return result
    }

    /// How often each canonical text occurs.
    static func tally(_ judgements: [SonataSetting: SonataJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values { result[judgement.canonicalText, default: 0] += 1 }
        return result
    }

    /// How often each kind of outcome occurs: `solved`, or `teeter`, `outside` and `collision` joined by `+` for the
    /// non-empty lists of an `unsettled` judgement.
    static func kinds(_ judgements: [SonataSetting: SonataJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .solved:
                result["solved", default: 0] += 1
            case .unsettled(let teetering, let outside, let colliding):
                var parts: [String] = []
                if !teetering.isEmpty { parts.append("teeter") }
                if !outside.isEmpty { parts.append("outside") }
                if !colliding.isEmpty { parts.append("collision") }
                result[parts.joined(separator: "+"), default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The prefix values of the settings whose physical judgement is `wanted`, ascending.
    static func valuesJudged(_ level: Level, _ judgements: [SonataSetting: SonataJudgement],
                             _ wanted: SonataJudgement) -> [[Int]] {
        var result: [[Int]] = []
        for (setting, judgement) in judgements where judgement == wanted { result.append(Self.values(level, setting)) }
        result.sort { (a: [Int], b: [Int]) -> Bool in a.lexicographicallyPrecedes(b) }
        return result
    }

    /// The search's work, solutions (prefix values) and dead ends per constraint.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
    }

    /// An exhaustive `ProductSearch` with the constraint form, its refutation checked by `RefutationChecker`
    /// against `violates` and the kernel's physical judgement.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        var sizes: [Int] = []
        for _ in Membrane.variables(level) { sizes.append(Membrane.domainSize) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Membrane.firstViolation(level, prefix: prefix) },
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
                Membrane.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let setting = Membrane.setting(level, values: values) else { return false }
                return Membrane.physicalJudge(level, setting) == .solved
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [SurfaceSonataAction]) -> SurfaceSonataPlay {
        var play: SurfaceSonataPlay = SurfaceSonataPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g14-fx-small

    @Test func smallFixtureStartLeavesBeadZeroOutside() throws {
        let level: Level = try SonataFixtures.fxSmall()
        #expect(level.id == "r03-g14-fx-small")
        #expect(Self.values(level, level.startSetting) == [38, 3])
        let start: SonataSetting = level.startSetting
        #expect(Membrane.heights(level, start) == [72, 12, -40, -59, -54, -47, -56, -63, -46, 5, 64, 92, 72, 20,
                                                   -24, -37, -26, -17, -24, -33, -18, 27, 80, 100])
        var paths: [[Int]] = []
        for descent in Membrane.rolls(level, start) { paths.append(descent.path) }
        #expect(paths == [[7], [14, 15], [20, 19]])
        let expected: SonataJudgement = .unsettled(teetering: [], outside: [0], colliding: [])
        #expect(Membrane.judge(level, start) == expected)
        #expect(expected.canonicalText == "unsettled::0:")
        #expect(Self.ruleText(level, start, roll: Self.rollSteepest) == "unsettled::0:")
        let play: SurfaceSonataPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func smallFixtureSolvesAtExactlyOneOfTwentyThreeHundredFourSettings() throws {
        let level: Level = try SonataFixtures.fxSmall()
        #expect(Membrane.variables(level) == [0, 1])
        #expect(Membrane.domainSize == 48)
        #expect(level.settingCount == 2_304)
        let judgements: [SonataSetting: SonataJudgement] = Self.judged(level)
        #expect(judgements.count == 2_304)
        #expect(Self.valuesJudged(level, judgements, .solved) == [[37, 26]])
        #expect(Self.kinds(judgements) == ["solved": 1, "outside": 410, "outside+collision": 1_882,
                                           "teeter+outside": 8, "teeter+outside+collision": 3])
        let solution: SonataSetting = Self.setting(level, [37, 26])
        #expect(solution.frequencies == [4, 3, 2])
        #expect(solution.phases == [1, 2, 1])
        var paths: [[Int]] = []
        for descent in Membrane.rolls(level, solution) { paths.append(descent.path) }
        #expect(paths == [[7, 8], [14, 15, 16], [20, 19]])
        #expect(Membrane.judge(level, solution) == .solved)
    }

    @Test func smallFixtureFewestStepsIsFourWithTwelveShortestSequences() throws {
        let level: Level = try SonataFixtures.fxSmall()
        let search: (depths: [SonataSetting: Int], paths: [SonataSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths.count == 2_304)
        var farthest: Int = 0
        for depth in search.depths.values { farthest = max(farthest, depth) }
        #expect(farthest == 18)
        let solution: SonataSetting = Self.setting(level, [37, 26])
        #expect(search.depths[solution] == 4)
        #expect(search.paths[solution] == 12)
        // The witness: patch 0 phase −1, patch 1 frequency +1 twice, patch 1 phase −1.
        let witness: [DialTurn] = [Self.turn(1, -1), Self.turn(2, 1), Self.turn(2, 1), Self.turn(3, -1)]
        var state: SonataSetting = level.startSetting
        for move in witness {
            guard let next = Membrane.turned(level, state, move) else {
                Issue.record("witness turn refused: \(move)")
                return
            }
            state = next
        }
        #expect(state == solution)
    }

    @Test func smallFixtureProductSearchDoesTwentyThreeHundredFiftyThreeUnits() throws {
        let level: Level = try SonataFixtures.fxSmall()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[37, 26]])
        #expect(result.work == 2_353)
        #expect(result.deadEnds == [0: 11, 1: 2_292])
    }

    // MARK: - Counterexample 1: a bead balanced on a crest (SC-R03G1401-007)

    @Test func teeterRefusesEveryOneOfFortyEightSettings() throws {
        let level: Level = try SonataFixtures.cxTeeter()
        #expect(level.id == "r03-g14-cx-teeter")
        #expect(level.certifiedImpossible)
        #expect(Membrane.variables(level) == [0])
        #expect(level.settingCount == 48)
        let judgements: [SonataSetting: SonataJudgement] = Self.judged(level)
        #expect(judgements.count == 48)
        #expect(Self.valuesJudged(level, judgements, .solved).isEmpty)
        #expect(Self.tally(judgements) == ["unsettled::0:": 42, "unsettled:0::": 6])
        let teetering: SonataJudgement = .unsettled(teetering: [0], outside: [], colliding: [])
        #expect(Self.valuesJudged(level, judgements, teetering) == [[5], [11], [16], [22], [33], [44]])
        let start: SonataSetting = level.startSetting
        #expect(Self.values(level, start) == [26])
        #expect(Membrane.physicalJudge(level, start) == .unsettled(teetering: [], outside: [0], colliding: []))
    }

    @Test func teeterProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try SonataFixtures.cxTeeter()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 49)
        #expect(result.deadEnds == [0: 6, 1: 42])
    }

    @Test func teeterCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try SonataFixtures.cxTeeter()
        #expect(Membrane.judge(level, level.startSetting) == .impossible)
        let play: SurfaceSonataPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .impossible)
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the bead outside its cradle.
        #expect(Membrane.firstViolation(level, prefix: [26]) == 1)
        #expect(Membrane.violates(level, prefix: [26], constraint: 1))
    }

    @Test func teeterRollRightTieBreakWouldSolveOneSettingFiveStepsAway() throws {
        let level: Level = try SonataFixtures.cxTeeter()
        #expect(Self.solvingUnder(level, roll: Self.rollSteepest).isEmpty)
        #expect(Self.solvingUnder(level, roll: Self.rollBreakingTiesRight) == [[22]])
        let crest: SonataSetting = Self.setting(level, [22])
        #expect(crest.frequencies[0] == 2 && crest.phases[0] == 10)
        let heights: [Int] = Membrane.heights(level, crest)
        #expect(Array(heights[1...3]) == [100, 128, 100])
        let rolls: [CyclicDescent] = Membrane.rolls(level, crest)
        #expect(rolls.count == 1 && rolls[0].path == [2] && rolls[0].teeters)
        #expect(Membrane.physicalJudge(level, crest) == .unsettled(teetering: [0], outside: [], colliding: []))
        let right: (rest: Int, teeters: Bool) = Self.rollBreakingTiesRight(heights, 2)
        #expect(right.rest == 7 && !right.teeters)
        #expect(Self.shortestPaths(level).depths[crest] == 5)
    }

    // MARK: - Counterexample 2: two beads in one dip

    @Test func clashCollidesInsideBothCradlesAndNeverSolves() throws {
        let level: Level = try SonataFixtures.cxClash()
        #expect(level.id == "r03-g14-cx-clash")
        #expect(level.settingCount == 48)
        let judgements: [SonataSetting: SonataJudgement] = Self.judged(level)
        #expect(judgements.count == 48)
        #expect(Self.valuesJudged(level, judgements, .solved).isEmpty)
        #expect(Self.tally(judgements) == ["unsettled::0,1:": 34, "unsettled:::0,1": 5, "unsettled::0,1:0,1": 5,
                                           "unsettled::1:": 2, "unsettled::1:0,1": 1, "unsettled::0:0,1": 1])
        let clash: SonataJudgement = .unsettled(teetering: [], outside: [], colliding: [0, 1])
        let clashing: [[Int]] = Self.valuesJudged(level, judgements, clash)
        #expect(clashing == [[1], [6], [7], [8], [20]])
        for values in clashing {
            let setting: SonataSetting = Self.setting(level, values)
            let rolls: [CyclicDescent] = Membrane.rolls(level, setting)
            #expect(rolls.count == 2 && rolls[0].rest == 22 && rolls[1].rest == 22, "\(values)")
            #expect(level.inCradle(bead: 0, sample: 22) && level.inCradle(bead: 1, sample: 22))
        }
        #expect(Membrane.physicalJudge(level, level.startSetting)
                    == .unsettled(teetering: [], outside: [0, 1], colliding: [0, 1]))
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 49)
        #expect(result.deadEnds == [1: 43, 2: 5])
    }

    @Test func clashIgnoringCollisionsWouldSolveFiveSettings() throws {
        let level: Level = try SonataFixtures.cxClash()
        #expect(Self.solvingUnder(level, roll: Self.rollSteepest).isEmpty)
        let ignoring: [[Int]] = Self.solvingUnder(level, roll: Self.rollSteepest, collisions: false)
        #expect(ignoring == [[1], [6], [7], [8], [20]])
        #expect(Self.values(level, level.startSetting) == [10])
        let depths: [SonataSetting: Int] = Self.shortestPaths(level).depths
        var distances: [Int: Int] = [:]
        for values in ignoring { distances[values[0]] = depths[Self.setting(level, values)] ?? -1 }
        // Frequency 1 phase 1 is 3 steps away; the nearest is frequency 1 phase 8, 2 steps (see the header).
        #expect(distances == [1: 3, 6: 4, 7: 3, 8: 2, 20: 3])
        let phaseOne: SonataSetting = Self.setting(level, [1])
        #expect(phaseOne.frequencies[0] == 1 && phaseOne.phases[0] == 1)
        var paths: [[Int]] = []
        for descent in Membrane.rolls(level, phaseOne) { paths.append(descent.path) }
        #expect(paths == [[3, 2, 1, 0, 23, 22], [16, 17, 18, 19, 20, 21, 22]])
    }

    // MARK: - Counterexample 3: the steeper side decides

    @Test func steepSolvesAtExactlyOneSettingFourStepsAway() throws {
        let level: Level = try SonataFixtures.cxSteep()
        #expect(level.id == "r03-g14-cx-steep")
        #expect(!level.certifiedImpossible)
        #expect(level.settingCount == 48)
        let judgements: [SonataSetting: SonataJudgement] = Self.judged(level)
        #expect(judgements.count == 48)
        #expect(Self.tally(judgements) == ["solved": 1, "unsettled::0:": 47])
        #expect(Self.valuesJudged(level, judgements, .solved) == [[45]])
        let solution: SonataSetting = Self.setting(level, [45])
        #expect(solution.frequencies[0] == 4 && solution.phases[0] == 9)
        let heights: [Int] = Membrane.heights(level, solution)
        #expect(Array(heights[1...4]) == [-20, -14, -24, -28])
        let rolls: [CyclicDescent] = Membrane.rolls(level, solution)
        #expect(rolls.count == 1 && rolls[0].path == [2, 3, 4] && !rolls[0].teeters)
        #expect(Self.values(level, level.startSetting) == [37])
        #expect(Self.shortestPaths(level).depths[solution] == 4)
        // Phase 1 → 0 → 11 → 10 → 9, wrapping.
        var state: SonataSetting = level.startSetting
        for _ in 0..<4 {
            guard let next = Membrane.turned(level, state, Self.turn(1, -1)) else {
                Issue.record("phase −1 refused")
                return
            }
            state = next
        }
        #expect(state == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[45]])
        #expect(result.work == 49)
        #expect(result.deadEnds == [1: 47])
    }

    @Test func steepFirstLowerLeftRuleSolvesNone() throws {
        let level: Level = try SonataFixtures.cxSteep()
        #expect(Self.solvingUnder(level, roll: Self.rollSteepest) == [[45]])
        #expect(Self.solvingUnder(level, roll: Self.rollFirstLowerLeft).isEmpty)
        let heights: [Int] = Membrane.heights(level, Self.setting(level, [45]))
        let left: (rest: Int, teeters: Bool) = Self.rollFirstLowerLeft(heights, 2)
        #expect(left.rest == 23 && !left.teeters)
    }
}
