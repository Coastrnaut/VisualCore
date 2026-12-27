// ColorVaultsGolden — feature R03-G16-09 T-R03G1609-017 (agent D) (FR-R03G1609-004; SC-R03G1609-003; data-model.md §4;
// contract specs/r03-g16-09-unit-integration-simulator-and-shad/contracts/regression.md §2). The golden set of Color
// Vaults frames as data: one level per band (cv-001, cv-021, cv-041, cv-061, cv-081) at each quality tier 0 … 3,
// level-major, keyed "cv-001-t0" … "cv-081-t3", then the hero frame "hero" (cv-100 at tier 0), 21 frames of
// 256 × 256 pixels drawn at the stored target; and the frame "start" (cv-081 at its start setting, tier 0,
// 1,024 × 1,024 pixels), the only one with a warning and dim beacons. Every frame stands at beat 0. The shared
// `GoldenFrameSet.problems` demands one size and the hero last, so it judges `solvedFrames` alone. The shared field
// `tick` carries the beat. Fixed data only; no clock, no random source.

import VisualCoreExperience

/// The golden set of Color Vaults frames as data: 21 solved frames and the unsolved frame `start`.
///
/// Cost: O(1) per read after the first. Deterministic.
public enum ColorVaultsGolden {
    /// The key of the hero frame: "hero" (``GoldenFrameSet/heroKey``). Cost: O(1).
    public static let heroKey: String = GoldenFrameSet.heroKey
    /// The hero frame's level: "cv-100". Cost: O(1).
    public static let heroLevel: String = "cv-100"
    /// The levels drawn at every tier, one per band: cv-001, cv-021, cv-041, cv-061, cv-081. Cost: O(1).
    public static let levels: [String] = ["cv-001", "cv-021", "cv-041", "cv-061", "cv-081"]
    /// The quality tiers drawn per level: 4 (the tiers of `VaultLookTable.standard`). Cost: O(1).
    public static let tiers: Int = 4
    /// The beat of every frame: 0 (the frames' shared `tick` field). Cost: O(1).
    public static let beat: Int = 0
    /// The edge of a solved frame in pixels: 256. Cost: O(1).
    public static let size: Int = 256
    /// The key of the unsolved frame: "start". Cost: O(1).
    public static let startKey: String = "start"
    /// The level of the unsolved frame: "cv-081". Cost: O(1).
    public static let startLevel: String = "cv-081"
    /// The edge of the unsolved frame in pixels: 1,024. Cost: O(1).
    public static let startSize: Int = 1_024

    /// The 21 solved frames, level-major, the hero last
    /// (``GoldenFrameSet/frames(levels:tiers:heroLevel:tick:size:)``). Cost: O(levels × tiers) once. Deterministic.
    public static let solvedFrames: [GoldenFrame] = GoldenFrameSet.frames(levels: levels, tiers: tiers,
                                                                          heroLevel: heroLevel, tick: beat, size: size)
    /// The frame `start`: ``startLevel`` at its start setting, tier 0, ``startSize`` pixels. Cost: O(1).
    /// Deterministic.
    public static let startFrame: GoldenFrame = GoldenFrame(key: startKey, level: startLevel, tier: 0, tick: beat,
                                                            size: startSize)
    /// The 22 frames in manifest order: ``solvedFrames``, then ``startFrame``. Cost: O(frames) once. Deterministic.
    public static let frames: [GoldenFrame] = solvedFrames + [startFrame]
}
