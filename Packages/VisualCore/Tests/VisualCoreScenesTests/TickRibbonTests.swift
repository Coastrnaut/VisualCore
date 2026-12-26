// TickRibbonTests.swift — feature R04-F04 T-R04F04-013 (lift L3; FR-R04F04-006, FR-R04F04-007, FR-R04F04-011;
// SC-R04F04-003, SC-R04F04-005; contract
// specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l3-tick-ribbon.md §Tests). A trail of 8 ticks with two
// rests: its runs, texture v, counts and four digests equal the feature's independent model; everything but v equals
// `Mesh.ribbon` over the distinct positions; rests at the ends, a slow drift, and every refusal with its type.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("TickRibbonTests")
struct TickRibbonTests {
    /// The contract's positions by tick: rests at ticks 1–3 and 5–6.
    static let trail: [Vec3] = [
        Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(1, 0, 0), Vec3(1, 0, 0), Vec3(2, 1, 0), Vec3(3, 1, 0), Vec3(3, 1, 0),
        Vec3(4, 2, 1),
    ]
    static let up: Vec3 = Vec3(0, 0, 1)

    /// SHA-256 of the count as `UInt64`, then u, v as binary64, little-endian (data-model.md §Hashed layouts).
    private func textureDigest(_ uvs: [Vec2]) -> String {
        var bytes: [UInt8] = []
        func append(_ word: UInt64) {
            for k in 0..<8 { bytes.append(UInt8(truncatingIfNeeded: word >> UInt64(8 * k))) }
        }
        append(UInt64(uvs.count))
        for uv in uvs {
            append(uv.x == 0 ? 0 : uv.x.bitPattern)
            append(uv.y == 0 ? 0 : uv.y.bitPattern)
        }
        return StableHash.sha256Hex(bytes)
    }

    /// The texture v of each vertex pair; both vertices of a pair must agree and carry u 0 and 1.
    private func pairs(_ mesh: Mesh) -> [Double] {
        var values: [Double] = []
        for k in 0..<(mesh.uvs.count / 2) {
            let left: Vec2 = mesh.uvs[2 * k]
            let right: Vec2 = mesh.uvs[2 * k + 1]
            #expect(left.x == 0 && right.x == 1, "pair \(k)")
            #expect(left.y == right.y, "pair \(k)")
            values.append(left.y)
        }
        return values
    }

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

    // MARK: - The fixture

    @Test func runsOfTheTrail() {
        #expect(CurveSamples.runs(Self.trail) == [0...0, 1...3, 4...4, 5...6, 7...7])
        #expect(CurveSamples.runs([]).isEmpty)
        #expect(CurveSamples.runs([Self.up]) == [0...0])
        #expect(CurveSamples.runs([Self.up, Self.up]) == [0...1])
        #expect(CurveSamples.mergeTolerance(Self.trail) == 1e-9 * 5)
        #expect(CurveSamples.mergeTolerance([]) == 1e-9)
    }

    @Test func textureIsTheTick() throws {
        let mesh: Mesh = try Mesh.tickRibbon(Self.trail, width: .constant(0.25))
        let expected: [Double] = [0, 3.0 / 7.0, 4.0 / 7.0, 6.0 / 7.0, 1]
        #expect(pairs(mesh) == expected)
        #expect(mesh.positions.count == 10)
        #expect(mesh.normals.count == 10)
        #expect(mesh.indices.count == 24)
        let report: MeshReport = mesh.validate()
        #expect(report.isValid, "\(report)")
        #expect(textureDigest(mesh.uvs) == "3e02dbbab275269d4270c99d5944be3f40caf613ba8af904f3e391053e4a98b4")
    }

    @Test func meshDigests() throws {
        let plain: Mesh = try Mesh.tickRibbon(Self.trail, width: .constant(0.25))
        #expect(plain.digest == "7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6")
        let facing: Mesh = try Mesh.tickRibbon(Self.trail, width: .constant(0.25), initialNormal: Self.up)
        #expect(facing.digest == "8012d4b8354621289d95beb66acc121f9ca320172b872df49be362f3c83c1646")
        let widths: [Double] = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8]
        let tapered: Mesh = try Mesh.tickRibbon(Self.trail, width: .perSample(widths), initialNormal: Self.up)
        #expect(tapered.digest == "4464907078296204b0982f981dbd4f86bda8dc6c3b40960c34bb66c68290d31d")
    }

    @Test func geometryIsTheRibbonOfTheDistinctPositions() throws {
        let distinct: [Vec3] = [Self.trail[0], Self.trail[1], Self.trail[4], Self.trail[5], Self.trail[7]]
        let samples: CurveSamples = try CurveSamples(positions: distinct, closed: false)
        let widths: [Double] = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8]
        // The widths of the runs' last ticks 0, 3, 4, 6 and 7.
        let kept: [Double] = [0.1, 0.4, 0.5, 0.7, 0.8]
        let cases: [(given: RibbonWidth, used: RibbonWidth)] = [
            (.constant(0.25), .constant(0.25)), (.perSample(widths), .perSample(kept)),
        ]
        for (index, item) in cases.enumerated() {
            let ticked: Mesh = try Mesh.tickRibbon(Self.trail, width: item.given)
            let ribbon: Mesh = try Mesh.ribbon(samples, width: item.used)
            #expect(ticked.positions == ribbon.positions, "case \(index)")
            #expect(ticked.normals == ribbon.normals, "case \(index)")
            #expect(ticked.indices == ribbon.indices, "case \(index)")
        }
    }

    // MARK: - Rests and drift

    @Test func restsAtBothEnds() throws {
        let a: Vec3 = Vec3(0, 0, 0)
        let b: Vec3 = Vec3(1, 0, 0)
        let c: Vec3 = Vec3(2, 1, 0)
        let start: Mesh = try Mesh.tickRibbon([a, a, a, b, c], width: .constant(0.2))
        #expect(pairs(start) == [2.0 / 4.0, 3.0 / 4.0, 1])
        let end: Mesh = try Mesh.tickRibbon([a, b, c, c, c, c], width: .constant(0.2))
        #expect(pairs(end) == [0, 1.0 / 5.0, 1])
        let shortest: Mesh = try Mesh.tickRibbon([a, b], width: .constant(0.2))
        #expect(pairs(shortest) == [0, 1])
        #expect(shortest.indices.count == 6)
    }

    @Test func slowDriftEndsItsRun() throws {
        // Extent 1, so the tolerance is 2e-9. Every step is 0.6e-9; tick 4 is 2.4e-9 from the kept tick 0.
        var positions: [Vec3] = []
        for k in 0..<6 { positions.append(Vec3(0.6e-9 * Double(k), 0, 0)) }
        positions.append(Vec3(1, 0, 0))
        #expect(CurveSamples.runs(positions) == [0...3, 4...5, 6...6])
        let mesh: Mesh = try Mesh.tickRibbon(positions, width: .constant(0.2))
        #expect(pairs(mesh) == [3.0 / 6.0, 5.0 / 6.0, 1])
        let samples: CurveSamples = try CurveSamples(positions: positions, closed: false)
        #expect(samples.positions == [positions[0], positions[4], positions[6]])
    }

    @Test func closedSamplesStillDropTheRepeatedStart() throws {
        let a: Vec3 = Vec3(0, 0, 0)
        let b: Vec3 = Vec3(1, 0, 0)
        let c: Vec3 = Vec3(1, 1, 0)
        let loop: CurveSamples = try CurveSamples(positions: [a, a, b, c, c, a], closed: true)
        #expect(loop.positions == [a, b, c])
        let open: CurveSamples = try CurveSamples(positions: [a, a, b, c, c, a], closed: false)
        #expect(open.positions == [a, b, c, a])
    }

    // MARK: - Refusals

    @Test func positionRefusals() {
        let a: Vec3 = Vec3(1, 2, 3)
        refuses("no tick") { try Mesh.tickRibbon([], width: .constant(0.2)) }
        refuses("one tick") { try Mesh.tickRibbon([a], width: .constant(0.2)) }
        refuses("never moving") { try Mesh.tickRibbon([a, a, a, a], width: .constant(0.2)) }
        refuses("position") { try Mesh.tickRibbon([a, Vec3(0, .nan, 0), Vec3(4, 5, 6)], width: .constant(0.2)) }
    }

    @Test func widthAndNormalRefusals() {
        let trail: [Vec3] = Self.trail
        let constants: [Double] = [0, -1, .nan, .infinity]
        for value in constants {
            refuses("width \(value)") { try Mesh.tickRibbon(trail, width: .constant(value)) }
        }
        // One width per run (5) is not one per tick (8).
        let counts: [Int] = [0, 5, 7, 9]
        for count in counts {
            let widths: [Double] = [Double](repeating: 0.2, count: count)
            refuses("\(count) widths") { try Mesh.tickRibbon(trail, width: .perSample(widths)) }
        }
        // Tick 2 lies inside the rest of ticks 1–3, so no vertex uses its width.
        let hidden: [Double] = [0, -1, .nan]
        for value in hidden {
            var widths: [Double] = [Double](repeating: 0.2, count: trail.count)
            widths[2] = value
            refuses("width \(value) inside a rest") { try Mesh.tickRibbon(trail, width: .perSample(widths)) }
        }
        refuses("normal") {
            try Mesh.tickRibbon(trail, width: .constant(0.2), initialNormal: Vec3(0, .infinity, 0))
        }
    }

    @Test func budgetRefusals() throws {
        let exact: MeshBudget = MeshBudget(maxVertices: 10, maxIndices: 24)
        let mesh: Mesh = try Mesh.tickRibbon(Self.trail, width: .constant(0.2), budget: exact)
        #expect(mesh.positions.count == 10)
        let short: [MeshBudget] = [MeshBudget(maxVertices: 9, maxIndices: 24),
                                   MeshBudget(maxVertices: 10, maxIndices: 23)]
        for budget in short {
            #expect(throws: MeshError.budget(vertices: 10, indices: 24, budget: budget)) {
                _ = try Mesh.tickRibbon(Self.trail, width: .constant(0.2), budget: budget)
            }
        }
    }
}
