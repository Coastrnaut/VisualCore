// InterferenceOrchardCounterexampleTests — feature R03-G15-01 T-R03G1501-016 (agent D) (User Stories 3 and 5;
// SC-R03G1501-007; spec §Certified fixture, §Counterexamples 1–3; research S3; contracts/interference-orchard-core.md).
// The certified fixture and the three counterexamples, each checked twice: by the kernel (`InterferenceOrchardField`,
// `InterferenceOrchardPlay`, `ProductSearch`, `RefutationChecker`) and by a plain evaluation written here (its own
// cosine literals, its own Manhattan distance and mod 24, never the kernel's sum), over every setting of
// `OrchardFixtures.allSettings`.
//
// Assumption (agent B's shared fixtures, written in parallel): `enum OrchardFixtures` provides `fxSmall()`,
// `cxScorch()`, `cxDelay()` and `cxOff()` (each `throws(InterferenceOrchardError) -> InterferenceOrchardLevel`, exactly
// as spec §Certified fixture and §Counterexamples give them, `cxScorch` with `certifiedImpossible: true`) and
// `allSettings(_ level:)`, every `OrchardSetting` of the level (48 per turnable emitter, pinned emitters at the
// level's values).
//
// `r03-g15-fx-small`: the start reports `unripe(scorched: [0], unlit: [1], woken: [])` (intensities 62, 12, −32, −6;
// seven turns); all 2,304 settings are reachable; exactly one solves (values [27, 30]: emitter 0 power 2 phase 3,
// emitter 1 power 2 phase 6; intensities 40, 24, 0, 20); solved 1, scorched only 466, unlit only 318, woken only 178,
// scorched and unlit 519, scorched and woken 370, unlit and woken 322, all three 130. Fewest steps 4 with 12 shortest
// sequences, farthest 17, 1,152 settings within 8 steps. `ProductSearch`: 1 + 48 + 48² = 2,353 units, dead ends
// 1,485 on constraint 0, 640 on 1, 178 on 2. Ignoring scorching solves 70 settings, ignoring the delay none.
// Counterexample 1 `r03-g15-cx-scorch`: 45 unlit, 3 scorched, none solves; 1 + 48 = 49 units (3 on 0, 45 on 1); the
// refutation checks; a commit reports `impossible`; ignoring scorching solves values 45, 46, 47, the nearest 47 at 1.
// Counterexample 2 `r03-g15-cx-delay`: only value 45 (power 3 phase 9) solves, 5 steps by one sequence, intensities
// 18 and 24; 49 units (4 on 0, 43 on 1); ignoring the delay solves none.
// Counterexample 3 `r03-g15-cx-off`: the start scorches all three spots (40, 64, 42); the 12 settings at power 0
// solve (16, 16, 0), the nearest (value 8) 3 steps away; 49 units (19 on 0, 17 on 1); not unique.
// Every number was confirmed by the independent Python model (lead scripts g1501) on 2026-12-22. Explicit types,
// plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

@Suite struct InterferenceOrchardCounterexampleTests {
    typealias Field = InterferenceOrchardField
    typealias Level = InterferenceOrchardLevel

    // MARK: - A plain evaluation, written here

    /// 16 · cos(π m / 12), rounded half away from zero, m = 0 … 23 (written out, not taken from the kernel).
    static let cosines: [Int] = [16, 15, 14, 11, 8, 4, 0, -4, -8, -11, -14, -15,
                                 -16, -15, -14, -11, -8, -4, 0, 4, 8, 11, 14, 15]

    /// `value` reduced into 0 ..< 24.
    static func mod24(_ value: Int) -> Int {
        ((value % 24) + 24) % 24
    }

    /// The absolute value, written here.
    static func absolute(_ value: Int) -> Int {
        value < 0 ? -value : value
    }

    /// The Manhattan distance between two stored cell pairs.
    static func distance(_ a: [Int], _ b: [Int]) -> Int {
        Self.absolute(a[0] - b[0]) + Self.absolute(a[1] - b[1])
    }

    /// The intensity of every spot; with `delay` false every wave is read at distance 0.
    static func plainIntensities(_ level: Level, _ setting: OrchardSetting, delay: Bool = true) -> [Int] {
        var result: [Int] = []
        for spot in level.spotCells {
            var sum: Int = 0
            for (emitter, cell) in level.emitterCells.enumerated() {
                let travel: Int = delay ? Self.distance(cell, spot) : 0
                let index: Int = Self.mod24(level.waveNumber * travel + 2 * setting.phases[emitter])
                sum += setting.powers[emitter] * Self.cosines[index]
            }
            result.append(sum)
        }
        return result
    }

    /// The judgement as canonical text (`solved` or `unripe:<scorched>:<unlit>:<woken>`); a spot is scorched above the
    /// cap (only when `scorch`), else a growth spot below the threshold is unlit and a dormant one at or
    /// above it woken.
    static func ruleText(_ level: Level, _ setting: OrchardSetting, scorch: Bool = true,
                         delay: Bool = true) -> String {
        let intensities: [Int] = Self.plainIntensities(level, setting, delay: delay)
        var scorched: [Int] = []
        var unlit: [Int] = []
        var woken: [Int] = []
        for (spot, intensity) in intensities.enumerated() {
            if scorch && intensity > level.scorchCap {
                scorched.append(spot)
            } else if level.growth[spot] && intensity < level.lightThreshold {
                unlit.append(spot)
            } else if !level.growth[spot] && intensity >= level.lightThreshold {
                woken.append(spot)
            }
        }
        if scorched.isEmpty && unlit.isEmpty && woken.isEmpty { return "solved" }
        let lists: [String] = [scorched, unlit, woken].map { (list: [Int]) -> String in
            list.map(String.init).joined(separator: ",")
        }
        return "unripe:" + lists.joined(separator: ":")
    }

    /// The prefix values of every setting the plain evaluation calls solved, ascending.
    static func solvingUnder(_ level: Level, scorch: Bool = true, delay: Bool = true) -> [[Int]] {
        var result: [[Int]] = []
        for setting in OrchardFixtures.allSettings(level) {
            guard Self.ruleText(level, setting, scorch: scorch, delay: delay) == "solved" else { continue }
            result.append(Self.values(level, setting))
        }
        result.sort { (a: [Int], b: [Int]) -> Bool in a.lexicographicallyPrecedes(b) }
        return result
    }

    // MARK: - Helpers

    /// The prefix values 12 · power + phase of `setting` in `Field.variables` order.
    static func values(_ level: Level, _ setting: OrchardSetting) -> [Int] {
        var result: [Int] = []
        for emitter in Field.variables(level) {
            result.append(12 * setting.powers[emitter] + setting.phases[emitter])
        }
        return result
    }

    /// The setting of `values`, recording an issue when the kernel refuses them.
    static func setting(_ level: Level, _ values: [Int]) -> OrchardSetting {
        guard let result = Field.setting(level, values: values) else {
            Issue.record("setting(values: \(values)) refused")
            return level.startSetting
        }
        return result
    }

    /// The one listed turn of `state` that changes emitter `emitter` by `power` and `phase` (phase wrapping mod 12),
    /// or nil (an issue is recorded) when no listed turn does.
    static func step(_ level: Level, _ state: OrchardSetting, emitter: Int, power: Int = 0,
                     phase: Int = 0) -> OrchardSetting? {
        var powers: [Int] = state.powers
        var phases: [Int] = state.phases
        powers[emitter] += power
        phases[emitter] = ((phases[emitter] + phase) % 12 + 12) % 12
        for move in Field.turns(level, state) {
            guard let next = Field.turned(level, state, move) else { continue }
            if next.powers == powers && next.phases == phases { return next }
        }
        Issue.record("no turn of emitter \(emitter) by power \(power) phase \(phase) from \(state.line)")
        return nil
    }

    /// Breadth-first search over `turns` / `turned` from the start: each reachable setting's depth and the number of
    /// shortest turn sequences reaching it.
    static func shortestPaths(_ level: Level) -> (depths: [OrchardSetting: Int], paths: [OrchardSetting: Int]) {
        let start: OrchardSetting = level.startSetting
        var queue: [OrchardSetting] = [start]
        var depths: [OrchardSetting: Int] = [start: 0]
        var paths: [OrchardSetting: Int] = [start: 1]
        var head: Int = 0
        while head < queue.count {
            let state: OrchardSetting = queue[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for move in Field.turns(level, state) {
                guard let next = Field.turned(level, state, move) else {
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
    /// the plain evaluation written here, the kernel's intensities equal the plain ones, `judge` is `impossible`
    /// exactly on a certified level, `setting(values:)` round-trips, and the full-prefix `firstViolation` is nil
    /// exactly on solving settings and otherwise the smallest violated constraint (0 scorched, 1 unlit, 2 woken),
    /// confirmed by `violates`. Returns the physical judgements.
    static func judged(_ level: Level) -> [OrchardSetting: OrchardJudgement] {
        let reachable: [OrchardSetting: Int] = Self.shortestPaths(level).depths
        let enumerated: [OrchardSetting] = OrchardFixtures.allSettings(level)
        #expect(enumerated.count == level.settingCount)
        #expect(reachable.count == enumerated.count)
        var result: [OrchardSetting: OrchardJudgement] = [:]
        for setting in enumerated {
            let line: String = setting.line
            #expect(reachable[setting] != nil, "unreachable \(line)")
            let physical: OrchardJudgement = Field.physicalJudge(level, setting)
            let plain: String = Self.ruleText(level, setting)
            #expect(physical.canonicalText == plain, "\(line)")
            #expect(Field.intensities(level, setting) == Self.plainIntensities(level, setting), "\(line)")
            let judgement: OrchardJudgement = Field.judge(level, setting)
            #expect(judgement == (level.certifiedImpossible ? OrchardJudgement.impossible : physical), "\(line)")
            let values: [Int] = Self.values(level, setting)
            #expect(Field.setting(level, values: values) == setting, "\(line)")
            let violation: Int? = Field.firstViolation(level, prefix: values)
            var expected: Int? = nil
            if case let .unripe(scorched, unlit, woken) = physical {
                expected = !scorched.isEmpty ? 0 : (!unlit.isEmpty ? 1 : (!woken.isEmpty ? 2 : nil))
            }
            #expect(violation == expected, "\(line)")
            #expect((violation == nil) == (plain == "solved"), "\(line)")
            if let constraint = violation {
                #expect(Field.violates(level, prefix: values, constraint: constraint), "\(line)")
            }
            result[setting] = physical
        }
        return result
    }

    /// How often each canonical text occurs.
    static func tally(_ judgements: [OrchardSetting: OrchardJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values { result[judgement.canonicalText, default: 0] += 1 }
        return result
    }

    /// How often each kind of outcome occurs: `solved`, or `scorched`, `unlit` and `woken` joined by `+` for the
    /// non-empty lists of an `unripe` judgement.
    static func kinds(_ judgements: [OrchardSetting: OrchardJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .solved:
                result["solved", default: 0] += 1
            case .unripe(let scorched, let unlit, let woken):
                var parts: [String] = []
                if !scorched.isEmpty { parts.append("scorched") }
                if !unlit.isEmpty { parts.append("unlit") }
                if !woken.isEmpty { parts.append("woken") }
                result[parts.joined(separator: "+"), default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The prefix values of the settings whose physical judgement is `wanted`, ascending.
    static func valuesJudged(_ level: Level, _ judgements: [OrchardSetting: OrchardJudgement],
                             _ wanted: OrchardJudgement) -> [[Int]] {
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
        for _ in Field.variables(level) { sizes.append(Field.domainSize) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Field.firstViolation(level, prefix: prefix) },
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
                Field.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let setting = Field.setting(level, values: values) else { return false }
                return Field.physicalJudge(level, setting) == .solved
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [InterferenceOrchardAction]) -> InterferenceOrchardPlay {
        var play: InterferenceOrchardPlay = InterferenceOrchardPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - The cosine literals

    @Test func kernelTableMatchesTheWrittenCosines() {
        #expect(Field.table == Self.cosines)
        #expect(Field.domainSize == 48)
    }

    // MARK: - r03-g15-fx-small

    @Test func smallFixtureStartScorchesSpotZeroAndLeavesSpotOneUnlit() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(level.id == "r03-g15-fx-small")
        let start: OrchardSetting = level.startSetting
        #expect(Self.values(level, start) == [15, 40])
        #expect(Field.intensities(level, start) == [62, 12, -32, -6])
        #expect(Self.plainIntensities(level, start) == [62, 12, -32, -6])
        #expect(Field.turns(level, start).count == 7)
        let expected: OrchardJudgement = .unripe(scorched: [0], unlit: [1], woken: [])
        #expect(Field.judge(level, start) == expected)
        #expect(expected.canonicalText == "unripe:0:1:")
        #expect(Self.ruleText(level, start) == "unripe:0:1:")
        let play: InterferenceOrchardPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func smallFixtureSolvesAtExactlyOneOfTwentyThreeHundredFourSettings() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(Field.variables(level) == [0, 1])
        #expect(level.settingCount == 2_304)
        let judgements: [OrchardSetting: OrchardJudgement] = Self.judged(level)
        #expect(judgements.count == 2_304)
        #expect(Self.valuesJudged(level, judgements, .solved) == [[27, 30]])
        #expect(Self.kinds(judgements) == ["solved": 1, "scorched": 466, "unlit": 318, "woken": 178,
                                           "scorched+unlit": 519, "scorched+woken": 370, "unlit+woken": 322,
                                           "scorched+unlit+woken": 130])
        let solution: OrchardSetting = Self.setting(level, [27, 30])
        #expect(solution.powers == [2, 2, 2])
        #expect(solution.phases == [3, 6, 8])
        #expect(Field.intensities(level, solution) == [40, 24, 0, 20])
        #expect(Field.judge(level, solution) == .solved)
    }

    @Test func smallFixtureFewestStepsIsFourWithTwelveShortestSequences() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        let search: (depths: [OrchardSetting: Int], paths: [OrchardSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths.count == 2_304)
        var farthest: Int = 0
        var withinEight: Int = 0
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            if depth <= 8 { withinEight += 1 }
        }
        #expect(farthest == 17)
        #expect(withinEight == 1_152)
        let solution: OrchardSetting = Self.setting(level, [27, 30])
        #expect(search.depths[solution] == 4)
        #expect(search.paths[solution] == 12)
        // The witness: emitter 0 power +1; emitter 1 power −1, then phase +1 twice.
        var state: OrchardSetting = level.startSetting
        let witness: [(emitter: Int, power: Int, phase: Int)] = [(0, 1, 0), (1, -1, 0), (1, 0, 1), (1, 0, 1)]
        for move in witness {
            guard let next = Self.step(level, state, emitter: move.emitter, power: move.power,
                                       phase: move.phase) else { return }
            state = next
        }
        #expect(state == solution)
    }

    @Test func smallFixtureProductSearchDoesTwentyThreeHundredFiftyThreeUnits() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[27, 30]])
        #expect(result.work == 2_353)
        #expect(result.deadEnds == [0: 1_485, 1: 640, 2: 178])
    }

    @Test func smallFixtureIgnoringScorchingSolvesSeventyAndIgnoringDelayNone() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(Self.solvingUnder(level) == [[27, 30]])
        #expect(Self.solvingUnder(level, scorch: false).count == 70)
        #expect(Self.solvingUnder(level, delay: false).isEmpty)
    }

    // MARK: - Counterexample 1: too much light (SC-R03G1501-007)

    @Test func scorchRefusesEveryOneOfFortyEightSettings() throws {
        let level: Level = try OrchardFixtures.cxScorch()
        #expect(level.id == "r03-g15-cx-scorch")
        #expect(level.certifiedImpossible)
        #expect(Field.variables(level) == [0])
        #expect(level.settingCount == 48)
        let judgements: [OrchardSetting: OrchardJudgement] = Self.judged(level)
        #expect(judgements.count == 48)
        #expect(Self.valuesJudged(level, judgements, .solved).isEmpty)
        // 45 leave a growth spot unlit (42 both, 3 spot 0 alone) and 3 scorch both growth spots.
        #expect(Self.tally(judgements) == ["unripe::0,1:": 42, "unripe::0:": 3, "unripe:0,1::": 3])
        let scorched: OrchardJudgement = .unripe(scorched: [0, 1], unlit: [], woken: [])
        #expect(Self.valuesJudged(level, judgements, scorched) == [[45], [46], [47]])
        let start: OrchardSetting = level.startSetting
        #expect(Self.values(level, start) == [35])
        #expect(Field.intensities(level, start) == [12, 20])
        #expect(Field.physicalJudge(level, start) == .unripe(scorched: [], unlit: [0], woken: []))
    }

    @Test func scorchProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try OrchardFixtures.cxScorch()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 49)
        #expect(result.deadEnds == [0: 3, 1: 45])
    }

    @Test func scorchCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try OrchardFixtures.cxScorch()
        #expect(Field.judge(level, level.startSetting) == .impossible)
        let play: InterferenceOrchardPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .impossible)
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the unlit growth spot.
        #expect(Field.firstViolation(level, prefix: [35]) == 1)
        #expect(Field.violates(level, prefix: [35], constraint: 1))
    }

    @Test func scorchIgnoringScorchingWouldSolveThreeSettingsTheNearestOneStepAway() throws {
        let level: Level = try OrchardFixtures.cxScorch()
        #expect(Self.solvingUnder(level).isEmpty)
        let ignoring: [[Int]] = Self.solvingUnder(level, scorch: false)
        #expect(ignoring == [[45], [46], [47]])
        var intensities: [[Int]] = []
        for values in ignoring { intensities.append(Field.intensities(level, Self.setting(level, values))) }
        #expect(intensities == [[26, 34], [32, 40], [26, 34]])
        let depths: [OrchardSetting: Int] = Self.shortestPaths(level).depths
        var distances: [Int: Int] = [:]
        for values in ignoring { distances[values[0]] = depths[Self.setting(level, values)] ?? -1 }
        #expect(distances == [45: 3, 46: 2, 47: 1])
        let nearest: OrchardSetting = Self.setting(level, [47])
        #expect(nearest.powers[0] == 3 && nearest.phases[0] == 11)
    }

    // MARK: - Counterexample 2: the distance decides

    @Test func delaySolvesAtExactlyOneSettingFiveStepsAwayByOneSequence() throws {
        let level: Level = try OrchardFixtures.cxDelay()
        #expect(level.id == "r03-g15-cx-delay")
        #expect(!level.certifiedImpossible)
        #expect(level.settingCount == 48)
        let judgements: [OrchardSetting: OrchardJudgement] = Self.judged(level)
        #expect(judgements.count == 48)
        #expect(Self.tally(judgements) == ["solved": 1, "unripe::0,1:": 37, "unripe::0:": 6, "unripe:1:0:": 2,
                                           "unripe:1::": 2])
        #expect(Self.valuesJudged(level, judgements, .solved) == [[45]])
        let solution: OrchardSetting = Self.setting(level, [45])
        #expect(solution.powers[0] == 3 && solution.phases[0] == 9)
        #expect(Field.intensities(level, solution) == [18, 24])
        let start: OrchardSetting = level.startSetting
        #expect(Self.values(level, start) == [38])
        #expect(Field.intensities(level, start) == [-72, -42])
        let search: (depths: [OrchardSetting: Int], paths: [OrchardSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 5)
        #expect(search.paths[solution] == 1)
        // Phase 2 → 1 → 0 → 11 → 10 → 9, wrapping.
        var state: OrchardSetting = start
        for _ in 0..<5 {
            guard let next = Self.step(level, state, emitter: 0, phase: -1) else { return }
            state = next
        }
        #expect(state == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[45]])
        #expect(result.work == 49)
        #expect(result.deadEnds == [0: 4, 1: 43])
    }

    @Test func delayIgnoringTheTravelDelaySolvesNone() throws {
        let level: Level = try OrchardFixtures.cxDelay()
        #expect(Self.solvingUnder(level) == [[45]])
        #expect(Self.solvingUnder(level, delay: false).isEmpty)
    }

    // MARK: - Counterexample 3: a silent emitter has 12 phases

    @Test func offSolvesAtTheTwelveSettingsOfPowerZero() throws {
        let level: Level = try OrchardFixtures.cxOff()
        #expect(level.id == "r03-g15-cx-off")
        #expect(!level.certifiedImpossible)
        #expect(level.settingCount == 48)
        let start: OrchardSetting = level.startSetting
        #expect(Self.values(level, start) == [44])
        #expect(Field.intensities(level, start) == [40, 64, 42])
        #expect(Field.physicalJudge(level, start) == .unripe(scorched: [0, 1, 2], unlit: [], woken: []))
        let judgements: [OrchardSetting: OrchardJudgement] = Self.judged(level)
        #expect(judgements.count == 48)
        let solving: [[Int]] = Self.valuesJudged(level, judgements, .solved)
        var powerZero: [[Int]] = []
        for value in 0..<12 { powerZero.append([value]) }
        #expect(solving == powerZero)
        for values in solving {
            #expect(Field.intensities(level, Self.setting(level, values)) == [16, 16, 0], "\(values)")
        }
        let depths: [OrchardSetting: Int] = Self.shortestPaths(level).depths
        var distances: [Int] = []
        for values in solving { distances.append(depths[Self.setting(level, values)] ?? -1) }
        #expect(distances == [7, 8, 9, 8, 7, 6, 5, 4, 3, 4, 5, 6])
        let nearest: OrchardSetting = Self.setting(level, [8])
        #expect(nearest.powers[0] == 0 && nearest.phases[0] == 8)
    }

    @Test func offProductSearchFindsTwelveSolutionsSoTheLevelIsNotUnique() throws {
        let level: Level = try OrchardFixtures.cxOff()
        let result: SearchResult = try Self.searchAndVerify(level)
        var powerZero: [[Int]] = []
        for value in 0..<12 { powerZero.append([value]) }
        #expect(result.solutions == powerZero)
        #expect(result.solutions.count > 1)
        #expect(result.work == 49)
        #expect(result.deadEnds == [0: 19, 1: 17])
        #expect(Self.solvingUnder(level) == powerZero)
    }
}
