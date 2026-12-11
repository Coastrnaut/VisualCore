# Contract: R03-G09-05 — Polar Waveglass look (the implemented names, 2026-12-11)

## Shared VisualCore API

None new (research D0). Used unchanged: see research §0.

## Polar Waveglass (scene target)

- `WaveglassLookTable.standard`; `look(tier:) throws(WaveglassLookError) -> WaveglassLook`;
  `glowGraph(tier:reduceFlashing:variety:) -> EffectGraphDescription?` (glow intensity × bloom, capped 1.5);
  `governor(level:budget:) throws -> FrameTimeGovernor`; `lines()`, `encoded()`; `digest` pinned (host, iOS 27.2,
  iOS 26.5 equal).
- `WaveglassLook(tier:light:rimColours:rimBase:rimSpan:solvedGain:beadCore:gateCore:warnTint:filmMin:filmMax:
  filmIndex:filmShare:pointerCore:shimmerLength:shimmerAmplitude:rhythmAmplitude:beatPeriod:backdrops:glow:)
  throws(WaveglassLookError)` with `backdrops: [RadialGradient]` (5, palette order), `backdrop(_ palette:)`,
  `rimColour(_ palette:)`; `scaledGlow(variety:) -> GlowSetting?` (intensity × bloom, capped 1.5) and
  `glowGraph(reduceFlashing:variety:)`; `rimGain(rho:solved:) -> Double` = (rimBase + rimSpan · ρ) · (solved ?
  solvedGain : 1); `filmThickness(rho:) -> Double` = filmMin + (filmMax − filmMin) · ρ.
- `WaveglassPalette` (moonglass, tidepool, nacre, aurora, ember; `init(name:)`); `WaveglassVariety(shimmer:bloom:
  ripple:) throws(WaveglassLookError)`, `.neutral`, `init(entry:)` from a curriculum entry (not throwing; an
  invalid entry gives `.neutral`).
- `WaveglassPartCodes.coded(_ part: PolarScenePart, snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel)
  throws(WaveglassLookError) -> Mesh?` (nil for the frame and the disk; the detail row comes from the snapshot's
  detail tier); `WaveglassPartCodes.codedParts(_ snapshot:, level:) -> (parts: [PolarScenePart], reason: String?)` (a
  part that cannot be coded keeps uv.x 0 and names itself in `reason`); run builders `rimRuns`, `gateRuns`,
  `shardRuns`, `lensRuns`; `rho(x:y:radii:reach:) -> Double` (research D4).
- `WaveglassStateUniforms(snapshot:level:palette:variety:)` with `radii` ([Float] 24), `reach` (Float), `beads`
  (12), `gates` (12), `shards` (24), `solved`, `palette`, `variety`, `crestCount`, `gateCount`, `shardCount`, `lenses`
  ([`WaveglassLensFlags`]) and `lensAdjustable(_:)`; limits `maxBeads` 12, `maxGates` 12, `maxShards` 24.
- `WaveglassPartClass` (data model); `WaveglassShading.linear(class:normal:toViewer:...)` and `.color(...)` (sRGB 0 … 1)
  for the part classes; `WaveglassShading.backdrop(q:look:palette:)` (sRGB) and `backdropLinear(q:look:palette:)`;
  `WaveglassShading.shimmer(position:look:variety:beat:)` with the wavelength `shimmerLength(look:variety:)` (whole
  waves per turn); `partClass(kind:code:states:lens:)`; the class constants of research D3.
- Reason code of every refusal: `r3-g09.look`.

## Polar Waveglass (iOS)

- `PolarWaveglassShaders`: `vertex` (the shared `LitProgramUniforms.vertex`), `fragment(program:)` (0 frame, 1 shards,
  2 disk, 3 lenses, 4 gates, 5 rim, 6 backdrop; drawn backdrop first), `pw_rho`, the backdrop sources of
  `RadialBackdropFrame`, names, uniform names (plus `u_counts` and `u_lens`), `setLookUniforms(_:look:states:)`,
  `setStates(_:states:counts:)`, `setLens(_:record:)`, `setBeat(_:beat:look:)`.
- `PolarWaveglassLitDrawing(level:setting:look:palette:variety:reduceFlashing:) throws` (a first snapshot the cache
  refuses is thrown): a `LitPartRenderScene` on `LitPartDrawing` and `LitDrawingLifecycle`; `update(setting:)`,
  `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `setReduceFlashing(_:)`, `fallbackReason`, `codeReason`,
  `sceneReason` (a later refusal keeps the previous picture), `gpuParts`, `releaseGPU()`; seams
  `failSetupForTesting`, `failAfterBuildsForTesting`; `effectScene(...)` wraps it with `EffectScene.glowWrapped` and
  the tier's glow scaled by the bloom (`glow(of:variety:)` = `look.scaledGlow(variety:)`); test seam
  `useSnapshotForTesting(_:)`.
- Uniforms: see plan.md, Boundary APIs.

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours and states portray the snapshot's records (built from `PolarWaveglassRim`) only; drawing never changes the
  play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
