// PolarWaveglassRimTests — feature R03-G09-01 T-R03G0901-008 (FR-R03G0901-004 … 007, 011; SC-R03G0901-004, 008;
// spec decisions 2, 4, 5, 6, 8, 9; research W4; analyze A1; plan §Prefix soundness). The pinned cosine table; the
// radii, crests and sweeps of every setting of three levels against an independent evaluation; named boards and every
// setting of eight small levels judged equal to the independent evaluation; the prefix form against brute force over
// every completion of every partial assignment of three small levels (soundness, exactness on full settings and the
// constraint numbering gate g → g, stray crest → gates, shard s → gates + 1 + s); the variable order, domains, control
// ids, full settings and dial steps; the dial distance against a breadth-first walk; the descriptions; and the pinned
// readout hash and judgement digest with the digest's 4,096-board limit.
//
// Independence: the evaluation in this file never calls `PolarWaveglassRim` or `CyclicProfile`. Its table is
// `Double` cosines (16 · cos(m · 15°), rounded to the nearest integer); radii, crests, sweeps, the judgement order,
// the constraint failures, variables, settings, dial steps and the digest walk are re-derived with plain loops.
//
// Boards (worked out before the run with an independent exact model, 2026-12-11):
// - r03-g09-fx-small: start gateMissed(0) with crests 2, 8, 15, 21; lens 0 at petals 3, amplitude 1, twist 9 solved
//   (radii 76, 86, 94, 96, 87, 72, 57, 48, 50, 58, 68, 72, 68, 58, 50, 48, 57, 72, 87, 96, 94, 86, 76, 72; sector 6
//   sweeps 48 … 57), the only one of 216; the smallest radius over all settings is 8. At that solution, with other
//   gates or shards: gate 1 window 73 … 80 → crestOutsideWindow(1, 72); gate 0 window 96 … 100 or 90 … 96 → solved;
//   gates 3 and 19 only → strayCrest(11, 72), also with a crossed shard; a gate at spoke 5 → gateMissed(1); a shard
//   band touching 57 or 48 → shardCrossed(0, 48, 57); band 58 … 64 → solved; sector 23 band 72 → shardCrossed(0, 72,
//   76) (spoke 23 is 72, spoke 0 is 76).
// - r03-g09-cx-long-petal start crestOutsideWindow(0, 112); r03-g09-cx-swept-shard at the solution shardCrossed(1, 86,
//   94); pw-ring start strayCrest(8, 112); pw-flat (a 2-petal lens at twist 1) has no crest: gateMissed(0).
// - Prefix form: fx-small 229 prefixes, 0 partial gate violations, 215 prefixes with a violation; cx-two-modes 1,203,
//   51, 1,187; pw-trio 154, 3, 146.
// - Digest: fx-small reaches 216 boards; pw-quad and pw-big 27,648 (nil).
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed hash and records an issue; the lead
// pins the value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassRimTests {
    typealias Level = PolarWaveglassLevel
    typealias Rim = PolarWaveglassRim
    typealias Fixtures = PolarWaveglassLevelTests
    typealias E = PolarWaveglassError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g09-fx-small solution (petals 3, 1; amplitudes 1, 1; twists 9, 23).
    /// "RECORD" until the lead pins the value printed by two agreeing host runs; the test records an issue meanwhile.
    static let pinnedSolutionReadout: String =
        "44d96b54a8799c98e406dd528599c535dd1f49289942ff7b8dba761e01a6f678"
    /// The pinned judgement digest of r03-g09-fx-small (216 boards). "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; the test records an issue meanwhile.
    static let pinnedSmallDigest: String =
        "f24e36277a3fd66f965e77e35cdc6a8ce33d8fad911e4c7e0752ab0ab9d222db"

    /// The table of decision 2.
    static let specTable: [Int] = [16, 15, 14, 11, 8, 4, 0, -4, -8, -11, -14, -15, -16, -15, -14, -11, -8, -4, 0, 4, 8,
                                   11, 14, 15]

    // MARK: Independent evaluation

    /// 16 · cos(m · 15°) rounded to the nearest integer, m = 0 … 23 (`Double`; no value lies near a half).
    static let plainTable: [Int] = {
        var values: [Int] = []
        for m in 0..<24 { values.append(Int((16.0 * cos(Double(m) * Double.pi / 12.0)).rounded())) }
        return values
    }()

    /// The 24 radii of `setting` by plain loops.
    static func plainRadii(_ level: Level, _ setting: PolarSetting) -> [Int] {
        var radii: [Int] = []
        for spoke in 0..<24 {
            var radius: Int = level.base
            for lens in 0..<level.lenses.count {
                let index: Int = ((setting.petals[lens] * spoke - setting.twists[lens]) % 24 + 24) % 24
                radius += setting.amplitudes[lens] * plainTable[index]
            }
            radii.append(radius)
        }
        return radii
    }

    /// The spokes strictly above both cyclic neighbours, ascending.
    static func plainCrests(_ radii: [Int]) -> [Int] {
        var crests: [Int] = []
        for spoke in 0..<24 {
            let left: Int = radii[(spoke + 23) % 24]
            let right: Int = radii[(spoke + 1) % 24]
            if radii[spoke] > left && radii[spoke] > right { crests.append(spoke) }
        }
        return crests
    }

    /// The low and high radius of sector `sector` (spoke sector to spoke sector + 1 mod 24).
    static func plainSweep(_ radii: [Int], _ sector: Int) -> (low: Int, high: Int) {
        let a: Int = radii[sector]
        let b: Int = radii[(sector + 1) % 24]
        return (min(a, b), max(a, b))
    }

    /// The failing constraints of a full setting, ascending: gate g (missed or outside its window), gates (a crest at
    /// no gate's spoke), gates + 1 + s (shard s's sweep meets its band).
    static func plainFailures(_ level: Level, _ setting: PolarSetting) -> [Int] {
        let radii: [Int] = plainRadii(level, setting)
        let crests: [Int] = plainCrests(radii)
        var failures: [Int] = []
        var spokes: [Int] = []
        for index in 0..<level.gates.count {
            let gate: Level.Gate = level.gates[index]
            spokes.append(gate.spoke)
            let radius: Int = radii[gate.spoke]
            if !crests.contains(gate.spoke) || radius < gate.lo || radius > gate.hi { failures.append(index) }
        }
        var stray: Bool = false
        for crest in crests where !spokes.contains(crest) { stray = true }
        if stray { failures.append(level.gates.count) }
        for index in 0..<level.shards.count {
            let shard: Level.Shard = level.shards[index]
            let swept: (low: Int, high: Int) = plainSweep(radii, shard.sector)
            if swept.low <= shard.hi && shard.lo <= swept.high { failures.append(level.gates.count + 1 + index) }
        }
        return failures
    }

    /// The physical judgement text of decision 8 (the certified flag ignored).
    static func plainJudge(_ level: Level, _ setting: PolarSetting) -> String {
        let radii: [Int] = plainRadii(level, setting)
        let crests: [Int] = plainCrests(radii)
        var spokes: [Int] = []
        for index in 0..<level.gates.count {
            let gate: Level.Gate = level.gates[index]
            spokes.append(gate.spoke)
            if !crests.contains(gate.spoke) { return "gateMissed:\(index)" }
            let radius: Int = radii[gate.spoke]
            if radius < gate.lo || radius > gate.hi { return "crestOutsideWindow:\(index),\(radius)" }
        }
        for crest in crests where !spokes.contains(crest) { return "strayCrest:\(crest),\(radii[crest])" }
        for index in 0..<level.shards.count {
            let shard: Level.Shard = level.shards[index]
            let swept: (low: Int, high: Int) = plainSweep(radii, shard.sector)
            if swept.low <= shard.hi && shard.lo <= swept.high {
                return "shardCrossed:\(index),\(swept.low),\(swept.high)"
            }
        }
        return "solved"
    }

    /// The verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ setting: PolarSetting) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, setting)
    }

    /// An independent variable: lens and dial (0 petals, 1 amplitude, 2 twist).
    struct PlainVariable {
        let lens: Int
        let dial: Int
    }

    /// The adjustable dials lens by lens; petals, amplitude, twist within a lens.
    static func plainVariables(_ level: Level) -> [PlainVariable] {
        var result: [PlainVariable] = []
        for index in 0..<level.lenses.count {
            let lens: Level.Lens = level.lenses[index]
            if lens.allowedPetals.count > 1 { result.append(PlainVariable(lens: index, dial: 0)) }
            if lens.allowedAmplitudes.count > 1 { result.append(PlainVariable(lens: index, dial: 1)) }
            if lens.twistAdjustable { result.append(PlainVariable(lens: index, dial: 2)) }
        }
        return result
    }

    /// The values of an independent variable.
    static func plainDomain(_ level: Level, _ variable: PlainVariable) -> [Int] {
        if variable.dial == 0 { return level.lenses[variable.lens].allowedPetals }
        if variable.dial == 1 { return level.lenses[variable.lens].allowedAmplitudes }
        var twists: [Int] = []
        for twist in 0..<24 { twists.append(twist) }
        return twists
    }

    /// The start setting with independent variable i at `values[i]` of its domain.
    static func plainAssign(_ level: Level, _ values: [Int]) -> PolarSetting {
        var petals: [Int] = []
        var amplitudes: [Int] = []
        var twists: [Int] = []
        for lens in level.lenses {
            petals.append(lens.petals)
            amplitudes.append(lens.amplitude)
            twists.append(lens.twist)
        }
        let list: [PlainVariable] = plainVariables(level)
        for index in 0..<values.count {
            let value: Int = plainDomain(level, list[index])[values[index]]
            if list[index].dial == 0 { petals[list[index].lens] = value }
            if list[index].dial == 1 { amplitudes[list[index].lens] = value }
            if list[index].dial == 2 { twists[list[index].lens] = value }
        }
        return PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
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
    static func plainSettings(_ level: Level) -> [PolarSetting] {
        var result: [PolarSetting] = []
        for values in vectors(sizes(level)) { result.append(plainAssign(level, values)) }
        return result
    }

    /// One independent dial step of an adjustable variable by `direction` (±1), wrapping.
    static func plainStep(_ level: Level, _ setting: PolarSetting, _ variable: PlainVariable,
                          _ direction: Int) -> PolarSetting {
        var result: PolarSetting = setting
        let lens: Int = variable.lens
        if variable.dial == 2 {
            result.twists[lens] = (setting.twists[lens] + direction + 24) % 24
            return result
        }
        let allowed: [Int] = plainDomain(level, variable)
        let current: Int = variable.dial == 0 ? setting.petals[lens] : setting.amplitudes[lens]
        var position: Int = 0
        for index in 0..<allowed.count where allowed[index] == current { position = index }
        let next: Int = allowed[(position + direction + allowed.count) % allowed.count]
        if variable.dial == 0 { result.petals[lens] = next } else { result.amplitudes[lens] = next }
        return result
    }

    // MARK: Boards

    /// The setting of r03-g09-fx-small with lens 0 at `petals`, `amplitude`, `twist` (lens 1 fixed at 1, 1, 23).
    static func fx(_ petals: Int, _ amplitude: Int, _ twist: Int) -> PolarSetting {
        PolarSetting(petals: [petals, 1], amplitudes: [amplitude, 1], twists: [twist, 23])
    }

    /// The fixture's solution.
    static let solution: PolarSetting = fx(3, 1, 9)

    /// r03-g09-fx-small's lenses and base with other gates and shards.
    static func variant(_ gates: [Level.Gate], _ shards: [Level.Shard]) throws(E) -> Level {
        try Level(id: "pw-variant", base: 72, lenses: Fixtures.smallLenses, gates: gates, shards: shards, budget: 6)
    }

    /// pw-flat: base 50, one fixed 2-petal lens at amplitude 1, twist 1 (flat tops at spokes 0–1 and 12–13, no
    /// crest), gate spoke 0 (60 … 70).
    static func flat() throws(E) -> Level {
        try Level(id: "pw-flat", base: 50, lenses: [Fixtures.lens(2, [2], 1, [1], 1, turns: false)],
                  gates: [Fixtures.gate(0, 60, 70)], shards: [], budget: 1)
    }

    /// One named board: a label, the level, the setting and the expected verdict text.
    struct NamedBoard {
        let label: String
        let level: Level
        let setting: PolarSetting
        let expected: String
    }

    /// The named boards of the file header.
    static func namedBoards() throws -> [NamedBoard] {
        typealias F = Fixtures
        let small: Level = try F.fxSmall()
        let gates: [Level.Gate] = F.smallGates
        var boards: [NamedBoard] = []
        boards.append(NamedBoard(label: "the solution", level: small, setting: solution, expected: "solved"))
        boards.append(NamedBoard(label: "the start misses gate 0", level: small, setting: small.startSetting,
                                 expected: "gateMissed:0"))
        let long: Level = try F.cxLongPetal()
        boards.append(NamedBoard(label: "a crest above its window (counterexample 2)", level: long,
                                 setting: long.startSetting, expected: "crestOutsideWindow:0,112"))
        let below: Level = try variant([F.gate(3, 94, 98), F.gate(11, 73, 80), F.gate(19, 94, 98)], F.smallShards)
        boards.append(NamedBoard(label: "a crest below its window", level: below, setting: solution,
                                 expected: "crestOutsideWindow:1,72"))
        let onLo: Level = try variant([F.gate(3, 96, 100), F.gate(11, 70, 74), F.gate(19, 94, 98)], F.smallShards)
        boards.append(NamedBoard(label: "a crest on lo", level: onLo, setting: solution, expected: "solved"))
        let onHi: Level = try variant([F.gate(3, 90, 96), F.gate(11, 72, 72), F.gate(19, 96, 96)], F.smallShards)
        boards.append(NamedBoard(label: "crests on hi", level: onHi, setting: solution, expected: "solved"))
        let stray: Level = try variant([F.gate(3, 94, 98), F.gate(19, 94, 98)], F.smallShards)
        boards.append(NamedBoard(label: "a stray crest", level: stray, setting: solution,
                                 expected: "strayCrest:11,72"))
        let flatTop: Level = try flat()
        boards.append(NamedBoard(label: "a flat top is no crest", level: flatTop, setting: flatTop.startSetting,
                                 expected: "gateMissed:0"))
        let swept: Level = try F.cxSweptShard()
        boards.append(NamedBoard(label: "a shard crossed between spokes (counterexample 3)", level: swept,
                                 setting: solution, expected: "shardCrossed:1,86,94"))
        let touchHigh: Level = try variant(gates, [F.shard(6, 57, 60)])
        boards.append(NamedBoard(label: "a band touching the sweep's high end", level: touchHigh, setting: solution,
                                 expected: "shardCrossed:0,48,57"))
        let touchLow: Level = try variant(gates, [F.shard(6, 40, 48)])
        boards.append(NamedBoard(label: "a band touching the sweep's low end", level: touchLow, setting: solution,
                                 expected: "shardCrossed:0,48,57"))
        let clear: Level = try variant(gates, [F.shard(6, 58, 64)])
        boards.append(NamedBoard(label: "a band just clear", level: clear, setting: solution, expected: "solved"))
        let wrap: Level = try variant(gates, [F.shard(23, 72, 72)])
        boards.append(NamedBoard(label: "sector 23 sweeps spoke 23 to spoke 0", level: wrap, setting: solution,
                                 expected: "shardCrossed:0,72,76"))
        let strayFirst: Level = try variant([F.gate(3, 94, 98), F.gate(19, 94, 98)], [F.shard(6, 48, 50)])
        boards.append(NamedBoard(label: "a stray crest before a crossed shard", level: strayFirst, setting: solution,
                                 expected: "strayCrest:11,72"))
        let gateFirst: Level = try variant([F.gate(3, 94, 98), F.gate(5, 60, 80), F.gate(19, 94, 98)], F.smallShards)
        boards.append(NamedBoard(label: "a missed gate before a stray crest", level: gateFirst, setting: solution,
                                 expected: "gateMissed:1"))
        let shardOrder: Level = try variant(gates, [F.shard(1, 88, 92), F.shard(6, 48, 50)])
        boards.append(NamedBoard(label: "shards in stored order", level: shardOrder, setting: solution,
                                 expected: "shardCrossed:0,86,94"))
        let ring: Level = try F.ring()
        boards.append(NamedBoard(label: "a stray crest on pw-ring", level: ring, setting: ring.startSetting,
                                 expected: "strayCrest:8,112"))
        let single: Level = try F.cxSingleLens()
        boards.append(NamedBoard(label: "impossible on a certified level", level: single,
                                 setting: single.startSetting, expected: "impossible"))
        return boards
    }

    // MARK: Table and radii

    @Test func tableIsPinnedAndDerivedFromTheSharedProfile() {
        #expect(Rim.table == Self.specTable, "the 24 entries of decision 2")
        #expect(Self.plainTable == Self.specTable, "the Double cosines round to the same table")
        #expect(CyclicProfile.cosineTable(steps: 24, scale: 16) == Self.specTable)
        for m in 0..<24 {
            #expect(Rim.table[m] == Rim.table[(24 - m) % 24], "C[m] = C[24 − m] at \(m)")
            #expect(Rim.table[(m + 12) % 24] == -Rim.table[m], "C[m + 12] = −C[m] at \(m)")
        }
    }

    @Test func radiiAndReadoutsMatchTheIndependentEvaluation() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxTwoModes(), try Fixtures.trio()]
        let counts: [Int] = [216, 1_152, 144]
        let floors: [Int] = [8, 16, 26]
        var smallest: Int = Int.max
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let settings: [PolarSetting] = Self.plainSettings(level)
            #expect(settings.count == counts[position], "\(level.id) settings")
            var mismatches: Int = 0
            var belowFloor: Int = 0
            for setting in settings {
                let radii: [Int] = Self.plainRadii(level, setting)
                let shown: PolarReadout = Rim.readout(level, setting)
                if Rim.radii(level, setting) != radii || shown.radii != radii { mismatches += 1 }
                if shown.crests != Self.plainCrests(radii) { mismatches += 1 }
                var sweeps: [ClosedRange<Int>] = []
                for shard in level.shards {
                    let swept: (low: Int, high: Int) = Self.plainSweep(radii, shard.sector)
                    sweeps.append(swept.low...swept.high)
                }
                if shown.sweeps != sweeps { mismatches += 1 }
                for radius in radii where radius < floors[position] { belowFloor += 1 }
                if position == 0 { smallest = min(smallest, radii.min() ?? Int.max) }
            }
            #expect(mismatches == 0, "\(level.id): radii, crests and sweeps agree on every setting")
            #expect(belowFloor == 0, "\(level.id): every radius is at least the floor")
        }
        #expect(smallest == 8, "the smallest radius over all 216 settings of the fixture is 8")
        let small: Level = try Fixtures.fxSmall()
        #expect(Rim.radii(small, Self.solution) == [76, 86, 94, 96, 87, 72, 57, 48, 50, 58, 68, 72, 68, 58, 50, 48,
                                                    57, 72, 87, 96, 94, 86, 76, 72], "the spec's solution rim")
        #expect(Rim.readout(small, Self.solution).crests == [3, 11, 19])
        #expect(Rim.readout(small, Self.solution).sweeps == [48...57])
        #expect(Rim.readout(small, small.startSetting).crests == [2, 8, 15, 21], "the start's crests")
        let empty: PolarSetting = PolarSetting(petals: [], amplitudes: [], twists: [])
        #expect(Rim.radii(small, empty) == Rim.radii(small, small.startSetting), "missing entries read the start")
    }

    @Test func sectorTwentyThreeSweepsBackToSpokeZero() throws {
        let quad: Level = try Fixtures.quad()
        let radii: [Int] = Rim.radii(quad, quad.startSetting)
        let swept: ClosedRange<Int> = Rim.readout(quad, quad.startSetting).sweeps[1]
        #expect(quad.shards[1].sector == 23)
        #expect(swept == min(radii[23], radii[0])...max(radii[23], radii[0]))
        #expect(swept == 193...236, "spoke 23 at 193, spoke 0 at 236")
        let flatTop: Level = try Self.flat()
        let flatRadii: [Int] = Rim.radii(flatTop, flatTop.startSetting)
        #expect(flatRadii[0] == 65 && flatRadii[1] == 65 && flatRadii[12] == 65 && flatRadii[13] == 65)
        #expect(Rim.readout(flatTop, flatTop.startSetting).crests.isEmpty, "flat tops are no crests")
    }

    // MARK: Judgements

    @Test func namedBoardsMatchTheIndependentEvaluation() throws {
        let boards: [NamedBoard] = try Self.namedBoards()
        #expect(boards.count >= 8)
        for board in boards {
            let verdict: String = Rim.judge(board.level, board.setting).canonicalText
            #expect(verdict == board.expected, "\(board.label): \(verdict)")
            #expect(verdict == Self.plainVerdict(board.level, board.setting), "\(board.label): independent")
        }
        let single: Level = try Fixtures.cxSingleLens()
        #expect(Rim.physicalJudge(single, single.startSetting) == .gateMissed(gate: 0), "the flag is ignored")
        let long: Level = try Fixtures.cxLongPetal()
        #expect(Rim.judge(long, long.startSetting) == .crestOutsideWindow(gate: 0, radius: 112))
        let swept: Level = try Fixtures.cxSweptShard()
        #expect(Rim.judge(swept, Self.solution) == .shardCrossed(shard: 1, low: 86, high: 94))
        #expect(PolarJudgement.solved.canonicalText == "solved")
        #expect(PolarJudgement.impossible.canonicalText == "impossible")
        #expect(PolarJudgement.strayCrest(spoke: 4, radius: 9).canonicalText == "strayCrest:4,9")
    }

    @Test func everySettingOfEightSmallLevelsMatches() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxSingleLens(), try Fixtures.cxTwoModes(),
                               try Fixtures.cxLongPetal(), try Fixtures.cxSweptShard(), try Fixtures.still(),
                               try Fixtures.ring(), try Fixtures.trio()]
        let expectedSolved: [Int] = [1, 0, 1, 1, 0, 1, 2, 0]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            var mismatches: Int = 0
            var solved: Int = 0
            for setting in Self.plainSettings(level) {
                if Rim.judge(level, setting).canonicalText != Self.plainVerdict(level, setting) { mismatches += 1 }
                let physical: String = Rim.physicalJudge(level, setting).canonicalText
                if physical != Self.plainJudge(level, setting) { mismatches += 1 }
                if physical == "solved" { solved += 1 }
            }
            #expect(mismatches == 0, "\(level.id): every setting agrees")
            #expect(solved == expectedSolved[position], "\(level.id) solving settings")
        }
        let small: Level = try Fixtures.fxSmall()
        var solving: [String] = []
        for setting in Self.plainSettings(small) where Rim.judge(small, setting) == .solved {
            solving.append(setting.line)
        }
        #expect(solving == ["p=3,1;a=1,1;t=9,23"], "the unique solution of the fixture")
        let single: Level = try Fixtures.cxSingleLens()
        for setting in Self.plainSettings(single) {
            #expect(Rim.judge(single, setting) == .impossible, "\(setting.line)")
        }
    }

    // MARK: Variables, settings and steps

    @Test func variablesFollowTheControlOrder() throws {
        let quad: Level = try Fixtures.quad()
        var ids: [String] = []
        for variable in Rim.variables(quad) { ids.append(variable.controlID) }
        #expect(ids == ["lens0.petals", "lens1.amplitude", "lens2.twist", "lens3.petals", "lens3.amplitude",
                        "lens3.twist"])
        let independent: [PlainVariable] = Self.plainVariables(quad)
        #expect(independent.count == ids.count)
        let small: Level = try Fixtures.fxSmall()
        let list: [PolarVariable] = Rim.variables(small)
        #expect(list == [PolarVariable(lens: 0, dial: .petals), PolarVariable(lens: 0, dial: .amplitude),
                         PolarVariable(lens: 0, dial: .twist)])
        #expect(Rim.domain(small, list[0]) == [2, 3, 4])
        #expect(Rim.domain(small, list[1]) == [1, 2, 3])
        #expect(Rim.domain(small, list[2]) == Array(0..<24))
        #expect(Rim.domain(small, PolarVariable(lens: 2, dial: .petals)).isEmpty, "no lens 2")
        #expect(Rim.domain(small, PolarVariable(lens: 1, dial: .amplitude)) == [1], "a fixed dial's one value")
        #expect(Rim.variables(try Fixtures.still()).isEmpty, "nothing turns")
        #expect(Rim.constraintCount(small) == 5, "3 gates, the stray rule, 1 shard")
        #expect(PolarVariable(controlID: "lens3.amplitude") == PolarVariable(lens: 3, dial: .amplitude))
        #expect(PolarVariable(controlID: "lens0.twist")?.controlID == "lens0.twist")
        #expect(PolarVariable(controlID: "lens12.petals")?.lens == 12, "existence is the level's question")
        let refused: [String] = ["lens-1.twist", "lens01.petals", "lens0.colour", "lens.petals", "lens0", "lens0.",
                                 "Lens0.petals", "lens0.petals.x", "dial0.petals", ""]
        for text in refused {
            #expect(PolarVariable(controlID: text) == nil, "\(text)")
        }
    }

    @Test func settingFromValuesNeedsOneValidIndexPerVariable() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Rim.setting(small, values: [1, 0, 9]) == Self.solution)
        #expect(Rim.setting(small, values: [2, 1, 10]) == small.startSetting)
        #expect(Rim.setting(small, values: [1, 0]) == nil, "too short")
        #expect(Rim.setting(small, values: [1, 0, 9, 0]) == nil, "too long")
        #expect(Rim.setting(small, values: [3, 0, 9]) == nil, "outside the petal domain")
        #expect(Rim.setting(small, values: [1, 0, 24]) == nil, "outside the twist domain")
        #expect(Rim.setting(small, values: [1, -1, 9]) == nil)
        let still: Level = try Fixtures.still()
        #expect(Rim.setting(still, values: []) == still.startSetting, "no variable, one setting")
    }

    @Test func steppedWrapsAndRefuses() throws {
        let small: Level = try Fixtures.fxSmall()
        let start: PolarSetting = small.startSetting
        let petals: PolarVariable = PolarVariable(lens: 0, dial: .petals)
        let amplitude: PolarVariable = PolarVariable(lens: 0, dial: .amplitude)
        let twist: PolarVariable = PolarVariable(lens: 0, dial: .twist)
        #expect(Rim.stepped(small, start, variable: petals, direction: 1) == Self.fx(2, 2, 10), "4 wraps to 2")
        #expect(Rim.stepped(small, start, variable: petals, direction: -1) == Self.fx(3, 2, 10))
        #expect(Rim.stepped(small, start, variable: amplitude, direction: 1) == Self.fx(4, 3, 10))
        #expect(Rim.stepped(small, Self.fx(4, 1, 10), variable: amplitude, direction: -1) == Self.fx(4, 3, 10))
        #expect(Rim.stepped(small, Self.fx(4, 2, 23), variable: twist, direction: 1) == Self.fx(4, 2, 0), "23 + 1 = 0")
        #expect(Rim.stepped(small, Self.fx(4, 2, 0), variable: twist, direction: -1) == Self.fx(4, 2, 23))
        #expect(Rim.stepped(small, start, variable: PolarVariable(lens: 1, dial: .twist), direction: 1) == nil)
        #expect(Rim.stepped(small, start, variable: PolarVariable(lens: 1, dial: .petals), direction: 1) == nil)
        #expect(Rim.stepped(small, start, variable: PolarVariable(lens: 2, dial: .twist), direction: 1) == nil)
        // Converge T-R03G0901-023: twists 24 and −1 are refused in both directions, like dialSteps refuses them.
        for bad in [24, -1] {
            for direction in [1, -1] {
                #expect(Rim.stepped(small, Self.fx(4, 2, bad), variable: twist, direction: direction) == nil)
            }
        }
        #expect(Rim.stepped(small, start, variable: twist, direction: 0) == nil)
        #expect(Rim.stepped(small, start, variable: twist, direction: 2) == nil)
        #expect(Rim.stepped(small, Self.fx(5, 2, 10), variable: petals, direction: 1) == nil, "5 is not allowed")
        let short: PolarSetting = PolarSetting(petals: [4], amplitudes: [2], twists: [10])
        #expect(Rim.stepped(small, short, variable: twist, direction: 1) == nil, "one entry per lens")
        let list: [PlainVariable] = Self.plainVariables(small)
        let variables: [PolarVariable] = Rim.variables(small)
        var mismatches: Int = 0
        for setting in Self.plainSettings(small) {
            for index in 0..<variables.count {
                for direction in [1, -1] {
                    let expected: PolarSetting = Self.plainStep(small, setting, list[index], direction)
                    let stepped: PolarSetting? = Rim.stepped(small, setting, variable: variables[index],
                                                             direction: direction)
                    if stepped != expected { mismatches += 1 }
                }
            }
        }
        #expect(mismatches == 0, "every step of every setting agrees with the independent step")
    }

    // MARK: Prefix form

    @Test func prefixFormIsSoundAndExact() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxTwoModes(), try Fixtures.trio()]
        let expectedPrefixes: [Int] = [229, 1_203, 154]
        let expectedPartial: [Int] = [0, 51, 3]
        let expectedReported: [Int] = [215, 1_187, 146]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let domainSizes: [Int] = Self.sizes(level)
            let constraints: Int = Rim.constraintCount(level)
            var prefixes: Int = 0
            var partialViolations: Int = 0
            var reported: Int = 0
            var unsound: Int = 0
            var inexact: Int = 0
            var disordered: Int = 0
            for length in 0...domainSizes.count {
                let head: [Int] = Array(domainSizes[0..<length])
                let tail: [Int] = Array(domainSizes[length..<domainSizes.count])
                let completions: [[Int]] = Self.vectors(tail)
                let full: Bool = length == domainSizes.count
                for prefix in Self.vectors(head) {
                    prefixes += 1
                    let first: Int? = Rim.firstViolation(level, prefix: prefix)
                    if first != nil { reported += 1 }
                    let failures: [Int] = full ? Self.plainFailures(level, Self.plainAssign(level, prefix)) : []
                    var lowest: Int? = nil
                    for constraint in 0..<constraints {
                        let violated: Bool = Rim.violates(level, prefix: prefix, constraint: constraint)
                        if violated && lowest == nil { lowest = constraint }
                        if full {
                            if violated != failures.contains(constraint) { inexact += 1 }
                            continue
                        }
                        guard violated else { continue }
                        partialViolations += 1
                        if constraint >= level.gates.count { unsound += 1 }
                        for rest in completions {
                            let setting: PolarSetting = Self.plainAssign(level, prefix + rest)
                            if !Self.plainFailures(level, setting).contains(constraint) { unsound += 1 }
                        }
                    }
                    if first != lowest { disordered += 1 }
                    if full {
                        if first != failures.first { disordered += 1 }
                        let solves: Bool = Self.plainJudge(level, Self.plainAssign(level, prefix)) == "solved"
                        if (first == nil) != solves { disordered += 1 }
                    }
                }
            }
            #expect(unsound == 0, "\(level.id): a partial violation fails in every completion (sound)")
            #expect(inexact == 0, "\(level.id): a full prefix violates exactly its failing constraints")
            #expect(disordered == 0, "\(level.id): the first violation is the judgement's first failure")
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(partialViolations == expectedPartial[position], "\(level.id) partial violations")
            #expect(reported == expectedReported[position], "\(level.id) prefixes with a violation")
        }
        let small: Level = try Fixtures.fxSmall()
        #expect(Rim.firstViolation(small, prefix: []) == nil, "an undecided lens bounds every gate loosely")
        #expect(Rim.firstViolation(small, prefix: [2, 1, 10]) == 0, "the start misses gate 0")
        #expect(Rim.firstViolation(small, prefix: [1, 0, 9]) == nil, "the solution violates nothing")
        #expect(Rim.firstViolation(small, prefix: [1, 0, 9, 5]) == nil, "entries past the variables are ignored")
        #expect(Rim.firstViolation(small, prefix: [1, 0, 24]) == nil, "an entry outside its domain stays unassigned")
        #expect(Rim.violates(small, prefix: [2, 1, 10], constraint: 5) == false, "no constraint 5")
        #expect(Rim.violates(small, prefix: [2, 1, 10], constraint: -1) == false, "no constraint −1")
        let swept: Level = try Fixtures.cxSweptShard()
        #expect(Rim.firstViolation(swept, prefix: [1, 0, 9]) == 5, "shard 1 is constraint 3 + 1 + 1")
        #expect(Rim.violates(swept, prefix: [1, 0, 9], constraint: 4) == false, "shard 0 is clear")
        let ring: Level = try Fixtures.ring()
        #expect(Rim.firstViolation(ring, prefix: [2, 0, 0]) == 1, "a stray crest is constraint gates = 1")
        let single: Level = try Fixtures.cxSingleLens()
        #expect(Rim.firstViolation(single, prefix: [0, 0]) == 0, "the certified flag is not a constraint")
        let still: Level = try Fixtures.still()
        #expect(Rim.firstViolation(still, prefix: []) == nil, "no variable: the empty prefix is full and solves")
    }

    // MARK: Dial distance

    @Test func dialStepsEqualTheBreadthFirstMoveCount() throws {
        let small: Level = try Fixtures.fxSmall()
        let list: [PlainVariable] = Self.plainVariables(small)
        let start: PolarSetting = small.startSetting
        var depth: [PolarSetting: Int] = [start: 0]
        var frontier: [PolarSetting] = [start]
        var deepest: Int = 0
        while !frontier.isEmpty {
            var next: [PolarSetting] = []
            for board in frontier {
                let moves: Int = depth[board] ?? 0
                for variable in list {
                    for direction in [1, -1] {
                        let after: PolarSetting = Self.plainStep(small, board, variable, direction)
                        if depth[after] != nil { continue }
                        depth[after] = moves + 1
                        deepest = max(deepest, moves + 1)
                        next.append(after)
                    }
                }
            }
            frontier = next
        }
        #expect(depth.count == 216, "every setting is reachable")
        #expect(deepest == 14, "the farthest setting is 14 moves away")
        #expect(depth[Self.solution] == 3, "the fewest-move witness has 3 moves")
        var mismatches: Int = 0
        for (board, moves) in depth {
            if Rim.dialSteps(small, from: start, to: board) != moves { mismatches += 1 }
            if Rim.dialSteps(small, from: board, to: start) != moves { mismatches += 1 }
        }
        #expect(mismatches == 0, "dialSteps equals the breadth-first move count both ways")
        let short: PolarSetting = PolarSetting(petals: [4], amplitudes: [2], twists: [10])
        #expect(Rim.dialSteps(small, from: start, to: short) == nil, "another shape")
        #expect(Rim.dialSteps(small, from: start, to: Self.fx(5, 2, 10)) == nil, "a petal count outside the list")
        #expect(Rim.dialSteps(small, from: start, to: Self.fx(4, 2, 24)) == nil, "a twist outside 0 … 23")
        var turned: PolarSetting = start
        turned.twists[1] = 0
        #expect(Rim.dialSteps(small, from: start, to: turned) == nil, "a fixed twist changed")
    }

    // MARK: Descriptions

    @Test func descriptionsNameEveryValue() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Rim.describe(small, Self.solution, lens: 0)
                == "lens 0: petals 3, amplitude 1, twist 9 (adjustable: petals, amplitude, twist)")
        #expect(Rim.describe(small, Self.solution, lens: 1) == "lens 1: petals 1, amplitude 1, twist 23 (fixed)")
        #expect(Rim.describe(small, Self.solution, lens: 2) == "")
        #expect(Rim.describe(small, Self.solution, gate: 0)
                == "gate 0 at spoke 3: window 94 to 98, crest radius 96, inside")
        #expect(Rim.describe(small, small.startSetting, gate: 0)
                == "gate 0 at spoke 3: window 94 to 98, no crest, radius 108")
        let long: Level = try Fixtures.cxLongPetal()
        #expect(Rim.describe(long, long.startSetting, gate: 0)
                == "gate 0 at spoke 3: window 94 to 98, crest radius 112, outside")
        #expect(Rim.describe(small, Self.solution, gate: 3) == "")
        #expect(Rim.describe(small, Self.solution, shard: 0)
                == "shard 0 in sector 6: band 60 to 64, rim sweeps 48 to 57, clear")
        let swept: Level = try Fixtures.cxSweptShard()
        #expect(Rim.describe(swept, Self.solution, shard: 1)
                == "shard 1 in sector 1: band 88 to 92, rim sweeps 86 to 94, crossed")
        #expect(Rim.describe(small, Self.solution, shard: -1) == "")
    }

    // MARK: Hashes

    /// The readout text of the r03-g09-fx-small solution, written out from the spec's rim.
    static let solutionReadoutText: String =
        "radii 76,86,94,96,87,72,57,48,50,58,68,72,68,58,50,48,57,72,87,96,94,86,76,72\n"
        + "crests 3,11,19\nsweeps 48...57\n"

    /// The independent readout text of `setting`.
    static func plainReadoutText(_ level: Level, _ setting: PolarSetting) -> String {
        let radii: [Int] = plainRadii(level, setting)
        var radiusText: [String] = []
        for radius in radii { radiusText.append(String(radius)) }
        var crestText: [String] = []
        for crest in plainCrests(radii) { crestText.append(String(crest)) }
        var sweepText: [String] = []
        for shard in level.shards {
            let swept: (low: Int, high: Int) = plainSweep(radii, shard.sector)
            sweepText.append("\(swept.low)...\(swept.high)")
        }
        return "radii " + radiusText.joined(separator: ",") + "\ncrests " + crestText.joined(separator: ",")
            + "\nsweeps " + sweepText.joined(separator: ",") + "\n"
    }

    @Test func readoutHashIsPinnedAndHashesRadiiCrestsAndSweeps() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Self.plainReadoutText(small, Self.solution) == Self.solutionReadoutText)
        let hash: String = Rim.readoutHash(small, Self.solution)
        #expect(hash == StableHash.sha256Hex(Array(Self.solutionReadoutText.utf8)), "three lines")
        #expect(hash.count == 64)
        #expect(Rim.readoutHash(small, small.startSetting) != hash, "another setting, another hash")
        let ring: Level = try Fixtures.ring()
        let ringText: String = Self.plainReadoutText(ring, ring.startSetting)
        #expect(Rim.readoutHash(ring, ring.startSetting) == StableHash.sha256Hex(Array(ringText.utf8)), "24 sweeps")
        let single: Level = try Fixtures.cxSingleLens()
        let singleText: String = Self.plainReadoutText(single, single.startSetting)
        #expect(singleText.hasSuffix("\nsweeps \n"), "no shard, an empty sweep line")
        #expect(Rim.readoutHash(single, single.startSetting) == StableHash.sha256Hex(Array(singleText.utf8)))
        if Self.pinnedSolutionReadout == "RECORD" {
            print("PolarWaveglassRimTests pin readout r03-g09-fx-small solution: \(hash)")
            Issue.record("readout hash of the r03-g09-fx-small solution not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedSolutionReadout, "pinned readout hash")
        }
    }

    /// The independent breadth-first walk: the digest text of every reachable board, or nil above `limit` boards.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, boards: Int)? {
        let list: [PlainVariable] = plainVariables(level)
        var seen: Set<PolarSetting> = [level.startSetting]
        var queue: [PolarSetting] = [level.startSetting]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let current: PolarSetting = queue[head]
            head += 1
            text += current.line + " " + plainVerdict(level, current) + "\n"
            for variable in list {
                for direction in [1, -1] {
                    let next: PolarSetting = plainStep(level, current, variable, direction)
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
        #expect(walk?.boards == 216, "216 reachable boards")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("p=4,1;a=2,1;t=10,23 gateMissed:0\np=2,1;a=2,1;t=10,23 gateMissed:0\n"
                               + "p=3,1;a=2,1;t=10,23 crestOutsideWindow:0,110\n"), "the first three lines")
        #expect(text.contains("p=3,1;a=1,1;t=9,23 solved\n"), "the solution is reached")
        let digest: String? = Rim.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Rim.judgementDigest(small) == digest, "repeatable")
        let value: String = digest ?? "nil"
        if Self.pinnedSmallDigest == "RECORD" {
            print("PolarWaveglassRimTests pin digest r03-g09-fx-small: \(value)")
            Issue.record("judgement digest of r03-g09-fx-small not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedSmallDigest, "pinned judgement digest")
        }
        let single: Level = try Fixtures.cxSingleLens()
        let singleText: String = Self.plainDigestText(single, limit: 4_096)?.text ?? ""
        #expect(singleText.contains(" impossible\n") && !singleText.contains("gateMissed"), "a certified level")
        #expect(Rim.judgementDigest(single) == StableHash.sha256Hex(Array(singleText.utf8)))
        let still: Level = try Fixtures.still()
        #expect(Rim.judgementDigest(still) == StableHash.sha256Hex(Array("p=1;a=1;t=0 solved\n".utf8)), "one board")
    }

    @Test func judgementDigestIsNilAbove4096Boards() throws {
        #expect(Rim.digestLimit == 4_096)
        let big: Level = try Fixtures.big()
        #expect(big.settingCount == 27_648)
        #expect(Self.plainDigestText(big, limit: 4_096) == nil, "more than 4,096 boards are reachable")
        #expect(Rim.judgementDigest(big) == nil, "no digest above the limit")
        #expect(Rim.judgementDigest(try Fixtures.quad()) == nil, "27,648 settings")
        let ring: Level = try Fixtures.ring()
        let walk: (text: String, boards: Int)? = Self.plainDigestText(ring, limit: 4_096)
        #expect(walk?.boards == 144, "144 boards stay under the limit")
        #expect(Rim.judgementDigest(ring) == StableHash.sha256Hex(Array((walk?.text ?? "").utf8)))
    }
}
