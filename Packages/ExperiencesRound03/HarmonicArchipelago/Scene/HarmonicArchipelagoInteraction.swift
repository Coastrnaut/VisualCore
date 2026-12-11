// HarmonicArchipelagoInteraction — feature R03-G04-06 T-R03G0406-009, T-R03G0406-011, T-R03G0406-014 (agent C)
// (FR-R03G0406-001 … 006, 010, 011; SC-R03G0406-001, 003; clarifications 2 … 5; research D2 … D5; data-model.md
// §ArchipelagoInputSettings, §ArchipelagoSelection, §ArchipelagoPendingStep, §ArchipelagoInteractionOutput,
// §ArchipelagoFeedback; contract specs/r03-g04-06-touch-and-spatial-interaction/contracts/interaction.md). The pure
// gesture controller of Harmonic Archipelago: pointer events in, normalized actions, selection, a pending step count,
// camera changes and feedback out.
//
// The gesture phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera
// map at π/600 rad per point, the ring-or-screen-x travel and the step rounding all live in the shared
// `TwistControlGesture` (clarification 4), here over `ArchipelagoGestureID` (an island control, a fixed island or a
// bridge). This file gives it one touch-down target per touch, picked once on the touch-down snapshot and camera
// (`HarmonicArchipelagoPicking`):
//   - an adjustable phase control (the crown of an island with S ≥ 2 steps): `.control(phase, twist:, limit: S − 1)`
//     with the crown's `RingTwist` about +y, or nil (screen +x travel) when the crown is edge-on, too small, or the
//     finger went down within the touch radius of its projected centre;
//   - an adjustable mode control (the rock, or the crown of an island whose only control is its mode):
//     `.control(mode, twist: nil, limit: n − 1)`, screen +x travel;
//   - a fixed control of an adjustable island (the rock of an island with one mode): `.control(mode, twist: nil,
//     limit: 0)`: a tap selects the island, a drag is refused once with the cue `lockIsland` and the fixed text and
//     discards any pending count, nothing is ever pending on it;
//   - an island fixed in both: `.selectable`: a tap selects it and announces its fixed text; a drag orbits;
//   - a membrane: `.selectable`: a tap selects its bridge and announces its reading; a drag orbits;
//   - a stone part, the storm: `.blocker` (a drag orbits, a tap does nothing); empty space: `.empty` (a tap clears the
//     selection and the pending count, a double tap resets the view, a drag orbits).
// A twist's release sends one action through the shared `SteppedCommit` (research D4): `.tunePhase` / `.tuneMode` by
// k for k = ±1, `.setPhase(step:)` / `.setMode(index:)` to the wrapped place otherwise, nothing for k = 0. While the
// level is solved or failed, a twist explains instead (the level-ended text once per gesture). Choosing another part
// discards the pending count without spending a move; a count on one control of an island is replaced (discarded
// without a move) by input on the island's other control. A snapshot of another level (or a state of another level)
// clears the selection and the pending count; its parts only block, and a touch already down when it arrives sends
// nothing more. Non-finite locations and timestamps are ignored. The camera never touches `HarmonicArchipelagoState`;
// the controller never applies an action (the caller does, and reports refusals back through
// `rejected(_:action:state:)`). Ticks come only from the caller and times only from event timestamps and
// `time(now:)`: no clock, no randomness, no UIKit, so transcripts replay bit-identically. Nothing is persisted
// (clarification 3).
//
// R03-G06-06 T-R03G0606-035, T-R03G0606-036 (agent P1, converge round 1): the pointer set, the `suppressed` and
// `twisting` flags, the pending count and the shared arms of `handle`, `time(now:)`, `cancel()`, `choose` and `apply`
// live in the shared `TwistControlSession<ArchipelagoGestureID>`; the first snapshot's bounding sphere, the framed
// aspect and the body of `reframe(viewport:)` in the shared `SphereFramer`. This file forwards to them, in the same
// order. The shared re-frame does nothing while a pointer is down, a guard this file's copy lacked.
//
// R03-G06-06 T-R03G0606-043 (agent T, implement round 3): the touch wrappers of `handle`, `time(now:)` and `cancel()`
// (finite guard, selection cleared for another level, re-frame on a touch-down, session, apply, settle) are the shared
// `TwistTouchHandling` extension; this file supplies its requirements (``session``, ``lastState``, ``lastTick``,
// ``camera``, ``pending``, ``reframe(viewport:)``, ``apply(_:state:tick:)``, `clearTouchSelection()`,
// `twistIdleOutput()`), so they and `ArchipelagoGestureID` are public now, and builds the touch-down target.
//
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lifts M1, M2): the body of `reframe(viewport:)` is the shared
// `TwistControlSession.reframe(framer:viewport:)`, and the keyboard's reset view reads the moved flag from the
// shared `TwistControlGesture.resetView()` (InputMap.swift).
import HarmonicArchipelagoCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g04.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum ArchipelagoInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g04.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g04.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §ArchipelagoInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc (crown) or screen x (rock) per place, `touchRadius` 22 … 44 points,
/// `highlightGain` 0.0 … 1.0; every value finite. Cost: O(1). Deterministic. The camera rate (π/600 rad per point),
/// the pending clamp ±(S − 1) or ±(n − 1), the selection cap 0.40, the crown split 0.04 and the shared gesture
/// thresholds are fixed.
public struct ArchipelagoInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    public static let standard: ArchipelagoInputSettings =
        ArchipelagoInputSettings(unchecked: 24, touchRadius: 22, highlightGain: 0.5)
    /// The allowed step travel, points: 8 … 64.
    public static let stepTravelRange: ClosedRange<Double> = SceneInputRanges.stepTravel // R03-G05-06 T-009
    /// The allowed touch radius, points: 22 … 44 (22 is the shared picker's minimum).
    public static let touchRadiusRange: ClosedRange<Double> = SceneInputRanges.touchRadius // R03-G05-06 T-009
    /// The allowed highlight gain: 0.0 … 1.0.
    public static let highlightGainRange: ClosedRange<Double> = SceneInputRanges.highlightGain // R03-G05-06 T-009

    /// Travel per place, points of arc around the crown or screen x along the rock (8 … 64).
    public let stepTravel: Double
    /// The picker's screen fallback radius, the twist's minimum extent and the near-centre radius, points (22 … 44).
    public let touchRadius: Double
    /// The emission added to the selected island or membrane, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings. Checks run in the order: any non-finite value (stepTravel, touchRadius, highlightGain),
    /// then the ranges in the same field order.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``ArchipelagoInputError/setting(name:value:)`` for the first value refused in that order.
    public init(stepTravel: Double, touchRadius: Double,
                highlightGain: Double) throws(ArchipelagoInputError) {
        let fields: [(name: String, value: Double, range: ClosedRange<Double>)] = [
            ("stepTravel", stepTravel, Self.stepTravelRange),
            ("touchRadius", touchRadius, Self.touchRadiusRange),
            ("highlightGain", highlightGain, Self.highlightGainRange),
        ]
        for field in fields where !field.value.isFinite {
            throw .setting(name: field.name, value: field.value)
        }
        // R03-G05-06 T-009: the range pass is the shared `SceneInputRanges.check`; the finite pass above stays
        // first, so a non-finite value is refused before any out-of-range one (errors unchanged).
        for field in fields where !SceneInputRanges.check(field.value, in: field.range) {
            throw .setting(name: field.name, value: field.value)
        }
        self.init(unchecked: stepTravel, touchRadius: touchRadius, highlightGain: highlightGain)
    }

    /// Settings without checks (only for constants known to be in range). Cost: O(1).
    private init(unchecked stepTravel: Double, touchRadius: Double, highlightGain: Double) {
        self.stepTravel = stepTravel
        self.touchRadius = touchRadius
        self.highlightGain = highlightGain
    }
}

/// The selected part: one island or one bridge (data-model.md §ArchipelagoSelection). Never persisted.
///
/// Range: `island(i)` with i an island of the level, `bridge(b)` with b a bridge of the level. Cost: O(1).
/// Deterministic.
public enum ArchipelagoSelection: Sendable, Equatable {
    /// Island `index` (rock and crown).
    case island(Int)
    /// The membrane of bridge `index`.
    case bridge(Int)
}

/// A pending step count: `steps` places of `control`, previewed but not yet applied.
///
/// Range: `control` an adjustable control; 1 ≤ |`steps`| ≤ places − 1 (places S for a phase, n for a mode).
/// Cost: O(1). Deterministic.
public struct ArchipelagoPendingStep: Sendable, Equatable {
    /// The control the step count applies to.
    public let control: ArchipelagoControl
    /// The signed place count, never 0.
    public let steps: Int

    /// A pending step count of `steps` places on `control`; not checked (the controller only builds valid ones).
    /// Cost: O(1).
    public init(control: ArchipelagoControl, steps: Int) {
        self.control = control
        self.steps = steps
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `ArchipelagoCue` with the island it concerns (nil when the action named no existing island), or a
/// non-empty announcement text from the fixed table (research D7, clarification 1). Cost: O(1). Deterministic.
public enum ArchipelagoFeedback: Sendable, Equatable {
    /// The cue of a refusal (`shakeIsland`, `lockIsland`, `flashBudget` or `none`) and the island of the action.
    case cue(ArchipelagoCue, island: Int?)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced.
///
/// Range: `actions` holds 0 or 1 action (one action per gesture or command); `selection` and `pending` are the
/// controller's values after the input. Cost: O(feedback). Deterministic.
public struct ArchipelagoInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [HarmonicArchipelagoAction]
    /// The selected island or bridge after the input, or nil.
    public var selection: ArchipelagoSelection?
    /// The pending step count after the input, or nil.
    public var pending: ArchipelagoPendingStep?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [ArchipelagoFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [HarmonicArchipelagoAction] = [], selection: ArchipelagoSelection? = nil,
                pending: ArchipelagoPendingStep? = nil, cameraChanged: Bool = false,
                feedback: [ArchipelagoFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The control id of the shared twist flow: an island control (adjustable or fixed), an island fixed in both, or a
/// bridge. Public only because the shared `TwistTouchHandling` names the session's id (R03-G06-06 T-R03G0606-043);
/// the rest of the public surface speaks in ``ArchipelagoControl`` and ``ArchipelagoSelection``.
///
/// Range: island and bridge indices of the level. Cost: O(1). Deterministic.
public enum ArchipelagoGestureID: Sendable, Hashable {
    /// A control of an island; its limit in the flow says whether it is fixed.
    case control(ArchipelagoControl)
    /// An island fixed in both controls (selectable only).
    case island(Int)
    /// The membrane of a bridge (selectable only).
    case bridge(Int)
}

/// The pure touch, keyboard and accessibility controller of one Harmonic Archipelago level (see the file header).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick (≤ 25 pickables) and one twist; every other event O(1) besides the shared flow. Deterministic: equal
/// input sequences give equal outputs on every platform.
public struct HarmonicArchipelagoInteraction: Sendable {
    /// The level played; island and bridge indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: HarmonicArchipelagoLevel
    /// The validated settings.
    ///
    /// Range: see ``ArchipelagoInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: ArchipelagoInputSettings
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (R03-G04-07; the shared `SphereFramer`,
    /// R03-G06-06 T-R03G0606-036).
    var framer: SphereFramer

    /// The selected island or bridge, or nil.
    public internal(set) var selection: ArchipelagoSelection?
    /// The pending step count, or nil: the shared session's pending turn on `.control(c)` (the only id it pends).
    public internal(set) var pending: ArchipelagoPendingStep? {
        get {
            guard let turn = session.pending, case .control(let control) = turn.control else { return nil }
            return ArchipelagoPendingStep(control: control, steps: turn.steps)
        }
        set {
            session.pending = newValue.map {
                (step: ArchipelagoPendingStep) -> TwistPendingTurn<ArchipelagoGestureID> in
                TwistPendingTurn<ArchipelagoGestureID>(control: .control(step.control), steps: step.steps)
            }
        }
    }

    /// The shared session over island controls, fixed islands and bridges: the twist flow (it owns the orbit), the
    /// pointers down, the `suppressed` and `twisting` flags and the pending count (R03-G06-06 T-R03G0606-035). Public
    /// for the shared `TwistTouchHandling` (T-R03G0606-043); callers other than this controller should only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<ArchipelagoGestureID>
    /// The shared twist flow of ``session`` (the keyboard path reads its orbit and resets its view).
    var gesture: TwistControlGesture<ArchipelagoGestureID> {
        get { session.gesture }
        set { session.gesture = newValue }
    }
    /// The last state seen, for the texts of outputs that come from `time(now:)`; nil before any input. Public for
    /// the shared `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: nil or any state. Cost: O(1) to read. Deterministic.
    public var lastState: HarmonicArchipelagoState?
    /// The last tick seen, for an action that would come from `time(now:)`; 0 before any pointer event. Public for
    /// the shared `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0

    /// A controller at the first view with nothing selected and nothing pending (clarification 3: nothing is
    /// restored). The orbit limits are `SphereFraming.orbitLimits(centre:radius:aspect:)` of the snapshot's bounding
    /// sphere for the view's `aspect` (width ÷ height; R03-G04-07 FR-012): for the default 1, or any aspect of 1 or
    /// wider, exactly the R03-G04-06 limits; for a portrait view the authored distance grows so every island is in
    /// view.
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its islands tune nothing); any
    /// aspect (not finite or not positive frames as 1). Cost: O(1) plus one level fingerprint. Deterministic.
    public init(level: HarmonicArchipelagoLevel, snapshot: ArchipelagoSceneSnapshot,
                settings: ArchipelagoInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.settings = settings
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<ArchipelagoGestureID>(orbit: framer.initialOrbit,
                                                                 stepTravel: settings.stepTravel)
    }

    /// The bounded camera orbit (yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r about the first snapshot's
    /// bounding sphere).
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The drawing and picking camera: `SphereFraming.camera(orbit:radius:)` of ``orbit`` with the first snapshot's
    /// bounding radius. At the authored view its target, yaw, pitch, distance and field of view equal
    /// `HarmonicArchipelagoSceneCompiler.camera(_:)`'s; only the near and far planes may differ.
    ///
    /// Range: always a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        framer.camera(orbit: session.orbit)
    }

    /// The settings to draw (research D5): `state.settings` with the pending control's island at the pending place
    /// (mode index or phase step ((v + k) mod places + places) mod places), or `state.settings` when nothing is
    /// pending. Only the pending island's mode index or step differs.
    ///
    /// Range: any state; a state of another level gives `state.settings` unchanged. Cost: O(islands).
    /// Deterministic.
    public func previewSettings(_ state: HarmonicArchipelagoState) -> ArchipelagoSettings {
        guard let pending, consistent(state) else { return state.settings }
        return HarmonicArchipelagoInputMap.preview(level: level, settings: state.settings, pending: pending)
            ?? state.settings
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch picks on `snapshot` with ``camera``; later events of the same touch use that pick
    /// and that twist whatever `snapshot` or `viewport` they carry. A snapshot or state of another level first clears
    /// the selection and the pending count. A non-finite location or timestamp is ignored (nothing changes). The first
    /// `began` of a touch (no other pointer down) re-frames for the viewport first (``reframe(viewport:)``). The body
    /// is the shared `TwistTouchHandling.handleTwistTouch` (T-R03G0606-043).
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the shared flow; a
    /// touch-down adds one pick and one twist. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: ArchipelagoSceneSnapshot,
                                state: HarmonicArchipelagoState, tick: Int) -> ArchipelagoInteractionOutput {
        let usable: Bool = belongs(snapshot) && consistent(state)
        let level: HarmonicArchipelagoLevel = self.level
        let settings: ArchipelagoInputSettings = self.settings
        return handleTwistTouch(event, viewport: viewport, state: state, tick: tick, usable: usable,
                                ended: Self.hasEnded(state.status), target: {
            (view: OrbitCamera) -> TwistTarget<ArchipelagoGestureID> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, level: level,
                             settings: settings, usable: usable)
        })
    }

    /// Selects island `island` for accessibility focus or a keyboard path (nil: focus left the parts). Choosing
    /// another part, or none, discards the pending count without spending a move; an index outside the level changes
    /// nothing.
    ///
    /// Range: any island. Cost: O(1). Deterministic.
    public mutating func select(island: Int?, state: HarmonicArchipelagoState) -> ArchipelagoInteractionOutput {
        lastState = state
        guard let island else {
            choose(nil)
            return output()
        }
        guard island >= 0, island < level.islands.count else { return output() }
        choose(.island(island))
        return output()
    }

    /// Selects bridge `bridge` for accessibility focus (nil: focus left the parts), with no announcement (the element
    /// reads itself). A pending count is discarded without a move; an index outside the level changes nothing.
    ///
    /// Range: any bridge. Cost: O(1). Deterministic.
    public mutating func select(bridge: Int?, state: HarmonicArchipelagoState) -> ArchipelagoInteractionOutput {
        lastState = state
        guard let bridge else {
            choose(nil)
            return output()
        }
        guard bridge >= 0, bridge < level.bridges.count else { return output() }
        choose(.bridge(bridge))
        return output()
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here reads its bridge or fixed island with the last state
    /// seen. A non-finite time changes nothing. The body is the shared `TwistTouchHandling.timeTwistTouch`.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> ArchipelagoInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending count, a camera gesture stops where it is. The body is the shared
    /// `TwistTouchHandling.cancelTwistTouch`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> ArchipelagoInteractionOutput {
        cancelTwistTouch()
    }

    /// Re-frames the orbit for the aspect of `viewport` (R03-G04-07 research D9, plan I7), only between touches (a
    /// view calls it on layout; `handle` calls it on a touch-down with no other touch): when the
    /// adapted aspect differs from the framed one, the limits become `SphereFraming.orbitLimits(centre:radius:aspect:)`
    /// of the new aspect; an orbit still at its authored view moves to the new first view, a moved orbit keeps its
    /// yaw, pitch and distance (clamped into the new ranges), through the shared
    /// `SphereFraming.reframed(_:centre:radius:aspect:)` (R03-G06-06 research D8, lift L7). An aspect of 1 or wider
    /// framed as before is a no-op, so landscape transcripts are unchanged. With a pointer down it does nothing, so a
    /// resize during a gesture loses or doubles nothing (the shared `SphereFramer.reframe(_:viewport:pointersDown:)`,
    /// R03-G06-06 T-R03G0606-036); since R03-G08-06 (lift M1) the whole body is the shared
    /// `TwistControlSession.reframe(framer:viewport:)`. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport) // R03-G08-06 lift M1
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down (the file header); a snapshot or state of another level turns every
    /// part into a blocker. Cost: one pick and one twist. Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: ArchipelagoSceneSnapshot,
                            camera: OrbitCamera, level: HarmonicArchipelagoLevel, settings: ArchipelagoInputSettings,
                            usable: Bool) -> TwistTarget<ArchipelagoGestureID> {
        let pick: (target: ArchipelagoPickTarget, point: Vec3?) = HarmonicArchipelagoPicking.target(
            at: event.location, viewport: viewport, camera: camera,
            pickables: HarmonicArchipelagoPicking.pickables(snapshot), level: level,
            touchRadius: settings.touchRadius)
        if !usable {
            if case .empty = pick.target { return .empty }
            return .blocker
        }
        switch pick.target {
        case .control(let control):
            let limit: Int = control.places(in: level) - 1
            guard control.kind == .phase else { return .control(.control(control), twist: nil, limit: limit) }
            // Research D3: a finger down within the touch radius of the centre cannot read a twist (the shared
            // `RingTwist.usable(at:touchRadius:)`, R03-G06-06 lift L1).
            let twist: RingTwist? = HarmonicArchipelagoPicking.twist(island: control.island, level: level,
                                                                     viewport: viewport, camera: camera,
                                                                     minimumExtent: settings.touchRadius)?
                .usable(at: event.location, touchRadius: settings.touchRadius)
            return .control(.control(control), twist: twist, limit: limit)
        case .fixedControl(let control):
            return .control(.control(control), twist: nil, limit: 0)
        case .island(let island):
            return .selectable(.island(island))
        case .bridge(let bridge):
            return .selectable(.bridge(bridge))
        case .blocker:
            return .blocker
        case .empty:
            return .empty
        }
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the pending count, the actions and the feedback.
    /// `state` (nil: the level's start) supplies the current value of a commit and the readings. Public for the shared
    /// `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: any flow output. Cost: O(events) plus a reading. Deterministic.
    public mutating func apply(_ result: TwistGestureOutput<ArchipelagoGestureID>, state: HarmonicArchipelagoState?,
                        tick: Int) -> ArchipelagoInteractionOutput {
        var actions: [HarmonicArchipelagoAction] = []
        var feedback: [ArchipelagoFeedback] = []
        let shown: ArchipelagoSettings = shownSettings(state)
        for event in result.events {
            switch event {
            case .select(let id):
                guard !session.suppressed else { continue }
                switch id {
                case .control(let control):
                    guard control.island >= 0, control.island < level.islands.count else { continue }
                    choose(.island(control.island))
                case .island(let island):
                    guard island >= 0, island < level.islands.count else { continue }
                    choose(.island(island))
                    feedback.append(.announce(HarmonicArchipelagoInputMap.fixedText(island, level: level,
                                                                                    settings: shown)))
                case .bridge(let bridge):
                    guard bridge >= 0, bridge < level.bridges.count else { continue }
                    choose(.bridge(bridge))
                    feedback.append(.announce(HarmonicArchipelagoInputMap.bridgeReading(bridge, level: level,
                                                                                        settings: shown)))
                }
            case .pending(let id, let steps):
                guard !session.suppressed, case .control(let control) = id, control.isAdjustable(in: level) else {
                    continue
                }
                if selection != .island(control.island) { choose(.island(control.island)) }
                session.pend(id, steps: steps)
            case .commit(let id, let steps):
                guard session.takeCommit(), actions.isEmpty, case .control(let control) = id,
                      let action = commitAction(control: control, steps: steps, settings: shown, tick: tick) else {
                    continue
                }
                actions.append(action)
            case .blocked(let id):
                guard !session.suppressed, case .control(let control) = id, control.island >= 0,
                      control.island < level.islands.count else { continue }
                // Input on the island's fixed control discards a count pending on its other control.
                session.discardPending()
                feedback.append(.cue(.lockIsland, island: control.island))
                feedback.append(.announce(HarmonicArchipelagoInputMap.fixedText(control.island, level: level,
                                                                                settings: shown)))
            case .discardPending:
                session.discardPending()
            case .clearSelection:
                choose(nil)
            case .explain:
                guard !session.suppressed else { continue }
                let status: ArchipelagoStatus = state?.status ?? .playing
                feedback.append(.announce(HarmonicArchipelagoInputMap.levelEndedText(status)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    // MARK: - Controls and selection

    /// The one action of a pending count of `steps` places on `control` at `settings` through the shared
    /// `SteppedCommit` (research D4): places S and the current step for a phase, places n and the current mode index
    /// for a mode; `.step(k)` → `.tunePhase` / `.tuneMode` by k, `.set(index: j)` → `.setPhase(step: j)` /
    /// `.setMode(index: j)`; nil for 0, a fixed control or an island outside the level. Cost: O(1). Deterministic.
    func commitAction(control: ArchipelagoControl, steps: Int, settings: ArchipelagoSettings,
                      tick: Int) -> HarmonicArchipelagoAction? {
        guard control.isAdjustable(in: level) else { return nil }
        let island: Int = control.island
        let places: Int = control.places(in: level)
        switch control.kind {
        case .phase:
            guard island < settings.steps.count else { return nil }
            switch SteppedCommit.resolve(current: settings.steps[island], count: steps, places: places) {
            case .step(let k)?: return .tunePhase(island: island, by: k, tick: tick)
            case .set(let index)?: return .setPhase(island: island, step: index, tick: tick)
            case nil: return nil
            }
        case .mode:
            guard island < settings.modes.count else { return nil }
            switch SteppedCommit.resolve(current: settings.modes[island], count: steps, places: places) {
            case .step(let k)?: return .tuneMode(island: island, by: k, tick: tick)
            case .set(let index)?: return .setMode(island: island, index: index, tick: tick)
            case nil: return nil
            }
        }
    }

    /// Clears the selection for input of another level and nothing else (the shared session forgets the pending count
    /// itself); `TwistTouchHandling` calls it (T-R03G0606-043).
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func clearTouchSelection() {
        selection = nil
    }

    /// Selects `part` (or nothing); a pending count on another island is discarded first (the shared
    /// `TwistControlSession.choose(keeping:)`). Cost: O(1).
    mutating func choose(_ part: ArchipelagoSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<ArchipelagoGestureID>) -> Bool in
            guard case .control(let control) = turn.control else { return false }
            return part == .island(control.island)
        })
        selection = part
    }

    /// True when `state` belongs to this level: same fingerprint and in-range settings. Cost: O(islands).
    func consistent(_ state: HarmonicArchipelagoState) -> Bool {
        state.levelFingerprint == levelFingerprint
            && HarmonicArchipelagoInputMap.valid(state.settings, level: level)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and in-range settings. Cost: O(islands).
    func belongs(_ snapshot: ArchipelagoSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint
            && HarmonicArchipelagoInputMap.valid(snapshot.settings, level: level)
    }

    /// The settings shown: those of `state` when it belongs to the level, else the level's start settings.
    /// Cost: O(islands).
    func shownSettings(_ state: HarmonicArchipelagoState?) -> ArchipelagoSettings {
        if let state, consistent(state) { return state.settings }
        return level.startSettings
    }

    /// True for a solved or failed status (only undo, redo and restart remain).
    static func hasEnded(_ status: ArchipelagoStatus) -> Bool {
        switch status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// An output with the controller's current selection and pending count.
    func output(actions: [HarmonicArchipelagoAction] = [], cameraChanged: Bool = false,
                feedback: [ArchipelagoFeedback] = []) -> ArchipelagoInteractionOutput {
        ArchipelagoInteractionOutput(actions: actions, selection: selection, pending: pending,
                                     cameraChanged: cameraChanged, feedback: feedback)
    }

    /// The output of an input that changes nothing (`TwistTouchHandling`, T-R03G0606-043): `output()`
    /// with no action, no camera change and no feedback.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> ArchipelagoInteractionOutput {
        output()
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session (T-R03G0606-043).
extension HarmonicArchipelagoInteraction: TwistTouchHandling {}

/// The actions and pending turn the shared touch wrappers read and write (T-R03G0606-043).
extension ArchipelagoInteractionOutput: TwistTouchOutput {}
