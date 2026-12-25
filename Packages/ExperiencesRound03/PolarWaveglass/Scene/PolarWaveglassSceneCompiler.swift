// PolarWaveglassSceneCompiler — feature R03-G09-04 T-R03G0904-009, 011, 013, 015 (agent A) (FR-R03G0904-001 … 012;
// spec clarifications 1 … 4; research D1 … D7; contract specs/r03-g09-04-procedural-geometry-scene-compiler/
// contracts/scene.md). The pure scene compiler of Polar Waveglass and its per-level cache.
//
// Validation order (research D6): tier (0 … 3, `.tier`); then `PolarWaveglassPuzzle(level:).isBoard`, refused as
// `.setting(reason:)` with the first failing check: "petals count", "amplitude count", "twist count" (a list of
// another length than the lenses), then per lens in index order "petals <i>" (not in its allowed list),
// "amplitude <i>" (not in its allowed list), "twist <i>" (outside 0 … 23, or a fixed twist moved). The first bad value
// throws before any mesh is built, so the picture never shows a state the play could not hold.
//
// World mapping (research D2): one radius unit is 1/64 world unit; the disk lies in the plane z = 0 facing +z,
// centred on the origin; spoke j points at 2π · j ÷ 24 counter-clockwise from +x. R = (base + 16 · Σ largest allowed
// amplitude) ÷ 64; lens i of L at (0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0).
//
// Parts (spec clarification 2, research D3), each one closed world-space mesh drawn with the identity model matrix:
// - frame 0: a hub sphere of radius 0.10 at (0, 0, 0.10), then per spoke a capsule of radius 0.02 from radius R + 0.25
//   to R + 0.45 on the spoke at z = 0;
// - disk 0: `MeshOutline.polar(radii: radii ÷ 64, samples: n)` extruded with caps at depth 0.10 (z −0.05 … 0.05);
// - rim 0: a closed tube of radius 0.035 along the same outline at z = 0.05, then per crest (ascending) a sphere of
//   radius 0.08 at the crest's spoke point at z = 0.12;
// - lens i: at its hub a centre (a sphere of radius 0.10 when the twist turns, else a bevelled 0.18 cube, bevel 0.03);
//   a pointer, a capsule of radius 0.03 from the hub 0.28 towards 2π · twist ÷ 24; `petals` marks on a ring of 0.22
//   at π ÷ 2 + π · k ÷ 3; `amplitude` marks at y − 0.38 − 0.10 k (marks are spheres of radius 0.04 when the dial
//   turns, else bevelled 0.07 cubes, bevel 0.015), all at z = 0;
// - gates 0: per gate a capsule of radius 0.035 on its spoke at z = 0.14 from radius c − h to c + h, c = (lo + hi) ÷
//   128, h = max((hi − lo) ÷ 128, 0.06);
// - shards 0 (only when the level has a shard): per shard `MeshOutline.annularSector(inner: max(c − w, 0), outer:
//   c + w, from: 2π s ÷ 24, to: 2π (s + 1) ÷ 24, steps: n)`, c = (lo + hi) ÷ 128, w = max((hi − lo) ÷ 128, 0.03),
//   extruded with caps at depth 0.04 and moved to z = 0.09 + 0.0005 · shard.
// Shapes merged into one part never share a position (research D3), so the validation's weld by position cannot join
// two of them. Nothing is dropped on a coarser row. Every part is built through `SceneMeshBuild.closed`
// (`.mesh(part: "<kind> <index>", reason:)`).
//
// Budget (research D5): `SceneRowPlan.firstFitting` from the requested tier over the 4 detail rows against
// `FamilyBudget.round3(.waveMathematics, tier:)`; past row 3 `.budget(tier:vertices:)`. Bounds:
// `MeshBounds.sphere(enclosing:)` of every part mesh. Digest (research D4): `StableHash.sha256Hex` of
// "pw-scene 1\n<tier> <detailTier>\n", one line per part and a final judgement line (see
// `PolarSceneSnapshot.digest`), computed when read.
// Cache (research D7, FR-R03G0904-010): frame, gates and shards once per detail row; each lens part per (row, lens,
// petals, amplitude, twist), at most 256 per row (the oldest dropped first); the disk and rim per snapshot; the
// records from the rim per snapshot. `compile` runs a fresh cache and every part comes from the same builders, so a
// cache snapshot equals `compile` bit for bit.
//
// Notes against the contract: the bevel of the 0.07 cube marks is not given by the spec and is chosen as 0.015
// (under half the edge); `PolarWaveglassLevel.certifiedImpossible` is a `Bool`; the frame's digest line carries no
// records (the line ends "<mesh digest> ").
import Foundation
import PolarWaveglassCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Polar Waveglass (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum PolarWaveglassSceneCompiler {
    /// Radius units per world unit: 64 (a power of two, so every radius scales exactly).
    ///
    /// Range: the constant 64. Cost: O(1). Deterministic.
    public static let unitsPerWorld: Double = 64
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .waveMathematics
    /// The spokes of the rim (24).
    static let spokes: Int = PolarWaveglassLevel.spokes
    /// The distance between neighbouring lens hubs along x, and of the hub row below the reach, world units.
    static let hubPitch: Double = 0.9
    /// The radius of the frame's hub sphere, world units.
    static let frameHubRadius: Double = 0.10
    /// The z of the frame's hub centre.
    static let frameHubZ: Double = 0.10
    /// The radius of a frame spoke mark, world units.
    static let spokeMarkRadius: Double = 0.02
    /// How far outside the reach a spoke mark starts, world units.
    static let spokeMarkInner: Double = 0.25
    /// How far outside the reach a spoke mark ends, world units.
    static let spokeMarkOuter: Double = 0.45
    /// The disk's thickness (z −0.05 … 0.05), world units.
    static let diskDepth: Double = 0.10
    /// The radius of the rim tube, world units.
    static let rimTubeRadius: Double = 0.035
    /// The z of the rim tube's path (the disk's front face).
    static let rimTubeZ: Double = 0.05
    /// The radius of a crest bead, world units.
    static let beadRadius: Double = 0.08
    /// The z of a crest bead's centre.
    static let beadZ: Double = 0.12
    /// The radius of an adjustable lens's centre sphere, world units.
    static let lensCentreRadius: Double = 0.10
    /// The edge of a fixed lens's lock cube, world units.
    static let lockSize: Double = 0.18
    /// The bevel radius of a lock cube, world units.
    static let lockBevel: Double = 0.03
    /// The radius of a twist pointer, world units.
    static let pointerRadius: Double = 0.03
    /// The length of a twist pointer from the hub, world units.
    static let pointerLength: Double = 0.28
    /// The radius of the ring the petal marks sit on, world units.
    static let petalRing: Double = 0.22
    /// The radius of a sphere mark (petal or amplitude), world units.
    static let markRadius: Double = 0.04
    /// The edge of a cube mark (petal or amplitude), world units.
    static let markSize: Double = 0.07
    /// The bevel radius of a cube mark, world units (not given by the spec; under half the edge).
    static let markBevel: Double = 0.015
    /// The distance below the hub of the first amplitude mark's centre, world units.
    static let amplitudeTop: Double = 0.38
    /// The spacing of amplitude marks downward, world units.
    static let amplitudePitch: Double = 0.10
    /// The radius of a gate post, world units.
    static let postRadius: Double = 0.035
    /// The z of every gate post's axis.
    static let postZ: Double = 0.14
    /// The smallest half length of a gate post, world units.
    static let postMinimumHalf: Double = 0.06
    /// The thickness of a shard band, world units.
    static let bandDepth: Double = 0.04
    /// The z of shard 0's band centre.
    static let bandZ: Double = 0.09
    /// The z step between consecutive shards' band centres.
    static let bandZStep: Double = 0.0005
    /// The smallest half width of a shard band, world units.
    static let bandMinimumHalf: Double = 0.03

    /// The level's reach R in world units: (base + 16 · Σ over lenses of the largest allowed amplitude) ÷ 64, the
    /// largest radius any setting of the level can reach.
    ///
    /// Range: any level (a valid one gives 1/64 … 511/64 or more for unchecked levels). Cost: O(lenses).
    /// Deterministic.
    public static func reach(_ level: PolarWaveglassLevel) -> Double {
        var sum: Int = 0
        for lens in level.lenses { sum += lens.largestAmplitude }
        return Double(level.base + PolarWaveglassLevel.tableScale * sum) / unitsPerWorld
    }

    /// The hub centre of lens `lens` of `lenses`: (0.9 (lens − (lenses − 1) ÷ 2), −(reach + 0.9), 0).
    ///
    /// Range: any integers and a finite `reach` (a level's lens 0 ..< lenses and `reach(_:)`). Cost: O(1).
    /// Deterministic.
    public static func hubCentre(_ lens: Int, lenses: Int, reach: Double) -> Vec3 {
        Vec3(hubPitch * (Double(lens) - Double(lenses - 1) / 2), -(reach + hubPitch), 0)
    }

    /// The point on spoke `spoke` at `radius` radius units and depth `z`: (r cos a, r sin a, z) with r = radius ÷ 64
    /// and a = 2π · spoke ÷ 24, bit-equal to the outline's spoke point of that radius.
    ///
    /// Range: any integers and a finite `z` (a spoke 0 … 23 and a radius 1 … 511 for a level). Cost: O(1).
    /// Deterministic.
    public static func spokePoint(_ spoke: Int, radius: Int, z: Double) -> Vec3 {
        onSpoke(spoke, distance: Double(radius) / unitsPerWorld, z: z)
    }

    /// The scene of `level` at `setting` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `setting` a board of the level (validated in the order of research D6). Deterministic.
    /// Cost: O(24 · samples · tube sides + (crests + lenses · 11) · sphere segments² + (24 + lenses + gates) ·
    /// capsule segments² + shards · samples) per detail row tried (at most 4), plus one validation pass per mesh and
    /// one readout.
    /// - Throws: `.tier` or `.setting` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: PolarWaveglassLevel, setting: PolarSetting,
                               tier: Int) throws(PolarWaveglassSceneError) -> PolarSceneSnapshot {
        var cache: PolarSceneCache = PolarSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier)
    }

    /// The scene as `compile(_:setting:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: PolarWaveglassLevel, setting: PolarSetting, tier: Int,
                        budget: FamilyBudget) throws(PolarWaveglassSceneError) -> PolarSceneSnapshot {
        var cache: PolarSceneCache = PolarSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: PolarSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D6: the tier, then the board test with its first failing reason.
    ///
    /// Cost: O(lenses · |allowed|). Deterministic. - Throws: the first refused input.
    static func validate(_ level: PolarWaveglassLevel, setting: PolarSetting,
                         tier: Int) throws(PolarWaveglassSceneError) {
        guard tier >= 0, tier < PolarSceneDetail.table.count else { throw .tier(tier) }
        guard PolarWaveglassPuzzle(level: level).isBoard(setting) else {
            throw .setting(reason: boardReason(level, setting: setting))
        }
    }

    /// The first reason `setting` is not a board of `level` (research D6): "petals count", "amplitude count",
    /// "twist count", then per lens in index order "petals <i>", "amplitude <i>", "twist <i>"; "board" if none is
    /// found.
    ///
    /// Cost: O(lenses · |allowed|). Deterministic.
    static func boardReason(_ level: PolarWaveglassLevel, setting: PolarSetting) -> String {
        let count: Int = level.lenses.count
        guard setting.petals.count == count else { return "petals count" }
        guard setting.amplitudes.count == count else { return "amplitude count" }
        guard setting.twists.count == count else { return "twist count" }
        for index in 0..<count {
            let lens: PolarWaveglassLevel.Lens = level.lenses[index]
            if !lens.allowedPetals.contains(setting.petals[index]) { return "petals \(index)" }
            if !lens.allowedAmplitudes.contains(setting.amplitudes[index]) { return "amplitude \(index)" }
            let twist: Int = setting.twists[index]
            if twist < 0 || twist >= spokes || (!lens.twistAdjustable && twist != lens.twist) {
                return "twist \(index)"
            }
        }
        return "board"
    }

    // MARK: Places

    /// The point at `distance` world units along spoke `spoke` at depth `z`; the angle 2π · spoke ÷ 24 is the
    /// outline's spoke angle term for term.
    ///
    /// Range: any integer spoke and finite values. Cost: O(1). Deterministic.
    static func onSpoke(_ spoke: Int, distance: Double, z: Double) -> Vec3 {
        let angle: Double = 2 * Double.pi * Double(spoke) / Double(spokes)
        return Vec3(distance * cos(angle), distance * sin(angle), z)
    }

    /// The rim's outline: `MeshOutline.polar(radii: radii ÷ 64, samples: samples)`.
    ///
    /// Range: 24 positive radii, `samples` ≥ 1. Cost: O(24 · samples). Deterministic. - Throws: `MeshError`.
    static func outline(_ radii: [Int], samples: Int) throws(MeshError) -> [Vec2] {
        var scaled: [Double] = []
        scaled.reserveCapacity(radii.count)
        for radius in radii { scaled.append(Double(radius) / unitsPerWorld) }
        return try MeshOutline.polar(radii: scaled, samples: samples)
    }

    // MARK: Geometry

    /// The mesh of the frame: the hub, then one spoke mark per spoke in spoke order, merged. Not validated here (its
    /// part is).
    ///
    /// Range: a checked level. Cost: O(sphere segments² + 24 · capsule segments²). Deterministic.
    /// - Throws: `MeshError`.
    static func frameMesh(_ level: PolarWaveglassLevel, detail: PolarSceneDetail) throws(MeshError) -> Mesh {
        let outer: Double = reach(level)
        var meshes: [Mesh] = []
        meshes.reserveCapacity(spokes + 1)
        meshes.append(try Mesh.sphere(centre: Vec3(0, 0, frameHubZ), radius: frameHubRadius,
                                      segments: detail.sphereSegments))
        for spoke in 0..<spokes {
            let from: Vec3 = onSpoke(spoke, distance: outer + spokeMarkInner, z: 0)
            let to: Vec3 = onSpoke(spoke, distance: outer + spokeMarkOuter, z: 0)
            meshes.append(try Mesh.capsule(from: from, to: to, radius: spokeMarkRadius,
                                           segments: detail.capsuleSegments))
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of the disk: the rim's outline extruded with caps at depth 0.10. Not validated here (its part is).
    ///
    /// Range: 24 positive radii. Cost: O(24 · samples) plus the ear clipping of the caps. Deterministic.
    /// - Throws: `MeshError`.
    static func diskMesh(radii: [Int], detail: PolarSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.extrusion(outline: try outline(radii, samples: detail.samples), depth: diskDepth, caps: true)
    }

    /// The mesh of the rim: the closed tube along the outline at z = 0.05, then one bead per crest in `crests` order,
    /// merged. Not validated here (its part is).
    ///
    /// Range: 24 positive radii; `crests` spokes 0 … 23. Cost: O(24 · samples · tube sides + crests · sphere
    /// segments²). Deterministic. - Throws: `MeshError`.
    static func rimMesh(radii: [Int], crests: [Int], detail: PolarSceneDetail) throws(MeshError) -> Mesh {
        let points: [Vec2] = try outline(radii, samples: detail.samples)
        var path: [Vec3] = []
        path.reserveCapacity(points.count)
        for point in points { path.append(Vec3(point.x, point.y, rimTubeZ)) }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(crests.count + 1)
        meshes.append(try Mesh.tube(path: path, radius: rimTubeRadius, sides: detail.tubeSides, caps: false,
                                    closed: true))
        for crest in crests {
            meshes.append(try Mesh.sphere(centre: spokePoint(crest, radius: radii[crest], z: beadZ),
                                          radius: beadRadius, segments: detail.sphereSegments))
        }
        return try Mesh.merged(meshes)
    }

    /// One dial mark at `centre`: a sphere of radius 0.04 when `adjustable`, else a bevelled 0.07 cube.
    ///
    /// Cost: O(sphere segments² or bevel segments²). Deterministic. - Throws: `MeshError`.
    static func mark(at centre: Vec3, adjustable: Bool, detail: PolarSceneDetail) throws(MeshError) -> Mesh {
        // R03-G10-04: the shared dial mark (bit-identical with the former sphere-or-translated-cube body).
        try Mesh.dialMark(at: centre, adjustable: adjustable, radius: markRadius, cubeSize: markSize,
                          cubeBevel: markBevel, sphereSegments: detail.sphereSegments,
                          bevelSegments: detail.bevelSegments)
    }

    /// The mesh of lens `index` showing (`petals`, `amplitude`, `twist`): centre or lock, pointer, petal marks,
    /// amplitude marks, merged in that order. Not validated here (its part is).
    ///
    /// Range: `index` 0 ..< lenses; `petals` 1 … 6; `amplitude` 1 … 4; `twist` 0 … 23. Cost: O((petals + amplitude
    /// + 1) · sphere segments² + capsule segments²). Deterministic. - Throws: `MeshError`.
    static func lensMesh(_ level: PolarWaveglassLevel, lens index: Int, petals: Int, amplitude: Int, twist: Int,
                         detail: PolarSceneDetail) throws(MeshError) -> Mesh {
        let lens: PolarWaveglassLevel.Lens = level.lenses[index]
        let hub: Vec3 = hubCentre(index, lenses: level.lenses.count, reach: reach(level))
        var meshes: [Mesh] = []
        meshes.reserveCapacity(max(petals, 0) + max(amplitude, 0) + 2)
        if lens.twistAdjustable {
            meshes.append(try Mesh.sphere(centre: hub, radius: lensCentreRadius, segments: detail.sphereSegments))
        } else {
            let lock: Mesh = try Mesh.bevelledBox(size: Vec3(lockSize, lockSize, lockSize), radius: lockBevel,
                                                  segments: detail.bevelSegments)
            meshes.append(lock.translated(by: hub))
        }
        let heading: Double = 2 * Double.pi * Double(twist) / Double(spokes)
        let tip: Vec3 = Vec3(hub.x + pointerLength * cos(heading), hub.y + pointerLength * sin(heading), hub.z)
        meshes.append(try Mesh.capsule(from: hub, to: tip, radius: pointerRadius, segments: detail.capsuleSegments))
        if petals > 0 {
            for k in 0..<petals {
                let angle: Double = Double.pi / 2 + Double.pi * Double(k) / 3
                let centre: Vec3 = Vec3(hub.x + petalRing * cos(angle), hub.y + petalRing * sin(angle), hub.z)
                meshes.append(try mark(at: centre, adjustable: lens.petalsAdjustable, detail: detail))
            }
        }
        if amplitude > 0 {
            for k in 0..<amplitude {
                let centre: Vec3 = Vec3(hub.x, hub.y - amplitudeTop - amplitudePitch * Double(k), hub.z)
                meshes.append(try mark(at: centre, adjustable: lens.amplitudeAdjustable, detail: detail))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of every gate's post, gate order, merged. Not validated here (its part is).
    ///
    /// Range: a checked level (1 … 12 gates on distinct spokes). Cost: O(gates · capsule segments²). Deterministic.
    /// - Throws: `MeshError` (`.invalidInput` from the merge for a level without gates).
    static func gatesMesh(_ level: PolarWaveglassLevel, detail: PolarSceneDetail) throws(MeshError) -> Mesh {
        var posts: [Mesh] = []
        posts.reserveCapacity(level.gates.count)
        for gate in level.gates {
            // R03-G10-04: the shared span (bit-identical: lo ÷ 64 and hi ÷ 64 are exact, and so is every halving).
            let span: ClosedRange<Double> = MinimumSpan.widened(low: Double(gate.lo) / unitsPerWorld,
                                                                high: Double(gate.hi) / unitsPerWorld,
                                                                minimumLength: 2 * postMinimumHalf)
            posts.append(try Mesh.capsule(from: onSpoke(gate.spoke, distance: span.lowerBound, z: postZ),
                                          to: onSpoke(gate.spoke, distance: span.upperBound, z: postZ),
                                          radius: postRadius, segments: detail.capsuleSegments))
        }
        return try Mesh.merged(posts)
    }

    /// The mesh of every shard's band, shard order, merged. Not validated here (its part is).
    ///
    /// Range: a checked level with at least one shard. Cost: O(shards · samples) plus the caps' ear clipping.
    /// Deterministic. - Throws: `MeshError` (`.invalidInput` from the merge for a level without shards).
    static func shardsMesh(_ level: PolarWaveglassLevel, detail: PolarSceneDetail) throws(MeshError) -> Mesh {
        var bands: [Mesh] = []
        bands.reserveCapacity(level.shards.count)
        for (index, shard) in level.shards.enumerated() {
            // R03-G10-04: the shared span, as for the gates.
            let span: ClosedRange<Double> = MinimumSpan.widened(low: Double(shard.lo) / unitsPerWorld,
                                                                high: Double(shard.hi) / unitsPerWorld,
                                                                minimumLength: 2 * bandMinimumHalf)
            let from: Double = 2 * Double.pi * Double(shard.sector) / Double(spokes)
            let to: Double = 2 * Double.pi * Double(shard.sector + 1) / Double(spokes)
            let points: [Vec2] = try MeshOutline.annularSector(inner: max(span.lowerBound, 0), outer: span.upperBound,
                                                               from: from, to: to, steps: detail.samples)
            let band: Mesh = try Mesh.extrusion(outline: points, depth: bandDepth, caps: true)
            bands.append(band.translated(by: Vec3(0, 0, bandZ + bandZStep * Double(index))))
        }
        return try Mesh.merged(bands)
    }

    // MARK: Parts

    /// The colour role of a part kind (one per kind). Cost: O(1). Deterministic.
    static func role(_ kind: PolarPartKind) -> PolarColorRole {
        switch kind {
        case .frame: return .frame
        case .disk: return .disk
        case .rim: return .rim
        case .lens: return .lens
        case .gates: return .gates
        case .shards: return .shards
        }
    }

    /// The part `kind` with index `index` whose mesh `make` builds, validated closed under the name
    /// "<kind> <index>".
    ///
    /// Cost: the build plus one validation pass. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", …)`.
    static func part(_ kind: PolarPartKind, index: Int,
                     _ make: () throws(MeshError) -> Mesh) throws(PolarWaveglassSceneError) -> PolarScenePart {
        let name: String = "\(kind.rawValue) \(index)"
        let mesh: Mesh = try SceneMeshBuild.closed(name, as: PolarWaveglassSceneError.self, make)
        return PolarScenePart(kind: kind, index: index, role: role(kind), mesh: mesh)
    }

    /// The frame part (index 0). Cost: as `frameMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "frame 0", …)`.
    static func framePart(_ level: PolarWaveglassLevel,
                          detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> PolarScenePart {
        try part(.frame, index: 0) { () throws(MeshError) -> Mesh in
            try frameMesh(level, detail: detail)
        }
    }

    /// The disk part (index 0) of `radii`. Cost: as `diskMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "disk 0", …)`.
    static func diskPart(radii: [Int], detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> PolarScenePart {
        try part(.disk, index: 0) { () throws(MeshError) -> Mesh in
            try diskMesh(radii: radii, detail: detail)
        }
    }

    /// The rim part (index 0) of `radii` and `crests`. Cost: as `rimMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "rim 0", …)`.
    static func rimPart(radii: [Int], crests: [Int],
                        detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> PolarScenePart {
        try part(.rim, index: 0) { () throws(MeshError) -> Mesh in
            try rimMesh(radii: radii, crests: crests, detail: detail)
        }
    }

    /// The part of lens `index` showing its dials. Cost: as `lensMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "lens <index>", …)`.
    static func lensPart(_ level: PolarWaveglassLevel, lens index: Int, petals: Int, amplitude: Int, twist: Int,
                         detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> PolarScenePart {
        try part(.lens, index: index) { () throws(MeshError) -> Mesh in
            try lensMesh(level, lens: index, petals: petals, amplitude: amplitude, twist: twist, detail: detail)
        }
    }

    /// The gates part (index 0). Cost: as `gatesMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "gates 0", …)`.
    static func gatesPart(_ level: PolarWaveglassLevel,
                          detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> PolarScenePart {
        try part(.gates, index: 0) { () throws(MeshError) -> Mesh in
            try gatesMesh(level, detail: detail)
        }
    }

    /// The shards part (index 0), or nil when the level has no shard. Cost: as `shardsMesh` plus one validation.
    /// Deterministic. - Throws: `.mesh(part: "shards 0", …)`.
    static func shardsPart(_ level: PolarWaveglassLevel,
                           detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> PolarScenePart? {
        guard !level.shards.isEmpty else { return nil }
        return try part(.shards, index: 0) { () throws(MeshError) -> Mesh in
            try shardsMesh(level, detail: detail)
        }
    }

    // MARK: Records

    /// One record per lens: its dials at `setting` and the level's adjustability flags. Cost: O(lenses).
    /// Deterministic.
    static func lensRecords(_ level: PolarWaveglassLevel, setting: PolarSetting) -> [PolarLensRecord] {
        var records: [PolarLensRecord] = []
        records.reserveCapacity(level.lenses.count)
        for (index, lens) in level.lenses.enumerated() {
            records.append(PolarLensRecord(lens: index, petals: setting.petals[index],
                                           amplitude: setting.amplitudes[index], twist: setting.twists[index],
                                           petalsAdjustable: lens.petalsAdjustable,
                                           amplitudeAdjustable: lens.amplitudeAdjustable,
                                           twistAdjustable: lens.twistAdjustable))
        }
        return records
    }

    /// One record per gate: the rim radius on its spoke, crest iff the spoke is in `readout.crests`, holds iff crest
    /// and lo ≤ radius ≤ hi. Cost: O(gates · crests). Deterministic.
    static func gateRecords(_ level: PolarWaveglassLevel, readout: PolarReadout) -> [PolarGateRecord] {
        var records: [PolarGateRecord] = []
        records.reserveCapacity(level.gates.count)
        for (index, gate) in level.gates.enumerated() {
            let radius: Int = readout.radii[gate.spoke]
            let crest: Bool = readout.crests.contains(gate.spoke)
            let holds: Bool = crest && gate.lo <= radius && radius <= gate.hi
            records.append(PolarGateRecord(gate: index, spoke: gate.spoke, lo: gate.lo, hi: gate.hi, radius: radius,
                                           crest: crest, holds: holds))
        }
        return records
    }

    /// One record per shard: its sweep `readout.sweeps[shard]`, crossed iff the sweep meets lo … hi. Cost:
    /// O(shards). Deterministic.
    static func shardRecords(_ level: PolarWaveglassLevel, readout: PolarReadout) -> [PolarShardRecord] {
        var records: [PolarShardRecord] = []
        records.reserveCapacity(level.shards.count)
        for (index, shard) in level.shards.enumerated() {
            let sweep: ClosedRange<Int> = readout.sweeps[index]
            let crossed: Bool = sweep.lowerBound <= shard.hi && shard.lo <= sweep.upperBound
            records.append(PolarShardRecord(shard: index, sector: shard.sector, lo: shard.lo, hi: shard.hi,
                                            low: sweep.lowerBound, high: sweep.upperBound, crossed: crossed))
        }
        return records
    }

    // MARK: Digest

    /// `values` as decimal integers joined by ",". Cost: O(count). Deterministic.
    static func joined(_ values: [Int]) -> String {
        var texts: [String] = []
        texts.reserveCapacity(values.count)
        for value in values { texts.append(String(value)) }
        return texts.joined(separator: ",")
    }

    /// The records text of one part for the digest (see `PolarSceneSnapshot.digest`). Cost: O(records of the part).
    /// Deterministic.
    static func digestRecords(_ part: PolarScenePart, rim: PolarRimRecord, lenses: [PolarLensRecord],
                              gates: [PolarGateRecord], shards: [PolarShardRecord]) -> String {
        switch part.kind {
        case .frame:
            return ""
        case .disk:
            return joined(rim.radii)
        case .rim:
            return joined(rim.radii) + ";" + joined(rim.crests)
        case .lens:
            guard part.index >= 0, part.index < lenses.count else { return "" }
            let record: PolarLensRecord = lenses[part.index]
            return joined([record.lens, record.petals, record.amplitude, record.twist,
                           record.petalsAdjustable ? 1 : 0, record.amplitudeAdjustable ? 1 : 0,
                           record.twistAdjustable ? 1 : 0])
        case .gates:
            var groups: [String] = []
            groups.reserveCapacity(gates.count)
            for record in gates {
                groups.append(joined([record.gate, record.spoke, record.lo, record.hi, record.radius,
                                      record.crest ? 1 : 0, record.holds ? 1 : 0]))
            }
            return groups.joined(separator: ";")
        case .shards:
            var groups: [String] = []
            groups.reserveCapacity(shards.count)
            for record in shards {
                groups.append(joined([record.shard, record.sector, record.lo, record.hi, record.low, record.high,
                                      record.crossed ? 1 : 0]))
            }
            return groups.joined(separator: ";")
        }
    }

    /// The scene digest of research D4 (see `PolarSceneSnapshot.digest`). Cost: O(Σ mesh vertices) for the mesh
    /// digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, parts: [PolarScenePart], rim: PolarRimRecord,
                       lenses: [PolarLensRecord], gates: [PolarGateRecord], shards: [PolarShardRecord],
                       judgement: String) -> String {
        var text: String = "pw-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            let records: String = digestRecords(part, rim: rim, lenses: lenses, gates: gates, shards: shards)
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + records + "\n"
        }
        text += "judgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D7, FR-R03G0904-010): the frame, gates and shards parts once per detail
/// row; each lens part once per (row, lens, petals, amplitude, twist), at most 256 lens parts per row with the oldest
/// dropped first. The disk and rim parts are built for every snapshot (they follow every dial) and the records are
/// read from the rim per snapshot, so a dial step rebuilds only the lens part of a key not seen before, the disk and
/// the rim.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets plus at most 256 lens parts per row.
/// Deterministic: every snapshot equals `PolarWaveglassSceneCompiler.compile` for the same inputs, bit for bit.
public struct PolarSceneCache: Sendable {
    /// The setting-independent parts of one detail row.
    struct LevelEntry: Sendable {
        /// The frame part.
        let frame: PolarScenePart
        /// The gates part.
        let gates: PolarScenePart
        /// The shards part, nil when the level has no shard.
        let shards: PolarScenePart?
    }

    /// The key of one cached lens part.
    struct LensKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The lens index.
        let lens: Int
        /// The petal count the lens shows.
        let petals: Int
        /// The amplitude the lens shows.
        let amplitude: Int
        /// The twist the lens shows.
        let twist: Int
    }

    /// The most lens parts kept per detail row (research D7).
    static let lensCapacity: Int = 256

    /// The cached level.
    let level: PolarWaveglassLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The setting-independent parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The lens parts per (row, lens, petals, amplitude, twist).
    var lensParts: [LensKey: PolarScenePart] = [:]
    /// Per detail row, the cached lens keys in insertion order (oldest first).
    var lensOrder: [Int: [LensKey]] = [:]

    /// How many times the setting-independent parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many lens parts were built (once per (row, lens, petals, amplitude, twist) while cached). Cost: O(1).
    public private(set) var lensBuilds: Int = 0
    /// How many disk-and-rim pairs were built (one per snapshot and detail row tried). Cost: O(1).
    public private(set) var rimBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint. Cost: O(level size) for the fingerprint. Deterministic.
    public init(level: PolarWaveglassLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
    }

    /// The scene at `setting` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `PolarWaveglassSceneCompiler.compile`; the result equals it. Cost: the
    /// disk and rim, the parts of a row or lens key not seen before, the readout, the records, the bounds pass and
    /// one batch plan per row tried. - Throws: as `PolarWaveglassSceneCompiler.compile`.
    public mutating func snapshot(setting: PolarSetting,
                                  tier: Int) throws(PolarWaveglassSceneError) -> PolarSceneSnapshot {
        try PolarWaveglassSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(PolarWaveglassSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(setting: PolarSetting, tier: Int,
                           budget: FamilyBudget) throws(PolarWaveglassSceneError) -> PolarSceneSnapshot {
        try PolarWaveglassSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder or a plan error other than over-budget;
    /// `.budget` when row 3 does not fit.
    mutating func planned(setting: PolarSetting, tier: Int,
                          budget: FamilyBudget) throws(PolarWaveglassSceneError) -> PolarSceneSnapshot {
        let readout: PolarReadout = PolarWaveglassRim.readout(level, setting)
        let rim: PolarRimRecord = PolarRimRecord(radii: readout.radii, crests: readout.crests)
        let lenses: [PolarLensRecord] = PolarWaveglassSceneCompiler.lensRecords(level, setting: setting)
        let gates: [PolarGateRecord] = PolarWaveglassSceneCompiler.gateRecords(level, readout: readout)
        let shards: [PolarShardRecord] = PolarWaveglassSceneCompiler.shardRecords(level, readout: readout)
        let judgement: String = PolarWaveglassRim.judge(level, setting).canonicalText
        let fitted: (row: Int, parts: [PolarScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: PolarSceneDetail.table.count, budget: budget,
            as: PolarWaveglassSceneError.self, mesh: { (part: PolarScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(PolarWaveglassSceneError) -> [PolarScenePart] in
            try rowParts(row: row, setting: setting, rim: rim)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return PolarSceneSnapshot(levelFingerprint: fingerprint, setting: setting, tier: tier,
                                  detailTier: fitted.row, parts: fitted.parts, rim: rim, lenses: lenses,
                                  gates: gates, shards: shards, judgement: judgement,
                                  vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                  boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of detail row `row` in scene order: frame, disk, rim, lenses, gates, shards (when present).
    ///
    /// Cost: the disk and rim plus any part of the row not cached yet. Deterministic. - Throws: `.mesh` from a
    /// builder.
    mutating func rowParts(row: Int, setting: PolarSetting,
                           rim: PolarRimRecord) throws(PolarWaveglassSceneError) -> [PolarScenePart] {
        let detail: PolarSceneDetail = PolarSceneDetail.table[row]
        let fixed: LevelEntry = try levelEntry(detail)
        var parts: [PolarScenePart] = []
        parts.reserveCapacity(level.lenses.count + 5)
        parts.append(fixed.frame)
        parts.append(try PolarWaveglassSceneCompiler.diskPart(radii: rim.radii, detail: detail))
        parts.append(try PolarWaveglassSceneCompiler.rimPart(radii: rim.radii, crests: rim.crests, detail: detail))
        rimBuilds += 1
        for lens in 0..<level.lenses.count {
            parts.append(try lensEntry(lens: lens, petals: setting.petals[lens], amplitude: setting.amplitudes[lens],
                                       twist: setting.twists[lens], detail: detail))
        }
        parts.append(fixed.gates)
        if let shardsPart = fixed.shards { parts.append(shardsPart) }
        return parts
    }

    /// The cached or newly built part of `lens` showing its dials on `detail`'s row; a new entry beyond 256 on the
    /// row drops that row's oldest entry first.
    ///
    /// Cost: a build only when the key is not cached; O(256) to drop the oldest. Deterministic.
    /// - Throws: `.mesh` from the lens builder.
    mutating func lensEntry(lens: Int, petals: Int, amplitude: Int, twist: Int,
                            detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> PolarScenePart {
        let key: LensKey = LensKey(row: detail.tier, lens: lens, petals: petals, amplitude: amplitude, twist: twist)
        if let part = lensParts[key] { return part }
        let part: PolarScenePart = try PolarWaveglassSceneCompiler.lensPart(level, lens: lens, petals: petals,
                                                                            amplitude: amplitude, twist: twist,
                                                                            detail: detail)
        var order: [LensKey] = lensOrder[detail.tier] ?? []
        while order.count >= Self.lensCapacity {
            let oldest: LensKey = order.removeFirst()
            lensParts[oldest] = nil
        }
        order.append(key)
        lensOrder[detail.tier] = order
        lensParts[key] = part
        lensBuilds += 1
        return part
    }

    /// The cached or newly built setting-independent parts of `detail`'s row: frame, gates and shards.
    ///
    /// Cost: a build only the first time a row is used. Deterministic. - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: PolarSceneDetail) throws(PolarWaveglassSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        let frame: PolarScenePart = try PolarWaveglassSceneCompiler.framePart(level, detail: detail)
        let gates: PolarScenePart = try PolarWaveglassSceneCompiler.gatesPart(level, detail: detail)
        let shards: PolarScenePart? = try PolarWaveglassSceneCompiler.shardsPart(level, detail: detail)
        let entry: LevelEntry = LevelEntry(frame: frame, gates: gates, shards: shards)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
