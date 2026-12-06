# Contract: R03-G07-05 — Bessel Fountain look (proposal; names fixed at implement)

## Shared VisualCore API (new public declarations)

- `MeshHeightRamp` (VisualCoreScenes), a caseless enum:
  - `static func ramped(_ mesh: Mesh, axis: Vec3, plane: Double, scale: Double) -> Mesh` — a copy whose uv.x is
    `ramp(p · axis, plane:, scale:)` per vertex; uv.y, positions, normals and indices unchanged. O(vertices).
  - `static func ramp(_ value: Double, plane: Double, scale: Double) -> Double` — (s + 1) ÷ 2 with s = scale > 0 ?
    min(max((value − plane) ÷ scale, −1), 1) : 0; a non-finite s gives 0.5. Range 0 … 1. O(1).
  - Deterministic, pure, `///` documented; tests in `VisualCoreScenesTests/MeshHeightRampTests.swift` (round trip at
    the plane, ±scale and beyond, scale 0 and negative, non-finite inputs, uv.y and geometry kept, bit equality with
    the inline expression of Ripple Clockwork for the z axis).
- Adopter: Ripple Clockwork's `ClockRippleSheet` forwards its uv.x loop (axis (0, 0, 1), plane `planeZ`, scale
  `amplitude`), every pinned value unchanged.

## Bessel Fountain (scene target)

- `FountainLookTable.standard`; `look(tier:) throws(FountainLookError) -> FountainLook`;
  `glowGraph(tier:reduceFlashing:) -> EffectGraphDescription?`; `governor(level:budget:) throws -> FrameTimeGovernor`;
  `lines()`, `encoded()`; `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `FountainLook(tier:light:waterTint:waterRimPower:waterRimIntensity:glowBase:glowSpan:risingGain:crownCore:lidTint:
  lidSheen:beadCore:pumpCore:rippleLength:rippleAmplitude:rhythmAmplitude:beatPeriod:backdrop:glow:)
  throws(FountainLookError)`.
- `FountainPartCodes.coded(_ part: FountainScenePart, level:, setting:, detail: FountainSceneDetail)
  throws(FountainLookError) -> Mesh?` (nil for the rim; the sheet gets its ramped copy);
  `FountainPartCodes.codedParts(_ snapshot:, level:) -> (parts: [FountainScenePart], reason: String?)` (a part that
  cannot be coded keeps uv.x 0 and names itself in `reason`); `FountainPartCodes.reach(level:) -> Double`
  (1,024 · P · 2⁻¹²); the run builders `crownRuns`, `slabRuns`, `emitterRuns`, `pumpRuns`; `crownScale` 32,
  `pieceScale` 16.
- `FountainStateUniforms(level:setting:)` with `crowns` (17 floats), `lids` (8 floats), `rises`, `pumpUsed`, per slot
  `modes` and `sign`.
- `FountainShading.linear(...)` and `.color(...)` (sRGB 0 … 1) for the part classes;
  `FountainShading.backdrop(q:look:)`;
  `FountainShading.ripple(radius:look:beat:)`; the class constants.
- Reason code of every refusal: `r3-g07.look`.

## Bessel Fountain (iOS)

- `BesselFountainShaders`: `vertex` (the shared `LitProgramUniforms.vertex`), `fragment(program:)` (0 rim, 1 emitter,
  2 pump, 3 crowns, 4 lids, 5 sheet), the backdrop sources of `RadialBackdropFrame`, names, uniform names,
  `setLookUniforms`.
- `BesselFountainLitDrawing(level:setting:look:reduceFlashing:)`: a `LitPartRenderScene` on `LitPartDrawing` and
  `LitDrawingLifecycle`; `update(setting:)`, `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `fallbackReason`,
  `codeReason`, `gpuParts`, `releaseGPU()`; seams `failSetupForTesting`, `failAfterBuildsForTesting`;
  `effectScene(...)` wraps it with `EffectScene.glowWrapped` and the tier's glow graph.
- Uniforms: `u_mvp`, `u_eye`, the six light uniforms, `u_rim`, `u_water`, `u_glow`, `u_wave` (length, amplitude,
  rhythm, period), `u_reach`, `u_crowns[17]`, `u_lids[8]`, `u_lidLook`, `u_emitter`, `u_pump`, `u_core` (crownCore,
  beadCore, pumpCore), `u_beat`; backdrop: the `RadialBackdropFrame` uniforms.

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours and states portray `BesselFountainBasin` only; drawing never changes the play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
