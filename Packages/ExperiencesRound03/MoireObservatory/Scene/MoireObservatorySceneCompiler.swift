// MoireObservatorySceneCompiler — feature R03-G22-04 T-R03G2204-014, 015, 017, 019, 024 (FR-R03G2204-001 … 009, 011 …
// 013; spec D1 … D11; contract specs/r03-g22-04-procedural-geometry-scene-compiler/contracts/scene.md §1 … §5). The
// pure scene compiler of Moire Observatory: an upright instrument that faces the player. Sky x runs right, sky y runs
// up and the layers stack along +z; the console with one column per layer stands below the sky.
//
// Every shape is a shared builder of VisualCoreScenes (`LatticeLayout.bed`, `Mesh.extrusion`, `Mesh.capsule`,
// `Mesh.band`, `Mesh.beads`, `Mesh.sectorRing`, `Mesh.dialMark`, `Mesh.sphere`, `Mesh.bevelledBox`,
// `MeshOutline.glyphShape` and the shared star outline); this file holds the sizes, the places and the bar rule. One
// `MoireObservatorySky.readout` per snapshot names every lit point, star and stray of all parts and records: a bar is
// grouped from lit points, never worked out from an offset, and a mast stands on a star, never on a drawn crossing.
//
// The parts that may change (gratings, dials, field, stars, tally, verdict) never reach past board, foot and corner
// posts, so the bounding sphere and the camera depend on the level only. The path of a snapshot is in
// MoireObservatorySceneCache.swift.
import MoireObservatoryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The pure scene compiler of Moire Observatory.
///
/// Deterministic: no time, randomness, GPU state, UIKit or play state; equal inputs give equal snapshots.
public enum MoireObservatorySceneCompiler {
    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .waveMathematics

    /// The z of layer 0: 0.28.
    static let planeBase: Double = 0.28
    /// The z step from one layer to the next: 0.16.
    static let planeStep: Double = 0.16
    /// The reach of the sky board beyond half a cell pitch per side, the bed's margin: 0.50.
    static let boardMargin: Double = 0.50
    /// The depth of the sky board and the console board, z −0.10 … 0: 0.10.
    static let boardDepth: Double = 0.10
    /// The gap between the sky board and the console board: 0.10.
    static let consoleGap: Double = 0.10
    /// The height of the foot: 0.10.
    static let footHeight: Double = 0.10
    /// The back of the foot: z −0.60.
    static let footBack: Double = -0.60
    /// The front of the foot: z 1.00.
    static let footFront: Double = 1.00
    /// The column pitch per sky point of the longer side with 2 or 3 layers: 0.30.
    static let pitchFactor: Double = 0.30
    /// The column pitch per sky point of the longer side with 4 layers: 0.42.
    static let widePitchFactor: Double = 0.42
    /// The constant part of the column pitch: 0.4.
    static let pitchBase: Double = 0.4

    /// The distance of the frame from the outermost sky points: 0.42.
    static let frameReach: Double = 0.42
    /// The radius of a corner post: 0.04.
    static let postRadius: Double = 0.04
    /// The end of a post's axis in front of the last layer: 0.38, so its tip is 0.42 in front, before every cap.
    static let postFront: Double = 0.38
    /// The radius of a rail: 0.025.
    static let railRadius: Double = 0.025
    /// How much an upright rail or rod is shorter at each end, so that no two share a position: 0.01 (ruling R2).
    static let cornerInset: Double = 0.01

    /// The inner radius of both marks: 0.30.
    static let markInner: Double = 0.30
    /// The outer radius of a target's round ring: 0.38.
    static let ringOuter: Double = 0.38
    /// The distance from the centre to the outer corners of a forbidden point's frame: 0.40.
    static let squareOuter: Double = 0.40
    /// The front of both marks: z 0.05.
    static let markTop: Double = 0.05
    /// The segments of every four-cornered band: 4 on all rows.
    static let squareSegments: Int = 4
    /// The edge of a field post: 0.16.
    static let fieldEdge: Double = 0.16
    /// The height of a field post that no layer lights, and the rise per layer that does: 0.03.
    static let fieldStep: Double = 0.03

    /// The width of a bar: 0.09.
    static let barWidth: Double = 0.09
    /// The depth of a bar: 0.04.
    static let barDepth: Double = 0.04
    /// The reach of a bar beyond its first and last lit point: 0.35.
    static let barReach: Double = 0.35
    /// The radius of the ball on a lit point: 0.07.
    static let ballRadius: Double = 0.07
    /// The circumradius of a grating's glyph tag: 0.16.
    static let tagRadius: Double = 0.16
    /// The depth of a glyph tag: 0.04.
    static let tagDepth: Double = 0.04
    /// The distance of the tags to the left of the outermost sky points: 0.66.
    static let tagReach: Double = 0.66
    /// The step down from one layer's tag to the next: 0.36.
    static let tagStep: Double = 0.36

    /// The inner radius of a dial ring, in pitches: 0.24.
    static let dialInner: Double = 0.24
    /// The outer radius of a dial ring, in pitches: 0.40.
    static let dialOuter: Double = 0.40
    /// The share of its arc a dial sector fills: 0.8.
    static let sectorShare: Double = 0.8
    /// The least depth of the sector of the current value: 0.16.
    static let sectorHigh: Double = 0.16
    /// The depth of the sector of the current value, in pitches, where that is more: 0.10.
    static let sectorHighShare: Double = 0.10
    /// The depth of every other sector: 0.05.
    static let sectorLow: Double = 0.05
    /// The reach of the needle to each side, in pitches: 0.18.
    static let needleReach: Double = 0.18
    /// The half width of the needle, in pitches: 0.025.
    static let needleHalfWidth: Double = 0.025
    /// The depth of the needle, z 0 … 0.08: 0.08.
    static let needleDepth: Double = 0.08
    /// The circumradius of a dial's glyph, in pitches: 0.12.
    static let dialGlyphRadius: Double = 0.12
    /// The depth of a dial's glyph, z 0 … 0.05: 0.05.
    static let dialGlyphDepth: Double = 0.05
    /// The radius of a free layer's lock mark, in pitches: 0.06.
    static let lockRadius: Double = 0.06
    /// The edge of a locked layer's cube, in pitches: 0.10.
    static let lockCube: Double = 0.10
    /// The bevel of a locked layer's cube, in pitches: 0.015.
    static let lockBevel: Double = 0.015

    /// The radius of a mast: 0.035.
    static let mastRadius: Double = 0.035
    /// The start of a mast's axis: z 0.10.
    static let mastFoot: Double = 0.10
    /// The end of a mast's axis in front of the last layer: 0.12.
    static let mastFront: Double = 0.12
    /// The centre of a cap in front of the last layer: 0.28.
    static let capFront: Double = 0.28
    /// The outer radius of a star cap: 0.26.
    static let starOuter: Double = 0.26
    /// The inner radius of a star cap: 0.11.
    static let starInner: Double = 0.11
    /// The depth of a star cap, the edge of a cube cap and the diameter of a ball cap: 0.26.
    static let capDepth: Double = 0.26
    /// The radius of a ball cap: 0.13.
    static let capRadius: Double = 0.13

    /// The height of the tally above the topmost sky points: 0.75.
    static let tallyReach: Double = 0.75
    /// The step from one tally slot to the next: 0.30.
    static let tallyStep: Double = 0.30
    /// The edge of a pip: 0.14.
    static let pipEdge: Double = 0.14
    /// The depth of a used pip and of the diamond: 0.16.
    static let pipHigh: Double = 0.16
    /// The depth of an unused pip: 0.05.
    static let pipLow: Double = 0.05
    /// The circumradius of the diamond of too many strays: 0.12.
    static let diamondRadius: Double = 0.12
    /// The radius of a solved rod and the z of its axis: 0.05.
    static let rodRadius: Double = 0.05
    /// The distance of a rod's axis inside the sky board's edge: 0.05.
    static let rodInset: Double = 0.05
    /// The back of a hoop in front of the last layer: 0.20.
    static let hoopBack: Double = 0.20
    /// The front of a hoop in front of the last layer: 0.28.
    static let hoopFront: Double = 0.28
    /// The inner radius of the round hoop: 0.34.
    static let hoopInner: Double = 0.34
    /// The outer radius of the round hoop and the inner corner reach of the four-cornered one: 0.42.
    static let hoopMiddle: Double = 0.42
    /// The outer corner reach of the four-cornered hoop: 0.52.
    static let hoopOuter: Double = 0.52

    // MARK: Public entry points

    /// The world position of sky point `point` in the plane of layer `layer`: (x − (W − 1) ÷ 2, y − (H − 1) ÷ 2,
    /// 0.28 + 0.16 · layer).
    ///
    /// Range: any point and layer (compiled scenes use those of the level). Cost: O(1). Deterministic.
    public static func position(_ point: MoirePoint, layer: Int, in level: MoireObservatoryLevel) -> Vec3 {
        MoireSceneLayout(level).position(point, layer: layer)
    }

    /// The places of the 2 n dials: layer order, the rotation dial before the offset dial, locked layers included.
    ///
    /// Layer k's column stands at x = (k − (n − 1) ÷ 2) · P, its rotation dial P ÷ 2 and its offset dial 3 P ÷ 2 below
    /// the console's top edge, on z = 0, each of radius 0.40 P. Range: any checked level. Cost: O(layers).
    /// Deterministic.
    public static func dialPlaces(_ level: MoireObservatoryLevel) -> [MoireDialPlace] {
        let layout: MoireSceneLayout = MoireSceneLayout(level)
        var places: [MoireDialPlace] = []
        places.reserveCapacity(2 * layout.layers)
        for layer in 0..<layout.layers {
            for dial in [MoireDial.rotation, MoireDial.offset] {
                places.append(MoireDialPlace(layer: layer, dial: dial, centre: layout.dialCentre(layer, dial),
                                             radius: dialOuter * layout.pitch))
            }
        }
        return places
    }

    /// The scene of `level` at `setting` and quality `tier` (through a fresh `MoireSceneCache`), planned against the
    /// tier's "Wave mathematics" budget.
    ///
    /// Range: `tier` 0 … 3, `setting` a board of the level (checked in that order; nothing is built before the checks
    /// pass). Cost: one readout, one readout hash, one judgement, the parts of each row tried (at most 4) and one
    /// validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: MoireObservatoryLevel, setting: MoireSetting, tier: Int)
        throws(MoireObservatorySceneError) -> MoireSceneSnapshot {
        let cache: MoireSceneCache = MoireSceneCache(level: level)
        return try cache.snapshot(setting, tier: tier)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal tests). As the public overload, which
    /// passes the tier's family budget down the same path.
    ///
    /// Range, cost and determinism: as the public overload.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    static func compile(_ level: MoireObservatoryLevel, setting: MoireSetting, tier: Int, budget: FamilyBudget)
        throws(MoireObservatorySceneError) -> MoireSceneSnapshot {
        let cache: MoireSceneCache = MoireSceneCache(level: level)
        return try cache.snapshot(setting, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounds, which depend on
    /// the level only.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: MoireSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// The tier, then the first failing board check; nothing is read from the sky or built before both pass. Range: any
    /// input. Cost: O(layers). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.setting(reason:)` with `settingReason`'s text.
    static func validate(_ level: MoireObservatoryLevel, setting: MoireSetting,
                         tier: Int) throws(MoireObservatorySceneError) {
        guard tier >= 0, tier < MoireSceneDetail.table.count else { throw .tier(tier) }
        if let reason = settingReason(level, setting: setting) { throw .setting(reason: reason) }
    }

    /// The checks of `MoireObservatoryPuzzle.isBoard` split by reason in its order: "layers" (a list that is not one
    /// value per layer), per layer k "dial <k>" (a rotation or offset outside its dial), per locked layer "locked <k>"
    /// (a value other than the stored one); nil exactly where `isBoard` holds.
    ///
    /// Range: any setting. Cost: O(layers). Deterministic; never traps.
    static func settingReason(_ level: MoireObservatoryLevel, setting: MoireSetting) -> String? {
        let count: Int = level.layerCount
        guard setting.rotations.count == count, setting.offsets.count == count else { return "layers" }
        for layer in 0..<count {
            let rotation: Int = setting.rotations[layer]
            let offset: Int = setting.offsets[layer]
            guard rotation >= 0, rotation < MoireObservatoryLevel.rotationCount, offset >= 0,
                  offset < level.periods[layer] else { return "dial \(layer)" }
        }
        for layer in level.locked {
            guard layer >= 0, layer < count, layer < level.rotations.count, layer < level.offsets.count,
                  setting.rotations[layer] == level.rotations[layer],
                  setting.offsets[layer] == level.offsets[layer] else { return "locked \(layer)" }
        }
        return nil
    }

    // MARK: The bar rule

    /// The bars of a layer: the lit points grouped by v = a·x + b·y for the normal (a, b) of `rotation`, one line per
    /// value that a lit point takes, by ascending v, from its first to its last lit point in the given order.
    ///
    /// Range: `lit` row-major, as the readout lists it; at most 72 points and 17 lines under the rules; [] for no point
    /// or a rotation outside 0 … 7. Integers only. Cost: O(points · log points). Deterministic.
    static func lines(_ lit: [MoirePoint], rotation: Int) -> [MoireGratingLine] {
        guard MoireObservatorySky.normals.indices.contains(rotation) else { return [] }
        let normal: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
        var placed: [(value: Int, order: Int)] = []
        placed.reserveCapacity(lit.count)
        for (order, point) in lit.enumerated() {
            placed.append((value: normal.a * point.x + normal.b * point.y, order: order))
        }
        placed.sort { (lhs, rhs) -> Bool in
            lhs.value != rhs.value ? lhs.value < rhs.value : lhs.order < rhs.order
        }
        var result: [MoireGratingLine] = []
        var start: Int = 0
        while start < placed.count {
            var end: Int = start
            while end + 1 < placed.count, placed[end + 1].value == placed[start].value { end += 1 }
            result.append(MoireGratingLine(first: lit[placed[start].order], last: lit[placed[end].order],
                                           count: end - start + 1))
            start = end + 1
        }
        return result
    }

    /// The unit direction of the lines of `rotation`: (−b, a) ÷ √(a² + b²) for its normal (a, b). The one expression
    /// behind the bars of a grating and the needle of its dial.
    ///
    /// Range: `rotation` 0 … 7 (validated settings only). Cost: O(1). Deterministic (IEEE 754 square root).
    static func lineDirection(rotation: Int) -> Vec2 {
        let normal: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
        let length: Double = Double(normal.a * normal.a + normal.b * normal.b).squareRoot()
        return Vec2(Double(-normal.b) / length, Double(normal.a) / length)
    }

    // MARK: Shared shapes

    /// `outline` extruded `depth` along z, capped, its middle moved to `centre`: every upright prism of the scene.
    ///
    /// Range: a simple outline of at least 3 points; `depth` finite and > 0. Cost: O(outline). Deterministic.
    /// - Throws: `MeshError` from `Mesh.extrusion`.
    static func prism(_ outline: [Vec2], depth: Double, centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.extrusion(outline: outline, depth: depth, caps: true).translated(by: centre)
    }

    /// The rectangular prism about `centre` along the unit `direction` of the XY plane: 2 · `half` long, 2 ·
    /// `halfWidth` wide, `depth` deep; 24 vertices, 12 triangles.
    ///
    /// Range: positive sizes. Cost: O(1). Deterministic. - Throws: `MeshError` from `Mesh.extrusion`.
    static func strip(centre: Vec3, direction: Vec2, half: Double, halfWidth: Double,
                      depth: Double) throws(MeshError) -> Mesh {
        let along: Vec2 = Vec2(direction.x * half, direction.y * half)
        let across: Vec2 = Vec2(-direction.y * halfWidth, direction.x * halfWidth)
        let outline: [Vec2] = [Vec2(-along.x - across.x, -along.y - across.y),
                               Vec2(along.x - across.x, along.y - across.y),
                               Vec2(along.x + across.x, along.y + across.y),
                               Vec2(-along.x + across.x, -along.y + across.y)]
        return try prism(outline, depth: depth, centre: centre)
    }

    /// The box about (x, y) of `width` × `height`, from z `back` to `front`; 24 vertices, 12 triangles.
    ///
    /// Range: positive sizes, `back` < `front`. Cost: O(1). Deterministic. - Throws: `MeshError` from `Mesh.extrusion`.
    static func box(x: Double, y: Double, width: Double, height: Double, back: Double,
                    front: Double) throws(MeshError) -> Mesh {
        try strip(centre: Vec3(x, y, (back + front) / 2), direction: Vec2(1, 0), half: width / 2,
                  halfWidth: height / 2, depth: front - back)
    }

    /// The glyph of `shape` (0 circle, 1 triangle, 2 square, any other a diamond) as a prism about `centre`.
    ///
    /// Range: `radius` and `depth` finite and > 0. Cost: at most 72 vertices. Deterministic.
    /// - Throws: `MeshError` from `MeshOutline.glyphShape` or `Mesh.extrusion`.
    static func glyph(_ shape: Int, radius: Double, depth: Double, centre: Vec3) throws(MeshError) -> Mesh {
        try prism(try MeshOutline.glyphShape(shape, circumradius: radius), depth: depth, centre: centre)
    }

    /// An upright band around (`centre`.x, `centre`.y): radii `inner` … `outer`, z `back` … `front`, `segments` sides
    /// (4 gives a frame that stands on a corner). `centre`.z is not used.
    ///
    /// Range: 0 < `inner` < `outer`, `back` < `front`. Cost: O(segments). Deterministic.
    /// - Throws: `MeshError` from `Mesh.band` or `Mesh.aligned`.
    static func ring(around centre: Vec3, inner: Double, outer: Double, back: Double, front: Double,
                     segments: Int) throws(MeshError) -> Mesh {
        let band: Mesh = try Mesh.band(inner: inner, outer: outer, bottom: back, top: front, segments: segments)
        return try band.aligned(along: Vec3(0, 0, 1), at: Vec3(centre.x, centre.y, 0))
    }

    /// A flat mesh stood upright at `origin`: x → (1, 0, 0), y → (0, 0, 1), z → (0, −1, 0), so its top faces the
    /// player and its north points up.
    ///
    /// Range: any mesh, finite `origin`. Cost: O(vertices). Deterministic. - Throws: `MeshError` from `Mesh.framed`.
    static func upright(_ mesh: Mesh, at origin: Vec3) throws(MeshError) -> Mesh {
        try mesh.framed(origin: origin, x: Vec3(1, 0, 0), y: Vec3(0, 0, 1), z: Vec3(0, -1, 0))
    }

    /// The four capsules around the rectangle ±`halfX` × ±`halfY` at height `z`: the lower and the upper one corner to
    /// corner, then the left and the right one 0.01 shorter at each end, so that no two share a position (ruling R2).
    ///
    /// Range: half sides above 0.01, `radius` > 0. Cost: four capsules. Deterministic.
    /// - Throws: `MeshError` from `Mesh.capsule`.
    static func rectangleRods(halfX: Double, halfY: Double, z: Double, radius: Double,
                              detail: MoireSceneDetail) throws(MeshError) -> [Mesh] {
        let short: Double = halfY - cornerInset
        let axes: [(from: Vec3, to: Vec3)] = [
            (from: Vec3(-halfX, -halfY, z), to: Vec3(halfX, -halfY, z)),
            (from: Vec3(-halfX, halfY, z), to: Vec3(halfX, halfY, z)),
            (from: Vec3(-halfX, -short, z), to: Vec3(-halfX, short, z)),
            (from: Vec3(halfX, -short, z), to: Vec3(halfX, short, z)),
        ]
        var rods: [Mesh] = []
        for axis in axes {
            rods.append(try Mesh.capsule(from: axis.from, to: axis.to, radius: radius,
                                         segments: detail.capsuleSegments))
        }
        return rods
    }

    /// A dial ring of `count` sectors at `centre`, the sector of `value` max(0.16, 0.10 P) deep and the others 0.05;
    /// sector 0 points up and the sectors run clockwise as the player sees them.
    ///
    /// Range: `count` ≥ 1, `pitch` > 0; a `value` outside 0 ..< `count` raises none. Cost: one sector ring.
    /// Deterministic. - Throws: `MeshError` from `Mesh.sectorRing` or `Mesh.framed`.
    static func dialRing(count: Int, value: Int, pitch: Double, centre: Vec3,
                         detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        let high: Double = max(sectorHigh, sectorHighShare * pitch)
        var heights: [Double] = []
        heights.reserveCapacity(count)
        for sector in 0..<count { heights.append(sector == value ? high : sectorLow) }
        let flat: Mesh = try Mesh.sectorRing(around: Vec3(0, 0, 0), inner: dialInner * pitch, outer: dialOuter * pitch,
                                             heights: heights, share: sectorShare, firstSpoke: 0,
                                             steps: detail.arcSteps)
        return try upright(flat, at: centre)
    }

    /// The lock mark that stands on z = 0 at (`centre`.x, `centre`.y): a ball of radius 0.06 P when the layer is free,
    /// a cube of edge 0.10 P with bevel 0.015 P when it is `locked`. `centre`.z is not used.
    ///
    /// Range: `pitch` > 0. Cost: one sphere or cube. Deterministic. - Throws: `MeshError` from `Mesh.dialMark`.
    static func lockMark(at centre: Vec3, locked: Bool, pitch: Double,
                         detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        let radius: Double = lockRadius * pitch
        let edge: Double = lockCube * pitch
        return try Mesh.dialMark(at: Vec3(centre.x, centre.y, locked ? edge / 2 : radius), adjustable: !locked,
                                 radius: radius, cubeSize: edge, cubeBevel: lockBevel * pitch,
                                 sphereSegments: detail.sphereSegments, bevelSegments: detail.bevelSegments)
    }

    /// The cap of a star of `kind` about `centre`: a five-pointed star on a target, a plain cube on a forbidden point,
    /// a ball on any other point. Three shapes, never colour alone.
    ///
    /// Range: finite `centre`. Cost: one shape. Deterministic.
    /// - Throws: `MeshError` from the star outline, `Mesh.extrusion`, `Mesh.bevelledBox` or `Mesh.sphere`.
    static func capMesh(_ kind: MoireStarKind, centre: Vec3, detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        switch kind {
        case .target:
            let outline: [Vec2] = try MeshOutline.star(points: 5, outer: starOuter, inner: starInner)
            return try prism(outline, depth: capDepth, centre: centre)
        case .forbidden:
            let size: Vec3 = Vec3(capDepth, capDepth, capDepth)
            return try Mesh.bevelledBox(size: size, radius: 0, segments: 1).translated(by: centre)
        case .stray:
            return try Mesh.sphere(centre: centre, radius: capRadius, segments: detail.sphereSegments)
        }
    }

    // MARK: Part builders

    /// The board part: the sky board (W + 1) × (H + 1) at z −0.10 … 0, the console board n·P × 2 P below it and the
    /// foot max(W + 1, n·P) wide at z −0.60 … 1.00, merged.
    ///
    /// Range: a layout of a checked level. Cost: 72 vertices. Deterministic. - Throws: `MeshError` from a builder.
    static func boardMesh(_ layout: MoireSceneLayout) throws(MeshError) -> Mesh {
        let size: GridPoint = GridPoint(x: layout.width, y: layout.height, z: 1)
        let flat: Mesh = try LatticeLayout.bed(size: size, margin: boardMargin, thickness: boardDepth)
        let sky: Mesh = try upright(flat, at: Vec3(0, 0, -boardDepth))
        let consoleWidth: Double = Double(layout.layers) * layout.pitch
        let consoleHeight: Double = 2 * layout.pitch
        let console: Mesh = try box(x: 0, y: layout.consoleTop - layout.pitch, width: consoleWidth,
                                    height: consoleHeight, back: -boardDepth, front: 0)
        let foot: Mesh = try box(x: 0, y: layout.consoleTop - consoleHeight - footHeight / 2,
                                 width: max(Double(layout.width + 1), consoleWidth), height: footHeight,
                                 back: footBack, front: footFront)
        return try Mesh.merged([sky, console, foot])
    }

    /// The frame part: four corner posts 0.42 outside the outermost sky points, then four rails per layer in its plane,
    /// merged.
    ///
    /// Range: a layout of a checked level. Cost: 4 + 4 n capsules. Deterministic. - Throws: `MeshError` from a builder.
    static func frameMesh(_ layout: MoireSceneLayout, detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        let halfX: Double = layout.outermostX + frameReach
        let halfY: Double = layout.outermostY + frameReach
        var meshes: [Mesh] = []
        for y in [-halfY, halfY] {
            for x in [-halfX, halfX] {
                meshes.append(try Mesh.capsule(from: Vec3(x, y, 0), to: Vec3(x, y, layout.front + postFront),
                                               radius: postRadius, segments: detail.capsuleSegments))
            }
        }
        for layer in 0..<layout.layers {
            meshes.append(contentsOf: try rectangleRods(halfX: halfX, halfY: halfY, z: layout.plane(layer),
                                                        radius: railRadius, detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    /// The marks part: a round ring 0.30 … 0.38 per target, then a four-cornered frame 0.30 … 0.40 per forbidden point,
    /// z 0 … 0.05, merged.
    ///
    /// Range: at least one point in the two lists together. Cost: one band per point. Deterministic.
    /// - Throws: `MeshError` from a builder.
    static func marksMesh(_ layout: MoireSceneLayout, targets: [MoirePoint], forbidden: [MoirePoint],
                          detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for point in targets {
            meshes.append(try ring(around: layout.position(point, layer: 0), inner: markInner, outer: ringOuter,
                                   back: 0, front: markTop, segments: detail.ringSegments))
        }
        for point in forbidden {
            meshes.append(try ring(around: layout.position(point, layer: 0), inner: markInner, outer: squareOuter,
                                   back: 0, front: markTop, segments: squareSegments))
        }
        return try Mesh.merged(meshes)
    }

    /// The field part: per sky point, row by row from y = 0, a square post of 0.16 that is 0.03 + 0.03 c high for its
    /// count c, merged.
    ///
    /// Range: `counts[y][x]` ≥ 0, one row per y and one value per x of the sky. Cost: 24 vertices per point.
    /// Deterministic. - Throws: `MeshError` from a builder.
    static func fieldMesh(_ layout: MoireSceneLayout, counts: [[Int]]) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        meshes.reserveCapacity(layout.width * layout.height)
        for (y, row) in counts.enumerated() {
            for (x, count) in row.enumerated() {
                let place: Vec3 = layout.position(MoirePoint(x: x, y: y), layer: 0)
                meshes.append(try box(x: place.x, y: place.y, width: fieldEdge, height: fieldEdge, back: 0,
                                      front: fieldStep + fieldStep * Double(count)))
            }
        }
        return try Mesh.merged(meshes)
    }

    /// The grating of layer `layer`: its bars in the order of `lines`, a ball on every point of `lit` and the layer's
    /// glyph tag at the left, merged. A layer that lights nothing keeps its tag alone.
    ///
    /// A bar runs along `lineDirection(rotation:)` from 0.35 before its first to 0.35 past its last lit point, so a
    /// line of one point gives a bar of length 0.70. Range: `lines` as `lines(_:rotation:)` of `lit`; `rotation` 0 … 7.
    /// Cost: one bar per line, one ball per point. Deterministic. - Throws: `MeshError` from a builder.
    static func gratingMesh(_ layout: MoireSceneLayout, layer: Int, rotation: Int, lines: [MoireGratingLine],
                            lit: [MoirePoint], detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        let direction: Vec2 = lineDirection(rotation: rotation)
        var meshes: [Mesh] = []
        meshes.reserveCapacity(lines.count + 2)
        for line in lines {
            let first: Vec3 = layout.position(line.first, layer: layer)
            let last: Vec3 = layout.position(line.last, layer: layer)
            let middle: Vec3 = Vec3((first.x + last.x) / 2, (first.y + last.y) / 2, layout.plane(layer))
            meshes.append(try strip(centre: middle, direction: direction, half: (last - first).length / 2 + barReach,
                                    halfWidth: barWidth / 2, depth: barDepth))
        }
        if !lit.isEmpty {
            var centres: [Vec3] = []
            centres.reserveCapacity(lit.count)
            for point in lit { centres.append(layout.position(point, layer: layer)) }
            let ball: BeadShape = .sphere(radius: ballRadius, segments: detail.beadSegments)
            meshes.append(try Mesh.beads(at: centres, shapes: Array(repeating: ball, count: centres.count)))
        }
        let tag: Vec3 = Vec3(-layout.outermostX - tagReach, layout.outermostY - tagStep * Double(layer),
                             layout.plane(layer))
        meshes.append(try glyph(layer, radius: tagRadius, depth: tagDepth, centre: tag))
        return try Mesh.merged(meshes)
    }

    /// The console column of layer `layer`: the rotation ring of 8 sectors, the needle along
    /// `lineDirection(rotation:)`, the offset ring of `period` sectors, the layer's glyph in it and the lock mark
    /// between the two dials, merged.
    ///
    /// Range: `rotation` 0 … 7, `offset` 0 ..< `period`, `period` ≥ 1. Cost: two sector rings and three shapes.
    /// Deterministic. - Throws: `MeshError` from a builder.
    static func dialMesh(_ layout: MoireSceneLayout, layer: Int, rotation: Int, offset: Int, period: Int,
                         locked: Bool, detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        let pitch: Double = layout.pitch
        let upper: Vec3 = layout.dialCentre(layer, .rotation)
        let lower: Vec3 = layout.dialCentre(layer, .offset)
        let turns: Mesh = try dialRing(count: MoireObservatoryLevel.rotationCount, value: rotation, pitch: pitch,
                                       centre: upper, detail: detail)
        let needle: Mesh = try strip(centre: Vec3(upper.x, upper.y, needleDepth / 2),
                                     direction: lineDirection(rotation: rotation), half: needleReach * pitch,
                                     halfWidth: needleHalfWidth * pitch, depth: needleDepth)
        let steps: Mesh = try dialRing(count: period, value: offset, pitch: pitch, centre: lower, detail: detail)
        let badge: Mesh = try glyph(layer, radius: dialGlyphRadius * pitch, depth: dialGlyphDepth,
                                    centre: Vec3(lower.x, lower.y, dialGlyphDepth / 2))
        let mark: Mesh = try lockMark(at: Vec3(upper.x, layout.consoleTop - pitch, 0), locked: locked, pitch: pitch,
                                      detail: detail)
        return try Mesh.merged([turns, needle, steps, badge, mark])
    }

    /// The stars part: per star, in order, its mast through all layers and then its cap, merged.
    ///
    /// Range: at least one star. Cost: one capsule and one cap per star. Deterministic.
    /// - Throws: `MeshError` from a builder, or from `Mesh.merged` for no star.
    static func starsMesh(_ layout: MoireSceneLayout, stars: [MoireStar],
                          detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        meshes.reserveCapacity(2 * stars.count)
        for star in stars {
            let place: Vec3 = layout.position(star.point, layer: 0)
            meshes.append(try Mesh.capsule(from: Vec3(place.x, place.y, mastFoot),
                                           to: Vec3(place.x, place.y, layout.front + mastFront), radius: mastRadius,
                                           segments: detail.capsuleSegments))
            meshes.append(try capMesh(star.kind, centre: Vec3(place.x, place.y, layout.front + capFront),
                                      detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    /// The tally part above the sky: `allowance` pips, the first `strays` of them high, then the diamond in the slot
    /// after the last pip when `strays` exceeds `allowance`, merged.
    ///
    /// Range: both counts ≥ 0, at least one of them above 0. Cost: one box per pip. Deterministic.
    /// - Throws: `MeshError` from a builder, or from `Mesh.merged` when both counts are 0.
    static func tallyMesh(_ layout: MoireSceneLayout, strays: Int, allowance: Int) throws(MeshError) -> Mesh {
        let y: Double = layout.outermostY + tallyReach
        let half: Double = Double(allowance) / 2
        var meshes: [Mesh] = []
        for slot in 0..<allowance {
            meshes.append(try box(x: (Double(slot) - half) * tallyStep, y: y, width: pipEdge, height: pipEdge, back: 0,
                                  front: slot < strays ? pipHigh : pipLow))
        }
        if strays > allowance {
            let place: Vec3 = Vec3((Double(allowance) - half) * tallyStep, y, pipHigh / 2)
            meshes.append(try glyph(3, radius: diamondRadius, depth: pipHigh, centre: place))
        }
        return try Mesh.merged(meshes)
    }

    /// The verdict part of the judgement `physical`: four rods around the sky board when solved, a round hoop before
    /// the missing target, a four-cornered hoop before the forbidden star.
    ///
    /// Range: solved, missing or forbidden; the caller builds no part for the others, which are refused here. Cost: at
    /// most four capsules. Deterministic. - Throws: `MeshError` from a builder; `.invalidInput` for `strays` and
    /// `impossible`.
    static func verdictMesh(_ layout: MoireSceneLayout, physical: MoireJudgement,
                            detail: MoireSceneDetail) throws(MeshError) -> Mesh {
        let back: Double = layout.front + hoopBack
        let front: Double = layout.front + hoopFront
        switch physical {
        case .solved:
            let halfX: Double = Double(layout.width + 1) / 2 - rodInset
            let halfY: Double = Double(layout.height + 1) / 2 - rodInset
            return try Mesh.merged(try rectangleRods(halfX: halfX, halfY: halfY, z: rodRadius, radius: rodRadius,
                                                     detail: detail))
        case .missing(let point):
            return try ring(around: layout.position(point, layer: 0), inner: hoopInner, outer: hoopMiddle, back: back,
                            front: front, segments: detail.ringSegments)
        case .forbidden(let point):
            return try ring(around: layout.position(point, layer: 0), inner: hoopMiddle, outer: hoopOuter, back: back,
                            front: front, segments: squareSegments)
        case .strays, .impossible:
            throw .invalidInput("no verdict shape for " + physical.canonicalText)
        }
    }

    // MARK: Parts

    /// The colour role of `kind` (one per kind). Range: every kind. Cost: O(1). Deterministic.
    static func role(_ kind: MoirePartKind) -> MoireColorRole {
        switch kind {
        case .board: return .board
        case .frame: return .frame
        case .marks: return .marks
        case .field: return .field
        case .grating: return .grating
        case .dial: return .dial
        case .stars: return .stars
        case .tally: return .tally
        case .verdict: return .verdict
        }
    }

    /// `SceneMeshBuild.closed` named "<kind> <index>": the build and its closed validation. Range: any kind and index.
    /// Cost: the build and one validation. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a builder error or an open or invalid mesh.
    static func closedMesh(_ kind: MoirePartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(MoireObservatorySceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: MoireObservatorySceneError.self, make)
    }

    // MARK: Records

    /// The facts of a validated setting from one `MoireObservatorySky.readout`: lit points, bars, field counts, stars
    /// with their class, strays, the physical judgement, the two closing texts and the records of every part.
    ///
    /// `readoutHash` and `judge` evaluate the sky again, for the closing texts only. Range: a board of the level. Cost:
    /// O(points · layers). Deterministic.
    static func facts(_ level: MoireObservatoryLevel, setting: MoireSetting) -> MoireSceneFacts {
        let readout: MoireReadout = MoireObservatorySky.readout(level, setting)
        var gratings: [[MoireGratingLine]] = []
        gratings.reserveCapacity(readout.lit.count)
        for (layer, lit) in readout.lit.enumerated() {
            gratings.append(lines(lit, rotation: setting.rotations[layer]))
        }
        let targets: [MoirePoint] = level.targets
        let forbidden: [MoirePoint] = level.forbidden
        var stars: [MoireStar] = []
        stars.reserveCapacity(readout.stars.count)
        for point in readout.stars {
            var kind: MoireStarKind = .stray
            if targets.contains(point) {
                kind = .target
            } else if forbidden.contains(point) {
                kind = .forbidden
            }
            stars.append(MoireStar(point: point, kind: kind))
        }
        var verdict: String?
        switch readout.judgement {
        case .solved, .missing, .forbidden: verdict = readout.judgement.canonicalText
        case .strays, .impossible: verdict = nil
        }
        let counts: [[Int]] = fieldCounts(readout.lit, width: level.width, height: level.height)
        var records: [MoirePartRecord] = [
            MoirePartRecord(kind: .board, index: 0,
                            text: CurriculumText.joined([level.width, level.height, level.layerCount])),
            MoirePartRecord(kind: .frame, index: 0, text: String(level.layerCount)),
            MoirePartRecord(kind: .marks, index: 0, text: pointsText(targets) + "|" + pointsText(forbidden)),
            MoirePartRecord(kind: .field, index: 0, text: fieldText(counts)),
        ]
        for layer in 0..<level.layerCount {
            let dials: [Int] = [level.periods[layer], setting.rotations[layer], setting.offsets[layer]]
            records.append(MoirePartRecord(kind: .grating, index: layer,
                                           text: CurriculumText.joined(dials) + "|" + linesText(gratings[layer])))
        }
        for layer in 0..<level.layerCount {
            let lock: String = level.locked.contains(layer) ? "*" : ""
            let turn: String = "\(setting.rotations[layer])/\(MoireObservatoryLevel.rotationCount)"
            let step: String = "\(setting.offsets[layer])/\(level.periods[layer])"
            records.append(MoirePartRecord(kind: .dial, index: layer, text: turn + "," + step + lock))
        }
        if !stars.isEmpty { records.append(MoirePartRecord(kind: .stars, index: 0, text: starsText(stars))) }
        let strays: Int = readout.strays.count
        if level.allowance > 0 || strays > 0 {
            records.append(MoirePartRecord(kind: .tally, index: 0, text: "\(strays)/\(level.allowance)"))
        }
        if let verdict { records.append(MoirePartRecord(kind: .verdict, index: 0, text: verdict)) }
        return MoireSceneFacts(lit: readout.lit, gratings: gratings, counts: counts, stars: stars, strays: strays,
                               physical: readout.judgement, verdict: verdict,
                               readout: MoireObservatorySky.readoutHash(level, setting),
                               judgement: MoireObservatorySky.judge(level, setting).canonicalText, records: records)
    }

    /// The number of lists of `lit` that hold each sky point: `height` rows of `width` counts, from y = 0.
    ///
    /// Range: points inside the sky (another point is not counted), none twice in one list. Cost: O(points · layers).
    /// Deterministic.
    static func fieldCounts(_ lit: [[MoirePoint]], width: Int, height: Int) -> [[Int]] {
        var counts: [[Int]] = Array(repeating: Array(repeating: 0, count: width), count: height)
        for points in lit {
            for point in points where point.x >= 0 && point.x < width && point.y >= 0 && point.y < height {
                counts[point.y][point.x] += 1
            }
        }
        return counts
    }

    /// The points' texts joined by ",", or "-" for none. Range: any list. Cost: O(points). Deterministic.
    static func pointsText(_ points: [MoirePoint]) -> String {
        guard !points.isEmpty else { return "-" }
        var texts: [String] = []
        for point in points { texts.append(point.text) }
        return texts.joined(separator: ",")
    }

    /// The field's records: one digit per point, rows from y = 0 joined by "/". Range: counts 0 … 4. Cost: O(points).
    /// Deterministic.
    static func fieldText(_ counts: [[Int]]) -> String {
        var rows: [String] = []
        for row in counts {
            var text: String = ""
            for count in row { text += String(count) }
            rows.append(text)
        }
        return rows.joined(separator: "/")
    }

    /// The bars' records: "<first>><last>#<lit points>" joined by ",", or "-" for none. Range: any list. Cost:
    /// O(lines). Deterministic.
    static func linesText(_ lines: [MoireGratingLine]) -> String {
        guard !lines.isEmpty else { return "-" }
        var texts: [String] = []
        for line in lines { texts.append(line.first.text + ">" + line.last.text + "#\(line.count)") }
        return texts.joined(separator: ",")
    }

    /// The stars' records: the point and its class letter "t", "f" or "s", joined by ",". Range: any list. Cost:
    /// O(stars). Deterministic.
    static func starsText(_ stars: [MoireStar]) -> String {
        var texts: [String] = []
        for star in stars { texts.append(star.point.text + star.kind.rawValue) }
        return texts.joined(separator: ",")
    }
}

/// The one layout of a scene in world units, from the sky's size and the number of layers alone.
///
/// Range: sides 2 … 12 and 2 … 4 layers for a checked level. Cost: O(1) per member. Deterministic.
struct MoireSceneLayout: Sendable, Equatable {
    /// The sky's width W in points.
    let width: Int
    /// The sky's height H in points.
    let height: Int
    /// The number of layers n.
    let layers: Int

    /// The layout of a sky of `width` × `height` points under `layers` layers, unchecked. Cost: O(1). Deterministic.
    init(width: Int, height: Int, layers: Int) {
        self.width = width
        self.height = height
        self.layers = layers
    }

    /// The layout of `level`. Range: any checked level. Cost: O(1). Deterministic.
    init(_ level: MoireObservatoryLevel) {
        self.init(width: level.width, height: level.height, layers: level.layerCount)
    }

    /// The x of the rightmost sky points: (W − 1) ÷ 2. Cost: O(1). Deterministic.
    var outermostX: Double { Double(width - 1) / 2 }
    /// The y of the topmost sky points: (H − 1) ÷ 2. Cost: O(1). Deterministic.
    var outermostY: Double { Double(height - 1) / 2 }
    /// The z of the last layer. Cost: O(1). Deterministic.
    var front: Double { plane(layers - 1) }

    /// The column pitch P of the console: c · (max(W, H) + 1) + 0.4 with c = 0.30 for 2 and 3 layers and 0.42 for 4.
    ///
    /// Range: 1.30 … 5.86 for a checked level. Cost: O(1). Deterministic.
    var pitch: Double {
        let factor: Double = layers < 4 ? MoireObservatorySceneCompiler.pitchFactor
            : MoireObservatorySceneCompiler.widePitchFactor
        return factor * Double(max(width, height) + 1) + MoireObservatorySceneCompiler.pitchBase
    }

    /// The y of the console's top edge: −(H + 1) ÷ 2 − 0.10. Cost: O(1). Deterministic.
    var consoleTop: Double { -Double(height + 1) / 2 - MoireObservatorySceneCompiler.consoleGap }

    /// The z of layer `layer`: 0.28 + 0.16 · layer. Range: any layer. Cost: O(1). Deterministic.
    func plane(_ layer: Int) -> Double {
        MoireObservatorySceneCompiler.planeBase + MoireObservatorySceneCompiler.planeStep * Double(layer)
    }

    /// The world position of `point` in the plane of layer `layer`. Range: any point and layer. Cost: O(1).
    /// Deterministic.
    func position(_ point: MoirePoint, layer: Int) -> Vec3 {
        Vec3(Double(point.x) - outermostX, Double(point.y) - outermostY, plane(layer))
    }

    /// The centre of dial `dial` of layer `layer` on the console's face, z = 0: x = (k − (n − 1) ÷ 2) · P, the
    /// rotation dial P ÷ 2 and the offset dial 3 P ÷ 2 below the console's top edge. Range: any layer. Cost: O(1).
    /// Deterministic.
    func dialCentre(_ layer: Int, _ dial: MoireDial) -> Vec3 {
        let column: Double = Double(layer) - Double(layers - 1) / 2
        let down: Double = dial == .rotation ? pitch / 2 : 3 * pitch / 2
        return Vec3(column * pitch, consoleTop - down, 0)
    }
}

/// The class of a star; the raw value is its letter in the stars' records.
///
/// Range: three classes. Cost: O(1). Deterministic.
enum MoireStarKind: String, Sendable, Equatable {
    /// The star stands on a target.
    case target = "t"
    /// The star stands on a forbidden point.
    case forbidden = "f"
    /// The star stands on any other point.
    case stray = "s"
}

/// One star as the stars part draws it. Range: a star of the readout. Cost: O(1). Deterministic.
struct MoireStar: Sendable, Equatable {
    /// The sky point every layer lights.
    let point: MoirePoint
    /// What the level says about the point.
    let kind: MoireStarKind
}

/// One part's kind, index and records text, before its mesh. Range: as `MoireScenePart`. Cost: O(1). Deterministic.
struct MoirePartRecord: Sendable, Equatable {
    /// The part kind.
    let kind: MoirePartKind
    /// The layer for grating and dial parts, 0 otherwise.
    let index: Int
    /// The part's records text.
    let text: String
}

/// The facts of one validated setting, read from one readout per snapshot; every detail row draws the same ones.
///
/// Range: those of a checked level. Cost: O(points · layers) to hold. Deterministic.
struct MoireSceneFacts: Sendable, Equatable {
    /// The lit points of every layer, row-major.
    let lit: [[MoirePoint]]
    /// The bars of every layer.
    let gratings: [[MoireGratingLine]]
    /// The number of layers that light each point, rows from y = 0.
    let counts: [[Int]]
    /// The stars with their class, row-major.
    let stars: [MoireStar]
    /// The number of stars that are not targets.
    let strays: Int
    /// The physical judgement of the readout.
    let physical: MoireJudgement
    /// The verdict part's text; nil for too many strays.
    let verdict: String?
    /// `MoireObservatorySky.readoutHash`.
    let readout: String
    /// `MoireObservatorySky.judge(…).canonicalText`.
    let judgement: String
    /// The parts of the scene in scene order with their records.
    let records: [MoirePartRecord]
}

#if DEBUG || VISUALCORE_AUTOMATION
// MARK: Probe seams (debug and automation builds only)

extension MoireObservatorySceneCompiler {
    /// The 18 pieces of the probe on detail row `row`, in its order: bead-ball, ball, lock-cube, capsule, ring, square,
    /// dial-8, dial-6, dial-5, dial-4, dial-3, dial-2, box, star, glyph-0 … glyph-3; from the compiler's own builders,
    /// each validated closed.
    ///
    /// Range: `row` 0 … 3. Cost: 18 builds. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part: <name>, reason:)` from a builder.
    static func pieceMeshes(row: Int) throws(MoireObservatorySceneError) -> [(name: String, mesh: Mesh)] {
        guard row >= 0, row < MoireSceneDetail.table.count else { throw .tier(row) }
        let detail: MoireSceneDetail = MoireSceneDetail.table[row]
        let origin: Vec3 = Vec3(0, 0, 0)
        let pitch: Double = 2
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(MoireObservatorySceneError) {
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: MoireObservatorySceneError.self, make)
            pieces.append((name: name, mesh: mesh))
        }
        try add("bead-ball") { () throws(MeshError) -> Mesh in
            try Mesh.beads(at: [origin], shapes: [.sphere(radius: ballRadius, segments: detail.beadSegments)])
        }
        try add("ball") { () throws(MeshError) -> Mesh in try capMesh(.stray, centre: origin, detail: detail) }
        try add("lock-cube") { () throws(MeshError) -> Mesh in
            try lockMark(at: origin, locked: true, pitch: pitch, detail: detail)
        }
        try add("capsule") { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: origin, to: Vec3(0, 0, 1), radius: mastRadius, segments: detail.capsuleSegments)
        }
        try add("ring") { () throws(MeshError) -> Mesh in
            try ring(around: origin, inner: markInner, outer: ringOuter, back: 0, front: markTop,
                     segments: detail.ringSegments)
        }
        try add("square") { () throws(MeshError) -> Mesh in
            try ring(around: origin, inner: markInner, outer: squareOuter, back: 0, front: markTop,
                     segments: squareSegments)
        }
        for count in [8, 6, 5, 4, 3, 2] {
            try add("dial-\(count)") { () throws(MeshError) -> Mesh in
                try dialRing(count: count, value: 0, pitch: pitch, centre: origin, detail: detail)
            }
        }
        try add("box") { () throws(MeshError) -> Mesh in
            try box(x: 0, y: 0, width: fieldEdge, height: fieldEdge, back: 0, front: fieldStep)
        }
        try add("star") { () throws(MeshError) -> Mesh in try capMesh(.target, centre: origin, detail: detail) }
        for shape in 0..<4 {
            try add("glyph-\(shape)") { () throws(MeshError) -> Mesh in
                try glyph(shape, radius: tagRadius, depth: tagDepth, centre: origin)
            }
        }
        return pieces
    }

    /// The 15 synthetic parts that attain the rules bound on detail row `row` on a 12 × 12 sky with four layers,
    /// whether or not one level can reach all of them; from the compiler's own part builders, each validated closed.
    /// Records "bound".
    ///
    /// 8 round and 8 four-cornered marks; 144 posts; per grating 17 bars and 72 balls (rotation 1, even rows lit); per
    /// dial 8 + 6 sectors, the last layer free and the others locked; 72 masts, all with a ball cap where a ball
    /// has more vertices than a star, else 8 stars and 64 balls; 8 pips and the diamond; the four rods.
    /// Range: `row` 0 … 3. Cost: 15 parts, at most 38,257 vertices. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part:reason:)` from a builder.
    static func rulesBoundParts(row: Int) throws(MoireObservatorySceneError) -> [MoireScenePart] {
        guard row >= 0, row < MoireSceneDetail.table.count else { throw .tier(row) }
        let detail: MoireSceneDetail = MoireSceneDetail.table[row]
        let side: Int = MoireObservatoryLevel.maxSide
        let layers: Int = MoireObservatoryLevel.maxLayers
        let layout: MoireSceneLayout = MoireSceneLayout(width: side, height: side, layers: layers)
        let rotation: Int = 1
        var lit: [MoirePoint] = []
        for y in stride(from: 0, to: side, by: 2) {
            for x in 0..<side { lit.append(MoirePoint(x: x, y: y)) }
        }
        let bars: [MoireGratingLine] = lines(lit, rotation: rotation)
        let counts: [[Int]] = fieldCounts(Array(repeating: lit, count: layers), width: side, height: side)
        var targets: [MoirePoint] = []
        var forbidden: [MoirePoint] = []
        for x in 0..<MoireObservatoryLevel.maxTargets { targets.append(MoirePoint(x: x, y: 0)) }
        for x in 0..<MoireObservatoryLevel.maxForbidden { forbidden.append(MoirePoint(x: x, y: 1)) }
        var parts: [MoireScenePart] = []
        func add(_ kind: MoirePartKind, _ index: Int,
                 _ make: () throws(MeshError) -> Mesh) throws(MoireObservatorySceneError) {
            let mesh: Mesh = try closedMesh(kind, index: index, make)
            parts.append(MoireScenePart(kind: kind, index: index, mesh: mesh, records: "bound", role: role(kind)))
        }
        try add(.board, 0) { () throws(MeshError) -> Mesh in try boardMesh(layout) }
        try add(.frame, 0) { () throws(MeshError) -> Mesh in try frameMesh(layout, detail: detail) }
        try add(.marks, 0) { () throws(MeshError) -> Mesh in
            try marksMesh(layout, targets: targets, forbidden: forbidden, detail: detail)
        }
        try add(.field, 0) { () throws(MeshError) -> Mesh in try fieldMesh(layout, counts: counts) }
        for layer in 0..<layers {
            try add(.grating, layer) { () throws(MeshError) -> Mesh in
                try gratingMesh(layout, layer: layer, rotation: rotation, lines: bars, lit: lit, detail: detail)
            }
        }
        for layer in 0..<layers {
            try add(.dial, layer) { () throws(MeshError) -> Mesh in
                try dialMesh(layout, layer: layer, rotation: rotation, offset: 0,
                             period: MoireObservatoryLevel.maxPeriod, locked: layer + 1 < layers, detail: detail)
            }
        }
        try add(.stars, 0) { () throws(MeshError) -> Mesh in
            let origin: Vec3 = Vec3(0, 0, 0)
            let ball: Int = try capMesh(.stray, centre: origin, detail: detail).positions.count
            let tip: Int = try capMesh(.target, centre: origin, detail: detail).positions.count
            let tips: Int = tip > ball ? MoireObservatoryLevel.maxTargets : 0
            var stars: [MoireStar] = []
            for (index, point) in lit.enumerated() {
                stars.append(MoireStar(point: point, kind: index < tips ? .target : .stray))
            }
            return try starsMesh(layout, stars: stars, detail: detail)
        }
        try add(.tally, 0) { () throws(MeshError) -> Mesh in
            let allowance: Int = MoireObservatoryLevel.maxAllowance
            return try tallyMesh(layout, strays: allowance + 1, allowance: allowance)
        }
        try add(.verdict, 0) { () throws(MeshError) -> Mesh in
            try verdictMesh(layout, physical: .solved(strays: 0), detail: detail)
        }
        return parts
    }
}
#endif
