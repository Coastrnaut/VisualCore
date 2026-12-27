// HarmonicHelixInteraction — feature R03-G01-06 T-R03G0106-005, T-R03G0106-007, T-R03G0106-011 (agent A)
// (FR-R03G0106-001 … 005, 009, 010; SC-R03G0106-001, 003; clarifications 1, 4; research D1, D2, D3, D5, D6;
// data-model.md §HelixInteractionPhase, §HelixInteraction, §HelixInteractionOutput; contract
// specs/r03-g01-06-touch-and-spatial-interaction/contracts/interaction.md). The pure gesture controller of Harmonic
// Helix: pointer events in, normalized actions, selection, a pending turn, camera changes and feedback out.
//
// Every pointer event goes to one shared `GestureArbiter` with four declarations (research D1): pinch (priority 4,
// two pointers), double tap (3), tap (2), drag (1). The first `began` of a touch picks once, on the touch-down
// snapshot and camera (`HarmonicHelixPicking`), and that pick decides the whole gesture:
//   - spiral s with a dial d(s) (the selected dial when it lies on s, else the lowest dial of s): a drag previews a
//     pending turn of round(travel · u / stepTravel) steps (half away from zero), clamped to ±(steps − 1), where u is
//     the drag direction of research D3; release sends one `.turn(dial:by:tick:)` when the pending turn is not 0; a
//     second pointer, a cancelled pointer or `cancel()` clears it and sends nothing (the pinch then takes the camera);
//     while the level is solved or failed the drag explains instead, announcing the `levelEnded` text once, with no
//     preview;
//   - ring, volume, empty space (or a spiral without a dial): a drag orbits the bounded camera through
//     `CameraGestureMap` at π/600 rad per point;
//   - a pinch sets the distance within the limits; a double tap on empty space resets the authored view;
//   - a tap on a spiral selects d(s) (a repeated tap on a spiral with several dials steps to its next dial); a tap on
//     empty space clears the selection and the pending turn.
// Choosing another dial discards the pending turn without spending a move (research D5). A snapshot of another level
// or dial count clears the selection and the pending turn, and its spirals turn nothing. Non-finite locations and
// timestamps are ignored. The camera never touches `HarmonicHelixState`; the controller never applies an action (the
// caller does, and reports refusals back through `rejected(_:action:)`). Ticks come only from the caller and times
// only from event timestamps: no clock, no randomness, no UIKit, so transcripts replay bit-identically.
//
// Shared kit (R03-G02-06 T-R03G0206-024, research D1): the declarations are `GestureDeclaration.sceneDefaults`, the
// camera map is `CameraGestureMap.standard`, the pending turn is `SteppedDrag.steps` and the camera kind of a
// declaration is `CameraGestureMap.kind(ofDeclaration:)`; the results are bit-identical to the former local code.
// R03-G06-06 T-R03G0606-011 (research D8): the wrapped preview step is `SteppedCommit.wrap(_:places:)` (lift L2) and
// the tap's next dial on a spiral `SceneSelectionCycle.next(in:current:forward:)` (lift L3), bit-identical too.
import HarmonicHelixCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g01.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum HarmonicHelixInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightRim") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g01.input". Cost: O(1).
    public var reasonCode: String { "r3-g01.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §HelixInputSettings).
///
/// Range: `stepTravel` 8 … 64 points per step, `touchRadius` 22 … 44 points, `highlightRim` 1.0 … 1.5; every value
/// finite. Cost: O(1). Deterministic. The camera rate (π/600 rad per point), the drag start (10 points) and the double
/// tap interval (0.3 s) are the shared defaults, not settings.
public struct HelixInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight rim 1.3.
    public static let standard: HelixInputSettings = HelixInputSettings(unchecked: 24, touchRadius: 22,
                                                                        highlightRim: 1.3)
    /// The allowed step travel, points: 8 … 64.
    public static let stepTravelRange: ClosedRange<Double> = SceneInputRanges.stepTravel // R03-G05-06 T-009
    /// The allowed touch radius, points: 22 … 44 (22 is the shared picker's minimum).
    public static let touchRadiusRange: ClosedRange<Double> = SceneInputRanges.touchRadius // R03-G05-06 T-009
    /// The allowed highlight rim factor: 1.0 … 1.5 (Helix's own range; not shared).
    public static let highlightRimRange: ClosedRange<Double> = 1.0...1.5

    /// Drag travel along the drag direction per pending step, points (8 … 64).
    public let stepTravel: Double
    /// The picker's screen fallback radius, points (22 … 44).
    public let touchRadius: Double
    /// The factor on the selected spiral's rim term (1.0 … 1.5).
    public let highlightRim: Double

    /// Validated settings; checks run in the order stepTravel, touchRadius, highlightRim.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``HarmonicHelixInputError/setting(name:value:)`` for the first value that is not finite or lies
    ///   outside its range.
    public init(stepTravel: Double, touchRadius: Double, highlightRim: Double) throws(HarmonicHelixInputError) {
        // R03-G05-06 T-009: each check is the shared `SceneInputRanges.check` (finite and inside), same order.
        guard SceneInputRanges.check(stepTravel, in: Self.stepTravelRange) else {
            throw .setting(name: "stepTravel", value: stepTravel)
        }
        guard SceneInputRanges.check(touchRadius, in: Self.touchRadiusRange) else {
            throw .setting(name: "touchRadius", value: touchRadius)
        }
        guard SceneInputRanges.check(highlightRim, in: Self.highlightRimRange) else {
            throw .setting(name: "highlightRim", value: highlightRim)
        }
        self.init(unchecked: stepTravel, touchRadius: touchRadius, highlightRim: highlightRim)
    }

    /// Settings without checks (only for constants known to be in range). Cost: O(1).
    private init(unchecked stepTravel: Double, touchRadius: Double, highlightRim: Double) {
        self.stepTravel = stepTravel
        self.touchRadius = touchRadius
        self.highlightRim = highlightRim
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `RejectCue` with the dial it concerns (nil when the action had none), or a non-empty announcement text
/// from the fixed table of data-model.md §HelixFeedback. Cost: O(1). Deterministic.
public enum HelixFeedback: Sendable, Equatable {
    /// The cue of a refusal (`shakeDial`, `flashBudget` or `none`) and the dial it concerns.
    case cue(RejectCue, dial: Int?)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// A pending turn: `steps` steps of dial `dial`, previewed but not yet applied.
///
/// Range: `dial` 0 … dials − 1; `steps` ≠ 0 with |steps| ≤ the dial's steps − 1. Cost: O(1). Deterministic.
public struct HelixPendingTurn: Sendable, Equatable {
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
/// Range: `actions` holds 0 or 1 action (one action per gesture or command); `selection` and `pending` are the
/// controller's values after the input. Cost: O(feedback). Deterministic.
public struct HelixInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [HarmonicHelixAction]
    /// The selected dial after the input, or nil.
    public var selection: Int?
    /// The pending turn after the input, or nil.
    public var pending: HelixPendingTurn?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [HelixFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [HarmonicHelixAction] = [], selection: Int? = nil, pending: HelixPendingTurn? = nil,
                cameraChanged: Bool = false, feedback: [HelixFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The pure touch, keyboard and accessibility controller of one Harmonic Helix level (see the file header).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored). Cost: a touch-down pays one pick
/// (O(Σ spiral samples · harmonics) for the tubes plus the picker); every other event O(1) besides the arbiter.
/// Deterministic: equal input sequences give equal outputs on every platform.
public struct HarmonicHelixInteraction: Sendable {
    /// The phase of the current touch (data-model.md §HelixInteractionPhase).
    enum Phase: Sendable, Equatable {
        /// No pointer down.
        case idle
        /// Down on spiral `spiral` whose dial `dial` a drag would turn; `down` is the touch-down point, `direction`
        /// the unit drag direction.
        case spiralPress(spiral: Int, dial: Int, down: Vec2, direction: Vec2)
        /// A dial drag in progress on `dial`.
        case dialDrag(dial: Int, down: Vec2, direction: Vec2)
        /// Down on a ring, a volume, empty space or a spiral that turns nothing; a drag orbits.
        case press
        /// A camera drag in progress.
        case cameraDrag
        /// Two pointers: the pinch owns the camera; nothing turns until every pointer lifts.
        case pinch
        /// A spiral drag while the level is not playing: the level-ended text was announced; nothing turns.
        case explaining
        /// A finished or cancelled dial drag, or a spiral press or dial drag ended by a command or by another level's
        /// snapshot: nothing more turns or orbits until every pointer lifts.
        case inert
    }

    /// The level played; dial indices, the dial controls and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: HarmonicHelixLevel
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The validated settings.
    let settings: HelixInputSettings
    /// The snapshot the orbit limits and the drawing camera's near and far planes come from (the first one given).
    let framing: HelixSceneSnapshot

    /// The selected dial (0 … dials − 1), or nil.
    public internal(set) var selection: Int?
    /// The pending turn, or nil.
    public internal(set) var pending: HelixPendingTurn?
    /// The bounded camera orbit (`HelixSceneFraming.orbitLimits(_:)` of the first snapshot).
    public internal(set) var orbit: BoundedOrbit

    /// The phase of the current touch.
    var phase: Phase = .idle
    /// What the first `began` of the current touch picked.
    var downTarget: HelixPickTarget = .empty
    /// The snapshot shown at touch-down, kept for the whole gesture.
    var downSnapshot: HelixSceneSnapshot?
    /// The pointers down, in touch-down order (finite locations only).
    var pointers: [Int] = []
    /// The status of the last state seen, so `rejected(_:action:)` can name a solved or failed level.
    var lastStatus: HelixStatus = .playing
    /// The shared arbiter that gives each touch one owner, over `GestureDeclaration.sceneDefaults` (research D1:
    /// pinch 4 with two pointers, double tap 3, tap 2, drag 1).
    var arbiter: GestureArbiter = GestureArbiter(GestureDeclaration.sceneDefaults)
    /// The shared camera map at π/600 rad per point (drag, pinch, double tap): `CameraGestureMap.standard`.
    var cameraMap: CameraGestureMap = CameraGestureMap.standard

    /// A controller at the authored view with nothing selected and nothing pending (clarification 4: nothing is
    /// restored).
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its spirals turn nothing).
    /// Cost: O(vertices) for the orbit limits. Deterministic.
    public init(level: HarmonicHelixLevel, snapshot: HelixSceneSnapshot,
                settings: HelixInputSettings = .standard) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.settings = settings
        self.framing = snapshot
        self.orbit = BoundedOrbit(limits: HelixSceneFraming.orbitLimits(snapshot))
    }

    /// The drawing and picking camera: `HelixSceneFraming.camera(_:orbit:)` of the framing snapshot and ``orbit``.
    ///
    /// Range: always a valid camera. Cost: O(vertices) for the framing bounds. Deterministic.
    public var camera: OrbitCamera {
        HelixSceneFraming.camera(framing, orbit: orbit)
    }

    /// The steps to draw: `state.steps` with the pending turn applied (mod steps, `SteppedCommit.wrap(_:places:)`),
    /// or `state.steps`.
    ///
    /// Range: any state; a state of another level or dial count gives `state.steps` unchanged. Cost: O(dials).
    /// Deterministic.
    public func previewSteps(_ state: HarmonicHelixState) -> [Int] {
        guard let pending, consistent(state), pending.dial >= 0, pending.dial < level.dials.count else {
            return state.steps
        }
        let count: Int = level.dials[pending.dial].steps
        var steps: [Int] = state.steps
        steps[pending.dial] = SteppedCommit.wrap(steps[pending.dial] + pending.steps, places: count)
        return steps
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch picks on `snapshot` with ``camera``; later events of the same touch use that pick
    /// whatever `snapshot` they carry. A snapshot of another level or dial count first clears the selection and the
    /// pending turn. A non-finite location or timestamp is ignored (nothing changes).
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the arbiter; a
    /// touch-down adds one pick. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: HelixSceneSnapshot,
                                state: HarmonicHelixState, tick: Int) -> HelixInteractionOutput {
        lastStatus = state.status
        guard event.location.isFinite, event.timestamp.isFinite else { return output() }
        var feedback: [HelixFeedback] = []
        let foreign: Bool = !HarmonicHelixPicking.belongs(snapshot, to: level)
        if foreign {
            selection = nil
            pending = nil
            switch phase {
            case .spiralPress, .dialDrag: phase = .inert
            default: break
            }
        }
        if event.phase == .began {
            if pointers.isEmpty {
                touchDown(event, viewport: viewport, snapshot: snapshot, usable: !foreign && consistent(state))
            } else if pointers.count < 2, !pointers.contains(event.id) {
                // A second pointer cancels a dial drag (no action) and hands the camera to the pinch.
                if case .dialDrag = phase { pending = nil }
                phase = .pinch
            }
            if pointers.count < 2, !pointers.contains(event.id) { pointers.append(event.id) }
        }
        let before: BoundedOrbit = orbit
        var actions: [HarmonicHelixAction] = []
        for outcome in arbiter.handle(event) {
            process(outcome, event: event, state: state, tick: tick, actions: &actions, feedback: &feedback)
        }
        if event.phase == .ended || event.phase == .cancelled {
            if event.phase == .cancelled, case .dialDrag = phase { pending = nil }
            pointers.removeAll { (id: Int) -> Bool in id == event.id }
            if pointers.isEmpty { endTouch() }
        }
        return output(actions: actions, cameraChanged: orbit != before, feedback: feedback)
    }

    /// Selects `dial` for accessibility focus (nil: focus left the dials). Choosing another dial, or none, discards
    /// the pending turn without spending a move (research D5); an index outside 0 … dials − 1 changes nothing.
    ///
    /// Range: any dial. Cost: O(1). Deterministic.
    public mutating func select(dial: Int?, state: HarmonicHelixState) -> HelixInteractionOutput {
        lastStatus = state.status
        if let dial, dial < 0 || dial >= level.dials.count { return output() }
        choose(dial)
        return output()
    }

    /// Advances the arbiter's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the same
    /// clock as the event timestamps. A non-finite time changes nothing.
    ///
    /// Range: any time. Cost: O(1) plus the arbiter. Deterministic.
    public mutating func time(now: Double) -> HelixInteractionOutput {
        guard now.isFinite else { return output() }
        let before: BoundedOrbit = orbit
        var actions: [HarmonicHelixAction] = []
        var feedback: [HelixFeedback] = []
        for outcome in arbiter.tick(now: now) {
            process(outcome, event: nil, state: nil, tick: 0, actions: &actions, feedback: &feedback)
        }
        return output(actions: actions, cameraChanged: orbit != before, feedback: feedback)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a dial drag ends with
    /// no action and clears its pending turn, a camera gesture stops where it is.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> HelixInteractionOutput {
        let before: BoundedOrbit = orbit
        for outcome in arbiter.cancelAll() {
            if let kind = CameraGestureMap.kind(ofDeclaration: outcome.gesture) {
                cameraMap.apply(outcome, kind: kind, to: &orbit)
            }
        }
        if case .dialDrag = phase { pending = nil }
        pointers = []
        endTouch()
        return output(cameraChanged: orbit != before)
    }

    // MARK: - Touch phases

    /// Picks once at the first `began` of a touch and enters the matching phase.
    private mutating func touchDown(_ event: PointerEvent, viewport: Vec2, snapshot: HelixSceneSnapshot,
                                    usable: Bool) {
        let view: OrbitCamera = camera
        let pickables: [Pickable] = HarmonicHelixPicking.pickables(level: level, snapshot: snapshot)
        let pick: (target: HelixPickTarget, point: Vec3?) = HarmonicHelixPicking.target(
            at: event.location, viewport: viewport, camera: view, pickables: pickables,
            touchRadius: settings.touchRadius)
        downSnapshot = snapshot
        downTarget = pick.target
        phase = .press
        guard usable, case .spiral(let spiral) = pick.target, let dial = dialFor(spiral: spiral) else { return }
        let direction: Vec2 = pick.point.map { (point: Vec3) -> Vec2 in
            HarmonicHelixPicking.dragDirection(at: point, viewport: viewport, camera: view)
        } ?? Vec2(1, 0)
        phase = .spiralPress(spiral: spiral, dial: dial, down: event.location, direction: direction)
    }

    /// Applies one arbiter outcome to the phase, the pending turn, the selection and the camera.
    private mutating func process(_ outcome: GestureOutcome, event: PointerEvent?, state: HarmonicHelixState?,
                                  tick: Int, actions: inout [HarmonicHelixAction],
                                  feedback: inout [HelixFeedback]) {
        switch outcome.gesture {
        case "drag":
            processDrag(outcome, event: event, state: state, tick: tick, actions: &actions, feedback: &feedback)
        case "pinch":
            if case .dialDrag = phase { pending = nil }
            if outcome.phase == .began || outcome.phase == .changed { phase = .pinch }
            cameraMap.apply(outcome, kind: .pinch, to: &orbit)
        case "double":
            guard outcome.phase == .recognized, case .empty = downTarget else { return }
            cameraMap.apply(outcome, kind: .doubleTap, to: &orbit)
        case "tap":
            guard outcome.phase == .recognized else { return }
            switch downTarget {
            case .spiral(let spiral):
                guard case .spiralPress = phase, let next = tapDial(spiral: spiral) else { return }
                choose(next)
            case .empty:
                selection = nil
                pending = nil
            case .ring, .volume:
                break
            }
        default:
            break
        }
    }

    /// The drag outcomes: a dial drag (pending turn, one turn on release), an explanation, or a camera drag.
    private mutating func processDrag(_ outcome: GestureOutcome, event: PointerEvent?, state: HarmonicHelixState?,
                                      tick: Int, actions: inout [HarmonicHelixAction],
                                      feedback: inout [HelixFeedback]) {
        switch phase {
        case .spiralPress(_, let dial, let down, let direction):
            guard outcome.phase == .began else { return }
            if let state, Self.hasEnded(state.status) {
                phase = .explaining
                feedback.append(.announce(HarmonicHelixInteraction.levelEndedText(state.status)))
                return
            }
            phase = .dialDrag(dial: dial, down: down, direction: direction)
            choose(dial)
            pending = pendingTurn(dial: dial, travel: travel(outcome, event: event, down: down), direction: direction)
        case .dialDrag(let dial, let down, let direction):
            switch outcome.phase {
            case .began, .changed:
                pending = pendingTurn(dial: dial, travel: travel(outcome, event: event, down: down),
                                      direction: direction)
            case .ended:
                pending = pendingTurn(dial: dial, travel: travel(outcome, event: event, down: down),
                                      direction: direction)
                if let turn = pending { actions.append(.turn(dial: turn.dial, by: turn.steps, tick: tick)) }
                pending = nil
                phase = .inert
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

    /// The drag translation of `outcome` (`[x, y, dx, dy]`), or the event's offset from `down` when it has fewer
    /// values.
    private func travel(_ outcome: GestureOutcome, event: PointerEvent?, down: Vec2) -> Vec2 {
        if outcome.values.count >= 4 { return Vec2(outcome.values[2], outcome.values[3]) }
        if let event { return event.location - down }
        return .zero
    }

    /// The pending turn of a drag: `SteppedDrag.steps` of travel · direction at `stepTravel` points per step (round
    /// half away from zero), clamped to ±(steps − 1); nil for 0 or a non-finite travel.
    private func pendingTurn(dial: Int, travel: Vec2, direction: Vec2) -> HelixPendingTurn? {
        guard dial >= 0, dial < level.dials.count else { return nil }
        let steps: Int = SteppedDrag.steps(travel: travel.dot(direction), stepTravel: settings.stepTravel,
                                           limit: level.dials[dial].steps - 1)
        return steps == 0 ? nil : HelixPendingTurn(dial: dial, steps: steps)
    }

    /// Forgets the touch: back to idle with no touch-down snapshot.
    private mutating func endTouch() {
        phase = .idle
        downTarget = .empty
        downSnapshot = nil
    }

    // MARK: - Dials and selection

    /// Selects `dial` (or nothing); a pending turn on another dial is discarded first (research D5).
    mutating func choose(_ dial: Int?) {
        if let current = pending, current.dial != dial { pending = nil }
        selection = dial
    }

    /// The dial a drag on `spiral` turns: the selected dial when it lies on the spiral, else the spiral's lowest dial;
    /// nil when no dial turns the spiral.
    func dialFor(spiral: Int) -> Int? {
        if let selection, selection >= 0, selection < level.dials.count, level.dials[selection].spiral == spiral {
            return selection
        }
        return level.dials.firstIndex { (dial: HelixDial) -> Bool in dial.spiral == spiral }
    }

    /// The dial a tap on `spiral` selects: the spiral's next dial after the selected one when that lies on the same
    /// spiral (wrapping), else the spiral's lowest dial; nil when no dial turns the spiral
    /// (`SceneSelectionCycle.next(in:current:forward:)` forward over the spiral's dials in index order).
    func tapDial(spiral: Int) -> Int? {
        let dials: [Int] = level.dials.indices.filter { (index: Int) -> Bool in level.dials[index].spiral == spiral }
        return SceneSelectionCycle.next(in: dials, current: selection, forward: true)
    }

    /// True when `state` belongs to this level: same fingerprint and one step per dial.
    func consistent(_ state: HarmonicHelixState) -> Bool {
        state.levelFingerprint == levelFingerprint && state.steps.count == level.dials.count
    }

    /// True for a solved or failed status (only undo, redo and restart remain).
    static func hasEnded(_ status: HelixStatus) -> Bool {
        switch status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// An output with the controller's current selection and pending turn.
    func output(actions: [HarmonicHelixAction] = [], cameraChanged: Bool = false,
                feedback: [HelixFeedback] = []) -> HelixInteractionOutput {
        HelixInteractionOutput(actions: actions, selection: selection, pending: pending, cameraChanged: cameraChanged,
                               feedback: feedback)
    }
}
