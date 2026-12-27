// WavefrontWeaverInteraction — feature R03-G18-06 T-R03G1806-018, 024, 028, 032, 044 (agent D) (FR-R03G1806-001 … 007,
// 011, 012; SC-R03G1806-001, 004, 005; spec §Edge Cases, §Replay, invalid actions, UI and limits; research D3, D4, D5,
// D8; data-model.md §WavefrontWeaverInteraction, §State transitions; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Controller). The pure gesture controller of
// Wavefront Weaver: pointer events in, normalized actions, a selection, a pending step with its preview, camera
// changes and feedback out.
//
// The touch phases, the arbiter (pinch, double tap, tap, drag), the bounded orbit at π/600 rad per point and the one
// drop per touch live in the shared `CarryGesture`, here over `WeaveControl` and `WeaveStep`. The shared
// `CarrySession` keeps the pointers, the carry and the silenced rest of a touch, and the shared `SphereFramer` frames
// the orbit. This file gives the flow one target per touch, picked once at the touch-down on the snapshot and with the
// camera that are drawn (`WavefrontWeaverPicking`; the cut pickables are kept per drawn state in the shared
// `ScenePickCache`), and one drop target, a step, per carrying move:
//   - ball k: a tap selects and reads the source; a drag selects it silently and means the lattice axis whose drawn
//     step lies nearest the finger's displacement (`WeaveStepChooser`);
//   - dial k: the same with ±1 twelfth, from the arc travelled round the ring or, where the ring reads as screen x,
//     from the finger's x (`RingTwist`, `SteppedDrag`). Which of the two is decided by the touch-down point, once;
//   - fixed source k: a tap selects and reads it; a drag gives `lockSource` and its text once, sends nothing and does
//     not orbit;
//   - mark: a tap selects and reads it, a drag orbits;
//   - rock or unmarked bead: a tap does nothing, a drag orbits;
//   - empty space: a tap clears the selection, a double tap resets the view, a drag orbits.
// The step under the finger is ``WavefrontWeaverInteraction/pending``; the release sends it as one action, legal or
// not, because the rules are the only judge. On an ended play a drag from any source, a fixed one too, announces the
// ended text once.
//
// What ends a carry or a press without an action, a selection or a text (`CarrySession.forget()`): a snapshot or play
// of another level, a play whose state, steps or outcome differ from the touch-down's, another view size, and every
// key or accessibility command. A camera drag goes on in all of these.
//
// Picks, drawn steps and rings use the touch-down snapshot; previews, actions, readings and texts use the play, which
// may be newer. The controller applies no action: the caller does, and reports back through `accepted(_:play:)` and
// `rejected(_:action:play:)`. It never retries and never waits: spacing the drawn changes is the caller's pacer, fed
// with ``WavefrontWeaverInteraction/drawnState(_:)``. Ticks come only from the caller and times only from event
// timestamps and `time(now:)`: no clock, no random source, no UIKit, so transcripts replay bit-identically. Nothing is
// persisted. The key and accessibility paths (`command`, `accessibility`) are in WavefrontWeaverInputMap.swift.
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore

/// What is selected: a source or a mark.
///
/// Range: an object of the level. Cost: O(1). Deterministic. Never persisted.
public enum WeaveSelection: Sendable, Equatable {
    /// Source `k`.
    case source(Int)
    /// A mark.
    case mark(WeaveMark)
}

/// One step of a source: along a lattice axis, or its dial by ±1.
///
/// Range: six axes; a turn of −1 or +1. Cost: O(1). Deterministic.
public enum WeaveStep: Sendable, Hashable {
    /// One cell along the axis.
    case move(LatticeAxis)
    /// One twelfth, +1 clockwise seen from above.
    case turn(Int)
}

/// The step a release would send.
///
/// Range: a source of the level and a step of its held control. Cost: O(1). Deterministic.
public struct WeavePendingStep: Sendable, Equatable {
    /// The source index.
    public let source: Int
    /// The step.
    public let step: WeaveStep

    /// A pending step with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(source: Int, step: WeaveStep) {
        self.source = source
        self.step = step
    }
}

/// Which pieces of the selection are lit.
///
/// Range: three cases. Cost: O(1). Deterministic.
public enum WeavePiece: Sendable, Equatable {
    /// The whole source or mark.
    case all
    /// The body only (code 0), while the ball of a two-control source is dragged.
    case ball
    /// The ring and the hand (codes 1 and 2), while the dial of a two-control source is dragged.
    case dial
}

/// What the drawing highlights.
///
/// Range: a selection of the level; a mark is always lit whole. Cost: O(1). Deterministic.
public struct WeaveHighlight: Sendable, Equatable {
    /// The selection.
    public let selection: WeaveSelection
    /// The lit pieces; a mark is always `.all`.
    public let piece: WeavePiece

    /// A highlight; the `piece` of a mark is taken as `.all`. Range: any values. Cost: O(1). Deterministic.
    public init(_ selection: WeaveSelection, piece: WeavePiece = .all) {
        self.selection = selection
        if case .mark = selection { self.piece = .all } else { self.piece = piece }
    }
}

/// The drawn state the pacer spaces: level, lattice state and highlight together.
///
/// Range: a state of the level. Cost: O(sources) to compare. Deterministic.
public struct WeaveDrawnState: Sendable, Equatable {
    /// The level's fingerprint, so that a new level counts as a change.
    public let levelFingerprint: String
    /// The state to draw: the preview, else the play's.
    public let state: WeaveState
    /// The highlight, or nil.
    public let highlight: WeaveHighlight?

    /// A drawn state with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(levelFingerprint: String, state: WeaveState, highlight: WeaveHighlight? = nil) {
        self.levelFingerprint = levelFingerprint
        self.state = state
        self.highlight = highlight
    }
}

/// One piece of feedback: a cue name or a text.
///
/// Range: any cue; a text of the fixed table of `WavefrontWeaverInputMap`. Cost: O(1). Deterministic.
public enum WeaveFeedback: Sendable, Equatable {
    /// The cue of a refusal; the presenter draws it, also in its Reduce Motion form.
    case cue(ActionRejected.Cue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input produced. `actions` holds 0 or 1 action.
///
/// Range: at most one action; `selection` and `pending` are the controller's after the input. Cost: O(feedback).
/// Deterministic.
public struct WeaveInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply: 0 or 1.
    public var actions: [WavefrontWeaverAction]
    /// The selection after the input.
    public var selection: WeaveSelection?
    /// The pending step after the input.
    public var pending: WeavePendingStep?
    /// Whether this input moved or reset the camera.
    public var cameraChanged: Bool
    /// Cues and texts in order.
    public var feedback: [WeaveFeedback]

    /// An output with the given fields. Range: any values. Cost: O(1). Deterministic.
    public init(actions: [WavefrontWeaverAction] = [], selection: WeaveSelection? = nil,
                pending: WeavePendingStep? = nil, cameraChanged: Bool = false, feedback: [WeaveFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// What the cut pickables of a snapshot depend on, for the shared `ScenePickCache` of one level's controller.
///
/// Range: a snapshot of the controller's level. Cost: O(sources) to compare. Deterministic.
struct WeavePickKey: Sendable, Equatable {
    /// The state the snapshot shows.
    let state: WeaveState
    /// The requested quality tier.
    let tier: Int
    /// The detail row used.
    let detailTier: Int

    /// The key of `snapshot`. Cost: O(1).
    init(_ snapshot: WavefrontSceneSnapshot) {
        self.state = snapshot.state
        self.tier = snapshot.tier
        self.detailTier = snapshot.detailTier
    }
}

/// What a touch keeps from its touch-down: what was drawn, what the play was, where the finger went down.
///
/// Range: a snapshot and a play of the controller's level. Cost: O(1) to keep, the values are shared. Deterministic.
struct WeaveTouch: Sendable {
    /// The state that was drawn: drawn steps and the ring are measured on it.
    let drawn: WeaveState
    /// The view size, points.
    let viewport: Vec2
    /// The camera at the touch-down; it cannot move before or while a source is carried.
    let camera: OrbitCamera
    /// Where the finger went down, points.
    let point: Vec2
    /// The play's state.
    let state: WeaveState
    /// The play's spent steps.
    let moves: Int
    /// The play's outcome.
    let outcome: WavefrontWeaverPlay.Outcome

    /// Whether `play`, of the same level, is still as it was at the touch-down. Cost: O(sources). Deterministic.
    func isUnchanged(_ play: WavefrontWeaverPlay) -> Bool {
        play.moves == moves && play.state == state && play.outcome == outcome
    }
}

/// What a drag measured when its carry began, and the dial's travel since.
///
/// Range: made at the first drop-target question of a carry. Cost: O(1) to keep. Deterministic.
enum WeaveDrag: Sendable {
    /// A ball: the candidate directions with their drawn steps.
    case ball([WeaveDrawnStep])
    /// A dial: its ring, or nil for screen x; the finger's last point; the arc travelled so far, points.
    case dial(twist: RingTwist?, last: Vec2, travel: Double)
    /// A fixed source or a mark: no step.
    case none
}

/// The pure touch, key and accessibility controller of one level. Deterministic: no clock, screen or random source.
///
/// Range: one level, its snapshots and plays, 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick over at most 26 pickables, cut once per drawn state; a carry start at most 7 projections; every other
/// event O(sources) besides the shared flow. Equal input sequences give equal outputs on every platform.
public struct WavefrontWeaverInteraction: Sendable {
    /// The level played. Range: a checked level; it never changes. Cost: O(1) to read. Deterministic.
    public let level: WavefrontWeaverLevel
    /// The checked settings. Range: see ``WeaveInputSettings``. Cost: O(1) to read. Deterministic.
    public private(set) var settings: WeaveInputSettings
    /// The selection, or nil. Range: an object of the level. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: WeaveSelection?
    /// The shared session: flow, orbit, pointers and carry.
    var session: CarrySession<WeaveControl, WeaveStep>
    /// The level's fingerprint, kept so that a snapshot check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// The cut pickables of the last touch-down snapshot (`cuts` counts the cuts made).
    var pickCache: ScenePickCache<WeavePickKey> = ScenePickCache<WeavePickKey>()
    /// The touch-down of the touch in progress; nil between touches and for one that began on another level.
    var touch: WeaveTouch?
    /// The measures of the carry in progress; nil before its first drop-target question.
    var drag: WeaveDrag?
    /// The last play seen, for taps that `time(now:)` recognizes; nil before any input.
    var lastPlay: WavefrontWeaverPlay?
    /// The last tick seen; 0 before any input.
    var lastTick: Int = 0

    /// A controller at the authored view of `snapshot` for the view's `aspect`, nothing selected.
    ///
    /// Range: a snapshot of `level`; an aspect that is not finite or not positive frames as 1. Cost: O(1) plus one
    /// level fingerprint. Deterministic.
    public init(level: WavefrontWeaverLevel, snapshot: WavefrontSceneSnapshot,
                settings: WeaveInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.settings = settings
        self.levelFingerprint = level.fingerprint
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = CarrySession<WeaveControl, WeaveStep>(orbit: framer.initialOrbit)
    }

    /// Uses `settings` from the next event on. What a carry has measured already stays.
    ///
    /// Range: checked settings. Cost: O(1). Deterministic.
    public mutating func setSettings(_ settings: WeaveInputSettings) {
        self.settings = settings
    }

    // MARK: - What is shown

    /// The step of the carry in progress, or nil; after a change of the play it stays until the next event, which ends
    /// it and sends nothing.
    ///
    /// Range: nil unless a ball or a dial is held. Cost: O(1). Deterministic.
    public var pending: WeavePendingStep? {
        guard let carry = session.carry, let step = carry.hover else { return nil }
        switch carry.source {
        case .ball(let source), .dial(let source): return WeavePendingStep(source: source, step: step)
        case .fixed, .mark: return nil
        }
    }

    /// The bounded orbit. Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The one camera of picking and drawing. Range: a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera { framer.camera(orbit: session.orbit) }

    /// `WavefrontWeaverField.applied` of the pending step to the play's state; nil without one, for a step the rules
    /// would refuse (no steps left included), or for a play of another level, one that has ended or one that changed
    /// since the touch-down.
    ///
    /// Range: nil or one legal step from the play's state. Cost: one `applied` besides the level comparison.
    /// Deterministic.
    public func previewState(_ play: WavefrontWeaverPlay) -> WeaveState? {
        guard let pending, let touch, consistent(play), touch.isUnchanged(play), !play.outcome.hasEnded,
              play.moves < level.budget else { return nil }
        switch pending.step {
        case .move(let axis):
            return WavefrontWeaverField.applied(level, play.state, .move(source: pending.source, axis: axis))
        case .turn(let direction):
            guard let turn = DialTurn(control: pending.source, direction: direction) else { return nil }
            return WavefrontWeaverField.applied(level, play.state, .turn(turn))
        }
    }

    /// What is lit now, or nil: the selection; only the piece in use while a two-control source is dragged.
    ///
    /// Range: nil without a selection. Cost: O(1). Deterministic.
    public var highlight: WeaveHighlight? {
        guard let selection else { return nil }
        guard case .source(let source) = selection, let carry = session.carry, !level.anchored.contains(source),
              !level.locked.contains(source) else { return WeaveHighlight(selection) }
        switch carry.source {
        case .ball(source): return WeaveHighlight(selection, piece: .ball)
        case .dial(source): return WeaveHighlight(selection, piece: .dial)
        default: return WeaveHighlight(selection)
        }
    }

    /// The state to give the pacer: the preview or the play's state, with the highlight. A play of another level gives
    /// that level's fingerprint and state without a highlight, which no drawing of this level takes.
    ///
    /// Range: any play. Cost: as ``previewState(_:)``; a level fingerprint for a play of another level. Deterministic.
    public func drawnState(_ play: WavefrontWeaverPlay) -> WeaveDrawnState {
        guard consistent(play) else {
            return WeaveDrawnState(levelFingerprint: play.level.fingerprint, state: play.state)
        }
        return WeaveDrawnState(levelFingerprint: levelFingerprint, state: previewState(play) ?? play.state,
                               highlight: highlight)
    }

    // MARK: - Touches

    /// One pointer event in points, with the snapshot shown, the play and the caller's tick. At most one pick.
    ///
    /// The first `began` of a touch frames the orbit for `viewport`, keeps what is drawn and picks once; the later
    /// events of the touch keep that pick, those drawn steps and that ring, whatever `snapshot` they carry. A snapshot
    /// or play of another level clears the selection and silences the touch; a play that changed since the touch-down
    /// or another view size silences it and keeps the selection.
    ///
    /// Range: an event with a non-finite location or time changes nothing; `tick` ≥ 0 is expected (the rules refuse a
    /// stale one). Cost: see the type. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: WavefrontSceneSnapshot,
                                play: WavefrontWeaverPlay, tick: Int) -> WeaveInteractionOutput {
        guard event.location.isFinite, event.timestamp.isFinite else { return output() }
        lastPlay = play
        lastTick = tick
        let usable: Bool = snapshot.levelFingerprint == levelFingerprint && consistent(play)
        if !usable { selection = nil }
        var pickables: [Pickable] = []
        if session.beginsTouch(event) {
            drag = nil
            touch = nil
            if usable {
                session.reframe(framer: &framer, viewport: viewport)
                pickables = cutPickables(snapshot)
                touch = WeaveTouch(drawn: snapshot.state, viewport: viewport, camera: camera, point: event.location,
                                   state: play.state, moves: play.moves, outcome: play.outcome)
            }
        } else if usable, !isCurrent(play, viewport: viewport) {
            session.forget()
        }
        let level: WavefrontWeaverLevel = self.level
        let settings: WeaveInputSettings = self.settings
        let down: WeaveTouch? = touch
        let cut: [Pickable] = pickables
        var measured: WeaveDrag? = drag
        let result: CarryGestureOutput<WeaveControl, WeaveStep> = session.handle(
            event, viewport: viewport, usable: usable, ended: play.outcome.hasEnded,
            target: { () -> CarryTarget<WeaveControl> in
                guard let down else { return .blocker }
                return Self.touchTarget(down, pickables: cut, level: level, touchRadius: settings.touchRadius)
            },
            dropTarget: { (control: WeaveControl, finger: Vec2) -> WeaveStep? in
                guard let down else { return nil }
                return Self.step(of: control, finger: finger, touch: down, drag: &measured, level: level,
                                 settings: settings)
            })
        drag = measured
        let out: WeaveInteractionOutput = apply(result, play: play, tick: tick)
        settle()
        return out
    }

    /// Runs the tap timeouts up to `now`, seconds on the clock of the event timestamps.
    ///
    /// Range: a non-finite time changes nothing. Cost: O(1) besides a reading. Deterministic.
    public mutating func time(now: Double) -> WeaveInteractionOutput {
        let result: CarryGestureOutput<WeaveControl, WeaveStep> = session.time(now: now)
        return apply(result, play: lastPlay ?? WavefrontWeaverPlay(level: level), tick: lastTick)
    }

    /// A system cancel: the pending step goes, nothing is sent. Every pointer is forgotten, a camera gesture stops
    /// where it is, and the selection stays.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> WeaveInteractionOutput {
        let result: CarryGestureOutput<WeaveControl, WeaveStep> = session.cancel()
        let out: WeaveInteractionOutput = apply(result, play: lastPlay ?? WavefrontWeaverPlay(level: level),
                                                tick: lastTick)
        settle()
        return out
    }

    /// Frames the orbit for `viewport` between touches; with a pointer down it does nothing, so a resize during a
    /// gesture loses or doubles no action. A moved orbit keeps its angles and its distance, clamped.
    ///
    /// Range: a viewport that is not finite or has no height changes nothing. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport)
    }

    // MARK: - Actions and their feedback

    /// The action of `step` of source `source` at `tick`, legal or not; nil for an unknown source.
    ///
    /// Range: any values; the rules judge the action. Cost: O(1). Deterministic.
    public static func action(source: Int, step: WeaveStep, level: WavefrontWeaverLevel,
                              tick: Int) -> WavefrontWeaverAction? {
        guard let id = WavefrontWeaverField.sourceID(level, source: source) else { return nil }
        switch step {
        case .move(let axis): return .move(source: id, axis: axis.rawValue, tick: tick)
        case .turn(let direction): return .turn(source: id, direction: direction, tick: tick)
        }
    }

    /// The feedback after `play` accepted `action`: after a move or turn the source's reading, then
    /// `WavefrontWeaverInputMap.boardText(level:state:)`; after undo, redo or restart the selection's reading, or
    /// nothing without one; after a check `WavefrontWeaverInputMap.commitText(_:level:state:)`. Nothing changes.
    ///
    /// Range: `play` is the play after the action; at most two texts. Cost: one judgement and one reading.
    /// Deterministic.
    public func accepted(_ action: WavefrontWeaverAction, play: WavefrontWeaverPlay) -> [WeaveFeedback] {
        let state: WeaveState = shownState(play)
        switch action {
        case .move(let id, _, _), .turn(let id, _, _):
            guard let source = WavefrontWeaverField.source(level, id: id) else { return [] }
            return announced(.source(source), state: state)
                + [.announce(WavefrontWeaverInputMap.boardText(level: level, state: state))]
        case .undo, .redo, .restart:
            guard let selection else { return [] }
            return announced(selection, state: state)
        case .commit:
            guard let text = WavefrontWeaverInputMap.commitText(play.outcome, level: level, state: state) else {
                return []
            }
            return [.announce(text)]
        }
    }

    /// The feedback after `play` refused `action`: the cue, also when it is `none`, then the text of the table when it
    /// has one (`WavefrontWeaverInputMap.refusalText(_:action:play:)`). Never retries; nothing changes.
    ///
    /// Range: any refusal. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: WavefrontWeaverAction,
                         play: WavefrontWeaverPlay) -> [WeaveFeedback] {
        var feedback: [WeaveFeedback] = [.cue(rejection.cue)]
        if let text = WavefrontWeaverInputMap.refusalText(rejection.reason, action: action, play: play) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Touch-down target and steps

    /// The shared flow's target of a touch-down: a ball, a dial and a fixed source are carried, a mark is only
    /// selectable, a rock or an unmarked bead blocks. A view without a finite, positive size only blocks.
    ///
    /// Range: any touch. Cost: one pick. Deterministic.
    static func touchTarget(_ touch: WeaveTouch, pickables: [Pickable], level: WavefrontWeaverLevel,
                            touchRadius: Double) -> CarryTarget<WeaveControl> {
        guard touch.viewport.isFinite, touch.viewport.x > 0, touch.viewport.y > 0 else { return .blocker }
        let pick: WeavePick = WavefrontWeaverPicking.pick(at: touch.point, viewport: touch.viewport,
                                                          camera: touch.camera, pickables: pickables, level: level,
                                                          touchRadius: touchRadius)
        switch pick {
        case .control(let control):
            if case .mark = control { return .selectable(control) }
            return .source(control)
        case .blocker:
            return .blocker
        case .none:
            return .empty
        }
    }

    /// The step a finger at `finger` means for the held `control`, or nil. The first call of a carry measures the
    /// candidate directions or the ring on the touch-down's drawn state and camera, and keeps them in `drag`.
    ///
    /// Range: a finite finger; nil for a fixed source or a mark. Cost: at most 7 projections at the first call, none
    /// later. Deterministic.
    static func step(of control: WeaveControl, finger: Vec2, touch: WeaveTouch, drag: inout WeaveDrag?,
                     level: WavefrontWeaverLevel, settings: WeaveInputSettings) -> WeaveStep? {
        let measured: WeaveDrag = drag ?? measure(control, touch: touch, level: level, settings: settings)
        switch measured {
        case .ball(let candidates):
            drag = measured
            let axis: LatticeAxis? = WeaveStepChooser.axis(finger - touch.point, among: candidates,
                                                           moveFraction: settings.moveFraction)
            guard let axis else { return nil }
            return .move(axis)
        case .dial(let twist, let last, let before):
            var travel: Double = finger.x - touch.point.x
            if let twist { travel = before + twist.travel(at: finger, delta: finger - last) }
            drag = .dial(twist: twist, last: finger, travel: travel)
            let count: Int = SteppedDrag.steps(travel: travel, stepTravel: settings.stepTravel, limit: 1)
            return count == 0 ? nil : .turn(count)
        case .none:
            drag = measured
            return nil
        }
    }

    /// What a carry of `control` needs to read its steps, measured at the touch-down's point, state and camera.
    ///
    /// Range: any control. Cost: at most 7 projections. Deterministic.
    static func measure(_ control: WeaveControl, touch: WeaveTouch, level: WavefrontWeaverLevel,
                        settings: WeaveInputSettings) -> WeaveDrag {
        switch control {
        case .ball(let source):
            return .ball(WeaveStepChooser.candidates(source: source, state: touch.drawn, level: level,
                                                     viewport: touch.viewport, camera: touch.camera))
        case .dial(let source):
            let twist: RingTwist? = WavefrontWeaverPicking.twist(source: source, state: touch.drawn, level: level,
                                                                 touch: touch.point, viewport: touch.viewport,
                                                                 camera: touch.camera,
                                                                 touchRadius: settings.touchRadius)
            return .dial(twist: twist, last: touch.point, travel: 0)
        case .fixed, .mark:
            return .none
        }
    }

    /// The pickables of `snapshot` (one of this level), from the shared cache when its key is the kept one. Cost:
    /// O(sources) on a hit, else `WavefrontWeaverPicking.pickables(_:level:)`. Deterministic.
    mutating func cutPickables(_ snapshot: WavefrontSceneSnapshot) -> [Pickable] {
        let level: WavefrontWeaverLevel = self.level
        return pickCache.pickables(for: WeavePickKey(snapshot), make: { () -> [Pickable] in
            WavefrontWeaverPicking.pickables(snapshot, level: level)
        })
    }

    // MARK: - Flow events

    /// Applies the events of the shared flow in order (the file header). A `.select` that a `.hover` follows starts a
    /// carry and selects without reading; any other reads. With `session.suppressed` only the camera may change.
    ///
    /// Range: any flow output. Cost: O(events) besides a reading. Deterministic.
    mutating func apply(_ result: CarryGestureOutput<WeaveControl, WeaveStep>, play: WavefrontWeaverPlay,
                        tick: Int) -> WeaveInteractionOutput {
        guard !session.suppressed else { return output(cameraChanged: result.cameraChanged) }
        var actions: [WavefrontWeaverAction] = []
        var feedback: [WeaveFeedback] = []
        for (index, event) in result.events.enumerated() {
            switch event {
            case .select(let control):
                let part: WeaveSelection = Self.selection(of: control)
                selection = part
                if index + 1 < result.events.count, case .hover = result.events[index + 1] {
                    guard case .fixed(let source) = control else { continue }
                    feedback.append(.cue(.lockSource))
                    feedback.append(.announce(WavefrontWeaverInputMap.fixedText(source)))
                } else {
                    feedback += announced(part, state: shownState(play))
                }
            case .drop(let control, let step):
                guard actions.isEmpty, case .source(let source) = Self.selection(of: control),
                      let action = Self.action(source: source, step: step, level: level, tick: tick) else { continue }
                actions.append(action)
            case .clearSelection:
                selection = nil
            case .explain:
                feedback.append(.announce(WavefrontWeaverInputMap.endedText(play.outcome)))
            case .hover, .cancelCarry, .blocked:
                continue
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    /// Forgets the touch-down and its measures once no pointer is down, after the events were applied. Cost: O(1).
    /// Deterministic.
    mutating func settle() {
        session.settle()
        guard session.pointers.isEmpty else { return }
        touch = nil
        drag = nil
    }

    // MARK: - Selection and readings

    /// The selection a control stands for. Range: any control. Cost: O(1). Deterministic.
    static func selection(of control: WeaveControl) -> WeaveSelection {
        switch control {
        case .ball(let source), .dial(let source), .fixed(let source): return .source(source)
        case .mark(let mark): return .mark(mark)
        }
    }

    /// The announcement of the reading of `part` at `state`, empty outside the level; touch, keys and VoiceOver speak
    /// this one text. Cost: one reading. Deterministic.
    func announced(_ part: WeaveSelection, state: WeaveState) -> [WeaveFeedback] {
        guard let text = WavefrontWeaverInputMap.reading(part, level: level, state: state) else { return [] }
        return [.announce(text)]
    }

    // MARK: - Level checks and outputs

    /// Whether `play` is a play of this level. Cost: O(level). Deterministic.
    func consistent(_ play: WavefrontWeaverPlay) -> Bool {
        play.level == level
    }

    /// Whether the touch in progress still fits: the play is as at its touch-down and the view has the same size. A
    /// touch that began on another level never fits; without a touch the answer does not matter. Cost: O(sources).
    /// Deterministic.
    func isCurrent(_ play: WavefrontWeaverPlay, viewport: Vec2) -> Bool {
        guard let touch else { return false }
        return touch.isUnchanged(play) && touch.viewport == viewport
    }

    /// The state texts use: that of `play` when it belongs to the level, else the level's start. Cost: O(level).
    /// Deterministic.
    func shownState(_ play: WavefrontWeaverPlay) -> WeaveState {
        consistent(play) ? play.state : level.startState
    }

    /// An output with the current selection and pending step. Cost: O(1). Deterministic.
    func output(actions: [WavefrontWeaverAction] = [], cameraChanged: Bool = false,
                feedback: [WeaveFeedback] = []) -> WeaveInteractionOutput {
        WeaveInteractionOutput(actions: actions, selection: selection, pending: pending,
                               cameraChanged: cameraChanged, feedback: feedback)
    }
}
