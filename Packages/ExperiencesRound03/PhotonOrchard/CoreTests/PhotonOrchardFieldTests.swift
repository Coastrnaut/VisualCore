// PhotonOrchardFieldTests — feature R03-G17-01 T-R03G1701-010 (FR-R03G1701-004 … 007, 010, 011; SC-R03G1701-004,
// 008; spec decisions 1 … 7; research S3, S4, S6). The prism ids, the beam traces, readouts and judgements against the
// independent evaluation of `OrchardFixtures` (its own offset triples, box test, modulo 12 and loop set), one setting
// per way a beam ends, the named orchards, the prefix-sound constraint form (equal to a brute-force check of the
// decided beams on every prefix), the variables and domain, the prism turns, the readout hash, the judgement digest
// and the descriptions.
//
// Predictions of the independent model (predict_b.py, outside the repository, 2026-12-23), repeated here:
// - r03-g17-fx-small at the start (3, 0, 0, 3): beam 0 enters (1,0,0), (2,0,0), (1,0,0), (0,0,0), hues [3], ends at
//   its emitter; beam 1 enters (1,1,1), (2,1,1), hues [7], arrives at fruit 0 with hue 7; unripe:1:0:0. At the
//   solution (1, 2, 5, 3) beam 0 enters (1,0,0), (2,0,0), (2,1,0), (2,1,1), hues [3, 8], arrives at fruit 0 with hue 8;
//   beam 1 enters (1,1,1), (1,1,0), (0,1,0), hues [7, 8], arrives at fruit 1 with hue 8; solved.
// - The readout hashes of the fixture's start aea051b3…dfac5019 and solution 4f925789…fa6462e6, the judgement digests
//   of r03-g17-fx-small 57383a18…8fb79c6664 (216 settings) and of r03-g17-cube b7b7be2a…a9906009a633 (1,296
//   settings), all over the texts written in this file; the lead compares the printed values with the full predictions.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

@Suite struct PhotonOrchardFieldTests {
    typealias Level = PhotonOrchardLevel
    typealias Field = PhotonOrchardField
    typealias F = OrchardFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g17-fx-small start. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "aea051b3cf1097e6b340cc704cffa2e06ef790d11ae8bc81efd79dc4dfac5019"

    /// The pinned readout hash of the r03-g17-fx-small solution. "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "4f9257898166c0609252d3cc471abb08b7dc252587b658f58db6594ffa6462e6"

    /// The pinned judgement digest of r03-g17-fx-small (216 reachable settings). "RECORD" likewise.
    static let pinnedSmallDigest: String =
        "57383a18d2c457bfe405c55840795b4e19b9b7dd63b78819e2fe608fb79c6664"

    /// The pinned judgement digest of r03-g17-cube (1,296 reachable settings). "RECORD" likewise.
    static let pinnedCubeDigest: String =
        "b7b7be2a0febc0875c849ad290ca41cccc45e04638abba9de202a9906009a633"

    // MARK: Independent helpers

    /// The setting of `directions`.
    static func at(_ directions: [Int]) -> PhotonSetting {
        PhotonSetting(directions: directions)
    }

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

    /// The setting of the full value vector `values` (one direction per turnable prism), by plain assignment.
    static func plainSetting(_ level: Level, _ values: [Int]) -> PhotonSetting {
        var setting: PhotonSetting = PhotonSetting(directions: level.prismDirections)
        let prisms: [Int] = F.plainTurnable(level)
        for position in 0..<prisms.count { setting.directions[prisms[position]] = values[position] }
        return setting
    }

    /// The raw values of `hues`.
    static func raw(_ hues: [HueStep]) -> [Int] {
        var result: [Int] = []
        for hue in hues { result.append(hue.rawValue) }
        return result
    }

    /// A kernel beam in the plain form: cells as [x, y, z], hues and the final hue as integers, the end as text.
    static func plain(_ beam: BeamReadout) -> F.PlainBeam {
        var cells: [[Int]] = []
        for cell in beam.path { cells.append([cell.x, cell.y, cell.z]) }
        return F.PlainBeam(cells: cells, hues: Self.raw(beam.hues), finalHue: beam.finalHue.rawValue,
                           end: beam.end.text)
    }

    /// The cells (x, y, z) of `triples`.
    static func cells(_ triples: [[Int]]) -> [GridPoint] {
        var result: [GridPoint] = []
        for triple in triples { result.append(GridPoint(x: triple[0], y: triple[1], z: triple[2])) }
        return result
    }

    /// The readout text by the independent evaluation (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ setting: PhotonSetting) -> String {
        var beams: [String] = []
        for emitter in 0..<level.emitterCells.count {
            let beam: F.PlainBeam = F.plainTrace(level, setting, emitter: emitter)
            beams.append("\(emitter):\(beam.cells.count)>" + beam.end + "h\(beam.finalHue)")
        }
        let arrivals: [[Int]] = F.plainArrivals(level, setting)
        var fruits: [String] = []
        for fruit in 0..<level.fruitCells.count {
            var hues: [String] = []
            for hue in arrivals[fruit] { hues.append(String(hue)) }
            let target: Int = level.fruitHues[fruit]
            let head: String = "\(fruit):h\(target)" + F.plainState(target, arrivals[fruit])
            fruits.append(head + "[" + hues.joined(separator: ",") + "]")
        }
        var prisms: [String] = []
        for prism in 0..<level.prismCells.count {
            let body: String = "\(prism):d\(setting.directions[prism])s\(level.prismShifts[prism])"
            prisms.append(body + (level.pinned.contains(prism) ? "#" : ""))
        }
        var text: String = "orchard \(level.size[0]),\(level.size[1]),\(level.size[2])\n"
        text += "beams " + beams.joined(separator: ";") + "\n"
        text += "fruits " + fruits.joined(separator: ";") + "\n"
        text += "prisms " + prisms.joined(separator: ";") + "\n"
        return text + "judgement " + F.plainJudge(level, setting) + "\n"
    }

    /// The independent digest text: one line per reachable setting, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, settings: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for setting in reached { text += F.plainLine(setting) + " " + F.plainVerdict(level, setting) + "\n" }
        return (text, reached.count)
    }

    /// The number of mismatches between the kernel and the independent evaluation at `setting`: every trace, the
    /// readout's beams, fruits and prisms, and both judgements.
    static func mismatches(_ level: Level, _ setting: PhotonSetting) -> Int {
        var count: Int = 0
        let readout: PhotonReadout = Field.readout(level, setting)
        let emitters: Int = level.emitterCells.count
        if readout.beams.count != emitters || readout.fruits.count != level.fruitCells.count { return 1 }
        if readout.prisms.count != level.prismCells.count { return 1 }
        for emitter in 0..<emitters {
            let expected: F.PlainBeam = F.plainTrace(level, setting, emitter: emitter)
            if Self.plain(Field.trace(level, setting, emitter: emitter)) != expected { count += 1 }
            if Self.plain(readout.beams[emitter]) != expected || readout.beams[emitter].emitter != emitter {
                count += 1
            }
        }
        let arrivals: [[Int]] = F.plainArrivals(level, setting)
        for fruit in 0..<level.fruitCells.count {
            let shown: FruitReadout = readout.fruits[fruit]
            if shown.target.rawValue != level.fruitHues[fruit] || shown.glyph != shown.target.glyph { count += 1 }
            if Self.raw(shown.arrivals) != arrivals[fruit] { count += 1 }
            var letter: String = "r"
            if shown.state == .dark { letter = "d" }
            if shown.state == .bruised { letter = "b" }
            if letter != F.plainState(level.fruitHues[fruit], arrivals[fruit]) { count += 1 }
        }
        for prism in 0..<level.prismCells.count {
            let shown: PrismReadout = readout.prisms[prism]
            if shown.direction.rawValue != setting.directions[prism] || shown.shift != level.prismShifts[prism] {
                count += 1
            }
            if shown.isPinned != level.pinned.contains(prism) { count += 1 }
        }
        if Field.physicalJudge(level, setting).canonicalText != F.plainJudge(level, setting) { count += 1 }
        if Field.judge(level, setting).canonicalText != F.plainVerdict(level, setting) { count += 1 }
        return count
    }

    // MARK: Prism ids

    @Test func prismIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cube(), try F.line()]
        for level in levels {
            var ids: Set<String> = []
            for control in 0..<level.prismCells.count {
                let expected: String = "p" + String(control)
                #expect(Field.prismID(level, control: control) == expected, "\(level.id) prism \(control)")
                #expect(Field.control(level, id: expected) == control, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.prismCells.count, "\(level.id): one id per prism")
            #expect(Field.prismID(level, control: -1) == nil, "\(level.id) control −1")
            #expect(Field.prismID(level, control: level.prismCells.count) == nil, "\(level.id) past the prisms")
        }
        let small: Level = levels[0]
        for prism in 0...3 { #expect(Field.control(small, id: "p\(prism)") == prism, "p\(prism) on the fixture") }
        #expect(Field.control(small, id: "p3") == 3, "the pinned prism has an id")
        let refused: [String] = ["p4", "p01", "p-1", "p+1", "P2", "p", "q2", "", " p1", "p1 ", "pp1", "p 1", "x"]
        for text in refused { #expect(Field.control(small, id: text) == nil, "\(text) is refused") }
        let cube: Level = levels[1]
        #expect(Field.control(cube, id: "p7") == 7 && Field.control(cube, id: "p8") == nil, "eight prisms")
    }

    // MARK: Traces

    @Test func fixtureTracesAtTheStartAndTheSolution() throws {
        let small: Level = try F.fxSmall()
        let start: PhotonSetting = small.startSetting
        let back: BeamReadout = Field.trace(small, start, emitter: 0)
        #expect(back.path == Self.cells([[1, 0, 0], [2, 0, 0], [1, 0, 0], [0, 0, 0]]), "sent straight back")
        #expect(Self.raw(back.hues) == [3] && back.finalHue.rawValue == 3 && back.end == .emitter)
        #expect(back.end.isLost && back.emitter == 0)
        let bruise: BeamReadout = Field.trace(small, start, emitter: 1)
        #expect(bruise.path == Self.cells([[1, 1, 1], [2, 1, 1]]))
        #expect(Self.raw(bruise.hues) == [7] && bruise.finalHue.rawValue == 7 && bruise.end == .fruit(0))
        #expect(!bruise.end.isLost)
        let first: BeamReadout = Field.trace(small, F.fxSolution, emitter: 0)
        #expect(first.path == Self.cells([[1, 0, 0], [2, 0, 0], [2, 1, 0], [2, 1, 1]]))
        #expect(Self.raw(first.hues) == [3, 8] && first.finalHue.rawValue == 8 && first.end == .fruit(0))
        let second: BeamReadout = Field.trace(small, F.fxSolution, emitter: 1)
        #expect(second.path == Self.cells([[1, 1, 1], [1, 1, 0], [0, 1, 0]]))
        #expect(Self.raw(second.hues) == [7, 8] && second.finalHue.rawValue == 8 && second.end == .fruit(1))
        let outside: BeamReadout = Field.trace(small, start, emitter: 2)
        #expect(outside.path.isEmpty && outside.end == .out, "an emitter index outside the level")
        let short: PhotonSetting = Self.at([1])
        #expect(Field.trace(small, short, emitter: 0).end == .out, "prism 1 reads its start direction +x")
        let odd: PhotonSetting = Self.at([7, -4, Int.max, Int.min])
        #expect(Field.readout(small, odd).beams.count == 2, "unchecked directions never trap")
    }

    @Test func oneSettingPerWayABeamEnds() throws {
        let small: Level = try F.fxSmall()
        let leaf: BeamReadout = Field.trace(small, Self.at([0, 0, 0, 3]), emitter: 0)
        #expect(leaf.end == .leaf && leaf.path == Self.cells([[1, 0, 0], [2, 0, 0], [3, 0, 0]]), "beam 0 at a leaf")
        let out: BeamReadout = Field.trace(small, Self.at([1, 0, 0, 3]), emitter: 0)
        #expect(out.end == .out && out.path == Self.cells([[1, 0, 0], [2, 0, 0], [2, 1, 0], [3, 1, 0]]), "beam 0 out")
        #expect(out.finalHue.rawValue == 8)
        let loop: BeamReadout = Field.trace(small, Self.at([1, 4, 0, 3]), emitter: 0)
        #expect(loop.end == .loop && loop.path.count == 8, "beam 0 bounces between prisms 0 and 1")
        #expect(Self.raw(loop.hues) == [3, 8, 11, 4, 7, 0, 3], "it would leave prism 0 along +y with hue 3 again")
        let edge: BeamReadout = Field.trace(small, Self.at([0, 0, 2, 3]), emitter: 1)
        #expect(edge.end == .out && edge.path == Self.cells([[1, 1, 1]]), "beam 1 out through the top")
        let foliage: BeamReadout = Field.trace(small, Self.at([0, 0, 4, 3]), emitter: 1)
        #expect(foliage.end == .leaf && foliage.path == Self.cells([[1, 1, 1], [1, 0, 1]]), "beam 1 at a leaf")
        let home: BeamReadout = Field.trace(small, Self.at([0, 0, 1, 3]), emitter: 1)
        #expect(home.end == .emitter && home.path == Self.cells([[1, 1, 1], [1, 2, 1]]), "beam 1 back home")
        let ends: [BeamEnd] = [.fruit(2), .out, .leaf, .emitter, .loop]
        var texts: [String] = []
        for end in ends { texts.append(end.text) }
        #expect(texts == ["f2", "out", "leaf", "emitter", "loop"])
        let loopLevel: Level = try F.cxLoop()
        let caught: BeamReadout = Field.trace(loopLevel, Self.at([1, 4]), emitter: 0)
        #expect(caught.end == .loop && caught.path.count == 9, "counterexample 3 at +y")
        let line: Level = try F.line()
        let away: BeamReadout = Field.trace(line, line.startSetting, emitter: 0)
        #expect(away.end == .out && away.path == Self.cells([[1, 0, 0]]), "the line's prism sends the beam out")
    }

    // MARK: Readouts

    @Test func everySettingOfSixSmallLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxTwin(), try F.cxStop(), try F.cxLoop(), try F.tall(),
                               try F.slab()]
        let expectedCounts: [Int] = [216, 6, 6, 6, 36, 36]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let all: [PhotonSetting] = F.allSettings(level)
            #expect(all.count == expectedCounts[position], "\(level.id) settings")
            var count: Int = 0
            for setting in all { count += Self.mismatches(level, setting) }
            #expect(count == 0, "\(level.id): traces, readouts and judgements equal the plain evaluation")
        }
    }

    @Test func pseudoRandomSettingsOfTheCubeMatchTheIndependentEvaluation() throws {
        let cube: Level = try F.cube()
        var generator: F.LCG = F.LCG(seed: 1)
        var count: Int = 0
        var ends: Set<String> = []
        for _ in 0..<200 {
            var setting: PhotonSetting = cube.startSetting
            for prism in cube.turnablePrisms { setting.directions[prism] = generator.next(below: 6) }
            count += Self.mismatches(cube, setting)
            for emitter in 0..<4 { ends.insert(F.plainTrace(cube, setting, emitter: emitter).end) }
        }
        #expect(count == 0, "r03-g17-cube: 200 settings from the LCG (seed 1)")
        #expect(ends.count >= 2, "the cube's beams end in more than one way")
        for level in try F.fixtures() {
            #expect(Self.mismatches(level, level.startSetting) == 0, "\(level.id) start")
        }
    }

    @Test func readoutListsEveryFruitAndPrism() throws {
        let small: Level = try F.fxSmall()
        let start: PhotonReadout = Field.readout(small, small.startSetting)
        #expect(start.beams.count == 2 && start.fruits.count == 2 && start.prisms.count == 4)
        let eight: HueStep = HueStep(wrapping: 8)
        let bruised: FruitReadout = FruitReadout(target: eight, glyph: eight.glyph, arrivals: [HueStep(wrapping: 7)],
                                                 state: .bruised)
        #expect(start.fruits[0] == bruised, "fruit 0: hue 7 arrives at a hue-8 fruit")
        let dark: FruitReadout = FruitReadout(target: eight, glyph: eight.glyph, arrivals: [], state: .dark)
        #expect(start.fruits[1] == dark, "fruit 1: nothing arrives")
        #expect(start.prisms[0] == PrismReadout(direction: .minusX, shift: 3, isPinned: false))
        #expect(start.prisms[3] == PrismReadout(direction: .minusX, shift: 1, isPinned: true))
        let solved: PhotonReadout = Field.readout(small, F.fxSolution)
        var states: [FruitState] = []
        for fruit in solved.fruits { states.append(fruit.state) }
        #expect(states == [.ripe, .ripe], "both fruits ripe at the solution")
        #expect(solved.prisms[0].direction == .plusY && solved.prisms[1].direction == .plusZ)
        #expect(solved.prisms[2].direction == .minusZ && solved.prisms[3].direction == .minusX)
        let twin: Level = try F.cxTwin()
        let both: PhotonReadout = Field.readout(twin, twin.startSetting)
        #expect(Self.raw(both.fruits[0].arrivals) == [0, 3] && both.fruits[0].state == .bruised,
                "a bruise beside a ripe hue, arrivals in emitter order")
        let loopLevel: Level = try F.cxLoop()
        let ripe: PhotonReadout = Field.readout(loopLevel, Self.at([0, 4]))
        #expect(Self.raw(ripe.fruits[0].arrivals) == [1, 1] && ripe.fruits[0].state == .ripe,
                "two beams of the target hue ripen a fruit")
    }

    // MARK: Judgements

    /// One named orchard: a level, a setting and the expected judgements (the field's and the verdict with the flag).
    struct Named {
        let label: String
        let level: Level
        let setting: PhotonSetting
        let physical: PhotonJudgement
        let verdict: PhotonJudgement
    }

    /// The fixed orchards of the task (at least 8), with the independent model's verdicts.
    static func named() throws -> [Named] {
        let small: Level = try F.fxSmall()
        let twin: Level = try F.cxTwin()
        let stop: Level = try F.cxStop()
        let loop: Level = try F.cxLoop()
        let tall: Level = try F.tall()
        let line: Level = try F.line()
        var result: [Named] = []
        func add(_ label: String, _ level: Level, _ setting: PhotonSetting, _ physical: PhotonJudgement,
                 _ verdict: PhotonJudgement) {
            result.append(Named(label: label, level: level, setting: setting, physical: physical, verdict: verdict))
        }
        func unripe(_ dark: [Int], _ bruised: [Int], _ lost: [Int]) -> PhotonJudgement {
            .unripe(dark: dark, bruised: bruised, lost: lost)
        }
        add("the fixture's solution", small, F.fxSolution, .solved, .solved)
        let startText: PhotonJudgement = unripe([1], [0], [0])
        add("the fixture's start (dark, bruised, back into its emitter)", small, small.startSetting, startText,
            startText)
        add("a bruise beside a ripe hue (counterexample 1)", twin, twin.startSetting, unripe([], [0], []), .impossible)
        add("a beam stopped at the first fruit (counterexample 2)", stop, Self.at([4]), .solved, .solved)
        add("counterexample 2's start", stop, stop.startSetting, unripe([1], [], [1]), unripe([1], [], [1]))
        add("a loop (counterexample 3)", loop, Self.at([1, 4]), unripe([], [], [0]), unripe([], [], [0]))
        add("counterexample 3 solved", loop, Self.at([0, 4]), .solved, .solved)
        add("lost at the edge", small, Self.at([1, 0, 0, 3]), startText, startText)
        add("lost at a leaf", small, Self.at([0, 0, 0, 3]), startText, startText)
        add("lost at an emitter and at a leaf", small, Self.at([0, 0, 1, 3]), unripe([0, 1], [], [0, 1]),
            unripe([0, 1], [], [0, 1]))
        add("a loop in the fixture", small, Self.at([1, 4, 0, 3]), startText, startText)
        add("a certified tall orchard", tall, tall.startSetting, unripe([1], [0], []), .impossible)
        add("the line solved", line, Self.at([0]), .solved, .solved)
        add("the line's start", line, line.startSetting, unripe([0], [], [0]), unripe([0], [], [0]))
        return result
    }

    @Test func namedOrchardsMatchTheIndependentEvaluation() throws {
        let orchards: [Named] = try Self.named()
        #expect(orchards.count >= 8)
        for orchard in orchards {
            let physical: PhotonJudgement = Field.physicalJudge(orchard.level, orchard.setting)
            #expect(physical == orchard.physical, "\(orchard.label): \(physical.canonicalText)")
            #expect(physical.canonicalText == F.plainJudge(orchard.level, orchard.setting), "\(orchard.label)")
            let verdict: PhotonJudgement = Field.judge(orchard.level, orchard.setting)
            #expect(verdict == orchard.verdict, "\(orchard.label) verdict: \(verdict.canonicalText)")
            #expect(verdict.canonicalText == F.plainVerdict(orchard.level, orchard.setting), "\(orchard.label)")
            #expect(Self.mismatches(orchard.level, orchard.setting) == 0, "\(orchard.label) readout")
        }
        #expect(PhotonJudgement.solved.canonicalText == "solved")
        #expect(PhotonJudgement.impossible.canonicalText == "impossible")
        #expect(PhotonJudgement.unripe(dark: [1], bruised: [0], lost: [0]).canonicalText == "unripe:1:0:0")
        #expect(PhotonJudgement.unripe(dark: [], bruised: [], lost: [0]).canonicalText == "unripe:::0")
        let many: PhotonJudgement = .unripe(dark: [0, 1, 2, 3, 4, 5], bruised: [], lost: [0, 1, 2, 3])
        #expect(many.canonicalText == "unripe:0,1,2,3,4,5::0,1,2,3")
        let starts: [String] = ["unripe:1:0:0", "impossible", "unripe:1::1", "unripe:::0", "unripe:0::0", "impossible",
                                "impossible", "impossible", "impossible", "unripe:0::0"]
        let physical: [String] = ["unripe:1:0:0", "unripe::0:", "unripe:1::1", "unripe:::0", "unripe:0::0",
                                  "unripe:1:0:", "unripe:0,1::0,1", "unripe:0,1::0,1", "unripe:0,1,2,3,4,5::0,1,2,3",
                                  "unripe:0::0"]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Field.judge(level, level.startSetting).canonicalText == starts[index], "\(level.id)")
            #expect(Field.physicalJudge(level, level.startSetting).canonicalText == physical[index], "\(level.id)")
        }
    }

    @Test func solutionCountsOverEverySetting() throws {
        let levels: [Level] = try F.fixtures()
        let expected: [Int] = [1, 0, 1, 1, 1, 0, 0, 0, 0, 1]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            var count: Int = 0
            var plainCount: Int = 0
            for setting in F.allSettings(level) {
                if Field.physicalJudge(level, setting) == .solved { count += 1 }
                if F.plainJudge(level, setting) == "solved" { plainCount += 1 }
            }
            #expect(count == expected[index] && plainCount == expected[index], "\(level.id) solving settings")
        }
        for level in levels where level.certifiedImpossible {
            var impossible: Int = 0
            for setting in F.allSettings(level) where Field.judge(level, setting) == .impossible { impossible += 1 }
            #expect(impossible == level.settingCount, "\(level.id): a certified level is impossible everywhere")
        }
        let flagged: Level = try F.cxTwin()
        for setting in F.allSettings(flagged) {
            #expect(Field.physicalJudge(flagged, setting) != .impossible, "physicalJudge never says impossible")
        }
    }

    // MARK: Constraint form

    @Test func variablesAndDomain() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.constraintCount(small) == 3)
        #expect(Field.variables(small) == [0, 1, 2])
        #expect(Field.domainSize == 6)
        for level in try F.fixtures() {
            #expect(Field.variables(level) == F.plainTurnable(level), "\(level.id) variables")
        }
        #expect(Field.setting(small, values: [1, 2, 5]) == F.fxSolution)
        #expect(Field.setting(small, values: [3, 0, 0]) == small.startSetting, "the start's values")
        #expect(Field.setting(small, values: [1, 2]) == nil, "one entry short")
        #expect(Field.setting(small, values: [1, 2, 5, 0]) == nil, "one entry long")
        #expect(Field.setting(small, values: [1, 2, 6]) == nil, "6 is outside the domain")
        #expect(Field.setting(small, values: [-1, 2, 5]) == nil, "−1 is outside the domain")
        let cube: Level = try F.cube()
        let cubeSetting: PhotonSetting? = Field.setting(cube, values: [0, 1, 2, 3])
        #expect(cubeSetting == Self.at([1, 0, 1, 2, 2, 5, 3, 5]), "the pinned prisms keep their directions")
    }

    @Test func constraintFormEqualsTheDecidedBeamsOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxTwin(), try F.cxStop(), try F.cxLoop()]
        let expectedSolutions: [Int] = [1, 0, 1, 1]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let length: Int = Field.variables(level).count
            var solutions: Int = 0
            var inexact: Int = 0
            var different: Int = 0
            var unreported: Int = 0
            for cut in 0...length {
                for prefix in Self.vectors(length: cut, size: 6) {
                    let first: Int? = Field.firstViolation(level, prefix: prefix)
                    if first != F.plainFirstViolation(level, prefix: prefix) { different += 1 }
                    let flags: [Bool] = F.plainFlags(level, prefix: prefix)
                    for constraint in 0..<3 {
                        let violated: Bool = Field.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Field.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    guard cut == length else { continue }
                    let solves: Bool = F.plainJudge(level, Self.plainSetting(level, prefix)) == "solved"
                    if solves { solutions += 1 }
                    if (first == nil) != solves { inexact += 1 }
                }
            }
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check of the decided beams")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it does not solve")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func noPrefixOfASolvingSettingIsRefuted() throws {
        for level in try F.fixtures() {
            let length: Int = Field.variables(level).count
            var refuted: Int = 0
            var solving: Int = 0
            for values in Self.vectors(length: length, size: 6) {
                guard F.plainJudge(level, Self.plainSetting(level, values)) == "solved" else { continue }
                solving += 1
                for cut in 0...length where Field.firstViolation(level, prefix: Array(values[0..<cut])) != nil {
                    refuted += 1
                }
            }
            #expect(refuted == 0, "\(level.id): \(solving) solving settings, no prefix refuted")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.firstViolation(small, prefix: []) == nil, "both beams enter a turnable prism first")
        #expect(Field.firstViolation(small, prefix: [3]) == 0, "prism 0 at −x sends beam 0 back into its emitter")
        #expect(Field.firstViolation(small, prefix: [1]) == nil, "beam 0 reaches the undecided prism 1")
        #expect(Field.firstViolation(small, prefix: [1, 2]) == nil, "beam 0 ripens fruit 0; beam 1 undecided")
        #expect(Field.firstViolation(small, prefix: [1, 2, 5]) == nil, "the solution")
        #expect(Field.firstViolation(small, prefix: [1, 2, 5, 99]) == nil, "entries past the variables are ignored")
        #expect(Field.firstViolation(small, prefix: [1, 2, 0]) == 1, "beam 1 bruises fruit 0 with hue 7")
        #expect(Field.violates(small, prefix: [1, 2, 0], constraint: 2), "and fruit 1 stays dark")
        #expect(!Field.violates(small, prefix: [1, 2, 0], constraint: 0), "no beam is lost")
        #expect(Field.firstViolation(small, prefix: [6, 2, 5]) == nil, "6 leaves prism 0 undecided")
        #expect(Field.firstViolation(small, prefix: [1, -1, 5]) == nil, "−1 leaves prism 1 undecided")
        #expect(!Field.violates(small, prefix: [3, 0, 0], constraint: 3), "no constraint 3")
        #expect(!Field.violates(small, prefix: [3, 0, 0], constraint: -1), "no constraint −1")
        let twin: Level = try F.cxTwin()
        #expect(Field.firstViolation(twin, prefix: []) == nil, "the certified flag is not a constraint")
        #expect(Field.firstViolation(twin, prefix: [0]) == 1, "hue 0 bruises the hue-3 fruit")
        #expect(Field.firstViolation(twin, prefix: [1]) == 0, "beam 0 leaves the lattice")
        let loop: Level = try F.cxLoop()
        #expect(Field.firstViolation(loop, prefix: [1]) == 0, "a loop through the pinned prism 1 is decided")
        #expect(Field.firstViolation(loop, prefix: [0]) == nil, "counterexample 3 solved")
    }

    // MARK: Turns

    @Test func turnsListPrismsInOrder() throws {
        let small: Level = try F.fxSmall()
        let expected: [DialTurn] = F.turns([0, 0, 1, 1, 2, 2], [1, -1, 1, -1, 1, -1])
        #expect(expected.count == 6 && Field.turns(small, small.startSetting) == expected, "6 turns at the start")
        let counts: [Int] = [6, 2, 2, 2, 2, 4, 4, 6, 8, 2]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let count: Int = Field.turns(levels[index], levels[index].startSetting).count
            #expect(count == counts[index], "\(levels[index].id) start turns")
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
                let moved: PhotonSetting? = Field.turned(small, setting, turn)
                let expectedMove: PhotonSetting = F.plainTurned(setting, control: turn.control,
                                                                direction: turn.direction)
                if moved != expectedMove { differences += 1 }
            }
        }
        #expect(differences == 0, "turns and turned equal the plain rule on every setting")
    }

    @Test func turnedRefusesPinnedUnknownAndWraps() throws {
        let small: Level = try F.fxSmall()
        let start: PhotonSetting = small.startSetting
        let refused: [DialTurn] = F.turns([3, 3, 4, -1], [1, -1, 1, -1])
        #expect(refused.count == 4)
        for turn in refused {
            #expect(Field.turned(small, start, turn) == nil, "control \(turn.control) \(turn.direction) is refused")
        }
        guard let up = DialTurn(control: 2, direction: 1), let down = DialTurn(control: 2, direction: -1) else {
            Issue.record("prism 2 turns")
            return
        }
        let minusZ: PhotonSetting = Self.at([3, 0, 5, 3])
        let plusX: PhotonSetting = Self.at([3, 0, 0, 3])
        #expect(Field.turned(small, minusZ, up) == plusX, "−z + 1 wraps to +x (5 → 0)")
        #expect(Field.turned(small, plusX, down) == minusZ, "+x − 1 wraps to −z (0 → 5)")
        let short: PhotonSetting = Self.at([3, 0, 0])
        #expect(Field.turned(small, short, up) == nil, "a short setting")
        let odd: PhotonSetting = Self.at([3, 0, Int.max, 3])
        #expect(Field.turned(small, odd, up)?.directions[2] != nil, "an unchecked direction never traps")
        var walk: PhotonSetting = start
        #expect(F.fxWitness.count == 5)
        for turn in F.fxWitness {
            guard let next = Field.turned(small, walk, turn) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            walk = next
        }
        #expect(walk == F.fxSolution, "the 5-step witness reaches the solution")
        #expect(Field.judge(small, walk) == .solved)
    }

    // MARK: Hashes

    /// The readout text of the fixture's start, from the independent model.
    static let startText: String = "orchard 4,3,2\n"
        + "beams 0:4>emitterh3;1:2>f0h7\n"
        + "fruits 0:h8b[7];1:h8d[]\n"
        + "prisms 0:d3s3;1:d0s5;2:d0s2;3:d3s1#\n"
        + "judgement unripe:1:0:0\n"

    /// The readout text of the fixture's solution, from the independent model.
    static let solutionText: String = "orchard 4,3,2\n"
        + "beams 0:4>f0h8;1:3>f1h8\n"
        + "fruits 0:h8r[8];1:h8r[8]\n"
        + "prisms 0:d1s3;1:d2s5;2:d5s2;3:d3s1#\n"
        + "judgement solved\n"

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.plainReadoutText(small, small.startSetting) == Self.startText)
        #expect(Self.plainReadoutText(small, F.fxSolution) == Self.solutionText)
        let start: String = Field.readoutHash(small, small.startSetting)
        let solution: String = Field.readoutHash(small, F.fxSolution)
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the independent start text")
        #expect(solution == StableHash.sha256Hex(Array(Self.solutionText.utf8)), "the hash of the solution text")
        #expect(start.count == 64 && solution.count == 64 && start != solution)
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.startSetting)
            #expect(Field.readoutHash(level, level.startSetting) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let twin: Level = try F.cxTwin()
        let twinText: String = Self.plainReadoutText(twin, twin.startSetting)
        #expect(twinText.hasSuffix("\njudgement unripe::0:\n"), "the readout hash uses the physical judgement")
        #expect(Field.readoutHash(twin, twin.startSetting) == StableHash.sha256Hex(Array(twinText.utf8)))
        F.checkPin("readout r03-g17-fx-small start", start, Self.pinnedStartReadout)
        F.checkPin("readout r03-g17-fx-small solution", solution, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, settings: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.settings == 216, "216 reachable settings")
        let text: String = walk?.text ?? ""
        let firstLines: String = "3,0,0,3 unripe:1:0:0\n" + "4,0,0,3 unripe:1:0:0\n" + "2,0,0,3 unripe:1:0:0\n"
        #expect(text.hasPrefix(firstLines), "the first three lines")
        #expect(text.contains("1,2,5,3 solved\n"), "the solution is reached")
        let digest: String? = Field.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Field.judgementDigest(small) == digest, "repeatable")
        F.checkPin("digest r03-g17-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let cube: Level = try F.cube()
        let cubeWalk: (text: String, settings: Int)? = Self.plainDigestText(cube, limit: 4_096)
        #expect(cubeWalk?.settings == 1_296, "1,296 reachable settings")
        let cubeText: String = cubeWalk?.text ?? ""
        #expect(cubeText.hasPrefix("1,3,5,2,5,5,0,5 impossible\n"), "the digest carries the certified verdict")
        let cubeDigest: String? = Field.judgementDigest(cube)
        #expect(cubeDigest == StableHash.sha256Hex(Array(cubeText.utf8)), "the cube's digest hashes its text")
        F.checkPin("digest r03-g17-cube", cubeDigest ?? "nil", Self.pinnedCubeDigest)
        let reachable: [Int] = [216, 6, 6, 6, 6, 36, 36, 216, 1_296, 6]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count where index != 0 && index != 8 {
            let level: Level = levels[index]
            let plain: (text: String, settings: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.settings == reachable[index], "\(level.id) reachable settings")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Field.judgementDigest(level) == expected, "\(level.id) digest")
        }
    }

    // MARK: Descriptions

    /// The expected descriptions of the fixture's fruit 0 at the start and at the solution.
    static let describedBruise: String = "fruit 0 at (2, 1, 1): target hue 8 (square, three marks), bruised, "
        + "arriving hue 7 (square, two marks)"
    static let describedRipe: String = "fruit 0 at (2, 1, 1): target hue 8 (square, three marks), ripe, "
        + "arriving hue 8 (square, three marks)"
    static let describedBack: String = "beam 0 from emitter 0 at (0, 0, 0): lost at an emitter after 4 cells, "
        + "final hue 3 (triangle, one mark)"
    static let describedArrival: String = "beam 1 from emitter 1 at (1, 2, 1): arrives at fruit 0 after 2 cells, "
        + "final hue 7 (square, two marks)"

    @Test func descriptionsNameEveryFruitPrismAndBeam() throws {
        let small: Level = try F.fxSmall()
        let start: PhotonSetting = small.startSetting
        #expect(Field.describe(small, start, fruit: 0) == Self.describedBruise)
        #expect(Field.describe(small, start, fruit: 1)
                == "fruit 1 at (0, 1, 0): target hue 8 (square, three marks), dark, no light arrives")
        #expect(Field.describe(small, F.fxSolution, fruit: 0) == Self.describedRipe)
        #expect(Field.describe(small, start, fruit: 2) == "" && Field.describe(small, start, fruit: -1) == "")
        #expect(Field.describe(small, start, prism: 0) == "prism 0 at (2, 0, 0): pointing -x, shift 3, turnable")
        #expect(Field.describe(small, start, prism: 3) == "prism 3 at (1, 1, 0): pointing -x, shift 1, pinned")
        #expect(Field.describe(small, F.fxSolution, prism: 1) == "prism 1 at (2, 1, 0): pointing +z, shift 5, turnable")
        #expect(Field.describe(small, start, prism: 4) == "" && Field.describe(small, start, prism: -1) == "")
        #expect(Field.describe(small, start, beam: 0) == Self.describedBack)
        #expect(Field.describe(small, start, beam: 1) == Self.describedArrival)
        #expect(Field.describe(small, start, beam: 2) == "" && Field.describe(small, start, beam: -1) == "")
        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta"]
        for level in try F.fixtures() {
            let setting: PhotonSetting = level.startSetting
            var texts: [String] = []
            for fruit in 0..<level.fruitCells.count {
                let text: String = Field.describe(level, setting, fruit: fruit)
                #expect(text.hasPrefix("fruit \(fruit) at ") && text.contains("target hue "), "\(level.id) \(fruit)")
                #expect(text.contains(" ("), "\(level.id) fruit \(fruit) names its glyph")
                texts.append(text)
            }
            for prism in 0..<level.prismCells.count {
                let text: String = Field.describe(level, setting, prism: prism)
                #expect(text.hasPrefix("prism \(prism) at ") && text.contains("pointing "), "\(level.id) \(prism)")
                texts.append(text)
            }
            for beam in 0..<level.emitterCells.count {
                let text: String = Field.describe(level, setting, beam: beam)
                #expect(text.hasPrefix("beam \(beam) from emitter \(beam)") && text.contains("final hue "))
                texts.append(text)
            }
            for text in texts {
                for colour in colours { #expect(!text.contains(colour), "\(level.id): no colour word") }
            }
        }
    }

    // MARK: Malformed settings (T-R03G1701-024)

    /// A setting of the wrong length or with directions outside 0 … 5 is read as the normalized setting (missing
    /// entries take the start direction, extra entries are dropped, directions wrap modulo 6), and an emitter index
    /// outside the level gives an empty `out` beam; nothing traps.
    @Test func malformedSettingsReadAsTheirNormalizedSetting() throws {
        let small: Level = try F.fxSmall()
        let cases: [([Int], [Int])] = [([3, 0], [3, 0, 0, 3]), ([], [3, 0, 0, 3]),
                                       ([1, 2, 5, 3, 9, 9], [1, 2, 5, 3]), ([-1, 6, 13, 3], [5, 0, 1, 3])]
        for (raw, normal) in cases {
            let odd: PhotonSetting = PhotonSetting(directions: raw)
            let even: PhotonSetting = PhotonSetting(directions: normal)
            #expect(Field.readout(small, odd) == Field.readout(small, even), "readout of \(raw)")
            #expect(Field.judge(small, odd) == Field.judge(small, even), "judgement of \(raw)")
            for emitter in 0..<2 {
                #expect(Field.trace(small, odd, emitter: emitter) == Field.trace(small, even, emitter: emitter))
            }
        }
        #expect(Field.judge(small, PhotonSetting(directions: [1, 2, 5, 3, 9, 9])) == .solved)
        for emitter in [-1, 4] {
            let beam: BeamReadout = Field.trace(small, small.startSetting, emitter: emitter)
            #expect(beam.path.isEmpty, "emitter \(emitter): no cells")
            #expect(beam.end == .out, "emitter \(emitter): out")
        }
    }
}
