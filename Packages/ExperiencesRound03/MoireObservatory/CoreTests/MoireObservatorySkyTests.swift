// MoireObservatorySkyTests — feature R03-G22-01 T-R03G2201-006 (US3; contract §Constraint form, §Malformed
// settings, §Texts; data-model.md §Sky, §Judgement). The layer ids; the normal ring; every layer's lit points, the
// stars, the strays and the judgement against the independent evaluation of `IndependentSky` (a literal normal table,
// its own non-negative modulo) on every setting of the fixture, the three counterexamples, r03-g22-tight and
// r03-g22-locked and on 200 settings of r03-g22-wide; the named judgements; the prefix-sound constraint form (equal
// to a brute-force check written in this file on every prefix, and sound against every completion); the moves and
// their application; malformed settings; the readout hash; the judgement digest and the descriptions.
//
// Predictions of the independent model (research S7, .autonomy/private/lead-scripts/g2201, 2026-12-23):
// - r03-g22-fx-small start 2/1,7/0,5/3: lit 28 / 19 / 14 points, stars 3.0, 7.2, 3.6, missing:5.2, 19 moves.
//   2/1,0/1,2/1 solved:2 (stars 2.1, 5.2, 2.5, 5.6; strays 2.1, 5.6); 2/1,4/1,2/1 forbidden:6.5; 2/1,1/0,2/1
//   strays:3. Judgements over the 768 settings 760 / 1 / 6 / 1 (missing / forbidden / strays / solved).
// - Prefixes, refuted prefixes and solutions of the constraint form: fx-small 993 / 911 / 1, each cx level 25 / 25,
//   16, 16 / 0, tight 41 / 30 / 2, locked 49 / 39 / 1.
// - Readout hashes: fx-small start f2ef54a9e8bdd4d56b5f8b626c3ac2d5164c827dc5f6e1b2b305bbfce35ac4ba, solution
//   299b159023472fd16e0f4e760b7cb001f1d0496f5e43b4b9ae2d90f59dc8bdaa.
// - Judgement digests (reachable settings): fx-small 73b2f746…2eb2880a (768), cx-parity fb6d4d94…0e3e1d5a (16),
//   cx-forbidden a0250043…f3af7956 (16), cx-strays a50d4233…0db9698e (16), pair b5cd1f10…297b0ac6 (32), trio
//   16ca6796…05a25116 (960), quad 97bccfae…eff66cdc (768), locked d1904a1b…fe7c5fe2 (40), tight a473f7a6…5d2c4622
//   (32). r03-g22-wide has no digest (491,520 settings).
//
// Pinning rule (tasks.md): a pinned value "RECORD" records an Issue through `checkPin`; the lead pins the value after
// two agreeing host runs, each compared with the prediction above. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

@Suite struct MoireObservatorySkyTests {
    typealias Level = MoireObservatoryLevel
    typealias Sky = MoireObservatorySky
    typealias F = MoireObservatoryFixtures
    typealias Plain = IndependentSky
    /// The expected reading of a setting: per-layer lit lists, stars, strays and the physical judgement.
    typealias Reading = (lit: [[MoirePoint]], stars: [MoirePoint], strays: [MoirePoint], judgement: MoireJudgement)

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g22-fx-small start (2/1,7/0,5/3). "RECORD" until the lead pins the value
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "f2ef54a9e8bdd4d56b5f8b626c3ac2d5164c827dc5f6e1b2b305bbfce35ac4ba"

    /// The pinned readout hash of the r03-g22-fx-small solution (2/1,0/1,2/1). "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "299b159023472fd16e0f4e760b7cb001f1d0496f5e43b4b9ae2d90f59dc8bdaa"

    /// The pinned judgement digests of every fixed level but r03-g22-wide, by level id. "RECORD" likewise.
    static let pinnedDigests: [String: String] = [
        "r03-g22-fx-small":
            "73b2f746c70925995e0ce3c771a01204bd8884cc6126dbed0d3152aa2eb2880a",
        "r03-g22-cx-parity":
            "fb6d4d94875245261b0374751f0fd3022f2f3accbd75f6355afc02860e3e1d5a",
        "r03-g22-cx-forbidden":
            "a025004328981818571c37501f4baef56dc2cfad1ffd6072f21f2e6af3af7956",
        "r03-g22-cx-strays":
            "a50d4233f36632e18abcf8dfcf4971dbd94dbe61e4c381a7a33661ab0db9698e",
        "r03-g22-pair":
            "b5cd1f10ac511257518c56e9f24da930a487400b1f92bee3c524b596297b0ac6",
        "r03-g22-trio":
            "16ca6796c44ce0596fe064b39f9c686a4441b1d6b00da551fb1ba32505a25116",
        "r03-g22-quad":
            "97bccfae6bcd905df0f1e29af6271b353f45b39eae58e229a6b303a3eff66cdc",
        "r03-g22-locked":
            "d1904a1b62b99b3884a0880c04c471443ce30feab4adcfbc527da25ffe7c5fe2",
        "r03-g22-tight":
            "a473f7a612c976178e308f46f3f88e02e2c73be0f27d75a26825e04e5d2c4622",
    ]

    /// The readout text of the fixture's solution 2/1,0/1,2/1, exactly as the independent model prints it.
    static let solutionText: String = "sky 8 7 allowance 2\n"
        + "layers 0:2,2,1;1:3,0,1;2:4,2,1\n"
        + "lit 1.0,3.0,5.0,7.0,0.1,2.1,4.1,6.1,1.2,3.2,5.2,7.2,0.3,2.3,4.3,6.3,1.4,3.4,5.4,7.4,0.5,2.5,4.5,6.5,"
        + "1.6,3.6,5.6,7.6;2.0,5.0,2.1,5.1,2.2,5.2,2.3,5.3,2.4,5.4,2.5,5.5,2.6,5.6;"
        + "3.0,7.0,2.1,6.1,1.2,5.2,0.3,4.3,3.4,7.4,2.5,6.5,1.6,5.6\n"
        + "stars 2.1,5.2,2.5,5.6\n"
        + "strays 2.1,5.6\n"
        + "judgement solved:2\n"

    // MARK: Independent helpers

    /// The setting written as `line` ("r/o,r/o,…").
    static func setting(_ line: String) -> MoireSetting {
        Plain.setting(line)
    }

    /// The point texts of `points` joined by ",".
    static func texts(_ points: [MoirePoint]) -> String {
        points.map { $0.text }.joined(separator: ",")
    }

    /// The free layers of `level` written here: every layer 0 ..< n not in `locked`, in order.
    static func plainFree(_ level: Level) -> [Int] {
        var free: [Int] = []
        for layer in 0..<level.periods.count where !level.locked.contains(layer) { free.append(layer) }
        return free
    }

    /// The domain sizes written here: per free layer 8 rotations, then its period.
    static func plainDomains(_ level: Level) -> [Int] {
        var sizes: [Int] = []
        for layer in Self.plainFree(level) {
            sizes.append(8)
            sizes.append(level.periods[layer])
        }
        return sizes
    }

    /// The stars of `setting` that are not targets, row-major.
    static func plainStrays(_ level: Level, _ setting: MoireSetting) -> [MoirePoint] {
        var strays: [MoirePoint] = []
        for star in Plain.stars(level, setting) where !level.targets.contains(star) { strays.append(star) }
        return strays
    }

    /// The judgement `judge` gives in the independent evaluation: "impossible" on a certified level, else physical.
    static func plainVerdict(_ level: Level, _ setting: MoireSetting) -> String {
        if level.certifiedImpossible { return "impossible" }
        return Plain.judgement(level, setting)
    }

    /// True when layer `layer` with the dials `rotation`, `offset` lights `point`, written here with the literal
    /// normal table and a non-negative modulo.
    static func plainLights(_ level: Level, layer: Int, rotation: Int, offset: Int, point: MoirePoint) -> Bool {
        let normal: (Int, Int) = Plain.normals[rotation]
        let period: Int = level.periods[layer]
        let value: Int = normal.0 * point.x + normal.1 * point.y + offset
        return ((value % period) + period) % period == 0
    }

    /// The number of differences between the kernel and the independent evaluation at `setting`: every layer's lit
    /// list and `lights` on every point, the stars, the strays, the readout's judgement, `physicalJudge` and `judge`.
    static func mismatches(_ level: Level, _ setting: MoireSetting) -> Int {
        var count: Int = 0
        let readout: MoireReadout = Sky.readout(level, setting)
        if readout.lit.count != level.layerCount { return 1 }
        for layer in 0..<level.layerCount {
            let expected: [MoirePoint] = Plain.lit(level, setting, layer: layer)
            if Sky.lit(level, setting, layer: layer) != expected { count += 1 }
            if readout.lit[layer] != expected { count += 1 }
            let lit: Set<MoirePoint> = Set(expected)
            for y in 0..<level.height {
                for x in 0..<level.width {
                    let point: MoirePoint = MoirePoint(x: x, y: y)
                    if Sky.lights(level, setting, layer: layer, point: point) != lit.contains(point) { count += 1 }
                }
            }
        }
        let stars: [MoirePoint] = Plain.stars(level, setting)
        if Sky.stars(level, setting) != stars || readout.stars != stars { count += 1 }
        if readout.strays != Self.plainStrays(level, setting) { count += 1 }
        let physical: String = Plain.judgement(level, setting)
        if readout.judgement.canonicalText != physical { count += 1 }
        if Sky.physicalJudge(level, setting).canonicalText != physical { count += 1 }
        if Sky.judge(level, setting).canonicalText != Self.plainVerdict(level, setting) { count += 1 }
        return count
    }

    /// Every vector over the mixed radices `sizes[0 ..< length]`, in lexicographic order (the last entry fastest);
    /// one empty vector for length 0.
    static func vectors(_ sizes: [Int], length: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: length)
        while true {
            result.append(current)
            var position: Int = length - 1
            while position >= 0 && current[position] == sizes[position] - 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// The setting of `values` written here: free layers from the values in pairs (rotation, offset), the rest as
    /// stored.
    static func plainSetting(_ level: Level, values: [Int]) -> MoireSetting {
        var rotations: [Int] = level.rotations
        var offsets: [Int] = level.offsets
        let free: [Int] = Self.plainFree(level)
        for index in 0..<free.count where 2 * index + 1 < values.count {
            rotations[free[index]] = values[2 * index]
            offsets[free[index]] = values[2 * index + 1]
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// The raw values of a well-formed `setting` in domain order (per free layer its rotation, then its offset).
    static func plainValues(_ level: Level, _ setting: MoireSetting) -> [Int] {
        var values: [Int] = []
        for layer in Self.plainFree(level) {
            values.append(setting.rotations[layer])
            values.append(setting.offsets[layer])
        }
        return values
    }

    /// The brute-force constraint flags [0, 1, 2] of `prefix`, written from contract §Constraint form: a prefix too
    /// long or with a value outside its domain violates nothing; a full prefix violates 0 when a target is not a star,
    /// 1 when a forbidden point is a star, 2 when the stars that are not targets exceed the allowance; a shorter
    /// prefix violates only 0, when a decided layer (locked, or free with both values in the prefix) does not light
    /// some target.
    static func bruteFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        let none: [Bool] = [false, false, false]
        let sizes: [Int] = Self.plainDomains(level)
        if prefix.count > sizes.count { return none }
        for index in 0..<prefix.count where prefix[index] < 0 || prefix[index] >= sizes[index] { return none }
        let setting: MoireSetting = Self.plainSetting(level, values: prefix)
        if prefix.count == sizes.count {
            let stars: [MoirePoint] = Plain.stars(level, setting)
            let starSet: Set<MoirePoint> = Set(stars)
            var missing: Bool = false
            for target in level.targets where !starSet.contains(target) { missing = true }
            var forbidden: Bool = false
            for point in level.forbidden where starSet.contains(point) { forbidden = true }
            var strays: Int = 0
            for star in stars where !level.targets.contains(star) { strays += 1 }
            return [missing, forbidden, strays > level.allowance]
        }
        var decided: [Int] = level.locked
        let free: [Int] = Self.plainFree(level)
        for index in 0..<free.count where 2 * index + 1 < prefix.count { decided.append(free[index]) }
        for layer in decided {
            for target in level.targets {
                let rotation: Int = setting.rotations[layer]
                let offset: Int = setting.offsets[layer]
                if !Self.plainLights(level, layer: layer, rotation: rotation, offset: offset, point: target) {
                    return [true, false, false]
                }
            }
        }
        return none
    }

    /// The first violated constraint of the brute-force flags, nil when none.
    static func bruteFirst(_ flags: [Bool]) -> Int? {
        for constraint in 0..<flags.count where flags[constraint] { return constraint }
        return nil
    }

    /// The moves written here: every free layer in order, rotations 0 … 7 then offsets 0 … p − 1, the current value
    /// skipped.
    static func plainMoves(_ level: Level, _ setting: MoireSetting) -> [MoireDialEdit] {
        var moves: [MoireDialEdit] = []
        for layer in Self.plainFree(level) {
            for value in 0..<8 where value != setting.rotations[layer] {
                moves.append(MoireDialEdit(layer: layer, dial: .rotation, value: value))
            }
            for value in 0..<level.periods[layer] where value != setting.offsets[layer] {
                moves.append(MoireDialEdit(layer: layer, dial: .offset, value: value))
            }
        }
        return moves
    }

    /// `setting` with `edit` applied, written here.
    static func plainApplied(_ setting: MoireSetting, _ edit: MoireDialEdit) -> MoireSetting {
        var rotations: [Int] = setting.rotations
        var offsets: [Int] = setting.offsets
        if edit.dial == .rotation { rotations[edit.layer] = edit.value } else { offsets[edit.layer] = edit.value }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// The setting line written here: per layer "r/o" joined by ",".
    static func plainLine(_ setting: MoireSetting) -> String {
        var parts: [String] = []
        for layer in 0..<setting.rotations.count {
            parts.append(String(setting.rotations[layer]) + "/" + String(setting.offsets[layer]))
        }
        return parts.joined(separator: ",")
    }

    /// The readout text of the contract written independently, for a well-formed setting.
    static func plainReadoutText(_ level: Level, _ setting: MoireSetting) -> String {
        var layers: [String] = []
        var lit: [String] = []
        for layer in 0..<level.periods.count {
            let period: String = String(level.periods[layer])
            let dials: String = String(setting.rotations[layer]) + "," + String(setting.offsets[layer])
            layers.append(String(layer) + ":" + period + "," + dials)
            lit.append(Self.texts(Plain.lit(level, setting, layer: layer)))
        }
        var text: String = "sky " + String(level.width) + " " + String(level.height)
        text += " allowance " + String(level.allowance) + "\n"
        text += "layers " + layers.joined(separator: ";") + "\n"
        text += "lit " + lit.joined(separator: ";") + "\n"
        text += "stars " + Self.texts(Plain.stars(level, setting)) + "\n"
        text += "strays " + Self.texts(Self.plainStrays(level, setting)) + "\n"
        text += "judgement " + Plain.judgement(level, setting) + "\n"
        return text
    }

    /// The digest text of a plain breadth-first walk from the start ("<line> <verdict>" + LF per setting, successors
    /// the plain moves in order) and the count, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, states: Int)? {
        let start: MoireSetting = MoireSetting(rotations: level.rotations, offsets: level.offsets)
        var seen: Set<MoireSetting> = [start]
        var queue: [MoireSetting] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let setting: MoireSetting = queue[head]
            head += 1
            text += Self.plainLine(setting) + " " + Self.plainVerdict(level, setting) + "\n"
            for move in Self.plainMoves(level, setting) {
                let next: MoireSetting = Self.plainApplied(setting, move)
                guard !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return (text, queue.count)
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

    /// The greatest common divisor of two integers' magnitudes.
    static func gcd(_ first: Int, _ second: Int) -> Int {
        var a: Int = abs(first)
        var b: Int = abs(second)
        while b != 0 {
            let rest: Int = a % b
            a = b
            b = rest
        }
        return a
    }

    // MARK: Ids

    @Test func layerIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.quad(), try F.wide()]
        for level in levels {
            var ids: Set<String> = []
            for layer in 0..<level.layerCount {
                let expected: String = "l" + String(layer)
                #expect(Sky.layerID(level, layer: layer) == expected, "\(level.id) layer \(layer)")
                #expect(Sky.layer(level, id: expected) == layer, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.layerCount, "\(level.id): one id per layer")
            #expect(Sky.layerID(level, layer: -1) == nil, "\(level.id) layer −1")
            #expect(Sky.layerID(level, layer: level.layerCount) == nil, "\(level.id) past the layers")
        }
        let small: Level = levels[0]
        let accepted: [String] = ["l0", "l1", "l2"]
        for index in 0..<accepted.count { #expect(Sky.layer(small, id: accepted[index]) == index) }
        let refused: [String] = ["l3", "l01", "l-1", "l+1", "L1", "l", "x", "", " l1", "l1 ", "ll1", "l 1", "s1"]
        for text in refused { #expect(Sky.layer(small, id: text) == nil, "\(text) is refused") }
        #expect(Sky.layer(small, id: "l0") == 0, "a locked layer keeps its id")
        let quad: Level = levels[1]
        #expect(Sky.layer(quad, id: "l3") == 3 && Sky.layer(quad, id: "l4") == nil, "four layers")
    }

    // MARK: Normal ring

    @Test func normalRingEqualsTheLiteralTable() throws {
        let expected: [(Int, Int)] = [(1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (-1, 2), (-1, 1), (-2, 1)]
        let normals: [(a: Int, b: Int)] = Sky.normals
        #expect(normals.count == 8, "eight rotations")
        #expect(Plain.normals.count == 8, "the independent table has eight entries")
        guard normals.count == 8 && Plain.normals.count == 8 else { return }
        var distinct: Set<String> = []
        for index in 0..<8 {
            let normal: (a: Int, b: Int) = normals[index]
            #expect(normal.a == expected[index].0 && normal.b == expected[index].1, "rotation \(index)")
            #expect(Plain.normals[index].0 == expected[index].0, "the independent table, rotation \(index)")
            #expect(Plain.normals[index].1 == expected[index].1, "the independent table, rotation \(index)")
            #expect(Self.gcd(normal.a, normal.b) == 1, "rotation \(index) is primitive")
            distinct.insert(String(normal.a) + "," + String(normal.b))
        }
        #expect(distinct.count == 8, "eight different normals")
    }

    // MARK: Lit points and stars

    @Test func everySettingOfSixLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxParity(), try F.cxForbidden(), try F.cxStrays(),
                               try F.tight(), try F.locked()]
        let expectedCounts: [Int] = [768, 16, 16, 16, 32, 40]
        // missing / forbidden / strays / solved (physical judgements)
        let expectedKinds: [[Int]] = [[760, 1, 6, 1], [16, 0, 0, 0], [8, 8, 0, 0], [8, 0, 8, 0], [24, 1, 5, 2],
                                      [39, 0, 0, 1]]
        let kinds: [String] = ["missing:", "forbidden:", "strays:", "solved:"]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let every: [MoireSetting] = Plain.allSettings(level)
            #expect(every.count == expectedCounts[position], "\(level.id) settings")
            #expect(Set(every).count == every.count, "\(level.id) settings are distinct")
            var count: Int = 0
            var tally: [Int] = [0, 0, 0, 0]
            for setting in every {
                count += Self.mismatches(level, setting)
                let text: String = Sky.physicalJudge(level, setting).canonicalText
                for kind in 0..<kinds.count where text.hasPrefix(kinds[kind]) { tally[kind] += 1 }
            }
            #expect(count == 0, "\(level.id): lit lists, stars, strays and judgements equal the plain evaluation")
            #expect(tally == expectedKinds[position], "\(level.id) judgement kinds")
        }
    }

    @Test func pseudoRandomSettingsOfTheWideLevelMatchTheIndependentEvaluation() throws {
        let wide: Level = try F.wide()
        #expect(wide.layerCount == 4 && wide.width == 12 && wide.height == 12, "four layers, a 12 × 12 sky")
        var generator: LCG = LCG(seed: 1)
        var count: Int = 0
        var distinct: Set<MoireSetting> = []
        for _ in 0..<200 {
            var rotations: [Int] = []
            var offsets: [Int] = []
            for layer in 0..<wide.layerCount {
                rotations.append(generator.next(8))
                offsets.append(generator.next(wide.periods[layer]))
            }
            let setting: MoireSetting = MoireSetting(rotations: rotations, offsets: offsets)
            distinct.insert(setting)
            count += Self.mismatches(wide, setting)
        }
        #expect(count == 0, "r03-g22-wide: 200 settings from the LCG (seed 1)")
        #expect(distinct.count > 100, "the sequence varies")
        for level in try F.all() {
            #expect(Self.mismatches(level, level.startSetting) == 0, "\(level.id) start")
        }
    }

    @Test func theFixtureStartAndNegativeNormalsEqualTheModel() throws {
        let small: Level = try F.fxSmall()
        let start: MoireSetting = small.startSetting
        #expect(start == Self.setting("2/1,7/0,5/3") && start.line == "2/1,7/0,5/3")
        let layer0: String = "1.0,3.0,5.0,7.0,0.1,2.1,4.1,6.1,1.2,3.2,5.2,7.2,0.3,2.3,4.3,6.3,1.4,3.4,5.4,7.4,"
            + "0.5,2.5,4.5,6.5,1.6,3.6,5.6,7.6"
        // Rotation 7, normal (−2, 1), period 3, offset 0.
        let layer1: String = "0.0,3.0,6.0,2.1,5.1,1.2,4.2,7.2,0.3,3.3,6.3,2.4,5.4,1.5,4.5,7.5,0.6,3.6,6.6"
        // Rotation 5, normal (−1, 2), period 4, offset 3.
        let layer2: String = "3.0,7.0,1.1,5.1,3.2,7.2,1.3,5.3,3.4,7.4,1.5,5.5,3.6,7.6"
        #expect(Self.texts(Sky.lit(small, start, layer: 0)) == layer0)
        #expect(Self.texts(Sky.lit(small, start, layer: 1)) == layer1, "a negative normal, rotation 7")
        #expect(Self.texts(Sky.lit(small, start, layer: 2)) == layer2, "a negative normal, rotation 5")
        let stars: [MoirePoint] = Sky.stars(small, start)
        #expect(stars == [MoirePoint(x: 3, y: 0), MoirePoint(x: 7, y: 2), MoirePoint(x: 3, y: 6)], "the start stars")
        #expect(Self.texts(stars) == "3.0,7.2,3.6")
        // Rotation 6, normal (−1, 1), period 3, offset 0.
        let rotation6: String = "0.0,3.0,6.0,1.1,4.1,7.1,2.2,5.2,0.3,3.3,6.3,1.4,4.4,7.4,2.5,5.5,0.6,3.6,6.6"
        #expect(Self.texts(Sky.lit(small, Self.setting("2/1,6/0,5/3"), layer: 1)) == rotation6, "rotation 6")
        // Rotation 7, normal (−2, 1), period 4, offset 1.
        let rotation7: String = "1.1,3.1,5.1,7.1,0.3,2.3,4.3,6.3,1.5,3.5,5.5,7.5"
        #expect(Self.texts(Sky.lit(small, Self.setting("2/1,7/0,7/1"), layer: 2)) == rotation7, "period 4")
        // Rotation 5, normal (−1, 2), period 2, offset 1.
        let rotation5: String = "1.0,3.0,5.0,7.0,1.1,3.1,5.1,7.1,1.2,3.2,5.2,7.2,1.3,3.3,5.3,7.3,1.4,3.4,5.4,7.4,"
            + "1.5,3.5,5.5,7.5,1.6,3.6,5.6,7.6"
        #expect(Self.texts(Sky.lit(small, Self.setting("5/1,7/0,5/3"), layer: 0)) == rotation5, "period 2")
        let negatives: [(line: String, layer: Int)] = [("2/1,7/0,5/3", 1), ("2/1,7/0,5/3", 2), ("2/1,6/0,5/3", 1),
                                                       ("2/1,7/0,7/1", 2), ("5/1,7/0,5/3", 0), ("6/1,6/2,6/3", 2)]
        for entry in negatives {
            let setting: MoireSetting = Self.setting(entry.line)
            let rotation: Int = setting.rotations[entry.layer]
            let offset: Int = setting.offsets[entry.layer]
            var expected: [MoirePoint] = []
            for y in 0..<small.height {
                for x in 0..<small.width {
                    let point: MoirePoint = MoirePoint(x: x, y: y)
                    let lit: Bool = Self.plainLights(small, layer: entry.layer, rotation: rotation, offset: offset,
                                                     point: point)
                    if lit { expected.append(point) }
                }
            }
            #expect(Sky.lit(small, setting, layer: entry.layer) == expected, "\(entry.line) layer \(entry.layer)")
        }
    }

    // MARK: Judgements

    @Test func namedJudgementsMatchTheIndependentEvaluation() throws {
        let small: Level = try F.fxSmall()
        let solution: MoireSetting = Self.setting("2/1,0/1,2/1")
        let solved: MoireReadout = Sky.readout(small, solution)
        #expect(solved.judgement == .solved(strays: 2))
        #expect(Self.texts(solved.stars) == "2.1,5.2,2.5,5.6", "the solution's stars")
        #expect(Self.texts(solved.strays) == "2.1,5.6", "the solution's strays")
        let litTexts: [String] = solved.lit.map { Self.texts($0) }
        let expectedLit: [String] = [
            "1.0,3.0,5.0,7.0,0.1,2.1,4.1,6.1,1.2,3.2,5.2,7.2,0.3,2.3,4.3,6.3,1.4,3.4,5.4,7.4,0.5,2.5,4.5,6.5,"
                + "1.6,3.6,5.6,7.6",
            "2.0,5.0,2.1,5.1,2.2,5.2,2.3,5.3,2.4,5.4,2.5,5.5,2.6,5.6",
            "3.0,7.0,2.1,6.1,1.2,5.2,0.3,4.3,3.4,7.4,2.5,6.5,1.6,5.6",
        ]
        #expect(litTexts == expectedLit, "the solution's lit lists")
        #expect(Sky.judge(small, small.startSetting) == .missing(MoirePoint(x: 5, y: 2)))
        #expect(Sky.judge(small, Self.setting("2/1,4/1,2/1")) == .forbidden(MoirePoint(x: 6, y: 5)))
        #expect(Sky.judge(small, Self.setting("2/1,1/0,2/1")) == .strays(count: 3))

        let parity: Level = try F.cxParity()
        #expect(Sky.physicalJudge(parity, parity.startSetting) == .missing(MoirePoint(x: 2, y: 2)))
        #expect(Sky.readout(parity, parity.startSetting).judgement == .missing(MoirePoint(x: 2, y: 2)), "physical")
        #expect(Sky.judge(parity, parity.startSetting) == .impossible, "the certified flag answers first")
        let forbidden: Level = try F.cxForbidden()
        #expect(Sky.physicalJudge(forbidden, forbidden.startSetting) == .forbidden(MoirePoint(x: 0, y: 1)))
        #expect(Sky.judge(forbidden, forbidden.startSetting) == .impossible)
        let strays: Level = try F.cxStrays()
        #expect(Sky.physicalJudge(strays, strays.startSetting) == .strays(count: 1))
        #expect(Sky.judge(strays, strays.startSetting) == .impossible)

        let tight: Level = try F.tight()
        let locked: Level = try F.locked()
        let pair: Level = try F.pair()
        let named: [(level: Level, line: String, text: String)] = [
            (small, "2/1,0/1,2/1", "solved:2"), (small, "2/1,7/0,5/3", "missing:5.2"),
            (small, "2/1,4/1,2/1", "forbidden:6.5"), (small, "2/1,1/0,2/1", "strays:3"),
            (small, "2/1,0/0,5/3", "missing:5.2"), (parity, "2/1,3/1", "missing:2.2"),
            (forbidden, "2/1,6/1", "forbidden:0.1"), (strays, "6/0,5/1", "strays:1"),
            (tight, "1/0,2/3", "solved:0"), (tight, "1/0,6/1", "solved:0"), (tight, "1/0,2/2", "missing:1.0"),
            (tight, "1/0,4/0", "forbidden:0.0"), (tight, "1/0,1/2", "strays:2"),
            (locked, "4/2,5/0,0/1", "solved:0"), (pair, "3/2,1/0", "solved:1"), (pair, "3/2,7/0", "solved:1"),
        ]
        #expect(named.count >= 8, "at least 8 fixed settings")
        for entry in named {
            let setting: MoireSetting = Self.setting(entry.line)
            let label: String = entry.level.id + " " + entry.line
            #expect(Sky.physicalJudge(entry.level, setting).canonicalText == entry.text, "\(label)")
            #expect(Plain.judgement(entry.level, setting) == entry.text, "\(label): the independent evaluation")
            #expect(Self.mismatches(entry.level, setting) == 0, "\(label)")
        }
        #expect(parity.startSetting.line == "2/1,3/1" && tight.startSetting.line == "1/0,2/2", "the start lines")
        let texts: [String] = [MoireJudgement.solved(strays: 2).canonicalText,
                               MoireJudgement.missing(MoirePoint(x: 5, y: 2)).canonicalText,
                               MoireJudgement.forbidden(MoirePoint(x: 6, y: 5)).canonicalText,
                               MoireJudgement.strays(count: 3).canonicalText, MoireJudgement.impossible.canonicalText]
        #expect(texts == ["solved:2", "missing:5.2", "forbidden:6.5", "strays:3", "impossible"])
        #expect(MoirePoint(x: 5, y: 2).text == "5.2" && MoirePoint(x: 11, y: 10).text == "11.10")
    }

    // MARK: Constraint form

    @Test func domainSizesAndSettingFromValues() throws {
        let small: Level = try F.fxSmall()
        #expect(Sky.constraintCount(small) == 3)
        #expect(Sky.domainSizes(small) == [8, 3, 8, 4])
        #expect(Sky.domainSizes(try F.cxParity()) == [8, 2])
        #expect(Sky.domainSizes(try F.cxForbidden()) == [8, 2])
        #expect(Sky.domainSizes(try F.cxStrays()) == [8, 2])
        let locked: Level = try F.locked()
        #expect(Sky.domainSizes(locked) == [8, 5], "layers 0 and 1 locked")
        let wide: Level = try F.wide()
        #expect(Sky.domainSizes(wide) == [8, 2, 8, 3, 8, 4, 8, 5])
        #expect(Sky.domainSizes(try F.tight()) == [8, 4])
        let levels: [Level] = [small, try F.cxParity(), locked, wide, try F.quad()]
        for level in levels {
            #expect(Sky.domainSizes(level) == Self.plainDomains(level), "\(level.id): the plain domain sizes")
        }
        #expect(Sky.setting(small, values: [0, 1, 2, 1]) == Self.setting("2/1,0/1,2/1"), "the solution")
        #expect(Sky.setting(small, values: [7, 0, 5, 3]) == small.startSetting, "the start")
        #expect(Sky.setting(locked, values: [0, 1]) == Self.setting("4/2,5/0,0/1"), "locked layers as stored")
        let refused: [[Int]] = [[8, 0, 0, 0], [0, 3, 0, 0], [0, 0, 8, 0], [0, 0, 0, 4], [-1, 0, 0, 0],
                                [0, -1, 0, 0]]
        for values in refused {
            #expect(Sky.setting(small, values: values) == nil, "\(values) is outside the domains")
        }
        #expect(Sky.setting(locked, values: [0, 5]) == nil, "period 5: offsets 0 … 4")
        #expect(Sky.setting(locked, values: [8, 0]) == nil, "rotations 0 … 7")
        #expect(Sky.setting(wide, values: [0, 2, 0, 0, 0, 0, 0, 0]) == nil, "period 2: offsets 0 … 1")
    }

    @Test func constraintFormEqualsTheBruteForceCheckOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxParity(), try F.cxForbidden(), try F.cxStrays(),
                               try F.tight(), try F.locked()]
        let expectedPrefixes: [Int] = [993, 25, 25, 25, 41, 49]
        let expectedRefuted: [Int] = [911, 25, 16, 16, 30, 39]
        let expectedSolutions: [Int] = [1, 0, 0, 0, 2, 1]
        let codes: [String: Int] = ["missing:": 0, "forbidden:": 1, "strays:": 2]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Sky.domainSizes(level)
            // Every prefix of a solving assignment, from the independent evaluation of every setting.
            var solutionPrefixes: Set<[Int]> = []
            var solutions: Int = 0
            for setting in Plain.allSettings(level) where Plain.judgement(level, setting).hasPrefix("solved:") {
                solutions += 1
                let values: [Int] = Self.plainValues(level, setting)
                for cut in 0...values.count { solutionPrefixes.insert(Array(values[0..<cut])) }
            }
            var prefixes: Int = 0
            var refuted: Int = 0
            var different: Int = 0
            var unsound: Int = 0
            var unreported: Int = 0
            var inexact: Int = 0
            for cut in 0...sizes.count {
                for prefix in Self.vectors(sizes, length: cut) {
                    prefixes += 1
                    let first: Int? = Sky.firstViolation(level, prefix: prefix)
                    let flags: [Bool] = Self.bruteFlags(level, prefix: prefix)
                    if first != Self.bruteFirst(flags) { different += 1 }
                    if first != nil { refuted += 1 }
                    for constraint in 0..<3 {
                        let violated: Bool = Sky.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Sky.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    // Refuted correctly: no solving assignment extends a refuted prefix.
                    if first != nil && solutionPrefixes.contains(prefix) { unsound += 1 }
                    guard cut == sizes.count else { continue }
                    let setting: MoireSetting = Self.plainSetting(level, values: prefix)
                    if Sky.setting(level, values: prefix) != setting { different += 1 }
                    let text: String = Plain.judgement(level, setting)
                    if (first == nil) != text.hasPrefix("solved:") { inexact += 1 }
                    for (kind, code) in codes where text.hasPrefix(kind) && first != code { inexact += 1 }
                }
            }
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(refuted == expectedRefuted[position], "\(level.id) refuted prefixes")
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check written here")
            #expect(inexact == 0, "\(level.id): nil exactly when solved; 0, 1, 2 for missing, forbidden, strays")
            #expect(unsound == 0, "\(level.id): no prefix of a solution is refuted")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func noPrefixOfASolutionIsRefuted() throws {
        let levels: [Level] = [try F.fxSmall(), try F.tight(), try F.locked(), try F.pair(), try F.trio(),
                               try F.quad()]
        let expectedSolutions: [Int] = [1, 2, 1, 2, 3, 2]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            var refuted: Int = 0
            var solving: Int = 0
            for setting in Plain.allSettings(level) where Plain.judgement(level, setting).hasPrefix("solved:") {
                solving += 1
                let values: [Int] = Self.plainValues(level, setting)
                for cut in 0...values.count where Sky.firstViolation(level, prefix: Array(values[0..<cut])) != nil {
                    refuted += 1
                }
            }
            #expect(solving == expectedSolutions[position], "\(level.id) solutions")
            #expect(refuted == 0, "\(level.id): \(solving) solutions, no prefix refuted")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Sky.firstViolation(small, prefix: []) == nil, "the locked layer lights both targets")
        #expect(Sky.firstViolation(small, prefix: [0]) == nil, "layer 1 is not decided by its rotation alone")
        #expect(Sky.firstViolation(small, prefix: [0, 1]) == nil)
        #expect(Sky.firstViolation(small, prefix: [7, 0]) == 0, "the start's layer 1 misses a target")
        #expect(Sky.firstViolation(small, prefix: [7, 0, 5]) == 0)
        #expect(Sky.firstViolation(small, prefix: [0, 1, 2]) == nil)
        #expect(Sky.firstViolation(small, prefix: [0, 1, 2, 1]) == nil, "the solution")
        #expect(Sky.firstViolation(small, prefix: [7, 0, 5, 3]) == 0, "the start: missing:5.2")
        #expect(Sky.firstViolation(small, prefix: [4, 1, 2, 1]) == 1, "forbidden:6.5")
        #expect(Sky.firstViolation(small, prefix: [1, 0, 2, 1]) == 2, "strays:3")
        #expect(Sky.violates(small, prefix: [4, 1, 2, 1], constraint: 1))
        #expect(!Sky.violates(small, prefix: [4, 1, 2, 1], constraint: 0), "every target is a star")
        #expect(Sky.violates(small, prefix: [1, 0, 2, 1], constraint: 2))
        #expect(!Sky.violates(small, prefix: [1, 0, 2, 1], constraint: 1))
        #expect(Sky.firstViolation(small, prefix: [0, 1, 2, 1, 0]) == nil, "a prefix too long violates nothing")
        #expect(Sky.firstViolation(small, prefix: [0, 3]) == nil, "a value outside 0 … 2 violates nothing")
        #expect(Sky.firstViolation(small, prefix: [8]) == nil, "a rotation 8 violates nothing")
        #expect(!Sky.violates(small, prefix: [7, 0, 5, 3], constraint: 3), "no constraint 3")
        #expect(!Sky.violates(small, prefix: [7, 0, 5, 3], constraint: -1), "no constraint −1")
        #expect(Sky.firstViolation(try F.cxParity(), prefix: []) == 0, "the locked layer misses the target")
        let forbidden: Level = try F.cxForbidden()
        #expect(Sky.firstViolation(forbidden, prefix: []) == nil)
        #expect(Sky.firstViolation(forbidden, prefix: [6, 1]) == 1, "the start: forbidden:0.1")
        #expect(Sky.violates(forbidden, prefix: [6, 1], constraint: 2), "its star 0.1 is a stray too")
        #expect(Sky.firstViolation(try F.cxStrays(), prefix: [5, 1]) == 2, "the start: strays:1")
        let locked: Level = try F.locked()
        #expect(Sky.firstViolation(locked, prefix: []) == nil)
        #expect(Sky.firstViolation(locked, prefix: [0, 1]) == nil, "4/2,5/0,0/1 solves")
        let tight: Level = try F.tight()
        #expect(Sky.firstViolation(tight, prefix: [2, 3]) == nil, "1/0,2/3 solves")
        #expect(Sky.firstViolation(tight, prefix: [4, 0]) == 1, "1/0,4/0 forbidden:0.0")
        #expect(Sky.violates(tight, prefix: [4, 0], constraint: 2))
    }

    // MARK: Moves

    @Test func movesAtTheFixtureStart() throws {
        let small: Level = try F.fxSmall()
        let start: MoireSetting = small.startSetting
        let moves: [MoireDialEdit] = Sky.moves(small, start)
        var expected: [MoireDialEdit] = []
        for value in 0...6 { expected.append(MoireDialEdit(layer: 1, dial: .rotation, value: value)) }
        for value in [1, 2] { expected.append(MoireDialEdit(layer: 1, dial: .offset, value: value)) }
        for value in [0, 1, 2, 3, 4, 6, 7] { expected.append(MoireDialEdit(layer: 2, dial: .rotation, value: value)) }
        for value in [0, 1, 2] { expected.append(MoireDialEdit(layer: 2, dial: .offset, value: value)) }
        #expect(moves.count == 19)
        #expect(moves == expected, "l1 r0 … r6, l1 o1, o2, l2 r0 … r4, r6, r7, l2 o0, o1, o2")
        let locked: Level = try F.locked()
        let lockedMoves: [MoireDialEdit] = Sky.moves(locked, locked.startSetting)
        #expect(lockedMoves.count == 11, "layer 2: 7 rotations and 4 offsets")
        var lockedLayers: Set<Int> = []
        for move in lockedMoves { lockedLayers.insert(move.layer) }
        #expect(lockedLayers == [2], "the locked layers 0 and 1 have no edit")
        let wide: Level = try F.wide()
        #expect(Sky.moves(wide, wide.startSetting).count == 38, "4 · 7 rotations and 1 + 2 + 3 + 4 offsets")
        let refused: [(edit: MoireDialEdit, label: String)] = [
            (MoireDialEdit(layer: 3, dial: .rotation, value: 0), "layer 3"),
            (MoireDialEdit(layer: -1, dial: .rotation, value: 0), "layer −1"),
            (MoireDialEdit(layer: 1, dial: .rotation, value: 8), "rotation 8"),
            (MoireDialEdit(layer: 1, dial: .rotation, value: -1), "rotation −1"),
            (MoireDialEdit(layer: 1, dial: .offset, value: 3), "offset 3 on period 3"),
            (MoireDialEdit(layer: 1, dial: .offset, value: -1), "offset −1"),
            (MoireDialEdit(layer: 0, dial: .rotation, value: 0), "the locked layer 0"),
            (MoireDialEdit(layer: 0, dial: .offset, value: 0), "the locked layer 0's offset"),
            (MoireDialEdit(layer: 1, dial: .rotation, value: 7), "the current rotation"),
            (MoireDialEdit(layer: 2, dial: .offset, value: 3), "the current offset"),
        ]
        for entry in refused { #expect(Sky.applied(small, start, entry.edit) == nil, "\(entry.label)") }
        let lockedEdit: MoireDialEdit = MoireDialEdit(layer: 1, dial: .offset, value: 1)
        #expect(Sky.applied(locked, locked.startSetting, lockedEdit) == nil, "a locked layer")
        let turned: MoireSetting? = Sky.applied(small, start, MoireDialEdit(layer: 2, dial: .rotation, value: 2))
        #expect(turned == Self.setting("2/1,7/0,2/3"), "a rotation edit keeps the offset 3")
        let shifted: MoireSetting? = Sky.applied(small, start, MoireDialEdit(layer: 1, dial: .offset, value: 1))
        #expect(shifted == Self.setting("2/1,7/1,5/3"), "an offset edit keeps the rotation")
        // The 4-edit witness.
        let one: MoireSetting? = Sky.applied(small, start, MoireDialEdit(layer: 1, dial: .rotation, value: 0))
        #expect(one == Self.setting("2/1,0/0,5/3"))
        guard let first = one else { return }
        let two: MoireSetting? = Sky.applied(small, first, MoireDialEdit(layer: 1, dial: .offset, value: 1))
        guard let second = two else { return }
        let three: MoireSetting? = Sky.applied(small, second, MoireDialEdit(layer: 2, dial: .rotation, value: 2))
        guard let third = three else { return }
        let four: MoireSetting? = Sky.applied(small, third, MoireDialEdit(layer: 2, dial: .offset, value: 1))
        #expect(four == Self.setting("2/1,0/1,2/1"), "four edits reach the solution")
        let back: MoireSetting? = Sky.applied(small, first, MoireDialEdit(layer: 1, dial: .rotation, value: 7))
        #expect(back == start, "setting it back restores the start")
    }

    @Test func movesAndAppliedEqualThePlainRuleOnEverySetting() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxParity(), try F.tight(), try F.locked()]
        for level in levels {
            let every: [MoireSetting] = Plain.allSettings(level)
            #expect(!every.isEmpty, "\(level.id) is enumerated")
            var different: Int = 0
            for setting in every {
                let plain: [MoireDialEdit] = Self.plainMoves(level, setting)
                let moves: [MoireDialEdit] = Sky.moves(level, setting)
                if moves != plain {
                    different += 1
                    continue
                }
                for edit in moves where Sky.applied(level, setting, edit) != Self.plainApplied(setting, edit) {
                    different += 1
                }
            }
            #expect(different == 0, "\(level.id): moves and applied equal the plain edits")
        }
    }

    // MARK: Malformed settings (contract §Malformed settings)

    @Test func malformedSettingsNeverTrap() throws {
        let small: Level = try F.fxSmall()
        let solution: MoireSetting = Self.setting("2/1,0/1,2/1")
        let missing: MoireJudgement = .missing(MoirePoint(x: 5, y: 2))
        let solved: MoireReadout = Sky.readout(small, solution)
        let dark: Reading = (lit: [[], [], []], stars: [], strays: [], judgement: missing)
        let layer0: [MoirePoint] = Sky.lit(small, small.startSetting, layer: 0)
        let onlyLayer0: Reading = (lit: [layer0, [], []], stars: [], strays: [], judgement: missing)
        let outerLayers: [[MoirePoint]] = [Sky.lit(small, solution, layer: 0), [], Sky.lit(small, solution, layer: 2)]
        let darkLayer1: Reading = (lit: outerLayers, stars: [], strays: [], judgement: missing)
        let asSolution: Reading = (lit: solved.lit, stars: solved.stars, strays: solved.strays,
                                   judgement: solved.judgement)
        // Each malformed setting and the reading it gives: a missing layer or a rotation outside 0 … 7 lights
        // nothing, an offset is taken through RingTurns.wrapped, extra entries are ignored.
        let cases: [(odd: MoireSetting, expected: Reading, label: String)] = [
            (MoireSetting(rotations: [], offsets: []), dark, "length 0"),
            (MoireSetting(rotations: [2], offsets: [1]), onlyLayer0, "length 1"),
            (MoireSetting(rotations: [2, 0, 2, 3, 3], offsets: [1, 1, 1, 0, 0]), asSolution, "length 5"),
            (MoireSetting(rotations: [2, -1, 2], offsets: [1, 1, 1]), darkLayer1, "rotation −1"),
            (MoireSetting(rotations: [2, 9, 2], offsets: [1, 1, 1]), darkLayer1, "rotation 9"),
            (MoireSetting(rotations: [2, 8, 2], offsets: [1, 1, 1]), darkLayer1, "rotation 8"),
            (MoireSetting(rotations: [2, 0, 2], offsets: [1, -2, 9]), asSolution, "offsets −2 and 9 wrap to 1 and 1"),
        ]
        #expect(solved.judgement == .solved(strays: 2), "the solution's reading")
        for entry in cases {
            let odd: MoireSetting = entry.odd
            let readout: MoireReadout = Sky.readout(small, odd)
            #expect(readout.lit == entry.expected.lit, "\(entry.label): readout lit lists")
            #expect(readout.stars == entry.expected.stars, "\(entry.label): readout stars")
            #expect(readout.strays == entry.expected.strays, "\(entry.label): readout strays")
            #expect(readout.judgement == entry.expected.judgement, "\(entry.label): readout judgement")
            for layer in 0..<3 {
                #expect(Sky.lit(small, odd, layer: layer) == entry.expected.lit[layer], "\(entry.label) l\(layer)")
                #expect(!Sky.describe(small, odd, layer: layer).isEmpty, "\(entry.label) l\(layer) described")
            }
            #expect(Sky.stars(small, odd) == entry.expected.stars, "\(entry.label): stars")
            #expect(Sky.judge(small, odd) == entry.expected.judgement, "\(entry.label): judge")
            #expect(Sky.physicalJudge(small, odd) == entry.expected.judgement, "\(entry.label): physicalJudge")
            #expect(Sky.readoutHash(small, odd).count == 64, "\(entry.label): a hash")
            #expect(Sky.describe(small, odd, layer: 3).isEmpty, "\(entry.label): no layer 3")
            #expect(Sky.describe(small, odd, layer: -1).isEmpty, "\(entry.label): no layer −1")
            #expect(!Sky.describe(small, odd, point: MoirePoint(x: 0, y: 0)).isEmpty, "\(entry.label): 0.0")
            #expect(Sky.describe(small, odd, point: MoirePoint(x: 8, y: 0)).isEmpty, "\(entry.label): 8.0")
        }
        // Unequal list lengths: no fixed reading is asserted, only that nothing traps.
        let uneven: [MoireSetting] = [MoireSetting(rotations: [2, 0, 2], offsets: [1]),
                                      MoireSetting(rotations: [2], offsets: [1, 1, 1, 1, 1]),
                                      MoireSetting(rotations: [-1, -1, -1, -1, -1], offsets: [9, 9, 9, 9, 9])]
        for odd in uneven {
            #expect(Sky.readout(small, odd).lit.count == 3, "\(odd.rotations) / \(odd.offsets): three layers")
            #expect(Sky.readoutHash(small, odd).count == 64)
            _ = Sky.stars(small, odd)
            _ = Sky.judge(small, odd)
            _ = Sky.physicalJudge(small, odd)
            for layer in 0..<3 { _ = Sky.lit(small, odd, layer: layer) }
            #expect(Sky.describe(small, odd, layer: 3).isEmpty)
            #expect(!Sky.describe(small, odd, point: MoirePoint(x: 3, y: 0)).isEmpty)
        }
        let certified: Level = try F.cxParity()
        #expect(Sky.judge(certified, MoireSetting(rotations: [], offsets: [])) == .impossible, "certified")
        #expect(Sky.physicalJudge(certified, MoireSetting(rotations: [], offsets: [])) == .missing(
            MoirePoint(x: 2, y: 2)), "a dark sky misses the target")
    }

    // MARK: Hashes

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let solution: MoireSetting = Self.setting("2/1,0/1,2/1")
        #expect(Self.plainReadoutText(small, solution) == Self.solutionText, "the independent text")
        let start: String = Sky.readoutHash(small, small.startSetting)
        let solved: String = Sky.readoutHash(small, solution)
        let briefHash: String = StableHash.sha256Hex(Array(Self.solutionText.utf8))
        #expect(solved == briefHash, "the hash of the model's solution text (the format check)")
        let startText: String = Self.plainReadoutText(small, small.startSetting)
        #expect(startText.hasSuffix("\nstars 3.0,7.2,3.6\nstrays 3.0,7.2,3.6\njudgement missing:5.2\n"))
        #expect(start == StableHash.sha256Hex(Array(startText.utf8)), "the hash of the independent start text")
        #expect(start.count == 64 && solved.count == 64 && start != solved)
        let levels: [Level] = [small, try F.cxParity(), try F.cxForbidden(), try F.cxStrays(), try F.tight()]
        for level in levels {
            var different: Int = 0
            for setting in Plain.allSettings(level) {
                let plain: String = Self.plainReadoutText(level, setting)
                if Sky.readoutHash(level, setting) != StableHash.sha256Hex(Array(plain.utf8)) { different += 1 }
            }
            #expect(different == 0, "\(level.id): every readout hash equals the independent text's")
        }
        let parity: Level = try F.cxParity()
        let parityText: String = Self.plainReadoutText(parity, parity.startSetting)
        #expect(parityText.hasSuffix("\njudgement missing:2.2\n"), "the readout hash uses the physical judgement")
        #expect(Sky.readoutHash(parity, parity.startSetting) == StableHash.sha256Hex(Array(parityText.utf8)))
        checkPin("readout r03-g22-fx-small 2/1,7/0,5/3", start, Self.pinnedStartReadout)
        checkPin("readout r03-g22-fx-small 2/1,0/1,2/1", solved, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, states: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.states == 768, "768 reachable settings")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("2/1,7/0,5/3 missing:5.2\n2/1,0/0,5/3 missing:5.2\n"), "the start, then l1 r0")
        #expect(text.contains("\n2/1,0/1,2/1 solved:2\n"), "the solution is reached")

        let levels: [Level] = [small, try F.cxParity(), try F.cxForbidden(), try F.cxStrays(), try F.pair(),
                               try F.trio(), try F.quad(), try F.locked(), try F.tight()]
        let reachable: [Int] = [768, 16, 16, 16, 32, 960, 768, 40, 32]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, states: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.states == reachable[index], "\(level.id) reachable settings")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            let digest: String? = Sky.judgementDigest(level)
            #expect(digest == expected, "\(level.id): the digest hashes the independent text")
            #expect(digest?.count == 64, "\(level.id) digest")
            checkPin("digest " + level.id, digest ?? "nil", Self.pinnedDigests[level.id] ?? "RECORD")
        }
        let parityText: String = Self.plainDigestText(try F.cxParity(), limit: 4_096)?.text ?? ""
        var certifiedLines: Int = 0
        for line in parityText.split(separator: "\n") where line.hasSuffix(" impossible") { certifiedLines += 1 }
        #expect(certifiedLines == 16, "the certified verdict on all sixteen settings")
        #expect(parityText.hasPrefix("2/1,3/1 impossible\n"), "the start first")
        #expect(Sky.judgementDigest(try F.wide()) == nil, "wide: 491,520 settings")
    }

    // MARK: Descriptions

    @Test func descriptionsNamePeriodsRotationsOffsetsLocksStarsAndStrays() throws {
        let small: Level = try F.fxSmall()
        let start: MoireSetting = small.startSetting
        // Layer 1: period 3, rotation 7 with normal (−2, 1), offset 0, free, 19 lit points.
        let layer1: [Int] = Self.numbers(Sky.describe(small, start, layer: 1))
        for value in [1, 3, 7, 2, 0, 19] { #expect(layer1.contains(value), "layer 1 names \(value)") }
        // Layer 2: period 4, rotation 5 with normal (−1, 2), offset 3, free, 14 lit points.
        let layer2: [Int] = Self.numbers(Sky.describe(small, start, layer: 2))
        for value in [2, 4, 5, 1, 3, 14] { #expect(layer2.contains(value), "layer 2 names \(value)") }
        // Layer 0: period 2, rotation 2 with normal (1, 1), offset 1, locked, 28 lit points.
        let layer0Text: String = Sky.describe(small, start, layer: 0)
        let layer0: [Int] = Self.numbers(layer0Text)
        for value in [0, 2, 1, 28] { #expect(layer0.contains(value), "layer 0 names \(value)") }
        #expect(layer0Text.lowercased().contains("lock"), "\(layer0Text): the lock is named")
        #expect(Sky.describe(small, start, layer: 3) == "" && Sky.describe(small, start, layer: -1) == "")
        let outside: [MoirePoint] = [MoirePoint(x: -1, y: 0), MoirePoint(x: 8, y: 0), MoirePoint(x: 0, y: 7),
                                     MoirePoint(x: 0, y: -1)]
        for point in outside { #expect(Sky.describe(small, start, point: point) == "", "\(point.text) is outside") }
        // (3, 0) is a star and a stray of the start, lit by all three layers.
        let star: String = Sky.describe(small, start, point: MoirePoint(x: 3, y: 0))
        let starLower: String = star.lowercased()
        #expect(starLower.contains("star") && starLower.contains("stray"), "\(star)")
        let starNumbers: [Int] = Self.numbers(star)
        for value in [3, 0, 1, 2] { #expect(starNumbers.contains(value), "\(star) names \(value)") }
        let target: String = Sky.describe(small, start, point: MoirePoint(x: 5, y: 2)).lowercased()
        #expect(target.contains("target"), "\(target)")
        let forbidden: String = Sky.describe(small, start, point: MoirePoint(x: 6, y: 5)).lowercased()
        #expect(forbidden.contains("forbidden"), "\(forbidden)")

        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white",
                                 "black", "gold", "silver", "amber", "violet", "pink", "grey", "gray"]
        for level in try F.all() {
            var texts: [String] = []
            var zeroRotations: [Int] = level.rotations
            var zeroOffsets: [Int] = level.offsets
            for layer in Self.plainFree(level) {
                zeroRotations[layer] = 0
                zeroOffsets[layer] = 0
            }
            let settings: [MoireSetting] = [level.startSetting,
                                            MoireSetting(rotations: zeroRotations, offsets: zeroOffsets)]
            for setting in settings {
                let stars: Set<MoirePoint> = Set(Plain.stars(level, setting))
                for layer in 0..<level.layerCount {
                    let text: String = Sky.describe(level, setting, layer: layer)
                    let found: [Int] = Self.numbers(text)
                    let rotation: Int = setting.rotations[layer]
                    let normal: (Int, Int) = Plain.normals[rotation]
                    let count: Int = Plain.lit(level, setting, layer: layer).count
                    #expect(found.contains(layer), "\(level.id) l\(layer): its index")
                    #expect(found.contains(level.periods[layer]), "\(level.id) l\(layer): its period")
                    #expect(found.contains(rotation), "\(level.id) l\(layer): its rotation")
                    #expect(found.contains(abs(normal.0)) && found.contains(abs(normal.1)), "\(level.id) l\(layer)")
                    #expect(found.contains(setting.offsets[layer]), "\(level.id) l\(layer): its offset")
                    #expect(found.contains(count), "\(level.id) l\(layer): its \(count) lit points")
                    if level.locked.contains(layer) {
                        #expect(text.lowercased().contains("lock"), "\(level.id) l\(layer): locked")
                    }
                    texts.append(text)
                }
                for y in 0..<level.height {
                    for x in 0..<level.width {
                        let point: MoirePoint = MoirePoint(x: x, y: y)
                        let text: String = Sky.describe(level, setting, point: point)
                        let lower: String = text.lowercased()
                        let found: [Int] = Self.numbers(text)
                        #expect(found.contains(x) && found.contains(y), "\(level.id) \(point.text): its place")
                        for layer in 0..<level.layerCount
                        where Plain.lit(level, setting, layer: layer).contains(point) {
                            #expect(found.contains(layer), "\(level.id) \(point.text): lit by l\(layer)")
                        }
                        let isTarget: Bool = level.targets.contains(point)
                        if isTarget { #expect(lower.contains("target"), "\(level.id) \(point.text)") }
                        if level.forbidden.contains(point) {
                            #expect(lower.contains("forbidden"), "\(level.id) \(point.text)")
                        }
                        if stars.contains(point) { #expect(lower.contains("star"), "\(level.id) \(point.text)") }
                        if stars.contains(point) && !isTarget {
                            #expect(lower.contains("stray"), "\(level.id) \(point.text)")
                        }
                        texts.append(text)
                    }
                }
            }
            for text in texts {
                // Whole words only: a colour word inside a longer word ("anchored" contains "red") does not count.
                let found: [String] = Self.words(text.lowercased())
                for colour in colours where found.contains(colour) {
                    Issue.record("\(level.id): the colour word \(colour) in \(text)")
                }
            }
        }
    }
}
