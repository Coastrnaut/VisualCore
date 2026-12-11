// PolarWaveglassSceneProbeTests — feature R03-G09-04 T-R03G0904-002 (research D5; spec clarifications 2 and 3).
// Before the detail rows are fixed, counts from the shared shapes the vertices of the largest scene the level rules
// allow (4 lenses of 6 petals with amplitudes 4, 4, 4 and 3, every dial adjustable, 12 gates, 24 shards, 12 crests)
// and of every curriculum scene at its target setting, per detail row, and prints
// `PROBE vertices <id> tier <t> <count>` for the rules maximum and the largest curriculum scene, and
// `PROBE largest <id>`. The disk, the rim, one lens, the gates and the shards of the rules maximum are validated
// closed. The rows stand if the rules maximum stays below 52,428 (tier 3's budget) at row 0 and the counts fall
// strictly from row to row. Shapes only: the scene compiler is not used. Deterministic; no seed.
import Foundation
import PolarWaveglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite("PolarWaveglassSceneProbe")
struct PolarWaveglassSceneProbeTests {
    /// (samples per sector, tube sides, sphere, capsule, bevel segments) per row, clarification 3.
    static let rows: [(samples: Int, sides: Int, sphere: Int, capsule: Int, bevel: Int)] = [
        (8, 12, 6, 4, 3), (6, 10, 5, 3, 2), (4, 8, 4, 3, 2), (2, 6, 3, 2, 1),
    ]

    /// The figures of one scene that set its vertex count.
    struct Shape {
        var lenses: Int, adjustableTwist: Int, petalMarks: Int, adjustablePetalMarks: Int
        var amplitudeMarks: Int, adjustableAmplitudeMarks: Int, gates: Int, shards: Int, crests: Int
    }

    static let rulesMaximum: Shape = Shape(lenses: 4, adjustableTwist: 4, petalMarks: 24, adjustablePetalMarks: 24,
                                           amplitudeMarks: 15, adjustableAmplitudeMarks: 15, gates: 12, shards: 24,
                                           crests: 12)

    /// A circle path of 24 · samples points (the vertex counts of the disk and rim do not depend on the radii).
    static func circle(_ samples: Int) -> [Vec3] {
        var path: [Vec3] = []
        let count: Int = 24 * samples
        for k in 0..<count {
            let angle: Double = 2 * Double.pi * Double(k) / Double(count)
            path.append(Vec3(2 * cos(angle), 2 * sin(angle), 0.05))
        }
        return path
    }

    /// The part meshes of clarification 2 for one detail row (one of each shape).
    struct Pieces {
        let hub: Mesh, spokeMark: Mesh, disk: Mesh, tube: Mesh, bead: Mesh, centre: Mesh, lock: Mesh
        let pointer: Mesh, petalSphere: Mesh, petalCube: Mesh, post: Mesh, band: Mesh
    }

    static func pieces(row: Int) throws -> Pieces {
        let d = rows[row]
        let o: Vec3 = Vec3(0, 0, 0)
        let circle: [Vec2] = (0..<(24 * d.samples)).map { k in
            let angle: Double = 2 * Double.pi * Double(k) / Double(24 * d.samples)
            return Vec2(2 * cos(angle), 2 * sin(angle))
        }
        let sector: [Vec2] = try MeshOutline.annularSector(inner: 1.0, outer: 1.2, from: 0,
                                                           to: 2 * Double.pi / 24, steps: d.samples)
        return Pieces(
            hub: try Mesh.sphere(centre: Vec3(0, 0, 0.10), radius: 0.10, segments: d.sphere),
            spokeMark: try Mesh.capsule(from: Vec3(2.25, 0, 0), to: Vec3(2.45, 0, 0), radius: 0.02,
                                        segments: d.capsule),
            disk: try Mesh.extrusion(outline: circle, depth: 0.10, caps: true),
            tube: try Mesh.tube(path: Self.circle(d.samples), radius: 0.035, sides: d.sides, caps: false,
                                closed: true),
            bead: try Mesh.sphere(centre: o, radius: 0.08, segments: d.sphere),
            centre: try Mesh.sphere(centre: o, radius: 0.10, segments: d.sphere),
            lock: try Mesh.bevelledBox(size: Vec3(0.18, 0.18, 0.18), radius: 0.03, segments: d.bevel),
            pointer: try Mesh.capsule(from: o, to: Vec3(0.28, 0, 0), radius: 0.03, segments: d.capsule),
            petalSphere: try Mesh.sphere(centre: o, radius: 0.04, segments: d.sphere),
            petalCube: try Mesh.bevelledBox(size: Vec3(0.07, 0.07, 0.07), radius: 0.02, segments: d.bevel),
            post: try Mesh.capsule(from: Vec3(1, 0, 0.14), to: Vec3(1.12, 0, 0.14), radius: 0.035,
                                   segments: d.capsule),
            band: try Mesh.extrusion(outline: sector, depth: 0.04, caps: true))
    }

    static func vertices(_ s: Shape, _ p: Pieces) -> Int {
        func n(_ mesh: Mesh) -> Int { mesh.positions.count }
        var total: Int = n(p.hub) + 24 * n(p.spokeMark) + n(p.disk) + n(p.tube) + s.crests * n(p.bead)
        total += s.adjustableTwist * n(p.centre) + (s.lenses - s.adjustableTwist) * n(p.lock)
        total += s.lenses * n(p.pointer)
        total += s.adjustablePetalMarks * n(p.petalSphere) + (s.petalMarks - s.adjustablePetalMarks) * n(p.petalCube)
        total += s.adjustableAmplitudeMarks * n(p.petalSphere)
        total += (s.amplitudeMarks - s.adjustableAmplitudeMarks) * n(p.petalCube)
        total += s.gates * n(p.post) + s.shards * n(p.band)
        return total
    }

    static func shape(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> Shape {
        var s: Shape = Shape(lenses: level.lenses.count, adjustableTwist: 0, petalMarks: 0, adjustablePetalMarks: 0,
                             amplitudeMarks: 0, adjustableAmplitudeMarks: 0, gates: level.gates.count,
                             shards: level.shards.count, crests: 0)
        for (i, lens) in level.lenses.enumerated() {
            if lens.twistAdjustable { s.adjustableTwist += 1 }
            s.petalMarks += setting.petals[i]
            if lens.petalsAdjustable { s.adjustablePetalMarks += setting.petals[i] }
            s.amplitudeMarks += setting.amplitudes[i]
            if lens.amplitudeAdjustable { s.adjustableAmplitudeMarks += setting.amplitudes[i] }
        }
        s.crests = PolarWaveglassRim.readout(level, setting).crests.count
        return s
    }

    @Test("the rules maximum fits tier 3's budget at row 0 and shrinks row by row; the largest scene is named")
    func vertexCounts() throws {
        var maxima: [Int] = []
        for row in 0..<Self.rows.count {
            let count: Int = Self.vertices(Self.rulesMaximum, try Self.pieces(row: row))
            print("PROBE vertices rules-maximum tier \(row) \(count)")
            maxima.append(count)
        }
        #expect(maxima[0] < 52_428)
        for row in 1..<maxima.count { #expect(maxima[row] < maxima[row - 1], "row \(row)") }

        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let row0: Pieces = try Self.pieces(row: 0)
        var largestID: String = ""
        var largest: Int = 0
        for entry in curriculum.entries {
            for setting in [entry.level.startSetting, entry.target] {
                let count: Int = Self.vertices(Self.shape(entry.level, setting), row0)
                if count > largest {
                    largest = count
                    largestID = entry.level.id
                }
            }
        }
        print("PROBE largest \(largestID)")
        for entry in curriculum.entries where entry.level.id == largestID {
            for row in 0..<Self.rows.count {
                let count: Int = Self.vertices(Self.shape(entry.level, entry.target), try Self.pieces(row: row))
                print("PROBE vertices \(largestID) tier \(row) \(count)")
                #expect(count < 52_428)
            }
        }
    }

    static func expectClosed(_ mesh: Mesh, _ name: String) {
        let report: MeshReport = mesh.validate(requireClosed: true)
        #expect(report.problems.isEmpty && report.summary.isClosed, "\(name): \(report)")
    }

    @Test("the disk, the rim, a lens, the gates and the shards of the rules maximum merge closed")
    func partsAreClosed() throws {
        let p: Pieces = try Self.pieces(row: 0)
        Self.expectClosed(p.disk, "p.disk")
        Self.expectClosed(p.tube, "p.tube")
        var lensParts: [Mesh] = [p.centre, p.pointer.translated(by: Vec3(0, 0, 0.05))]
        for k in 0..<6 {
            let angle: Double = Double.pi / 2 + Double(k) * Double.pi / 3
            lensParts.append(p.petalSphere.translated(by: Vec3(0.22 * cos(angle), 0.22 * sin(angle), 0)))
        }
        for k in 0..<4 { lensParts.append(p.petalSphere.translated(by: Vec3(0, -0.38 - 0.10 * Double(k), 0))) }
        Self.expectClosed(try Mesh.merged(lensParts), "lens")
        var posts: [Mesh] = [p.post]
        var bands: [Mesh] = [p.band]
        for s in 1..<24 {
            let angle: Double = 2 * Double.pi * Double(s) / 24
            let c: Double = 1.06
            let from: Vec3 = Vec3((c - 0.06) * cos(angle), (c - 0.06) * sin(angle), 0.14)
            let to: Vec3 = Vec3((c + 0.06) * cos(angle), (c + 0.06) * sin(angle), 0.14)
            if s < 12 { posts.append(try Mesh.capsule(from: from, to: to, radius: 0.035, segments: 4)) }
            let sector: [Vec2] = try MeshOutline.annularSector(inner: 1.0, outer: 1.2, from: angle,
                                                               to: angle + 2 * Double.pi / 24, steps: 8)
            let band: Mesh = try Mesh.extrusion(outline: sector, depth: 0.04, caps: true)
            bands.append(band.translated(by: Vec3(0, 0, 0.0005 * Double(s))))
        }
        Self.expectClosed(try Mesh.merged(posts), "posts")
        Self.expectClosed(try Mesh.merged(bands), "bands")
    }
}
