# Contract: Prism Symphony look and the shared lifts (R03-G03-05)

## Shared VisualCore API (new public declarations)

```swift
// VisualCoreEffectsGraph
public enum GlowSettingError: Error, Sendable, Equatable { case range(field: String, value: Double) }
public struct GlowSetting: Sendable, Equatable {
    public static let intensityCap: Double                       // 1.5
    public static let passID: String, output: String             // "glow", "out"
    public static let flashLimitPassID: String, flashLimitOutput: String   // "flashLimit", "limited"
    public let threshold: Double, knee: Double, intensity: Double, radius: Int, quality: Int
    public var softStart: Double { get }                         // threshold · (1 − knee)
    public init(threshold: Double, knee: Double, intensity: Double, radius: Int, quality: Int,
                softStartAbove: Double) throws(GlowSettingError)
    public func graph(reduceFlashing: Bool) -> EffectGraphDescription
}
// VisualCoreParameters
public enum HueWheelError: Error, Sendable, Equatable { case steps(Int), range(field: String, value: Double) }
public struct HueWheel: Sendable, Equatable {
    public static let z12: HueWheel                               // steps 12, L 0.72, C 0.13, start 29°
    public let steps: Int, lightness: Double, chroma: Double, startDegrees: Double
    public init(steps: Int = 12, lightness: Double = 0.72, chroma: Double = 0.13,
                startDegrees: Double = 29) throws(HueWheelError)
    public func angle(step: Double) -> Double
    public func linear(step: Double) -> SIMD3<Double>
    public var uniforms: SIMD4<Float> { get }                   // (steps, L, C, start radians)
}
// VisualCoreRendering (iOS and macOS GL path)
public struct LitProgramSource: Sendable, Equatable { public let vertex, fragment, vertexName, fragmentName: String }
public struct LitPart<Key: Hashable & Sendable>: Sendable { public let key: Key; public let mesh: Mesh;
                                                            public let programClass: Int }
@MainActor public final class LitPartDrawing<Key: Hashable & Sendable> {
    public static var retiredLimit: Int { get }                   // 16
    public var clearColor: Vec4
    public private(set) var partBuilds: Int, programBuilds: Int, needsSync: Bool
    public var gpuParts: Int { get }; public var retiredCount: Int { get }
    public var failAfterBuildsForTesting: Int?
    public init(label: String, programs: @escaping (Int) -> LitProgramSource)
    public func update(_ parts: [LitPart<Key>])
    public func sync(_ registry: ResourceRegistry) throws
    public func renderer(for key: Key) -> ShaderMeshRenderer?
    public func programClass(for key: Key) -> Int?
    public func markNeedsSync()
    public func draw(context: RenderContext, order: [Int],
                     uniforms: (Key, Int, ShaderProgram) -> Void) throws
    public func release()
}
```

GLSL (`vc/hue.glsl`, guard `VC_HUE_GLSL`, includes `vc/spectral.glsl`):
`highp vec3 vc_hueWheel(highp float step, highp float steps, highp float l, highp float c, highp float startRad)`.
Parity: GPU equals `HueWheel.linear` within 2/255 per channel on 12 × 64 fractional steps on both runtimes.

## Prism Symphony (scene target)

- `PrismLookTable.standard`; `tier(_:) throws(PrismLookError) -> PrismLook`; `glowGraph(tier:reduceFlashing:)`;
  `governor(level:budget:)`; `encoded()`; `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `PrismHueColoring.voices(level:settings:snapshot:crossOver:) throws(PrismLookError) -> [Int: Mesh]`.
- `PrismRingStates(level:settings:wheel:)` with `sounded`, `chord`.
- `PrismShading.shade(...)` (sRGB 0 … 1) for the four classes.
- Reason code of every refusal: `r3-g03.look`.

## Prism Symphony (iOS)

- `PrismSymphonyShaders`: `vertex`, `expandedFragment(partClass:)`, names, uniform names, `setLookUniforms`.
- `PrismSymphonyLitDrawing(snapshot:level:settings:look:reduceFlashing:)`: a `RenderScene`;
  `update(snapshot:level:settings:)`, `setLook(_:)`, `setBeat(_:)`, `fallbackReason`, `coloringReason`,
  `releaseGPU()`; seams `failSetupForTesting`, `failAfterBuildsForTesting`.
- `PrismSymphonyPresentation.scene(...)` / `PrismSymphonyLitDrawing.effectScene(...)` wrap it in `EffectScene` with the
  tier's glow graph (`bypassEffects` when none; the scene's own limiter off).

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input.
- Colours portray `PrismSymphonyField` only; drawing never changes the play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
