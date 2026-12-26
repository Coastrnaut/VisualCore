// MeshCapsulePinTests.swift — feature R04-F04 T-R04F04-004: three capsules, one per helper axis of
// `Mesh.orthonormalFrame`, pinned before any source of the feature changes. The file is not edited afterwards.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("MeshCapsulePinTests")
struct MeshCapsulePinTests {
    @Test func helperAxisY() throws {
        let mesh: Mesh = try Mesh.capsule(from: Vec3(-1, 0.5, 2), to: Vec3(3, -1, 0), radius: 0.4, segments: 8)
        #expect(mesh.positions.count == 274)
        #expect(mesh.indices.count == 1_536)
        #expect(mesh.digest == "b3d87d11ab426d651f75db51c2da23a36016b463d968ccdfbd0a3135c7a38c71")
    }

    @Test func helperAxisX() throws {
        let mesh: Mesh = try Mesh.capsule(from: Vec3(0, -0.22, 0), to: Vec3(0, 0.22, 0), radius: 0.025, segments: 4)
        #expect(mesh.positions.count == 74)
        #expect(mesh.indices.count == 384)
        #expect(mesh.digest == "ad2af17c86c6ef497d799bd6a3706210dc4a806af54bd300d9763bc3deaae3d3")
    }

    @Test func helperAxisZ() throws {
        let mesh: Mesh = try Mesh.capsule(from: Vec3(-1, 0.5, 0), to: Vec3(1, -0.25, 0), radius: 0.04, segments: 6)
        #expect(mesh.positions.count == 158)
        #expect(mesh.indices.count == 864)
        #expect(mesh.digest == "f3c9ada17bad4eb73aae3c6ca10059253269cb35f6e3450df7bcc675f4b4da23")
    }
}
