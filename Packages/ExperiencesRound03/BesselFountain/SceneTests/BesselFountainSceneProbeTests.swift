// BesselFountainSceneProbeTests — feature R03-G07-04 T-R03G0704-002 (research D2, D3, D4, D7; clarification 4).
// Before the detail rows and the lid rule are fixed, builds from the shared shapes the largest scene the level rules
// allow with each detail row and prints `PROBE scene-vertices <row> <count>`: a 16-ring fountain sheet, 17 crown
// sleeves (a column on ring 0), 8 lid slabs, the rim, 4 full emitters with 5 mode beads and 3 level beads each, and a
// pump of 12 tiles. Over the stored curriculum it prints `PROBE lid-gap <units>` (the smallest ceiling gap of two lids
// over overlapping rings with different ceilings) and `PROBE fold <units>` (the largest height step between
// neighbouring rings at the start and target settings), and validates the most folded sheet and a closed band
// profile closed. The rows stand if row 0 is below tier 3's 52,428 vertices and the counts fall strictly from row 0 to
// row 3. Shapes only: the scene compiler is not used. Deterministic; no seed.
import BesselFountainCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite("BesselFountainSceneProbe")
struct BesselFountainSceneProbeTests {
    /// (revolution segments, sphere segments, bevel segments) per row, clarification 4.
    static let rows: [(revolution: Int, sphere: Int, bevel: Int)] = [(64, 6, 3), (48, 5, 2), (32, 4, 2), (24, 3, 1)]

    /// World height of `units` (clarification 1): units · 0.25 ÷ 1,024.
    static func y(_ units: Int) -> Double { Double(units) * 0.000244140625 }

    /// The closed band of revolution written inline (research D2): a solid cylinder when `inner` is 0.
    static func band(inner: Double, outer: Double, bottom: Double, top: Double, segments: Int) throws -> Mesh {
        let profile: [Vec2] = inner == 0
            ? [Vec2(0, bottom), Vec2(outer, bottom), Vec2(outer, top), Vec2(0, top)]
            : [Vec2(inner, bottom), Vec2(outer, bottom), Vec2(outer, top), Vec2(inner, top), Vec2(inner, bottom)]
        return try Mesh.revolution(profile: profile, segments: segments)
    }

    /// The fountain sheet of research D3 for ring heights `heights` (units).
    static func sheet(_ heights: [Int], segments: Int) throws -> Mesh {
        let rings: Int = heights.count - 1
        var profile: [Vec2] = [Vec2(0, y(heights[0]) - 0.04)]
        for k in 1...rings { profile.append(Vec2(0.25 * Double(k), y(heights[k]) - 0.04)) }
        for k in stride(from: rings, through: 1, by: -1) { profile.append(Vec2(0.25 * Double(k), y(heights[k]))) }
        profile.append(Vec2(0, y(heights[0])))
        return try Mesh.revolution(profile: profile, segments: segments)
    }

    @Test("the rules-maximum scene stays below tier 3 at row 0 and shrinks row by row")
    func largestShapeVertices() throws {
        var counts: [Int] = []
        for (row, detail) in Self.rows.enumerated() {
            let count: Int = try Self.largestScene(revolution: detail.revolution, sphere: detail.sphere,
                                                   bevel: detail.bevel)
            print("PROBE scene-vertices \(row) \(count)")
            counts.append(count)
        }
        #expect(counts[0] < 52_428)
        for row in 1..<counts.count {
            #expect(counts[row] < counts[row - 1], "row \(row)")
        }
    }

    @Test("a closed band and a column validate closed")
    func bandsAreClosed() throws {
        let ring: Mesh = try Self.band(inner: 1.95, outer: 2.05, bottom: -0.01, top: 0.01, segments: 24)
        let column: Mesh = try Self.band(inner: 0, outer: 0.05, bottom: 0.2, top: 0.4, segments: 24)
        #expect(ring.validate(requireClosed: true).isValid, "\(ring.validate(requireClosed: true).firstLine)")
        #expect(column.validate(requireClosed: true).isValid)
        print("PROBE band-vertices \(ring.positions.count) column-vertices \(column.positions.count)")
    }

    @Test("the curriculum's lid gap and fold, and the most folded sheet closed")
    func curriculumFigures() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        var gap: Int = Int.max
        var fold: Int = 0
        var folded: [Int] = []
        for entry in curriculum.entries {
            let lids: [FountainLid] = entry.level.lids
            for a in lids.indices {
                for b in lids.indices where b > a {
                    let overlap: Bool = lids[a].first <= lids[b].last && lids[b].first <= lids[a].last
                    let difference: Int = abs(lids[a].ceiling - lids[b].ceiling)
                    if overlap, difference > 0 { gap = min(gap, difference) }
                }
            }
            for setting in [entry.level.startSetting, entry.target] {
                let heights: [Int] = BesselFountainBasin.heights(entry.level, setting: setting)
                for k in 0..<(heights.count - 1) where abs(heights[k] - heights[k + 1]) > fold {
                    fold = abs(heights[k] - heights[k + 1])
                    folded = heights
                }
            }
        }
        print("PROBE lid-gap \(gap == Int.max ? -1 : gap)")
        print("PROBE fold \(fold)")
        let mesh: Mesh = try Self.sheet(folded, segments: 24)
        #expect(mesh.validate(requireClosed: true).isValid, "\(mesh.validate(requireClosed: true).firstLine)")
    }

    /// The vertex count of the rules-maximum scene with one detail row.
    static func largestScene(revolution: Int, sphere: Int, bevel: Int) throws -> Int {
        var count: Int = 0
        // Fountain: 16 rings, an alternating crest.
        let heights: [Int] = (0...16).map { $0 == 16 ? 0 : ($0 % 2 == 0 ? 4_000 : -4_000) }
        count += try sheet(heights, segments: revolution).positions.count
        // Crowns: a column on ring 0, sleeves on rings 1 … 16.
        count += try band(inner: 0, outer: 0.05, bottom: 0.99, top: 1.01, segments: revolution).positions.count
        for ring in 1...16 {
            let r: Double = 0.25 * Double(ring)
            count += try band(inner: r - 0.05, outer: r + 0.05, bottom: 0.2, top: 0.4,
                              segments: revolution).positions.count
        }
        // Lids: 8 slabs, one from the axis.
        count += try band(inner: 0, outer: 0.60, bottom: 2.0, top: 2.05, segments: revolution).positions.count
        for lid in 1..<8 {
            let first: Double = 0.25 * Double(lid)
            count += try band(inner: first - 0.10, outer: first + 0.60, bottom: 2.0 + 0.1 * Double(lid),
                              top: 2.05 + 0.1 * Double(lid), segments: revolution).positions.count
        }
        // Rim.
        count += try band(inner: 4.05, outer: 4.25, bottom: -0.20, top: 0.20, segments: revolution).positions.count
        // Emitters: plinth, column, 5 mode beads, 3 level beads.
        for _ in 0..<4 {
            count += try band(inner: 0, outer: 0.36, bottom: 0, top: 0.28, segments: revolution).positions.count
            count += try band(inner: 0, outer: 0.03, bottom: 0.28, top: 0.78, segments: revolution).positions.count
            for _ in 0..<8 {
                count += try Mesh.sphere(centre: Vec3(0, 1, 0), radius: 0.06, segments: sphere).positions.count
            }
        }
        // Pump: 12 tiles.
        for _ in 0..<12 {
            count += try Mesh.bevelledBox(size: Vec3(0.30, 0.40, 0.30), radius: 0.04,
                                          segments: bevel).positions.count
        }
        return count
    }
}
