# Contract: R03-G05-06 interaction

Signatures are proposals; the implementation may adjust names only with a matching edit here.

## VisualCoreScenes

```swift
public enum CarryTarget<Source: Hashable & Sendable>: Sendable, Equatable {
    case source(Source), blockedSource(Source), selectable(Source), blocker, empty
}
public enum CarryGestureEvent<Source: Hashable & Sendable, Target: Hashable & Sendable>: Sendable, Equatable {
    case select(Source), hover(Target?), drop(Source, Target), blocked(Source)
    case cancelCarry, clearSelection, explain
}
public struct CarryGestureOutput<Source, Target>: Sendable, Equatable {
    public var events: [CarryGestureEvent<Source, Target>]
    public var cameraChanged: Bool
}
public struct CarryGesture<Source: Hashable & Sendable, Target: Hashable & Sendable>: Sendable {
    public internal(set) var orbit: BoundedOrbit
    public var isCarrying: Bool { get }
    public init(orbit: BoundedOrbit)
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, target: () -> CarryTarget<Source>,
                                dropTarget: (Vec2) -> Target?, ended: Bool) -> CarryGestureOutput<Source, Target>
    public mutating func time(now: Double) -> CarryGestureOutput<Source, Target>
    public mutating func cancel() -> CarryGestureOutput<Source, Target>
    public mutating func resetView()
    public mutating func makeInert()
}

public struct SelectionHighlight<Key: Equatable & Sendable>: Sendable, Equatable {
    public static var cap: Double { get }                 // 0.40
    public static func strength(_ gain: Double) -> Double // 0 for non-finite or ≤ 0, else min(gain, 1)
    public private(set) var key: Key?
    public private(set) var strength: Double
    public init()
    public mutating func set(_ key: Key?, gain: Double)    // nil key or zero strength clears both
    public func strength(for key: Key) -> Double
}

public enum SceneInputRanges {
    public static let stepTravel: ClosedRange<Double>     // 8 … 64
    public static let touchRadius: ClosedRange<Double>    // 22 … 44
    public static let highlightGain: ClosedRange<Double>  // 0 … 1
    public static func check(_ value: Double, in range: ClosedRange<Double>) -> Bool
}
```

Rules: research D1 and D8. A `cancelCarry` is reported for every carry that ends without a drop. `hover` is reported
when a carry starts (its first target, possibly nil) and when the target changes. Non-finite input is ignored.

## VisualCoreUI (iOS)

```swift
@MainActor public final class SceneInputHost {
    public init()
    public var hasTouches: Bool { get }
    public var touchCount: Int { get }
    public func removeAllTouches()
    public func events(for touches: Set<UITouch>, phase: PointerPhase, in view: UIView) -> [PointerEvent]
    public func start(onFocus: @escaping (ObjectIdentifier?) -> Void, onResign: @escaping () -> Void)
    public func stop()
    @discardableResult
    public func refresh(model: [SceneElement], showsResetView: Bool, in view: UIView,
                        trailing: [UIAccessibilityElement] = [],
                        perform: @escaping @MainActor (Int, ControlAction) -> Void) -> [Int]
    public func elementID(for identity: ObjectIdentifier?) -> Int?
    public var elementModel: [SceneElement] { get }
    public var objectElements: [UIAccessibilityElement] { get }
    public var elementIDs: [Int] { get }
    public var showsResetView: Bool { get }
    public static func staticTextElements(for entries: [SceneElement], in container: Any) -> [UIAccessibilityElement]
    func events(locations: [CGPoint], phase: PointerPhase, timestamps: [Double],
                keys: [ObjectIdentifier]) -> [PointerEvent]                                  // internal; tests
}
```

Rules: research D9. Implementation adjustments (2026-12-05): the test entry takes touch keys so ids persist across
calls; `trailing:` carries Ripple's part and Helix's ring static elements, republished only when their objects change;
`staticTextElements(for:in:)` is the shared body of those two views' static-element builders; `onResign` fires only
while a touch is down; `removeAllTouches()` and `touchCount` replace the views' direct use of their id tables.
The four earlier input views produce the same outputs and element models after adoption; their
simulator input tests are the proof.

## ColorAlchemySpiresScene

```swift
public enum SpireSource: Sendable, Hashable { case tray(Int), plinth(Int), cell(Int), beam(Int) }
public enum SpireDrop: Sendable, Hashable { case cell(Int), tray }
public enum SpirePick: Sendable, Equatable { case cell(Int), slot(Int), beam(Int), none }
public enum SpireSelection: Sendable, Equatable { case cell(Int), beam(Int) }

public struct SpireInputSettings: Sendable, Equatable {
    public static let standard: SpireInputSettings        // 22, 0.5
    public let touchRadius: Double
    public let highlightGain: Double
    public init(touchRadius: Double, highlightGain: Double) throws(SpireInputError)
}
public enum SpireInputError: Error, Sendable, Equatable {
    case setting(name: String, value: Double)
    public var reasonCode: String { get }                 // "r3-g05.input"
}

public enum ColorAlchemySpiresPicking {
    public static let beamBase: Int                       // 100
    public static let trayID: Int                         // 200
    public static let trayElementBase: Int                // 300
    public static func pickables(_ snapshot: SpireSceneSnapshot) -> [Pickable]
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: ColorAlchemySpiresLevel, touchRadius: Double) -> SpirePick
    public static func slot(atWorldX x: Double, kinds: Int) -> Int
    public static func source(_ pick: SpirePick, level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState)
        -> CarryTarget<SpireSource>
    public static func drop(_ pick: SpirePick, from source: SpireSource) -> SpireDrop?
}

public struct ColorAlchemySpiresInteraction: Sendable {
    public let level: ColorAlchemySpiresLevel
    public let settings: SpireInputSettings
    public internal(set) var selection: SpireSelection?
    public internal(set) var armed: Int?
    public var carry: SpireCarry? { get }                 // SpireCarry { source; hover: SpireDrop? }
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    public init(level: ColorAlchemySpiresLevel, snapshot: SpireSceneSnapshot, settings: SpireInputSettings = .standard,
                aspect: Double = 1)
    public func previewStacks(_ state: ColorAlchemySpiresState) -> SpireStacks?
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: SpireSceneSnapshot,
                                state: ColorAlchemySpiresState, tick: Int) -> SpireInteractionOutput
    public mutating func time(now: Double) -> SpireInteractionOutput
    public mutating func cancel() -> SpireInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: SpireKeyCommand, state: ColorAlchemySpiresState, tick: Int)
        -> SpireInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: ColorAlchemySpiresState,
                                       tick: Int) -> SpireInteractionOutput
    public func rejected(_ rejection: ActionRejected, action: ColorAlchemySpiresAction,
                         state: ColorAlchemySpiresState) -> SpireInteractionOutput
}

public enum ColorAlchemySpiresInputMap {
    public static let bindings: [SceneKeyBinding<SpireKeyCommand>]   // 22 rows, 14 kinds
    public static func command(input: String, modifiers: SceneKeyModifiers) -> SpireKeyCommand?
    public static func controls(level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState, armed: Int?)
        -> [ObjectControl]
    public static func cellLabel(_ cell: Int, level: ColorAlchemySpiresLevel) -> String
    public static func cellValue(_ cell: Int, level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState) -> String
    public static func beamLabel(_ beam: Int, level: ColorAlchemySpiresLevel) -> String
    public static func beamState(_ beam: Int, level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String
    public static func kindLabel(_ kind: Int, level: ColorAlchemySpiresLevel) -> String
    public static func refusalText(_ reason: SpireRejectReason, cell: Int?, kind: Int?,
                                   level: ColorAlchemySpiresLevel) -> String?
    public static func levelEndedText(_ status: SpireStatus) -> String
}

extension SpireShading {
    public static func color(_ partClass: SpirePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, /* … as
        R03-G05-05 … */ highlight: Double = 0) -> SIMD3<Double>
}
```

Implementation adjustments (2026-12-05): `carry` is the Equatable struct `SpireCarry` (an output carrying a tuple
could not be Equatable); `init` takes the view's `aspect` for the aspect-framed reset (analysis A1);
`SpireInteractionOutput` holds `actions`, `selection`, `armed`, `carry`, `cameraChanged` and `feedback`
(`SpireFeedback.cue(_:cell:kind:)` and `.announce(_:)`); `SpireKeyCommand.arm` takes the digit 1 … 6. Further public
helpers: `ColorAlchemySpiresPicking.elementPickables(_:level:)` (the accessibility frames, tray kinds at 300 + k),
`ColorAlchemySpiresInputMap.cellReading`, `beamReading`, `kindValue`, `command(action:)` and the action and refusal
text constants. A kind armed with none left stays armed, so Return reaches the rules and is refused `trayEmpty`; a
place or lift on an ended level announces `levelEndedText(status)` and sends nothing. A plinth's value ends with "; to
place: kind k"
while a kind is armed (research D11).

## ColorAlchemySpiresExperience (iOS)

```swift
@MainActor public final class ColorAlchemySpiresInputView: UIView {
    public var onOutput: ((SpireInteractionOutput) -> Void)?
    public let settings: SpireInputSettings
    public private(set) var interaction: ColorAlchemySpiresInteraction?
    public init(settings: SpireInputSettings = .standard)
    public func update(level: ColorAlchemySpiresLevel, snapshot: SpireSceneSnapshot, state: ColorAlchemySpiresState,
                       tick: Int? = nil)
    public func time(now: Double)
    public func cancelGesture()
}

extension ColorAlchemySpiresLitDrawing {
    public func setHighlight(_ selection: SpireSelection?, armed: Int?, gain: Double)
}
```

Uniforms: `u_highlight` (float) and `u_highlightCode` (int as float) exist only in the highlight variants of the
spire, rock and beam programs (classes 4, 5, 6: the same source with `#define CAS_HIGHLIGHT`). The lit drawing moves
only the highlighted parts into a variant class; every other part keeps its R03-G05-05 program, whose preprocessed
source is unchanged, so the five R03-G05-05 lit stills stay byte-identical with nothing highlighted. (Implementation
finding, 2026-12-05: with the branch in the shared program, cas-001's still changed although the arithmetic was the
same; the variant split restored all five hashes.)
