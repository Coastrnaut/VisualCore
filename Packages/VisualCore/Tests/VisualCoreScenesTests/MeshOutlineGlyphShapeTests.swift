// MeshOutlineGlyphShapeTests.swift — feature R03-G19-04 T-R03G1904-003 (research D0; contract §1): the shared glyph
// outline by shape index `MeshOutline.glyphShape(_:circumradius:)`, bit for bit the direct polar calls, `hueGlyph`
// forwarding to it, its point counts and start angles, its orientation, its closed prisms and its refusals.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct MeshOutlineGlyphShapeTests {
    /// The circumradii of the cases: the three badge sizes 0.30, 0.16 and 0.10 and Color Vaults' smallest beacon
    /// (room radius 0.219488 times its glyph radius 0.30).
    private static let radii: [Double] = [0.30, 0.16, 0.10, 0.219488 * 0.30]
    /// The shapes of the cases: below, inside and above 0 … 3.
    private static let shapes: [Int] = [-1, 0, 1, 2, 3, 4, Int.max]

    /// The direct polar call of the shape: 12, 3, 4 points from π/2, π/2, π/4; any other shape 4 from π/2.
    private func direct(shape: Int, circumradius: Double) throws(MeshError) -> [Vec2] {
        let count: Int = shape == 0 ? 12 : (shape == 1 ? 3 : 4)
        let start: Double = shape == 2 ? Double.pi / 4 : Double.pi / 2
        return try MeshOutline.polar(radii: Array(repeating: circumradius, count: count), samples: 1, from: start)
    }

    /// True when `a` and `b` hold the same points bit for bit.
    private func bitEqual(_ a: [Vec2], _ b: [Vec2]) -> Bool {
        guard a.count == b.count else { return false }
        for k in 0..<a.count where a[k].x.bitPattern != b[k].x.bitPattern || a[k].y.bitPattern != b[k].y.bitPattern {
            return false
        }
        return true
    }

    @Test func equalsTheDirectPolarCalls() throws {
        for circumradius in Self.radii {
            for shape in Self.shapes {
                let lifted: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: circumradius)
                let expected: [Vec2] = try direct(shape: shape, circumradius: circumradius)
                #expect(bitEqual(lifted, expected), "shape \(shape) radius \(circumradius)")
            }
        }
    }

    @Test func hueGlyphForwardsBitForBit() throws {
        for circumradius in Self.radii {
            for hue in 0..<12 {
                let glyph: HueGlyph = HueStep(wrapping: hue).glyph
                let viaHue: [Vec2] = try MeshOutline.hueGlyph(glyph, circumradius: circumradius)
                let viaShape: [Vec2] = try MeshOutline.glyphShape(glyph.shape, circumradius: circumradius)
                #expect(bitEqual(viaHue, viaShape), "hue \(hue) radius \(circumradius)")
            }
        }
    }

    @Test func countsStartsAndOrientation() throws {
        let counts: [Int] = [12, 3, 4, 4]
        let starts: [Double] = [Double.pi / 2, Double.pi / 2, Double.pi / 4, Double.pi / 2]
        for shape in 0..<4 {
            let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: 0.16)
            #expect(outline.count == counts[shape], "shape \(shape)")
            #expect(abs(atan2(outline[0].y, outline[0].x) - starts[shape]) <= 1e-12, "shape \(shape)")
            var twice: Double = 0
            for i in 0..<outline.count {
                let a: Vec2 = outline[i]
                let b: Vec2 = outline[(i + 1) % outline.count]
                twice += a.x * b.y - b.x * a.y
            }
            #expect(twice > 0, "shape \(shape) counter-clockwise")
        }
    }

    @Test func prismsAndTagsAreClosed() throws {
        for circumradius in Self.radii {
            for shape in 0..<4 {
                let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: circumradius)
                let n: Int = outline.count
                let badge: Mesh = try Mesh.flatPrism(outline: outline, depth: 0.04, centre: Vec3(0.5, 0.12, 1))
                let tag: Mesh = try Mesh.extrusion(outline: outline, depth: 0.03, caps: true)
                for mesh in [badge, tag] {
                    let report: MeshReport = mesh.validate(requireClosed: true)
                    #expect(report.isValid && report.summary.boundaryEdges == 0, "shape \(shape): \(report)")
                    #expect(report.summary.vertices == 6 * n && report.summary.triangles == 4 * n - 4)
                }
            }
        }
    }

    /// `glyphShape` refuses `circumradius` with `.invalidInput` for every shape.
    private func refuses(_ circumradius: Double) -> Bool {
        for shape in Self.shapes {
            do {
                _ = try MeshOutline.glyphShape(shape, circumradius: circumradius)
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
