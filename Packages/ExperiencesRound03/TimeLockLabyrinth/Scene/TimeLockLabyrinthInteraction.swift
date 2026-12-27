// TimeLockLabyrinthInteraction — feature R03-G20-06 T-R03G2006-009, 012, 016, 026, 029, 034 (agent B)
// (FR-R03G2006-001 … 003, 005, 007, 009 … 012; SC-R03G2006-001, 002, 004, 005; spec §Edge Cases, §Replay, invalid
// actions, UI and limits; research D1, D9, D10; data-model.md §State changes of the controller; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §Rules of the controller). The pure
// controller of Time-Lock Labyrinth: pointer events, key commands, strip presses and accessibility actions in; at most
// one action, a selection, a wanted tick, camera changes and feedback out.
//
// The touch phases, the arbiter, the bounded orbit and the step rounding live in the shared `TwistControlGesture`; the
// shared `TwistControlSession` keeps the pointers, `TwistTouchHandling` wraps `handle`, `time(now:)` and `cancel()`,
// `TickScrubSession` keeps the wanted tick and `SphereFramer` frames the orbit. This file gives the flow one target per
// touch, picked once at the touch-down on what is drawn (`TimeLockLabyrinthPicking`; the parts that never move are kept
// per snapshot in the shared `ScenePickCache`), and gives its events their meaning:
//   - slot, hub, frame, pane: a tap selects and reads, a drag orbits;
//   - echo: a tap goes to its tick and reads it; the rail: a tap reads the wanted tick. A drag from either scrubs;
//   - traveler, sentinel: a tap reads it at the wanted tick, a drag orbits;
//   - empty space: a tap clears the selection, a double tap resets the view, a drag orbits.
// Time stands upright here, and the flow counts steps along screen +x. So the touches of a scrub are turned by a
// quarter about their touch-down (`ScrubTurn`) before the flow sees them: up is later, one tick per step travel. The
// pick itself takes the untouched point, and an orbit is never turned.
// No touch makes an action. A scrub works after the end of the play too, so the flow never hears that the play ended.
// It ends with the touch, also at 0 steps; a second finger or a system cancel puts its first tick back.
//
// Every command (a key, a strip press, an accessibility action) first ends the touch in progress: the shared
// `endForCommand()` makes the flow inert, a scrub goes back to its first tick, and what the rest of that touch sends is
// dropped, but for the camera. An accessibility action that the element does not have is no command and ends nothing.
//
// The controller applies no action: the caller does, and reports back through `accepted(_:before:play:)` and
// `rejected(_:action:play:)`. Its level never changes: input of another level clears the selection, ends a scrub at its
// first tick and only blocks. The picture is paced by the caller (`LabyrinthPicturePacer`). Ticks come only from the
// caller and times only from event timestamps and `time(now:)`: no clock, no random source, no UIKit, so transcripts
// replay bit-identically. Nothing here is saved.
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes

/// The selected gate and its chosen slot.
///
/// Range: a gate of the level, locked ones too, and a slot 0 … L − 1. Cost: O(1). Deterministic. Never persisted.
public struct LabyrinthSelection: Sendable, Equatable {
    /// The gate index. Range: 0 ..< g. Cost: O(1). Deterministic.
    public let gate: Int
    /// The chosen slot. Range: 0 ..< L. Cost: O(1). Deterministic.
    public let slot: Int

    /// A selection with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(gate: Int, slot: Int) {
        self.gate = gate
        self.slot = slot
    }
}

/// One piece of feedback: a cue of the rules or a text.
///
/// Range: any cue; a text of the fixed table of `TimeLockLabyrinthInputMap`. Cost: O(1). Deterministic.
public enum LabyrinthFeedback: Sendable, Equatable {
    /// The cue of a refusal, which the presenter draws; a text for VoiceOver and the status line.
    case cue(ActionRejected.Cue), announce(String)
}

/// What the input view hands over with every input: the play and the present the picture shows.
///
/// Range: a play and a present of the drawn level. Cost: O(1). Deterministic.
public struct LabyrinthInputState: Sendable, Equatable {
    /// The play as it is now; it may be newer than the picture. Range: any play. Cost: O(1). Deterministic.
    public let play: TimeLockLabyrinthPlay
    /// The present the picture shows. Range: any present. Cost: O(1). Deterministic.
    public let present: LabyrinthPresent

    /// A state with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(play: TimeLockLabyrinthPlay, present: LabyrinthPresent) {
        self.play = play
        self.present = present
    }
}

/// What one input produced; at most one action.
///
/// Range: `actions` holds 0 or 1 action; selection, scrub and wanted tick are the controller's after the input. Cost:
/// O(feedback). Deterministic.
public struct LabyrinthInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply: 0 or 1. Cost: O(1). Deterministic.
    public var actions: [TimeLockLabyrinthAction]
    /// The selection after the input, or nil. Cost: O(1). Deterministic.
    public var selection: LabyrinthSelection?
    /// The scrub in progress, or nil. Cost: O(1). Deterministic.
    public var pending: TickScrub?
    /// The tick the picture shall show. Range: 0 … H. Cost: O(1). Deterministic.
    public var wantedTick: Int
    /// Whether this input moved or reset the camera. Cost: O(1). Deterministic.
    public var cameraChanged: Bool
    /// Cues and texts in order. Cost: O(1). Deterministic.
    public var feedback: [LabyrinthFeedback]

    /// An output with the given fields. Range: any values. Cost: O(1). Deterministic.
    public init(actions: [TimeLockLabyrinthAction] = [], selection: LabyrinthSelection? = nil,
                pending: TickScrub? = nil, wantedTick: Int = 0, cameraChanged: Bool = false,
                feedback: [LabyrinthFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.wantedTick = wantedTick
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

extension LabyrinthInteractionOutput: TwistTouchOutput {}

/// The quarter turn of a scrub's touches: screen up becomes the flow's +x.
///
/// Range: any points. Cost: O(1). Deterministic: two subtractions and one addition per coordinate.
public struct ScrubTurn: Sendable, Equatable {
    /// The touch-down the touches are turned about; nil: they pass unchanged. Range: any point. Cost: O(1).
    /// Deterministic.
    public private(set) var pivot: Vec2?

    /// A turn that turns nothing. Cost: O(1). Deterministic.
    public init() {}

    /// Starts turning about `down`; called from the target closure of a scrub's touch-down only.
    ///
    /// Range: any finite point. Cost: O(1). Deterministic.
    public mutating func begin(at down: Vec2) {
        pivot = down
    }

    /// Ends it; the next touch passes unchanged. Range: any time. Cost: O(1). Deterministic.
    public mutating func end() {
        pivot = nil
    }

    /// `p` turned: (pivot.x − (p.y − pivot.y), pivot.y + (p.x − pivot.x)), or `p` with no pivot. The pivot itself stays
    /// where it is, and lengths are kept, so the flow's slop and tap limits hold as they are.
    ///
    /// Range: any point; one that is not finite stays not finite. Cost: O(1). Deterministic.
    public func turned(_ p: Vec2) -> Vec2 {
        guard let pivot else { return p }
        return Vec2(pivot.x - (p.y - pivot.y), pivot.y + (p.x - pivot.x))
    }
}

/// What the pickables that never move depend on, for the shared `ScenePickCache`: the snapshot, not the present.
///
/// Range: any snapshot. Cost: O(g · L) to compare. Deterministic.
struct LabyrinthPickKey: Sendable, Equatable {
    /// The snapshot's level, so that another level is never mistaken for this one.
    let levelFingerprint: String
    /// The patterns the snapshot shows.
    let patterns: LabyrinthPatterns
    /// The snapshot's tick: a door's frame is cut from the door of this tick.
    let tick: Int
    /// The requested quality tier.
    let tier: Int
    /// The detail row used.
    let detailTier: Int

    /// The key of `snapshot`. Cost: O(1).
    init(_ snapshot: LabyrinthSceneSnapshot) {
        self.levelFingerprint = snapshot.levelFingerprint
        self.patterns = snapshot.patterns
        self.tick = snapshot.tick
        self.tier = snapshot.tier
        self.detailTier = snapshot.detailTier
    }
}

/// The pure touch, key and accessibility controller of one level (see the file header).
///
/// Range: one level, its snapshots and plays, 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick over at most 75 pickables, most of them cut once per snapshot; a reading at most two readouts; every
/// other event O(1) besides the shared flow. Deterministic: equal input sequences give equal outputs on every platform.
public struct TimeLockLabyrinthInteraction: Sendable {
    /// The level played; it never changes. Range: a checked level. Cost: O(1) to read. Deterministic.
    public let level: TimeLockLabyrinthLevel
    /// The checked settings. Range: see ``LabyrinthInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: LabyrinthInputSettings
    /// The selection, or nil. Range: a gate and slot of the level. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: LabyrinthSelection?
    /// The tick the picture shall show. Range: 0 … H, always. Cost: O(1) to read. Deterministic.
    public var wantedTick: Int { scrub.wantedTick }
    /// The scrub in progress, or nil. Range: nil unless a pointer is down. Cost: O(1) to read. Deterministic.
    public var pending: TickScrub? { scrub.pending }
    /// The shared session: flow, orbit and pointers. Public for the shared `TwistTouchHandling`; other callers only
    /// read it. Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<LabyrinthControl>
    /// The last play seen, for taps that `time(now:)` recognizes; nil before any input. Public for the shared
    /// `TwistTouchHandling`. Range: nil or any play. Cost: O(1) to read. Deterministic.
    public var lastState: TimeLockLabyrinthPlay?
    /// The last action tick seen; 0 before any input. Public for the shared `TwistTouchHandling`. Range: any tick.
    /// Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0
    /// The level's fingerprint, kept so that a snapshot check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// The pickables of the last snapshot touched that never move (`cuts` counts the cuts made).
    var pickCache: ScenePickCache<LabyrinthPickKey> = ScenePickCache<LabyrinthPickKey>()
    /// The quarter turn of the scrub in progress.
    private(set) var turn: ScrubTurn = ScrubTurn()
    /// The wanted tick, the scrub in progress and whether a command ended the touch (the shared `TickScrubSession`).
    private var scrub: TickScrubSession

    /// A controller at the authored view of `snapshot` for the view's `aspect`: nothing selected, the wanted tick at
    /// `TimeLockLabyrinthSceneCompiler.focusTick` of the play's patterns.
    ///
    /// Range: a snapshot and a play of `level` (another play counts as the level's start); an aspect that is not finite
    /// or not positive frames as 1. Cost: one run and one level fingerprint. Deterministic.
    public init(level: TimeLockLabyrinthLevel, snapshot: LabyrinthSceneSnapshot, play: TimeLockLabyrinthPlay,
                settings: LabyrinthInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.settings = settings
        self.levelFingerprint = level.fingerprint
        let patterns: LabyrinthPatterns = TimeLockLabyrinthInputMap.shownPatterns(play, level: level)
        let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, patterns)
        self.scrub = TickScrubSession(tick: focus, last: level.horizon)
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<LabyrinthControl>(orbit: framer.initialOrbit,
                                                             stepTravel: settings.twist.stepTravel)
    }

    /// The bounded orbit. Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The one camera of picking and drawing. Range: a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera { framer.camera(orbit: session.orbit) }

    // MARK: - Touches

    /// One pointer event in points, with the snapshots drawn, the play, the present drawn and the caller's tick. At
    /// most one pick, and never an action.
    ///
    /// The first `began` of a touch frames the orbit for `viewport` and picks once, with the untouched point; the later
    /// events keep that pick whatever they carry. When it met an echo or the rail, every location that follows is
    /// turned about it (``ScrubTurn``) until no pointer is down. A snapshot or play of another level clears the
    /// selection, puts a scrub back to its first tick, silences the touch and only blocks.
    ///
    /// Range: an event with a location, time or viewport that is not finite changes nothing. Cost: see the type.
    /// Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: LabyrinthDrawnScene,
                                state: LabyrinthInputState, tick: Int) -> LabyrinthInteractionOutput {
        guard event.location.isFinite, event.timestamp.isFinite, viewport.isFinite else { return output() }
        let isDrawn: Bool = snapshot.lower.levelFingerprint == levelFingerprint
            && (snapshot.upper?.levelFingerprint ?? levelFingerprint) == levelFingerprint
        let usable: Bool = isDrawn && isOwn(state.play)
        if !usable { scrub.discard() }
        var pickables: [Pickable] = []
        if event.phase == .began, session.pointers.isEmpty {
            turn.end()
            scrub.touchBegan()
            pickables = cutPickables(snapshot, present: state.present)
        }
        let level: TimeLockLabyrinthLevel = self.level
        let radius: Double = settings.twist.touchRadius
        let cut: [Pickable] = pickables
        let turned: PointerEvent = PointerEvent(id: event.id, phase: event.phase, location: turn.turned(event.location),
                                                timestamp: event.timestamp)
        // The closure runs inside a mutating call on this value, so it turns a copy.
        var next: ScrubTurn = turn
        // `ended` is always false: the flow would explain instead of scrub after the end of the play.
        let out: LabyrinthInteractionOutput = handleTwistTouch(
            turned, viewport: viewport, state: state.play, tick: tick, usable: usable, ended: false,
            target: { (view: OrbitCamera) -> TwistTarget<LabyrinthControl> in
                let pick: LabyrinthPick = TimeLockLabyrinthPicking.pick(at: event.location, viewport: viewport,
                                                                        camera: view, pickables: cut, level: level,
                                                                        touchRadius: radius)
                guard usable else { return pick == .none ? .empty : .blocker }
                if case .control(let control) = pick, TimeLockLabyrinthPicking.scrubs(control) {
                    next.begin(at: event.location)
                }
                return TimeLockLabyrinthPicking.target(pick, level: level)
            })
        turn = next
        if session.pointers.isEmpty { turn.end() }
        return out
    }

    /// Runs the tap timeouts up to `now`, seconds on the clock of the event timestamps.
    ///
    /// Range: a non-finite time changes nothing. Cost: O(1) besides a reading. Deterministic.
    public mutating func time(now: Double) -> LabyrinthInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel: a scrub returns to its first tick, every pointer is forgotten, a camera gesture stops where it
    /// is and the selection stays.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> LabyrinthInteractionOutput {
        turn.end()
        return cancelTwistTouch()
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
    /// A selecting command reads what a tap on that gate reads, a slot command its slot, a tick command the new tick. A
    /// toggle of a locked gate sends nothing while the play is open and gives `lockGate` and its text; after the end it
    /// is sent, and the rules refuse it. Without a selection a slot command says "Select a gate first". Undo, redo,
    /// restart and check send their action. With a play of another level only the selection clears and the view resets.
    ///
    /// Range: any command; a slot the loop does not have changes nothing more; `tick` ≥ 0 is expected. Cost: at most
    /// one reading. Deterministic.
    public mutating func command(_ command: LabyrinthKeyCommand, state: LabyrinthInputState,
                                 tick: Int) -> LabyrinthInteractionOutput {
        begin(state: state, tick: tick)
        guard isOwn(state.play) else {
            selection = nil
            let moved: Bool = command == .resetView ? session.gesture.resetView() : false
            return output(cameraChanged: moved)
        }
        switch command {
        case .nextGate, .previousGate:
            guard let next = SceneSelectionCycle.next(count: level.gateCount, current: selection?.gate,
                                                      forward: command == .nextGate) else { return output() }
            return select(reading: next, play: state.play)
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
            let moved: Bool = session.gesture.resetView()
            return output(cameraChanged: moved)
        }
    }

    /// Performs an accessibility action on element `id`; the touch in progress ends first.
    ///
    /// Gate k: activate selects and reads as a tap does; increment and decrement select it at slot 0 when it is not
    /// selected, then move its slot; "Open or close slot s" selects it and toggles; the history names send their
    /// action. Time, 16: activate reads the wanted tick again, increment and decrement move it by one. "Reset view" is
    /// the container's (id −1) and is taken on these elements too. An id the level does not have, and an action its
    /// element does not have, change nothing and leave the touch as it is.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: LabyrinthInputState,
                                       tick: Int) -> LabyrinthInteractionOutput {
        let isTime: Bool = id == TimeLockLabyrinthInputMap.timeElementID
        let isGate: Bool = TimeLockLabyrinthPicking.isGate(id, level: level)
        if action == .resetView {
            guard isTime || isGate || id == Self.containerID else { return output() }
            return command(.resetView, state: state, tick: tick)
        }
        if isTime {
            switch action {
            case .activate: return command(.moveTick(0), state: state, tick: tick)
            case .increment: return command(.moveTick(1), state: state, tick: tick)
            case .decrement: return command(.moveTick(-1), state: state, tick: tick)
            case .named, .resetView: return output()
            }
        }
        guard isGate else { return output() }
        switch action {
        case .activate:
            begin(state: state, tick: tick)
            guard isOwn(state.play) else {
                selection = nil
                return output()
            }
            return select(reading: id, play: state.play)
        case .increment, .decrement:
            select(id)
            return command(.moveSlot(action == .increment ? 1 : -1), state: state, tick: tick)
        case .named(let name):
            if let shared = TimeLockLabyrinthInputMap.history.command(action: name) {
                return command(shared, state: state, tick: tick)
            }
            for slot in 0..<level.loop where TimeLockLabyrinthInputMap.toggleAction(slot) == name {
                select(id)
                return command(.toggleSlot(slot), state: state, tick: tick)
            }
            return output()
        case .resetView:
            return output()
        }
    }

    // MARK: - Actions and their feedback

    /// The feedback after `play` accepted `action`: after a toggle the slot, the gate's reading and, when the bodies
    /// run as they did with the patterns `before`, "the run is unchanged"; after undo, redo or restart the selected
    /// gate's reading, or "Undone", "Redone", "Restarted"; after a check its text. A contact found by a check becomes
    /// the wanted tick; nothing else changes.
    ///
    /// Range: `play` is the play after the action, `before` the patterns before it; none for a play of another level.
    /// Cost: at most two readouts. Deterministic.
    public mutating func accepted(_ action: TimeLockLabyrinthAction, before: LabyrinthPatterns,
                                  play: TimeLockLabyrinthPlay) -> [LabyrinthFeedback] {
        guard isOwn(play) else { return [] }
        switch action {
        case .toggle(let id, let slot, _):
            guard let gate = TimeLockLabyrinthRun.gate(level, id: id) else { return [] }
            let open: Bool = TimeLockLabyrinthInputMap.isOpen(gate, slot: slot, level: level, patterns: play.patterns)
            var feedback: [LabyrinthFeedback] = [.announce(TimeLockLabyrinthInputMap.slotText(slot, open: open))]
            feedback += reading(gate, play: play)
            let old: [LabyrinthTick] = TimeLockLabyrinthRun.readout(level, before).ticks
            let new: [LabyrinthTick] = TimeLockLabyrinthRun.readout(level, play.patterns).ticks
            if old == new { feedback.append(.announce(TimeLockLabyrinthInputMap.unchangedRunText)) }
            return feedback
        case .undo:
            return selectedReading(play, otherwise: TimeLockLabyrinthInputMap.undoneText)
        case .redo:
            return selectedReading(play, otherwise: TimeLockLabyrinthInputMap.redoneText)
        case .restart:
            return selectedReading(play, otherwise: TimeLockLabyrinthInputMap.restartedText)
        case .commit:
            if case .failedCommit(.caught(let contact, _)) = play.outcome { scrub.show(contact) }
            guard let text = TimeLockLabyrinthInputMap.commitText(play.outcome, level: level,
                                                                  patterns: play.patterns) else { return [] }
            return [.announce(text)]
        }
    }

    /// The cue of a refusal, also when it is `none`, then its text when the table has one
    /// (`TimeLockLabyrinthInputMap.refusalText(_:action:play:)`). Nothing changes and nothing is retried.
    ///
    /// Range: any refusal; `play` is the unchanged play. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: TimeLockLabyrinthAction,
                         play: TimeLockLabyrinthPlay) -> [LabyrinthFeedback] {
        var feedback: [LabyrinthFeedback] = [.cue(rejection.cue)]
        if let text = TimeLockLabyrinthInputMap.refusalText(rejection.reason, action: action, play: play) {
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
    public mutating func apply(_ result: TwistGestureOutput<LabyrinthControl>, state: TimeLockLabyrinthPlay?,
                               tick: Int) -> LabyrinthInteractionOutput {
        var feedback: [LabyrinthFeedback] = []
        let isSilent: Bool = scrub.isTouchEnded || session.suppressed
        for (index, event) in result.events.enumerated() where !isSilent {
            switch event {
            case .select(let control):
                guard !result.startsTwist(at: index) else { continue }
                feedback += tap(control, play: state)
            case .pending(let control, let steps):
                guard TimeLockLabyrinthPicking.scrubs(control) else { continue }
                session.pend(control, steps: steps)
                scrub.move(to: steps)
            case .commit(let control, let steps):
                guard session.takeCommit(), TimeLockLabyrinthPicking.scrubs(control) else { continue }
                scrub.move(to: steps)
                scrub.keep()
                feedback += tickReading(play: state)
            case .discardPending:
                session.discardPending()
                scrub.discard()
            case .clearSelection:
                selection = nil
            case .blocked, .explain:
                // No control has a limit below 1 and `ended` is never true, so the flow sends neither.
                continue
            }
        }
        if session.pointers.isEmpty { scrub.keep() }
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
    public func twistIdleOutput() -> LabyrinthInteractionOutput {
        output()
    }

    // MARK: - Touch helpers

    /// The id the scene container's own action carries: −1, the shared `SceneAccessibility.resetViewID`, which only
    /// the iOS module can see. Cost: O(1). Deterministic.
    static let containerID: Int = -1

    /// The pickables of `scene` drawn at `present`: the parts that never move from the shared cache when its key is the
    /// kept one, the others placed anew. Cost: O(g · L) on a hit besides the moving parts. Deterministic.
    private mutating func cutPickables(_ scene: LabyrinthDrawnScene, present: LabyrinthPresent) -> [Pickable] {
        let level: TimeLockLabyrinthLevel = self.level
        let lower: LabyrinthSceneSnapshot = scene.lower
        let resting: [Pickable] = pickCache.pickables(for: LabyrinthPickKey(lower), make: { () -> [Pickable] in
            TimeLockLabyrinthPicking.restingPickables(lower, level: level)
        })
        // The states of another level's scene mean nothing: it is one blocker.
        guard lower.levelFingerprint == levelFingerprint else { return resting }
        let states: LabyrinthStateUniforms = TimeLockLabyrinthPicking.drawnStates(scene, level: level, present: present)
        return TimeLockLabyrinthPicking.pickables(resting: resting, snapshot: lower, upper: scene.upper, level: level,
                                                  states: states)
    }

    /// The first step of every command (contract §Rules of the controller): the flow is inert until every pointer
    /// lifts, a scrub is back at its first tick, and with a pointer down the rest of the touch is dropped. Then play
    /// and tick are recorded. Cost: O(1). Deterministic.
    private mutating func begin(state: LabyrinthInputState, tick: Int) {
        session.endForCommand()
        scrub.endForCommand(isTouched: !session.pointers.isEmpty)
        lastState = state.play
        lastTick = tick
    }

    /// What a tap on `control` does: select and read, go to a tick and read it, or only read. Cost: one reading.
    /// Deterministic.
    private mutating func tap(_ control: LabyrinthControl, play: TimeLockLabyrinthPlay?) -> [LabyrinthFeedback] {
        switch control {
        case .slot(let gate, let slot):
            selection = LabyrinthSelection(gate: gate, slot: slot)
            return reading(gate, play: play) + slotReading(play: play)
        case .gate(let gate):
            select(gate)
            return reading(gate, play: play)
        case .echo(_, let tick):
            scrub.show(tick)
            return tickReading(play: play)
        case .rail:
            return tickReading(play: play)
        case .traveler:
            return bodyReading(0, play: play)
        case .sentinel(let sentinel):
            return bodyReading(1 + sentinel, play: play)
        }
    }

    // MARK: - Command helpers

    /// Selects `gate` and reads it: what Tab and activate do, as a tap on its hub. The output is made after the
    /// change; in one expression it would still carry the old selection. Cost: one reading. Deterministic.
    private mutating func select(reading gate: Int, play: TimeLockLabyrinthPlay) -> LabyrinthInteractionOutput {
        select(gate)
        return output(feedback: reading(gate, play: play))
    }

    /// Goes to `tick` of the level and reads it. Cost: two readouts. Deterministic.
    private mutating func go(to tick: Int, play: TimeLockLabyrinthPlay) -> LabyrinthInteractionOutput {
        scrub.show(tick)
        return output(feedback: tickReading(play: play))
    }

    /// Moves the chosen slot by `steps`, wrapping in 0 … L − 1, and reads it. Cost: O(1). Deterministic.
    private mutating func moveSlot(by steps: Int, play: TimeLockLabyrinthPlay) -> LabyrinthInteractionOutput {
        guard let current = selection else {
            return output(feedback: [.announce(TimeLockLabyrinthInputMap.selectGateFirst)])
        }
        let slot: Int = RingTurns.wrapped(current.slot + steps % level.loop, count: level.loop)
        selection = LabyrinthSelection(gate: current.gate, slot: slot)
        return output(feedback: slotReading(play: play))
    }

    /// Toggles `slot` of the selected gate, or its chosen slot for nil: one action, or the lock's cue and text while
    /// the play is open. Cost: O(1). Deterministic.
    private mutating func toggle(_ slot: Int?, play: TimeLockLabyrinthPlay, tick: Int) -> LabyrinthInteractionOutput {
        guard let current = selection else {
            return output(feedback: [.announce(TimeLockLabyrinthInputMap.selectGateFirst)])
        }
        let chosen: Int = slot ?? current.slot
        let gate: Int = current.gate
        guard chosen >= 0, chosen < level.loop,
              let id = TimeLockLabyrinthRun.gateID(level, gate: gate) else { return output() }
        selection = LabyrinthSelection(gate: gate, slot: chosen)
        if level.locked.contains(gate), !play.outcome.hasEnded {
            return output(feedback: [.cue(.lockGate), .announce(TimeLockLabyrinthInputMap.lockedText(gate))])
        }
        return output(actions: [.toggle(gate: id, slot: chosen, tick: tick)])
    }

    // MARK: - Selection and readings

    /// Selects `gate`: it keeps its chosen slot when it was selected already, else slot 0. Cost: O(1). Deterministic.
    private mutating func select(_ gate: Int) {
        guard selection?.gate != gate else { return }
        selection = LabyrinthSelection(gate: gate, slot: 0)
    }

    /// The reading of `gate`, empty outside the level. Cost: O(g · L). Deterministic.
    private func reading(_ gate: Int, play: TimeLockLabyrinthPlay?) -> [LabyrinthFeedback] {
        let patterns: LabyrinthPatterns = TimeLockLabyrinthInputMap.shownPatterns(play, level: level)
        guard let text = TimeLockLabyrinthInputMap.reading(gate, level: level, patterns: patterns) else { return [] }
        return [.announce(text)]
    }

    /// The reading of the selected gate, or `text` with nothing selected. Cost: O(g · L). Deterministic.
    private func selectedReading(_ play: TimeLockLabyrinthPlay, otherwise text: String) -> [LabyrinthFeedback] {
        guard let selection else { return [.announce(text)] }
        return reading(selection.gate, play: play)
    }

    /// The chosen slot as open or closed, empty with nothing selected. Cost: O(1). Deterministic.
    private func slotReading(play: TimeLockLabyrinthPlay?) -> [LabyrinthFeedback] {
        guard let selection else { return [] }
        let patterns: LabyrinthPatterns = TimeLockLabyrinthInputMap.shownPatterns(play, level: level)
        let open: Bool = TimeLockLabyrinthInputMap.isOpen(selection.gate, slot: selection.slot, level: level,
                                                          patterns: patterns)
        return [.announce(TimeLockLabyrinthInputMap.slotText(selection.slot, open: open))]
    }

    /// The reading of the wanted tick. Cost: two readouts. Deterministic.
    private func tickReading(play: TimeLockLabyrinthPlay?) -> [LabyrinthFeedback] {
        let patterns: LabyrinthPatterns = TimeLockLabyrinthInputMap.shownPatterns(play, level: level)
        return [.announce(TimeLockLabyrinthInputMap.timeValue(wantedTick, level: level, patterns: patterns))]
    }

    /// The reading of body `body` at the wanted tick. Cost: two readouts. Deterministic.
    private func bodyReading(_ body: Int, play: TimeLockLabyrinthPlay?) -> [LabyrinthFeedback] {
        let patterns: LabyrinthPatterns = TimeLockLabyrinthInputMap.shownPatterns(play, level: level)
        return [.announce(TimeLockLabyrinthInputMap.bodyValue(body, tick: wantedTick, level: level,
                                                              patterns: patterns))]
    }

    // MARK: - Level check and output

    /// Whether `play` is a play of this level. Cost: O(level). Deterministic.
    private func isOwn(_ play: TimeLockLabyrinthPlay) -> Bool {
        play.level == level
    }

    /// The output of the state now; every change comes before it. Cost: O(feedback). Deterministic.
    private func output(actions: [TimeLockLabyrinthAction] = [], cameraChanged: Bool = false,
                        feedback: [LabyrinthFeedback] = []) -> LabyrinthInteractionOutput {
        LabyrinthInteractionOutput(actions: actions, selection: selection, pending: pending, wantedTick: wantedTick,
                                   cameraChanged: cameraChanged, feedback: feedback)
    }
}

extension TimeLockLabyrinthInteraction: TwistTouchHandling {}
