// SphereFramingTests — feature R03-G02-06 T-R03G0206-003 (agent A) (FR-R03G0206-005, FR-R03G0206-012;
// SC-R03G0206-003, SC-R03G0206-006; research D1, D6). The bounding-sphere framing lifted from Harmonic Helix: the
// authored camera equals the formula of `HelixSceneFraming.camera(_:)` and `ClockSceneFraming.camera(_:)` (yaw 0.6,
// pitch 0.35, 2.2 r, π/3, near 0.5 r, far 4 r, r at least 0.01), rebuilt here by hand since VisualCore tests cannot
// import the games; the orbit limits span yaw 0.6 ± π, pitch −1.2 … 1.2 and distance 1.2 r … 4 r with the authored
// view inside; the drawing camera of an orbit has near 0.25 r and far distance + 2 r; out-of-range radii and centres
// are sanitized. Fixed inputs only, no randomness, no wall-clock asserts; explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct SphereFramingTests {
    private static let centre: Vec3 = Vec3(0.25, -1.5, 3)
    private static let radius: Double = 2.75

    @Test func constants() {
        #expect(SphereFraming.yaw == 0.6)
        #expect(SphereFraming.pitch == 0.35)
        #expect(SphereFraming.distanceFactor == 2.2)
        #expect(SphereFraming.minimumRadius == 0.01)
        #expect(SphereFraming.maximumRadius == 250_000)
        #expect(SphereFraming.fovY == Double.pi / 3)
    }

    @Test func authoredCameraEqualsTheStillFormula() {
        let radii: [Double] = [Self.radius, 1, 0.5, 37.125]
        for r in radii {
            let expected: OrbitCamera = OrbitCamera(target: Self.centre, distance: 2.2 * r, yaw: 0.6, pitch: 0.35,
                                                    fovY: Double.pi / 3, near: 0.5 * r, far: 4 * r)
            let actual: OrbitCamera = SphereFraming.authoredCamera(centre: Self.centre, radius: r)
            #expect(actual == expected)
            #expect(actual.eye == expected.eye)
        }
    }

    @Test func tinyOrEmptySphereUsesTheMinimumRadius() {
        let expected: OrbitCamera = OrbitCamera(target: Vec3.zero, distance: 2.2 * 0.01, yaw: 0.6, pitch: 0.35,
                                                fovY: Double.pi / 3, near: 0.5 * 0.01, far: 4 * 0.01)
        #expect(SphereFraming.authoredCamera(centre: Vec3.zero, radius: 0) == expected)
        #expect(SphereFraming.authoredCamera(centre: Vec3.zero, radius: 0.001) == expected)
        #expect(SphereFraming.authoredCamera(centre: Vec3.zero, radius: -3) == expected)
        #expect(SphereFraming.authoredCamera(centre: Vec3.zero, radius: Double.nan) == expected)
        #expect(SphereFraming.authoredCamera(centre: Vec3(Double.nan, 0, 0), radius: 0) == expected)
    }

    @Test func effectiveRadiusClamps() {
        #expect(SphereFraming.effectiveRadius(2.75) == 2.75)
        #expect(SphereFraming.effectiveRadius(0) == 0.01)
        #expect(SphereFraming.effectiveRadius(Double.infinity) == 0.01)
        #expect(SphereFraming.effectiveRadius(1e9) == 250_000)
    }

    @Test func orbitLimitsSpanTheDeclaredRanges() {
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: Self.radius)
        let r: Double = Self.radius
        #expect(limits.yaw == (0.6 - Double.pi)...(0.6 + Double.pi))
        #expect(limits.pitch == -1.2...1.2)
        #expect(limits.distance == (1.2 * r)...(4 * r))
        #expect(limits.target == Self.centre)
        #expect(limits.authoredYaw == 0.6)
        #expect(limits.authoredPitch == 0.35)
        #expect(limits.authoredDistance == 2.2 * r)
        #expect(limits.fovY == Double.pi / 3)
    }

    @Test func orbitLimitsValidateForExtremeRadii() {
        let radii: [Double] = [0, 0.01, 1e-12, 1_000, 250_000, 1e12, Double.nan, -Double.infinity]
        for r in radii {
            let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Vec3(Double.nan, 0, 0), radius: r)
            let effective: Double = SphereFraming.effectiveRadius(r)
            #expect(limits.distance == (1.2 * effective)...(4 * effective))
            #expect(limits.target == Vec3.zero)
        }
    }

    @Test func resetOrbitShowsTheAuthoredStill() {
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: Self.radius)
        let orbit: BoundedOrbit = BoundedOrbit(limits: limits)
        let drawn: OrbitCamera = SphereFraming.camera(orbit: orbit, radius: Self.radius)
        let still: OrbitCamera = SphereFraming.authoredCamera(centre: Self.centre, radius: Self.radius)
        #expect(drawn.target == still.target)
        #expect(drawn.distance == still.distance)
        #expect(drawn.yaw == still.yaw)
        #expect(drawn.pitch == still.pitch)
        #expect(drawn.fovY == still.fovY)
        #expect(drawn.eye == still.eye)
    }

    @Test func drawingCameraOfAnOrbitEqualsTheFormula() {
        let r: Double = Self.radius
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: r)
        var orbit: BoundedOrbit = BoundedOrbit(limits: limits)
        orbit.orbit(dYaw: 0.75, dPitch: -0.4)
        orbit.setDistance(3.5 * r)
        let expected: OrbitCamera = OrbitCamera(target: Self.centre, distance: orbit.distance, yaw: orbit.yaw,
                                                pitch: orbit.pitch, fovY: Double.pi / 3, near: 0.25 * r,
                                                far: orbit.distance + 2 * r)
        #expect(SphereFraming.camera(orbit: orbit, radius: r) == expected)
        // Far keeps the whole sphere at the largest distance: 4 r + r < 4 r + 2 r.
        orbit.setDistance(100 * r)
        let farthest: OrbitCamera = SphereFraming.camera(orbit: orbit, radius: r)
        #expect(farthest.distance == 4 * r)
        #expect(farthest.far == 6 * r)
        #expect(farthest.near == 0.25 * r)
    }
}
