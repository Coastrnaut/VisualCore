# Tasks: R03-G06-05 — Gradient Locksmith: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment of a run outside run-check, never in
  the argv (no home paths in attestations); every argv path is relative; a repeated run takes a new name.
- **Commits:** commit after each task with explicit paths and no trailers; push after the pre-push scan passes.
- **Order:** the probe fixes the constants first; tests before the code they prove; agents draft both against the
  contract in parallel; the shared API of agent A is installed first because B–F build against it.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the probe test
    `SceneTests/GradientLocksmithLookProbeTests.swift`, `VisualCoreRenderingTests/ShaderBundleTests.swift` (its
    list), both package READMEs, `docs/api/visualcore-public-api.txt`, the stills under
    `docs/apps/gradient-locksmith/stills-lit/`, the pinned look digest, package manifests, documents, runs and
    commits.
  - Agent A: `VisualCoreScenes/VertexCode.swift`, `VisualCoreScenesTests/VertexCodeTests.swift`,
    `VisualCoreRendering/GLSL/vc/code.glsl`, `VisualCoreRenderingTests/VertexCodeParityTests.swift`.
  - Agent B: `ColorAlchemySpires/Scene/SpireBeamShading.swift` and
    `ColorAlchemySpires/Experience/ColorAlchemySpiresShaders.swift` (adoption only).
  - Agent C: `Scene/GradientLocksmithLook.swift`, `Scene/LockPartCodes.swift`, `Scene/LockShading.swift`.
  - Agent D: `SceneTests/GradientLocksmithLookTests.swift`.
  - Agent E: `Experience/GradientLocksmithShaders.swift`, `Experience/GradientLocksmithLitDrawing.swift`.
  - Agent F: `ExperienceTests/GradientLocksmithLookParityTests.swift`,
    `ExperienceTests/GradientLocksmithLitStillTests.swift`.
- **Fixtures:** the R03-G06-03 curriculum (gl-001, gl-021, gl-041, gl-061, gl-081 at their target offsets; all 100
  levels at start and target offsets for the sweeps); fixed parity grids (64 × 64; cell formulas in the tests).
  Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/GradientLocksmith/`.
- **Lessons carried (R03-G05-05):** use the shared `LitProgramUniforms`, `LitDrawingLifecycle`,
  `EffectScene.glowWrapped`, `ParityRun`, `ParityGrid`, `StillProbe`, `HueReading`, `ProjectedCoverage.glowBand` from
  the start; the sheen is weighted (1 − cosθ)^8 (I7); hues in stills are read by chroma angle (I4); the backdrop is a
  keyed part; the canonical encoding carries its constants line; shaders read caps and constants from the look types;
  the ExperiencesRound03 host run is split by `--filter`; packaged games' manifests are rewritten when a hashed file
  changes; test kits in library targets stay behind `#if DEBUG || VISUALCORE_AUTOMATION`.

## Phase 1: Setup

- [X] T-R03G0605-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G06-04
  record (git diff of their sources since 71cada71a is empty); that gate's host, simulator, ci-local and reference
  checks passed; no rerun on an unchanged commit. Re-read research §0. Run `--name baseline`. — Verified 2026-12-05:
  Verified 2026-12-05: run-check baseline exit 0 (git diff 71cada71a of the three packages empty); R03-G06-04 record
  checks reused, no rerun
- [X] T-R03G0605-002 (lead) Probe first: `Packages/ExperiencesRound03/Package.swift` gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics for `GradientLocksmithScene` and its tests
  (plus VisualCoreTestSupport for the tests), VisualCoreEffects (iOS only) for `GradientLocksmithExperience` and its
  tests (plus VisualCoreTestSupport); then `SceneTests/GradientLocksmithLookProbeTests.swift` evaluates the research D2
  formulas directly on the shared functions at the proposed constants over a fixed set of 64 normals facing a fixed view
  and prints `PROBE class-luminance <class> mean=<m> max=<x>` for glass (each of the 12 hues), silver, gold, stem, ring
  (each hue), dim (each hue), belt, hubOpen, hubClosed and the backdrop centre. Accept constants when hubOpen mean >
  ring > glass > silver and gold > backdrop, every non-emissive max ≤ its cap, ring peak sRGB luminance ≥ 0.6 for every
  hue; otherwise adjust only the albedos, cores and caps and rerun. Record the constants in plan §Implementation
  decisions. Run `--name probe` (`swift test --package-path Packages/ExperiencesRound03 --filter
  GradientLocksmithLookProbeTests`). — Verified 2026-12-05: Verified 2026-12-05: run-check probe exit 0 (open hub 1.970;
  ring 0.606-0.695, peak sRGB 0.875-0.915; glass >= 0.113 max 0.25; silver 0.093, gold 0.094; dim max 0.25; belt max
  0.249; backdrop 0.026); constants in plan Implementation decisions

## Phase 2: Foundational (shared VertexCode, adoption, then the look)

- [X] T-R03G0605-003 [P] (agent A) Tests first: `Packages/VisualCore/Tests/VisualCoreScenesTests/VertexCodeTests.swift`
  — `coded` on a 3-run cube copy writes uv.x = code ÷ scale per run and keeps positions, normals, indices and uv.y
  bit-equal; `code(uvx:scale:)` round-trips every code 0 … scale − 1 for scales 8, 16, 64, 256 and returns the same
  code at value ± 0.49 ÷ scale; values below 0 give 0, above (scale − 1) ÷ scale give scale − 1, NaN and ±∞ give 0;
  refusals in order "scale" (1, 257), "count" (a run of 0), "code" (−1, scale), "total" (runs that miss by one), "uvs"
  (a short uv array); `cappedTube` on a `Mesh.tube(path:radius:sides:caps: true)` of 2 and 5 points sets the first
  fan's uv.y to 0 and the second's to 1, leaves rings and every uv.x unchanged and refuses a start past the end
  ("tube"); Color Alchemy Spires' rule: `code(uvx:scale: 8)` equals `Int((uvx · 8).rounded())` clamped for 1,024 grid
  values. Run `--name vc-code`. — Verified 2026-12-05: Verified 2026-12-05: run-check vc-code exit 0 (8 tests)
- [X] T-R03G0605-004 (agent A) `Packages/VisualCore/Sources/VisualCoreScenes/VertexCode.swift` per research D1 and
  contracts/look.md, no new dependency, `///` docs. Expected: T-003 passes (`--name vc-code`). — Verified 2026-12-05:
  Verified 2026-12-05: run-check vc-code exit 0
- [X] T-R03G0605-005 (agent A) `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/code.glsl`
  (`vc_vertexCode`, guard `VC_CODE_GLSL`, no includes) and `Packages/VisualCoreRendering/Tests/
  VisualCoreRenderingTests/VertexCodeParityTests.swift`: a grid of every code of scales 8, 16 and 64 at offsets −0.49,
  0, +0.49 ÷ scale and out-of-range values through `FullScreenShaderScene` (code written as a byte) equals
  `VertexCode.code(uvx:scale:)` exactly, 0 leaked objects, prints `PROBE code-parity <mismatches>`; the lead adds
  `vc/code.glsl` to the `ShaderBundleTests` list. Runs `--name vc-code-27`, `--name vc-code-26`. — Verified 2026-12-05:
  Verified 2026-12-05: run-checks vc-code-27 and vc-code-26 exit 0 (PROBE code-parity 0; ShaderBundleTests list includes
  vc/code.glsl)
- [X] T-R03G0605-006 (agent B, after T-004) Adoption in Color Alchemy Spires: `SpireDiscCodes.code(uvx:)` forwards to
  `VertexCode.code(uvx:scale: 8)`; the disc and tray writes use `VertexCode.value(code:scale: 8)`;
  `SpireBeamShading.coded` uses `VertexCode.cappedTube` for its cap fans (uv.x as before); no other change. Its host
  tests pass unchanged (`--name spires-host`, `--filter ColorAlchemySpiresLookTests`) and its lit still tests on both
  runtimes print the committed SHA-256 for all five stills (`--name spires-27`, `--name spires-26`). Then, in
  `ColorAlchemySpiresShaders.swift`, the spire program's decode becomes `vc_vertexCode(v_uv.x, 8)` (include
  `vc/code.glsl`), kept only if both runtimes print the same five SHA-256 again (`--name spires-27-glsl`, `--name
  spires-26-glsl`); else reverted and the reason recorded in the implementation log. The lead rewrites the Color Alchemy
  Spires package manifest when present and a hashed file changed. — Verified 2026-12-05: 2026-12-05: spires-host exit 0;
  spires-27 five stills equal the committed SHA-256 (CPU adoption); GLSL decode kept: spires-27-glsl and spires-26-glsl
  exit 0, 25 tests each, all five stills equal the committed PNGs on both runtimes (spires-26-glsl covers the CPU
  adoption on 26.5 too); nine fragment pins re-pinned; package manifest rewritten (82 files)
- [X] T-R03G0605-007 (lead) Public API baseline (`check_public_api.py --update` then `check_public_api.py`), VisualCore
  README (§Vertex code) and VisualCoreRendering README (`vc/code.glsl`), `check_documented_api.py` per new source
  directory after C–F install; `--name visualcore-tests` (whole VisualCore suite). — Verified 2026-12-05: 2026-12-05:
  public-api exit 0 (5878 declarations, baseline matches); READMEs in ee3a3ce31; documented-api-scene and
  documented-api-experience exit 0; visualcore-tests exit 0
- [X] T-R03G0605-008 [P] (agent C) `Scene/GradientLocksmithLook.swift`: `LockLookError` (reason code "r3-g06.look":
  `.tier`, `.range(field:value:)` with shared refusals prefixed "light.", "glow.", "backdrop.", `.codes(part:)`),
  `LockLook` (fields and ranges of data-model.md §LockLook: glassRimPower 0.5 … 16, glassRimIntensity 0 … 4, glassTint 0
  … 1, filmThickness 100 … 1,000, filmIndex 1.2 … 2.0, filmStrength 0 … 1, pegCore 0 … 4, hubCore 0 … 4, beltCore 0 … 1,
  pulseLength 0.05 … 1, pulseAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 with pulseAmplitude + rhythmAmplitude ≤ 0.8,
  beatPeriod 60 … 720, backdrop a shared `RadialGradient` with every channel ≤ 0.05, glow a shared `GlowSetting` with
  softStartAbove 0.25, every Double finite), `LockLookTable.standard` (tier table of data-model.md),
  `lines()`/`encoded()` ("gl-look 1", the constants line of `LockShading`, one line per tier, all through
  `LookEncoding`, `LitLight.encodingFields` and `GlowSetting.encodingFields`), `digest`,
  `glowGraph(tier:reduceFlashing:)` (nil at tier 3), `governor(level:budget:)`, `LockPartClass` (glass 0, silver 1, gold
  2, stem 3, ring 4, dim 5, belt 6, hubOpen 7, hubClosed 8). — Verified 2026-12-05: 2026-12-05: installed; host-look
  exit 0 (44 tests in 4 suites)

## Phase 3: US1 — Lit glass rings in a luminous night (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0605-009 [P] [US1] (agent D) `SceneTests/GradientLocksmithLookTests.swift`, twin tests: no NaN for zero
  vectors; glass, silver, gold, stem, dim, belt and hubClosed linear luminance ≤ their caps (≤ 0.25) over a 64 × 64 grid
  of normals, views, hues and beats; ring and hubOpen exceed the glow threshold 0.55 for every hue at a face-on normal;
  a part facing away from the key light is > 0 (ambient); the glass rim is brighter than its face-on centre; at
  filmStrength 0 the glass equals the same formula without the sheen term; backdrop equals `RadialGradient.color(at:)`;
  prints `PROBE twin-order`. — Verified 2026-12-05: 2026-12-05: host-look exit 0; PROBE twin-order printed
- [X] T-R03G0605-010 [US1] (agent C) `Scene/LockShading.swift` per research D2 and data-model.md §LockShading on
  `LitShading`, `SurfaceShading`, `HueWheel.z12`, `TravellingWave` and `RadialGradient`, with the probe's constants
  (T-002), `headHeight` 0.27 and `sheenEdgePower` 8. Expected: T-009 passes (`--name host-look`). — Verified 2026-12-05:
  2026-12-05: installed with the probe constants; T-009 passes in host-look
- [X] T-R03G0605-011 [US1] (agent E) `Experience/GradientLocksmithShaders.swift`: the shared vertex stage
  (`LitProgramUniforms.vertex`), `gl_shade` (GLSL mirror of the twin; includes `vc/lighting.glsl`, `vc/surface.glsl`,
  `vc/hue.glsl`, `vc/wave.glsl`, `vc/code.glsl`, `vc/color.glsl`), `fragment(program:)` with `GL_PROGRAM` 0 wheel, 1
  pins, 2 belt, 3 hub, the backdrop vertex and fragment (`vc/radial.glsl`), fragments pre-expanded against
  `ShaderBundle.visualCoreIncludes`; caps and constants read from `LockShading` (no second copy); `setLookUniforms`. —
  Verified 2026-12-05: 2026-12-05: installed; look-27 exit 0, lit-27-stills and lit-26-stills exit 0 (the programs
  compile and draw on both runtimes)
- [X] T-R03G0605-012 [US1] (agent F) `ExperienceTests/GradientLocksmithLookParityTests.swift`: per class a 64 × 64 grid
  through the shared `ParityRun` (glass for hues 0, 3, 7, 11; silver; gold; stem; ring and dim at hues 0, 4, 8; belt at
  beats 0 and 120; hubOpen; hubClosed; backdrop) equals `LockShading.color` within 2/255, 0 leaks, `PROBE look-parity
  <class> <maxError>`; prints `PROBE look-digest`. Runs `--name look-27`, `--name look-26`. — Verified 2026-12-05:
  2026-12-05: look-27 exit 0 (worst 1 LSB per class), and in lit-27-stills and lit-26-stills (16 tests each)

## Phase 4: US2 — The rings show their hues where they stand (P1)

**Independent test:** block hues and codes against the core on the host; block colours in the stills.

- [X] T-R03G0605-013 [P] [US2] (agent D) Code and hue tests over the 200 curriculum scenes (100 levels × start and
  target offsets) at detail rows 0 … 3 for the five still levels and row 0 for all: every wheel part's coded copy keeps
  positions, normals, indices and uv.y; its decoded codes form S runs of `blockVertices` with codes (j + r_w) mod S + 1
  in sector order followed by code 0 for the handle or teeth (none on wheel 0); every code-p + 1 vertex lies within the
  angular span of spoke p (cross-check, tolerance the block's 0.05 · 2π ÷ S gap); the pins copy decodes to P runs of
  `pegVertices` with codes 1 … P; belt copies have cap fans at uv.y 0 and 1; `wheelHues` equal
  `GradientLocksmithLock.shown(level, offsets:, wheel:, spoke:)` for every (wheel, spoke) and the R03-G06-04 part's
  `hues`; a wheel mesh with one vertex removed throws `.codes(part:)`; prints `PROBE code-sweep scenes=… wheels=…
  vertices=…`. — Verified 2026-12-05: 2026-12-05: host-look exit 0; PROBE code-sweep scenes=200 snapshots=230 wheels=920
  vertices=958106; one-vertex-removed wheel refused after the exact tail count (tailVertices)
- [X] T-R03G0605-014 [US2] (agent C) `Scene/LockPartCodes.swift`: `blockVertices(level:wheel:detail:)`,
  `pegVertices(detail:)`, `coded(_:level:detail:)`, `codedParts(_:level:)`, `wheelScale` 16, `pinScale` 64 per research
  D3 through `VertexCode`. Expected: T-013 passes (`--name host-look`). — Verified 2026-12-05: 2026-12-05: installed;
  tail count exact (handle sphere or S teeth) so a wheel missing a vertex is refused; T-013 passes in host-look

## Phase 5: US3 — Held pins light up, the open lock blazes (P1)

- [X] T-R03G0605-015 [P] [US3] (agent D) State tests over the 200 curriculum scenes: `held[i]` equals `judge(level,
  offsets:).pins[i].holds`, `glow[i]` its `outer`, `dim[i]` (inner + δ_i) mod 12, `packed` the rule of data-model.md
  with 0 beyond P, `open` equals `isOpen`; every pin held and open at every target offsets state; at least one unheld
  pin at the start offsets of some level (counted); the twin's dim peg never exceeds 0.25 and has no emission; prints
  `PROBE states scenes=… unheld=…`. — Verified 2026-12-05: 2026-12-05: host-look exit 0; PROBE states scenes=200
  unheld=411 starts-with-unheld=100
- [X] T-R03G0605-016 [US3] (agent C) `LockPinUniforms(level:offsets:)` in `Scene/LockPartCodes.swift` per research D4.
  Expected: T-015 passes (`--name host-look`). — Verified 2026-12-05: 2026-12-05: installed; T-015 passes in host-look

## Phase 6: US4 — Pulsing belts and a breathing glow, safely (P1)

- [X] T-R03G0605-017 [P] [US4] (agent D) Host tests: every tier's glow graph passes `EffectGraphValidator.validate` at
  1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce Flashing halves intensity and appends the flash
  limit; tier 3 has no graph; the twin's belt gain over one beat period (480) changes by at most
  `TravellingWave.maxStep` per frame at a fixed position and the belt stays ≤ 0.25; at tier 3 there is no travelling
  pulse (equal along the belt at every beat, within core · (1 ± rhythm)). — Verified 2026-12-05: 2026-12-05: host-look
  exit 0 (glow graphs, Reduce Flashing, tier 3, belt step)
- [X] T-R03G0605-018 [US4] (agent E) `Experience/GradientLocksmithLitDrawing.swift`: a `RenderScene` on the shared
  `LitPartDrawing` keyed by `LockLitKey(kind, index)` and `LitDrawingLifecycle`; backdrop quad first (depth writes off,
  centre the projected `boundsCentre`, q by the half-diagonal); program order wheel, pins, belt, hub; snapshots from the
  R03-G06-04 cache at the look's quality tier; coded copies from `LockPartCodes` rebuilt only for parts whose mesh
  changed; uniforms from `LockPinUniforms`; beat as a uniform (`setBeat(_:)`, `setReduceMotion(_:)` holds beat 0);
  `effectScene(...)` through `EffectScene.glowWrapped`; `update(offsets:)`; `fallbackReason` with the Lambert
  `GradientLocksmithGeometryDrawing`; `codeReason` when a part cannot be coded (drawn lit with code 0); seams
  `failSetupForTesting`, `failAfterBuildsForTesting`; memory-warning release. — Verified 2026-12-05: 2026-12-05:
  installed; lit-27-stills and lit-26-stills exit 0 (tier steps, fallback, lifecycle, play untouched)
- [X] T-R03G0605-019 [US4] (agent F) `ExperienceTests/GradientLocksmithLitStillTests.swift`, glow and flash: at 512 ×
  512 px the 4-px band outside the held pegs' rings and the open hub (`ProjectedCoverage.glowBand`) gains ≥ 0.02 from
  the glow and the far backdrop (> 16 px from every part) stays < 0.05 on all 5 levels; over 480 frames at 128 × 128 px
  for the still level with the most belts every 8 × 8 region shows ≤ 3 flashes in any 60-frame window by
  `FlashCounter.mostInWindow`; with Reduce Flashing no `lastError`, the limiter runs and the band gains 0.3 … 0.7 of the
  normal band; with Reduce Motion frames at indices 0 and 137 are byte-equal; probes `glow-band`, `flashes`,
  `reduce-flashing`, `held-beat`. — Verified 2026-12-05: 2026-12-05: lit-27-stills and lit-26-stills exit 0; PROBE
  flashes max=0; reduce-flashing ratio 0.499

## Phase 7: US5 — Adaptive quality, same picture everywhere, real stills (P2)

- [X] T-R03G0605-020 [P] [US5] (agent D) Host tests: look digest equals a pinned constant (while "RECORD", print `PROBE
  look-digest` and fail); `look(tier: 4)` refused; at least 6 invalid settings refused with exact errors (NaN key
  intensity, glass rim power 17, glow intensity 1.6, glow soft start ≤ 0.25, beat period 721, film index 2.1, beltCore
  1.1, backdrop channel 0.06); `governor(level:budget:)` gives levels that are valid tiers and a slow trace from tier 0
  reaches tier 1 at frame 30. — Verified 2026-12-05: 2026-12-05: host-look-pin exit 0; digest pinned c65313322bf4…,
  refusals exact
- [X] T-R03G0605-021 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look-pin`); it must be
  printed equal in look-27 and look-26. — Verified 2026-12-05: 2026-12-05: metalCap 0.07 re-pin 7c78e9c1… after host
  runs (run 1 and host-look-pin2) agree; printed equal in lit-27-stills and lit-26-stills (look parity included); first
  pin c6531332… from host-look and host-look-pin superseded by the metal cap change
- [X] T-R03G0605-022 [US5] (agent F) In the lit still tests: gl-081 at tiers 0 … 3 keeps SC-002's class order; tier 3
  band change < 0.005; tier steps 0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and keep `fallbackReason`
  nil; play fingerprint unchanged after 10 lit frames; a forced program failure gives `fallbackReason` and a non-empty
  Lambert frame; a snapshot whose wheel mesh loses a vertex sets `codeReason`, keeps `fallbackReason` nil and draws a
  non-empty lit frame; `releaseGPU`, a context recreation, a resize to 128 px and back, and the memory warning each
  redraw the first frame; 0 leaked GPU objects; a pin state change alone (start to target offsets of a wheel whose mesh
  does not change) rebuilds no pins mesh; a start-offset still with an unheld pin keeps that peg's masked luminance ≤
  the dim cap (encoded) and its hue the dim hue. — Verified 2026-12-05: 2026-12-05: lit-27c, lit-27-stills,
  lit-26-stills exit 0; gl-081 tiers 0…3 hub > ring > glass > metal > backdrop (metal cap lowered to 0.07 after lit-27b,
  plan implementation log)
- [X] T-R03G0605-023 [US5] (agent F, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `gl-0X1.png` for the
  5 levels (tier 0, target offsets, beat 0, 256 × 256 px), prints `PROBE lit-still <id> sha256=<hex>` through
  `StillProbe` and asserts SC-002's order (class masks from code-split sub-meshes, research D7) and each block's nearest
  wheel colour by `HueReading` (≥ 30 masked pixels); the lead stores them in
  `docs/apps/gradient-locksmith/stills-lit/ios27/` and `.../ios26/` and runs `--name stills-compare -- python3
  scripts/compare_stills.py …` (≤ 2/255 per channel). — Verified 2026-12-05: 2026-12-05: stills written on both runtimes
  (lit-27-stills, lit-26-stills), byte-identical; stills-compare-b exit 0 worst 0/255

## Phase 8: Polish and evidence

- [ ] T-R03G0605-024 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0605-025 Run ci-local split by game: `--name ci-local-a -- swift test --package-path
  Packages/ExperiencesRound03 --filter "HarmonicHelix|RippleClockwork|PrismSymphony"` and `--name ci-local-b` with
  `--filter "HarmonicArchipelago|ColorAlchemySpires|GradientLocksmith"`; the other games' look digest tests pass
  unchanged; record the round03 CI job's duration against its 45-minute limit (R03-G06-04 D12: split it by game when it
  passes 80 %). — Verified 2026-12-05: 2026-12-05: ci-local-a exit 0 (117+171+92+122 tests), ci-local-b exit 0
  (44+150+134+195 tests), the other games' look digests unchanged; round03-host-tests on CI run 47573923455 took 30 min
  58 s of 45 (69 %, below the 80 % split mark)
- [X] T-R03G0605-026 VisualCore changed: run `--name reference-1` and `--name reference-2` (two chunks). — Verified
  2026-12-05: 2026-12-05: reference-1 exit 0 (3/3), reference-2 exit 0 (4/4)
- [X] T-R03G0605-027 Docs: README R03-G06 row, `docs/automatedtesting.md` (shared vertex code, its parity and the
  adoption check), then `--name docs`. — Verified 2026-12-05: 2026-12-05: README R03-G06 row (look and VertexCode),
  docs/automatedtesting.md entry (vertex code, parity, adoption, masks, stills path); docs exit 0 (535 dossiers, 0
  problems)
- [X] T-R03G0605-028 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: 2026-12-05:
  script-tests exit 0, run alone; ledger tree unchanged
- [X] T-R03G0605-029 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then `build_catalog.py
  --check` (last), seal, record. — Verified 2026-12-05: 2026-12-05: converge round 5 appended nothing (rounds 1-4 lifts
  T-030..T-048 done); catalog check exit 0

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0605-001 lighting, shared base | T-002, T-009, T-010, T-011, T-012 |
| FR-R03G0605-002 glass tint, rim, sheen; metal, belt | T-002, T-009, T-010, T-011 |
| FR-R03G0605-003 block hues by part code | T-013, T-014, T-023 |
| FR-R03G0605-004 pin and open state as uniforms | T-015, T-016, T-022 |
| FR-R03G0605-005 ring and hub emission, pulse, beat | T-017, T-018, T-019 |
| FR-R03G0605-006 radial backdrop, shared | T-009, T-018, T-019 |
| FR-R03G0605-007 parity | T-005, T-012 |
| FR-R03G0605-008 shared glow, emissive pass | T-008, T-017, T-018, T-019 |
| FR-R03G0605-009 tiers, governor, digest | T-008, T-020, T-021, T-022 |
| FR-R03G0605-010 truth untouched | T-022 |
| FR-R03G0605-011 GPU ownership, fallback | T-018, T-022 |
| FR-R03G0605-012 refusals, stills, flash counter, shared vertex code and adoption | T-003 … T-007, T-019, T-020, T-023 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0605-001 | T-005, T-012 |
| SC-R03G0605-002 | T-023 |
| SC-R03G0605-003 | T-013 |
| SC-R03G0605-004 | T-009, T-015 |
| SC-R03G0605-005 | T-019, T-022 |
| SC-R03G0605-006 | T-017, T-019 |
| SC-R03G0605-007 | T-003, T-005, T-006, T-007, T-020, T-021, T-022, T-025 |
| SC-R03G0605-008 | T-023, T-024 |

## Dependencies

- T-001 → T-002 (probe, constants) → agent A (T-003 … T-005) → B (T-006) and T-007 → C–F. The shared API blocks every
  story.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-018.
- Polish after all stories.

## Parallel execution

- Agent A first; B after A's file is installed; C, D, E and F draft against the contract at the same time as A and
  are installed after A.
- The lead runs host passes while E's and F's simulator code is installed; iOS 27.2 and 26.5 runs go in parallel.

## Implementation strategy

- **Probe and shared first:** the class constants by probe; the vertex code in VisualCore, proven on the host and both
  simulators, and adopted by Color Alchemy Spires with its stills unchanged.
- **MVP:** US1 + US2 + US3, the lit glass rings, per-block hues and held-or-dim pins.
- **Then:** US4 pulse and safe glow, US5 tiers, determinism and stills.

## Phase 9: Convergence

Round 1 (2026-12-05), round-three copy check: normalised six-line windows of the Gradient Locksmith sources against
the other round-three games found five pieces of logic that this gate copied from Color Alchemy Spires and that
VisualCore should own (CLAUDE.md rule 13; constitution reuse). Each lift keeps both games' pins: look digests, shader
pins (re-pinned only where the generated text moves), Spires stills and Gradient Locksmith stills byte-identical.

- [X] T-R03G0605-030 Lift the light refusal mapping (`LitShadingError` → field "light.keyLight" with the squared length
  or NaN, "light.keyIntensity", "light.ambient" with the first refused channel sky then ground, "light.specularPower",
  "light.specularIntensity") into `VisualCoreShaderSource` as `LitLight.refusal(_:keyLight:ambientSky:ambientGround:) ->
  (field: String, value: Double)` with host tests; both `ColorAlchemySpiresLook.light(...)` and `LockLook.light(...)`
  forward to it per Constitution reuse (contradicts) — Verified 2026-12-05: 2026-12-05: LitLight.refusal in
  VisualCoreShaderSource (LitLightRefusalTests); both looks forward; lifts-host exit 0, look digests unchanged
  (6bb8f349…, 7c78e9c1…)
- [X] T-R03G0605-031 Lift the backdrop channel cap check (the six fields "backdrop.inner.r" … "backdrop.outer.b", first
  channel not ≤ cap) into `VisualCoreParameters` as `RadialGradient.firstChannel(above:)` with host tests; both looks
  forward to it per Constitution reuse (contradicts) — Verified 2026-12-05: 2026-12-05:
  RadialGradient.firstChannel(above:prefix:) (RadialGradientChannelTests); both looks forward; lifts-host exit 0
- [X] T-R03G0605-032 Lift the shading constants enum and its canonical line (`.color` → `LookEncoding.vector`, `.scalar`
  → `LookEncoding.number`, first field "constants") into `VisualCoreMath` as `LookConstant` and
  `LookEncoding.constantsLine(_:)` with host tests; `SpireShading` and `LockShading` use it and both look digests stay
  pinned unchanged per Constitution reuse (contradicts) — Verified 2026-12-05: 2026-12-05: LookConstant and
  LookEncoding.constantsLine (LookConstantTests); SpireShading and LockShading use it; both look digests unchanged on
  host, iOS 27.2 and 26.5 (lifts-host, lifts-27, lifts-26)
- [X] T-R03G0605-033 Lift the backdrop frame (`backdropCentre(_:viewProjection:width:height:)` with the clip w ≤ 1e-9
  fallback, `halfDiagonal(width:height:)`) into `VisualCoreRendering` as `RadialBackdropFrame` and the NDC backdrop quad
  (`Mesh.plane(subdivisions: 1)` scaled to −1 … 1 at z 0) into `VisualCoreScenes` as `Mesh.screenQuad`, with host tests;
  both lit drawings and shader files use them; Spires and Gradient Locksmith lit stills unchanged on both runtimes per
  Constitution reuse (contradicts) — Verified 2026-12-05: 2026-12-05: RadialBackdropFrame (backdrop-frame-27-b,
  backdrop-frame-26-b exit 0) and Mesh.screenQuad (MeshSelectionTests); both drawings and shader files use them;
  lifts-27 and lifts-26 exit 0 with all ten stills equal to the committed SHA-256
- [X] T-R03G0605-034 Lift the still-test helpers `subMesh(_:triangles:)` (index-only copy) and `meanColour(_:_:)`
  (sRGB-decoded mean over a mask) into `VisualCoreTestSupport` (guarded `#if DEBUG || VISUALCORE_AUTOMATION` where it is
  a library target) with host tests; both lit still test files use them per Constitution reuse (contradicts) — Verified
  2026-12-05: 2026-12-05: Mesh.subMesh(triangles:) and ProjectedCoverage.meanColour(rgba:decode:) in VisualCoreScenes
  (MeshSelectionTests; pure, so no Release guard needed); both lit still tests forward; lifts-27, lifts-26 exit 0
- [X] T-R03G0605-035 After T-030 … T-034: API baseline and both READMEs, `check_documented_api.py` for the four game
  directories, `--name visualcore-tests-2`, both games' host look tests, Spires and Gradient Locksmith lit, golden and
  parity tests on both runtimes (stills SHA-256 unchanged), ci-local-a/b, reference-1/2, package manifest of Color
  Alchemy Spires, script tests; then `/speckit-converge` again per plan: verification (partial) — Verified 2026-12-05:
  2026-12-05: public API baseline 5888 (check passes), both READMEs, documented-api PASS for four game directories,
  visualcore-tests-2 exit 0, lifts-host/lifts-27/lifts-26 exit 0, Spires manifest rewritten, ci-local-a-2/b-2,
  reference-1-2/2-2, script-tests-2 exit 0

## Phase 10: Convergence

Round 2 (2026-12-05), copy check repeated after T-030 … T-035 with doc comments excluded: the remaining overlap with
Color Alchemy Spires is look field declarations, imports and three pieces of logic, identical after renaming.

- [X] T-R03G0605-036 Lift the CPU glass terms that `SpireShading` and `LockShading` hold with identical bodies —
  `facing(normal:toViewer:)` (cosθ clamped to 0 … 1, 0 below `LitShading.zeroLengthSquared` or non-finite), `rimTerm`
  (`SurfaceShading.rimEmission`, 0 when refused), `film` (zero when the strength is 0 or `SurfaceShading.thinFilm`
  refuses), `hueColor` (`HueWheel.z12` at the hue reduced into 0 … 11) and `glassTint` (white + (hue colour − white) ·
  share) — into `VisualCoreShaderSource` as `GlassShading` with host tests; both shading twins forward and both look
  digests, twin probes and parity results stay unchanged per Constitution reuse (contradicts) — Verified 2026-12-05:
  2026-12-05: GlassShading + HueWheel.linear(wrapping:); both looks forward; lifts2-host, visualcore-tests-4 exit 0;
  digests unchanged
- [X] T-R03G0605-037 Lift the float-array uniform upload (`setFloatArray`: first min(count, active size) elements
  through `vcglUniform1fv`, skipped when the uniform is absent or not a float) into `VisualCoreRendering` as
  `ShaderProgram.setIfPresent(_:floats:)`; both games' shader files forward per Constitution reuse (contradicts) —
  Verified 2026-12-05: 2026-12-05: ShaderProgram.setIfPresent(_:floats:); both games forward; lifts2-27/26 exit 0,
  stills unchanged
- [X] T-R03G0605-038 Lift the backdrop vertex stage (NDC pass-through of `a_position.xy` at location 0) into
  `VisualCoreRendering` as `RadialBackdropFrame.vertexSource`; both games use it with their backdrop-vertex shader pins
  unchanged (the text is byte-equal) per Constitution reuse (contradicts) — Verified 2026-12-05: 2026-12-05:
  RadialBackdropFrame.vertexSource; backdrop-vertex-27-b2/26-b2 exit 0; pins unchanged
- [X] T-R03G0605-039 After T-036 … T-038: API baseline, READMEs, documented-API checks, `visualcore-tests-3`, both
  games' host look tests, both games' GPU tests on both runtimes (ten stills unchanged), Spires package manifest,
  ci-local-a/b, reference-1/2, script tests; then `/speckit-converge` again per plan: verification (partial) — Verified
  2026-12-05: 2026-12-05: public-api-3, documented-api-3-*, ci-local-a-3/b-3, reference-1-3/2-3, script-tests-3 exit 0;
  Spires manifest written

## Phase 11: Convergence

- [X] T-R03G0605-040 Lift the glass composition both games hold — `tint · albedo · lit + specular + tint · rim + film ·
  (strength · (1 − cosθ)^edgePower)`, luminance-capped — into `GlassShading.colour(...)` (CPU, VisualCoreShaderSource)
  and a bundled `vc/glass.glsl` twin; `SpireShading`, `LockShading` and both shader files use them with look digests and
  the ten stills unchanged (fragment pins re-pinned) per Constitution reuse (contradicts) — Verified 2026-12-05:
  2026-12-05: GlassShading.colour + vc/glass.glsl; glass-parity-27-b/26-b PROBE 0; lifts3-host, lifts3-26, lifts3-27b
  exit 0; stills and golden frames byte-equal, 9 Spires fragment pins re-pinned
- [X] T-R03G0605-041 Lift the backdrop fragment's q (distance to `u_centre` ÷ max(`u_halfDiagonal`, 1e-6)), the
  backdrop-frame uniform writer and the radial-gradient uniform writer (inner, outer, shape) into `RadialBackdropFrame`
  / `vc/radial.glsl`; both games forward with stills unchanged per Constitution reuse (contradicts) — Verified
  2026-12-05: 2026-12-05: RadialBackdropFrame.setFrame/setGradient + vc_radialBackdropQ; backdrop parity PROBE 0 both
  runtimes; stills unchanged
- [X] T-R03G0605-042 Lift `neutral(_:)` (uv.x set to 0, uv.y kept) into `VertexCode.uncoded(_:)`; both lit drawings
  forward per Constitution reuse (contradicts) — Verified 2026-12-05: 2026-12-05: VertexCode.uncoded;
  VertexCodeUncodedTests in visualcore-tests-5 exit 0
- [X] T-R03G0605-043 Lift the "backdrop.<field>" refusal mapping into `RadialGradientError.prefixed(_:)` (as
  `GlowSettingError.prefixed`); both Looks forward per Constitution reuse (contradicts) — Verified 2026-12-05:
  2026-12-05: RadialGradientError.prefixed; RadialGradientPrefixTests in visualcore-tests-5; lifts3-host exit 0
- [X] T-R03G0605-044 Correct both games' `setFloatArray` docs (they now forward to
  `ShaderProgram.setIfPresent(_:floats:)`) per Constitution documentation (partial) — Verified 2026-12-05: 2026-12-05:
  both setFloatArray docs name setIfPresent(_:floats:); documented-api-4-* exit 0
- [X] T-R03G0605-045 After T-040 … T-044: API baseline, READMEs, documented-API checks, VisualCore suite, both games'
  host look tests, GPU tests on both runtimes (ten stills unchanged), package manifests, ci-local-a/b, reference-1/2,
  script tests; then `/speckit-converge` again per plan: verification (partial) — Verified 2026-12-05: 2026-12-05:
  public-api-4, documented-api-4-*, visualcore-tests-5, ci-local-a-4/b-4, reference-1-4/2-4, script-tests-4 exit 0;
  Spires manifest written

## Phase 12: Convergence

- [X] T-R03G0605-046 Lift the program-source construction both shader files hold — the fragment expanded against
  `ShaderBundle.visualCoreIncludes`, the unexpanded text kept when expansion throws — into
  `LitProgramSource.expanded(vertex:fragment:vertexName:fragmentName:)` (VisualCoreRendering); both games' program
  tables use it with every shader pin and still unchanged per Constitution reuse (contradicts) — Verified 2026-12-05:
  2026-12-05: LitProgramSource.expanded/expandIncludes; program-source-27/26 exit 0; lifts4-27/26 exit 0, pins
  unchanged, 31 stills byte-equal per runtime
- [X] T-R03G0605-047 Lift the backdrop's digest fields (inner and outer as vectors, radius and falloff as numbers) into
  `RadialGradient.encodingFields` beside `LitLight.encodingFields`; both look tables use it with their digests unchanged
  per Constitution reuse (contradicts) — Verified 2026-12-05: 2026-12-05: RadialGradient.encodingFields;
  visualcore-tests-6, lifts4-host exit 0, look digests unchanged
- [X] T-R03G0605-048 After T-046 … T-047: API baseline, READMEs, documented-API checks, VisualCore suite, both games'
  host and GPU tests on both runtimes (stills unchanged), package manifests, ci-local-a/b, reference-1/2, script tests;
  then `/speckit-converge` again per plan: verification (partial) — Verified 2026-12-05: 2026-12-05: public-api-5,
  documented-api-5-*, ci-local-a-5/b-5, reference-1-5/2-5, script-tests-5 exit 0; Spires manifest written
