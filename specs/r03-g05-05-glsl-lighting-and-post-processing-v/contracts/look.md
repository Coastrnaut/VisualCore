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

## Shared VisualCore API lifted in convergence (T-R03G0505-032 … 037, 041, 045, 046)

VisualCoreRendering:
- `LitProgramUniforms`: `vertex`, `lightDeclarations` (six lines, trailing newline), the names `keyUniform` "u_key",
  `keyIntensityUniform` "u_keyI", `skyUniform` "u_sky", `groundUniform` "u_ground", `specularPowerUniform` "u_specPow",
  `specularIntensityUniform` "u_specI", `mvpUniform` "u_mvp", `eyeUniform` "u_eye";
  `@MainActor setLight(_:_:)`, `@MainActor setCamera(_:mvp:eye:)`, `frame(_:width:height:) -> LitCameraFrame`
  (`viewProjection`, `mvp`, `eye`). Byte-identical to the copies, so every shader pin is unchanged.
- `LitDrawingLifecycle<Key, Fallback>(parts:)`: `setup(_:unlit:onMemoryWarning:)`,
  `render(_:frame:content:unlit:drawLit:)`, `teardown(_:)`, `startFallback(_:context:unlit:)`, `fallback`,
  `fallbackReason`, `failSetupForTesting`, `isObservingMemoryWarnings`; reasons `setupFailureReason`
  "setup: forced failure (test seam)" and `litFailurePrefix` "lit: ".
- VisualCoreEffects: `EffectScene.glowGraph(_:reduceFlashing:)`, `glowWrapped(content:glow:reduceFlashing:)`,
  `applyGlow(_:reduceFlashing:)` (the graph is assigned only when it changes; the scene's own limiter stays off), and
  `releaseTargets()` / `holdsTargets`: every memory warning between setup and teardown releases the renderer and the
  scene target; the next frame rebuilds them with the same picture.
- Tests: `ParityFrame` and `ParityRun.draw(_:side:scene:inspect:) throws -> Int` (leaked count);
  `StillProbe.line(id:sha256:)`, `record(_:id:folder:)`, `isLit`, `litPixels`; `RenderHost.destroyCountingLeaks()`;
  `LitPartDrawing.expectedBuilds(...) -> LitRebuildExpectation`.

VisualCore:
- `LitLight.encodingFields` (12 fields), `GlowSetting.encodingFields(_:)` (or `GlowSetting.noneField` "none"),
  `GlowSettingError.prefixed(_:) -> (field: String, value: Double)` with prefix "glow.".
- VisualCoreTestSupport: `LightPlane` (`up`, `normalized(_:zeroBelow:)`, `cross`, `perpendicular(to:zeroBelow:)`,
  `inPlane(_:_:angle:)`, `gridAngle(_:span:count:)`, `inUnitRange`, `isFinite`); `ParityGrid.byte(_:)`,
  `expectedTable(grid:_:)`, `glslCellPreamble(grid:)`.
- VisualCoreTestSupport: `HueReading.greySpan` (1e-9), `HueReading.hue(_:) -> Double?` (0 ..< 360) and
  `HueReading.distance(_:_:)` (0 … 180), bit-equal to the copies they replace (T-R03G0505-045).
- VisualCoreScenes: `ProjectedCoverage.depth(_:)`, `union(_:size:)`, `exclusive(depth:erode:)`, `background(margin:)`,
  `glowBand(source:parts:bandRadius:farRadius:farAllowed:glowing:plain:) -> GlowBandStatistic`.

Adoption: Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and Ripple Clockwork use all that apply; Harmonic
Helix adopts the test pieces and `EffectGraphDescription.passThrough` (its `HelixGlow`, separate camera matrices and
light names keep its own wiring). Every look digest (other than the Color Alchemy Spires re-pin of research I7), shader
pin, still hash and `PROBE` line stays unchanged.

Color Alchemy Spires constant: `SpireShading.sheenEdgePower` = 8, the exponent of the sheen weight (1 − cosθ)^8 (GLSL
and twin; in the constants line after `glassCap`; research I7).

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
