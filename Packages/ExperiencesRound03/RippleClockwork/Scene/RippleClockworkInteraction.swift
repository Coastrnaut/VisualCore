// RippleClockworkInteraction — feature R03-G02-06 T-R03G0206-010, T-R03G0206-012, T-R03G0206-015 (agent C)
// (FR-R03G0206-001 … 006, 010, 011; SC-R03G0206-001, 003; clarifications 1, 4, 5; research D2, D3, D5, D6;
// data-model.md §RippleClockworkInputSettings, §Interaction phase, §ClockPendingTurn, §ClockInteractionOutput,
// §ClockFeedback; contract specs/r03-g02-06-touch-and-spatial-interaction/contracts/interaction.md). The pure gesture
// controller of Ripple Clockwork: pointer events in, normalized actions, selection, a pending turn, camera changes and
// feedback out. Modelled on Harmonic Helix (R03-G01-06).
//
// Every pointer event goes to one shared `GestureArbiter` with four declarations: pinch (priority 4, two pointers),
// double tap (3), tap (2), drag (1). The first `began` of a touch picks once, on the touch-down snapshot and camera
// (`RippleClockworkPicking`), and that pick decides the whole gesture:
//   - a controllable gear g (one with a phase dial, a ratio selector or both): a tap selects g; a drag on a gear with a
//     dial twists it: the twist travel is the sum over the drag's moves of the shared `RingTwist.travel(at:delta:)`
//     around the ring's projected centre (research D3; screen +x travel of the total offset when the twist is nil or
//     the finger went down within the touch radius of the centre), the pending turn is
//     `SteppedDrag.steps(travel:stepTravel:limit: steps − 1)`, and release sends one `.turn(dial:by:tick:)` when the
//     pending turn is not 0; a second pointer, a cancelled pointer or `cancel()` clears it and sends nothing (the pinch
//     then takes the camera); while the level is solved or failed the drag explains instead, announcing the
//     level-ended text once, with no preview; a drag on a selector-only gear orbits;
//   - a gear with no control, a node, a volume, the path, the particle or empty space: a drag orbits the bounded camera
//     through `CameraGestureMap` at π/600 rad per point;
//   - a pinch sets the distance within the limits; a double tap on empty space resets the authored view;
//   - a tap on empty space clears the selection and the pending turn; a tap on a blocker changes nothing.
// Choosing another gear discards the pending turn without spending a move (research D5); Faster and Slower keep it.
// A snapshot of another level clears the selection and the pending turn, and its gears turn nothing. Non-finite
// locations and timestamps are ignored. The camera never touches `RippleClockworkState`; the controller never applies
// an action (the caller does, and reports refusals back through `rejected(_:action:state:)`). Ticks come only from the
// caller and times only from event timestamps: no clock, no randomness, no UIKit, so transcripts replay
// bit-identically.
import RippleClockworkCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g02.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum RippleClockworkInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g02.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g02.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §RippleClockworkInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc per step, `touchRadius` 22 … 44 points, `highlightGain` 0.0 … 1.0; every
/// value finite. Cost: O(1). Deterministic. The camera rate (π/600 rad per point), the pending-turn clamp
/// ±(steps − 1), the shift amount ±1, the drag start (10 points) and the double tap interval (0.3 s) are fixed.
public struct RippleClockworkInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    public static let standard: RippleClockworkInputSettings =
        RippleClockworkInputSettings(unchecked: 24, touchRadius: 22, highlightGain: 0.5)
    /// The allowed step travel, points of arc: 8 … 64.
    public static let stepTravelRange: ClosedRange<Double> = 8...64
    /// The allowed touch radius, points: 22 … 44 (22 is the shared picker's minimum).
    public static let touchRadiusRange: ClosedRange<Double> = 22...44
    /// The allowed highlight gain: 0.0 … 1.0.
    public static let highlightGainRange: ClosedRange<Double> = 0...1

    /// Twist travel around the ring per pending step, points of arc (8 … 64).
    public let stepTravel: Double
    /// The picker's screen fallback radius and the twist's minimum extent, points (22 … 44).
    public let touchRadius: Double
    /// The emission added to the selected ring, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings; checks run in the order stepTravel, touchRadius, highlightGain.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``RippleClockworkInputError/setting(name:value:)`` for the first value that is not finite or lies
    ///   outside its range.
    public init(stepTravel: Double, touchRadius: Double,
                highlightGain: Double) throws(RippleClockworkInputError) {
        guard stepTravel.isFinite, Self.stepTravelRange.contains(stepTravel) else {
            throw .setting(name: "stepTravel", value: stepTravel)
        }
        guard touchRadius.isFinite, Self.touchRadiusRange.contains(touchRadius) else {
            throw .setting(name: "touchRadius", value: touchRadius)
        }
        guard highlightGain.isFinite, Self.highlightGainRange.contains(highlightGain) else {
            throw .setting(name: "highlightGain", value: highlightGain)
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

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `RejectCue` with the gear it concerns (nil when the action named no existing control), or a non-empty
/// announcement text from the fixed table of research D9. Cost: O(1). Deterministic.
public enum ClockFeedback: Sendable, Equatable {
    /// The cue of a refusal (`shakeDial`, `lockGear`, `flashBudget` or `none`) and the gear of the action's control.
    case cue(RejectCue, gear: Int?)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// A pending turn: `steps` steps of dial `dial`, previewed but not yet applied.
///
/// Range: `dial` 0 … dials − 1; `steps` ≠ 0 with |steps| ≤ the dial's steps − 1. Cost: O(1). Deterministic.
public struct ClockPendingTurn: Sendable, Equatable {
    /// The dial the turn applies to.
    public let dial: Int
    /// The signed step count, never 0.
    public let steps: Int

    /// A pending turn of `steps` steps on `dial`; not checked (the controller only builds valid ones). Cost: O(1).
    public init(dial: Int, steps: Int) {
        self.dial = dial
        self.steps = steps
    }
}

/// What one input to the controller produced.
///
/// Range: `actions` holds 0 or 1 action (one action per gesture or command); `selection` (a gear) and `pending` are
/// the controller's values after the input. Cost: O(feedback). Deterministic.
public struct ClockInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [RippleClockworkAction]
    /// The selected gear after the input, or nil.
    public var selection: Int?
    /// The pending turn after the input, or nil.
    public var pending: ClockPendingTurn?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [ClockFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [RippleClockworkAction] = [], selection: Int? = nil, pending: ClockPendingTurn? = nil,
                cameraChanged: Bool = false, feedback: [ClockFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The pure touch, keyboard and accessibility controller of one Ripple Clockwork level (see the file header).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored). Cost: a touch-down pays one pick
/// (≤ 38 pickables; the path tube costs 512 kernel positions) and one twist; every other event O(1) besides the
/// arbiter. Deterministic: equal input sequences give equal outputs on every platform.
public struct RippleClockworkInteraction: Sendable {
    /// The phase of the current touch (data-model.md §Interaction phase).
    enum Phase: Sendable, Equatable {
        /// No pointer down.
        case idle
        /// Down on controllable gear `gear`; `dial` is its dial (nil for a selector-only gear, whose drag orbits),
        /// `down` the touch-down point and `twist` the ring twist (nil: screen +x travel).
        case gearPress(gear: Int, dial: Int?, down: Vec2, twist: RingTwist?)
        /// A twist in progress on `dial`: `travel` so far, `last` the drag translation already counted.
        case twisting(dial: Int, down: Vec2, twist: RingTwist?, travel: Double, last: Vec2)
        /// Down on a gear without controls, a blocker or empty space; a drag orbits.
        case press
        /// A camera drag in progress.
        case cameraDrag
        /// Two pointers: the pinch owns the camera; nothing turns until every pointer lifts.
        case pinch
        /// A dial-gear drag while the level is not playing: the level-ended text was announced; nothing turns.
        case explaining
        /// A finished or cancelled twist, or a gear press whose snapshot was replaced by another level's: nothing more
        /// turns or orbits until every pointer lifts.
        case inert
    }

    /// The arbiter declarations: pinch 4 (two pointers), double tap 3, tap 2, drag 1.
    static let declarations: [GestureDeclaration] = GestureDeclaration.sceneDefaults

    /// The level played; gear indices, the controls and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: RippleClockworkLevel
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The validated settings.
    let settings: RippleClockworkInputSettings
    /// The snapshot the orbit limits and the drawing camera's near and far planes come from (the first one given).
    let framing: ClockSceneSnapshot
    /// The dial of each gear (nil when it has none), by gear index.
    let gearDials: [Int?]
    /// The ratio selector of each gear (nil when it has none), by gear index.
    let gearSelectors: [Int?]

    /// The selected gear (a controllable gear 0 … gears − 1), or nil.
    public internal(set) var selection: Int?
    /// The pending turn, or nil.
    public internal(set) var pending: ClockPendingTurn?
    /// The bounded camera orbit (`ClockSceneFraming.orbitLimits(_:)` of the first snapshot).
    public internal(set) var orbit: BoundedOrbit

    /// The phase of the current touch.
    var phase: Phase = .idle
    /// What the first `began` of the current touch picked.
    var downTarget: ClockPickTarget = .empty
    /// The snapshot shown at touch-down, kept for the whole gesture.
    var downSnapshot: ClockSceneSnapshot?
    /// The pointers down, in touch-down order (finite locations only).
    var pointers: [Int] = []
    /// The status of the last state seen, so `rejected(_:action:state:)` can name a solved or failed level.
    var lastStatus: ClockStatus = .playing
    /// The shared arbiter that gives each touch one owner.
    var arbiter: GestureArbiter = GestureArbiter(RippleClockworkInteraction.declarations)
    /// The shared camera map at π/600 rad per point (drag, pinch, double tap).
    var cameraMap: CameraGestureMap = RippleClockworkInteraction.defaultCameraMap

    /// The default map (the shared `CameraGestureMap.standard`).
    static let defaultCameraMap: CameraGestureMap = CameraGestureMap.standard

    /// A controller at the authored view with nothing selected and nothing pending (clarification 4: nothing is
    /// restored).
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its gears turn nothing).
    /// Cost: O(vertices) for the orbit limits plus one level fingerprint. Deterministic.
    public init(level: RippleClockworkLevel, snapshot: ClockSceneSnapshot,
                settings: RippleClockworkInputSettings = .standard) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.settings = settings
        self.framing = snapshot
        self.orbit = BoundedOrbit(limits: ClockSceneFraming.orbitLimits(snapshot))
        var dials: [Int?] = Array(repeating: nil, count: level.gears.count)
        for (index, dial) in level.dials.enumerated() where dial.gear >= 0 && dial.gear < dials.count {
            dials[dial.gear] = index
        }
        var selectors: [Int?] = Array(repeating: nil, count: level.gears.count)
        for (index, selector) in level.ratios.enumerated() where selector.gear >= 0 && selector.gear < selectors.count {
            selectors[selector.gear] = index
        }
        self.gearDials = dials
        self.gearSelectors = selectors
    }

    /// The drawing and picking camera: `ClockSceneFraming.camera(_:orbit:)` of the framing snapshot and ``orbit``.
    ///
    /// Range: always a valid camera. Cost: O(vertices) for the framing bounds. Deterministic.
    public var camera: OrbitCamera {
        ClockSceneFraming.camera(framing, orbit: orbit)
    }

    /// The settings to draw: `state.settings` with the pending turn applied to its dial (mod the dial's steps), or
    /// `state.settings`.
    ///
    /// Range: any state; a state of another level or control count gives `state.settings` unchanged. Cost:
    /// O(controls). Deterministic.
    public func previewSettings(_ state: RippleClockworkState) -> ClockSettings {
        guard let pending, consistent(state), pending.dial >= 0, pending.dial < level.dials.count else {
            return state.settings
        }
        let count: Int = level.dials[pending.dial].steps
        var preview: ClockSettings = state.settings
        let raw: Int = (preview.dialSteps[pending.dial] + pending.steps) % count
        preview.dialSteps[pending.dial] = raw < 0 ? raw + count : raw
        return preview
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch picks on `snapshot` with ``camera``; later events of the same touch use that pick
    /// and that twist whatever `snapshot` or `viewport` they carry. A snapshot of another level first clears the
    /// selection and the pending turn. A non-finite location or timestamp is ignored (nothing changes).
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the arbiter; a
    /// touch-down adds one pick and one twist. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: ClockSceneSnapshot,
                                state: RippleClockworkState, tick: Int) -> ClockInteractionOutput {
        lastStatus = state.status
        guard event.location.isFinite, event.timestamp.isFinite else { return output() }
        var feedback: [ClockFeedback] = []
        let foreign: Bool = !RippleClockworkPicking.belongs(snapshot, to: level, fingerprint: levelFingerprint)
        if foreign {
            selection = nil
            pending = nil
            switch phase {
            case .gearPress, .twisting: phase = .inert
            default: break
            }
        }
        if event.phase == .began {
            if pointers.isEmpty {
                touchDown(event, viewport: viewport, snapshot: snapshot, usable: !foreign && consistent(state))
            } else if pointers.count < 2, !pointers.contains(event.id) {
                // A second pointer cancels a twist (no action) and hands the camera to the pinch.
                if case .twisting = phase { pending = nil }
                phase = .pinch
            }
            if pointers.count < 2, !pointers.contains(event.id) { pointers.append(event.id) }
        }
        let before: BoundedOrbit = orbit
        var actions: [RippleClockworkAction] = []
        for outcome in arbiter.handle(event) {
            process(outcome, event: event, state: state, tick: tick, actions: &actions, feedback: &feedback)
        }
        if event.phase == .ended || event.phase == .cancelled {
            if event.phase == .cancelled, case .twisting = phase { pending = nil }
            pointers.removeAll { (id: Int) -> Bool in id == event.id }
            if pointers.isEmpty { endTouch() }
        }
        return output(actions: actions, cameraChanged: orbit != before, feedback: feedback)
    }

    /// Selects `gear` for accessibility focus (nil: focus left the gears). Choosing another gear, or none, discards
    /// the pending turn without spending a move (research D5); a gear outside 0 … gears − 1 or without a dial or a
    /// selector changes nothing.
    ///
    /// Range: any gear. Cost: O(1). Deterministic.
    public mutating func select(gear: Int?, state: RippleClockworkState) -> ClockInteractionOutput {
        lastStatus = state.status
        if let gear, !isControllable(gear) { return output() }
        choose(gear)
        return output()
    }

    /// Advances the arbiter's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the same
    /// clock as the event timestamps. A non-finite time changes nothing.
    ///
    /// Range: any time. Cost: O(1) plus the arbiter. Deterministic.
    public mutating func time(now: Double) -> ClockInteractionOutput {
        guard now.isFinite else { return output() }
        let before: BoundedOrbit = orbit
        var actions: [RippleClockworkAction] = []
        var feedback: [ClockFeedback] = []
        for outcome in arbiter.tick(now: now) {
            process(outcome, event: nil, state: nil, tick: 0, actions: &actions, feedback: &feedback)
        }
        return output(actions: actions, cameraChanged: orbit != before, feedback: feedback)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending turn, a camera gesture stops where it is.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> ClockInteractionOutput {
        let before: BoundedOrbit = orbit
        for outcome in arbiter.cancelAll() {
            if let kind = CameraGestureMap.kind(ofDeclaration: outcome.gesture) {
                cameraMap.apply(outcome, kind: kind, to: &orbit)
            }
        }
        if case .twisting = phase { pending = nil }
        pointers = []
        endTouch()
        return output(cameraChanged: orbit != before)
    }

    // MARK: - Touch phases

    /// Picks once at the first `began` of a touch and enters the matching phase.
    private mutating func touchDown(_ event: PointerEvent, viewport: Vec2, snapshot: ClockSceneSnapshot,
                                    usable: Bool) {
        let view: OrbitCamera = camera
        let pickables: [Pickable] = RippleClockworkPicking.pickables(level: level, fingerprint: levelFingerprint,
                                                                     snapshot: snapshot)
        let pick: (target: ClockPickTarget, point: Vec3?) = RippleClockworkPicking.target(
            at: event.location, viewport: viewport, camera: view, pickables: pickables,
            touchRadius: settings.touchRadius)
        downSnapshot = snapshot
        downTarget = pick.target
        phase = .press
        guard usable, case .gear(let gear) = pick.target, isControllable(gear) else { return }
        let dial: Int? = gearDials[gear]
        var twist: RingTwist? = nil
        if dial != nil {
            twist = RippleClockworkPicking.twist(gear: gear, level: level, fingerprint: levelFingerprint,
                                                 snapshot: snapshot, viewport: viewport, camera: view,
                                                 minimumExtent: settings.touchRadius)
            // Research D3: a finger down within the touch radius of the centre cannot read a twist.
            if let ring = twist, (event.location - ring.centre).length < settings.touchRadius { twist = nil }
        }
        phase = .gearPress(gear: gear, dial: dial, down: event.location, twist: twist)
    }

    /// Applies one arbiter outcome to the phase, the pending turn, the selection and the camera.
    private mutating func process(_ outcome: GestureOutcome, event: PointerEvent?, state: RippleClockworkState?,
                                  tick: Int, actions: inout [RippleClockworkAction],
                                  feedback: inout [ClockFeedback]) {
        switch outcome.gesture {
        case "drag":
            processDrag(outcome, event: event, state: state, tick: tick, actions: &actions, feedback: &feedback)
        case "pinch":
            if case .twisting = phase { pending = nil }
            if outcome.phase == .began || outcome.phase == .changed { phase = .pinch }
            cameraMap.apply(outcome, kind: .pinch, to: &orbit)
        case "double":
            guard outcome.phase == .recognized, case .empty = downTarget else { return }
            cameraMap.apply(outcome, kind: .doubleTap, to: &orbit)
        case "tap":
            guard outcome.phase == .recognized else { return }
            switch downTarget {
            case .gear(let gear):
                guard case .gearPress = phase else { return }
                choose(gear)
            case .empty:
                selection = nil
                pending = nil
            case .blocker:
                break
            }
        default:
            break
        }
    }

    /// The drag outcomes: a twist (pending turn, one turn on release), an explanation, or a camera drag.
    private mutating func processDrag(_ outcome: GestureOutcome, event: PointerEvent?, state: RippleClockworkState?,
                                      tick: Int, actions: inout [RippleClockworkAction],
                                      feedback: inout [ClockFeedback]) {
        switch phase {
        case .gearPress(let gear, let dial, let down, let twist):
            guard outcome.phase == .began else { return }
            guard let turned = dial else {
                // A selector-only gear has nothing to twist: its drag orbits.
                phase = .cameraDrag
                cameraMap.apply(outcome, kind: .drag, to: &orbit)
                return
            }
            if let state, Self.hasEnded(state.status) {
                phase = .explaining
                feedback.append(.announce(Self.levelEndedText(state.status)))
                return
            }
            choose(gear)
            let moved: (travel: Double, last: Vec2) = advance(outcome, event: event, down: down, twist: twist,
                                                              travel: 0, last: .zero)
            phase = .twisting(dial: turned, down: down, twist: twist, travel: moved.travel, last: moved.last)
            pending = pendingTurn(dial: turned, travel: moved.travel)
        case .twisting(let dial, let down, let twist, let travel, let last):
            switch outcome.phase {
            case .began, .changed, .ended:
                let moved: (travel: Double, last: Vec2) = advance(outcome, event: event, down: down, twist: twist,
                                                                  travel: travel, last: last)
                pending = pendingTurn(dial: dial, travel: moved.travel)
                if outcome.phase == .ended {
                    if let turn = pending { actions.append(.turn(dial: turn.dial, by: turn.steps, tick: tick)) }
                    pending = nil
                    phase = .inert
                } else {
                    phase = .twisting(dial: dial, down: down, twist: twist, travel: moved.travel, last: moved.last)
                }
            case .cancelled:
                pending = nil
                phase = .inert
            case .recognized:
                break
            }
        case .press, .cameraDrag:
            if outcome.phase == .began || outcome.phase == .changed { phase = .cameraDrag }
            cameraMap.apply(outcome, kind: .drag, to: &orbit)
        case .idle, .pinch, .explaining, .inert:
            // Only let the camera map forget a drag the pinch took over.
            if outcome.phase == .cancelled { cameraMap.apply(outcome, kind: .drag, to: &orbit) }
        }
    }

    /// The twist travel after one drag outcome: with a ring twist, `travel` plus the tangential travel of the move
    /// since `last` at the finger (research D3); without one, the x component of the total offset. Returns the new
    /// travel and the translation now counted.
    private func advance(_ outcome: GestureOutcome, event: PointerEvent?, down: Vec2, twist: RingTwist?,
                         travel: Double, last: Vec2) -> (travel: Double, last: Vec2) {
        let finger: Vec2
        let translation: Vec2
        if outcome.values.count >= 4 {
            finger = Vec2(outcome.values[0], outcome.values[1])
            translation = Vec2(outcome.values[2], outcome.values[3])
        } else if let event {
            finger = event.location
            translation = event.location - down
        } else {
            return (travel, last)
        }
        guard finger.isFinite, translation.isFinite else { return (travel, last) }
        guard let twist else { return (translation.x, translation) }
        let step: Double = twist.travel(at: finger, delta: translation - last)
        return (step.isFinite ? travel + step : travel, translation)
    }

    /// The pending turn of a twist travel: `SteppedDrag.steps` at the step travel, clamped to ±(steps − 1); nil for 0.
    private func pendingTurn(dial: Int, travel: Double) -> ClockPendingTurn? {
        guard dial >= 0, dial < level.dials.count else { return nil }
        let steps: Int = SteppedDrag.steps(travel: travel, stepTravel: settings.stepTravel,
                                           limit: level.dials[dial].steps - 1)
        return steps == 0 ? nil : ClockPendingTurn(dial: dial, steps: steps)
    }

    /// Forgets the touch: back to idle with no touch-down snapshot.
    private mutating func endTouch() {
        phase = .idle
        downTarget = .empty
        downSnapshot = nil
    }

    // MARK: - Gears and selection

    /// Selects `gear` (or nothing); a pending turn on a dial of another gear is discarded first (research D5).
    mutating func choose(_ gear: Int?) {
        var target: Int? = nil
        if let gear { target = dial(ofGear: gear) }
        if let current = pending, target != current.dial { pending = nil }
        selection = gear
    }

    /// The dial of `gear`, or nil (no such gear or no dial). Cost: O(1).
    func dial(ofGear gear: Int) -> Int? {
        gear >= 0 && gear < gearDials.count ? gearDials[gear] : nil
    }

    /// The ratio selector of `gear`, or nil (no such gear or no selector). Cost: O(1).
    func selector(ofGear gear: Int) -> Int? {
        gear >= 0 && gear < gearSelectors.count ? gearSelectors[gear] : nil
    }

    /// True when `gear` exists and carries a dial or a selector. Cost: O(1).
    func isControllable(_ gear: Int) -> Bool {
        dial(ofGear: gear) != nil || selector(ofGear: gear) != nil
    }

    /// The controllable gears in gear order: the Tab order and the accessibility elements. Cost: O(gears).
    var controllableGears: [Int] {
        level.gears.indices.filter { (gear: Int) -> Bool in isControllable(gear) }
    }

    /// True when `state` belongs to this level: same fingerprint, one step per dial and one index per selector.
    func consistent(_ state: RippleClockworkState) -> Bool {
        state.levelFingerprint == levelFingerprint && state.settings.dialSteps.count == level.dials.count
            && state.settings.ratioIndices.count == level.ratios.count
    }

    /// True for a solved or failed status (only undo, redo and restart remain).
    static func hasEnded(_ status: ClockStatus) -> Bool {
        switch status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// An output with the controller's current selection and pending turn.
    func output(actions: [RippleClockworkAction] = [], cameraChanged: Bool = false,
                feedback: [ClockFeedback] = []) -> ClockInteractionOutput {
        ClockInteractionOutput(actions: actions, selection: selection, pending: pending, cameraChanged: cameraChanged,
                               feedback: feedback)
    }
}
