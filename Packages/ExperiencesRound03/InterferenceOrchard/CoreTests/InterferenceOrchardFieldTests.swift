// InterferenceOrchardFieldTests — feature R03-G15-01 T-R03G1501-010 (FR-R03G1501-004 … 007, 010, 011;
// SC-R03G1501-004, 008; spec decisions 1 … 5, 7; research S1 … S3, S5). The dial ids, the shared table, the distances,
// contributions, intensities, readouts and judgements against the independent evaluation of `OrchardFixtures` (its own
// cosine list, its own absolute value and its own wrap), the named orchards, the solution counts, the constraint form
// (exact on every full setting, silent on every shorter prefix), the variables and domain, the dial turns with their
// stops, the readout hash, the judgement digest, the overflow bounds and the descriptions.
//
// Predictions of the independent model (outside the repository, 2026-12-22), repeated here:
// - r03-g15-fx-small: distances from emitters 0, 1, 2 to spots 0 … 3: 5, 7, 3; 3, 5, 3; 6, 2, 6; 2, 4, 4; start
//   intensities 62, 12, −32, −6 (unripe:0:1:); the solution (powers 2, 2, 2, phases 3, 6, 8) gives 40, 24, 0, 20;
//   7 turns at the start.
// - The readout hash of the fixture's solution 77a5548a…d8b9f0e1 and the judgement digest of the fixture 3258b732…
//   52700564 (2,304 reachable settings), both over the texts written in this file.
// - Named orchards: a dormant spot woken at exactly T (fx powers 0, 1, 2, phases 0, 0, 8: 14, 14, 24, 24); a growth
//   spot at S + 1 = 26 scorched and not also unlit (tall, emitter 1 power 1 phase 1); an intensity of −42 below −S
//   dark (fx powers 1, 3, 2, phases 0, 3, 8); lit at exactly T = S = 14 (even's solution).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

@Suite struct InterferenceOrchardFieldTests {
    typealias Level = InterferenceOrchardLevel
    typealias Field = InterferenceOrchardField
    typealias F = OrchardFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g15-fx-small solution. "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; a "RECORD" pin fails.
    static let pinnedSolutionReadout: String =
        "77a5548a11cee9d7918744d90b2a8afdcb956b8f6b45df491308722dd8b9f0e1"

    /// The pinned judgement digest of r03-g15-fx-small (2,304 reachable settings). "RECORD" likewise.
    static let pinnedSmallDigest: String =
        "3258b732f7716d94b18cfaf2e5e5007f1ebc43f348d2a4f92e48521852700564"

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

    /// The setting of the full value vector `values` (one domain value per turnable emitter), by plain arithmetic.
    static func plainSetting(_ level: Level, _ values: [Int]) -> OrchardSetting {
        var setting: OrchardSetting = OrchardSetting(powers: level.powers, phases: level.phases)
        let emitters: [Int] = F.plainTurnable(level)
        for position in 0..<emitters.count {
            setting.powers[emitters[position]] = values[position] / 12
            setting.phases[emitters[position]] = values[position] % 12
        }
        return setting
    }

    /// The three plain constraint flags (scorched, unlit, woken) of `setting`.
    static func plainFlags(_ level: Level, _ setting: OrchardSetting) -> [Bool] {
        var flags: [Bool] = [false, false, false]
        let values: [Int] = F.plainIntensities(level, setting)
        for spot in 0..<values.count {
            let state: String = F.plainState(level, intensity: values[spot])
            if state == "scorched" { flags[0] = true }
            if state == "dark" && level.growth[spot] { flags[1] = true }
            if state == "lit" && !level.growth[spot] { flags[2] = true }
        }
        return flags
    }

    /// The readout-hash letter of a plain state text.
    static func plainLetter(_ state: String) -> String {
        if state == "scorched" { return "s" }
        return state == "lit" ? "l" : "d"
    }

    /// The readout text by the independent evaluation (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ setting: OrchardSetting) -> String {
        var emitters: [String] = []
        for emitter in 0..<level.emitterCells.count {
            let cell: [Int] = level.emitterCells[emitter]
            let place: String = "\(emitter):\(cell[0]),\(cell[1])"
            let dials: String = "a\(setting.powers[emitter])p\(setting.phases[emitter])"
            emitters.append(place + dials + (level.pinned.contains(emitter) ? "#" : ""))
        }
        var spots: [String] = []
        for spot in 0..<level.spotCells.count {
            let cell: [Int] = level.spotCells[spot]
            let terms: [Int] = F.plainContributions(level, setting, spot: spot)
            var sum: Int = 0
            var parts: [String] = []
            for value in terms {
                sum += value
                parts.append(String(value))
            }
            let place: String = "\(spot):\(cell[0]),\(cell[1])" + (level.growth[spot] ? "g" : "d")
            let body: String = "=\(sum)[" + parts.joined(separator: ",") + "]"
            spots.append(place + body + Self.plainLetter(F.plainState(level, intensity: sum)))
        }
        let head: String = "orchard \(level.width)x\(level.height) k\(level.waveNumber)"
        var text: String = head + " t\(level.lightThreshold) s\(level.scorchCap)\n"
        text += "emitters " + emitters.joined(separator: ";") + "\n"
        text += "spots " + spots.joined(separator: ";") + "\n"
        return text + "judgement " + F.plainJudge(level, setting) + "\n"
    }

    /// The independent digest text: one line per reachable setting, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, settings: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for setting in reached { text += F.plainLine(setting) + " " + F.plainVerdict(level, setting) + "\n" }
        return (text, reached.count)
    }

    /// The number of mismatches between the kernel and the independent evaluation at `setting`: distances,
    /// contributions, intensities, readout and both judgements.
    static func mismatches(_ level: Level, _ setting: OrchardSetting) -> Int {
        var count: Int = 0
        let plainValues: [Int] = F.plainIntensities(level, setting)
        if Field.intensities(level, setting) != plainValues { count += 1 }
        let readout: OrchardReadout = Field.readout(level, setting)
        let emitterCount: Int = level.emitterCells.count
        if readout.emitters.count != emitterCount || readout.spots.count != level.spotCells.count { return count + 1 }
        for emitter in 0..<emitterCount {
            let cell: [Int] = level.emitterCells[emitter]
            let expected: OrchardEmitterReadout = OrchardEmitterReadout(
                cell: GridPoint(x: cell[0], y: cell[1], z: 0), power: setting.powers[emitter],
                phase: setting.phases[emitter], isPinned: level.pinned.contains(emitter))
            if readout.emitters[emitter] != expected { count += 1 }
        }
        for spot in 0..<level.spotCells.count {
            let cell: [Int] = level.spotCells[spot]
            var distances: [Int] = []
            for emitter in 0..<emitterCount {
                let travelled: Int = F.plainDistance(level.emitterCells[emitter], cell)
                distances.append(travelled)
                if Field.distance(level, emitter: emitter, spot: spot) != travelled { count += 1 }
            }
            let terms: [Int] = F.plainContributions(level, setting, spot: spot)
            for emitter in 0..<emitterCount {
                let term: Int = Field.contribution(level, setting, emitter: emitter, spot: spot)
                if term != terms[emitter] { count += 1 }
            }
            let state: String = F.plainState(level, intensity: plainValues[spot])
            let shown: OrchardSpotReadout = readout.spots[spot]
            if shown.cell != GridPoint(x: cell[0], y: cell[1], z: 0) || shown.isGrowth != level.growth[spot] {
                count += 1
            }
            if shown.distances != distances || shown.contributions != terms { count += 1 }
            if shown.intensity != plainValues[spot] || shown.state.rawValue != state { count += 1 }
        }
        if Field.physicalJudge(level, setting).canonicalText != F.plainJudge(level, setting) { count += 1 }
        if Field.judge(level, setting).canonicalText != F.plainVerdict(level, setting) { count += 1 }
        return count
    }

    // MARK: Dial ids

    @Test func dialIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.quad(), try F.strip()]
        for level in levels {
            var ids: Set<String> = []
            for control in 0..<(2 * level.emitterCells.count) {
                let expected: String = (control % 2 == 0 ? "a" : "p") + String(control / 2)
                #expect(Field.dialID(level, control: control) == expected, "\(level.id) control \(control)")
                #expect(Field.control(level, id: expected) == control, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == 2 * level.emitterCells.count, "\(level.id): one id per dial")
            #expect(Field.dialID(level, control: -1) == nil, "\(level.id) control −1")
            #expect(Field.dialID(level, control: 2 * level.emitterCells.count) == nil, "\(level.id) past the dials")
        }
        let quad: Level = levels[1]
        #expect(Field.control(quad, id: "a0") == 0 && Field.control(quad, id: "p3") == 7, "a four-emitter level")
        #expect(Field.control(quad, id: "a1") == 2, "a pinned emitter has ids too")
        let refused: [String] = ["a00", "a-1", "a+1", "A0", "a", "f0", "p4", "P1", "a 1", " a1", "a1 ", "p01", "",
                                 "x", "a1p1", "pp1", "a٣"]
        for text in refused { #expect(Field.control(quad, id: text) == nil, "\(text) is refused") }
        let small: Level = levels[0]
        #expect(Field.control(small, id: "a3") == nil && Field.control(small, id: "p2") == 5, "three emitters")
    }

    // MARK: Distances, intensities and readouts

    @Test func tableIsTheSharedScaledCosine() {
        #expect(Field.table == F.plainCosine, "round(16 · cos(15° · m))")
        #expect(Field.table == CyclicProfile.cosineTable(steps: 24, scale: 16))
        #expect(Field.domainSize == 48)
    }

    @Test func fixtureDistancesAndStartIntensities() throws {
        let small: Level = try F.fxSmall()
        let expected: [[Int]] = [[5, 7, 3], [3, 5, 3], [6, 2, 6], [2, 4, 4]]
        for spot in 0..<4 {
            var row: [Int] = []
            for emitter in 0..<3 { row.append(Field.distance(small, emitter: emitter, spot: spot)) }
            #expect(row == expected[spot], "spot \(spot) distances")
        }
        #expect(Field.distance(small, emitter: 3, spot: 0) == 0 && Field.distance(small, emitter: 0, spot: 4) == 0,
                "an index outside gives 0")
        #expect(Field.intensities(small, small.startSetting) == [62, 12, -32, -6], "the spec's start intensities")
        #expect(Field.intensities(small, F.fxSolution) == [40, 24, 0, 20], "the solution sits on S and on T")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Field.intensities(level, level.startSetting) == F.startIntensities[index], "\(level.id) start")
            #expect(F.plainIntensities(level, level.startSetting) == F.startIntensities[index], "\(level.id) plain")
        }
    }

    @Test func everySettingOfThreeSmallLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOff(), try F.quad()]
        let expectedCounts: [Int] = [2_304, 48, 2_304]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let all: [OrchardSetting] = F.allSettings(level)
            #expect(all.count == expectedCounts[position], "\(level.id) settings")
            var count: Int = 0
            for setting in all { count += Self.mismatches(level, setting) }
            #expect(count == 0, "\(level.id): readouts and judgements equal the independent evaluation")
        }
    }

    @Test func pseudoRandomSettingsOfEveryLevelMatchTheIndependentEvaluation() throws {
        var generator: F.LCG = F.LCG(seed: 1)
        for level in try F.fixtures() {
            var count: Int = 0
            for _ in 0..<200 {
                var setting: OrchardSetting = level.startSetting
                for emitter in level.turnableEmitters {
                    setting.powers[emitter] = generator.next(below: 4)
                    setting.phases[emitter] = generator.next(below: 12)
                }
                count += Self.mismatches(level, setting)
            }
            #expect(count == 0, "\(level.id): 200 settings from the LCG (seed 1)")
        }
    }

    @Test func readoutListsEveryEmitterAndSpot() throws {
        let small: Level = try F.fxSmall()
        let start: OrchardReadout = Field.readout(small, small.startSetting)
        #expect(start.emitters.count == 3 && start.spots.count == 4)
        let first: OrchardEmitterReadout = OrchardEmitterReadout(cell: GridPoint(x: 5, y: 0, z: 0), power: 1, phase: 3,
                                                                 isPinned: false)
        #expect(start.emitters[0] == first)
        let pinned: OrchardEmitterReadout = OrchardEmitterReadout(cell: GridPoint(x: 1, y: 2, z: 0), power: 2,
                                                                  phase: 8, isPinned: true)
        #expect(start.emitters[2] == pinned)
        let scorched: OrchardSpotReadout = OrchardSpotReadout(cell: GridPoint(x: 0, y: 0, z: 0), isGrowth: true,
                                                              distances: [5, 7, 3], contributions: [-8, 42, 28],
                                                              intensity: 62, state: .scorched)
        #expect(start.spots[0] == scorched, "spot 0 at 62 is above S = 40")
        #expect(start.spots[1].contributions == [-16, 0, 28] && start.spots[1].state == .dark, "spot 1 at 12")
        #expect(start.spots[2].isGrowth == false && start.spots[2].state == .dark, "a dormant spot at −32")
        let solved: OrchardReadout = Field.readout(small, F.fxSolution)
        var states: [OrchardSpotState] = []
        for spot in solved.spots { states.append(spot.state) }
        #expect(states == [.lit, .lit, .dark, .dark], "40 = S and 24 = T are lit")
        #expect(solved.spots[0].contributions == [-16, 28, 28] && solved.spots[0].intensity == 40)
        #expect(solved.spots[3].contributions == [-28, 16, 32] && solved.spots[3].intensity == 20)
        let short: OrchardSetting = OrchardSetting(powers: [1], phases: [])
        #expect(Field.intensities(small, short) == [62, 12, -32, -6], "missing entries read the start values")
        let long: OrchardSetting = OrchardSetting(powers: [1, 3, 2, 3], phases: [3, 4, 8, 11])
        #expect(Field.intensities(small, long) == [62, 12, -32, -6], "extra entries are ignored")
    }

    @Test func overflowFallsBackToZeroAndTheBoundsNeverReachIt() throws {
        let small: Level = try F.fxSmall()
        let hugePower: OrchardSetting = OrchardSetting(powers: [Int.max, 3, 2], phases: [3, 4, 8])
        #expect(Field.intensities(small, hugePower) == [0, 0, -32, 0],
                "an overflowing product gives 0; spot 2 reads C = 0 from emitter 0 and keeps its sum")
        let hugePhase: OrchardSetting = OrchardSetting(powers: [1, 3, 2], phases: [Int.max, 4, 8])
        #expect(Field.intensities(small, hugePhase) == [0, 0, 0, 0], "an overflowing index gives 0 everywhere")
        #expect(Field.contribution(small, hugePhase, emitter: 0, spot: 0) == 0)
        #expect(Field.contribution(small, small.startSetting, emitter: 3, spot: 0) == 0, "no such emitter")
        let grove: Level = try F.grove()
        #expect(grove.width == 8 && grove.height == 8 && grove.waveNumber == 6 && grove.spotCells.count == 12)
        #expect(grove.powers == [3, 3, 3, 3], "four emitters at power 3")
        var largestDistance: Int = 0
        for emitter in 0..<4 {
            for spot in 0..<12 {
                largestDistance = max(largestDistance, Field.distance(grove, emitter: emitter, spot: spot))
            }
        }
        #expect(largestDistance <= 14, "a distance on an 8 × 8 grid is at most 14")
        var mismatched: Int = 0
        var largest: Int = 0
        for phases in Self.vectors(length: 3, size: 12) {
            let setting: OrchardSetting = OrchardSetting(powers: [3, 3, 3, 3],
                                                         phases: [phases[0], phases[1], 3, phases[2]])
            let values: [Int] = Field.intensities(grove, setting)
            if values != F.plainIntensities(grove, setting) { mismatched += 1 }
            for value in values { largest = max(largest, F.plainAbs(value)) }
        }
        #expect(mismatched == 0, "1,728 full-power settings of the largest orchard equal the independent sums")
        #expect(largest <= 192, "every intensity lies in −192 … 192")
    }

    // MARK: Judgements

    /// One named orchard: a level, a setting and the expected judgements (the field's and the verdict with the flag).
    struct Named {
        let label: String
        let level: Level
        let setting: OrchardSetting
        let physical: OrchardJudgement
        let verdict: OrchardJudgement
    }

    /// The fixed orchards of the task (at least 8), with the independent model's verdicts.
    static func named() throws -> [Named] {
        let small: Level = try F.fxSmall()
        let scorch: Level = try F.cxScorch()
        let delay: Level = try F.cxDelay()
        let off: Level = try F.cxOff()
        var result: [Named] = []
        func add(_ label: String, _ level: Level, _ setting: OrchardSetting, _ physical: OrchardJudgement,
                 _ verdict: OrchardJudgement) {
            result.append(Named(label: label, level: level, setting: setting, physical: physical, verdict: verdict))
        }
        func unripe(_ scorched: [Int], _ unlit: [Int], _ woken: [Int]) -> OrchardJudgement {
            .unripe(scorched: scorched, unlit: unlit, woken: woken)
        }
        add("the fixture's solution (both bounds exact)", small, F.fxSolution, .solved, .solved)
        add("the fixture's start", small, small.startSetting, unripe([0], [1], []), unripe([0], [1], []))
        let woken: OrchardSetting = OrchardSetting(powers: [0, 1, 2], phases: [0, 0, 8])
        add("dormant spots woken at exactly T", small, woken, unripe([], [0, 1], [2, 3]), unripe([], [0, 1], [2, 3]))
        let deep: OrchardSetting = OrchardSetting(powers: [1, 3, 2], phases: [0, 3, 8])
        add("an intensity below −S is dark", small, deep, unripe([], [1], []), unripe([], [1], []))
        let tall: Level = try F.tall()
        let over: OrchardSetting = OrchardSetting(powers: [1, 1, 1], phases: [0, 1, 5])
        add("a growth spot at S + 1 is scorched, not unlit", tall, over, unripe([3], [0], []), unripe([3], [0], []))
        let even: Level = try F.even()
        let evenSolution: OrchardSetting = OrchardSetting(powers: [1, 1], phases: [3, 7])
        add("lit at exactly T = S", even, evenSolution, .solved, .solved)
        add("too much light (counterexample 1)", scorch, F.cxScorchNearest, unripe([0, 1], [], []), .impossible)
        add("counterexample 1's start", scorch, scorch.startSetting, unripe([], [0], []), .impossible)
        add("the distance decides (counterexample 2)", delay, F.cxDelaySolution, .solved, .solved)
        add("counterexample 2's start", delay, delay.startSetting, unripe([], [0, 1], []), unripe([], [0, 1], []))
        add("a silent emitter (counterexample 3)", off, F.cxOffNearest, .solved, .solved)
        add("counterexample 3's start", off, off.startSetting, unripe([0, 1, 2], [], []), unripe([0, 1, 2], [], []))
        let duo: Level = try F.duo()
        let mixed: OrchardSetting = OrchardSetting(powers: [0, 1], phases: [0, 0])
        add("a scorched growth spot and a woken dormant one", duo, mixed, unripe([1], [], [2]), unripe([1], [], [2]))
        let grove: Level = try F.grove()
        add("the largest orchard's start", grove, grove.startSetting, unripe([1, 5, 7, 9], [0, 2, 3, 4], []),
            unripe([1, 5, 7, 9], [0, 2, 3, 4], []))
        return result
    }

    @Test func namedOrchardsMatchTheIndependentEvaluation() throws {
        let orchards: [Named] = try Self.named()
        #expect(orchards.count >= 8)
        for orchard in orchards {
            let physical: OrchardJudgement = Field.physicalJudge(orchard.level, orchard.setting)
            #expect(physical == orchard.physical, "\(orchard.label): \(physical.canonicalText)")
            #expect(physical.canonicalText == F.plainJudge(orchard.level, orchard.setting), "\(orchard.label)")
            let verdict: OrchardJudgement = Field.judge(orchard.level, orchard.setting)
            #expect(verdict == orchard.verdict, "\(orchard.label) verdict: \(verdict.canonicalText)")
            #expect(verdict.canonicalText == F.plainVerdict(orchard.level, orchard.setting), "\(orchard.label)")
        }
        let small: Level = try F.fxSmall()
        let woken: OrchardSetting = OrchardSetting(powers: [0, 1, 2], phases: [0, 0, 8])
        #expect(Field.intensities(small, woken) == [14, 14, 24, 24], "24 = T wakes both dormant spots")
        let deep: OrchardSetting = OrchardSetting(powers: [1, 3, 2], phases: [0, 3, 8])
        #expect(Field.intensities(small, deep)[2] == -42, "−42 < −40")
        #expect(Field.readout(small, deep).spots[2].state == .dark, "only the upper cap scorches")
        let tall: Level = try F.tall()
        let over: OrchardSetting = OrchardSetting(powers: [1, 1, 1], phases: [0, 1, 5])
        #expect(Field.intensities(tall, over) == [-12, -19, 0, 26], "26 = S + 1")
        let even: Level = try F.even()
        let evenValues: [Int] = Field.intensities(even, OrchardSetting(powers: [1, 1], phases: [3, 7]))
        #expect(evenValues == [14, 0, 14, -28, -28, 14, 0, 0], "growth spots at exactly 14")
        let scorch: Level = try F.cxScorch()
        #expect(Field.intensities(scorch, F.cxScorchNearest) == [26, 34], "both above S = 24")
        #expect(Field.intensities(scorch, scorch.startSetting) == [12, 20])
        let delay: Level = try F.cxDelay()
        #expect(Field.intensities(delay, F.cxDelaySolution) == [18, 24])
        #expect(OrchardJudgement.solved.canonicalText == "solved")
        #expect(OrchardJudgement.impossible.canonicalText == "impossible")
        #expect(OrchardJudgement.unripe(scorched: [0], unlit: [1], woken: []).canonicalText == "unripe:0:1:")
        #expect(OrchardJudgement.unripe(scorched: [], unlit: [], woken: [2, 3]).canonicalText == "unripe:::2,3")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Field.judge(level, level.startSetting).canonicalText == F.startJudgements[index], "\(level.id)")
        }
    }

    @Test func silentEmitterPhasesAreDistinctSettingsWithEqualIntensities() throws {
        let off: Level = try F.cxOff()
        var settings: Set<OrchardSetting> = []
        var solving: Int = 0
        for phase in 0..<12 {
            let setting: OrchardSetting = OrchardSetting(powers: [0, 2], phases: [phase, 0])
            settings.insert(setting)
            #expect(Field.intensities(off, setting) == [16, 16, 0], "phase \(phase) changes nothing")
            if Field.judge(off, setting) == .solved { solving += 1 }
        }
        #expect(settings.count == 12 && solving == 12, "12 distinct solving settings (decision 7)")
    }

    @Test func solutionCountsOverEverySetting() throws {
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            guard let expected = F.solutionCounts[index] else { continue }
            var count: Int = 0
            let level: Level = levels[index]
            for setting in F.allSettings(level) where Field.physicalJudge(level, setting) == .solved {
                count += 1
            }
            #expect(count == expected, "\(levels[index].id) solving settings")
        }
        let scorch: Level = try F.cxScorch()
        for setting in F.allSettings(scorch) {
            #expect(Field.judge(scorch, setting) == .impossible, "a certified level is impossible everywhere")
        }
    }

    // MARK: Constraint form

    @Test func variablesAndDomain() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.constraintCount(small) == 3)
        #expect(Field.variables(small) == [0, 1])
        #expect(Field.domainSize == 48)
        for level in try F.fixtures() {
            #expect(Field.variables(level) == F.plainTurnable(level), "\(level.id) variables")
        }
        #expect(Field.setting(small, values: [27, 30]) == F.fxSolution, "12 · 2 + 3 and 12 · 2 + 6")
        #expect(Field.setting(small, values: [15, 40]) == small.startSetting, "the start's values")
        #expect(Field.setting(small, values: [27]) == nil, "one entry short")
        #expect(Field.setting(small, values: [27, 30, 0]) == nil, "one entry long")
        #expect(Field.setting(small, values: [27, 48]) == nil, "48 is outside the domain")
        #expect(Field.setting(small, values: [-1, 30]) == nil, "negative")
        let quad: Level = try F.quad()
        let quadSetting: OrchardSetting? = Field.setting(quad, values: [0, 47])
        #expect(quadSetting == OrchardSetting(powers: [0, 3, 3, 3], phases: [0, 5, 11, 2]), "pinned emitters kept")
    }

    @Test func constraintFormIsExactOnFullSettingsAndSilentOnShorterOnes() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxScorch(), try F.cxDelay(), try F.cxOff()]
        let expectedSolutions: [Int] = [1, 0, 1, 12]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let length: Int = Field.variables(level).count
            var solutions: Int = 0
            var inexact: Int = 0
            var disordered: Int = 0
            var unreported: Int = 0
            for values in Self.vectors(length: length, size: 48) {
                let setting: OrchardSetting = Self.plainSetting(level, values)
                let flags: [Bool] = Self.plainFlags(level, setting)
                let solves: Bool = F.plainJudge(level, setting) == "solved"
                if solves { solutions += 1 }
                let first: Int? = Field.firstViolation(level, prefix: values)
                if (first == nil) != solves { inexact += 1 }
                var lowest: Int? = nil
                for constraint in 0..<3 {
                    let violated: Bool = Field.violates(level, prefix: values, constraint: constraint)
                    if violated != flags[constraint] { disordered += 1 }
                    if violated && lowest == nil { lowest = constraint }
                }
                if first != lowest { disordered += 1 }
                if let reported = first, !Field.violates(level, prefix: values, constraint: reported) {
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
                    if Field.firstViolation(level, prefix: prefix) != nil { shorter += 1 }
                    for constraint in 0..<3 where Field.violates(level, prefix: prefix, constraint: constraint) {
                        shorter += 1
                    }
                }
            }
            #expect(shorter == 0, "\(level.id): a shorter prefix is never refuted")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.firstViolation(small, prefix: []) == nil, "nothing decided")
        #expect(Field.firstViolation(small, prefix: [15]) == nil, "emitter 1 undecided")
        #expect(Field.firstViolation(small, prefix: [15, 40]) == 0, "the start: spot 0 scorched")
        #expect(Field.violates(small, prefix: [15, 40], constraint: 1), "the start: spot 1 unlit too")
        #expect(!Field.violates(small, prefix: [15, 40], constraint: 2), "the start wakes no dormant spot")
        #expect(Field.firstViolation(small, prefix: [27, 30]) == nil, "the solution")
        #expect(Field.firstViolation(small, prefix: [27, 30, 99]) == nil, "entries past the variables are ignored")
        #expect(Field.firstViolation(small, prefix: [0, 12]) == 1, "woken at T: unlit first")
        #expect(Field.violates(small, prefix: [0, 12], constraint: 2), "and woken")
        #expect(Field.firstViolation(small, prefix: [12, 39]) == 1, "below −S: only spot 1 unlit")
        #expect(Field.firstViolation(small, prefix: [48, 40]) == nil, "an entry outside 0 … 47 is undecided")
        #expect(Field.firstViolation(small, prefix: [-1, 40]) == nil, "a negative entry is undecided")
        #expect(!Field.violates(small, prefix: [15, 40], constraint: 3), "no constraint 3")
        #expect(!Field.violates(small, prefix: [15, 40], constraint: -1), "no constraint −1")
        let scorch: Level = try F.cxScorch()
        #expect(Field.firstViolation(scorch, prefix: [47]) == 0, "power 3 phase 11 scorches")
        #expect(Field.firstViolation(scorch, prefix: [35]) == 1, "the start: the certified flag is not a constraint")
        let delay: Level = try F.cxDelay()
        #expect(Field.firstViolation(delay, prefix: [45]) == nil, "power 3 phase 9 solves")
        #expect(Field.firstViolation(delay, prefix: [38]) == 1, "the start leaves both spots unlit")
        let off: Level = try F.cxOff()
        #expect(Field.firstViolation(off, prefix: [44]) == 0, "the start scorches")
        for value in 0..<12 { #expect(Field.firstViolation(off, prefix: [value]) == nil, "power 0 phase \(value)") }
    }

    // MARK: Turns

    @Test func turnsListDialsInOrderAndLeaveOutStops() throws {
        let small: Level = try F.fxSmall()
        let expected: [DialTurn] = F.dials([0, 0, 1, 1, 2, 3, 3], [1, -1, 1, -1, -1, 1, -1])
        #expect(expected.count == 7 && Field.turns(small, small.startSetting) == expected,
                "7 turns: emitter 1 at power 3 has no power +1")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let count: Int = Field.turns(levels[index], levels[index].startSetting).count
            #expect(count == F.startTurnCounts[index], "\(levels[index].id) start turns")
        }
        var differences: Int = 0
        for setting in F.allSettings(small) {
            var plain: [DialTurn] = []
            for turn in F.plainTurns(small, setting) {
                if let dial = DialTurn(control: turn.control, direction: turn.direction) { plain.append(dial) }
            }
            let turns: [DialTurn] = Field.turns(small, setting)
            if turns != plain { differences += 1 }
            for turn in turns {
                let moved: OrchardSetting? = Field.turned(small, setting, turn)
                let expectedMove: OrchardSetting = F.plainTurned(setting, control: turn.control,
                                                                 direction: turn.direction)
                if moved != expectedMove { differences += 1 }
            }
        }
        #expect(differences == 0, "turns and turned equal the plain rule on every setting")
    }

    @Test func turnedRefusesPinnedUnknownAndStops() throws {
        let small: Level = try F.fxSmall()
        let start: OrchardSetting = small.startSetting
        let refused: [DialTurn] = F.dials([4, 5, 6, 7, -1, 2], [1, -1, 1, 1, -1, 1])
        #expect(refused.count == 6)
        for turn in refused {
            #expect(Field.turned(small, start, turn) == nil, "control \(turn.control) \(turn.direction) is refused")
        }
        let offStart: OrchardSetting = OrchardSetting(powers: [0, 3, 2], phases: [3, 4, 8])
        let powerDown: [DialTurn] = F.dials([0], [-1])
        #expect(Field.turned(small, offStart, powerDown[0]) == nil, "power 0 − 1 is a stop")
        #expect(Field.turned(small, start, powerDown[0]) == OrchardSetting(powers: [0, 3, 2], phases: [3, 4, 8]))
        guard let up = DialTurn(control: 1, direction: 1), let down = DialTurn(control: 1, direction: -1) else {
            Issue.record("phase turns")
            return
        }
        let eleven: OrchardSetting = OrchardSetting(powers: [1, 3, 2], phases: [11, 4, 8])
        let zero: OrchardSetting = OrchardSetting(powers: [1, 3, 2], phases: [0, 4, 8])
        #expect(Field.turned(small, eleven, up) == zero, "phase 11 + 1 wraps to 0")
        #expect(Field.turned(small, zero, down) == eleven, "phase 0 − 1 wraps to 11")
        let short: OrchardSetting = OrchardSetting(powers: [1, 3], phases: [3, 4])
        #expect(Field.turned(small, short, up) == nil, "a short setting")
        let odd: OrchardSetting = OrchardSetting(powers: [Int.max, 3, 2], phases: [Int.min, 4, 8])
        #expect(Field.turned(small, odd, powerDown[0]) == nil, "an unchecked power never traps")
        #expect(Field.turned(small, odd, up)?.phases[0] != nil, "an unchecked phase never traps")
        var walk: OrchardSetting = start
        #expect(F.fxWitness.count == 4)
        for turn in F.fxWitness {
            guard let next = Field.turned(small, walk, turn) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            walk = next
        }
        #expect(walk == F.fxSolution, "the 4-step witness reaches the solution")
        #expect(Field.judge(small, walk) == .solved)
    }

    // MARK: Hashes

    /// The readout text of the fixture's solution, from the independent model.
    static let solutionText: String = "orchard 6x6 k2 t24 s40\nemitters 0:5,0a2p3;1:4,3a2p6;2:1,2a2p8#\n"
        + "spots 0:0,0g=40[-16,28,28]l;1:2,0g=24[-32,28,28]l;2:4,5d=0[0,-16,16]d;3:3,0d=20[-28,16,32]d\n"
        + "judgement solved\n"

    /// The tail of the readout text of the fixture's start, from the independent model.
    static let startTail: String = "spots 0:0,0g=62[-8,42,28]s;1:2,0g=12[-16,0,28]d;2:4,5d=-32[0,-48,16]d;"
        + "3:3,0d=-6[-14,-24,32]d\njudgement unripe:0:1:\n"

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let text: String = Self.plainReadoutText(small, F.fxSolution)
        #expect(text == Self.solutionText)
        let hash: String = Field.readoutHash(small, F.fxSolution)
        #expect(hash == StableHash.sha256Hex(Array(text.utf8)), "the hash of the independent text")
        #expect(hash.count == 64)
        let startText: String = Self.plainReadoutText(small, small.startSetting)
        #expect(startText.hasPrefix("orchard 6x6 k2 t24 s40\nemitters 0:5,0a1p3;1:4,3a3p4;2:1,2a2p8#\n"))
        #expect(startText.hasSuffix(Self.startTail))
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.startSetting)
            #expect(Field.readoutHash(level, level.startSetting) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let scorchText: String = Self.plainReadoutText(try F.cxScorch(), F.cxScorchNearest)
        #expect(scorchText.hasSuffix("\njudgement unripe:0,1::\n"), "the readout shows the field, not the flag")
        F.checkPin("readout r03-g15-fx-small solution", hash, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, settings: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.settings == 2_304, "2,304 reachable settings")
        let text: String = walk?.text ?? ""
        let firstLines: String = "a0=1,p0=3;a1=3,p1=4;a2=2,p2=8 unripe:0:1:\n"
            + "a0=2,p0=3;a1=3,p1=4;a2=2,p2=8 unripe:0:1:\n" + "a0=0,p0=3;a1=3,p1=4;a2=2,p2=8 unripe:0::\n"
        #expect(text.hasPrefix(firstLines), "the first three lines")
        #expect(text.contains("a0=2,p0=3;a1=2,p1=6;a2=2,p2=8 solved\n"), "the solution is reached")
        let digest: String? = Field.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Field.judgementDigest(small) == digest, "repeatable")
        F.checkPin("digest r03-g15-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let reachable: [Int?] = [2_304, 48, 48, 48, 48, 2_304, 2_304, 48, 48, nil]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, settings: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.settings == reachable[index], "\(level.id) reachable settings")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Field.judgementDigest(level) == expected, "\(level.id) digest")
        }
        let grove: Level = try F.grove()
        #expect(grove.turnableEmitters.count == 3 && Field.judgementDigest(grove) == nil, "nil above 4,096 settings")
    }

    // MARK: Descriptions

    @Test func descriptionsNameEverySpotAndEmitter() throws {
        let small: Level = try F.fxSmall()
        let start: OrchardSetting = small.startSetting
        #expect(Field.describe(small, start, spot: 0) == "spot 0: growth at 0,0, intensity 62, scorched, too bright")
        #expect(Field.describe(small, start, spot: 1) == "spot 1: growth at 2,0, intensity 12, dark, needs light")
        #expect(Field.describe(small, start, spot: 2)
                == "spot 2: dormant at 4,5, intensity -32, dark, as it should be")
        let woken: OrchardSetting = OrchardSetting(powers: [0, 1, 2], phases: [0, 0, 8])
        #expect(Field.describe(small, woken, spot: 3) == "spot 3: dormant at 3,0, intensity 24, lit, must stay dark")
        #expect(Field.describe(small, F.fxSolution, spot: 0)
                == "spot 0: growth at 0,0, intensity 40, lit, as it should be")
        #expect(Field.describe(small, start, spot: 4) == "" && Field.describe(small, start, spot: -1) == "")
        #expect(Field.describe(small, start, emitter: 0) == "emitter 0: at 5,0, power 1, phase 3, turnable")
        #expect(Field.describe(small, start, emitter: 2) == "emitter 2: at 1,2, power 2, phase 8, pinned")
        #expect(Field.describe(small, F.fxSolution, emitter: 1) == "emitter 1: at 4,3, power 2, phase 6, turnable")
        #expect(Field.describe(small, start, emitter: 3) == "" && Field.describe(small, start, emitter: -1) == "")
        for level in try F.fixtures() {
            for spot in 0..<level.spotCells.count {
                let text: String = Field.describe(level, level.startSetting, spot: spot)
                #expect(text.hasPrefix("spot \(spot): "), "\(level.id) spot \(spot)")
            }
            for emitter in 0..<level.emitterCells.count {
                let text: String = Field.describe(level, level.startSetting, emitter: emitter)
                #expect(text.hasPrefix("emitter \(emitter): at "), "\(level.id) emitter \(emitter)")
            }
        }
    }
}
