// MeshOutlinePolarTests.swift — feature R03-G09-04 T-R03G0904-003 (research D1): the shared polar outline
// `MeshOutline.polar(radii:samples:from:)`, its formula bit for bit, the Harmonic Archipelago crown it replaces, a
// closed extrusion of the Polar Waveglass rim and its refusals.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct MeshOutlinePolarTests {
    /// Both components carry the same bits.
    private func bitEqual(_ a: Vec2, _ b: Vec2) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern
    }

    @Test func pointsFollowTheFormula() throws {
        let radii: [Double] = [1, 2, 3, 4]
        let samples: Int = 3
        let from: Double = 0.25
        let points: [Vec2] = try MeshOutline.polar(radii: radii, samples: samples, from: from)
        #expect(points.count == 12)
        let m: Int = radii.count
        for j in 0..<m {
            for k in 0..<samples {
                let angle: Double
                let radius: Double
                if k == 0 {
                    angle = 2 * Double.pi * Double(j) / Double(m) + from
                    radius = radii[j]
                } else {
                    let t: Double = Double(k) / Double(samples)
                    angle = 2 * Double.pi * (Double(j) + t) / Double(m) + from
                    radius = (1 - t) * radii[j] + t * radii[(j + 1) % m]
                }
                let expected: Vec2 = Vec2(radius * cos(angle), radius * sin(angle))
                #expect(bitEqual(points[j * samples + k], expected), "point (\(j), \(k))")
            }
        }
    }

    @Test func spokePointsAreExact() throws {
        let radii: [Double] = [0.75, 1.5, 0.5, 2, 1.25]
        let from: Double = -0.5
        let samples: Int = 4
        let points: [Vec2] = try MeshOutline.polar(radii: radii, samples: samples, from: from)
        #expect(points.count == radii.count * samples)
        for j in 0..<radii.count {
            let angle: Double = 2 * Double.pi * Double(j) / Double(radii.count) + from
            let expected: Vec2 = Vec2(radii[j] * cos(angle), radii[j] * sin(angle))
            #expect(bitEqual(points[j * samples], expected), "spoke \(j)")
        }
    }

    /// Harmonic Archipelago's `crown(lobes:step:steps:)` loop, reproduced literally with its constants
    /// (crownKey 0.52, crownOuter 0.42, crownInner 0.30), equals the polar outline with one sample per spoke.
    @Test func crownExpressionIsReproduced() throws {
        let crownKey: Double = 0.52
        let crownOuter: Double = 0.42
        let crownInner: Double = 0.30
        for (lobes, step, steps) in [(5, 3, 16), (3, 0, 1), (10, 7, 8), (4, 1, 4)] {
            let count: Int = 2 * lobes
            let turn: Double = 2 * Double.pi * Double(step) / Double(steps)
            var outline: [Vec2] = []
            var radii: [Double] = []
            for m in 0..<count {
                let angle: Double = 2 * Double.pi * Double(m) / Double(count) + turn
                let radius: Double
                if m == 0 && steps > 1 {
                    radius = crownKey
                } else {
                    radius = m % 2 == 0 ? crownOuter : crownInner
                }
                radii.append(radius)
                outline.append(Vec2(radius * cos(angle), radius * sin(angle)))
            }
            let polar: [Vec2] = try MeshOutline.polar(radii: radii, samples: 1, from: turn)
            #expect(polar.count == outline.count)
            for m in 0..<count {
                #expect(polar[m].x == outline[m].x && polar[m].y == outline[m].y, "lobes \(lobes) vertex \(m)")
                #expect(bitEqual(polar[m], outline[m]), "lobes \(lobes) vertex \(m)")
            }
        }
    }

    /// The 24 rim radii of Polar Waveglass level pw-041 at its target setting (base 88; lenses petals 1, amplitude 2,
    /// twist 13 and petals 2, amplitude 2, twist 0), in radius units of 1/64 world unit.
    @Test func outlineExtrudesClosed() throws {
        let rim: [Int] = [90, 84, 74, 60, 50, 44, 48, 60, 80, 104, 126, 144,
                          150, 148, 134, 116, 94, 76, 64, 60, 64, 72, 82, 88]
        let radii: [Double] = rim.map { Double($0) / 64 }
        let outline: [Vec2] = try MeshOutline.polar(radii: radii, samples: 8)
        #expect(outline.count == 24 * 8)
        let mesh: Mesh = try Mesh.extrusion(outline: outline, depth: 0.1, caps: true)
        let report: MeshReport = mesh.validate(requireClosed: true)
        #expect(report.isValid, "\(report)")
        #expect(report.summary.isClosed)
        #expect(report.summary.boundaryEdges == 0)
    }

    /// `polar` refuses the arguments with `.invalidInput`.
    private func refuses(_ radii: [Double], _ samples: Int, _ from: Double = 0) -> Bool {
        do {
            _ = try MeshOutline.polar(radii: radii, samples: samples, from: from)
            return false
        } catch {
            if case .invalidInput = error { return true }
            return false
        }
    }

    @Test func refusals() throws {
        let good: [Double] = [1, 1, 1]
        _ = try MeshOutline.polar(radii: good, samples: 1)
        #expect(refuses([1, 1], 1))
        #expect(refuses([], 1))
        for bad in [0, -1, Double.nan, Double.infinity, -Double.infinity] {
            #expect(refuses([1, bad, 1], 1), "radius \(bad)")
        }
        #expect(refuses(good, 0))
        #expect(refuses(good, -1))
        #expect(refuses(good, 1, .nan))
        #expect(refuses(good, 1, .infinity))
        #expect(throws: MeshError.self) { try MeshOutline.polar(radii: good, samples: 0) }
    }
}
