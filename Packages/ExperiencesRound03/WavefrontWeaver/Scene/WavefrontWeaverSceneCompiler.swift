// WavefrontWeaverSceneCompiler — feature R03-G18-04 T-R03G1804-014, 016, 018, 020 (FR-R03G1804-001 … 012; research
// D1 … D7; contract §3). The pure scene compiler of Wavefront Weaver: the lattice layout and the bed are the shared
// `LatticeLayout`; the crest shells are clipped octahedral facets decided in exact integers (units of 1 ÷ (2 k)),
// their corners ordered by the shared `ConvexHull2D.hull`, and drawn as 0.03-thick slabs (`Mesh.extrusion` turned by
// the frame of `Mesh.orthonormalFrame`); every other shape is a shared builder (`Mesh.bevelledBox`, `Mesh.sphere`,
// `Mesh.tube`, `Mesh.dialMark`, `Mesh.band`, `Mesh.merged`). Records come from `WavefrontWeaverField`; no float
// decides an arrival, node, mark, facet or verdict.
//
// Parts a step may rebuild: one move or turn changes one source's (cell, phase) key, so a `WavefrontSceneCache`
// rebuilds at most the stepped source's part, its shells part and the nodes part; the ground, rocks and marks meshes
// are level-only and every other source and shells part is a cache hit (research D7).
import Foundation
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore

/// The pure scene compiler of Wavefront Weaver.
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum WavefrontWeaverSceneCompiler {
    /// The world height of a layer-0 cell centre, world units: 0.70.
    public static let layerLift: Double = 0.70
    /// The bed's margin beyond the lattice on each side, world units: 0.30.
    public static let bedMargin: Double = 0.30
    /// The bed's thickness, world units: 0.10 (it spans y 0 … 0.10).
    public static let bedThickness: Double = 0.10

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .waveMathematics
    /// The thickness of every shell facet slab.
    static let slab: Double = 0.03

    /// The world centre of `cell` of `level`: `LatticeLayout.cellCentre(cell, size: level.latticeSize, lift: 0.70)`.
    ///
    /// Range: any cell. Cost: O(1). Deterministic.
    public static func cellCentre(_ level: WavefrontWeaverLevel, _ cell: GridPoint) -> Vec3 {
        LatticeLayout.cellCentre(cell, size: level.latticeSize, lift: layerLift)
    }

    /// The scene of `level` at `state` and quality `tier` (through a fresh `WavefrontSceneCache`).
    ///
    /// Range: `tier` 0 … 3; `state` a board of the level. Cost: one readout, the parts of each row tried (at most 4)
    /// and one validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.state(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: WavefrontWeaverLevel, state: WeaveState,
                               tier: Int) throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot {
        let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
        return try cache.snapshot(state: state, tier: tier)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal tests). As the public overload.
    static func compile(_ level: WavefrontWeaverLevel, state: WeaveState, tier: Int,
                        budget: FamilyBudget) throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot {
        let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
        return try cache.snapshot(state: state, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounds. Cost: O(1).
    public static func camera(_ snapshot: WavefrontSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// The tier, then the first failing board check (research D5); nothing is read from the field or built before it
    /// passes. Cost: O(sources² + sources · rocks). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.state(reason:)` with `boardReason`'s text.
    static func validate(_ level: WavefrontWeaverLevel, state: WeaveState,
                         tier: Int) throws(WavefrontWeaverSceneError) {
        guard tier >= 0, tier < WavefrontSceneDetail.table.count else { throw .tier(tier) }
        if let reason = boardReason(level, state: state) { throw .state(reason: reason) }
    }

    /// The first reason `state` is not a board, in `WavefrontWeaverPuzzle.isBoard`'s order split by reason ("lists
    /// count", then per source k "cell k", "shared k", "phase k", "anchored k", "locked k"), or nil exactly when
    /// `isBoard` holds. Cost: O(sources² + sources · rocks). Deterministic.
    static func boardReason(_ level: WavefrontWeaverLevel, state: WeaveState) -> String? {
        let count: Int = level.sourceCells.count
        guard state.positions.count == count, state.phases.count == count else { return "lists count" }
        let start: WeaveState = level.startState
        for source in 0..<count {
            let cell: GridPoint = state.positions[source]
            guard level.cellIndex(cell) != nil, !level.isRock(cell) else { return "cell \(source)" }
            for other in 0..<source where state.positions[other] == cell { return "shared \(source)" }
            let phase: Int = state.phases[source]
            guard phase >= 0, phase < WavefrontWeaverLevel.steps else { return "phase \(source)" }
            if level.anchored.contains(source), cell != start.positions[source] { return "anchored \(source)" }
            if level.locked.contains(source), phase != start.phases[source] { return "locked \(source)" }
        }
        return nil
    }

    /// The point of a stored cell; (−1, −1, −1) for a list of another length. Cost: O(1).
    static func gridPoint(_ cell: [Int]) -> GridPoint {
        // Unreachable for a loaded level: `WavefrontWeaverLevel` refuses a cell that is not three integers.
        guard cell.count == 3 else { return GridPoint(x: -1, y: -1, z: -1) }
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    // MARK: Crest shells (exact)

    /// The crest shell of a source at `cell` with `phase` in a lattice of `size` and wave number `waveNumber`: per
    /// crest radius r = (12 m − φ) ÷ k > 0 up to the farthest corner, the octant facets with at least 3 distinct
    /// points, in exact integers (units of 1 ÷ (2 k)). Cost: O(radii · 8 · 12). Deterministic.
    static func crestShell(size: GridPoint, waveNumber: Int, cell: GridPoint, phase: Int) -> WavefrontCrestShell {
        let scale: Int = 2 * waveNumber
        let sides: [Int] = [size.x, size.y, size.z]
        let at: [Int] = [cell.x, cell.y, cell.z]
        var octants: [(signs: [Int], extent: [Int])] = []
        for sx in [1, -1] {
            for sy in [1, -1] {
                for sz in [1, -1] {
                    let signs: [Int] = [sx, sy, sz]
                    var extent: [Int] = []
                    for axis in 0..<3 {
                        let twice: Int = signs[axis] > 0 ? 2 * sides[axis] - 1 - 2 * at[axis] : 2 * at[axis] + 1
                        extent.append(twice * waveNumber)
                    }
                    octants.append((signs: signs, extent: extent))
                }
            }
        }
        var farthest: Int = 0
        for octant in octants { farthest = max(farthest, octant.extent[0] + octant.extent[1] + octant.extent[2]) }
        var radii: [Int] = []
        var facets: [[WavefrontFacet]] = []
        var m: Int = 0
        while true {
            let numerator: Int = 12 * m - phase
            let reach: Int = 2 * numerator
            if reach > farthest { break }
            m += 1
            guard numerator > 0 else { continue }
            var kept: [WavefrontFacet] = []
            for (index, octant) in octants.enumerated() {
                let distinct: [[Int]] = distinctSlicePoints(extent: octant.extent, reach: reach)
                guard distinct.count >= 3 else { continue }
                let ordered: [[Int]]? = hullOrdered(distinct, reach: reach)
                var signed: [GridPoint] = []
                for point in ordered ?? distinct {
                    signed.append(GridPoint(x: octant.signs[0] * point[0], y: octant.signs[1] * point[1],
                                            z: octant.signs[2] * point[2]))
                }
                kept.append(WavefrontFacet(octant: index, signs: octant.signs, points: signed,
                                           ordered: ordered != nil))
            }
            if !kept.isEmpty {
                radii.append(numerator)
                facets.append(kept)
            }
        }
        return WavefrontCrestShell(waveNumber: waveNumber, scale: scale, radii: radii, facets: facets)
    }

    /// The distinct points of {u in [0, e₀] × [0, e₁] × [0, e₂], u₀ + u₁ + u₂ = `reach`} on the box's edges (exact
    /// `[Int]` equality), ordered as a convex polygon by the shared `ConvexHull2D.hull` of their (u₀, u₁) projection;
    /// fewer than 3 distinct points are returned as found. Cost: O(1). Deterministic.
    static func slicePoints(extent: [Int], reach: Int) -> [[Int]] {
        let distinct: [[Int]] = distinctSlicePoints(extent: extent, reach: reach)
        guard distinct.count >= 3 else { return distinct }
        // The hull keeps every distinct point (research D4); the found order is only a fallback for the record.
        return hullOrdered(distinct, reach: reach) ?? distinct
    }

    /// The distinct points of the plane u₀ + u₁ + u₂ = `reach` on the 12 edges of the box [0, e₀] × [0, e₁] × [0, e₂]:
    /// per edge two coordinates fixed at 0 or their extent and the third solved; duplicates removed by `[Int]`
    /// equality, in the order found. Cost: O(1). Deterministic (integers only).
    static func distinctSlicePoints(extent: [Int], reach: Int) -> [[Int]] {
        var found: [[Int]] = []
        for i in 0..<3 {
            let j: Int = (i + 1) % 3
            let k: Int = (i + 2) % 3
            for a in [0, extent[j]] {
                for b in [0, extent[k]] {
                    let ui: Int = reach - a - b
                    guard ui >= 0, ui <= extent[i] else { continue }
                    var point: [Int] = [0, 0, 0]
                    point[i] = ui
                    point[j] = a
                    point[k] = b
                    if !found.contains(point) { found.append(point) }
                }
            }
        }
        return found
    }

    /// `distinct` (points of the plane u₀ + u₁ + u₂ = `reach`) ordered by the shared `ConvexHull2D.hull` of their
    /// (u₀, u₁) projection, counter-clockwise from the lexicographically smallest, with u₂ restored as `reach` − u₀ −
    /// u₁ in integers; nil when the hull does not keep every point. The coordinates are integers of at most 42, so the
    /// hull's turns are exact and no three distinct facet points are collinear (research D4): nil cannot occur for a
    /// facet, and `shellsMesh` refuses such a facet rather than draw it. Cost: O(n log n), n ≤ 6. Deterministic.
    static func hullOrdered(_ distinct: [[Int]], reach: Int) -> [[Int]]? {
        var projected: [Vec2] = []
        for point in distinct { projected.append(Vec2(Double(point[0]), Double(point[1]))) }
        let hull: [Vec2] = ConvexHull2D.hull(projected)
        guard hull.count == distinct.count else { return nil }
        var ordered: [[Int]] = []
        for corner in hull {
            let u0: Int = Int(corner.x)
            let u1: Int = Int(corner.y)
            ordered.append([u0, u1, reach - u0 - u1])
        }
        return ordered
    }

    /// The world offset of a lattice displacement (dx, dy, dz) in units of 1 ÷ `scale`: (dx, dz, −dy) ÷ `scale`.
    /// Cost: O(1). Deterministic (three correctly rounded divisions).
    static func worldOffset(_ d: GridPoint, scale: Int) -> Vec3 {
        let s: Double = Double(scale)
        return Vec3(Double(d.x) / s, Double(d.z) / s, -Double(d.y) / s)
    }

    /// The shells mesh of `shell` around the world centre `centre`: one slab per facet in radius and octant order,
    /// merged; the world normal of octant σ is (σx, σz, −σy) ÷ √3. Cost: O(facets). Deterministic.
    /// - Throws: `MeshError` from a slab or the merge; `.invalidInput` for a facet the hull did not order (cannot
    ///   occur, research D4), which the caller reports as `.mesh(part: "shells <k>", …)`.
    static func shellsMesh(_ shell: WavefrontCrestShell, centre: Vec3) throws(MeshError) -> Mesh {
        var slabs: [Mesh] = []
        let root3: Double = Double(3).squareRoot()
        for ring in shell.facets {
            for facet in ring {
                // Unreachable: the hull keeps every distinct facet point (research D4).
                guard facet.ordered else { throw .invalidInput("crest facet \(facet.octant) is not a convex polygon") }
                var points: [Vec3] = []
                for point in facet.points { points.append(centre + worldOffset(point, scale: shell.scale)) }
                let normal: Vec3 = Vec3(Double(facet.signs[0]) / root3, Double(facet.signs[2]) / root3,
                                        -Double(facet.signs[1]) / root3)
                slabs.append(try facetSlab(points, normal: normal))
            }
        }
        return try Mesh.merged(slabs)
    }

    /// One facet slab: the polygon `points` (world, on a plane of unit `normal`) extruded `slab` thick, centred on
    /// the plane, through the right-handed frame (e₂, e₁, normal) of `Mesh.orthonormalFrame(normal)`: each position
    /// maps to o + e₂ x + e₁ y + n z (o the centroid) and each normal to e₂ x + e₁ y + n z, a proper rotation, so
    /// closure and winding survive. Cost: O(points). Deterministic.
    /// - Throws: the extrusion's `MeshError`.
    static func facetSlab(_ points: [Vec3], normal: Vec3) throws(MeshError) -> Mesh {
        var sum: Vec3 = Vec3.zero
        for p in points { sum += p }
        let origin: Vec3 = sum / Double(points.count)
        let frame: (e1: Vec3, e2: Vec3) = Mesh.orthonormalFrame(normal)
        var outline: [Vec2] = []
        for p in points {
            let d: Vec3 = p - origin
            outline.append(Vec2(d.dot(frame.e2), d.dot(frame.e1)))
        }
        var mesh: Mesh = try Mesh.extrusion(outline: outline, depth: slab, caps: true)
        for i in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[i]
            mesh.positions[i] = origin + frame.e2 * p.x + frame.e1 * p.y + normal * p.z
            let n: Vec3 = mesh.normals[i]
            mesh.normals[i] = frame.e2 * n.x + frame.e1 * n.y + normal * n.z
        }
        return mesh
    }

    // MARK: Part shapes

    /// A source: body, oscillator ring and hand, merged. Cost: O(segments² + samples · sides). Deterministic.
    /// - Throws: `MeshError` from a builder or the merge (cannot occur, research D13).
    static func sourceMesh(centre: Vec3, phase: Int, anchored: Bool, locked: Bool,
                           detail: WavefrontSceneDetail) throws(MeshError) -> Mesh {
        let body: Mesh = try bodyMesh(centre: centre, anchored: anchored, detail: detail)
        let ring: Mesh = try oscillatorMesh(centre: centre, phase: phase, detail: detail)
        let hand: Mesh = try handMesh(centre: centre, phase: phase, locked: locked, detail: detail)
        return try Mesh.merged([body, ring, hand])
    }

    /// A source body at `centre`: a bevelled cube of edge 0.32 (bevel 0.06) when anchored, else a sphere of radius
    /// 0.18. Cost: O(segments²). Deterministic.
    /// - Throws: the builder's `MeshError` (cannot occur, research D13).
    static func bodyMesh(centre: Vec3, anchored: Bool, detail: WavefrontSceneDetail) throws(MeshError) -> Mesh {
        if anchored {
            return try Mesh.bevelledBox(size: Vec3(0.32, 0.32, 0.32), radius: 0.06,
                                        segments: detail.bevelSegments).translated(by: centre)
        }
        return try Mesh.sphere(centre: centre, radius: 0.18, segments: detail.sphereSegments)
    }

    /// The closed oscillator tube (radius 0.025) through the N samples c + (0.30 sin θ, 0.05 cos(θ − α), −0.30 cos θ),
    /// θ = 2π j ÷ N, α = 2π φ ÷ 12 (research D2). Cost: O(samples · sides). Deterministic.
    /// - Throws: the tube's `MeshError` (cannot occur, research D13).
    static func oscillatorMesh(centre: Vec3, phase: Int, detail: WavefrontSceneDetail) throws(MeshError) -> Mesh {
        let alpha: Double = 2 * Double.pi * Double(phase) / 12
        var path: [Vec3] = []
        for j in 0..<detail.oscillatorSamples {
            let theta: Double = 2 * Double.pi * Double(j) / Double(detail.oscillatorSamples)
            path.append(centre + Vec3(0.30 * sin(theta), 0.05 * cos(theta - alpha), -0.30 * cos(theta)))
        }
        return try Mesh.tube(path: path, radius: 0.025, sides: detail.tubeSides, caps: false, closed: true)
    }

    /// The dial hand at c + (0.30 sin α, 0.24, −0.30 cos α): `Mesh.dialMark`, a ball of radius 0.05 when the dial
    /// turns, a bevelled cube of edge 0.09 (bevel 0.02) when it is locked. Cost: O(segments²). Deterministic.
    /// - Throws: the dial mark's `MeshError` (cannot occur, research D13).
    static func handMesh(centre: Vec3, phase: Int, locked: Bool,
                         detail: WavefrontSceneDetail) throws(MeshError) -> Mesh {
        let alpha: Double = 2 * Double.pi * Double(phase) / 12
        return try Mesh.dialMark(at: centre + Vec3(0.30 * sin(alpha), 0.24, -0.30 * cos(alpha)), adjustable: !locked,
                                 radius: 0.05, cubeSize: 0.09, cubeBevel: 0.02, sphereSegments: detail.sphereSegments,
                                 bevelSegments: detail.bevelSegments)
    }

    /// The rocks: one bevelled block of edge 0.40 (bevel 0.06) per centre, merged. Cost: O(rocks · segments²).
    /// - Throws: `MeshError` from a builder or the merge (an empty list: the caller builds rocks only when present).
    static func rocksMesh(_ centres: [Vec3], detail: WavefrontSceneDetail) throws(MeshError) -> Mesh {
        var blocks: [Mesh] = []
        for centre in centres {
            blocks.append(try Mesh.bevelledBox(size: Vec3(0.40, 0.40, 0.40), radius: 0.06,
                                               segments: detail.bevelSegments).translated(by: centre))
        }
        return try Mesh.merged(blocks)
    }

    /// The marks: a round ring (`Mesh.band` 0.30 … 0.40, y −0.46 … −0.42, ring segments) per target centre and a
    /// square frame (the same band, 4 segments) per forbidden centre, both on the cell's floor, merged.
    /// Cost: O(marks · segments). Deterministic.
    /// - Throws: `MeshError` from a band or the merge (cannot occur: every level has a target, research D13).
    static func marksMesh(targets: [Vec3], forbidden: [Vec3], detail: WavefrontSceneDetail) throws(MeshError) -> Mesh {
        var rings: [Mesh] = []
        for centre in targets {
            rings.append(try Mesh.band(inner: 0.30, outer: 0.40, bottom: -0.46, top: -0.42,
                                       segments: detail.ringSegments).translated(by: centre))
        }
        for centre in forbidden {
            rings.append(try Mesh.band(inner: 0.30, outer: 0.40, bottom: -0.46, top: -0.42,
                                       segments: 4).translated(by: centre))
        }
        return try Mesh.merged(rings)
    }

    /// The nodes: one bead of radius 0.08 at 0.38 above each centre, merged. Cost: O(nodes · segments²).
    /// - Throws: `MeshError` from a sphere or the merge (an empty list: the caller builds nodes only when present).
    static func nodesMesh(_ centres: [Vec3], detail: WavefrontSceneDetail) throws(MeshError) -> Mesh {
        var beads: [Mesh] = []
        for centre in centres {
            beads.append(try Mesh.sphere(centre: centre + Vec3(0, 0.38, 0), radius: 0.08,
                                         segments: detail.sphereSegments))
        }
        return try Mesh.merged(beads)
    }

    /// The colour role of a kind. Cost: O(1).
    static func role(_ kind: WavefrontPartKind) -> WavefrontColorRole {
        switch kind {
        case .ground: return .ground
        case .rocks: return .rock
        case .marks: return .mark
        case .source: return .source
        case .shells: return .shell
        case .nodes: return .node
        }
    }

    /// `SceneMeshBuild.closed` named "<kind> <index>": the build and its closed validation. Cost: the build.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a builder error or an open or invalid mesh.
    static func closedMesh(_ kind: WavefrontPartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(WavefrontWeaverSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: WavefrontWeaverSceneError.self, make)
    }

    /// A cached build's untyped error (`MeshCache.mesh(for:build:)` rethrows untyped) as `.mesh(part:reason:)`,
    /// keeping a scene error's own reason. Cost: O(1).
    static func cacheFailure(_ error: any Error, part: String) -> WavefrontWeaverSceneError {
        if let scene = error as? WavefrontWeaverSceneError, case .mesh(_, let reason) = scene {
            return .mesh(part: part, reason: reason)
        }
        // Unreachable: the cached build is `closedMesh`, which throws only `.mesh(part:reason:)`.
        return .mesh(part: part, reason: "\(error)")
    }

    // MARK: Probe seams

    /// The 12 pieces of the probe's `PROBE piece` line in order (ground, rock, target-ring, forbidden-frame,
    /// movable-body, anchored-body, oscillator, tunable-hand, locked-hand, node-bead, facet-3, facet-6) on detail row
    /// `row`, from the compiler's own part builders: facet-3 is the first facet of a 4 × 4 × 4 lattice at cell
    /// (0, 0, 0) with λ 2 (k 6) and φ 6; facet-6 the first 6-point facet of λ 3 (k 4) and φ 3. Cost: 12 builds.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part: <name>, …)` from a builder (cannot occur, research D13).
    static func pieceMeshes(row: Int) throws(WavefrontWeaverSceneError) -> [(name: String, mesh: Mesh)] {
        guard row >= 0, row < WavefrontSceneDetail.table.count else { throw .tier(row) }
        let detail: WavefrontSceneDetail = WavefrontSceneDetail.table[row]
        let c: Vec3 = Vec3(0, layerLift, 0)
        let corner: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        let cube: GridPoint = GridPoint(x: 4, y: 4, z: 4)
        let triangle: WavefrontCrestShell = crestShell(size: cube, waveNumber: 6, cell: corner, phase: 6)
        let hexagon: WavefrontCrestShell = crestShell(size: cube, waveNumber: 4, cell: corner, phase: 3)
        var three: (radius: Int, facet: WavefrontFacet)?
        if let radius = triangle.radii.first, let facet = triangle.facets.first?.first { three = (radius, facet) }
        var six: (radius: Int, facet: WavefrontFacet)?
        for (ring, facets) in hexagon.facets.enumerated() where six == nil {
            for facet in facets where six == nil && facet.points.count == 6 { six = (hexagon.radii[ring], facet) }
        }
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(WavefrontWeaverSceneError) {
            pieces.append((name: name, mesh: try SceneMeshBuild.closed(name, as: WavefrontWeaverSceneError.self, make)))
        }
        func facetPiece(_ found: (radius: Int, facet: WavefrontFacet)?, waveNumber: Int) throws(MeshError) -> Mesh {
            // Unreachable: both shells hold the facet (research D2: 3 and 6 points at these settings).
            guard let found else { throw .invalidInput("probe facet missing") }
            let shell: WavefrontCrestShell = WavefrontCrestShell(waveNumber: waveNumber, scale: 2 * waveNumber,
                                                                 radii: [found.radius], facets: [[found.facet]])
            return try shellsMesh(shell, centre: c)
        }
        try add("ground") { () throws(MeshError) -> Mesh in
            try LatticeLayout.bed(size: GridPoint(x: 1, y: 1, z: 1), margin: bedMargin, thickness: bedThickness)
        }
        try add("rock") { () throws(MeshError) -> Mesh in try rocksMesh([c], detail: detail) }
        try add("target-ring") { () throws(MeshError) -> Mesh in
            try marksMesh(targets: [c], forbidden: [], detail: detail)
        }
        try add("forbidden-frame") { () throws(MeshError) -> Mesh in
            try marksMesh(targets: [], forbidden: [c], detail: detail)
        }
        try add("movable-body") { () throws(MeshError) -> Mesh in
            try bodyMesh(centre: c, anchored: false, detail: detail)
        }
        try add("anchored-body") { () throws(MeshError) -> Mesh in
            try bodyMesh(centre: c, anchored: true, detail: detail)
        }
        try add("oscillator") { () throws(MeshError) -> Mesh in
            try oscillatorMesh(centre: c, phase: 0, detail: detail)
        }
        try add("tunable-hand") { () throws(MeshError) -> Mesh in
            try handMesh(centre: c, phase: 0, locked: false, detail: detail)
        }
        try add("locked-hand") { () throws(MeshError) -> Mesh in
            try handMesh(centre: c, phase: 0, locked: true, detail: detail)
        }
        try add("node-bead") { () throws(MeshError) -> Mesh in try nodesMesh([c], detail: detail) }
        try add("facet-3") { () throws(MeshError) -> Mesh in try facetPiece(three, waveNumber: 6) }
        try add("facet-6") { () throws(MeshError) -> Mesh in try facetPiece(six, waveNumber: 4) }
        return pieces
    }

    /// The 12 synthetic parts of the rules bound on detail row `row` (spec clarification 4; research D6), records
    /// "bound", on a 4 × 4 × 4 lattice: the bed, 16 rocks (cells 0 … 15), 8 targets and 8 forbidden cells (16 … 31),
    /// four anchored and locked sources (32 … 35), four copies of the largest shells part (cell 0, λ 2, φ 7) and 32
    /// crest beads (the even cells). Not a level: the shapes overlap. Cost: 12 builds.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh` from a builder (cannot occur, research D13).
    static func rulesBoundParts(row: Int) throws(WavefrontWeaverSceneError) -> [WavefrontScenePart] {
        guard row >= 0, row < WavefrontSceneDetail.table.count else { throw .tier(row) }
        let detail: WavefrontSceneDetail = WavefrontSceneDetail.table[row]
        let size: GridPoint = GridPoint(x: 4, y: 4, z: 4)
        var cells: [GridPoint] = []
        for z in 0..<4 { for y in 0..<4 { for x in 0..<4 { cells.append(GridPoint(x: x, y: y, z: z)) } } }
        func centre(_ cell: GridPoint) -> Vec3 { LatticeLayout.cellCentre(cell, size: size, lift: layerLift) }
        var parts: [WavefrontScenePart] = []
        func add(_ kind: WavefrontPartKind, _ index: Int,
                 _ make: () throws(MeshError) -> Mesh) throws(WavefrontWeaverSceneError) {
            let mesh: Mesh = try closedMesh(kind, index: index, make)
            parts.append(WavefrontScenePart(kind: kind, index: index, role: role(kind), mesh: mesh, records: "bound"))
        }
        try add(.ground, 0) { () throws(MeshError) -> Mesh in
            try LatticeLayout.bed(size: size, margin: bedMargin, thickness: bedThickness)
        }
        try add(.rocks, 0) { () throws(MeshError) -> Mesh in try rocksMesh(cells[0..<16].map(centre), detail: detail) }
        try add(.marks, 0) { () throws(MeshError) -> Mesh in
            try marksMesh(targets: cells[16..<24].map(centre), forbidden: cells[24..<32].map(centre), detail: detail)
        }
        for k in 0..<4 {
            try add(.source, k) { () throws(MeshError) -> Mesh in
                try sourceMesh(centre: centre(cells[32 + k]), phase: 0, anchored: true, locked: true, detail: detail)
            }
        }
        let largest: WavefrontCrestShell = crestShell(size: size, waveNumber: 6, cell: cells[0], phase: 7)
        for k in 0..<4 {
            try add(.shells, k) { () throws(MeshError) -> Mesh in try shellsMesh(largest, centre: centre(cells[0])) }
        }
        var crest: [Vec3] = []
        for cell in cells where (cell.x + cell.y + cell.z) % 2 == 0 { crest.append(centre(cell)) }
        try add(.nodes, 0) { () throws(MeshError) -> Mesh in try nodesMesh(crest, detail: detail) }
        return parts
    }
}

/// One kept octant facet of a crest radius: its octant (0 … 7), sign vector and polygon points as lattice
/// displacements from the source's cell centre in units of 1 ÷ (2 k), ordered as a convex polygon.
struct WavefrontFacet: Sendable, Equatable {
    /// The octant index in the order (+,+,+), (+,+,−), (+,−,+), (+,−,−), (−,+,+), (−,+,−), (−,−,+), (−,−,−).
    let octant: Int
    /// The sign vector σ of the octant (lattice x, y, z).
    let signs: [Int]
    /// The polygon's points, 3 … 6.
    let points: [GridPoint]
    /// Whether `ConvexHull2D.hull` kept every distinct point, so `points` is in polygon order (always, research D4).
    var ordered: Bool = true
}

/// A source's crest shell: per drawn radius (numerator 12 m − φ) its kept facets.
struct WavefrontCrestShell: Sendable, Equatable {
    /// The wave number k.
    let waveNumber: Int
    /// The unit of the facet points: 1 ÷ `scale`, `scale` = 2 k.
    let scale: Int
    /// The numerators of the drawn radii, ascending.
    let radii: [Int]
    /// The kept facets per drawn radius.
    let facets: [[WavefrontFacet]]
    /// The facet counts per drawn radius. Cost: O(radii).
    var facetCounts: [Int] {
        var counts: [Int] = []
        for ring in facets { counts.append(ring.count) }
        return counts
    }
}

/// One state's records, read once per snapshot.
struct WavefrontSceneRecords: Sendable, Equatable {
    /// The validated state.
    let state: WeaveState
    /// One record per source in source order.
    let sources: [WavefrontSourceRecord]
    /// One crest shell per source in source order (empty radii when no facet is kept).
    let shells: [WavefrontCrestShell]
    /// The readout's targets.
    let targets: [WeaveMarkState]
    /// The readout's forbidden cells.
    let forbidden: [WeaveMarkState]
    /// The readout's node cells, cells order.
    let nodes: [GridPoint]
    /// Every cell's intensity, cells order.
    let intensities: [Int]
    /// The judgement's canonical text.
    let judgement: String
}

/// The level-only meshes of one detail row.
struct WavefrontLevelMeshes {
    /// The bed (`LatticeLayout.bed`).
    let ground: Mesh
    /// The rocks part's mesh, nil without rocks.
    let rocks: Mesh?
    /// The marks part's mesh.
    let marks: Mesh
}

/// The scene cache of one level: the level-only meshes (ground, rocks, marks) per detail row and one `MeshCache` of
/// source and shells parts keyed `UInt64((((row · 2 + kind) · 4 + source) · 64 + cellIndex) · 12 + phase)` (kind 0
/// source, 1 shells; 24,576 distinct keys); the nodes part and the records are built per snapshot (research D7).
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache (the presenter on the main
/// actor, or one test) and never shares it. Cost: a snapshot builds only the parts it has not seen. Deterministic:
/// a snapshot equals `WavefrontWeaverSceneCompiler.compile` of the same input.
public final class WavefrontSceneCache {
    /// The entry cap of the part cache: 12 keys × 2 parts × 4 rows = 96 fit.
    static let partCapacity: Int = 128
    /// The level the cache serves.
    let level: WavefrontWeaverLevel
    /// The level's fingerprint, read once.
    let fingerprint: String
    /// The level's lattice size.
    let size: GridPoint
    /// The source and shells part meshes (least recently used evicted first past the cap).
    let partMeshes: MeshCache
    /// The level-only meshes per detail row (at most 4 entries).
    var levelMeshes: [Int: WavefrontLevelMeshes] = [:]

    /// How many times the level-only meshes of a row were built. Cost: O(1).
    public private(set) var levelBuilds: Int
    /// How many source and shells parts were built: the part cache's misses. Cost: O(1).
    public var partBuilds: Int { partMeshes.misses }

    /// An empty cache for `level` keeping at most 128 part meshes. Cost: the level fingerprint.
    public init(level: WavefrontWeaverLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.size = level.latticeSize
        self.partMeshes = MeshCache(maxEntries: Self.partCapacity)
        self.levelBuilds = 0
    }

    /// An empty cache keeping at most `partCap` part meshes (at least 1; the eviction seam).
    init(level: WavefrontWeaverLevel, partCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.size = level.latticeSize
        self.partMeshes = MeshCache(maxEntries: max(partCap, 1))
        self.levelBuilds = 0
    }

    /// The scene at `state` and `tier`, reusing cached meshes; equal to `compile`. Fail-closed order: tier, board
    /// reasons, budget lookup, records, parts per row, batch plan; a throw leaves no partial snapshot.
    /// - Throws: as `WavefrontWeaverSceneCompiler.compile`.
    public func snapshot(state: WeaveState,
                         tier: Int) throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot {
        try WavefrontWeaverSceneCompiler.validate(level, state: state, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(WavefrontWeaverSceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3 (research D13).
            throw .tier(tier)
        }
        return try planned(state: state, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam). As the public overload.
    /// - Throws: `.tier`, `.state(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    func snapshot(state: WeaveState, tier: Int,
                  budget: FamilyBudget) throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot {
        try WavefrontWeaverSceneCompiler.validate(level, state: state, tier: tier)
        return try planned(state: state, tier: tier, budget: budget)
    }

    /// The records of a validated state: the readout's marks, nodes and intensities, the judgement's canonical text,
    /// one source record and one crest shell per source. Cost: one readout, one judgement, one crest shell per source.
    func records(_ state: WeaveState) -> WavefrontSceneRecords {
        let readout: WavefrontReadout = WavefrontWeaverField.readout(level, state)
        var sources: [WavefrontSourceRecord] = []
        var shells: [WavefrontCrestShell] = []
        for source in 0..<state.positions.count {
            sources.append(WavefrontSourceRecord(source: source, cell: state.positions[source],
                                                 phase: state.phases[source],
                                                 anchored: level.anchored.contains(source),
                                                 locked: level.locked.contains(source)))
            shells.append(WavefrontWeaverSceneCompiler.crestShell(size: size, waveNumber: level.waveNumber,
                                                                  cell: state.positions[source],
                                                                  phase: state.phases[source]))
        }
        var intensities: [Int] = []
        for cell in readout.cells { intensities.append(cell.intensity) }
        return WavefrontSceneRecords(state: state, sources: sources, shells: shells, targets: readout.targets,
                                     forbidden: readout.forbidden, nodes: readout.nodes, intensities: intensities,
                                     judgement: WavefrontWeaverField.judge(level, state).canonicalText)
    }

    /// The snapshot of validated inputs: the parts row by row from `tier` until one fits `budget`
    /// (`SceneRowPlan.firstFitting`), the bounds of `MeshBounds.sphere(enclosing:)` and the shell records.
    /// - Throws: `.mesh(part:reason:)` from a part or a plan error; `.budget(tier:vertices:)` past row 3.
    func planned(state: WeaveState, tier: Int,
                 budget: FamilyBudget) throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot {
        let found: WavefrontSceneRecords = records(state)
        let fitted: (row: Int, parts: [WavefrontScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: WavefrontSceneDetail.table.count, budget: budget,
            as: WavefrontWeaverSceneError.self, mesh: { (part: WavefrontScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(WavefrontWeaverSceneError) -> [WavefrontScenePart] in
            try rowParts(row: row, records: found)
        }
        var meshes: [Mesh] = []
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        var shellRecords: [WavefrontShellRecord] = []
        for (source, shell) in found.shells.enumerated() where !shell.radii.isEmpty {
            shellRecords.append(WavefrontShellRecord(source: source, waveNumber: shell.waveNumber, radii: shell.radii,
                                                     facets: shell.facetCounts))
        }
        return WavefrontSceneSnapshot(levelFingerprint: fingerprint, state: state, tier: tier, detailTier: fitted.row,
                                      parts: fitted.parts, sources: found.sources, shells: shellRecords,
                                      targets: found.targets, forbidden: found.forbidden, nodes: found.nodes,
                                      intensities: found.intensities, judgement: found.judgement,
                                      vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                      boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in scene order: ground, rocks (when present), marks, sources, shells (sources with a
    /// facet), nodes (when present), with their records texts. Cost: the parts not cached.
    /// - Throws: `.mesh(part:reason:)` from a builder.
    func rowParts(row: Int, records: WavefrontSceneRecords) throws(WavefrontWeaverSceneError) -> [WavefrontScenePart] {
        typealias Compiler = WavefrontWeaverSceneCompiler
        let detail: WavefrontSceneDetail = WavefrontSceneDetail.table[row]
        let fixed: WavefrontLevelMeshes = try levelEntry(detail)
        var parts: [WavefrontScenePart] = []
        parts.append(WavefrontScenePart(kind: .ground, index: 0, role: .ground, mesh: fixed.ground,
                                        records: "\(size.x),\(size.y),\(size.z)"))
        if let rocks = fixed.rocks {
            var cells: [String] = []
            for cell in level.rockCells { cells.append(WavefrontSceneText.cell(Compiler.gridPoint(cell))) }
            parts.append(WavefrontScenePart(kind: .rocks, index: 0, role: .rock, mesh: rocks,
                                            records: cells.joined(separator: ";")))
        }
        var targets: [String] = []
        for (index, cell) in level.targetCells.enumerated() {
            targets.append(WavefrontSceneText.cell(Compiler.gridPoint(cell)) + records.targets[index].text)
        }
        var forbidden: [String] = []
        for (index, cell) in level.forbiddenCells.enumerated() {
            forbidden.append(WavefrontSceneText.cell(Compiler.gridPoint(cell)) + records.forbidden[index].text)
        }
        parts.append(WavefrontScenePart(kind: .marks, index: 0, role: .mark, mesh: fixed.marks,
                                        records: targets.joined(separator: ";") + "|"
                                            + forbidden.joined(separator: ";")))
        for record in records.sources {
            let mesh: Mesh = try partEntry(kind: .source, record: record, detail: detail, shell: nil)
            parts.append(WavefrontScenePart(kind: .source, index: record.source, role: .source, mesh: mesh,
                                            records: record.text))
        }
        for record in records.sources where !records.shells[record.source].radii.isEmpty {
            let shell: WavefrontCrestShell = records.shells[record.source]
            let mesh: Mesh = try partEntry(kind: .shells, record: record, detail: detail, shell: shell)
            let text: String = WavefrontShellRecord(source: record.source, waveNumber: shell.waveNumber,
                                                    radii: shell.radii, facets: shell.facetCounts).text
            parts.append(WavefrontScenePart(kind: .shells, index: record.source, role: .shell, mesh: mesh,
                                            records: text))
        }
        if !records.nodes.isEmpty {
            var centres: [Vec3] = []
            var cells: [String] = []
            for cell in records.nodes {
                centres.append(Compiler.cellCentre(level, cell))
                cells.append(WavefrontSceneText.cell(cell))
            }
            let mesh: Mesh = try Compiler.closedMesh(.nodes, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.nodesMesh(centres, detail: detail)
            }
            parts.append(WavefrontScenePart(kind: .nodes, index: 0, role: .node, mesh: mesh,
                                            records: cells.joined(separator: ";")))
        }
        return parts
    }

    /// The cached or new source or shells part of `record` on `detail`'s row, key
    /// (((row · 2 + kind) · 4 + source) · 64 + cell index) · 12 + phase. A thrown build is not stored.
    /// - Throws: `.mesh(part: "<kind> <source>", reason:)`.
    func partEntry(kind: WavefrontPartKind, record: WavefrontSourceRecord, detail: WavefrontSceneDetail,
                   shell: WavefrontCrestShell?) throws(WavefrontWeaverSceneError) -> Mesh {
        typealias Compiler = WavefrontWeaverSceneCompiler
        let kindCode: Int = kind == .source ? 0 : 1
        // The fallback is unreachable: the state was validated, so every source cell is in the lattice.
        let cellIndex: Int = level.cellIndex(record.cell) ?? 0
        let key: UInt64 = UInt64((((detail.tier * 2 + kindCode) * 4 + record.source) * 64 + cellIndex) * 12
            + record.phase)
        let centre: Vec3 = Compiler.cellCentre(level, record.cell)
        do {
            return try partMeshes.mesh(for: key) { () throws -> Mesh in
                try Compiler.closedMesh(kind, index: record.source) { () throws(MeshError) -> Mesh in
                    if let shell { return try Compiler.shellsMesh(shell, centre: centre) }
                    return try Compiler.sourceMesh(centre: centre, phase: record.phase, anchored: record.anchored,
                                                   locked: record.locked, detail: detail)
                }
            }
        } catch {
            throw Compiler.cacheFailure(error, part: "\(kind.rawValue) \(record.source)")
        }
    }

    /// The cached or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    func levelEntry(_ detail: WavefrontSceneDetail) throws(WavefrontWeaverSceneError) -> WavefrontLevelMeshes {
        typealias Compiler = WavefrontWeaverSceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let size: GridPoint = self.size
        let ground: Mesh = try Compiler.closedMesh(.ground, index: 0) { () throws(MeshError) -> Mesh in
            try LatticeLayout.bed(size: size, margin: Compiler.bedMargin, thickness: Compiler.bedThickness)
        }
        var rocks: Mesh?
        if !level.rockCells.isEmpty {
            var centres: [Vec3] = []
            for cell in level.rockCells { centres.append(Compiler.cellCentre(level, Compiler.gridPoint(cell))) }
            rocks = try Compiler.closedMesh(.rocks, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.rocksMesh(centres, detail: detail)
            }
        }
        var targets: [Vec3] = []
        for cell in level.targetCells { targets.append(Compiler.cellCentre(level, Compiler.gridPoint(cell))) }
        var forbidden: [Vec3] = []
        for cell in level.forbiddenCells { forbidden.append(Compiler.cellCentre(level, Compiler.gridPoint(cell))) }
        let marks: Mesh = try Compiler.closedMesh(.marks, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.marksMesh(targets: targets, forbidden: forbidden, detail: detail)
        }
        let entry: WavefrontLevelMeshes = WavefrontLevelMeshes(ground: ground, rocks: rocks, marks: marks)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
