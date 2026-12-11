// PhasePrismInteraction — feature R03-G08-06 T-R03G0806-013, T-R03G0806-015, T-R03G0806-018 (agent D)
// (FR-R03G0806-001 … 006, 009 … 011; SC-R03G0806-001, 003, 005; clarifications 1 … 5; research D1, D3 … D5, D8
// (lifts M1, M2); plan §Architecture, §Fail-closed paths, analysis A5; data-model.md §PrismInputSettings,
// §PrismSelection, §PrismPendingStep, §PhasePrismInteraction, §PrismInteractionOutput; contract
// specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §PhasePrismScene). The pure gesture
// controller of Phase Prism: pointer events in, normalized actions, selection, a pending step, a preview setting,
// camera changes and feedback out.
//
// The touch phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera map
// at π/600 rad per point, the ring-or-screen-x travel and the step rounding all live in the shared
// `TwistControlGesture<PrismControl>`, used unchanged (research D1), around which the shared `TwistControlSession`
// keeps the pointers, the flags and the pending turn (and re-frames the orbit, lift M1), the shared
// `TwistTouchHandling` wraps `handle`, `time(now:)` and `cancel()`, and the shared `SphereFramer` frames the orbit.
// This file gives the flow one touch-down target per touch, picked once on the touch-down snapshot and camera
// (`PhasePrismPicking`):
//   - steppable dial v (an adjustable chamber's phase, a packet's harmonic with two or more allowed values):
//     `.control(.dial(v), twist:, limit: 1)`; a chamber carries the hub ring of `PhasePrismPicking.twist`, dropped by
//     `RingTwist.usable(at:touchRadius:)` near its projected centre (screen +x travel then), a harmonic never has
//     one; a tap selects the dial and reads it; a twist selects it without reading
//     (`TwistGestureOutput.startsTwist(at:)`) and previews ±1 at most: the preview is `PhasePrismCrystal.stepped(
//     level, setting, variable: v, direction: k)` (``PhasePrismInteraction/previewSetting(_:)``); on release a count
//     of ±1 sends one `.phase(chamber:direction:tick:)` or `.harmonic(packet:direction:tick:)` through
//     ``PhasePrismInteraction/commitAction(_:count:level:setting:tick:)`` (Gradient Locksmith's shape: an optional
//     action, nil when `SteppedCommit.unitStep` or `stepped` is nil; `stepped` gives no refusal reason, so there is no
//     pending-refusal path, analysis A5);
//   - locked dial v (a fixed chamber, a one-harmonic packet): `.control(.dial(v), twist: nil, limit: 0)`: a tap
//     selects and reads it; a drag is blocked once with `lockDial` and the text of `fixedChamber` or
//     `harmonicLocked`, then orbits; no action;
//   - ring r, cage t: `.selectable`: a tap selects and reads it; a drag orbits;
//   - a bead (packet p, facet (k, l)): `.selectable`: a tap reads it and leaves the selection as it was; a drag
//     orbits;
//   - the frame: `.blocker`; empty space: `.empty` (a tap clears the selection and the pending step, a double tap
//     resets the view, a drag orbits).
// While the level is solved or impossible, a twist explains instead (the ended-level text, once per gesture). Choosing
// another part discards the pending step without spending a move. A snapshot or a state of another level clears the
// selection and the pending step; its parts only block, and a touch already down when it arrives sends nothing more.
// Non-finite locations and timestamps are ignored. The camera and the preview never touch `PrismPlayState`; the
// controller never applies an action (the caller does, and reports back through `accepted(_:state:)` and
// `rejected(_:action:state:)`, PhasePrismInputMap.swift). Ticks come only from the caller and times only from event
// timestamps and `time(now:)`: no clock, no randomness, no UIKit, so transcripts replay bit-identically. Nothing is
// persisted (selection, pending step and camera live per session).
import PhasePrismCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g08.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum PrismInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g08.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g08.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §PrismInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc (or screen x) per step, `touchRadius` 22 … 44 points, `highlightGain`
/// 0.0 … 1.0 (the shared `SceneInputRanges`); every value finite. Cost: O(1). Deterministic. The camera rate (π/600
/// rad per point), the step clamp ±1, the phase ring (hub centre, radius 0.16, axis −z), the highlighted cap, the drag
/// start (10 points) and the double tap interval (0.3 s) are fixed.
public struct PrismInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let standard: PrismInputSettings = PrismInputSettings(unchecked: 24, touchRadius: 22,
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

    /// Sweep travel per step, points of arc round the hub ring or of screen x (8 … 64).
    public let stepTravel: Double
    /// The picker's screen fallback radius, the twist's minimum extent and the near-centre radius, points (22 … 44).
    public let touchRadius: Double
    /// The emission added to the selected chamber, source, ring or cage, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings through the shared `SceneInputRanges.firstRefusal` over the fields stepTravel,
    /// touchRadius, highlightGain in that order: a value that is not finite is refused first, then one outside its
    /// range.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``PrismInputError/setting(name:value:)`` for the first value refused.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(PrismInputError) {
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

/// The selected part: one dial, one target ring or one trap cage (data-model.md §PrismSelection). A bead is read,
/// never selected. Never persisted.
///
/// Range: `dial(v)` a chamber or packet of the level, `ring(r)` 0 ..< target beads, `cage(t)` 0 ..< traps. Cost: O(1).
/// Deterministic.
public enum PrismSelection: Sendable, Equatable {
    /// The phase dial of a chamber or the harmonic dial of a packet (locked ones too: they can be read).
    case dial(PrismVariable)
    /// Target ring `index` (packet, then bead order).
    case ring(Int)
    /// Trap cage `index` in level order.
    case cage(Int)
}

/// A pending step: `count` steps of dial `variable`, previewed but not yet applied (data-model.md
/// §PrismPendingStep).
///
/// Range: `variable` a steppable dial of the level; `count` −1 or +1 (the shared session reports nil instead of 0).
/// Cost: O(1). Deterministic.
public struct PrismPendingStep: Sendable, Equatable {
    /// The dial the step turns.
    public let variable: PrismVariable
    /// The signed step count, −1 or +1.
    public let count: Int

    /// A pending step of `count` on `variable`; not checked (the controller only builds valid ones). Cost: O(1).
    /// Deterministic.
    public init(variable: PrismVariable, count: Int) {
        self.variable = variable
        self.count = count
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `PrismCue` (the rules' own cues), or a non-empty announcement from the fixed table of
/// PhasePrismInputMap. Cost: O(1). Deterministic.
public enum PrismFeedback: Sendable, Equatable {
    /// The cue of a refusal or of a blocked drag or adjustment.
    case cue(PrismCue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced (data-model.md §PrismInteractionOutput).
///
/// Range: `actions` holds 0 or 1 action (one action per gesture, key press or adjustment); `selection` and `pending`
/// are the controller's values after the input. Cost: O(feedback). Deterministic.
public struct PrismInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [PhasePrismAction]
    /// The selected dial, ring or cage after the input, or nil.
    public var selection: PrismSelection?
    /// The pending step after the input, or nil.
    public var pending: PrismPendingStep?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [PrismFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [PhasePrismAction] = [], selection: PrismSelection? = nil, pending: PrismPendingStep? = nil,
                cameraChanged: Bool = false, feedback: [PrismFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }

    /// True when the output carries no cue and no announcement (the input view's quiet-output rule).
    ///
    /// Range: any output. Cost: O(1). Deterministic.
    public var feedbackIsEmpty: Bool { feedback.isEmpty }
}

/// The pure touch, keyboard and accessibility controller of one Phase Prism level (see the file header; the keyboard,
/// accessibility and refusal paths are in PhasePrismInputMap.swift).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick (≤ 33 pickables) and one ring; every other event O(1) besides the shared flow. Deterministic: equal
/// input sequences give equal outputs on every platform.
public struct PhasePrismInteraction: Sendable {
    /// The level played; chamber, packet, ring and trap indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: PhasePrismLevel
    /// The validated settings.
    ///
    /// Range: see ``PrismInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: PrismInputSettings
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The number of target rings (Σ beads), kept so selection checks cost no sum.
    let ringCount: Int
    /// The play state at the level's start (no move, tick 0, open), for texts before any state was seen.
    let startState: PrismPlayState
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer

    /// The selected dial, ring or cage, or nil.
    ///
    /// Range: see ``PrismSelection``. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: PrismSelection?
    /// The pending step, or nil: the shared session's pending turn on `.dial(v)` (the only control it pends).
    ///
    /// Range: see ``PrismPendingStep``. Cost: O(1) to read. Deterministic.
    public internal(set) var pending: PrismPendingStep? {
        get {
            guard let turn = session.pending, case .dial(let variable) = turn.control else { return nil }
            return PrismPendingStep(variable: variable, count: turn.steps)
        }
        set {
            session.pending = newValue.map { (step: PrismPendingStep) -> TwistPendingTurn<PrismControl> in
                TwistPendingTurn<PrismControl>(control: .dial(step.variable), steps: step.count)
            }
        }
    }

    /// The shared session over dials, rings, cages and beads: the twist flow (it owns the orbit), the pointers down,
    /// the `suppressed` and `twisting` flags and the pending turn. Public for the shared `TwistTouchHandling`; callers
    /// other than this controller should only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<PrismControl>
    /// The last state seen, for the texts of outputs that come from `time(now:)` and `cancel()`; nil before any input.
    /// Public for the shared `TwistTouchHandling`.
    ///
    /// Range: nil or any state. Cost: O(1) to read. Deterministic.
    public var lastState: PrismPlayState?
    /// The last tick seen, for an output that comes from `time(now:)`; 0 before any input. Public for the shared
    /// `TwistTouchHandling`.
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0

    /// A controller at the first view with nothing selected and nothing pending (nothing is restored). The orbit
    /// limits are `SphereFraming.orbitLimits(centre:radius:aspect:)` of the snapshot's bounding sphere for the view's
    /// `aspect` (width ÷ height): for the default 1, or any aspect of 1 or wider, the authored limits of
    /// `PhasePrismSceneCompiler.camera(_:)`; for a portrait view the authored distance grows so the crystal is in view.
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its parts only block); any aspect
    /// (not finite or not positive frames as 1). Cost: O(chambers + packets) plus one level fingerprint and the start
    /// state. Deterministic.
    public init(level: PhasePrismLevel, snapshot: PrismSceneSnapshot, settings: PrismInputSettings = .standard,
                aspect: Double = 1) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.ringCount = PhasePrismPicking.ringCount(level)
        self.startState = PhasePrismPlay(level: level).state
        self.settings = settings
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<PrismControl>(orbit: framer.initialOrbit, stepTravel: settings.stepTravel)
    }

    /// The bounded camera orbit (yaw, pitch and distance within the limits of the first snapshot's bounding sphere,
    /// or the portrait limits of the framed aspect).
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The drawing and picking camera: `SphereFraming.camera(orbit:radius:)` of ``orbit`` with the first snapshot's
    /// bounding radius. At the authored view its target, yaw, pitch, distance and field of view equal
    /// `PhasePrismSceneCompiler.camera(_:)`'s for an aspect of 1 or wider; only the near and far planes may differ.
    ///
    /// Range: always a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        framer.camera(orbit: session.orbit)
    }

    /// The setting to draw while a step is pending (research D5): `PhasePrismCrystal.stepped(level, state.setting,
    /// variable: v, direction: k)` for a pending (v, k ≠ 0); nil with nothing pending, a step `stepped` refuses or a
    /// state of another level (the caller then draws `state.setting`). A preview never reaches the play.
    ///
    /// Range: any state. Cost: O(|allowed| + chambers + packets). Deterministic.
    public func previewSetting(_ state: PrismPlayState) -> PrismSetting? {
        guard let turn = session.pending, turn.steps != 0, case .dial(let variable) = turn.control,
              consistent(state) else { return nil }
        return PhasePrismCrystal.stepped(level, state.setting, variable: variable, direction: turn.steps)
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch (no other pointer down) re-frames the orbit for the viewport
    /// (``reframe(viewport:)``) and picks on `snapshot` with ``camera``: one pick per touch-down; later events of the
    /// same touch use that pick and that ring whatever `snapshot` or `viewport` they carry. A snapshot or state of
    /// another level first clears the selection and the pending step. A non-finite location or timestamp is ignored
    /// (nothing changes). The body is the shared `TwistTouchHandling.handleTwistTouch`.
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the shared flow; a
    /// touch-down adds one pick and one ring. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PrismSceneSnapshot,
                                state: PrismPlayState, tick: Int) -> PrismInteractionOutput {
        let usable: Bool = belongs(snapshot) && consistent(state)
        let level: PhasePrismLevel = self.level
        let settings: PrismInputSettings = self.settings
        let setting: PrismSetting = shownSetting(state)
        return handleTwistTouch(event, viewport: viewport, state: state, tick: tick, usable: usable,
                                ended: state.outcome.hasEnded, target: {
            (view: OrbitCamera) -> TwistTarget<PrismControl> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, level: level,
                             settings: settings, setting: setting, usable: usable)
        })
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here reads with the last state seen (the level's start
    /// before any). A non-finite time changes nothing. The body is the shared `TwistTouchHandling.timeTwistTouch`.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> PrismInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending step (the preview ends), a camera gesture stops where it is. The selection
    /// stays. The body is the shared `TwistTouchHandling.cancelTwistTouch`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> PrismInteractionOutput {
        cancelTwistTouch()
    }

    /// Re-frames the orbit for the aspect of `viewport`, only between touches (a view calls it on layout; `handle`
    /// calls it on a touch-down with no other touch; with a pointer down it does nothing, so a resize during a gesture
    /// loses or doubles nothing): the shared `TwistControlSession.reframe(framer:viewport:)` (lift M1). An aspect
    /// framed as before, a viewport that is not finite or has no height change nothing.
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport)
    }

    /// D4: the action for a commit of `count` on `variable` at `setting`, nil unless `SteppedCommit.unitStep` and
    /// `PhasePrismCrystal.stepped` agree (Gradient Locksmith's shape).
    ///
    /// A chamber's phase: `unitStep(current: setting.phases[i], count:, places: 4)`; a packet's harmonic:
    /// `unitStep(current: the harmonic's index in the packet's allowed list, count:, places: its length)`; a direction
    /// of ±1 whose `stepped(level, setting, variable:, direction:)` is not nil gives `.phase(chamber: i, direction:,
    /// tick:)` or `.harmonic(packet: p, direction:, tick:)`. Nil (nothing sent: fail closed) for a count of 0, a
    /// variable outside the level, a setting of another length, a harmonic not in its allowed list, a locked dial, or
    /// a `unitStep` of nil (a count that is a set rather than a step).
    ///
    /// Range: any input. Cost: O(|allowed| + chambers + packets). Deterministic.
    public static func commitAction(_ variable: PrismVariable, count: Int, level: PhasePrismLevel,
                                    setting: PrismSetting, tick: Int) -> PhasePrismAction? {
        guard count != 0 else { return nil }
        let current: Int
        let places: Int
        switch variable {
        case .chamber(let chamber):
            guard chamber >= 0, chamber < level.chambers.count, chamber < setting.phases.count else { return nil }
            current = setting.phases[chamber]
            places = 4
        case .harmonic(let packet):
            guard packet >= 0, packet < level.packets.count, packet < setting.harmonics.count,
                  let index = level.packets[packet].allowed.firstIndex(of: setting.harmonics[packet]) else {
                return nil
            }
            current = index
            places = level.packets[packet].allowed.count
        }
        guard let direction = SteppedCommit.unitStep(current: current, count: count, places: places),
              PhasePrismCrystal.stepped(level, setting, variable: variable, direction: direction) != nil else {
            return nil
        }
        switch variable {
        case .chamber(let chamber): return .phase(chamber: chamber, direction: direction, tick: tick)
        case .harmonic(let packet): return .harmonic(packet: packet, direction: direction, tick: tick)
        }
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down (the file header): ``PhasePrismPicking/target(_:level:setting:)`` of
    /// the pick on the snapshot's pickables at the shown `setting`, a steppable chamber's hub ring filled in and
    /// dropped near the projected centre; a snapshot or state of another level turns every part into a blocker.
    /// Cost: one pick and one ring. Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: PrismSceneSnapshot, camera: OrbitCamera,
                            level: PhasePrismLevel, settings: PrismInputSettings, setting: PrismSetting,
                            usable: Bool) -> TwistTarget<PrismControl> {
        let pick: PrismPick = PhasePrismPicking.pick(at: event.location, viewport: viewport, camera: camera,
                                                     pickables: PhasePrismPicking.pickables(snapshot), level: level,
                                                     snapshot: snapshot, touchRadius: settings.touchRadius)
        if !usable {
            if case .none = pick { return .empty }
            return .blocker
        }
        let target: TwistTarget<PrismControl> = PhasePrismPicking.target(pick, level: level, setting: setting)
        guard case .control(let control, _, let limit) = target, limit >= 1,
              case .dial(.chamber(let chamber)) = control else {
            return target
        }
        let ring: RingTwist? = PhasePrismPicking.twist(chamber: chamber, level: level, viewport: viewport,
                                                       camera: camera, minimumExtent: settings.touchRadius)
        return .control(control, twist: ring?.usable(at: event.location, touchRadius: settings.touchRadius),
                        limit: limit)
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the pending step, the actions and the feedback.
    /// `state` (nil: the level's start) supplies the setting of a commit and of a reading and the outcome of an
    /// explanation. A `.select` that starts a twist (`TwistGestureOutput.startsTwist(at:)`) selects without reading; a
    /// tap's `.select` of a dial, ring or cage selects and reads it; a tap's `.select` of a bead only reads it.
    ///
    /// Range: any flow output (a forged one included: a `.pending` or `.commit` beyond ±1 or on a dial that cannot
    /// step changes nothing and sends nothing). Cost: O(events) plus a reading or one `stepped`. Deterministic.
    /// Public for the shared `TwistTouchHandling`.
    public mutating func apply(_ result: TwistGestureOutput<PrismControl>, state: PrismPlayState?,
                               tick: Int) -> PrismInteractionOutput {
        var actions: [PhasePrismAction] = []
        var feedback: [PrismFeedback] = []
        let shown: PrismSetting = shownSetting(state)
        for (index, event) in result.events.enumerated() {
            switch event {
            case .select(let control):
                guard !session.suppressed else { continue }
                feedback += select(control, twistStart: result.startsTwist(at: index), setting: shown)
            case .pending(let control, let count):
                guard !session.suppressed, case .dial(let variable) = control,
                      PhasePrismPicking.isSteppable(variable, level: level, setting: shown), abs(count) <= 1 else {
                    continue
                }
                if selection != .dial(variable) { choose(.dial(variable)) }
                session.pend(control, steps: count)
            case .commit(let control, let count):
                guard session.takeCommit(), actions.isEmpty, case .dial(let variable) = control,
                      let action = Self.commitAction(variable, count: count, level: level, setting: shown,
                                                     tick: tick) else {
                    continue
                }
                actions.append(action)
            case .blocked(let control):
                guard !session.suppressed, case .dial(let variable) = control else { continue }
                feedback += blockedFeedback(variable)
            case .discardPending:
                session.discardPending()
            case .clearSelection:
                choose(nil)
            case .explain:
                guard !session.suppressed else { continue }
                let outcome: PrismOutcome = (state ?? lastState ?? startState).outcome
                feedback.append(.announce(PhasePrismInputMap.endedText(outcome)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    // MARK: - Dials and selection

    /// The feedback of a tap's or a twist start's `.select` of `control` at `setting` (the file header): a dial, ring
    /// or cage of the level is chosen (a dial read unless `twistStart`), a bead is read only; anything outside the
    /// level changes nothing. Cost: one reading (one readout per packet involved). Deterministic.
    mutating func select(_ control: PrismControl, twistStart: Bool, setting: PrismSetting) -> [PrismFeedback] {
        switch control {
        case .dial(let variable):
            guard PhasePrismPicking.isDial(variable, level: level) else { return [] }
            choose(.dial(variable))
            if twistStart { return [] }
            guard let text = reading(.dial(variable), setting: setting) else { return [] }
            return [.announce(text)]
        case .ring(let ring):
            guard ring >= 0, ring < ringCount else { return [] }
            choose(.ring(ring))
            guard let text = reading(.ring(ring), setting: setting) else { return [] }
            return [.announce(text)]
        case .cage(let trap):
            guard trap >= 0, trap < level.traps.count else { return [] }
            choose(.cage(trap))
            guard let text = reading(.cage(trap), setting: setting) else { return [] }
            return [.announce(text)]
        case .bead(let packet, let layer, let lane):
            let text: String = PhasePrismInputMap.beadText(packet: packet, layer: layer, lane: lane, level: level,
                                                           setting: setting)
            return text.isEmpty ? [] : [.announce(text)]
        }
    }

    /// The feedback of a blocked drag or adjustment on dial `variable` (FR-R03G0806-009): `lockDial` and the refusal
    /// text of `fixedChamber` (a fixed chamber) or `harmonicLocked` (a one-harmonic packet); empty for a dial the
    /// level lets turn or a dial outside the level. Cost: O(1). Deterministic.
    func blockedFeedback(_ variable: PrismVariable) -> [PrismFeedback] {
        guard PhasePrismPicking.isLocked(variable, level: level) else { return [] }
        let reason: PrismRejectReason
        let action: PhasePrismAction
        switch variable {
        case .chamber(let chamber):
            reason = .fixedChamber
            action = .phase(chamber: chamber, direction: 1, tick: lastTick)
        case .harmonic(let packet):
            reason = .harmonicLocked
            action = .harmonic(packet: packet, direction: 1, tick: lastTick)
        }
        var out: [PrismFeedback] = [.cue(PrismCue(reason: reason))]
        if let text = PhasePrismInputMap.refusalText(reason, action: action, level: level,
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
    mutating func choose(_ part: PrismSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<PrismControl>) -> Bool in
            guard case .dial(let variable) = turn.control else { return false }
            return part == .dial(variable)
        })
        selection = part
    }

    /// The reading of `part` at `setting`: a chamber's or a source's reading, a ring's or a cage's; nil for a part
    /// outside the level. Cost: one reading. Deterministic.
    func reading(_ part: PrismSelection, setting: PrismSetting) -> String? {
        let text: String
        switch part {
        case .dial(.chamber(let chamber)):
            text = PhasePrismInputMap.chamberReading(chamber, level: level, setting: setting)
        case .dial(.harmonic(let packet)):
            text = PhasePrismInputMap.sourceReading(packet, level: level, setting: setting)
        case .ring(let ring):
            text = PhasePrismInputMap.ringReading(ring, level: level, setting: setting)
        case .cage(let trap):
            text = PhasePrismInputMap.cageReading(trap, level: level, setting: setting)
        }
        return text.isEmpty ? nil : text
    }

    /// True when `state` belongs to this level: same fingerprint and a board of the level
    /// (`PhasePrismPuzzle.isBoard`). Cost: O(chambers + packets · |allowed|).
    func consistent(_ state: PrismPlayState) -> Bool {
        state.levelFingerprint == levelFingerprint && PhasePrismPuzzle(level: level).isBoard(state.setting)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and a board of the level.
    /// Cost: O(chambers + packets · |allowed|).
    func belongs(_ snapshot: PrismSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint && PhasePrismPuzzle(level: level).isBoard(snapshot.setting)
    }

    /// The setting shown: that of `state` when it belongs to the level, else the level's start setting.
    /// Cost: O(chambers + packets · |allowed|).
    func shownSetting(_ state: PrismPlayState?) -> PrismSetting {
        if let state, consistent(state) { return state.setting }
        return level.startSetting
    }

    /// An output with the controller's current selection and pending step.
    func output(actions: [PhasePrismAction] = [], cameraChanged: Bool = false,
                feedback: [PrismFeedback] = []) -> PrismInteractionOutput {
        PrismInteractionOutput(actions: actions, selection: selection, pending: pending, cameraChanged: cameraChanged,
                               feedback: feedback)
    }

    /// The output of an input that changes nothing (`TwistTouchHandling`): `output()` with no action, no camera
    /// change and no feedback.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> PrismInteractionOutput {
        output()
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session.
extension PhasePrismInteraction: TwistTouchHandling {}

/// The actions and pending step the shared touch wrappers read and write.
extension PrismInteractionOutput: TwistTouchOutput {}
