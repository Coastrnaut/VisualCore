# Contract: Photon Orchard interaction (R03-G17-06)

Plan of 2026-12-27; nothing here is built. The pure blocks (types, picking, controller, input map, shading) were
type-checked against the built modules of `PhotonOrchardCore`, `PhotonOrchardScene` and VisualCore on 2026-12-27
(Swift 6 mode, macOS, bodies stubbed, together with [shared.md](shared.md)). The iOS blocks were compared with the
source by reading only. `OrchardDrawnState` gained its fingerprint at checklist, after that check. Bodies are left out;
a `private` or internal helper is named only where a test needs it.

Paths are under `Packages/ExperiencesRound03/PhotonOrchard/`.

## Value types

`OrchardControl` and `OrchardPick` stand in `Scene/PhotonOrchardPicking.swift`, the rest in
`Scene/PhotonOrchardInteraction.swift` (both new).

```swift
/// What a touch can name in an orchard.
///
/// Range: prism k in 0 ..< P, fruit i in 0 ..< F, lantern e in 0 ..< E, leaf l in 0 ..< L of the level. Cost: O(1).
public enum OrchardControl: Sendable, Hashable {
    /// Prism `k` as a whole, body and pointer.
    case prism(Int)
    /// Fruit `i` with its badge and marks.
    case fruit(Int)
    /// Lantern `e` with its badge and marks.
    case lantern(Int)
    /// Leaf `l`: read, never selected.
    case leaf(Int)
}

/// The result of a pick: a control, a part that only blocks, or nothing (empty space and the ground).
///
/// Range: controls of the touch-down snapshot's level. Cost: O(1).
public enum OrchardPick: Sendable, Equatable {
    /// A named object.
    case control(OrchardControl)
    /// An uncoded or uncut part without a single owner.
    case blocker
    /// Nothing under the touch.
    case none
}

/// The selected object.
///
/// Range: as ``OrchardControl`` without leaves. Cost: O(1).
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
/// Range: a turnable prism and a count of −1 or +1. Cost: O(1).
public struct OrchardPendingTurn: Sendable, Equatable {
    /// The prism's index.
    public let prism: Int
    /// −1 or +1.
    public let count: Int

    /// A pending turn with these values. Cost: O(1).
    public init(prism: Int, count: Int)
}

/// One answer to the player: a cue of the rules or a text to announce.
///
/// Range: any. Cost: O(1).
public enum OrchardFeedback: Sendable, Equatable {
    /// A visual cue of `ActionRejected`.
    case cue(ActionRejected.Cue)
    /// A text for the announcement channel.
    case announce(String)
}

/// What one input produced.
///
/// Range: at most one action. Cost: O(1).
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

    /// An output with these values. Cost: O(1).
    public init(actions: [PhotonOrchardAction] = [], selection: OrchardSelection? = nil,
                pending: OrchardPendingTurn? = nil, cameraChanged: Bool = false,
                feedback: [OrchardFeedback] = [])
}

/// The state whose drawn changes are spaced (FR-R03G1706-011): the level, the shown setting and the selection.
///
/// Range: a board setting of the level and an object of it. Cost: O(prisms) to compare.
public struct OrchardDrawnState: Sendable, Equatable {
    /// The level's fingerprint: a new level is a change even with equal directions.
    public let levelFingerprint: String
    /// The preview's setting while a turn is pending, else the play's.
    public let setting: PhotonSetting
    /// The highlighted object.
    public let selection: OrchardSelection?

    /// A drawn state with these values. Cost: O(1).
    public init(levelFingerprint: String, setting: PhotonSetting, selection: OrchardSelection? = nil)
}
```

## Picking (`Scene/PhotonOrchardPicking.swift`, new)

```swift
/// Pickables, ring and touch-down targets of Photon Orchard.
public enum PhotonOrchardPicking {
    /// Pickable and element id of prism 0; prism k is 100 + k.
    public static let prismBase: Int = 100
    /// Pickable and element id of fruit 0; fruit i is 200 + i.
    public static let fruitBase: Int = 200
    /// Pickable and element id of lantern 0; lantern e is 300 + e.
    public static let lanternBase: Int = 300
    /// Pickable id of leaf 0; leaf l is 400 + l.
    public static let leafBase: Int = 400
    /// Pickable id of the merged parts that only block.
    public static let blockerID: Int = 900
    /// Pickable id of the ground slab, present only when the eye is below its top.
    public static let groundID: Int = 901
    /// The ring's axis, world (1, 1, 1). The directions +x, +y, +z, −x, −y, −z run counter-clockwise about it.
    public static let twistAxis: Vec3 = Vec3(1, 1, 1)
    /// The ring's radius: `PhotonOrchardSceneCompiler.pointerReach` · √(2/3), about 0.327.
    public static let twistRadius: Double =
        PhotonOrchardSceneCompiler.pointerReach * (2.0 / 3.0).squareRoot()
    /// The ring's least extent and the reach of its dead centre, 8 points.
    public static let centreReach: Double = 8

    /// The pickable id of a control. Range: nil outside the level. Cost: O(1). Deterministic.
    public static func id(_ control: OrchardControl, level: PhotonOrchardLevel) -> Int?

    /// The pickables of a snapshot without the ground: prisms whole, fruits and lanterns cut by their part codes,
    /// leaves as equal slices, uncut parts merged under ``blockerID``. Beams and crowns give none.
    ///
    /// Range: at most 34 (8 + 6 + 4 + 16; a blocker replaces at least two pieces). Cost: O(vertices). Deterministic.
    public static func pickables(_ snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel) -> [Pickable]

    /// The pickables that frame the accessibility elements: ``pickables(_:level:)`` of prisms, fruits and lanterns.
    ///
    /// Range: at most 18. Cost: O(vertices). Deterministic.
    public static func elementPickables(_ snapshot: PhotonSceneSnapshot,
                                        level: PhotonOrchardLevel) -> [Pickable]

    /// The object under a touch: the nearest surface, else the nearest prism, fruit or lantern within `touchRadius`
    /// points. The ground joins the list only when the eye is below the slab's top, and then reads as nothing.
    ///
    /// Range: any finite touch. Cost: one pick over at most 35 pickables. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PhotonOrchardLevel, snapshot: PhotonSceneSnapshot,
                            touchRadius: Double) -> OrchardPick

    /// The ring twist of a prism, nil when its extent is under ``centreReach`` points or the ring is edge on.
    ///
    /// Range: nil outside the level. Cost: O(1). Deterministic.
    public static func twist(prism: Int, level: PhotonOrchardLevel, viewport: Vec2,
                             camera: OrbitCamera) -> RingTwist?

    /// The gesture target of a pick, without its ring: a turnable prism `.control` with limit 1, a pinned one with
    /// limit 0, every other object `.selectable`.
    ///
    /// Range: any pick. Cost: O(pinned). Deterministic.
    public static func target(_ pick: OrchardPick, level: PhotonOrchardLevel) -> TwistTarget<OrchardControl>
}
```

Rules:
- `pick` calls `ScenePicker.touchHit(touch:viewport:camera:among:touchRadius:fallbackEligible:)` once. Only ids 100 …
  399 are eligible for the reach; leaves (400 …), the blocker (900) and the ground (901) are not.
- `touchHit` returns a surface hit before it looks at the reach. A ground slab in the list would therefore swallow
  every near miss. The ground is left out of `pickables` and joins only when `camera.eye.y` is below
  `PhotonOrchardSceneCompiler.groundThickness` (0.10); a hit on 901 reads as `.none`.
- `twist` is `RingTwist(centre: PhotonOrchardSceneCompiler.cellCentre(cell, level), axis: twistAxis, radius:
  twistRadius, camera:, viewport:, minimumExtent: centreReach)`. The controller then asks
  `usable(at: touch, touchRadius: centreReach)` once, at the touch-down; nil means screen +x travel for the whole
  gesture. Later moves that end within the 8 points travel 0.
- `target` never gives a ring. The controller adds it, so a pick can be tested without a camera.

## Controller (`Scene/PhotonOrchardInteraction.swift`)

```swift
/// The gesture controller of Photon Orchard: pointer events, commands and accessibility actions in, rule actions,
/// camera, selection, pending turn and feedback out. A value without clock, random source or screen.
public struct PhotonOrchardInteraction: Sendable {
    /// The level played.
    public let level: PhotonOrchardLevel
    /// The input settings.
    public let settings: OrchardInputSettings
    /// The selected object.
    public internal(set) var selection: OrchardSelection?
    /// The turn a release would send.
    public internal(set) var pending: OrchardPendingTurn?
    /// The shared twist session (`TwistTouchHandling`).
    public var session: TwistControlSession<OrchardControl>
    /// The last play seen (`TwistTouchHandling`).
    public var lastState: PhotonOrchardPlay?
    /// The last tick seen (`TwistTouchHandling`).
    public var lastTick: Int = 0

    /// A controller at the authored view with nothing selected. Cost: O(level). Deterministic.
    public init(level: PhotonOrchardLevel, snapshot: PhotonSceneSnapshot, settings: OrchardInputSettings = .standard,
                aspect: Double = 1)

    /// The bounded orbit. Cost: O(1).
    public var orbit: BoundedOrbit

    /// The camera picking uses; the drawing must be given the same one. Cost: O(1).
    public var camera: OrbitCamera

    /// The previewed setting while a turn is pending, else nil. Cost: O(prisms). Deterministic.
    public func previewSetting(_ play: PhotonOrchardPlay) -> PhotonSetting?

    /// The state the picture should show: this level's fingerprint, the previewed or played setting and the selection.
    /// The presenter gives it to the drawn-state pacer; the controller itself never waits. Cost: O(prisms).
    /// Deterministic.
    public func drawnState(_ play: PhotonOrchardPlay) -> OrchardDrawnState

    /// Handles one pointer event; `snapshot` is the one drawn now, `play` the current play, which may be newer.
    /// Range: non-finite input is ignored. Cost: one pick at the first touch-down.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PhotonSceneSnapshot,
                                play: PhotonOrchardPlay, tick: Int) -> OrchardInteractionOutput

    /// Lets pending recognizers time out at `now` seconds. Cost: O(1). Deterministic.
    public mutating func time(now: Double) -> OrchardInteractionOutput

    /// Drops the running gesture without an action. Cost: O(1). Deterministic.
    public mutating func cancel() -> OrchardInteractionOutput

    /// Fits the framing to a new viewport and keeps a moved orbit. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2)

    /// The action of a release: `SteppedCommit.unitStep` on the direction 0 … 5 with 6 places. Range: nil for a
    /// count of 0, a pinned prism or one outside the level. Cost: O(prisms). Deterministic.
    public static func commitAction(prism: Int, count: Int, level: PhotonOrchardLevel, setting: PhotonSetting,
                                    tick: Int) -> PhotonOrchardAction?

    /// The feedback of an applied action (spec §Replay, "After an accepted action"). Cost: one readout.
    public func accepted(_ action: PhotonOrchardAction, play: PhotonOrchardPlay) -> [OrchardFeedback]

    /// The feedback of a refused action: its cue, then its text if it has one. Never retries. Cost: O(1).
    public func rejected(_ rejection: ActionRejected, action: PhotonOrchardAction,
                         play: PhotonOrchardPlay) -> [OrchardFeedback]

    /// Applies the events of the shared flow (`TwistTouchHandling`). Cost: O(events). Deterministic.
    public mutating func apply(_ result: TwistGestureOutput<OrchardControl>, state: PhotonOrchardPlay?,
                               tick: Int) -> OrchardInteractionOutput

    /// Forgets the selection (`TwistTouchHandling`). Cost: O(1).
    public mutating func clearTouchSelection()

    /// The output of an input that changed nothing (`TwistTouchHandling`). Cost: O(1).
    public func twistIdleOutput() -> OrchardInteractionOutput

    /// Runs one key or button command. A running sweep or a press on an object ends first (see below). A selecting
    /// command announces the reading; a turn of a pinned prism answers with its cue and text, also on an ended level.
    /// Cost: O(prisms) or one readout. Deterministic.
    public mutating func command(_ command: OrchardKeyCommand, play: PhotonOrchardPlay,
                                 tick: Int) -> OrchardInteractionOutput

    /// Runs one accessibility action on element `id`: activate selects and reads, an adjustment selects its prism and
    /// turns it, a named action runs its command. A running sweep ends first. Cost: as ``command(_:play:tick:)``.
    /// Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: PhotonOrchardPlay,
                                       tick: Int) -> OrchardInteractionOutput
}

extension PhotonOrchardInteraction: TwistTouchHandling {}

extension OrchardInteractionOutput: TwistTouchOutput {}
```

`pending` has an internal setter over the shared session, as in Color Vaults. Internal, for tests: `pickCache`
(`ScenePickCache<OrchardPickKey>`, `OrchardPickKey` (new) = level fingerprint, setting, tier and detail tier of the
snapshot).

**Commands during a touch.** `command` and `accessibility` begin with `session.endForCommand()` (lift L5,
[shared.md](shared.md)), before anything else, for every command. It discards the pending turn of the sweep and makes
the gesture inert (`TwistControlGesture.makeInert()`, `TwistControlGesture.swift:226`). Clearing `pending` alone is not
enough, because the gesture restates its count on release and gives `.commit`. The phase stays inert until the last
finger lifts. (Corrected at tasks, 2026-12-27.)

## Commands, elements, readings and settings (`Scene/PhotonOrchardInputMap.swift`, new)

```swift
/// Photon Orchard's tag of the shared twist input settings. Range: never instantiated. Cost: O(1).
public enum OrchardInputGame: TwistInputGame {
    /// "r3-g17.input". Range: fixed. Cost: O(1). Deterministic.
    public static var inputReasonCode: String { "r3-g17.input" }
}

/// Why an input setting was refused (the shared error with the reason code "r3-g17.input").
public typealias OrchardInputError = TwistInputError<OrchardInputGame>

/// The tunable values of the interaction (the shared settings; standard 24, 22 and 0.5).
public typealias OrchardInputSettings = TwistInputSettings<OrchardInputGame>

/// The keyboard, button and accessibility commands of Photon Orchard.
///
/// Range: thirteen kinds; `turn(direction:)` carries +1 or −1. Cost: O(1). Deterministic.
public enum OrchardKeyCommand: Sendable, Equatable {
    /// Select the next prism (Tab), wrapping, pinned included.
    case nextPrism
    /// Select the previous prism (Shift-Tab), wrapping.
    case previousPrism
    /// Select the next fruit (F), wrapping.
    case nextFruit
    /// Select the previous fruit (Shift-F), wrapping.
    case previousFruit
    /// Select the next lantern (L), wrapping.
    case nextLantern
    /// Select the previous lantern (Shift-L), wrapping.
    case previousLantern
    /// Turn the selected prism by +1 (→) or −1 (←).
    case turn(direction: Int)
    /// Clear the selection and the pending turn (Escape).
    case clearSelection
    /// Undo (⌘Z).
    case undo
    /// Redo (⇧⌘Z).
    case redo
    /// Restart (⌘R).
    case restart
    /// Check, the rules' commit (Space).
    case check
    /// Return to the authored view (0).
    case resetView
}

/// Keys, elements, readings and texts of Photon Orchard.
public enum PhotonOrchardInputMap {
    /// "Select a prism first".
    public static let selectPrismFirst: String = "Select a prism first"
    /// "No setting ripens this orchard".
    public static let impossibleText: String = "No setting ripens this orchard"
    /// The five shared history commands mapped onto ``OrchardKeyCommand``.
    public static let history: SceneHistoryCommandMap<OrchardKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)
    /// The key table: Tab, ⇧Tab, F, ⇧F, L, ⇧L, →, ←, Escape, then the five rows of ``history``; 14 rows.
    public static let bindings: [SceneKeyBinding<OrchardKeyCommand>] = {
        let rows: [SceneKeyBinding<OrchardKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextPrism),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousPrism),
            SceneKeyBinding(input: "f", modifiers: [], command: .nextFruit),
            SceneKeyBinding(input: "f", modifiers: [.shift], command: .previousFruit),
            SceneKeyBinding(input: "l", modifiers: [], command: .nextLantern),
            SceneKeyBinding(input: "l", modifiers: [.shift], command: .previousLantern),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .turn(direction: 1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .turn(direction: -1)),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    /// The command of a key press, nil when the table has no such row. Cost: O(14). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> OrchardKeyCommand?

    /// The accessibility controls: prisms (adjustable), fruits, lanterns (static), each with Undo, Redo, Restart and
    /// Check. Range: at most 18. Cost: one readout. Deterministic.
    public static func controls(level: PhotonOrchardLevel, play: PhotonOrchardPlay) -> [ObjectControl]

    /// "Prism k", "Fruit i" or "Lantern e". Cost: O(1). Deterministic.
    public static func label(_ part: OrchardSelection) -> String

    /// The reading without its label (spec §Readings). Range: "" outside the level. Cost: one readout.
    public static func value(_ part: OrchardSelection, level: PhotonOrchardLevel,
                             setting: PhotonSetting) -> String

    /// Label and value as one sentence, nil outside the level. Cost: one readout. Deterministic.
    public static func reading(_ part: OrchardSelection, level: PhotonOrchardLevel,
                               setting: PhotonSetting) -> String?

    /// "Leaf at (x, y, z), blocks light", nil outside the level. Cost: O(1). Deterministic.
    public static func leafText(_ leaf: Int, level: PhotonOrchardLevel) -> String?

    /// "Prism k is pinned". Cost: O(1). Deterministic.
    public static func blockedText(_ prism: Int) -> String

    /// The text of a refusal (spec §Replay table), nil for `staleTick`. Cost: O(1). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: PhotonOrchardAction?,
                                   play: PhotonOrchardPlay) -> String?

    /// The text after a check, nil while the outcome is open. Cost: O(fruits + lanterns). Deterministic.
    public static func commitText(_ outcome: PhotonOrchardPlay.Outcome) -> String?

    /// The text of a sweep on an ended level. Cost: O(1). Deterministic.
    public static func endedText(_ outcome: PhotonOrchardPlay.Outcome) -> String

    /// The highlight gain to draw: 1.0 with Increase Contrast, else the setting's. Cost: O(1). Deterministic.
    public static func highlightGain(_ settings: OrchardInputSettings, increaseContrast: Bool) -> Double
}
```

`command(_:play:tick:)` and `accessibility(_:control:play:tick:)` are written in this file as an extension of the
controller. Element ids are the pickable ids. The key titles are "Next prism", "Previous prism", "Next fruit",
"Previous fruit", "Next lantern", "Previous lantern", "Turn prism forward", "Turn prism back" and "Clear selection";
the history commands keep the shared titles.

## Highlight twin (`Scene/OrchardShading.swift`, edited)

```swift
extension OrchardShading {
    /// The colour a highlight adds to a class: frosted for a prism body and a turning pointer, steel for a pinned
    /// pointer, the object's hue for lantern, badge and crystals, the warn colour for a bruised crystal, zero for
    /// ground, foliage, beams, crowns and backdrop.
    ///
    /// Range: channels 0 … 1. Cost: O(1). Deterministic.
    public static func highlightRole(_ part: OrchardPartClass, hue: Int, look: OrchardLook) -> SIMD3<Double>

    /// A class's colour with a highlight of `strength` added to `plain`, the value of `colour(…)`: capped classes
    /// cap(plain + role · k, 0.40), the ripe crystal `LitShading.saturatedIfWhite(plain + role · k, role:)`.
    ///
    /// Range: `strength` is reduced by `SelectionHighlight.strength`; 0 returns `plain` itself. Cost: O(1).
    public static func highlighted(_ plain: SIMD3<Double>, part: OrchardPartClass, hue: Int, look: OrchardLook,
                                   strength: Double) -> SIMD3<Double>
}
```

`colour(…)` keeps its signature and body, so every R03-G17-05 value and the look digest stay. The highlight is a second
step on its result: for a capped class `colour` already returns the capped colour, which is what the shared rule adds
to. `SelectionHighlight.raisedCap` gives 0.40 for every capped class here (their caps are 0.07 … 0.25).

## Drawing (`Experience/PhotonOrchardLitDrawing.swift`, edited; iOS)

```swift
extension PhotonOrchardLitDrawing {            // members added to the class
    /// The camera to draw with; nil draws the authored view of the snapshot, bit for bit as R03-G17-05. A change that
    /// alters the prisms' far-to-near order hands the bodies over again in the new order and rebuilds nothing.
    ///
    /// Range: a camera of the shared orbit. Cost: O(prisms · log prisms). Deterministic.
    public var camera: OrbitCamera? { get set }

    /// Highlights a prism, fruit or lantern; nil or a gain of 0 draws the R03-G17-05 picture. No GL call.
    ///
    /// Range: any selection; an object the snapshot lacks or a merged part whose codes failed draws none. Cost:
    /// O(parts) when the highlight changed. Deterministic.
    public func setHighlight(_ selection: OrchardSelection?, gain: Double)
}
```

Internal, for tests: `highlighted: OrchardSelection?`, `highlightStrength: Double`,
`highlightCodes(of kind: PhotonPartKind, index: Int) -> ClosedRange<Int>?` (new; nil: draws none) and
`variantKinds: Set<PhotonPartKind>` (new; the kinds whose variant copies are handed). `OrchardLitKey` gains
`var variant: Bool = false`, so its recorded three-argument uses compile unchanged. `releaseGPU()` also empties
`variantKinds`.

`Experience/PhotonOrchardGeometryDrawing.swift` gains the same `public var camera: OrbitCamera?` (nil: the authored
view). The lit drawing passes its own on in three places: in `unlitDrawing()`, which makes the flat drawing when the lit
path fails, with every handed snapshot, and in its `camera` setter.

## Shader variants (`Experience/PhotonOrchardShaders.swift`, edited; iOS, internal)

| Class | Shades as | Covers |
|---|---|---|
| 10 | 2 emitters | codes 2e … 2e + 1 of a selected lantern |
| 11 | 3 prism bodies (translucent) | the selected prism's body, whole part |
| 12 | 4 fruits | codes 2i … 2i + 1 of a selected fruit |
| 13 | 8 pointers | the selected prism's pointer, whole part |

```swift
    /// The highlight variant of a program class: 2 → 10, 3 → 11, 4 → 12, 8 → 13; nil for every other class.
    static func highlightVariant(of program: Int) -> Int?
    /// The class a variant shades as; the class itself for 0 … 8.
    static func baseProgram(of program: Int) -> Int
```

A variant's source is its base's text with `#define PO_HIGHLIGHT` after `PO_PROGRAM`, the includes `vc/highlight.glsl`
and `vc/saturate.glsl`, the three `HighlightUniforms` declarations and
`vec3 po_highlighted(vec3 plain, int cls, float hueStep, float k)`, which mirrors `OrchardShading.highlighted` step for
step. The texts of classes 0 … 8 do not change. Class 9 stays unused: the recorded test of the unknown-class source
asks for class `OrchardProgram.allCases.count`, which is 9 (`PhotonOrchardLookParityTests.swift:482`). For the same
reason `OrchardProgram` gets no new case.

## Input view (`Experience/PhotonOrchardInputView.swift`, new; iOS)

```swift
/// The touch, key and accessibility surface of Photon Orchard on the shared `SceneInteractionView`.
@MainActor
public final class PhotonOrchardInputView: SceneInteractionView<PhotonOrchardInteraction> {
    /// The input settings.
    public let settings: OrchardInputSettings
    /// The controller, nil before the first update.
    public var interaction: PhotonOrchardInteraction? { get }
    /// The level shown.
    public private(set) var level: PhotonOrchardLevel?
    /// The play shown.
    public var play: PhotonOrchardPlay? { get }
    /// A view with these settings and the accessibility identifier "photon-orchard-input".
    public init(settings: OrchardInputSettings = .standard)
    /// Shows a level, the snapshot that is drawn and the play; a new level starts a new controller. Cost: O(level).
    public func update(level: PhotonOrchardLevel, snapshot: PhotonSceneSnapshot, play: PhotonOrchardPlay,
                       tick: Int? = nil)
    /// The elements of `PhotonOrchardInputMap.controls`, framed by the objects' own vertices.
    public override func elementModel() -> [SceneElement]
    /// The title of a key command.
    public nonisolated static func title(_ command: OrchardKeyCommand) -> String
}
```

It also answers what every `SceneInteractionView` asks of its game: `keyBindings`, `keyTitle(_:)` and
`resetViewCommand` (the command behind the container's "Reset view" action).

It conforms `PhotonOrchardInteraction` to `SceneInteractionDriving` and `TwistSelectionState`, and
`OrchardInteractionOutput` to `TwistSelectionOutput`, as `ColorVaultsInputView.swift` does.

## What the caller (R03-G17-10) does

1. applies the actions of an output to its play and calls `accepted` or `rejected`;
2. each frame calls `state(at: frame, wanted: interaction.drawnState(play))` on its one
   `DrawnStatePacer<OrchardDrawnState>` (`init(spacing: 10)`; contract L1 of R03-G18-06) and draws the answer:
   `update(setting:)` and `setHighlight(_:gain:)` from the paced state. The frame index counts at 60 per second;
3. sets `drawing.camera = interaction.camera` every frame; the camera is never paced;
4. passes the drawn snapshot (`drawing.litContent`) with the current play to the input view's `update`;
5. keeps the pacer over a level change: it wants `OrchardDrawnState(levelFingerprint:setting:selection:)` of the new
   level, and swaps the drawing and the input view's level in the frame in which the pacer returns that state;
6. asks `isReady(at:)` before a replay or a hint gives its next step;
7. passes `highlightGain(_:increaseContrast:)` with the system setting;
8. offers `previousPrism`, `nextPrism`, `turn(direction: -1)` and `turn(direction: 1)` as 44-point buttons.
