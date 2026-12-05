# Tasks: R03-G05-05 — Color Alchemy Spires: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment of a run outside run-check, never in
  the argv (no home paths in attestations); every argv path is relative; a repeated run takes a new name.
- **Commits:** commit after each task with explicit paths and no trailers; push after the pre-push scan passes.
- **Order:** the probe fixes the constants first; tests before the code they prove; agents draft both against the
  contract in parallel; the shared API of agents A and B is installed first because C–F build against it.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the probe test
    `SceneTests/ColorAlchemySpiresLookProbeTests.swift`, `VisualCoreRenderingTests/ShaderBundleTests.swift` (its
    list), both package READMEs, `docs/api/visualcore-public-api.txt`, the stills under
    `docs/apps/color-alchemy-spires/stills-lit/`, the pinned look digest, package manifests, documents, runs and
    commits.
  - Agent A: `VisualCoreParameters/RadialGradient.swift`, `VisualCoreParametersTests/RadialGradientTests.swift`,
    `VisualCoreRendering/GLSL/vc/radial.glsl`, `VisualCoreRenderingTests/RadialParityTests.swift`.
  - Agent B: `VisualCoreTestSupport/FlashCounter.swift`, `VisualCoreTestSupportTests/FlashCounterTests.swift`, and
    the four adopters `PrismSymphonyLitStillTests.swift`, `RippleClockworkLitStillTests.swift`,
    `HarmonicHelixLitStillTests.swift`, `HarmonicArchipelagoLitStillTests.swift` (forwards only).
  - Agent C: `Scene/ColorAlchemySpiresLook.swift`, `Scene/SpireBeamShading.swift`, `Scene/SpireShading.swift`.
  - Agent D: `SceneTests/ColorAlchemySpiresLookTests.swift`.
  - Agent E: `Experience/ColorAlchemySpiresShaders.swift`, `Experience/ColorAlchemySpiresLitDrawing.swift`.
  - Agent F: `ExperienceTests/ColorAlchemySpiresLookParityTests.swift`,
    `ExperienceTests/ColorAlchemySpiresLitStillTests.swift`.
- **Fixtures:** the R03-G05-03 curriculum (cas-001, cas-021, cas-041, cas-061, cas-081 at their target stacks; all
  100 levels at start and target stacks for the sweeps); fixed parity grids (64 × 64; cell formulas in the tests).
  Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/ColorAlchemySpires/`.
- **Lessons carried:** the look's canonical encoding carries its constants line from the start; shaders read caps and
  constants from the look types (one owner per value); a pass-through graph comes from
  `EffectGraphDescription.passThrough`; the whole ExperiencesRound03 host run is split by `--filter` (537 s at
  R03-G05-04); packaged adopters' manifests are rewritten when a hashed file changes.

## Phase 1: Setup

- [X] T-R03G0505-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G05-04
  record (git diff of their sources since 7bdd47bd5 is empty); that gate's host, simulator, ci-local and reference
  checks passed; no rerun on an unchanged commit. Re-read research §0. Run `--name baseline`. — Verified 2026-12-05:
  run-check baseline exit 0 (git diff 7bdd47bd5 of the three packages empty); R03-G05-04 record checks reused, no rerun
- [X] T-R03G0505-002 (lead) Probe first: `Packages/ExperiencesRound03/Package.swift` gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics for `ColorAlchemySpiresScene` and its tests
  (plus VisualCoreTestSupport for the tests), VisualCoreEffects (iOS only) for `ColorAlchemySpiresExperience` and its
  tests (plus VisualCoreTestSupport); then `SceneTests/ColorAlchemySpiresLookProbeTests.swift` evaluates the research D3
  formulas directly on the shared functions (`LitShading`, `SurfaceShading`, `HueWheel.z12`, `TravellingWave`) at the
  proposed constants over a fixed set of 64 normals facing a fixed view, and prints `PROBE class-luminance <class>
  mean=<m> max=<x>` for stone, glass (each of the 12 hues), tip, rock, held beam (each hue), dim beam (each hue) and the
  backdrop centre. Accept constants when held beam mean > glass > stone > rock > backdrop, every non-emissive max ≤ its
  cap, held beam peak sRGB luminance ≥ 0.6 for every hue; otherwise adjust only the albedos and caps and rerun. Record
  the constants in plan §Implementation decisions. Run `--name probe` (`swift test --package-path
  Packages/ExperiencesRound03 --filter ColorAlchemySpiresLookProbeTests`). — Verified 2026-12-05: run-check probe exit 0
  (held beam mean 0.689-0.791, peak sRGB 0.859-0.905; glass 0.144-0.148 max 0.25; stone 0.097; rock 0.040; backdrop
  0.024); constants in plan Implementation decisions

## Phase 2: Foundational (shared VisualCore pieces, then the look)

- [X] T-R03G0505-003 [P] (agent A) Tests first: `Packages/VisualCore/Tests/VisualCoreParametersTests/
  RadialGradientTests.swift` — `color(at:)` equals mix(inner, outer, clamp(q ÷ radius, 0, 1)^falloff) on a 16 × 16
  grid within 1e-12; q = 0 gives inner, q ≥ radius gives outer; non-finite q counts as 0; the result is monotone in q
  per channel when outer ≤ inner; the init refuses NaN, negative and > 1 channels, radius ≤ 0 and falloff ≤ 0 with
  `.range(field:value:)` naming the first refused field in the order inner r g b, outer r g b, radius, falloff;
  `uniforms` carry the Float values. — Verified 2026-12-05: run-check vc-radial exit 0 (6 tests)
- [X] T-R03G0505-004 (agent A) `Packages/VisualCore/Sources/VisualCoreParameters/RadialGradient.swift` per research D1
  and contracts/look.md, no new dependency, `///` docs. Expected: T-003 passes (`--name vc-radial`). — Verified
  2026-12-05: run-check vc-radial exit 0
- [X] T-R03G0505-005 (agent A) `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/radial.glsl`
  (`vc_radialGradient`, guard `VC_RADIAL_GLSL`, no includes) and `Packages/VisualCoreRendering/Tests/
  VisualCoreRenderingTests/RadialParityTests.swift`: a 64 × 64 grid of (q 0 … 1.5, falloff 0.25 … 4) through
  `FullScreenShaderScene` equals `RadialGradient.color(at:)` within 2/255 per channel (inner and outer chosen so all
  channels use the range), 0 leaked objects, prints `PROBE radial-parity <maxError>`; the lead adds `vc/radial.glsl` to
  the `ShaderBundleTests` list. Runs `--name vc-radial-27`, `--name vc-radial-26`. — Verified 2026-12-05: run-checks
  vc-radial-27-r2 and vc-radial-26-r2 exit 0 (PROBE radial-parity 1; ShaderBundleTests list includes vc/radial.glsl)
- [X] T-R03G0505-006 [P] (agent B) Tests first: `Packages/VisualCore/Tests/VisualCoreTestSupportTests/
  FlashCounterTests.swift` — `flashes` gives 0 for a constant series, 0 for one swing, 1 for an up-down pair below 0.8,
  0 when the darker end is ≥ 0.8, 0 for swings below 0.1, and the counts of the four copies on 6 literal series
  (literals in the test); `mostInWindow` of a 120-value series with 4 flashes in its first 60 and 1 in its last 60 is 4
  and of a short series equals `flashes`; `regionMeans` of a 16 × 16 image with region 8 gives 4 means in row-major
  order; `linearLuminance` of (255, 255, 255) is 1 and of (0, 0, 0) is 0. — Verified 2026-12-05: run-check vc-flash-r2
  exit 0 (12 tests, incl. public decodeTable)
- [X] T-R03G0505-007 (agent B) `Packages/VisualCore/Sources/VisualCoreTestSupport/FlashCounter.swift` per research D2
  ("two counted swings are one flash, the result counted / 2"; defaults swing 0.1, darker 0.8, window 60), `///` docs.
  Expected: T-006 passes (`--name vc-flash`). — Verified 2026-12-05: run-check vc-flash-r2 exit 0; decodeTable made
  public for HarmonicArchipelagoInputTests (I2)
- [X] T-R03G0505-008 (agent B) Adoption: in the lit still tests of Prism Symphony, Ripple Clockwork, Harmonic Helix and
  Harmonic Archipelago, `flashCount`, `worstWindow` (Harmonic Archipelago), `appendRegionMeans` and `luminance` become
  one-line forwards to `FlashCounter` (no other change); the lead rewrites the four adopters' package manifests (each
  hashes its LitStillTests file; analysis A4). Runs `--name adopters-27` (the four `…LitStillTests` classes on iOS 27.2;
  split by two classes if it nears 540 s): the flash probes print the same counts as at their records. — Verified
  2026-12-05: run-checks adopters-27-a-r2, adopters-27-b (flash probes equal the records: ps max 0, rc max 1 region 42,
  hh max 1 region 213, ha max 0) and adopters-27-input exit 0; four manifests rewritten
- [X] T-R03G0505-009 (lead) Public API baseline (`check_public_api.py --update` then `check_public_api.py`), VisualCore
  README (§Radial gradient, §Flash counter) and VisualCoreRendering README (`vc/radial.glsl`), `check_documented_api.py`
  per new source directory after C–F install; `--name visualcore-tests` (whole VisualCore suite). — Verified 2026-12-05:
  check_public_api.py PASS (baseline +RadialGradient, FlashCounter, decodeTable); READMEs updated; run-checks
  visualcore-tests and documented-api exit 0
- [X] T-R03G0505-010 [P] (agent C) `Scene/ColorAlchemySpiresLook.swift`: `SpireLookError` (reason code "r3-g05.look":
  `.tier`, `.range(field:value:)` with shared refusals prefixed "light.", "glow.", "backdrop.", `.codes(part:)`),
  `SpireLook` (fields and ranges of data-model.md §SpireLook: glassRimPower 0.5 … 16, glassRimIntensity 0 … 4, glassTint
  0 … 1, filmThickness 100 … 1,000, filmIndex 1.2 … 2.0, filmStrength 0 … 1, beamCore 0 … 4, pulseLength 0.05 … 1,
  pulseAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 with pulseAmplitude + rhythmAmplitude ≤ 0.8, beatPeriod 60 … 720,
  backdrop a shared `RadialGradient` with every channel ≤ 0.05, glow a shared `GlowSetting` with softStartAbove 0.25,
  every Double finite), `SpireLookTable.standard` (tier table of data-model.md), `lines()`/`encoded()` ("cas-look 1",
  the constants line of `SpireShading`, one line per tier, all through `LookEncoding`), `digest`,
  `glowGraph(tier:reduceFlashing:)` (nil at tier 3), `governor(level:budget:)`, `SpirePartClass` (stone 0, glass 1, tip
  2, rock 3, beam 4, emitter 5, receiver 6). — Verified 2026-12-05: run-checks host-look and host-look-pin exit 0 (28
  tests)

## Phase 3: US1 — Lit glass spires in a luminous night (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0505-011 [P] [US1] (agent D) `SceneTests/ColorAlchemySpiresLookTests.swift`, twin tests: no NaN for zero
  vectors; stone, glass, tip, rock, dim beam, dim emitter and dim receiver linear luminance ≤ their caps (≤ 0.25) over a
  32 × 32 angle grid on every tier (specular, rim and sheen included); held beam peak sRGB luminance at tier 0 ≥ 0.6 for
  every hue at a pulse crest; glass rim (normal ⟂ view) brighter than its face-on centre; back-facing light still gives
  ambient > 0; outputs in 0 … 1; the backdrop equals `RadialGradient.color(at:)` and stays below 0.05 luminance for
  every q. — Verified 2026-12-05: run-check host-look-pin exit 0 (PROBE look-twin worst=0.0, look-peak 0.891)
- [X] T-R03G0505-012 [US1] (agent C) `Scene/SpireShading.swift` per research D3 and data-model.md §SpireShading on
  `LitShading`, `SurfaceShading`, `HueWheel.z12`, `TravellingWave` and `RadialGradient`, with the probe's constants
  (T-002). Expected: T-011 passes (`--name host-look`). — Verified 2026-12-05: run-check host-look-pin exit 0
- [X] T-R03G0505-013 [US1] (agent E) `Experience/ColorAlchemySpiresShaders.swift`: shared vertex stage (world position,
  normal, uv), `cas_shade` (GLSL mirror of the twin; includes `vc/lighting.glsl`, `vc/surface.glsl`, `vc/hue.glsl`,
  `vc/wave.glsl`, `vc/color.glsl`), `fragment(program:)` with `CAS_PROGRAM` 0 spire, 1 rock, 2 beam, the backdrop vertex
  and fragment (`vc/radial.glsl`), fragments pre-expanded against `ShaderBundle.visualCoreIncludes`; caps and constants
  read from `SpireShading` (no second copy). — Verified 2026-12-05: run-checks look-27-r2 and look-26 exit 0 (28 cases,
  max 1/255)
- [X] T-R03G0505-014 [US1] (agent F) `ExperienceTests/ColorAlchemySpiresLookParityTests.swift`: per class a 64 × 64
  grid through `FullScreenShaderScene` (stone; glass for kinds with turns 1, 4, 7, 11; tip; rock; beam held and dim
  at hues 0, 3, 6, 9 and beats 0, 120; emitter; receiver; backdrop) equals `SpireShading.color` within 2/255, 0
  leaks, `PROBE look-parity <class> <maxError>`; prints `PROBE look-digest`. Runs `--name look-27`,
  `--name look-26`. — Verified 2026-12-05: run-checks look-27-r2 and look-26 exit 0, 0 leaks, look-digest equal

## Phase 4: US2 — The beams show their hue transforms (P1)

**Independent test:** segment hues against the field on the host; segment colours in the stills.

- [X] T-R03G0505-015 [P] [US2] (agent D) Segment tests: over the 200 curriculum scenes (100 levels × start and target
  stacks) every beam's `SpireBeamUniforms` hues equal [source] + `trace` padded with the last to 7, its target equals
  the level's, its cells equal the line length, and the hues equal the R03-G05-04 beam part's `hues`; every beam copy
  keeps positions, normals, indices and the tube's uv.y, has uv.x 0 / 0.5 / 1 on tube / emitter / receiver vertices and
  cap fans at uv.y 0 and 1; `segment(arc:cells:)` of every tube vertex equals its ring's span (ring i → segment min(i,
  n): ring 0 is the emitter end, ring i ≥ 1 sits at a cell centre and takes the later segment); a beam mesh with a wrong
  vertex count throws `.codes(part:)`; disc codes: every plinth, fixed and tray vertex gets the code of research D4
  (base 0, disc i of kind k → k + 1, tip 7, tray pad 0, tray disc of slot k → k + 1), codes counted per part equal the
  disc vertex counts, a moved vertex throws `.codes(part:)`; prints `PROBE segment-sweep scenes=… beams=… vertices=…`. —
  Verified 2026-12-05: run-check host-look-pin exit 0 (PROBE segment-sweep scenes=200 beams=982; strict codes I3)
- [X] T-R03G0505-016 [US2] (agent C) `Scene/SpireBeamShading.swift`: `SpireBeamShading.segment(arc:cells:)` and
  `coded(_:cells:sides:)` per research D5 ("s · (n + 0.5) < 0.75 − 1e-4"), `SpireDiscCodes.coded(_: level:stacks:)` and
  `code(uvx:)` per research D4 ("y within 0.08 + 1e-9 of 0.20 + 0.20 i"). Expected: T-015 passes (`--name host-look`). —
  Verified 2026-12-05: run-check host-look-pin exit 0; per-part SpireDiscCodes.codedMesh shared with the drawing

## Phase 5: US3 — Solved beams glow, unsolved ones stay dim (P1)

- [X] T-R03G0505-017 [P] [US3] (agent D) State tests over the 200 curriculum scenes: `held[b]` equals `beamHolds(level,
  beam: b, stacks:)`; `allHeld` at every target stacks state; at least one unheld beam at the start stacks of some level
  (counted); the twin's dim beam never exceeds 0.25 and has no gain term; prints `PROBE states scenes=… unheld=…`. —
  Verified 2026-12-05: run-check host-look-pin exit 0 (PROBE states scenes=200 unheld=337)
- [X] T-R03G0505-018 [US3] (agent C) `SpireBeamUniforms(level:stacks:)` in `Scene/SpireBeamShading.swift` per
  research D6. Expected: T-017 passes (`--name host-look`). — Verified 2026-12-05: run-check host-look-pin exit 0

## Phase 6: US4 — Pulsing beams and a breathing glow, safely (P1)

- [X] T-R03G0505-019 [P] [US4] (agent D) Host tests: every tier's glow graph passes `EffectGraphValidator.validate` at
  1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce Flashing halves intensity and appends the flash
  limit; tier 3 has no graph; the twin's held beam gain over one beat period (480) changes by at most
  `TravellingWave.maxStep` per frame at a fixed position; at tier 3 there is no travelling pulse (the gain is equal
  along the beam at every beat and stays within core · (1 ± rhythm), the tier keeping its rhythm 0.08; research I5). —
  Verified 2026-12-05: run-check host-look-pin exit 0 (PROBE pulse-bound tier0-max-step=0.00628; tier-3 wording I5)
- [X] T-R03G0505-020 [US4] (agent E) `Experience/ColorAlchemySpiresLitDrawing.swift`: a `RenderScene` on the shared
  `LitPartDrawing` keyed by `SpireLitKey(kind, index)`; backdrop quad first (depth writes off, centre the projected
  bounds centre, q by the half-diagonal); program order spire, rock, beam; snapshots from a `SpireSceneCache` at the
  look's quality tier; coded copies from `SpireDiscCodes` and `SpireBeamShading` rebuilt only for parts whose mesh
  changed; beam uniforms from `SpireBeamUniforms`; beat as a uniform (`setBeat(_:)`, `setReduceMotion(_:)` holds beat
  0); `effectScene(...)` with the tier's graph, `bypassEffects` without glow using `EffectGraphDescription.passThrough`;
  `update(stacks:)`; `fallbackReason` with the Lambert `ColorAlchemySpiresGeometryDrawing` on a build or draw failure;
  `codeReason` when a part cannot be coded (that part drawn lit with code 0); seams `failSetupForTesting`,
  `failAfterBuildsForTesting`; memory-warning release. — Verified 2026-12-05: run-checks lit-27-r2, lit-27-stills and
  lit-26 exit 0 (backdrop as a keyed part, I4)
- [X] T-R03G0505-021 [US4] (agent F) `ExperienceTests/ColorAlchemySpiresLitStillTests.swift`, glow and flash: at 1,290 ×
  1,290 px the 4-px band outside the held beams' silhouettes (`ProjectedCoverage`) gains ≥ 0.02 from the glow and the
  far backdrop (> 16 px from every part) stays < 0.05 on all 5 levels; over 480 frames at 128 × 128 px for cas-081 every
  8 × 8 region shows ≤ 3 flashes in any 60-frame window by `FlashCounter.mostInWindow`; cas-081 with Reduce Flashing has
  no `lastError`, runs the limiter and gains 0.3 … 0.7 of the normal band; with Reduce Motion frames at indices 0 and
  137 are byte-equal; probes `glow-band`, `flashes`, `reduce-flashing`, `held-beat`. — Verified 2026-12-05: run-checks
  lit-27-r2 and lit-26 exit 0 (glow-band gain 0.029-0.032, far 0.014; flashes max 0; reduce-flashing ratio 0.500;
  held-beat equal)

## Phase 7: US5 — Adaptive quality, same picture everywhere, real stills (P2)

- [X] T-R03G0505-022 [P] [US5] (agent D) Host tests: look digest equals a pinned constant (while "RECORD", print `PROBE
  look-digest` and fail); `look(tier: 4)` refused; at least 6 invalid settings refused with exact errors (NaN key
  intensity, glass rim power 17, glow intensity 1.6, glow soft start ≤ 0.25, beat period 721, pulse + rhythm 0.85, film
  index 2.1, backdrop channel 0.06); `governor(level:budget:)` gives levels that are valid tiers and a slow trace from
  tier 0 reaches tier 1 at frame 30. — Verified 2026-12-05: run-check host-look exit 1 only on RECORD (digest printed),
  host-look-pin exit 0
- [X] T-R03G0505-023 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look-pin`); it must be
  printed equal in look-27 and look-26. — Verified 2026-12-05: digest c35ac820…1d75 printed equal in host-look,
  look-27-r2 and look-26; pinned, host-look-pin exit 0
- [X] T-R03G0505-024 [US5] (agent F) In the lit still tests: cas-081 at tiers 0 … 3 keeps SC-002's class order; tier 3
  band change < 0.005; tier steps 0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and keep `fallbackReason`
  nil; play fingerprint unchanged after 10 lit frames; a forced program failure gives `fallbackReason` and a non-empty
  Lambert frame; a snapshot whose plinth mesh is replaced by a shifted one sets `codeReason`, keeps `fallbackReason` nil
  and draws a non-empty lit frame; `releaseGPU`, a context recreation, a resize to 128 px and back, and the memory
  warning each redraw the first frame; 0 leaked GPU objects; a beam state change alone rebuilds nothing. — Verified
  2026-12-05: run-checks lit-27-r2 and lit-26 exit 0 (tier steps bounded-releases=1; code reason, fallback, lifecycle,
  state rebuilds changed=2)
- [X] T-R03G0505-025 [US5] (agent F, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `cas-0X1.png` for
  the 5 levels (tier 0, target stacks, beat 0, 512 × 512 px), prints `PROBE lit-still <id> sha256=<hex>` and asserts
  SC-002's order (class masks from code-split sub-meshes, research D9) and each held segment's nearest wheel colour (≥
  30 masked pixels); the lead stores them in `docs/apps/color-alchemy-spires/stills-lit/ios27/` and `.../ios26/` and
  runs `--name stills-compare -- python3 scripts/compare_stills.py …` (≤ 2/255 per channel). — Verified 2026-12-05:
  run-checks lit-27-stills and lit-26 exit 0, stills in docs/apps/color-alchemy-spires/stills-lit, stills-compare exit 0
  (0/255 over 5; 55 segments, margin 0.23 rad, I4)

## Phase 8: Polish and evidence

- [ ] T-R03G0505-026 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0505-027 Run ci-local split by game: `--name ci-local-a -- swift test --package-path
  Packages/ExperiencesRound03 --filter ColorAlchemySpires` and `--name ci-local-b` with the other games' filter; Prism
  Symphony's, Ripple Clockwork's and Harmonic Archipelago's look digest tests pass unchanged. — Verified 2026-12-05:
  run-checks ci-local-a (183 tests) and ci-local-b exit 0; the other games' look digest tests pass unchanged
- [X] T-R03G0505-028 VisualCore changed: run `--name reference-1` and `--name reference-2` (two chunks). — Verified
  2026-12-05: run-checks reference-1 (3/3) and reference-2 (4/4) exit 0
- [X] T-R03G0505-029 Docs: README R03-G05 row, `docs/automatedtesting.md` (radial gradient parity, shared flash counter,
  codes in uv.x), then `--name docs`. — Verified 2026-12-05: README R03-G05 row carries R03-G05-05; testing doc
  R03-G05-05 entry with the round-1 lessons; run-check docs-c1 exit 0
- [X] T-R03G0505-030 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: run-check
  script-tests exit 0 (ledger tree unchanged)
- [X] T-R03G0505-031 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then `build_catalog.py
  --check` (last), seal, record. — Verified 2026-12-05: converge round 1 appended T-032…T-044 and round 2 T-045…T-047
  (all done); round 3 found 0 gaps (FR-001…012, SC-001…008, D1–D10, I1–I7 against source and logs); catalog check, seal
  and record follow

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0505-001 lighting, shared base | T-002, T-011, T-012, T-013, T-014 |
| FR-R03G0505-002 glass tint, rim, sheen; stone, rock, tip | T-002, T-011, T-012, T-013 |
| FR-R03G0505-003 segment hues | T-015, T-016, T-025 |
| FR-R03G0505-004 beam state as uniforms | T-017, T-018, T-024 |
| FR-R03G0505-005 held emission, pulse, beat | T-019, T-020, T-021 |
| FR-R03G0505-006 radial backdrop, shared | T-003, T-004, T-005, T-011, T-021 |
| FR-R03G0505-007 parity | T-005, T-014 |
| FR-R03G0505-008 shared glow, emissive pass | T-010, T-019, T-020, T-021 |
| FR-R03G0505-009 tiers, governor, digest | T-010, T-022, T-023, T-024 |
| FR-R03G0505-010 truth untouched | T-024 |
| FR-R03G0505-011 GPU ownership, fallback | T-020, T-024 |
| FR-R03G0505-012 refusals, stills, flash counter and adoption | T-006, T-007, T-008, T-022, T-025 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0505-001 | T-005, T-014 |
| SC-R03G0505-002 | T-025 |
| SC-R03G0505-003 | T-015 |
| SC-R03G0505-004 | T-011, T-017 |
| SC-R03G0505-005 | T-021, T-024 |
| SC-R03G0505-006 | T-019, T-021 |
| SC-R03G0505-007 | T-003, T-006, T-008, T-009, T-022, T-023, T-024, T-027 |
| SC-R03G0505-008 | T-025, T-026 |

## Dependencies

- T-001 → T-002 (probe, constants) → agents A, B (T-003 … T-008) → T-009 → C–F. The shared API blocks every story.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-020.
- Polish after all stories.

## Parallel execution

- Agents A and B at the same time (disjoint files); C, D, E and F draft against the contract at the same time and
  are installed after A and B.
- The lead runs host passes while E's and F's simulator code is installed; iOS 27.2 and 26.5 runs go in parallel.

## Implementation strategy

- **Probe and shared first:** the class constants by probe; the radial gradient and the flash counter in VisualCore,
  proven on the host and both simulators, and adopted by the four earlier games.
- **MVP:** US1 + US2 + US3, the lit glass, per-segment hues and held-or-dim beams.
- **Then:** US4 pulse and safe glow, US5 tiers, determinism and stills.

## Phase 9: Convergence

- [X] T-R03G0505-032 CRITICAL: lift the effect-scene glow wiring into VisualCoreEffects (`EffectScene.glowGraph(_:
  reduceFlashing:)` = the glow's graph or the pass-through, `EffectScene.glowWrapped(content:glow:reduceFlashing:)`,
  `EffectScene.applyGlow(_:reduceFlashing:)` assigning the graph only when it changes, bypass without glow, limiter off;
  `///` docs, tests, API baseline, README) and adopt it in the lit drawings of Color Alchemy Spires, Harmonic
  Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix, removing the five copies of `graph(look:)`,
  `effectScene` tails and `apply`; every look digest, golden frame and lit still unchanged per CLAUDE.md rule 13
  (contradicts). Runs `--name lift-glow-host`, `--name lift-glow-27`. — Verified 2026-12-05: run-checks lift-shared-27
  (EffectSceneGlowTests 3) and lift-drawing-27c (Fault, GoldenFrame, Guide, Presenter of HA, PS, RC; CAS stills) exit 0
  apart from the known memory/presenter .readback mix; lift-memory-27 and lift-parity-27 (HH presenter alone) exit 0; HH
  keeps its own glow wiring (HelixGlow, research note in its header)
- [X] T-R03G0505-033 CRITICAL: lift the lit-program uniforms into VisualCoreRendering (`LitProgramUniforms`: the shared
  lit vertex stage, the `LitLight` uniform declarations, `setLight(_:_:)`, `setCamera(_:mvp:eye:)` and
  `camera(_:width:height:)` returning view-projection, mvp floats and eye) and adopt it in the shaders and drawings of
  the five games; every expanded shader source byte-identical (shader pins unchanged) per CLAUDE.md rule 13
  (contradicts). Runs `--name lift-uniforms-27`, `--name lift-uniforms-pins`. — Verified 2026-12-05: run-checks
  lift-shared-27 (LitProgramUniformsTests 3) exit 0; golden-frame shader pins of HA, PS, RC unchanged in
  lift-drawing-27c; CAS/HA/PS/RC parity PROBE lines byte-equal to earlier evidence in lift-parity-27
- [X] T-R03G0505-034 CRITICAL: lift the lit drawing lifecycle (setup with memory-warning start, render with the Lambert
  fallback on a sync or draw error, teardown, start of the fallback) into a shared VisualCoreRendering helper and adopt
  it in Color Alchemy Spires, Harmonic Archipelago and Prism Symphony (the three `LitPartDrawing` users); their
  fallback, lifecycle and memory tests unchanged per CLAUDE.md rule 13 (contradicts). Runs `--name lift-life-27`. —
  Verified 2026-12-05: run-checks lift-life-rendering-27 (LitDrawingLifecycleTests, LitPartDrawingTests,
  MemoryWarningObserverTests) and lift-memory-27 (four memory suites alone) exit 0; CAS/HA/PS fault and still suites
  pass in lift-drawing-27c
- [X] T-R03G0505-035 CRITICAL: lift the parity harness: Color Alchemy Spires' parity test uses the shared `ParityScene`,
  `ParityGrid.normal/toViewer/worstError/covers` (its copies removed); new `ParityGrid.expectedTable`,
  `ParityGrid.glslCellPreamble(grid:)` (VisualCoreTestSupport) and a multi-grid draw with the leak check
  (VisualCoreRendering) adopted by the five look parity tests and the two input tests that repeat the preamble; every
  `PROBE look-parity` value unchanged per CLAUDE.md rule 13 (contradicts). Runs `--name lift-parity-27`. — Verified
  2026-12-05: run-checks lift-parity-host (ParityTablesTests, ParityGeometryTests), lift-parity-rendering-27
  (ParityRunTests 5) and lift-parity-27 (five look parity suites, RC/HH input, HH golden) exit 0; every PROBE line
  byte-equal to earlier evidence, only the three new CAS lines added
- [X] T-R03G0505-036 CRITICAL: lift the lit still helpers: `ProjectedCoverage.depth(_:)`, `exclusive(depth:erode:)`,
  `background(margin:)` and a glow-band statistic (band gain, far backdrop) in VisualCoreScenes; a still probe writer
  (PNG, `PROBE lit-still <id> sha256=`, write under `VC_WRITE_STILLS` via `RegressionFixtures.stillsFolder`), a lit
  pixel count and a leak-counting host destroy; `LitPartDrawing.expectedBuilds(...)` for the retire bound; adopted by
  the lit still tests of the five games with every probe and still hash unchanged per CLAUDE.md rule 13 (contradicts).
  Runs `--name lift-stills-27`. — Verified 2026-12-05: run-checks lift-stills-host (CoverageLayersTests),
  lift-stills-rendering-27 (StillProbeTests) and lift-stills-27 (HA, PS, RC, HH lit stills) exit 0; all 149 PROBE lines
  byte-equal to earlier evidence; CAS in lit-27-c2
- [X] T-R03G0505-037 CRITICAL: lift the look-encoding and refusal pieces: `LitLight.encodingFields`,
  `GlowSetting.encodingFields(_:)` and a glow-refusal prefix (`glow.<field>`), and the light-plane test helpers
  (`perpendicular(to:)`, `inPlane(_:_:angle:)`, grid angle) in VisualCoreTestSupport; adopted by the five looks and look
  tests with every look digest and refusal unchanged per CLAUDE.md rule 13 (contradicts). Runs `--name lift-look-host`.
  — Verified 2026-12-05: run-checks lift-look-vc-host (encoding and LightPlane suites) and lift-look-host-c (five look
  suites) exit 0; HA, PS, RC, HH digests unchanged; CAS digest re-pinned only for I7
- [X] T-R03G0505-038 Prove on the GPU that glass of disc code k + 1 is tinted with the turn of tray kind k: in the lit
  stills each glass kind's code-split mask reads (by chroma angle) nearest to `SpireShading.glassTint` of its own turn
  among the 12 per FR-R03G0505-002 (partial). Runs with `--name lit-27-c1`. — Verified 2026-12-05: first run lit-27-c1
  failed (sheen read orange at tier 0); research I7 sheen edge power 8; run-checks lit-27-c2 and lit-26-c2 exit 0, every
  kind reads its turn at tiers 0 and 3 (margin >= 0.13 rad)
- [X] T-R03G0505-039 Prove the emitter shows the source hue and the receiver the target hue on the GPU (sphere masks by
  uv.x flag, nearest wheel hue) per FR-R03G0505-003 (partial). Runs with `--name lit-27-c1`. — Verified 2026-12-05:
  run-checks lit-27-c1, lit-27-c2 and lit-26-c2: PROBE lit-ends checked 28 spheres, margin >= 0.23 rad
- [X] T-R03G0505-040 Add a start-stack lit still with an unheld beam: its masked luminance stays ≤ the dim cap (encoded)
  and its 4-px band gains < 0.005 from the glow per US3 and SC-R03G0505-004 (partial). Runs with `--name lit-27-c1`. —
  Verified 2026-12-05: run-checks lit-27-c2 and lit-26-c2: PROBE lit-dim-beam luminance under the encoded cap, band gain
  0
- [X] T-R03G0505-041 Release the glow and scene targets of the effect scene on a memory warning (shared `EffectScene`,
  adopted by every lit game) and test that no effect target survives the warning per FR-R03G0505-011 (partial). Runs
  `--name memory-27`. — Verified 2026-12-05: run-check memory-27 (EffectSceneMemoryTests 2 with the bypass and observer
  suites) exit 0
- [X] T-R03G0505-042 Add parity grids for `cas_segment` over (arc, cells) against `SpireBeamShading.segment`, for the
  uv.x code decode against `SpireDiscCodes.code(uvx:)`, and a tier-3 glass grid (film off) per FR-R03G0505-007 and
  research D5 (partial). Runs `--name look-27-c1`, `--name look-26-c1`. — Verified 2026-12-05: run-checks lift-parity-27
  and look-26-c1: PROBE look-parity segment 0, code 0, glass-tier3 1
- [X] T-R03G0505-043 Test `apply` and the `sceneReason` refusal of the lit drawing, or remove what stays untested
  (public `camera`, `setReduceFlashing`), and remove the needless `try`s in the lit still tests per contracts/look.md
  (unrequested). Runs with `--name lit-27-c1`. — Verified 2026-12-05: run-checks lit-27-c2 and lit-26-c2: PROBE
  lit-apply, lit-scene-reason and lit-camera; needless try removed in CAS and HA
- [X] T-R03G0505-044 Record in the implementation log and align spec/plan wording: the backdrop centre is the projected
  bounds centre of the composition (tray included), and the amplitude-sum rule is implied by the two ranges (kept as a
  guard) per FR-R03G0505-006 and data-model.md (contradicts). Runs `--name docs`. — Verified 2026-12-05: spec
  FR-R03G0505-006 names the bounds centre, data model calls the amplitude-sum rule implied, research I6; run-check
  docs-c1 exit 0

## Phase 10: Convergence

- [X] T-R03G0505-045 CRITICAL: lift the lit still tests' HSV `hue(_:)`, `hueDistance(_:_:)` and sRGB `encode(_:)` copies
  of Prism Symphony, Ripple Clockwork and Harmonic Helix into VisualCoreTestSupport (`encode` forwarding to
  `LitShading.encode` where equal) and adopt them with every `PROBE lit-hue`/`lit-still` line unchanged per Constitution
  / CLAUDE.md rule 13 (contradicts). Runs `--name lift-hue-host`, `--name lift-hue-27`. — Verified 2026-12-05:
  HueReading (VisualCoreTestSupport) adopted by the PS, RC and HH lit still tests (encode kept: LitShading.encode maps
  NaN to 0); run-checks lift-hue-host (4 tests, bit-equal to the copies) and lift-hue-27 exit 0; all 164 PROBE lines
  byte-equal to earlier evidence
- [X] T-R03G0505-046 CRITICAL: adopt `ParityRun.draw`, `ParityGrid.expectedTable` and `ParityGrid.worstError` in the
  Ripple Clockwork and Harmonic Helix input tests' highlight parity (keeping the `u_highlight` binding and the
  `highlightBound` check) with every `PROBE input-highlight-parity` line unchanged per rule 13 and T-R03G0505-035
  (contradicts). Runs `--name lift-highlight-27`. — Verified 2026-12-05: RC and HH input tests draw their highlight
  parity through ParityScene and ParityRun.draw with ParityGrid.expectedTable, covers and worstError; run-check
  lift-hue-27 (both input suites) exit 0 with PROBE input-highlight-parity byte-equal
- [X] T-R03G0505-047 Document the round-1 shared API (`LitProgramUniforms`, `LitCameraFrame`, `LitDrawingLifecycle`, the
  `EffectScene` glow wiring and `releaseTargets`, `LitLight.encodingFields`, `GlowSetting.encodingFields`,
  `GlowSettingError.prefixed`, `LightPlane`, the `ParityGrid` tables, `ParityRun`, `StillProbe`, the coverage layers)
  and `SpireShading.sheenEdgePower` in contracts/look.md per the contract (partial). Runs `--name docs-c2`. — Verified
  2026-12-05: contracts/look.md lists the round-1 and round-2 shared API and sheenEdgePower; run-checks docs-c2 and
  docs-c3 exit 0
