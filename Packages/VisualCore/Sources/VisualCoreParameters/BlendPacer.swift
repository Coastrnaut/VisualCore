// BlendPacer: feature R03-G23-06 T-R03G2306-010 (research D3; contract
// specs/r03-g23-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreParameters). `DrawnStatePacer`
// spaces changes that are cuts. A picture that can also blend from one state to the next needs two gaps, because a
// blend may swing a region of the picture more than once, and a blend that has begun is played to its end. The caller
// asks once per drawn frame and says what it wants now; its `next` says which picture comes first on the way there and
// whether that change may blend. Pure value code: no clock, no randomness, no UIKit, no import.

/// What to draw on one frame.
///
/// Range: any equatable picture. Cost: O(1). Deterministic.
public enum BlendPaint<Picture: Equatable & Sendable>: Equatable, Sendable {
    /// Keep the picture that is shown.
    case hold
    /// Show the picture at rest, at once.
    case cut(Picture)
    /// Frame `frame` (0 … length − 1) of `length` of the blend between two pictures.
    case blend(from: Picture, to: Picture, frame: Int, length: Int)
}

/// The frame-indexed pacer of a picture that blends or cuts. The newest wish wins; nothing is queued.
///
/// Range: any equatable picture, any frame index. Cost: O(1) and at most two comparisons of pictures per frame, plus
/// `next` when a start is due. Deterministic: frame numbers only, no clock.
public struct BlendPacer<Picture: Equatable & Sendable>: Equatable, Sendable {
    /// A blend that is being played.
    private struct Run: Equatable, Sendable {
        let from: Picture
        let start: Int
        let length: Int
    }

    /// The least frames from a blend's start to the next start. A blend is never cut short: after it the next start
    /// comes at the later of this gap and the blend's length.
    ///
    /// Range: at least 1. Cost: O(1) to read. Deterministic.
    public let blendGap: Int
    /// The least frames from a cut to the next start.
    ///
    /// Range: at least 1. Cost: O(1) to read. Deterministic.
    public let cutGap: Int
    /// The picture at rest, or at the end of the running blend; nil before the first frame.
    ///
    /// Range: nil or a picture that was answered. Cost: O(1) to read. Deterministic.
    public private(set) var shown: Picture?
    /// The running blend; its end is `shown`.
    private var run: Run?
    /// The frame the gap is counted from.
    private var countedFrom: Int = 0
    /// The gap of the last start.
    private var gap: Int = 1
    /// The frame asked for last, to notice an index that falls back.
    private var latest: Int = 0

    /// A pacer that has drawn nothing. A gap below 1 is taken as 1.
    ///
    /// Range: total. Cost: O(1). Deterministic.
    public init(blendGap: Int, cutGap: Int) {
        self.blendGap = max(blendGap, 1)
        self.cutGap = max(cutGap, 1)
    }

    /// What to draw on frame `frame` when `wanted` is wanted now. Call once per drawn frame; frames may be missed. The
    /// same index asked for again repeats the frame of a blend and holds after a cut.
    ///
    /// - The first call cuts to `wanted`.
    /// - A running blend is played with the length it began with, whatever is wanted; when it is over the answer is a
    ///   cut to its end once, or at once the next start if that is due.
    /// - A start is due when `wanted` is not shown and the gap of the last start is over. `next(shown, wanted)`, asked
    ///   only then, names the picture to go to now and whether it may blend; naming the shown one starts nothing.
    /// - An index that falls back never draws the wish at once: a running blend ends as a cut to its end, which counts
    ///   as a cut on this frame; without one the gap of the last start is counted anew from this frame.
    /// - A distance of two indices that overflows counts as over, for the gap and for a running blend.
    ///
    /// - Parameter length: frames of a blend that would start now; 0 or less for cuts only.
    ///
    /// Range: total, any index and length. Cost: O(1). Deterministic.
    public mutating func paint(at frame: Int, wanted: Picture, length: Int,
                               next: (Picture, Picture) -> (picture: Picture, blends: Bool)) -> BlendPaint<Picture> {
        let fallsBack: Bool = frame < latest
        latest = frame
        guard let old = shown else { return start(wanted, at: frame, from: nil, length: 0) }
        var rest: BlendPaint<Picture> = .hold
        if let run {
            let played: (partialValue: Int, overflow: Bool) = frame.subtractingReportingOverflow(run.start)
            if !fallsBack, !played.overflow, played.partialValue < run.length {
                return .blend(from: run.from, to: old, frame: played.partialValue, length: run.length)
            }
            self.run = nil
            rest = .cut(old)
            if fallsBack { gap = cutGap }
        }
        if fallsBack {
            countedFrom = frame
            return rest
        }
        let waited: (partialValue: Int, overflow: Bool) = frame.subtractingReportingOverflow(countedFrom)
        guard wanted != old, waited.overflow || waited.partialValue >= gap else { return rest }
        let step: (picture: Picture, blends: Bool) = next(old, wanted)
        guard step.picture != old else { return rest }
        return start(step.picture, at: frame, from: step.blends ? old : nil, length: length)
    }

    /// Starts a blend from `old`, or a cut without one or without a length.
    private mutating func start(_ picture: Picture, at frame: Int, from old: Picture?,
                                length: Int) -> BlendPaint<Picture> {
        shown = picture
        countedFrom = frame
        guard let old, length > 0 else {
            gap = cutGap
            return .cut(picture)
        }
        gap = blendGap
        run = Run(from: old, start: frame, length: length)
        return .blend(from: old, to: picture, frame: 0, length: length)
    }
}
