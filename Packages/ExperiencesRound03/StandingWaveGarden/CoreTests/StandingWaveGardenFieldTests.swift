// StandingWaveGardenFieldTests — feature R03-G10-01 T-R03G1001-008 (FR-R03G1001-004 … 007, 011; SC-R03G1001-004,
// 008; spec decisions 2 … 9, clarifications 1 and 3; research G4; plan §Prefix soundness). The pinned sine table; the
// beds, places, heights and sweeps of every setting of three levels against an independent evaluation; the readout of
// beds, a seed on a wall and a seed that changes bed; named gardens and every setting of nine small levels judged equal
// to the independent evaluation; the prefix form against brute force over every completion of every partial
// assignment of three small levels (soundness, exactness on full settings and the constraint numbering seed s → s,
// thorn t → seeds + t); the variable order, domains, full settings and dial steps; the dial distance against a
// breadth-first walk; the descriptions; and the pinned readout hash and judgement digest with the digest's
// 4,096-board limit.
//
// Independence: the evaluation in this file never calls `StandingWaveGardenField`, `IntervalModes`, `CyclicProfile`
// or `RingTurns`. Its table is `Double` sines (16 · sin(k · 7.5°), rounded to the nearest integer; no entry lies within
// 0.045 of a half), its phase index `Double` 24 · m · x / L rounded half away from zero (an exact tie such as 1.5 is
// exact in `Double`); beds, places, the judgement order, the constraint failures, variables, settings, dial steps and
// the digest walk are re-derived with plain loops.
//
// Gardens (worked out before the run with an independent exact model, 2026-12-22):
// - r03-g10-fx-small: start seedOutsideSocket(0, 18) with heights 18, 30, 32, 44; the solution walls 9, 17 and modes
//   3, 1, 2 (heights 42, 22, 30, 52; beds 0 … 9 mode 3, 9 … 17 mode 1, 17 … 24 mode 2) is the only one of 675; its
//   garden at positions 1 … 23 is 42, 42, 0, −42, −42, 0, 42, 42, 0, 12, 22, 30, 32, 30, 22, 12, 0, 52, 60, 24, −24,
//   −60, −52; seed heights over all settings span −40 … 64. Walls 9, 17 with modes 3, 1, 3 → seedOutsideSocket(3, 60);
//   walls 9, 18 (counterexample 2) → seedOutsideSocket(3, 0) with seed 3 on wall 1. A seed at 16 reads bed 2 at 40
//   (wall 1 at 15), wall 1 at 0 (16) and bed 1 at 12 (17). With sockets on lo and hi (42 … 44, 20 … 22, 30 … 32,
//   48 … 52) the solution is solved; a seed at 3 sits on a node (bed 0, height 0); a seed at 4 in −44 … −40 is met by
//   a trough. At the solution, a thorn on seed 1 with band 22 … 30, −5 … 0 or −2 … 2 is thornSnagged(0, 0, 22), with
//   band 23 … 30 clear.
// - swg-trough: wall 8 with modes 3, 2 solves (heights −12, 0, −48); a thorn on its resting seed 1 with band −1 … 1
//   reads thornSnagged(0, 0, 0).
// - Prefix form: r03-g10-cx-thorn 964 prefixes, 796 partial violations, 952 prefixes with a violation;
//   r03-g10-cx-one-mode-tuned 33, 8, 27; swg-narrow 46, 18, 37.
// - Breadth-first: fx-small reaches 675 boards, the farthest 7 moves away, the solution 4; the digest's first lines are
//   "w=8,16;m=1,1,1 seedOutsideSocket:0,18", "w=8,16;m=2,1,1 seedOutsideSocket:0,33", "w=8,16;m=3,1,1
//   seedOutsideSocket:0,45"; swg-four's 118,098 settings exceed 4,096 boards (nil).
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed hash and records an issue; the lead
// pins the value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

@Suite struct StandingWaveGardenFieldTests {
    typealias Level = StandingWaveGardenLevel
    typealias Field = StandingWaveGardenField
    typealias F = GardenFixtures
    typealias E = StandingWaveGardenError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g10-fx-small solution (walls 9, 17; modes 3, 1, 2). "RECORD" until the lead
    /// pins the value printed by two agreeing host runs; the test records an issue meanwhile.
    static let pinnedSolutionReadout: String =
        "424f9dbd1361bf67af8566f76ecc2024c5c8e16320fb72eafe1806a17dd3c2fe"
    /// The pinned judgement digest of r03-g10-fx-small (675 boards). "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; the test records an issue meanwhile.
    static let pinnedSmallDigest: String =
        "ded0acab2c8dc6284450b397f70bffa236534aed28c79ea3d2aef4b0237b6834"

    /// The table of decision 2.
    static let specTable: [Int] = [0, 2, 4, 6, 8, 10, 11, 13, 14, 15, 15, 16, 16, 16, 15, 15, 14, 13, 11, 10, 8, 6, 4,
                                   2, 0, -2, -4, -6, -8, -10, -11, -13, -14, -15, -15, -16, -16, -16, -15, -15, -14,
                                   -13, -11, -10, -8, -6, -4, -2]

    /// The solution garden of the spec at positions 1 … 23 (9 and 17 are the walls).
    static let solutionGarden: [Int] = [42, 42, 0, -42, -42, 0, 42, 42, 0, 12, 22, 30, 32, 30, 22, 12, 0, 52, 60, 24,
                                        -24, -60, -52]

    // MARK: Independent evaluation

    /// 16 · sin(k · 7.5°) rounded to the nearest integer, k = 0 … 47 (`Double`; no value lies near a half).
    static let plainTable: [Int] = {
        var values: [Int] = []
        for k in 0..<48 { values.append(Int((16.0 * sin(Double(k) * Double.pi / 24.0)).rounded())) }
        return values
    }()

    /// The beds of `setting` by plain loops: (left, right, mode, amplitude).
    static func plainBeds(_ level: Level, _ setting: GardenSetting) -> [(left: Int, right: Int, mode: Int, amp: Int)] {
        var bounds: [Int] = [0]
        for position in setting.walls { bounds.append(position) }
        bounds.append(level.width)
        var result: [(left: Int, right: Int, mode: Int, amp: Int)] = []
        for index in 0..<level.beds.count {
            result.append((bounds[index], bounds[index + 1], setting.modes[index], level.beds[index].amplitude))
        }
        return result
    }

    /// The place text ("bed<b>" or "wall<i>") and height of a seed at `position` by plain loops and `Double` sines.
    static func plainSeed(_ level: Level, _ setting: GardenSetting, _ position: Int) -> (place: String, height: Int) {
        for index in 0..<setting.walls.count where setting.walls[index] == position { return ("wall\(index)", 0) }
        let beds: [(left: Int, right: Int, mode: Int, amp: Int)] = plainBeds(level, setting)
        for index in 0..<beds.count where beds[index].left < position && position < beds[index].right {
            let bed: (left: Int, right: Int, mode: Int, amp: Int) = beds[index]
            let phase: Double = 24.0 * Double(bed.mode * (position - bed.left)) / Double(bed.right - bed.left)
            let q: Int = Int(phase.rounded())
            return ("bed\(index)", bed.amp * plainTable[q % 48])
        }
        return ("none", 0)
    }

    /// Every seed's height by plain loops.
    static func plainHeights(_ level: Level, _ setting: GardenSetting) -> [Int] {
        var heights: [Int] = []
        for seed in level.seeds { heights.append(plainSeed(level, setting, seed.position).height) }
        return heights
    }

    /// The failing constraints of a full setting, ascending: seed s (outside its socket), seeds + t (thorn t's band
    /// meets its seed's rise 0 … h).
    static func plainFailures(_ level: Level, _ setting: GardenSetting) -> [Int] {
        let heights: [Int] = plainHeights(level, setting)
        var failures: [Int] = []
        for index in 0..<level.seeds.count {
            let seed: Level.Seed = level.seeds[index]
            if heights[index] < seed.lo || heights[index] > seed.hi { failures.append(index) }
        }
        for index in 0..<level.thorns.count {
            let thorn: Level.Thorn = level.thorns[index]
            let low: Int = min(0, heights[thorn.seed])
            let high: Int = max(0, heights[thorn.seed])
            if low <= thorn.hi && thorn.lo <= high { failures.append(level.seeds.count + index) }
        }
        return failures
    }

    /// The physical judgement text of decision 9 (the certified flag ignored).
    static func plainJudge(_ level: Level, _ setting: GardenSetting) -> String {
        let heights: [Int] = plainHeights(level, setting)
        for index in 0..<level.seeds.count {
            let seed: Level.Seed = level.seeds[index]
            if heights[index] < seed.lo || heights[index] > seed.hi {
                return "seedOutsideSocket:\(index),\(heights[index])"
            }
        }
        for index in 0..<level.thorns.count {
            let thorn: Level.Thorn = level.thorns[index]
            let low: Int = min(0, heights[thorn.seed])
            let high: Int = max(0, heights[thorn.seed])
            if low <= thorn.hi && thorn.lo <= high { return "thornSnagged:\(index),\(low),\(high)" }
        }
        return "solved"
    }

    /// The verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ setting: GardenSetting) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, setting)
    }

    /// An independent variable: a bed's mode (`isWall` false) or a wall's position, with its index.
    struct PlainVariable {
        let isWall: Bool
        let index: Int
    }

    /// The adjustable dials in garden order: bed 0's mode, wall 0, bed 1's mode, wall 1, …
    static func plainVariables(_ level: Level) -> [PlainVariable] {
        var result: [PlainVariable] = []
        for index in 0..<level.beds.count {
            if level.beds[index].allowedModes.count > 1 { result.append(PlainVariable(isWall: false, index: index)) }
            if index < level.walls.count && level.walls[index].allowedPositions.count > 1 {
                result.append(PlainVariable(isWall: true, index: index))
            }
        }
        return result
    }

    /// The values of an independent variable.
    static func plainDomain(_ level: Level, _ variable: PlainVariable) -> [Int] {
        variable.isWall ? level.walls[variable.index].allowedPositions : level.beds[variable.index].allowedModes
    }

    /// The start setting with independent variable i at `values[i]` of its domain.
    static func plainAssign(_ level: Level, _ values: [Int]) -> GardenSetting {
        var walls: [Int] = []
        for wall in level.walls { walls.append(wall.position) }
        var modes: [Int] = []
        for bed in level.beds { modes.append(bed.mode) }
        let list: [PlainVariable] = plainVariables(level)
        for index in 0..<values.count {
            let value: Int = plainDomain(level, list[index])[values[index]]
            if list[index].isWall { walls[list[index].index] = value } else { modes[list[index].index] = value }
        }
        return GardenSetting(walls: walls, modes: modes)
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
    static func plainSettings(_ level: Level) -> [GardenSetting] {
        var result: [GardenSetting] = []
        for values in vectors(sizes(level)) { result.append(plainAssign(level, values)) }
        return result
    }

    /// One independent dial step by `direction` (±1): a mode wraps over its list, a wall stops at its ends (nil).
    static func plainStep(_ level: Level, _ setting: GardenSetting, _ variable: PlainVariable,
                          _ direction: Int) -> GardenSetting? {
        let allowed: [Int] = plainDomain(level, variable)
        let current: Int = variable.isWall ? setting.walls[variable.index] : setting.modes[variable.index]
        var position: Int = 0
        for index in 0..<allowed.count where allowed[index] == current { position = index }
        var result: GardenSetting = setting
        if variable.isWall {
            let next: Int = position + direction
            if next < 0 || next >= allowed.count { return nil }
            result.walls[variable.index] = allowed[next]
        } else {
            result.modes[variable.index] = allowed[(position + direction + allowed.count) % allowed.count]
        }
        return result
    }

    // MARK: Gardens

    /// The fixture's walls and beds with other seeds and thorns ("swg-variant", budget 6).
    static func variant(_ seeds: [Level.Seed], _ thorns: [Level.Thorn] = []) throws(E) -> Level {
        try Level(id: "swg-variant", width: 24, walls: F.smallWalls, beds: F.smallBeds, seeds: seeds, thorns: thorns,
                  budget: 6)
    }

    /// swg-trough with other thorns.
    static func troughVariant(_ thorns: [Level.Thorn]) throws(E) -> Level {
        let trough: Level = try F.trough()
        return try Level(id: "swg-trough-variant", width: trough.width, walls: trough.walls, beds: trough.beds,
                         seeds: trough.seeds, thorns: thorns, budget: trough.budget)
    }

    /// The solution of swg-trough: wall 8, modes 3, 2.
    static let troughSolution: GardenSetting = GardenSetting(walls: [8], modes: [3, 2])

    /// One named garden: a label, the level, the setting and the expected verdict text.
    struct NamedGarden {
        let label: String
        let level: Level
        let setting: GardenSetting
        let expected: String
    }

    /// The named gardens of the file header.
    static func namedGardens() throws -> [NamedGarden] {
        let small: Level = try F.fxSmall()
        let solution: GardenSetting = F.fxSolution
        var gardens: [NamedGarden] = []
        gardens.append(NamedGarden(label: "the solution", level: small, setting: solution, expected: "solved"))
        gardens.append(NamedGarden(label: "a seed below its socket (the start)", level: small,
                                   setting: small.startSetting, expected: "seedOutsideSocket:0,18"))
        gardens.append(NamedGarden(label: "a seed above its socket", level: small,
                                   setting: GardenSetting(walls: [9, 17], modes: [3, 1, 3]),
                                   expected: "seedOutsideSocket:3,60"))
        let edges: Level = try variant([F.seed(1, 42, 44), F.seed(11, 20, 22), F.seed(12, 30, 32), F.seed(18, 48, 52)])
        gardens.append(NamedGarden(label: "heights exactly on lo and on hi", level: edges, setting: solution,
                                   expected: "solved"))
        gardens.append(NamedGarden(label: "a seed on a wall (counterexample 2)", level: small,
                                   setting: F.wallSeedBoard, expected: "seedOutsideSocket:3,0"))
        let node: Level = try variant([F.seed(3, 10, 20)])
        gardens.append(NamedGarden(label: "a seed on a node", level: node, setting: solution,
                                   expected: "seedOutsideSocket:0,0"))
        let trough: Level = try F.trough()
        gardens.append(NamedGarden(label: "negative windows met by troughs", level: trough,
                                   setting: Self.troughSolution, expected: "solved"))
        let pressed: Level = try variant([F.seed(4, -44, -40)])
        gardens.append(NamedGarden(label: "a seed pressed down to −42", level: pressed, setting: solution,
                                   expected: "solved"))
        let touchHigh: Level = try variant(F.smallSeeds, [F.thorn(1, 22, 30)])
        gardens.append(NamedGarden(label: "a band touching the rise's top", level: touchHigh, setting: solution,
                                   expected: "thornSnagged:0,0,22"))
        let touchLow: Level = try variant(F.smallSeeds, [F.thorn(1, -5, 0)])
        gardens.append(NamedGarden(label: "a band touching the rise's foot", level: touchLow, setting: solution,
                                   expected: "thornSnagged:0,0,22"))
        let clear: Level = try variant(F.smallSeeds, [F.thorn(1, 23, 30)])
        gardens.append(NamedGarden(label: "a band just clear", level: clear, setting: solution, expected: "solved"))
        let zero: Level = try variant(F.smallSeeds, [F.thorn(1, -2, 2)])
        gardens.append(NamedGarden(label: "a band containing 0", level: zero, setting: solution,
                                   expected: "thornSnagged:0,0,22"))
        let resting: Level = try troughVariant([F.thorn(1, -1, 1)])
        gardens.append(NamedGarden(label: "a resting seed brushes a band containing 0", level: resting,
                                   setting: Self.troughSolution, expected: "thornSnagged:0,0,0"))
        let thorned: Level = try F.cxThorn()
        let thornAtStart: Level = try variant(F.smallSeeds, [F.thorn(1, 8, 12)])
        gardens.append(NamedGarden(label: "a seed fails before a thorn", level: thornAtStart,
                                   setting: thorned.startSetting, expected: "seedOutsideSocket:0,18"))
        let laterThorn: Level = try variant(F.smallSeeds, [F.thorn(2, 40, 50), F.thorn(1, 8, 12)])
        gardens.append(NamedGarden(label: "the first brushed thorn in stored order", level: laterThorn,
                                   setting: solution, expected: "thornSnagged:1,0,22"))
        let bothThorns: Level = try variant(F.smallSeeds, [F.thorn(1, 8, 12), F.thorn(0, 1, 2)])
        gardens.append(NamedGarden(label: "two brushed thorns report the first", level: bothThorns,
                                   setting: solution, expected: "thornSnagged:0,0,22"))
        gardens.append(NamedGarden(label: "impossible on a certified level (counterexample 3)", level: thorned,
                                   setting: solution, expected: "impossible"))
        let oneMode: Level = try F.cxOneMode()
        gardens.append(NamedGarden(label: "impossible on counterexample 1", level: oneMode,
                                   setting: oneMode.startSetting, expected: "impossible"))
        return gardens
    }

    // MARK: Table and heights

    @Test func tableIsPinnedAndDerivedFromTheSharedHelper() {
        #expect(Field.table == Self.specTable, "the 48 entries of decision 2")
        #expect(Self.plainTable == Self.specTable, "the Double sines round to the same table")
        #expect(IntervalModes.sineTable(halfTurnSteps: 24, scale: 16) == Self.specTable)
        let cosine: [Int] = CyclicProfile.cosineTable(steps: 48, scale: 16) ?? []
        #expect(cosine.count == 48)
        for k in 0..<48 {
            #expect(Field.table[k] == cosine[(k + 36) % 48], "S[k] = C[(k − 12) mod 48] at \(k)")
            #expect(Field.table[(k + 24) % 48] == -Field.table[k], "S[k + 24] = −S[k] at \(k)")
            #expect(Field.table[(48 - k) % 48] == -Field.table[k], "S[48 − k] = −S[k] at \(k)")
        }
    }

    @Test func heightsMatchTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOneModeTuned(), try F.three()]
        let counts: [Int] = [675, 20, 200]
        var lowest: Int = Int.max
        var highest: Int = Int.min
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let settings: [GardenSetting] = Self.plainSettings(level)
            #expect(settings.count == counts[position], "\(level.id) settings")
            var mismatches: Int = 0
            for setting in settings {
                let shown: GardenReadout = Field.readout(level, setting)
                var places: [String] = []
                var heights: [Int] = []
                for seed in level.seeds {
                    let plain: (place: String, height: Int) = Self.plainSeed(level, setting, seed.position)
                    places.append(plain.place)
                    heights.append(plain.height)
                }
                var shownPlaces: [String] = []
                for place in shown.places { shownPlaces.append(place.text) }
                if shown.heights != heights || shownPlaces != places { mismatches += 1 }
                let beds: [(left: Int, right: Int, mode: Int, amp: Int)] = Self.plainBeds(level, setting)
                for index in 0..<beds.count {
                    let bed: GardenBed = shown.beds[index]
                    let bounds: Bool = bed.left == beds[index].left && bed.right == beds[index].right
                    let length: Int = beds[index].right - beds[index].left
                    let wave: Bool = bed.mode == beds[index].mode && bed.amplitude == beds[index].amp
                    if !bounds || !wave || bed.length != length { mismatches += 1 }
                }
                var sweeps: [ClosedRange<Int>] = []
                for thorn in level.thorns {
                    let height: Int = heights[thorn.seed]
                    sweeps.append(min(0, height)...max(0, height))
                }
                if shown.sweeps != sweeps { mismatches += 1 }
                if position == 0 {
                    for height in heights {
                        lowest = min(lowest, height)
                        highest = max(highest, height)
                    }
                }
            }
            #expect(mismatches == 0, "\(level.id): beds, places, heights and sweeps agree on every setting")
        }
        #expect(lowest == -40 && highest == 64, "the fixture's seed heights span −40 … 64 over all 675 settings")
    }

    @Test func solutionGardenEqualsTheSpec() throws {
        var first: [Level.Seed] = []
        for position in 1...12 { first.append(F.seed(position, -64, 64)) }
        var second: [Level.Seed] = []
        for position in 13...23 { second.append(F.seed(position, -64, 64)) }
        let left: Level = try Self.variant(first)
        let right: Level = try Self.variant(second)
        let garden: [Int] = Field.readout(left, F.fxSolution).heights + Field.readout(right, F.fxSolution).heights
        #expect(garden == Self.solutionGarden, "the 23 values of the spec's solution garden")
        #expect(Field.readout(left, F.fxSolution).places[8] == .wall(0), "position 9 is wall 0")
        #expect(Field.readout(right, F.fxSolution).places[4] == .wall(1), "position 17 is wall 1")
        let small: Level = try F.fxSmall()
        #expect(Field.readout(small, small.startSetting).heights == [18, 30, 32, 44], "the start heights")
        #expect(Field.readout(small, F.fxSolution).heights == [42, 22, 30, 52], "the solution heights")
    }

    // MARK: Readout

    @Test func readoutNamesBedsWallsAndSweeps() throws {
        let small: Level = try F.fxSmall()
        let shown: GardenReadout = Field.readout(small, F.fxSolution)
        #expect(shown.beds == [GardenBed(left: 0, right: 9, mode: 3, amplitude: 3),
                               GardenBed(left: 9, right: 17, mode: 1, amplitude: 2),
                               GardenBed(left: 17, right: 24, mode: 2, amplitude: 4)])
        #expect(shown.beds[0].length == 9 && shown.beds[1].length == 8 && shown.beds[2].length == 7)
        #expect(Field.beds(small, F.fxSolution) == shown.beds)
        #expect(shown.places == [.bed(0), .bed(1), .bed(1), .bed(2)])
        #expect(shown.sweeps.isEmpty, "no thorn, no sweep")
        let onWall: GardenReadout = Field.readout(small, F.wallSeedBoard)
        #expect(onWall.places == [.bed(0), .bed(1), .bed(1), .wall(1)], "seed 3 stands on wall 1")
        #expect(onWall.heights == [42, 20, 28, 0], "a seed on a wall rests at 0")
        let crossing: Level = try Self.variant([F.seed(16, -64, 64)])
        let before: GardenReadout = Field.readout(crossing, GardenSetting(walls: [9, 15], modes: [3, 1, 2]))
        let onIt: GardenReadout = Field.readout(crossing, GardenSetting(walls: [9, 16], modes: [3, 1, 2]))
        let after: GardenReadout = Field.readout(crossing, GardenSetting(walls: [9, 17], modes: [3, 1, 2]))
        #expect(before.places == [.bed(2)] && before.heights == [40], "wall 1 at 15: bed 2")
        #expect(onIt.places == [.wall(1)] && onIt.heights == [0], "wall 1 at 16: on the wall")
        #expect(after.places == [.bed(1)] && after.heights == [12], "wall 1 at 17: the seed changed bed")
        let thorned: Level = try F.cxThorn()
        #expect(Field.readout(thorned, F.fxSolution).sweeps == [0...22], "the rise sweeps 0 … 22")
        let trough: Level = try F.trough()
        #expect(Field.readout(trough, Self.troughSolution).sweeps == [-12...0], "a trough sweeps −12 … 0")
        #expect(Field.readout(trough, Self.troughSolution).heights == [-12, 0, -48])
        let empty: GardenSetting = GardenSetting(walls: [], modes: [])
        #expect(Field.readout(small, empty) == Field.readout(small, small.startSetting),
                "missing entries read the start")
        #expect(GardenPlace.bed(2).text == "bed2" && GardenPlace.wall(0).text == "wall0")
    }

    // MARK: Judgements

    @Test func namedGardensMatchTheIndependentEvaluation() throws {
        let gardens: [NamedGarden] = try Self.namedGardens()
        #expect(gardens.count >= 8)
        for garden in gardens {
            let verdict: String = Field.judge(garden.level, garden.setting).canonicalText
            #expect(verdict == garden.expected, "\(garden.label): \(verdict)")
            #expect(verdict == Self.plainVerdict(garden.level, garden.setting), "\(garden.label): independent")
        }
        let oneMode: Level = try F.cxOneMode()
        #expect(Field.physicalJudge(oneMode, oneMode.startSetting) == .seedOutsideSocket(seed: 0, height: 56),
                "the flag is ignored")
        let thorned: Level = try F.cxThorn()
        #expect(Field.physicalJudge(thorned, F.fxSolution) == .thornSnagged(thorn: 0, low: 0, high: 22))
        #expect(Field.judge(thorned, F.fxSolution) == .impossible)
        let small: Level = try F.fxSmall()
        #expect(Field.judge(small, F.wallSeedBoard) == .seedOutsideSocket(seed: 3, height: 0))
        #expect(GardenJudgement.solved.canonicalText == "solved")
        #expect(GardenJudgement.impossible.canonicalText == "impossible")
        #expect(GardenJudgement.seedOutsideSocket(seed: 2, height: -7).canonicalText == "seedOutsideSocket:2,-7")
        #expect(GardenJudgement.thornSnagged(thorn: 1, low: -9, high: 0).canonicalText == "thornSnagged:1,-9,0")
    }

    @Test func everySettingOfNineSmallLevelsMatches() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOneMode(), try F.cxOneModeTuned(), try F.cxThorn(),
                               try F.still(), try F.trough(), try F.narrow(), try F.three(), try F.rest()]
        let expectedSolved: [Int] = [1, 0, 1, 0, 1, 1, 1, 1, 2]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            var mismatches: Int = 0
            var solved: Int = 0
            for setting in Self.plainSettings(level) {
                if Field.judge(level, setting).canonicalText != Self.plainVerdict(level, setting) { mismatches += 1 }
                let physical: String = Field.physicalJudge(level, setting).canonicalText
                if physical != Self.plainJudge(level, setting) { mismatches += 1 }
                if physical == "solved" { solved += 1 }
            }
            #expect(mismatches == 0, "\(level.id): every setting agrees")
            #expect(solved == expectedSolved[position], "\(level.id) solving settings")
        }
        let small: Level = try F.fxSmall()
        var solving: [String] = []
        for setting in Self.plainSettings(small) where Field.judge(small, setting) == .solved {
            solving.append(setting.line)
        }
        #expect(solving == ["w=9,17;m=3,1,2"], "the unique solution of the fixture")
        let rest: Level = try F.rest()
        var resting: [String] = []
        for setting in Self.plainSettings(rest) where Field.judge(rest, setting) == .solved {
            resting.append(setting.line)
        }
        #expect(resting == ["w=10;m=2,2", "w=10;m=4,2"], "two settings with the same heights are two solutions")
        let oneMode: Level = try F.cxOneMode()
        for setting in Self.plainSettings(oneMode) {
            #expect(Field.judge(oneMode, setting) == .impossible, "\(setting.line)")
        }
    }

    // MARK: Variables, settings and steps

    @Test func variablesFollowTheGardenOrder() throws {
        let four: Level = try F.four()
        var ids: [String] = []
        for dial in Field.variables(four) { ids.append(dial.controlID) }
        #expect(ids == ["bed0.mode", "wall0.position", "wall1.position", "wall2.position", "wall3.position",
                        "bed4.mode"])
        #expect(Self.plainVariables(four).count == ids.count)
        let small: Level = try F.fxSmall()
        let list: [GardenDial] = Field.variables(small)
        #expect(list == [.mode(bed: 0), .wall(index: 0), .mode(bed: 1), .wall(index: 1), .mode(bed: 2)])
        #expect(Field.domain(small, list[0]) == [1, 2, 3])
        #expect(Field.domain(small, list[1]) == [6, 7, 8, 9, 10])
        #expect(Field.domain(small, list[3]) == [14, 15, 16, 17, 18])
        #expect(Field.domain(small, .mode(bed: 3)).isEmpty, "no bed 3")
        #expect(Field.domain(small, .wall(index: -1)).isEmpty, "no wall −1")
        let oneMode: Level = try F.cxOneMode()
        #expect(Field.variables(oneMode) == [.wall(index: 0), .mode(bed: 1)], "a fixed mode is no variable")
        #expect(Field.domain(oneMode, .mode(bed: 0)) == [1], "a fixed dial's one value")
        let three: Level = try F.three()
        #expect(Field.variables(three) == [.mode(bed: 0), .wall(index: 0), .mode(bed: 2), .wall(index: 2)],
                "a fixed wall is no variable")
        #expect(Field.variables(try F.still()).isEmpty, "nothing moves")
        #expect(Field.constraintCount(small) == 4, "4 seeds, no thorn")
        #expect(Field.constraintCount(try F.cxThorn()) == 5, "4 seeds, 1 thorn")
        #expect(Field.constraintCount(four) == 24, "12 seeds, 12 thorns")
    }

    @Test func settingFromValuesNeedsOneValidIndexPerVariable() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.setting(small, values: [2, 3, 0, 3, 1]) == F.fxSolution)
        #expect(Field.setting(small, values: [0, 2, 0, 2, 0]) == small.startSetting)
        #expect(Field.setting(small, values: [2, 3, 0, 3]) == nil, "too short")
        #expect(Field.setting(small, values: [2, 3, 0, 3, 1, 0]) == nil, "too long")
        #expect(Field.setting(small, values: [3, 3, 0, 3, 1]) == nil, "outside the mode domain")
        #expect(Field.setting(small, values: [2, 5, 0, 3, 1]) == nil, "outside the wall domain")
        #expect(Field.setting(small, values: [2, -1, 0, 3, 1]) == nil)
        let still: Level = try F.still()
        #expect(Field.setting(still, values: []) == still.startSetting, "no variable, one setting")
        let oneMode: Level = try F.cxOneMode()
        #expect(Field.setting(oneMode, values: [4, 1]) == GardenSetting(walls: [8], modes: [1, 2]))
    }

    @Test func steppedWrapsModesStopsWallsAndRefuses() throws {
        let small: Level = try F.fxSmall()
        let start: GardenSetting = small.startSetting
        #expect(Field.stepped(small, start, dial: .mode(bed: 0), direction: 1)
                == GardenSetting(walls: [8, 16], modes: [2, 1, 1]))
        #expect(Field.stepped(small, start, dial: .mode(bed: 0), direction: -1)
                == GardenSetting(walls: [8, 16], modes: [3, 1, 1]), "1 − 1 wraps to 3")
        #expect(Field.stepped(small, GardenSetting(walls: [8, 16], modes: [1, 1, 3]), dial: .mode(bed: 2),
                              direction: 1) == start, "3 + 1 wraps to 1")
        #expect(Field.stepped(small, start, dial: .wall(index: 0), direction: 1)
                == GardenSetting(walls: [9, 16], modes: [1, 1, 1]))
        #expect(Field.stepped(small, start, dial: .wall(index: 1), direction: -1)
                == GardenSetting(walls: [8, 15], modes: [1, 1, 1]))
        let top: GardenSetting = GardenSetting(walls: [10, 18], modes: [1, 1, 1])
        let bottom: GardenSetting = GardenSetting(walls: [6, 14], modes: [1, 1, 1])
        #expect(Field.stepped(small, top, dial: .wall(index: 0), direction: 1) == nil, "wall 0 stops at 10")
        #expect(Field.stepped(small, top, dial: .wall(index: 1), direction: 1) == nil, "wall 1 stops at 18")
        #expect(Field.stepped(small, bottom, dial: .wall(index: 0), direction: -1) == nil, "wall 0 stops at 6")
        #expect(Field.stepped(small, bottom, dial: .wall(index: 1), direction: -1) == nil, "wall 1 stops at 14")
        #expect(Field.stepped(small, top, dial: .wall(index: 0), direction: -1)?.walls == [9, 18])
        let oneMode: Level = try F.cxOneMode()
        #expect(Field.stepped(oneMode, oneMode.startSetting, dial: .mode(bed: 0), direction: 1) == nil, "fixed")
        let three: Level = try F.three()
        #expect(Field.stepped(three, three.startSetting, dial: .wall(index: 1), direction: 1) == nil, "fixed wall")
        #expect(Field.stepped(small, start, dial: .wall(index: 2), direction: 1) == nil, "no wall 2")
        #expect(Field.stepped(small, start, dial: .mode(bed: 3), direction: 1) == nil, "no bed 3")
        #expect(Field.stepped(small, start, dial: .mode(bed: 0), direction: 0) == nil)
        #expect(Field.stepped(small, start, dial: .wall(index: 0), direction: 2) == nil)
        #expect(Field.stepped(small, start, dial: .wall(index: 0), direction: -2) == nil)
        let shortWalls: GardenSetting = GardenSetting(walls: [8], modes: [1, 1, 1])
        let shortModes: GardenSetting = GardenSetting(walls: [8, 16], modes: [1, 1])
        #expect(Field.stepped(small, shortWalls, dial: .mode(bed: 0), direction: 1) == nil, "one position per wall")
        #expect(Field.stepped(small, shortModes, dial: .wall(index: 0), direction: 1) == nil, "one mode per bed")
        for direction in [1, -1] {
            let offWall: GardenSetting = GardenSetting(walls: [11, 16], modes: [1, 1, 1])
            let offMode: GardenSetting = GardenSetting(walls: [8, 16], modes: [4, 1, 1])
            #expect(Field.stepped(small, offWall, dial: .wall(index: 0), direction: direction) == nil, "11 not allowed")
            #expect(Field.stepped(small, offMode, dial: .mode(bed: 0), direction: direction) == nil, "4 not allowed")
        }
        let plainList: [PlainVariable] = Self.plainVariables(small)
        let dials: [GardenDial] = Field.variables(small)
        var mismatches: Int = 0
        for setting in Self.plainSettings(small) {
            for index in 0..<dials.count {
                for direction in [1, -1] {
                    let expected: GardenSetting? = Self.plainStep(small, setting, plainList[index], direction)
                    let stepped: GardenSetting? = Field.stepped(small, setting, dial: dials[index],
                                                                direction: direction)
                    if stepped != expected { mismatches += 1 }
                }
            }
        }
        #expect(mismatches == 0, "every step of every setting agrees with the independent step")
    }

    // MARK: Prefix form

    @Test func prefixFormIsSoundAndExact() throws {
        let levels: [Level] = [try F.cxThorn(), try F.cxOneModeTuned(), try F.narrow()]
        let expectedPrefixes: [Int] = [964, 33, 46]
        let expectedPartial: [Int] = [796, 8, 18]
        let expectedReported: [Int] = [952, 27, 37]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let domainSizes: [Int] = Self.sizes(level)
            let constraints: Int = Field.constraintCount(level)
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
                    let first: Int? = Field.firstViolation(level, prefix: prefix)
                    if first != nil { reported += 1 }
                    let failures: [Int] = full ? Self.plainFailures(level, Self.plainAssign(level, prefix)) : []
                    var lowest: Int? = nil
                    for constraint in 0..<constraints {
                        let violated: Bool = Field.violates(level, prefix: prefix, constraint: constraint)
                        if violated && lowest == nil { lowest = constraint }
                        if full {
                            if violated != failures.contains(constraint) { inexact += 1 }
                            continue
                        }
                        guard violated else { continue }
                        partialViolations += 1
                        for rest in completions {
                            let setting: GardenSetting = Self.plainAssign(level, prefix + rest)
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
    }

    @Test func prefixFormJudgesOnlyPlacedSeeds() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.firstViolation(small, prefix: []) == nil, "no wall decided: no seed is judged")
        #expect(Field.firstViolation(small, prefix: [0]) == nil, "bed 0's mode alone does not place seed 0")
        #expect(Field.firstViolation(small, prefix: [0, 2]) == 0, "wall 0 at 8 places seed 0 in bed 0 at 18")
        #expect(Field.violates(small, prefix: [0, 2], constraint: 1) == false, "seed 1's bed mode is undecided")
        #expect(Field.firstViolation(small, prefix: [2, 3, 0, 4]) == 3, "seed 3 on wall 1 at 18 rests at 0")
        #expect(Field.firstViolation(small, prefix: [0, 2, 0, 2, 0]) == 0, "the start fails at seed 0")
        #expect(Field.firstViolation(small, prefix: [2, 3, 0, 3, 1]) == nil, "the solution violates nothing")
        #expect(Field.firstViolation(small, prefix: [2, 3, 0, 3, 1, 4]) == nil,
                "entries past the variables are ignored")
        #expect(Field.firstViolation(small, prefix: [2, 5, 0, 3, 1]) == nil,
                "an entry outside its domain is unassigned")
        #expect(Field.violates(small, prefix: [0, 2, 0, 2, 0], constraint: 4) == false, "no constraint 4")
        #expect(Field.violates(small, prefix: [0, 2, 0, 2, 0], constraint: -1) == false, "no constraint −1")
        let thorned: Level = try F.cxThorn()
        #expect(Field.firstViolation(thorned, prefix: [2, 3, 0, 3, 1]) == 4, "thorn 0 is constraint seeds + 0 = 4")
        #expect(Field.violates(thorned, prefix: [2, 3, 0, 3, 1], constraint: 1) == false, "seed 1's socket holds")
        let oneMode: Level = try F.cxOneMode()
        #expect(Field.firstViolation(oneMode, prefix: [2, 0]) == 0, "the certified flag is not a constraint")
        let still: Level = try F.still()
        #expect(Field.firstViolation(still, prefix: []) == nil, "no variable: the empty prefix is full and solves")
    }

    // MARK: Dial distance

    @Test func dialStepsEqualTheBreadthFirstMoveCount() throws {
        let small: Level = try F.fxSmall()
        let list: [PlainVariable] = Self.plainVariables(small)
        let start: GardenSetting = small.startSetting
        var depth: [GardenSetting: Int] = [start: 0]
        var frontier: [GardenSetting] = [start]
        var deepest: Int = 0
        while !frontier.isEmpty {
            var next: [GardenSetting] = []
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
        #expect(depth.count == 675, "every setting is reachable")
        #expect(deepest == 7, "the farthest setting is 7 moves away")
        #expect(depth[F.fxSolution] == 4, "the fewest-move witness has 4 moves")
        var mismatches: Int = 0
        for (board, moves) in depth {
            if Field.dialSteps(small, from: start, to: board) != moves { mismatches += 1 }
            if Field.dialSteps(small, from: board, to: start) != moves { mismatches += 1 }
        }
        #expect(mismatches == 0, "dialSteps equals the breadth-first move count both ways")
        #expect(Field.dialSteps(small, from: start, to: GardenSetting(walls: [8], modes: [1, 1, 1])) == nil,
                "another shape")
        #expect(Field.dialSteps(small, from: start, to: GardenSetting(walls: [8, 16], modes: [1, 1])) == nil)
        #expect(Field.dialSteps(small, from: start, to: GardenSetting(walls: [11, 16], modes: [1, 1, 1])) == nil,
                "a wall outside its list")
        #expect(Field.dialSteps(small, from: start, to: GardenSetting(walls: [8, 16], modes: [4, 1, 1])) == nil,
                "a mode outside its list")
        let oneMode: Level = try F.cxOneMode()
        #expect(Field.dialSteps(oneMode, from: oneMode.startSetting, to: GardenSetting(walls: [6], modes: [2, 1]))
                == nil, "a fixed mode changed")
        let tuned: Level = try F.cxOneModeTuned()
        #expect(Field.dialSteps(tuned, from: tuned.startSetting, to: F.tunedSolution) == 3, "wall 6 → 8, mode 1 → 2")
        #expect(Field.dialSteps(small, from: GardenSetting(walls: [6, 14], modes: [1, 1, 1]),
                                to: GardenSetting(walls: [10, 18], modes: [3, 1, 1])) == 9,
                "walls do not wrap (4 + 4), modes do (1)")
    }

    // MARK: Descriptions

    @Test func descriptionsNameEveryValue() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.describe(small, F.fxSolution, bed: 0)
                == "bed 0: cells 0 to 9, length 9, mode 3, amplitude 3 (adjustable mode)")
        #expect(Field.describe(small, F.fxSolution, bed: 2)
                == "bed 2: cells 17 to 24, length 7, mode 2, amplitude 4 (adjustable mode)")
        let oneMode: Level = try F.cxOneMode()
        #expect(Field.describe(oneMode, oneMode.startSetting, bed: 0)
                == "bed 0: cells 0 to 6, length 6, mode 1, amplitude 4 (fixed mode)")
        #expect(Field.describe(small, F.fxSolution, bed: 3) == "")
        #expect(Field.describe(small, F.fxSolution, seed: 0)
                == "seed 0 at cell 1: in bed 0, height 42, socket 40 to 44, inside")
        #expect(Field.describe(small, small.startSetting, seed: 0)
                == "seed 0 at cell 1: in bed 0, height 18, socket 40 to 44, outside")
        #expect(Field.describe(small, F.wallSeedBoard, seed: 3)
                == "seed 3 at cell 18: on wall 1, height 0, socket 50 to 54, outside")
        #expect(Field.describe(small, F.fxSolution, seed: 4) == "")
        let thorned: Level = try F.cxThorn()
        #expect(Field.describe(thorned, F.fxSolution, thorn: 0)
                == "thorn 0 on seed 1: band 8 to 12, rise sweeps 0 to 22, brushed")
        let trough: Level = try F.trough()
        #expect(Field.describe(trough, Self.troughSolution, thorn: 0)
                == "thorn 0 on seed 0: band 1 to 5, rise sweeps -12 to 0, clear")
        #expect(Field.describe(trough, Self.troughSolution, seed: 1)
                == "seed 1 at cell 12: in bed 1, height 0, socket -2 to 2, inside")
        #expect(Field.describe(thorned, F.fxSolution, thorn: -1) == "")
    }

    // MARK: Hashes

    /// The readout text of the r03-g10-fx-small solution, written out from the spec's garden.
    static let solutionReadoutText: String = "beds 0...9:3:3,9...17:1:2,17...24:2:4\n"
        + "places bed0,bed1,bed1,bed2\nheights 42,22,30,52\nsweeps \n"

    /// The independent readout text of `setting`.
    static func plainReadoutText(_ level: Level, _ setting: GardenSetting) -> String {
        var bedText: [String] = []
        for bed in plainBeds(level, setting) { bedText.append("\(bed.left)...\(bed.right):\(bed.mode):\(bed.amp)") }
        var placeText: [String] = []
        var heightText: [String] = []
        for seed in level.seeds {
            let plain: (place: String, height: Int) = plainSeed(level, setting, seed.position)
            placeText.append(plain.place)
            heightText.append(String(plain.height))
        }
        let heights: [Int] = plainHeights(level, setting)
        var sweepText: [String] = []
        for thorn in level.thorns {
            sweepText.append("\(min(0, heights[thorn.seed]))...\(max(0, heights[thorn.seed]))")
        }
        return "beds " + bedText.joined(separator: ",") + "\nplaces " + placeText.joined(separator: ",")
            + "\nheights " + heightText.joined(separator: ",") + "\nsweeps " + sweepText.joined(separator: ",") + "\n"
    }

    @Test func readoutHashIsPinnedAndHashesBedsPlacesHeightsAndSweeps() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.plainReadoutText(small, F.fxSolution) == Self.solutionReadoutText)
        let hash: String = Field.readoutHash(small, F.fxSolution)
        #expect(hash == StableHash.sha256Hex(Array(Self.solutionReadoutText.utf8)), "four lines")
        #expect(hash.count == 64)
        #expect(Field.readoutHash(small, small.startSetting) != hash, "another setting, another hash")
        let wallText: String = Self.plainReadoutText(small, F.wallSeedBoard)
        #expect(wallText.contains("places bed0,bed1,bed1,wall1\n"), "a seed on a wall names the wall")
        #expect(Field.readoutHash(small, F.wallSeedBoard) == StableHash.sha256Hex(Array(wallText.utf8)))
        let trough: Level = try F.trough()
        let troughText: String = Self.plainReadoutText(trough, Self.troughSolution)
        #expect(troughText.hasSuffix("\nheights -12,0,-48\nsweeps -12...0\n"), "negative heights and sweeps")
        #expect(Field.readoutHash(trough, Self.troughSolution) == StableHash.sha256Hex(Array(troughText.utf8)))
        let four: Level = try F.four()
        let fourText: String = Self.plainReadoutText(four, four.startSetting)
        #expect(Field.readoutHash(four, four.startSetting) == StableHash.sha256Hex(Array(fourText.utf8)), "12 sweeps")
        if Self.pinnedSolutionReadout == "RECORD" {
            print("StandingWaveGardenFieldTests pin readout r03-g10-fx-small solution: \(hash)")
            Issue.record("readout hash of the r03-g10-fx-small solution not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedSolutionReadout, "pinned readout hash")
        }
    }

    /// The independent breadth-first walk: the digest text of every reachable board, or nil above `limit` boards.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, boards: Int)? {
        let list: [PlainVariable] = plainVariables(level)
        var seen: Set<GardenSetting> = [level.startSetting]
        var queue: [GardenSetting] = [level.startSetting]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let current: GardenSetting = queue[head]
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

    @Test func judgementDigestIsPinnedAndCoversEveryReachableBoard() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, boards: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.boards == 675, "675 reachable boards")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("w=8,16;m=1,1,1 seedOutsideSocket:0,18\nw=8,16;m=2,1,1 seedOutsideSocket:0,33\n"
                               + "w=8,16;m=3,1,1 seedOutsideSocket:0,45\n"), "the first three lines")
        #expect(text.contains("w=9,17;m=3,1,2 solved\n"), "the solution is reached")
        let digest: String? = Field.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Field.judgementDigest(small) == digest, "repeatable")
        let value: String = digest ?? "nil"
        if Self.pinnedSmallDigest == "RECORD" {
            print("StandingWaveGardenFieldTests pin digest r03-g10-fx-small: \(value)")
            Issue.record("judgement digest of r03-g10-fx-small not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedSmallDigest, "pinned judgement digest")
        }
        let oneMode: Level = try F.cxOneMode()
        let oneModeText: String = Self.plainDigestText(oneMode, limit: 4_096)?.text ?? ""
        #expect(oneModeText.contains(" impossible\n") && !oneModeText.contains("seedOutside"), "a certified level")
        #expect(Field.judgementDigest(oneMode) == StableHash.sha256Hex(Array(oneModeText.utf8)))
        let still: Level = try F.still()
        #expect(Field.judgementDigest(still) == StableHash.sha256Hex(Array("w=4;m=1,1 solved\n".utf8)), "one board")
    }

    @Test func judgementDigestIsNilAbove4096Boards() throws {
        #expect(Field.digestLimit == 4_096)
        let four: Level = try F.four()
        #expect(four.settingCount == 118_098)
        #expect(Self.plainDigestText(four, limit: 4_096) == nil, "more than 4,096 boards are reachable")
        #expect(Field.judgementDigest(four) == nil, "no digest above the limit")
        let three: Level = try F.three()
        let walk: (text: String, boards: Int)? = Self.plainDigestText(three, limit: 4_096)
        #expect(walk?.boards == 200, "200 boards stay under the limit")
        #expect(Field.judgementDigest(three) == StableHash.sha256Hex(Array((walk?.text ?? "").utf8)))
    }

    /// R03-G10-04 T-R03G1004-005 (research D1): `profile` holds length + 1 values, 0 at both bounds, and at every
    /// position strictly inside a bed the height the independent evaluation gives a seed there, for every bed of every
    /// curriculum level at its start and target settings.
    @Test func profileEqualsTheRule() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        var checked: Int = 0
        for entry in curriculum.entries {
            for setting in [entry.level.startSetting, entry.target] {
                for bed in Field.beds(entry.level, setting) {
                    let values: [Int] = Field.profile(bed)
                    #expect(values.count == bed.length + 1)
                    #expect(values.first == 0 && values.last == 0)
                    for position in (bed.left + 1)..<bed.right {
                        let plain: (place: String, height: Int) = Self.plainSeed(entry.level, setting, position)
                        #expect(values[position - bed.left] == plain.height, "position \(position)")
                        checked += 1
                    }
                }
            }
        }
        #expect(checked > 1_000)
        print("PROBE profile-positions \(checked)")
    }
}
