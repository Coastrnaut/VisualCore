// AuroraGeodeCounterexampleTests — feature R03-G23-01 T-R03G2301-015 (agent E) (User Stories 3 and 5;
// SC-R03G2301-007; spec §Certified fixture, §Counterexamples 1–3; contracts/aurora-geode-core.md §Constraint form).
// The certified fixture and the three counterexamples, each checked twice: by the kernel (`AuroraGeodeCrystal`,
// `AuroraGeodePlay`, `ProductSearch`, `RefutationChecker`) and by the independent evaluation of the shared fixtures
// (`AuroraGeodeReference`: a literal compass table and its own fractions), over every reachable setting and every full
// assignment of the constraint form.
//
// `r03-g23-fx-small`: the start `3.3/2,3.1/5` is `dark:4.1` with 23 moves; 5,760 reachable settings, the farthest 6
// edits away, 24 / 223 / 1,038 / 2,764 / 4,878 within 1 … 5 edits (cumulative, the start included: Analyze amendment
// A2); 5,736 dark, 22 stray and exactly two solving settings (`3.1/3,2.1/5`, `2.1/5,3.1/3`) 4 edits away by 24 shortest
// sequences each; `ProductSearch` with the constraint form (domains 8, 10, 8, 10) finds exactly those two
// ([3, 1, 5, 0] and [5, 0, 3, 1]).
// Counterexample 1 `r03-g23-cx-opposite`: a band leaves through one facet or a corner, and E and W never meet: all 80
// settings dark (66 `dark:0.1`, 14 `dark:4.1`); 0 solutions, the refutation checks; a commit reports `impossible`;
// the variant with target E 2, N 4, SE 1 and start `2.1/0` (`dark:0.1`) has 4 solving settings (`1.3/0`, `2.3/0`,
// `3.1/1`, `3.3/0`).
// Counterexample 2 `r03-g23-cx-spill`: 77 dark and 3 stray (`2.1/5` `stray:6.2`, `1.2/5` and `2.2/5` `stray:4.0`);
// 0 solutions; the variant with target SW 7, S 4 and start `2.1/0` has exactly one solving setting `2.1/5`, with
// SW 7, W 1 exactly `1.2/5`.
// Counterexample 3 `r03-g23-cx-collide`: all 5,760 reachable settings dark; 0 solutions (constraint 0 refutes the
// only fitting placement, both sources on (2, 1) aimed E and N: assignments [0, 0, 2, 0] and [2, 0, 0, 0] in source
// order); `physicalJudge` of `2.1/0,2.1/2`, built directly, is `solved`.
//
// NOTE for the lead (work counts): the `ProductSearch` work, dead ends per constraint and kept entries of each of the
// four searches are printed and read from the first host run through `checkPin("search-<id>", …, "RECORD")`, never
// predicted (research S4).
//
// Every number was produced by the lead's independent Python model (model.py, levels.py, facts.py, cx.py) on
// 2026-12-23. Explicit types, plain loops; every case runs in well under a second.
//
// ASSUMPTIONS (agent B's fixtures, drafts/FIXTURES_API.md): `AuroraGeodeReference.judgeText(_:_:)` gives the physical
// canonical text, `exits(_:_:)` the exits per source and band, `aurora(_:_:)` the 8 masks, `interior(_:)` the
// row-major interior, `reachable(_:)` the edit distances, `shortestCount(_:to:)` the shortest sequences;
// `AuroraGeodeFixtures.allSettings(_:)` every collision-free setting, `setting(_:)` parses a setting line,
// `variant(_:targets:start:)` a re-validated copy (throws `AuroraGeodeError`).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodeCounterexampleTests {
    typealias Crystal = AuroraGeodeCrystal
    typealias Level = AuroraGeodeLevel
    typealias Play = AuroraGeodePlay
    typealias Fixture = AuroraGeodeFixtures
    typealias Reference = AuroraGeodeReference

    /// The ProductSearch work pins ("work <w> dead <constraint:count,…> entries <n>"): "RECORD" until the first host
    /// run; then the lead pins them (file header).
    static let pinnedSearchSmall: String = "work 793 dead 0:64,1:568,2:78 entries 712"
    static let pinnedSearchOpposite: String = "work 89 dead 1:80 entries 80"
    static let pinnedSearchSpill: String = "work 89 dead 1:77,2:3 entries 80"
    static let pinnedSearchCollide: String = "work 1937 dead 0:168,1:1512,2:59 entries 1739"

    /// The fixture's two solving settings, ascending.
    static let smallSolutions: [String] = ["2.1/5,3.1/3", "3.1/3,2.1/5"]

    /// The fixture's 22 stray settings with their judgements, ascending by line.
    static let smallStrays: [String] = [
        "1.2/6,2.2/3 stray:4.2", "1.2/6,3.1/3 stray:7.2", "1.3/3,2.1/5 stray:4.2", "1.3/3,2.2/5 stray:4.0",
        "2.1/5,1.3/3 stray:4.2", "2.1/5,2.2/3 stray:4.2", "2.1/6,2.2/3 stray:4.2", "2.1/6,3.1/3 stray:6.1",
        "2.2/3,1.2/6 stray:4.2", "2.2/3,2.1/5 stray:4.2", "2.2/3,2.1/6 stray:4.2", "2.2/3,3.1/5 stray:4.2",
        "2.2/3,3.2/5 stray:4.0", "2.2/5,1.3/3 stray:4.0", "2.2/5,3.1/3 stray:4.0", "3.1/3,1.2/6 stray:7.2",
        "3.1/3,2.1/6 stray:6.1", "3.1/3,2.2/5 stray:4.0", "3.1/3,3.2/5 stray:4.0", "3.1/5,2.2/3 stray:4.2",
        "3.2/5,2.2/3 stray:4.0", "3.2/5,3.1/3 stray:4.0",
    ]

    // MARK: - Helpers

    /// The constraint-form values of `setting` in `domainSizes` order: per free source its aim, then the index of its
    /// point in the independent interior (−1 when the point is not interior).
    static func values(_ level: Level, _ setting: AuroraGeodeSetting) -> [Int] {
        let interior: [GridPoint] = Reference.interior(level)
        var result: [Int] = []
        for index in level.freeSources {
            guard index >= 0 && index < setting.sources.count else {
                result.append(0)
                result.append(0)
                continue
            }
            let source: AuroraGeodeSource = setting.sources[index]
            var position: Int = -1
            for (offset, point) in interior.enumerated() where point.x == source.x && point.y == source.y {
                position = offset
            }
            result.append(source.aim)
            result.append(position)
        }
        return result
    }

    /// The setting of a full assignment built directly (never through the kernel, collisions allowed): locked sources
    /// as stored, each free source from its aim and its interior index. Nil for a malformed assignment.
    static func direct(_ level: Level, _ values: [Int]) -> AuroraGeodeSetting? {
        let interior: [GridPoint] = Reference.interior(level)
        let stored: [AuroraGeodeSource] = level.startSetting.sources
        var sources: [AuroraGeodeSource] = []
        var next: Int = 0
        for index in 0..<stored.count {
            if level.locked.contains(index) {
                sources.append(stored[index])
                continue
            }
            guard next + 1 < values.count else { return nil }
            let aim: Int = values[next]
            let position: Int = values[next + 1]
            next += 2
            guard position >= 0 && position < interior.count else { return nil }
            sources.append(AuroraGeodeSource(x: interior[position].x, y: interior[position].y, aim: aim))
        }
        return AuroraGeodeSetting(sources: sources)
    }

    /// Whether two sources of `setting` share a point.
    static func collides(_ setting: AuroraGeodeSetting) -> Bool {
        var points: Set<String> = []
        for source in setting.sources {
            let key: String = "\(source.x).\(source.y)"
            if points.contains(key) { return true }
            points.insert(key)
        }
        return false
    }

    /// Whether `judgement` is `solved`.
    static func isSolved(_ judgement: AuroraGeodeJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// Breadth-first search over `moves` / `applied` from the start: the settings in visit order, each reachable
    /// setting's depth and the number of shortest edit sequences reaching it.
    static func shortestPaths(_ level: Level) -> (order: [AuroraGeodeSetting], depths: [AuroraGeodeSetting: Int],
                                                  paths: [AuroraGeodeSetting: Int]) {
        let start: AuroraGeodeSetting = level.startSetting
        var order: [AuroraGeodeSetting] = [start]
        var depths: [AuroraGeodeSetting: Int] = [start: 0]
        var paths: [AuroraGeodeSetting: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let state: AuroraGeodeSetting = order[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for edit in Crystal.moves(level, state) {
                guard let next = Crystal.applied(level, state, edit) else {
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

    /// The constraint a full prefix violates first under the contract (no collision): none when solved, 1 when dark,
    /// 2 when stray.
    static func expectedViolation(_ judgement: AuroraGeodeJudgement) -> Int? {
        switch judgement {
        case .solved: return nil
        case .dark: return 1
        case .stray: return 2
        case .impossible:
            Issue.record("a physical judgement reported impossible")
            return nil
        }
    }

    /// The plain first violation of a full assignment's setting: 0 for a collision, else 1 or 2 for the independent
    /// `dark` or `stray`, nil for `solved`.
    static func plainViolation(_ level: Level, _ setting: AuroraGeodeSetting) -> Int? {
        if Self.collides(setting) { return 0 }
        let text: String = Reference.judgeText(level, setting)
        if text.hasPrefix("dark:") { return 1 }
        if text.hasPrefix("stray:") { return 2 }
        return nil
    }

    /// Checks every reachable setting of `level`: the physical judgement's text equals the independent judgement and
    /// the readout's; exits and aurora equal the independent ones; `judge` is `impossible` exactly on a certified
    /// level; `setting(values:)` round-trips; the full-prefix `firstViolation` follows the contract and `violates` is
    /// true exactly for the failing conditions (read from the independent aurora); the independent `allSettings` and
    /// `reachable` list the same settings at the same distances. Returns the physical judgements.
    static func judged(_ level: Level) -> [AuroraGeodeSetting: AuroraGeodeJudgement] {
        let search: (order: [AuroraGeodeSetting], depths: [AuroraGeodeSetting: Int],
                     paths: [AuroraGeodeSetting: Int]) = Self.shortestPaths(level)
        var plainLines: Set<String> = []
        for state in Fixture.allSettings(level) { plainLines.insert(state.line) }
        var kernelLines: Set<String> = []
        for state in search.order { kernelLines.insert(state.line) }
        #expect(plainLines == kernelLines, "\(level.id)")
        #expect(Reference.reachable(level) == search.depths, "\(level.id)")
        var result: [AuroraGeodeSetting: AuroraGeodeJudgement] = [:]
        var differences: Int = 0
        for state in search.order {
            let line: String = state.line
            let physical: AuroraGeodeJudgement = Crystal.physicalJudge(level, state)
            let plain: String = Reference.judgeText(level, state)
            let readout: AuroraGeodeReadout = Crystal.readout(level, state)
            if physical.canonicalText != plain || readout.judgement != physical {
                differences += 1
                Issue.record("\(line): \(physical.canonicalText) against \(plain)")
            }
            let plainExits: [[[Int]]] = Reference.exits(level, state)
            let plainAurora: [Int] = Reference.aurora(level, state)
            if readout.exits != plainExits || readout.aurora != plainAurora {
                differences += 1
                Issue.record("\(line): exits or aurora differ from the independent evaluation")
            }
            #expect(Crystal.aurora(level, state) == plainAurora, "\(line)")
            let judgement: AuroraGeodeJudgement = Crystal.judge(level, state)
            let expectedJudgement: AuroraGeodeJudgement = level.certifiedImpossible ? .impossible : physical
            #expect(judgement == expectedJudgement, "\(line)")
            let values: [Int] = Self.values(level, state)
            #expect(Crystal.setting(level, values: values) == state, "\(line)")
            let expected: Int? = Self.expectedViolation(physical)
            let violation: Int? = Crystal.firstViolation(level, prefix: values)
            #expect(violation == expected, "\(line)")
            // A full prefix violates every constraint whose condition fails (contract §Constraint form), each
            // condition read here from the independent aurora, not only the first one the judgement reports.
            var dark: Bool = false
            var stray: Bool = false
            for facet in 0..<min(plainAurora.count, level.targets.count) {
                let received: Int = plainAurora[facet]
                let target: Int = level.targets[facet]
                if target & ~received != 0 { dark = true }
                if received & ~target != 0 { stray = true }
            }
            let conditions: [Bool] = [Self.collides(state), dark, stray]
            for constraint in 0..<Crystal.constraintCount(level) where constraint < conditions.count {
                let violates: Bool = Crystal.violates(level, prefix: values, constraint: constraint)
                #expect(violates == conditions[constraint], "\(line) constraint \(constraint)")
            }
            result[state] = physical
        }
        #expect(differences == 0, "\(level.id)")
        return result
    }

    /// How often each kind of judgement occurs: `dark`, `stray` or `solved`.
    static func kinds(_ judgements: [AuroraGeodeSetting: AuroraGeodeJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .solved:
                result["solved", default: 0] += 1
            case .dark:
                result["dark", default: 0] += 1
            case .stray:
                result["stray", default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// How often each judgement text occurs.
    static func tally(_ judgements: [AuroraGeodeSetting: AuroraGeodeJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values { result[judgement.canonicalText, default: 0] += 1 }
        return result
    }

    /// The lines of the settings whose physical judgement is solved, ascending.
    static func solvedLines(_ judgements: [AuroraGeodeSetting: AuroraGeodeJudgement]) -> [String] {
        var result: [String] = []
        for (state, judgement) in judgements where Self.isSolved(judgement) { result.append(state.line) }
        result.sort()
        return result
    }

    /// The settings whose physical judgement is stray, as `<line> <judgement text>`, ascending.
    static func strayLines(_ judgements: [AuroraGeodeSetting: AuroraGeodeJudgement]) -> [String] {
        var result: [String] = []
        for (state, judgement) in judgements {
            if case .stray = judgement { result.append(state.line + " " + judgement.canonicalText) }
        }
        result.sort()
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest), collisions included:
    /// the kernel's `firstViolation` equals the contract's reading of the independent judgement on each; returns the
    /// assignments that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Crystal.domainSizes(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var disagreements: Int = 0
        while true {
            let kernel: Int? = Crystal.firstViolation(level, prefix: values)
            if let state = Self.direct(level, values) {
                let plain: Int? = Self.plainViolation(level, state)
                if kernel != plain {
                    disagreements += 1
                    let kernelText: String = String(describing: kernel)
                    let plainText: String = String(describing: plain)
                    Issue.record("\(values): kernel \(kernelText), independent \(plainText)")
                }
            } else {
                disagreements += 1
                Issue.record("\(values): no direct setting")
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

    /// An exhaustive `ProductSearch` with the constraint form `Crystal.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Crystal.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Crystal.firstViolation(level, prefix: prefix) },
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
                Crystal.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let setting = Crystal.setting(level, values: values) else { return false }
                return Self.isSolved(Crystal.physicalJudge(level, setting))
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

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [AuroraGeodeAction]) -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    /// The re-validated copy of `level` with `targets` (8 masks by compass index) and the start `start`; nil (with an
    /// issue recorded) when the fixtures refuse it.
    static func variant(_ level: Level, targets: [Int], start: String) -> Level? {
        do {
            return try Fixture.variant(level, targets: targets, start: Fixture.setting(start))
        } catch {
            Issue.record("the variant of \(level.id) with targets \(targets) was refused: \(error)")
            return nil
        }
    }

    /// The lines of the settings of `level` reachable from its start whose kernel physical judgement is solved,
    /// ascending; each judgement compared with the independent one.
    static func solvingLines(_ level: Level) -> [String] {
        var result: [String] = []
        let order: [AuroraGeodeSetting] = Self.shortestPaths(level).order
        #expect(order.count == 80, "\(level.id)")
        for state in order {
            let physical: AuroraGeodeJudgement = Crystal.physicalJudge(level, state)
            #expect(physical.canonicalText == Reference.judgeText(level, state), "\(state.line)")
            if Self.isSolved(physical) { result.append(state.line) }
        }
        result.sort()
        return result
    }

    // MARK: - r03-g23-fx-small

    @Test func smallFixtureStartIsDarkWithTwentyThreeMoves() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.id == "r03-g23-fx-small")
        #expect(!level.certifiedImpossible)
        let start: AuroraGeodeSetting = level.startSetting
        #expect(start.line == "3.3/2,3.1/5")
        #expect(Crystal.moves(level, start).count == 23)
        #expect(Crystal.judge(level, start) == .dark(facet: 4, band: 1))
        #expect(Crystal.physicalJudge(level, start).canonicalText == "dark:4.1")
        #expect(Reference.judgeText(level, start) == "dark:4.1")
        let play: Play = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:dark:4.1")
        #expect(!play.outcome.hasEnded)
    }

    @Test func smallFixtureSolvesExactlyTwoOfFiveThousandSevenHundredSixtySettings() throws {
        let level: Level = try Fixture.fxSmall()
        let judgements: [AuroraGeodeSetting: AuroraGeodeJudgement] = Self.judged(level)
        #expect(judgements.count == 5_760)
        let expectedKinds: [String: Int] = ["dark": 5_736, "stray": 22, "solved": 2]
        #expect(Self.kinds(judgements) == expectedKinds)
        #expect(Self.solvedLines(judgements) == Self.smallSolutions)
        #expect(Self.strayLines(judgements) == Self.smallStrays)
    }

    @Test func smallFixtureFewestEditsIsFourWithTwentyFourShortestSequencesEach() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        let search: (order: [AuroraGeodeSetting], depths: [AuroraGeodeSetting: Int],
                     paths: [AuroraGeodeSetting: Int]) = Self.shortestPaths(level)
        #expect(search.order.count == 5_760)
        var farthest: Int = 0
        var within: [Int] = Array(repeating: 0, count: 7)
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            for limit in 0..<within.count where depth <= limit { within[limit] += 1 }
        }
        #expect(farthest == 6)
        // Cumulative, the start included (Analyze amendment A2): the start plus its 23 moves is 24.
        let expectedWithin: [Int] = [1, 24, 223, 1_038, 2_764, 4_878, 5_760]
        #expect(within == expectedWithin)
        for line in Self.smallSolutions {
            let solution: AuroraGeodeSetting = Fixture.setting(line)
            #expect(search.depths[solution] == 4, "\(line)")
            #expect(search.paths[solution] == 24, "\(line)")
            #expect(Reference.shortestCount(level, to: solution) == 24, "\(line)")
        }
        // The witness: s1 steps west, s0 steps south twice, s0 turns to aim 3; then commit.
        let play: Play = Self.played(level, [
            .step(source: "s1", direction: 4, tick: 1), .step(source: "s0", direction: 6, tick: 2),
            .step(source: "s0", direction: 6, tick: 3), .turn(source: "s0", aim: 3, tick: 4),
            .commit(tick: 5)])
        #expect(play.setting.line == "3.1/3,2.1/5")
        #expect(play.edits == 4)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.outcome.hasEnded)
    }

    @Test func smallFixtureProductSearchFindsExactlyTheTwoSolutions() throws {
        let level: Level = try Fixture.fxSmall()
        let sizes: [Int] = [8, 10, 8, 10]
        #expect(Crystal.domainSizes(level) == sizes)
        #expect(Crystal.constraintCount(level) == 3)
        #expect(level.freeSources == [0, 1])
        // The root decides no source: nothing is violated.
        #expect(Crystal.firstViolation(level, prefix: []) == nil)
        let result: SearchResult = try Self.searchAndVerify(level)
        let expected: [[Int]] = [[3, 1, 5, 0], [5, 0, 3, 1]]
        #expect(result.solutions == expected)
        #expect(Crystal.setting(level, values: [3, 1, 5, 0])?.line == "3.1/3,2.1/5")
        #expect(Crystal.setting(level, values: [5, 0, 3, 1])?.line == "2.1/5,3.1/3")
        // Work units and dead ends: read from the first run, never predicted (tasks, research S4).
        let text: String = Self.searchText(result)
        print("AuroraGeodeCounterexampleTests fx-small search: \(text)")
        checkPin("search-fx-small", text, Self.pinnedSearchSmall)
    }

    // MARK: - Counterexample 1: opposite faces (SC-R03G2301-007)

    @Test func oppositeFacesLeaveAllEightySettingsDark() throws {
        let level: Level = try Fixture.cxOpposite()
        #expect(level.id == "r03-g23-cx-opposite")
        #expect(level.certifiedImpossible)
        #expect(Crystal.domainSizes(level) == [8, 10])
        #expect(level.startSetting.line == "2.2/0")
        #expect(Crystal.moves(level, level.startSetting).count == 14)
        let judgements: [AuroraGeodeSetting: AuroraGeodeJudgement] = Self.judged(level)
        #expect(judgements.count == 80)
        #expect(Self.solvedLines(judgements).isEmpty)
        let expectedKinds: [String: Int] = ["dark": 80]
        #expect(Self.kinds(judgements) == expectedKinds)
        let expectedTally: [String: Int] = ["dark:0.1": 66, "dark:4.1": 14]
        #expect(Self.tally(judgements) == expectedTally)
        // No band ever leaves through both E (0) and W (4): they never meet at a corner.
        for state in judgements.keys {
            for bands in Crystal.readout(level, state).exits {
                for facets in bands { #expect(!(facets.contains(0) && facets.contains(4)), "\(state.line)") }
            }
        }
    }

    @Test func oppositeFacesProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try Fixture.cxOpposite()
        #expect(Crystal.firstViolation(level, prefix: []) == nil)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("AuroraGeodeCounterexampleTests cx-opposite search: \(text)")
        checkPin("search-cx-opposite", text, Self.pinnedSearchOpposite)
    }

    @Test func counterexamplesCommitReportsImpossible() throws {
        let levels: [Level] = [try Fixture.cxOpposite(), try Fixture.cxSpill(), try Fixture.cxCollide()]
        let startTexts: [String] = ["dark:4.1", "dark:5.0", "dark:0.0"]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let start: AuroraGeodeSetting = level.startSetting
            #expect(level.certifiedImpossible, "\(level.id)")
            #expect(Crystal.judge(level, start) == .impossible, "\(level.id)")
            #expect(Crystal.physicalJudge(level, start).canonicalText == startTexts[index], "\(level.id)")
            let play: Play = Self.played(level, [.commit(tick: 1)])
            #expect(play.outcome.canonicalText == "impossible", "\(level.id)")
            #expect(play.outcome.hasEnded, "\(level.id)")
            // `certifiedImpossible` is not a constraint: the start's full prefix fails on its physical judgement.
            let values: [Int] = Self.values(level, start)
            let expected: Int? = Self.expectedViolation(Crystal.physicalJudge(level, start))
            #expect(Crystal.firstViolation(level, prefix: values) == expected, "\(level.id)")
            // An ended level refuses every further action.
            var ended: Play = play
            let after: Result<Play.Outcome, ActionRejected> = ended.apply(.commit(tick: 2))
            #expect(after == .failure(ActionRejected(reason: .levelEnded)), "\(level.id)")
        }
    }

    @Test func oppositeVariantWithANorthAndCornerTargetSolvesFour() throws {
        let level: Level = try Fixture.cxOpposite()
        // Target E {1}, N {2}, SE {0}; start 2.1/0 (`dark:0.1`, not solving).
        let targets: [Int] = [2, 0, 4, 0, 0, 0, 0, 1]
        guard let copy = Self.variant(level, targets: targets, start: "2.1/0") else { return }
        #expect(!copy.certifiedImpossible)
        #expect(Crystal.physicalJudge(copy, copy.startSetting).canonicalText == "dark:0.1")
        let expected: [String] = ["1.3/0", "2.3/0", "3.1/1", "3.3/0"]
        #expect(Self.solvingLines(copy) == expected)
    }

    // MARK: - Counterexample 2: a corner spill

    @Test func cornerSpillLeavesSeventySevenDarkAndThreeStray() throws {
        let level: Level = try Fixture.cxSpill()
        #expect(level.id == "r03-g23-cx-spill")
        #expect(level.certifiedImpossible)
        #expect(Crystal.domainSizes(level) == [8, 10])
        #expect(level.startSetting.line == "3.2/0")
        #expect(Crystal.moves(level, level.startSetting).count == 14)
        let judgements: [AuroraGeodeSetting: AuroraGeodeJudgement] = Self.judged(level)
        #expect(judgements.count == 80)
        let expectedKinds: [String: Int] = ["dark": 77, "stray": 3]
        #expect(Self.kinds(judgements) == expectedKinds)
        let expectedTally: [String: Int] = [
            "dark:5.0": 59, "dark:5.1": 10, "dark:5.2": 8, "stray:4.0": 2, "stray:6.2": 1,
        ]
        #expect(Self.tally(judgements) == expectedTally)
        let expectedStrays: [String] = ["1.2/5 stray:4.0", "2.1/5 stray:6.2", "2.2/5 stray:4.0"]
        #expect(Self.strayLines(judgements) == expectedStrays)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("AuroraGeodeCounterexampleTests cx-spill search: \(text)")
        checkPin("search-cx-spill", text, Self.pinnedSearchSpill)
    }

    @Test func cornerSpillVariantsSolveExactlyOneEach() throws {
        let level: Level = try Fixture.cxSpill()
        // Target SW {0, 1, 2} and S {2}; start 2.1/0: exactly `2.1/5` (the spill onto S becomes wanted).
        let south: [Int] = [0, 0, 0, 0, 0, 7, 4, 0]
        if let copy = Self.variant(level, targets: south, start: "2.1/0") {
            #expect(Self.solvingLines(copy) == ["2.1/5"])
        }
        // Target SW {0, 1, 2} and W {0}; start 2.1/0: exactly `1.2/5`.
        let west: [Int] = [0, 0, 0, 0, 1, 7, 0, 0]
        if let copy = Self.variant(level, targets: west, start: "2.1/0") {
            #expect(Self.solvingLines(copy) == ["1.2/5"])
        }
    }

    // MARK: - Counterexample 3: a collision

    @Test func collisionLeavesEveryReachableSettingDark() throws {
        let level: Level = try Fixture.cxCollide()
        #expect(level.id == "r03-g23-cx-collide")
        #expect(level.certifiedImpossible)
        #expect(Crystal.domainSizes(level) == [8, 10, 8, 10])
        #expect(level.startSetting.line == "2.1/0,4.3/4")
        #expect(Crystal.moves(level, level.startSetting).count == 21)
        let judgements: [AuroraGeodeSetting: AuroraGeodeJudgement] = Self.judged(level)
        #expect(judgements.count == 5_760)
        let expectedKinds: [String: Int] = ["dark": 5_760]
        #expect(Self.kinds(judgements) == expectedKinds)
        let expectedTally: [String: Int] = [
            "dark:0.0": 3_916, "dark:0.2": 1_400, "dark:2.0": 330, "dark:4.2": 52, "dark:6.0": 22, "dark:2.2": 22,
            "dark:2.1": 18,
        ]
        #expect(Self.tally(judgements) == expectedTally)
    }

    @Test func collisionProductSearchRefutesTheOnlyFittingPlacement() throws {
        let level: Level = try Fixture.cxCollide()
        // Both sources on (2, 1) (interior index 0), aimed E and N in either source order: every band fits, but
        // constraint 0 (no two sources on one point) refutes it.
        let fitting: [[Int]] = [[0, 0, 2, 0], [2, 0, 0, 0]]
        for values in fitting {
            #expect(Crystal.firstViolation(level, prefix: values) == 0, "\(values)")
            #expect(Crystal.violates(level, prefix: values, constraint: 0), "\(values)")
            #expect(!Crystal.violates(level, prefix: values, constraint: 1), "\(values)")
            #expect(!Crystal.violates(level, prefix: values, constraint: 2), "\(values)")
        }
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("AuroraGeodeCounterexampleTests cx-collide search: \(text)")
        checkPin("search-cx-collide", text, Self.pinnedSearchCollide)
        // The colliding placement, built directly (never reachable in play), is solved physically.
        let together: AuroraGeodeSetting = Fixture.setting("2.1/0,2.1/2")
        #expect(together.line == "2.1/0,2.1/2")
        #expect(Crystal.physicalJudge(level, together) == .solved)
        #expect(Reference.judgeText(level, together) == "solved")
        #expect(Crystal.judge(level, together) == .impossible)
        let reachable: [AuroraGeodeSetting: Int] = Reference.reachable(level)
        #expect(reachable[together] == nil)
    }
}
