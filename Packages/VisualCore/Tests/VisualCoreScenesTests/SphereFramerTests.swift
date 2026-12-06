// SphereFramerTests — feature R03-G06-06 T-R03G0606-036 (agent P1) (converge round 1; research D8). The shared
// sphere-framing state: the first orbit equals the authored orbit of `SphereFraming.orbitLimits(centre:radius:aspect:)`
// and the framed aspect `SphereFraming.adaptedAspect`'s value; the drawing camera is `SphereFraming.camera`; a
// re-frame to a new adapted aspect returns `SphereFraming.reframed` and records the aspect, a second one with the same
// adapted aspect returns nil; a re-frame request with a pointer down, a non-finite viewport or one with no height
// changes nothing. Fixed inputs, plain loops and explicit types (CI type-check rule); no randomness, no wall-clock
// asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct SphereFramerTests {
    private static let centre: Vec3 = Vec3(0.25, -1.5, 3)
    private static let radius: Double = 2.75
    private static let portrait: Vec2 = Vec2(390, 844)
    private static let landscape: Vec2 = Vec2(844, 390)

    @Test func theFirstOrbitIsTheAuthoredOrbitOfTheAspect() {
        let aspects: [Double] = [1, 0.1, 0.25, 390.0 / 844.0, 0.75, 844.0 / 390.0, Double.nan, 0, -1]
        for aspect in aspects {
            let framer: SphereFramer = SphereFramer(centre: Self.centre, radius: Self.radius, aspect: aspect)
            let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: Self.radius,
                                                                aspect: aspect)
            #expect(framer.initialOrbit == BoundedOrbit(limits: limits), "aspect \(aspect): the first orbit")
            #expect(framer.framedAspect == SphereFraming.adaptedAspect(aspect), "aspect \(aspect): the framed aspect")
            #expect(framer.centre == Self.centre && framer.radius == Self.radius)
        }
        let standard: SphereFramer = SphereFramer(centre: Self.centre, radius: Self.radius)
        #expect(standard.framedAspect == nil, "the default aspect 1 frames the authored camera")
    }

    @Test func theCameraIsTheSharedSphereCamera() {
        let framer: SphereFramer = SphereFramer(centre: Self.centre, radius: Self.radius, aspect: 0.5)
        var orbit: BoundedOrbit = framer.initialOrbit
        orbit.orbit(dYaw: 0.3, dPitch: -0.2)
        #expect(framer.camera(orbit: orbit) == SphereFraming.camera(orbit: orbit, radius: Self.radius))
    }

    @Test func aNewAspectReframesOnceAndRecordsTheAspect() throws {
        var framer: SphereFramer = SphereFramer(centre: Self.centre, radius: Self.radius)
        var orbit: BoundedOrbit = framer.initialOrbit
        orbit.orbit(dYaw: 0.4, dPitch: -0.2)
        orbit.setDistance(3 * Self.radius)
        let aspect: Double = Self.portrait.x / Self.portrait.y
        let wanted: BoundedOrbit = SphereFraming.reframed(orbit, centre: Self.centre, radius: Self.radius,
                                                          aspect: aspect)
        let first: BoundedOrbit? = framer.reframe(orbit, viewport: Self.portrait, pointersDown: false)
        let result: BoundedOrbit = try #require(first)
        #expect(result == wanted, "the shared reframed orbit")
        #expect(framer.framedAspect == SphereFraming.adaptedAspect(aspect))
        let again: BoundedOrbit? = framer.reframe(result, viewport: Self.portrait, pointersDown: false)
        #expect(again == nil, "the same aspect again")
        let back: BoundedOrbit? = framer.reframe(result, viewport: Self.landscape, pointersDown: false)
        #expect(back == SphereFraming.reframed(result, centre: Self.centre, radius: Self.radius,
                                               aspect: Self.landscape.x / Self.landscape.y))
        #expect(framer.framedAspect == nil, "landscape frames the authored camera")
    }

    @Test func landscapeAspectsAreANoOp() {
        var framer: SphereFramer = SphereFramer(centre: Self.centre, radius: Self.radius)
        let viewports: [Vec2] = [Vec2(400, 400), Self.landscape, Vec2(1024, 768)]
        for viewport in viewports {
            let reframed: BoundedOrbit? = framer.reframe(framer.initialOrbit, viewport: viewport, pointersDown: false)
            #expect(reframed == nil,
                    "\(viewport): an aspect of 1 or wider framed as before")
        }
        #expect(framer.framedAspect == nil)
    }

    @Test func aReframeRequestWithAPointerDownChangesNothing() {
        var framer: SphereFramer = SphereFramer(centre: Self.centre, radius: Self.radius)
        let before: SphereFramer = framer
        let viewports: [Vec2] = [Self.portrait, Vec2(100, 400), Self.landscape]
        for viewport in viewports {
            let reframed: BoundedOrbit? = framer.reframe(framer.initialOrbit, viewport: viewport, pointersDown: true)
            #expect(reframed == nil,
                    "\(viewport): no reframe while a pointer is down")
            #expect(framer == before, "\(viewport): the framer is unchanged")
        }
        let reframed: BoundedOrbit? = framer.reframe(framer.initialOrbit, viewport: Self.portrait, pointersDown: false)
        #expect(reframed != nil,
                "the same request between touches re-frames")
    }

    @Test func anUnusableViewportChangesNothing() {
        var framer: SphereFramer = SphereFramer(centre: Self.centre, radius: Self.radius)
        let before: SphereFramer = framer
        let viewports: [Vec2] = [Vec2(Double.nan, 400), Vec2(390, Double.infinity), Vec2(390, 0), Vec2(390, -10)]
        for viewport in viewports {
            let reframed: BoundedOrbit? = framer.reframe(framer.initialOrbit, viewport: viewport, pointersDown: false)
            #expect(reframed == nil,
                    "\(viewport): nothing to frame")
            #expect(framer == before)
        }
    }
}
