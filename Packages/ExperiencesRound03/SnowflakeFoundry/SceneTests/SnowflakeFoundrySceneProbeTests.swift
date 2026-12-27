// SnowflakeFoundrySceneProbeTests — feature R03-G24-04 T-R03G2404-012 (phase 1) (FR-R03G2404-008, -009, -010; research
// D5, D8; contract specs/r03-g24-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §7).
//
// Phase 1 runs before the scene target exists. It builds the 14 pieces and the 16 parts of the rules bound of each
// detail row from the shared builders of VisualCoreScenes and `HexLayout` alone, validates each as closed and prints
// the first eight promised lines of contract §7 (4 `PROBE piece`, 4 `PROBE rules_bound`), which are compared with lines
// 1 to 8 of the model's `probe.txt`. A build that fails prints `PROBE error <text>` in place of its line.
//
// The rules bound takes every part at its largest whether a level reaches it or not: the regular mould with all six
// bounds 6 (127 cells), 126 studs, 127 plinths, 3 stars, six thaw dials of which five are locked, 8 pips, 342 arms,
// 127 spires and the solved frame.
//
// Phase 2 (T-R03G2404-030) replaces these builders by the compiler's seams `pieceMeshes(row:)` and
// `rulesBoundParts(row:)`. Every helper is `fileprivate`. Explicit types, plain loops, no clock, no random draw.
import Testing
import VisualCoreMath
import VisualCoreScenes

/// The one failure of the probe's builders: a part that could not be built or is not closed.
fileprivate enum ProbeFailure: SceneMeshFailure, Equatable {
    case mesh(part: String, reason: String)
}

/// A detail row of spec C7.
fileprivate struct ProbeDetail {
    /// Bevel segments of the wall bars and lock bars.
    let bevel: Int
    /// Segments of the free dials' balls and of the frame's corner balls.
    let ball: Int
    /// Segments of the frame's rods.
    let rod: Int
    /// Points of an arm's outline, 12 or 4.
    let armPoints: Int
    /// Whether a spire has its shoulder.
    let shouldered: Bool
}

/// The probe of the Snowflake Foundry scene, phase 1 (see the file header).
@Suite("SnowflakeFoundrySceneProbeTests", .serialized)
struct SnowflakeFoundrySceneProbeTests {
    /// Prints the 4 `piece` and the 4 `rules_bound` lines and expects eight lines without an error. Cost: 120 closed
    /// meshes, the largest of 24,624 vertices. Deterministic.
    @Test func piecesAndRulesBound() {
        var lines: [String] = []
        for row in ProbeShapes.details.indices { lines.append(Self.pieceLine(row: row)) }
        for row in ProbeShapes.details.indices { lines.append(Self.boundLine(row: row)) }
        for line in lines { print(line) }
        #expect(lines.count == 8)
        for line in lines { #expect(!line.hasPrefix("PROBE error"), "\(line)") }
    }

    /// The `piece` line of detail row `row`, or an error line.
    fileprivate static func pieceLine(row: Int) -> String {
        do {
            var line: String = "PROBE piece row=\(row)"
            for piece in try ProbeShapes.pieces(row: row) {
                line += " \(piece.name)=\(piece.mesh.positions.count)/\(piece.mesh.triangleCount)"
            }
            return line
        } catch {
            return "PROBE error piece row=\(row) \(error)"
        }
    }

    /// The `rules_bound` line of detail row `row`, or an error line.
    fileprivate static func boundLine(row: Int) -> String {
        do {
            let parts: [Mesh] = try ProbeShapes.rulesBound(row: row)
            var vertices: Int = 0
            var triangles: Int = 0
            var largest: Int = 0
            for part in parts {
                vertices += part.positions.count
                triangles += part.triangleCount
                largest = max(largest, part.positions.count)
            }
            return "PROBE rules_bound row=\(row) vertices=\(vertices) triangles=\(triangles) parts=\(parts.count) "
                + "largest=\(largest)"
        } catch {
            return "PROBE error rules_bound row=\(row) \(error)"
        }
    }
}

// MARK: - Shapes

/// The shapes of contract §3, built from the shared builders. A namespace; no state.
fileprivate enum ProbeShapes {
    /// The detail rows 0 … 3 of spec C7.
    static let details: [ProbeDetail] = [
        ProbeDetail(bevel: 3, ball: 6, rod: 3, armPoints: 12, shouldered: true),
        ProbeDetail(bevel: 2, ball: 5, rod: 3, armPoints: 12, shouldered: true),
        ProbeDetail(bevel: 2, ball: 4, rod: 2, armPoints: 4, shouldered: false),
        ProbeDetail(bevel: 1, ball: 3, rod: 2, armPoints: 4, shouldered: false),
    ]
    /// The mould's floor and the console's top.
    static let floorY: Double = 0.20
    /// The top of a plinth.
    static let plinthY: Double = 0.32
    /// The height of the solved frame's axis.
    static let frameY: Double = 0.56
    /// The bound of all six facets in the rules bound's mould.
    static let bound: Int = 6

    // MARK: Single shapes

    /// A flat prism of `outline` (x east, y north) about (`place`.x, `place`.z) from `bottom` to `top`.
    static func slab(_ outline: [Vec2], at place: Vec3, bottom: Double, top: Double) throws(MeshError) -> Mesh {
        let centre: Vec3 = Vec3(place.x, (bottom + top) / 2, place.z)
        return try Mesh.flatPrism(outline: outline, depth: top - bottom, centre: centre)
    }

    /// A hexagonal prism with corners to the north and south, like a lattice cell.
    static func hexagon(_ radius: Double, at place: Vec3, bottom: Double, top: Double) throws(MeshError) -> Mesh {
        let radii: [Double] = Array(repeating: radius, count: 6)
        let outline: [Vec2] = try MeshOutline.polar(radii: radii, samples: 1, from: Double.pi / 6)
        return try slab(outline, at: place, bottom: bottom, top: top)
    }

    /// A seed's six-pointed star on its plinth.
    static func star(at place: Vec3) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.star(points: 6, outer: 0.46, inner: 0.27)
        return try slab(outline, at: place, bottom: plinthY, top: 0.35)
    }

    /// A rectangle `width` east to west and `depth` north to south about `place`, y 0 … 0.20.
    static func rectangle(width: Double, depth: Double, at place: Vec3) throws(MeshError) -> Mesh {
        let x: Double = width / 2
        let y: Double = depth / 2
        let outline: [Vec2] = [Vec2(-x, -y), Vec2(x, -y), Vec2(x, y), Vec2(-x, y)]
        return try slab(outline, at: place, bottom: 0, top: floorY)
    }

    /// The six-sided slab on `corners`, y 0 … 0.20.
    static func mould(_ corners: [Vec3]) throws(MeshError) -> Mesh {
        var outline: [Vec2] = []
        for corner in corners { outline.append(Vec2(corner.x, -corner.z)) }
        return try slab(outline, at: Vec3(0, 0, 0), bottom: 0, top: floorY)
    }

    /// A faceted spire of `radius` and `height` on `place` at the floor.
    static func spire(_ radius: Double, height: Double, at place: Vec3, detail: ProbeDetail) throws(MeshError) -> Mesh {
        var profile: [Vec2] = [Vec2(0, 0), Vec2(0.86 * radius, 0), Vec2(radius, 0.30 * height)]
        if detail.shouldered { profile.append(Vec2(0.60 * radius, 0.72 * height)) }
        profile.append(Vec2(0, height))
        let solid: Mesh = try Mesh.revolution(profile: profile, segments: 6)
        return solid.withFlatNormals().translated(by: Vec3(place.x, floorY, place.z))
    }

    /// A hollow ring about `place` with flat normals.
    static func ring(inner: Double, outer: Double, bottom: Double, top: Double, segments: Int,
                     at place: Vec3) throws(MeshError) -> Mesh {
        let solid: Mesh = try Mesh.band(inner: inner, outer: outer, bottom: bottom, top: top, segments: segments)
        return solid.withFlatNormals().translated(by: Vec3(place.x, 0, place.z))
    }

    /// An arm about `place`, turned by `direction` · 60°, y 0.36 … 0.44.
    static func arm(at place: Vec3, direction: Int, detail: ProbeDetail) throws(MeshError) -> Mesh {
        let half: [Double] = detail.armPoints == 12 ? [0.26, 0.09, 0.15, 0.09, 0.15, 0.09] : [0.26, 0.15]
        let turn: Double = Double(direction) * Double.pi / 3
        let outline: [Vec2] = try MeshOutline.polar(radii: half + half, samples: 1, from: turn)
        return try slab(outline, at: place, bottom: 0.36, top: 0.44)
    }

    /// A wall bar of `length` along `along` with its middle at `middle`.
    static func bar(length: Double, along: Vec3, middle: Vec3, detail: ProbeDetail) throws(MeshError) -> Mesh {
        let up: Vec3 = Vec3(0, 1, 0)
        let box: Mesh = try Mesh.bevelledBox(size: Vec3(length, 0.24, 0.10), radius: 0.02, segments: detail.bevel)
        return try box.framed(origin: middle, x: along, y: up, z: along.cross(up))
    }

    /// A dial about `place`: six tiles, the thaw ring and its mark (a bar when `locked`, else a ball).
    static func dial(_ index: Int, at place: Vec3, pitch: Double, locked: Bool,
                     detail: ProbeDetail) throws(MeshError) -> Mesh {
        var shapes: [Mesh] = []
        for tile in 0..<6 {
            let middle: Vec3 = place + HexLayout.direction(tile) * (0.27 * pitch)
            let height: Double = (tile <= index ? 0.20 : 0.04) * pitch
            shapes.append(try hexagon(0.13 * pitch, at: middle, bottom: floorY, top: floorY + height))
        }
        shapes.append(try ring(inner: 0.06 * pitch, outer: 0.12 * pitch, bottom: floorY, top: floorY + 0.10 * pitch,
                               segments: 12, at: place))
        let mark: Vec3 = Vec3(place.x, floorY + 0.07 * pitch, place.z + 0.50 * pitch)
        if locked {
            let size: Vec3 = Vec3(0.60 * pitch, 0.14 * pitch, 0.14 * pitch)
            shapes.append(try Mesh.bevelledBox(size: size, radius: 0.02, segments: detail.bevel).translated(by: mark))
        } else {
            shapes.append(try Mesh.sphere(centre: mark, radius: 0.07 * pitch, segments: detail.ball))
        }
        return try Mesh.merged(shapes)
    }

    /// The solved frame on `corners`: six balls, then six rods whose axes stop 0.05 short of both corners.
    static func frame(_ corners: [Vec3], detail: ProbeDetail) throws(MeshError) -> Mesh {
        var shapes: [Mesh] = []
        for corner in corners {
            shapes.append(try Mesh.sphere(centre: corner, radius: 0.12, segments: detail.ball))
        }
        for index in corners.indices {
            let from: Vec3 = corners[index]
            let to: Vec3 = corners[(index + 1) % corners.count]
            let step: Vec3 = (to - from).normalized * 0.05
            shapes.append(try Mesh.capsule(from: from + step, to: to - step, radius: 0.03, segments: detail.rod))
        }
        return try Mesh.merged(shapes)
    }

    // MARK: The pieces

    /// The 14 pieces of detail row `row` in the order and with the names of contract §7, each closed.
    static func pieces(row: Int) throws(ProbeFailure) -> [(name: String, mesh: Mesh)] {
        let detail: ProbeDetail = details[row]
        let zero: Vec3 = Vec3(0, 0, 0)
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(ProbeFailure) {
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: ProbeFailure.self, make)
            pieces.append((name: name, mesh: mesh))
        }
        try add("mould") { () throws(MeshError) -> Mesh in try mould(corners(offset: 1, y: 0)) }
        try add("bar") { () throws(MeshError) -> Mesh in
            try bar(length: 1.635, along: HexLayout.direction(1), middle: zero, detail: detail)
        }
        try add("stud") { () throws(MeshError) -> Mesh in try Mesh.sphere(centre: zero, radius: 0.07, segments: 2) }
        try add("plinth") { () throws(MeshError) -> Mesh in
            try hexagon(0.54, at: zero, bottom: floorY, top: plinthY)
        }
        try add("star") { () throws(MeshError) -> Mesh in try star(at: zero) }
        try add("console") { () throws(MeshError) -> Mesh in try rectangle(width: 3.6, depth: 2.88, at: zero) }
        try add("disc") { () throws(MeshError) -> Mesh in
            let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: 0.12, count: 12), samples: 1)
            return try slab(outline, at: zero, bottom: floorY, top: 0.26)
        }
        try add("spire") { () throws(MeshError) -> Mesh in try spire(0.22, height: 0.42, at: zero, detail: detail) }
        try add("thaw") { () throws(MeshError) -> Mesh in
            try ring(inner: 0.072, outer: 0.144, bottom: floorY, top: 0.32, segments: 12, at: zero)
        }
        try add("ball") { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: zero, radius: 0.12, segments: detail.ball)
        }
        try add("arm") { () throws(MeshError) -> Mesh in try arm(at: zero, direction: 0, detail: detail) }
        try add("rod") { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: zero, to: HexLayout.direction(1), radius: 0.03, segments: detail.rod)
        }
        try add("cup") { () throws(MeshError) -> Mesh in
            try ring(inner: 0.44, outer: 0.54, bottom: plinthY, top: 0.60, segments: 6, at: zero)
        }
        try add("fence") { () throws(MeshError) -> Mesh in
            try ring(inner: 0.34, outer: 0.46, bottom: floorY, top: 0.32, segments: 4, at: zero)
        }
        return pieces
    }

    // MARK: The rules bound

    /// The six corners of the bound's mould at `offset` beyond the bounds, corner i between facets i − 1 and i; the
    /// mould is regular, so corner i lies (6 + `offset`) steps from the middle in direction i − 1.
    static func corners(offset: Double, y: Double) -> [Vec3] {
        let distance: Double = Double(bound) + offset
        var points: [Vec3] = []
        for index in 0..<6 { points.append(HexLayout.direction(index - 1) * distance + Vec3(0, y, 0)) }
        return points
    }

    /// The cells of the bound's mould, row-major.
    static func cells() -> [HexCell] {
        var cells: [HexCell] = []
        for r in -bound...bound {
            for q in -bound...bound where abs(q + r) <= bound { cells.append(HexCell(q: q, r: r)) }
        }
        return cells
    }

    /// The 16 parts of the rules bound on detail row `row`, in scene order, each closed.
    static func rulesBound(row: Int) throws(ProbeFailure) -> [Mesh] {
        let detail: ProbeDetail = details[row]
        let zero: Vec3 = Vec3(0, 0, 0)
        let cells: [HexCell] = cells()
        var places: [Vec3] = []
        for cell in cells { places.append(HexLayout.point(cell, origin: zero)) }
        let inside: Set<HexCell> = Set(cells)
        let outline: [Vec3] = corners(offset: 1, y: 0)
        let walls: [Vec3] = corners(offset: 0.875, y: 0.32)
        let side: Double = max(2 * Double(bound + 1), 2 * Double(bound + 1) * HexLayout.rowStep)
        let pitch: Double = max(1.2, 0.24 * side)
        let north: Double = Double(bound + 1) * HexLayout.rowStep + 0.30
        var parts: [Mesh] = []
        func add(_ name: String, _ make: () throws(MeshError) -> [Mesh]) throws(ProbeFailure) {
            parts.append(try SceneMeshBuild.closed(name, as: ProbeFailure.self) { () throws(MeshError) -> Mesh in
                try Mesh.merged(try make())
            })
        }
        try add("mould 0") { () throws(MeshError) -> [Mesh] in [try mould(outline)] }
        try add("rim 0") { () throws(MeshError) -> [Mesh] in
            var bars: [Mesh] = []
            for facet in 0..<6 {
                let middle: Vec3 = (walls[facet] + walls[(facet + 1) % 6]) * 0.5
                bars.append(try bar(length: Double(bound) + 0.635, along: HexLayout.direction(facet + 1),
                                    middle: middle, detail: detail))
            }
            return bars
        }
        try add("studs 0") { () throws(MeshError) -> [Mesh] in
            var beads: [Mesh] = []
            for place in places.dropLast() {
                beads.append(try Mesh.sphere(centre: place + Vec3(0, floorY, 0), radius: 0.07, segments: 2))
            }
            return beads
        }
        try add("target 0") { () throws(MeshError) -> [Mesh] in
            var plinths: [Mesh] = []
            for place in places { plinths.append(try hexagon(0.54, at: place, bottom: floorY, top: plinthY)) }
            return plinths
        }
        try add("seeds 0") { () throws(MeshError) -> [Mesh] in
            var stars: [Mesh] = []
            for place in places.prefix(3) { stars.append(try star(at: place)) }
            return stars
        }
        try add("console 0") { () throws(MeshError) -> [Mesh] in
            [try rectangle(width: 3 * pitch, depth: 2.4 * pitch, at: Vec3(0, 0, north + 1.2 * pitch))]
        }
        for index in 0..<6 {
            let place: Vec3 = Vec3(Double(index % 3 - 1) * pitch, 0,
                                   north + 0.65 * pitch + 1.1 * pitch * Double(index / 3))
            try add("dial \(index)") { () throws(MeshError) -> [Mesh] in
                [try dial(index, at: place, pitch: pitch, locked: index < 5, detail: detail)]
            }
        }
        try add("clock 0") { () throws(MeshError) -> [Mesh] in
            var pips: [Mesh] = []
            for pip in 0..<8 {
                let place: Vec3 = Vec3((Double(pip) - 3.5) * pitch / 3, 0, north + 0.15 * pitch)
                pips.append(try hexagon(0.10 * pitch, at: place, bottom: floorY, top: floorY + 0.24 * pitch))
            }
            return pips
        }
        try add("arms 0") { () throws(MeshError) -> [Mesh] in
            var arms: [Mesh] = []
            for (index, cell) in cells.enumerated() {
                for direction in 0..<3 {
                    let step: HexCell = HexCell.directions[direction]
                    let other: HexCell = HexCell(q: cell.q + step.q, r: cell.r + step.r)
                    guard inside.contains(other) else { continue }
                    let middle: Vec3 = (places[index] + HexLayout.point(other, origin: zero)) * 0.5
                    arms.append(try arm(at: middle, direction: direction, detail: detail))
                }
            }
            return arms
        }
        try add("ice 0") { () throws(MeshError) -> [Mesh] in
            var spires: [Mesh] = []
            for place in places { spires.append(try spire(0.22, height: 0.90, at: place, detail: detail)) }
            return spires
        }
        try add("verdict 0") { () throws(MeshError) -> [Mesh] in
            [try frame(corners(offset: 0.875, y: frameY), detail: detail)]
        }
        return parts
    }
}
