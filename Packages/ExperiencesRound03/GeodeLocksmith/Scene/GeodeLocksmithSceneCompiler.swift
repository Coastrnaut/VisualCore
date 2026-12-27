// GeodeLocksmithSceneCompiler — feature R03-G25-04 T-R03G2504-012, 013, 016, 018, 020 (FR-R03G2504-001 … 009, 012; spec
// C1 … C7; contract specs/r03-g25-04-procedural-geometry-scene-compiler/contracts/scene.md §1 … §4). The pure scene
// compiler of Geode Locksmith: one fixed layout with x to the east, y up and −z to the north, one lattice step per
// world unit, the core at the origin. Places and directions come from the shared `HexLayout`; every shape is a shared
// builder (`Mesh.flatPrism`, `Mesh.sectorRing`, `Mesh.framed`, `Mesh.beads`, `Mesh.merged`, `MeshOutline.polar`,
// `MeshOutline.glyphShape`) or an exact solid of `GeodeLocksmithSceneCrystals`.
//
// Which crystal is where, which one stands and what the core says comes from one `GeodeLocksmithGeode.readout` per
// snapshot. The scene tests no side of the cut and judges nothing: the functions below take placed cells, kept bits
// and a judgement.
//
// Pieces are merged in the order of contract §2.5, so a piece's first vertex is the sum of the counts before it. Both
// six-pointed stars are `polar` outlines from angle 0: their tips point to the corners of the cell. The shared star
// outline starts at the north and would bring a tip within 0.008 of the ridge instead of 0.018.
//
// The snapshot path, the detail rows and the part cache are in GeodeLocksmithSceneCache.swift.
import GeodeLocksmithCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The pure scene compiler of Geode Locksmith.
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give equal snapshots.
public enum GeodeLocksmithSceneCompiler {
    /// The authored camera's yaw: 0 (north is up). Range: one value. Cost: O(1). Deterministic.
    public static let cameraYaw: Double = 0
    /// The authored camera's pitch: 1.1 radians, inside the shared orbit limit of 1.2. Range: one value. Cost: O(1).
    /// Deterministic.
    public static let cameraPitch: Double = 1.1

    /// The scene of `level` at `setting` on quality `tier`, through a fresh `GeodeLocksmithSceneCache`.
    ///
    /// Range: `tier` 0 … 3 and `setting` a board of the level, checked in the order of contract §4 before anything is
    /// built. Cost: one readout, one judgement, one readout hash, the parts of each row tried (at most 4) and one
    /// validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: GeodeLocksmithLevel, setting: GeodeLocksmithState,
                               tier: Int) throws(GeodeLocksmithSceneError) -> GeodeLocksmithSceneSnapshot {
        try GeodeLocksmithSceneCache(level: level).snapshot(setting: setting, tier: tier)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:aspect:)` of its bounds with
    /// yaw 0 and pitch 1.1.
    ///
    /// Range: any snapshot and aspect (width ÷ height; an aspect that is not finite and positive is framed as 1).
    /// Cost: O(1). Deterministic.
    public static func camera(_ snapshot: GeodeLocksmithSceneSnapshot, aspect: Double = 1) -> OrbitCamera {
        var camera: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                               radius: snapshot.boundsRadius, aspect: aspect)
        camera.yaw = cameraYaw
        camera.pitch = cameraPitch
        return camera
    }

    /// The world centre of `cell` at height 0, the top of the bands (spec C1).
    ///
    /// Range: total; a cell outside the geode is placed by the same formula. Cost: O(1). Deterministic; exact in x.
    public static func cellCentre(_ cell: HexCell) -> Vec3 { HexLayout.point(cell, origin: Vec3.zero) }

    /// The middles of the cut's two end triangles at height 0, on the rim's middle line: along +v, then along −v.
    ///
    /// Range: `rings` 2 or 3, `offset` −R … R; `normal` is wrapped to 0 … 5. Cost: O(1). Deterministic.
    public static func cutEnds(rings: Int, normal: Int, offset: Int) -> (Vec3, Vec3) {
        let frame: (middle: Vec3, normal: Vec3, along: Vec3, half: Double) = cutFrame(rings: rings, normal: normal,
                                                                                      offset: offset)
        return (frame.middle + frame.along * frame.half, frame.middle - frame.along * frame.half)
    }
}

// MARK: - Checks and records

extension GeodeLocksmithSceneCompiler {
    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .crystalSolids

    /// The tier, then the first failing board check; nothing is read out or built before they pass.
    ///
    /// Range: any input. Cost: O(R). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.setting(reason:)` with `boardReason`'s text.
    static func validate(_ level: GeodeLocksmithLevel, setting: GeodeLocksmithState,
                         tier: Int) throws(GeodeLocksmithSceneError) {
        guard GeodeLocksmithSceneDetail.table.indices.contains(tier) else { throw .tier(tier) }
        if let reason = boardReason(level, setting) { throw .setting(reason: reason) }
    }

    /// `GeodeLocksmithPuzzle.isBoard`'s checks split by reason, in its order: "rings" (not one turn per ring), the
    /// first "turn <i>" outside 0 … 5, "normal", "offset", the first "locked <i>" not at its stored turn; nil exactly
    /// where `isBoard` holds.
    ///
    /// Range: any setting; never traps. Cost: O(R). Deterministic.
    static func boardReason(_ level: GeodeLocksmithLevel, _ setting: GeodeLocksmithState) -> String? {
        let turns: [Int] = setting.turns
        guard turns.count == level.rings, level.turns.count == level.rings else { return "rings" }
        for index in turns.indices where turns[index] < 0 || turns[index] >= GeodeLocksmithLevel.turnCount {
            return "turn \(index)"
        }
        guard setting.cutNormal >= 0, setting.cutNormal < GeodeLocksmithLevel.normalCount else { return "normal" }
        guard setting.cutOffset >= -level.rings, setting.cutOffset <= level.rings else { return "offset" }
        for index in level.locked.sorted() {
            guard turns.indices.contains(index), turns[index] == level.turns[index] else { return "locked \(index)" }
        }
        return nil
    }

    /// The colour role of `kind`: the role of the same name. Range: every kind. Cost: O(1). Deterministic.
    static func role(_ kind: GeodeLocksmithScenePartKind) -> GeodeLocksmithSceneColorRole {
        switch kind {
        case .geode: return .geode
        case .druse: return .druse
        case .seats: return .seats
        case .shell: return .shell
        case .crystals: return .crystals
        case .cut: return .cut
        case .verdict: return .verdict
        case .fault: return .fault
        }
    }

    /// The turn, then "l" when locked: a shell's records. Range: any turn. Cost: O(1). Deterministic.
    static func shellText(turn: Int, locked: Bool) -> String { String(turn) + (locked ? "l" : "") }

    /// Per cell its text and "+" (bit j of `kept` set) or "-", joined by ";", then "l" when locked.
    ///
    /// Range: at most 18 cells. Cost: O(cells). Deterministic.
    static func crystalsText(cells: [HexCell], kept: Int, locked: Bool) -> String {
        var texts: [String] = []
        for (index, cell) in cells.enumerated() { texts.append(cell.text + (stands(index, in: kept) ? "+" : "-")) }
        return texts.joined(separator: ";") + (locked ? "l" : "")
    }

    /// The cells' texts joined by ";": the seats' records. Range: any cells. Cost: O(cells). Deterministic.
    static func seatsText(_ cells: [HexCell]) -> String {
        var texts: [String] = []
        for cell in cells { texts.append(cell.text) }
        return texts.joined(separator: ";")
    }

    /// "<normal>/<offset>": the cut's records. Range: any integers. Cost: O(1). Deterministic.
    static func cutText(normal: Int, offset: Int) -> String { "\(normal)/\(offset)" }

    /// The judgement's word without its cell: the verdict's records. Range: every judgement. Cost: O(1).
    /// Deterministic.
    static func verdictText(_ judgement: GeodeLocksmithJudgement) -> String {
        switch judgement {
        case .solved: return "solved"
        case .missing: return "missing"
        case .excess: return "excess"
        case .impossible: return "impossible"
        }
    }

    /// Bit j set where `key` holds `cells[j]`: which crystals of a ring stand.
    ///
    /// Range: at most 18 cells of one ring. Cost: O(cells + key). Deterministic; exact.
    static func keptBits(_ cells: [HexCell], key: [HexCell]) -> Int {
        let held: Set<HexCell> = Set(key)
        var bits: Int = 0
        for (index, cell) in cells.enumerated() where held.contains(cell) { bits |= 1 << index }
        return bits
    }

    /// Whether bit `index` of `kept` is set. Range: `index` 0 … 17. Cost: O(1). Deterministic.
    static func stands(_ index: Int, in kept: Int) -> Bool { (kept >> index) & 1 == 1 }
}

// MARK: - Shapes

extension GeodeLocksmithSceneCompiler {
    /// √3. Range: one value. Cost: O(1). Deterministic.
    private static let root3: Double = 3.0.squareRoot()
    /// The world size of one thousandth of a step, the unit of the exact solids.
    private static let thousandth: Double = 0.001
    /// The bottom of crystals and seats: 0.005, just above the bands.
    private static let standY: Double = 0.005

    /// The cut's middle (height 0), unit normal, unit direction along the ridge and half length to the end triangles:
    /// u = (D(n) + D(n + 5)) ÷ √3, v = D(n + 1), distance p = (offset + ½) · √3 ÷ 2, half = R + ¾ − |p| ÷ √3.
    ///
    /// Range: `rings` 2 or 3, `offset` −R … R; `normal` is wrapped to 0 … 5. The kept side is −u. Cost: O(1).
    /// Deterministic; both axes are unit vectors within rounding.
    static func cutFrame(rings: Int, normal: Int,
                         offset: Int) -> (middle: Vec3, normal: Vec3, along: Vec3, half: Double) {
        let across: Vec3 = (HexLayout.direction(normal) + HexLayout.direction(normal + 5)) * (1 / root3)
        let distance: Double = (Double(offset) + 0.5) * HexLayout.rowStep
        let half: Double = Double(rings) + 0.75 - abs(distance) / root3
        return (middle: across * distance, normal: across, along: HexLayout.direction(normal + 1), half: half)
    }

    /// `outline` (x east, y north) as a closed prism from `bottom` to `top` round (`x`, `z`) of `centre` (its y is not
    /// read).
    ///
    /// Range: a simple counter-clockwise outline, `bottom` < `top`. Cost: O(outline). Deterministic. - Throws:
    /// `MeshError` from `Mesh.flatPrism`.
    private static func prism(_ outline: [Vec2], bottom: Double, top: Double,
                              at centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.flatPrism(outline: outline, depth: top - bottom,
                           centre: Vec3(centre.x, (bottom + top) / 2, centre.z))
    }

    /// A six-sided plate on the axis with corners to the east and west, like the geode.
    ///
    /// Range: a finite positive radius. Cost: 36 vertices. Deterministic. - Throws: `MeshError` from a builder.
    private static func plate(_ radius: Double, bottom: Double, top: Double) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: radius, count: 6), samples: 1)
        return try prism(outline, bottom: bottom, top: top, at: Vec3.zero)
    }

    /// A hollow hexagon round (`x`, `z`) of `centre`: six flat sectors of one step whose corners lie at 0°, 60°, …
    /// (less 0.9° on each side, so neighbours do not touch).
    ///
    /// Range: 0 < `inner` < `outer`, `bottom` < `top`. Cost: 144 vertices. Deterministic. - Throws: `MeshError` from
    /// `Mesh.sectorRing`.
    private static func hexRing(inner: Double, outer: Double, bottom: Double, top: Double,
                                at centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.sectorRing(around: Vec3(centre.x, bottom, centre.z), inner: inner, outer: outer,
                            heights: Array(repeating: top - bottom, count: 6), share: 0.97, firstSpoke: 0, steps: 1)
    }

    /// The outline of a six-pointed star whose tips point to the corners of a cell (0°, 60°, …).
    ///
    /// Range: 0 < `inner` < `outer`. Cost: 12 points. Deterministic. - Throws: `MeshError` from `MeshOutline.polar`.
    private static func star(outer: Double, inner: Double) throws(MeshError) -> [Vec2] {
        var radii: [Double] = []
        for _ in 0..<6 { radii += [outer, inner] }
        return try MeshOutline.polar(radii: radii, samples: 1)
    }

    /// `solid` (thousandths of a step) laid down at `origin`, turned by `turn` sixth-turns and scaled by `share`.
    ///
    /// The axes are lattice directions, so a turned solid stands exactly in line with its turned place. Range: any
    /// `turn`, `share` > 0. Cost: O(vertices). Deterministic. - Throws: `MeshError` from `Mesh.framed`.
    private static func laid(_ solid: Mesh, at origin: Vec3, turn: Int, share: Double = 1) throws(MeshError) -> Mesh {
        let east: Vec3 = HexLayout.direction(turn)
        return try solid.framed(origin: origin, x: east, y: Vec3(0, 1, 0), z: Vec3(-east.z, 0, east.x),
                                scale: share * thousandth)
    }

    /// `make` with a `MeshError` turned into `.mesh(part: name, reason:)`; `rowParts` puts the part's own name on it.
    ///
    /// Range: any closure. Cost: the closure's. Deterministic when `make` is.
    /// - Throws: `.mesh(part: name, reason:)`.
    private static func meshed(_ name: String,
                               _ make: () throws(MeshError) -> Mesh) throws(GeodeLocksmithSceneError) -> Mesh {
        try SceneMeshBuild.meshed(name, as: GeodeLocksmithSceneError.self, make)
    }
}

// MARK: - Part builders

extension GeodeLocksmithSceneCompiler {
    /// The geode: floor plate, core plate, rim, crust.
    ///
    /// Range: `rings` 2 or 3. Cost: 360 vertices. Deterministic. - Throws: `MeshError` from a builder.
    static func geodeMesh(rings: Int) throws(MeshError) -> Mesh {
        let edge: Double = Double(rings) + 0.5
        let floor: Mesh = try plate(edge + 0.20, bottom: -0.16, top: -0.10)
        let core: Mesh = try plate(0.44, bottom: -0.08, top: 0.02)
        let rim: Mesh = try hexRing(inner: edge + 0.05, outer: edge + 0.45, bottom: -0.16, top: 0.10, at: Vec3.zero)
        let crust: Mesh = try hexRing(inner: edge + 0.50, outer: edge + 0.95, bottom: -0.40, top: -0.06,
                                      at: Vec3.zero)
        return try Mesh.merged([floor, core, rim, crust])
    }

    /// The druse: `detail.druseCrystals` small unbevelled crystals on the crust, side by side, then along the side,
    /// alternately 0.09 inside and outside the crust's middle line and of three sizes.
    ///
    /// Range: `rings` 2 or 3. Cost: 48 vertices per crystal. Deterministic: a formula, no draw.
    /// - Throws: `.mesh(part:reason:)` named after the solid; `rowParts` renames it.
    static func druseMesh(rings: Int, detail: GeodeLocksmithSceneDetail) throws(GeodeLocksmithSceneError) -> Mesh {
        let crystal: Mesh = try GeodeLocksmithSceneCrystals.mesh(.pointedFull, bevelLevel: 0)
        let count: Int = detail.druseCrystals / 6
        let shares: [Double] = [0.30, 0.22, 0.26]
        let middle: Double = Double(rings) + 0.5 + 0.725
        return try meshed("\(GeodeLocksmithSceneCrystals.Shape.pointedFull)") { () throws(MeshError) -> Mesh in
            var meshes: [Mesh] = []
            meshes.reserveCapacity(6 * count)
            for side in 0..<6 {
                let from: Vec3 = HexLayout.direction(side)
                let to: Vec3 = HexLayout.direction(side + 1)
                for index in 0..<count {
                    let along: Double = (Double(index) + 0.5) / Double(count) * 0.92 + 0.04
                    let radius: Double = middle + (index % 2 == 1 ? 0.09 : -0.09)
                    let place: Vec3 = (from * (1 - along) + to * along) * radius
                    meshes.append(try laid(crystal, at: Vec3(place.x, -0.06, place.z), turn: 0,
                                           share: shares[(index + side) % 3]))
                }
            }
            return try Mesh.merged(meshes)
        }
    }

    /// The seats: one hollow hexagon per target cell, in the target's order.
    ///
    /// Range: a checked level (1 … 36 targets). Cost: 144 vertices per target. Deterministic. - Throws: `MeshError`
    /// from a builder.
    static func seatsMesh(_ level: GeodeLocksmithLevel) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for cell in level.target {
            meshes.append(try hexRing(inner: 0.32, outer: 0.44, bottom: standY, top: 0.05, at: cellCentre(cell)))
        }
        return try Mesh.merged(meshes)
    }

    /// One ring's shell: its band, then the stud at (ring + ⅔) · D(turn) + ⅔ · D(turn + 1), a ball on a free ring and
    /// a cube on a locked one.
    ///
    /// Range: `ring` 0 … 2; `turn` is wrapped to 0 … 5. Cost: 181 … 236 vertices. Deterministic. - Throws:
    /// `MeshError` from a builder.
    static func shellMesh(ring: Int, turn: Int, locked: Bool,
                          detail: GeodeLocksmithSceneDetail) throws(MeshError) -> Mesh {
        let inner: Double = Double(ring)
        let band: Mesh = try hexRing(inner: inner + 0.545, outer: inner + 1.455, bottom: -0.08, top: 0, at: Vec3.zero)
        let place: Vec3 = HexLayout.direction(turn) * (inner + 2.0 / 3) + HexLayout.direction(turn + 1) * (2.0 / 3)
        let shape: BeadShape = locked ? .cube(edge: 0.14, bevel: 0.02, segments: 1)
            : .sphere(radius: 0.085, segments: detail.ballSegments)
        let stud: Mesh = try Mesh.beads(at: [Vec3(place.x, locked ? 0.075 : 0.09, place.z)], shapes: [shape])
        return try Mesh.merged([band, stud])
    }

    /// The crystals of one ring in the order of `cells` (placed cells): full where bit j of `kept` is set, else a
    /// stub; pointed on a free ring, a block on a locked one.
    ///
    /// A block turns with its ring. A pointed crystal looks the same after a sixth-turn and keeps turn 0, so equal
    /// crystals are equal bits. Range: 1 … 18 cells. Cost: 24 … 168 vertices per cell. Deterministic.
    /// - Throws: `.mesh(part:reason:)` named after the solid; `rowParts` renames it.
    static func crystalsMesh(cells: [HexCell], kept: Int, turn: Int, locked: Bool,
                             detail: GeodeLocksmithSceneDetail) throws(GeodeLocksmithSceneError) -> Mesh {
        let full: GeodeLocksmithSceneCrystals.Shape = locked ? .blockFull : .pointedFull
        let stub: GeodeLocksmithSceneCrystals.Shape = locked ? .blockStub : .pointedStub
        let tall: Mesh = try GeodeLocksmithSceneCrystals.mesh(full, bevelLevel: detail.bevelLevel)
        let low: Mesh = try GeodeLocksmithSceneCrystals.mesh(stub, bevelLevel: detail.bevelLevel)
        return try meshed("\(full)") { () throws(MeshError) -> Mesh in
            var meshes: [Mesh] = []
            meshes.reserveCapacity(cells.count)
            for (index, cell) in cells.enumerated() {
                let place: Vec3 = cellCentre(cell)
                meshes.append(try laid(stands(index, in: kept) ? tall : low, at: Vec3(place.x, standY, place.z),
                                       turn: locked ? turn : 0))
            }
            return try Mesh.merged(meshes)
        }
    }

    /// The cut: the ridge on the line between kept and cleaved cells, then the end triangles along +v and −v on the
    /// rim, each with a tip to the kept side.
    ///
    /// Range: `rings` 2 or 3, `normal` 0 … 5, `offset` −R … R. Cost: 60 vertices. Deterministic. - Throws:
    /// `MeshError` from a builder.
    static func cutMesh(rings: Int, normal: Int, offset: Int) throws(MeshError) -> Mesh {
        let frame: (middle: Vec3, normal: Vec3, along: Vec3, half: Double) = cutFrame(rings: rings, normal: normal,
                                                                                      offset: offset)
        let reach: Vec3 = frame.along * (frame.half - 0.20)
        let width: Vec3 = frame.normal * 0.025
        let near: Vec3 = frame.middle - reach
        let far: Vec3 = frame.middle + reach
        var outline: [Vec2] = []
        for corner in [near - width, near + width, far + width, far - width] {
            outline.append(Vec2(corner.x, -corner.z))
        }
        var meshes: [Mesh] = [try prism(outline, bottom: 0.01, top: 0.16, at: Vec3.zero)]
        let kept: Double = Double(2 * normal + 5) * Double.pi / 6
        let mark: [Vec2] = try MeshOutline.polar(radii: [0.26, 0.26, 0.26], samples: 1, from: kept)
        let ends: (Vec3, Vec3) = cutEnds(rings: rings, normal: normal, offset: offset)
        for end in [ends.0, ends.1] { meshes.append(try prism(mark, bottom: 0.105, top: 0.19, at: end)) }
        return try Mesh.merged(meshes)
    }

    /// The sign on the core: a disc when solved, a triangle for a missing and a star for an unwanted crystal.
    ///
    /// Range: a physical judgement. Cost: 18 or 72 vertices. Deterministic. - Throws: `.invalidInput` for
    /// `impossible`, which is no physical judgement; otherwise `MeshError` from a builder.
    static func verdictMesh(_ judgement: GeodeLocksmithJudgement) throws(MeshError) -> Mesh {
        let outline: [Vec2]
        switch judgement {
        case .solved: outline = try MeshOutline.glyphShape(0, circumradius: 0.34)
        case .missing: outline = try MeshOutline.glyphShape(1, circumradius: 0.36)
        case .excess: outline = try star(outer: 0.38, inner: 0.22)
        case .impossible: throw .invalidInput("the verdict sign needs a physical judgement")
        }
        return try prism(outline, bottom: 0.025, top: 0.085, at: Vec3.zero)
    }

    /// The sign on the named cell: a raised triangle where a crystal is missing, a star under an unwanted one; nil
    /// when solved (and for `impossible`, which names no cell).
    ///
    /// Range: every judgement. Cost: 18 or 72 vertices. Deterministic. - Throws: `MeshError` from a builder.
    static func faultMesh(_ judgement: GeodeLocksmithJudgement) throws(MeshError) -> Mesh? {
        switch judgement {
        case .solved, .impossible:
            return nil
        case .missing(let cell):
            let outline: [Vec2] = try MeshOutline.glyphShape(1, circumradius: 0.24)
            return try prism(outline, bottom: 0.135, top: 0.185, at: cellCentre(cell))
        case .excess(let cell):
            let outline: [Vec2] = try star(outer: 0.45, inner: 0.30)
            return try prism(outline, bottom: 0.005, top: 0.06, at: cellCentre(cell))
        }
    }
}
