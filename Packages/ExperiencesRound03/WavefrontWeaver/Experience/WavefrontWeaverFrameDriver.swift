// WavefrontWeaverFrameDriver — feature R03-G18-06 T-R03G1806-045 (agent F) (US5; FR-R03G1806-010, 011;
// SC-R03G1806-006; research D8; contract specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Frame
// driver, contracts/shared.md §L1). Hands each drawn frame's values to the lit drawing. Camera, beat, Reduce Motion,
// Reduce Flashing and the highlight gain pass on every frame. The drawn state, that is level, lattice state and
// highlight together, passes through one shared `DrawnStatePacer`, so two changes are at least 10 frames apart whatever
// asks for them, and the newest wanted state wins.
//
// Level change: a new level needs a new drawing. `replace(_:at:)` takes it only when the last change is old enough and
// records what it shows, so the pacer outlives the drawing. Order in a frame: `replace` while a level waits, then
// `advance`, then the render callback.
//
// Fail closed: the drawing refuses a state that is no board of its level (`sceneReason`) and keeps its picture. The
// driver then keeps the drawn highlight too; the attempt counts as the change and is not repeated.
//
// Thread affinity: `@MainActor`, like the drawing. No GL call is made here, so it may run outside a host callback. No
// clock and no random source: frame numbers come from the caller.
#if os(iOS)
import VisualCoreMath
import VisualCoreParameters
import WavefrontWeaverCore
import WavefrontWeaverScene

/// What one drawn frame needs from the caller.
///
/// Range: any values; the drawing reduces the beat and the gain. Cost: O(1) storage. Deterministic: a plain value.
public struct WeaveFrameInput: Sendable, Equatable {
    /// The frame number at 60 per second. Range: any integer; a number that did not rise counts as no time passed.
    public let frame: Int
    /// The caller's beat. Range: any integer (reduced modulo the look's period).
    public let beat: Int
    /// The state wanted now: `WavefrontWeaverInteraction.drawnState(_:)`.
    public let wanted: WeaveDrawnState
    /// The controller's camera, so that picking and drawing agree.
    public let camera: OrbitCamera
    /// The highlight gain: `WeaveInputSettings.drawnGain`. Range: any (`SelectionHighlight.strength`).
    public let gain: Double
    /// The system's Reduce Motion: the drawing holds its beat at 0.
    public let reduceMotion: Bool
    /// The system's Reduce Flashing: recorded by the drawing; the caller rebuilds the glow of a wrapping effect scene.
    public let reduceFlashing: Bool

    /// The input of one frame. Cost: O(1). Deterministic.
    public init(frame: Int, beat: Int, wanted: WeaveDrawnState, camera: OrbitCamera, gain: Double,
                reduceMotion: Bool, reduceFlashing: Bool) {
        self.frame = frame
        self.beat = beat
        self.wanted = wanted
        self.camera = camera
        self.gain = gain
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
    }
}

/// Hands each frame's values to the lit drawing and spaces the changes of the drawn state by 10 frames.
///
/// Range: one lit drawing at a time. Cost: O(1) per frame; one `update(state:)` and at most one new part list on a
/// frame that changes the drawn state. Deterministic: the same calls give the same drawn states.
@MainActor
public final class WavefrontWeaverFrameDriver {
    /// The drawing of the shown level.
    public private(set) var drawing: WavefrontWeaverLitDrawing
    /// The pacer; it outlives a level change. `drawn` is nil before the first drawn state.
    public private(set) var pacer: DrawnStatePacer<WeaveDrawnState> = DrawnStatePacer<WeaveDrawnState>()

    /// The highlight in the picture: that of the last state the drawing accepted.
    private var shownHighlight: WeaveHighlight?
    /// The gain last given to the drawing; nil before the first frame of a drawing.
    private var shownGain: Double?

    /// A driver of `drawing` that has drawn nothing: the first wanted state is drawn at once. Cost: O(1).
    /// Deterministic.
    public init(drawing: WavefrontWeaverLitDrawing) {
        self.drawing = drawing
    }

    /// Whether a new state would be drawn on `frame`; a replay or hint asks this before its next step. Changes nothing.
    ///
    /// Range: any frame number. Cost: O(1). Deterministic.
    public func isReady(at frame: Int) -> Bool {
        pacer.isReady(at: frame)
    }

    /// Takes the drawing of a new level when ready and records what it shows (its level and state, no highlight) as
    /// drawn on `frame`, so the next change is at least 10 frames later; false, with nothing changed, while the last
    /// change is too recent. Call it before `advance` in the same frame. A highlight set on `drawing` is cleared. The
    /// caller hosts the new drawing and tears the old one down.
    ///
    /// Range: any drawing and frame number; before the first drawn state the answer is true. Cost: O(parts).
    /// Deterministic.
    public func replace(_ drawing: WavefrontWeaverLitDrawing, at frame: Int) -> Bool {
        guard pacer.isReady(at: frame) else { return false }
        drawing.setHighlight(nil, gain: 0)
        self.drawing = drawing
        shownHighlight = nil
        shownGain = nil
        pacer.record(ownState, at: frame)
        return true
    }

    /// Passes camera, beat and Reduce settings on, and the wanted state in its turn. Returns the drawn state.
    /// A wanted state of another level than the drawing's is not given to the pacer; the answer is then the state drawn
    /// last or, before any, the drawing's own level and state without a highlight. A state the drawing refuses is
    /// answered and counted as drawn, while the picture stays (`drawing.sceneReason`). No GL call. Call once per drawn
    /// frame.
    ///
    /// Range: any input. Cost: O(1), or one `update(state:)` and one new part list on a change. Deterministic.
    @discardableResult
    public func advance(_ input: WeaveFrameInput) -> WeaveDrawnState {
        drawing.camera = input.camera
        drawing.setBeat(input.beat)
        drawing.setReduceMotion(input.reduceMotion)
        drawing.setReduceFlashing(input.reduceFlashing)
        let before: WeaveDrawnState? = pacer.drawn
        let own: WeaveDrawnState = ownState
        guard input.wanted.levelFingerprint == own.levelFingerprint else {
            // The frame still passes: asking for the drawn state changes nothing but notices a restarted frame count.
            if let before { pacer.state(at: input.frame, wanted: before) }
            light(gain: input.gain, changed: false)
            return before ?? own
        }
        let answer: WeaveDrawnState = pacer.state(at: input.frame, wanted: input.wanted)
        let changed: Bool = answer != before
        if changed, show(answer.state) { shownHighlight = answer.highlight }
        light(gain: input.gain, changed: changed)
        return answer
    }

    // MARK: Private

    /// The level and state the drawing shows, without a highlight. Cost: O(1). Deterministic.
    private var ownState: WeaveDrawnState {
        WeaveDrawnState(levelFingerprint: drawing.snapshot.levelFingerprint, state: drawing.state)
    }

    /// Draws `state` from the next frame on; whether the drawing shows it. `update(state:)` returns nothing and clears
    /// `sceneReason` when it accepts, so the reason read right after it is the answer. A state already shown is not
    /// asked for again. Cost: O(1), or one `update(state:)`. Deterministic.
    private func show(_ state: WeaveState) -> Bool {
        guard state != drawing.state else { return true }
        drawing.update(state: state)
        return drawing.sceneReason == nil
    }

    /// Gives the drawing the shown highlight when the drawn state or the gain changed. Cost: O(1), or O(parts) for
    /// another lit part. Deterministic.
    private func light(gain: Double, changed: Bool) {
        guard changed || gain != shownGain else { return }
        shownGain = gain
        drawing.setHighlight(shownHighlight, gain: gain)
    }
}
#endif
