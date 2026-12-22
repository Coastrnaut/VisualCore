// PolarWaveglassGolden — feature R03-G09-09 T-R03G0909-021 (agent C) (FR-R03G0909-004 … 006; SC-R03G0909-003;
// research D4; data-model.md §Golden frames; contract
// specs/r03-g09-09-unit-integration-simulator-and-shad/contracts/regression.md). The fixed golden set of Polar
// Waveglass frames: one level per band (pw-001, pw-021, pw-041, pw-061, pw-081) at each quality tier 0 … 3,
// level-major, keyed "pw-001-t0" … "pw-081-t3", then the hero frame "hero" (pw-100 at tier 0); 21 frames, each at
// beat 0 and 256 × 256 pixels, every level drawn at its stored target setting with its palette, the lit drawing
// without glow, clues off, no highlight, no celebration call and the R03-G09-05 framing. The frames are the shared
// `GoldenFrame` of VisualCoreExperience built by `GoldenFrameSet.frames(levels:tiers:heroLevel:tick:size:)`; the
// shared field `tick` carries the beat. Fixed data only; no clock, no random source.

import VisualCoreExperience

/// The golden set of Polar Waveglass frames (see the file header).
///
/// Cost: O(1) per read after the first. Deterministic.
public enum PolarGolden {
    /// The key of the hero frame: "hero" (``GoldenFrameSet/heroKey``).
    public static let heroKey: String = GoldenFrameSet.heroKey
    /// The catalog id of the hero frame's level: "pw-100".
    public static let heroLevel: String = "pw-100"
    /// The levels drawn at every tier, one per band, in order.
    public static let levels: [String] = ["pw-001", "pw-021", "pw-041", "pw-061", "pw-081"]
    /// The number of quality tiers drawn per level: 4 (`WaveglassLookTable.standard`'s tiers 0 … 3).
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
