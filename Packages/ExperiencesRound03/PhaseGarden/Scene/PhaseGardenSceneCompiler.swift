// PhaseGardenSceneCompiler — feature R03-G21-04 T-R03G2104-019, 021, 023, 028 (FR-R03G2104-001 … 009, 012; research
// D1 … D6; contract specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/scene.md §3 … §5). The pure scene
// compiler of Phase Garden: one polar layout about the origin with flower k on spoke k of n, its head at radius 1.60
// and its trail outward at one ring per tick, the gust dial at the centre with slot s on spoke s of the loop. Every
// spoke position is the shared `SpokeLayout.point`, every trail the shared `Mesh.beads`, every ring at a tick
// `ringMesh`; the other shapes are the shared builders (`Mesh.band`, `Mesh.sectorRing`, `Mesh.flatPrism`,
// `Mesh.dialMark`, `Mesh.sphere`, `Mesh.capsule`, `Mesh.merged`) and every glyph the shared `MeshOutline.glyphShape`.
// Records come from one `PhaseGardenRun.readout` per snapshot; no float decides a phase, bloom, lone count or verdict.
//
// Parts a step may rebuild: the ground and the pollen depend on the level and the detail row only; the loop, flower
// and trail parts on their records, so `BloomSceneCache` (PhaseGardenSceneCache.swift) rebuilds only those whose
// records changed; the cursor and the verdict are built per snapshot (research D7).
import PhaseGardenCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The pure scene compiler of Phase Garden.
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give equal snapshots.
public enum PhaseGardenSceneCompiler {
    /// The radius of every flower's head: 1.60 world units.
    public static let headRadius: Double = 1.60
    /// The radius of tick 0's beads: 2.40 world units.
    public static let trailStart: Double = 2.40
    /// World units per tick along a spoke: 0.40.
    public static let tickPitch: Double = 0.40

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .temporalPuzzles
    /// The bed's reach beyond the last tick's ring: 0.60.
    static let bedMargin: Double = 0.60
    /// The bed's top and the base height of everything that stands on it: 0.10.
    static let bedTop: Double = 0.10
    /// The bed's segments on every row: 48 (corners on both axes, so the bounds are centred on the y axis).
    static let bedSegments: Int = 48
    /// The height of a bead at phase 0: 0.24.
    static let beadBase: Double = 0.24
    /// The rise of a bead per phase: 0.06.
    static let phaseRise: Double = 0.06
    /// The share of its arc a sector of the dial, the petals and the pips fills: 0.8.
    static let sectorShare: Double = 0.8
    /// The dial's inner radius: 0.30.
    static let dialInner: Double = 0.30
    /// The dial's outer radius: 0.70.
    static let dialOuter: Double = 0.70
    /// The sector height of a slot that gusts: 0.18.
    static let gustHeight: Double = 0.18
    /// The sector height of a calm slot: 0.06.
    static let calmHeight: Double = 0.06
    /// The spoke radius of a gusting slot's glyph badge: 0.50.
    static let badgeReach: Double = 0.50
    /// The centre height of a slot badge: 0.30.
    static let badgeY: Double = 0.30
    /// The circumradius of a slot badge: 0.10.
    static let badgeRadius: Double = 0.10
    /// The depth of the slot badges and the glyph tags: 0.03.
    static let badgeDepth: Double = 0.03
    /// The spoke radius of the slot marks: 0.85.
    static let markReach: Double = 0.85
    /// The height of the slot marks and the pointer: 0.16.
    static let markY: Double = 0.16
    /// The sphere radius of a free slot's mark: 0.06.
    static let markRadius: Double = 0.06
    /// The cube edge of a locked slot's mark: 0.12.
    static let markCube: Double = 0.12
    /// The bevel of a locked slot's mark: 0.02.
    static let markBevel: Double = 0.02
    /// The spoke radius of the pointer: 1.00.
    static let pointerReach: Double = 1.00
    /// The sphere radius of the pointer: 0.05.
    static let pointerRadius: Double = 0.05
    /// The height of link 0's arc: 1.40.
    static let arcBase: Double = 1.40
    /// The rise per link, so arcs never touch: 0.12.
    static let arcStep: Double = 0.12
    /// The radius of a pollen arc: 0.025.
    static let arcRadius: Double = 0.025
    /// The sphere radius of a pollen bead: 0.05.
    static let nudgeRadius: Double = 0.05
    /// Where the first, second and third pollen bead sit on the way from source to target: 0.62, 0.72, 0.82.
    static let nudgeShares: [Double] = [0.62, 0.72, 0.82]
    /// The radius of a flower's stem: 0.04.
    static let stemRadius: Double = 0.04
    /// The height of a flower's head (the base of its petals): 0.86.
    static let headY: Double = 0.86
    /// The petals' inner radius: 0.10.
    static let petalInner: Double = 0.10
    /// The petals' outer radius: 0.42.
    static let petalOuter: Double = 0.42
    /// The height of a petal below the phase: 0.12.
    static let petalRaised: Double = 0.12
    /// The height of every other petal: 0.04.
    static let petalFlat: Double = 0.04
    /// The centre height of a flower's glyph tag: 1.10.
    static let tagY: Double = 1.10
    /// The circumradius of a flower's glyph tag: 0.08.
    static let tagRadius: Double = 0.08
    /// The corolla's inner radius: 0.46.
    static let corollaInner: Double = 0.46
    /// The corolla's outer radius: 0.52.
    static let corollaOuter: Double = 0.52
    /// The corolla's top height: 0.92 (its bottom is `headY`).
    static let corollaTop: Double = 0.92
    /// The stamina pips' inner radius: 0.12.
    static let pipInner: Double = 0.12
    /// The stamina pips' outer radius: 0.24.
    static let pipOuter: Double = 0.24
    /// The height of a pip below the lone count (spent): 0.10.
    static let pipRaised: Double = 0.10
    /// The height of every other pip: 0.04.
    static let pipFlat: Double = 0.04
    /// The radius of a sphere bead: 0.08.
    static let beadRadius: Double = 0.08
    /// The edge of a box bead (a lone bloom), without bevel: 0.16.
    static let beadBox: Double = 0.16
    /// The circumradius of a badge bead (a common bloom): 0.16.
    static let beadBadge: Double = 0.16
    /// The depth of a badge bead: 0.05.
    static let beadBadgeDepth: Double = 0.05
    /// The half width of the shown tick's ring: 0.03.
    static let tickHalf: Double = 0.03
    /// The top of the shown tick's ring: 0.19 (0.03 above the verdict rings).
    static let tickTop: Double = 0.19
    /// The half width of the sync ring: 0.20.
    static let syncHalf: Double = 0.20
    /// The half width of the hold ring: 0.05.
    static let holdHalf: Double = 0.05
    /// The top of the sync and hold rings: 0.16.
    static let verdictTop: Double = 0.16
    /// The wilt frame's inner radius (centre to corner): 0.20.
    static let frameInner: Double = 0.20
    /// The wilt frame's outer radius (centre to corner): 0.26.
    static let frameOuter: Double = 0.26
    /// The wilt frame's half height: 0.04.
    static let frameHalf: Double = 0.04
    /// The wilt frame's segments: 4 (a square, told from the rings by shape).
    static let frameSegments: Int = 4

    /// The radius of tick `tick`'s beads and rings: 2.40 + 0.40 t.
    ///
    /// Range: any tick (compiled scenes use 0 … horizon). Cost: O(1). Deterministic.
    public static func tickRadius(_ tick: Int) -> Double {
        trailStart + tickPitch * Double(tick)
    }

    /// The height of a bead at `phase`: 0.24 + 0.06 · phase.
    ///
    /// Range: any phase (compiled scenes use 0 … 11). Cost: O(1). Deterministic.
    public static func beadHeight(phase: Int) -> Double {
        beadBase + phaseRise * Double(phase)
    }

    /// The focus tick of `gusts`: the sync tick of `PhaseGardenRun.physicalJudge`, else the wilt tick, else the
    /// horizon.
    ///
    /// Range: any gust loop the run accepts. Cost: one run. Deterministic.
    public static func focusTick(_ level: PhaseGardenLevel, gusts: GustLoop) -> Int {
        switch PhaseGardenRun.physicalJudge(level, gusts) {
        case .synced(let tick): return tick
        case .wilted(let tick, _): return tick
        case .unsynced, .impossible: return level.horizon
        }
    }

    /// The scene of `level` at `gusts`, `tick` and quality `tier` (through a fresh `BloomSceneCache`), planned
    /// against the tier's "Temporal puzzles" budget.
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … horizon, `gusts` a board of the level (checked in that order; nothing is
    /// built before the checks pass). Cost: one readout, one judgement, one readout hash, the parts of each row tried
    /// (at most 4) and one validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.tick`, `.gusts(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: PhaseGardenLevel, gusts: GustLoop, tick: Int, tier: Int)
        throws(PhaseGardenSceneError) -> BloomSceneSnapshot {
        let cache: BloomSceneCache = BloomSceneCache(level: level)
        return try cache.snapshot(gusts: gusts, tick: tick, tier: tier)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal tests). As the public overload,
    /// which passes the tier's family budget down the same path.
    /// - Throws: `.tier`, `.tick`, `.gusts(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    static func compile(_ level: PhaseGardenLevel, gusts: GustLoop, tick: Int, tier: Int, budget: FamilyBudget)
        throws(PhaseGardenSceneError) -> BloomSceneSnapshot {
        let cache: BloomSceneCache = BloomSceneCache(level: level)
        return try cache.snapshot(gusts: gusts, tick: tick, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounds.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: BloomSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// The tier, then the tick, then the first failing board check (research D5); nothing is read from the run or
    /// built before they pass. Cost: O(loop). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.tick(tick)` outside 0 … horizon; `.gusts(reason:)` with
    ///   `boardReason`'s text.
    static func validate(_ level: PhaseGardenLevel, gusts: GustLoop, tick: Int,
                         tier: Int) throws(PhaseGardenSceneError) {
        guard tier >= 0, tier < BloomSceneDetail.table.count else { throw .tier(tier) }
        guard tick >= 0, tick <= level.horizon else { throw .tick(tick) }
        if let reason = boardReason(level, gusts: gusts) { throw .gusts(reason: reason) }
    }

    /// `PhaseGardenPuzzle.isBoard`'s checks split by reason in its order: "slots" (value count ≠ loop), per slot s
    /// "slot <s>" (a value outside 0 … n), per locked slot s in the level's order "locked <s>" (a value other than
    /// the stored gust); nil exactly where `isBoard` holds.
    ///
    /// Range: any gust loop. Cost: O(loop). Deterministic.
    static func boardReason(_ level: PhaseGardenLevel, gusts: GustLoop) -> String? {
        let values: [Int] = gusts.values
        guard values.count == level.loop else { return "slots" }
        let flowers: Int = level.flowerCount
        for (slot, value) in values.enumerated() where value < 0 || value > flowers { return "slot \(slot)" }
        for slot in level.locked {
            guard slot >= 0, slot < level.loop, slot < level.gusts.count, values[slot] == level.gusts[slot] else {
                return "locked \(slot)"
            }
        }
        return nil
    }

    // MARK: Shared shapes

    /// The ring of tick `tick`: a band of `detail.ringSegments` from `halfWidth` inside to `halfWidth` outside
    /// `tickRadius(tick)`, y 0.10 … `top`. The one builder of the tick, sync and hold ring; its segments are a
    /// multiple of 12, so it has a corner on every spoke of 2, 3 and 4 flowers.
    ///
    /// Range: `tick` ≥ 0, 0 < `halfWidth` < 2.40, `top` > 0.10. Cost: one band. Deterministic.
    /// - Throws: `MeshError` from `Mesh.band`.
    static func ringMesh(tick: Int, halfWidth: Double, top: Double,
                         detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        let radius: Double = tickRadius(tick)
        return try Mesh.band(inner: radius - halfWidth, outer: radius + halfWidth, bottom: bedTop, top: top,
                             segments: detail.ringSegments)
    }

    /// A ring of `count` sectors on `base` (share 0.8, sector j on spoke j), the first `raised` of them `high` and
    /// the others `low` tall: the petals and the stamina pips.
    ///
    /// Range: `count` ≥ 1; any `raised` (outside 0 … count it raises none or all); 0 < `inner` < `outer`; positive
    /// heights. Cost: one sector ring. Deterministic.
    /// - Throws: `MeshError` from `Mesh.sectorRing`.
    static func countedRing(around base: Vec3, inner: Double, outer: Double, count: Int, raised: Int, high: Double,
                            low: Double, detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        var heights: [Double] = []
        heights.reserveCapacity(count)
        for sector in 0..<count { heights.append(sector < raised ? high : low) }
        return try Mesh.sectorRing(around: base, inner: inner, outer: outer, heights: heights, share: sectorShare,
                                   firstSpoke: 0, steps: detail.arcSteps)
    }

    /// The petals of a head on `base`: `period` sectors 0.10 … 0.42, 0.12 tall below `phase` and 0.04 from it on.
    ///
    /// Range: `period` ≥ 1. Cost: one sector ring. Deterministic. - Throws: `MeshError` from `Mesh.sectorRing`.
    static func petalMesh(around base: Vec3, period: Int, phase: Int,
                          detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        try countedRing(around: base, inner: petalInner, outer: petalOuter, count: period, raised: phase,
                        high: petalRaised, low: petalFlat, detail: detail)
    }

    /// The stamina pips on `base`: `stamina` sectors 0.12 … 0.24, 0.10 tall below `lone` and 0.04 from it on.
    ///
    /// Range: `stamina` ≥ 1. Cost: one sector ring. Deterministic. - Throws: `MeshError` from `Mesh.sectorRing`.
    static func pipMesh(around base: Vec3, stamina: Int, lone: Int,
                        detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        try countedRing(around: base, inner: pipInner, outer: pipOuter, count: stamina, raised: lone,
                        high: pipRaised, low: pipFlat, detail: detail)
    }

    /// The dial's sectors on (0, 0.10, 0): one per slot, 0.30 … 0.70, 0.18 tall where the value gusts a flower and
    /// 0.06 where it is calm, slot s on spoke s.
    ///
    /// Range: at least one value. Cost: one sector ring. Deterministic. - Throws: `MeshError` from
    /// `Mesh.sectorRing`.
    static func dialMesh(values: [Int], detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        var heights: [Double] = []
        heights.reserveCapacity(values.count)
        for value in values { heights.append(value > 0 ? gustHeight : calmHeight) }
        return try Mesh.sectorRing(around: Vec3(0, bedTop, 0), inner: dialInner, outer: dialOuter, heights: heights,
                                   share: sectorShare, firstSpoke: 0, steps: detail.arcSteps)
    }

    /// A slot's mark at `centre`: `Mesh.dialMark`, a sphere of 0.06 when free, a cube of 0.12 (bevel 0.02) when
    /// `locked`.
    ///
    /// Range: finite `centre`. Cost: one sphere or cube. Deterministic. - Throws: `MeshError` from `Mesh.dialMark`.
    static func slotMark(at centre: Vec3, locked: Bool, detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.dialMark(at: centre, adjustable: !locked, radius: markRadius, cubeSize: markCube,
                          cubeBevel: markBevel, sphereSegments: detail.sphereSegments,
                          bevelSegments: detail.bevelSegments)
    }

    /// A flat badge of glyph shape `shape` at `centre`, depth 0.03 (the slot badges and the glyph tags).
    ///
    /// Range: any shape; `radius` finite and > 0. Cost: at most 72 vertices. Deterministic.
    /// - Throws: `MeshError` from `glyphShape` or `Mesh.flatPrism`.
    static func badgeMesh(shape: Int, radius: Double, centre: Vec3) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: radius)
        return try Mesh.flatPrism(outline: outline, depth: badgeDepth, centre: centre)
    }

    /// The corolla about the y axis: a band 0.46 … 0.52, y 0.86 … 0.92.
    ///
    /// Range: any row. Cost: one band. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func corollaMesh(detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.band(inner: corollaInner, outer: corollaOuter, bottom: headY, top: corollaTop,
                      segments: detail.ringSegments)
    }

    /// The square wilt frame about the origin: a band 0.20 … 0.26, y −0.04 … 0.04, of 4 segments.
    ///
    /// Range: none. Cost: one band. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func frameMesh() throws(MeshError) -> Mesh {
        try Mesh.band(inner: frameInner, outer: frameOuter, bottom: -frameHalf, top: frameHalf,
                      segments: frameSegments)
    }

    /// The bead of flower `flower` for bloom code `code`: its glyph badge of 0.16 for "c", a box of 0.16 for "l", a
    /// sphere of 0.08 for any other code.
    ///
    /// Range: any flower and code. Cost: at most one outline of 12 points. Deterministic.
    /// - Throws: `MeshError` from `glyphShape`.
    static func beadShape(flower: Int, code: Character, detail: BloomSceneDetail) throws(MeshError) -> BeadShape {
        switch code {
        case BloomSceneCode.common:
            return .badge(outline: try MeshOutline.glyphShape(flower, circumradius: beadBadge), depth: beadBadgeDepth)
        case BloomSceneCode.alone:
            return .cube(edge: beadBox, bevel: 0, segments: detail.bevelSegments)
        default:
            return .sphere(radius: beadRadius, segments: detail.beadSegments)
        }
    }

    /// The centre of flower `flower`'s bead of tick `tick` at `phase`: spoke k of n, radius `tickRadius(tick)`,
    /// height `beadHeight(phase:)`.
    ///
    /// Range: `count` ≥ 1. Cost: O(1). Deterministic (libm).
    static func beadCentre(flower: Int, of count: Int, tick: Int, phase: Int) -> Vec3 {
        SpokeLayout.point(around: Vec3(0, 0, 0), radius: tickRadius(tick), spoke: flower, of: count,
                          y: beadHeight(phase: phase))
    }

    /// The point at height `y` on the axis of flower `flower`'s head: spoke k of n, radius 1.60.
    ///
    /// Range: `count` ≥ 1. Cost: O(1). Deterministic (libm).
    static func headPoint(flower: Int, of count: Int, y: Double) -> Vec3 {
        SpokeLayout.point(around: Vec3(0, 0, 0), radius: headRadius, spoke: flower, of: count, y: y)
    }

    // MARK: Part builders

    /// The bed: a solid cylinder of radius `tickRadius(horizon)` + 0.60, y 0 … 0.10, of 48 segments.
    ///
    /// Range: `horizon` ≥ 0. Cost: 100 vertices. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func bedMesh(horizon: Int) throws(MeshError) -> Mesh {
        try Mesh.band(inner: 0, outer: tickRadius(horizon) + bedMargin, bottom: 0, top: bedTop, segments: bedSegments)
    }

    /// The loop part: the dial's sectors, then per gusting slot in slot order the badge of the gusted flower's glyph
    /// (spoke radius 0.50, y 0.30), then per slot its mark (spoke radius 0.85, y 0.16), merged.
    ///
    /// Range: at least one value, each 0 … n; `locked` the locked slots. Cost: one sector ring, one badge per gust,
    /// one mark per slot. Deterministic. - Throws: `MeshError` from a builder or `Mesh.merged`.
    static func loopMesh(values: [Int], locked: [Int], detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        let origin: Vec3 = Vec3(0, 0, 0)
        var meshes: [Mesh] = [try dialMesh(values: values, detail: detail)]
        for (slot, value) in values.enumerated() where value > 0 {
            let centre: Vec3 = SpokeLayout.point(around: origin, radius: badgeReach, spoke: slot, of: values.count,
                                                 y: badgeY)
            meshes.append(try badgeMesh(shape: value - 1, radius: badgeRadius, centre: centre))
        }
        for slot in 0..<values.count {
            let centre: Vec3 = SpokeLayout.point(around: origin, radius: markReach, spoke: slot, of: values.count,
                                                 y: markY)
            meshes.append(try slotMark(at: centre, locked: locked.contains(slot), detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    /// The pollen part: per link i in stored order a capsule of 0.025 between the two heads at y 1.40 + 0.12 i, then
    /// its first `nudge` beads of 0.05 at 0.62, 0.72 and 0.82 of the way from source to target, merged.
    ///
    /// Range: at least one link between different flowers of `count`, nudges 1 … 3. Cost: one capsule and `nudge`
    /// spheres per link. Deterministic. - Throws: `MeshError` from a builder or `Mesh.merged`.
    static func pollenMesh(links: [BloomLink], of count: Int, detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for (index, link) in links.enumerated() {
            let y: Double = arcBase + arcStep * Double(index)
            let source: Vec3 = headPoint(flower: link.from, of: count, y: y)
            let target: Vec3 = headPoint(flower: link.to, of: count, y: y)
            meshes.append(try Mesh.capsule(from: source, to: target, radius: arcRadius,
                                           segments: detail.capsuleSegments))
            for share in nudgeShares.prefix(max(link.nudge, 0)) {
                meshes.append(try Mesh.sphere(centre: source + (target - source) * share, radius: nudgeRadius,
                                              segments: detail.sphereSegments))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The part of `record`'s flower of `count` with `period`: the stem (capsule of 0.04, y 0.10 … 0.86), the petals,
    /// the glyph tag (y 1.10), the corolla when it bloomed into the tick and the pips when its stamina is ≥ 1, merged.
    ///
    /// Range: a record of a checked level. Cost: at most five shapes. Deterministic.
    /// - Throws: `MeshError` from a builder or `Mesh.merged`.
    static func flowerMesh(_ record: BloomFlowerRecord, of count: Int, period: Int,
                           detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        let foot: Vec3 = headPoint(flower: record.flower, of: count, y: bedTop)
        let head: Vec3 = headPoint(flower: record.flower, of: count, y: headY)
        var meshes: [Mesh] = [
            try Mesh.capsule(from: foot, to: head, radius: stemRadius, segments: detail.capsuleSegments),
            try petalMesh(around: head, period: period, phase: record.phase, detail: detail),
            try badgeMesh(shape: record.flower, radius: tagRadius,
                          centre: headPoint(flower: record.flower, of: count, y: tagY)),
        ]
        if record.bloom != nil {
            meshes.append(try corollaMesh(detail: detail).translated(by: Vec3(head.x, 0, head.z)))
        }
        if record.stamina >= 1 {
            meshes.append(try pipMesh(around: foot, stamina: record.stamina, lone: record.lone, detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    /// The trail of `record`'s flower of `count`: `Mesh.beads` with one bead per tick at `beadCentre`, its shape from
    /// the tick's bloom code (`beadShape`).
    ///
    /// Range: a record with at least one tick and one code per phase. Cost: horizon + 1 beads. Deterministic.
    /// - Throws: `MeshError` from `beadShape` or `Mesh.beads`.
    static func trailMesh(_ record: BloomTrailRecord, of count: Int,
                          detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        var centres: [Vec3] = []
        var shapes: [BeadShape] = []
        centres.reserveCapacity(record.phases.count)
        shapes.reserveCapacity(record.phases.count)
        for (tick, phase) in record.phases.enumerated() {
            centres.append(beadCentre(flower: record.flower, of: count, tick: tick, phase: phase))
        }
        for code in record.blooms {
            shapes.append(try beadShape(flower: record.flower, code: code, detail: detail))
        }
        return try Mesh.beads(at: centres, shapes: shapes)
    }

    /// The cursor at `tick`: its ring (half width 0.03, top 0.19) and the pointer, a sphere of 0.05 on spoke
    /// `tick` mod `loop` of `loop` at radius 1.00, y 0.16 (the slot of the step from `tick` on), merged.
    ///
    /// Range: `tick` ≥ 0, `loop` ≥ 1. Cost: one band and one sphere. Deterministic.
    /// - Throws: `MeshError` from a builder or `Mesh.merged`.
    static func cursorMesh(tick: Int, loop: Int, detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        let ring: Mesh = try ringMesh(tick: tick, halfWidth: tickHalf, top: tickTop, detail: detail)
        let point: Vec3 = SpokeLayout.point(around: Vec3(0, 0, 0), radius: pointerReach, spoke: tick % loop, of: loop,
                                            y: markY)
        let pointer: Mesh = try Mesh.sphere(centre: point, radius: pointerRadius, segments: detail.sphereSegments)
        return try Mesh.merged([ring, pointer])
    }

    /// The verdict part. Synced: the sync ring of tick T (half width 0.20) and, when `hold` > 0, the hold ring of
    /// tick T + hold (half width 0.05), both to y 0.16, merged. Wilted: the square frame around the wilting flower's
    /// bead of the wilt tick.
    ///
    /// Range: a verdict of a checked level with `count` flowers. Cost: one or two bands. Deterministic.
    /// - Throws: `MeshError` from a builder or `Mesh.merged`.
    static func verdictMesh(_ verdict: BloomVerdict, of count: Int,
                            detail: BloomSceneDetail) throws(MeshError) -> Mesh {
        switch verdict {
        case .synced(let tick, let hold):
            var meshes: [Mesh] = [try ringMesh(tick: tick, halfWidth: syncHalf, top: verdictTop, detail: detail)]
            if hold > 0 {
                meshes.append(try ringMesh(tick: tick + hold, halfWidth: holdHalf, top: verdictTop, detail: detail))
            }
            return try Mesh.merged(meshes)
        case .wilted(let tick, let flower, let phase):
            return try frameMesh().translated(by: beadCentre(flower: flower, of: count, tick: tick, phase: phase))
        }
    }

    // MARK: Parts

    /// The colour role of `kind` (one per kind). Cost: O(1). Deterministic.
    static func role(_ kind: BloomPartKind) -> BloomColorRole {
        switch kind {
        case .ground: return .ground
        case .loop: return .loop
        case .pollen: return .pollen
        case .flower: return .flower
        case .trail: return .trail
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// `SceneMeshBuild.closed` named "<kind> <index>": the build and its closed validation. Cost: the build and one
    /// validation. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a builder error or an open or invalid mesh.
    static func closedMesh(_ kind: BloomPartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(PhaseGardenSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: PhaseGardenSceneError.self, make)
    }

    // MARK: Records

    /// The level's links in stored order. Cost: O(links). Deterministic.
    static func links(_ level: PhaseGardenLevel) -> [BloomLink] {
        var links: [BloomLink] = []
        links.reserveCapacity(level.linkCount)
        for index in 0..<level.linkCount {
            links.append(BloomLink(from: level.linkFrom[index], to: level.linkTo[index],
                                   nudge: level.linkNudge[index]))
        }
        return links
    }

    /// The ground's records: "<flowers>,<loop>,<horizon>". Cost: O(1). Deterministic.
    static func groundText(_ level: PhaseGardenLevel) -> String {
        CurriculumText.joined([level.flowerCount, level.loop, level.horizon])
    }

    /// The loop's records: the gust line of a board, "|", the locked slots joined by "," or "-" for none. Cost:
    /// O(loop). Deterministic.
    static func loopText(_ level: PhaseGardenLevel, gusts: GustLoop) -> String {
        gusts.line + "|" + (level.locked.isEmpty ? "-" : CurriculumText.joined(level.locked))
    }

    /// The pollen's records: "<from>><to>+<nudge>" per link in stored order, joined by ";". Cost: O(links).
    /// Deterministic.
    static func pollenText(_ level: PhaseGardenLevel) -> String {
        links(level).map { "\($0.from)>\($0.to)+\($0.nudge)" }.joined(separator: ";")
    }

    /// The records of a validated (gusts, tick) from one `PhaseGardenRun.readout`: per flower its trail record and
    /// its record at `tick`, the verdict of the readout's judgement (`physicalJudge`; nil when unsynced),
    /// `readoutHash` and the canonical text of `judge`. A bloom is read from the tick's bloom list, never from a phase.
    ///
    /// Range: a board of the level and a tick 0 … horizon. Cost: one readout, one readout hash, one judgement.
    /// Deterministic.
    static func records(_ level: PhaseGardenLevel, gusts: GustLoop, tick: Int) -> BloomSceneRecords {
        let readout: BloomReadout = PhaseGardenRun.readout(level, gusts)
        let count: Int = level.flowerCount
        var trails: [BloomTrailRecord] = []
        var flowers: [BloomFlowerRecord] = []
        for flower in 0..<count {
            var phases: [Int] = []
            var blooms: [Character] = []
            phases.reserveCapacity(readout.ticks.count)
            blooms.reserveCapacity(readout.ticks.count)
            for row in readout.ticks {
                phases.append(row.phases[flower])
                blooms.append(BloomSceneCode.code(flower: flower, bloomed: row.bloomed, of: count))
            }
            let bloom: Character? = blooms[tick] == BloomSceneCode.none ? nil : blooms[tick]
            flowers.append(BloomFlowerRecord(flower: flower, phase: phases[tick],
                                             lone: readout.ticks[tick].lone[flower], stamina: level.stamina[flower],
                                             bloom: bloom))
            trails.append(BloomTrailRecord(flower: flower, phases: phases, blooms: blooms))
        }
        let verdict: BloomVerdict?
        switch readout.judgement {
        case .synced(let synced):
            verdict = .synced(tick: synced, hold: level.hold)
        case .wilted(let wilted, let flower):
            verdict = .wilted(tick: wilted, flower: flower, phase: readout.ticks[wilted].phases[flower])
        case .unsynced, .impossible:
            verdict = nil
        }
        return BloomSceneRecords(trails: trails, flowers: flowers, verdict: verdict,
                                 readout: PhaseGardenRun.readoutHash(level, gusts),
                                 judgement: PhaseGardenRun.judge(level, gusts).canonicalText)
    }
}

/// One pollen link as the pollen part draws it: source, target and nudge.
///
/// Range: a link of a checked level. Cost: O(1). Deterministic.
struct BloomLink: Sendable, Equatable {
    /// The flower whose bloom sends the pollen.
    let from: Int
    /// The flower the pollen reaches.
    let to: Int
    /// The growth it adds and the number of beads on the arc, 1 … 3.
    let nudge: Int
}

/// The bloom codes of the trail and flower records. A namespace; no state.
enum BloomSceneCode {
    /// The flower did not bloom into the tick.
    static let none: Character = "."
    /// Every flower bloomed into the tick.
    static let common: Character = "c"
    /// The flower bloomed into the tick while some flower did not.
    static let alone: Character = "l"

    /// The code of `flower` on a tick with the bloom list `bloomed` in a garden of `count` flowers.
    ///
    /// Range: a list of distinct flowers. Cost: O(bloomed). Deterministic.
    static func code(flower: Int, bloomed: [Int], of count: Int) -> Character {
        guard bloomed.contains(flower) else { return none }
        return bloomed.count == count ? common : alone
    }
}

/// The verdict part's content, read from the physical judgement.
///
/// Range: ticks 1 … horizon. Cost: O(1). Deterministic.
enum BloomVerdict: Sendable, Equatable {
    /// Every flower bloomed at `tick` and the garden held `hold` more ticks.
    case synced(tick: Int, hold: Int)
    /// `flower` wilted at `tick`, its phase then `phase` (the height of its frame).
    case wilted(tick: Int, flower: Int, phase: Int)

    /// The verdict part's records: "synced:<T>+<hold>" or "wilted:<t>:<f>". Cost: O(1). Deterministic.
    var text: String {
        switch self {
        case .synced(let tick, let hold): return "synced:\(tick)+\(hold)"
        case .wilted(let tick, let flower, _): return "wilted:\(tick):\(flower)"
        }
    }
}

/// The records of one validated (gusts, tick), read from one readout per snapshot.
///
/// Range: those of a checked level. Cost: O(flowers · horizon) to hold. Deterministic.
struct BloomSceneRecords: Sendable, Equatable {
    /// One trail record per flower.
    let trails: [BloomTrailRecord]
    /// One flower record per flower at the shown tick.
    let flowers: [BloomFlowerRecord]
    /// The verdict, nil when unsynced.
    let verdict: BloomVerdict?
    /// `PhaseGardenRun.readoutHash`.
    let readout: String
    /// `PhaseGardenRun.judge(…).canonicalText`.
    let judgement: String
}

#if DEBUG || VISUALCORE_AUTOMATION
// MARK: Probe seams (debug and automation builds only)

extension PhaseGardenSceneCompiler {
    /// The 16 pieces of research D2 in the probe's order (bed, bead-sphere, sphere, lock-cube, capsule, ring,
    /// petals-3, petals-12, dial-8, pips-6, box-bead, square-frame, glyph-0 … glyph-3) on detail row `row`, from the
    /// compiler's own builders and constants, each validated closed.
    ///
    /// Range: `row` 0 … 3. Cost: 16 builds. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part: <name>, …)` from a builder (cannot occur, research D13).
    static func pieceMeshes(row: Int) throws(PhaseGardenSceneError) -> [(name: String, mesh: Mesh)] {
        guard row >= 0, row < BloomSceneDetail.table.count else { throw .tier(row) }
        let detail: BloomSceneDetail = BloomSceneDetail.table[row]
        let origin: Vec3 = Vec3(0, 0, 0)
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(PhaseGardenSceneError) {
            pieces.append((name: name, mesh: try SceneMeshBuild.closed(name, as: PhaseGardenSceneError.self, make)))
        }
        func bead(_ flower: Int, _ code: Character) throws(MeshError) -> Mesh {
            try Mesh.beads(at: [origin], shapes: [try beadShape(flower: flower, code: code, detail: detail)])
        }
        try add("bed") { () throws(MeshError) -> Mesh in try bedMesh(horizon: 1) }
        try add("bead-sphere") { () throws(MeshError) -> Mesh in try bead(0, BloomSceneCode.none) }
        try add("sphere") { () throws(MeshError) -> Mesh in try slotMark(at: origin, locked: false, detail: detail) }
        try add("lock-cube") { () throws(MeshError) -> Mesh in try slotMark(at: origin, locked: true, detail: detail) }
        try add("capsule") { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: origin, to: Vec3(0, headY - bedTop, 0), radius: stemRadius,
                             segments: detail.capsuleSegments)
        }
        try add("ring") { () throws(MeshError) -> Mesh in
            try ringMesh(tick: 0, halfWidth: tickHalf, top: tickTop, detail: detail)
        }
        for period in [3, 12] {
            try add("petals-\(period)") { () throws(MeshError) -> Mesh in
                try petalMesh(around: origin, period: period, phase: 1, detail: detail)
            }
        }
        try add("dial-8") { () throws(MeshError) -> Mesh in
            try dialMesh(values: Array(repeating: 1, count: 8), detail: detail)
        }
        try add("pips-6") { () throws(MeshError) -> Mesh in
            try pipMesh(around: origin, stamina: 6, lone: 1, detail: detail)
        }
        try add("box-bead") { () throws(MeshError) -> Mesh in try bead(0, BloomSceneCode.alone) }
        try add("square-frame") { () throws(MeshError) -> Mesh in try frameMesh() }
        for shape in 0..<4 {
            try add("glyph-\(shape)") { () throws(MeshError) -> Mesh in try bead(shape, BloomSceneCode.common) }
        }
        return pieces
    }

    /// The 13 synthetic parts that attain the rules bound on detail row `row` (research D6; reachability ignored):
    /// four flowers of period 12 and stamina 6, all bloomed; the 12 links between them with nudge 3; loop 8 with
    /// every slot gusting flower 0 and 7 slots locked; horizon 120 with every bead the shape of most vertices for its
    /// flower on that row; the sync and the hold ring. From the compiler's own part builders, each validated closed.
    /// Records "bound".
    ///
    /// Range: `row` 0 … 3. Cost: 13 parts, at most 39,426 vertices. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part:reason:)` from a builder (cannot occur, research D13).
    static func rulesBoundParts(row: Int) throws(PhaseGardenSceneError) -> [BloomScenePart] {
        guard row >= 0, row < BloomSceneDetail.table.count else { throw .tier(row) }
        let detail: BloomSceneDetail = BloomSceneDetail.table[row]
        let count: Int = PhaseGardenLevel.maxFlowers, horizon: Int = PhaseGardenLevel.maxHorizon
        let loop: Int = PhaseGardenLevel.maxLoop, stamina: Int = PhaseGardenLevel.maxStamina
        let period: Int = PhaseGardenLevel.maxPeriod, hold: Int = PhaseGardenLevel.maxHold
        var links: [BloomLink] = []
        for from in 0..<count {
            for to in 0..<count where to != from {
                links.append(BloomLink(from: from, to: to, nudge: PhaseGardenLevel.maxNudge))
            }
        }
        var parts: [BloomScenePart] = []
        func add(_ kind: BloomPartKind, _ index: Int,
                 _ make: () throws(MeshError) -> Mesh) throws(PhaseGardenSceneError) {
            let mesh: Mesh = try closedMesh(kind, index: index, make)
            parts.append(BloomScenePart(kind: kind, index: index, mesh: mesh, records: "bound", role: role(kind)))
        }
        try add(.ground, 0) { () throws(MeshError) -> Mesh in try bedMesh(horizon: horizon) }
        try add(.loop, 0) { () throws(MeshError) -> Mesh in
            try loopMesh(values: Array(repeating: 1, count: loop), locked: Array(0..<(loop - 1)), detail: detail)
        }
        try add(.pollen, 0) { () throws(MeshError) -> Mesh in try pollenMesh(links: links, of: count, detail: detail) }
        for flower in 0..<count {
            let record: BloomFlowerRecord = BloomFlowerRecord(flower: flower, phase: 0, lone: stamina,
                                                              stamina: stamina, bloom: BloomSceneCode.common)
            try add(.flower, flower) { () throws(MeshError) -> Mesh in
                try flowerMesh(record, of: count, period: period, detail: detail)
            }
        }
        for flower in 0..<count {
            try add(.trail, flower) { () throws(MeshError) -> Mesh in
                var largest: Character = BloomSceneCode.none
                var vertices: Int = 0
                for code in [BloomSceneCode.none, BloomSceneCode.common, BloomSceneCode.alone] {
                    let shape: BeadShape = try beadShape(flower: flower, code: code, detail: detail)
                    let bead: Mesh = try Mesh.beads(at: [Vec3(0, 0, 0)], shapes: [shape])
                    if bead.positions.count > vertices {
                        largest = code
                        vertices = bead.positions.count
                    }
                }
                let record: BloomTrailRecord = BloomTrailRecord(
                    flower: flower, phases: Array(repeating: 0, count: horizon + 1),
                    blooms: Array(repeating: largest, count: horizon + 1))
                return try trailMesh(record, of: count, detail: detail)
            }
        }
        try add(.cursor, 0) { () throws(MeshError) -> Mesh in
            try cursorMesh(tick: horizon, loop: loop, detail: detail)
        }
        try add(.verdict, 0) { () throws(MeshError) -> Mesh in
            try verdictMesh(.synced(tick: horizon - hold, hold: hold), of: count, detail: detail)
        }
        return parts
    }
}
#endif
