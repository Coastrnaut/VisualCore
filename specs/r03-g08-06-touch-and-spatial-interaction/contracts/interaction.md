# Contract: R03-G08-06 — Phase Prism interaction

Swift boundary of [plan.md](plan.md); types in [../data-model.md](../data-model.md); lifts in
[../research.md](../research.md) D8. Everything here is a proposal until built. Existing shared signatures were read on
2026-12-10.

## VisualCoreScenes (pure lifts)

```swift
extension TwistControlSession {
    /// M1: reframes the orbit for a new viewport unless a pointer is down; no change when the framer declines.
    public mutating func reframe(framer: inout SphereFramer, viewport: Vec2)
}
extension TwistControlGesture {
    /// M2: as before, now returning whether the orbit had moved (discardable).
    @discardableResult public mutating func resetView() -> Bool
}
extension CarryGesture {
    @discardableResult public mutating func resetView() -> Bool          // M2
}
extension SceneHistoryCommandMap {
    /// M3: `.resetView` → resetView; `.named(n)` → the history command named n; anything else nil.
    public func command(for action: ControlAction) -> Command?
    /// M4: the key-command title of `command`, nil for a command outside the map.
    public func title(of command: Command) -> String?
}
extension SceneHistoryCommand {
    public var title: String { get }                                   // M4: "Undo", "Redo", "Restart level", "Check"
    public static let resetViewTitle: String                           // "Reset view"
}
extension VertexCode {
    /// M5: the finite-only axis-aligned box of the vertices of the triangles whose code lies in `codes`; `.empty`
    /// when none.
    public static func bounds(of mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> MeshBounds
}
#if DEBUG || VISUALCORE_AUTOMATION
/// M6: independent oracles for interaction tests; they never call ScenePicker.
public enum SceneTestGeometry {
    public static func viewProjection(_ camera: OrbitCamera, _ viewport: Vec2) -> Mat4
    public static func screen(_ world: Vec3, _ camera: OrbitCamera, _ viewport: Vec2) -> Vec2?
    public static func inside(_ point: Vec2, _ viewport: Vec2, margin: Double) -> Bool    // ≥ / ≤ on every edge
    public static func rayHitsBox(_ o: Vec3, _ d: Vec3, _ low: Vec3, _ high: Vec3) -> Bool
    public static func triangleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ c: Vec3) -> Double?
    public static func triangleEntry(_ o: Vec3, _ d: Vec3, mesh: Mesh) -> Double?      // nearest; ties keep first
}
#endif
```

The parameter lists of M6 are those of the byte-equal bodies in the adopters' tests (identical labels in every game;
implement amendment: `rayHitsBox` returns `Bool` and `triangleEntry` takes one triangle, as the bodies do; the mesh
overload is the games' one-chunk loop). Harmonic Helix keeps its own `triangleHit` (no 1e-12 slack, so edge hits can
differ) and Ripple Clockwork has no box or triangle oracle.

```swift
// VisualCoreShaderSource (lift M7, implement amendment; GLSL twin vc_saturatedIfWhite in vc/saturate.glsl)
extension LitShading {
    public static func saturatedIfWhite(_ c: SIMD3<Double>, role: SIMD3<Double>) -> SIMD3<Double>
}
```

## PhasePrismScene (pure)

```swift
public enum PrismControl: Sendable, Hashable { case dial(PrismVariable), ring(Int), cage(Int) }
public enum PrismPick: Sendable, Equatable {
    case control(PrismControl), bead(packet: Int, layer: Int, lane: Int), frame, none
}
public enum PrismSelection: Sendable, Equatable { case dial(PrismVariable), ring(Int), cage(Int) }
public struct PrismPendingStep: Sendable, Equatable { public let variable: PrismVariable; public let count: Int }
public enum PrismFeedback: Sendable, Equatable { case cue(PrismCue), announce(String) }

public struct PrismInputSettings: Sendable, Equatable {
    public static let standard: PrismInputSettings                    // 24, 22, 0.5
    public let stepTravel: Double, touchRadius: Double, highlightGain: Double
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(PrismInputError)
}
public enum PrismInputError: Error, Sendable, Equatable {
    case setting(name: String, value: Double)
    public var reasonCode: String { get }                            // "r3-g08.input"
}

public enum PhasePrismPicking {
    public static let sourceBase: Int, lightBase: Int             // 100, 200
    public static let ringsID: Int, cagesID: Int, frameID: Int     // 300, 400, 500
    public static let ringElementBase: Int, cageElementBase: Int                             // 1000, 2000
    public static func pickables(_ snapshot: PrismSceneSnapshot) -> [Pickable]
    public static func elementPickables(_ snapshot: PrismSceneSnapshot, level: PhasePrismLevel) -> [Pickable]
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PhasePrismLevel, snapshot: PrismSceneSnapshot, touchRadius: Double) -> PrismPick
    public static func ring(nearest point: Vec3, level: PhasePrismLevel) -> Int?
    public static func cage(nearest point: Vec3, level: PhasePrismLevel) -> Int?
    public static func facet(nearest point: Vec3, packet: Int, snapshot: PrismSceneSnapshot,
                             level: PhasePrismLevel) -> (layer: Int, lane: Int)?
    public static func twist(chamber: Int, level: PhasePrismLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist?
    public static func target(_ pick: PrismPick, level: PhasePrismLevel, setting: PrismSetting)
        -> TwistTarget<PrismControl>
}

public struct PhasePrismInteraction: Sendable {
    public let level: PhasePrismLevel
    public let settings: PrismInputSettings
    public internal(set) var selection: PrismSelection?
    public internal(set) var pending: PrismPendingStep?
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    public init(level: PhasePrismLevel, snapshot: PrismSceneSnapshot, settings: PrismInputSettings = .standard,
                aspect: Double = 1)
    public func previewSetting(_ state: PrismPlayState) -> PrismSetting?
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PrismSceneSnapshot,
                                state: PrismPlayState, tick: Int) -> PrismInteractionOutput
    public mutating func time(now: Double) -> PrismInteractionOutput
    public mutating func cancel() -> PrismInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: PrismKeyCommand, state: PrismPlayState, tick: Int) -> PrismInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: PrismPlayState,
                                       tick: Int) -> PrismInteractionOutput
    public func accepted(_ action: PhasePrismAction, state: PrismPlayState) -> [PrismFeedback]
    public func rejected(_ rejection: PrismRejection, action: PhasePrismAction,
                         state: PrismPlayState) -> [PrismFeedback]
    /// D4: the action for a commit of `count` on `variable`, nil unless `SteppedCommit.unitStep` and `stepped` agree.
    public static func commitAction(_ variable: PrismVariable, count: Int, level: PhasePrismLevel,
                                    setting: PrismSetting, tick: Int) -> PhasePrismAction?
}

public enum PhasePrismInputMap {
    public static let history: SceneHistoryCommandMap<PrismKeyCommand>
    public static let bindings: [SceneKeyBinding<PrismKeyCommand>]
    public static func command(input: String, modifiers: SceneKeyModifiers) -> PrismKeyCommand?
    public static func controls(level: PhasePrismLevel, state: PrismPlayState) -> [ObjectControl]
    public static func chamberValue(_ chamber: Int, level: PhasePrismLevel, setting: PrismSetting) -> String
    public static func sourceValue(_ packet: Int, level: PhasePrismLevel, setting: PrismSetting) -> String
    public static func ringValue(_ ring: Int, level: PhasePrismLevel, setting: PrismSetting) -> String
    public static func cageValue(_ trap: Int, level: PhasePrismLevel, setting: PrismSetting) -> String
    public static func beadText(packet: Int, layer: Int, lane: Int, level: PhasePrismLevel,
                                setting: PrismSetting) -> String
    public static func refusalText(_ reason: PrismRejectReason, action: PhasePrismAction?, level: PhasePrismLevel,
                                   state: PrismPlayState) -> String?
    public static func commitText(_ outcome: PrismOutcome) -> String?
}

extension PrismShading {
    // linear(…, highlight: Double = 0) and color(…, highlight: Double = 0): 0 is the R03-G08-05 path bit for bit.
    public static func highlightRole(_ partClass: PrismPartClass, look: PrismLook, packet: Int = 0) -> SIMD3<Double>
}
```

`PrismPlayState` is the play state of R03-G08-01 (`PhasePrismPlay.swift`). `handle` picks only at the first `began`
of a touch (one pick per touch-down). Fail-closed paths: plan.md.

## PhasePrismExperience (iOS)

```swift
@MainActor public final class PhasePrismInputView: SceneInteractionView<PhasePrismInteraction> {
    public init(settings: PrismInputSettings = .standard)
    public func update(level: PhasePrismLevel, snapshot: PrismSceneSnapshot, state: PrismPlayState, tick: Int? = nil)
}
extension PhasePrismLitDrawing {
    public func setHighlight(_ selection: PrismSelection?, gain: Double)
}
```

Uniforms `u_highlight` and `u_highlightCode` (`HighlightUniforms.set(_:strength:code:)`) exist only in the highlight
variants of the cages, chambers, sources and rings programs (classes 7 … 10: the same sources with
`#define PRISM_HIGHLIGHT`). A selected chamber or source draws its part in its variant with the whole-part code; a
selected ring draws the rings part with code r + 1; a selected cage the cages part with code t + 1. Every other part
keeps its R03-G08-05 program, so the five lit stills stay byte-identical with nothing selected.
