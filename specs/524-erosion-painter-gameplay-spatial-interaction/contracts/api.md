# API contract: R02-G23-04 (additions)

```swift
public enum ErosionPainterTool: String, Sendable, CaseIterable { case raise, lower, spillway, rain }
public enum ErosionPainterPickTarget: Sendable, Hashable { case empty, gauge, cloud(ErosionPainterCell, fixed: Bool),
    cell(ErosionPainterCell) }
public enum ErosionPainterPicker {
    public static let allowance: Double                  // 12 points
    public static func pick(_ point: Vec2, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                            orbit: ErosionPainterViewOrbit) -> ErosionPainterPickTarget
    public static func cell(_ point: Vec2, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                            orbit: ErosionPainterViewOrbit) -> ErosionPainterCell?   // clouds skipped
    public static func cast(_ point: Vec2, viewSize: Vec2, orbit: ErosionPainterViewOrbit)
        -> Vec2?                                // the finger on the plane z = 0 (the gauge)
    public static func epoch(atPlaneX x: Double, epochsRun: Int) -> Int }
public struct ErosionPainterViewOrbit: Sendable, Equatable { public let yaw, pitch: Double
    public static let authored: ErosionPainterViewOrbit; public static let yawRange, pitchRange: ClosedRange<Double>
    public func clamped() -> ErosionPainterViewOrbit; public func camera(aspect: Double) -> ErosionPainterCamera }
public enum ErosionPainterGestureAction: Sendable, Equatable { case send(String, [Double]), showEpoch(Int),
    inspect(ErosionPainterCell?), preview([ErosionPainterAction]), clearPreview,
    orbit(ErosionPainterViewOrbit), resetView, explain(String) }
public struct ErosionPainterGestureController: Sendable {
    public static let tapDistance, dragDistance, tapDuration, doubleTapWindow, doubleTapDistance: Double
    public static let yawPerViewWidth, pitchPerViewHeight: Double
    public static let finishedReason, notRunningReason, fixedCloudReason: String
    public init()
    public mutating func handle(_ event: PointerEvent, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                                tool: ErosionPainterTool, orbit: ErosionPainterViewOrbit) -> [ErosionPainterGestureAction] }
extension ErosionPainterExperienceCore {
    public func previewReport(_ actions: [ErosionPainterAction]) -> Result<ErosionPainterReport, ErosionPainterError> }
```
