// SceneTestGeometryTests.swift — feature R03-G08-06 lift M6, T-R03G0806-005 (agent B; research D8). Host tests of
// `SceneTestGeometry` (SceneInputTestKit.swift, `#if DEBUG || VISUALCORE_AUTOMATION`; `swift test` builds debug):
//   - each oracle equals a verbatim copy of Bessel Fountain's former private helper (`FountainOracle` below, the body
//     that was byte-equal in the round-three interaction tests) on fixed inputs, bit for bit;
//   - projection: 6 camera poses × 2 viewports × 6 world points, the view-projection matrix and the screen point (nil
//     behind the camera); the default camera puts the origin at the viewport centre;
//   - `inside`: ≥ on every edge (a point exactly `margin` from each edge is inside, where `PickableSampling.isInside`
//     is not), the next representable value outward is outside, NaN and an oversize margin admit nothing;
//   - `rayHitsBox`: rays entering, grazing a face, an edge and a corner, missing, behind and from inside;
//   - `triangleEntry`: a two-triangle square hit in each half, on the shared diagonal and at a vertex, missed, grazed
//     in its plane and behind; a ray from inside a pair of parallel squares meets only the one ahead (t = 1).
// Expected values computed by hand (see each case). Explicit types, plain loops; every test runs in milliseconds.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// Verbatim copies of Bessel Fountain's former private oracles (BesselFountainInteractionTests.swift, R03-G08-05),
/// the independent reference the lift must equal.
private enum FountainOracle {
    /// The view-projection of `camera` for `viewport`.
    static func viewProjection(_ camera: OrbitCamera, _ viewport: Vec2) -> Mat4 {
        camera.viewProjection(aspect: viewport.x / viewport.y)
    }

    /// The screen point of `world`, or nil behind the camera.
    static func screen(_ world: Vec3, _ camera: OrbitCamera, _ viewport: Vec2) -> Vec2? {
        ScreenProjection.project(world, viewProjection: viewProjection(camera, viewport), viewport: viewport)?.point
    }

    /// Whether `point` lies at least `margin` inside the viewport.
    static func inside(_ point: Vec2, _ viewport: Vec2, margin: Double) -> Bool {
        point.x >= margin && point.x <= viewport.x - margin && point.y >= margin && point.y <= viewport.y - margin
    }

    /// Whether the ray o + t d (t ≥ 0) meets the box [low, high] (slab test).
    static func rayHitsBox(_ o: Vec3, _ d: Vec3, _ low: Vec3, _ high: Vec3) -> Bool {
        var enter: Double = 0
        var exit: Double = Double.infinity
        let origin: [Double] = [o.x, o.y, o.z]
        let direction: [Double] = [d.x, d.y, d.z]
        let lows: [Double] = [low.x, low.y, low.z]
        let highs: [Double] = [high.x, high.y, high.z]
        for axis in 0..<3 {
            if abs(direction[axis]) < 1e-300 {
                if origin[axis] < lows[axis] || origin[axis] > highs[axis] { return false }
                continue
            }
            var t0: Double = (lows[axis] - origin[axis]) / direction[axis]
            var t1: Double = (highs[axis] - origin[axis]) / direction[axis]
            if t0 > t1 { swap(&t0, &t1) }
            enter = max(enter, t0)
            exit = min(exit, t1)
            if enter > exit { return false }
        }
        return true
    }

    /// The two-sided Möller–Trumbore distance of the ray (unit `d`) to triangle a, b, c, or nil.
    static func triangleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ c: Vec3) -> Double? {
        let e1: Vec3 = b - a
        let e2: Vec3 = c - a
        let p: Vec3 = d.cross(e2)
        let det: Double = e1.dot(p)
        let scale: Double = e1.length * e2.length
        guard scale > 0, abs(det) > 1e-12 * scale else { return nil }
        let inv: Double = 1 / det
        let s: Vec3 = o - a
        let u: Double = s.dot(p) * inv
        guard u >= -1e-12, u <= 1 + 1e-12 else { return nil }
        let q: Vec3 = s.cross(e1)
        let v: Double = d.dot(q) * inv
        guard v >= -1e-12, u + v <= 1 + 1e-12 else { return nil }
        let t: Double = e2.dot(q) * inv
        return t >= 0 ? t : nil
    }

    /// The nearest entry over the triangles of `mesh` (the loop of the games' `partEntry`, one chunk), or nil.
    static func meshEntry(_ o: Vec3, _ d: Vec3, _ mesh: Mesh) -> Double? {
        var best: Double? = nil
        var k: Int = 0
        while k + 2 < mesh.indices.count {
            let a: Vec3 = mesh.positions[Int(mesh.indices[k])]
            let b: Vec3 = mesh.positions[Int(mesh.indices[k + 1])]
            let c: Vec3 = mesh.positions[Int(mesh.indices[k + 2])]
            k += 3
            guard let t = triangleEntry(o, d, a, b, c) else { continue }
            if let current = best, current <= t { continue }
            best = t
        }
        return best
    }
}

/// A mesh with the given positions and triangles (normals and UVs are irrelevant here).
private func geometryMesh(_ positions: [Vec3], _ indices: [UInt32]) -> Mesh {
    var normals: [Vec3] = []
    var uvs: [Vec2] = []
    for _ in positions {
        normals.append(Vec3(0, 0, 1))
        uvs.append(Vec2(0, 0))
    }
    return Mesh(positions: positions, normals: normals, uvs: uvs, indices: indices)
}

/// The square [-1, 1]² at height `z` as triangles (A, B, C) and (A, C, D), A = (-1, -1), B = (1, -1), C = (1, 1),
/// D = (-1, 1); the first half lies below the diagonal y = x.
private func squareCorners(z: Double) -> [Vec3] {
    [Vec3(-1, -1, z), Vec3(1, -1, z), Vec3(1, 1, z), Vec3(-1, 1, z)]
}

/// One ray case: origin, direction and the expected answer.
private struct RayCase {
    let label: String
    let o: Vec3
    let d: Vec3
    let hits: Bool
}

/// One entry case: origin, direction and the expected parameter (nil: no hit).
private struct EntryCase {
    let label: String
    let o: Vec3
    let d: Vec3
    let t: Double?
}

@Suite struct SceneTestGeometryTests {
    /// The six camera poses of the projection check.
    private static let poses: [OrbitCamera] = [
        OrbitCamera(),
        OrbitCamera(target: Vec3(0.5, -0.25, 1), distance: 7, yaw: 0.6, pitch: 0.3),
        OrbitCamera(target: Vec3(0, 0, 0), distance: 3, yaw: -2.1, pitch: -0.7, fovY: 0.9),
        OrbitCamera(target: Vec3(2, 1, -3), distance: 12, yaw: 3.0, pitch: 1.2, fovY: 1.4, near: 0.5, far: 200),
        OrbitCamera(target: Vec3(0, 0, 0), distance: 1.5, yaw: Double.pi / 2, pitch: 1.55),
        OrbitCamera(target: Vec3(-1, 0, 0), distance: 40, yaw: -0.2, pitch: 0.05, fovY: 0.4),
    ]

    @Test func projectionEqualsTheGamesOracleAtSixPoses() {
        let viewports: [Vec2] = [Vec2(390, 844), Vec2(1194, 834)]
        let worlds: [Vec3] = [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(0, 1, 0), Vec3(-0.5, 0.75, 2), Vec3(3, -2, -4),
                              Vec3(0, 0, 10)]
        var projected: Int = 0
        var behind: Int = 0
        for (index, camera) in Self.poses.enumerated() {
            for viewport in viewports {
                let matrix: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
                #expect(matrix == FountainOracle.viewProjection(camera, viewport), "pose \(index): same matrix")
                #expect(matrix == camera.viewProjection(aspect: viewport.x / viewport.y), "pose \(index): aspect w/h")
                for world in worlds {
                    let got: Vec2? = SceneTestGeometry.screen(world, camera, viewport)
                    let want: Vec2? = FountainOracle.screen(world, camera, viewport)
                    #expect(got == want, "pose \(index), \(viewport), \(world): \(String(describing: got))")
                    if got == nil { behind += 1 } else { projected += 1 }
                }
            }
        }
        #expect(projected > 0 && behind > 0, "both projected and behind-the-camera cases were exercised")
    }

    @Test func defaultCameraCentresTheOriginAndDropsPointsBehind() throws {
        // Eye (0, 0, 5) looking at -z: the origin lies on the axis (screen centre), (0, 0, 10) behind the eye.
        let viewport: Vec2 = Vec2(390, 844)
        let centre: Vec2 = try #require(SceneTestGeometry.screen(Vec3(0, 0, 0), OrbitCamera(), viewport))
        #expect(abs(centre.x - 195) < 1e-9 && abs(centre.y - 422) < 1e-9, "origin at the centre: \(centre)")
        let up: Vec2 = try #require(SceneTestGeometry.screen(Vec3(0, 1, 0), OrbitCamera(), viewport))
        #expect(up.y < centre.y && abs(up.x - 195) < 1e-9, "+y is up the screen (y down)")
        #expect(SceneTestGeometry.screen(Vec3(0, 0, 10), OrbitCamera(), viewport) == nil, "behind the camera: nil")
    }

    @Test func insideIsInclusiveOnEveryEdge() {
        let viewport: Vec2 = Vec2(100, 200)
        let margin: Double = 10
        // Exactly `margin` from the left, right, top and bottom edges, and the inset corners.
        let onEdge: [Vec2] = [Vec2(10, 100), Vec2(90, 100), Vec2(50, 10), Vec2(50, 190), Vec2(10, 10), Vec2(90, 190)]
        for point in onEdge {
            #expect(SceneTestGeometry.inside(point, viewport, margin: margin), "\(point) on the inset edge: inside")
            #expect(!PickableSampling.isInside(point, viewport: viewport, margin: margin), "\(point): strict differs")
            #expect(FountainOracle.inside(point, viewport, margin: margin), "\(point): the games' oracle agrees")
        }
        // The next representable value outward on each edge.
        let outward: [Vec2] = [Vec2(Double(10).nextDown, 100), Vec2(Double(90).nextUp, 100),
                               Vec2(50, Double(10).nextDown), Vec2(50, Double(190).nextUp)]
        for point in outward {
            #expect(!SceneTestGeometry.inside(point, viewport, margin: margin), "\(point) just outside")
            #expect(!FountainOracle.inside(point, viewport, margin: margin), "\(point): the games' oracle agrees")
        }
        #expect(SceneTestGeometry.inside(Vec2(50, 100), viewport, margin: margin), "the centre is inside")
        #expect(!SceneTestGeometry.inside(Vec2(Double.nan, 100), viewport, margin: margin), "NaN is not inside")
        #expect(!SceneTestGeometry.inside(Vec2(50, 100), viewport, margin: 60), "a margin above half a side")
        #expect(SceneTestGeometry.inside(Vec2(50, 100), viewport, margin: 50), "a margin of exactly half a side")
    }

    @Test func rayHitsBoxEntersGrazesAndMisses() {
        let low: Vec3 = Vec3(-1, -1, -1)
        let high: Vec3 = Vec3(1, 1, 1)
        let cases: [RayCase] = [
            RayCase(label: "entering along +z", o: Vec3(0, 0, -5), d: Vec3(0, 0, 1), hits: true),
            RayCase(label: "entering on the diagonal", o: Vec3(-3, -3, -3), d: Vec3(1, 1, 1), hits: true),
            RayCase(label: "grazing the face x = 1", o: Vec3(1, 0, -5), d: Vec3(0, 0, 1), hits: true),
            RayCase(label: "grazing the edge y = z = 1", o: Vec3(-5, 1, 1), d: Vec3(1, 0, 0), hits: true),
            // x slab t ∈ [1, 3], y slab t ∈ [-1, 1]: enter = exit = 1 at the corner (1, 1, 0).
            RayCase(label: "touching the corner (1, 1, 0)", o: Vec3(2, 0, 0), d: Vec3(-1, 1, 0), hits: true),
            RayCase(label: "parallel just past the face", o: Vec3(1.000001, 0, -5), d: Vec3(0, 0, 1), hits: false),
            RayCase(label: "missing above", o: Vec3(0, 2, -5), d: Vec3(0, 0, 1), hits: false),
            // x slab t ∈ [1.5, 3.5], y slab t ∈ [-1, 1]: enter 1.5 > exit 1.
            RayCase(label: "missing past the corner", o: Vec3(2.5, 0, 0), d: Vec3(-1, 1, 0), hits: false),
            RayCase(label: "box behind the origin", o: Vec3(0, 0, 5), d: Vec3(0, 0, 1), hits: false),
            RayCase(label: "from inside along +x", o: Vec3(0, 0, 0), d: Vec3(1, 0, 0), hits: true),
            RayCase(label: "from inside along -y", o: Vec3(0.5, -0.25, 0.9), d: Vec3(0, -1, 0), hits: true),
            RayCase(label: "zero direction inside", o: Vec3(0.5, 0.5, 0.5), d: Vec3(0, 0, 0), hits: true),
            RayCase(label: "zero direction outside", o: Vec3(0.5, 3, 0.5), d: Vec3(0, 0, 0), hits: false),
        ]
        for item in cases {
            let got: Bool = SceneTestGeometry.rayHitsBox(item.o, item.d, low, high)
            #expect(got == item.hits, "\(item.label): \(got)")
            #expect(got == FountainOracle.rayHitsBox(item.o, item.d, low, high), "\(item.label): the games' oracle")
        }
    }

    @Test func triangleEntryOnATwoTriangleSquare() {
        let corners: [Vec3] = squareCorners(z: 0)
        let mesh: Mesh = geometryMesh(corners, [0, 1, 2, 0, 2, 3])
        // Hand values: for d = (0, 0, ±1) every hit has t = |o.z| / |d.z| (the plane z = 0); the half below y = x is
        // the first triangle. Worked for o = (0.5, -0.5, -5): e1 = (2, 0, 0), e2 = (2, 2, 0), det = -4, u = 0.5,
        // v = 0.25, t = 5 exactly.
        let cases: [EntryCase] = [
            EntryCase(label: "first half from below", o: Vec3(0.5, -0.5, -5), d: Vec3(0, 0, 1), t: 5),
            EntryCase(label: "second half from above", o: Vec3(-0.5, 0.5, 4), d: Vec3(0, 0, -1), t: 4),
            EntryCase(label: "non-unit direction", o: Vec3(0.5, -0.5, -5), d: Vec3(0, 0, 2), t: 2.5),
            EntryCase(label: "on the shared diagonal", o: Vec3(0, 0, -5), d: Vec3(0, 0, 1), t: 5),
            EntryCase(label: "at vertex A", o: Vec3(-1, -1, -5), d: Vec3(0, 0, 1), t: 5),
            EntryCase(label: "missing outside", o: Vec3(2, 0, -5), d: Vec3(0, 0, 1), t: nil),
            EntryCase(label: "grazing in the plane", o: Vec3(-5, 0, 0), d: Vec3(1, 0, 0), t: nil),
            EntryCase(label: "square behind the origin", o: Vec3(0.5, -0.5, 5), d: Vec3(0, 0, 1), t: nil),
            EntryCase(label: "starting on the surface", o: Vec3(0.5, -0.5, 0), d: Vec3(0, 0, 1), t: 0),
        ]
        for item in cases {
            let got: Double? = SceneTestGeometry.triangleEntry(item.o, item.d, mesh: mesh)
            #expect(got == item.t, "\(item.label): mesh entry \(String(describing: got))")
            #expect(got == FountainOracle.meshEntry(item.o, item.d, mesh), "\(item.label): the games' loop")
            for triangle in 0..<2 {
                let a: Vec3 = corners[Int(mesh.indices[triangle * 3])]
                let b: Vec3 = corners[Int(mesh.indices[triangle * 3 + 1])]
                let c: Vec3 = corners[Int(mesh.indices[triangle * 3 + 2])]
                let single: Double? = SceneTestGeometry.triangleEntry(item.o, item.d, a, b, c)
                let want: Double? = FountainOracle.triangleEntry(item.o, item.d, a, b, c)
                #expect(single == want, "\(item.label), triangle \(triangle): the games' oracle")
            }
        }
        // The first half alone: hit below the diagonal, miss above it (u + v > 1), both on the diagonal.
        #expect(SceneTestGeometry.triangleEntry(Vec3(0.5, -0.5, -5), Vec3(0, 0, 1), corners[0], corners[1],
                                                corners[2]) == 5, "first half: below the diagonal")
        #expect(SceneTestGeometry.triangleEntry(Vec3(-0.5, 0.5, -5), Vec3(0, 0, 1), corners[0], corners[1],
                                                corners[2]) == nil, "first half: above the diagonal misses")
        // A degenerate triangle never answers.
        #expect(SceneTestGeometry.triangleEntry(Vec3(0, 0, -5), Vec3(0, 0, 1), corners[0], corners[0],
                                                corners[2]) == nil, "degenerate triangle")
    }

    @Test func rayFromInsideMeetsOnlyTheSurfaceAhead() {
        // Squares at z = -1 and z = +1 (the box's top and bottom); for d = (0, 0, ±1) the hit is t = |plane − o.z|.
        var positions: [Vec3] = squareCorners(z: -1)
        positions.append(contentsOf: squareCorners(z: 1))
        let mesh: Mesh = geometryMesh(positions, [0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7])
        let cases: [EntryCase] = [
            EntryCase(label: "from the centre up", o: Vec3(0.25, 0.5, 0), d: Vec3(0, 0, 1), t: 1),
            EntryCase(label: "from the centre down", o: Vec3(0.25, 0.5, 0), d: Vec3(0, 0, -1), t: 1),
            EntryCase(label: "off centre up", o: Vec3(-0.75, 0.25, 0.5), d: Vec3(0, 0, 1), t: 0.5),
            EntryCase(label: "parallel to both", o: Vec3(0.25, 0.5, 0), d: Vec3(1, 0, 0), t: nil),
            EntryCase(label: "from outside, nearer first", o: Vec3(0.25, 0.5, -3), d: Vec3(0, 0, 1), t: 2),
        ]
        for item in cases {
            let got: Double? = SceneTestGeometry.triangleEntry(item.o, item.d, mesh: mesh)
            #expect(got == item.t, "\(item.label): \(String(describing: got))")
            #expect(got == FountainOracle.meshEntry(item.o, item.d, mesh), "\(item.label): the games' loop")
            #expect(SceneTestGeometry.rayHitsBox(item.o, item.d, Vec3(-1, -1, -1), Vec3(1, 1, 1)),
                    "\(item.label): the ray meets the box")
        }
    }

    @Test func meshEntrySkipsTrianglesNamingMissingVertices() {
        // Triangle 0 names vertex 9 (absent) and is skipped; triangle 1 is the first half of the square.
        let mesh: Mesh = geometryMesh(squareCorners(z: 0), [0, 1, 9, 0, 1, 2])
        #expect(SceneTestGeometry.triangleEntry(Vec3(0.5, -0.5, -5), Vec3(0, 0, 1), mesh: mesh) == 5,
                "the valid triangle still answers")
        let empty: Mesh = geometryMesh([], [])
        #expect(SceneTestGeometry.triangleEntry(Vec3(0, 0, -5), Vec3(0, 0, 1), mesh: empty) == nil, "no triangles")
    }
}
