// LitEffectSlot+Frame — feature R03-G07-10 (T-R03G0710-002, FR-R03G0710-012, research R2 lift B1; contracts/api.md
// §B1). The per-frame lit-effect steps that Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago and Prism
// Symphony each wrote out in their `draw`, lifted as five small steps of the shared `LitEffectSlot`: the level drop
// (`dropIfLevelChanged`), the mesh update (`syncMesh`), the tier look (`syncTier`), the camera (`syncOrbit`) and the
// render that notes the frame and reports a fallback flip (`renderNoting`). The steps are called where the copied
// lines stood, in each game's order; the game's own uniform calls stay in the game between `syncOrbit` and
// `renderNoting`, which is why the lift is five steps rather than one call. Each step does exactly what the copied
// lines did, with the same comparisons and the same stores, and adds no GL call: a game that adopts them draws the
// same frames. A render that throws rethrows before the frame is noted and before the flip is reported, as the copied
// lines did.
import VisualCoreScenes

extension LitEffectSlot {
    /// Tears the slot down and clears `drawn` when an effect exists for another level; true when it did.
    ///
    /// `drawn` is the game's id of the level the effect was made for (a lit drawing is bound to one level). With an
    /// effect and `drawn != levelID` this calls ``teardown(_:)`` on `context`, sets `drawn` to nil and returns true;
    /// otherwise it changes nothing and returns false (no effect, or the same level). A game that forgets more state on
    /// a level change does so after a true result. Cost: O(1) plus the scene's teardown when it drops.
    @discardableResult
    public func dropIfLevelChanged(_ levelID: String, drawn: inout String?, context: RenderContext) -> Bool {
        guard effect != nil, drawn != levelID else { return false }
        teardown(context)
        drawn = nil
        return true
    }

    /// Calls `update` when `meshChanged(drawnKey, key)`, then stores `key` as `drawnKey`.
    ///
    /// `update` receives the lit drawing (``drawing``) and is not called without one; the key is stored either way.
    /// `meshChanged` compares the held key with the new one (the games compare their keys' `meshKey`). Cost: O(1)
    /// plus `meshChanged` and, when called, `update`.
    public func syncMesh(_ key: Key?, meshChanged: (Key?, Key?) -> Bool, update: (Lit) -> Void) {
        if meshChanged(drawnKey, key), let lit = drawing {
            update(lit)
        }
        drawnKey = key
    }

    /// Calls `apply` with the effect scene and stores `tier` when it differs from `drawnTier`.
    ///
    /// Without an effect scene nothing is applied or stored. Cost: O(1) plus, when called, `apply`.
    public func syncTier(_ tier: Int, apply: (Scene) -> Void) {
        guard drawnTier != tier, let effect else { return }
        apply(effect)
        drawnTier = tier
    }

    /// Calls `camera` with the drawing and stores `orbit` when it is non-nil and differs from `drawnOrbit`.
    ///
    /// A nil orbit (no canvas yet) and an unchanged orbit leave the camera and ``drawnOrbit`` as they are; without a
    /// lit drawing nothing is called or stored. Cost: O(1) plus, when called, `camera`.
    public func syncOrbit(_ orbit: BoundedOrbit?, camera: (Lit) -> Void) {
        guard let orbit, drawnOrbit != orbit, let lit = drawing else { return }
        camera(lit)
        drawnOrbit = orbit
    }

    /// Renders `scene`, notes the frame (`noteRendered`) and calls `fallbackFlipped` when the lit drawing's
    /// fallback state changed during the render.
    ///
    /// The fallback state is whether `lit.fallbackReason` is non-nil, read before and after the render. A render that
    /// throws rethrows at once: the frame is not noted and `fallbackFlipped` is not called (the copied lines' order).
    /// Cost: the scene's render plus O(1) and, when called, `fallbackFlipped`.
    public func renderNoting(_ scene: Scene, lit: Lit, context: RenderContext, frame: FrameInfo,
                             fallbackFlipped: () -> Void) throws {
        let fellBack: Bool = lit.fallbackReason != nil
        try scene.render(context, frame: frame)
        noteRendered(lit)
        if fellBack != (lit.fallbackReason != nil) { fallbackFlipped() }
    }
}
