// BesselFountainSceneCompiler — feature R03-G07-04 T-R03G0704-006, 008, 010, 012 (agent B) (FR-R03G0704-001 …
// 012; SC-R03G0704-001 … 005, 007; clarifications; research D1 … D10; contract
// specs/r03-g07-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene compiler of Bessel Fountain
// and its per-level cache.
//
// Validation order (research D9): tier (0 … 3, `.tier`); the setting's slot count equal to the level's
// (`.setting(reason: "count")`); then `BesselFountainPuzzle(level:).isBoard` (`.setting(reason: "board")`, which
// covers fixed slots, modes, ±L and the pump). The first bad value throws before any mesh is built, so the picture
// never shows a state the play could not hold.
//
// World mapping (research D1): y up, the rest plane y = 0 centred on the origin. Ring k lies at radius 0.25 k; a
// height of h units at y = h · 2⁻¹² (one multiplication by the exact 0.000244140625). Angles θ run clockwise from
// north (−z): x = r sin θ, z = −r cos θ. Slot i stands at radius 4.80, θ = π/4 + i π/2; pump tile j of P at radius
// 5.60, θ = (j − (P − 1)/2) · 0.09.
//
// Parts (research D2 … D6), each one closed world-space mesh drawn with the identity model matrix; every band is the
// shared `Mesh.band` (a solid cylinder when inner is 0):
// - basin 0 (role rim): the band r_R + 0.05 … r_R + 0.25 × −0.20 … 0.20;
// - fountain 0 (role fountain): the revolution of (0, y₀ − 0.04), (r_k, y_k − 0.04) for k = 1 … R, (r_R, y_R), (r_k,
//   y_k) for k = R − 1 … 1, (0, y₀) (research D3);
// - crowns 0 (role crowns): per crown in level order the band r_k − 0.05 … r_k + 0.05 (0 … 0.05 on ring 0) ×
//   y(low) − 0.01 … y(high) + 0.01, merged;
// - lids 0 (role lids, only when the level has a lid): per slab the band r_first − 0.10 (0 when first = 0) …
//   r_last + 0.10 × y(c) … y(c) + 0.05, merged in order (see `lidSlabs` for which lids add a slab);
// - emitter i (role emitter): the stand (plinth band 0 … 0.36 × 0 … b, then a 0.24 bevelled lock centred at b + 0.12
//   for a fixed slot or a column band 0 … 0.03 × b … b + 0.14 L + 0.08), the m mode-bead spheres (radius 0.06) at
//   y = b + 0.06 on the circle of radius 0.24 (bead j at 2π j ÷ m clockwise from north), and |ℓ| level beads at
//   top + 0.14 j (spheres of radius 0.06 for ℓ > 0, discs 0 … 0.09 × −0.015 … 0.015 for ℓ < 0), merged in that order,
//   then moved to the slot's centre (research D5);
// - pump 0 (role pump): P axis-aligned bevelled boxes 0.30 × h × 0.30 (bevel 0.04) standing on y = 0 at the tile
//   centres, h 0.40 for the first `pumpUsed` tiles and 0.12 for the rest (research D6).
// Nothing is dropped on a coarser row. Every part is built through `SceneMeshBuild.closed` (`.mesh(part: "<kind>
// <index>", reason:)`); cached parts are never validated again.
//
// Budget (research D7): `SceneRowPlan.firstFitting` from the requested tier over the 4 detail rows against the tier's
// "Wave mathematics" budget (`FamilyBudget.round3(.waveMathematics, tier:)`); past row 3 `.budget(tier:vertices:)`.
// Bounds: `MeshBounds.sphere(enclosing:)` of every part mesh. Digest (research D8): `StableHash.sha256Hex` of
// "bf-scene 1\n<tier> <detailTier>\n" and one line per part, computed when read.
// Cache (research D10, FR-R03G0704-010): basin, crowns, lids and each emitter's stand once per detail row; each
// emitter part per (row, slot, term); the pump per (row, pumpUsed); the fountain per snapshot; the records from the
// judge per snapshot. `compile` runs a fresh cache and every part comes from the same builders, so a cache snapshot
// equals `compile` bit for bit.
import BesselFountainCore
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Bessel Fountain (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum BesselFountainSceneCompiler {
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .waveMathematics
    /// The radial distance between neighbouring rings, world units.
    static let ringPitch: Double = 0.25
    /// World units per height unit: 0.25 ÷ 1,024 = 2⁻¹², exact in binary floating point.
    static let heightScale: Double = 0.000244140625
    /// The rim hoop's inner radius beyond the last ring, world units.
    static let rimInner: Double = 0.05
    /// The rim hoop's outer radius beyond the last ring, world units.
    static let rimOuter: Double = 0.25
    /// The rim hoop's half height about y = 0, world units.
    static let rimHalfHeight: Double = 0.20
    /// The fountain sheet's thickness below its top row, world units.
    static let sheetThickness: Double = 0.04
    /// A crown sleeve's half width about its ring (and the ring-0 column's radius), world units.
    static let sleeveHalfWidth: Double = 0.05
    /// How far a crown sleeve reaches below its low and above its high, world units.
    static let sleeveMargin: Double = 0.01
    /// How far a lid slab reaches inside its first ring and outside its last ring, world units.
    static let slabMargin: Double = 0.10
    /// A lid slab's thickness above its ceiling, world units.
    static let slabThickness: Double = 0.05
    /// The radius of the circle the emitters stand on, world units.
    static let slotRadius: Double = 4.80
    /// The radius of a plinth, world units.
    static let plinthRadius: Double = 0.36
    /// The edge of a fixed slot's lock cube, world units.
    static let lockSize: Double = 0.24
    /// The bevel radius of the lock and of every pump tile, world units.
    static let bevelRadius: Double = 0.04
    /// The radius of a level column, world units.
    static let columnRadius: Double = 0.03
    /// The column length per step of the level limit L, world units.
    static let columnPerStep: Double = 0.14
    /// The column length beyond 0.14 L, world units.
    static let columnExtra: Double = 0.08
    /// The radius of a mode bead and of a positive level bead, world units.
    static let beadRadius: Double = 0.06
    /// The radius of the circle the mode beads sit on about the emitter's axis, world units.
    static let modeCircle: Double = 0.24
    /// The spacing of level beads above the stand's top, world units.
    static let levelPitch: Double = 0.14
    /// The radius of a negative level disc, world units.
    static let discRadius: Double = 0.09
    /// A negative level disc's half height, world units.
    static let discHalfHeight: Double = 0.015
    /// The radius of the circle the pump tiles stand on, world units.
    static let pumpRadius: Double = 5.60
    /// The angle between neighbouring pump tiles, radians.
    static let pumpStep: Double = 0.09
    /// A pump tile's width and depth, world units.
    static let tileSize: Double = 0.30
    /// The height of a used pump tile, world units.
    static let usedTileHeight: Double = 0.40
    /// The height of an unused pump tile, world units.
    static let unusedTileHeight: Double = 0.12

    /// The radius of ring `ring`: 0.25 · ring.
    ///
    /// Range: `ring` 0 … 16 for a level (any integer is computed). Cost: O(1). Deterministic.
    public static func ringRadius(_ ring: Int) -> Double {
        ringPitch * Double(ring)
    }

    /// The world height of `units` height units: units · 0.000244140625 (= 0.25 ÷ 1,024), exact for every integer.
    ///
    /// Range: any integer (|h| ≤ 12,288 for a level gives ±3.00). Cost: O(1). Deterministic.
    public static func worldHeight(_ units: Int) -> Double {
        Double(units) * heightScale
    }

    /// The centre of slot `slot`'s emitter on the rest plane: radius 4.80 at θ = π/4 + slot · π/2 clockwise from
    /// north, so slots 0 … 3 stand north-east, south-east, south-west and north-west.
    ///
    /// Range: `slot` 0 … 3 for a level (any integer is computed). Cost: O(1). Deterministic.
    public static func slotCentre(_ slot: Int) -> Vec3 {
        let theta: Double = Double.pi / 4 + Double(slot) * Double.pi / 2
        return Vec3(slotRadius * sin(theta), 0, -slotRadius * cos(theta))
    }

    /// The height of the plinth of a slot of `kind`: fixed 0.10, amplitude 0.16, full 0.28.
    ///
    /// Range: every kind. Cost: O(1). Deterministic.
    public static func plinthHeight(_ kind: SlotKind) -> Double {
        switch kind {
        case .fixed: return 0.10
        case .amplitude: return 0.16
        case .full: return 0.28
        }
    }

    /// The centre of pump tile `tile` of `pump` on the rest plane: radius 5.60 at θ = (tile − (pump − 1) ÷ 2) · 0.09
    /// clockwise from north, so the tiles are centred on north.
    ///
    /// Range: `tile` 0 ..< `pump`, `pump` 1 … 12 for a level (any integers are computed). Cost: O(1). Deterministic.
    public static func pumpTileCentre(_ tile: Int, pump: Int) -> Vec3 {
        let theta: Double = (Double(tile) - Double(pump - 1) / 2) * pumpStep
        return Vec3(pumpRadius * sin(theta), 0, -pumpRadius * cos(theta))
    }

    /// The scene of `level` at `setting` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3; `setting` one term per slot, a board of the level (validated in the order of research
    /// D9). Deterministic. Cost: O((R + crowns + lids + slots) · revolution segments + beads · sphere segments² +
    /// P · bevel segments²) per detail row tried (at most 4), plus one validation pass per mesh.
    /// - Throws: `.tier` or `.setting` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: BesselFountainLevel, setting: FountainSetting,
                               tier: Int) throws(BesselFountainSceneError) -> FountainSceneSnapshot {
        var cache: FountainSceneCache = FountainSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier)
    }

    /// The scene as `compile(_:setting:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: BesselFountainLevel, setting: FountainSetting, tier: Int,
                        budget: FamilyBudget) throws(BesselFountainSceneError) -> FountainSceneSnapshot {
        var cache: FountainSceneCache = FountainSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: FountainSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order of research D9: tier, the setting's slot count, then the board test.
    ///
    /// Cost: O(slots). Deterministic. - Throws: the first refused input.
    static func validate(_ level: BesselFountainLevel, setting: FountainSetting,
                         tier: Int) throws(BesselFountainSceneError) {
        guard tier >= 0, tier < FountainSceneDetail.table.count else { throw .tier(tier) }
        guard setting.slots.count == level.slots.count else { throw .setting(reason: "count") }
        guard BesselFountainPuzzle(level: level).isBoard(setting) else { throw .setting(reason: "board") }
    }

    // MARK: Geometry

    /// The mesh of the basin's rim hoop: the band r_R + 0.05 … r_R + 0.25 × −0.20 … 0.20 (research D4 header).
    ///
    /// Range: a checked level. Cost: O(revolution segments). Deterministic. - Throws: `MeshError` from the band.
    static func basinMesh(_ level: BesselFountainLevel, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        let rim: Double = ringRadius(level.rings)
        return try Mesh.band(inner: rim + rimInner, outer: rim + rimOuter, bottom: -rimHalfHeight,
                             top: rimHalfHeight, segments: detail.revolutionSegments)
    }

    /// The profile of the fountain sheet for ring heights `heights` (research D3): the underside from the axis out,
    /// up at the last ring, then the top row back to the axis; both ends are poles.
    ///
    /// Range: `heights` rings 0 … R with R ≥ 1. Cost: O(R). Deterministic.
    static func sheetProfile(_ heights: [Int]) -> [Vec2] {
        let rings: Int = heights.count - 1
        var profile: [Vec2] = []
        profile.reserveCapacity(2 * rings + 2)
        profile.append(Vec2(0, worldHeight(heights[0]) - sheetThickness))
        if rings >= 1 {
            for ring in 1...rings {
                profile.append(Vec2(ringRadius(ring), worldHeight(heights[ring]) - sheetThickness))
            }
            profile.append(Vec2(ringRadius(rings), worldHeight(heights[rings])))
            for ring in stride(from: rings - 1, through: 1, by: -1) {
                profile.append(Vec2(ringRadius(ring), worldHeight(heights[ring])))
            }
        }
        profile.append(Vec2(0, worldHeight(heights[0])))
        return profile
    }

    /// The mesh of the fountain sheet for ring heights `heights` (research D3). Not validated here (its part is).
    ///
    /// Range: `heights` rings 0 … R. Cost: O(R · revolution segments). Deterministic.
    /// - Throws: `MeshError` from the revolution.
    static func fountainMesh(_ heights: [Int], detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.revolution(profile: sheetProfile(heights), segments: detail.revolutionSegments)
    }

    /// The mesh of every crown: per crown in level order its sleeve (a column on ring 0) spanning its window, merged
    /// (research D4). Not validated here (its part is).
    ///
    /// Range: a checked level (1 … R + 1 crowns on distinct rings). Cost: O(crowns · revolution segments).
    /// Deterministic. - Throws: `MeshError` from a band or the merge.
    static func crownsMesh(_ level: BesselFountainLevel, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        var sleeves: [Mesh] = []
        sleeves.reserveCapacity(level.crowns.count)
        for crown in level.crowns {
            sleeves.append(try crownSleeve(crown, detail: detail))
        }
        return try Mesh.merged(sleeves)
    }

    /// The sleeve of one crown spanning its window (a solid column on ring 0); `crownsMesh` merges one per crown, and
    /// the lit look's part codes (R03-G07-05) count its vertices.
    ///
    /// Range: a checked level's crown. Cost: O(revolution segments). Deterministic. - Throws: `MeshError`.
    static func crownSleeve(_ crown: FountainCrown, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        let radius: Double = ringRadius(crown.ring)
        let inner: Double = crown.ring == 0 ? 0 : radius - sleeveHalfWidth
        return try Mesh.band(inner: inner, outer: radius + sleeveHalfWidth,
                             bottom: worldHeight(crown.low) - sleeveMargin,
                             top: worldHeight(crown.high) + sleeveMargin, segments: detail.revolutionSegments)
    }

    /// The slabs the lids part draws, as (first, last, ceiling), in the order of their first lid (research D4).
    ///
    /// One slab per distinct lid; a lid whose ring span meets that of an earlier slab with the same ceiling joins it
    /// (the slab spans both), so a lid equal to an earlier one adds nothing and no two slabs of one ceiling share a
    /// wall (two slabs sharing a wall ring would share positions and fail the closed-mesh validation). Slabs of
    /// different ceilings stay separate, even where they interpenetrate. The lid records are kept for every lid.
    ///
    /// Range: a checked level's lids (0 … 8). Cost: O(lids³) at worst, at most 512 comparisons. Deterministic.
    static func lidSlabs(_ lids: [FountainLid]) -> [FountainLid] {
        var slabs: [FountainLid] = []
        for lid in lids {
            var first: Int = lid.first
            var last: Int = lid.last
            var position: Int = slabs.count
            var index: Int = 0
            while index < slabs.count {
                let slab: FountainLid = slabs[index]
                if slab.ceiling == lid.ceiling && slab.first <= last && first <= slab.last {
                    first = min(first, slab.first)
                    last = max(last, slab.last)
                    position = min(position, index)
                    slabs.remove(at: index)
                    index = 0
                } else {
                    index += 1
                }
            }
            slabs.insert(FountainLid(first: first, last: last, ceiling: lid.ceiling), at: min(position, slabs.count))
        }
        return slabs
    }

    /// The mesh of every lid slab of `lidSlabs`, merged in order (research D4). Not validated here (its part is).
    ///
    /// Range: a checked level with at least one lid. Cost: O(lids · revolution segments). Deterministic.
    /// - Throws: `MeshError` from a band or the merge (`.invalidInput` for a level without lids).
    static func lidsMesh(_ level: BesselFountainLevel, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        let slabs: [FountainLid] = lidSlabs(level.lids)
        var meshes: [Mesh] = []
        meshes.reserveCapacity(slabs.count)
        for slab in slabs {
            meshes.append(try slabBand(slab, detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    /// The band of one slab of `lidSlabs` (a column when it starts on ring 0); `lidsMesh` merges one per slab, and
    /// the lit look's part codes (R03-G07-05) count its vertices.
    ///
    /// Range: a slab of a checked level. Cost: O(revolution segments). Deterministic. - Throws: `MeshError`.
    static func slabBand(_ slab: FountainLid, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        let inner: Double = slab.first == 0 ? 0 : ringRadius(slab.first) - slabMargin
        let bottom: Double = worldHeight(slab.ceiling)
        return try Mesh.band(inner: inner, outer: ringRadius(slab.last) + slabMargin, bottom: bottom,
                             top: bottom + slabThickness, segments: detail.revolutionSegments)
    }

    /// The height of the top of the stand of a slot of `kind` under level limit `limit`: the lock's top b + 0.24 for
    /// a fixed slot, else the column's top b + 0.14 L + 0.08.
    ///
    /// Range: every kind; `limit` 1 … 3 for a level. Cost: O(1). Deterministic.
    static func standTop(_ kind: SlotKind, limit: Int) -> Double {
        let base: Double = plinthHeight(kind)
        switch kind {
        case .fixed: return base + lockSize
        case .amplitude, .full: return base + columnPerStep * Double(limit) + columnExtra
        }
    }

    /// The stand of slot `slot` about its own axis on y = 0: the plinth, then the lock (fixed) or the level column,
    /// merged (research D5). It depends on the level only.
    ///
    /// Range: `slot` 0 ..< N. Cost: O(revolution segments + bevel segments²). Deterministic.
    /// - Throws: `MeshError` from a band, the lock or the merge.
    static func standMesh(_ level: BesselFountainLevel, slot: Int,
                          detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        let kind: SlotKind = level.slots[slot].kind
        let base: Double = plinthHeight(kind)
        let plinth: Mesh = try Mesh.band(inner: 0, outer: plinthRadius, bottom: 0, top: base,
                                         segments: detail.revolutionSegments)
        let piece: Mesh
        switch kind {
        case .fixed:
            piece = try Mesh.bevelledBox(size: Vec3(lockSize, lockSize, lockSize), radius: bevelRadius,
                                         segments: detail.bevelSegments)
                .translated(by: Vec3(0, base + lockSize / 2, 0))
        case .amplitude, .full:
            piece = try Mesh.band(inner: 0, outer: columnRadius, bottom: base, top: standTop(kind, limit: level.limit),
                                  segments: detail.revolutionSegments)
        }
        return try Mesh.merged([plinth, piece])
    }

    /// The emitter of slot `slot` showing `term`, in world coordinates: its cached `stand`, the term's mode beads and
    /// level beads, merged in that order and moved to `slotCentre(slot)` (research D5). Not validated here (its part
    /// is).
    ///
    /// Range: `slot` 0 ..< N; `term` a board term (mode 1 … 5, level −L … L). Cost: O(revolution segments + beads ·
    /// sphere segments²). Deterministic. - Throws: `MeshError` from a bead or the merge.
    static func emitterMesh(_ level: BesselFountainLevel, slot: Int, term: DrumTerm, stand: Mesh,
                            detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        let kind: SlotKind = level.slots[slot].kind
        let base: Double = plinthHeight(kind)
        let top: Double = standTop(kind, limit: level.limit)
        var meshes: [Mesh] = [stand]
        meshes.reserveCapacity(1 + max(term.mode, 0) + abs(term.level))
        if term.mode > 0 {
            for bead in 0..<term.mode {
                let angle: Double = 2 * Double.pi * Double(bead) / Double(term.mode)
                let centre: Vec3 = Vec3(modeCircle * sin(angle), base + beadRadius, -modeCircle * cos(angle))
                meshes.append(try Self.bead(centre: centre, positive: true, detail: detail))
            }
        }
        if term.level != 0 {
            for bead in 1...abs(term.level) {
                let height: Double = top + levelPitch * Double(bead)
                meshes.append(try Self.bead(centre: Vec3(0, height, 0), positive: term.level > 0, detail: detail))
            }
        }
        return try Mesh.merged(meshes).translated(by: slotCentre(slot))
    }

    /// One bead of an emitter at `centre`: a sphere of `beadRadius` (mode beads and positive level beads) or a disc
    /// of `discRadius` (negative level beads); `emitterMesh` merges them, and the lit look's part codes (R03-G07-05)
    /// count their vertices.
    ///
    /// Range: any finite centre. Cost: O(sphere segments²) or O(revolution segments). Deterministic.
    /// - Throws: `MeshError`.
    static func bead(centre: Vec3, positive: Bool, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        if positive {
            return try Mesh.sphere(centre: centre, radius: beadRadius, segments: detail.sphereSegments)
        }
        let disc: Mesh = try Mesh.band(inner: 0, outer: discRadius, bottom: -discHalfHeight, top: discHalfHeight,
                                       segments: detail.revolutionSegments)
        return disc.translated(by: centre)
    }

    /// The mesh of the pump gauge: P axis-aligned bevelled tiles at `pumpTileCentre`, standing on y = 0, the first
    /// `used` tall and the rest low, merged in tile order (research D6). Not validated here (its part is).
    ///
    /// Range: `pump` 1 … 12; `used` 0 … `pump`. Cost: O(P · bevel segments²). Deterministic.
    /// - Throws: `MeshError` from a tile or the merge.
    static func pumpMesh(pump: Int, used: Int, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        var tiles: [Mesh] = []
        tiles.reserveCapacity(max(pump, 0))
        for tile in 0..<max(pump, 0) {
            let height: Double = tile < used ? usedTileHeight : unusedTileHeight
            let centre: Vec3 = pumpTileCentre(tile, pump: pump)
            tiles.append(try pumpTile(height: height, detail: detail)
                .translated(by: Vec3(centre.x, height / 2, centre.z)))
        }
        return try Mesh.merged(tiles)
    }

    /// One pump tile of `height` about the origin; `pumpMesh` merges P of them, and the lit look's part codes
    /// (R03-G07-05) count their vertices.
    ///
    /// Range: `height` `usedTileHeight` or `unusedTileHeight`. Cost: O(bevel segments²). Deterministic.
    /// - Throws: `MeshError`.
    static func pumpTile(height: Double, detail: FountainSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.bevelledBox(size: Vec3(tileSize, height, tileSize), radius: bevelRadius,
                             segments: detail.bevelSegments)
    }

    // MARK: Parts

    /// The part `kind` with index `index` whose mesh `make` builds, validated closed under the name
    /// "<kind> <index>".
    ///
    /// Cost: the build plus one validation pass. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", …)`.
    static func part(_ kind: FountainPartKind, index: Int, role: FountainColorRole,
                     _ make: () throws(MeshError) -> Mesh) throws(BesselFountainSceneError) -> FountainScenePart {
        let name: String = "\(kind.rawValue) \(index)"
        let mesh: Mesh = try SceneMeshBuild.closed(name, as: BesselFountainSceneError.self, make)
        return FountainScenePart(kind: kind, index: index, role: role, mesh: mesh)
    }

    /// The basin part (index 0). Cost: as `basinMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "basin 0", …)`.
    static func basinPart(_ level: BesselFountainLevel,
                          detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart {
        try part(.basin, index: 0, role: .rim) { () throws(MeshError) -> Mesh in
            try basinMesh(level, detail: detail)
        }
    }

    /// The fountain part (index 0) for ring heights `heights`. Cost: as `fountainMesh` plus one validation.
    /// Deterministic. - Throws: `.mesh(part: "fountain 0", …)`.
    static func fountainPart(_ heights: [Int],
                             detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart {
        try part(.fountain, index: 0, role: .fountain) { () throws(MeshError) -> Mesh in
            try fountainMesh(heights, detail: detail)
        }
    }

    /// The crowns part (index 0). Cost: as `crownsMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "crowns 0", …)`.
    static func crownsPart(_ level: BesselFountainLevel,
                           detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart {
        try part(.crowns, index: 0, role: .crowns) { () throws(MeshError) -> Mesh in
            try crownsMesh(level, detail: detail)
        }
    }

    /// The lids part (index 0), or nil when the level has no lid. Cost: as `lidsMesh` plus one validation.
    /// Deterministic. - Throws: `.mesh(part: "lids 0", …)`.
    static func lidsPart(_ level: BesselFountainLevel,
                         detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart? {
        guard !level.lids.isEmpty else { return nil }
        return try part(.lids, index: 0, role: .lids) { () throws(MeshError) -> Mesh in
            try lidsMesh(level, detail: detail)
        }
    }

    /// The emitter part of slot `slot` showing `term` on its cached `stand`. Cost: as `emitterMesh` plus one
    /// validation. Deterministic. - Throws: `.mesh(part: "emitter <slot>", …)`.
    static func emitterPart(_ level: BesselFountainLevel, slot: Int, term: DrumTerm, stand: Mesh,
                            detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart {
        try part(.emitter, index: slot, role: .emitter) { () throws(MeshError) -> Mesh in
            try emitterMesh(level, slot: slot, term: term, stand: stand, detail: detail)
        }
    }

    /// The pump part (index 0) with `used` tiles used. Cost: as `pumpMesh` plus one validation. Deterministic.
    /// - Throws: `.mesh(part: "pump 0", …)`.
    static func pumpPart(pump: Int, used: Int,
                         detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart {
        try part(.pump, index: 0, role: .pump) { () throws(MeshError) -> Mesh in
            try pumpMesh(pump: pump, used: used, detail: detail)
        }
    }

    // MARK: Records

    /// One record per crown in level order, `height` and `passed` from `judgement.crowns`.
    ///
    /// Range: the judgement of a validated setting. Cost: O(crowns). Deterministic.
    static func crownRecords(_ level: BesselFountainLevel, judgement: FountainJudgement) -> [FountainCrownRecord] {
        var records: [FountainCrownRecord] = []
        records.reserveCapacity(level.crowns.count)
        for index in 0..<level.crowns.count {
            let crown: FountainCrown = level.crowns[index]
            let state: FountainCrownState? = index < judgement.crowns.count ? judgement.crowns[index] : nil
            let height: Int = state?.height
                ?? (crown.ring < judgement.heights.count ? judgement.heights[crown.ring] : 0)
            records.append(FountainCrownRecord(crown: index, ring: crown.ring, low: crown.low, high: crown.high,
                                               height: height, passed: state?.passed ?? false))
        }
        return records
    }

    /// One record per lid in level order, `touched` iff `judgement.lidContacts` holds `.lidContact(lid: i, ring: _)`.
    ///
    /// Range: the judgement of a validated setting. Cost: O(lids · contacts). Deterministic.
    static func lidRecords(_ level: BesselFountainLevel, judgement: FountainJudgement) -> [FountainLidRecord] {
        var records: [FountainLidRecord] = []
        records.reserveCapacity(level.lids.count)
        for index in 0..<level.lids.count {
            let lid: FountainLid = level.lids[index]
            var touched: Bool = false
            for contact in judgement.lidContacts {
                if case .lidContact(let touchedLid, _) = contact, touchedLid == index {
                    touched = true
                    break
                }
            }
            records.append(FountainLidRecord(lid: index, first: lid.first, last: lid.last, ceiling: lid.ceiling,
                                             touched: touched))
        }
        return records
    }

    // MARK: Digest

    /// The scene digest of research D8. Cost: O(Σ mesh vertices) for the mesh digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, parts: [FountainScenePart], heights: [Int],
                       crowns: [FountainCrownRecord], lids: [FountainLidRecord], setting: FountainSetting,
                       slotKinds: [SlotKind], pump: Int, pumpUsed: Int) -> String {
        var text: String = "bf-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)"
            switch part.kind {
            case .basin:
                break
            case .fountain:
                var values: [String] = []
                values.reserveCapacity(heights.count)
                for height in heights { values.append(String(height)) }
                text += " heights " + values.joined(separator: ",")
            case .crowns:
                var items: [String] = []
                for record in crowns {
                    let passed: Int = record.passed ? 1 : 0
                    items.append("\(record.ring):\(record.low):\(record.high):\(record.height):\(passed)")
                }
                text += " crowns " + items.joined(separator: ";")
            case .lids:
                var items: [String] = []
                for record in lids {
                    items.append("\(record.first):\(record.last):\(record.ceiling):\(record.touched ? 1 : 0)")
                }
                text += " lids " + items.joined(separator: ";")
            case .emitter:
                if part.index >= 0, part.index < setting.slots.count, part.index < slotKinds.count {
                    let term: DrumTerm = setting.slots[part.index]
                    text += " term \(slotKinds[part.index].rawValue):\(term.mode):\(term.level)"
                }
            case .pump:
                text += " pump \(pump):\(pumpUsed)"
            }
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D10, FR-R03G0704-010): the basin, crowns and lids parts and each
/// emitter's stand once per detail row; each emitter part once per (row, slot, term); the pump part once per (row,
/// pump used). The fountain is built for every snapshot (one revolution) and the records are read from the judge per
/// snapshot, so a setting change rebuilds only the fountain, the emitters of terms not seen before and, when Σ |level|
/// changes to a value not seen before, the pump.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets plus at most N · |domain| emitter
/// parts and P + 1 pump parts per row. Deterministic: every snapshot equals `BesselFountainSceneCompiler.compile` for
/// the same inputs, bit for bit.
public struct FountainSceneCache: Sendable {
    /// The setting-independent parts of one detail row.
    struct LevelEntry: Sendable {
        /// The basin part.
        let basin: FountainScenePart
        /// The crowns part.
        let crowns: FountainScenePart
        /// The lids part, nil when the level has no lid.
        let lids: FountainScenePart?
        /// Each slot's stand mesh about its own axis, slot order.
        let stands: [Mesh]
    }

    /// The key of one cached emitter part.
    struct EmitterKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The slot.
        let slot: Int
        /// The term the emitter shows.
        let term: DrumTerm
    }

    /// The key of one cached pump part.
    struct PumpKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The pump used, 0 … P.
        let used: Int
    }

    /// The cached level.
    let level: BesselFountainLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The kind of every slot in slot order.
    let slotKinds: [SlotKind]
    /// The setting-independent parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The emitter parts per (row, slot, term).
    var emitterParts: [EmitterKey: FountainScenePart] = [:]
    /// The pump parts per (row, used).
    var pumpParts: [PumpKey: FountainScenePart] = [:]

    /// How many times the setting-independent parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many emitter parts were built (once per (row, slot, term) used). Cost: O(1).
    public private(set) var emitterBuilds: Int = 0
    /// How many pump parts were built (once per (row, pump used) used). Cost: O(1).
    public private(set) var pumpBuilds: Int = 0
    /// How many fountain parts were built (once per snapshot and detail row tried). Cost: O(1).
    public private(set) var fountainBuilds: Int = 0

    /// An empty cache for `level` holding its fingerprint. Cost: O(level size) for the fingerprint. Deterministic.
    public init(level: BesselFountainLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
        var kinds: [SlotKind] = []
        kinds.reserveCapacity(level.slots.count)
        for slot in level.slots { kinds.append(slot.kind) }
        self.slotKinds = kinds
    }

    /// The scene at `setting` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `BesselFountainSceneCompiler.compile`; the result equals it. Cost: the
    /// fountain, the parts of a row, (slot, term) or pump use not seen before, the judgement, the bounds pass and one
    /// batch plan per row tried. - Throws: as `BesselFountainSceneCompiler.compile`.
    public mutating func snapshot(setting: FountainSetting,
                                  tier: Int) throws(BesselFountainSceneError) -> FountainSceneSnapshot {
        try BesselFountainSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(BesselFountainSceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(setting: FountainSetting, tier: Int,
                           budget: FamilyBudget) throws(BesselFountainSceneError) -> FountainSceneSnapshot {
        try BesselFountainSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The parts of validated inputs, planned row by row from `tier` until one fits `budget`.
    ///
    /// Cost: as `snapshot`. Deterministic. - Throws: `.mesh` from a builder or a plan error other than over-budget;
    /// `.budget` when row 3 does not fit.
    mutating func planned(setting: FountainSetting, tier: Int,
                          budget: FamilyBudget) throws(BesselFountainSceneError) -> FountainSceneSnapshot {
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        let heights: [Int] = judgement.heights
        let crowns: [FountainCrownRecord] = BesselFountainSceneCompiler.crownRecords(level, judgement: judgement)
        let lids: [FountainLidRecord] = BesselFountainSceneCompiler.lidRecords(level, judgement: judgement)
        let used: Int = judgement.pumpUsed
        let fitted: (row: Int, parts: [FountainScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: FountainSceneDetail.table.count, budget: budget,
            as: BesselFountainSceneError.self, mesh: { (part: FountainScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(BesselFountainSceneError) -> [FountainScenePart] in
            let detail: FountainSceneDetail = FountainSceneDetail.table[row]
            let fixed: LevelEntry = try levelEntry(detail)
            var parts: [FountainScenePart] = []
            parts.reserveCapacity(level.slots.count + 5)
            parts.append(fixed.basin)
            parts.append(try BesselFountainSceneCompiler.fountainPart(heights, detail: detail))
            fountainBuilds += 1
            parts.append(fixed.crowns)
            if let lidsPart = fixed.lids { parts.append(lidsPart) }
            for slot in 0..<level.slots.count {
                parts.append(try emitterEntry(slot: slot, term: setting.slots[slot], stand: fixed.stands[slot],
                                              detail: detail))
            }
            parts.append(try pumpEntry(used: used, detail: detail))
            return parts
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return FountainSceneSnapshot(levelFingerprint: fingerprint, setting: setting, tier: tier,
                                     detailTier: fitted.row, parts: fitted.parts, heights: heights, crowns: crowns,
                                     lids: lids, pump: level.pump, pumpUsed: used,
                                     vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                     boundsCentre: sphere.centre, boundsRadius: sphere.radius,
                                     slotKinds: slotKinds)
    }

    /// The cached or newly built emitter part of `slot` showing `term` on `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, slot, term) is used. Deterministic.
    /// - Throws: `.mesh` from the emitter builder.
    mutating func emitterEntry(slot: Int, term: DrumTerm, stand: Mesh,
                               detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart {
        let key: EmitterKey = EmitterKey(row: detail.tier, slot: slot, term: term)
        if let part = emitterParts[key] { return part }
        let part: FountainScenePart = try BesselFountainSceneCompiler.emitterPart(level, slot: slot, term: term,
                                                                                  stand: stand, detail: detail)
        emitterParts[key] = part
        emitterBuilds += 1
        return part
    }

    /// The cached or newly built pump part with `used` tiles used on `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, used) is used. Deterministic. - Throws: `.mesh` from the builder.
    mutating func pumpEntry(used: Int,
                            detail: FountainSceneDetail) throws(BesselFountainSceneError) -> FountainScenePart {
        let key: PumpKey = PumpKey(row: detail.tier, used: used)
        if let part = pumpParts[key] { return part }
        let part: FountainScenePart = try BesselFountainSceneCompiler.pumpPart(pump: level.pump, used: used,
                                                                               detail: detail)
        pumpParts[key] = part
        pumpBuilds += 1
        return part
    }

    /// The cached or newly built setting-independent parts of `detail`'s row: basin, crowns, lids and the stands.
    ///
    /// Cost: a build only the first time a row is used. Deterministic. - Throws: `.mesh` from the part builders (a
    /// stand that fails to build is reported as its emitter, "emitter <slot>").
    mutating func levelEntry(_ detail: FountainSceneDetail) throws(BesselFountainSceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        let basin: FountainScenePart = try BesselFountainSceneCompiler.basinPart(level, detail: detail)
        let crowns: FountainScenePart = try BesselFountainSceneCompiler.crownsPart(level, detail: detail)
        let lids: FountainScenePart? = try BesselFountainSceneCompiler.lidsPart(level, detail: detail)
        var stands: [Mesh] = []
        stands.reserveCapacity(level.slots.count)
        for slot in 0..<level.slots.count {
            let name: String = "\(FountainPartKind.emitter.rawValue) \(slot)"
            stands.append(try SceneMeshBuild.meshed(name, as: BesselFountainSceneError.self) {
                () throws(MeshError) -> Mesh in
                try BesselFountainSceneCompiler.standMesh(level, slot: slot, detail: detail)
            })
        }
        let entry: LevelEntry = LevelEntry(basin: basin, crowns: crowns, lids: lids, stands: stands)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
