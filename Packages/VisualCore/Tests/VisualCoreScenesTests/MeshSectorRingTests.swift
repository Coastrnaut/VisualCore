// MeshSectorRingTests.swift — feature R03-G16-04 T-R03G1604-003 (research D0, contract §1; checklist CHK026, CHK027,
// CHK045; FR-R03G1604-004): the shared ring of flat sector prisms lifted from Gradient Locksmith's wheel blocks and
// teeth equals the direct outline + prism calls, follows its count formula, validates closed, points sector 0 north
// and refuses bad input. Fixtures are literal cases; no seed.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// The alternating test heights 0.06 / 0.18 for `sectors` sectors.
private func alternatingHeights(_ sectors: Int) -> [Double] {
    var heights: [Double] = []
    for j in 0..<sectors { heights.append(j % 2 == 0 ? 0.06 : 0.18) }
    return heights
}

/// The ring written as the direct calls with Gradient Locksmith's expressions (GradientLocksmithSceneCompiler.swift
/// `outlineAngle`, `spokeAngle` and the block half span), merged in sector order.
private func directRing(base: Vec3, inner: Double, outer: Double, heights: [Double], share: Double,
                        firstSpoke: Int, steps: Int) throws(MeshError) -> Mesh {
    let sectors: Int = heights.count
    let half: Double = share * (2 * Double.pi / Double(sectors)) / 2
    var meshes: [Mesh] = []
    for j in 0..<sectors {
        let q: Int = (j + firstSpoke) % sectors
        let phi: Double = Double.pi / 2 - 2 * Double.pi * Double(q) / Double(sectors)
        let outline: [Vec2] = try MeshOutline.annularSector(inner: inner, outer: outer, from: phi - half,
                                                            to: phi + half, steps: steps)
        meshes.append(try Mesh.flatPrism(outline: outline, depth: heights[j],
                                         centre: Vec3(base.x, base.y + heights[j] / 2, base.z)))
    }
    return try Mesh.merged(meshes)
}

/// Whether `body` throws `MeshError.invalidInput` (any text).
private func throwsInvalidInput(_ body: () throws(MeshError) -> Mesh) -> Bool {
    do {
        _ = try body()
        return false
    } catch {
        if case .invalidInput = error { return true }
        return false
    }
}

/// The horizontal centroid direction (x, z) of the first `count` positions of `mesh`, relative to `base`.
private func centroidDirection(_ mesh: Mesh, count: Int, base: Vec3) -> (x: Double, z: Double) {
    var sx: Double = 0
    var sz: Double = 0
    for k in 0..<count {
        sx += mesh.positions[k].x - base.x
        sz += mesh.positions[k].z - base.z
    }
    let length: Double = (sx * sx + sz * sz).squareRoot()
    return (sx / length, sz / length)
}

@Suite struct MeshSectorRingTests {
    @Test func equalsTheDirectCalls() throws {
        let bases: [Vec3] = [Vec3(0, 0, 0), Vec3(1.5, 0.28, -2.25)]
        let shares: [Double] = [0.9, 0.3, 0.8]
        for sectors in 3...12 {
            let heights: [Double] = alternatingHeights(sectors)
            for firstSpoke in 0..<sectors {
                for share in shares {
                    for steps in 1...4 {
                        for base in bases {
                            let ring: Mesh = try Mesh.sectorRing(around: base, inner: 0.5, outer: 1.0,
                                                                 heights: heights, share: share,
                                                                 firstSpoke: firstSpoke, steps: steps)
                            let direct: Mesh = try directRing(base: base, inner: 0.5, outer: 1.0, heights: heights,
                                                              share: share, firstSpoke: firstSpoke, steps: steps)
                            #expect(ring.digest == direct.digest,
                                    "S \(sectors) first \(firstSpoke) share \(share) steps \(steps) base \(base)")
                        }
                    }
                }
            }
        }
    }

    @Test func countsFollowTheFormula() throws {
        for sectors in 3...12 {
            for steps in 1...4 {
                let ring: Mesh = try Mesh.sectorRing(around: Vec3(0, 0, 0), inner: 0.5, outer: 1.0,
                                                     heights: alternatingHeights(sectors), share: 0.9,
                                                     firstSpoke: 0, steps: steps)
                #expect(ring.positions.count == 6 * sectors * (2 * steps + 2), "S \(sectors) steps \(steps)")
                #expect(ring.triangleCount == sectors * (8 * steps + 4), "S \(sectors) steps \(steps)")
            }
        }
        let twelve: Mesh = try Mesh.sectorRing(around: Vec3(0, 0, 0), inner: 0.5, outer: 1.0,
                                               heights: alternatingHeights(12), share: 0.9, firstSpoke: 0,
                                               steps: 4)
        #expect(twelve.positions.count == 720)
        #expect(twelve.triangleCount == 432)
    }

    @Test func validatesClosed() throws {
        for share in [0.8, 0.9] {
            for sectors in [3, 12] {
                let ring: Mesh = try Mesh.sectorRing(around: Vec3(1.5, 0.28, -2.25), inner: 0.5, outer: 1.0,
                                                     heights: alternatingHeights(sectors), share: share,
                                                     firstSpoke: 1, steps: 4)
                let report: MeshReport = ring.validate(requireClosed: true)
                #expect(report.isValid, "share \(share) S \(sectors): \(report)")
                #expect(report.summary.boundaryEdges == 0, "share \(share) S \(sectors)")
            }
        }
    }

    @Test func hueZeroPointsNorth() throws {
        let base: Vec3 = Vec3(1.5, 0.28, -2.25)
        let steps: Int = 4
        let perSector: Int = 6 * (2 * steps + 2)
        let ring: Mesh = try Mesh.sectorRing(around: base, inner: 0.5, outer: 1.0, heights: alternatingHeights(12),
                                             share: 0.8, firstSpoke: 0, steps: steps)
        // Sector 0 of first spoke 0 points to −z ("north").
        let north: (x: Double, z: Double) = centroidDirection(ring, count: perSector, base: base)
        #expect(abs(north.x) < 1e-12)
        #expect(abs(north.z + 1) < 1e-12)
        // Clockwise seen from above: sector 3 of 12 points to +x.
        let east: Mesh = try Mesh.sectorRing(around: base, inner: 0.5, outer: 1.0, heights: alternatingHeights(12),
                                             share: 0.8, firstSpoke: 3, steps: steps)
        let third: (x: Double, z: Double) = centroidDirection(east, count: perSector, base: base)
        #expect(abs(third.x - 1) < 1e-12)
        #expect(abs(third.z) < 1e-12)
        // The same sector read as the fourth sector of the ring of first spoke 0.
        var sx: Double = 0
        var sz: Double = 0
        for k in (3 * perSector)..<(4 * perSector) {
            sx += ring.positions[k].x - base.x
            sz += ring.positions[k].z - base.z
        }
        let length: Double = (sx * sx + sz * sz).squareRoot()
        #expect(abs(sx / length - 1) < 1e-12)
        #expect(abs(sz / length) < 1e-12)
    }

    @Test func toothBaseIsExact() throws {
        let toothCentre: Double = 0.17
        let toothDepth: Double = 0.06
        let toothBase: Double = toothCentre - toothDepth / 2
        let rebuilt: Double = toothBase + toothDepth / 2
        #expect(rebuilt == toothCentre)
        let sectors: Int = 12
        let inner: Double = 0.5
        let toothHalf: Double = 0.30 * (2 * Double.pi / Double(sectors)) / 2
        for offset in 0..<sectors {
            let ring: Mesh = try Mesh.sectorRing(around: Vec3(0, toothBase, 0), inner: inner + 0.38,
                                                 outer: inner + 0.48,
                                                 heights: Array(repeating: 0.06, count: sectors), share: 0.30,
                                                 firstSpoke: offset, steps: 1)
            var teeth: [Mesh] = []
            for sector in 0..<sectors {
                let phi: Double = Double.pi / 2 - 2 * Double.pi * Double((sector + offset) % sectors)
                    / Double(sectors)
                let outline: [Vec2] = try MeshOutline.annularSector(inner: inner + 0.38, outer: inner + 0.48,
                                                                    from: phi - toothHalf, to: phi + toothHalf,
                                                                    steps: 1)
                teeth.append(try Mesh.flatPrism(outline: outline, depth: 0.06, centre: Vec3(0, 0.17, 0)))
            }
            #expect(ring.digest == (try Mesh.merged(teeth)).digest, "offset \(offset)")
        }
    }

    @Test func refusals() {
        let base: Vec3 = Vec3(0, 0, 0)
        let six: [Double] = alternatingHeights(6)
        #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
            try Mesh.sectorRing(around: base, inner: 0.5, outer: 1.0, heights: [], share: 0.9, firstSpoke: 0,
                                steps: 2)
        })
        #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
            try Mesh.sectorRing(around: Vec3(.nan, 0, 0), inner: 0.5, outer: 1.0, heights: six, share: 0.9,
                                firstSpoke: 0, steps: 2)
        })
        for share in [0, -0.1, 1.1, Double.nan] {
            #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
                try Mesh.sectorRing(around: base, inner: 0.5, outer: 1.0, heights: six, share: share,
                                    firstSpoke: 0, steps: 2)
            }, "share \(share)")
        }
        for firstSpoke in [-1, 6] {
            #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
                try Mesh.sectorRing(around: base, inner: 0.5, outer: 1.0, heights: six, share: 0.9,
                                    firstSpoke: firstSpoke, steps: 2)
            }, "firstSpoke \(firstSpoke)")
        }
        // The builders' refusals pass through: a zero height (the prism) and inner >= outer (the outline).
        #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
            try Mesh.sectorRing(around: base, inner: 0.5, outer: 1.0, heights: [0.06, 0, 0.06], share: 0.9,
                                firstSpoke: 0, steps: 2)
        })
        #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
            try Mesh.sectorRing(around: base, inner: 1.0, outer: 1.0, heights: six, share: 0.9, firstSpoke: 0,
                                steps: 2)
        })
    }
}
