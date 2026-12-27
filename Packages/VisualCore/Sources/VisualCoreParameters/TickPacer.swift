// TickPacer — feature R03-G19-06 T-R03G1906-008 (contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md §1; research D1, D4, D5). A picture with a time
// axis shows a neighbouring tick as a played step and everything else as a cut. Both can flash when they follow each
// other too fast, so cuts keep the ten frames of `DrawnStatePacer` and a step that turns back rests first; steps in one
// direction join without a pause. `TickBlend` stays the only blend: this type only says which frame of it to draw.
// First used by Pendulum Timeglass. Pure value code: no clock, no randomness, no UIKit, no import.

/// What a picture shows at rest: a tick of some content (a schedule, a selection), compared as a whole.
/// Range: any equatable content, any tick. Cost: one comparison of the content. Deterministic.
public struct TickState<Content: Equatable & Sendable>: Equatable, Sendable {
    /// Everything but the tick; two states with unequal content are never blended. Cost: O(1). Deterministic.
    public let content: Content
    /// The tick. Range: any. Cost: O(1). Deterministic.
    public let tick: Int

    /// The state of `content` at `tick`. Cost: O(1). Deterministic.
    public init(content: Content, tick: Int) {
        self.content = content
        self.tick = tick
    }
}

/// What to draw on one frame. Cost: O(1). Deterministic.
public enum TickPicture<Content: Equatable & Sendable>: Equatable, Sendable {
    /// Nothing changes: keep the picture.
    case hold
    /// Show the state at rest, at once.
    case cut(TickState<Content>)
    /// Frame `frame` of `length` of the step between two adjacent ticks of the shown content; 0 ≤ `frame` ≤ `length`.
    case step(from: Int, to: Int, frame: Int, length: Int)
}

/// The frame-indexed pacer of a picture with a time axis: steps to the next tick, cuts to everything else.
/// Range: any frame number; at most 60 frames a second, which the presenter keeps. Cost: O(1) plus at most a few
/// comparisons of the content per frame. Deterministic: frame numbers only, no clock.
public struct TickPacer<Content: Equatable & Sendable>: Equatable, Sendable {
    /// A step that is being played; its end state is the drawn state of `cuts`.
    private struct Step: Equatable, Sendable {
        let from: Int
        let to: Int
        let first: Int
        let length: Int
    }

    /// The shortest step that is played, 16 frames; a shorter length is drawn as a cut. Cost: O(1). Deterministic.
    public static var shortestStep: Int { 16 }
    /// The least rest before an opposite step or a step after a cut, 6 frames. Cost: O(1). Deterministic.
    public static var shortestTurnRest: Int { 6 }
    /// The least distance of a cut from the change before it, 10 frames. Cost: O(1). Deterministic.
    public static var shortestCutGap: Int { 10 }

    /// Frames from the last change to an opposite step, or from a cut to any step, 6 … 60. Cost: O(1). Deterministic.
    public let turnRest: Int
    /// The drawn state and the frame of the last change; a running step is recorded in it on every frame.
    private var cuts: DrawnStatePacer<TickState<Content>>
    /// The running step.
    private var step: Step?
    /// The direction of the last step, 1 or −1; 0 after a cut and after a falling frame number.
    private var direction: Int = 0
    /// The frame of the last call, to notice a falling one.
    private var latest: Int?
    /// Whether nothing has changed since a frame number fell.
    private var isFresh: Bool = false

    /// Frames from the last change to a cut (the spacing of the `DrawnStatePacer`), 10 … 60.
    /// Cost: O(1). Deterministic.
    public var cutGap: Int { cuts.spacing }
    /// The state at rest, or the end of the running step; nil before the first frame. Cost: O(1). Deterministic.
    public var shown: TickState<Content>? { cuts.drawn }
    /// Whether a step is running. Cost: O(1). Deterministic.
    public var isStepping: Bool { step != nil }

    /// A pacer that has drawn nothing; nil unless `turnRest` is 6 … 60 and `cutGap` 10 … 60.
    /// Cost: O(1). Deterministic.
    public init?(turnRest: Int = 6, cutGap: Int = 10) {
        guard (Self.shortestTurnRest...60).contains(turnRest), (Self.shortestCutGap...60).contains(cutGap) else {
            return nil
        }
        self.turnRest = turnRest
        cuts = DrawnStatePacer<TickState<Content>>(spacing: cutGap)
    }

    /// The picture of frame `frame` when `wanted` is asked for and a step takes `stepLength` frames (0: always cut).
    /// Call once per drawn frame; the length is read when a step starts. A falling frame number never draws `wanted` at
    /// once: a running step then counts as finished. Range: any numbers. Cost: O(1). Deterministic.
    @discardableResult
    public mutating func picture(at frame: Int, wanted: TickState<Content>, stepLength: Int) -> TickPicture<Content> {
        let fell: Bool = latest.map { (last: Int) -> Bool in frame < last } ?? false
        latest = frame
        guard let shown = cuts.drawn else { return .cut(cuts.state(at: frame, wanted: wanted)) }
        var unchanged: TickPicture<Content> = .hold
        if let running = step {
            cuts.record(shown, at: frame)
            let played: Int = Self.frames(from: running.first, to: frame)
            if !fell, played < running.length {
                return .step(from: running.from, to: running.to, frame: played, length: running.length)
            }
            step = nil
            unchanged = .step(from: running.from, to: running.to, frame: running.length, length: running.length)
        }
        if fell {
            cuts.state(at: frame, wanted: shown)
            direction = 0
            isFresh = true
            return unchanged
        }
        let heading: Int = stepLength >= Self.shortestStep ? Self.heading(from: shown, to: wanted) : 0
        if heading != 0 {
            // `isReady(at:)` is not asked: it would pause between joined steps and stretch a short turn rest.
            guard Self.frames(from: cuts.countedFrom ?? frame, to: frame) >= wait(before: heading) else {
                cuts.state(at: frame, wanted: shown)
                return unchanged
            }
            cuts.record(wanted, at: frame)
            step = Step(from: shown.tick, to: wanted.tick, first: frame, length: stepLength)
            direction = heading
            isFresh = false
            return .step(from: shown.tick, to: wanted.tick, frame: 0, length: stepLength)
        }
        let drawn: TickState<Content> = cuts.state(at: frame, wanted: wanted)
        guard drawn != shown else { return unchanged }
        direction = 0
        isFresh = false
        return .cut(drawn)
    }

    /// The frames a step in direction `heading` waits after the last change.
    private func wait(before heading: Int) -> Int {
        if isFresh { return max(turnRest, cutGap) }
        return heading == direction ? 0 : turnRest
    }

    /// 1 or −1 when `end` is the next or the previous tick of the same content, else 0.
    private static func heading(from start: TickState<Content>, to end: TickState<Content>) -> Int {
        let distance: (partialValue: Int, overflow: Bool) = end.tick.subtractingReportingOverflow(start.tick)
        guard !distance.overflow, distance.partialValue == 1 || distance.partialValue == -1 else { return 0 }
        return start.content == end.content ? distance.partialValue : 0
    }

    /// The frames from `first` to a `frame` that is not lower, saturating.
    private static func frames(from first: Int, to frame: Int) -> Int {
        let gap: (partialValue: Int, overflow: Bool) = frame.subtractingReportingOverflow(first)
        return gap.overflow ? Int.max : gap.partialValue
    }
}
