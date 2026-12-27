// SphereFramer — feature R03-G06-06 T-R03G0606-036 (agent P1) (converge round 1; research D8; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The sphere-framing state
// Gradient Locksmith, Harmonic Archipelago and Color Alchemy Spires each kept as a copy: the bounding centre and
// radius of the first snapshot, the adapted aspect the orbit was framed for, the first orbit for the view's aspect
// and the body of their `reframe(viewport:)`, built on `SphereFraming.adaptedAspect` and `SphereFraming.reframed`.
//
// A re-frame happens only between touches: with a pointer down it does nothing, so a resize during a gesture loses or
// doubles nothing (Harmonic Archipelago's copy lacked this guard; adopting the shared body adds it). A viewport that is
// not finite or has no height changes nothing; an aspect that adapts to the value already framed is a no-op, so
// landscape transcripts never move. Pure value state: no clock, no randomness, no UIKit.
//
// R03-G23-06 T-R03G2306-008 (research D1): the framer carries the authored `SphereView`, because a session's re-frame
// only hands over the framer.
import VisualCoreMath

/// The framing of a scene's orbit by the first snapshot's bounding sphere, re-framed on a new view aspect (see the
/// file header).
///
/// Range: any centre and radius (sanitized as `SphereFraming` documents). Cost: O(1). Deterministic.
public struct SphereFramer: Sendable, Equatable {
    /// The bounding centre of the first snapshot: the orbit's target.
    ///
    /// Range: as given. Cost: O(1) to read. Deterministic.
    public let centre: Vec3
    /// The bounding radius of the first snapshot: the drawing camera's near and far planes come from it.
    ///
    /// Range: as given. Cost: O(1) to read. Deterministic.
    public let radius: Double
    /// The authored direction and pitch range of every orbit this framer makes.
    ///
    /// Range: as `SphereView` documents. Cost: O(1) to read. Deterministic.
    public let view: SphereView
    /// The orbit framed at creation: over `SphereFraming.orbitLimits(centre:radius:aspect:view:)` for the given aspect,
    /// at its authored view.
    ///
    /// Range: always within its limits. Cost: O(1) to read. Deterministic.
    public let initialOrbit: BoundedOrbit
    /// The view aspect the orbit limits are framed for: `SphereFraming.adaptedAspect`'s value, or nil for an aspect
    /// of 1 or wider, or one that is not finite or not positive (the authored camera).
    ///
    /// Range: nil or 0.25 … < 1. Cost: O(1) to read. Deterministic.
    public private(set) var framedAspect: Double?

    /// A framer for the sphere (`centre`, `radius`) in a view of aspect `aspect` (width ÷ height): ``initialOrbit``
    /// is the authored orbit of `SphereFraming.orbitLimits(centre:radius:aspect:view:)`; for the default 1, or any
    /// aspect of 1 or wider, the authored limits. Without a `view` it looks as every game did before.
    ///
    /// Range: any input; an aspect that is not finite or not positive frames as 1. Cost: O(1). Deterministic.
    public init(centre: Vec3, radius: Double, aspect: Double = 1, view: SphereView = .standard) {
        self.centre = centre
        self.radius = radius
        self.view = view
        self.framedAspect = SphereFraming.adaptedAspect(aspect)
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: centre, radius: radius, aspect: aspect, view: view)
        self.initialOrbit = BoundedOrbit(limits: limits)
    }

    /// The drawing and picking camera of `orbit`: `SphereFraming.camera(orbit:radius:)` with ``radius``.
    ///
    /// Range: any orbit. Cost: O(1). Deterministic.
    public func camera(orbit: BoundedOrbit) -> OrbitCamera {
        SphereFraming.camera(orbit: orbit, radius: radius)
    }

    /// The orbit re-framed for the aspect of `viewport`, or nil when nothing changes. Nil while `pointersDown` (only
    /// between touches), for a viewport that is not finite or has no height, and when the adapted aspect equals
    /// ``framedAspect``. Otherwise ``framedAspect`` becomes the new adapted aspect and the result is
    /// `SphereFraming.reframed(orbit, centre:radius:aspect:view:)`: an orbit at its authored view moves to the new
    /// first view, a moved orbit keeps its offsets and distance, clamped. The caller rebuilds its gesture over the
    /// result.
    ///
    /// Range: any orbit and viewport. Cost: O(1). Deterministic.
    public mutating func reframe(_ orbit: BoundedOrbit, viewport: Vec2, pointersDown: Bool) -> BoundedOrbit? {
        guard !pointersDown, viewport.x.isFinite, viewport.y.isFinite, viewport.y > 0 else { return nil }
        let aspect: Double = viewport.x / viewport.y
        let adapted: Double? = SphereFraming.adaptedAspect(aspect)
        guard adapted != framedAspect else { return nil }
        let result: BoundedOrbit = SphereFraming.reframed(orbit, centre: centre, radius: radius, aspect: aspect,
                                                            view: view)
        framedAspect = adapted
        return result
    }
}
