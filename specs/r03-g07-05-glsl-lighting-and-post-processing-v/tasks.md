# Tasks: R03-G07-05 — Bessel Fountain: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment of a run outside run-check, never in
  the argv (no home paths in attestations); every argv path is relative; a repeated run takes a new name.
- **Commits:** commit after each task with explicit paths and no trailers; push after the pre-push scan passes.
- **Order:** the probe fixes the constants first; tests before the code they prove; agents draft both against the
  contract in parallel; the shared API of agent A is installed first because B–F build against it.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the probe test
    `SceneTests/BesselFountainLookProbeTests.swift`, the VisualCore README, `docs/api/visualcore-public-api.txt`, the
    stills under `docs/apps/bessel-fountain/stills-lit/`, the pinned look digest, package manifests, documents, runs
    and commits.
  - Agent A: `Packages/VisualCore/Sources/VisualCoreScenes/MeshHeightRamp.swift`,
    `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshHeightRampTests.swift`.
  - Agent B: `Packages/ExperiencesRound03/RippleClockwork/Scene/ClockRippleSheet.swift` (adoption only).
  - Agent C: `Scene/BesselFountainLook.swift`, `Scene/FountainPartCodes.swift`, `Scene/FountainShading.swift`.
  - Agent D: `SceneTests/BesselFountainLookTests.swift`.
  - Agent E: `Experience/BesselFountainShaders.swift`, `Experience/BesselFountainLitDrawing.swift`.
  - Agent F: `ExperienceTests/BesselFountainLookParityTests.swift`, `ExperienceTests/BesselFountainLitStillTests.swift`.
- **Fixtures:** the R03-G07-03 curriculum (bf-001, bf-021, bf-041, bf-061, bf-081 at their target settings; all 100
  levels at start and target settings for the sweeps); fixed parity grids (64 × 64; cell formulas in the tests).
  Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/BesselFountain/`.
- **Lessons carried (R03-G06-05, R03-G06-06):** use the shared `LitPartDrawing`, `LitProgramSource`,
  `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `EffectScene.glowWrapped`, `GlassShading` and
  `vc/glass.glsl`, `VertexCode` (`coded`, `uncoded`) and `vc/code.glsl`, `RadialBackdropFrame` (centre, vertex source,
  uniform writers), `Mesh.screenQuad`, `Mesh.subMesh(triangles:)`, `ProjectedCoverage.meanColour` and `glowBand`,
  `LitLight.refusal`, `RadialGradient.firstChannel(above:prefix:)`, `RadialGradientError.prefixed`,
  `GlowSettingError.prefixed`, `LookConstant` and `LookEncoding.constantsLine`, `ShaderProgram.setIfPresent(_:floats:)`,
  `ParityRun`, `StillProbe`, `FlashCounter` from the start (no copy of any of them); shaders read caps and constants
  from the look types; the ExperiencesRound03 host run is split by `--filter`; packaged games' manifests are rewritten
  when a hashed file changes; test kits in library targets stay behind `#if DEBUG || VISUALCORE_AUTOMATION`; new
  public declarations update the API baseline before any push.

## Phase 1: Setup

- [X] T-R03G0705-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G07-04
  record (git diff of their sources since 560e243d0 is empty); that gate's host, simulator, ci-local and reference
  checks passed; no rerun on an unchanged commit. Re-read research §0. Run `--name baseline`. — Verified 2026-12-06: 2026-12-06: run-check baseline exit 0 (git diff 560e243d0 of the three packages empty); R03-G07-04 record checks reused, no rerun
- [X] T-R03G0705-002 (lead) Probe first: `Packages/ExperiencesRound03/Package.swift` gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics for `BesselFountainScene` and its tests
  (plus VisualCoreTestSupport for the tests), VisualCoreEffects (iOS only) for `BesselFountainExperience` and its
  tests (plus VisualCoreTestSupport); then `SceneTests/BesselFountainLookProbeTests.swift` evaluates the research D2
  formulas directly on the shared functions at the proposed constants over a fixed set of 64 normals facing a fixed
  view and prints `PROBE class-luminance <class> mean=<m> max=<x>` for water at t = 0, 0.5, 1 (not rising and
  rising), metal, crownPassed, crownDim, lidClear, lidTouched, modeBead, beadPositive, beadNegative, tileUsed,
  tileUnused and the backdrop centre. Accept constants when crownPassed mean > water (rising, t = 1) > beads > metal >
  backdrop; every non-emissive max ≤ its cap (0.25; metal ≤ metalCap); the not-rising water peak at t = 1 with the
  largest ripple and rhythm gain stays below the glow threshold 0.55 and the rising peak exceeds it (research D10);
  crownPassed exceeds 0.55 at a face-on normal; otherwise adjust only albedos, cores, caps, glowBase, glowSpan and
  risingGain and rerun. Record the constants in plan §Implementation decisions. Run `--name probe` (`swift test
  --package-path Packages/ExperiencesRound03 --filter BesselFountainLookProbeTests`). — Verified 2026-12-06: 2026-12-06: run-check probe exit 0 (crown 1.218 > rising water 0.692 > beads 0.146-0.213 > metal 0.052 > backdrop 0.027; caps held; still emission 0.311 < 0.55 < rising 0.576); constants unchanged, plan Implementation decisions Revised 2026-12-06 (T-018 still measures): glowBase 0.15, risingGain 4.0; run-check probe-2 exit 0 (crown 1.218 > rising 1.153; not-rising peak 0.350 < 0.55 < rising 1.037).

## Phase 2: Foundational (shared MeshHeightRamp, adoption, then the look)

- [X] T-R03G0705-003 [P] (agent A) Tests first:
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshHeightRampTests.swift` — `ramped` on a 3 × 3 surface with
  heights −2 … 2 along (0, 0, 1) at plane 0.5, scale 1 writes uv.x = (clamp((z − 0.5) ÷ 1, −1, 1) + 1) ÷ 2 per vertex
  and keeps positions, normals, indices and uv.y bit-equal; along (0, 1, 0) it reads y; scale 0, −1, NaN and +∞ give
  0.5 everywhere; a NaN position gives 0.5, never NaN; values clamp to 0 and 1 beyond ±scale; `ramp(_:plane:scale:)`
  equals each vertex's uv.x; Ripple Clockwork's inline rule (s = amplitude > 0 ? min(max((z − planeZ) ÷ amplitude,
  −1), 1) : 0; uv.x = (s + 1) ÷ 2) equals `ramped(axis: (0, 0, 1))` bit for bit over a 33 × 33 grid of heights with
  amplitudes 0, 0.25, 1.5 and planes −0.3, 0, 0.7. Run `--name vc-ramp`. — Verified 2026-12-06: 2026-12-06: run-check vc-ramp exit 0 (8 tests, incl. bit equality with Ripple Clockwork's inline rule)
- [X] T-R03G0705-004 (agent A) `Packages/VisualCore/Sources/VisualCoreScenes/MeshHeightRamp.swift` per research D1 and
  contracts/look.md, no new dependency, `///` docs. Expected: T-003 passes (`--name vc-ramp`). — Verified 2026-12-06: 2026-12-06: run-check vc-ramp exit 0
- [X] T-R03G0705-005 (agent B, after T-004) Adoption in Ripple Clockwork: `ClockRippleSheet` replaces its inline uv.x
  loop by `MeshHeightRamp.ramped(mesh, axis: Vec3(0, 0, 1), plane: planeZ, scale: amplitude)`; no other change. Its
  host tests pass unchanged (`--name ripple-host`, `--filter "RippleClockworkLookTests|RippleClockworkSceneTests"`,
  scene digests pinned) and its lit still and golden frame tests on both runtimes print the committed SHA-256 for every
  still (`--name ripple-27`, `--name ripple-26`); else the loop stays and the reason is recorded in the implementation
  log. The lead rewrites `docs/apps/ripple-clockwork/package-manifest.json` with `--write` in the same commit when a
  hashed file changed. — Verified 2026-12-06: 2026-12-06: ClockRippleSheet forwards to MeshHeightRamp; ripple-host exit 0 (103 tests, scene digests pinned); ripple-27 and ripple-26 exit 0 (16 tests each), all five lit stills equal the committed SHA-256 on both runtimes; package manifest rewritten (77 files)
- [X] T-R03G0705-006 (lead) Public API baseline (`check_public_api.py --update` then `check_public_api.py`), VisualCore
  README (§Height ramp), `check_documented_api.py` per new or changed source directory after B–F install;
  `--name visualcore-tests` (whole VisualCore suite). — Verified 2026-12-06: check_public_api.py --update (+MeshHeightRamp, ramp, ramped) then run-check api exit 0; VisualCore README §Height ramp; run-checks docs-api-besselfountain-scene, docs-api-besselfountain-experience, docs-api-rippleclockwork-scene exit 0; run-check visualcore-tests exit 0 (12 test runs passed, 0 failed)
- [X] T-R03G0705-007 [P] (agent C) `Scene/BesselFountainLook.swift`: `FountainLookError` (reason code "r3-g07.look":
  `.tier`, `.range(field:value:)` with shared refusals mapped through `LitLight.refusal`, `GlowSettingError.prefixed`,
  `RadialGradientError.prefixed` to "light.", "glow.", "backdrop.", `.codes(part:)`), `FountainLook` (fields and ranges
  of data-model.md §FountainLook: waterTint "each channel 0 … 1", waterRimPower 0.5 … 16, waterRimIntensity 0 … 4,
  glowBase 0 … 1, glowSpan 0 … 2, risingGain 1 … 4, crownCore 0 … 4, lidTint 0 … 1, lidSheen 0 … 1, beadCore and
  pumpCore 0 … 1, rippleLength 0.05 … 1, rippleAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 with rippleAmplitude +
  rhythmAmplitude ≤ 0.8 ("amplitudeSum"), beatPeriod 60 … 720, backdrop a shared `RadialGradient` with every channel
  ≤ 0.05 via `firstChannel(above:prefix:)`, glow a shared `GlowSetting` with softStartAbove 0.25, every Double finite),
  `FountainLookTable.standard` (tier table of the spec's input schema; tier 3: lidSheen 0, rippleAmplitude 0, glow
  nil), `lines()`/`encoded()` ("bf-look 1", the constants line of `FountainShading` through
  `LookEncoding.constantsLine`, one line per tier, all through `LookEncoding`, `LitLight.encodingFields`,
  `GlowSetting.encodingFields` and `RadialGradient.encodingFields`), `digest`, `look(tier:)`,
  `glowGraph(tier:reduceFlashing:)` (nil at tier 3), `governor(level:budget:)`, `FountainPartClass` (research D2) and
  `FountainProgramClass` (rim 0, emitter 1, pump 2, crowns 3, lids 4, sheet 5, backdrop 6). — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.

## Phase 3: US1 — A lit fountain of liquid light in a luminous night (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0705-008 [P] [US1] (agent D) `SceneTests/BesselFountainLookTests.swift`, twin tests: no NaN for zero
  vectors; metal, crownDim, lidClear, lidTouched, every bead class, tileUsed and tileUnused linear luminance ≤ their
  caps (≤ 0.25) over a 64 × 64 grid of normals, views, ramps and beats; crownPassed and rising water at t = 1 exceed
  the glow threshold 0.55 at a face-on normal, not-rising water at t = 1 with the largest ripple gain stays below it;
  a part facing away from the key light is > 0 (ambient); the water rim is brighter than its face-on centre; water is
  monotone in t at a fixed normal, view and ripple gain (US1 AC3); at lidSheen 0 the lid equals the same formula
  without the sheen term; backdrop equals `RadialGradient.color(at:)`; prints `PROBE twin-order`. — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.
- [X] T-R03G0705-009 [US1] (agent C) `Scene/FountainShading.swift` per research D2 and data-model.md §FountainShading
  on `LitShading`, `SurfaceShading`, `GlassShading`, `TravellingWave` and `RadialGradient`, with the probe's constants
  (T-002) as `LookConstant`s, `linear`, `color`, `backdrop(q:look:)`, `ripple(radius:look:beat:)`. Expected: T-008
  passes (`--name host-look`). — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.
- [X] T-R03G0705-010 [US1] (agent E) `Experience/BesselFountainShaders.swift`: the shared vertex stage
  (`LitProgramUniforms.vertex`), `bf_shade` (GLSL mirror of the twin; includes `vc/lighting.glsl`, `vc/surface.glsl`,
  `vc/glass.glsl`, `vc/wave.glsl`, `vc/code.glsl`, `vc/color.glsl`), `fragment(program:)` with `BF_PROGRAM` 0 rim,
  1 emitter, 2 pump, 3 crowns, 4 lids, 5 sheet, the backdrop through `RadialBackdropFrame.vertexSource` and
  `vc/radial.glsl`, fragments pre-expanded against `ShaderBundle.visualCoreIncludes`; caps and constants read from
  `FountainShading` (no second copy); uniforms of plan §Boundary APIs set through `ShaderProgram.setIfPresent`. — Verified 2026-12-06: run-checks lit-27 and lit-26 exit 0 (BesselFountainLookParityTests + BesselFountainLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 8c14a2ef…87cfe on both); shaders build on both runtimes, parity worst 1/255
- [X] T-R03G0705-011 [US1] (agent F) `ExperienceTests/BesselFountainLookParityTests.swift`: per class a 64 × 64 grid
  through the shared `ParityRun` (water at ramps 0, 0.5, 1 and beats 0 and 120, waterRising, metal, crownPassed,
  crownDim, lidClear, lidTouched, modeBead, beadPositive, beadNegative, tileUsed, tileUnused, backdrop) equals
  `FountainShading.color` within 2/255, 0 leaks, `PROBE look-parity <class> <maxError>`; prints `PROBE look-digest`.
  Runs `--name look-27`, `--name look-26`. — Verified 2026-12-06: run-checks lit-27 and lit-26 exit 0 (BesselFountainLookParityTests + BesselFountainLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 8c14a2ef…87cfe on both); per-class parity worst 1/255 (≤ 2/255)

## Phase 4: US2 — The sheet shows the heights and ripples like water (P1)

**Independent test:** ramp and codes against the core on the host; highest versus lowest ring in the stills.

- [X] T-R03G0705-012 [P] [US2] (agent D) Ramp and code tests over the 200 curriculum scenes (100 levels × start and
  target settings) at detail rows 0 … 3 for the five still levels and row 0 for all: the sheet's ramped copy keeps
  positions, normals, indices and uv.y, and its uv.x at the top-surface vertex over ring k equals
  `MeshHeightRamp.ramp(h_k world height, plane: 0, scale: reach(level:))` where h_k = `BesselFountainBasin.heights(
  level, setting:)[k]` (the glow gain at every ring equals the look's gain of the core's height, SC-003); the reach is
  1,024 · P · 2⁻¹² and t stays in 0 … 1; crowns decode to runs c + 1 of exact counts (a ring-0 column and sleeves),
  lids to slab runs s + 1 in `lidSlabs` order, each emitter to 0 (stand), 1 … m, m + 1 … m + |ℓ|, the pump to j + 1;
  every coded vertex of crown c lies at crown c's ring radius band (cross-check); a crowns mesh with one vertex removed
  throws `.codes(part:)`; the twin's ripple crest moves outward between beats b and b + 1 (US2 AC2); prints `PROBE
  code-sweep scenes=… vertices=…`. — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.
- [X] T-R03G0705-013 [US2] (agent C) `Scene/FountainPartCodes.swift`: `reach(level:)`, `rampedSheet(_:level:)`,
  run builders per research D3 from the compiler's own calls and detail row (`crownsRuns`, `lidsRuns`,
  `emitterRuns`, `pumpRuns`), `coded(_:level:detail:)`, `codedParts(_:level:)`, scales 32 and 16 through
  `VertexCode`. Expected: T-012 passes (`--name host-look`). — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.

## Phase 5: US3 — Crowns light up, lids warn, the fountain rises (P1)

- [X] T-R03G0705-014 [P] [US3] (agent D) State tests over the 200 curriculum scenes: `crowns[c]` equals `judge(level,
  setting:).crowns[c].passed`, `lids[s]` is 1 exactly when a lid covered by slab s is in `lidContacts`, `rises` equals
  `judge(...).rises`, `pumpUsed` and per-slot `modes` and `sign` equal the setting; padding 0 beyond the counts; every
  crown passed, no lid touched and rising at every target setting; at least one unpassed crown at some start setting
  (counted) and the number of start settings that touch a lid (counted, may be 0); the twin's crownDim never exceeds
  0.25 and has no emission, lidTouched stays below the soft start; prints `PROBE states scenes=… unpassed=…
  touched=…`. — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.
- [X] T-R03G0705-015 [US3] (agent C) `FountainStateUniforms(level:setting:)` in `Scene/FountainPartCodes.swift` per
  research D4 (crowns 17, lids 8 as `[Float]`). Expected: T-014 passes (`--name host-look`). — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.

## Phase 6: US4 — Rippling water and a breathing glow, safely (P1)

- [X] T-R03G0705-016 [P] [US4] (agent D) Host tests: every tier's glow graph passes `EffectGraphValidator.validate`
  at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce Flashing halves intensity and appends the flash
  limit; tier 3 has no graph; the twin's water gain over one beat period (480) changes by at most
  `TravellingWave.maxStep` per frame at a fixed radius; the ring order of heights survives every beat in the twin
  (pre-mortem); at tier 3 there is no travelling ripple (equal along the radius at every beat, within the rhythm). — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.
- [X] T-R03G0705-017 [US4] (agent E) `Experience/BesselFountainLitDrawing.swift`: a `LitPartRenderScene` on the
  shared `LitPartDrawing` keyed by `FountainLitKey(kind, index)` and `LitDrawingLifecycle`; backdrop quad first
  (depth writes off, centre the projected `boundsCentre` through `RadialBackdropFrame`); program order rim, emitters,
  pump, crowns, lids, sheet; snapshots from the R03-G07-04 cache at the look's quality tier; the sheet's ramped copy
  and coded copies rebuilt only for parts whose mesh changed; uniforms from `FountainStateUniforms`; per-emitter
  uniforms through the `uniforms(key, class, program)` callback; beat as a uniform (`setBeat(_:)`,
  `setReduceMotion(_:)` holds beat 0); `effectScene(...)` through `EffectScene.glowWrapped`; `update(setting:)`;
  `fallbackReason` with the flat `BesselFountainGeometryDrawing`; `codeReason` when a part cannot be coded (drawn lit
  with `VertexCode.uncoded`); test seams of the shared lifecycle; memory-warning release. — Verified 2026-12-06: run-checks lit-27 and lit-26 exit 0 (BesselFountainLookParityTests + BesselFountainLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 8c14a2ef…87cfe on both); lit drawing, fallback, code reason, lifecycle and state-rebuild tests pass
- [X] T-R03G0705-018 [US4] (agent F) `ExperienceTests/BesselFountainLitStillTests.swift`, glow and flash: at 512 × 512
  px the 4-px band outside the sheet's and passed crowns' silhouettes (`ProjectedCoverage.glowBand`) gains ≥ 0.02 from
  the glow and the far backdrop (> 16 px from every part) stays < 0.05 on all 5 levels; over 480 frames at 128 × 128
  px for bf-081 at its target setting every 8 × 8 region shows ≤ 3 flashes in any 60-frame window by
  `FlashCounter.mostInWindow`; with Reduce Flashing no `lastError`, the limiter runs and the band gains 0.3 … 0.7 of
  the normal band; with Reduce Motion frames at indices 0 and 137 are byte-equal; probes `glow-band`, `flashes`,
  `reduce-flashing`, `held-beat`. — Verified 2026-12-06: run-checks lit-27 and lit-26 exit 0 (BesselFountainLookParityTests + BesselFountainLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 8c14a2ef…87cfe on both); band gains 0.048/0.055/0.024/0.027/0.040 at 256 px (band outside the sources' silhouettes, plan §Implementation decisions), far backdrop ≤ 0.016, flashes max 0, Reduce Flashing ratio 0.50

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

- [X] T-R03G0705-019 [P] [US5] (agent D) Host tests: look digest equals a pinned constant (while "RECORD", print `PROBE
  look-digest` and fail); `look(tier: 4)` refused; at least 6 invalid settings refused with exact errors (NaN key
  intensity, waterRimPower 17, glow intensity 1.6, glow soft start ≤ 0.25, beat period 721, risingGain 4.5, beadCore
  1.1, rippleAmplitude 0.5 with rhythmAmplitude 0.31, backdrop channel 0.06); `governor(level:budget:)` gives levels
  that are valid tiers and a slow trace from tier 0 reaches tier 1 at frame 30. — Verified 2026-12-06: run-check host-look-pin exit 0 (BesselFountainLookTests, 28 tests; look digest 2b639650…752a) Re-verified after the glow revision: host-look-pin-2 exit 0, 28 tests, digest 8c14a2ef…87cfe.
- [X] T-R03G0705-020 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look-pin`); it must be
  printed equal in look-27 and look-26. — Verified 2026-12-06: run-check host-look (RECORD, digest 2b639650…752a printed; only the RECORD expectation failed, exit 1) and host-look-pin exit 0 with the same digest pinned, 28 tests Re-pinned after the glow revision: host-look-2 (RECORD, digest 8c14a2ef…87cfe printed, only the RECORD expectation failed) and host-look-pin-2 exit 0 with it pinned.
- [X] T-R03G0705-021 [US5] (agent F) In the lit still tests: bf-081 at tiers 0 … 3 keeps SC-002's class order (passed
  crown > sheet > beads > metal > backdrop) and the sheet's highest ring brighter than its lowest; tier 3 band change
  < 0.005; tier steps 0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and keep `fallbackReason` nil; play
  fingerprint unchanged after 10 lit frames; a forced program failure gives `fallbackReason` and a non-empty flat
  frame; a snapshot whose crowns mesh loses a vertex sets `codeReason`, keeps `fallbackReason` nil and draws a non-empty
  lit frame; `releaseGPU`, a context recreation, a resize to 128 px and back, and the memory warning each redraw the
  first frame; 0 leaked GPU objects; a state change alone (a setting that changes a crown's state without changing the
  crowns or lids meshes) rebuilds no crowns or lids mesh; the first of the five levels whose start setting leaves a
  crown unpassed keeps that crown's masked luminance ≤ the dim cap (encoded); the first curriculum entry whose start
  touches a lid shows that slab amber below the soft start (if none, recorded as twin-only, T-014). — Verified 2026-12-06: run-checks lit-27 and lit-26 exit 0 (BesselFountainLookParityTests + BesselFountainLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 8c14a2ef…87cfe on both); bf-081 tiers 0–3 keep the class order and the ring order on the ripple-held frame, tier 3 band 0; dim crown and touched lid checked
- [X] T-R03G0705-022 [US5] (agent F, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `bf-0X1.png` for
  the 5 levels (tier 0, target settings, beat 0, 256 × 256 px), prints `PROBE lit-still <id> sha256=<hex>` through
  `StillProbe` and asserts SC-002's order (class masks from code-split sub-meshes through `Mesh.subMesh(triangles:)`,
  research D7); the lead stores them in `docs/apps/bessel-fountain/stills-lit/ios27/` and `.../ios26/` and runs
  `--name stills-compare -- python3 scripts/compare_stills.py …` (≤ 2/255 per channel). — Verified 2026-12-06: run-checks lit-27 and lit-26 exit 0 (BesselFountainLookParityTests + BesselFountainLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 8c14a2ef…87cfe on both); the 5 PNGs in docs/apps/bessel-fountain/stills-lit/ios27 and ios26 equal the printed SHA-256; run-check stills-compare exit 0, worst 0/255

## Phase 8: Polish and evidence

- [ ] T-R03G0705-023 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0705-024 Run ci-local by the CI halves: `--name ci-local-a -- swift test --package-path
  Packages/ExperiencesRound03 --filter "BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago"` and
  `--name ci-local-b` with `--filter "HarmonicHelix|PrismSymphony|RippleClockwork"`; the other games' look digest
  tests pass unchanged; record round03-host-tests half a's duration against its 45-minute limit. — Verified 2026-12-06: run-checks ci-local-a exit 0 (8 test runs, 1,184 tests, 0 failures; about 3.2 min locally, about 10 min at CI's 3× against the 45-minute limit of round03-host-tests half a) and ci-local-b exit 0 (6 runs, 761 tests, 0 failures); the other games' look digest tests pass unchanged
- [X] T-R03G0705-025 VisualCore changed: run `--name reference-1` and `--name reference-2` (two chunks). — Verified 2026-12-06: run-checks reference-1 exit 0 (engine xcframework, projectM iOS sim build, clean) and reference-2 exit 0 (ANGLE rendering and projectM reference on iOS 27 and 26)
- [X] T-R03G0705-026 Docs: README R03-G07 row, `docs/automatedtesting.md` (shared height ramp, its adoption check,
  the Bessel Fountain look, masks, stills path), then `--name docs`. — Verified 2026-12-06: README R03-G07 row (R03-G07-05 entry), docs/automatedtesting.md (height ramp, adoption check, look, masks, stills path, still measures); run-check docs exit 0 (545 dossiers, 0 problems)
- [X] T-R03G0705-027 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-06: run-check script-tests exit 0, run alone (ledger tree unchanged)
- [X] T-R03G0705-028 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then `build_catalog.py
  --check` (last), seal, record. — Verified 2026-12-06: converge round 1 appended T-029 (implemented, lit-27-docs-2 exit 0); converge round 2 appended nothing (12 FR, 8 SC, 5 US, 4 plan decisions, constitution I–XIII); catalog check last before seal

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0705-001 lighting, shared base | T-002, T-008, T-009, T-010, T-011 |
| FR-R03G0705-002 water, height glow, metal, glass lids | T-002, T-008, T-009, T-010, T-012, T-013 |
| FR-R03G0705-003 ripple, beat | T-012, T-016, T-017, T-018 |
| FR-R03G0705-004 states as uniforms, crown and slab codes | T-012, T-013, T-014, T-015, T-021 |
| FR-R03G0705-005 crown emission, dim cap, amber lids, rising gain | T-002, T-008, T-014, T-021 |
| FR-R03G0705-006 beads and pump tiles | T-008, T-012, T-013 |
| FR-R03G0705-007 radial backdrop, shared | T-008, T-017, T-018 |
| FR-R03G0705-008 parity | T-011 |
| FR-R03G0705-009 shared glow, emissive pass | T-007, T-016, T-017, T-018 |
| FR-R03G0705-010 tiers, governor, digest | T-007, T-019, T-020, T-021 |
| FR-R03G0705-011 truth untouched, GPU ownership, fallback | T-017, T-021 |
| FR-R03G0705-012 refusals, stills, flash counter, shared height ramp and adoption | T-003 … T-006, T-018, T-019, T-022 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0705-001 | T-011 |
| SC-R03G0705-002 | T-021, T-022 |
| SC-R03G0705-003 | T-012 |
| SC-R03G0705-004 | T-008, T-014 |
| SC-R03G0705-005 | T-018, T-021 |
| SC-R03G0705-006 | T-016, T-018 |
| SC-R03G0705-007 | T-003, T-005, T-006, T-019, T-020, T-021, T-024 |
| SC-R03G0705-008 | T-022, T-023 |

## Dependencies

- T-001 → T-002 (probe, constants) → agent A (T-003, T-004) → B (T-005) and T-006 → C–F installed. The shared API
  blocks every story.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-017.
- Polish after all stories.

## Parallel execution

- Agent A first; B after A's file is installed; C, D, E and F draft against the contract at the same time as A and
  are installed after A.
- The lead runs host passes while E's and F's simulator code is installed; iOS 27.2 and 26.5 runs go in parallel.

## Implementation strategy

- **Probe and shared first:** the class constants by probe; the height ramp in VisualCore, proven on the host, and
  adopted by Ripple Clockwork with its digests and stills unchanged.
- **MVP:** US1 + US2 + US3, the lit liquid sheet with its height glow, gold crowns, amber lids and the rising blaze.
- **Then:** US4 ripple and safe glow, US5 tiers, determinism and stills.

## Phase 9: Convergence

- [X] T-R03G0705-029 Bring the header of `ExperienceTests/BesselFountainLitStillTests.swift` in line with the recorded
  still measures: Reduce Flashing at 256 × 256 (`glowSize`), the ring order read on the ripple-held frame
  (`steadyLook`, rings with ≥ 4 pixels) in the tiersKeepTheClassOrder and litStillsShowTheLook entries, and the
  touched-lid entry's selection (the first start whose touched slabs keep the sheet below the slab top); comments only,
  rerun `--name lit-27-docs` (the still suite on iOS 27.2) per plan §Implementation decisions (partial) — Verified 2026-12-06: header updated (256 px Reduce Flashing, ripple-held ring order, touched-lid selection; comments only); run-check lit-27-docs-2 exit 0 (14 tests, iOS 27.2; lit-27-docs exit 0 before the final rewrap)
