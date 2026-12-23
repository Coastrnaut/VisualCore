// AuroraGeodeTestFixtures — feature R03-G23-01 T-R03G2301-006 (agent B). The fixed levels shared by every test file
// of `AuroraGeodeCoreTests` (level, crystal, play, puzzle and counterexample tests), the pin check, a small
// deterministic linear congruential sequence (seed 1) and an independent plain evaluation of the rules: a literal
// compass table, the facet planes as literal (a, b, d) triples written from W, H and the cuts by hand, its own
// interior scan, its own first-exit comparison of hand-written fractions (numerator and positive denominator,
// compared by cross-multiplication), its own three-band fan with a hand-written `((v % 8) + 8) % 8`, its own
// auroras, judgement text, readout text, setting enumeration and breadth-first search with its own move generation
// in contract order — written without `RingTurns`, `HalfSpace` or `AuroraGeodeCrystal`, so the tests compare two
// separate evaluations.
//
// Public names (binding for agents C, D and E, brief of R03-G23-01; summary in FIXTURES_API.md):
// - Levels (each `static func <name>() throws(AuroraGeodeError) -> AuroraGeodeLevel`):
//   `AuroraGeodeFixtures.fxSmall()`, `cxOpposite()`, `cxSpill()`, `cxCollide()`, `solo()`, `locked()`, `plain()`,
//   `bevels()`, `wide()`, `tight()`; `all()` (all ten, in the order of data-model.md §Fixed levels);
//   `variant(_:targets:start:)` (a re-validated copy with `certifiedImpossible: false`; throws like the initializer);
//   `allSettings(_:collisions:)` (every setting of a level with one or two free sources); `setting(_:)` (parses a
//   setting line).
// - `AuroraGeodeReference` (`compass`, `facets`, `isInterior`, `interior`, `exits` (a point or a whole setting),
//   `aurora`, `judgeText`, `bandsLine`, `readoutText`, `successors`, `reachable`, `shortestCount`, `line`);
//   `AuroraGeodeLCG` (`init(seed:)`, `next(_ bound:)`); `checkPin(_:_:_:sourceLocation:)`.
//
// The ten fixed levels (data-model.md §Fixed levels; sources as x.y/aim, cuts NE, NW, SW, SE, targets facet:mask;
// every one valid under data-model.md, no start solved — checked with the independent Python model, 2026-12-23):
// - r03-g23-fx-small, the certified fixture (5,760 settings: 5,736 dark, 22 stray, 2 solved; start dark:4.1);
// - r03-g23-cx-opposite, r03-g23-cx-spill, r03-g23-cx-collide: the three counterexamples (certifiedImpossible);
// - r03-g23-solo, r03-g23-locked (source 0 locked, the only level that locks), r03-g23-plain (no bevels),
//   r03-g23-bevels (every bevel), r03-g23-wide (4 free sources, 73 interior points, no digest) and r03-g23-tight
//   (budget 1, every physical judgement kind).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

/// Compares `actual` with the pinned value; a pin "RECORD" prints the value and records an Issue instead.
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
    if pinned == "RECORD" {
        print("AuroraGeodeCoreTests pin \(label): \(actual)")
        Issue.record("pin \(label) not pinned yet: \(actual)", sourceLocation: sourceLocation)
    } else {
        #expect(actual == pinned, "pinned \(label)", sourceLocation: sourceLocation)
    }
}

enum AuroraGeodeFixtures {
    typealias Level = AuroraGeodeLevel
    typealias E = AuroraGeodeError

    // MARK: The certified fixture and the counterexamples

    /// r03-g23-fx-small (the certified fixture): crystal 5 × 4, cuts SW 2 and SE 2 (facets E, N, W, SW, S, SE; 10
    /// interior points), sources `3.3/2` and `3.1/5`, targets N 3, W 2, SW 7, S 4, budget 6. The start reads dark:4.1
    /// with 23 moves; the two solving settings are `3.1/3,2.1/5` and `2.1/5,3.1/3` (4 edits, 24 shortest sequences
    /// each).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g23-fx-small", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [3, 3], sourceY: [3, 1],
                  aims: [2, 5], targets: [0, 0, 3, 0, 2, 7, 4, 0], budget: 6)
    }

    /// r03-g23-cx-opposite (counterexample 1): the fixture's crystal, source `2.2/0`, targets E 2 and W 2, budget 3;
    /// `certifiedImpossible`. All 80 settings are dark (one band never reaches two opposite facets).
    static func cxOpposite() throws(E) -> Level {
        try Level(id: "r03-g23-cx-opposite", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [2], sourceY: [2],
                  aims: [0], targets: [2, 0, 0, 0, 2, 0, 0, 0], budget: 3, certifiedImpossible: true)
    }

    /// r03-g23-cx-spill (counterexample 2): the fixture's crystal, source `3.2/0`, target SW 7, budget 3;
    /// `certifiedImpossible`. 77 settings dark, 3 stray (the start dark:5.0).
    static func cxSpill() throws(E) -> Level {
        try Level(id: "r03-g23-cx-spill", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [3], sourceY: [2],
                  aims: [0], targets: [0, 0, 0, 0, 0, 7, 0, 0], budget: 3, certifiedImpossible: true)
    }

    /// r03-g23-cx-collide (counterexample 3): the fixture's crystal, sources `2.1/0` and `4.3/4`, targets E 5, N 7,
    /// W 4, S 1, SE 3, budget 6; `certifiedImpossible`. All 5,760 settings dark (the start dark:0.0).
    static func cxCollide() throws(E) -> Level {
        try Level(id: "r03-g23-cx-collide", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [2, 4],
                  sourceY: [1, 3], aims: [0, 4], targets: [5, 0, 7, 0, 4, 0, 1, 3], budget: 6,
                  certifiedImpossible: true)
    }

    // MARK: Further levels

    /// r03-g23-solo: crystal 6 × 5, cuts NE 1 and SE 2 (19 interior points), source `2.4/0`, targets E 1, NE 2, N 4,
    /// SE 1, budget 5. 152 settings, one solving (`3.2/1`, 3 edits); the start reads dark:0.0 with 12 moves.
    static func solo() throws(E) -> Level {
        try Level(id: "r03-g23-solo", width: 6, height: 5, cuts: [1, 0, 0, 2], sourceX: [2], sourceY: [4],
                  aims: [0], targets: [1, 2, 4, 0, 0, 0, 0, 1], budget: 5)
    }

    /// r03-g23-locked: crystal 6 × 5, cut NW 2 (19 interior points), sources `5.1/5` (locked) and `4.3/5`, targets
    /// N 7, NW 4, W 1, S 6, budget 3. 144 settings, one solving (`5.1/5,3.4/2`, 2 edits); the start reads dark:2.0
    /// with 15 moves.
    static func locked() throws(E) -> Level {
        try Level(id: "r03-g23-locked", width: 6, height: 5, cuts: [0, 2, 0, 0], sourceX: [5, 4], sourceY: [1, 3],
                  aims: [5, 5], locked: [0], targets: [0, 0, 7, 4, 1, 0, 6, 0], budget: 3)
    }

    /// r03-g23-plain: crystal 4 × 4 without cuts (4 facets, 9 interior points), sources `2.3/4` and `1.2/6`, targets
    /// E 7, N 2, W 4, budget 6. 4,608 settings, 2 solving; the start reads dark:0.0 with 22 moves.
    static func plain() throws(E) -> Level {
        try Level(id: "r03-g23-plain", width: 4, height: 4, cuts: [0, 0, 0, 0], sourceX: [2, 1], sourceY: [3, 2],
                  aims: [4, 6], targets: [7, 0, 2, 0, 4, 0, 0, 0], budget: 6)
    }

    /// r03-g23-bevels: crystal 6 × 6, cuts NE 2, NW 1, SW 2, SE 1 (8 facets, 23 interior points), source `5.1/6`,
    /// targets NW 1, W 2, SW 6, S 4, budget 4. 184 settings, one solving (`4.2/4`, 2 edits); the start reads dark:3.0.
    static func bevels() throws(E) -> Level {
        try Level(id: "r03-g23-bevels", width: 6, height: 6, cuts: [2, 1, 2, 1], sourceX: [5], sourceY: [1],
                  aims: [6], targets: [0, 0, 0, 1, 2, 6, 4, 0], budget: 4)
    }

    /// r03-g23-wide: crystal 10 × 10, cuts NE 3, NW 2, SW 3, SE 2 (8 facets, 73 interior points), sources `6.8/6`,
    /// `5.4/6`, `7.1/1`, `7.2/3`, targets E 3, NE 6, N 6, NW 4, W 3, SW 4, S 1, SE 2, budget 40. No judgement digest
    /// (more than 8,192 settings); the start reads dark:0.0 with 55 moves.
    static func wide() throws(E) -> Level {
        try Level(id: "r03-g23-wide", width: 10, height: 10, cuts: [3, 2, 3, 2], sourceX: [6, 5, 7, 7],
                  sourceY: [8, 4, 1, 2], aims: [6, 6, 1, 3], targets: [3, 6, 6, 4, 3, 4, 1, 2], budget: 40)
    }

    /// r03-g23-tight: crystal 4 × 4, cut NE 1 (9 interior points), source `1.2/7`, targets E 1, NE 2, N 6, budget 1.
    /// 72 settings (68 dark, 3 stray, 1 solved): `1.2/1` solved, the start dark:0.0, `2.3/1` and `3.2/2` stray:1.0,
    /// `3.1/2` stray:4.2.
    static func tight() throws(E) -> Level {
        try Level(id: "r03-g23-tight", width: 4, height: 4, cuts: [1, 0, 0, 0], sourceX: [1], sourceY: [2],
                  aims: [7], targets: [1, 2, 6, 0, 0, 0, 0, 0], budget: 1)
    }

    /// The ten fixed levels, in the order of data-model.md §Fixed levels.
    static func all() throws(E) -> [Level] {
        try [fxSmall(), cxOpposite(), cxSpill(), cxCollide(), solo(), locked(), plain(), bevels(), wide(), tight()]
    }

    /// A re-validated copy of `level` with the 8 target masks `targets` and/or the start sources `start` replaced
    /// (crystal, locked list, budget and id as stored) and `certifiedImpossible: false`.
    /// - Throws: the first ``AuroraGeodeError`` of the copy (for example `startSolved` when `start` solves it).
    static func variant(_ level: Level, targets: [Int]? = nil, start: AuroraGeodeSetting? = nil) throws(E) -> Level {
        let sources: [AuroraGeodeSource] = (start ?? level.startSetting).sources
        var xs: [Int] = []
        var ys: [Int] = []
        var aims: [Int] = []
        for source in sources {
            xs.append(source.x)
            ys.append(source.y)
            aims.append(source.aim)
        }
        return try Level(id: level.id, width: level.width, height: level.height, cuts: level.cuts, sourceX: xs,
                         sourceY: ys, aims: aims, locked: level.locked, targets: targets ?? level.targets,
                         budget: level.budget, certifiedImpossible: false)
    }

    /// Every setting of a level with one or two free sources: locked sources as stored; per free source ascending,
    /// aim 0 … 7 (outer) then interior point row-major (inner), the first free source most significant (the value
    /// order of the constraint form). Without `collisions`, settings where two sources share a point are dropped
    /// (5,760 for the fixture; 6,400 with them). [] for a level with no free source or more than two. Uses the
    /// independent interior.
    static func allSettings(_ level: Level, collisions: Bool = false) -> [AuroraGeodeSetting] {
        var free: [Int] = []
        for index in 0..<level.aims.count {
            var isLocked: Bool = false
            for entry in level.locked where entry == index { isLocked = true }
            if !isLocked { free.append(index) }
        }
        guard free.count == 1 || free.count == 2 else { return [] }
        let points: [GridPoint] = AuroraGeodeReference.interior(level)
        var result: [[AuroraGeodeSource]] = [level.startSetting.sources]
        for index in free {
            var next: [[AuroraGeodeSource]] = []
            for sources in result {
                for aim in 0..<8 {
                    for point in points {
                        var changed: [AuroraGeodeSource] = sources
                        changed[index] = AuroraGeodeSource(x: point.x, y: point.y, aim: aim)
                        next.append(changed)
                    }
                }
            }
            result = next
        }
        var settings: [AuroraGeodeSetting] = []
        for sources in result {
            var shared: Bool = false
            for later in 0..<sources.count {
                for earlier in 0..<later where sources[earlier].x == sources[later].x
                    && sources[earlier].y == sources[later].y {
                    shared = true
                }
            }
            if collisions || !shared { settings.append(AuroraGeodeSetting(sources: sources)) }
        }
        return settings
    }

    /// The setting of a line "x.y/aim,x.y/aim" (for example "3.1/3,2.1/5"); an unreadable number reads as −1.
    static func setting(_ line: String) -> AuroraGeodeSetting {
        var sources: [AuroraGeodeSource] = []
        for part in line.split(separator: ",", omittingEmptySubsequences: false) {
            let halves: [Substring] = part.split(separator: "/", omittingEmptySubsequences: false)
            let point: [Substring] = halves.count > 0
                ? halves[0].split(separator: ".", omittingEmptySubsequences: false) : []
            let x: Int = point.count > 0 ? Int(point[0]) ?? -1 : -1
            let y: Int = point.count > 1 ? Int(point[1]) ?? -1 : -1
            let aim: Int = halves.count > 1 ? Int(halves[1]) ?? -1 : -1
            sources.append(AuroraGeodeSource(x: x, y: y, aim: aim))
        }
        return AuroraGeodeSetting(sources: sources)
    }
}

/// A small deterministic sequence (Knuth's MMIX constants, as Moire Observatory's tests use).
struct AuroraGeodeLCG {
    /// The current state.
    var state: UInt64

    /// A sequence starting at `seed` (the tests use seed 1).
    init(seed: UInt64) {
        self.state = seed
    }

    /// The next value in 0 ..< `bound` (bound ≥ 1), from the high 32 bits of the next state.
    mutating func next(_ bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 32) % UInt64(max(bound, 1)))
    }
}

/// The independent plain evaluation of the crystal (see the file header). Never uses `RingTurns`, `HalfSpace` or
/// `AuroraGeodeCrystal`.
enum AuroraGeodeReference {
    /// The literal compass, index 0 … 7: E, NE, N, NW, W, SW, S, SE.
    static let compass: [(dx: Int, dy: Int)] = [(dx: 1, dy: 0), (dx: 1, dy: 1), (dx: 0, dy: 1), (dx: -1, dy: 1),
                                                (dx: -1, dy: 0), (dx: -1, dy: -1), (dx: 0, dy: -1), (dx: 1, dy: -1)]

    /// The plain direction of a band: ((v % 8) + 8) % 8.
    static func wrap8(_ value: Int) -> Int {
        ((value % 8) + 8) % 8
    }

    /// The present facets in compass order as (index, a, b, d) with a·x + b·y ≤ d, written from W, H and the cuts:
    /// E (1, 0, W); NE (1, 1, W + H − ne) when ne > 0; N (0, 1, H); NW (−1, 1, H − nw) when nw > 0; W (−1, 0, 0);
    /// SW (−1, −1, −sw) when sw > 0; S (0, −1, 0); SE (1, −1, W − se) when se > 0.
    static func facets(_ level: AuroraGeodeLevel) -> [(index: Int, a: Int, b: Int, d: Int)] {
        let w: Int = level.width
        let h: Int = level.height
        let ne: Int = level.cuts[0]
        let nw: Int = level.cuts[1]
        let sw: Int = level.cuts[2]
        let se: Int = level.cuts[3]
        var result: [(index: Int, a: Int, b: Int, d: Int)] = [(index: 0, a: 1, b: 0, d: w)]
        if ne > 0 { result.append((index: 1, a: 1, b: 1, d: w + h - ne)) }
        result.append((index: 2, a: 0, b: 1, d: h))
        if nw > 0 { result.append((index: 3, a: -1, b: 1, d: h - nw)) }
        result.append((index: 4, a: -1, b: 0, d: 0))
        if sw > 0 { result.append((index: 5, a: -1, b: -1, d: -sw)) }
        result.append((index: 6, a: 0, b: -1, d: 0))
        if se > 0 { result.append((index: 7, a: 1, b: -1, d: w - se)) }
        return result
    }

    /// Whether (x, y) is strictly inside every present facet.
    static func isInterior(_ level: AuroraGeodeLevel, x: Int, y: Int) -> Bool {
        for facet in facets(level) where facet.a * x + facet.b * y >= facet.d { return false }
        return true
    }

    /// The interior points, row-major (y, then x), z = 0.
    static func interior(_ level: AuroraGeodeLevel) -> [GridPoint] {
        var result: [GridPoint] = []
        for y in 0...level.height {
            for x in 0...level.width where isInterior(level, x: x, y: y) {
                result.append(GridPoint(x: x, y: y, z: 0))
            }
        }
        return result
    }

    /// The facets a ray from (x, y) along compass `direction` meets first, ascending: for every facet with
    /// n·v > 0, the fraction t = (d − n·p) / (n·v); the least t by cross-multiplication, all facets on a tie.
    /// [] for a direction outside 0 … 7.
    static func exits(_ level: AuroraGeodeLevel, x: Int, y: Int, direction: Int) -> [Int] {
        if direction < 0 || direction > 7 { return [] }
        let dx: Int = compass[direction].dx
        let dy: Int = compass[direction].dy
        var best: (numerator: Int, denominator: Int)? = nil
        var hits: [Int] = []
        for facet in facets(level) {
            let speed: Int = facet.a * dx + facet.b * dy
            if speed <= 0 { continue }
            let distance: Int = facet.d - (facet.a * x + facet.b * y)
            if let current = best {
                let left: Int = distance * current.denominator
                let right: Int = current.numerator * speed
                if left < right {
                    best = (numerator: distance, denominator: speed)
                    hits = [facet.index]
                } else if left == right {
                    hits.append(facet.index)
                }
            } else {
                best = (numerator: distance, denominator: speed)
                hits = [facet.index]
            }
        }
        return hits
    }

    /// Per source of `setting`, per band 0 … 2: the exits of band b along compass[((aim + b − 1) % 8 + 8) % 8]; three
    /// empty lists for an aim outside 0 … 7.
    static func exits(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> [[[Int]]] {
        var result: [[[Int]]] = []
        for source in setting.sources {
            var fan: [[Int]] = []
            for band in 0..<3 {
                if source.aim < 0 || source.aim > 7 {
                    fan.append([])
                } else {
                    fan.append(exits(level, x: source.x, y: source.y, direction: wrap8(source.aim + band - 1)))
                }
            }
            result.append(fan)
        }
        return result
    }

    /// The 8 aurora masks by compass index (bit b when some band b leaves through the facet).
    static func aurora(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> [Int] {
        var masks: [Int] = [0, 0, 0, 0, 0, 0, 0, 0]
        for fan in exits(level, setting) {
            for band in 0..<fan.count {
                for facet in fan[band] { masks[facet] = masks[facet] | (1 << band) }
            }
        }
        return masks
    }

    /// The physical judgement text: the first dark target band ("dark:f.b"), else the first stray band
    /// ("stray:f.b"), else "solved"; facets in compass order, bands 0 … 2.
    static func judgeText(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String {
        let masks: [Int] = aurora(level, setting)
        let present: [(index: Int, a: Int, b: Int, d: Int)] = facets(level)
        for facet in present {
            for band in 0..<3 {
                let wanted: Bool = (level.targets[facet.index] >> band) & 1 == 1
                let shown: Bool = (masks[facet.index] >> band) & 1 == 1
                if wanted && !shown { return "dark:\(facet.index).\(band)" }
            }
        }
        for facet in present {
            for band in 0..<3 {
                let wanted: Bool = (level.targets[facet.index] >> band) & 1 == 1
                let shown: Bool = (masks[facet.index] >> band) & 1 == 1
                if shown && !wanted { return "stray:\(facet.index).\(band)" }
            }
        }
        return "solved"
    }

    /// "impossible" when `certified`, else ``judgeText(_:_:)``.
    static func judgeText(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, certified: Bool) -> String {
        certified ? "impossible" : judgeText(level, setting)
    }

    /// The setting line: "x.y/aim" per source joined by ",".
    static func line(_ setting: AuroraGeodeSetting) -> String {
        var parts: [String] = []
        for source in setting.sources { parts.append("\(source.x).\(source.y)/\(source.aim)") }
        return parts.joined(separator: ",")
    }

    /// The body of the readout's bands line: "<i>.<b>:<exits joined by +>" joined by ";" (for example
    /// "0.0:2;0.1:2+4;0.2:5;1.0:5;1.1:5;1.2:5+6").
    static func bandsLine(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String {
        var parts: [String] = []
        let fans: [[[Int]]] = exits(level, setting)
        for source in 0..<fans.count {
            for band in 0..<fans[source].count {
                var hits: [String] = []
                for facet in fans[source][band] { hits.append(String(facet)) }
                parts.append("\(source).\(band):" + hits.joined(separator: "+"))
            }
        }
        return parts.joined(separator: ";")
    }

    /// The full readout-hash input text of the contract (§Texts), for a well-formed setting.
    static func readoutText(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String {
        let present: [(index: Int, a: Int, b: Int, d: Int)] = facets(level)
        let masks: [Int] = aurora(level, setting)
        var text: String = "crystal \(level.width) \(level.height) cuts "
        text += "\(level.cuts[0]),\(level.cuts[1]),\(level.cuts[2]),\(level.cuts[3])\n"
        var planes: [String] = []
        var auroras: [String] = []
        var targets: [String] = []
        for facet in present {
            planes.append("\(facet.index):\(facet.a),\(facet.b),\(facet.d)")
            auroras.append("\(facet.index):\(masks[facet.index])")
            targets.append("\(facet.index):\(level.targets[facet.index])")
        }
        var sources: [String] = []
        for index in 0..<setting.sources.count {
            let source: AuroraGeodeSource = setting.sources[index]
            sources.append("\(index):\(source.x).\(source.y)/\(source.aim)")
        }
        text += "facets " + planes.joined(separator: ";") + "\n"
        text += "sources " + sources.joined(separator: ";") + "\n"
        text += "bands " + bandsLine(level, setting) + "\n"
        text += "aurora " + auroras.joined(separator: ";") + "\n"
        text += "targets " + targets.joined(separator: ";") + "\n"
        text += "judgement " + judgeText(level, setting) + "\n"
        return text
    }

    /// The plain successors of `setting` in contract order: every free source ascending, turns to aims 0 … 7 (the
    /// current aim skipped), then steps along compass 0 … 7 onto an interior point no other source holds (the aim
    /// kept).
    static func successors(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> [AuroraGeodeSetting] {
        var result: [AuroraGeodeSetting] = []
        let sources: [AuroraGeodeSource] = setting.sources
        for index in 0..<sources.count {
            var isLocked: Bool = false
            for entry in level.locked where entry == index { isLocked = true }
            if isLocked { continue }
            let current: AuroraGeodeSource = sources[index]
            for aim in 0..<8 where aim != current.aim {
                var changed: [AuroraGeodeSource] = sources
                changed[index] = AuroraGeodeSource(x: current.x, y: current.y, aim: aim)
                result.append(AuroraGeodeSetting(sources: changed))
            }
            for direction in 0..<8 {
                let x: Int = current.x + compass[direction].dx
                let y: Int = current.y + compass[direction].dy
                if !isInterior(level, x: x, y: y) { continue }
                var taken: Bool = false
                for other in sources where other.x == x && other.y == y { taken = true }
                if taken { continue }
                var changed: [AuroraGeodeSource] = sources
                changed[index] = AuroraGeodeSource(x: x, y: y, aim: current.aim)
                result.append(AuroraGeodeSetting(sources: changed))
            }
        }
        return result
    }

    /// The edit distance of every setting reachable from the stored start (plain breadth-first search with
    /// ``successors(_:_:)``). Meant for levels of a few thousand settings.
    static func reachable(_ level: AuroraGeodeLevel) -> [AuroraGeodeSetting: Int] {
        let start: AuroraGeodeSetting = level.startSetting
        var distance: [AuroraGeodeSetting: Int] = [start: 0]
        var queue: [AuroraGeodeSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: AuroraGeodeSetting = queue[head]
            head += 1
            let here: Int = distance[current] ?? 0
            for next in successors(level, current) where distance[next] == nil {
                distance[next] = here + 1
                queue.append(next)
            }
        }
        return distance
    }

    /// The number of shortest edit sequences from the stored start to `target` (0 when it is unreachable).
    static func shortestCount(_ level: AuroraGeodeLevel, to target: AuroraGeodeSetting) -> Int {
        let start: AuroraGeodeSetting = level.startSetting
        var distance: [AuroraGeodeSetting: Int] = [start: 0]
        var ways: [AuroraGeodeSetting: Int] = [start: 1]
        var queue: [AuroraGeodeSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: AuroraGeodeSetting = queue[head]
            head += 1
            let here: Int = distance[current] ?? 0
            let count: Int = ways[current] ?? 0
            for next in successors(level, current) {
                if distance[next] == nil {
                    distance[next] = here + 1
                    ways[next] = 0
                    queue.append(next)
                }
                if distance[next] == here + 1 { ways[next] = (ways[next] ?? 0) + count }
            }
        }
        return ways[target] ?? 0
    }
}
