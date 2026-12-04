# Contract: shared commit mapping, Archipelago interaction, picking, input map and iOS view (R03-G04-06)

Every public declaration carries `///` documentation; the API baseline is updated in the same commit. Names are
proposals until built; the implement step records any change under plan.md §Implementation decisions.

## VisualCoreScenes (pure)

```swift
public enum SteppedCommit {
    public enum Outcome: Sendable, Equatable { case step(Int), set(index: Int) }
    /// nil for count 0, places < 2 or current outside 0 ..< places; count clamped to ±(places − 1).
    public static func resolve(current: Int, count: Int, places: Int) -> Outcome?
}
```

## HarmonicArchipelagoScene (pure)

```swift
public struct ArchipelagoInputSettings: Sendable, Equatable {
    public static let standard: ArchipelagoInputSettings              // 24, 22, 0.5
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(ArchipelagoInputError)
}
public enum ArchipelagoInputError: Error, Sendable, Equatable { case setting(name: String, value: Double) }
public enum ArchipelagoControlKind: Sendable, Hashable { case mode, phase }
public struct ArchipelagoControl: Sendable, Hashable { public let island: Int; public let kind: ArchipelagoControlKind }
public enum ArchipelagoPickTarget: Sendable, Equatable { case control(ArchipelagoControl),
    fixedControl(ArchipelagoControl), island(Int), bridge(Int), blocker(ArchipelagoPartKind, Int), empty }
public enum HarmonicArchipelagoPicking {
    public static let crownSplit: Double = 0.04       // world units above the anchor
    public static func pickables(_ snapshot: ArchipelagoSceneSnapshot) -> [Pickable]
    public static func target(at: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              level: HarmonicArchipelagoLevel, touchRadius: Double) -> (ArchipelagoPickTarget, Vec3?)
    public static func twist(island: Int, level: HarmonicArchipelagoLevel, viewport: Vec2,
                             camera: OrbitCamera, minimumExtent: Double) -> RingTwist?
}
public struct HarmonicArchipelagoInteraction: Sendable {
    public init(level: HarmonicArchipelagoLevel, snapshot: ArchipelagoSceneSnapshot,
                settings: ArchipelagoInputSettings = .standard)
    public var camera: OrbitCamera { get }
    public var orbit: BoundedOrbit { get }
    public internal(set) var selection: ArchipelagoSelection?
    public internal(set) var pending: ArchipelagoPendingStep?
    public func previewSettings(_ state: HarmonicArchipelagoState) -> ArchipelagoSettings
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: ArchipelagoSceneSnapshot,
                                state: HarmonicArchipelagoState, tick: Int) -> ArchipelagoInteractionOutput
    public mutating func command(_ command: ArchipelagoKeyCommand, state: HarmonicArchipelagoState,
                                 tick: Int) -> ArchipelagoInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: HarmonicArchipelagoState,
                                       tick: Int) -> ArchipelagoInteractionOutput   // HarmonicArchipelagoInputMap.swift
    public mutating func select(island: Int?, state: HarmonicArchipelagoState) -> ArchipelagoInteractionOutput
    public mutating func select(bridge: Int?, state: HarmonicArchipelagoState) -> ArchipelagoInteractionOutput
    public mutating func time(now: Double) -> ArchipelagoInteractionOutput
    public mutating func cancel() -> ArchipelagoInteractionOutput
    public func rejected(_ rejection: ActionRejected, action: HarmonicArchipelagoAction,
                         state: HarmonicArchipelagoState) -> [ArchipelagoFeedback]
}
public enum HarmonicArchipelagoInputMap {
    public static let bindings: [SceneKeyBinding<ArchipelagoKeyCommand>]
    public static func controls(level: HarmonicArchipelagoLevel, state: HarmonicArchipelagoState,
                                pending: ArchipelagoPendingStep?) -> [ObjectControl]
    public static func bridgeReading(_ bridge: Int, level: HarmonicArchipelagoLevel,
                                     settings: ArchipelagoSettings) -> String
    public static func refusalText(_ reason: ArchipelagoRejection, island: Int?, level: HarmonicArchipelagoLevel,
                                   state: HarmonicArchipelagoState) -> String?
}
extension ArchipelagoShading {
    public static let selectionCap: Double                // 0.40
    /* linear(…, select: Double = 0) and color(…, select:) */
}
```

`handle` asks the picker only at the first `began` of a touch (one pick per touch-down). Fail-closed: see plan.md.

## HarmonicArchipelagoExperience (iOS)

```swift
@MainActor public final class HarmonicArchipelagoInputView: UIView {  // touches, key commands, accessibility
    public var onOutput: ((ArchipelagoInteractionOutput) -> Void)?
    public func update(level: HarmonicArchipelagoLevel, snapshot: ArchipelagoSceneSnapshot,
                       state: HarmonicArchipelagoState)
}
extension HarmonicArchipelagoLitDrawing {
    public func setSelection(_ selection: ArchipelagoSelection?, gain: Double)
}
```

GLSL: `uniform float u_select;` in the island, membrane and stone lit fragments (0 when nothing is selected); the
look digest and the five R03-G04-05 lit stills are unchanged at select 0 (Harmonic Archipelago has no shader pins
or golden frames before R03-G04-09).

## Prism Symphony

No public change. `PrismSymphonyInteraction.commitAction` calls `SteppedCommit.resolve` and maps `.step(k)` to
`.turn(prism:by: k, tick:)` and `.set(index: j)` to `.set(prism:index: j, tick:)`. The pinned interaction digest is
unchanged.
