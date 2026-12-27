// PhotonOrchardInteraction — feature R03-G17-06 T-R03G1706-025, 028, 033, 047 (agent B) (FR-R03G1706-001 … 006,
// 009 … 011; SC-R03G1706-001, 003, 005, 006; spec §Edge Cases, §Replay, invalid actions, UI and limits; research D1,
// D2; plan §Fail-closed paths; data-model.md §Interaction state, §State transitions, §Output; contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §Value types, §Controller). The pure gesture
// controller of Photon Orchard: pointer events in, normalized actions, selection, a pending turn, a preview setting,
// camera changes and feedback out.
//
// The touch phases, the arbiter (pinch, double tap, tap, drag), the bounded orbit at π/600 rad per point, the
// ring-or-screen-x travel and the step rounding live in the shared `TwistControlGesture<OrchardControl>`. The shared
// `TwistControlSession` keeps the pointers, the flags and the pending turn, the shared `TwistTouchHandling` wraps
// `handle`, `time(now:)` and `cancel()`, and the shared `SphereFramer` frames the orbit. This file gives the flow one
// target per touch, picked once at the first touch-down on the snapshot that is drawn and the camera it is drawn with
// (`PhotonOrchardPicking`; the cut pickables are kept per snapshot in the shared `ScenePickCache`):
//   - turnable prism k: a tap selects and reads it; a sweep selects it without reading and previews −1, 0 or +1 turn
//     (``PhotonOrchardInteraction/previewSetting(_:)``); the release sends one `.turn(prism: "p<k>", …)` for ±1 and
//     nothing for 0. The ring is asked once, at the touch-down; within 8 points of its centre the whole gesture uses
//     screen +x travel;
//   - pinned prism k: a tap selects and reads it; a drag gives `lockPrism` and "Prism k is pinned" once, then orbits,
//     also on an ended level (the flow looks at the limit before it looks at the end of the level);
//   - fruit or lantern: a tap selects and reads it, a drag orbits;
//   - leaf: a tap reads it and keeps the selection, a drag orbits;
//   - a part that only blocks: a tap does nothing, a drag orbits;
//   - empty space and the ground: a tap clears the selection and the pending turn, a double tap resets the view, a
//     drag orbits.
// On an ended level a sweep of a turnable prism announces the ended-level text once and nothing is pending. A
// snapshot or a play of another level clears the selection and the pending turn, and its parts only block. Actions,
// readings and texts use the play, which may be newer than the drawn snapshot. The controller applies no action: the
// caller does, and reports back through `accepted(_:play:)` and `rejected(_:action:play:)`. It never retries and never
// waits: spacing the drawn changes is the caller's pacer, fed with ``PhotonOrchardInteraction/drawnState(_:)``.
// Ticks come only from the caller and times only from event timestamps and `time(now:)`: no clock, no random source,
// no UIKit, so transcripts replay bit-identically. Nothing is persisted. The key, button and accessibility paths
// (`command`, `accessibility`) are in PhotonOrchardInputMap.swift.
import PhotonOrchardCore
import VisualCoreMath
import VisualCoreScenes

/// The selected object.
///
/// Range: as ``OrchardControl`` without leaves. Cost: O(1). Deterministic. Never persisted.
public enum OrchardSelection: Sendable, Hashable {
    /// Prism `k`.
    case prism(Int)
    /// Fruit `i`.
    case fruit(Int)
    /// Lantern `e`.
    case lantern(Int)
}

/// The turn a sweep would send on release.
///
/// Range: a turnable prism and a count of −1 or +1. Cost: O(1). Deterministic.
public struct OrchardPendingTurn: Sendable, Equatable {
    /// The prism's index.
    public let prism: Int
    /// −1 or +1.
    public let count: Int

    /// A pending turn with these values, unchecked (the controller only makes valid ones). Range: any values. Cost:
    /// O(1). Deterministic.
    public init(prism: Int, count: Int) {
        self.prism = prism
        self.count = count
    }
}

/// One answer to the player: a cue of the rules or a text to announce.
///
/// Range: any cue; a text of the fixed table of `PhotonOrchardInputMap`. Cost: O(1). Deterministic.
public enum OrchardFeedback: Sendable, Equatable {
    /// A visual cue of `ActionRejected`.
    case cue(ActionRejected.Cue)
    /// A text for the announcement channel.
    case announce(String)
}

/// What one input produced.
///
/// Range: at most one action. Cost: O(1). Deterministic.
public struct OrchardInteractionOutput: Sendable, Equatable {
    /// The actions to apply, at most one.
    public var actions: [PhotonOrchardAction]
    /// The selection after the input.
    public var selection: OrchardSelection?
    /// The pending turn after the input.
    public var pending: OrchardPendingTurn?
    /// Whether the orbit moved.
    public var cameraChanged: Bool
    /// The cues and texts, in order.
    public var feedback: [OrchardFeedback]

    /// An output with these values. Range: any values. Cost: O(1). Deterministic.
    public init(actions: [PhotonOrchardAction] = [], selection: OrchardSelection? = nil,
                pending: OrchardPendingTurn? = nil, cameraChanged: Bool = false,
                feedback: [OrchardFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The state whose drawn changes are spaced (FR-R03G1706-011): the level, the shown setting and the selection.
///
/// Range: a board setting of the level and an object of it. Cost: O(prisms) to compare. Deterministic.
public struct OrchardDrawnState: Sendable, Equatable {
    /// The level's fingerprint: a new level is a change even with equal directions.
    public let levelFingerprint: String
    /// The preview's setting while a turn is pending, else the play's.
    public let setting: PhotonSetting
    /// The highlighted object.
    public let selection: OrchardSelection?

    /// A drawn state with these values, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(levelFingerprint: String, setting: PhotonSetting, selection: OrchardSelection? = nil) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.selection = selection
    }
}

/// The gesture controller of Photon Orchard: pointer events, commands and accessibility actions in, rule actions,
/// camera, selection, pending turn and feedback out. A value without clock, random source or screen.
///
/// Range: one level, its snapshots and plays, 1 … 2 pointers (more are ignored by the shared flow). Cost: a first
/// touch-down pays one pick over at most 35 pickables, cut once per snapshot; every other event O(prisms) besides the
/// shared flow. Deterministic: equal input sequences give equal outputs on every platform.
public struct PhotonOrchardInteraction: Sendable {
    /// The level played. Range: a validated level; it never changes. Cost: O(1) to read. Deterministic.
    public let level: PhotonOrchardLevel
    /// The input settings. Range: see ``OrchardInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: OrchardInputSettings
    /// The level's fingerprint, kept so that a snapshot check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// The cut pickables of the last touch-down snapshot, without the ground (`cuts` counts the cuts made).
    var pickCache: ScenePickCache<OrchardPickKey> = ScenePickCache<OrchardPickKey>()
    /// The snapshot drawn at the last first touch-down on this level, whose leaves a tap names; the first snapshot
    /// before any touch.
    var touchSnapshot: PhotonSceneSnapshot

    /// The selected object. Range: nil or an object of the level. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: OrchardSelection?
    /// The turn a release would send: the shared session's pending turn on a prism. Setting a count of 0 stores none.
    ///
    /// Range: nil or a turnable prism with −1 or +1. Cost: O(1) to read. Deterministic.
    public internal(set) var pending: OrchardPendingTurn? {
        get {
            guard let turn = session.pending, case .prism(let prism) = turn.control else { return nil }
            return OrchardPendingTurn(prism: prism, count: turn.steps)
        }
        set {
            guard let turn = newValue, turn.count != 0 else {
                session.pending = nil
                return
            }
            session.pending = TwistPendingTurn<OrchardControl>(control: .prism(turn.prism), steps: turn.count)
        }
    }
    /// The shared twist session (`TwistTouchHandling`): the flow with its orbit, the pointers down, the flags and the
    /// pending turn. Callers other than this controller only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<OrchardControl>
    /// The last play seen (`TwistTouchHandling`), for outputs of `time(now:)` and `cancel()`. Range: nil before any
    /// input. Cost: O(1) to read. Deterministic.
    public var lastState: PhotonOrchardPlay?
    /// The last tick seen (`TwistTouchHandling`). Range: 0 before any input. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0

    /// A controller at the authored view with nothing selected. The orbit limits are the shared `SphereFramer`'s for
    /// the snapshot's bounding sphere and `aspect` (width ÷ height).
    ///
    /// Range: a snapshot of `level` (the parts of another one only block); an aspect that is not finite or not
    /// positive frames as 1. Cost: O(level), one fingerprint. Deterministic.
    public init(level: PhotonOrchardLevel, snapshot: PhotonSceneSnapshot, settings: OrchardInputSettings = .standard,
                aspect: Double = 1) {
        self.level = level
        self.settings = settings
        self.levelFingerprint = level.fingerprint
        self.touchSnapshot = snapshot
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<OrchardControl>(orbit: framer.initialOrbit,
                                                           stepTravel: settings.stepTravel)
    }

    /// The bounded orbit. Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The camera picking uses; the drawing must be given the same one. Range: a valid camera. Cost: O(1).
    /// Deterministic.
    public var camera: OrbitCamera { framer.camera(orbit: session.orbit) }

    /// The previewed setting while a turn is pending, else nil: `PhotonOrchardField.turned` of the play's setting.
    ///
    /// Range: nil also for a play of another level. Cost: O(prisms) besides the level comparison. Deterministic.
    public func previewSetting(_ play: PhotonOrchardPlay) -> PhotonSetting? {
        guard let pending, consistent(play),
              let turn = DialTurn(control: pending.prism, direction: pending.count) else { return nil }
        return PhotonOrchardField.turned(level, play.setting, turn)
    }

    /// The state the picture should show: this level's fingerprint, the previewed or played setting and the selection.
    /// The presenter gives it to the drawn-state pacer; the controller itself never waits.
    ///
    /// Range: a play of this level. Cost: O(prisms) besides the level comparison. Deterministic.
    public func drawnState(_ play: PhotonOrchardPlay) -> OrchardDrawnState {
        OrchardDrawnState(levelFingerprint: levelFingerprint, setting: previewSetting(play) ?? play.setting,
                          selection: selection)
    }

    /// Handles one pointer event; `snapshot` is the one drawn now, `play` the current play, which may be newer.
    ///
    /// The first `began` of a touch re-frames the orbit for the viewport and picks once; later events of the touch
    /// keep that pick and that ring. A snapshot or play of another level first clears the selection and the pending
    /// turn. The body is the shared `TwistTouchHandling.handleTwistTouch`.
    ///
    /// Range: non-finite input is ignored; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: one pick at
    /// the first touch-down; otherwise O(prisms) besides the shared flow. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PhotonSceneSnapshot,
                                play: PhotonOrchardPlay, tick: Int) -> OrchardInteractionOutput {
        guard viewport.isFinite else { return output() }
        let usable: Bool = belongs(snapshot) && consistent(play)
        var pickables: [Pickable] = []
        if event.phase == .began, session.pointers.isEmpty, event.location.isFinite, event.timestamp.isFinite {
            if usable {
                touchSnapshot = snapshot
                pickables = cutPickables(snapshot)
            } else {
                pickables = Pickable.wholeMeshes(snapshot.parts.map(\.mesh))
            }
        }
        let level: PhotonOrchardLevel = self.level
        let settings: OrchardInputSettings = self.settings
        let cut: [Pickable] = pickables
        return handleTwistTouch(event, viewport: viewport, state: play, tick: tick, usable: usable,
                                ended: play.outcome.hasEnded, target: {
            (view: OrbitCamera) -> TwistTarget<OrchardControl> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, pickables: cut,
                             level: level, settings: settings, usable: usable)
        })
    }

    /// Lets pending recognizers time out at `now` seconds, on the clock of the event timestamps.
    ///
    /// Range: a non-finite time changes nothing. Cost: O(1) besides a reading. Deterministic.
    public mutating func time(now: Double) -> OrchardInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// Drops the running gesture without an action: every pointer is forgotten, a sweep's pending turn is cleared and
    /// a camera gesture stops where it is. The selection stays.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> OrchardInteractionOutput {
        cancelTwistTouch()
    }

    /// Fits the framing to a new viewport and keeps a moved orbit; with a pointer down it does nothing, so a resize
    /// during a gesture loses or doubles no action.
    ///
    /// Range: a viewport that is not finite or has no height changes nothing. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport)
    }

    /// The action of a release: `SteppedCommit.unitStep` on the direction 0 … 5 with 6 places.
    ///
    /// Range: nil for a count of 0 or beyond ±1, a pinned prism, one outside the level or a setting that is not one
    /// direction 0 … 5 per prism. Cost: O(prisms). Deterministic.
    public static func commitAction(prism: Int, count: Int, level: PhotonOrchardLevel, setting: PhotonSetting,
                                    tick: Int) -> PhotonOrchardAction? {
        guard let id = PhotonOrchardField.prismID(level, control: prism), prism < setting.directions.count,
              let direction = SteppedCommit.unitStep(current: setting.directions[prism], count: count,
                                                     places: PhotonOrchardField.domainSize),
              let turn = DialTurn(control: prism, direction: direction),
              PhotonOrchardField.turned(level, setting, turn) != nil else { return nil }
        return .turn(prism: id, direction: direction, tick: tick)
    }

    // MARK: - Accepted and refused actions

    /// The feedback of an applied action (spec §Replay, "After an accepted action"), `play` being the new play: after
    /// a turn the turned prism's reading; after undo, redo or restart the selection's, or nothing without one; after
    /// a commit ``PhotonOrchardInputMap/commitText(_:)``. Nothing changes.
    ///
    /// Range: any action and play; at most one text. Cost: one readout. Deterministic.
    public func accepted(_ action: PhotonOrchardAction, play: PhotonOrchardPlay) -> [OrchardFeedback] {
        let text: String?
        switch action {
        case .turn(let id, _, _):
            if let prism = PhotonOrchardField.control(level, id: id) {
                text = reading(.prism(prism), setting: shownSetting(play))
            } else {
                text = nil
            }
        case .undo, .redo, .restart:
            if let selection {
                text = reading(selection, setting: shownSetting(play))
            } else {
                text = nil
            }
        case .commit:
            text = PhotonOrchardInputMap.commitText(play.outcome)
        }
        guard let text else { return [] }
        return [.announce(text)]
    }

    /// The feedback of a refused action: its cue, then its text if it has one
    /// (``PhotonOrchardInputMap/refusalText(_:action:play:)``). Never retries; nothing changes.
    ///
    /// Range: any refusal; the cue may be `none`. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: PhotonOrchardAction,
                         play: PhotonOrchardPlay) -> [OrchardFeedback] {
        var feedback: [OrchardFeedback] = [.cue(rejection.cue)]
        if let text = PhotonOrchardInputMap.refusalText(rejection.reason, action: action, play: play) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down: ``PhotonOrchardPicking/target(_:level:)`` of the pick, a turnable
    /// prism with its ring unless the touch is within 8 points of the ring's centre. With `usable` false every part
    /// hit only blocks. Cost: one pick and one ring. Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: PhotonSceneSnapshot,
                            camera: OrbitCamera, pickables: [Pickable], level: PhotonOrchardLevel,
                            settings: OrchardInputSettings, usable: Bool) -> TwistTarget<OrchardControl> {
        if !usable {
            let hit = ScenePicker.touchHit(touch: event.location, viewport: viewport, camera: camera,
                                           among: pickables, touchRadius: settings.touchRadius,
                                           fallbackEligible: nil)
            return hit == nil ? .empty : .blocker
        }
        let pick: OrchardPick = PhotonOrchardPicking.pick(at: event.location, viewport: viewport, camera: camera,
                                                          pickables: pickables, level: level, snapshot: snapshot,
                                                          touchRadius: settings.touchRadius)
        let target: TwistTarget<OrchardControl> = PhotonOrchardPicking.target(pick, level: level)
        guard case .control(let control, _, let limit) = target, limit >= 1,
              case .prism(let prism) = control else { return target }
        let ring: RingTwist? = PhotonOrchardPicking.twist(prism: prism, level: level, viewport: viewport,
                                                          camera: camera)
        return .control(control, twist: ring?.usable(at: event.location, touchRadius: PhotonOrchardPicking.centreReach),
                        limit: limit)
    }

    /// The cut pickables of `snapshot` (one of this level), from the shared cache when its key is the kept one. Cost:
    /// O(prisms) on a hit, else ``PhotonOrchardPicking/pickables(_:level:)``. Deterministic.
    mutating func cutPickables(_ snapshot: PhotonSceneSnapshot) -> [Pickable] {
        let level: PhotonOrchardLevel = self.level
        return pickCache.pickables(for: OrchardPickKey(snapshot), make: {
            () -> [Pickable] in
            PhotonOrchardPicking.pickables(snapshot, level: level)
        })
    }

    // MARK: - Flow events

    /// Applies the events of the shared flow (`TwistTouchHandling`) in order. `state` (nil: the level's start) gives
    /// the setting of a commit and of a reading and the outcome of an explanation. A `.select` that starts a sweep
    /// selects without reading; a tap's `.select` reads, and selects anything but a leaf.
    ///
    /// Range: any flow output; a count beyond ±1 or on a prism that does not turn changes and sends nothing. Cost:
    /// O(events) besides a readout or one turn. Deterministic.
    public mutating func apply(_ result: TwistGestureOutput<OrchardControl>, state: PhotonOrchardPlay?,
                               tick: Int) -> OrchardInteractionOutput {
        var actions: [PhotonOrchardAction] = []
        var feedback: [OrchardFeedback] = []
        let shown: PhotonSetting = shownSetting(state)
        for (index, event) in result.events.enumerated() {
            switch event {
            case .select(let control):
                guard !session.suppressed else { continue }
                feedback += select(control, sweepStart: result.startsTwist(at: index), setting: shown)
            case .pending(let control, let count):
                guard !session.suppressed, case .prism(let prism) = control, count >= -1, count <= 1,
                      PhotonOrchardPicking.isTurnable(prism, level: level) else { continue }
                if selection != .prism(prism) { choose(.prism(prism)) }
                session.pend(control, steps: count)
            case .commit(let control, let count):
                guard session.takeCommit(), actions.isEmpty, case .prism(let prism) = control,
                      let action = Self.commitAction(prism: prism, count: count, level: level, setting: shown,
                                                     tick: tick) else { continue }
                actions.append(action)
            case .blocked(let control):
                guard !session.suppressed, case .prism(let prism) = control else { continue }
                feedback += blockedFeedback(prism)
            case .discardPending:
                session.discardPending()
            case .clearSelection:
                choose(nil)
            case .explain:
                guard !session.suppressed else { continue }
                let outcome: PhotonOrchardPlay.Outcome = (state ?? lastState)?.outcome ?? .open
                feedback.append(.announce(PhotonOrchardInputMap.endedText(outcome)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    /// Forgets the selection (`TwistTouchHandling`) for input of another level; the session forgets the pending turn
    /// itself. Range: any time. Cost: O(1). Deterministic.
    public mutating func clearTouchSelection() {
        selection = nil
    }

    /// The output of an input that changed nothing (`TwistTouchHandling`). Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> OrchardInteractionOutput {
        output()
    }

    // MARK: - Selection and readings

    /// The feedback of a `.select` of `control` at `setting`: a prism, fruit or lantern of the level is chosen, and
    /// read unless `sweepStart`; a leaf is only read; anything outside the level changes nothing. Cost: one readout.
    /// Deterministic.
    mutating func select(_ control: OrchardControl, sweepStart: Bool, setting: PhotonSetting) -> [OrchardFeedback] {
        guard let part = Self.selection(of: control) else {
            guard case .leaf(let leaf) = control else { return [] }
            return leafFeedback(leaf)
        }
        guard PhotonOrchardPicking.contains(control, level: level) else { return [] }
        choose(part)
        guard !sweepStart, let text = reading(part, setting: setting) else { return [] }
        return [.announce(text)]
    }

    /// The selection a control stands for, nil for a leaf. Cost: O(1). Deterministic.
    static func selection(of control: OrchardControl) -> OrchardSelection? {
        switch control {
        case .prism(let prism): return .prism(prism)
        case .fruit(let fruit): return .fruit(fruit)
        case .lantern(let lantern): return .lantern(lantern)
        case .leaf: return nil
        }
    }

    /// The feedback of a tap on leaf `leaf` of the touch-down snapshot: its text, or nothing when that snapshot is
    /// not of this level or the level has no such leaf. Cost: O(prisms). Deterministic.
    func leafFeedback(_ leaf: Int) -> [OrchardFeedback] {
        guard belongs(touchSnapshot),
              let text = PhotonOrchardInputMap.leafText(leaf, level: level) else { return [] }
        return [.announce(text)]
    }

    /// The feedback of a blocked drag, key or adjustment on prism `prism` (FR-R03G1706-009): the rules' `pinnedPrism`
    /// cue, then "Prism k is pinned"; empty for a prism that turns or one outside the level. Cost: O(pinned).
    /// Deterministic.
    func blockedFeedback(_ prism: Int) -> [OrchardFeedback] {
        guard PhotonOrchardPicking.contains(.prism(prism), level: level), level.pinned.contains(prism) else {
            return []
        }
        return [.cue(ActionRejected.Cue(reason: .pinnedPrism)),
                .announce(PhotonOrchardInputMap.blockedText(prism))]
    }

    /// Selects `part` (or nothing); a pending turn of another prism is discarded first (the shared
    /// `TwistControlSession.choose(keeping:)`). Cost: O(1). Deterministic.
    mutating func choose(_ part: OrchardSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<OrchardControl>) -> Bool in
            guard case .prism(let prism) = turn.control else { return false }
            return part == .prism(prism)
        })
        selection = part
    }

    /// Selects `part` and announces its reading at `setting` (the key and accessibility paths); a part outside the
    /// level changes nothing. Cost: one readout. Deterministic.
    mutating func read(_ part: OrchardSelection, setting: PhotonSetting) -> OrchardInteractionOutput {
        guard let text = reading(part, setting: setting) else { return output() }
        choose(part)
        return output(feedback: [.announce(text)])
    }

    /// The reading of `part` at `setting`, nil outside the level: ``PhotonOrchardInputMap/reading(_:level:setting:)``,
    /// so touch, keys and VoiceOver speak one text. Cost: one readout. Deterministic.
    func reading(_ part: OrchardSelection, setting: PhotonSetting) -> String? {
        PhotonOrchardInputMap.reading(part, level: level, setting: setting)
    }

    // MARK: - Level checks and outputs

    /// True when `play` is a play of this level with a board setting of it. Cost: O(level). Deterministic.
    func consistent(_ play: PhotonOrchardPlay) -> Bool {
        play.level == level && PhotonOrchardPuzzle(level: level).isBoard(play.setting)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and a board setting. Cost: O(prisms).
    /// Deterministic.
    func belongs(_ snapshot: PhotonSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint && PhotonOrchardPuzzle(level: level).isBoard(snapshot.setting)
    }

    /// The setting texts and commits use: that of `play` when it belongs to the level, else the level's start. Cost:
    /// as ``consistent(_:)``. Deterministic.
    func shownSetting(_ play: PhotonOrchardPlay?) -> PhotonSetting {
        if let play, consistent(play) { return play.setting }
        return level.startSetting
    }

    /// An output with the current selection and pending turn. Cost: O(1). Deterministic.
    func output(actions: [PhotonOrchardAction] = [], cameraChanged: Bool = false,
                feedback: [OrchardFeedback] = []) -> OrchardInteractionOutput {
        OrchardInteractionOutput(actions: actions, selection: selection, pending: pending,
                                 cameraChanged: cameraChanged, feedback: feedback)
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session.
extension PhotonOrchardInteraction: TwistTouchHandling {}

/// The actions and pending turn the shared touch wrappers read and write.
extension OrchardInteractionOutput: TwistTouchOutput {}
