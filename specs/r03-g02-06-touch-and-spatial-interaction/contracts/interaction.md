# Contract: shared kit, Ripple interaction, picking, input map and iOS bridge (R03-G02-06)

Every public declaration carries `///` documentation; the API baseline is updated in the same commit.

## VisualCoreScenes (pure)

```swift
public enum SteppedDrag {
    public static func steps(travel: Double, stepTravel: Double, limit: Int) -> Int
}
public enum ScreenAxis {
    public static let foreshortening: Double                     // 0.25
    public static func direction(of vector: Vec3, at point: Vec3, viewport: Vec2, viewProjection: Mat4,
                                 reference: Vec3, foreshortening: Double = ScreenAxis.foreshortening) -> Vec2
}
public struct RingTwist: Sendable, Equatable {
    public let centre: Vec2; public let sense: Double; public let extent: Double
    public init?(centre: Vec3, axis: Vec3, radius: Double, viewport: Vec2, viewProjection: Mat4, eye: Vec3,
                 minimumExtent: Double)
    public func travel(at point: Vec2, delta: Vec2) -> Double
}
public struct SceneKeyModifiers: OptionSet, Sendable, Hashable { shift = 1, command = 2 }
public enum SceneKeyInput { rightArrow, leftArrow, upArrow, downArrow, escape: String }
public struct SceneKeyBinding<Command: Sendable & Equatable>: Sendable, Equatable {
    public let input: String; public let modifiers: SceneKeyModifiers; public let command: Command
    public static func command(in table: [SceneKeyBinding], input: String, modifiers: SceneKeyModifiers) -> Command?
}
public enum SceneAnnouncements { noMovesLeft, nothingToUndo, nothingToRedo, notPossible, solved, outOfMoves: String }
public enum SphereFraming {
    public static func authoredCamera(centre: Vec3, radius: Double) -> OrbitCamera
    public static func orbitLimits(centre: Vec3, radius: Double) -> OrbitLimits
    public static func camera(orbit: BoundedOrbit, radius: Double) -> OrbitCamera
}
// Added at implement (research implement amendment 4):
extension SceneElement { public func grown(minimum: Double, viewport: Vec2) -> SceneElement }
extension GestureDeclaration { public static let sceneDefaults: [GestureDeclaration] }  // pinch, double, tap, drag
extension CameraGestureMap {
    public static let standard: CameraGestureMap
    public static func kind(ofDeclaration id: String) -> CameraGesture?
}
extension PickShape { public static func curve(_ points: [Vec3], closed: Bool, radius: Double) -> PickShape? }
// Also public: RingTwist.edgeOnCosine, RingTwist.minimumExtent, SphereFraming.maximumRadius (250,000),
// SphereFraming.effectiveRadius(_:), SphereFraming.minimumRadius, yaw, pitch, distanceFactor, fovY.
```

## VisualCoreUI (iOS)

```swift
@MainActor public struct ScenePointerIDs {
    public mutating func id(for touch: ObjectIdentifier) -> Int
    public mutating func release(_ touch: ObjectIdentifier)
    public static func smallestFreeID(_ used: Set<Int>) -> Int
}
@MainActor public enum SceneKeyCommands {
    public static func make<C>(table: [SceneKeyBinding<C>], action: Selector, title: (C) -> String) -> [UIKeyCommand]
    public static func index(of key: UIKeyCommand) -> Int?
}
extension SceneAccessibility { public static func grownFrame(_ frame: CGRect, minimum: CGFloat) -> CGRect }
// Added at implement: ScenePointerIDs.isEmpty, count, existingID(for:), removeAll();
// SceneKeyCommands.command(of:in:), modifierFlags(_:); SceneAccessibility.grownFrame(_:minimum:within:);
// public enum SceneTextSize { static func step(_: UIContentSizeCategory) -> Int;
//                              static func minimumTarget(for: UIContentSizeCategory) -> Double }
```

## RippleClockworkScene (pure)

```swift
public enum RippleClockworkInputError: Error, Sendable, Equatable { case setting(name: String, value: Double) }
public struct RippleClockworkInputSettings: Sendable, Equatable {
    public static let standard: RippleClockworkInputSettings            // 24, 22, 0.5
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(RippleClockworkInputError)
}
public enum ClockPickTarget: Sendable, Equatable { case gear(Int), blocker(ClockPartKind, Int), empty }
public enum RippleClockworkPicking {
    public static func pickables(level: RippleClockworkLevel, snapshot: ClockSceneSnapshot) -> [Pickable]
    public static func target(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              touchRadius: Double) -> (target: ClockPickTarget, point: Vec3?)
    public static func twist(gear: Int, level: RippleClockworkLevel, snapshot: ClockSceneSnapshot,
                             viewport: Vec2, camera: OrbitCamera, minimumExtent: Double) -> RingTwist?
}
extension ClockSceneFraming {
    public static func orbitLimits(_ snapshot: ClockSceneSnapshot) -> OrbitLimits
    public static func camera(_ snapshot: ClockSceneSnapshot, orbit: BoundedOrbit) -> OrbitCamera
}
public enum ClockKeyCommand: String, Sendable, CaseIterable { /* 13 cases, data-model.md */ }
public enum ClockFeedback: Sendable, Equatable { case cue(RejectCue, gear: Int?), announce(String) }
public struct ClockPendingTurn: Sendable, Equatable { public let dial: Int; public let steps: Int }
public struct ClockInteractionOutput: Sendable, Equatable { actions, selection, pending, cameraChanged, feedback }
public struct RippleClockworkInteraction: Sendable {
    public init(level: RippleClockworkLevel, snapshot: ClockSceneSnapshot,
                settings: RippleClockworkInputSettings = .standard)
    public internal(set) var selection: Int?; public internal(set) var pending: ClockPendingTurn?
    public internal(set) var orbit: BoundedOrbit; public var camera: OrbitCamera { get }   // set by the input map
    public func previewSettings(_ state: RippleClockworkState) -> ClockSettings
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: ClockSceneSnapshot,
                                state: RippleClockworkState, tick: Int) -> ClockInteractionOutput
    public mutating func handle(_ command: ClockKeyCommand, state: RippleClockworkState,
                                tick: Int) -> ClockInteractionOutput
    public mutating func select(gear: Int?, state: RippleClockworkState) -> ClockInteractionOutput
    public mutating func time(now: Double) -> ClockInteractionOutput
    public mutating func cancel() -> ClockInteractionOutput
    public func controls(state: RippleClockworkState) -> SceneControls
    public func rejected(_ rejection: ActionRejected, action: RippleClockworkAction,
                         state: RippleClockworkState? = nil) -> ClockInteractionOutput
    // Added at implement: the gear-dependent accessibility mapping the iOS bridge sends.
    public func accessibilityCommand(_ action: ControlAction, gear: Int) -> ClockKeyCommand?
}
extension ClockLook { public static let highlightLuminanceCap: Double }       // 0.40
extension ClockShading {   // highlight defaults to 0: bit-equal to R03-G02-05
    public static func shade(_: ClockPartClass, role:, normal:, toViewer:, look:, sheet: Double = 0,
                             highlight: Double = 0) -> SIMD3<Double>
}
```

## RippleClockworkExperience (iOS)

```swift
@MainActor public final class RippleClockworkInputView: UIView {
    public init(interaction: RippleClockworkInteraction, handler: @escaping @MainActor (ClockInteractionOutput) -> Void)
    public private(set) var interaction: RippleClockworkInteraction
    public func update(snapshot: ClockSceneSnapshot, state: RippleClockworkState, tick: Int)
    public func time(now: Double)
    public func cancelGesture()
}
extension RippleClockworkLitDrawing { public func setHighlight(gear: Int?, gain: Double) }
```

GLSL: `uniform float u_highlight;` in the lit fragment; ring class: `c += u_highlight * role;` and cap
`u_highlight > 0.0 ? 0.40 : 0.25`.
