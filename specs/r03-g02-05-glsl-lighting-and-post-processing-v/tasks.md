# Tasks: R03-G02-05 — Ripple Clockwork: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment, never in the argv (no home paths in
  attestations).
- **Commits:** commit after each task with explicit paths and no trailers; push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel; agent A's shared
  API is installed first because B–E build against it.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, both package READMEs,
    `docs/api/visualcore-public-api.txt`, the stills under `docs/apps/ripple-clockwork/stills-lit/`, the pinned look
    digest, documents, runs and commits.
  - Agent A drafts the VisualCore files: `VisualCoreDiagnostics/FrameTimeGovernor.swift`,
    `VisualCoreShaderSource/LitShading.swift`, their tests, `VisualCoreRendering/GLSL/vc/lighting.glsl` and
    `VisualCoreRenderingTests/LightingParityTests.swift`.
  - Agent B drafts `Scene/RippleClockworkLook.swift`, `Scene/ClockShading.swift`, `Scene/ClockRippleSheet.swift`.
  - Agent C drafts `SceneTests/RippleClockworkLookTests.swift`.
  - Agent D drafts `Experience/RippleClockworkShaders.swift`, `Experience/RippleClockworkLitDrawing.swift`.
  - Agent E drafts `ExperienceTests/RippleClockworkLookParityTests.swift` and
    `ExperienceTests/RippleClockworkLitStillTests.swift`.
- **Fixtures:** the R03-G02-03 curriculum (rc-001, rc-021, rc-041, rc-061, rc-081 at their target setting); fixed
  parity grids (64 × 64; cell formulas in the tests); six fixed frame-time traces. Nothing is random, so there is no
  seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/RippleClockwork/`.

## Phase 1: Setup

- [X] T-R03G0205-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at the R03-G02-04 record
  (git diff of their sources since the record commit is empty); that gate ran visualcore-tests, host-scene-r5,
  scene-27-r3, scene-26, ci-local and reference-1/2 with exit 0; no rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-03: git diff 4066f435d..a76381d91 of Packages/ExperiencesRound03, VisualCore, VisualCoreRendering is empty; R03-G02-04 record checks reused, no rerun on an unchanged commit

## Phase 2: Foundational (shared VisualCore pieces, then the Ripple look)

- [X] T-R03G0205-002 [P] (agent A) Tests first:
  `Packages/VisualCore/Tests/VisualCoreDiagnosticsTests/FrameTimeGovernorTests.swift` — six traces from level 0, budget
  1/60 s, levelCount 4: slow (35 × 0.02 s → one step down at frame 30); fast (150
  × 0.005 s from level 2 → one step up at frame 120); recovery (slow then fast → down, then up); alternating (0.02 /
  0.005 for 300 frames → no change); spikes (NaN, −1, one 1 s frame among normal frames → no change); bounds (1,000
  constant slow or fast frames stay within 0 … 3); plus levelCount 1 never moves and levelCount 8 reaches 7; refusals
  `.levelCount(0)`, `.levelCount(9)`, `.level(4)` with levelCount 4, `.budget(0)`, `.budget(.nan)`. — Verified 2026-12-03: FrameTimeGovernorTests 12/12 pass (run-check vc-governor exit 0)
- [X] T-R03G0205-003 (agent A) `Packages/VisualCore/Sources/VisualCoreDiagnostics/FrameTimeGovernor.swift` per
  data-model.md §FrameTimeGovernor ("down after 30 slow frames, up after 120 frames under 0.7 × budget, cooldown 30,
  non-finite or negative deltas ignored", levelCount 1 … 8, budget finite and > 0), `///` docs on every public
  declaration. Expected: T-002 passes (`--name vc-governor`). — Verified 2026-12-03: run-check vc-governor exit 0 (12 governor tests)
- [X] T-R03G0205-004 [P] (agent A) Tests first:
  `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitShadingTests.swift` — `LitLight` refusals (zero key light,
  keyIntensity 4.1, an ambient channel 1.1, specularPower 0.5 and 129,
  specularIntensity −0.1, any NaN); `base` equals the formula of data-model.md at 6 hand-computed points; zero normal
  or view gives finite output and specular 0; `capLuminance` keeps hue and caps Rec. 709 luminance; `encode` matches
  the piecewise sRGB transfer at 0, 0.0031308, 0.5 and 1. — Verified 2026-12-03: LitShadingTests 9/9 pass (run-check vc-lighting exit 0)
- [X] T-R03G0205-005 (agent A) `Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading.swift`: `LitShadingError`,
  `LitLight` (keyLight finite non-zero, stored normalised; keyIntensity 0 … 4; ambient channels 0 … 1; specularPower
  1 … 128; specularIntensity 0 … 1), `LitShading.base`, `specular`, `luminance`, `capLuminance`, `encode`,
  `zeroLengthSquared` 1e-20, `///` docs. Expected: T-004 passes (`--name vc-lighting`). — Verified 2026-12-03: run-check vc-lighting exit 0
- [X] T-R03G0205-006 (agent A) `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/lighting.glsl`
  (`vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, guard `VC_LIGHTING_GLSL`) and
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LightingParityTests.swift`: a 64 × 64 grid (normal
  angle π/2 · x/63, view angle π/2 · y/63) through `FullScreenShaderScene` equals `LitShading` within 2/255, 0 leaked
  objects, prints `PROBE lighting-parity <maxError>`. Runs `--name vc-lighting-27` and `--name vc-lighting-26`. — Verified 2026-12-03: vc-lighting-27 and vc-lighting-26 exit 0 (PROBE lighting-parity 0; ShaderBundleTests list vc/lighting.glsl)
- [X] T-R03G0205-007 (lead) Public API baseline (`check_public_api.py --update`), VisualCore and VisualCoreRendering
  README entries, `check_documented_api.py --sources Packages/ExperiencesRound03/RippleClockwork` after B–E install;
  `--name visualcore-tests` (whole VisualCore suite). — Verified 2026-12-03: check_public_api.py --update (+29) then PASS; check_documented_api.py --sources RippleClockwork PASS; VisualCore and VisualCoreRendering README sections; visualcore-tests exit 0
- [X] T-R03G0205-008 (lead) `Packages/ExperiencesRound03/Package.swift`: add VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics to `RippleClockworkScene` (and its tests);
  VisualCoreEffects (iOS only) to `RippleClockworkExperience` and its tests. Expected: `swift build --build-tests`. — Verified 2026-12-03: Package.swift dump-package ok; host-look-pin and look-27 builds exit 0
- [X] T-R03G0205-009 [P] (agent B) `Scene/RippleClockworkLook.swift`: `ClockLookError` (reason code "r3-g02.look":
  `.tier`, `.range(field:value:)`, `.light(LitShadingError)`, `.sheet(String)`), `ClockGlow` (threshold 0 … 16 with
  `threshold · (1 − knee)` > 0.25, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1), `ClockLook` (fields
  and ranges of data-model.md: rimPower 0.5 … 16, rimIntensity 0 … 4, cores 0 … 4, film 100 … 1,000 nm and index
  1.2 … 2.0, rippleGrid 32 … 96, rippleAmplitude 0 … 0.1, every Double finite), `ClockLookTable.standard` (tier table
  of the spec), `encoded()`, `digest`, `glowGraph(tier:reduceFlashing:)` (one `emissive` pass id "glow", input
  "scene", output "out", exposure 0, tone map 0; halved intensity and the flash limit under Reduce Flashing; nil at
  tier 3), `ClockPartClass` (path, particle, node, ring, matte, sheet) and
  `extension ClockColorRole { public var linear: SIMD3<Double> }` with the R03-G02-04 values. — Verified 2026-12-03: host-look-pin exit 0 (17/17 RippleClockworkLookTests; peaks particle 1.0, path 0.977, node 0.638 encoded; sweep margin 6.80; formula error 0), look-27 exit 0

## Phase 3: US1 — Lit, luminous clockwork (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0205-010 [P] [US1] (agent C) `SceneTests/RippleClockworkLookTests.swift`, twin tests: no NaN for zero
  vectors; ring, matte and sheet luminance ≤ 0.25 over a 32 × 32 angle grid for every tier; peak luminance at tier 0
  over the grid: particle ≥ 0.9, path ≥ 0.7, node 0.6 … 0.7; back-facing light still gives ambient > 0; outputs in
  0 … 1; `ClockColorRole.linear` values pinned. — Verified 2026-12-03: host-look-pin exit 0 (17/17 RippleClockworkLookTests; peaks particle 1.0, path 0.977, node 0.638 encoded; sweep margin 6.80; formula error 0), look-27 exit 0
- [X] T-R03G0205-011 [US1] (agent B) `Scene/ClockShading.swift` per data-model.md §ClockShading on top of `LitShading`
  and `SurfaceShading`; core gains in the table tuned so that T-010's peaks hold. Expected: T-010 passes
  (`--name host-look`). — Verified 2026-12-03: host-look-pin exit 0 (17/17 RippleClockworkLookTests; peaks particle 1.0, path 0.977, node 0.638 encoded; sweep margin 6.80; formula error 0), look-27 exit 0
- [X] T-R03G0205-012 [US1] (agent D) `Experience/RippleClockworkShaders.swift`: shared vertex stage, `rc_shade` (GLSL
  mirror of the twin; includes `vc/lighting.glsl`, `vc/surface.glsl`, `vc/spectral.glsl`), `fragment(partClass:)` with
  `RC_CLASS` 0 … 5; fragments pre-expanded against `ShaderBundle.visualCoreIncludes` (research D9). — Verified 2026-12-03: look-27 and look-26 exit 0 (parity max 1/255 on every class)
- [X] T-R03G0205-013 [US1] (agent E) `ExperienceTests/RippleClockworkLookParityTests.swift`: per class a 64 × 64 grid
  through `FullScreenShaderScene` (roles: path cyan, particle white, node green, ring gold, matte red, sheet at s = −1,
  0, 1) equals `ClockShading.shade` within 2/255, 0 leaks, `PROBE look-parity <class> <maxError>`; also
  `ClockColorRole.linear` equals `RippleClockworkGeometryDrawing.color(_:)` for every role. Runs `--name look-27`,
  `--name look-26`. — Verified 2026-12-03: look-27, look-26 exit 0: PROBE look-parity max 1 (node, sheet-0), others 0; colour roles equal the unlit drawing

## Phase 4: US2 — Spectral ripple sheet (P1)

**Independent test:** the formula on the host; the sheet in the stills.

- [X] T-R03G0205-014 [P] [US2] (agent C) Sheet tests: heights at 25 vertices of each still level at ticks 0, 37 and
  300 equal the spec formula within 1e-9 (computed independently in the test); sheets at t and t + 512 are equal;
  across the 800-scene sweep (100 levels × start and target × tiers 0 … 3) every sheet vertex lies below the lowest
  path point; grid vertex counts (grid + 1)²; ≥ 3.5 cells per shortest wavelength on every tier; a non-finite reach
  is refused with `.sheet`. — Verified 2026-12-03: host-look-pin exit 0 (17/17 RippleClockworkLookTests; peaks particle 1.0, path 0.977, node 0.638 encoded; sweep margin 6.80; formula error 0), look-27 exit 0
- [X] T-R03G0205-015 [US2] (agent B) `Scene/ClockRippleSheet.swift` per research D3 and the spec formula (λᵢ = 0.8 R ÷
  (1 + 0.25 i), phase φᵢ ÷ 65,536, extent ±1.3 R around `ClockSceneFraming.bounds(snapshot).centre`, plane z₀ = lowest
  z of the path part's vertices − 0.25 R − amplitude · R, R = `RippleClockworkSceneCompiler.reach(level)`, `uv.x` =
  (s + 1) ÷ 2; `build(level:settings:tick:look:snapshot:)`). Expected: T-014 passes (`--name host-look`). — Verified 2026-12-03: host-look-pin exit 0 (17/17 RippleClockworkLookTests; peaks particle 1.0, path 0.977, node 0.638 encoded; sweep margin 6.80; formula error 0), look-27 exit 0

## Phase 5: US3 — Safe glow (P1)

- [X] T-R03G0205-016 [P] [US3] (agent C) Host tests: every tier's glow passes `EffectGraphValidator.validate` at
  1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce Flashing halves intensity and appends the flash
  limit; tier 3 has no graph; a knee whose soft start is ≤ 0.25 is refused. — Verified 2026-12-03: host-look-pin exit 0 (17/17 RippleClockworkLookTests; peaks particle 1.0, path 0.977, node 0.638 encoded; sweep margin 6.80; formula error 0), look-27 exit 0
- [X] T-R03G0205-017 [US3] (agent D) `Experience/RippleClockworkLitDrawing.swift` and a
  `RippleClockworkPresentation.scene(snapshot:sheet:tier:reduceFlashing:)` factory: owned depth target; draw order
  matte, sheet, path, nodes, rings, particle; blit; `EffectScene` with the tier's graph, `bypassEffects` without glow;
  `update(snapshot:sheet:)` retires only changed renderers (limit 16); `fallbackReason` on a program failure with the
  unlit drawing; a sheet failure leaves the sheet out with its reason; seams `failSetupForTesting`,
  `failAfterBuildsForTesting`; counters `programBuilds`, `partBuilds`. — Verified 2026-12-03: lit-27 and look-26 exit 0 (10 lit still tests through the presentation)
- [X] T-R03G0205-018 [US3] (agent E) `ExperienceTests/RippleClockworkLitStillTests.swift`, glow and flash: three passes
  per research D7; at 1,290 × 1,290 px the 4-px band outside the path silhouette gains ≥ 0.02 from the glow and the
  far background (> 16 px from every part, outside the sheet) stays < 0.05 on all 5 levels; over 60 ticks at
  128 × 128 px every 8 × 8 region shows ≤ 3 flashes; rc-081 through the presentation with Reduce Flashing has no
  `lastError`, runs the limiter and gains 0.3 … 0.7 of the normal band; probes `glow-band`, `flashes`,
  `reduce-flashing`. — Verified 2026-12-03: lit-27/look-26: glow-band gain 0.027–0.057 at 1,290 px, far background 0.000, flashes max 1 per 8x8 region, reduce-flashing ratio 0.500 with passes glow,flashLimit

## Phase 6: US4 — Adaptive quality (P1)

- [X] T-R03G0205-019 [US4] (agent E) In the lit still tests: rc-081 at tiers 0 … 3 keeps the path hue within 15°;
  tier 3 band change < 0.005; presentation `apply` of tiers 0 → 2 → 3 → 0 rebuilds no part renderer except the sheet
  (grid change) and keeps `fallbackReason` nil. The governor is the shared `FrameTimeGovernor` (T-002, T-003). — Verified 2026-12-03: lit-27/look-26: rc-081 path hue 187.4–187.8° on tiers 0–3 (role 188.0°), tier 3 gain 0, tier steps rebuild only the sheet (programs 6)

## Phase 7: US5 — Same picture everywhere; real stills (P2)

- [X] T-R03G0205-020 [P] [US5] (agent C) Host tests: look digest equals a pinned constant (while "RECORD", print
  `PROBE look-digest` and fail); `tier(4)` refused; at least 5 invalid settings refused with exact errors (NaN key
  intensity, rim power 17, glow intensity 1.6, knee cap breach, ripple grid 31, amplitude 0.11). — Verified 2026-12-03: host-look-pin exit 0 (17/17 RippleClockworkLookTests; peaks particle 1.0, path 0.977, node 0.638 encoded; sweep margin 6.80; formula error 0), look-27 exit 0
- [X] T-R03G0205-021 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look-pin`); it must be
  printed equal in look-27 and look-26. — Verified 2026-12-03: digest 2602c3c7… pinned after host-look-r2/r3 agreed; host-look-pin exit 0; equal in look-27 and look-26
- [X] T-R03G0205-022 [US5] (agent E) In the lit still tests: play fingerprint unchanged after 10 lit frames; a forced
  program failure gives `fallbackReason` and a non-empty unlit frame; `releaseGPU`, a context recreation, a resize to
  128 px and back, and the memory warning each redraw the first frame; 0 leaked GPU objects; `update` with a changed
  tick rebuilds only gear rings, particle and sheet. — Verified 2026-12-03: lit-27/look-26: fingerprint unchanged, fallback reason with a non-empty unlit frame, lifecycle release/context/resize/warning redraw the first frame, tick update rebuilt 3 of 7 parts
- [X] T-R03G0205-023 [US5] (agent E, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `rc-0X1.png` for
  the 5 levels (tier 0, target setting, tick 0, 256 × 256 px), prints `PROBE lit-still <id> sha256=<hex>` and asserts
  SC-002's order and hue; the lead stores them in `docs/apps/ripple-clockwork/stills-lit/ios27/` and `.../ios26/` and
  runs `--name stills-compare -- python3 scripts/compare_stills.py …` (≤ 2/255 per channel). — Verified 2026-12-03: stills in docs/apps/ripple-clockwork/stills-lit/ios27 and ios26, identical sha256 on both runtimes; stills-compare exit 0

## Phase 8: Polish and evidence

- [ ] T-R03G0205-024 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0205-025 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: ci-local exit 0 (swift test --package-path Packages/ExperiencesRound03, every suite passed)
- [X] T-R03G0205-026 VisualCore changed: run `--name reference-1` and `--name reference-2` (two chunks). — Verified 2026-12-03: reference-1 and reference-2 exit 0 (two chunks)
- [X] T-R03G0205-027 Docs: README R03-G02 row, `docs/automatedtesting.md` (shared lighting parity, a CPU-built
  animated sheet), then `--name docs`. — Verified 2026-12-03: README R03-G02 row and docs/automatedtesting.md lesson; docs exit 0; validate_autocreator PASS
- [X] T-R03G0205-028 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (run alone)
- [X] T-R03G0205-029 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal,
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converge round 1 appended T-030…T-033, round 2 appended T-034, round 3 appended nothing; implement rounds 2 and 3 completed them with evidence

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0205-001 lighting, shared base | T-004, T-005, T-006, T-010, T-011, T-012, T-013 |
| FR-R03G0205-002 emission per class | T-010, T-011, T-012 |
| FR-R03G0205-003 ripple sheet | T-014, T-015, T-017 |
| FR-R03G0205-004 parity | T-006, T-013 |
| FR-R03G0205-005 shared emissive pass | T-009, T-017 |
| FR-R03G0205-006 glow safety | T-009, T-016, T-018 |
| FR-R03G0205-007 tiers | T-009, T-019 |
| FR-R03G0205-008 shared governor | T-002, T-003 |
| FR-R03G0205-009 look digest | T-020, T-021 |
| FR-R03G0205-010 truth untouched | T-022 |
| FR-R03G0205-011 GPU ownership, fallback | T-017, T-022 |
| FR-R03G0205-012 refusals, stills | T-020, T-023 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0205-001 | T-006, T-013 |
| SC-R03G0205-002 | T-023 |
| SC-R03G0205-003 | T-014 |
| SC-R03G0205-004 | T-018, T-019 |
| SC-R03G0205-005 | T-016, T-018 |
| SC-R03G0205-006 | T-002 |
| SC-R03G0205-007 | T-020, T-021, T-022 |
| SC-R03G0205-008 | T-023, T-024 |

## Dependencies

- T-001 → agent A (T-002 … T-006) → T-007, T-008 → B–E. Agent A's shared API blocks every story.
- US1 first (the lit drawing needs the shaders); US2's sheet is pure and parallel with US1; US3–US5 need T-017.
- Polish after all stories.

## Parallel execution

- Agent A first (shared API); then agents B, C, D and E at the same time on disjoint files.
- The lead runs host passes while D's and E's simulator code is installed.

## Implementation strategy

- **Shared first:** the governor and lighting in VisualCore, proven on the host and both simulators.
- **MVP:** US1 + US2 + US3, the lit clockwork, its ripple sheet and the safe glow.
- **Then:** US4 adaptive quality, US5 determinism and stills.

## Phase 9: Convergence

- [X] T-R03G0205-030 Lift the pass-through effect graph (one `copy` pass "scene" → "out") into
  VisualCoreEffectsGraph as a documented public `EffectGraphDescription.passThrough` (API baseline, README,
  tests) and use it in `RippleClockworkPresentation` instead of a private copy (Helix keeps its own; completed work
  stays completed) per owner ruling 2026-12-03 / FR-R03G0205-005 (partial) — Verified 2026-12-03: EffectGraphDescription.passThrough in VisualCoreEffectsGraph (+1 API line, README), vc-passthrough exit 0 (2 tests); Ripple presentation uses it; look-27-c1 and look-26-c1 exit 0
- [X] T-R03G0205-031 Add `ClockLookTable.governor(level:budget:)` returning a shared `FrameTimeGovernor` with
  levelCount = the table's tier count, and a host test: a slow trace from tier 0 reaches tier 1 at frame 30 and
  every level it yields is a valid `tier(_:)` per FR-R03G0205-008 / US4 (partial) — Verified 2026-12-03: ClockLookTable.governor(level:budget:); governorLevelsAreTableTiers in host-look-pin2 exit 0 (change at frame 30, tiers valid, level 4 refused)
- [X] T-R03G0205-032 Encode `ClockLook.partLuminanceCap`, `ClockLook.nodeLuminanceCap` and the sheet spectrum ends
  (`ClockShading.sheetLow`, `sheetHigh`) in the look's canonical encoding, re-pin the digest after two agreeing host
  runs and show it equal on iOS 27.2 and 26.5 per FR-R03G0205-009 (partial) — Verified 2026-12-03: constants line in the encoding; digest 9322dbc8… agreed in host-look-c1/c2, pinned, host-look-pin2 exit 0, equal in look-27-c1 and look-26-c1
- [X] T-R03G0205-033 Make `RippleClockworkShaders` read the cap and the sheet colours from `ClockLook` and
  `ClockShading` instead of its own copies, and correct the `ClockPartClass.node` doc (cap 0.37) per data-model
  §ClockShading and the plan's one-owner rule (partial) — Verified 2026-12-03: shaders read ClockLook.partLuminanceCap and ClockShading.sheetLow/High; node doc 0.37; parity unchanged (max 1/255) in look-27-c1 and look-26-c1

## Phase 10: Convergence

- [X] T-R03G0205-034 Add a lit still test for the sheet-failure edge case: a drawing given no sheet with a caller's
  reason, and one whose sheet renderer build fails (`failSheetForTesting`), each draws every part lit with
  `fallbackReason` nil, records `sheetReason`, shows no sheet pixels, leaks nothing and recovers the sheet after
  `update(snapshot:sheet:)` with a valid sheet, per spec Edge Cases (sheet failure) / FR-R03G0205-011 (partial) — Verified 2026-12-03: sheetFailureLeavesOnlyTheSheetOut: sheet-failure-27 and sheet-failure-26 exit 0 (11/11; missing and build cases lit=2434, reasons recorded, recovery equals the full frame)
