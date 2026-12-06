// ScenePicker+TouchPick — feature R03-G06-06 T-R03G0606-006 (agent B; research D8 lift L6; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The touch-down pick lifted from the five
// copies in Prism Symphony (`PrismSymphonyPicking.target`), Harmonic Archipelago (`HarmonicArchipelagoPicking.target`),
// Ripple Clockwork (`RippleClockworkPicking.target`), Harmonic Helix (`HarmonicHelixPicking.target`) and Color Alchemy
// Spires (`ColorAlchemySpiresPicking.pick`), so the next game does not copy it:
//   - a touch that is not finite, or a viewport that is not finite and positive, is a miss;
//   - the touch radius is raised to `ScenePicker.minimumTouchRadius` (22 points); a radius that is not finite is 22;
//   - the camera's view-projection for the viewport's aspect (w ÷ h) feeds
//     `pick(touch:viewport:viewProjection:among:touchRadius:)`; a refusal (it throws) is a miss;
//   - with no hit, and only when the caller gives an eligibility predicate and the touch lies inside the viewport
//     (both ends included), `nearestProjectedMesh` over the eligible mesh pickables within the same radius.
// The games keep their own classification of the hit id. Pure, deterministic `Double` arithmetic; no clock, no
// randomness, no GPU state.
import VisualCoreMath

extension ScenePicker {
    /// The pickable under a touch-down: the id and world point of the picker's hit, else (with `fallbackEligible`)
    /// of the nearest eligible projected mesh, else nil (the file header). A pick the picker refuses is a miss.
    ///
    /// Range: any input; nil for a non-finite touch, an invalid viewport, a refusal or a miss. Cost: one 4 × 4 inverse
    /// plus the picker's shape tests; the fallback adds one projection per eligible mesh vertex and O(triangles)
    /// 2-D distance tests. Deterministic.
    ///
    /// - Parameters:
    ///   - touch: The touch in screen points, origin top left.
    ///   - viewport: The view size in points (w × h).
    ///   - camera: The camera the scene is drawn with; its view-projection uses the aspect w ÷ h.
    ///   - pickables: The pickables of the scene.
    ///   - touchRadius: The touch radius in points, raised to ``minimumTouchRadius``; not finite → 22.
    ///   - fallbackEligible: The ids the mesh screen fallback may return; nil: no fallback.
    public static func touchPick(touch: Vec2, viewport: Vec2, camera: OrbitCamera, among pickables: [Pickable],
                                 touchRadius: Double, fallbackEligible: ((Int) -> Bool)?) -> (id: Int, point: Vec3)? {
        guard let hit = touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                 touchRadius: touchRadius, fallbackEligible: fallbackEligible) else { return nil }
        return (id: hit.id, point: hit.point)
    }

    /// ``touchPick(touch:viewport:camera:among:touchRadius:fallbackEligible:)`` with how the hit was found:
    /// `meshFallback` is true exactly when the picker found nothing and the mesh screen fallback supplied the hit
    /// (Harmonic Archipelago reads its crown flag differently for such a hit).
    ///
    /// Range: as ``touchPick(touch:viewport:camera:among:touchRadius:fallbackEligible:)``. Cost: the same.
    /// Deterministic.
    public static func touchHit(touch: Vec2, viewport: Vec2, camera: OrbitCamera, among pickables: [Pickable],
                                touchRadius: Double,
                                fallbackEligible: ((Int) -> Bool)?) -> (id: Int, point: Vec3, meshFallback: Bool)? {
        guard touch.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return nil }
        let radius: Double = touchRadius.isFinite ? max(touchRadius, minimumTouchRadius) : minimumTouchRadius
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        let result: PickResult?
        do throws(ScenePickError) {
            result = try pick(touch: touch, viewport: viewport, viewProjection: viewProjection, among: pickables,
                              touchRadius: radius)
        } catch {
            return nil
        }
        if let found = result { return (id: found.id, point: found.point, meshFallback: false) }
        guard let eligible = fallbackEligible else { return nil }
        guard touch.x >= 0, touch.x <= viewport.x, touch.y >= 0, touch.y <= viewport.y else { return nil }
        guard let near = nearestProjectedMesh(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                              among: pickables, radius: radius, eligible: eligible) else {
            return nil
        }
        return (id: near.id, point: near.point, meshFallback: true)
    }
}
