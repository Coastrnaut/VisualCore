// StandingWaveGardenSceneProbeTests — feature R03-G10-04 T-R03G1004-002 (research D5; spec clarifications 2 and 3).
// Before the detail rows are fixed, counts from the shared shapes the vertices of the largest scene the level rules
// allow (width 96; 4 adjustable walls of 8 allowed positions; 5 beds at mode 6, 3 of them adjustable; 12 seeds, every
// one risen; 12 thorns) and of every curriculum scene at its start and target settings, per detail row, and prints
// `PROBE vertices <id> tier <t> <count>` for the rules maximum and the largest curriculum scene, and
// `PROBE largest <id>`. A membrane over a real bed profile, a wall, the seeds, the sockets and the thorns of the rules
// maximum are validated closed after merging. The rows stand if the rules maximum stays below 52,428 (tier 3's
// budget) at row 0 and the counts fall strictly from row to row. Shapes only: the scene compiler is not used.
// Deterministic; no seed.
import Foundation
import StandingWaveGardenCore
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite("StandingWaveGardenSceneProbe")
struct StandingWaveGardenSceneProbeTests {
    /// (strip sides, sphere, capsule, bevel segments) per row, clarification 3.
    static let rows: [(sides: Int, sphere: Int, capsule: Int, bevel: Int)] = [
        (12, 6, 4, 3), (10, 5, 3, 2), (8, 4, 3, 2), (6, 3, 2, 1),
    ]

    /// The figures of one scene that set its vertex count.
    struct Shape {
        /// The number of path points of each membrane (bed length + 1).
        var bedPoints: [Int]
        var modeSpheres: Int, modeCubes: Int, adjustableWalls: Int, fixedWalls: Int, wallMarks: Int
        var seeds: Int, rises: Int, thorns: Int
    }

    static let rulesMaximum: Shape = Shape(bedPoints: [20, 20, 20, 20, 21], modeSpheres: 18, modeCubes: 12,
                                           adjustableWalls: 4, fixedWalls: 0, wallMarks: 32, seeds: 12, rises: 12,
                                           thorns: 12)

    /// The meshes of clarification 2 for one detail row (one of each shape).
    struct Pieces {
        let endPost: Mesh, ground: Mesh, wallMark: Mesh, modeSphere: Mesh, modeCube: Mesh, wall: Mesh, lock: Mesh
        let bead: Mesh, rise: Mesh, socket: Mesh, thorn: Mesh
    }

    static func pieces(row: Int) throws -> Pieces {
        let d = rows[row]
        let o: Vec3 = Vec3(0, 0, 0)
        return Pieces(
            endPost: try Mesh.bevelledBox(size: Vec3(0.08, 4.20, 0.08), radius: 0.015, segments: d.bevel),
            ground: try Mesh.capsule(from: Vec3(0, 0, -0.30), to: Vec3(12, 0, -0.30), radius: 0.01,
                                     segments: d.capsule),
            wallMark: try Mesh.sphere(centre: o, radius: 0.03, segments: d.sphere),
            modeSphere: try Mesh.sphere(centre: o, radius: 0.035, segments: d.sphere),
            modeCube: try Mesh.bevelledBox(size: Vec3(0.06, 0.06, 0.06), radius: 0.015, segments: d.bevel),
            wall: try Mesh.capsule(from: Vec3(0, -2.10, 0), to: Vec3(0, 2.10, 0), radius: 0.04, segments: d.capsule),
            lock: try Mesh.bevelledBox(size: Vec3(0.08, 4.20, 0.08), radius: 0.015, segments: d.bevel),
            bead: try Mesh.sphere(centre: o, radius: 0.05, segments: d.sphere),
            rise: try Mesh.capsule(from: o, to: Vec3(0, 1, 0), radius: 0.015, segments: d.capsule),
            socket: try Mesh.capsule(from: o, to: Vec3(0, 0.5, 0), radius: 0.03, segments: d.capsule),
            thorn: try Mesh.bevelledBox(size: Vec3(0.12, 0.5, 0.06), radius: 0.015, segments: d.bevel))
    }

    /// A straight membrane path of `points` cells (the strip's vertex count depends only on the point count).
    static func membrane(points: Int, sides: Int) throws -> Mesh {
        var path: [Vec3] = []
        for k in 0..<points { path.append(Vec3(Double(k) / 8, 0.25 * sin(Double(k)), 0)) }
        return try Mesh.strip(path: path, width: 0.40, thickness: 0.04, up: Vec3(0, 1, 0), sides: sides, caps: true)
    }

    static func vertices(_ s: Shape, row: Int, _ p: Pieces) throws -> Int {
        func n(_ mesh: Mesh) -> Int { mesh.positions.count }
        var total: Int = 2 * n(p.endPost) + n(p.ground) + s.wallMarks * n(p.wallMark)
        for points in s.bedPoints { total += n(try Self.membrane(points: points, sides: Self.rows[row].sides)) }
        total += s.modeSpheres * n(p.modeSphere) + s.modeCubes * n(p.modeCube)
        total += s.adjustableWalls * n(p.wall) + s.fixedWalls * n(p.lock)
        total += s.seeds * n(p.bead) + s.rises * n(p.rise) + s.seeds * n(p.socket) + s.thorns * n(p.thorn)
        return total
    }

    static func shape(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> Shape {
        let readout: GardenReadout = StandingWaveGardenField.readout(level, setting)
        var s: Shape = Shape(bedPoints: [], modeSpheres: 0, modeCubes: 0, adjustableWalls: 0, fixedWalls: 0,
                             wallMarks: 0, seeds: level.seeds.count, rises: 0, thorns: level.thorns.count)
        for (index, bed) in readout.beds.enumerated() {
            s.bedPoints.append(bed.length + 1)
            if level.beds[index].allowedModes.count > 1 { s.modeSpheres += bed.mode } else { s.modeCubes += bed.mode }
        }
        for wall in level.walls {
            if wall.allowedPositions.count > 1 { s.adjustableWalls += 1 } else { s.fixedWalls += 1 }
            s.wallMarks += wall.allowedPositions.count
        }
        for height in readout.heights where height != 0 { s.rises += 1 }
        return s
    }

    @Test("the rules maximum fits tier 3's budget at row 0 and shrinks row by row; the largest scene is named")
    func vertexCounts() throws {
        var maxima: [Int] = []
        for row in 0..<Self.rows.count {
            let count: Int = try Self.vertices(Self.rulesMaximum, row: row, try Self.pieces(row: row))
            print("PROBE vertices rules-maximum tier \(row) \(count)")
            maxima.append(count)
        }
        #expect(maxima[0] < 52_428)
        for row in 1..<maxima.count { #expect(maxima[row] < maxima[row - 1], "row \(row)") }

        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let row0: Pieces = try Self.pieces(row: 0)
        var largestID: String = ""
        var largest: Int = 0
        for entry in curriculum.entries {
            for setting in [entry.level.startSetting, entry.target] {
                let count: Int = try Self.vertices(Self.shape(entry.level, setting), row: 0, row0)
                if count > largest {
                    largest = count
                    largestID = entry.level.id
                }
            }
        }
        print("PROBE largest \(largestID)")
        for entry in curriculum.entries where entry.level.id == largestID {
            for row in 0..<Self.rows.count {
                let count: Int = try Self.vertices(Self.shape(entry.level, entry.target), row: row,
                                                   try Self.pieces(row: row))
                print("PROBE vertices \(largestID) tier \(row) \(count)")
                #expect(count < 52_428)
            }
        }
    }

    /// An inline copy of research D0's span widened about its middle, used until `MinimumSpan` lands (T-004).
    static func widened(low: Double, high: Double, minimumLength: Double) -> ClosedRange<Double> {
        let c: Double = (low + high) / 2
        let h: Double = max((high - low) / 2, minimumLength / 2)
        return (c - h)...(c + h)
    }

    static func expectClosed(_ mesh: Mesh, _ name: String) {
        let report: MeshReport = mesh.validate(requireClosed: true)
        #expect(report.problems.isEmpty && report.summary.isClosed, "\(name): \(report)")
    }

    @Test("a membrane over a real profile, a wall, and the seeds, sockets and thorns of the rules maximum merge closed")
    func partsAreClosed() throws {
        let p: Pieces = try Self.pieces(row: 0)
        // A real bed: 0 … 20 in mode 6 at amplitude 4 (heights up to ±64), through the shared profile.
        let bed: GardenBed = GardenBed(left: 0, right: 20, mode: 6, amplitude: 4)
        let profile: [Int] = StandingWaveGardenField.profile(bed)
        var path: [Vec3] = []
        for (k, h) in profile.enumerated() { path.append(Vec3(Double(k) / 8, Double(h) / 32, 0)) }
        var membrane: [Mesh] = [try Mesh.strip(path: path, width: 0.40, thickness: 0.04, up: Vec3(0, 1, 0),
                                               sides: 12, caps: true)]
        for k in 0..<6 { membrane.append(p.modeSphere.translated(by: Vec3(1.25, -2.35 - 0.10 * Double(k), 0))) }
        Self.expectClosed(try Mesh.merged(membrane), "membrane")
        Self.expectClosed(p.wall, "wall")
        Self.expectClosed(p.lock, "lock")
        var seeds: [Mesh] = []
        var sockets: [Mesh] = []
        var thorns: [Mesh] = []
        for s in 0..<12 {
            let x: Double = Double(4 + 7 * s) / 8
            let h: Double = Double(s % 2 == 0 ? 30 - s : -20 + s) / 32
            seeds.append(try Mesh.sphere(centre: Vec3(x, h, 0.30), radius: 0.05, segments: 6))
            seeds.append(try Mesh.capsule(from: Vec3(x, 0, 0.30), to: Vec3(x, h, 0.30), radius: 0.015, segments: 4))
            let span: ClosedRange<Double> = Self.widened(low: 13.0 / 32, high: 13.0 / 32, minimumLength: 0.08)
            sockets.append(try Mesh.capsule(from: Vec3(x, span.lowerBound, -0.30), to: Vec3(x, span.upperBound, -0.30),
                                            radius: 0.03, segments: 4))
            let band: ClosedRange<Double> = Self.widened(low: 19.0 / 32, high: 26.0 / 32, minimumLength: 0.06)
            let box: Mesh = try Mesh.bevelledBox(size: Vec3(0.12, band.upperBound - band.lowerBound, 0.06),
                                                 radius: 0.015, segments: 3)
            thorns.append(box.translated(by: Vec3(x, (band.lowerBound + band.upperBound) / 2,
                                                  0.30 + 0.001 * Double(s))))
        }
        Self.expectClosed(try Mesh.merged(seeds), "seeds")
        Self.expectClosed(try Mesh.merged(sockets), "sockets")
        Self.expectClosed(try Mesh.merged(thorns), "thorns")
    }
}
