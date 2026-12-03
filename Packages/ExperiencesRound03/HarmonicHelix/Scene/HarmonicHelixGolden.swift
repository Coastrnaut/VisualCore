// HarmonicHelixGolden — feature R03-G01-09 T-R03G0109-007 (agent A) (FR-R03G0109-004 … 006; SC-R03G0109-003;
// clarification 1; data-model.md §HelixGoldenFrame; contract
// specs/r03-g01-09-unit-integration-simulator-and-shad/contracts/regression.md). The fixed golden set of Harmonic
// Helix frames: one level per band (hh-001, hh-021, hh-041, hh-061, hh-081) at each quality tier 0 … 3, level-major,
// keyed "hh-001-t0" … "hh-081-t3", then the hero frame "hero" (hh-100 at tier 0); 21 frames, each at spin tick 0 and
// 256 × 256 pixels, every level drawn at its witness target. Fixed data only; no clock, no random source.
// R03-G02-09 T-R03G0209-007: the keys and the order come from the shared `GoldenFrameSet` of VisualCoreExperience
// (`frames(levels:tiers:heroLevel:tick:size:)`, the tick read as the spin tick, and `heroKey`); the frames, keys and
// this file's public API are unchanged.

import VisualCoreExperience

/// One frame of the golden set: its manifest key, the catalog level, the quality tier, the spin tick and the size.
///
/// Range: `tier` 0 … 3, `spin` 0, `size` 256 (square, in pixels). Cost: O(1). Deterministic.
public struct HelixGoldenFrame: Sendable, Equatable {
    /// The manifest key: "<level>-t<tier>" (for example "hh-041-t2") or ``HelixGolden/heroKey``.
    public let key: String
    /// The catalog id of the level drawn at its witness target ("hh-001" … "hh-100").
    public let level: String
    /// The quality tier, 0 … 3 (`HelixLookTable.standard.tiers[tier]`).
    public let tier: Int
    /// The spin tick the frame is drawn at: 0.
    public let spin: Int
    /// The width and height of the frame in pixels: 256.
    public let size: Int

    /// A frame of the given values; values are not checked. Cost: O(1).
    public init(key: String, level: String, tier: Int, spin: Int, size: Int) {
        self.key = key
        self.level = level
        self.tier = tier
        self.spin = spin
        self.size = size
    }
}

/// The golden set of Harmonic Helix frames (see the file header).
public enum HelixGolden {
    /// The key of the hero frame: "hero" (``GoldenFrameSet/heroKey``).
    public static let heroKey: String = GoldenFrameSet.heroKey
    /// The catalog id of the hero frame's level: "hh-100".
    public static let heroLevel: String = "hh-100"
    /// The levels drawn at every tier, one per band, in order.
    public static let levels: [String] = ["hh-001", "hh-021", "hh-041", "hh-061", "hh-081"]
    /// The number of quality tiers drawn per level: 4.
    public static let tiers: Int = 4
    /// The frame size in pixels: 256.
    public static let size: Int = 256
    /// The spin tick of every frame: 0.
    public static let spin: Int = 0

    /// The 21 frames in manifest order: each level of ``levels`` at tiers 0 … 3 (level-major), then the hero frame;
    /// built from ``GoldenFrameSet/frames(levels:tiers:heroLevel:tick:size:)`` with ``spin`` as the tick.
    /// Cost: O(1) after the first read. Deterministic.
    public static let frames: [HelixGoldenFrame] = {
        let shared: [GoldenFrame] = GoldenFrameSet.frames(levels: levels, tiers: tiers, heroLevel: heroLevel,
                                                          tick: spin, size: size)
        var result: [HelixGoldenFrame] = []
        result.reserveCapacity(shared.count)
        for frame in shared {
            result.append(HelixGoldenFrame(key: frame.key, level: frame.level, tier: frame.tier, spin: frame.tick,
                                           size: frame.size))
        }
        return result
    }()
}
