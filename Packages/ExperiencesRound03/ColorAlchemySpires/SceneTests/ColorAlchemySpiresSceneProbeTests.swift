// ColorAlchemySpiresSceneProbeTests — feature R03-G05-04 T-R03G0504-002 (research D5; clarification 4). Before the
// detail rows are fixed, builds the largest shape a level allows from the shared shapes with each row and prints
// `PROBE scene-vertices <row> <count>`: a 6 × 6 board whose 36 plinths hold 3 discs of the 8-sided kind (the base plus
// discs of circumradius 0.34, 0.30, 0.26), 12 beams of 6 cells (8 path points, two end spheres each) and a tray of 6
// kinds with 9 discs each. The rows stand if row 0 is below tier 3's 39,321 vertices and the counts fall strictly from
// row 0 to row 3. Shapes only: the scene compiler is not used. Deterministic; no seed.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite("ColorAlchemySpiresSceneProbe")
struct ColorAlchemySpiresSceneProbeTests {
    /// (tube sides, revolution segments, sphere segments) per row, clarification 4.
    static let rows: [(tube: Int, revolution: Int, sphere: Int)] = [(12, 12, 6), (10, 10, 5), (8, 8, 4), (6, 6, 3)]

    @Test("the largest shape stays below tier 3 at row 0 and shrinks row by row")
    func largestShapeVertices() throws {
        var counts: [Int] = []
        for (row, detail) in Self.rows.enumerated() {
            let count: Int = try Self.largestShape(tube: detail.tube, revolution: detail.revolution,
                                                   sphere: detail.sphere)
            print("PROBE scene-vertices \(row) \(count)")
            counts.append(count)
        }
        #expect(counts[0] < 39_321)
        for row in 1..<counts.count {
            #expect(counts[row] < counts[row - 1], "row \(row)")
        }
    }

    /// n points of circumradius r, vertex 0 at angle π/2, counter-clockwise (research D2).
    static func polygon(_ n: Int, _ r: Double) -> [Vec2] {
        var points: [Vec2] = []
        for j in 0..<n {
            let angle: Double = Double.pi / 2 + 2 * Double.pi * Double(j) / Double(n)
            points.append(Vec2(r * cos(angle), r * sin(angle)))
        }
        return points
    }

    /// (a, b, c) → (a, c, −b) on positions and normals.
    static func flat(_ mesh: Mesh) -> Mesh {
        var out: Mesh = mesh
        for k in 0..<out.positions.count {
            let p: Vec3 = out.positions[k]
            out.positions[k] = Vec3(p.x, p.z, -p.y)
            let n: Vec3 = out.normals[k]
            out.normals[k] = Vec3(n.x, n.z, -n.y)
        }
        return out
    }

    /// Total vertices of the largest shape at one detail row (each part merged as the compiler would).
    static func largestShape(tube: Int, revolution: Int, sphere: Int) throws -> Int {
        let base: [Vec2] = [Vec2(0.34, 0.42), Vec2(-0.34, 0.42), Vec2(-0.42, 0.34), Vec2(-0.42, -0.34),
                            Vec2(-0.34, -0.42), Vec2(0.34, -0.42), Vec2(0.42, -0.34), Vec2(0.42, 0.34)]
        var total: Int = 0
        for r in 0..<6 {
            for c in 0..<6 {
                let x: Double = Double(c) - 2.5
                let z: Double = Double(r) - 2.5
                var meshes: [Mesh] = [flat(try Mesh.extrusion(outline: base, depth: 0.10, caps: true))
                    .translated(by: Vec3(x, 0.05, z))]
                for slot in 0..<3 {
                    let disc: Mesh = flat(try Mesh.extrusion(outline: polygon(8, 0.34 - 0.04 * Double(slot)),
                                                             depth: 0.16, caps: true))
                    meshes.append(disc.translated(by: Vec3(x, 0.20 + 0.20 * Double(slot), z)))
                }
                total += try Mesh.merged(meshes).positions.count
            }
        }
        for beam in 0..<12 {
            let axisIsRow: Bool = beam < 6
            let line: Double = Double(beam % 6) - 2.5
            let y: Double = 0.20 + 0.20 * Double(beam % 3)
            var path: [Vec3] = []
            for k in 0..<8 {
                let along: Double = k == 0 ? -3.25 : (k == 7 ? 3.25 : Double(k - 1) - 2.5)
                path.append(axisIsRow ? Vec3(along, y, line) : Vec3(line, y, along))
            }
            let tubeMesh: Mesh = try Mesh.tube(path: path, radius: 0.045, sides: tube, caps: true, closed: false)
            let start: Mesh = try Mesh.sphere(centre: path[0], radius: 0.10, segments: sphere)
            let end: Mesh = try Mesh.sphere(centre: path[7], radius: 0.10, segments: sphere)
            total += try Mesh.merged([tubeMesh, start, end]).positions.count
        }
        var tray: [Mesh] = []
        for kind in 0..<6 {
            let x: Double = (Double(kind) - 2.5) * 0.90
            let pad: Mesh = flat(try Mesh.extrusion(outline: polygon(kind + 3, 0.36), depth: 0.04, caps: true))
            tray.append(pad.translated(by: Vec3(x, 0.02, 3.6)))
            for j in 0..<9 {
                let disc: Mesh = flat(try Mesh.extrusion(outline: polygon(kind + 3, 0.28), depth: 0.05, caps: true))
                tray.append(disc.translated(by: Vec3(x, 0.085 + 0.07 * Double(j), 3.6)))
            }
        }
        total += try Mesh.merged(tray).positions.count
        _ = revolution   // no rock or fixed spire in the largest shape: revolutions are counted per level
        return total
    }
}
