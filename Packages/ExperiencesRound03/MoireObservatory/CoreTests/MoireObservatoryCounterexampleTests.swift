// MoireObservatoryCounterexampleTests — feature R03-G22-01 T-R03G2201-012 (agent D) (User Stories 3 and 5;
// SC-R03G2201-007; spec §Clarifications, §Certified fixture, §Counterexamples 1–3; contracts/moire-observatory-core.md
// §Constraint form). The certified fixture and the three counterexamples, each checked twice: by the kernel
// (`MoireObservatorySky`, `MoireObservatoryPlay`, `ProductSearch`, `RefutationChecker`) and by the independent sky of
// the shared fixtures (`IndependentSky`: a literal normal table and its own `((v % p) + p) % p`), over every reachable
// setting and every full assignment of the constraint form. The rejected rule variant (strays judged before forbidden)
// comes from the independent sky's option, never from the kernel.
//
// `r03-g22-fx-small`: the start `2/1,7/0,5/3` is `missing:5.2` with 19 moves and stars 3.0, 7.2, 3.6; 768 reachable
// settings, the farthest 4 edits away, 20 / 145 / 474 within 1 / 2 / 3 edits; 760 missing, 1 forbidden
// (`2/1,4/1,2/1`, `forbidden:6.5`), 6 strays and exactly one solving setting `2/1,0/1,2/1` (`solved:2`, stars 2.1,
// 5.2, 2.5, 5.6, strays 2.1, 5.6) at 4 edits by 24 shortest sequences; `ProductSearch` finds that one solution
// ([0, 1, 2, 1] in domain order 8, 3, 8, 4; its work and dead ends are printed, not asserted); without the forbidden
// point 2 settings solve (`2/1,4/1,2/1` too); with allowance 8, 7 solve, the nearest 4 at 3 edits.
// Counterexample 1 `r03-g22-cx-parity`: l0 lights only x + y odd, so all 16 settings are `missing:2.2`; the root of
// the constraint form already violates constraint 0 (locked l0 is decided); the exhaustive search finds 0 solutions
// and the refutation checks; a commit reports `impossible`; with the target at (1, 2) and allowance 8, 8 settings
// solve (6 `solved:3`, 2 `solved:7`).
// Counterexample 2 `r03-g22-cx-forbidden`: (2, 3) and (0, 1) differ by (2, 2): 8 settings `forbidden:0.1`, 8
// `missing:2.3`; with the forbidden point removed and allowance 8, 8 solve; with strays judged before forbidden the
// 8 forbidden ones read `strays` (6 `strays:3`, 2 `strays:7`).
// Counterexample 3 `r03-g22-cx-strays`: (1, 1) is lit by every layer that lights (3, 1): 8 settings `strays` (6
// `strays:1`, 2 `strays:5`; the start `strays:1`), 8 `missing:3.1`; with allowance 1, 6 solve (`solved:1`).
//
// NOTE for the lead (variants): the counterexample variants of the spec (target (1, 2) with allowance 8, no forbidden
// point with allowance 8, allowance 1) all make the stored start solved, so `MoireObservatoryFixtures.variant` must
// refuse them (`startSolved`, checked in the model's validation); the tests assert that nil and count the variant over
// the original level's settings by a variant rule written here (`variantText`, on `IndependentSky.stars`). The
// fx-small variants (no forbidden point; allowance 8) and counterexample 1 with only the target moved are valid levels
// and go through `variant` and the kernel.
//
// Every number was produced by the lead's independent Python model (pins.py, model.py, levels2.py) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
//
// ASSUMPTIONS (agent A's fixtures, binding names of the brief): `IndependentSky.judgement(_:_:strayFirst:)` gives the
// physical canonical text; `stars(_:_:)` the row-major stars; `allSettings(_:)` every combination of the free layers'
// dials; `reachable(_:)` the edit distances; `shortestCount(_:to:)` the shortest sequences; `setting(_:)` parses a
// setting line; `MoireObservatoryFixtures.variant(_:targets:forbidden:allowance:)` a re-validated copy or nil.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

@Suite struct MoireObservatoryCounterexampleTests {
    typealias Sky = MoireObservatorySky
    typealias Level = MoireObservatoryLevel
    typealias Play = MoireObservatoryPlay
    typealias Fixture = MoireObservatoryFixtures

    /// The fixture's only solving setting.
    static let smallSolution: String = "2/1,0/1,2/1"

    /// Counterexample 1's physical judgement per setting: every one misses (2, 2).
    static let parityTexts: [String: String] = [
        "2/1,0/0": "missing:2.2", "2/1,0/1": "missing:2.2", "2/1,1/0": "missing:2.2", "2/1,1/1": "missing:2.2",
        "2/1,2/0": "missing:2.2", "2/1,2/1": "missing:2.2", "2/1,3/0": "missing:2.2", "2/1,3/1": "missing:2.2",
        "2/1,4/0": "missing:2.2", "2/1,4/1": "missing:2.2", "2/1,5/0": "missing:2.2", "2/1,5/1": "missing:2.2",
        "2/1,6/0": "missing:2.2", "2/1,6/1": "missing:2.2", "2/1,7/0": "missing:2.2", "2/1,7/1": "missing:2.2",
    ]

    /// Counterexample 2's physical judgement per setting.
    static let forbiddenTexts: [String: String] = [
        "2/1,0/0": "forbidden:0.1", "2/1,0/1": "missing:2.3", "2/1,1/0": "missing:2.3", "2/1,1/1": "forbidden:0.1",
        "2/1,2/0": "missing:2.3", "2/1,2/1": "forbidden:0.1", "2/1,3/0": "forbidden:0.1", "2/1,3/1": "missing:2.3",
        "2/1,4/0": "missing:2.3", "2/1,4/1": "forbidden:0.1", "2/1,5/0": "forbidden:0.1", "2/1,5/1": "missing:2.3",
        "2/1,6/0": "missing:2.3", "2/1,6/1": "forbidden:0.1", "2/1,7/0": "missing:2.3", "2/1,7/1": "forbidden:0.1",
    ]

    /// Counterexample 3's physical judgement per setting.
    static let straysTexts: [String: String] = [
        "6/0,0/0": "missing:3.1", "6/0,0/1": "strays:1", "6/0,1/0": "missing:3.1", "6/0,1/1": "strays:1",
        "6/0,2/0": "strays:5", "6/0,2/1": "missing:3.1", "6/0,3/0": "missing:3.1", "6/0,3/1": "strays:1",
        "6/0,4/0": "missing:3.1", "6/0,4/1": "strays:1", "6/0,5/0": "missing:3.1", "6/0,5/1": "strays:1",
        "6/0,6/0": "strays:5", "6/0,6/1": "missing:3.1", "6/0,7/0": "missing:3.1", "6/0,7/1": "strays:1",
    ]

    // MARK: - Helpers

    /// The point (x, y).
    static func pt(_ x: Int, _ y: Int) -> MoirePoint {
        MoirePoint(x: x, y: y)
    }

    /// The texts of `points`, in order.
    static func texts(_ points: [MoirePoint]) -> [String] {
        var result: [String] = []
        for point in points { result.append(point.text) }
        return result
    }

    /// The constraint-form values of `setting` in `domainSizes` order: per free layer its rotation, then its offset.
    static func values(_ level: Level, _ setting: MoireSetting) -> [Int] {
        var result: [Int] = []
        for layer in level.freeLayers {
            result.append(layer < setting.rotations.count ? setting.rotations[layer] : 0)
            result.append(layer < setting.offsets.count ? setting.offsets[layer] : 0)
        }
        return result
    }

    /// The setting of `values`, recording an issue when the kernel refuses them.
    static func setting(_ level: Level, _ values: [Int]) -> MoireSetting {
        guard let result = Sky.setting(level, values: values) else {
            Issue.record("setting(values: \(values)) refused")
            return level.startSetting
        }
        return result
    }

    /// Whether `judgement` is `solved`.
    static func isSolved(_ judgement: MoireJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// Breadth-first search over `moves` / `applied` from the start: the settings in visit order, each reachable
    /// setting's depth and the number of shortest edit sequences reaching it.
    static func shortestPaths(_ level: Level) -> (order: [MoireSetting], depths: [MoireSetting: Int],
                                                  paths: [MoireSetting: Int]) {
        let start: MoireSetting = level.startSetting
        var order: [MoireSetting] = [start]
        var depths: [MoireSetting: Int] = [start: 0]
        var paths: [MoireSetting: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let state: MoireSetting = order[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for edit in Sky.moves(level, state) {
                guard let next = Sky.applied(level, state, edit) else {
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

    /// The constraint a full prefix violates first under the contract: none when solved, 0 when missing, 1 when
    /// forbidden, 2 when strays.
    static func expectedViolation(_ judgement: MoireJudgement) -> Int? {
        switch judgement {
        case .solved: return nil
        case .missing: return 0
        case .forbidden: return 1
        case .strays: return 2
        case .impossible:
            Issue.record("a physical judgement reported impossible")
            return nil
        }
    }

    /// Checks every reachable setting of `level`: the physical judgement's text equals the independent judgement
    /// and the readout's; `judge` is `impossible` exactly on a certified level; `setting(values:)` round-trips; the
    /// full-prefix `firstViolation` follows the contract and `violates` is true exactly for it; the independent
    /// `allSettings` and `reachable` list the same settings at the same distances. Returns the physical judgements.
    static func judged(_ level: Level) -> [MoireSetting: MoireJudgement] {
        let search: (order: [MoireSetting], depths: [MoireSetting: Int],
                     paths: [MoireSetting: Int]) = Self.shortestPaths(level)
        var plainLines: Set<String> = []
        for state in IndependentSky.allSettings(level) { plainLines.insert(state.line) }
        var kernelLines: Set<String> = []
        for state in search.order { kernelLines.insert(state.line) }
        #expect(plainLines == kernelLines)
        #expect(IndependentSky.reachable(level) == search.depths)
        var result: [MoireSetting: MoireJudgement] = [:]
        var differences: Int = 0
        for state in search.order {
            let line: String = state.line
            let physical: MoireJudgement = Sky.physicalJudge(level, state)
            let plain: String = IndependentSky.judgement(level, state)
            let readout: MoireReadout = Sky.readout(level, state)
            if physical.canonicalText != plain || readout.judgement != physical {
                differences += 1
                Issue.record("\(line): \(physical.canonicalText) against \(plain)")
            }
            let starTexts: [String] = Self.texts(readout.stars)
            let plainStars: [String] = Self.texts(IndependentSky.stars(level, state))
            if starTexts != plainStars {
                differences += 1
                Issue.record("\(line): stars differ from the independent sky")
            }
            let judgement: MoireJudgement = Sky.judge(level, state)
            let expectedJudgement: MoireJudgement = level.certifiedImpossible ? .impossible : physical
            #expect(judgement == expectedJudgement, "\(line)")
            let values: [Int] = Self.values(level, state)
            #expect(Sky.setting(level, values: values) == state, "\(line)")
            let expected: Int? = Self.expectedViolation(physical)
            let violation: Int? = Sky.firstViolation(level, prefix: values)
            #expect(violation == expected, "\(line)")
            // A full prefix violates every constraint whose condition fails (contract §Constraint form), each
            // condition read here from the independent stars, not only the first one the judgement reports.
            let starSet: Set<MoirePoint> = Set(plainStars.map { (text: String) -> MoirePoint in Self.point(text) })
            let targetSet: Set<MoirePoint> = Set(level.targets)
            let missesTarget: Bool = !targetSet.isSubset(of: starSet)
            let litForbidden: Bool = !starSet.isDisjoint(with: Set(level.forbidden))
            let tooManyStrays: Bool = starSet.subtracting(targetSet).count > level.allowance
            let conditions: [Bool] = [missesTarget, litForbidden, tooManyStrays]
            for constraint in 0..<Sky.constraintCount(level) {
                let violates: Bool = Sky.violates(level, prefix: values, constraint: constraint)
                #expect(violates == conditions[constraint], "\(line) constraint \(constraint)")
            }
            result[state] = physical
        }
        #expect(differences == 0, "\(level.id)")
        return result
    }

    /// How often each kind of judgement occurs: `missing`, `forbidden`, `strays` or `solved`.
    static func kinds(_ judgements: [MoireSetting: MoireJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .solved:
                result["solved", default: 0] += 1
            case .missing:
                result["missing", default: 0] += 1
            case .forbidden:
                result["forbidden", default: 0] += 1
            case .strays:
                result["strays", default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The settings whose physical judgement is solved, as `<line> <judgement text>`, ascending.
    static func solvedLines(_ judgements: [MoireSetting: MoireJudgement]) -> [String] {
        var result: [String] = []
        for (state, judgement) in judgements where Self.isSolved(judgement) {
            result.append(state.line + " " + judgement.canonicalText)
        }
        result.sort()
        return result
    }

    /// The judgement text of every setting, keyed by its line.
    static func textsByLine(_ judgements: [MoireSetting: MoireJudgement]) -> [String: String] {
        var result: [String: String] = [:]
        for (state, judgement) in judgements { result[state.line] = judgement.canonicalText }
        return result
    }

    /// How often each judgement text occurs in `texts`.
    static func tally(_ texts: [String]) -> [String: Int] {
        var result: [String: Int] = [:]
        for text in texts { result[text, default: 0] += 1 }
        return result
    }

    /// The variant rule written in the test, for variants the level validation refuses: the judgement text of a sky
    /// with `stars` under `targets`, `forbidden` and `allowance` (missing, then forbidden, then strays).
    static func variantText(stars: [MoirePoint], targets: [MoirePoint], forbidden: [MoirePoint],
                            allowance: Int) -> String {
        let lit: Set<MoirePoint> = Set(stars)
        for target in targets where !lit.contains(target) { return "missing:" + target.text }
        for point in forbidden where lit.contains(point) { return "forbidden:" + point.text }
        let strays: Int = stars.count - targets.count
        return strays > allowance ? "strays:\(strays)" : "solved:\(strays)"
    }

    /// The variant rule's texts over every reachable setting of `level` (the original level's sky), each compared
    /// with the independent sky's judgement under the same overrides.
    static func variantTexts(_ level: Level, targets: [MoirePoint], forbidden: [MoirePoint],
                             allowance: Int) -> [String] {
        var result: [String] = []
        for state in Self.shortestPaths(level).order {
            let stars: [MoirePoint] = IndependentSky.stars(level, state)
            let text: String = Self.variantText(stars: stars, targets: targets, forbidden: forbidden,
                                                allowance: allowance)
            let plain: String = IndependentSky.judgement(level, state, targets: targets, forbidden: forbidden,
                                                         allowance: allowance)
            #expect(text == plain, "\(state.line)")
            result.append(text)
        }
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest): the kernel's
    /// `firstViolation` equals the contract's reading of the independent judgement on each; returns the assignments
    /// that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Sky.domainSizes(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var disagreements: Int = 0
        while true {
            let kernel: Int? = Sky.firstViolation(level, prefix: values)
            let state: MoireSetting = Self.setting(level, values)
            let text: String = IndependentSky.judgement(level, state)
            var plain: Int? = nil
            if text.hasPrefix("missing:") { plain = 0 }
            if text.hasPrefix("forbidden:") { plain = 1 }
            if text.hasPrefix("strays:") { plain = 2 }
            if kernel != plain {
                disagreements += 1
                Issue.record("\(values): kernel \(String(describing: kernel)), independent \(text)")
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

    /// An exhaustive `ProductSearch` with the constraint form `Sky.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Sky.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Sky.firstViolation(level, prefix: prefix) },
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
                Sky.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let setting = Sky.setting(level, values: values) else { return false }
                return Self.isSolved(Sky.physicalJudge(level, setting))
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
    static func played(_ level: Level, _ actions: [MoireObservatoryAction]) -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g22-fx-small

    @Test func smallFixtureStartIsMissingWithNineteenMoves() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.id == "r03-g22-fx-small")
        #expect(!level.certifiedImpossible)
        let start: MoireSetting = level.startSetting
        #expect(start.line == "2/1,7/0,5/3")
        #expect(Sky.moves(level, start).count == 19)
        #expect(Sky.judge(level, start) == .missing(Self.pt(5, 2)))
        #expect(Sky.physicalJudge(level, start).canonicalText == "missing:5.2")
        #expect(IndependentSky.judgement(level, start) == "missing:5.2")
        let startStars: [String] = ["3.0", "7.2", "3.6"]
        #expect(Self.texts(Sky.stars(level, start)) == startStars)
        #expect(Self.texts(IndependentSky.stars(level, start)) == startStars)
        // One setting of each failing kind, by the kernel and the independent sky.
        let samples: [(String, String)] = [
            ("2/1,4/1,2/1", "forbidden:6.5"), ("2/1,1/0,2/1", "strays:3"), ("2/1,0/0,5/3", "missing:5.2"),
        ]
        for (line, text) in samples {
            let state: MoireSetting = IndependentSky.setting(line)
            #expect(state.line == line)
            #expect(Sky.physicalJudge(level, state).canonicalText == text, "\(line)")
            #expect(IndependentSky.judgement(level, state) == text, "\(line)")
        }
        let play: Play = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:missing:5.2")
        #expect(!play.outcome.hasEnded)
    }

    @Test func smallFixtureSolvesExactlyOneOfSevenHundredSixtyEightSettings() throws {
        let level: Level = try Fixture.fxSmall()
        let judgements: [MoireSetting: MoireJudgement] = Self.judged(level)
        #expect(judgements.count == 768)
        let expectedKinds: [String: Int] = ["missing": 760, "forbidden": 1, "strays": 6, "solved": 1]
        #expect(Self.kinds(judgements) == expectedKinds)
        #expect(Self.solvedLines(judgements) == ["2/1,0/1,2/1 solved:2"])
        // The forbidden and stray settings, each with its text.
        var failing: [String] = []
        for (state, judgement) in judgements {
            switch judgement {
            case .forbidden, .strays: failing.append(state.line + " " + judgement.canonicalText)
            default: break
            }
        }
        failing.sort()
        let expectedFailing: [String] = [
            "2/1,1/0,2/1 strays:3", "2/1,2/2,2/1 strays:5", "2/1,3/0,2/1 strays:3", "2/1,4/1,2/1 forbidden:6.5",
            "2/1,5/1,2/1 strays:5", "2/1,6/0,2/1 strays:3", "2/1,7/2,2/1 strays:5",
        ]
        #expect(failing == expectedFailing)
        // The solution's readout: stars 2.1, 5.2, 2.5, 5.6; strays 2.1, 5.6.
        let solution: MoireSetting = IndependentSky.setting(Self.smallSolution)
        let readout: MoireReadout = Sky.readout(level, solution)
        #expect(readout.judgement == .solved(strays: 2))
        let solutionStars: [String] = ["2.1", "5.2", "2.5", "5.6"]
        let solutionStrays: [String] = ["2.1", "5.6"]
        #expect(Self.texts(readout.stars) == solutionStars)
        #expect(Self.texts(readout.strays) == solutionStrays)
    }

    @Test func smallFixtureFewestEditsIsFourWithTwentyFourShortestSequences() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        let search: (order: [MoireSetting], depths: [MoireSetting: Int],
                     paths: [MoireSetting: Int]) = Self.shortestPaths(level)
        #expect(search.order.count == 768)
        var farthest: Int = 0
        var within: [Int] = Array(repeating: 0, count: 5)
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            for limit in 0..<within.count where depth <= limit { within[limit] += 1 }
        }
        #expect(farthest == 4)
        let expectedWithin: [Int] = [1, 20, 145, 474, 768]
        #expect(within == expectedWithin)
        let solution: MoireSetting = IndependentSky.setting(Self.smallSolution)
        #expect(search.depths[solution] == 4)
        #expect(search.paths[solution] == 24)
        #expect(IndependentSky.shortestCount(level, to: solution) == 24)
        let play: Play = Self.played(level, [
            .setRotation(layer: "l1", value: 0, tick: 1), .setOffset(layer: "l1", value: 1, tick: 2),
            .setRotation(layer: "l2", value: 2, tick: 3), .setOffset(layer: "l2", value: 1, tick: 4),
            .commit(tick: 5)])
        #expect(play.setting == solution)
        #expect(play.edits == 4)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.outcome.hasEnded)
    }

    @Test func smallFixtureProductSearchFindsTheOneSolution() throws {
        let level: Level = try Fixture.fxSmall()
        let sizes: [Int] = [8, 3, 8, 4]
        #expect(Sky.domainSizes(level) == sizes)
        #expect(Sky.constraintCount(level) == 3)
        #expect(level.freeLayers == [1, 2])
        // The root decides only l0, which lights both targets.
        #expect(Sky.firstViolation(level, prefix: []) == nil)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[0, 1, 2, 1]])
        #expect(Self.setting(level, [0, 1, 2, 1]).line == Self.smallSolution)
        // Work units and dead ends: printed from the first run, never predicted (tasks, research S4).
        let deadEnds: String = Self.deadEndText(result.deadEnds)
        print("MoireObservatoryCounterexampleTests fx-small search: work \(result.work), dead ends \(deadEnds), "
              + "entries \(result.entries.count)")
    }

    @Test func smallFixtureVariantsWithoutForbiddenAndWithAllowanceEight() throws {
        let level: Level = try Fixture.fxSmall()
        let order: [MoireSetting] = Self.shortestPaths(level).order
        #expect(order.count == 768)
        // Without the forbidden point (6, 5): 2 settings solve, `2/1,4/1,2/1` too.
        guard let open = Fixture.variant(level, forbidden: []) else {
            Issue.record("the variant without a forbidden point was refused")
            return
        }
        #expect(open.forbidden.isEmpty)
        var openLines: [String] = []
        for state in order {
            let physical: MoireJudgement = Sky.physicalJudge(open, state)
            #expect(physical.canonicalText == IndependentSky.judgement(open, state), "\(state.line)")
            if Self.isSolved(physical) { openLines.append(state.line + " " + physical.canonicalText) }
        }
        openLines.sort()
        #expect(openLines == ["2/1,0/1,2/1 solved:2", "2/1,4/1,2/1 solved:2"])
        // With allowance 8: 7 settings solve, the nearest 4 at 3 edits (6 sequences each).
        guard let generous = Fixture.variant(level, allowance: 8) else {
            Issue.record("the variant with allowance 8 was refused")
            return
        }
        #expect(generous.allowance == 8)
        let search: (order: [MoireSetting], depths: [MoireSetting: Int],
                     paths: [MoireSetting: Int]) = Self.shortestPaths(generous)
        #expect(search.order.count == 768)
        var solving: [String] = []
        var nearest: [String] = []
        var nearestDepth: Int = Int.max
        for state in search.order {
            let physical: MoireJudgement = Sky.physicalJudge(generous, state)
            #expect(physical.canonicalText == IndependentSky.judgement(generous, state), "\(state.line)")
            guard Self.isSolved(physical) else { continue }
            let depth: Int = search.depths[state] ?? -1
            solving.append(state.line + " " + physical.canonicalText)
            if depth < nearestDepth {
                nearestDepth = depth
                nearest = []
            }
            if depth == nearestDepth {
                nearest.append(state.line + " " + physical.canonicalText)
                #expect(search.paths[state] == 6, "\(state.line)")
            }
        }
        solving.sort()
        nearest.sort()
        let expectedSolving: [String] = [
            "2/1,0/1,2/1 solved:2", "2/1,1/0,2/1 solved:3", "2/1,2/2,2/1 solved:5", "2/1,3/0,2/1 solved:3",
            "2/1,5/1,2/1 solved:5", "2/1,6/0,2/1 solved:3", "2/1,7/2,2/1 solved:5",
        ]
        #expect(solving == expectedSolving)
        #expect(nearestDepth == 3)
        let expectedNearest: [String] = [
            "2/1,1/0,2/1 solved:3", "2/1,3/0,2/1 solved:3", "2/1,6/0,2/1 solved:3", "2/1,7/2,2/1 solved:5",
        ]
        #expect(nearest == expectedNearest)
    }

    // MARK: - Counterexample 1: parity (SC-R03G2201-007)

    @Test func parityMissesTheTargetOnAllSixteenSettings() throws {
        let level: Level = try Fixture.cxParity()
        #expect(level.id == "r03-g22-cx-parity")
        #expect(level.certifiedImpossible)
        #expect(Sky.domainSizes(level) == [8, 2])
        #expect(level.startSetting.line == "2/1,3/1")
        #expect(Sky.moves(level, level.startSetting).count == 8)
        let judgements: [MoireSetting: MoireJudgement] = Self.judged(level)
        #expect(judgements.count == 16)
        #expect(Self.solvedLines(judgements).isEmpty)
        #expect(Self.textsByLine(judgements) == Self.parityTexts)
        // l0 (normal (1, 1), offset 1, period 2) lights only x + y odd: never (2, 2), in any setting.
        for state in judgements.keys {
            #expect(!Sky.lights(level, state, layer: 0, point: Self.pt(2, 2)), "\(state.line)")
            #expect(Sky.lights(level, state, layer: 0, point: Self.pt(1, 2)), "\(state.line)")
        }
    }

    @Test func parityProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try Fixture.cxParity()
        // The locked l0 is decided at the root and misses (2, 2): the root violates constraint 0.
        #expect(Sky.firstViolation(level, prefix: []) == 0)
        #expect(Sky.violates(level, prefix: [], constraint: 0))
        #expect(!Sky.violates(level, prefix: [], constraint: 1))
        #expect(!Sky.violates(level, prefix: [], constraint: 2))
        for value in 0..<8 { #expect(Sky.firstViolation(level, prefix: [value]) == 0, "\(value)") }
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        print("MoireObservatoryCounterexampleTests cx-parity search: work \(result.work), "
              + "dead ends \(Self.deadEndText(result.deadEnds)), entries \(result.entries.count)")
    }

    @Test func counterexamplesCommitReportsImpossible() throws {
        let levels: [Level] = [try Fixture.cxParity(), try Fixture.cxForbidden(), try Fixture.cxStrays()]
        let startTexts: [String] = ["missing:2.2", "forbidden:0.1", "strays:1"]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let start: MoireSetting = level.startSetting
            #expect(level.certifiedImpossible, "\(level.id)")
            #expect(Sky.judge(level, start) == .impossible, "\(level.id)")
            #expect(Sky.physicalJudge(level, start).canonicalText == startTexts[index], "\(level.id)")
            let play: Play = Self.played(level, [.commit(tick: 1)])
            #expect(play.outcome.canonicalText == "impossible", "\(level.id)")
            #expect(play.outcome.hasEnded, "\(level.id)")
            // `certifiedImpossible` is not a constraint: the start's full prefix fails on its physical judgement.
            let values: [Int] = Self.values(level, start)
            let expected: Int? = Self.expectedViolation(Sky.physicalJudge(level, start))
            #expect(Sky.firstViolation(level, prefix: values) == expected, "\(level.id)")
            // An ended level refuses every further action.
            var ended: Play = play
            let after: Result<Play.Outcome, ActionRejected> = ended.apply(.commit(tick: 2))
            #expect(after == .failure(ActionRejected(reason: .levelEnded)), "\(level.id)")
        }
    }

    @Test func parityWithTheTargetMovedWouldSolveEight() throws {
        let level: Level = try Fixture.cxParity()
        let moved: [MoirePoint] = [Self.pt(1, 2)]
        // Target (1, 2) with allowance 8 makes the stored start solved: the level validation refuses the copy.
        #expect(Fixture.variant(level, targets: moved, allowance: 8) == nil)
        let texts: [String] = Self.variantTexts(level, targets: moved, forbidden: [], allowance: 8)
        #expect(texts.count == 16)
        let expected: [String: Int] = ["missing:1.2": 8, "solved:3": 6, "solved:7": 2]
        #expect(Self.tally(texts) == expected)
        // T-R03G2201-019: the same copy from the non-solving start 2/1,0/0 (missing:1.2), judged by the kernel.
        Self.expectKernelTally(level, targets: moved, forbidden: nil, allowance: 8, start: "2/1,0/0",
                               expected: expected)
        // With the target moved but allowance 1 the copy is valid; it still never solves (6 `strays:3`, 2 `strays:7`).
        guard let strict = Fixture.variant(level, targets: moved) else {
            Issue.record("the variant with the target at (1, 2) was refused")
            return
        }
        var strictTexts: [String] = []
        for state in Self.shortestPaths(strict).order {
            let physical: MoireJudgement = Sky.physicalJudge(strict, state)
            #expect(physical.canonicalText == IndependentSky.judgement(strict, state), "\(state.line)")
            strictTexts.append(physical.canonicalText)
        }
        let expectedStrict: [String: Int] = ["missing:1.2": 8, "strays:3": 6, "strays:7": 2]
        #expect(Self.tally(strictTexts) == expectedStrict)
    }

    // MARK: - Counterexample 2: a forbidden alias

    @Test func forbiddenAliasSplitsSixteenSettingsEightAndEight() throws {
        let level: Level = try Fixture.cxForbidden()
        #expect(level.id == "r03-g22-cx-forbidden")
        #expect(level.certifiedImpossible)
        #expect(Sky.domainSizes(level) == [8, 2])
        #expect(level.startSetting.line == "2/1,6/1")
        let judgements: [MoireSetting: MoireJudgement] = Self.judged(level)
        #expect(judgements.count == 16)
        let expectedKinds: [String: Int] = ["forbidden": 8, "missing": 8]
        #expect(Self.kinds(judgements) == expectedKinds)
        #expect(Self.textsByLine(judgements) == Self.forbiddenTexts)
        // (2, 3) and (0, 1) differ by (2, 2): every layer that lights one lights the other.
        for state in judgements.keys {
            for layer in 0..<level.layerCount {
                let target: Bool = Sky.lights(level, state, layer: layer, point: Self.pt(2, 3))
                let alias: Bool = Sky.lights(level, state, layer: layer, point: Self.pt(0, 1))
                #expect(target == alias, "\(state.line) l\(layer)")
            }
        }
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        print("MoireObservatoryCounterexampleTests cx-forbidden search: work \(result.work), "
              + "dead ends \(Self.deadEndText(result.deadEnds)), entries \(result.entries.count)")
    }

    @Test func forbiddenRemovedWouldSolveEight() throws {
        let level: Level = try Fixture.cxForbidden()
        // No forbidden point with allowance 8 makes the stored start solved: the level validation refuses the copy.
        #expect(Fixture.variant(level, forbidden: [], allowance: 8) == nil)
        let texts: [String] = Self.variantTexts(level, targets: level.targets, forbidden: [], allowance: 8)
        #expect(texts.count == 16)
        let expected: [String: Int] = ["missing:2.3": 8, "solved:3": 6, "solved:7": 2]
        #expect(Self.tally(texts) == expected)
        // T-R03G2201-019: the same copy from the non-solving start 2/1,0/1 (missing:2.3), judged by the kernel.
        Self.expectKernelTally(level, targets: nil, forbidden: [], allowance: 8, start: "2/1,0/1",
                               expected: expected)
    }

    @Test func straysJudgedBeforeForbiddenWouldHideTheAlias() throws {
        let level: Level = try Fixture.cxForbidden()
        let order: [MoireSetting] = Self.shortestPaths(level).order
        #expect(order.count == 16)
        var hidden: [String] = []
        var missing: Int = 0
        for state in order {
            let real: String = IndependentSky.judgement(level, state)
            let variant: String = IndependentSky.judgement(level, state, strayFirst: true)
            #expect(real == Sky.physicalJudge(level, state).canonicalText, "\(state.line)")
            if real.hasPrefix("forbidden:") {
                hidden.append(variant)
            } else {
                #expect(variant == real, "\(state.line)")
                missing += 1
            }
        }
        #expect(missing == 8)
        let expected: [String: Int] = ["strays:3": 6, "strays:7": 2]
        #expect(Self.tally(hidden) == expected)
        // On the fixture the order changes no kind: 760 / 1 / 6 / 1 either way.
        let small: Level = try Fixture.fxSmall()
        var kinds: [String: Int] = [:]
        for state in Self.shortestPaths(small).order {
            let text: String = IndependentSky.judgement(small, state, strayFirst: true)
            let kind: String = String(text.prefix(while: { (character: Character) -> Bool in character != ":" }))
            kinds[kind, default: 0] += 1
        }
        let expectedKinds: [String: Int] = ["missing": 760, "forbidden": 1, "strays": 6, "solved": 1]
        #expect(kinds == expectedKinds)
    }

    // MARK: - Counterexample 3: a stray alias

    @Test func strayAliasSplitsSixteenSettingsEightAndEight() throws {
        let level: Level = try Fixture.cxStrays()
        #expect(level.id == "r03-g22-cx-strays")
        #expect(level.certifiedImpossible)
        #expect(Sky.domainSizes(level) == [8, 2])
        let start: MoireSetting = level.startSetting
        #expect(start.line == "6/0,5/1")
        #expect(Sky.physicalJudge(level, start) == .strays(count: 1))
        let judgements: [MoireSetting: MoireJudgement] = Self.judged(level)
        #expect(judgements.count == 16)
        let expectedKinds: [String: Int] = ["strays": 8, "missing": 8]
        #expect(Self.kinds(judgements) == expectedKinds)
        #expect(Self.textsByLine(judgements) == Self.straysTexts)
        // (1, 1), two to the left, is lit by every layer that lights (3, 1), so every star (3, 1) brings it along.
        var lightingTarget: Int = 0
        for state in judgements.keys {
            for layer in 0..<level.layerCount {
                let target: Bool = Sky.lights(level, state, layer: layer, point: Self.pt(3, 1))
                let alias: Bool = Sky.lights(level, state, layer: layer, point: Self.pt(1, 1))
                #expect(!target || alias, "\(state.line) l\(layer)")
            }
            let stars: [MoirePoint] = Sky.stars(level, state)
            if stars.contains(Self.pt(3, 1)) {
                lightingTarget += 1
                #expect(stars.contains(Self.pt(1, 1)), "\(state.line)")
            }
        }
        #expect(lightingTarget == 8)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        print("MoireObservatoryCounterexampleTests cx-strays search: work \(result.work), "
              + "dead ends \(Self.deadEndText(result.deadEnds)), entries \(result.entries.count)")
    }

    @Test func strayAliasWithAllowanceOneWouldSolveSix() throws {
        let level: Level = try Fixture.cxStrays()
        // Allowance 1 makes the stored start (`strays:1`) solved: the level validation refuses the copy.
        #expect(Fixture.variant(level, allowance: 1) == nil)
        let texts: [String] = Self.variantTexts(level, targets: level.targets, forbidden: level.forbidden,
                                                allowance: 1)
        #expect(texts.count == 16)
        let expected: [String: Int] = ["missing:3.1": 8, "solved:1": 6, "strays:5": 2]
        #expect(Self.tally(texts) == expected)
        // T-R03G2201-019: the same copy from the non-solving start 6/0,0/0 (missing:3.1), judged by the kernel.
        Self.expectKernelTally(level, targets: nil, forbidden: nil, allowance: 1, start: "6/0,0/0",
                               expected: expected)
    }

    /// The point of text "x.y" (the form `MoirePoint.text` writes).
    private static func point(_ text: String) -> MoirePoint {
        let parts: [Substring] = text.split(separator: ".")
        return MoirePoint(x: Int(parts[0]) ?? -1, y: Int(parts[1]) ?? -1)
    }

    /// T-R03G2201-019: builds the variant of `level` through ``MoireObservatoryFixtures/variant`` with the non-solving
    /// start `start`, judges every setting of it with the kernel's `physicalJudge` and expects the tally `expected`
    /// (the same counts as the rule written in this file).
    static func expectKernelTally(_ level: Level, targets: [MoirePoint]?, forbidden: [MoirePoint]?, allowance: Int,
                                  start: String, expected: [String: Int],
                                  sourceLocation: SourceLocation = #_sourceLocation) {
        let setting: MoireSetting = IndependentSky.setting(start)
        guard let copy = Fixture.variant(level, targets: targets, forbidden: forbidden, allowance: allowance,
                                         start: setting) else {
            Issue.record("the variant of \(level.id) from \(start) was refused", sourceLocation: sourceLocation)
            return
        }
        var texts: [String] = []
        for state in IndependentSky.allSettings(copy) {
            texts.append(Sky.physicalJudge(copy, state).canonicalText)
        }
        #expect(texts.count == 16, sourceLocation: sourceLocation)
        #expect(tally(texts) == expected, "\(level.id) kernel tally", sourceLocation: sourceLocation)
    }
}
