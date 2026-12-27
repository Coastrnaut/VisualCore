# Contract: R03-G20-06 — Time-Lock Labyrinth interaction

The Swift and GLSL boundary of [plan.md](../plan.md). Types are explained in [data-model.md](../data-model.md).
Everything here is new unless marked "exists". This gate writes no shared code. The Swift blocks were checked with
`swiftc -parse` only (2026-12-27): syntax, not types. No target was built.

## Needed from earlier gates

| Piece | Gate | In the sources on 2026-12-27 |
|---|---|---|
| `TwistInputSettings`, `TwistInputError`, `TwistInputGame` | R03-G17-06, L3 | yes |
| `Pickable.coded(_:count:scale:firstID:)`, `Mesh.mergedOrFirst(_:)` | R03-G17-06, L4 | yes |
| `TwistControlSession.endForCommand()` | R03-G17-06, L5 | yes |
| `DrawnStatePacer`, `SceneAnnouncements.finished` | R03-G18-06, L1 and L3 | yes, commit `ba0c2c24f` |
| `TickPacer` with `TickState` and `TickPicture`, `TickScrub`, `PuzzleSlotStrip` with `PuzzleSlot` | R03-G19-06 | yes, commit `23e16e274` |
| `TickScrubSession` | R03-G19-06, shared contract §4 | yes, commit `7ba6db2d7` |
| `PuzzleTimeStrip` | R03-G19-06, shared contract §5 | yes, commit `7ba6db2d7` |

### What is used of the last two

- `TickScrubSession(tick:last:)` cannot fail: a `last` below 0 counts as 0. The controller holds one, called `scrub`.
  `touchBegan()` at a `began` with no pointer down; `move(to:)` for `.pending` and `.commit`; `keep()` after a commit
  and when no pointer is down any more; `discard()` for `.discardPending`, a cancel and input of another level;
  `endForCommand(isTouched:)` at the start of a command; `show(_:)` for every other change of the wanted tick.
- `show(_:)` ends a scrub where it is, so a command calls `endForCommand(isTouched:)` before it.
- `PuzzleTimeStrip(title:slots:hasEarlier:hasLater:identifier:isOutlined:toggle:moveTick:)` shows the row with
  "Earlier" and "Later" also with a nil title and no slots: the state without a selection.

Their contracts: `specs/r03-g17-06-…/contracts/shared.md`, `specs/r03-g18-06-…/contracts/shared.md`,
`specs/r03-g19-06-…/contracts/shared.md`. If a piece still changes, this gate follows the code.
`CarrySession` is not used: nothing is carried from one place to another here.

## TimeLockLabyrinthScene (pure)

```swift
/// A part of the picture a touch can name.
public enum LabyrinthControl: Sendable, Hashable {
    /// A sector of a dial; a gate by its hub, door frame or drawn pane.
    case slot(gate: Int, slot: Int), gate(Int)
    /// The echo of body `body` (0 the traveler, 1 + j sentinel j) at `tick`, or the cursor rail.
    case echo(body: Int, tick: Int), rail
    /// The traveler; sentinel j with its tag.
    case traveler, sentinel(Int)
}
/// What a touch-down hit: a control, a part without a name (another level's scene), or nothing.
public enum LabyrinthPick: Sendable, Equatable { case control(LabyrinthControl), blocker, none }

/// The selected gate and its chosen slot.
public struct LabyrinthSelection: Sendable, Equatable {
    public let gate: Int
    public let slot: Int
    public init(gate: Int, slot: Int)
}
/// One piece of feedback: a cue of the rules or a text.
public enum LabyrinthFeedback: Sendable, Equatable { case cue(ActionRejected.Cue), announce(String) }
/// What the input view hands over with every input: the play and the present the picture shows.
public struct LabyrinthInputState: Sendable, Equatable {
    public let play: TimeLockLabyrinthPlay
    public let present: LabyrinthPresent
    public init(play: TimeLockLabyrinthPlay, present: LabyrinthPresent)
}

/// The tag of the shared settings and error; the reason code is "r3-g20.input".
public enum LabyrinthInputGame: TwistInputGame {
    public static var inputReasonCode: String { get }
}
/// A refused setting (the shared error).
public typealias LabyrinthInputError = TwistInputError<LabyrinthInputGame>
/// The checked settings of the input (data-model.md §Settings).
public struct LabyrinthInputSettings: Sendable, Equatable {
    /// 24, 22, 0.16, 0.8, 16, 16.
    public static let standard: LabyrinthInputSettings
    /// Step travel, touch radius and highlight gain (the shared settings).
    public let twist: TwistInputSettings<LabyrinthInputGame>
    public let contrastGain: Double
    public let turnRest: Int, cutGap: Int
    /// The gain of the selection: `contrastGain` under Increase Contrast, else `highlightGain`.
    public func gain(increaseContrast: Bool) -> Double
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double, contrastGain: Double, turnRest: Int,
                cutGap: Int) throws(LabyrinthInputError)
}

/// The step length of one level: 0 (every change is a cut) or at least the length of the standard look.
public struct LabyrinthStepLength: Sendable, Equatable {
    /// The frames of one step.
    public let frames: Int
    /// The length `look` gives for `variety`.
    /// - Throws: `setting(name: "stepLength", value:)` for 1 … floor − 1, the floor being
    ///   `LabyrinthLookTable.standard.looks[0].transitionLength(variety:)`, 16 … 20.
    public init(look: LabyrinthLook, variety: LabyrinthVariety) throws(LabyrinthInputError)
    /// The same check for a given count of frames.
    public init(frames: Int, variety: LabyrinthVariety) throws(LabyrinthInputError)
}
/// Everything of the picture but its tick; the content of the pacer's states.
public struct LabyrinthPictureContent: Sendable, Equatable {
    public let levelID: String
    public let patterns: LabyrinthPatterns
    public let selection: LabyrinthSelection?
    public let gain: Double
    public let stepLength: LabyrinthStepLength
    /// Without a selection `gain` is stored as 0: nothing is drawn with it, so it must not cause a cut.
    public init(levelID: String, patterns: LabyrinthPatterns, selection: LabyrinthSelection?, gain: Double,
                stepLength: LabyrinthStepLength)
}
/// The game's only door to the shared `TickPacer`: it takes the step length from the wanted content.
public struct LabyrinthPicturePacer: Sendable, Equatable {
    /// The content at rest or at the end of the running step; nil before the first frame.
    public var shown: TickState<LabyrinthPictureContent>? { get }
    /// A pacer with the rest and the gap of `settings`.
    public init(settings: LabyrinthInputSettings = .standard)
    /// The picture of frame `frame`. With `reduceMotion` every change is a cut (step length 0). The caller passes true
    /// under Reduce Motion, as soon as the drawing reports a `fallbackReason`, and while the controller's `allowsSteps`
    /// is false (the camera is nearer than the first view).
    public mutating func picture(at frame: Int, wanted: TickState<LabyrinthPictureContent>,
                                 reduceMotion: Bool) -> TickPicture<LabyrinthPictureContent>
}

/// What one input produced; at most one action.
public struct LabyrinthInteractionOutput: Sendable, Equatable {
    public var actions: [TimeLockLabyrinthAction]
    public var selection: LabyrinthSelection?
    /// The scrub in progress, or nil.
    public var pending: TickScrub?
    /// The tick the picture shall show.
    public var wantedTick: Int
    public var cameraChanged: Bool
    public var feedback: [LabyrinthFeedback]
    public init(actions: [TimeLockLabyrinthAction] = [], selection: LabyrinthSelection? = nil,
                pending: TickScrub? = nil, wantedTick: Int = 0, cameraChanged: Bool = false,
                feedback: [LabyrinthFeedback] = [])
}
extension LabyrinthInteractionOutput: TwistTouchOutput {}

/// The closed set of commands of keys, strip and accessibility.
public enum LabyrinthKeyCommand: Sendable, Equatable {
    case nextGate, previousGate, moveSlot(Int), toggleChosen, toggleSlot(Int)
    case moveTick(Int), firstTick, lastTick, clearSelection, undo, redo, restart, check, resetView
}

/// The pickables of a drawn snapshot and the meaning of a hit.
public enum TimeLockLabyrinthPicking {
    /// The first ids of slots and hubs (16 k + code), door frames, panes, echo fields (one per body) and sentinels.
    public static let dialBase: Int, frameBase: Int, paneBase: Int, echoBase: Int, sentinelBase: Int
    public static let travelerID: Int, railID: Int, blockerID: Int
    /// The parts that never move: dials by code, door frames, echo fields.
    public static func restingPickables(_ snapshot: LabyrinthSceneSnapshot,
                                        level: TimeLockLabyrinthLevel) -> [Pickable]
    /// All pickables in id order: the resting ones and, at `states`, panes, traveler, sentinels and rail.
    public static func pickables(resting: [Pickable], snapshot: LabyrinthSceneSnapshot,
                                 upper: LabyrinthSceneSnapshot?, level: TimeLockLabyrinthLevel,
                                 states: LabyrinthStateUniforms) -> [Pickable]
    /// The accessibility frames: one pickable per gate (frame, drawn pane, dial) and Time (echo fields, rail). They
    /// carry the element ids: gate k is k, Time is 16. The shared view joins frame and control by them.
    public static func elementPickables(_ pickables: [Pickable], level: TimeLockLabyrinthLevel) -> [Pickable]
    /// The meaning of a hit: the id gives the part, and for an echo field the height of `point` gives the tick.
    public static func control(id: Int, point: Vec3, level: TimeLockLabyrinthLevel) -> LabyrinthControl?
    /// The part under a touch: the nearest surface, else the nearest piece within `touchRadius`.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: TimeLockLabyrinthLevel, touchRadius: Double) -> LabyrinthPick
    /// The shared flow's target of a pick: echoes and rail scrub (limit H), the rest is selectable.
    public static func target(_ pick: LabyrinthPick, level: TimeLockLabyrinthLevel) -> TwistTarget<LabyrinthControl>
}

/// The quarter turn of a scrub's touches: screen up becomes the flow's +x.
public struct ScrubTurn: Sendable, Equatable {
    /// The touch-down the touches are turned about; nil: they pass unchanged.
    public private(set) var pivot: Vec2? { get }
    public init()
    /// Starts turning about `down`; called from the target closure of a scrub's touch-down only.
    public mutating func begin(at down: Vec2)
    /// Ends it; the next touch passes unchanged.
    public mutating func end()
    /// `p` turned: (pivot.x − (p.y − pivot.y), pivot.y + (p.x − pivot.x)), or `p` with no pivot.
    public func turned(_ p: Vec2) -> Vec2
}

/// The pure touch, key and accessibility controller of one level.
public struct TimeLockLabyrinthInteraction: Sendable {
    public let level: TimeLockLabyrinthLevel
    public let settings: LabyrinthInputSettings
    public internal(set) var selection: LabyrinthSelection? { get }
    /// The wanted tick and the scrub in progress, both read from the shared `TickScrubSession` (exists).
    public var wantedTick: Int { get }
    public var pending: TickScrub? { get }
    public var session: TwistControlSession<LabyrinthControl>
    public var lastState: TimeLockLabyrinthPlay?
    public var lastTick: Int
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    /// False while the camera is nearer than the first view of the window: the caller then asks for cuts only.
    public var allowsSteps: Bool { get }
    /// Nothing selected, the wanted tick at `focusTick` of the play's patterns, the authored view.
    public init(level: TimeLockLabyrinthLevel, snapshot: LabyrinthSceneSnapshot, play: TimeLockLabyrinthPlay,
                settings: LabyrinthInputSettings = .standard, aspect: Double = 1)
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: LabyrinthDrawnScene,
                                state: LabyrinthInputState, tick: Int) -> LabyrinthInteractionOutput
    public mutating func time(now: Double) -> LabyrinthInteractionOutput
    public mutating func cancel() -> LabyrinthInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: LabyrinthKeyCommand, state: LabyrinthInputState,
                                 tick: Int) -> LabyrinthInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: LabyrinthInputState,
                                       tick: Int) -> LabyrinthInteractionOutput
    /// The feedback after an accepted action; the contact found by Check becomes the wanted tick.
    public mutating func accepted(_ action: TimeLockLabyrinthAction, before: LabyrinthPatterns,
                                  play: TimeLockLabyrinthPlay) -> [LabyrinthFeedback]
    /// The cue and text of a refusal; nothing changes and nothing is retried.
    public func rejected(_ rejection: ActionRejected, action: TimeLockLabyrinthAction,
                         play: TimeLockLabyrinthPlay) -> [LabyrinthFeedback]
    // The witnesses of TwistTouchHandling:
    public mutating func apply(_ result: TwistGestureOutput<LabyrinthControl>, state: TimeLockLabyrinthPlay?,
                               tick: Int) -> LabyrinthInteractionOutput
    public mutating func clearTouchSelection()
    public func twistIdleOutput() -> LabyrinthInteractionOutput
}
extension TimeLockLabyrinthInteraction: TwistTouchHandling {}

/// The two snapshots a frame is drawn from; `upper` is nil at rest.
public struct LabyrinthDrawnScene: Sendable {
    public let lower: LabyrinthSceneSnapshot
    public let upper: LabyrinthSceneSnapshot?
    public init(lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?)
}

/// One button of the strip, before it becomes a view.
public struct LabyrinthStripSlot: Sendable, Equatable {
    public let slot: Int
    public let isOpen: Bool, isNext: Bool, isChosen: Bool
}
/// The strip of the selected gate and the two tick buttons.
public struct LabyrinthStrip: Sendable, Equatable {
    /// "Gate k", with ", locked" for a locked one; nil with nothing selected.
    public let title: String?
    /// The slots of the selected gate; empty with nothing selected.
    public let slots: [LabyrinthStripSlot]
    /// Whether an earlier and a later tick exist.
    public let hasEarlier: Bool, hasLater: Bool
}

/// The key table, the accessibility controls, the strip's content and every text.
public enum TimeLockLabyrinthInputMap {
    public static let history: SceneHistoryCommandMap<LabyrinthKeyCommand>
    public static let bindings: [SceneKeyBinding<LabyrinthKeyCommand>]
    /// "Select a gate first" and "No schedule leads out of this labyrinth".
    public static let selectGateFirst: String, impossibleText: String
    public static func controls(level: TimeLockLabyrinthLevel, play: TimeLockLabyrinthPlay,
                                selection: LabyrinthSelection?, wantedTick: Int) -> [ObjectControl]
    public static func strip(level: TimeLockLabyrinthLevel, play: TimeLockLabyrinthPlay,
                             selection: LabyrinthSelection?, wantedTick: Int) -> LabyrinthStrip
    public static func gateLabel(_ gate: Int) -> String
    public static func gateValue(_ gate: Int, level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> String
    public static func timeValue(_ tick: Int, level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> String
    /// The traveler (0) or sentinel j (1 + j) at `tick`.
    public static func bodyValue(_ body: Int, tick: Int, level: TimeLockLabyrinthLevel,
                                 patterns: LabyrinthPatterns) -> String
    /// "Slot s open" or "Slot s closed".
    public static func slotText(_ slot: Int, open: Bool) -> String
    /// "Open or close slot s", the name of the element's action.
    public static func toggleAction(_ slot: Int) -> String
    public static func lockedText(_ gate: Int) -> String
    public static func refusalText(_ reason: ActionRejected.Reason, action: TimeLockLabyrinthAction?,
                                   play: TimeLockLabyrinthPlay) -> String?
    public static func commitText(_ outcome: TimeLockLabyrinthPlay.Outcome, level: TimeLockLabyrinthLevel,
                                  patterns: LabyrinthPatterns) -> String?
}

extension LabyrinthShading {
    /// The share of the highlight on the selected dial outside the chosen slot, 0.6.
    public static let dialShare: Double
    /// The share of the highlight on the floor tile of the selected gate, 2; the strength is at most 1.
    public static let tileShare: Double
    // linear(…, highlight: Double = 0) and color(…, highlight: Double = 0): 0 is the R03-G20-05 path bit for bit.
    /// The colour the highlight adds: brass (frame, closed slots, floor tile), the door's palette stop (open slots),
    /// frosted or steel (hub); zero for every other class.
    public static func highlightRole(_ partClass: LabyrinthPartClass, palette: LabyrinthPalette,
                                     look: LabyrinthLook) -> SIMD3<Double>
}
```

`ScrubTurn` has a neutral name but stays in the game: no second caller exists (research D1).

### Rules of the controller

- **One pick per touch.** `handle` picks on the first `began` of a touch, with the view's real point, on the drawn
  scene, present, camera and window. It passes **`ended: false`** to `handleTwistTouch` always: the flow turns a drag
  that starts on a control into `.explain` when `ended` is true, and a scrub must work after the end (US2, scenario 4).
- **The quarter turn**, in this order for every event:
  1. a `began` with no pointer down calls `turn.end()`;
  2. the event's location is replaced by `turn.turned(location)`, for every pointer. A location that is not finite
     stays so and the shared code drops it;
  3. `handleTwistTouch` runs. Its target closure picks with the untouched location of that first `began`, and calls
     `turn.begin(at:)` if, and only if, the pick is an echo or the rail;
  4. when `session.pointers` is empty, `turn.end()`. `cancel()` ends it too.

  So up is later: (dx, dy) becomes (−dy, dx), and the flow counts −dy ÷ 24. Orbit touches never have a pivot.
- **Scrub.** `.select` of an echo or the rail that comes with a drag (`startsTwist(at:)`) changes nothing.
  `.pending(c, n)` calls `session.pend(c, steps: n)` and moves the `TickScrub`, made at the first one from the wanted
  tick. `.commit` keeps the tick and reads it; `.discardPending` returns to `start`. None makes an action.
- **A scrub ends with the touch.** A release at 0 steps gives `.pending(c, 0)` and no `.commit`. So when no pointer is
  down any more, `pending` becomes nil and the wanted tick stays. At 0 steps nothing is announced.
- **A tap** (lifted within 0.3 s and 10 points): slot → gate and slot; hub, frame, pane → gate, keeping its chosen slot
  when it was selected already, else slot 0; echo → its tick, selection kept; traveler, sentinel, rail → a reading at
  the wanted tick, selection kept, also while a step is drawn; empty → cleared, and the second tap of a double tap
  resets the view. A press held longer without moving does nothing.
- **A command ends the touch first.** `command` and `accessibility` begin with one private step:
  1. `session.endForCommand()`: the flow is inert until every pointer lifts, its pending count is discarded;
  2. `scrub.endForCommand(isTouched: !session.pointers.isEmpty)`: a scrub goes back to its start, and with a pointer
     down `apply` drops every event of the flow until the next `began` with no pointer down (`touchBegan()`). That
     covers a press on empty space, which the first call leaves alone.

  Then the command runs from the restored tick. A tap acts at its lift, so without a pointer down nothing is ended. An
  orbit or pinch that has begun may go on.
- **Commands.** `toggleChosen` and `toggleSlot(s)` send one `.toggle(gate:slot:tick:)` with
  `TimeLockLabyrinthRun.gateID(_:gate:)`. On a locked gate they send nothing and give `.cue(.lockGate)` and the lock
  text, but only while the play is open; after the end the toggle is sent, for a locked gate too, and the rules answer
  `levelEnded`. Without a selection they send nothing and announce `selectGateFirst`; `moveSlot` does the same.
- **Announcements.** Every command that selects gives the same `.announce` as a tap on that gate; `moveSlot` the slot;
  a tick command the reading of the tick. A command that changes nothing (first tick at tick 0) reads again.
- **Accessibility actions**, by element id (gate k is k, Time is 16):

  | Action | Gate k | Time |
  |---|---|---|
  | activate | select k as a tap does, announce; no action sent | announce the wanted tick again |
  | increment, decrement | select k first when it is not (slot 0), then move the slot | move the tick by one |
  | "Open or close slot s" | select k, then `toggleSlot(s)` | — |
  | history names | the command | — |

  **An unknown id changes nothing**, not even a touch in progress: the id is checked before the touch is ended. The
  same holds for a known id with an action that it does not have.

  Focus alone selects nothing (`selectsOnFocus` stays false). "Reset view" is the container's custom action
  (`SceneAccessibility.resetViewID`, −1), offered while the orbit is moved, never an element. The shared view sends it
  as `command(.resetView)`. `accessibility(.resetView, control:)` with −1 or a known element id is the same command; −1
  with any other action is an unknown id.
- **Order inside a function.** The output carries selection, scrub and wanted tick, so it is made **after** all of them
  have changed. Swift evaluates the receiver of `output(feedback: read(…))` before the argument: with a mutating
  `read` the output would hold the old selection. So every mutating call gets its own line, and `output(…)` stands in
  the `return` with plain values only. The first test of each command compares the output's selection with the
  controller's.
- **Reframe.** The orbit is framed once per level and window aspect. A new window size with a finger down waits for the
  next touch-down (`handleTwistTouch` reframes only when no pointer is down). An edit never reframes.
- **Another level.** A snapshot or play of another level clears the selection and returns a scrub to its start, and
  every part only blocks. The controller keeps its level and its wanted tick; `focusTick` holds for a new controller.
- **The rail pickable** is code 0 of the cursor part alone. Codes 1 + k are the pointer spheres; they are left out of
  every pickable.

## TimeLockLabyrinthExperience (iOS)

```swift
/// The input view; the body is `SceneInteractionView`'s.
@MainActor public final class TimeLockLabyrinthInputView: SceneInteractionView<TimeLockLabyrinthInteraction> {
    public let settings: LabyrinthInputSettings
    public var interaction: TimeLockLabyrinthInteraction? { get }
    public private(set) var level: TimeLockLabyrinthLevel?
    public init(settings: LabyrinthInputSettings = .standard)
    /// Hands over the level, the drawn scene and present and the play; another level starts a new interaction.
    public func update(level: TimeLockLabyrinthLevel, scene: LabyrinthDrawnScene, present: LabyrinthPresent,
                       play: TimeLockLabyrinthPlay, tick: Int? = nil)
    public override func elementModel() -> [SceneElement]
    public nonisolated static func title(_ command: LabyrinthKeyCommand) -> String
}
extension TimeLockLabyrinthInteraction: SceneInteractionDriving {}
extension TimeLockLabyrinthInteraction: TwistSelectionState {}
extension LabyrinthInteractionOutput: TwistSelectionOutput {}

/// The shared `PuzzleTimeStrip` (exists) with the selected gate's name and slots; without one the tick buttons.
public struct TimeLockLabyrinthSlotStrip: View {
    public init(strip: LabyrinthStrip, identifier: String, increaseContrast: Bool,
                perform: @escaping (LabyrinthKeyCommand) -> Void)
    public var body: some View { get }
}
```

Members of `TimeLockLabyrinthLitDrawing` (the class exists):

```swift
extension TimeLockLabyrinthLitDrawing {
    /// The camera of every frame; nil is `TimeLockLabyrinthSceneCompiler.camera` of the drawn snapshot. A camera that
    /// changes the order of the panes hands the parts over again; no mesh is coded or built again. No GL call.
    public var camera: OrbitCamera? { get set }
    /// What the last accepted request drew: the snapshots and the present that picking reads.
    public var drawnScene: LabyrinthDrawnScene { get }
    public var drawnPresent: LabyrinthPresent { get }
    /// What is lit now (internal; tests): a cut of the selection alone changes nothing else that can be read
    /// (corrected at analyze, 2026-12-27).
    var highlighted: LabyrinthSelection? { get }
    var highlightStrength: Double { get }
    /// Highlights the door frame, the floor tile, the dial and the chosen slot of a gate; nil or a gain of 0 highlights
    /// nothing.
    public func setHighlight(_ selection: LabyrinthSelection?, gain: Double)
    /// Does what the pacer answered: nothing, `update` with `setHighlight`, or `setTransition`. A cut whose `update` is
    /// refused leaves the highlight too. A cut to another level changes nothing: this drawing has one level. A step
    /// names no level, so the caller never passes one that was answered for another level.
    public func show(_ picture: TickPicture<LabyrinthPictureContent>)
}
```

- The strip's `identifier` is "time-lock-labyrinth.slots"; the shared strip adds ".slot-<n>", ".title", ".earlier" and
  ".later".
- `perform` of the strip goes to `SceneInteractionView.perform(_:)` (exists), so strip, keys and touch share one path.
- The caller makes the wanted state from the play's patterns, the controller's `wantedTick` and `selection`, the gain
  and the level's `LabyrinthStepLength`, asks the pacer once per frame, and passes the answer to `show`. `reduceMotion`
  is true under Reduce Motion and also when `fallbackReason` is set: the flat drawing shows the lower tick during a
  step, so a step up would jump at its last frame and a step down at its first, nearer than 16 frames to each other. It
  is also true while `allowsSteps` is false, because steps seen from nearer than the first view flash too often
  (corrected at implement, 2026-12-27).
- **Reduce Motion switched during a step.** The drawing shows the step's end at once; the pacer counts from the planned
  end. Nothing more is done.
- **How a level change reaches the drawing.** `TimeLockLabyrinthLitDrawing` holds one level and draws in its `init`. The
  caller makes the new drawing on the frame on which the pacer answers the cut to that level, not earlier. In the same
  frame it gives level, scene, present and play to the input view. Until then the old drawing and the old values stay in
  use, and the wanted state is already that of the new play: its level id and patterns, no selection, its `focusTick`.
  If the new `init` throws, the old drawing stays, the caller reports the error and asks for the old level again; the
  pacer has counted a change, which only makes the next one wait. The pacer lives on. This is a duty of R03-G20-10; here
  `TimeLockLabyrinthPacingTests` proves the pacer's half.
- The flat fallback draws no highlight and no step, but takes the camera (`TimeLockLabyrinthGeometryDrawing` gains the
  same `camera` property and the lit drawing forwards it): otherwise a fallback after an orbit would show another view
  than the picker uses.

### Shader surface

- Three more program classes, internal constants of `TimeLockLabyrinthShaders`: `dialHighlightProgram` 10
  (`TL_PROGRAM` 4), `doorHighlightProgram` 11 (`TL_PROGRAM` 2) and `routeHighlightProgram` 12 (`TL_PROGRAM` 1), each
  with `#define TL_HIGHLIGHT` after `TL_PROGRAM`. The public `LabyrinthProgram` keeps its ten cases. Each uses the
  vertex text of its base class.
- `programOrder` becomes backdrop, board, route, 12, door, 11, dial, 10, echoes, bodies, cursor, verdict, pane. The
  panes stay last, so a selected frame behind a pane is seen through it as before.
- Only the three texts hold `#include "vc/highlight.glsl"`, `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh`
  (`HighlightUniforms`, exists). The texts of classes 0 … 9 stay byte-identical: the added lines are Swift
  interpolations that are empty for them, not `#ifdef` blocks inside the shared text.
- s = `vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, code)`. In class 10
  s = max(s, 0.6 · min(u_highlight, 1)), because only the selected dial is drawn in it. In class 12
  s = min(2 · s, 1), and the code is the route index of the gate (scale 64); every other tile and the ring get 0.
- **Strength 0 is a branch.** Where s is 0 the base expression is written out unchanged, without the raised cap. The lit
  exit ring gives light at 0.66 and more, so a cap of 0.40 on it would put out the exit whenever a gate is selected. In
  24 levels the last gate stands on the exit cell; its tile is lit, the ring around it stays as it is.
- **After the class cap, where s > 0:** `vc_capLuminance(colour + role · s, 0.40)`. A closed slot's own cap is 0.25 ·
  `closedShade`; its raised cap is 0.40 like the others (`SelectionHighlight<LabyrinthSelection>.raisedCap(_:)`).
- **The lintel is two terms.** The highlight goes to its capped metal, before the blend with the door's light. The
  light itself is neither raised nor capped (equal within 1e-12 at openness 1; the blend may differ in the last bit):
  at 0.74 · doorGlow it lies above 0.40, and the raised cap would dim an open door.
- Codes: dial k: s … s with the hub at code L; frame of door k: 0 … 2; tile: the gate's route index alone. **A part
  without codes is never highlighted**: it stays in its base class. A door without codes is drawn in one piece, so its
  pane and the light of its lintel would light up with it; a route would light every tile. Strip and words still give
  the selection.
- **Lookup.** `programSource(classIndex:)` finds 0 … 12 and the variants have fragment names of their own; any other
  class keeps the shared `#error` program. Text and uniform writers go by the base kind, never by the class number, so
  no text says `TL_PROGRAM 10`. `LitPartDrawing` does not draw a class that is missing in `programOrder`.
- **The glow stands outside.** Twin, parity, the cap of 0.40 and the bound of 0.55 are read from frames drawn without
  the glow: its soft knee adds up to 0.014 and lights neighbours. The stills are drawn with it.
- Uniform vectors, predicted by the counting rule of `LabyrinthProgramScene.count`: 23, 18 and 19 (20, 15 and 16 today
  plus three floats). Limit 32.
