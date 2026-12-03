// MeshPlacementTests.swift — feature R03-G02-04 (owner ruling 2026-12-03): the shared sphere, capsule, translation and
// orthonormal frame lifted from the Round 3 scene compilers.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Test func translatedMovesOnlyPositions() {
    let mesh: Mesh = Mesh.cube()
    let moved: Mesh = mesh.translated(by: Vec3(1, -2, 3))
    #expect(moved.indices == mesh.indices && moved.normals == mesh.normals && moved.uvs == mesh.uvs)
    for i in 0..<mesh.positions.count { #expect(moved.positions[i] == mesh.positions[i] + Vec3(1, -2, 3)) }
}

@Test func orthonormalFrameIsRightHanded() {
    let directions: [Vec3] = [Vec3(1, 0, 0), Vec3(0, 1, 0), Vec3(0, 0, -1), Vec3(1, 2, 3).normalized,
                              Vec3(-0.3, 0.1, 0.9).normalized]
    for d in directions {
        let f: (e1: Vec3, e2: Vec3) = Mesh.orthonormalFrame(d)
        #expect(abs(f.e1.length - 1) < 1e-12 && abs(f.e2.length - 1) < 1e-12)
        #expect(abs(f.e1.dot(d)) < 1e-12 && abs(f.e2.dot(d)) < 1e-12 && abs(f.e1.dot(f.e2)) < 1e-12)
        #expect((f.e1.cross(d) - f.e2).length < 1e-12, "(e1, d, e2) right-handed")
    }
}

@Test func sphereIsClosedAndRound() throws {
    for segments in [2, 8, 16] {
        let centre: Vec3 = Vec3(0.5, -1, 2)
        let sphere: Mesh = try Mesh.sphere(centre: centre, radius: 0.75, segments: segments)
        #expect(sphere.validate(requireClosed: true).isValid, "segments \(segments)")
        for p in sphere.positions { #expect(abs((p - centre).length - 0.75) < 1e-12) }
    }
    #expect(throws: MeshError.self) { _ = try Mesh.sphere(centre: Vec3(0, 0, 0), radius: 0, segments: 8) }
    #expect(throws: MeshError.self) { _ = try Mesh.sphere(centre: Vec3(0, 0, 0), radius: 1, segments: 1) }
}

@Test func capsuleIsClosedAndHugsItsAxis() throws {
    let a: Vec3 = Vec3(-1, 0.5, 2)
    let b: Vec3 = Vec3(3, -1, 0)
    let capsule: Mesh = try Mesh.capsule(from: a, to: b, radius: 0.4, segments: 8)
    #expect(capsule.validate(requireClosed: true).isValid)
    let axis: Vec3 = b - a
    for p in capsule.positions {
        // Distance from p to the segment ab equals the radius.
        let t: Double = max(0, min(1, (p - a).dot(axis) / axis.dot(axis)))
        #expect(abs((p - (a + axis * t)).length - 0.4) < 1e-9)
    }
    // Outward normals: each normal points away from the segment.
    for i in 0..<capsule.positions.count {
        let p: Vec3 = capsule.positions[i]
        let t: Double = max(0, min(1, (p - a).dot(axis) / axis.dot(axis)))
        #expect(capsule.normals[i].dot(p - (a + axis * t)) > 0)
    }
}

@Test func shortCapsuleIsASphereAtTheMidpoint() throws {
    let a: Vec3 = Vec3(1, 1, 1)
    let b: Vec3 = a + Vec3(0.0005, 0, 0)
    let short: Mesh = try Mesh.capsule(from: a, to: b, radius: 0.2, segments: 6, minimumLength: 0.001)
    let sphere: Mesh = try Mesh.sphere(centre: (a + b) * 0.5, radius: 0.2, segments: 6)
    #expect(short == sphere)
    let point: Mesh = try Mesh.capsule(from: a, to: a, radius: 0.2, segments: 6)
    #expect(point == (try Mesh.sphere(centre: a, radius: 0.2, segments: 6)))
}
