# Contract: R03-G10-05 — Standing Wave Garden look (proposed names; updated to the implemented names at implement)

## Shared VisualCore API (research D0)

- `UniformArrayPadding.padded(_ values: [Float], count: Int) -> [Float]` (VisualCoreShaderSource, static, pure): exactly
  max(count, 0) elements; the first min(values.count, count) values copied, non-finite ones as 0; the rest 0.
- `GlowSetting.scaled(by factor: Double, softStartAbove: Double) -> GlowSetting` (VisualCoreEffectsGraph): intensity
  min(intensity · factor, `intensityCap`), threshold, knee, radius and quality kept, rebuilt with the caller's
  `softStartAbove`; a factor that is not finite or ≤ 0, or a refusal of the rebuild, returns `self`.
- Used unchanged: see research §0.

## Standing Wave Garden (scene target)

- `GardenLookTable.standard`; `look(tier:) throws(GardenLookError) -> GardenLook`;
  `glowGraph(tier:reduceFlashing:variety:) -> EffectGraphDescription?` (glow intensity × the glow variety through
  `GlowSetting.scaled`, capped 1.5); `governor(level:budget:) throws -> FrameTimeGovernor`; `lines()`, `encoded()`;
  `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `GardenLook(tier:light:crestColours:crestBase:crestSpan:solvedGain:seedCore:socketCore:warnTint:filmMin:filmMax:
  filmIndex:filmShare:markCore:pulseAmplitude:beatPeriod:backdrops:glow:) throws(GardenLookError)` with
  `backdrops: [RadialGradient]` (5, palette order), `backdrop(_ palette:)`, `crestColour(_ palette:)`;
  `scaledGlow(variety:) -> GlowSetting?` and `glowGraph(reduceFlashing:variety:)`;
  `crestGain(eta:pulse:solved:) -> Double` = (crestBase + crestSpan · η · pulse) · (solved ? solvedGain : 1);
  `filmThickness(eta:) -> Double` = filmMin + (filmMax − filmMin) · η.
- `GardenPalette` (meadow, tidewater, dusk, coral, frost; `init(name:)`); `GardenVariety(ripple:glow:seedSize:)
  throws(GardenLookError)`, `.neutral`, `init(entry:)` from a curriculum entry (not throwing; an invalid entry gives
  `.neutral`).
- `GardenPartCodes.coded(_ part: GardenScenePart, snapshot: GardenSceneSnapshot, level: StandingWaveGardenLevel)
  throws(GardenLookError) -> Mesh?` (nil for a wall part; the detail row comes from the snapshot's detail tier);
  `GardenPartCodes.codedParts(_ snapshot:, level:) -> (parts: [GardenScenePart], reason: String?)` (a part that cannot
  be coded keeps uv.x 0 and names itself in `reason`); run builders `frameRuns`, `membraneRuns`, `seedRuns`,
  `socketRuns`, `thornRuns`; `eta(x:heights:left:) -> Double` (research D4).
- `GardenStateUniforms(snapshot:palette:variety:)` with `heights` ([[Float]], per bed record), `lefts` ([Float]),
  `placed` (12), `snagged` (12), `solved`, `palette`, `variety`, `seedCount`, `thornCount`, `wallAdjustable`,
  `modeAdjustable`; limits `maxSeeds` 12, `maxThorns` 12, `maxHeights` 97.
- `GardenPartClass` (data model); `GardenShading.linear(class:normal:toViewer:...)` and `.color(...)` (sRGB 0 … 1) for
  the part classes; `GardenShading.backdrop(q:look:palette:)` (sRGB) and `backdropLinear(q:look:palette:)`;
  `GardenShading.pulse(look:variety:beat:)` (the shared `TravellingWave.gain` at wave 0);
  `partClass(kind:code:states:index:)` (`index` the bed or wall, default 0: a mode mark or a wall is pale glass only
  when its dial turns); the class constants of research D3.
- Reason code of every refusal: `r3-g10.look`; the rule pulseAmplitude · 1.15 ≤ 0.5 refuses with field
  "pulseAmplitude" and the amplitude as its value.

## Standing Wave Garden (iOS)

- `StandingWaveGardenShaders`: `vertex` (the shared `LitProgramUniforms.vertex`), `fragment(program:)` (0 frame,
  1 walls, 2 sockets, 3 thorns, 4 membranes, 5 seeds, 6 backdrop; drawn backdrop first), `swg_eta`, the backdrop
  sources of `RadialBackdropFrame`, uniform names, `setLookUniforms(_:look:states:)`, `setBed(_:states:bed:)` (also
  the bed's mode-dial flag in `u_adjustable`), `setWall(_:states:wall:)` (the wall's flag in `u_adjustable`),
  `setStates(_:states:)`, `setPulse(_:pulse:)` (the pulse worked out on the CPU, `GardenShading.pulse`).
- `StandingWaveGardenLitDrawing(level:setting:look:palette:variety:reduceFlashing:) throws` (a first snapshot the cache
  refuses is thrown): a `LitPartRenderScene` on `LitPartDrawing` and `LitDrawingLifecycle`; `update(setting:)`,
  `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `setReduceFlashing(_:)`, `fallbackReason`, `codeReason`,
  `sceneReason` (a later refusal keeps the previous picture), `gpuParts`, `releaseGPU()`; seams
  `failSetupForTesting`, `failAfterBuildsForTesting`, `useSnapshotForTesting(_:)`; `effectScene(...)` wraps it with
  `EffectScene.glowWrapped` and the tier's glow scaled by the glow variety.
- Uniforms: see plan.md, Boundary APIs.

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours and states portray the snapshot's records (built from `StandingWaveGardenField`) only; drawing never
  changes the play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
