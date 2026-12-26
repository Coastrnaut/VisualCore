// MeshLoftTests.swift — feature R04-F04 T-R04F04-016 (lift L4; FR-R04F04-008, FR-R04F04-009, FR-R04F04-011;
// SC-R04F04-004, SC-R04F04-005; contract
// specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l4-loft.md §Tests). A closed frustum and an open band
// carry the digests of the feature's independent model; the frustum faces outward; texture u ends at exactly 1; every
// refusal is typed, among them a pyramid apex on either loop and a loop length that overflows.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("MeshLoftTests")
struct MeshLoftTests {
    static let square: [Vec3] = [Vec3(-1, 0, -1), Vec3(-1, 0, 1), Vec3(1, 0, 1), Vec3(1, 0, -1)]
    static let halfSquare: [Vec3] = [
        Vec3(-0.5, 2, -0.5), Vec3(-0.5, 2, 0.5), Vec3(0.5, 2, 0.5), Vec3(0.5, 2, -0.5),
    ]
    static let line: [Vec3] = [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(2, 0, 0.5)]

    /// `points` with every y replaced by `y`.
    private func raised(_ points: [Vec3], to y: Double) -> [Vec3] {
        var result: [Vec3] = []
        for point in points { result.append(Vec3(point.x, y, point.z)) }
        return result
    }

    /// Whether `body` throws `MeshError.invalidInput` (whose text holds `words`); any other end is recorded.
    private func refuses(_ label: String, words: String = "", _ body: () throws -> Mesh) {
        do {
            _ = try body()
            Issue.record("\(label): a mesh came back")
        } catch {
            guard case MeshError.invalidInput(let text) = error else {
                Issue.record("\(label): \(error)")
                return
            }
            #expect(words.isEmpty || text.contains(words), "\(label): \(text)")
        }
    }

    // MARK: - Fixtures

    @Test func closedFrustum() throws {
        let mesh: Mesh = try Mesh.loft(lower: Self.square, upper: Self.halfSquare, closed: true)
        #expect(mesh.digest == "45f82917113932ddeb9a9f77270e77265f8383361cf86d6985899733966a9158")
        #expect(mesh.positions.count == 16)
        #expect(mesh.indices.count == 24)
        let report: MeshReport = mesh.validate()
        #expect(report.isValid, "\(report)")
        for k in 0..<4 {
            var sum: Vec3 = Vec3(0, 0, 0)
            for corner in 0..<4 {
                sum = sum + mesh.positions[4 * k + corner]
                #expect(mesh.normals[4 * k + corner] == mesh.normals[4 * k], "quad \(k)")
            }
            // Away from the y axis: along the quad's centre seen from the axis.
            let outward: Double = mesh.normals[4 * k].dot(Vec3(sum.x, 0, sum.z))
            #expect(outward > 0, "quad \(k)")
        }
    }

    @Test func openBand() throws {
        let mesh: Mesh = try Mesh.loft(lower: Self.line, upper: raised(Self.line, to: 1), closed: false)
        #expect(mesh.digest == "8d17dcb9fa8973d657574504b5a580e4b4a35f189eb67328bfc3f650b55de7b2")
        #expect(mesh.positions.count == 8)
        #expect(mesh.indices.count == 12)
        let report: MeshReport = mesh.validate()
        #expect(report.isValid, "\(report)")
    }

    @Test func textureCorners() throws {
        let frustum: Mesh = try Mesh.loft(lower: Self.square, upper: Self.halfSquare, closed: true)
        let band: Mesh = try Mesh.loft(lower: Self.line, upper: raised(Self.line, to: 1), closed: false)
        let meshes: [Mesh] = [frustum, band]
        for (index, mesh) in meshes.enumerated() {
            let quads: Int = mesh.positions.count / 4
            #expect(mesh.uvs[0] == Vec2(0, 0), "mesh \(index)")
            #expect(mesh.uvs[4 * quads - 3] == Vec2(1, 0), "mesh \(index)")
            #expect(mesh.uvs[4 * quads - 2] == Vec2(1, 1), "mesh \(index)")
            for k in 0..<quads {
                let a: Vec2 = mesh.uvs[4 * k]
                let b: Vec2 = mesh.uvs[4 * k + 1]
                let c: Vec2 = mesh.uvs[4 * k + 2]
                let d: Vec2 = mesh.uvs[4 * k + 3]
                #expect(a.y == 0 && b.y == 0 && c.y == 1 && d.y == 1, "mesh \(index) quad \(k)")
                #expect(a.x == d.x && b.x == c.x && a.x < b.x, "mesh \(index) quad \(k)")
                if k > 0 { #expect(mesh.uvs[4 * k - 3].x == a.x, "mesh \(index) quad \(k)") }
            }
        }
        // The square's sides are equal, so u steps by a quarter.
        #expect(frustum.uvs[4].x == 0.25 && frustum.uvs[8].x == 0.5 && frustum.uvs[12].x == 0.75)
    }

    @Test func twoPointsGiveOneQuad() throws {
        let lower: [Vec3] = [Vec3(0, 0, 0), Vec3(2, 0, 0)]
        let upper: [Vec3] = [Vec3(0, 3, 0), Vec3(2, 3, 0)]
        let mesh: Mesh = try Mesh.loft(lower: lower, upper: upper, closed: false)
        #expect(mesh.positions == [lower[0], lower[1], upper[1], upper[0]])
        #expect(mesh.normals == [Vec3](repeating: Vec3(0, 0, 1), count: 4))
        #expect(mesh.uvs == [Vec2(0, 0), Vec2(1, 0), Vec2(1, 1), Vec2(0, 1)])
        #expect(mesh.indices == [0, 1, 2, 0, 2, 3])
    }

    // MARK: - Refusals

    @Test func countAndPointRefusals() {
        let square: [Vec3] = Self.square
        let upper: [Vec3] = Self.halfSquare
        refuses("different counts") { try Mesh.loft(lower: square, upper: Array(upper[0..<3]), closed: true) }
        refuses("no points") { try Mesh.loft(lower: [], upper: [], closed: false) }
        refuses("1 point open") { try Mesh.loft(lower: [square[0]], upper: [upper[0]], closed: false) }
        refuses("2 points closed") {
            try Mesh.loft(lower: Array(square[0..<2]), upper: Array(upper[0..<2]), closed: true)
        }
        for k in 0..<4 {
            var broken: [Vec3] = upper
            broken[k] = Vec3(0, .nan, 0)
            refuses("upper point \(k)") { try Mesh.loft(lower: square, upper: broken, closed: true) }
            broken = square
            broken[k] = Vec3(.infinity, 0, 0)
            refuses("lower point \(k)") { try Mesh.loft(lower: broken, upper: upper, closed: true) }
        }
    }

    @Test func areaRefusals() {
        let square: [Vec3] = Self.square
        let upper: [Vec3] = Self.halfSquare
        let apex: [Vec3] = [Vec3](repeating: Vec3(0, 2, 0), count: 4)
        let foot: [Vec3] = [Vec3](repeating: Vec3(0, 0, 0), count: 4)
        // Under an apex the first product is not zero; only the second triangle (a, c, d) has no area.
        refuses("apex above", words: "quad 0") { try Mesh.loft(lower: square, upper: apex, closed: true) }
        refuses("apex below", words: "quad 0") { try Mesh.loft(lower: foot, upper: upper, closed: true) }
        var repeated: [Vec3] = square
        repeated[2] = repeated[1]
        refuses("repeated lower point", words: "quad 1") { try Mesh.loft(lower: repeated, upper: upper, closed: true) }
        repeated = upper
        repeated[3] = repeated[2]
        refuses("repeated upper point", words: "quad 2") {
            try Mesh.loft(lower: square, upper: repeated, closed: true)
        }
        refuses("a repeated first point at the end", words: "quad 4") {
            try Mesh.loft(lower: square + [square[0]], upper: upper + [upper[0]], closed: true)
        }
        refuses("both loops the same", words: "quad 0") { try Mesh.loft(lower: square, upper: square, closed: true) }
    }

    @Test func lengthOverflowIsRefused() {
        // At height 1e-7 both area products are finite (about 1e153), so only the length check can refuse.
        let lower: [Vec3] = [Vec3(0, 0, 0), Vec3(1e160, 0, 0), Vec3(2e160, 0, 0)]
        let upper: [Vec3] = raised(lower, to: 1e-7)
        for k in 0..<2 {
            let first: Double = (lower[k + 1] - lower[k]).cross(upper[k] - lower[k]).length
            let second: Double = (upper[k + 1] - lower[k]).cross(upper[k] - lower[k]).length
            #expect(first.isFinite && first > 0, "quad \(k)")
            #expect(second.isFinite && second > 0, "quad \(k)")
        }
        refuses("length", words: "length") { try Mesh.loft(lower: lower, upper: upper, closed: false) }
    }

    @Test func budgetRefusals() throws {
        let square: [Vec3] = Self.square
        let upper: [Vec3] = Self.halfSquare
        let exact: MeshBudget = MeshBudget(maxVertices: 16, maxIndices: 24)
        let mesh: Mesh = try Mesh.loft(lower: square, upper: upper, closed: true, budget: exact)
        #expect(mesh.positions.count == 16)
        let short: [MeshBudget] = [MeshBudget(maxVertices: 15, maxIndices: 24),
                                   MeshBudget(maxVertices: 16, maxIndices: 23)]
        for budget in short {
            #expect(throws: MeshError.budget(vertices: 16, indices: 24, budget: budget)) {
                _ = try Mesh.loft(lower: square, upper: upper, closed: true, budget: budget)
            }
        }
    }
}
