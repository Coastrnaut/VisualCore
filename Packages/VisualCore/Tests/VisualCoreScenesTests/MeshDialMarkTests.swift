// MeshDialMarkTests.swift — feature R03-G10-04 T-R03G1004-003 (research D0, copy check 2; analyze amendment U2): the
// shared dial mark lifted from Polar Waveglass, a sphere when adjustable and a translated bevelled cube when fixed.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

private let markCentre: Vec3 = Vec3(0.375, -1.25, 0.30)

private func mark(adjustable: Bool, centre: Vec3 = markCentre, radius: Double = 0.04,
                  sphereSegments: Int = 6) throws(MeshError) -> Mesh {
    try Mesh.dialMark(at: centre, adjustable: adjustable, radius: radius, cubeSize: 0.07, cubeBevel: 0.015,
                      sphereSegments: sphereSegments, bevelSegments: 3)
}

@Test func adjustableIsASphere() throws {
    let s: Int = 6
    let dial: Mesh = try mark(adjustable: true, sphereSegments: s)
    // Two poles and 2s − 1 rings of 2s + 1 vertices (Mesh.sphere's documented count).
    #expect(dial.positions.count == 4 * s * s + 1)
    let enclosing: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: [dial])
    #expect((enclosing.centre - markCentre).length < 1e-12)
    #expect(abs(enclosing.radius - 0.04) < 1e-12)
    let sphere: Mesh = try Mesh.sphere(centre: markCentre, radius: 0.04, segments: s)
    #expect(dial.digest == sphere.digest)
}

@Test func fixedIsACube() throws {
    let dial: Mesh = try mark(adjustable: false)
    let cube: Mesh = try Mesh.bevelledBox(size: Vec3(0.07, 0.07, 0.07), radius: 0.015, segments: 3)
    #expect(dial.digest == cube.translated(by: markCentre).digest)
    #expect(dial == cube.translated(by: markCentre))
}

@Test func bothValidateClosed() throws {
    for adjustable in [true, false] {
        let dial: Mesh = try mark(adjustable: adjustable)
        #expect(dial.validate(requireClosed: true).isValid, "adjustable \(adjustable)")
    }
}

@Test func refusals() {
    #expect(throws: MeshError.invalidInput("sphere radius must be finite and positive")) {
        _ = try mark(adjustable: true, radius: 0)
    }
    #expect(throws: MeshError.invalidInput("dial mark centre must be finite")) {
        _ = try mark(adjustable: true, centre: Vec3(.nan, 0, 0))
    }
    #expect(throws: MeshError.invalidInput("dial mark centre must be finite")) {
        _ = try mark(adjustable: false, centre: Vec3(0, .nan, 0))
    }
    #expect(throws: MeshError.invalidInput("a sphere needs at least 2 segments")) {
        _ = try mark(adjustable: true, sphereSegments: 0)
    }
}
