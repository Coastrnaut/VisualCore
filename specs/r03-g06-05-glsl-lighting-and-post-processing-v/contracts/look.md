# Contract: Gradient Locksmith look and the shared vertex code (R03-G06-05)

## Shared VisualCore API (new public declarations)

```swift
// VisualCoreScenes
public enum VertexCodeError: Error, Sendable, Equatable {
    case runs(reason: String)                       // "scale", "count", "code", "total", "uvs", "tube"
}
public struct VertexCodeRun: Sendable, Equatable {
    public let count: Int
    public let code: Int
    public init(count: Int, code: Int)
}
public enum VertexCode {
    public static let maxScale: Int                 // 256
    public static func coded(_ mesh: Mesh, runs: [VertexCodeRun], scale: Int) throws(VertexCodeError) -> Mesh
    public static func value(code: Int, scale: Int) -> Double        // code ÷ scale
    public static func code(uvx: Double, scale: Int) -> Int           // round(uvx · scale) clamped; non-finite → 0
    public static func cappedTube(_ mesh: Mesh, start: Int, points: Int,
                                  sides: Int) throws(VertexCodeError) -> Mesh
}
```

GLSL (`GLSL/vc/code.glsl` in VisualCoreRendering, guard `VC_CODE_GLSL`, no includes):
`int vc_vertexCode(highp float uvx, int scale)` = `clamp(int(floor(uvx * float(scale) + 0.5)), 0, scale - 1)`.
Parity: GPU equals `VertexCode.code(uvx:scale:)` at every code of scales 8, 16 and 64 and at ±0.49 / scale around
each on both runtimes; `ShaderBundleTests` lists the file.

Adoption: Color Alchemy Spires — `SpireDiscCodes.code(uvx:)` forwards to `VertexCode.code(uvx:scale: 8)`, the coded
copies write `VertexCode.value(code:scale: 8)`, `SpireBeamShading.coded` uses `VertexCode.cappedTube` for its cap
fans; its host code tests and its lit stills' SHA-256 per runtime are unchanged. Its spire program's decode switches
to `vc_vertexCode(v_uv.x, 8)` only if the stills keep their SHA-256 (else recorded).

## Gradient Locksmith (scene target)

- `LockLookTable.standard`; `look(tier:) throws(LockLookError) -> LockLook`;
  `glowGraph(tier:reduceFlashing:) -> EffectGraphDescription?`; `governor(level:budget:) throws -> FrameTimeGovernor`;
  `lines()`, `encoded()`; `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `LockLook(tier:light:glassRimPower:glassRimIntensity:glassTint:filmThickness:filmIndex:filmStrength:pegCore:
  hubCore:beltCore:pulseLength:pulseAmplitude:rhythmAmplitude:beatPeriod:backdrop:glow:) throws(LockLookError)`.
- `LockPartCodes.coded(_ part: LockScenePart, level:, detail: LockSceneDetail) throws(LockLookError) -> Mesh?`
  (nil for the hub); `LockPartCodes.codedParts(_ snapshot:, level:) -> (parts: [LockScenePart], reason: String?)`
  (a part that cannot be coded keeps uv.x 0 and names itself in `reason`); `LockPartCodes.blockVertices(level:wheel:
  detail:)`, `pegVertices(detail:)`; `wheelScale` 16, `pinScale` 64.
- `LockPinUniforms(level:offsets:)` with `held`, `glow`, `dim`, `packed` (60 floats), `open`, `wheelHues`.
- `LockShading.linear(...)` and `.color(...)` (sRGB 0 … 1) for the nine classes; `LockShading.backdrop(q:look:)`;
  the class constants.
- Reason code of every refusal: `r3-g06.look`.

## Gradient Locksmith (iOS)

- `GradientLocksmithShaders`: `vertex` (the shared `LitProgramUniforms.vertex`), `fragment(program:)` (0 wheel,
  1 pins, 2 belt, 3 hub), `backdropVertex`, `backdropFragment`, names, uniform names, `setLookUniforms`.
- `GradientLocksmithLitDrawing(level:offsets:look:reduceFlashing:)`: a `RenderScene` on `LitPartDrawing` and
  `LitDrawingLifecycle`; `update(offsets:)`, `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `fallbackReason`,
  `codeReason`, `gpuParts`, `releaseGPU()`; seams `failSetupForTesting`, `failAfterBuildsForTesting`;
  `effectScene(...)` wraps it with `EffectScene.glowWrapped` and the tier's glow graph.
- Uniforms: `u_mvp`, `u_eye`, the six light uniforms, `u_rim`, `u_film`, `u_tint`, `u_wheel`
  (`HueWheel.z12.uniforms`), `u_hues[12]`, `u_metal`, `u_pins[60]`, `u_open`, `u_wave` (length, amplitude, rhythm,
  period), `u_core` (pegCore, hubCore, beltCore), `u_beat`; backdrop: `u_centre`, `u_halfDiagonal`, `u_inner`,
  `u_outer`, `u_radial`.

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours, hues and states portray `GradientLocksmithLock` only; drawing never changes the play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
