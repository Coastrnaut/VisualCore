// HarmonicHelixSceneCompiler — feature R03-G01-04 T-R03G0104-005, 007, 009, 011 (agent A) (FR-R03G0104-001 … 010,
// 012; SC-R03G0104-001 … 005, 007; clarifications 1 and 2; research D1 … D4; contract
// specs/r03-g01-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene compiler of Harmonic Helix
// and its per-level cache.
//
// Validation order: tier (0 … 3, `.tier`), spin tick (≥ 0, `.tick`), then the dial setting (one step per dial, each
// in 0 … steps − 1, `.steps`); the first bad value throws.
//
// Parts (research D1), each one closed world-space mesh (1 world unit = 1,024 grid units, an exact power-of-two
// division) drawn with the identity model matrix:
// - spiral s: `CurveSamples` of the world samples of `HarmonicHelixField.samples` (open), then `CurveMeshes.tube`
//   with radius 0.12, the row's tube sides and caps; samples that merge to fewer than 2 points give a sphere of radius
//   0.12 at that point, flagged `degenerate`;
// - ring i: `MeshShapes.tube` along a closed circle of `ringSegments` points with major radius R = radius ÷ 1,024 in
//   the plane z = centre.z, minor radius max(0.06 R, 0.02), or 0.5 R when that is not below R;
// - volume v: a capsule revolved by `MeshShapes.revolution` around +y from a pole-to-pole profile (bottom pole, a
//   quarter arc of `capsuleSegments` steps, the side, a quarter arc, the top pole), then turned so +y maps onto the
//   a → b axis (normals turned too) and moved to the midpoint; an axis shorter than 1 grid unit gives a sphere;
// - marker s: a sphere of radius 0.3 on spiral s's first world sample.
// Spheres are revolutions of a semicircle of 2 × `capsuleSegments` steps; every revolution uses 2 × `capsuleSegments`
// steps around its axis. Each mesh is validated with closure required (`.mesh(part:reason:)` on a problem).
//
// Budget (research D2): `BatchPlanner.plan` with one opaque identity-model `DrawItem` per part (the plan of opaque
// items does not depend on the view, so the identity view is used) against the requested tier's "Wave mathematics"
// budget; while the plan exceeds it, the next detail row is used; past row 3 the scene is refused with
// `.budget(tier:vertices:)`. Digest (research D3): `StableHash.sha256Hex` of "hh-scene 1\n<tier> <detailTier>\n" and
// one line "<kind> <index> <mesh digest>\n" per part. Cache (research D4): ring and volume parts once per detail row;
// a spiral's tube and marker once per (that spiral's dial steps, tick, detail row), the latest kept per spiral and
// row. `compile` runs a fresh cache, so a cache snapshot equals `compile` by construction.
import Foundation
import HarmonicHelixCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Harmonic Helix (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum HarmonicHelixSceneCompiler {
    /// Grid units per world unit: 1,024 (the level's grid). Cost: O(1).
    public static let gridPerWorld: Double = 1_024
    /// The radius of every spiral tube (and of a degenerate spiral's sphere), world units: 0.12. Cost: O(1).
    public static let spiralRadius: Double = 0.12
    /// The radius of every start marker sphere, world units: 0.3. Cost: O(1).
    public static let markerRadius: Double = 0.3

    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .waveMathematics
    /// The minor radius of a ring as a fraction of its major radius.
    static let ringTubeFraction: Double = 0.06
    /// The smallest ring minor radius, world units.
    static let ringTubeMinimum: Double = 0.02

    /// The scene of `level` at dial `steps`, spin tick `spinTick` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3, `spinTick` ≥ 0, one step per dial each in 0 … steps − 1 (validated in that order).
    /// Deterministic. Cost: O(spirals · samples · tube sides + rings · ring segments · ring sides + (volumes +
    /// spirals) · capsule segments²) per detail row tried (at most 4), plus one validation pass per mesh.
    /// - Throws: `.tier`, `.tick` or `.steps` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: HarmonicHelixLevel, steps: [Int], spinTick: Int,
                               tier: Int) throws(HarmonicHelixSceneError) -> HelixSceneSnapshot {
        var cache: HelixSceneCache = HelixSceneCache(level: level)
        return try cache.snapshot(steps: steps, spinTick: spinTick, tier: tier)
    }

    /// The scene as `compile(_:steps:spinTick:tier:)`, planned against an explicit `budget` instead of the tier's
    /// own (the fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: HarmonicHelixLevel, steps: [Int], spinTick: Int, tier: Int,
                        budget: FamilyBudget) throws(HarmonicHelixSceneError) -> HelixSceneSnapshot {
        var cache: HelixSceneCache = HelixSceneCache(level: level)
        return try cache.snapshot(steps: steps, spinTick: spinTick, tier: tier, budget: budget)
    }

    // MARK: Validation

    /// Checks the inputs in the order tier, tick, steps. Cost: O(dials). Deterministic.
    /// - Throws: the first refused input.
    static func validate(_ level: HarmonicHelixLevel, steps: [Int], spinTick: Int,
                         tier: Int) throws(HarmonicHelixSceneError) {
        guard tier >= 0, tier < HelixDetail.table.count else { throw .tier(tier) }
        guard spinTick >= 0 else { throw .tick(spinTick) }
        guard steps.count == level.dials.count else {
            throw .steps("steps has \(steps.count) values but the level has \(level.dials.count) dials")
        }
        for index in 0..<steps.count where steps[index] < 0 || steps[index] >= level.dials[index].steps {
            throw .steps("step \(index) is \(steps[index]), outside 0 … \(level.dials[index].steps - 1)")
        }
    }

    // MARK: Parts

    /// The world point of a grid point (exact: division by a power of two). Cost: O(1).
    static func world(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x) / gridPerWorld, Double(point.y) / gridPerWorld, Double(point.z) / gridPerWorld)
    }

    /// The world samples of spiral `spiral` at `steps` and `spinTick` (inputs already validated).
    ///
    /// Cost: O(samples · harmonics). Deterministic.
    static func worldSamples(_ level: HarmonicHelixLevel, spiral: Int, steps: [Int], spinTick: Int) -> [Vec3] {
        let grid: [GridPoint] = HarmonicHelixField.samples(level, spiral: spiral, steps: steps, spinTick: spinTick)
        return grid.map { (point: GridPoint) -> Vec3 in world(point) }
    }

    /// The part of spiral `index` along world `points`: a capped tube of radius 0.12, or, when the points merge to
    /// fewer than 2 distinct positions, a sphere of radius 0.12 at the first point with `degenerate` set.
    ///
    /// Range: `points` non-empty and finite. Cost: O(points · tube sides). Deterministic.
    /// - Throws: `.mesh(part: "spiral <index>", …)` when the mesh cannot be built or does not validate closed.
    static func spiralPart(index: Int, points: [Vec3],
                           detail: HelixDetail) throws(HarmonicHelixSceneError) -> HelixScenePart {
        let name: String = "\(HelixPartKind.spiral.rawValue) \(index)"
        guard let first = points.first else { throw .mesh(part: name, reason: "the spiral has no samples") }
        let samples: CurveSamples
        do throws(MeshError) {
            samples = try CurveSamples(positions: points, closed: false)
        } catch {
            if case .invalidInput = error, points.allSatisfy(\.isFinite) {
                let sphere: Mesh = try built(name) { () throws(MeshError) -> Mesh in
                    try sphereMesh(centre: first, radius: spiralRadius, detail: detail)
                }
                return HelixScenePart(kind: .spiral, index: index, role: .spiral(index), mesh: sphere,
                                      degenerate: true)
            }
            throw .mesh(part: name, reason: describe(error))
        }
        let tube: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            // The texture v runs 0 … 1 along the whole spiral (repeat = its length), as the shared validation requires.
            try Mesh.tube(samples: samples, radius: spiralRadius, sides: detail.tubeSides, caps: true,
                          repeatLength: samples.length)
        }
        return HelixScenePart(kind: .spiral, index: index, role: .spiral(index), mesh: tube, degenerate: false)
    }

    /// The start marker of spiral `index`: a sphere of radius 0.3 centred on `point`.
    ///
    /// Cost: O(capsule segments²). Deterministic. - Throws: `.mesh(part: "marker <index>", …)`.
    static func markerPart(index: Int, at point: Vec3,
                           detail: HelixDetail) throws(HarmonicHelixSceneError) -> HelixScenePart {
        let name: String = "\(HelixPartKind.marker.rawValue) \(index)"
        let sphere: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try sphereMesh(centre: point, radius: markerRadius, detail: detail)
        }
        return HelixScenePart(kind: .marker, index: index, role: .marker, mesh: sphere, degenerate: false)
    }

    /// The torus of ring `index`: a closed tube along a circle of `ringSegments` points in the plane z = centre.z.
    ///
    /// Cost: O(ring segments · ring sides). Deterministic. - Throws: `.mesh(part: "ring <index>", …)`.
    static func ringPart(index: Int, ring: HelixRing,
                         detail: HelixDetail) throws(HarmonicHelixSceneError) -> HelixScenePart {
        let name: String = "\(HelixPartKind.ring.rawValue) \(index)"
        let centre: Vec3 = world(ring.centre)
        let major: Double = Double(ring.radius) / gridPerWorld
        var minor: Double = max(ringTubeFraction * major, ringTubeMinimum)
        if minor >= major { minor = 0.5 * major }
        let count: Int = detail.ringSegments
        var path: [Vec3] = []
        path.reserveCapacity(count)
        for k in 0..<count {
            let angle: Double = 2 * Double.pi * Double(k) / Double(count)
            path.append(Vec3(centre.x + major * cos(angle), centre.y + major * sin(angle), centre.z))
        }
        let tube: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.tube(path: path, radius: minor, sides: detail.ringSides, caps: false, closed: true)
        }
        return HelixScenePart(kind: .ring, index: index, role: .ring, mesh: tube, degenerate: false)
    }

    /// The capsule of volume `index` between its end points with its radius; a sphere at the midpoint when the axis
    /// is shorter than 1 grid unit.
    ///
    /// Cost: O(capsule segments²). Deterministic. - Throws: `.mesh(part: "volume <index>", …)`.
    static func volumePart(index: Int, volume: HelixVolume,
                           detail: HelixDetail) throws(HarmonicHelixSceneError) -> HelixScenePart {
        let name: String = "\(HelixPartKind.volume.rawValue) \(index)"
        let a: Vec3 = world(volume.a)
        let b: Vec3 = world(volume.b)
        let radius: Double = Double(volume.radius) / gridPerWorld
        let midpoint: Vec3 = (a + b) * 0.5
        let axis: Vec3 = b - a
        let length: Double = axis.length
        let mesh: Mesh
        if length * gridPerWorld < 1 {
            mesh = try built(name) { () throws(MeshError) -> Mesh in
                try sphereMesh(centre: midpoint, radius: radius, detail: detail)
            }
        } else {
            mesh = try built(name) { () throws(MeshError) -> Mesh in
                try capsuleMesh(midpoint: midpoint, direction: axis / length, length: length, radius: radius,
                                detail: detail)
            }
        }
        return HelixScenePart(kind: .volume, index: index, role: .volume, mesh: mesh, degenerate: false)
    }

    // MARK: Meshes

    /// Builds a mesh with `make` and validates it closed.
    ///
    /// Cost: the build plus one validation pass. Deterministic.
    /// - Throws: `.mesh(part: name, reason:)` with the build error or the report's first line.
    static func built(_ name: String,
                      _ make: () throws(MeshError) -> Mesh) throws(HarmonicHelixSceneError) -> Mesh {
        let mesh: Mesh
        do throws(MeshError) {
            mesh = try make()
        } catch {
            throw .mesh(part: name, reason: describe(error))
        }
        let report: MeshReport = mesh.validate(requireClosed: true)
        guard report.isValid else {
            let line: String = report.description.split(separator: "\n").first.map(String.init) ?? "invalid mesh"
            throw .mesh(part: name, reason: line)
        }
        return mesh
    }

    /// A sphere of `radius` at `centre`: a revolved semicircle of 2 × `capsuleSegments` steps, 2 × `capsuleSegments`
    /// steps around, moved to `centre`. Cost: O(capsule segments²). Deterministic.
    /// - Throws: the revolution's `MeshError`.
    static func sphereMesh(centre: Vec3, radius: Double, detail: HelixDetail) throws(MeshError) -> Mesh {
        let steps: Int = 2 * detail.capsuleSegments
        var profile: [Vec2] = [Vec2(0, -radius)]
        for i in 1..<steps {
            let angle: Double = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
            profile.append(Vec2(radius * cos(angle), radius * sin(angle)))
        }
        profile.append(Vec2(0, radius))
        var mesh: Mesh = try Mesh.revolution(profile: profile, segments: 2 * detail.capsuleSegments)
        for i in 0..<mesh.positions.count { mesh.positions[i] = mesh.positions[i] + centre }
        return mesh
    }

    /// A capsule of `radius` whose axis of `length` runs along unit `direction` through `midpoint`.
    ///
    /// The profile runs counter-clockwise (bottom pole, quarter arc, side, quarter arc, top pole), so the shared
    /// revolution's normals face outward; vertices and normals are then turned by the right-handed frame
    /// (e1, direction, e1 × direction), which keeps the winding, and moved to `midpoint`.
    /// Cost: O(capsule segments²). Deterministic. - Throws: the revolution's `MeshError`.
    static func capsuleMesh(midpoint: Vec3, direction: Vec3, length: Double, radius: Double,
                            detail: HelixDetail) throws(MeshError) -> Mesh {
        let half: Double = length / 2
        let steps: Int = detail.capsuleSegments
        var profile: [Vec2] = [Vec2(0, -half - radius)]
        for i in 1..<steps {
            let angle: Double = -Double.pi / 2 + (Double.pi / 2) * Double(i) / Double(steps)
            profile.append(Vec2(radius * cos(angle), -half + radius * sin(angle)))
        }
        profile.append(Vec2(radius, -half))
        profile.append(Vec2(radius, half))
        for i in 1..<steps {
            let angle: Double = (Double.pi / 2) * Double(i) / Double(steps)
            profile.append(Vec2(radius * cos(angle), half + radius * sin(angle)))
        }
        profile.append(Vec2(0, half + radius))
        var mesh: Mesh = try Mesh.revolution(profile: profile, segments: 2 * detail.capsuleSegments)
        let frame: (e1: Vec3, e2: Vec3) = basis(direction)
        for i in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[i]
            mesh.positions[i] = midpoint + frame.e1 * p.x + direction * p.y + frame.e2 * p.z
            let n: Vec3 = mesh.normals[i]
            mesh.normals[i] = frame.e1 * n.x + direction * n.y + frame.e2 * n.z
        }
        return mesh
    }

    /// Two unit vectors e1, e2 with (e1, `direction`, e2) right-handed and orthonormal; e1 is built from the world
    /// axis least aligned with `direction` (ties: x, then y, then z), so it is never degenerate.
    ///
    /// Range: `direction` of unit length. Cost: O(1). Deterministic.
    static func basis(_ direction: Vec3) -> (e1: Vec3, e2: Vec3) {
        let ax: Double = abs(direction.x), ay: Double = abs(direction.y), az: Double = abs(direction.z)
        let helper: Vec3
        if ax <= ay && ax <= az {
            helper = Vec3(1, 0, 0)
        } else if ay <= az {
            helper = Vec3(0, 1, 0)
        } else {
            helper = Vec3(0, 0, 1)
        }
        let e1: Vec3 = direction.cross(helper).normalized
        let e2: Vec3 = e1.cross(direction)
        return (e1, e2)
    }

    /// One line describing a mesh error. Cost: O(1). Deterministic.
    static func describe(_ error: MeshError) -> String {
        switch error {
        case let .budget(vertices, indices, _):
            return "mesh budget exceeded: \(vertices) vertices, \(indices) indices"
        case let .invalidInput(text):
            return text
        }
    }

    /// One line describing a batch-plan error. Cost: O(1). Deterministic.
    static func describe(_ error: BatchPlanError) -> String {
        switch error {
        case let .invalidBudget(text):
            return "invalid budget: \(text)"
        case let .unknownBudget(family, tier):
            return "no budget for \(family.rawValue) tier \(tier)"
        case let .invalidItem(item, reason):
            return "draw item \(item): \(reason)"
        case let .cap(cap):
            return "renderer cap \(cap)"
        case let .overBudget(_, tier, quantity, value, limit):
            return "tier \(tier) \(quantity) \(value) above \(limit)"
        }
    }

    // MARK: Digest

    /// The scene digest of research D3. Cost: O(Σ mesh vertices) for the mesh digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, parts: [HelixScenePart]) -> String {
        var text: String = "hh-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D4): ring and volume parts are built once per detail row, and a
/// spiral's tube and marker only when that spiral's dial steps, the tick or the detail row change.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets and 4 × spirals spiral entries.
/// Deterministic: every snapshot equals `HarmonicHelixSceneCompiler.compile` for the same inputs.
public struct HelixSceneCache: Sendable {
    /// The cached spiral entry's slot: one per spiral and detail row.
    struct SpiralSlot: Hashable, Sendable {
        let spiral: Int
        let row: Int
    }

    /// The latest spiral tube and marker of a slot and the inputs they were built from.
    struct SpiralEntry: Sendable {
        let dialSteps: [Int]
        let spinTick: Int
        let tube: HelixScenePart
        let marker: HelixScenePart
    }

    /// The ring and volume parts of one detail row.
    struct LevelEntry: Sendable {
        let parts: [HelixScenePart]
    }

    /// The cached level.
    let level: HarmonicHelixLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The ring and volume parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The latest spiral entry per slot.
    var spiralParts: [SpiralSlot: SpiralEntry] = [:]

    /// How many times the ring and volume parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many times a spiral's tube and marker were built (once per changed spiral, tick or row). Cost: O(1).
    public private(set) var spiralBuilds: Int = 0

    /// An empty cache for `level`. Cost: one fingerprint, O(level size). Deterministic.
    public init(level: HarmonicHelixLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
    }

    /// The scene at dial `steps`, spin tick `spinTick` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `HarmonicHelixSceneCompiler.compile`; the result equals it. Cost: the
    /// changed spirals' tubes and markers, the level parts of a detail row not used before, and one batch plan.
    /// - Throws: as `HarmonicHelixSceneCompiler.compile`.
    public mutating func snapshot(steps: [Int], spinTick: Int,
                                  tier: Int) throws(HarmonicHelixSceneError) -> HelixSceneSnapshot {
        try HarmonicHelixSceneCompiler.validate(level, steps: steps, spinTick: spinTick, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(HarmonicHelixSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try snapshot(steps: steps, spinTick: spinTick, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(steps: [Int], spinTick: Int, tier: Int,
                           budget: FamilyBudget) throws(HarmonicHelixSceneError) -> HelixSceneSnapshot {
        try HarmonicHelixSceneCompiler.validate(level, steps: steps, spinTick: spinTick, tier: tier)
        var row: Int = tier
        while true {
            let detail: HelixDetail = HelixDetail.table[row]
            var tubes: [HelixScenePart] = []
            var markers: [HelixScenePart] = []
            for spiral in 0..<level.spirals.count {
                let entry: SpiralEntry = try spiralEntry(spiral, steps: steps, spinTick: spinTick, detail: detail)
                tubes.append(entry.tube)
                markers.append(entry.marker)
            }
            let fixed: LevelEntry = try levelEntry(detail)
            let parts: [HelixScenePart] = tubes + fixed.parts + markers
            let items: [DrawItem] = parts.map { (part: HelixScenePart) -> DrawItem in
                DrawItem(mesh: part.mesh, models: [Mat4.identity], translucent: false)
            }
            do throws(BatchPlanError) {
                let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
                return HelixSceneSnapshot(levelFingerprint: fingerprint, steps: steps, spinTick: spinTick, tier: tier,
                                          detailTier: row, parts: parts, vertexCount: plan.vertexCount,
                                          drawCalls: plan.drawCalls)
            } catch {
                guard case .overBudget = error else {
                    throw HarmonicHelixSceneError.mesh(part: "scene",
                                                       reason: HarmonicHelixSceneCompiler.describe(error))
                }
                guard row + 1 < HelixDetail.table.count else {
                    var vertices: Int = 0
                    for part in parts { vertices += part.mesh.positions.count }
                    throw HarmonicHelixSceneError.budget(tier: tier, vertices: vertices)
                }
                row += 1
            }
        }
    }

    /// The cached or newly built tube and marker of `spiral` (steps already validated). Cost: a rebuild only when
    /// the spiral's dial steps, the tick or the row changed. - Throws: `.mesh` from the part builders.
    mutating func spiralEntry(_ spiral: Int, steps: [Int], spinTick: Int,
                              detail: HelixDetail) throws(HarmonicHelixSceneError) -> SpiralEntry {
        var dialSteps: [Int] = []
        for index in 0..<level.dials.count where level.dials[index].spiral == spiral {
            dialSteps.append(steps[index])
        }
        let slot: SpiralSlot = SpiralSlot(spiral: spiral, row: detail.tier)
        if let entry = spiralParts[slot], entry.dialSteps == dialSteps, entry.spinTick == spinTick {
            return entry
        }
        let points: [Vec3] = HarmonicHelixSceneCompiler.worldSamples(level, spiral: spiral, steps: steps,
                                                                     spinTick: spinTick)
        let tube: HelixScenePart = try HarmonicHelixSceneCompiler.spiralPart(index: spiral, points: points,
                                                                             detail: detail)
        let marker: HelixScenePart = try HarmonicHelixSceneCompiler.markerPart(index: spiral, at: points[0],
                                                                               detail: detail)
        let entry: SpiralEntry = SpiralEntry(dialSteps: dialSteps, spinTick: spinTick, tube: tube, marker: marker)
        spiralParts[slot] = entry
        spiralBuilds += 1
        return entry
    }

    /// The cached or newly built ring and volume parts of `detail`'s row, rings then volumes, each by index.
    /// Cost: a build only the first time a row is used. - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: HelixDetail) throws(HarmonicHelixSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        var parts: [HelixScenePart] = []
        for index in 0..<level.rings.count {
            parts.append(try HarmonicHelixSceneCompiler.ringPart(index: index, ring: level.rings[index],
                                                                 detail: detail))
        }
        for index in 0..<level.volumes.count {
            parts.append(try HarmonicHelixSceneCompiler.volumePart(index: index, volume: level.volumes[index],
                                                                   detail: detail))
        }
        let entry: LevelEntry = LevelEntry(parts: parts)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
