// SphereFraming — feature R03-G02-06 T-R03G0206-004 (agent A) (FR-R03G0206-005, FR-R03G0206-012; SC-R03G0206-003,
// SC-R03G0206-006; research D1, D6; data-model.md; contract
// specs/r03-g02-06-touch-and-spatial-interaction/contracts/interaction.md). The camera of a scene framed by its
// bounding sphere, lifted from Harmonic Helix's `HelixSceneFraming` (R03-G01-04, R03-G01-06) so Ripple Clockwork's
// `ClockSceneFraming` shares it:
//   - the authored still camera: yaw 0.6, pitch 0.35 rad, 2.2 radii from the centre, field of view π/3, near 0.5 r,
//     far 4 r. A sphere of radius r at 2.2 r subtends asin(1 / 2.2) ≈ 27° < 30°, so the whole scene is in view;
//   - the bounded orbit: yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r, the authored view above;
//   - the drawing camera of an orbit: near 0.25 r and far distance + 2 r, so nothing is clipped at any allowed
//     distance.
// r is the bounding radius, at least 0.01 (so an empty or point-like scene still gets a valid camera) and at most
// 250,000 (so 4 r stays inside `OrbitCamera.distanceRange`); the results equal Helix's and Ripple's for every
// finite radius in that range. Pure, deterministic `Double` arithmetic.
//
// R03-G04-07 T-R03G0407-004 (lead) (FR-R03G0407-012, SC-R03G0407-008; research D1; contract
// specs/r03-g04-07-onboarding-progression-and-accessib/contracts/guide.md): the aspect-aware first view. The authored
// camera fits the sphere vertically only, so in a portrait view (aspect a = width ÷ height < 1) its sides fall outside.
// For a < 1 the distance grows to d = 2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)), which keeps the sphere's angular
// radius inside the horizontal half field of view with the same margin the vertical one has at 2.2 r (about 4.27 r at
// 390 × 844); yaw, pitch and field of view are unchanged, near stays 0.5 r and far is d + 1.8 r (4 r at d = 2.2 r).
// The orbit's distance range becomes 1.2 r … max(4 r, d · 4 ÷ 2.2) with the authored distance d. The aspect is clamped
// to 0.25 … 1, and d to 550,000 so the orbit's upper bound stays inside `OrbitCamera.distanceRange`. For a ≥ 1, or an
// aspect that is not finite or not positive, the three functions return the two-argument results themselves (the
// same code), so every adopter's pins hold.
//
// R03-G06-06 T-R03G0606-006 (agent B; research D8 lift L7; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md): `reframed(_:centre:radius:aspect:)`, the
// orbit carried over to a new aspect, lifted from Harmonic Archipelago's and Color Alchemy Spires'
// `reframe(viewport:)`.
//
// R03-G23-06 T-R03G2306-008 (research D1; contract
// specs/r03-g23-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes): the authored view as a
// value, `SphereView`. Yaw, pitch and pitch range come from it; without one, `.standard` puts the old constants into
// the old expressions, so every game keeps its bits. Distance, near and far never depend on the view.
import Foundation
import VisualCoreMath

/// The authored direction of a scene framed by its bounding sphere, and how far a free look may tilt from it.
///
/// ``standard`` holds what every game used before R03-G23-06: yaw 0.6, pitch 0.35, pitch range −1.2 … 1.2. The yaw
/// range is always ``yaw`` ± π; the distance rules stay those of ``SphereFraming``.
///
/// Range: finite; the pitch inside the range, the range inside ± `OrbitCamera.pitchLimit` (89°). Cost: O(1).
/// Deterministic.
public struct SphereView: Sendable, Equatable {
    /// The authored yaw, radians.
    ///
    /// Range: finite. Cost: O(1) to read. Deterministic.
    public let yaw: Double
    /// The authored pitch, radians.
    ///
    /// Range: inside ``pitchRange``. Cost: O(1) to read. Deterministic.
    public let pitch: Double
    /// The pitches a free look may reach, radians.
    ///
    /// Range: inside ± `OrbitCamera.pitchLimit`; always contains ``pitch``. Cost: O(1) to read. Deterministic.
    public let pitchRange: ClosedRange<Double>

    /// The pitch range of ``standard``, also taken for a range that is not finite.
    private static let standardPitchRange: ClosedRange<Double> = -1.2...1.2

    /// Yaw 0.6, pitch 0.35, pitch range −1.2 … 1.2: what every game used before.
    ///
    /// Range: constant. Cost: O(1). Deterministic.
    public static let standard: SphereView = SphereView(yaw: SphereFraming.yaw, pitch: SphereFraming.pitch,
                                                        pitchRange: standardPitchRange)

    /// A view. A yaw, pitch or range that is not finite is taken from ``standard``, each by itself; then the range is
    /// clamped to ± `OrbitCamera.pitchLimit` (one that lies wholly outside becomes the nearer end alone) and the pitch
    /// into the range. So `OrbitLimits` accepts every view.
    ///
    /// Range: total, any input. Cost: O(1). Deterministic.
    public init(yaw: Double, pitch: Double, pitchRange: ClosedRange<Double>) {
        let isFinite: Bool = pitchRange.lowerBound.isFinite && pitchRange.upperBound.isFinite
        let wanted: ClosedRange<Double> = isFinite ? pitchRange : Self.standardPitchRange
        let limit: Double = OrbitCamera.pitchLimit
        let range: ClosedRange<Double> = wanted.clamped(to: -limit...limit)
        let angle: Double = pitch.isFinite ? pitch : SphereFraming.pitch
        self.yaw = yaw.isFinite ? yaw : SphereFraming.yaw
        self.pitch = min(max(angle, range.lowerBound), range.upperBound)
        self.pitchRange = range
    }
}

/// The framing of a scene by its bounding sphere (see the file header).
///
/// Range: any centre and radius (sanitized as documented per function). Cost: O(1). Deterministic.
public enum SphereFraming {
    /// The authored orbit yaw, radians: 0.6.
    ///
    /// Range: 0.6. Cost: O(1). Deterministic.
    public static let yaw: Double = 0.6
    /// The authored orbit pitch, radians: 0.35.
    ///
    /// Range: 0.35. Cost: O(1). Deterministic.
    public static let pitch: Double = 0.35
    /// The authored eye distance in bounding radii: 2.2.
    ///
    /// Range: 2.2. Cost: O(1). Deterministic.
    public static let distanceFactor: Double = 2.2
    /// The smallest radius used for a camera, world units: 0.01.
    ///
    /// Range: 0.01. Cost: O(1). Deterministic.
    public static let minimumRadius: Double = 0.01
    /// The largest radius used for a camera, world units: 250,000, so 4 r stays inside
    /// `OrbitCamera.distanceRange` (at most 1,000,000).
    ///
    /// Range: 250,000. Cost: O(1). Deterministic.
    public static let maximumRadius: Double = 250_000
    /// The vertical field of view, radians: π/3.
    ///
    /// Range: π/3. Cost: O(1). Deterministic.
    public static let fovY: Double = Double.pi / 3

    /// The radius a camera uses: `radius` clamped to ``minimumRadius`` … ``maximumRadius``, or ``minimumRadius``
    /// when it is not finite.
    ///
    /// Range: 0.01 … 250,000. Cost: O(1). Deterministic.
    public static func effectiveRadius(_ radius: Double) -> Double {
        guard radius.isFinite else { return minimumRadius }
        return min(max(radius, minimumRadius), maximumRadius)
    }

    /// The authored still camera: target `centre`, distance 2.2 r, yaw and pitch of `view` (0.6 and 0.35 without one),
    /// field of view π/3, near 0.5 r and far 4 r with r = ``effectiveRadius(_:)`` of `radius`.
    ///
    /// Range: any input; a non-finite `centre` is replaced by the origin. Cost: O(1). Deterministic.
    public static func authoredCamera(centre: Vec3, radius: Double, view: SphereView = .standard) -> OrbitCamera {
        let r: Double = effectiveRadius(radius)
        return OrbitCamera(target: centre.isFinite ? centre : Vec3.zero, distance: distanceFactor * r, yaw: view.yaw,
                           pitch: view.pitch, fovY: fovY, near: 0.5 * r, far: 4 * r)
    }

    /// The bounded orbit limits: target `centre`; yaw `view.yaw` ± π, pitch `view.pitchRange`, distance 1.2 r … 4 r;
    /// the authored view of ``authoredCamera(centre:radius:view:)`` (distance 2.2 r); field of view π/3 (r =
    /// ``effectiveRadius(_:)`` of `radius`). Without a view: yaw 0.6 ± π, pitch −1.2 … 1.2, authored 0.6 and 0.35.
    ///
    /// Range: any input; a non-finite `centre` is replaced by the origin. The limits always validate (the force-try
    /// cannot trap: every value is finite, ``SphereView`` keeps the pitch range inside ±89° and the authored pitch
    /// inside the range, and the distances lie inside 0.012 … 1,000,000). Cost: O(1). Deterministic.
    public static func orbitLimits(centre: Vec3, radius: Double, view: SphereView = .standard) -> OrbitLimits {
        let r: Double = effectiveRadius(radius)
        return try! OrbitLimits(yaw: (view.yaw - Double.pi)...(view.yaw + Double.pi), pitch: view.pitchRange,
                                distance: (1.2 * r)...(4 * r), target: centre.isFinite ? centre : Vec3.zero,
                                authoredYaw: view.yaw, authoredPitch: view.pitch,
                                authoredDistance: distanceFactor * r, fovY: fovY)
    }

    /// The drawing camera of `orbit`: the orbit's target, distance, yaw, pitch and field of view, with near 0.25 r
    /// and far distance + 2 r (r = ``effectiveRadius(_:)`` of `radius`), so nothing is clipped at any allowed
    /// distance.
    ///
    /// Range: any orbit, typically one over ``orbitLimits(centre:radius:view:)`` of the same radius. Cost: O(1).
    /// Deterministic.
    public static func camera(orbit: BoundedOrbit, radius: Double) -> OrbitCamera {
        let r: Double = effectiveRadius(radius)
        return OrbitCamera(target: orbit.limits.target, distance: orbit.distance, yaw: orbit.yaw, pitch: orbit.pitch,
                           fovY: orbit.limits.fovY, near: 0.25 * r, far: orbit.distance + 2 * r)
    }

    // MARK: Aspect-aware first view (R03-G04-07)

    /// The largest authored distance an aspect may give: 550,000, so the orbit's upper bound d · 4 ÷ 2.2 stays inside
    /// `OrbitCamera.distanceRange` (at most 1,000,000).
    public static let maximumAuthoredDistance: Double = 550_000

    /// The smallest aspect the first view adapts to (a 1 : 4 view); a narrower aspect is framed as this one.
    public static let minimumAspect: Double = 0.25

    /// The first-view distance for a view of aspect `aspect` (width ÷ height): `distanceFactor` · r for an aspect of 1
    /// or wider, or one that is not finite or not positive; otherwise, with a = max(aspect, 0.25),
    /// min(2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)), 550,000), never below 2.2 r (r = ``effectiveRadius(_:)``).
    ///
    /// Range: any input. Monotone non-increasing in the aspect. Cost: O(1). Deterministic.
    public static func authoredDistance(radius: Double, aspect: Double) -> Double {
        let r: Double = effectiveRadius(radius)
        let base: Double = distanceFactor * r
        guard let a = adaptedAspect(aspect) else { return base }
        let halfFovY: Double = fovY / 2
        let halfFovX: Double = atan(tan(halfFovY) * a)
        let fitted: Double = base * sin(halfFovY) / sin(halfFovX)
        return max(base, min(fitted, maximumAuthoredDistance))
    }

    /// The authored still camera for a view of aspect `aspect`: exactly ``authoredCamera(centre:radius:view:)`` for an
    /// aspect of 1 or wider (or not finite or not positive); otherwise the same target, yaw, pitch, field of view and
    /// near 0.5 r at distance d = ``authoredDistance(radius:aspect:)`` with far d + 1.8 r.
    ///
    /// Range: any input; a non-finite `centre` is replaced by the origin. Cost: O(1). Deterministic.
    public static func authoredCamera(centre: Vec3, radius: Double, aspect: Double,
                                      view: SphereView = .standard) -> OrbitCamera {
        guard adaptedAspect(aspect) != nil else { return authoredCamera(centre: centre, radius: radius, view: view) }
        let r: Double = effectiveRadius(radius)
        let d: Double = authoredDistance(radius: radius, aspect: aspect)
        return OrbitCamera(target: centre.isFinite ? centre : Vec3.zero, distance: d, yaw: view.yaw,
                           pitch: view.pitch, fovY: fovY, near: 0.5 * r, far: d + 1.8 * r)
    }

    /// The bounded orbit limits for a view of aspect `aspect`: exactly ``orbitLimits(centre:radius:view:)`` for an
    /// aspect of 1 or wider (or not finite or not positive); otherwise the same yaw and pitch ranges, target and field
    /// of view, the distance range 1.2 r … max(4 r, d · 4 ÷ 2.2) and the authored distance d =
    /// ``authoredDistance(radius:aspect:)``, so a reset returns to the first view.
    ///
    /// Range: any input; the limits always validate (d ≤ 550,000 keeps the upper bound at most 1,000,000, and d lies
    /// inside the range). Cost: O(1). Deterministic.
    public static func orbitLimits(centre: Vec3, radius: Double, aspect: Double,
                                   view: SphereView = .standard) -> OrbitLimits {
        guard adaptedAspect(aspect) != nil else { return orbitLimits(centre: centre, radius: radius, view: view) }
        let r: Double = effectiveRadius(radius)
        let d: Double = authoredDistance(radius: radius, aspect: aspect)
        let upper: Double = max(4 * r, d * 4 / distanceFactor)
        return try! OrbitLimits(yaw: (view.yaw - Double.pi)...(view.yaw + Double.pi), pitch: view.pitchRange,
                                distance: (1.2 * r)...upper, target: centre.isFinite ? centre : Vec3.zero,
                                authoredYaw: view.yaw, authoredPitch: view.pitch, authoredDistance: d, fovY: fovY)
    }

    /// The aspect the first view adapts to: nil for an aspect of 1 or wider, or one that is not finite or not
    /// positive (the authored camera applies); otherwise max(aspect, ``minimumAspect``). Two aspects with the same
    /// adapted value give the same first view and limits.
    ///
    /// Range: any input. Cost: O(1). Deterministic.
    public static func adaptedAspect(_ aspect: Double) -> Double? {
        guard aspect.isFinite, aspect > 0, aspect < 1 else { return nil }
        return max(aspect, minimumAspect)
    }

    // MARK: Reframing on a new aspect (R03-G06-06 lift L7)

    /// The orbit for a view of aspect `aspect`: over ``orbitLimits(centre:radius:aspect:view:)``; an `orbit` still
    /// exactly at its authored view (yaw, pitch and distance equal to its limits' authored values) gives the new first
    /// view, a moved one keeps its offsets from the authored view (yaw and pitch, through
    /// `BoundedOrbit.orbit(dYaw:dPitch:)`) and its distance (`setDistance`), each clamped into the new ranges. The body
    /// of Harmonic Archipelago's and Color Alchemy Spires' `reframe(viewport:)`; the caller keeps its own "same adapted
    /// aspect" and between-touches guards.
    ///
    /// Range: any orbit and input (sanitized as ``orbitLimits(centre:radius:aspect:view:)``); the result lies inside
    /// its limits. Cost: O(1). Deterministic.
    public static func reframed(_ orbit: BoundedOrbit, centre: Vec3, radius: Double, aspect: Double,
                                view: SphereView = .standard) -> BoundedOrbit {
        let atAuthored: Bool = orbit.yaw == orbit.limits.authoredYaw && orbit.pitch == orbit.limits.authoredPitch
            && orbit.distance == orbit.limits.authoredDistance
        let limits: OrbitLimits = orbitLimits(centre: centre, radius: radius, aspect: aspect, view: view)
        var result: BoundedOrbit = BoundedOrbit(limits: limits)
        if !atAuthored {
            result.orbit(dYaw: orbit.yaw - limits.authoredYaw, dPitch: orbit.pitch - limits.authoredPitch)
            result.setDistance(orbit.distance)
        }
        return result
    }
}
