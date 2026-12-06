# Contract: R03-G06-06 interaction

Proposed public surface (final names may move only through the implement log in plan.md). Types in
[../data-model.md](../data-model.md); decisions in [../research.md](../research.md).

## VisualCoreScenes (pure; lifts L1 … L7, plan §Lifts)

```swift
extension RingTwist {                                                   // L1, SteppedControls.swift
    public init?(centre: Vec3, axis: Vec3, radius: Double, camera: OrbitCamera, viewport: Vec2,
                 minimumExtent: Double)
    public func usable(at touch: Vec2, touchRadius: Double) -> RingTwist?   // nil within touchRadius of centre
}
extension SteppedCommit {                                               // L2
    public static func wrap(_ value: Int, places: Int) -> Int          // ((v mod n) + n) mod n; 0 for n < 1
}
public enum SceneSelectionCycle {                                       // L3, SceneSelectionCycle.swift
    public static func next(in order: [Int], current: Int?, forward: Bool) -> Int?
    public static func next(count: Int, current: Int?, forward: Bool) -> Int?
}
extension SceneAnnouncements {                         // L4, new SceneAnnouncements+LevelEnded.swift
    public static func levelEnded(failed: Bool) -> String              // outOfMoves or solved
}
extension SceneInputRanges {                                            // L5
    /// The first (name, value), in field order, that is not finite or lies outside its range; nil: valid
    /// (the per-field order of Prism, Ripple and Spires; implement round 1).
    public static func firstRefusal(_ fields: [(name: String, value: Double, range: ClosedRange<Double>)])
        -> (name: String, value: Double)?
}
extension ScenePicker {                                                 // L6, ScenePicker+TouchPick.swift
    /// The radius clamped to ≥ minimumTouchRadius, `pick` (a throw is a miss), then — when the touch lies inside
    /// the viewport and `fallbackEligible` is given — `nearestProjectedMesh` over the eligible ids.
    public static func touchPick(touch: Vec2, viewport: Vec2, camera: OrbitCamera, among pickables: [Pickable],
                                 touchRadius: Double, fallbackEligible: ((Int) -> Bool)?) -> (id: Int, point: Vec3)?
    /// As `touchPick`, also saying whether the mesh fallback supplied the hit (Archipelago's crown rule needs it;
    /// implement round 1); `touchPick` delegates to it.
    public static func touchHit(touch: Vec2, viewport: Vec2, camera: OrbitCamera, among pickables: [Pickable],
                                touchRadius: Double, fallbackEligible: ((Int) -> Bool)?)
        -> (id: Int, point: Vec3, meshFallback: Bool)?
}
extension SphereFraming {                                               // L7
    /// The orbit for a new aspect: authored limits for `aspect`; a moved orbit keeps its offsets from the authored
    /// view and its distance (as Harmonic Archipelago's and Color Alchemy Spires' `reframe(viewport:)`).
    public static func reframed(_ orbit: BoundedOrbit, centre: Vec3, radius: Double, aspect: Double) -> BoundedOrbit
}
extension SelectionHighlight {                                          // L8
    public static func raisedCap(_ cap: Double) -> Double
    public static func covered(strength: Double, want: Double, code: Int) -> Double
}
```

## VisualCoreRendering

```swift
public enum HighlightUniforms {                                         // L8, HighlightUniforms.swift
    public static let strength: String       // "u_highlight"
    public static let code: String           // "u_highlightCode"
    public static let wholePart: Int         // -1
    @MainActor public static func set(_ program: ShaderProgram, strength: Double, code: Int = wholePart)
}
// GLSL/vc/highlight.glsl                                                   L8
// float vc_highlightCovered(float strength, float wantCode, int code);
```

## VisualCoreUI (iOS; lift L9, plan §Lifts)

```swift
@MainActor public protocol SceneInteractionDriving {
    associatedtype Snapshot; associatedtype State; associatedtype Command; associatedtype Output: Equatable
    var orbit: BoundedOrbit { get }
    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Snapshot, state: State, tick: Int) -> Output
    mutating func command(_ command: Command, state: State, tick: Int) -> Output
    mutating func accessibility(_ action: ControlAction, control id: Int, state: State, tick: Int) -> Output
    mutating func time(now: Double) -> Output
    mutating func cancel() -> Output
    static func isQuiet(_ output: Output) -> Bool
    static var resetViewCommand: Command { get }
}
@MainActor open class SceneInteractionView<Driver: SceneInteractionDriving>: UIView {
    public var onOutput: ((Driver.Output) -> Void)?
    public internal(set) var driver: Driver?
    public internal(set) var tick: Int
    // send(_:), perform(_:), performAccessibility(id:action:), time(now:), cancelGesture(), deliver(_:),
    // touches forwarding through SceneInputHost, key commands, window and layout hooks, refreshAccessibility()
    open func elementModel() -> [SceneElement]                 // the game's elements
    open func accessibilityFocus(id: Int?)                      // the game's focus rule
}
```

Adopters: Prism Symphony, Harmonic Archipelago and Color Alchemy Spires input views (the three near-identical
bodies); Ripple Clockwork and Harmonic Helix keep theirs (a non-optional interaction and their own accessibility
dispatch: real differences).

## GradientLocksmithScene (pure)

```swift
public enum LockPick: Sendable, Equatable { case wheel(Int), belt(Int), pin(Int), hub, none }
public enum LockControl: Sendable, Hashable { case wheel(Int), pin(Int) }
public enum LockSelection: Sendable, Equatable { case wheel(Int), pin(Int) }
public struct LockPendingTurn: Sendable, Equatable { public let wheel: Int; public let count: Int }
public enum LockFeedback: Sendable, Equatable { case cue(LockCue), announce(String) }

public struct LockInputSettings: Sendable, Equatable {
    public static let standard: LockInputSettings              // 24, 22, 0.5
    public let stepTravel: Double, touchRadius: Double, highlightGain: Double
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(LockInputError)
}
public enum LockInputError: Error, Sendable, Equatable {
    case setting(name: String, value: Double)
    public var reasonCode: String { get }                      // "r3-g06.input"
}

public enum GradientLocksmithPicking {
    public static let beltBase: Int                            // 100
    public static let pinsID: Int                              // 200
    public static let hubID: Int                               // 300
    public static let pinElementBase: Int                      // 1000
    public static func pickables(_ snapshot: LockSceneSnapshot) -> [Pickable]
    public static func elementPickables(_ snapshot: LockSceneSnapshot, level: GradientLocksmithLevel) -> [Pickable]
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: GradientLocksmithLevel, touchRadius: Double) -> LockPick
    public static func pin(nearest point: Vec3, level: GradientLocksmithLevel) -> Int?
    public static func twist(wheel: Int, level: GradientLocksmithLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist?
    public static func target(_ pick: LockPick, level: GradientLocksmithLevel) -> TwistTarget<LockControl>
}

public struct GradientLocksmithInteraction: Sendable {
    public let level: GradientLocksmithLevel
    public let settings: LockInputSettings
    public internal(set) var selection: LockSelection?
    public internal(set) var pending: LockPendingTurn?
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    public init(level: GradientLocksmithLevel, snapshot: LockSceneSnapshot, settings: LockInputSettings = .standard,
                aspect: Double = 1)
    public func previewOffsets(_ state: GradientLocksmithState) -> LockOffsets?
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: LockSceneSnapshot,
                                state: GradientLocksmithState, tick: Int) -> LockInteractionOutput
    public mutating func time(now: Double) -> LockInteractionOutput
    public mutating func cancel() -> LockInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: LockKeyCommand, state: GradientLocksmithState, tick: Int)
        -> LockInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: GradientLocksmithState,
                                       tick: Int) -> LockInteractionOutput
    public func accepted(_ action: GradientLocksmithAction, state: GradientLocksmithState) -> [LockFeedback]
    public func rejected(_ rejection: ActionRejected, action: GradientLocksmithAction,
                         state: GradientLocksmithState) -> [LockFeedback]
}

public enum GradientLocksmithInputMap {
    public static let bindings: [SceneKeyBinding<LockKeyCommand>]
    public static func command(input: String, modifiers: SceneKeyModifiers) -> LockKeyCommand?
    public static func controls(level: GradientLocksmithLevel, state: GradientLocksmithState) -> [ObjectControl]
    public static func wheelLabel(_ wheel: Int) -> String
    public static func wheelValue(_ wheel: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String
    public static func pinLabel(_ pin: Int) -> String
    public static func pinValue(_ pin: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String
    public static func refusalText(_ reason: LockRejectReason, wheel: Int?, level: GradientLocksmithLevel,
                                   state: GradientLocksmithState) -> String?
    public static func commitText(_ status: LockStatus) -> String?
}

extension LockShading {
    // color(…, highlight: Double = 0) and linear(…, highlight:): 0 is the R03-G06-05 path bit for bit.
}
```

`handle` picks only at the first `began` of a touch (one pick per touch-down). Fail-closed paths: plan.md.

## GradientLocksmithExperience (iOS)

```swift
@MainActor public final class GradientLocksmithInputView: SceneInteractionView<GradientLocksmithInteraction> {
    public init(settings: LockInputSettings = .standard)
    public func update(level: GradientLocksmithLevel, snapshot: LockSceneSnapshot, state: GradientLocksmithState,
                       tick: Int? = nil)
}
extension GradientLocksmithLitDrawing {
    public func setHighlight(_ selection: LockSelection?, gain: Double)
}
```

Uniforms `u_highlight` and `u_highlightCode` (`HighlightUniforms`) exist only in the highlight variants of the wheel,
pins and belt programs (classes 5, 6, 7: the same source with `#define LOCK_HIGHLIGHT`). A selected wheel draws its
wheel part (and its belt when geared) in a variant with code −1; a selected pin draws the pins part in the pins
variant with code p + 1. Every other part keeps its R03-G06-05 program, so the five lit stills stay byte-identical
with nothing selected.
