// TwistControlSession+Reframe — feature R03-G08-06 T-R03G0806-004 (agent A) (research D8, lift M1; contract
// specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The re-frame step of a
// twist-control scene, which Bessel Fountain, Gradient Locksmith and Harmonic Archipelago each kept as a byte-equal
// copy in their `*Interaction.reframe(viewport:)`: ask the game's `SphereFramer` for the orbit of the new viewport
// (between touches only) and rebuild the gesture over it. Pure value state: no clock, no randomness, no UIKit.
import VisualCoreMath

extension TwistControlSession {
    /// Re-frames the session's orbit for `viewport`: `framer.reframe(orbit, viewport:, pointersDown:)` with
    /// `pointersDown` true while ``pointers`` is not empty; when the framer returns an orbit, the gesture is rebuilt
    /// over it (``rebuild(orbit:)``, same step travel); when it declines (a pointer down, a viewport that is not finite
    /// or has no height, or an adapted aspect equal to the framed one) nothing changes. The framer records the new
    /// framed aspect as ``SphereFramer/reframe(_:viewport:pointersDown:)`` does.
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(framer: inout SphereFramer, viewport: Vec2) {
        guard let orbit = framer.reframe(self.orbit, viewport: viewport, pointersDown: !pointers.isEmpty) else {
            return
        }
        rebuild(orbit: orbit)
    }
}
