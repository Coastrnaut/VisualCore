// PrismSymphonyInteraction — feature R03-G03-06 T-R03G0306-009, T-R03G0306-011, T-R03G0306-014 (agent C)
// (FR-R03G0306-001 … 006, 010, 011; SC-R03G0306-001, 003; clarifications 1, 2, 4, 6, 7; research D2 … D5;
// data-model.md §PrismSymphonyInputSettings, §PrismSelection, §PrismPendingStep, §PrismInteractionOutput,
// §PrismFeedback; contract specs/r03-g03-06-touch-and-spatial-interaction/contracts/interaction.md). The pure gesture
// controller of Prism Symphony: pointer events in, normalized actions, selection, a pending step count, camera
// changes and feedback out.
//
// The gesture phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera
// map at π/600 rad per point, the ring-or-screen-x travel and the step rounding all live in the shared
// `TwistControlGesture<Int>` (clarification 6). This file gives it one touch-down target per touch, picked once on the
// touch-down snapshot and camera (`PrismSymphonyPicking`):
//   - adjustable prism p (allowed count n): `.control(p, twist:, limit: n − 1)` with the `RingTwist` about +x at the
//     touched occurrence, or nil (screen +x travel) when there is none or the finger went down within the touch
//     radius of its projected centre; a tap selects p; a twist previews k places and its release sends one action
//     (clarification 1): `.turn(prism: p, by: k)` for k = ±1, `.set(prism: p, index: ((i + k) mod n + n) mod n)`
//     otherwise, nothing for k = 0;
//   - fixed prism p: `.control(p, twist: nil, limit: 0)`: a tap announces "Prism p is fixed: transfer +δ", a drag is
//     refused once with the cue `lockPrism` and the same text; nothing is ever pending on it;
//   - chord ring j: `.selectable(100 + j)`: a tap selects it and announces its reading (clarification 8); a drag
//     orbits;
//   - a voice, the links: `.blocker` (a drag orbits, a tap does nothing); empty space: `.empty` (a tap clears the
//     selection and the pending count, a double tap resets the view, a drag orbits).
// While the level is solved or failed, a twist explains instead (the level-ended text once per gesture). Choosing
// another part discards the pending count without spending a move. A snapshot of another level (or a state of
// another level) clears the selection and the pending count; its parts only block, and a touch already down when it
// arrives sends nothing more. Non-finite locations and timestamps are ignored. The camera never touches
// `PrismSymphonyState`; the controller never applies an action (the caller does, and reports refusals back through
// `rejected(_:action:state:)`). Ticks come only from the caller and times only from event timestamps: no clock, no
// randomness, no UIKit, so transcripts replay bit-identically. Nothing here is persisted (clarification 4).
//
// R03-G06-06 T-R03G0606-035 (agent P1, converge round 1): the pointer set, the `suppressed` and `twisting` flags, the
// pending count and the shared arms of `handle`, `time(now:)`, `cancel()`, `choose` and `apply` live in the shared
// `TwistControlSession<Int>`. This file forwards to it, in the same order.
//
// R03-G06-06 T-R03G0606-043 (agent T, implement round 3): the touch wrappers of `handle`, `time(now:)` and `cancel()`
// (finite guard, selection cleared for another level, session, apply, settle) are the shared `TwistTouchHandling`
// extension; this file supplies its requirements (``session``, ``lastState``, ``lastTick``, ``camera``, ``pending``,
// ``apply(_:state:tick:)``, `clearTouchSelection()`, `twistIdleOutput()`), so they are public now, and builds the
// touch-down target. Its `reframe(viewport:)` does nothing (declared once for both protocols): the orbit is framed
// once, as before.
import PrismSymphonyCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g03.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum PrismSymphonyInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g03.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g03.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §PrismSymphonyInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc per place, `touchRadius` 22 … 44 points, `highlightGain` 0.0 … 1.0; every
/// value finite. Cost: O(1). Deterministic. The camera rate (π/600 rad per point), the pending clamp ±(n − 1), the
/// highlighted cap 0.40, the drag start (10 points) and the double tap interval (0.3 s) are fixed.
public struct PrismSymphonyInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    public static let standard: PrismSymphonyInputSettings =
        PrismSymphonyInputSettings(unchecked: 24, touchRadius: 22, highlightGain: 0.5)
    /// The allowed step travel, points of arc: 8 … 64.
    public static let stepTravelRange: ClosedRange<Double> = SceneInputRanges.stepTravel // R03-G05-06 T-009
    /// The allowed touch radius, points: 22 … 44 (22 is the shared picker's minimum).
    public static let touchRadiusRange: ClosedRange<Double> = SceneInputRanges.touchRadius // R03-G05-06 T-009
    /// The allowed highlight gain: 0.0 … 1.0.
    public static let highlightGainRange: ClosedRange<Double> = SceneInputRanges.highlightGain // R03-G05-06 T-009

    /// Twist travel around the prism per place, points of arc (8 … 64).
    public let stepTravel: Double
    /// The picker's screen fallback radius, the twist's minimum extent and the near-centre radius, points (22 … 44).
    public let touchRadius: Double
    /// The emission added to the selected prism or ring, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings; checks run in the order stepTravel, touchRadius, highlightGain.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``PrismSymphonyInputError/setting(name:value:)`` for the first value that is not finite or lies
    ///   outside its range.
    public init(stepTravel: Double, touchRadius: Double,
                highlightGain: Double) throws(PrismSymphonyInputError) {
        // R03-G06-06 T-011 (lift L5): the shared per-field check (finite and inside), same order, same error.
        if let refused = SceneInputRanges.firstRefusal([
            (name: "stepTravel", value: stepTravel, range: Self.stepTravelRange),
            (name: "touchRadius", value: touchRadius, range: Self.touchRadiusRange),
            (name: "highlightGain", value: highlightGain, range: Self.highlightGainRange),
        ]) {
            throw .setting(name: refused.name, value: refused.value)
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

/// The selected part: one adjustable prism or one chord ring (data-model.md §PrismSelection). Never persisted.
///
/// Range: `prism(p)` with p an adjustable prism of the level, `ring(j)` with j a junction of the level. Cost: O(1).
/// Deterministic.
public enum PrismSelection: Sendable, Equatable {
    /// Adjustable prism `index`.
    case prism(Int)
    /// Chord ring `index` (the junction index).
    case ring(Int)
}

/// A pending step count: `steps` places of prism `prism`, previewed but not yet applied.
///
/// Range: `prism` an adjustable prism; 1 ≤ |`steps`| ≤ n − 1 (n the prism's allowed count). Cost: O(1).
/// Deterministic.
public struct PrismPendingStep: Sendable, Equatable {
    /// The prism the step count applies to.
    public let prism: Int
    /// The signed place count, never 0.
    public let steps: Int

    /// A pending step count of `steps` places on `prism`; not checked (the controller only builds valid ones).
    /// Cost: O(1).
    public init(prism: Int, steps: Int) {
        self.prism = prism
        self.steps = steps
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `RejectCue` with the prism it concerns (nil when the action named no existing prism), or a non-empty
/// announcement text from the fixed table (research D7, clarification 8). Cost: O(1). Deterministic.
public enum PrismFeedback: Sendable, Equatable {
    /// The cue of a refusal (`shakePrism`, `lockPrism`, `flashBudget` or `none`) and the prism of the action.
    case cue(RejectCue, prism: Int?)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced.
///
/// Range: `actions` holds 0 or 1 action (one action per gesture or command); `selection` and `pending` are the
/// controller's values after the input. Cost: O(feedback). Deterministic.
public struct PrismInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [PrismSymphonyAction]
    /// The selected prism or ring after the input, or nil.
    public var selection: PrismSelection?
    /// The pending step count after the input, or nil.
    public var pending: PrismPendingStep?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [PrismFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [PrismSymphonyAction] = [], selection: PrismSelection? = nil,
                pending: PrismPendingStep? = nil, cameraChanged: Bool = false, feedback: [PrismFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The pure touch, keyboard and accessibility controller of one Prism Symphony level (see the file header).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick (≤ 34 pickables) and one twist; every other event O(1) besides the shared flow. Deterministic: equal
/// input sequences give equal outputs on every platform.
public struct PrismSymphonyInteraction: Sendable {
    /// The level played; prism and ring indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: PrismSymphonyLevel
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The validated settings.
    let settings: PrismSymphonyInputSettings
    /// The bounding radius of the first snapshot: the drawing camera's near and far planes come from it.
    let framingRadius: Double

    /// The selected adjustable prism or ring, or nil.
    public internal(set) var selection: PrismSelection?
    /// The pending step count, or nil: the shared session's pending turn (its control is the prism).
    public internal(set) var pending: PrismPendingStep? {
        get {
            guard let turn = session.pending else { return nil }
            return PrismPendingStep(prism: turn.control, steps: turn.steps)
        }
        set {
            session.pending = newValue.map { (step: PrismPendingStep) -> TwistPendingTurn<Int> in
                TwistPendingTurn<Int>(control: step.prism, steps: step.steps)
            }
        }
    }

    /// The shared session over prism ids (0 … 99) and ring ids (100 + j): the twist flow (it owns the orbit), the
    /// pointers down, the `suppressed` and `twisting` flags and the pending count (R03-G06-06 T-R03G0606-035). Public
    /// for the shared `TwistTouchHandling` (T-R03G0606-043); callers other than this controller should only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<Int>
    /// The shared twist flow of ``session`` (the keyboard path reads its orbit and resets its view).
    var gesture: TwistControlGesture<Int> {
        get { session.gesture }
        set { session.gesture = newValue }
    }
    /// The last state seen, for the texts of outputs that come from `time(now:)`; nil before any input. Public for
    /// the shared `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: nil or any state. Cost: O(1) to read. Deterministic.
    public var lastState: PrismSymphonyState?
    /// The last tick seen, for an action that would come from `time(now:)`; 0 before any pointer event. Public for
    /// the shared `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0

    /// A controller at the authored view with nothing selected and nothing pending (clarification 4: nothing is
    /// restored). The orbit limits are `SphereFraming.orbitLimits(centre:radius:)` of the snapshot's bounding sphere.
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its prisms turn nothing).
    /// Cost: O(1) plus one level fingerprint. Deterministic.
    public init(level: PrismSymphonyLevel, snapshot: PrismSceneSnapshot,
                settings: PrismSymphonyInputSettings = .standard) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.settings = settings
        self.framingRadius = snapshot.boundsRadius
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                            radius: snapshot.boundsRadius)
        self.session = TwistControlSession<Int>(orbit: BoundedOrbit(limits: limits), stepTravel: settings.stepTravel)
    }

    /// The bounded camera orbit (yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r about the first snapshot's
    /// bounding sphere).
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The drawing and picking camera: `SphereFraming.camera(orbit:radius:)` of ``orbit`` with the first snapshot's
    /// bounding radius (near 0.25 r, far distance + 2 r). At the authored view its target, yaw, pitch, distance and
    /// field of view equal `PrismSymphonySceneCompiler.camera(_:)`'s; only the near and far planes differ.
    ///
    /// Range: always a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        SphereFraming.camera(orbit: session.orbit, radius: framingRadius)
    }

    /// The settings to draw: `state.settings` with the pending prism at ((i + k) mod n + n) mod n, or `state.settings`
    /// when nothing is pending (research D5). Only the pending prism's index differs.
    ///
    /// Range: any state; a state of another level gives `state.settings` unchanged. Cost: O(prisms). Deterministic.
    public func previewSettings(_ state: PrismSymphonyState) -> PrismSettings {
        guard let pending, consistent(state), let index = shifted(prism: pending.prism, by: pending.steps,
                                                                  settings: state.settings) else {
            return state.settings
        }
        var preview: PrismSettings = state.settings
        preview.indices[pending.prism] = index
        return preview
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch picks on `snapshot` with ``camera``; later events of the same touch use that pick
    /// and that twist whatever `snapshot` or `viewport` they carry. A snapshot or state of another level first clears
    /// the selection and the pending count. A non-finite location or timestamp is ignored (nothing changes). The body
    /// is the shared `TwistTouchHandling.handleTwistTouch` (T-R03G0606-043).
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the shared flow; a
    /// touch-down adds one pick and one twist. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PrismSceneSnapshot,
                                state: PrismSymphonyState, tick: Int) -> PrismInteractionOutput {
        let usable: Bool = belongs(snapshot) && consistent(state)
        let level: PrismSymphonyLevel = self.level
        let settings: PrismSymphonyInputSettings = self.settings
        return handleTwistTouch(event, viewport: viewport, state: state, tick: tick, usable: usable,
                                ended: Self.hasEnded(state.status), target: {
            (view: OrbitCamera) -> TwistTarget<Int> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, level: level,
                             settings: settings, usable: usable)
        })
    }

    /// Selects adjustable prism `prism` for accessibility focus or a keyboard path (nil: focus left the parts).
    /// Choosing another part, or none, discards the pending count without spending a move; a fixed prism or an index
    /// outside the level changes nothing.
    ///
    /// Range: any prism. Cost: O(1). Deterministic.
    public mutating func select(prism: Int?, state: PrismSymphonyState) -> PrismInteractionOutput {
        lastState = state
        guard let prism else {
            choose(nil)
            return output()
        }
        guard isAdjustable(prism) else { return output() }
        choose(.prism(prism))
        return output()
    }

    /// Selects chord ring `ring` for accessibility focus (nil: focus left the parts), with no announcement (the
    /// element reads itself). A pending count is discarded without a move; an index outside the level changes
    /// nothing.
    ///
    /// Range: any ring. Cost: O(1). Deterministic.
    public mutating func select(ring: Int?, state: PrismSymphonyState) -> PrismInteractionOutput {
        lastState = state
        guard let ring else {
            choose(nil)
            return output()
        }
        guard ring >= 0, ring < level.junctions.count else { return output() }
        choose(.ring(ring))
        return output()
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here reads its ring with the last state seen. A
    /// non-finite time changes nothing. The body is the shared `TwistTouchHandling.timeTwistTouch`.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> PrismInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending count, a camera gesture stops where it is. The body is the shared
    /// `TwistTouchHandling.cancelTwistTouch`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> PrismInteractionOutput {
        cancelTwistTouch()
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down (the file header); a snapshot or state of another level turns every
    /// part into a blocker. Cost: one pick and one twist. Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: PrismSceneSnapshot, camera: OrbitCamera,
                            level: PrismSymphonyLevel, settings: PrismSymphonyInputSettings,
                            usable: Bool) -> TwistTarget<Int> {
        let pick: (target: PrismPickTarget, point: Vec3?) = PrismSymphonyPicking.target(
            at: event.location, viewport: viewport, camera: camera,
            pickables: PrismSymphonyPicking.pickables(snapshot), level: level, touchRadius: settings.touchRadius)
        if !usable {
            if case .empty = pick.target { return .empty }
            return .blocker
        }
        switch pick.target {
        case .prism(let prism):
            var twist: RingTwist? = nil
            if let point = pick.point {
                twist = PrismSymphonyPicking.twist(prism: prism, near: point, level: level, viewport: viewport,
                                                   camera: camera, minimumExtent: settings.touchRadius)
            }
            // Research D3: a finger down within the touch radius of the centre cannot read a twist (R03-G06-06
            // T-011, lift L1: the shared `RingTwist.usable(at:touchRadius:)`).
            twist = twist?.usable(at: event.location, touchRadius: settings.touchRadius)
            return .control(prism, twist: twist, limit: level.prisms[prism].allowed.count - 1)
        case .fixedPrism(let prism):
            return .control(prism, twist: nil, limit: 0)
        case .ring(let ring):
            return .selectable(PrismSymphonyPicking.ringBase + ring)
        case .blocker:
            return .blocker
        case .empty:
            return .empty
        }
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the pending count, the actions and the feedback.
    /// `state` (nil: the level's start) supplies the current index of a commit and the judgement of a ring reading.
    /// Public for the shared `TwistTouchHandling` (T-R03G0606-043).
    ///
    /// Range: any flow output. Cost: O(events) plus a reading. Deterministic.
    public mutating func apply(_ result: TwistGestureOutput<Int>, state: PrismSymphonyState?,
                        tick: Int) -> PrismInteractionOutput {
        var actions: [PrismSymphonyAction] = []
        var feedback: [PrismFeedback] = []
        let shown: PrismSettings = shownSettings(state)
        for event in result.events {
            switch event {
            case .select(let id):
                guard !session.suppressed else { continue }
                if id >= PrismSymphonyPicking.ringBase {
                    let ring: Int = id - PrismSymphonyPicking.ringBase
                    guard ring < level.junctions.count else { continue }
                    choose(.ring(ring))
                    feedback.append(.announce(PrismSymphonyInputMap.ringReading(ring, level: level,
                                                                                settings: shown)))
                } else if isAdjustable(id) {
                    choose(.prism(id))
                } else if id >= 0, id < level.prisms.count {
                    feedback.append(.announce(PrismSymphonyInputMap.fixedText(id, level: level)))
                }
            case .pending(let prism, let steps):
                guard !session.suppressed, isAdjustable(prism) else { continue }
                if selection != .prism(prism) { choose(.prism(prism)) }
                session.pend(prism, steps: steps)
            case .commit(let prism, let steps):
                guard session.takeCommit(), actions.isEmpty,
                      let action = commitAction(prism: prism, steps: steps, settings: shown, tick: tick) else {
                    continue
                }
                actions.append(action)
            case .blocked(let prism):
                guard !session.suppressed, prism >= 0, prism < level.prisms.count else { continue }
                feedback.append(.cue(.lockPrism, prism: prism))
                feedback.append(.announce(PrismSymphonyInputMap.fixedText(prism, level: level)))
            case .discardPending:
                session.discardPending()
            case .clearSelection:
                choose(nil)
            case .explain:
                guard !session.suppressed else { continue }
                let status: PrismStatus = state?.status ?? .playing
                feedback.append(.announce(PrismSymphonyInputMap.levelEndedText(status)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    // MARK: - Prisms and selection

    /// The one action of a pending count of `steps` places on `prism` at `settings` (clarification 1) through the
    /// shared `SteppedCommit` (R03-G04-06): a turn for ±1, a set to ((i + k) mod n + n) mod n otherwise; nil for 0,
    /// a fixed prism or an index outside the level. Cost: O(1). Deterministic.
    func commitAction(prism: Int, steps: Int, settings: PrismSettings, tick: Int) -> PrismSymphonyAction? {
        guard isAdjustable(prism), prism < settings.indices.count else { return nil }
        let places: Int = level.prisms[prism].allowed.count
        switch SteppedCommit.resolve(current: settings.indices[prism], count: steps, places: places) {
        case .step(let k)?: return .turn(prism: prism, by: k, tick: tick)
        case .set(let index)?: return .set(prism: prism, index: index, tick: tick)
        case nil: return nil
        }
    }

    /// The index `steps` places from prism `prism`'s index in `settings`, wrapped into 0 … n − 1; nil when the prism
    /// or its index is out of range. Cost: O(1). Deterministic.
    func shifted(prism: Int, by steps: Int, settings: PrismSettings) -> Int? {
        guard prism >= 0, prism < level.prisms.count, prism < settings.indices.count else { return nil }
        let count: Int = level.prisms[prism].allowed.count
        let current: Int = settings.indices[prism]
        guard count > 0, current >= 0, current < count else { return nil }
        return SteppedCommit.wrap(current + steps, places: count) // R03-G06-06 T-011 (lift L2)
    }

    /// Clears the selection for input of another level and nothing else (the shared session forgets the pending count
    /// itself); `TwistTouchHandling` calls it (T-R03G0606-043).
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func clearTouchSelection() {
        selection = nil
    }

    /// Does nothing: the orbit is framed once and never follows the aspect. Declared here because both
    /// `TwistTouchHandling` and `SceneInteractionDriving` give a no-op default and the conformance needs one witness.
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {}

    /// Selects `part` (or nothing); a pending count on another prism is discarded first (the shared
    /// `TwistControlSession.choose(keeping:)`). Cost: O(1).
    mutating func choose(_ part: PrismSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<Int>) -> Bool in part == .prism(turn.control) })
        selection = part
    }

    /// True when `prism` is a prism of the level with two or more transfers. Cost: O(1).
    func isAdjustable(_ prism: Int) -> Bool {
        prism >= 0 && prism < level.prisms.count && level.prisms[prism].isAdjustable
    }

    /// True when `state` belongs to this level: same fingerprint and one in-range index per prism. Cost: O(prisms).
    func consistent(_ state: PrismSymphonyState) -> Bool {
        state.levelFingerprint == levelFingerprint && valid(state.settings)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and one in-range index per prism.
    /// Cost: O(prisms).
    func belongs(_ snapshot: PrismSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint && valid(snapshot.settings)
    }

    /// True when `settings` holds one index per prism, each within its allowed list. Cost: O(prisms).
    func valid(_ settings: PrismSettings) -> Bool {
        guard settings.indices.count == level.prisms.count else { return false }
        for (prism, index) in settings.indices.enumerated()
        where index < 0 || index >= level.prisms[prism].allowed.count {
            return false
        }
        return true
    }

    /// The settings shown: those of `state` when it belongs to the level, else the level's start settings.
    /// Cost: O(prisms).
    func shownSettings(_ state: PrismSymphonyState?) -> PrismSettings {
        if let state, consistent(state) { return state.settings }
        return level.startSettings
    }

    /// True for a solved or failed status (only undo, redo and restart remain).
    static func hasEnded(_ status: PrismStatus) -> Bool {
        switch status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// An output with the controller's current selection and pending count.
    func output(actions: [PrismSymphonyAction] = [], cameraChanged: Bool = false,
                feedback: [PrismFeedback] = []) -> PrismInteractionOutput {
        PrismInteractionOutput(actions: actions, selection: selection, pending: pending, cameraChanged: cameraChanged,
                               feedback: feedback)
    }

    /// The output of an input that changes nothing (`TwistTouchHandling`, T-R03G0606-043): `output()`
    /// with no action, no camera change and no feedback.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> PrismInteractionOutput {
        output()
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session (T-R03G0606-043).
extension PrismSymphonyInteraction: TwistTouchHandling {}

/// The actions and pending turn the shared touch wrappers read and write (T-R03G0606-043).
extension PrismInteractionOutput: TwistTouchOutput {}
