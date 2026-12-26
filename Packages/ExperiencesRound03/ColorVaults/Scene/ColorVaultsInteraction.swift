// ColorVaultsInteraction — feature R03-G16-06 T-R03G1606-017, 019, 022, 026 (agent B) (FR-R03G1606-001 … 006,
// 009 … 011; SC-R03G1606-001, 003, 005; spec §Edge Cases; research D1, D3 … D5, D10; plan §Fail-closed paths;
// data-model.md §VaultSelection, §VaultPendingTurn, §ColorVaultsInteraction, §VaultInteractionOutput, §State
// transitions; contract specs/r03-g16-06-touch-and-spatial-interaction/contracts/interaction.md §ColorVaultsScene).
// The pure gesture controller of Color Vaults: pointer events in, normalized actions, selection, a pending turn, a
// preview setting, camera changes and feedback out.
//
// The touch phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera map
// at π/600 rad per point, the ring-or-screen-x travel and the step rounding all live in the shared
// `TwistControlGesture<VaultControl>`, used unchanged (research D1), around which the shared `TwistControlSession`
// keeps the pointers, the flags and the pending turn (and re-frames the orbit), the shared `TwistTouchHandling` wraps
// `handle`, `time(now:)` and `cancel()`, and the shared `SphereFramer` frames the orbit. This file gives the flow one
// touch-down target per touch, picked once on the touch-down snapshot and camera (`ColorVaultsPicking`; the cut
// pickables are kept per snapshot in the shared `ScenePickCache`, so a second touch on the same snapshot does not code
// the parts again):
//   - turnable gate k (`ColorVaultsField.turned` of its turn is not nil): `.control(.gate(k), twist:, limit: 1)` with
//     the ring of `ColorVaultsPicking.twist`, dropped by `RingTwist.usable(at:touchRadius:)` within 8 points of its
//     projected centre (screen +x travel then); a tap selects the gate and reads it; a twist selects it without reading
//     (`TwistGestureOutput.startsTwist(at:)`) and previews ±1 at most
//     (``ColorVaultsInteraction/previewSetting(_:)``); on release a count of ±1 sends one `.turn(gate: "g<k>",
//     direction:, tick:)` through ``ColorVaultsInteraction/commitAction(gate:count:level:setting:tick:)`` (nil when
//     `SteppedCommit.unitStep`, `DialTurn` or `turned` is nil: fail closed);
//   - pinned gate k: `.control(.gate(k), twist: nil, limit: 0)`: a tap selects and reads it; a drag is blocked once
//     with `lockGate` and ``ColorVaultsInputMap/blockedText(_:)``, then orbits; no action;
//   - a floor, light tube or beacon: `.selectable(.room(c))`: a tap selects and reads the room; a drag orbits;
//   - clash bar b: `.selectable(.clash(b))`: a tap reads the clash and leaves the selection as it was; a drag orbits;
//   - an uncoded part with no single owner: `.blocker` (a tap does nothing, a drag orbits); empty space: `.empty` (a
//     tap clears the selection and the pending turn, a double tap resets the view, a drag orbits).
// While the level is solved or impossible, a twist explains instead (the ended-level text, once per gesture). Choosing
// another part discards the pending turn without spending a move. A snapshot or a play of another level clears the
// selection and the pending turn; its parts only block (`Pickable.wholeMeshes`), and a touch already down when it
// arrives sends nothing more. Non-finite locations, timestamps and viewports are ignored. The camera and the preview
// never touch `ColorVaultsPlay`; the controller never applies an action (the caller does, and reports back through
// `accepted(_:play:)` and `rejected(_:action:play:)`) and never retries one. Ticks come only from the caller and times
// only from event timestamps and `time(now:)`: no clock, no randomness, no UIKit, so transcripts replay
// bit-identically. Nothing is persisted (selection, pending turn and camera live per session). The settings and the
// keyboard and accessibility paths (`command`, `accessibility`) are in ColorVaultsInputMap.swift.
import ColorVaultsCore
import VisualCoreMath
import VisualCoreScenes

/// The selected part: one gate or one room (data-model.md §VaultSelection). A clash bar is read, never selected. Never
/// persisted.
///
/// Range: `gate(k)` with k in 1 ..< chambers, pinned gates too; `room(c)` with c in 0 ..< chambers. Cost: O(1).
/// Deterministic.
public enum VaultSelection: Sendable, Equatable {
    /// The gate into chamber `index` (a pinned one too: it can be read).
    case gate(Int)
    /// Chamber `index` (0: the outer vault).
    case room(Int)
}

/// A pending turn: `count` steps of gate `gate`, previewed but not yet applied (data-model.md §VaultPendingTurn).
///
/// Range: `gate` a turnable gate of the level; `count` −1 or +1 (a count of 0 is no pending turn: the controller then
/// reports nil). Cost: O(1). Deterministic.
public struct VaultPendingTurn: Sendable, Equatable {
    /// The gate the turn applies to, named by the chamber it leads into.
    public let gate: Int
    /// The signed step count, −1 or +1.
    public let count: Int

    /// A pending turn of `count` on `gate`; not checked (the controller only builds valid ones). Cost: O(1).
    /// Deterministic.
    public init(gate: Int, count: Int) {
        self.gate = gate
        self.count = count
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `ActionRejected.Cue` (the rules' own cues), or a non-empty announcement from the fixed table of
/// ColorVaultsInputMap. Cost: O(1). Deterministic.
public enum VaultFeedback: Sendable, Equatable {
    /// The cue of a refusal or of a blocked drag or adjustment.
    case cue(ActionRejected.Cue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced (data-model.md §VaultInteractionOutput).
///
/// Range: `actions` holds 0 or 1 action (one action per gesture, key press or adjustment); `selection` and `pending`
/// are the controller's values after the input. Cost: O(feedback). Deterministic.
public struct VaultInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [ColorVaultsAction]
    /// The selected gate or room after the input, or nil.
    public var selection: VaultSelection?
    /// The pending turn after the input, or nil.
    public var pending: VaultPendingTurn?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [VaultFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [ColorVaultsAction] = [], selection: VaultSelection? = nil,
                pending: VaultPendingTurn? = nil, cameraChanged: Bool = false, feedback: [VaultFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.pending = pending
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The pure touch, keyboard and accessibility controller of one Color Vaults level (see the file header; the keyboard
/// and accessibility paths are in ColorVaultsInputMap.swift).
///
/// Range: one level; snapshots and plays of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a
/// touch-down pays one pick (≤ 66 pickables, coded once per snapshot) and one ring; every other event O(chambers)
/// besides the shared flow. Deterministic: equal input sequences give equal outputs on every platform.
public struct ColorVaultsInteraction: Sendable {
    /// The level played; gate and chamber indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: ColorVaultsLevel
    /// The validated settings.
    ///
    /// Range: see ``VaultInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: VaultInputSettings
    /// The level's fingerprint, kept so a snapshot check costs no hash.
    let levelFingerprint: String
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// The cut pickables of the last touch-down snapshot of this level (lift L1; `cuts` counts the cuts made).
    var pickCache: ScenePickCache<VaultPickKey> = ScenePickCache<VaultPickKey>()
    /// The snapshot of the last touch-down on this level, whose clash records a tapped bar's index names; the first
    /// snapshot before any touch.
    var touchSnapshot: VaultSceneSnapshot

    /// The selected gate or room, or nil.
    ///
    /// Range: see ``VaultSelection``. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: VaultSelection?
    /// The pending turn, or nil: the shared session's pending turn on `.gate(k)` (the only control it pends). Setting a
    /// count of 0 stores no pending turn.
    ///
    /// Range: see ``VaultPendingTurn``. Cost: O(1) to read. Deterministic.
    public internal(set) var pending: VaultPendingTurn? {
        get {
            guard let turn = session.pending, case .gate(let gate) = turn.control else { return nil }
            return VaultPendingTurn(gate: gate, count: turn.steps)
        }
        set {
            guard let turn = newValue, turn.count != 0 else {
                session.pending = nil
                return
            }
            session.pending = TwistPendingTurn<VaultControl>(control: .gate(turn.gate), steps: turn.count)
        }
    }

    /// The shared session over gates, rooms and clash bars: the twist flow (it owns the orbit), the pointers down, the
    /// `suppressed` and `twisting` flags and the pending turn. Public for the shared `TwistTouchHandling`; callers
    /// other than this controller should only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<VaultControl>
    /// The last play seen, for the texts of outputs that come from `time(now:)` and `cancel()`; nil before any input.
    /// Public for the shared `TwistTouchHandling`.
    ///
    /// Range: nil or any play. Cost: O(1) to read. Deterministic.
    public var lastState: ColorVaultsPlay?
    /// The last tick seen, for an output that comes from `time(now:)`; 0 before any input. Public for the shared
    /// `TwistTouchHandling`.
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0

    /// A controller at the first view with nothing selected and nothing pending (nothing is restored). The orbit
    /// limits are the shared `SphereFramer`'s for the snapshot's bounding sphere and the view's `aspect` (width ÷
    /// height): for the default 1, or any aspect of 1 or wider, the authored limits of
    /// `ColorVaultsSceneCompiler.camera(_:)`; for a portrait view the authored distance grows so the vault is in view.
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its parts only block); any aspect
    /// (not finite or not positive frames as 1). Cost: one level fingerprint. Deterministic.
    public init(level: ColorVaultsLevel, snapshot: VaultSceneSnapshot,
                settings: VaultInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.settings = settings
        self.touchSnapshot = snapshot
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<VaultControl>(orbit: framer.initialOrbit, stepTravel: settings.stepTravel)
    }

    /// The bounded camera orbit (yaw, pitch and distance within the limits of the first snapshot's bounding sphere,
    /// or the portrait limits of the framed aspect).
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The drawing and picking camera: the shared framer's camera of ``orbit`` with the first snapshot's bounding
    /// radius. At the authored view its target, yaw, pitch, distance and field of view equal
    /// `ColorVaultsSceneCompiler.camera(_:)`'s for an aspect of 1 or wider; only the near and far planes may differ.
    ///
    /// Range: always a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        framer.camera(orbit: session.orbit)
    }

    /// The setting to draw while a turn is pending (research D5): `ColorVaultsField.turned(level, play.setting, turn)`
    /// for a pending (k, c ≠ 0), turn being gate k by c; nil with nothing pending, a turn `DialTurn` or the rules
    /// refuse, or a play of another level (the caller then draws `play.setting`). A preview never reaches the play.
    ///
    /// Range: any play. Cost: O(chambers) besides the level comparison. Deterministic.
    public func previewSetting(_ play: ColorVaultsPlay) -> VaultSetting? {
        guard let pending, consistent(play),
              let turn = DialTurn(control: pending.gate, direction: pending.count) else { return nil }
        return ColorVaultsField.turned(level, play.setting, turn)
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play and the caller's tick for any action.
    ///
    /// The first `began` of a touch (no other pointer down) re-frames the orbit for the viewport
    /// (``reframe(viewport:)``) and picks on `snapshot` with ``camera``: one pick per touch-down; later events of the
    /// same touch use that pick and that ring whatever `snapshot` or `viewport` they carry. A snapshot or play of
    /// another level first clears the selection and the pending turn. A location, timestamp or viewport that is not
    /// finite is ignored (nothing changes but, for the first two, the last play and tick seen). The body is the shared
    /// `TwistTouchHandling.handleTwistTouch`.
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(chambers) plus the shared
    /// flow; a touch-down adds one pick and one ring, and the codes of a snapshot not seen at the previous touch-down.
    /// Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: VaultSceneSnapshot,
                                play: ColorVaultsPlay, tick: Int) -> VaultInteractionOutput {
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
        let level: ColorVaultsLevel = self.level
        let settings: VaultInputSettings = self.settings
        let cut: [Pickable] = pickables
        return handleTwistTouch(event, viewport: viewport, state: play, tick: tick, usable: usable,
                                ended: play.outcome.hasEnded, target: {
            (view: OrbitCamera) -> TwistTarget<VaultControl> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, pickables: cut,
                             level: level, settings: settings, play: play, usable: usable)
        })
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here reads with the last play seen (the level's start
    /// before any). A non-finite time changes nothing. The body is the shared `TwistTouchHandling.timeTwistTouch`.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> VaultInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending turn (the preview ends), a camera gesture stops where it is. The selection
    /// stays. The body is the shared `TwistTouchHandling.cancelTwistTouch`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> VaultInteractionOutput {
        cancelTwistTouch()
    }

    /// Re-frames the orbit for the aspect of `viewport`, only between touches (a view calls it on layout; `handle`
    /// calls it on a touch-down with no other touch; with a pointer down it does nothing, so a resize during a gesture
    /// loses or doubles nothing): the shared `TwistControlSession.reframe(framer:viewport:)`. An aspect framed as
    /// before, a viewport that is not finite or has no height change nothing.
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        session.reframe(framer: &framer, viewport: viewport)
    }

    /// D4: the action for a commit of `count` on gate `gate` at `setting`, nil unless `SteppedCommit.unitStep` and
    /// `ColorVaultsField.turned` agree.
    ///
    /// `unitStep(current: setting.shifts[gate], count:, places: 12)`; a direction of ±1 whose `DialTurn` the rules
    /// accept gives `.turn(gate: ColorVaultsField.gateID(level, control: gate), direction:, tick:)`. Nil (nothing sent:
    /// fail closed) for a count of 0 or beyond ±1, chamber 0 or a gate outside the level, a pinned gate, a setting of
    /// another length or a shift outside 0 … 11.
    ///
    /// Range: any input. Cost: O(chambers + pinned). Deterministic.
    public static func commitAction(gate: Int, count: Int, level: ColorVaultsLevel, setting: VaultSetting,
                                    tick: Int) -> ColorVaultsAction? {
        guard let id = ColorVaultsField.gateID(level, control: gate), gate < setting.shifts.count,
              let direction = SteppedCommit.unitStep(current: setting.shifts[gate], count: count,
                                                     places: ColorVaultsField.domainSize),
              let turn = DialTurn(control: gate, direction: direction),
              ColorVaultsField.turned(level, setting, turn) != nil else { return nil }
        return .turn(gate: id, direction: direction, tick: tick)
    }

    // MARK: - Accepted and refused actions

    /// The feedback after the rules accepted `action` (spec §After an accepted action), with `play` the new play:
    /// after a turn, the turned gate's reading; after undo, redo or restart, the selection's reading, or nothing with
    /// no selection; after a commit, ``ColorVaultsInputMap/commitText(_:level:setting:)`` of the new outcome. Readings
    /// use the play's setting (the level's start setting for a play of another level). Nothing changes.
    ///
    /// Range: any action and play. Cost: one reading. Deterministic.
    public func accepted(_ action: ColorVaultsAction, play: ColorVaultsPlay) -> [VaultFeedback] {
        let shown: VaultSetting = shownSetting(play)
        let text: String?
        switch action {
        case .turn(let id, _, _):
            text = ColorVaultsField.control(level, id: id).flatMap { (gate: Int) -> String? in
                reading(.gate(gate), setting: shown)
            }
        case .undo, .redo, .restart:
            text = selection.flatMap { (part: VaultSelection) -> String? in reading(part, setting: shown) }
        case .commit:
            text = ColorVaultsInputMap.commitText(play.outcome, level: level, setting: shown)
        }
        guard let text else { return [] }
        return [.announce(text)]
    }

    /// The feedback for an action the rules refused (FR-R03G1606-009): the refusal's own cue (as `ColorVaultsPlay`
    /// gives it; `none` for staleTick, levelEnded and nothing to undo or redo), then the announcement when the reason
    /// has one (``ColorVaultsInputMap/refusalText(_:action:play:)``; none for staleTick). Nothing is retried and
    /// nothing changes: the selection and the pending turn stay.
    ///
    /// Range: any refusal, action and play. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: ColorVaultsAction,
                         play: ColorVaultsPlay) -> [VaultFeedback] {
        var feedback: [VaultFeedback] = [.cue(rejection.cue)]
        if let text = ColorVaultsInputMap.refusalText(rejection.reason, action: action, play: play) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down (the file header): ``ColorVaultsPicking/target(_:level:play:)`` of the
    /// pick on `pickables`, a turnable gate's ring filled in and dropped near its projected centre; a snapshot or play
    /// of another level turns every part hit into a blocker. Cost: one pick and one ring. Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: VaultSceneSnapshot, camera: OrbitCamera,
                            pickables: [Pickable], level: ColorVaultsLevel, settings: VaultInputSettings,
                            play: ColorVaultsPlay, usable: Bool) -> TwistTarget<VaultControl> {
        if !usable {
            let hit = ScenePicker.touchHit(touch: event.location, viewport: viewport, camera: camera,
                                           among: pickables, touchRadius: settings.touchRadius,
                                           fallbackEligible: nil)
            return hit == nil ? .empty : .blocker
        }
        let pick: VaultPick = ColorVaultsPicking.pick(at: event.location, viewport: viewport, camera: camera,
                                                      pickables: pickables, level: level, snapshot: snapshot,
                                                      touchRadius: settings.touchRadius)
        let target: TwistTarget<VaultControl> = ColorVaultsPicking.target(pick, level: level, play: play)
        guard case .control(let control, _, let limit) = target, limit >= 1, case .gate(let gate) = control else {
            return target
        }
        let ring: RingTwist? = ColorVaultsPicking.twist(gate: gate, level: level, viewport: viewport, camera: camera,
                                                        minimumExtent: settings.touchRadius)
        return .control(control, twist: ring?.usable(at: event.location, touchRadius: ColorVaultsPicking.centreReach),
                        limit: limit)
    }

    /// The cut pickables of `snapshot` (a snapshot of this level), from the shared cache when its setting and tiers
    /// match the last touch-down's. Cost: O(chambers) on a hit; ``ColorVaultsPicking/pickables(_:level:)`` otherwise.
    /// Deterministic.
    mutating func cutPickables(_ snapshot: VaultSceneSnapshot) -> [Pickable] {
        let level: ColorVaultsLevel = self.level
        return pickCache.pickables(for: VaultPickKey(snapshot), make: {
            () -> [Pickable] in
            ColorVaultsPicking.pickables(snapshot, level: level)
        })
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the pending turn, the actions and the feedback.
    /// `state` (nil: the level's start) supplies the setting of a commit and of a reading and the outcome of an
    /// explanation. A `.select` that starts a twist (`TwistGestureOutput.startsTwist(at:)`) selects without reading; a
    /// tap's `.select` of a gate or room selects and reads it; a tap's `.select` of a clash bar only reads it.
    ///
    /// Range: any flow output (a forged one included: a `.pending` or `.commit` beyond ±1 or on a gate that cannot
    /// turn changes nothing and sends nothing). Cost: O(events) plus a reading or one turn. Deterministic. Public for
    /// the shared `TwistTouchHandling`.
    public mutating func apply(_ result: TwistGestureOutput<VaultControl>, state: ColorVaultsPlay?,
                               tick: Int) -> VaultInteractionOutput {
        var actions: [ColorVaultsAction] = []
        var feedback: [VaultFeedback] = []
        let shown: VaultSetting = shownSetting(state)
        for (index, event) in result.events.enumerated() {
            switch event {
            case .select(let control):
                guard !session.suppressed else { continue }
                feedback += select(control, twistStart: result.startsTwist(at: index), setting: shown)
            case .pending(let control, let count):
                guard !session.suppressed, case .gate(let gate) = control, count >= -1, count <= 1,
                      ColorVaultsPicking.isTurnable(gate, level: level, setting: shown) else { continue }
                if selection != .gate(gate) { choose(.gate(gate)) }
                session.pend(control, steps: count)
            case .commit(let control, let count):
                guard session.takeCommit(), actions.isEmpty, case .gate(let gate) = control,
                      let action = Self.commitAction(gate: gate, count: count, level: level, setting: shown,
                                                     tick: tick) else { continue }
                actions.append(action)
            case .blocked(let control):
                guard !session.suppressed, case .gate(let gate) = control else { continue }
                feedback += blockedFeedback(gate)
            case .discardPending:
                session.discardPending()
            case .clearSelection:
                choose(nil)
            case .explain:
                guard !session.suppressed else { continue }
                let outcome: ColorVaultsPlay.Outcome = (state ?? lastState)?.outcome ?? .open
                feedback.append(.announce(ColorVaultsInputMap.endedText(outcome)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    // MARK: - Gates, rooms and selection

    /// The feedback of a tap's or a twist start's `.select` of `control` at `setting` (the file header): a gate or room
    /// of the level is chosen (read unless `twistStart`), a clash bar is read only; anything outside the level or the
    /// touch-down snapshot changes nothing. Cost: one reading. Deterministic.
    mutating func select(_ control: VaultControl, twistStart: Bool, setting: VaultSetting) -> [VaultFeedback] {
        let part: VaultSelection
        switch control {
        case .gate(let gate): part = .gate(gate)
        case .room(let chamber): part = .room(chamber)
        case .clash(let bar): return clashFeedback(bar)
        }
        guard let text = reading(part, setting: setting) else { return [] }
        choose(part)
        return twistStart ? [] : [.announce(text)]
    }

    /// The feedback of a tap on clash bar `bar` of the touch-down snapshot:
    /// ``ColorVaultsInputMap/clashText(_:level:setting:)`` of its wall at that snapshot's setting, so the text names
    /// the bar that was touched even when a turn was accepted before the tap was recognized; empty for a bar the
    /// snapshot does not have or an empty text. Cost: one reading. Deterministic.
    func clashFeedback(_ bar: Int) -> [VaultFeedback] {
        guard belongs(touchSnapshot), bar >= 0, bar < touchSnapshot.clashes.count else { return [] }
        let text: String = ColorVaultsInputMap.clashText(touchSnapshot.clashes[bar], level: level,
                                                         setting: touchSnapshot.setting)
        return text.isEmpty ? [] : [.announce(text)]
    }

    /// The feedback of a blocked drag or adjustment on gate `gate` (FR-R03G1606-009, User Story 2): `lockGate` and
    /// ``ColorVaultsInputMap/blockedText(_:)``, the rules' `pinnedGate` cue and text; empty for a gate the level lets
    /// turn or a gate outside the level. Cost: O(pinned). Deterministic.
    func blockedFeedback(_ gate: Int) -> [VaultFeedback] {
        guard ColorVaultsPicking.isGate(gate, level: level), level.pinned.contains(gate) else { return [] }
        return [.cue(ActionRejected.Cue(reason: .pinnedGate)), .announce(ColorVaultsInputMap.blockedText(gate))]
    }

    /// Clears the selection for input of another level and nothing else (the shared session forgets the pending turn
    /// itself); `TwistTouchHandling` calls it.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func clearTouchSelection() {
        selection = nil
    }

    /// Selects `part` (or nothing); a pending turn on another gate is discarded first (the shared
    /// `TwistControlSession.choose(keeping:)`). Cost: O(1). Deterministic.
    mutating func choose(_ part: VaultSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<VaultControl>) -> Bool in
            guard case .gate(let gate) = turn.control else { return false }
            return part == .gate(gate)
        })
        selection = part
    }

    /// Selects `part` (discarding a pending turn on another gate) and announces its reading at `setting` (the keyboard
    /// and accessibility paths); a part outside the level changes nothing. Cost: one reading. Deterministic.
    mutating func read(_ part: VaultSelection, setting: VaultSetting) -> VaultInteractionOutput {
        guard let text = reading(part, setting: setting) else { return output() }
        choose(part)
        return output(feedback: [.announce(text)])
    }

    /// The full reading of `part` at `setting` (FR-R03G1606-004): the accessibility label and value of
    /// ColorVaultsInputMap put together, "Gate k" + " " + "into chamber k: …" for a gate and "Chamber c" (or "Outer
    /// vault") + ", " + "inside chamber p, …" for a room, so touch, keyboard and VoiceOver speak one text. Nil for a
    /// part outside the level. Cost: one readout. Deterministic.
    func reading(_ part: VaultSelection, setting: VaultSetting) -> String? {
        switch part {
        case .gate(let gate):
            guard ColorVaultsPicking.isGate(gate, level: level) else { return nil }
            return ColorVaultsInputMap.gateLabel(gate) + " "
                + ColorVaultsInputMap.gateValue(gate, level: level, setting: setting)
        case .room(let chamber):
            guard ColorVaultsPicking.isRoom(chamber, level: level) else { return nil }
            return ColorVaultsInputMap.roomLabel(chamber) + ", "
                + ColorVaultsInputMap.roomValue(chamber, level: level, setting: setting)
        }
    }

    /// True when `play` belongs to this level: the same level and a board of it (`ColorVaultsPuzzle.isBoard`). Cost:
    /// O(level size). Deterministic.
    func consistent(_ play: ColorVaultsPlay) -> Bool {
        play.level == level && ColorVaultsPuzzle(level: level).isBoard(play.setting)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and a board of the level. Cost: O(chambers +
    /// pinned). Deterministic.
    func belongs(_ snapshot: VaultSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint && ColorVaultsPuzzle(level: level).isBoard(snapshot.setting)
    }

    /// The setting shown: that of `play` when it belongs to the level, else the level's start setting. Cost: as
    /// ``consistent(_:)``. Deterministic.
    func shownSetting(_ play: ColorVaultsPlay?) -> VaultSetting {
        if let play, consistent(play) { return play.setting }
        return level.startSetting
    }

    /// An output with the controller's current selection and pending turn. Cost: O(1). Deterministic.
    func output(actions: [ColorVaultsAction] = [], cameraChanged: Bool = false,
                feedback: [VaultFeedback] = []) -> VaultInteractionOutput {
        VaultInteractionOutput(actions: actions, selection: selection, pending: pending, cameraChanged: cameraChanged,
                               feedback: feedback)
    }

    /// The output of an input that changes nothing (`TwistTouchHandling`): `output()` with no action, no camera
    /// change and no feedback.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> VaultInteractionOutput {
        output()
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session.
extension ColorVaultsInteraction: TwistTouchHandling {}

/// The actions and pending turn the shared touch wrappers read and write.
extension VaultInteractionOutput: TwistTouchOutput {}
