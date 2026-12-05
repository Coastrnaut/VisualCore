# Contract: Color Alchemy Spires look and the shared lifts (R03-G05-05)

## Shared VisualCore API (new public declarations)

```swift
// VisualCoreParameters
public enum RadialGradientError: Error, Sendable, Equatable {
    case range(field: String, value: Double)
}
public struct RadialGradient: Sendable, Equatable {
    public let inner: SIMD3<Double>
    public let outer: SIMD3<Double>
    public let radius: Double
    public let falloff: Double
    public init(inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                falloff: Double) throws(RadialGradientError)
    public func color(at q: Double) -> SIMD3<Double>       // mix(inner, outer, clamp(q / radius, 0, 1)^falloff)
    public var uniforms: (inner: SIMD3<Float>, outer: SIMD3<Float>, shape: SIMD2<Float>) { get }
}
// VisualCoreTestSupport (test-only)
public enum FlashCounter {
    public static let decodeTable: [Double]      // sRGB byte → linear, 256 entries (I2)
    public static func flashes<S: Collection>(_ series: S, swing: Double = 0.1, darker: Double = 0.8) -> Int
        where S.Element == Double
    public static func mostInWindow(_ series: [Double], window: Int = 60, swing: Double = 0.1,
                                    darker: Double = 0.8) -> Int
    public static func regionMeans(rgba: [UInt8], width: Int, height: Int, region: Int) -> [Double]
    public static func linearLuminance(rgba: [UInt8], offset: Int) -> Double
}
```

GLSL (`GLSL/vc/radial.glsl` in VisualCoreRendering, guard `VC_RADIAL_GLSL`, no includes):
`highp vec3 vc_radialGradient(highp float q, highp vec3 inner, highp vec3 outer, highp float radius,
highp float falloff)`. Parity: GPU equals `RadialGradient.color(at:)` within 2/255 per channel on a 64 × 64 grid of
(q, falloff) on both runtimes; `ShaderBundleTests` lists the file.

Adoption: the lit still tests of Prism Symphony, Ripple Clockwork, Harmonic Helix and Harmonic Archipelago forward
`flashCount`, `worstWindow` (where present), `appendRegionMeans` and `luminance` to `FlashCounter`; their flash tests
pass on iOS 27.2 with the same counts.

## Color Alchemy Spires (scene target)

- `SpireLookTable.standard`; `look(tier:) throws(SpireLookError) -> SpireLook`;
  `glowGraph(tier:reduceFlashing:) -> EffectGraphDescription?`; `governor(level:budget:) throws -> FrameTimeGovernor`;
  `lines()`, `encoded()`; `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `SpireLook(tier:light:glassRimPower:glassRimIntensity:glassTint:filmThickness:filmIndex:filmStrength:beamCore:
  pulseLength:pulseAmplitude:rhythmAmplitude:beatPeriod:backdrop:glow:) throws(SpireLookError)`.
- `SpireDiscCodes.coded(_:level:stacks:) throws(SpireLookError) -> Mesh`; `SpireDiscCodes.code(uvx:) -> Int`.
- `SpireBeamShading.coded(_:cells:sides:) throws(SpireLookError) -> Mesh`;
  `SpireBeamShading.segment(arc:cells:) -> Int`; `SpireBeamUniforms(level:stacks:)` with `beams`, `allHeld`.
- `SpireShading.linear(...)` and `.color(...)` (sRGB 0 … 1) for the seven classes; `SpireShading.backdrop(q:look:)`.
- Reason code of every refusal: `r3-g05.look`.

## Color Alchemy Spires (iOS)

- `ColorAlchemySpiresShaders`: `vertex`, `fragment(program:)`, `backdropVertex`, `backdropFragment`, names, uniform
  names, `setLookUniforms`.
- `ColorAlchemySpiresLitDrawing(level:stacks:look:reduceFlashing:)`: a `RenderScene`; `update(stacks:)`,
  `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `fallbackReason`, `codeReason`, `gpuParts`, `releaseGPU()`;
  seams `failSetupForTesting`, `failAfterBuildsForTesting`; `effectScene(...)` wraps it in `EffectScene` with the
  tier's glow graph (`bypassEffects` when none).

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours, hues and states portray `ColorAlchemySpiresField` only; drawing never changes the play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
