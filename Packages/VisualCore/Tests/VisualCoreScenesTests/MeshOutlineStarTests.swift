// MeshOutlineStarTests.swift — feature R03-G22-04 T-R03G2204-004 (contract
// specs/r03-g22-04-procedural-geometry-scene-compiler/contracts/star-outline.md §1, §5): the shared star outline
// `MeshOutline.star(points:outer:inner:)`. It is bit-equal to the loop its callers used to write (Photon Orchard's
// leaf, Color Vaults' dark star) followed by `polar`, its prisms are closed, and it refuses bad input.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// The tests of `MeshOutline.star(points:outer:inner:)`. Range: at most 5 points. Cost: a few outlines and two prisms.
/// Deterministic.
@Suite struct MeshOutlineStarTests {
    /// Both components carry the same bits. Range: any vectors. Cost: O(1). Deterministic.
    private func bitEqual(_ a: Vec2, _ b: Vec2) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern
    }

    /// `star` refuses the arguments with `.invalidInput`. Range: any values. Cost: O(points). Deterministic.
    private func refuses(_ points: Int, _ outer: Double, _ inner: Double) -> Bool {
        do {
            _ = try MeshOutline.star(points: points, outer: outer, inner: inner)
            return false
        } catch {
            if case .invalidInput = error { return true }
            return false
        }
    }

    /// Four stars equal the alternating radii through `polar`, bit for bit; the first tip is at angle π ÷ 2.
    @Test func starIsTheAlternatingPolarOutline() throws {
        let cases: [(points: Int, outer: Double, inner: Double)] = [
            (points: 5, outer: 0.40, inner: 0.18), (points: 4, outer: 0.30, inner: 0.12),
            (points: 5, outer: 0.26, inner: 0.11), (points: 2, outer: 1, inner: 0.5),
        ]
        for (points, outer, inner) in cases {
            var radii: [Double] = []
            for _ in 0..<points {
                radii.append(outer)
                radii.append(inner)
            }
            let expected: [Vec2] = try MeshOutline.polar(radii: radii, samples: 1, from: Double.pi / 2)
            let star: [Vec2] = try MeshOutline.star(points: points, outer: outer, inner: inner)
            try #require(star.count == 2 * points, "\(points) points: \(star.count) corners")
            try #require(expected.count == star.count)
            for (index, corner) in star.enumerated() {
                #expect(bitEqual(corner, expected[index]), "\(points) points, corner \(index)")
                let radius: Double = index % 2 == 0 ? outer : inner
                #expect(abs(corner.length - radius) <= 1e-12, "\(points) points, radius of corner \(index)")
            }
            let first: Vec2 = Vec2(outer * cos(Double.pi / 2), outer * sin(Double.pi / 2))
            #expect(bitEqual(star[0], first), "\(points) points: the first corner is at angle π ÷ 2")
        }
    }

    /// The extruded stars of 5 and 4 points have 60 / 36 and 48 / 28 vertices and triangles, closed, wound outward.
    @Test func starPrismsAreClosed() throws {
        let cases: [(points: Int, outer: Double, inner: Double, vertices: Int, triangles: Int)] = [
            (points: 5, outer: 0.26, inner: 0.11, vertices: 60, triangles: 36),
            (points: 4, outer: 0.30, inner: 0.12, vertices: 48, triangles: 28),
        ]
        for (points, outer, inner, vertices, triangles) in cases {
            let outline: [Vec2] = try MeshOutline.star(points: points, outer: outer, inner: inner)
            let mesh: Mesh = try Mesh.extrusion(outline: outline, depth: 0.26, caps: true)
            #expect(mesh.positions.count == vertices, "\(points) points: \(mesh.positions.count) vertices")
            #expect(mesh.triangleCount == triangles, "\(points) points: \(mesh.triangleCount) triangles")
            let report: MeshReport = mesh.validate(requireClosed: true)
            #expect(report.isValid, "\(points) points: \(report)")
            #expect(report.summary.isClosed, "\(points) points")
            #expect(report.summary.boundaryEdges == 0, "\(points) points")
            let volume: Double = try #require(report.summary.volume, "\(points) points: no volume")
            #expect(volume > 0, "\(points) points: volume \(volume)")
        }
    }

    /// Fewer than 2 points and every radius that is not finite and positive are refused with `.invalidInput`.
    @Test func starRefusesBadInput() throws {
        _ = try MeshOutline.star(points: 2, outer: 1, inner: 0.5)
        for points in [1, 0, -1] {
            #expect(refuses(points, 1, 0.5), "\(points) points")
        }
        for bad in [0, -1, Double.nan, Double.infinity, -Double.infinity] {
            #expect(refuses(5, bad, 0.5), "outer \(bad)")
            #expect(refuses(5, 1, bad), "inner \(bad)")
        }
    }
}
