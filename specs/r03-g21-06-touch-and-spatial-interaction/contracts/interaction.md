# Contract: R03-G21-06 — Phase Garden interaction

The Swift and GLSL boundary of [plan.md](../plan.md). Types are explained in [data-model.md](../data-model.md).
Everything here is new unless marked "exists". The signatures are a draft: no compiler has type-checked them. There is
no `shared.md`, because this gate adds nothing to the shared packages.

## PhaseGardenScene (pure)

```swift
/// A part of the picture a touch can name.
public enum BloomControl: Sendable, Hashable {
    /// A slot of the loop: its sector, badge or mark, or the pointer that stands for it.
    case slot(Int)
    /// A flower, and one bead of a flower's trail.
    case flower(Int), bead(flower: Int, tick: Int)
    /// The trail field with the cursor ring.
    case time
}
/// What a touch-down hit: a control with the world point, a part without a name, or nothing.
public enum BloomPick: Sendable, Equatable { case control(BloomControl, point: Vec3), blocker, none }

/// What is selected: a slot with its candidate wind (0 calm, k + 1 flower k), or a flower.
public enum BloomSelection: Sendable, Equatable {
    case slot(Int, candidate: Int), flower(Int)
    /// The part the picture highlights: the selection without the candidate.
    public var part: BloomHighlightPart { get }
}
/// The part of the picture that is highlighted.
public enum BloomHighlightPart: Sendable, Hashable { case slot(Int), flower(Int) }

/// One piece of feedback: a cue of the rules or a text.
public enum BloomFeedback: Sendable, Equatable { case cue(ActionRejected.Cue), announce(String) }

/// What the input view hands over with every input: the play, and the present and upper snapshot the picture shows.
public struct BloomInputState: Sendable, Equatable {
    public let play: PhaseGardenPlay
    public let present: BloomPresent
    /// The later scene of a running step; nil at rest.
    public let upper: BloomSceneSnapshot?
    public init(play: PhaseGardenPlay, present: BloomPresent, upper: BloomSceneSnapshot? = nil)
}

/// The tag of the shared settings and error (R03-G17-06); the reason code is "r3-g21.input".
public enum BloomInputGame: TwistInputGame {
    public static var inputReasonCode: String { get }
}
/// A refused setting (the shared error).
public typealias BloomInputError = TwistInputError<BloomInputGame>
/// The checked settings of the input (data-model.md §Settings).
public struct BloomInputSettings: Sendable, Equatable {
    /// 24, 22, 0.2, 0.8, 6, 10.
    public static let standard: BloomInputSettings
    /// Step travel, touch radius and highlight gain (the shared settings).
    public let twist: TwistInputSettings<BloomInputGame>
    public let contrastGain: Double
    public let turnRest: Int, cutGap: Int
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double, contrastGain: Double, turnRest: Int,
                cutGap: Int) throws(BloomInputError)
    /// The gain of the selection: `contrastGain` under Increase Contrast, else `highlightGain`.
    public func gain(increaseContrast: Bool) -> Double
}

/// What one input produced; at most one action. Selection, scrub and tick are those after the input.
public struct BloomInteractionOutput: Sendable, Equatable {
    public var actions: [PhaseGardenAction]
    public var selection: BloomSelection?
    /// The scrub in progress, or nil.
    public var pending: TickScrub?
    /// The tick the picture shall show.
    public var wantedTick: Int
    public var cameraChanged: Bool
    public var feedback: [BloomFeedback]
    public init(actions: [PhaseGardenAction] = [], selection: BloomSelection? = nil, pending: TickScrub? = nil,
                wantedTick: Int = 0, cameraChanged: Bool = false, feedback: [BloomFeedback] = [])
}
extension BloomInteractionOutput: TwistTouchOutput {}

/// The closed set of commands of keys, rows and accessibility.
public enum BloomKeyCommand: Sendable, Equatable {
    case selectSlot(Int), nextSlot, previousSlot, nextFlower, previousFlower
    /// Moves the candidate wind; sets the candidate; sets wind w (0 calm, k + 1 flower k) on the selected slot.
    case moveWind(Int), setChosen, setWind(Int)
    case moveTick(Int), firstTick, lastTick, clearSelection, undo, redo, restart, check, resetView
}

/// The pickables of a drawn picture and the meaning of a hit.
public enum PhaseGardenPicking {
    /// The first ids of the dial (sector s, badge 8 + s, mark 16 + s), the flowers and the beads (128 k + t).
    public static let dialBase: Int, flowerBase: Int, beadBase: Int
    /// The ids of pointer, cursor ring, trail field and of a part without names.
    public static let pointerID: Int, ringID: Int, fieldID: Int, blockerID: Int
    /// The pickables in id order, flowers and cursor at the state's present.
    public static func pickables(_ snapshot: BloomSceneSnapshot, level: PhaseGardenLevel,
                                 state: BloomInputState) -> [Pickable]
    /// The accessibility frames: one per flower, the dial and the trail field, under the element ids of
    /// `PhaseGardenInputMap.controls` (flower k, `loopElementID`, `timeElementID`), not under pick ids.
    public static func elementPickables(_ snapshot: BloomSceneSnapshot, level: PhaseGardenLevel,
                                        state: BloomInputState) -> [Pickable]
    /// The part under a touch; field, ring and blocker never win the 22-point fallback. `state` turns the pointer into
    /// the slot nearest to it as drawn.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PhaseGardenLevel, state: BloomInputState, touchRadius: Double) -> BloomPick
    /// The shared flow's target of a pick: field and beads scrub, slots and flowers are only selected.
    public static func target(_ pick: BloomPick, level: PhaseGardenLevel) -> TwistTarget<BloomControl>
}

/// The pure touch, key and accessibility controller of one level.
public struct PhaseGardenInteraction: Sendable {
    public let level: PhaseGardenLevel
    public let settings: BloomInputSettings
    public internal(set) var selection: BloomSelection? { get }
    /// Read from the controller's `TickScrubSession`, as `pending` is.
    public var wantedTick: Int { get }
    /// The scrub in progress, or nil.
    public var pending: TickScrub? { get }
    public var session: TwistControlSession<BloomControl>
    public var lastState: PhaseGardenPlay?
    public var lastTick: Int
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    /// False while the camera is nearer than the first view of the window: the caller then asks for cuts only.
    public var allowsSteps: Bool { get }
    /// Nothing selected, the wanted tick at `focusTick` of the play's loop, the authored view.
    public init(level: PhaseGardenLevel, snapshot: BloomSceneSnapshot, play: PhaseGardenPlay,
                settings: BloomInputSettings = .standard, aspect: Double = 1)
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: BloomSceneSnapshot,
                                state: BloomInputState, tick: Int) -> BloomInteractionOutput
    public mutating func time(now: Double) -> BloomInteractionOutput
    public mutating func cancel() -> BloomInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: BloomKeyCommand, state: BloomInputState,
                                 tick: Int) -> BloomInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: BloomInputState,
                                       tick: Int) -> BloomInteractionOutput
    /// The feedback after an accepted action; a wilt found by Check becomes the wanted tick, and the candidate becomes
    /// the wind the slot has now.
    public mutating func accepted(_ action: PhaseGardenAction, play: PhaseGardenPlay) -> [BloomFeedback]
    /// The cue and text of a refusal; nothing changes and nothing is retried.
    public func rejected(_ rejection: ActionRejected, action: PhaseGardenAction,
                         play: PhaseGardenPlay) -> [BloomFeedback]
    // The witnesses of TwistTouchHandling:
    public mutating func apply(_ result: TwistGestureOutput<BloomControl>, state: PhaseGardenPlay?,
                               tick: Int) -> BloomInteractionOutput
    public mutating func clearTouchSelection()
    public func twistIdleOutput() -> BloomInteractionOutput
}
extension PhaseGardenInteraction: TwistTouchHandling {}

/// One button of a row, before it becomes a `PuzzleSlot` (same fields; that type exists only on iOS).
public struct BloomStripButton: Sendable, Equatable {
    public let id: Int
    public let title: String, state: String
    /// System symbols beside the number, decoration only: a flower's shape and the lock.
    public let symbols: [String]
    public let isOn: Bool, isMarked: Bool, isFocused: Bool
    public let label: String, value: String
}
/// The two button rows and the tick buttons, before they become views.
public struct BloomLoopStrip: Sendable, Equatable {
    /// One button per slot.
    public let slots: [BloomStripButton]
    /// "Calm" and one button per flower for the selected slot; nil with no slot selected.
    public let winds: [BloomStripButton]?
    /// Whether an earlier and a later tick exist.
    public let hasEarlier: Bool, hasLater: Bool
}

/// The key table, the accessibility controls, the rows' content and every text.
public enum PhaseGardenInputMap {
    /// Undo, redo, restart, check and reset view (the shared table). Escape, clear, is a row of `bindings`.
    public static let history: SceneHistoryCommandMap<BloomKeyCommand>
    public static let bindings: [SceneKeyBinding<BloomKeyCommand>]
    /// The element ids of the loop and of time; a flower's id is its index.
    public static let loopElementID: Int, timeElementID: Int
    /// "Select a slot first" and "No wind loop makes this garden bloom together".
    public static let selectSlotFirst: String, impossibleText: String
    public static func controls(level: PhaseGardenLevel, play: PhaseGardenPlay, selection: BloomSelection?,
                                wantedTick: Int) -> [ObjectControl]
    public static func strip(level: PhaseGardenLevel, play: PhaseGardenPlay, selection: BloomSelection?,
                             wantedTick: Int) -> BloomLoopStrip
    public static func slotValue(_ slot: Int, level: PhaseGardenLevel, gusts: GustLoop, wantedTick: Int) -> String
    public static func flowerValue(_ flower: Int, level: PhaseGardenLevel, gusts: GustLoop, wantedTick: Int) -> String
    public static func timeValue(_ tick: Int, level: PhaseGardenLevel, gusts: GustLoop) -> String
    /// "Calm" for 0, "Blow on flower k" for k + 1: button text and name of the element's action.
    public static func windAction(_ wind: Int) -> String
    /// The slot that acts next at `tick` (nil at the horizon), and the one that led to it (nil at 0).
    public static func nextSlot(tick: Int, level: PhaseGardenLevel) -> Int?
    public static func reachedBy(tick: Int, level: PhaseGardenLevel) -> Int?
    /// "All flowers bloom together at tick t", "Flower k wilts at tick t" or "The flowers do not bloom together and
    /// hold in time".
    public static func verdictText(_ judgement: BloomJudgement, level: PhaseGardenLevel) -> String
    /// The text of the spec's refusal table; nil for a stale tick.
    public static func refusalText(_ reason: ActionRejected.Reason, action: PhaseGardenAction?,
                                   play: PhaseGardenPlay) -> String?
}

/// Everything of the picture but its tick; the content of the pacer's states. The candidate wind is not in it.
public struct BloomPictureContent: Sendable, Equatable {
    public let levelID: String
    public let gusts: GustLoop
    public let part: BloomHighlightPart?
    public let gain: Double
    public init(levelID: String, gusts: GustLoop, part: BloomHighlightPart?, gain: Double)
}

extension BloomShading {
    /// The share of the highlight on the sector of a selected slot, 0.5, and its cap, 0.26. The cap of every other
    /// highlighted class is `SelectionHighlight.cap`, 0.40.
    public static let sectorShare: Double, sectorHighlightCap: Double
    // linear(…, highlight: Double = 0) and color(…, highlight: Double = 0): 0 is the R03-G21-05 path bit for bit.
    /// The colour the highlight adds to a class: the colour its lamp has; `.zero` for a class that is never lit.
    public static func highlightRole(_ surface: BloomSurface, look: BloomLook,
                                     inputs: BloomShadeInputs) -> SIMD3<Double>
    /// The slot whose centre angle is nearest to a place on the dial; half-way counts for the later slot, up to the
    /// last bit of the angle.
    public static func markSlot(x: Double, z: Double, loop: Int) -> Int
}
```

### Needed from other gates

- **R03-G17-06**, committed as `40a437737`: `TwistInputGame`, `TwistInputError`, `TwistInputSettings`,
  `Pickable.coded(_:count:scale:firstID:)`, `Mesh.mergedOrFirst(_:)` and `TwistControlSession.endForCommand()`.
- **R03-G18-06**, committed as `ba0c2c24f`: `DrawnStatePacer` under `TickPacer`, and `SceneAnnouncements.finished`.
- **R03-G19-06**, committed as `23e16e274`: `TickScrub`, `TickState`, `TickPicture`, `TickPacer`, `PuzzleSlot` with
  `symbols`, and `PuzzleSlotStrip`. The last two live in VisualCoreUI, so only the wrapper sees them; host tests check
  the `BloomStripButton` values.
- **R03-G19-06, second lift**, committed as `7ba6db2d7`: `TickScrubSession` holds `wantedTick`, `pending` and the flag
  of an ended touch; `PuzzleTimeStrip` holds a strip with "Earlier" and "Later". `wantedTick` and `pending` of the
  controller only read the session.

### Rules of the controller

- `handle` picks once, on the first `began` of a touch, after the reframe. A reframe happens only while no pointer is
  down. It passes **`ended: false`** to `handleTwistTouch` always, because a scrub must work after the end.
- **Scrub.** `.select` that starts one (`startsTwist(at:)`) changes neither selection nor text. `.pending(c, n)` calls
  `session.pend(c, steps: n)` and moves the `TickScrub`, which is made at the first one from the wanted tick.
  `.discardPending` returns to its start. None makes an action.
- **A scrub ends with the touch.** A release at 0 steps gives `.pending(c, 0)` and no `.commit`. So after the events of
  every input, when no pointer is down, `pending` becomes nil and the wanted tick stays. The tick is announced once,
  unless the scrub ended at 0 steps.
- **A tap** acts at its lift; none waits for a double tap. Slot parts and pointer select the slot with the wind it has
  as candidate; a flower is selected; a bead selects its flower and its tick. The field and the ring set the tick
  `BloomPartCodes.beadTick(x:z:)` of the hit point, clamped to 0 … H. `.select(.time)` carries no point, so that tick is
  computed at the touch-down and kept until the touch ends. A press held longer than 0.3 s does nothing, on any part. A
  double tap on empty space clears the selection with its first tap and resets the view with its second.
- **An unknown id first.** `accessibility` looks up the id before anything else. An id that names no element
  returns the unchanged output: no touch is ended, no tick and no selection changes.
- **A command ends the touch first.** `command`, and `accessibility` with a known id, then begin with one private step:
  1. `session.endForCommand()`;
  2. a `pending` scrub sets the wanted tick back to its start and becomes nil;
  3. when a pointer is down a private flag is set. While it is set, `apply` drops every event of the flow. The next
     `began` with no pointer down clears it.

  Then the command runs. The flag is needed because the shared call leaves a press on empty space alone by design, and
  its late tap would clear a selection the command just made. An orbit or pinch that has begun may go on. These three
  steps are `endForCommand()` and `TickScrubSession.endForCommand(isTouched:)`.
- **The output is made last.** The selection, tick and scrub in it are read after the command ran. An output made in the
  same expression as the change would still carry the old ones.
- **One text per object.** `selectSlot`, `nextSlot`, `nextFlower` and their like announce what a tap on that object
  announces. `moveWind` announces the candidate, a tick command the reading of the tick.
- **Every press on a wind is sent**: on a locked slot, on the wind the slot already has, and after the end. The rules
  check end, slot, flower, lock, no change and budget in their order and refuse. Nothing is filtered here, so order and
  text have one source. `setWind`, `setChosen` and `moveWind` with no slot selected send nothing and announce
  `selectSlotFirst`.
- **A wind that does not exist** (below 0 or above the flower count) sends nothing and announces the not-possible text.
- **Accessibility actions**, by element id:

  | Action | Flower k | Wind loop | Time |
  |---|---|---|---|
  | activate | select k, announce as a tap | announce the value | announce the reading again |
  | increment, decrement | — | next or previous slot; slot 0 when none is selected, in both directions | the tick by one |
  | "Calm", "Blow on flower k" | — | `setWind` | — |
  | Undo, Redo, Restart, Check | — | the command | — |

  Focus alone selects nothing (`selectsOnFocus` stays false). "Reset view" is the container's custom action
  (`SceneAccessibility.resetViewID`, −1), offered while the orbit is moved, never an element. The shared view sends it
  as `command(.resetView)`. `accessibility(.resetView, control:)` with −1 or a known element id is the same command;
  with any other id nothing changes. −1 with any other action is an unknown id. An object outside the view gives no
  element (`SceneElement.isHidden`). The rows' buttons are ordinary buttons beside the scene.
- A snapshot or play of another level clears the selection and puts the scrub back to its start; every part only blocks.
  The tick stays one of the controller's own level. A new level gets a new controller, which starts at `focusTick`.

### Key table

| Key | Command | Partner by touch | Partner by assistive action |
|---|---|---|---|
| Tab, ⇧Tab | next, previous slot | tap a slot or its button | "Wind loop" adjust |
| F, ⇧F | next, previous flower | tap a flower | flower activate |
| ↑, ↓ | previous, next candidate | — (a wind button needs none) | — |
| Return | `setChosen` | wind button | "Calm", "Blow on flower k" |
| →, ← | tick + 1, − 1 | scrub, "Later", "Earlier" | "Time" adjust |
| ⇧→, ⇧← | last, first tick | tap the field's end | "Time" adjust, repeated |
| Escape | clear | tap empty space | — (selecting another object) |
| ⌘Z, ⇧⌘Z, ⌘R, Space | undo, redo, restart, check | buttons of the later screen | named actions |
| 0 | reset view | double tap on empty space | "Reset view" |

### Content of the rows

The wrapper copies each `BloomStripButton` field by field into a `PuzzleSlot` (contract of R03-G19-06). The shape of
flower 0 … 3 is `circle.fill`, `triangle.fill`, `square.fill`, `diamond.fill`, as on the badges:

| Field | Slot row | Wind row |
|---|---|---|
| `id` | slot s | wind w: 0 calm, k + 1 flower k |
| `title` | "0" … "7" | "f k", or "calm" |
| `symbols` | the shape of the flower the wind blows on, none for calm; then `lock.fill` on a locked slot | the flower's shape; none for calm |
| `state` | "f k" or "calm" | "set" on the wind the slot has, else empty |
| `isOn` | a wind blows | the slot has this wind |
| `isMarked` | acts next at the wanted tick | false |
| `isFocused` | selected | the candidate |
| `label`, `value` | "Slot s"; the full reading with "locked" and "next" | "Calm" or "Blow on flower k"; "set" or empty |

## PhaseGardenExperience (iOS)

```swift
/// The input view; the body is `SceneInteractionView`'s.
@MainActor public final class PhaseGardenInputView: SceneInteractionView<PhaseGardenInteraction> {
    public let settings: BloomInputSettings
    public var interaction: PhaseGardenInteraction? { get }
    public private(set) var level: PhaseGardenLevel?
    /// The accessibility identifier is "phase-garden-input".
    public init(settings: BloomInputSettings = .standard)
    /// Hands over the level, what is drawn and the play; another level starts a new interaction.
    public func update(level: PhaseGardenLevel, snapshot: BloomSceneSnapshot, upper: BloomSceneSnapshot?,
                       present: BloomPresent, play: PhaseGardenPlay, tick: Int? = nil)
    public override func elementModel() -> [SceneElement]
    public nonisolated static func title(_ command: BloomKeyCommand) -> String
}
extension PhaseGardenInteraction: SceneInteractionDriving { // Snapshot, State = BloomInputState, …
    public static var resetViewCommand: BloomKeyCommand { get }
    /// `PhaseGardenInputMap.bindings`, 17 rows.
    public static var keyBindings: [SceneKeyBinding<BloomKeyCommand>] { get }
    public static func keyTitle(_ command: BloomKeyCommand) -> String
}
extension PhaseGardenInteraction: TwistSelectionState {}
extension BloomInteractionOutput: TwistSelectionOutput {}

/// The slot row, a `PuzzleSlotStrip`, over the wind row with "Earlier" and "Later", a `PuzzleTimeStrip` without title.
/// With no slot selected the wind row is empty and the tick buttons stay. Stacked at accessibility sizes.
public struct PhaseGardenLoopStrip: View {
    public init(strip: BloomLoopStrip, identifier: String, increaseContrast: Bool,
                perform: @escaping (BloomKeyCommand) -> Void)
    public var body: some View { get }
}

// Members of PhaseGardenLitDrawing. `camera` exists.
    /// The present, the scene at rest or before the step, and the scene after it (picking reads them).
    public var drawnPresent: BloomPresent { get }
    public var drawnSnapshot: BloomSceneSnapshot { get }
    public var drawnUpper: BloomSceneSnapshot? { get }
    /// Highlights a slot (sector, badge, mark) or a flower (stem, tag, corolla, petals, beads); nil or a gain of 0
    /// highlights nothing.
    public func setHighlight(_ part: BloomHighlightPart?, gain: Double)
    /// Does what a pacer answered: nothing, `update` with `setHighlight`, or `setStep`. A cut whose `update` is
    /// refused leaves the highlight too. A cut to another level changes nothing: this drawing has one level. A step
    /// names no level, so the caller never passes one to the drawing of another level.
    public func show(_ picture: TickPicture<BloomPictureContent>)

// Member of PhaseGardenGeometryDrawing:
    /// The camera of every frame; nil is `PhaseGardenSceneCompiler.camera` of the snapshot.
    public var camera: OrbitCamera?
```

- `perform` of the rows goes to `SceneInteractionView.perform(_:)` (exists), so rows, keys and touch share one path.
  Slot row: `selectSlot(id)`. Wind row: `setWind(id)`. "Earlier" and "Later": `moveTick(∓1)`.
- With `identifier` "phase-garden" the slot row is "phase-garden.slots" and the wind row "phase-garden.winds". The
  shared pieces add ".slot-<id>" for a button, and ".earlier" and ".later" behind the name of the wind row.
- The caller makes the wanted state from the play's loop, the controller's `wantedTick`, `selection?.part` and the gain,
  asks the pacer once per frame, and passes the answer to `show`. The step length is `look.stepLength(variety:)`, or 0
  under Reduce Motion, as soon as `fallbackReason` is set (research D14), and while `allowsSteps` is false (corrected at
  implement, 2026-12-27).
- **Another level**: research D13. The drawing of the new level is made on the frame of the pacer's cut, and all values
  are handed over in that frame. Until then the wanted state is made from the new play (its level id and loop, no
  selection, its `focusTick`), and no step is passed to a drawing of another level. This is a duty of R03-G21-10.

### Shader surface

- Five more program classes, internal constants of `PhaseGardenShaders`: 10 loop, 11 plant, 12 corolla, 13 petals, 14
  trail. Each uses its base class's `PG_PROGRAM` number and vertex text, with `#define PG_HIGHLIGHT` after it.
  - `programSource(classIndex:)` finds 0 … 14 and `fragmentName` names the variants; any other class keeps the shared
    `#error` program. `setPart` and `fragment` go by the base kind, never by the class number, so no text says
    `PG_PROGRAM 10`.
- Only their texts hold `#include "vc/highlight.glsl"`, `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh`
  (`HighlightUniforms`, exists). The added lines are Swift interpolations that are empty for the ten base programs, so
  those texts stay byte-identical.
- **Program order**: each variant directly after its base class; 13 after 5, at the end. `LitPartDrawing` does not draw
  a class that is missing in the order.
- **Petals.** While a flower is selected, the petal parts of **every** head move to class 13 in `headOrder`; the others
  get strength 0. `translucentClasses` is classes 5 and 13. With no flower selected class 13 is empty.
- **Codes.** Loop: the code is the slot: c for a sector, c − 8 for a badge, and for a mark (16, 17) the slot of its
  angle, `mod(floor(atan(x, −z) / 2π · L + 0.5), L)` from `v_world` and `u_dial.x`. Range s … s. Plant: 0 … 1 (stem and
  tag). Corolla, petals and trail: whole part. A part whose codes failed is
  never highlighted: it keeps its base class or gets strength 0. This holds for the dial and for a flower, whose
  vertices would otherwise all read as code 0, the stem.
- s = `vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, code)`. At s = 0 the base expression
  runs unchanged, in a branch, not as an added zero.
- After the class cap: `vc_capLuminance(colour + role · s · share, limit)`, limit 0.40 and share 1, but 0.26 and 0.5 for
  a sector. Petal: on the capped glass, before its brightness share and the bloom tint. Corolla: before the bloom tint.
  Bead: with s · (1 − presence), before the present light. Alpha is not touched.
- Uniform vectors, predicted by the counting rule of the existing test: 20, 16, 13, 21, 17 (17, 13, 10, 18 and 14 today
  plus three floats). Limit 32.
