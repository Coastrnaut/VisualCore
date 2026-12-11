// PhasePrismSceneProbeTests — feature R03-G08-04 T-R03G0804-002 (research D5; spec clarifications 2 and 3).
// Before the detail rows are fixed, counts from the shared shapes the vertices of the largest scene the level rules
// allow (6 lanes, 8 layers, 24 chambers of arm 3, 3 packets of 4 harmonic marks with collars and every facet lit, 24
// rings, 12 cages) and of every curriculum scene at its target setting, per detail row, and prints
// `PROBE vertices <id> tier <t> <count>` for the rules maximum and the largest curriculum scene. One chamber, one
// source, a ring and a cage are merged and validated closed. The rows stand if the rules maximum stays below 262,144
// at row 0 and below 52,428 at row 3 and the counts fall strictly from row to row. Shapes only: the scene compiler is
// not used. Deterministic; no seed.
import Foundation
import PhasePrismCore
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite("PhasePrismSceneProbe")
struct PhasePrismSceneProbeTests {
    /// (sphere, band, capsule, bevel) segments per row, clarification 3.
    static let rows: [(sphere: Int, band: Int, capsule: Int, bevel: Int)] = [
        (6, 48, 4, 3), (5, 36, 3, 2), (4, 24, 3, 2), (3, 16, 2, 1),
    ]

    /// Vertex counts of each shape of clarification 2 at one detail row.
    struct ShapeCounts {
        let guide: Int, body: Int, mark: Int, hub: Int, lock: Int, pointer: Int
        let emitter: Int, harmonic: Int, collar: Int, light: Int, ring: Int, bar: Int
    }

    static func counts(row: Int) throws -> ShapeCounts {
        let d = rows[row]
        let o: Vec3 = Vec3(0, 0, 0)
        func n(_ mesh: Mesh) -> Int { mesh.positions.count }
        return ShapeCounts(
            guide: n(try Mesh.bevelledBox(size: Vec3(0.12, 7.8, 0.12), radius: 0.03, segments: d.bevel)),
            body: n(try Mesh.bevelledBox(size: Vec3(0.70, 0.16, 0.16), radius: 0.04, segments: d.bevel)),
            mark: n(try Mesh.sphere(centre: o, radius: 0.05, segments: d.sphere)),
            hub: n(try Mesh.sphere(centre: o, radius: 0.06, segments: d.sphere)),
            lock: n(try Mesh.bevelledBox(size: Vec3(0.12, 0.12, 0.12), radius: 0.03, segments: d.bevel)),
            pointer: n(try Mesh.capsule(from: o, to: Vec3(0, 0.16, 0), radius: 0.035, segments: d.capsule)),
            emitter: n(try Mesh.sphere(centre: o, radius: 0.10, segments: d.sphere)),
            harmonic: n(try Mesh.sphere(centre: o, radius: 0.035, segments: d.sphere)),
            collar: n(try Mesh.band(inner: 0.12, outer: 0.15, bottom: -0.02, top: 0.02, segments: d.band)),
            light: n(try Mesh.sphere(centre: o, radius: 0.16, segments: d.sphere)),
            ring: n(try Mesh.band(inner: 0.17, outer: 0.20, bottom: -0.03, top: 0.03, segments: d.band)),
            bar: n(try Mesh.capsule(from: Vec3(0, -0.22, 0), to: Vec3(0, 0.22, 0), radius: 0.025,
                                    segments: d.capsule)))
    }

    /// The figures of one scene that set its vertex count.
    struct Shape {
        var lanes: Int, chambers: Int, arms: Int, adjustable: Int
        var harmonics: Int, collars: Int, packets: Int, lit: Int, rings: Int, traps: Int
    }

    static func vertices(_ s: Shape, _ c: ShapeCounts) -> Int {
        let fixed: Int = s.chambers - s.adjustable
        var total: Int = s.lanes * c.guide
        total += s.chambers * (c.body + c.pointer) + s.arms * c.mark + s.adjustable * c.hub + fixed * c.lock
        total += s.packets * c.emitter + s.harmonics * c.harmonic + s.collars * c.collar
        total += s.lit * c.light + s.rings * c.ring + s.traps * 4 * c.bar
        return total
    }

    static let rulesMaximum: Shape = Shape(lanes: 6, chambers: 24, arms: 72, adjustable: 24, harmonics: 12,
                                           collars: 3, packets: 3, lit: 144, rings: 24, traps: 12)

    static func shape(_ level: PhasePrismLevel, _ setting: PrismSetting) -> Shape {
        var lit: Int = 0
        for p in level.packets.indices {
            let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: p)
            for k in 1...level.layers {
                for l in 0..<level.lanes where readout.numerator(layer: k, lane: l) > 0 { lit += 1 }
            }
        }
        var arms: Int = 0
        var adjustable: Int = 0
        for chamber in level.chambers {
            arms += chamber.arm
            if chamber.adjustable { adjustable += 1 }
        }
        var rings: Int = 0
        var collars: Int = 0
        for packet in level.packets {
            rings += packet.beads.count
            if packet.allowed.count > 1 { collars += 1 }
        }
        var harmonics: Int = 0
        for h in setting.harmonics { harmonics += h }
        return Shape(lanes: level.lanes, chambers: level.chambers.count, arms: arms, adjustable: adjustable,
                     harmonics: harmonics, collars: collars, packets: level.packets.count, lit: lit, rings: rings,
                     traps: level.traps.count)
    }

    @Test("the rules maximum fits tier 0 and tier 3 and shrinks row by row; the largest curriculum scene is named")
    func vertexCounts() throws {
        var maxima: [Int] = []
        for row in 0..<Self.rows.count {
            let counts: ShapeCounts = try Self.counts(row: row)
            let count: Int = Self.vertices(Self.rulesMaximum, counts)
            print("PROBE vertices rules-maximum tier \(row) \(count)")
            maxima.append(count)
        }
        #expect(maxima[0] < 262_144)
        #expect(maxima[3] < 52_428)
        for row in 1..<maxima.count { #expect(maxima[row] < maxima[row - 1], "row \(row)") }

        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let row0: ShapeCounts = try Self.counts(row: 0)
        var largestID: String = ""
        var largest: Int = 0
        for entry in curriculum.entries {
            let count: Int = Self.vertices(Self.shape(entry.level, entry.target), row0)
            if count > largest {
                largest = count
                largestID = entry.level.id
            }
        }
        for entry in curriculum.entries where entry.level.id == largestID {
            for row in 0..<Self.rows.count {
                let count: Int = Self.vertices(Self.shape(entry.level, entry.target), try Self.counts(row: row))
                print("PROBE vertices \(largestID) tier \(row) \(count)")
            }
        }
        #expect(largest < 52_428)
    }

    @Test("a merged chamber, source, ring and cage validate closed")
    func mergedShapesAreClosed() throws {
        let d = Self.rows[0]
        var chamber: [Mesh] = [try Mesh.bevelledBox(size: Vec3(0.70, 0.16, 0.16), radius: 0.04, segments: d.bevel)]
        for i in 0..<3 {
            chamber.append(try Mesh.sphere(centre: Vec3(0.15 * Double(i - 1), 0.14, 0), radius: 0.05,
                                           segments: d.sphere))
        }
        chamber.append(try Mesh.sphere(centre: Vec3(0, 0, 0.16), radius: 0.06, segments: d.sphere))
        chamber.append(try Mesh.capsule(from: Vec3(0, 0, 0.16), to: Vec3(0.16, 0, 0.16), radius: 0.035,
                                        segments: d.capsule))
        var source: [Mesh] = [try Mesh.sphere(centre: Vec3(0, 0, 0), radius: 0.10, segments: d.sphere)]
        for i in 0..<4 {
            source.append(try Mesh.sphere(centre: Vec3(0, 0.17 + 0.09 * Double(i), 0), radius: 0.035,
                                          segments: d.sphere))
        }
        source.append(try Mesh.band(inner: 0.12, outer: 0.15, bottom: -0.02, top: 0.02, segments: d.band))
        var rings: [Mesh] = []
        for p in 0..<3 {
            let ring: Mesh = try Mesh.band(inner: 0.17, outer: 0.20, bottom: -0.03, top: 0.03, segments: d.band)
            rings.append(ring.translated(by: Vec3(0, 0, 0.44 * Double(p - 1))))
        }
        var cage: [Mesh] = []
        for (x, z) in [(-0.22, -0.66), (0.22, -0.66), (-0.22, 0.66), (0.22, 0.66)] {
            cage.append(try Mesh.capsule(from: Vec3(x, -0.22, z), to: Vec3(x, 0.22, z), radius: 0.025,
                                         segments: d.capsule))
        }
        for (name, parts) in [("chamber", chamber), ("source", source), ("rings", rings), ("cage", cage)] {
            let merged: Mesh = try Mesh.merged(parts)
            let report = merged.validate(requireClosed: true)
            #expect(report.isValid, "\(name): \(report.firstLine)")
            print("PROBE merged \(name) vertices \(merged.positions.count) closed \(report.isValid)")
        }
    }
}
