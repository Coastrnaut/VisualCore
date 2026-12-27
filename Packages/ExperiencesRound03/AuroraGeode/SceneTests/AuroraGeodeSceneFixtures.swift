// AuroraGeodeSceneFixtures — feature R03-G23-04 T-R03G2304-006 (agent B) (FR-R03G2304-001 … 010; SC-R03G2304-001 …
// 005; tasks.md §Fixtures; contracts/scene.md §3, §7). Shared by the scene suite and the probe suite:
// - `AuroraGeodeSceneFixtures`: the ten literal levels of R03-G23-01 with their pinned fingerprints, fx-small's
//   solution `3.1/3,2.1/5` and the four edits that reach it, and the shared statics (each computed once per process,
//   in parallel, every result stored at its index; no mesh is kept):
//   `loaded` the bundled curriculum, `witnesses` the 411 witness settings, `sweep` the 800 focus scenes (row index
//   entry · 8 + which · 4 + tier; which 0 start, 1 target), `fixtureScenes` five fixture scenes on four tiers,
//   `stepRows` the 311 witness edits at tier 3, `cacheWalk` one `AuroraGeodeSceneCache` per level over its witness
//   settings at tier 3, `counterexampleCounts` the counts of spec §Counterexamples;
// - `AuroraGeodeSceneTruth`: the kernel's rules written again from the rule text (planes, first exits by
//   cross-multiplication, auroras, judgement, readout text, board reasons). It never calls `AuroraGeodeCrystal`;
// - `AuroraGeodeSceneModel`: layout, shapes, counts, records and cache keys written again from the spec (C1 … C7). It
//   never calls the scene target. Its shapes are rebuilt from the shared builders with this file's own constants.
//
// A compiled part is taken apart into its shapes (vertices joined by a triangle or an equal position), and each shape
// is matched with one shape of the model by vertex count and centre, then point by point. So the tests do not depend
// on the order in which a part merges its shapes. Explicit types, plain loops, no random draw, no clock.
import AuroraGeodeCore
import Dispatch
import Foundation
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import AuroraGeodeScene

// MARK: - Fixtures

/// The ten fixed levels of R03-G23-01 (`AuroraGeodeTestFixtures.swift`), rebuilt here because a test target cannot
/// import another; `fixturesAreR03G2301s` compares their fingerprints.
///
/// Every member is deterministic; a level costs its own checks.
enum AuroraGeodeSceneFixtures {
    typealias Level = AuroraGeodeLevel
    typealias Setting = AuroraGeodeSetting

    /// The ten pinned fingerprints, in the order of ``all()`` (AuroraGeodeLevelTests.swift:33 … :42).
    static let fingerprints: [String] = [
        "88677afc9e47b386aef20cde6d72fa52202415a86f73cc883426718a9b458d13",
        "2b58cd70d4500a06105f1f7d0ca3d19eeb2b4b1e11219e48c531a1302672246a",
        "f518165de40570db0d33348669eb0f69e1051f85d506835a7b61574ef639318f",
        "2bebdce543bd38a3dd3f97a4548fa93e81955381983ba9f1a0a8090135c0ab93",
        "5db1dbfedde3e21c7ae66ba2a55c6b3ab7c24a5ce8687b6b380ec11dc5d10b1b",
        "36a1ec2d7b168b89d3f692f5d82b0973b9e90fbb033b301392c1d41812b21778",
        "6dc329aa582b821a5ba403a3c779ae8cb42ab9b80a66eed288f030a292509e20",
        "20462989c7b4213a7cfaa9ef0bd51ff3e3900c10ce959eff7c142824be00d4b1",
        "8c9107b96b6ea805552b9a07a8073d4f7e81e391c911b76ec6799e3101c34829",
        "0684c08c7337b9265896ff75a619ec110ad07689703a0b1ef7ca5bacefbd0dd7",
    ]

    /// fx-small's solving setting, `3.1/3,2.1/5`.
    static let fxSmallSolution: Setting = Setting(sources: [AuroraGeodeSource(x: 3, y: 1, aim: 3),
                                                            AuroraGeodeSource(x: 2, y: 1, aim: 5)])

    /// The four edits from fx-small's start to ``fxSmallSolution``: step source 1 W, step source 0 S twice, turn
    /// source 0 to aim 3 (contract §7).
    static let fxEdits: [AuroraGeodeEdit] = [
        AuroraGeodeEdit(source: 1, kind: .step, direction: 4), AuroraGeodeEdit(source: 0, kind: .step, direction: 6),
        AuroraGeodeEdit(source: 0, kind: .step, direction: 6), AuroraGeodeEdit(source: 0, kind: .turn, direction: 3),
    ]

    /// The five lines that path passes.
    static let fxPathLines: [String] = ["3.3/2,3.1/5", "3.3/2,2.1/5", "3.2/2,2.1/5", "3.1/2,2.1/5", "3.1/3,2.1/5"]

    /// r03-g23-fx-small: 5 × 4, SW 2 and SE 2; start `3.3/2,3.1/5` dark:4.1.
    static func fxSmall() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-fx-small", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [3, 3], sourceY: [3, 1],
                  aims: [2, 5], targets: [0, 0, 3, 0, 2, 7, 4, 0], budget: 6)
    }

    /// r03-g23-cx-opposite: the same crystal, one source, certified impossible.
    static func cxOpposite() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-cx-opposite", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [2], sourceY: [2],
                  aims: [0], targets: [2, 0, 0, 0, 2, 0, 0, 0], budget: 3, certifiedImpossible: true)
    }

    /// r03-g23-cx-spill: the same crystal, one source, certified impossible; start `3.2/0` physically dark:5.0.
    static func cxSpill() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-cx-spill", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [3], sourceY: [2],
                  aims: [0], targets: [0, 0, 0, 0, 0, 7, 0, 0], budget: 3, certifiedImpossible: true)
    }

    /// r03-g23-cx-collide: the same crystal, two sources, certified impossible.
    static func cxCollide() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-cx-collide", width: 5, height: 4, cuts: [0, 0, 2, 2], sourceX: [2, 4],
                  sourceY: [1, 3], aims: [0, 4], targets: [5, 0, 7, 0, 4, 0, 1, 3], budget: 6,
                  certifiedImpossible: true)
    }

    /// r03-g23-solo: 6 × 5, NE 1 and SE 2, one source.
    static func solo() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-solo", width: 6, height: 5, cuts: [1, 0, 0, 2], sourceX: [2], sourceY: [4],
                  aims: [0], targets: [1, 2, 4, 0, 0, 0, 0, 1], budget: 5)
    }

    /// r03-g23-locked: 6 × 5, NW 2 (5 facets), source 0 locked; start `5.1/5,4.3/5` dark:2.0.
    static func locked() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-locked", width: 6, height: 5, cuts: [0, 2, 0, 0], sourceX: [5, 4], sourceY: [1, 3],
                  aims: [5, 5], locked: [0], targets: [0, 0, 7, 4, 1, 0, 6, 0], budget: 3)
    }

    /// r03-g23-plain: 4 × 4 without cuts, two sources.
    static func plain() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-plain", width: 4, height: 4, cuts: [0, 0, 0, 0], sourceX: [2, 1], sourceY: [3, 2],
                  aims: [4, 6], targets: [7, 0, 2, 0, 4, 0, 0, 0], budget: 6)
    }

    /// r03-g23-bevels: 6 × 6 with every bevel, one source.
    static func bevels() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-bevels", width: 6, height: 6, cuts: [2, 1, 2, 1], sourceX: [5], sourceY: [1],
                  aims: [6], targets: [0, 0, 0, 1, 2, 6, 4, 0], budget: 4)
    }

    /// r03-g23-wide: 10 × 10 with every bevel, four sources; start `6.8/6,5.4/6,7.1/1,7.2/3` dark:0.0, 21 parts.
    static func wide() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-wide", width: 10, height: 10, cuts: [3, 2, 3, 2], sourceX: [6, 5, 7, 7],
                  sourceY: [8, 4, 1, 2], aims: [6, 6, 1, 3], targets: [3, 6, 6, 4, 3, 4, 1, 2], budget: 40)
    }

    /// r03-g23-tight: 4 × 4, NE 1 (5 facets), one source.
    static func tight() throws(AuroraGeodeError) -> Level {
        try Level(id: "r03-g23-tight", width: 4, height: 4, cuts: [1, 0, 0, 0], sourceX: [1], sourceY: [2],
                  aims: [7], targets: [1, 2, 6, 0, 0, 0, 0, 0], budget: 1)
    }

    /// The ten levels, in the order of ``fingerprints``.
    static func all() throws(AuroraGeodeError) -> [Level] {
        [try fxSmall(), try cxOpposite(), try cxSpill(), try cxCollide(), try solo(), try locked(), try plain(),
         try bevels(), try wide(), try tight()]
    }
}

// MARK: - Truth

/// What the rules say of a level under a setting, evaluated again from the rule text of R03-G23-01 with integers and
/// cross-multiplication only. It never calls `AuroraGeodeCrystal`; `readoutIsTheKernels` compares the two.
///
/// Cost: at most 12 bands against 8 planes. Deterministic.
struct AuroraGeodeSceneTruth: Sendable {
    /// A present facet a · x + b · y ≤ d.
    struct Plane: Sendable, Equatable {
        /// The compass index, 0 E … 7 SE.
        let index: Int
        /// The coefficient of x.
        let a: Int
        /// The coefficient of y.
        let b: Int
        /// The offset.
        let d: Int
    }

    /// One band: the facets it leaves through and its exit distance `slack` ÷ `rate` in steps of (`dx`, `dy`).
    struct Band: Sendable, Equatable {
        /// One facet, or two at a corner, ascending.
        let facets: [Int]
        /// The numerator of the exit distance.
        let slack: Int
        /// Its denominator, 1 or 2.
        let rate: Int
        /// The step along x.
        let dx: Int
        /// The step along y.
        let dy: Int
    }

    /// The physical verdict.
    enum Verdict: Sendable, Equatable {
        /// Every target band is received and no other.
        case solved
        /// The first target band that is missing.
        case dark(facet: Int, band: Int)
        /// The first band outside the target.
        case stray(facet: Int, band: Int)

        /// "solved", "dark:<k>.<b>" or "stray:<k>.<b>".
        var text: String {
            switch self {
            case .solved: return "solved"
            case .dark(let facet, let band): return "dark:\(facet).\(band)"
            case .stray(let facet, let band): return "stray:\(facet).\(band)"
            }
        }
    }

    /// The present facets in compass order.
    let planes: [Plane]
    /// Per source its three bands.
    let bands: [[Band]]
    /// Eight aurora masks, bit b for band b; 0 on an absent facet.
    let masks: [Int]
    /// The physical verdict.
    let verdict: Verdict
    /// The judgement text: "impossible" on a certified-impossible level, else the verdict's.
    let judgement: String
    /// SHA-256 of the readout text.
    let readout: String

    /// The facets' compass indices.
    var facets: [Int] {
        var indices: [Int] = []
        for plane in planes { indices.append(plane.index) }
        return indices
    }

    /// Evaluates `level` under `setting`, which should be a board.
    init(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) {
        let planes: [Plane] = Self.planes(level)
        var bands: [[Band]] = []
        var masks: [Int] = [0, 0, 0, 0, 0, 0, 0, 0]
        for source in setting.sources {
            var fan: [Band] = []
            for b in 0..<3 {
                let band: Band = Self.ray(planes, x: source.x, y: source.y, direction: source.aim + b - 1)
                for facet in band.facets { masks[facet] |= 1 << b }
                fan.append(band)
            }
            bands.append(fan)
        }
        let verdict: Verdict = Self.verdict(level, planes, masks)
        self.planes = planes
        self.bands = bands
        self.masks = masks
        self.verdict = verdict
        self.judgement = level.certifiedImpossible ? "impossible" : verdict.text
        self.readout = StableHash.sha256Hex(Array(Self.text(level, setting, planes, bands, masks, verdict).utf8))
    }

    /// The compass step of direction `k`, wrapped into 0 … 7.
    static func step(_ k: Int) -> (dx: Int, dy: Int) {
        let dx: [Int] = [1, 1, 0, -1, -1, -1, 0, 1]
        let dy: [Int] = [0, 1, 1, 1, 0, -1, -1, -1]
        let wrapped: Int = ((k % 8) + 8) % 8
        return (dx[wrapped], dy[wrapped])
    }

    /// The four sides, and a bevel for each positive cut (NE, NW, SW, SE), in compass order.
    static func planes(_ level: AuroraGeodeLevel) -> [Plane] {
        let w: Int = level.width
        let h: Int = level.height
        let cuts: [Int] = level.cuts
        var result: [Plane] = [Plane(index: 0, a: 1, b: 0, d: w)]
        if cuts[0] > 0 { result.append(Plane(index: 1, a: 1, b: 1, d: w + h - cuts[0])) }
        result.append(Plane(index: 2, a: 0, b: 1, d: h))
        if cuts[1] > 0 { result.append(Plane(index: 3, a: -1, b: 1, d: h - cuts[1])) }
        result.append(Plane(index: 4, a: -1, b: 0, d: 0))
        if cuts[2] > 0 { result.append(Plane(index: 5, a: -1, b: -1, d: -cuts[2])) }
        result.append(Plane(index: 6, a: 0, b: -1, d: 0))
        if cuts[3] > 0 { result.append(Plane(index: 7, a: 1, b: -1, d: w - cuts[3])) }
        return result
    }

    /// Whether (`x`, `y`) lies strictly inside every plane.
    static func isInside(_ planes: [Plane], x: Int, y: Int) -> Bool {
        for plane in planes where plane.a * x + plane.b * y >= plane.d { return false }
        return true
    }

    /// The interior lattice points, by y, then x.
    static func interior(_ level: AuroraGeodeLevel) -> [(x: Int, y: Int)] {
        let planes: [Plane] = planes(level)
        var points: [(x: Int, y: Int)] = []
        for y in 0...level.height {
            for x in 0...level.width where isInside(planes, x: x, y: y) { points.append((x, y)) }
        }
        return points
    }

    /// The facets a ray meets first: least slack ÷ rate over the planes it approaches, compared by
    /// cross-multiplication; two facets at a corner.
    static func ray(_ planes: [Plane], x: Int, y: Int, direction: Int) -> Band {
        let step: (dx: Int, dy: Int) = step(direction)
        var found: [Int] = []
        var bestSlack: Int = 0
        var bestRate: Int = 1
        for plane in planes {
            let rate: Int = plane.a * step.dx + plane.b * step.dy
            if rate <= 0 { continue }
            let slack: Int = plane.d - plane.a * x - plane.b * y
            let order: Int = slack * bestRate - bestSlack * rate
            if found.isEmpty || order < 0 {
                found = [plane.index]
                bestSlack = slack
                bestRate = rate
            } else if order == 0 {
                found.append(plane.index)
            }
        }
        return Band(facets: found, slack: bestSlack, rate: bestRate, dx: step.dx, dy: step.dy)
    }

    /// Facets in compass order, bands 0 … 2: the first missing target band, else the first band outside the target.
    static func verdict(_ level: AuroraGeodeLevel, _ planes: [Plane], _ masks: [Int]) -> Verdict {
        for plane in planes {
            let missing: Int = level.targets[plane.index] & ~masks[plane.index]
            for b in 0..<3 where (missing >> b) & 1 == 1 { return .dark(facet: plane.index, band: b) }
        }
        for plane in planes {
            let extra: Int = masks[plane.index] & ~level.targets[plane.index]
            for b in 0..<3 where (extra >> b) & 1 == 1 { return .stray(facet: plane.index, band: b) }
        }
        return .solved
    }

    /// The readout text of R03-G23-01: seven lines, each ended by LF.
    static func text(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, _ planes: [Plane], _ bands: [[Band]],
                     _ masks: [Int], _ verdict: Verdict) -> String {
        var facetTexts: [String] = []
        var auroraTexts: [String] = []
        var targetTexts: [String] = []
        for plane in planes {
            facetTexts.append("\(plane.index):\(plane.a),\(plane.b),\(plane.d)")
            auroraTexts.append("\(plane.index):\(masks[plane.index])")
            targetTexts.append("\(plane.index):\(level.targets[plane.index])")
        }
        var sourceTexts: [String] = []
        var bandTexts: [String] = []
        for (i, source) in setting.sources.enumerated() {
            sourceTexts.append("\(i):\(source.x).\(source.y)/\(source.aim)")
            for (b, band) in bands[i].enumerated() {
                bandTexts.append("\(i).\(b):" + AuroraGeodeSceneModel.joined(band.facets, "+"))
            }
        }
        var text: String = "crystal \(level.width) \(level.height) cuts "
        text += AuroraGeodeSceneModel.joined(level.cuts, ",") + "\n"
        text += "facets " + facetTexts.joined(separator: ";") + "\n"
        text += "sources " + sourceTexts.joined(separator: ";") + "\n"
        text += "bands " + bandTexts.joined(separator: ";") + "\n"
        text += "aurora " + auroraTexts.joined(separator: ";") + "\n"
        text += "targets " + targetTexts.joined(separator: ";") + "\n"
        return text + "judgement " + verdict.text + "\n"
    }

    /// The first board reason in the order of FR-R03G2304-012, or nil on a board.
    static func boardReason(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String? {
        let sources: [AuroraGeodeSource] = setting.sources
        if sources.count != level.aims.count { return "sources" }
        let planes: [Plane] = planes(level)
        for (i, source) in sources.enumerated() {
            if source.aim < 0 || source.aim > 7 { return "aim \(i)" }
            if !isInside(planes, x: source.x, y: source.y) { return "point \(i)" }
            for other in sources[0..<i] where other.x == source.x && other.y == source.y { return "shared \(i)" }
        }
        for i in level.locked {
            let stored: [Int] = [level.sourceX[i], level.sourceY[i], level.aims[i]]
            if [sources[i].x, sources[i].y, sources[i].aim] != stored { return "locked \(i)" }
        }
        return nil
    }
}

// MARK: - Model

/// Vertices and triangles of a shape, a part or a scene.
struct AuroraGeodeCount: Sendable, Equatable {
    /// Vertices.
    let v: Int
    /// Triangles.
    let t: Int

    /// The componentwise sum.
    static func + (a: AuroraGeodeCount, b: AuroraGeodeCount) -> AuroraGeodeCount {
        AuroraGeodeCount(v: a.v + b.v, t: a.t + b.t)
    }

    /// `k` copies.
    static func * (k: Int, a: AuroraGeodeCount) -> AuroraGeodeCount { AuroraGeodeCount(v: k * a.v, t: k * a.t) }
}

/// One expected shape of a part: what it is, which facet, source or point it belongs to, its size and its centre.
struct AuroraGeodePiece: Sendable {
    /// What the shape stands for.
    enum Role: String, Sendable {
        case bed, crystal, pane, pin, badge, ball, block, pip, rod, rodMark, bead, curtain, crown, ring, frame, diamond
    }

    /// The shape and its size in world units.
    enum Form: Sendable {
        /// The level's own half-planes as an exact chamfered slab.
        case slab(AuroraGeodeLevel)
        /// A bevelled box whose own x, y and z point along `along`, up and `outward`.
        case box(size: Vec3, bevel: Double, segments: Int, along: Vec3, outward: Vec3)
        /// A sphere.
        case ball(radius: Double, segments: Int)
        /// A capsule.
        case rod(from: Vec3, to: Vec3, radius: Double, segments: Int)
        /// A flat glyph prism: 0 circle, 1 triangle, 2 square, 3 diamond.
        case prism(glyph: Int, radius: Double, depth: Double)
        /// A disc (`inner` 0) or a ring.
        case band(inner: Double, outer: Double, height: Double, segments: Int)
    }

    /// What the shape stands for.
    let role: Role
    /// The facet, the source or 0.
    let owner: Int
    /// The band, the pip, the pin's place or 0.
    let lane: Int
    /// The shape.
    let form: Form
    /// Its centre.
    let centre: Vec3

    /// "<role> <owner>.<lane>".
    var name: String { "\(role.rawValue) \(owner).\(lane)" }

    /// The counts by the builders' formulas (spec §Model predictions).
    var count: AuroraGeodeCount {
        switch form {
        case .slab(let level): return AuroraGeodeSceneModel.crystalCount(AuroraGeodeSceneTruth.planes(level).count)
        case .box(_, _, let segments, _, _): return AuroraGeodeSceneModel.boxCount(segments)
        case .ball(_, let segments): return AuroraGeodeSceneModel.ballCount(segments)
        case .rod(_, _, _, let segments): return AuroraGeodeSceneModel.rodCount(segments)
        case .prism(let glyph, _, _): return AuroraGeodeSceneModel.glyphCount(glyph)
        case .band(let inner, _, _, let segments):
            return inner == 0 ? AuroraGeodeSceneModel.discCount(segments) : AuroraGeodeSceneModel.ringCount(segments)
        }
    }

    /// The centre of the shape's bounding box: the centre, but a triangle reaches radius to −z and radius ÷ 2 to +z.
    var anchor: Vec3 {
        if case .prism(1, let radius, _) = form { return Vec3(centre.x, centre.y, centre.z - radius / 4) }
        return centre
    }

    /// The shape from the shared builders. Cost: O(vertices).
    func mesh() throws -> Mesh {
        switch form {
        case .slab(let level):
            return try AuroraGeodeSceneModel.slab(level)
        case .box(let size, let bevel, let segments, let along, let outward):
            let box: Mesh = try Mesh.bevelledBox(size: size, radius: bevel, segments: segments)
            return try box.framed(origin: centre, x: along, y: Vec3(0, 1, 0), z: outward)
        case .ball(let radius, let segments):
            return try Mesh.sphere(centre: centre, radius: radius, segments: segments)
        case .rod(let from, let to, let radius, let segments):
            return try Mesh.capsule(from: from, to: to, radius: radius, segments: segments)
        case .prism(let glyph, let radius, let depth):
            let outline: [Vec2] = try MeshOutline.glyphShape(glyph, circumradius: radius)
            return try Mesh.flatPrism(outline: outline, depth: depth, centre: centre)
        case .band(let inner, let outer, let height, let segments):
            let band: Mesh = try Mesh.band(inner: inner, outer: outer, bottom: -height / 2, top: height / 2,
                                           segments: segments)
            return band.translated(by: centre)
        }
    }
}

/// The scene written again from the spec (C1 … C7; data-model.md §Placement constants).
///
/// Every member is a pure function; none calls the scene target.
enum AuroraGeodeSceneModel {
    typealias Level = AuroraGeodeLevel
    typealias Setting = AuroraGeodeSetting
    typealias Truth = AuroraGeodeSceneTruth
    typealias Piece = AuroraGeodePiece

    /// One detail row written again (C6).
    struct Detail: Sendable, Equatable {
        /// Bevel segments of panes, curtains and blocks.
        let bevel: Int
        /// Sphere segments of a free source.
        let ball: Int
        /// Capsule segments of the rods.
        let rod: Int
        /// Sphere segments of pips and corner beads.
        let small: Int
    }

    /// Detail rows 0 … 3.
    static let details: [Detail] = [Detail(bevel: 3, ball: 6, rod: 3, small: 3),
                                    Detail(bevel: 2, ball: 5, rod: 3, small: 3),
                                    Detail(bevel: 2, ball: 4, rod: 2, small: 2),
                                    Detail(bevel: 1, ball: 3, rod: 2, small: 2)]

    // Bed, slab and pins.
    static let lightY: Double = 0.65
    static let bedMargin: Double = 1.10
    static let bedTop: Double = 0.10
    static let slabTop: Double = 0.35
    static let roundSegments: Int = 48
    static let pinRadius: Double = 0.05
    // Facet shapes: the lane pitch, panes, curtains with their crowns, target badges.
    static let lane: Double = 0.30
    static let paneOut: Double = 0.09
    static let paneTop: Double = 0.55
    static let paneThick: Double = 0.08
    static let thinBevel: Double = 0.02
    static let curtainOut: Double = 0.36
    static let curtainWide: Double = 0.22
    static let curtainLow: Double = 0.12
    static let curtainTop: Double = 1.02
    static let curtainThick: Double = 0.05
    static let glyphRadius: Double = 0.12
    static let crownDepth: Double = 0.03
    static let crownY: Double = 1.05
    static let badgeOut: Double = 0.70
    static let badgeDepth: Double = 0.04
    static let badgeY: Double = 0.12
    // Sources and fans.
    static let ballRadius: Double = 0.20
    static let blockEdge: Double = 0.32
    static let blockBevel: Double = 0.04
    static let pipRadius: Double = 0.04
    static let pipY: Double = 0.95
    static let pipPitch: Double = 0.10
    static let rodRadius: Double = 0.03
    static let rodStart: Double = 0.28
    static let markRadius: Double = 0.10
    static let markDepth: Double = 0.03
    static let markY: Double = 0.71
    static let beadRadius: Double = 0.07
    // The verdict.
    static let ringInner: Double = 0.14
    static let ringOuter: Double = 0.04
    static let ringTop: Double = 0.16
    static let frameInner: Double = 0.18
    static let frameOuter: Double = 0.24
    static let frameLow: Double = 0.20
    static let frameTop: Double = 0.26
    static let diamondRadius: Double = 0.16
    static let diamondDepth: Double = 0.05
    static let diamondY: Double = 1.20

    /// The gaps of `PROBE gaps`, in its order, from the constants above (contract §7).
    static let gaps: [(name: String, value: Double)] = [
        ("curtain-curtain", lane - curtainWide),
        ("badge-badge", lane - 2 * glyphRadius),
        ("glyph-curtain", crownY - crownDepth / 2 - curtainTop),
        ("mark-rod", markY - markDepth / 2 - (lightY + rodRadius)),
        ("pip-pip", pipPitch - 2 * pipRadius),
        ("ball-pip", pipY - pipRadius - (lightY + ballRadius)),
        ("rod-ball", rodStart - rodRadius - ballRadius),
        ("frame-badge", frameInner * 0.5.squareRoot() - glyphRadius),
        ("pane-light", lightY - rodRadius - paneTop),
    ]

    // MARK: Counts (the shared builders' formulas)

    /// A sphere of `g` segments.
    static func ballCount(_ g: Int) -> AuroraGeodeCount { AuroraGeodeCount(v: 4 * g * g + 1, t: 8 * g * g - 4 * g) }

    /// A capsule of `g` segments.
    static func rodCount(_ g: Int) -> AuroraGeodeCount {
        AuroraGeodeCount(v: 2 * g * (2 * g + 1) + 2, t: 8 * g * g)
    }

    /// A bevelled box of `s` segments.
    static func boxCount(_ s: Int) -> AuroraGeodeCount {
        let side: Int = 2 * s + 2
        let quads: Int = 2 * s + 1
        return AuroraGeodeCount(v: 6 * side * side - 4, t: 12 * quads * quads)
    }

    /// The flat prism of glyph 0 … 3 (12, 3, 4 or 4 outline points).
    static func glyphCount(_ glyph: Int) -> AuroraGeodeCount {
        let points: Int = glyph == 0 ? 12 : (glyph == 1 ? 3 : 4)
        return AuroraGeodeCount(v: 6 * points, t: 4 * points - 4)
    }

    /// A disc of `s` segments.
    static func discCount(_ s: Int) -> AuroraGeodeCount { AuroraGeodeCount(v: 2 * (s + 1) + 2, t: 4 * s) }

    /// A ring of `s` segments.
    static func ringCount(_ s: Int) -> AuroraGeodeCount { AuroraGeodeCount(v: 5 * (s + 1), t: 8 * s) }

    /// The chamfered slab of `n` facets.
    static func crystalCount(_ n: Int) -> AuroraGeodeCount { AuroraGeodeCount(v: 24 * n, t: 16 * n - 4) }

    /// The 22 parts of the rules bound in scene order: 8 facets, 81 points, 24 bands wanted and lit, 4 sources of
    /// which 3 are locked, 12 spills, solved.
    static func rulesBound(row: Int) -> [(kind: AuroraGeodeScenePartKind, index: Int, count: AuroraGeodeCount)] {
        let d: Detail = details[row]
        let glyphs: AuroraGeodeCount = glyphCount(0) + glyphCount(1) + glyphCount(2)
        var parts: [(kind: AuroraGeodeScenePartKind, index: Int, count: AuroraGeodeCount)] = [
            (.ground, 0, discCount(roundSegments)), (.crystal, 0, crystalCount(8)), (.panes, 0, 8 * boxCount(d.bevel)),
            (.lattice, 0, 81 * ballCount(2)), (.target, 0, 8 * glyphs),
        ]
        for i in 0..<4 {
            let mark: AuroraGeodeCount = i == 0 ? ballCount(d.ball) : boxCount(d.bevel)
            parts.append((.source, i, mark + (i + 1) * ballCount(d.small)))
        }
        for i in 0..<4 { parts.append((.fan, i, 3 * rodCount(d.rod) + glyphs + 3 * ballCount(d.small))) }
        for k in 0..<8 { parts.append((.aurora, k, 3 * boxCount(d.bevel) + glyphs)) }
        parts.append((.verdict, 0, ringCount(roundSegments)))
        return parts
    }

    // MARK: Layout

    /// The world place of lattice coordinates (`x`, `y`) at height `h`: x to the east, y to the north (−z).
    static func world(_ level: Level, _ x: Double, _ y: Double, _ h: Double) -> Vec3 {
        Vec3(x - Double(level.width) / 2, h, Double(level.height) / 2 - y)
    }

    /// The bed's radius ½ √(W² + H²) + 1.10.
    static func bedRadius(_ level: Level) -> Double {
        let square: Double = Double(level.width * level.width + level.height * level.height)
        return square.squareRoot() / 2 + bedMargin
    }

    /// The two corners of facet `k`, counter-clockwise seen from above, as lattice points.
    static func corners(_ level: Level, _ k: Int) -> (a: (Int, Int), b: (Int, Int)) {
        let w: Int = level.width
        let h: Int = level.height
        let ne: Int = level.cuts[0]
        let nw: Int = level.cuts[1]
        let sw: Int = level.cuts[2]
        let se: Int = level.cuts[3]
        switch k {
        case 0: return ((w, se), (w, h - ne))
        case 1: return ((w, h - ne), (w - ne, h))
        case 2: return ((w - ne, h), (nw, h))
        case 3: return ((nw, h), (0, h - nw))
        case 4: return ((0, h - nw), (0, sw))
        case 5: return ((0, sw), (sw, 0))
        case 6: return ((sw, 0), (w - se, 0))
        default: return ((w - se, 0), (w, se))
        }
    }

    /// The edge middle at y 0, the unit vectors outward and along, and the edge length of facet `k`.
    static func frame(_ level: Level, _ k: Int) -> (middle: Vec3, outward: Vec3, along: Vec3, length: Double) {
        let ends: (a: (Int, Int), b: (Int, Int)) = corners(level, k)
        let middle: Vec3 = world(level, Double(ends.a.0 + ends.b.0) / 2, Double(ends.a.1 + ends.b.1) / 2, 0)
        let step: (dx: Int, dy: Int) = Truth.step(k)
        let unit: Double = step.dx != 0 && step.dy != 0 ? 0.5.squareRoot() : 1
        let dx: Double = Double(step.dx) * unit
        let dy: Double = Double(step.dy) * unit
        let ex: Double = Double(ends.b.0 - ends.a.0)
        let ey: Double = Double(ends.b.1 - ends.a.1)
        return (middle, Vec3(dx, 0, -dy), Vec3(-dy, 0, -dx), (ex * ex + ey * ey).squareRoot())
    }

    /// The point `out` outward of facet `k`, in lane `band` (nil: the middle), at height `y`.
    static func spot(_ level: Level, _ k: Int, out: Double, band: Int?, y: Double) -> Vec3 {
        let f: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = frame(level, k)
        var shift: Double = 0
        if let band { shift = Double(band - 1) * lane }
        let flat: Vec3 = f.middle + f.outward * out + f.along * shift
        return Vec3(flat.x, y, flat.z)
    }

    /// The exit point of a band at light height, and its distance from the source.
    static func exit(_ level: Level, _ source: AuroraGeodeSource, _ band: Truth.Band) -> (point: Vec3, length: Double) {
        let steps: Double = Double(band.slack) / Double(band.rate)
        let x: Double = Double(source.x) + steps * Double(band.dx)
        let y: Double = Double(source.y) + steps * Double(band.dy)
        let unit: Double = Double(band.dx * band.dx + band.dy * band.dy).squareRoot()
        return (world(level, x, y, lightY), steps * unit)
    }

    /// The highest point of a scene: a curtain's crown, the last source's highest pip or the stray diamond.
    static func topY(_ level: Level, _ truth: Truth) -> Double {
        let crown: Double = crownY + crownDepth / 2
        let pip: Double = pipY + pipPitch * Double(level.aims.count - 1) + pipRadius
        var top: Double = max(crown, pip)
        if case .stray = truth.verdict { top = max(top, diamondY + diamondDepth / 2) }
        return top
    }

    // MARK: Records (contract §3)

    /// The values joined by `separator`.
    static func joined(_ values: [Int], _ separator: String) -> String {
        var texts: [String] = []
        for value in values { texts.append("\(value)") }
        return texts.joined(separator: separator)
    }

    /// The word of a kind in records and digests.
    static func word(_ kind: AuroraGeodeScenePartKind) -> String {
        switch kind {
        case .ground: return "ground"
        case .crystal: return "crystal"
        case .panes: return "panes"
        case .lattice: return "lattice"
        case .target: return "target"
        case .source: return "source"
        case .fan: return "fan"
        case .aurora: return "aurora"
        case .verdict: return "verdict"
        }
    }

    /// The colour role of a kind (one per kind).
    static func role(_ kind: AuroraGeodeScenePartKind) -> AuroraGeodeSceneColorRole {
        switch kind {
        case .ground: return .ground
        case .crystal: return .crystal
        case .panes: return .panes
        case .lattice: return .lattice
        case .target: return .target
        case .source: return .source
        case .fan: return .fan
        case .aurora: return .aurora
        case .verdict: return .verdict
        }
    }

    /// The parts in scene order.
    static func parts(_ level: Level, _ truth: Truth) -> [(kind: AuroraGeodeScenePartKind, index: Int)] {
        var parts: [(kind: AuroraGeodeScenePartKind, index: Int)] = [(.ground, 0), (.crystal, 0), (.panes, 0),
                                                                    (.lattice, 0), (.target, 0)]
        for i in 0..<level.aims.count { parts.append((.source, i)) }
        for i in 0..<level.aims.count { parts.append((.fan, i)) }
        for k in truth.facets where truth.masks[k] != 0 { parts.append((.aurora, k)) }
        parts.append((.verdict, 0))
        return parts
    }

    /// The records of one part.
    static func records(_ level: Level, _ setting: Setting, _ truth: Truth, _ kind: AuroraGeodeScenePartKind,
                        _ index: Int) -> String {
        switch kind {
        case .ground:
            return "\(level.width),\(level.height)"
        case .crystal:
            return "\(level.width),\(level.height)|" + joined(level.cuts, ",")
        case .panes:
            return joined(truth.facets, ",")
        case .lattice:
            return "\(Truth.interior(level).count)"
        case .target:
            var texts: [String] = []
            for k in truth.facets where level.targets[k] != 0 { texts.append("\(k):\(level.targets[k])") }
            return texts.joined(separator: ";")
        case .source:
            let source: AuroraGeodeSource = setting.sources[index]
            return "\(source.x).\(source.y)" + (level.locked.contains(index) ? "l" : "")
        case .fan:
            let source: AuroraGeodeSource = setting.sources[index]
            var texts: [String] = []
            for band in truth.bands[index] { texts.append(joined(band.facets, "+")) }
            return "\(source.x).\(source.y)/\(source.aim)|" + texts.joined(separator: ";")
        case .aurora:
            return "\(truth.masks[index])"
        case .verdict:
            return truth.verdict.text
        }
    }

    /// The whole records text.
    static func recordsText(_ level: Level, _ setting: Setting, _ truth: Truth) -> String {
        var text: String = ""
        for part in parts(level, truth) {
            text += "\(word(part.kind)) \(part.index) " + records(level, setting, truth, part.kind, part.index) + "\n"
        }
        return text + "readout \(truth.readout)\njudgement \(truth.judgement)\n"
    }

    /// The cached parts of a scene as "<kind> <index> <what it depends on>": source by point, fan by point and aim,
    /// aurora by mask (contract §5), in scene order.
    static func cacheKeys(_ level: Level, _ setting: Setting, _ truth: Truth) -> [String] {
        var keys: [String] = []
        for (i, source) in setting.sources.enumerated() {
            keys.append("source \(i) \(source.x).\(source.y)")
            keys.append("fan \(i) \(source.x).\(source.y)/\(source.aim)")
        }
        for k in truth.facets where truth.masks[k] != 0 { keys.append("aurora \(k) \(truth.masks[k])") }
        return keys
    }

    /// The distinct ``cacheKeys(_:_:_:)`` of `settings` and the bytes of those parts on `row` (32 per vertex, 12 per
    /// triangle, as `Mesh.byteSize`).
    static func cacheNeed(_ level: Level, _ settings: [Setting], row: Int) -> (keys: Int, bytes: Int) {
        var seen: Set<String> = []
        var bytes: Int = 0
        for setting in settings {
            let truth: Truth = Truth(level, setting)
            for part in parts(level, truth) where isCached(part.kind) {
                let text: String = records(level, setting, truth, part.kind, part.index)
                guard seen.insert("\(word(part.kind)) \(part.index) \(text)").inserted else { continue }
                let count: AuroraGeodeCount = total(pieces(level, setting, truth, part.kind, part.index, row: row))
                bytes += 32 * count.v + 12 * count.t
            }
        }
        return (seen.count, bytes)
    }

    /// Whether a kind is kept in the keyed cache.
    static func isCached(_ kind: AuroraGeodeScenePartKind) -> Bool {
        kind == .source || kind == .fan || kind == .aurora
    }

    // MARK: Shapes (C2, C3, C5)

    /// The bands of a mask, ascending.
    static func bands(_ mask: Int) -> [Int] {
        var bands: [Int] = []
        for b in 0..<3 where (mask >> b) & 1 == 1 { bands.append(b) }
        return bands
    }

    /// The summed counts of `pieces`.
    static func total(_ pieces: [Piece]) -> AuroraGeodeCount {
        var sum: AuroraGeodeCount = AuroraGeodeCount(v: 0, t: 0)
        for piece in pieces { sum = sum + piece.count }
        return sum
    }

    /// The slab: the box 16 W × 16 H × 4 clipped by each bevel, chamfered by 1, scaled by 1/16 and laid down.
    static func slab(_ level: Level) throws -> Mesh {
        let w: Int32 = Int32(16 * level.width)
        let h: Int32 = Int32(16 * level.height)
        var solid: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (w, h, 4))
        for plane in Truth.planes(level) where plane.index % 2 == 1 {
            solid = try solid.clipped(by: try HalfSpace(a: Int32(plane.a), b: Int32(plane.b), c: 0,
                                                        d: Int64(16 * plane.d)))
        }
        let flat: Mesh = PolytopeMeshes.mesh(try PolytopeMeshes.chamfered(solid, depth: 1))
        return try flat.framed(origin: world(level, 0, 0, bedTop), x: Vec3(1, 0, 0), y: Vec3(0, 0, -1),
                               z: Vec3(0, 1, 0), scale: 1.0 / 16)
    }

    /// The shapes of one part on detail `row`. Their order says nothing about the compiler's.
    static func pieces(_ level: Level, _ setting: Setting, _ truth: Truth, _ kind: AuroraGeodeScenePartKind,
                       _ index: Int, row: Int) -> [Piece] {
        let d: Detail = details[row]
        switch kind {
        case .ground:
            return [Piece(role: .bed, owner: 0, lane: 0,
                          form: .band(inner: 0, outer: bedRadius(level), height: bedTop, segments: roundSegments),
                          centre: Vec3(0, bedTop / 2, 0))]
        case .crystal:
            return [Piece(role: .crystal, owner: 0, lane: 0, form: .slab(level),
                          centre: Vec3(0, (bedTop + slabTop) / 2, 0))]
        case .panes: return panes(level, truth, d)
        case .lattice: return pins(level)
        case .target: return badges(level, truth)
        case .source: return mark(level, setting.sources[index], index, d)
        case .fan: return fan(level, setting.sources[index], truth.bands[index], index, d)
        case .aurora: return curtains(level, index, truth.masks[index], d)
        case .verdict: return [verdict(level, truth)]
        }
    }

    /// One low rim per present facet.
    static func panes(_ level: Level, _ truth: Truth, _ d: Detail) -> [Piece] {
        var pieces: [Piece] = []
        for k in truth.facets {
            let f: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = frame(level, k)
            let size: Vec3 = Vec3(f.length - 0.08, paneTop - bedTop, paneThick)
            pieces.append(Piece(role: .pane, owner: k, lane: 0,
                                form: .box(size: size, bevel: thinBevel, segments: d.bevel, along: f.along,
                                           outward: f.outward),
                                centre: spot(level, k, out: paneOut, band: nil, y: (bedTop + paneTop) / 2)))
        }
        return pieces
    }

    /// One pin per interior point.
    static func pins(_ level: Level) -> [Piece] {
        var pieces: [Piece] = []
        for (i, point) in Truth.interior(level).enumerated() {
            pieces.append(Piece(role: .pin, owner: 0, lane: i, form: .ball(radius: pinRadius, segments: 2),
                                centre: world(level, Double(point.x), Double(point.y), slabTop)))
        }
        return pieces
    }

    /// One badge per target band.
    static func badges(_ level: Level, _ truth: Truth) -> [Piece] {
        var pieces: [Piece] = []
        for k in truth.facets {
            for b in bands(level.targets[k]) {
                pieces.append(Piece(role: .badge, owner: k, lane: b,
                                    form: .prism(glyph: b, radius: glyphRadius, depth: badgeDepth),
                                    centre: spot(level, k, out: badgeOut, band: b, y: badgeY)))
            }
        }
        return pieces
    }

    /// A ball or a block, and i + 1 pips above it.
    static func mark(_ level: Level, _ source: AuroraGeodeSource, _ i: Int, _ d: Detail) -> [Piece] {
        let centre: Vec3 = world(level, Double(source.x), Double(source.y), lightY)
        var pieces: [Piece] = []
        if level.locked.contains(i) {
            pieces.append(Piece(role: .block, owner: i, lane: 0,
                                form: .box(size: Vec3(blockEdge, blockEdge, blockEdge), bevel: blockBevel,
                                           segments: d.bevel, along: Vec3(1, 0, 0), outward: Vec3(0, 0, 1)),
                                centre: centre))
        } else {
            pieces.append(Piece(role: .ball, owner: i, lane: 0, form: .ball(radius: ballRadius, segments: d.ball),
                                centre: centre))
        }
        for k in 0...i {
            pieces.append(Piece(role: .pip, owner: i, lane: k, form: .ball(radius: pipRadius, segments: d.small),
                                centre: Vec3(centre.x, pipY + pipPitch * Double(k), centre.z)))
        }
        return pieces
    }

    /// Per band a rod with its mark, and a corner bead where two facets are named.
    static func fan(_ level: Level, _ source: AuroraGeodeSource, _ bands: [Truth.Band], _ i: Int,
                    _ d: Detail) -> [Piece] {
        let light: Vec3 = world(level, Double(source.x), Double(source.y), lightY)
        var pieces: [Piece] = []
        for (b, band) in bands.enumerated() {
            let end: (point: Vec3, length: Double) = exit(level, source, band)
            let start: Vec3 = light + (end.point - light) * (rodStart / end.length)
            let middle: Vec3 = (start + end.point) * 0.5
            pieces.append(Piece(role: .rod, owner: i, lane: b,
                                form: .rod(from: start, to: end.point, radius: rodRadius, segments: d.rod),
                                centre: middle))
            pieces.append(Piece(role: .rodMark, owner: i, lane: b,
                                form: .prism(glyph: b, radius: markRadius, depth: markDepth),
                                centre: Vec3(middle.x, markY, middle.z)))
            if band.facets.count == 2 {
                pieces.append(Piece(role: .bead, owner: i, lane: b,
                                    form: .ball(radius: beadRadius, segments: d.small), centre: end.point))
            }
        }
        return pieces
    }

    /// Per band of `mask` a curtain and its crown.
    static func curtains(_ level: Level, _ k: Int, _ mask: Int, _ d: Detail) -> [Piece] {
        let f: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = frame(level, k)
        let size: Vec3 = Vec3(curtainWide, curtainTop - curtainLow, curtainThick)
        var pieces: [Piece] = []
        for b in bands(mask) {
            pieces.append(Piece(role: .curtain, owner: k, lane: b,
                                form: .box(size: size, bevel: thinBevel, segments: d.bevel, along: f.along,
                                           outward: f.outward),
                                centre: spot(level, k, out: curtainOut, band: b, y: (curtainLow + curtainTop) / 2)))
            pieces.append(Piece(role: .crown, owner: k, lane: b,
                                form: .prism(glyph: b, radius: glyphRadius, depth: crownDepth),
                                centre: spot(level, k, out: curtainOut, band: b, y: crownY)))
        }
        return pieces
    }

    /// The ring, the hollow frame over the dark badge or the diamond over the stray curtain.
    static func verdict(_ level: Level, _ truth: Truth) -> Piece {
        switch truth.verdict {
        case .solved:
            let bed: Double = bedRadius(level)
            return Piece(role: .ring, owner: 0, lane: 0,
                         form: .band(inner: bed - ringInner, outer: bed - ringOuter, height: ringTop - bedTop,
                                     segments: roundSegments),
                         centre: Vec3(0, (bedTop + ringTop) / 2, 0))
        case .dark(let k, let b):
            return Piece(role: .frame, owner: k, lane: b,
                         form: .band(inner: frameInner, outer: frameOuter, height: frameTop - frameLow, segments: 4),
                         centre: spot(level, k, out: badgeOut, band: b, y: (frameLow + frameTop) / 2))
        case .stray(let k, let b):
            return Piece(role: .diamond, owner: k, lane: b,
                         form: .prism(glyph: 3, radius: diamondRadius, depth: diamondDepth),
                         centre: spot(level, k, out: curtainOut, band: b, y: diamondY))
        }
    }

    // MARK: Comparison

    /// Whether `a` and `b` lie within 1e-9 of each other.
    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-9 }

    /// Whether `a` and `b` lie within 1e-9 componentwise.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { near(a.x, b.x) && near(a.y, b.y) && near(a.z, b.z) }

    /// The first problem of `mesh` validated with closure required, or nil. A valid closed report has neither a
    /// boundary nor a non-manifold edge.
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid { return report.description }
        if !report.summary.isClosed || report.summary.boundaryEdges != 0 { return "not closed" }
        if mesh.triangleCount == 0 { return "no triangle" }
        return nil
    }
}

// MARK: - Taking a part apart

/// A shape found in a compiled part, with the model's shape it was matched to.
struct AuroraGeodePlaced: Sendable {
    /// The model's shape.
    let piece: AuroraGeodePiece
    /// The compiled vertices.
    let points: [Vec3]
    /// The least coordinates.
    let low: Vec3
    /// The greatest coordinates.
    let high: Vec3

    /// The least and greatest value of `axis` · (p − `origin`) over the vertices.
    func span(_ axis: Vec3, from origin: Vec3 = Vec3(0, 0, 0)) -> (low: Double, high: Double) {
        var least: Double = Double.infinity
        var most: Double = -Double.infinity
        for p in points {
            let value: Double = axis.dot(p - origin)
            least = min(least, value)
            most = max(most, value)
        }
        return (least, most)
    }
}

/// Splits compiled meshes into their shapes and matches them with the model's. Deterministic.
enum AuroraGeodeTaker {
    /// The vertices of every shape of `mesh`, in the order of its first vertex. Two vertices belong to one shape when
    /// a triangle joins them or their positions are equal, since shapes of one part share no position
    /// (FR-R03G2304-009). Cost: O(vertices + triangles), nearly.
    static func split(_ mesh: Mesh) -> [[Vec3]] {
        let count: Int = mesh.positions.count
        var first: [Vec3: Int] = [:]
        var parent: [Int] = []
        parent.reserveCapacity(count)
        for v in 0..<count {
            let p: Vec3 = mesh.positions[v]
            if let known = first[p] {
                parent.append(known)
            } else {
                first[p] = v
                parent.append(v)
            }
        }
        for t in stride(from: 0, to: mesh.indices.count - 2, by: 3) {
            let a: Int = Int(mesh.indices[t])
            join(&parent, a, Int(mesh.indices[t + 1]))
            join(&parent, a, Int(mesh.indices[t + 2]))
        }
        var place: [Int: Int] = [:]
        var shapes: [[Vec3]] = []
        for v in 0..<count {
            let top: Int = root(&parent, v)
            if let known = place[top] {
                shapes[known].append(mesh.positions[v])
            } else {
                place[top] = shapes.count
                shapes.append([mesh.positions[v]])
            }
        }
        return shapes
    }

    /// The representative of `v`, halving the path.
    static func root(_ parent: inout [Int], _ v: Int) -> Int {
        var at: Int = v
        while parent[at] != at {
            parent[at] = parent[parent[at]]
            at = parent[at]
        }
        return at
    }

    /// Joins the sets of `a` and `b`; the lower representative stays.
    static func join(_ parent: inout [Int], _ a: Int, _ b: Int) {
        let x: Int = root(&parent, a)
        let y: Int = root(&parent, b)
        if x < y { parent[y] = x } else if y < x { parent[x] = y }
    }

    /// Matches every shape of `mesh` with one of `expected` by vertex count and the centre of its bounding box, and
    /// with `points` compares the vertices with the rebuilt shape too. `problems` is empty when nothing is missing,
    /// left over or different.
    static func take(_ mesh: Mesh, _ expected: [AuroraGeodePiece],
                     points: Bool) -> (placed: [AuroraGeodePlaced], problems: [String]) {
        var open: [AuroraGeodePiece] = expected
        var placed: [AuroraGeodePlaced] = []
        var problems: [String] = []
        for shape in split(mesh) {
            var low: Vec3 = shape[0]
            var high: Vec3 = shape[0]
            for p in shape {
                low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
            }
            let centre: Vec3 = (low + high) * 0.5
            var match: Int?
            for (i, piece) in open.enumerated() where piece.count.v == shape.count {
                if AuroraGeodeSceneModel.near(piece.anchor, centre) {
                    match = i
                    break
                }
            }
            guard let match else {
                problems.append("a shape of \(shape.count) vertices at \(centre) is not in the model")
                continue
            }
            let piece: AuroraGeodePiece = open.remove(at: match)
            placed.append(AuroraGeodePlaced(piece: piece, points: shape, low: low, high: high))
            if points, let text = difference(shape, piece) { problems.append("\(piece.name): \(text)") }
        }
        for piece in open { problems.append("\(piece.name) at \(piece.centre) is missing") }
        return (placed, problems)
    }

    /// The first vertex of `shape` that the rebuilt `piece` lacks, or the reverse, within 1e-9; nil when both have the
    /// same points. The order of the vertices is tried first and not required.
    static func difference(_ shape: [Vec3], _ piece: AuroraGeodePiece) -> String? {
        let built: [Vec3]
        do {
            built = try piece.mesh().positions
        } catch {
            return "model: \(error)"
        }
        if built.count != shape.count { return "\(shape.count) vertices, expected \(built.count)" }
        var ordered: Bool = true
        for i in 0..<built.count where !AuroraGeodeSceneModel.near(shape[i], built[i]) {
            ordered = false
            break
        }
        if ordered { return nil }
        for p in shape where !contains(built, p) { return "vertex \(p) is not in the model" }
        for p in built where !contains(shape, p) { return "vertex \(p) is missing" }
        return nil
    }

    /// Whether `points` holds `p` within 1e-9.
    static func contains(_ points: [Vec3], _ p: Vec3) -> Bool {
        for q in points where AuroraGeodeSceneModel.near(p, q) { return true }
        return false
    }

    /// The least measured value of each gap of `AuroraGeodeSceneModel.gaps` in one scene, infinity where the scene
    /// has no such pair, and last the gap between a block and its rods along each ray, which the table leaves out.
    static func gaps(_ level: AuroraGeodeLevel, _ placed: [AuroraGeodePlaced]) -> [Double] {
        var least: [Double] = [Double](repeating: Double.infinity, count: AuroraGeodeSceneModel.gaps.count + 1)
        func note(_ at: Int, _ value: Double) { least[at] = min(least[at], value) }
        var paneTop: Double = -Double.infinity
        for item in placed where item.piece.role == .pane { paneTop = max(paneTop, item.high.y) }
        for a in placed {
            let owner: Int = a.piece.owner
            let lane: Int = a.piece.lane
            for b in placed where b.piece.owner == owner {
                switch (a.piece.role, b.piece.role) {
                case (.curtain, .curtain) where b.piece.lane > lane:
                    let along: Vec3 = AuroraGeodeSceneModel.frame(level, owner).along
                    note(0, b.span(along).low - a.span(along).high)
                case (.badge, .badge) where b.piece.lane > lane:
                    let along: Vec3 = AuroraGeodeSceneModel.frame(level, owner).along
                    note(1, b.span(along).low - a.span(along).high)
                case (.curtain, .crown) where b.piece.lane == lane:
                    note(2, b.low.y - a.high.y)
                case (.rod, .rodMark) where b.piece.lane == lane:
                    note(3, b.low.y - a.high.y)
                case (.pip, .pip) where b.piece.lane == lane + 1:
                    note(4, b.low.y - a.high.y)
                case (.ball, .pip) where b.piece.lane == 0:
                    note(5, b.low.y - a.high.y)
                case (.ball, .rod), (.block, .rod):
                    let light: Vec3 = a.piece.centre
                    let ray: Vec3 = (b.piece.centre - light).normalized
                    let gap: Double = b.span(ray, from: light).low - a.span(ray, from: light).high
                    note(a.piece.role == .ball ? 6 : 9, gap)
                case (.frame, .badge) where b.piece.lane == lane:
                    // The frame's hole seen from above is the square |x| + |z| ≤ r, r its inner corner.
                    let c: Vec3 = a.piece.centre
                    var corner: Double = Double.infinity
                    for p in a.points { corner = min(corner, abs(p.x - c.x) + abs(p.z - c.z)) }
                    for p in b.points { note(7, (corner - abs(p.x - c.x) - abs(p.z - c.z)) * 0.5.squareRoot()) }
                default: break
                }
            }
            if a.piece.role == .rod { note(8, a.low.y - paneTop) }
        }
        return least
    }
}

// MARK: - Rows

/// One compiled scene without its meshes.
struct AuroraGeodeSweepRow: Sendable {
    /// The level id.
    let id: String
    /// "start", "target" or "solution".
    let label: String
    /// The setting's line.
    let line: String
    /// The requested tier.
    let tier: Int
    /// The compile error, or nil. Every later member is empty or 0 (`detailRow` −1) when it is set.
    var failure: String?
    /// The detail row used.
    var detailRow: Int = -1
    /// The part kinds in order.
    var kinds: [AuroraGeodeScenePartKind] = []
    /// The part indices in order.
    var indices: [Int] = []
    /// The vertices of every part.
    var vertices: [Int] = []
    /// The triangles of every part.
    var triangles: [Int] = []
    /// The records of every part.
    var records: [String] = []
    /// Per part the first problem of the closed validation, or nil.
    var closure: [String?] = []
    /// The snapshot's records text.
    var recordsText: String = ""
    /// The snapshot's records digest.
    var recordsDigest: String = ""
    /// The snapshot's verdict text.
    var verdict: String = ""
    /// The snapshot's judgement text.
    var judgement: String = ""
    /// The snapshot's vertex count.
    var vertexCount: Int = 0
    /// The snapshot's draw calls.
    var drawCalls: Int = 0
    /// The least y over every part.
    var lowestY: Double = 0
    /// The greatest y over every part.
    var highestY: Double = 0
    /// The bounding sphere's radius.
    var boundsRadius: Double = 0
    /// Tier 3 only: how far a shape reaches out from its nearest facet plane, bed and solved ring apart.
    var reach: Double = -Double.infinity
    /// Tier 3 only: the least distance of a shape, bed and solved ring apart, from the bed's flat sides.
    var margin: Double = Double.infinity
    /// Tiers 0 and 3 of `sweep`, every tier of `fixtureScenes`: the number of shapes by role.
    var shapes: [String: Int] = [:]
    /// As `shapes`: the least gaps of `AuroraGeodeTaker.gaps(_:_:)`.
    var gaps: [Double] = []
    /// Every difference from the model and the rules, "<category>: <text>" with a kind's word, "parts", "counts",
    /// "records", "kernel" or "bounds" as category; empty when the scene is as the spec says.
    var mismatches: [String] = []

    /// The sum of the part triangles.
    var triangleCount: Int { triangles.reduce(0, +) }

    /// The letters of `kinds=`: g, c, p, l, t, s<i>, f<i>, a<k>, v.
    var codes: String {
        var texts: [String] = []
        for (position, kind) in kinds.enumerated() {
            switch kind {
            case .ground: texts.append("g")
            case .crystal: texts.append("c")
            case .panes: texts.append("p")
            case .lattice: texts.append("l")
            case .target: texts.append("t")
            case .source: texts.append("s\(indices[position])")
            case .fan: texts.append("f\(indices[position])")
            case .aurora: texts.append("a\(indices[position])")
            case .verdict: texts.append("v")
            }
        }
        return texts.joined(separator: ",")
    }
}

/// One witness edit: both settings compiled at tier 3.
struct AuroraGeodeStepRow: Sendable {
    /// The level id.
    let id: String
    /// The edit, 1 … moves.
    let step: Int
    /// Whether the edit turns its source; else it steps it.
    let isTurn: Bool
    /// The edited source.
    let source: Int
    /// The parts "<kind> <index>" present in one scene only or with other records, in scene order.
    let changed: [String]
    /// The parts whose meshes or roles differ although their records are equal (never expected).
    let unexplained: [String]
    /// A compile error, or nil.
    let failure: String?

    /// How many aurora parts changed.
    var auroras: Int {
        var count: Int = 0
        for name in changed where name.hasPrefix("aurora ") { count += 1 }
        return count
    }

    /// Whether a part of the kind `word` changed.
    func changes(_ word: String) -> Bool {
        for name in changed where name.hasPrefix(word + " ") { return true }
        return false
    }
}

/// One level's cache walk: one `AuroraGeodeSceneCache` over its witness settings at tier 3.
struct AuroraGeodeCacheWalk: Sendable {
    /// The level id.
    let id: String
    /// The witness settings.
    let settings: Int
    /// `levelBuilds` after the walk.
    let levelBuilds: Int
    /// `partBuilds` after the walk.
    let keys: Int
    /// The distinct keys of the walk, from `AuroraGeodeSceneModel`.
    let modelKeys: Int
    /// The bytes of those parts on row 0, from the model's counts.
    let bytesOnRow0: Int
    /// The compile errors and every setting whose records differ from the model's.
    let errors: [String]
}

/// The counts of spec §Counterexamples over the 411 witness settings, from `AuroraGeodeSceneTruth`.
struct AuroraGeodeCounterexampleCounts: Sendable, Equatable {
    /// The settings.
    var settings: Int = 0
    /// Their rays.
    var rays: Int = 0
    /// The rays that leave through two facets.
    var spills: Int = 0
    /// The rays whose exit distance is a half number of steps.
    var halfSteps: Int = 0
    /// The targets that miss a wanted band when every ray lights its first facet only.
    var targetsNeedingBoth: Int = 0
    /// The edits.
    var edits: Int = 0
    /// The edits after which another source still lights a band that the moved source left.
    var staysLit: Int = 0
    /// The settings that are dark and hold a stray band.
    var darkAndStray: Int = 0
}

/// Values written by index from worker threads under a lock.
final class AuroraGeodeIndexBox<Value: Sendable>: @unchecked Sendable {
    private let lock: NSLock = NSLock()
    private var slots: [Value?]

    /// `count` empty slots.
    init(count: Int) {
        slots = [Value?](repeating: nil, count: count)
    }

    /// Stores `value` at `index`.
    func set(_ index: Int, _ value: Value) {
        lock.lock()
        slots[index] = value
        lock.unlock()
    }

    /// The stored values in index order.
    func all() -> [Value] {
        lock.lock()
        defer { lock.unlock() }
        var values: [Value] = []
        for slot in slots {
            if let slot { values.append(slot) }
        }
        return values
    }
}

/// The parts one job has already checked: a repeated key must bring an equal mesh and is then not validated or taken
/// apart again. Dropped with the job.
struct AuroraGeodeCheckedParts {
    /// What was found for a part.
    struct Entry {
        /// The mesh.
        let mesh: Mesh
        /// Its first closure problem.
        let problem: String?
        /// Its shapes, when it was taken apart.
        let placed: [AuroraGeodePlaced]
    }

    /// Per "<row> <kind> <index> <records>" what was found.
    private var seen: [String: Entry] = [:]

    /// The entry of `key`, or nil.
    func entry(_ key: String) -> Entry? { seen[key] }

    /// Stores `entry`.
    mutating func store(_ key: String, _ entry: Entry) { seen[key] = entry }
}

// MARK: - The shared statics

extension AuroraGeodeSceneFixtures {
    /// The catalog indices of the five still levels ag-001, ag-021, ag-041, ag-061, ag-081.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<AuroraGeodeCurriculum, AuroraGeodeCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<AuroraGeodeCurriculum, AuroraGeodeCurriculumError> {
        do throws(AuroraGeodeCurriculumError) {
            return .success(try AuroraGeodeCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 entries, or none when the catalog does not load (every count check then fails).
    static var entries: [AuroraGeodeCurriculumEntry] {
        switch loaded {
        case .success(let curriculum): return curriculum.entries
        case .failure: return []
        }
    }

    /// The settings an edit list passes from `start`, the start first; stops at the first refused edit.
    static func walk(_ level: Level, from start: Setting, _ edits: [AuroraGeodeEdit]) -> [Setting] {
        var settings: [Setting] = [start]
        var current: Setting = start
        for edit in edits {
            guard let next = AuroraGeodeCrystal.applied(level, current, edit) else { break }
            settings.append(next)
            current = next
        }
        return settings
    }

    /// Per catalog entry its start and the setting after each stored edit: 411 settings, 311 edits.
    static let witnesses: [[Setting]] = buildWitnesses()

    /// Walks every entry's stored edits.
    static func buildWitnesses() -> [[Setting]] {
        var result: [[Setting]] = []
        for entry in entries { result.append(walk(entry.level, from: entry.level.startSetting, entry.moves)) }
        return result
    }

    /// The 800 focus scenes: catalog order, start then target, tiers 0 … 3. Shapes are placed on tiers 0 and 3 and
    /// compared point by point on tier 3.
    static let sweep: [AuroraGeodeSweepRow] = buildSweep()

    /// One job per level.
    static func buildSweep() -> [AuroraGeodeSweepRow] {
        let all: [AuroraGeodeCurriculumEntry] = entries
        let box: AuroraGeodeIndexBox<[AuroraGeodeSweepRow]> = AuroraGeodeIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: Level = all[index].level
            var checked: AuroraGeodeCheckedParts = AuroraGeodeCheckedParts()
            var rows: [AuroraGeodeSweepRow] = []
            for which in 0..<2 {
                let setting: Setting = which == 0 ? level.startSetting : all[index].target
                let truth: AuroraGeodeSceneTruth = AuroraGeodeSceneTruth(level, setting)
                for tier in 0...3 {
                    rows.append(row(level, setting, label: which == 0 ? "start" : "target", tier: tier, truth,
                                    placed: tier == 0 || tier == 3, points: tier == 3, &checked))
                }
            }
            box.set(index, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// Five fixture scenes on tiers 0 … 3, shapes compared point by point on every tier: fx-small's start and
    /// solution, then the starts of cx-spill, locked and wide (the order of the probe lines).
    static let fixtureScenes: [AuroraGeodeSweepRow] = buildFixtureScenes()

    /// One job per scene.
    static func buildFixtureScenes() -> [AuroraGeodeSweepRow] {
        var jobs: [(level: Level, setting: Setting, label: String)] = []
        do {
            let small: Level = try fxSmall()
            jobs.append((small, small.startSetting, "start"))
            jobs.append((small, fxSmallSolution, "solution"))
            for level in [try cxSpill(), try locked(), try wide()] { jobs.append((level, level.startSetting, "start")) }
        } catch {
            return []
        }
        let work: [(level: Level, setting: Setting, label: String)] = jobs
        let box: AuroraGeodeIndexBox<[AuroraGeodeSweepRow]> = AuroraGeodeIndexBox(count: work.count)
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            let truth: AuroraGeodeSceneTruth = AuroraGeodeSceneTruth(work[index].level, work[index].setting)
            var checked: AuroraGeodeCheckedParts = AuroraGeodeCheckedParts()
            var rows: [AuroraGeodeSweepRow] = []
            for tier in 0...3 {
                rows.append(row(work[index].level, work[index].setting, label: work[index].label, tier: tier, truth,
                                placed: true, points: true, &checked))
            }
            box.set(index, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// The 311 witness edits, catalog order, step ascending.
    static let stepRows: [AuroraGeodeStepRow] = buildStepRows()

    /// One job per level; each setting is compiled once.
    static func buildStepRows() -> [AuroraGeodeStepRow] {
        let all: [AuroraGeodeCurriculumEntry] = entries
        let walks: [[Setting]] = witnesses
        let box: AuroraGeodeIndexBox<[AuroraGeodeStepRow]> = AuroraGeodeIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: AuroraGeodeCurriculumEntry = all[index]
            var rows: [AuroraGeodeStepRow] = []
            var before: AuroraGeodeSceneSnapshot?
            var failure: String?
            for (step, setting) in walks[index].enumerated() {
                var after: AuroraGeodeSceneSnapshot?
                do {
                    after = try AuroraGeodeSceneCompiler.compile(entry.level, setting: setting, tier: 3)
                } catch {
                    failure = "\(setting.line): \(error)"
                }
                if step > 0 {
                    rows.append(stepRow(entry.level, step: step, entry.moves[step - 1], before, after, failure))
                }
                before = after
            }
            box.set(index, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// Compares the scenes on both sides of `edit`.
    static func stepRow(_ level: Level, step: Int, _ edit: AuroraGeodeEdit, _ before: AuroraGeodeSceneSnapshot?,
                        _ after: AuroraGeodeSceneSnapshot?, _ failure: String?) -> AuroraGeodeStepRow {
        var changed: [String] = []
        var unexplained: [String] = []
        if let before, let after {
            for kind in AuroraGeodeScenePartKind.allCases {
                for index in 0..<8 {
                    let x: AuroraGeodeScenePart? = part(before, kind, index)
                    let y: AuroraGeodeScenePart? = part(after, kind, index)
                    if x == nil && y == nil { continue }
                    let name: String = "\(AuroraGeodeSceneModel.word(kind)) \(index)"
                    if x?.records != y?.records {
                        changed.append(name)
                    } else if x != y {
                        unexplained.append(name)
                    }
                }
            }
        }
        return AuroraGeodeStepRow(id: level.id, step: step, isTurn: edit.kind == .turn, source: edit.source,
                                  changed: changed, unexplained: unexplained, failure: failure)
    }

    /// The cache walk of the 100 levels, catalog order: 411 settings at tier 3.
    static let cacheWalk: [AuroraGeodeCacheWalk] = buildCacheWalk()

    /// One cache and one job per level.
    static func buildCacheWalk() -> [AuroraGeodeCacheWalk] {
        let all: [AuroraGeodeCurriculumEntry] = entries
        let walks: [[Setting]] = witnesses
        let box: AuroraGeodeIndexBox<AuroraGeodeCacheWalk> = AuroraGeodeIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: Level = all[index].level
            let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
            var errors: [String] = []
            var keys: Set<String> = []
            for setting in walks[index] {
                let truth: AuroraGeodeSceneTruth = AuroraGeodeSceneTruth(level, setting)
                for key in AuroraGeodeSceneModel.cacheKeys(level, setting, truth) { keys.insert(key) }
                do {
                    let scene: AuroraGeodeSceneSnapshot = try cache.snapshot(setting: setting, tier: 3)
                    if scene.recordsText != AuroraGeodeSceneModel.recordsText(level, setting, truth) {
                        errors.append("\(level.id) \(setting.line): records")
                    }
                } catch {
                    errors.append("\(level.id) \(setting.line): \(error)")
                }
            }
            let need: (keys: Int, bytes: Int) = AuroraGeodeSceneModel.cacheNeed(level, walks[index], row: 0)
            if need.keys != keys.count { errors.append("\(level.id): \(need.keys) records for \(keys.count) keys") }
            box.set(index, AuroraGeodeCacheWalk(id: level.id, settings: walks[index].count,
                                                levelBuilds: cache.levelBuilds, keys: cache.partBuilds,
                                                modelKeys: keys.count, bytesOnRow0: need.bytes, errors: errors))
        }
        return box.all()
    }

    /// The counts of spec §Counterexamples; no scene is compiled for them.
    static let counterexampleCounts: AuroraGeodeCounterexampleCounts = buildCounterexampleCounts()

    /// Reads every witness setting once from the rules.
    static func buildCounterexampleCounts() -> AuroraGeodeCounterexampleCounts {
        var counts: AuroraGeodeCounterexampleCounts = AuroraGeodeCounterexampleCounts()
        for (index, entry) in entries.enumerated() {
            let level: Level = entry.level
            var before: AuroraGeodeSceneTruth?
            for (step, setting) in witnesses[index].enumerated() {
                let truth: AuroraGeodeSceneTruth = AuroraGeodeSceneTruth(level, setting)
                counts.settings += 1
                for fan in truth.bands {
                    for band in fan {
                        counts.rays += 1
                        if band.facets.count == 2 { counts.spills += 1 }
                        if band.slack % band.rate != 0 { counts.halfSteps += 1 }
                    }
                }
                var stray: Bool = false
                for k in truth.facets where truth.masks[k] & ~level.targets[k] != 0 { stray = true }
                if case .dark = truth.verdict, stray { counts.darkAndStray += 1 }
                if let before {
                    counts.edits += 1
                    if staysLit(before, truth, source: entry.moves[step - 1].source) { counts.staysLit += 1 }
                }
                before = truth
            }
            if let before, needsBothFacets(level, before) { counts.targetsNeedingBoth += 1 }
        }
        return counts
    }

    /// The light of `fan`: "<facet>.<band>" per exit.
    static func light(_ fan: [AuroraGeodeSceneTruth.Band]) -> Set<String> {
        var lit: Set<String> = []
        for (b, band) in fan.enumerated() {
            for facet in band.facets { lit.insert("\(facet).\(b)") }
        }
        return lit
    }

    /// Whether a band that the moved source left is still lit by another source.
    static func staysLit(_ before: AuroraGeodeSceneTruth, _ after: AuroraGeodeSceneTruth, source: Int) -> Bool {
        let gone: Set<String> = light(before.bands[source]).subtracting(light(after.bands[source]))
        for (i, fan) in after.bands.enumerated() where i != source {
            if !gone.isDisjoint(with: light(fan)) { return true }
        }
        return false
    }

    /// Whether a wanted band is missing when every ray lights its first facet only.
    static func needsBothFacets(_ level: Level, _ truth: AuroraGeodeSceneTruth) -> Bool {
        var masks: [Int] = [0, 0, 0, 0, 0, 0, 0, 0]
        for fan in truth.bands {
            for (b, band) in fan.enumerated() {
                if let facet = band.facets.first { masks[facet] |= 1 << b }
            }
        }
        for k in 0..<8 where level.targets[k] & ~masks[k] != 0 { return true }
        return false
    }

    /// The part (kind, index) of a snapshot, or nil.
    static func part(_ scene: AuroraGeodeSceneSnapshot, _ kind: AuroraGeodeScenePartKind,
                     _ index: Int) -> AuroraGeodeScenePart? {
        for part in scene.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    // MARK: One row

    /// Compiles one scene and compares it with the model and the rules: parts, roles, counts, records and bounds
    /// always; the places of its shapes with `placed`; their points with `points`.
    static func row(_ level: Level, _ setting: Setting, label: String, tier: Int, _ truth: AuroraGeodeSceneTruth,
                    placed: Bool, points: Bool, _ checked: inout AuroraGeodeCheckedParts) -> AuroraGeodeSweepRow {
        var row: AuroraGeodeSweepRow = AuroraGeodeSweepRow(id: level.id, label: label, line: setting.line, tier: tier)
        let scene: AuroraGeodeSceneSnapshot
        do {
            scene = try AuroraGeodeSceneCompiler.compile(level, setting: setting, tier: tier)
        } catch {
            row.failure = "\(error)"
            return row
        }
        row.detailRow = scene.detailTier
        row.recordsText = scene.recordsText
        row.recordsDigest = scene.recordsDigest
        row.verdict = scene.verdict
        row.judgement = scene.judgement
        row.vertexCount = scene.vertexCount
        row.drawCalls = scene.drawCalls
        row.boundsRadius = scene.boundsRadius
        guard (0...3).contains(scene.detailTier) else {
            row.mismatches.append("parts: \(level.id) tier \(tier) detail row \(scene.detailTier)")
            return row
        }
        let parts: [(kind: AuroraGeodeScenePartKind, index: Int)] = AuroraGeodeSceneModel.parts(level, truth)
        if parts.count != scene.parts.count {
            row.mismatches.append("parts: \(level.id) \(setting.line) has \(scene.parts.count) of \(parts.count)")
        }
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        var shapes: [AuroraGeodePlaced] = []
        for (position, part) in scene.parts.enumerated() {
            row.kinds.append(part.kind)
            row.indices.append(part.index)
            row.vertices.append(part.mesh.positions.count)
            row.triangles.append(part.mesh.triangleCount)
            row.records.append(part.records)
            for p in part.mesh.positions {
                low = min(low, p.y)
                high = max(high, p.y)
            }
            guard position < parts.count, parts[position].kind == part.kind, parts[position].index == part.index else {
                row.closure.append(AuroraGeodeSceneModel.closureProblem(part.mesh))
                row.mismatches.append("parts: \(level.id) \(setting.line) \(position) is \(part.kind) \(part.index)")
                continue
            }
            let found: AuroraGeodeCheckedParts.Entry = checkPart(level, setting, part, detail: scene.detailTier, truth,
                                                                 placed: placed, points: points, &checked, &row)
            row.closure.append(found.problem)
            shapes += found.placed
        }
        row.lowestY = low
        row.highestY = high
        if tier == 3 { measureReach(level, scene, truth, &row) }
        if placed {
            for shape in shapes { row.shapes[shape.piece.role.rawValue, default: 0] += 1 }
            row.gaps = AuroraGeodeTaker.gaps(level, shapes)
        }
        row.mismatches += snapshotMismatches(level, setting, scene, tier: tier, truth)
        row.mismatches += kernelMismatches(level, setting, scene, truth)
        return row
    }

    /// Checks one part against the model and returns its closure and its shapes.
    static func checkPart(_ level: Level, _ setting: Setting, _ part: AuroraGeodeScenePart, detail: Int,
                          _ truth: AuroraGeodeSceneTruth, placed: Bool, points: Bool,
                          _ checked: inout AuroraGeodeCheckedParts,
                          _ row: inout AuroraGeodeSweepRow) -> AuroraGeodeCheckedParts.Entry {
        let word: String = AuroraGeodeSceneModel.word(part.kind)
        let name: String = "\(word): \(level.id) \(setting.line) row \(detail) \(part.index)"
        let records: String = AuroraGeodeSceneModel.records(level, setting, truth, part.kind, part.index)
        if part.records != records {
            row.mismatches.append("\(name) records \(part.records), expected \(records)")
            row.mismatches.append("records: \(name) \(part.records)")
        }
        if part.role != AuroraGeodeSceneModel.role(part.kind) { row.mismatches.append("\(name) role") }
        let pieces: [AuroraGeodePiece] = AuroraGeodeSceneModel.pieces(level, setting, truth, part.kind, part.index,
                                                                      row: detail)
        let count: AuroraGeodeCount = AuroraGeodeSceneModel.total(pieces)
        if part.mesh.positions.count != count.v || part.mesh.triangleCount != count.t {
            row.mismatches.append("counts: \(name) \(part.mesh.positions.count)/\(part.mesh.triangleCount), "
                + "expected \(count.v)/\(count.t)")
        }
        let key: String = "\(detail) \(word) \(part.index) \(records)"
        if let known = checked.entry(key) {
            if known.mesh != part.mesh { row.mismatches.append("\(name) equal records with another mesh") }
            return known
        }
        var shapes: [AuroraGeodePlaced] = []
        if placed {
            let taken: (placed: [AuroraGeodePlaced], problems: [String]) = AuroraGeodeTaker.take(part.mesh, pieces,
                                                                                                points: points)
            shapes = taken.placed
            for problem in taken.problems { row.mismatches.append("\(name) \(problem)") }
        }
        let entry: AuroraGeodeCheckedParts.Entry = AuroraGeodeCheckedParts.Entry(
            mesh: part.mesh, problem: AuroraGeodeSceneModel.closureProblem(part.mesh), placed: shapes)
        checked.store(key, entry)
        return entry
    }

    /// How far the shapes reach out from the crystal's planes and how near they come to the bed's flat sides.
    static func measureReach(_ level: Level, _ scene: AuroraGeodeSceneSnapshot, _ truth: AuroraGeodeSceneTruth,
                             _ row: inout AuroraGeodeSweepRow) {
        let flat: Double = AuroraGeodeSceneModel.bedRadius(level) * cos(Double.pi / 48)
        for part in scene.parts where part.kind != .ground {
            if part.kind == .verdict && truth.verdict == .solved { continue }
            for p in part.mesh.positions {
                let x: Double = p.x + Double(level.width) / 2
                let y: Double = Double(level.height) / 2 - p.z
                for plane in truth.planes {
                    let over: Double = Double(plane.a) * x + Double(plane.b) * y - Double(plane.d)
                    let unit: Double = plane.index % 2 == 1 ? 0.5.squareRoot() : 1
                    row.reach = max(row.reach, over * unit)
                }
                row.margin = min(row.margin, flat - (p.x * p.x + p.z * p.z).squareRoot())
            }
        }
    }

    /// The differences of the snapshot's own fields from the model.
    static func snapshotMismatches(_ level: Level, _ setting: Setting, _ scene: AuroraGeodeSceneSnapshot, tier: Int,
                                   _ truth: AuroraGeodeSceneTruth) -> [String] {
        let name: String = "\(level.id) \(setting.line) tier \(tier)"
        var lines: [String] = []
        if scene.fingerprint != level.fingerprint { lines.append("records: \(name) fingerprint") }
        if scene.setting != setting || scene.tier != tier { lines.append("records: \(name) input") }
        if scene.verdict != truth.verdict.text { lines.append("records: \(name) verdict \(scene.verdict)") }
        if scene.judgement != truth.judgement { lines.append("records: \(name) judgement \(scene.judgement)") }
        if scene.readout != truth.readout { lines.append("records: \(name) readout") }
        let text: String = AuroraGeodeSceneModel.recordsText(level, setting, truth)
        if scene.recordsText != text { lines.append("records: \(name) text") }
        if scene.recordsDigest != StableHash.sha256Hex(Array(text.utf8)) { lines.append("records: \(name) digest") }
        if scene.sources.count != setting.sources.count {
            lines.append("source: \(name) \(scene.sources.count) poses")
        } else {
            for (i, source) in setting.sources.enumerated() {
                let pose: AuroraGeodeSceneSource = scene.sources[i]
                if pose.index != i || pose.x != source.x || pose.y != source.y || pose.aim != source.aim
                    || pose.locked != level.locked.contains(i) {
                    lines.append("source: \(name) pose \(i)")
                }
            }
        }
        var total: Int = 0
        for part in scene.parts { total += part.mesh.positions.count }
        if scene.vertexCount != total || scene.drawCalls != scene.parts.count { lines.append("counts: \(name) totals") }
        let half: Double = AuroraGeodeSceneModel.topY(level, truth) / 2
        let bed: Double = AuroraGeodeSceneModel.bedRadius(level)
        let radius: Double = (bed * bed + half * half).squareRoot()
        if !AuroraGeodeSceneModel.near(scene.boundsCentre, Vec3(0, half, 0)) {
            lines.append("bounds: \(name) centre \(scene.boundsCentre)")
        }
        if !AuroraGeodeSceneModel.near(scene.boundsRadius, radius) {
            lines.append("bounds: \(name) radius \(scene.boundsRadius), expected \(radius)")
        }
        return lines
    }

    /// The differences between the kernel, the rules written again and the snapshot.
    static func kernelMismatches(_ level: Level, _ setting: Setting, _ scene: AuroraGeodeSceneSnapshot,
                                 _ truth: AuroraGeodeSceneTruth) -> [String] {
        let name: String = "kernel: \(level.id) \(setting.line)"
        let kernel: AuroraGeodeReadout = AuroraGeodeCrystal.readout(level, setting)
        var exits: [[[Int]]] = []
        for fan in truth.bands {
            var bands: [[Int]] = []
            for band in fan { bands.append(band.facets) }
            exits.append(bands)
        }
        var lines: [String] = []
        if kernel.facets != truth.facets { lines.append("\(name) facets \(kernel.facets)") }
        if kernel.exits != exits { lines.append("\(name) exits \(kernel.exits)") }
        if kernel.aurora != truth.masks { lines.append("\(name) aurora \(kernel.aurora)") }
        if kernel.judgement.canonicalText != truth.verdict.text { lines.append("\(name) verdict") }
        if AuroraGeodeCrystal.physicalJudge(level, setting).canonicalText != scene.verdict {
            lines.append("\(name) physical judgement, scene \(scene.verdict)")
        }
        if AuroraGeodeCrystal.judge(level, setting).canonicalText != scene.judgement {
            lines.append("\(name) judgement, scene \(scene.judgement)")
        }
        if AuroraGeodeCrystal.readoutHash(level, setting) != scene.readout { lines.append("\(name) readout hash") }
        return lines
    }
}
