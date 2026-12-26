// MeshOutlineHueGlyphTests.swift — feature R03-G17-04 T-R03G1704-003 (research D0; contract §1): the shared hue
// glyph outline `MeshOutline.hueGlyph(_:circumradius:)`, bit for bit the direct polar calls of Color Vaults' beacon
// outline, its point counts and start angles, its orientation, its closed flat prisms and its refusals.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct MeshOutlineHueGlyphTests {
    /// The circumradii of the cases: a plain value and Color Vaults' smallest beacon (room radius 0.219488 times its
    /// glyph radius 0.30).
    private static let radii: [Double] = [0.16, 0.219488 * 0.30]
    /// The point count per shape 0 … 3.
    private static let counts: [Int] = [12, 3, 4, 4]
    /// The start angle per shape 0 … 3.
    private static let starts: [Double] = [Double.pi / 2, Double.pi / 2, Double.pi / 4, Double.pi / 2]

    /// The direct polar call of the shape, written with Color Vaults' expressions.
    private func direct(shape: Int, circumradius: Double) throws(MeshError) -> [Vec2] {
        switch shape {
        case 0:
            return try MeshOutline.polar(radii: Array(repeating: circumradius, count: 12), samples: 1,
                                         from: Double.pi / 2)
        case 1:
            return try MeshOutline.polar(radii: Array(repeating: circumradius, count: 3), samples: 1,
                                         from: Double.pi / 2)
        case 2:
            return try MeshOutline.polar(radii: Array(repeating: circumradius, count: 4), samples: 1,
                                         from: Double.pi / 4)
        default:
            return try MeshOutline.polar(radii: Array(repeating: circumradius, count: 4), samples: 1,
                                         from: Double.pi / 2)
        }
    }

    /// The shoelace signed area of `outline` (positive when counter-clockwise).
    private func signedArea(_ outline: [Vec2]) -> Double {
        var twice: Double = 0
        for i in 0..<outline.count {
            let a: Vec2 = outline[i]
            let b: Vec2 = outline[(i + 1) % outline.count]
            twice += a.x * b.y - b.x * a.y
        }
        return twice / 2
    }

    @Test func equalsTheDirectPolarCalls() throws {
        for circumradius in Self.radii {
            for h in 0..<12 {
                let glyph: HueGlyph = HueStep(wrapping: h).glyph
                let lifted: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: circumradius)
                let expected: [Vec2] = try direct(shape: glyph.shape, circumradius: circumradius)
                #expect(lifted.count == expected.count, "hue \(h)")
                for k in 0..<min(lifted.count, expected.count) {
                    #expect(lifted[k].x == expected[k].x && lifted[k].y == expected[k].y,
                            "hue \(h) radius \(circumradius) point \(k)")
                    #expect(lifted[k].x.bitPattern == expected[k].x.bitPattern
                            && lifted[k].y.bitPattern == expected[k].y.bitPattern,
                            "hue \(h) radius \(circumradius) point \(k) bits")
                }
            }
        }
    }

    @Test func countsAndStartAngles() throws {
        for h in 0..<12 {
            let glyph: HueGlyph = HueStep(wrapping: h).glyph
            let outline: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: 0.16)
            #expect(outline.count == Self.counts[glyph.shape], "hue \(h)")
            let angle: Double = atan2(outline[0].y, outline[0].x)
            let want: Double = Self.starts[glyph.shape]
            #expect(abs(angle - want) <= 1e-12, "hue \(h) start \(angle)")
        }
    }

    @Test func outlinesAreCounterClockwise() throws {
        for circumradius in Self.radii {
            for h in 0..<12 {
                let outline: [Vec2] = try MeshOutline.hueGlyph(HueStep(wrapping: h).glyph,
                                                               circumradius: circumradius)
                let area: Double = signedArea(outline)
                #expect(area > 0, "hue \(h) radius \(circumradius) area \(area)")
            }
        }
    }

    @Test func flatPrismsAreClosed() throws {
        for circumradius in Self.radii {
            for h in 0..<12 {
                let outline: [Vec2] = try MeshOutline.hueGlyph(HueStep(wrapping: h).glyph,
                                                               circumradius: circumradius)
                let n: Int = outline.count
                let prism: Mesh = try Mesh.flatPrism(outline: outline, depth: 0.04, centre: Vec3(0.5, 1, -0.25))
                let report: MeshReport = prism.validate(requireClosed: true)
                #expect(report.isValid, "hue \(h): \(report)")
                #expect(report.summary.isClosed, "hue \(h)")
                #expect(report.summary.boundaryEdges == 0, "hue \(h)")
                #expect(report.summary.vertices == 6 * n, "hue \(h)")
                #expect(report.summary.triangles == 4 * n - 4, "hue \(h)")
            }
        }
    }

    /// `hueGlyph` refuses `circumradius` with `.invalidInput` and returns no outline.
    private func refuses(_ circumradius: Double) -> Bool {
        for h in 0..<12 {
            do {
                _ = try MeshOutline.hueGlyph(HueStep(wrapping: h).glyph, circumradius: circumradius)
                return false
            } catch {
                guard case .invalidInput = error else { return false }
            }
        }
        return true
    }

    @Test func refusals() throws {
        for bad in [0, -0.1, Double.nan, Double.infinity] {
            #expect(refuses(bad), "circumradius \(bad)")
        }
    }
}
