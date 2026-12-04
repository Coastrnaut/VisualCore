// SphereFramingAspectTests — feature R03-G04-07 T-R03G0407-003 (agent A) (FR-R03G0407-012; SC-R03G0407-008;
// research D1; US5 scenario 5). The aspect-aware first view of `SphereFraming`: at an aspect of 1 or wider, or a
// non-finite or non-positive aspect, the three functions equal the two-argument ones bit for bit; below 1 the aspect
// is clamped to 0.25 and the eye moves back to d = 2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)) so the sphere fits
// the narrower horizontal field of view; the camera keeps yaw, pitch, field of view and near 0.5 r with far d + 1.8 r;
// the limits keep yaw and pitch ranges with distance 1.2 r … max(4 r, d · 4 ÷ 2.2) and authored distance d. Fixed
// inputs only, no randomness, no wall-clock asserts; explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct SphereFramingAspectTests {
    private static let centre: Vec3 = Vec3(0.25, -1.5, 3)
    private static let radius: Double = 2.75
    private static let portrait: Double = 390.0 / 844.0

    /// The research D1 distance for an aspect below 1, rebuilt by hand.
    private static func formulaDistance(radius r: Double, aspect: Double) -> Double {
        let a: Double = max(aspect, 0.25)
        let half: Double = Double.pi / 6
        return 2.2 * r * sin(half) / sin(atan(tan(half) * a))
    }

    @Test func wideOrInvalidAspectsEqualTheTwoArgumentFunctions() {
        let aspects: [Double] = [1, 1.5, 844.0 / 390.0, Double.infinity, Double.nan, 0, -1]
        let centres: [Vec3] = [Self.centre, Vec3(Double.nan, 0, 0)]
        let radii: [Double] = [Self.radius, 0, 1_000]
        for a in aspects {
            for c in centres {
                for r in radii {
                    let effective: Double = SphereFraming.effectiveRadius(r)
                    let distance: Double = SphereFraming.authoredDistance(radius: r, aspect: a)
                    #expect(distance == SphereFraming.distanceFactor * effective)
                    let still: OrbitCamera = SphereFraming.authoredCamera(centre: c, radius: r)
                    let camera: OrbitCamera = SphereFraming.authoredCamera(centre: c, radius: r, aspect: a)
                    #expect(camera == still)
                    #expect(camera.eye == still.eye)
                    let base: OrbitLimits = SphereFraming.orbitLimits(centre: c, radius: r)
                    let limits: OrbitLimits = SphereFraming.orbitLimits(centre: c, radius: r, aspect: a)
                    #expect(limits == base)
                    #expect(limits.distance == base.distance)
                    #expect(limits.authoredDistance == base.authoredDistance)
                    #expect(limits.target == base.target)
                }
            }
        }
    }

    @Test func portraitPhoneDistanceFollowsTheFormula() {
        let r: Double = Self.radius
        let a: Double = Self.portrait
        let expected: Double = Self.formulaDistance(radius: r, aspect: a)
        let d: Double = SphereFraming.authoredDistance(radius: r, aspect: a)
        #expect(abs(d - expected) <= 1e-12 * r)
        #expect(d > 4.2 * r)
        #expect(d < 4.35 * r)
        let camera: OrbitCamera = SphereFraming.authoredCamera(centre: Self.centre, radius: r, aspect: a)
        #expect(camera.distance == d)
        #expect(camera.far == d + 1.8 * r)
        #expect(camera.near == 0.5 * r)
        #expect(camera.target == Self.centre)
        #expect(camera.yaw == 0.6)
        #expect(camera.pitch == 0.35)
        #expect(camera.fovY == Double.pi / 3)
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: r, aspect: a)
        let upper: Double = max(4 * r, d * 4 / 2.2)
        #expect(limits.distance == (1.2 * r)...upper)
        #expect(limits.authoredDistance == d)
        #expect(limits.yaw == (0.6 - Double.pi)...(0.6 + Double.pi))
        #expect(limits.pitch == -1.2...1.2)
        #expect(limits.target == Self.centre)
        #expect(limits.authoredYaw == 0.6)
        #expect(limits.authoredPitch == 0.35)
        #expect(limits.fovY == Double.pi / 3)
    }

    @Test func narrowAspectsClampToAQuarter() {
        let r: Double = Self.radius
        let narrow: Double = 0.1
        let quarter: Double = 0.25
        #expect(SphereFraming.authoredDistance(radius: r, aspect: narrow)
                == SphereFraming.authoredDistance(radius: r, aspect: quarter))
        let narrowCamera: OrbitCamera = SphereFraming.authoredCamera(centre: Self.centre, radius: r, aspect: narrow)
        let quarterCamera: OrbitCamera = SphereFraming.authoredCamera(centre: Self.centre, radius: r, aspect: quarter)
        #expect(narrowCamera == quarterCamera)
        let narrowLimits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: r, aspect: narrow)
        let quarterLimits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: r, aspect: quarter)
        #expect(narrowLimits == quarterLimits)
        let expected: Double = Self.formulaDistance(radius: r, aspect: quarter)
        #expect(abs(quarterCamera.distance - expected) <= 1e-12 * r)
    }

    @Test func distanceIsNonIncreasingAndContinuousAtOne() {
        let r: Double = Self.radius
        var previous: Double = Double.infinity
        for step in 0...15 {
            let a: Double = 0.25 + 0.05 * Double(step)
            let d: Double = SphereFraming.authoredDistance(radius: r, aspect: a)
            #expect(d <= previous)
            previous = d
        }
        let justBelow: Double = SphereFraming.authoredDistance(radius: r, aspect: 1 - 1e-12)
        #expect(abs(justBelow - 2.2 * r) <= 1e-9)
        #expect(SphereFraming.authoredDistance(radius: r, aspect: 1) == 2.2 * r)
    }

    @Test func authoredCameraLiesInsideItsLimits() {
        let aspects: [Double] = [0.25, Self.portrait, 0.75, 1, 844.0 / 390.0]
        let radii: [Double] = [0.01, 1, Self.radius, 1_000]
        for a in aspects {
            for r in radii {
                let camera: OrbitCamera = SphereFraming.authoredCamera(centre: Self.centre, radius: r, aspect: a)
                let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: r, aspect: a)
                #expect(limits.distance.contains(camera.distance))
                #expect(limits.authoredDistance == camera.distance)
                #expect(limits.yaw.contains(camera.yaw))
                #expect(limits.pitch.contains(camera.pitch))
                #expect(limits.target == camera.target)
                #expect(camera.far > camera.distance + SphereFraming.effectiveRadius(r))
            }
        }
    }

    @Test func sphereFitsTheHorizontalFieldOfViewInPortrait() {
        let radii: [Double] = [0.01, 1, 10_000]
        let aspects: [Double] = [0.25, Self.portrait, 0.75]
        let halfVertical: Double = Double.pi / 6
        for r in radii {
            for a in aspects {
                let effective: Double = SphereFraming.effectiveRadius(r)
                let d: Double = SphereFraming.authoredDistance(radius: r, aspect: a)
                let angularRadius: Double = asin(effective / d)
                let halfHorizontal: Double = atan(tan(halfVertical) * a)
                #expect(angularRadius <= halfHorizontal + 1e-12)
            }
        }
    }

    /// Very large spheres: the distance is capped at `maximumAuthoredDistance` (550,000) so the orbit's upper bound
    /// stays inside `OrbitCamera.distanceRange`; the limits still validate and contain the camera, and the distance is
    /// never below 2.2 r.
    @Test func largeSpheresAreCappedInsideTheDistanceRange() {
        let radii: [Double] = [100_000, 200_000, 250_000, 1_000_000]
        let aspects: [Double] = [0.25, Self.portrait, 0.75]
        for r in radii {
            for a in aspects {
                let effective: Double = SphereFraming.effectiveRadius(r)
                let d: Double = SphereFraming.authoredDistance(radius: r, aspect: a)
                #expect(d <= SphereFraming.maximumAuthoredDistance)
                #expect(d >= 2.2 * effective)
                let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Vec3.zero, radius: r, aspect: a)
                #expect(limits.distance.upperBound <= 1_000_000)
                #expect(limits.authoredDistance == d)
                let camera: OrbitCamera = SphereFraming.authoredCamera(centre: Vec3.zero, radius: r, aspect: a)
                #expect(camera.distance == d)
            }
        }
    }
}
