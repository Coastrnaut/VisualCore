// StandingWaveGardenSceneCompiler — feature R03-G10-04 T-R03G1004-010, 012, 014, 016 (agent A) (FR-R03G1004-001 …
// 012; spec clarifications 1 … 4; research D0 … D7; contract specs/r03-g10-04-procedural-geometry-scene-compiler/
// contracts/scene.md). The pure scene compiler of Standing Wave Garden and its per-level cache.
//
// Validation order (research D6): tier (0 … 3, `.tier`); then `StandingWaveGardenPuzzle(level:).isBoard`, refused as
// `.setting(reason:)` with the first failing check: "walls count", "modes count" (a list of another length than the
// walls or beds), then per wall in index order "wall <i>" (not in its allowed list), then per bed in index order
// "mode <b>" (not in its allowed list). A moved fixed dial fails its allowed-list check (analyze amendment I1). The
// first bad value throws before any mesh is built, so the picture never shows a state the play could not hold.
//
// World mapping (research D2): one cell is 1/8 world unit, one height unit 1/32 world unit; position X at height h
// and depth z is (X ÷ 8, h ÷ 32, z), exact (integers over powers of two).
//
// Parts (spec clarification 2, research D3), each one closed world-space mesh drawn with the identity model matrix:
// - frame 0: two end posts (bevelled boxes 0.08 × 4.20 × 0.08, bevel 0.02) centred at (0, 0, 0) and (width ÷ 8, 0,
//   0); a ground line, a capsule of radius 0.01 from (0, 0, −0.30) to (width ÷ 8, 0, −0.30); then per adjustable wall
//   in wall order, per allowed position p in list order, a mark: a sphere of radius 0.03 at (p ÷ 8, −2.20, 0);
// - membrane b (bounds a … e): `Mesh.strip` through (X ÷ 8, profile[X − a] ÷ 32, 0) for X = a … e
//   (`StandingWaveGardenField.profile`, 0 at both bounds), width 0.40, thickness 0.04, up +y, the row's strip sides,
//   caps; then `mode` mode marks at ((a + e) ÷ 16, −2.35 − 0.10 k, 0) for k = 0 ..< mode through `Mesh.dialMark`
//   (spheres of radius 0.035 when the mode may change, bevelled 0.06 cubes, bevel 0.015, when fixed);
// - wall i at position p: a capsule of radius 0.04 from (p ÷ 8, −2.10, 0) to (p ÷ 8, 2.10, 0) when it may move, a
//   bevelled box 0.08 × 4.20 × 0.08 (bevel 0.02, a lock) centred at (p ÷ 8, 0, 0) when fixed;
// - seeds 0: per seed in level order a bead, a sphere of radius 0.05 at (X ÷ 8, h ÷ 32, 0.30), then when h ≠ 0 a
//   rise, a capsule of radius 0.015 from (X ÷ 8, 0, 0.30) to the bead's centre;
// - sockets 0: per seed in level order a capsule of radius 0.03 at z = −0.30 on the seed's column over
//   `MinimumSpan.widened(low: lo ÷ 32, high: hi ÷ 32, minimumLength: 0.08)`;
// - thorns 0 (only when the level has a thorn): per thorn t a bevelled box 0.12 × span × 0.06 (bevel 0.01) centred on
//   its seed's column at the middle of `MinimumSpan.widened(low: lo ÷ 32, high: hi ÷ 32, minimumLength: 0.06)` and
//   z = 0.30 + 0.001 · t.
// Shapes merged into one part never share a position (research D3), so the validation's weld by position cannot join
// two of them. Nothing is dropped on a coarser row. Every part is built through `SceneMeshBuild.closed`
// (`.mesh(part: "<kind> <index>", reason:)`).
//
// Budget (research D5): `SceneRowPlan.firstFitting` from the requested tier over the 4 detail rows against
// `FamilyBudget.round3(.waveMathematics, tier:)`; past row 3 `.budget(tier:vertices:)`. Bounds:
// `MeshBounds.sphere(enclosing:)` of every part mesh. Digest (research D4): `StableHash.sha256Hex` of
// "swg-scene 1\n<tier> <detailTier>\n", one line per part and a final judgement line (see
// `GardenSceneSnapshot.digest`), computed when read.
// Cache (research D7, FR-R03G1004-010): frame, sockets and thorns once per detail row; each membrane part per (row,
// bed, left, right, mode) and each wall part per (row, wall, position), at most 256 membrane and wall parts together
// per row (the oldest dropped first); the seeds part per snapshot; the records from the field per snapshot. `compile`
// runs a fresh cache and every part comes from the same builders, so a cache snapshot equals `compile` bit for bit.
//
// Notes against the contract: the snapshot keeps the level's width in an internal field for the frame's digest
// record; the 256-part cap is shared by the membrane and wall parts of one row (so "at most 256 such parts per row"
// holds); `.budget` from an unknown round-three budget cannot happen for tiers 0 … 3 and is mapped to `.tier`.
import StandingWaveGardenCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Standing Wave Garden (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum StandingWaveGardenSceneCompiler {
    /// Cells per world unit along x: 8 (a power of two, so every position scales exactly).
    ///
    /// Range: the constant 8. Cost: O(1). Deterministic.
    public static let cellsPerWorld: Double = 8
    /// Height units per world unit along y: 32 (a power of two, so every height scales exactly).
    ///
    /// Range: the constant 32. Cost: O(1). Deterministic.
    public static let heightsPerWorld: Double = 32
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .waveMathematics
    /// The size of an end post and of a fixed wall's lock, world units (0.08 × 4.20 × 0.08).
    static let postSize: Vec3 = Vec3(0.08, 4.20, 0.08)
    /// The bevel radius of an end post and of a fixed wall's lock, world units.
    static let postBevel: Double = 0.02
    /// The radius of the ground line, world units.
    static let groundRadius: Double = 0.01
    /// The z of the ground line and of every socket post.
    static let backZ: Double = -0.30
    /// The radius of a wall mark, world units.
    static let wallMarkRadius: Double = 0.03
    /// The y of every wall mark's centre.
    static let wallMarkY: Double = -2.20
    /// The width of a membrane strip (along z), world units.
    static let membraneWidth: Double = 0.40
    /// The thickness of a membrane strip (along y), world units.
    static let membraneThickness: Double = 0.04
    /// The y of a bed's first mode mark's centre.
    static let modeTop: Double = -2.35
    /// The spacing of mode marks downward, world units.
    static let modePitch: Double = 0.10
    /// The radius of a sphere mode mark, world units.
    static let modeMarkRadius: Double = 0.035
    /// The edge of a cube mode mark, world units.
    static let modeMarkSize: Double = 0.06
    /// The bevel radius of a cube mode mark, world units.
    static let modeMarkBevel: Double = 0.015
    /// The half height of a wall post, world units (−2.10 … 2.10).
    static let wallHalf: Double = 2.10
    /// The radius of an adjustable wall's capsule, world units.
    static let wallRadius: Double = 0.04
    /// The z of every seed bead, rise and thorn band 0.
    static let frontZ: Double = 0.30
    /// The radius of a seed bead, world units.
    static let beadRadius: Double = 0.05
    /// The radius of a seed rise, world units.
    static let riseRadius: Double = 0.015
    /// The radius of a socket post, world units.
    static let socketRadius: Double = 0.03
    /// The smallest length of a socket post's axis, world units.
    static let socketMinimum: Double = 0.08
    /// The width (x) of a thorn band, world units.
    static let thornWidth: Double = 0.12
    /// The depth (z) of a thorn band, world units.
    static let thornDepth: Double = 0.06
    /// The bevel radius of a thorn band, world units.
    static let thornBevel: Double = 0.01
    /// The smallest height (y) of a thorn band, world units.
    static let thornMinimum: Double = 0.06
    /// The z step between consecutive thorns' band centres.
    static let thornZStep: Double = 0.001

    /// The world point of garden position `position` at height `height` and depth `z`: (position ÷ 8, height ÷ 32, z),
    /// exact for integers (powers-of-two scales).
    ///
    /// Range: any integers and a finite `z` (a level's positions 0 … 96 and heights −64 … 64). Cost: O(1).
    /// Deterministic.
    public static func world(position: Int, height: Int, z: Double) -> Vec3 {
        Vec3(Double(position) / cellsPerWorld, Double(height) / heightsPerWorld, z)
    }

    /// The scene of `level` at `setting` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `setting` a board of the level (validated in the order of research D6). Deterministic.
    /// Cost: O(Σ bed lengths · strip sides + (marks + seeds) · sphere segments² + (walls + seeds + 1) · capsule
    /// segments² + (thorns + modes + 2) · bevel segments²) per detail row tried (at most 4), plus one validation pass
    /// per mesh and one readout.
    /// - Throws: `.tier` or `.setting` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: StandingWaveGardenLevel, setting: GardenSetting,
                               tier: Int) throws(StandingWaveGardenSceneError) -> GardenSceneSnapshot {
        var cache: GardenSceneCache = GardenSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier)
    }

    /// The scene as `compile(_:setting:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: StandingWaveGardenLevel, setting: GardenSetting, tier: Int,
                        budget: FamilyBudget) throws(StandingWaveGardenSceneError) -> GardenSceneSnapshot {
        var cache: GardenSceneCache = GardenSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: GardenSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D6: the tier, then the board test with its first failing reason.
    ///
    /// Cost: O(walls · |allowed| + beds · |allowed|). Deterministic. - Throws: the first refused input.
    static func validate(_ level: StandingWaveGardenLevel, setting: GardenSetting,
                         tier: Int) throws(StandingWaveGardenSceneError) {
        guard tier >= 0, tier < GardenSceneDetail.table.count else { throw .tier(tier) }
        guard StandingWaveGardenPuzzle(level: level).isBoard(setting) else {
            throw .setting(reason: boardReason(level, setting: setting))
        }
    }

    /// The first reason `setting` is not a board of `level` (research D6): "walls count", "modes count", then per wall
    /// in index order "wall <i>", then per bed in index order "mode <b>"; "board" if none is found.
    ///
    /// Cost: O(walls · |allowed| + beds · |allowed|). Deterministic.
    static func boardReason(_ level: StandingWaveGardenLevel, setting: GardenSetting) -> String {
        guard setting.walls.count == level.walls.count else { return "walls count" }
        guard setting.modes.count == level.beds.count else { return "modes count" }
        for (index, wall) in level.walls.enumerated() where !wall.allowedPositions.contains(setting.walls[index]) {
            return "wall \(index)"
        }
        for (index, bed) in level.beds.enumerated() where !bed.allowedModes.contains(setting.modes[index]) {
            return "mode \(index)"
        }
        return "board"
    }

    // MARK: Geometry

    /// The mesh of the frame: the end posts at 0 and the width, the ground line, then one mark per allowed position
    /// of every adjustable wall (wall order, list order), merged. Not validated here (its part is).
    ///
    /// Range: a checked level. Cost: O(bevel segments² + capsule segments² + marks · sphere segments²).
    /// Deterministic. - Throws: `MeshError`.
    static func frameMesh(_ level: StandingWaveGardenLevel, detail: GardenSceneDetail) throws(MeshError) -> Mesh {
        let post: Mesh = try Mesh.bevelledBox(size: postSize, radius: postBevel, segments: detail.bevelSegments)
        var meshes: [Mesh] = [post.translated(by: world(position: 0, height: 0, z: 0)),
                              post.translated(by: world(position: level.width, height: 0, z: 0))]
        meshes.append(try Mesh.capsule(from: world(position: 0, height: 0, z: backZ),
                                       to: world(position: level.width, height: 0, z: backZ),
                                       radius: groundRadius, segments: detail.capsuleSegments))
        for wall in level.walls where wall.isAdjustable {
            for position in wall.allowedPositions {
                let centre: Vec3 = Vec3(Double(position) / cellsPerWorld, wallMarkY, 0)
                meshes.append(try Mesh.sphere(centre: centre, radius: wallMarkRadius,
                                              segments: detail.sphereSegments))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The membrane path of `bed`: the world points (X ÷ 8, profile[X − left] ÷ 32, 0) for X = left … right.
    ///
    /// Range: a bed of a setting (length ≥ 2). Cost: O(length). Deterministic.
    static func membranePath(_ bed: GardenBed) -> [Vec3] {
        let heights: [Int] = StandingWaveGardenField.profile(bed)
        var path: [Vec3] = []
        path.reserveCapacity(heights.count)
        for (offset, height) in heights.enumerated() {
            path.append(world(position: bed.left + offset, height: height, z: 0))
        }
        return path
    }

    /// The mesh of `bed`'s membrane: the strip through its cell heights, then `bed.mode` mode marks in a column under
    /// its middle (spheres when `modeAdjustable`, else cubes), merged. Not validated here (its part is).
    ///
    /// Range: a bed of a setting (length ≥ 2, mode 1 … 6). Cost: O(length · strip sides + mode · sphere or bevel
    /// segments²). Deterministic. - Throws: `MeshError`.
    static func membraneMesh(_ bed: GardenBed, modeAdjustable: Bool,
                             detail: GardenSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        meshes.reserveCapacity(max(bed.mode, 0) + 1)
        meshes.append(try Mesh.strip(path: membranePath(bed), width: membraneWidth, thickness: membraneThickness,
                                     up: Vec3(0, 1, 0), sides: detail.stripSides, caps: true))
        let x: Double = Double(bed.left + bed.right) / (2 * cellsPerWorld)
        if bed.mode > 0 {
            for k in 0..<bed.mode {
                let centre: Vec3 = Vec3(x, modeTop - modePitch * Double(k), 0)
                meshes.append(try Mesh.dialMark(at: centre, adjustable: modeAdjustable, radius: modeMarkRadius,
                                                cubeSize: modeMarkSize, cubeBevel: modeMarkBevel,
                                                sphereSegments: detail.sphereSegments,
                                                bevelSegments: detail.bevelSegments))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of a wall at `position`: a capsule of radius 0.04 from y −2.10 to 2.10 when `adjustable`, else a
    /// bevelled 0.08 × 4.20 × 0.08 box centred at y 0. Not validated here (its part is).
    ///
    /// Range: a position 2 … width − 2. Cost: O(capsule or bevel segments²). Deterministic. - Throws: `MeshError`.
    static func wallMesh(position: Int, adjustable: Bool, detail: GardenSceneDetail) throws(MeshError) -> Mesh {
        let x: Double = Double(position) / cellsPerWorld
        if adjustable {
            return try Mesh.capsule(from: Vec3(x, -wallHalf, 0), to: Vec3(x, wallHalf, 0), radius: wallRadius,
                                    segments: detail.capsuleSegments)
        }
        let lock: Mesh = try Mesh.bevelledBox(size: postSize, radius: postBevel, segments: detail.bevelSegments)
        return lock.translated(by: Vec3(x, 0, 0))
    }

    /// The mesh of every seed: per seed in level order its bead at (X ÷ 8, h ÷ 32, 0.30), then its rise from the
    /// ground line when h ≠ 0, merged. Not validated here (its part is).
    ///
    /// Range: a checked level and `heights` one per seed. Cost: O(seeds · (sphere + capsule segments²)).
    /// Deterministic. - Throws: `MeshError` (`.invalidInput` from the merge for a level without seeds).
    static func seedsMesh(_ level: StandingWaveGardenLevel, heights: [Int],
                          detail: GardenSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        meshes.reserveCapacity(2 * level.seeds.count)
        for (index, seed) in level.seeds.enumerated() {
            let height: Int = index < heights.count ? heights[index] : 0
            let bead: Vec3 = world(position: seed.position, height: height, z: frontZ)
            meshes.append(try Mesh.sphere(centre: bead, radius: beadRadius, segments: detail.sphereSegments))
            if height != 0 {
                meshes.append(try Mesh.capsule(from: world(position: seed.position, height: 0, z: frontZ), to: bead,
                                               radius: riseRadius, segments: detail.capsuleSegments))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The mesh of every socket: per seed in level order a capsule of radius 0.03 at z −0.30 over its socket widened
    /// to at least 0.08, merged. Not validated here (its part is).
    ///
    /// Range: a checked level. Cost: O(seeds · capsule segments²). Deterministic.
    /// - Throws: `MeshError` (`.invalidInput` from the merge for a level without seeds).
    static func socketsMesh(_ level: StandingWaveGardenLevel, detail: GardenSceneDetail) throws(MeshError) -> Mesh {
        var posts: [Mesh] = []
        posts.reserveCapacity(level.seeds.count)
        for seed in level.seeds {
            let x: Double = Double(seed.position) / cellsPerWorld
            let span: ClosedRange<Double> = MinimumSpan.widened(low: Double(seed.lo) / heightsPerWorld,
                                                                high: Double(seed.hi) / heightsPerWorld,
                                                                minimumLength: socketMinimum)
            posts.append(try Mesh.capsule(from: Vec3(x, span.lowerBound, backZ), to: Vec3(x, span.upperBound, backZ),
                                          radius: socketRadius, segments: detail.capsuleSegments))
        }
        return try Mesh.merged(posts)
    }

    /// The mesh of every thorn's band, thorn order, merged: a bevelled 0.12 × span × 0.06 box on its seed's column
    /// over its band widened to at least 0.06, at z 0.30 + 0.001 · thorn. Not validated here (its part is).
    ///
    /// Range: a checked level with at least one thorn. Cost: O(thorns · bevel segments²). Deterministic.
    /// - Throws: `MeshError` (`.invalidInput` from the merge for a level without thorns).
    static func thornsMesh(_ level: StandingWaveGardenLevel, detail: GardenSceneDetail) throws(MeshError) -> Mesh {
        var bands: [Mesh] = []
        bands.reserveCapacity(level.thorns.count)
        for (index, thorn) in level.thorns.enumerated() {
            guard thorn.seed >= 0, thorn.seed < level.seeds.count else {
                throw .invalidInput("thorn \(index) names no seed")
            }
            let x: Double = Double(level.seeds[thorn.seed].position) / cellsPerWorld
            let span: ClosedRange<Double> = MinimumSpan.widened(low: Double(thorn.lo) / heightsPerWorld,
                                                                high: Double(thorn.hi) / heightsPerWorld,
                                                                minimumLength: thornMinimum)
            let size: Vec3 = Vec3(thornWidth, span.upperBound - span.lowerBound, thornDepth)
            let band: Mesh = try Mesh.bevelledBox(size: size, radius: thornBevel, segments: detail.bevelSegments)
            let centre: Vec3 = Vec3(x, (span.lowerBound + span.upperBound) / 2,
                                    frontZ + thornZStep * Double(index))
            bands.append(band.translated(by: centre))
        }
        return try Mesh.merged(bands)
    }

    // MARK: Parts

    /// The colour role of a part kind (one per kind). Cost: O(1). Deterministic.
    static func role(_ kind: GardenPartKind) -> GardenColorRole {
        switch kind {
        case .frame: return .frame
        case .membrane: return .membrane
        case .wall: return .wall
        case .seeds: return .seed
        case .sockets: return .socket
        case .thorns: return .thorn
        }
    }

    /// The part `kind` with index `index` whose mesh `make` builds, validated closed under the name
    /// "<kind> <index>".
    ///
    /// Cost: the build plus one validation pass. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", …)`.
    static func part(_ kind: GardenPartKind, index: Int,
                     _ make: () throws(MeshError) -> Mesh) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        let name: String = "\(kind.rawValue) \(index)"
        let mesh: Mesh = try SceneMeshBuild.closed(name, as: StandingWaveGardenSceneError.self, make)
        return GardenScenePart(kind: kind, index: index, role: role(kind), mesh: mesh)
    }

    /// The frame part (index 0). Cost: as `frameMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "frame 0", …)`.
    static func framePart(_ level: StandingWaveGardenLevel,
                          detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        try part(.frame, index: 0) { () throws(MeshError) -> Mesh in
            try frameMesh(level, detail: detail)
        }
    }

    /// The membrane part of bed `index` (bounds `left` … `right`, `mode`) of `level`. Cost: as `membraneMesh` plus
    /// one validation. Deterministic. - Throws: `.mesh(part: "membrane <index>", …)`.
    static func membranePart(_ level: StandingWaveGardenLevel, bed index: Int, left: Int, right: Int, mode: Int,
                             detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        let source: StandingWaveGardenLevel.Bed = level.beds[index]
        let bed: GardenBed = GardenBed(left: left, right: right, mode: mode, amplitude: source.amplitude)
        return try part(.membrane, index: index) { () throws(MeshError) -> Mesh in
            try membraneMesh(bed, modeAdjustable: source.isAdjustable, detail: detail)
        }
    }

    /// The part of wall `index` at `position`. Cost: as `wallMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "wall <index>", …)`.
    static func wallPart(_ level: StandingWaveGardenLevel, wall index: Int, position: Int,
                         detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        let adjustable: Bool = level.walls[index].isAdjustable
        return try part(.wall, index: index) { () throws(MeshError) -> Mesh in
            try wallMesh(position: position, adjustable: adjustable, detail: detail)
        }
    }

    /// The seeds part (index 0) at `heights`. Cost: as `seedsMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "seeds 0", …)`.
    static func seedsPart(_ level: StandingWaveGardenLevel, heights: [Int],
                          detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        try part(.seeds, index: 0) { () throws(MeshError) -> Mesh in
            try seedsMesh(level, heights: heights, detail: detail)
        }
    }

    /// The sockets part (index 0). Cost: as `socketsMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "sockets 0", …)`.
    static func socketsPart(_ level: StandingWaveGardenLevel,
                            detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        try part(.sockets, index: 0) { () throws(MeshError) -> Mesh in
            try socketsMesh(level, detail: detail)
        }
    }

    /// The thorns part (index 0), or nil when the level has no thorn. Cost: as `thornsMesh` plus one validation.
    /// Deterministic. - Throws: `.mesh(part: "thorns 0", …)`.
    static func thornsPart(_ level: StandingWaveGardenLevel,
                           detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart? {
        guard !level.thorns.isEmpty else { return nil }
        return try part(.thorns, index: 0) { () throws(MeshError) -> Mesh in
            try thornsMesh(level, detail: detail)
        }
    }

    // MARK: Records

    /// One record per bed: `readout.beds` with the level's mode adjustability. Cost: O(beds). Deterministic.
    static func bedRecords(_ level: StandingWaveGardenLevel, readout: GardenReadout) -> [GardenBedRecord] {
        var records: [GardenBedRecord] = []
        records.reserveCapacity(readout.beds.count)
        for (index, bed) in readout.beds.enumerated() {
            let adjustable: Bool = index < level.beds.count ? level.beds[index].isAdjustable : false
            records.append(GardenBedRecord(bed: index, left: bed.left, right: bed.right, mode: bed.mode,
                                           amplitude: bed.amplitude, modeAdjustable: adjustable))
        }
        return records
    }

    /// One record per wall: its position in `setting` and the level's adjustability. Cost: O(walls). Deterministic.
    static func wallRecords(_ level: StandingWaveGardenLevel, setting: GardenSetting) -> [GardenWallRecord] {
        var records: [GardenWallRecord] = []
        records.reserveCapacity(level.walls.count)
        for (index, wall) in level.walls.enumerated() {
            records.append(GardenWallRecord(wall: index, position: setting.walls[index],
                                            adjustable: wall.isAdjustable))
        }
        return records
    }

    /// One record per seed: its place text and height from `readout`, inSocket iff lo ≤ height ≤ hi. Cost: O(seeds).
    /// Deterministic.
    static func seedRecords(_ level: StandingWaveGardenLevel, readout: GardenReadout) -> [GardenSeedRecord] {
        var records: [GardenSeedRecord] = []
        records.reserveCapacity(level.seeds.count)
        for (index, seed) in level.seeds.enumerated() {
            let height: Int = readout.heights[index]
            records.append(GardenSeedRecord(seed: index, position: seed.position, place: readout.places[index].text,
                                            height: height, lo: seed.lo, hi: seed.hi,
                                            inSocket: seed.lo <= height && height <= seed.hi))
        }
        return records
    }

    /// One record per thorn: its sweep `readout.sweeps[thorn]`, snagged iff the sweep meets lo … hi. Cost:
    /// O(thorns). Deterministic.
    static func thornRecords(_ level: StandingWaveGardenLevel, readout: GardenReadout) -> [GardenThornRecord] {
        var records: [GardenThornRecord] = []
        records.reserveCapacity(level.thorns.count)
        for (index, thorn) in level.thorns.enumerated() {
            let sweep: ClosedRange<Int> = readout.sweeps[index]
            let snagged: Bool = sweep.lowerBound <= thorn.hi && thorn.lo <= sweep.upperBound
            records.append(GardenThornRecord(thorn: index, seed: thorn.seed, lo: thorn.lo, hi: thorn.hi,
                                             low: sweep.lowerBound, high: sweep.upperBound, snagged: snagged))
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

    /// The records text of one part for the digest (see `GardenSceneSnapshot.digest`). Cost: O(records of the part).
    /// Deterministic.
    static func digestRecords(_ part: GardenScenePart, width: Int, beds: [GardenBedRecord],
                              walls: [GardenWallRecord], seeds: [GardenSeedRecord],
                              thorns: [GardenThornRecord]) -> String {
        switch part.kind {
        case .frame:
            return String(width)
        case .membrane:
            guard part.index >= 0, part.index < beds.count else { return "" }
            let record: GardenBedRecord = beds[part.index]
            return joined([record.bed, record.left, record.right, record.mode, record.amplitude,
                           record.modeAdjustable ? 1 : 0])
        case .wall:
            guard part.index >= 0, part.index < walls.count else { return "" }
            let record: GardenWallRecord = walls[part.index]
            return joined([record.wall, record.position, record.adjustable ? 1 : 0])
        case .seeds:
            var groups: [String] = []
            groups.reserveCapacity(seeds.count)
            for record in seeds {
                groups.append(joined([record.seed, record.position]) + "," + record.place + ","
                              + joined([record.height, record.lo, record.hi, record.inSocket ? 1 : 0]))
            }
            return groups.joined(separator: ";")
        case .sockets:
            return ""
        case .thorns:
            var groups: [String] = []
            groups.reserveCapacity(thorns.count)
            for record in thorns {
                groups.append(joined([record.thorn, record.seed, record.lo, record.hi, record.low, record.high,
                                      record.snagged ? 1 : 0]))
            }
            return groups.joined(separator: ";")
        }
    }

    /// The scene digest of research D4 (see `GardenSceneSnapshot.digest`). Cost: O(Σ mesh vertices) for the mesh
    /// digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, width: Int, parts: [GardenScenePart], beds: [GardenBedRecord],
                       walls: [GardenWallRecord], seeds: [GardenSeedRecord], thorns: [GardenThornRecord],
                       judgement: String) -> String {
        var text: String = "swg-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            let records: String = digestRecords(part, width: width, beds: beds, walls: walls, seeds: seeds,
                                                thorns: thorns)
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + records + "\n"
        }
        text += "judgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D7, FR-R03G1004-010): the frame, sockets and thorns parts once per
/// detail row; each membrane part once per (row, bed, left, right, mode) and each wall part once per (row, wall,
/// position), at most 256 membrane and wall parts together per row with the oldest dropped first. The seeds part is
/// built for every snapshot (it follows every dial) and the records are read from the field per snapshot, so a dial
/// step rebuilds only the membrane and wall parts of keys not seen before and the seeds.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets plus at most 256 membrane and wall
/// parts per row. Deterministic: every snapshot equals `StandingWaveGardenSceneCompiler.compile` for the same inputs,
/// bit for bit.
public struct GardenSceneCache: Sendable {
    /// The setting-independent parts of one detail row.
    struct LevelEntry: Sendable {
        /// The frame part.
        let frame: GardenScenePart
        /// The sockets part.
        let sockets: GardenScenePart
        /// The thorns part, nil when the level has no thorn.
        let thorns: GardenScenePart?
    }

    /// The key of one cached membrane or wall part.
    enum PartKey: Hashable, Sendable {
        /// The membrane of `bed` on `row` with bounds `left` … `right` in `mode`.
        case membrane(row: Int, bed: Int, left: Int, right: Int, mode: Int)
        /// Wall `wall` on `row` at `position`.
        case wall(row: Int, wall: Int, position: Int)
    }

    /// The most membrane and wall parts kept per detail row (research D7).
    static let partCapacity: Int = 256

    /// The cached level.
    let level: StandingWaveGardenLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The setting-independent parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The membrane and wall parts per key.
    var settingParts: [PartKey: GardenScenePart] = [:]
    /// Per detail row, the cached membrane and wall keys in insertion order (oldest first).
    var partOrder: [Int: [PartKey]] = [:]

    /// How many times the setting-independent parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many membrane parts were built (once per (row, bed, left, right, mode) while cached). Cost: O(1).
    public private(set) var membraneBuilds: Int = 0
    /// How many wall parts were built (once per (row, wall, position) while cached). Cost: O(1).
    public private(set) var wallBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint. Cost: O(level size) for the fingerprint. Deterministic.
    public init(level: StandingWaveGardenLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
    }

    /// The number of membrane and wall parts cached for detail row `row` (at most 256). Cost: O(1).
    func cachedPartCount(row: Int) -> Int {
        partOrder[row]?.count ?? 0
    }

    /// The scene at `setting` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `StandingWaveGardenSceneCompiler.compile`; the result equals it. Cost: the
    /// seeds part, the parts of a row or key not seen before, the readout, the records, the bounds pass and one batch
    /// plan per row tried. - Throws: as `StandingWaveGardenSceneCompiler.compile`.
    public mutating func snapshot(setting: GardenSetting,
                                  tier: Int) throws(StandingWaveGardenSceneError) -> GardenSceneSnapshot {
        try StandingWaveGardenSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(StandingWaveGardenSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(setting: GardenSetting, tier: Int,
                           budget: FamilyBudget) throws(StandingWaveGardenSceneError) -> GardenSceneSnapshot {
        try StandingWaveGardenSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder or a plan error other than over-budget;
    /// `.budget` when row 3 does not fit.
    mutating func planned(setting: GardenSetting, tier: Int,
                          budget: FamilyBudget) throws(StandingWaveGardenSceneError) -> GardenSceneSnapshot {
        let readout: GardenReadout = StandingWaveGardenField.readout(level, setting)
        let beds: [GardenBedRecord] = StandingWaveGardenSceneCompiler.bedRecords(level, readout: readout)
        let walls: [GardenWallRecord] = StandingWaveGardenSceneCompiler.wallRecords(level, setting: setting)
        let seeds: [GardenSeedRecord] = StandingWaveGardenSceneCompiler.seedRecords(level, readout: readout)
        let thorns: [GardenThornRecord] = StandingWaveGardenSceneCompiler.thornRecords(level, readout: readout)
        let judgement: String = StandingWaveGardenField.judge(level, setting).canonicalText
        let fitted: (row: Int, parts: [GardenScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: GardenSceneDetail.table.count, budget: budget,
            as: StandingWaveGardenSceneError.self, mesh: { (part: GardenScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(StandingWaveGardenSceneError) -> [GardenScenePart] in
            try rowParts(row: row, setting: setting, readout: readout)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return GardenSceneSnapshot(levelFingerprint: fingerprint, setting: setting, tier: tier,
                                   detailTier: fitted.row, parts: fitted.parts, beds: beds, walls: walls,
                                   seeds: seeds, thorns: thorns, judgement: judgement,
                                   vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                   boundsCentre: sphere.centre, boundsRadius: sphere.radius, width: level.width)
    }

    /// Every part of detail row `row` in scene order: frame, membranes, walls, seeds, sockets, thorns (when present).
    ///
    /// Cost: the seeds part plus any part of the row not cached yet. Deterministic. - Throws: `.mesh` from a builder.
    mutating func rowParts(row: Int, setting: GardenSetting,
                           readout: GardenReadout) throws(StandingWaveGardenSceneError) -> [GardenScenePart] {
        let detail: GardenSceneDetail = GardenSceneDetail.table[row]
        let fixed: LevelEntry = try levelEntry(detail)
        var parts: [GardenScenePart] = []
        parts.reserveCapacity(readout.beds.count + level.walls.count + 4)
        parts.append(fixed.frame)
        for (index, bed) in readout.beds.enumerated() {
            parts.append(try membraneEntry(bed: index, left: bed.left, right: bed.right, mode: bed.mode,
                                           detail: detail))
        }
        for index in 0..<level.walls.count {
            parts.append(try wallEntry(wall: index, position: setting.walls[index], detail: detail))
        }
        parts.append(try StandingWaveGardenSceneCompiler.seedsPart(level, heights: readout.heights, detail: detail))
        parts.append(fixed.sockets)
        if let thornsPart = fixed.thorns { parts.append(thornsPart) }
        return parts
    }

    /// The cached or newly built membrane part of bed `bed` (bounds `left` … `right`, `mode`) on `detail`'s row.
    ///
    /// Cost: a build only when the key is not cached; O(256) to drop the oldest. Deterministic.
    /// - Throws: `.mesh` from the membrane builder.
    mutating func membraneEntry(bed: Int, left: Int, right: Int, mode: Int,
                                detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        let key: PartKey = .membrane(row: detail.tier, bed: bed, left: left, right: right, mode: mode)
        if let part = settingParts[key] { return part }
        let part: GardenScenePart = try StandingWaveGardenSceneCompiler.membranePart(level, bed: bed, left: left,
                                                                                     right: right, mode: mode,
                                                                                     detail: detail)
        store(part, key: key, row: detail.tier)
        membraneBuilds += 1
        return part
    }

    /// The cached or newly built part of wall `wall` at `position` on `detail`'s row.
    ///
    /// Cost: a build only when the key is not cached; O(256) to drop the oldest. Deterministic.
    /// - Throws: `.mesh` from the wall builder.
    mutating func wallEntry(wall: Int, position: Int,
                            detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> GardenScenePart {
        let key: PartKey = .wall(row: detail.tier, wall: wall, position: position)
        if let part = settingParts[key] { return part }
        let part: GardenScenePart = try StandingWaveGardenSceneCompiler.wallPart(level, wall: wall,
                                                                                 position: position, detail: detail)
        store(part, key: key, row: detail.tier)
        wallBuilds += 1
        return part
    }

    /// Stores `part` under `key` on `row`; a new entry beyond 256 on the row drops that row's oldest entry first.
    ///
    /// Cost: O(256). Deterministic.
    mutating func store(_ part: GardenScenePart, key: PartKey, row: Int) {
        var order: [PartKey] = partOrder[row] ?? []
        while order.count >= Self.partCapacity {
            let oldest: PartKey = order.removeFirst()
            settingParts[oldest] = nil
        }
        order.append(key)
        partOrder[row] = order
        settingParts[key] = part
    }

    /// The cached or newly built setting-independent parts of `detail`'s row: frame, sockets and thorns.
    ///
    /// Cost: a build only the first time a row is used. Deterministic. - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: GardenSceneDetail) throws(StandingWaveGardenSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        let frame: GardenScenePart = try StandingWaveGardenSceneCompiler.framePart(level, detail: detail)
        let sockets: GardenScenePart = try StandingWaveGardenSceneCompiler.socketsPart(level, detail: detail)
        let thorns: GardenScenePart? = try StandingWaveGardenSceneCompiler.thornsPart(level, detail: detail)
        let entry: LevelEntry = LevelEntry(frame: frame, sockets: sockets, thorns: thorns)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
