// SceneHitSplit — feature R03-G07-06 T-R03G0706-004 (agent A) (research D8, lift L1; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The split of one picked
// part into an upper and a lower control by the world height of the hit, lifted from Harmonic Archipelago's crown and
// rock split (`HarmonicArchipelagoPicking.isCrown` and the fallback rule of its `target(at:…)`) so Bessel Fountain's
// mode and level dials do not copy it. A ray hit at or above the split height is the upper control; a hit that came
// from the screen fallback for mesh pickables has no meaningful height, so the game names its control. The comparison
// is Archipelago's plain `point.y >= height`: only y is read, the boundary counts as upper, a NaN y or height reads
// lower, and an infinite y or height compares as IEEE 754 says. Pure; no clock, no randomness, no UIKit.
import VisualCoreMath

/// The height split of one picked part into an upper and a lower control (see the file header).
///
/// Range: any input. Cost: O(1). Deterministic: pure functions of their arguments.
public enum SceneHitSplit {
    /// True when the world hit `point` lies at or above `height` (`point.y >= height`; the boundary counts as upper).
    ///
    /// Only `point.y` is read. A NaN y or a NaN height gives false; an infinite y or height compares as IEEE 754
    /// does (+∞ above any finite height is upper), which keeps Harmonic Archipelago's `isCrown` rule exactly.
    ///
    /// Range: any input. Cost: O(1). Deterministic.
    public static func isUpper(_ point: Vec3, at height: Double) -> Bool {
        point.y >= height
    }

    /// Whether a hit is the upper control: `fallbackUpper` when the hit came from the screen fallback for mesh
    /// pickables (`meshFallback`), else ``isUpper(_:at:)`` of `point` at `height`.
    ///
    /// - Parameters:
    ///   - point: The world hit point (ignored for a fallback hit).
    ///   - meshFallback: True when the pick came from the screen fallback (`ScenePicker.touchHit`'s `meshFallback`).
    ///   - height: The world split height.
    ///   - fallbackUpper: The game's control for a fallback hit (true: the upper one).
    /// - Returns: True for the upper control.
    /// - Complexity: O(1). Deterministic.
    public static func upper(point: Vec3, meshFallback: Bool, at height: Double, fallbackUpper: Bool) -> Bool {
        meshFallback ? fallbackUpper : isUpper(point, at: height)
    }
}
