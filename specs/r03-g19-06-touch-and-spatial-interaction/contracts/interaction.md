# Contract: R03-G19-06 — Pendulum Timeglass interaction

The Swift and GLSL boundary of [plan.md](../plan.md). Types are explained in [data-model.md](../data-model.md), the
shared pieces in [shared.md](shared.md). Everything here is new unless marked "exists". The controller, picking, map
and settings signatures were type-checked as stubs on 2026-12-27 against compiled modules of the package (Swift 6);
the documentation comments, the iOS surface and the shader surface were not. No repository target was built.

**Corrected at checklist, 2026-12-27**: F1 and F2 (a command uses the shared `endForCommand()`), F3 (end of a scrub), F6
(another level in the drawing), F7 (locked pendulum after the end), F17 (refused cut, tick of a field tap), F20 (gain
0.2). Each statement is corrected in place. **At tasks, 2026-12-27**: K1 and K2 (§Needed), K3 (draw order).
**At analyze, 2026-12-27**: A1 (tables and draw order), A3 (element ids), A4 (another level), A5 (`show`).

## PendulumTimeglassScene (pure)

```swift
/// A part of the picture a touch can name.
public enum TimeglassControl: Sendable, Hashable {
    /// A sector of a dial, the badge of a dial, a whole pendulum.
    case slot(pendulum: Int, slot: Int), badge(Int), pendulum(Int)
    /// One echo, one mark, the bed of echoes.
    case echo(pendulum: Int, tick: Int), mark(Int), time
}
/// What a touch-down hit: a control with the world point, a part without a name, or nothing.
public enum TimeglassPick: Sendable, Equatable { case control(TimeglassControl, point: Vec3), blocker, none }

/// The selected pendulum and its chosen slot.
public struct TimeglassSelection: Sendable, Equatable {
    public let pendulum: Int
    public let slot: Int
    public init(pendulum: Int, slot: Int)
}
/// One piece of feedback: a cue of the rules or a text.
public enum TimeglassFeedback: Sendable, Equatable { case cue(ActionRejected.Cue), announce(String) }
/// What the input view hands over with every input: the play and the present the picture shows.
public struct TimeglassInputState: Sendable, Equatable {
    public let play: PendulumTimeglassPlay
    public let present: TimeglassPresent
    public init(play: PendulumTimeglassPlay, present: TimeglassPresent)
}

/// The tag of the shared settings and error of R03-G17-06 (lift L3); the reason code is "r3-g19.input".
public enum TimeglassInputGame: TwistInputGame {
    public static var inputReasonCode: String { get }
}
/// A refused setting (the shared error).
public typealias TimeglassInputError = TwistInputError<TimeglassInputGame>
/// The checked settings of the input (data-model.md §Settings).
public struct TimeglassInputSettings: Sendable, Equatable {
    /// 24, 22, 0.2, 0.8, 6, 10.
    public static let standard: TimeglassInputSettings
    /// Step travel, touch radius and highlight gain (the shared settings).
    public let twist: TwistInputSettings<TimeglassInputGame>
    public let contrastGain: Double
    public let turnRest: Int, cutGap: Int
    /// The gain of the selection: `contrastGain` under Increase Contrast, else `highlightGain`.
    public func gain(increaseContrast: Bool) -> Double
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double, contrastGain: Double, turnRest: Int,
                cutGap: Int) throws(TimeglassInputError)
}

/// What one input produced; at most one action.
public struct TimeglassInteractionOutput: Sendable, Equatable {
    public var actions: [PendulumTimeglassAction]
    public var selection: TimeglassSelection?
    /// The scrub in progress, or nil.
    public var pending: TickScrub?
    /// The tick the picture shall show.
    public var wantedTick: Int
    public var cameraChanged: Bool
    public var feedback: [TimeglassFeedback]
    public init(actions: [PendulumTimeglassAction] = [], selection: TimeglassSelection? = nil,
                pending: TickScrub? = nil, wantedTick: Int = 0, cameraChanged: Bool = false,
                feedback: [TimeglassFeedback] = [])
}
extension TimeglassInteractionOutput: TwistTouchOutput {}

/// The closed set of commands of keys, strip and accessibility.
public enum TimeglassKeyCommand: Sendable, Equatable {
    case nextPendulum, previousPendulum, moveSlot(Int), toggleChosen, toggleSlot(Int)
    case moveTick(Int), firstTick, lastTick, clearSelection, undo, redo, restart, check, resetView
}

/// The pickables of a drawn snapshot and the meaning of a hit.
public enum PendulumTimeglassPicking {
    /// The first ids of slots (8 k + s), badges, pendulums, marks and echoes (128 k + t).
    public static let slotBase: Int, badgeBase: Int, pendulumBase: Int, markBase: Int, echoBase: Int
    /// The ids of the time field and of a merged part without names.
    public static let timeID: Int, blockerID: Int
    /// The pickables in id order, pendulums at `present`.
    public static func pickables(_ snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel,
                                 present: TimeglassPresent) -> [Pickable]
    /// The accessibility frames: the box of each pendulum at `present`, id `pendulumBase` + k, and the time field, id
    /// `timeID`; the same ids as `PendulumTimeglassInputMap.controls` (A3).
    public static func elementPickables(_ snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel,
                                        present: TimeglassPresent) -> [Pickable]
    /// The part under a touch; field and blocker never win the 22-point fallback.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PendulumTimeglassLevel, touchRadius: Double) -> TimeglassPick
    /// The shared flow's target of a pick: field and echoes scrub, the rest is selected.
    public static func target(_ pick: TimeglassPick, level: PendulumTimeglassLevel) -> TwistTarget<TimeglassControl>
}

/// The pure touch, key and accessibility controller of one level.
public struct PendulumTimeglassInteraction: Sendable {
    public let level: PendulumTimeglassLevel
    public let settings: TimeglassInputSettings
    public internal(set) var selection: TimeglassSelection? { get }
    public internal(set) var wantedTick: Int { get }
    /// The scrub in progress, or nil.
    public private(set) var pending: TickScrub? { get }
    public var session: TwistControlSession<TimeglassControl>
    public var lastState: PendulumTimeglassPlay?
    public var lastTick: Int
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    /// False while the camera is nearer than the first view of the window: the caller then asks for cuts only.
    public var allowsSteps: Bool { get }
    /// Nothing selected, the wanted tick at `focusTick` of the play's schedule, the authored view.
    public init(level: PendulumTimeglassLevel, snapshot: TimeglassSceneSnapshot, play: PendulumTimeglassPlay,
                settings: TimeglassInputSettings = .standard, aspect: Double = 1)
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: TimeglassSceneSnapshot,
                                state: TimeglassInputState, tick: Int) -> TimeglassInteractionOutput
    public mutating func time(now: Double) -> TimeglassInteractionOutput
    public mutating func cancel() -> TimeglassInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: TimeglassKeyCommand, state: TimeglassInputState,
                                 tick: Int) -> TimeglassInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: TimeglassInputState,
                                       tick: Int) -> TimeglassInteractionOutput
    /// The feedback after an accepted action; a contact found by Check becomes the wanted tick.
    public mutating func accepted(_ action: PendulumTimeglassAction,
                                  play: PendulumTimeglassPlay) -> [TimeglassFeedback]
    /// The cue and text of a refusal; nothing changes and nothing is retried.
    public func rejected(_ rejection: ActionRejected, action: PendulumTimeglassAction,
                         play: PendulumTimeglassPlay) -> [TimeglassFeedback]
    // The witnesses of TwistTouchHandling:
    public mutating func apply(_ result: TwistGestureOutput<TimeglassControl>, state: PendulumTimeglassPlay?,
                               tick: Int) -> TimeglassInteractionOutput
    public mutating func clearTouchSelection()
    public func twistIdleOutput() -> TimeglassInteractionOutput
}
extension PendulumTimeglassInteraction: TwistTouchHandling {}

/// One button of the strip, before it becomes a view.
public struct TimeglassStripSlot: Sendable, Equatable {
    public let slot: Int
    public let isHeld: Bool, isNext: Bool, isChosen: Bool
}
/// The strip of the selected pendulum.
public struct TimeglassStrip: Sendable, Equatable {
    /// "Pendulum k", with ", locked" for a locked one.
    public let title: String
    public let slots: [TimeglassStripSlot]
    /// Whether an earlier and a later tick exist.
    public let hasEarlier: Bool, hasLater: Bool
}

/// The key table, the accessibility controls, the strip's content and every text.
public enum PendulumTimeglassInputMap {
    public static let history: SceneHistoryCommandMap<TimeglassKeyCommand>
    public static let bindings: [SceneKeyBinding<TimeglassKeyCommand>]
    /// "Select a pendulum first" and "No schedule synchronizes this machine".
    public static let selectPendulumFirst: String, impossibleText: String
    /// One control per pendulum, id `pendulumBase` + k, then the time control, id `timeID` (A3).
    public static func controls(level: PendulumTimeglassLevel, play: PendulumTimeglassPlay,
                                selection: TimeglassSelection?, wantedTick: Int) -> [ObjectControl]
    /// The strip; nil with nothing selected.
    public static func strip(level: PendulumTimeglassLevel, play: PendulumTimeglassPlay,
                             selection: TimeglassSelection?, wantedTick: Int) -> TimeglassStrip?
    public static func pendulumLabel(_ pendulum: Int) -> String
    public static func pendulumValue(_ pendulum: Int, level: PendulumTimeglassLevel,
                                     schedule: TimeglassSchedule) -> String
    public static func timeValue(_ tick: Int, level: PendulumTimeglassLevel, schedule: TimeglassSchedule) -> String
    /// "Slot s held" or "Slot s free".
    public static func slotText(_ slot: Int, held: Bool) -> String
    /// "Hold or free slot s", the name of the element's action.
    public static func toggleAction(_ slot: Int) -> String
    public static func lockedText(_ pendulum: Int) -> String
    public static func refusalText(_ reason: ActionRejected.Reason, action: PendulumTimeglassAction?,
                                   play: PendulumTimeglassPlay) -> String?
    public static func commitText(_ outcome: PendulumTimeglassPlay.Outcome, level: PendulumTimeglassLevel,
                                  schedule: TimeglassSchedule) -> String?
}

/// Everything of the picture but its tick; the content of the pacer's states.
public struct TimeglassPictureContent: Sendable, Equatable {
    public let levelID: String
    public let schedule: TimeglassSchedule
    public let selection: TimeglassSelection?
    public let gain: Double
    public init(levelID: String, schedule: TimeglassSchedule, selection: TimeglassSelection?, gain: Double)
}

extension TimeglassShading {
    /// The share of the highlight on the selected dial outside the chosen slot, 0.5.
    public static let dialShare: Double
    // linear(…, highlight: Double = 0) and color(…, highlight: Double = 0): 0 is the R03-G19-05 path bit for bit.
    /// The colour the highlight adds to a class: sand, brass, steel or the pendulum's own colour.
    public static func highlightRole(_ partClass: TimeglassPartClass, colour: SIMD3<Double>) -> SIMD3<Double>
}
```

### Needed from other gates

- R03-G17-06, in HEAD since `40a437737` (K2): `TwistInputSettings`, `TwistInputError`, `TwistInputGame` (L3),
  `Pickable.coded(_:count:scale:firstID:)` (L4) and `TwistControlSession.endForCommand()` (L5). `Pickable.coded` cuts
  dials and marks by code; echoes are cut by `TimeglassPartCodes.echoTick(z:)` in this game's own file.
- R03-G18-06, in HEAD since `ba0c2c24f`; its reference rows must still be green before this window opens (K1):
  `DrawnStatePacer` (L1) under `TickPacer`, and `SceneAnnouncements.finished` (L3) for the texts of a solved play.
- This gate's own VisualCore window: `TickScrub` in the controller and its output, `TickPacer` in `show`,
  `PuzzleSlotStrip` in the wrapper.

### Rules of the controller

- `handle` picks once, on the first `began` of a touch. It passes **`ended: false`** to `handleTwistTouch` always: the
  flow turns a drag that starts on a control into `.explain` when `ended` is true, and a scrub must work after the end
  (US2, scenario 4).
- `.select` that starts a scrub (`startsTwist(at:)`) changes neither selection nor text. `.pending(c, n)` calls
  `session.pend(c, steps: n)`, which marks the session as twisting, and moves the `TickScrub`, made at the first one
  from the wanted tick. `.commit` keeps the tick and reads it; `.discardPending` returns to `start`. None of them makes
  an action.
- **A scrub ends with the touch.** A release at 0 steps gives `.pending(c, 0)` and no `.commit`. So after the events of
  every input, when no pointer is down, `pending` becomes nil and the wanted tick stays. At 0 steps nothing is
  announced.
- A tap: slot → pendulum and slot; badge, pendulum, mark → pendulum, keeping the chosen slot when it was selected
  already, else slot 0; echo → pendulum and tick; time → the tick of the hit point,
  `TimeglassPartCodes.echoTick(z:)` clamped to 0 … H. `.select(.time)` carries no point, so that tick is computed at
  the touch-down, from the pick made after the reframe, and kept until the touch ends.
- **A command ends the touch first.** `command` and `accessibility` begin with one private step:
  1. `session.endForCommand()` (L5): the flow is inert until every pointer lifts, and its pending count is discarded;
  2. a `pending` scrub sets the wanted tick back to its `start` and becomes nil;
  3. when a pointer is down, a flag is set. While it is set, `apply` drops every event of the flow. The next `began`
     with no pointer down clears it.

  Then the command runs from the restored tick. The flag is this game's own: L5 leaves a press on empty space alone by
  design, and its late tap would clear a selection the command just made. `session.suppressed` cannot serve, because
  only the session sets it. A tap acts at its lift, so without a pointer down there is nothing to end.
  An orbit or a pinch that has begun may go on (`makeInert()` leaves both); it moves only the camera.
- **Announcements.** Every command that selects (`nextPendulum`, `previousPendulum`, activate) gives the same
  `.announce` as a tap on that pendulum. `moveSlot` announces the slot, a tick command the reading of the tick.
- **Accessibility actions**, by element id: pendulum k is `pendulumBase` + k, the time element `timeID`. `controls` and
  `elementPickables` use the same ids; a control without a frame of its id would be hidden. Any other id changes
  nothing (A3).

  | Action | Pendulum k | Time |
  |---|---|---|
  | activate | select k as a tap does, announce; no action sent | announce the shown tick again |
  | increment, decrement | select k first when it is not (slot 0), then move the slot | move the tick by one |
  | "Hold or free slot s" | select k, then `toggleSlot(s)` | — |
  | history names | the command | — |

  An element shows the chosen slot of the selected pendulum, slot 0 for the others. Focus alone selects nothing
  (`selectsOnFocus` stays false). "Reset view" is the container's custom action (`SceneAccessibility.resetViewID`),
  offered while the orbit is moved, never an element. An object that is hidden or outside the view gives no element
  (`SceneElement.isHidden`) until the camera brings it back.
- `toggleChosen` and `toggleSlot(s)` send one `.toggle` for the selected pendulum. On a locked one they send nothing and
  give `.cue(.lockPendulum)` and the lock text, but only while the play is open. Without a selection
  they send nothing and announce `selectPendulumFirst`; `moveSlot` does the same.
- After the end of the play a toggle is still sent, for a locked pendulum too; the rules check the end first and refuse
  it (`levelEnded`), so the text has one source.
- **Another level** (A4). `level` never changes in a controller. The input view makes a new one for another level:
  nothing selected, no scrub, the tick at `focusTick` of the new play. If a snapshot or play of another level reaches a
  controller all the same, its selection is cleared, a scrub goes back to its start and ends, the tick stays a tick of
  its own level, no action is sent, and every part only blocks.

## PendulumTimeglassExperience (iOS)

```swift
/// The input view; the body is `SceneInteractionView`'s.
@MainActor public final class PendulumTimeglassInputView: SceneInteractionView<PendulumTimeglassInteraction> {
    public let settings: TimeglassInputSettings
    public var interaction: PendulumTimeglassInteraction? { get }
    public private(set) var level: PendulumTimeglassLevel?
    public init(settings: TimeglassInputSettings = .standard)
    /// Hands over the level, the drawn snapshot and present and the play; another level starts a new interaction.
    public func update(level: PendulumTimeglassLevel, snapshot: TimeglassSceneSnapshot, present: TimeglassPresent,
                       play: PendulumTimeglassPlay, tick: Int? = nil)
    public override func elementModel() -> [SceneElement]
    public nonisolated static func title(_ command: TimeglassKeyCommand) -> String
}
extension PendulumTimeglassInteraction: SceneInteractionDriving { /* Snapshot, State = TimeglassInputState, … */ }
extension PendulumTimeglassInteraction: TwistSelectionState {}
extension TimeglassInteractionOutput: TwistSelectionOutput {}

/// The strip of the selected pendulum over the shared `PuzzleSlotStrip`, with name, "Earlier" and "Later" below.
public struct PendulumTimeglassSlotStrip: View {
    public init(strip: TimeglassStrip, identifier: String, increaseContrast: Bool,
                perform: @escaping (TimeglassKeyCommand) -> Void)
    public var body: some View { get }
}

// Members of PendulumTimeglassLitDrawing (exists):
    /// The camera of every frame; nil is `PendulumTimeglassSceneCompiler.camera` of the drawn snapshot.
    public var camera: OrbitCamera?
    /// The present the last accepted request asked for (picking reads it).
    public var drawnPresent: TimeglassPresent { get }
    /// The snapshot being drawn (picking reads it).
    public var drawnSnapshot: TimeglassSceneSnapshot { get }
    /// Highlights the dial of a pendulum, its chosen slot, its bob and its tag; nil or a gain of 0 highlights nothing.
    public func setHighlight(_ selection: TimeglassSelection?, gain: Double)
    /// Does what a pacer answered: nothing, `update` with `setHighlight`, or `setTransition`. A cut whose `update` is
    /// refused leaves the highlight too. A cut to another level changes nothing: this drawing has one level. A step
    /// names no level, so the caller never passes one to the drawing of another level (A5).
    public func show(_ picture: TickPicture<TimeglassPictureContent>)
```

It also answers what every `SceneInteractionView` asks of its game: `keyBindings`, `keyTitle(_:)` and
`resetViewCommand` (the command behind the container's "Reset view" action).

- `perform` of the strip goes to `SceneInteractionView.perform(_:)` (exists), so strip, keys and touch share one path.
- The caller makes the wanted state from the play's schedule, the controller's `wantedTick` and `selection` and the
  gain, asks the pacer once per frame, and passes the answer to `show`. The step length is
  `look.transitionLength(variety:)`, or 0 under Reduce Motion, as soon as `fallbackReason` is set, and while
  `allowsSteps` is false (corrected at implement, 2026-12-27). While the pacer has not yet answered the cut to a new
  level, the wanted state is made from the new play: its level id and schedule, no selection, its `focusTick`. The old
  controller knows none of these (A4).
- **Another level.** `PendulumTimeglassLitDrawing` holds one level and draws in its `init`. So the caller makes the new
  drawing on the frame on which the pacer answers the cut to that level, not earlier, and in the same frame gives level,
  snapshot, present and play to the input view. Until then the old drawing and the old values stay in use. The pacer
  lives on. This is a duty of R03-G19-10; here `PendulumTimeglassPacingTests` proves the pacer's half.
- The flat fallback draws no highlight and no step, but takes the camera (`PendulumTimeglassGeometryDrawing` gains the
  same `camera` property): otherwise a fallback after an orbit would show another view than the picker uses. This
  follows ruling O2 of R03-G17-06.

### Shader surface

- Two more program classes, internal constants of `PendulumTimeglassShaders`: `dialHighlightProgram` 8 (`PT_PROGRAM` 2)
  and `pendulumHighlightProgram` 9 (`PT_PROGRAM` 4), both with `#define PT_HIGHLIGHT` after `PT_PROGRAM`. The public
  `TimeglassProgram` keeps its eight cases. Class 9 uses the deforming vertex text of class 4.
- **Draw order** (K3, corrected by A1, 2026-12-27): a new constant `drawOrder` is 7, 0, 2, 8, 3, 1, 4, 9, 5, 6; each
  variant follows its base class, and `drawLit` passes `drawOrder`. **`programOrder`, `partPrograms` and `table` stay
  as they are**: `testShaderDigestsArePrinted` of R03-G19-05 asserts that they hold exactly the eight recorded
  programs. The two variants stand in a table of their own, `variantTable`, and `programSource(classIndex:)` looks in
  both; every other class keeps the `#error` program. `LitPartDrawing.draw` does not draw a class that is missing in the
  order, so without this line the selected dial and pendulum would vanish. Every part is opaque and depth tested, and
  with nothing selected no part has class 8 or 9, so the recorded picture cannot change.
- Only their texts hold `#include "vc/highlight.glsl"`, `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh`
  (`HighlightUniforms`, exists). The texts of classes 0 … 7 stay byte-identical: the added lines are Swift
  interpolations that are empty for them, not `#ifdef` blocks inside the shared text.
- s = `vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, code)`. In class 8
  s = max(s, 0.5 · min(u_highlight, 1)), because only the selected dial is drawn in it.
- After the class cap: `vc_capLuminance(colour + role · s, max(cap, 0.40))`, the order R03-G16-06 found necessary (D6).
- Codes: dial k s … s; pendulum k 1 … 3 (rod, bob and tag; the shadow stays unlit).
  An uncoded part is highlighted whole (`wholePart`).
- Uniform vectors, predicted by the counting rule of `TimeglassUniformCountScene`: 22 and 19 (19 and 16 today plus three
  floats). Limit 32.
