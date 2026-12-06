// SceneInputTestKitTests.swift — feature R03-G06-06 T-R03G0606-039 (agent S). Host tests of the shared input-test
// kit (SceneInputTestKit.swift, ProjectedCoverage+Exclusive.swift):
//   - a step drag: down, `moves` moves of the step stamped t0 + i / 60, up at the last point (none without release);
//   - a straight drag ends its moves at the end point, the up there; a tap is down and up 0.05 s apart;
//   - a twist keeps every move at positive travel, sums that travel and keeps the finger near its radius; without a
//     ring it is the step drag of (arc, 0) with travel 0;
//   - point sampling: all points up to the limit, the strided middle points above it, tube samples, nothing for a
//     sphere or a missing id;
//   - the output log keeps every output in order;
//   - the exclusive pixels of two overlapping squares are the own square minus the other, eroded by 1, and empty
//     for no own mesh.
// Explicit types, plain loops; every test runs in milliseconds.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// A mesh with the given positions and triangles (normals and UVs are irrelevant here).
private func kitMesh(_ positions: [Vec3], _ indices: [UInt32]) -> Mesh {
    var normals: [Vec3] = []
    var uvs: [Vec2] = []
    for _ in positions {
        normals.append(Vec3(0, 0, 1))
        uvs.append(Vec2(0, 0))
    }
    return Mesh(positions: positions, normals: normals, uvs: uvs, indices: indices)
}

/// An axis-aligned square of NDC corners (x0, y0) … (x1, y1) at z 0 as two triangles.
private func kitSquare(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> Mesh {
    kitMesh([Vec3(x0, y0, 0), Vec3(x1, y0, 0), Vec3(x1, y1, 0), Vec3(x0, y1, 0)], [0, 1, 2, 0, 2, 3])
}

@Suite struct SceneInputTestKitTests {
    @Test func stepDragStampsEveryMove() {
        let events: [PointerEvent] = ScenePointerScript.drag(from: Vec2(10, 20), step: Vec2(3, -1), moves: 4)
        #expect(events.count == 6, "down, four moves, up")
        #expect(events.first?.phase == .began && events.last?.phase == .ended, "down first, up last")
        for (i, event) in events.enumerated() {
            #expect(event.id == ScenePointerScript.pointerID, "event \(i): pointer 1")
            #expect(event.timestamp == 1 + Double(i) / 60, "event \(i): stamped 1 + i / 60")
        }
        for i in 1...4 {
            let want: Vec2 = Vec2(10 + 3 * Double(i), 20 - Double(i))
            #expect(events[i].phase == .moved && events[i].location == want, "move \(i) at \(want)")
        }
        #expect(events[5].location == events[4].location, "the up is at the last move")
        let held: [PointerEvent] = ScenePointerScript.drag(from: Vec2(10, 20), step: Vec2(3, -1), moves: 4, t0: 5,
                                                           release: false)
        #expect(held.count == 5 && held.last?.phase == .moved, "no up without release")
        #expect(held.first?.timestamp == 5, "the down at t0")
    }

    @Test func straightDragEndsAtTheEndAndTapHolds() {
        let end: Vec2 = Vec2(40, 0)
        let events: [PointerEvent] = ScenePointerScript.drag(from: Vec2(0, 0), to: end, moves: 4, t0: 20)
        #expect(events.count == 6, "down, four moves, up")
        #expect(events[2].location == Vec2(20, 0), "move 2 of 4 is halfway")
        #expect(events[5].location == end && events[5].phase == .ended, "the up at the end point")
        #expect(events[5].timestamp == 20 + 5.0 / 60, "the up at t0 + 5 / 60")
        let held: [PointerEvent] = ScenePointerScript.drag(from: Vec2(0, 0), to: end, moves: 4, t0: 1, release: false)
        #expect(held.count == 5, "no up without release")
        let tap: [PointerEvent] = ScenePointerScript.tap(at: Vec2(7, 8), t0: 3)
        #expect(tap.count == 2 && tap[0].phase == .began && tap[1].phase == .ended, "a tap is down and up")
        #expect(tap[1].timestamp == 3 + 0.05 && tap[1].location == Vec2(7, 8), "up 0.05 s later at the same point")
    }

    @Test func twistTravelsPositivelyAboutTheCentre() throws {
        let ring: RingTwist = try #require(RingTwist(centre: Vec3(0, 0, 0), axis: Vec3(0, 0, 1), radius: 0.5,
                                                     viewport: Vec2(200, 200), viewProjection: .identity,
                                                     eye: Vec3(0, 0, 5), minimumExtent: 0))
        let start: Vec2 = Vec2(ring.centre.x + 40, ring.centre.y)
        let script: (events: [PointerEvent], travel: Double) = ScenePointerScript.twist(from: start, twist: ring,
                                                                                         arc: 2, moves: 6, t0: 10)
        #expect(script.events.count == 8, "down, six moves, up")
        var sum: Double = 0
        for i in 1...6 {
            let from: Vec2 = script.events[i - 1].location
            let delta: Vec2 = script.events[i].location - from
            let travel: Double = ring.travel(at: from, delta: delta)
            #expect(travel > 0, "move \(i) travels positively: \(travel)")
            sum += travel
            let radius: Double = (script.events[i].location - ring.centre).length
            #expect(abs(radius - 40) < 1, "move \(i) stays near the 40-point radius: \(radius)")
            #expect(script.events[i].timestamp == 10 + Double(i) / 60, "move \(i) stamped 10 + i / 60")
        }
        #expect(abs(sum - script.travel) < 1e-9, "the summed travel \(script.travel) vs \(sum)")
        let held: (events: [PointerEvent], travel: Double) = ScenePointerScript.twist(from: start, twist: ring,
                                                                                       arc: 2, moves: 6,
                                                                                       release: false)
        #expect(held.events.count == 7 && held.events.last?.phase == .moved, "no up without release")
        let flat: (events: [PointerEvent], travel: Double) = ScenePointerScript.twist(from: start, twist: nil,
                                                                                       arc: 2, moves: 3)
        #expect(flat.events == ScenePointerScript.drag(from: start, step: Vec2(2, 0), moves: 3),
                "no ring: the drag of (arc, 0)")
        #expect(flat.travel == 0, "no ring: no travel")
    }

    @Test func pointSamplingStridesFromTheMiddle() throws {
        var positions: [Vec3] = []
        for i in 0..<10 { positions.append(Vec3(Double(i), 0, 0)) }
        let mesh: Mesh = kitMesh(positions, [0, 1, 2])
        let samples: CurveSamples = try CurveSamples(positions: [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(2, 0, 0)],
                                                     closed: false)
        let pickables: [Pickable] = [
            Pickable(id: 3, shape: .mesh(mesh)),
            Pickable(id: 4, shape: .sphere(center: Vec3(0, 0, 0), radius: 1)),
            Pickable(id: 5, shape: .tube(samples, radius: 0.1)),
        ]
        let strided: [Vec3] = PickableSampling.points(of: 3, in: pickables, limit: 4)
        #expect(strided == [positions[1], positions[3], positions[5], positions[7]], "stride 2 from index 1")
        #expect(PickableSampling.points(of: 3, in: pickables, limit: 10) == positions, "all at the limit")
        #expect(PickableSampling.points(of: 4, in: pickables, limit: 4).isEmpty, "no points of a sphere")
        #expect(PickableSampling.points(of: 9, in: pickables, limit: 4).isEmpty, "no points of a missing id")
        #expect(PickableSampling.points(of: 5, in: pickables, limit: 4) == samples.positions, "a tube's samples")
    }

    @MainActor @Test func outputLogKeepsTheOrder() {
        let log: SceneOutputLog<Int> = SceneOutputLog<Int>()
        #expect(log.outputs.isEmpty, "a fresh log is empty")
        for value in [3, 1, 2] { log.record(value) }
        #expect(log.outputs == [3, 1, 2], "outputs in order")
    }

    @Test func exclusivePixelsLeaveTheOthersOut() {
        let size: Int = 16
        let own: Mesh = kitSquare(-1, -1, 0.5, 0.5)
        let other: Mesh = kitSquare(0, 0, 1, 1)
        let mine: ProjectedCoverage = ProjectedCoverage.mask([own], viewProjection: .identity, size: size)
        let rest: ProjectedCoverage = ProjectedCoverage.mask([other], viewProjection: .identity, size: size)
        var cells: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<(size * size) { cells[p] = mine.cells[p] && !rest.cells[p] }
        let eroded: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
        var want: [Int] = []
        for p in 0..<(size * size) where eroded.cells[p] { want.append(p) }
        let got: [Int] = ProjectedCoverage.exclusivePixels(own: [own], others: [other], viewProjection: .identity,
                                                           size: size)
        #expect(got == want, "own minus others, eroded by 1")
        #expect(!got.isEmpty, "some pixels are the own square's alone")
        for p in got { #expect(!rest.cells[p], "pixel \(p) is not the other square's") }
        var plain: [Int] = []
        for p in 0..<(size * size) where cells[p] { plain.append(p) }
        let unEroded: [Int] = ProjectedCoverage.exclusivePixels(own: [own], others: [other],
                                                                viewProjection: .identity, size: size, erosion: 0)
        #expect(unEroded == plain, "erosion 0 keeps every exclusive pixel")
        #expect(ProjectedCoverage.exclusivePixels(own: [], others: [other], viewProjection: .identity,
                                                  size: size).isEmpty, "no own mesh: no pixels")
    }
}
