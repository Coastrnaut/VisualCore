// ScenePickerTouchPickTests — feature R03-G06-06 T-R03G0606-005 (agent B; research D8 lift L6; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The shared touch-down pick
// `ScenePicker.touchPick` (and `touchHit`) from a fixed camera (target the origin, distance 8, yaw 0, pitch 0, 40°
// field of view, 256 × 256 points): the touch radius is raised to 22 (and a non-finite one is 22); a pick the picker
// refuses is nil; the mesh fallback runs only with a predicate, only inside the viewport and only over the eligible
// ids; a surface hit is never replaced by the fallback. Equal, id and point bit for bit, to the Prism Symphony,
// Harmonic Archipelago, Ripple Clockwork / Harmonic Helix and Color Alchemy Spires bodies rebuilt inline (the
// games' packages cannot be imported here) on a grid of touches, radii and a fixture of meshes. Fixed inputs, plain
// loops and explicit types (CI type-check rule); no randomness, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct ScenePickerTouchPickTests {
    static let viewport: Vec2 = Vec2(256, 256)
    static let camera: OrbitCamera = OrbitCamera(target: Vec3(0, 0, 0), distance: 8, yaw: 0, pitch: 0,
                                                 fovY: 40 * Double.pi / 180, near: 0.5, far: 60)

    private static func screen(_ world: Vec3) throws -> Vec2 {
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        let projected = try #require(ScreenProjection.project(world, viewProjection: viewProjection,
                                                              viewport: viewport))
        return projected.point
    }

    /// A square of half-size `half` in the plane z = `z`, centred at (`x`, `y`), as two triangles facing +z.
    private static func square(x: Double, y: Double, z: Double = 0, half: Double = 0.5) -> Mesh {
        let positions: [Vec3] = [Vec3(x - half, y - half, z), Vec3(x + half, y - half, z),
                                 Vec3(x + half, y + half, z), Vec3(x - half, y + half, z)]
        let normals: [Vec3] = [Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1)]
        let uvs: [Vec2] = [Vec2(0, 0), Vec2(1, 0), Vec2(1, 1), Vec2(0, 1)]
        return Mesh(positions: positions, normals: normals, uvs: uvs, indices: [0, 1, 2, 0, 2, 3])
    }

    /// The predicate that admits every id.
    private static func all(_ id: Int) -> Bool { true }

    private static func pick(_ touch: Vec2, _ pickables: [Pickable], radius: Double = 22,
                             eligible: ((Int) -> Bool)?) -> (id: Int, point: Vec3)? {
        ScenePicker.touchPick(touch: touch, viewport: viewport, camera: camera, among: pickables,
                              touchRadius: radius, fallbackEligible: eligible)
    }

    // MARK: Behaviour

    @Test func aSurfaceHitIsTheResultWithoutAnyFallback() throws {
        let world: Vec3 = Vec3(0.2, -0.1, 0)
        let pickables: [Pickable] = [Pickable(id: 7, shape: .mesh(Self.square(x: 0, y: 0)))]
        let touch: Vec2 = try Self.screen(world)
        let plain = try #require(Self.pick(touch, pickables, eligible: nil))
        #expect(plain.id == 7)
        #expect((plain.point - world).length <= 1e-9, "point \(plain.point)")
        let detailed = try #require(ScenePicker.touchHit(touch: touch, viewport: Self.viewport, camera: Self.camera,
                                                         among: pickables, touchRadius: 22,
                                                         fallbackEligible: Self.all))
        #expect(detailed.id == 7)
        #expect(detailed.point == plain.point)
        #expect(!detailed.meshFallback)
    }

    @Test func theRadiusIsRaisedToTwentyTwo() throws {
        let pickables: [Pickable] = [Pickable(id: 3, shape: .mesh(Self.square(x: 0, y: 0)))]
        let edge: Vec2 = try Self.screen(Vec3(0.5, 0, 0))
        let near: Vec2 = Vec2(edge.x + 20, edge.y)
        let far: Vec2 = Vec2(edge.x + 30, edge.y)
        let small: [Double] = [0, 5, 21.9, -3, Double.nan, Double.infinity, -Double.infinity]
        for radius in small {
            #expect(Self.pick(near, pickables, radius: radius, eligible: Self.all)?.id == 3, "radius \(radius)")
            #expect(Self.pick(far, pickables, radius: radius, eligible: Self.all) == nil, "radius \(radius)")
        }
        #expect(Self.pick(far, pickables, radius: 31, eligible: Self.all)?.id == 3, "a larger radius is kept")
        let hit = try #require(ScenePicker.touchHit(touch: near, viewport: Self.viewport, camera: Self.camera,
                                                    among: pickables, touchRadius: 5, fallbackEligible: Self.all))
        #expect(hit.meshFallback)
        #expect(abs(hit.point.x - 0.5) <= 1e-9 && abs(hit.point.y) <= 1e-6, "point \(hit.point)")
    }

    @Test func aRefusedPickIsAMiss() throws {
        let mesh: Mesh = Self.square(x: 0, y: 0)
        let touch: Vec2 = try Self.screen(Vec3(0, 0, 0))
        let duplicate: [Pickable] = [Pickable(id: 2, shape: .mesh(mesh)), Pickable(id: 2, shape: .mesh(mesh))]
        let negative: [Pickable] = [Pickable(id: -1, shape: .mesh(mesh))]
        let broken: [Pickable] = [Pickable(id: 4, shape: .sphere(center: Vec3(0, 0, 0), radius: -1)),
                                  Pickable(id: 5, shape: .mesh(mesh))]
        let refused: [[Pickable]] = [duplicate, negative, broken]
        for pickables in refused {
            #expect(Self.pick(touch, pickables, eligible: nil) == nil)
            #expect(Self.pick(touch, pickables, eligible: Self.all) == nil, "a refusal never reaches the fallback")
        }
    }

    @Test func nonFiniteTouchOrInvalidViewportIsAMiss() throws {
        let pickables: [Pickable] = [Pickable(id: 1, shape: .mesh(Self.square(x: 0, y: 0)))]
        let touches: [Vec2] = [Vec2(Double.nan, 128), Vec2(128, Double.infinity)]
        for touch in touches {
            #expect(Self.pick(touch, pickables, eligible: Self.all) == nil)
        }
        let viewports: [Vec2] = [Vec2(0, 256), Vec2(256, -1), Vec2(Double.nan, 256), Vec2(256, Double.infinity)]
        for viewport in viewports {
            let found = ScenePicker.touchPick(touch: Vec2(128, 128), viewport: viewport, camera: Self.camera,
                                              among: pickables, touchRadius: 22, fallbackEligible: Self.all)
            #expect(found == nil, "viewport \(viewport)")
        }
    }

    @Test func noPredicateMeansNoFallback() throws {
        let pickables: [Pickable] = [Pickable(id: 6, shape: .mesh(Self.square(x: 0, y: 0)))]
        let edge: Vec2 = try Self.screen(Vec3(0.5, 0, 0))
        let touch: Vec2 = Vec2(edge.x + 10, edge.y)
        #expect(Self.pick(touch, pickables, eligible: nil) == nil)
        #expect(Self.pick(touch, pickables, eligible: Self.all)?.id == 6)
    }

    @Test func theFallbackRunsOnlyInsideTheViewport() throws {
        let pickables: [Pickable] = [Pickable(id: 8, shape: .mesh(Self.square(x: 2.3, y: 0)))]
        let edge: Vec2 = try Self.screen(Vec3(2.8, 0, 0))
        try #require(edge.x < Self.viewport.x - 3 && edge.x + 10 > Self.viewport.x, "edge at \(edge.x)")
        #expect(Self.pick(Vec2(edge.x + 10, edge.y), pickables, eligible: Self.all) == nil, "outside: no fallback")
        #expect(Self.pick(Vec2(edge.x + 3, edge.y), pickables, eligible: Self.all)?.id == 8, "inside: fallback")
        #expect(Self.pick(Vec2(Self.viewport.x, edge.y), pickables, eligible: Self.all)?.id == 8, "the edge counts")
    }

    @Test func theFallbackRunsOnlyOverEligibleIDs() throws {
        let left: Mesh = Self.square(x: -1, y: 0)
        let right: Mesh = Self.square(x: 1, y: 0)
        let pickables: [Pickable] = [Pickable(id: 9, shape: .mesh(right)), Pickable(id: 4, shape: .mesh(left))]
        let a: Vec2 = try Self.screen(Vec3(-0.5, 0, 0))
        let b: Vec2 = try Self.screen(Vec3(0.5, 0, 0))
        let nearLeft: Vec2 = Vec2((a.x + b.x) / 2 - 3, a.y)
        #expect(Self.pick(nearLeft, pickables, radius: 200, eligible: Self.all)?.id == 4)
        let notFour: (Int) -> Bool = { (id: Int) -> Bool in id != 4 }
        #expect(Self.pick(nearLeft, pickables, radius: 200, eligible: notFour)?.id == 9)
        let none: (Int) -> Bool = { (_: Int) -> Bool in false }
        #expect(Self.pick(nearLeft, pickables, radius: 200, eligible: none) == nil)
    }

    // MARK: Equality with the game bodies

    /// Prism Symphony's `target` body (and Color Alchemy Spires' `pick`, which differs only in its predicate and in
    /// returning before the bounds check), rebuilt without the games' classification.
    private static func prismBody(_ touch: Vec2, _ viewport: Vec2, _ pickables: [Pickable], _ touchRadius: Double,
                                  _ eligible: (Int) -> Bool) -> (id: Int, point: Vec3)? {
        guard touch.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return nil }
        let radius: Double = touchRadius.isFinite ? max(touchRadius, ScenePicker.minimumTouchRadius)
                                                  : ScenePicker.minimumTouchRadius
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        let result: PickResult?
        do throws(ScenePickError) {
            result = try ScenePicker.pick(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                          among: pickables, touchRadius: radius)
        } catch {
            return nil
        }
        if let found = result { return (found.id, found.point) }
        guard touch.x >= 0, touch.x <= viewport.x, touch.y >= 0, touch.y <= viewport.y,
              let near = ScenePicker.nearestProjectedMesh(touch: touch, viewport: viewport,
                                                          viewProjection: viewProjection, among: pickables,
                                                          radius: radius, eligible: eligible) else { return nil }
        return (near.id, near.point)
    }

    /// Harmonic Archipelago's `target` body: as Prism's, with whether the fallback supplied the hit.
    private static func archipelagoBody(_ touch: Vec2, _ viewport: Vec2, _ pickables: [Pickable],
                                        _ touchRadius: Double) -> (id: Int, point: Vec3, fallback: Bool)? {
        guard touch.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return nil }
        let radius: Double = touchRadius.isFinite ? max(touchRadius, ScenePicker.minimumTouchRadius)
                                                  : ScenePicker.minimumTouchRadius
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        let result: PickResult?
        do throws(ScenePickError) {
            result = try ScenePicker.pick(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                          among: pickables, touchRadius: radius)
        } catch {
            return nil
        }
        if let found = result { return (found.id, found.point, false) }
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in id >= 0 && id < 200 }
        guard touch.x >= 0, touch.x <= viewport.x, touch.y >= 0, touch.y <= viewport.y,
              let near = ScenePicker.nearestProjectedMesh(touch: touch, viewport: viewport,
                                                          viewProjection: viewProjection, among: pickables,
                                                          radius: radius, eligible: eligible) else { return nil }
        return (near.id, near.point, true)
    }

    /// Ripple Clockwork's and Harmonic Helix's `target` body: no mesh fallback.
    private static func rippleBody(_ touch: Vec2, _ viewport: Vec2, _ pickables: [Pickable],
                                   _ touchRadius: Double) -> (id: Int, point: Vec3)? {
        guard touch.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return nil }
        let radius: Double = touchRadius.isFinite ? max(touchRadius, ScenePicker.minimumTouchRadius)
                                                  : ScenePicker.minimumTouchRadius
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        let result: PickResult?
        do throws(ScenePickError) {
            result = try ScenePicker.pick(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                          among: pickables, touchRadius: radius)
        } catch {
            return nil
        }
        guard let hit = result else { return nil }
        return (hit.id, hit.point)
    }

    /// Meshes around the centre (ids 0, 5, 150 eligible below 200; 250 not), a sphere (300) and a capsule (301).
    private static func fixture() -> [Pickable] {
        [Pickable(id: 0, shape: .mesh(square(x: -1.2, y: 0.6))),
         Pickable(id: 5, shape: .mesh(square(x: 1.1, y: -0.4, z: 0.3, half: 0.35))),
         Pickable(id: 150, shape: .mesh(square(x: 2.3, y: 1.4, half: 0.4))),
         Pickable(id: 250, shape: .mesh(square(x: 0, y: -1.8, half: 0.45))),
         Pickable(id: 300, shape: .sphere(center: Vec3(-0.2, -0.3, 0.5), radius: 0.3)),
         Pickable(id: 301, shape: .capsule(a: Vec3(-2.5, -1.5, 0), b: Vec3(-1.5, -2.5, 0), radius: 0.05))]
    }

    private static func touches() -> [Vec2] {
        var result: [Vec2] = []
        var y: Double = -24
        while y <= 280 {
            var x: Double = -24
            while x <= 280 {
                result.append(Vec2(x, y))
                x += 19
            }
            y += 19
        }
        result.append(Vec2(256, 128))
        result.append(Vec2(0, 0))
        return result
    }

    private static func same(_ a: (id: Int, point: Vec3)?, _ b: (id: Int, point: Vec3)?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return a.id == b.id && a.point == b.point
    }

    @Test func equalsTheGameBodiesOnAFixture() {
        let pickables: [Pickable] = Self.fixture()
        let radii: [Double] = [0, 10, 22, 30, 60, Double.nan, Double.infinity]
        let prismEligible: (Int) -> Bool = { (id: Int) -> Bool in id >= 0 && id < 200 }
        let spiresEligible: (Int) -> Bool = { (id: Int) -> Bool in id == 5 || (id >= 100 && id <= 200) }
        var compared: Int = 0
        var fallbacks: Int = 0
        for radius in radii {
            for touch in Self.touches() {
                let prism = Self.pick(touch, pickables, radius: radius, eligible: prismEligible)
                #expect(Self.same(prism, Self.prismBody(touch, Self.viewport, pickables, radius, prismEligible)),
                        "prism \(touch) r \(radius)")
                let spires = Self.pick(touch, pickables, radius: radius, eligible: spiresEligible)
                #expect(Self.same(spires, Self.prismBody(touch, Self.viewport, pickables, radius, spiresEligible)),
                        "spires \(touch) r \(radius)")
                let ripple = Self.pick(touch, pickables, radius: radius, eligible: nil)
                #expect(Self.same(ripple, Self.rippleBody(touch, Self.viewport, pickables, radius)),
                        "ripple \(touch) r \(radius)")
                let detailed = ScenePicker.touchHit(touch: touch, viewport: Self.viewport, camera: Self.camera,
                                                    among: pickables, touchRadius: radius,
                                                    fallbackEligible: prismEligible)
                let archipelago = Self.archipelagoBody(touch, Self.viewport, pickables, radius)
                let sameID: Bool = detailed?.id == archipelago?.id
                let samePoint: Bool = detailed?.point == archipelago?.point
                let sameKind: Bool = detailed?.meshFallback == archipelago?.fallback
                #expect(sameID, "archipelago id \(touch) r \(radius)")
                #expect(samePoint, "archipelago point \(touch) r \(radius)")
                #expect(sameKind, "archipelago fallback \(touch) r \(radius)")
                if archipelago?.fallback == true { fallbacks += 1 }
                compared += 1
            }
        }
        #expect(compared == radii.count * Self.touches().count)
        #expect(fallbacks > 0, "the fixture exercises the mesh fallback")
    }
}
