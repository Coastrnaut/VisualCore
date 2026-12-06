// BesselFountainGolden — feature R03-G07-09 T-R03G0709-007 (agent B) (FR-R03G0709-004 … 006; SC-R03G0709-003;
// data-model.md §Golden frames; contract specs/r03-g07-09-unit-integration-simulator-and-shad/contracts/regression.md).
// The fixed golden set of Bessel Fountain frames: one level per band (bf-001, bf-021, bf-041, bf-061, bf-081) at
// each quality tier 0 … 3, level-major, keyed "bf-001-t0" … "bf-081-t3", then the hero frame "hero" (bf-100 at tier
// 0); 21 frames, each at beat 0 and 256 × 256 pixels, every level drawn at its stored target setting with clues off,
// no highlight and no celebration. The frames are the shared `GoldenFrame` of VisualCoreExperience built by
// `GoldenFrameSet.frames(levels:tiers:heroLevel:tick:size:)`; the shared field `tick` carries the beat. Fixed data
// only; no clock, no random source.

import VisualCoreExperience

/// The golden set of Bessel Fountain frames (see the file header).
///
/// Cost: O(1) per read after the first. Deterministic.
public enum FountainGolden {
    /// The key of the hero frame: "hero" (``GoldenFrameSet/heroKey``).
    public static let heroKey: String = GoldenFrameSet.heroKey
    /// The catalog id of the hero frame's level: "bf-100".
    public static let heroLevel: String = "bf-100"
    /// The levels drawn at every tier, one per band, in order.
    public static let levels: [String] = ["bf-001", "bf-021", "bf-041", "bf-061", "bf-081"]
    /// The number of quality tiers drawn per level: 4 (`FountainLookTable.standard`'s tiers 0 … 3).
    public static let tiers: Int = 4
    /// The beat every frame is drawn at: 0; the frames' shared `tick` field.
    public static let beat: Int = 0
    /// The frame size in pixels: 256 (square).
    public static let size: Int = 256

    /// The 21 frames in manifest order: each level of ``levels`` at tiers 0 … 3 (level-major), then the hero frame;
    /// built from ``GoldenFrameSet/frames(levels:tiers:heroLevel:tick:size:)`` with ``beat`` as the tick.
    ///
    /// Cost: O(levels × tiers) once, O(1) after the first read. Deterministic.
    public static let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: levels, tiers: tiers, heroLevel: heroLevel,
                                                                    tick: beat, size: size)
}
