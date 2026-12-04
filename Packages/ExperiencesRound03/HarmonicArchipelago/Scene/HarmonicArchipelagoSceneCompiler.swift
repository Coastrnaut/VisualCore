// HarmonicArchipelagoSceneCompiler — feature R03-G04-04 T-R03G0404-006, 008, 010, 012 (agent B) (FR-R03G0404-001 …
// 010, 012; SC-R03G0404-001 … 005, 007; clarifications 1 … 4; research D1 … D5, D8; plan §Analysis amendments A1 … A5;
// contract specs/r03-g04-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene compiler of
// Harmonic Archipelago and its per-level cache.
//
// Validation order: tier (0 … 3, `.tier`), tick (0 … hold − 1 = 6, `.tick`), then the setting (both counts equal to
// the island count, then per island its mode index in 0 ..< modes.count and its step in 0 ..< steps, `.settings`);
// the first bad value throws, so the picture never depends on a reduction the play state would not make.
//
// World mapping (research D1): a grid point (x, y, z) becomes (x, z, −y) ÷ 16,384 in `Double`, a proper rotation (so
// windings and outward normals survive) and an exact power-of-two scale; the level's z is world height (+y).
//
// Parts (research D2), each one closed world-space mesh drawn with the identity model matrix:
// - island i (role island): the rock, `Mesh.revolution` of the profile (0, −1.05), (0.35, −0.75), (0.62, −0.30),
//   (0.55, −0.10), (0, 0) with the row's rock segments, moved to the anchor; this is the clarified profile (0, 0) …
//   (0, −1.05) given bottom pole first, the counter-clockwise order of the shared revolution (as `Mesh.capsule` lays
//   its profile out), so its normals face outward without the revolution's reversal; merged with the crown, a star of
//   L = mode + 2 lobes (2L vertices, vertex m at angle 2π m ÷ 2L + 2π · step ÷ steps, radius 0.42 for even m and
//   0.30 for odd m, vertex 0 at 0.52 iff the island has more than one step: the key, analyze A1, A2), counter-
//   clockwise, extruded by `Mesh.extrusion` with depth 0.08 and caps, every position and normal (a, b, c) mapped to
//   (a, c, −b) (a proper rotation, so it lies flat) and moved to world(anchor) + (0, 0.08, 0), its lower face 0.04
//   above the rock's top pole, so rock and crown share no position;
// - membrane b (role membrane): `Mesh.strip` (the shared `MeshShapes+Strip.swift`, research D8) through the bridge's
//   M + 1 walkway samples of `HarmonicArchipelagoField.samples` at the setting and tick, mapped to world, with width
//   0.30, thickness 0.05, up +y, the row's strip sides and caps;
// - stones b (role stone, only a bridge with stones; index the bridge): `Mesh.sphere` at world(centre) with radius
//   r ÷ 16,384 and the row's solid segments per stone, in stone order (order, then level index), merged;
// - storm 0 (role storm, only when the level has volumes): `Mesh.capsule` from world(a) to world(b) with radius
//   r ÷ 16,384 and the row's solid segments (a sphere when a = b) per volume in level order, merged.
// Two equal stones of one bridge (same centre and radius) or two equal volumes (same radius and ends, either way
// round) are the same set of points and would weld into a non-manifold mesh, so each such shape is drawn once
// (implement-log I5; the curriculum levels ha-078 and ha-086 each repeat one volume). Each part's mesh is validated
// once, with closure required, when it is built (`.mesh(part: "<kind> <index>", reason:)` on a problem); cached parts
// are never validated again.
//
// Budget (research D3): `BatchPlanner.plan` with one opaque identity-model `DrawItem` per part (the plan of opaque
// items does not depend on the view, so the identity view is used) against the requested tier's "Wave mathematics"
// budget; while the plan exceeds it, the next detail row is used; past row 3 the scene is refused with
// `.budget(tier:vertices:)`. Bounds: the midpoint of the axis-aligned box of every part position and the largest
// distance from it. Digest (research D4): `StableHash.sha256Hex` of "ha-scene 1\n<tier> <detailTier> <tick>\n" and
// one line "<kind> <index> <mesh digest>\n" per part, computed when read. Cache (research D5): rocks, stone parts and
// the storm part once per detail row; each island part per (row, island, mode index, step); each membrane per (row,
// bridge, both islands' (mode index, step), tick). `compile` runs a fresh cache and every part comes from the same
// builders, so a cache snapshot equals `compile` bit for bit.
import Foundation
import HarmonicArchipelagoCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Harmonic Archipelago (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum HarmonicArchipelagoSceneCompiler {
    /// The curriculum unit: grid units per world unit, 16,384 (a power of two, so the mapping is exact).
    ///
    /// Range: the constant 16,384. Cost: O(1). Deterministic.
    public static let unit: Double = 16_384
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .waveMathematics
    /// The rock profile (radius, height below the anchor), bottom pole first: counter-clockwise around the region
    /// between it and the axis, the order the shared revolution keeps (clarification 2 lists it top pole first).
    static let rockProfile: [Vec2] = [
        Vec2(0, -1.05), Vec2(0.35, -0.75), Vec2(0.62, -0.30), Vec2(0.55, -0.10), Vec2(0, 0),
    ]
    /// The radius of a crown's outer (even) star vertices, world units.
    static let crownOuter: Double = 0.42
    /// The radius of a crown's inner (odd) star vertices, world units.
    static let crownInner: Double = 0.30
    /// The radius of a crown's key vertex (m = 0) on an island of more than one step, world units.
    static let crownKey: Double = 0.52
    /// The depth of a crown's extrusion (along world y after the axis map), world units.
    static let crownDepth: Double = 0.08
    /// The height of a crown's centre above the anchor, world units (its lower face 0.04 above the rock's top).
    static let crownLift: Double = 0.08
    /// The width of a membrane strip (across, in the walkway plane), world units.
    static let stripWidth: Double = 0.30
    /// The thickness of a membrane strip (along up), world units.
    static let stripThickness: Double = 0.05
    /// The direction a membrane strip's flat side faces: world +y.
    static let stripUp: Vec3 = Vec3(0, 1, 0)

    /// The world point of grid point `point`: (x, z, −y) ÷ 16,384 (research D1).
    ///
    /// Range: any grid point of a checked level (|coordinate| ≤ 1,000,000, so the result is exact in `Double`).
    /// Cost: O(1). Deterministic: exact, bit-equal on every platform (−y is negated as an integer, so 0 maps to +0).
    public static func world(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x) / unit, Double(point.z) / unit, Double(-point.y) / unit)
    }

    /// The scene of `level` at `settings`, membrane `tick` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … 6, then one mode index and one step per island, each within its island's lists
    /// (validated in that order). Deterministic. Cost: O(islands · (rock segments · 5 + lobes) + bridges · samples ·
    /// strip sides + (stones + volumes) · solid segments²) per detail row tried (at most 4), plus one validation pass
    /// per mesh.
    /// - Throws: `.tier`, `.tick` or `.settings` for refused inputs; `.mesh` for a part that fails to build or
    ///   validate (also "duplicate shape"); `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings, tick: Int,
                               tier: Int) throws(HarmonicArchipelagoSceneError) -> ArchipelagoSceneSnapshot {
        var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
        return try cache.snapshot(settings: settings, tick: tick, tier: tier)
    }

    /// The scene as `compile(_:settings:tick:tier:)`, planned against an explicit `budget` instead of the tier's own
    /// (the fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings, tick: Int, tier: Int,
                        budget: FamilyBudget) throws(HarmonicArchipelagoSceneError) -> ArchipelagoSceneSnapshot {
        var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
        return try cache.snapshot(settings: settings, tick: tick, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere
    /// (yaw 0.6, pitch 0.35, 2.2 radii, field of view π/3).
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: ArchipelagoSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order tier, tick, setting counts, each island's mode index and step.
    ///
    /// Cost: O(islands). Deterministic. - Throws: the first refused input.
    static func validate(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings, tick: Int,
                         tier: Int) throws(HarmonicArchipelagoSceneError) {
        guard tier >= 0, tier < ArchipelagoSceneDetail.table.count else { throw .tier(tier) }
        guard tick >= 0, tick < HarmonicArchipelagoLevel.hold else { throw .tick(tick) }
        let count: Int = level.islands.count
        guard settings.modes.count == count else {
            throw .settings("modes has \(settings.modes.count) values but the level has \(count) islands")
        }
        guard settings.steps.count == count else {
            throw .settings("steps has \(settings.steps.count) values but the level has \(count) islands")
        }
        for index in 0..<count {
            let island: ArchipelagoIsland = level.islands[index]
            let mode: Int = settings.modes[index]
            guard mode >= 0, mode < island.modes.count else {
                throw .settings("island \(index) mode index is \(mode), outside 0 … \(island.modes.count - 1)")
            }
            let step: Int = settings.steps[index]
            guard step >= 0, step < island.steps else {
                throw .settings("island \(index) step is \(step), outside 0 … \(island.steps - 1)")
            }
        }
    }

    // MARK: Parts

    /// The rock of an island at the origin of its anchor: the revolved profile with `segments` steps, moved to
    /// world(`anchor`). Not validated alone (the merged island part is).
    ///
    /// Range: `segments` ≥ 3 (the table's 16 … 32). Cost: O(segments · 5). Deterministic.
    /// - Throws: `MeshError` from the revolution (never for the constant profile within the default budget).
    static func rock(anchor: GridPoint, segments: Int) throws(MeshError) -> Mesh {
        let mesh: Mesh = try Mesh.revolution(profile: rockProfile, segments: segments)
        return mesh.translated(by: world(anchor))
    }

    /// One crown at the origin: the star of `lobes` lobes (2 · lobes counter-clockwise vertices, vertex m at angle
    /// 2π m ÷ (2 · lobes) + 2π · `step` ÷ `steps`, radius 0.42 for even m and 0.30 for odd m, vertex 0 at 0.52 when
    /// `steps` > 1), extruded with depth 0.08 and caps, then every position and normal (a, b, c) mapped to
    /// (a, c, −b) so the crown lies flat in the world xz plane.
    ///
    /// Range: `lobes` ≥ 3 (mode 1 … 8 gives 3 … 10); `steps` 1, 4, 8 or 16; `step` 0 ..< `steps`. Cost: O(lobes).
    /// Deterministic. - Throws: `MeshError` from the extrusion.
    static func crown(lobes: Int, step: Int, steps: Int) throws(MeshError) -> Mesh {
        let count: Int = 2 * lobes
        let turn: Double = 2 * Double.pi * Double(step) / Double(steps)
        var outline: [Vec2] = []
        outline.reserveCapacity(count)
        for m in 0..<count {
            let angle: Double = 2 * Double.pi * Double(m) / Double(count) + turn
            let radius: Double
            if m == 0 && steps > 1 {
                radius = crownKey
            } else {
                radius = m % 2 == 0 ? crownOuter : crownInner
            }
            outline.append(Vec2(radius * cos(angle), radius * sin(angle)))
        }
        var mesh: Mesh = try Mesh.extrusion(outline: outline, depth: crownDepth, caps: true)
        for k in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[k]
            mesh.positions[k] = Vec3(p.x, p.z, -p.y)
            let n: Vec3 = mesh.normals[k]
            mesh.normals[k] = Vec3(n.x, n.z, -n.y)
        }
        return mesh
    }

    /// The part of island `island` at mode index `modeIndex` and step `step`: `rock` (its row's cached rock) merged
    /// with its crown moved to world(anchor) + (0, 0.08, 0).
    ///
    /// Range: `island` a level index; `modeIndex` and `step` validated. Cost: O(rock vertices + lobes).
    /// Deterministic. - Throws: `.mesh(part: "island <island>", …)`.
    static func islandPart(island: Int, modeIndex: Int, step: Int, rock: Mesh,
                           level: HarmonicArchipelagoLevel) throws(HarmonicArchipelagoSceneError)
        -> ArchipelagoScenePart {
        let name: String = "\(ArchipelagoPartKind.island.rawValue) \(island)"
        let shape: ArchipelagoIsland = level.islands[island]
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            let star: Mesh = try crown(lobes: shape.modes[modeIndex] + 2, step: step, steps: shape.steps)
            let lift: Vec3 = world(shape.anchor) + Vec3(0, crownLift, 0)
            return try Mesh.merged([rock, star.translated(by: lift)])
        }
        return ArchipelagoScenePart(kind: .island, index: island, role: .island, mesh: mesh)
    }

    /// The part of bridge `bridge`: the capped membrane strip through its M + 1 world walkway samples at `settings`
    /// and `tick`.
    ///
    /// Range: `bridge` a level index; validated `settings` and `tick`. Cost: O(samples · (terms + strip sides)).
    /// Deterministic. - Throws: `.mesh(part: "membrane <bridge>", …)`.
    static func membranePart(bridge: Int, level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings, tick: Int,
                             detail: ArchipelagoSceneDetail) throws(HarmonicArchipelagoSceneError)
        -> ArchipelagoScenePart {
        let name: String = "\(ArchipelagoPartKind.membrane.rawValue) \(bridge)"
        let samples: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: bridge, settings: settings,
                                                                    tick: tick)
        let path: [Vec3] = samples.map { (point: GridPoint) -> Vec3 in world(point) }
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.strip(path: path, width: stripWidth, thickness: stripThickness, up: stripUp,
                           sides: detail.stripSides, caps: true)
        }
        return ArchipelagoScenePart(kind: .membrane, index: bridge, role: .membrane, mesh: mesh)
    }

    /// The stone parts: for each bridge with stones (bridge order), its spheres in stone order (order, then level
    /// index), merged; index the bridge.
    ///
    /// Cost: O(stones² + stones · solid segments²). Deterministic.
    /// A stone equal to an earlier stone of its bridge (same centre and radius) is drawn once.
    /// - Throws: `.mesh(part: "stones <bridge>", …)` for a build or validation problem.
    static func stoneParts(level: HarmonicArchipelagoLevel,
                           detail: ArchipelagoSceneDetail) throws(HarmonicArchipelagoSceneError)
        -> [ArchipelagoScenePart] {
        var parts: [ArchipelagoScenePart] = []
        for bridge in 0..<level.bridges.count {
            var indices: [Int] = []
            for index in 0..<level.stones.count where level.stones[index].bridge == bridge { indices.append(index) }
            guard !indices.isEmpty else { continue }
            indices.sort { (i: Int, j: Int) -> Bool in
                let a: Int = level.stones[i].order, b: Int = level.stones[j].order
                return a != b ? a < b : i < j
            }
            let name: String = "\(ArchipelagoPartKind.stones.rawValue) \(bridge)"
            var shapes: [Int] = []
            for index in indices {
                let s: ArchipelagoStone = level.stones[index]
                var repeated: Bool = false
                for kept in shapes {
                    let t: ArchipelagoStone = level.stones[kept]
                    if t.centre == s.centre && t.radius == s.radius { repeated = true }
                }
                if !repeated { shapes.append(index) }
            }
            let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
                var spheres: [Mesh] = []
                for index in shapes {
                    let stone: ArchipelagoStone = level.stones[index]
                    spheres.append(try Mesh.sphere(centre: world(stone.centre), radius: Double(stone.radius) / unit,
                                                   segments: detail.solidSegments))
                }
                return try Mesh.merged(spheres)
            }
            parts.append(ArchipelagoScenePart(kind: .stones, index: bridge, role: .stone, mesh: mesh))
        }
        return parts
    }

    /// The storm part: every volume's capsule (a sphere when a = b) in level order, merged; nil when the level has no
    /// volume.
    ///
    /// Cost: O(volumes² + volumes · solid segments²). Deterministic.
    /// A volume equal to an earlier one (same radius and ends, either way round) is drawn once.
    /// - Throws: `.mesh(part: "storm 0", …)` for a build or validation problem.
    static func stormPart(level: HarmonicArchipelagoLevel,
                          detail: ArchipelagoSceneDetail) throws(HarmonicArchipelagoSceneError)
        -> ArchipelagoScenePart? {
        guard !level.volumes.isEmpty else { return nil }
        let name: String = "\(ArchipelagoPartKind.storm.rawValue) 0"
        var volumes: [ArchipelagoVolume] = []
        for volume in level.volumes {
            var repeated: Bool = false
            for kept in volumes where kept.radius == volume.radius {
                if (kept.a == volume.a && kept.b == volume.b) || (kept.a == volume.b && kept.b == volume.a) {
                    repeated = true
                }
            }
            if !repeated { volumes.append(volume) }
        }
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            var capsules: [Mesh] = []
            for volume in volumes {
                capsules.append(try Mesh.capsule(from: world(volume.a), to: world(volume.b),
                                                 radius: Double(volume.radius) / unit,
                                                 segments: detail.solidSegments))
            }
            return try Mesh.merged(capsules)
        }
        return ArchipelagoScenePart(kind: .storm, index: 0, role: .storm, mesh: mesh)
    }

    // MARK: Meshes

    /// Builds a mesh with `make`, converting a build error.
    ///
    /// Cost: the build. Deterministic. - Throws: `.mesh(part: name, reason:)` with the build error.
    static func meshed(_ name: String,
                       _ make: () throws(MeshError) -> Mesh) throws(HarmonicArchipelagoSceneError) -> Mesh {
        do throws(MeshError) {
            return try make()
        } catch {
            throw .mesh(part: name, reason: describe(error))
        }
    }

    /// Builds a mesh with `make` and validates it closed.
    ///
    /// Cost: the build plus one validation pass. Deterministic.
    /// - Throws: `.mesh(part: name, reason:)` with the build error or the report's first line.
    static func built(_ name: String,
                      _ make: () throws(MeshError) -> Mesh) throws(HarmonicArchipelagoSceneError) -> Mesh {
        let mesh: Mesh = try meshed(name, make)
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

    // MARK: Bounds and digest

    /// The bounding sphere of every position of `parts`: the midpoint of their axis-aligned box and the largest
    /// distance from it; the origin and 0 when there is no position.
    ///
    /// Cost: O(Σ mesh vertices). Deterministic.
    static func bounds(_ parts: [ArchipelagoScenePart]) -> (centre: Vec3, radius: Double) {
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        var any: Bool = false
        for part in parts {
            for p in part.mesh.positions {
                any = true
                lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
                hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
            }
        }
        guard any else { return (Vec3(0, 0, 0), 0) }
        let centre: Vec3 = Vec3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2)
        var radius: Double = 0
        for part in parts {
            for p in part.mesh.positions { radius = max(radius, (p - centre).length) }
        }
        return (centre, radius)
    }

    /// The scene digest of research D4. Cost: O(Σ mesh vertices) for the mesh digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, tick: Int, parts: [ArchipelagoScenePart]) -> String {
        var text: String = "ha-scene 1\n\(tier) \(detailTier) \(tick)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D5): the rocks, stone parts and storm part once per detail row; each
/// island part once per (row, island, mode index, step); each membrane once per (row, bridge, both islands' (mode
/// index, step), tick). A setting change rebuilds only the changed islands' parts and the membranes of their bridges,
/// and a tick change only the membranes (FR-R03G0404-009).
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets, 4 · Σ (modes · steps) island parts
/// and the membranes of the (row, controls, tick) combinations used. Deterministic: every snapshot equals
/// `HarmonicArchipelagoSceneCompiler.compile` for the same inputs, bit for bit.
public struct ArchipelagoSceneCache: Sendable {
    /// The setting-independent meshes and parts of one detail row.
    struct LevelEntry: Sendable {
        /// Each island's rock, by island (validated as part of its island part).
        let rocks: [Mesh]
        /// The stone parts, by bridge (only bridges with stones).
        let stones: [ArchipelagoScenePart]
        /// The storm part, nil when the level has no volume.
        let storm: ArchipelagoScenePart?
    }

    /// The key of one cached island part (rock and crown).
    struct CrownKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The island's level index.
        let island: Int
        /// The island's mode index.
        let mode: Int
        /// The island's phase step.
        let step: Int
    }

    /// The key of one cached membrane part.
    struct MembraneKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The bridge's level index.
        let bridge: Int
        /// The from-island's mode index.
        let fromMode: Int
        /// The from-island's phase step.
        let fromStep: Int
        /// The to-island's mode index.
        let toMode: Int
        /// The to-island's phase step.
        let toStep: Int
        /// The membrane tick, 0 … 6.
        let tick: Int
    }

    /// The cached level.
    let level: HarmonicArchipelagoLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The setting-independent parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The island parts per (row, island, mode index, step).
    var islandParts: [CrownKey: ArchipelagoScenePart] = [:]
    /// The membrane parts per (row, bridge, both islands' controls, tick).
    var membraneParts: [MembraneKey: ArchipelagoScenePart] = [:]

    /// How many times the setting-independent parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many island crowns (island parts) were built (once per (row, island, mode index, step) used). Cost: O(1).
    public private(set) var crownBuilds: Int = 0
    /// How many membranes were built (once per (row, bridge, both islands' controls, tick) used). Cost: O(1).
    public private(set) var membraneBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint. Cost: O(level size) for the fingerprint. Deterministic.
    public init(level: HarmonicArchipelagoLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
    }

    /// The scene at `settings`, membrane `tick` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `HarmonicArchipelagoSceneCompiler.compile`; the result equals it. Cost: the
    /// parts of a row, control or tick not used before, the bounds pass and one batch plan per row tried.
    /// - Throws: as `HarmonicArchipelagoSceneCompiler.compile`.
    public mutating func snapshot(settings: ArchipelagoSettings, tick: Int,
                                  tier: Int) throws(HarmonicArchipelagoSceneError) -> ArchipelagoSceneSnapshot {
        try HarmonicArchipelagoSceneCompiler.validate(level, settings: settings, tick: tick, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(HarmonicArchipelagoSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try snapshot(settings: settings, tick: tick, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(settings: ArchipelagoSettings, tick: Int, tier: Int,
                           budget: FamilyBudget) throws(HarmonicArchipelagoSceneError) -> ArchipelagoSceneSnapshot {
        try HarmonicArchipelagoSceneCompiler.validate(level, settings: settings, tick: tick, tier: tier)
        var row: Int = tier
        while true {
            let detail: ArchipelagoSceneDetail = ArchipelagoSceneDetail.table[row]
            let fixed: LevelEntry = try levelEntry(detail)
            var parts: [ArchipelagoScenePart] = []
            for island in 0..<level.islands.count {
                parts.append(try islandEntry(island: island, settings: settings, rock: fixed.rocks[island],
                                             detail: detail))
            }
            for bridge in 0..<level.bridges.count {
                parts.append(try membraneEntry(bridge: bridge, settings: settings, tick: tick, detail: detail))
            }
            parts += fixed.stones
            if let storm = fixed.storm { parts.append(storm) }
            let items: [DrawItem] = parts.map { (part: ArchipelagoScenePart) -> DrawItem in
                DrawItem(mesh: part.mesh, models: [Mat4.identity], translucent: false)
            }
            do throws(BatchPlanError) {
                let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
                let sphere: (centre: Vec3, radius: Double) = HarmonicArchipelagoSceneCompiler.bounds(parts)
                return ArchipelagoSceneSnapshot(levelFingerprint: fingerprint, settings: settings, tick: tick,
                                                tier: tier, detailTier: row, parts: parts,
                                                vertexCount: plan.vertexCount, drawCalls: plan.drawCalls,
                                                boundsCentre: sphere.centre, boundsRadius: sphere.radius)
            } catch {
                guard case .overBudget = error else {
                    throw HarmonicArchipelagoSceneError.mesh(part: "scene",
                                                             reason: HarmonicArchipelagoSceneCompiler.describe(error))
                }
                guard row + 1 < ArchipelagoSceneDetail.table.count else {
                    var vertices: Int = 0
                    for part in parts { vertices += part.mesh.positions.count }
                    throw HarmonicArchipelagoSceneError.budget(tier: tier, vertices: vertices)
                }
                row += 1
            }
        }
    }

    /// The cached or newly built part of island `island` at its validated setting entries and `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, island, mode index, step) is used. Deterministic.
    /// - Throws: `.mesh` from the island builder.
    mutating func islandEntry(island: Int, settings: ArchipelagoSettings, rock: Mesh,
                              detail: ArchipelagoSceneDetail) throws(HarmonicArchipelagoSceneError)
        -> ArchipelagoScenePart {
        let key: CrownKey = CrownKey(row: detail.tier, island: island, mode: settings.modes[island],
                                     step: settings.steps[island])
        if let part = islandParts[key] { return part }
        let part: ArchipelagoScenePart = try HarmonicArchipelagoSceneCompiler.islandPart(
            island: island, modeIndex: key.mode, step: key.step, rock: rock, level: level)
        islandParts[key] = part
        crownBuilds += 1
        return part
    }

    /// The cached or newly built membrane of bridge `bridge` at `settings`, `tick` and `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, bridge, both islands' controls, tick) is used. Deterministic.
    /// - Throws: `.mesh` from the membrane builder.
    mutating func membraneEntry(bridge: Int, settings: ArchipelagoSettings, tick: Int,
                                detail: ArchipelagoSceneDetail) throws(HarmonicArchipelagoSceneError)
        -> ArchipelagoScenePart {
        let shape: ArchipelagoBridge = level.bridges[bridge]
        let key: MembraneKey = MembraneKey(row: detail.tier, bridge: bridge, fromMode: settings.modes[shape.from],
                                           fromStep: settings.steps[shape.from], toMode: settings.modes[shape.to],
                                           toStep: settings.steps[shape.to], tick: tick)
        if let part = membraneParts[key] { return part }
        let part: ArchipelagoScenePart = try HarmonicArchipelagoSceneCompiler.membranePart(
            bridge: bridge, level: level, settings: settings, tick: tick, detail: detail)
        membraneParts[key] = part
        membraneBuilds += 1
        return part
    }

    /// The cached or newly built setting-independent parts of `detail`'s row: rocks, stone parts and the storm part.
    ///
    /// Cost: a build only the first time a row is used. Deterministic.
    /// - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: ArchipelagoSceneDetail) throws(HarmonicArchipelagoSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        var rocks: [Mesh] = []
        for island in 0..<level.islands.count {
            let name: String = "\(ArchipelagoPartKind.island.rawValue) \(island)"
            let anchor: GridPoint = level.islands[island].anchor
            rocks.append(try HarmonicArchipelagoSceneCompiler.meshed(name) { () throws(MeshError) -> Mesh in
                try HarmonicArchipelagoSceneCompiler.rock(anchor: anchor, segments: detail.rockSegments)
            })
        }
        let stones: [ArchipelagoScenePart] = try HarmonicArchipelagoSceneCompiler.stoneParts(level: level,
                                                                                            detail: detail)
        let storm: ArchipelagoScenePart? = try HarmonicArchipelagoSceneCompiler.stormPart(level: level,
                                                                                         detail: detail)
        let entry: LevelEntry = LevelEntry(rocks: rocks, stones: stones, storm: storm)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
