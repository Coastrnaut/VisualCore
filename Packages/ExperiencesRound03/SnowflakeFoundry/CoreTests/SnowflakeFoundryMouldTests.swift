// SnowflakeFoundryMouldTests — feature R03-G24-01 T-R03G2401-005 (US3; contract §SnowflakeFoundryMould, §Constraint
// form, §Malformed rules, §Texts; data-model.md §Mould and growth, §Judgement). The dial ids; the ring, the facet
// normals and the facets; the mould cells; every frame and judgement against the independent evaluation of
// `SnowflakeFoundryPlain` (a literal ring table, the six inequalities written out, its own synchronous growth) on
// every rule of the fixture, the three counterexamples, r03-g24-solo, r03-g24-locked, r03-g24-thaw and
// r03-g24-tight and on 100 rules of r03-g24-plain and r03-g24-wide from the linear congruential sequence (seed 1);
// the named judgements; the three-valued constraint form (exact on every full assignment of every fixed level, sound
// against a brute-force check written in this file on every prefix); the moves and their application; malformed
// rules; the readout hash; the judgement digest and the descriptions.
//
// Predictions of the independent model (research S7, .autonomy/private/lead-scripts/g2401, 2026-12-23):
// - r03-g24-fx-small: 29 mould cells; the start 100220 grows 2, 10, 15, 18, 18 cells (missing:1.-2); the solution
//   112021 grows 2, 12, 11, 24, 12 cells, the last equal to the target, 17 cells thawed. Physical judgements over
//   its 729 rules: 706 missing, 22 excess, 1 solved.
// - Prefixes / refuted prefixes / solutions of the constraint form: fx-small 1,093 / 1,084 / 1; cx-symmetry 1,093 /
//   1,090 / 0; cx-reach 1,093 / 1,093 / 0; cx-twins 1,093 / 1,085 / 0; locked 121 / 116 / 1; tight 1,093 / 1,079 /
//   2 (solo 1,084, plain 1,061, thaw 1,076, wide 1,066 refuted; not enumerated here).
// - Reachable rules: 729 on every level but r03-g24-locked (81); within 0 … 6 edits of the fixture start 1, 13, 73,
//   233, 473, 665, 729.
// - Readout hashes (research S7): fixture start 40487f8c…eab02e42f, solution 847bce93…f0cc239; judgement digests
//   fx-small 608376ff…, cx-symmetry 8c60b7e9…, cx-reach 7339d6e4…, cx-twins d45c4d7d…, solo a200d6f6…, locked
//   353aab77…, plain c2575b22…, thaw 78d2c4b4…, wide 22d66224…, tight 43bffb13….
//
// Pinning rule (tasks.md): a pinned value "RECORD" records an Issue through `checkPin`; the lead pins the value after
// two agreeing host runs, each compared with the prediction of research S7. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundryMouldTests {
    typealias Level = SnowflakeFoundryLevel
    typealias Mould = SnowflakeFoundryMould
    typealias F = SnowflakeFoundryFixtures
    typealias Plain = SnowflakeFoundryPlain
    typealias Cell = SnowflakeFoundryCell
    typealias Rule = SnowflakeFoundryRule
    typealias Edit = SnowflakeFoundryEdit
    typealias Judgement = SnowflakeFoundryJudgement

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g24-fx-small start 100220. "RECORD" until the lead pins the value printed
    /// by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "40487f8c109ad35128cc0a7444a35af32b53775ee0dbfd01a8ab901eab02e42f"

    /// The pinned readout hash of the r03-g24-fx-small solution 112021. "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "847bce93277ee72af6e6174f8c0990a8a857ad41f5a9b95441f4df86af0cc239"

    /// The pinned judgement digests of every fixed level, by level id. "RECORD" likewise.
    static let pinnedDigests: [String: String] = [
        "r03-g24-fx-small":
            "608376ff7389023c798af8caff287b1768a043683e94fd9a1b1052a1c0037350",
        "r03-g24-cx-symmetry":
            "8c60b7e993f1e5cae3f8a6cd02837c85f1788c72c656a0019c2ece84aa3ec73e",
        "r03-g24-cx-reach":
            "7339d6e4c948c0a9797b1d9b4bc12c0b41487ae3350af30cdbf21536676b4490",
        "r03-g24-cx-twins":
            "d45c4d7d34cd2425cc9efbefc0162218f8b16b39b8989ae930744494445a8ebc",
        "r03-g24-solo":
            "a200d6f6169790bf6d3a77e9b9cbd5bfc3146f9d20f9d3d6f79dcf594f5bb35e",
        "r03-g24-locked":
            "353aab7725e258fc8e3fc510750cebaa9ce7882a35cfd09b62161872259315ba",
        "r03-g24-plain":
            "c2575b22ee9b632a87c17eace19cfda99b2aa2cc481d96113f27787534404d15",
        "r03-g24-thaw":
            "78d2c4b43ba26972e6a040a8c5b3618bed40d4cec2cc1887110fb6f6df8ab120",
        "r03-g24-wide":
            "22d662245c612f0d65971056046faf9715a0049c63aec675f8eda4ef57fe381d",
        "r03-g24-tight":
            "43bffb13b24e323d2688900ee4b78ab2e3a6f61e6322904b924f4ef56d44e415",
    ]

    /// The readout text of the fixture's start 100220, exactly as the independent model prints it.
    static let startText: String = "mould 2,3,3,2,3,3\n"
        + "seeds 0.0;1.1\n"
        + "ticks 4\n"
        + "rule 100220\n"
        + "frame 0 0.0;1.1\n"
        + "frame 1 0.-1;1.-1;-1.0;0.0;2.0;-1.1;1.1;2.1;0.2;1.2\n"
        + "frame 2 0.-2;2.-2;0.-1;1.-1;-2.0;-1.0;0.0;2.0;-1.1;1.1;2.1;-2.2;0.2;1.2;-1.3\n"
        + "frame 3 0.-3;1.-3;2.-3;-1.-2;0.-2;2.-2;-2.-1;1.-1;-2.0;0.0;2.0;-1.1;1.1;2.1;-2.2;0.2;1.2;-1.3\n"
        + "frame 4 0.-3;1.-3;2.-3;-1.-2;0.-2;2.-2;-2.-1;1.-1;-2.0;0.0;2.0;-1.1;1.1;2.1;-2.2;0.2;1.2;-1.3\n"
        + "target 1.-3;-1.-2;1.-2;-1.-1;0.0;2.0;-2.1;0.1;1.1;-1.2;0.2;0.3\n"
        + "judgement missing:1.-2\n"

    /// The frames of the fixture's solution 112021 over ticks 0 … 4, as the independent model prints them.
    static let solutionFrames: [String] = [
        "0.0;1.1",
        "0.-1;1.-1;-1.0;0.0;1.0;2.0;-1.1;0.1;1.1;2.1;0.2;1.2",
        "0.-2;1.-2;2.-2;-1.-1;-2.0;0.0;-2.1;1.1;-2.2;-1.3;0.3",
        "0.-3;1.-3;2.-3;-1.-2;0.-2;1.-2;2.-2;-2.-1;-1.-1;2.-1;-2.0;0.0;1.0;2.0;-2.1;0.1;1.1;2.1;-2.2;-1.2;1.2;-2.3;"
            + "-1.3;0.3",
        "1.-3;-1.-2;1.-2;-1.-1;0.0;2.0;-2.1;0.1;1.1;-1.2;0.2;0.3",
    ]

    /// The fixture's 29 mould cells, row-major, as the independent model prints them.
    static let fixtureCells: String = "0.-3;1.-3;2.-3;-1.-2;0.-2;1.-2;2.-2;-2.-1;-1.-1;0.-1;1.-1;2.-1;-2.0;-1.0;0.0;"
        + "1.0;2.0;-2.1;-1.1;0.1;1.1;2.1;-2.2;-1.2;0.2;1.2;-2.3;-1.3;0.3"

    /// The ids of the ten fixed levels, in data-model order.
    static let levelIDs: [String] = ["r03-g24-fx-small", "r03-g24-cx-symmetry", "r03-g24-cx-reach",
                                     "r03-g24-cx-twins", "r03-g24-solo", "r03-g24-locked", "r03-g24-plain",
                                     "r03-g24-thaw", "r03-g24-wide", "r03-g24-tight"]

    /// The physical judgement kinds (missing, excess, solved) over every rule of the eight enumerated levels, from
    /// the model (data-model.md §Fixed levels).
    static let everyRuleKinds: [String: [Int]] = [
        "r03-g24-fx-small": [706, 22, 1], "r03-g24-cx-symmetry": [612, 117, 0], "r03-g24-cx-reach": [729, 0, 0],
        "r03-g24-cx-twins": [476, 253, 0], "r03-g24-solo": [636, 92, 1], "r03-g24-locked": [65, 15, 1],
        "r03-g24-thaw": [702, 26, 1], "r03-g24-tight": [657, 70, 2],
    ]

    /// The solving rules of every fixed level, from the model (none on the three counterexamples).
    static let solutions: [String: [String]] = [
        "r03-g24-fx-small": ["112021"], "r03-g24-cx-symmetry": [], "r03-g24-cx-reach": [], "r03-g24-cx-twins": [],
        "r03-g24-solo": ["100122"], "r03-g24-locked": ["100102"], "r03-g24-plain": ["100121", "120121"],
        "r03-g24-thaw": ["102122"], "r03-g24-wide": ["112021"], "r03-g24-tight": ["110220", "111220"],
    ]

    /// Prefixes and refuted prefixes of the constraint form on the six enumerated levels, from the model.
    static let prefixCounts: [String: [Int]] = [
        "r03-g24-fx-small": [1_093, 1_084], "r03-g24-cx-symmetry": [1_093, 1_090], "r03-g24-cx-reach": [1_093, 1_093],
        "r03-g24-cx-twins": [1_093, 1_085], "r03-g24-locked": [121, 116], "r03-g24-tight": [1_093, 1_079],
    ]

    /// Colour words that must never appear as whole words in a description.
    static let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white",
                                    "black", "gold", "silver", "amber", "violet", "pink", "grey", "gray", "indigo"]

    // MARK: Independent helpers

    /// The fixed level with `id`, from the fixtures.
    static func level(_ id: String) throws -> Level {
        for level in try F.all() where level.id == id { return level }
        Issue.record("no fixed level \(id)")
        return try F.fxSmall()
    }

    /// The rule written as six digits ("112021").
    static func rule(_ line: String) -> Rule {
        var dials: [Int] = []
        for character in line {
            if let value = Int(String(character)) { dials.append(value) }
        }
        return Rule(dials: dials)
    }

    /// The digits of `dials` written here, dial 0 first.
    static func line(_ dials: [Int]) -> String {
        var text: String = ""
        for value in dials { text += String(value) }
        return text
    }

    /// The cell written as "q.r".
    static func cell(_ text: String) -> Cell {
        let parts: [Substring] = text.split(separator: ".")
        let q: Int = parts.count == 2 ? Int(parts[0]) ?? 0 : 0
        let r: Int = parts.count == 2 ? Int(parts[1]) ?? 0 : 0
        return Cell(q: q, r: r)
    }

    /// The cells written as "q.r" joined by ";" ("" for none).
    static func cells(_ text: String) -> [Cell] {
        var result: [Cell] = []
        for part in text.split(separator: ";") { result.append(Self.cell(String(part))) }
        return result
    }

    /// The cells as "q.r" joined by ";", written here.
    static func cellsText(_ cells: [Cell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append(String(cell.q) + "." + String(cell.r)) }
        return parts.joined(separator: ";")
    }

    /// True when `cells` is strictly increasing row-major (r, then q), compared here.
    static func isRowMajor(_ cells: [Cell]) -> Bool {
        guard cells.count > 1 else { return true }
        for index in 1..<cells.count {
            let before: Cell = cells[index - 1]
            let after: Cell = cells[index]
            let increasing: Bool = before.r < after.r || (before.r == after.r && before.q < after.q)
            if !increasing { return false }
        }
        return true
    }

    /// The free dials of `level` written here: dials 0 … 5 not locked, in order.
    static func plainFree(_ level: Level) -> [Int] {
        var free: [Int] = []
        for dial in 0..<6 where !level.locked.contains(dial) { free.append(dial) }
        return free
    }

    /// The full rule of `values` for the free dials in order, locked dials as stored.
    static func full(_ level: Level, _ values: [Int]) -> Rule {
        var dials: [Int] = level.dials
        let free: [Int] = Self.plainFree(level)
        for index in 0..<min(free.count, values.count) { dials[free[index]] = values[index] }
        return Rule(dials: dials)
    }

    /// The values of the free dials of a well-formed `rule`, in order.
    static func values(_ level: Level, _ rule: Rule) -> [Int] {
        var result: [Int] = []
        for dial in Self.plainFree(level) where dial < rule.dials.count { result.append(rule.dials[dial]) }
        return result
    }

    /// A malformed rule's dials as they act (contract §Malformed rules): missing dials 0, values outside 0 … 2 as 0,
    /// extra dials dropped.
    static func normalized(_ dials: [Int]) -> [Int] {
        var result: [Int] = []
        for index in 0..<6 {
            let value: Int = index < dials.count ? dials[index] : 0
            result.append(value >= 0 && value <= 2 ? value : 0)
        }
        return result
    }

    /// Every vector of `length` values 0 … 2 in lexicographic order (the last entry fastest); one empty vector for 0.
    static func vectors(length: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: length)
        while true {
            result.append(current)
            var position: Int = length - 1
            while position >= 0 && current[position] == 2 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// The judgement `judge` gives in the independent evaluation: "impossible" on a certified level, else physical.
    static func plainVerdict(_ level: Level, _ rule: Rule) -> String {
        level.certifiedImpossible ? "impossible" : Plain.judgeText(level, rule.dials)
    }

    /// The constraint flags (missing, excess) of a full rule from the independent final frame: some target cell not
    /// ice; some ice cell not a target cell.
    static func plainFlags(_ level: Level, _ rule: Rule) -> (missing: Bool, excess: Bool) {
        let final: Set<Cell> = Set(Plain.frames(level, rule.dials).last ?? [])
        let target: Set<Cell> = Set(level.target)
        var missing: Bool = false
        var excess: Bool = false
        for cell in target where !final.contains(cell) { missing = true }
        for cell in final where !target.contains(cell) { excess = true }
        return (missing, excess)
    }

    /// The moves written here: every free dial in order, values 0 … 2 with the current one skipped.
    static func plainMoves(_ level: Level, _ rule: Rule) -> [Edit] {
        var moves: [Edit] = []
        for dial in Self.plainFree(level) {
            for value in 0..<3 where value != rule.dials[dial] { moves.append(Edit(dial: dial, value: value)) }
        }
        return moves
    }

    /// `rule` with `edit` applied, written here.
    static func plainApplied(_ rule: Rule, _ edit: Edit) -> Rule {
        var dials: [Int] = rule.dials
        dials[edit.dial] = edit.value
        return Rule(dials: dials)
    }

    /// The readout text of contract §Texts written from the independent frames and judgement.
    static func readoutText(_ level: Level, _ rule: Rule) -> String {
        var mould: [String] = []
        for value in level.mould { mould.append(String(value)) }
        var text: String = "mould " + mould.joined(separator: ",") + "\n"
        text += "seeds " + Self.cellsText(level.seeds) + "\n"
        text += "ticks " + String(level.ticks) + "\n"
        text += "rule " + Self.line(rule.dials) + "\n"
        let frames: [[Cell]] = Plain.frames(level, rule.dials)
        for tick in 0..<frames.count { text += "frame " + String(tick) + " " + Self.cellsText(frames[tick]) + "\n" }
        text += "target " + Self.cellsText(level.target) + "\n"
        text += "judgement " + Plain.judgeText(level, rule.dials) + "\n"
        return text
    }

    /// The digest text of a plain breadth-first walk from the start ("<line> <physical judgement>" + LF per rule,
    /// successors the plain moves in order), the count of rules and the count within each distance 0 … 6.
    static func plainDigestText(_ level: Level) -> (text: String, states: Int, within: [Int]) {
        let start: Rule = Rule(dials: level.dials)
        var distance: [Rule: Int] = [start: 0]
        var queue: [Rule] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let rule: Rule = queue[head]
            head += 1
            text += Self.line(rule.dials) + " " + Plain.judgeText(level, rule.dials) + "\n"
            for edit in Self.plainMoves(level, rule) {
                let next: Rule = Self.plainApplied(rule, edit)
                guard distance[next] == nil else { continue }
                distance[next] = (distance[rule] ?? 0) + 1
                queue.append(next)
            }
        }
        var within: [Int] = []
        for limit in 0...6 {
            var count: Int = 0
            for value in distance.values where value <= limit { count += 1 }
            within.append(count)
        }
        return (text, queue.count, within)
    }

    /// The number of differences between the kernel and the independent evaluation at a well-formed `rule`: the
    /// frames (`frames` and the readout), the readout's cells, target, final ice and judgement, `physicalJudge` and
    /// `judge`.
    static func mismatches(_ level: Level, _ rule: Rule) -> Int {
        var count: Int = 0
        let plain: [[Cell]] = Plain.frames(level, rule.dials)
        if plain.count != level.ticks + 1 { count += 1 }
        if Mould.frames(level, rule) != plain { count += 1 }
        let readout: SnowflakeFoundryReadout = Mould.readout(level, rule)
        if readout.frames != plain { count += 1 }
        if readout.cells != Plain.cells(level) { count += 1 }
        if readout.target != level.target { count += 1 }
        if readout.finalIce != (plain.last ?? []) { count += 1 }
        let physical: String = Plain.judgeText(level, rule.dials)
        if readout.judgement.canonicalText != physical { count += 1 }
        if Mould.physicalJudge(level, rule).canonicalText != physical { count += 1 }
        if Mould.judge(level, rule).canonicalText != Self.plainVerdict(level, rule) { count += 1 }
        return count
    }

    /// The whole words of `text` (split on every non-letter).
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: { !$0.isLetter }).map { String($0) }
    }

    /// The non-negative integers written in `text` (split on every non-digit; a sign is dropped).
    static func numbers(_ text: String) -> [Int] {
        var result: [Int] = []
        for part in text.split(whereSeparator: { !$0.isNumber }) {
            if let value = Int(part) { result.append(value) }
        }
        return result
    }

    // MARK: Ids

    @Test func dialIDsRoundTripAndRefuseNonCanonicalText() {
        for dial in 0..<6 {
            let expected: String = "k" + String(dial + 1)
            #expect(Mould.dialID(dial) == expected, "dial \(dial)")
            #expect(Mould.dial(id: expected) == dial, "\(expected) round-trips")
        }
        #expect(Mould.dialID(6) == nil, "dial 6")
        #expect(Mould.dialID(-1) == nil, "dial −1")
        let refused: [String] = ["k0", "k7", "k01", "K1", "k", "k-1", "x", "", " k1", "k1 ", "kk1", "k+1"]
        for text in refused { #expect(Mould.dial(id: text) == nil, "\(text) is refused") }
    }

    // MARK: Ring, facets and cells

    @Test func ringAndNormalsEqualTheLiteralTables() {
        let ring: [(Int, Int)] = [(1, 0), (0, 1), (-1, 1), (-1, 0), (0, -1), (1, -1)]
        let normals: [(Int, Int)] = [(1, 0), (1, 1), (0, 1), (-1, 0), (-1, -1), (0, -1)]
        #expect(Mould.ring.count == 6 && Mould.normals.count == 6, "six of each")
        guard Mould.ring.count == 6 && Mould.normals.count == 6 else { return }
        for index in 0..<6 {
            #expect(Mould.ring[index].dq == ring[index].0 && Mould.ring[index].dr == ring[index].1, "ring \(index)")
            let normal: (a: Int, b: Int) = Mould.normals[index]
            #expect(normal.a == normals[index].0 && normal.b == normals[index].1, "normal \(index)")
        }
        let expected: [Cell] = [Cell(q: 1, r: 0), Cell(q: 0, r: 1), Cell(q: -1, r: 1), Cell(q: -1, r: 0),
                                Cell(q: 0, r: -1), Cell(q: 1, r: -1)]
        #expect(Mould.neighbours(Cell(q: 0, r: 0)) == expected, "the neighbours of 0.0 in ring order")
        let shifted: [Cell] = [Cell(q: 2, r: -2), Cell(q: 1, r: -1), Cell(q: 0, r: -1), Cell(q: 0, r: -2),
                               Cell(q: 1, r: -3), Cell(q: 2, r: -3)]
        #expect(Mould.neighbours(Cell(q: 1, r: -2)) == shifted, "the neighbours of 1.-2 in ring order")
    }

    @Test func facetsEqualTheLiteralPlanes() throws {
        let small: Level = try F.fxSmall()
        let facets: [HalfSpace] = Mould.facets(small)
        let planes: [(Int, Int, Int)] = [(1, 0, 3), (1, 1, 4), (0, 1, 4), (-1, 0, 3), (-1, -1, 4), (0, -1, 4)]
        #expect(facets.count == 6, "six facets")
        for index in 0..<min(facets.count, planes.count) {
            let plane: HalfSpace = facets[index]
            #expect(Int(plane.a) == planes[index].0 && Int(plane.b) == planes[index].1, "facet \(index) normal")
            #expect(Int(plane.d) == planes[index].2, "facet \(index) offset d + 1")
            #expect(plane.c == 0, "facet \(index) lies in the plane z = 0")
        }
        let normals: [(Int, Int)] = [(1, 0), (1, 1), (0, 1), (-1, 0), (-1, -1), (0, -1)]
        for level in try F.all() {
            let kernel: [HalfSpace] = Mould.facets(level)
            #expect(kernel.count == 6, "\(level.id) facet count")
            for index in 0..<min(kernel.count, 6) {
                let plane: HalfSpace = kernel[index]
                let sameNormal: Bool = Int(plane.a) == normals[index].0 && Int(plane.b) == normals[index].1
                let sameOffset: Bool = Int(plane.d) == level.mould[index] + 1 && plane.c == 0
                #expect(sameNormal && sameOffset, "\(level.id) facet \(index)")
            }
        }
    }

    @Test func mouldCellsEqualTheIndependentEvaluation() throws {
        let ids: [String] = ["r03-g24-fx-small", "r03-g24-cx-symmetry", "r03-g24-plain", "r03-g24-wide"]
        let counts: [Int] = [29, 19, 37, 127]
        for index in 0..<ids.count {
            let level: Level = try Self.level(ids[index])
            #expect(Mould.cells(level).count == counts[index], "\(level.id) cell count")
        }
        let small: Level = try F.fxSmall()
        #expect(Mould.cells(small) == Self.cells(Self.fixtureCells), "the fixture's cells, row-major")
        for level in try F.all() {
            let kernel: [Cell] = Mould.cells(level)
            #expect(kernel == Plain.cells(level), "\(level.id): equal to the independent evaluation")
            #expect(Self.isRowMajor(kernel), "\(level.id): strictly row-major")
            let plain: Set<Cell> = Set(Plain.cells(level))
            var different: Int = 0
            for r in -8...8 {
                for q in -8...8 where Mould.contains(level, Cell(q: q, r: r)) != plain.contains(Cell(q: q, r: r)) {
                    different += 1
                }
            }
            #expect(different == 0, "\(level.id): contains on every cell of the box −8 … 8")
        }
    }

    // MARK: Frames

    /// Every rule of `id` (from `allRules`) against the independent evaluation, with the judgement kinds.
    @Test(arguments: ["r03-g24-fx-small", "r03-g24-cx-symmetry", "r03-g24-cx-reach", "r03-g24-cx-twins",
                      "r03-g24-solo", "r03-g24-locked", "r03-g24-thaw", "r03-g24-tight"])
    func everyRuleMatchesTheIndependentEvaluation(id: String) throws {
        let level: Level = try Self.level(id)
        let every: [Rule] = F.allRules(level)
        let expectedCount: Int = id == "r03-g24-locked" ? 81 : 729
        #expect(every.count == expectedCount, "\(id) rules")
        #expect(Set(every).count == every.count, "\(id) rules are distinct")
        var count: Int = 0
        var tally: [Int] = [0, 0, 0]
        for rule in every {
            count += Self.mismatches(level, rule)
            let text: String = Mould.physicalJudge(level, rule).canonicalText
            if text.hasPrefix("missing:") { tally[0] += 1 }
            if text.hasPrefix("excess:") { tally[1] += 1 }
            if text == "solved" { tally[2] += 1 }
        }
        #expect(count == 0, "\(id): frames and judgements equal the independent evaluation")
        #expect(tally == (Self.everyRuleKinds[id] ?? []), "\(id) judgement kinds")
    }

    @Test func pseudoRandomRulesOfPlainAndWideMatchTheIndependentEvaluation() throws {
        let plain: Level = try F.plain()
        let wide: Level = try F.wide()
        #expect(Mould.cells(wide).count == 127 && wide.ticks == 8, "127 cells, 8 ticks")
        // Judgement kinds (missing, excess, solved) of the 100 rules on each level, from the model.
        let levels: [(level: Level, kinds: [Int])] = [(plain, [96, 4, 0]), (wide, [97, 2, 1])]
        for entry in levels {
            var generator: SnowflakeFoundryLCG = SnowflakeFoundryLCG(seed: 1)
            var count: Int = 0
            var distinct: Set<Rule> = []
            var tally: [Int] = [0, 0, 0]
            for _ in 0..<100 {
                var dials: [Int] = []
                for _ in 0..<6 { dials.append(generator.next(below: 3)) }
                let rule: Rule = Rule(dials: dials)
                distinct.insert(rule)
                count += Self.mismatches(entry.level, rule)
                let text: String = Plain.judgeText(entry.level, dials)
                if text.hasPrefix("missing:") { tally[0] += 1 }
                if text.hasPrefix("excess:") { tally[1] += 1 }
                if text == "solved" { tally[2] += 1 }
            }
            #expect(count == 0, "\(entry.level.id): 100 rules from the LCG (seed 1)")
            #expect(distinct.count == 93, "\(entry.level.id): 93 distinct rules (the model)")
            #expect(tally == entry.kinds, "\(entry.level.id) judgement kinds")
        }
        for level in try F.all() {
            #expect(Self.mismatches(level, level.startRule) == 0, "\(level.id) start")
        }
    }

    @Test func theFixtureStartAndSolutionFramesEqualTheModel() throws {
        let small: Level = try F.fxSmall()
        let start: Rule = small.startRule
        #expect(start == Self.rule("100220") && start.line == "100220")
        let frames: [[Cell]] = Mould.frames(small, start)
        #expect(frames.count == 5, "ticks 0 … 4")
        guard frames.count == 5 else { return }
        #expect(Self.cellsText(frames[0]) == "0.0;1.1", "frame 0 is the seeds")
        #expect(Self.cellsText(frames[1]) == "0.-1;1.-1;-1.0;0.0;2.0;-1.1;1.1;2.1;0.2;1.2", "frame 1")
        var sizes: [Int] = []
        for frame in frames { sizes.append(frame.count) }
        #expect(sizes == [2, 10, 15, 18, 18], "the start grows 2, 10, 15, 18, 18 cells")
        #expect(Mould.physicalJudge(small, start) == .missing(Cell(q: 1, r: -2)), "the start: missing:1.-2")

        let solution: Rule = Self.rule("112021")
        let solved: [[Cell]] = Mould.frames(small, solution)
        #expect(solved.count == 5, "ticks 0 … 4")
        guard solved.count == 5 else { return }
        var solvedSizes: [Int] = []
        for index in 0..<solved.count {
            solvedSizes.append(solved[index].count)
            #expect(Self.cellsText(solved[index]) == Self.solutionFrames[index], "solution frame \(index)")
        }
        #expect(solvedSizes == [2, 12, 11, 24, 12], "the solution grows 2, 12, 11, 24, 12 cells")
        #expect(solved[4] == small.target, "the last frame equals the target")
        var ever: Set<Cell> = []
        for frame in solved { ever.formUnion(frame) }
        let thawed: Set<Cell> = ever.subtracting(solved[4])
        #expect(thawed.count == 17, "17 cells ice at some tick but not at the end")
        let readout: SnowflakeFoundryReadout = Mould.readout(small, solution)
        #expect(readout.judgement == .solved && readout.finalIce == small.target)
        #expect(readout.cells.count == 29 && readout.target == small.target)
    }

    // MARK: Judgements

    @Test func namedJudgementsMatchTheIndependentEvaluation() throws {
        let small: Level = try F.fxSmall()
        let tight: Level = try F.tight()
        let symmetry: Level = try F.cxSymmetry()
        let named: [(level: Level, line: String, text: String)] = [
            (small, "112021", "solved"), (tight, "110220", "solved"), (tight, "111220", "solved"),
            (small, "100220", "missing:1.-2"), (small, "110220", "missing:1.-2"), (small, "101110", "excess:0.-3"),
            (small, "112020", "missing:0.2"), (small, "110021", "missing:0.1"), (symmetry, "100000", "excess:0.-2"),
            (tight, "110222", "missing:-1.0"),
        ]
        #expect(named.count >= 8, "at least 8 fixed rules")
        for entry in named {
            let rule: Rule = Self.rule(entry.line)
            let label: String = entry.level.id + " " + entry.line
            #expect(Mould.physicalJudge(entry.level, rule).canonicalText == entry.text, "\(label)")
            #expect(Plain.judgeText(entry.level, rule.dials) == entry.text, "\(label): the independent evaluation")
            #expect(Self.mismatches(entry.level, rule) == 0, "\(label)")
        }
        #expect(symmetry.startRule == Self.rule("100000"), "cx-symmetry's start")
        #expect(tight.startRule == Self.rule("110222"), "tight's start")
        // A certified level answers impossible first; physicalJudge still evaluates the growth.
        let certified: [(level: Level, physical: Judgement)] = [
            (symmetry, .excess(Cell(q: 0, r: -2))), (try F.cxReach(), .missing(Cell(q: 0, r: -3))),
            (try F.cxTwins(), .missing(Cell(q: -1, r: 0))),
        ]
        for entry in certified {
            let start: Rule = entry.level.startRule
            #expect(entry.level.certifiedImpossible, "\(entry.level.id) is certified")
            #expect(Mould.judge(entry.level, start) == .impossible, "\(entry.level.id): certified")
            #expect(Mould.physicalJudge(entry.level, start) == entry.physical, "\(entry.level.id): physical")
            #expect(Mould.readout(entry.level, start).judgement == entry.physical, "\(entry.level.id): readout")
        }
        #expect(Mould.judge(small, Self.rule("112021")) == .solved, "an uncertified level judges")
        #expect(Mould.judge(small, small.startRule) == .missing(Cell(q: 1, r: -2)))
        let texts: [String] = [Judgement.solved.canonicalText, Judgement.missing(Cell(q: 1, r: -2)).canonicalText,
                               Judgement.excess(Cell(q: 0, r: -3)).canonicalText, Judgement.impossible.canonicalText]
        #expect(texts == ["solved", "missing:1.-2", "excess:0.-3", "impossible"])
        #expect(Cell(q: 1, r: -2).text == "1.-2" && Cell(q: -6, r: 0).text == "-6.0")
    }

    // MARK: Constraint form

    @Test func domainSizesAndRuleFromValues() throws {
        let small: Level = try F.fxSmall()
        let locked: Level = try F.locked()
        #expect(Mould.constraintCount(small) == 2)
        #expect(Mould.domainSizes(small) == [3, 3, 3, 3, 3, 3])
        #expect(Mould.domainSizes(locked) == [3, 3, 3, 3], "dials 0 and 1 locked")
        for level in try F.all() {
            let sizes: [Int] = Array(repeating: 3, count: Self.plainFree(level).count)
            #expect(Mould.domainSizes(level) == sizes, "\(level.id): 3 per free dial")
            #expect(Mould.constraintCount(level) == 2, "\(level.id): two constraints")
        }
        #expect(Mould.rule(small, values: [1, 1, 2, 0, 2, 1]) == Self.rule("112021"), "the solution")
        #expect(Mould.rule(small, values: [1, 0, 0, 2, 2, 0]) == small.startRule, "the start")
        #expect(locked.startRule == Self.rule("101202"), "locked's start")
        #expect(Mould.rule(locked, values: [0, 1, 0, 2]) == Self.rule("100102"), "locked dials as stored")
        #expect(Mould.rule(locked, values: [2, 1, 2, 0]) == Self.rule("102120"))
        let refused: [[Int]] = [[3, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, -1], [1, 1, 2, 0, 2], [1, 1, 2, 0, 2, 1, 0], []]
        for values in refused { #expect(Mould.rule(small, values: values) == nil, "\(values) is refused") }
        let lockedRefused: [[Int]] = [[0, 1, 0], [0, 1, 0, 2, 0, 0], [0, 1, 0, 3], [-1, 1, 0, 2]]
        for values in lockedRefused { #expect(Mould.rule(locked, values: values) == nil, "locked \(values)") }
    }

    /// Every prefix of `id`: `firstViolation` agrees with `violates`, is exact on full assignments (nil exactly when
    /// solved, 0 missing, 1 excess) and sound against brute force (no refuted prefix has a solving completion).
    @Test(arguments: ["r03-g24-fx-small", "r03-g24-cx-symmetry", "r03-g24-cx-reach", "r03-g24-cx-twins",
                      "r03-g24-locked", "r03-g24-tight"])
    func constraintFormIsExactAndSoundOnEveryPrefix(id: String) throws {
        let level: Level = try Self.level(id)
        let expected: [Int] = Self.prefixCounts[id] ?? [0, 0]
        let expectedPrefixes: Int = expected[0]
        let expectedRefuted: Int = expected[1]
        let free: Int = Self.plainFree(level).count
        #expect(Mould.domainSizes(level) == Array(repeating: 3, count: free), "\(id) domains")
        // The solving full assignments, by the independent evaluation of every completion.
        var solving: Set<[Int]> = []
        for values in Self.vectors(length: free)
        where Plain.judgeText(level, Self.full(level, values).dials) == "solved" {
            solving.insert(values)
        }
        var lines: [String] = []
        for values in solving { lines.append(Self.line(Self.full(level, values).dials)) }
        #expect(lines.sorted() == (Self.solutions[id] ?? []), "\(id) solutions")
        var prefixes: Int = 0
        var refuted: Int = 0
        var unrefutedFull: Int = 0
        var different: Int = 0
        var inexact: Int = 0
        var unsound: Int = 0
        for cut in 0...free {
            for prefix in Self.vectors(length: cut) {
                prefixes += 1
                let first: Int? = Mould.firstViolation(level, prefix: prefix)
                let missing: Bool = Mould.violates(level, prefix: prefix, constraint: 0)
                let excess: Bool = Mould.violates(level, prefix: prefix, constraint: 1)
                let smallest: Int? = missing ? 0 : (excess ? 1 : nil)
                if first != smallest { different += 1 }
                guard first != nil else {
                    if cut == free { unrefutedFull += 1 }
                    continue
                }
                refuted += 1
                // Brute force: every completion of the refuted prefix, none of which may solve.
                for rest in Self.vectors(length: free - cut) where solving.contains(prefix + rest) { unsound += 1 }
                guard cut == free else { continue }
                let flags: (missing: Bool, excess: Bool) = Self.plainFlags(level, Self.full(level, prefix))
                if missing != flags.missing || excess != flags.excess { inexact += 1 }
            }
        }
        #expect(prefixes == expectedPrefixes, "\(id) prefixes")
        #expect(refuted == expectedRefuted, "\(id) refuted prefixes")
        #expect(unrefutedFull == solving.count, "\(id): the unrefuted full assignments are the solutions")
        #expect(different == 0, "\(id): firstViolation is the smallest violated constraint")
        #expect(inexact == 0, "\(id): exact on full assignments (0 missing, 1 excess)")
        #expect(unsound == 0, "\(id): no refuted prefix has a solving completion")
    }

    /// Every full assignment of `id` (the levels whose prefixes are not enumerated above): nil exactly when solved,
    /// constraint 0 exactly when a target cell is missing, constraint 1 exactly when an ice cell is excess.
    @Test(arguments: ["r03-g24-solo", "r03-g24-plain", "r03-g24-thaw", "r03-g24-wide"])
    func constraintFormIsExactOnEveryFullAssignment(id: String) throws {
        let level: Level = try Self.level(id)
        let free: Int = Self.plainFree(level).count
        var solving: [String] = []
        var inexact: Int = 0
        for values in Self.vectors(length: free) {
            let rule: Rule = Self.full(level, values)
            let flags: (missing: Bool, excess: Bool) = Self.plainFlags(level, rule)
            let first: Int? = Mould.firstViolation(level, prefix: values)
            let expected: Int? = flags.missing ? 0 : (flags.excess ? 1 : nil)
            if first != expected { inexact += 1 }
            if Mould.violates(level, prefix: values, constraint: 1) != flags.excess { inexact += 1 }
            if first == nil { solving.append(Self.line(rule.dials)) }
        }
        #expect(inexact == 0, "\(id): exact on every full assignment")
        #expect(solving.sorted() == (Self.solutions[id] ?? []), "\(id): nil exactly on the solutions")
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Mould.firstViolation(small, prefix: [1, 1, 2, 0, 2, 1]) == nil, "the solution")
        #expect(Mould.firstViolation(small, prefix: [1, 0, 0, 2, 2, 0]) == 0, "the start: missing:1.-2")
        #expect(Mould.firstViolation(small, prefix: [1, 0, 1, 1, 1, 0]) == 1, "101110: excess:0.-3")
        #expect(Mould.violates(small, prefix: [1, 0, 1, 1, 1, 0], constraint: 1))
        #expect(!Mould.violates(small, prefix: [1, 0, 1, 1, 1, 0], constraint: 0))
        #expect(Mould.firstViolation(small, prefix: [1, 1, 2, 0, 2, 1, 0]) == nil, "too long: nothing violated")
        #expect(Mould.firstViolation(small, prefix: [3]) == nil, "a value 3 violates nothing")
        #expect(Mould.firstViolation(small, prefix: [-1]) == nil, "a value −1 violates nothing")
        #expect(!Mould.violates(small, prefix: [1, 0, 0, 2, 2, 0], constraint: 2), "no constraint 2")
        #expect(!Mould.violates(small, prefix: [1, 0, 0, 2, 2, 0], constraint: -1), "no constraint −1")
        for cut in 0...6 {
            let prefix: [Int] = Array([1, 1, 2, 0, 2, 1][0..<cut])
            #expect(Mould.firstViolation(small, prefix: prefix) == nil, "a prefix of the solution: \(prefix)")
        }
        let tight: Level = try F.tight()
        for line in ["110220", "111220"] {
            let values: [Int] = Self.values(tight, Self.rule(line))
            for cut in 0...values.count {
                let prefix: [Int] = Array(values[0..<cut])
                #expect(Mould.firstViolation(tight, prefix: prefix) == nil, "tight \(line) prefix \(prefix)")
            }
        }
        let reach: Level = try F.cxReach()
        #expect(Mould.firstViolation(reach, prefix: []) != nil, "cx-reach refutes the empty prefix")
    }

    // MARK: Moves

    @Test func movesAtTheStartsAndApplied() throws {
        let small: Level = try F.fxSmall()
        let start: Rule = small.startRule
        let moves: [Edit] = Mould.moves(small, start)
        let lines: [String] = ["000220", "200220", "110220", "120220", "101220", "102220", "100020", "100120",
                               "100200", "100210", "100221", "100222"]
        #expect(moves.count == 12, "12 edits")
        #expect(moves == Self.plainMoves(small, start), "every free dial in order, the current value skipped")
        var reached: [String] = []
        for move in moves { reached.append(Mould.applied(small, start, move)?.line ?? "nil") }
        #expect(reached == lines, "the fixture start's successors in order")
        let locked: Level = try F.locked()
        let lockedStart: Rule = locked.startRule
        let lockedMoves: [Edit] = Mould.moves(locked, lockedStart)
        let lockedLines: [String] = ["100202", "102202", "101002", "101102", "101212", "101222", "101200", "101201"]
        #expect(lockedMoves.count == 8, "dials 2 … 5: 8 edits")
        var lockedReached: [String] = []
        for move in lockedMoves { lockedReached.append(Mould.applied(locked, lockedStart, move)?.line ?? "nil") }
        #expect(lockedReached == lockedLines, "locked's successors in order")
        for move in lockedMoves { #expect(move.dial >= 2, "a locked dial has no edit") }
        let refused: [(level: Level, edit: Edit, label: String)] = [
            (small, Edit(dial: 6, value: 0), "dial 6"), (small, Edit(dial: -1, value: 0), "dial −1"),
            (small, Edit(dial: 0, value: 3), "value 3"), (small, Edit(dial: 0, value: -1), "value −1"),
            (small, Edit(dial: 0, value: 1), "the current value"), (locked, Edit(dial: 0, value: 0), "a locked dial"),
            (locked, Edit(dial: 1, value: 2), "the other locked dial"),
        ]
        for entry in refused {
            #expect(Mould.applied(entry.level, entry.level.startRule, entry.edit) == nil, "\(entry.label)")
        }
    }

    @Test func movesAndAppliedEqualThePlainRuleOnEveryRule() throws {
        let levels: [Level] = [try F.fxSmall(), try F.locked()]
        for level in levels {
            var different: Int = 0
            for rule in F.allRules(level) {
                let plain: [Edit] = Self.plainMoves(level, rule)
                let moves: [Edit] = Mould.moves(level, rule)
                if moves != plain {
                    different += 1
                    continue
                }
                for move in moves where Mould.applied(level, rule, move) != Self.plainApplied(rule, move) {
                    different += 1
                }
            }
            #expect(different == 0, "\(level.id): moves and applied equal the plain edits")
        }
    }

    // MARK: Malformed rules (contract §Malformed rules)

    @Test func malformedRulesNeverTrapAndActAsInert() throws {
        let small: Level = try F.fxSmall()
        // Each malformed rule, the rule it acts as, its physical judgement and frame sizes, from the model.
        let cases: [(dials: [Int], acts: String, text: String, sizes: [Int], label: String)] = [
            ([], "000000", "missing:1.-3", [2, 2, 2, 2, 2], "length 0"),
            ([1, 1, 2, 0, 2], "112020", "missing:0.2", [2, 12, 11, 24, 11], "length 5"),
            ([1, 1, 2, 0, 2, 1, 2], "112021", "solved", [2, 12, 11, 24, 12], "length 7"),
            ([1, -1, 2, 0, 2, 1], "102021", "missing:1.-3", [2, 10, 11, 16, 12], "value −1"),
            ([1, 1, 2, 3, 2, 1], "112021", "solved", [2, 12, 11, 24, 12], "value 3"),
            ([3, 3, 3, 3, 3, 3], "000000", "missing:1.-3", [2, 2, 2, 2, 2], "every value 3"),
            ([-1, 0, 0, 2, 2, 0], "000220", "missing:1.-3", [2, 2, 2, 2, 2], "dial 0 at −1"),
            ([Int.min, Int.max, 1, 1, 1, 1, 1, 1], "001111", "", [], "extreme values"),
        ]
        for entry in cases {
            let odd: Rule = Rule(dials: entry.dials)
            #expect(Self.line(Self.normalized(entry.dials)) == entry.acts, "\(entry.label): acts as \(entry.acts)")
            let acting: [Int] = Self.normalized(entry.dials)
            let frames: [[Cell]] = Mould.frames(small, odd)
            #expect(frames == Mould.frames(small, Rule(dials: acting)), "\(entry.label): frames as \(entry.acts)")
            #expect(frames == Plain.frames(small, acting), "\(entry.label): the independent frames")
            if !entry.sizes.isEmpty {
                var sizes: [Int] = []
                for frame in frames { sizes.append(frame.count) }
                #expect(sizes == entry.sizes, "\(entry.label): frame sizes")
            }
            let expected: String = entry.text.isEmpty ? Plain.judgeText(small, acting) : entry.text
            #expect(Mould.readout(small, odd).judgement.canonicalText == expected, "\(entry.label): readout")
            #expect(Mould.judge(small, odd).canonicalText == expected, "\(entry.label): judge")
            #expect(Mould.physicalJudge(small, odd).canonicalText == expected, "\(entry.label): physicalJudge")
            #expect(Mould.readoutHash(small, odd).count == 64, "\(entry.label): a hash")
            for cell in Mould.cells(small) { _ = Mould.describe(small, odd, cell: cell) }
            for dial in 0..<6 { _ = Mould.describe(small, odd, dial: dial) }
            #expect(Mould.describe(small, odd, dial: 6).isEmpty, "\(entry.label): no dial 6")
            #expect(Mould.describe(small, odd, dial: -1).isEmpty, "\(entry.label): no dial −1")
        }
        let certified: Level = try F.cxSymmetry()
        #expect(Mould.judge(certified, Rule(dials: [])) == .impossible, "certified")
        let inert: String = Plain.judgeText(certified, [0, 0, 0, 0, 0, 0])
        #expect(Mould.physicalJudge(certified, Rule(dials: [])).canonicalText == inert, "an empty rule acts as inert")
    }

    // MARK: Hashes

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let solution: Rule = Self.rule("112021")
        #expect(Self.readoutText(small, small.startRule) == Self.startText, "the independent start text")
        let start: String = Mould.readoutHash(small, small.startRule)
        let solved: String = Mould.readoutHash(small, solution)
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the model's start text")
        let solutionText: String = Self.readoutText(small, solution)
        #expect(solutionText.hasSuffix("\njudgement solved\n"))
        #expect(solved == StableHash.sha256Hex(Array(solutionText.utf8)), "the hash of the solution text")
        #expect(start.count == 64 && solved.count == 64 && start != solved)
        let levels: [Level] = [small, try F.cxSymmetry(), try F.locked()]
        for level in levels {
            var different: Int = 0
            for rule in F.allRules(level) {
                let plain: String = Self.readoutText(level, rule)
                if Mould.readoutHash(level, rule) != StableHash.sha256Hex(Array(plain.utf8)) { different += 1 }
            }
            #expect(different == 0, "\(level.id): every readout hash equals the independent text's")
        }
        let symmetry: Level = try F.cxSymmetry()
        let symmetryText: String = Self.readoutText(symmetry, symmetry.startRule)
        #expect(symmetryText.hasSuffix("\njudgement excess:0.-2\n"), "the readout hash uses the physical judgement")
        checkPin("readout r03-g24-fx-small 100220", start, Self.pinnedStartReadout)
        checkPin("readout r03-g24-fx-small 112021", solved, Self.pinnedSolutionReadout)
    }

    @Test(arguments: ["r03-g24-fx-small", "r03-g24-cx-symmetry", "r03-g24-cx-reach", "r03-g24-cx-twins",
                      "r03-g24-solo", "r03-g24-locked", "r03-g24-plain", "r03-g24-thaw", "r03-g24-wide",
                      "r03-g24-tight"])
    func judgementDigestIsPinnedAndCoversEveryReachableRule(id: String) throws {
        let level: Level = try Self.level(id)
        let walk: (text: String, states: Int, within: [Int]) = Self.plainDigestText(level)
        let reachable: Int = id == "r03-g24-locked" ? 81 : 729
        #expect(walk.states == reachable, "\(id) reachable rules")
        let digest: String? = Mould.judgementDigest(level)
        #expect(digest == StableHash.sha256Hex(Array(walk.text.utf8)), "\(id): the digest hashes the plain text")
        #expect(digest?.count == 64, "\(id) digest")
        checkPin("digest " + id, digest ?? "nil", Self.pinnedDigests[id] ?? "RECORD")
        switch id {
        case "r03-g24-fx-small":
            let head: String = "100220 missing:1.-2\n000220 missing:1.-3\n200220 missing:1.-3\n"
            #expect(walk.text.hasPrefix(head), "the start, then dial 0 set to 0 and 2")
            #expect(walk.text.contains("\n112021 solved\n"), "the solution is reached")
            #expect(walk.within == [1, 13, 73, 233, 473, 665, 729], "reachable within 0 … 6 edits")
        case "r03-g24-cx-symmetry":
            #expect(walk.text.hasPrefix("100000 excess:0.-2\n000000 missing:1.0\n"), "physical, not impossible")
            #expect(!walk.text.contains("impossible"), "the digest uses the physical judgement")
        case "r03-g24-locked":
            #expect(walk.text.hasPrefix("101202 missing:0.1\n100202 missing:2.-1\n"), "the start first")
        default:
            break
        }
    }

    // MARK: Descriptions

    @Test func descriptionsNameCellsDialsTicksAndLocks() throws {
        let small: Level = try F.fxSmall()
        let start: Rule = small.startRule
        // 0.0 at the start: a seed and a target cell, 6 mould neighbours, ice at ticks 0 … 4.
        let seed: String = Mould.describe(small, start, cell: Cell(q: 0, r: 0))
        #expect(seed.lowercased().contains("seed") && seed.lowercased().contains("target"), "\(seed)")
        for value in [0, 1, 2, 3, 4, 6] { #expect(Self.numbers(seed).contains(value), "\(seed) names \(value)") }
        // -2.3 at the start: 3 mould neighbours, never ice.
        let never: String = Mould.describe(small, start, cell: Cell(q: -2, r: 3))
        #expect(Self.words(never.lowercased()).contains("never"), "\(never): never ice")
        for value in [2, 3] { #expect(Self.numbers(never).contains(value), "\(never) names \(value)") }
        // 2.0 under the solution: a target cell, 4 mould neighbours, ice at ticks 1, 3 and 4.
        let thawing: String = Mould.describe(small, Self.rule("112021"), cell: Cell(q: 2, r: 0))
        for value in [2, 0, 4, 1, 3] { #expect(Self.numbers(thawing).contains(value), "\(thawing) names \(value)") }
        #expect(thawing.lowercased().contains("target"), "\(thawing): a target cell")
        #expect(Mould.describe(small, start, cell: Cell(q: 3, r: 0)) == "", "outside the mould")
        #expect(Mould.describe(small, start, cell: Cell(q: 0, r: -4)) == "", "outside the mould")
        #expect(Mould.describe(small, start, dial: 6) == "" && Mould.describe(small, start, dial: -1) == "")
        let locked: Level = try F.locked()
        let lockedText: String = Mould.describe(locked, locked.startRule, dial: 0)
        #expect(lockedText.lowercased().contains("lock"), "\(lockedText): the lock is named")

        let meanings: [String] = ["inert", "freez", "thaw"]
        for level in try F.all() {
            var texts: [String] = []
            var rules: [Rule] = [level.startRule]
            for line in Self.solutions[level.id] ?? [] { rules.append(Self.rule(line)) }
            let mould: Set<Cell> = Set(Plain.cells(level))
            for rule in rules {
                let frames: [[Cell]] = Plain.frames(level, rule.dials)
                for cell in Plain.cells(level) {
                    let text: String = Mould.describe(level, rule, cell: cell)
                    let found: [Int] = Self.numbers(text)
                    let lower: String = text.lowercased()
                    let label: String = level.id + " " + Self.line(rule.dials) + " " + Self.cellsText([cell])
                    #expect(found.contains(abs(cell.q)) && found.contains(abs(cell.r)), "\(label): its cell")
                    var neighbours: Int = 0
                    for next in Mould.neighbours(cell) where mould.contains(next) { neighbours += 1 }
                    #expect(found.contains(neighbours), "\(label): \(neighbours) mould neighbours")
                    if level.seeds.contains(cell) { #expect(lower.contains("seed"), "\(label): a seed") }
                    if level.target.contains(cell) { #expect(lower.contains("target"), "\(label): a target cell") }
                    var ice: Bool = false
                    for tick in 0..<frames.count where frames[tick].contains(cell) {
                        ice = true
                        #expect(found.contains(tick), "\(label): ice at tick \(tick)")
                    }
                    if !ice { #expect(Self.words(lower).contains("never"), "\(label): never ice") }
                    texts.append(text)
                }
                for dial in 0..<6 {
                    let text: String = Mould.describe(level, rule, dial: dial)
                    let found: [Int] = Self.numbers(text)
                    let label: String = level.id + " " + Self.line(rule.dials) + " dial " + String(dial)
                    #expect(text.contains(Mould.dialID(dial) ?? "?"), "\(label): its id")
                    #expect(found.contains(dial + 1), "\(label): its count \(dial + 1)")
                    let value: Int = rule.dials[dial]
                    #expect(found.contains(value), "\(label): its value \(value)")
                    #expect(text.lowercased().contains(meanings[value]), "\(label): \(meanings[value])")
                    if level.locked.contains(dial) { #expect(text.lowercased().contains("lock"), "\(label)") }
                    texts.append(text)
                }
            }
            for text in texts {
                // Whole words only: a colour word inside a longer word ("frozen" holds no colour) does not count.
                let found: [String] = Self.words(text.lowercased())
                for colour in Self.colours where found.contains(colour) {
                    Issue.record("\(level.id): the colour word \(colour) in \(text)")
                }
            }
        }
    }
}
