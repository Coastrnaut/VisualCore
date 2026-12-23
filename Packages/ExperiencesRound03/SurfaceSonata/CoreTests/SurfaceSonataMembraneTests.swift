// SurfaceSonataMembraneTests — feature R03-G14-01 T-R03G1401-010 (FR-R03G1401-004 … 007, 010, 011; SC-R03G1401-004,
// 008; spec decisions 1 … 5; research S3 … S5, S8, S9; analyze amendment I1). The dial ids, the shared table, the
// heights, rolls, readouts and judgements against the independent evaluation of `SonataFixtures` (its own cosine
// list, its own wrap and its own downhill walk), the named membranes, the solution counts, the constraint form (exact
// on every full setting, silent on every shorter prefix), the variables and domain, the dial turns with their stops,
// the readout hash, the judgement digest and the descriptions.
//
// Predictions of the independent model (outside the repository, 2026-12-22), repeated here:
// - r03-g14-fx-small: start heights 72, 12, −40, −59, −54, −47, −56, −63, −46, 5, 64, 92, 72, 20, −24, −37, −26, −17,
//   −24, −33, −18, 27, 80, 100; bead 0 rests on 7, bead 1 rolls 14 → 15, bead 2 20 → 19 (unsettled::0:); the solution
//   (frequencies 4, 3, 2, phases 1, 2, 1) rolls 7 → 8, 14 → 15 → 16 and 20 → 19; 6 turns at the start.
// - The readout hash of the fixture's solution 89c43678…df6cec69 and the judgement digest of the fixture b01e4116…
//   ae0205b0 (2,304 reachable settings), both over the texts written in this file.
// - Counterexamples: teeter at frequency 2 phase 10 (unsettled:0::); collision at frequency 1 phase 1
//   (unsettled:::0,1); the steep solution's path 2 → 3 → 4.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

@Suite struct SurfaceSonataMembraneTests {
    typealias Level = SurfaceSonataLevel
    typealias Membrane = SurfaceSonataMembrane
    typealias F = SonataFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g14-fx-small solution. "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; a "RECORD" pin fails.
    static let pinnedSolutionReadout: String =
        "89c43678c098c1603a24701a0af6fb9bcbc17e06f0390e00ee59d372df6cec69"

    /// The pinned judgement digest of r03-g14-fx-small (2,304 reachable settings). "RECORD" likewise.
    static let pinnedSmallDigest: String =
        "b01e4116640c67c198ec4bff8b37795bbc041c356357af2fdd55deacae0205b0"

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

    /// The setting of the full value vector `values` (one domain value per turnable patch), by plain arithmetic.
    static func plainSetting(_ level: Level, _ values: [Int]) -> SonataSetting {
        var setting: SonataSetting = SonataSetting(frequencies: level.frequencies, phases: level.phases)
        let patches: [Int] = F.plainTurnable(level)
        for position in 0..<patches.count {
            setting.frequencies[patches[position]] = values[position] / 12 + 1
            setting.phases[patches[position]] = values[position] % 12
        }
        return setting
    }

    /// The three plain constraint flags (teeter, outside, collision) of `setting`.
    static func plainFlags(_ level: Level, _ setting: SonataSetting) -> [Bool] {
        var flags: [Bool] = [false, false, false]
        for bead in F.plainBeads(level, setting) {
            if bead.teeters { flags[0] = true }
            if !bead.teeters && !bead.inCradle { flags[1] = true }
            if bead.colliding { flags[2] = true }
        }
        return flags
    }

    /// The readout text by the independent evaluation (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ setting: SonataSetting) -> String {
        var heights: [String] = []
        for value in F.plainHeights(level, setting) { heights.append(String(value)) }
        var patches: [String] = []
        for patch in 0..<level.amplitudes.count {
            let dials: String = "f\(setting.frequencies[patch])p\(setting.phases[patch])"
            patches.append("\(patch):a\(level.amplitudes[patch])" + dials + (level.pinned.contains(patch) ? "#" : ""))
        }
        var beads: [String] = []
        let plain: [F.PlainBead] = F.plainBeads(level, setting)
        for bead in 0..<plain.count {
            var steps: [String] = []
            for sample in plain[bead].path { steps.append(String(sample)) }
            var flags: String = plain[bead].teeters ? "t" : ""
            if plain[bead].inCradle { flags += "i" }
            if plain[bead].colliding { flags += "x" }
            let cradle: String = ":c\(level.cradleStarts[bead])+\(level.cradleLengths[bead])"
            beads.append("\(bead):" + steps.joined(separator: ">") + cradle + flags)
        }
        var text: String = "membrane 24\nheights " + heights.joined(separator: ",")
        text += "\npatches " + patches.joined(separator: ";")
        text += "\nbeads " + beads.joined(separator: ";")
        return text + "\njudgement " + F.plainJudge(level, setting) + "\n"
    }

    /// The independent digest text: one line per reachable setting, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, settings: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for setting in reached { text += F.plainLine(setting) + " " + F.plainVerdict(level, setting) + "\n" }
        return (text, reached.count)
    }

    /// The number of mismatches between the kernel and the independent evaluation at `setting`: heights, rolls,
    /// readout and both judgements.
    static func mismatches(_ level: Level, _ setting: SonataSetting) -> Int {
        var count: Int = 0
        let plainHeights: [Int] = F.plainHeights(level, setting)
        if Membrane.heights(level, setting) != plainHeights { count += 1 }
        let plain: [F.PlainBead] = F.plainBeads(level, setting)
        let rolls: [CyclicDescent] = Membrane.rolls(level, setting)
        if rolls.count != plain.count { return count + 1 }
        for bead in 0..<plain.count {
            let roll: CyclicDescent = rolls[bead]
            if roll.path != plain[bead].path || roll.teeters != plain[bead].teeters { count += 1 }
            if roll.rest != plain[bead].rest { count += 1 }
        }
        let readout: SonataReadout = Membrane.readout(level, setting)
        if readout.heights != plainHeights { count += 1 }
        if readout.patches.count != level.amplitudes.count || readout.beads.count != plain.count { return count + 1 }
        for patch in 0..<level.amplitudes.count {
            let expected: SonataPatchReadout = SonataPatchReadout(
                amplitude: level.amplitudes[patch], frequency: setting.frequencies[patch],
                phase: setting.phases[patch], isPinned: level.pinned.contains(patch))
            if readout.patches[patch] != expected { count += 1 }
        }
        for bead in 0..<plain.count {
            let expected: SonataBeadReadout = SonataBeadReadout(
                start: level.beads[bead], path: plain[bead].path, rest: plain[bead].rest,
                cradleStart: level.cradleStarts[bead], cradleLength: level.cradleLengths[bead],
                teeters: plain[bead].teeters, inCradle: plain[bead].inCradle, colliding: plain[bead].colliding)
            if readout.beads[bead] != expected { count += 1 }
        }
        if Membrane.physicalJudge(level, setting).canonicalText != F.plainJudge(level, setting) { count += 1 }
        if Membrane.judge(level, setting).canonicalText != F.plainVerdict(level, setting) { count += 1 }
        return count
    }

    // MARK: Dial ids

    @Test func dialIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.wide(), try F.solo()]
        for level in levels {
            var ids: Set<String> = []
            for control in 0..<(2 * level.amplitudes.count) {
                let expected: String = (control % 2 == 0 ? "f" : "p") + String(control / 2)
                #expect(Membrane.dialID(level, control: control) == expected, "\(level.id) control \(control)")
                #expect(Membrane.control(level, id: expected) == control, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == 2 * level.amplitudes.count, "\(level.id): one id per dial")
            #expect(Membrane.dialID(level, control: -1) == nil, "\(level.id) control −1")
            #expect(Membrane.dialID(level, control: 2 * level.amplitudes.count) == nil, "\(level.id) past the dials")
        }
        let wide: Level = levels[1]
        #expect(Membrane.control(wide, id: "f0") == 0 && Membrane.control(wide, id: "p3") == 7, "a four-patch level")
        #expect(Membrane.control(wide, id: "f3") == 6, "a pinned patch has ids too")
        let refused: [String] = ["f00", "f-1", "f+1", "F0", "f", "q0", "p4", "P1", "f 1", " f1", "f1 ", "p01", "",
                                 "x", "f1p1", "pp1", "f٣"]
        for text in refused { #expect(Membrane.control(wide, id: text) == nil, "\(text) is refused") }
        let small: Level = levels[0]
        #expect(Membrane.control(small, id: "f3") == nil && Membrane.control(small, id: "p2") == 5, "three patches")
    }

    // MARK: Heights, rolls and readouts

    @Test func tableIsTheSharedScaledCosine() {
        #expect(Membrane.table == F.plainCosine, "round(16 · cos(15° · m))")
        #expect(Membrane.table == CyclicProfile.cosineTable(steps: 24, scale: 16))
        #expect(Membrane.domainSize == 48)
    }

    @Test func everySettingOfThreeSmallLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxClash(), try F.beads4()]
        let expectedCounts: [Int] = [2_304, 48, 2_304]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let all: [SonataSetting] = F.allSettings(level)
            #expect(all.count == expectedCounts[position], "\(level.id) settings")
            var count: Int = 0
            for setting in all { count += Self.mismatches(level, setting) }
            #expect(count == 0, "\(level.id): heights, rolls, readouts and judgements equal the independent evaluation")
        }
    }

    @Test func pseudoRandomSettingsOfEveryLevelMatchTheIndependentEvaluation() throws {
        var generator: F.LCG = F.LCG(seed: 1)
        for level in try F.fixtures() {
            var count: Int = 0
            for _ in 0..<200 {
                var setting: SonataSetting = level.startSetting
                for patch in level.turnablePatches {
                    setting.frequencies[patch] = generator.next(below: 4) + 1
                    setting.phases[patch] = generator.next(below: 12)
                }
                count += Self.mismatches(level, setting)
            }
            #expect(count == 0, "\(level.id): 200 settings from the LCG (seed 1)")
        }
    }

    @Test func readoutListsEveryHeightPatchAndBead() throws {
        let small: Level = try F.fxSmall()
        let start: SonataReadout = Membrane.readout(small, small.startSetting)
        #expect(start.heights == [72, 12, -40, -59, -54, -47, -56, -63, -46, 5, 64, 92, 72, 20, -24, -37, -26, -17,
                                  -24, -33, -18, 27, 80, 100], "the spec's start heights")
        #expect(start.patches.count == 3 && start.beads.count == 3)
        #expect(start.patches[0] == SonataPatchReadout(amplitude: 2, frequency: 4, phase: 2, isPinned: false))
        #expect(start.patches[2] == SonataPatchReadout(amplitude: 4, frequency: 2, phase: 1, isPinned: true))
        #expect(start.beads[0] == SonataBeadReadout(start: 7, path: [7], rest: 7, cradleStart: 8, cradleLength: 4,
                                                    teeters: false, inCradle: false, colliding: false),
                "bead 0 rests at once on 7, outside 8 … 11")
        #expect(start.beads[1].path == [14, 15] && start.beads[1].inCradle, "bead 1 rolls 14 → 15")
        #expect(start.beads[2].path == [20, 19] && start.beads[2].inCradle, "bead 2 rolls 20 → 19")
        let solved: SonataReadout = Membrane.readout(small, F.fxSolution)
        var paths: [[Int]] = []
        for bead in solved.beads { paths.append(bead.path) }
        #expect(paths == [[7, 8], [14, 15, 16], [20, 19]], "the solution's rolls")
        #expect(solved.heights[16] == -48 && solved.heights[23] == 107)
        let steep: Level = try F.cxSteep()
        let steepRolls: [CyclicDescent] = Membrane.rolls(steep, F.cxSteepSolution)
        #expect(steepRolls.count == 1 && steepRolls[0].path == [2, 3, 4] && steepRolls[0].rest == 4)
        let steepHeights: [Int] = Membrane.heights(steep, F.cxSteepSolution)
        #expect(steepHeights[1] == -20 && steepHeights[2] == -14 && steepHeights[3] == -24 && steepHeights[4] == -28,
                "−20 left and −24 right below −14: the steeper side")
        let teeter: Level = try F.cxTeeter()
        let tie: SonataReadout = Membrane.readout(teeter, F.cxTeeterTie)
        #expect(tie.heights[1] == 100 && tie.heights[2] == 128 && tie.heights[3] == 100, "a crest between equals")
        #expect(tie.beads[0].teeters && tie.beads[0].path == [2] && !tie.beads[0].inCradle && !tie.beads[0].colliding)
        let clash: Level = try F.cxClash()
        let both: SonataReadout = Membrane.readout(clash, F.cxClashNearest)
        #expect(both.beads[0].path == [3, 2, 1, 0, 23, 22], "bead 0 rolls past sample 0")
        #expect(both.beads[1].rest == 22 && both.beads[0].colliding && both.beads[1].colliding)
        #expect(both.beads[0].inCradle && both.beads[1].inCradle, "inside both cradles, still colliding")
        let short: SonataSetting = SonataSetting(frequencies: [4], phases: [])
        #expect(Membrane.heights(small, short) == start.heights, "missing entries read the start values")
        let huge: SonataSetting = SonataSetting(frequencies: [Int.max, 1, 2], phases: [2, 3, 1])
        #expect(Membrane.heights(small, huge) == Array(repeating: 0, count: 24), "an overflow gives zeros")
    }

    // MARK: Judgements

    /// One named membrane: a level, a setting and the expected judgements (the roll's and the verdict with the flag).
    struct Named {
        let label: String
        let level: Level
        let setting: SonataSetting
        let physical: SonataJudgement
        let verdict: SonataJudgement
    }

    /// The fixed membranes of the task (at least 8), with the independent model's verdicts.
    static func named() throws -> [Named] {
        let small: Level = try F.fxSmall()
        let teeter: Level = try F.cxTeeter()
        let clash: Level = try F.cxClash()
        let steep: Level = try F.cxSteep()
        var result: [Named] = []
        func add(_ label: String, _ level: Level, _ setting: SonataSetting, _ physical: SonataJudgement,
                 _ verdict: SonataJudgement) {
            result.append(Named(label: label, level: level, setting: setting, physical: physical, verdict: verdict))
        }
        func unsettled(_ teetering: [Int], _ outside: [Int], _ colliding: [Int]) -> SonataJudgement {
            .unsettled(teetering: teetering, outside: outside, colliding: colliding)
        }
        add("the fixture's solution", small, F.fxSolution, .solved, .solved)
        add("the fixture's start", small, small.startSetting, unsettled([], [0], []), unsettled([], [0], []))
        add("a teeter (counterexample 1)", teeter, F.cxTeeterTie, unsettled([0], [], []), .impossible)
        add("the teeter's start", teeter, teeter.startSetting, unsettled([], [0], []), .impossible)
        add("a collision inside both cradles (counterexample 2)", clash, F.cxClashNearest, unsettled([], [], [0, 1]),
            .impossible)
        add("outside and colliding (counterexample 2's start)", clash, clash.startSetting,
            unsettled([], [0, 1], [0, 1]), .impossible)
        add("the steeper side (counterexample 3)", steep, F.cxSteepSolution, .solved, .solved)
        add("the steep start", steep, steep.startSetting, unsettled([], [0], []), unsettled([], [0], []))
        let tilted: SonataSetting = SonataSetting(frequencies: [4, 1, 2], phases: [0, 11, 1])
        add("a teeter with an outside bead and a collision", small, tilted, unsettled([0], [2], [1, 2]),
            unsettled([0], [2], [1, 2]))
        let wrapSolution: SonataSetting = SonataSetting(frequencies: [2, 2], phases: [5, 8])
        add("a wrapped cradle holds sample 0", try F.wrap(), wrapSolution, .solved, .solved)
        let duoSolution: SonataSetting = SonataSetting(frequencies: [2, 3], phases: [8, 3])
        add("a roll past sample 0 into a wrapped cradle", try F.duo(), duoSolution, .solved, .solved)
        let beads: Level = try F.beads4()
        add("four beads at the start", beads, beads.startSetting, unsettled([], [0, 1, 3], [1, 2, 3]),
            unsettled([], [0, 1, 3], [1, 2, 3]))
        let beadsSolution: SonataSetting = SonataSetting(frequencies: [3, 2, 4], phases: [4, 1, 7])
        add("four beads solved", beads, beadsSolution, .solved, .solved)
        return result
    }

    @Test func namedMembranesMatchTheIndependentEvaluation() throws {
        let membranes: [Named] = try Self.named()
        #expect(membranes.count >= 8)
        for membrane in membranes {
            let physical: SonataJudgement = Membrane.physicalJudge(membrane.level, membrane.setting)
            #expect(physical == membrane.physical, "\(membrane.label): \(physical.canonicalText)")
            #expect(physical.canonicalText == F.plainJudge(membrane.level, membrane.setting), "\(membrane.label)")
            let verdict: SonataJudgement = Membrane.judge(membrane.level, membrane.setting)
            #expect(verdict == membrane.verdict, "\(membrane.label) verdict: \(verdict.canonicalText)")
            #expect(verdict.canonicalText == F.plainVerdict(membrane.level, membrane.setting), "\(membrane.label)")
        }
        #expect(SonataJudgement.solved.canonicalText == "solved")
        #expect(SonataJudgement.impossible.canonicalText == "impossible")
        #expect(SonataJudgement.unsettled(teetering: [], outside: [0], colliding: []).canonicalText == "unsettled::0:")
        #expect(SonataJudgement.unsettled(teetering: [0], outside: [], colliding: []).canonicalText == "unsettled:0::")
        let mixed: SonataJudgement = .unsettled(teetering: [0], outside: [2], colliding: [1, 2])
        #expect(mixed.canonicalText == "unsettled:0:2:1,2")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Membrane.judge(level, level.startSetting).canonicalText == F.startJudgements[index], "\(level.id)")
        }
    }

    @Test func solutionCountsOverEverySetting() throws {
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            guard let expected = F.solutionCounts[index] else { continue }
            var count: Int = 0
            let level: Level = levels[index]
            for setting in F.allSettings(level) where Membrane.physicalJudge(level, setting) == .solved {
                count += 1
            }
            #expect(count == expected, "\(levels[index].id) solving settings")
        }
        let teeter: Level = try F.cxTeeter()
        for setting in F.allSettings(teeter) {
            #expect(Membrane.judge(teeter, setting) == .impossible, "a certified level is impossible everywhere")
        }
    }

    // MARK: Constraint form

    @Test func variablesAndDomain() throws {
        let small: Level = try F.fxSmall()
        #expect(Membrane.constraintCount(small) == 3)
        #expect(Membrane.variables(small) == [0, 1])
        #expect(Membrane.domainSize == 48)
        for level in try F.fixtures() {
            #expect(Membrane.variables(level) == F.plainTurnable(level), "\(level.id) variables")
        }
        #expect(Membrane.setting(small, values: [37, 26]) == F.fxSolution, "12 · 3 + 1 and 12 · 2 + 2")
        #expect(Membrane.setting(small, values: [38, 3]) == small.startSetting, "the start's values")
        #expect(Membrane.setting(small, values: [37]) == nil, "one entry short")
        #expect(Membrane.setting(small, values: [37, 26, 0]) == nil, "one entry long")
        #expect(Membrane.setting(small, values: [37, 48]) == nil, "48 is outside the domain")
        #expect(Membrane.setting(small, values: [-1, 26]) == nil, "negative")
        let wide: Level = try F.wide()
        let wideSetting: SonataSetting? = Membrane.setting(wide, values: [0, 47])
        #expect(wideSetting == SonataSetting(frequencies: [3, 1, 4, 2], phases: [3, 0, 11, 7]), "pinned patches kept")
    }

    @Test func constraintFormIsExactOnFullSettingsAndSilentOnShorterOnes() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxTeeter(), try F.cxClash(), try F.cxSteep()]
        let expectedSolutions: [Int] = [1, 0, 0, 1]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let length: Int = Membrane.variables(level).count
            var solutions: Int = 0
            var inexact: Int = 0
            var disordered: Int = 0
            var unreported: Int = 0
            for values in Self.vectors(length: length, size: 48) {
                let setting: SonataSetting = Self.plainSetting(level, values)
                let flags: [Bool] = Self.plainFlags(level, setting)
                let solves: Bool = F.plainJudge(level, setting) == "solved"
                if solves { solutions += 1 }
                let first: Int? = Membrane.firstViolation(level, prefix: values)
                if (first == nil) != solves { inexact += 1 }
                var lowest: Int? = nil
                for constraint in 0..<3 {
                    let violated: Bool = Membrane.violates(level, prefix: values, constraint: constraint)
                    if violated != flags[constraint] { disordered += 1 }
                    if violated && lowest == nil { lowest = constraint }
                }
                if first != lowest { disordered += 1 }
                if let reported = first, !Membrane.violates(level, prefix: values, constraint: reported) {
                    unreported += 1
                }
            }
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it does not solve")
            #expect(disordered == 0, "\(level.id): each constraint is its flag and the first is the lowest")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
            var shorter: Int = 0
            for cut in 0..<length {
                for prefix in Self.vectors(length: cut, size: 48) {
                    if Membrane.firstViolation(level, prefix: prefix) != nil { shorter += 1 }
                    for constraint in 0..<3 where Membrane.violates(level, prefix: prefix, constraint: constraint) {
                        shorter += 1
                    }
                }
            }
            #expect(shorter == 0, "\(level.id): a shorter prefix is never refuted")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Membrane.firstViolation(small, prefix: []) == nil, "nothing decided")
        #expect(Membrane.firstViolation(small, prefix: [38]) == nil, "patch 1 undecided")
        #expect(Membrane.firstViolation(small, prefix: [38, 3]) == 1, "the start: bead 0 outside")
        #expect(Membrane.firstViolation(small, prefix: [37, 26]) == nil, "the solution")
        #expect(Membrane.firstViolation(small, prefix: [37, 26, 99]) == nil, "entries past the variables are ignored")
        #expect(Membrane.firstViolation(small, prefix: [36, 11]) == 0, "phases 0 and 11: bead 0 teeters")
        #expect(Membrane.violates(small, prefix: [36, 11], constraint: 1), "bead 2 outside")
        #expect(Membrane.violates(small, prefix: [36, 11], constraint: 2), "beads 1 and 2 collide")
        #expect(Membrane.firstViolation(small, prefix: [48, 3]) == nil, "an entry outside 0 … 47 is undecided")
        #expect(Membrane.firstViolation(small, prefix: [-1, 3]) == nil, "a negative entry is undecided")
        #expect(!Membrane.violates(small, prefix: [38, 3], constraint: 3), "no constraint 3")
        #expect(!Membrane.violates(small, prefix: [38, 3], constraint: -1), "no constraint −1")
        let clash: Level = try F.cxClash()
        #expect(Membrane.firstViolation(clash, prefix: [1]) == 2, "frequency 1 phase 1: only the collision")
        #expect(Membrane.firstViolation(clash, prefix: [10]) == 1, "the start: outside before collision")
        #expect(Membrane.violates(clash, prefix: [10], constraint: 2), "the start collides too")
        let teeter: Level = try F.cxTeeter()
        #expect(Membrane.firstViolation(teeter, prefix: [22]) == 0, "frequency 2 phase 10 teeters")
        #expect(Membrane.firstViolation(teeter, prefix: []) == nil, "the certified flag is not a constraint")
        let steep: Level = try F.cxSteep()
        #expect(Membrane.firstViolation(steep, prefix: [45]) == nil, "frequency 4 phase 9 solves")
    }

    // MARK: Turns

    @Test func turnsListDialsInOrderAndLeaveOutStops() throws {
        let small: Level = try F.fxSmall()
        let expected: [DialTurn] = F.dials([0, 1, 1, 2, 3, 3], [-1, 1, -1, 1, 1, -1])
        #expect(expected.count == 6 && Membrane.turns(small, small.startSetting) == expected,
                "6 turns: patch 0 at frequency 4 has no frequency +1, patch 1 at frequency 1 no −1")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let count: Int = Membrane.turns(levels[index], levels[index].startSetting).count
            #expect(count == F.startTurnCounts[index], "\(levels[index].id) start turns")
        }
        var differences: Int = 0
        for setting in F.allSettings(small) {
            var plain: [DialTurn] = []
            for turn in F.plainTurns(small, setting) {
                if let dial = DialTurn(control: turn.control, direction: turn.direction) { plain.append(dial) }
            }
            let turns: [DialTurn] = Membrane.turns(small, setting)
            if turns != plain { differences += 1 }
            for turn in turns {
                let moved: SonataSetting? = Membrane.turned(small, setting, turn)
                let expectedMove: SonataSetting = F.plainTurned(setting, control: turn.control,
                                                                direction: turn.direction)
                if moved != expectedMove { differences += 1 }
            }
        }
        #expect(differences == 0, "turns and turned equal the plain rule on every setting")
    }

    @Test func turnedRefusesPinnedUnknownAndStops() throws {
        let small: Level = try F.fxSmall()
        let start: SonataSetting = small.startSetting
        let refused: [DialTurn] = F.dials([4, 5, 6, 7, -1, 0, 2], [1, -1, 1, 1, -1, 1, -1])
        #expect(refused.count == 7)
        for turn in refused {
            #expect(Membrane.turned(small, start, turn) == nil, "control \(turn.control) \(turn.direction) is refused")
        }
        let phaseUp: DialTurn? = DialTurn(control: 1, direction: 1)
        let phaseDown: DialTurn? = DialTurn(control: 1, direction: -1)
        guard let up = phaseUp, let down = phaseDown else {
            Issue.record("phase turns")
            return
        }
        let eleven: SonataSetting = SonataSetting(frequencies: [4, 1, 2], phases: [11, 3, 1])
        let zero: SonataSetting = SonataSetting(frequencies: [4, 1, 2], phases: [0, 3, 1])
        #expect(Membrane.turned(small, eleven, up) == zero, "phase 11 + 1 wraps to 0")
        #expect(Membrane.turned(small, zero, down) == eleven, "phase 0 − 1 wraps to 11")
        let short: SonataSetting = SonataSetting(frequencies: [4, 1], phases: [2, 3])
        #expect(Membrane.turned(small, short, up) == nil, "a short setting")
        let freqDown: [DialTurn] = F.dials([0], [-1])
        #expect(Membrane.turned(small, start, freqDown[0]) == SonataSetting(frequencies: [3, 1, 2], phases: [2, 3, 1]))
        let odd: SonataSetting = SonataSetting(frequencies: [Int.max, 1, 2], phases: [Int.min, 3, 1])
        #expect(Membrane.turned(small, odd, freqDown[0]) == nil, "an unchecked frequency never traps")
        #expect(Membrane.turned(small, odd, up)?.phases[0] != nil, "an unchecked phase never traps")
        var walk: SonataSetting = start
        #expect(F.fxWitness.count == 4)
        for turn in F.fxWitness {
            guard let next = Membrane.turned(small, walk, turn) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            walk = next
        }
        #expect(walk == F.fxSolution, "the 4-step witness reaches the solution")
        #expect(Membrane.judge(small, walk) == .solved)
    }

    // MARK: Hashes

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let text: String = Self.plainReadoutText(small, F.fxSolution)
        #expect(text == "membrane 24\nheights 92,28,-42,-75,-64,-32,-14,-17,-20,0,42,77,76,36,-14,-45,-48,-40,-42,"
                + "-47,-36,8,70,107\npatches 0:a2f4p1;1:a1f3p2;2:a4f2p1#\n"
                + "beads 0:7>8:c8+4i;1:14>15>16:c13+4i;2:20>19:c17+3i\njudgement solved\n")
        let hash: String = Membrane.readoutHash(small, F.fxSolution)
        #expect(hash == StableHash.sha256Hex(Array(text.utf8)), "the hash of the independent text")
        #expect(hash.count == 64)
        let startText: String = Self.plainReadoutText(small, small.startSetting)
        #expect(startText.hasSuffix("\nbeads 0:7:c8+4;1:14>15:c13+4i;2:20>19:c17+3i\njudgement unsettled::0:\n"))
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.startSetting)
            #expect(Membrane.readoutHash(level, level.startSetting) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let clashText: String = Self.plainReadoutText(try F.cxClash(), F.cxClashNearest)
        #expect(clashText.hasSuffix("beads 0:3>2>1>0>23>22:c22+2ix;1:16>17>18>19>20>21>22:c21+2ix\n"
                                    + "judgement unsettled:::0,1\n"))
        let teeterText: String = Self.plainReadoutText(try F.cxTeeter(), F.cxTeeterTie)
        #expect(teeterText.hasSuffix("beads 0:2:c7+2t\njudgement unsettled:0::\n"))
        F.checkPin("readout r03-g14-fx-small solution", hash, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, settings: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.settings == 2_304, "2,304 reachable settings")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("f0=4,p0=2;f1=1,p1=3;f2=2,p2=1 unsettled::0:\n"
                               + "f0=3,p0=2;f1=1,p1=3;f2=2,p2=1 unsettled::0,1:1,2\n"
                               + "f0=4,p0=3;f1=1,p1=3;f2=2,p2=1 unsettled::0:\n"), "the first three lines")
        #expect(text.contains("f0=4,p0=1;f1=3,p1=2;f2=2,p2=1 solved\n"), "the solution is reached")
        let digest: String? = Membrane.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Membrane.judgementDigest(small) == digest, "repeatable")
        F.checkPin("digest r03-g14-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let reachable: [Int?] = [2_304, 48, 48, 48, 48, 48, 2_304, 2_304, 2_304, nil]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, settings: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.settings == reachable[index], "\(level.id) reachable settings")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Membrane.judgementDigest(level) == expected, "\(level.id) digest")
        }
        let trio: Level = try F.trio()
        #expect(trio.turnablePatches.count == 3 && Membrane.judgementDigest(trio) == nil, "nil above 4,096 settings")
    }

    // MARK: Descriptions

    @Test func descriptionsNameEveryBeadAndPatch() throws {
        let small: Level = try F.fxSmall()
        let start: SonataSetting = small.startSetting
        #expect(Membrane.describe(small, start, bead: 0)
                == "bead 0: start 7, rests on 7, cradle 8 to 11, outside cradle")
        #expect(Membrane.describe(small, start, bead: 1) == "bead 1: start 14, rests on 15, cradle 13 to 16, in cradle")
        #expect(Membrane.describe(small, start, bead: 3) == "" && Membrane.describe(small, start, bead: -1) == "")
        #expect(Membrane.describe(small, start, patch: 0)
                == "patch 0: amplitude 2, frequency 4, phase 2, turnable")
        #expect(Membrane.describe(small, start, patch: 2) == "patch 2: amplitude 4, frequency 2, phase 1, pinned")
        #expect(Membrane.describe(small, start, patch: 3) == "" && Membrane.describe(small, start, patch: -1) == "")
        #expect(Membrane.describe(small, F.fxSolution, patch: 1)
                == "patch 1: amplitude 1, frequency 3, phase 2, turnable")
        let teeter: Level = try F.cxTeeter()
        #expect(Membrane.describe(teeter, F.cxTeeterTie, bead: 0)
                == "bead 0: start 2, teeters on 2, cradle 7 to 8, unsettled")
        let clash: Level = try F.cxClash()
        #expect(Membrane.describe(clash, F.cxClashNearest, bead: 0)
                == "bead 0: start 3, rests on 22, cradle 22 to 23, in cradle, colliding")
        let wrap: Level = try F.wrap()
        #expect(Membrane.describe(wrap, wrap.startSetting, bead: 0)
                == "bead 0: start 5, rests on 9, cradle 22 to 1, outside cradle, colliding", "a wrapping cradle")
        for level in try F.fixtures() {
            for bead in 0..<level.beads.count {
                let text: String = Membrane.describe(level, level.startSetting, bead: bead)
                #expect(text.hasPrefix("bead \(bead): start \(level.beads[bead]), "), "\(level.id) bead \(bead)")
            }
            for patch in 0..<level.amplitudes.count {
                let text: String = Membrane.describe(level, level.startSetting, patch: patch)
                #expect(text.hasPrefix("patch \(patch): amplitude "), "\(level.id) patch \(patch)")
            }
        }
    }
}
