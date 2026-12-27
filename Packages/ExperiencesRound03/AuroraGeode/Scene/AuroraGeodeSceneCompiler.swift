// AuroraGeodeSceneCompiler — feature R03-G23-04 T-R03G2304-009, 010, 012, 014, 019 (FR-R03G2304-001 … 009, 012; spec
// C1 … C7; research D1 … D6; contract specs/r03-g23-04-procedural-geometry-scene-compiler/contracts/scene.md §1 … §4).
// The pure scene compiler of Aurora Geode: one fixed layout with x to the east, y up and −z to the north, one lattice
// step per world unit, the crystal lying flat in the middle of a round bed, light at height 0.65 and the aurora outside
// the facets. Every shape is a shared builder (`Mesh.band`, `PolytopeMeshes`, `Mesh.bevelledBox`, `Mesh.framed`,
// `Mesh.beads`, `Mesh.dialMark`, `Mesh.capsule`, `Mesh.flatPrism`, `Mesh.merged`) and every glyph the shared
// `MeshOutline.glyphShape`. Facets, exits, aurora and judgement come from one `AuroraGeodeCrystal.readout` per
// snapshot; the exit point here only places a rod, and no float decides a rule fact.
//
// Parts an edit may rebuild: the ground, crystal, panes, pins and targets depend on the level and the detail row only;
// a source part on its point, a fan on its point and aim, an aurora part on its mask, so `AuroraGeodeSceneCache`
// (AuroraGeodeSceneCache.swift) rebuilds only those whose key is new; the verdict is built per snapshot.
import AuroraGeodeCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// What one snapshot shows, read once from the kernel before any mesh is built: the readout, the source poses, the
/// records texts that need the setting and the two closing values.
///
/// Range: those of a board of a checked level. Cost: O(sources · bands). Deterministic.
struct AuroraGeodeSceneFacts: Sendable, Equatable {
    /// The one readout every part and record uses.
    let readout: AuroraGeodeReadout
    /// One pose per source, in source order.
    let sources: [AuroraGeodeSceneSource]
    /// `readoutHash(level, setting)`: 64 hex characters.
    let readoutHash: String
    /// `judge(level, setting).canonicalText`.
    let judgement: String
}

/// The pure scene compiler of Aurora Geode.
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give equal snapshots.
public enum AuroraGeodeSceneCompiler {
    /// The height light travels at: 0.65 world units.
    public static let lightHeight: Double = 0.65
    /// The authored camera's yaw: 0 (north is up).
    public static let cameraYaw: Double = 0
    /// The authored camera's pitch: 1.0 radian (steep, so no near curtain hides the interior).
    public static let cameraPitch: Double = 1.0

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .crystalSolids
    /// The bed's reach beyond the crystal box's corner: 1.10.
    static let bedMargin: Double = 1.10
    /// The bed's top: 0.10.
    static let bedTop: Double = 0.10
    /// The segments of the bed and the solved ring on every row: 48 (corners on both axes centre the bounds).
    static let roundSegments: Int = 48
    /// The exact solid's units per lattice step: 16.
    static let solidUnits: Int = 16
    /// The slab's thickness in solid units: 4 (0.25, so its top is at 0.35).
    static let slabUnits: Int32 = 4
    /// The slab's chamfer depth in solid units: 1.
    static let slabChamfer: Int = 1
    /// The slab's top and the centre height of the pins: 0.35.
    static let slabTop: Double = 0.35
    /// The radius of a pin: 0.05.
    static let pinRadius: Double = 0.05
    /// The sphere segments of a pin on every row: 2.
    static let pinSegments: Int = 2
    /// What a pane is shorter than its edge: 0.08.
    static let paneInset: Double = 0.08
    /// The height of a pane: 0.45 (y 0.10 … 0.55).
    static let paneHeight: Double = 0.45
    /// The thickness of a pane: 0.08 (0.05 … 0.13 outward).
    static let paneThickness: Double = 0.08
    /// How far outward a pane's middle stands: 0.09.
    static let paneOutward: Double = 0.09
    /// The centre height of a pane: 0.325.
    static let paneY: Double = 0.325
    /// The bevel of the panes and the curtains: 0.02.
    static let glassBevel: Double = 0.02
    /// The distance of neighbouring band lanes along a facet: 0.30.
    static let lanePitch: Double = 0.30
    /// How far outward the target badges stand: 0.70.
    static let badgeOutward: Double = 0.70
    /// The centre height of a target badge: 0.12 (it stands on the bed).
    static let badgeY: Double = 0.12
    /// The circumradius of the target badges and the curtain glyphs: 0.12.
    static let badgeRadius: Double = 0.12
    /// The depth of a target badge: 0.04.
    static let badgeDepth: Double = 0.04
    /// The radius of a free source's ball: 0.20.
    static let ballRadius: Double = 0.20
    /// The edge of a locked source's block: 0.32.
    static let blockEdge: Double = 0.32
    /// The bevel of a locked source's block: 0.04.
    static let blockBevel: Double = 0.04
    /// The radius of a pip: 0.04.
    static let pipRadius: Double = 0.04
    /// The height of a source's first pip: 0.95.
    static let pipBase: Double = 0.95
    /// The rise from pip to pip: 0.10.
    static let pipRise: Double = 0.10
    /// The radius of a rod: 0.03.
    static let rodRadius: Double = 0.03
    /// Where a rod starts, off its source's centre: 0.28.
    static let rodStart: Double = 0.28
    /// The height of a rod's glyph: 0.71.
    static let rodMarkY: Double = 0.71
    /// The circumradius of a rod's glyph: 0.10.
    static let rodMarkRadius: Double = 0.10
    /// The depth of the rod and curtain glyphs: 0.03.
    static let markDepth: Double = 0.03
    /// The radius of the bead on a corner spill: 0.07.
    static let cornerRadius: Double = 0.07
    /// How far outward the curtains and their glyphs stand: 0.36.
    static let curtainOutward: Double = 0.36
    /// The width of a curtain: 0.22.
    static let curtainWidth: Double = 0.22
    /// The height of a curtain: 0.90 (y 0.12 … 1.02).
    static let curtainHeight: Double = 0.90
    /// The thickness of a curtain: 0.05.
    static let curtainThickness: Double = 0.05
    /// The centre height of a curtain: 0.57.
    static let curtainY: Double = 0.57
    /// The height of a curtain's glyph: 1.05.
    static let curtainMarkY: Double = 1.05
    /// What the solved ring's outer radius is below the bed's: 0.04.
    static let ringOuterInset: Double = 0.04
    /// What the solved ring's inner radius is below the bed's: 0.14.
    static let ringInnerInset: Double = 0.14
    /// The top of the solved ring: 0.16.
    static let ringTop: Double = 0.16
    /// The dark frame's inner radius (centre to corner): 0.18.
    static let frameInner: Double = 0.18
    /// The dark frame's outer radius (centre to corner): 0.24.
    static let frameOuter: Double = 0.24
    /// The dark frame's bottom: 0.20.
    static let frameBottom: Double = 0.20
    /// The dark frame's top: 0.26.
    static let frameTop: Double = 0.26
    /// The dark frame's segments: 4 (a hollow square, told from the ring by shape).
    static let frameSegments: Int = 4
    /// The circumradius of the stray diamond: 0.16.
    static let diamondRadius: Double = 0.16
    /// The depth of the stray diamond: 0.05.
    static let diamondDepth: Double = 0.05
    /// The height of the stray diamond: 1.20.
    static let diamondY: Double = 1.20
    /// The glyph shape index of the diamond: 3 (bands use 0 circle, 1 triangle, 2 square).
    static let diamondShape: Int = 3

    /// The world centre of lattice point (`x`, `y`) at light height: (x − W ÷ 2, 0.65, H ÷ 2 − y), a source mark or a
    /// step target.
    ///
    /// Range: total; any integers are placed by the same formula (ask `AuroraGeodeCrystal.isInterior` first). Cost:
    /// O(1). Deterministic; exact in x and z.
    public static func lightPoint(_ level: AuroraGeodeLevel, x: Int, y: Int) -> Vec3 {
        latticePoint(level, x: x, y: y, height: lightHeight)
    }

    /// The scene of `level` at `setting` and quality `tier` (through a fresh `AuroraGeodeSceneCache`), planned against
    /// the tier's "Crystal solids" budget.
    ///
    /// Range: `tier` 0 … 3, `setting` a board of the level (checked in that order; nothing is built before the checks
    /// pass). Cost: one readout, one judgement, one readout hash, the parts of each row tried (at most 4) and one
    /// validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: AuroraGeodeLevel, setting: AuroraGeodeSetting, tier: Int)
        throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot {
        let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:aspect:)` of its bounds with
    /// yaw 0 and pitch 1.0.
    ///
    /// Range: any snapshot and aspect (width ÷ height; an aspect that is not finite and positive is framed as 1).
    /// Cost: O(1). Deterministic.
    public static func camera(_ snapshot: AuroraGeodeSceneSnapshot, aspect: Double = 1) -> OrbitCamera {
        var camera: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                               radius: snapshot.boundsRadius, aspect: aspect)
        camera.yaw = cameraYaw
        camera.pitch = cameraPitch
        return camera
    }
}

// MARK: - Checks and records

extension AuroraGeodeSceneCompiler {
    /// The scene planned against an explicit `budget` (the step-down and refusal seam). As the public overload, which
    /// passes the tier's family budget down the same path.
    ///
    /// Range, cost and determinism: as the public overload; any `budget`.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    static func compile(_ level: AuroraGeodeLevel, setting: AuroraGeodeSetting, tier: Int, budget: FamilyBudget)
        throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot {
        let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
        return try cache.snapshot(setting: setting, tier: tier, budget: budget)
    }

    /// The tier, then the first failing board check; nothing is read from the crystal's bands or built before they
    /// pass. Range: any input. Cost: O(sources² + sources · facets). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.setting(reason:)` with `boardReason`'s text.
    static func validate(_ level: AuroraGeodeLevel, setting: AuroraGeodeSetting,
                         tier: Int) throws(AuroraGeodeSceneError) {
        guard tier >= 0, tier < AuroraGeodeSceneDetail.table.count else { throw .tier(tier) }
        if let reason = boardReason(level, setting) { throw .setting(reason: reason) }
    }

    /// `AuroraGeodePuzzle.isBoard`'s checks split by reason in its order: "sources" (another source count); per source
    /// i "aim <i>" (outside 0 … 7), "point <i>" (not interior), "shared <i>" (on an earlier source's point); then per
    /// locked source "locked <i>" (not as stored); nil exactly where `isBoard` holds.
    ///
    /// Range: any setting; never traps. Cost: O(sources² + sources · facets). Deterministic.
    static func boardReason(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String? {
        let sources: [AuroraGeodeSource] = setting.sources
        guard sources.count == level.sourceCount else { return "sources" }
        for index in 0..<sources.count {
            let source: AuroraGeodeSource = sources[index]
            guard source.aim >= 0, source.aim < AuroraGeodeLevel.compassCount else { return "aim \(index)" }
            guard AuroraGeodeCrystal.isInterior(level, x: source.x, y: source.y) else { return "point \(index)" }
            for other in 0..<index where sources[other].x == source.x && sources[other].y == source.y {
                return "shared \(index)"
            }
        }
        let stored: [AuroraGeodeSource] = level.startSetting.sources
        for index in level.locked where index >= 0 && index < stored.count && index < sources.count {
            guard sources[index] == stored[index] else { return "locked \(index)" }
        }
        return nil
    }

    /// The facts of `setting`: one readout, the poses, the readout hash and the judgement.
    ///
    /// Range: a board of the level. Cost: three kernel evaluations. Deterministic.
    static func facts(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> AuroraGeodeSceneFacts {
        var poses: [AuroraGeodeSceneSource] = []
        for (index, source) in setting.sources.enumerated() {
            poses.append(AuroraGeodeSceneSource(index: index, x: source.x, y: source.y, aim: source.aim,
                                                locked: level.locked.contains(index)))
        }
        return AuroraGeodeSceneFacts(readout: AuroraGeodeCrystal.readout(level, setting), sources: poses,
                                     readoutHash: AuroraGeodeCrystal.readoutHash(level, setting),
                                     judgement: AuroraGeodeCrystal.judge(level, setting).canonicalText)
    }

    /// The colour role of `kind`: the role of the same name. Range: every kind. Cost: O(1). Deterministic.
    static func role(_ kind: AuroraGeodeScenePartKind) -> AuroraGeodeSceneColorRole {
        switch kind {
        case .ground: return .ground
        case .crystal: return .crystal
        case .panes: return .panes
        case .lattice: return .lattice
        case .target: return .target
        case .source: return .source
        case .fan: return .fan
        case .aurora: return .aurora
        case .verdict: return .verdict
        }
    }

    /// "<W>,<H>", the ground's records. Range: any level. Cost: O(1). Deterministic.
    static func groundText(_ level: AuroraGeodeLevel) -> String {
        CurriculumText.joined([level.width, level.height])
    }

    /// "<W>,<H>|<ne>,<nw>,<sw>,<se>", the crystal's records. Range: any level. Cost: O(1). Deterministic.
    static func crystalText(_ level: AuroraGeodeLevel) -> String {
        groundText(level) + "|" + CurriculumText.joined(level.cuts)
    }

    /// "<k>:<mask>" of each of `facets` with a target, in order, joined by ";": the targets' records.
    ///
    /// Range: compass indices 0 … 7. Cost: O(facets). Deterministic.
    static func targetText(_ level: AuroraGeodeLevel, facets: [Int]) -> String {
        var texts: [String] = []
        for facet in facets where level.targets[facet] != 0 { texts.append("\(facet):\(level.targets[facet])") }
        return texts.joined(separator: ";")
    }

    /// "<x>.<y>", then "l" when locked: a source part's records. Range: any pose. Cost: O(1). Deterministic.
    static func sourceText(_ source: AuroraGeodeSceneSource) -> String {
        "\(source.x).\(source.y)" + (source.locked ? "l" : "")
    }

    /// "<x>.<y>/<aim>|<b0>;<b1>;<b2>", each band its exit facets joined by "+": a fan's records.
    ///
    /// Range: any pose; one facet list per band. Cost: O(bands). Deterministic.
    static func fanText(_ source: AuroraGeodeSceneSource, exits: [[Int]]) -> String {
        var bands: [String] = []
        for facets in exits {
            var names: [String] = []
            for facet in facets { names.append(String(facet)) }
            bands.append(names.joined(separator: "+"))
        }
        return "\(source.x).\(source.y)/\(source.aim)|" + bands.joined(separator: ";")
    }
}

// MARK: - Layout

extension AuroraGeodeSceneCompiler {
    /// The world centre of lattice point (`x`, `y`) at `height`: `LatticeLayout.cellCentre` with the size
    /// (W + 1, H + 1, 1). Range: total. Cost: O(1). Deterministic; exact in x and z.
    static func latticePoint(_ level: AuroraGeodeLevel, x: Int, y: Int, height: Double) -> Vec3 {
        LatticeLayout.cellCentre(GridPoint(x: x, y: y, z: 0),
                                 size: GridPoint(x: level.width + 1, y: level.height + 1, z: 1), lift: height)
    }

    /// The bed's radius: ½ √(W² + H²) + 1.10. Range: sides ≥ 0. Cost: O(1). Deterministic.
    static func bedRadius(width: Int, height: Int) -> Double {
        let square: Double = Double(width * width + height * height)
        return square.squareRoot() / 2 + bedMargin
    }

    /// The world direction of compass index `direction`, unit length: (dx, 0, −dy) normalised.
    ///
    /// Range: 0 … 7. Cost: O(1). Deterministic.
    static func compassVector(_ direction: Int) -> Vec3 {
        let step: (dx: Int, dy: Int) = AuroraGeodeCrystal.compass[direction]
        return Vec3(Double(step.dx), 0, Double(-step.dy)).normalized
    }

    /// The frame of facet `facet`: its edge's middle at y 0, the outward and along (counter-clockwise seen from above)
    /// unit vectors and the edge length. With up = (0, 1, 0), (along, up, outward) is right-handed.
    ///
    /// Range: 0 … 7; an absent bevel gives the box corner with length 0, any other index a frame of zeros. Cost: O(1).
    /// Deterministic; the middle is exact.
    static func facetFrame(_ level: AuroraGeodeLevel, facet: Int)
        -> (middle: Vec3, outward: Vec3, along: Vec3, length: Double) {
        let zero: Vec3 = Vec3(0, 0, 0)
        let w: Int = level.width
        let h: Int = level.height
        let ne: Int = level.cuts[0]
        let nw: Int = level.cuts[1]
        let sw: Int = level.cuts[2]
        let se: Int = level.cuts[3]
        let first: (x: Int, y: Int)
        let second: (x: Int, y: Int)
        switch facet {
        case 0: (first, second) = ((x: w, y: se), (x: w, y: h - ne))
        case 1: (first, second) = ((x: w, y: h - ne), (x: w - ne, y: h))
        case 2: (first, second) = ((x: w - ne, y: h), (x: nw, y: h))
        case 3: (first, second) = ((x: nw, y: h), (x: 0, y: h - nw))
        case 4: (first, second) = ((x: 0, y: h - nw), (x: 0, y: sw))
        case 5: (first, second) = ((x: 0, y: sw), (x: sw, y: 0))
        case 6: (first, second) = ((x: sw, y: 0), (x: w - se, y: 0))
        case 7: (first, second) = ((x: w - se, y: 0), (x: w, y: se))
        default: return (middle: zero, outward: zero, along: zero, length: 0)
        }
        let start: Vec3 = latticePoint(level, x: first.x, y: first.y, height: 0)
        let end: Vec3 = latticePoint(level, x: second.x, y: second.y, height: 0)
        let step: (dx: Int, dy: Int) = AuroraGeodeCrystal.compass[facet]
        let along: Vec3 = Vec3(Double(-step.dy), 0, Double(-step.dx)).normalized
        return (middle: (start + end) * 0.5, outward: compassVector(facet), along: along,
                length: (end - start).length)
    }

    /// The point `outward` from facet `facet`'s edge in band `band`'s lane, (band − 1) · 0.30 along, at height `y`.
    ///
    /// Range: a present facet, band 0 … 2. Cost: O(1). Deterministic.
    static func lanePoint(_ level: AuroraGeodeLevel, facet: Int, band: Int, outward: Double, y: Double) -> Vec3 {
        let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = facetFrame(level, facet: facet)
        let lane: Double = Double(band - 1) * lanePitch
        return frame.middle + frame.outward * outward + frame.along * lane + Vec3(0, y, 0)
    }

    /// The compass direction of band `band` of a source aimed `aim`: aim + band − 1 around the ring of 8.
    ///
    /// Range: any integers. Cost: O(1). Deterministic.
    static func bandDirection(aim: Int, band: Int) -> Int {
        RingTurns.wrapped(aim + band - 1, count: AuroraGeodeLevel.compassCount)
    }

    /// The exit point of band `band` of `source` at light height, on the plane a x + b y = d of facet `facet` (the
    /// first one the readout names): source + direction · (d − a x − b y) ÷ (a dx + b dy). It places a rod and decides
    /// nothing.
    ///
    /// Range: a facet the band leaves through; for an absent facet or one the band does not run towards, the source's
    /// own light point. Cost: O(facets). Deterministic; exact (a whole or half number of steps).
    static func exitPoint(_ level: AuroraGeodeLevel, source: AuroraGeodeSource, band: Int, facet: Int) -> Vec3 {
        let start: Vec3 = lightPoint(level, x: source.x, y: source.y)
        let step: (dx: Int, dy: Int) = AuroraGeodeCrystal.compass[bandDirection(aim: source.aim, band: band)]
        for (index, plane) in AuroraGeodeCrystal.facets(level) where index == facet {
            let rate: Int = Int(plane.a) * step.dx + Int(plane.b) * step.dy
            guard rate > 0 else { return start }
            let slack: Double = Double(plane.slack(at: GridPoint(x: source.x, y: source.y, z: 0)))
            let steps: Double = slack / Double(rate)
            return start + Vec3(Double(step.dx), 0, Double(-step.dy)) * steps
        }
        return start
    }

    /// The bands of `mask`, ascending: the set bits among 0 … 2. Range: any mask. Cost: O(bands). Deterministic.
    static func bands(_ mask: Int) -> [Int] {
        var result: [Int] = []
        for band in 0..<AuroraGeodeLevel.bandCount where (mask >> band) & 1 == 1 { result.append(band) }
        return result
    }
}

// MARK: - Part builders

extension AuroraGeodeSceneCompiler {
    /// `SceneMeshBuild.closed` under the part name "<kind> <index>": the built mesh, validated as closed.
    ///
    /// Range: any closure. Cost: the build and one validation. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a build error or an open mesh.
    static func closedMesh(_ kind: AuroraGeodeScenePartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(AuroraGeodeSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: AuroraGeodeSceneError.self, make)
    }

    /// The bed: a solid cylinder of the bed radius, y 0 … 0.10, of 48 segments.
    ///
    /// Range: sides ≥ 1. Cost: 100 vertices. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func groundMesh(width: Int, height: Int) throws(MeshError) -> Mesh {
        try Mesh.band(inner: 0, outer: bedRadius(width: width, height: height), bottom: 0, top: bedTop,
                      segments: roundSegments)
    }

    /// The crystal slab: the exact box 16 W × 16 H × 4 clipped by each of `bevels` with its offset times 16, every edge
    /// chamfered by 1, then laid flat at y 0.10 … 0.35 by one frame of scale 1/16; validated as closed.
    ///
    /// Range: sides 4 … 10; `bevels` the level's own bevel planes. n facets give 24 n vertices and 16 n − 4 triangles.
    /// Cost: at most 28 exact clips. Deterministic; exact up to the frame.
    /// - Throws: `.mesh(part: "crystal 0", reason:)` for a refused clip or chamfer, a build error or an open solid.
    static func crystalMesh(width: Int, height: Int, bevels: [HalfSpace]) throws(AuroraGeodeSceneError) -> Mesh {
        let units: Int = solidUnits
        let solid: ExactPolytope
        do {
            var clipped: ExactPolytope = try ExactPolytope(
                boxMin: (0, 0, 0), boxMax: (Int32(width * units), Int32(height * units), slabUnits))
            for plane in bevels {
                let scaled: HalfSpace = try HalfSpace(a: plane.a, b: plane.b, c: plane.c, d: plane.d * Int64(units))
                clipped = try clipped.clipped(by: scaled)
            }
            solid = try PolytopeMeshes.chamfered(clipped, depth: slabChamfer)
        } catch {
            throw .mesh(part: "\(AuroraGeodeScenePartKind.crystal.rawValue) 0", reason: "\(error)")
        }
        let origin: Vec3 = Vec3(-Double(width) / 2, bedTop, Double(height) / 2)
        return try closedMesh(.crystal, index: 0) { () throws(MeshError) -> Mesh in
            try PolytopeMeshes.mesh(solid).framed(origin: origin, x: Vec3(1, 0, 0), y: Vec3(0, 0, -1),
                                                  z: Vec3(0, 1, 0), scale: 1 / Double(units))
        }
    }

    /// The bevel planes of `level`: its present facets of odd compass index, in compass order.
    ///
    /// Range: 0 … 4 planes. Cost: O(facets). Deterministic.
    static func bevels(_ level: AuroraGeodeLevel) -> [HalfSpace] {
        var result: [HalfSpace] = []
        for (index, plane) in AuroraGeodeCrystal.facets(level) where index % 2 == 1 { result.append(plane) }
        return result
    }

    /// The panes: per facet of `facets` a bevelled box, its edge less 0.08 long, 0.45 high and 0.08 thick, 0.09
    /// outward at y 0.325, merged.
    ///
    /// Range: 4 … 8 present facets. Cost: one box per facet. Deterministic. - Throws: `MeshError` from a builder.
    static func panesMesh(_ level: AuroraGeodeLevel, facets: [Int],
                          detail: AuroraGeodeSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for facet in facets {
            let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = facetFrame(level, facet: facet)
            let size: Vec3 = Vec3(frame.length - paneInset, paneHeight, paneThickness)
            let box: Mesh = try Mesh.bevelledBox(size: size, radius: glassBevel, segments: detail.bevelSegments)
            let origin: Vec3 = frame.middle + frame.outward * paneOutward + Vec3(0, paneY, 0)
            meshes.append(try box.framed(origin: origin, x: frame.along, y: Vec3(0, 1, 0), z: frame.outward))
        }
        return try Mesh.merged(meshes)
    }

    /// The pins: a sphere of 0.05 at y 0.35 on every point of `points`, merged in order.
    ///
    /// Range: 1 … 81 points. Cost: 17 vertices per point. Deterministic. - Throws: `MeshError` from `Mesh.beads`.
    static func latticeMesh(_ level: AuroraGeodeLevel, points: [GridPoint]) throws(MeshError) -> Mesh {
        var centres: [Vec3] = []
        for point in points { centres.append(latticePoint(level, x: point.x, y: point.y, height: slabTop)) }
        let pin: BeadShape = .sphere(radius: pinRadius, segments: pinSegments)
        return try Mesh.beads(at: centres, shapes: Array(repeating: pin, count: centres.count))
    }

    /// The wanted aurora: per facet of `facets` and target band a flat glyph (circumradius 0.12, depth 0.04) on the
    /// bed, 0.70 outward in the band's lane, merged.
    ///
    /// Range: 1 … 24 target bands. Cost: at most 72 vertices per band. Deterministic. - Throws: `MeshError` from
    /// `glyphShape` or `Mesh.beads`.
    static func targetMesh(_ level: AuroraGeodeLevel, facets: [Int]) throws(MeshError) -> Mesh {
        var centres: [Vec3] = []
        var shapes: [BeadShape] = []
        for facet in facets {
            for band in bands(level.targets[facet]) {
                centres.append(lanePoint(level, facet: facet, band: band, outward: badgeOutward, y: badgeY))
                shapes.append(.badge(outline: try MeshOutline.glyphShape(band, circumradius: badgeRadius),
                                     depth: badgeDepth))
            }
        }
        return try Mesh.beads(at: centres, shapes: shapes)
    }

    /// The mark of `source` at light height: a ball of 0.20 when free, a block of 0.32 (bevel 0.04) when locked, and
    /// index + 1 pips of 0.04 from y 0.95 up at 0.10, merged.
    ///
    /// Range: index 0 … 3. Cost: one mark and at most 4 spheres. Deterministic. - Throws: `MeshError` from a builder.
    static func sourceMesh(_ level: AuroraGeodeLevel, source: AuroraGeodeSceneSource,
                           detail: AuroraGeodeSceneDetail) throws(MeshError) -> Mesh {
        let centre: Vec3 = lightPoint(level, x: source.x, y: source.y)
        let mark: Mesh = try Mesh.dialMark(at: centre, adjustable: !source.locked, radius: ballRadius,
                                           cubeSize: blockEdge, cubeBevel: blockBevel,
                                           sphereSegments: detail.ballSegments, bevelSegments: detail.bevelSegments)
        var centres: [Vec3] = []
        for pip in 0...max(source.index, 0) {
            centres.append(Vec3(centre.x, pipBase + pipRise * Double(pip), centre.z))
        }
        let shape: BeadShape = .sphere(radius: pipRadius, segments: detail.smallSegments)
        let pips: Mesh = try Mesh.beads(at: centres, shapes: Array(repeating: shape, count: centres.count))
        return try Mesh.merged([mark, pips])
    }

    /// The three bands of `source`: per band a rod of 0.03 from 0.28 off the source to its exit point; then per band
    /// its flat glyph (0.10, depth 0.03) over the rod's middle at y 0.71; then a bead of 0.07 on the exit point of
    /// every band that leaves through two facets; merged in that order.
    ///
    /// Range: `exits` the readout's facets per band, one or two each. Cost: three rods, three glyphs, at most three
    /// beads. Deterministic. - Throws: `.invalidInput` for a band without an exit facet (never on a board); otherwise
    /// `MeshError` from a builder.
    static func fanMesh(_ level: AuroraGeodeLevel, source: AuroraGeodeSceneSource, exits: [[Int]],
                        detail: AuroraGeodeSceneDetail) throws(MeshError) -> Mesh {
        let light: AuroraGeodeSource = AuroraGeodeSource(x: source.x, y: source.y, aim: source.aim)
        let centre: Vec3 = lightPoint(level, x: source.x, y: source.y)
        var meshes: [Mesh] = []
        var centres: [Vec3] = []
        var shapes: [BeadShape] = []
        var corners: [Vec3] = []
        for (band, facets) in exits.enumerated() {
            guard let facet = facets.first else { throw .invalidInput("band \(band) has no exit facet") }
            let direction: Vec3 = compassVector(bandDirection(aim: source.aim, band: band))
            let start: Vec3 = centre + direction * rodStart
            let end: Vec3 = exitPoint(level, source: light, band: band, facet: facet)
            meshes.append(try Mesh.capsule(from: start, to: end, radius: rodRadius, segments: detail.rodSegments))
            centres.append(Vec3((start.x + end.x) / 2, rodMarkY, (start.z + end.z) / 2))
            shapes.append(.badge(outline: try MeshOutline.glyphShape(band, circumradius: rodMarkRadius),
                                 depth: markDepth))
            if facets.count > 1 { corners.append(end) }
        }
        for corner in corners {
            centres.append(corner)
            shapes.append(.sphere(radius: cornerRadius, segments: detail.smallSegments))
        }
        meshes.append(try Mesh.beads(at: centres, shapes: shapes))
        return try Mesh.merged(meshes)
    }

    /// The light on facet `facet`: per band of `mask` an upright curtain 0.22 × 0.90 × 0.05 (y 0.12 … 1.02), 0.36
    /// outward in the band's lane; then per band its flat glyph (0.12, depth 0.03) on top at y 1.05; merged.
    ///
    /// Range: a present facet, mask 1 … 7. Cost: one box and one glyph per band. Deterministic. - Throws: `MeshError`
    /// from a builder (`.invalidInput` for mask 0).
    static func auroraMesh(_ level: AuroraGeodeLevel, facet: Int, mask: Int,
                           detail: AuroraGeodeSceneDetail) throws(MeshError) -> Mesh {
        let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = facetFrame(level, facet: facet)
        let size: Vec3 = Vec3(curtainWidth, curtainHeight, curtainThickness)
        let curtain: Mesh = try Mesh.bevelledBox(size: size, radius: glassBevel, segments: detail.bevelSegments)
        var meshes: [Mesh] = []
        var centres: [Vec3] = []
        var shapes: [BeadShape] = []
        for band in bands(mask) {
            let origin: Vec3 = lanePoint(level, facet: facet, band: band, outward: curtainOutward, y: curtainY)
            meshes.append(try curtain.framed(origin: origin, x: frame.along, y: Vec3(0, 1, 0), z: frame.outward))
            centres.append(lanePoint(level, facet: facet, band: band, outward: curtainOutward, y: curtainMarkY))
            shapes.append(.badge(outline: try MeshOutline.glyphShape(band, circumradius: badgeRadius),
                                 depth: markDepth))
        }
        meshes.append(try Mesh.beads(at: centres, shapes: shapes))
        return try Mesh.merged(meshes)
    }

    /// The physical judgement: `solved` a ring on the bed's rim, `dark` a hollow square frame over the unlit target
    /// badge, `stray` a solid diamond over the unwanted curtain.
    ///
    /// Range: a judgement of `physicalJudge`; `impossible`, which it never gives, is refused. Cost: at most 245
    /// vertices. Deterministic. - Throws: `.invalidInput` for `impossible`; otherwise `MeshError` from a builder.
    static func verdictMesh(_ level: AuroraGeodeLevel, judgement: AuroraGeodeJudgement) throws(MeshError) -> Mesh {
        switch judgement {
        case .solved:
            return try ringMesh(width: level.width, height: level.height)
        case let .dark(facet, band):
            let place: Vec3 = lanePoint(level, facet: facet, band: band, outward: badgeOutward, y: 0)
            return try frameMesh().translated(by: place)
        case let .stray(facet, band):
            return try diamondMesh(at: lanePoint(level, facet: facet, band: band, outward: curtainOutward,
                                                 y: diamondY))
        case .impossible:
            throw .invalidInput("a physical judgement is never impossible")
        }
    }

    /// The solved ring: a band 0.14 … 0.04 inside the bed's radius, y 0.10 … 0.16, of 48 segments.
    ///
    /// Range: sides ≥ 1. Cost: 245 vertices. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func ringMesh(width: Int, height: Int) throws(MeshError) -> Mesh {
        let radius: Double = bedRadius(width: width, height: height)
        return try Mesh.band(inner: radius - ringInnerInset, outer: radius - ringOuterInset, bottom: bedTop,
                             top: ringTop, segments: roundSegments)
    }

    /// The dark frame about the y axis: a band 0.18 … 0.24, y 0.20 … 0.26, of 4 segments.
    ///
    /// Range: none. Cost: 25 vertices. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func frameMesh() throws(MeshError) -> Mesh {
        try Mesh.band(inner: frameInner, outer: frameOuter, bottom: frameBottom, top: frameTop,
                      segments: frameSegments)
    }

    /// The stray diamond at `centre`: a flat prism of circumradius 0.16 and depth 0.05.
    ///
    /// Range: finite `centre`. Cost: 24 vertices. Deterministic. - Throws: `MeshError` from `glyphShape` or
    /// `Mesh.flatPrism`.
    static func diamondMesh(at centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.flatPrism(outline: try MeshOutline.glyphShape(diamondShape, circumradius: diamondRadius),
                           depth: diamondDepth, centre: centre)
    }
}

// MARK: - Test seams

#if DEBUG || VISUALCORE_AUTOMATION
extension AuroraGeodeSceneCompiler {
    /// The 14 pieces of detail row `row` in the probe's order and with its names: bed, crystal-4, crystal-8, box,
    /// source-ball, rod, small-ball, pin, glyph-0 … glyph-2, diamond, ring, frame, each validated as closed.
    ///
    /// Range: `row` 0 … 3; the crystal of 4 × 4 without cuts and with four cuts of 1. Cost: 14 small meshes.
    /// Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part:reason:)` from a builder, naming the piece.
    static func pieceMeshes(row: Int) throws(AuroraGeodeSceneError) -> [(name: String, mesh: Mesh)] {
        guard row >= 0, row < AuroraGeodeSceneDetail.table.count else { throw .tier(row) }
        let detail: AuroraGeodeSceneDetail = AuroraGeodeSceneDetail.table[row]
        let side: Int = AuroraGeodeLevel.minSide
        let origin: Vec3 = Vec3(0, 0, 0)
        var bevels: [HalfSpace] = []
        do {
            bevels.append(try HalfSpace(a: 1, b: 1, c: 0, d: Int64(2 * side - 1)))
            bevels.append(try HalfSpace(a: -1, b: 1, c: 0, d: Int64(side - 1)))
            bevels.append(try HalfSpace(a: -1, b: -1, c: 0, d: -1))
            bevels.append(try HalfSpace(a: 1, b: -1, c: 0, d: Int64(side - 1)))
        } catch {
            throw .mesh(part: "crystal-8", reason: "\(error)")
        }
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(AuroraGeodeSceneError) {
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: AuroraGeodeSceneError.self, make)
            pieces.append((name: name, mesh: mesh))
        }
        try add("bed") { () throws(MeshError) -> Mesh in try groundMesh(width: side, height: side) }
        pieces.append((name: "crystal-4", mesh: try crystalMesh(width: side, height: side, bevels: [])))
        pieces.append((name: "crystal-8", mesh: try crystalMesh(width: side, height: side, bevels: bevels)))
        try add("box") { () throws(MeshError) -> Mesh in
            try Mesh.bevelledBox(size: Vec3(curtainWidth, curtainHeight, curtainThickness), radius: glassBevel,
                                 segments: detail.bevelSegments)
        }
        try add("source-ball") { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: origin, radius: ballRadius, segments: detail.ballSegments)
        }
        try add("rod") { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: origin, to: Vec3(1, 0, 1), radius: rodRadius, segments: detail.rodSegments)
        }
        try add("small-ball") { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: origin, radius: pipRadius, segments: detail.smallSegments)
        }
        try add("pin") { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: origin, radius: pinRadius, segments: pinSegments)
        }
        for band in 0..<AuroraGeodeLevel.bandCount {
            try add("glyph-\(band)") { () throws(MeshError) -> Mesh in
                try Mesh.flatPrism(outline: try MeshOutline.glyphShape(band, circumradius: badgeRadius),
                                   depth: badgeDepth, centre: origin)
            }
        }
        try add("diamond") { () throws(MeshError) -> Mesh in try diamondMesh(at: origin) }
        try add("ring") { () throws(MeshError) -> Mesh in try ringMesh(width: side, height: side) }
        try add("frame") { () throws(MeshError) -> Mesh in try frameMesh() }
        return pieces
    }

    /// The 22 parts of the rules bound on detail row `row`, every part at its largest whether reachable or not: a
    /// 10 × 10 crystal with four cuts of 1 (8 facets, 81 points), all 24 bands wanted and lit, 4 sources with 3
    /// locked, all 12 bands with a corner bead and the ring. Built by the cache's own part path.
    ///
    /// Range: `row` 0 … 3. Cost: one full scene. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.setting(reason:)` with the level's reason code if the fixed level were
    ///   refused (it is not); `.mesh(part:reason:)` from a builder.
    static func rulesBoundParts(row: Int) throws(AuroraGeodeSceneError) -> [AuroraGeodeScenePart] {
        guard row >= 0, row < AuroraGeodeSceneDetail.table.count else { throw .tier(row) }
        let side: Int = AuroraGeodeLevel.maxSide
        let level: AuroraGeodeLevel
        do {
            level = try AuroraGeodeLevel(id: "rules-bound", width: side, height: side, cuts: [1, 1, 1, 1],
                                         sourceX: [2, 5, 7, 3], sourceY: [2, 5, 3, 7], aims: [0, 1, 2, 3],
                                         locked: [1, 2, 3], targets: Array(repeating: 7, count: 8),
                                         budget: AuroraGeodeLevel.maxBudget)
        } catch {
            throw .setting(reason: error.reasonCode)
        }
        let real: AuroraGeodeSceneFacts = facts(level, level.startSetting)
        // A band with one exit names it twice, so every band gets its corner bead.
        var exits: [[[Int]]] = []
        for fan in real.readout.exits {
            var spilled: [[Int]] = []
            for facets in fan { spilled.append(facets.count == 1 ? facets + facets : facets) }
            exits.append(spilled)
        }
        let largest: AuroraGeodeReadout = AuroraGeodeReadout(
            facets: real.readout.facets, exits: exits,
            aurora: Array(repeating: 7, count: AuroraGeodeLevel.compassCount), judgement: .solved)
        let bound: AuroraGeodeSceneFacts = AuroraGeodeSceneFacts(
            readout: largest, sources: real.sources, readoutHash: real.readoutHash, judgement: real.judgement)
        return try AuroraGeodeSceneCache(level: level).rowParts(row: row, facts: bound)
    }
}
#endif
