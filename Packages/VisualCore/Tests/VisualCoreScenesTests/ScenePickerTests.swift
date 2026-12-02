// ScenePickerTests — feature R03-F06 T-R03F06-003 (FR-R03F06-001 to FR-R03F06-004, FR-R03F06-007; SC-R03F06-001 to
// SC-R03F06-003, SC-R03F06-006; clarifications 2–4). The shared picker against independent brute-force references:
// spheres and boxes against `Ray3`; capsules and tubes against a march along the ray with
// `SegmentDistance.squared(point:segment:)` (steps of the distance to the surface plus 1e-7) and a bisection to
// 1e-12; ribbons, meshes and polytopes against every triangle (`Mesh.ribbon`, the mesh itself, `PolytopeMeshes.mesh`)
// through `Ray3.intersect(triangle:)`; instance lists against per-instance inverse transforms. Pass: the same id (and
// instance) and a distance within 1e-6 · max(1, d). Four family scenes (clarification 5) are picked through an 8 × 8
// grid of screen points from a fixed camera and compared with an in-test brute force over all pickables. Ties, a
// start inside, the screen fallback, missed taps and the refusals use fixed inputs. No randomness, no wall-clock
// asserts; plain loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct ScenePickerTests {
    // MARK: - Camera and helpers

    /// The fixed camera of the family scenes and the fallback cases: eye (0, 0, 8) looking at the origin, 40° field
    /// of view, 256 × 256 points.
    static let viewport: Vec2 = Vec2(256, 256)

    private func viewProjection() -> Mat4 {
        let projection: Mat4 = Mat4.perspective(fovY: 40 * Double.pi / 180, aspect: 1, near: 0.5, far: 60)
        let view: Mat4 = Mat4.lookAt(eye: Vec3(0, 0, 8), target: Vec3(0, 0, 0), up: Vec3(0, 1, 0))
        return projection * view
    }

    private func makeRay(_ origin: Vec3, _ direction: Vec3) throws -> Ray3 {
        try #require(Ray3(origin: origin, direction: direction))
    }

    private func touchRay(_ touch: Vec2) throws -> Ray3 {
        let inverse: Mat4 = try #require(viewProjection().inverse)
        return try #require(ScreenProjection.ray(through: touch, viewport: Self.viewport,
                                                 inverseViewProjection: inverse))
    }

    private func screenPoint(_ world: Vec3) throws -> Vec2 {
        let projected = try #require(ScreenProjection.project(world, viewProjection: viewProjection(),
                                                              viewport: Self.viewport))
        return projected.point
    }

    private func close(_ a: Double, _ b: Double) -> Bool {
        abs(a - b) <= 1e-6 * max(1, max(abs(a), abs(b)))
    }

    private func samples(_ points: [Vec3], closed: Bool = false) throws -> CurveSamples {
        try CurveSamples(positions: points, closed: closed)
    }

    private func plane(_ a: Int32, _ b: Int32, _ c: Int32, _ d: Int64) throws -> HalfSpace {
        try HalfSpace(a: a, b: b, c: c, d: d)
    }

    /// Deterministic rays: origins on a sphere of `distance` around `center` (a golden-angle spiral), aimed at the
    /// centre plus an offset of up to `spread` per axis, so that some rays miss.
    private func probeRays(center: Vec3, distance: Double, spread: Double, count: Int) throws -> [Ray3] {
        var rays: [Ray3] = []
        for k in 0..<count {
            let z: Double = 1 - 2 * (Double(k) + 0.5) / Double(count)
            let ring: Double = (1 - z * z).squareRoot()
            let theta: Double = 2.399963229728653 * Double(k)
            let origin: Vec3 = center + Vec3(ring * cos(theta), ring * sin(theta), z) * distance
            let offset: Vec3 = Vec3(sin(1.7 * Double(k)), cos(1.3 * Double(k)), sin(0.7 * Double(k) + 1)) * spread
            rays.append(try makeRay(origin, center + offset - origin))
        }
        return rays
    }

    // MARK: - Brute-force references

    /// A reference hit: instance (for instance lists) and distance.
    private struct Reference {
        let id: Int
        let instance: Int?
        let distance: Double
    }

    /// The nearest triangle hit over every triangle of `mesh` (no bounds early-out).
    private func allTriangles(_ ray: Ray3, _ mesh: Mesh) -> RayHit3? {
        var best: RayHit3?
        var k: Int = 0
        while k + 2 < mesh.indices.count {
            let a: Vec3 = mesh.positions[Int(mesh.indices[k])]
            let b: Vec3 = mesh.positions[Int(mesh.indices[k + 1])]
            let c: Vec3 = mesh.positions[Int(mesh.indices[k + 2])]
            k += 3
            guard let hit = ray.intersect(triangle: a, b, c) else { continue }
            if let current = best, hit.distance >= current.distance { continue }
            best = hit
        }
        return best
    }

    /// The signed distance from `p` to the union of capsules of `radius` around `segments`.
    private func field(_ p: Vec3, _ segments: [Segment3], _ radius: Double) -> Double {
        var nearest: Double = Double.infinity
        for segment in segments {
            nearest = min(nearest, SegmentDistance.squared(point: p, segment: segment))
        }
        return nearest.squareRoot() - radius
    }

    /// March along the ray in steps of the distance to the surface plus 1e-7 until the first point inside, then
    /// bisect the last step to 1e-12; nil when the ray leaves 1,000 units without entering.
    private func march(_ ray: Ray3, _ segments: [Segment3], _ radius: Double) -> Double? {
        if field(ray.origin, segments, radius) <= 0 { return 0 }
        var previous: Double = 0
        var t: Double = 0
        for _ in 0..<2_000_000 {
            let value: Double = field(ray.origin + ray.direction * t, segments, radius)
            if value <= 0 {
                var low: Double = previous, high: Double = t
                while high - low > 1e-12 {
                    let middle: Double = (low + high) / 2
                    if field(ray.origin + ray.direction * middle, segments, radius) <= 0 {
                        high = middle
                    } else {
                        low = middle
                    }
                }
                return (low + high) / 2
            }
            if value <= 1e-12 { return t }
            previous = t
            t += value + 1e-7
            if t > 1_000 { return nil }
        }
        return nil
    }

    private func segments(_ points: [Vec3], closed: Bool) throws -> [Segment3] {
        var result: [Segment3] = []
        let count: Int = closed ? points.count : points.count - 1
        for i in 0..<count { result.append(try Segment3(points[i], points[(i + 1) % points.count])) }
        return result
    }

    /// The brute-force hit of one shape: (instance, distance).
    private func reference(_ ray: Ray3, _ shape: PickShape) throws -> (instance: Int?, distance: Double)? {
        switch shape {
        case let .sphere(center, radius):
            guard let hit = ray.intersect(sphereCenter: center, radius: radius) else { return nil }
            return (nil, hit.distance)
        case let .box(low, high):
            guard let hit = ray.intersect(boxMin: low, boxMax: high) else { return nil }
            return (nil, hit.distance)
        case let .capsule(a, b, radius):
            guard let t = march(ray, [try Segment3(a, b)], radius) else { return nil }
            return (nil, t)
        case let .tube(curve, radius):
            let parts: [Segment3] = try segments(curve.positions, closed: curve.isClosed)
            guard let t = march(ray, parts, radius) else { return nil }
            return (nil, t)
        case let .ribbon(curve, width):
            let mesh: Mesh = try Mesh.ribbon(curve, width: .constant(width))
            guard let hit = allTriangles(ray, mesh) else { return nil }
            return (nil, hit.distance)
        case let .polytope(polytope):
            guard let hit = allTriangles(ray, PolytopeMeshes.mesh(polytope)) else { return nil }
            return (nil, hit.distance)
        case let .mesh(mesh):
            guard let hit = allTriangles(ray, mesh) else { return nil }
            return (nil, hit.distance)
        case let .instances(mesh, models):
            var best: (instance: Int?, distance: Double)?
            for index in 0..<models.count {
                let inverse: Mat4 = try #require(models[index].inverse)
                guard let local = Ray3(origin: inverse.applyPoint(ray.origin),
                                       direction: inverse.applyVector(ray.direction)),
                      let hit = allTriangles(local, mesh) else { continue }
                let distance: Double = (models[index].applyPoint(hit.point) - ray.origin).length
                if let current = best, distance >= current.distance - 1e-9 * max(1, distance) { continue }
                best = (index, distance)
            }
            return best
        }
    }

    /// The brute-force nearest pickable with the contract's tie rule.
    private func referencePick(_ ray: Ray3, _ pickables: [Pickable]) throws -> Reference? {
        var best: Reference?
        for pickable in pickables {
            guard let hit = try reference(ray, pickable.shape) else { continue }
            let candidate: Reference = Reference(id: pickable.id, instance: hit.instance, distance: hit.distance)
            if let current = best {
                let scale: Double = max(1, max(candidate.distance, current.distance))
                if abs(candidate.distance - current.distance) <= 1e-9 * scale {
                    if candidate.id > current.id { continue }
                } else if candidate.distance > current.distance {
                    continue
                }
            }
            best = candidate
        }
        return best
    }

    /// Picks every ray and compares it with the brute force; returns the number of hits.
    @discardableResult
    private func compare(_ rays: [Ray3], _ pickables: [Pickable]) throws -> Int {
        var hits: Int = 0
        for ray in rays {
            let result: PickResult? = try ScenePicker.pick(ray: ray, among: pickables)
            let expected: Reference? = try referencePick(ray, pickables)
            #expect((result == nil) == (expected == nil))
            guard let got = result, let want = expected else { continue }
            hits += 1
            #expect(got.id == want.id)
            #expect(got.instance == want.instance)
            #expect(close(got.distance, want.distance))
            #expect(got.kind == .geometric)
            #expect(got.distance >= 0)
            #expect(abs(got.normal.length - 1) <= 1e-9)
            #expect(got.normal.dot(ray.direction) <= 1e-12)
            let onRay: Vec3 = ray.origin + ray.direction * got.distance
            #expect((got.point - onRay).length <= 1e-6 * max(1, got.distance))
        }
        return hits
    }

    // MARK: - Shapes used by several tests

    private func unitCube() throws -> ExactPolytope {
        try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 1, 1))
    }

    /// R03-F03's documented 64-cut sequence on the box [−100, 100]³ (the formula of PolytopeMeshesTests, copied).
    private func sixtyFourCutSolid() throws -> ExactPolytope {
        var polytope: ExactPolytope = try ExactPolytope(boxMin: (-100, -100, -100), boxMax: (100, 100, 100))
        for k in 0..<64 {
            let a: Int32 = Int32((k * 7) % 11 - 5)
            let b: Int32 = Int32((k * 5) % 13 - 6)
            let c: Int32 = Int32((k * 3) % 7 - 3)
            if a == 0 && b == 0 && c == 0 { continue }
            polytope = try polytope.clipped(by: try plane(a, b, c, Int64(60 + k)))
        }
        return polytope
    }

    /// The corner-cut cube [−1, 1]³ ∩ {x + y + z ≤ 2} ∩ {−x − y − z ≤ 2}.
    private func cutCube() throws -> ExactPolytope {
        let box: ExactPolytope = try ExactPolytope(boxMin: (-1, -1, -1), boxMax: (1, 1, 1))
        return try box.clipped(by: try plane(1, 1, 1, 2)).clipped(by: try plane(-1, -1, -1, 2))
    }

    /// A 4 × 4 × 4 lattice of the corner-cut cube, scaled by 0.3, rotated a little per instance; the instance index
    /// is (ix · 4 + iy) · 4 + iz, layer iz at z = −1 − 1.5 · iz.
    private func latticeModels() -> [Mat4] {
        var models: [Mat4] = []
        for ix in 0..<4 {
            for iy in 0..<4 {
                for iz in 0..<4 {
                    let index: Int = (ix * 4 + iy) * 4 + iz
                    let position: Vec3 = Vec3(-2.1 + 1.4 * Double(ix), -2.1 + 1.4 * Double(iy), -1 - 1.5 * Double(iz))
                    let turn: Mat4 = Mat4.rotation(Quat(axis: Vec3(1, 2, 3), angle: 0.1 * Double(index)))
                    models.append(Mat4.translation(position) * turn * Mat4.scale(Vec3(0.3, 0.3, 0.3)))
                }
            }
        }
        return models
    }

    // MARK: - Eight kinds against references

    @Test func sphereAndBoxMatchRay3() throws {
        let sphere: Pickable = Pickable(id: 1, shape: .sphere(center: Vec3(0.2, -0.1, 0.3), radius: 0.8))
        let box: Pickable = Pickable(id: 2, shape: .box(min: Vec3(-0.5, -0.7, -0.4), max: Vec3(0.6, 0.5, 0.7)))
        let rays: [Ray3] = try probeRays(center: Vec3(0, 0, 0), distance: 5, spread: 0.9, count: 32)
        var hits: Int = 0
        for ray in rays {
            let s: PickResult? = try ScenePicker.pick(ray: ray, among: [sphere])
            let sRef: RayHit3? = ray.intersect(sphereCenter: Vec3(0.2, -0.1, 0.3), radius: 0.8)
            #expect(s?.distance == sRef?.distance)
            #expect(s?.normal == sRef?.normal)
            let b: PickResult? = try ScenePicker.pick(ray: ray, among: [box])
            let bRef: RayHit3? = ray.intersect(boxMin: Vec3(-0.5, -0.7, -0.4), boxMax: Vec3(0.6, 0.5, 0.7))
            #expect(b?.distance == bRef?.distance)
            #expect(b?.normal == bRef?.normal)
            if s != nil { hits += 1 }
        }
        #expect(hits >= 8)
        #expect(try compare(rays, [sphere, box]) >= 8)
    }

    @Test func capsuleMatchesMarch() throws {
        let shapes: [Pickable] = [
            Pickable(id: 0, shape: .capsule(a: Vec3(-1, 0, 0), b: Vec3(1, 0.5, 0.3), radius: 0.4)),
            Pickable(id: 1, shape: .capsule(a: Vec3(0.3, 0.3, 0.3), b: Vec3(0.3, 0.3, 0.3), radius: 0.5)),
            Pickable(id: 2, shape: .capsule(a: Vec3(0, -1, -0.5), b: Vec3(0, 1, -0.5), radius: 0.2)),
        ]
        for pickable in shapes {
            let rays: [Ray3] = try probeRays(center: Vec3(0, 0, 0), distance: 6, spread: 0.4, count: 32)
            let hits: Int = try compare(rays, [pickable])
            #expect(hits >= 4)
            guard case let .capsule(a, b, radius) = pickable.shape else { continue }
            for ray in rays {
                guard let got = try ScenePicker.pick(ray: ray, among: [pickable]) else { continue }
                // The normal is the unit vector from the nearest axis point to the hit point.
                let axis: Vec3 = b - a
                let length2: Double = axis.dot(axis)
                let u: Double = length2 > 0 ? min(1, max(0, (got.point - a).dot(axis) / length2)) : 0
                let expected: Vec3 = (got.point - (a + axis * u)) / radius
                #expect((got.normal - expected).length <= 1e-6)
            }
        }
    }

    @Test func tubeMatchesMarch() throws {
        var helix: [Vec3] = []
        for k in 0..<20 {
            let t: Double = 2 * Double.pi * Double(k) / 19
            helix.append(Vec3(cos(t), sin(t), 0.3 * t - 0.9))
        }
        var loop: [Vec3] = []
        for k in 0..<12 {
            let t: Double = 2 * Double.pi * Double(k) / 12
            loop.append(Vec3(0.8 * cos(t), 0.1, 0.8 * sin(t)))
        }
        let open: Pickable = Pickable(id: 3, shape: .tube(try samples(helix), radius: 0.15))
        let closed: Pickable = Pickable(id: 4, shape: .tube(try samples(loop, closed: true), radius: 0.1))
        let rays: [Ray3] = try probeRays(center: Vec3(0, 0, 0), distance: 6, spread: 1.0, count: 32)
        #expect(try compare(rays, [open]) >= 4)
        #expect(try compare(rays, [closed]) >= 2)
        #expect(try compare(rays, [open, closed]) >= 4)
    }

    @Test func ribbonMatchesEveryTriangle() throws {
        var wave: [Vec3] = []
        for k in 0..<17 {
            let x: Double = -1.6 + 0.2 * Double(k)
            wave.append(Vec3(x, 0.3 * sin(2 * x), 0.2 * cos(3 * x)))
        }
        var loop: [Vec3] = []
        for k in 0..<10 {
            let t: Double = 2 * Double.pi * Double(k) / 10
            loop.append(Vec3(cos(t), sin(t), 0.2 * sin(2 * t)))
        }
        let open: Pickable = Pickable(id: 5, shape: .ribbon(try samples(wave), width: 0.6))
        let closed: Pickable = Pickable(id: 6, shape: .ribbon(try samples(loop, closed: true), width: 0.4))
        let rays: [Ray3] = try probeRays(center: Vec3(0, 0, 0), distance: 5, spread: 0.7, count: 32)
        try compare(rays, [open])
        try compare(rays, [closed])
        #expect(try compare(rays, [open, closed]) >= 2)
    }

    @Test func polytopeMatchesItsMeshTriangles() throws {
        let cube: Pickable = Pickable(id: 7, shape: .polytope(try unitCube()))
        let cubeRays: [Ray3] = try probeRays(center: Vec3(0.5, 0.5, 0.5), distance: 5, spread: 0.6, count: 32)
        #expect(try compare(cubeRays, [cube]) >= 8)
        let cut: Pickable = Pickable(id: 8, shape: .polytope(try cutCube()))
        let cutRays: [Ray3] = try probeRays(center: Vec3(0, 0, 0), distance: 6, spread: 1.1, count: 32)
        #expect(try compare(cutRays, [cut]) >= 8)
        let solid: Pickable = Pickable(id: 9, shape: .polytope(try sixtyFourCutSolid()))
        let solidRays: [Ray3] = try probeRays(center: Vec3(0, 0, 0), distance: 200, spread: 12, count: 32)
        #expect(try compare(solidRays, [solid]) >= 8)
        // Straight down onto the cube's top face: the entering face's outward normal.
        let down: Ray3 = try makeRay(Vec3(0.3, 0.6, 4), Vec3(0, 0, -1))
        let top: PickResult = try #require(try ScenePicker.pick(ray: down, among: [cube]))
        #expect(top.distance == 3)
        #expect(top.normal == Vec3(0, 0, 1))
        #expect(top.point == Vec3(0.3, 0.6, 1))
    }

    @Test func meshMatchesEveryTriangle() throws {
        let sphere: Pickable = Pickable(id: 10, shape: .mesh(Mesh.uvSphere(segments: 24, rings: 12, radius: 1.5)))
        let cube: Pickable = Pickable(id: 11, shape: .mesh(Mesh.cube()))
        let rays: [Ray3] = try probeRays(center: Vec3(0, 0, 0), distance: 6, spread: 1.2, count: 32)
        #expect(try compare(rays, [sphere]) >= 8)
        #expect(try compare(rays, [cube]) >= 4)
        // A mesh has no inside rule: from the centre the far side of the sphere mesh is hit.
        let outward: Ray3 = try makeRay(Vec3(0, 0, 0), Vec3(0.3, 0.4, 1))
        let far: PickResult = try #require(try ScenePicker.pick(ray: outward, among: [sphere]))
        let expected: RayHit3 = try #require(allTriangles(outward, Mesh.uvSphere(segments: 24, rings: 12, radius: 1.5)))
        #expect(close(far.distance, expected.distance))
        #expect(far.distance > 1.4)
    }

    @Test func instanceLatticeNamesTheInstance() throws {
        let mesh: Mesh = PolytopeMeshes.mesh(try cutCube())
        let lattice: Pickable = Pickable(id: 12, shape: .instances(mesh, models: latticeModels()))
        // Straight down onto every column: the nearest layer (iz = 0) is picked.
        for ix in 0..<4 {
            for iy in 0..<4 {
                let origin: Vec3 = Vec3(-2.1 + 1.4 * Double(ix), -2.1 + 1.4 * Double(iy), 10)
                let ray: Ray3 = try makeRay(origin, Vec3(0, 0, -1))
                let got: PickResult = try #require(try ScenePicker.pick(ray: ray, among: [lattice]))
                #expect(got.id == 12)
                #expect(got.instance == (ix * 4 + iy) * 4)
                let want: Reference = try #require(try referencePick(ray, [lattice]))
                #expect(want.instance == got.instance)
                #expect(close(got.distance, want.distance))
            }
        }
        let rays: [Ray3] = try probeRays(center: Vec3(0, 0, -3), distance: 12, spread: 2.5, count: 32)
        try compare(rays, [lattice])
    }

    // MARK: - Family scenes (8 × 8 screen grid each)

    /// Wave mathematics: 4 harmonic tubes, a ribbon and 18 marker spheres.
    private func waveScene() throws -> [Pickable] {
        var scene: [Pickable] = []
        for k in 0..<4 {
            let y0: Double = -1.5 + Double(k)
            var points: [Vec3] = []
            for s in 0..<25 {
                let x: Double = -2.6 + 5.2 * Double(s) / 24
                points.append(Vec3(x, y0 + 0.2 * sin(2 * x + Double(k)), 0.4 * cos(1.5 * x + Double(k))))
            }
            scene.append(Pickable(id: k, shape: .tube(try samples(points), radius: 0.26)))
        }
        var band: [Vec3] = []
        for s in 0..<17 {
            let x: Double = -2.6 + 5.2 * Double(s) / 16
            band.append(Vec3(x, 2.4 + 0.1 * sin(3 * x), 0))
        }
        scene.append(Pickable(id: 4, shape: .ribbon(try samples(band), width: 0.4)))
        for k in 0..<3 {
            for m in 0..<6 {
                let center: Vec3 = Vec3(-2.5 + Double(m), -1.0 + Double(k), 0.7)
                scene.append(Pickable(id: 10 + 6 * k + m, shape: .sphere(center: center, radius: 0.2)))
            }
        }
        return scene
    }

    /// Chromatic logic: 16 boxes and 12 thin edge capsules in front of them.
    private func chromaticScene() -> [Pickable] {
        var scene: [Pickable] = []
        for i in 0..<4 {
            for j in 0..<4 {
                let center: Vec3 = Vec3(-1.8 + 1.2 * Double(i), -1.8 + 1.2 * Double(j), -0.6)
                let half: Vec3 = Vec3(0.45, 0.45, 0.45)
                scene.append(Pickable(id: i * 4 + j, shape: .box(min: center - half, max: center + half)))
            }
        }
        for k in 0..<6 {
            let y: Double = -2.4 + 0.96 * Double(k)
            scene.append(Pickable(id: 20 + k, shape: .capsule(a: Vec3(-2.6, y, 0.5), b: Vec3(2.6, y, 0.5),
                                                               radius: 0.07)))
            let x: Double = -2.4 + 0.96 * Double(k)
            scene.append(Pickable(id: 26 + k, shape: .capsule(a: Vec3(x, -2.6, 0.3), b: Vec3(x, 2.6, 0.3),
                                                               radius: 0.07)))
        }
        return scene
    }

    /// Temporal puzzles: one solid sphere mesh and 8 ghost cubes as instances.
    private func temporalScene() -> [Pickable] {
        var ghosts: [Mat4] = []
        for k in 0..<8 {
            let angle: Double = 2 * Double.pi * Double(k) / 8 + 0.3
            let position: Vec3 = Vec3(2.2 * cos(angle), 2.2 * sin(angle), -0.2 * Double(k))
            let turn: Mat4 = Mat4.rotation(Quat(axis: Vec3(1, 1, 1), angle: 0.4 * Double(k)))
            let size: Mat4 = Mat4.scale(Vec3(0.8, 0.8, 0.8 + 0.1 * Double(k)))
            ghosts.append(Mat4.translation(position) * turn * size)
        }
        return [
            Pickable(id: 0, shape: .mesh(Mesh.uvSphere(segments: 24, rings: 12, radius: 1.2))),
            Pickable(id: 1, shape: .instances(Mesh.cube(), models: ghosts)),
        ]
    }

    /// Crystal solids: a cut octagonal prism in front of a 64-instance lattice.
    private func crystalScene() throws -> [Pickable] {
        var prism: ExactPolytope = try ExactPolytope(boxMin: (-1, -1, 1), boxMax: (1, 1, 3))
        prism = try prism.clipped(by: try plane(1, 1, 0, 1)).clipped(by: try plane(-1, 1, 0, 1))
        prism = try prism.clipped(by: try plane(1, -1, 0, 1)).clipped(by: try plane(-1, -1, 0, 1))
        prism = try prism.clipped(by: try plane(0, 1, 2, 6))
        return [
            Pickable(id: 0, shape: .polytope(prism)),
            Pickable(id: 1, shape: .instances(PolytopeMeshes.mesh(try cutCube()), models: latticeModels())),
        ]
    }

    /// Picks an 8 × 8 grid of screen points by ray and by touch; returns the number of geometric hits.
    private func gridHits(_ scene: [Pickable]) throws -> Int {
        var rays: [Ray3] = []
        var touches: [Vec2] = []
        for j in 0..<8 {
            for i in 0..<8 {
                let touch: Vec2 = Vec2((Double(i) + 0.5) * 32, (Double(j) + 0.5) * 32)
                touches.append(touch)
                rays.append(try touchRay(touch))
            }
        }
        #expect(rays.count == 64)
        let hits: Int = try compare(rays, scene)
        for k in 0..<touches.count {
            guard let byRay = try ScenePicker.pick(ray: rays[k], among: scene) else { continue }
            let byTouch: PickResult? = try ScenePicker.pick(touch: touches[k], viewport: Self.viewport,
                                                            viewProjection: viewProjection(), among: scene)
            #expect(byTouch == byRay)
        }
        return hits
    }

    @Test func waveMathematicsGrid() throws {
        #expect(try gridHits(try waveScene()) >= 12)
    }

    @Test func chromaticLogicGrid() throws {
        #expect(try gridHits(chromaticScene()) >= 12)
    }

    @Test func temporalPuzzlesGrid() throws {
        #expect(try gridHits(temporalScene()) >= 12)
    }

    @Test func crystalSolidsGrid() throws {
        #expect(try gridHits(try crystalScene()) >= 12)
    }

    // MARK: - Ties

    @Test func tiesGoToTheLowerIdThenTheLowerInstance() throws {
        let down: Ray3 = try makeRay(Vec3(0.1, 0.2, 5), Vec3(0, 0, -1))
        let unit: Vec3 = Vec3(1, 1, 1)
        // 1. Two equal spheres.
        let spheres: [Pickable] = [Pickable(id: 5, shape: .sphere(center: .zero, radius: 1)),
                                   Pickable(id: 3, shape: .sphere(center: .zero, radius: 1))]
        #expect(try ScenePicker.pick(ray: down, among: spheres)?.id == 3)
        // 2. Two equal boxes.
        let boxes: [Pickable] = [Pickable(id: 9, shape: .box(min: -unit, max: unit)),
                                 Pickable(id: 2, shape: .box(min: -unit, max: unit))]
        #expect(try ScenePicker.pick(ray: down, among: boxes)?.id == 2)
        // 3 and 4. A sphere and a box touching the same point (distance 4), in both id orders.
        let axis: Ray3 = try makeRay(Vec3(0, 0, 5), Vec3(0, 0, -1))
        let mixedA: [Pickable] = [Pickable(id: 6, shape: .sphere(center: .zero, radius: 1)),
                                  Pickable(id: 4, shape: .box(min: -unit, max: unit))]
        #expect(try ScenePicker.pick(ray: axis, among: mixedA)?.id == 4)
        let mixedB: [Pickable] = [Pickable(id: 4, shape: .box(min: -unit, max: unit)),
                                  Pickable(id: 1, shape: .sphere(center: .zero, radius: 1))]
        #expect(try ScenePicker.pick(ray: axis, among: mixedB)?.id == 1)
        // 5. Distances 1e-12 apart count as equal: the lower id wins although it is a hair farther.
        let near: [Pickable] = [Pickable(id: 8, shape: .sphere(center: .zero, radius: 1 + 1e-12)),
                                Pickable(id: 2, shape: .sphere(center: .zero, radius: 1))]
        #expect(try ScenePicker.pick(ray: axis, among: near)?.id == 2)
        // 6. Two equal models in one instance list: instance 0.
        let same: [Mat4] = [Mat4.identity, Mat4.identity]
        let twin: PickResult? = try ScenePicker.pick(ray: down, among: [Pickable(id: 0, shape:
            .instances(Mesh.cube(), models: same))])
        #expect(twin?.instance == 0)
        // 7. Instances 1 and 3 equal, 0 and 2 elsewhere: instance 1.
        let away: Mat4 = Mat4.translation(Vec3(10, 0, 0))
        let mixed: [Mat4] = [away, Mat4.identity, Mat4.translation(Vec3(-10, 0, 0)), Mat4.identity]
        let second: PickResult? = try ScenePicker.pick(ray: down, among: [Pickable(id: 0, shape:
            .instances(Mesh.cube(), models: mixed))])
        #expect(second?.instance == 1)
        // 8. Two equal instance lists: the lower id, instance 0.
        let lists: [Pickable] = [Pickable(id: 9, shape: .instances(Mesh.cube(), models: same)),
                                 Pickable(id: 5, shape: .instances(Mesh.cube(), models: same))]
        let list: PickResult? = try ScenePicker.pick(ray: down, among: lists)
        #expect(list?.id == 5)
        #expect(list?.instance == 0)
        // 9. A mesh cube and the exact unit cube sharing their top face.
        let source: Mesh = Mesh.cube()
        var shifted: [Vec3] = []
        for p in source.positions { shifted.append(p + Vec3(0.5, 0.5, 0.5)) }
        let meshCube: Mesh = Mesh(positions: shifted, normals: source.normals, uvs: source.uvs, indices: source.indices)
        let solids: [Pickable] = [Pickable(id: 7, shape: .polytope(try unitCube())),
                                  Pickable(id: 3, shape: .mesh(meshCube))]
        let topRay: Ray3 = try makeRay(Vec3(0.3, 0.4, 5), Vec3(0, 0, -1))
        let top: PickResult? = try ScenePicker.pick(ray: topRay, among: solids)
        #expect(top?.id == 3)
        #expect(close(top?.distance ?? -1, 4))
        // 10. Two equal capsules.
        let capsules: [Pickable] = [
            Pickable(id: 12, shape: .capsule(a: Vec3(-1, 0, 0), b: Vec3(1, 0, 0), radius: 0.5)),
            Pickable(id: 11, shape: .capsule(a: Vec3(-1, 0, 0), b: Vec3(1, 0, 0), radius: 0.5)),
        ]
        #expect(try ScenePicker.pick(ray: down, among: capsules)?.id == 11)
    }

    // MARK: - Start inside

    @Test func insideStartHitsAtDistanceZeroWithTheReversedDirection() throws {
        let ray: Ray3 = try makeRay(Vec3(0.5, 0.5, 0.5), Vec3(0.2, -0.3, 1))
        var loop: [Vec3] = []
        for k in 0..<8 { loop.append(Vec3(0.5 + 0.4 * Double(k), 0.5, 0.5)) }
        let shapes: [PickShape] = [
            .sphere(center: Vec3(0.4, 0.5, 0.6), radius: 0.5),
            .box(min: Vec3(0, 0, 0), max: Vec3(1, 1, 1)),
            .capsule(a: Vec3(0, 0.5, 0.5), b: Vec3(1, 0.6, 0.5), radius: 0.2),
            .tube(try samples(loop), radius: 0.1),
            .polytope(try unitCube()),
        ]
        for k in 0..<shapes.count {
            let got: PickResult = try #require(try ScenePicker.pick(ray: ray, among: [Pickable(id: k,
                                                                                                shape: shapes[k])]))
            #expect(got.distance == 0)
            #expect(got.point == ray.origin)
            #expect(got.normal == -ray.direction)
            #expect(got.id == k)
        }
    }

    // MARK: - Screen fallback

    @Test func fallbackPicksAThinCapsuleWhenNothingIsHit() throws {
        let thin: Pickable = Pickable(id: 5, shape: .capsule(a: Vec3(-1, 0.3, 0), b: Vec3(1, 0.3, 0), radius: 0.02))
        let touch: Vec2 = try screenPoint(Vec3(0.2, 0.36, 0))
        let ray: Ray3 = try touchRay(touch)
        #expect(try ScenePicker.pick(ray: ray, among: [thin]) == nil)
        let got: PickResult = try #require(try ScenePicker.pick(touch: touch, viewport: Self.viewport,
                                                                viewProjection: viewProjection(), among: [thin]))
        #expect(got.kind == .screenFallback)
        #expect(got.id == 5)
        #expect(got.instance == nil)
        #expect((got.point - Vec3(0.2, 0.3, 0)).length <= 1e-9)
        #expect(close(got.distance, (got.point - ray.origin).length))
        #expect(got.normal == -ray.direction)
        // 44 points away is outside the default radius but inside a radius of 60.
        let far: Vec2 = try screenPoint(Vec3(0.2, 1.3, 0))
        #expect(try ScenePicker.pick(touch: far, viewport: Self.viewport, viewProjection: viewProjection(),
                                     among: [thin]) == nil)
        let wide: PickResult? = try ScenePicker.pick(touch: far, viewport: Self.viewport,
                                                     viewProjection: viewProjection(), among: [thin], touchRadius: 60)
        #expect(wide?.id == 5)
        #expect(wide?.kind == .screenFallback)
    }

    @Test func fallbackIsNotUsedWhenAGeometricHitExists() throws {
        let half: Vec3 = Vec3(0.5, 0.5, 0.5)
        let scene: [Pickable] = [
            Pickable(id: 0, shape: .capsule(a: Vec3(-1, 0.2, 2), b: Vec3(1, 0.2, 2), radius: 0.01)),
            Pickable(id: 1, shape: .box(min: -half, max: half)),
        ]
        let touch: Vec2 = try screenPoint(Vec3(0, 0, 0))
        #expect((try screenPoint(Vec3(0, 0.2, 2)) - touch).length < 22)
        let got: PickResult = try #require(try ScenePicker.pick(touch: touch, viewport: Self.viewport,
                                                                viewProjection: viewProjection(), among: scene))
        #expect(got.id == 1)
        #expect(got.kind == .geometric)
    }

    @Test func fallbackNearestCentreLineWinsThenLowerId() throws {
        let scene: [Pickable] = [
            Pickable(id: 2, shape: .capsule(a: Vec3(-1, 0.42, 0), b: Vec3(1, 0.42, 0), radius: 0.01)),
            Pickable(id: 9, shape: .capsule(a: Vec3(-1, 0.3, 0), b: Vec3(1, 0.3, 0), radius: 0.01)),
        ]
        let touch: Vec2 = try screenPoint(Vec3(0, 0.34, 0))
        #expect(try ScenePicker.pick(ray: try touchRay(touch), among: scene) == nil)
        let got: PickResult? = try ScenePicker.pick(touch: touch, viewport: Self.viewport,
                                                    viewProjection: viewProjection(), among: scene)
        #expect(got?.id == 9)
        // Equal centre lines: the lower id.
        let twins: [Pickable] = [
            Pickable(id: 6, shape: .capsule(a: Vec3(-1, 0.3, 0), b: Vec3(1, 0.3, 0), radius: 0.01)),
            Pickable(id: 3, shape: .capsule(a: Vec3(-1, 0.3, 0), b: Vec3(1, 0.3, 0), radius: 0.01)),
        ]
        let twin: PickResult? = try ScenePicker.pick(touch: touch, viewport: Self.viewport,
                                                     viewProjection: viewProjection(), among: twins)
        #expect(twin?.id == 3)
        // Tubes and ribbons take part through their sample centre lines.
        let line: CurveSamples = try samples([Vec3(-1, -0.5, 0), Vec3(0, -0.5, 0), Vec3(1, -0.5, 0)])
        let lower: Vec2 = try screenPoint(Vec3(0.4, -0.56, 0))
        let tube: PickResult? = try ScenePicker.pick(touch: lower, viewport: Self.viewport,
                                                     viewProjection: viewProjection(),
                                                     among: [Pickable(id: 7, shape: .tube(line, radius: 0.01))])
        #expect(tube?.id == 7)
        #expect(tube?.kind == .screenFallback)
        let ribbon: PickResult? = try ScenePicker.pick(touch: lower, viewport: Self.viewport,
                                                       viewProjection: viewProjection(),
                                                       among: [Pickable(id: 8, shape: .ribbon(line, width: 0.02))])
        #expect(ribbon?.id == 8)
        #expect(ribbon?.kind == .screenFallback)
    }

    @Test func fallbackPointIsPerspectiveCorrect() throws {
        let a: Vec3 = Vec3(-1, 0.3, -2), b: Vec3 = Vec3(1, 0.3, 2)
        let slanted: Pickable = Pickable(id: 1, shape: .capsule(a: a, b: b, radius: 0.01))
        let touch: Vec2 = try screenPoint(Vec3(0.3, 0.38, 0.6))
        #expect(try ScenePicker.pick(ray: try touchRay(touch), among: [slanted]) == nil)
        let got: PickResult = try #require(try ScenePicker.pick(touch: touch, viewport: Self.viewport,
                                                                viewProjection: viewProjection(), among: [slanted]))
        let pa: Vec2 = try screenPoint(a), pb: Vec2 = try screenPoint(b)
        let span: Vec2 = pb - pa
        let u: Double = min(1, max(0, (touch - pa).dot(span) / span.dot(span)))
        let nearest: Vec2 = pa + span * u
        #expect((try screenPoint(got.point) - nearest).length <= 1e-6)
        #expect(ScenePicker.segmentDistanceSquared(got.point, a, b) <= 1e-18)
    }

    @Test func fallbackSkipsACentreLineBehindTheCamera() throws {
        // The segment ends at z = 12, behind the eye at z = 8: it is skipped.
        let behind: Pickable = Pickable(id: 3, shape: .capsule(a: Vec3(-1, 0.3, 0), b: Vec3(1, 0.3, 12),
                                                               radius: 1e-4))
        let touch: Vec2 = try screenPoint(Vec3(-0.5, 0.3, 3)) + Vec2(0, -4)
        #expect(try ScenePicker.pick(ray: try touchRay(touch), among: [behind]) == nil)
        #expect(try ScenePicker.pick(touch: touch, viewport: Self.viewport, viewProjection: viewProjection(),
                                     among: [behind]) == nil)
        // The same line ending in front of the camera is picked by the same touch.
        let front: Pickable = Pickable(id: 3, shape: .capsule(a: Vec3(-1, 0.3, 0), b: Vec3(0, 0.3, 6),
                                                              radius: 1e-4))
        #expect(try ScenePicker.pick(ray: try touchRay(touch), among: [front]) == nil)
        let got: PickResult? = try ScenePicker.pick(touch: touch, viewport: Self.viewport,
                                                    viewProjection: viewProjection(), among: [front])
        #expect(got?.id == 3)
        #expect(got?.kind == .screenFallback)
    }

    // MARK: - Missed taps

    @Test func emptyListsAndMissesGiveNil() throws {
        let ray: Ray3 = try makeRay(Vec3(0, 0, 5), Vec3(0, 0, -1))
        #expect(try ScenePicker.pick(ray: ray, among: []) == nil)
        let center: Vec2 = Vec2(128, 128)
        #expect(try ScenePicker.pick(touch: center, viewport: Self.viewport, viewProjection: viewProjection(),
                                     among: []) == nil)
        let aside: [Pickable] = [Pickable(id: 0, shape: .sphere(center: Vec3(3, 0, 0), radius: 0.5))]
        #expect(try ScenePicker.pick(ray: ray, among: aside) == nil)
        #expect(try ScenePicker.pick(touch: center, viewport: Self.viewport, viewProjection: viewProjection(),
                                     among: aside) == nil)
        // A touch outside the viewport picks nothing.
        let solid: [Pickable] = [Pickable(id: 0, shape: .sphere(center: .zero, radius: 1))]
        #expect(try ScenePicker.pick(touch: Vec2(-5, 10), viewport: Self.viewport, viewProjection: viewProjection(),
                                     among: solid) == nil)
    }

    // MARK: - Refusals

    @Test func refusals() throws {
        let ray: Ray3 = try makeRay(Vec3(0, 0, 5), Vec3(0, 0, -1))
        let vp: Mat4 = viewProjection()
        let center: Vec2 = Vec2(128, 128)
        // 4,097 pickables.
        var many: [Pickable] = []
        for k in 0..<4_097 { many.append(Pickable(id: k, shape: .sphere(center: Vec3(Double(k), 0, 0), radius: 0.1))) }
        #expect(throws: ScenePickError.tooManyPickables(count: 4_097, limit: 4_096)) {
            try ScenePicker.pick(ray: ray, among: many)
        }
        // Instances count one each: 4,096 instances plus one sphere.
        var grid: [Mat4] = []
        for k in 0..<4_096 { grid.append(Mat4.translation(Vec3(Double(k % 64), Double(k / 64), -20))) }
        let crowded: [Pickable] = [Pickable(id: 0, shape: .instances(Mesh.cube(), models: grid)),
                                   Pickable(id: 1, shape: .sphere(center: .zero, radius: 1))]
        #expect(throws: ScenePickError.tooManyPickables(count: 4_097, limit: 4_096)) {
            try ScenePicker.pick(ray: ray, among: crowded)
        }
        // A duplicate id.
        let twice: [Pickable] = [Pickable(id: 3, shape: .sphere(center: .zero, radius: 1)),
                                 Pickable(id: 5, shape: .sphere(center: .zero, radius: 1)),
                                 Pickable(id: 3, shape: .sphere(center: .zero, radius: 1))]
        #expect(throws: ScenePickError.duplicateId(3)) { try ScenePicker.pick(ray: ray, among: twice) }
        // Radius 0.
        let flat: [Pickable] = [Pickable(id: 4, shape: .sphere(center: .zero, radius: 0))]
        #expect(throws: ScenePickError.invalidShape(id: 4, reason: ScenePicker.reasonRadius)) {
            try ScenePicker.pick(ray: ray, among: flat)
        }
        // Width NaN.
        let line: CurveSamples = try samples([Vec3(-1, 0, 0), Vec3(1, 0, 0)])
        let nan: [Pickable] = [Pickable(id: 6, shape: .ribbon(line, width: .nan))]
        #expect(throws: ScenePickError.invalidShape(id: 6, reason: ScenePicker.reasonWidth)) {
            try ScenePicker.pick(ray: ray, among: nan)
        }
        // One sample: CurveSamples itself refuses to hold fewer than 2 samples, so no such shape can reach the picker.
        #expect(throws: MeshError.self) { try CurveSamples(positions: [Vec3(0, 0, 0)], closed: false) }
        // A mesh index out of range.
        let broken: Mesh = Mesh(positions: [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(0, 1, 0)],
                                normals: [Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1)],
                                uvs: [Vec2(0, 0), Vec2(1, 0), Vec2(0, 1)], indices: [0, 1, 5])
        #expect(throws: ScenePickError.invalidShape(id: 7, reason: ScenePicker.reasonIndexRange)) {
            try ScenePicker.pick(ray: ray, among: [Pickable(id: 7, shape: .mesh(broken))])
        }
        // 16,385 instances.
        let crowd: [Mat4] = [Mat4](repeating: Mat4.identity, count: 16_385)
        #expect(throws: ScenePickError.invalidShape(id: 8, reason: ScenePicker.reasonInstances)) {
            try ScenePicker.pick(ray: ray, among: [Pickable(id: 8, shape: .instances(Mesh.cube(), models: crowd))])
        }
        // A singular model.
        let singular: [Mat4] = [Mat4.identity, Mat4.scale(Vec3(0, 1, 1))]
        #expect(throws: ScenePickError.singularModel(id: 9, instance: 1)) {
            try ScenePicker.pick(ray: ray, among: [Pickable(id: 9, shape: .instances(Mesh.cube(), models: singular))])
        }
        // Touch radius 21.
        let solid: [Pickable] = [Pickable(id: 0, shape: .sphere(center: .zero, radius: 1))]
        #expect(throws: ScenePickError.touchRadius(21)) {
            try ScenePicker.pick(touch: center, viewport: Self.viewport, viewProjection: vp, among: solid,
                                 touchRadius: 21)
        }
        // Viewport 0, and a view-projection that cannot be inverted.
        #expect(throws: ScenePickError.viewport) {
            try ScenePicker.pick(touch: center, viewport: Vec2(0, 256), viewProjection: vp, among: solid)
        }
        let zero: Mat4 = Mat4(Vec4.zero, Vec4.zero, Vec4.zero, Vec4.zero)
        #expect(throws: ScenePickError.viewport) {
            try ScenePicker.pick(touch: center, viewport: Self.viewport, viewProjection: zero, among: solid)
        }
        // An empty polytope and an empty mesh.
        let emptied: ExactPolytope = try unitCube().clipped(by: try plane(1, 0, 0, -1))
        #expect(throws: ScenePickError.invalidShape(id: 10, reason: ScenePicker.reasonEmptyPolytope)) {
            try ScenePicker.pick(ray: ray, among: [Pickable(id: 10, shape: .polytope(emptied))])
        }
        let nothing: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        #expect(throws: ScenePickError.invalidShape(id: 11, reason: ScenePicker.reasonEmptyMesh)) {
            try ScenePicker.pick(ray: ray, among: [Pickable(id: 11, shape: .mesh(nothing))])
        }
        // Validation runs in input order before any test: the first invalid pickable is reported.
        let order: [Pickable] = [Pickable(id: 0, shape: .sphere(center: .zero, radius: 1)),
                                 Pickable(id: 1, shape: .capsule(a: .zero, b: Vec3(1, 0, 0), radius: -1)),
                                 Pickable(id: 2, shape: .sphere(center: .zero, radius: 0))]
        #expect(throws: ScenePickError.invalidShape(id: 1, reason: ScenePicker.reasonRadius)) {
            try ScenePicker.pick(ray: ray, among: order)
        }
    }
}
