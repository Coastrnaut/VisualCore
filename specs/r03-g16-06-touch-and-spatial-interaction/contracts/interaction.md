# Contract: R03-G16-06 — Color Vaults interaction

This is the Swift and GLSL boundary of [plan.md](../plan.md). Types are in [../data-model.md](../data-model.md) and
the lift in [../research.md](../research.md) D8. Every declaration below is built (lift `cd247bff2`, shading
`e7816844f`, scene `7b7e51297`, iOS layer `7284f9d6b`) and was compared with the source on 2026-12-26: Color Vaults has
96 new public declarations (`documented-decls`, 390 before, 486 after), VisualCoreScenes five (`api`, 6,551 to 6,556).

## VisualCoreScenes (pure lift L1, new file `ScenePickCache.swift`)

```swift
/// The pickables of the last snapshot a game cut, kept by a key (R03-G16-06 lift L1, from Polar Waveglass).
public struct ScenePickCache<Key: Equatable & Sendable>: Sendable {
    public init()
    /// The key of the kept list; nil before the first cut and after `clear()`.
    public private(set) var key: Key?
    /// How many times `make` ran.
    public private(set) var cuts: Int
    /// The kept list when `key` equals the stored key; otherwise `make()` once, kept under `key` and returned.
    public mutating func pickables(for key: Key, make: () -> [Pickable]) -> [Pickable]
    /// Forgets the kept list.
    public mutating func clear()
}
extension Pickable {
    /// One `.mesh` pickable per mesh, id = its index (the parts of another level, which only block).
    public static func wholeMeshes(_ meshes: [Mesh]) -> [Pickable]
}
```

Polar Waveglass's internal `PickCache` becomes `ScenePickCache<PolarPickKey>` (an internal `Equatable` struct of
setting, tier and detail tier); `cutPickables(_:)` calls `pickables(for:make:)`; `wholePickables(_:)` is removed,
and its one call site calls `Pickable.wholeMeshes(snapshot.parts.map(\.mesh))`.

## ColorVaultsScene (pure)

```swift
public enum VaultControl: Sendable, Hashable { case gate(Int), room(Int), clash(Int) }
public enum VaultPick: Sendable, Equatable { case control(VaultControl), blocker, none }
public enum VaultSelection: Sendable, Equatable { case gate(Int), room(Int) }
public struct VaultPendingTurn: Sendable, Equatable {
    public let gate: Int
    public let count: Int                                            // −1 or +1; a count of 0 is no pending turn
    public init(gate: Int, count: Int)
}
public enum VaultFeedback: Sendable, Equatable { case cue(ActionRejected.Cue), announce(String) }

public struct VaultInputSettings: Sendable, Equatable {
    public static let standard: VaultInputSettings                    // 24, 22, 0.5
    public let stepTravel: Double, touchRadius: Double, highlightGain: Double
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(VaultInputError)
}
public enum VaultInputError: Error, Sendable, Equatable {
    case setting(name: String, value: Double)
    public var reasonCode: String { get }                            // "r3-g16.input"
}

public struct VaultInteractionOutput: Sendable, Equatable {
    public var actions: [ColorVaultsAction]
    public var selection: VaultSelection?
    public var pending: VaultPendingTurn?
    public var cameraChanged: Bool
    public var feedback: [VaultFeedback]
    public init(actions: [ColorVaultsAction] = [], selection: VaultSelection? = nil,
                pending: VaultPendingTurn? = nil, cameraChanged: Bool = false, feedback: [VaultFeedback] = [])
}

public enum ColorVaultsPicking {
    public static let floorBase: Int, gateBase: Int, tubeBase: Int, beaconBase: Int, clashBase: Int  // 100 … 500
    public static let blockerID: Int                                  // 900
    public static let twistRadiusShare: Double                        // 1.08 (the pointer circle over r)
    public static let twistAxis: Vec3                                 // (0, -1, 0)
    public static func id(_ control: VaultControl, snapshot: VaultSceneSnapshot) -> Int?
    public static func pickables(_ snapshot: VaultSceneSnapshot, level: ColorVaultsLevel) -> [Pickable]
    public static func elementPickables(_ snapshot: VaultSceneSnapshot, level: ColorVaultsLevel) -> [Pickable]
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: ColorVaultsLevel, snapshot: VaultSceneSnapshot, touchRadius: Double) -> VaultPick
    public static func twist(gate: Int, level: ColorVaultsLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist?
    public static func target(_ pick: VaultPick, level: ColorVaultsLevel,
                              play: ColorVaultsPlay) -> TwistTarget<VaultControl>
}

public struct ColorVaultsInteraction: Sendable {
    public let level: ColorVaultsLevel
    public let settings: VaultInputSettings
    public internal(set) var selection: VaultSelection?
    public internal(set) var pending: VaultPendingTurn? { get set }   // the session's pending turn on .gate(k)
    public var session: TwistControlSession<VaultControl>             // public for TwistTouchHandling
    public var lastState: ColorVaultsPlay?                            // public for TwistTouchHandling
    public var lastTick: Int                                          // public for TwistTouchHandling
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    public init(level: ColorVaultsLevel, snapshot: VaultSceneSnapshot,
                settings: VaultInputSettings = .standard, aspect: Double = 1)
    public func previewSetting(_ play: ColorVaultsPlay) -> VaultSetting?
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: VaultSceneSnapshot,
                                play: ColorVaultsPlay, tick: Int) -> VaultInteractionOutput
    public mutating func time(now: Double) -> VaultInteractionOutput
    public mutating func cancel() -> VaultInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: VaultKeyCommand, play: ColorVaultsPlay,
                                 tick: Int) -> VaultInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: ColorVaultsPlay,
                                       tick: Int) -> VaultInteractionOutput
    public func accepted(_ action: ColorVaultsAction, play: ColorVaultsPlay) -> [VaultFeedback]
    public func rejected(_ rejection: ActionRejected, action: ColorVaultsAction,
                         play: ColorVaultsPlay) -> [VaultFeedback]
    /// D4: the action for a commit of `count` on gate `gate`, nil unless `SteppedCommit.unitStep` and
    /// `ColorVaultsField.turned` agree.
    public static func commitAction(gate: Int, count: Int, level: ColorVaultsLevel, setting: VaultSetting,
                                    tick: Int) -> ColorVaultsAction?
    // The witnesses of the public protocol TwistTouchHandling, so they are public too:
    public mutating func apply(_ result: TwistGestureOutput<VaultControl>, state: ColorVaultsPlay?,
                               tick: Int) -> VaultInteractionOutput
    public mutating func clearTouchSelection()
    public func twistIdleOutput() -> VaultInteractionOutput
}
extension ColorVaultsInteraction: TwistTouchHandling {}
extension VaultInteractionOutput: TwistTouchOutput {}

public enum VaultKeyCommand: Sendable, Equatable {
    case nextGate, previousGate, nextRoom, previousRoom, turn(direction: Int), clearSelection
    case undo, redo, restart, check, resetView
}

public enum ColorVaultsInputMap {
    public static let history: SceneHistoryCommandMap<VaultKeyCommand>
    public static let bindings: [SceneKeyBinding<VaultKeyCommand>]
    public static let selectGateFirst: String                         // "Select a gate first"
    public static let impossibleText: String                          // "No setting lights this vault"
    public static func command(input: String, modifiers: SceneKeyModifiers) -> VaultKeyCommand?
    public static func controls(level: ColorVaultsLevel, play: ColorVaultsPlay) -> [ObjectControl]
    public static func gateLabel(_ gate: Int) -> String
    public static func gateValue(_ gate: Int, level: ColorVaultsLevel, setting: VaultSetting) -> String
    public static func roomLabel(_ chamber: Int) -> String
    public static func roomValue(_ chamber: Int, level: ColorVaultsLevel, setting: VaultSetting) -> String
    public static func clashText(_ wall: [Int], level: ColorVaultsLevel, setting: VaultSetting) -> String
    public static func refusalText(_ reason: ActionRejected.Reason, action: ColorVaultsAction?,
                                   play: ColorVaultsPlay) -> String?
    public static func blockedText(_ gate: Int) -> String             // "Gate k is pinned"
    public static func commitText(_ outcome: ColorVaultsPlay.Outcome, level: ColorVaultsLevel,
                                  setting: VaultSetting) -> String?
    public static func endedText(_ outcome: ColorVaultsPlay.Outcome) -> String
}

extension VaultShading {
    // linear(…, highlight: Double = 0) and color(…, highlight: Double = 0): 0 is the R03-G16-05 path bit for bit.
    public static func highlightRole(_ partClass: VaultPartClass, hue: Double, look: VaultLook) -> SIMD3<Double>
}
```

- `ColorVaultsPlay` is the play of R03-G16-01; its `level`, `setting`, `moves`, `tick`, `outcome`, `canUndo`,
  `canRedo` and `fingerprint` are what the interaction reads. Readings read `ColorVaultsField.readout(level,
  setting)` and `judge`, so they agree with the snapshot records, `VaultStateUniforms` and the judgement.
- `DialTurn.init?(control:direction:)` is failable: preview and commit unwrap it, and nil previews and sends nothing.
- `pickables` codes each part through `VaultPartCodes.coded(_:snapshot:level:)` and catches per part (Polar
  Waveglass's `pieces`), because `codedParts.reason` names only the first failure. The key `VaultPickKey` (setting,
  tier, detail tier) is an internal `Equatable, Sendable` struct.
- `pick` passes `fallbackEligible: { $0 != blockerID }`: a blocker stops a direct hit but never wins the fallback.
- `handle` picks only at the first `began` of a touch (one pick per touch-down) on the touch-down snapshot and camera.
- `twist` returns a ring only when its extent reaches `minimumExtent` (the touch radius). The ring's own dead zone, and
  the distance `handle` passes to `usable(at:touchRadius:)`, is the internal `centreReach` of 8 points (research D3).
- When both the lights and the targets part only block, `pickables` merges them into one blocker, so 900 is unique.
- `rejected(_:action:play:)` always starts with `.cue(rejection.cue)`, `none` included, then the text when there is one.
- `command` and `accessibility` are in `ColorVaultsInputMap.swift` as an extension of `ColorVaultsInteraction`.
- The fail-closed paths are in plan.md.

## ColorVaultsExperience (iOS)

```swift
@MainActor public final class ColorVaultsInputView: SceneInteractionView<ColorVaultsInteraction> {
    public let settings: VaultInputSettings
    public var interaction: ColorVaultsInteraction? { get }          // the base's driver
    public private(set) var level: ColorVaultsLevel?
    public var play: ColorVaultsPlay? { get }
    public init(settings: VaultInputSettings = .standard)
    public func update(level: ColorVaultsLevel, snapshot: VaultSceneSnapshot, play: ColorVaultsPlay, tick: Int? = nil)
    public override func elementModel() -> [SceneElement]
    public nonisolated static func title(_ command: VaultKeyCommand) -> String
    @available(*, unavailable) public required init?(coder: NSCoder)
}
extension ColorVaultsInteraction: SceneInteractionDriving {
    // Snapshot = VaultSceneSnapshot, State = ColorVaultsPlay, Command = VaultKeyCommand,
    // Output = VaultInteractionOutput. The last three forward to the controller's `play:` methods.
    public static var resetViewCommand: VaultKeyCommand { get }                  // .resetView
    public static var keyBindings: [SceneKeyBinding<VaultKeyCommand>] { get }    // ColorVaultsInputMap.bindings
    public static func keyTitle(_ command: VaultKeyCommand) -> String            // ColorVaultsInputView.title(_:)
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: VaultSceneSnapshot,
                                state: ColorVaultsPlay, tick: Int) -> VaultInteractionOutput
    public mutating func command(_ command: VaultKeyCommand, state: ColorVaultsPlay,
                                 tick: Int) -> VaultInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: ColorVaultsPlay,
                                       tick: Int) -> VaultInteractionOutput
}
extension VaultInteractionOutput: TwistSelectionOutput {}
extension ColorVaultsInteraction: TwistSelectionState {}
// ColorVaultsLitDrawing (members of the class; a stored property cannot live in an extension):
    /// The camera of every frame; nil frames the drawn snapshot with `ColorVaultsSceneCompiler.camera` (the
    /// R03-G16-05 picture bit for bit). The flat fallback always uses `ColorVaultsSceneCompiler.camera`.
    public var camera: OrbitCamera?
    public func setHighlight(_ selection: VaultSelection?, gain: Double)
```

- The uniforms `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh` (`HighlightUniforms.set(_:strength:codes:)`)
  exist only in the highlight variants: the vault, gate and targets programs compiled with `#define CV_HIGHLIGHT`, as
  program classes 6, 7 and 8 (internal constants of `ColorVaultsShaders`; `VaultProgram` keeps its six cases).
- A fragment's strength is `vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, code)` with
  code the fragment's decoded part code (÷ 16); the shading adds it as `VaultShading.linear(…, highlight:)` does,
  term by term.
- A selection draws its parts in the variant with the codes of data-model.md §Highlight coverage. Every other part
  keeps its R03-G16-05 program, so the five lit stills stay byte-identical with nothing selected.
- `setHighlight` makes no GL call; a selection the drawn snapshot does not carry, or whose own part failed its coding
  (that part, not `uncodedKinds`, which marks the whole kind), highlights nothing; the flat fallback draws no
  highlight.
- The caller applies delivered actions, reports refusals with `rejected(_:action:play:)`, draws
  `previewSetting(play) ?? play.setting` through `ColorVaultsLitDrawing.update(setting:)` (only when it changed),
  sets the drawing's `camera` to the controller's `camera` and its highlight with `settings.highlightGain`, and calls
  `update` again. Without the camera hand-over the picture would not orbit and picking would disagree with it.
