# Contract: controls API (R03-F08)

Every public declaration carries `///` documentation that states its range, cost and determinism. Errors use typed
throws with `reasonCode` (`r3-f08.*`).

## VisualCoreScenes/BoundedOrbit.swift

```swift
public enum SceneControlError: Error, Sendable, Equatable {
    case limits(String)       // r3-f08.limits
    case view(String)         // r3-f08.view
    case control(String)      // r3-f08.control
    case duplicate(Int)       // r3-f08.duplicate
    case dial(String)         // r3-f08.dial
    public var reasonCode: String
}

public struct OrbitLimits: Sendable, Equatable {
    public let yaw: ClosedRange<Double>
    public let pitch: ClosedRange<Double>
    public let distance: ClosedRange<Double>
    public let target: Vec3
    public let authoredYaw: Double
    public let authoredPitch: Double
    public let authoredDistance: Double
    public let fovY: Double
    public init(yaw: ClosedRange<Double>, pitch: ClosedRange<Double>, distance: ClosedRange<Double>, target: Vec3,
                authoredYaw: Double, authoredPitch: Double, authoredDistance: Double,
                fovY: Double = .pi / 3) throws(SceneControlError)
}

public struct BoundedOrbit: Sendable, Equatable {
    public let limits: OrbitLimits
    public private(set) var yaw: Double
    public private(set) var pitch: Double
    public private(set) var distance: Double
    public var isMoved: Bool { get }                        // differs from the authored view
    public init(limits: OrbitLimits)                        // starts at the authored view
    public mutating func orbit(dYaw: Double, dPitch: Double)        // clamped; non-finite ignored
    public mutating func setDistance(_ distance: Double)            // clamped; non-finite ignored
    public mutating func reset()
    public func resetDuration(_ declared: Double, reduceMotion: Bool) -> Double  // transitionDuration
    public var camera: OrbitCamera { get }
}

public enum CameraGesture: String, Sendable, CaseIterable { case drag, pinch, doubleTap, rotate }

public struct CameraGestureMap: Sendable, Equatable {
    public static let defaultRadiansPerPoint: Double = .pi / 600
    public let yawPerPoint: Double
    public let pitchPerPoint: Double
    public let enabled: Set<CameraGesture>
    public init(yawPerPoint: Double = defaultRadiansPerPoint, pitchPerPoint: Double = defaultRadiansPerPoint,
                enabled: Set<CameraGesture> = [.drag, .pinch, .doubleTap]) throws(SceneControlError)
    /// Maps gesture ids to kinds; the map keeps per-gesture start state.
    public mutating func apply(_ outcome: GestureOutcome, kind: CameraGesture, to orbit: inout BoundedOrbit)
}
```

## VisualCoreScenes/SceneControls.swift

```swift
public enum ControlKind: Sendable, Equatable { case button, adjustable, toggle(isOn: Bool) }

public struct ObjectControl: Sendable, Equatable {
    public let id: Int
    public let label: String
    public let value: String
    public let kind: ControlKind
    public let actions: [String]
    public let hint: String?
    public init(id: Int, label: String, value: String = "", kind: ControlKind = .button, actions: [String] = [],
                hint: String? = nil) throws(SceneControlError)
}

public enum ControlAction: Sendable, Equatable { case activate, increment, decrement, named(String), resetView }

public struct SceneFrame: Sendable, Equatable { public let x, y, width, height: Double }

public struct SceneElement: Sendable, Equatable {
    public let id: Int
    public let label: String
    public let value: String
    public let kind: ControlKind
    public let actions: [String]
    public let hint: String?
    public let frame: SceneFrame
    public let isHidden: Bool
}

public struct ControlCoverage: Sendable, Equatable {
    public let undescribed: [Int]      // pickable ids without a control
    public let orphans: [Int]          // control ids without a pickable
}

public struct SceneControls: Sendable, Equatable {
    public static let maxControls = 1_024
    public let controls: [ObjectControl]
    public init(_ controls: [ObjectControl]) throws(SceneControlError)
    public func action(for pick: PickResult?) -> (id: Int, action: ControlAction)?   // activate for button/toggle
    public func coverage(pickables: [Pickable]) -> ControlCoverage
    public func elements(pickables: [Pickable], viewProjection: Mat4, viewport: Vec2) -> [SceneElement]
}

public struct DialControl: Sendable, Equatable {
    public private(set) var step: AssistiveStep
    public private(set) var history: ControlHistory<Double>
    public init(step: AssistiveStep, historyDepth: Int = 100) throws(SceneControlError)
    public var value: Double { get }
    public mutating func increment() -> Bool                // false at the end
    public mutating func decrement() -> Bool
    public mutating func set(index: Int) throws(SceneControlError)
    public mutating func undo() -> Bool
    public mutating func redo() -> Bool
}
```

Rules:

- **Order.** `elements` returns one element per control, in control order.
- **Frame.** The frame comes from the shape bounds of the pickable with the same id, using the projection rule of
  clarification 2.
- **Hidden.** An element is hidden when its pickable is missing, its box centre is behind the camera, or its frame
  lies outside the viewport.

## VisualCoreUI/SceneAccessibility.swift

```swift
@MainActor public enum SceneAccessibility {
    public static func elements(for model: [SceneElement], in container: Any, showsResetView: Bool,
                                handler: @escaping @MainActor (Int, ControlAction) -> Void) -> [UIAccessibilityElement]
    public static func containerActions(showsResetView: Bool,
                                        handler: @escaping @MainActor (Int, ControlAction) -> Void)
                                        -> [UIAccessibilityCustomAction]
}
```

Rules:

- **Hidden elements** are left out.
- **Traits.** `button` → `.button`; `adjustable` → `.adjustable` (increment and decrement call the handler);
  `toggle` → `.button`, plus `.selected` when on.
- **Named actions** become `UIAccessibilityCustomAction`s.
- **Frames.** `accessibilityFrameInContainerSpace` is the element's frame.
- **Reset view.** "Reset view" is a container action with id −1, present only when `showsResetView` is true.

## GLSL vc/clue3d.glsl and VisualCoreParameters/SurfaceClue.swift

```glsl
// #include "vc/clue.glsl"
float vc_clueSurface(vec3 objectPos, vec3 normal, float cell, int shape, int pattern, float aa);
vec2 vc_clueSurfaceCell(vec3 objectPos, vec3 normal, float cell);
```

```swift
public enum SurfaceClue {
    public static func cell(position: SIMD3<Double>, normal: SIMD3<Double>, cell: Double) -> SIMD2<Double>
    public static func coverage(position: SIMD3<Double>, normal: SIMD3<Double>, cell: Double, shape: ClueShape,
                                pattern: CluePattern, antialias: Double) -> Double
}
```

The dominant axis is the largest |n| component, with ties broken in the order x, y, z. The two projected axes are:

- x dominant: (z, y);
- y dominant: (x, z);
- z dominant: (x, y).

From the projected point q, the cell coordinate is p = 2 · fract(q / cell) − 1.

## VisualCoreExperience/HUDScale.swift

```swift
public enum HUDScale {
    public static let minimumTarget: Double = 44
    public static let defaultMaximum: Double = 1.8
    public static func factor(step: Int, maximum: Double = defaultMaximum) throws(HUDScaleError) -> Double
    public static func touchTarget(step: Int, maximum: Double = defaultMaximum) throws(HUDScaleError) -> Double
}
public enum HUDScaleError: Error, Sendable, Equatable { case maximum(Double), step(Int); public var reasonCode: String }
```

The factor is 1.0 for steps ≤ 0. Above that it is min(maximum, 1 + 0.1 · step). The step range is −3…8 and the
maximum range is 1.0…2.0. The reason code is `r3-f08.hud`.
