// MeshBeadsTests.swift — feature R03-G21-04 T-R03G2104-005 (contract
// specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/beads.md §Tests): the bead stack equals the dial marks
// it replaces bit for bit, its counts are the three builders' own, it is closed, and it refuses in the stated order.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// `count` centres 0.4 apart along z at height 0.30.
private func line(_ count: Int) -> [Vec3] {
    var centres: [Vec3] = []
    for index in 0..<count {
        centres.append(Vec3(0.125 * Double(index % 3), 0.30, 1.0 - 0.4 * Double(index)))
    }
    return centres
}

@Suite("MeshBeadsTests")
struct MeshBeadsTests {
    @Test func equalsTheDialMarksBitForBit() throws {
        let centres: [Vec3] = line(6)
        let held: [Bool] = [false, true, false, false, true, true]
        var shapes: [BeadShape] = []
        var marks: [Mesh] = []
        for (index, centre) in centres.enumerated() {
            shapes.append(held[index] ? .cube(edge: 0.20, bevel: 0, segments: 3) : .sphere(radius: 0.12, segments: 3))
            marks.append(try Mesh.dialMark(at: centre, adjustable: !held[index], radius: 0.12, cubeSize: 0.20,
                                           cubeBevel: 0, sphereSegments: 3, bevelSegments: 3))
        }
        let beads: Mesh = try Mesh.beads(at: centres, shapes: shapes)
        let merged: Mesh = try Mesh.merged(marks)
        #expect(beads == merged)
        #expect(beads.digest == merged.digest)
    }

    @Test func countsAndClosure() throws {
        var cases: [(shape: BeadShape, vertices: Int, triangles: Int)] = [
            (.sphere(radius: 0.08, segments: 3), 37, 60), (.sphere(radius: 0.08, segments: 2), 17, 24),
            (.cube(edge: 0.16, bevel: 0, segments: 3), 24, 12),
        ]
        let badgeCounts: [(Int, Int)] = [(72, 44), (18, 8), (24, 12), (24, 12)]
        for (shape, counts) in badgeCounts.enumerated() {
            let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: 0.16)
            cases.append((.badge(outline: outline, depth: 0.05), counts.0, counts.1))
        }
        for (index, item) in cases.enumerated() {
            let mesh: Mesh = try Mesh.beads(at: [Vec3(1, 2, 3)], shapes: [item.shape])
            #expect(mesh.positions.count == item.vertices, "case \(index)")
            #expect(mesh.indices.count == item.triangles * 3, "case \(index)")
            #expect(mesh.validate(requireClosed: true).isValid, "case \(index)")
        }
        // The contract's trail: a round badge, a sphere of 3 segments and a cube in turn, 121 beads.
        let turn: [BeadShape] = [cases[3].shape, cases[0].shape, cases[2].shape]
        var trail: [BeadShape] = []
        for index in 0..<121 { trail.append(turn[index % 3]) }
        let mixed: Mesh = try Mesh.beads(at: line(121), shapes: trail)
        #expect(mixed.positions.count == 5_392)
        #expect(mixed.indices.count == 4_684 * 3)
        #expect(mixed.validate(requireClosed: true).isValid)
    }

    @Test func refusals() {
        let sphere: BeadShape = .sphere(radius: 0.1, segments: 3)
        let bad: Vec3 = Vec3(0, .nan, 0)
        #expect(throws: MeshError.invalidInput("beads need at least 1 centre")) {
            _ = try Mesh.beads(at: [], shapes: [sphere])
        }
        #expect(throws: MeshError.invalidInput("beads need one shape per centre")) {
            _ = try Mesh.beads(at: [bad, Vec3(0, 0, 0)], shapes: [sphere])
        }
        #expect(throws: MeshError.invalidInput("bead centres must be finite")) {
            _ = try Mesh.beads(at: [Vec3(0, 0, 0), bad], shapes: [sphere, .sphere(radius: 0, segments: 3)])
        }
        #expect(throws: MeshError.invalidInput("sphere radius must be finite and positive")) {
            _ = try Mesh.beads(at: [Vec3(0, 0, 0)], shapes: [.sphere(radius: 0, segments: 3)])
        }
    }

    @Test func badgeIsTheFlatPrism() throws {
        let outline: [Vec2] = try MeshOutline.glyphShape(1, circumradius: 0.16)
        let centre: Vec3 = Vec3(-0.5, 0.75, 2.25)
        let badge: Mesh = try Mesh.beads(at: [centre], shapes: [.badge(outline: outline, depth: 0.05)])
        let prism: Mesh = try Mesh.flatPrism(outline: outline, depth: 0.05, centre: centre)
        #expect(badge.digest == prism.digest)
    }
}
