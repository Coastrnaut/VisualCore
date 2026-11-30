# API contract: R02-G25-04 (additions)

Every new public name carries `///` documentation. Modelled on feature 534's contract. All in `StarlightSurveyorsCore`
(`Core/Presentation/`) unless marked Experience; no VisualCore API change. Kernel names used, unchanged:
`StarlightSurveyorsPlay.apply(_:expecting:)`, internal `changed(_:pose:locks:by:)` and `spends(_:)`,
`StarlightSurveyorsAction`, `StarlightSurveyorsAxis`, `StarlightSurveyorsStep`, `StarlightSurveyorsError.reasonCode`,
the level's description functions and internal `StarlightSurveyorsPose.degrees(_:)`, `zoomWords(_:)`.

```swift
public enum StarlightSurveyorsStarMark: Sendable, Hashable { case tray, edge, designated, bright, plain, anchor }
public enum StarlightSurveyorsPickTarget: Sendable, Hashable { case empty, star(Int, StarlightSurveyorsStarMark),
    lens(Int), ring(StarlightSurveyorsAxis), pip(Int), dial(Int) }
public enum StarlightSurveyorsPicker {
    public static let allowance: Double                  // 12 points
    public static let ringSamples: Int                   // 360 (every 1°)
    public static let toothReach: Double                 // 0.045 on the outer ring's outer side
    public static func pick(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                            orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsPickTarget
    public static func centre(viewSize: Vec2, orbit: StarlightSurveyorsViewOrbit) -> Vec2?   // P = O projected
    public static func gaugePoint(_ point: Vec2, viewSize: Vec2,
                                  orbit: StarlightSurveyorsViewOrbit) -> SIMD2<Double>?   // (x, z) on y = −0.002
    public static func dialSegment(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                                   orbit: StarlightSurveyorsViewOrbit) -> Int?
}
public struct StarlightSurveyorsSweep: Sendable, Equatable {
    public static let detent: Double                     // 15° in radians
    public static let deadZone: Double                   // 24 points
    public let centre: Vec2
    public let swept: Double                             // unwrapped, radians, counter-clockwise positive
    public init(centre: Vec2, start: Vec2)
    public static func bearing(_ point: Vec2, centre: Vec2) -> Double?   // nil inside the dead zone or non-finite
    public func advanced(to point: Vec2) -> StarlightSurveyorsSweep
    public var steps: Int                                // trunc(swept / detent) toward zero
}
public enum StarlightSurveyorsPinch {
    public enum Decision: Sendable, Equatable { case undecided, pinch, orbit }
    public static let factor: Double                     // 1.25
    public static let band: ClosedRange<Double>          // 0.8 … 1.25
    public static let smallestStart: Double              // 10 points
    public static func decide(startDistance: Double, distance: Double, meanTravel: Double) -> Decision
    public static func steps(ratio: Double) -> Int       // trunc(ln(ratio) / ln 1.25); 0 for unusable ratios
}
public struct StarlightSurveyorsViewOrbit: Sendable, Equatable { public let yaw, pitch: Double
    public init(yaw: Double, pitch: Double)
    public static let authored: StarlightSurveyorsViewOrbit; public static let yawLimit: Double
    public static let yawRange, pitchRange: ClosedRange<Double>
    public static let corners: [StarlightSurveyorsViewOrbit]
    public func clamped() -> StarlightSurveyorsViewOrbit; public var isWithinBounds: Bool; public var isAuthored: Bool
    public func camera(aspect: Double) -> StarlightSurveyorsViewCamera }
public enum StarlightSurveyorsInspection: Sendable, Hashable { case star(Int), lens(Int),
    gimbal(StarlightSurveyorsAxis), checkpoint(Int)
    public func words(in snapshot: StarlightSurveyorsSceneSnapshot) -> String }
public struct StarlightSurveyorsPreview: Sendable, Equatable {
    public let actions: [StarlightSurveyorsAction]       // single steps requested, in order
    public let accepted: Int                             // how many the kernel accepted before refusing
    public let pose: StarlightSurveyorsPose; public let locks: [StarlightSurveyorsPose]
    public let report: StarlightSurveyorsReport; public let actionsLeft: Int
    public let refusal: StarlightSurveyorsError?         // the first refusal, or nil
    public var acceptedActions: [StarlightSurveyorsAction]
    public static func of(_ actions: [StarlightSurveyorsAction],
                          play: StarlightSurveyorsPlay) -> StarlightSurveyorsPreview
}
public enum StarlightSurveyorsGestureAction: Sendable, Equatable { case send(String, [Double]),
    preview([StarlightSurveyorsAction]), clearPreview, grab(StarlightSurveyorsAxis?),
    inspect(StarlightSurveyorsInspection?), orbit(StarlightSurveyorsViewOrbit), resetView, explain(String) }
public struct StarlightSurveyorsGestureController: Sendable {
    public enum State: Sendable, Equatable { case idle, ringPress, turning, dialPress, pipPress, inspectPress,
        emptyPress, twoFingers, pinching, orbiting, cancelled }
    public static let tapDistance, dragDistance, tapDuration, doubleTapWindow, doubleTapDistance: Double  // 534's
    public static let yawPerViewWidth, pitchPerViewHeight: Double                                     // 90°, 60°
    public static let failedReason, finishedReason, notRunningReason, emptyDragReason: String
    public private(set) var state: State
    public var grabbed: StarlightSurveyorsAxis? { get }; public var sweptAngle: Double { get }
    public var steps: Int { get }
    public init()
    public mutating func handle(_ event: PointerEvent, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                                orbit: StarlightSurveyorsViewOrbit) -> [StarlightSurveyorsGestureAction]
    public mutating func cancel()
    public static func stageReason(_ stage: StarlightSurveyorsStage) -> String
    public static func refusalReason(_ error: StarlightSurveyorsError,
                                     action: StarlightSurveyorsAction) -> String   // words + reason code
    public static func zoomAlreadyReason(_ quarters: Int) -> String               // "The zoom is already at 2.5×"
    public static func acceptedSteps(_ actions: [StarlightSurveyorsAction], snapshot: StarlightSurveyorsSceneSnapshot)
        -> (accepted: Int, refusal: StarlightSurveyorsError?)                      // kernel change rule + budget
    public static func turnActions(_ axis: StarlightSurveyorsAxis, steps: Int) -> [StarlightSurveyorsAction]
    public static func zoomActions(steps: Int) -> [StarlightSurveyorsAction]
    public static func send(_ action: StarlightSurveyorsAction) -> StarlightSurveyorsGestureAction?
    public static func lockTarget(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Int?    // pip index L or nil
    public static func unlockTarget(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Int?  // pip index L − 1 or nil
}
public struct StarlightSurveyorsSceneSnapshot {   // additions (stored members)
    public private(set) var preview: StarlightSurveyorsPreview?           // stored; nil from every initialiser
    public private(set) var grabbed: StarlightSurveyorsAxis?              // stored; nil
    public private(set) var inspected: StarlightSurveyorsInspection?      // stored; nil
    public private(set) var orbit: StarlightSurveyorsViewOrbit            // stored; .authored
    public func previewing(_ preview: StarlightSurveyorsPreview?) -> StarlightSurveyorsSceneSnapshot
    public func clearingPreview() -> StarlightSurveyorsSceneSnapshot
    public func grabbing(_ axis: StarlightSurveyorsAxis?) -> StarlightSurveyorsSceneSnapshot
    public func inspecting(_ target: StarlightSurveyorsInspection?) -> StarlightSurveyorsSceneSnapshot
    public func orbiting(_ orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsSceneSnapshot }
extension StarlightSurveyorsSceneGeometry {
    public static func camera(aspect: Double, orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsViewCamera
    public static func drawnEye(_ snapshot: StarlightSurveyorsSceneSnapshot) -> SIMD3<Double>
    public static func backdropFrame(_ snapshot: StarlightSurveyorsSceneSnapshot)
        -> (centre: SIMD3<Double>, half: SIMD2<Double>)
    public static func isHiddenByPlate(_ p: SIMD3<Double>, half: Double, eye: SIMD3<Double>) -> Bool
    public static func previewStarPoints(_ snapshot: StarlightSurveyorsSceneSnapshot) -> [SIMD3<Double>]
    public static let previewRing: Double                // hollow previewed star radius, 0.045
    public static let outlineGap: Double                 // grabbed / inspected ring outline offset, 0.01
}
public struct StarlightSurveyorsExperienceCore {   // additions (stored members)
    public private(set) var previewed: StarlightSurveyorsPreview?     // presentation; not in digest, payload, ==
    public private(set) var grabbed: StarlightSurveyorsAxis?
    public private(set) var inspected: StarlightSurveyorsInspection?
    public private(set) var orbit: StarlightSurveyorsViewOrbit
    public func preview(_ actions: [StarlightSurveyorsAction]) -> StarlightSurveyorsPreview  // copy, kernel apply
    public mutating func setPreview(_ actions: [StarlightSurveyorsAction]); public mutating func clearPreview()
    public mutating func grab(_ axis: StarlightSurveyorsAxis?)
    public mutating func inspect(_ target: StarlightSurveyorsInspection?)
    public mutating func setOrbit(_ orbit: StarlightSurveyorsViewOrbit); public mutating func resetView() }
```

Experience (internal, iOS): `StarlightSurveyorsPresenter.pointer(_:viewSize:port:)`, `gestures`, `orbit`,
`refusalLog`, `refusalLogLimit` (64), `resetPresentation()`, `inspect(_:)`; `StarlightSurveyorsRefusalEntry` (code,
levelNumber); mirror additions `inspectedLabel`, `previewLabel`; panel buttons with identifiers `inspect-next-star`,
`inspect-next-lens`, `inspect-gimbal-x`, `inspect-gimbal-y`, `inspect-gimbal-z`, `inspect-checkpoint`, `inspect-none`,
`reset-view`. API baseline: none (experience package; no `Packages/VisualCore` change).

## Names added beyond the contract (convergence, T-R02G2504-014)

- `StarlightSurveyorsInspection.exists(in:)` (`Core/Presentation/StarlightSurveyorsSceneSnapshot.swift`): whether the
  inspected target exists in a level; `inspecting` and the adapter's `inspect` use it to clear a target the level lacks.
- `StarlightSurveyorsPreview.init(actions:accepted:pose:…)` (same file): the memberwise initialiser, as feature 534's
  preview has; the tests build expected previews with it.
- Experience (internal, iOS): `StarlightSurveyorsControls.identifierNames` (the panel's identifier names, as Crystal
  Quarry's), `StarlightSurveyorsRefusalEntry.words`, the mirror's `preview`, `grabbed`, `inspected` and `orbited`, and
  the presenter's diagnostics `gestureState`, `grabbedRing`, `sweptAngle`, `gestureSteps`, `previewChange`,
  `cancelPointers()` and `resetView()`: the gesture wiring tests and the panel read them.
