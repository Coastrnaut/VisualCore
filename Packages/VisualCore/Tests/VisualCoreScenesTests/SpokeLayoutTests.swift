// SpokeLayoutTests.swift — feature R03-G21-04 T-R03G2104-007 (contract
// specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/spoke-layout.md §Tests): the spoke point equals
// Pendulum Timeglass's inline pointer expression bit for bit, points north at spoke 0, runs clockwise seen from above
// and agrees with `Mesh.sectorRing`.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("SpokeLayoutTests")
struct SpokeLayoutTests {
    @Test func equalsThePendulumPointerExpression() {
        let centre: Vec3 = Vec3(-1.35, 0.7, 2.40)
        let reach: Double = 0.55
        for count in 2...8 {
            for spoke in 0..<count {
                let theta: Double = 2 * Double.pi * Double(spoke) / Double(count)
                let expected: Vec3 = Vec3(centre.x + reach * sin(theta), 0.16, centre.z - reach * cos(theta))
                let point: Vec3 = SpokeLayout.point(around: centre, radius: reach, spoke: spoke, of: count, y: 0.16)
                #expect(point.x.bitPattern == expected.x.bitPattern, "spoke \(spoke) of \(count)")
                #expect(point.y.bitPattern == expected.y.bitPattern, "spoke \(spoke) of \(count)")
                #expect(point.z.bitPattern == expected.z.bitPattern, "spoke \(spoke) of \(count)")
            }
        }
    }

    @Test func spokeZeroIsNorthAndSpokesRunClockwise() {
        let origin: Vec3 = Vec3(0, 9, 0)
        let north: Vec3 = SpokeLayout.point(around: origin, radius: 2, spoke: 0, of: 4, y: 0.5)
        #expect((north - Vec3(0, 0.5, -2)).length < 1e-12)
        let east: Vec3 = SpokeLayout.point(around: origin, radius: 2, spoke: 1, of: 4, y: 0.5)
        #expect((east - Vec3(2, 0.5, 0)).length < 1e-12)
        let none: Vec3 = SpokeLayout.point(around: origin, radius: 2, spoke: 0, of: 0, y: 0.5)
        #expect(none == SpokeLayout.point(around: origin, radius: 2, spoke: 0, of: 1, y: 0.5))
    }

    @Test func sectorsSitOnTheirSpokes() throws {
        let sectors: Int = 5
        for raised in 0..<sectors {
            var heights: [Double] = Array(repeating: 0.1, count: sectors)
            heights[raised] = 0.4
            let ring: Mesh = try Mesh.sectorRing(around: Vec3(0, 0, 0), inner: 1, outer: 1.4, heights: heights,
                                                 share: 0.8, firstSpoke: 0, steps: 4)
            var sum: Vec3 = Vec3(0, 0, 0)
            for position in ring.positions where position.y > 0.2 { sum = sum + position }
            let spoke: Vec3 = SpokeLayout.point(around: Vec3(0, 0, 0), radius: 1, spoke: raised, of: sectors, y: 0)
            let length: Double = (sum.x * sum.x + sum.z * sum.z).squareRoot()
            let along: Double = (sum.x * spoke.x + sum.z * spoke.z) / length
            #expect(along > 0.999, "sector \(raised)")
        }
    }
}
