// MeshHeightRampTests — feature R03-G07-05 T-R03G0705-003 (agent A) (research D1; contracts/look.md). `ramped` on a
// 3 × 3 surface with heights −2 … 2 along (0, 0, 1) at plane 0.5, scale 1 writes uv.x = (clamp((z − 0.5) ÷ 1, −1, 1)
// + 1) ÷ 2 per vertex and keeps positions, normals, indices and uv.y bit-equal; along (0, 1, 0) it reads y; scales 0,
// −1, NaN, +∞ and −∞ give 0.5 everywhere; a NaN or infinite position gives 0.5, never NaN; values clamp to 0 and 1
// beyond ±scale; `ramp(_:plane:scale:)` equals each vertex's uv.x; a uv count other than the position count gives one
// uv per position (missing uv.y = 0); and Ripple Clockwork's inline rule equals `ramped(axis: (0, 0, 1))` bit for bit
// over a 33 × 33 grid of heights with amplitudes 0, 0.25, 1.5 and planes −0.3, 0, 0.7. Fixed inputs only, plain
// loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// A 3 × 3 open surface over u, v in 0 … 1 with x = u, y = v and z = −2 + 2u + 2v (heights −2 … 2).
private func threeByThree() throws -> Mesh {
    try Mesh.surface(columns: 2, rows: 2, closedU: false, closedV: false) { (u: Double, v: Double) -> Vec3 in
        Vec3(u, v, -2 + 2 * u + 2 * v)
    }
}

/// A 33 × 33 open surface whose 1,089 heights run from −2 to 2 in distinct steps.
private func thirtyThreeGrid() throws -> Mesh {
    try Mesh.surface(columns: 32, rows: 32, closedU: false, closedV: false) { (u: Double, v: Double) -> Vec3 in
        Vec3(u, v, -2 + 4 * (u + 32 * v) / 33)
    }
}

/// Records an issue unless positions, normals, indices and uv.y of `ramped` are bit-equal to those of `mesh`.
private func expectKept(_ ramped: Mesh, _ mesh: Mesh) {
    #expect(ramped.indices == mesh.indices)
    #expect(ramped.positions.count == mesh.positions.count)
    #expect(ramped.normals.count == mesh.normals.count)
    #expect(ramped.uvs.count == mesh.uvs.count)
    for index in 0..<mesh.positions.count {
        let a: Vec3 = ramped.positions[index]
        let b: Vec3 = mesh.positions[index]
        #expect(a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern
                && a.z.bitPattern == b.z.bitPattern, "position \(index)")
    }
    for index in 0..<mesh.normals.count {
        let a: Vec3 = ramped.normals[index]
        let b: Vec3 = mesh.normals[index]
        #expect(a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern
                && a.z.bitPattern == b.z.bitPattern, "normal \(index)")
    }
    for index in 0..<min(ramped.uvs.count, mesh.uvs.count) {
        #expect(ramped.uvs[index].y.bitPattern == mesh.uvs[index].y.bitPattern, "uv.y \(index)")
    }
}

@Suite("MeshHeightRamp") struct MeshHeightRampTests {
    @Test func rampedAlongZWritesTheClampedHeight() throws {
        let mesh: Mesh = try threeByThree()
        #expect(mesh.positions.count == 9)
        let ramped: Mesh = MeshHeightRamp.ramped(mesh, axis: Vec3(0, 0, 1), plane: 0.5, scale: 1)
        expectKept(ramped, mesh)
        // Heights in vertex order: −2, −1, 0, −1, 0, 1, 0, 1, 2.
        let expected: [Double] = [0, 0, 0.25, 0, 0.25, 0.75, 0.25, 0.75, 1]
        for index in 0..<9 {
            let z: Double = mesh.positions[index].z
            let rule: Double = (min(max((z - 0.5) / 1, -1), 1) + 1) / 2
            #expect(ramped.uvs[index].x == expected[index], "vertex \(index)")
            #expect(ramped.uvs[index].x.bitPattern == rule.bitPattern, "vertex \(index)")
            let single: Double = MeshHeightRamp.ramp(z, plane: 0.5, scale: 1)
            #expect(ramped.uvs[index].x.bitPattern == single.bitPattern, "vertex \(index)")
        }
    }

    @Test func rampedAlongYReadsY() throws {
        let mesh: Mesh = try threeByThree()
        let ramped: Mesh = MeshHeightRamp.ramped(mesh, axis: Vec3(0, 1, 0), plane: 0.5, scale: 1)
        expectKept(ramped, mesh)
        // y in vertex order: 0, 0, 0, 0.5, 0.5, 0.5, 1, 1, 1.
        let expected: [Double] = [0.25, 0.25, 0.25, 0.5, 0.5, 0.5, 0.75, 0.75, 0.75]
        for index in 0..<9 {
            #expect(ramped.uvs[index].x == expected[index], "vertex \(index)")
            let single: Double = MeshHeightRamp.ramp(mesh.positions[index].y, plane: 0.5, scale: 1)
            #expect(ramped.uvs[index].x.bitPattern == single.bitPattern, "vertex \(index)")
        }
    }

    @Test func rampEqualsEachVertexOnATiltedAxis() throws {
        let mesh: Mesh = try thirtyThreeGrid()
        let axis: Vec3 = Vec3(0.6, 0, 0.8)
        let ramped: Mesh = MeshHeightRamp.ramped(mesh, axis: axis, plane: 0.1, scale: 0.75)
        expectKept(ramped, mesh)
        for index in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[index]
            let height: Double = p.x * axis.x + p.y * axis.y + p.z * axis.z
            let single: Double = MeshHeightRamp.ramp(height, plane: 0.1, scale: 0.75)
            #expect(ramped.uvs[index].x.bitPattern == single.bitPattern, "vertex \(index)")
            #expect(ramped.uvs[index].x >= 0 && ramped.uvs[index].x <= 1, "vertex \(index)")
        }
    }

    @Test func noScaleGivesOneHalfEverywhere() throws {
        let mesh: Mesh = try threeByThree()
        let scales: [Double] = [0, -0.0, -1, Double.nan, Double.infinity, -Double.infinity]
        for scale in scales {
            let ramped: Mesh = MeshHeightRamp.ramped(mesh, axis: Vec3(0, 0, 1), plane: 0.5, scale: scale)
            expectKept(ramped, mesh)
            for index in 0..<mesh.positions.count {
                #expect(ramped.uvs[index].x == 0.5, "scale \(scale) vertex \(index)")
            }
            #expect(MeshHeightRamp.ramp(3, plane: 0.5, scale: scale) == 0.5, "scale \(scale)")
            #expect(MeshHeightRamp.ramp(-3, plane: 0.5, scale: scale) == 0.5, "scale \(scale)")
        }
    }

    @Test func nonFinitePositionGivesOneHalfNeverNaN() {
        let positions: [Vec3] = [Vec3(Double.nan, 0, 0), Vec3(0, 0, Double.nan), Vec3(Double.infinity, 0, 1),
                                 Vec3(0, Double.nan, 2)]
        let normals: [Vec3] = [Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1)]
        let uvs: [Vec2] = [Vec2(0.1, 0.2), Vec2(0.3, 0.4), Vec2(0.5, 0.6), Vec2(0.7, 0.8)]
        let mesh: Mesh = Mesh(positions: positions, normals: normals, uvs: uvs, indices: [0, 1, 2])
        let ramped: Mesh = MeshHeightRamp.ramped(mesh, axis: Vec3(0, 0, 1), plane: 0, scale: 1)
        expectKept(ramped, mesh)
        for index in 0..<4 {
            #expect(!ramped.uvs[index].x.isNaN, "vertex \(index)")
            #expect(ramped.uvs[index].x == 0.5, "vertex \(index)")
        }
        #expect(MeshHeightRamp.ramp(Double.nan, plane: 0, scale: 1) == 0.5)
        #expect(MeshHeightRamp.ramp(0, plane: Double.nan, scale: 1) == 0.5)
    }

    @Test func valuesClampBeyondTheScale() {
        #expect(MeshHeightRamp.ramp(1, plane: 0, scale: 1) == 1)
        #expect(MeshHeightRamp.ramp(-1, plane: 0, scale: 1) == 0)
        #expect(MeshHeightRamp.ramp(10, plane: 0, scale: 1) == 1)
        #expect(MeshHeightRamp.ramp(-10, plane: 0, scale: 1) == 0)
        #expect(MeshHeightRamp.ramp(2.5, plane: 0.5, scale: 0.25) == 1)
        #expect(MeshHeightRamp.ramp(-2.5, plane: 0.5, scale: 0.25) == 0)
        #expect(MeshHeightRamp.ramp(Double.infinity, plane: 0, scale: 1) == 1)
        #expect(MeshHeightRamp.ramp(-Double.infinity, plane: 0, scale: 1) == 0)
        #expect(MeshHeightRamp.ramp(Double.greatestFiniteMagnitude, plane: -Double.greatestFiniteMagnitude,
                                    scale: 1) == 1)
        #expect(MeshHeightRamp.ramp(0.5, plane: 0.5, scale: 1) == 0.5)
    }

    @Test func oneUvPerPositionWhenCountsDiffer() {
        let positions: [Vec3] = [Vec3(0, 0, -1), Vec3(0, 0, 0), Vec3(0, 0, 1)]
        let normals: [Vec3] = [Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1)]
        let short: Mesh = Mesh(positions: positions, normals: normals, uvs: [Vec2(0.9, 0.3)], indices: [0, 1, 2])
        let fromShort: Mesh = MeshHeightRamp.ramped(short, axis: Vec3(0, 0, 1), plane: 0, scale: 1)
        #expect(fromShort.uvs.count == 3)
        let expected: [Double] = [0, 0.5, 1]
        let expectedY: [Double] = [0.3, 0, 0]
        for index in 0..<3 {
            #expect(fromShort.uvs[index].x == expected[index], "short vertex \(index)")
            #expect(fromShort.uvs[index].y == expectedY[index], "short vertex \(index)")
        }
        let longUvs: [Vec2] = [Vec2(0, 0.1), Vec2(0, 0.2), Vec2(0, 0.3), Vec2(0, 0.4)]
        let long: Mesh = Mesh(positions: positions, normals: normals, uvs: longUvs, indices: [0, 1, 2])
        let fromLong: Mesh = MeshHeightRamp.ramped(long, axis: Vec3(0, 0, 1), plane: 0, scale: 1)
        #expect(fromLong.uvs.count == 3)
        for index in 0..<3 {
            #expect(fromLong.uvs[index].x == expected[index], "long vertex \(index)")
            #expect(fromLong.uvs[index].y.bitPattern == longUvs[index].y.bitPattern, "long vertex \(index)")
        }
        #expect(fromLong.positions == positions)
        #expect(fromLong.indices == [0, 1, 2])
    }

    @Test func equalsRippleClockworkInlineRuleBitForBit() throws {
        let mesh: Mesh = try thirtyThreeGrid()
        #expect(mesh.positions.count == 33 * 33)
        let amplitudes: [Double] = [0, 0.25, 1.5]
        let planes: [Double] = [-0.3, 0, 0.7]
        for amplitude in amplitudes {
            for planeZ in planes {
                // Ripple Clockwork's inline loop (ClockRippleSheet), copied verbatim.
                var inline: Mesh = mesh
                for index in 0..<inline.positions.count {
                    let s: Double = amplitude > 0
                        ? min(max((inline.positions[index].z - planeZ) / amplitude, -1), 1) : 0
                    inline.uvs[index] = Vec2((s + 1) / 2, inline.uvs[index].y)
                }
                let shared: Mesh = MeshHeightRamp.ramped(mesh, axis: Vec3(0, 0, 1), plane: planeZ, scale: amplitude)
                expectKept(shared, mesh)
                #expect(shared.uvs.count == inline.uvs.count)
                for index in 0..<inline.uvs.count {
                    #expect(shared.uvs[index].x.bitPattern == inline.uvs[index].x.bitPattern,
                            "amplitude \(amplitude) plane \(planeZ) vertex \(index)")
                    #expect(shared.uvs[index].y.bitPattern == inline.uvs[index].y.bitPattern,
                            "amplitude \(amplitude) plane \(planeZ) vertex \(index)")
                }
            }
        }
    }
}
