// MeshShapesStripTests — feature R03-G04-04 T-R03G0404-003 (FR-R03G0404-004; research D8). The shared strip:
// closure, the centre line through every point, the flat side facing `up`, exact counts, side clamping, every
// refusal, the budget and determinism.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

// MARK: - Helpers

/// The error a build throws, nil when it succeeds.
private func stripFailure(_ body: () throws -> Mesh) -> MeshError? {
    do { _ = try body(); return nil } catch { return error as? MeshError }
}

private func isInvalidInput(_ error: MeshError?) -> Bool {
    if case .some(.invalidInput) = error { return true }
    return false
}

/// Every triangle has area and its geometric normal agrees with the mean of its vertex normals (outward, CCW).
private func facesAgree(_ m: Mesh) -> Bool {
    var k = 0
    while k + 2 < m.indices.count {
        let (i, j, l) = (Int(m.indices[k]), Int(m.indices[k + 1]), Int(m.indices[k + 2]))
        let face = (m.positions[j] - m.positions[i]).cross(m.positions[l] - m.positions[i])
        if face.length <= 1e-14 || face.dot(m.normals[i] + m.normals[j] + m.normals[l]) <= 0 { return false }
        k += 3
    }
    return true
}

/// A bent three-point path in the xy plane.
private let bent = [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(2, 0.5, 0)]
private let upZ = Vec3(0, 0, 1)

// MARK: - Shape

@Test func cappedStripValidatesClosed() throws {
    let m = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 12, caps: true)
    let report = m.validate(requireClosed: true)
    #expect(report.isValid, "\(report)")
    #expect(report.problems.isEmpty)
    #expect(report.summary.isClosed)
    #expect(report.summary.boundaryEdges == 0)
    #expect((report.summary.volume ?? 0) > 0)
    #expect(facesAgree(m))
    let open = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 12, caps: false)
    let openReport = open.validate(requireClosed: false)
    #expect(openReport.isValid, "\(openReport)")
    #expect(openReport.summary.boundaryEdges == 2 * 12)
}

@Test func stripRingCentresAreThePathPoints() throws {
    let sides = 10
    let m = try Mesh.strip(path: bent, width: 0.6, thickness: 0.2, up: upZ, sides: sides, caps: true)
    for i in 0..<bent.count {
        var sum = Vec3.zero
        for k in 0..<sides { sum += m.positions[i * (sides + 1) + k] }
        let centre = sum / Double(sides)
        #expect((centre - bent[i]).length <= 1e-9, "ring \(i) centre \(centre)")
    }
}

@Test func stripFlatSideFacesUp() throws {
    let sides = 8, width = 1.0, thickness = 0.2
    let path = [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(2, 0, 0)]
    let m = try Mesh.strip(path: path, width: width, thickness: thickness, up: Vec3(0, 1, 0), sides: sides,
                           caps: false)
    var maxY = 0.0, maxZ = 0.0
    for k in 0..<sides {
        let p = m.positions[k]
        #expect(abs(p.x) <= 1e-12)
        maxY = max(maxY, abs(p.y)); maxZ = max(maxZ, abs(p.z))
    }
    #expect(abs(maxZ - width / 2) <= 1e-12)
    #expect(abs(maxY - thickness / 2) <= 1e-12)
    // θ = π/2 is section point sides / 4: on the `up` side, with normal +y.
    let top = sides / 4
    #expect((m.positions[top] - Vec3(0, thickness / 2, 0)).length <= 1e-12)
    #expect((m.normals[top] - Vec3(0, 1, 0)).length <= 1e-9)
    // θ = 0 is on the side axis T × up = +z, with normal +z.
    #expect((m.positions[0] - Vec3(0, 0, width / 2)).length <= 1e-12)
    #expect((m.normals[0] - Vec3(0, 0, 1)).length <= 1e-9)
    for normal in m.normals { #expect(abs(normal.length - 1) <= 1e-9) }
}

// MARK: - Counts and clamping

@Test func stripCountsAreExact() throws {
    for sides in [4, 8, 33] {
        let n = sides, points = bent.count
        let capped = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: sides, caps: true)
        #expect(capped.positions.count == points * (n + 1) + 2 * (n + 1))
        #expect(capped.indices.count == 6 * n * (points - 1) + 6 * n)
        let open = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: sides, caps: false)
        #expect(open.positions.count == points * (n + 1))
        #expect(open.indices.count == 6 * n * (points - 1))
    }
    let eight = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 8, caps: true)
    #expect(eight.positions.count == 45)
    #expect(eight.indices.count == 144)
}

@Test func stripSidesAreClamped() throws {
    let two = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 2, caps: false)
    let four = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 4, caps: false)
    #expect(two == four)
    let many = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 1_000, caps: false)
    #expect(many.positions.count == bent.count * 257)
}

@Test func stripDropsRepeatedPoints() throws {
    let base = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 8, caps: true)
    let repeated = [bent[0], bent[0], bent[1], bent[1], bent[1], bent[2]]
    #expect(try Mesh.strip(path: repeated, width: 0.4, thickness: 0.1, up: upZ, sides: 8, caps: true) == base)
}

// MARK: - Refusals, budget, determinism

@Test func stripRefusesBadInput() {
    let one = [Vec3(1, 2, 3)]
    #expect(isInvalidInput(stripFailure { () throws -> Mesh in
        try Mesh.strip(path: one, width: 0.4, thickness: 0.1, up: upZ, sides: 8, caps: true)
    }))
    let same = [Vec3(1, 2, 3), Vec3(1, 2, 3), Vec3(1, 2, 3)]
    #expect(isInvalidInput(stripFailure { () throws -> Mesh in
        try Mesh.strip(path: same, width: 0.4, thickness: 0.1, up: upZ, sides: 8, caps: true)
    }))
    let nan = [Vec3(0, 0, 0), Vec3(.nan, 0, 0)]
    #expect(isInvalidInput(stripFailure { () throws -> Mesh in
        try Mesh.strip(path: nan, width: 0.4, thickness: 0.1, up: upZ, sides: 8, caps: true)
    }))
    #expect(isInvalidInput(stripFailure { () throws -> Mesh in
        try Mesh.strip(path: bent, width: 0, thickness: 0.1, up: upZ, sides: 8, caps: true)
    }))
    #expect(isInvalidInput(stripFailure { () throws -> Mesh in
        try Mesh.strip(path: bent, width: 0.4, thickness: -1, up: upZ, sides: 8, caps: true)
    }))
    #expect(isInvalidInput(stripFailure { () throws -> Mesh in
        try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: .zero, sides: 8, caps: true)
    }))
    let vertical = [Vec3(0, 0, 0), Vec3(0, 1, 0), Vec3(0, 2, 0)]
    #expect(isInvalidInput(stripFailure { () throws -> Mesh in
        try Mesh.strip(path: vertical, width: 0.4, thickness: 0.1, up: Vec3(0, 3, 0), sides: 8, caps: true)
    }))
}

@Test func stripRefusesPastBudget() {
    let tiny = MeshBudget(maxVertices: 10, maxIndices: 10)
    let error = stripFailure { () throws -> Mesh in
        try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 8, caps: true, budget: tiny)
    }
    #expect(error == .budget(vertices: 45, indices: 144, budget: tiny))
}

@Test func stripIsDeterministic() throws {
    let a = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 16, caps: true)
    let b = try Mesh.strip(path: bent, width: 0.4, thickness: 0.1, up: upZ, sides: 16, caps: true)
    #expect(a == b)
}
