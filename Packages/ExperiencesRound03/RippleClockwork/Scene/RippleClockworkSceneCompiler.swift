// RippleClockworkSceneCompiler — feature R03-G02-04 T-R03G0204-005, 007, 009, 011 (agent A) (FR-R03G0204-001 … 010,
// 012; SC-R03G0204-001 … 005, 007; clarifications 1 … 3; research D1 … D5; contract
// specs/r03-g02-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene compiler of Ripple Clockwork
// and its per-level cache.
//
// Validation order: tier (0 … 3, `.tier`), tick (≥ 0, `.tick`), then the control setting (one step per dial, each in
// 0 … steps − 1, then one index per ratio selector, each in 0 … allowed.count − 1, `.settings`); the first bad value
// throws, so no Core precondition is ever reached. The tick is then reduced mod 512 (research D5) and stored reduced.
//
// Parts (research D1), each one closed world-space mesh (1 world unit = 1,024 grid units, an exact power-of-two
// division) drawn with the identity model matrix; R is the reach Σ (radius + |lift|) ÷ 1,024 over the level's gears:
// - path: `Mesh.tube(closed: true)` through one traversal of `RippleClockworkField.cycle` (ticks 0 … p − 1, p the
//   cycle's minimal period, so a loop run twice is drawn once) in world units, radius max(0.008 R, 0.02), the row's
//   path sides; fewer than 3 unique points give a sphere of the particle radius at the first position, flagged
//   `degenerate`;
// - gear i: `Mesh.tube(closed: true)` along (A cos θ, A sin θ, V sin θ) ÷ 1,024 at θ = 2πk / ringSegments, tube radius
//   min(0.004 R, 0.1 · A ÷ 1,024), built at the origin and then moved to `position(gears 0 … i − 1, tick)` ÷ 1,024
//   (the origin for gear 0);
// - node n: a sphere of the node's radius at its centre;
// - volume v: a capsule revolved by `Mesh.revolution` around +y from a pole-to-pole profile (bottom pole, a quarter arc
//   of `sphereSegments` steps, the side, a quarter arc, the top pole), then turned so +y maps onto the a → b axis
//   (normals turned too) and moved to the midpoint; an axis shorter than 1 grid unit gives a sphere;
// - particle: a sphere of radius 0.025 R built at the origin and moved to `position(all gears, tick)` ÷ 1,024.
// Spheres are revolutions of a semicircle of 2 × `sphereSegments` steps; every revolution uses 2 × `sphereSegments`
// steps around its axis. Each mesh (also each moved ring and particle) is validated with closure required
// (`.mesh(part:reason:)` on a problem). Gear rings and the particle are always built at the origin and moved by the
// same function, in `compile` and in the cache alike, so both give bit-equal vertices.
//
// Budget (research D2): `BatchPlanner.plan` with one opaque identity-model `DrawItem` per part (the plan of opaque
// items does not depend on the view, so the identity view is used) against the requested tier's "Wave mathematics"
// budget; while the plan exceeds it, the next detail row is used; past row 3 the scene is refused with
// `.budget(tier:vertices:)`. Digest (research D3): `StableHash.sha256Hex` of "rc-scene 1\n<tier> <detailTier>\n" and
// one line "<kind> <index> <mesh digest>\n" per part. Cache (research D4): node and volume parts, the gear ring shapes
// and the particle sphere at the origin once per detail row; the path part once per (setting, detail row), the latest
// kept per row; a tick change only moves the rings and the particle. `compile` runs a fresh cache, so a cache
// snapshot equals `compile` by construction.
import Foundation
import RippleClockworkCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Ripple Clockwork (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum RippleClockworkSceneCompiler {
    /// Grid units per world unit: 1,024 (the level's grid). Cost: O(1).
    public static let gridPerWorld: Double = 1_024

    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .waveMathematics
    /// The path tube radius as a fraction of the reach.
    static let pathRadiusFraction: Double = 0.008
    /// The smallest path tube radius, world units.
    static let pathRadiusMinimum: Double = 0.02
    /// The gear ring tube radius as a fraction of the reach.
    static let ringReachFraction: Double = 0.004
    /// The gear ring tube radius as a fraction of the gear's radius.
    static let ringRadiusFraction: Double = 0.1
    /// The particle (and degenerate path) sphere radius as a fraction of the reach.
    static let particleFraction: Double = 0.025

    /// The reach R of `level` in world units: Σ (radius + |lift|) ÷ 1,024 over its gears, a bound on how far the
    /// particle gets from the origin; the path, ring and particle radii scale with it.
    ///
    /// Range: any valid level; result in [1 ÷ 1,024, 512]. Cost: O(gears). Deterministic (exact integer sum, one
    /// power-of-two division).
    public static func reach(_ level: RippleClockworkLevel) -> Double {
        var sum: Int = 0
        for gear in level.gears { sum += gear.radius + abs(gear.lift) }
        return Double(sum) / gridPerWorld
    }

    /// The scene of `level` at control `settings`, tick `tick` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3, `tick` ≥ 0 (reduced mod 512), one step per dial each in 0 … steps − 1 and one index per
    /// ratio selector within its `allowed` (validated in that order). Deterministic. Cost: O(512 · path sides +
    /// gears · ring segments · ring sides + (nodes + volumes + 1) · sphere segments²) per detail row tried (at most
    /// 4), plus one validation pass per mesh.
    /// - Throws: `.tier`, `.tick` or `.settings` for refused inputs; `.mesh` for a part that fails to build or
    ///   validate; `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: RippleClockworkLevel, settings: ClockSettings, tick: Int,
                               tier: Int) throws(RippleClockworkSceneError) -> ClockSceneSnapshot {
        var cache: ClockSceneCache = ClockSceneCache(level: level)
        return try cache.snapshot(settings: settings, tick: tick, tier: tier)
    }

    /// The scene as `compile(_:settings:tick:tier:)`, planned against an explicit `budget` instead of the tier's own
    /// (the fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: RippleClockworkLevel, settings: ClockSettings, tick: Int, tier: Int,
                        budget: FamilyBudget) throws(RippleClockworkSceneError) -> ClockSceneSnapshot {
        var cache: ClockSceneCache = ClockSceneCache(level: level)
        return try cache.snapshot(settings: settings, tick: tick, tier: tier, budget: budget)
    }

    // MARK: Validation

    /// Checks the inputs in the order tier, tick, settings (dial count, each step, selector count, each index).
    ///
    /// Cost: O(controls). Deterministic. - Throws: the first refused input.
    static func validate(_ level: RippleClockworkLevel, settings: ClockSettings, tick: Int,
                         tier: Int) throws(RippleClockworkSceneError) {
        guard tier >= 0, tier < ClockDetail.table.count else { throw .tier(tier) }
        guard tick >= 0 else { throw .tick(tick) }
        let steps: [Int] = settings.dialSteps
        guard steps.count == level.dials.count else {
            throw .settings("dialSteps has \(steps.count) values but the level has \(level.dials.count) dials")
        }
        for index in 0..<steps.count where steps[index] < 0 || steps[index] >= level.dials[index].steps {
            throw .settings("dial step \(index) is \(steps[index]), outside 0 … \(level.dials[index].steps - 1)")
        }
        let indices: [Int] = settings.ratioIndices
        guard indices.count == level.ratios.count else {
            throw .settings("ratioIndices has \(indices.count) values but the level has \(level.ratios.count) "
                            + "ratio selectors")
        }
        for index in 0..<indices.count
        where indices[index] < 0 || indices[index] >= level.ratios[index].allowed.count {
            throw .settings("ratio index \(index) is \(indices[index]), outside 0 … "
                            + "\(level.ratios[index].allowed.count - 1)")
        }
    }

    // MARK: Positions

    /// The world point of a grid point (exact: division by a power of two). Cost: O(1). Deterministic.
    static func world(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x) / gridPerWorld, Double(point.y) / gridPerWorld, Double(point.z) / gridPerWorld)
    }

    /// The world tick positions of one traversal of the path at `settings` (already validated): ticks 0 … p − 1,
    /// p the cycle's minimal period (the shared `LoopPeriod.minimal`), so a path that runs its loop 512 / p times is drawn once.
    /// Every one of the 512 tick positions is among them. Cost: 512 positions. Deterministic.
    static func worldCycle(_ level: RippleClockworkLevel, settings: ClockSettings) -> [Vec3] {
        let points: [GridPoint] = RippleClockworkField.cycle(level, settings)
        return points[0..<LoopPeriod.minimal(points)].map { (point: GridPoint) -> Vec3 in world(point) }
    }

    /// The world chain positions at `tick` (≥ 0) of the effective `gears`: element i is the position of gears
    /// 0 … i − 1 (the origin for i = 0), so the last of the gears.count + 1 elements is the particle.
    ///
    /// Range: 1 … 8 gears. Cost: gears + 1 kernel positions. Deterministic.
    static func chain(_ gears: [ClockGear], tick: Int) -> [Vec3] {
        var points: [Vec3] = [Vec3(0, 0, 0)]
        for count in 1...gears.count {
            points.append(world(RippleClockworkField.position(Array(gears.prefix(count)), tick: tick)))
        }
        return points
    }

    // MARK: Parts

    /// The radius of the path tube for reach `reach`: max(0.008 R, 0.02). Cost: O(1). Deterministic.
    static func pathRadius(reach: Double) -> Double {
        max(pathRadiusFraction * reach, pathRadiusMinimum)
    }

    /// The radius of the particle sphere (and of a degenerate path's sphere): 0.025 R. Cost: O(1). Deterministic.
    static func particleRadius(reach: Double) -> Double {
        particleFraction * reach
    }

    /// The path part along world `points`: a closed tube of the path radius, or, when the points hold fewer than
    /// 3 distinct positions, a sphere of the particle radius at the first point with `degenerate` set.
    ///
    /// Range: `points` non-empty and finite; `reach` > 0. Cost: O(points · path sides). Deterministic.
    /// - Throws: `.mesh(part: "path 0", …)` when the mesh cannot be built or does not validate closed.
    static func pathPart(points: [Vec3], reach: Double,
                         detail: ClockDetail) throws(RippleClockworkSceneError) -> ClockScenePart {
        let name: String = "\(ClockPartKind.path.rawValue) 0"
        guard let first = points.first else { throw .mesh(part: name, reason: "the path has no points") }
        if Set(points).count < 3, points.allSatisfy(\.isFinite) {
            return try degeneratePath(name, at: first, reach: reach, detail: detail)
        }
        let tube: Mesh
        do throws(MeshError) {
            tube = try Mesh.tube(path: points, radius: pathRadius(reach: reach), sides: detail.pathSides,
                                 caps: false, closed: true)
        } catch {
            if case .invalidInput = error, points.allSatisfy(\.isFinite) {
                return try degeneratePath(name, at: first, reach: reach, detail: detail)
            }
            throw .mesh(part: name, reason: describe(error))
        }
        let checked: Mesh = try built(name) { () throws(MeshError) -> Mesh in tube }
        return ClockScenePart(kind: .path, index: 0, role: .path, mesh: checked, degenerate: false)
    }

    /// The degenerate path part: a sphere of the particle radius at `first`, marked `degenerate`.
    ///
    /// Cost: O(sphere segments²). Deterministic. - Throws: `.mesh(part: "path 0", …)`.
    static func degeneratePath(_ name: String, at first: Vec3, reach: Double,
                               detail: ClockDetail) throws(RippleClockworkSceneError) -> ClockScenePart {
        let sphere: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: first, radius: particleRadius(reach: reach), segments: detail.sphereSegments)
        }
        return ClockScenePart(kind: .path, index: 0, role: .path, mesh: sphere, degenerate: true)
    }

    /// The ring shape of gear `index` at the origin: a closed tube along (A cos θ, A sin θ, V sin θ) ÷ 1,024 at
    /// θ = 2πk / ringSegments, tube radius min(0.004 R, 0.1 · A ÷ 1,024).
    ///
    /// Range: a level gear (radius ≥ 1); `reach` > 0. Cost: O(ring segments · ring sides). Deterministic.
    /// - Throws: `.mesh(part: "gear <index>", …)`.
    static func ringShape(index: Int, gear: ClockGear, reach: Double,
                          detail: ClockDetail) throws(RippleClockworkSceneError) -> Mesh {
        let name: String = "\(ClockPartKind.gear.rawValue) \(index)"
        let radius: Double = ringTubeRadius(gear, reach: reach)
        let path: [Vec3] = ringPath(gear, segments: detail.ringSegments)
        return try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.tube(path: path, radius: radius, sides: detail.ringSides, caps: false, closed: true)
        }
    }

    /// The centre line of gear `gear`'s ring at the origin: (A cos θ, A sin θ, V sin θ) ÷ 1,024 at
    /// θ = 2πk / `segments` (shared by the ring mesh and its pick tube, R03-G02-06 T-008).
    ///
    /// Range: any gear; no points for `segments` ≤ 0. Cost: O(segments). Deterministic.
    static func ringPath(_ gear: ClockGear, segments: Int) -> [Vec3] {
        let amplitude: Double = Double(gear.radius) / gridPerWorld
        let lift: Double = Double(gear.lift) / gridPerWorld
        let count: Int = max(segments, 0)
        var path: [Vec3] = []
        path.reserveCapacity(count)
        for k in 0..<count {
            let angle: Double = 2 * Double.pi * Double(k) / Double(count)
            let s: Double = sin(angle)
            path.append(Vec3(amplitude * cos(angle), amplitude * s, lift * s))
        }
        return path
    }

    /// The tube radius of gear `gear`'s ring: min(0.004 R, 0.1 · A ÷ 1,024). Cost: O(1). Deterministic.
    static func ringTubeRadius(_ gear: ClockGear, reach: Double) -> Double {
        min(ringReachFraction * reach, ringRadiusFraction * (Double(gear.radius) / gridPerWorld))
    }

    /// The sphere of the particle at the origin: radius 0.025 R. Cost: O(sphere segments²). Deterministic.
    /// - Throws: `.mesh(part: "particle 0", …)`.
    static func particleShape(reach: Double, detail: ClockDetail) throws(RippleClockworkSceneError) -> Mesh {
        let name: String = "\(ClockPartKind.particle.rawValue) 0"
        return try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: Vec3(0, 0, 0), radius: particleRadius(reach: reach),
                            segments: detail.sphereSegments)
        }
    }

    /// The part of gear `index`: its origin ring `shape` moved to `centre`, validated again.
    ///
    /// Cost: O(shape vertices) plus a validation pass. Deterministic. - Throws: `.mesh(part: "gear <index>", …)`.
    static func gearPart(index: Int, shape: Mesh, at centre: Vec3) throws(RippleClockworkSceneError) -> ClockScenePart {
        let name: String = "\(ClockPartKind.gear.rawValue) \(index)"
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in shape.translated(by: centre) }
        return ClockScenePart(kind: .gear, index: index, role: .gear, mesh: mesh, degenerate: false)
    }

    /// The particle part: the origin particle `shape` moved to `position`, validated again.
    ///
    /// Cost: O(shape vertices) plus a validation pass. Deterministic. - Throws: `.mesh(part: "particle 0", …)`.
    static func particlePart(shape: Mesh, at position: Vec3) throws(RippleClockworkSceneError) -> ClockScenePart {
        let name: String = "\(ClockPartKind.particle.rawValue) 0"
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in shape.translated(by: position) }
        return ClockScenePart(kind: .particle, index: 0, role: .particle, mesh: mesh, degenerate: false)
    }

    /// The sphere of node `index` at its centre with its radius.
    ///
    /// Cost: O(sphere segments²). Deterministic. - Throws: `.mesh(part: "node <index>", …)`.
    static func nodePart(index: Int, node: ClockNode,
                         detail: ClockDetail) throws(RippleClockworkSceneError) -> ClockScenePart {
        let name: String = "\(ClockPartKind.node.rawValue) \(index)"
        let centre: Vec3 = world(node.centre)
        let radius: Double = Double(node.radius) / gridPerWorld
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: centre, radius: radius, segments: detail.sphereSegments)
        }
        return ClockScenePart(kind: .node, index: index, role: .node, mesh: mesh, degenerate: false)
    }

    /// The capsule of volume `index` between its end points with its radius; a sphere at the midpoint when the axis
    /// is shorter than 1 grid unit.
    ///
    /// Cost: O(sphere segments²). Deterministic. - Throws: `.mesh(part: "volume <index>", …)`.
    static func volumePart(index: Int, volume: ClockVolume,
                           detail: ClockDetail) throws(RippleClockworkSceneError) -> ClockScenePart {
        let name: String = "\(ClockPartKind.volume.rawValue) \(index)"
        let a: Vec3 = world(volume.a)
        let b: Vec3 = world(volume.b)
        let radius: Double = Double(volume.radius) / gridPerWorld
        // The shared capsule (VisualCoreScenes): a sphere at the midpoint when the axis is shorter than 1 grid unit.
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: a, to: b, radius: radius, segments: detail.sphereSegments,
                             minimumLength: 1 / gridPerWorld)
        }
        return ClockScenePart(kind: .volume, index: index, role: .volume, mesh: mesh, degenerate: false)
    }

    // MARK: Meshes

    /// Builds a mesh with `make` and validates it closed.
    ///
    /// Cost: the build plus one validation pass. Deterministic.
    /// - Throws: `.mesh(part: name, reason:)` with the build error or the report's first line.
    static func built(_ name: String,
                      _ make: () throws(MeshError) -> Mesh) throws(RippleClockworkSceneError) -> Mesh {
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
    static func digest(tier: Int, detailTier: Int, parts: [ClockScenePart]) -> String {
        var text: String = "rc-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D4): node and volume parts, each gear's ring shape at the origin and
/// the particle sphere at the origin are built once per detail row; the path part only when the setting or the row
/// changes; a tick change only moves the rings and the particle.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets and 4 path parts. Deterministic:
/// every snapshot equals `RippleClockworkSceneCompiler.compile` for the same inputs.
public struct ClockSceneCache: Sendable {
    /// The level-only meshes of one detail row.
    struct LevelEntry: Sendable {
        /// Each gear's ring shape at the origin, in level order.
        let rings: [Mesh]
        /// The particle sphere at the origin.
        let particle: Mesh
        /// The node parts, by index.
        let nodes: [ClockScenePart]
        /// The volume parts, by index.
        let volumes: [ClockScenePart]
    }

    /// The latest path part of a detail row and the setting it was built from.
    struct PathEntry: Sendable {
        let settings: ClockSettings
        let part: ClockScenePart
    }

    /// The cached level.
    let level: RippleClockworkLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The cached level's reach R, world units.
    let reach: Double
    /// The level-only meshes per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The latest path part per detail row.
    var pathParts: [Int: PathEntry] = [:]
    /// The world path points of the last setting used, shared by every detail row.
    var cyclePoints: (settings: ClockSettings, points: [Vec3])?

    /// How many times the level-only meshes of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many times the path part was built (once per changed setting or row). Cost: O(1).
    public private(set) var pathBuilds: Int = 0

    /// An empty cache for `level`. Cost: one fingerprint, O(level size). Deterministic.
    public init(level: RippleClockworkLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.reach = RippleClockworkSceneCompiler.reach(level)
    }

    /// The scene at control `settings`, tick `tick` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `RippleClockworkSceneCompiler.compile`; the result equals it. Cost: the
    /// moved rings and particle, the path of a setting or row not used last, the level parts of a row not used
    /// before, and one batch plan per row tried.
    /// - Throws: as `RippleClockworkSceneCompiler.compile`.
    public mutating func snapshot(settings: ClockSettings, tick: Int,
                                  tier: Int) throws(RippleClockworkSceneError) -> ClockSceneSnapshot {
        try RippleClockworkSceneCompiler.validate(level, settings: settings, tick: tick, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(RippleClockworkSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try snapshot(settings: settings, tick: tick, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(settings: ClockSettings, tick: Int, tier: Int,
                           budget: FamilyBudget) throws(RippleClockworkSceneError) -> ClockSceneSnapshot {
        try RippleClockworkSceneCompiler.validate(level, settings: settings, tick: tick, tier: tier)
        let reduced: Int = tick % RippleClockworkLevel.cycle
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, settings)
        let chain: [Vec3] = RippleClockworkSceneCompiler.chain(gears, tick: reduced)
        var row: Int = tier
        while true {
            let detail: ClockDetail = ClockDetail.table[row]
            let path: ClockScenePart = try pathEntry(settings: settings, detail: detail)
            let fixed: LevelEntry = try levelEntry(detail)
            var parts: [ClockScenePart] = [path]
            for index in 0..<fixed.rings.count {
                parts.append(try RippleClockworkSceneCompiler.gearPart(index: index, shape: fixed.rings[index],
                                                                       at: chain[index]))
            }
            parts += fixed.nodes
            parts += fixed.volumes
            parts.append(try RippleClockworkSceneCompiler.particlePart(shape: fixed.particle,
                                                                       at: chain[chain.count - 1]))
            let items: [DrawItem] = parts.map { (part: ClockScenePart) -> DrawItem in
                DrawItem(mesh: part.mesh, models: [Mat4.identity], translucent: false)
            }
            do throws(BatchPlanError) {
                let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
                return ClockSceneSnapshot(levelFingerprint: fingerprint, settings: settings, tick: reduced,
                                          tier: tier, detailTier: row, parts: parts, vertexCount: plan.vertexCount,
                                          drawCalls: plan.drawCalls)
            } catch {
                guard case .overBudget = error else {
                    throw RippleClockworkSceneError.mesh(part: "scene",
                                                         reason: RippleClockworkSceneCompiler.describe(error))
                }
                guard row + 1 < ClockDetail.table.count else {
                    var vertices: Int = 0
                    for part in parts { vertices += part.mesh.positions.count }
                    throw RippleClockworkSceneError.budget(tier: tier, vertices: vertices)
                }
                row += 1
            }
        }
    }

    /// The cached or newly built path part of `detail`'s row at `settings` (already validated).
    ///
    /// Cost: a rebuild (512 positions and one tube) only when the setting or the row changed. Deterministic.
    /// - Throws: `.mesh` from the path builder.
    mutating func pathEntry(settings: ClockSettings,
                            detail: ClockDetail) throws(RippleClockworkSceneError) -> ClockScenePart {
        if let entry = pathParts[detail.tier], entry.settings == settings { return entry.part }
        let points: [Vec3]
        if let known = cyclePoints, known.settings == settings {
            points = known.points
        } else {
            points = RippleClockworkSceneCompiler.worldCycle(level, settings: settings)
            cyclePoints = (settings, points)
        }
        let part: ClockScenePart = try RippleClockworkSceneCompiler.pathPart(points: points, reach: reach,
                                                                             detail: detail)
        pathParts[detail.tier] = PathEntry(settings: settings, part: part)
        pathBuilds += 1
        return part
    }

    /// The cached or newly built level-only meshes of `detail`'s row: gear ring shapes and the particle sphere at
    /// the origin, the node parts and the volume parts.
    ///
    /// Cost: a build only the first time a row is used. Deterministic. - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: ClockDetail) throws(RippleClockworkSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        var rings: [Mesh] = []
        for index in 0..<level.gears.count {
            rings.append(try RippleClockworkSceneCompiler.ringShape(index: index, gear: level.gears[index],
                                                                    reach: reach, detail: detail))
        }
        let particle: Mesh = try RippleClockworkSceneCompiler.particleShape(reach: reach, detail: detail)
        var nodes: [ClockScenePart] = []
        for index in 0..<level.nodes.count {
            nodes.append(try RippleClockworkSceneCompiler.nodePart(index: index, node: level.nodes[index],
                                                                   detail: detail))
        }
        var volumes: [ClockScenePart] = []
        for index in 0..<level.volumes.count {
            volumes.append(try RippleClockworkSceneCompiler.volumePart(index: index, volume: level.volumes[index],
                                                                       detail: detail))
        }
        let entry: LevelEntry = LevelEntry(rings: rings, particle: particle, nodes: nodes, volumes: volumes)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
