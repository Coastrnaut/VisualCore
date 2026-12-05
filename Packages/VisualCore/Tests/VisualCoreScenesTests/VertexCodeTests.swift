// VertexCodeTests — feature R03-G06-05 T-R03G0605-003 (agent A) (research D1; contracts/look.md). `coded` on a
// three-run cube copy writes uv.x = code ÷ scale per run and keeps positions, normals, indices and uv.y bit-equal;
// `code(uvx:scale:)` round-trips every code of scales 8, 16, 64 and 256 and keeps the code at ±0.49 ÷ scale, gives
// 0 below 0, scale − 1 above (scale − 1) ÷ scale, and 0 for NaN and ±∞; the refusals come in the order "scale",
// "count", "code", "total", "uvs"; `cappedTube` on capped tubes of 2 and 5 points sets the first fan's uv.y to 0 and
// the second's to 1, leaves rings and every uv.x unchanged, and refuses a start past the end ("tube"); and the scale-8
// decode equals Color Alchemy Spires' rule Int((uvx · 8).rounded()) clamped on 1,024 grid values.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// The scales of the round-trip test.
private let roundTripScales: [Int] = [8, 16, 64, 256]

/// The error of a refused body, or nil when it returned.
private func refusal(_ body: () throws(VertexCodeError) -> Void) -> VertexCodeError? {
    do throws(VertexCodeError) {
        try body()
        return nil
    } catch {
        return error
    }
}

/// A capped open tube of `count` distinct points (2 … 5) with `sides` sides.
private func cappedTube(points count: Int, sides: Int) throws -> Mesh {
    let path: [Vec3] = [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(2, 1, 0), Vec3(3, 1, 1), Vec3(4, 0, 1)]
    return try Mesh.tube(path: Array(path.prefix(count)), radius: 0.2, sides: sides, caps: true, closed: false)
}

/// `second` appended after `first` (indices shifted), as a merged part mesh.
private func merged(_ first: Mesh, _ second: Mesh) -> Mesh {
    let shift: UInt32 = UInt32(first.positions.count)
    return Mesh(positions: first.positions + second.positions, normals: first.normals + second.normals,
                uvs: first.uvs + second.uvs, indices: first.indices + second.indices.map { $0 + shift })
}

@Test func vertexCodeCodedWritesRunsAndKeepsTheRest() throws {
    let cube: Mesh = Mesh.cube()
    #expect(cube.positions.count == 24)
    let runs: [VertexCodeRun] = [VertexCodeRun(count: 4, code: 1), VertexCodeRun(count: 12, code: 5),
                                 VertexCodeRun(count: 8, code: 7)]
    for scale in [8, 16, 64] {
        let coded: Mesh = try VertexCode.coded(cube, runs: runs, scale: scale)
        #expect(coded.positions == cube.positions)
        #expect(coded.normals == cube.normals)
        #expect(coded.indices == cube.indices)
        #expect(coded.uvs.count == cube.uvs.count)
        var vertex: Int = 0
        for run in runs {
            for _ in 0..<run.count {
                #expect(coded.uvs[vertex].x == Double(run.code) / Double(scale), "scale \(scale) vertex \(vertex)")
                #expect(coded.uvs[vertex].y.bitPattern == cube.uvs[vertex].y.bitPattern, "vertex \(vertex)")
                #expect(VertexCode.code(uvx: coded.uvs[vertex].x, scale: scale) == run.code)
                vertex += 1
            }
        }
        #expect(vertex == 24)
    }
}

@Test func vertexCodeValueIsCodeOverScale() {
    #expect(VertexCode.maxScale == 256)
    #expect(VertexCode.value(code: 0, scale: 8) == 0)
    #expect(VertexCode.value(code: 3, scale: 8) == 0.375)
    #expect(VertexCode.value(code: 63, scale: 64) == 63.0 / 64.0)
    #expect(VertexCode.value(code: 255, scale: 256) == 255.0 / 256.0)
}

@Test func vertexCodeRoundTripsEveryCodeAndItsNeighbourhood() {
    for scale in roundTripScales {
        for code in 0..<scale {
            let value: Double = VertexCode.value(code: code, scale: scale)
            #expect(VertexCode.code(uvx: value, scale: scale) == code, "scale \(scale) code \(code)")
            let below: Double = value - 0.49 / Double(scale)
            let above: Double = value + 0.49 / Double(scale)
            #expect(VertexCode.code(uvx: below, scale: scale) == code, "scale \(scale) code \(code) −0.49")
            #expect(VertexCode.code(uvx: above, scale: scale) == code, "scale \(scale) code \(code) +0.49")
        }
    }
}

@Test func vertexCodeClampsOutOfRangeAndNonFinite() {
    for scale in roundTripScales {
        let top: Double = Double(scale - 1) / Double(scale)
        let low: [Double] = [-0.3, -1, -1e300, -Double.greatestFiniteMagnitude]
        for uvx in low {
            #expect(VertexCode.code(uvx: uvx, scale: scale) == 0, "scale \(scale) uvx \(uvx)")
        }
        let high: [Double] = [top + 0.6 / Double(scale), 1, 1.2, 1e300, Double.greatestFiniteMagnitude]
        for uvx in high {
            #expect(VertexCode.code(uvx: uvx, scale: scale) == scale - 1, "scale \(scale) uvx \(uvx)")
        }
        for uvx in [Double.nan, .infinity, -.infinity] {
            #expect(VertexCode.code(uvx: uvx, scale: scale) == 0, "scale \(scale) uvx \(uvx)")
        }
    }
}

@Test func vertexCodeRefusesInOrder() {
    let cube: Mesh = Mesh.cube()
    let good: [VertexCodeRun] = [VertexCodeRun(count: 12, code: 0), VertexCodeRun(count: 12, code: 7)]
    #expect(refusal { () throws(VertexCodeError) -> Void in _ = try VertexCode.coded(cube, runs: good, scale: 8) }
        == nil)
    for scale in [1, 257] {
        let error: VertexCodeError? = refusal { () throws(VertexCodeError) -> Void in
            _ = try VertexCode.coded(cube, runs: good, scale: scale)
        }
        #expect(error == .runs(reason: "scale"), "scale \(scale)")
    }
    let zeroRun: [VertexCodeRun] = [VertexCodeRun(count: 0, code: 9), VertexCodeRun(count: 24, code: 1)]
    #expect(refusal { () throws(VertexCodeError) -> Void in _ = try VertexCode.coded(cube, runs: zeroRun, scale: 1) }
        == .runs(reason: "scale"))
    #expect(refusal { () throws(VertexCodeError) -> Void in _ = try VertexCode.coded(cube, runs: zeroRun, scale: 8) }
        == .runs(reason: "count"))
    for code in [-1, 8] {
        let runs: [VertexCodeRun] = [VertexCodeRun(count: 12, code: code), VertexCodeRun(count: 13, code: 1)]
        let error: VertexCodeError? = refusal { () throws(VertexCodeError) -> Void in
            _ = try VertexCode.coded(cube, runs: runs, scale: 8)
        }
        #expect(error == .runs(reason: "code"), "code \(code)")
    }
    for last in [11, 13] {
        let runs: [VertexCodeRun] = [VertexCodeRun(count: 12, code: 0), VertexCodeRun(count: last, code: 7)]
        var short: Mesh = cube
        short.uvs.removeLast()
        let error: VertexCodeError? = refusal { () throws(VertexCodeError) -> Void in
            _ = try VertexCode.coded(short, runs: runs, scale: 8)
        }
        #expect(error == .runs(reason: "total"), "last run \(last)")
    }
    let huge: [VertexCodeRun] = [VertexCodeRun(count: Int.max, code: 0), VertexCodeRun(count: Int.max, code: 0)]
    #expect(refusal { () throws(VertexCodeError) -> Void in _ = try VertexCode.coded(cube, runs: huge, scale: 8) }
        == .runs(reason: "total"))
    var short: Mesh = cube
    short.uvs.removeLast()
    #expect(refusal { () throws(VertexCodeError) -> Void in _ = try VertexCode.coded(short, runs: good, scale: 8) }
        == .runs(reason: "uvs"))
}

@Test func vertexCodeCappedTubeMarksTheFans() throws {
    let sides: Int = 6
    let width: Int = sides + 1
    for points in [2, 5] {
        let tube: Mesh = try cappedTube(points: points, sides: sides)
        #expect(tube.positions.count == (points + 2) * width)
        for start in [0, 24] {
            let mesh: Mesh = start == 0 ? tube : merged(Mesh.cube(), tube)
            let fixed: Mesh = try VertexCode.cappedTube(mesh, start: start, points: points, sides: sides)
            #expect(fixed.positions == mesh.positions)
            #expect(fixed.normals == mesh.normals)
            #expect(fixed.indices == mesh.indices)
            let firstFan: Int = start + points * width
            for vertex in 0..<mesh.positions.count {
                #expect(fixed.uvs[vertex].x.bitPattern == mesh.uvs[vertex].x.bitPattern, "vertex \(vertex)")
                if vertex < firstFan {
                    #expect(fixed.uvs[vertex].y.bitPattern == mesh.uvs[vertex].y.bitPattern, "vertex \(vertex)")
                } else if vertex < firstFan + width {
                    #expect(fixed.uvs[vertex].y == 0, "points \(points) start \(start) vertex \(vertex)")
                } else {
                    #expect(fixed.uvs[vertex].y == 1, "points \(points) start \(start) vertex \(vertex)")
                }
            }
            for ring in 0..<points {
                let arc: Double = fixed.uvs[start + ring * width].y
                #expect(arc >= 0 && arc <= 1, "ring \(ring)")
            }
        }
    }
}

@Test func vertexCodeCappedTubeRefusesWhatDoesNotFit() throws {
    let sides: Int = 6
    for points in [2, 5] {
        let mesh: Mesh = merged(Mesh.cube(), try cappedTube(points: points, sides: sides))
        let fits: Int = 24
        #expect(refusal { () throws(VertexCodeError) -> Void in
            _ = try VertexCode.cappedTube(mesh, start: fits, points: points, sides: sides)
        } == nil)
        let cases: [(start: Int, points: Int, sides: Int)] = [
            (fits + 1, points, sides), (mesh.positions.count, points, sides), (-1, points, sides),
            (fits, points + 1, sides), (fits, 1, sides), (fits, points, 2), (fits, points, 257),
            (Int.max, points, sides)
        ]
        for item in cases {
            let error: VertexCodeError? = refusal { () throws(VertexCodeError) -> Void in
                _ = try VertexCode.cappedTube(mesh, start: item.start, points: item.points, sides: item.sides)
            }
            #expect(error == .runs(reason: "tube"), "start \(item.start) points \(item.points) sides \(item.sides)")
        }
        var short: Mesh = mesh
        short.uvs.removeLast()
        #expect(refusal { () throws(VertexCodeError) -> Void in
            _ = try VertexCode.cappedTube(short, start: 0, points: points, sides: sides)
        } == .runs(reason: "tube"))
    }
}

@Test func vertexCodeScaleEightIsTheSpiresRule() {
    for i in 0..<1_024 {
        let uvx: Double = -0.25 + 1.5 * Double(i) / 1_023
        var spires: Int = Int((uvx * 8).rounded())
        if spires < 0 { spires = 0 }
        if spires > 7 { spires = 7 }
        #expect(VertexCode.code(uvx: uvx, scale: 8) == spires, "uvx \(uvx)")
    }
}
