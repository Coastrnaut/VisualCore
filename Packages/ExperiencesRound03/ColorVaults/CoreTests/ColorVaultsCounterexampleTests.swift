// ColorVaultsCounterexampleTests — feature R03-G16-01 T-R03G1601-016 (agent D) (User Stories 3 and 5;
// SC-R03G1601-007, SC-R03G1601-008; spec §Certified fixture, §Counterexamples 1–3; contracts/color-vaults-core.md).
// The certified fixture and the three counterexamples, each checked twice: by the kernel (`ColorVaultsField`,
// `ColorVaultsPlay`, `ProductSearch`, `RefutationChecker`) and by a plain evaluation written here (its own modulo
// 12, its own arc test and its own nesting walk, never `HueStep`, `DriveTree` or the kernel's field), over every
// setting of `VaultFixtures.allSettings`. The judgement variants (no exclusion, no subtree darkness, flat shifts)
// are written here too, as flags of that plain evaluation.
//
// Assumption (agent B's shared fixtures, written in parallel): `enum VaultFixtures` provides `fxSmall()`,
// `cxClash()`, `cxShade()` and `cxNest()` (each `throws(ColorVaultsError) -> ColorVaultsLevel`, exactly as spec
// §Certified fixture and §Counterexamples give them, `cxClash` with `certifiedImpossible: true`), `allSettings(_:)`
// (every `VaultSetting` of the level, 12 per turnable gate, pinned gates at the level's values), `plainWalls(_:)`
// (sorted [lower, higher]) and `plainJudge(_:_:)` (the physical canonical text).
//
// `r03-g16-fx-small`: the start reports `unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])` (hues 9, 6, 2,
// 5, 1, 4, 6; chamber 6 dark; six turns); all 1,728 settings are reachable; exactly one solves (gates 2, 3, 4 = 3,
// 8, 8; hues 9, 6, 0, 2, 10, 1, 3; chamber 5 dark); solved 1, astray only 209, astray and clashes 78, astray and
// leaks 850, all three 590. Fewest steps 5 with 10 shortest sequences, farthest 18, 1,174 settings within the budget
// of 10. `ProductSearch`: 37 units, 33 dead ends on constraint 0. Dropping the exclusion or the subtree darkness
// still solves only [3, 8, 8]; flat shifts solve none.
// Counterexample 1 `r03-g16-cx-clash`: 9 astray only, 1 clash 0–3 (shift 0), astray with 2–3 (shift 6) or 1–3
// (shift 11); none solves; 13 units (11 on 0, 1 on 2); the refutation checks; a commit reports `impossible`;
// without the exclusion shift 0 solves, 1 step away.
// Counterexample 2 `r03-g16-cx-shade`: only shift 2 solves (hues 0, 2, 4, 11, 2; chambers 2 and 4 dark), 5 steps by
// one sequence; 13 units (11 on 0); darkening only the filtered chamber solves none.
// Counterexample 3 `r03-g16-cx-nest`: the start reports `unmatched(astray: [2, 3], leaks: [], clashes: [])` (hues
// 2, 9, 3, 4, 1; chambers 2, 3, 4 dark); only shift 1 solves (hues 2, 9, 10, 11, 1; chamber 4 dark), 5 steps by one
// sequence; 13 units (11 on 0); flat shifts solve none.
// Every number was confirmed by the independent Python model (lead scripts g1601) on 2026-12-22. Explicit types,
// plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsCounterexampleTests {
    typealias Field = ColorVaultsField
    typealias Level = ColorVaultsLevel

    // MARK: - A plain evaluation, written here

    /// Which parts of the rules the plain evaluation applies; `physical` applies all three.
    struct Rules {
        /// Equal-hue lit neighbours fail (the exclusion).
        var exclusion: Bool = true
        /// A dark chamber darkens every chamber nested in it.
        var subtreeDark: Bool = true
        /// A gate shifts its parent's hue; when false it shifts the source hue alone (flat shifts).
        var nested: Bool = true

        /// The rules as written.
        static let physical: Rules = Rules()
    }

    /// `value` reduced into 0 ..< 12.
    static func mod12(_ value: Int) -> Int {
        ((value % 12) + 12) % 12
    }

    /// Every chamber's hue (0 … 11) and light under `rules`.
    static func plainField(_ level: Level, _ setting: VaultSetting,
                           _ rules: Rules = .physical) -> (hues: [Int], lit: [Bool]) {
        let count: Int = level.parents.count
        var hues: [Int] = Array(repeating: 0, count: count)
        var lit: [Bool] = Array(repeating: false, count: count)
        hues[0] = level.source
        lit[0] = true
        for chamber in 1..<count {
            let parent: Int = level.parents[chamber]
            let base: Int = rules.nested ? hues[parent] : level.source
            hues[chamber] = Self.mod12(base + setting.shifts[chamber])
            let offset: Int = Self.mod12(hues[chamber] - level.filterStarts[chamber])
            let absorbed: Bool = offset < level.filterWidths[chamber]
            let inherited: Bool = rules.subtreeDark ? lit[parent] : true
            lit[chamber] = inherited && !absorbed
        }
        return (hues, lit)
    }

    /// The judgement as canonical text (`solved` or `unmatched:<astray>:<leaks>:<clashes>`) under `rules`.
    static func ruleText(_ level: Level, _ setting: VaultSetting, _ rules: Rules = .physical) -> String {
        let field: (hues: [Int], lit: [Bool]) = Self.plainField(level, setting, rules)
        var astray: [String] = []
        var leaks: [String] = []
        var clashes: [String] = []
        for (chamber, target) in level.targets.enumerated() {
            if target >= 0 && target <= 11 {
                let holds: Bool = field.lit[chamber] && field.hues[chamber] == target
                if !holds { astray.append(String(chamber)) }
            } else if target == 12 && field.lit[chamber] {
                leaks.append(String(chamber))
            }
        }
        if rules.exclusion {
            for wall in VaultFixtures.plainWalls(level) {
                let a: Int = wall[0]
                let b: Int = wall[1]
                guard field.lit[a] && field.lit[b] && field.hues[a] == field.hues[b] else { continue }
                clashes.append(String(a) + "-" + String(b))
            }
        }
        if astray.isEmpty && leaks.isEmpty && clashes.isEmpty { return "solved" }
        let astrayText: String = astray.joined(separator: ",")
        let leaksText: String = leaks.joined(separator: ",")
        let clashesText: String = clashes.joined(separator: ",")
        return "unmatched:" + astrayText + ":" + leaksText + ":" + clashesText
    }

    /// The prefix values of every setting the plain evaluation calls solved under `rules`, ascending.
    static func solvingUnder(_ level: Level, _ rules: Rules = .physical) -> [[Int]] {
        var result: [[Int]] = []
        for setting in VaultFixtures.allSettings(level) {
            guard Self.ruleText(level, setting, rules) == "solved" else { continue }
            result.append(Self.values(level, setting))
        }
        result.sort { (a: [Int], b: [Int]) -> Bool in a.lexicographicallyPrecedes(b) }
        return result
    }

    // MARK: - Helpers

    /// The prefix values (the turnable gates' shifts) of `setting` in `Field.variables` order.
    static func values(_ level: Level, _ setting: VaultSetting) -> [Int] {
        var result: [Int] = []
        for gate in Field.variables(level) { result.append(setting.shifts[gate]) }
        return result
    }

    /// The setting of `values`, recording an issue when the kernel refuses them.
    static func setting(_ level: Level, _ values: [Int]) -> VaultSetting {
        guard let result = Field.setting(level, values: values) else {
            Issue.record("setting(values: \(values)) refused")
            return level.startSetting
        }
        return result
    }

    /// The kernel's hues of `setting` as raw values.
    static func kernelHues(_ level: Level, _ setting: VaultSetting) -> [Int] {
        var result: [Int] = []
        for hue in Field.hues(level, setting) { result.append(hue.rawValue) }
        return result
    }

    /// The one listed turn of `state` that turns gate `gate` by `direction`, applied, or nil (an issue is recorded)
    /// when no listed turn does.
    static func step(_ level: Level, _ state: VaultSetting, gate: Int, direction: Int) -> VaultSetting? {
        for move in Field.turns(level, state) where move.control == gate && move.direction == direction {
            if let next = Field.turned(level, state, move) { return next }
        }
        Issue.record("no turn of gate \(gate) by \(direction) from \(state.line)")
        return nil
    }

    /// Applies `count` turns of gate `gate` by `direction` from `state`; nil when one is missing.
    static func steps(_ level: Level, _ state: VaultSetting, gate: Int, direction: Int,
                      count: Int) -> VaultSetting? {
        var current: VaultSetting = state
        for _ in 0..<count {
            guard let next = Self.step(level, current, gate: gate, direction: direction) else { return nil }
            current = next
        }
        return current
    }

    /// Breadth-first search over `turns` / `turned` from the start: each reachable setting's depth and the number of
    /// shortest turn sequences reaching it.
    static func shortestPaths(_ level: Level) -> (depths: [VaultSetting: Int], paths: [VaultSetting: Int]) {
        let start: VaultSetting = level.startSetting
        var queue: [VaultSetting] = [start]
        var depths: [VaultSetting: Int] = [start: 0]
        var paths: [VaultSetting: Int] = [start: 1]
        var head: Int = 0
        while head < queue.count {
            let state: VaultSetting = queue[head]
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
    /// the plain evaluation written here and the shared fixtures' one, the kernel's hues and light equal the plain
    /// ones, `judge` is `impossible` exactly on a certified level, `setting(values:)` round-trips, the full-prefix
    /// `firstViolation` is nil exactly on solving settings and otherwise the smallest violated constraint (0 astray,
    /// 1 leaks, 2 clashes), and `violates` is true exactly for the non-empty lists. Returns the physical judgements.
    static func judged(_ level: Level) -> [VaultSetting: VaultJudgement] {
        let reachable: [VaultSetting: Int] = Self.shortestPaths(level).depths
        let enumerated: [VaultSetting] = VaultFixtures.allSettings(level)
        #expect(enumerated.count == level.settingCount)
        #expect(reachable.count == enumerated.count)
        var result: [VaultSetting: VaultJudgement] = [:]
        for setting in enumerated {
            let line: String = setting.line
            #expect(reachable[setting] != nil, "unreachable \(line)")
            let physical: VaultJudgement = Field.physicalJudge(level, setting)
            let plain: String = Self.ruleText(level, setting)
            #expect(physical.canonicalText == plain, "\(line)")
            #expect(VaultFixtures.plainJudge(level, setting) == plain, "\(line)")
            let field: (hues: [Int], lit: [Bool]) = Self.plainField(level, setting)
            #expect(Self.kernelHues(level, setting) == field.hues, "\(line)")
            #expect(Field.lit(level, setting) == field.lit, "\(line)")
            let judgement: VaultJudgement = Field.judge(level, setting)
            #expect(judgement == (level.certifiedImpossible ? VaultJudgement.impossible : physical), "\(line)")
            let values: [Int] = Self.values(level, setting)
            #expect(Field.setting(level, values: values) == setting, "\(line)")
            let violation: Int? = Field.firstViolation(level, prefix: values)
            var failing: [Bool] = [false, false, false]
            if case let .unmatched(astray, leaks, clashes) = physical {
                failing = [!astray.isEmpty, !leaks.isEmpty, !clashes.isEmpty]
            }
            let expected: Int? = failing.firstIndex(of: true)
            #expect(violation == expected, "\(line)")
            #expect((violation == nil) == (plain == "solved"), "\(line)")
            for constraint in 0..<3 {
                let violates: Bool = Field.violates(level, prefix: values, constraint: constraint)
                #expect(violates == failing[constraint], "\(line) constraint \(constraint)")
            }
            result[setting] = physical
        }
        return result
    }

    /// How often each canonical text occurs.
    static func tally(_ judgements: [VaultSetting: VaultJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values { result[judgement.canonicalText, default: 0] += 1 }
        return result
    }

    /// How often each kind of outcome occurs: `solved`, or `astray`, `leaks` and `clashes` joined by `+` for the
    /// non-empty lists of an `unmatched` judgement.
    static func kinds(_ judgements: [VaultSetting: VaultJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .solved:
                result["solved", default: 0] += 1
            case .unmatched(let astray, let leaks, let clashes):
                var parts: [String] = []
                if !astray.isEmpty { parts.append("astray") }
                if !leaks.isEmpty { parts.append("leaks") }
                if !clashes.isEmpty { parts.append("clashes") }
                result[parts.joined(separator: "+"), default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The prefix values of the settings whose physical judgement is `wanted`, ascending.
    static func valuesJudged(_ level: Level, _ judgements: [VaultSetting: VaultJudgement],
                             _ wanted: VaultJudgement) -> [[Int]] {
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

    /// An exhaustive `ProductSearch` with the constraint form `Field.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement.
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
    static func played(_ level: Level, _ actions: [ColorVaultsAction]) -> ColorVaultsPlay {
        var play: ColorVaultsPlay = ColorVaultsPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g16-fx-small

    @Test func smallFixtureStartLeavesFourChambersAstrayAndLeaksChamberFive() throws {
        let level: Level = try VaultFixtures.fxSmall()
        #expect(level.id == "r03-g16-fx-small")
        #expect(!level.certifiedImpossible)
        let start: VaultSetting = level.startSetting
        #expect(Self.values(level, start) == [5, 11, 8])
        #expect(Self.kernelHues(level, start) == [9, 6, 2, 5, 1, 4, 6])
        #expect(Field.lit(level, start) == [true, true, true, true, true, true, false])
        #expect(Field.turns(level, start).count == 6)
        let expected: VaultJudgement = .unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])
        #expect(Field.judge(level, start) == expected)
        #expect(expected.canonicalText == "unmatched:2,3,4,6:5:")
        #expect(Self.ruleText(level, start) == "unmatched:2,3,4,6:5:")
        let play: ColorVaultsPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:unmatched:2,3,4,6:5:")
    }

    @Test func smallFixtureSolvesAtExactlyOneOfSeventeenTwentyEightSettings() throws {
        let level: Level = try VaultFixtures.fxSmall()
        #expect(Field.variables(level) == [2, 3, 4])
        #expect(level.settingCount == 1_728)
        let judgements: [VaultSetting: VaultJudgement] = Self.judged(level)
        #expect(judgements.count == 1_728)
        #expect(Self.valuesJudged(level, judgements, .solved) == [[3, 8, 8]])
        #expect(Self.kinds(judgements) == ["solved": 1, "astray": 209, "astray+clashes": 78, "astray+leaks": 850,
                                           "astray+leaks+clashes": 590])
        let solution: VaultSetting = Self.setting(level, [3, 8, 8])
        #expect(solution.shifts == [0, 9, 3, 8, 8, 11, 1])
        #expect(Self.kernelHues(level, solution) == [9, 6, 0, 2, 10, 1, 3])
        #expect(Field.lit(level, solution) == [true, true, true, true, true, false, true])
        #expect(Field.judge(level, solution) == .solved)
    }

    @Test func smallFixtureFewestStepsIsFiveWithTenShortestSequences() throws {
        let level: Level = try VaultFixtures.fxSmall()
        #expect(level.budget == 10)
        let search: (depths: [VaultSetting: Int], paths: [VaultSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths.count == 1_728)
        var farthest: Int = 0
        var withinBudget: Int = 0
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            if depth <= level.budget { withinBudget += 1 }
        }
        #expect(farthest == 18)
        #expect(withinBudget == 1_174)
        let solution: VaultSetting = Self.setting(level, [3, 8, 8])
        #expect(search.depths[solution] == 5)
        #expect(search.paths[solution] == 10)
        // The witness: gate 2 down twice (5 → 3), then gate 3 down three times (11 → 8); 10 = C(5, 2) orders.
        guard let half = Self.steps(level, level.startSetting, gate: 2, direction: -1, count: 2) else { return }
        guard let state = Self.steps(level, half, gate: 3, direction: -1, count: 3) else { return }
        #expect(state == solution)
    }

    @Test func smallFixtureProductSearchDoesThirtySevenUnits() throws {
        let level: Level = try VaultFixtures.fxSmall()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[3, 8, 8]])
        #expect(result.work == 37)
        #expect(result.deadEnds == [0: 33])
    }

    @Test func smallFixtureVariantJudgementsKeepOneOrLoseTheSolution() throws {
        let level: Level = try VaultFixtures.fxSmall()
        #expect(Self.solvingUnder(level) == [[3, 8, 8]])
        var noExclusion: Rules = .physical
        noExclusion.exclusion = false
        #expect(Self.solvingUnder(level, noExclusion) == [[3, 8, 8]])
        var noSubtreeDark: Rules = .physical
        noSubtreeDark.subtreeDark = false
        #expect(Self.solvingUnder(level, noSubtreeDark) == [[3, 8, 8]])
        var flat: Rules = .physical
        flat.nested = false
        #expect(Self.solvingUnder(level, flat).isEmpty)
    }

    // MARK: - Counterexample 1: a pool may not echo its parent (SC-R03G1601-007)

    @Test func clashRefusesEveryOneOfTwelveSettings() throws {
        let level: Level = try VaultFixtures.cxClash()
        #expect(level.id == "r03-g16-cx-clash")
        #expect(level.certifiedImpossible)
        #expect(Field.variables(level) == [3])
        #expect(level.settingCount == 12)
        let judgements: [VaultSetting: VaultJudgement] = Self.judged(level)
        #expect(judgements.count == 12)
        #expect(Self.valuesJudged(level, judgements, .solved).isEmpty)
        #expect(Self.tally(judgements) == ["unmatched:3::": 9, "unmatched:::0-3": 1, "unmatched:3::1-3": 1,
                                           "unmatched:3::2-3": 1])
        let echo: VaultJudgement = .unmatched(astray: [], leaks: [], clashes: [[0, 3]])
        #expect(Self.valuesJudged(level, judgements, echo) == [[0]])
        let withOne: VaultJudgement = .unmatched(astray: [3], leaks: [], clashes: [[1, 3]])
        #expect(Self.valuesJudged(level, judgements, withOne) == [[11]])
        let withTwo: VaultJudgement = .unmatched(astray: [3], leaks: [], clashes: [[2, 3]])
        #expect(Self.valuesJudged(level, judgements, withTwo) == [[6]])
        #expect(Self.kernelHues(level, Self.setting(level, [0])) == [4, 3, 10, 4, 11])
        let start: VaultSetting = level.startSetting
        #expect(Self.values(level, start) == [1])
        #expect(Self.kernelHues(level, start) == [4, 3, 10, 5, 0])
        #expect(Field.physicalJudge(level, start) == .unmatched(astray: [3], leaks: [], clashes: []))
    }

    @Test func clashProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try VaultFixtures.cxClash()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 13)
        #expect(result.deadEnds == [0: 11, 2: 1])
    }

    @Test func clashCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try VaultFixtures.cxClash()
        #expect(Field.judge(level, level.startSetting) == .impossible)
        let play: ColorVaultsPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the astray chamber 3.
        #expect(Field.firstViolation(level, prefix: [1]) == 0)
        #expect(Field.violates(level, prefix: [1], constraint: 0))
    }

    @Test func clashWithoutTheExclusionWouldSolveShiftZeroOneStepAway() throws {
        let level: Level = try VaultFixtures.cxClash()
        #expect(Self.solvingUnder(level).isEmpty)
        var noExclusion: Rules = .physical
        noExclusion.exclusion = false
        #expect(Self.solvingUnder(level, noExclusion) == [[0]])
        let echo: VaultSetting = Self.setting(level, [0])
        let search: (depths: [VaultSetting: Int], paths: [VaultSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths[echo] == 1)
        #expect(search.paths[echo] == 1)
        guard let state = Self.step(level, level.startSetting, gate: 3, direction: -1) else { return }
        #expect(state == echo)
    }

    // MARK: - Counterexample 2: an outer filter darkens the whole subtree

    @Test func shadeSolvesAtExactlyOneSettingFiveStepsAwayByOneSequence() throws {
        let level: Level = try VaultFixtures.cxShade()
        #expect(level.id == "r03-g16-cx-shade")
        #expect(!level.certifiedImpossible)
        #expect(Field.variables(level) == [1])
        #expect(level.settingCount == 12)
        let judgements: [VaultSetting: VaultJudgement] = Self.judged(level)
        #expect(judgements.count == 12)
        #expect(Self.tally(judgements) == ["solved": 1, "unmatched:3::": 10, "unmatched:3::0-1": 1])
        #expect(Self.valuesJudged(level, judgements, .solved) == [[2]])
        let solution: VaultSetting = Self.setting(level, [2])
        #expect(Self.kernelHues(level, solution) == [0, 2, 4, 11, 2])
        #expect(Field.lit(level, solution) == [true, true, false, true, false])
        let start: VaultSetting = level.startSetting
        #expect(Self.values(level, start) == [7])
        let search: (depths: [VaultSetting: Int], paths: [VaultSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 5)
        #expect(search.paths[solution] == 1)
        // Gate 1 shift 7 → 6 → 5 → 4 → 3 → 2.
        guard let state = Self.steps(level, start, gate: 1, direction: -1, count: 5) else { return }
        #expect(state == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[2]])
        #expect(result.work == 13)
        #expect(result.deadEnds == [0: 11])
    }

    @Test func shadeDarkeningOnlyTheFilteredChamberSolvesNone() throws {
        let level: Level = try VaultFixtures.cxShade()
        #expect(Self.solvingUnder(level) == [[2]])
        var noSubtreeDark: Rules = .physical
        noSubtreeDark.subtreeDark = false
        #expect(Self.solvingUnder(level, noSubtreeDark).isEmpty)
        // Under that judgement chamber 4 (hue 2, outside its own arc 3 … 4) would be lit and leak.
        let solution: VaultSetting = Self.setting(level, [2])
        #expect(Self.ruleText(level, solution, noSubtreeDark) == "unmatched::4:")
    }

    // MARK: - Counterexample 3: one turn moves the nest

    @Test func nestSolvesAtExactlyOneSettingFiveStepsAwayByOneSequence() throws {
        let level: Level = try VaultFixtures.cxNest()
        #expect(level.id == "r03-g16-cx-nest")
        #expect(!level.certifiedImpossible)
        #expect(Field.variables(level) == [2])
        #expect(level.settingCount == 12)
        let start: VaultSetting = level.startSetting
        #expect(Self.values(level, start) == [6])
        #expect(Self.kernelHues(level, start) == [2, 9, 3, 4, 1])
        #expect(Field.lit(level, start) == [true, true, false, false, false])
        #expect(Field.physicalJudge(level, start) == .unmatched(astray: [2, 3], leaks: [], clashes: []))
        let judgements: [VaultSetting: VaultJudgement] = Self.judged(level)
        #expect(judgements.count == 12)
        #expect(Self.tally(judgements) == ["solved": 1, "unmatched:2,3::": 10, "unmatched:2,3::1-2": 1])
        #expect(Self.valuesJudged(level, judgements, .solved) == [[1]])
        let solution: VaultSetting = Self.setting(level, [1])
        #expect(Self.kernelHues(level, solution) == [2, 9, 10, 11, 1])
        #expect(Field.lit(level, solution) == [true, true, true, true, false])
        let search: (depths: [VaultSetting: Int], paths: [VaultSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 5)
        #expect(search.paths[solution] == 1)
        // Gate 2 shift 6 → 5 → 4 → 3 → 2 → 1.
        guard let state = Self.steps(level, start, gate: 2, direction: -1, count: 5) else { return }
        #expect(state == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[1]])
        #expect(result.work == 13)
        #expect(result.deadEnds == [0: 11])
    }

    @Test func nestFlatShiftsSolveNone() throws {
        let level: Level = try VaultFixtures.cxNest()
        #expect(Self.solvingUnder(level) == [[1]])
        var flat: Rules = .physical
        flat.nested = false
        #expect(Self.solvingUnder(level, flat).isEmpty)
    }
}
