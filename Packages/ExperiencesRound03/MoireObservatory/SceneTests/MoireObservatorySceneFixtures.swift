// MoireObservatorySceneFixtures — feature R03-G22-04 T-R03G2204-011 (agent C) (FR-R03G2204-001 … 011;
// SC-R03G2204-001 … 005; tasks.md §Fixtures; contracts/scene.md §3, §4, §8). Shared by the scene and the probe suite:
// - `MoireObservatorySceneFixtures`: the twelve literal levels with their fingerprints (ten of R03-G22-01, two new),
//   fx-small's solution and its four edits, the named scenes of tasks.md §Fixtures with the model's numbers, and the
//   shared statics (each computed once per process, in parallel, every result stored at its index; no mesh is kept):
//   `loaded` the bundled curriculum, `witnesses` the 491 witness settings, `sweep` the 800 scenes (row index entry · 8
//   + which · 4 + tier; which 0 start, 1 target), `witnessSweep` the 491 settings at tier 3 with their 391 edits,
//   `cacheWalk` one `MoireSceneCache` per level over its witness at tier 3, `knownRows` the named scenes on tiers
//   0 … 3, `dialGaps` the least dial distance of all 363 combinations of sky size and layer count;
// - `MoireSceneModel`: the scene written again from the rule text and the contract: lit points, bars, counts, stars,
//   judgement, readout hash, records and, per part, the list of shapes with name, vertex and triangle count and place.
//   It calls no function of the scene target and no mesh builder;
// - `MoirePiece`: one shape cut out of a compiled part, and the check of its vertices against the model's place.
//
// Expected numbers are the spec's and the g2204 Python model's, never the Swift output. Explicit types, plain loops, no
// random draw, no clock.
import Dispatch
import Foundation
import MoireObservatoryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import MoireObservatoryScene

// MARK: - Levels

/// The twelve fixed levels, rebuilt here because a test target cannot import another; `fixturesAreR03G2201s` compares
/// their fingerprints.
///
/// Every member is deterministic; a level costs O(layers + points) plus its own checks.
enum MoireObservatorySceneFixtures {
    typealias Level = MoireObservatoryLevel

    /// The twelve fingerprints in the order of ``all()``: ten of MoireObservatoryLevelTests.swift:34 … :43, then
    /// `r03-g22-empty` and `r03-g22-full` (contracts/scene.md §8).
    static let fingerprints: [String] = [
        "09694b5c9d13a1da4c630dd43d16e614de28c7ab6511a5197c49c7ce874da2cb",
        "8ea062b625fedda9a4ed42303e262cd64d9bc4823517c2695a5e17b91dcad442",
        "f6dc0808659c2726b5635001ddf217e1759f78ce7650e16701883f460f4053e9",
        "e490a03d5cccf86514c35e371a4688bee20eca625ea257bc5018ede37d458d53",
        "c6386907e6837b7b6fbe946d3dc8f43eb87a18695aab3145088609ac9a79f7e5",
        "27690138feca9a90ad2a02e25bb1525f6a56cb7db000224c8716955bde110974",
        "739de61acd037bce7890c084a86988bfd7aa5ef1582cd8d12aab3dc9f9c7c003",
        "515448a7943e7e6a0aea940eac118653e28d58a7dddc8a3aa7f021aae6a483f8",
        "4d541b13df2dfcb48baccee7cb1440bc9d5a84005966e62a6ac547590cd4a202",
        "11e64d557488a45d517a75d9f8ebb15f53e476fd9f2dca60b6ec304277ef5a5b",
        "4b2a7a92495f2c2ab64802628cad4e5c78a448b98c363dcf541ef11271c8f4b3",
        "6249dbc24001fc3e1e28351ab9c8944823f9474e3e772cd9c25f0b5a6b4cc6c6",
    ]

    /// fx-small's only solving setting, `2/1,0/1,2/1` (solved:2).
    static let fxSmallSolution: MoireSetting = MoireSetting(rotations: [2, 0, 2], offsets: [1, 1, 1])

    /// The four edits from fx-small's start `2/1,7/0,5/3` to ``fxSmallSolution`` (contracts/scene.md §8).
    static let fxEdits: [MoireDialEdit] = [
        MoireDialEdit(layer: 1, dial: .offset, value: 1), MoireDialEdit(layer: 1, dial: .rotation, value: 0),
        MoireDialEdit(layer: 2, dial: .offset, value: 1), MoireDialEdit(layer: 2, dial: .rotation, value: 2),
    ]

    /// r03-g22-fx-small: 8 × 7, three layers, layer 0 locked; start `2/1,7/0,5/3` missing:5.2.
    static func fxSmall() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-fx-small", width: 8, height: 7, periods: [2, 3, 4], rotations: [2, 7, 5],
                  offsets: [1, 0, 3], locked: [0], targetX: [5, 2], targetY: [2, 5], forbiddenX: [6],
                  forbiddenY: [5], allowance: 2, budget: 6)
    }

    /// r03-g22-cx-parity: 4 × 4, two layers, certified impossible; start `2/1,3/1` physically missing:2.2.
    static func cxParity() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-cx-parity", width: 4, height: 4, periods: [2, 2], rotations: [2, 3], offsets: [1, 1],
                  locked: [0], targetX: [2], targetY: [2], allowance: 1, budget: 3, certifiedImpossible: true)
    }

    /// r03-g22-cx-forbidden: 4 × 4, two layers, certified impossible; start `2/1,6/1`.
    static func cxForbidden() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-cx-forbidden", width: 4, height: 4, periods: [2, 2], rotations: [2, 6],
                  offsets: [1, 1], locked: [0], targetX: [2], targetY: [3], forbiddenX: [0], forbiddenY: [1],
                  allowance: 0, budget: 3, certifiedImpossible: true)
    }

    /// r03-g22-cx-strays: 4 × 3, two layers, certified impossible; start `6/0,5/1` physically strays:1.
    static func cxStrays() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-cx-strays", width: 4, height: 3, periods: [2, 2], rotations: [6, 5], offsets: [0, 1],
                  locked: [0], targetX: [3], targetY: [1], allowance: 0, budget: 3, certifiedImpossible: true)
    }

    /// r03-g22-pair: 6 × 5, two layers; start `3/2,2/2` missing:4.0.
    static func pair() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-pair", width: 6, height: 5, periods: [3, 4], rotations: [3, 2], offsets: [2, 2],
                  locked: [0], targetX: [4, 2], targetY: [0, 4], forbiddenX: [4], forbiddenY: [4], allowance: 1,
                  budget: 4)
    }

    /// r03-g22-trio: 9 × 8, three layers; start `2/0,4/0,7/3` missing:8.2.
    static func trio() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-trio", width: 9, height: 8, periods: [2, 3, 5], rotations: [2, 4, 7],
                  offsets: [0, 0, 3], locked: [0], targetX: [8, 0, 3], targetY: [2, 4, 7], forbiddenX: [6, 3],
                  forbiddenY: [5, 6], allowance: 2, budget: 8)
    }

    /// r03-g22-quad: 10 × 9, four layers, layers 0 and 2 locked; start `5/0,6/2,0/0,1/2` missing:4.0.
    static func quad() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-quad", width: 10, height: 9, periods: [2, 3, 2, 4], rotations: [5, 6, 0, 1],
                  offsets: [0, 2, 0, 2], locked: [0, 2], targetX: [4, 4, 4], targetY: [0, 2, 6],
                  forbiddenX: [9, 2, 2], forbiddenY: [0, 1, 3], allowance: 2, budget: 8)
    }

    /// r03-g22-locked: 7 × 7, three layers, layers 0 and 1 locked; start `4/2,5/0,7/1` missing:4.1.
    static func locked() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-locked", width: 7, height: 7, periods: [3, 2, 5], rotations: [4, 5, 7],
                  offsets: [2, 0, 1], locked: [0, 1], targetX: [4, 4], targetY: [1, 4], forbiddenX: [3],
                  forbiddenY: [4], allowance: 1, budget: 3)
    }

    /// r03-g22-wide: 12 × 12, four free layers, forbidden 10.7 and 11.7 side by side; start `6/0,3/1,7/0,4/0`
    /// missing:3.1.
    static func wide() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-wide", width: 12, height: 12, periods: [2, 3, 4, 5], rotations: [6, 3, 7, 4],
                  offsets: [0, 1, 0, 0], locked: [], targetX: [3, 2, 1, 0], targetY: [1, 3, 5, 7],
                  forbiddenX: [2, 10, 11, 2], forbiddenY: [2, 7, 7, 9], allowance: 3, budget: 40)
    }

    /// r03-g22-tight: 3 × 4, two layers, allowance 0, budget 1; start `1/0,2/2` missing:1.0.
    static func tight() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-tight", width: 3, height: 4, periods: [2, 4], rotations: [1, 2], offsets: [0, 2],
                  locked: [0], targetX: [1], targetY: [0], forbiddenX: [0, 2], forbiddenY: [0, 0], allowance: 0,
                  budget: 1)
    }

    /// r03-g22-empty (new): 2 × 2, periods 6 and 2; layer 0 lights nothing at the start `0/3,0/0`, missing:0.0.
    static func empty() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-empty", width: 2, height: 2, periods: [6, 2], rotations: [0, 0], offsets: [3, 0],
                  locked: [], targetX: [0], targetY: [0], allowance: 0, budget: 4)
    }

    /// r03-g22-full (new): 12 × 12, four equal layers of period 2 at `0/0`: 72 stars, none the target 1.0.
    static func full() throws(MoireObservatoryError) -> Level {
        try Level(id: "r03-g22-full", width: 12, height: 12, periods: [2, 2, 2, 2], rotations: [0, 0, 0, 0],
                  offsets: [0, 0, 0, 0], locked: [], targetX: [1], targetY: [0], allowance: 8, budget: 4)
    }

    /// The twelve levels, in the order of ``fingerprints``.
    static func all() throws(MoireObservatoryError) -> [Level] {
        [try fxSmall(), try cxParity(), try cxForbidden(), try cxStrays(), try pair(), try trio(), try quad(),
         try locked(), try wide(), try tight(), try empty(), try full()]
    }

    /// The setting of a line "r/o,r/o,…"; an unreadable number reads as −1. O(layers).
    static func setting(_ line: String) -> MoireSetting {
        var rotations: [Int] = []
        var offsets: [Int] = []
        for pair in line.split(separator: ",") {
            let numbers: [Substring] = pair.split(separator: "/")
            rotations.append(numbers.count == 2 ? Int(numbers[0]) ?? -1 : -1)
            offsets.append(numbers.count == 2 ? Int(numbers[1]) ?? -1 : -1)
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }
}

// MARK: - Rows

/// Vertices and triangles of a shape, a part or a scene.
struct MoireCount: Sendable, Equatable {
    /// Vertices.
    let v: Int
    /// Triangles.
    let t: Int

    /// The componentwise sum.
    static func + (a: MoireCount, b: MoireCount) -> MoireCount { MoireCount(v: a.v + b.v, t: a.t + b.t) }
}

/// One named scene of tasks.md §Fixtures with the model's values.
struct MoireKnownScene: Sendable {
    /// The level id.
    let id: String
    /// The word of the probe line: "start", "target", "solution", "forbidden" or "strays".
    let label: String
    /// The setting's line.
    let line: String
    /// The number of parts.
    let parts: Int
    /// Vertices on rows 0 … 3.
    let vertices: [Int]
    /// Triangles on rows 0 … 3.
    let triangles: [Int]
    /// The text of `judge`.
    let judgement: String
    /// The first 16 hex digits of the records digest.
    let digest: String
}

/// One compiled scene without its meshes.
struct MoireSweepRow: Sendable {
    /// The level id.
    let id: String
    /// "start", "target", "step <n>" or a named scene's word.
    let label: String
    /// The setting's line.
    let line: String
    /// The requested tier, 0 … 3.
    let tier: Int
    /// The compile error, or nil. Every later member keeps its default when it is set.
    var failure: String?
    /// The detail row used; −1 after a failure.
    var detailRow: Int = -1
    /// The part kinds in order.
    var kinds: [MoirePartKind] = []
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
    /// The snapshot's readout hash.
    var readout: String = ""
    /// The snapshot's judgement text.
    var judgement: String = ""
    /// The snapshot's verdict text, or nil.
    var verdict: String?
    /// The snapshot's vertex count.
    var vertexCount: Int = 0
    /// The snapshot's draw calls.
    var drawCalls: Int = 0
    /// The centre of the snapshot's bounding sphere.
    var boundsCentre: Vec3 = Vec3(0, 0, 0)
    /// The radius of the snapshot's bounding sphere.
    var boundsRadius: Double = 0
    /// Every difference from ``MoireSceneModel``, "<category>: <text>" with a part kind's raw value (a wrong place),
    /// "keys", "counts", "records" or "bounds" as category; empty when the scene is as the spec says.
    var mismatches: [String] = []

    /// The sum of the part triangles.
    var triangleCount: Int { triangles.reduce(0, +) }

    /// The value of `kinds=`: b, r, m, f, g<k>, d<k>, s, t, v joined by ",".
    var codes: String {
        var texts: [String] = []
        for (position, kind) in kinds.enumerated() {
            switch kind {
            case .board: texts.append("b")
            case .frame: texts.append("r")
            case .marks: texts.append("m")
            case .field: texts.append("f")
            case .grating: texts.append("g\(indices[position])")
            case .dial: texts.append("d\(indices[position])")
            case .stars: texts.append("s")
            case .tally: texts.append("t")
            case .verdict: texts.append("v")
            }
        }
        return texts.joined(separator: ",")
    }
}

/// One witness edit: the scenes before and after it, both at tier 3.
struct MoireStepRow: Sendable {
    /// The level id.
    let id: String
    /// The edit, 1 … moves.
    let step: Int
    /// The edited layer.
    let layer: Int
    /// The parts "<kind> <index>" present in one scene only or with another mesh or other records, in scene order.
    let changed: [String]
    /// The parts whose meshes differ although their records are equal (never expected).
    let unexplained: [String]
}

/// One level's witness at tier 3.
struct MoireWitnessWalk: Sendable {
    /// The level id.
    let id: String
    /// The scenes: the start, then one per edit.
    let rows: [MoireSweepRow]
    /// The edits; fewer than `rows.count − 1` only after a compile error.
    let steps: [MoireStepRow]
}

/// One level's cache walk: one `MoireSceneCache` over its witness settings at tier 3.
struct MoireCacheWalk: Sendable {
    /// The level id.
    let id: String
    /// `partBuilds` after the walk.
    let keys: Int
    /// The distinct cached parts of the walk by ``MoireSceneModel/cacheKeys(_:_:)``.
    let modelKeys: Int
    /// `levelBuilds` after the walk.
    let levelBuilds: Int
    /// The compile errors.
    let errors: [String]
}

/// The least distance of two dial centres of one combination in the first view of a 390 × 844 screen.
struct MoireDialGap: Sendable {
    /// The sky's width, 2 … 12.
    let width: Int
    /// The sky's height, 2 … 12.
    let height: Int
    /// The number of layers, 2 … 4.
    let layers: Int
    /// The least distance in points; −1 when the level did not compile.
    let least: Double
    /// Whether every dial centre is on the screen.
    let onScreen: Bool
}

/// Values written by index from worker threads under a lock.
final class MoireIndexBox<Value: Sendable>: @unchecked Sendable {
    private let lock: NSLock = NSLock()
    private var slots: [Value?]

    /// `count` empty slots.
    init(count: Int) { slots = [Value?](repeating: nil, count: count) }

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

// MARK: - Shapes

/// Where the vertices of one shape must be (world units).
enum MoireForm: Sendable {
    /// A prism: every outline corner three times on `bottom` and three times on `top` (z).
    case prism(outline: [Vec2], bottom: Double, top: Double)
    /// A ring about +z: `segments` corners from an axis on, at radii `inner` and `outer`, z `bottom` and `top`.
    case band(centre: Vec2, inner: Double, outer: Double, bottom: Double, top: Double, segments: Int)
    /// A sphere.
    case ball(centre: Vec3, radius: Double)
    /// A capsule about the segment `from` … `to`.
    case capsule(from: Vec3, to: Vec3, radius: Double)
    /// A cube with rounded edges: every vertex at distance `bevel` from the cube of edge `edge` − 2 · `bevel`.
    case cube(centre: Vec3, edge: Double, bevel: Double)
}

/// One shape of a part as the model expects it.
struct MoireShape: Sendable {
    /// board, console, foot, post, rail, ring, square, field, bar, ball, tag, rotation, needle, offset, glyph,
    /// lock-ball, lock-cube, mast, cap-star, cap-ball, cap-cube, pip, diamond, rod, hoop or hoop-4.
    let name: String
    /// Vertices and triangles by the shared builder's formula.
    let count: MoireCount
    /// The place of its vertices.
    let form: MoireForm
    /// The point the shape is centred on (for a sector the centre of its ring).
    let centre: Vec3
}

/// One shape cut out of a compiled part.
struct MoirePiece {
    /// What the model expects there.
    let shape: MoireShape
    /// The compiled positions.
    let points: ArraySlice<Vec3>

    /// The least coordinates.
    var low: Vec3 {
        var v: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        for p in points { v = Vec3(min(v.x, p.x), min(v.y, p.y), min(v.z, p.z)) }
        return v
    }

    /// The greatest coordinates.
    var high: Vec3 {
        var v: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for p in points { v = Vec3(max(v.x, p.x), max(v.y, p.y), max(v.z, p.z)) }
        return v
    }

    /// The compiled centre: the mean of a prism's corners (a triangle or star is not centred in its box), the middle
    /// of the box of every other form.
    var centre: Vec3 {
        guard case .prism = shape.form else { return (low + high) * 0.5 }
        var sum: Vec3 = Vec3(0, 0, 0)
        for p in points { sum += p }
        return sum * (1 / Double(max(1, points.count)))
    }

    /// The least and greatest distance of a position from the axis through (`x`, `y`) along z.
    func radii(x: Double, y: Double) -> (inner: Double, outer: Double) {
        var inner: Double = Double.infinity
        var outer: Double = 0
        for p in points {
            let dx: Double = p.x - x
            let dy: Double = p.y - y
            let distance: Double = (dx * dx + dy * dy).squareRoot()
            inner = min(inner, distance)
            outer = max(outer, distance)
        }
        return (inner, outer)
    }

    /// The least and greatest value of `a` · x + `b` · y over the positions.
    func span(_ a: Double, _ b: Double) -> (low: Double, high: Double) {
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        for p in points {
            let value: Double = a * p.x + b * p.y
            low = min(low, value)
            high = max(high, value)
        }
        return (low, high)
    }

    /// The first vertex that is not where the shape's form puts it, or nil. O(vertices · corners).
    var problem: String? {
        switch shape.form {
        case .prism(let outline, let bottom, let top):
            return prismProblem(outline, bottom: bottom, top: top)
        case .band(let centre, let inner, let outer, let bottom, let top, let segments):
            return bandProblem(centre, inner: inner, outer: outer, bottom: bottom, top: top, segments: segments)
        case .ball(let centre, let radius):
            for p in points where !Self.near((p - centre).length, radius) { return "\(shape.name): \(p) off the ball" }
            let size: Vec3 = high - low
            let widest: Double = max(size.x, size.y, size.z)
            return Self.near(widest, 2 * radius) ? nil : "\(shape.name): \(widest) wide"
        case .capsule(let from, let to, let radius):
            return capsuleProblem(from, to, radius)
        case .cube(let centre, let edge, let bevel):
            return cubeProblem(centre, edge: edge, bevel: bevel)
        }
    }

    /// Whether two values lie within 1e-9.
    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-9 }

    /// Every corner of the outline three times at both heights and nothing else.
    private func prismProblem(_ outline: [Vec2], bottom: Double, top: Double) -> String? {
        var hits: [Int] = [Int](repeating: 0, count: 2 * outline.count)
        for p in points {
            let level: Int
            if Self.near(p.z, bottom) {
                level = 0
            } else if Self.near(p.z, top) {
                level = 1
            } else {
                return "\(shape.name): z \(p.z), expected \(bottom) or \(top)"
            }
            var corner: Int = -1
            for (index, q) in outline.enumerated() where Self.near(p.x, q.x) && Self.near(p.y, q.y) { corner = index }
            if corner < 0 { return "\(shape.name): (\(p.x), \(p.y)) is no corner" }
            hits[2 * corner + level] += 1
        }
        for count in hits where count != 3 { return "\(shape.name): a corner \(count) times" }
        return nil
    }

    /// The closed profile of a band, five points, at every corner angle; the seam repeats the first one.
    private func bandProblem(_ centre: Vec2, inner: Double, outer: Double, bottom: Double, top: Double,
                             segments: Int) -> String? {
        var hits: [Int] = [0, 0, 0, 0]
        for p in points {
            let dx: Double = p.x - centre.x
            let dy: Double = p.y - centre.y
            let radius: Double = (dx * dx + dy * dy).squareRoot()
            let outside: Bool = Self.near(radius, outer)
            let above: Bool = Self.near(p.z, top)
            if !outside && !Self.near(radius, inner) { return "\(shape.name): radius \(radius)" }
            if !above && !Self.near(p.z, bottom) { return "\(shape.name): z \(p.z)" }
            let turns: Double = atan2(dy, dx) * Double(segments) / (2 * Double.pi)
            if abs(turns - turns.rounded()) > 1e-7 { return "\(shape.name): a corner at \(turns) segments" }
            hits[(outside ? 2 : 0) + (above ? 1 : 0)] += 1
        }
        let ring: Int = segments + 1
        return hits == [2 * ring, ring, ring, ring] ? nil : "\(shape.name): corners \(hits)"
    }

    /// Every vertex at `radius` from the segment, and both tips reached.
    private func capsuleProblem(_ from: Vec3, _ to: Vec3, _ radius: Double) -> String? {
        let length: Double = (to - from).length
        let axis: Vec3 = (to - from) / length
        var least: Double = Double.infinity
        var most: Double = -Double.infinity
        for p in points {
            let along: Double = (p - from).dot(axis)
            let nearest: Vec3 = from + axis * min(max(along, 0), length)
            if !Self.near((p - nearest).length, radius) { return "\(shape.name): \(p) off the capsule" }
            least = min(least, along)
            most = max(most, along)
        }
        let whole: Bool = Self.near(least, -radius) && Self.near(most, length + radius)
        return whole ? nil : "\(shape.name): from \(least) to \(most) of \(length)"
    }

    /// Every vertex at `bevel` from the inner cube, and all six faces reached.
    private func cubeProblem(_ centre: Vec3, edge: Double, bevel: Double) -> String? {
        let inner: Double = edge / 2 - bevel
        for p in points {
            let q: Vec3 = p - centre
            let inside: Vec3 = Vec3(min(max(q.x, -inner), inner), min(max(q.y, -inner), inner),
                                    min(max(q.z, -inner), inner))
            if !Self.near((q - inside).length, bevel) { return "\(shape.name): \(p) off the cube" }
        }
        let half: Vec3 = Vec3(edge / 2, edge / 2, edge / 2)
        let reach: Bool = (low - (centre - half)).length <= 1e-9 && (high - (centre + half)).length <= 1e-9
        return reach ? nil : "\(shape.name): \(low) … \(high)"
    }
}

// MARK: - The model

/// One bar as the model finds it.
struct MoireModelLine: Sendable, Equatable {
    /// a · x + b · y.
    let value: Int
    /// The first lit point, row-major.
    let first: MoirePoint
    /// The last lit point, row-major.
    let last: MoirePoint
    /// The number of lit points.
    let count: Int
}

/// What the rules say about one setting.
struct MoireSceneTruth: Sendable {
    /// The lit points of every layer, row-major.
    let lit: [[MoirePoint]]
    /// The bars of every layer, by ascending value.
    let lines: [[MoireModelLine]]
    /// How many layers light each point: row y, then column x.
    let counts: [[Int]]
    /// The points every layer lights, row-major.
    let stars: [MoirePoint]
    /// The stars that are no targets.
    let strays: [MoirePoint]
    /// "solved:<n>", "missing:<x>.<y>", "forbidden:<x>.<y>" or "strays:<n>".
    let physical: String
    /// "impossible" on a certified level, else `physical`.
    let judgement: String
    /// SHA-256 of the readout text (MoireObservatorySky.swift, file header).
    let readout: String
}

/// A point where whole lines of every layer meet and no sky point is: (x ÷ d, y ÷ d), reduced, d at least 2.
struct MoireCrossing: Sendable, Hashable {
    /// The numerator of x.
    let x: Int
    /// The numerator of y.
    let y: Int
    /// The common denominator.
    let d: Int
}

/// The scene written again from the rule text (spec, first section) and contracts/scene.md §3, §4 and §8.
///
/// Every function is a pure function of its arguments and calls nothing of the scene target. Range: the levels and
/// boards of this file. Cost: O(width · height · layers) for the truth, O(shapes) for a part.
enum MoireSceneModel {
    typealias Level = MoireObservatoryLevel

    /// The ring of normals, rotation 0 … 7.
    static let normals: [(a: Int, b: Int)] = [(1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (-1, 2), (-1, 1), (-2, 1)]

    /// One detail row written again (spec D10).
    struct Detail: Sendable {
        /// Bevel segments of a lock cube.
        let bevel: Int
        /// Sphere segments of ball caps and lock balls.
        let sphere: Int
        /// Capsule segments.
        let capsule: Int
        /// Segments of a round ring.
        let ring: Int
        /// Arc steps of a sector.
        let arc: Int
        /// Sphere segments of a ball on a bar.
        let bead: Int
    }

    /// Detail rows 0 … 3.
    static let details: [Detail] = [
        Detail(bevel: 3, sphere: 6, capsule: 3, ring: 24, arc: 6, bead: 3),
        Detail(bevel: 2, sphere: 5, capsule: 3, ring: 24, arc: 4, bead: 3),
        Detail(bevel: 2, sphere: 4, capsule: 2, ring: 12, arc: 3, bead: 2),
        Detail(bevel: 1, sphere: 3, capsule: 2, ring: 12, arc: 2, bead: 2),
    ]

    /// The twelve gaps of contracts/scene.md §8 at the least pitch, 1.30, in the order of the probe line.
    static let gaps: [(name: String, value: Double)] = [
        ("bar_end_to_rail", gapBarEnd), ("tag_to_post", 0.66 - 0.16 - 0.42 - 0.04),
        ("tally_to_rod", 1 - 0.05 - 0.05 - 0.75 - 0.12), ("pip_to_diamond", 0.30 - 0.07 - 0.12),
        ("bar_to_bar", 2 / 5.0.squareRoot() - 0.09), ("mark_to_mark", 1 - 0.38 - 0.40),
        ("cap_to_cap", 1 - 2 * 0.26), ("hoop_to_cap", 1 - 0.52 - 0.26),
        ("cap_front_to_post_tip", 0.38 + 0.04 - 0.28 - 0.13), ("needle_to_ring", 1.30 * needleShare),
        ("lock_to_dial", 1.30 * lockShare), ("dial_to_dial", 1.30 * (1 - 2 * 0.40)),
    ]
    /// 0.42 − 0.025 − √(0.35² + 0.045²).
    static let gapBarEnd: Double = 0.42 - 0.025 - (0.35 * 0.35 + 0.045 * 0.045).squareRoot()
    /// 0.24 − √(0.18² + 0.025²), in units of the pitch.
    static let needleShare: Double = 0.24 - (0.18 * 0.18 + 0.025 * 0.025).squareRoot()
    /// 0.5 − 0.40 − 0.10 ÷ √2, in units of the pitch.
    static let lockShare: Double = 0.5 - 0.40 - 0.10 / 2.0.squareRoot()

    // MARK: Truth

    /// The remainder of `value` by `period`, 0 … period − 1.
    static func residue(_ value: Int, _ period: Int) -> Int { ((value % period) + period) % period }

    /// The points layer `k` lights: a·x + b·y + o is a multiple of p; row-major.
    static func lit(_ level: Level, _ setting: MoireSetting, _ k: Int) -> [MoirePoint] {
        let normal: (a: Int, b: Int) = normals[setting.rotations[k]]
        var points: [MoirePoint] = []
        for y in 0..<level.height {
            for x in 0..<level.width {
                let value: Int = normal.a * x + normal.b * y + setting.offsets[k]
                if residue(value, level.periods[k]) == 0 { points.append(MoirePoint(x: x, y: y)) }
            }
        }
        return points
    }

    /// One bar per value of a·x + b·y a lit point takes, ascending.
    static func lines(_ points: [MoirePoint], rotation: Int) -> [MoireModelLine] {
        let normal: (a: Int, b: Int) = normals[rotation]
        var values: Set<Int> = []
        for p in points { values.insert(normal.a * p.x + normal.b * p.y) }
        var result: [MoireModelLine] = []
        for value in values.sorted() {
            var on: [MoirePoint] = []
            for p in points where normal.a * p.x + normal.b * p.y == value { on.append(p) }
            result.append(MoireModelLine(value: value, first: on[0], last: on[on.count - 1], count: on.count))
        }
        return result
    }

    /// The targets in stored order.
    static func targets(_ level: Level) -> [MoirePoint] {
        var points: [MoirePoint] = []
        for i in 0..<level.targetX.count { points.append(MoirePoint(x: level.targetX[i], y: level.targetY[i])) }
        return points
    }

    /// The forbidden points in stored order.
    static func forbidden(_ level: Level) -> [MoirePoint] {
        var points: [MoirePoint] = []
        for i in 0..<level.forbiddenX.count {
            points.append(MoirePoint(x: level.forbiddenX[i], y: level.forbiddenY[i]))
        }
        return points
    }

    /// Everything the rules say about a board.
    static func truth(_ level: Level, _ setting: MoireSetting) -> MoireSceneTruth {
        let n: Int = level.periods.count
        var lists: [[MoirePoint]] = []
        var bars: [[MoireModelLine]] = []
        var counts: [[Int]] = [[Int]](repeating: [Int](repeating: 0, count: level.width), count: level.height)
        for k in 0..<n {
            let points: [MoirePoint] = lit(level, setting, k)
            for p in points { counts[p.y][p.x] += 1 }
            lists.append(points)
            bars.append(lines(points, rotation: setting.rotations[k]))
        }
        let goals: [MoirePoint] = targets(level)
        var stars: [MoirePoint] = []
        var strays: [MoirePoint] = []
        for y in 0..<level.height {
            for x in 0..<level.width where counts[y][x] == n {
                let p: MoirePoint = MoirePoint(x: x, y: y)
                stars.append(p)
                if !goals.contains(p) { strays.append(p) }
            }
        }
        let physical: String = verdict(level, stars: stars, strays: strays.count)
        let readout: String = readoutHash(level, setting, lit: lists, stars: stars, strays: strays, physical)
        return MoireSceneTruth(lit: lists, lines: bars, counts: counts, stars: stars, strays: strays,
                               physical: physical, judgement: level.certifiedImpossible ? "impossible" : physical,
                               readout: readout)
    }

    /// The first failure in the order missing target, forbidden star, too many strays; else solved.
    static func verdict(_ level: Level, stars: [MoirePoint], strays: Int) -> String {
        for p in targets(level) where !stars.contains(p) { return "missing:\(p.x).\(p.y)" }
        for p in forbidden(level) where stars.contains(p) { return "forbidden:\(p.x).\(p.y)" }
        return strays > level.allowance ? "strays:\(strays)" : "solved:\(strays)"
    }

    /// The readout hash written again from the kernel's documented text.
    static func readoutHash(_ level: Level, _ setting: MoireSetting, lit: [[MoirePoint]], stars: [MoirePoint],
                            strays: [MoirePoint], _ physical: String) -> String {
        var layers: [String] = []
        var lists: [String] = []
        for k in 0..<level.periods.count {
            layers.append("\(k):\(level.periods[k]),\(setting.rotations[k]),\(setting.offsets[k])")
            lists.append(joined(lit[k], none: ""))
        }
        var text: String = "sky \(level.width) \(level.height) allowance \(level.allowance)\n"
        text += "layers " + layers.joined(separator: ";") + "\n"
        text += "lit " + lists.joined(separator: ";") + "\n"
        text += "stars " + joined(stars, none: "") + "\n"
        text += "strays " + joined(strays, none: "") + "\n"
        return sha(text + "judgement " + physical + "\n")
    }

    /// SHA-256 hex of `text`.
    static func sha(_ text: String) -> String { StableHash.sha256Hex(Array(text.utf8)) }

    /// "<x>.<y>" joined by ",", or `none` for no point.
    static func joined(_ points: [MoirePoint], none: String) -> String {
        if points.isEmpty { return none }
        var texts: [String] = []
        for p in points { texts.append("\(p.x).\(p.y)") }
        return texts.joined(separator: ",")
    }

    /// The setting with every offset's sign turned (counterexample 2).
    static func turned(_ level: Level, _ setting: MoireSetting) -> MoireSetting {
        var offsets: [Int] = []
        for k in 0..<level.periods.count { offsets.append(residue(-setting.offsets[k], level.periods[k])) }
        return MoireSetting(rotations: setting.rotations, offsets: offsets)
    }

    /// The points of the sky's rectangle that are no sky points and lie on a whole line of every layer
    /// (counterexample 1), sorted by d, y, x. Exact fractions: two lines u and v meet at (x ÷ det, y ÷ det).
    static func crossings(_ level: Level, _ setting: MoireSetting) -> [MoireCrossing] {
        let n: Int = level.periods.count
        var found: Set<MoireCrossing> = []
        for i in 0..<n {
            for j in (i + 1)..<max(n, i + 1) {
                let p: (a: Int, b: Int) = normals[setting.rotations[i]]
                let q: (a: Int, b: Int) = normals[setting.rotations[j]]
                let det: Int = p.a * q.b - p.b * q.a
                if det == 0 { continue }
                for u in lineValues(level, setting, i) {
                    for v in lineValues(level, setting, j) {
                        let sign: Int = det < 0 ? -1 : 1
                        let x: Int = sign * (u * q.b - v * p.b)
                        let y: Int = sign * (p.a * v - q.a * u)
                        if let point = crossing(level, setting, x: x, y: y, d: sign * det) { found.insert(point) }
                    }
                }
            }
        }
        return found.sorted { (l: MoireCrossing, r: MoireCrossing) -> Bool in
            (l.d, l.y, l.x) < (r.d, r.y, r.x)
        }
    }

    /// Every value of a·x + b·y in the sky's rectangle on which layer `k` has a line.
    static func lineValues(_ level: Level, _ setting: MoireSetting, _ k: Int) -> [Int] {
        let normal: (a: Int, b: Int) = normals[setting.rotations[k]]
        let right: Int = normal.a * (level.width - 1)
        let up: Int = normal.b * (level.height - 1)
        var values: [Int] = []
        for value in (min(0, right) + min(0, up))...(max(0, right) + max(0, up))
        where residue(value + setting.offsets[k], level.periods[k]) == 0 {
            values.append(value)
        }
        return values
    }

    /// (x ÷ d, y ÷ d) reduced when it is a crossing in the sense of ``crossings(_:_:)``, else nil; d at least 1.
    static func crossing(_ level: Level, _ setting: MoireSetting, x: Int, y: Int, d: Int) -> MoireCrossing? {
        if x < 0 || y < 0 || x > (level.width - 1) * d || y > (level.height - 1) * d { return nil }
        if x % d == 0 && y % d == 0 { return nil }
        for k in 0..<level.periods.count {
            let normal: (a: Int, b: Int) = normals[setting.rotations[k]]
            let value: Int = normal.a * x + normal.b * y + setting.offsets[k] * d
            if residue(value, level.periods[k] * d) != 0 { return nil }
        }
        var divisor: Int = d
        while x % divisor != 0 || y % divisor != 0 || d % divisor != 0 { divisor -= 1 }
        return MoireCrossing(x: x / divisor, y: y / divisor, d: d / divisor)
    }

    // MARK: Boards

    /// The first reason a setting is no board, in the order of `isBoard`: "layers", "dial <k>", "locked <k>"; nil for
    /// a board.
    static func expectedReason(_ level: Level, _ setting: MoireSetting) -> String? {
        let n: Int = level.periods.count
        if setting.rotations.count != n || setting.offsets.count != n { return "layers" }
        for k in 0..<n {
            if setting.rotations[k] < 0 || setting.rotations[k] > 7 { return "dial \(k)" }
            if setting.offsets[k] < 0 || setting.offsets[k] >= level.periods[k] { return "dial \(k)" }
        }
        for k in level.locked {
            if setting.rotations[k] != level.rotations[k] || setting.offsets[k] != level.offsets[k] {
                return "locked \(k)"
            }
        }
        return nil
    }

    /// The enumerated settings around a level's start (contracts/scene.md §8, `refusalPopulation`): each list one
    /// longer and one shorter, then per layer every rotation −1 … 8 and every offset −1 … p.
    static func refusalSettings(_ level: Level) -> [MoireSetting] {
        let r: [Int] = level.rotations
        let o: [Int] = level.offsets
        var settings: [MoireSetting] = [
            MoireSetting(rotations: r + [0], offsets: o), MoireSetting(rotations: Array(r.dropLast()), offsets: o),
            MoireSetting(rotations: r, offsets: o + [0]), MoireSetting(rotations: r, offsets: Array(o.dropLast())),
        ]
        for k in 0..<level.periods.count {
            for value in -1...8 {
                var rotations: [Int] = r
                rotations[k] = value
                settings.append(MoireSetting(rotations: rotations, offsets: o))
            }
            for value in -1...level.periods[k] {
                var offsets: [Int] = o
                offsets[k] = value
                settings.append(MoireSetting(rotations: r, offsets: offsets))
            }
        }
        return settings
    }

    // MARK: Layout

    /// P = c · (max(W, H) + 1) + 0.4 with c = 0.30 for 2 and 3 layers and 0.42 for 4.
    static func pitch(_ level: Level) -> Double {
        let c: Double = level.periods.count < 4 ? 0.30 : 0.42
        return c * Double(max(level.width, level.height) + 1) + 0.4
    }

    /// z of layer `k`.
    static func plane(_ k: Int) -> Double { 0.28 + 0.16 * Double(k) }

    /// The sky point (x, y) at height z.
    static func place(_ level: Level, _ p: MoirePoint, z: Double) -> Vec3 {
        Vec3(Double(p.x) - Double(level.width - 1) / 2, Double(p.y) - Double(level.height - 1) / 2, z)
    }

    /// The upper edge of the console board.
    static func consoleTop(_ level: Level) -> Double { -Double(level.height + 1) / 2 - 0.10 }

    /// The centre of the rotation dial (`offset` false) or offset dial of layer `k`.
    static func dialCentre(_ level: Level, _ k: Int, offset: Bool) -> Vec3 {
        let p: Double = pitch(level)
        let x: Double = (Double(k) - Double(level.periods.count - 1) / 2) * p
        return Vec3(x, consoleTop(level) - (offset ? 1.5 : 0.5) * p, 0)
    }

    /// The bounding sphere of board, foot and corner posts: the middle of their box and the farthest foot corner (the
    /// foot is the widest, lowest and deepest part).
    static func bounds(_ level: Level) -> (centre: Vec3, radius: Double) {
        let p: Double = pitch(level)
        let half: Double = max(Double(level.width + 1), Double(level.periods.count) * p) / 2
        let top: Double = Double(level.height + 1) / 2
        let bottom: Double = consoleTop(level) - 2 * p - 0.10
        let front: Double = max(1.00, plane(level.periods.count - 1) + 0.42)
        let centre: Vec3 = Vec3(0, (top + bottom) / 2, (front - 0.60) / 2)
        return (centre, Vec3(half, bottom - centre.y, -0.60 - centre.z).length)
    }

    // MARK: Records

    /// The parts in scene order.
    static func keys(_ level: Level, _ truth: MoireSceneTruth) -> [MoirePartKey] {
        var keys: [MoirePartKey] = []
        for kind in [MoirePartKind.board, .frame, .marks, .field] { keys.append(MoirePartKey(kind: kind, index: 0)) }
        for k in 0..<level.periods.count { keys.append(MoirePartKey(kind: .grating, index: k)) }
        for k in 0..<level.periods.count { keys.append(MoirePartKey(kind: .dial, index: k)) }
        if !truth.stars.isEmpty { keys.append(MoirePartKey(kind: .stars, index: 0)) }
        if level.allowance > 0 || !truth.strays.isEmpty { keys.append(MoirePartKey(kind: .tally, index: 0)) }
        if !truth.physical.hasPrefix("strays") { keys.append(MoirePartKey(kind: .verdict, index: 0)) }
        return keys
    }

    /// The class letter of a star: t target, f forbidden, s stray.
    static func starClass(_ level: Level, _ p: MoirePoint) -> String {
        if targets(level).contains(p) { return "t" }
        return forbidden(level).contains(p) ? "f" : "s"
    }

    /// The records of one part (spec D7).
    static func records(_ level: Level, _ setting: MoireSetting, _ key: MoirePartKey,
                        _ truth: MoireSceneTruth) -> String {
        let n: Int = level.periods.count
        let k: Int = key.index
        switch key.kind {
        case .board: return "\(level.width),\(level.height),\(n)"
        case .frame: return "\(n)"
        case .marks: return joined(targets(level), none: "-") + "|" + joined(forbidden(level), none: "-")
        case .field:
            var rows: [String] = []
            for row in truth.counts {
                var digits: String = ""
                for count in row { digits += "\(count)" }
                rows.append(digits)
            }
            return rows.joined(separator: "/")
        case .grating:
            var bars: [String] = []
            for l in truth.lines[k] { bars.append("\(l.first.x).\(l.first.y)>\(l.last.x).\(l.last.y)#\(l.count)") }
            let head: String = "\(level.periods[k]),\(setting.rotations[k]),\(setting.offsets[k])|"
            return head + (bars.isEmpty ? "-" : bars.joined(separator: ","))
        case .dial:
            let values: String = "\(setting.rotations[k])/8,\(setting.offsets[k])/\(level.periods[k])"
            return values + (level.locked.contains(k) ? "*" : "")
        case .stars:
            var texts: [String] = []
            for p in truth.stars { texts.append("\(p.x).\(p.y)" + starClass(level, p)) }
            return texts.joined(separator: ",")
        case .tally: return "\(truth.strays.count)/\(level.allowance)"
        case .verdict: return truth.physical
        }
    }

    /// The whole records text (contracts/scene.md §4).
    static func recordsText(_ level: Level, _ setting: MoireSetting, _ truth: MoireSceneTruth) -> String {
        var text: String = ""
        for key in keys(level, truth) {
            text += "\(key.kind.rawValue) \(key.index) " + records(level, setting, key, truth) + "\n"
        }
        return text + "readout \(truth.readout)\njudgement \(truth.judgement)\n"
    }

    /// The distinct cached parts of `settings` on one row: grating and dial per layer, rotation and offset, field per
    /// setting, stars per setting that shows one.
    static func cacheKeys(_ level: Level, _ settings: [MoireSetting]) -> Set<String> {
        var keys: Set<String> = []
        for setting in settings {
            for k in 0..<level.periods.count {
                let value: String = "\(k) \(setting.rotations[k])/\(setting.offsets[k])"
                keys.insert("grating " + value)
                keys.insert("dial " + value)
            }
            keys.insert("field " + setting.line)
            if !truth(level, setting).stars.isEmpty { keys.insert("stars " + setting.line) }
        }
        return keys
    }

    // MARK: Shapes

    /// A regular outline: corner j at `start` + 2π j ÷ count with the radii in turn.
    static func polygon(_ radii: [Double], count: Int, start: Double, x: Double, y: Double) -> [Vec2] {
        var outline: [Vec2] = []
        for j in 0..<count {
            let angle: Double = start + 2 * Double.pi * Double(j) / Double(count)
            let radius: Double = radii[j % radii.count]
            outline.append(Vec2(x + radius * cos(angle), y + radius * sin(angle)))
        }
        return outline
    }

    /// A rectangle about (x, y): `long` to each side along the unit direction (dx, dy), `wide` to each side across.
    static func rectangle(x: Double, y: Double, dx: Double, dy: Double, long: Double, wide: Double) -> [Vec2] {
        var outline: [Vec2] = []
        for (s, t) in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)] {
            let px: Double = x + s * long * dx - t * wide * dy
            let py: Double = y + s * long * dy + t * wide * dx
            outline.append(Vec2(px, py))
        }
        return outline
    }

    /// A prism of m corners: 6 m vertices, 4 m − 4 triangles.
    static func prism(_ name: String, _ outline: [Vec2], bottom: Double, top: Double, x: Double,
                      y: Double) -> MoireShape {
        let m: Int = outline.count
        return MoireShape(name: name, count: MoireCount(v: 6 * m, t: 4 * m - 4),
                          form: .prism(outline: outline, bottom: bottom, top: top),
                          centre: Vec3(x, y, (bottom + top) / 2))
    }

    /// An upright box: half sizes `hx`, `hy`.
    static func box(_ name: String, x: Double, y: Double, hx: Double, hy: Double, bottom: Double,
                    top: Double) -> MoireShape {
        prism(name, rectangle(x: x, y: y, dx: 1, dy: 0, long: hx, wide: hy), bottom: bottom, top: top, x: x, y: y)
    }

    /// Glyph 0 … 3: circle (12 corners), triangle, square, diamond.
    static func glyph(_ name: String, _ shape: Int, radius: Double, bottom: Double, top: Double, x: Double,
                      y: Double) -> MoireShape {
        let corners: Int = [12, 3, 4, 4][shape]
        let start: Double = shape == 2 ? Double.pi / 4 : Double.pi / 2
        return prism(name, polygon([radius], count: corners, start: start, x: x, y: y), bottom: bottom, top: top,
                     x: x, y: y)
    }

    /// A ring of s segments: 5 (s + 1) vertices, 8 s triangles.
    static func band(_ name: String, at p: Vec3, inner: Double, outer: Double, bottom: Double, top: Double,
                     segments s: Int) -> MoireShape {
        MoireShape(name: name, count: MoireCount(v: 5 * (s + 1), t: 8 * s),
                   form: .band(centre: Vec2(p.x, p.y), inner: inner, outer: outer, bottom: bottom, top: top,
                               segments: s),
                   centre: Vec3(p.x, p.y, (bottom + top) / 2))
    }

    /// A sphere of g segments: 4 g² + 1 vertices, 8 g² − 4 g triangles.
    static func ball(_ name: String, at centre: Vec3, radius: Double, segments g: Int) -> MoireShape {
        MoireShape(name: name, count: MoireCount(v: 4 * g * g + 1, t: 8 * g * g - 4 * g),
                   form: .ball(centre: centre, radius: radius), centre: centre)
    }

    /// A capsule of c segments: 4 c² + 2 c + 2 vertices, 8 c² triangles.
    static func capsule(_ name: String, _ from: Vec3, _ to: Vec3, radius: Double, segments c: Int) -> MoireShape {
        MoireShape(name: name, count: MoireCount(v: 4 * c * c + 2 * c + 2, t: 8 * c * c),
                   form: .capsule(from: from, to: to, radius: radius), centre: (from + to) * 0.5)
    }

    /// The four rails or rods of a rectangle: two level ones corner to corner, two upright ones 0.01 shorter at each
    /// end.
    static func rails(_ name: String, hx: Double, hy: Double, z: Double, radius: Double, segments: Int)
        -> [MoireShape] {
        let ends: [(Vec3, Vec3)] = [
            (Vec3(-hx, -hy, z), Vec3(hx, -hy, z)), (Vec3(-hx, hy, z), Vec3(hx, hy, z)),
            (Vec3(-hx, -hy + 0.01, z), Vec3(-hx, hy - 0.01, z)), (Vec3(hx, -hy + 0.01, z), Vec3(hx, hy - 0.01, z)),
        ]
        var shapes: [MoireShape] = []
        for (from, to) in ends { shapes.append(capsule(name, from, to, radius: radius, segments: segments)) }
        return shapes
    }

    /// The sectors of a dial: `count` sectors of share 0.8 between 0.24 P and 0.40 P, sector j about the ray 2π j ÷
    /// count clockwise from up, the sector `value` max(0.16, 0.10 P) deep and the others 0.05.
    static func sectors(_ name: String, count: Int, value: Int, at centre: Vec3, pitch p: Double,
                        steps: Int) -> [MoireShape] {
        var shapes: [MoireShape] = []
        let half: Double = 0.8 * Double.pi / Double(count)
        for j in 0..<count {
            let ray: Double = Double.pi / 2 - 2 * Double.pi * Double(j) / Double(count)
            var outline: [Vec2] = []
            for (radius, turn) in [(0.40 * p, 1.0), (0.24 * p, -1.0)] {
                for i in 0...steps {
                    let angle: Double = ray + turn * half * (2 * Double(i) / Double(steps) - 1)
                    outline.append(Vec2(centre.x + radius * cos(angle), centre.y + radius * sin(angle)))
                }
            }
            let depth: Double = j == value ? max(0.16, 0.10 * p) : 0.05
            shapes.append(prism(name, outline, bottom: 0, top: depth, x: centre.x, y: centre.y))
        }
        return shapes
    }

    /// The shapes of one part in merge order (data-model.md §Part contents), a dial ring as its sectors.
    static func shapes(_ level: Level, _ setting: MoireSetting, _ key: MoirePartKey, row: Int,
                       _ truth: MoireSceneTruth) -> [MoireShape] {
        let d: Detail = details[row]
        switch key.kind {
        case .board: return boardShapes(level)
        case .frame: return frameShapes(level, d)
        case .marks: return markShapes(level, d)
        case .field:
            var shapes: [MoireShape] = []
            for y in 0..<level.height {
                for x in 0..<level.width {
                    let at: Vec3 = place(level, MoirePoint(x: x, y: y), z: 0)
                    let height: Double = 0.03 + 0.03 * Double(truth.counts[y][x])
                    shapes.append(box("field", x: at.x, y: at.y, hx: 0.08, hy: 0.08, bottom: 0, top: height))
                }
            }
            return shapes
        case .grating: return gratingShapes(level, setting, key.index, d, truth)
        case .dial: return dialShapes(level, setting, key.index, d)
        case .stars: return starShapes(level, d, truth)
        case .tally: return tallyShapes(level, truth)
        case .verdict: return verdictShapes(level, d, truth)
        }
    }

    /// Sky board, console board, foot.
    static func boardShapes(_ level: Level) -> [MoireShape] {
        let p: Double = pitch(level)
        let n: Double = Double(level.periods.count)
        let edge: Double = consoleTop(level)
        let foot: Double = max(Double(level.width + 1), n * p) / 2
        return [box("board", x: 0, y: 0, hx: Double(level.width + 1) / 2, hy: Double(level.height + 1) / 2,
                    bottom: -0.10, top: 0),
                box("console", x: 0, y: edge - p, hx: n * p / 2, hy: p, bottom: -0.10, top: 0),
                box("foot", x: 0, y: edge - 2 * p - 0.05, hx: foot, hy: 0.05, bottom: -0.60, top: 1.00)]
    }

    /// Four posts (lower left, lower right, upper left, upper right), then four rails per layer.
    static func frameShapes(_ level: Level, _ d: Detail) -> [MoireShape] {
        let x: Double = Double(level.width - 1) / 2 + 0.42
        let y: Double = Double(level.height - 1) / 2 + 0.42
        let tip: Double = plane(level.periods.count - 1) + 0.38
        var shapes: [MoireShape] = []
        for (sx, sy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
            shapes.append(capsule("post", Vec3(sx * x, sy * y, 0), Vec3(sx * x, sy * y, tip), radius: 0.04,
                                  segments: d.capsule))
        }
        for k in 0..<level.periods.count {
            shapes += rails("rail", hx: x, hy: y, z: plane(k), radius: 0.025, segments: d.capsule)
        }
        return shapes
    }

    /// A round ring per target, then a four-cornered frame per forbidden point.
    static func markShapes(_ level: Level, _ d: Detail) -> [MoireShape] {
        var shapes: [MoireShape] = []
        for p in targets(level) {
            shapes.append(band("ring", at: place(level, p, z: 0), inner: 0.30, outer: 0.38, bottom: 0, top: 0.05,
                               segments: d.ring))
        }
        for p in forbidden(level) {
            shapes.append(band("square", at: place(level, p, z: 0), inner: 0.30, outer: 0.40, bottom: 0, top: 0.05,
                               segments: 4))
        }
        return shapes
    }

    /// Bars, balls and the glyph tag of layer `k`.
    static func gratingShapes(_ level: Level, _ setting: MoireSetting, _ k: Int, _ d: Detail,
                              _ truth: MoireSceneTruth) -> [MoireShape] {
        let z: Double = plane(k)
        let along: Vec2 = direction(setting.rotations[k])
        var shapes: [MoireShape] = []
        for line in truth.lines[k] {
            let from: Vec3 = place(level, line.first, z: z)
            let to: Vec3 = place(level, line.last, z: z)
            let middle: Vec3 = (from + to) * 0.5
            let outline: [Vec2] = rectangle(x: middle.x, y: middle.y, dx: along.x, dy: along.y,
                                            long: (to - from).length / 2 + 0.35, wide: 0.045)
            shapes.append(prism("bar", outline, bottom: z - 0.02, top: z + 0.02, x: middle.x, y: middle.y))
        }
        for p in truth.lit[k] {
            shapes.append(ball("ball", at: place(level, p, z: z), radius: 0.07, segments: d.bead))
        }
        let x: Double = -Double(level.width - 1) / 2 - 0.66
        let y: Double = Double(level.height - 1) / 2 - 0.36 * Double(k)
        shapes.append(glyph("tag", k, radius: 0.16, bottom: z - 0.02, top: z + 0.02, x: x, y: y))
        return shapes
    }

    /// The unit direction (−b, a) ÷ √(a² + b²) of the lines of a rotation.
    static func direction(_ rotation: Int) -> Vec2 {
        let a: Double = Double(normals[rotation].a)
        let b: Double = Double(normals[rotation].b)
        let length: Double = (a * a + b * b).squareRoot()
        return Vec2(-b / length, a / length)
    }

    /// Rotation ring, needle, offset ring, glyph and lock mark of layer `k`.
    static func dialShapes(_ level: Level, _ setting: MoireSetting, _ k: Int, _ d: Detail) -> [MoireShape] {
        let p: Double = pitch(level)
        let upper: Vec3 = dialCentre(level, k, offset: false)
        let lower: Vec3 = dialCentre(level, k, offset: true)
        var shapes: [MoireShape] = sectors("rotation", count: 8, value: setting.rotations[k], at: upper, pitch: p,
                                           steps: d.arc)
        let along: Vec2 = direction(setting.rotations[k])
        let needle: [Vec2] = rectangle(x: upper.x, y: upper.y, dx: along.x, dy: along.y, long: 0.18 * p,
                                       wide: 0.025 * p)
        shapes.append(prism("needle", needle, bottom: 0, top: 0.08, x: upper.x, y: upper.y))
        shapes += sectors("offset", count: level.periods[k], value: setting.offsets[k], at: lower, pitch: p,
                          steps: d.arc)
        shapes.append(glyph("glyph", k, radius: 0.12 * p, bottom: 0, top: 0.05, x: lower.x, y: lower.y))
        let y: Double = consoleTop(level) - p
        if level.locked.contains(k) {
            let centre: Vec3 = Vec3(upper.x, y, 0.05 * p)
            let side: Int = 2 * d.bevel + 2
            let quads: Int = 2 * d.bevel + 1
            shapes.append(MoireShape(name: "lock-cube",
                                     count: MoireCount(v: 6 * side * side - 4, t: 12 * quads * quads),
                                     form: .cube(centre: centre, edge: 0.10 * p, bevel: 0.015 * p), centre: centre))
        } else {
            shapes.append(ball("lock-ball", at: Vec3(upper.x, y, 0.06 * p), radius: 0.06 * p, segments: d.sphere))
        }
        return shapes
    }

    /// Per star its mast, then its cap: a five-pointed star, a plain cube or a ball.
    static func starShapes(_ level: Level, _ d: Detail, _ truth: MoireSceneTruth) -> [MoireShape] {
        let top: Double = plane(level.periods.count - 1)
        let z: Double = top + 0.28
        var shapes: [MoireShape] = []
        for p in truth.stars {
            let at: Vec3 = place(level, p, z: z)
            shapes.append(capsule("mast", Vec3(at.x, at.y, 0.10), Vec3(at.x, at.y, top + 0.12), radius: 0.035,
                                  segments: d.capsule))
            switch starClass(level, p) {
            case "t":
                let outline: [Vec2] = polygon([0.26, 0.11], count: 10, start: Double.pi / 2, x: at.x, y: at.y)
                shapes.append(prism("cap-star", outline, bottom: z - 0.13, top: z + 0.13, x: at.x, y: at.y))
            case "f":
                shapes.append(box("cap-cube", x: at.x, y: at.y, hx: 0.13, hy: 0.13, bottom: z - 0.13, top: z + 0.13))
            default:
                shapes.append(ball("cap-ball", at: at, radius: 0.13, segments: d.sphere))
            }
        }
        return shapes
    }

    /// One pip per allowed stray, high when used, then the diamond when the allowance is exceeded.
    static func tallyShapes(_ level: Level, _ truth: MoireSceneTruth) -> [MoireShape] {
        let y: Double = Double(level.height - 1) / 2 + 0.75
        let left: Double = -Double(level.allowance) / 2 * 0.30
        var shapes: [MoireShape] = []
        for i in 0..<level.allowance {
            shapes.append(box("pip", x: left + 0.30 * Double(i), y: y, hx: 0.07, hy: 0.07, bottom: 0,
                              top: i < truth.strays.count ? 0.16 : 0.05))
        }
        if truth.strays.count > level.allowance {
            shapes.append(glyph("diamond", 3, radius: 0.12, bottom: 0, top: 0.16, x: -left, y: y))
        }
        return shapes
    }

    /// Four rods, a round hoop or a four-cornered hoop; none for too many strays.
    static func verdictShapes(_ level: Level, _ d: Detail, _ truth: MoireSceneTruth) -> [MoireShape] {
        let words: [Substring] = truth.physical.split(whereSeparator: { $0 == ":" || $0 == "." })
        if words[0] == "solved" {
            return rails("rod", hx: Double(level.width + 1) / 2 - 0.05, hy: Double(level.height + 1) / 2 - 0.05,
                         z: 0.05, radius: 0.05, segments: d.capsule)
        }
        guard words.count == 3, let x = Int(words[1]), let y = Int(words[2]) else { return [] }
        let at: Vec3 = place(level, MoirePoint(x: x, y: y), z: 0)
        let top: Double = plane(level.periods.count - 1)
        if words[0] == "missing" {
            return [band("hoop", at: at, inner: 0.34, outer: 0.42, bottom: top + 0.20, top: top + 0.28,
                         segments: d.ring)]
        }
        return [band("hoop-4", at: at, inner: 0.42, outer: 0.52, bottom: top + 0.20, top: top + 0.28, segments: 4)]
    }

    /// The sum of the shapes' counts.
    static func count(_ shapes: [MoireShape]) -> MoireCount {
        var total: MoireCount = MoireCount(v: 0, t: 0)
        for shape in shapes { total = total + shape.count }
        return total
    }

    // MARK: Compiled meshes

    /// The shapes of a compiled part: its vertices cut in merge order by the shapes' vertex counts; nil when their
    /// numbers differ. O(shapes).
    static func cut(_ mesh: Mesh, _ shapes: [MoireShape]) -> [MoirePiece]? {
        guard mesh.positions.count == count(shapes).v else { return nil }
        var pieces: [MoirePiece] = []
        var start: Int = 0
        for shape in shapes {
            pieces.append(MoirePiece(shape: shape, points: mesh.positions[start..<(start + shape.count.v)]))
            start += shape.count.v
        }
        return pieces
    }

    /// The first problem of `mesh` validated with closure required, or nil. A valid closed report has no boundary and
    /// no non-manifold edge.
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid { return report.description }
        if !report.summary.isClosed || report.summary.boundaryEdges != 0 { return "not closed" }
        return mesh.triangleCount == 0 ? "no triangle" : nil
    }

    /// The colour role of a part kind (one per kind).
    static func role(_ kind: MoirePartKind) -> MoireColorRole {
        switch kind {
        case .board: return .board
        case .frame: return .frame
        case .marks: return .marks
        case .field: return .field
        case .grating: return .grating
        case .dial: return .dial
        case .stars: return .stars
        case .tally: return .tally
        case .verdict: return .verdict
        }
    }
}

/// The meshes one job has already checked: a part with equal records must bring an equal mesh and is then not checked
/// again. One job holds one level, so the level is not in the key. Dropped with the job.
struct MoireCheckedParts {
    /// Per "<row> <kind> <index> <records>" the mesh and its first closure problem.
    private var seen: [String: (mesh: Mesh, problem: String?)] = [:]

    /// The closure problem of `part` on detail `row`, and whether it was already checked.
    mutating func check(_ part: MoireScenePart, row: Int) -> (problem: String?, known: Bool) {
        let key: String = "\(row) \(part.kind.rawValue) \(part.index) \(part.records)"
        if let entry = seen[key] {
            if entry.mesh == part.mesh { return (entry.problem, true) }
            return ("equal records with another mesh", false)
        }
        let problem: String? = MoireSceneModel.closureProblem(part.mesh)
        seen[key] = (part.mesh, problem)
        return (problem, false)
    }
}

// MARK: - Named scenes

extension MoireObservatorySceneFixtures {
    /// The fifteen named scenes of tasks.md §Fixtures; the numbers are the model's (`probe.txt`, `out.txt`). The
    /// first six are the five stills and the largest scene.
    static let known: [MoireKnownScene] = [
        MoireKnownScene(id: "mo-001", label: "target", line: "4/1,0/0", parts: 10,
                        vertices: [5_772, 5_132, 3_664, 3_332], triangles: [5_968, 5_432, 3_136, 2_848],
                        judgement: "solved:0", digest: "72fb71d6679d3620"),
        MoireKnownScene(id: "mo-021", label: "target", line: "0/0,0/0,4/2", parts: 12,
                        vertices: [7_849, 6_901, 4_857, 4_365], triangles: [8_172, 7_376, 4_188, 3_760],
                        judgement: "solved:0", digest: "d1b6a10d027a844e"),
        MoireKnownScene(id: "mo-041", label: "target", line: "0/1,3/3,0/2", parts: 12,
                        vertices: [9_675, 8_579, 6_199, 5_603], triangles: [10_068, 9_052, 5_276, 4_700],
                        judgement: "solved:0", digest: "ab764929e20eb313"),
        MoireKnownScene(id: "mo-061", label: "target", line: "0/0,0/0,2/2", parts: 13,
                        vertices: [11_070, 9_990, 7_052, 6_476], triangles: [12_040, 10_992, 6_184, 5_600],
                        judgement: "solved:3", digest: "a54add1d9338bc49"),
        MoireKnownScene(id: "mo-081", label: "target", line: "6/1,4/2,4/2,7/3", parts: 14,
                        vertices: [14_925, 13_497, 9_531, 8_763], triangles: [15_924, 14_632, 8_148, 7_424],
                        judgement: "solved:0", digest: "feab799d81537858"),
        MoireKnownScene(id: "mo-082", label: "target", line: "0/0,0/0,0/0,3/0", parts: 15,
                        vertices: [17_943, 16_315, 11_215, 10_323], triangles: [20_352, 18_708, 10_240, 9_300],
                        judgement: "solved:4", digest: "bfcd4f4cb4078e64"),
        MoireKnownScene(id: "mo-005", label: "start", line: "3/0,6/2", parts: 9,
                        vertices: [4_493, 3_853, 2_821, 2_489], triangles: [4_360, 3_824, 2_304, 2_016],
                        judgement: "missing:2.0", digest: "4806195c10278dda"),
        MoireKnownScene(id: "mo-061", label: "forbidden", line: "0/0,0/0,6/2", parts: 13,
                        vertices: [10_798, 9_762, 6_948, 6_400], triangles: [11_532, 10_568, 5_988, 5_456],
                        judgement: "forbidden:3.1", digest: "1629e9580938eb53"),
        MoireKnownScene(id: "mo-019", label: "strays", line: "2/1,0/0", parts: 10,
                        vertices: [5_059, 4_375, 3_181, 2_821], triangles: [5_116, 4_496, 2_668, 2_328],
                        judgement: "strays:1", digest: "ddc9dd1a57f254d7"),
        MoireKnownScene(id: "r03-g22-fx-small", label: "start", line: "2/1,7/0,5/3", parts: 13,
                        vertices: [9_614, 8_434, 6_040, 5_384], triangles: [10_396, 9_160, 5_312, 4_596],
                        judgement: "missing:5.2", digest: "6e6148b9d76816de"),
        MoireKnownScene(id: "r03-g22-fx-small", label: "solution", line: "2/1,0/1,2/1", parts: 13,
                        vertices: [9_307, 8_171, 5_863, 5_235], triangles: [9_976, 8_824, 5_120, 4_456],
                        judgement: "solved:2", digest: "3ac3ff27495314da"),
        MoireKnownScene(id: "r03-g22-cx-parity", label: "start", line: "2/1,3/1", parts: 11,
                        vertices: [5_255, 4_387, 3_175, 2_675], triangles: [5_920, 4_892, 2_984, 2_372],
                        judgement: "impossible", digest: "ae67de4430fd5044"),
        MoireKnownScene(id: "r03-g22-wide", label: "start", line: "6/0,3/1,7/0,4/0", parts: 15,
                        vertices: [18_295, 16_927, 11_535, 10_815], triangles: [20_564, 19_324, 10_276, 9_596],
                        judgement: "missing:3.1", digest: "e3a97b8560bfeb0b"),
        MoireKnownScene(id: "r03-g22-empty", label: "start", line: "0/3,0/0", parts: 9,
                        vertices: [3_578, 2_914, 2_130, 1_786], triangles: [3_368, 2_816, 1_744, 1_448],
                        judgement: "missing:0.0", digest: "3621b325c8a03231"),
        MoireKnownScene(id: "r03-g22-full", label: "start", line: "0/0,0/0,0/0,0/0", parts: 15,
                        vertices: [34_026, 29_722, 18_602, 15_994], triangles: [48_792, 41_768, 22_040, 17_768],
                        judgement: "missing:1.0", digest: "6a9630af3c25f10b"),
    ]

    /// The level "mo-NNN" or fixed level of `id`, or nil when the catalog does not load.
    static func level(_ id: String) -> Level? {
        for entry in entries where entry.level.id == id { return entry.level }
        for level in (try? all()) ?? [] where level.id == id { return level }
        return nil
    }

    /// The named scenes' rows, tiers 0 … 3, in the order of ``known``.
    static let knownRows: [[MoireSweepRow]] = buildKnownRows()

    /// One job per named scene.
    static func buildKnownRows() -> [[MoireSweepRow]] {
        var levels: [Level?] = []
        for scene in known { levels.append(level(scene.id)) }
        let work: [Level?] = levels
        let box: MoireIndexBox<[MoireSweepRow]> = MoireIndexBox(count: known.count)
        DispatchQueue.concurrentPerform(iterations: known.count) { (index: Int) in
            guard let level = work[index] else { return }
            let setting: MoireSetting = setting(known[index].line)
            let truth: MoireSceneTruth = MoireSceneModel.truth(level, setting)
            var checked: MoireCheckedParts = MoireCheckedParts()
            var rows: [MoireSweepRow] = []
            for tier in 0...3 {
                rows.append(row(level, setting, label: known[index].label, tier: tier, truth, &checked).row)
            }
            box.set(index, rows)
        }
        return box.all()
    }
}

// MARK: - The shared statics

extension MoireObservatorySceneFixtures {
    /// The catalog indices of the five still levels mo-001, mo-021, mo-041, mo-061 and mo-081.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<MoireObservatoryCurriculum, MoireObservatoryCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<MoireObservatoryCurriculum, MoireObservatoryCurriculumError> {
        do throws(MoireObservatoryCurriculumError) {
            return .success(try MoireObservatoryCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 entries, or none when the catalog does not load (every count check then fails).
    static var entries: [MoireObservatoryCurriculumEntry] {
        switch loaded {
        case .success(let curriculum): return curriculum.entries
        case .failure: return []
        }
    }

    /// The settings an edit list passes from `start`, the start first; stops at the first refused edit.
    static func walk(_ level: Level, from start: MoireSetting, _ edits: [MoireDialEdit]) -> [MoireSetting] {
        var settings: [MoireSetting] = [start]
        var current: MoireSetting = start
        for edit in edits {
            guard let next = MoireObservatorySky.applied(level, current, edit) else { break }
            settings.append(next)
            current = next
        }
        return settings
    }

    /// Per catalog entry its start and the setting after each stored edit: 491 settings, 391 edits.
    static let witnesses: [[MoireSetting]] = buildWitnesses()

    /// Walks every entry's stored edits.
    static func buildWitnesses() -> [[MoireSetting]] {
        var result: [[MoireSetting]] = []
        for entry in entries { result.append(walk(entry.level, from: entry.level.startSetting, entry.moves)) }
        return result
    }

    /// The 800 scenes: catalog order, start then target, tiers 0 … 3; every shape of every part checked.
    static let sweep: [MoireSweepRow] = buildSweep()

    /// One job per level.
    static func buildSweep() -> [MoireSweepRow] {
        let all: [MoireObservatoryCurriculumEntry] = entries
        let box: MoireIndexBox<[MoireSweepRow]> = MoireIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: Level = all[index].level
            var checked: MoireCheckedParts = MoireCheckedParts()
            var rows: [MoireSweepRow] = []
            for which in 0..<2 {
                let setting: MoireSetting = which == 0 ? level.startSetting : all[index].target
                let truth: MoireSceneTruth = MoireSceneModel.truth(level, setting)
                for tier in 0...3 {
                    rows.append(row(level, setting, label: which == 0 ? "start" : "target", tier: tier, truth,
                                    &checked).row)
                }
            }
            box.set(index, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// The 100 witnesses at tier 3, catalog order: 491 scenes and 391 edits.
    static let witnessSweep: [MoireWitnessWalk] = buildWitnessSweep()

    /// One job per level.
    static func buildWitnessSweep() -> [MoireWitnessWalk] {
        let all: [MoireObservatoryCurriculumEntry] = entries
        let walks: [[MoireSetting]] = witnesses
        let box: MoireIndexBox<MoireWitnessWalk> = MoireIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: Level = all[index].level
            var checked: MoireCheckedParts = MoireCheckedParts()
            var rows: [MoireSweepRow] = []
            var steps: [MoireStepRow] = []
            var before: MoireSceneSnapshot?
            for (step, setting) in walks[index].enumerated() {
                let truth: MoireSceneTruth = MoireSceneModel.truth(level, setting)
                let made: (row: MoireSweepRow, scene: MoireSceneSnapshot?) = row(
                    level, setting, label: "step \(step)", tier: 3, truth, &checked)
                rows.append(made.row)
                if step > 0, let a = before, let b = made.scene {
                    steps.append(stepRow(a, b, step: step, layer: all[index].moves[step - 1].layer, id: level.id))
                }
                before = made.scene
            }
            box.set(index, MoireWitnessWalk(id: level.id, rows: rows, steps: steps))
        }
        return box.all()
    }

    /// Compares two scenes of one level part by part.
    static func stepRow(_ a: MoireSceneSnapshot, _ b: MoireSceneSnapshot, step: Int, layer: Int,
                        id: String) -> MoireStepRow {
        var changed: [String] = []
        var unexplained: [String] = []
        for kind in MoirePartKind.allCases {
            for index in 0..<Level.maxLayers {
                let x: MoireScenePart? = part(a, kind, index)
                let y: MoireScenePart? = part(b, kind, index)
                if x == nil && y == nil { continue }
                let name: String = "\(kind.rawValue) \(index)"
                if x?.records != y?.records {
                    changed.append(name)
                } else if x != y {
                    changed.append(name)
                    unexplained.append(name)
                }
            }
        }
        return MoireStepRow(id: id, step: step, layer: layer, changed: changed, unexplained: unexplained)
    }

    /// The cache walk of the 100 witnesses, catalog order, tier 3.
    static let cacheWalk: [MoireCacheWalk] = buildCacheWalk()

    /// One cache and one job per level.
    static func buildCacheWalk() -> [MoireCacheWalk] {
        let all: [MoireObservatoryCurriculumEntry] = entries
        let walks: [[MoireSetting]] = witnesses
        let box: MoireIndexBox<MoireCacheWalk> = MoireIndexBox(count: all.count)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let level: Level = all[index].level
            let cache: MoireSceneCache = MoireSceneCache(level: level)
            var errors: [String] = []
            for setting in walks[index] {
                do {
                    _ = try cache.snapshot(setting, tier: 3)
                } catch {
                    errors.append("\(level.id) \(setting.line): \(error)")
                }
            }
            box.set(index, MoireCacheWalk(id: level.id, keys: cache.partBuilds,
                                          modelKeys: MoireSceneModel.cacheKeys(level, walks[index]).count,
                                          levelBuilds: cache.levelBuilds, errors: errors))
        }
        return box.all()
    }

    /// The 363 combinations: layers 2 … 4, then width, then height 2 … 12.
    static let dialGaps: [MoireDialGap] = buildDialGaps()

    /// One job per combination.
    static func buildDialGaps() -> [MoireDialGap] {
        let box: MoireIndexBox<MoireDialGap> = MoireIndexBox(count: 363)
        DispatchQueue.concurrentPerform(iterations: 363) { (index: Int) in
            box.set(index, dialGap(width: 2 + (index / 11) % 11, height: 2 + index % 11, layers: 2 + index / 121))
        }
        return box.all()
    }

    /// Compiles a sky without a star at tier 3 and projects its dial centres with the first view for 390 × 844. The
    /// layers light the columns 0 and 6 or 3 and 9 only, so the scene is small; the layout does not depend on it.
    static func dialGap(width: Int, height: Int, layers: Int) -> MoireDialGap {
        var offsets: [Int] = [Int](repeating: 0, count: layers)
        offsets[1] = 3
        var least: Double = -1
        var onScreen: Bool = true
        do {
            let level: Level = try Level(
                id: "r03-g22-size", width: width, height: height, periods: [Int](repeating: 6, count: layers),
                rotations: [Int](repeating: 0, count: layers), offsets: offsets, locked: [], targetX: [1],
                targetY: [0], allowance: 0, budget: 1)
            let scene: MoireSceneSnapshot = try MoireObservatorySceneCompiler.compile(
                level, setting: level.startSetting, tier: 3)
            let aspect: Double = 390.0 / 844.0
            let camera: OrbitCamera = SphereFraming.authoredCamera(centre: scene.boundsCentre,
                                                                   radius: scene.boundsRadius, aspect: aspect)
            var spots: [Vec2] = []
            for dial in scene.dials {
                let p: Vec3 = camera.project(dial.centre, aspect: aspect)
                if abs(p.x) >= 1 || abs(p.y) >= 1 { onScreen = false }
                spots.append(Vec2(p.x * 195, p.y * 422))
            }
            least = Double.infinity
            for i in 0..<spots.count {
                for j in 0..<i { least = min(least, spots[i].distance(to: spots[j])) }
            }
            if spots.count != 2 * layers { least = -1 }
        } catch {
            onScreen = false
        }
        return MoireDialGap(width: width, height: height, layers: layers, least: least, onScreen: onScreen)
    }

    /// The part (kind, index) of a snapshot, or nil.
    static func part(_ scene: MoireSceneSnapshot, _ kind: MoirePartKind, _ index: Int) -> MoireScenePart? {
        for part in scene.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    // MARK: One row

    /// Compiles one scene and compares it with ``MoireSceneModel``: keys, roles, counts, records, kernel, lines, dials
    /// and bounds always; closure and the place of every vertex once per distinct part of the job.
    static func row(_ level: Level, _ setting: MoireSetting, label: String, tier: Int, _ truth: MoireSceneTruth,
                    _ checked: inout MoireCheckedParts) -> (row: MoireSweepRow, scene: MoireSceneSnapshot?) {
        var row: MoireSweepRow = MoireSweepRow(id: level.id, label: label, line: setting.line, tier: tier)
        let scene: MoireSceneSnapshot
        do {
            scene = try MoireObservatorySceneCompiler.compile(level, setting: setting, tier: tier)
        } catch {
            row.failure = "\(error)"
            return (row, nil)
        }
        let detail: Int = scene.detailTier
        row.detailRow = detail
        row.recordsText = scene.recordsText
        row.recordsDigest = scene.recordsDigest
        row.readout = scene.readout
        row.judgement = scene.judgement
        row.verdict = scene.verdict
        row.vertexCount = scene.vertexCount
        row.drawCalls = scene.drawCalls
        row.boundsCentre = scene.boundsCentre
        row.boundsRadius = scene.boundsRadius
        let keys: [MoirePartKey] = MoireSceneModel.keys(level, truth)
        for (position, part) in scene.parts.enumerated() {
            row.kinds.append(part.kind)
            row.indices.append(part.index)
            row.vertices.append(part.mesh.positions.count)
            row.triangles.append(part.mesh.triangleCount)
            row.records.append(part.records)
            let check: (problem: String?, known: Bool) = checked.check(part, row: detail)
            row.closure.append(check.problem)
            let key: MoirePartKey = MoirePartKey(kind: part.kind, index: part.index)
            guard position < keys.count, keys[position] == key, (0...3).contains(detail) else {
                row.mismatches.append("keys: \(level.id) part \(position) is \(part.kind.rawValue) \(part.index)")
                continue
            }
            row.mismatches += partMismatches(level, setting, part, key, detail: detail, truth, places: !check.known)
        }
        if scene.parts.count != keys.count {
            row.mismatches.append("keys: \(level.id) \(scene.parts.count) parts of \(keys.count)")
        }
        row.mismatches += snapshotMismatches(level, setting, scene, tier: tier, truth)
        return (row, scene)
    }

    /// The differences of one part from the model.
    static func partMismatches(_ level: Level, _ setting: MoireSetting, _ part: MoireScenePart, _ key: MoirePartKey,
                               detail: Int, _ truth: MoireSceneTruth, places: Bool) -> [String] {
        let name: String = "\(level.id) \(setting.line) row \(detail) \(part.kind.rawValue) \(part.index)"
        var lines: [String] = []
        let records: String = MoireSceneModel.records(level, setting, key, truth)
        if part.records != records { lines.append("records: \(name) \(part.records), expected \(records)") }
        if part.role != MoireSceneModel.role(part.kind) { lines.append("keys: \(name) role") }
        let shapes: [MoireShape] = MoireSceneModel.shapes(level, setting, key, row: detail, truth)
        let count: MoireCount = MoireSceneModel.count(shapes)
        guard part.mesh.triangleCount == count.t, let pieces = MoireSceneModel.cut(part.mesh, shapes) else {
            lines.append("counts: \(name) \(part.mesh.positions.count) / \(part.mesh.triangleCount), "
                + "expected \(count.v) / \(count.t)")
            return lines
        }
        guard places else { return lines }
        for (index, piece) in pieces.enumerated() {
            if let problem = piece.problem { lines.append("\(part.kind.rawValue): \(name) shape \(index) \(problem)") }
        }
        return lines
    }

    /// The differences of the snapshot's own fields from the kernel and the model.
    static func snapshotMismatches(_ level: Level, _ setting: MoireSetting, _ scene: MoireSceneSnapshot, tier: Int,
                                   _ truth: MoireSceneTruth) -> [String] {
        let name: String = "\(level.id) \(setting.line) tier \(tier)"
        var lines: [String] = []
        if scene.fingerprint != level.fingerprint { lines.append("records: \(name) fingerprint") }
        if scene.setting != setting || scene.tier != tier { lines.append("records: \(name) input") }
        let text: String = MoireSceneModel.recordsText(level, setting, truth)
        if scene.recordsText != text { lines.append("records: \(name) text") }
        if scene.recordsDigest != MoireSceneModel.sha(text) { lines.append("records: \(name) digest") }
        if scene.readout != truth.readout { lines.append("records: \(name) readout") }
        if scene.judgement != truth.judgement { lines.append("records: \(name) judgement \(scene.judgement)") }
        let verdict: String? = truth.physical.hasPrefix("strays") ? nil : truth.physical
        if scene.verdict != verdict { lines.append("records: \(name) verdict") }
        let kernel: MoireReadout = MoireObservatorySky.readout(level, setting)
        if kernel.lit != truth.lit || kernel.stars != truth.stars || kernel.strays != truth.strays {
            lines.append("records: \(name) the kernel lights other points")
        }
        if MoireObservatorySky.readoutHash(level, setting) != scene.readout
            || MoireObservatorySky.judge(level, setting).canonicalText != scene.judgement
            || MoireObservatorySky.physicalJudge(level, setting).canonicalText != truth.physical {
            lines.append("records: \(name) the kernel judges otherwise")
        }
        lines += valueMismatches(level, scene, name, truth)
        var total: Int = 0
        for part in scene.parts { total += part.mesh.positions.count }
        if scene.vertexCount != total || scene.drawCalls != scene.parts.count { lines.append("counts: \(name) totals") }
        let bounds: (centre: Vec3, radius: Double) = MoireSceneModel.bounds(level)
        let centred: Bool = (scene.boundsCentre - bounds.centre).length <= 1e-9
        if !centred || abs(scene.boundsRadius - bounds.radius) > 1e-9 {
            lines.append("bounds: \(name) \(scene.boundsCentre) \(scene.boundsRadius), expected \(bounds)")
        }
        return lines
    }

    /// The differences of `gratings` and `dials` from the model.
    static func valueMismatches(_ level: Level, _ scene: MoireSceneSnapshot, _ name: String,
                                _ truth: MoireSceneTruth) -> [String] {
        let n: Int = level.periods.count
        guard scene.gratings.count == n, scene.dials.count == 2 * n else { return ["records: \(name) value counts"] }
        var lines: [String] = []
        for k in 0..<n {
            var same: Bool = scene.gratings[k].count == truth.lines[k].count
            for (line, expected) in zip(scene.gratings[k], truth.lines[k])
            where line.first != expected.first || line.last != expected.last || line.count != expected.count {
                same = false
            }
            if !same { lines.append("records: \(name) gratings \(k)") }
            for (position, kind) in [MoireDial.rotation, .offset].enumerated() {
                let dial: MoireDialPlace = scene.dials[2 * k + position]
                let centre: Vec3 = MoireSceneModel.dialCentre(level, k, offset: kind == .offset)
                let placed: Bool = (dial.centre - centre).length <= 1e-9
                    && abs(dial.radius - 0.40 * MoireSceneModel.pitch(level)) <= 1e-9
                if dial.layer != k || dial.dial != kind || !placed {
                    lines.append("records: \(name) dial \(k) \(kind)")
                }
            }
        }
        return lines
    }
}
