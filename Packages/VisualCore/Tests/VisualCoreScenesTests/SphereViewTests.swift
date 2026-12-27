// SphereViewTests — feature R03-G23-06 T-R03G2306-007 (TESTS) (FR-R03G2306-006, SC-R03G2306-004; checklist F6; contract
// specs/r03-g23-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes; research D1). The authored
// view of a framed sphere as a value, and the five functions and the framer that take it.
//
// `Old` is this file's own copy of the expressions every game used before the view became a parameter, with the literals
// 0.6, 0.35, −1.2, 1.2, 2.2, 0.5, 4, 1.8 and 0.25. The defaults are compared with that copy bit by bit. Comparing the
// default with `view: .standard` would prove nothing, because both run the new code. Fixed inputs, plain loops and
// explicit types; no randomness, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite struct SphereViewTests {
    private static let centre: Vec3 = Vec3(0.25, -1.5, 3)
    private static let aspects: [Double] = [0.2, 0.46, 1, 2.1]
    private static let radii: [Double] = [0.01, 0.37, 1, 3.42, 5.81, 4_000, 250_000]
    /// The views of the three games that look down on their board.
    private static let steepPitches: [Double] = [1.0, 1.1]

    // MARK: The old expressions

    /// The framing as it was written before this feature, with its own literals.
    enum Old {
        static func radius(_ r: Double) -> Double { min(max(r, 0.01), 250_000) }

        /// The adapted aspect: nil when the plain view applies.
        static func adapted(_ aspect: Double) -> Double? {
            guard aspect.isFinite, aspect > 0, aspect < 1 else { return nil }
            return max(aspect, 0.25)
        }

        static func distance(_ rawRadius: Double, _ aspect: Double) -> Double {
            let base: Double = 2.2 * radius(rawRadius)
            guard let a = adapted(aspect) else { return base }
            let halfY: Double = (Double.pi / 3) / 2
            let halfX: Double = atan(tan(halfY) * a)
            let fitted: Double = base * sin(halfY) / sin(halfX)
            return max(base, min(fitted, 550_000))
        }

        static func camera(_ centre: Vec3, _ rawRadius: Double, _ aspect: Double) -> OrbitCamera {
            let r: Double = radius(rawRadius)
            let d: Double = distance(rawRadius, aspect)
            let far: Double = adapted(aspect) == nil ? 4 * r : d + 1.8 * r
            return OrbitCamera(target: centre, distance: d, yaw: 0.6, pitch: 0.35, fovY: Double.pi / 3, near: 0.5 * r,
                               far: far)
        }

        static func limits(_ centre: Vec3, _ rawRadius: Double, _ aspect: Double) throws -> OrbitLimits {
            let r: Double = radius(rawRadius)
            let d: Double = distance(rawRadius, aspect)
            let upper: Double = adapted(aspect) == nil ? 4 * r : max(4 * r, d * 4 / 2.2)
            let yaw: ClosedRange<Double> = (0.6 - Double.pi)...(0.6 + Double.pi)
            return try OrbitLimits(yaw: yaw, pitch: -1.2...1.2, distance: (1.2 * r)...upper, target: centre,
                                   authoredYaw: 0.6, authoredPitch: 0.35, authoredDistance: d, fovY: Double.pi / 3)
        }

        /// The drawing camera of an orbit: near 0.25 r, far distance + 2 r.
        static func drawing(_ orbit: BoundedOrbit, _ rawRadius: Double) -> OrbitCamera {
            let r: Double = radius(rawRadius)
            return OrbitCamera(target: orbit.limits.target, distance: orbit.distance, yaw: orbit.yaw,
                               pitch: orbit.pitch, fovY: orbit.limits.fovY, near: 0.25 * r, far: orbit.distance + 2 * r)
        }
    }

    // MARK: Bit patterns

    private static func bits(_ values: [Double]) -> [UInt64] {
        var out: [UInt64] = []
        for value in values { out.append(value.bitPattern) }
        return out
    }

    private static func bits(_ c: OrbitCamera) -> [UInt64] {
        bits([c.target.x, c.target.y, c.target.z, c.distance, c.yaw, c.pitch, c.fovY, c.near, c.far])
    }

    private static func bits(_ l: OrbitLimits) -> [UInt64] {
        let ranges: [Double] = [l.yaw.lowerBound, l.yaw.upperBound, l.pitch.lowerBound, l.pitch.upperBound,
                                l.distance.lowerBound, l.distance.upperBound]
        let rest: [Double] = [l.target.x, l.target.y, l.target.z, l.authoredYaw, l.authoredPitch, l.authoredDistance,
                              l.fovY]
        return bits(ranges) + bits(rest)
    }

    private static func bits(_ o: BoundedOrbit) -> [UInt64] {
        bits(o.limits) + bits([o.yaw, o.pitch, o.distance])
    }

    private static func isClose(_ a: Double, _ b: Double, scale: Double = 1) -> Bool {
        abs(a - b) <= 1e-12 * max(1, abs(scale))
    }

    /// Views with a value that is not finite or out of range.
    private static func badViews() -> [SphereView] {
        let inf: Double = Double.infinity
        let numbers: [Double] = [Double.nan, inf, -inf]
        var out: [SphereView] = []
        for bad in numbers {
            out.append(SphereView(yaw: bad, pitch: 1, pitchRange: 0.6...1.2))
            out.append(SphereView(yaw: 0, pitch: bad, pitchRange: 0.6...1.2))
            out.append(SphereView(yaw: bad, pitch: bad, pitchRange: (-inf)...inf))
        }
        let ranges: [ClosedRange<Double>] = [(-inf)...inf, (-inf)...1, (-1)...inf, inf...inf, (-inf)...(-inf), 2...3,
                                             (-3)...(-2), (-9)...9, 0...0, (-0.0)...0.0, 1.5...1.6, 1.2...1.2]
        for range in ranges {
            for pitch in [-9.0, -0.0, 0.0, 1.0, 9.0] {
                out.append(SphereView(yaw: 0, pitch: pitch, pitchRange: range))
            }
        }
        for yaw in [1e300, -1e300, Double.greatestFiniteMagnitude, -0.0] {
            out.append(SphereView(yaw: yaw, pitch: 1, pitchRange: 0.6...1.2))
        }
        return out
    }

    // MARK: Tests

    @Test func defaultsKeepTheOldBits() throws {
        let centre: Vec3 = Self.centre
        for radius in Self.radii {
            let camera: OrbitCamera = SphereFraming.authoredCamera(centre: centre, radius: radius)
            #expect(Self.bits(camera) == Self.bits(Old.camera(centre, radius, 1)), "camera, radius \(radius)")
            let limits: OrbitLimits = SphereFraming.orbitLimits(centre: centre, radius: radius)
            #expect(Self.bits(limits) == Self.bits(try Old.limits(centre, radius, 1)), "limits, radius \(radius)")
            for aspect in Self.aspects {
                let name: String = "radius \(radius), aspect \(aspect)"
                let wantedLimits: OrbitLimits = try Old.limits(centre, radius, aspect)
                let first: BoundedOrbit = BoundedOrbit(limits: wantedLimits)
                let aspectCamera: OrbitCamera = SphereFraming.authoredCamera(centre: centre, radius: radius,
                                                                             aspect: aspect)
                #expect(Self.bits(aspectCamera) == Self.bits(Old.camera(centre, radius, aspect)), "camera, \(name)")
                let aspectLimits: OrbitLimits = SphereFraming.orbitLimits(centre: centre, radius: radius,
                                                                          aspect: aspect)
                #expect(Self.bits(aspectLimits) == Self.bits(wantedLimits), "limits, \(name)")
                let framer: SphereFramer = SphereFramer(centre: centre, radius: radius, aspect: aspect)
                #expect(Self.bits(framer.initialOrbit) == Self.bits(first), "first orbit, \(name)")
                #expect(Self.bits(framer.camera(orbit: framer.initialOrbit)) == Self.bits(Old.drawing(first, radius)),
                        "first camera, \(name)")
                // An orbit of a wide window, at rest and moved.
                let wide: BoundedOrbit = BoundedOrbit(limits: try Old.limits(centre, radius, 1))
                let rested: BoundedOrbit = SphereFraming.reframed(wide, centre: centre, radius: radius, aspect: aspect)
                #expect(Self.bits(rested) == Self.bits(first), "reframed at rest, \(name)")
                var moved: BoundedOrbit = wide
                moved.orbit(dYaw: 0.4, dPitch: -0.7)
                moved.setDistance(3 * radius)
                var wanted: BoundedOrbit = first
                wanted.orbit(dYaw: moved.yaw - 0.6, dPitch: moved.pitch - 0.35)
                wanted.setDistance(moved.distance)
                let carried: BoundedOrbit = SphereFraming.reframed(moved, centre: centre, radius: radius,
                                                                   aspect: aspect)
                #expect(Self.bits(carried) == Self.bits(wanted), "reframed after a move, \(name)")
            }
        }
    }

    @Test func standardIsTheOldView() {
        let standard: SphereView = SphereView.standard
        #expect(standard.yaw == 0.6)
        #expect(standard.pitch == 0.35)
        #expect(standard.pitchRange == -1.2...1.2)
        #expect(standard == SphereView(yaw: 0.6, pitch: 0.35, pitchRange: -1.2...1.2))
        #expect(standard != SphereView(yaw: 0, pitch: 0.35, pitchRange: -1.2...1.2))
        #expect(SphereFramer(centre: Self.centre, radius: 1).view == standard)
    }

    @Test func steepViewsLookWhereTheySay() {
        let c: Vec3 = Self.centre
        for pitch in Self.steepPitches {
            let view: SphereView = SphereView(yaw: 0, pitch: pitch, pitchRange: 0.6...1.2)
            #expect(view.yaw == 0 && view.pitch == pitch && view.pitchRange == 0.6...1.2)
            for radius in Self.radii {
                for aspect in Self.aspects {
                    let name: String = "pitch \(pitch), radius \(radius), aspect \(aspect)"
                    let d: Double = Old.distance(radius, aspect)
                    // Yaw 0 looks from +z; the height is the sine of the pitch.
                    let eye: Vec3 = Vec3(c.x, c.y + sin(pitch) * d, c.z + cos(pitch) * d)
                    let camera: OrbitCamera = SphereFraming.authoredCamera(centre: c, radius: radius, aspect: aspect,
                                                                           view: view)
                    #expect((camera.eye - eye).length <= 1e-12 * max(10, d), "\(name): the eye")
                    #expect(camera.target == c && camera.yaw == 0 && camera.pitch == pitch, "\(name)")
                    #expect(camera.distance == d, "\(name): the distance rule does not change")
                    let limits: OrbitLimits = SphereFraming.orbitLimits(centre: c, radius: radius, aspect: aspect,
                                                                        view: view)
                    #expect(limits.yaw == (-Double.pi)...Double.pi, "\(name): yaw 0 ± π")
                    #expect(limits.pitch == 0.6...1.2, "\(name)")
                    #expect(limits.authoredYaw == 0 && limits.authoredPitch == pitch, "\(name)")
                    #expect(limits.authoredDistance == d, "\(name)")
                }
                let plain: OrbitCamera = SphereFraming.authoredCamera(centre: c, radius: radius, view: view)
                #expect(plain.yaw == 0 && plain.pitch == pitch && plain.distance == 2.2 * Old.radius(radius))
                let plainLimits: OrbitLimits = SphereFraming.orbitLimits(centre: c, radius: radius, view: view)
                #expect(plainLimits.pitch == 0.6...1.2 && plainLimits.authoredPitch == pitch)
                #expect(plainLimits.authoredYaw == 0 && plainLimits.yaw == (-Double.pi)...Double.pi)
            }
        }
        // The yaw range follows the yaw of the view, not the old 0.6.
        let turned: SphereView = SphereView(yaw: 2, pitch: 1, pitchRange: 0.6...1.2)
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: c, radius: 1, view: turned)
        #expect(limits.yaw == (2 - Double.pi)...(2 + Double.pi))
    }

    @Test func pitchStopsAtTheRange() {
        let view: SphereView = SphereView(yaw: 0, pitch: 1, pitchRange: 0.6...1.2)
        for aspect in Self.aspects {
            var orbit: BoundedOrbit = SphereFramer(centre: Self.centre, radius: 3.42, aspect: aspect,
                                                   view: view).initialOrbit
            orbit.orbit(dYaw: 0, dPitch: -10)
            #expect(orbit.pitch == 0.6, "aspect \(aspect): the lower end")
            orbit.orbit(dYaw: 0, dPitch: 20)
            #expect(orbit.pitch == 1.2, "aspect \(aspect): the upper end")
            orbit.orbit(dYaw: 40, dPitch: 0)
            #expect(orbit.yaw == Double.pi, "aspect \(aspect): yaw stops at half a turn")
            orbit.reset()
            #expect(orbit.pitch == 1 && orbit.yaw == 0, "aspect \(aspect): back to the view")
        }
    }

    @Test func badValuesFallBack() {
        let inf: Double = Double.infinity
        let limit: Double = OrbitCamera.pitchLimit
        for bad in [Double.nan, inf, -inf] {
            let yaw: SphereView = SphereView(yaw: bad, pitch: 1, pitchRange: 0.6...1.2)
            #expect(yaw.yaw == 0.6 && yaw.pitch == 1 && yaw.pitchRange == 0.6...1.2, "yaw \(bad)")
            let pitch: SphereView = SphereView(yaw: 0, pitch: bad, pitchRange: -1...1)
            #expect(pitch.yaw == 0 && pitch.pitch == 0.35 && pitch.pitchRange == -1...1, "pitch \(bad)")
            // The standard pitch lies below this range, so it is taken to its lower end.
            let raised: SphereView = SphereView(yaw: 0, pitch: bad, pitchRange: 0.6...1.2)
            #expect(raised.pitch == 0.6, "pitch \(bad), range above the standard pitch")
        }
        let open: SphereView = SphereView(yaw: 0, pitch: 1, pitchRange: (-inf)...inf)
        #expect(open.pitchRange == -1.2...1.2 && open.pitch == 1, "no finite end: the standard range")
        // One infinite end: that end is the standard one in every reading of the contract.
        #expect(SphereView(yaw: 0, pitch: 0, pitchRange: (-inf)...1).pitchRange.lowerBound == -1.2)
        #expect(SphereView(yaw: 0, pitch: 0, pitchRange: (-1)...inf).pitchRange.upperBound == 1.2)

        let wide: SphereView = SphereView(yaw: 0, pitch: 9, pitchRange: -9...9)
        #expect(wide.pitchRange == (-limit)...limit && wide.pitch == limit, "clamped to the limit")
        #expect(SphereView(yaw: 0, pitch: -9, pitchRange: -9...9).pitch == -limit)
        let above: SphereView = SphereView(yaw: 0, pitch: 1, pitchRange: 2...3)
        #expect(above.pitchRange == limit...limit && above.pitch == limit, "a range above the limit")
        let below: SphereView = SphereView(yaw: 0, pitch: 1, pitchRange: -3...(-2))
        #expect(below.pitchRange == (-limit)...(-limit) && below.pitch == -limit, "a range below the limit")
        #expect(SphereView(yaw: 0, pitch: 0.1, pitchRange: 0.6...1.2).pitch == 0.6)
        #expect(SphereView(yaw: 0, pitch: 1.5, pitchRange: 0.6...1.2).pitch == 1.2)

        let zero: SphereView = SphereView(yaw: -0.0, pitch: -0.0, pitchRange: (-0.0)...0.0)
        #expect(zero.yaw == 0 && zero.pitch == 0 && zero.pitchRange == 0...0, "a range of one value, ± 0")
        for (index, view) in Self.badViews().enumerated() {
            #expect(view.yaw.isFinite && view.pitch.isFinite, "view \(index)")
            #expect(view.pitchRange.contains(view.pitch), "view \(index): the pitch lies in the range")
            #expect(view.pitchRange.lowerBound >= -limit && view.pitchRange.upperBound <= limit, "view \(index)")
        }
    }

    /// The limits are made with a force-try; a view it refuses stops the process here.
    @Test func limitsNeverTrap() {
        let views: [SphereView] = Self.badViews()
        #expect(views.count == 73)
        for (index, view) in views.enumerated() {
            for radius in [Double.nan, 0, 0.01, 3.42, 1e9] {
                let plain: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: radius, view: view)
                #expect(plain.authoredPitch == view.pitch && plain.pitch == view.pitchRange, "view \(index)")
                #expect(plain.yaw.contains(view.yaw), "view \(index)")
                for aspect in [0.2, 0.46, 2.1, Double.nan] {
                    let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: radius,
                                                                        aspect: aspect, view: view)
                    #expect(limits.authoredPitch == view.pitch && limits.pitch == view.pitchRange,
                            "view \(index), aspect \(aspect)")
                    #expect(limits.authoredYaw == view.yaw, "view \(index), aspect \(aspect)")
                }
            }
        }
    }

    @Test func reframeKeepsViewAndOffsets() {
        let radius: Double = 3.42
        for pitch in Self.steepPitches {
            let view: SphereView = SphereView(yaw: 0, pitch: pitch, pitchRange: 0.6...1.2)
            let wide: SphereFramer = SphereFramer(centre: Self.centre, radius: radius, aspect: 2.1, view: view)
            let rested: BoundedOrbit = SphereFraming.reframed(wide.initialOrbit, centre: Self.centre, radius: radius,
                                                              aspect: 0.46, view: view)
            #expect(rested.yaw == 0 && rested.pitch == pitch, "pitch \(pitch): the view stays")
            #expect(rested.distance == Old.distance(radius, 0.46), "pitch \(pitch): the new first distance")
            #expect(!rested.isMoved)

            var turned: BoundedOrbit = wide.initialOrbit
            turned.orbit(dYaw: 0.4, dPitch: -0.2)
            turned.setDistance(3 * radius)
            let kept: BoundedOrbit = SphereFraming.reframed(turned, centre: Self.centre, radius: radius, aspect: 0.46,
                                                            view: view)
            #expect(Self.isClose(kept.yaw, 0.4), "pitch \(pitch): \(kept.yaw)")
            #expect(Self.isClose(kept.pitch, pitch - 0.2), "pitch \(pitch): \(kept.pitch)")
            #expect(kept.distance == 3 * radius)
            #expect(kept.isMoved && kept.limits.authoredPitch == pitch && kept.limits.pitch == 0.6...1.2)
            #expect(kept.limits.authoredDistance == Old.distance(radius, 0.46))
        }
    }

    @Test func framerCarriesItsView() throws {
        let view: SphereView = SphereView(yaw: 0, pitch: 1.1, pitchRange: 0.6...1.2)
        for radius in Self.radii {
            var framer: SphereFramer = SphereFramer(centre: Self.centre, radius: radius, aspect: 2.1, view: view)
            let plain: SphereFramer = SphereFramer(centre: Self.centre, radius: radius, aspect: 2.1)
            #expect(framer.view == view && plain.view == .standard && framer != plain)
            #expect(framer.initialOrbit.yaw == 0 && framer.initialOrbit.pitch == 1.1, "radius \(radius)")
            let steep: OrbitCamera = framer.camera(orbit: framer.initialOrbit)
            let old: OrbitCamera = Old.drawing(BoundedOrbit(limits: try Old.limits(Self.centre, radius, 2.1)), radius)
            #expect(steep.distance == old.distance && steep.near == old.near && steep.far == old.far,
                    "radius \(radius): distance and planes do not depend on the view")
            #expect(steep.pitch == 1.1 && steep.yaw == 0)

            let reframed: BoundedOrbit? = framer.reframe(framer.initialOrbit, viewport: Vec2(390, 844),
                                                         pointersDown: false)
            let orbit: BoundedOrbit = try #require(reframed, "radius \(radius): a new aspect")
            #expect(orbit.yaw == 0 && orbit.pitch == 1.1, "radius \(radius): the framer's own view")
            #expect(orbit.limits.pitch == 0.6...1.2, "radius \(radius)")
            #expect(orbit.distance == Old.distance(radius, 390.0 / 844.0), "radius \(radius)")
            #expect(framer.view == view)
        }
    }
}
