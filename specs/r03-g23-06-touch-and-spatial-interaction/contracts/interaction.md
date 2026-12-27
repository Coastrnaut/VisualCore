# Contract: R03-G23-06 — Aurora Geode interaction

**Corrected at analyze, 2026-12-27**: A2, A5, A10, A13, A16; the list stands at the end of
[plan.md](../plan.md).

The Swift and GLSL boundary of [plan.md](../plan.md); types are explained in [data-model.md](../data-model.md).
Everything is new unless marked "exists".

**Type check, 2026-12-27.** Every signature below was compiled with stub bodies in a scratch copy of the then HEAD: the
shared part and the Scene part with `swift build -j 2` on macOS, the iOS part with `xcodebuild -jobs 2` for the generic
simulator. The two shared lifts and `AuroraGeodePicture.next` had real bodies; a throw-away test of the lifts and the 49
existing framing and carry tests passed there (51 tests, research D1, D3). The other stubs prove types and conformances,
not behaviour. `allowsSteps` was added at the checklist. At analyze its Scene part was compiled with its real body and a
caller that hands `allowsSteps ? length : 0` to `BlendPacer.paint`; it answered as FR-008 says at, nearer than and
farther than the level camera. The caller with `drawing.pacedLength` (iOS) is compiled by T-002.
In the sources every declaration carries `///` with range, cost and determinism.

## Shared, one VisualCore window

### VisualCoreScenes: the authored view of a framed sphere

```swift
/// The authored direction of a framed scene, and how far a free look may tilt from it.
public struct SphereView: Sendable, Equatable {
    public let yaw: Double
    public let pitch: Double
    /// Inside ± OrbitCamera.pitchLimit; always contains `pitch`.
    public let pitchRange: ClosedRange<Double>
    /// Yaw 0.6, pitch 0.35, −1.2 … 1.2: what every game used before.
    public static let standard: SphereView
    /// Total. Not finite: the standard value. The range is clamped to the limit, the pitch into the range.
    public init(yaw: Double, pitch: Double, pitchRange: ClosedRange<Double>)
}

extension SphereFraming {   // all five exist; each gains the last parameter
    public static func authoredCamera(centre: Vec3, radius: Double, view: SphereView = .standard) -> OrbitCamera
    public static func authoredCamera(centre: Vec3, radius: Double, aspect: Double,
                                      view: SphereView = .standard) -> OrbitCamera
    public static func orbitLimits(centre: Vec3, radius: Double, view: SphereView = .standard) -> OrbitLimits
    public static func orbitLimits(centre: Vec3, radius: Double, aspect: Double,
                                   view: SphereView = .standard) -> OrbitLimits
    public static func reframed(_ orbit: BoundedOrbit, centre: Vec3, radius: Double, aspect: Double,
                                view: SphereView = .standard) -> BoundedOrbit
}
public struct SphereFramer: Sendable, Equatable {   // exists
    public let view: SphereView                     // new; `reframe` uses it
    public init(centre: Vec3, radius: Double, aspect: Double = 1, view: SphereView = .standard)
}
```

- The yaw range is `view.yaw` ± π. The distance rules, near and far do not change.
- With `.standard` the same expressions run on the same constants, so every other game keeps its bits. A test that
  compares the default with `view: .standard` proves nothing, because both run the new code. `SphereViewTests` therefore
  keeps its own copy of the old expressions with the literals 0.6, 0.35, −1.2, 1.2, 2.2, 0.5, 4, 1.8 and 0.25, and
  compares bit patterns.
- The framer's centre is `levelCamera(level).target`. Its drawing camera has the shared near and far planes (0.25 r and
  distance + 2 r), `levelCamera` has 0.5 r and distance + 1.8 r. So "the level camera exactly" means target, distance,
  yaw and pitch (SC-004); no picture is claimed equal between the two.
- The sanitising `init` is what keeps the two `try!` in `orbitLimits` from trapping.
- `SphereFraming.camera(orbit:radius:)`, `authoredDistance`, `adaptedAspect`, `CarrySession.reframe` stay as they are.

### VisualCoreScenes: nearer than the first view

Added at implement (2026-12-27): four games ask the same question for their flash rule, so it is asked in one place.

```swift
extension BoundedOrbit {
    /// Whether the camera is nearer to its target than in the authored view: `distance < limits.authoredDistance`.
    public var isNearerThanAuthored: Bool { get }
}
```

A turn alone does not change it, a reset gives false.

### VisualCoreParameters: a pacer for pictures that blend or cut

```swift
/// What to draw on one frame.
public enum BlendPaint<Picture: Equatable & Sendable>: Equatable, Sendable {
    case hold
    case cut(Picture)
    /// Frame `frame` (0 … length − 1) of `length` of the blend between two pictures.
    case blend(from: Picture, to: Picture, frame: Int, length: Int)
}
/// The frame-indexed pacer of a picture that blends or cuts. The newest wish wins; nothing is queued.
public struct BlendPacer<Picture: Equatable & Sendable>: Equatable, Sendable {
    /// Least frames from a blend's start to the next start, and from a cut to the next start. A blend is never cut
    /// short: after it the next start comes at the later of `blendGap` and its length. Below 1 is taken as 1.
    public let blendGap: Int, cutGap: Int
    /// The picture at rest, or at the end of the running blend; nil before the first frame.
    public private(set) var shown: Picture? { get }
    public init(blendGap: Int, cutGap: Int)
    /// Call once per drawn frame, with any index; missed frames are skipped. `length` is that of a blend starting
    /// now, 0 or less for cuts only. `next(shown, wanted)` names the picture to go to now and whether it may blend; it
    /// is asked only when a start is due. If it names the shown picture, nothing starts.
    public mutating func paint(at frame: Int, wanted: Picture, length: Int,
                               next: (Picture, Picture) -> (picture: Picture, blends: Bool)) -> BlendPaint<Picture>
}
```

| State | Answer |
|---|---|
| first call | `cut(wanted)` |
| blend running, frame i < its length | `blend(…, i, length)`, whatever is wanted; the length is the one it began with |
| blend over | `cut(to)` once, or directly the next start when its gap is over |
| wanted = shown, or the gap is not over | `hold` |
| gap over, `next` says blend, `length` > 0 | `blend(…, 0, length)`; `blendGap` counts from here |
| gap over, otherwise | `cut(picture)`; `cutGap` counts from here |
| the frame index falls back | a running blend ends as `cut(to)`, and `cutGap` counts from this frame; else `hold`, and the gap of the last start counts anew from this frame |
| `next` names the shown picture | `hold`, no start |
| `frame` minus the last start overflows | the gap is over, as in `DrawnStatePacer`; a running blend is over too, whatever its length |

**It must serve both games.** Moire Observatory: gaps 16 and 16, blends of 18 … 27 frames, so its length and not its gap
decides; `next` answers `(wanted, true)` for one changed dial, also with another dial lit, and its drawing reads only
the setting of `from`. Aurora Geode: 36 and 16, blends of 22 … 27, so the gap decides; `next` may answer a picture
between. `BlendPacerTests` runs the table and the seeded series with both pairs of gaps and both kinds of `next`.

## AuroraGeodeScene (pure)

### Picking

```swift
public enum AuroraGeodeControlKind: Sendable, Hashable { case aim, move }
/// One of the two controls of a light.
public struct AuroraGeodeControl: Sendable, Hashable {
    public let light: Int
    public let kind: AuroraGeodeControlKind
    public init(light: Int, kind: AuroraGeodeControlKind)
    /// 2 · light, plus 1 for "move": element id and place in the control row, 0 … 7.
    public var index: Int { get }
    /// The control of an index, or nil outside the level.
    public init?(index: Int, level: AuroraGeodeLevel)
}
/// A part of the picture a touch can name; a facet by its compass index 0 … 7.
public enum AuroraGeodeTouchPart: Sendable, Hashable { case light(Int), fan(Int), facet(Int) }

/// The parts of one setting in the four groups of FR-002; at most 4, 12, 12 and 24 entries (rods 12 together).
public struct AuroraGeodePickables: Sendable, Equatable {
    public let lights: [SpatialHandle], freeRods: [Pickable], lockedRods: [Pickable], lanes: [SpatialHandle]
}
public enum AuroraGeodePicking {
    /// Lights at height 0.65, id = light; rods as capsules of their drawn radius, id 16 + 3 · light + band; lanes,
    /// badge or not, id 32 + 3 · facet + band.
    public static func pickables(_ snapshot: AuroraGeodeSceneSnapshot, level: AuroraGeodeLevel) -> AuroraGeodePickables
    /// The accessibility frames: "move" the ball, "aim" the fan, 8 (`crystalElementID`) the slab.
    public static func elementPickables(_ snapshot: AuroraGeodeSceneSnapshot, level: AuroraGeodeLevel) -> [Pickable]
    /// The part under a touch, or nil. A viewport or ray that is not finite gives nil.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: AuroraGeodePickables,
                            touchRadius: Double) -> AuroraGeodeTouchPart?
    /// The neighbour the finger points to, by the nearest eighth on the plane y 0.65; nil below `moveFraction` lattice
    /// steps or below 10 points.
    public static func direction(from start: Vec2, to finger: Vec2, viewport: Vec2, camera: OrbitCamera, light: Vec3,
                                 moveFraction: Double) -> Int?
    /// `startAim` plus the finger's angle about the light in eighths, 0 … 7; `lastAim` within 8 points of its centre.
    public static func aim(from start: Vec2, to finger: Vec2, viewport: Vec2, camera: OrbitCamera, light: Vec3,
                           startAim: Int, lastAim: Int) -> Int
}
```

- **Order.** `HandlePicker.pick` on the lights; then `ScenePicker` on the free rods, only without one on the locked
  rods; `HandlePicker.pick` on the lanes. A lane whose screen distance is not larger than the rod's wins. **The rod's
  distance is always that of the touch to its projected centre line, also when the ray hits the rod**; it is never 0 for
  a hit. Among rods that the ray hits `ScenePicker` names the front one, without a hit the nearest. Nothing blocks.
- **Free before locked holds everywhere**, also with the finger on a locked rod, when a free rod is within the radius.
- `AuroraGeodePickables` has no public `init`: tests build one by hand through `@testable import`.
- **During a step** the pick uses the setting the step leads to, `litContent` (exists). A step takes 27 frames at most.
- **Sense.** `HandleDrag.angle(around:)` turns about the plane's normal (0, 1, 0). Seen from above that is
  counterclockwise, and so is the rising compass index: aim = (startAim + round(angle ÷ 45°)) mod 8.

### Controller

```swift
/// A control with a direction that is shown and read but not set; never the aim in use.
public struct AuroraGeodePreview: Sendable, Equatable {
    public let control: AuroraGeodeControl, direction: Int
    public init(control: AuroraGeodeControl, direction: Int)
}
public enum AuroraGeodeFeedback: Sendable, Equatable { case cue(ActionRejected.Cue), announce(String) }
/// What one input produced; at most one action. Selection and preview are those after the input.
public struct AuroraGeodeInteractionOutput: Sendable, Equatable {
    public var actions: [AuroraGeodeAction]
    public var selection: AuroraGeodeControl?
    public var pending: AuroraGeodePreview?
    public var cameraChanged: Bool
    public var feedback: [AuroraGeodeFeedback]
    public init(actions: [AuroraGeodeAction] = [], selection: AuroraGeodeControl? = nil,
                pending: AuroraGeodePreview? = nil, cameraChanged: Bool = false, feedback: [AuroraGeodeFeedback] = [])
}
/// The pure touch, key and accessibility controller of one level.
public struct AuroraGeodeInteraction: Sendable {
    public let level: AuroraGeodeLevel
    public let settings: AuroraGeodeInputSettings
    public internal(set) var selection: AuroraGeodeControl? { get }
    public var pending: AuroraGeodePreview? { get }
    public init(level: AuroraGeodeLevel, settings: AuroraGeodeInputSettings = .standard, aspect: Double = 1)
    public var orbit: BoundedOrbit { get }
    /// The one camera of picking, lit and flat drawing.
    public var camera: OrbitCamera { get }
    /// False while the camera is nearer than the level camera of the window: every change is then a cut (FR-008).
    /// `!orbit.isNearerThanAuthored`.
    public var allowsSteps: Bool { get }
    /// The play's setting with a legal preview; nil without one, also for a place outside or taken.
    public func previewSetting(_ play: AuroraGeodePlay) -> AuroraGeodeSetting?
    /// What the pacer is asked for.
    public func wantedPicture(_ play: AuroraGeodePlay, increaseContrast: Bool) -> AuroraGeodePicture
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: AuroraGeodeSceneSnapshot,
                                play: AuroraGeodePlay, tick: Int) -> AuroraGeodeInteractionOutput
    public mutating func command(_ command: AuroraGeodeKeyCommand, play: AuroraGeodePlay,
                                 tick: Int) -> AuroraGeodeInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: AuroraGeodePlay,
                                       tick: Int) -> AuroraGeodeInteractionOutput
    public mutating func time(now: Double) -> AuroraGeodeInteractionOutput
    public mutating func cancel() -> AuroraGeodeInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public static func action(_ control: AuroraGeodeControl, direction: Int, tick: Int) -> AuroraGeodeAction
    public func accepted(_ action: AuroraGeodeAction, play: AuroraGeodePlay) -> [AuroraGeodeFeedback]
    public func rejected(_ rejection: ActionRejected, action: AuroraGeodeAction,
                         play: AuroraGeodePlay) -> [AuroraGeodeFeedback]
}
extension AuroraGeodeStep {
    /// Yaw 0, pitch 1.0, pitch range 0.6 … 1.2.
    public static let levelView: SphereView
    /// The radius `levelCamera` (exists) frames; the two share one expression.
    public static func levelRadius(_ level: AuroraGeodeLevel) -> Double
}
```

- It holds a `CarrySession<AuroraGeodeTouchPart, Int>` and a `SphereFramer` with `levelView`. The drop target is a
  direction 0 … 7. A locked light is `.blockedSource`, a facet `.selectable`, nothing `.empty`; there is no `.blocker`.
  After the end the flow reports `.explain` for a free light and still `.blocked` for a locked one; the controller
  answers both with the text of `levelEnded`. A free light's drag then turns nothing, a locked one's orbits. A tap
  reports `.select` alone, a drag `.select` and then `.hover`: only the second replaces a preview left by keys.
- **A command during a touch.** The carry session's call for this is `CarrySession.forget()` (exists): the held preview
  goes and `suppressed` is true until the fingers lift. It does not end a press on empty space: that lift still reports
  `clearSelection`. So the controller reads `session.suppressed` before it applies any event of the flow, and while it
  is true only `cameraChanged` passes (as Wavefront Weaver does); `settle()` comes last. `clear` first asks whether this
  step dropped a carry; if so it changes nothing more. `endForCommand()` belongs to the twist session, which this game
  does not use; both do the same to a finger's preview. A preview set by keys lies in the controller and stays, unless
  the command itself drops it (data-model.md). An accessibility id is looked up before the touch is ended. The
  container's "Reset view" has the shared id −1 (`SceneAccessibility.resetViewID`, exists); the shared view turns it
  into `resetView` and never hands it to `accessibility`.

### Settings, keys, rows, texts, picture

```swift
public struct AuroraGeodeInputError: Error, Sendable, Equatable {
    public let name: String, value: Double
    public var reasonCode: String { get }          // "r3-g23.input"
}
public struct AuroraGeodeInputSettings: Sendable, Equatable {
    /// 22, 0.5, 1.0, 36, 16.
    public static let standard: AuroraGeodeInputSettings
    public let touchRadius: Double, moveFraction: Double, highlightGain: Double, stepGap: Int, cutGap: Int
    public init(touchRadius: Double = 22, moveFraction: Double = 0.5, highlightGain: Double = 1, stepGap: Int = 36,
                cutGap: Int = 16) throws(AuroraGeodeInputError)
    /// 1 with Increase Contrast, else `highlightGain`.
    public func gain(increaseContrast: Bool) -> Double
}
/// The closed set of commands of keys, rows and accessibility.
public enum AuroraGeodeKeyCommand: Sendable, Equatable {
    case select(AuroraGeodeControl), nextControl, previousControl
    /// Moves the candidate in the row's order; sends it; sends a direction of the selected control.
    case moveCandidate(Int), setCandidate, setDirection(Int)
    case nextFacet, previousFacet, clear
    case undo, redo, restart, check, resetView
}
/// One button of the two rows, without UIKit.
public struct AuroraGeodeRowButton: Sendable, Equatable {
    public let id: Int, title: String, symbols: [String], state: String
    public let isSet: Bool, isPreview: Bool, isChosen: Bool
    public let label: String, value: String
}
/// `directions` is empty without a selection.
public struct AuroraGeodeRows: Sendable, Equatable {
    public let controls: [AuroraGeodeRowButton], directions: [AuroraGeodeRowButton]
}
public enum AuroraGeodeInputMap {
    /// 8, the element id of the crystal.
    public static let crystalElementID: Int
    /// Clockwise from north: 2, 1, 0, 7, 6, 5, 4, 3.
    public static let rowOrder: [Int]
    public static let selectLightFirst: String, impossibleText: String
    public static var history: SceneHistoryCommandMap<AuroraGeodeKeyCommand> { get }
    /// 13 rows.
    public static var bindings: [SceneKeyBinding<AuroraGeodeKeyCommand>] { get }
    public static func controls(level: AuroraGeodeLevel, play: AuroraGeodePlay,
                                pending: AuroraGeodePreview?) -> [ObjectControl]
    public static func rows(level: AuroraGeodeLevel, play: AuroraGeodePlay, selection: AuroraGeodeControl?,
                            pending: AuroraGeodePreview?, yaw: Double) -> AuroraGeodeRows
    /// The eighth an arrow shows, 0 = right, counterclockwise: (direction − round(yaw ÷ 45°)) mod 8.
    public static func arrowEighth(direction: Int, yaw: Double) -> Int
    /// "Light k, aim" or "Light k, move".
    public static func label(_ control: AuroraGeodeControl) -> String
    public static func value(_ control: AuroraGeodeControl, level: AuroraGeodeLevel, setting: AuroraGeodeSetting,
                             pending: AuroraGeodePreview?) -> String
    public static func previewText(_ preview: AuroraGeodePreview, level: AuroraGeodeLevel,
                                   setting: AuroraGeodeSetting) -> String
    /// Nil for a facet the level does not have.
    public static func facetText(_ facet: Int, level: AuroraGeodeLevel, setting: AuroraGeodeSetting) -> String?
    public static func verdictText(level: AuroraGeodeLevel, setting: AuroraGeodeSetting) -> String
    public static func lockedText(_ light: Int) -> String
    /// The refusal table; nil for a reason that is not announced.
    public static func refusalText(_ reason: ActionRejected.Reason, action: AuroraGeodeAction?,
                                   play: AuroraGeodePlay) -> String?
    public static func commitText(_ play: AuroraGeodePlay) -> String?
}
/// Everything play can change in the picture. Without a control `gain` is stored as 0.
public struct AuroraGeodePicture: Sendable, Equatable {
    public let levelID: String, setting: AuroraGeodeSetting, control: AuroraGeodeControl?, gain: Double
    public init(levelID: String, setting: AuroraGeodeSetting, control: AuroraGeodeControl?, gain: Double)
    /// `BlendPacer(blendGap: stepGap, cutGap: cutGap)`.
    public static func pacer(_ settings: AuroraGeodeInputSettings = .standard) -> BlendPacer<AuroraGeodePicture>
    /// The rule for `BlendPacer.paint(next:)`, table below.
    public static func next(shown: AuroraGeodePicture, wanted: AuroraGeodePicture,
                            length: Int) -> (picture: AuroraGeodePicture, blends: Bool)
}
```

| What differs between shown and wanted | Next |
|---|---|
| another level, only light or gain, or `length` 0 | cut to wanted |
| the setting, in more than one light (restart, two edits undone at once) | cut to wanted |
| the setting in exactly one light, light and gain equal | step to wanted |
| the setting in exactly one light, and light or gain too | cut to the shown setting with the wanted light; the step follows |

| Key | Command | Partner by touch | Partner by assistive action |
|---|---|---|---|
| Tab, ⇧Tab | `nextControl`, `previousControl` | tap a light or fan, or its button | "Light k, aim" activate |
| →, ← | `moveCandidate(1)`, `moveCandidate(−1)` | drag | increment, decrement |
| Return | `setCandidate` | lift the finger; direction button | "Set" |
| Escape | `clear` | second finger; tap empty space | activate the other control of the light, by button too |
| F, ⇧F | `nextFacet`, `previousFacet` | tap a facet | "Crystal" increment, decrement |
| ⌘Z, ⇧⌘Z, ⌘R, Space | undo, redo, restart, check | buttons of the later screen | named actions |
| 0 | `resetView` | double tap on empty space | "Reset view" |

### CPU twin of the highlight

```swift
/// What is lit; nil for a picture without a control or with gain 0.
public struct AuroraGeodeHighlight: Sendable, Equatable {
    public let control: AuroraGeodeControl, gain: Double
    public init?(_ picture: AuroraGeodePicture)
    /// 1 + 0.6 · gain for "aim", else 1.
    public var rodScale: Double { get }
    /// 0.40 · gain for a distance of 0.30 … 0.50 from the light's axis, else 0.
    public func haloLevel(_ distance: Double) -> Double
}
extension AuroraGeodeStateUniforms {
    /// x and z of the lit light as drawn (also during a step), level, 0; all 0 without a highlight.
    public func halo(_ highlight: AuroraGeodeHighlight?) -> SIMD4<Float>
}
extension AuroraGeodeShading {   // the three exist; each gains the last parameter; at 0 today's expression runs
    public static func slab(trace: Double, colour: SIMD3<Double>, facetDistance: Double, inputs: AuroraGeodeShadeInputs,
                            halo: Double = 0) -> SIMD3<Double>
    public static func rod(band: Int, share: Double, inputs: AuroraGeodeShadeInputs,
                           highlight: Double = 0) -> SIMD3<Double>
    public static func sign(band: Int, inputs: AuroraGeodeShadeInputs, highlight: Double = 0) -> SIMD3<Double>
}
```

`halo` is a luminance: above 0 the upper face of the slab takes the colour of the light at that level. `highlight` is a
gain: the colour times 1 + 0.6 · gain, then the luminance cap 0.40.

## AuroraGeodeExperience (iOS)

```swift
@MainActor public final class AuroraGeodeInputView: SceneInteractionView<AuroraGeodeInteraction> {
    public let settings: AuroraGeodeInputSettings
    public var interaction: AuroraGeodeInteraction? { get }
    public private(set) var level: AuroraGeodeLevel?
    /// The accessibility identifier is "aurora-geode-input".
    public init(settings: AuroraGeodeInputSettings = .standard)
    /// Hands over the level, what is drawn and the play; another level starts a new controller.
    public func update(level: AuroraGeodeLevel, snapshot: AuroraGeodeSceneSnapshot, play: AuroraGeodePlay,
                       tick: Int? = nil)
    public override func elementModel() -> [SceneElement]
    public nonisolated static func title(_ command: AuroraGeodeKeyCommand) -> String
}
extension AuroraGeodeInteraction: SceneInteractionDriving {   // the three `state:` methods forward to `play:`
    public static var resetViewCommand: AuroraGeodeKeyCommand { get }   // .resetView
    public static var keyBindings: [SceneKeyBinding<AuroraGeodeKeyCommand>] { get }   // of the input map
    public static func keyTitle(_ command: AuroraGeodeKeyCommand) -> String   // the title of the view
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: AuroraGeodeSceneSnapshot,
                                state: AuroraGeodePlay, tick: Int) -> AuroraGeodeInteractionOutput
    public mutating func command(_ command: AuroraGeodeKeyCommand, state: AuroraGeodePlay,
                                 tick: Int) -> AuroraGeodeInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: AuroraGeodePlay,
                                       tick: Int) -> AuroraGeodeInteractionOutput
}   // `isQuiet` comes from the two conformances below
extension AuroraGeodeInteraction: TwistSelectionState {}
extension AuroraGeodeInteractionOutput: TwistSelectionOutput {}

/// The control row over the direction row, two shared `PuzzleSlotStrip`.
public struct AuroraGeodeLightStrip: View {
    public init(rows: AuroraGeodeRows, identifier: String, increaseContrast: Bool,
                perform: @escaping (AuroraGeodeKeyCommand) -> Void)
    public var body: some View { get }
}
extension AuroraGeodeLitDrawing {   // `update`, `setStep`, `setCamera` exist
    public func setHighlight(_ highlight: AuroraGeodeHighlight?)
    /// Does what the pacer answered.
    public func show(_ paint: BlendPaint<AuroraGeodePicture>)
    /// 0 under Reduce Motion or as soon as there is a `fallbackReason`, else `look.stepLength(variety:)`.
    public var pacedLength: Int { get }
}
extension AuroraGeodeGeometryDrawing {
    /// Nil, and a camera whose eye is not finite, is today's view of the snapshot.
    public func setCamera(_ camera: OrbitCamera?)
}
```

- **`show`.** `hold`: nothing. `cut(p)`: `update(setting:)`, then `setHighlight`. `blend`: `setStep(…, undo: false)`;
  the light is the same at both ends. A picture of another level changes nothing. A refused setting (`sceneReason`)
  leaves the light as it was too.
- **`setHighlight` hands the parts over again when a lit class changes.** A part's `programClass` is set at the
  hand-over, and an unchanged snapshot is not handed over by itself; else the class would stay the old one. The first
  highlight of a part builds a renderer, later ones draw its spare (`LitPartDrawing`, since R04-F05).
- **Programs.** Two more, number 10 (slab with halo) and 11 (fan with raised rods and signs), each the existing text
  with one insertion and one more uniform vector. The nine recorded texts stay byte-identical; a test compares their
  SHA-256 with literals. No log of R03-G23-05 holds them, so that test prints them once before the shaders are edited
  (`sim-27-digests`). The slab takes 10 only with a highlight, a fan 11 only when its light's "aim" is lit.
- **`slotStride` (exists) becomes 12.** A class is program + stride · slot. With today's 10, class 10 would be program 0
  in slot 1, which the pins use. Number 9 stays free: the existing test asserts that class 9 cannot be built, and it
  must pass unedited. For the same reason the two are no cases of `AuroraGeodeProgram` (nine cases are asserted), but
  constants beside it with a table of their own that `programSource(classIndex:)` also looks in. `programClass` and
  `drawOrder` name the same class for a part, in both snapshots of a step; a class missing in the order is not drawn.
- **GLSL.** `uniform highp vec4 u_ag_halo;` (x, z, level, 0) in program 10, `uniform mediump vec4 u_ag_raise;` (scale,
  cap, 0, 0) in program 11. No shared `vc_` function is redefined.
- **One camera.** `setCamera` of the lit drawing also reaches a running fallback and the one `unlitDrawing()` makes.
- **Identifiers.** With `identifier` "aurora-geode" the rows are "aurora-geode.lights" and "aurora-geode.directions".

## The caller, once per frame (duty of R03-G23-10)

1. Apply the actions to the play; give the answers back through `accepted` or `rejected`.
2. `wanted = interaction.wantedPicture(play, …)`; `length = interaction.allowsSteps ? drawing.pacedLength : 0`, **asked
   for on every frame and never kept**: with a camera nearer than the level camera every change is a cut (FR-008); and
   from the frame on which the drawing reports a `fallbackReason`, every change is a cut, as with Reduce Motion.
3. `paint = pacer.paint(at: index, wanted:, length:) { AuroraGeodePicture.next(shown: $0, wanted: $1, length: length) }`
   with one pacer per screen, kept across levels, and at most 60 indices a second also at 120 Hz.
4. `drawing.show(paint)`, then `drawing.setCamera(interaction.camera)`: one camera for lit, flat and picking.
5. `inputView.update(level:snapshot:play:)` with `drawing.litContent`.
6. **Another level**: its drawing is made on the frame of the pacer's cut to it. Until then the old drawing stays.
