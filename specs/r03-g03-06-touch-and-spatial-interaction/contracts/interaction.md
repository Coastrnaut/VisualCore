# Contract: shared twist flow, Prism interaction, picking, input map and iOS view (R03-G03-06)

Every public declaration carries `///` documentation; the API baseline is updated in the same commit. Names are
proposals until built; the implement step records any change under plan.md §Implementation decisions.

## VisualCoreScenes (pure)

```swift
public enum TwistTarget<Control: Hashable & Sendable>: Sendable, Equatable {
    case control(Control, twist: RingTwist?, limit: Int)
    case selectable(Control)
    case blocker
    case empty
}
public enum TwistGestureEvent<Control: Hashable & Sendable>: Sendable, Equatable {
    case select(Control), pending(Control, Int), commit(Control, Int), blocked(Control)
    case discardPending, clearSelection, explain
}
public struct TwistGestureOutput<Control: Hashable & Sendable>: Sendable, Equatable {
    public var events: [TwistGestureEvent<Control>]
    public var cameraChanged: Bool
}
public struct TwistControlGesture<Control: Hashable & Sendable>: Sendable {
    public internal(set) var orbit: BoundedOrbit
    public let stepTravel: Double
    public init(orbit: BoundedOrbit, stepTravel: Double)
    public mutating func handle(_ event: PointerEvent, viewport: Vec2,
                                target: () -> TwistTarget<Control>, ended: Bool) -> TwistGestureOutput<Control>
    public mutating func time(now: Double) -> TwistGestureOutput<Control>
    public mutating func cancel() -> TwistGestureOutput<Control>
    public mutating func resetView()
}
```

`target` is called only for the first `began` of a touch (one pick per touch-down). `limit` 0 marks a fixed control.

## PrismSymphonyScene (pure)

```swift
public struct PrismSymphonyInputSettings: Sendable, Equatable {
    public static let standard: PrismSymphonyInputSettings              // 24, 22, 0.5
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(PrismSymphonyInputError)
}
public enum PrismSymphonyInputError: Error, Sendable, Equatable { case setting(name: String, value: Double) }
public enum PrismPickTarget: Sendable, Equatable { case prism(Int), fixedPrism(Int), ring(Int),
    blocker(PrismPartKind, Int), empty }
public enum PrismSymphonyPicking {
    public static func pickables(_ snapshot: PrismSceneSnapshot) -> [Pickable]
    public static func target(at: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              level: PrismSymphonyLevel, touchRadius: Double) -> (PrismPickTarget, Vec3?)
    public static func twist(prism: Int, near point: Vec3, level: PrismSymphonyLevel, viewport: Vec2,
                             camera: OrbitCamera, minimumExtent: Double) -> RingTwist?
}
public struct PrismSymphonyInteraction: Sendable {
    public init(level: PrismSymphonyLevel, snapshot: PrismSceneSnapshot,
                settings: PrismSymphonyInputSettings = .standard)
    public var camera: OrbitCamera { get }
    public internal(set) var selection: PrismSelection?
    public internal(set) var pending: PrismPendingStep?
    public func previewSettings(_ state: PrismSymphonyState) -> PrismSettings
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PrismSceneSnapshot,
                                state: PrismSymphonyState, tick: Int) -> PrismInteractionOutput
    public mutating func command(_ command: PrismKeyCommand, state: PrismSymphonyState,
                                 tick: Int) -> PrismInteractionOutput
    public mutating func time(now: Double) -> PrismInteractionOutput
    public mutating func cancel() -> PrismInteractionOutput
    public func rejected(_ reason: RejectReason, action: PrismSymphonyAction,
                         state: PrismSymphonyState) -> [PrismFeedback]
}
public enum PrismSymphonyInputMap {
    public static let bindings: [SceneKeyBinding<PrismKeyCommand>]
    public static func controls(level: PrismSymphonyLevel, state: PrismSymphonyState,
                                pending: PrismPendingStep?) -> [ObjectControl]
    public static func ringReading(_ junction: Int, level: PrismSymphonyLevel, state: PrismSymphonyState) -> String
    public static func refusalText(_ reason: RejectReason, prism: Int?, status: PrismStatus) -> String?
}
```

## PrismSymphonyExperience (iOS)

```swift
@MainActor public final class PrismSymphonyInputView: UIView {   // touches, key commands, accessibility elements
    public var onOutput: ((PrismInteractionOutput) -> Void)?
    public func update(level: PrismSymphonyLevel, snapshot: PrismSceneSnapshot, state: PrismSymphonyState)
}
extension PrismSymphonyLitDrawing { public func setHighlight(_ selection: PrismSelection?, gain: Double) }
```

## Ripple Clockwork

No public change. `RippleClockworkInteraction` holds a `TwistControlGesture<Int>` (dial id) and maps
`.commit(dial, k)` to `.turn(dial:by: k, tick:)`. The pinned interaction digest is unchanged.
