// ColorAlchemySpiresInteraction — feature R03-G05-06 T-R03G0506-014, T-R03G0506-016, T-R03G0506-020 (agent D)
// (FR-R03G0506-001 … 006, 010, 011; SC-R03G0506-001, 003; clarifications 1 … 5; research D1 … D4; plan §Architecture,
// §Fail-closed paths, §Analysis amendments A1; data-model.md §SpireInputSettings, §SpireSelection,
// §ColorAlchemySpiresInteraction, §SpireInteractionOutput; contract
// specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md §ColorAlchemySpiresScene). The pure gesture
// controller of Color Alchemy Spires: pointer events in, normalized actions, selection, an armed tray kind, a carry
// with its drop target, camera changes and feedback out.
//
// The touch phases, the arbiter (pinch 4, double tap 3, tap 2, drag 1), the bounded orbit with the shared camera map
// at π/600 rad per point, the hover reports and the one drop per touch all live in the shared `CarryGesture`
// (clarification 1), here over `SpireSource` and `SpireDrop`. This file gives it one touch-down target per touch,
// picked once on the touch-down snapshot and camera, and one drop target per carrying move, picked on that same
// snapshot (`ColorAlchemySpiresPicking`, research D2). Its events become:
//   - `drop(.tray(k), .cell(c))` → `.place(cell: c, kind: k)`; `drop(.plinth(c), .tray)` → `.lift(cell: c)`; at the
//     caller's tick; a carry released anywhere else ends with `cancelCarry` and sends nothing;
//   - `hover(target)` → the carry's drop target, from which ``ColorAlchemySpiresInteraction/previewStacks(_:)`` gives
//     the stacks to draw (research D4);
//   - `blocked(.tray(k))` (a drag on an empty slot) → cue `flashTray` and "Kind k: none left"; `blocked(.cell(c))` (a
//     drag on a fixed spire) → cue `lockSpire` and "Fixed spires cannot change"; the drag then orbits;
//   - `select` → the taps of research D3: a tray slot disarms its kind when armed, else lifts the top disc of the
//     selected plinth when that disc is of its kind, else flashes ("Kind k: none left") when none is left, else arms
//     its kind; a cell places the armed kind (any cell: the rules refuse rocks, fixed spires and full stacks), or with
//     nothing armed selects it and announces its reading; a beam is selected and its reading announced;
//   - `clearSelection` (a tap on empty space) → no selection and nothing armed; `explain` → the level-ended text.
// A tap that would place or lift while the level is solved or failed announces the level-ended text instead (US5 AC4).
// The armed kind is disarmed when its tray count falls from above 0 to 0 between two states the caller hands in
// (an accepted place of its last disc); a kind armed with none left (the keyboard's digit) stays armed, so its place
// reaches the rules and is refused with `trayEmpty`. A snapshot or state of another level clears the selection, the
// armed kind and the carry; a touch already down when it arrives sends nothing more. Non-finite locations and
// timestamps are ignored. The camera and the preview never touch `ColorAlchemySpiresState`; the controller never
// applies an action (the caller does, and reports refusals back through `rejected(_:action:state:)`). Ticks come only
// from the caller and times only from event timestamps and `time(now:)`: no clock, no randomness, no UIKit, so
// transcripts replay bit-identically. Nothing is persisted (clarification 4).
import ColorAlchemySpiresCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g05.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum SpireInputError: Error, Sendable, Equatable {
    /// The setting `name` ("touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g05.input". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g05.input" }
}

/// The tunable values of the interaction (spec §Input schema; data-model.md §SpireInputSettings).
///
/// Range: `touchRadius` 22 … 44 points, `highlightGain` 0.0 … 1.0 (the shared `SceneInputRanges`); every value
/// finite. Cost: O(1). Deterministic. The camera rate (π/600 rad per point), the highlighted cap 0.40, the tray slot
/// pitch 0.90 and the shared gesture thresholds are fixed.
public struct SpireInputSettings: Sendable, Equatable {
    /// The standard settings: touch radius 22 points, highlight gain 0.5.
    public static let standard: SpireInputSettings = SpireInputSettings(unchecked: 22, highlightGain: 0.5)
    /// The allowed touch radius, points: 22 … 44 (`SceneInputRanges.touchRadius`; 22 is the shared picker's minimum).
    public static let touchRadiusRange: ClosedRange<Double> = SceneInputRanges.touchRadius
    /// The allowed highlight gain: 0.0 … 1.0 (`SceneInputRanges.highlightGain`).
    public static let highlightGainRange: ClosedRange<Double> = SceneInputRanges.highlightGain

    /// The picker's screen fallback radius, points (22 … 44).
    public let touchRadius: Double
    /// The emission added to the selected cell, beam or armed slot, as a factor of its role colour (0.0 … 1.0).
    public let highlightGain: Double

    /// Validated settings, checked in the order touchRadius, highlightGain with `SceneInputRanges.check` (finite and
    /// inside the range).
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``SpireInputError/setting(name:value:)`` for the first value refused in that order.
    public init(touchRadius: Double, highlightGain: Double) throws(SpireInputError) {
        guard SceneInputRanges.check(touchRadius, in: Self.touchRadiusRange) else {
            throw .setting(name: "touchRadius", value: touchRadius)
        }
        guard SceneInputRanges.check(highlightGain, in: Self.highlightGainRange) else {
            throw .setting(name: "highlightGain", value: highlightGain)
        }
        self.init(unchecked: touchRadius, highlightGain: highlightGain)
    }

    /// Settings without checks (only for constants known to be in range). Cost: O(1).
    private init(unchecked touchRadius: Double, highlightGain: Double) {
        self.touchRadius = touchRadius
        self.highlightGain = highlightGain
    }
}

/// The selected part: one cell or one beam (data-model.md §SpireSelection). Never persisted.
///
/// Range: `cell(c)` with c a cell of the level (0 … 35), `beam(b)` with b a beam of the level (0 … 11). Cost: O(1).
/// Deterministic.
public enum SpireSelection: Sendable, Equatable {
    /// Cell `index` (a plinth, a rock or a fixed spire).
    case cell(Int)
    /// Beam `index`.
    case beam(Int)
}

/// A carry in progress: where it started and the drop target under the finger now.
///
/// Range: `source` a `.tray(k)` or `.plinth(c)` source; `hover` nil (no target: a release sends nothing) or a drop
/// target. Cost: O(1). Deterministic.
public struct SpireCarry: Sendable, Equatable {
    /// The tray kind or plinth the disc comes from.
    public let source: SpireSource
    /// The drop target under the finger, or nil.
    public let hover: SpireDrop?

    /// A carry from `source` over `hover`; not checked. Cost: O(1).
    public init(source: SpireSource, hover: SpireDrop?) {
        self.source = source
        self.hover = hover
    }
}

/// One piece of feedback for the player: a visual cue or a spoken announcement.
///
/// Range: any `SpireCue` with the cell and tray kind it concerns (nil when none or outside the level), or a non-empty
/// announcement text from the fixed table (research D11). Cost: O(1). Deterministic.
public enum SpireFeedback: Sendable, Equatable {
    /// The cue of a refusal or a blocked input (`shakeSpire`, `lockSpire`, `flashTray`, `flashBudget` or `none`).
    case cue(SpireCue, cell: Int?, kind: Int?)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input to the controller produced (data-model.md §SpireInteractionOutput).
///
/// Range: `actions` holds 0 or 1 action (one action per gesture, tap or command); `selection`, `armed` and `carry` are
/// the controller's values after the input. Cost: O(feedback). Deterministic.
public struct SpireInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply, in order: 0 or 1.
    public var actions: [ColorAlchemySpiresAction]
    /// The selected cell or beam after the input, or nil.
    public var selection: SpireSelection?
    /// The armed tray kind after the input, or nil.
    public var armed: Int?
    /// The carry in progress after the input, or nil.
    public var carry: SpireCarry?
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool
    /// Cues and announcements, in order.
    public var feedback: [SpireFeedback]

    /// An output with the given fields. Cost: O(1). Deterministic.
    public init(actions: [ColorAlchemySpiresAction] = [], selection: SpireSelection? = nil, armed: Int? = nil,
                carry: SpireCarry? = nil, cameraChanged: Bool = false, feedback: [SpireFeedback] = []) {
        self.actions = actions
        self.selection = selection
        self.armed = armed
        self.carry = carry
        self.cameraChanged = cameraChanged
        self.feedback = feedback
    }
}

/// The pure touch, keyboard and accessibility controller of one Color Alchemy Spires level (see the file header).
///
/// Range: one level; snapshots of that level; 1 … 2 pointers (more are ignored by the shared flow). Cost: a touch-down
/// pays one pick (≤ 49 pickables), a carrying move at most one; every other event O(1) besides the shared flow.
/// Deterministic: equal input sequences give equal outputs on every platform.
public struct ColorAlchemySpiresInteraction: Sendable {
    /// The level played; cell, beam and kind indices and the pick ids refer to it. Never changes.
    ///
    /// Range: a validated level. Cost: O(1) to read. Deterministic.
    public let level: ColorAlchemySpiresLevel
    /// The validated settings.
    ///
    /// Range: see ``SpireInputSettings``. Cost: O(1) to read. Deterministic.
    public let settings: SpireInputSettings
    /// The level's fingerprint, kept so a snapshot or state check costs no hash.
    let levelFingerprint: String
    /// The bounding radius of the first snapshot: the drawing camera's near and far planes come from it.
    let framingRadius: Double
    /// The bounding centre of the first snapshot: the orbit's target.
    let framingCentre: Vec3
    /// The view aspect the orbit limits were framed for: `SphereFraming.adaptedAspect`'s value, or nil for an aspect
    /// of 1 or wider (the authored camera).
    var framedAspect: Double?

    /// The selected cell or beam, or nil.
    public internal(set) var selection: SpireSelection?
    /// The armed tray kind, or nil.
    public internal(set) var armed: Int?
    /// The carry in progress, if any.
    var carryValue: SpireCarry?

    /// The shared carry flow over tray kinds, plinths, cells and beams; it owns the orbit.
    var gesture: CarryGesture<SpireSource, SpireDrop>
    /// The touch-down snapshot of the gesture in progress (the first snapshot before any touch).
    var snapshot: SpireSceneSnapshot
    /// The pickables of ``snapshot``, built once per touch-down.
    var downPickables: [Pickable]
    /// The carryable source of the current touch-down (a tray kind with discs left or a plinth with discs), or nil.
    var downSource: SpireSource?
    /// The pointers down, so the end of a touch is known (the flow keeps its own list).
    var pointers: Set<Int> = []
    /// True when a snapshot or state of another level arrived during the current touch: it sends nothing more.
    var suppressed: Bool = false
    /// The picks made so far (internal; tests: R03-G05-06 T-033 counts one per touch-down and at most one per
    /// carrying move).
    var picks: Int = 0
    /// The tray counts of the last state of this level seen, for the disarm rule (the file header).
    var observedLeft: [Int]?
    /// The last state seen, for the texts and taps of outputs that come from `time(now:)`.
    var lastState: ColorAlchemySpiresState?
    /// The last tick seen, for an action that comes from `time(now:)`.
    var lastTick: Int = 0

    /// A controller at the first view with nothing selected, armed or carried (clarification 4: nothing is restored).
    /// The orbit limits are `SphereFraming.orbitLimits(centre:radius:aspect:)` of the snapshot's bounding sphere for
    /// the view's `aspect` (width ÷ height): for the default 1, or any aspect of 1 or wider, the authored limits; for a
    /// portrait view the authored distance grows so the board is in view (analysis A1).
    ///
    /// Range: `snapshot` should belong to `level` (another snapshot still works, but its parts only block); any aspect
    /// (not finite or not positive frames as 1). Cost: O(parts) plus one level fingerprint. Deterministic.
    public init(level: ColorAlchemySpiresLevel, snapshot: SpireSceneSnapshot,
                settings: SpireInputSettings = .standard, aspect: Double = 1) {
        self.level = level
        self.levelFingerprint = level.fingerprint
        self.settings = settings
        self.framingRadius = snapshot.boundsRadius
        self.framingCentre = snapshot.boundsCentre
        self.framedAspect = SphereFraming.adaptedAspect(aspect)
        self.snapshot = snapshot
        self.downPickables = ColorAlchemySpiresPicking.pickables(snapshot)
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                            radius: snapshot.boundsRadius, aspect: aspect)
        self.gesture = CarryGesture<SpireSource, SpireDrop>(orbit: BoundedOrbit(limits: limits))
    }

    /// The carry in progress (its source and the drop target under the finger), or nil.
    ///
    /// Range: nil or a tray or plinth source. Cost: O(1). Deterministic.
    public var carry: SpireCarry? { carryValue }

    /// The bounded camera orbit (yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r about the first snapshot's
    /// bounding sphere, or the portrait limits of the framed aspect).
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { gesture.orbit }

    /// The drawing and picking camera: `SphereFraming.camera(orbit:radius:)` of ``orbit`` with the first snapshot's
    /// bounding radius. At the authored view its target, yaw, pitch, distance and field of view equal
    /// `SphereFraming.authoredCamera(centre:radius:aspect:)`'s; only the near and far planes may differ.
    ///
    /// Range: always a valid camera. Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        SphereFraming.camera(orbit: gesture.orbit, radius: framingRadius)
    }

    /// The stacks to draw during a carry (research D4): `ColorAlchemySpiresField.apply` of the drop under the finger
    /// to `state.stacks` — `.place(cell: c, kind: k)` for a tray carry over cell c, `.lift(cell: c)` for a plinth
    /// carry over the tray — or nil with no carry, no drop target, a move the rules would refuse (a rock, a fixed
    /// spire, a full stack, no disc left), or a state of another level. The caller draws `previewStacks ??
    /// state.stacks`; a preview never reaches the play.
    ///
    /// Range: any state. Cost: O(cells · heights). Deterministic.
    public func previewStacks(_ state: ColorAlchemySpiresState) -> SpireStacks? {
        guard let carry = carryValue, let hover = carry.hover, consistent(state) else { return nil }
        switch (carry.source, hover) {
        case (.tray(let kind), .cell(let cell)):
            return ColorAlchemySpiresField.apply(.place(cell: cell, kind: kind), to: state.stacks, in: level)
        case (.plinth(let cell), .tray):
            return ColorAlchemySpiresField.apply(.lift(cell: cell), to: state.stacks, in: level)
        default:
            return nil
        }
    }

    /// Applies one pointer event (screen points, origin top left, in a `viewport` of w × h points) with the snapshot
    /// shown now, the play state and the caller's tick for any action.
    ///
    /// The first `began` of a touch keeps `snapshot` as the touch-down snapshot and picks on it with ``camera``;
    /// carrying moves pick their drop target on that same snapshot at the event's location and `viewport`, whatever
    /// `snapshot` later events carry. A snapshot or state of another level first clears the selection, the armed kind
    /// and the carry. A non-finite location or timestamp is ignored (nothing changes).
    ///
    /// Range: any event; `tick` ≥ 0 is expected (the rules refuse a stale one). Cost: O(1) plus the shared flow; a
    /// touch-down adds one pick, a carrying move at most one. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: SpireSceneSnapshot,
                                state: ColorAlchemySpiresState, tick: Int) -> SpireInteractionOutput {
        lastState = state
        lastTick = tick
        guard event.location.isFinite, event.timestamp.isFinite else { return output() }
        let usable: Bool = snapshot.levelFingerprint == levelFingerprint && consistent(state)
        if !usable {
            clearForeign()
        } else {
            observe(state)
        }
        if event.phase == .began, pointers.isEmpty {
            reframe(viewport: viewport)
            self.snapshot = snapshot
            downPickables = ColorAlchemySpiresPicking.pickables(snapshot)
            downSource = nil
        }
        if event.phase == .began { pointers.insert(event.id) }
        let view: OrbitCamera = camera
        let level: ColorAlchemySpiresLevel = self.level
        let radius: Double = settings.touchRadius
        let pickables: [Pickable] = downPickables
        let held: SpireSource? = downSource
        var picked: CarryTarget<SpireSource>? = nil
        var made: Int = 0
        var flow: CarryGesture<SpireSource, SpireDrop> = gesture
        let result: CarryGestureOutput<SpireSource, SpireDrop> = flow.handle(event, viewport: viewport, target: {
            () -> CarryTarget<SpireSource> in
            let target: CarryTarget<SpireSource> = Self.touchTarget(event.location, viewport: viewport,
                                                                    camera: view, pickables: pickables,
                                                                    level: level, state: state, radius: radius,
                                                                    usable: usable)
            picked = target
            made += 1
            return target
        }, dropTarget: { (point: Vec2) -> SpireDrop? in
            guard let source = held else { return nil }
            made += 1
            let pick: SpirePick = ColorAlchemySpiresPicking.pick(at: point, viewport: viewport, camera: view,
                                                                 pickables: pickables, level: level,
                                                                 touchRadius: radius)
            return ColorAlchemySpiresPicking.drop(pick, from: source)
        }, ended: Self.hasEnded(state.status))
        gesture = flow
        picks += made
        if let picked {
            if case .source(let source) = picked { downSource = source } else { downSource = nil }
        }
        if event.phase == .ended || event.phase == .cancelled { pointers.remove(event.id) }
        let out: SpireInteractionOutput = apply(result, state: state, tick: tick)
        if pointers.isEmpty {
            suppressed = false
            downSource = nil
        }
        return out
    }

    /// Advances the shared flow's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the
    /// same clock as the event timestamps; a tap recognized here acts with the last state and tick seen (the level's
    /// start before any). A non-finite time changes nothing.
    ///
    /// Range: any time. Cost: O(1) plus the shared flow. Deterministic.
    public mutating func time(now: Double) -> SpireInteractionOutput {
        guard now.isFinite else { return output() }
        let result: CarryGestureOutput<SpireSource, SpireDrop> = gesture.time(now: now)
        return apply(result, state: lastState ?? startState, tick: lastTick)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a carry ends with no
    /// action (its preview ends), a camera gesture stops where it is. The selection and the armed kind stay.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> SpireInteractionOutput {
        let result: CarryGestureOutput<SpireSource, SpireDrop> = gesture.cancel()
        var out: SpireInteractionOutput = apply(result, state: lastState ?? startState, tick: lastTick)
        carryValue = nil
        pointers = []
        suppressed = false
        downSource = nil
        out.actions = []
        out.carry = nil
        return out
    }

    /// Re-frames the orbit for the aspect of `viewport` (analysis A1), only between touches (a view calls it on
    /// layout; `handle` calls it on a touch-down with no other touch; with a pointer down it does nothing, so a resize
    /// during a gesture loses or doubles nothing): when the adapted aspect differs from the framed one, the limits
    /// become `SphereFraming.orbitLimits(centre:radius:aspect:)` of the new aspect; an orbit still at its authored
    /// view moves to the new first view, a moved orbit keeps its yaw, pitch and distance (clamped into the new
    /// ranges). The flow is rebuilt over the new orbit (`CarryGesture.orbit` is set only inside VisualCoreScenes). An
    /// aspect framed as before is a no-op. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {
        guard pointers.isEmpty, viewport.x.isFinite, viewport.y.isFinite, viewport.y > 0 else { return }
        let aspect: Double = viewport.x / viewport.y
        let adapted: Double? = SphereFraming.adaptedAspect(aspect)
        guard adapted != framedAspect else { return }
        let old: BoundedOrbit = gesture.orbit
        let atAuthored: Bool = old.yaw == old.limits.authoredYaw && old.pitch == old.limits.authoredPitch
            && old.distance == old.limits.authoredDistance
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: framingCentre, radius: framingRadius,
                                                            aspect: aspect)
        var orbit: BoundedOrbit = BoundedOrbit(limits: limits)
        if !atAuthored {
            orbit.orbit(dYaw: old.yaw - limits.authoredYaw, dPitch: old.pitch - limits.authoredPitch)
            orbit.setDistance(old.distance)
        }
        framedAspect = adapted
        gesture = CarryGesture<SpireSource, SpireDrop>(orbit: orbit)
    }

    // MARK: - Touch targets

    /// The shared flow's target of a touch-down at `location` (``ColorAlchemySpiresPicking/source(_:level:state:)``
    /// of the pick); a snapshot or state of another level turns every part into a blocker. Cost: one pick.
    /// Deterministic.
    static func touchTarget(_ location: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState, radius: Double,
                            usable: Bool) -> CarryTarget<SpireSource> {
        let pick: SpirePick = ColorAlchemySpiresPicking.pick(at: location, viewport: viewport, camera: camera,
                                                             pickables: pickables, level: level,
                                                             touchRadius: radius)
        if !usable {
            if case .none = pick { return .empty }
            return .blocker
        }
        return ColorAlchemySpiresPicking.source(pick, level: level, state: state)
    }

    // MARK: - Flow events

    /// Applies the shared flow's events in order to the selection, the armed kind, the carry, the actions and the
    /// feedback (the file header). Cost: O(events) plus a reading. Deterministic.
    mutating func apply(_ result: CarryGestureOutput<SpireSource, SpireDrop>, state: ColorAlchemySpiresState,
                        tick: Int) -> SpireInteractionOutput {
        var actions: [ColorAlchemySpiresAction] = []
        var feedback: [SpireFeedback] = []
        for event in result.events {
            switch event {
            case .select(let source):
                guard !suppressed else { continue }
                tap(source, state: state, tick: tick, actions: &actions, feedback: &feedback)
            case .hover(let target):
                guard !suppressed, let source = downSource else { continue }
                carryValue = SpireCarry(source: source, hover: target)
            case .drop(let source, let target):
                carryValue = nil
                guard !suppressed, actions.isEmpty else { continue }
                switch (source, target) {
                case (.tray(let kind), .cell(let cell)):
                    actions.append(.place(cell: cell, kind: kind, tick: tick))
                case (.plinth(let cell), .tray):
                    actions.append(.lift(cell: cell, tick: tick))
                default:
                    continue
                }
            case .blocked(let source):
                guard !suppressed else { continue }
                switch source {
                case .tray(let kind):
                    feedback += noneLeft(kind)
                case .cell(let cell), .plinth(let cell):
                    guard cell >= 0, cell < level.cells.count, level.cells[cell].kind == .fixed else { continue }
                    feedback.append(.cue(.lockSpire, cell: cell, kind: nil))
                    feedback.append(.announce(ColorAlchemySpiresInputMap.fixedText))
                case .beam:
                    continue
                }
            case .cancelCarry:
                carryValue = nil
            case .clearSelection:
                selection = nil
                armed = nil
            case .explain:
                guard !suppressed else { continue }
                feedback.append(.announce(ColorAlchemySpiresInputMap.levelEndedText(state.status)))
            }
        }
        return output(actions: actions, cameraChanged: result.cameraChanged, feedback: feedback)
    }

    /// The tap on `source` (research D3; the file header). Cost: O(1) plus a reading. Deterministic.
    mutating func tap(_ source: SpireSource, state: ColorAlchemySpiresState, tick: Int,
                      actions: inout [ColorAlchemySpiresAction], feedback: inout [SpireFeedback]) {
        switch source {
        case .tray(let kind):
            tapTray(kind, state: state, tick: tick, actions: &actions, feedback: &feedback)
        case .plinth(let cell), .cell(let cell):
            guard cell >= 0, cell < level.cells.count else { return }
            if let kind = armed {
                selection = .cell(cell)
                if Self.hasEnded(state.status) {
                    feedback.append(.announce(ColorAlchemySpiresInputMap.levelEndedText(state.status)))
                } else {
                    actions.append(.place(cell: cell, kind: kind, tick: tick))
                }
                return
            }
            selection = .cell(cell)
            feedback.append(.announce(ColorAlchemySpiresInputMap.cellReading(cell, level: level,
                                                                             stacks: shownStacks(state))))
        case .beam(let beam):
            guard beam >= 0, beam < level.beams.count else { return }
            selection = .beam(beam)
            feedback.append(.announce(ColorAlchemySpiresInputMap.beamReading(beam, level: level,
                                                                             stacks: shownStacks(state))))
        }
    }

    /// The tap on tray slot `kind` (research D3): an armed slot disarms; with plinth c selected whose top disc is of
    /// this kind, the lift of c (the level-ended text when solved or failed); a slot with none left flashes with its
    /// text; otherwise the kind is armed. Cost: O(1). Deterministic.
    mutating func tapTray(_ kind: Int, state: ColorAlchemySpiresState, tick: Int,
                          actions: inout [ColorAlchemySpiresAction], feedback: inout [SpireFeedback]) {
        guard kind >= 0, kind < level.tray.count else { return }
        if armed == kind {
            armed = nil
            return
        }
        let stacks: SpireStacks = shownStacks(state)
        if case .cell(let cell) = selection, level.isBuildable(cell), cell < stacks.cells.count,
           stacks.cells[cell].last == kind {
            if Self.hasEnded(state.status) {
                feedback.append(.announce(ColorAlchemySpiresInputMap.levelEndedText(state.status)))
            } else {
                actions.append(.lift(cell: cell, tick: tick))
            }
            return
        }
        guard kind < state.trayLeft.count, state.trayLeft[kind] > 0 else {
            feedback += noneLeft(kind)
            return
        }
        armed = kind
    }

    // MARK: - Helpers

    /// The feedback of an empty tray kind: cue `flashTray` with the kind, then "Kind k: none left". Cost: O(1).
    func noneLeft(_ kind: Int) -> [SpireFeedback] {
        let known: Int? = kind >= 0 && kind < level.tray.count ? kind : nil
        var out: [SpireFeedback] = [.cue(.flashTray, cell: nil, kind: known)]
        if let text = ColorAlchemySpiresInputMap.refusalText(.trayEmpty, cell: nil, kind: known, level: level) {
            out.append(.announce(text))
        }
        return out
    }

    /// Records the tray counts of `state` (of this level) and disarms the armed kind when its count fell from above 0
    /// to 0 since the last state seen (the file header). Cost: O(kinds). Deterministic.
    mutating func observe(_ state: ColorAlchemySpiresState) {
        guard consistent(state) else { return }
        if let kind = armed, let previous = observedLeft, kind >= 0, kind < previous.count,
           kind < state.trayLeft.count, previous[kind] > 0, state.trayLeft[kind] <= 0 {
            armed = nil
        }
        observedLeft = state.trayLeft
    }

    /// Clears what a snapshot or state of another level makes stale: the selection, the armed kind, the carry and the
    /// observed tray counts; a touch already down is suppressed and the flow made inert. Cost: O(1).
    mutating func clearForeign() {
        selection = nil
        armed = nil
        carryValue = nil
        observedLeft = nil
        if !pointers.isEmpty {
            suppressed = true
            downSource = nil
            gesture.makeInert()
        }
    }

    /// True when `state` belongs to this level: same fingerprint, one stack per cell and one count per tray kind.
    /// Cost: O(1).
    func consistent(_ state: ColorAlchemySpiresState) -> Bool {
        state.levelFingerprint == levelFingerprint && state.stacks.cells.count == level.cells.count
            && state.trayLeft.count == level.tray.count
    }

    /// The stacks shown: those of `state` when it belongs to the level, else the level's start stacks.
    /// Cost: O(cells · heights).
    func shownStacks(_ state: ColorAlchemySpiresState) -> SpireStacks {
        consistent(state) ? state.stacks : level.startStacks
    }

    /// The level's start state (no move spent, tick 0, playing), for outputs before any state was seen.
    /// Cost: O(cells · heights + kinds).
    var startState: ColorAlchemySpiresState {
        let stacks: SpireStacks = level.startStacks
        return ColorAlchemySpiresState(levelFingerprint: levelFingerprint, stacks: stacks,
                                       trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: stacks),
                                       movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// True for a solved or failed status (only undo, redo and restart remain).
    static func hasEnded(_ status: SpireStatus) -> Bool {
        switch status {
        case .solved, .failed: true
        case .playing, .blocked: false
        }
    }

    /// An output with the controller's current selection, armed kind and carry.
    func output(actions: [ColorAlchemySpiresAction] = [], cameraChanged: Bool = false,
                feedback: [SpireFeedback] = []) -> SpireInteractionOutput {
        SpireInteractionOutput(actions: actions, selection: selection, armed: armed, carry: carryValue,
                               cameraChanged: cameraChanged, feedback: feedback)
    }
}
