// StarlightSurveyorsGestureController — feature 544 (R02-G25-04) T-R02G2504-004 (FR-R02G2504-001 … 005, 008 … 010,
// 012, 015; SC-R02G2504-001, 002, 006, 007; clarifications Q2–Q4; research R7 … R13, R15, R19; data-model.md;
// contracts/api.md). Turns pointer events into Starlight Surveyors gesture actions (a gimbal ring dragged around the
// instrument's centre, a pinch or a dial tap that steps the zoom, a pip tap that locks or unlocks, presses that preview
// them, taps that inspect, two-finger orbit, view reset, and why a gesture does nothing), host-testable without a
// screen. A small state machine on the pattern of Crystal Quarry's gesture controller (feature 534), with its
// constants:
//
// - One finger goes down: the point is picked once with `StarlightSurveyorsPicker.pick(_:viewSize:snapshot:orbit:)`
//   (unusable input is empty space); the touch-down snapshot (the drawn one), orbit and view size are kept for the
//   whole gesture. A ring gives `ringPress`, a dial segment `dialPress`, the lock or unlock target pip
//   (``lockTarget(_:)``, ``unlockTarget(_:)``) `pipPress`, any other pip, a star mark or a lens ring `inspectPress`,
//   empty space `emptyPress`. Nothing is produced at touch-down.
// - The travel is the farthest distance of the finger from its touch-down point; the release point counts as a last
//   move. A press reaching ``dragDistance`` (16 points) becomes a drag, decided once:
//   - from a ring while the touch-down snapshot is playing: a turn (state `turning`), `[.grab(axis)]`; a
//     `StarlightSurveyorsSweep` about P (`StarlightSurveyorsPicker.centre(viewSize:orbit:)`, touch-down orbit)
//     starts at the touch-down point and follows every move; each move whose step count changes gives
//     `[.preview(turnActions(axis, steps))]`, or `[.clearPreview]` when the count returns to 0;
//   - from a ring outside playing: `[.explain(stageReason)]` and nothing more for the gesture;
//   - from any other target or empty space: `[.clearPreview]` when a press preview was showing, then once
//     `[.explain(emptyDragReason)]` while playing or `[.explain(stageReason)]` outside; nothing else.
// - A press held ``tapDuration`` (0.5 s, event timestamps) without reaching 16 points is decided at the first move at
//   or after that time: on a dial segment while playing the preview of its zoom steps (``zoomActions(steps:)``, i − c) or
//   ``zoomAlreadyReason(_:)`` on the current segment; on the lock or unlock pip while playing `[.preview([.lock])]` or
//   `[.preview([.unlock])]`; on either outside playing `[.explain(stageReason)]`; on an inspect target, a ring or empty
//   space nothing.
// - Release (`.ended`):
//   - a turn: on the releasing snapshot while playing, the accepted single steps (``acceptedSteps(_:snapshot:)``) of
//     the sweep's net steps, one `.send` each (`gimbal.turn [axis, ±1]`), then `.clearPreview` (when showing),
//     `.grab(nil)` and, when a step was refused, `.explain(refusalReason)`; zero net steps send nothing; when the play
//     stopped meanwhile `.clearPreview`, `.grab(nil)` and `.explain(stageReason)`;
//   - a tap (travel under 10 points, lifted less than 0.5 s after touch-down): on a ring, star mark, lens ring or other
//     pip `[.inspect(target)]` in any stage (`.inspect(nil)` when it is the touch-down snapshot's inspection); on the
//     lock or unlock pip while playing, released over the same pip, exactly one `.send` of `checkpoint.lock` or
//     `checkpoint.unlock`; outside playing `[.inspect(.checkpoint(k)), .explain(stageReason)]`; on a dial segment
//     while playing, released over the same segment, the accepted `zoom.step [±1]` sends from the current setting to
//     the segment (on the releasing snapshot; a refusal explained), ``zoomAlreadyReason(_:)`` on the current one, and
//     `.explain(stageReason)` outside playing; on empty space nothing, and as the second tap of a double tap (the
//     previous gesture an empty tap whose `.ended` was at most 0.35 s earlier and 22 points away) `[.resetView]`; a
//     completed double tap starts no new one;
//   - a press whose preview showed: released over the same dial segment or pip while playing, its sends (as a tap) and
//     `.clearPreview`; elsewhere `.clearPreview`; when the play stopped meanwhile `.clearPreview` and
//     `.explain(stageReason)`. A press never previewed sends nothing (spec edge case);
//   - a release that moved 10 points or more but never 16: nothing.
// - Two fingers: a second finger cancels a one-finger gesture (`.clearPreview` and `.grab(nil)` as needed, nothing
//   else) and the two fingers are decided once by `StarlightSurveyorsPinch.decide(startDistance:distance:meanTravel:)`
//   (state `twoFingers` until then): a pinch (state `pinching`) previews its zoom steps
//   (`StarlightSurveyorsPinch.steps(ratio:)`) at each change while the touch-down snapshot plays (outside playing it
//   explains the stage reason once) and, when the first of the two fingers lifts, sends the accepted steps on the
//   releasing snapshot, then `.clearPreview`; an orbit (state `orbiting`) turns the touch-down orbit by the two
//   fingers' mean travel since they went down (yaw += Δx / width × 90°, pitch −= Δy / height × 60°, clamped), sent as
//   `[.orbit(o)]` when it differs from the orbit passed. A third or later finger is ignored. Lifting one of the two
//   ends the gesture: `cancelled` until every finger has lifted. A `.cancelled` phase sends no kernel action (only
//   `.clearPreview` and `.grab(nil)` as needed). ``cancel()`` sends nothing.
//
// Only event timestamps are read, never a clock; no random source. Kernel actions (`.send`) and previews are produced
// only while playing; inspection and orbit in any stage; the kernel still applies its own rules to every action sent.
// Presentation only: the controller never holds the kernel; the presenter applies the presentation actions through the
// adapter and computes a preview's report with `StarlightSurveyorsExperienceCore.preview(_:)`. The controller calls
// only the picker's, sweep's and pinch's contracts, the kernel's change rule (`StarlightSurveyorsPlay.changed`,
// `spends`) and the snapshot (level, stage, pose, locks, actions left, inspection).
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// What a Starlight Surveyors gesture asks for (feature 544, R02-G25-04). One `send` per single step; presentation
/// actions are applied through the adapter by the presenter.
public enum StarlightSurveyorsGestureAction: Sendable, Equatable {
    /// Send the adapter control with `values`: `gimbal.turn` [axis, ±1], `zoom.step` [±1], `checkpoint.lock` or
    /// `checkpoint.unlock` []. Produced only while playing.
    case send(String, [Double])
    /// The gesture would make these single kernel steps; the presenter previews them (presentation only).
    case preview([StarlightSurveyorsAction])
    /// The presenter drops its preview.
    case clearPreview
    /// The ring of an axis is grabbed (nil: released); presentation only.
    case grab(StarlightSurveyorsAxis?)
    /// Inspect a target, or clear the inspection with nil (presentation only; any stage).
    case inspect(StarlightSurveyorsInspection?)
    /// The camera turned to this orbit (two fingers; clamped); the presenter stores and redraws it.
    case orbit(StarlightSurveyorsViewOrbit)
    /// The camera returns to the authored view (a double tap on empty space).
    case resetView
    /// Why the gesture does nothing or stopped (a stage, a refusal, the zoom already set, a drag off the rings).
    case explain(String)
}

/// Turns pointer events into Starlight Surveyors gesture actions (feature 544), deterministic for the same events. See
/// the file header for the rules.
public struct StarlightSurveyorsGestureController: Sendable {
    /// The state of the gesture controller.
    public enum State: Sendable, Equatable {
        /// No finger is down.
        case idle
        /// One finger went down on a gimbal ring.
        case ringPress
        /// A ring is being turned (a drag from a ring while playing).
        case turning
        /// One finger went down on a zoom dial segment.
        case dialPress
        /// One finger went down on the lock or unlock target pip.
        case pipPress
        /// One finger went down on a target that only inspects (a star mark, a lens ring, another pip).
        case inspectPress
        /// One finger went down on empty space, tracked for a double tap.
        case emptyPress
        /// Two fingers are down, not yet decided.
        case twoFingers
        /// Two fingers pinch the zoom.
        case pinching
        /// Two fingers turn the camera.
        case orbiting
        /// A gesture ended or was cancelled; nothing responds until every finger has lifted.
        case cancelled
    }

    /// The largest travel in view points of a tap, exclusive: 10 (feature 534).
    public static let tapDistance: Double = 10
    /// The smallest travel in view points of a drag: 16 (feature 534).
    public static let dragDistance: Double = 16
    /// The time in seconds (event timestamps) from touch-down at which a lift is no longer a tap and a press is
    /// decided, 0.5 (feature 534).
    public static let tapDuration: Double = 0.5
    /// The longest time in seconds between the two `.ended` events of a double tap, 0.35 (feature 534).
    public static let doubleTapWindow: Double = 0.35
    /// The largest distance in view points between the two lift points of a double tap, 22 (feature 534).
    public static let doubleTapDistance: Double = 22
    /// The yaw turn in radians for a two-finger movement across the whole view width, 90° (feature 534).
    public static let yawPerViewWidth: Double = Double.pi / 2
    /// The pitch change in radians for a two-finger movement across the whole view height, 60° (feature 534).
    public static let pitchPerViewHeight: Double = Double.pi / 3

    /// The explanation of a kernel gesture after a failed commit.
    public static let failedReason: String = "The commit failed: undo it or go to the next level"
    /// The explanation of a kernel gesture when the play is over (won, result shown).
    public static let finishedReason: String = "The play is over: go to the next level"
    /// The explanation of a kernel gesture while the level is not played (loading, tutorial, paused).
    public static let notRunningReason: String = "The level is not being played"
    /// The explanation of a drag that did not start on a gimbal ring.
    public static let emptyDragReason: String = "Start on a gimbal ring to turn it"

    /// The current gesture state (for the presenter's diagnostics).
    public private(set) var state: State = .idle

    /// The grabbed ring's axis while a turn is held; nil otherwise.
    public var grabbed: StarlightSurveyorsAxis? {
        guard let current = touch, current.grabbing, case .ring(let axis) = current.target else { return nil }
        return axis
    }

    /// The unwrapped swept angle in radians of the turn held (counter-clockwise positive); 0 otherwise.
    public var sweptAngle: Double { touch?.sweep?.swept ?? 0 }

    /// The net steps of the turn or pinch held; 0 otherwise.
    public var steps: Int {
        if let current = touch { return current.steps }
        if let current = pair, current.decision == .pinch { return current.steps }
        return 0
    }

    /// The active pointers.
    private var tracker: PointerTracker = PointerTracker()
    /// The one-finger gesture in progress.
    private var touch: Touch?
    /// The two-finger gesture in progress.
    private var pair: Pair?
    /// The last tap on empty space that may start a double tap: its lift point and its `.ended` timestamp.
    private var lastTap: (location: Vec2, time: Double)?

    /// A one-finger gesture in progress.
    private struct Touch: Sendable {
        /// The finger's pointer id.
        let pointer: Int
        /// Where the finger went down, in view points.
        let start: Vec2
        /// The touch-down timestamp.
        let time: Double
        /// The picked target.
        let target: StarlightSurveyorsPickTarget
        /// Whether the target is the lock or unlock pip.
        let actionPip: Bool
        /// The touch-down snapshot.
        let snapshot: StarlightSurveyorsSceneSnapshot
        /// The touch-down view orbit.
        let orbit: StarlightSurveyorsViewOrbit
        /// The farthest distance from `start`, points.
        var travel: Double = 0
        /// Whether the press became a drag.
        var dragging: Bool = false
        /// Whether the press was decided at a move ``tapDuration`` or more after touch-down.
        var pressed: Bool = false
        /// Whether a preview is showing.
        var previewing: Bool = false
        /// Whether `.grab(axis)` was sent.
        var grabbing: Bool = false
        /// The sweep of a turn.
        var sweep: StarlightSurveyorsSweep?
        /// The turn's net steps.
        var steps: Int = 0
        /// The reason last explained.
        var explained: String?
    }

    /// A two-finger gesture in progress.
    private struct Pair: Sendable {
        /// The two pointer ids.
        let ids: (Int, Int)
        /// Where they went down (the first finger's location when the second landed).
        let starts: (Vec2, Vec2)
        /// Their current locations.
        var points: (Vec2, Vec2)
        /// The start distance between them.
        let startDistance: Double
        /// The orbit passed when the second finger landed.
        let orbit: StarlightSurveyorsViewOrbit
        /// The snapshot when the second finger landed.
        let snapshot: StarlightSurveyorsSceneSnapshot
        /// The decision.
        var decision: StarlightSurveyorsPinch.Decision = .undecided
        /// The pinch's net steps.
        var steps: Int = 0
        /// Whether a preview is showing.
        var previewing: Bool = false
        /// Whether the stage reason was given.
        var explained: Bool = false
    }

    /// Creates an idle controller.
    public init() {}

    /// Applies one pointer event for a view of `viewSize` points showing `snapshot` (the drawn one) with the camera at
    /// `orbit`. Returns the actions the event produces (see the file header); `[]` otherwise.
    public mutating func handle(_ event: PointerEvent, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                                orbit: StarlightSurveyorsViewOrbit) -> [StarlightSurveyorsGestureAction] {
        guard tracker.handle(event) else { return [] }
        switch event.phase {
        case .began:
            return began(event, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
        case .moved:
            return moved(event, viewSize: viewSize, orbit: orbit)
        case .ended:
            return ended(event, cancelled: false, viewSize: viewSize, snapshot: snapshot)
        case .cancelled:
            return ended(event, cancelled: true, viewSize: viewSize, snapshot: snapshot)
        }
    }

    /// Drops every pointer and any gesture in progress without sending anything (a system cancel; the presenter clears
    /// its own preview and grab); the next touch starts a fresh gesture.
    public mutating func cancel() {
        tracker = PointerTracker()
        touch = nil
        pair = nil
        lastTap = nil
        state = .idle
    }

    /// The explanation of a kernel gesture in `stage` (not playing): ``failedReason`` after a failed commit,
    /// ``finishedReason`` for a won play or a shown result, ``notRunningReason`` otherwise (loading, tutorial, paused).
    public static func stageReason(_ stage: StarlightSurveyorsStage) -> String {
        switch stage {
        case .failed: return failedReason
        case .won, .result: return finishedReason
        default: return notRunningReason
        }
    }

    /// The words of the kernel's refusal `error` of `action`, followed by its reason code in parentheses: "Gimbal x is
    /// fixed in this level (r02-g25.action)", "Gimbal y stops at ±85° (r02-g25.action)", "No higher zoom in this
    /// level (r02-g25.action)" or "No lower …", "No actions are left (r02-g25.budget)", "The level is not being played
    /// (r02-g25.stage)"; any other refusal "The action is refused: <payload> (<code>)".
    public static func refusalReason(_ error: StarlightSurveyorsError, action: StarlightSurveyorsAction) -> String {
        let words: String
        switch (error, action) {
        case (.action("axis"), .turn(let axis, _)):
            words = "Gimbal " + letter(axis) + " is fixed in this level"
        case (.action("range"), _):
            words = "Gimbal y stops at ±85°"
        case (.action("zoom"), .zoom(let step)):
            words = step == .up ? "No higher zoom in this level" : "No lower zoom in this level"
        case (.action("lock"), _):
            words = "Every checkpoint is locked"
        case (.action("unlock"), _):
            words = "No checkpoint is locked"
        case (.budget, _):
            words = "No actions are left"
        case (.stage, _):
            words = notRunningReason
        case (.action(let payload), _):
            words = "The action is refused: " + payload
        default:
            words = "The action is refused"
        }
        return words + " (" + error.reasonCode + ")"
    }

    /// "The zoom is already at 2.5×" for a zoom of `quarters`.
    public static func zoomAlreadyReason(_ quarters: Int) -> String {
        "The zoom is already at " + StarlightSurveyorsPose.zoomWords(quarters)
    }

    /// How many of the single steps `actions` the kernel accepts in turn on `snapshot`'s play, and the refusal that
    /// stops them (nil when all are accepted): `.stage` outside playing; per action the change rule
    /// (`StarlightSurveyorsPlay.changed`), then `.budget` for a turn or zoom with no action left — the order of
    /// `StarlightSurveyorsPlay.apply`.
    public static func acceptedSteps(_ actions: [StarlightSurveyorsAction], snapshot: StarlightSurveyorsSceneSnapshot)
        -> (accepted: Int, refusal: StarlightSurveyorsError?) {
        guard snapshot.stage == .playing else { return (0, .stage) }
        var pose: StarlightSurveyorsPose = snapshot.pose
        var locks: [StarlightSurveyorsPose] = snapshot.locks
        var left: Int = snapshot.actionsLeft
        var accepted: Int = 0
        for action in actions {
            do throws(StarlightSurveyorsError) {
                let next: (pose: StarlightSurveyorsPose, locks: [StarlightSurveyorsPose]) =
                    try StarlightSurveyorsPlay.changed(snapshot.level, pose: pose, locks: locks, by: action)
                pose = next.pose
                locks = next.locks
            } catch {
                return (accepted, error)
            }
            if StarlightSurveyorsPlay.spends(action) {
                guard left >= 1 else { return (accepted, .budget) }
                left -= 1
            }
            accepted += 1
        }
        return (accepted, nil)
    }

    /// |`steps`| single turns of `axis`, +1 each for positive `steps`, −1 each for negative; none for 0.
    public static func turnActions(_ axis: StarlightSurveyorsAxis, steps: Int) -> [StarlightSurveyorsAction] {
        var actions: [StarlightSurveyorsAction] = []
        let step: StarlightSurveyorsStep = steps > 0 ? .up : .down
        for _ in 0..<abs(steps) { actions.append(.turn(axis, step)) }
        return actions
    }

    /// |`steps`| single zooms, up the level's list for positive `steps`, down for negative; none for 0.
    public static func zoomActions(steps: Int) -> [StarlightSurveyorsAction] {
        var actions: [StarlightSurveyorsAction] = []
        let step: StarlightSurveyorsStep = steps > 0 ? .up : .down
        for _ in 0..<abs(steps) { actions.append(.zoom(step)) }
        return actions
    }

    /// The `.send` of kernel action `action`: `gimbal.turn` [axis (0 x, 1 y, 2 z), ±1], `zoom.step` [±1],
    /// `checkpoint.lock` or `checkpoint.unlock` []; nil for the commit (never a gesture).
    public static func send(_ action: StarlightSurveyorsAction) -> StarlightSurveyorsGestureAction? {
        switch action {
        case .turn(let axis, let step): return .send("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step): return .send("zoom.step", [Double(step.rawValue)])
        case .lock: return .send("checkpoint.lock", [])
        case .unlock: return .send("checkpoint.unlock", [])
        case .commit: return nil
        }
    }

    /// The lock target: pip index L (checkpoint L + 1) with L checkpoints locked, when L < count; nil otherwise.
    public static func lockTarget(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Int? {
        let locked: Int = snapshot.locks.count
        return locked < snapshot.level.checkpoints.count ? locked : nil
    }

    /// The unlock target: pip index L − 1 (checkpoint L) with L ≥ 1 checkpoints locked; nil otherwise.
    public static func unlockTarget(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Int? {
        let locked: Int = snapshot.locks.count
        return locked >= 1 ? locked - 1 : nil
    }

    // MARK: Phases

    /// A finger went down: a first finger starts a one-finger gesture, a second cancels it and starts the two-finger
    /// gesture, a third or later is ignored.
    private mutating func began(_ event: PointerEvent, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                                orbit: StarlightSurveyorsViewOrbit) -> [StarlightSurveyorsGestureAction] {
        switch state {
        case .idle:
            if tracker.count == 1 {
                start(event, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
                return []
            }
            return secondFinger(snapshot: snapshot, orbit: orbit)
        case .twoFingers, .pinching, .orbiting, .cancelled:
            return []
        default:
            return secondFinger(snapshot: snapshot, orbit: orbit)
        }
    }

    /// A finger moved: the one-finger gesture follows it, or the two-finger gesture follows its two fingers.
    private mutating func moved(_ event: PointerEvent, viewSize: Vec2,
                                orbit: StarlightSurveyorsViewOrbit) -> [StarlightSurveyorsGestureAction] {
        if var current = touch {
            guard current.pointer == event.id else { return [] }
            let actions: [StarlightSurveyorsGestureAction] = follow(&current, to: event.location, at: event.timestamp,
                                                                    viewSize: viewSize, moving: true)
            touch = current
            return actions
        }
        guard var current = pair, Self.update(&current, event) else { return [] }
        let actions: [StarlightSurveyorsGestureAction] = followPair(&current, viewSize: viewSize, orbit: orbit)
        pair = current
        return actions
    }

    /// A finger lifted (or was cancelled): the one-finger gesture is released, the two-finger gesture ends when one of
    /// its fingers lifts, a cancelled gesture waits for the last finger.
    private mutating func ended(_ event: PointerEvent, cancelled: Bool, viewSize: Vec2,
                                snapshot: StarlightSurveyorsSceneSnapshot) -> [StarlightSurveyorsGestureAction] {
        if var current = touch {
            guard current.pointer == event.id else { return [] }
            touch = nil
            state = tracker.count == 0 ? .idle : .cancelled
            guard !cancelled else {
                lastTap = nil
                return Self.clear(&current) + Self.release(grab: &current)
            }
            let last: [StarlightSurveyorsGestureAction] = follow(&current, to: event.location, at: event.timestamp,
                                                                 viewSize: viewSize, moving: false)
            return last + release(&current, at: event, viewSize: viewSize, snapshot: snapshot)
        }
        if var current = pair {
            guard current.ids.0 == event.id || current.ids.1 == event.id else {
                if tracker.count == 0 { state = .idle }
                return []
            }
            pair = nil
            state = tracker.count == 0 ? .idle : .cancelled
            if !cancelled { _ = Self.update(&current, event) }
            return endPair(&current, cancelled: cancelled, viewSize: viewSize, snapshot: snapshot)
        }
        if tracker.count == 0 { state = .idle }
        return []
    }

    // MARK: One finger

    /// Starts a one-finger gesture: picks the touch-down point once and decides what the gesture is on.
    private mutating func start(_ event: PointerEvent, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                                orbit: StarlightSurveyorsViewOrbit) {
        var target: StarlightSurveyorsPickTarget = .empty
        if Self.usable(viewSize), event.location.isFinite {
            target = StarlightSurveyorsPicker.pick(event.location, viewSize: viewSize, snapshot: snapshot,
                                                   orbit: orbit)
        }
        var actionPip: Bool = false
        switch target {
        case .ring: state = .ringPress
        case .dial: state = .dialPress
        case .pip(let index):
            actionPip = index == Self.lockTarget(snapshot) || index == Self.unlockTarget(snapshot)
            state = actionPip ? .pipPress : .inspectPress
        case .star, .lens: state = .inspectPress
        case .empty: state = .emptyPress
        }
        touch = Touch(pointer: event.id, start: event.location, time: event.timestamp, target: target,
                      actionPip: actionPip, snapshot: snapshot, orbit: orbit)
    }

    /// `.explain(reason)` unless `reason` is the one `touch` last explained.
    private static func explain(_ touch: inout Touch, _ reason: String) -> [StarlightSurveyorsGestureAction] {
        guard touch.explained != reason else { return [] }
        touch.explained = reason
        return [.explain(reason)]
    }

    /// `.clearPreview` when `touch` shows a preview (which it then no longer does).
    private static func clear(_ touch: inout Touch) -> [StarlightSurveyorsGestureAction] {
        guard touch.previewing else { return [] }
        touch.previewing = false
        return [.clearPreview]
    }

    /// `.grab(nil)` when `touch` grabbed a ring (which it then no longer does).
    private static func release(grab touch: inout Touch) -> [StarlightSurveyorsGestureAction] {
        guard touch.grabbing else { return [] }
        touch.grabbing = false
        return [.grab(nil)]
    }

    /// Moves `touch`'s finger to `location` at event time `time` (a non-finite location changes nothing): the travel
    /// grows; a press reaching ``dragDistance`` becomes a drag, decided once; a turn follows the finger; a press held
    /// ``tapDuration`` is decided at a move. When `moving` is false (the release point) a turn's steps are updated but
    /// never previewed and no press is decided.
    private mutating func follow(_ touch: inout Touch, to location: Vec2, at time: Double, viewSize: Vec2,
                                 moving: Bool) -> [StarlightSurveyorsGestureAction] {
        guard location.isFinite, touch.start.isFinite else { return [] }
        touch.travel = max(touch.travel, (location - touch.start).length)
        let starting: Bool = !touch.dragging && touch.travel >= Self.dragDistance
        if starting { touch.dragging = true }
        let playing: Bool = touch.snapshot.stage == .playing
        if touch.dragging {
            guard case .ring(let axis) = touch.target else {
                guard starting else { return [] }
                let reason: String = playing ? Self.emptyDragReason : Self.stageReason(touch.snapshot.stage)
                return Self.clear(&touch) + Self.explain(&touch, reason)
            }
            guard playing else {
                guard starting else { return [] }
                return Self.explain(&touch, Self.stageReason(touch.snapshot.stage))
            }
            var actions: [StarlightSurveyorsGestureAction] = []
            if starting {
                if moving { state = .turning }
                if let centre = StarlightSurveyorsPicker.centre(viewSize: viewSize, orbit: touch.orbit) {
                    touch.sweep = StarlightSurveyorsSweep(centre: centre, start: touch.start)
                }
                if moving {
                    touch.grabbing = true
                    actions.append(.grab(axis))
                }
            }
            guard let sweep = touch.sweep else { return actions }
            let advanced: StarlightSurveyorsSweep = sweep.advanced(to: location)
            touch.sweep = advanced
            let steps: Int = advanced.steps
            guard steps != touch.steps else { return actions }
            touch.steps = steps
            guard moving else { return actions }
            if steps == 0 { return actions + Self.clear(&touch) }
            touch.previewing = true
            return actions + [.preview(Self.turnActions(axis, steps: steps))]
        }
        let held: Double = time - touch.time
        guard moving, !touch.pressed, held.isFinite, held >= Self.tapDuration else { return [] }
        touch.pressed = true
        switch touch.target {
        case .dial(let segment):
            guard playing else { return Self.explain(&touch, Self.stageReason(touch.snapshot.stage)) }
            let steps: Int = segment - Self.zoomIndex(touch.snapshot)
            guard steps != 0 else { return Self.explain(&touch, Self.zoomAlreadyReason(touch.snapshot.pose.zoom)) }
            touch.previewing = true
            return [.preview(Self.zoomActions(steps: steps))]
        case .pip(let index) where touch.actionPip:
            guard playing else { return Self.explain(&touch, Self.stageReason(touch.snapshot.stage)) }
            touch.previewing = true
            return [.preview([Self.pipAction(index, touch.snapshot)])]
        default:
            return []
        }
    }

    /// The release actions of the one-finger gesture `touch` lifted by `event` (its last move already followed) in a
    /// view of `viewSize`; `snapshot` is the releasing snapshot.
    private mutating func release(_ touch: inout Touch, at event: PointerEvent, viewSize: Vec2,
                                  snapshot: StarlightSurveyorsSceneSnapshot) -> [StarlightSurveyorsGestureAction] {
        let tap: Bool = isTap(touch, at: event)
        if case .empty = touch.target {
            guard tap else {
                lastTap = nil
                return []
            }
            guard secondTap(at: event) else {
                lastTap = (event.location, event.timestamp)
                return []
            }
            lastTap = nil
            return [.resetView]
        }
        lastTap = nil
        let playing: Bool = snapshot.stage == .playing
        let wasPlaying: Bool = touch.snapshot.stage == .playing
        if touch.dragging {
            guard case .ring(let axis) = touch.target, wasPlaying, touch.sweep != nil || touch.grabbing else {
                return Self.clear(&touch)
            }
            guard playing else {
                return Self.clear(&touch) + Self.release(grab: &touch) + [.explain(Self.stageReason(snapshot.stage))]
            }
            let actions: [StarlightSurveyorsAction] = Self.turnActions(axis, steps: touch.steps)
            return Self.sends(actions, snapshot: snapshot) { sends, explain in
                sends + Self.clear(&touch) + Self.release(grab: &touch) + explain
            }
        }
        if tap {
            switch touch.target {
            case .ring(let axis):
                return [Self.inspect(.gimbal(axis), touch.snapshot)]
            case .star(let index, _):
                return [Self.inspect(.star(index), touch.snapshot)]
            case .lens(let index):
                return [Self.inspect(.lens(index), touch.snapshot)]
            case .pip(let index):
                guard touch.actionPip else { return [Self.inspect(.checkpoint(index), touch.snapshot)] }
                guard wasPlaying else {
                    return [Self.inspect(.checkpoint(index), touch.snapshot),
                            .explain(Self.stageReason(touch.snapshot.stage))]
                }
                guard releasesOverSameTarget(touch, at: event.location, viewSize: viewSize) else { return [] }
                guard playing else { return [.explain(Self.stageReason(snapshot.stage))] }
                guard let send = Self.send(Self.pipAction(index, touch.snapshot)) else { return [] }
                return [send]
            case .dial(let segment):
                guard wasPlaying else { return [.explain(Self.stageReason(touch.snapshot.stage))] }
                guard releasesOverSameTarget(touch, at: event.location, viewSize: viewSize) else { return [] }
                guard playing else { return [.explain(Self.stageReason(snapshot.stage))] }
                return Self.dialSends(segment, snapshot: snapshot) { sends, explain in sends + explain }
            case .empty:
                return []
            }
        }
        if touch.previewing {
            guard releasesOverSameTarget(touch, at: event.location, viewSize: viewSize) else {
                return Self.clear(&touch)
            }
            guard playing else { return Self.clear(&touch) + [.explain(Self.stageReason(snapshot.stage))] }
            switch touch.target {
            case .dial(let segment):
                return Self.dialSends(segment, snapshot: snapshot) { sends, explain in
                    sends + Self.clear(&touch) + explain
                }
            case .pip(let index):
                guard let send = Self.send(Self.pipAction(index, touch.snapshot)) else { return Self.clear(&touch) }
                return [send] + Self.clear(&touch)
            default:
                return Self.clear(&touch)
            }
        }
        let held: Double = event.timestamp - touch.time
        guard held.isFinite, held >= Self.tapDuration, !wasPlaying else { return [] }
        switch touch.target {
        case .dial: return Self.explain(&touch, Self.stageReason(touch.snapshot.stage))
        case .pip where touch.actionPip: return Self.explain(&touch, Self.stageReason(touch.snapshot.stage))
        default: return []
        }
    }

    /// The accepted sends of `actions` on `snapshot` combined by `combine` with the refusal's explanation (empty when
    /// every step is accepted).
    private static func sends(_ actions: [StarlightSurveyorsAction], snapshot: StarlightSurveyorsSceneSnapshot,
                              combine: ([StarlightSurveyorsGestureAction], [StarlightSurveyorsGestureAction])
                                  -> [StarlightSurveyorsGestureAction]) -> [StarlightSurveyorsGestureAction] {
        let result: (accepted: Int, refusal: StarlightSurveyorsError?) = acceptedSteps(actions, snapshot: snapshot)
        var sends: [StarlightSurveyorsGestureAction] = []
        for index in 0..<result.accepted {
            if let send = send(actions[index]) { sends.append(send) }
        }
        var explain: [StarlightSurveyorsGestureAction] = []
        if let refusal = result.refusal, result.accepted < actions.count {
            explain = [.explain(refusalReason(refusal, action: actions[result.accepted]))]
        }
        return combine(sends, explain)
    }

    /// The sends of a dial tap or press on `segment` on `snapshot` (the zoom already set explained instead), combined
    /// by `combine`.
    private static func dialSends(_ segment: Int, snapshot: StarlightSurveyorsSceneSnapshot,
                                  combine: ([StarlightSurveyorsGestureAction], [StarlightSurveyorsGestureAction])
                                      -> [StarlightSurveyorsGestureAction]) -> [StarlightSurveyorsGestureAction] {
        let steps: Int = segment - zoomIndex(snapshot)
        guard steps != 0 else { return combine([], [.explain(zoomAlreadyReason(snapshot.pose.zoom))]) }
        return sends(zoomActions(steps: steps), snapshot: snapshot, combine: combine)
    }

    /// The lock for the lock target pip, the unlock for the unlock target (`index` is one of them in `snapshot`).
    private static func pipAction(_ index: Int, _ snapshot: StarlightSurveyorsSceneSnapshot)
        -> StarlightSurveyorsAction {
        index == lockTarget(snapshot) ? .lock : .unlock
    }

    /// `.inspect(target)`, or `.inspect(nil)` when `target` is already inspected in `snapshot`.
    private static func inspect(_ target: StarlightSurveyorsInspection,
                                _ snapshot: StarlightSurveyorsSceneSnapshot) -> StarlightSurveyorsGestureAction {
        .inspect(snapshot.inspected == target ? nil : target)
    }

    /// The position of the current zoom in the level's list (0 when it is not listed).
    private static func zoomIndex(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Int {
        snapshot.level.zooms.firstIndex(of: snapshot.pose.zoom) ?? 0
    }

    /// Whether `point` picks `touch`'s target again with the touch-down snapshot and orbit.
    private func releasesOverSameTarget(_ touch: Touch, at point: Vec2, viewSize: Vec2) -> Bool {
        guard Self.usable(viewSize), point.isFinite else { return false }
        let again: StarlightSurveyorsPickTarget = StarlightSurveyorsPicker.pick(point, viewSize: viewSize,
                                                                                snapshot: touch.snapshot,
                                                                                orbit: touch.orbit)
        return again == touch.target
    }

    /// Whether a tap on empty space lifted by `event` is the second tap of a double tap.
    private func secondTap(at event: PointerEvent) -> Bool {
        guard let last = lastTap else { return false }
        let gap: Double = event.timestamp - last.time
        return gap >= 0 && gap <= Self.doubleTapWindow
            && (event.location - last.location).length <= Self.doubleTapDistance
    }

    /// Whether `touch` lifted by `event` is a tap: not a drag, under ``tapDistance`` of travel, lifted less than
    /// ``tapDuration`` after touch-down (finite timestamps and location).
    private func isTap(_ touch: Touch, at event: PointerEvent) -> Bool {
        let held: Double = event.timestamp - touch.time
        return !touch.dragging && touch.travel < Self.tapDistance && held.isFinite && held >= 0
            && held < Self.tapDuration && event.location.isFinite
    }

    // MARK: Two fingers

    /// Cancels any one-finger gesture for a second finger (sending only `.clearPreview` and `.grab(nil)` as needed)
    /// and starts the two-finger gesture from the first two fingers down.
    private mutating func secondFinger(snapshot: StarlightSurveyorsSceneSnapshot,
                                       orbit: StarlightSurveyorsViewOrbit) -> [StarlightSurveyorsGestureAction] {
        var actions: [StarlightSurveyorsGestureAction] = []
        if var current = touch { actions = Self.clear(&current) + Self.release(grab: &current) }
        touch = nil
        lastTap = nil
        let order: [Int] = tracker.order
        guard order.count >= 2, let a = tracker.active[order[0]], let b = tracker.active[order[1]] else {
            state = .cancelled
            return actions
        }
        pair = Pair(ids: (order[0], order[1]), starts: (a, b), points: (a, b), startDistance: (a - b).length,
                    orbit: orbit, snapshot: snapshot)
        state = .twoFingers
        return actions
    }

    /// Moves the finger of `event` in `pair`; false when it is not one of the two (or the location is not finite).
    private static func update(_ pair: inout Pair, _ event: PointerEvent) -> Bool {
        guard event.location.isFinite else { return false }
        if event.id == pair.ids.0 {
            pair.points.0 = event.location
        } else if event.id == pair.ids.1 {
            pair.points.1 = event.location
        } else {
            return false
        }
        return true
    }

    /// Follows the two fingers: decides once, previews a pinch's steps at each change, turns an orbit.
    private mutating func followPair(_ pair: inout Pair, viewSize: Vec2,
                                     orbit: StarlightSurveyorsViewOrbit) -> [StarlightSurveyorsGestureAction] {
        let travel: Double = ((pair.points.0 - pair.starts.0).length + (pair.points.1 - pair.starts.1).length) / 2
        let distance: Double = (pair.points.0 - pair.points.1).length
        var actions: [StarlightSurveyorsGestureAction] = []
        if pair.decision == .undecided {
            pair.decision = StarlightSurveyorsPinch.decide(startDistance: pair.startDistance, distance: distance,
                                                           meanTravel: travel)
            switch pair.decision {
            case .pinch:
                state = .pinching
                if pair.snapshot.stage != .playing && !pair.explained {
                    pair.explained = true
                    actions.append(.explain(Self.stageReason(pair.snapshot.stage)))
                }
            case .orbit: state = .orbiting
            case .undecided: break
            }
        }
        switch pair.decision {
        case .pinch:
            guard pair.snapshot.stage == .playing, pair.startDistance > 0 else { return actions }
            let steps: Int = StarlightSurveyorsPinch.steps(ratio: distance / pair.startDistance)
            guard steps != pair.steps else { return actions }
            pair.steps = steps
            if steps == 0 {
                guard pair.previewing else { return actions }
                pair.previewing = false
                return actions + [.clearPreview]
            }
            pair.previewing = true
            return actions + [.preview(Self.zoomActions(steps: steps))]
        case .orbit:
            guard Self.usable(viewSize) else { return actions }
            let dx: Double = ((pair.points.0.x - pair.starts.0.x) + (pair.points.1.x - pair.starts.1.x)) / 2
            let dy: Double = ((pair.points.0.y - pair.starts.0.y) + (pair.points.1.y - pair.starts.1.y)) / 2
            let turned: StarlightSurveyorsViewOrbit =
                StarlightSurveyorsViewOrbit(yaw: pair.orbit.yaw + dx / viewSize.x * Self.yawPerViewWidth,
                                            pitch: pair.orbit.pitch - dy / viewSize.y * Self.pitchPerViewHeight)
                    .clamped()
            return turned == orbit ? actions : actions + [.orbit(turned)]
        case .undecided:
            return actions
        }
    }

    /// Ends the two-finger gesture when one of its fingers lifts: a pinch sends its accepted steps on the releasing
    /// `snapshot` while playing (not for a cancelled phase), then clears its preview.
    private func endPair(_ pair: inout Pair, cancelled: Bool, viewSize: Vec2,
                         snapshot: StarlightSurveyorsSceneSnapshot) -> [StarlightSurveyorsGestureAction] {
        let clear: [StarlightSurveyorsGestureAction] = pair.previewing ? [.clearPreview] : []
        guard pair.decision == .pinch, !cancelled, pair.snapshot.stage == .playing else { return clear }
        if pair.startDistance > 0 {
            pair.steps = StarlightSurveyorsPinch.steps(ratio: (pair.points.0 - pair.points.1).length
                                                           / pair.startDistance)
        }
        guard snapshot.stage == .playing else {
            return clear + [.explain(Self.stageReason(snapshot.stage))]
        }
        guard pair.steps != 0 else { return clear }
        return Self.sends(Self.zoomActions(steps: pair.steps), snapshot: snapshot) { sends, explain in
            sends + clear + explain
        }
    }

    // MARK: Helpers

    /// The axis letter, "x".
    private static func letter(_ axis: StarlightSurveyorsAxis) -> String {
        switch axis {
        case .x: return "x"
        case .y: return "y"
        case .z: return "z"
        }
    }

    /// Whether `size` is finite and positive on both axes.
    private static func usable(_ size: Vec2) -> Bool {
        size.x.isFinite && size.y.isFinite && size.x > 0 && size.y > 0
    }
}
