// ClockSceneFraming — feature R03-G02-04 T-R03G0204-011 (agent A) (SC-R03G0204-006; clarification 4; research D6;
// contract specs/r03-g02-04-procedural-geometry-scene-compiler/contracts/scene.md). The fixed camera of the stills:
// the bounding sphere of every part position (centre of the axis-aligned box, radius the largest distance from that
// centre) seen by an orbit camera at yaw 0.6 and pitch 0.35 rad, 2.2 radii from the centre, with the default field of
// view π/3. A sphere of radius r at 2.2 r subtends asin(1 / 2.2) ≈ 27° < 30°, so the whole scene is in view. The near
// and far planes bracket the sphere: near 0.5 r (the nearest surface is 1.2 r away), far 4 r (the farthest 3.2 r).
//
// R03-G02-06 T-R03G0206-006 (lead) (research D6): the framing arithmetic lives in the shared `SphereFraming`
// (VisualCoreScenes), which Harmonic Helix uses too; this file only measures the bounds and adds the bounded orbit
// of the interaction (yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r; drawing camera near 0.25 r, far
// distance + 2 r).
import VisualCoreMath
import VisualCoreScenes

/// The fixed framing of a scene snapshot (see the file header). Pure and deterministic.
public enum ClockSceneFraming {
    /// The orbit yaw of the stills, radians: 0.6 (`SphereFraming.yaw`).
    static let yaw: Double = SphereFraming.yaw
    /// The orbit pitch of the stills, radians: 0.35 (`SphereFraming.pitch`).
    static let pitch: Double = SphereFraming.pitch
    /// The eye distance in bounding radii: 2.2 (`SphereFraming.distanceFactor`).
    static let distanceFactor: Double = SphereFraming.distanceFactor
    /// The smallest radius used for the camera, world units (`SphereFraming.minimumRadius`, 0.01), so an empty or
    /// point-like scene still gets a valid camera.
    static let minimumRadius: Double = SphereFraming.minimumRadius

    /// The bounding sphere of every part position: the centre of their axis-aligned box and the largest distance
    /// from it.
    ///
    /// Range: any snapshot; a snapshot without positions gives (0, 0, 0) and radius 0. Cost: O(vertices), two passes.
    /// Deterministic.
    public static func bounds(_ snapshot: ClockSceneSnapshot) -> (centre: Vec3, radius: Double) {
        var low: Vec3? = nil
        var high: Vec3? = nil
        for part in snapshot.parts {
            for p in part.mesh.positions {
                if let l = low, let h = high {
                    low = Vec3(min(l.x, p.x), min(l.y, p.y), min(l.z, p.z))
                    high = Vec3(max(h.x, p.x), max(h.y, p.y), max(h.z, p.z))
                } else {
                    low = p
                    high = p
                }
            }
        }
        guard let l = low, let h = high else { return (Vec3.zero, 0) }
        let centre: Vec3 = (l + h) * 0.5
        var radius: Double = 0
        for part in snapshot.parts {
            for p in part.mesh.positions { radius = max(radius, (p - centre).length) }
        }
        return (centre, radius)
    }

    /// The camera of the stills: target the bounds centre, distance 2.2 × the bounds radius, yaw 0.6, pitch 0.35,
    /// field of view π/3, near 0.5 × radius and far 4 × radius (radius at least 0.01).
    ///
    /// Range: any snapshot. Cost: O(vertices) for the bounds. Deterministic.
    public static func camera(_ snapshot: ClockSceneSnapshot) -> OrbitCamera {
        let sphere: (centre: Vec3, radius: Double) = bounds(snapshot)
        return SphereFraming.authoredCamera(centre: sphere.centre, radius: sphere.radius)
    }

    /// The bounded orbit of the interaction (R03-G02-06 research D6): `SphereFraming.orbitLimits` over the bounds
    /// sphere: target the bounds centre; the authored view of ``camera(_:)``; yaw 0.6 ± π, pitch −1.2 … 1.2, distance
    /// 1.2 r … 4 r; field of view π/3.
    ///
    /// Range: any snapshot; the limits always validate. Cost: O(vertices) for the bounds. Deterministic.
    public static func orbitLimits(_ snapshot: ClockSceneSnapshot) -> OrbitLimits {
        let sphere: (centre: Vec3, radius: Double) = bounds(snapshot)
        return SphereFraming.orbitLimits(centre: sphere.centre, radius: sphere.radius)
    }

    /// The drawing camera of an orbit over `snapshot`: `SphereFraming.camera(orbit:radius:)` with the bounds radius
    /// (near 0.25 r, far distance + 2 r, so nothing is clipped at any allowed distance).
    ///
    /// Range: any snapshot and an orbit from ``orbitLimits(_:)``. Cost: O(vertices) for the bounds. Deterministic.
    public static func camera(_ snapshot: ClockSceneSnapshot, orbit: BoundedOrbit) -> OrbitCamera {
        SphereFraming.camera(orbit: orbit, radius: bounds(snapshot).radius)
    }
}
