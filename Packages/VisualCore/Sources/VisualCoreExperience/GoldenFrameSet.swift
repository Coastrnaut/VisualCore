// GoldenFrameSet — feature R03-G02-09 T-R03G0209-003 (agent A) (FR-R03G0209-004, 012; data-model.md §GoldenFrame;
// contract specs/r03-g02-09-unit-integration-simulator-and-shad/contracts/regression.md). The golden set of frames a
// game's rendering regression draws and pins, lifted from Harmonic Helix: each chosen level at every quality tier,
// level-major, keyed "<level>-t<tier>", then one hero frame keyed "hero" at tier 0; every frame at one tick and one
// square size. Fixed data only; no clock, no random source.
//
// R03-G04-09 T-R03G0409-003 (agent A) (research D9, lift L4): `problems(_:levels:tiers:heroLevel:tick:size:
// catalogIDs:)`, the golden-set shape check Prism Symphony, Ripple Clockwork and Harmonic Helix each asserted inline
// (Golden tests P 82-131, R 186-235, H 177-223): the frame count, each frame's key, level, tier, tick and size in
// manifest order, unique keys, the hero frame last and every drawn level in the catalog, as named problem lines.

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

    /// The named problems of `frames` against the golden set ``frames(levels:tiers:heroLevel:tick:size:)`` builds
    /// from the same values, and against `catalogIDs` (the level ids of the game's catalog); empty exactly when
    /// `frames` equals that set and every level it draws is in the catalog. The problems, in this order:
    ///
    /// 1. `count <n>, expected <m>` when the frame count differs;
    /// 2. per position i (0-based) of the longer list: `frame <i>: missing <key>` (a frame too few),
    ///    `frame <i> <key>: extra` (a frame too many), `frame <i>: key <key>, expected <key>`, then
    ///    `frame <i> <key>: level <a>, expected <b>` and the same for `tier`, `tick` and `size`;
    /// 3. `key <key>: repeated` for each key held more than once, in order of first repeat;
    /// 4. `hero: not last` when the last frame's key is not ``heroKey`` (or there is no frame);
    /// 5. `level <id>: not in the catalog` for each level outside `catalogIDs`: the levels the frames draw in frame
    ///    order, then `levels` and `heroLevel`, each id once.
    ///
    /// A game's golden-set shape test becomes `#expect(GoldenFrameSet.problems(Golden.frames, levels: Golden.levels,
    /// tiers: Golden.tiers, heroLevel: Golden.heroLevel, tick: 0, size: 512, catalogIDs: ids).isEmpty)`, with its
    /// pinned values (count 21, first and twentieth keys) kept as plain expectations.
    ///
    /// Cost: O(f + e) for f frames and e expected frames, plus O(f²) key comparisons for the repeat check (f is 21 for
    /// the shipped games) and one set lookup per level. Pure and deterministic: equal inputs give equal lines.
    public static func problems(_ frames: [GoldenFrame], levels: [String], tiers: Int, heroLevel: String, tick: Int,
                                size: Int, catalogIDs: Set<String>) -> [String] {
        let expected: [GoldenFrame] = self.frames(levels: levels, tiers: tiers, heroLevel: heroLevel, tick: tick,
                                                  size: size)
        var result: [String] = []
        if frames.count != expected.count {
            result.append("count " + String(frames.count) + ", expected " + String(expected.count))
        }
        for index in 0..<max(frames.count, expected.count) {
            let position: String = "frame " + String(index)
            guard index < frames.count else {
                result.append(position + ": missing " + expected[index].key)
                continue
            }
            let frame: GoldenFrame = frames[index]
            let named: String = position + " " + frame.key
            guard index < expected.count else {
                result.append(named + ": extra")
                continue
            }
            let want: GoldenFrame = expected[index]
            if frame.key != want.key { result.append(position + ": key " + frame.key + ", expected " + want.key) }
            if frame.level != want.level {
                result.append(named + ": level " + frame.level + ", expected " + want.level)
            }
            let numbers: [(name: String, actual: Int, wanted: Int)] = [
                (name: "tier", actual: frame.tier, wanted: want.tier),
                (name: "tick", actual: frame.tick, wanted: want.tick),
                (name: "size", actual: frame.size, wanted: want.size)
            ]
            for number in numbers where number.actual != number.wanted {
                result.append(named + ": " + number.name + " " + String(number.actual) + ", expected "
                              + String(number.wanted))
            }
        }
        var seen: [String] = []
        var repeated: [String] = []
        for frame in frames {
            if seen.contains(frame.key) {
                if !repeated.contains(frame.key) { repeated.append(frame.key) }
            } else {
                seen.append(frame.key)
            }
        }
        for key in repeated { result.append("key " + key + ": repeated") }
        if frames.last?.key != heroKey { result.append("hero: not last") }
        var drawn: [String] = []
        for frame in frames where !drawn.contains(frame.level) { drawn.append(frame.level) }
        for level in levels + [heroLevel] where !drawn.contains(level) { drawn.append(level) }
        for level in drawn where !catalogIDs.contains(level) {
            result.append("level " + level + ": not in the catalog")
        }
        return result
    }
}
