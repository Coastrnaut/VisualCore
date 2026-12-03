// HelixQualityGovernor — feature R03-G01-05 T-R03G0105-012 (agent A) (FR-R03G0105-007; data-model.md
// §HelixQualityGovernor; research D5; spec clarification 3; contract
// specs/r03-g01-05-glsl-lighting-and-post-processing-v/contracts/look.md). A pure counter machine that picks the look
// tier from frame intervals: one tier down (lower quality) after 30 consecutive frames over budget, one tier up after
// 120 consecutive frames under 0.7 × budget, never within 30 frames of the last change, clamped to 0 … 3. Non-finite
// and negative intervals are ignored. The state is not persisted; nothing here reads a clock.

/// The adaptive quality governor of the lit drawing (research D5).
///
/// Range: `tier` 0 … 3 (0 is the richest); `budget` finite and > 0 seconds. Cost: O(1) per frame, no allocation.
/// Deterministic: equal traces give equal tiers.
public struct HelixQualityGovernor: Sendable, Equatable {
    /// Consecutive over-budget frames before the tier goes down (quality lower): 30.
    public static let downAfter: Int = 30
    /// Consecutive fast frames before the tier goes up (quality higher): 120.
    public static let upAfter: Int = 120
    /// Frames after a change during which no further change happens: 30.
    public static let cooldown: Int = 30
    /// A frame counts as fast when its interval is below this fraction of the budget: 0.7.
    public static let fastFraction: Double = 0.7

    /// The current tier, 0 … 3 (tier + 1 is lower quality).
    public private(set) var tier: Int
    /// The frame budget in seconds (default 1/60).
    public let budget: Double
    /// Consecutive frames with an interval above the budget.
    public private(set) var slowRun: Int = 0
    /// Consecutive frames with an interval below `fastFraction` × budget.
    public private(set) var fastRun: Int = 0
    /// Counted frames since the last change (or since the start).
    public private(set) var sinceChange: Int = 0

    /// A governor starting at `tier` with a frame budget of `budget` seconds.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field: "budget", value:)` for a budget that is not finite
    ///   or not above 0. Order: tier, budget.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, budget: Double = 1.0 / 60.0) throws(HarmonicHelixLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        guard budget.isFinite, budget > 0 else { throw .range(field: "budget", value: budget) }
        self.tier = tier
        self.budget = budget
    }

    /// Handles one frame interval and returns the tier after it.
    ///
    /// A non-finite or negative `delta` is ignored (no counter changes). An interval above the budget extends the
    /// slow run, one below 0.7 × budget the fast run, and one in between resets both. From 30 counted frames after
    /// the last change, a slow run of 30 lowers the quality (tier + 1, at most 3) and a fast run of 120 raises it
    /// (tier − 1, at least 0); a change resets both runs and the frame count.
    /// Cost: O(1). Deterministic.
    @discardableResult
    public mutating func step(delta: Double) -> Int {
        guard delta.isFinite, delta >= 0 else { return tier }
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
        guard sinceChange >= Self.cooldown else { return tier }
        var next: Int = tier
        if slowRun >= Self.downAfter, tier < 3 {
            next = tier + 1
        } else if fastRun >= Self.upAfter, tier > 0 {
            next = tier - 1
        }
        if next != tier {
            tier = next
            slowRun = 0
            fastRun = 0
            sinceChange = 0
        }
        return tier
    }
}
