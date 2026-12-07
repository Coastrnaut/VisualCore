// PhasePrismCrystalTests — feature R03-G08-01 T-R03G0801-008 (FR-R03G0801-004 … 007, 010, 011; SC-R03G0801-002 … 004;
// spec decisions 1 … 8; research P4; plan §Prefix soundness). The seen phase for every arm, harmonic and dial; every
// readout of every setting of three levels against `QuarterTurnOptics.propagate` and an independent evaluation, with
// every layer summing to 4^layer; fourteen named boards and every setting of five small levels judged equal to the
// independent evaluation; the prefix form against brute force over every completion of every partial assignment
// (soundness, per-packet agreement and exactness); the variable order, domains, full settings and dial steps; and the
// pinned readout hash and judgement digest with the digest's 4,096-board limit.
//
// Independence: the evaluation in this file never calls `PhasePrismCrystal` or `QuarterTurnOptics`. Amplitudes are
// (re, im) integer numerator pairs over 2^layer: every lane is doubled, and a chamber seen at phase 0 keeps (2a, 2b),
// at phase 2 swaps to (2b, 2a), at phase 1 gives ((1 + i)a + (1 − i)b, (1 − i)a + (1 + i)b) and at phase 3 the same
// with i and −i exchanged, each product written out in components; intensities are re² + im² over 4^layer. The seen
// phase is (harmonic · arm + dial) mod 4. Variables, settings, dial steps and the digest walk are re-derived here.
//
// Boards (worked out before the run with an independent exact model, 2026-12-06):
// - r03-g08-fx-small: start beadDim(0, 3, 2, 16/64); phases (0, 1, 3) with B at 1 solved (the only one of 192);
//   (0, 2, 3) with B at 2 beadDim(0, 3, 2, 32/64) (counterexample 2); (2, 1, 3) with B at 1 beadDim(0, 3, 2, 0/64);
//   (0, 1, 1) with B at 1 the second packet fails, beadDim(1, 3, 0, 0/64).
// - r03-g08-cx-recombine: start trapLit(0, 0, 2/4) with the bead full; (1, 0) beadDim(0, 2, 1, 8/16) (beads before
//   traps); (2, 0) solved, the only one of 16.
// - r03-g08-cx-one-harmonic: every setting `impossible`; physically the start is beadDim(0, 1, 0, 2/4) and none of 4
//   solves. r03-g08-cx-tuned: phase 3 with B at 3 solves, the only one of 16.
// - pp-deep at (0, 0, 1, 3, 0, 0, 1, 2): both beads full, trap 0 lit at 512/1,024. pp-wide start beadDim(0, 5, 0,
//   0/1,024) after its first bead is full. pp-still solved at its only setting.
// - Prefix violations (prefix, packet) over every partial assignment: fx-small 360 of 256 prefixes, cx-one-harmonic 6
//   of 5, cx-recombine 15 of 21, cx-tuned 24 of 21.
// - Digest: fx-small reaches 192 boards; cx-recombine 16; pp-big (7 adjustable chambers) 16,384 and pp-deep 65,536
//   (nil).
//
// Pinning rule (tasks.md T-R03G0801-008): a pinned value "RECORD" prints the computed hash and records an issue; the
// lead pins the value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismCrystalTests {
    typealias Level = PhasePrismLevel
    typealias Crystal = PhasePrismCrystal
    typealias Fixtures = PhasePrismLevelTests
    typealias E = PhasePrismError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g08-fx-small solution (phases 0, 1, 3; harmonics 1, 1). "RECORD" until the
    /// lead pins the value printed by two agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedSolutionReadout: String =
        "0adf4b8301234a3cea63784ef4dfa9995e3e071fc984ec4d1b50212501603957"
    /// The pinned judgement digest of r03-g08-fx-small (192 boards). "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedSmallDigest: String =
        "884f981c2f5e707c50372d75bdeb0dc96ff1e5996509ab103a1e34dcbf04a5e5"

    // MARK: Independent evaluation

    /// (harmonic · arm + dial) mod 4 with a non-negative remainder.
    static func plainSeen(_ harmonic: Int, _ arm: Int, _ dial: Int) -> Int {
        ((harmonic * arm + dial) % 4 + 4) % 4
    }

    /// The intensity numerators of packet `packet` at `phases` and `harmonics`: element k − 1 holds layer k's lanes
    /// over 4^k.
    static func plainLight(_ level: Level, _ phases: [Int], _ harmonics: [Int], packet: Int) -> [[Int]] {
        var re: [Int] = Array(repeating: 0, count: level.lanes)
        var im: [Int] = Array(repeating: 0, count: level.lanes)
        re[level.packets[packet].source] = 1
        var result: [[Int]] = []
        for layer in 1...level.layers {
            var nextRe: [Int] = []
            var nextIm: [Int] = []
            for lane in 0..<level.lanes {
                nextRe.append(2 * re[lane])
                nextIm.append(2 * im[lane])
            }
            for index in 0..<level.chambers.count where level.chambers[index].layer == layer {
                let a: Int = level.chambers[index].lane
                let b: Int = a + 1
                let seen: Int = plainSeen(harmonics[packet], level.chambers[index].arm, phases[index])
                let ar: Int = re[a]
                let ai: Int = im[a]
                let br: Int = re[b]
                let bi: Int = im[b]
                if seen == 0 {
                    nextRe[a] = 2 * ar
                    nextIm[a] = 2 * ai
                    nextRe[b] = 2 * br
                    nextIm[b] = 2 * bi
                } else if seen == 2 {
                    nextRe[a] = 2 * br
                    nextIm[a] = 2 * bi
                    nextRe[b] = 2 * ar
                    nextIm[b] = 2 * ai
                } else if seen == 1 {
                    nextRe[a] = (ar - ai) + (br + bi)
                    nextIm[a] = (ar + ai) + (bi - br)
                    nextRe[b] = (ar + ai) + (br - bi)
                    nextIm[b] = (ai - ar) + (br + bi)
                } else {
                    nextRe[a] = (ar + ai) + (br - bi)
                    nextIm[a] = (ai - ar) + (br + bi)
                    nextRe[b] = (ar - ai) + (br + bi)
                    nextIm[b] = (ar + ai) + (bi - br)
                }
            }
            re = nextRe
            im = nextIm
            var row: [Int] = []
            for lane in 0..<level.lanes { row.append(re[lane] * re[lane] + im[lane] * im[lane]) }
            result.append(row)
        }
        return result
    }

    /// 4^layer.
    static func power4(_ layer: Int) -> Int {
        var value: Int = 1
        for _ in 0..<layer { value *= 4 }
        return value
    }

    /// The canonical text of packet `packet`'s first failure (beads in order, then traps in order), or nil.
    static func plainFailure(_ level: Level, _ phases: [Int], _ harmonics: [Int], packet: Int) -> String? {
        let light: [[Int]] = plainLight(level, phases, harmonics, packet: packet)
        for bead in level.packets[packet].beads {
            let value: Int = light[bead.layer - 1][bead.lane]
            if value != power4(bead.layer) {
                return "beadDim:\(packet),\(bead.layer),\(bead.lane),\(value)/\(power4(bead.layer))"
            }
        }
        for index in 0..<level.traps.count {
            let trap: PrismFacet = level.traps[index]
            let value: Int = light[trap.layer - 1][trap.lane]
            if value != 0 { return "trapLit:\(index),\(packet),\(value)/\(power4(trap.layer))" }
        }
        return nil
    }

    /// The independent physical verdict text (the flag ignored).
    static func plainPhysical(_ level: Level, _ phases: [Int], _ harmonics: [Int]) -> String {
        for packet in 0..<level.packets.count {
            if let failure = plainFailure(level, phases, harmonics, packet: packet) { return failure }
        }
        return "solved"
    }

    /// The independent verdict text: "impossible" on a certified level, else the physical verdict.
    static func plainJudge(_ level: Level, _ phases: [Int], _ harmonics: [Int]) -> String {
        level.certifiedImpossible ? "impossible" : plainPhysical(level, phases, harmonics)
    }

    /// One independent search variable: a packet's harmonic (`harmonic` true) or a chamber's phase, by index.
    struct PlainVariable: Equatable {
        let harmonic: Bool
        let index: Int
    }

    /// Adjustable harmonics in packet order, then adjustable chambers layer by layer, lane by lane.
    static func plainVariables(_ level: Level) -> [PlainVariable] {
        var result: [PlainVariable] = []
        for index in 0..<level.packets.count where level.packets[index].allowed.count > 1 {
            result.append(PlainVariable(harmonic: true, index: index))
        }
        for layer in 1...level.layers {
            for lane in 0..<level.lanes {
                for index in 0..<level.chambers.count {
                    let item: PrismChamber = level.chambers[index]
                    if item.adjustable && item.layer == layer && item.lane == lane {
                        result.append(PlainVariable(harmonic: false, index: index))
                    }
                }
            }
        }
        return result
    }

    /// The values of an independent variable.
    static func plainDomain(_ level: Level, _ variable: PlainVariable) -> [Int] {
        variable.harmonic ? level.packets[variable.index].allowed : [0, 1, 2, 3]
    }

    /// The start phases and harmonics with the first `values.count` variables set to their domain entries.
    static func plainAssign(_ level: Level, _ values: [Int]) -> (phases: [Int], harmonics: [Int]) {
        var phases: [Int] = []
        for item in level.chambers { phases.append(item.phase) }
        var harmonics: [Int] = []
        for item in level.packets { harmonics.append(item.harmonic) }
        let list: [PlainVariable] = plainVariables(level)
        for position in 0..<values.count {
            let value: Int = plainDomain(level, list[position])[values[position]]
            if list[position].harmonic { harmonics[list[position].index] = value } else {
                phases[list[position].index] = value
            }
        }
        return (phases, harmonics)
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

    /// The setting of `phases` and `harmonics`.
    static func board(_ phases: [Int], _ harmonics: [Int]) -> PrismSetting {
        PrismSetting(phases: phases, harmonics: harmonics)
    }

    /// pp-big: 2 lanes, 7 layers, an adjustable arm-0 chamber on lanes 0–1 in every layer; one fixed packet from 0
    /// with bead (7, 1); no traps. 4⁷ = 16,384 settings, every one reachable.
    static func big() throws(E) -> Level {
        var chambers: [PrismChamber] = []
        for layer in 1...7 { chambers.append(PrismChamber(lane: 0, layer: layer, arm: 0, phase: 0, adjustable: true)) }
        return try Level(id: "pp-big", lanes: 2, layers: 7, chambers: chambers,
                         packets: [Fixtures.packet(0, 1, [1], [[7, 1]])], traps: [], budget: 10)
    }

    // MARK: Seen phase

    @Test func seenPhaseIsHarmonicTimesArmPlusDial() throws {
        var checked: Int = 0
        for arm in 0...3 {
            let level: Level = try Level(id: "pp-arm", lanes: 2, layers: 1,
                                         chambers: [PrismChamber(lane: 0, layer: 1, arm: arm, phase: 0,
                                                                 adjustable: true)],
                                         packets: [Fixtures.packet(0, 1, [1, 2, 3, 4], [[1, 0]])], traps: [],
                                         budget: 6)
            for harmonic in 1...4 {
                for phase in 0...3 {
                    let seen: Int = Crystal.seenPhase(level, Self.board([phase], [harmonic]), chamber: 0, packet: 0)
                    #expect(seen == (harmonic * arm + phase) % 4, "arm \(arm) harmonic \(harmonic) phase \(phase)")
                    checked += 1
                    if harmonic < 4 {
                        let next: Int = Crystal.seenPhase(level, Self.board([phase], [harmonic + 1]), chamber: 0,
                                                          packet: 0)
                        #expect((next - seen + 4) % 4 == arm % 4, "one harmonic step turns the seen phase by the arm")
                    }
                }
            }
            #expect(Crystal.seenPhase(level, Self.board([-1], [1]), chamber: 0, packet: 0) == (arm + 3) % 4,
                    "a negative dial reads mod 4")
            #expect(Crystal.seenPhase(level, Self.board([2], [1]), chamber: 1, packet: 0) == 0, "no chamber 1")
            #expect(Crystal.seenPhase(level, Self.board([2], [1]), chamber: 0, packet: 1) == 0, "no packet 1")
        }
        #expect(checked == 64, "4 arms · 4 harmonics · 4 phases")
        let small: Level = try Fixtures.fxSmall()
        let start: PrismSetting = small.startSetting
        #expect(Crystal.seenPhase(small, start, chamber: 0, packet: 0) == 1, "A sees c0 at 1 · 2 + 3 = 5 ≡ 1")
        #expect(Crystal.seenPhase(small, start, chamber: 0, packet: 1) == 3, "B sees c0 at 2 · 2 + 3 = 7 ≡ 3")
        #expect(Crystal.seenPhase(small, Self.board([0, 1, 3], [1, 1]), chamber: 2, packet: 1) == 2, "6 ≡ 2")
    }

    // MARK: Readout

    @Test func readoutEqualsOpticsAndTheIndependentEvaluation() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxRecombine(), try Fixtures.four()]
        var compared: Int = 0
        for level in levels {
            for values in Self.vectors(Self.sizes(level)) {
                let assigned: (phases: [Int], harmonics: [Int]) = Self.plainAssign(level, values)
                let setting: PrismSetting = Self.board(assigned.phases, assigned.harmonics)
                for packet in 0..<level.packets.count {
                    let light: OpticsReadout = Crystal.readout(level, setting, packet: packet)
                    let plain: [[Int]] = Self.plainLight(level, assigned.phases, assigned.harmonics, packet: packet)
                    #expect(light.lanes == level.lanes && light.layers == level.layers)
                    var layers: [[Coupling]] = []
                    for layer in 1...level.layers {
                        var couplers: [Coupling] = []
                        for index in 0..<level.chambers.count where level.chambers[index].layer == layer {
                            let seen: Int = Crystal.seenPhase(level, setting, chamber: index, packet: packet)
                            couplers.append(Coupling(lane: level.chambers[index].lane, phase: seen))
                        }
                        layers.append(couplers)
                    }
                    let optics: OpticsReadout? = QuarterTurnOptics.propagate(
                        lanes: level.lanes, source: level.packets[packet].source, layers: layers)
                    #expect(optics == light, "\(level.id) \(setting.canonicalLine) packet \(packet) optics")
                    for layer in 1...level.layers {
                        var sum: Int = 0
                        for lane in 0..<level.lanes {
                            let value: Int = light.numerator(layer: layer, lane: lane)
                            #expect(value == plain[layer - 1][lane], "\(level.id) layer \(layer) lane \(lane)")
                            sum += value
                        }
                        #expect(sum == Self.power4(layer), "a packet's layer sums to 4^layer")
                        #expect(light.denominator(layer: layer) == Self.power4(layer))
                    }
                    compared += 1
                }
            }
        }
        #expect(compared == 192 * 2 + 16 + 768 * 2, "every packet of every setting of three levels")
        let small: Level = try Fixtures.fxSmall()
        let start: OpticsReadout = Crystal.readout(small, small.startSetting, packet: 0)
        #expect(start.numerators == [[2, 2, 0], [8, 4, 4], [16, 32, 16]], "A splits in c0 and reaches (3, 2) at 16/64")
        let recombine: OpticsReadout = Crystal.readout(try Fixtures.cxRecombine(), Self.board([1, 1], [1]), packet: 0)
        #expect(recombine.numerators == [[2, 2], [0, 16]], "two quarter turns: 1/2 on both lanes, then whole")
    }

    // MARK: Judgements

    /// One named board: a label, its level, the setting and the expected verdict text.
    struct NamedBoard {
        let label: String
        let level: Level
        let setting: PrismSetting
        let expected: String
    }

    /// The fourteen named boards of the file header.
    static func namedBoards() throws -> [NamedBoard] {
        let small: Level = try Fixtures.fxSmall()
        let recombine: Level = try Fixtures.cxRecombine()
        var boards: [NamedBoard] = []
        boards.append(NamedBoard(label: "fx-small start, a bead at 1/4", level: small, setting: small.startSetting,
                                 expected: "beadDim:0,3,2,16/64"))
        boards.append(NamedBoard(label: "fx-small solution", level: small, setting: board([0, 1, 3], [1, 1]),
                                 expected: "solved"))
        boards.append(NamedBoard(label: "counterexample 2, a bead at 1/2", level: small,
                                 setting: board([0, 2, 3], [1, 2]), expected: "beadDim:0,3,2,32/64"))
        boards.append(NamedBoard(label: "a bead at 0", level: small, setting: board([2, 1, 3], [1, 1]),
                                 expected: "beadDim:0,3,2,0/64"))
        boards.append(NamedBoard(label: "the second packet fails", level: small, setting: board([0, 1, 1], [1, 1]),
                                 expected: "beadDim:1,3,0,0/64"))
        boards.append(NamedBoard(label: "counterexample 3, a whole arrival lit the trap", level: recombine,
                                 setting: recombine.startSetting, expected: "trapLit:0,0,2/4"))
        boards.append(NamedBoard(label: "beads before traps", level: recombine, setting: board([1, 0], [1]),
                                 expected: "beadDim:0,2,1,8/16"))
        boards.append(NamedBoard(label: "counterexample 3 solved", level: recombine, setting: board([2, 0], [1]),
                                 expected: "solved"))
        let one: Level = try Fixtures.cxOneHarmonic()
        boards.append(NamedBoard(label: "counterexample 1 is impossible", level: one, setting: one.startSetting,
                                 expected: "impossible"))
        boards.append(NamedBoard(label: "the tuned counterexample 1 solved", level: try Fixtures.cxTuned(),
                                 setting: board([3], [1, 3]), expected: "solved"))
        let still: Level = try Fixtures.still()
        boards.append(NamedBoard(label: "fixed chambers only, solved", level: still, setting: still.startSetting,
                                 expected: "solved"))
        boards.append(NamedBoard(label: "pp-deep, beads full, trap at 1/2", level: try Fixtures.deep(),
                                 setting: board([0, 0, 1, 3, 0, 0, 1, 2], [3]), expected: "trapLit:0,0,512/1024"))
        let wide: Level = try Fixtures.wide()
        boards.append(NamedBoard(label: "pp-wide, the second bead dark", level: wide, setting: wide.startSetting,
                                 expected: "beadDim:0,5,0,0/1024"))
        let four: Level = try Fixtures.four()
        boards.append(NamedBoard(label: "pp-four start", level: four, setting: four.startSetting,
                                 expected: "beadDim:0,4,3,64/256"))
        return boards
    }

    @Test func namedBoardsMatchTheIndependentEvaluation() throws {
        let boards: [NamedBoard] = try Self.namedBoards()
        #expect(boards.count >= 8)
        for named in boards {
            let judgement: PrismJudgement = Crystal.judge(named.level, named.setting)
            #expect(judgement.canonicalText == named.expected, "\(named.label): \(judgement.canonicalText)")
            let plain: String = Self.plainJudge(named.level, named.setting.phases, named.setting.harmonics)
            #expect(plain == named.expected, "\(named.label): independent \(plain)")
            let physical: String = Self.plainPhysical(named.level, named.setting.phases, named.setting.harmonics)
            #expect(Crystal.physicalJudge(named.level, named.setting).canonicalText == physical, "\(named.label)")
        }
        let small: Level = try Fixtures.fxSmall()
        #expect(Crystal.judge(small, small.startSetting)
                == .beadDim(packet: 0, layer: 3, lane: 2, numerator: 16, denominator: 64))
        #expect(Crystal.judge(small, Self.board([0, 2, 3], [1, 2]))
                == .beadDim(packet: 0, layer: 3, lane: 2, numerator: 32, denominator: 64))
        let recombine: Level = try Fixtures.cxRecombine()
        #expect(Crystal.judge(recombine, recombine.startSetting)
                == .trapLit(trap: 0, packet: 0, numerator: 2, denominator: 4))
        let one: Level = try Fixtures.cxOneHarmonic()
        #expect(Crystal.judge(one, one.startSetting) == .impossible)
        #expect(Crystal.physicalJudge(one, one.startSetting)
                == .beadDim(packet: 0, layer: 1, lane: 0, numerator: 2, denominator: 4), "the flag is ignored")
        #expect(PrismJudgement.solved.canonicalText == "solved")
        #expect(PrismJudgement.impossible.canonicalText == "impossible")
    }

    @Test func fixtureStartsMatchTheIndependentEvaluation() throws {
        let starts: [String] = [
            "beadDim:0,3,2,16/64", "impossible", "beadDim:0,3,2,32/64", "trapLit:0,0,2/4", "beadDim:0,1,0,2/4",
            "beadDim:0,5,0,0/1024", "beadDim:0,4,3,64/256", "beadDim:0,3,4,32/64", "solved", "beadDim:0,4,1,80/256",
        ]
        let levels: [Level] = try Fixtures.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let start: PrismSetting = level.startSetting
            #expect(Crystal.judge(level, start).canonicalText == starts[index], "\(level.id) start")
            #expect(Self.plainJudge(level, start.phases, start.harmonics) == starts[index], "\(level.id) independent")
        }
    }

    @Test func everySettingOfFiveSmallLevelsMatches() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxOneHarmonic(), try Fixtures.cxHalfBead(),
                               try Fixtures.cxRecombine(), try Fixtures.cxTuned()]
        let solutions: [[String]] = [["p=0,1,3;h=1,1"], [], ["p=0,1,3;h=1,1"], ["p=2,0;h=1"], ["p=3;h=1,3"]]
        let totals: [Int] = [192, 4, 192, 16, 16]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            var solved: [String] = []
            var total: Int = 0
            for values in Self.vectors(Self.sizes(level)) {
                let assigned: (phases: [Int], harmonics: [Int]) = Self.plainAssign(level, values)
                let setting: PrismSetting = Self.board(assigned.phases, assigned.harmonics)
                #expect(Crystal.setting(level, values: values) == setting, "\(level.id) setting of \(values)")
                let judgement: PrismJudgement = Crystal.judge(level, setting)
                #expect(judgement.canonicalText == Self.plainJudge(level, assigned.phases, assigned.harmonics),
                        "\(level.id) \(setting.canonicalLine)")
                let physical: String = Self.plainPhysical(level, assigned.phases, assigned.harmonics)
                #expect(Crystal.physicalJudge(level, setting).canonicalText == physical)
                if physical == "solved" { solved.append(setting.canonicalLine) }
                if level.certifiedImpossible { #expect(judgement == .impossible, "\(level.id) is certified") }
                total += 1
            }
            #expect(total == totals[position] && total == level.settingCount, "\(level.id) settings")
            #expect(solved == solutions[position], "\(level.id) solutions \(solved)")
        }
    }

    // MARK: Variables, domains, settings and steps

    @Test func variablesListHarmonicsThenChambersByLayerThenLane() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Crystal.variables(small) == [.harmonic(packet: 1), .chamber(0), .chamber(1), .chamber(2)])
        let wide: Level = try Fixtures.wide()
        let expected: [PrismVariable] = [
            .harmonic(packet: 0), .harmonic(packet: 1), .chamber(0), .chamber(2), .chamber(3), .chamber(6), .chamber(8),
            .chamber(11), .chamber(13),
        ]
        #expect(Crystal.variables(wide) == expected, "fixed chambers and the one-harmonic packet are not variables")
        let reversed: Level = try Level(id: "pp-reversed", lanes: 4, layers: 2,
                                        chambers: [Fixtures.chamber(2, 2, 0, 0), Fixtures.chamber(0, 2, 1, 0),
                                                   Fixtures.chamber(2, 1, 2, 0), Fixtures.chamber(0, 1, 3, 0)],
                                        packets: [Fixtures.packet(0, 1, [1], [[2, 0]])], traps: [], budget: 6)
        #expect(Crystal.variables(reversed) == [.chamber(3), .chamber(2), .chamber(1), .chamber(0)], "sorted")
        #expect(Crystal.variables(try Fixtures.still()).isEmpty, "nothing turns")
        let levels: [Level] = try Fixtures.fixtures() + [reversed]
        for level in levels {
            var plain: [PrismVariable] = []
            for variable in Self.plainVariables(level) {
                plain.append(variable.harmonic ? .harmonic(packet: variable.index) : .chamber(variable.index))
            }
            #expect(Crystal.variables(level) == plain, "\(level.id) variable order")
        }
        #expect(Crystal.domain(small, .harmonic(packet: 1)) == [1, 2, 3])
        #expect(Crystal.domain(small, .harmonic(packet: 0)) == [1])
        #expect(Crystal.domain(small, .chamber(2)) == [0, 1, 2, 3])
        #expect(Crystal.domain(small, .chamber(3)).isEmpty && Crystal.domain(small, .harmonic(packet: 2)).isEmpty)
        #expect(Crystal.domain(small, .chamber(-1)).isEmpty && Crystal.domain(small, .harmonic(packet: -1)).isEmpty)
    }

    @Test func settingFromValuesNeedsOneValidIndexPerVariable() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Crystal.setting(small, values: [0, 0, 1, 3]) == Self.board([0, 1, 3], [1, 1]), "the solution")
        #expect(Crystal.setting(small, values: [1, 3, 2, 3]) == small.startSetting, "the start")
        #expect(Crystal.setting(small, values: [0, 0, 1]) == nil, "too few values")
        #expect(Crystal.setting(small, values: [0, 0, 1, 3, 0]) == nil, "too many values")
        #expect(Crystal.setting(small, values: [3, 0, 1, 3]) == nil, "a harmonic index past the allowed list")
        #expect(Crystal.setting(small, values: [0, 4, 1, 3]) == nil, "a phase index past 3")
        #expect(Crystal.setting(small, values: [0, -1, 1, 3]) == nil, "a negative index")
        let still: Level = try Fixtures.still()
        #expect(Crystal.setting(still, values: []) == still.startSetting, "no variable, the start")
    }

    @Test func steppedWrapsAndRefuses() throws {
        let small: Level = try Fixtures.fxSmall()
        let start: PrismSetting = small.startSetting
        #expect(Crystal.stepped(small, start, variable: .chamber(0), direction: 1) == Self.board([0, 2, 3], [1, 2]),
                "3 + 1 wraps to 0")
        #expect(Crystal.stepped(small, start, variable: .chamber(1), direction: -1) == Self.board([3, 1, 3], [1, 2]))
        #expect(Crystal.stepped(small, Self.board([0, 2, 3], [1, 2]), variable: .chamber(0), direction: -1) == start,
                "0 − 1 wraps to 3")
        #expect(Crystal.stepped(small, start, variable: .harmonic(packet: 1), direction: 1)
                == Self.board([3, 2, 3], [1, 3]))
        #expect(Crystal.stepped(small, Self.board([3, 2, 3], [1, 3]), variable: .harmonic(packet: 1), direction: 1)
                == Self.board([3, 2, 3], [1, 1]), "the last allowed harmonic wraps to the first")
        #expect(Crystal.stepped(small, Self.board([3, 2, 3], [1, 1]), variable: .harmonic(packet: 1), direction: -1)
                == Self.board([3, 2, 3], [1, 3]), "the first wraps back to the last")
        let gapped: Level = try Fixtures.four()
        #expect(Crystal.stepped(gapped, gapped.startSetting, variable: .harmonic(packet: 0), direction: 1)?.harmonics
                == [4, 1], "2 steps to 4 over the allowed list 1, 2, 4")
        #expect(Crystal.stepped(small, start, variable: .harmonic(packet: 0), direction: 1) == nil, "one harmonic")
        let wide: Level = try Fixtures.wide()
        #expect(Crystal.stepped(wide, wide.startSetting, variable: .chamber(1), direction: 1) == nil, "a fixed chamber")
        #expect(Crystal.stepped(small, start, variable: .chamber(0), direction: 0) == nil, "direction 0")
        #expect(Crystal.stepped(small, start, variable: .chamber(0), direction: 2) == nil, "direction 2")
        #expect(Crystal.stepped(small, start, variable: .chamber(3), direction: 1) == nil, "no chamber 3")
        #expect(Crystal.stepped(small, start, variable: .chamber(-1), direction: 1) == nil, "no chamber −1")
        #expect(Crystal.stepped(small, start, variable: .harmonic(packet: 2), direction: 1) == nil, "no packet 2")
        #expect(Crystal.stepped(small, Self.board([3, 2], [1, 2]), variable: .chamber(0), direction: 1) == nil,
                "a short setting")
        #expect(Crystal.stepped(small, Self.board([3, 2, 3], [1, 4]), variable: .harmonic(packet: 1), direction: 1)
                == nil, "a harmonic off its list")
        for chamberIndex in 0..<3 {
            for direction in [1, -1] {
                let next: PrismSetting? = Crystal.stepped(small, start, variable: .chamber(chamberIndex),
                                                          direction: direction)
                let moved: Int = next?.phases[chamberIndex] ?? -9
                #expect(RingTurns.distance(from: start.phases[chamberIndex], to: moved, count: 4) == 1,
                        "one quarter turn")
                #expect(next?.harmonics == start.harmonics, "a phase step keeps every harmonic")
            }
        }
    }

    // MARK: Prefix form

    @Test func prefixFormIsSoundAgreesAndIsExact() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxOneHarmonic(), try Fixtures.cxRecombine(),
                               try Fixtures.cxTuned()]
        let expectedViolations: [Int] = [360, 6, 15, 24]
        let expectedPrefixes: [Int] = [256, 5, 21, 21]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let domainSizes: [Int] = Self.sizes(level)
            var violations: Int = 0
            var prefixes: Int = 0
            for length in 0...domainSizes.count {
                let head: [Int] = Array(domainSizes[0..<length])
                let tail: [Int] = Array(domainSizes[length..<domainSizes.count])
                let completions: [[Int]] = Self.vectors(tail)
                for prefix in Self.vectors(head) {
                    prefixes += 1
                    var lowest: Int? = nil
                    for packet in 0..<level.packets.count {
                        let violated: Bool = Crystal.violates(level, prefix: prefix, constraint: packet)
                        if violated {
                            violations += 1
                            if lowest == nil { lowest = packet }
                            for rest in completions {
                                let full: (phases: [Int], harmonics: [Int]) = Self.plainAssign(level, prefix + rest)
                                let failure: String? = Self.plainFailure(level, full.phases, full.harmonics,
                                                                         packet: packet)
                                #expect(failure != nil, "\(level.id) \(prefix) packet \(packet): sound")
                            }
                        }
                        if length == domainSizes.count {
                            let full: (phases: [Int], harmonics: [Int]) = Self.plainAssign(level, prefix)
                            let fails: Bool = Self.plainFailure(level, full.phases, full.harmonics,
                                                                packet: packet) != nil
                            #expect(violated == fails, "\(level.id) \(prefix) packet \(packet): exact")
                        }
                    }
                    #expect(Crystal.firstViolation(level, prefix: prefix) == lowest, "\(level.id) \(prefix)")
                }
            }
            #expect(violations == expectedViolations[position], "\(level.id) violations")
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
        }
        let small: Level = try Fixtures.fxSmall()
        #expect(Crystal.firstViolation(small, prefix: []) == nil, "nothing assigned, nothing judged")
        #expect(Crystal.violates(small, prefix: [0, 0, 1, 3], constraint: 2) == false, "no packet 2")
        #expect(Crystal.violates(small, prefix: [0, 0, 1, 3], constraint: -1) == false, "no packet −1")
        #expect(Crystal.firstViolation(small, prefix: [1, 3, 2, 3]) == 0, "the start fails packet A")
        #expect(Crystal.firstViolation(small, prefix: [0, 0, 1, 3]) == nil, "the solution violates nothing")
        #expect(Crystal.firstViolation(small, prefix: [1, 3, 2, 3, 0]) == 0, "entries past the variables are ignored")
        let one: Level = try Fixtures.cxOneHarmonic()
        #expect(Crystal.firstViolation(one, prefix: [0]) == 0, "phase 0 splits packet A (the flag is ignored)")
        #expect(Crystal.firstViolation(one, prefix: [9]) == nil, "an entry outside its domain stays unassigned")
        #expect(Crystal.firstViolation(one, prefix: [2]) == 0, "phase 2: both see 3 and split")
        #expect(Crystal.firstViolation(one, prefix: [3]) == 1, "phase 3: both see 0, so A stays and B misses (1, 1)")
    }

    // MARK: Hashes

    /// The readout text of the r03-g08-fx-small solution, worked out by hand from the independent evaluation.
    static let solutionReadoutText: String = "packet 0 layer 1: 0,4,0\npacket 0 layer 2: 0,0,16\n"
        + "packet 0 layer 3: 0,0,64\npacket 1 layer 1: 0,0,4\npacket 1 layer 2: 0,16,0\npacket 1 layer 3: 64,0,0\n"

    /// The independent readout text of `setting`: one line per packet and layer.
    static func plainReadoutText(_ level: Level, _ setting: PrismSetting) -> String {
        var text: String = ""
        for packet in 0..<level.packets.count {
            let light: [[Int]] = plainLight(level, setting.phases, setting.harmonics, packet: packet)
            for layer in 1...level.layers {
                var values: [String] = []
                for value in light[layer - 1] { values.append(String(value)) }
                text += "packet \(packet) layer \(layer): " + values.joined(separator: ",") + "\n"
            }
        }
        return text
    }

    @Test func readoutHashIsPinnedAndHashesEveryPacketAndLayer() throws {
        let small: Level = try Fixtures.fxSmall()
        let solution: PrismSetting = Self.board([0, 1, 3], [1, 1])
        #expect(Self.plainReadoutText(small, solution) == Self.solutionReadoutText)
        let hash: String = Crystal.readoutHash(small, solution)
        #expect(hash == StableHash.sha256Hex(Array(Self.solutionReadoutText.utf8)), "one line per packet and layer")
        #expect(hash.count == 64)
        #expect(Crystal.readoutHash(small, small.startSetting) != hash, "another setting, another hash")
        let wide: Level = try Fixtures.wide()
        let wideText: String = Self.plainReadoutText(wide, wide.startSetting)
        #expect(Crystal.readoutHash(wide, wide.startSetting) == StableHash.sha256Hex(Array(wideText.utf8)), "24 lines")
        if Self.pinnedSolutionReadout == "RECORD" {
            print("PhasePrismCrystalTests pin readout r03-g08-fx-small solution: \(hash)")
            Issue.record("readout hash of the r03-g08-fx-small solution not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedSolutionReadout, "pinned readout hash")
        }
    }

    /// One independent dial step of an adjustable variable by `direction` (±1), wrapping.
    static func plainStep(_ level: Level, _ setting: PrismSetting, _ variable: PlainVariable,
                          _ direction: Int) -> PrismSetting {
        var result: PrismSetting = setting
        if variable.harmonic {
            let allowed: [Int] = level.packets[variable.index].allowed
            var position: Int = 0
            for index in 0..<allowed.count where allowed[index] == setting.harmonics[variable.index] {
                position = index
            }
            result.harmonics[variable.index] = allowed[(position + direction + allowed.count) % allowed.count]
        } else {
            result.phases[variable.index] = (setting.phases[variable.index] + direction + 4) % 4
        }
        return result
    }

    /// The independent breadth-first walk: the digest text of every reachable board, or nil above `limit` boards.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, boards: Int)? {
        let list: [PlainVariable] = plainVariables(level)
        var seen: Set<PrismSetting> = [level.startSetting]
        var queue: [PrismSetting] = [level.startSetting]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let current: PrismSetting = queue[head]
            head += 1
            text += current.canonicalLine + " " + plainJudge(level, current.phases, current.harmonics) + "\n"
            for variable in list {
                for direction in [1, -1] {
                    let next: PrismSetting = plainStep(level, current, variable, direction)
                    if seen.contains(next) { continue }
                    seen.insert(next)
                    if seen.count > limit { return nil }
                    queue.append(next)
                }
            }
        }
        return (text, queue.count)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableBoard() throws {
        let small: Level = try Fixtures.fxSmall()
        let walk: (text: String, boards: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.boards == 192, "192 reachable boards")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("p=3,2,3;h=1,2 beadDim:0,3,2,16/64\np=3,2,3;h=1,3 beadDim:0,3,2,16/64\n"
                               + "p=3,2,3;h=1,1 beadDim:0,3,2,16/64\n"), "the first three lines")
        #expect(text.contains("p=0,1,3;h=1,1 solved\n"), "the solution is reached")
        let digest: String? = Crystal.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Crystal.judgementDigest(small) == digest, "repeatable")
        let value: String = digest ?? "nil"
        if Self.pinnedSmallDigest == "RECORD" {
            print("PhasePrismCrystalTests pin digest r03-g08-fx-small: \(value)")
            Issue.record("judgement digest of r03-g08-fx-small not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedSmallDigest, "pinned judgement digest")
        }
        let recombine: Level = try Fixtures.cxRecombine()
        let recombineWalk: (text: String, boards: Int)? = Self.plainDigestText(recombine, limit: 4_096)
        #expect(recombineWalk?.boards == 16)
        #expect(Crystal.judgementDigest(recombine) == StableHash.sha256Hex(Array((recombineWalk?.text ?? "").utf8)))
        let one: Level = try Fixtures.cxOneHarmonic()
        let oneText: String = Self.plainDigestText(one, limit: 4_096)?.text ?? ""
        #expect(oneText.contains(" impossible\n") && !oneText.contains("beadDim"), "a certified level's lines")
        #expect(Crystal.judgementDigest(one) == StableHash.sha256Hex(Array(oneText.utf8)))
        let still: Level = try Fixtures.still()
        #expect(Crystal.judgementDigest(still) == StableHash.sha256Hex(Array("p=2,3;h=1 solved\n".utf8)), "one board")
    }

    @Test func judgementDigestIsNilAbove4096Boards() throws {
        #expect(Crystal.digestLimit == 4_096)
        let over: Level = try Self.big()
        #expect(over.settingCount == 16_384, "7 adjustable chambers: 4⁷ settings")
        #expect(Self.plainDigestText(over, limit: 4_096) == nil, "more than 4,096 boards are reachable")
        #expect(Crystal.judgementDigest(over) == nil, "no digest above the limit")
        let deep: Level = try Fixtures.deep()
        #expect(Crystal.judgementDigest(deep) == nil, "65,536 settings")
        let four: Level = try Fixtures.four()
        let walk: (text: String, boards: Int)? = Self.plainDigestText(four, limit: 4_096)
        #expect(walk?.boards == 768, "768 boards stay under the limit")
        #expect(Crystal.judgementDigest(four) == StableHash.sha256Hex(Array((walk?.text ?? "").utf8)))
    }

    /// T-R03G0801-022: `dialSteps` from the start equals the breadth-first move count of the puzzle to every board
    /// reachable on fx-small (192 boards), and refuses settings of another shape, a changed fixed chamber and a
    /// harmonic outside its list.
    @Test func dialStepsEqualTheBreadthFirstMoveCount() throws {
        let small: Level = try Fixtures.fxSmall()
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: small)
        let start: PrismSetting = small.startSetting
        var depth: [PrismSetting: Int] = [start: 0]
        var frontier: [PrismSetting] = [start]
        while !frontier.isEmpty {
            var next: [PrismSetting] = []
            for board in frontier {
                for move in puzzle.moves(in: board) {
                    guard let after = puzzle.apply(move, to: board), depth[after] == nil else { continue }
                    depth[after] = depth[board]! + 1
                    next.append(after)
                }
            }
            frontier = next
        }
        #expect(depth.count == 192)
        for (board, moves) in depth {
            let steps: Int? = PhasePrismCrystal.dialSteps(small, from: start, to: board)
            #expect(steps == moves, "board \(board.canonicalLine)")
            let back: Int? = PhasePrismCrystal.dialSteps(small, from: board, to: start)
            #expect(back == moves, "board \(board.canonicalLine)")
        }
        let short: PrismSetting = PrismSetting(phases: Array(start.phases.dropLast()), harmonics: start.harmonics)
        #expect(PhasePrismCrystal.dialSteps(small, from: start, to: short) == nil)
        var foreign: PrismSetting = start
        foreign.harmonics[0] = 99
        #expect(PhasePrismCrystal.dialSteps(small, from: start, to: foreign) == nil)
        if let fixed = small.chambers.firstIndex(where: { !$0.adjustable }) {
            var turned: PrismSetting = start
            turned.phases[fixed] = (turned.phases[fixed] + 1) % 4
            #expect(PhasePrismCrystal.dialSteps(small, from: start, to: turned) == nil)
        }
    }
}
