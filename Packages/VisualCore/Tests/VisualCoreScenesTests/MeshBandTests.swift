// MeshBandTests.swift — feature R03-G07-04 T-R03G0704-003 (research D2): the lifted closed band of revolution
// `Mesh.band(inner:outer:bottom:top:segments:budget:)`, as a solid cylinder (inner 0) and as a band with a hole.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("MeshBand") struct MeshBandTests {
    @Test func bothFormsValidateClosed() throws {
        for segments in [3, 8, 24, 64] {
            let column: Mesh = try Mesh.band(inner: 0, outer: 0.5, bottom: -0.25, top: 1.5, segments: segments)
            let band: Mesh = try Mesh.band(inner: 0.75, outer: 1.25, bottom: 0, top: 0.2, segments: segments)
            #expect(column.validate(requireClosed: true).isValid, "column, segments \(segments)")
            #expect(band.validate(requireClosed: true).isValid, "band, segments \(segments)")
        }
    }

    @Test func vertexCountsFollowTheClampedSegments() throws {
        let column: Mesh = try Mesh.band(inner: 0, outer: 1, bottom: 0, top: 1, segments: 24)
        let band: Mesh = try Mesh.band(inner: 0.5, outer: 1, bottom: 0, top: 1, segments: 24)
        #expect(column.positions.count == 52, "2 (s + 1) + 2")
        #expect(band.positions.count == 125, "5 (s + 1)")
        let low: Int = Mesh.segmentRange.lowerBound
        let clamped: Mesh = try Mesh.band(inner: 0.5, outer: 1, bottom: 0, top: 1, segments: 1)
        #expect(clamped.positions.count == 5 * (low + 1))
    }

    @Test func positionsLieOnTheRectangleEdges() throws {
        let inner: Double = 0.6, outer: Double = 1.4, bottom: Double = -0.3, top: Double = 0.9
        let column: Mesh = try Mesh.band(inner: 0, outer: outer, bottom: bottom, top: top, segments: 24)
        let band: Mesh = try Mesh.band(inner: inner, outer: outer, bottom: bottom, top: top, segments: 24)
        for mesh in [column, band] {
            for p in mesh.positions {
                let radius: Double = (p.x * p.x + p.z * p.z).squareRoot()
                let onRadius: Bool = abs(radius - inner) < 1e-12 || abs(radius - outer) < 1e-12 || radius < 1e-12
                let onHeight: Bool = abs(p.y - bottom) < 1e-12 || abs(p.y - top) < 1e-12
                #expect(onRadius && onHeight, "position \(p)")
            }
        }
        var axis: Int = 0
        for p in column.positions where (p.x * p.x + p.z * p.z).squareRoot() < 1e-12 { axis += 1 }
        #expect(axis == 2, "the column's two poles")
        for p in band.positions { #expect((p.x * p.x + p.z * p.z).squareRoot() > inner - 1e-12) }
    }

    @Test func outerWallNormalsPointAwayFromTheAxis() throws {
        let outer: Double = 1.25
        let column: Mesh = try Mesh.band(inner: 0, outer: outer, bottom: 0, top: 0.5, segments: 24)
        let band: Mesh = try Mesh.band(inner: 0.5, outer: outer, bottom: 0, top: 0.5, segments: 24)
        for mesh in [column, band] {
            #expect(mesh.normals.count == mesh.positions.count)
            var checked: Int = 0
            for i in 0..<mesh.positions.count {
                let p: Vec3 = mesh.positions[i]
                guard abs((p.x * p.x + p.z * p.z).squareRoot() - outer) < 1e-12 else { continue }
                let n: Vec3 = mesh.normals[i]
                #expect(p.x * n.x + p.z * n.z > 0, "vertex \(i)")
                checked += 1
            }
            #expect(checked == 2 * 25, "two outer rings of s + 1 vertices")
        }
    }

    @Test func refusesValuesOutOfRange() {
        #expect(throws: MeshError.self) { _ = try Mesh.band(inner: 0, outer: .nan, bottom: 0, top: 1, segments: 8) }
        #expect(throws: MeshError.self) {
            _ = try Mesh.band(inner: 0, outer: 1, bottom: 0, top: .infinity, segments: 8)
        }
        #expect(throws: MeshError.self) { _ = try Mesh.band(inner: -0.1, outer: 1, bottom: 0, top: 1, segments: 8) }
        #expect(throws: MeshError.self) { _ = try Mesh.band(inner: 1, outer: 1, bottom: 0, top: 1, segments: 8) }
        #expect(throws: MeshError.self) { _ = try Mesh.band(inner: 1.5, outer: 1, bottom: 0, top: 1, segments: 8) }
        #expect(throws: MeshError.self) { _ = try Mesh.band(inner: 0, outer: 1, bottom: 1, top: 1, segments: 8) }
        #expect(throws: MeshError.self) { _ = try Mesh.band(inner: 0, outer: 1, bottom: 2, top: 1, segments: 8) }
    }

    @Test func refusalIsInvalidInput() {
        var refused: Bool = false
        do throws(MeshError) {
            _ = try Mesh.band(inner: 1, outer: 1, bottom: 0, top: 1, segments: 8)
        } catch {
            if case .invalidInput = error { refused = true }
        }
        #expect(refused)
    }

    @Test func equalInputsGiveEqualDigests() throws {
        let a: Mesh = try Mesh.band(inner: 0.3, outer: 0.9, bottom: 0.1, top: 0.4, segments: 24)
        let b: Mesh = try Mesh.band(inner: 0.3, outer: 0.9, bottom: 0.1, top: 0.4, segments: 24)
        let c: Mesh = try Mesh.band(inner: 0, outer: 0.9, bottom: 0.1, top: 0.4, segments: 24)
        let d: Mesh = try Mesh.band(inner: 0, outer: 0.9, bottom: 0.1, top: 0.4, segments: 24)
        #expect(a.digest == b.digest)
        #expect(c.digest == d.digest)
        #expect(a.digest != c.digest)
    }
}
