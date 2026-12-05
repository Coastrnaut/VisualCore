// SceneMeshTextTests.swift — feature R03-G05-04 T-R03G0504-003 (research D8): the lifted mesh and batch-plan error
// texts, the report's first line, the enclosing sphere of several meshes and the laid-flat mesh.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Test func meshErrorSummaryNamesEachCase() {
    let budget: MeshBudget = MeshBudget(maxVertices: 8, maxIndices: 12)
    let over: MeshError = MeshError.budget(vertices: 9, indices: 30, budget: budget)
    #expect(over.summary == "mesh budget exceeded: 9 vertices, 30 indices")
    let input: MeshError = MeshError.invalidInput("outline has no area")
    #expect(input.summary == "outline has no area")
}

@Test func batchPlanErrorSummaryNamesEachCase() {
    let invalid: BatchPlanError = BatchPlanError.invalidBudget("tier 5 outside 0…3")
    #expect(invalid.summary == "invalid budget: tier 5 outside 0…3")
    let unknown: BatchPlanError = BatchPlanError.unknownBudget(family: RenderFamily.chromaticLogic, tier: 2)
    #expect(unknown.summary == "no budget for Chromatic logic tier 2")
    let item: BatchPlanError = BatchPlanError.invalidItem(item: 4, reason: "empty mesh")
    #expect(item.summary == "draw item 4: empty mesh")
    let cap: BatchPlanError = BatchPlanError.cap(0)
    #expect(cap.summary == "renderer cap 0")
    let over: BatchPlanError = BatchPlanError.overBudget(family: RenderFamily.chromaticLogic, tier: 3,
                                                         quantity: "vertices", value: 9_001, limit: 9_000)
    #expect(over.summary == "tier 3 vertices 9001 above 9000")
}

@Test func reportFirstLineIsTheFirstProblemOrTheSummary() {
    let valid: MeshReport = Mesh.cube().validate(requireClosed: true)
    #expect(valid.isValid)
    #expect(!valid.description.contains("\n"))
    #expect(valid.firstLine == valid.description)
    #expect(valid.firstLine.hasPrefix("summary: "))

    let summary: MeshSummary = MeshSummary(vertices: 3, triangles: 1, boundaryEdges: 3, isClosed: false,
                                           boundsMin: nil, boundsMax: nil, volume: nil)
    let problems: [MeshProblem] = [MeshProblem(kind: MeshProblem.Kind.degenerateTriangle, triangle: 2),
                                   MeshProblem(kind: MeshProblem.Kind.boundaryEdge, edge: [0, 1])]
    let multi: MeshReport = MeshReport(problems: problems, moreProblems: 0, summary: summary)
    #expect(multi.description.contains("\n"))
    #expect(multi.firstLine == "degenerateTriangle triangle 2")

    let empty: MeshReport = MeshReport(problems: [], moreProblems: 0, summary: summary)
    #expect(empty.firstLine == empty.description)
    #expect(empty.firstLine.hasPrefix("summary: 3 vertices, 1 triangles"))
}

/// The enclosing sphere computed independently: one min/max pass, the box midpoint, the largest distance.
private func referenceSphere(_ meshes: [Mesh]) -> (centre: Vec3, radius: Double) {
    var points: [Vec3] = []
    for mesh in meshes { points.append(contentsOf: mesh.positions) }
    guard let first: Vec3 = points.first else { return (Vec3(0, 0, 0), 0) }
    var lo: Vec3 = first
    var hi: Vec3 = first
    for p in points {
        lo = Vec3(Swift.min(lo.x, p.x), Swift.min(lo.y, p.y), Swift.min(lo.z, p.z))
        hi = Vec3(Swift.max(hi.x, p.x), Swift.max(hi.y, p.y), Swift.max(hi.z, p.z))
    }
    let centre: Vec3 = Vec3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2)
    var radius: Double = 0
    for p in points { radius = Swift.max(radius, (p - centre).length) }
    return (centre, radius)
}

@Test func sphereEnclosingOneMesh() {
    let cube: Mesh = Mesh.cube()
    let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: [cube])
    let expected: (centre: Vec3, radius: Double) = referenceSphere([cube])
    #expect(sphere.centre == expected.centre && sphere.radius == expected.radius)
    #expect(sphere.radius > 0)
    for p in cube.positions { #expect((p - sphere.centre).length <= sphere.radius) }
}

@Test func sphereEnclosingSeveralMeshes() {
    let a: Mesh = Mesh.cube().translated(by: Vec3(3, 0, -1))
    let b: Mesh = Mesh.uvSphere(segments: 12, rings: 6).translated(by: Vec3(-2, 1.5, 0.25))
    let c: Mesh = Mesh.plane(subdivisions: 3)
    let meshes: [Mesh] = [a, b, c]
    let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
    let expected: (centre: Vec3, radius: Double) = referenceSphere(meshes)
    #expect(sphere.centre == expected.centre && sphere.radius == expected.radius)
    for mesh in meshes {
        for p in mesh.positions { #expect((p - sphere.centre).length <= sphere.radius) }
    }
}

@Test func sphereEnclosingNothingIsTheOrigin() {
    let none: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: [])
    #expect(none.centre == Vec3(0, 0, 0) && none.radius == 0)
    let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
    let hollow: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: [empty, empty])
    #expect(hollow.centre == Vec3(0, 0, 0) && hollow.radius == 0)
}

@Test func laidFlatKeepsAClosedExtrusionValid() throws {
    let outline: [Vec2] = [Vec2(0, 0), Vec2(1, 0), Vec2(0, 1)]
    let prism: Mesh = try Mesh.extrusion(outline: outline, depth: 0.5, caps: true)
    let flat: Mesh = prism.laidFlat()
    let before: MeshReport = prism.validate(requireClosed: true)
    let after: MeshReport = flat.validate(requireClosed: true)
    #expect(before.isValid)
    #expect(after.isValid && after.problems.isEmpty && after.summary.isClosed)
    let volumeBefore: Double = try #require(before.summary.volume)
    let volumeAfter: Double = try #require(after.summary.volume)
    #expect(volumeAfter > 0 && abs(volumeAfter - volumeBefore) <= 1e-12)
    #expect(flat.indices == prism.indices && flat.uvs == prism.uvs)
    for k in 0..<prism.positions.count {
        let p: Vec3 = prism.positions[k]
        let n: Vec3 = prism.normals[k]
        #expect(flat.positions[k] == Vec3(p.x, p.z, -p.y))
        #expect(flat.normals[k] == Vec3(n.x, n.z, -n.y))
    }
    // The outline's corner (0, 1) on either cap lies at world z = −1 once laid flat.
    var corner: Int = 0
    for p in flat.positions where p.x == 0 && p.z == -1 { corner += 1 }
    #expect(corner > 0)
}

@Test func laidFlatFourTimesIsTheOriginal() throws {
    let outline: [Vec2] = [Vec2(0, 0), Vec2(1, 0), Vec2(0, 1)]
    let prism: Mesh = try Mesh.extrusion(outline: outline, depth: 0.5, caps: true)
    var turned: Mesh = prism
    for _ in 0..<4 { turned = turned.laidFlat() }
    #expect(turned == prism)
    #expect(turned.positions == prism.positions && turned.normals == prism.normals)
}
