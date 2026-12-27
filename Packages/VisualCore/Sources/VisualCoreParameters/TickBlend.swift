import VisualCoreMath

/// The present τ between tick `lower` and tick `lower + 1` at frame `frame` of `length`, the same value for a step
/// forward and for the mirrored frame of the step back.
///
/// Range: any `lower` below `Int.max`, 0 ≤ `frame` ≤ `length`, `length` ≥ 1 (checked by the initialiser). Cost: O(1).
/// Deterministic: no time and no state.
public struct TickBlend: Sendable, Equatable {
    /// The lower tick of the step.
    public let lower: Int
    /// The frame counted from the lower tick, 0 … `length` (a backward frame j is stored as `length` − j).
    public let frame: Int
    /// The number of frames of the step, ≥ 1.
    public let length: Int

    /// The blend of frame `frame` of `length` of the step from tick `start` to tick `end`.
    ///
    /// - Returns: nil unless `start` and `end` are adjacent, `length` ≥ 1 and 0 ≤ `frame` ≤ `length`; the caller then
    ///   cuts to `end`. Cost: O(1). Deterministic.
    public init?(from start: Int, to end: Int, frame: Int, length: Int) {
        let step: (partialValue: Int, overflow: Bool) = end.subtractingReportingOverflow(start)
        guard !step.overflow, step.partialValue == 1 || step.partialValue == -1 else { return nil }
        guard length >= 1, frame >= 0, frame <= length else { return nil }
        self.lower = min(start, end)
        self.frame = step.partialValue == 1 ? frame : length - frame
        self.length = length
    }

    /// The eased share of the step, `ease(frame ÷ length, .sine, .inOut)`: exactly 0 at the lower tick and exactly 1
    /// at the upper one, non-decreasing between. Cost: O(1). Deterministic.
    public var progress: Double { ease(Double(frame) / Double(length), .sine, .inOut) }

    /// The present τ = `lower` + `progress`, in `lower` … `lower` + 1. Cost: O(1). Deterministic.
    public var tau: Double { Double(lower) + progress }

    /// The tick the blend rests on: `lower` at frame 0, `lower` + 1 at frame `length`, nil between. Cost: O(1).
    public var restingTick: Int? { frame == 0 ? lower : (frame == length ? lower + 1 : nil) }
}

extension TickBlend {
    /// The part of a step's share that falls into the window `from` … `to`: clamp((share − from) ÷ (to − from), 0, 1).
    /// 0 up to `from`, 1 from `to` on, linear between; so one step can play several movements one after another.
    ///
    /// Range: any numbers. A non-finite input gives 0. An empty or reversed window (`to` ≤ `from`) is a cut: 1 when
    /// `share` ≥ `to`, else 0. Non-decreasing in `share` for a fixed window. Cost: O(1). Deterministic: the same
    /// inputs give the same bits.
    public static func windowShare(_ share: Double, from: Double, to: Double) -> Double {
        guard share.isFinite, from.isFinite, to.isFinite else { return 0 }
        guard to > from else { return share >= to ? 1 : 0 }
        return min(max((share - from) / (to - from), 0), 1)
    }
}
