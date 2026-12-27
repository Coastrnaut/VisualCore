// PendulumTimeglassInteraction — feature R03-G19-06 T-R03G1906-018, 021, 024, 030, 036, 041 (agent C)
// (FR-R03G1906-001 … 003, 005, 007, 009 … 012; SC-R03G1906-001, 002, 004, 005; spec §Edge Cases, §Replay, invalid
// actions, UI and limits; research D9, D10, D13; data-model.md §State changes of the controller; contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/interaction.md §Rules of the controller). The pure
// controller of Pendulum Timeglass: pointer events, key commands, strip presses and accessibility actions in; at most
// one action, a selection, a wanted tick, camera changes and feedback out.
//
// The touch phases, the arbiter, the bounded orbit at π/600 rad per point and the step rounding live in the shared
// `TwistControlGesture`; the shared `TwistControlSession` keeps the pointers, `TwistTouchHandling` wraps `handle`,
// `time(now:)` and `cancel()`, and `SphereFramer` frames the orbit. This file gives the flow one target per touch,
// picked once at the touch-down on what is drawn (`PendulumTimeglassPicking`; the pickables are kept per drawn state in
// the shared `ScenePickCache`), and gives its events their meaning:
//   - slot, badge, pendulum, mark: a tap selects and reads, a drag orbits;
//   - echo: a tap selects its pendulum and goes to its tick; the bed: a tap goes to the nearest tick, computed at the
//     touch-down. A drag from either scrubs: screen +x is later, one tick per step travel (the shared `TickScrub`);
//   - empty space: a tap clears the selection, a double tap resets the view, a drag orbits.
// No touch makes an action. A scrub works after the end of the play too, so the flow never hears that the play ended
// (D9). It ends with the touch, also at 0 steps; a second finger or a system cancel puts its first tick back.
//
// Every command (a key, a strip press, an accessibility action) first ends the touch in progress: the shared
// `endForCommand()` makes a press or a scrub inert, the scrub's first tick comes back, and `isTouchEnded` drops what
// the rest of the touch would still send, because the shared step leaves a press on empty space alone and its late tap
// would clear the selection the command just made. An orbit or a pinch goes on; it moves only the camera.
//
// The controller applies no action: the caller does, and reports back through `accepted(_:play:)` and
// `rejected(_:action:play:)`. Its level never changes: input of another level clears the selection, ends a scrub at its
// first tick and only blocks. The picture is paced by the caller (`TickPacer` over `TimeglassPictureContent`). Ticks
// come only from the caller and times only from event timestamps and `time(now:)`: no clock, no random source, no
// UIKit, so transcripts replay bit-identically. Nothing here is saved.
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreScenes

/// The selected pendulum and its chosen slot.
///
/// Range: a pendulum of the level, locked ones too, and a slot 0 … L − 1. Cost: O(1). Deterministic. Never persisted.
public struct TimeglassSelection: Sendable, Equatable {
    /// The pendulum index. Range: 0 ..< n. Cost: O(1). Deterministic.
    public let pendulum: Int
    /// The chosen slot. Range: 0 ..< L. Cost: O(1). Deterministic.
    public let slot: Int

    /// A selection with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(pendulum: Int, slot: Int) {
        self.pendulum = pendulum
        self.slot = slot
    }
}

/// One piece of feedback: a cue of the rules or a text.
///
/// Range: any cue; a text of the fixed table of `PendulumTimeglassInputMap`. Cost: O(1). Deterministic.
public enum TimeglassFeedback: Sendable, Equatable {
    /// The cue of a refusal; the presenter draws it, also in its Reduce Motion form.
    case cue(ActionRejected.Cue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What the input view hands over with every input: the play and the present the picture shows.
///
/// Range: a play and a present of the drawn level. Cost: O(1). Deterministic.
public struct TimeglassInputState: Sendable, Equatable {
    /// The play as it is now; it may be newer than the picture. Range: any play. Cost: O(1). Deterministic.
    public let play: PendulumTimeglassPlay
    /// The present the picture shows. Range: any present. Cost: O(1). Deterministic.
    public let present: TimeglassPresent

    /// A state with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(play: PendulumTimeglassPlay, present: TimeglassPresent) {
        self.play = play
        self.present = present
    }
}

/// What one input produced; at most one action.
///
/// Range: `actions` holds 0 or 1 action; selection, scrub and wanted tick are the controller's after the input. Cost:
/// O(feedback). Deterministic.
public struct TimeglassInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply: 0 or 1. Cost: O(1). Deterministic.
    public var actions: [PendulumTimeglassAction]
    /// The selection after the input, or nil. Cost: O(1). Deterministic.
    public var selection: TimeglassSelection?
    /// The scrub in progress, or nil. Cost: O(1). Deterministic.
    public var pending: TickScrub?
    /// The tick the picture shall show. Range: 0 … H. Cost: O(1). Deterministic.
    public var wantedTick: Int
    /// Whether this input moved or reset the camera. Cost: O(1). Deterministic.
    public var cameraChanged: Bool
    /// Cues and texts in order. Cost: O(1). Deterministic.
    public var feedback: [TimeglassFeedback]

    /// An output with the given fields. Range: any values. Cost: O(1). Deterministic.
    public init(actions: [PendulumTimeglassAction] = [], selection: TimeglassSelection? = nil,
                pending: TickScrub? = nil, wantedTick: Int = 0, cameraChanged: Bool = false,
                feedback: [TimeglassFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.wantedTick = wantedTick
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

extension TimeglassInteractionOutput: TwistTouchOutput {}

/// Everything of the picture but its tick; the content of the pacer's states.
///
/// Range: a schedule of the named level. Cost: O(n · L) to compare. Deterministic.
public struct TimeglassPictureContent: Sendable, Equatable {
    /// The level's id, so that a new level counts as a change. Cost: O(1). Deterministic.
    public let levelID: String
    /// The schedule drawn. Cost: O(1). Deterministic.
    public let schedule: TimeglassSchedule
    /// The highlighted selection, or nil. Cost: O(1). Deterministic.
    public let selection: TimeglassSelection?
    /// The highlight's gain. Range: 0 … 1. Cost: O(1). Deterministic.
    public let gain: Double

    /// A content with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(levelID: String, schedule: TimeglassSchedule, selection: TimeglassSelection?, gain: Double) {
        self.levelID = levelID
        self.schedule = schedule
        self.selection = selection
        self.gain = gain
    }
}

/// What the pickables of a drawn picture depend on, for the shared `ScenePickCache`.
///
/// Range: any snapshot and present. Cost: O(n · L) to compare. Deterministic.
struct TimeglassPickKey: Sendable, Equatable {
    /// The snapshot's level, so that another level is never mistaken for this one.
    let levelFingerprint: String
    /// The schedule the snapshot shows.
    let schedule: TimeglassSchedule
    /// The snapshot's tick.
    let tick: Int
    /// The requested quality tier.
    let tier: Int
    /// The detail row used.
    let detailTier: Int
    /// The present drawn.
    let present: TimeglassPresent

    /// The key of `snapshot` drawn at `present`. Cost: O(1).
    init(_ snapshot: TimeglassSceneSnapshot, present: TimeglassPresent) {
        self.levelFingerprint = snapshot.levelFingerprint
        self.schedule = snapshot.schedule
        self.tick = snapshot.tick
        self.tier = snapshot.tier
        self.detailTier = snapshot.detailTier
        self.present = present
    }
}

/// The pure touch, key and accessibility controller of one level (see the file header).
///
/// Range: one level, its snapshots and plays, 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick over at most 529 pickables, cut once per drawn state; a reading one readout; every other event O(1)
/// besides the shared flow. Deterministic: equal input sequences give equal outputs on every platform.
public struct PendulumTimeglassInteraction: Sendable {
    /// The level played; it never changes. Range: a checked level. Cost: O(1) to read. Deterministic.
    public let level: PendulumTimeglassLevel
    /// The checked settings. Range: see ``TimeglassInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: TimeglassInputSettings
    /// The selection, or nil. Range: a pendulum and slot of the level. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: TimeglassSelection?
    /// The tick the picture shall show. Range: 0 … H, always. Cost: O(1) to read. Deterministic.
    public internal(set) var wantedTick: Int
    /// The scrub in progress, or nil. Range: nil unless a pointer is down. Cost: O(1) to read. Deterministic.
    public private(set) var pending: TickScrub?
    /// The shared session: flow, orbit and pointers. Public for the shared `TwistTouchHandling`; other callers only
    /// read it. Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<TimeglassControl>
    /// The last play seen, for taps that `time(now:)` recognizes; nil before any input. Public for the shared
    /// `TwistTouchHandling`. Range: nil or any play. Cost: O(1) to read. Deterministic.
    public var lastState: PendulumTimeglassPlay?
    /// The last action tick seen; 0 before any input. Public for the shared `TwistTouchHandling`. Range: any tick.
    /// Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0
    /// The level's fingerprint, kept so that a snapshot check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// The pickables of the last touch-down (`cuts` counts the cuts made).
    var pickCache: ScenePickCache<TimeglassPickKey> = ScenePickCache<TimeglassPickKey>()
    /// The tick nearest the point where the last touch met the time field; nil for a touch that met something else.
    private var fieldTick: Int?
    /// Whether a command ended the touch in progress: its events are dropped until the next touch begins.
    private var isTouchEnded: Bool = false

    /// A controller at the authored view of `snapshot` for the view's `aspect`: nothing selected, the wanted tick at
    /// `PendulumTimeglassSceneCompiler.focusTick` of the play's schedule.
    ///
    /// Range: a snapshot and a play of `level` (another play counts as the level's start); an aspect that is not finite
    /// or not positive frames as 1. Cost: one run and one level fingerprint. Deterministic.
    public init(level: PendulumTimeglassLevel, snapshot: TimeglassSceneSnapshot, play: PendulumTimeglassPlay,
                settings: TimeglassInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.settings = settings
        self.levelFingerprint = level.fingerprint
        let schedule: TimeglassSchedule = PendulumTimeglassInputMap.shownSchedule(play, level: level)
        let focus: Int = PendulumTimeglassSceneCompiler.focusTick(level, schedule)
        self.wantedTick = TickScrub.moved(focus, by: 0, last: level.horizon)
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<TimeglassControl>(orbit: framer.initialOrbit,
                                                             stepTravel: settings.twist.stepTravel)
    }

    /// The bounded orbit. Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The one camera of picking and drawing. Range: a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera { framer.camera(orbit: session.orbit) }

    // MARK: - Touches

    /// One pointer event in points, with the snapshot drawn, the play, the present drawn and the caller's tick. At most
    /// one pick, and never an action.
    ///
    /// The first `began` of a touch frames the orbit for `viewport` and picks once; the later events keep that pick
    /// whatever they carry. A snapshot or play of another level clears the selection, puts a scrub back to its first
    /// tick, silences the touch and only blocks.
    ///
    /// Range: an event with a location, time or viewport that is not finite changes nothing. Cost: see the type.
    /// Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: TimeglassSceneSnapshot,
                                state: TimeglassInputState, tick: Int) -> TimeglassInteractionOutput {
        guard event.location.isFinite, event.timestamp.isFinite, viewport.isFinite else { return output() }
        let usable: Bool = snapshot.levelFingerprint == levelFingerprint && isOwn(state.play)
        if !usable { returnScrub() }
        let begins: Bool = event.phase == .began && session.pointers.isEmpty
        var pickables: [Pickable] = []
        if begins {
            isTouchEnded = false
            fieldTick = nil
            pickables = cutPickables(snapshot, present: state.present)
        }
        let level: PendulumTimeglassLevel = self.level
        let radius: Double = settings.twist.touchRadius
        let cut: [Pickable] = pickables
        var met: Int?
        // `ended` is always false: the flow would explain instead of scrub after the end of the play (research D9).
        let out: TimeglassInteractionOutput = handleTwistTouch(
            event, viewport: viewport, state: state.play, tick: tick, usable: usable, ended: false,
            target: { (view: OrbitCamera) -> TwistTarget<TimeglassControl> in
                let pick: TimeglassPick = PendulumTimeglassPicking.pick(at: event.location, viewport: viewport,
                                                                        camera: view, pickables: cut, level: level,
                                                                        touchRadius: radius)
                guard usable else { return pick == .none ? .empty : .blocker }
                if case .control(.time, let point) = pick { met = Self.nearestTick(point, level: level) }
                return PendulumTimeglassPicking.target(pick, level: level)
            })
        if begins { fieldTick = met }
        return out
    }

    /// Runs the tap timeouts up to `now`, seconds on the clock of the event timestamps.
    ///
    /// Range: a non-finite time changes nothing. Cost: O(1) besides a reading. Deterministic.
    public mutating func time(now: Double) -> TimeglassInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel: a scrub returns to its first tick, every pointer is forgotten, a camera gesture stops where it
    /// is and the selection stays.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> TimeglassInteractionOutput {
        cancelTwistTouch()
    }

    /// Frames the orbit for `viewport` between touches; with a pointer down it does nothing. A moved orbit keeps its
    /// angles and its distance, clamped.
    ///
    /// Range: a viewport that is not finite or has no height changes nothing. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport)
    }

    // MARK: - Commands

    /// Applies one command of a key or the strip: at most one action. The touch in progress ends first and a scrub
    /// returns to its first tick; the command runs from there.
    ///
    /// A selecting command reads what a tap on that pendulum reads, a slot command its slot, a tick command the new
    /// tick. A toggle of a locked pendulum sends nothing while the play is open and gives `lockPendulum` and its text;
    /// after the end it is sent, and the rules refuse it. Without a selection a slot command says "Select a pendulum
    /// first". Undo, redo, restart and check send their action. With a play of another level only the selection clears
    /// and the view resets.
    ///
    /// Range: any command; a slot the loop does not have changes nothing more; `tick` ≥ 0 is expected. Cost: at most
    /// one reading. Deterministic.
    public mutating func command(_ command: TimeglassKeyCommand, state: TimeglassInputState,
                                 tick: Int) -> TimeglassInteractionOutput {
        endTouch()
        lastState = state.play
        lastTick = tick
        if command == .resetView {
            if !isOwn(state.play) { selection = nil }
            let moved: Bool = session.gesture.resetView()
            return output(cameraChanged: moved)
        }
        guard isOwn(state.play) else {
            selection = nil
            return output()
        }
        switch command {
        case .nextPendulum, .previousPendulum:
            guard let next = SceneSelectionCycle.next(count: level.pendulumCount, current: selection?.pendulum,
                                                      forward: command == .nextPendulum) else { return output() }
            // Read first: an output made in the same expression would still carry the old selection.
            let texts: [TimeglassFeedback] = read(next, play: state.play)
            return output(feedback: texts)
        case .moveSlot(let steps):
            return moveSlot(by: steps, play: state.play)
        case .toggleChosen:
            return toggle(nil, play: state.play, tick: tick)
        case .toggleSlot(let slot):
            return toggle(slot, play: state.play, tick: tick)
        case .moveTick(let steps):
            return go(to: TickScrub.moved(wantedTick, by: steps, last: level.horizon), play: state.play)
        case .firstTick:
            return go(to: 0, play: state.play)
        case .lastTick:
            return go(to: level.horizon, play: state.play)
        case .clearSelection:
            selection = nil
            return output()
        case .undo:
            return output(actions: [.undo(tick: tick)])
        case .redo:
            return output(actions: [.redo(tick: tick)])
        case .restart:
            return output(actions: [.restart(tick: tick)])
        case .check:
            return output(actions: [.commit(tick: tick)])
        case .resetView:
            return output()
        }
    }

    /// Performs an accessibility action on element `id`; the touch in progress ends first, but not for an unknown id.
    ///
    /// Pendulum 300 + k: activate selects and reads as a tap does; increment and decrement select it at slot 0 when it
    /// is not selected, then move its slot; "Hold or free slot s" selects it and toggles; the history names send their
    /// action. Time 500: activate reads the shown tick again, increment and decrement move it by one. "Reset view" is
    /// the container's (id −1) and is taken on these elements too. Anything else changes nothing.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: TimeglassInputState,
                                       tick: Int) -> TimeglassInteractionOutput {
        let isTime: Bool = id == PendulumTimeglassPicking.timeID
        let pendulum: Int = id - PendulumTimeglassPicking.pendulumBase
        let isPendulum: Bool = id >= 0 && PendulumTimeglassPicking.isPendulum(pendulum, level: level)
        if action == .resetView {
            return isTime || isPendulum || id == Self.containerID ? command(.resetView, state: state, tick: tick)
                : output()
        }
        guard isTime || isPendulum else { return output() }
        endTouch()
        lastState = state.play
        lastTick = tick
        guard isOwn(state.play) else {
            selection = nil
            return output()
        }
        if isTime {
            switch action {
            case .activate: return go(to: wantedTick, play: state.play)
            case .increment: return command(.moveTick(1), state: state, tick: tick)
            case .decrement: return command(.moveTick(-1), state: state, tick: tick)
            case .named, .resetView: return output()
            }
        }
        switch action {
        case .activate:
            // Read first: an output made in the same expression would still carry the old selection.
            let texts: [TimeglassFeedback] = read(pendulum, play: state.play)
            return output(feedback: texts)
        case .increment, .decrement:
            select(pendulum)
            return command(.moveSlot(action == .increment ? 1 : -1), state: state, tick: tick)
        case .named(let name):
            if let shared = PendulumTimeglassInputMap.history.command(action: name) {
                return command(shared, state: state, tick: tick)
            }
            let slot: Int? = (0..<level.loop).first { (slot: Int) -> Bool in
                PendulumTimeglassInputMap.toggleAction(slot) == name
            }
            guard let slot else { return output() }
            select(pendulum)
            return command(.toggleSlot(slot), state: state, tick: tick)
        case .resetView:
            return output()
        }
    }

    // MARK: - Actions and their feedback

    /// The feedback after `play` accepted `action`: after a toggle the slot, then the pendulum's reading; after undo,
    /// redo or restart the selected pendulum's reading, or "Undone", "Redone", "Restarted"; after a check its text. A
    /// contact found by a check becomes the wanted tick; nothing else changes.
    ///
    /// Range: `play` is the play after the action; none for a play of another level. Cost: at most one readout.
    /// Deterministic.
    public mutating func accepted(_ action: PendulumTimeglassAction,
                                  play: PendulumTimeglassPlay) -> [TimeglassFeedback] {
        guard isOwn(play) else { return [] }
        switch action {
        case .toggle(let id, let slot, _):
            guard let pendulum = PendulumTimeglassRun.pendulum(level, id: id) else { return [] }
            let held: Bool = PendulumTimeglassInputMap.isHeld(pendulum, slot: slot, schedule: play.schedule)
            return [.announce(PendulumTimeglassInputMap.slotText(slot, held: held))] + reading(pendulum, play: play)
        case .undo:
            return selectedReading(play, otherwise: PendulumTimeglassInputMap.undoneText)
        case .redo:
            return selectedReading(play, otherwise: PendulumTimeglassInputMap.redoneText)
        case .restart:
            return selectedReading(play, otherwise: PendulumTimeglassInputMap.restartedText)
        case .commit:
            if case .failedCommit(.contact(let contact, _, _)) = play.outcome {
                wantedTick = TickScrub.moved(contact, by: 0, last: level.horizon)
            }
            guard let text = PendulumTimeglassInputMap.commitText(play.outcome, level: level,
                                                                  schedule: play.schedule) else { return [] }
            return [.announce(text)]
        }
    }

    /// The cue of a refusal, also when it is `none`, then its text when the table has one
    /// (`PendulumTimeglassInputMap.refusalText(_:action:play:)`). Nothing changes and nothing is retried.
    ///
    /// Range: any refusal; `play` is the unchanged play. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: PendulumTimeglassAction,
                         play: PendulumTimeglassPlay) -> [TimeglassFeedback] {
        var feedback: [TimeglassFeedback] = [.cue(rejection.cue)]
        if let text = PendulumTimeglassInputMap.refusalText(rejection.reason, action: action, play: play) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Flow events

    /// Applies the events of the shared flow in order (the file header); never an action. A `.select` that starts a
    /// scrub changes nothing and reads nothing. After a command or an input of another level ended the touch, only the
    /// camera may change. With no pointer down a scrub is over and its tick stays.
    ///
    /// Range: any flow output; a control of another kind or level changes nothing. Cost: O(events) besides a reading.
    /// Deterministic. Public for the shared `TwistTouchHandling`.
    public mutating func apply(_ result: TwistGestureOutput<TimeglassControl>, state: PendulumTimeglassPlay?,
                               tick: Int) -> TimeglassInteractionOutput {
        var feedback: [TimeglassFeedback] = []
        let isSilent: Bool = isTouchEnded || session.suppressed
        for (index, event) in result.events.enumerated() where !isSilent {
            switch event {
            case .select(let control):
                guard !result.startsTwist(at: index) else { continue }
                feedback += tap(control, play: state)
            case .pending(let control, let steps):
                guard PendulumTimeglassPicking.scrubs(control) else { continue }
                session.pend(control, steps: steps)
                scrub(to: steps)
            case .commit(let control, let steps):
                guard session.takeCommit(), PendulumTimeglassPicking.scrubs(control) else { continue }
                scrub(to: steps)
                pending = nil
                feedback += tickReading(play: state)
            case .discardPending:
                session.discardPending()
                returnScrub()
            case .clearSelection:
                selection = nil
            case .blocked, .explain:
                // No control has a limit below 1 and `ended` is never true, so the flow sends neither.
                continue
            }
        }
        if session.pointers.isEmpty { pending = nil }
        return output(cameraChanged: result.cameraChanged, feedback: feedback)
    }

    /// Clears the selection for input of another level, and nothing else. Public for the shared `TwistTouchHandling`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func clearTouchSelection() {
        selection = nil
    }

    /// The output of an input that changes nothing. Public for the shared `TwistTouchHandling`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> TimeglassInteractionOutput {
        output()
    }

    // MARK: - Touch helpers

    /// The id the scene container's own action carries: −1, the shared `SceneAccessibility.resetViewID`, which only
    /// the iOS module can see. Cost: O(1). Deterministic.
    static let containerID: Int = -1

    /// The tick nearest `point`, clamped to 0 … H. Cost: O(1). Deterministic.
    static func nearestTick(_ point: Vec3, level: PendulumTimeglassLevel) -> Int {
        TickScrub.moved(TimeglassPartCodes.echoTick(z: point.z), by: 0, last: level.horizon)
    }

    /// The pickables of `snapshot` drawn at `present`, from the shared cache when its key is the kept one. Cost:
    /// O(n · L) on a hit, else `PendulumTimeglassPicking.pickables(_:level:present:)`. Deterministic.
    private mutating func cutPickables(_ snapshot: TimeglassSceneSnapshot, present: TimeglassPresent) -> [Pickable] {
        let level: PendulumTimeglassLevel = self.level
        return pickCache.pickables(for: TimeglassPickKey(snapshot, present: present), make: { () -> [Pickable] in
            PendulumTimeglassPicking.pickables(snapshot, level: level, present: present)
        })
    }

    /// The first step of every command (contract §Rules of the controller): the flow is inert until every pointer
    /// lifts, a scrub is back at its first tick, and with a pointer down the rest of the touch is dropped. Cost: O(1).
    /// Deterministic.
    private mutating func endTouch() {
        session.endForCommand()
        returnScrub()
        if !session.pointers.isEmpty { isTouchEnded = true }
    }

    /// Ends a scrub at the tick it began on; nothing without one. Cost: O(1). Deterministic.
    private mutating func returnScrub() {
        guard let scrub = pending else { return }
        wantedTick = scrub.start
        pending = nil
    }

    /// Moves the scrub to `steps` from its first tick; the first call starts it at the wanted tick. Cost: O(1).
    /// Deterministic.
    private mutating func scrub(to steps: Int) {
        guard var scrub = pending ?? TickScrub(start: wantedTick, last: level.horizon) else { return }
        scrub.move(to: steps)
        pending = scrub
        wantedTick = scrub.tick
    }

    /// What a tap on `control` does: select and read, or go to a tick and read it. Cost: one reading. Deterministic.
    private mutating func tap(_ control: TimeglassControl, play: PendulumTimeglassPlay?) -> [TimeglassFeedback] {
        guard PendulumTimeglassPicking.contains(control, level: level) else { return [] }
        switch control {
        case .slot(let pendulum, let slot):
            selection = TimeglassSelection(pendulum: pendulum, slot: slot)
            return reading(pendulum, play: play) + slotReading(play: play)
        case .badge(let pendulum), .pendulum(let pendulum), .mark(let pendulum):
            return read(pendulum, play: play)
        case .echo(let pendulum, let tick):
            select(pendulum)
            wantedTick = tick
            return tickReading(play: play)
        case .time:
            guard let fieldTick else { return [] }
            wantedTick = fieldTick
            return tickReading(play: play)
        }
    }

    // MARK: - Command helpers

    /// Goes to `tick` of the level and reads it. Cost: one readout. Deterministic.
    private mutating func go(to tick: Int, play: PendulumTimeglassPlay) -> TimeglassInteractionOutput {
        wantedTick = tick
        return output(feedback: tickReading(play: play))
    }

    /// Moves the chosen slot by `steps`, wrapping in 0 … L − 1, and reads it. Cost: O(n). Deterministic.
    private mutating func moveSlot(by steps: Int, play: PendulumTimeglassPlay) -> TimeglassInteractionOutput {
        guard let current = selection else {
            return output(feedback: [.announce(PendulumTimeglassInputMap.selectPendulumFirst)])
        }
        let loop: Int = level.loop
        let slot: Int = (current.slot + steps % loop + loop) % loop
        selection = TimeglassSelection(pendulum: current.pendulum, slot: slot)
        return output(feedback: slotReading(play: play))
    }

    /// Toggles `slot` of the selected pendulum, or its chosen slot for nil: one action, or the lock's cue and text
    /// while the play is open. Cost: O(1). Deterministic.
    private mutating func toggle(_ slot: Int?, play: PendulumTimeglassPlay, tick: Int) -> TimeglassInteractionOutput {
        guard let current = selection else {
            return output(feedback: [.announce(PendulumTimeglassInputMap.selectPendulumFirst)])
        }
        let chosen: Int = slot ?? current.slot
        let pendulum: Int = current.pendulum
        guard chosen >= 0, chosen < level.loop,
              let id = PendulumTimeglassRun.pendulumID(level, pendulum: pendulum) else { return output() }
        selection = TimeglassSelection(pendulum: pendulum, slot: chosen)
        if level.locked.contains(pendulum), !play.outcome.hasEnded {
            return output(feedback: [.cue(.lockPendulum), .announce(PendulumTimeglassInputMap.lockedText(pendulum))])
        }
        return output(actions: [.toggle(pendulum: id, slot: chosen, tick: tick)])
    }

    // MARK: - Selection and readings

    /// Selects `pendulum`: it keeps its chosen slot when it was selected already, else slot 0. Cost: O(1).
    /// Deterministic.
    private mutating func select(_ pendulum: Int) {
        guard selection?.pendulum != pendulum else { return }
        selection = TimeglassSelection(pendulum: pendulum, slot: 0)
    }

    /// Selects `pendulum` and reads it: what a tap on its badge, Tab and activate do. Cost: one reading. Deterministic.
    private mutating func read(_ pendulum: Int, play: PendulumTimeglassPlay?) -> [TimeglassFeedback] {
        select(pendulum)
        return reading(pendulum, play: play)
    }

    /// The reading of `pendulum`, empty outside the level. Cost: O(n · L). Deterministic.
    private func reading(_ pendulum: Int, play: PendulumTimeglassPlay?) -> [TimeglassFeedback] {
        let schedule: TimeglassSchedule = PendulumTimeglassInputMap.shownSchedule(play, level: level)
        guard let text = PendulumTimeglassInputMap.reading(pendulum, level: level, schedule: schedule) else {
            return []
        }
        return [.announce(text)]
    }

    /// The reading of the selected pendulum, or `text` with nothing selected. Cost: O(n · L). Deterministic.
    private func selectedReading(_ play: PendulumTimeglassPlay, otherwise text: String) -> [TimeglassFeedback] {
        guard let selection else { return [.announce(text)] }
        return reading(selection.pendulum, play: play)
    }

    /// The chosen slot as held or free, empty with nothing selected. Cost: O(n). Deterministic.
    private func slotReading(play: PendulumTimeglassPlay?) -> [TimeglassFeedback] {
        guard let selection else { return [] }
        let schedule: TimeglassSchedule = PendulumTimeglassInputMap.shownSchedule(play, level: level)
        let held: Bool = PendulumTimeglassInputMap.isHeld(selection.pendulum, slot: selection.slot, schedule: schedule)
        return [.announce(PendulumTimeglassInputMap.slotText(selection.slot, held: held))]
    }

    /// The reading of the wanted tick. Cost: one readout. Deterministic.
    private func tickReading(play: PendulumTimeglassPlay?) -> [TimeglassFeedback] {
        let schedule: TimeglassSchedule = PendulumTimeglassInputMap.shownSchedule(play, level: level)
        return [.announce(PendulumTimeglassInputMap.timeValue(wantedTick, level: level, schedule: schedule))]
    }

    // MARK: - Level check and output

    /// Whether `play` is a play of this level. Cost: O(level). Deterministic.
    private func isOwn(_ play: PendulumTimeglassPlay) -> Bool {
        play.level == level
    }

    /// The output of the state now. Cost: O(feedback). Deterministic.
    private func output(actions: [PendulumTimeglassAction] = [], cameraChanged: Bool = false,
                        feedback: [TimeglassFeedback] = []) -> TimeglassInteractionOutput {
        TimeglassInteractionOutput(actions: actions, selection: selection, pending: pending, wantedTick: wantedTick,
                                   cameraChanged: cameraChanged, feedback: feedback)
    }
}

extension PendulumTimeglassInteraction: TwistTouchHandling {}
