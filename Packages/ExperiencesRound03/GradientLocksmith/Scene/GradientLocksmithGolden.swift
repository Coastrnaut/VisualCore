// GradientLocksmithGolden — feature R03-G06-09 T-R03G0609-010 (agent B) (FR-R03G0609-004 … 006; SC-R03G0609-003;
// data-model.md §Golden frames; contract specs/r03-g06-09-unit-integration-simulator-and-shad/contracts/regression.md).
// The fixed golden set of Gradient Locksmith frames: one level per band (gl-001, gl-021, gl-041, gl-061, gl-081) at
// each quality tier 0 … 3, level-major, keyed "gl-001-t0" … "gl-081-t3", then the hero frame "hero" (gl-100 at tier
// 0); 21 frames, each at beat 0 and 256 × 256 pixels, every level drawn at its stored target offsets with clues off,
// no highlight and no celebration. The frames are the shared `GoldenFrame` of VisualCoreExperience built by
// `GoldenFrameSet.frames(levels:tiers:heroLevel:tick:size:)`; the shared field `tick` carries the beat. Fixed data
// only; no clock, no random source.

import VisualCoreExperience

/// The golden set of Gradient Locksmith frames (see the file header).
///
/// Cost: O(1) per read after the first. Deterministic.
public enum LockGolden {
    /// The key of the hero frame: "hero" (``GoldenFrameSet/heroKey``).
    public static let heroKey: String = GoldenFrameSet.heroKey
    /// The catalog id of the hero frame's level: "gl-100".
    public static let heroLevel: String = "gl-100"
    /// The levels drawn at every tier, one per band, in order.
    public static let levels: [String] = ["gl-001", "gl-021", "gl-041", "gl-061", "gl-081"]
    /// The number of quality tiers drawn per level: 4 (`LockLookTable.standard`'s tiers 0 … 3).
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
