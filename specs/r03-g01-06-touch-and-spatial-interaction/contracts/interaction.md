# Contract: interaction, picking, input map and iOS bridge (R03-G01-06)

## HarmonicHelixScene (pure; every public declaration has `///` documentation)

```swift
public enum HarmonicHelixInputError: Error, Sendable, Equatable {
    case setting(name: String, value: Double)
    public var reasonCode: String { "r3-g01.input" }
}

public struct HelixInputSettings: Sendable, Equatable {
    public static let standard: HelixInputSettings          // 24, 22, 1.3
    public let stepTravel, touchRadius, highlightRim: Double
    public init(stepTravel: Double, touchRadius: Double, highlightRim: Double) throws(HarmonicHelixInputError)
}

public enum HelixPickTarget: Sendable, Equatable { case spiral(Int), ring(Int), volume(Int), empty }

public enum HarmonicHelixPicking {
    /// Spiral tubes (ids 0…), ring meshes (100…), volume meshes (200…) of `snapshot`'s level and steps.
    public static func pickables(level: HarmonicHelixLevel, snapshot: HelixSceneSnapshot) -> [Pickable]
    public static func target(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              touchRadius: Double) -> (target: HelixPickTarget, point: Vec3?)
    /// Research D3: the unit screen direction of +z at `point`, or (1, 0) when it is foreshortened below 0.25.
    public static func dragDirection(at point: Vec3, viewport: Vec2, camera: OrbitCamera) -> Vec2
}

extension HelixSceneFraming {
    public static func orbitLimits(_ snapshot: HelixSceneSnapshot) -> OrbitLimits          // research D6
    public static func camera(_ snapshot: HelixSceneSnapshot, orbit: BoundedOrbit) -> OrbitCamera
}

public enum HelixKeyCommand: String, Sendable, CaseIterable {
    case nextDial, previousDial, pendingUp, pendingDown, apply, clearPending, undo, redo, restart, check, resetView
}

public enum HelixFeedback: Sendable, Equatable { case cue(RejectCue, dial: Int?), announce(String) }

public struct HelixInteractionOutput: Sendable, Equatable {
    public var actions: [HarmonicHelixAction]       // 0 or 1
    public var selection: Int?
    public var pending: HelixPendingTurn?
    public var cameraChanged: Bool
    public var feedback: [HelixFeedback]
}

public struct HelixPendingTurn: Sendable, Equatable { public let dial: Int; public let steps: Int }

public struct HarmonicHelixInteraction: Sendable {
    public init(level: HarmonicHelixLevel, snapshot: HelixSceneSnapshot,
                settings: HelixInputSettings = .standard)
    public private(set) var selection: Int?
    public private(set) var pending: HelixPendingTurn?
    public private(set) var orbit: BoundedOrbit
    public var camera: OrbitCamera { get }
    /// The steps to draw: `state.steps` with the pending turn applied (mod steps), or `state.steps`.
    public func previewSteps(_ state: HarmonicHelixState) -> [Int]
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: HelixSceneSnapshot,
                                state: HarmonicHelixState, tick: Int) -> HelixInteractionOutput
    public mutating func handle(_ command: HelixKeyCommand, state: HarmonicHelixState,
                                tick: Int) -> HelixInteractionOutput
    public mutating func select(dial: Int?, state: HarmonicHelixState) -> HelixInteractionOutput   // a11y focus
    public mutating func time(now: Double) -> HelixInteractionOutput                // arbiter timeouts (double tap)
    public mutating func cancel() -> HelixInteractionOutput                         // system cancel
    public func rejected(_ rejection: ActionRejected, action: HarmonicHelixAction,
                         state: HarmonicHelixState? = nil) -> HelixInteractionOutput
    public func controls(state: HarmonicHelixState) -> SceneControls               // one adjustable per dial
}
```

## HarmonicHelixScene additions to R03-G01-05 types

```swift
extension HelixShading {
    public static func shade(_ partClass: HelixPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: HelixLook, highlight: Double) -> SIMD3<Double>
}
```

`highlight` multiplies the emission (rim and core) of spirals only (research D7, amendment 1). The existing overload
equals `highlight: 1`.

## HarmonicHelixExperience (iOS)

```swift
@MainActor public final class HarmonicHelixInputView: UIView {
    public init(interaction: HarmonicHelixInteraction, handler: @escaping @MainActor (HelixInteractionOutput) -> Void)
    public var interaction: HarmonicHelixInteraction { get }
    public func update(snapshot: HelixSceneSnapshot, state: HarmonicHelixState, tick: Int)
    public override var keyCommands: [UIKeyCommand]? { get }       // HelixKeyCommand table
    // touches → PointerEvent (points, CACurrentMediaTime-free timestamps from UITouch.timestamp)
    // accessibilityElements ← SceneAccessibility.elements(for: controls.elements(...), showsResetView: orbit.isMoved)
}

extension HarmonicHelixLitDrawing {
    public func setHighlight(spiral: Int?, factor: Double)      // uniform only; no rebuild
}
```

## Rules

- **One action per gesture.** An action list never holds more than one action.
- **Transcripts are deterministic.** The same inputs give the same outputs: no clock, no randomness; timestamps come
  only from events.
- **The camera never touches `HarmonicHelixState`.**
- **Gestures are cancelled cleanly.** A cancelled or second-pointer dial drag returns no action and clears the
  pending turn.
- **Not playing.** When the level is solved or failed, a drag from a spiral enters `explaining` and announces the
  `levelEnded` text once. Undo, redo and restart still pass.
