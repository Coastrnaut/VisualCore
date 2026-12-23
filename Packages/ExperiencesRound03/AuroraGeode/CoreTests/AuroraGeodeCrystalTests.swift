// AuroraGeodeCrystalTests — feature R03-G23-01 T-R03G2301-009 (US3; contract §Game, §Constraint form, §Malformed
// settings, §Texts; data-model.md §Crystal, §Judgement). The source ids; the compass ring and the facets; the interior;
// every band's exits, the aurora and the judgement against the independent evaluation of `AuroraGeodeReference` (a
// literal compass table, literal facet triples, hand-written fractions and its own non-negative modulo) on every
// setting of the fixture, the three counterexamples, r03-g23-solo, r03-g23-locked, r03-g23-bevels and r03-g23-tight
// and on 200 settings of r03-g23-wide; the named judgements; the prefix-sound constraint form (equal to a brute-force
// check written in this file on every prefix, and sound against every solution); the moves and their application;
// malformed settings; the readout hash; the judgement digest and the descriptions.
//
// Predictions of the independent model (research S7, .autonomy/private/lead-scripts/g2301, 2026-12-23):
// - r03-g23-fx-small: facets 0, 2, 4, 5, 6, 7; interior 10 points; start 3.3/2,3.1/5 with bands
//   0.0:2;0.1:2;0.2:2;1.0:5;1.1:5+6;1.2:6+7, aurora N 7, SW 3, S 6, SE 4, judgement dark:4.1, 23 moves; solution
//   3.1/3,2.1/5 with bands 0.0:2;0.1:2+4;0.2:5;1.0:5;1.1:5;1.2:5+6 (two corner spills). Physical judgements over its
//   5,760 settings: 5,736 dark, 22 stray, 2 solved.
// - Prefixes / refuted prefixes / solutions of the constraint form: fx-small 7,129 / 7,046 / 2; cx-opposite and
//   cx-spill 89 / 80 / 0 each; cx-collide 7,129 / 6,931 / 0; solo and locked 161 / 151 / 1 each; plain 5,841 / 5,812 /
//   2; bevels 193 / 183 / 1; tight 81 / 71 / 1.
// - Reachable settings: fx-small 5,760, cx-opposite 80, cx-spill 80, cx-collide 5,760, solo 152, locked 144, plain
//   4,608, bevels 184, tight 72; r03-g23-wide has no judgement digest (more than 8,192 settings).
// - Readout hashes (research S7): fixture start 8c06f581…2a7f2eaf, solution c2156876…db7227e8.
//
// Pinning rule (tasks.md): a pinned value "RECORD" records an Issue through `checkPin`; the lead pins the value after
// two agreeing host runs, each compared with the prediction of research S7. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodeCrystalTests {
    typealias Level = AuroraGeodeLevel
    typealias Crystal = AuroraGeodeCrystal
    typealias F = AuroraGeodeFixtures
    typealias Ref = AuroraGeodeReference
    typealias Setting = AuroraGeodeSetting
    typealias Source = AuroraGeodeSource
    typealias Edit = AuroraGeodeEdit

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g23-fx-small start (3.3/2,3.1/5). "RECORD" until the lead pins the value
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "8c06f5818a039aed26f67962ec1b307a3c4c7bf38162cdebf48d3fb32a7f2eaf"

    /// The pinned readout hash of the r03-g23-fx-small solution (3.1/3,2.1/5). "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "c21568769c04683684a0c192c94e73307aa98ca6c618055bf0f24fe2db7227e8"

    /// The pinned judgement digests of every fixed level but r03-g23-wide, by level id. "RECORD" likewise.
    static let pinnedDigests: [String: String] = [
        "r03-g23-fx-small":
            "5f24bf9cda607a65ad32937deb90b3c5b962d797ae7b7644e6b6fbfabe8055a3",
        "r03-g23-cx-opposite":
            "cb6097cb71d19ec4e806a30970c4a80e3209615363dd3d1787ce6f5e69f6700d",
        "r03-g23-cx-spill":
            "cec61f1b0e20eeb5ff35d22acd9558c8cbdb24de73972412b221f50ad0b1e96b",
        "r03-g23-cx-collide":
            "c14fad1759a5e925e59b91e54f9276b9b3b1d70f535a2f3d43d193a6444d7bbb",
        "r03-g23-solo":
            "083d1f85da156759892c4d8f522b3794891ea99b725cc71ccd5dc54736419910",
        "r03-g23-locked":
            "47afadcb4e215e733e0d1c50ff6225ccc42b10bb35def72f31484bff9d9a3068",
        "r03-g23-plain":
            "439ac311cfb8e56c88ff4dda25e3969e6f9c313d6032bbebd50fb11eeba85ec6",
        "r03-g23-bevels":
            "319f23b12cda7cebdae6d82ad3d54600f86ca1e4935d5e080dc0052f7174db63",
        "r03-g23-tight":
            "36bcada51bffd6925b4e0e813e9d4398fc10ca52ca663b1e9a5fc5688ebe34b0",
    ]

    /// The readout text of the fixture's solution 3.1/3,2.1/5, exactly as the independent model prints it.
    static let solutionText: String = "crystal 5 4 cuts 0,0,2,2\n"
        + "facets 0:1,0,5;2:0,1,4;4:-1,0,0;5:-1,-1,-2;6:0,-1,0;7:1,-1,3\n"
        + "sources 0:3.1/3;1:2.1/5\n"
        + "bands 0.0:2;0.1:2+4;0.2:5;1.0:5;1.1:5;1.2:5+6\n"
        + "aurora 0:0;2:3;4:2;5:7;6:4;7:0\n"
        + "targets 0:0;2:3;4:2;5:7;6:4;7:0\n"
        + "judgement solved\n"

    /// The readout text of the fixture's start 3.3/2,3.1/5, exactly as the independent model prints it.
    static let startText: String = "crystal 5 4 cuts 0,0,2,2\n"
        + "facets 0:1,0,5;2:0,1,4;4:-1,0,0;5:-1,-1,-2;6:0,-1,0;7:1,-1,3\n"
        + "sources 0:3.3/2;1:3.1/5\n"
        + "bands 0.0:2;0.1:2;0.2:2;1.0:5;1.1:5+6;1.2:6+7\n"
        + "aurora 0:0;2:7;4:0;5:3;6:6;7:4\n"
        + "targets 0:0;2:3;4:2;5:7;6:4;7:0\n"
        + "judgement dark:4.1\n"

    /// The compass abbreviations by index (data-model.md: E, NE, N, NW, W, SW, S, SE).
    static let compassNames: [String] = ["E", "NE", "N", "NW", "W", "SW", "S", "SE"]

    /// The compass names written out by index, lower case.
    static let compassWords: [String] = ["east", "northeast", "north", "northwest", "west", "southwest", "south",
                                         "southeast"]

    // MARK: Independent helpers

    /// The setting written as `line` ("x.y/aim,x.y/aim").
    static func setting(_ line: String) -> Setting {
        F.setting(line)
    }

    /// The band exits of a readout written as the readout hash's `bands` body: "<i>.<b>:<facets joined by +>" joined
    /// by ";".
    static func bandsText(_ exits: [[[Int]]]) -> String {
        var parts: [String] = []
        for source in 0..<exits.count {
            for band in 0..<exits[source].count {
                let facets: [String] = exits[source][band].map { String($0) }
                parts.append(String(source) + "." + String(band) + ":" + facets.joined(separator: "+"))
            }
        }
        return parts.joined(separator: ";")
    }

    /// The free sources of `level` written here: every source 0 ..< n not in `locked`, in order.
    static func plainFree(_ level: Level) -> [Int] {
        var free: [Int] = []
        for source in 0..<level.sourceX.count where !level.locked.contains(source) { free.append(source) }
        return free
    }

    /// The domain sizes written here: per free source 8 aims, then the interior count.
    static func plainDomains(_ level: Level) -> [Int] {
        let count: Int = Ref.interior(level).count
        var sizes: [Int] = []
        for _ in Self.plainFree(level) {
            sizes.append(8)
            sizes.append(count)
        }
        return sizes
    }

    /// The stored sources of `level`, written here from its lists.
    static func plainStart(_ level: Level) -> [Source] {
        var sources: [Source] = []
        for index in 0..<level.sourceX.count {
            sources.append(Source(x: level.sourceX[index], y: level.sourceY[index], aim: level.aims[index]))
        }
        return sources
    }

    /// The setting of in-domain `values` written here: free sources from the values in pairs (aim, interior index),
    /// the rest as stored; also the decided sources (locked ones, and free ones with both values present).
    static func plainDecided(_ level: Level, values: [Int]) -> (setting: Setting, decided: [Int]) {
        let interior: [GridPoint] = Ref.interior(level)
        var sources: [Source] = Self.plainStart(level)
        var decided: [Int] = level.locked
        let free: [Int] = Self.plainFree(level)
        for index in 0..<free.count where 2 * index + 1 < values.count {
            let position: Int = values[2 * index + 1]
            guard position >= 0 && position < interior.count else { continue }
            let point: GridPoint = interior[position]
            sources[free[index]] = Source(x: point.x, y: point.y, aim: values[2 * index])
            decided.append(free[index])
        }
        return (Setting(sources: sources), decided)
    }

    /// The raw values of a well-formed `setting` in domain order (per free source its aim, then its interior index).
    static func plainValues(_ level: Level, _ setting: Setting) -> [Int] {
        let interior: [GridPoint] = Ref.interior(level)
        var values: [Int] = []
        for source in Self.plainFree(level) {
            let held: Source = setting.sources[source]
            values.append(held.aim)
            var index: Int = -1
            for position in 0..<interior.count where interior[position].x == held.x && interior[position].y == held.y {
                index = position
            }
            values.append(index)
        }
        return values
    }

    /// The direction of band `band` of a source aimed `aim`, written with a hand-written non-negative modulo.
    static func plainDirection(aim: Int, band: Int) -> Int {
        let value: Int = aim + band - 1
        return ((value % 8) + 8) % 8
    }

    /// True when two of the sources `indices` of `setting` share a point.
    static func plainCollision(_ setting: Setting, _ indices: [Int]) -> Bool {
        var seen: Set<String> = []
        for index in indices {
            let source: Source = setting.sources[index]
            let key: String = String(source.x) + "," + String(source.y)
            if seen.contains(key) { return true }
            seen.insert(key)
        }
        return false
    }

    /// The brute-force constraint flags [0, 1, 2] of `prefix`, written from contract §Constraint form: a prefix too
    /// long or with a value outside its domain violates nothing; constraint 0 when two decided sources share a point;
    /// constraint 2 when a decided source sends a band to a facet whose target lacks that band; constraint 1 only on a
    /// full prefix, when a target band is not received.
    static func bruteFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        let none: [Bool] = [false, false, false]
        let sizes: [Int] = Self.plainDomains(level)
        if prefix.count > sizes.count { return none }
        for index in 0..<prefix.count where prefix[index] < 0 || prefix[index] >= sizes[index] { return none }
        let state: (setting: Setting, decided: [Int]) = Self.plainDecided(level, values: prefix)
        let collision: Bool = Self.plainCollision(state.setting, state.decided)
        var stray: Bool = false
        for index in state.decided {
            let source: Source = state.setting.sources[index]
            for band in 0..<3 {
                let direction: Int = Self.plainDirection(aim: source.aim, band: band)
                for facet in Ref.exits(level, x: source.x, y: source.y, direction: direction)
                where (level.targets[facet] >> band) & 1 == 0 {
                    stray = true
                }
            }
        }
        var dark: Bool = false
        if prefix.count == sizes.count {
            let aurora: [Int] = Ref.aurora(level, state.setting)
            for facet in 0..<8 {
                for band in 0..<3 where (level.targets[facet] >> band) & 1 == 1 && (aurora[facet] >> band) & 1 == 0 {
                    dark = true
                }
            }
        }
        return [collision, dark, stray]
    }

    /// The first violated constraint of the brute-force flags, nil when none.
    static func bruteFirst(_ flags: [Bool]) -> Int? {
        for constraint in 0..<flags.count where flags[constraint] { return constraint }
        return nil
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

    /// The moves written here: every free source in order, turns to aims 0 … 7 (the current one skipped), then steps
    /// along the literal compass to an interior point no other source holds.
    static func plainMoves(_ level: Level, _ setting: Setting) -> [Edit] {
        var moves: [Edit] = []
        for source in Self.plainFree(level) {
            let held: Source = setting.sources[source]
            for aim in 0..<8 where aim != held.aim { moves.append(Edit(source: source, kind: .turn, direction: aim)) }
            for direction in 0..<8 {
                let x: Int = held.x + Ref.compass[direction].dx
                let y: Int = held.y + Ref.compass[direction].dy
                guard Ref.isInterior(level, x: x, y: y) else { continue }
                var occupied: Bool = false
                for other in setting.sources where other.x == x && other.y == y { occupied = true }
                if !occupied { moves.append(Edit(source: source, kind: .step, direction: direction)) }
            }
        }
        return moves
    }

    /// `setting` with `edit` applied, written here (a step keeps the aim).
    static func plainApplied(_ setting: Setting, _ edit: Edit) -> Setting {
        var sources: [Source] = setting.sources
        let held: Source = sources[edit.source]
        if edit.kind == .turn {
            sources[edit.source] = Source(x: held.x, y: held.y, aim: edit.direction)
        } else {
            let x: Int = held.x + Ref.compass[edit.direction].dx
            let y: Int = held.y + Ref.compass[edit.direction].dy
            sources[edit.source] = Source(x: x, y: y, aim: held.aim)
        }
        return Setting(sources: sources)
    }

    /// The judgement `judge` gives in the independent evaluation: "impossible" on a certified level, else physical.
    static func plainVerdict(_ level: Level, _ setting: Setting) -> String {
        Ref.judgeText(level, setting, certified: level.certifiedImpossible)
    }

    /// The digest text of a plain breadth-first walk from the start ("<line> <verdict>" + LF per setting, successors
    /// the independent successors in order) and the count, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, states: Int)? {
        let start: Setting = Setting(sources: Self.plainStart(level))
        var seen: Set<Setting> = [start]
        var queue: [Setting] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let setting: Setting = queue[head]
            head += 1
            text += Ref.line(setting) + " " + Self.plainVerdict(level, setting) + "\n"
            for next in Ref.successors(level, setting) {
                guard !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return (text, queue.count)
    }

    /// The number of differences between the kernel and the independent evaluation at a well-formed `setting`: the
    /// readout's facets, every band's exits (readout and `exits`), the aurora (readout and `aurora`), the readout's
    /// judgement, `physicalJudge` and `judge`.
    static func mismatches(_ level: Level, _ setting: Setting) -> Int {
        var count: Int = 0
        let readout: AuroraGeodeReadout = Crystal.readout(level, setting)
        let facets: [Int] = Ref.facets(level).map { $0.index }
        if readout.facets != facets { count += 1 }
        let exits: [[[Int]]] = Ref.exits(level, setting)
        if readout.exits != exits { count += 1 }
        for index in 0..<setting.sources.count {
            let source: Source = setting.sources[index]
            for band in 0..<3 {
                let direction: Int = Self.plainDirection(aim: source.aim, band: band)
                let expected: [Int] = Ref.exits(level, x: source.x, y: source.y, direction: direction)
                if Crystal.exits(level, x: source.x, y: source.y, direction: direction) != expected { count += 1 }
            }
        }
        let aurora: [Int] = Ref.aurora(level, setting)
        if readout.aurora != aurora { count += 1 }
        if Crystal.aurora(level, setting) != aurora { count += 1 }
        let physical: String = Ref.judgeText(level, setting)
        if readout.judgement.canonicalText != physical { count += 1 }
        if Crystal.physicalJudge(level, setting).canonicalText != physical { count += 1 }
        if Crystal.judge(level, setting).canonicalText != Self.plainVerdict(level, setting) { count += 1 }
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

    /// True when `text` names compass direction `index`: its abbreviation as a whole word (case kept), or its name
    /// written out ("north", "northeast", "north-east"), compared by whole words in lower case.
    static func namesCompass(_ text: String, _ index: Int) -> Bool {
        guard index >= 0 && index < 8 else { return false }
        if Self.words(text).contains(Self.compassNames[index]) { return true }
        let lower: [String] = Self.words(text.lowercased())
        if lower.contains(Self.compassWords[index]) { return true }
        let joined: [String] = ["", "north-east", "", "north-west", "", "south-west", "", "south-east"]
        return !joined[index].isEmpty && text.lowercased().contains(joined[index])
    }

    // MARK: Ids

    @Test func sourceIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.locked(), try F.wide()]
        for level in levels {
            var ids: Set<String> = []
            for source in 0..<level.sourceCount {
                let expected: String = "s" + String(source)
                #expect(Crystal.sourceID(level, source: source) == expected, "\(level.id) source \(source)")
                #expect(Crystal.source(level, id: expected) == source, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.sourceCount, "\(level.id): one id per source")
            #expect(Crystal.sourceID(level, source: -1) == nil, "\(level.id) source −1")
            #expect(Crystal.sourceID(level, source: level.sourceCount) == nil, "\(level.id) past the sources")
        }
        let small: Level = levels[0]
        #expect(Crystal.source(small, id: "s0") == 0 && Crystal.source(small, id: "s1") == 1, "s0 and s1 accepted")
        let refused: [String] = ["s2", "s01", "s-1", "s+1", "S1", "s", "x", "", " s1", "s1 ", "ss1", "s 1", "l1"]
        for text in refused { #expect(Crystal.source(small, id: text) == nil, "\(text) is refused") }
        #expect(Crystal.source(levels[1], id: "s0") == 0, "a locked source keeps its id")
        let wide: Level = levels[2]
        #expect(Crystal.source(wide, id: "s3") == 3 && Crystal.source(wide, id: "s4") == nil, "four sources")
    }

    // MARK: Compass, facets and interior

    @Test func compassEqualsTheLiteralTable() throws {
        let expected: [(Int, Int)] = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
        let compass: [(dx: Int, dy: Int)] = Crystal.compass
        #expect(compass.count == 8, "eight directions")
        #expect(Ref.compass.count == 8, "the independent table has eight entries")
        guard compass.count == 8 && Ref.compass.count == 8 else { return }
        for index in 0..<8 {
            let pair: (dx: Int, dy: Int) = compass[index]
            #expect(pair.dx == expected[index].0 && pair.dy == expected[index].1, "direction \(index)")
            #expect(Ref.compass[index].dx == expected[index].0, "the independent table, direction \(index)")
            #expect(Ref.compass[index].dy == expected[index].1, "the independent table, direction \(index)")
        }
    }

    @Test func facetsEqualTheLiteralPlanes() throws {
        let small: Level = try F.fxSmall()
        let facets: [(index: Int, plane: HalfSpace)] = Crystal.facets(small)
        let indices: [Int] = facets.map { $0.index }
        #expect(indices == [0, 2, 4, 5, 6, 7], "E, N, W, SW, S, SE")
        let planes: [(Int, Int, Int)] = [(1, 0, 5), (0, 1, 4), (-1, 0, 0), (-1, -1, -2), (0, -1, 0), (1, -1, 3)]
        #expect(facets.count == planes.count)
        for position in 0..<min(facets.count, planes.count) {
            let plane: HalfSpace = facets[position].plane
            let label: String = "facet \(facets[position].index)"
            #expect(Int(plane.a) == planes[position].0 && Int(plane.b) == planes[position].1, "\(label) normal")
            #expect(Int(plane.d) == planes[position].2, "\(label) offset")
            #expect(plane.c == 0, "\(label) lies in the plane z = 0")
        }
        #expect(Crystal.facets(try F.plain()).count == 4, "no cuts: four facets")
        #expect(Crystal.facets(try F.wide()).count == 8, "four cuts: eight facets")
        for level in try F.all() {
            let kernel: [(index: Int, plane: HalfSpace)] = Crystal.facets(level)
            let plain: [(index: Int, a: Int, b: Int, d: Int)] = Ref.facets(level)
            #expect(kernel.count == plain.count, "\(level.id) facet count")
            for position in 0..<min(kernel.count, plain.count) {
                let plane: HalfSpace = kernel[position].plane
                let sameIndex: Bool = kernel[position].index == plain[position].index
                let sameNormal: Bool = Int(plane.a) == plain[position].a && Int(plane.b) == plain[position].b
                let sameOffset: Bool = Int(plane.d) == plain[position].d && plane.c == 0
                let label: String = level.id + " facet " + String(plain[position].index)
                #expect(sameIndex && sameNormal && sameOffset, "\(label) equals the literal triple")
            }
        }
    }

    @Test func interiorPointsEqualTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.solo(), try F.plain(), try F.bevels(), try F.wide()]
        let counts: [Int] = [10, 19, 9, 23, 73]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            #expect(Crystal.interior(level).count == counts[position], "\(level.id) interior count")
        }
        let small: Level = levels[0]
        let expected: [(Int, Int)] = [(2, 1), (3, 1), (1, 2), (2, 2), (3, 2), (4, 2), (1, 3), (2, 3), (3, 3), (4, 3)]
        let interior: [GridPoint] = Crystal.interior(small)
        var literal: [GridPoint] = []
        for pair in expected { literal.append(GridPoint(x: pair.0, y: pair.1, z: 0)) }
        #expect(interior == literal, "the fixture's interior, row-major")
        for level in try F.all() {
            let kernel: [GridPoint] = Crystal.interior(level)
            #expect(kernel == Ref.interior(level), "\(level.id): equal to the independent evaluation, row-major")
            var zero: Bool = true
            for point in kernel where point.z != 0 { zero = false }
            #expect(zero, "\(level.id): z = 0")
            var different: Int = 0
            for y in -1...(level.height + 1) {
                for x in -1...(level.width + 1)
                where Crystal.isInterior(level, x: x, y: y) != Ref.isInterior(level, x: x, y: y) {
                    different += 1
                }
            }
            #expect(different == 0, "\(level.id): isInterior on every lattice point of the box and its rim")
        }
    }

    @Test func exitsFromEveryInteriorPointEqualTheIndependentEvaluation() throws {
        for level in try F.all() {
            var different: Int = 0
            for point in Ref.interior(level) {
                for direction in -1...8 {
                    let expected: [Int] = Ref.exits(level, x: point.x, y: point.y, direction: direction)
                    if Crystal.exits(level, x: point.x, y: point.y, direction: direction) != expected {
                        different += 1
                    }
                }
            }
            #expect(different == 0, "\(level.id): every interior point, directions −1 … 8")
        }
        let small: Level = try F.fxSmall()
        #expect(Crystal.exits(small, x: 3, y: 1, direction: 8).isEmpty, "a direction 8 meets nothing")
        #expect(Crystal.exits(small, x: 3, y: 1, direction: -1).isEmpty, "a direction −1 meets nothing")
        #expect(Crystal.exits(small, x: 3, y: 1, direction: 5) == [5, 6], "3.1 along SW: the SW-S corner")
        #expect(Crystal.exits(small, x: 3, y: 1, direction: 4) == [5], "3.1 along W: the SW bevel first")
        #expect(Crystal.exits(small, x: 3, y: 3, direction: 2) == [2], "3.3 along N")
    }

    // MARK: Exits and auroras

    @Test func everySettingOfEightLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOpposite(), try F.cxSpill(), try F.cxCollide(), try F.solo(),
                               try F.locked(), try F.bevels(), try F.tight()]
        let expectedCounts: [Int] = [5_760, 80, 80, 5_760, 152, 144, 184, 72]
        // dark / stray / solved (physical judgements)
        let expectedKinds: [[Int]] = [[5_736, 22, 2], [80, 0, 0], [77, 3, 0], [5_760, 0, 0], [148, 3, 1],
                                      [142, 1, 1], [183, 0, 1], [68, 3, 1]]
        let kinds: [String] = ["dark:", "stray:", "solved"]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let every: [Setting] = F.allSettings(level)
            #expect(every.count == expectedCounts[position], "\(level.id) settings")
            #expect(Set(every).count == every.count, "\(level.id) settings are distinct")
            var count: Int = 0
            var tally: [Int] = [0, 0, 0]
            for setting in every {
                count += Self.mismatches(level, setting)
                let text: String = Crystal.physicalJudge(level, setting).canonicalText
                for kind in 0..<kinds.count where text.hasPrefix(kinds[kind]) { tally[kind] += 1 }
            }
            #expect(count == 0, "\(level.id): exits, auroras and judgements equal the independent evaluation")
            #expect(tally == expectedKinds[position], "\(level.id) judgement kinds")
        }
    }

    @Test func pseudoRandomSettingsOfTheWideLevelMatchTheIndependentEvaluation() throws {
        let wide: Level = try F.wide()
        let interior: [GridPoint] = Ref.interior(wide)
        #expect(wide.sourceCount == 4 && interior.count == 73, "four sources, 73 interior points")
        guard !interior.isEmpty else { return }
        var generator: AuroraGeodeLCG = AuroraGeodeLCG(seed: 1)
        var count: Int = 0
        var distinct: Set<Setting> = []
        for _ in 0..<200 {
            var sources: [Source] = []
            for _ in 0..<wide.sourceCount {
                let aim: Int = generator.next(8)
                let point: GridPoint = interior[generator.next(interior.count)]
                sources.append(Source(x: point.x, y: point.y, aim: aim))
            }
            let setting: Setting = Setting(sources: sources)
            distinct.insert(setting)
            count += Self.mismatches(wide, setting)
        }
        #expect(count == 0, "r03-g23-wide: 200 settings from the LCG (seed 1)")
        #expect(distinct.count > 100, "the sequence varies")
        for level in try F.all() {
            #expect(Self.mismatches(level, level.startSetting) == 0, "\(level.id) start")
        }
    }

    @Test func theFixtureStartAndSolutionBandsEqualTheModel() throws {
        let small: Level = try F.fxSmall()
        let start: Setting = small.startSetting
        #expect(start == Self.setting("3.3/2,3.1/5") && start.line == "3.3/2,3.1/5")
        let startReadout: AuroraGeodeReadout = Crystal.readout(small, start)
        #expect(Self.bandsText(startReadout.exits) == "0.0:2;0.1:2;0.2:2;1.0:5;1.1:5+6;1.2:6+7", "the start bands")
        // Aurora N 7, SW 3, S 6, SE 4.
        #expect(startReadout.aurora == [0, 0, 7, 0, 0, 3, 6, 4], "the start aurora by compass index")
        #expect(Crystal.aurora(small, start) == [0, 0, 7, 0, 0, 3, 6, 4])
        #expect(startReadout.facets == [0, 2, 4, 5, 6, 7])
        #expect(startReadout.judgement == .dark(facet: 4, band: 1), "the start: dark:4.1")
        #expect(Ref.bandsLine(small, start) == "0.0:2;0.1:2;0.2:2;1.0:5;1.1:5+6;1.2:6+7", "the independent line")
        let solution: Setting = Self.setting("3.1/3,2.1/5")
        let solved: AuroraGeodeReadout = Crystal.readout(small, solution)
        let solvedBands: String = Self.bandsText(solved.exits)
        #expect(solvedBands == "0.0:2;0.1:2+4;0.2:5;1.0:5;1.1:5;1.2:5+6", "two corner spills")
        #expect(solved.aurora == [0, 0, 3, 0, 2, 7, 4, 0], "the solution's aurora equals the targets")
        #expect(solved.aurora == small.targets)
        #expect(solved.judgement == .solved)
        var spills: Int = 0
        for source in solved.exits {
            for band in source where band.count == 2 { spills += 1 }
        }
        #expect(spills == 2, "0.1 at the N-W corner and 1.2 at the SW-S corner")
    }

    // MARK: Judgements

    @Test func namedJudgementsMatchTheIndependentEvaluation() throws {
        let small: Level = try F.fxSmall()
        let spill: Level = try F.cxSpill()
        let collide: Level = try F.cxCollide()
        let opposite: Level = try F.cxOpposite()
        let tight: Level = try F.tight()
        let solo: Level = try F.solo()
        let locked: Level = try F.locked()
        let plain: Level = try F.plain()
        let bevels: Level = try F.bevels()
        let named: [(level: Level, line: String, text: String)] = [
            (small, "3.1/3,2.1/5", "solved"), (small, "2.1/5,3.1/3", "solved"), (tight, "1.2/1", "solved"),
            (small, "3.3/2,3.1/5", "dark:4.1"), (small, "2.2/3,3.1/5", "stray:4.2"), (spill, "3.2/0", "dark:5.0"),
            (spill, "2.1/5", "stray:6.2"), (collide, "2.1/0,4.3/4", "dark:0.0"), (tight, "2.3/1", "stray:1.0"),
            (tight, "3.1/2", "stray:4.2"), (tight, "3.2/2", "stray:1.0"), (tight, "1.2/7", "dark:0.0"),
            (opposite, "2.2/0", "dark:4.1"), (solo, "3.2/1", "solved"), (locked, "5.1/5,3.4/2", "solved"),
            (locked, "5.1/5,4.3/5", "dark:2.0"), (plain, "3.2/0,2.1/2", "solved"), (bevels, "4.2/4", "solved"),
            (bevels, "5.1/6", "dark:3.0"),
        ]
        #expect(named.count >= 8, "at least 8 fixed settings")
        for entry in named {
            let setting: Setting = Self.setting(entry.line)
            let label: String = entry.level.id + " " + entry.line
            #expect(Crystal.physicalJudge(entry.level, setting).canonicalText == entry.text, "\(label)")
            #expect(Ref.judgeText(entry.level, setting) == entry.text, "\(label): the independent evaluation")
            #expect(Self.mismatches(entry.level, setting) == 0, "\(label)")
        }
        // A certified level answers impossible first; physicalJudge still evaluates the crystal.
        let certified: [(level: Level, physical: AuroraGeodeJudgement)] = [
            (spill, .dark(facet: 5, band: 0)), (collide, .dark(facet: 0, band: 0)),
            (opposite, .dark(facet: 4, band: 1)),
        ]
        for entry in certified {
            let start: Setting = entry.level.startSetting
            #expect(Crystal.judge(entry.level, start) == .impossible, "\(entry.level.id): certified")
            #expect(Crystal.physicalJudge(entry.level, start) == entry.physical, "\(entry.level.id): physical")
            #expect(Crystal.readout(entry.level, start).judgement == entry.physical, "\(entry.level.id): readout")
        }
        #expect(Crystal.judge(spill, Self.setting("2.1/5")) == .impossible)
        #expect(Crystal.physicalJudge(spill, Self.setting("2.1/5")) == .stray(facet: 6, band: 2))
        #expect(Crystal.judge(small, Self.setting("3.1/3,2.1/5")) == .solved, "an uncertified level judges")
        let texts: [String] = [AuroraGeodeJudgement.solved.canonicalText,
                               AuroraGeodeJudgement.dark(facet: 4, band: 1).canonicalText,
                               AuroraGeodeJudgement.stray(facet: 6, band: 2).canonicalText,
                               AuroraGeodeJudgement.impossible.canonicalText]
        #expect(texts == ["solved", "dark:4.1", "stray:6.2", "impossible"])
        #expect(Source(x: 3, y: 3, aim: 2).text == "3.3/2" && Source(x: 10, y: 9, aim: 7).text == "10.9/7")
    }

    // MARK: Constraint form

    @Test func domainSizesAndSettingFromValues() throws {
        let small: Level = try F.fxSmall()
        #expect(Crystal.constraintCount(small) == 3)
        #expect(Crystal.domainSizes(small) == [8, 10, 8, 10])
        #expect(Crystal.domainSizes(try F.cxOpposite()) == [8, 10])
        #expect(Crystal.domainSizes(try F.cxSpill()) == [8, 10])
        let locked: Level = try F.locked()
        #expect(Crystal.domainSizes(locked) == [8, 19], "source 0 locked")
        #expect(Crystal.domainSizes(try F.plain()) == [8, 9, 8, 9])
        let wide: Level = try F.wide()
        #expect(Crystal.domainSizes(wide) == [8, 73, 8, 73, 8, 73, 8, 73])
        for level in try F.all() {
            #expect(Crystal.domainSizes(level) == Self.plainDomains(level), "\(level.id): the plain domain sizes")
        }
        #expect(Crystal.setting(small, values: [3, 1, 5, 0]) == Self.setting("3.1/3,2.1/5"), "the solution")
        #expect(Crystal.setting(small, values: [2, 8, 5, 1]) == small.startSetting, "the start")
        #expect(Crystal.setting(locked, values: [2, 16]) == Self.setting("5.1/5,3.4/2"), "locked source as stored")
        let refused: [[Int]] = [[8, 0, 0, 0], [0, 10, 0, 0], [0, 0, 8, 0], [0, 0, 0, 10], [-1, 0, 0, 0],
                                [0, -1, 0, 0]]
        for values in refused {
            #expect(Crystal.setting(small, values: values) == nil, "\(values) is outside the domains")
        }
        #expect(Crystal.setting(locked, values: [0, 19]) == nil, "19 interior points: indices 0 … 18")
        #expect(Crystal.setting(locked, values: [8, 0]) == nil, "aims 0 … 7")
        #expect(Crystal.setting(wide, values: [0, 73, 0, 0, 0, 0, 0, 0]) == nil, "73 interior points")
    }

    @Test func constraintFormEqualsTheBruteForceCheckOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOpposite(), try F.cxSpill(), try F.cxCollide(), try F.solo(),
                               try F.locked(), try F.plain(), try F.bevels(), try F.tight()]
        let expectedPrefixes: [Int] = [7_129, 89, 89, 7_129, 161, 161, 5_841, 193, 81]
        let expectedRefuted: [Int] = [7_046, 80, 80, 6_931, 151, 151, 5_812, 183, 71]
        let expectedSolutions: [Int] = [2, 0, 0, 0, 1, 1, 2, 1, 1]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Crystal.domainSizes(level)
            #expect(sizes == Self.plainDomains(level), "\(level.id) domains")
            guard sizes == Self.plainDomains(level) else { continue }
            // Every prefix of a solving assignment, from the independent evaluation of every setting.
            var solutionPrefixes: Set<[Int]> = []
            var solutions: Int = 0
            for setting in F.allSettings(level) where Ref.judgeText(level, setting) == "solved" {
                solutions += 1
                let values: [Int] = Self.plainValues(level, setting)
                for cut in 0...values.count { solutionPrefixes.insert(Array(values[0..<cut])) }
            }
            var prefixes: Int = 0
            var refuted: Int = 0
            var full: Int = 0
            var different: Int = 0
            var unsound: Int = 0
            var unreported: Int = 0
            var inexact: Int = 0
            for cut in 0...sizes.count {
                for prefix in Self.vectors(sizes, length: cut) {
                    prefixes += 1
                    let first: Int? = Crystal.firstViolation(level, prefix: prefix)
                    let flags: [Bool] = Self.bruteFlags(level, prefix: prefix)
                    if first != Self.bruteFirst(flags) { different += 1 }
                    if first != nil { refuted += 1 }
                    for constraint in 0..<3 {
                        let violated: Bool = Crystal.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Crystal.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    // Refuted correctly: no solving assignment extends a refuted prefix.
                    if first != nil && solutionPrefixes.contains(prefix) { unsound += 1 }
                    guard cut == sizes.count else { continue }
                    if first == nil { full += 1 }
                    let state: (setting: Setting, decided: [Int]) = Self.plainDecided(level, values: prefix)
                    let all: [Int] = Array(0..<level.sourceCount)
                    let collision: Bool = Self.plainCollision(state.setting, all)
                    let text: String = Ref.judgeText(level, state.setting)
                    var expected: Int? = nil
                    if collision {
                        expected = 0
                    } else if text.hasPrefix("dark:") {
                        expected = 1
                    } else if text.hasPrefix("stray:") {
                        expected = 2
                    }
                    if first != expected { inexact += 1 }
                    if !collision && Crystal.setting(level, values: prefix) != state.setting { different += 1 }
                }
            }
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(refuted == expectedRefuted[position], "\(level.id) refuted prefixes")
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(full == expectedSolutions[position], "\(level.id): unrefuted full assignments are the solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check written here")
            #expect(inexact == 0, "\(level.id): nil exactly when solved; 0 collision, 1 dark, 2 stray")
            #expect(unsound == 0, "\(level.id): no prefix of a solution is refuted")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Crystal.firstViolation(small, prefix: []) == nil, "nothing decided")
        #expect(Crystal.firstViolation(small, prefix: [2]) == nil, "s0 is not decided by its aim alone")
        #expect(Crystal.firstViolation(small, prefix: [2, 8]) == 2, "3.3/2 sends band 2 to N (target 3)")
        #expect(Crystal.firstViolation(small, prefix: [2, 8, 5]) == 2)
        #expect(Crystal.firstViolation(small, prefix: [3, 1]) == nil, "3.1/3 sends no stray band")
        #expect(Crystal.firstViolation(small, prefix: [3, 1, 5, 0]) == nil, "the solution")
        #expect(Crystal.firstViolation(small, prefix: [2, 8, 5, 1]) == 1, "the start: dark:4.1")
        #expect(Crystal.firstViolation(small, prefix: [3, 1, 5, 1]) == 0, "both sources on 3.1")
        #expect(Crystal.violates(small, prefix: [3, 1, 5, 1], constraint: 2))
        #expect(!Crystal.violates(small, prefix: [3, 1, 5, 1], constraint: 1))
        #expect(Crystal.firstViolation(small, prefix: [3, 4, 5, 1]) == 1)
        #expect(Crystal.violates(small, prefix: [3, 4, 5, 1], constraint: 2), "a dark setting with a stray band")
        #expect(!Crystal.violates(small, prefix: [2, 8], constraint: 1), "never constraint 1 on a short prefix")
        #expect(Crystal.firstViolation(small, prefix: [3, 1, 5, 0, 0]) == nil, "a prefix too long violates nothing")
        #expect(Crystal.firstViolation(small, prefix: [3, 10]) == nil, "an index outside 0 … 9 violates nothing")
        #expect(Crystal.firstViolation(small, prefix: [8]) == nil, "an aim 8 violates nothing")
        #expect(!Crystal.violates(small, prefix: [2, 8, 5, 1], constraint: 3), "no constraint 3")
        #expect(!Crystal.violates(small, prefix: [2, 8, 5, 1], constraint: -1), "no constraint −1")
        let spill: Level = try F.cxSpill()
        #expect(Crystal.firstViolation(spill, prefix: []) == nil)
        #expect(Crystal.firstViolation(spill, prefix: [5]) == nil)
        #expect(Crystal.firstViolation(spill, prefix: [0, 4]) == 1, "the start 3.2/0: dark:5.0")
        #expect(Crystal.violates(spill, prefix: [0, 4], constraint: 2), "its bands also reach E and N")
        #expect(Crystal.firstViolation(spill, prefix: [5, 0]) == 2, "2.1/5: stray:6.2")
        let locked: Level = try F.locked()
        #expect(Crystal.firstViolation(locked, prefix: []) == nil, "the locked source sends no stray band")
        #expect(Crystal.firstViolation(locked, prefix: [2, 16]) == nil, "5.1/5,3.4/2 solves")
        #expect(Crystal.firstViolation(locked, prefix: [5, 4]) == 0, "onto the locked source's point 5.1")
        let tight: Level = try F.tight()
        #expect(Crystal.firstViolation(tight, prefix: [1, 3]) == nil, "1.2/1 solves")
        #expect(Crystal.firstViolation(tight, prefix: [1, 7]) == 2, "2.3/1: stray:1.0")
        #expect(Crystal.firstViolation(tight, prefix: [2, 2]) == 2, "3.1/2: stray:4.2")
        #expect(Crystal.firstViolation(tight, prefix: [7, 3]) == 1, "1.2/7: dark:0.0")
        let collide: Level = try F.cxCollide()
        #expect(Crystal.firstViolation(collide, prefix: [0, 0, 4, 9]) == 1, "the start: dark:0.0")
    }

    // MARK: Moves

    @Test func movesAtTheFixtureStart() throws {
        let small: Level = try F.fxSmall()
        let start: Setting = small.startSetting
        let moves: [Edit] = Crystal.moves(small, start)
        var expected: [Edit] = []
        for aim in [0, 1, 3, 4, 5, 6, 7] { expected.append(Edit(source: 0, kind: .turn, direction: aim)) }
        for direction in [0, 4, 5, 6, 7] { expected.append(Edit(source: 0, kind: .step, direction: direction)) }
        for aim in [0, 1, 2, 3, 4, 6, 7] { expected.append(Edit(source: 1, kind: .turn, direction: aim)) }
        for direction in [1, 2, 3, 4] { expected.append(Edit(source: 1, kind: .step, direction: direction)) }
        #expect(moves.count == 23)
        #expect(moves == expected, "s0 turn 0, 1, 3 … 7, s0 step 0, 4 … 7, s1 turn 0 … 4, 6, 7, s1 step 1 … 4")
        let locked: Level = try F.locked()
        let lockedMoves: [Edit] = Crystal.moves(locked, locked.startSetting)
        #expect(lockedMoves.count == 15, "source 1: 7 turns and 8 steps")
        var lockedSources: Set<Int> = []
        for move in lockedMoves { lockedSources.insert(move.source) }
        #expect(lockedSources == [1], "the locked source 0 has no edit")
        let tight: Level = try F.tight()
        #expect(Crystal.moves(tight, tight.startSetting).count == 12, "7 turns and 5 steps")
        let wide: Level = try F.wide()
        #expect(Crystal.moves(wide, wide.startSetting).count == 55, "4 · 7 turns and 8 + 8 + 4 + 7 steps")
        let stepped: Setting = Self.setting("3.2/2,3.1/5")
        let refused: [(setting: Setting, edit: Edit, label: String)] = [
            (start, Edit(source: 2, kind: .turn, direction: 0), "source 2"),
            (start, Edit(source: -1, kind: .turn, direction: 0), "source −1"),
            (start, Edit(source: 0, kind: .turn, direction: 8), "aim 8"),
            (start, Edit(source: 0, kind: .turn, direction: -1), "aim −1"),
            (start, Edit(source: 0, kind: .step, direction: 8), "step 8"),
            (start, Edit(source: 0, kind: .step, direction: 2), "s0 north onto the N facet (3, 4)"),
            (stepped, Edit(source: 0, kind: .step, direction: 6), "s0 south onto s1 after stepping south"),
            (start, Edit(source: 0, kind: .turn, direction: 2), "the current aim"),
            (start, Edit(source: 1, kind: .turn, direction: 5), "s1's current aim"),
        ]
        for entry in refused {
            #expect(Crystal.applied(small, entry.setting, entry.edit) == nil, "\(entry.label)")
        }
        let lockedTurn: Edit = Edit(source: 0, kind: .turn, direction: 0)
        #expect(Crystal.applied(locked, locked.startSetting, lockedTurn) == nil, "a locked source")
        let step: Setting? = Crystal.applied(small, start, Edit(source: 0, kind: .step, direction: 6))
        #expect(step == stepped, "a step keeps the aim 2")
        let turned: Setting? = Crystal.applied(small, start, Edit(source: 0, kind: .turn, direction: 3))
        #expect(turned == Self.setting("3.3/3,3.1/5"), "a turn keeps the point")
        // The 4-edit witness: s1 west, s0 south twice, s0 turned to 3.
        let witness: [Edit] = [Edit(source: 1, kind: .step, direction: 4), Edit(source: 0, kind: .step, direction: 6),
                               Edit(source: 0, kind: .step, direction: 6), Edit(source: 0, kind: .turn, direction: 3)]
        let lines: [String] = ["3.3/2,2.1/5", "3.2/2,2.1/5", "3.1/2,2.1/5", "3.1/3,2.1/5"]
        var current: Setting = start
        for index in 0..<witness.count {
            let next: Setting? = Crystal.applied(small, current, witness[index])
            #expect(next?.line == lines[index], "witness edit \(index + 1)")
            guard let reached = next else { return }
            current = reached
        }
        #expect(Crystal.physicalJudge(small, current) == .solved, "four edits reach the solution")
    }

    @Test func movesAndAppliedEqualThePlainRuleOnEverySetting() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxOpposite(), try F.solo(), try F.locked(), try F.plain(),
                               try F.bevels(), try F.tight()]
        for level in levels {
            let every: [Setting] = F.allSettings(level)
            #expect(!every.isEmpty, "\(level.id) is enumerated")
            var different: Int = 0
            for setting in every {
                let plain: [Edit] = Self.plainMoves(level, setting)
                let moves: [Edit] = Crystal.moves(level, setting)
                if moves != plain {
                    different += 1
                    continue
                }
                let successors: [Setting] = Ref.successors(level, setting)
                if successors.count != moves.count { different += 1 }
                for index in 0..<moves.count {
                    let next: Setting? = Crystal.applied(level, setting, moves[index])
                    if next != Self.plainApplied(setting, moves[index]) { different += 1 }
                    if index < successors.count && next != successors[index] { different += 1 }
                }
            }
            #expect(different == 0, "\(level.id): moves and applied equal the plain edits")
        }
    }

    // MARK: Malformed settings (contract §Malformed settings)

    @Test func malformedSettingsNeverTrap() throws {
        let small: Level = try F.fxSmall()
        let north: [[Int]] = [[2], [2], [2]]
        let fan: [[Int]] = [[2], [2, 4], [5]]
        let none: [[Int]] = [[], [], []]
        // Each malformed setting, the exits of its first two sources, the aurora and the physical judgement, from the
        // model: an aim outside 0 … 7 sends no band, a missing source sends none, extra sources are ignored, a source
        // outside the crystal still sends its bands.
        let cases: [(odd: [Source], exits: [[[Int]]], aurora: [Int], text: String, label: String)] = [
            ([], [], [0, 0, 0, 0, 0, 0, 0, 0], "dark:2.0", "length 0"),
            ([Source(x: 3, y: 3, aim: 2)], [north], [0, 0, 7, 0, 0, 0, 0, 0], "dark:4.1", "length 1"),
            ([Source(x: 3, y: 1, aim: 3), Source(x: 2, y: 1, aim: 5), Source(x: 1, y: 2, aim: 0),
              Source(x: 2, y: 2, aim: 0), Source(x: 4, y: 3, aim: 4)],
             [fan, [[5], [5], [5, 6]]], [0, 0, 3, 0, 2, 7, 4, 0], "solved", "length 5"),
            ([Source(x: 3, y: 3, aim: 2), Source(x: 3, y: 1, aim: -1)], [north, none], [0, 0, 7, 0, 0, 0, 0, 0],
             "dark:4.1", "aim −1"),
            ([Source(x: 3, y: 1, aim: 3), Source(x: 2, y: 1, aim: 9)], [fan, none], [0, 0, 3, 0, 2, 4, 0, 0],
             "dark:5.0", "aim 9"),
            ([Source(x: 3, y: 1, aim: 3), Source(x: -2, y: 1, aim: 0)], [fan, [[6], [7], [2]]],
             [0, 0, 7, 0, 2, 4, 1, 2], "dark:5.0", "a source at (−2, 1)"),
            ([Source(x: 3, y: 3, aim: 2), Source(x: 9, y: 9, aim: 5)], [north, [[4], [5], [7]]],
             [0, 0, 7, 0, 1, 2, 0, 4], "dark:4.1", "a source at (9, 9)"),
        ]
        for entry in cases {
            let odd: Setting = Setting(sources: entry.odd)
            let readout: AuroraGeodeReadout = Crystal.readout(small, odd)
            #expect(readout.facets == [0, 2, 4, 5, 6, 7], "\(entry.label): readout facets")
            #expect(readout.exits.count <= small.sourceCount, "\(entry.label): extra sources are ignored")
            for index in 0..<readout.exits.count {
                if index < entry.exits.count {
                    #expect(readout.exits[index] == entry.exits[index], "\(entry.label): source \(index) exits")
                } else {
                    var empty: Bool = true
                    for band in readout.exits[index] where !band.isEmpty { empty = false }
                    #expect(empty, "\(entry.label): a missing source \(index) sends no band")
                }
            }
            #expect(readout.aurora == entry.aurora, "\(entry.label): readout aurora")
            #expect(Crystal.aurora(small, odd) == entry.aurora, "\(entry.label): aurora")
            #expect(readout.judgement.canonicalText == entry.text, "\(entry.label): readout judgement")
            #expect(Crystal.judge(small, odd).canonicalText == entry.text, "\(entry.label): judge")
            #expect(Crystal.physicalJudge(small, odd).canonicalText == entry.text, "\(entry.label): physicalJudge")
            #expect(Crystal.readoutHash(small, odd).count == 64, "\(entry.label): a hash")
            for source in 0..<2 { _ = Crystal.describe(small, odd, source: source) }
            for facet in 0..<8 { _ = Crystal.describe(small, odd, facet: facet) }
            #expect(Crystal.describe(small, odd, source: -1).isEmpty, "\(entry.label): no source −1")
            #expect(Crystal.describe(small, odd, source: 5).isEmpty, "\(entry.label): no source 5")
            #expect(Crystal.describe(small, odd, facet: -1).isEmpty, "\(entry.label): no facet −1")
            #expect(Crystal.describe(small, odd, facet: 8).isEmpty, "\(entry.label): no facet 8")
        }
        for direction in [-1, 8, 9, Int.min, Int.max] {
            #expect(Crystal.exits(small, x: 3, y: 1, direction: direction).isEmpty, "direction \(direction)")
        }
        let far: Setting = Setting(sources: [Source(x: Int.max, y: Int.min, aim: 2), Source(x: 3, y: 1, aim: Int.min)])
        _ = Crystal.readout(small, far)
        _ = Crystal.judge(small, far)
        #expect(Crystal.readoutHash(small, far).count == 64, "extreme coordinates and aims do not trap")
        _ = Crystal.describe(small, far, source: 0)
        _ = Crystal.describe(small, far, facet: 2)
        let certified: Level = try F.cxSpill()
        #expect(Crystal.judge(certified, Setting(sources: [])) == .impossible, "certified")
        #expect(Crystal.physicalJudge(certified, Setting(sources: [])) == .dark(facet: 5, band: 0), "a dark crystal")
    }

    // MARK: Hashes

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let solution: Setting = Self.setting("3.1/3,2.1/5")
        #expect(Ref.readoutText(small, solution) == Self.solutionText, "the independent solution text")
        #expect(Ref.readoutText(small, small.startSetting) == Self.startText, "the independent start text")
        let start: String = Crystal.readoutHash(small, small.startSetting)
        let solved: String = Crystal.readoutHash(small, solution)
        #expect(solved == StableHash.sha256Hex(Array(Self.solutionText.utf8)), "the hash of the model's solution text")
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the model's start text")
        #expect(start.count == 64 && solved.count == 64 && start != solved)
        let levels: [Level] = [small, try F.cxOpposite(), try F.cxSpill(), try F.solo(), try F.locked(),
                               try F.bevels(), try F.tight()]
        for level in levels {
            var different: Int = 0
            for setting in F.allSettings(level) {
                let plain: String = Ref.readoutText(level, setting)
                if Crystal.readoutHash(level, setting) != StableHash.sha256Hex(Array(plain.utf8)) { different += 1 }
            }
            #expect(different == 0, "\(level.id): every readout hash equals the independent text's")
        }
        let spill: Level = try F.cxSpill()
        let spillText: String = Ref.readoutText(spill, spill.startSetting)
        #expect(spillText.hasSuffix("\njudgement dark:5.0\n"), "the readout hash uses the physical judgement")
        #expect(Crystal.readoutHash(spill, spill.startSetting) == StableHash.sha256Hex(Array(spillText.utf8)))
        checkPin("readout r03-g23-fx-small 3.3/2,3.1/5", start, Self.pinnedStartReadout)
        checkPin("readout r03-g23-fx-small 3.1/3,2.1/5", solved, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, states: Int)? = Self.plainDigestText(small, limit: 8_192)
        #expect(walk?.states == 5_760, "5,760 reachable settings")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("3.3/2,3.1/5 dark:4.1\n3.3/0,3.1/5 dark:2.0\n"), "the start, then s0 turned to 0")
        #expect(text.contains("\n3.1/3,2.1/5 solved\n"), "the solution is reached")
        #expect(text.contains("\n2.1/5,3.1/3 solved\n"), "its mirror is reached")

        let levels: [Level] = [small, try F.cxOpposite(), try F.cxSpill(), try F.cxCollide(), try F.solo(),
                               try F.locked(), try F.plain(), try F.bevels(), try F.tight()]
        let reachable: [Int] = [5_760, 80, 80, 5_760, 152, 144, 4_608, 184, 72]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, states: Int)? = Self.plainDigestText(level, limit: 8_192)
            #expect(plain?.states == reachable[index], "\(level.id) reachable settings")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            let digest: String? = Crystal.judgementDigest(level)
            #expect(digest == expected, "\(level.id): the digest hashes the independent text")
            #expect(digest?.count == 64, "\(level.id) digest")
            checkPin("digest " + level.id, digest ?? "nil", Self.pinnedDigests[level.id] ?? "RECORD")
        }
        let opposite: Level = try F.cxOpposite()
        let oppositeText: String = Self.plainDigestText(opposite, limit: 8_192)?.text ?? ""
        var certifiedLines: Int = 0
        for line in oppositeText.split(separator: "\n") where line.hasSuffix(" impossible") { certifiedLines += 1 }
        #expect(certifiedLines == 80, "the certified verdict on all 80 settings")
        #expect(oppositeText.hasPrefix("2.2/0 impossible\n"), "the start first")
        #expect(Crystal.judgementDigest(try F.wide()) == nil, "wide: more than 8,192 settings")
    }

    // MARK: Descriptions

    @Test func descriptionsNamePointsAimsLocksExitsTargetsAndBands() throws {
        let small: Level = try F.fxSmall()
        let start: Setting = small.startSetting
        // s1 at 3.1 aimed 5 (SW), free; bands 5, 5 + 6 (corner), 6 + 7 (corner).
        let source1: String = Crystal.describe(small, start, source: 1)
        let source1Numbers: [Int] = Self.numbers(source1)
        for value in [1, 3, 5, 6, 7] { #expect(source1Numbers.contains(value), "\(source1) names \(value)") }
        #expect(Self.namesCompass(source1, 5), "\(source1): SW")
        #expect(source1.lowercased().contains("corner"), "\(source1): a corner spill")
        // s0 at 3.3 aimed 2 (N); every band leaves through N: no corner.
        let source0: String = Crystal.describe(small, start, source: 0)
        #expect(Self.namesCompass(source0, 2), "\(source0): N")
        #expect(Crystal.describe(small, start, source: 2) == "" && Crystal.describe(small, start, source: -1) == "")
        #expect(Crystal.describe(small, start, facet: 8) == "" && Crystal.describe(small, start, facet: -1) == "")
        let locked: Level = try F.locked()
        let lockedText: String = Crystal.describe(locked, locked.startSetting, source: 0)
        #expect(lockedText.lowercased().contains("lock"), "\(lockedText): the lock is named")
        // N (facet 2): plane 0, 1, 4; target bands 0 and 1; receives bands 0, 1, 2 from s0.
        let facetN: String = Crystal.describe(small, start, facet: 2)
        let facetNNumbers: [Int] = Self.numbers(facetN)
        for value in [2, 0, 1, 4] { #expect(facetNNumbers.contains(value), "\(facetN) names \(value)") }
        #expect(Self.namesCompass(facetN, 2), "\(facetN): N")
        #expect(facetN.lowercased().contains("target"), "\(facetN): its target")

        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white",
                                 "black", "gold", "silver", "amber", "violet", "pink", "grey", "gray", "indigo"]
        let solutions: [String: String] = ["r03-g23-fx-small": "3.1/3,2.1/5", "r03-g23-solo": "3.2/1",
                                           "r03-g23-locked": "5.1/5,3.4/2", "r03-g23-plain": "3.2/0,2.1/2",
                                           "r03-g23-bevels": "4.2/4", "r03-g23-tight": "1.2/1"]
        for level in try F.all() {
            var texts: [String] = []
            var settings: [Setting] = [level.startSetting]
            if let line = solutions[level.id] { settings.append(Self.setting(line)) }
            let present: [(index: Int, a: Int, b: Int, d: Int)] = Ref.facets(level)
            for setting in settings {
                let exits: [[[Int]]] = Ref.exits(level, setting)
                for source in 0..<level.sourceCount where source < exits.count {
                    let text: String = Crystal.describe(level, setting, source: source)
                    let found: [Int] = Self.numbers(text)
                    let held: Source = setting.sources[source]
                    let label: String = level.id + " " + setting.line + " s" + String(source)
                    #expect(found.contains(source), "\(label): its index")
                    #expect(found.contains(held.x) && found.contains(held.y), "\(label): its point")
                    #expect(found.contains(held.aim), "\(label): its aim")
                    #expect(Self.namesCompass(text, held.aim), "\(label): its aim's compass name")
                    var corner: Bool = false
                    for band in exits[source] {
                        for facet in band { #expect(found.contains(facet), "\(label): exit facet \(facet)") }
                        if band.count == 2 { corner = true }
                    }
                    if corner { #expect(text.lowercased().contains("corner"), "\(label): a corner") }
                    if level.locked.contains(source) { #expect(text.lowercased().contains("lock"), "\(label)") }
                    texts.append(text)
                }
                let aurora: [Int] = Ref.aurora(level, setting)
                for facet in present {
                    let text: String = Crystal.describe(level, setting, facet: facet.index)
                    let found: [Int] = Self.numbers(text)
                    let label: String = level.id + " " + setting.line + " facet " + String(facet.index)
                    #expect(found.contains(facet.index), "\(label): its index")
                    #expect(Self.namesCompass(text, facet.index), "\(label): its compass name")
                    #expect(found.contains(abs(facet.d)), "\(label): its plane's offset \(facet.d)")
                    let target: Int = level.targets[facet.index]
                    if target != 0 { #expect(text.lowercased().contains("target"), "\(label): its target") }
                    for band in 0..<3 where (target >> band) & 1 == 1 {
                        #expect(found.contains(band), "\(label): target band \(band)")
                    }
                    for band in 0..<3 where (aurora[facet.index] >> band) & 1 == 1 {
                        #expect(found.contains(band), "\(label): received band \(band)")
                        for source in 0..<min(level.sourceCount, exits.count)
                        where band < exits[source].count && exits[source][band].contains(facet.index) {
                            #expect(found.contains(source), "\(label): band \(band) from s\(source)")
                        }
                    }
                    texts.append(text)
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
