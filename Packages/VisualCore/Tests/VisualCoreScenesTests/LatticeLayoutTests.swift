// LatticeLayoutTests.swift — feature R03-G18-04 T-R03G1804-003 (research D0, contract §1; checklist CHK020): the
// shared lattice layout lifted from Photon Orchard's scene compiler places every cell with Photon Orchard's own
// expression bit for bit, maps the lattice axes by a proper rotation, builds the bed as the direct flat prism call
// (same positions, same digest), spans the margin as a closed solid and refuses bad input. Fixtures are literal cases;
// no seed.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// Every lattice size with sides 1 … 4 per axis, in x, y, z order.
private func allSizes() -> [GridPoint] {
    var sizes: [GridPoint] = []
    for sx in 1...4 {
        for sy in 1...4 {
            for sz in 1...4 { sizes.append(GridPoint(x: sx, y: sy, z: sz)) }
        }
    }
    return sizes
}

/// Photon Orchard's ground slab written as the direct call (PhotonOrchardSceneCompiler.swift `groundMesh(size:)`).
private func directBed(size: GridPoint, margin: Double, thickness: Double) throws(MeshError) -> Mesh {
    let halfX: Double = Double(size.x) / 2 + margin
    let halfZ: Double = Double(size.y) / 2 + margin
    let outline: [Vec2] = [Vec2(-halfX, -halfZ), Vec2(halfX, -halfZ), Vec2(halfX, halfZ), Vec2(-halfX, halfZ)]
    return try Mesh.flatPrism(outline: outline, depth: thickness, centre: Vec3(0, thickness / 2, 0))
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

@Suite struct LatticeLayoutTests {
    @Test func cellCentreEqualsTheFormula() {
        var cells: Int = 0
        for size in allSizes() {
            for x in 0..<size.x {
                for y in 0..<size.y {
                    for z in 0..<size.z {
                        let cell: GridPoint = GridPoint(x: x, y: y, z: z)
                        let centre: Vec3 = LatticeLayout.cellCentre(cell, size: size, lift: 0.70)
                        let ex: Double = Double(cell.x) - Double(size.x - 1) / 2
                        let ey: Double = 0.70 + Double(cell.z)
                        let ez: Double = Double(size.y - 1) / 2 - Double(cell.y)
                        #expect(centre.x.bitPattern == ex.bitPattern, "size \(size) cell \(cell)")
                        #expect(centre.y.bitPattern == ey.bitPattern, "size \(size) cell \(cell)")
                        #expect(centre.z.bitPattern == ez.bitPattern, "size \(size) cell \(cell)")
                        cells += 1
                    }
                }
            }
        }
        #expect(cells == 1_000)
    }

    @Test func axesAreAProperRotation() {
        let size: GridPoint = GridPoint(x: 3, y: 4, z: 2)
        let origin: Vec3 = LatticeLayout.cellCentre(GridPoint(x: 1, y: 1, z: 0), size: size, lift: 0.70)
        let stepX: Vec3 = LatticeLayout.cellCentre(GridPoint(x: 2, y: 1, z: 0), size: size, lift: 0.70) - origin
        let stepY: Vec3 = LatticeLayout.cellCentre(GridPoint(x: 1, y: 2, z: 0), size: size, lift: 0.70) - origin
        let stepZ: Vec3 = LatticeLayout.cellCentre(GridPoint(x: 1, y: 1, z: 1), size: size, lift: 0.70) - origin
        #expect(stepX == Vec3(1, 0, 0))
        #expect(stepY == Vec3(0, 0, -1))
        #expect(stepZ == Vec3(0, 1, 0))
        // Triple product stepX · (stepY × stepZ) = +1: a proper rotation, no mirror.
        let cross: Vec3 = Vec3(stepY.y * stepZ.z - stepY.z * stepZ.y, stepY.z * stepZ.x - stepY.x * stepZ.z,
                               stepY.x * stepZ.y - stepY.y * stepZ.x)
        let triple: Double = stepX.x * cross.x + stepX.y * cross.y + stepX.z * cross.z
        #expect(triple == 1)
    }

    @Test func bedEqualsTheFlatPrism() throws {
        for size in allSizes() where size.z == 1 {
            let bed: Mesh = try LatticeLayout.bed(size: size, margin: 0.30, thickness: 0.10)
            let direct: Mesh = try directBed(size: size, margin: 0.30, thickness: 0.10)
            #expect(bed.positions.count == direct.positions.count, "size \(size)")
            var equal: Bool = bed.positions.count == direct.positions.count
            for k in 0..<min(bed.positions.count, direct.positions.count) {
                let a: Vec3 = bed.positions[k]
                let b: Vec3 = direct.positions[k]
                if a.x.bitPattern != b.x.bitPattern || a.y.bitPattern != b.y.bitPattern
                    || a.z.bitPattern != b.z.bitPattern { equal = false }
            }
            #expect(equal, "size \(size)")
            #expect(bed.digest == direct.digest, "size \(size)")
        }
    }

    @Test func bedSpansTheMarginAndIsClosed() throws {
        for size in allSizes() where size.z == 1 {
            let bed: Mesh = try LatticeLayout.bed(size: size, margin: 0.30, thickness: 0.10)
            #expect(bed.positions.count == 24, "size \(size)")
            #expect(bed.triangleCount == 12, "size \(size)")
            let halfX: Double = Double(size.x) / 2 + 0.30
            let halfZ: Double = Double(size.y) / 2 + 0.30
            var minX: Double = .infinity
            var maxX: Double = -.infinity
            var minY: Double = .infinity
            var maxY: Double = -.infinity
            var minZ: Double = .infinity
            var maxZ: Double = -.infinity
            for p in bed.positions {
                minX = min(minX, p.x)
                maxX = max(maxX, p.x)
                minY = min(minY, p.y)
                maxY = max(maxY, p.y)
                minZ = min(minZ, p.z)
                maxZ = max(maxZ, p.z)
            }
            #expect(abs(minX + halfX) < 1e-12 && abs(maxX - halfX) < 1e-12, "size \(size)")
            #expect(abs(minZ + halfZ) < 1e-12 && abs(maxZ - halfZ) < 1e-12, "size \(size)")
            #expect(abs(minY) < 1e-12 && abs(maxY - 0.10) < 1e-12, "size \(size)")
            let report: MeshReport = bed.validate(requireClosed: true)
            #expect(report.isValid, "size \(size): \(report)")
            #expect(report.summary.boundaryEdges == 0, "size \(size)")
        }
    }

    @Test func refusals() {
        let three: GridPoint = GridPoint(x: 3, y: 3, z: 2)
        for size in [GridPoint(x: 0, y: 3, z: 2), GridPoint(x: 3, y: 0, z: 2)] {
            #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
                try LatticeLayout.bed(size: size, margin: 0.30, thickness: 0.10)
            }, "size \(size)")
        }
        for margin in [-0.1, Double.nan, Double.infinity] {
            #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
                try LatticeLayout.bed(size: three, margin: margin, thickness: 0.10)
            }, "margin \(margin)")
        }
        #expect(throwsInvalidInput { () throws(MeshError) -> Mesh in
            try LatticeLayout.bed(size: three, margin: 0.30, thickness: 0)
        })
    }
}
