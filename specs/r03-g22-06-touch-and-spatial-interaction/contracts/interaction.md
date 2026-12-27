# Contract: R03-G22-06 — Moire Observatory interaction

The Swift and GLSL boundary of [plan.md](../plan.md); types are explained in [data-model.md](../data-model.md).
Everything is new unless marked "exists". There is no `shared.md`, because this gate adds nothing to the shared
packages.

**Type check, 2026-12-27.** Every signature below was compiled with stub bodies in a scratch copy of commit `c894fc568`:
the Scene part with `swift build -j 2 --target MoireObservatoryScene` on macOS, the iOS part with `xcodebuild -jobs 2`
for the generic simulator. The pacer had a real body there and ran (research D2). The stubs prove types and
conformances, not behaviour. `pacedLength` was added at the checklist and was not in that check; the first contract task
(T-R03G2206-002) compiles it for the iOS simulator before any agent starts. In the sources every declaration carries
`///` with range, cost and determinism.

## MoireObservatoryCore (edit)

```swift
extension MoireObservatorySky {
    /// Exists. A lit forbidden point now reads "forbidden, a forbidden star"; before, "forbidden, a stray star".
    /// Every other text stays as it is; a star that is neither target nor forbidden is "a stray star". The list of the
    /// three star texts in the present doc comment gains the fourth. The judgement and its counts do not change.
    public static func describe(_ level: MoireObservatoryLevel, _ setting: MoireSetting, point: MoirePoint) -> String
}
```

## MoireObservatoryScene (pure)

### Picking

```swift
/// One dial of the console: a layer and which of its two dials.
public struct MoireDialID: Sendable, Hashable {
    public let layer: Int
    public let dial: MoireDial
    public init(layer: Int, dial: MoireDial)
    /// 2 · layer, plus 1 for the shift dial: pick id, element id and place in the dial row.
    public var index: Int { get }
    /// The dial of an index, or nil outside the level.
    public init?(index: Int, level: MoireObservatoryLevel)
    /// 8 for the turn dial, the period of the layer for the shift dial.
    public func places(in level: MoireObservatoryLevel) -> Int
    /// The value of the dial as `setting` stores it. A setting knows no period; where this feature shows or reads a
    /// value, it is wrapped into 0 ..< places of the level (corrected at implement, 2026-12-27).
    public func value(in setting: MoireSetting) -> Int
    /// `setting` with this dial at `value`; nil for a value the dial does not have.
    public func setting(_ setting: MoireSetting, to value: Int, in level: MoireObservatoryLevel) -> MoireSetting?
}

/// A part of the picture a touch can name.
public enum MoireControl: Sendable, Hashable {
    /// A dial, or the lock mark between the two dials of a layer.
    case dial(MoireDialID), lock(layer: Int)
    /// A star, or the point of the sky nearest to the hit.
    case sky(MoirePoint)
}
/// What a touch-down hit: a control, a part that only blocks, or nothing.
public enum MoirePick: Sendable, Equatable { case control(MoireControl), blocker, none }

/// The scene as the drawing shows it.
public struct MoireDrawnScene: Sendable, Equatable {
    /// The snapshot whose dials, field and tally are drawn: at rest, or the end of the running blend.
    public let target: MoireSceneSnapshot
    /// The snapshot whose stars are still fading; nil at rest.
    public let leaving: MoireSceneSnapshot?
    public init(target: MoireSceneSnapshot, leaving: MoireSceneSnapshot? = nil)
}

public enum MoireObservatoryPicking {
    /// First ids: dials 0 … 7, their discs 8 … 15, lock marks 16 … 19, caps 32 … 175 and masts 176 … 319, each at
    /// + y · width + x.
    public static let discBase: Int, lockBase: Int, capBase: Int, mastBase: Int
    /// The sky field 320, the console 321, and board, back and the board's rim 322; posts and rails are not pickables.
    public static let fieldID: Int, consoleID: Int, boardID: Int
    /// Dials, discs, lock marks, sky field and blockers; they do not depend on the view, so they are cached.
    public static func fixedPickables(_ scene: MoireDrawnScene, level: MoireObservatoryLevel) -> [Pickable]
    /// Cap and mast of every drawn star. A cap is a sphere of the radius it is drawn with in `view`.
    public static func starPickables(_ scene: MoireDrawnScene, level: MoireObservatoryLevel,
                                     view: MoireView) -> [Pickable]
    /// The accessibility frames: dial `index` and, under `MoireObservatoryInputMap.skyElementID`, the sky field.
    public static func elementPickables(_ scene: MoireDrawnScene, level: MoireObservatoryLevel) -> [Pickable]
    /// The part under a touch (rules below).
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: MoireObservatoryLevel, touchRadius: Double) -> MoirePick
    /// The shared flow's target of a pick, with the ring twist asked for once at `touch`.
    public static func target(_ pick: MoirePick, at touch: Vec2, viewport: Vec2, camera: OrbitCamera,
                              level: MoireObservatoryLevel, ended: Bool) -> TwistTarget<MoireControl>
}
```

- **Two passes.** `pick` first asks `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` with all
  pickables and takes only a `.geometric` result: a mast is a capsule, and for capsules the picker answers a near miss
  by itself. A star, dial, disc, lock mark or the sky field answers. Board, back and frame give `.blocker`. The console
  or no surface hit leads to the second pass; nothing in both passes gives `.none`.
- **Second pass: the nearest on the screen.** Two questions with the same radius: `ScenePicker.pick` over the masts
  alone, whose `point` is projected with `ScreenProjection.project` for its distance to the touch, and
  `nearestProjectedMesh` over the dials (`MeshScreenHit.screenDistance`). The smaller distance wins, within 1e-9 the
  dial. One `touchHit` with a fallback would not do: it asks for a dial only when no mast is near, so a mast 21 points
  away would beat a dial 1 point away.
- **From behind** (the eye lies behind the console plane) no dial may win: a dial or disc hit counts as `.blocker` and
  the second pass is not made.
- **Drawn cap radius.** `MoireShading.capRadius` (exists) with the units per pixel of `view` at the cap. The look
  table's `capShare` and `capLimit` are the same in all four tiers, so the snapshot's tier picks the look. `view`
  takes the window in points, each side rounded to the nearest whole number and at least 1: the rule only uses the
  share of the short side, so points and pixels give one radius.
- **Sky field.** A hit is rounded to the nearest whole point and clamped into the sky.
- **Targets.**

  | Pick | Target |
  |---|---|
  | free dial | `.control(.dial, twist: ring, limit: places − 1)` |
  | dial or lock mark of a locked layer | `.control(…, twist: nil, limit: 0)`; after the end limit 1, so the flow explains the end |
  | lock mark of a free layer, star, sky | `.selectable` |
  | blocker, none | `.blocker`, `.empty` |

- **Ring.** `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` (exists) with the axis (0, 0, −1), so
  clockwise as seen from the front is positive, `minimumExtent` 8, and `usable(at:touchRadius: 8)`. With nil the flow
  takes travel to the right.

### Controller

```swift
/// A dial with a value that is shown and read but not set; it always differs from the play's value.
public struct MoireDialPreview: Sendable, Equatable {
    public let dial: MoireDialID, value: Int
    public init(dial: MoireDialID, value: Int)
}
/// One piece of feedback: a cue of the rules or a text.
public enum MoireFeedback: Sendable, Equatable { case cue(ActionRejected.Cue), announce(String) }

/// What one input produced; at most one action. Selection and preview are those after the input.
public struct MoireInteractionOutput: Sendable, Equatable {
    public var actions: [MoireObservatoryAction]
    public var selection: MoireDialID?
    public var pending: MoireDialPreview?
    public var cameraChanged: Bool
    public var feedback: [MoireFeedback]
    public init(actions: [MoireObservatoryAction] = [], selection: MoireDialID? = nil,
                pending: MoireDialPreview? = nil, cameraChanged: Bool = false, feedback: [MoireFeedback] = [])
}
extension MoireInteractionOutput: TwistTouchOutput {}

/// The pure touch, key and accessibility controller of one level.
public struct MoireObservatoryInteraction: Sendable {
    public let level: MoireObservatoryLevel
    public let settings: MoireInputSettings
    public internal(set) var selection: MoireDialID? { get }
    /// The preview: the session's pending turn applied to the play last seen.
    public var pending: MoireDialPreview? { get }
    public var session: TwistControlSession<MoireControl>
    public var lastState: MoireObservatoryPlay?
    public var lastTick: Int
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    /// Nothing selected, no preview, the authored view for `aspect`.
    public init(level: MoireObservatoryLevel, scene: MoireDrawnScene, settings: MoireInputSettings = .standard,
                aspect: Double = 1)
    /// The setting the picture shall show: the play's, with the preview.
    public func shownSetting(_ play: MoireObservatoryPlay) -> MoireSetting
    /// What the pacer is asked for: level id, shown setting, selection and its gain.
    public func wantedPicture(_ play: MoireObservatoryPlay, increaseContrast: Bool) -> MoirePicture
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, scene: MoireDrawnScene,
                                play: MoireObservatoryPlay, tick: Int) -> MoireInteractionOutput
    public mutating func time(now: Double) -> MoireInteractionOutput
    public mutating func cancel() -> MoireInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: MoireKeyCommand, play: MoireObservatoryPlay,
                                 tick: Int) -> MoireInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: MoireObservatoryPlay,
                                       tick: Int) -> MoireInteractionOutput
    /// Feedback for an accepted action; `play` is the play after it.
    public func accepted(_ action: MoireObservatoryAction, play: MoireObservatoryPlay) -> [MoireFeedback]
    /// Feedback for a refused action.
    public func rejected(_ rejection: ActionRejected, action: MoireObservatoryAction,
                         play: MoireObservatoryPlay) -> [MoireFeedback]
}
extension MoireObservatoryInteraction: TwistTouchHandling {
    public mutating func apply(_ result: TwistGestureOutput<MoireControl>, state: MoireObservatoryPlay?,
                               tick: Int) -> MoireInteractionOutput
    public mutating func clearTouchSelection()
    public func twistIdleOutput() -> MoireInteractionOutput
}
```

- `handle` picks once, on the first `began` of a touch, after the reframe. A reframe happens only while no pointer is
  down. `ended` is `play.outcome.hasEnded`.
- **A turn.** `.pending(.dial(d), n)` calls `session.pend(_:steps:)`; the preview is
  `SteppedCommit.wrap(value of the play + n, places)`. The flow counts from 0 at each drag, so a turn starts from the
  value of the play and replaces a preview left by keys. `.commit(.dial(d), n)` sends one `setRotation` or `setOffset`
  with the wrapped value; the limit places − 1 makes it differ from the play's value. A release at 0 places comes as
  `.pending(d, 0)` and sends nothing.
- **A candidate by key.** `moveValue(±1)` sets `session.pending` directly, not through `pend`, so it is not held by a
  finger. The new candidate is wrapped from the shown value; when it is the play's value again, the preview is nil.
- **A tap** acts when it is lifted, within 0.3 s and 10 points; none waits for a double tap.
- **An unknown id first.** `accessibility` looks the id up before anything else. An id that names no element returns
  `twistIdleOutput()`: no touch ends, nothing changes.
- **A command ends the touch first**: `session.endForCommand()` (exists). It drops a turn held by a finger with its
  preview and keeps a preview left by keys. Then the command runs on what is left.
  - `clear` first asks whether this step dropped a turn. If it did, `clear` changes nothing more; else it drops the
    preview, and with none the selection.
  - The shared call does not end a press on empty space: its lift would still clear selection and preview. So the
    controller keeps one private flag, set when a command or an input of another level comes while a pointer is down,
    and cleared by the next `began` with no pointer down. While it is set `apply` drops every event of the flow; only
    the camera may change. Phase Garden does the same with `TickScrubSession.isTouchEnded`, which this game does not
    have.
  - `setChosen` without a preview sends nothing and reads the dial.
- **The output is made last**, on its own line after the state changed.
- **What drops a preview**: `clear`, a tap on empty space, another dial, `setValue`, `setChosen`, undo, redo, restart,
  check, a refusal of the edit it became, input for another level. A tap on the same dial or on the sky keeps it.
- **After the end** `moveValue`, `setChosen` and `setValue` are not filtered: `moveValue` announces the ended text and
  previews nothing; the other two send their action if they have one, and the rules refuse it.
- A scene or play of another level clears selection and preview; every part only blocks. A new level gets a new
  controller.

### Picture and pacing

The pacer is the shared `BlendPacer` with its answer `BlendPaint` (VisualCoreParameters). R03-G23-06 brings both in its
VisualCore window; their contract is its contracts/interaction.md. This game writes no pacer. It keeps what is its own:

```swift
/// Everything play can change in the picture.
public struct MoirePicture: Sendable, Equatable {
    public let levelID: String
    public let setting: MoireSetting
    public let dial: MoireDialID?
    public let gain: Double
    /// Without a dial `gain` is stored as 0, so it cannot cause a cut.
    public init(levelID: String, setting: MoireSetting, dial: MoireDialID?, gain: Double)
    /// `BlendPacer(blendGap: settings.cutGap, cutGap: settings.cutGap)`: one gap for both. One per screen, kept across
    /// levels.
    public static func pacer(_ settings: MoireInputSettings = .standard) -> BlendPacer<MoirePicture>
    /// The rule for `BlendPacer.paint(at:wanted:length:next:)`: always goes to `wanted`, and may blend when the level
    /// is the same and exactly one dial differs, whatever dial or gain is lit.
    public static func next(_ shown: MoirePicture, _ wanted: MoirePicture) -> (picture: MoirePicture, blends: Bool)
}
/// What to draw on one frame. Dial and gain of `to` are lit from frame 0 of a blend.
public typealias MoirePaint = BlendPaint<MoirePicture>
```

`length` is the drawing's `pacedLength`; 0 (Reduce Motion, or a `fallbackReason`) makes every new change a cut. A blend
that already runs keeps the length it began with. With both gaps equal the shared table reads for this game:

| State | Answer |
|---|---|
| first call | `cut(wanted)` |
| blend running, frame i < length | `blend(…, i, length)`, whatever is wanted; the length is the one it began with |
| blend over | `cut(to)` once, or directly the next start when the gap is over and something else is wanted |
| wanted = shown | `hold` |
| fewer than `cutGap` frames since the last start | `hold` |
| same level, exactly one dial differs, `length` > 0 | `blend(…, 0, length)`, a start |
| anything else that differs, also only dial or gain | `cut(wanted)`, a start |
| the frame index falls back | a running blend ends as `cut(to)`; else `hold`; the gap counts from this frame |

- **What the shared pacer does not do for this game:** it takes any gap from 1, so the lowest value 16 is checked by
  `MoireInputSettings`; its `blend` carries the whole picture as `from`, so `show` takes `from.setting`.

Not in `MoirePicture`, so not paced: camera, beat, quality tier and the look of Increase Contrast
(`setIncreasedContrast`, exists). With both gains at 1.0 a switch of Increase Contrast is no wish of the pacer; the
whole picture changes once, on that frame (spec FR-008, exceptions).

### Settings, keys, rows, texts

```swift
/// The tag of the shared settings and error; the reason code is "r3-g22.input".
public enum MoireInputGame: TwistInputGame { public static var inputReasonCode: String { get } }
public typealias MoireInputError = TwistInputError<MoireInputGame>
public struct MoireInputSettings: Sendable, Equatable {
    /// 24, 22, 1.0, 1.0, 16.
    public static let standard: MoireInputSettings
    public let twist: TwistInputSettings<MoireInputGame>
    public let contrastGain: Double
    public let cutGap: Int
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double, contrastGain: Double,
                cutGap: Int) throws(MoireInputError)
    public func gain(increaseContrast: Bool) -> Double
}

/// The closed set of commands of keys, rows and accessibility.
public enum MoireKeyCommand: Sendable, Equatable {
    case selectDial(MoireDialID), nextDial, previousDial
    /// Moves the candidate; sends the candidate; sends a value of the selected dial.
    case moveValue(Int), setChosen, setValue(Int)
    /// Reads the next or previous target, forbidden point or stray star.
    case nextPoint, previousPoint
    /// Drops the preview, else the selection.
    case clear
    case undo, redo, restart, check, resetView
}

/// One button of the two rows, without UIKit.
public struct MoireRowButton: Sendable, Equatable {
    public let id: Int
    public let title: String
    public let symbols: [String]
    public let state: String
    public let isSet: Bool, isPreview: Bool, isChosen: Bool
    public let label: String, value: String
}
/// The two rows; `values` is empty without a selection.
public struct MoireRows: Sendable, Equatable { public let dials: [MoireRowButton], values: [MoireRowButton] }

public enum MoireObservatoryInputMap {
    /// 8, the element id of the sky.
    public static let skyElementID: Int
    /// "Select a dial first"; "Set".
    public static let selectDialFirst: String, setAction: String
    /// "No setting of the gratings shows this constellation".
    public static let impossibleText: String
    public static let history: SceneHistoryCommandMap<MoireKeyCommand>
    /// 13 rows.
    public static let bindings: [SceneKeyBinding<MoireKeyCommand>]
    /// The elements: dials by index, then the sky.
    public static func controls(level: MoireObservatoryLevel, play: MoireObservatoryPlay,
                                pending: MoireDialPreview?) -> [ObjectControl]
    public static func rows(level: MoireObservatoryLevel, play: MoireObservatoryPlay, selection: MoireDialID?,
                            pending: MoireDialPreview?) -> MoireRows
    /// "Layer k, turn" or "Layer k, shift".
    public static func dialLabel(_ dial: MoireDialID) -> String
    public static func dialValue(_ dial: MoireDialID, level: MoireObservatoryLevel, setting: MoireSetting,
                                 pending: MoireDialPreview?) -> String
    public static func previewText(_ preview: MoireDialPreview, level: MoireObservatoryLevel,
                                   setting: MoireSetting) -> String
    /// The reading of a sky point; nil outside the sky. Own words with numbers ("layer 0", "point 3, 1"), not the text
    /// of `describe`, which says "l0" and "3.1"; a test compares role, star and layers with the Core's for every point.
    public static func skyText(_ point: MoirePoint, level: MoireObservatoryLevel, setting: MoireSetting) -> String?
    /// Targets, forbidden points, then stray stars of `setting`, each in stored order.
    public static func skyPoints(level: MoireObservatoryLevel, setting: MoireSetting) -> [MoirePoint]
    public static func verdictText(level: MoireObservatoryLevel, setting: MoireSetting) -> String
    /// "Layer k is locked".
    public static func lockedText(_ layer: Int) -> String
    /// The refusal table; nil for a reason that is not announced.
    public static func refusalText(_ reason: ActionRejected.Reason, action: MoireObservatoryAction?,
                                   play: MoireObservatoryPlay) -> String?
    /// The answer to a check; nil for an open play.
    public static func commitText(_ play: MoireObservatoryPlay) -> String?
    public static func endedText(_ outcome: MoireObservatoryPlay.Outcome) -> String
}
```

| Key | Command | Partner by touch | Partner by assistive action |
|---|---|---|---|
| Tab, ⇧Tab | `nextDial`, `previousDial` | tap a dial or its button | "Layer k, turn" activate |
| →, ← | `moveValue(1)`, `moveValue(−1)` | turn the dial | dial increment, decrement |
| Return | `setChosen` | lift the finger; value button | "Set" |
| Escape | `clear` | second finger; tap empty space | adjusting back to the play's value, or selecting another dial; the selection itself cannot be cleared, only moved |
| S, ⇧S | `nextPoint`, `previousPoint` | tap the sky | "Sky" increment, decrement |
| ⌘Z, ⇧⌘Z, ⌘R, Space | undo, redo, restart, check | buttons of the later screen | named actions |
| 0 | `resetView` | double tap on empty space | "Reset view" |

- **Elements.** Dial `index` 0 … 2n − 1, adjustable when free, static when locked; the sky is 8, adjustable, and comes
  last. Activating the sky announces its value again. Actions of a free dial: "Set", Undo, Redo, Restart, Check; of the
  sky and of a locked dial: the last four. "Reset view" is the container's action (`SceneAccessibility.resetViewID`,
  −1, exists), never an element; −1 with any other action is an unknown id.
- **Sky cursor.** `nextPoint` goes on from the point read last by key or by the sky element. It is internal and never
  stored; when that point is no longer in the list, the first (or last) one is read.
- **Rows.** `perform` sends dial button i as `selectDial` and value button v as `setValue(v)`. A dial button's
  `symbols` are the layer's shape, `circle.fill`, `triangle.fill`, `square.fill` or `diamond.fill` for layers 0 … 3 as
  on its tag, then `lock.fill` when locked. `state` is "turn" or "shift", on a value button "set", "preview" or empty.

  | Field | Dial row | Value row |
  |---|---|---|
  | `id`, `title` | index; the value in use | the value |
  | `isSet` | false | the value in use |
  | `isPreview` | this dial has a preview | the previewed value |
  | `isChosen` | the selected dial | the value the picture shows |

- `commitText` and `endedText` use `SceneAnnouncements.finished`, not `.solved`: this game refuses undo after the end.

### CPU twin of the highlight (edits)

```swift
extension MoireShading {
    /// Exists; gains the last parameter. At 0 the expression of R03-G22-05 runs unchanged. Else `raised`, `sector` and
    /// `consoleGlyph` are multiplied by 1 + min(highlight, 1) after their cap; every other class ignores it.
    public static func colour(_ surface: MoireSurface, inputs: MoireShadeInputs, look: MoireLook, levels: MoireLevels,
                              highlight: Double = 0) -> SIMD3<Double>
}
extension MoirePartCodes {
    /// The codes a highlight lights: 0 … 8 for the turn dial, 9 … 15 for the shift dial. The lock, 16, is in neither.
    public static func litCodes(_ dial: MoireDial) -> ClosedRange<Int>
}
```

## MoireObservatoryExperience (iOS)

```swift
@MainActor public final class MoireObservatoryInputView: SceneInteractionView<MoireObservatoryInteraction> {
    public let settings: MoireInputSettings
    public var interaction: MoireObservatoryInteraction? { get }
    public private(set) var level: MoireObservatoryLevel?
    /// The accessibility identifier is "moire-observatory-input".
    public init(settings: MoireInputSettings = .standard)
    /// Hands over the level, what is drawn and the play; another level starts a new controller.
    public func update(level: MoireObservatoryLevel, scene: MoireDrawnScene, play: MoireObservatoryPlay,
                       tick: Int? = nil)
    public override func elementModel() -> [SceneElement]
    public nonisolated static func title(_ command: MoireKeyCommand) -> String
}
extension MoireObservatoryInteraction: SceneInteractionDriving { /* Snapshot MoireDrawnScene, State the play */ }
extension MoireObservatoryInteraction: TwistSelectionState {}
extension MoireInteractionOutput: TwistSelectionOutput {}

/// The dial row over the value row, two shared strips.
public struct MoireObservatoryDialStrip: View {
    public init(rows: MoireRows, identifier: String, increaseContrast: Bool,
                perform: @escaping (MoireKeyCommand) -> Void)
    public var body: some View { get }
}

// Members of MoireObservatoryLitDrawing. `camera`, `update`, `setChange` exist.
    /// What is drawn now: the target, and the setting a running change leaves.
    public var drawnScene: MoireDrawnScene { get }
    /// Lights all sectors and the needle or glyph of this dial; nil or a gain of 0 lights nothing. Allowed during a
    /// change.
    public func setHighlight(_ dial: MoireDialID?, gain: Double)
    /// Does what the pacer answered.
    public func show(_ paint: MoirePaint)
    /// The length to hand to the pacer: 0 under Reduce Motion or while there is a `fallbackReason`, else
    /// `look.changeLength(variety:)`.
    public var pacedLength: Int { get }

// Member of MoireObservatoryGeometryDrawing:
    /// The camera of every frame; nil is the authored one for the shape of the view.
    public var camera: OrbitCamera?
```

- **`show`.** `hold`: nothing. `cut(p)`: `update(p.setting)`, then `setHighlight(p.dial, gain: p.gain)`. `blend`:
  `setChange(from: from.setting, to: to.setting, frame:length:)`, then `setHighlight` of `to`. A picture of another
  level changes nothing. When the scene cache refuses (`sceneReason`), the highlight stays as it was too.
- **`pacedLength` and the fallback.** When the programs cannot be set up, `fallbackReason` stands as soon as the render
  host exists, before frame 0, so the length is 0 from the first frame. When a program fails later, for example class
  10 on the first frame with a lit dial, the reason stands after that frame's `render`: that frame is drawn flat, and
  the length is 0 from the next call.
- **`SceneInteractionDriving`** asks for `handle(_:viewport:snapshot:state:tick:)`, `command(_:state:tick:)` and
  `accessibility(_:control:state:tick:)`. The conformance adds these three, each one line that calls the controller's
  method with `scene:` and `play:`.
- **Camera.** The doc comment of the lit drawing's `camera`, "never reaches the flat fallback", is corrected with it.
  The lit drawing hands its camera to a running fallback on every change and to `unlitDrawing()` when it makes one. With
  nil, the flat drawing now frames for the shape of the view through `MoireView(snapshot:width:height:)`, as the lit one
  does; on a square both cameras are one, so the recorded flat stills stay byte-identical.
- **Identifiers.** With `identifier` "moire-observatory" the rows are "moire-observatory.dials" and
  "moire-observatory.values"; the shared strip adds ".slot-<id>" for a button.
- **The caller**, once per frame: apply the actions; `wantedPicture`; `paint` with `length: drawing.pacedLength`, asked
  for on every frame and never kept; `show`; `drawing.camera = interaction.camera`; `update` of the view with
  `drawnScene`. **Another level**: the caller makes that level's drawing on the frame of the pacer's cut to it and hands
  everything over in that frame. Until then the wanted picture is made from the new play with nothing selected, and the
  old drawing and values stay. This is a duty of R03-G22-10.

### Shader surface

- One more program class, 10, "dial, lit": the base number `MO_PROGRAM 4` with its vertex text, and
  `#define MO_HIGHLIGHT 1`. Only its text holds `#include "vc/highlight.glsl"` and the three floats of
  `HighlightUniforms` (exists): `u_highlight`, `u_highlightCode`, `u_highlightCodeHigh`.
- The added lines are Swift interpolations that are empty for the ten base programs, so those texts stay byte-identical.
  A test compares their SHA-256 with literals. No log of R03-G22-05 holds them, so the same test prints them once before
  the shaders are edited (`sim-27-digests`).
- `MoireObservatoryShaders` keeps `programOrder` and `table` as they are and gains `dialHighlightProgram` 10,
  `drawOrder` (10 directly after 4) and `variantTable`. `programSource(classIndex:)` looks in both. The frame passes
  `drawOrder`; a class missing there would not be drawn. `setLook` and `setState` go by the part's kind, never by the
  class number.
- `s = vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, code)`, then, after the class cap and
  before fit and encoding, `if (s > 0.0) { c *= 1.0 + s; }`. The code range is `litCodes(dial)`.
- A dial part whose codes failed keeps class 4 and is never lit: all its vertices read as code 0.
- Uniform vectors, predicted by the counting rule of the existing test: 12 today, 15 with the three floats. Limit 32.

## Needed from other gates

Committed in `c894fc568`: `SceneAnnouncements.finished` (R03-G18-06), `TwistInputSettings`, `endForCommand()` and
`Pickable.coded` (R03-G17-06), `PuzzleSlotStrip` and `PuzzleSlot.symbols` (R03-G19-06).

**Waited for:** `BlendPacer` and `BlendPaint` in VisualCoreParameters, by the commit of the VisualCore window of
R03-G23-06. Only `MoirePicture.swift`, `show`, their tests and what is installed after them need it.
