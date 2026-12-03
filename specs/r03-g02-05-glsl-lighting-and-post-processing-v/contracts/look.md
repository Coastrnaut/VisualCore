# Contract: Ripple Clockwork look, ripple sheet and the shared lighting (R03-G02-05)

## Shared VisualCore API (new public declarations)

```swift
// VisualCoreDiagnostics
public enum FrameTimeGovernorError: Error, Sendable, Equatable { case levelCount(Int), level(Int), budget(Double) }
public struct FrameTimeGovernor: Sendable, Equatable {
    public static let downAfter: Int, upAfter: Int, cooldown: Int, fastFraction: Double
    public let levelCount: Int; public let budget: Double
    public private(set) var level: Int, slowRun: Int, fastRun: Int, sinceChange: Int
    public init(level: Int, levelCount: Int = 4, budget: Double = 1.0 / 60.0) throws(FrameTimeGovernorError)
    @discardableResult public mutating func step(delta: Double) -> Int
}
// VisualCoreShaderSource
public enum LitShadingError: Error, Sendable, Equatable { case keyLight, keyIntensity(Double), ambient,
                                                          specularPower(Double), specularIntensity(Double) }
public struct LitLight: Sendable, Equatable { /* fields of data-model.md */ public init(...) throws(LitShadingError) }
public enum LitShading {
    public static let zeroLengthSquared: Double            // 1e-20
    public static func base(normal: SIMD3<Double>, toViewer: SIMD3<Double>, light: LitLight) -> SIMD3<Double>
    public static func specular(normal: SIMD3<Double>, toViewer: SIMD3<Double>, light: LitLight) -> Double
    public static func luminance(_ c: SIMD3<Double>) -> Double
    public static func capLuminance(_ c: SIMD3<Double>, cap: Double) -> SIMD3<Double>
    public static func encode(_ c: SIMD3<Double>) -> SIMD3<Double>   // clamp 0…1, sRGB transfer
}
```

GLSL (`vc/lighting.glsl`, guard `VC_LIGHTING_GLSL`): `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, each the term
of the twin with the same guards. Parity: GPU equals the twin within 2/255 per channel on a 64 × 64 grid.

## Ripple Clockwork (scene target)

- `ClockLookTable.standard` — the four tiers; `digest` pinned in tests (host, iOS 27.2, iOS 26.5 equal).
- `ClockLookTable.tier(_:) throws(ClockLookError) -> ClockLook`; `glowGraph(tier:reduceFlashing:)`.
- `ClockShading.shade(_:role:normal:toViewer:look:sheet:) -> SIMD3<Double>` (sRGB 0 … 1).
- `ClockRippleSheet.build(level:settings:tick:look:snapshot:) throws(ClockLookError) -> ClockRippleSheet` with `mesh`,
  `height(x:y:)`, `planeZ`.
- Reason code of every refusal: `r3-g02.look`.

## Ripple Clockwork (iOS)

- `RippleClockworkLitDrawing(snapshot:sheet:look:reduceFlashing:)`: a `RenderScene`; `update(snapshot:sheet:)`;
  `fallbackReason`; `releaseGPU()`; built-in failure seams `failSetupForTesting`, `failAfterBuildsForTesting`.
- `RippleClockworkLitDrawing.effectScene(...)` wraps it with the tier's glow graph.

## Guarantees

- Deterministic: no time, randomness or noise; the tick is the only animation input.
- Drawing never changes the play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
