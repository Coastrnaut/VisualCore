# Tasks: R03-G09-05 — Polar Waveglass: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment of the shell, never in the argv (no home
  paths in attestations); every argv path is relative; a repeated run takes a new name.
- **Commits:** commit after each task with explicit paths and no trailers; push after the pre-push scan passes.
- **Order:** the probe fixes the constants and run lengths first; tests before the code they prove; agents draft
  both against the contract in parallel and the lead installs.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the probe test
    `SceneTests/PolarWaveglassLookProbeTests.swift`, the stills under `docs/apps/polar-waveglass/stills-lit/`, the
    pinned look digest, documents, runs and commits.
  - Agent A: `Scene/PolarWaveglassLook.swift`, `Scene/WaveglassPartCodes.swift`, `Scene/WaveglassShading.swift`.
  - Agent B: `SceneTests/PolarWaveglassLookTests.swift`.
  - Agent C: `Experience/PolarWaveglassShaders.swift`, `Experience/PolarWaveglassLitDrawing.swift`.
  - Agent D: `ExperienceTests/PolarWaveglassLookParityTests.swift`, `ExperienceTests/PolarWaveglassLitStillTests.swift`.
- **Fixtures:** the R03-G09-03 curriculum (pw-001, pw-021, pw-041, pw-061, pw-081 at their target settings with their
  palettes and variety values; all 100 levels at start and target settings for the sweeps); fixed parity grids
  (64 × 64; cell formulas in the tests). Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PolarWaveglass/`.
- **Lessons carried (R03-G08-05):** use the shared `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`,
  `LitDrawingLifecycle`, `LitPartRenderScene`, `EffectScene.glowWrapped`, `GlassShading` and `vc/glass.glsl`,
  `VertexCode` (`coded`, `uncoded`) and `vc/code.glsl`, `RadialBackdropFrame`, `Mesh.screenQuad`,
  `Mesh.subMesh(triangles:)`, `ProjectedCoverage.meanColour` and `glowBand`, `LitLight.refusal`,
  `RadialGradient.firstChannel(above:prefix:)`, `RadialGradientError.prefixed`, `GlowSettingError.prefixed`,
  `LookConstant` and `LookEncoding.constantsLine`, `ShaderProgram.setIfPresent(_:floats:)`, `ParityRun`,
  `StillProbe`, `FlashCounter` from the start (no copy of any of them); Phase Prism's look files are the structural
  precedent, never imported. Shaders read caps and constants from the look types; test kits in library targets stay
  behind `#if DEBUG || VISUALCORE_AUTOMATION`; the SC-002 order is measured on a frame with shimmer and rhythm
  amplitudes 0 and over masks of at least 4 pixels; the SC-005 band is the 4-px dilation of the emitting silhouettes
  minus those silhouettes only; the glow threshold is tested against the whole face-on colour (lit + specular +
  emission at the largest shimmer), and every emitting class stays below linear luminance 1 where an order between
  classes is asserted (the shared fit turns anything above 1 white); at implement contracts/look.md, data-model.md
  and research D3 are brought to the implemented names and tuned constants in the same commit as the code.

## Phase 1: Setup

- [X] T-R03G0905-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G09-04
  record (git diff of their sources since 29d607818 is empty); that gate's host, simulator and ci-local checks passed;
  no rerun on an unchanged commit. Re-read research §0. Run `--name baseline`. — Verified 2026-12-11: run-check baseline exit 0 (git diff 29d607818..HEAD of the three packages empty); R03-G09-04 record checks reused, no rerun.
- [X] T-R03G0905-002 (lead) Probe first: `Packages/ExperiencesRound03/Package.swift` gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics for `PolarWaveglassScene` and its tests (plus
  VisualCoreTestSupport for the tests), VisualCoreEffects (iOS only) and the same pure products for
  `PolarWaveglassExperience` and its tests (plus VisualCoreTestSupport); then
  `SceneTests/PolarWaveglassLookProbeTests.swift` (1) prints `PROBE runs row=<r> tube=<n per path point> sphere=<n>
  capsule=<n> box=<n> band=<n per shard>` for the four detail rows, built with the compiler's own builders, and (2)
  evaluates research D3 directly on the shared functions at the proposed constants over a fixed set of 64 normals facing
  a fixed view and prints `PROBE class-luminance <class> mean=<m> max=<x>` for the rim per palette (ρ = 0, 0.5, 1,
  unsolved and solved), held, misplaced and stray beads, holding and idle gates, crossed and uncrossed shards, disk
  glass at ρ = 0, 0.5, 1, lens centre, lock, pointer, marks, frame and the backdrop centre per palette; and the three
  film colours' pairwise linear distance. The lens mask is the centre sphere, pointer and adjustable marks; locks and
  fixed marks count as metal (analysis A2). Accept constants when held bead mean > solved rim mean (ρ averaged) >
  holding gate > disk > lenses > metal > backdrop with every compared mean below 1; every capped class's max ≤ its cap;
  the unsolved rim's whole face-on colour at ρ = 1 with the largest shimmer and rhythm gain stays below the glow
  threshold 0.55 and the solved rim at ρ = 0.5 exceeds it; held beads and holding gates exceed 0.55 face-on; film
  colours differ pairwise ≥ 0.05; otherwise adjust only albedos, cores, caps, rimBase, rimSpan, solvedGain, palettes and
  film range and rerun. Record the run lengths and constants in plan §Implementation decisions and research D3. Run
  `--name probe` (`swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassLookProbeTests`). — Verified 2026-12-11: run-check probe exit 0 (2 tests; run 1 failed 3 checks, constants tuned); runs and constants in plan §Implementation decisions and research D3.

## Phase 2: Foundational (the look)

- [X] T-R03G0905-003 [P] (agent A) `Scene/PolarWaveglassLook.swift`: `WaveglassLookError` (reason code
  "r3-g09.look": `.tier`, `.range(field:value:)` with shared refusals mapped through `LitLight.refusal`,
  `GlowSettingError.prefixed`, `RadialGradientError.prefixed` to "light.", "glow.", "backdrop.", `.codes(part:)`),
  `WaveglassLook` (fields and ranges of data-model.md §WaveglassLook: rimColours "each channel 0 … 1", rimBase
  0 … 1, rimSpan 0 … 2, solvedGain 1 … 4, beadCore and gateCore 0 … 4, warnTint 0 … 1, filmMin and filmMax
  100 … 800 nm with filmMin < filmMax, filmIndex 1.0 … 2.5, filmShare 0 … 1, pointerCore 0 … 1, shimmerLength
  0.05 … 1, shimmerAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 with shimmerAmplitude + rhythmAmplitude ≤ 0.8
  ("amplitudeSum"), beatPeriod 60 … 720, backdrop five palette inners and one outer, every channel ≤ 0.05, glow a
  shared `GlowSetting` with softStartAbove 0.25, every Double finite) in the refusal order of research D9,
  `rimGain(rho:solved:)`, `filmThickness(rho:)`, `WaveglassPalette`, `WaveglassVariety` (shimmer 0.6 … 1.0, bloom
  0.8 … 1.2, ripple 0.85 … 1.15, `.neutral`), `WaveglassLookTable.standard` (tier table of the spec's input schema;
  tier 3: filmShare 0, shimmerAmplitude 0, glow nil), `lines()`/`encoded()` ("pw-look 1", the constants line of
  `WaveglassShading` through `LookEncoding.constantsLine`, one line per tier, research D9), `digest`, `look(tier:)`,
  `glowGraph(tier:reduceFlashing:variety:)` (nil at tier 3; intensity × bloom ≤ 1.5), `governor(level:budget:)`,
  `WaveglassPartClass`. Expected: T-017 green. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d).

## Phase 3: US1 — A lit iris of glass and light in a luminous night (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0905-004 [P] [US1] (agent B) `SceneTests/PolarWaveglassLookTests.swift`, twin tests: no NaN for zero
  vectors; misplaced beads ≤ 0.25, stray beads and crossed shards below the soft start, idle gates, uncrossed shards,
  disk glass, lens centre, lock, pointer, marks and the unsolved rim (whole face-on colour at the largest shimmer)
  below their caps or the glow threshold over a 64 × 64 grid of normals, views, ρ and beats; the solved rim at
  ρ ≥ 0.5, held beads and holding gates exceed 0.55 at a face-on normal; a part facing away from the key light is > 0
  (ambient); the rim is monotone in ρ at a fixed normal, view and shimmer gain (US1 AC3); at filmShare 0 the disk
  equals the same formula without the film; the films at ρ = 0, 0.5, 1 differ pairwise ≥ 0.05 (SC-007); the backdrop
  is brightest at the centre and < 0.05 everywhere for every palette. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d).
- [X] T-R03G0905-005 [US1] (agent A) `Scene/WaveglassShading.swift` per research D3 on `LitShading`, `GlassShading`,
  `TravellingWave` and `RadialGradient`, with the probe's constants (T-002) as `LookConstant`s, `linear`, `color`,
  `backdrop(q:look:palette:)`, `backdropLinear`, `shimmer(position:look:variety:beat:)`, `partClass(kind:code:states:)`
  (rim code 0 → tube; a bead code past the crest count and a gate or shard code 0 or past its count → metal;
  analysis A1). Expected: T-004 green. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d).
- [X] T-R03G0905-006 [US1] (agent C) `Experience/PolarWaveglassShaders.swift`: the shared vertex stage
  (`LitProgramUniforms.vertex`), `pw_rho` (research D4) and `pw_shade` (GLSL mirror of the twin; includes
  `vc/lighting.glsl`, `vc/glass.glsl`, `vc/wave.glsl`, `vc/code.glsl`, `vc/color.glsl`), `fragment(program:)` with
  `PW_PROGRAM` 0 frame, 1 shards, 2 disk, 3 lenses, 4 gates, 5 rim, the backdrop through
  `RadialBackdropFrame.vertexSource` and `vc/radial.glsl`; uniforms of plan §Boundary APIs; caps and constants read
  from `WaveglassShading`. — Verified 2026-12-11: run-checks sim-27 and sim-26 exit 0 (PolarWaveglassLookParityTests + PolarWaveglassLitStillTests, 17 tests each on iOS 27.2 and 26.5; look digest 3a74d7d8…40b1d on both); parity grids within 2/255 (worst 1/255), pw_rho grid 0.
- [X] T-R03G0905-007 [US1] (agent D) `ExperienceTests/PolarWaveglassLookParityTests.swift`: per class a 64 × 64 grid
  through the shared `ParityRun` (rim per palette at ρ = 0, 0.5, 1 and beats 0 and 120, solved rim, held, misplaced
  and stray beads, holding and idle gates, crossed and uncrossed shards, disk at three ρ, lens centre, lock, pointer,
  marks, frame, backdrop per palette, and `pw_rho` itself over a grid of angles against
  `WaveglassPartCodes.rho`) equals `WaveglassShading.color` within 2/255, 0 leaks, `PROBE look-parity <class>
  <maxError>`; prints `PROBE look-digest`. Runs `--name sim-27` and `--name sim-26` (with T-012 … T-016). — Verified 2026-12-11: run-checks sim-27 and sim-26 exit 0 (PolarWaveglassLookParityTests + PolarWaveglassLitStillTests, 17 tests each on iOS 27.2 and 26.5; look digest 3a74d7d8…40b1d on both); 56 grids, 0 leaks.

## Phase 4: US2 — The rim and the disk show the exact polar wave (P1)

**Independent test:** radii, ρ and codes against the core on the host; far versus near rim in the stills.

- [X] T-R03G0905-008 [P] [US2] (agent B) Radius and code tests over the 200 curriculum scenes (100 levels × start
  and target settings) at row 0 and at rows 0 … 3 for the five still levels: `WaveglassStateUniforms.radii[j]` equals
  `PolarWaveglassRim.readout(level, setting)` radius j and `reach` equals base + 16 · Σ largest allowed amplitude;
  `WaveglassPartCodes.rho` at each spoke angle equals clamp(r(j) ÷ reach, 0, 1) within 1e-12 and between spokes the
  linear rule of research D4; the rim gain and film thickness at every spoke equal `rimGain` and `filmThickness` of
  that ρ (SC-003); every coded rim vertex decodes to 0 (tube) or c + 1 of the c-th crest and a bead vertex lies within
  the bead radius of its crest's spoke point (cross-check); gates decode to g + 1, shards to s + 1, lens pieces to
  0 … 3 in merge order with exact counts; a rim mesh with one vertex removed throws `.codes(part:)`; the twin's
  shimmer crest moves counter-clockwise between beats b and b + 1 (US2 AC2); prints `PROBE codes scenes=200
  vertices=<n>`. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d); PROBE codes scenes=200 vertices=1554936; PROBE rho spokes=5520 between=16560.
- [X] T-R03G0905-009 [US2] (agent A) `Scene/WaveglassPartCodes.swift`: `rho(x:y:radii:reach:)`, run builders per
  research D1 from the compiler's own calls and detail row (`rimRuns`, `gateRuns`, `shardRuns`, `lensRuns`),
  `coded(_:snapshot:level:)`, `codedParts(_:level:)`, scales 16 (rim, gates), 32 (shards) and 8 (lens) through
  `VertexCode.coded`. Expected: T-008 green. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d).

## Phase 5: US3 — Beads sit in gates, gates hold, shards warn, the iris blazes when solved (P1)

- [X] T-R03G0905-010 [P] [US3] (agent B) State tests over the 200 curriculum scenes: `beads[c]` is 0 when the gate
  record with spoke `rim.crests[c]` holds, 1 when it exists and does not hold, 2 when no gate has that spoke;
  `gates[g]` equals `gates[g].holds`, `shards[s]` equals `shards[s].crossed`, `solved` equals judgement "solved",
  `palette` equals `WaveglassPalette(name: entry.palette)`, `variety` the entry's values; padding 0 beyond the counts;
  every gate holds, no bead is misplaced or stray, no shard is crossed and solved at every target setting; the number
  of start settings with a misplaced bead, with a stray bead and with a crossed shard (counted; each may be 0); prints
  `PROBE states scenes=200 misplaced=<n> stray=<n> crossed=<n>`. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d); PROBE states scenes=200 misplaced=52 stray=76 crossed=53.
- [X] T-R03G0905-011 [US3] (agent A) `WaveglassStateUniforms(snapshot:level:palette:variety:)` in
  `Scene/WaveglassPartCodes.swift` per research D2 (arrays sized 24, 12, 12, 24 at the rules maxima;
  `WaveglassPalette(name:)` moonglass when unknown; `WaveglassVariety.neutral` outside the curriculum). Expected:
  T-010 green. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d).

## Phase 6: US4 — A travelling shimmer and a breathing glow, safely (P1)

- [X] T-R03G0905-012 [P] [US4] (agent B) Host tests: every tier's glow graph passes `EffectGraphValidator.validate`
  at 1,290 × 2,796 and 2,048 × 2,732 within the default quota, at variety bloom 0.8 and 1.2; Reduce Flashing halves
  intensity and appends the flash limit; tier 3 has no graph; the twin's rim gain over one beat period (480) changes
  by at most `TravellingWave.maxStep` per frame at a fixed angle; at every target setting of the curriculum the order
  of rim brightness between each crest and its two neighbours survives every beat in the twin; prints `PROBE
  crest-order scenes=100 pairs=<n> reversed=0`. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d); PROBE crest-order scenes=100 pairs=94 reversed=0 (guarded pairs, plan §Implementation decisions); shimmer seam < 1e-11.
- [X] T-R03G0905-013 [US4] (agent C) `Experience/PolarWaveglassLitDrawing.swift`: a `LitPartRenderScene` on the shared
  `LitPartDrawing` keyed by `WaveglassLitKey(kind, index)` and `LitDrawingLifecycle`; backdrop quad first (depth writes
  off, centre the projected disk centre (the origin) through `RadialBackdropFrame`, the palette's inner colour);
  program order frame, shards, disk, lenses, gates, rim; snapshots from the R03-G09-04 cache at the look's quality
  tier; coded copies rebuilt only for parts whose mesh changed; uniforms from `WaveglassStateUniforms`; beat as a
  uniform (`setBeat(_:)`, `setReduceMotion(_:)` holds beat 0); `effectScene(...)` through `EffectScene.glowWrapped`
  with the variety's bloom; `update(setting:)`; `fallbackReason` with the flat `PolarWaveglassGeometryDrawing`;
  `codeReason` when a part cannot be coded (drawn lit untinted); `sceneReason`; `releaseGPU()`; seams
  `failSetupForTesting`, `failAfterBuildsForTesting`. — Verified 2026-12-11: run-checks sim-27 and sim-26 exit 0 (PolarWaveglassLookParityTests + PolarWaveglassLitStillTests, 17 tests each on iOS 27.2 and 26.5; look digest 3a74d7d8…40b1d on both).
- [X] T-R03G0905-014 [US4] (agent D) `ExperienceTests/PolarWaveglassLitStillTests.swift`, glow and flash: at
  512 × 512 px the 4-px band outside the held beads' and the rim's silhouettes (`ProjectedCoverage.glowBand`) gains
  ≥ 0.02 from the glow and the far backdrop (> 16 px from every part) stays < 0.05 on all 5 levels; over 480 frames at
  128 × 128 px for pw-081 at its target setting every 8 × 8 region shows ≤ 3 flashes in any 60-frame window by
  `FlashCounter.mostInWindow`; with Reduce Flashing no `lastError`, the limiter runs and the band gains 0.3 … 0.7 of
  the normal band; with Reduce Motion frames at indices 0 and 137 are byte-equal; probes `glow-band`, `flashes`,
  `reduce-flashing`, `reduce-motion`. — Verified 2026-12-11: run-checks sim-27 and sim-26 exit 0 (PolarWaveglassLookParityTests + PolarWaveglassLitStillTests, 17 tests each on iOS 27.2 and 26.5; look digest 3a74d7d8…40b1d on both); glow band gain 0.029 … 0.095 on the 5 levels, flashes max 0, reduce-flashing ratio 0.500, reduce-motion equal.

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

- [X] T-R03G0905-015 [US5] (agent D) In the lit still tests: pw-081 at tiers 0 … 3 keeps SC-002's class order and
  its rim near the largest-radius spoke brighter than near the smallest (SC-002, US2 AC3); tier 3 band change
  < 0.005; tier steps 0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and keep `fallbackReason` nil; play
  fingerprint unchanged after 10 lit frames; a forced program failure gives `fallbackReason` and a non-empty flat
  frame; a snapshot whose rim mesh loses a vertex sets `codeReason`, keeps `fallbackReason` nil and draws a non-empty
  lit frame; `releaseGPU`, a context recreation, a resize to 128 px and back, and the memory warning each redraw the
  first frame; 0 leaked GPU objects; a gate or shard state change alone rebuilds no gates or shards mesh; the first of
  the five levels whose start setting has a misplaced or stray bead draws it as specified (≤ 0.25 or red below the
  soft start), and the first curriculum entry whose start crosses a shard draws it red below the soft start (else the
  reason is printed and the CPU twin check stands). — Verified 2026-12-11: run-checks sim-27 and sim-26 exit 0 (PolarWaveglassLookParityTests + PolarWaveglassLitStillTests, 17 tests each on iOS 27.2 and 26.5; look digest 3a74d7d8…40b1d on both); stray bead (pw-001) and crossed shards (pw-022) drawn red below the soft start.
- [X] T-R03G0905-016 [US5] (agent D, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `pw-0X1.png` for
  the 5 levels (tier 0, target settings, beat 0, their palettes and variety, 256 × 256 px), prints `PROBE lit-still
  <id> sha256=<hex>` through `StillProbe` and asserts SC-002's order (class masks from code-split sub-meshes through
  `Mesh.subMesh(triangles:)`, shimmer and rhythm 0, masks ≥ 4 px); the lead stores them in
  `docs/apps/polar-waveglass/stills-lit/ios27/` and `.../ios26/` and runs `--name stills-compare -- python3
  scripts/compare_stills.py --dir docs/apps/polar-waveglass/stills-lit` (≤ 2/255). — Verified 2026-12-11: run-checks sim-27 and sim-26 exit 0 (PolarWaveglassLookParityTests + PolarWaveglassLitStillTests, 17 tests each on iOS 27.2 and 26.5; look digest 3a74d7d8…40b1d on both); stills in docs/apps/polar-waveglass/stills-lit/ios27 and ios26; run-check stills-compare exit 0 (≤ 2/255).
- [X] T-R03G0905-017 [P] [US5] (agent B) Host tests: look digest equals a pinned constant (while "RECORD", print
  `PROBE look-digest` and fail); `look(tier: 4)` refused; at least 6 invalid settings refused with exact errors (NaN
  key intensity, glow intensity 1.6, glow soft start ≤ 0.25, beat period 721, solvedGain 4.5, pointerCore 1.1,
  shimmerAmplitude 0.5 with rhythmAmplitude 0.31, backdrop channel 0.06, rim colour channel 1.2, filmMin 600 with
  filmMax 500, variety bloom 1.3); `governor(level:budget:)` gives levels 0 … 3. — Verified 2026-12-11: run-checks host-look and host-look-pin exit 0 (PolarWaveglassLook filter: 27 tests, digest 3a74d7d8…40b1d).
- [X] T-R03G0905-018 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look`, `--name
  host-look-pin`); it must equal `PROBE look-digest` on both simulators (T-007). — Verified 2026-12-11: digest pinned after host-look and host-look-pin agreed; equal on iOS 27.2 and 26.5 (sim-27, sim-26).

## Phase 8: Polish and evidence

- [X] T-R03G0905-019 (lead) Host pass of everything new: `--name host-look-all -- swift test --package-path
  Packages/ExperiencesRound03 --filter "PolarWaveglassLook|PolarWaveglassScene"` (the R03-G09-04 scene digests
  unchanged). — Verified 2026-12-11: run-check host-look-all exit 0 (PolarWaveglassLook|PolarWaveglassScene; R03-G09-04 scene digests unchanged).
- [ ] T-R03G0905-020 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0905-021 Run CI round03 part c locally: `--name ci-local-c -- swift test --package-path
  Packages/ExperiencesRound03 --filter "PhasePrism|PolarWaveglass"`; Phase Prism's look digest unchanged. — Verified 2026-12-11: run-check ci-local-c exit 0 (4 test runs, all passed; Phase Prism look digest 3c5f3918…c24a unchanged).
- [X] T-R03G0905-022 Docs: README R03-G09 row, `docs/automatedtesting.md` (the Polar Waveglass look tests, the
  probe, the stills), `docs/apps/polar-waveglass/package-manifest.json` if a packaged file changed; contracts/look.md,
  data-model.md and research D3 at the implemented names and constants; `--name docs -- python3
  scripts/validate_docs.py`; `--name script-tests` run alone. — Verified 2026-12-11: README row, docs/automatedtesting.md entry, contract and data model at implemented names, research D5 and plan implement decisions; run-checks docs, docs-readme and script-tests exit 0 (no package manifest exists for Polar Waveglass yet).
- [X] T-R03G0905-023 Push after the pre-push scan; read the next `ci` run with `gh run list` and record it in
  research.md. — Verified 2026-12-11: 48826083673 success before the push; the push's run state recorded in research.md §CI outcome.
- [X] T-R03G0905-024 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then `build_catalog.py
  --check` last (`--name catalog`), seal and record. — Verified 2026-12-11: converge round 1 appended T-025 … T-027, round 2 appended T-028 (all done), round 3 converged; run-check catalog exit 0.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0905-001 lighting, shared base | T-002, T-004, T-005, T-006, T-007 |
| FR-R03G0905-002 rim glow by exact radius, solved gain | T-002, T-004, T-005, T-008, T-009 |
| FR-R03G0905-003 shimmer, beat | T-008, T-012, T-013, T-014 |
| FR-R03G0905-004 states as uniforms, bead, gate and shard codes | T-008, T-009, T-010, T-011, T-015 |
| FR-R03G0905-005 bead and gate emission, caps, red warnings | T-002, T-004, T-010, T-015 |
| FR-R03G0905-006 disk film, lenses, pointer | T-002, T-004, T-008, T-009 |
| FR-R03G0905-007 radial backdrop, palette | T-004, T-013, T-014 |
| FR-R03G0905-008 parity | T-007 |
| FR-R03G0905-009 shared glow, emissive pass, variety | T-003, T-012, T-013, T-014 |
| FR-R03G0905-010 tiers, governor, digest | T-003, T-017, T-018, T-015 |
| FR-R03G0905-011 truth untouched, GPU ownership, fallback | T-013, T-015 |
| FR-R03G0905-012 refusals, stills, flash counter, copy check | T-003, T-014, T-016, T-017; research D0 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0905-001 | T-007 |
| SC-R03G0905-002 | T-015, T-016 |
| SC-R03G0905-003 | T-008 |
| SC-R03G0905-004 | T-004, T-010 |
| SC-R03G0905-005 | T-014, T-015 |
| SC-R03G0905-006 | T-012, T-014 |
| SC-R03G0905-007 | T-004, T-015, T-017, T-018 |
| SC-R03G0905-008 | T-016, T-020 |

## Dependencies

- T-001 → T-002 (probe, constants, run lengths) → agents A–D draft in parallel → the lead installs A and B, runs the
  host tests (T-003 … T-005, T-008 … T-012, T-017, T-018), then installs C and D and runs both simulators.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-013.
- Polish after all stories.

## Parallel execution

- Agents A, B, C and D draft against the contract at the same time in isolated copies; the lead installs.
- iOS 27.2 and 26.5 runs go in parallel.

## Phase 9: Convergence

- [X] T-R03G0905-025 Store each runtime's lit stills with their SHA-256: `SHA256SUMS` (`shasum -a 256 *.png`) in
  `docs/apps/polar-waveglass/stills-lit/ios27` and `ios26`; `--name stills-compare-sums` exit 0 per SC-R03G0905-008
  (partial) — Verified 2026-12-11: SHA256SUMS in stills-lit/ios27 and ios26 (equal); run-check stills-compare-sums exit 0 (both folders ok, 5 stills).
- [X] T-R03G0905-026 Correct the uniform limit in spec.md Limits to the measured count (72 state-array vectors plus 19
  look and state vectors, 91 ≤ 224) per spec Limits and plan §Implementation decisions (partial) — Verified 2026-12-11: spec.md Portability limit now 72 + 19 = 91 ≤ 224, matching plan §Implementation decisions.
- [X] T-R03G0905-027 Record in research.md which classes `PROBE lit-order` measured in each tier-0 still (gates in 3 of
  5, the frame in 4 of 5, masks under 4 px skipped) per SC-R03G0905-002 (partial) — Verified 2026-12-11: research.md §Implement round 2 lists the measured classes per still from the sim-27 log.

## Phase 10: Convergence

- [X] T-R03G0905-028 Compare the rim near the largest- and smallest-radius spokes in each of the 5 tier-0 stills
  (`checkRimSpokes` in `litStillsShowTheLook`, `PolarWaveglassLitStillTests.swift`; a still whose neighbourhoods are
  too small is printed as skipped); `--name sim-27-r3` and `--name sim-26-r3` exit 0, stills unchanged
  (`SHA256SUMS`) per SC-R03G0905-002 and US2 AC3 (partial) — Verified 2026-12-11: run-checks sim-27-r3 and sim-26-r3 exit 0 (17 tests each; PROBE lit-rim-spokes on all 5 tier-0 stills, far > near on both runtimes); stills-compare-r3 exit 0, stills byte-unchanged against SHA256SUMS.

## Implementation strategy

- **Probe first:** run lengths and class constants by probe; nothing shared changes (research D0).
- **MVP:** US1 (lit iris with parity) on the host and one runtime; then US2–US3 (pure), US4–US5 (drawing, safety,
  stills), then evidence.
