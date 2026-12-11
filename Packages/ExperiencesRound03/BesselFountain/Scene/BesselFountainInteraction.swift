// BesselFountainInteraction — feature R03-G07-06 T-R03G0706-013, T-R03G0706-015, T-R03G0706-018 (agent D)
// (FR-R03G0706-001 … 006, 009 … 011; SC-R03G0706-001, 003, 005; clarifications 1 … 5, 8, 12; research D1, D3 … D5,
// D8 (lifts L6, L7); plan §Architecture, §Fail-closed paths; data-model.md §FountainInputSettings,
// §FountainSelection, §FountainPendingStep, §BesselFountainInteraction, §FountainInteractionOutput; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §BesselFountainScene). The pure gesture
// controller of Bessel Fountain: pointer events in, normalized actions, selection, a pending step, a preview setting,
// camera changes and feedback out.
//
// The touch phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera map
// at π/600 rad per point, the ring-or-screen-x travel and the step rounding all live in the shared
// `TwistControlGesture<FountainControl>`, used unchanged (research D1), around which the shared
// `TwistControlSession` keeps the pointers, the flags and the pending turn, the shared `TwistTouchHandling` wraps
// `handle`, `time(now:)` and `cancel()`, and the shared `SphereFramer` frames the orbit. This file gives the flow one
// touch-down target per touch, picked once on the touch-down snapshot and camera (`BesselFountainPicking`):
//   - steppable dial (s, d): `.control(.dial(s, d), twist:, limit: 1)`; the mode dial carries the mode ring of
//     `BesselFountainPicking.twist`, dropped by `RingTwist.usable(at:touchRadius:)` near its projected centre (screen
//     +x travel then), the level dial never has one; a tap selects the dial and reads the slot; a twist selects it
//     without reading (`TwistGestureOutput.startsTwist(at:)`, lift L6) and previews ±1 at most: the preview is
//     `BesselFountainPlay.stepped(level, setting:, slot: s, dial: d, direction: k)` when the rules accept it; when
//     they refuse (`levelLimit`, `pumpOverrun`) the preview keeps the shown setting and the refusal's cue is shown
//     once per gesture; on release an accepted k sends one `.step(slot: s, dial: d, direction: k, control:
//     "slot.<s>.<d>", tick:)` through `SteppedCommit.unitStep` (lift L7: mode current = the mode's index in the slot's
//     list, places = its length; level current = level + L, places = 2L + 1), a refused k sends nothing and
//     announces the refusal's text;
//   - locked dial (s, d): `.control(.dial(s, d), twist: nil, limit: 0)`: a tap selects and reads it; a drag is
//     blocked once with `lockSlot` and the text of `fixedSlot` or `modeLocked`, then orbits; no action;
//   - crown c, slab l: `.selectable`: a tap selects and reads it; a drag orbits;
//   - water ring k, pump: `.selectable`: a tap reads it and leaves the selection as it was; a drag orbits;
//   - the rim: `.blocker`; empty space: `.empty` (a tap clears the selection and the pending step, a double tap
//     resets the view, a drag orbits).
// While the level is solved or failed, a twist explains instead (the ended-level text, once per gesture). Choosing
// another part discards the pending step without spending a move. A snapshot or a state of another level clears the
// selection and the pending step; its parts only block, and a touch already down when it arrives sends nothing more.
// Non-finite locations and timestamps are ignored. The camera and the preview never touch `BesselFountainState`; the
// controller never applies an action (the caller does, and reports back through `accepted(_:state:)` and
// `rejected(_:action:state:)`, BesselFountainInputMap.swift). Ticks come only from the caller and times only from
// event timestamps and `time(now:)`: no clock, no randomness, no UIKit, so transcripts replay bit-identically. Nothing
// is persisted (selection, pending step and camera live per session).
//
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lifts M1, M2): the body of `reframe(viewport:)` is the shared
// `TwistControlSession.reframe(framer:viewport:)`, and the keyboard's reset view reads the moved flag from the
// shared `TwistControlGesture.resetView()` (InputMap.swift).
import BesselFountainCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g07.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum FountainInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g07.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g07.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §FountainInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc (or screen x) per step, `touchRadius` 22 … 44 points, `highlightGain`
/// 0.0 … 1.0 (the shared `SceneInputRanges`); every value finite. Cost: O(1). Deterministic. The camera rate (π/600
/// rad per point), the step clamp ±1, the dial split height b + 0.12, the highlighted cap 0.40, the drag start (10
/// points) and the double tap interval (0.3 s) are fixed.
public struct FountainInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let standard: FountainInputSettings = FountainInputSettings(unchecked: 24, touchRadius: 22,
                                                                              highlightGain: 0.5)
    /// The allowed step travel, points: 8 … 64 (`SceneInputRanges.stepTravel`).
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

    /// Sweep travel per step, points of arc round the mode ring or of screen x (8 … 64).
    public let stepTravel: Double
    /// The picker's screen fallback radius, the twist's minimum extent and the near-centre radius, points (22 … 44).
    public let touchRadius: Double
    /// The emission added to the selected beads, crown or slab, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings through the shared `SceneInputRanges.firstRefusal` over the fields stepTravel,
    /// touchRadius, highlightGain in that order: a value that is not finite is refused first, then one outside its
    /// range.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``FountainInputError/setting(name:value:)`` for the first value refused.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(FountainInputError) {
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

/// The selected part: one dial, one crown or one slab (data-model.md §FountainSelection). A water ring and the pump
/// are read, never selected. Never persisted.
///
/// Range: `dial(slot:dial:)` 0 ..< slots, `crown(c)` 0 ..< crowns, `slab(l)` 0 ..< slabs of the level. Cost: O(1).
/// Deterministic.
public enum FountainSelection: Sendable, Equatable {
    /// Dial `dial` of slot `slot` (any kind; a fixed slot's mode dial stands for its one element).
    case dial(slot: Int, dial: FountainDial)
    /// Crown `index` in level order.
    case crown(Int)
    /// Slab `index` of `BesselFountainSceneCompiler.lidSlabs`.
    case slab(Int)
}

/// A pending step: `count` steps of dial `dial` of slot `slot`, previewed but not yet applied.
///
/// Range: (`slot`, `dial`) a steppable dial of the level; `count` −1 or +1 (the controller reports nil instead of 0);
/// `refused` nil, or the reason `BesselFountainPlay.stepped` refuses the count at the shown setting (`levelLimit`,
/// `pumpOverrun`), shown once per gesture and announced on release. Cost: O(1). Deterministic.
public struct FountainPendingStep: Sendable, Equatable {
    /// The slot the step applies to.
    public let slot: Int
    /// The dial the step turns.
    public let dial: FountainDial
    /// The signed step count, −1 or +1.
    public let count: Int
    /// The rules' refusal of the count at the shown setting, or nil when it is accepted.
    public let refused: FountainRejectReason?

    /// A pending step of `count` on dial `dial` of `slot` with the refusal `refused`; not checked (the controller only
    /// builds valid ones). Cost: O(1). Deterministic.
    public init(slot: Int, dial: FountainDial, count: Int, refused: FountainRejectReason? = nil) {
        self.slot = slot
        self.dial = dial
        self.count = count
        self.refused = refused
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `FountainCue` (the rules' own cues), or a non-empty announcement from the fixed table of
/// BesselFountainInputMap. Cost: O(1). Deterministic.
public enum FountainFeedback: Sendable, Equatable {
    /// The cue of a refusal, of a blocked drag or adjustment, or of a refused pending step.
    case cue(FountainCue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced (data-model.md §FountainInteractionOutput).
///
/// Range: `actions` holds 0 or 1 action (one action per gesture, key press or adjustment); `selection` and `pending`
/// are the controller's values after the input. Cost: O(feedback). Deterministic.
public struct FountainInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [BesselFountainAction]
    /// The selected dial, crown or slab after the input, or nil.
    public var selection: FountainSelection?
    /// The pending step after the input, or nil.
    public var pending: FountainPendingStep?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [FountainFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [BesselFountainAction] = [], selection: FountainSelection? = nil,
                pending: FountainPendingStep? = nil, cameraChanged: Bool = false, feedback: [FountainFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }

    /// True when the output carries no cue and no announcement (the input view's quiet-output rule, lift L5).
    ///
    /// Range: any output. Cost: O(1). Deterministic.
    public var feedbackIsEmpty: Bool { feedback.isEmpty }
}

/// The pure touch, keyboard and accessibility controller of one Bessel Fountain level (see the file header; the
/// keyboard, accessibility and refusal paths are in BesselFountainInputMap.swift).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick (≤ 9 pickables) and one ring; every other event O(1) besides the shared flow, plus one `stepped` per
/// change of the pending count. Deterministic: equal input sequences give equal outputs on every platform.
public struct BesselFountainInteraction: Sendable {
    /// The level played; slot, crown, slab and ring indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: BesselFountainLevel
    /// The validated settings.
    ///
    /// Range: see ``FountainInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: FountainInputSettings
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The slab count of the level (`lidSlabs`), kept so selection checks cost no slab merge.
    let slabCount: Int
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// True once the current gesture has shown the cue of a refused pending step (the cue is shown once per
    /// gesture); reset on each first touch-down.
    var refusalCued: Bool = false

    /// The selected dial, crown or slab, or nil.
    ///
    /// Range: see ``FountainSelection``. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: FountainSelection?
    /// The pending step, or nil: the shared session's pending turn on `.dial(s, d)` (the only control it pends), with
    /// the rules' refusal of its count at the last state's setting (the level's start before any state).
    ///
    /// Range: see ``FountainPendingStep``. Cost: one `stepped` to read, O(slots + modes). Deterministic.
    public internal(set) var pending: FountainPendingStep? {
        get {
            guard let turn = session.pending, case .dial(let slot, let dial) = turn.control else { return nil }
            let refused: FountainRejectReason? = refusal(slot: slot, dial: dial, count: turn.steps,
                                                          setting: shownSetting(lastState))
            return FountainPendingStep(slot: slot, dial: dial, count: turn.steps, refused: refused)
        }
        set {
            session.pending = newValue.map { (step: FountainPendingStep) -> TwistPendingTurn<FountainControl> in
                TwistPendingTurn<FountainControl>(control: .dial(slot: step.slot, dial: step.dial), steps: step.count)
            }
        }
    }

    /// The shared session over dials, crowns, slabs, water rings and the pump: the twist flow (it owns the orbit), the
    /// pointers down, the `suppressed` and `twisting` flags and the pending turn. Public for the shared
    /// `TwistTouchHandling`; callers other than this controller should only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<FountainControl>
    /// The shared twist flow of ``session`` (the keyboard path reads its orbit and resets its view).
    var gesture: TwistControlGesture<FountainControl> {
        get { session.gesture }
        set { session.gesture = newValue }
    }
    /// The last state seen, for the texts of outputs that come from `time(now:)` and `cancel()` and for the pending
    /// step's refusal; nil before any input. Public for the shared `TwistTouchHandling`.
    ///
    /// Range: nil or any state. Cost: O(1) to read. Deterministic.
    public var lastState: BesselFountainState?
    /// The last tick seen, for an output that comes from `time(now:)`; 0 before any input. Public for the shared
    /// `TwistTouchHandling`.
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0

    /// A controller at the first view with nothing selected and nothing pending (nothing is restored). The orbit
    /// limits are `SphereFraming.orbitLimits(centre:radius:aspect:)` of the snapshot's bounding sphere for the view's
    /// `aspect` (width ÷ height): for the default 1, or any aspect of 1 or wider, the authored limits of
    /// `BesselFountainSceneCompiler.camera(_:)`; for a portrait view the authored distance grows so the basin is in
    /// view.
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its parts only block); any aspect
    /// (not finite or not positive frames as 1). Cost: O(lids³) for the slab count plus one level fingerprint.
    /// Deterministic.
    public init(level: BesselFountainLevel, snapshot: FountainSceneSnapshot,
                settings: FountainInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.slabCount = BesselFountainSceneCompiler.lidSlabs(level.lids).count
        self.settings = settings
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<FountainControl>(orbit: framer.initialOrbit,
                                                            stepTravel: settings.stepTravel)
    }

    /// The bounded camera orbit (yaw, pitch and distance within the limits of the first snapshot's bounding sphere,
    /// or the portrait limits of the framed aspect).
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

    /// The setting to draw while a step is pending (research D5): the success of `BesselFountainPlay.stepped(level,
    /// setting: state.setting, slot: s, dial: d, direction: k)` for a pending (s, d, k ≠ 0); nil with nothing
    /// pending, a refused count or a state of another level (the caller then draws `state.setting`). A preview never
    /// reaches the play.
    ///
    /// Range: any state. Cost: O(slots + modes). Deterministic.
    public func previewSetting(_ state: BesselFountainState) -> FountainSetting? {
        guard let turn = session.pending, turn.steps != 0, case .dial(let slot, let dial) = turn.control,
              consistent(state) else { return nil }
        switch BesselFountainPlay.stepped(level, setting: state.setting, slot: slot, dial: dial,
                                          direction: turn.steps) {
        case .success(let setting): return setting
        case .failure: return nil
        }
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch (no other pointer down) re-frames the orbit for the viewport
    /// (``reframe(viewport:)``), starts a new gesture (the refusal cue may show again) and picks on `snapshot` with
    /// ``camera``: one pick per touch-down; later events of the same touch use that pick and that ring whatever
    /// `snapshot` or `viewport` they carry. A snapshot or state of another level first clears the selection and the
    /// pending step. A non-finite location or timestamp is ignored (nothing changes). The body is the shared
    /// `TwistTouchHandling.handleTwistTouch`.
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the shared flow; a
    /// touch-down adds one pick and one ring. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: FountainSceneSnapshot,
                                state: BesselFountainState, tick: Int) -> FountainInteractionOutput {
        if event.phase == .began, session.pointers.isEmpty, event.location.isFinite, event.timestamp.isFinite {
            refusalCued = false
        }
        let usable: Bool = belongs(snapshot) && consistent(state)
        let level: BesselFountainLevel = self.level
        let settings: FountainInputSettings = self.settings
        return handleTwistTouch(event, viewport: viewport, state: state, tick: tick, usable: usable,
                                ended: Self.hasEnded(state.status), target: {
            (view: OrbitCamera) -> TwistTarget<FountainControl> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, level: level,
                             settings: settings, usable: usable)
        })
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here reads with the last state seen (the level's start
    /// before any). A non-finite time changes nothing. The body is the shared `TwistTouchHandling.timeTwistTouch`.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> FountainInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending step (the preview ends), a camera gesture stops where it is. The selection
    /// stays. The body is the shared `TwistTouchHandling.cancelTwistTouch`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> FountainInteractionOutput {
        cancelTwistTouch()
    }

    /// Re-frames the orbit for the aspect of `viewport`, only between touches (a view calls it on layout; `handle`
    /// calls it on a touch-down with no other touch; with a pointer down it does nothing, so a resize during a gesture
    /// loses or doubles nothing): when the adapted aspect differs from the framed one, the orbit becomes
    /// `SphereFraming.reframed(_:centre:radius:aspect:)` (an orbit at its authored view moves to the new first view, a
    /// moved orbit keeps its offsets and distance, clamped) and the flow is rebuilt over it. An aspect framed as
    /// before is a no-op. A viewport that is not finite or has no height changes nothing. The body is the shared
    /// `TwistControlSession.reframe(framer:viewport:)` (R03-G08-06 lift M1).
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport) // R03-G08-06 lift M1
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down (the file header): ``BesselFountainPicking/target(_:level:)`` of the
    /// pick on the snapshot's pickables, a steppable mode dial's ring filled in and dropped near the projected
    /// centre; a snapshot or state of another level turns every part into a blocker. Cost: one pick and one ring.
    /// Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: FountainSceneSnapshot,
                            camera: OrbitCamera, level: BesselFountainLevel, settings: FountainInputSettings,
                            usable: Bool) -> TwistTarget<FountainControl> {
        let pick: FountainPick = BesselFountainPicking.pick(at: event.location, viewport: viewport, camera: camera,
                                                            pickables: BesselFountainPicking.pickables(snapshot),
                                                            level: level, touchRadius: settings.touchRadius)
        if !usable {
            if case .none = pick { return .empty }
            return .blocker
        }
        let target: TwistTarget<FountainControl> = BesselFountainPicking.target(pick, level: level)
        guard case .control(let control, _, let limit) = target, limit >= 1,
              case .dial(let slot, .mode) = control else {
            return target
        }
        let ring: RingTwist? = BesselFountainPicking.twist(slot: slot, level: level, viewport: viewport,
                                                           camera: camera, minimumExtent: settings.touchRadius)
        return .control(control, twist: ring?.usable(at: event.location, touchRadius: settings.touchRadius),
                        limit: limit)
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the pending step, the actions and the feedback.
    /// `state` (nil: the level's start) supplies the setting of a commit, of a pending refusal and of a reading and
    /// the status of an explanation. A `.select` that starts a twist (`TwistGestureOutput.startsTwist(at:)`) selects
    /// without reading; a tap's `.select` of a dial, crown or slab selects and reads it; a tap's `.select` of a water
    /// ring or the pump only reads it.
    ///
    /// Range: any flow output (a forged one included: a `.pending` or `.commit` beyond ±1 or on a dial that cannot
    /// step changes nothing and sends nothing). Cost: O(events) plus a reading or one `stepped`. Deterministic.
    /// Public for the shared `TwistTouchHandling`.
    public mutating func apply(_ result: TwistGestureOutput<FountainControl>, state: BesselFountainState?,
                               tick: Int) -> FountainInteractionOutput {
        var actions: [BesselFountainAction] = []
        var feedback: [FountainFeedback] = []
        let shown: FountainSetting = shownSetting(state)
        let events: [TwistGestureEvent<FountainControl>] = result.events
        for (index, event) in events.enumerated() {
            switch event {
            case .select(let control):
                guard !session.suppressed else { continue }
                feedback += select(control, twistStart: result.startsTwist(at: index), setting: shown)
            case .pending(let control, let count):
                guard !session.suppressed, case .dial(let slot, let dial) = control,
                      BesselFountainPicking.isSteppable(slot: slot, dial: dial, level: level), abs(count) <= 1 else {
                    continue
                }
                if selection != .dial(slot: slot, dial: dial) { choose(.dial(slot: slot, dial: dial)) }
                session.pend(control, steps: count)
                if let reason = refusal(slot: slot, dial: dial, count: count, setting: shown), !refusalCued {
                    refusalCued = true
                    feedback.append(.cue(FountainCue(reason: reason)))
                }
            case .commit(let control, let count):
                guard session.takeCommit(), actions.isEmpty, case .dial(let slot, let dial) = control else {
                    continue
                }
                switch stepAction(slot: slot, dial: dial, count: count, setting: shown, tick: tick) {
                case .success(let action)?:
                    actions.append(action)
                case .failure(let reason)?:
                    if !refusalCued {
                        refusalCued = true
                        feedback.append(.cue(FountainCue(reason: reason)))
                    }
                    if let text = BesselFountainInputMap.refusalText(reason, slot: slot, level: level,
                                                                      state: state ?? startState) {
                        feedback.append(.announce(text))
                    }
                case nil:
                    continue
                }
            case .blocked(let control):
                guard !session.suppressed, case .dial(let slot, let dial) = control else { continue }
                feedback += blockedFeedback(slot: slot, dial: dial)
            case .discardPending:
                session.discardPending()
            case .clearSelection:
                choose(nil)
            case .explain:
                guard !session.suppressed else { continue }
                feedback.append(.announce(BesselFountainInputMap.endedText((state ?? startState).status)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    // MARK: - Dials and selection

    /// The feedback of a tap's or a twist start's `.select` of `control` at `setting` (the file header): a dial, crown
    /// or slab of the level is chosen (a dial read unless `twistStart`), a water ring or the pump is read only;
    /// anything outside the level changes nothing. Cost: one reading (one judgement for a crown, slab, ring or pump).
    mutating func select(_ control: FountainControl, twistStart: Bool,
                         setting: FountainSetting) -> [FountainFeedback] {
        switch control {
        case .dial(let slot, let dial):
            guard slot >= 0, slot < level.slots.count else { return [] }
            choose(.dial(slot: slot, dial: dial))
            if twistStart { return [] }
            return [.announce(BesselFountainInputMap.slotReading(slot, level: level, setting: setting))]
        case .crown(let crown):
            guard crown >= 0, crown < level.crowns.count else { return [] }
            choose(.crown(crown))
            return [.announce(BesselFountainInputMap.crownValue(crown, level: level, setting: setting))]
        case .slab(let slab):
            guard slab >= 0, slab < slabCount else { return [] }
            choose(.slab(slab))
            return [.announce(BesselFountainInputMap.slabValue(slab, level: level, setting: setting))]
        case .water(let ring):
            guard ring >= 0, ring <= level.rings else { return [] }
            return [.announce(BesselFountainInputMap.ringValue(ring, level: level, setting: setting))]
        case .pump:
            return [.announce(BesselFountainInputMap.pumpValue(level: level, setting: setting))]
        }
    }

    /// The one action of a count `count` on dial (`slot`, `dial`) at `setting` (research D4): when
    /// `BesselFountainPlay.stepped` accepts the step, `SteppedCommit.unitStep(current:count:places:)` (lift L7; mode:
    /// current the mode's index in the slot's list, places its length; level: current level + L, places 2L + 1)
    /// gives ±1 → `.success(.step(slot:, dial:, direction: ±1, control: "slot.<s>.<d>", tick:))`; when `stepped`
    /// refuses, `.failure(reason)`; nil (nothing sent: fail closed) for a count of 0, a dial that cannot step, or a
    /// `unitStep` of nil (a count beyond ±1, which limit 1 never gives, or a current outside the places).
    /// Cost: O(slots + modes). Deterministic.
    func stepAction(slot: Int, dial: FountainDial, count: Int, setting: FountainSetting,
                    tick: Int) -> Result<BesselFountainAction, FountainRejectReason>? {
        guard count != 0, BesselFountainPicking.isSteppable(slot: slot, dial: dial, level: level),
              slot < setting.slots.count else { return nil }
        switch BesselFountainPlay.stepped(level, setting: setting, slot: slot, dial: dial, direction: count) {
        case .failure(let reason):
            return .failure(reason)
        case .success:
            break
        }
        let term: DrumTerm = setting.slots[slot]
        let current: Int
        let places: Int
        switch dial {
        case .mode:
            let modes: [Int] = level.slots[slot].modes
            guard let index = modes.firstIndex(of: term.mode) else { return nil }
            current = index
            places = modes.count
        case .level:
            current = term.level + level.limit
            places = 2 * level.limit + 1
        }
        guard let direction = SteppedCommit.unitStep(current: current, count: count, places: places) else {
            return nil
        }
        return .success(.step(slot: slot, dial: dial, direction: direction,
                              control: BesselFountainAction.controlID(slot: slot, dial: dial), tick: tick))
    }

    /// The rules' refusal of `count` steps of dial (`slot`, `dial`) at `setting`: the failure of
    /// `BesselFountainPlay.stepped`, or nil for a count of 0 or an accepted step. Cost: O(slots + modes).
    /// Deterministic.
    func refusal(slot: Int, dial: FountainDial, count: Int, setting: FountainSetting) -> FountainRejectReason? {
        guard count != 0 else { return nil }
        switch BesselFountainPlay.stepped(level, setting: setting, slot: slot, dial: dial, direction: count) {
        case .success: return nil
        case .failure(let reason): return reason
        }
    }

    /// The feedback of a blocked drag or adjustment on dial (`slot`, `dial`) (FR-R03G0706-009): `lockSlot` and the
    /// refusal text of `fixedSlot` (a fixed slot) or `modeLocked` (an amplitude slot's mode dial); empty for a dial
    /// that can step or a slot outside the level. Cost: O(1). Deterministic.
    func blockedFeedback(slot: Int, dial: FountainDial) -> [FountainFeedback] {
        guard slot >= 0, slot < level.slots.count else { return [] }
        let reason: FountainRejectReason
        switch level.slots[slot].kind {
        case .fixed: reason = .fixedSlot
        case .amplitude:
            guard dial == .mode else { return [] }
            reason = .modeLocked
        case .full: return []
        }
        var out: [FountainFeedback] = [.cue(FountainCue(reason: reason))]
        if let text = BesselFountainInputMap.refusalText(reason, slot: slot, level: level,
                                                          state: lastState ?? startState) {
            out.append(.announce(text))
        }
        return out
    }

    /// Clears the selection for input of another level and nothing else (the shared session forgets the pending step
    /// itself); `TwistTouchHandling` calls it.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func clearTouchSelection() {
        selection = nil
    }

    /// Selects `part` (or nothing); a pending step on another dial is discarded first (the shared
    /// `TwistControlSession.choose(keeping:)`). Cost: O(1).
    mutating func choose(_ part: FountainSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<FountainControl>) -> Bool in
            guard case .dial(let slot, let dial) = turn.control else { return false }
            return part == .dial(slot: slot, dial: dial)
        })
        selection = part
    }

    /// True when `state` belongs to this level: same fingerprint and a valid setting. Cost: O(slots + modes).
    func consistent(_ state: BesselFountainState) -> Bool {
        state.levelFingerprint == levelFingerprint && valid(state.setting)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and a valid setting.
    /// Cost: O(slots + modes).
    func belongs(_ snapshot: FountainSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint && valid(snapshot.setting)
    }

    /// True when `setting` holds one term per slot, each mode in its slot's list and each level in −L … L.
    /// Cost: O(slots + modes).
    func valid(_ setting: FountainSetting) -> Bool {
        guard setting.slots.count == level.slots.count else { return false }
        for (index, term) in setting.slots.enumerated() {
            if !level.slots[index].modes.contains(term.mode) || abs(term.level) > level.limit { return false }
        }
        return true
    }

    /// The setting shown: that of `state` when it belongs to the level, else the level's start setting.
    /// Cost: O(slots + modes).
    func shownSetting(_ state: BesselFountainState?) -> FountainSetting {
        if let state, consistent(state) { return state.setting }
        return level.startSetting
    }

    /// The level's start state (no move spent, tick 0, playing), for texts before any state was seen.
    /// Cost: O(slots).
    var startState: BesselFountainState {
        BesselFountainState(levelFingerprint: levelFingerprint, setting: level.startSetting, movesSpent: 0,
                            lastTick: 0, status: .playing)
    }

    /// True for a solved or failed status (only undo, redo and restart remain).
    static func hasEnded(_ status: FountainStatus) -> Bool {
        switch status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// An output with the controller's current selection and pending step.
    func output(actions: [BesselFountainAction] = [], cameraChanged: Bool = false,
                feedback: [FountainFeedback] = []) -> FountainInteractionOutput {
        FountainInteractionOutput(actions: actions, selection: selection, pending: pending,
                                  cameraChanged: cameraChanged, feedback: feedback)
    }

    /// The output of an input that changes nothing (`TwistTouchHandling`): `output()` with no action, no camera
    /// change and no feedback.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> FountainInteractionOutput {
        output()
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session.
extension BesselFountainInteraction: TwistTouchHandling {}

/// The actions and pending step the shared touch wrappers read and write.
extension FountainInteractionOutput: TwistTouchOutput {}
