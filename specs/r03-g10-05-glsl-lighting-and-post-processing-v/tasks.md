# Tasks: R03-G10-05 — Standing Wave Garden: GLSL lighting and post-processing visual signature

**Input**: spec.md, plan.md, research.md, data-model.md, contracts/look.md, quickstart.md (this directory).
**Tests**: requested by the spec (every requirement has a host or simulator test); tests are written before the code
they prove, and fixtures are the bundled curriculum (level id with start or target setting), no files on disk.
**Owners**: lead = `Package.swift`, the two D0 lifts with their tests, API baseline, reference regression, probe, docs,
stills, pins, runs, commits; agent A = `StandingWaveGardenLook.swift`, `GardenPartCodes.swift`, `GardenShading.swift`;
agent B = `StandingWaveGardenLookTests.swift`; agent C = `StandingWaveGardenShaders.swift`,
`StandingWaveGardenLitDrawing.swift`; agent D = `StandingWaveGardenLookParityTests.swift`,
`StandingWaveGardenLitStillTests.swift`. One writer per file; agents draft in isolated scratchpad copies and never
build, commit or push. Paths below are relative to `Packages/ExperiencesRound03/StandingWaveGarden/` unless they start
with `Packages/` or `docs/`.
**Determinism**: no test uses randomness; every grid, beat and level is a fixed literal or the curriculum order.

## Phase 1: Setup

- [X] T-R03G1005-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G10-04
  record (git diff of their sources since 6e28ccc17 is empty); that gate's host, simulator and ci-mirror checks passed;
  no rerun on an unchanged commit. Re-read research §0. Run `--name baseline`. — Verified 2026-12-25: run-check baseline exit 0 (git diff 6e28ccc17..HEAD of the three packages' sources empty); R03-G10-04 record checks reused, no rerun.
- [X] T-R03G1005-002 (lead) Shared lift 1, test first:
  `Packages/VisualCore/Tests/VisualCoreEffectsGraphTests/GlowSettingScaledTests.swift` (factor 1 returns an equal
  setting; factor 1.2 on intensity 1.0 gives 1.2 with threshold, knee, radius and quality kept; factor 2 on 1.0 gives
  the cap 1.5; factors 0, −1, NaN and +∞ return the setting unchanged; a rebuilt setting whose soft start is not above
  `softStartAbove` returns the setting unchanged); then `GlowSetting.scaled(by:softStartAbove:)` in
  `Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift` with `///` docs (range, cost, determinism).
  Run `--name host-glow-scaled -- swift test --package-path Packages/VisualCore --filter GlowSettingScaled`. — Verified 2026-12-25: run-check host-glow-scaled exit 0 (5 GlowSettingScaled tests passed).
- [X] T-R03G1005-003 (lead) Shared lift 2, test first:
  `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/UniformArrayPaddingTests.swift` (count 4 from 2 values
  → 2 values then 0, 0; count 2 from 4 values → the first 2; count 0 and −3 → empty; NaN and ±∞ → 0; values kept
  bit-exact otherwise); then `public enum UniformArrayPadding` with `static func padded(_ values: [Float], count:
  Int) -> [Float]` in `Packages/VisualCore/Sources/VisualCoreShaderSource/UniformArrayPadding.swift` with `///` docs.
  Run `--name host-padded -- swift test --package-path Packages/VisualCore --filter UniformArrayPadding`. — Verified 2026-12-25: run-check host-padded exit 0 (5 UniformArrayPadding tests passed on the host).
- [X] T-R03G1005-004 (lead) API baseline under `docs/api/` for the two new declarations (`check_public_api.py` shows
  exactly them), `check_documented_api.py` once per `--sources` path, and the seven-step ProjectM reference regression
  in two chunks (`--name reference-1`, `--name reference-2`). Runs `api`, `documented-api-vc`, `documented-api-vcr`. — Verified 2026-12-25: baseline updated (3 added declarations); run-checks api, documented-api-VisualCoreEffectsGraph, documented-api-VisualCoreShaderSource, reference-1 (3/3) and reference-2 (4/4) exit 0.
- [X] T-R03G1005-005 (lead) Probe first: `Packages/ExperiencesRound03/Package.swift` gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics for `StandingWaveGardenScene` and its tests
  (plus VisualCoreTestSupport for the tests), VisualCoreEffects (iOS only) and the same pure products for
  `StandingWaveGardenExperience` and its tests (plus VisualCoreTestSupport); then
  `SceneTests/StandingWaveGardenLookProbeTests.swift` (1) prints `PROBE runs row=<r> sphere=<n> capsule=<n> box=<n>
  cube=<n>` for the four detail rows, built with the compiler's own builders and sizes (bead, rise, socket post, thorn
  band, wall mark, end post, ground line, mode marks), and (2) evaluates research D3 directly on the shared functions
  at the proposed constants over a fixed set of 64 normals facing a fixed view and prints `PROBE class-luminance
  <class> mean=<m> max=<x>` for the membrane per palette (η = 0, 0.5, 1, unsolved and solved), placed and unplaced
  seeds, lit and dark sockets, frosted and snagged thorns, pale glass, wall marks, metal and the backdrop centre per
  palette; and the three film colours' pairwise linear distance. Accept constants when placed seed mean > solved
  membrane mean (η averaged) > lit socket > walls (pale glass) > metal > backdrop with every compared mean below 1;
  every capped class's max ≤ its cap; the unsolved membrane's whole face-on colour at η = 1 with the largest pulse
  (0.25 · 1.15) stays below the glow threshold 0.55 and the solved membrane at η = 0.5 exceeds it; placed seeds and lit
  sockets exceed 0.55 face-on; film colours differ pairwise ≥ 0.05; otherwise adjust only albedos, cores, caps,
  crestBase, crestSpan, solvedGain, palettes and film range and rerun. Record run lengths and constants in plan
  §Implementation decisions and research D3. Run `--name probe` (`swift test --package-path
  Packages/ExperiencesRound03 --filter StandingWaveGardenLookProbeTests`). — Verified 2026-12-25: run-check probe exit 0 (2 tests; every check passed on run 1, constants unchanged); run lengths and luminances in plan §Implementation decisions and research D3.

## Phase 2: Foundational (the look)

- [X] T-R03G1005-006 [P] (agent A) `Scene/StandingWaveGardenLook.swift`: `GardenLookError` (reason code
  "r3-g10.look": `.tier`, `.range(field:value:)` with shared refusals mapped through `LitLight.refusal`,
  `GlowSettingError.prefixed`, `RadialGradientError.prefixed` to "light.", "glow.", "backdrop.", `.codes(part:)`),
  `GardenLook` (data-model.md §GardenLook: crestColours "each channel 0 … 1", crestBase 0 … 1, crestSpan 0 … 2,
  solvedGain 1 … 4, seedCore and socketCore 0 … 4, warnTint 0 … 1, filmMin and filmMax 100 … 800 nm with filmMin <
  filmMax, filmIndex 1.0 … 2.5, filmShare 0 … 1, markCore 0 … 1, pulseAmplitude 0 … 0.5 and "pulseAmplitude · 1.15
  (the largest ripple) ≤ 0.5", beatPeriod 60 … 720, backdrop five palette inners and one outer with every channel
  ≤ 0.05, glow a shared `GlowSetting` with softStartAbove 0.25, every Double finite) in the refusal order of research
  D9; `crestGain(eta:pulse:solved:)`, `filmThickness(eta:)`, `GardenPalette` (meadow when unknown), `GardenVariety`
  (ripple 0.85 … 1.15, glow 0.8 … 1.2, seedSize 0.9 … 1.1, `.neutral`, `init(entry:)` not throwing),
  `GardenLookTable.standard` (tier table of the spec's input schema; tier 3: filmShare 0, pulseAmplitude 0, glow nil),
  `lines()`/`encoded()` ("swg-look 1", the constants line of `GardenShading` through `LookEncoding.constantsLine`, one
  line per tier), `digest`, `look(tier:)`, `scaledGlow(variety:)` through the shared `GlowSetting.scaled` (T-002),
  `glowGraph(tier:reduceFlashing:variety:)` (nil at tier 3), `governor(level:budget:)`, `GardenPartClass`. Expected:
  T-020 green. — Verified 2026-12-25: agent A draft installed; host-look-5/6 exit 0 (refusals, table, encoding; pulse refusal field renamed to pulseAmplitude, amendment I1).

## Phase 3: US1 — A lit garden of glass membranes in a soft night (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G1005-007 [P] [US1] (agent B) `SceneTests/StandingWaveGardenLookTests.swift`, twin tests: no NaN for zero
  vectors; unplaced seeds ≤ 0.25, snagged thorns below the soft start, dark sockets, frosted thorns, pale glass, wall
  marks and the unsolved membrane (whole face-on colour at the largest pulse) below their caps or the glow threshold
  over a 64 × 64 grid of normals, views, η and beats; the solved membrane at η ≥ 0.5, placed seeds and lit sockets
  exceed 0.55 at a face-on normal; a part facing away from the key light is > 0 (ambient); the membrane is monotone in
  η at a fixed normal, view and pulse (US2); at filmShare 0 the membrane equals the same formula without the film; the
  films at η = 0, 0.5, 1 differ pairwise ≥ 0.05 (SC-007); the backdrop is brightest at the centre and < 0.05
  everywhere for every palette. — Verified 2026-12-25: host-look-5 and host-look-6 exit 0 (24 look tests incl. twin caps, threshold, film, backdrop).
- [X] T-R03G1005-008 [US1] (agent A) `Scene/GardenShading.swift` per research D3 on `LitShading`, `GlassShading`,
  `TravellingWave` and `RadialGradient`, with the probe's constants (T-005) as `LookConstant`s: `linear`, `color`,
  `backdrop(q:look:palette:)`, `backdropLinear`, `pulse(look:variety:beat:)` (the shared gain at wave 0, rhythm
  pulseAmplitude · ripple), `partClass(kind:code:states:)` (data-model.md §GardenPartClass: frame code 0 metal, 1 wall
  mark; membrane code 0 membrane, 1 pale glass when the bed's mode may change else metal; an adjustable wall pale
  glass, a lock metal; a code 0 or past its count in the seeds, sockets or thorns part metal). Expected: T-007 green. — Verified 2026-12-25: GardenShading twin; host-look-6 exit 0; parity within 1/255 on 50 grids (sim-27, sim-26 exit 0).
- [X] T-R03G1005-009 [US1] (agent C) `Experience/StandingWaveGardenShaders.swift`: the shared vertex stage
  (`LitProgramUniforms.vertex`), `swg_eta` (research D4 over `u_heights[97]` and `u_bed`) and `swg_shade` (GLSL mirror
  of the twin; includes `vc/lighting.glsl`, `vc/glass.glsl`, `vc/code.glsl`, `vc/color.glsl`), `fragment(program:)`
  with `SWG_PROGRAM` 0 frame, 1 walls, 2 sockets, 3 thorns, 4 membranes, 5 seeds, the backdrop through
  `RadialBackdropFrame.vertexSource` and `vc/radial.glsl`; uniforms of plan §Boundary APIs, arrays filled through the
  shared `UniformArrayPadding.padded` (T-003); caps and constants read from `GardenShading`. — Verified 2026-12-25: agent C shaders installed; sim-27 and sim-26 exit 0 (51 tests each, parity and stills).
- [X] T-R03G1005-010 [US1] (agent D) `ExperienceTests/StandingWaveGardenLookParityTests.swift`: per class a 64 × 64
  grid through the shared `ParityRun` (membrane per palette at η = 0, 0.5, 1 and pulses of beats 0 and 120, solved
  membrane, placed and unplaced seeds, lit and dark sockets, frosted and snagged thorns, pale glass, wall marks, metal,
  backdrop per palette, and `swg_eta` itself over a grid of x positions of a fixed bed against `GardenPartCodes.eta`)
  equals `GardenShading.color` within 2/255, 0 leaks, `PROBE look-parity <class> <maxError>`; prints `PROBE
  look-digest`. Runs `--name sim-27` and `--name sim-26` (with T-015 … T-019). — Verified 2026-12-25: parity tests on sim-27 and sim-26 exit 0 (50 grids, worst 1/255, swg_eta grid 0).

## Phase 4: US2 — The membranes show the exact standing wave (P1)

**Independent test:** heights, η and codes against the core on the host; antinode versus node in the stills.

- [X] T-R03G1005-011 [P] [US2] (agent B) Height and code tests over the 200 curriculum scenes (100 levels × start and
  target settings) at row 0 and at rows 0 … 3 for the five still levels: `GardenStateUniforms.heights[b]` equals
  `StandingWaveGardenField.profile` of bed record b (length + 1 values, 0 at both walls) and `lefts[b]` its left wall;
  `GardenPartCodes.eta` at each cell point x = X ÷ 8 equals |h(X)| ÷ 64 within 1e-12, between cells the linear rule of
  research D4, and beyond the walls the end value 0; the crest gain and film thickness at every cell equal
  `crestGain` and `filmThickness` of that η (SC-003); every coded seeds vertex decodes to s + 1 of its seed in level
  order (a bead vertex within the bead radius of (X ÷ 8, h ÷ 32, 0.30) as cross-check), sockets to s + 1, thorns to
  t + 1, membrane vertices to 0 (strip) or 1 (marks) and frame vertices to 0 or 1 (wall marks) with exact counts; a
  seeds mesh with one vertex removed throws `.codes(part:)`; the twin's pulse is one factor for every cell of every bed
  at each beat (US2, counterexample 3); prints `PROBE codes scenes=200 vertices=<n>` and `PROBE eta cells=<n>
  between=<n>`. — Verified 2026-12-25: host-look-6 exit 0 (PROBE codes scenes=200, eta cells=8658 between=24192, extra-rows=30).
- [X] T-R03G1005-012 [US2] (agent A) `Scene/GardenPartCodes.swift`: `eta(x:heights:left:)`, run builders per
  research D1 from the compiler's own calls and detail row (`frameRuns`, `membraneRuns`, `seedRuns`, `socketRuns`,
  `thornRuns`), `coded(_:snapshot:level:)` (nil for a wall part), `codedParts(_:level:)`, scales 4 (frame, membrane)
  and 16 (seeds, sockets, thorns) through `VertexCode.coded`. Expected: T-011 green. — Verified 2026-12-25: GardenPartCodes; host-look-6 exit 0 (codes of 200 scenes, refused parts with a vertex removed).

## Phase 5: US3 — Seeds rest in sockets, thorns warn, the garden blazes when solved (P1)

- [X] T-R03G1005-013 [P] [US3] (agent B) State tests over the 200 curriculum scenes: `placed[s]` equals seed record
  s's `inSocket`, `snagged[t]` equals thorn record t's `snagged`, `solved` equals judgement "solved", `palette` equals
  `GardenPalette(name: entry.palette)`, `variety` the entry's values, `wallAdjustable` and `modeAdjustable` the
  records'; padding 0 beyond the counts; every seed placed, no thorn snagged and solved at every target setting; the
  number of start settings with an unplaced seed and with a snagged thorn (counted; each may be 0); prints `PROBE
  states scenes=200 unplaced=<n> snagged=<n>`. — Verified 2026-12-25: host-look-6 exit 0 (PROBE states scenes=200 unplaced=99 snagged=10).
- [X] T-R03G1005-014 [US3] (agent A) `GardenStateUniforms(snapshot:palette:variety:)` in `Scene/GardenPartCodes.swift`
  per research D2 (limits `maxSeeds` 12, `maxThorns` 12, `maxHeights` 97; `GardenPalette(name:)` meadow when unknown;
  `GardenVariety.neutral` outside the curriculum). Expected: T-013 green. — Verified 2026-12-25: GardenStateUniforms; host-look-6 exit 0; lit-state-rebuilds on sim-27/26.

## Phase 6: US4 — A breathing pulse and a soft glow, safely (P1)

- [X] T-R03G1005-015 [P] [US4] (agent B) Host tests: every tier's glow graph passes `EffectGraphValidator.validate`
  at 1,290 × 2,796 and 2,048 × 2,732 within the default quota, at glow variety 0.8 and 1.2 (intensity ≤ 1.5); Reduce
  Flashing halves intensity and appends the flash limit; tier 3 has no graph; the twin's crest gain over one beat
  period (480) changes by at most `TravellingWave.maxStep` per frame at a fixed cell; at every target setting the
  brightness order of every pair of cells of a bed survives every beat in the twin (the pulse scales in place); prints
  `PROBE cell-order scenes=100 pairs=<n> reversed=0`. — Verified 2026-12-25: host-look-6 exit 0 (glow graphs, reduce flashing, tier 3, pulse step bound 0.0038, cell order 0 reversed).
- [X] T-R03G1005-016 [US4] (agent C) `Experience/StandingWaveGardenLitDrawing.swift`: a `LitPartRenderScene` on the
  shared `LitPartDrawing` keyed by `GardenLitKey(kind, index)` and `LitDrawingLifecycle`; backdrop quad first (depth
  writes off, centre the projection of `snapshot.boundsCentre` through `RadialBackdropFrame`, the palette's inner
  colour); program order frame, walls, sockets, thorns, membranes, seeds; snapshots from the R03-G10-04 cache at the
  look's quality tier; coded copies rebuilt only for parts whose mesh changed; uniforms from `GardenStateUniforms`
  (per membrane draw its bed's heights and left wall); pulse as a uniform (`setBeat(_:)`, `setReduceMotion(_:)`
  holds beat 0); `effectScene(...)` through `EffectScene.glowWrapped` with the glow variety; `update(setting:)`;
  `fallbackReason` with the flat `StandingWaveGardenGeometryDrawing`; `codeReason` when a part cannot be coded
  (drawn lit untinted); `sceneReason`; `releaseGPU()`; seams `failSetupForTesting`, `failAfterBuildsForTesting`,
  `useSnapshotForTesting(_:)`. — Verified 2026-12-25: lit drawing on sim-27 and sim-26 exit 0 (order, fallback, code, lifecycle, tier steps).
- [X] T-R03G1005-017 [US4] (agent D) `ExperienceTests/StandingWaveGardenLitStillTests.swift`, glow and flash: at
  512 × 512 px the 4-px band outside the placed seeds' and the membranes' silhouettes (`ProjectedCoverage.glowBand`)
  gains ≥ 0.02 from the glow and the far backdrop (> 16 px from every part) stays < 0.05 on all 5 levels; over 480
  frames at 128 × 128 px for swg-081 at its target setting every 8 × 8 region shows ≤ 3 flashes in any 60-frame window
  by `FlashCounter.mostInWindow`; with Reduce Flashing no `lastError`, the limiter runs and the band gains 0.3 … 0.7
  of the normal band; with Reduce Motion frames at indices 0 and 137 are byte-equal; probes `glow-band`, `flashes`,
  `reduce-flashing`, `reduce-motion`. — Verified 2026-12-25: glow-band, flashes max=0, reduce-flashing ratio 0.500, reduce-motion equal on sim-27 and sim-26.

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

- [X] T-R03G1005-018 [US5] (agent D) In the lit still tests: swg-081 at tiers 0 … 3 keeps SC-002's class order and
  each membrane brighter near its largest |height| than near its walls (SC-002); tier 3 band change < 0.005; tier
  steps 0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and keep `fallbackReason` nil; play fingerprint
  unchanged after 10 lit frames; a forced program failure gives `fallbackReason` and a non-empty flat frame; a
  snapshot whose seeds mesh loses a vertex sets `codeReason`, keeps `fallbackReason` nil and draws a non-empty lit
  frame; `releaseGPU`, a context recreation, a resize to 128 px and back, and the memory warning each redraw the first
  frame; 0 leaked GPU objects; a seed state change alone rebuilds no sockets or thorns mesh; the first of the five
  levels whose start setting has an unplaced seed draws it dim (≤ 0.25), and the first curriculum entry whose start
  snags a thorn draws it red below the soft start (else the reason is printed and the CPU twin check stands). — Verified 2026-12-25: swg-081 tiers 0-3 keep the amended SC-002 order and every antinode above its walls (sim-27-d onward, sim-27, sim-26).
- [X] T-R03G1005-019 [US5] (agent D, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `swg-0X1.png` for
  the 5 levels (tier 0, target settings, beat 0, their palettes and variety, 256 × 256 px), prints `PROBE lit-still
  <id> sha256=<hex>` through `StillProbe` and asserts SC-002's order (class masks from code-split sub-meshes through
  `Mesh.subMesh(triangles:)`, pulse 0, masks ≥ 4 px); the lead stores them in
  `docs/apps/standing-wave-garden/stills-lit/ios27/` and `.../ios26/` with `SHA256SUMS` and runs `--name
  stills-compare -- python3 scripts/compare_stills.py --dir docs/apps/standing-wave-garden/stills-lit` (≤ 2/255). — Verified 2026-12-25: stills-27 and stills-26 exit 0 (5 PNGs each in stills-lit); stills-compare exit 0, worst 0/255.
- [X] T-R03G1005-020 [P] [US5] (agent B) Host tests: look digest equals a pinned constant (while "RECORD", print
  `PROBE look-digest` and fail); `look(tier: 4)` refused; at least 6 invalid settings refused with exact errors (NaN
  key intensity, glow intensity 1.6, glow soft start ≤ 0.25, beat period 721, solvedGain 4.5, markCore 1.1,
  pulseAmplitude 0.45 ("pulseAmplitude · 1.15 ≤ 0.5"), backdrop channel 0.06, crest colour channel 1.2, filmMin 600
  with filmMax 500, variety glow 1.3); `governor(level:budget:)` gives levels 0 … 3. — Verified 2026-12-25: digest test, encoding, table, 11 refusals and governor in host-look-5/6 exit 0.
- [X] T-R03G1005-021 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look`, `--name
  host-look-pin`); it must equal `PROBE look-digest` on both simulators (T-010). — Verified 2026-12-25: digest dcccc181... pinned after host-look-5 and host-look-6 agreed (re-pinned after the I2 tuning).

## Phase 8: Polish and evidence

- [X] T-R03G1005-022 (lead) Host pass of everything new: `--name host-look-all -- swift test --package-path
  Packages/ExperiencesRound03 --filter "StandingWaveGardenLook|StandingWaveGardenScene"` (the R03-G10-04 scene digests
  unchanged). — Verified 2026-12-25: host-look-all exit 0 (51 tests; R03-G10-04 scene digests unchanged).
- [ ] T-R03G1005-023 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G1005-024 Run CI round03 group c locally (its filter includes StandingWaveGarden, ci.yml; `--name
  ci-mirror`), and the VisualCore host suites touched by the lifts (`--name host-vc-lifts`: VisualCoreEffectsGraph
  and VisualCoreShaderSource); Polar Waveglass's and Phase Prism's look digests unchanged. — Verified 2026-12-25: ci-mirror exit 0 (round03 group c; Polar Waveglass and Phase Prism digests pass); host-vc-lifts exit 0 (116 + 50 tests).
- [X] T-R03G1005-025 Docs: README R03-G10 row and the shared-package rows of the two lifts, `docs/automatedtesting.md`
  (the Standing Wave Garden look tests, the probe, the stills, the two lifts),
  `docs/apps/standing-wave-garden/package-manifest.json` with `--write` if a packaged file changed; contracts/look.md,
  data-model.md and research D3 at the implemented names and constants; `--name docs -- python3
  scripts/validate_docs.py`; `--name script-tests` run alone (three parts). — Verified 2026-12-25: automatedtesting.md, contract, data model, research D3 updated; manifests all pass (garden has none yet); docs exit 0; script-tests a/b/c exit 0 (557, 508, 352). README row at the record.
- [ ] T-R03G1005-026 Push after the pre-push scan; read the next `ci` run with `gh run list` and record it in
  research.md.
- [ ] T-R03G1005-027 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then `build_catalog.py
  --check` last (`--name catalog`), seal and record.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G1005-001 lighting, shared base | T-005, T-007, T-008, T-009, T-010 |
| FR-R03G1005-002 membrane glass, crest glow by exact height, solved gain | T-005, T-007, T-008, T-011, T-012 |
| FR-R03G1005-003 standing pulse, beat | T-011, T-015, T-016, T-017 |
| FR-R03G1005-004 states as uniforms, seed, socket, thorn codes | T-011, T-012, T-013, T-014, T-018 |
| FR-R03G1005-005 seed and socket emission, caps, red warnings | T-005, T-007, T-013, T-018 |
| FR-R03G1005-006 film, pale glass, metal, wall marks | T-005, T-007, T-008, T-011 |
| FR-R03G1005-007 radial backdrop, palette | T-007, T-016, T-017 |
| FR-R03G1005-008 parity | T-010 |
| FR-R03G1005-009 shared glow, emissive pass, variety | T-002, T-006, T-015, T-016, T-017 |
| FR-R03G1005-010 tiers, governor, digest | T-006, T-018, T-020, T-021 |
| FR-R03G1005-011 truth untouched, GPU ownership, fallback | T-016, T-018 |
| FR-R03G1005-012 refusals, stills, flash counter, copy check | T-002, T-003, T-004, T-006, T-017, T-019, T-020 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1005-001 | T-010 |
| SC-R03G1005-002 | T-018, T-019 |
| SC-R03G1005-003 | T-011 |
| SC-R03G1005-004 | T-007, T-013 |
| SC-R03G1005-005 | T-017, T-018 |
| SC-R03G1005-006 | T-015, T-017 |
| SC-R03G1005-007 | T-007, T-018, T-020, T-021 |
| SC-R03G1005-008 | T-019, T-023 |

## Dependencies

- T-001 → T-002, T-003 (lifts, tests first) → T-004 (baseline, reference) and T-005 (probe, constants, run lengths)
  → agents A–D draft in parallel → the lead installs A and B, runs the host tests (T-006 … T-008, T-011 … T-015,
  T-020, T-021), then installs C and D and runs both simulators.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-016.
- Polish after all stories. T-023 [device] waits for ImplementationLock-100.

## Parallel execution

- T-002 and T-003 touch different modules and may be written together; agents A, B, C and D draft against the
  contract at the same time in isolated copies; the lead installs.
- iOS 27.2 and 26.5 runs go in parallel.

## Analyze amendments (2026-12-25)

- A1 (HIGH): `ShaderProgram` is in VisualCoreRendering, which does not build for macOS, so a host test of the padded
  array could not run and pure logic would sit outside VisualCore (rule 13). The lift is now the pure
  `UniformArrayPadding.padded(_:count:)` in VisualCoreShaderSource with host tests (spec §Canonical overrides and
  §Proposed files, plan, research D0, data model, contract, quickstart, checklist CHK006, T-003, T-009, T-024).
- A2 (LOW): the backdrop centre is the projection of `GardenSceneSnapshot.boundsCentre` (T-016).
- A3 (LOW): the CI group is round03 group c, whose filter includes StandingWaveGarden (T-024, quickstart).
- Stale assumptions to verify before execution: the capsule and bevelled-box vertex counts per row (probe T-005);
  that some curriculum start snags a thorn and some start leaves a seed unplaced (T-013 counts them); that the
  standard constants meet the SC-002 order (probe T-005).

## Implementation strategy

MVP is US1 (a lit, parity-checked garden); US2 and US3 make the look tell the puzzle's truth; US4 and US5 add the
glow, safety, tiers and stored stills. Each phase ends green on its own run-checks before the next is ticked.

## Implement amendments (round 1, 2026-12-25)

- I1: the look refuses pulseAmplitude · 1.15 > 0.5 with field "pulseAmplitude" and the amplitude as its value (the data
  model named no field; agent A's draft used "pulseRipple"); host-look-1 found the mismatch.
- I2: constants tuned from the GL stills (research D3, "Tuned at implement"): crestBase 0.20, crestSpan 0.19,
  seedCore 1.20; solvedGain stays 3.0. The probe's constants follow (probe-r3).
- I3: SC-R03G1005-002 amended: membranes and lit sockets form one tier of the order (FR-R03G1005-005 holds the
  sockets' peak above the glow threshold); the lit still test compares every other pair of classes.

## Implement amendments (round 2, 2026-12-25)

- I4: the table lift's signature takes the backdrop as one `LitBackdropProgram` value instead of five parameters, and
  the lookup takes the game's name; the film function is `vc_glassFilmFlat(tint, albedo, base, spec, n, v, rimPower,
  rimIntensity, vec2 film, share)`.
- I5: T-031's GPU grid draws the shipped wall and membrane fragments (varyings as globals, `main` renamed) with
  `u_adjustable` written by `setWall`/`setBed` from the first target scene holding both kinds (swg-025).

## Phase 9: Convergence

- [X] T-R03G1005-028 Lift the cached program-source table into VisualCoreRendering: a shared
  `LitProgramSource.table(parts:vertex:vertexName:fragment:fragmentName:backdropProgram:backdropVertex:
  backdropVertexName:backdropFragment:backdropFragmentName:)` and a lookup with the `#error unknown program class`
  fallback, `///` docs, tests in VisualCoreRenderingTests; Standing Wave Garden adopts it (its seven sources byte-equal
  before and after); the other eight copies stay as they are and are named in research D0 per FR-R03G1005-012 (partial) — Verified 2026-12-25: LitProgramSource.table/lookup + LitBackdropProgram (LitProgramTable.swift), LitProgramTableTests; garden adopts; program-source digest 316ed83b equal before and after (sources-before, sources-adopted); rendering-lifts-27b, rendering-lifts-26 exit 0; copies named in research D0
- [X] T-R03G1005-029 Lift the radial backdrop fragment `main` (`vc_radialBackdropQ` on `u_centre`, `u_halfDiagonal`,
  then the game's backdrop call) into `RadialBackdropFrame` as a shared fragment-source builder with tests; Standing Wave
  Garden adopts it (backdrop source byte-equal, backdrop parity unchanged) per FR-R03G1005-012 (partial) — Verified 2026-12-25: RadialBackdropFrame.fragmentSource(prefix:colour:) with text and GPU tests (backdrop-fragment-parity 0 on both runtimes); garden backdrop byte-equal (sources-adopted); backdrop grids unchanged (garden-27-r2b, garden-26-r2)
- [X] T-R03G1005-030 Add a shared GLSL function in a new include `vc/glassfilm.glsl` (shared glass colour, then the thin
  film at edge factor 1 when the share is above 0) so no existing includer's pin moves; Standing Wave Garden calls it and
  drops its dead `filmEdgePower` branches; parity grids within 2/255 and the stills unchanged per FR-R03G1005-012,
  FR-R03G1005-006 (partial) — Verified 2026-12-25: vc/glassfilm.glsl vc_glassFilmFlat (glassfilm-parity 0 on both runtimes); garden calls it, filmEdge branches gone; parity worst 1/255; stills byte-equal (film-stills-27, film-stills-26 limit 0); digest re-pinned 915bac97
- [X] T-R03G1005-031 Extend `partClassesFollowTheStates` to membrane code 1 by bed index and walls by wall index against
  `modeAdjustable`/`wallAdjustable` over the 200 scenes, and add a parity grid that draws an adjustable and a locked
  wall and a turning and a fixed mode mark through the GLSL `u_adjustable` decoding per FR-R03G1005-004,
  FR-R03G1005-006 (partial) — Verified 2026-12-25: adjustableClassesFollowTheRecordsInEveryScene over 200 scenes (host-adjustable exit 0); StandingWaveGardenAdjustableParityTests 4 grids, worst 1/255, level swg-025 (garden-27-r2b, garden-26-r2)
- [X] T-R03G1005-032 For T-028 … T-030: API baseline update, `check_documented_api.py` per source path, the seven-step
  reference regression in two chunks, VisualCoreRendering tests on both runtimes, the garden suites on host, iOS 27.2 and
  iOS 26.5, `compare_stills.py`, docs and the testing doc per Constitution / CLAUDE.md rule 13 (partial) — Verified 2026-12-25: API baseline +6 lines; documented-api-VisualCoreRendering, reference-1-r2 (3/3), reference-2-r2 (4/4), rendering-lifts-27b/-26 (84 XCTest + Swift Testing), garden host/27/26, ci-mirror-r2, compare_stills, docs-r2, 9 package manifests pass, testing doc
