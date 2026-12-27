// MeshFrameTests.swift — feature R04-F04 T-R04F04-007 (lift L1; FR-R04F04-001, FR-R04F04-002, FR-R04F04-011;
// SC-R04F04-001, SC-R04F04-005; contract
// specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l1-frame-placement.md §Tests). Placed cubes carry the
// digests of the feature's independent model and stay closed; every refusal is typed; the 1e-9 tolerance accepts each
// frame of `Mesh.orthonormalFrame`; a capsule about 1e-160 long is still built, so it never goes through the checks.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("MeshFrameTests")
struct MeshFrameTests {
    static let origin: Vec3 = Vec3(0, 0, 0)
    static let x: Vec3 = Vec3(1, 0, 0)
    static let y: Vec3 = Vec3(0, 1, 0)
    static let z: Vec3 = Vec3(0, 0, 1)

    /// Whether `body` throws `MeshError.invalidInput`; any other end is recorded with `label`.
    private func refuses(_ label: String, _ body: () throws -> Mesh) {
        do {
            _ = try body()
            Issue.record("\(label): a mesh came back")
        } catch {
            guard case MeshError.invalidInput = error else {
                Issue.record("\(label): \(error)")
                return
            }
        }
    }

    /// The cube's texture coordinates and indices are kept and the mesh is valid and closed.
    private func checkPlaced(_ mesh: Mesh, digest: String) {
        let cube: Mesh = Mesh.cube()
        #expect(mesh.digest == digest)
        #expect(mesh.uvs == cube.uvs)
        #expect(mesh.indices == cube.indices)
        let report: MeshReport = mesh.validate(requireClosed: true)
        #expect(report.isValid, "\(report)")
    }

    // MARK: - Digests

    @Test func alignedAlongOneTwoTwo() throws {
        let mesh: Mesh = try Mesh.cube().aligned(along: Vec3(1, 2, 2), at: Vec3(1, 2, 3))
        checkPlaced(mesh, digest: "01cc5914d4da7a117b73cf4eefd2cbbfee698a291b04bc5aba99beac8d956ceb")
    }

    @Test func framedCyclicWithScale() throws {
        let mesh: Mesh = try Mesh.cube().framed(origin: Vec3(-1, 0.5, 4), x: Self.z, y: Self.x, z: Self.y, scale: 2.5)
        checkPlaced(mesh, digest: "540cb35372e5e457e30f15609d26c676a566533a0cf8c283efb3529c9b83bf31")
    }

    @Test func alignedAlongZWithScale() throws {
        let mesh: Mesh = try Mesh.cube().aligned(along: Vec3(0, 0, 3), at: Self.origin, scale: 0.75)
        checkPlaced(mesh, digest: "0b2fc5ff9ce8bc355519c937f207703b0d25d4ec850ca38d84b9dedf63325c79")
    }

    @Test func identityFrameChangesNothing() throws {
        let cube: Mesh = Mesh.cube()
        let mesh: Mesh = try cube.framed(origin: Self.origin, x: Self.x, y: Self.y, z: Self.z)
        #expect(mesh == cube)
        checkPlaced(mesh, digest: "b480169715d578c85a67d1817629ad16c2448101954d4f3e606fc2a32899e682")
    }

    @Test func emptyMeshStaysEmpty() throws {
        let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        let framed: Mesh = try empty.framed(origin: Vec3(1, 2, 3), x: Self.z, y: Self.x, z: Self.y, scale: 2)
        let aligned: Mesh = try empty.aligned(along: Vec3(1, 2, 2), at: Vec3(1, 2, 3))
        #expect(framed == empty)
        #expect(aligned == empty)
    }

    /// Finite inputs whose product overflows are not refused; the mesh check reports the vertices that are not finite.
    @Test func overflowIsReportedByTheMeshCheck() throws {
        let far: Double = 1.7e308
        let mesh: Mesh = try Mesh.cube().framed(origin: Vec3(far, 0, 0), x: Self.x, y: Self.y, z: Self.z, scale: far)
        #expect(mesh.positions.contains { !$0.isFinite })
        #expect(!mesh.validate().isValid)
    }

    // MARK: - Refusals

    @Test func framedRefusals() {
        let cube: Mesh = Mesh.cube()
        refuses("origin") {
            try cube.framed(origin: Vec3(0, .infinity, 0), x: Self.x, y: Self.y, z: Self.z)
        }
        refuses("axis x") {
            try cube.framed(origin: Self.origin, x: Vec3(.nan, 0, 0), y: Self.y, z: Self.z)
        }
        refuses("axis z") {
            try cube.framed(origin: Self.origin, x: Self.x, y: Self.y, z: Vec3(0, 0, .infinity))
        }
        let scales: [Double] = [0, -1, .nan, .infinity]
        for scale in scales {
            refuses("scale \(scale)") {
                try cube.framed(origin: Self.origin, x: Self.x, y: Self.y, z: Self.z, scale: scale)
            }
        }
        let long: Double = 1 + 1e-6
        refuses("length x") {
            try cube.framed(origin: Self.origin, x: Self.x * long, y: Self.y, z: Self.z)
        }
        refuses("length y") {
            try cube.framed(origin: Self.origin, x: Self.x, y: Self.y * long, z: Self.z)
        }
        refuses("length z") {
            try cube.framed(origin: Self.origin, x: Self.x, y: Self.y, z: Self.z * long)
        }
        let skew: Vec3 = Vec3(0.6, 0.8, 0)
        refuses("skew x y") {
            try cube.framed(origin: Self.origin, x: skew, y: Self.y, z: Self.z)
        }
        refuses("skew y z") {
            try cube.framed(origin: Self.origin, x: Self.x, y: Vec3(0, 0.6, 0.8), z: Self.z)
        }
        refuses("skew z x") {
            try cube.framed(origin: Self.origin, x: Self.x, y: Self.y, z: Vec3(0.6, 0, 0.8))
        }
        refuses("mirror") {
            try cube.framed(origin: Self.origin, x: Self.x, y: Self.y, z: Vec3(0, 0, -1))
        }
    }

    @Test func alignedRefusals() {
        let cube: Mesh = Mesh.cube()
        refuses("zero direction") { try cube.aligned(along: Vec3(0, 0, 0), at: Self.origin) }
        refuses("direction") { try cube.aligned(along: Vec3(0, .nan, 1), at: Self.origin) }
        refuses("origin") { try cube.aligned(along: Self.y, at: Vec3(.nan, 0, 0)) }
        refuses("scale") { try cube.aligned(along: Self.y, at: Self.origin, scale: 0) }
    }

    @Test func refusalsComeInTheStatedOrder() {
        let cube: Mesh = Mesh.cube()
        let bad: Vec3 = Vec3(.nan, 0, 0)
        let mirror: Vec3 = Vec3(0, 0, -1)
        // Each call holds every later fault too, so the message names the first check that applies.
        #expect(throws: MeshError.invalidInput("frame origin must be finite")) {
            _ = try cube.framed(origin: bad, x: bad, y: Self.y, z: mirror, scale: 0)
        }
        #expect(throws: MeshError.invalidInput("frame axes must be finite")) {
            _ = try cube.framed(origin: Self.origin, x: bad, y: Self.y * 2, z: mirror, scale: 0)
        }
        #expect(throws: MeshError.invalidInput("frame scale must be finite and positive")) {
            _ = try cube.framed(origin: Self.origin, x: Self.x * 2, y: Self.x, z: mirror, scale: 0)
        }
        #expect(throws: MeshError.invalidInput("frame axes must have unit length")) {
            _ = try cube.framed(origin: Self.origin, x: Self.x * 2, y: Self.x, z: mirror)
        }
        #expect(throws: MeshError.invalidInput("frame axes must be perpendicular")) {
            _ = try cube.framed(origin: Self.origin, x: Self.x, y: Self.x, z: mirror)
        }
        #expect(throws: MeshError.invalidInput("frame must be right-handed")) {
            _ = try cube.framed(origin: Self.origin, x: Self.x, y: Self.y, z: mirror)
        }
        #expect(throws: MeshError.invalidInput("mesh direction must be finite and not zero")) {
            _ = try cube.aligned(along: Vec3(0, 0, 0), at: bad, scale: 0)
        }
    }

    // MARK: - Tolerance and range

    @Test func toleranceOfTheFrame() throws {
        let cube: Mesh = Mesh.cube()
        let accepted: [Vec3] = [Vec3(1 + 1e-10, 0, 0), Vec3(1, 1e-10, 0)]
        for axis in accepted {
            let mesh: Mesh = try cube.framed(origin: Self.origin, x: axis, y: Self.y, z: Self.z)
            #expect(mesh.positions.count == cube.positions.count)
        }
        let refused: [Vec3] = [Vec3(1 + 1e-8, 0, 0), Vec3(1, 1e-8, 0)]
        for axis in refused {
            refuses("\(axis)") { try cube.framed(origin: Self.origin, x: axis, y: Self.y, z: Self.z) }
        }
    }

    @Test func orthonormalFramesAreAccepted() throws {
        let cube: Mesh = Mesh.cube()
        // Helper axis x, y, z; the ties x = y, y = z, x = z and all three; a component of 1e-12; negative components.
        let directions: [Vec3] = [
            Vec3(1, 2, 3), Vec3(3, 1, 2), Vec3(3, 2, 1), Vec3(1, 1, 2), Vec3(2, 1, 1), Vec3(1, 2, 1), Vec3(1, 1, 1),
            Vec3(1, 0, 0), Vec3(0, 1, 0), Vec3(0, 0, 1), Vec3(1e-12, 1, 1), Vec3(1, 1e-12, 1), Vec3(1, 1, 1e-12),
            Vec3(1, 1e-12, 0), Vec3(-1, 2, -3), Vec3(-3, -1, -2),
        ]
        for direction in directions {
            let d: Vec3 = direction.normalized
            let frame: (e1: Vec3, e2: Vec3) = Mesh.orthonormalFrame(d)
            let framed: Mesh = try cube.framed(origin: Self.origin, x: frame.e1, y: d, z: frame.e2)
            let aligned: Mesh = try cube.aligned(along: direction, at: Self.origin)
            #expect(framed == aligned, "\(direction)")
            #expect(framed.validate(requireClosed: true).isValid, "\(direction)")
            // Face 2 of the cube is its +y face: vertices 8 … 11 carry the normal that becomes the direction.
            #expect((framed.normals[8] - d).length < 1e-15, "\(direction)")
        }
    }

    @Test func rangeOfTheDirectionLength() throws {
        let cube: Mesh = Mesh.cube()
        let direction: Vec3 = Vec3(1, 2, 2)
        let accepted: [Double] = [1e-150, 1e150]
        for factor in accepted {
            let mesh: Mesh = try cube.aligned(along: direction * factor, at: Self.origin)
            #expect(mesh.validate(requireClosed: true).isValid, "\(factor)")
        }
        let refused: [Double] = [1e-160, 1e155]
        for factor in refused {
            refuses("\(factor)") { try cube.aligned(along: direction * factor, at: Self.origin) }
        }
    }

    // MARK: - The unchecked loop

    @Test func tinyCapsuleIsStillBuilt() throws {
        let end: Vec3 = Vec3(1, 2, 2) * 1e-160
        let mesh: Mesh = try Mesh.capsule(from: Self.origin, to: end, radius: 0.25, segments: 4)
        // The two side rings weld into one, so there are 65 vertices and not the 74 of a longer capsule.
        #expect(mesh.positions.count == 65)
        #expect(mesh.indices.count == 336)
        for position in mesh.positions { #expect(position.isFinite) }
        for normal in mesh.normals { #expect(normal.isFinite) }
        let axis: Vec3 = end / end.length
        let frame: (e1: Vec3, e2: Vec3) = Mesh.orthonormalFrame(axis)
        refuses("the same axis, checked") {
            try Mesh.cube().framed(origin: Self.origin, x: frame.e1, y: axis, z: frame.e2)
        }
    }
}
