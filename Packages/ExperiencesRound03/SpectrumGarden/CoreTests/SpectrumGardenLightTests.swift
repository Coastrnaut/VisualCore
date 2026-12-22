// SpectrumGardenLightTests — feature R03-G13-01 T-R03G1301-010 (FR-R03G1301-004 … 007, 010, 011; SC-R03G1301-004,
// 008; spec decisions 1 … 5; research S3 … S5, S8). The bed ids, the mixes, readouts and judgements against the
// independent evaluation of `GardenFixtures` (its own adjacency loop and its own (sum) % 12), the named gardens, the
// outcome counts over every setting, the prefix form (sound on every partial setting, exact on every full one), the
// variables and domain, the dial turns, the readout hash, the judgement digest and the descriptions.
//
// Predictions of the independent model (outside the repository, 2026-12-22), repeated here:
// - r03-g13-fx-small: start mixes 0, 9, 6, 3 (mismatched:1,5:); solution 1, 0, 1, 7, 5 with mixes 1, 0, 4, 3; over
//   1,728 settings solved 1, one wrong flower 30 (each a closed marked flower), two 336, three 1,250, four 111.
// - cx-twins: mismatched:1,2: 120, mismatched:1: 12, mismatched:2: 12. cx-shadow: mismatched::2 12, mismatched:1:
//   132. cx-wrap: 12 of 144 solve, 7 + 9 among them.
// - Prefix form: fixture 1,885 prefixes, 1,870 refuted (all by constraint 0); counterexamples 157 prefixes each with
//   144 (144 by constraint 0), 144 (132 by constraint 0, 12 by constraint 1) and 132 (132) refuted; none unsound.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

@Suite struct SpectrumGardenLightTests {
    typealias Level = SpectrumGardenLevel
    typealias Light = SpectrumGardenLight
    typealias F = GardenFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g13-fx-small solution. "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; a "RECORD" pin fails.
    static let pinnedSolutionReadout: String = "d76451642edbf9f55f9debe8b0a8d2102e9bbc3f69fadb66e455d2abf161ac24"

    /// The pinned judgement digest of r03-g13-fx-small (1,728 reachable settings). "RECORD" likewise.
    static let pinnedSmallDigest: String = "cbdfc5bcd391c8c22fbb1127d7e47f812c2e391cc8734ceac713b053c5c3265e"

    // MARK: Independent helpers

    /// Every vector of `length` entries in 0 ..< `size`, in lexicographic order (an odometer).
    static func vectors(length: Int, size: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: length)
        while true {
            result.append(current)
            var position: Int = length - 1
            while position >= 0 && current[position] == size - 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// The lamp hues of the full value vector `values` (one hue per turnable lamp, row-major), pinned lamps at their
    /// level hue.
    static func plainHues(_ level: Level, _ values: [Int]) -> [Int] {
        var hues: [Int] = level.lampHues
        let turnable: [Int] = F.plainTurnable(level)
        for position in 0..<turnable.count {
            for index in 0..<level.lamps.count where level.lamps[index] == turnable[position] {
                hues[index] = values[position]
            }
        }
        return hues
    }

    /// The readout text by the independent evaluation (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ hues: [Int]) -> String {
        var beds: [String] = []
        for bed in 0..<(level.rows * level.columns) {
            var text: String = "\(bed):S"
            for index in 0..<level.lamps.count where level.lamps[index] == bed {
                text = "\(bed):L\(hues[index])" + (level.pinned.contains(bed) ? "p" : "")
            }
            for index in 0..<level.flowers.count where level.flowers[index] == bed {
                let mixed: Int = F.plainMix(level, hues, flower: bed)
                text = "\(bed):F\(level.blooms[index]):\(mixed)" + (level.pattern.contains(bed) ? "m" : "")
                    + (mixed == level.blooms[index] ? "o" : "")
            }
            beds.append(text)
        }
        var panes: [String] = []
        for pane in F.plainPanes(level) { panes.append("\(pane.lamp)-\(pane.flower):\(pane.transfer)") }
        return "garden \(level.rows)x\(level.columns)\nbeds " + beds.joined(separator: ";") + "\npanes "
            + panes.joined(separator: ";") + "\njudgement " + F.plainJudge(level, hues) + "\n"
    }

    /// The expected readout of `bed` at `hues` by the independent evaluation.
    static func plainBed(_ level: Level, _ hues: [Int], bed: Int) -> GardenBedReadout {
        for index in 0..<level.lamps.count where level.lamps[index] == bed {
            return GardenBedReadout(bed: bed, role: .lamp, hue: hues[index], hueGlyph: HueStep(hues[index])?.glyph,
                                    isPinned: level.pinned.contains(bed), bloom: nil, bloomGlyph: nil, mix: nil,
                                    mixGlyph: nil, isMarked: false, isOpen: false)
        }
        for index in 0..<level.flowers.count where level.flowers[index] == bed {
            let mixed: Int = F.plainMix(level, hues, flower: bed)
            let bloom: Int = level.blooms[index]
            return GardenBedReadout(bed: bed, role: .flower, hue: nil, hueGlyph: nil, isPinned: false, bloom: bloom,
                                    bloomGlyph: HueStep(bloom)?.glyph, mix: mixed, mixGlyph: HueStep(mixed)?.glyph,
                                    isMarked: level.pattern.contains(bed), isOpen: mixed == bloom)
        }
        return GardenBedReadout(bed: bed, role: .soil, hue: nil, hueGlyph: nil, isPinned: false, bloom: nil,
                                bloomGlyph: nil, mix: nil, mixGlyph: nil, isMarked: false, isOpen: false)
    }

    // MARK: Beds

    @Test func bedIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxWrap(), try F.star()]
        for level in levels {
            var ids: Set<String> = []
            for bed in 0..<(level.rows * level.columns) {
                let expected: String = "r\(bed / level.columns)c\(bed % level.columns)"
                #expect(Light.bedID(level, bed: bed) == expected, "\(level.id) bed \(bed)")
                #expect(Light.bed(level, id: expected) == bed, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.rows * level.columns, "\(level.id): one id per bed")
            #expect(Light.bedID(level, bed: -1) == nil && Light.bedID(level, bed: level.rows * level.columns) == nil)
        }
        let small: Level = levels[0]
        #expect(Light.bed(small, id: "r0c0") == 0)
        #expect(Light.bed(small, id: "r2c2") == 8)
        #expect(Light.bed(small, id: "r1c2") == 5)
        let refused: [String] = ["r00c1", "r-1c0", "r+1c0", "R0C0", "r0c", "r9c9", "rc0", "r0c0 ", " r0c0", "r0c01",
                                 "r3c0", "r0c3", "x", "", "c0r0", "r0c0c0", "r1"]
        for text in refused { #expect(Light.bed(small, id: text) == nil, "\(text) is refused") }
        #expect(Light.bed(levels[1], id: "r1c0") == 2, "a soil bed has an id")
        #expect(Light.bed(levels[2], id: "r4c4") == 24 && Light.bed(levels[2], id: "r5c0") == nil, "5 × 5")
    }

    // MARK: Mixes and readouts

    @Test func everySettingOfTheSmallLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxTwins(), try F.cxWrap(), try F.pair()]
        let expectedCounts: [Int] = [1_728, 144, 144, 12]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let all: [GardenSetting] = F.allSettings(level)
            #expect(all.count == expectedCounts[position], "\(level.id) settings")
            let plainPanes: [F.PlainPane] = F.plainPanes(level)
            var mismatches: Int = 0
            for setting in all {
                var open: [Int] = []
                for index in 0..<level.flowers.count {
                    let flower: Int = level.flowers[index]
                    let plain: Int = F.plainMix(level, setting.hues, flower: flower)
                    if Light.mix(level, setting, flower: flower) != plain { mismatches += 1 }
                    if plain == level.blooms[index] { open.append(flower) }
                }
                if Light.openFlowers(level, setting) != open { mismatches += 1 }
                if Light.physicalJudge(level, setting).canonicalText != F.plainJudge(level, setting.hues) {
                    mismatches += 1
                }
                if Light.judge(level, setting).canonicalText != F.plainVerdict(level, setting.hues) { mismatches += 1 }
                let readout: GardenReadout = Light.readout(level, setting)
                if readout.beds.count != level.rows * level.columns || readout.panes.count != plainPanes.count {
                    mismatches += 1
                    continue
                }
                for bed in 0..<readout.beds.count {
                    if readout.beds[bed] != Self.plainBed(level, setting.hues, bed: bed) { mismatches += 1 }
                }
                for index in 0..<plainPanes.count {
                    let pane: GardenPaneReadout = readout.panes[index]
                    let plain: F.PlainPane = plainPanes[index]
                    if pane.lamp != plain.lamp || pane.flower != plain.flower || pane.transfer != plain.transfer {
                        mismatches += 1
                    }
                }
            }
            #expect(mismatches == 0, "\(level.id): mixes, readouts and judgements equal the independent evaluation")
        }
    }

    @Test func readoutListsEveryBedAndPane() throws {
        let small: Level = try F.fxSmall()
        let start: GardenReadout = Light.readout(small, small.startSetting)
        #expect(start.beds.count == 9 && start.panes.count == 12)
        let corner: GardenBedReadout = start.beds[0]
        #expect(corner.role == .lamp && corner.hue == 10 && corner.hueGlyph == HueStep(10)?.glyph && !corner.isPinned)
        #expect(corner.bloom == nil && corner.mix == nil && !corner.isMarked && !corner.isOpen)
        #expect(start.beds[4].role == .lamp && start.beds[4].isPinned && start.beds[4].hue == 1)
        let top: GardenBedReadout = start.beds[1]
        #expect(top.role == .flower && top.bloom == 1 && top.bloomGlyph == HueStep(1)?.glyph && top.mix == 0)
        #expect(top.mixGlyph == HueStep(0)?.glyph && top.isMarked && !top.isOpen && top.hue == nil)
        #expect(start.beds[3].mix == 9 && !start.beds[3].isMarked && !start.beds[3].isOpen, "r1c0 must stay closed")
        #expect(start.beds[5].mix == 6 && start.beds[7].mix == 3 && start.beds[7].isOpen, "r2c1 blooms at the start")
        #expect(start.panes[0] == GardenPaneReadout(lamp: 0, flower: 1, transfer: 5))
        #expect(start.panes[2] == GardenPaneReadout(lamp: 2, flower: 1, transfer: 4), "pair 1–2: lamp r0c2")
        #expect(start.panes[11] == GardenPaneReadout(lamp: 8, flower: 7, transfer: 3))
        var mixes: [Int?] = []
        for flower in small.flowers { mixes.append(Light.mix(small, F.fxSolution, flower: flower)) }
        #expect(mixes == [1, 0, 4, 3], "the solution's mixes")
        #expect(Light.mix(small, F.fxSolution, flower: 0) == nil && Light.mix(small, F.fxSolution, flower: 9) == nil)
        #expect(Light.openFlowers(small, small.startSetting) == [7])
        let wrap: Level = try F.cxWrap()
        let soil: GardenBedReadout = Light.readout(wrap, wrap.startSetting).beds[2]
        #expect(soil == GardenBedReadout(bed: 2, role: .soil, hue: nil, hueGlyph: nil, isPinned: false, bloom: nil,
                                         bloomGlyph: nil, mix: nil, mixGlyph: nil, isMarked: false, isOpen: false))
        #expect(Light.mix(wrap, GardenSetting(hues: [7, 9]), flower: 1) == 4, "7 + 9 = 16 wraps to 4")
        let short: GardenSetting = GardenSetting(hues: [1])
        #expect(Light.mix(small, short, flower: 1) == Light.mix(small, GardenSetting(hues: [1, 2, 1, 7, 5]), flower: 1),
                "missing entries read the start hues")
        let odd: GardenSetting = GardenSetting(hues: [13, 2, 1, 7, 5])
        #expect(Light.mix(small, odd, flower: 1) == Light.mix(small, GardenSetting(hues: [1, 2, 1, 7, 5]), flower: 1),
                "a hue outside 0 … 11 counts mod 12")
        #expect(Light.readout(small, odd).beds[0].hueGlyph == nil, "no glyph outside 0 … 11")
    }

    // MARK: Judgements

    /// One named garden: a level, a setting and the expected judgements (the mix's and the verdict with the flag).
    struct Named {
        let label: String
        let level: Level
        let setting: GardenSetting
        let physical: GardenJudgement
        let verdict: GardenJudgement
    }

    /// The fixed gardens of the task (at least 8), with the independent model's verdicts.
    static func named() throws -> [Named] {
        let small: Level = try F.fxSmall()
        let twins: Level = try F.cxTwins()
        let shadow: Level = try F.cxShadow()
        let wrap: Level = try F.cxWrap()
        let pair: Level = try F.pair()
        var result: [Named] = []
        func add(_ label: String, _ level: Level, _ hues: [Int], _ physical: GardenJudgement,
                 _ verdict: GardenJudgement) {
            result.append(Named(label: label, level: level, setting: GardenSetting(hues: hues), physical: physical,
                                verdict: verdict))
        }
        add("the fixture's solution", small, [1, 0, 1, 7, 5], .solved, .solved)
        add("the fixture's start", small, [10, 2, 1, 7, 5], .mismatched(closed: [1, 5], stray: []),
            .mismatched(closed: [1, 5], stray: []))
        add("a stray only (counterexample 2)", shadow, [1, 0], .mismatched(closed: [], stray: [2]), .impossible)
        add("closed and stray together", small, [10, 2, 1, 3, 5], .mismatched(closed: [1, 5, 7], stray: [3]),
            .mismatched(closed: [1, 5, 7], stray: [3]))
        add("a wrapped mix that solves (counterexample 3)", wrap, [7, 9], .solved, .solved)
        add("a two-closed start (counterexample 1)", twins, [3, 8], .mismatched(closed: [1, 2], stray: []),
            .impossible)
        add("the wrap's start", wrap, [7, 8], .mismatched(closed: [1], stray: []),
            .mismatched(closed: [1], stray: []))
        add("one turnable lamp, solved", pair, [1, 7], .solved, .solved)
        add("one turnable lamp, start", pair, [7, 7], .mismatched(closed: [1], stray: []),
            .mismatched(closed: [1], stray: []))
        add("the shadow's start", shadow, [3, 8], .mismatched(closed: [1], stray: []), .impossible)
        add("the belt's solution", try F.belt(), [10, 6, 11, 8, 5, 8], .solved, .solved)
        add("the star's solution", try F.star(), [3, 8, 8, 5, 4], .solved, .solved)
        return result
    }

    @Test func namedGardensMatchTheIndependentEvaluation() throws {
        let gardens: [Named] = try Self.named()
        #expect(gardens.count >= 8)
        for garden in gardens {
            let physical: GardenJudgement = Light.physicalJudge(garden.level, garden.setting)
            #expect(physical == garden.physical, "\(garden.label): \(physical.canonicalText)")
            #expect(physical.canonicalText == F.plainJudge(garden.level, garden.setting.hues), "\(garden.label)")
            let verdict: GardenJudgement = Light.judge(garden.level, garden.setting)
            #expect(verdict == garden.verdict, "\(garden.label) verdict: \(verdict.canonicalText)")
            #expect(verdict.canonicalText == F.plainVerdict(garden.level, garden.setting.hues), "\(garden.label)")
        }
        #expect(GardenJudgement.solved.canonicalText == "solved")
        #expect(GardenJudgement.impossible.canonicalText == "impossible")
        #expect(GardenJudgement.mismatched(closed: [1, 5], stray: []).canonicalText == "mismatched:1,5:")
        #expect(GardenJudgement.mismatched(closed: [], stray: [2]).canonicalText == "mismatched::2")
        #expect(GardenJudgement.mismatched(closed: [1, 5, 7], stray: [3]).canonicalText == "mismatched:1,5,7:3")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Light.judge(level, level.startSetting).canonicalText == F.startJudgements[index], "\(level.id)")
        }
    }

    @Test func outcomeCountsOverEverySetting() throws {
        let small: Level = try F.fxSmall()
        var wrong: [Int: Int] = [:]
        var solved: Int = 0
        var oneWrongClosed: Int = 0
        for setting in F.allSettings(small) {
            switch Light.judge(small, setting) {
            case .solved: solved += 1
            case let .mismatched(closed, stray):
                wrong[closed.count + stray.count, default: 0] += 1
                if closed.count == 1 && stray.isEmpty { oneWrongClosed += 1 }
            case .impossible: solved += 100
            }
        }
        #expect(solved == 1)
        #expect(wrong[1] == 30 && wrong[2] == 336 && wrong[3] == 1_250 && wrong[4] == 111 && wrong.count == 4)
        #expect(oneWrongClosed == 30, "every one-wrong setting has a marked flower closed")
        let twins: Level = try F.cxTwins()
        var twinTexts: [String: Int] = [:]
        for setting in F.allSettings(twins) {
            twinTexts[Light.physicalJudge(twins, setting).canonicalText, default: 0] += 1
            #expect(Light.judge(twins, setting) == .impossible)
        }
        #expect(twinTexts == ["mismatched:1,2:": 120, "mismatched:1:": 12, "mismatched:2:": 12])
        let shadow: Level = try F.cxShadow()
        var shadowTexts: [String: Int] = [:]
        for setting in F.allSettings(shadow) {
            shadowTexts[Light.physicalJudge(shadow, setting).canonicalText, default: 0] += 1
        }
        #expect(shadowTexts == ["mismatched::2": 12, "mismatched:1:": 132], "a marked-only check would solve 12")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count where levels[index].settingCount <= 20_736 {
            var count: Int = 0
            for setting in F.allSettings(levels[index]) where Light.physicalJudge(levels[index], setting) == .solved {
                count += 1
            }
            #expect(count == F.solutionCounts[index], "\(levels[index].id) solving settings")
        }
    }

    // MARK: Prefix form

    @Test func variablesAndDomain() throws {
        let small: Level = try F.fxSmall()
        #expect(Light.constraintCount(small) == 2)
        #expect(Light.variables(small) == [0, 2, 6])
        #expect(Light.domainSize == 12)
        for level in try F.fixtures() {
            #expect(Light.variables(level) == F.plainTurnable(level), "\(level.id) variables")
        }
        #expect(Light.setting(small, values: [1, 0, 7]) == F.fxSolution, "the solution's values")
        #expect(Light.setting(small, values: [10, 2, 7]) == small.startSetting, "the start's values")
        #expect(Light.setting(small, values: [1, 0]) == nil, "one entry short")
        #expect(Light.setting(small, values: [1, 0, 7, 0]) == nil, "one entry long")
        #expect(Light.setting(small, values: [1, 0, 12]) == nil, "outside the domain")
        #expect(Light.setting(small, values: [1, -1, 7]) == nil, "negative")
    }

    @Test func prefixFormIsSoundAndExact() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxTwins(), try F.cxShadow(), try F.cxWrap()]
        let expectedPrefixes: [Int] = [1_885, 157, 157, 157]
        let expectedRefuted: [Int] = [1_870, 144, 144, 132]
        let expectedByClosed: [Int] = [1_870, 144, 132, 132]
        let expectedSolutions: [Int] = [1, 0, 0, 12]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let length: Int = Light.variables(level).count
            var solvingPrefixes: Set<[Int]> = []
            var solutions: Int = 0
            for values in Self.vectors(length: length, size: 12)
                where F.plainJudge(level, Self.plainHues(level, values)) == "solved" {
                solutions += 1
                for cut in 0...length { solvingPrefixes.insert(Array(values[0..<cut])) }
            }
            var prefixes: Int = 0
            var refuted: Int = 0
            var byClosed: Int = 0
            var unsound: Int = 0
            var inexact: Int = 0
            var disordered: Int = 0
            for cut in 0...length {
                for prefix in Self.vectors(length: cut, size: 12) {
                    prefixes += 1
                    let first: Int? = Light.firstViolation(level, prefix: prefix)
                    let zero: Bool = Light.violates(level, prefix: prefix, constraint: 0)
                    let one: Bool = Light.violates(level, prefix: prefix, constraint: 1)
                    let lowest: Int? = zero ? 0 : (one ? 1 : nil)
                    if first != lowest { disordered += 1 }
                    if first == 0 { byClosed += 1 }
                    guard first != nil else {
                        if cut == length && !solvingPrefixes.contains(prefix) { inexact += 1 }
                        continue
                    }
                    refuted += 1
                    if solvingPrefixes.contains(prefix) { unsound += 1 }
                }
            }
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(unsound == 0, "\(level.id): no refuted prefix completes into a solution (sound)")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it does not solve")
            #expect(disordered == 0, "\(level.id): the first violation is the lowest violated constraint")
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(refuted == expectedRefuted[position], "\(level.id) refuted prefixes")
            #expect(byClosed == expectedByClosed[position], "\(level.id) refuted by a closed marked flower")
        }
    }

    @Test func prefixFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Light.firstViolation(small, prefix: []) == nil, "no flower is decided by the pinned lamps alone")
        #expect(Light.firstViolation(small, prefix: [10]) == nil, "every flower still has an undecided lamp")
        #expect(Light.firstViolation(small, prefix: [10, 2]) == 0, "r0c1 decided at mix 0 against bloom 1")
        #expect(Light.firstViolation(small, prefix: [1, 0]) == nil, "r0c1 and r1c2 bloom")
        #expect(Light.firstViolation(small, prefix: [1, 0, 3]) == 0, "r2c1 closed")
        #expect(Light.firstViolation(small, prefix: [1, 0, 7]) == nil, "the solution violates nothing")
        #expect(Light.firstViolation(small, prefix: [10, 2, 7]) == 0, "the start")
        #expect(Light.firstViolation(small, prefix: [12, 0]) == nil, "an entry outside the domain is undecided")
        #expect(Light.firstViolation(small, prefix: [0, 0]) == 0, "hue 0 on r0c0 closes r0c1 (mix 0)")
        #expect(Light.firstViolation(small, prefix: [-1, 0]) == nil, "a negative entry is undecided; r1c2 blooms")
        #expect(Light.firstViolation(small, prefix: [1, 0, 7, 5]) == nil, "entries past the variables")
        #expect(Light.violates(small, prefix: [10, 2], constraint: 2) == false, "no constraint 2")
        #expect(Light.violates(small, prefix: [10, 2], constraint: -1) == false, "no constraint −1")
        let shadow: Level = try F.cxShadow()
        #expect(Light.firstViolation(shadow, prefix: []) == nil, "the certified flag is not a constraint")
        #expect(Light.firstViolation(shadow, prefix: [1, 0]) == 1, "r1c0 blooms as a stray")
        #expect(!Light.violates(shadow, prefix: [1, 0], constraint: 0), "r0c1 blooms")
        #expect(Light.violates(shadow, prefix: [1, 0], constraint: 1), "the stray is constraint 1")
        let twins: Level = try F.cxTwins()
        #expect(Light.firstViolation(twins, prefix: [3, 8]) == 0, "both marked flowers closed")
        let wrap: Level = try F.cxWrap()
        #expect(Light.firstViolation(wrap, prefix: [7]) == nil, "r0c1 waits on r1c1")
        #expect(Light.firstViolation(wrap, prefix: [7, 8]) == 0)
        #expect(Light.firstViolation(wrap, prefix: [7, 9]) == nil, "7 + 9 wraps to 4")
    }

    // MARK: Turns

    @Test func turnsListTurnableLampsAndWrap() throws {
        let small: Level = try F.fxSmall()
        let expected: [DialTurn] = F.dials([0, 0, 2, 2, 6, 6], [1, -1, 1, -1, 1, -1])
        #expect(expected.count == 6 && Light.turns(small) == expected, "row-major, +1 before −1")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            #expect(Light.turns(levels[index]).count == 2 * F.turnable[index].count, "\(levels[index].id) turns")
        }
        let up: [DialTurn] = F.dials([0], [1])
        let down: [DialTurn] = F.dials([0], [-1])
        #expect(up.count == 1 && down.count == 1)
        let once: GardenSetting? = Light.turned(small, small.startSetting, up[0])
        #expect(once == GardenSetting(hues: [11, 2, 1, 7, 5]))
        let twice: GardenSetting? = once.flatMap { Light.turned(small, $0, up[0]) }
        #expect(twice == GardenSetting(hues: [0, 2, 1, 7, 5]), "11 + 1 wraps to 0")
        let back: GardenSetting? = twice.flatMap { Light.turned(small, $0, down[0]) }
        #expect(back == once, "0 − 1 wraps to 11")
        let refused: [DialTurn] = F.dials([4, 8, 1, 3, 9, -1], [1, -1, 1, 1, 1, -1])
        #expect(refused.count == 6)
        for turn in refused {
            #expect(Light.turned(small, small.startSetting, turn) == nil, "control \(turn.control) is refused")
        }
        let wrap: Level = try F.cxWrap()
        #expect(Light.turned(wrap, wrap.startSetting, F.dials([2], [1])[0]) == nil, "a soil bed")
        #expect(Light.turned(wrap, wrap.startSetting, F.dials([3], [1])[0]) == GardenSetting(hues: [7, 9]))
        #expect(Light.turned(small, GardenSetting(hues: [10, 2]), up[0]) == nil, "a short setting")
        var walk: GardenSetting = small.startSetting
        #expect(F.fxWitness.count == 5)
        for turn in F.fxWitness {
            guard let next = Light.turned(small, walk, turn) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            walk = next
        }
        #expect(walk == F.fxSolution, "the 5-step witness reaches the solution")
        #expect(Light.judge(small, walk) == .solved)
    }

    // MARK: Hashes

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let text: String = Self.plainReadoutText(small, F.fxSolution.hues)
        #expect(text == "garden 3x3\nbeds 0:L1;1:F1:1mo;2:L0;3:F5:0;4:L1p;5:F4:4mo;6:L7;7:F3:3mo;8:L5p\n"
                + "panes 0-1:5;0-3:8;2-1:4;4-1:2;2-5:0;4-3:5;6-3:2;4-5:8;4-7:11;8-5:2;6-7:0;8-7:3\n"
                + "judgement solved\n")
        let hash: String = Light.readoutHash(small, F.fxSolution)
        #expect(hash == StableHash.sha256Hex(Array(text.utf8)), "the hash of the independent text")
        #expect(hash.count == 64)
        let startText: String = Self.plainReadoutText(small, small.lampHues)
        #expect(startText.hasPrefix("garden 3x3\nbeds 0:L10;1:F1:0m;2:L2;3:F5:9;"))
        #expect(startText.hasSuffix("\njudgement mismatched:1,5:\n"))
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.lampHues)
            #expect(Light.readoutHash(level, level.startSetting) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let wrapText: String = Self.plainReadoutText(try F.cxWrap(), [7, 9])
        #expect(wrapText == "garden 2x2\nbeds 0:L7;1:F4:4mo;2:S;3:L9\npanes 0-1:0;3-1:0\njudgement solved\n")
        F.checkPin("readout r03-g13-fx-small solution", hash, Self.pinnedSolutionReadout)
    }

    /// The independent digest text: one line per reachable setting, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, settings: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for hues in reached {
            var parts: [String] = []
            for value in hues { parts.append(String(value)) }
            text += parts.joined(separator: ",") + " " + F.plainVerdict(level, hues) + "\n"
        }
        return (text, reached.count)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, settings: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.settings == 1_728, "1,728 reachable settings")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("10,2,1,7,5 mismatched:1,5:\n11,2,1,7,5 mismatched:5:\n9,2,1,7,5 mismatched:1,5:\n"),
                "the first three lines")
        #expect(text.contains("1,0,1,7,5 solved\n"), "the solution is reached")
        let digest: String? = Light.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Light.judgementDigest(small) == digest, "repeatable")
        F.checkPin("digest r03-g13-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let reachable: [Int?] = [1_728, 144, 144, 144, 12, 144, nil, 1_728, nil, nil]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, settings: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.settings == reachable[index], "\(level.id) reachable settings")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Light.judgementDigest(level) == expected, "\(level.id) digest")
        }
        let quad: Level = try F.quad()
        #expect(quad.turnableLamps.count == 4 && Light.judgementDigest(quad) == nil, "nil above 4,096 settings")
        #expect(Light.judgementDigest(levels[1]) == Light.judgementDigest(levels[2]),
                "two certified levels with the same lamps read impossible on every line")
    }

    // MARK: Descriptions

    @Test func descriptionsNameEveryBed() throws {
        let small: Level = try F.fxSmall()
        let start: GardenSetting = small.startSetting
        #expect(Light.describe(small, start, bed: 0) == "r0c0: lamp, hue 10 (diamond, two marks), turnable")
        #expect(Light.describe(small, start, bed: 4) == "r1c1: lamp, hue 1 (circle, two marks), pinned")
        #expect(Light.describe(small, start, bed: 1)
                == "r0c1: flower, must bloom, bloom hue 1 (circle, two marks), mix hue 0 (circle, one mark), closed")
        #expect(Light.describe(small, start, bed: 3) == "r1c0: flower, must stay closed, bloom hue 5 (triangle, "
                + "three marks), mix hue 9 (diamond, one mark), closed")
        #expect(Light.describe(small, start, bed: 7) == "r2c1: flower, must bloom, bloom hue 3 (triangle, one mark), "
                + "mix hue 3 (triangle, one mark), open")
        #expect(Light.describe(small, start, bed: 9) == "" && Light.describe(small, start, bed: -1) == "")
        let wrap: Level = try F.cxWrap()
        #expect(Light.describe(wrap, wrap.startSetting, bed: 2) == "r1c0: soil")
        for level in try F.fixtures() {
            for bed in 0..<(level.rows * level.columns) {
                let text: String = Light.describe(level, level.startSetting, bed: bed)
                #expect(!text.isEmpty, "\(level.id) bed \(bed) is described")
                if let id = Light.bedID(level, bed: bed) { #expect(text.hasPrefix(id + ": ")) }
            }
        }
    }
}
