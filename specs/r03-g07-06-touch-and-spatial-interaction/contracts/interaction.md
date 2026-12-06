# Contract: R03-G07-06 — Bessel Fountain interaction

Proposed public API; final names are fixed at implement and recorded in the API baseline. Lifts per
[research.md](../research.md) D8; types per [data-model.md](../data-model.md).

## VisualCoreScenes (pure lifts)

```swift
public enum SceneHitSplit {                                          // L1
    /// True when `point.y >= height` (the boundary counts as upper); reads y only, so a NaN y is false and +∞ true
    /// (byte-equal to Archipelago's `isCrown`; implement amendment).
    public static func isUpper(_ point: Vec3, at height: Double) -> Bool
    /// `fallbackUpper` when the hit came from the mesh fallback, else `isUpper(point, at: height)`.
    public static func upper(point: Vec3, meshFallback: Bool, at height: Double, fallbackUpper: Bool) -> Bool
}

public enum SceneNearest {                                           // L2
    /// argmin |values[i] − value|, ties to the lower index; nil for an empty list or a non-finite value
    /// (non-finite entries are skipped).
    public static func index(of value: Double, among values: [Double]) -> Int?
    /// argmin |points[i] − point|² (squared distance), ties to the lower index; nil as above.
    public static func index(of point: Vec3, among points: [Vec3]) -> Int?
    /// The span holding `value` (distance 0), else the nearest span by distance to its nearer end; ties lower.
    public static func index(of value: Double, spans: [ClosedRange<Double>]) -> Int?
    /// √(x² + z²): the distance of `point` from the world y axis.
    public static func radial(_ point: Vec3) -> Double
}

extension SceneAnnouncements {                                       // L3, L4 (new file)
    public static let minusSign: String                              // "\u{2212}"
    /// "+k" for k ≥ 0 … as the earlier copies: "+0", "+3", "−2" (U+2212).
    public static func signed(_ value: Int) -> String
    /// `value` with exactly `places` decimals, locale-free (`String(format:)` on the exact binary value, so an exact
    /// tie rounds to even: 1.25 at one place is "1.2"), U+2212 for negatives, unsigned when it prints as zero; "?" for
    /// non-finite (implement amendment).
    public static func decimal(_ value: Double, places: Int) -> String
}

extension TwistGestureOutput {                                       // L6 (new file)
    /// True when events[index] is `.select(c)` followed by `.pending(c, _)` of the same control (a twist start).
    public func startsTwist(at index: Int) -> Bool
}

extension SteppedCommit {                                            // L7
    /// ±1 when `resolve(current:count:places:)` is `.step(±1)`, nil otherwise (`.set` or nil). Locksmith adopts it
    /// at its commit mapping only; its pending guard `abs(count) <= 1` accepts 0 and stays (implement amendment).
    public static func unitStep(current: Int, count: Int, places: Int) -> Int?
}

extension VertexCode {                                               // L9 (new file)
    /// Indices of the triangles of `mesh` whose three vertices decode (uv.x at `scale`) into `codes`.
    public static func triangles(of mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> [Int]
}

extension SelectionHighlight {                                       // L8
    /// `strength(strength)` when > 0 and (low < 0: whole part, or round(low) ≤ code ≤ round(high)), else 0;
    /// `covered(strength:want:code:)` equals `covered(strength:low: want, high: want, code:)` for every input.
    public static func covered(strength: Double, low: Double, high: Double, code: Int) -> Double
}
```

## VisualCoreRendering (L8) and VisualCoreUI (L5)

```swift
extension HighlightUniforms {
    public static let codeHigh: String                               // "u_highlightCodeHigh"
    /// Writes strength, `codes.lowerBound` to `u_highlightCode` and `codes.upperBound` to `u_highlightCodeHigh`.
    @MainActor public static func set(_ program: ShaderProgram, strength: Double, codes: ClosedRange<Int>)
}
// vc/highlight.glsl: highp float vc_highlightCoveredRange(highp float strength, highp float low, highp float high,
//                                                         int code); vc_highlightCovered is unchanged.

public protocol TwistSelectionOutput: Equatable {                    // VisualCoreUI
    associatedtype Action
    associatedtype Feedback
    associatedtype Selection: Equatable
    associatedtype Pending: Equatable
    var actions: [Action] { get }                                    // only isEmpty is read
    var cameraChanged: Bool { get }
    var feedback: [Feedback] { get }                                 // only isEmpty is read
    var selection: Selection? { get }
    var pending: Pending? { get }
}
public protocol TwistSelectionState {                                // the driver side
    associatedtype Selection: Equatable
    associatedtype Pending: Equatable
    var selection: Selection? { get }
    var pending: Pending? { get }
}
// TwistSelectionOutput gets isEventless (no actions, no camera change, no feedback) and isQuiet(before:) over a
// TwistSelectionState; SceneInteractionDriving (iOS) gets a default isQuiet(_:before:) where Self: TwistSelectionState
// and Output: TwistSelectionOutput with the same Selection and Pending: eventless, selection and pending unchanged
// (the byte-equal body of the five input views). Implement amendment: `feedback: [Feedback]` replaces the sketched
// `feedbackIsEmpty: Bool`, so every existing output conforms with an empty extension.
```

## BesselFountainScene (pure)

```swift
public enum FountainPick: Sendable, Equatable {
    case dial(slot: Int, dial: FountainDial), crown(Int), slab(Int), water(ring: Int), pump, rim, none
}
public enum FountainControl: Sendable, Hashable {
    case dial(slot: Int, dial: FountainDial), crown(Int), slab(Int), water(ring: Int), pump
}
public enum FountainSelection: Sendable, Equatable { case dial(slot: Int, dial: FountainDial), crown(Int), slab(Int) }
public struct FountainPendingStep: Sendable, Equatable {
    public let slot: Int; public let dial: FountainDial; public let count: Int
    public let refused: FountainRejectReason?
}
public enum FountainFeedback: Sendable, Equatable { case cue(FountainCue), announce(String) }

public struct FountainInputSettings: Sendable, Equatable {
    public static let standard: FountainInputSettings                 // 24, 22, 0.5
    public let stepTravel: Double, touchRadius: Double, highlightGain: Double
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(FountainInputError)
}
public enum FountainInputError: Error, Sendable, Equatable {
    case setting(name: String, value: Double)
    public var reasonCode: String { get }                            // "r3-g07.input"
}

public enum BesselFountainPicking {
    public static let crownsID: Int, lidsID: Int, waterID: Int, pumpID: Int, rimID: Int   // 100, 200, 300, 400, 500
    public static let dialSplit: Double                              // 0.12 above the plinth top
    public static func pickables(_ snapshot: FountainSceneSnapshot) -> [Pickable]
    public static func elementPickables(_ snapshot: FountainSceneSnapshot, level: BesselFountainLevel) -> [Pickable]
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: BesselFountainLevel, touchRadius: Double) -> FountainPick
    public static func dial(slot: Int, point: Vec3, meshFallback: Bool, level: BesselFountainLevel) -> FountainDial
    public static func crown(nearest point: Vec3, level: BesselFountainLevel) -> Int?
    public static func slab(nearest point: Vec3, level: BesselFountainLevel) -> Int?
    public static func ring(nearest point: Vec3, level: BesselFountainLevel) -> Int
    public static func twist(slot: Int, level: BesselFountainLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist?
    public static func target(_ pick: FountainPick, level: BesselFountainLevel) -> TwistTarget<FountainControl>
}

public struct BesselFountainInteraction: Sendable {
    public let level: BesselFountainLevel
    public let settings: FountainInputSettings
    public internal(set) var selection: FountainSelection?
    public internal(set) var pending: FountainPendingStep?
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    public init(level: BesselFountainLevel, snapshot: FountainSceneSnapshot,
                settings: FountainInputSettings = .standard, aspect: Double = 1)
    public func previewSetting(_ state: BesselFountainState) -> FountainSetting?
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: FountainSceneSnapshot,
                                state: BesselFountainState, tick: Int) -> FountainInteractionOutput
    public mutating func time(now: Double) -> FountainInteractionOutput
    public mutating func cancel() -> FountainInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: FountainKeyCommand, state: BesselFountainState, tick: Int)
        -> FountainInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: BesselFountainState,
                                       tick: Int) -> FountainInteractionOutput
    public func accepted(_ action: BesselFountainAction, state: BesselFountainState) -> [FountainFeedback]
    public func rejected(_ rejection: ActionRejected, action: BesselFountainAction,
                         state: BesselFountainState) -> [FountainFeedback]
}

public enum BesselFountainInputMap {
    public static let bindings: [SceneKeyBinding<FountainKeyCommand>]
    public static func command(input: String, modifiers: SceneKeyModifiers) -> FountainKeyCommand?
    public static func controls(level: BesselFountainLevel, state: BesselFountainState) -> [ObjectControl]
    public static func slotValue(_ slot: Int, level: BesselFountainLevel, setting: FountainSetting) -> String
    public static func crownValue(_ crown: Int, level: BesselFountainLevel, setting: FountainSetting) -> String
    public static func slabValue(_ slab: Int, level: BesselFountainLevel, setting: FountainSetting) -> String
    public static func ringValue(_ ring: Int, level: BesselFountainLevel, setting: FountainSetting) -> String
    public static func pumpValue(level: BesselFountainLevel, setting: FountainSetting) -> String
    public static func refusalText(_ reason: FountainRejectReason, slot: Int?, level: BesselFountainLevel,
                                   state: BesselFountainState) -> String?
    public static func commitText(_ status: FountainStatus) -> String?
}

extension FountainShading {
    // color(…, highlight: Double = 0) and linear(…, highlight:): 0 is the R03-G07-05 path bit for bit.
}
```

`BesselFountainState` is the play state of R03-G07-01 (`BesselFountainPlay.swift`). `handle` picks only at the first
`began` of a touch (one pick per touch-down). Fail-closed paths: plan.md.

## BesselFountainExperience (iOS)

```swift
@MainActor public final class BesselFountainInputView: SceneInteractionView<BesselFountainInteraction> {
    public init(settings: FountainInputSettings = .standard)
    public func update(level: BesselFountainLevel, snapshot: FountainSceneSnapshot, state: BesselFountainState,
                       tick: Int? = nil)
}
extension BesselFountainLitDrawing {
    public func setHighlight(_ selection: FountainSelection?, gain: Double)
}
```

Uniforms `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh` exist only in the highlight variants of the
emitter, crowns and lids programs (classes 7, 8, 9: the same source with `#define FOUNTAIN_HIGHLIGHT`). A selected
dial draws its emitter part in the emitter variant with its code range (the whole part at level 0); a selected crown
draws the crowns part in the crowns variant with c + 1 … c + 1; a selected slab the lids part with l + 1 … l + 1.
Every other part keeps its R03-G07-05 program, so the five lit stills stay byte-identical with nothing selected.
