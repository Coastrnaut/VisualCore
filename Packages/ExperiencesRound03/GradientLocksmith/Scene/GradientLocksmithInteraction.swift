// GradientLocksmithInteraction — feature R03-G06-06 T-R03G0606-016, T-R03G0606-018, T-R03G0606-021 (agent I)
// (FR-R03G0606-001 … 006, 010, 011; SC-R03G0606-001, 003; clarifications 1 … 3, 6, 7; research D1, D3 … D5; plan
// §Architecture, §Fail-closed paths; data-model.md §LockInputSettings, §LockSelection, §LockPendingTurn,
// §GradientLocksmithInteraction, §LockInteractionOutput; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md §GradientLocksmithScene). The pure gesture
// controller of Gradient Locksmith: pointer events in, normalized actions, selection, a pending turn, camera changes
// and feedback out.
//
// The touch phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera map
// at π/600 rad per point, the ring-or-screen-x travel and the step rounding all live in the shared
// `TwistControlGesture<LockControl>`, used unchanged (research D1). This file gives it one touch-down target per touch,
// picked once on the touch-down snapshot and camera (`GradientLocksmithPicking`):
//   - free wheel w: `.control(.wheel(w), twist:, limit: 1)` with the ring of `GradientLocksmithPicking.twist`, dropped
//     by `RingTwist.usable(at:touchRadius:)` when the finger went down within the touch radius of the projected lock
//     centre (screen +x travel then); a tap selects w and reads it; a twist previews ±1 at most and its release sends
//     one `.turn(wheel: w, direction: k, control: "wheel.<w>", tick:)` through `SteppedCommit.resolve` (`.step(k)`;
//     a `.set` or nil sends nothing: it cannot occur with limit 1, and fails closed);
//   - fixed or geared wheel w: `.control(.wheel(w), twist: nil, limit: 0)`: a tap selects and reads it; a drag is
//     blocked once with the cue the rules would give (`lockWheel` or `showDriver(wheel: d)`) and its text, then
//     orbits; no action;
//   - pin p: `.selectable(.pin(p))`: a tap selects and reads it; a drag orbits;
//   - belt of geared wheel w: `.selectable(.wheel(w))`: a tap selects and reads the geared wheel; a drag orbits;
//   - the hub: `.blocker`; empty space: `.empty` (a tap clears the selection and the pending turn, a double tap resets
//     the view, a drag orbits).
// While the level is solved or failed, a twist explains instead (the shared level-ended text, once per gesture).
// Choosing another part discards the pending turn without spending a move. A snapshot or a state of another level
// clears the selection and the pending turn; its parts only block, and a touch already down when it arrives sends
// nothing more. Non-finite locations and timestamps are ignored. The camera and the preview never touch
// `GradientLocksmithState`; the controller never applies an action (the caller does, and reports back through
// `accepted(_:state:)` and `rejected(_:action:state:)`, GradientLocksmithInputMap.swift). Ticks come only from the
// caller and times only from event timestamps and `time(now:)`: no clock, no randomness, no UIKit, so transcripts
// replay bit-identically. Nothing is persisted (clarification: selection, pending turn and camera live per session).
//
// R03-G06-06 T-R03G0606-035, T-R03G0606-036 (agent P1, converge round 1): the pointer set, the `suppressed` and
// `twisting` flags, the pending turn and the shared arms of `handle`, `time(now:)`, `cancel()`, `choose` and `apply`
// live in the shared `TwistControlSession<LockControl>`; the first snapshot's bounding sphere, the framed aspect and
// the body of `reframe(viewport:)` in the shared `SphereFramer`. This file forwards to them, in the same order.
//
// R03-G06-06 T-R03G0606-043 (agent T, implement round 3): the touch wrappers of `handle`, `time(now:)` and `cancel()`
// (finite guard, selection cleared for another level, re-frame on a touch-down, session, apply, settle) are the shared
// `TwistTouchHandling` extension; this file supplies its requirements (``session``, ``lastState``, ``lastTick``,
// ``camera``, ``pending``, ``reframe(viewport:)``, ``apply(_:state:tick:)``, `clearTouchSelection()`,
// `twistIdleOutput()`), so they are public now, and builds the touch-down target.
//
// R03-G07-06 T-R03G0706-009 (research D8, lifts L6, L7): the twist-start test of `apply` is the shared
// `TwistGestureOutput.startsTwist(at:)` and the commit mapping of `commitAction` the shared
// `SteppedCommit.unitStep(current:count:places:)`; the pending guard `abs(count) <= 1` (0 accepted) stays here.
//
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lifts M1, M2): the body of `reframe(viewport:)` is the shared
// `TwistControlSession.reframe(framer:viewport:)`, and the keyboard's reset view reads the moved flag from the
// shared `TwistControlGesture.resetView()` (InputMap.swift).
import GradientLocksmithCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g06.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum LockInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g06.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g06.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §LockInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc per step, `touchRadius` 22 … 44 points, `highlightGain` 0.0 … 1.0 (the
/// shared `SceneInputRanges`); every value finite. Cost: O(1). Deterministic. The camera rate (π/600 rad per point),
/// the step clamp ±1, the highlighted cap 0.40, the drag start (10 points) and the double tap interval (0.3 s) are
/// fixed.
public struct LockInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let standard: LockInputSettings = LockInputSettings(unchecked: 24, touchRadius: 22,
                                                                      highlightGain: 0.5)
    /// The allowed step travel, points of arc: 8 … 64 (`SceneInputRanges.stepTravel`).
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let stepTravelRange: ClosedRange<Double> = SceneInputRanges.stepTravel
    /// The allowed touch radius, points: 22 … 44 (`SceneInputRanges.touchRadius`; 22 is the shared picker's minimum).
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let touchRadiusRange: ClosedRange<Double> = SceneInputRanges.touchRadius
    /// The allowed highlight gain: 0.0 … 1.0 (`SceneInputRanges.highlightGain`).
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let highlightGainRange: ClosedRange<Double> = SceneInputRanges.highlightGain

    /// Twist travel round the lock per step, points of arc (8 … 64).
    public let stepTravel: Double
    /// The picker's screen fallback radius, the twist's minimum extent and the near-centre radius, points (22 … 44).
    public let touchRadius: Double
    /// The emission added to the selected wheel or pin, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings through the shared `SceneInputRanges.firstRefusal` (lift L5) over the fields stepTravel,
    /// touchRadius, highlightGain in that order: a value that is not finite is refused first, then one outside its
    /// range.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``LockInputError/setting(name:value:)`` for the first value refused.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(LockInputError) {
        let refused: (name: String, value: Double)? = SceneInputRanges.firstRefusal([
            (name: "stepTravel", value: stepTravel, range: Self.stepTravelRange),
            (name: "touchRadius", value: touchRadius, range: Self.touchRadiusRange),
            (name: "highlightGain", value: highlightGain, range: Self.highlightGainRange),
        ])
        if let refused { throw .setting(name: refused.name, value: refused.value) }
        self.init(unchecked: stepTravel, touchRadius: touchRadius, highlightGain: highlightGain)
    }

    /// Settings without checks (only for constants known to be in range). Cost: O(1).
    private init(unchecked stepTravel: Double, touchRadius: Double, highlightGain: Double) {
        self.stepTravel = stepTravel
        self.touchRadius = touchRadius
        self.highlightGain = highlightGain
    }
}

/// The selected part: one wheel or one pin (data-model.md §LockSelection). Never persisted.
///
/// Range: `wheel(w)` 0 ..< W, `pin(p)` 0 ..< pins of the level. Cost: O(1). Deterministic.
public enum LockSelection: Sendable, Equatable {
    /// Wheel `index` (any kind).
    case wheel(Int)
    /// Pin `index`.
    case pin(Int)
}

/// A pending turn: `count` sectors of free wheel `wheel`, previewed but not yet applied.
///
/// Range: `wheel` a free wheel of the level; `count` −1 or +1 (the controller reports nil instead of 0). Cost: O(1).
/// Deterministic.
public struct LockPendingTurn: Sendable, Equatable {
    /// The free wheel the turn applies to.
    public let wheel: Int
    /// The signed sector count, −1 or +1.
    public let count: Int

    /// A pending turn of `count` on `wheel`; not checked (the controller only builds valid ones). Cost: O(1).
    /// Deterministic.
    public init(wheel: Int, count: Int) {
        self.wheel = wheel
        self.count = count
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `LockCue` (the rules' own cues; `showDriver` carries the driving wheel), or a non-empty announcement from
/// the fixed table of GradientLocksmithInputMap. Cost: O(1). Deterministic.
public enum LockFeedback: Sendable, Equatable {
    /// The cue of a refusal or of a blocked drag or adjustment.
    case cue(LockCue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced (data-model.md §LockInteractionOutput).
///
/// Range: `actions` holds 0 or 1 action (one action per gesture, key press or adjustment); `selection` and `pending`
/// are the controller's values after the input. Cost: O(feedback). Deterministic.
public struct LockInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [GradientLocksmithAction]
    /// The selected wheel or pin after the input, or nil.
    public var selection: LockSelection?
    /// The pending turn after the input, or nil.
    public var pending: LockPendingTurn?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [LockFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [GradientLocksmithAction] = [], selection: LockSelection? = nil,
                pending: LockPendingTurn? = nil, cameraChanged: Bool = false, feedback: [LockFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The pure touch, keyboard and accessibility controller of one Gradient Locksmith level (see the file header; the
/// keyboard, accessibility and refusal paths are in GradientLocksmithInputMap.swift).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick (≤ 12 pickables) and one ring; every other event O(1) besides the shared flow. Deterministic: equal
/// input sequences give equal outputs on every platform.
public struct GradientLocksmithInteraction: Sendable {
    /// The level played; wheel and pin indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: GradientLocksmithLevel
    /// The validated settings.
    ///
    /// Range: see ``LockInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: LockInputSettings
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`, T-R03G0606-036).
    var framer: SphereFramer

    /// The selected wheel or pin, or nil.
    ///
    /// Range: see ``LockSelection``. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: LockSelection?
    /// The pending turn, or nil: the shared session's pending turn on `.wheel(w)` (the only control it pends).
    ///
    /// Range: see ``LockPendingTurn``. Cost: O(1) to read. Deterministic.
    public internal(set) var pending: LockPendingTurn? {
        get {
            guard let turn = session.pending, case .wheel(let wheel) = turn.control else { return nil }
            return LockPendingTurn(wheel: wheel, count: turn.steps)
        }
        set {
            session.pending = newValue.map { (turn: LockPendingTurn) -> TwistPendingTurn<LockControl> in
                TwistPendingTurn<LockControl>(control: .wheel(turn.wheel), steps: turn.count)
            }
        }
    }

    /// The shared session over wheels and pins: the twist flow (it owns the orbit), the pointers down, the
    /// `suppressed` and `twisting` flags and the pending turn (T-R03G0606-035). Public for the shared
    /// `TwistTouchHandling` (T-R03G0606-043); callers other than this controller should only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<LockControl>
    /// The shared twist flow of ``session`` (the keyboard path reads its orbit and resets its view).
    var gesture: TwistControlGesture<LockControl> {
        get { session.gesture }
        set { session.gesture = newValue }
    }
    /// The last state seen, for the texts of outputs that come from `time(now:)` and `cancel()`; nil before any
    /// pointer event. Public for the shared `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: nil or any state. Cost: O(1) to read. Deterministic.
    public var lastState: GradientLocksmithState?
    /// The last tick seen, for an output that comes from `time(now:)`; 0 before any pointer event. Public for the
    /// shared `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0

    /// A controller at the first view with nothing selected and nothing pending (nothing is restored). The orbit
    /// limits are `SphereFraming.orbitLimits(centre:radius:aspect:)` of the snapshot's bounding sphere for the view's
    /// `aspect` (width ÷ height): for the default 1, or any aspect of 1 or wider, the authored limits of
    /// `GradientLocksmithSceneCompiler.camera(_:)`; for a portrait view the authored distance grows so the lock is in
    /// view.
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its parts only block); any aspect
    /// (not finite or not positive frames as 1). Cost: O(1) plus one level fingerprint. Deterministic.
    public init(level: GradientLocksmithLevel, snapshot: LockSceneSnapshot, settings: LockInputSettings = .standard,
                aspect: Double = 1) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.settings = settings
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<LockControl>(orbit: framer.initialOrbit, stepTravel: settings.stepTravel)
    }

    /// The bounded camera orbit (yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r about the first snapshot's
    /// bounding sphere, or the portrait limits of the framed aspect).
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The drawing and picking camera: `SphereFraming.camera(orbit:radius:)` of ``orbit`` with the first snapshot's
    /// bounding radius. At the authored view its target, yaw, pitch, distance and field of view equal
    /// `SphereFraming.authoredCamera(centre:radius:aspect:)`'s; only the near and far planes may differ.
    ///
    /// Range: always a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        framer.camera(orbit: session.orbit)
    }

    /// The offsets to draw while a turn is pending (research D5): `GradientLocksmithLock.turned(level, offsets:
    /// state.offsets, wheel: w, by: k)` for a pending (w, k), so the turned wheel and every wheel geared on it move;
    /// nil with nothing pending or a state of another level (the caller then draws `state.offsets`). A preview never
    /// reaches the play.
    ///
    /// Range: any state. Cost: O(W · depth). Deterministic.
    public func previewOffsets(_ state: GradientLocksmithState) -> LockOffsets? {
        guard let pending, pending.count != 0, consistent(state) else { return nil }
        return GradientLocksmithLock.turned(level, offsets: state.offsets, wheel: pending.wheel, by: pending.count)
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch (no other pointer down) re-frames the orbit for the viewport
    /// (``reframe(viewport:)``) and picks on `snapshot` with ``camera``: one pick per touch-down; later events of the
    /// same touch use that pick and that ring whatever `snapshot` or `viewport` they carry. A snapshot or state of
    /// another level first clears the selection and the pending turn. A non-finite location or timestamp is ignored
    /// (nothing changes). The body is the shared `TwistTouchHandling.handleTwistTouch` (T-R03G0606-043).
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the shared flow; a
    /// touch-down adds one pick and one ring. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: LockSceneSnapshot,
                                state: GradientLocksmithState, tick: Int) -> LockInteractionOutput {
        let usable: Bool = belongs(snapshot) && consistent(state)
        let level: GradientLocksmithLevel = self.level
        let settings: LockInputSettings = self.settings
        return handleTwistTouch(event, viewport: viewport, state: state, tick: tick, usable: usable,
                                ended: Self.hasEnded(state.status), target: {
            (view: OrbitCamera) -> TwistTarget<LockControl> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, level: level,
                             settings: settings, usable: usable)
        })
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here reads with the last state seen (the level's start
    /// before any). A non-finite time changes nothing. The body is the shared `TwistTouchHandling.timeTwistTouch`.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> LockInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending turn (the preview ends), a camera gesture stops where it is. The selection stays.
    /// The body is the shared `TwistTouchHandling.cancelTwistTouch`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> LockInteractionOutput {
        cancelTwistTouch()
    }

    /// Re-frames the orbit for the aspect of `viewport`, only between touches (a view calls it on layout; `handle`
    /// calls it on a touch-down with no other touch; with a pointer down it does nothing, so a resize during a gesture
    /// loses or doubles nothing): when the adapted aspect differs from the framed one, the orbit becomes
    /// `SphereFraming.reframed(_:centre:radius:aspect:)` (lift L7: an orbit at its authored view moves to the new
    /// first view, a moved orbit keeps its offsets and distance, clamped) and the flow is rebuilt over it. An aspect
    /// framed as before is a no-op. A viewport that is not finite or has no height changes nothing. The body is the
    /// shared `TwistControlSession.reframe(framer:viewport:)` (R03-G08-06 lift M1).
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport) // R03-G08-06 lift M1
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down (the file header): ``GradientLocksmithPicking/target(_:level:)`` of
    /// the pick on the snapshot's pickables, a free wheel's ring filled in and dropped near the projected centre; a
    /// snapshot or state of another level turns every part into a blocker. Cost: one pick and one ring.
    /// Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: LockSceneSnapshot, camera: OrbitCamera,
                            level: GradientLocksmithLevel, settings: LockInputSettings,
                            usable: Bool) -> TwistTarget<LockControl> {
        let pick: LockPick = GradientLocksmithPicking.pick(at: event.location, viewport: viewport, camera: camera,
                                                           pickables: GradientLocksmithPicking.pickables(snapshot),
                                                           level: level, touchRadius: settings.touchRadius)
        if !usable {
            if case .none = pick { return .empty }
            return .blocker
        }
        let target: TwistTarget<LockControl> = GradientLocksmithPicking.target(pick, level: level)
        guard case .control(let control, _, let limit) = target, limit >= 1, case .wheel(let wheel) = control else {
            return target
        }
        let ring: RingTwist? = GradientLocksmithPicking.twist(wheel: wheel, level: level, viewport: viewport,
                                                              camera: camera, minimumExtent: settings.touchRadius)
        return .control(control, twist: ring?.usable(at: event.location, touchRadius: settings.touchRadius),
                        limit: limit)
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the pending turn, the actions and the feedback.
    /// `state` (nil: the level's start) supplies the offsets of a commit and of a reading and the status of an
    /// explanation. A `.select` directly followed by `.pending` of the same control (the start of a twist, the shared
    /// `TwistGestureOutput.startsTwist(at:)`, R03-G07-06 lift L6) selects without reading; a tap's `.select` reads the
    /// part.
    ///
    /// Range: any flow output (a forged one included: a `.pending` or `.commit` beyond ±1 or on a wheel that is not
    /// free changes nothing and sends nothing). Cost: O(events) plus a reading. Deterministic. Public for the shared
    /// `TwistTouchHandling` (T-R03G0606-043).
    public mutating func apply(_ result: TwistGestureOutput<LockControl>, state: GradientLocksmithState?,
                        tick: Int) -> LockInteractionOutput {
        var actions: [GradientLocksmithAction] = []
        var feedback: [LockFeedback] = []
        let shown: LockOffsets = shownOffsets(state)
        let events: [TwistGestureEvent<LockControl>] = result.events
        for (index, event) in events.enumerated() {
            switch event {
            case .select(let control):
                guard !session.suppressed else { continue }
                let twistStart: Bool = result.startsTwist(at: index)
                switch control {
                case .wheel(let wheel):
                    guard wheel >= 0, wheel < level.wheels.count else { continue }
                    choose(.wheel(wheel))
                    if !twistStart {
                        feedback.append(.announce(GradientLocksmithInputMap.wheelReading(wheel, level: level,
                                                                                         offsets: shown)))
                    }
                case .pin(let pin):
                    guard pin >= 0, pin < level.pins.count else { continue }
                    choose(.pin(pin))
                    feedback.append(.announce(GradientLocksmithInputMap.pinReading(pin, level: level,
                                                                                   offsets: shown)))
                }
            case .pending(let control, let count):
                guard !session.suppressed, case .wheel(let wheel) = control, isFree(wheel), abs(count) <= 1 else {
                    continue
                }
                if selection != .wheel(wheel) { choose(.wheel(wheel)) }
                session.pend(control, steps: count)
            case .commit(let control, let count):
                guard session.takeCommit(), actions.isEmpty, case .wheel(let wheel) = control,
                      let action = commitAction(wheel: wheel, count: count, offsets: shown, tick: tick) else {
                    continue
                }
                actions.append(action)
            case .blocked(let control):
                guard !session.suppressed, case .wheel(let wheel) = control else { continue }
                feedback += blockedFeedback(wheel)
            case .discardPending:
                session.discardPending()
            case .clearSelection:
                choose(nil)
            case .explain:
                guard !session.suppressed else { continue }
                let failed: Bool = Self.isFailed(state?.status ?? .playing)
                feedback.append(.announce(SceneAnnouncements.levelEnded(failed: failed)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    // MARK: - Wheels and selection

    /// The one action of a pending count `count` on wheel `wheel` at `offsets` (research D4) through the shared
    /// `SteppedCommit.unitStep(current: r_w, count:, places: S)` (R03-G07-06 lift L7, the `.step(k)` case of
    /// `resolve`): k → `.turn(wheel:, direction: k, control: "wheel.<w>", tick:)`; nil (a `.set`: a count beyond ±1,
    /// which limit 1 never gives; or 0, an offset outside 0 … S − 1) sends nothing, as does a wheel that is not free.
    /// Cost: O(1). Deterministic.
    func commitAction(wheel: Int, count: Int, offsets: LockOffsets, tick: Int) -> GradientLocksmithAction? {
        guard isFree(wheel), wheel < offsets.wheels.count,
              let direction = SteppedCommit.unitStep(current: offsets.wheels[wheel], count: count,
                                                     places: level.sectors) else { return nil }
        return .turn(wheel: wheel, direction: direction, control: GradientLocksmithAction.controlID(wheel: wheel),
                     tick: tick)
    }

    /// The feedback of a blocked drag or adjustment on wheel `wheel` (FR-R03G0606-009): the cue the rules give for a
    /// turn of it (`lockWheel` for a fixed wheel, `showDriver(wheel: d)` for a geared one) and the refusal text of
    /// `fixedWheel` or `gearedWheel`; empty for a free wheel or an index outside the level. Cost: O(1).
    /// Deterministic.
    func blockedFeedback(_ wheel: Int) -> [LockFeedback] {
        guard wheel >= 0, wheel < level.wheels.count else { return [] }
        let lockWheel: LockWheel = level.wheels[wheel]
        let reason: LockRejectReason
        let cue: LockCue
        switch lockWheel.kind {
        case .fixed:
            reason = .fixedWheel
            cue = .lockWheel
        case .geared:
            reason = .gearedWheel
            cue = .showDriver(wheel: lockWheel.driver ?? 0)
        case .free:
            return []
        }
        var out: [LockFeedback] = [.cue(cue)]
        if let text = GradientLocksmithInputMap.refusalText(reason, wheel: wheel, level: level,
                                                            state: lastState ?? startState) {
            out.append(.announce(text))
        }
        return out
    }

    /// Clears the selection for input of another level and nothing else (the shared session forgets the pending turn
    /// itself); `TwistTouchHandling` calls it (T-R03G0606-043).
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func clearTouchSelection() {
        selection = nil
    }

    /// Selects `part` (or nothing); a pending turn on another wheel is discarded first (the shared
    /// `TwistControlSession.choose(keeping:)`). Cost: O(1).
    mutating func choose(_ part: LockSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<LockControl>) -> Bool in
            guard case .wheel(let wheel) = turn.control else { return false }
            return part == .wheel(wheel)
        })
        selection = part
    }

    /// True when `wheel` is a free wheel of the level. Cost: O(1).
    func isFree(_ wheel: Int) -> Bool {
        wheel >= 0 && wheel < level.wheels.count && level.wheels[wheel].kind == .free
    }

    /// True when `state` belongs to this level: same fingerprint and one in-range offset per wheel. Cost: O(W).
    func consistent(_ state: GradientLocksmithState) -> Bool {
        state.levelFingerprint == levelFingerprint && valid(state.offsets)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and one in-range offset per wheel.
    /// Cost: O(W).
    func belongs(_ snapshot: LockSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint && valid(snapshot.offsets)
    }

    /// True when `offsets` holds one offset per wheel, each 0 … S − 1. Cost: O(W).
    func valid(_ offsets: LockOffsets) -> Bool {
        guard offsets.wheels.count == level.wheels.count else { return false }
        for offset in offsets.wheels where offset < 0 || offset >= level.sectors { return false }
        return true
    }

    /// The offsets shown: those of `state` when it belongs to the level, else the level's start offsets.
    /// Cost: O(W).
    func shownOffsets(_ state: GradientLocksmithState?) -> LockOffsets {
        if let state, consistent(state) { return state.offsets }
        return level.startOffsets
    }

    /// The level's start state (no move spent, tick 0, playing), for texts before any state was seen. Cost: O(W).
    var startState: GradientLocksmithState {
        GradientLocksmithState(levelFingerprint: levelFingerprint, offsets: level.startOffsets, movesSpent: 0,
                               lastTick: 0, status: .playing)
    }

    /// True for a solved or failed status (only undo, redo and restart remain).
    static func hasEnded(_ status: LockStatus) -> Bool {
        switch status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// True for a failed status (the level-ended text is then the shared out-of-moves text).
    static func isFailed(_ status: LockStatus) -> Bool {
        if case .failed = status { return true }
        return false
    }

    /// An output with the controller's current selection and pending turn.
    func output(actions: [GradientLocksmithAction] = [], cameraChanged: Bool = false,
                feedback: [LockFeedback] = []) -> LockInteractionOutput {
        LockInteractionOutput(actions: actions, selection: selection, pending: pending, cameraChanged: cameraChanged,
                              feedback: feedback)
    }

    /// The output of an input that changes nothing (`TwistTouchHandling`, T-R03G0606-043): `output()`
    /// with no action, no camera change and no feedback.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> LockInteractionOutput {
        output()
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session (T-R03G0606-043).
extension GradientLocksmithInteraction: TwistTouchHandling {}

/// The actions and pending turn the shared touch wrappers read and write (T-R03G0606-043).
extension LockInteractionOutput: TwistTouchOutput {}
