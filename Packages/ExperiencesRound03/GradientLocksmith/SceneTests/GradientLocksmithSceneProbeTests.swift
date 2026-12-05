// GradientLocksmithSceneProbeTests — feature R03-G06-04 T-R03G0604-002 (research D6; clarification 4). Before the
// detail rows are fixed, builds the largest shape a level allows from the shared shapes with each row and prints
// `PROBE scene-vertices <row> <count>`: 6 wheels of 12 sectors (wheel 0 fixed, wheel 1 free with its handle, wheels
// 2 … 5 geared with 12 teeth each and a belt of two bars), 60 pegs and the hub. The rows stand if row 0 is below tier
// 3's 39,321 vertices and the counts fall strictly from row 0 to row 3. Shapes only: the scene compiler is not used.
// Deterministic; no seed.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite("GradientLocksmithSceneProbe")
struct GradientLocksmithSceneProbeTests {
    /// (arc steps, tube sides, revolution segments, sphere segments) per row, clarification 4.
    static let rows: [(arc: Int, tube: Int, revolution: Int, sphere: Int)] = [
        (8, 12, 12, 8), (6, 10, 10, 6), (4, 8, 8, 5), (2, 6, 6, 4)
    ]

    @Test("the largest shape stays below tier 3 at row 0 and shrinks row by row")
    func largestShapeVertices() throws {
        var counts: [Int] = []
        for (row, detail) in Self.rows.enumerated() {
            let count: Int = try Self.largestShape(arc: detail.arc, tube: detail.tube,
                                                   revolution: detail.revolution, sphere: detail.sphere)
            print("PROBE scene-vertices \(row) \(count)")
            counts.append(count)
        }
        #expect(counts[0] < 39_321)
        for row in 1..<counts.count {
            #expect(counts[row] < counts[row - 1], "row \(row)")
        }
    }

    /// The ring-sector outline: `steps + 1` outer points from `from` to `to`, then the inner points back.
    static func sector(inner: Double, outer: Double, from: Double, to: Double, steps: Int) -> [Vec2] {
        var points: [Vec2] = []
        for k in 0...steps {
            let angle: Double = from + (to - from) * Double(k) / Double(steps)
            points.append(Vec2(outer * cos(angle), outer * sin(angle)))
        }
        for k in stride(from: steps, through: 0, by: -1) {
            let angle: Double = from + (to - from) * Double(k) / Double(steps)
            points.append(Vec2(inner * cos(angle), inner * sin(angle)))
        }
        return points
    }

    /// The vertex count of the largest shape with one detail row.
    static func largestShape(arc: Int, tube: Int, revolution: Int, sphere: Int) throws -> Int {
        let sectors: Int = 12
        let step: Double = 2 * Double.pi / Double(sectors)
        var count: Int = 0
        for wheel in 0..<6 {
            let inner: Double = 0.50 + 0.60 * Double(wheel)
            for spoke in 0..<sectors {
                let centre: Double = Double(spoke) * step
                let block: [Vec2] = sector(inner: inner, outer: inner + 0.50, from: centre - 0.45 * step,
                                           to: centre + 0.45 * step, steps: arc)
                count += try Mesh.extrusion(outline: block, depth: 0.14, caps: true).positions.count
                if wheel >= 2 {
                    let tooth: [Vec2] = sector(inner: inner + 0.38, outer: inner + 0.48, from: centre - 0.15 * step,
                                               to: centre + 0.15 * step, steps: 1)
                    count += try Mesh.extrusion(outline: tooth, depth: 0.06, caps: true).positions.count
                }
            }
            if wheel == 1 {
                count += try Mesh.sphere(centre: Vec3(0, 0.28, 0), radius: 0.10, segments: sphere).positions.count
            }
            if wheel >= 2 {
                for bar in 0..<2 {
                    let y: Double = 0.48 + 0.12 * Double(bar)
                    let path: [Vec3] = [Vec3(0.08, y, -inner + 0.35), Vec3(-0.08, y, -inner - 0.25)]
                    count += try Mesh.tube(path: path, radius: 0.035, sides: tube, caps: true,
                                           closed: false).positions.count
                }
            }
        }
        let profile: [Vec2] = [Vec2(0, 0), Vec2(0.04, 0), Vec2(0.04, 0.26), Vec2(0.07, 0.28), Vec2(0.07, 0.34),
                               Vec2(0, 0.36)]
        count += 60 * (try Mesh.revolution(profile: profile, segments: revolution).positions.count)
        count += try Mesh.sphere(centre: Vec3(0, 0.30, 0), radius: 0.30, segments: sphere).positions.count
        return count
    }
}
