// PhotonOrchardSceneProbeTests — feature R03-G17-04 T-R03G1704-009 (lead; drafted by agent E1) (FR-R03G1704-010;
// research D2, D4, D6; contract specs/r03-g17-04-procedural-geometry-scene-compiler/contracts/scene.md §3; spec
// §Model predictions, Pieces; checklist CHK002, CHK012, CHK015, CHK029). A non-failing probe: it asserts nothing and
// only prints PROBE lines; a thrown error is printed as `PROBE error <text>`.
//
// Phase 1 (before the scene compiler is installed): the 13 pieces and the 17 rules-bound parts, built from the shared
// VisualCoreScenes builders only (`MeshOutline.polar`, `MeshOutline.hueGlyph`, `Mesh.flatPrism`, `bevelledBox`,
// `sphere`, `dialMark`, `tube`, `sectorRing`, `CubicBezierChain`, `merged`) on synthetic placements, with synthetic
// tube points of 0, 1 and 8 bends at research D4's spacing. Lines, per detail row k = 0 … 3:
//   PROBE piece row=<k> ground=<v>/<t> leaf=… lantern=… prism-body=… pointer-sphere=… pointer-cube=…
//         crystal=… badge-min=… badge-max=… tube-p0=… tube-p1=… tube-p8=… crown=…
//   PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=17 largest=<v>
// Every piece and part is validated closed (`SceneMeshBuild.closed`); one that is not prints `PROBE error piece
// row=<k> <part>: <reason>` or `PROBE error rules_bound row=<k> <part>: <reason>`.
//
// REMOVE AT T-R03G1704-023: the fileprivate helpers below (`ProbeDetail`, `probeRows`, `ProbeMeshFailure`, `ProbeBend`
// and every `probe…` builder) are a phase-1 copy of the compiler's part builders; phase 2 goes through
// `PhotonOrchardSceneCompiler.pieceMeshes(row:)` and `rulesBoundParts(row:)` instead. Their names are not on the frozen
// name list, so they do not clash when the compiler's file joins the module.
import Testing
import VisualCoreMath
import VisualCoreScenes

/// One detail row of research D6 (phase-1 copy; remove at T-023). Cost: O(1).
fileprivate struct ProbeDetail {
    /// Bevel segments of the lantern and the pinned pointer cube.
    let bevelSegments: Int
    /// Sphere segments of the turnable pointer and the glyph marks.
    let sphereSegments: Int
    /// Sides of every beam tube.
    let tubeSides: Int
    /// Elbow samples K per prism bend.
    let elbowSamples: Int
    /// Arc steps of every crown sector.
    let crownSteps: Int
}

/// The four detail rows of research D6, tiers 0 … 3 (phase-1 copy; remove at T-023).
fileprivate let probeRows: [ProbeDetail] = [
    ProbeDetail(bevelSegments: 3, sphereSegments: 6, tubeSides: 10, elbowSamples: 8, crownSteps: 3),
    ProbeDetail(bevelSegments: 2, sphereSegments: 5, tubeSides: 8, elbowSamples: 6, crownSteps: 2),
    ProbeDetail(bevelSegments: 2, sphereSegments: 4, tubeSides: 6, elbowSamples: 4, crownSteps: 2),
    ProbeDetail(bevelSegments: 1, sphereSegments: 3, tubeSides: 4, elbowSamples: 2, crownSteps: 1),
]

/// The probe's build failure: the piece or part name and the one-line reason (phase-1 copy; remove at T-023).
fileprivate struct ProbeMeshFailure: SceneMeshFailure {
    /// The piece or part that failed.
    let part: String
    /// The build error's summary or the validation report's first line.
    let reason: String

    /// The failure of `part` for `reason`. Cost: O(1).
    static func mesh(part: String, reason: String) -> ProbeMeshFailure {
        ProbeMeshFailure(part: part, reason: reason)
    }
}

/// One bend of a synthetic tube: the prism centre, incoming and outgoing axes (phase-1 copy; remove at T-023).
fileprivate struct ProbeBend {
    /// The bent prism's world centre.
    let centre: Vec3
    /// The axis the beam arrives along.
    let incoming: LatticeAxis
    /// The axis the beam leaves along.
    let outgoing: LatticeAxis
}

/// The world height of a layer-0 cell centre (research D1).
fileprivate let probeLayerLift: Double = 0.70
/// The distance of a tube's end from an object cell's centre (research D4).
fileprivate let probeFace: Double = 0.30
/// The distance of a bend's inner Bézier control points from the prism centre (research D4).
fileprivate let probeElbowInset: Double = 0.10
/// The height of an emitter badge's centre above the cell centre.
fileprivate let probeEmitterBadgeLift: Double = 0.27
/// The height of a fruit badge's centre above the cell centre.
fileprivate let probeFruitBadgeLift: Double = 0.30

/// The world unit vector of lattice axis `axis` (research D1): lattice x → world x, y → world −z, z → world up.
/// Cost: O(1). Deterministic.
fileprivate func probeAxisVector(_ axis: LatticeAxis) -> Vec3 {
    switch axis {
    case .plusX: return Vec3(1, 0, 0)
    case .plusY: return Vec3(0, 0, -1)
    case .plusZ: return Vec3(0, 1, 0)
    case .minusX: return Vec3(-1, 0, 0)
    case .minusY: return Vec3(0, 0, 1)
    case .minusZ: return Vec3(0, -1, 0)
    }
}

/// The ground slab of a lattice of `size`: the counter-clockwise rectangle ±(s_x ÷ 2 + 0.30), ±(s_y ÷ 2 + 0.30),
/// depth 0.10, centred at (0, 0.05, 0). Cost: O(1). - Throws: `MeshError`.
fileprivate func probeGround(size: GridPoint) throws(MeshError) -> Mesh {
    let halfX: Double = Double(size.x) / 2 + 0.30
    let halfZ: Double = Double(size.y) / 2 + 0.30
    let outline: [Vec2] = [Vec2(-halfX, -halfZ), Vec2(halfX, -halfZ), Vec2(halfX, halfZ), Vec2(-halfX, halfZ)]
    return try Mesh.flatPrism(outline: outline, depth: 0.10, centre: Vec3(0, 0.05, 0))
}

/// One leaf tuft on `centre`: `flatPrism(outline: polar(radii: [0.40, 0.18] × 5, samples: 1, from: π/2), depth:
/// 0.30)`. Cost: O(10). - Throws: `MeshError`.
fileprivate func probeLeaf(centre: Vec3) throws(MeshError) -> Mesh {
    var radii: [Double] = []
    for _ in 0..<5 {
        radii.append(0.40)
        radii.append(0.18)
    }
    let outline: [Vec2] = try MeshOutline.polar(radii: radii, samples: 1, from: Double.pi / 2)
    return try Mesh.flatPrism(outline: outline, depth: 0.30, centre: centre)
}

/// An emitter's lantern on `centre`: `Mesh.bevelledBox` (edge 0.44, bevel 0.08, the row's bevel segments) moved to
/// the centre. Cost: O(bevel segments²). - Throws: `MeshError`.
fileprivate func probeLantern(centre: Vec3, detail: ProbeDetail) throws(MeshError) -> Mesh {
    let box: Mesh = try Mesh.bevelledBox(size: Vec3(0.44, 0.44, 0.44), radius: 0.08, segments: detail.bevelSegments)
    return box.translated(by: centre)
}

/// The hue badge of `hue` `lift` above `centre`: the flat prism of `MeshOutline.hueGlyph(HueStep(wrapping:
/// hue).glyph, circumradius: 0.16)` (depth 0.04), then `marks` spheres of radius 0.03 at x = centre x + (m − (marks
/// − 1) ÷ 2) · 0.09 on top (gap 0.01). Not merged. Cost: O(marks · sphere segments²). - Throws: `MeshError`.
fileprivate func probeBadge(centre: Vec3, lift: Double, hue: Int, detail: ProbeDetail) throws(MeshError) -> [Mesh] {
    let glyph: HueGlyph = HueStep(wrapping: hue).glyph
    let outline: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: 0.16)
    var meshes: [Mesh] = [try Mesh.flatPrism(outline: outline, depth: 0.04,
                                             centre: Vec3(centre.x, centre.y + lift, centre.z))]
    let markY: Double = centre.y + lift + 0.04 / 2 + 0.01 + 0.03
    for m in 0..<glyph.marks {
        let x: Double = centre.x + (Double(m) - Double(glyph.marks - 1) / 2) * 0.09
        meshes.append(try Mesh.sphere(centre: Vec3(x, markY, centre.z), radius: 0.03,
                                      segments: detail.sphereSegments))
    }
    return meshes
}

/// A prism's glass body on `centre`: `flatPrism(outline: polar(radii: [0.30] × 3, samples: 1, from: π/2), depth:
/// 0.50)`. Cost: O(1). - Throws: `MeshError`.
fileprivate func probePrismBody(centre: Vec3) throws(MeshError) -> Mesh {
    let outline: [Vec2] = try MeshOutline.polar(radii: [0.30, 0.30, 0.30], samples: 1, from: Double.pi / 2)
    return try Mesh.flatPrism(outline: outline, depth: 0.50, centre: centre)
}

/// A prism's pointer at `centre`: `Mesh.dialMark` (a sphere of radius 0.07 when `adjustable`, else a cube of edge
/// 0.13 and bevel 0.03). Cost: O(sphere or bevel segments²). - Throws: `MeshError`.
fileprivate func probePointer(at centre: Vec3, adjustable: Bool, detail: ProbeDetail) throws(MeshError) -> Mesh {
    try Mesh.dialMark(at: centre, adjustable: adjustable, radius: 0.07, cubeSize: 0.13, cubeBevel: 0.03,
                      sphereSegments: detail.sphereSegments, bevelSegments: detail.bevelSegments)
}

/// A pinned prism on `centre` facing `axis`: its body and its cube pointer at centre + 0.40 · axis, merged.
/// Cost: O(bevel segments²). - Throws: `MeshError`.
fileprivate func probePinnedPrism(centre: Vec3, axis: LatticeAxis, detail: ProbeDetail) throws(MeshError) -> Mesh {
    let body: Mesh = try probePrismBody(centre: centre)
    let pointer: Mesh = try probePointer(at: centre + probeAxisVector(axis) * 0.40, adjustable: false, detail: detail)
    return try Mesh.merged([body, pointer])
}

/// A fruit's crystal on `centre`: `Mesh.sphere(radius: 0.24, segments: 3)` on every row. Cost: O(1).
/// - Throws: `MeshError`.
fileprivate func probeCrystal(centre: Vec3) throws(MeshError) -> Mesh {
    try Mesh.sphere(centre: centre, radius: 0.24, segments: 3)
}

/// A beam's tube through `points`: `Mesh.tube(radius: 0.05, sides: the row's tube sides, caps: true, closed:
/// false)`. Cost: O(points · sides). - Throws: `MeshError`.
fileprivate func probeTube(_ points: [Vec3], detail: ProbeDetail) throws(MeshError) -> Mesh {
    try Mesh.tube(path: points, radius: 0.05, sides: detail.tubeSides, caps: true, closed: false)
}

/// A full crown around the fruit cell centre `centre`: `Mesh.sectorRing` of 6 sectors 0.14 tall at centre − (0,
/// 0.07, 0), inner 0.30, outer 0.36, share 0.6, first spoke 0. Cost: O(6 · crown steps). - Throws: `MeshError`.
fileprivate func probeCrown(centre: Vec3, detail: ProbeDetail) throws(MeshError) -> Mesh {
    try Mesh.sectorRing(around: Vec3(centre.x, centre.y - 0.07, centre.z), inner: 0.30, outer: 0.36,
                        heights: Array(repeating: 0.14, count: 6), share: 0.6, firstSpoke: 0,
                        steps: detail.crownSteps)
}

/// The points of a tube from `start` through `bends` to `end` (research D4): per bend P − 0.30 a, the K − 1 points
/// `position(segment: 0, t: q ÷ K)` of the `CubicBezierChain` P − 0.30 a, P − 0.10 a, P + 0.10 b, P + 0.30 b, then
/// P + 0.30 b (K = `elbowSamples`). Cost: O(bends · K). Deterministic.
fileprivate func probeChainPoints(start: Vec3, bends: [ProbeBend], end: Vec3, elbowSamples: Int) -> [Vec3] {
    var points: [Vec3] = [start]
    for bend in bends {
        let a: Vec3 = probeAxisVector(bend.incoming)
        let b: Vec3 = probeAxisVector(bend.outgoing)
        let b0: Vec3 = bend.centre - a * probeFace
        let b3: Vec3 = bend.centre + b * probeFace
        points.append(b0)
        let controls: [Vec3] = [b0, bend.centre - a * probeElbowInset, bend.centre + b * probeElbowInset, b3]
        if let elbow = try? CubicBezierChain(points: controls, closed: false) {
            for q in 1..<max(elbowSamples, 1) {
                points.append(elbow.position(segment: 0, t: Double(q) / Double(elbowSamples)))
            }
        }
        points.append(b3)
    }
    points.append(end)
    return points
}

/// The tube points of a synthetic staircase chain with `bends` bends: from an emitter at the origin along +x, a
/// prism one pitch on at every step turning +x to +z (world up) and back, the end at the face of an object one pitch
/// past the last prism (m = 2 + bends · (K + 1) points). Cost: O(bends · K). Deterministic.
fileprivate func probeStaircasePoints(bends: Int, detail: ProbeDetail) -> [Vec3] {
    var cell: Vec3 = Vec3(0, 0, 0)
    var heading: LatticeAxis = .plusX
    let start: Vec3 = cell + probeAxisVector(heading) * probeFace
    var turns: [ProbeBend] = []
    for _ in 0..<max(bends, 0) {
        cell = cell + probeAxisVector(heading)
        let turned: LatticeAxis = heading == .plusX ? .plusZ : .plusX
        turns.append(ProbeBend(centre: cell, incoming: heading, outgoing: turned))
        heading = turned
    }
    cell = cell + probeAxisVector(heading)
    return probeChainPoints(start: start, bends: turns, end: cell - probeAxisVector(heading) * probeFace,
                            elbowSamples: detail.elbowSamples)
}

/// The closed mesh `make` builds, validated under `name` (`SceneMeshBuild.closed`). Cost: the build plus one
/// validation pass. - Throws: `ProbeMeshFailure` naming `name`.
fileprivate func probeClosed(_ name: String,
                             _ make: () throws(MeshError) -> Mesh) throws(ProbeMeshFailure) -> (String, Mesh) {
    (name, try SceneMeshBuild.closed(name, as: ProbeMeshFailure.self, make))
}

/// The 13 pieces of the `PROBE piece` line for `detail`, in its field order: ground, leaf, lantern, prism-body,
/// pointer-sphere, pointer-cube, crystal, badge-min (hue 3: triangle, 1 mark), badge-max (hue 2: circle, 3 marks),
/// tube-p0, tube-p1, tube-p8 and crown, each validated closed. Cost: O(the pieces). - Throws: `ProbeMeshFailure`.
fileprivate func probePieces(_ detail: ProbeDetail) throws(ProbeMeshFailure) -> [(String, Mesh)] {
    let origin: Vec3 = Vec3(0, probeLayerLift, 0)
    var pieces: [(String, Mesh)] = []
    pieces.append(try probeClosed("ground") { () throws(MeshError) -> Mesh in
        try probeGround(size: GridPoint(x: 1, y: 1, z: 1))
    })
    pieces.append(try probeClosed("leaf") { () throws(MeshError) -> Mesh in try probeLeaf(centre: origin) })
    pieces.append(try probeClosed("lantern") { () throws(MeshError) -> Mesh in
        try probeLantern(centre: origin, detail: detail)
    })
    pieces.append(try probeClosed("prism-body") { () throws(MeshError) -> Mesh in
        try probePrismBody(centre: origin)
    })
    pieces.append(try probeClosed("pointer-sphere") { () throws(MeshError) -> Mesh in
        try probePointer(at: origin, adjustable: true, detail: detail)
    })
    pieces.append(try probeClosed("pointer-cube") { () throws(MeshError) -> Mesh in
        try probePointer(at: origin, adjustable: false, detail: detail)
    })
    pieces.append(try probeClosed("crystal") { () throws(MeshError) -> Mesh in try probeCrystal(centre: origin) })
    pieces.append(try probeClosed("badge-min") { () throws(MeshError) -> Mesh in
        try Mesh.merged(probeBadge(centre: origin, lift: probeEmitterBadgeLift, hue: 3, detail: detail))
    })
    pieces.append(try probeClosed("badge-max") { () throws(MeshError) -> Mesh in
        try Mesh.merged(probeBadge(centre: origin, lift: probeEmitterBadgeLift, hue: 2, detail: detail))
    })
    for bends in [0, 1, 8] {
        let points: [Vec3] = probeStaircasePoints(bends: bends, detail: detail)
        pieces.append(try probeClosed("tube-p\(bends)") { () throws(MeshError) -> Mesh in
            try probeTube(points, detail: detail)
        })
    }
    pieces.append(try probeClosed("crown") { () throws(MeshError) -> Mesh in
        try probeCrown(centre: origin, detail: detail)
    })
    return pieces
}

/// The 17 parts of the rules bound for `detail` (contract §3, spec.md:201–204): ground (5 × 5 lattice), foliage (16
/// leaves), emitters (4, every badge a circle with 3 marks), 8 prisms with the cube pointer, fruits (6, the same
/// badge), 4 beams each bending at 8 prisms and flares (6 full crowns), each validated closed as "<kind> <index>".
/// Cost: O(the rules bound). - Throws: `ProbeMeshFailure`.
fileprivate func probeRulesBound(_ detail: ProbeDetail) throws(ProbeMeshFailure) -> [(String, Mesh)] {
    let maxHue: Int = 2
    var parts: [(String, Mesh)] = []
    parts.append(try probeClosed("ground 0") { () throws(MeshError) -> Mesh in
        try probeGround(size: GridPoint(x: 5, y: 5, z: 5))
    })
    parts.append(try probeClosed("foliage 0") { () throws(MeshError) -> Mesh in
        var meshes: [Mesh] = []
        for leaf in 0..<16 {
            meshes.append(try probeLeaf(centre: Vec3(Double(leaf % 4), probeLayerLift, Double(leaf / 4))))
        }
        return try Mesh.merged(meshes)
    })
    parts.append(try probeClosed("emitters 0") { () throws(MeshError) -> Mesh in
        var meshes: [Mesh] = []
        for emitter in 0..<4 {
            let centre: Vec3 = Vec3(Double(emitter), probeLayerLift, 0)
            meshes.append(try probeLantern(centre: centre, detail: detail))
            meshes += try probeBadge(centre: centre, lift: probeEmitterBadgeLift, hue: maxHue, detail: detail)
        }
        return try Mesh.merged(meshes)
    })
    for prism in 0..<8 {
        parts.append(try probeClosed("prism \(prism)") { () throws(MeshError) -> Mesh in
            try probePinnedPrism(centre: Vec3(0, probeLayerLift, 0), axis: .plusX, detail: detail)
        })
    }
    parts.append(try probeClosed("fruits 0") { () throws(MeshError) -> Mesh in
        var meshes: [Mesh] = []
        for fruit in 0..<6 {
            let centre: Vec3 = Vec3(Double(fruit), probeLayerLift, 0)
            meshes.append(try probeCrystal(centre: centre))
            meshes += try probeBadge(centre: centre, lift: probeFruitBadgeLift, hue: maxHue, detail: detail)
        }
        return try Mesh.merged(meshes)
    })
    let tube: [Vec3] = probeStaircasePoints(bends: 8, detail: detail)
    for beam in 0..<4 {
        parts.append(try probeClosed("beam \(beam)") { () throws(MeshError) -> Mesh in
            try probeTube(tube, detail: detail)
        })
    }
    parts.append(try probeClosed("flares 0") { () throws(MeshError) -> Mesh in
        var meshes: [Mesh] = []
        for fruit in 0..<6 {
            meshes.append(try probeCrown(centre: Vec3(Double(fruit), probeLayerLift, 0), detail: detail))
        }
        return try Mesh.merged(meshes)
    })
    return parts
}

/// The probe of the Photon Orchard scene (non-failing; see the file header).
@Suite("PhotonOrchardSceneProbeTests")
struct PhotonOrchardSceneProbeTests {
    /// "<vertices>/<triangles>" of `mesh`. Cost: O(1).
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count)/\(mesh.triangleCount)"
    }

    /// Prints the 13 pieces and the 17-part rules bound per detail row (phase 1, shared builders); never fails.
    @Test func piecesAndRulesBound() {
        for (row, detail) in probeRows.enumerated() {
            do throws(ProbeMeshFailure) {
                var line: String = "PROBE piece row=\(row)"
                for (name, mesh) in try probePieces(detail) { line += " \(name)=\(Self.counts(mesh))" }
                print(line)
            } catch {
                print("PROBE error piece row=\(row) \(error.part): \(error.reason)")
            }
            do throws(ProbeMeshFailure) {
                let parts: [(String, Mesh)] = try probeRulesBound(detail)
                var vertices: Int = 0
                var triangles: Int = 0
                var largest: Int = 0
                for (_, mesh) in parts {
                    vertices += mesh.positions.count
                    triangles += mesh.triangleCount
                    largest = max(largest, mesh.positions.count)
                }
                print("PROBE rules_bound row=\(row) vertices=\(vertices) triangles=\(triangles) parts=\(parts.count) "
                      + "largest=\(largest)")
            } catch {
                print("PROBE error rules_bound row=\(row) \(error.part): \(error.reason)")
            }
        }
    }
}
