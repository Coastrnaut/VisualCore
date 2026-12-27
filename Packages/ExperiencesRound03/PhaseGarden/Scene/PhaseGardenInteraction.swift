// PhaseGardenInteraction — feature R03-G21-06 T-R03G2106-009, 012, 016, 025, 028, 033 (agent B) (FR-R03G2106-001 … 003,
// 005, 007, 009 … 012; SC-R03G2106-001, 002, 004, 005; spec §Edge Cases, §Replay, invalid actions, UI and limits;
// research D4, D9, D11; data-model.md §State changes of the controller; contract
// specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md §Rules of the controller). The pure
// controller of Phase Garden: pointer events, key commands, row presses and accessibility actions in; at most one
// action, a selection, a wanted tick, camera changes and feedback out.
//
// The touch phases, the arbiter, the bounded orbit at π/600 rad per point and the step rounding live in the shared
// `TwistControlGesture`; the shared `TwistControlSession` keeps the pointers, `TwistTouchHandling` wraps `handle`,
// `time(now:)` and `cancel()`, `SphereFramer` frames the orbit, and the shared `TickScrubSession` keeps the wanted
// tick, the scrub and the flag of an ended touch. This file gives the flow one target per touch, picked once at the
// touch-down on what is drawn (`PhaseGardenPicking`; the pickables are kept per drawn state in the shared
// `ScenePickCache`), and gives its events their meaning:
//   - slot parts and the pointer: a tap selects the slot, its candidate being the wind it has; a drag orbits;
//   - flower: a tap selects and reads it; a drag orbits;
//   - bead: a tap selects its flower and goes to its tick; trail field and ring: a tap goes to the nearest tick,
//     computed at the touch-down. A drag from any of them scrubs: screen +x is later, one tick per step travel;
//   - empty space: a tap clears the selection, a double tap resets the view, a drag orbits.
// No touch makes an action. A scrub works after the end of the play too, so the flow never hears that the play ended
// (research D11). It ends with the touch, also at 0 steps; a second finger or a system cancel puts its first tick back.
//
// Every command (a key, a row press, an accessibility action of a known element) first ends the touch in progress: the
// shared `endForCommand()` makes a press or a scrub inert, the scrub's first tick comes back, and `isTouchEnded` drops
// what the rest of the touch would still send, because the shared step leaves a press on empty space alone and its late
// tap would clear the selection the command just made. An orbit or a pinch goes on; it moves only the camera. Every
// output is made last, after the change it reports.
//
// The controller applies no action and refuses none: the caller applies it, and reports back through
// `accepted(_:play:)` and `rejected(_:action:play:)`. Its level never changes: input of another level clears the
// selection, puts a scrub back and only blocks. The picture is paced by the caller (`TickPacer` over
// `BloomPictureContent`). Ticks come only from the caller and times only from event timestamps and `time(now:)`: no
// clock, no random source, no UIKit, so transcripts replay bit-identically. Nothing here is saved.
import PhaseGardenCore
import VisualCoreMath
import VisualCoreScenes

/// What is selected: a slot with its candidate wind (0 calm, k + 1 flower k), or a flower.
///
/// Range: a slot of the level, locked ones too, with a candidate 0 … n; a flower of the level. Cost: O(1).
/// Deterministic. Never persisted.
public enum BloomSelection: Sendable, Equatable {
    /// A slot with its candidate wind; a flower.
    case slot(Int, candidate: Int), flower(Int)

    /// The part the picture highlights: the selection without the candidate. Range: any selection. Cost: O(1).
    /// Deterministic.
    public var part: BloomHighlightPart {
        switch self {
        case .slot(let slot, _): return .slot(slot)
        case .flower(let flower): return .flower(flower)
        }
    }
}

/// The part of the picture that is highlighted.
///
/// Range: a slot or a flower of the level. Cost: O(1). Deterministic.
public enum BloomHighlightPart: Sendable, Hashable {
    /// A slot by its sector, badge and mark; a flower by its stem, tag, corolla, petals and beads.
    case slot(Int), flower(Int)
}

/// One piece of feedback: a cue of the rules or a text.
///
/// Range: any cue; a text of the fixed table of `PhaseGardenInputMap`. Cost: O(1). Deterministic.
public enum BloomFeedback: Sendable, Equatable {
    /// The cue of a refusal, which the later screen draws; a text for VoiceOver and the status line.
    case cue(ActionRejected.Cue), announce(String)
}

/// What the input view hands over with every input: the play, and the present and upper snapshot the picture shows.
///
/// Range: a play and a present of the drawn level. Cost: O(1). Deterministic.
public struct BloomInputState: Sendable, Equatable {
    /// The play as it is now; it may be newer than the picture. Range: any play. Cost: O(1). Deterministic.
    public let play: PhaseGardenPlay
    /// The present the picture shows. Range: any present. Cost: O(1). Deterministic.
    public let present: BloomPresent
    /// The later scene of a running step; nil at rest. Range: any snapshot. Cost: O(1). Deterministic.
    public let upper: BloomSceneSnapshot?

    /// A state with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(play: PhaseGardenPlay, present: BloomPresent, upper: BloomSceneSnapshot? = nil) {
        self.play = play
        self.present = present
        self.upper = upper
    }
}

/// What one input produced; at most one action. Selection, scrub and tick are those after the input.
///
/// Range: `actions` holds 0 or 1 action. Cost: O(feedback). Deterministic.
public struct BloomInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply: 0 or 1. Cost: O(1). Deterministic.
    public var actions: [PhaseGardenAction]
    /// The selection after the input, or nil. Cost: O(1). Deterministic.
    public var selection: BloomSelection?
    /// The scrub in progress, or nil. Cost: O(1). Deterministic.
    public var pending: TickScrub?
    /// The tick the picture shall show. Range: 0 … H. Cost: O(1). Deterministic.
    public var wantedTick: Int
    /// Whether this input moved or reset the camera. Cost: O(1). Deterministic.
    public var cameraChanged: Bool
    /// Cues and texts in order. Cost: O(1). Deterministic.
    public var feedback: [BloomFeedback]

    /// An output with the given fields. Range: any values. Cost: O(1). Deterministic.
    public init(actions: [PhaseGardenAction] = [], selection: BloomSelection? = nil, pending: TickScrub? = nil,
                wantedTick: Int = 0, cameraChanged: Bool = false, feedback: [BloomFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.wantedTick = wantedTick
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

extension BloomInteractionOutput: TwistTouchOutput {}

/// Everything of the picture but its tick; the content of the pacer's states. The candidate wind is not in it: moving
/// it changes no pixel and must cost no cut.
///
/// Range: a loop of the named level. Cost: O(loop) to compare. Deterministic.
public struct BloomPictureContent: Sendable, Equatable {
    /// The level's id, so that a new level counts as a change. Cost: O(1). Deterministic.
    public let levelID: String
    /// The loop drawn. Cost: O(1). Deterministic.
    public let gusts: GustLoop
    /// The highlighted part, or nil. Cost: O(1). Deterministic.
    public let part: BloomHighlightPart?
    /// The highlight's gain. Range: 0 … 1. Cost: O(1). Deterministic.
    public let gain: Double

    /// A content with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(levelID: String, gusts: GustLoop, part: BloomHighlightPart?, gain: Double) {
        self.levelID = levelID
        self.gusts = gusts
        self.part = part
        self.gain = gain
    }
}

/// What the pickables of a drawn picture depend on, for the shared `ScenePickCache`.
///
/// Range: any snapshot and state. Cost: O(loop) to compare. Deterministic.
struct BloomPickKey: Sendable, Equatable {
    /// The snapshot's level, so that another level is never mistaken for this one.
    let fingerprint: String
    /// The loop the snapshot shows.
    let gusts: GustLoop
    /// The snapshot's tick.
    let tick: Int
    /// The requested quality tier.
    let tier: Int
    /// The detail row used.
    let detailTier: Int
    /// The present drawn.
    let present: BloomPresent
    /// Whether a step to the next tick is drawn; its end is then the same loop, tier and row one tick later.
    let isStep: Bool

    /// The key of `snapshot` drawn in `state`. Cost: O(loop).
    init(_ snapshot: BloomSceneSnapshot, state: BloomInputState) {
        self.fingerprint = snapshot.fingerprint
        self.gusts = snapshot.gusts
        self.tick = snapshot.tick
        self.tier = snapshot.tier
        self.detailTier = snapshot.detailTier
        self.present = state.present
        self.isStep = PhaseGardenPicking.stepEnd(snapshot, state: state) != nil
    }
}

/// The pure touch, key and accessibility controller of one level (see the file header).
///
/// Range: one level, its snapshots and plays, 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick over at most 516 pickables, cut once per drawn state; a reading one readout; every other event O(1)
/// besides the shared flow. Deterministic: equal input sequences give equal outputs on every platform.
public struct PhaseGardenInteraction: Sendable {
    /// The level played; it never changes. Range: a checked level. Cost: O(1) to read. Deterministic.
    public let level: PhaseGardenLevel
    /// The checked settings. Range: see ``BloomInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: BloomInputSettings
    /// The selection, or nil. Range: a slot or flower of the level. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: BloomSelection?
    /// The tick the picture shall show. Range: 0 … H, always. Cost: O(1) to read. Deterministic.
    public var wantedTick: Int { scrubs.wantedTick }
    /// The scrub in progress, or nil. Range: nil unless a pointer is down. Cost: O(1) to read. Deterministic.
    public var pending: TickScrub? { scrubs.pending }
    /// The shared session: flow, orbit and pointers. Public for the shared `TwistTouchHandling`; other callers only
    /// read it. Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<BloomControl>
    /// The last play seen, for taps that `time(now:)` recognizes; nil before any input. Public for the shared
    /// `TwistTouchHandling`. Range: nil or any play. Cost: O(1) to read. Deterministic.
    public var lastState: PhaseGardenPlay?
    /// The last action tick seen; 0 before any input. Public for the shared `TwistTouchHandling`. Range: any tick.
    /// Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0
    /// The level's fingerprint, kept so that a snapshot check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// The pickables of the last touch-down (`cuts` counts the cuts made).
    var pickCache: ScenePickCache<BloomPickKey> = ScenePickCache<BloomPickKey>()
    /// The tick nearest the point where the last touch met the field or the ring; nil for a touch that met something
    /// else.
    private var fieldTick: Int?
    /// The wanted tick, the scrub in progress and whether a command ended the touch (the shared `TickScrubSession`).
    private var scrubs: TickScrubSession

    /// A controller at the authored view of `snapshot` for the view's `aspect`: nothing selected, the wanted tick at
    /// `PhaseGardenSceneCompiler.focusTick` of the play's loop.
    ///
    /// Range: a snapshot and a play of `level` (another play counts as the level's start); an aspect that is not finite
    /// or not positive frames as 1. Cost: one run and one level fingerprint. Deterministic.
    public init(level: PhaseGardenLevel, snapshot: BloomSceneSnapshot, play: PhaseGardenPlay,
                settings: BloomInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.settings = settings
        self.levelFingerprint = level.fingerprint
        let gusts: GustLoop = PhaseGardenInputMap.shownGusts(play, level: level)
        let focus: Int = PhaseGardenSceneCompiler.focusTick(level, gusts: gusts)
        self.scrubs = TickScrubSession(tick: focus, last: level.horizon)
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<BloomControl>(orbit: framer.initialOrbit,
                                                         stepTravel: settings.twist.stepTravel)
    }

    /// The bounded orbit. Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The one camera of picking and drawing. Range: a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera { framer.camera(orbit: session.orbit) }

    // MARK: - Touches

    /// One pointer event in points, with the snapshot drawn, the state it is drawn in and the caller's tick. At most
    /// one pick, and never an action.
    ///
    /// The first `began` of a touch frames the orbit for `viewport` and picks once; the later events keep that pick
    /// whatever they carry. A snapshot or play of another level clears the selection, puts a scrub back to its first
    /// tick, silences the touch and only blocks.
    ///
    /// Range: an event with a location, time or viewport that is not finite changes nothing. Cost: see the type.
    /// Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: BloomSceneSnapshot,
                                state: BloomInputState, tick: Int) -> BloomInteractionOutput {
        guard event.location.isFinite, event.timestamp.isFinite, viewport.isFinite else { return output() }
        let usable: Bool = snapshot.fingerprint == levelFingerprint && isOwn(state.play)
        if !usable { scrubs.discard() }
        let begins: Bool = event.phase == .began && session.pointers.isEmpty
        var pickables: [Pickable] = []
        if begins {
            scrubs.touchBegan()
            fieldTick = nil
            if usable { pickables = cutPickables(snapshot, state: state) }
        }
        let level: PhaseGardenLevel = self.level
        let radius: Double = settings.twist.touchRadius
        let cut: [Pickable] = pickables
        var met: Int?
        // `ended` is always false: the flow would explain instead of scrub after the end of the play (research D11).
        let out: BloomInteractionOutput = handleTwistTouch(
            event, viewport: viewport, state: state.play, tick: tick, usable: usable, ended: false,
            target: { (view: OrbitCamera) -> TwistTarget<BloomControl> in
                guard usable else { return .blocker }
                let pick: BloomPick = PhaseGardenPicking.pick(at: event.location, viewport: viewport, camera: view,
                                                              pickables: cut, level: level, state: state,
                                                              touchRadius: radius)
                if case .control(.time, let point) = pick { met = Self.nearestTick(point, level: level) }
                return PhaseGardenPicking.target(pick, level: level)
            })
        if begins { fieldTick = met }
        return out
    }

    /// Runs the tap timeouts up to `now`, seconds on the clock of the event timestamps.
    ///
    /// Range: a non-finite time changes nothing. Cost: O(1) besides a reading. Deterministic.
    public mutating func time(now: Double) -> BloomInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel: a scrub returns to its first tick, every pointer is forgotten, a camera gesture stops where it
    /// is and the selection stays.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> BloomInteractionOutput {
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

    /// Applies one command of a key or a row: at most one action. The touch in progress ends first and a scrub returns
    /// to its first tick; the command runs from there.
    ///
    /// A selecting command reads what a tap on that object reads, a tick command the new tick, `moveWind` the new
    /// candidate. `setWind` and `setChosen` send one `setGust` for the selected slot, also on a locked slot, for the
    /// wind it has and after the end: the rules refuse. Without a selected slot a wind command says "Select a slot
    /// first"; a wind the level does not have says "That move is not possible". Undo, redo, restart and check send
    /// their action. With a play of another level only the selection clears and the view resets.
    ///
    /// Range: any command; a slot the loop does not have changes nothing more; `tick` ≥ 0 is expected. Cost: at most
    /// one reading. Deterministic.
    public mutating func command(_ command: BloomKeyCommand, state: BloomInputState,
                                 tick: Int) -> BloomInteractionOutput {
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
        // The texts come first: an output made in the same expression would still carry the old selection and tick.
        var texts: [BloomFeedback] = []
        switch command {
        case .selectSlot(let slot):
            texts = select(slot: slot, play: state.play)
        case .nextSlot, .previousSlot:
            var current: Int?
            if case .slot(let slot, _)? = selection { current = slot }
            if let next = SceneSelectionCycle.next(count: level.loop, current: current,
                                                   forward: command == .nextSlot) {
                texts = select(slot: next, play: state.play)
            }
        case .nextFlower, .previousFlower:
            var current: Int?
            if case .flower(let flower)? = selection { current = flower }
            if let next = SceneSelectionCycle.next(count: level.flowerCount, current: current,
                                                   forward: command == .nextFlower) {
                texts = select(flower: next, play: state.play)
            }
        case .moveWind(let steps):
            texts = moveCandidate(by: steps)
        case .setChosen:
            return setWind(nil, tick: tick)
        case .setWind(let wind):
            return setWind(wind, tick: tick)
        case .moveTick(let steps):
            texts = go(to: TickScrub.moved(wantedTick, by: steps, last: level.horizon), play: state.play)
        case .firstTick:
            texts = go(to: 0, play: state.play)
        case .lastTick:
            texts = go(to: level.horizon, play: state.play)
        case .clearSelection:
            selection = nil
        case .undo:
            return output(actions: [.undo(tick: tick)])
        case .redo:
            return output(actions: [.redo(tick: tick)])
        case .restart:
            return output(actions: [.restart(tick: tick)])
        case .check:
            return output(actions: [.commit(tick: tick)])
        case .resetView:
            break
        }
        return output(feedback: texts)
    }

    /// Performs an accessibility action on element `id`. The id is looked up first: one that names no element changes
    /// nothing, not even a running touch. For a known one the touch in progress ends first.
    ///
    /// Flower k: activate selects and reads it as a tap does. Wind loop: activate reads its value, increment and
    /// decrement select the next and previous slot, or slot 0 when none is selected; "Calm" and "Blow on flower k" set
    /// the wind and the history names send their command. Time: activate reads the shown tick again, increment and
    /// decrement move it by one. "Reset view" is the container's (id −1) and is taken on every element too. Any other
    /// action changes nothing more.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: BloomInputState,
                                       tick: Int) -> BloomInteractionOutput {
        let isLoop: Bool = id == PhaseGardenInputMap.loopElementID
        let isTime: Bool = id == PhaseGardenInputMap.timeElementID
        let isElement: Bool = isLoop || isTime || PhaseGardenPicking.isFlower(id, level: level)
        guard isElement || (id == Self.containerID && action == .resetView) else { return output() }
        if let command = keyCommand(for: action, isLoop: isLoop, isTime: isTime) {
            return self.command(command, state: state, tick: tick)
        }
        endTouch()
        lastState = state.play
        lastTick = tick
        guard isOwn(state.play) else {
            selection = nil
            return output()
        }
        guard action == .activate else { return output() }
        // The texts come first: an output made in the same expression would still carry the old selection.
        let texts: [BloomFeedback]
        if isTime {
            texts = tickReading(play: state.play)
        } else if isLoop {
            let gusts: GustLoop = PhaseGardenInputMap.shownGusts(state.play, level: level)
            texts = [.announce(PhaseGardenInputMap.loopValue(selection, level: level, gusts: gusts,
                                                             wantedTick: wantedTick))]
        } else {
            texts = select(flower: id, play: state.play)
        }
        return output(feedback: texts)
    }

    // MARK: - Actions and their feedback

    /// The feedback after `play` accepted `action`: after an edit "Slot s blows on flower k" or "Slot s is calm", after
    /// undo, redo and restart "Undone", "Redone" and "Restarted", each followed by the verdict the picture shows; after
    /// a check its texts. A wilt found by a check becomes the wanted tick; after the other actions the candidate of a
    /// selected slot becomes the wind the slot has now. The shown tick stays otherwise.
    ///
    /// Range: `play` is the play after the action; none for a play of another level. Cost: one run. Deterministic.
    public mutating func accepted(_ action: PhaseGardenAction, play: PhaseGardenPlay) -> [BloomFeedback] {
        guard isOwn(play) else { return [] }
        let first: String
        switch action {
        case .setGust(let id, _, _):
            guard let slot = PhaseGardenRun.slot(level, id: id) else { return [] }
            first = PhaseGardenInputMap.editText(slot, level: level, gusts: play.gusts)
        case .undo:
            first = PhaseGardenInputMap.undoneText
        case .redo:
            first = PhaseGardenInputMap.redoneText
        case .restart:
            first = PhaseGardenInputMap.restartedText
        case .commit:
            if case .failedCommit(.wilted(let wilt, _)) = play.outcome { scrubs.show(wilt) }
            return PhaseGardenInputMap.checkTexts(play.outcome, level: level).map { (text: String) -> BloomFeedback in
                .announce(text)
            }
        }
        if case .slot(let slot, _)? = selection { choose(slot: slot, gusts: play.gusts) }
        let verdict: BloomJudgement = PhaseGardenRun.physicalJudge(level, play.gusts)
        return [.announce(first), .announce(PhaseGardenInputMap.verdictText(verdict, level: level))]
    }

    /// The cue of a refusal, also when it is `none`, then its text when the table has one
    /// (`PhaseGardenInputMap.refusalText(_:action:play:)`). Nothing changes and nothing is retried.
    ///
    /// Range: any refusal; `play` is the unchanged play. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: PhaseGardenAction,
                         play: PhaseGardenPlay) -> [BloomFeedback] {
        var feedback: [BloomFeedback] = [.cue(rejection.cue)]
        if let text = PhaseGardenInputMap.refusalText(rejection.reason, action: action, play: play) {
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
    public mutating func apply(_ result: TwistGestureOutput<BloomControl>, state: PhaseGardenPlay?,
                               tick: Int) -> BloomInteractionOutput {
        var feedback: [BloomFeedback] = []
        let isSilent: Bool = scrubs.isTouchEnded || session.suppressed
        for (index, event) in result.events.enumerated() where !isSilent {
            switch event {
            case .select(let control):
                guard !result.startsTwist(at: index) else { continue }
                feedback += tap(control, play: state)
            case .pending(let control, let steps):
                guard PhaseGardenPicking.scrubs(control) else { continue }
                session.pend(control, steps: steps)
                scrubs.move(to: steps)
            case .commit(let control, let steps):
                guard session.takeCommit(), PhaseGardenPicking.scrubs(control) else { continue }
                scrubs.move(to: steps)
                scrubs.keep()
                feedback += tickReading(play: state)
            case .discardPending:
                session.discardPending()
                scrubs.discard()
            case .clearSelection:
                selection = nil
            case .blocked, .explain:
                // No control has a limit below 1 and `ended` is never true, so the flow sends neither.
                continue
            }
        }
        if session.pointers.isEmpty { scrubs.keep() }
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
    public func twistIdleOutput() -> BloomInteractionOutput {
        output()
    }

    // MARK: - Touch helpers

    /// The id the scene container's own action carries: −1, the shared `SceneAccessibility.resetViewID`, which only
    /// the iOS module can see. Cost: O(1). Deterministic.
    static let containerID: Int = -1

    /// The tick nearest `point`, clamped to 0 … H. Cost: O(1). Deterministic.
    static func nearestTick(_ point: Vec3, level: PhaseGardenLevel) -> Int {
        TickScrub.moved(BloomPartCodes.beadTick(x: point.x, z: point.z), by: 0, last: level.horizon)
    }

    /// The pickables of `snapshot` drawn in `state`, from the shared cache when its key is the kept one. Cost: O(loop)
    /// on a hit, else `PhaseGardenPicking.pickables(_:level:state:)`. Deterministic.
    private mutating func cutPickables(_ snapshot: BloomSceneSnapshot, state: BloomInputState) -> [Pickable] {
        let level: PhaseGardenLevel = self.level
        return pickCache.pickables(for: BloomPickKey(snapshot, state: state), make: { () -> [Pickable] in
            PhaseGardenPicking.pickables(snapshot, level: level, state: state)
        })
    }

    /// The first step of every command (contract §Rules of the controller): the flow is inert until every pointer
    /// lifts, a scrub is back at its first tick, and with a pointer down the rest of the touch is dropped. Cost: O(1).
    /// Deterministic.
    private mutating func endTouch() {
        session.endForCommand()
        scrubs.endForCommand(isTouched: !session.pointers.isEmpty)
    }

    /// What a tap on `control` does: select and read, or go to a tick and read it. Cost: one reading. Deterministic.
    private mutating func tap(_ control: BloomControl, play: PhaseGardenPlay?) -> [BloomFeedback] {
        guard PhaseGardenPicking.contains(control, level: level) else { return [] }
        switch control {
        case .slot(let slot):
            return select(slot: slot, play: play)
        case .flower(let flower):
            return select(flower: flower, play: play)
        case .bead(let flower, let tick):
            scrubs.show(tick)
            return select(flower: flower, play: play)
        case .time:
            guard let fieldTick else { return [] }
            return go(to: fieldTick, play: play)
        }
    }

    // MARK: - Command helpers

    /// The command an accessibility action stands for; nil for activate and for an action the element does not have.
    /// Without a selected slot both adjustments of the wind loop select slot 0. Cost: O(flowers). Deterministic.
    private func keyCommand(for action: ControlAction, isLoop: Bool, isTime: Bool) -> BloomKeyCommand? {
        switch action {
        case .resetView:
            return .resetView
        case .activate:
            return nil
        case .increment, .decrement:
            let isUp: Bool = action == .increment
            if isTime { return .moveTick(isUp ? 1 : -1) }
            guard isLoop else { return nil }
            guard case .slot? = selection else { return .selectSlot(0) }
            return isUp ? .nextSlot : .previousSlot
        case .named(let name):
            guard isLoop else { return nil }
            if let shared = PhaseGardenInputMap.history.command(action: name) { return shared }
            for wind in 0...level.flowerCount where PhaseGardenInputMap.windAction(wind) == name {
                return .setWind(wind)
            }
            return nil
        }
    }

    /// Goes to `tick` of the level and reads it. Cost: one readout. Deterministic.
    private mutating func go(to tick: Int, play: PhaseGardenPlay?) -> [BloomFeedback] {
        scrubs.show(tick)
        return tickReading(play: play)
    }

    /// Moves the candidate wind by `steps`, wrapping in 0 … n, and names it. Cost: O(1). Deterministic.
    private mutating func moveCandidate(by steps: Int) -> [BloomFeedback] {
        guard case .slot(let slot, let candidate)? = selection else {
            return [.announce(PhaseGardenInputMap.selectSlotFirst)]
        }
        let count: Int = level.flowerCount + 1
        let next: Int = (candidate + steps % count + count) % count
        selection = .slot(slot, candidate: next)
        return [.announce(PhaseGardenInputMap.windAction(next))]
    }

    /// Sends wind `wind`, or the candidate for nil, for the selected slot: one action whatever the slot has. Cost:
    /// O(1). Deterministic.
    private func setWind(_ wind: Int?, tick: Int) -> BloomInteractionOutput {
        guard case .slot(let slot, let candidate)? = selection else {
            return output(feedback: [.announce(PhaseGardenInputMap.selectSlotFirst)])
        }
        guard let id = PhaseGardenRun.slotID(level, slot: slot),
              let flower = PhaseGardenRun.flowerID(level, value: wind ?? candidate) else {
            return output(feedback: [.announce(SceneAnnouncements.notPossible)])
        }
        return output(actions: [.setGust(slot: id, flower: flower, tick: tick)])
    }

    // MARK: - Selection and readings

    /// Selects `slot` with the wind it has in `gusts` as its candidate. Cost: O(1). Deterministic.
    private mutating func choose(slot: Int, gusts: GustLoop) {
        selection = .slot(slot, candidate: PhaseGardenInputMap.wind(of: slot, level: level, gusts: gusts))
    }

    /// Selects `slot` and reads it: what a tap on a part of it, its button and Tab do. A slot the level does not have
    /// changes nothing. Cost: O(loop). Deterministic.
    private mutating func select(slot: Int, play: PhaseGardenPlay?) -> [BloomFeedback] {
        let gusts: GustLoop = PhaseGardenInputMap.shownGusts(play, level: level)
        guard let text = PhaseGardenInputMap.slotReading(slot, level: level, gusts: gusts,
                                                         wantedTick: wantedTick) else { return [] }
        choose(slot: slot, gusts: gusts)
        return [.announce(text)]
    }

    /// Selects `flower` and reads it at the wanted tick: what a tap on it, F and activate do. A flower the level does
    /// not have changes nothing. Cost: one readout. Deterministic.
    private mutating func select(flower: Int, play: PhaseGardenPlay?) -> [BloomFeedback] {
        let gusts: GustLoop = PhaseGardenInputMap.shownGusts(play, level: level)
        guard let text = PhaseGardenInputMap.flowerReading(flower, level: level, gusts: gusts,
                                                           wantedTick: wantedTick) else { return [] }
        selection = .flower(flower)
        return [.announce(text)]
    }

    /// The reading of the wanted tick. Cost: one readout. Deterministic.
    private func tickReading(play: PhaseGardenPlay?) -> [BloomFeedback] {
        let gusts: GustLoop = PhaseGardenInputMap.shownGusts(play, level: level)
        return [.announce(PhaseGardenInputMap.timeValue(wantedTick, level: level, gusts: gusts))]
    }

    // MARK: - Level check and output

    /// Whether `play` is a play of this level. Cost: O(level). Deterministic.
    private func isOwn(_ play: PhaseGardenPlay) -> Bool {
        play.level == level
    }

    /// The output of the state now. Cost: O(feedback). Deterministic.
    private func output(actions: [PhaseGardenAction] = [], cameraChanged: Bool = false,
                        feedback: [BloomFeedback] = []) -> BloomInteractionOutput {
        BloomInteractionOutput(actions: actions, selection: selection, pending: pending, wantedTick: wantedTick,
                               cameraChanged: cameraChanged, feedback: feedback)
    }
}

extension PhaseGardenInteraction: TwistTouchHandling {}
