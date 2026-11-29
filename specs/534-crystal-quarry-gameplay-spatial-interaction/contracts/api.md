# API contract: R02-G24-04 (additions)

Every new public name carries `///` documentation. Modelled on feature 524's contract.

```swift
public enum CrystalQuarryPickTarget: Sendable, Hashable { case empty, lifted(CrystalQuarryCell),
    gem(node: Int, cell: CrystalQuarryCell), cell(CrystalQuarryCell) }
public enum CrystalQuarryPicker {
    public static let allowance: Double                  // 12 points
    public static func pick(_ point: Vec2, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                            orbit: CrystalQuarryViewOrbit) -> CrystalQuarryPickTarget
    public static func lattice(_ point: Vec2, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                               orbit: CrystalQuarryViewOrbit) -> SIMD2<Double>?   // fractional (c, r) on y = −0.2
}
public struct CrystalQuarryStroke: Sendable, Equatable {
    public static let ambiguityBand: Double              // 5° in radians
    public let start: CrystalQuarryCell
    public let direction: CrystalQuarryCleavage?         // nil when ambiguous
    public let plane: CrystalQuarryPlane?                // nil when ambiguous or no plane of that direction
    public static func classify(from: SIMD2<Double>, to: SIMD2<Double>, start: CrystalQuarryCell,
                                level: CrystalQuarryLevel) -> CrystalQuarryStroke?   // nil: segment off the slab
}
public struct CrystalQuarryViewOrbit: Sendable, Equatable { public let yaw, pitch: Double
    public static let authored: CrystalQuarryViewOrbit; public static let yawRange, pitchRange: ClosedRange<Double>
    public func clamped() -> CrystalQuarryViewOrbit; public func camera(aspect: Double) -> CrystalQuarryCamera }
public enum CrystalQuarryGestureAction: Sendable, Equatable { case send(String, [Double]),
    inspect(CrystalQuarryCell?), preview([CrystalQuarryAction]), clearPreview,
    orbit(CrystalQuarryViewOrbit), resetView, explain(String) }
public struct CrystalQuarryGestureController: Sendable {
    public static let tapDistance, dragDistance, tapDuration, doubleTapWindow, doubleTapDistance: Double
    public static let yawPerViewWidth, pitchPerViewHeight: Double
    public static let finishedReason, notRunningReason, bedrockReason, offSlabReason, ambiguousReason: String
    public init()
    public mutating func handle(_ event: PointerEvent, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                                orbit: CrystalQuarryViewOrbit) -> [CrystalQuarryGestureAction] }
public struct CrystalQuarryPreview: Sendable, Equatable {
    public let actions: [CrystalQuarryAction]
    public let outcome: Result<CrystalQuarryReport, CrystalQuarryError>
    public let step: CrystalQuarryStep?                  // the split's record (cost, energy before, crossed seams)
}
extension CrystalQuarryExperienceCore {
    public func preview(_ actions: [CrystalQuarryAction]) -> CrystalQuarryPreview }  // copy of the play, kernel apply
```
