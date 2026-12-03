// HelixSceneFraming — feature R03-G01-04 T-R03G0104-011 (agent A) (SC-R03G0104-006; clarification 4; research D5;
// contract specs/r03-g01-04-procedural-geometry-scene-compiler/contracts/scene.md). The fixed camera of the stills:
// the bounding sphere of every part position (centre of the axis-aligned box, radius the largest distance from that
// centre) seen by an orbit camera at yaw 0.6 and pitch 0.35 rad, 2.2 radii from the centre, with the default field of
// view π/3. A sphere of radius r at 2.2 r subtends asin(1 / 2.2) ≈ 27° < 30°, so the whole scene is in view. The near
// and far planes bracket the sphere: near 0.5 r (the nearest surface is 1.2 r away), far 4 r (the farthest 3.2 r).
import VisualCoreMath
import VisualCoreScenes

/// The fixed framing of a scene snapshot (see the file header). Pure and deterministic.
public enum HelixSceneFraming {
    /// The orbit yaw of the stills, radians: 0.6.
    static let yaw: Double = 0.6
    /// The orbit pitch of the stills, radians: 0.35.
    static let pitch: Double = 0.35
    /// The eye distance in bounding radii: 2.2.
    static let distanceFactor: Double = 2.2
    /// The smallest radius used for the camera, world units, so an empty or point-like scene still gets a valid
    /// camera.
    static let minimumRadius: Double = 0.01

    /// The bounding sphere of every part position: the centre of their axis-aligned box and the largest distance
    /// from it.
    ///
    /// Range: any snapshot; a snapshot without positions gives (0, 0, 0) and radius 0. Cost: O(vertices), two passes.
    /// Deterministic.
    public static func bounds(_ snapshot: HelixSceneSnapshot) -> (centre: Vec3, radius: Double) {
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
    public static func camera(_ snapshot: HelixSceneSnapshot) -> OrbitCamera {
        let sphere: (centre: Vec3, radius: Double) = bounds(snapshot)
        let radius: Double = max(sphere.radius, minimumRadius)
        return OrbitCamera(target: sphere.centre, distance: distanceFactor * radius, yaw: yaw, pitch: pitch,
                           fovY: Double.pi / 3, near: 0.5 * radius, far: 4 * radius)
    }

    /// The bounded orbit of R03-G01-06 (research D6): target the bounds centre; the authored view of
    /// ``camera(_:)`` (yaw 0.6, pitch 0.35, distance 2.2 r); yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r;
    /// field of view π/3 (r = the bounds radius, at least 0.01).
    ///
    /// Range: any snapshot; the limits always validate (the force-try cannot trap: every value is finite and the
    /// authored view lies inside its ranges). Cost: O(vertices) for the bounds. Deterministic.
    public static func orbitLimits(_ snapshot: HelixSceneSnapshot) -> OrbitLimits {
        let sphere: (centre: Vec3, radius: Double) = bounds(snapshot)
        let radius: Double = max(sphere.radius, minimumRadius)
        return try! OrbitLimits(yaw: (yaw - Double.pi)...(yaw + Double.pi), pitch: -1.2...1.2,
                                distance: (1.2 * radius)...(4 * radius), target: sphere.centre,
                                authoredYaw: yaw, authoredPitch: pitch, authoredDistance: distanceFactor * radius,
                                fovY: Double.pi / 3)
    }

    /// The drawing camera of an orbit over `snapshot`: the orbit's target, distance, yaw, pitch and field of view,
    /// with near 0.25 r and far distance + 2 r, so nothing is clipped at any allowed distance (research D6).
    ///
    /// Range: any snapshot and an orbit from ``orbitLimits(_:)``. Cost: O(vertices) for the bounds. Deterministic.
    public static func camera(_ snapshot: HelixSceneSnapshot, orbit: BoundedOrbit) -> OrbitCamera {
        let radius: Double = max(bounds(snapshot).radius, minimumRadius)
        return OrbitCamera(target: orbit.limits.target, distance: orbit.distance, yaw: orbit.yaw, pitch: orbit.pitch,
                           fovY: orbit.limits.fovY, near: 0.25 * radius, far: orbit.distance + 2 * radius)
    }
}
