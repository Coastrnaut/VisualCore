// ColorVaultsSceneCompiler — feature R03-G16-04 T-R03G1604-011, 013, 015, 017 (agent B) (FR-R03G1604-001 … 012;
// spec clarifications 1 … 4 and clarify 1 … 2; research D1 … D6, D10; contract
// specs/r03-g16-04-procedural-geometry-scene-compiler/contracts/scene.md §3). The pure scene compiler of Color Vaults,
// its nested-room layout and its per-level cache.
//
// Validation order (research D5): tier (0 … 3, `.tier`); then the board test of `ColorVaultsPuzzle.isBoard` split by
// reason, refused as `.setting(reason:)` with the first failing check: "shifts count" (not one shift per chamber),
// "shift 0" (the outer shift is not 0), "shift <k>" per chamber in index order (outside 0 … 11), "pinned <k>" per
// pinned gate in the level's order (moved from its level shift). The first bad value throws before any mesh is built,
// so the picture never shows a state the play could not hold.
//
// Layout (research D1): chamber 0 at (0, 0) with circumradius 4.0, depth 0; for each chamber k in index order and its
// children j = 0 … c − 1 in chamber order, φ = π/2 + 2π j ÷ c, the child at (x_k + 0.5 R cos φ, z_k − 0.5 R sin φ)
// with circumradius 0.38 R and depth d + 1. Floors span y 0.14 d … 0.14 d + 0.10. Plan box x ±3.464851, z ±4.
//
// Parts (research D2), each one closed world-space mesh drawn with the identity model matrix:
// - vault 0: per chamber the flat prism of the hexagon `MeshOutline.polar(radii: [r] × 6, samples: 1, from: π/2)`,
//   depth 0.10, centred at (x, bottom + 0.05, z); merged in chamber order;
// - gate k: `Mesh.sectorRing(around: (x_k, bottom_k, z_k), inner: 1.04 r, outer: 1.12 r, heights:, share: 0.8,
//   firstSpoke: 0, steps: arc steps)` with tile i 0.18 r tall when hue i lies on the gate's filter arc, else 0.06 r;
//   then `Mesh.dialMark` (sphere radius 0.06 r when the gate turns, cube 0.12 r with bevel 0.03 r when pinned) at
//   (x_k + 1.08 r cos φ_h, bottom_k + h_h + 0.07 r, z_k − 1.08 r sin φ_h) for the chamber's hue h; merged;
// - lights 0 (only when an inner chamber is lit): per lit inner chamber k a capped tube of radius 0.06 r_k through the
//   Q + 1 samples t = q ÷ Q of the `CubicBezierChain` P0, P0 + (0, H, 0), P3 + (0, H, 0), P3 with P0 = parent centre
//   + 0.04 R_parent · u (u the unit plan direction to k) at top_parent + 0.02, P3 = (x_k, top_k + 0.02, z_k),
//   H = 0.25 + 0.5 · plan distance of the two centres; merged in chamber order;
// - targets 0: per targeted inner chamber a prism of thickness 0.05 r centred at (x, top + 0.40 r, z): the glyph of
//   a hue target (circle 12-gon from π/2, triangle 3 from π/2, square 4 from π/4, diamond 4 from π/2, circumradius
//   0.30 r) with `marks` spheres of radius 0.05 r at x + (m − (marks − 1) ÷ 2) · 0.14 r, y top + 0.40 r + 0.025 r +
//   0.01 r + 0.05 r; a dark target the star `polar(radii: [0.30 r, 0.12 r] × 4, samples: 1, from: π/2)`; merged;
// - clashes 0 (only when a wall clashes): per clashing wall [a, b] (index i) a capsule of radius 0.03 between the two
//   room centres at y = max(top_a, top_b) + 0.30 + 0.01 i; merged.
// Every part is built through `SceneMeshBuild.closed` (`.mesh(part: "<kind> <index>", reason:)`); nothing partial is
// returned on a throw.
//
// Budget (research D4): `SceneRowPlan.firstFitting` from the requested tier over the 4 detail rows against
// `FamilyBudget.round3(.chromaticLogic, tier:)`; past row 3 `.budget(tier:vertices:)`; `unknownBudget` maps to
// `.tier`. Bounds: `MeshBounds.sphere(enclosing:)` of every part mesh. Records and digests (research D3): read from
// `ColorVaultsField.readout`, `lit`, `judge` (and `physicalJudge` for the clashes of a certified level).
// Cache (research D6, FR-R03G1604-010): vault and targets meshes once per detail row; each gate mesh per (row, gate,
// hue of its chamber), at most 256 gate meshes per row with the oldest dropped first; lights, clashes and every record
// per snapshot. `compile` runs a fresh cache, so a cache snapshot equals `compile` bit for bit.
import ColorVaultsCore
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Color Vaults (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum ColorVaultsSceneCompiler {
    /// The circumradius of the outer vault (chamber 0), world units: 4.0.
    public static let vaultRadius: Double = 4.0
    /// A child room's circumradius over its parent's: 0.38.
    public static let childShare: Double = 0.38
    /// A child room's centre distance from its parent's centre, over the parent's circumradius: 0.5.
    public static let childOffset: Double = 0.5
    /// The floor rise per depth, world units: a floor of depth d has its bottom at 0.14 d.
    public static let floorStep: Double = 0.14
    /// The thickness of every floor prism, world units: 0.10.
    public static let floorThickness: Double = 0.10

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .chromaticLogic
    /// The number of hue tiles of every gate wheel (one per hue step).
    static let tileCount: Int = 12
    /// The inner radius of a gate ring over its room's circumradius.
    static let ringInner: Double = 1.04
    /// The outer radius of a gate ring over its room's circumradius.
    static let ringOuter: Double = 1.12
    /// The radius of a pointer's centre over its room's circumradius (the middle of the ring).
    static let pointerRing: Double = 1.08
    /// The share of a 30° sector one tile spans.
    static let tileShare: Double = 0.8
    /// The height of an open tile over its room's circumradius.
    static let openHeight: Double = 0.06
    /// The height of a filter tile over its room's circumradius.
    static let filterHeight: Double = 0.18
    /// The lift of a pointer's centre above its tile's top, over its room's circumradius (gap 0.01 + radius 0.06).
    static let pointerLift: Double = 0.07
    /// The radius of a turnable gate's pointer sphere over its room's circumradius.
    static let pointerRadius: Double = 0.06
    /// The edge of a pinned gate's pointer cube over its room's circumradius.
    static let pointerCube: Double = 0.12
    /// The bevel of a pinned gate's pointer cube over its room's circumradius.
    static let pointerBevel: Double = 0.03
    /// The radius of a light tube over its room's circumradius.
    static let tubeRadius: Double = 0.06
    /// The offset of a light tube's start from the parent's centre toward the child, over the parent's circumradius.
    static let tubeStart: Double = 0.04
    /// The height of a light tube's ends above the floor tops, world units.
    static let tubeLift: Double = 0.02
    /// The constant part of a light tube's control lift H, world units.
    static let archBase: Double = 0.25
    /// The share of the plan distance of the two centres in a light tube's control lift H.
    static let archScale: Double = 0.5
    /// The circumradius of a beacon's outline over its room's circumradius.
    static let glyphRadius: Double = 0.30
    /// The inner radius of a dark target's star over its room's circumradius.
    static let starInner: Double = 0.12
    /// The thickness of a beacon prism over its room's circumradius.
    static let glyphThickness: Double = 0.05
    /// The height of a beacon prism's centre above the floor top, over its room's circumradius.
    static let glyphLift: Double = 0.40
    /// The gap between a beacon prism and its marks, over its room's circumradius.
    static let markGap: Double = 0.01
    /// The radius of a beacon mark over its room's circumradius.
    static let markRadius: Double = 0.05
    /// The spacing of beacon marks along x over its room's circumradius.
    static let markPitch: Double = 0.14
    /// The radius of a clash bar, world units.
    static let clashRadius: Double = 0.03
    /// The height of a clash bar above the higher floor top, world units.
    static let clashLift: Double = 0.30
    /// The rise of each further clash bar, world units.
    static let clashStep: Double = 0.01

    /// The rooms of `level` in chamber order (research D1): chamber 0 at the origin with circumradius 4.0; each child
    /// j of c of chamber k at 0.5 R toward φ = π/2 + 2π j ÷ c (plan point (cos φ, −sin φ)), circumradius 0.38 R,
    /// depth d + 1; floors bottom 0.14 d, top bottom + 0.10.
    ///
    /// Range: a checked level (every parent an earlier chamber). Cost: O(chambers²). Deterministic.
    public static func layout(_ level: ColorVaultsLevel) -> [VaultRoom] {
        let count: Int = level.chamberCount
        guard count > 0 else { return [] }
        var xs: [Double] = Array(repeating: 0, count: count)
        var zs: [Double] = Array(repeating: 0, count: count)
        var radii: [Double] = Array(repeating: vaultRadius, count: count)
        var depths: [Int] = Array(repeating: 0, count: count)
        for chamber in 0..<count {
            var children: [Int] = []
            for child in 1..<max(count, 1) where level.parents[child] == chamber { children.append(child) }
            let c: Int = children.count
            for (j, child) in children.enumerated() {
                let phi: Double = Double.pi / 2 + 2 * Double.pi * Double(j) / Double(c)
                let offset: Double = childOffset * radii[chamber]
                xs[child] = xs[chamber] + offset * cos(phi)
                zs[child] = zs[chamber] - offset * sin(phi)
                radii[child] = childShare * radii[chamber]
                depths[child] = depths[chamber] + 1
            }
        }
        var rooms: [VaultRoom] = []
        rooms.reserveCapacity(count)
        for chamber in 0..<count {
            let bottom: Double = floorStep * Double(depths[chamber])
            rooms.append(VaultRoom(chamber: chamber, x: xs[chamber], z: zs[chamber], radius: radii[chamber],
                                   depth: depths[chamber], bottom: bottom, top: bottom + floorThickness))
        }
        return rooms
    }

    /// The outline angle of hue `hue` on a gate wheel: π/2 − 2π hue ÷ 12 (hue 0 north, hues clockwise seen from
    /// above; laying flat maps outline (u, v) to world (u, ·, −v)).
    ///
    /// Range: any integer (0 … 11 for a hue). Cost: O(1). Deterministic.
    public static func hueAngle(_ hue: Int) -> Double {
        Double.pi / 2 - 2 * Double.pi * Double(hue) / Double(tileCount)
    }

    /// The scene of `level` at `setting` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `setting` a board of the level (validated in the order of research D5). Deterministic.
    /// Cost: O(chambers · (12 · arc steps + sphere or bevel segments²) + lit · Q · tube sides + targets · sphere
    /// segments² + clashes · capsule segments²) per detail row tried (at most 4), plus one validation pass per mesh
    /// and one readout.
    /// - Throws: `.tier` or `.setting` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: ColorVaultsLevel, setting: VaultSetting,
                               tier: Int) throws(ColorVaultsSceneError) -> VaultSceneSnapshot {
        var cache: VaultSceneCache = VaultSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier)
    }

    /// The scene as `compile(_:setting:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// step-down and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: ColorVaultsLevel, setting: VaultSetting, tier: Int,
                        budget: FamilyBudget) throws(ColorVaultsSceneError) -> VaultSceneSnapshot {
        var cache: VaultSceneCache = VaultSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: VaultSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D5: the tier, then the board test with its first failing reason.
    ///
    /// Cost: O(chambers + pinned). Deterministic. - Throws: the first refused input.
    static func validate(_ level: ColorVaultsLevel, setting: VaultSetting,
                         tier: Int) throws(ColorVaultsSceneError) {
        guard tier >= 0, tier < VaultSceneDetail.table.count else { throw .tier(tier) }
        if let reason = boardReason(level, setting: setting) { throw .setting(reason: reason) }
    }

    /// The first reason `setting` is not a board of `level` (research D5), or nil when it is one: "shifts count",
    /// "shift 0", then per chamber in index order "shift <k>", then per pinned gate in order "pinned <k>". The four
    /// checks are exactly `ColorVaultsPuzzle.isBoard` split by reason.
    ///
    /// Cost: O(chambers + pinned). Deterministic.
    static func boardReason(_ level: ColorVaultsLevel, setting: VaultSetting) -> String? {
        let shifts: [Int] = setting.shifts
        guard shifts.count == level.parents.count else { return "shifts count" }
        guard shifts.first == 0 else { return "shift 0" }
        for (chamber, shift) in shifts.enumerated() where shift < 0 || shift >= ColorVaultsField.domainSize {
            return "shift \(chamber)"
        }
        for gate in level.pinned where shifts[gate] != level.shifts[gate] {
            return "pinned \(gate)"
        }
        return nil
    }

    // MARK: Geometry

    /// The mesh of the vault: per chamber in chamber order its hexagonal floor prism, merged. Not validated here
    /// (its part is).
    ///
    /// Range: the rooms of a checked level. Cost: O(chambers). Deterministic. - Throws: `MeshError`.
    static func vaultMesh(_ rooms: [VaultRoom]) throws(MeshError) -> Mesh {
        var floors: [Mesh] = []
        floors.reserveCapacity(rooms.count)
        for room in rooms {
            let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: room.radius, count: 6), samples: 1,
                                                        from: Double.pi / 2)
            floors.append(try Mesh.flatPrism(outline: outline, depth: floorThickness,
                                             centre: Vec3(room.x, room.bottom + floorThickness / 2, room.z)))
        }
        return try Mesh.merged(floors)
    }

    /// The tile heights of gate `gate`: tile i is 0.18 r when hue i lies on the gate's filter arc
    /// (`HueStep.isOnArc(from:width:)`), else 0.06 r.
    ///
    /// Range: a gate 1 ..< n of a checked level and its room's radius. Cost: O(12). Deterministic.
    static func tileHeights(_ level: ColorVaultsLevel, gate: Int, radius: Double) -> [Double] {
        let start: HueStep = HueStep(wrapping: level.filterStarts[gate])
        let width: Int = level.filterWidths[gate]
        var heights: [Double] = []
        heights.reserveCapacity(tileCount)
        for hue in 0..<tileCount {
            let onArc: Bool = HueStep(wrapping: hue).isOnArc(from: start, width: width)
            heights.append(onArc ? filterHeight * radius : openHeight * radius)
        }
        return heights
    }

    /// The mesh of gate `gate` with its chamber showing hue `hue`: the ring of 12 tiles, then the pointer on the
    /// hue's tile, merged. Not validated here (its part is).
    ///
    /// Range: a gate 1 ..< n of a checked level, its room and a hue 0 … 11. Cost: O(12 · arc steps + sphere or bevel
    /// segments²). Deterministic. - Throws: `MeshError`.
    static func gateMesh(_ level: ColorVaultsLevel, gate: Int, hue: Int, room: VaultRoom,
                         detail: VaultSceneDetail) throws(MeshError) -> Mesh {
        let r: Double = room.radius
        let heights: [Double] = tileHeights(level, gate: gate, radius: r)
        let ring: Mesh = try Mesh.sectorRing(around: Vec3(room.x, room.bottom, room.z), inner: ringInner * r,
                                             outer: ringOuter * r, heights: heights, share: tileShare, firstSpoke: 0,
                                             steps: detail.arcSteps)
        let phi: Double = hueAngle(hue)
        let tile: Double = heights[((hue % tileCount) + tileCount) % tileCount]
        let centre: Vec3 = Vec3(room.x + pointerRing * r * cos(phi), room.bottom + tile + pointerLift * r,
                                room.z - pointerRing * r * sin(phi))
        let pointer: Mesh = try Mesh.dialMark(at: centre, adjustable: !level.pinned.contains(gate),
                                              radius: pointerRadius * r, cubeSize: pointerCube * r,
                                              cubeBevel: pointerBevel * r, sphereSegments: detail.sphereSegments,
                                              bevelSegments: detail.bevelSegments)
        return try Mesh.merged([ring, pointer])
    }

    /// The path of the light tube into chamber `chamber`: the Q + 1 points `position(segment: 0, t: q ÷ Q)` of the
    /// `CubicBezierChain` P0, P0 + (0, H, 0), P3 + (0, H, 0), P3 (see the file header).
    ///
    /// Range: an inner chamber of a checked level and its rooms; `samples` ≥ 1. Cost: O(samples). Deterministic.
    /// - Throws: the chain's `MeshError` (cannot fire: four finite points).
    static func lightPath(_ level: ColorVaultsLevel, chamber: Int, rooms: [VaultRoom],
                          samples: Int) throws(MeshError) -> [Vec3] {
        let parent: VaultRoom = rooms[level.parents[chamber]]
        let room: VaultRoom = rooms[chamber]
        let dx: Double = room.x - parent.x
        let dz: Double = room.z - parent.z
        let distance: Double = (dx * dx + dz * dz).squareRoot()
        let ux: Double = dx / distance
        let uz: Double = dz / distance
        let start: Vec3 = Vec3(parent.x + tubeStart * parent.radius * ux, parent.top + tubeLift,
                               parent.z + tubeStart * parent.radius * uz)
        let end: Vec3 = Vec3(room.x, room.top + tubeLift, room.z)
        let lift: Vec3 = Vec3(0, archBase + archScale * distance, 0)
        let chain: CubicBezierChain = try CubicBezierChain(points: [start, start + lift, end + lift, end],
                                                           closed: false)
        var path: [Vec3] = []
        path.reserveCapacity(samples + 1)
        for q in 0...samples {
            path.append(chain.position(segment: 0, t: Double(q) / Double(samples)))
        }
        return path
    }

    /// The mesh of the lights: per lit inner chamber in chamber order its capped tube of radius 0.06 r, merged. Not
    /// validated here (its part is).
    ///
    /// Range: a checked level, its rooms and at least one lit inner chamber. Cost: O(lit · Q · tube sides).
    /// Deterministic. - Throws: `MeshError` (`.invalidInput` from the merge for no lit chamber).
    static func lightsMesh(_ level: ColorVaultsLevel, lit: [Int], rooms: [VaultRoom],
                           detail: VaultSceneDetail) throws(MeshError) -> Mesh {
        var tubes: [Mesh] = []
        tubes.reserveCapacity(lit.count)
        for chamber in lit {
            let path: [Vec3] = try lightPath(level, chamber: chamber, rooms: rooms, samples: detail.pathSamples)
            tubes.append(try Mesh.tube(path: path, radius: tubeRadius * rooms[chamber].radius,
                                       sides: detail.tubeSides, caps: true, closed: false))
        }
        return try Mesh.merged(tubes)
    }

    /// The beacon outline of stored target `target` at circumradius `radius`: the dark star for 12, else the glyph
    /// shape of `HueStep(wrapping: target).glyph` (circle 12-gon from π/2, triangle from π/2, square from π/4,
    /// diamond from π/2), with its mark count (0 for the star).
    ///
    /// Range: a stored target 0 … 12 and a positive radius. Cost: O(12). Deterministic. - Throws: `polar`'s
    /// `MeshError` (cannot fire: positive radii).
    static func beaconOutline(target: Int, radius: Double) throws(MeshError) -> (outline: [Vec2], marks: Int) {
        if target == ColorVaultsLevel.darkTarget {
            var radii: [Double] = []
            radii.reserveCapacity(8)
            for _ in 0..<4 {
                radii.append(glyphRadius * radius)
                radii.append(starInner * radius)
            }
            return (try MeshOutline.polar(radii: radii, samples: 1, from: Double.pi / 2), 0)
        }
        let glyph: HueGlyph = HueStep(wrapping: target).glyph
        let circumradius: Double = glyphRadius * radius
        let outline: [Vec2]
        switch glyph.shape {
        case 0:
            outline = try MeshOutline.polar(radii: Array(repeating: circumradius, count: 12), samples: 1,
                                            from: Double.pi / 2)
        case 1:
            outline = try MeshOutline.polar(radii: Array(repeating: circumradius, count: 3), samples: 1,
                                            from: Double.pi / 2)
        case 2:
            outline = try MeshOutline.polar(radii: Array(repeating: circumradius, count: 4), samples: 1,
                                            from: Double.pi / 4)
        default:
            outline = try MeshOutline.polar(radii: Array(repeating: circumradius, count: 4), samples: 1,
                                            from: Double.pi / 2)
        }
        return (outline, glyph.marks)
    }

    /// The mesh of the targets: per targeted inner chamber in chamber order its beacon prism and marks, merged. Not
    /// validated here (its part is).
    ///
    /// Range: a checked level (at least one inner target) and its rooms. Cost: O(targets · sphere segments²).
    /// Deterministic. - Throws: `MeshError` (`.invalidInput` from the merge for a level without inner targets).
    static func targetsMesh(_ level: ColorVaultsLevel, rooms: [VaultRoom],
                            detail: VaultSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for chamber in 1..<max(level.chamberCount, 1) {
            let target: VaultTarget = level.target(of: chamber)
            guard target != .none else { continue }
            let room: VaultRoom = rooms[chamber]
            let r: Double = room.radius
            let beacon: (outline: [Vec2], marks: Int) = try beaconOutline(target: target.stored, radius: r)
            let y: Double = room.top + glyphLift * r
            meshes.append(try Mesh.flatPrism(outline: beacon.outline, depth: glyphThickness * r,
                                             centre: Vec3(room.x, y, room.z)))
            let markY: Double = room.top + glyphLift * r + glyphThickness * r / 2 + markGap * r + markRadius * r
            for m in 0..<beacon.marks {
                let x: Double = room.x + (Double(m) - Double(beacon.marks - 1) / 2) * markPitch * r
                meshes.append(try Mesh.sphere(centre: Vec3(x, markY, room.z), radius: markRadius * r,
                                              segments: detail.sphereSegments))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of the clashes: per clashing wall [a, b] (index i) a capsule of radius 0.03 between the two room
    /// centres at y = max(top_a, top_b) + 0.30 + 0.01 i, merged. Not validated here (its part is).
    ///
    /// Range: walls of the level (two distinct rooms each) and at least one. Cost: O(walls · capsule segments²).
    /// Deterministic. - Throws: `MeshError` (`.invalidInput` from the merge for no wall).
    static func clashesMesh(_ clashes: [[Int]], rooms: [VaultRoom],
                            detail: VaultSceneDetail) throws(MeshError) -> Mesh {
        var bars: [Mesh] = []
        bars.reserveCapacity(clashes.count)
        for (index, wall) in clashes.enumerated() {
            guard wall.count == 2, wall[0] >= 0, wall[0] < rooms.count, wall[1] >= 0, wall[1] < rooms.count else {
                throw .invalidInput("clash \(index) names no wall")
            }
            let a: VaultRoom = rooms[wall[0]]
            let b: VaultRoom = rooms[wall[1]]
            let y: Double = max(a.top, b.top) + clashLift + clashStep * Double(index)
            bars.append(try Mesh.capsule(from: Vec3(a.x, y, a.z), to: Vec3(b.x, y, b.z), radius: clashRadius,
                                         segments: detail.capsuleSegments))
        }
        return try Mesh.merged(bars)
    }

    // MARK: Parts

    /// The colour role of a part kind (one per kind). Cost: O(1). Deterministic.
    static func role(_ kind: VaultPartKind) -> VaultColorRole {
        switch kind {
        case .vault: return .vault
        case .gate: return .gate
        case .lights: return .light
        case .targets: return .target
        case .clashes: return .clash
        }
    }

    /// The closed mesh of part `kind` with index `index` that `make` builds, validated under the name
    /// "<kind> <index>".
    ///
    /// Cost: the build plus one validation pass. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", …)`.
    static func closedMesh(_ kind: VaultPartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(ColorVaultsSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: ColorVaultsSceneError.self, make)
    }

    // MARK: Records

    /// The records of `level` at `setting` (research D3): chambers, gates, lit inner chambers, targets, the
    /// judgement's clashing walls and the judgement text.
    ///
    /// Range: a board of the level. Cost: O(chambers²). Deterministic.
    static func records(_ level: ColorVaultsLevel, setting: VaultSetting) -> VaultRecords {
        let readout: VaultReadout = ColorVaultsField.readout(level, setting)
        var chambers: [VaultChamberRecord] = []
        chambers.reserveCapacity(readout.chambers.count)
        for (index, chamber) in readout.chambers.enumerated() {
            chambers.append(VaultChamberRecord(chamber: index, parent: chamber.parent, depth: chamber.depth,
                                               hue: chamber.hue.rawValue, lit: chamber.isLit))
        }
        var gates: [VaultGateRecord] = []
        gates.reserveCapacity(readout.gates.count)
        for gate in readout.gates {
            let shown: VaultChamberReadout = readout.chambers[gate.chamber]
            let parentLit: Bool = shown.parent.map { (parent: Int) -> Bool in readout.chambers[parent].isLit } ?? false
            let onArc: Bool = shown.hue.isOnArc(from: HueStep(wrapping: gate.filterStart), width: gate.filterWidth)
            gates.append(VaultGateRecord(gate: gate.chamber, shift: gate.shift, filterStart: gate.filterStart,
                                         filterWidth: gate.filterWidth, pinned: gate.isPinned,
                                         blocked: parentLit && onArc))
        }
        let light: [Bool] = ColorVaultsField.lit(level, setting)
        var lights: [Int] = []
        for chamber in 1..<max(light.count, 1) where light[chamber] { lights.append(chamber) }
        var targets: [VaultTargetRecord] = []
        for chamber in 1..<max(level.chamberCount, 1) {
            let target: VaultTarget = level.target(of: chamber)
            guard target != .none else { continue }
            targets.append(VaultTargetRecord(chamber: chamber, target: target.stored,
                                             holds: readout.chambers[chamber].targetHolds == true))
        }
        let judgement: VaultJudgement = ColorVaultsField.judge(level, setting)
        let clashes: [[Int]]
        switch judgement {
        case .solved:
            clashes = []
        case let .unmatched(_, _, walls):
            clashes = walls
        case .impossible:
            if case let .unmatched(_, _, walls) = ColorVaultsField.physicalJudge(level, setting) {
                clashes = walls
            } else {
                clashes = []
            }
        }
        return VaultRecords(chambers: chambers, gates: gates, lights: lights, targets: targets, clashes: clashes,
                            judgement: judgement.canonicalText)
    }

    /// `values` as decimal integers joined by `separator`. Cost: O(count). Deterministic.
    static func joined(_ values: [Int], separator: String) -> String {
        var texts: [String] = []
        texts.reserveCapacity(values.count)
        for value in values { texts.append(String(value)) }
        return texts.joined(separator: separator)
    }

    /// The vault part's records text: the chamber records joined by ";". Cost: O(chambers). Deterministic.
    static func vaultText(_ chambers: [VaultChamberRecord]) -> String {
        var texts: [String] = []
        texts.reserveCapacity(chambers.count)
        for record in chambers { texts.append(record.text) }
        return texts.joined(separator: ";")
    }

    /// The targets part's records text: the target records joined by ";". Cost: O(targets). Deterministic.
    static func targetsText(_ targets: [VaultTargetRecord]) -> String {
        var texts: [String] = []
        texts.reserveCapacity(targets.count)
        for record in targets { texts.append(record.text) }
        return texts.joined(separator: ";")
    }

    /// The clashes part's records text: "<a>-<b>" joined by ",". Cost: O(walls). Deterministic.
    static func clashesText(_ clashes: [[Int]]) -> String {
        var texts: [String] = []
        texts.reserveCapacity(clashes.count)
        for wall in clashes { texts.append(joined(wall, separator: "-")) }
        return texts.joined(separator: ",")
    }
}

/// The records of one (level, setting), read from the field once per snapshot (research D3).
///
/// Cost: O(chambers) to hold. Deterministic.
struct VaultRecords: Sendable, Equatable {
    /// One record per chamber in chamber order.
    let chambers: [VaultChamberRecord]
    /// One record per gate 1 … n − 1.
    let gates: [VaultGateRecord]
    /// The lit inner chambers in chamber order.
    let lights: [Int]
    /// One record per targeted inner chamber.
    let targets: [VaultTargetRecord]
    /// The judgement's clashing walls (physical on a certified level).
    let clashes: [[Int]]
    /// The judgement text.
    let judgement: String
}

/// One room of the nested layout (research D1): its chamber, plan centre, circumradius, depth and floor span.
///
/// Range: `chamber` 0 ..< n; `radius` 4.0 · 0.38^depth; `depth` 0 … 3; `bottom` 0.14 · depth; `top` bottom + 0.10;
/// `x` within ±3.464102 and `z` within ±4.0 (inside chamber 0's hexagon). Cost: O(1). Deterministic.
public struct VaultRoom: Sendable, Equatable {
    /// The chamber index, 0 ..< n.
    public let chamber: Int
    /// The x of the room's centre, world units.
    public let x: Double
    /// The z of the room's centre, world units (north is −z).
    public let z: Double
    /// The room's circumradius, world units.
    public let radius: Double
    /// The room's depth: the walls between it and the outer vault.
    public let depth: Int
    /// The y of the room's floor bottom.
    public let bottom: Double
    /// The y of the room's floor top.
    public let top: Double

    /// A room; values are not checked (only `ColorVaultsSceneCompiler.layout(_:)` builds rooms). Cost: O(1).
    init(chamber: Int, x: Double, z: Double, radius: Double, depth: Int, bottom: Double, top: Double) {
        self.chamber = chamber
        self.x = x
        self.z = z
        self.radius = radius
        self.depth = depth
        self.bottom = bottom
        self.top = top
    }
}

/// A per-level cache of scene meshes (research D6, FR-R03G1604-010): the vault and targets meshes once per detail
/// row; each gate mesh once per (row, gate, hue of its chamber), at most 256 gate meshes per row with the oldest
/// dropped first. The lights and clashes parts are built for every snapshot and every record is read from the field
/// per snapshot, so a turn rebuilds only the gate meshes of keys not seen before (the turned gate's subtree), the
/// lights and the clashes.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 vault and targets meshes plus at most 256 gate meshes
/// per row (at most 132 reachable). Deterministic: every snapshot equals `ColorVaultsSceneCompiler.compile` for the
/// same inputs, bit for bit.
public struct VaultSceneCache: Sendable {
    /// The setting-independent meshes of one detail row.
    struct LevelEntry: Sendable {
        /// The vault mesh (validated closed).
        let vault: Mesh
        /// The targets mesh (validated closed).
        let targets: Mesh
    }

    /// The key of one cached gate mesh: detail row, gate and the hue its chamber shows.
    struct GateKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The gate (its chamber), 1 ..< n.
        let gate: Int
        /// The hue of the gate's chamber, 0 … 11.
        let hue: Int
    }

    /// The most gate meshes kept per detail row by the public init (research D6).
    static let gateCapacity: Int = 256

    /// The cached level.
    let level: ColorVaultsLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The level's rooms (`ColorVaultsSceneCompiler.layout(_:)`).
    let rooms: [VaultRoom]
    /// The most gate meshes kept per detail row.
    let gateCap: Int
    /// The setting-independent meshes per detail row.
    var levelMeshes: [Int: LevelEntry] = [:]
    /// The gate meshes per key.
    var gateMeshes: [GateKey: Mesh] = [:]
    /// Per detail row, the cached gate keys in insertion order (oldest first).
    var gateOrder: [Int: [GateKey]] = [:]

    /// How many times the vault and targets meshes of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many gate meshes were built (once per (row, gate, hue) while cached). Cost: O(1).
    public private(set) var gateBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint and rooms, keeping at most 256 gate meshes per row.
    /// Cost: O(level size) for the fingerprint and O(chambers²) for the layout. Deterministic.
    public init(level: ColorVaultsLevel) {
        self.init(level: level, gateCap: Self.gateCapacity)
    }

    /// An empty cache for `level` keeping at most `gateCap` gate meshes per row (the eviction test seam; values below
    /// 1 keep 1). Cost: as the public init. Deterministic.
    init(level: ColorVaultsLevel, gateCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.rooms = ColorVaultsSceneCompiler.layout(level)
        self.gateCap = max(gateCap, 1)
    }

    /// The number of gate meshes cached for detail row `row` (at most the cap). Cost: O(1).
    func cachedGateCount(row: Int) -> Int {
        gateOrder[row]?.count ?? 0
    }

    /// The scene at `setting` and quality `tier`, reusing cached meshes.
    ///
    /// Range, refusals and determinism as `ColorVaultsSceneCompiler.compile`; the result equals it. Cost: the lights
    /// and clashes parts, the meshes of a row or key not seen before, the readout, the records, the bounds pass and
    /// one batch plan per row tried. - Throws: as `ColorVaultsSceneCompiler.compile`.
    public mutating func snapshot(setting: VaultSetting,
                                  tier: Int) throws(ColorVaultsSceneError) -> VaultSceneSnapshot {
        try ColorVaultsSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(ColorVaultsSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(setting: VaultSetting, tier: Int,
                           budget: FamilyBudget) throws(ColorVaultsSceneError) -> VaultSceneSnapshot {
        try ColorVaultsSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder or a plan error other than over-budget;
    /// `.budget` when row 3 does not fit.
    mutating func planned(setting: VaultSetting, tier: Int,
                          budget: FamilyBudget) throws(ColorVaultsSceneError) -> VaultSceneSnapshot {
        let records: VaultRecords = ColorVaultsSceneCompiler.records(level, setting: setting)
        let fitted: (row: Int, parts: [VaultScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: VaultSceneDetail.table.count, budget: budget,
            as: ColorVaultsSceneError.self, mesh: { (part: VaultScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(ColorVaultsSceneError) -> [VaultScenePart] in
            try rowParts(row: row, records: records)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return VaultSceneSnapshot(levelFingerprint: fingerprint, setting: setting, tier: tier,
                                  detailTier: fitted.row, parts: fitted.parts, chambers: records.chambers,
                                  gates: records.gates, lights: records.lights, targets: records.targets,
                                  clashes: records.clashes, judgement: records.judgement,
                                  vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                  boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of detail row `row` in scene order: vault, gates 1 … n − 1, lights (when an inner chamber is lit),
    /// targets, clashes (when a wall clashes).
    ///
    /// Cost: the lights and clashes parts plus any mesh of the row not cached yet. Deterministic.
    /// - Throws: `.mesh` from a builder.
    mutating func rowParts(row: Int, records: VaultRecords) throws(ColorVaultsSceneError) -> [VaultScenePart] {
        let detail: VaultSceneDetail = VaultSceneDetail.table[row]
        let fixed: LevelEntry = try levelEntry(detail)
        var parts: [VaultScenePart] = []
        parts.reserveCapacity(records.gates.count + 4)
        parts.append(VaultScenePart(kind: .vault, index: 0, role: ColorVaultsSceneCompiler.role(.vault),
                                    mesh: fixed.vault,
                                    records: ColorVaultsSceneCompiler.vaultText(records.chambers)))
        for gate in records.gates {
            let hue: Int = records.chambers[gate.gate].hue
            let mesh: Mesh = try gateEntry(gate: gate.gate, hue: hue, detail: detail)
            parts.append(VaultScenePart(kind: .gate, index: gate.gate, role: ColorVaultsSceneCompiler.role(.gate),
                                        mesh: mesh, records: gate.text))
        }
        if !records.lights.isEmpty {
            let level: ColorVaultsLevel = level
            let rooms: [VaultRoom] = rooms
            let mesh: Mesh = try ColorVaultsSceneCompiler.closedMesh(.lights, index: 0) {
                () throws(MeshError) -> Mesh in
                try ColorVaultsSceneCompiler.lightsMesh(level, lit: records.lights, rooms: rooms, detail: detail)
            }
            parts.append(VaultScenePart(kind: .lights, index: 0, role: ColorVaultsSceneCompiler.role(.lights),
                                        mesh: mesh,
                                        records: ColorVaultsSceneCompiler.joined(records.lights, separator: ",")))
        }
        parts.append(VaultScenePart(kind: .targets, index: 0, role: ColorVaultsSceneCompiler.role(.targets),
                                    mesh: fixed.targets,
                                    records: ColorVaultsSceneCompiler.targetsText(records.targets)))
        if !records.clashes.isEmpty {
            let rooms: [VaultRoom] = rooms
            let mesh: Mesh = try ColorVaultsSceneCompiler.closedMesh(.clashes, index: 0) {
                () throws(MeshError) -> Mesh in
                try ColorVaultsSceneCompiler.clashesMesh(records.clashes, rooms: rooms, detail: detail)
            }
            parts.append(VaultScenePart(kind: .clashes, index: 0, role: ColorVaultsSceneCompiler.role(.clashes),
                                        mesh: mesh, records: ColorVaultsSceneCompiler.clashesText(records.clashes)))
        }
        return parts
    }

    /// The cached or newly built mesh of gate `gate` with its chamber showing `hue` on `detail`'s row.
    ///
    /// Cost: a build only when the key is not cached; O(cap) to drop the oldest. Deterministic.
    /// - Throws: `.mesh(part: "gate <gate>", …)` from the gate builder or its validation.
    mutating func gateEntry(gate: Int, hue: Int, detail: VaultSceneDetail) throws(ColorVaultsSceneError) -> Mesh {
        let key: GateKey = GateKey(row: detail.tier, gate: gate, hue: hue)
        if let mesh = gateMeshes[key] { return mesh }
        let level: ColorVaultsLevel = level
        let room: VaultRoom = rooms[gate]
        let mesh: Mesh = try ColorVaultsSceneCompiler.closedMesh(.gate, index: gate) { () throws(MeshError) -> Mesh in
            try ColorVaultsSceneCompiler.gateMesh(level, gate: gate, hue: hue, room: room, detail: detail)
        }
        var order: [GateKey] = gateOrder[detail.tier] ?? []
        while order.count >= gateCap {
            let oldest: GateKey = order.removeFirst()
            gateMeshes[oldest] = nil
        }
        order.append(key)
        gateOrder[detail.tier] = order
        gateMeshes[key] = mesh
        gateBuilds += 1
        return mesh
    }

    /// The cached or newly built setting-independent meshes of `detail`'s row: vault and targets.
    ///
    /// Cost: a build only the first time a row is used. Deterministic.
    /// - Throws: `.mesh(part: "vault 0" or "targets 0", …)` from the builders or their validation.
    mutating func levelEntry(_ detail: VaultSceneDetail) throws(ColorVaultsSceneError) -> LevelEntry {
        if let entry = levelMeshes[detail.tier] { return entry }
        let level: ColorVaultsLevel = level
        let rooms: [VaultRoom] = rooms
        let vault: Mesh = try ColorVaultsSceneCompiler.closedMesh(.vault, index: 0) { () throws(MeshError) -> Mesh in
            try ColorVaultsSceneCompiler.vaultMesh(rooms)
        }
        let targets: Mesh = try ColorVaultsSceneCompiler.closedMesh(.targets, index: 0) {
            () throws(MeshError) -> Mesh in
            try ColorVaultsSceneCompiler.targetsMesh(level, rooms: rooms, detail: detail)
        }
        let entry: LevelEntry = LevelEntry(vault: vault, targets: targets)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
