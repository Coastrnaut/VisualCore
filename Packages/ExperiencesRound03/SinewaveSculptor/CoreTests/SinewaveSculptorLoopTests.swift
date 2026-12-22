// SinewaveSculptorLoopTests — feature R03-G11-01 T-R03G1101-009 (FR-R03G1101-004 … 007, 011; SC-R03G1101-004, 008;
// spec decisions 2, 4 … 6, 8; research S3 … S5, S8). The pinned cosine table, the samples, readouts and judgements
// against an independent evaluation written here (`Double` cosines rounded half even to a table, plain loops for the
// sums and the in-order window match, and a segment–box test by exact parametric clipping in integer fractions, not
// `GridBox2`), the variables and steps, the prefix form (sound on every partial assignment, exact on every full one),
// the dial distance against a breadth-first walk, the descriptions, the readout hash and the judgement digest.
//
// Predictions of the independent model (outside the repository, 2026-12-22), repeated here:
// - r03-g11-fx-small: the start is the circle of radius 192 and reads missedWindow:0; of 576 settings 525 read
//   missedWindow:0, 37 missedWindow:1, 12 missedWindow:2, 1 voidTouched:0,13 (counterexample 2) and 1 solves
//   (amplitudes 6, 1, 1, phases 0, 0, 16; samples 1 (222, 1), 14 (−180, −108), 22 (156, −52)); every coordinate lies
//   within −352 … 352 and 352 is reached; all 576 settings are reachable, the farthest 12 moves away, the solution 4.
// - Prefix form: r03-g11-fx-small 709 prefixes, 637 with a violation, 62 of them partial (the plan's estimate was 636
//   and 61; the independent model of this test file reproduces 637 and 62, every one sound); r03-g11-cx-order 28, 28,
//   4 (the empty prefix included); ss-negative 53, 36, 8.
// - Named loops: the fixture's solution with window 0 at x 223 … 240 reads missedWindow:0 and at x 222 … 240 solves;
//   the windows in the order 1, 2, 0 are met by samples 14, 22, 1 (start 2); in the order 2, 1, 0 they read
//   missedWindow:2; a void x 69 … 89, y −162 … −142 meets edge 19 (from (51, −162) to (96, −112)) only at its corner
//   (69, −142), and the same void from x 70 is clear; with a second void x −140 … −120, y 150 … 160 (touched by edge
//   8) the judgement is still voidTouched:0,19 (voids first); ss-zero's start reads voidTouched:0,0 (a zero-length
//   edge); r03-g11-cx-extra-windows at the solution reads missedWindow:4.
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed hash and fails; the
// lead pins the value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

@Suite struct SinewaveSculptorLoopTests {
    typealias Level = SinewaveSculptorLevel
    typealias Loop = SinewaveSculptorLoop
    typealias F = SculptorFixtures
    typealias E = SinewaveSculptorError

    // MARK: Pinned values (pinned 2026-12-22 after the first host run equalled the Python prediction)

    /// The pinned readout hash of the r03-g11-fx-small solution (amplitudes 6, 1, 1; phases 0, 0, 16). "RECORD" until
    /// the lead pins the value printed by two agreeing host runs; a "RECORD" pin fails.
    static let pinnedSolutionReadout: String =
        "fd82ce226da093a944dcb17fbe4dc6bd872a9484cc64d256ed1be009fe2019f5"
    /// The pinned judgement digest of r03-g11-fx-small (576 settings). "RECORD" until the lead pins the value printed
    /// by two agreeing host runs; a "RECORD" pin fails.
    static let pinnedSmallDigest: String =
        "2cad32dcf43e33a0ff9076cb11646c030fe88e2d1e643b9ad2b61b9b94fcf7ef"

    /// The 24 entries of the spec's table (decision 2).
    static let specTable: [Int] = [32, 31, 28, 23, 16, 8, 0, -8, -16, -23, -28, -31, -32, -31, -28, -23, -16, -8, 0, 8,
                                   16, 23, 28, 31]

    // MARK: Independent evaluation

    /// The table from `Double` cosines: round-half-even(32 · cos(k · 15°)).
    static let plainTable: [Int] = {
        var result: [Int] = []
        for step in 0..<24 {
            let value: Double = 32.0 * cos(Double(step) * Double.pi / 12.0)
            result.append(Int(value.rounded(.toNearestOrEven)))
        }
        return result
    }()

    /// The non-negative remainder of `value` modulo 24.
    static func ring(_ value: Int) -> Int {
        ((value % 24) + 24) % 24
    }

    /// The 24 samples by plain sums over the harmonics.
    static func plainSamples(_ level: Level, _ setting: LoopSetting) -> [(x: Int, y: Int)] {
        var result: [(x: Int, y: Int)] = []
        for sample in 0..<24 {
            var x: Int = 0
            var y: Int = 0
            for index in 0..<level.harmonics.count {
                let angle: Int = level.harmonics[index].frequency * sample + setting.phases[index]
                x += setting.amplitudes[index] * plainTable[ring(angle)]
                y += setting.amplitudes[index] * plainTable[ring(angle - 6)]
            }
            result.append((x: x, y: y))
        }
        return result
    }

    /// Whether (`x`, `y`) lies in `box` (inclusive).
    static func plainInside(_ box: Level.Box, _ x: Int, _ y: Int) -> Bool {
        x >= box.xLo && x <= box.xHi && y >= box.yLo && y <= box.yHi
    }

    /// Whether the closed segment from `from` to `to` meets `box`: parametric clipping of t in 0 … 1 against the four
    /// sides, with t kept as an exact fraction (numerator, positive denominator).
    static func plainSegmentMeets(_ from: (x: Int, y: Int), _ to: (x: Int, y: Int), _ box: Level.Box) -> Bool {
        let dx: Int = to.x - from.x
        let dy: Int = to.y - from.y
        let directions: [Int] = [-dx, dx, -dy, dy]
        let limits: [Int] = [from.x - box.xLo, box.xHi - from.x, from.y - box.yLo, box.yHi - from.y]
        var lowNumerator: Int = 0
        var lowDenominator: Int = 1
        var highNumerator: Int = 1
        var highDenominator: Int = 1
        for side in 0..<4 {
            let direction: Int = directions[side]
            let limit: Int = limits[side]
            if direction == 0 {
                if limit < 0 { return false }
                continue
            }
            let numerator: Int = direction < 0 ? -limit : limit
            let denominator: Int = direction < 0 ? -direction : direction
            if direction < 0 {
                if numerator * lowDenominator > lowNumerator * denominator {
                    lowNumerator = numerator
                    lowDenominator = denominator
                }
            } else if numerator * highDenominator < highNumerator * denominator {
                highNumerator = numerator
                highDenominator = denominator
            }
        }
        return lowNumerator * highDenominator <= highNumerator * lowDenominator
    }

    /// The in-order window match by plain loops: the first start meeting every window, its samples, the best count.
    static func plainMatch(_ level: Level, _ points: [(x: Int, y: Int)]) -> (start: Int?, used: [Int], best: Int) {
        var best: Int = 0
        for start in 0..<24 {
            var met: Int = 0
            var used: [Int] = []
            for offset in 0..<24 {
                let sample: Int = (start + offset) % 24
                if met < level.windows.count && plainInside(level.windows[met], points[sample].x, points[sample].y) {
                    used.append(sample)
                    met += 1
                }
            }
            if met == level.windows.count { return (start, used, met) }
            if met > best { best = met }
        }
        return (nil, [], best)
    }

    /// Every (void, edge) contact by the plain segment test, voids first.
    static func plainContacts(_ level: Level, _ points: [(x: Int, y: Int)]) -> [VoidContact] {
        var result: [VoidContact] = []
        for void in 0..<level.voids.count {
            for edge in 0..<24 where plainSegmentMeets(points[edge], points[(edge + 1) % 24], level.voids[void]) {
                result.append(VoidContact(void: void, edge: edge))
            }
        }
        return result
    }

    /// The physical judgement's canonical text by plain loops (the certified flag ignored).
    static func plainJudge(_ level: Level, _ setting: LoopSetting) -> String {
        let points: [(x: Int, y: Int)] = plainSamples(level, setting)
        let match: (start: Int?, used: [Int], best: Int) = plainMatch(level, points)
        if match.start == nil { return "missedWindow:\(match.best)" }
        let contacts: [VoidContact] = plainContacts(level, points)
        if let first = contacts.first { return "voidTouched:\(first.void),\(first.edge)" }
        return "solved"
    }

    /// The judgement's canonical text by plain loops, "impossible" on a certified level.
    static func plainVerdict(_ level: Level, _ setting: LoopSetting) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, setting)
    }

    /// The failing constraints of a full setting by plain loops: 0 when the windows are missed, 1 + v per touched void.
    static func plainFailures(_ level: Level, _ setting: LoopSetting) -> [Int] {
        let points: [(x: Int, y: Int)] = plainSamples(level, setting)
        var result: [Int] = []
        if plainMatch(level, points).start == nil { result.append(0) }
        for void in 0..<level.voids.count {
            var touched: Bool = false
            for edge in 0..<24 where plainSegmentMeets(points[edge], points[(edge + 1) % 24], level.voids[void]) {
                touched = true
            }
            if touched { result.append(1 + void) }
        }
        return result
    }

    /// An independent variable: a harmonic's amplitude (`isPhase` false) or phase.
    struct PlainVariable {
        let isPhase: Bool
        let index: Int
    }

    /// The adjustable dials in harmonic order, amplitude before phase.
    static func plainVariables(_ level: Level) -> [PlainVariable] {
        var result: [PlainVariable] = []
        for index in 0..<level.harmonics.count {
            if level.harmonics[index].allowedAmplitudes.count > 1 {
                result.append(PlainVariable(isPhase: false, index: index))
            }
            if level.harmonics[index].allowedPhases.count > 1 {
                result.append(PlainVariable(isPhase: true, index: index))
            }
        }
        return result
    }

    /// The values of an independent variable.
    static func plainDomain(_ level: Level, _ variable: PlainVariable) -> [Int] {
        let item: Level.Harmonic = level.harmonics[variable.index]
        return variable.isPhase ? item.allowedPhases : item.allowedAmplitudes
    }

    /// The start setting with independent variable i at `values[i]` of its domain.
    static func plainAssign(_ level: Level, _ values: [Int]) -> LoopSetting {
        var amplitudes: [Int] = []
        var phases: [Int] = []
        for item in level.harmonics {
            amplitudes.append(item.amplitude)
            phases.append(item.phase)
        }
        let list: [PlainVariable] = plainVariables(level)
        for index in 0..<values.count {
            let value: Int = plainDomain(level, list[index])[values[index]]
            if list[index].isPhase { phases[list[index].index] = value } else { amplitudes[list[index].index] = value }
        }
        return LoopSetting(amplitudes: amplitudes, phases: phases)
    }

    /// Every vector of indices with entry i in 0 … sizes[i] − 1, the last entry fastest.
    static func vectors(_ sizes: [Int]) -> [[Int]] {
        var result: [[Int]] = [[]]
        for size in sizes {
            var grown: [[Int]] = []
            for prefix in result {
                for value in 0..<size { grown.append(prefix + [value]) }
            }
            result = grown
        }
        return result
    }

    /// The domain sizes of the independent variables.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for variable in plainVariables(level) { result.append(plainDomain(level, variable).count) }
        return result
    }

    /// Every setting of `level`, the last variable fastest.
    static func plainSettings(_ level: Level) -> [LoopSetting] {
        var result: [LoopSetting] = []
        for values in vectors(sizes(level)) { result.append(plainAssign(level, values)) }
        return result
    }

    /// One independent dial step by `direction` (±1): an amplitude stops at its ends (nil), a phase wraps.
    static func plainStep(_ level: Level, _ setting: LoopSetting, _ variable: PlainVariable,
                          _ direction: Int) -> LoopSetting? {
        let allowed: [Int] = plainDomain(level, variable)
        let current: Int = variable.isPhase ? setting.phases[variable.index] : setting.amplitudes[variable.index]
        var position: Int = 0
        for index in 0..<allowed.count where allowed[index] == current { position = index }
        var result: LoopSetting = setting
        if variable.isPhase {
            result.phases[variable.index] = allowed[(position + direction + allowed.count) % allowed.count]
        } else {
            let next: Int = position + direction
            if next < 0 || next >= allowed.count { return nil }
            result.amplitudes[variable.index] = allowed[next]
        }
        return result
    }

    /// The fixture's harmonics with other windows and voids ("ss-variant", budget 6).
    static func variant(windows: [Level.Box]? = nil, voids: [Level.Box]? = nil) throws(E) -> Level {
        try Level(id: "ss-variant", harmonics: F.smallHarmonics, windows: windows ?? F.smallWindows,
                  voids: voids ?? [F.smallVoid], budget: 6)
    }

    /// The void that edge 19 of the fixture's solution meets only at its corner (69, −142).
    static let cornerVoid: Level.Box = F.box(69, 89, -162, -142)

    // MARK: Table and samples

    @Test func tableIsPinnedAndDerivedFromTheSharedHelper() {
        #expect(Loop.table == Self.specTable, "the 24 entries of decision 2")
        #expect(Loop.table == CyclicProfile.cosineTable(steps: 24, scale: 32), "the shared table")
        #expect(Loop.table == Self.plainTable, "Double cosines rounded half even")
        #expect(Loop.table.count == Level.sampleCount)
        for step in 0..<24 {
            #expect(Loop.table[step] == Loop.table[(24 - step) % 24], "cosine is even (\(step))")
            #expect(Loop.table[step] == -Loop.table[(step + 12) % 24], "a half turn negates (\(step))")
        }
    }

    @Test func samplesMatchTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOrder(), try F.quad()]
        let expectedSettings: [Int] = [576, 24, 1_152]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let settings: [LoopSetting] = Self.plainSettings(level)
            #expect(settings.count == expectedSettings[position], "\(level.id) settings")
            var mismatches: Int = 0
            var largest: Int = 0
            for setting in settings {
                let points: [LoopPoint] = Loop.samples(level, setting)
                let plain: [(x: Int, y: Int)] = Self.plainSamples(level, setting)
                #expect(points.count == 24)
                for sample in 0..<24 {
                    if points[sample].x != plain[sample].x || points[sample].y != plain[sample].y { mismatches += 1 }
                    largest = max(largest, abs(points[sample].x), abs(points[sample].y))
                }
            }
            #expect(mismatches == 0, "\(level.id): every sample equals the plain sum")
            #expect(largest <= 32 * level.reach, "\(level.id): within ±32 · reach")
            if position == 0 { #expect(largest == 352, "the fixture's coordinates reach exactly ±352") }
        }
        let small: Level = try F.fxSmall()
        let start: [LoopPoint] = Loop.samples(small, small.startSetting)
        for sample in 0..<24 {
            let expected: LoopPoint = LoopPoint(x: 6 * Self.specTable[sample],
                                                y: 6 * Self.specTable[(sample + 18) % 24])
            #expect(start[sample] == expected, "the start is the circle of radius 192 (sample \(sample))")
        }
        #expect(start[0] == LoopPoint(x: 192, y: 0) && start[1] == LoopPoint(x: 186, y: 48))
        let solution: [LoopPoint] = Loop.samples(small, F.fxSolution)
        #expect(solution[0] == LoopPoint(x: 208, y: -28), "sample 0")
        #expect(solution[1] == LoopPoint(x: 222, y: 1), "sample 1")
        #expect(solution[14] == LoopPoint(x: -180, y: -108), "sample 14")
        #expect(solution[22] == LoopPoint(x: 156, y: -52), "sample 22")
        let cut: [LoopPoint] = Loop.samples(small, F.voidCutSetting)
        #expect(cut[13] == LoopPoint(x: -201, y: -12) && cut[14] == LoopPoint(x: -168, y: -96), "edge 13")
        let short: [LoopPoint] = Loop.samples(small, LoopSetting(amplitudes: [6], phases: [0]))
        #expect(short == start, "missing entries read the start values")
    }

    // MARK: Readout

    @Test func readoutNamesHarmonicsWindowSamplesAndContacts() throws {
        let small: Level = try F.fxSmall()
        let solved: LoopReadout = Loop.readout(small, F.fxSolution)
        #expect(solved.harmonics == [HarmonicReadout(frequency: 1, amplitude: 6, phase: 0),
                                     HarmonicReadout(frequency: -2, amplitude: 1, phase: 0),
                                     HarmonicReadout(frequency: 3, amplitude: 1, phase: 16)])
        #expect(solved.windowSamples == [1, 14, 22] && solved.windowsMet == 3, "samples 1, 14, 22 from start 0")
        #expect(solved.contacts.isEmpty, "no edge touches the void")
        #expect(solved.samples == Loop.samples(small, F.fxSolution))
        let start: LoopReadout = Loop.readout(small, small.startSetting)
        #expect(!start.harmonics[0].isSilent && start.harmonics[1].isSilent && start.harmonics[2].isSilent)
        #expect(start.windowSamples.isEmpty && start.windowsMet == 0, "no sample reaches x ≥ 208")
        let cut: LoopReadout = Loop.readout(small, F.voidCutSetting)
        #expect(cut.windowSamples == [0, 14, 23] && cut.windowsMet == 3)
        #expect(cut.contacts == [VoidContact(void: 0, edge: 13)], "edge 13 alone cuts the void")
        let two: Level = try Self.variant(voids: [Self.cornerVoid, F.box(-140, -120, 150, 160)])
        #expect(Loop.readout(two, F.fxSolution).contacts == [VoidContact(void: 0, edge: 19),
                                                              VoidContact(void: 1, edge: 8)], "voids in stored order")
        let zero: Level = try F.zero()
        let still: LoopReadout = Loop.readout(zero, zero.startSetting)
        #expect(still.contacts.count == 24, "every zero-length edge at the origin touches the point void")
        #expect(still.windowSamples == [0], "a coinciding sample serves one window")
        let silent: HarmonicReadout = HarmonicReadout(frequency: 2, amplitude: 0, phase: 7)
        #expect(silent.isSilent && silent.phase == 7, "a silent harmonic keeps its phase")
        let levels: [Level] = [small, try F.quad(), try F.zero()]
        for level in levels {
            var mismatches: Int = 0
            for setting in Self.plainSettings(level) {
                let shown: LoopReadout = Loop.readout(level, setting)
                let plain: [(x: Int, y: Int)] = Self.plainSamples(level, setting)
                if shown.contacts != Self.plainContacts(level, plain) { mismatches += 1 }
                let match: (start: Int?, used: [Int], best: Int) = Self.plainMatch(level, plain)
                if shown.windowSamples != match.used || shown.windowsMet != match.best { mismatches += 1 }
            }
            #expect(mismatches == 0, "\(level.id): contacts and window samples equal the plain evaluation")
        }
    }

    // MARK: Judgements

    /// One named loop: a label, the level, the setting, the expected judgement text and window samples.
    struct NamedLoop {
        let label: String
        let level: Level
        let setting: LoopSetting
        let judgement: String
        let windowSamples: [Int]
    }

    /// The named loops of the file header.
    static func namedLoops() throws -> [NamedLoop] {
        let small: Level = try F.fxSmall()
        let windows: [Level.Box] = F.smallWindows
        let solution: LoopSetting = F.fxSolution
        var result: [NamedLoop] = []
        result.append(NamedLoop(label: "the fixture's solution", level: small, setting: solution,
                                judgement: "solved", windowSamples: [1, 14, 22]))
        result.append(NamedLoop(label: "sample 1 one unit outside window 0",
                                level: try variant(windows: [F.box(223, 240, -16, 16), windows[1], windows[2]]),
                                setting: solution, judgement: "missedWindow:0", windowSamples: []))
        result.append(NamedLoop(label: "sample 1 exactly on window 0's edge",
                                level: try variant(windows: [F.box(222, 240, -16, 16), windows[1], windows[2]]),
                                setting: solution, judgement: "solved", windowSamples: [1, 14, 22]))
        result.append(NamedLoop(label: "windows met only from start 2",
                                level: try variant(windows: [windows[1], windows[2], windows[0]]),
                                setting: solution, judgement: "solved", windowSamples: [14, 22, 1]))
        result.append(NamedLoop(label: "windows in reverse order",
                                level: try variant(windows: [windows[2], windows[1], windows[0]]),
                                setting: solution, judgement: "missedWindow:2", windowSamples: []))
        result.append(NamedLoop(label: "edge 19 touches a void at its corner",
                                level: try variant(voids: [Self.cornerVoid]), setting: solution,
                                judgement: "voidTouched:0,19", windowSamples: [1, 14, 22]))
        result.append(NamedLoop(label: "the same void one unit right is clear",
                                level: try variant(voids: [F.box(70, 89, -162, -142)]), setting: solution,
                                judgement: "solved", windowSamples: [1, 14, 22]))
        result.append(NamedLoop(label: "edge 13 cuts the void between two clear samples", level: small,
                                setting: F.voidCutSetting, judgement: "voidTouched:0,13", windowSamples: [0, 14, 23]))
        let zero: Level = try F.zero()
        result.append(NamedLoop(label: "a zero-length edge in a void", level: zero, setting: zero.startSetting,
                                judgement: "voidTouched:0,0", windowSamples: [0]))
        result.append(NamedLoop(label: "two voids touched: void 0 first although edge 8 comes earlier",
                                level: try variant(voids: [Self.cornerVoid, F.box(-140, -120, 150, 160)]),
                                setting: solution, judgement: "voidTouched:0,19", windowSamples: [1, 14, 22]))
        result.append(NamedLoop(label: "one sample cannot serve two windows", level: try F.cxExtraWindows(),
                                setting: solution, judgement: "missedWindow:4", windowSamples: []))
        let order: Level = try F.cxOrder()
        result.append(NamedLoop(label: "a certified level", level: order, setting: order.startSetting,
                                judgement: "impossible", windowSamples: []))
        return result
    }

    @Test func namedLoopsMatchTheIndependentEvaluation() throws {
        let loops: [NamedLoop] = try Self.namedLoops()
        #expect(loops.count >= 8, "at least 8 fixed loops")
        for item in loops {
            let judgement: LoopJudgement = Loop.judge(item.level, item.setting)
            #expect(judgement.canonicalText == item.judgement, "\(item.label)")
            #expect(judgement.canonicalText == Self.plainVerdict(item.level, item.setting), "\(item.label): plain")
            #expect(Loop.readout(item.level, item.setting).windowSamples == item.windowSamples, "\(item.label)")
        }
        let order: Level = try F.cxOrder()
        #expect(Loop.judge(order, order.startSetting) == .impossible, "the flag decides before the loop is read")
        #expect(Loop.physicalJudge(order, order.startSetting) == .missedWindow(window: 2),
                "the loop turns the other way")
        let small: Level = try F.fxSmall()
        #expect(Loop.judge(small, small.startSetting) == .missedWindow(window: 0))
        #expect(Loop.judge(small, F.voidCutSetting) == .voidTouched(void: 0, edge: 13))
        #expect(Loop.judge(small, F.fxSolution) == .solved)
        #expect(LoopJudgement.solved.canonicalText == "solved")
        #expect(LoopJudgement.impossible.canonicalText == "impossible")
        #expect(LoopJudgement.missedWindow(window: 4).canonicalText == "missedWindow:4")
        #expect(LoopJudgement.voidTouched(void: 1, edge: 23).canonicalText == "voidTouched:1,23")
    }

    @Test func everySettingOfTheSmallLevelsMatches() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOrder(), try F.cxOrderOwn(), try F.cxExtraWindows(),
                               try F.still(), try F.quad(), try F.five(), try F.negative(), try F.zero()]
        let expectedSolved: [Int] = [1, 0, 17, 0, 1, 3, 1, 4, 0]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            var mismatches: Int = 0
            var solved: Int = 0
            var counts: [String: Int] = [:]
            for setting in Self.plainSettings(level) {
                let text: String = Loop.judge(level, setting).canonicalText
                if text != Self.plainVerdict(level, setting) { mismatches += 1 }
                if Loop.physicalJudge(level, setting).canonicalText == "solved" { solved += 1 }
                counts[text, default: 0] += 1
            }
            #expect(mismatches == 0, "\(level.id): every setting equals the independent evaluation")
            #expect(solved == expectedSolved[position], "\(level.id) solving settings")
            if position == 0 {
                #expect(counts == ["missedWindow:0": 525, "missedWindow:1": 37, "missedWindow:2": 12,
                                   "voidTouched:0,13": 1, "solved": 1], "the fixture's outcomes")
            }
            if position == 1 { #expect(counts == ["impossible": 24], "every setting of a certified level") }
        }
    }

    // MARK: Variables, settings and steps

    @Test func variablesFollowTheHarmonicOrder() throws {
        let small: Level = try F.fxSmall()
        #expect(Loop.variables(small) == [.amplitude(harmonic: 1), .phase(harmonic: 1), .amplitude(harmonic: 2),
                                          .phase(harmonic: 2)], "fixed dials are not variables")
        #expect(Loop.domain(small, .amplitude(harmonic: 1)) == [0, 1, 2, 3])
        #expect(Loop.domain(small, .phase(harmonic: 2)) == [0, 4, 8, 12, 16, 20])
        #expect(Loop.domain(small, .phase(harmonic: 0)) == [0], "a fixed dial's one value")
        #expect(Loop.domain(small, .phase(harmonic: 3)).isEmpty && Loop.domain(small, .amplitude(harmonic: -1)).isEmpty)
        let negative: Level = try F.negative()
        #expect(Loop.variables(negative) == [.phase(harmonic: 0), .amplitude(harmonic: 1), .phase(harmonic: 1)],
                "a fixed amplitude leaves its phase first")
        let still: Level = try F.still()
        let six: Level = try F.six()
        let order: Level = try F.cxOrder()
        #expect(Loop.variables(still).isEmpty)
        #expect(Loop.constraintCount(small) == 2 && Loop.constraintCount(six) == 9)
        #expect(Loop.constraintCount(order) == 1, "no void: the windows only")
        let levels: [Level] = try F.fixtures()
        for level in levels {
            var product: Int = 1
            var mismatches: Int = 0
            let plain: [PlainVariable] = Self.plainVariables(level)
            let list: [LoopDial] = Loop.variables(level)
            #expect(list.count == plain.count, "\(level.id)")
            for index in 0..<min(list.count, plain.count) {
                let domain: [Int] = Loop.domain(level, list[index])
                if domain != Self.plainDomain(level, plain[index]) { mismatches += 1 }
                if list[index].harmonic != plain[index].index { mismatches += 1 }
                product *= domain.count
            }
            #expect(mismatches == 0, "\(level.id): variables in harmonic order, amplitude first")
            #expect(product == level.settingCount, "\(level.id): the domains span the settings")
        }
    }

    @Test func settingFromValuesNeedsOneValidIndexPerVariable() throws {
        let small: Level = try F.fxSmall()
        #expect(Loop.setting(small, values: [1, 0, 1, 4]) == F.fxSolution)
        #expect(Loop.setting(small, values: [1, 2, 1, 5]) == F.voidCutSetting)
        #expect(Loop.setting(small, values: [0, 0, 0, 0]) == small.startSetting)
        #expect(Loop.setting(small, values: [1, 0, 1]) == nil, "too few")
        #expect(Loop.setting(small, values: [1, 0, 1, 4, 0]) == nil, "too many")
        #expect(Loop.setting(small, values: [4, 0, 1, 4]) == nil, "outside a domain")
        #expect(Loop.setting(small, values: [1, -1, 1, 4]) == nil, "negative")
        let still: Level = try F.still()
        #expect(Loop.setting(still, values: []) == still.startSetting, "no variable")
        for values in Self.vectors(Self.sizes(small)) {
            #expect(Loop.setting(small, values: values) == Self.plainAssign(small, values))
        }
    }

    @Test func steppedStopsAmplitudesWrapsPhasesAndRefuses() throws {
        let small: Level = try F.fxSmall()
        let start: LoopSetting = small.startSetting
        let up: LoopSetting? = Loop.stepped(small, start, dial: .amplitude(harmonic: 1), direction: 1)
        #expect(up == LoopSetting(amplitudes: [6, 1, 0], phases: [0, 0, 0]), "add harmonic 1")
        #expect(Loop.stepped(small, start, dial: .amplitude(harmonic: 1), direction: -1) == nil, "amplitude stop at 0")
        let top: LoopSetting = LoopSetting(amplitudes: [6, 3, 2], phases: [0, 0, 0])
        #expect(Loop.stepped(small, top, dial: .amplitude(harmonic: 1), direction: 1) == nil, "amplitude stop at 3")
        #expect(Loop.stepped(small, top, dial: .amplitude(harmonic: 2), direction: 1) == nil, "amplitude stop at 2")
        #expect(Loop.stepped(small, top, dial: .amplitude(harmonic: 2), direction: -1)
                == LoopSetting(amplitudes: [6, 3, 1], phases: [0, 0, 0]))
        let back: LoopSetting? = Loop.stepped(small, start, dial: .phase(harmonic: 2), direction: -1)
        #expect(back == LoopSetting(amplitudes: [6, 0, 0], phases: [0, 0, 20]), "0 → 20 on the ring")
        let last: LoopSetting = LoopSetting(amplitudes: [6, 0, 0], phases: [0, 21, 0])
        #expect(Loop.stepped(small, last, dial: .phase(harmonic: 1), direction: 1)
                == LoopSetting(amplitudes: [6, 0, 0], phases: [0, 0, 0]), "21 → 0 wraps")
        #expect(Loop.stepped(small, start, dial: .phase(harmonic: 1), direction: 1)
                == LoopSetting(amplitudes: [6, 0, 0], phases: [0, 3, 0]), "a silent harmonic's phase turns")
        #expect(Loop.stepped(small, start, dial: .amplitude(harmonic: 0), direction: 1) == nil, "fixed amplitude")
        #expect(Loop.stepped(small, start, dial: .phase(harmonic: 0), direction: 1) == nil, "fixed phase")
        #expect(Loop.stepped(small, start, dial: .phase(harmonic: 3), direction: 1) == nil, "no harmonic 3")
        #expect(Loop.stepped(small, start, dial: .amplitude(harmonic: 1), direction: 0) == nil, "direction 0")
        #expect(Loop.stepped(small, start, dial: .amplitude(harmonic: 1), direction: 2) == nil, "direction 2")
        let short: LoopSetting = LoopSetting(amplitudes: [6, 0], phases: [0, 0, 0])
        #expect(Loop.stepped(small, short, dial: .amplitude(harmonic: 1), direction: 1) == nil, "another shape")
        let outside: LoopSetting = LoopSetting(amplitudes: [6, 0, 0], phases: [0, 1, 0])
        #expect(Loop.stepped(small, outside, dial: .phase(harmonic: 1), direction: 1) == nil, "a phase off its list")
        let unlisted: LoopSetting = LoopSetting(amplitudes: [6, 5, 0], phases: [0, 0, 0])
        #expect(Loop.stepped(small, unlisted, dial: .amplitude(harmonic: 1), direction: -1) == nil,
                "an amplitude off its list")
        var mismatches: Int = 0
        let list: [PlainVariable] = Self.plainVariables(small)
        let dials: [LoopDial] = Loop.variables(small)
        for setting in Self.plainSettings(small) {
            for index in 0..<list.count {
                for direction in [1, -1] {
                    let stepped: LoopSetting? = Loop.stepped(small, setting, dial: dials[index], direction: direction)
                    if stepped != Self.plainStep(small, setting, list[index], direction) { mismatches += 1 }
                }
            }
        }
        #expect(mismatches == 0, "every step of every setting equals the plain step")
    }

    // MARK: Prefix form

    @Test func prefixFormIsSoundAndExact() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOrder(), try F.negative()]
        let expectedPrefixes: [Int] = [709, 28, 53]
        let expectedReported: [Int] = [637, 28, 36]
        let expectedPartial: [Int] = [62, 4, 8]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let domainSizes: [Int] = Self.sizes(level)
            let constraints: Int = Loop.constraintCount(level)
            var solving: Set<[Int]> = []
            for values in Self.vectors(domainSizes)
                where Self.plainJudge(level, Self.plainAssign(level, values)) == "solved" {
                solving.insert(values)
            }
            var prefixes: Int = 0
            var reported: Int = 0
            var partialReported: Int = 0
            var unsound: Int = 0
            var inexact: Int = 0
            var disordered: Int = 0
            for length in 0...domainSizes.count {
                let head: [Int] = Array(domainSizes[0..<length])
                let tail: [Int] = Array(domainSizes[length..<domainSizes.count])
                let full: Bool = length == domainSizes.count
                for prefix in Self.vectors(head) {
                    prefixes += 1
                    let first: Int? = Loop.firstViolation(level, prefix: prefix)
                    var lowest: Int? = nil
                    for constraint in 0..<constraints {
                        let violated: Bool = Loop.violates(level, prefix: prefix, constraint: constraint)
                        if violated && lowest == nil { lowest = constraint }
                    }
                    if first != lowest { disordered += 1 }
                    if first != nil { reported += 1 }
                    if full {
                        let failures: [Int] = Self.plainFailures(level, Self.plainAssign(level, prefix))
                        for constraint in 0..<constraints {
                            let violated: Bool = Loop.violates(level, prefix: prefix, constraint: constraint)
                            if violated != failures.contains(constraint) { inexact += 1 }
                        }
                        if first != failures.first { disordered += 1 }
                        if (first == nil) != solving.contains(prefix) { disordered += 1 }
                        continue
                    }
                    guard first != nil else { continue }
                    partialReported += 1
                    if first != 0 { disordered += 1 }
                    for rest in Self.vectors(tail) where solving.contains(prefix + rest) { unsound += 1 }
                }
            }
            #expect(unsound == 0, "\(level.id): no refuted prefix completes into a solution (sound)")
            #expect(inexact == 0, "\(level.id): a full prefix violates exactly its failing constraints")
            #expect(disordered == 0, "\(level.id): the first violation is the judgement's first failure")
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(reported == expectedReported[position], "\(level.id) prefixes with a violation")
            #expect(partialReported == expectedPartial[position], "\(level.id) refuted partial prefixes")
        }
    }

    @Test func prefixFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Loop.firstViolation(small, prefix: []) == nil, "the empty prefix of the fixture can still solve")
        #expect(Loop.firstViolation(small, prefix: [1, 0, 1, 4]) == nil, "the solution violates nothing")
        #expect(Loop.firstViolation(small, prefix: [1, 2, 1, 5]) == 1, "counterexample 2 violates void 0 (1 + 0)")
        #expect(Loop.violates(small, prefix: [1, 2, 1, 5], constraint: 0) == false, "its windows are met")
        #expect(Loop.firstViolation(small, prefix: [0, 0, 0, 0]) == 0, "the start misses window 0")
        #expect(Loop.firstViolation(small, prefix: [1, 0, 1, 4, 3]) == nil, "entries past the variables are ignored")
        #expect(Loop.firstViolation(small, prefix: [1, 0, 1, 9]) == Loop.firstViolation(small, prefix: [1, 0, 1]),
                "an entry outside its domain is unassigned")
        #expect(Loop.firstViolation(small, prefix: [2, 4]) == 0, "amplitude 2 at phase 12 cannot reach the windows")
        #expect(Loop.violates(small, prefix: [2, 4], constraint: 1) == false, "voids wait for a full setting")
        #expect(Loop.violates(small, prefix: [0, 0, 0, 0], constraint: 2) == false, "no constraint 2")
        #expect(Loop.violates(small, prefix: [0, 0, 0, 0], constraint: -1) == false, "no constraint −1")
        let order: Level = try F.cxOrder()
        #expect(Loop.firstViolation(order, prefix: []) == 0, "a reach of 64 cannot turn the loop around")
        #expect(Loop.firstViolation(order, prefix: [1, 0]) == 0, "the certified flag is not a constraint")
        let zero: Level = try F.zero()
        #expect(Loop.firstViolation(zero, prefix: []) == nil)
        #expect(Loop.firstViolation(zero, prefix: [0, 0, 0]) == 1, "the silent start touches the point void")
        let still: Level = try F.still()
        #expect(Loop.firstViolation(still, prefix: []) == nil, "no variable: the empty prefix is full and solves")
    }

    // MARK: Dial distance

    @Test func dialStepsEqualTheBreadthFirstMoveCount() throws {
        let small: Level = try F.fxSmall()
        let list: [PlainVariable] = Self.plainVariables(small)
        let start: LoopSetting = small.startSetting
        var depth: [LoopSetting: Int] = [start: 0]
        var frontier: [LoopSetting] = [start]
        var deepest: Int = 0
        while !frontier.isEmpty {
            var next: [LoopSetting] = []
            for board in frontier {
                let moves: Int = depth[board] ?? 0
                for variable in list {
                    for direction in [1, -1] {
                        guard let after = Self.plainStep(small, board, variable, direction) else { continue }
                        if depth[after] != nil { continue }
                        depth[after] = moves + 1
                        deepest = max(deepest, moves + 1)
                        next.append(after)
                    }
                }
            }
            frontier = next
        }
        #expect(depth.count == 576, "every setting is reachable")
        #expect(deepest == 12, "the farthest setting is 12 moves away")
        #expect(depth[F.fxSolution] == 4, "the fewest-move witness has 4 moves")
        var mismatches: Int = 0
        for (board, moves) in depth {
            if Loop.dialSteps(small, from: start, to: board) != moves { mismatches += 1 }
            if Loop.dialSteps(small, from: board, to: start) != moves { mismatches += 1 }
        }
        #expect(mismatches == 0, "dialSteps equals the breadth-first move count both ways")
        #expect(Loop.dialSteps(small, from: start, to: LoopSetting(amplitudes: [6, 0], phases: [0, 0, 0])) == nil,
                "another shape")
        #expect(Loop.dialSteps(small, from: start, to: LoopSetting(amplitudes: [6, 0, 0], phases: [0, 0])) == nil)
        #expect(Loop.dialSteps(small, from: start, to: LoopSetting(amplitudes: [6, 4, 0], phases: [0, 0, 0])) == nil,
                "an amplitude outside its list")
        #expect(Loop.dialSteps(small, from: start, to: LoopSetting(amplitudes: [6, 0, 0], phases: [0, 1, 0])) == nil,
                "a phase outside its list")
        #expect(Loop.dialSteps(small, from: start, to: LoopSetting(amplitudes: [5, 0, 0], phases: [0, 0, 0])) == nil,
                "a fixed amplitude changed")
        #expect(Loop.dialSteps(small, from: LoopSetting(amplitudes: [6, 0, 2], phases: [0, 21, 0]),
                               to: LoopSetting(amplitudes: [6, 3, 0], phases: [0, 0, 12])) == 3 + 2 + 1 + 3,
                "amplitudes do not wrap (3 + 2), phases do (1 + 3)")
    }

    // MARK: Descriptions

    @Test func descriptionsNameEveryValue() throws {
        let small: Level = try F.fxSmall()
        #expect(Loop.describe(small, F.fxSolution, harmonic: 2)
                == "harmonic 2: frequency 3, amplitude 1, phase 16 (240 degrees), sounding; amplitude adjustable, "
                + "phase adjustable")
        #expect(Loop.describe(small, small.startSetting, harmonic: 1)
                == "harmonic 1: frequency -2, amplitude 0, phase 0 (0 degrees), silent; amplitude adjustable, "
                + "phase adjustable")
        #expect(Loop.describe(small, small.startSetting, harmonic: 0)
                == "harmonic 0: frequency 1, amplitude 6, phase 0 (0 degrees), sounding; amplitude fixed, phase fixed")
        #expect(Loop.describe(small, F.fxSolution, window: 1) == "window 1: x -192 to -160, y -128 to -96, met by "
                + "sample 14")
        #expect(Loop.describe(small, small.startSetting, window: 0) == "window 0: x 208 to 240, y -16 to 16, not met "
                + "in order (0 of 3 windows met in order)")
        #expect(Loop.describe(small, F.voidCutSetting, void: 0) == "void 0: x -212 to -188, y -68 to -44, touched by "
                + "edge 13")
        #expect(Loop.describe(small, F.fxSolution, void: 0) == "void 0: x -212 to -188, y -68 to -44, clear")
        let zero: Level = try F.zero()
        var edges: [String] = []
        for edge in 0..<24 { edges.append(String(edge)) }
        #expect(Loop.describe(zero, zero.startSetting, void: 0) == "void 0: x 0 to 0, y 0 to 0, touched by edges "
                + edges.joined(separator: ", "))
        #expect(Loop.describe(small, F.fxSolution, harmonic: 3).isEmpty)
        #expect(Loop.describe(small, F.fxSolution, harmonic: -1).isEmpty)
        #expect(Loop.describe(small, F.fxSolution, window: 3).isEmpty)
        #expect(Loop.describe(small, F.fxSolution, void: 1).isEmpty)
    }

    // MARK: Control ids and values

    @Test func controlIDsAreCanonical() throws {
        #expect(LoopDial.amplitude(harmonic: 0).controlID == "harmonic0.amplitude")
        #expect(LoopDial.phase(harmonic: 5).controlID == "harmonic5.phase")
        #expect(LoopDial(controlID: "harmonic2.amplitude") == .amplitude(harmonic: 2))
        #expect(LoopDial(controlID: "harmonic0.phase") == .phase(harmonic: 0))
        #expect(LoopDial(controlID: "harmonic12.phase") == .phase(harmonic: 12), "existence is the level's question")
        #expect(LoopDial(controlID: "harmonic10.amplitude")?.controlID == "harmonic10.amplitude")
        #expect(LoopDial.phase(harmonic: 3).harmonic == 3 && LoopDial.amplitude(harmonic: 1).harmonic == 1)
        let refused: [String] = ["harmonic-1.phase", "harmonic01.phase", "harmonic00.amplitude", "harmonic+1.phase",
                                 "harmonic0.colour", "harmonic.phase", "harmonic.amplitude", "harmonic0",
                                 "harmonic0.", "Harmonic0.phase", "harmonic0.phase.x", "harmonic 0.phase",
                                 "harmonic0.phase.amplitude", "bed0.mode", ""]
        for text in refused {
            #expect(LoopDial(controlID: text) == nil, "\(text)")
        }
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let dials: [LoopDial] = [.amplitude(harmonic: 1), .phase(harmonic: 2)]
        for dial in dials {
            #expect(try JSONDecoder().decode(LoopDial.self, from: try encoder.encode(dial)) == dial)
        }
        let point: LoopPoint = LoopPoint(x: -201, y: -12)
        #expect(String(decoding: try encoder.encode(point), as: UTF8.self) == "{\"x\":-201,\"y\":-12}")
        #expect(try JSONDecoder().decode(LoopPoint.self, from: try encoder.encode(point)) == point)
    }

    // MARK: Hashes

    /// The readout text by the plain evaluation (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ setting: LoopSetting) -> String {
        var harmonicText: [String] = []
        for index in 0..<level.harmonics.count {
            harmonicText.append("\(level.harmonics[index].frequency):\(setting.amplitudes[index]):"
                                + "\(setting.phases[index])")
        }
        let points: [(x: Int, y: Int)] = plainSamples(level, setting)
        var sampleText: [String] = []
        for point in points { sampleText.append("\(point.x),\(point.y)") }
        let match: (start: Int?, used: [Int], best: Int) = plainMatch(level, points)
        var usedText: [String] = []
        for sample in match.used { usedText.append(String(sample)) }
        var contactText: [String] = []
        for contact in plainContacts(level, points) { contactText.append("\(contact.void):\(contact.edge)") }
        return "harmonics " + harmonicText.joined(separator: ",") + "\nsamples " + sampleText.joined(separator: ";")
            + "\nwindows " + usedText.joined(separator: ",") + "\nmet \(match.best)\ncontacts "
            + contactText.joined(separator: ",") + "\n"
    }

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let text: String = Self.plainReadoutText(small, F.fxSolution)
        #expect(text.hasPrefix("harmonics 1:6:0,-2:1:0,3:1:16\nsamples 208,-28;222,1;212,52;"))
        #expect(text.hasSuffix(";156,-52;183,-40\nwindows 1,14,22\nmet 3\ncontacts \n"))
        let hash: String = Loop.readoutHash(small, F.fxSolution)
        #expect(hash == StableHash.sha256Hex(Array(text.utf8)), "the hash of the independent text")
        #expect(hash.count == 64)
        let cutText: String = Self.plainReadoutText(small, F.voidCutSetting)
        #expect(cutText.hasSuffix("\nwindows 0,14,23\nmet 3\ncontacts 0:13\n"))
        #expect(Loop.readoutHash(small, F.voidCutSetting) == StableHash.sha256Hex(Array(cutText.utf8)))
        let startText: String = Self.plainReadoutText(small, small.startSetting)
        #expect(startText.hasSuffix("\nwindows \nmet 0\ncontacts \n"), "no window met")
        #expect(Loop.readoutHash(small, small.startSetting) == StableHash.sha256Hex(Array(startText.utf8)))
        let six: Level = try F.six()
        let sixText: String = Self.plainReadoutText(six, six.startSetting)
        #expect(Loop.readoutHash(six, six.startSetting) == StableHash.sha256Hex(Array(sixText.utf8)), "six harmonics")
        F.checkPin("readout r03-g11-fx-small solution", hash, Self.pinnedSolutionReadout)
    }

    /// The independent breadth-first walk: the digest text of every reachable setting, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, boards: Int)? {
        let list: [PlainVariable] = plainVariables(level)
        var seen: Set<LoopSetting> = [level.startSetting]
        var queue: [LoopSetting] = [level.startSetting]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let current: LoopSetting = queue[head]
            head += 1
            text += current.line + " " + plainVerdict(level, current) + "\n"
            for variable in list {
                for direction in [1, -1] {
                    guard let next = plainStep(level, current, variable, direction) else { continue }
                    if seen.contains(next) { continue }
                    seen.insert(next)
                    if seen.count > limit { return nil }
                    queue.append(next)
                }
            }
        }
        return (text, queue.count)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, boards: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.boards == 576, "576 reachable settings")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("a=6,0,0;p=0,0,0 missedWindow:0\na=6,1,0;p=0,0,0 missedWindow:1\n"
                               + "a=6,0,0;p=0,3,0 missedWindow:0\n"), "the first three lines")
        #expect(text.contains("a=6,1,1;p=0,0,16 solved\n"), "the solution is reached")
        #expect(text.contains("a=6,1,1;p=0,6,20 voidTouched:0,13\n"), "counterexample 2 is reached")
        let digest: String? = Loop.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Loop.judgementDigest(small) == digest, "repeatable")
        F.checkPin("digest r03-g11-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let order: Level = try F.cxOrder()
        let orderText: String = Self.plainDigestText(order, limit: 4_096)?.text ?? ""
        #expect(orderText.contains(" impossible\n") && !orderText.contains("missedWindow"), "a certified level")
        #expect(Loop.judgementDigest(order) == StableHash.sha256Hex(Array(orderText.utf8)))
        let still: Level = try F.still()
        #expect(Loop.judgementDigest(still) == StableHash.sha256Hex(Array("a=4;p=0 solved\n".utf8)), "one setting")
    }

    @Test func judgementDigestIsNilAbove4096Settings() throws {
        let six: Level = try F.six()
        #expect(six.settingCount == 15_552, "every dial moves on its own, so every setting is reachable")
        #expect(Loop.judgementDigest(six) == nil, "more than 4,096 settings")
        let quad: Level = try F.quad()
        #expect(Loop.judgementDigest(quad) != nil, "1,152 settings are within the limit")
    }
}
