# Tasks: R03-G04-05 — Harmonic Archipelago: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment of a run outside run-check, never in
  the argv (no home paths in attestations); every argv path is relative.
- **Commits:** commit after each task with explicit paths and no trailers; push after the pre-push scan passes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel; the shared API of
  agents A and B is installed first because C–F build against it.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `VisualCoreRenderingTests/ShaderBundleTests.swift`
    (its list), both package READMEs, `docs/api/visualcore-public-api.txt`, the stills under
    `docs/apps/harmonic-archipelago/stills-lit/`, the pinned look digest, documents, runs and commits.
  - Agent A: `VisualCoreMath/LookEncoding.swift`, `VisualCoreMathTests/LookEncodingTests.swift`.
  - Agent B: `VisualCoreParameters/TravellingWave.swift`, `VisualCoreParametersTests/TravellingWaveTests.swift`,
    `VisualCoreRendering/GLSL/vc/wave.glsl`, `VisualCoreRenderingTests/WaveParityTests.swift`.
  - Agent C: `Scene/HarmonicArchipelagoLook.swift`, `Scene/ArchipelagoInterference.swift`,
    `Scene/ArchipelagoShading.swift`.
  - Agent D: `SceneTests/HarmonicArchipelagoLookTests.swift`.
  - Agent E: `Experience/HarmonicArchipelagoShaders.swift`, `Experience/HarmonicArchipelagoLitDrawing.swift`.
  - Agent F: `ExperienceTests/HarmonicArchipelagoLookParityTests.swift`,
    `ExperienceTests/HarmonicArchipelagoLitStillTests.swift`.
- **Fixtures:** the R03-G04-03 curriculum (ha-001, ha-021, ha-041, ha-061, ha-081 at their target setting; all 100
  levels at start and target for the sweeps; the 20 band-5 levels for the seven-tick sweep); fixed parity grids
  (64 × 64; cell formulas in the tests). Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicArchipelago/`.
- **Lessons carried:** the look's canonical encoding carries its constants line from the start; shaders read caps
  and constants from the look types (one owner per value); a pass-through graph comes from
  `EffectGraphDescription.passThrough`; the whole ExperiencesRound03 host run is split by `--filter` (R03-G04-04 I7).

## Phase 1: Setup

- [X] T-R03G0405-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G04-04
  record (git diff of their sources since 3cbc7a1ba is empty); that gate's host, simulator, ci-local and reference
  checks passed; no rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-04: run-check baseline exit 0 (git diff 3cbc7a1ba..HEAD of the three packages' trees empty); R03-G04-04 record checks reused, no rerun

## Phase 2: Foundational (shared VisualCore pieces, then the look)

- [X] T-R03G0405-002 [P] (agent A) Tests first: `Packages/VisualCore/Tests/VisualCoreMathTests/LookEncodingTests.swift`
  — `number` equals `String(format: "%.17g")` on a fixed set (0, −0, 1, 0.1, 1e-300, 1e300, π, −2.5, 0.55); "nan",
  "inf", "-inf" for non-finite values; every finite output parses back to the same Double; `vector` joins three
  numbers by one space; `line(["a", "b"])` is "a b\n"; `digest([])` is the SHA-256 of the empty string; `digest` of
  two lines equals `StableHash.sha256Hex` of their concatenated UTF-8; 64 lowercase hex characters. — Verified 2026-12-04: run-check vc-encoding exit 0, LookEncodingTests 8/8 (Swift Testing, as the target's other suites)
- [X] T-R03G0405-003 (agent A) `Packages/VisualCore/Sources/VisualCoreMath/LookEncoding.swift` per research D1 and
  contracts/look.md, `///` docs. Expected: T-002 passes (`--name vc-encoding`). — Verified 2026-12-04: run-check vc-encoding exit 0
- [X] T-R03G0405-004 [P] (agent B) Tests first: `Packages/VisualCore/Tests/VisualCoreParametersTests/
  TravellingWaveTests.swift` — `gain` equals the formula (core · (1 + wave · sin(2π fract(x ÷ length − b ÷ P)) +
  rhythm · sin(2π b ÷ P))) on a 16 × 16 grid of (position, beat) within 1e-12; beat −1 equals beat P − 1; beat P
  equals beat 0; non-finite position counts as 0; period 0, length 0 and non-finite inputs return `core`; consecutive
  beats differ by at most `maxStep` at a fixed position (implement-log I1); equal to Prism Symphony's
  documented `voiceGain` values at 4 literal points (literals in the test, no dependency on Prism's targets). — Verified 2026-12-04: run-check vc-wave exit 0, TravellingWaveTests 6/6
- [X] T-R03G0405-005 (agent B) `Packages/VisualCore/Sources/VisualCoreParameters/TravellingWave.swift` per research
  D2, no new dependency, `///` docs. Expected: T-004 passes (`--name vc-wave`). — Verified 2026-12-04: run-check vc-wave exit 0
- [X] T-R03G0405-006 (agent B) `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/wave.glsl`
  (`vc_travellingGain`, guard `VC_WAVE_GLSL`, no includes, phase reduced with `fract` before `sin`) and
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/WaveParityTests.swift`: a 64 × 64 grid of (position,
  beat) through `FullScreenShaderScene` (gain ÷ 4 written to a channel) equals `TravellingWave.gain` ÷ 4 within
  2/255, 0 leaked objects, prints `PROBE wave-parity <maxError>`; the lead adds `vc/wave.glsl` to the
  `ShaderBundleTests` list. Runs `--name vc-wave-27`, `--name vc-wave-26`. — Verified 2026-12-04: vc-wave-27 and vc-wave-26 exit 0 (WaveParityTests 2/2, ShaderBundleTests 4/4 with vc/wave.glsl listed)
- [X] T-R03G0405-007 (lead) Public API baseline (`check_public_api.py --update` then `check_public_api.py`),
  VisualCore README (§Look encoding, §Travelling wave) and VisualCoreRendering README (`vc/wave.glsl`),
  `check_documented_api.py` on the new sources after C–F install; `--name visualcore-tests` (whole VisualCore suite). — Verified 2026-12-04: check_public_api PASS (5114 declarations), READMEs updated, run-check documented-api exit 0, visualcore-tests exit 0
- [X] T-R03G0405-008 (lead) `Packages/ExperiencesRound03/Package.swift`: add VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics to `HarmonicArchipelagoScene` (and its
  tests); VisualCoreEffects (iOS only) to `HarmonicArchipelagoExperience` and its tests. Expected:
  `swift build --build-tests`. — Verified 2026-12-04: run-check build-tests exit 0 (swift build --build-tests, ExperiencesRound03)
- [X] T-R03G0405-009 [P] (agent C) `Scene/HarmonicArchipelagoLook.swift`: `ArchipelagoLookError` (reason code
  "r3-g04.look": `.tier`, `.range(field:value:)` with glow fields prefixed "glow.", `.beatPeriod`,
  `.light(LitShadingError)`, `.interference(bridge:)`), `ArchipelagoLook` (fields and ranges of data-model.md
  §ArchipelagoLook: rimPower 0.5 … 16, rimIntensity 0 … 4, membraneCore 0 … 4, interference 0 … 1, stormRim 0 … 1,
  shimmerLength 0.05 … 1, shimmerAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 with shimmerAmplitude + rhythmAmplitude
  ≤ 0.8, beatPeriod 70 … 700 and a multiple of 7, glow a shared `GlowSetting` with softStartAbove 0.26, every Double
  finite; `tick(beat:)` = 7 · (beat mod P) ÷ P), `ArchipelagoLookTable.standard` (tier table of data-model.md),
  `encoded()` ("ha-look 1", the constants line: caps 0.26 / 0.25 / 0.20, ghost colour, albedos, rock shade, storm rim
  colour, then one line per tier, all through `LookEncoding`), `digest`, `glowGraph(tier:reduceFlashing:)` (nil at
  tier 3), `governor(level:budget:)`, `ArchipelagoPartClass` (island 0, membrane 1, stone 2, storm 3; `init(kind:)`)
  and `extension ArchipelagoColorRole { public var linear: SIMD3<Double> }` with the R03-G04-04 values. — Verified 2026-12-04: host-look-3 exit 0 (24/24 HarmonicArchipelagoLookTests), constants line recorded as implement-log I4

## Phase 3: US1 — Lit islands and luminous membranes (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0405-010 [P] [US1] (agent D) `SceneTests/HarmonicArchipelagoLookTests.swift`, twin tests: no NaN for
  zero vectors; ghost membrane and stone linear luminance ≤ 0.25, island ≤ 0.26, storm ≤ 0.20 over a 32 × 32 angle
  grid on every tier (specular included); held membrane peak sRGB luminance at tier 0 ≥ 0.6 at a shimmer crest with
  v = 1; storm rim (normal ⟂ view) brighter than its face-on centre; crown brighter than rock under the same normal;
  back-facing light still gives ambient > 0; outputs in 0 … 1; `ArchipelagoColorRole.linear` values pinned. — Verified 2026-12-04: host-look-3 exit 0 (twin caps, crest, rim, crown-over-rock, ambient, roles; PROBE look-monotone runs=864)
- [X] T-R03G0405-011 [US1] (agent C) `Scene/ArchipelagoShading.swift` per research D4 and data-model.md
  §ArchipelagoShading on `LitShading`, `SurfaceShading` and `TravellingWave`; constants tuned so T-010 holds and
  recorded in plan §Implementation decisions. Expected: T-010 passes (`--name host-look`). — Verified 2026-12-04: host-look-3 exit 0; constants in plan §Implementation decisions, island formula implement-log I2
- [X] T-R03G0405-012 [US1] (agent E) `Experience/HarmonicArchipelagoShaders.swift`: shared vertex stage (world
  position, normal, uv), `ha_shade` (GLSL mirror of the twin; includes `vc/lighting.glsl`, `vc/surface.glsl`,
  `vc/wave.glsl`, `vc/color.glsl`), `fragment(partClass:)` with `HA_CLASS` 0 … 3, fragments pre-expanded against
  `ShaderBundle.visualCoreIncludes`; caps and constants read from `ArchipelagoShading` (no second copy). — Verified 2026-12-04: look-27-r2 and look-26-r2 exit 0 (every class parity 0/255 against the twin; constants interpolated from ArchipelagoShading)
- [X] T-R03G0405-013 [US1] (agent F) `ExperienceTests/HarmonicArchipelagoLookParityTests.swift`: per class a 64 × 64
  grid through `FullScreenShaderScene` (island rock and crown; membrane held at v = −1, 0, 1 and beats 0, 60, and
  ghost; stone; storm) equals `ArchipelagoShading.color` within 2/255, 0 leaks, `PROBE look-parity <class>
  <maxError>`; also `ArchipelagoColorRole.linear` equals `HarmonicArchipelagoGeometryDrawing.color(_:)` for every
  role; prints `PROBE look-digest`. Runs `--name look-27`, `--name look-26`. — Verified 2026-12-04: look-27-r2 and look-26-r2 exit 0 (PROBE look-parity max 0 for all 11 cases, look-digest 59fa8eed…)

## Phase 4: US2 — The membrane shows its interference (P1)

**Independent test:** interference values against the field on the host; crest and trough thirds in the stills.

- [X] T-R03G0405-014 [P] [US2] (agent D) Interference tests: over the 200 curriculum scenes (100 levels × start and
  target, tick 0) and all 7 ticks of the 20 band-5 levels, `lifts` equals samples[k].z − the field's rounded chord z
  exactly, is 0 at both anchors, and `values` equals lift ÷ scale clamped within 1e-12; `scale` ≥ 4,096 and equals
  the maximum |lift| over bridges and ticks when that is larger; every coloured membrane vertex has uv.x = (value +
  1) ÷ 2 of its ring (body ring index ÷ (sides + 1), caps their end ring) and keeps uv.y, positions, normals and
  indices; a membrane mesh with a wrong vertex count throws `.interference(bridge:)`; island copies flag exactly
  the vertices above anchor y + 0.02 (their count equals the island mesh's vertex count minus the
  rock revolution's, A2); the twin
  is monotone in v for fixed normal, view and beat. — Verified 2026-12-04: host-look-3 exit 0 (PROBE interference-sweep scenes=200 lifts=19400 vertices=213200 crowns=99324)
- [X] T-R03G0405-015 [US2] (agent C) `Scene/ArchipelagoInterference.swift`: `lifts`, `scale`, `values`, `membrane`,
  `island`, `colored` per research D5, D6 ("lift_k = samples[k].z − roundedQuotient(p.z · (M − k) + q.z · k, M)",
  "at least 4,096"). Expected: T-014 passes (`--name host-look`). — Verified 2026-12-04: host-look-3 exit 0; strip layout and mesh+bridge overload implement-log I3

## Phase 5: US3 — Held walkways glow, unsafe ones are ghosts (P1)

- [X] T-R03G0405-016 [P] [US3] (agent D) State tests over the 200 curriculum scenes: `held[b]` equals
  `bridgeHolds(b)` ∧ every `clearanceHolds` pair containing b; `allHeld` at every target setting; at least one
  ghost at the start setting of some level (counted); a level with one bridge needs no pair. — Verified 2026-12-04: host-look-3 exit 0 (PROBE states scenes=200 ghosts=276 single-bridge-scenes=40)
- [X] T-R03G0405-017 [US3] (agent C) `ArchipelagoMembraneStates` in `Scene/ArchipelagoInterference.swift` per
  research D7. Expected: T-016 passes (`--name host-look`). — Verified 2026-12-04: host-look-3 exit 0 (ArchipelagoMembraneStates per research D7)

## Phase 6: US4 — Swaying membranes and a breathing glow, safely (P1)

- [X] T-R03G0405-018 [P] [US4] (agent D) Host tests: every tier's glow graph passes `EffectGraphValidator.validate`
  at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce Flashing halves intensity and appends the flash
  limit; tier 3 has no graph; `tick(beat:)` steps 0 … 6 once every 60 beats at P = 420 and is 0 at beat 0 and 419 →
  6; the twin's held-membrane gain over one beat period changes by at most `TravellingWave.maxStep` per frame. — Verified 2026-12-04: host-look-3 exit 0 (glow graphs validated, flash limit, tick steps, maxStep bound)
- [X] T-R03G0405-019 [US4] (agent E) `Experience/HarmonicArchipelagoLitDrawing.swift`: a `RenderScene` on the shared
  `LitPartDrawing` keyed by `ArchipelagoLitKey`; class order island, stone, storm, membrane; snapshots from an
  `ArchipelagoSceneCache` at `look.tick(beat:)` and the look's quality tier (the cache picks the detail tier, A1);
  coloured meshes from
  `ArchipelagoInterference.colored` cached per tick for the current setting (≤ 7); membrane states and beat as
  uniforms (`setBeat(_:)`, `setReduceMotion(_:)` holds beat 0); `effectScene(...)` with the tier's graph,
  `bypassEffects` without glow using `EffectGraphDescription.passThrough`; `update(settings:)` recomputes states and
  scale; `fallbackReason` with the unlit `HarmonicArchipelagoGeometryDrawing` on a build or draw failure;
  `interferenceReason` when a membrane cannot be coloured (that membrane drawn lit with uv.x 0.5); seams
  `failSetupForTesting`, `failAfterBuildsForTesting`; memory-warning release. — Verified 2026-12-04: lit-27-r4 and lit-26 exit 0 (13/13 HarmonicArchipelagoLitStillTests: tier steps, fallback, interference reason, lifecycle, rebuilds)
- [X] T-R03G0405-020 [US4] (agent F) `ExperienceTests/HarmonicArchipelagoLitStillTests.swift`, glow and flash: at
  1,290 × 1,290 px the 4-px band outside the held membranes' silhouettes (`ProjectedCoverage`) gains ≥ 0.02 from the
  glow and the far background (> 16 px from every part) stays < 0.05 on all 5 levels; over 420 frames at 128 × 128 px
  for ha-081 every 8 × 8 region shows ≤ 3 flashes in any 60-frame window; ha-081 with Reduce Flashing has no
  `lastError`, runs the limiter and gains 0.3 … 0.7 of the normal band; with Reduce Motion frames at indices 0 and 137
  are byte-equal; probes `glow-band`, `flashes`, `reduce-flashing`, `held-beat`. — Verified 2026-12-04: lit-27-r4 and lit-26 exit 0 (glow-band gain 0.026–0.086 ≥ 0.02, background 0, flashes max 0, reduce-flashing ratio 0.500, held-beat equal)

## Phase 7: US5 — Adaptive quality, same picture everywhere, real stills (P2)

- [X] T-R03G0405-021 [P] [US5] (agent D) Host tests: look digest equals a pinned constant (while "RECORD", print
  `PROBE look-digest` and fail); `look(tier: 4)` refused; at least 6 invalid settings refused with exact errors (NaN
  key intensity, rim power 17, glow intensity 1.6, glow soft start ≤ 0.26, beat period 421, shimmer + rhythm 0.85,
  interference 1.1); `governor(level:budget:)` gives levels that are valid tiers and a slow trace from tier 0 reaches
  tier 1 at frame 30. — Verified 2026-12-04: host-look-pin exit 0 (digest pinned, refusals, governor)
- [X] T-R03G0405-022 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look-pin`); it must be
  printed equal in look-27 and look-26. — Verified 2026-12-04: host-look-r3 and host-look-pin-2 agree on 59fa8eed9d77422fd858cf9a5eb3aae7e676097e1a420f676344bfbdf80d60ef, printed equal in look-27-r2 and look-26-r2 (implement-log I4, I6)
- [X] T-R03G0405-023 [US5] (agent F) In the lit still tests: ha-081 at tiers 0 … 3 keeps SC-002's class order; tier 3
  band change < 0.005; tier steps 0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and keep
  `fallbackReason` nil; play fingerprint unchanged after 10 lit frames; a forced program failure gives
  `fallbackReason` and a non-empty unlit frame; a snapshot whose membrane mesh is replaced by a wrong one sets
  `interferenceReason`, keeps `fallbackReason` nil and draws a non-empty lit frame; `releaseGPU`, a context
  recreation, a resize to 128 px and back, and the memory warning each redraw the first frame; 0 leaked GPU objects;
  a state change rebuilds nothing; a tick step rebuilds only membranes. — Verified 2026-12-04: lit-27-r4 and lit-26 exit 0 (class order on tiers 0 … 3, tier steps, play fingerprint, fallback, lifecycle, 0 leaks)
- [X] T-R03G0405-024 [US5] (agent F, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `ha-0X1.png` for
  the 5 levels (tier 0, target setting, beat 0, 512 × 512 px), prints `PROBE lit-still <id> sha256=<hex>` and asserts
  SC-002's order and crest/trough thirds; the lead stores them in `docs/apps/harmonic-archipelago/stills-lit/ios27/`
  and `.../ios26/` and runs `--name stills-compare -- python3 scripts/compare_stills.py …` (≤ 2/255 per channel). — Verified 2026-12-04: lit-27-r4 and lit-26 exit 0, stills in docs/apps/harmonic-archipelago/stills-lit/ios27 and ios26, stills-compare exit 0 (0/255 over 5 stills); amendments implement-log I6, I7

## Phase 8: Polish and evidence

- [ ] T-R03G0405-025 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0405-026 Run ci-local split by target: `--name ci-local-a -- swift test --package-path
  Packages/ExperiencesRound03 --filter HarmonicArchipelago` and `--name ci-local-b` with the other targets' filter;
  Prism Symphony's and Ripple Clockwork's look digest tests pass unchanged. — Verified 2026-12-04: ci-local-a exit 0 (HarmonicArchipelago 39 + 128 tests) and ci-local-b exit 0 (Harmonic Helix, Prism Symphony, Ripple Clockwork; Prism look digest 8cf1e420… unchanged)
- [X] T-R03G0405-027 VisualCore changed: run `--name reference-1` and `--name reference-2` (two chunks). — Verified 2026-12-04: reference-1 exit 0 and reference-2 exit 0 (4/4 steps)
- [X] T-R03G0405-028 Docs: README R03-G04 row, `docs/automatedtesting.md` (look encoding, wave parity, interference
  in uv.x), then `--name docs`. — Verified 2026-12-04: README R03-G04 row and docs/automatedtesting.md updated, run-check docs exit 0 (515 dossiers, 0 problems)
- [X] T-R03G0405-029 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: run-check script-tests exit 0 (ledger tree unchanged)
- [X] T-R03G0405-030 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal,
  `build_catalog.py --check`, record. — Verified 2026-12-04: converge round 6 appended nothing (rounds 1–5 added
  T-031 … T-039, all ticked); ci-local-a-r2, ci-local-b-r2, docs-r2 and script-tests-r2 exit 0 on the final tree;
  reference-1-r6 and reference-2-r6 exit 0; build_catalog.py --check run last before seal

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0405-001 lighting, shared base | T-010, T-011, T-012, T-013 |
| FR-R03G0405-002 emission and caps per class | T-010, T-011, T-012 |
| FR-R03G0405-003 interference values | T-014, T-015, T-024 |
| FR-R03G0405-004 membrane state | T-016, T-017, T-023 |
| FR-R03G0405-005 sway, shimmer, shared wave | T-004, T-005, T-006, T-018, T-019, T-020 |
| FR-R03G0405-006 parity | T-006, T-013 |
| FR-R03G0405-007 shared glow, emissive pass | T-009, T-018, T-019, T-020 |
| FR-R03G0405-008 tiers | T-009, T-023 |
| FR-R03G0405-009 governor, digest, shared encoding | T-002, T-003, T-021, T-022 |
| FR-R03G0405-010 truth untouched | T-023 |
| FR-R03G0405-011 GPU ownership, fallback | T-019, T-023 |
| FR-R03G0405-012 refusals, stills | T-021, T-024 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0405-001 | T-006, T-013 |
| SC-R03G0405-002 | T-024 |
| SC-R03G0405-003 | T-014 |
| SC-R03G0405-004 | T-010, T-016 |
| SC-R03G0405-005 | T-020, T-023 |
| SC-R03G0405-006 | T-018, T-020 |
| SC-R03G0405-007 | T-002, T-004, T-007, T-021, T-022, T-023, T-026 |
| SC-R03G0405-008 | T-024, T-025 |

## Dependencies

- T-001 → agents A, B (T-002 … T-006) → T-007, T-008 → C–F. The shared API blocks every story.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-019.
- Polish after all stories.

## Parallel execution

- Agents A and B at the same time (disjoint VisualCore files); C, D, E and F draft against the contract at the same
  time and are installed after A and B.
- The lead runs host passes while E's and F's simulator code is installed.

## Implementation strategy

- **Shared first:** the look encoding and the travelling wave in VisualCore, proven on the host and both simulators.
- **MVP:** US1 + US2 + US3, the lit islands, interference membranes and held-or-ghost states.
- **Then:** US4 sway, shimmer and safe glow, US5 tiers, determinism and stills.

## Phase 9: Convergence

- [X] T-R03G0405-031 CRITICAL: lift the GLSL literal helper into
  `Packages/VisualCore/Sources/VisualCoreShaderSource/GLSLLiteral.swift` (`public enum GLSLLiteral { float(_:), vec3(_:)
  }`, Swift's shortest round-trip form with a decimal point, non-finite → "0.0", `///` docs, tests `GLSLLiteralTests`,
  API baseline, README) and adopt it in Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix
  shaders and their parity tests, removing every copy; every expanded shader source, shader pin and look digest
  unchanged (`--name glsl-literal`, ci-local, reference) per Constitution II and CLAUDE.md rule 13 (contradicts) —
  Verified 2026-12-04: glsl-literal exit 0 (4/4), glsl-literal-golden-27-r2 exit 0 (golden frames and shader pins of
  three games unchanged), glsl-literal-parity-27 exit 0 (look digest 59fa8eed… unchanged), glsl-literal-api exit 0,
  reference-1-r2 and reference-2-r2 exit 0, package manifests rewritten with pins unchanged (implement-log I8)

## Phase 10: Convergence

- [X] T-R03G0405-032 CRITICAL: lift the luminance-preserving fit into `LitShading.fitted(_:)` (VisualCoreShaderSource,
  `///` docs, `LitShadingTests` cases, API baseline, README) and adopt it in `PrismShading` and `ArchipelagoShading`,
  removing both copies; Prism Symphony's and Harmonic Archipelago's look digests and parity unchanged per Constitution
  II and CLAUDE.md rule 13 (contradicts) — Verified 2026-12-04: shared-fit-beat-r2 exit 0 (LitShading fitted cases),
  shared-fit-host exit 0 (Prism and Harmonic Archipelago look digests 68acff7e… and 59fa8eed… unchanged), shared-fit-api
  exit 0, visualcore-tests-r2 exit 0
- [X] T-R03G0405-033 CRITICAL: lift `reducedBeat(_:period:)` into `TravellingWave.reducedBeat(_:period:)`
  (VisualCoreParameters, docs, `TravellingWaveTests` case, API baseline) and adopt it in Prism Symphony's and Harmonic
  Archipelago's shaders, removing both copies, pins unchanged per Constitution II and CLAUDE.md rule 13 (contradicts) —
  Verified 2026-12-04: shared-fit-beat-r2 exit 0 (reducedBeat case), shared-fit-27 exit 0 (Prism and Harmonic
  Archipelago lit stills and golden frames unchanged)
- [X] T-R03G0405-034 CRITICAL: add `vc_fitLuminance(vec3)` to `GLSL/vc/lighting.glsl` (the GPU twin of
  `LitShading.fitted`, parity in the shared lighting parity test) and use it in Harmonic Archipelago's `ha_fitEncode`;
  Prism Symphony's `ps_fitEncode` stays because its expanded source is pinned by the sealed R03-G03-09 shader pins and
  golden frames (recorded in implement-log, adopted at Prism's next shader change) per Constitution II and CLAUDE.md
  rule 13 (contradicts) — Verified 2026-12-04: vc-fit-27 exit 0 (PROBE fit-parity 0, ShaderBundleTests list),
  shared-fit-27 exit 0 (Harmonic Archipelago parity and stills byte-identical), reference-1-r3 and reference-2-r3 exit
  0; Prism ps_fitEncode exception in implement-log I9

## Phase 11: Convergence

- [X] T-R03G0405-035 lift the optional uniform write into `ShaderProgram.setIfPresent(_:_:)` overloads (Float, Double,
  SIMD3<Float>, SIMD3<Double>, matrix4; VisualCoreRendering, `///` docs, a `ShaderProgram` test, API baseline, README)
  and adopt them in the Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix shaders, removing
  their private `set` wrappers and inline checks; golden frames, shader pins, stills and digests unchanged per
  Constitution II and CLAUDE.md rule 13 (contradicts) —
  Verified 2026-12-04: set-if-present-vc-27 exit 0 (testSetIfPresentSkipsARemovedUniformWithoutAWarning),
  set-if-present-games-27-r2 exit 0 (11 golden-frame, parity and lit-still suites of the four games unchanged),
  reference-1-r4 and reference-2-r4 exit 0, check_public_api PASS

## Phase 12: Convergence

- [X] T-R03G0405-036 CRITICAL: lift the memory-warning observer copied in the eight round-three drawings
  (`observeMemoryWarnings` and its token removal in the lit and geometry drawings of Harmonic Archipelago, Prism
  Symphony, Ripple Clockwork and Harmonic Helix) into a shared `MemoryWarningObserver` (VisualCoreRendering, `///`
  docs, a test that a posted warning runs the action once and a stopped observer never runs it, API baseline,
  README) and adopt it in all eight; memory suites, golden frames, shader pins and stills unchanged, package manifests
  rewritten, per Constitution II and CLAUDE.md rule 13 (contradicts) —
  Verified 2026-12-04: memory-observer-vc-27 exit 0 (MemoryWarningObserverTests), memory-observer-games-a-27 and
  memory-observer-games-b-27 exit 0 (memory, fault, golden-frame and lit-still suites of the four games),
  reference-1-r5 and reference-2-r5 exit 0, check_public_api PASS
- [X] T-R03G0405-037 CRITICAL: lift the lit-to-unlit fallback copied in the four round-three lit drawings
  (`startFallback`: record the reason, release the lit parts, set up the unlit drawing, append "; unlit: <error>" on
  failure) into a shared VisualCoreRendering helper (`///` docs, a test for the success and failure reasons, API
  baseline, README) and adopt it in all four; fault suites keep their messages byte for byte, per Constitution II and
  CLAUDE.md rule 13 (contradicts) —
  Verified 2026-12-04: memory-observer-vc-27 exit 0 (testUnlitFallbackReasons), the two games fault suites
  unchanged in memory-observer-games-a-27; Ripple Clockwork and Harmonic Helix keep their throwing fallback, a
  different contract pinned by their fault suites (implement-log I11)

## Phase 13: Convergence

- [X] T-R03G0405-038 CRITICAL: lift the "first non-finite, then first out of range, in declaration order" field check
  written out in the Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix looks and in
  `GlowSetting` into a shared `FieldRangeCheck` (VisualCoreMath: `firstNonFinite` and `firstRefusal`, `///` docs,
  tests for order and both refusals, API baseline, README) and adopt it in all five; refusal fields and values,
  look digests and look tests unchanged, package manifests rewritten, per Constitution II and CLAUDE.md rule 13
  (contradicts) —
  Verified 2026-12-04: field-range-visualcore exit 0 (FieldRangeCheckTests, GlowSetting tests),
  field-range-looks-host exit 0 (four look suites, digests and refusals), field-range-frames-27 exit 0,
  reference-1-r6 and reference-2-r6 exit 0, check_public_api PASS
- [X] T-R03G0405-039 CRITICAL: make Ripple Clockwork's `ClockGlow` check through the shared `GlowSetting`
  (`softStartAbove: ClockLook.partLuminanceCap`, refusals prefixed "glow.") and build its glow graph with
  `GlowSetting.graph(reduceFlashing:)` instead of its own copies, when the graph is byte-equal; look digest, golden
  frames, look and glow tests unchanged, package manifest rewritten, per Constitution II and CLAUDE.md rule 13
  (contradicts) —
  Verified 2026-12-04: field-range-looks-host exit 0 (RippleClockworkLookTests glow refusals and graph),
  field-range-frames-27 exit 0 (Ripple golden frames, lit stills and parity unchanged)
