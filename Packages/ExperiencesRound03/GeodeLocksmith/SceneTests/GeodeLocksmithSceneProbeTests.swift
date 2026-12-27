// GeodeLocksmithSceneProbeTests — feature R03-G25-04 T-R03G2504-008 (phase 1) (FR-R03G2504-008, -009, -010; contract
// specs/r03-g25-04-procedural-geometry-scene-compiler/contracts/scene.md §2.2, §2.5, §8).
//
// Phase 1 runs before the scene compiler exists. It builds the 18 pieces and the 12 parts of the rules bound of each
// detail row from the shared builders of VisualCoreMath and VisualCoreScenes and from `HexLayout` alone, validates
// each as closed and prints the first eight promised lines of contract §8 (4 `PROBE piece`, 4 `PROBE rules_bound`),
// which are compared with lines 1 to 8 of the model's `probe.txt`. A build that fails prints `PROBE error <text>` in
// place of its line. No name of the scene target or of the fixtures is used.
//
// The rules bound takes every part at its largest whether a level reaches it or not: three rings, 36 seats, 36 pointed
// crystals that all stand, three cube studs, the cut and the two stars.
//
// Phase 2 (T-R03G2504-024) builds the same pieces through the compiler's seams. Every helper is `fileprivate`.
// Explicit types, plain loops, no clock, no random draw.
import Testing
import VisualCoreMath
import VisualCoreScenes

/// The one failure of the probe's builders: a part that could not be built or is not closed.
fileprivate enum ProbeFailure: SceneMeshFailure, Equatable {
    case mesh(part: String, reason: String)
}

/// A detail row of spec C6.
fileprivate struct ProbeDetail {
    /// Crystals of the druse.
    let druse: Int
    /// The bevels of a crystal: 2 all, 1 uprights and ridges, 0 none.
    let bevel: Int
    /// Segments of a free ring's stud.
    let ball: Int
}

/// The probe of the Geode Locksmith scene, phase 1 (see the file header).
@Suite("GeodeLocksmithSceneProbeTests", .serialized)
struct GeodeLocksmithSceneProbeTests {
    /// Prints the 4 `piece` and the 4 `rules_bound` lines and expects eight lines without an error. Cost: 120 closed
    /// meshes, the largest of 5,184 vertices. Deterministic.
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

/// The shapes of contract §2.2 and §2.5, built from the shared builders. A namespace; no state.
fileprivate enum ProbeShapes {
    /// The detail rows 0 … 3 of spec C6.
    static let details: [ProbeDetail] = [
        ProbeDetail(druse: 96, bevel: 2, ball: 4), ProbeDetail(druse: 72, bevel: 1, ball: 3),
        ProbeDetail(druse: 48, bevel: 0, ball: 3), ProbeDetail(druse: 24, bevel: 0, ball: 3),
    ]
    /// The rings of the rules bound.
    static let rings: Int = 3
    /// The six side normals (a, c) of a pointed crystal, in the contract's order.
    static let sides: [(a: Int32, c: Int32)] = [(a: 26, c: 15), (a: 0, c: 30), (a: -26, c: 15), (a: -26, c: -15),
                                                (a: 0, c: -30), (a: 26, c: -15)]

    // MARK: Exact solids

    /// `error` of an exact builder as the shared mesh error, so one closure type serves every shape.
    static func refused(_ error: any Error) -> MeshError { .invalidInput("\(error)") }

    /// A pointed crystal in thousandths of a step: box, sides, then by bevel level the caps, edges and shoulder.
    static func pointed(full: Bool, bevel: Int) throws(MeshError) -> Mesh {
        var cuts: [(a: Int32, b: Int32, c: Int32, d: Int64)] = []
        for side in sides { cuts.append((a: side.a, b: 0, c: side.c, d: 7_280)) }
        var pairs: [(a: Int32, c: Int32)] = []
        for index in sides.indices {
            let next: (a: Int32, c: Int32) = sides[(index + 1) % sides.count]
            pairs.append((a: sides[index].a + next.a, c: sides[index].c + next.c))
        }
        if bevel >= 1 { for pair in pairs { cuts.append((a: pair.a, b: 0, c: pair.c, d: 13_624)) } }
        if full {
            for side in sides { cuts.append((a: side.a, b: 28, c: side.c, d: 17_360)) }
            if bevel >= 1 { for pair in pairs { cuts.append((a: pair.a, b: 56, c: pair.c, d: 33_320)) } }
            if bevel >= 2 { for side in sides { cuts.append((a: 2 * side.a, b: 28, c: 2 * side.c, d: 23_940)) } }
        } else if bevel >= 2 {
            for side in sides { cuts.append((a: side.a, b: 30, c: side.c, d: 10_480)) }
        }
        do {
            var solid: ExactPolytope = try ExactPolytope(boxMin: (-400, 0, -400), boxMax: (400, full ? 700 : 120, 400))
            for cut in cuts { solid = try solid.clipped(by: HalfSpace(a: cut.a, b: cut.b, c: cut.c, d: cut.d)) }
            return PolytopeMeshes.mesh(solid)
        } catch {
            throw refused(error)
        }
    }

    /// A block in thousandths of a step: the box with even chamfers of 40 or 24, or none.
    static func block(full: Bool, bevel: Int) throws(MeshError) -> Mesh {
        do {
            let box: ExactPolytope = try ExactPolytope(boxMin: (-190, 0, -190), boxMax: (190, full ? 500 : 120, 190))
            if bevel == 0 { return PolytopeMeshes.mesh(box) }
            return PolytopeMeshes.mesh(try PolytopeMeshes.chamfered(box, depth: bevel == 2 ? 40 : 24))
        } catch {
            throw refused(error)
        }
    }

    // MARK: Single shapes

    /// `mesh` in thousandths at `place`, upright and unturned, times `scale`.
    static func stood(_ mesh: Mesh, at place: Vec3, scale: Double) throws(MeshError) -> Mesh {
        try mesh.framed(origin: place, x: HexLayout.direction(0), y: Vec3(0, 1, 0), z: Vec3(0, 0, 1), scale: scale)
    }

    /// A flat prism of `outline` (x east, y north) about (`place`.x, `place`.z) from `bottom` to `top`.
    static func slab(_ outline: [Vec2], at place: Vec3, bottom: Double, top: Double) throws(MeshError) -> Mesh {
        let centre: Vec3 = Vec3(place.x, (bottom + top) / 2, place.z)
        return try Mesh.flatPrism(outline: outline, depth: top - bottom, centre: centre)
    }

    /// A hexagonal plate about the axis with corners to the east and west.
    static func plate(_ radius: Double, bottom: Double, top: Double) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: radius, count: 6), samples: 1)
        return try slab(outline, at: Vec3.zero, bottom: bottom, top: top)
    }

    /// A hollow hexagon of six sectors about `place`.
    static func ring(inner: Double, outer: Double, bottom: Double, top: Double,
                     at place: Vec3) throws(MeshError) -> Mesh {
        let heights: [Double] = Array(repeating: top - bottom, count: 6)
        return try Mesh.sectorRing(around: Vec3(place.x, bottom, place.z), inner: inner, outer: outer,
                                   heights: heights, share: 0.97, firstSpoke: 0, steps: 1)
    }

    /// A six-pointed star whose tips lie at the corners of a cell.
    static func star(outer: Double, inner: Double, at place: Vec3, bottom: Double,
                     top: Double) throws(MeshError) -> Mesh {
        var radii: [Double] = []
        for _ in 0..<6 { radii += [outer, inner] }
        return try slab(try MeshOutline.polar(radii: radii, samples: 1), at: place, bottom: bottom, top: top)
    }

    /// A free ring's stud at `place`.
    static func ball(at place: Vec3, detail: ProbeDetail) throws(MeshError) -> Mesh {
        try Mesh.beads(at: [Vec3(place.x, 0.09, place.z)], shapes: [.sphere(radius: 0.085, segments: detail.ball)])
    }

    /// A locked ring's stud at `place`.
    static func cube(at place: Vec3) throws(MeshError) -> Mesh {
        try Mesh.beads(at: [Vec3(place.x, 0.075, place.z)], shapes: [.cube(edge: 0.14, bevel: 0.02, segments: 1)])
    }

    /// The floor, core, rim and crust for `rings` rings, in merge order.
    static func geode(rings: Int) throws(MeshError) -> [Mesh] {
        let edge: Double = Double(rings) + 0.5
        return [try plate(edge + 0.20, bottom: -0.16, top: -0.10), try plate(0.44, bottom: -0.08, top: 0.02),
                try ring(inner: edge + 0.05, outer: edge + 0.45, bottom: -0.16, top: 0.10, at: Vec3.zero),
                try ring(inner: edge + 0.50, outer: edge + 0.95, bottom: -0.40, top: -0.06, at: Vec3.zero)]
    }

    /// The band of ring index `ring`.
    static func band(_ ring: Int) throws(MeshError) -> Mesh {
        try Self.ring(inner: Double(ring) + 0.545, outer: Double(ring) + 1.455, bottom: -0.08, top: 0,
                      at: Vec3.zero)
    }

    /// The hexagon of a wanted cell at `place`.
    static func seat(at place: Vec3) throws(MeshError) -> Mesh {
        try ring(inner: 0.32, outer: 0.44, bottom: 0.005, top: 0.05, at: place)
    }

    /// The ridge and its two end triangles for `rings` rings at normal 0 and offset 0, in merge order.
    static func cut(rings: Int) throws(MeshError) -> [Mesh] {
        let root: Double = 3.0.squareRoot()
        let across: Vec3 = (HexLayout.direction(0) + HexLayout.direction(5)) * (1 / root)
        let along: Vec3 = HexLayout.direction(1)
        let distance: Double = 0.5 * root / 2
        let half: Double = Double(rings) + 0.75 - distance / root
        let reach: Double = half - 0.20
        let corners: [(across: Double, along: Double)] = [
            (across: -0.025, along: -reach), (across: 0.025, along: -reach), (across: 0.025, along: reach),
            (across: -0.025, along: reach),
        ]
        var outline: [Vec2] = []
        for corner in corners {
            let point: Vec3 = across * (distance + corner.across) + along * corner.along
            outline.append(Vec2(point.x, -point.z))
        }
        var meshes: [Mesh] = [try slab(outline, at: Vec3.zero, bottom: 0.01, top: 0.16)]
        let mark: [Vec2] = try MeshOutline.polar(radii: [0.26, 0.26, 0.26], samples: 1, from: 5 * Double.pi / 6)
        for side in [half, -half] {
            meshes.append(try slab(mark, at: across * distance + along * side, bottom: 0.105, top: 0.19))
        }
        return meshes
    }

    // MARK: The pieces

    /// The 18 pieces of detail row `row` in the order and with the names of contract §8, each closed.
    static func pieces(row: Int) throws(ProbeFailure) -> [(name: String, mesh: Mesh)] {
        let detail: ProbeDetail = details[row]
        let zero: Vec3 = Vec3.zero
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(ProbeFailure) {
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: ProbeFailure.self, make)
            pieces.append((name: name, mesh: mesh))
        }
        for full in [true, false] {
            try add(full ? "pointed-full" : "pointed-stub") { () throws(MeshError) -> Mesh in
                try stood(try pointed(full: full, bevel: detail.bevel), at: zero, scale: 0.001)
            }
        }
        for full in [true, false] {
            try add(full ? "block-full" : "block-stub") { () throws(MeshError) -> Mesh in
                try stood(try block(full: full, bevel: detail.bevel), at: zero, scale: 0.001)
            }
        }
        try add("ball") { () throws(MeshError) -> Mesh in try ball(at: zero, detail: detail) }
        try add("cube") { () throws(MeshError) -> Mesh in try cube(at: zero) }
        try add("druse") { () throws(MeshError) -> Mesh in
            try stood(try pointed(full: true, bevel: 0), at: zero, scale: 0.0003)
        }
        for (index, name) in ["floor", "core", "rim", "crust"].enumerated() {
            try add(name) { () throws(MeshError) -> Mesh in try geode(rings: 2)[index] }
        }
        try add("seat") { () throws(MeshError) -> Mesh in try seat(at: zero) }
        try add("band") { () throws(MeshError) -> Mesh in try band(0) }
        for (index, name) in ["ridge", "end"].enumerated() {
            try add(name) { () throws(MeshError) -> Mesh in try cut(rings: 2)[index] }
        }
        for (shape, name) in ["disc", "triangle"].enumerated() {
            try add(name) { () throws(MeshError) -> Mesh in
                let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: shape == 0 ? 0.34 : 0.36)
                return try slab(outline, at: zero, bottom: 0.025, top: 0.085)
            }
        }
        try add("star") { () throws(MeshError) -> Mesh in
            try star(outer: 0.38, inner: 0.22, at: zero, bottom: 0.025, top: 0.085)
        }
        return pieces
    }

    // MARK: The rules bound

    /// The places of the cells of ring index `ring`, at height 0.
    static func places(ring: Int) -> [Vec3] {
        let steps: Int = ring + 1
        var places: [Vec3] = []
        for r in -steps...steps {
            for q in -steps...steps {
                let cell: HexCell = HexCell(q: q, r: r)
                if cell.distance == steps { places.append(HexLayout.point(cell, origin: Vec3.zero)) }
            }
        }
        return places
    }

    /// The druse of `detail` for `rings` rings: side by side, then along the side.
    static func druse(rings: Int, detail: ProbeDetail) throws(MeshError) -> [Mesh] {
        let crystal: Mesh = try pointed(full: true, bevel: 0)
        let count: Int = detail.druse / 6
        let scales: [Double] = [0.30, 0.22, 0.26]
        var meshes: [Mesh] = []
        for side in 0..<6 {
            for index in 0..<count {
                let share: Double = (Double(index) + 0.5) / Double(count) * 0.92 + 0.04
                let radius: Double = Double(rings) + 0.5 + 0.725 + (index % 2 == 1 ? 0.09 : -0.09)
                let line: Vec3 = HexLayout.direction(side) * (1 - share) + HexLayout.direction(side + 1) * share
                let place: Vec3 = line * radius + Vec3(0, -0.06, 0)
                meshes.append(try stood(crystal, at: place, scale: scales[(index + side) % 3] * 0.001))
            }
        }
        return meshes
    }

    /// The 12 parts of the rules bound on detail row `row`, in scene order, each closed.
    static func rulesBound(row: Int) throws(ProbeFailure) -> [Mesh] {
        let detail: ProbeDetail = details[row]
        var parts: [Mesh] = []
        func add(_ name: String, _ make: () throws(MeshError) -> [Mesh]) throws(ProbeFailure) {
            parts.append(try SceneMeshBuild.closed(name, as: ProbeFailure.self) { () throws(MeshError) -> Mesh in
                try Mesh.merged(try make())
            })
        }
        try add("geode 0") { () throws(MeshError) -> [Mesh] in try geode(rings: rings) }
        try add("druse 0") { () throws(MeshError) -> [Mesh] in try druse(rings: rings, detail: detail) }
        try add("seats 0") { () throws(MeshError) -> [Mesh] in
            var seats: [Mesh] = []
            for ring in 0..<rings { for place in places(ring: ring) { seats.append(try seat(at: place)) } }
            return seats
        }
        for ring in 0..<rings {
            try add("shell \(ring)") { () throws(MeshError) -> [Mesh] in
                let place: Vec3 = HexLayout.direction(0) * (Double(ring) + 2.0 / 3) + HexLayout.direction(1) * (2.0 / 3)
                return [try band(ring), try cube(at: place)]
            }
        }
        for ring in 0..<rings {
            try add("crystals \(ring)") { () throws(MeshError) -> [Mesh] in
                let crystal: Mesh = try pointed(full: true, bevel: detail.bevel)
                var crystals: [Mesh] = []
                for place in places(ring: ring) {
                    crystals.append(try stood(crystal, at: place + Vec3(0, 0.005, 0), scale: 0.001))
                }
                return crystals
            }
        }
        try add("cut 0") { () throws(MeshError) -> [Mesh] in try cut(rings: rings) }
        try add("verdict 0") { () throws(MeshError) -> [Mesh] in
            [try star(outer: 0.38, inner: 0.22, at: Vec3.zero, bottom: 0.025, top: 0.085)]
        }
        try add("fault 0") { () throws(MeshError) -> [Mesh] in
            [try star(outer: 0.45, inner: 0.30, at: HexLayout.direction(0), bottom: 0.005, top: 0.06)]
        }
        return parts
    }
}
