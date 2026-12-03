// FrameTimeGovernor — feature R03-G02-05 T-R03G0205-003 (FR-R03G0205-008; data-model.md §FrameTimeGovernor;
// research D5; spec clarification 3; contract specs/r03-g02-05-glsl-lighting-and-post-processing-v/contracts/look.md).
// The shared frame-time quality governor: a pure counter machine that picks a quality level from frame intervals. One
// level down (lower quality) after 30 consecutive frames over budget, one level up after 120 consecutive frames under
// 0.7 × budget, never within 30 counted frames of the last change, clamped to 0 … levelCount − 1. Non-finite and
// negative intervals are ignored. It generalises the private Harmonic Helix governor (R03-G01-05) to any level count
// and composes with `QualityGovernor` (thermal state and Low Power Mode), which stays unchanged: a presenter takes
// the coarser of the two levels. Nothing here reads a clock; the caller passes the measured interval.

/// Why a frame-time governor could not be created; the associated value is the input given.
public enum FrameTimeGovernorError: Error, Sendable, Equatable {
    /// The level count is outside 1 … 8.
    case levelCount(Int)
    /// The starting level is outside 0 … levelCount − 1.
    case level(Int)
    /// The frame budget is not finite or not above 0 seconds.
    case budget(Double)
}

/// Chooses a quality level (0 = richest) from measured frame intervals.
///
/// Rule per counted frame (`step(delta:)`): an interval above `budget` extends the slow run and ends the fast run;
/// one below `fastFraction` × `budget` extends the fast run and ends the slow run; one in between ends both. From
/// `cooldown` counted frames after the last change (or the start), a slow run of `downAfter` lowers the quality
/// (level + 1, at most levelCount − 1), else a fast run of `upAfter` raises it (level − 1, at least 0). A change
/// resets the slow run, the fast run and the frame count.
///
/// Range: `levelCount` 1 … 8, `level` 0 … levelCount − 1, `budget` finite and > 0 seconds. Cost: O(1) per frame, no
/// allocation. Deterministic: equal traces give equal levels; the state is not persisted.
public struct FrameTimeGovernor: Sendable, Equatable {
    /// Consecutive over-budget frames before the level goes down (quality lower): 30.
    public static let downAfter: Int = 30
    /// Consecutive fast frames before the level goes up (quality higher): 120.
    public static let upAfter: Int = 120
    /// Counted frames after a change (or the start) before the next change may happen: 30.
    public static let cooldown: Int = 30
    /// A frame counts as fast when its interval is below this fraction of the budget: 0.7.
    public static let fastFraction: Double = 0.7

    /// The number of quality levels, 1 … 8.
    public let levelCount: Int
    /// The frame budget in seconds (default 1/60).
    public let budget: Double
    /// The current level, 0 … levelCount − 1 (level + 1 is lower quality).
    public private(set) var level: Int
    /// Consecutive counted frames with an interval above the budget.
    public private(set) var slowRun: Int = 0
    /// Consecutive counted frames with an interval below `fastFraction` × budget.
    public private(set) var fastRun: Int = 0
    /// Counted frames since the last change (or since the start).
    public private(set) var sinceChange: Int = 0

    /// A governor starting at `level` of `levelCount` levels with a frame budget of `budget` seconds.
    ///
    /// - Parameters:
    ///   - level: The starting level, 0 … levelCount − 1 (0 is the richest).
    ///   - levelCount: The number of levels, 1 … 8 (default 4).
    ///   - budget: The frame budget in seconds, finite and > 0 (default 1/60).
    /// - Throws: `.levelCount`, `.level` or `.budget` for an input outside its range, checked in that order.
    /// - Complexity: O(1). Deterministic.
    public init(level: Int, levelCount: Int = 4, budget: Double = 1.0 / 60.0) throws(FrameTimeGovernorError) {
        guard levelCount >= 1, levelCount <= 8 else { throw .levelCount(levelCount) }
        guard level >= 0, level < levelCount else { throw .level(level) }
        guard budget.isFinite, budget > 0 else { throw .budget(budget) }
        self.levelCount = levelCount
        self.level = level
        self.budget = budget
    }

    /// Handles one frame interval and returns the level after it.
    ///
    /// A non-finite or negative `delta` is ignored (no counter changes). Otherwise the runs are updated, the frame
    /// is counted and, from `cooldown` counted frames after the last change, the level steps down after
    /// `downAfter` slow frames or up after `upAfter` fast frames; a change resets the three counters.
    ///
    /// - Parameter delta: The measured frame interval in seconds.
    /// - Returns: The level in force after this frame, 0 … levelCount − 1.
    /// - Complexity: O(1). Deterministic.
    @discardableResult
    public mutating func step(delta: Double) -> Int {
        guard delta.isFinite, delta >= 0 else { return level }
        if delta > budget {
            slowRun += 1
            fastRun = 0
        } else if delta < Self.fastFraction * budget {
            fastRun += 1
            slowRun = 0
        } else {
            slowRun = 0
            fastRun = 0
        }
        sinceChange += 1
        guard sinceChange >= Self.cooldown else { return level }
        var next: Int = level
        if slowRun >= Self.downAfter, level < levelCount - 1 {
            next = level + 1
        } else if fastRun >= Self.upAfter, level > 0 {
            next = level - 1
        }
        if next != level {
            level = next
            slowRun = 0
            fastRun = 0
            sinceChange = 0
        }
        return level
    }
}
