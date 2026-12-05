// SceneMeshBuildTests.swift — feature R03-G06-04 T-R03G0604-003 (research D10): the lifted scene-part build
// (`SceneMeshBuild.meshed` and `closed` through `SceneMeshFailure`), the annular-sector outline and the flat prism.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// A scene error like the games' own: its case satisfies the protocol requirement as written.
private enum ProbeSceneError: SceneMeshFailure, Equatable {
    case mesh(part: String, reason: String)
}

/// The failure `body` throws, or nil when it returns.
private func failure(_ body: () throws(ProbeSceneError) -> Mesh) -> ProbeSceneError? {
    do {
        _ = try body()
        return nil
    } catch {
        return error
    }
}

/// The mesh error `body` throws, or nil when it returns.
private func meshFailure<T>(_ body: () throws(MeshError) -> T) -> MeshError? {
    do {
        _ = try body()
        return nil
    } catch {
        return error
    }
}

/// Twice the signed area of `points` (shoelace); positive for a counter-clockwise outline.
private func doubledArea(_ points: [Vec2]) -> Double {
    var sum: Double = 0
    for k in 0..<points.count { sum += points[k].cross(points[(k + 1) % points.count]) }
    return sum
}

@Test func meshedReturnsTheMeshAndMapsABudgetErrorToItsSummary() throws {
    let cube: Mesh = try SceneMeshBuild.meshed("cube", as: ProbeSceneError.self) { () throws(MeshError) -> Mesh in
        Mesh.cube()
    }
    #expect(cube == Mesh.cube())

    let tiny: MeshBudget = MeshBudget(maxVertices: 4, maxIndices: 6)
    let triangle: [Vec2] = [Vec2(0, 0), Vec2(1, 0), Vec2(0, 1)]
    let direct: MeshError? = meshFailure { () throws(MeshError) -> Mesh in
        try Mesh.extrusion(outline: triangle, depth: 1, caps: true, budget: tiny)
    }
    guard case .budget? = direct, let direct else {
        Issue.record("the tiny budget did not refuse the extrusion")
        return
    }
    let mapped: ProbeSceneError? = failure { () throws(ProbeSceneError) -> Mesh in
        try SceneMeshBuild.meshed("prism", as: ProbeSceneError.self) { () throws(MeshError) -> Mesh in
            try Mesh.extrusion(outline: triangle, depth: 1, caps: true, budget: tiny)
        }
    }
    #expect(mapped == .mesh(part: "prism", reason: direct.summary))
    #expect(direct.summary.hasPrefix("mesh budget exceeded: "))

    let invalid: ProbeSceneError? = failure { () throws(ProbeSceneError) -> Mesh in
        try SceneMeshBuild.closed("ball", as: ProbeSceneError.self) { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: Vec3(0, 0, 0), radius: -1, segments: 4)
        }
    }
    #expect(invalid == .mesh(part: "ball", reason: "sphere radius must be finite and positive"))
}

@Test func closedRefusesAnOpenMeshWithTheReportsFirstLineAndPassesASphere() throws {
    let sheet: Mesh = Mesh.plane()
    let report: MeshReport = sheet.validate(requireClosed: true)
    #expect(!report.isValid)
    let refused: ProbeSceneError? = failure { () throws(ProbeSceneError) -> Mesh in
        try SceneMeshBuild.closed("sheet", as: ProbeSceneError.self) { () throws(MeshError) -> Mesh in sheet }
    }
    #expect(refused == .mesh(part: "sheet", reason: report.firstLine))

    let built: Mesh = try SceneMeshBuild.closed("ball", as: ProbeSceneError.self) { () throws(MeshError) -> Mesh in
        try Mesh.sphere(centre: Vec3(1, 2, 3), radius: 0.5, segments: 6)
    }
    let sphere: Mesh = try Mesh.sphere(centre: Vec3(1, 2, 3), radius: 0.5, segments: 6)
    #expect(built == sphere)
    #expect(built.validate(requireClosed: true).isValid)
}

@Test func annularSectorLaysOutOuterThenInnerCounterClockwise() throws {
    let inner: Double = 0.6, outer: Double = 1.25, from: Double = 0.3, to: Double = 1.9
    for steps in [1, 2, 7, 24] {
        let points: [Vec2] = try MeshOutline.annularSector(inner: inner, outer: outer, from: from, to: to,
                                                            steps: steps)
        #expect(points.count == 2 * steps + 2, "steps \(steps)")
        #expect(points[0] == Vec2(outer * cos(from), outer * sin(from)))
        #expect(points[points.count - 1] == Vec2(inner * cos(from), inner * sin(from)))
        #expect(doubledArea(points) > 0, "counter-clockwise, steps \(steps)")
        for k in 0...steps { #expect(abs(points[k].length - outer) < 1e-12) }
        for k in (steps + 1)..<points.count { #expect(abs(points[k].length - inner) < 1e-12) }
        for k in 0...steps {
            let angle: Double = from + (to - from) * Double(k) / Double(steps)
            #expect(points[k] == Vec2(outer * cos(angle), outer * sin(angle)))
            #expect(points[2 * steps + 1 - k] == Vec2(inner * cos(angle), inner * sin(angle)))
        }
    }
}

@Test func annularSectorWithZeroInnerRadiusIsAPieSlice() throws {
    let points: [Vec2] = try MeshOutline.annularSector(inner: 0, outer: 2, from: -0.5, to: 0.5, steps: 5)
    #expect(points.count == 5 + 2)
    #expect(points[0] == Vec2(2 * cos(-0.5), 2 * sin(-0.5)))
    #expect(points[points.count - 1] == Vec2(0, 0))
    #expect(doubledArea(points) > 0)
    for k in 0...5 { #expect(abs(points[k].length - 2) < 1e-12) }
    let slice: Mesh = try Mesh.flatPrism(outline: points, depth: 0.25, centre: Vec3(0, 1, 0))
    #expect(slice.validate(requireClosed: true).isValid)
}

@Test func annularSectorRefusesEachInvalidInput() {
    let radii: MeshError = .invalidInput("sector radii must be finite with 0 <= inner < outer")
    let finite: MeshError = .invalidInput("sector angles must be finite")
    let span: MeshError = .invalidInput("sector angles must satisfy 0 < to - from <= 2 pi")
    let count: MeshError = .invalidInput("a sector needs at least 1 step")
    let cases: [(Double, Double, Double, Double, Int, MeshError)] = [
        (-0.1, 1, 0, 1, 4, radii), (1, 1, 0, 1, 4, radii), (2, 1, 0, 1, 4, radii),
        (Double.nan, 1, 0, 1, 4, radii), (0, Double.infinity, 0, 1, 4, radii),
        (0.5, 1, Double.nan, 1, 4, finite), (0.5, 1, 0, Double.infinity, 4, finite),
        (0.5, 1, 1, 1, 4, span), (0.5, 1, 1, 0, 4, span), (0.5, 1, 0, 2 * Double.pi + 1e-9, 4, span),
        (0.5, 1, 0, 1, 0, count), (0.5, 1, 0, 1, -3, count)
    ]
    for (index, item) in cases.enumerated() {
        let thrown: MeshError? = meshFailure { () throws(MeshError) -> [Vec2] in
            try MeshOutline.annularSector(inner: item.0, outer: item.1, from: item.2, to: item.3, steps: item.4)
        }
        #expect(thrown == item.5, "case \(index)")
    }
    let full: [Vec2]? = try? MeshOutline.annularSector(inner: 0.5, outer: 1, from: 0, to: 2 * Double.pi, steps: 8)
    #expect(full?.count == 18, "a full turn is accepted")
}

@Test func flatPrismOfASectorIsClosedAndEqualsTheThreeSteps() throws {
    let outline: [Vec2] = try MeshOutline.annularSector(inner: 0.8, outer: 1.1, from: 0.1, to: 0.9, steps: 6)
    let depth: Double = 0.3
    let centre: Vec3 = Vec3(0.25, -0.5, 2)
    let prism: Mesh = try Mesh.flatPrism(outline: outline, depth: depth, centre: centre)
    #expect(prism.validate(requireClosed: true).isValid)
    var lowest: Double = Double.infinity
    for p in prism.positions { lowest = min(lowest, p.y) }
    #expect(abs(lowest - (centre.y - depth / 2)) < 1e-12)

    let steps: Mesh = try Mesh.extrusion(outline: outline, depth: depth, caps: true).laidFlat().translated(by: centre)
    #expect(prism == steps)
    #expect(prism.positions.count == steps.positions.count)
    for k in 0..<min(prism.positions.count, steps.positions.count) {
        let a: Vec3 = prism.positions[k], b: Vec3 = steps.positions[k]
        #expect(a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern
                    && a.z.bitPattern == b.z.bitPattern)
    }

    let tiny: MeshBudget = MeshBudget(maxVertices: 4, maxIndices: 6)
    let refused: MeshError? = meshFailure { () throws(MeshError) -> Mesh in
        try Mesh.flatPrism(outline: outline, depth: depth, centre: centre, budget: tiny)
    }
    guard case .budget? = refused else {
        Issue.record("flatPrism ignored its budget")
        return
    }
}
