// GeometryBuildTimeTests.swift — feature R04-F04 T-R04F04-020 (spec §Nonfunctional guardrails; plan rows 12 and 14).
// One large build per lift of the feature, printed as one line with its size and milliseconds. Only the counts are
// asserted, never a time: the figures are read from a release run on the host and are no device figures.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("GeometryBuildTimeTests", .serialized)
struct GeometryBuildTimeTests {
    /// Builds once and prints `PROBE build-time <lift> vertices <n> ms <t>`.
    private func timed(_ lift: String, _ build: () throws -> Mesh) throws -> Mesh {
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let mesh: Mesh = try build()
        let elapsed: Duration = clock.now - start
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        let microseconds: Int64 = parts.seconds * 1_000_000 + parts.attoseconds / 1_000_000_000_000
        let milliseconds: Double = Double(microseconds) / 1_000
        print("PROBE build-time \(lift) vertices \(mesh.positions.count) indices \(mesh.indices.count) "
              + "ms \(milliseconds)")
        return mesh
    }

    @Test func framePlacement() throws {
        let plane: Mesh = Mesh.plane(subdivisions: 256)
        let mesh: Mesh = try timed("L1") { try plane.aligned(along: Vec3(1, 2, 2), at: Vec3(1, 2, 3), scale: 2) }
        #expect(mesh.positions.count == 66_049)
        #expect(mesh.indices.count == plane.indices.count)
    }

    @Test func chosenEdges() throws {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (-2, -2, -2), boxMax: (2, 2, 2))
        let signs: [Int32] = [1, -1]
        for sx in signs {
            for sy in signs {
                for sz in signs { solid = try solid.clipped(by: try HalfSpace(a: sx, b: sy, c: sz, d: 2)) }
            }
        }
        let chamfered: ExactPolytope = try PolytopeMeshes.chamfered(solid, depth: 1)
        let mesh: Mesh = try timed("L2") {
            try PolytopeMeshes.edgeTubes(chamfered, edges: PolytopeMeshes.edges(chamfered), radius: 0.02, sides: 32)
        }
        #expect(mesh.positions.count == 3_168)
        #expect(mesh.indices.count == 48 * 6 * 32)
    }

    @Test func tickRibbon() throws {
        var trail: [Vec3] = []
        trail.reserveCapacity(65_536)
        for tick in 0..<65_536 {
            let step: Double = Double(tick)
            trail.append(Vec3(step * 0.01, Double(tick % 2) * 0.005, 0))
        }
        let mesh: Mesh = try timed("L3") { try Mesh.tickRibbon(trail, width: .constant(0.1)) }
        #expect(mesh.positions.count == 131_072)
        #expect(mesh.indices.count == 6 * 65_535)
    }

    @Test func loft() throws {
        var lower: [Vec3] = []
        var upper: [Vec3] = []
        for k in 0..<16_384 {
            let step: Double = Double(k) * 0.01
            lower.append(Vec3(step, 0, 0))
            upper.append(Vec3(step, 1, 0))
        }
        let mesh: Mesh = try timed("L4") { try Mesh.loft(lower: lower, upper: upper, closed: false) }
        #expect(mesh.positions.count == 4 * 16_383)
        #expect(mesh.indices.count == 6 * 16_383)
    }
}
