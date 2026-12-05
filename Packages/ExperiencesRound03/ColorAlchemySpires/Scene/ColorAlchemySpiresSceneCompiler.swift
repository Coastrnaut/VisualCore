// ColorAlchemySpiresSceneCompiler — feature R03-G05-04 T-R03G0504-006, 008, 010, 012 (agent B) (FR-R03G0504-001 …
// 010, 012; SC-R03G0504-001 … 005, 007; clarifications 1 … 5; research D1 … D7, D9; plan §Swift boundary and
// fail-closed paths, §Analysis amendments A1 … A3; contract
// specs/r03-g05-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene compiler of Color Alchemy
// Spires and its per-level cache.
//
// Validation order (research D7): tier (0 … 3, `.tier`); the cell count of the stacks equal to rows · columns
// (`.stacks(cell: -1, reason: "count")`); then per cell in row-major order: a rock holding a disc ("rock"), a fixed
// spire whose stack differs from the level's ("fixed"), more discs than the level's heights ("height"), a disc kind
// outside the tray ("kind"); finally a tray kind overdrawn by the plinths (`.stacks(cell: -1, reason: "tray")`, which
// `ColorAlchemySpiresField.apply` never produces). The first bad value throws before any mesh is built, so the picture
// never shows a state the play could not hold.
//
// World mapping (research D1, clarification 1): one cell is one world unit, y up; cell (r, c) is centred at
// x = c − (C − 1) ÷ 2, z = r − (R − 1) ÷ 2 (row 0 north, −z). Plinth tops at y = 0.10; disc slot i spans
// 0.12 + 0.20 i … 0.28 + 0.20 i, and the beams of height i run through its centre, y = 0.20 + 0.20 i.
//
// Parts (research D2 … D4), each one closed world-space mesh drawn with the identity model matrix:
// - polygon(n, r): n points (r cos θ_j, r sin θ_j), θ_j = π/2 + 2π j ÷ n, counter-clockwise; every flat prism is
//   `Mesh.extrusion(outline:depth:caps: true)` laid flat by `Mesh.laidFlat()` ((x, y, z) → (x, z, −y), a proper
//   rotation), so vertex 0 points to world −z (north), then moved to its centre;
// - plinth c (role plinth): the base (the 8-point cut square, extruded 0.10, centred y 0.05) merged with its discs
//   bottom first; disc of tray kind k in slot i: polygon(k + 3, 0.34 − 0.04 i) extruded 0.16, centred y 0.20 + 0.20 i;
// - rock c (role rock): `Mesh.revolution` of (0, 0) → (0.40, 0) → (0.42, 0.10) → (0.30, 0.26) → (0, 0.34) with the
//   row's revolution segments, moved to the cell centre (the profile runs counter-clockwise, the shared order);
// - fixed c (role fixed): base, its level discs, and the tip revolution of (0, 0) → (0.18, 0) → (0, 0.30) whose base
//   stands 0.02 above the top of the top disc (the weld rule: no part shares a position between its shapes);
// - beam b (role beam): `Mesh.tube` (radius 0.045, the row's tube sides, caps, open) through P_0 = first centre −
//   0.75 d, the n cell centres in travel order and P_{n+1} = last centre + 0.75 d (d = +x for a row beam west to east,
//   +z for a column beam north to south), all at y = 0.20 + 0.20 h, merged with `Mesh.sphere` of radius 0.10 and the
//   row's sphere segments at P_0 and at P_{n+1}; its hues are [source] + `ColorAlchemySpiresField.trace` as raw
//   values (n + 1, analyze A3);
// - tray 0 (role tray): slot k at x = (k − (K − 1) ÷ 2) · 0.90, z = (R − 1) ÷ 2 + 1.10: a pad polygon(k + 3, 0.36)
//   extruded 0.04 (y 0 … 0.04), holding `trayLeft[k]` discs polygon(k + 3, 0.28) extruded 0.05, disc j centred at
//   y 0.085 + 0.07 j (0.06 + 0.07 j … 0.11 + 0.07 j); all pads and discs merged in slot order.
// Disc, base and pad outlines are never reduced; only tube sides, revolution and sphere segments follow the row.
// Each part's mesh is validated once, with closure required, when it is built (`.mesh(part: "<kind> <index>",
// reason:)` with `MeshError.summary` or `MeshReport.firstLine`); cached parts are never validated again.
//
// Budget (research D5): `BatchPlanner.plan` with one opaque identity-model `DrawItem` per part (the plan of opaque
// items does not depend on the view, so the identity view is used) against the requested tier's "Chromatic logic"
// budget; while the plan exceeds it, the next detail row is used; past row 3 the scene is refused with
// `.budget(tier:vertices:)`; any other plan error is `.mesh(part: "scene", reason: BatchPlanError.summary)`.
// Bounds: `MeshBounds.sphere(enclosing:)` of every part mesh. Digest (research D6): `StableHash.sha256Hex` of
// "cas-scene 1\n<tier> <detailTier>\n" and one line per part "<kind> <index> <mesh digest>" (a beam adds
// " hues <h0>,<h1>,…") ending in "\n", computed when read. Cache (research D9, FR-R03G0504-009): rocks, fixed spires,
// plinth bases and beam meshes once per detail row; each plinth part per (row, cell, stack); the tray part per (row,
// trayLeft); beam hues per snapshot (they are truth of the stacks, not geometry). `compile` runs a fresh cache and
// every part comes from the same builders, so a cache snapshot equals `compile` bit for bit.
import ColorAlchemySpiresCore
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Color Alchemy Spires (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum ColorAlchemySpiresSceneCompiler {
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .chromaticLogic
    /// The base outline: a square of half-side 0.42 with corners cut by 0.08, counter-clockwise (research D2).
    static let baseOutline: [Vec2] = [
        Vec2(0.34, 0.42), Vec2(-0.34, 0.42), Vec2(-0.42, 0.34), Vec2(-0.42, -0.34),
        Vec2(-0.34, -0.42), Vec2(0.34, -0.42), Vec2(0.42, -0.34), Vec2(0.42, 0.34),
    ]
    /// The depth of a base (along world y after laying it flat), world units.
    static let baseDepth: Double = 0.10
    /// The height of a base's centre, world units (it spans y 0 … 0.10).
    static let baseCentre: Double = 0.05
    /// The depth of a board disc, world units.
    static let discDepth: Double = 0.16
    /// The circumradius of a disc in slot 0, world units.
    static let discRadius: Double = 0.34
    /// How much the circumradius shrinks per slot, world units (the taper of a spire).
    static let discTaper: Double = 0.04
    /// The rock profile (radius, height), bottom pole first: counter-clockwise around the region it bounds.
    static let rockProfile: [Vec2] = [Vec2(0, 0), Vec2(0.40, 0), Vec2(0.42, 0.10), Vec2(0.30, 0.26), Vec2(0, 0.34)]
    /// The fixed-spire tip profile (radius, height), bottom pole first: counter-clockwise.
    static let tipProfile: [Vec2] = [Vec2(0, 0), Vec2(0.18, 0), Vec2(0, 0.30)]
    /// The gap between the top of a fixed spire's top disc and its tip, world units.
    static let tipGap: Double = 0.02
    /// The radius of a beam tube, world units.
    static let beamRadius: Double = 0.045
    /// The radius of a beam's emitter and receiver spheres, world units.
    static let emitterRadius: Double = 0.10
    /// The distance of the emitter before the first cell centre and of the receiver past the last, world units.
    static let emitterReach: Double = 0.75
    /// The distance of the tray row south of the last board row, world units.
    static let trayGap: Double = 1.10
    /// The distance between two tray slots, world units.
    static let traySpacing: Double = 0.90
    /// The circumradius of a tray pad, world units.
    static let padRadius: Double = 0.36
    /// The depth of a tray pad, world units.
    static let padDepth: Double = 0.04
    /// The height of a tray pad's centre, world units (it spans y 0 … 0.04).
    static let padCentre: Double = 0.02
    /// The circumradius of a tray disc, world units.
    static let trayDiscRadius: Double = 0.28
    /// The depth of a tray disc, world units.
    static let trayDiscDepth: Double = 0.05
    /// The height of tray disc 0's centre, world units (it spans y 0.06 … 0.11).
    static let trayDiscBase: Double = 0.085
    /// The rise from one tray disc to the next, world units.
    static let trayDiscStep: Double = 0.07

    /// The world centre of `cell` at y = 0: x = c − (C − 1) ÷ 2, z = r − (R − 1) ÷ 2 with r = cell ÷ C and
    /// c = cell mod C (research D1).
    ///
    /// Range: `cell` 0 ..< rows · columns (other values give the same arithmetic, never a trap). Cost: O(1).
    /// Deterministic: exact in `Double` (halves of small integers).
    public static func cellCentre(_ level: ColorAlchemySpiresLevel, cell: Int) -> Vec3 {
        let row: Int = cell / level.columns
        let column: Int = cell % level.columns
        return Vec3(Double(column) - Double(level.columns - 1) / 2, 0, Double(row) - Double(level.rows - 1) / 2)
    }

    /// The world height of disc slot `slot`'s centre and of the beams of height `slot`: 0.20 + 0.20 · slot.
    ///
    /// Range: `slot` 0 … 2 for a level (any integer is computed). Cost: O(1). Deterministic.
    public static func slotCentre(_ slot: Int) -> Double {
        0.20 + 0.20 * Double(slot)
    }

    /// The side count of tray kind `kind`'s glyph prism: kind + 3 (3 … 8 for kinds 0 … 5), never reduced.
    ///
    /// Range: `kind` 0 … 5 for a level (any integer is computed). Cost: O(1). Deterministic.
    public static func sides(kind: Int) -> Int {
        kind + 3
    }

    /// The scene of `level` at `stacks` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `stacks` one stack per cell, rocks empty, fixed spires as the level, at most `heights`
    /// discs of tray kinds, no tray kind overdrawn (validated in the order of research D7). Deterministic. Cost:
    /// O(cells · heights + beams · (line · tube sides + sphere segments²) + rocks and tips · revolution segments +
    /// tray discs) per detail row tried (at most 4), plus one validation pass per mesh.
    /// - Throws: `.tier` or `.stacks` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                               tier: Int) throws(ColorAlchemySpiresSceneError) -> SpireSceneSnapshot {
        var cache: SpireSceneCache = SpireSceneCache(level: level)
        return try cache.snapshot(stacks: stacks, tier: tier)
    }

    /// The scene as `compile(_:stacks:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks, tier: Int,
                        budget: FamilyBudget) throws(ColorAlchemySpiresSceneError) -> SpireSceneSnapshot {
        var cache: SpireSceneCache = SpireSceneCache(level: level)
        return try cache.snapshot(stacks: stacks, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere
    /// (yaw 0.6, pitch 0.35, 2.2 radii, field of view π/3).
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: SpireSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D7: tier, cell count, then per cell "rock", "fixed", "height",
    /// "kind", and last a tray kind overdrawn by the plinths ("tray").
    ///
    /// Cost: O(cells · heights + kinds). Deterministic. - Throws: the first refused input.
    static func validate(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                         tier: Int) throws(ColorAlchemySpiresSceneError) {
        guard tier >= 0, tier < SpireSceneDetail.table.count else { throw .tier(tier) }
        guard stacks.cells.count == level.cells.count else { throw .stacks(cell: -1, reason: "count") }
        for cell in 0..<level.cells.count {
            let shape: SpireCell = level.cells[cell]
            let stack: [Int] = stacks.cells[cell]
            if shape.kind == .rock && !stack.isEmpty { throw .stacks(cell: cell, reason: "rock") }
            if shape.kind == .fixed && stack != shape.stack { throw .stacks(cell: cell, reason: "fixed") }
            if stack.count > level.heights { throw .stacks(cell: cell, reason: "height") }
            for disc in stack where disc < 0 || disc >= level.tray.count {
                throw .stacks(cell: cell, reason: "kind")
            }
        }
        for left in ColorAlchemySpiresField.trayLeft(level, stacks: stacks) where left < 0 {
            throw .stacks(cell: -1, reason: "tray")
        }
    }

    // MARK: Shapes

    /// The regular polygon of `n` points at circumradius `r`: θ_j = π/2 + 2π j ÷ n, counter-clockwise (research D2).
    ///
    /// Range: `n` ≥ 3, `r` > 0. Cost: O(n). Deterministic.
    static func polygon(_ n: Int, _ r: Double) -> [Vec2] {
        var points: [Vec2] = []
        points.reserveCapacity(n)
        for j in 0..<n {
            let angle: Double = Double.pi / 2 + 2 * Double.pi * Double(j) / Double(n)
            points.append(Vec2(r * cos(angle), r * sin(angle)))
        }
        return points
    }

    /// A flat prism: `outline` extruded `depth` with caps, laid flat (`Mesh.laidFlat()`, outline vertex (0, r) to
    /// world −z) and centred at `centre`: forwards to the shared `Mesh.flatPrism` (R03-G06-04, research D10).
    ///
    /// Range: a simple counter-clockwise outline; `depth` > 0. Cost: O(outline). Deterministic.
    /// - Throws: `MeshError` from the extrusion.
    static func prism(_ outline: [Vec2], depth: Double, centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.flatPrism(outline: outline, depth: depth, centre: centre)
    }

    /// The base of `cell`: the cut square extruded 0.10, centred at (x, 0.05, z). Not validated alone (its part is).
    ///
    /// Cost: O(1). Deterministic. - Throws: `MeshError` from the extrusion.
    static func base(_ level: ColorAlchemySpiresLevel, cell: Int) throws(MeshError) -> Mesh {
        let centre: Vec3 = cellCentre(level, cell: cell)
        return try prism(baseOutline, depth: baseDepth, centre: Vec3(centre.x, baseCentre, centre.z))
    }

    /// The discs of `stack` on `cell`, bottom first: tray kind k in slot i is polygon(k + 3, 0.34 − 0.04 i) extruded
    /// 0.16 and centred at (x, 0.20 + 0.20 i, z).
    ///
    /// Range: a validated stack (kinds 0 … 5, at most 3 discs). Cost: O(Σ sides). Deterministic.
    /// - Throws: `MeshError` from the extrusions.
    static func discs(_ level: ColorAlchemySpiresLevel, cell: Int, stack: [Int]) throws(MeshError) -> [Mesh] {
        let centre: Vec3 = cellCentre(level, cell: cell)
        var meshes: [Mesh] = []
        meshes.reserveCapacity(stack.count)
        for slot in 0..<stack.count {
            let outline: [Vec2] = polygon(sides(kind: stack[slot]), discRadius - discTaper * Double(slot))
            meshes.append(try prism(outline, depth: discDepth, centre: Vec3(centre.x, slotCentre(slot), centre.z)))
        }
        return meshes
    }

    // MARK: Parts

    /// The plinth part of `cell` holding `stack`: its cached `base` merged with its discs, bottom first.
    ///
    /// Range: `cell` a plinth; a validated `stack`. Cost: O(base + Σ disc sides). Deterministic.
    /// - Throws: `.mesh(part: "plinth <cell>", …)`.
    static func plinthPart(_ level: ColorAlchemySpiresLevel, cell: Int, stack: [Int],
                           base: Mesh) throws(ColorAlchemySpiresSceneError) -> SpireScenePart {
        let name: String = "\(SpirePartKind.plinth.rawValue) \(cell)"
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.merged([base] + (try discs(level, cell: cell, stack: stack)))
        }
        return SpireScenePart(kind: .plinth, index: cell, role: .plinth, mesh: mesh)
    }

    /// The rock part of `cell`: the revolved rock profile with the row's revolution segments at the cell centre.
    ///
    /// Range: `cell` a rock. Cost: O(revolution segments · 5). Deterministic.
    /// - Throws: `.mesh(part: "rock <cell>", …)`.
    static func rockPart(_ level: ColorAlchemySpiresLevel, cell: Int,
                         detail: SpireSceneDetail) throws(ColorAlchemySpiresSceneError) -> SpireScenePart {
        let name: String = "\(SpirePartKind.rock.rawValue) \(cell)"
        let centre: Vec3 = cellCentre(level, cell: cell)
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            let rock: Mesh = try Mesh.revolution(profile: rockProfile, segments: detail.revolutionSegments)
            return rock.translated(by: centre)
        }
        return SpireScenePart(kind: .rock, index: cell, role: .rock, mesh: mesh)
    }

    /// The fixed-spire part of `cell`: base, the level's discs bottom first, and the tip revolution (the row's
    /// revolution segments) whose base stands 0.02 above the top of the top disc (0.02 above the base for an empty
    /// stack, which a checked level never holds).
    ///
    /// Range: `cell` a fixed spire. Cost: O(base + Σ disc sides + revolution segments · 3). Deterministic.
    /// - Throws: `.mesh(part: "fixed <cell>", …)`.
    static func fixedPart(_ level: ColorAlchemySpiresLevel, cell: Int,
                          detail: SpireSceneDetail) throws(ColorAlchemySpiresSceneError) -> SpireScenePart {
        let name: String = "\(SpirePartKind.fixed.rawValue) \(cell)"
        let stack: [Int] = level.cells[cell].stack
        let centre: Vec3 = cellCentre(level, cell: cell)
        let top: Double = stack.isEmpty ? baseCentre + baseDepth / 2 : slotCentre(stack.count - 1) + discDepth / 2
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            var meshes: [Mesh] = [try base(level, cell: cell)]
            meshes += try discs(level, cell: cell, stack: stack)
            let tip: Mesh = try Mesh.revolution(profile: tipProfile, segments: detail.revolutionSegments)
            meshes.append(tip.translated(by: Vec3(centre.x, top + tipGap, centre.z)))
            return try Mesh.merged(meshes)
        }
        return SpireScenePart(kind: .fixed, index: cell, role: .fixed, mesh: mesh)
    }

    /// The path of beam `beam`: P_0 = first centre − 0.75 d, the n cell centres of its line in travel order and
    /// P_{n+1} = last centre + 0.75 d (d = +x for a row beam, +z for a column beam), all at y = 0.20 + 0.20 h.
    ///
    /// Range: `beam` a level index (a line of 2 … 6 cells, so n + 2 points). Cost: O(line). Deterministic.
    static func beamPath(_ level: ColorAlchemySpiresLevel, beam: Int) -> [Vec3] {
        let light: SpireBeam = level.beams[beam]
        let line: [Int] = light.axis == .row ? level.grid.rowCells(light.index) : level.grid.columnCells(light.index)
        let height: Double = slotCentre(light.height)
        let direction: Vec3 = light.axis == .row ? Vec3(1, 0, 0) : Vec3(0, 0, 1)
        var path: [Vec3] = []
        path.reserveCapacity(line.count + 2)
        for cell in line {
            let centre: Vec3 = cellCentre(level, cell: cell)
            path.append(Vec3(centre.x, height, centre.z))
        }
        guard let first = path.first, let last = path.last else { return path }
        return [first - direction * emitterReach] + path + [last + direction * emitterReach]
    }

    /// The mesh of beam `beam`: the capped open tube of radius 0.045 with the row's tube sides along `beamPath`,
    /// merged with spheres of radius 0.10 and the row's sphere segments at the emitter and the receiver.
    ///
    /// Range: `beam` a level index. Cost: O(line · tube sides + sphere segments²). Deterministic.
    /// - Throws: `.mesh(part: "beam <beam>", …)`.
    static func beamMesh(_ level: ColorAlchemySpiresLevel, beam: Int,
                         detail: SpireSceneDetail) throws(ColorAlchemySpiresSceneError) -> Mesh {
        let name: String = "\(SpirePartKind.beam.rawValue) \(beam)"
        let path: [Vec3] = beamPath(level, beam: beam)
        return try built(name) { () throws(MeshError) -> Mesh in
            guard let first = path.first, let last = path.last else {
                throw MeshError.invalidInput("beam line is empty")
            }
            let tube: Mesh = try Mesh.tube(path: path, radius: beamRadius, sides: detail.tubeSides, caps: true,
                                           closed: false)
            let emitter: Mesh = try Mesh.sphere(centre: first, radius: emitterRadius, segments: detail.sphereSegments)
            let receiver: Mesh = try Mesh.sphere(centre: last, radius: emitterRadius, segments: detail.sphereSegments)
            return try Mesh.merged([tube, emitter, receiver])
        }
    }

    /// The segment hues of beam `beam` at `stacks`: the source, then `ColorAlchemySpiresField.trace` in travel
    /// order, as `HueStep.rawValue` (n + 1 values 0 … 11; analyze A3).
    ///
    /// Range: `beam` a level index; validated stacks. Cost: O(line). Deterministic.
    static func hues(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks, beam: Int) -> [Int] {
        var result: [Int] = [level.beams[beam].source.rawValue]
        for hue in ColorAlchemySpiresField.trace(level, stacks: stacks, beam: beam) { result.append(hue.rawValue) }
        return result
    }

    /// The tray part for `left` (one count per tray kind, each ≥ 0): per slot k its pad and `left[k]` discs, merged
    /// in slot order.
    ///
    /// Range: `left` from `ColorAlchemySpiresField.trayLeft` of validated stacks (0 … 9 each). Cost: O(Σ (1 + left)
    /// · sides). Deterministic. - Throws: `.mesh(part: "tray 0", …)`.
    static func trayPart(_ level: ColorAlchemySpiresLevel,
                         left: [Int]) throws(ColorAlchemySpiresSceneError) -> SpireScenePart {
        let name: String = "\(SpirePartKind.tray.rawValue) 0"
        let count: Int = level.tray.count
        let z: Double = Double(level.rows - 1) / 2 + trayGap
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            var meshes: [Mesh] = []
            for kind in 0..<count {
                let x: Double = (Double(kind) - Double(count - 1) / 2) * traySpacing
                let n: Int = sides(kind: kind)
                meshes.append(try prism(polygon(n, padRadius), depth: padDepth, centre: Vec3(x, padCentre, z)))
                let discCount: Int = kind < left.count ? max(0, left[kind]) : 0
                for j in 0..<discCount {
                    let y: Double = trayDiscBase + trayDiscStep * Double(j)
                    meshes.append(try prism(polygon(n, trayDiscRadius), depth: trayDiscDepth, centre: Vec3(x, y, z)))
                }
            }
            return try Mesh.merged(meshes)
        }
        return SpireScenePart(kind: .tray, index: 0, role: .tray, mesh: mesh)
    }

    // MARK: Meshes

    /// Builds a mesh with `make`, converting a build error: forwards to the shared `SceneMeshBuild.meshed`
    /// (R03-G06-04, research D10).
    ///
    /// Cost: the build. Deterministic. - Throws: `.mesh(part: name, reason:)` with `MeshError.summary`.
    static func meshed(_ name: String,
                       _ make: () throws(MeshError) -> Mesh) throws(ColorAlchemySpiresSceneError) -> Mesh {
        try SceneMeshBuild.meshed(name, as: ColorAlchemySpiresSceneError.self, make)
    }

    /// Builds a mesh with `make` and validates it closed: forwards to the shared `SceneMeshBuild.closed`
    /// (R03-G06-04, research D10).
    ///
    /// Cost: the build plus one validation pass. Deterministic.
    /// - Throws: `.mesh(part: name, reason:)` with the build error or the report's first line.
    static func built(_ name: String,
                      _ make: () throws(MeshError) -> Mesh) throws(ColorAlchemySpiresSceneError) -> Mesh {
        try SceneMeshBuild.closed(name, as: ColorAlchemySpiresSceneError.self, make)
    }

    // MARK: Digest

    /// The scene digest of research D6. Cost: O(Σ mesh vertices) for the mesh digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, parts: [SpireScenePart]) -> String {
        var text: String = "cas-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)"
            if part.kind == .beam {
                var values: [String] = []
                for hue in part.hues { values.append(String(hue)) }
                text += " hues " + values.joined(separator: ",")
            }
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D9, FR-R03G0504-009): rocks, fixed spires, plinth bases and beam meshes
/// once per detail row; each plinth part once per (row, cell, stack); the tray part once per (row, trayLeft). A stacks
/// change rebuilds only the changed plinths' parts and the tray part; beam hues are read from the trace per snapshot.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets plus the plinth and tray parts of the
/// (row, stack) combinations used. Deterministic: every snapshot equals `ColorAlchemySpiresSceneCompiler.compile` for
/// the same inputs, bit for bit.
public struct SpireSceneCache: Sendable {
    /// The stacks-independent meshes and parts of one detail row.
    struct LevelEntry: Sendable {
        /// Per cell: the rock or fixed part, nil for a plinth.
        let cells: [SpireScenePart?]
        /// Per cell: the plinth base, nil for a rock or fixed spire (validated as part of its plinth part).
        let bases: [Mesh?]
        /// Per beam in level order: its validated mesh.
        let beams: [Mesh]
    }

    /// The key of one cached plinth part.
    struct PlinthKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The plinth's cell index.
        let cell: Int
        /// The plinth's stack, bottom to top.
        let stack: [Int]
    }

    /// The key of one cached tray part.
    struct TrayKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The discs left per tray kind.
        let left: [Int]
    }

    /// The cached level.
    let level: ColorAlchemySpiresLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The stacks-independent parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The plinth parts per (row, cell, stack).
    var plinthParts: [PlinthKey: SpireScenePart] = [:]
    /// The tray parts per (row, trayLeft).
    var trayParts: [TrayKey: SpireScenePart] = [:]

    /// How many times the stacks-independent parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many plinth parts were built (once per (row, cell, stack) used). Cost: O(1).
    public private(set) var plinthBuilds: Int = 0
    /// How many tray parts were built (once per (row, trayLeft) used). Cost: O(1).
    public private(set) var trayBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint. Cost: O(level size) for the fingerprint. Deterministic.
    public init(level: ColorAlchemySpiresLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
    }

    /// The scene at `stacks` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `ColorAlchemySpiresSceneCompiler.compile`; the result equals it. Cost: the
    /// parts of a row or stack not used before, the beam traces, the bounds pass and one batch plan per row tried.
    /// - Throws: as `ColorAlchemySpiresSceneCompiler.compile`.
    public mutating func snapshot(stacks: SpireStacks,
                                  tier: Int) throws(ColorAlchemySpiresSceneError) -> SpireSceneSnapshot {
        try ColorAlchemySpiresSceneCompiler.validate(level, stacks: stacks, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(ColorAlchemySpiresSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(stacks: stacks, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(stacks: SpireStacks, tier: Int,
                           budget: FamilyBudget) throws(ColorAlchemySpiresSceneError) -> SpireSceneSnapshot {
        try ColorAlchemySpiresSceneCompiler.validate(level, stacks: stacks, tier: tier)
        return try planned(stacks: stacks, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder or a plan error other than over-budget;
    /// `.budget` when row 3 does not fit.
    mutating func planned(stacks: SpireStacks, tier: Int,
                          budget: FamilyBudget) throws(ColorAlchemySpiresSceneError) -> SpireSceneSnapshot {
        let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: stacks)
        var hueLists: [[Int]] = []
        for beam in 0..<level.beams.count {
            hueLists.append(ColorAlchemySpiresSceneCompiler.hues(level, stacks: stacks, beam: beam))
        }
        var row: Int = tier
        while true {
            let detail: SpireSceneDetail = SpireSceneDetail.table[row]
            let fixed: LevelEntry = try levelEntry(detail)
            var parts: [SpireScenePart] = []
            parts.reserveCapacity(level.cells.count + level.beams.count + 1)
            for cell in 0..<level.cells.count {
                if let part = fixed.cells[cell] {
                    parts.append(part)
                } else if let base = fixed.bases[cell] {
                    parts.append(try plinthEntry(cell: cell, stack: stacks.cells[cell], base: base, row: row))
                } else {
                    throw .mesh(part: "\(SpirePartKind.plinth.rawValue) \(cell)", reason: "no cached base")
                }
            }
            for beam in 0..<level.beams.count {
                parts.append(SpireScenePart(kind: .beam, index: beam, role: .beam, mesh: fixed.beams[beam],
                                            hues: hueLists[beam]))
            }
            parts.append(try trayEntry(left: left, row: row))
            var items: [DrawItem] = []
            items.reserveCapacity(parts.count)
            for part in parts { items.append(DrawItem(mesh: part.mesh, models: [Mat4.identity], translucent: false)) }
            do throws(BatchPlanError) {
                let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
                var meshes: [Mesh] = []
                meshes.reserveCapacity(parts.count)
                for part in parts { meshes.append(part.mesh) }
                let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
                return SpireSceneSnapshot(levelFingerprint: fingerprint, stacks: stacks, tier: tier, detailTier: row,
                                          parts: parts, vertexCount: plan.vertexCount, drawCalls: plan.drawCalls,
                                          boundsCentre: sphere.centre, boundsRadius: sphere.radius)
            } catch {
                guard case .overBudget = error else {
                    throw ColorAlchemySpiresSceneError.mesh(part: "scene", reason: error.summary)
                }
                guard row + 1 < SpireSceneDetail.table.count else {
                    var vertices: Int = 0
                    for part in parts { vertices += part.mesh.positions.count }
                    throw ColorAlchemySpiresSceneError.budget(tier: tier, vertices: vertices)
                }
                row += 1
            }
        }
    }

    /// The cached or newly built plinth part of `cell` holding `stack` on detail row `row`.
    ///
    /// Cost: a build only the first time the (row, cell, stack) is used. Deterministic.
    /// - Throws: `.mesh` from the plinth builder.
    mutating func plinthEntry(cell: Int, stack: [Int], base: Mesh,
                              row: Int) throws(ColorAlchemySpiresSceneError) -> SpireScenePart {
        let key: PlinthKey = PlinthKey(row: row, cell: cell, stack: stack)
        if let part = plinthParts[key] { return part }
        let part: SpireScenePart = try ColorAlchemySpiresSceneCompiler.plinthPart(level, cell: cell, stack: stack,
                                                                                 base: base)
        plinthParts[key] = part
        plinthBuilds += 1
        return part
    }

    /// The cached or newly built tray part for `left` on detail row `row`.
    ///
    /// Cost: a build only the first time the (row, trayLeft) is used. Deterministic.
    /// - Throws: `.mesh` from the tray builder.
    mutating func trayEntry(left: [Int], row: Int) throws(ColorAlchemySpiresSceneError) -> SpireScenePart {
        let key: TrayKey = TrayKey(row: row, left: left)
        if let part = trayParts[key] { return part }
        let part: SpireScenePart = try ColorAlchemySpiresSceneCompiler.trayPart(level, left: left)
        trayParts[key] = part
        trayBuilds += 1
        return part
    }

    /// The cached or newly built stacks-independent parts of `detail`'s row: rock and fixed parts, plinth bases and
    /// beam meshes.
    ///
    /// Cost: a build only the first time a row is used. Deterministic.
    /// - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: SpireSceneDetail) throws(ColorAlchemySpiresSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        var cells: [SpireScenePart?] = []
        var bases: [Mesh?] = []
        cells.reserveCapacity(level.cells.count)
        bases.reserveCapacity(level.cells.count)
        for cell in 0..<level.cells.count {
            switch level.cells[cell].kind {
            case .plinth:
                let name: String = "\(SpirePartKind.plinth.rawValue) \(cell)"
                let shape: ColorAlchemySpiresLevel = level
                bases.append(try ColorAlchemySpiresSceneCompiler.meshed(name) { () throws(MeshError) -> Mesh in
                    try ColorAlchemySpiresSceneCompiler.base(shape, cell: cell)
                })
                cells.append(nil)
            case .rock:
                cells.append(try ColorAlchemySpiresSceneCompiler.rockPart(level, cell: cell, detail: detail))
                bases.append(nil)
            case .fixed:
                cells.append(try ColorAlchemySpiresSceneCompiler.fixedPart(level, cell: cell, detail: detail))
                bases.append(nil)
            }
        }
        var beams: [Mesh] = []
        beams.reserveCapacity(level.beams.count)
        for beam in 0..<level.beams.count {
            beams.append(try ColorAlchemySpiresSceneCompiler.beamMesh(level, beam: beam, detail: detail))
        }
        let entry: LevelEntry = LevelEntry(cells: cells, bases: bases, beams: beams)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}

/// The game's scene error as the shared mesh-build failure: `.mesh(part:reason:)` (R03-G06-04, research D10).
extension ColorAlchemySpiresSceneError: SceneMeshFailure {}
