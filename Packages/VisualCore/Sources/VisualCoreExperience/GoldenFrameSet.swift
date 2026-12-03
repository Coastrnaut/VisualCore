// GoldenFrameSet — feature R03-G02-09 T-R03G0209-003 (agent A) (FR-R03G0209-004, 012; data-model.md §GoldenFrame;
// contract specs/r03-g02-09-unit-integration-simulator-and-shad/contracts/regression.md). The golden set of frames a
// game's rendering regression draws and pins, lifted from Harmonic Helix: each chosen level at every quality tier,
// level-major, keyed "<level>-t<tier>", then one hero frame keyed "hero" at tier 0; every frame at one tick and one
// square size. Fixed data only; no clock, no random source.

/// One frame of a golden set: its manifest key, the catalog level, the quality tier, the tick and the size.
///
/// Range: `tier` 0 ..< the game's tier count, `size` in pixels (square). Cost: O(1). Deterministic.
public struct GoldenFrame: Sendable, Equatable {
    /// The manifest key: "<level>-t<tier>" (for example "rc-041-t2") or ``GoldenFrameSet/heroKey``.
    public let key: String
    /// The catalog id of the level the frame draws.
    public let level: String
    /// The quality tier the frame is drawn at, counted from 0.
    public let tier: Int
    /// The animation tick the frame is drawn at.
    public let tick: Int
    /// The width and height of the frame in pixels.
    public let size: Int

    /// A frame of the given values; values are not checked. Cost: O(1).
    public init(key: String, level: String, tier: Int, tick: Int, size: Int) {
        self.key = key
        self.level = level
        self.tier = tier
        self.tick = tick
        self.size = size
    }
}

/// Builds golden frame sets (see the file header).
public enum GoldenFrameSet {
    /// The key of the hero frame: "hero".
    public static let heroKey: String = "hero"

    /// The manifest key of `level` at `tier`: level + "-t" + tier, for example "hh-041-t2". Cost: O(length).
    /// Deterministic.
    public static func key(level: String, tier: Int) -> String {
        level + "-t" + String(tier)
    }

    /// The frames in manifest order: each level of `levels` at tiers 0 ..< `tiers` (level-major), then the hero frame
    /// (``heroKey``, `heroLevel`, tier 0); `levels.count × max(tiers, 0) + 1` frames, all at `tick` and `size`. An
    /// empty `levels` (or `tiers` ≤ 0) gives only the hero frame. Values are not checked.
    ///
    /// Cost: O(levels × tiers). Deterministic.
    public static func frames(levels: [String], tiers: Int, heroLevel: String, tick: Int, size: Int) -> [GoldenFrame] {
        var result: [GoldenFrame] = []
        let tierCount: Int = max(tiers, 0)
        result.reserveCapacity(levels.count * tierCount + 1)
        for level in levels {
            for tier in 0..<tierCount {
                result.append(GoldenFrame(key: key(level: level, tier: tier), level: level, tier: tier,
                                          tick: tick, size: size))
            }
        }
        result.append(GoldenFrame(key: heroKey, level: heroLevel, tier: 0, tick: tick, size: size))
        return result
    }
}
