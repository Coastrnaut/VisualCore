# Contract: Wavefront Weaver interaction (R03-G18-06)

Signatures of the new and changed declarations. Every type below is new unless it is marked "exists". Bodies are left
out. The pure parts were type-checked in the drafting folder on 2026-12-27; the iOS parts were not. The shared types are
in [shared.md](shared.md).

## Picking — `Scene/WavefrontWeaverPicking.swift`

```swift
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore

/// A mark: target ring i or forbidden frame i, by its index in the level's list.
public enum WeaveMark: Sendable, Hashable {
    /// Target `i`.
    case target(Int)
    /// Forbidden cell `i`.
    case forbidden(Int)
}

/// What the shared carry flow holds as its source: the ball or dial of source k, a source with no control, or a mark.
public enum WeaveControl: Sendable, Hashable {
    /// The ball of source `k`: a drag moves it.
    case ball(Int)
    /// The dial of source `k`: a drag turns it.
    case dial(Int)
    /// Source `k`, anchored and locked: a drag gives the lock cue.
    case fixed(Int)
    /// A mark: only readable.
    case mark(WeaveMark)
}

/// What a touch met first.
public enum WeavePick: Sendable, Equatable {
    /// A source's control, a fixed source or a mark.
    case control(WeaveControl)
    /// A rock, or a node bead in a cell without a mark.
    case blocker
    /// Nothing.
    case none
}

/// Turns a snapshot into pickables and a touch into a `WeavePick`. Pure; no state.
public enum WavefrontWeaverPicking {
    /// Ids of the source bodies, 100 + k; also the element id of source k.
    public static let bodyBase: Int = 100
    /// Ids of the rings with their hands, 200 + k.
    public static let dialBase: Int = 200
    /// Ids of sources whose part codes failed, 300 + k.
    public static let wholeBase: Int = 300
    /// Ids of the target rings, 400 + i; also the element ids.
    public static let targetBase: Int = 400
    /// Ids of the forbidden frames, 500 + i; also the element ids.
    public static let forbiddenBase: Int = 500
    /// The id of the rocks part.
    public static let rocksID: Int = 900
    /// The id of the nodes part; the hit point's cell names the mark or blocks.
    public static let nodesID: Int = 901

    /// The pickables of `snapshot`: at most 2 per source, 1 per mark, the rocks and the nodes. Cost: O(vertices).
    public static func pickables(_ snapshot: WavefrontSceneSnapshot, level: WavefrontWeaverLevel) -> [Pickable]

    /// One pickable per accessibility element: whole sources and marks. Cost: O(vertices).
    public static func elementPickables(_ snapshot: WavefrontSceneSnapshot,
                                        level: WavefrontWeaverLevel) -> [Pickable]

    /// The first part under `touch`: exact hit, else nearest source, else nearest mark within `touchRadius`. One pick.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: WavefrontWeaverLevel, touchRadius: Double) -> WeavePick

    /// The control a touch on source `source` takes; `onDial` counts only when it both moves and turns. Cost: O(1).
    public static func control(source: Int, onDial: Bool, level: WavefrontWeaverLevel) -> WeaveControl?

    /// The lattice cell of `mark`, nil when the level has no such mark. Cost: O(1).
    public static func cell(of mark: WeaveMark, level: WavefrontWeaverLevel) -> GridPoint?

    /// The ring twist of source `source` about its vertical axis, clockwise from above as +1; nil when it reads as
    /// screen x: its reach is under `touchRadius`, or `touch` lies within `touchRadius` of its centre. Cost: O(1).
    public static func twist(source: Int, state: WeaveState, level: WavefrontWeaverLevel, touch: Vec2, viewport: Vec2,
                             camera: OrbitCamera, touchRadius: Double) -> RingTwist?
}

/// One candidate direction of a move drag: a lattice axis and its drawn step in points.
public struct WeaveDrawnStep: Sendable, Equatable {
    /// The lattice axis.
    public let axis: LatticeAxis
    /// The screen displacement of one cell along it, in points.
    public let step: Vec2
}

/// The direction chooser (FR-R03G1806-003): the lattice axis a finger's displacement means.
public enum WeaveStepChooser {
    /// The shortest drawn step a drag can mean, in points.
    public static let shortestStep: Double = 8

    /// The candidates of source `source` at the drawn `state`: both directions of every axis longer than one cell,
    /// drawn ≥ 8 points long, in `LatticeAxis` order. At most 7 projections.
    public static func candidates(source: Int, state: WeaveState, level: WavefrontWeaverLevel, viewport: Vec2,
                                  camera: OrbitCamera) -> [WeaveDrawnStep]

    /// The candidate at the smallest angle to `displacement`; nil while the displacement along it is under
    /// `moveFraction` of its step or under 10 points. A tie goes to the lower axis. At most 6 comparisons.
    public static func axis(_ displacement: Vec2, among candidates: [WeaveDrawnStep],
                            moveFraction: Double) -> LatticeAxis?
}
```

Rules:
- Ids: body 100 + k, dial 200 + k, whole source 300 + k (only when `WeavePartCodes.coded` gave a reason), target 400 +
  i, forbidden cell 500 + i, rocks 900, nodes 901. Shells and bed get no pickable.
- A mark's pickable holds the triangles of the marks part whose first vertex lies in the mark's cell
  (`WeaveShading.cell(at:size:)`). A mark without a triangle gets none.
- `pick`: `ScenePicker.touchHit` with ids 100 … 399 eligible for the near miss. With no result, and a touch inside the
  viewport, `ScenePicker.nearestProjectedMesh` over ids 400 … 599. Rocks and nodes never win a near miss.
- `control(source:onDial:level:)`:

  | Source | Result |
  |---|---|
  | moves and turns | `onDial ? .dial(k) : .ball(k)`; a whole source counts as the ball |
  | only moves | `.ball(k)` |
  | only turns | `.dial(k)` |
  | neither | `.fixed(k)` |
  | unknown index | nil |

- `twist`: `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` with the source's centre, axis (0, −1, 0), the
  ring radius 0.30 and `minimumExtent: touchRadius`, then `usable(at:touchRadius:)`. A move that ends within the touch
  radius of the centre travels 0.
- `state` of `twist` and `candidates` is the state of the touch-down snapshot (`WavefrontSceneSnapshot.state`), which is
  the drawn one and may be older than the play's.
- At most 26 pickables by the rules, 16 in the stored levels. The rocks and the beads are one pickable each.
- Chooser: [research.md](../research.md) D5. The 10 points are the shared drag start.

## Controller — `Scene/WavefrontWeaverInteraction.swift`

```swift
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore

/// What is selected: a source or a mark.
public enum WeaveSelection: Sendable, Equatable {
    /// Source `k`.
    case source(Int)
    /// A mark.
    case mark(WeaveMark)
}

/// One step of a source: along a lattice axis, or its dial by ±1.
public enum WeaveStep: Sendable, Hashable {
    /// One cell along the axis.
    case move(LatticeAxis)
    /// One twelfth, +1 clockwise seen from above.
    case turn(Int)
}

/// The step a release would send.
public struct WeavePendingStep: Sendable, Equatable {
    /// The source index.
    public let source: Int
    /// The step.
    public let step: WeaveStep

    /// A pending step. Cost: O(1).
    public init(source: Int, step: WeaveStep)
}

/// Which pieces of the selection are lit.
public enum WeavePiece: Sendable, Equatable {
    /// The whole source or mark.
    case all
    /// The body only (code 0), while the ball of a two-control source is dragged.
    case ball
    /// The ring and the hand (codes 1 and 2), while the dial of a two-control source is dragged.
    case dial
}

/// What the drawing highlights.
public struct WeaveHighlight: Sendable, Equatable {
    /// The selection.
    public let selection: WeaveSelection
    /// The lit pieces; a mark is always `.all`.
    public let piece: WeavePiece

    /// A highlight. Cost: O(1).
    public init(_ selection: WeaveSelection, piece: WeavePiece = .all)
}

/// The drawn state the pacer spaces: level, lattice state and highlight together.
public struct WeaveDrawnState: Sendable, Equatable {
    /// The level's fingerprint, so that a new level counts as a change.
    public let levelFingerprint: String
    /// The state to draw: the preview, else the play's.
    public let state: WeaveState
    /// The highlight, or nil.
    public let highlight: WeaveHighlight?

    /// A drawn state. Cost: O(1).
    public init(levelFingerprint: String, state: WeaveState, highlight: WeaveHighlight? = nil)
}

/// One piece of feedback: a cue name or a text.
public enum WeaveFeedback: Sendable, Equatable {
    /// The cue of a refusal; the presenter draws it, also in its Reduce Motion form.
    case cue(ActionRejected.Cue)
    /// A text for VoiceOver and the status line.
    case announce(String)
}

/// What one input produced. `actions` holds 0 or 1 action.
public struct WeaveInteractionOutput: Sendable, Equatable {
    /// The actions for the caller to apply: 0 or 1.
    public var actions: [WavefrontWeaverAction]
    /// The selection after the input.
    public var selection: WeaveSelection?
    /// The pending step after the input.
    public var pending: WeavePendingStep?
    /// Whether this input moved or reset the camera.
    public var cameraChanged: Bool
    /// Cues and texts in order.
    public var feedback: [WeaveFeedback]

    /// An output with the given fields. Cost: O(1).
    public init(actions: [WavefrontWeaverAction] = [], selection: WeaveSelection? = nil,
                pending: WeavePendingStep? = nil, cameraChanged: Bool = false, feedback: [WeaveFeedback] = [])
}

/// The pure touch, key and accessibility controller of one level. Deterministic: no clock, screen or random source.
public struct WavefrontWeaverInteraction: Sendable {
    /// The level played.
    public let level: WavefrontWeaverLevel
    /// The checked settings.
    public private(set) var settings: WeaveInputSettings
    /// The selection, or nil.
    public internal(set) var selection: WeaveSelection?
    /// The shared session: flow, orbit, pointers and carry.
    var session: CarrySession<WeaveControl, WeaveStep>

    /// A controller at the authored view of `snapshot` for the view's `aspect`, nothing selected. Cost: O(parts).
    public init(level: WavefrontWeaverLevel, snapshot: WavefrontSceneSnapshot,
                settings: WeaveInputSettings = .standard, aspect: Double = 1)

    /// Uses `settings` from the next event on. Cost: O(1).
    public mutating func setSettings(_ settings: WeaveInputSettings)

    /// The step of the carry in progress, or nil; after a change of the play it stays until the next event, which ends
    /// it and sends nothing. Cost: O(1).
    public var pending: WeavePendingStep?
    /// The bounded orbit. Cost: O(1).
    public var orbit: BoundedOrbit
    /// The one camera of picking and drawing. Cost: O(1).
    public var camera: OrbitCamera

    /// `WavefrontWeaverField.applied` of the pending step to the play's state; nil without one, for a step the rules
    /// would refuse (no steps left included), or for a play of another level, one that has ended or one that changed
    /// since the touch-down.
    public func previewState(_ play: WavefrontWeaverPlay) -> WeaveState?
    /// What is lit now, or nil: the selection; only the piece in use while a two-control source is dragged. O(1).
    public var highlight: WeaveHighlight?
    /// The state to give the pacer: the preview or the play's state, with the highlight.
    public func drawnState(_ play: WavefrontWeaverPlay) -> WeaveDrawnState

    /// One pointer event in points, with the snapshot shown, the play and the caller's tick. At most one pick.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: WavefrontSceneSnapshot,
                                play: WavefrontWeaverPlay, tick: Int) -> WeaveInteractionOutput
    /// Runs the tap timeouts up to `now`.
    public mutating func time(now: Double) -> WeaveInteractionOutput
    /// A system cancel: the pending step goes, nothing is sent.
    public mutating func cancel() -> WeaveInteractionOutput
    /// Frames the orbit for `viewport` between touches.
    public mutating func reframe(viewport: Vec2)

    /// The action of `step` of source `source` at `tick`, legal or not; nil for an unknown source. Cost: O(1).
    public static func action(source: Int, step: WeaveStep, level: WavefrontWeaverLevel,
                              tick: Int) -> WavefrontWeaverAction?
    /// The feedback after `play` accepted `action`: the reading and the board, the selection's reading, or the check.
    public func accepted(_ action: WavefrontWeaverAction, play: WavefrontWeaverPlay) -> [WeaveFeedback]
    /// The feedback after `play` refused `action`: the cue, then the text of the table when it has one.
    public func rejected(_ rejection: ActionRejected, action: WavefrontWeaverAction,
                         play: WavefrontWeaverPlay) -> [WeaveFeedback]
}
```

Rules:
- **One touch.** At `session.beginsTouch(event)` with a usable snapshot and play, the controller frames the orbit, keeps
  the snapshot, the play and the viewport, and cuts the pickables (cached by state, tier and detail). `usable` means:
  both belong to this level.
- **What ends a carry.** Before an event is run, a play whose `state`, `moves` or `outcome` differ from the
  touch-down's, or another viewport, calls `session.forget()`. `command` and `accessibility` call it first, for every
  command. The release then sends nothing. The selection stays, unless the level is another one.
- **Drag state (internal).** The touch-down point, the last point, the dial travel, the twist or nil, and the
  candidates. The first `dropTarget` call measures candidates and twist.
  - ball: `WeaveStepChooser.axis(finger − down, …)` as `.move(axis)`;
  - dial: travel grows by `twist.travel(at: finger, delta: finger − last)`, or is `finger.x − down.x`; then
    `SteppedDrag.steps(travel:stepTravel:limit: 1)`; 0 is nil; otherwise `.turn(±1)`;
  - fixed: nil.
- **Events.**

  | Event | Effect |
  |---|---|
  | `.select(s)`, next event `.hover` | selects the source; no text |
  | `.select(s)` | selects and reads |
  | `.hover(nil)` right after `.select(.fixed(k))` | `.cue(.lockSource)`, `fixedText(k)` |
  | `.hover` otherwise | nothing: `pending` follows the session |
  | `.drop(s, step)` | one action from `action(source:step:level:tick:)` |
  | `.cancelCarry` | nothing sent |
  | `.clearSelection` | selection nil |
  | `.explain` | `endedText`; the flow gives it for every source, fixed ones too, once per gesture |
  | `.blocked` | does not occur: no `.blockedSource` is given |

  With `session.suppressed` the touch selects, clears, sends and announces nothing. A command in that time still does.
- **Preview.** Nil when `play.moves >= level.budget`, because the rules would refuse the step.
- **Highlight.** `.all`, but `.ball` or `.dial` while a source with two controls is carried.
- **accepted.** Move, turn: the source's reading, then `boardText`. Undo, redo, restart: the selection's reading, if
  any. Commit: `commitText`.
- **rejected.** `.cue(rejection.cue)` first, also when it is `.none`; then the text, if any.
- `WeaveInteractionOutput` always carries the controller's current selection and pending step.

## Input map — `Scene/WavefrontWeaverInputMap.swift`

```swift
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore

/// The tag of this game's input settings; its reason code is "r3-g18.input".
public enum WeaveInputGame: TwistInputGame {
    /// "r3-g18.input".
    public static var inputReasonCode: String { get }
}

/// A refused input setting: `setting(name:value:)`, the shared error of the twist settings.
public typealias WeaveInputError = TwistInputError<WeaveInputGame>

/// The checked input settings.
public struct WeaveInputSettings: Sendable, Equatable {
    /// The range of `moveFraction`.
    public static let moveFractionRange: ClosedRange<Double> = 0.25...1
    /// 0.5, 24, 22, 0.5, no increased contrast.
    public static let standard: WeaveInputSettings
    /// The share of the drawn step a drag must cover.
    public let moveFraction: Double
    /// The three shared values, checked by `TwistInputSettings`.
    public let twist: TwistInputSettings<WeaveInputGame>
    /// Points of arc or of screen x per dial step; read from `twist`.
    public var stepTravel: Double
    /// Points of the near-miss fallback; read from `twist`.
    public var touchRadius: Double
    /// The highlight gain without increased contrast; read from `twist`.
    public var highlightGain: Double
    /// The caller's increased-contrast flag.
    public let increasedContrast: Bool

    /// Checked settings; the first refused field, in this order, is named (`moveFraction`, then those of `twist`).
    /// Cost: O(1).
    public init(moveFraction: Double = 0.5, stepTravel: Double = 24, touchRadius: Double = 22,
                highlightGain: Double = 0.5, increasedContrast: Bool = false) throws(WeaveInputError)

    /// The gain to draw with: 1 with increased contrast, else `highlightGain`. Cost: O(1).
    public var drawnGain: Double
}

/// The closed set of non-touch inputs.
public enum WeaveKeyCommand: Sendable, Equatable {
    /// The next or previous source, wrapping, fixed ones included.
    case nextSource, previousSource
    /// The next or previous mark, targets first.
    case nextMark, previousMark
    /// Moves the selected source one cell along the axis.
    case move(LatticeAxis)
    /// Turns the selected source's dial by ±1.
    case turn(direction: Int)
    /// Clears the selection and any pending step.
    case clearSelection
    /// The shared history commands.
    case undo, redo, restart, check, resetView
}

/// Keys, accessibility controls, readings and texts: one fixed English table. Pure.
public enum WavefrontWeaverInputMap {
    /// "Select a source first".
    public static let selectSourceFirst: String = "Select a source first"
    /// "This lattice has one layer".
    public static let oneLayer: String = "This lattice has one layer"
    /// "No arrangement draws this contour".
    public static let impossibleText: String = "No arrangement draws this contour"
    /// The shared history map.
    public static let history: SceneHistoryCommandMap<WeaveKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)
    /// The key table of FR-R03G1806-008, the shared history rows last.
    public static let bindings: [SceneKeyBinding<WeaveKeyCommand>]
    /// The command of a key press, or nil. Cost: O(keys).
    public static func command(input: String, modifiers: SceneKeyModifiers) -> WeaveKeyCommand?
    /// The name of a move: "Move right", "left", "back", "forward", "up", "down" for +x, −x, +y, −y, +z, −z.
    public static func moveName(_ axis: LatticeAxis) -> String
    /// The directions the lattice has: both of every axis longer than one cell, +x, −x, +y, −y, +z, −z.
    public static func directions(_ level: WavefrontWeaverLevel) -> [LatticeAxis]

    /// One element per source (100 + k), target (400 + i) and forbidden cell (500 + i) with its reading.
    public static func controls(level: WavefrontWeaverLevel, play: WavefrontWeaverPlay) -> [ObjectControl]
    /// The label of a selection: "Source k", "Target k", "Forbidden cell k". Cost: O(1).
    public static func label(_ selection: WeaveSelection) -> String
    /// The reading of a selection at `state`; numbers count from 0 as in the Core's texts; "" for an unknown part.
    public static func value(_ selection: WeaveSelection, level: WavefrontWeaverLevel, state: WeaveState) -> String
    /// "n of m targets bright" and, if any, "f forbidden cells burning".
    public static func boardText(level: WavefrontWeaverLevel, state: WeaveState) -> String

    /// "Source k is anchored and its dial is locked". Cost: O(1).
    public static func fixedText(_ source: Int) -> String
    /// The text of a refusal, or nil for `staleTick`. Cost: O(1).
    public static func refusalText(_ reason: ActionRejected.Reason, action: WavefrontWeaverAction?,
                                   play: WavefrontWeaverPlay) -> String?
    /// The text after a check, or nil for an open play. Cost: one judgement.
    public static func commitText(_ outcome: WavefrontWeaverPlay.Outcome, level: WavefrontWeaverLevel,
                                  state: WeaveState) -> String?
    /// The text of a play that has ended. Cost: O(1).
    public static func endedText(_ outcome: WavefrontWeaverPlay.Outcome) -> String
}

extension WavefrontWeaverInteraction {
    /// Applies one key command: at most one action. A carry or a press on an object ends first (`session.forget()`). A
    /// selecting command reads what it selects. Cost: at most one reading.
    public mutating func command(_ command: WeaveKeyCommand, play: WavefrontWeaverPlay,
                                 tick: Int) -> WeaveInteractionOutput
    /// Performs an accessibility action on element `id`. `activate` selects and reads; an adjustment or a named move
    /// selects the source of `id`, then goes through `command(_:play:tick:)`. A carry ends first.
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: WavefrontWeaverPlay,
                                       tick: Int) -> WeaveInteractionOutput
}
```

Keys: Tab and Shift-Tab sources; `c` and Shift-`c` marks; `SceneKeyInput.rightArrow` / `leftArrow` +x / −x; `upArrow` /
`downArrow` +y / −y; `]` / `[` +z / −z; `.` / `,` turn +1 / −1; `escape` clear; then `history.bindings`. With nothing of
the kind selected, a forward key takes the first and the Shift form the last (`SceneSelectionCycle`).

Answers of a move or turn key, in this order: nothing or a mark selected, `selectSourceFirst`; a layer key with one
layer, `oneLayer`; an ended play, `endedText`; an anchored source or a locked dial, `.cue(.lockSource)` and the reason's
text; else the action. The first four send nothing.

Texts:

| Text | Words |
|---|---|
| source reading | "at (x, y, z), phase p of 12, movable or anchored, turns or locked" |
| target reading | "at (x, y, z), bright node or dark", then per source ", source k arrives at a of 12" |
| forbidden reading | "at (x, y, z), burning or quiet", then per source ", source k arrives at a of 12" |
| after a step | "n of m targets bright", then ", f forbidden cells burning" when f > 0; "1 forbidden cell burning" |
| failed check | "Not solved yet — target i at (x, y, z) is dark", or "… forbidden cell i at (x, y, z) is burning" |
| `blockedCell` | "That cell is taken"; "The lattice ends there" when the neighbour lies outside |
| `anchoredSource`, `lockedPhase` | "Source k is anchored"; "The dial of source k is locked" |

Numbers k and i and the cells count from 0. The parts of a reading are joined by ", ".

Element kinds: a source whose dial turns is `.adjustable`, another source `.button`, a mark `.staticElement`. `activate`
selects and reads. `increment` and `decrement` turn by +1 and −1. A named action is a move or a history command.

## Highlight — `Scene/WeaveShading.swift` (changed)

```swift
extension WeaveShading {
    /// The role colour a highlight adds to a class; zero for bed, rock, shell, beads and backdrop. Cost: O(1).
    public static func highlightRole(_ part: WeavePartClass, look: WeaveLook, source: Int) -> SIMD3<Double>

    /// The linear colour of a class; `highlight` is the gain, 0 is bit-equal to R03-G18-05 (exists; one new argument).
    public static func colour(_ part: WeavePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: WeaveLook, variety: WeaveVariety, source: Int, v: Double,
                              gain: Double, highlight: Double = 0) -> SIMD3<Double>
}
```

With k = `SelectionHighlight.strength(highlight)` above 0 and a role above zero:
- capped class: `capLuminance(capped + role · k, cap: raisedCap(class cap))`;
- `ringBlaze`: `saturatedIfWhite(colour + role · k, role: role)`.

`WeaveShading.constants` does not change, so the look digest does not change.

## iOS drawing — `Experience/WavefrontWeaverShaders.swift`, `WavefrontWeaverLitDrawing.swift` (changed)

```swift
extension WavefrontWeaverShaders {
    /// The marks program with `WW_HIGHLIGHT`: class 6.
    static let marksHighlightProgram: Int
    /// The source program with `WW_HIGHLIGHT`: class 7.
    static let sourceHighlightProgram: Int
    /// The class order with the variants right after their base classes: 5, 0, 2, 7, 3, 1, 6, 4.
    static let drawOrder: [Int]
    /// The highlight variant of `classIndex`, nil when it has none. Cost: O(1).
    static func highlightVariant(of classIndex: Int) -> Int?
}

extension WavefrontWeaverLitDrawing {
    /// Lights `highlight` from the next frame on; nil or a gain of 0 draws the R03-G18-05 picture. No GL call.
    public func setHighlight(_ highlight: WeaveHighlight?, gain: Double)
}

extension WavefrontWeaverGeometryDrawing {
    /// The camera to draw with; nil draws the authored view of the snapshot, as in R03-G18-04. No GL call. O(1).
    public var camera: OrbitCamera? { get set }
}
```

- The lit drawing's `camera` setter passes each change to a running `fallback`, and `unlitDrawing()` gives the new flat
  drawing the camera of that moment. Both are needed: a fallback may start after an orbit.

- `WeaveProgram` keeps its six cases and its order. The lit drawing draws in the order of
  `WavefrontWeaverShaders.drawOrder` instead of `WeaveProgram.drawOrder` (`WavefrontWeaverLitDrawing.swift:382`); the
  test seam `drawOrderForTesting` still comes first. With nothing selected no part has class 6 or 7, so the order drawn
  is the old one. (Corrected at tasks, 2026-12-27.) `partMain` and `functions(program:)` keep their text; the variants
  use a second `main` and one more function block.
- The variant's fragment strength is `vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh,
  code)`. `code` is the vertex code for a source and `ww_cell(v_world)` for a mark.
- `HighlightUniforms.set(_:strength:codes:)` is called for every variant draw.
- A selection the level does not have, an uncoded source and the unlit fallback draw no highlight.
- A change of the lit piece alone changes uniforms only. A change of the lit part publishes the part list again with
  `partsChanged: true`, because the keys stay equal.

## Frame driver — `Experience/WavefrontWeaverFrameDriver.swift`

```swift
/// What one drawn frame needs from the caller.
public struct WeaveFrameInput: Sendable, Equatable {
    /// The frame number at 60 per second.
    public let frame: Int
    /// The caller's beat.
    public let beat: Int
    /// The state wanted now: `WavefrontWeaverInteraction.drawnState(_:)`.
    public let wanted: WeaveDrawnState
    /// The controller's camera.
    public let camera: OrbitCamera
    /// The highlight gain: `WeaveInputSettings.drawnGain`.
    public let gain: Double
    /// The system's Reduce Motion.
    public let reduceMotion: Bool
    /// The system's Reduce Flashing.
    public let reduceFlashing: Bool

    /// The input of one frame. Cost: O(1).
    public init(frame: Int, beat: Int, wanted: WeaveDrawnState, camera: OrbitCamera, gain: Double,
                reduceMotion: Bool, reduceFlashing: Bool)
}

/// Hands each frame's values to the lit drawing and spaces the changes of the drawn state by 10 frames.
@MainActor
public final class WavefrontWeaverFrameDriver {
    /// The drawing of the shown level.
    public private(set) var drawing: WavefrontWeaverLitDrawing
    /// The pacer; it outlives a level change.
    public private(set) var pacer: DrawnStatePacer<WeaveDrawnState>

    /// A driver of `drawing` that has drawn nothing. Cost: O(1).
    public init(drawing: WavefrontWeaverLitDrawing)

    /// Whether a new state would be drawn on `frame`; a replay or hint asks this before its next step. Cost: O(1).
    public func isReady(at frame: Int) -> Bool

    /// Takes the drawing of a new level when ready and records what it shows (its level and state, no highlight) as
    /// drawn on `frame`, so the next change is at least 10 frames later; false, with nothing changed, while the last
    /// change is too recent.
    public func replace(_ drawing: WavefrontWeaverLitDrawing, at frame: Int) -> Bool

    /// Passes camera, beat and Reduce settings on, and the wanted state in its turn. Returns the drawn state.
    /// A wanted state of another level than the drawing's is not given to the pacer; the answer is then the state drawn
    /// last or, before any, the drawing's own level and state without a highlight. No GL call.
    @discardableResult
    public func advance(_ input: WeaveFrameInput) -> WeaveDrawnState
}
```

- `drawing.update(state:)` and `setHighlight` are called only when the pacer's answer changes; a changed gain is applied
  on the next frame. A refused update (`update(state:)` returns nothing; the driver reads `sceneReason`) is counted and
  not repeated.
- Order in a frame: `replace` when a level waits, then `advance`, then the render callback. The next pick uses
  `drawing.litContent`, the snapshot drawn.

## Input view — `Experience/WavefrontWeaverInputView.swift`

```swift
/// The input view of one level at a time; element name "wavefront-weaver-input".
@MainActor
public final class WavefrontWeaverInputView: SceneInteractionView<WavefrontWeaverInteraction> {
    /// The settings of new interactions.
    public private(set) var settings: WeaveInputSettings
    /// The controller, nil before the first update.
    public var interaction: WavefrontWeaverInteraction? { get }
    /// The level of the last update.
    public private(set) var level: WavefrontWeaverLevel?

    /// A view with `settings`. Nothing is delivered before the first update.
    public init(settings: WeaveInputSettings = .standard)
    /// Uses `settings` from the next event on, in the running interaction too.
    public func setSettings(_ settings: WeaveInputSettings)
    /// Hands over the level, the snapshot being drawn and the play. Another level starts a new interaction.
    public func update(level: WavefrontWeaverLevel, snapshot: WavefrontSceneSnapshot, play: WavefrontWeaverPlay,
                       tick: Int? = nil)
    /// The elements of `WavefrontWeaverInputMap.controls`, framed by `elementPickables`.
    public override func elementModel() -> [SceneElement]
    /// The title of a key command.
    public nonisolated static func title(_ command: WeaveKeyCommand) -> String
}
```

It also answers what every `SceneInteractionView` asks of its game: `keyBindings`, `keyTitle(_:)` and
`resetViewCommand` (the command behind the container's "Reset view" action).

The file also conforms `WavefrontWeaverInteraction` to `SceneInteractionDriving` and `TwistSelectionState`, and
`WeaveInteractionOutput` to `TwistSelectionOutput`, as `ColorVaultsInputView.swift` does.

## What the caller does (R03-G18-10; here the simulator tests)

1. Applies each action to its play, then calls `accepted` or `rejected` and speaks the texts.
2. On every frame builds a `WeaveFrameInput` from `drawnState(play)`, `camera` and the system settings, and calls
   `advance`.
3. Hands the drawn snapshot (`drawing.litContent`, not a waiting one) and the play back through
   `update(level:snapshot:play:tick:)`: after every `advance`, and at once after an applied action, before the next
   event.
4. For a new level makes a new drawing and calls `replace(_:at:)` until it answers true. Only then it hands the new
   level, its snapshot and its play to the input view, in the same frame.
