# Contract: R03-G08-05 — Phase Prism look (proposal; names fixed at implement)

## Shared VisualCore API

None new (research D0). Used unchanged: see research §0.

## Phase Prism (scene target)

- `PrismLookTable.standard`; `look(tier:) throws(PrismLookError) -> PrismLook`;
  `glowGraph(tier:reduceFlashing:) -> EffectGraphDescription?`; `governor(level:budget:) throws -> FrameTimeGovernor`;
  `lines()`, `encoded()`; `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `PrismLook(tier:light:packetColours:beadBase:beadSpan:solvedGain:ringCore:cageTint:filmThickness:filmIndex:
  filmShare:sourceCore:pointerCore:shimmerLength:shimmerAmplitude:rhythmAmplitude:beatPeriod:backdrop:glow:)
  throws(PrismLookError)`; `beadGain(intensity:solved:) -> Double` = (beadBase + beadSpan · √t) · (solved ?
  solvedGain : 1).
- `PrismPartCodes.coded(_ part: PrismScenePart, level:, setting:, detail: PrismSceneDetail)
  throws(PrismLookError) -> Mesh?` (nil for the frame); `PrismPartCodes.codedParts(_ snapshot:, level:) ->
  (parts: [PrismScenePart], reason: String?)` (a part that cannot be coded keeps uv.x 0 and names itself in
  `reason`); run builders `lightRuns`, `ringRuns`, `cageRuns`, `chamberRuns`, `sourceRuns`; `facetIndex(layer:lane:
  lanes:)` = (layer − 1) · lanes + lane.
- `PrismPalette` (quartz, citrine, amethyst, sapphire, opal; `init(name:)` gives quartz for an unknown name);
  `PrismStateUniforms(snapshot:level:palette:)` with `intensities` ([[Float]] 48 per packet), `rings` (24), `cages`
  (12), `dials` (24), `solved`, `palette`.
- `PrismShading.linear(...)` and `.color(...)` (sRGB 0 … 1) for the part classes; `PrismShading.backdrop(q:look:
  palette:)`; `PrismShading.shimmer(layer:layers:look:beat:)`; the class constants.
- Reason code of every refusal: `r3-g08.look`.

## Phase Prism (iOS)

- `PhasePrismShaders`: `vertex` (the shared `LitProgramUniforms.vertex`), `fragment(program:)` (0 frame, 1 cages,
  2 chambers, 3 sources, 4 rings, 5 lights), the backdrop sources of `RadialBackdropFrame`, names, uniform names,
  `setLookUniforms`.
- `PhasePrismLitDrawing(level:setting:look:palette:reduceFlashing:)`: a `LitPartRenderScene` on `LitPartDrawing` and
  `LitDrawingLifecycle`; `update(setting:)`, `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `fallbackReason`,
  `codeReason`, `gpuParts`, `releaseGPU()`; seams `failSetupForTesting`, `failAfterBuildsForTesting`;
  `effectScene(...)` wraps it with `EffectScene.glowWrapped` and the tier's glow graph.
- Uniforms: see plan.md, Boundary APIs.

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours and states portray the snapshot's records (built from `PhasePrismCrystal`) only; drawing never changes the
  play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
