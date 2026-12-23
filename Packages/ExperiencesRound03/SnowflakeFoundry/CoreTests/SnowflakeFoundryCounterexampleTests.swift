// SnowflakeFoundryCounterexampleTests — feature R03-G24-01 T-R03G2401-011 (agent D) (User Stories 3 and 5;
// SC-R03G2401-007; spec §Counterexamples 1–3; data-model §Fixed levels; contracts/snowflake-foundry-core.md
// §Constraint form). The certified fixture and the three counterexamples, each checked twice: by the kernel
// (`SnowflakeFoundryMould`, `SnowflakeFoundryPlay`, `ProductSearch`, `RefutationChecker`) and by the independent
// evaluation of the shared fixtures (`SnowflakeFoundryPlain`: a literal ring table, the six inequalities written out,
// its own growth and judgement), over every rule and every full assignment of the constraint form.
//
// `r03-g24-fx-small`: the start `100220` is `missing:1.-2` with 12 moves; 729 reachable rules, the farthest 6 edits
// away, 13 / 73 / 233 / 473 / 665 within 1 … 5 edits (cumulative, the start included); 706 missing, 22 excess and
// exactly one solving rule `112021`, 4 edits away by 24 shortest sequences; `ProductSearch` with the constraint form
// (six domains of 3) finds exactly [1, 1, 2, 0, 2, 1].
// Counterexample 1 `r03-g24-cx-symmetry`: 612 `missing:1.0` and 117 `excess:0.-2`; every rule's final ice is unchanged
// by `rotated()`; 0 solutions, the refutation checks (SC-R03G2401-007); a commit reports `impossible`; the variant
// with a 13-cell target and start `100000` (`missing:1.-2`) has 30 solving rules.
// Counterexample 2 `r03-g24-cx-reach`: all 729 rules `missing:0.-3`; 0 solutions (the root itself is refuted); the
// variant with a 9-cell target and start `100220` (`missing:1.0`) has the 9 solving rules `122100` … `122122` (k5
// and k6 free of effect: one final ice).
// Counterexample 3 `r03-g24-cx-twins`: 476 `missing:-1.0` and 253 excess (108 `excess:1.-2`, 114 `excess:0.-3`, 4
// `excess:1.-3`, 27 `excess:-1.-1`); `-1.0` and `0.-1` are ice together (253 rules) or not at all (476); 0 solutions;
// the variant with a 15-cell target holding both twins and start `100220` (`missing:1.-2`) has exactly one solving
// rule `120211`.
//
// NOTE for the lead (work counts): the `ProductSearch` work, dead ends per constraint and kept entries of each search
// are printed and read from the first host run through `checkPin("search-<id>", …, "RECORD")`. The model's odometer
// search over its three-valued growth predicts (research S4; compare, do not copy blindly): fx-small
// "work 25 dead 0:10,1:6 entries 17", cx-symmetry "work 10 dead 0:2,1:5 entries 7", cx-reach
// "work 1 dead 0:1 entries 1", cx-twins "work 25 dead 0:8,1:9 entries 17".
//
// Every number was produced by the lead's independent Python model (model.py, levels.py, pins.py) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundryCounterexampleTests {
    typealias Mould = SnowflakeFoundryMould
    typealias Level = SnowflakeFoundryLevel
    typealias Play = SnowflakeFoundryPlay
    typealias Rule = SnowflakeFoundryRule
    typealias Cell = SnowflakeFoundryCell
    typealias Judgement = SnowflakeFoundryJudgement
    typealias Fixture = SnowflakeFoundryFixtures
    typealias Plain = SnowflakeFoundryPlain

    /// The ProductSearch work pins ("work <w> dead <constraint:count,…> entries <n>"): "RECORD" until the first host
    /// run; then the lead pins them (file header).
    static let pinnedSearchSmall: String = "work 25 dead 0:10,1:6 entries 17"
    static let pinnedSearchSymmetry: String = "work 10 dead 0:2,1:5 entries 7"
    static let pinnedSearchReach: String = "work 1 dead 0:1 entries 1"
    static let pinnedSearchTwins: String = "work 25 dead 0:8,1:9 entries 17"

    /// The number of rules of a level whose six dials are all free.
    static let ruleCount: Int = 729

    /// The 13-cell target of counterexample 1's variant (row-major).
    static let symmetryVariantTarget: String = "0.-2 1.-2 2.-2 -1.-1 2.-1 -2.0 0.0 2.0 -2.1 1.1 -2.2 -1.2 0.2"

    /// The 30 rules solving counterexample 1's variant, ascending.
    static let symmetryVariantSolutions: [String] = [
        "110002", "110012", "110022", "110102", "110112", "110122", "111002", "111012", "111022", "111102",
        "111112", "111122", "112000", "112001", "112002", "112010", "112011", "112012", "112020", "112021",
        "112022", "112200", "112201", "112202", "112210", "112211", "112212", "112220", "112221", "112222",
    ]

    /// The 9-cell target of counterexample 2's variant (row-major).
    static let reachVariantTarget: String = "0.-2 2.-2 -2.0 0.0 1.0 0.1 1.1 -2.2 -1.3"

    /// The 15-cell target of counterexample 3's variant (row-major; both twins `0.-1` and `-1.0` included).
    static let twinsVariantTarget: String = "0.-3 1.-3 -1.-2 1.-2 -1.-1 0.-1 2.-1 -1.0 0.0 1.1 2.1 -2.2 1.2 -1.3 0.3"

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

    /// The constraint-form values of `rule`: the free dials' values in order.
    static func values(_ level: Level, _ rule: Rule) -> [Int] {
        var result: [Int] = []
        for dial in level.freeDials where dial >= 0 && dial < rule.dials.count { result.append(rule.dials[dial]) }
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

    /// The final ice of `rule` by the independent evaluation (the last plain frame).
    static func plainFinalIce(_ level: Level, _ rule: Rule) -> [Cell] {
        Plain.frames(level, rule.dials).last ?? []
    }

    /// Breadth-first search over `moves` / `applied` from the start: the rules in visit order, each reachable rule's
    /// depth and the number of shortest edit sequences reaching it.
    static func shortestPaths(_ level: Level) -> (order: [Rule], depths: [Rule: Int], paths: [Rule: Int]) {
        let start: Rule = level.startRule
        var order: [Rule] = [start]
        var depths: [Rule: Int] = [start: 0]
        var paths: [Rule: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let state: Rule = order[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for edit in Mould.moves(level, state) {
                guard let next = Mould.applied(level, state, edit) else {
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

    /// Checks every rule of `level` (the fixtures' `allRules`): the physical judgement's text equals the independent
    /// judgement and the readout's; the readout's cells and frames equal the independent ones; `judge` is `impossible`
    /// exactly on a certified level; `rule(values:)` round-trips; the full-prefix `firstViolation` follows the contract
    /// and `violates` is true exactly for the failing conditions (read from the independent final ice). Returns the
    /// rules with their physical judgements, in `allRules` order.
    static func judged(_ level: Level) -> [(rule: Rule, judgement: Judgement)] {
        var result: [(rule: Rule, judgement: Judgement)] = []
        var differences: Int = 0
        let plainCells: [Cell] = Plain.cells(level)
        let target: Set<Cell> = Set(level.target)
        for rule in Fixture.allRules(level) {
            let line: String = rule.line
            let physical: Judgement = Mould.physicalJudge(level, rule)
            let plain: String = Plain.judgeText(level, rule.dials)
            let readout: SnowflakeFoundryReadout = Mould.readout(level, rule)
            if physical.canonicalText != plain || readout.judgement != physical {
                differences += 1
                Issue.record("\(line): \(physical.canonicalText) against \(plain)")
            }
            if readout.cells != plainCells || readout.frames != Plain.frames(level, rule.dials) {
                differences += 1
                Issue.record("\(line): cells or frames differ from the independent evaluation")
            }
            let judgement: Judgement = Mould.judge(level, rule)
            let expectedJudgement: Judgement = level.certifiedImpossible ? .impossible : physical
            #expect(judgement == expectedJudgement, "\(line)")
            let values: [Int] = Self.values(level, rule)
            #expect(Mould.rule(level, values: values) == rule, "\(line)")
            #expect(Mould.firstViolation(level, prefix: values) == Self.expectedViolation(physical), "\(line)")
            // A full prefix violates every constraint whose condition fails (contract §Constraint form), each read
            // here from the independent final ice, not only the first one the judgement reports.
            let ice: Set<Cell> = Set(Self.plainFinalIce(level, rule))
            var missing: Bool = false
            for cell in level.target where !ice.contains(cell) { missing = true }
            var excess: Bool = false
            for cell in ice where !target.contains(cell) { excess = true }
            let conditions: [Bool] = [missing, excess]
            #expect(Mould.constraintCount(level) == conditions.count)
            for constraint in 0..<conditions.count {
                let violates: Bool = Mould.violates(level, prefix: values, constraint: constraint)
                #expect(violates == conditions[constraint], "\(line) constraint \(constraint)")
            }
            result.append((rule: rule, judgement: physical))
        }
        #expect(differences == 0, "\(level.id)")
        return result
    }

    /// How often each judgement text occurs, by the kernel and, separately, by the independent evaluation; the two
    /// tallies are compared and the kernel's is returned.
    static func tally(_ level: Level, _ judgements: [(rule: Rule, judgement: Judgement)]) -> [String: Int] {
        var kernel: [String: Int] = [:]
        var plain: [String: Int] = [:]
        for entry in judgements {
            kernel[entry.judgement.canonicalText, default: 0] += 1
            plain[Plain.judgeText(level, entry.rule.dials), default: 0] += 1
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

    /// The lines of the rules whose physical judgement is solved, ascending.
    static func solvedLines(_ judgements: [(rule: Rule, judgement: Judgement)]) -> [String] {
        var result: [String] = []
        for entry in judgements where Self.isSolved(entry.judgement) { result.append(entry.rule.line) }
        result.sort()
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest): the kernel's
    /// `firstViolation` equals the contract's reading of the independent judgement on each; returns the assignments
    /// that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Mould.domainSizes(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var disagreements: Int = 0
        while true {
            let kernel: Int? = Mould.firstViolation(level, prefix: values)
            if let rule = Mould.rule(level, values: values) {
                let plain: Int? = Self.plainViolation(Plain.judgeText(level, rule.dials))
                if kernel != plain {
                    disagreements += 1
                    let kernelText: String = String(describing: kernel)
                    let plainText: String = String(describing: plain)
                    Issue.record("\(values): kernel \(kernelText), independent \(plainText)")
                }
            } else {
                disagreements += 1
                Issue.record("\(values): no rule")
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

    /// An exhaustive `ProductSearch` with the constraint form `Mould.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Mould.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Mould.firstViolation(level, prefix: prefix) },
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
                Mould.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let rule = Mould.rule(level, values: values) else { return false }
                return Self.isSolved(Mould.physicalJudge(level, rule))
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

    /// The lines of the rules a search's solutions name, in search order.
    static func lines(_ level: Level, _ solutions: [[Int]]) -> [String] {
        var result: [String] = []
        for values in solutions { result.append(Mould.rule(level, values: values)?.line ?? "?") }
        return result
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [SnowflakeFoundryAction]) -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    /// The re-validated copy of `level` with `target` and the start dials `start`; nil (with an issue recorded) when
    /// the fixtures refuse it.
    static func variant(_ level: Level, target: String, start: [Int]) -> Level? {
        do {
            return try Fixture.variant(level, target: Self.cells(target), start: start)
        } catch {
            Issue.record("the variant of \(level.id) with target \(target) was refused: \(error)")
            return nil
        }
    }

    /// The lines of the rules of `level` whose kernel physical judgement is solved, ascending; each judgement
    /// compared with the independent one, and the list compared with an exhaustive `ProductSearch`.
    static func solvingLines(_ level: Level) throws -> [String] {
        var result: [String] = []
        let rules: [Rule] = Fixture.allRules(level)
        #expect(rules.count == Self.ruleCount, "\(level.id)")
        for rule in rules {
            let physical: Judgement = Mould.physicalJudge(level, rule)
            #expect(physical.canonicalText == Plain.judgeText(level, rule.dials), "\(rule.line)")
            if Self.isSolved(physical) { result.append(rule.line) }
        }
        result.sort()
        let search: SearchResult = try Self.searchAndVerify(level)
        #expect(Self.lines(level, search.solutions).sorted() == result, "\(level.id)")
        return result
    }

    // MARK: - r03-g24-fx-small

    @Test func smallFixtureStartIsMissingWithTwelveMoves() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.id == "r03-g24-fx-small")
        #expect(!level.certifiedImpossible)
        let start: Rule = level.startRule
        #expect(start.line == "100220")
        #expect(Mould.moves(level, start).count == 12)
        #expect(Mould.judge(level, start) == .missing(Cell(q: 1, r: -2)))
        #expect(Mould.physicalJudge(level, start).canonicalText == "missing:1.-2")
        #expect(Plain.judgeText(level, start.dials) == "missing:1.-2")
        let play: Play = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:missing:1.-2")
        #expect(!play.outcome.hasEnded)
    }

    @Test func smallFixtureSolvesExactlyOneOfSevenHundredTwentyNineRules() throws {
        let level: Level = try Fixture.fxSmall()
        let judgements: [(rule: Rule, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.ruleCount)
        let expectedKinds: [String: Int] = ["missing": 706, "excess": 22, "solved": 1]
        #expect(Self.kinds(Self.tally(level, judgements)) == expectedKinds)
        #expect(Self.solvedLines(judgements) == ["112021"])
    }

    @Test func smallFixtureFewestEditsIsFourWithTwentyFourShortestSequences() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        let search: (order: [Rule], depths: [Rule: Int], paths: [Rule: Int]) = Self.shortestPaths(level)
        #expect(search.order.count == Self.ruleCount)
        var farthest: Int = 0
        var within: [Int] = Array(repeating: 0, count: 7)
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            for limit in 0..<within.count where depth <= limit { within[limit] += 1 }
        }
        #expect(farthest == 6)
        // Cumulative, the start included: the start plus its 12 moves is 13.
        let expectedWithin: [Int] = [1, 13, 73, 233, 473, 665, 729]
        #expect(within == expectedWithin)
        let solution: Rule = Rule(dials: [1, 1, 2, 0, 2, 1])
        #expect(solution.line == "112021")
        #expect(search.depths[solution] == 4)
        #expect(search.paths[solution] == 24)
        // The witness: k2 → 1, k3 → 2, k4 → 0, k6 → 1; then commit.
        let play: Play = Self.played(level, [
            .set(dial: "k2", value: 1, tick: 1), .set(dial: "k3", value: 2, tick: 2),
            .set(dial: "k4", value: 0, tick: 3), .set(dial: "k6", value: 1, tick: 4),
            .commit(tick: 5)])
        #expect(play.rule.line == "112021")
        #expect(play.edits == 4)
        #expect(play.outcome.canonicalText == "solved")
        #expect(play.outcome.hasEnded)
    }

    @Test func smallFixtureProductSearchFindsExactlyTheSolution() throws {
        let level: Level = try Fixture.fxSmall()
        let sizes: [Int] = [3, 3, 3, 3, 3, 3]
        #expect(Mould.domainSizes(level) == sizes)
        #expect(Mould.constraintCount(level) == 2)
        #expect(level.freeDials == [0, 1, 2, 3, 4, 5])
        let result: SearchResult = try Self.searchAndVerify(level)
        let expected: [[Int]] = [[1, 1, 2, 0, 2, 1]]
        #expect(result.solutions == expected)
        #expect(Mould.rule(level, values: [1, 1, 2, 0, 2, 1])?.line == "112021")
        // Work units and dead ends: read from the first run (model: "work 25 dead 0:10,1:6 entries 17").
        let text: String = Self.searchText(result)
        print("SnowflakeFoundryCounterexampleTests fx-small search: \(text)")
        checkPin("search-fx-small", text, Self.pinnedSearchSmall)
    }

    // MARK: - Counterexample 1: symmetry (SC-R03G2401-007)

    @Test func symmetryFailsEveryRule() throws {
        let level: Level = try Fixture.cxSymmetry()
        #expect(level.id == "r03-g24-cx-symmetry")
        #expect(level.certifiedImpossible)
        #expect(Mould.domainSizes(level) == [3, 3, 3, 3, 3, 3])
        #expect(level.startRule.line == "100000")
        #expect(Mould.moves(level, level.startRule).count == 12)
        #expect(Plain.cells(level).count == 19)
        let judgements: [(rule: Rule, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.ruleCount)
        #expect(Self.solvedLines(judgements).isEmpty)
        let expectedTally: [String: Int] = ["missing:1.0": 612, "excess:0.-2": 117]
        #expect(Self.tally(level, judgements) == expectedTally)
    }

    @Test func symmetryFinalIceIsUnchangedByRotation() throws {
        let level: Level = try Fixture.cxSymmetry()
        var checked: Int = 0
        for rule in Fixture.allRules(level) {
            let ice: [Cell] = Mould.readout(level, rule).finalIce
            let iceSet: Set<Cell> = Set(ice)
            var rotated: Set<Cell> = []
            for cell in ice { rotated.insert(cell.rotated()) }
            #expect(rotated == iceSet, "\(rule.line)")
            // The independent final ice agrees and is symmetric too.
            let plain: [Cell] = Self.plainFinalIce(level, rule)
            #expect(plain == ice, "\(rule.line)")
            var plainRotated: Set<Cell> = []
            for cell in plain { plainRotated.insert(Cell(q: -cell.r, r: cell.q + cell.r)) }
            #expect(plainRotated == Set(plain), "\(rule.line)")
            checked += 1
        }
        #expect(checked == Self.ruleCount)
    }

    @Test func symmetryProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try Fixture.cxSymmetry()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        // Model: "work 10 dead 0:2,1:5 entries 7".
        let text: String = Self.searchText(result)
        print("SnowflakeFoundryCounterexampleTests cx-symmetry search: \(text)")
        checkPin("search-cx-symmetry", text, Self.pinnedSearchSymmetry)
    }

    @Test func counterexamplesCommitReportsImpossible() throws {
        let levels: [Level] = [try Fixture.cxSymmetry(), try Fixture.cxReach(), try Fixture.cxTwins()]
        let startTexts: [String] = ["excess:0.-2", "missing:0.-3", "missing:-1.0"]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let start: Rule = level.startRule
            #expect(level.certifiedImpossible, "\(level.id)")
            #expect(Mould.judge(level, start) == .impossible, "\(level.id)")
            #expect(Mould.physicalJudge(level, start).canonicalText == startTexts[index], "\(level.id)")
            #expect(Plain.judgeText(level, start.dials) == startTexts[index], "\(level.id)")
            let play: Play = Self.played(level, [.commit(tick: 1)])
            #expect(play.outcome.canonicalText == "impossible", "\(level.id)")
            #expect(play.outcome.hasEnded, "\(level.id)")
            // `certifiedImpossible` is not a constraint: the start's full prefix fails on its physical judgement.
            let values: [Int] = Self.values(level, start)
            let expected: Int? = Self.expectedViolation(Mould.physicalJudge(level, start))
            #expect(Mould.firstViolation(level, prefix: values) == expected, "\(level.id)")
            // An ended level refuses every further action.
            var ended: Play = play
            let after: Result<Play.Outcome, ActionRejected> = ended.apply(.commit(tick: 2))
            #expect(after == .failure(ActionRejected(reason: .levelEnded)), "\(level.id)")
            #expect(ended == play, "\(level.id)")
        }
    }

    @Test func symmetryVariantWithASixFoldTargetSolvesThirty() throws {
        let level: Level = try Fixture.cxSymmetry()
        #expect(Self.cells(Self.symmetryVariantTarget).count == 13)
        guard let copy = Self.variant(level, target: Self.symmetryVariantTarget, start: [1, 0, 0, 0, 0, 0]) else {
            return
        }
        #expect(!copy.certifiedImpossible)
        #expect(copy.target.count == 13)
        #expect(Mould.physicalJudge(copy, copy.startRule).canonicalText == "missing:1.-2")
        #expect(try Self.solvingLines(copy) == Self.symmetryVariantSolutions)
    }

    // MARK: - Counterexample 2: reach

    @Test func reachLeavesEveryRuleMissingTheFarCell() throws {
        let level: Level = try Fixture.cxReach()
        #expect(level.id == "r03-g24-cx-reach")
        #expect(level.certifiedImpossible)
        #expect(level.ticks == 2)
        #expect(level.startRule.line == "100220")
        #expect(Mould.moves(level, level.startRule).count == 12)
        let judgements: [(rule: Rule, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.ruleCount)
        let expectedTally: [String: Int] = ["missing:0.-3": 729]
        #expect(Self.tally(level, judgements) == expectedTally)
        // The root itself is refuted: `0.-3` is surely empty whatever the dials (model: "work 1 dead 0:1 entries 1").
        #expect(Mould.firstViolation(level, prefix: []) == 0)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("SnowflakeFoundryCounterexampleTests cx-reach search: \(text)")
        checkPin("search-cx-reach", text, Self.pinnedSearchReach)
    }

    @Test func reachVariantSolvesNineWithTheLastTwoDialsFreeOfEffect() throws {
        let level: Level = try Fixture.cxReach()
        #expect(Self.cells(Self.reachVariantTarget).count == 9)
        guard let copy = Self.variant(level, target: Self.reachVariantTarget, start: [1, 0, 0, 2, 2, 0]) else {
            return
        }
        #expect(!copy.certifiedImpossible)
        #expect(Mould.physicalJudge(copy, copy.startRule).canonicalText == "missing:1.0")
        var expected: [String] = []
        for k5 in 0..<3 {
            for k6 in 0..<3 { expected.append("1221\(k5)\(k6)") }
        }
        let found: [String] = try Self.solvingLines(copy)
        #expect(found == expected)
        // k5 and k6 change nothing: all nine rules grow the same frames.
        let first: SnowflakeFoundryReadout = Mould.readout(copy, Rule(dials: [1, 2, 2, 1, 0, 0]))
        for k5 in 0..<3 {
            for k6 in 0..<3 {
                let readout: SnowflakeFoundryReadout = Mould.readout(copy, Rule(dials: [1, 2, 2, 1, k5, k6]))
                #expect(readout.frames == first.frames, "k5 \(k5) k6 \(k6)")
            }
        }
    }

    // MARK: - Counterexample 3: twins

    @Test func twinsShareTheirFateUnderEveryRule() throws {
        let level: Level = try Fixture.cxTwins()
        #expect(level.id == "r03-g24-cx-twins")
        #expect(level.certifiedImpossible)
        #expect(level.startRule.line == "100220")
        let judgements: [(rule: Rule, judgement: Judgement)] = Self.judged(level)
        #expect(judgements.count == Self.ruleCount)
        let expectedTally: [String: Int] = [
            "missing:-1.0": 476, "excess:1.-2": 108, "excess:0.-3": 114, "excess:1.-3": 4, "excess:-1.-1": 27,
        ]
        let tally: [String: Int] = Self.tally(level, judgements)
        #expect(tally == expectedTally)
        let expectedKinds: [String: Int] = ["missing": 476, "excess": 253]
        #expect(Self.kinds(tally) == expectedKinds)
        // `-1.0` and `0.-1` on the final ice: together under 253 rules, neither under 476, never one alone.
        let west: Cell = Cell(q: -1, r: 0)
        let south: Cell = Cell(q: 0, r: -1)
        var together: Int = 0
        var neither: Int = 0
        for entry in judgements {
            let ice: Set<Cell> = Set(Mould.readout(level, entry.rule).finalIce)
            let plain: Set<Cell> = Set(Self.plainFinalIce(level, entry.rule))
            #expect(ice == plain, "\(entry.rule.line)")
            #expect(ice.contains(west) == ice.contains(south), "\(entry.rule.line)")
            if ice.contains(west) && ice.contains(south) { together += 1 }
            if !ice.contains(west) && !ice.contains(south) { neither += 1 }
        }
        #expect(together == 253)
        #expect(neither == 476)
        // Model: "work 25 dead 0:8,1:9 entries 17".
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        let text: String = Self.searchText(result)
        print("SnowflakeFoundryCounterexampleTests cx-twins search: \(text)")
        checkPin("search-cx-twins", text, Self.pinnedSearchTwins)
    }

    @Test func twinsVariantWithBothTwinsSolvesExactlyOne() throws {
        let level: Level = try Fixture.cxTwins()
        let target: [Cell] = Self.cells(Self.twinsVariantTarget)
        #expect(target.count == 15)
        #expect(target.contains(Cell(q: -1, r: 0)))
        #expect(target.contains(Cell(q: 0, r: -1)))
        guard let copy = Self.variant(level, target: Self.twinsVariantTarget, start: [1, 0, 0, 2, 2, 0]) else {
            return
        }
        #expect(!copy.certifiedImpossible)
        #expect(Mould.physicalJudge(copy, copy.startRule).canonicalText == "missing:1.-2")
        #expect(try Self.solvingLines(copy) == ["120211"])
    }
}
