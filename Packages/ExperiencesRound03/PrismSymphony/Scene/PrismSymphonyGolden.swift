// PrismSymphonyGolden — feature R03-G03-09 T-R03G0309-013 (agent G) (FR-R03G0309-004; clarification 1; data-model.md
// §GoldenFrame; the shared `GoldenFrameSet`). The fixed golden set of Prism Symphony frames: one level per band
// (ps-001, ps-021, ps-041, ps-061, ps-081) at each quality tier 0 … 3, level-major, keyed "ps-001-t0" … "ps-081-t3",
// then the hero frame "hero" (ps-100 at tier 0); 21 frames, each at beat 0 and 256 × 256 pixels, drawn at the level's
// target settings. The Prism twin of Ripple Clockwork's `ClockGolden`. Fixed data only; no clock, no random source.
import VisualCoreExperience

/// The golden set of Prism Symphony frames (see the file header).
///
/// Cost: O(1) per read after the first. Deterministic.
public enum PrismGolden {
    /// The catalog ids of the golden levels, one per band, in manifest order.
    public static let levels: [String] = ["ps-001", "ps-021", "ps-041", "ps-061", "ps-081"]
    /// The catalog id of the hero frame's level: "ps-100".
    public static let heroLevel: String = "ps-100"
    /// The number of quality tiers drawn per level: 4 (`PrismLookTable.standard.tiers.count`).
    public static let tiers: Int = 4
    /// The beat every frame is drawn at: 0 (the shared frame's tick).
    public static let beat: Int = 0
    /// The frame size in pixels: 256 (square).
    public static let size: Int = 256

    /// The 21 frames in manifest order: each level of ``levels`` at tiers 0 … 3 (level-major), then the hero frame
    /// (key `GoldenFrameSet.heroKey` "hero", ``heroLevel``, tier 0); each frame's tick is ``beat``.
    /// Cost: O(levels × tiers) once. Deterministic.
    public static let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: levels, tiers: tiers,
                                                                    heroLevel: heroLevel, tick: beat, size: size)
}
