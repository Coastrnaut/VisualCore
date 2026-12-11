# Contract: R03-G08-05 — Phase Prism look (names as implemented, 2026-12-10)

## Shared VisualCore API

None new (research D0). Used unchanged: see research §0.

## Phase Prism (scene target)

- `PrismLookTable.standard`; `look(tier:) throws(PrismLookError) -> PrismLook`;
  `glowGraph(tier:reduceFlashing:) -> EffectGraphDescription?`; `governor(level:budget:) throws -> FrameTimeGovernor`;
  `lines()`, `encoded()`; `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `PrismLook(tier:light:packetColours:beadBase:beadSpan:solvedGain:ringCore:cageTint:filmThickness:filmIndex:
  filmShare:sourceCore:pointerCore:shimmerLength:shimmerAmplitude:rhythmAmplitude:beatPeriod:backdrops:glow:)
  throws(PrismLookError)` with `backdrops: [RadialGradient]` (5, palette order) and `backdrop(_ palette:)`; static
  builders `PrismLook.light(...)`, `.glow(...)`, `.backdrop(palette:inner:outer:radius:...)`;
  `beadGain(intensity:solved:) -> Double` = (beadBase + beadSpan · √t) · (solved ? solvedGain : 1).
- `PrismPartCodes.coded(_ part: PrismScenePart, snapshot: PrismSceneSnapshot, level: PhasePrismLevel)
  throws(PrismLookError) -> Mesh?` (nil for the frame; the detail row comes from the snapshot's tier);
  `PrismPartCodes.codedParts(_ snapshot:, level:) -> (parts: [PrismScenePart], reason: String?)` (a part that cannot be
  coded keeps uv.x 0 and names itself in `reason`); run builders `lightRuns`, `ringRuns`, `cageRuns`, `chamberRuns`,
  `sourceRuns`; `facetIndex(layer:lane: lanes:)` = (layer − 1) · lanes + lane.
- `PrismPalette` (quartz, citrine, amethyst, sapphire, opal; `init(name:)` gives quartz for an unknown name);
  `PrismStateUniforms(snapshot:level:palette:)` with `intensities` ([[Float]] 48 per packet), `rings` (24), `cages`
  (12), `dials` (24), `solved`, `palette`; limits `maxFacets` 48, `maxRings` 24, `maxCages` 12, `maxChambers` 24,
  `maxPackets` 3.
- `PrismPartClass`: metal 0, chamber 1, pointer 2, source 3, bead 4, ringFull 5, ringDim, cageLit, backdrop.
- `PrismShading.linear(class:normal:toViewer:...)` and `.color(...)` (sRGB 0 … 1) for the part classes;
  `PrismShading.backdrop(q:look:palette:)` (sRGB) and `backdropLinear(q:look:palette:)`;
  `PrismShading.shimmer(layer:layers:look:beat:)`; `partClass(kind:code:states:)` (a light vertex with code 0 is
  metal); the class constants, among them `glassCap` 0.12 and `filmEdgePower` 0.
- Reason code of every refusal: `r3-g08.look`.

## Phase Prism (iOS)

- `PhasePrismShaders`: `vertex` (the shared `LitProgramUniforms.vertex`), `fragment(program:)` (0 frame, 1 cages, 2
  chambers, 3 sources, 4 rings, 5 lights, 6 backdrop; drawn backdrop first), the backdrop sources of
  `RadialBackdropFrame`, names, uniform names, `setLookUniforms`.
- `PhasePrismLitDrawing(level:setting:look:palette:reduceFlashing:) throws` (a first snapshot the cache refuses is
  thrown): a `LitPartRenderScene` on `LitPartDrawing` and `LitDrawingLifecycle`; `update(setting:)`, `setLook(_:)`,
  `setBeat(_:)`, `setReduceMotion(_:)`, `setReduceFlashing(_:)`, `fallbackReason`, `codeReason`, `sceneReason` (a later
  refusal keeps the previous picture), `gpuParts`, `releaseGPU()`; seams `failSetupForTesting`,
  `failAfterBuildsForTesting`; `effectScene(...)` wraps it with `EffectScene.glowWrapped` and the tier's glow graph.
- Uniforms: see plan.md, Boundary APIs.

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours and states portray the snapshot's records (built from `PhasePrismCrystal`) only; drawing never changes the
  play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
