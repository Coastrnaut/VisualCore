// PolarWaveglassInteraction — feature R03-G09-06 T-R03G0906-011, 013, 016, 020 (agent B) (FR-R03G0906-001 … 006,
// 009 … 011; SC-R03G0906-001, 003, 005; spec §Edge Cases; research D1, D3 … D5, D10; plan §Fail-closed paths;
// data-model.md §PolarInputSettings, §PolarSelection, §PolarPendingStep, §PolarWaveglassInteraction,
// §PolarInteractionOutput, §State transitions; contract
// specs/r03-g09-06-touch-and-spatial-interaction/contracts/interaction.md §PolarWaveglassScene). The pure gesture
// controller of Polar Waveglass: pointer events in, normalized actions, selection, a pending step, a preview setting,
// camera changes and feedback out.
//
// The touch phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera map
// at π/600 rad per point, the ring-or-screen-x travel and the step rounding all live in the shared
// `TwistControlGesture<PolarControl>`, used unchanged (research D1), around which the shared `TwistControlSession`
// keeps the pointers, the flags and the pending turn (and re-frames the orbit), the shared `TwistTouchHandling` wraps
// `handle`, `time(now:)` and `cancel()`, and the shared `SphereFramer` frames the orbit. This file gives the flow one
// touch-down target per touch, picked once on the touch-down snapshot and camera (`PolarWaveglassPicking`; the cut
// pickables are kept per snapshot, so a second touch on the same snapshot does not code the parts again):
//   - steppable dial v (`PolarWaveglassRim.stepped(level, setting, variable: v, direction: 1)` not nil):
//     `.control(.dial(v), twist:, limit: 1)`; a twist dial carries the hub ring of `PolarWaveglassPicking.twist`,
//     dropped by `RingTwist.usable(at:touchRadius:)` near its projected centre (screen +x travel then), petals and
//     amplitude never have one; a tap selects the dial and reads it; a twist selects it without reading
//     (`TwistGestureOutput.startsTwist(at:)`) and previews ±1 at most: the preview is `PolarWaveglassRim.stepped(
//     level, setting, variable: v, direction: k)` (``PolarWaveglassInteraction/previewSetting(_:)``); on release a
//     count of ±1 sends one `.step(control: v.controlID, direction:, tick:)` through
//     ``PolarWaveglassInteraction/commitAction(_:count:level:setting:tick:)`` (nil when `SteppedCommit.unitStep` or
//     `stepped` is nil: fail closed);
//   - fixed dial v: `.control(.dial(v), twist: nil, limit: 0)`: a tap selects and reads it; a drag is blocked once
//     with `lockDial` and ``PolarWaveglassInputMap/blockedText(_:)``, then orbits; no action;
//   - crest c, gate g, shard s: `.selectable`: a tap selects and reads it; a drag orbits;
//   - the rim tube at spoke s: `.selectable(.spoke(s))`: a tap reads the spoke and leaves the selection as it was;
//     a drag orbits;
//   - the disk and the frame: `.blocker` (a tap does nothing, a drag orbits); empty space: `.empty` (a tap clears the
//     selection and the pending step, a double tap resets the view, a drag orbits).
// While the level is solved or impossible, a twist explains instead (the ended-level text, once per gesture). Choosing
// another part discards the pending step without spending a move. A snapshot or a play of another level clears the
// selection and the pending step; its parts only block, and a touch already down when it arrives sends nothing more.
// A selected crest whose index no longer exists in the shown snapshot's rim (after an accepted step, undo, redo or
// restart) is cleared at the next input or ``PolarWaveglassInteraction/refresh(snapshot:play:)`` with a snapshot of
// the play's own setting (a preview snapshot never changes the selection; spec §Edge Cases). Non-finite locations and
// timestamps are ignored. The camera and the preview never touch `PolarWaveglassPlay`; the controller never applies
// an action (the caller does, and reports back through `accepted(_:play:snapshot:)` and `rejected(_:action:play:)`).
// Ticks come only from the caller and times only from event timestamps and `time(now:)`: no clock, no randomness, no
// UIKit, so transcripts replay bit-identically. Nothing is persisted (selection, pending step and camera live per
// session). The keyboard and accessibility paths (`command`, `accessibility`) are in PolarWaveglassInputMap.swift.
import PolarWaveglassCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g09.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum PolarInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g09.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g09.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §PolarInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc (or screen x) per step, `touchRadius` 22 … 44 points, `highlightGain`
/// 0.0 … 1.0 (the shared `SceneInputRanges`); every value finite. Cost: O(1). Deterministic. The camera rate (π/600
/// rad per point), the step clamp ±1, the twist ring (hub centre, radius 0.28, axis +z), the highlighted cap, the drag
/// start (10 points) and the double tap interval (0.3 s) are fixed.
public struct PolarInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let standard: PolarInputSettings = PolarInputSettings(unchecked: 24, touchRadius: 22,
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
    /// The emission added to the selected dial, crest, gate or shard, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings through the shared `SceneInputRanges.firstRefusal` over the fields stepTravel,
    /// touchRadius, highlightGain in that order: a value that is not finite is refused first, then one outside its
    /// range.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``PolarInputError/setting(name:value:)`` for the first value refused.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(PolarInputError) {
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

/// The selected part: one lens dial, one crest, one gate or one shard (data-model.md §PolarSelection). A rim spoke is
/// read, never selected. Never persisted.
///
/// Range: `dial(v)` a lens dial of the level; `crest(c)` 0 ..< the shown rim's crests; `gate(g)` 0 ..< gates;
/// `shard(s)` 0 ..< shards. Cost: O(1). Deterministic.
public enum PolarSelection: Sendable, Equatable {
    /// The petals, amplitude or twist dial of a lens (fixed ones too: they can be read).
    case dial(PolarVariable)
    /// Crest `index` in ascending spoke order.
    case crest(Int)
    /// Gate `index` in level order.
    case gate(Int)
    /// Shard `index` in level order.
    case shard(Int)
}

/// A pending step: `count` steps of dial `variable`, previewed but not yet applied (data-model.md
/// §PolarPendingStep).
///
/// Range: `variable` a steppable dial of the level; `count` −1 or +1 (the shared session reports nil instead of 0).
/// Cost: O(1). Deterministic.
public struct PolarPendingStep: Sendable, Equatable {
    /// The dial the step turns.
    public let variable: PolarVariable
    /// The signed step count, −1 or +1.
    public let count: Int

    /// A pending step of `count` on `variable`; not checked (the controller only builds valid ones). Cost: O(1).
    /// Deterministic.
    public init(variable: PolarVariable, count: Int) {
        self.variable = variable
        self.count = count
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `ActionRejected.Cue` (the rules' own cues), or a non-empty announcement from the fixed table of
/// PolarWaveglassInputMap. Cost: O(1). Deterministic.
public enum PolarFeedback: Sendable, Equatable {
    /// The cue of a refusal or of a blocked drag or adjustment.
    case cue(ActionRejected.Cue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced (data-model.md §PolarInteractionOutput).
///
/// Range: `actions` holds 0 or 1 action (one action per gesture, key press or adjustment); `selection` and `pending`
/// are the controller's values after the input. Cost: O(feedback). Deterministic.
public struct PolarInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [PolarWaveglassAction]
    /// The selected dial, crest, gate or shard after the input, or nil.
    public var selection: PolarSelection?
    /// The pending step after the input, or nil.
    public var pending: PolarPendingStep?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [PolarFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [PolarWaveglassAction] = [], selection: PolarSelection? = nil,
                pending: PolarPendingStep? = nil, cameraChanged: Bool = false, feedback: [PolarFeedback] = []) {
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

/// The pure touch, keyboard and accessibility controller of one Polar Waveglass level (see the file header; the
/// keyboard and accessibility paths are in PolarWaveglassInputMap.swift).
///
/// Range: one level; snapshots and plays of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a
/// touch-down pays one pick (≤ 33 pickables, coded once per snapshot) and one ring; every other event O(1) besides the
/// shared flow. Deterministic: equal input sequences give equal outputs on every platform.
public struct PolarWaveglassInteraction: Sendable {
    /// The level played; lens, crest, gate and shard indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: PolarWaveglassLevel
    /// The validated settings.
    ///
    /// Range: see ``PolarInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: PolarInputSettings
    /// The level's fingerprint, kept so a snapshot check costs no hash.
    let levelFingerprint: String
    /// The play at the level's start (no move, no tick, open), for texts before any play was seen.
    let startPlay: PolarWaveglassPlay
    /// The first snapshot's bounding sphere and the framed aspect (the shared `SphereFramer`).
    var framer: SphereFramer
    /// The code-split pickables of the last touch-down snapshot of this level, keyed by its setting and tiers.
    var pickCache: PickCache?

    /// The selected dial, crest, gate or shard, or nil.
    ///
    /// Range: see ``PolarSelection``. Cost: O(1) to read. Deterministic.
    public internal(set) var selection: PolarSelection?
    /// The pending step, or nil: the shared session's pending turn on `.dial(v)` (the only control it pends).
    ///
    /// Range: see ``PolarPendingStep``. Cost: O(1) to read. Deterministic.
    public internal(set) var pending: PolarPendingStep? {
        get {
            guard let turn = session.pending, case .dial(let variable) = turn.control else { return nil }
            return PolarPendingStep(variable: variable, count: turn.steps)
        }
        set {
            session.pending = newValue.map { (step: PolarPendingStep) -> TwistPendingTurn<PolarControl> in
                TwistPendingTurn<PolarControl>(control: .dial(step.variable), steps: step.count)
            }
        }
    }

    /// The shared session over dials, crests, gates, shards and spokes: the twist flow (it owns the orbit), the
    /// pointers down, the `suppressed` and `twisting` flags and the pending turn. Public for the shared
    /// `TwistTouchHandling`; callers other than this controller should only read it.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    public var session: TwistControlSession<PolarControl>
    /// The last play seen, for the texts of outputs that come from `time(now:)` and `cancel()`; nil before any input.
    /// Public for the shared `TwistTouchHandling`.
    ///
    /// Range: nil or any play. Cost: O(1) to read. Deterministic.
    public var lastState: PolarWaveglassPlay?
    /// The last tick seen, for an output that comes from `time(now:)`; 0 before any input. Public for the shared
    /// `TwistTouchHandling`.
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public var lastTick: Int = 0
    /// The last snapshot of this level seen, for crest, gate, shard and spoke readings of outputs that come from
    /// `time(now:)`; the first snapshot before any input.
    var lastSnapshot: PolarSceneSnapshot

    /// The code-split pickables of one snapshot (``PolarWaveglassPicking/pickables(_:level:)``), with the key that
    /// names the snapshot (a snapshot is a pure function of level, setting and tier).
    struct PickCache: Sendable {
        let setting: PolarSetting
        let tier: Int
        let detailTier: Int
        let pickables: [Pickable]
    }

    /// A controller at the first view with nothing selected and nothing pending (nothing is restored). The orbit
    /// limits are `SphereFraming.orbitLimits(centre:radius:aspect:)` of the snapshot's bounding sphere for the view's
    /// `aspect` (width ÷ height): for the default 1, or any aspect of 1 or wider, the authored limits of
    /// `PolarWaveglassSceneCompiler.camera(_:)`; for a portrait view the authored distance grows so the iris is in
    /// view.
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its parts only block); any aspect
    /// (not finite or not positive frames as 1). Cost: one level fingerprint and the start play. Deterministic.
    public init(level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot,
                settings: PolarInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.startPlay = PolarWaveglassPlay(level: level)
        self.settings = settings
        self.lastSnapshot = snapshot
        let framer: SphereFramer = SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                aspect: aspect)
        self.framer = framer
        self.session = TwistControlSession<PolarControl>(orbit: framer.initialOrbit, stepTravel: settings.stepTravel)
    }

    /// The bounded camera orbit (yaw, pitch and distance within the limits of the first snapshot's bounding sphere,
    /// or the portrait limits of the framed aspect).
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { session.orbit }

    /// The drawing and picking camera: `SphereFraming.camera(orbit:radius:)` of ``orbit`` with the first snapshot's
    /// bounding radius. At the authored view its target, yaw, pitch, distance and field of view equal
    /// `PolarWaveglassSceneCompiler.camera(_:)`'s for an aspect of 1 or wider; only the near and far planes may differ.
    ///
    /// Range: always a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        framer.camera(orbit: session.orbit)
    }

    /// The setting to draw while a step is pending (research D5): `PolarWaveglassRim.stepped(level, play.setting,
    /// variable: v, direction: k)` for a pending (v, k ≠ 0); nil with nothing pending, a step `stepped` refuses or a
    /// play of another level (the caller then draws `play.setting`). A preview never reaches the play.
    ///
    /// Range: any play. Cost: O(|allowed| + lenses). Deterministic.
    public func previewSetting(_ play: PolarWaveglassPlay) -> PolarSetting? {
        guard let turn = session.pending, turn.steps != 0, case .dial(let variable) = turn.control,
              consistent(play) else { return nil }
        return PolarWaveglassRim.stepped(level, play.setting, variable: variable, direction: turn.steps)
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play and the caller's tick for any action.
    ///
    /// First ``refresh(snapshot:play:)`` runs (a selected crest that no longer exists is cleared). The first `began`
    /// of a touch (no other pointer down) re-frames the orbit for the viewport (``reframe(viewport:)``) and picks on
    /// `snapshot` with ``camera``: one pick per touch-down; later events of the same touch use that pick and that ring
    /// whatever `snapshot` or `viewport` they carry. A snapshot or play of another level first clears the selection
    /// and the pending step. A non-finite location or timestamp is ignored (nothing changes). The body is the shared
    /// `TwistTouchHandling.handleTwistTouch`.
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the shared flow; a
    /// touch-down adds one pick and one ring, and the codes of a snapshot not seen at the previous touch-down.
    /// Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PolarSceneSnapshot,
                                play: PolarWaveglassPlay, tick: Int) -> PolarInteractionOutput {
        let usable: Bool = belongs(snapshot) && consistent(play)
        if usable { refresh(snapshot: snapshot, play: play) }
        var pickables: [Pickable] = []
        if event.phase == .began, session.pointers.isEmpty, event.location.isFinite, event.timestamp.isFinite {
            pickables = usable ? cutPickables(snapshot) : Self.wholePickables(snapshot)
        }
        let level: PolarWaveglassLevel = self.level
        let settings: PolarInputSettings = self.settings
        let setting: PolarSetting = shownSetting(play)
        let cut: [Pickable] = pickables
        return handleTwistTouch(event, viewport: viewport, state: play, tick: tick, usable: usable,
                                ended: play.outcome.hasEnded, target: {
            (view: OrbitCamera) -> TwistTarget<PolarControl> in
            Self.touchTarget(event, viewport: viewport, snapshot: snapshot, camera: view, pickables: cut,
                             level: level, settings: settings, setting: setting, usable: usable)
        })
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here reads with the last play and snapshot seen (the
    /// level's start and the first snapshot before any). A non-finite time changes nothing. The body is the shared
    /// `TwistTouchHandling.timeTwistTouch`.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> PolarInteractionOutput {
        timeTwistTouch(now: now)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with no
    /// action and clears its pending step (the preview ends), a camera gesture stops where it is. The selection
    /// stays. The body is the shared `TwistTouchHandling.cancelTwistTouch`.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> PolarInteractionOutput {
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

    /// Takes in the snapshot shown for `play` (spec §Edge Cases "A crest that appears or vanishes"): with a snapshot
    /// and play of this level whose settings agree (not a preview), it becomes the snapshot of later readings, and a
    /// selected crest follows its spoke (T-R03G0906-030): the spoke it named in the previous accepted snapshot is
    /// looked up in `snapshot.rim.crests`; while that spoke is still a crest the selection is re-indexed to it,
    /// otherwise it is cleared (with any pending step on it: none, only dials pend). A snapshot or play of another
    /// level, or a preview snapshot, changes nothing. `handle` calls it; a view may call it when the play's snapshot
    /// changes so the highlight follows at once.
    ///
    /// Range: any snapshot and play. Cost: O(lenses · |allowed|) for the board checks. Deterministic.
    public mutating func refresh(snapshot: PolarSceneSnapshot, play: PolarWaveglassPlay) {
        guard snapshot.setting == play.setting, belongs(snapshot), consistent(play) else { return }
        let previous: [Int] = lastSnapshot.rim.crests
        lastSnapshot = snapshot
        guard case .crest(let crest) = selection else { return }
        guard crest >= 0, crest < previous.count,
              let index = snapshot.rim.crests.firstIndex(of: previous[crest]) else {
            choose(nil)
            return
        }
        if index != crest { choose(.crest(index)) }
    }

    /// D4: the action for a commit of `count` on `variable` at `setting`, nil unless `SteppedCommit.unitStep` and
    /// `PolarWaveglassRim.stepped` agree.
    ///
    /// A twist: `unitStep(current: setting.twists[i], count:, places: 24)`; petals or amplitude: `unitStep(current:
    /// the value's index in the lens's sorted allowed list, count:, places: its length)`; a direction of ±1 whose
    /// `stepped(level, setting, variable:, direction:)` is not nil gives `.step(control: v.controlID, direction:,
    /// tick:)`. Nil (nothing sent: fail closed) for a count of 0, a lens outside the level, a setting of another
    /// length, a value not in its allowed list, a fixed dial, or a `unitStep` of nil (a count that is a set rather
    /// than a step).
    ///
    /// Range: any input. Cost: O(|allowed| + lenses). Deterministic.
    public static func commitAction(_ variable: PolarVariable, count: Int, level: PolarWaveglassLevel,
                                    setting: PolarSetting, tick: Int) -> PolarWaveglassAction? {
        guard count != 0, variable.lens >= 0, variable.lens < level.lenses.count else { return nil }
        let lens: Int = variable.lens
        let current: Int
        let places: Int
        switch variable.dial {
        case .twist:
            guard lens < setting.twists.count else { return nil }
            current = setting.twists[lens]
            places = PolarWaveglassLevel.spokes
        case .petals:
            let allowed: [Int] = level.lenses[lens].allowedPetals
            guard lens < setting.petals.count, let index = allowed.firstIndex(of: setting.petals[lens]) else {
                return nil
            }
            current = index
            places = allowed.count
        case .amplitude:
            let allowed: [Int] = level.lenses[lens].allowedAmplitudes
            guard lens < setting.amplitudes.count, let index = allowed.firstIndex(of: setting.amplitudes[lens]) else {
                return nil
            }
            current = index
            places = allowed.count
        }
        guard let direction = SteppedCommit.unitStep(current: current, count: count, places: places),
              PolarWaveglassRim.stepped(level, setting, variable: variable, direction: direction) != nil else {
            return nil
        }
        return .step(control: variable.controlID, direction: direction, tick: tick)
    }

    // MARK: - Accepted and refused actions

    /// The feedback after the rules accepted `action` (spec §After an accepted action), with `play` the new play and
    /// `snapshot` the scene of its setting: after a step, the stepped dial's reading
    /// (``PolarWaveglassInputMap/dialReading(_:level:setting:)``); after undo, redo or restart, the selection's
    /// reading on `snapshot`, or nothing with no selection or a selected crest that `snapshot` no longer has; after a
    /// commit, ``PolarWaveglassInputMap/commitText(_:level:)`` of the new outcome. Readings use the play's setting
    /// (the level's start setting for a play of another level); crest, gate and shard readings need a snapshot of
    /// this level (else nothing). Nothing changes; the selection is cleared by ``refresh(snapshot:play:)``.
    ///
    /// Range: any action, play and snapshot. Cost: one reading. Deterministic.
    public func accepted(_ action: PolarWaveglassAction, play: PolarWaveglassPlay,
                         snapshot: PolarSceneSnapshot) -> [PolarFeedback] {
        let shown: PolarSetting = shownSetting(play)
        switch action {
        case .step(let control, _, _):
            guard let variable = PolarVariable(controlID: control),
                  let text = reading(.dial(variable), setting: shown, snapshot: snapshot) else { return [] }
            return [.announce(text)]
        case .undo, .redo, .restart:
            guard let selection, let text = reading(selection, setting: shown, snapshot: snapshot) else { return [] }
            return [.announce(text)]
        case .commit:
            guard let text = PolarWaveglassInputMap.commitText(play.outcome, level: level) else { return [] }
            return [.announce(text)]
        }
    }

    /// The feedback for an action the rules refused (FR-R03G0906-009): the refusal's own cue (as `PolarWaveglassPlay`
    /// gives it; `none` for staleTick, levelEnded and nothing to undo or redo), then the announcement when the reason
    /// has one (``PolarWaveglassInputMap/refusalText(_:action:play:)``; none for staleTick). Nothing is retried and
    /// nothing changes: the selection and the pending step stay.
    ///
    /// Range: any refusal, action and play. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: PolarWaveglassAction,
                         play: PolarWaveglassPlay) -> [PolarFeedback] {
        var feedback: [PolarFeedback] = [.cue(rejection.cue)]
        if let text = PolarWaveglassInputMap.refusalText(rejection.reason, action: action, play: play) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Touch-down target

    /// The shared flow's target of a touch-down (the file header): ``PolarWaveglassPicking/target(_:level:setting:
    /// snapshot:)`` of the pick on `pickables` at the shown `setting`, a steppable twist dial's hub ring filled in and
    /// dropped near the projected centre; a snapshot or play of another level turns every part hit into a blocker.
    /// Cost: one pick and one ring. Deterministic.
    static func touchTarget(_ event: PointerEvent, viewport: Vec2, snapshot: PolarSceneSnapshot, camera: OrbitCamera,
                            pickables: [Pickable], level: PolarWaveglassLevel, settings: PolarInputSettings,
                            setting: PolarSetting, usable: Bool) -> TwistTarget<PolarControl> {
        if !usable {
            let hit = ScenePicker.touchHit(touch: event.location, viewport: viewport, camera: camera,
                                           among: pickables, touchRadius: settings.touchRadius,
                                           fallbackEligible: nil)
            return hit == nil ? .empty : .blocker
        }
        let pick: PolarPick = PolarWaveglassPicking.pick(at: event.location, viewport: viewport, camera: camera,
                                                         pickables: pickables, level: level, snapshot: snapshot,
                                                         touchRadius: settings.touchRadius)
        let target: TwistTarget<PolarControl> = PolarWaveglassPicking.target(pick, level: level, setting: setting,
                                                                             snapshot: snapshot)
        guard case .control(let control, _, let limit) = target, limit >= 1,
              case .dial(let variable) = control, variable.dial == .twist else {
            return target
        }
        let ring: RingTwist? = PolarWaveglassPicking.twist(lens: variable.lens, level: level, viewport: viewport,
                                                           camera: camera, minimumExtent: settings.touchRadius)
        return .control(control, twist: ring?.usable(at: event.location, touchRadius: settings.touchRadius),
                        limit: limit)
    }

    /// The code-split pickables of `snapshot` (a snapshot of this level), from the cache when its setting and tiers
    /// match the last touch-down's. Cost: O(1) on a hit; ``PolarWaveglassPicking/pickables(_:level:)`` otherwise.
    mutating func cutPickables(_ snapshot: PolarSceneSnapshot) -> [Pickable] {
        if let cache = pickCache, cache.setting == snapshot.setting, cache.tier == snapshot.tier,
           cache.detailTier == snapshot.detailTier {
            return cache.pickables
        }
        let pickables: [Pickable] = PolarWaveglassPicking.pickables(snapshot, level: level)
        pickCache = PickCache(setting: snapshot.setting, tier: snapshot.tier, detailTier: snapshot.detailTier,
                              pickables: pickables)
        return pickables
    }

    /// Every part of a snapshot of another level as one whole `.mesh` pickable (id = its place in the part list):
    /// they only block. Cost: O(parts). Deterministic.
    static func wholePickables(_ snapshot: PolarSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(snapshot.parts.count)
        for (index, part) in snapshot.parts.enumerated() {
            out.append(Pickable(id: index, shape: .mesh(part.mesh)))
        }
        return out
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the pending step, the actions and the feedback.
    /// `state` (nil: the level's start) supplies the setting of a commit and of a reading and the outcome of an
    /// explanation. A `.select` that starts a twist (`TwistGestureOutput.startsTwist(at:)`) selects without reading; a
    /// tap's `.select` of a dial, crest, gate or shard selects and reads it; a tap's `.select` of a spoke only reads
    /// it.
    ///
    /// Range: any flow output (a forged one included: a `.pending` or `.commit` beyond ±1 or on a dial that cannot
    /// step changes nothing and sends nothing). Cost: O(events) plus a reading or one `stepped`. Deterministic.
    /// Public for the shared `TwistTouchHandling`.
    public mutating func apply(_ result: TwistGestureOutput<PolarControl>, state: PolarWaveglassPlay?,
                               tick: Int) -> PolarInteractionOutput {
        var actions: [PolarWaveglassAction] = []
        var feedback: [PolarFeedback] = []
        let shown: PolarSetting = shownSetting(state)
        for (index, event) in result.events.enumerated() {
            switch event {
            case .select(let control):
                guard !session.suppressed else { continue }
                feedback += select(control, twistStart: result.startsTwist(at: index), setting: shown)
            case .pending(let control, let count):
                guard !session.suppressed, case .dial(let variable) = control,
                      PolarWaveglassPicking.isSteppable(variable, level: level, setting: shown), abs(count) <= 1 else {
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
                let outcome: PolarWaveglassPlay.Outcome = (state ?? lastState ?? startPlay).outcome
                feedback.append(.announce(PolarWaveglassInputMap.endedText(outcome)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    // MARK: - Dials and selection

    /// The feedback of a tap's or a twist start's `.select` of `control` at `setting` (the file header): a dial,
    /// crest, gate or shard of the level is chosen (read unless `twistStart`), a spoke is read only; anything outside
    /// the level or the last snapshot changes nothing. Cost: one reading. Deterministic.
    mutating func select(_ control: PolarControl, twistStart: Bool, setting: PolarSetting) -> [PolarFeedback] {
        let part: PolarSelection
        switch control {
        case .dial(let variable):
            guard PolarWaveglassPicking.isDial(variable, level: level) else { return [] }
            part = .dial(variable)
        case .crest(let crest):
            guard crest >= 0, crest < lastSnapshot.rim.crests.count else { return [] }
            part = .crest(crest)
        case .gate(let gate):
            guard gate >= 0, gate < level.gates.count else { return [] }
            part = .gate(gate)
        case .shard(let shard):
            guard shard >= 0, shard < level.shards.count else { return [] }
            part = .shard(shard)
        case .spoke(let spoke):
            let text: String = PolarWaveglassInputMap.spokeText(spoke, snapshot: lastSnapshot)
            return text.isEmpty ? [] : [.announce(text)]
        }
        choose(part)
        if twistStart { return [] }
        guard let text = reading(part, setting: setting, snapshot: lastSnapshot) else { return [] }
        return [.announce(text)]
    }

    /// The feedback of a blocked drag or adjustment on dial `variable` (FR-R03G0906-009, User Story 2): `lockDial`
    /// and ``PolarWaveglassInputMap/blockedText(_:)``, the rules' `fixedDial` cue and text; empty for a dial the level
    /// lets turn or a dial outside the level. Cost: O(1). Deterministic.
    func blockedFeedback(_ variable: PolarVariable) -> [PolarFeedback] {
        guard PolarWaveglassPicking.isFixed(variable, level: level) else { return [] }
        return [.cue(ActionRejected.Cue(reason: .fixedDial)),
                .announce(PolarWaveglassInputMap.blockedText(variable))]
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
    mutating func choose(_ part: PolarSelection?) {
        session.choose(keeping: { (turn: TwistPendingTurn<PolarControl>) -> Bool in
            guard case .dial(let variable) = turn.control else { return false }
            return part == .dial(variable)
        })
        selection = part
    }

    /// Selects `part` (discarding a pending step on another dial) and announces its reading at `setting` on
    /// `snapshot` (the keyboard and accessibility paths). Cost: one reading. Deterministic.
    mutating func read(_ part: PolarSelection, setting: PolarSetting,
                       snapshot: PolarSceneSnapshot) -> PolarInteractionOutput {
        choose(part)
        guard let text = reading(part, setting: setting, snapshot: snapshot) else { return output() }
        return output(feedback: [.announce(text)])
    }

    /// The reading of `part`: a dial's at `setting` (``PolarWaveglassInputMap/dialReading(_:level:setting:)``), a
    /// crest's, gate's or shard's on `snapshot` (its `…Reading` in PolarWaveglassInputMap); nil for a part outside the
    /// level, a crest, gate or shard with a snapshot of another level, or an empty text. Cost: one reading.
    /// Deterministic.
    func reading(_ part: PolarSelection, setting: PolarSetting, snapshot: PolarSceneSnapshot) -> String? {
        let text: String
        switch part {
        case .dial(let variable):
            guard PolarWaveglassPicking.isDial(variable, level: level) else { return nil }
            text = PolarWaveglassInputMap.dialReading(variable, level: level, setting: setting)
        case .crest(let crest):
            guard belongs(snapshot) else { return nil }
            text = PolarWaveglassInputMap.crestReading(crest, snapshot: snapshot, level: level)
        case .gate(let gate):
            guard belongs(snapshot) else { return nil }
            text = PolarWaveglassInputMap.gateReading(gate, snapshot: snapshot)
        case .shard(let shard):
            guard belongs(snapshot) else { return nil }
            text = PolarWaveglassInputMap.shardReading(shard, snapshot: snapshot)
        }
        return text.isEmpty ? nil : text
    }

    /// True when `play` belongs to this level: the same level and a board of it (`PolarWaveglassPuzzle.isBoard`).
    /// Cost: O(level size) for the comparison plus O(lenses · |allowed|).
    func consistent(_ play: PolarWaveglassPlay) -> Bool {
        play.level == level && PolarWaveglassPuzzle(level: level).isBoard(play.setting)
    }

    /// True when `snapshot` was compiled from this level: same fingerprint and a board of the level.
    /// Cost: O(lenses · |allowed|).
    func belongs(_ snapshot: PolarSceneSnapshot) -> Bool {
        snapshot.levelFingerprint == levelFingerprint && PolarWaveglassPuzzle(level: level).isBoard(snapshot.setting)
    }

    /// The setting shown: that of `play` when it belongs to the level, else the level's start setting.
    /// Cost: as ``consistent(_:)``.
    func shownSetting(_ play: PolarWaveglassPlay?) -> PolarSetting {
        if let play, consistent(play) { return play.setting }
        return level.startSetting
    }

    /// An output with the controller's current selection and pending step.
    func output(actions: [PolarWaveglassAction] = [], cameraChanged: Bool = false,
                feedback: [PolarFeedback] = []) -> PolarInteractionOutput {
        PolarInteractionOutput(actions: actions, selection: selection, pending: pending, cameraChanged: cameraChanged,
                               feedback: feedback)
    }

    /// The output of an input that changes nothing (`TwistTouchHandling`): `output()` with no action, no camera
    /// change and no feedback.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func twistIdleOutput() -> PolarInteractionOutput {
        output()
    }
}

/// The shared touch wrappers (`handle`, `time(now:)`, `cancel()`) of the twist session.
extension PolarWaveglassInteraction: TwistTouchHandling {}

/// The actions and pending step the shared touch wrappers read and write.
extension PolarInteractionOutput: TwistTouchOutput {}
