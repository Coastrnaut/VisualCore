// RippleClockworkGolden — feature R03-G02-09 T-R03G0209-012 (agent G) (FR-R03G0209-004, 005; SC-R03G0209-003;
// clarification 1; data-model.md §GoldenFrame; contract
// specs/r03-g02-09-unit-integration-simulator-and-shad/contracts/regression.md). The fixed golden set of Ripple
// Clockwork frames: one level per band (rc-001, rc-021, rc-041, rc-061, rc-081) at each quality tier 0 … 3,
// level-major, keyed "rc-001-t0" … "rc-081-t3", then the hero frame "hero" (rc-100 at tier 0); 21 frames, each at
// tick 0 and 256 × 256 pixels, built by the shared `GoldenFrameSet`. Fixed data only; no clock, no random source.
import VisualCoreExperience

/// The golden set of Ripple Clockwork frames (see the file header).
///
/// Cost: O(1) per read after the first. Deterministic.
public enum ClockGolden {
    /// The catalog ids of the golden levels, one per band, in manifest order.
    public static let levels: [String] = ["rc-001", "rc-021", "rc-041", "rc-061", "rc-081"]
    /// The catalog id of the hero frame's level: "rc-100".
    public static let heroLevel: String = "rc-100"
    /// The number of quality tiers drawn per level: 4 (`ClockLookTable.standard.tiers.count`).
    public static let tiers: Int = 4
    /// The animation tick of every frame: 0.
    public static let tick: Int = 0
    /// The frame size in pixels: 256 (square).
    public static let size: Int = 256

    /// The 21 frames in manifest order: each level of ``levels`` at tiers 0 … 3 (level-major), then the hero frame
    /// (key `GoldenFrameSet.heroKey` "hero", ``heroLevel``, tier 0). Cost: O(levels × tiers) once. Deterministic.
    public static let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: levels, tiers: tiers,
                                                                    heroLevel: heroLevel, tick: tick, size: size)
}
