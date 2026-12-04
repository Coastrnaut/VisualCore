# Tasks: R03-G03-05 — Prism Symphony: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment of a run outside run-check, never in
  the argv (no home paths in attestations).
- **Commits:** commit after each task with explicit paths and no trailers; pushes stay held while the pre-push scan
  reports the 5 known findings (`docs/release/owner-push-blocked-2026-12-03.md`).
- **Order:** tests before the code they prove; agents draft both against the contract in parallel; the shared API of
  agents A–C is installed first because D–G build against it.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `VisualCoreRenderingTests/ShaderBundleTests.swift`
    (its list), both package READMEs, `docs/api/visualcore-public-api.txt`, the stills under
    `docs/apps/prism-symphony/stills-lit/`, `docs/apps/prism-symphony/package-manifest.json`, the pinned look digest,
    documents, runs and commits.
  - Agent A: `VisualCoreEffectsGraph/GlowSetting.swift`, `VisualCoreEffectsGraphTests/GlowSettingTests.swift`.
  - Agent B: `VisualCoreParameters/HueWheel.swift`, `VisualCoreParametersTests/HueWheelTests.swift`,
    `VisualCoreRendering/GLSL/vc/hue.glsl`, `VisualCoreRenderingTests/HueParityTests.swift`.
  - Agent C: `VisualCoreRendering/LitPartDrawing.swift`, `VisualCoreRenderingTests/LitPartDrawingTests.swift`.
  - Agent D: `Scene/PrismSymphonyLook.swift`, `Scene/PrismHueColoring.swift`, `Scene/PrismShading.swift`.
  - Agent E: `SceneTests/PrismSymphonyLookTests.swift`.
  - Agent F: `Experience/PrismSymphonyShaders.swift`, `Experience/PrismSymphonyLitDrawing.swift`.
  - Agent G: `ExperienceTests/PrismSymphonyLookParityTests.swift`, `ExperienceTests/PrismSymphonyLitStillTests.swift`.
- **Fixtures:** the R03-G03-03 curriculum (ps-001, ps-021, ps-041, ps-061, ps-081 at their target setting; all 100
  levels at start and target for the sweeps); fixed parity grids (64 × 64; cell formulas in the tests); fixed hue
  grids (12 × 64 fractional steps). Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PrismSymphony/`.
- **Lessons carried from R03-G02-05's convergence:** the look's canonical encoding carries its constants line from
  the start; shaders read caps and constants from the look types (one owner per value); a pass-through graph comes
  from the shared `EffectGraphDescription.passThrough`.

## Phase 1: Setup

- [X] T-R03G0305-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G03-04
  record (git diff of their sources since 40f34b4dd is empty); that gate's host, simulator, ci-local and reference
  checks passed; no rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-04: git diff 40f34b4dd..HEAD of Packages/ExperiencesRound03, VisualCore, VisualCoreRendering is empty; R03-G03-04 record checks reused, no rerun on an unchanged commit

## Phase 2: Foundational (shared VisualCore pieces, then the Prism look)

- [X] T-R03G0305-002 [P] (agent A) Tests first: `Packages/VisualCore/Tests/VisualCoreEffectsGraphTests/
  GlowSettingTests.swift` — refusals in check order (NaN threshold, threshold 16.1, knee −0.1, intensity 1.6, radius
  0 and 17, quality 2, softStartAbove NaN, soft start 0.25 with softStartAbove 0.25 → `.range(field: "softStart",
  value: 0.25)`); `graph(reduceFlashing: false)` is one `emissive` pass "glow" (input "input" ← scene, output "out",
  scale 1, params threshold, knee, intensity, radius, quality, exposure 0, tonemap 0); with Reduce Flashing the
  intensity is halved and pass "flashLimit" (limit `FlashLimiterModel().limitPerSecond`, linear 1) writes "limited";
  both graphs pass `EffectGraphValidator.validate` at 1,290 × 2,796 and 2,048 × 2,732; the pass list, ids, inputs,
  outputs and params equal, as literals in the test, the documented R03-G02-05 glow graph for the same values (no
  dependency on Ripple's targets). — Verified 2026-12-04: GlowSettingTests pass (run-check vc-glow exit 0)
- [X] T-R03G0305-003 (agent A) `Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift` per
  data-model.md §GlowSetting ("threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1,
  `threshold · (1 − knee)` > softStartAbove") and contracts/look.md, `///` docs. Expected: T-002 passes
  (`--name vc-glow`). — Verified 2026-12-04: run-check vc-glow exit 0
- [X] T-R03G0305-004 [P] (agent B) Tests first: `Packages/VisualCore/Tests/VisualCoreParametersTests/
  HueWheelTests.swift` — refusals (steps 1 and 361, lightness 0.04 and 0.96, chroma −0.01 and 0.38, start NaN);
  `z12` fields; `angle(step:)` = start + 2π · step ÷ steps reduced to 0 … 2π (step 12 equals step 0, step −1 equals
  11, step 0.5 halfway); every `linear(step:)` channel in 0 … 1; the OKLab lightness of each of the 12 colours equals
  0.72 within 1e-6 (gamut mapping keeps L); its OKLCh hue equals the angle within 1e-6 when chroma > 1e-6; adjacent
  steps differ by ΔE (OKLab) ≥ 0.05; non-finite step gives the chroma-0 grey. — Verified 2026-12-04: HueWheelTests 9/9 pass (run-check vc-hue exit 0)
- [X] T-R03G0305-005 (agent B) `Packages/VisualCore/Sources/VisualCoreParameters/HueWheel.swift` per data-model.md
  §HueWheel ("steps 2 … 360, lightness 0.05 … 0.95, chroma 0 … 0.37, startDegrees finite") on `PerceptualColor`
  (`oklab(fromOklch:)`, `intoGamut(oklch:)`, `linear(fromOklab:)`), no new dependency, `///` docs. Expected: T-004
  passes (`--name vc-hue`). — Verified 2026-12-04: run-check vc-hue exit 0
- [X] T-R03G0305-006 (agent B) `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/hue.glsl`
  (`vc_hueWheel`, guard `VC_HUE_GLSL`, `#include "vc/spectral.glsl"`, 24-step bisection on `vc_spectralInGamut`) and
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/HueParityTests.swift`: 12 × 64 fractional steps (step
  = 12 · x ÷ 63 + y ÷ 64 … per the test's cell formula) through `FullScreenShaderScene` equal `HueWheel.z12.linear`
  (sRGB-encoded) within 2/255, 0 leaked objects, prints `PROBE hue-parity <maxError>`; the lead adds
  `vc/hue.glsl` to the `ShaderBundleTests` list. Runs `--name vc-hue-27`, `--name vc-hue-26`. — Verified 2026-12-04: vc-hue-27 and vc-shared-26-r2 exit 0 (PROBE hue-parity 1 on both; ShaderBundleTests list vc/hue.glsl)
- [X] T-R03G0305-007 [P] (agent C) Tests first: `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/
  LitPartDrawingTests.swift` (iOS simulator, a 64 × 64 offscreen context like `PartMeshDrawingTests`): two classes
  with a solid-colour fragment each; two parts drawn into a target show their colours and depth order (near hides
  far); `update` with one changed mesh rebuilds exactly one renderer (`partBuilds` + 1) and a changed class rebuilds
  that part; a vanished key is retired; 17 superseded renderers trigger a full release on the next sync;
  `programBuilds` counts one per class between releases; `failAfterBuildsForTesting` throws
  `PartMeshInjectedFailure`-style error and leaves built renderers releasable; `release()` leaves 0 GPU objects
  (registry live count back to its start); a context generation change forgets without GL calls; uniforms closure
  called once per drawn part with its key and class. — Verified 2026-12-04: LitPartDrawingTests 9/9 pass on iOS 27.2 (vc-litparts-27-r2) and 26.5 (vc-shared-26-r2)
- [X] T-R03G0305-008 (agent C) `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPartDrawing.swift` per
  research D3 and contracts/look.md (`LitProgramSource`, `LitPart`, `LitPartDrawing`: owned RGBA8 + depth target
  labelled with the init label, clear `clearColor` and depth 1, opaque, depth LESS, classes in `order`, part order
  within a class, nearest blit to `context.framebuffer`, state restored on throw; `retiredLimit` 16), `///` docs.
  Expected: T-007 passes (`--name vc-litparts-27`, `--name vc-litparts-26`). — Verified 2026-12-04: vc-litparts-27-r2 and vc-shared-26-r2 exit 0
- [X] T-R03G0305-009 (lead) Public API baseline (`check_public_api.py --update` then `check_public_api.py`),
  VisualCore README (§Glow setting, §Hue wheel) and VisualCoreRendering README (§Lit part drawing, `vc/hue.glsl`),
  `check_documented_api.py --sources Packages/ExperiencesRound03/PrismSymphony` after D–G install;
  `--name visualcore-tests` (whole VisualCore suite). — Verified 2026-12-04: api-baseline exit 0 (4,944 declarations, 0 undocumented); README sections added; documented-api exit 0 after D–G install; visualcore-tests exit 0 (whole VisualCore suite)
- [X] T-R03G0305-010 (lead) `Packages/ExperiencesRound03/Package.swift`: add VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics to `PrismSymphonyScene` (and its tests);
  VisualCoreEffects (iOS only) to `PrismSymphonyExperience` and its tests. Expected: `swift build --build-tests`. — Verified 2026-12-04: swift build --build-tests clean; host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest)
- [X] T-R03G0305-011 [P] (agent D) `Scene/PrismSymphonyLook.swift`: `PrismLookError` (reason code "r3-g03.look":
  `.tier`, `.range(field:value:)` with glow fields prefixed "glow.", `.light(LitShadingError)`, `.coloring(String)`),
  `PrismLook` (fields and ranges of data-model.md §PrismLook: rimPower 0.5 … 16, rimIntensity 0 … 4, voiceCore and
  ringCore 0 … 4, prismRim 0 … 1, film 100 … 1,000 nm and index 1.2 … 2.0, waveLength 0.5 … 8, waveAmplitude
  0 … 0.5, rhythmAmplitude 0 … 0.3 with waveAmplitude + rhythmAmplitude ≤ 0.8, beatPeriod 60 … 600, crossOver
  0.1 … 0.6, glow a shared `GlowSetting` with softStartAbove 0.25, every Double finite), `PrismLookTable.standard`
  (tier table of data-model.md), `encoded()` ("ps-look 1\n", the constants line: part cap 0.25, unsounded grey,
  wheel (12, 0.72, 0.13, 29), then one line per tier), `digest`, `glowGraph(tier:reduceFlashing:)` (nil at tier 3),
  `governor(level:budget:)`, `PrismPartClass` (voice 0, prism 1, ring 2, link 3; `init(kind:)`) and
  `extension PrismColorRole { public var linear: SIMD3<Double> }` with the R03-G03-04 values. — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest)

## Phase 3: US1 — Lit glass and luminous voices (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0305-012 [P] [US1] (agent E) `SceneTests/PrismSymphonyLookTests.swift`, twin tests: no NaN for zero
  vectors; prism (with rim), link and unsounded-ring linear luminance ≤ 0.25 over a 32 × 32 angle grid on every tier;
  peak sRGB-encoded luminance at tier 0 over the grid and every hue step: voice ≥ 0.75 at a wave crest, sounded ring
  ≥ 0.6; prism rim (normal ⟂ view) brighter than its face-on centre; iridescence changes the prism colour with view
  angle on tiers 0 … 2 and not on tier 3; back-facing light still gives ambient > 0; outputs in 0 … 1;
  `PrismColorRole.linear` values pinned. — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest); look-peak voice ≥ 0.92, ring 0.98
- [X] T-R03G0305-013 [US1] (agent D) `Scene/PrismShading.swift` per data-model.md §PrismShading on `LitShading`,
  `SurfaceShading` and `HueWheel`; core gains in the table tuned so T-012's peaks hold. Expected: T-012 passes
  (`--name host-look`). — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest)
- [X] T-R03G0305-014 [US1] (agent F) `Experience/PrismSymphonyShaders.swift`: shared vertex stage (world position,
  normal, uv), `ps_shade` (GLSL mirror of the twin; includes `vc/lighting.glsl`, `vc/surface.glsl`, `vc/hue.glsl`,
  `vc/color.glsl`), `fragment(partClass:)` with `PS_CLASS` 0 … 3, fragments pre-expanded against
  `ShaderBundle.visualCoreIncludes`; caps and wheel constants read from `PrismLook` (no second copy). — Verified 2026-12-04: look-27 and look-26 exit 0: GLSL ps_shade matches the twin, max 1/255 over 11 cases; reconciled to D's twin (glass constants, matte link, luminance-preserving fit)
- [X] T-R03G0305-015 [US1] (agent G) `ExperienceTests/PrismSymphonyLookParityTests.swift`: per class a 64 × 64 grid
  through `FullScreenShaderScene` (voice at hue steps 0, 3.5, 7 and beats 0, 30; prism glass; ring sounded with a
  chord colour and unsounded; link grey) equals `PrismShading.shade` within 2/255, 0 leaks,
  `PROBE look-parity <class> <maxError>`; also `PrismColorRole.linear` equals `PrismSymphonyGeometryDrawing.color(_:)`
  for every role. Runs `--name look-27`, `--name look-26`. — Verified 2026-12-04: look-27 and look-26 exit 0, PrismSymphonyLookParityTests 2/2, look-parity max 1/255, digest 68acff7e…4da5 printed on both runtimes

## Phase 4: US2 — Hue on the tubes (P1)

**Independent test:** colouring against the field on the host; section hues in the stills.

- [X] T-R03G0305-016 [P] [US2] (agent E) Colouring tests over the 200 curriculum scenes (100 levels × start and
  target, tier 0): every voice vertex outside cross-overs has uv.x · 12 equal to h(v, k) of `PrismSymphonyField.hues`
  for its section within 1e-9; inside each cross-over the step is monotone in x and moves the short way (|d| ≤ 6, d =
  6 forward for a transfer of 6, d = 0 for a transfer of 0); cross-overs of close prisms never overlap; uv.y and
  positions, normals and indices are unchanged; a voice whose path crosses no prism is one hue; a snapshot without a
  voice part gives `.coloring`. — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest); hue-sweep 200 scenes, 1,272 cross-overs
- [X] T-R03G0305-017 [US2] (agent D) `Scene/PrismHueColoring.swift`: `PrismHueColoring.voices(level:settings:snapshot:
  crossOver:)` per research D6 ("w_k = min(crossOver, gap to each neighbour)", "d = δ if δ ≤ 6 else δ − 12" with δ in
  0 … 11). Expected: T-016 passes (`--name host-look`). — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest)

## Phase 5: US3 — The chord rings tell the chord (P1)

- [X] T-R03G0305-018 [P] [US3] (agent E) Ring tests over the 200 curriculum scenes: `PrismRingStates.sounded[j]`
  equals `!judge(level, settings).junctionRoots[j].isEmpty`; every ring sounded at every target setting; at least
  one unsounded ring at the start setting of some level (counted); chord colour equals the OKLab mean of the three
  hue-wheel colours at the junction within 1e-12; the unsounded colour is the constant grey. — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest); ring-states 200 scenes, chord-error 0.0
- [X] T-R03G0305-019 [US3] (agent D) `PrismRingStates` in `Scene/PrismHueColoring.swift` per research D7. Expected:
  T-018 passes (`--name host-look`). — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest)

## Phase 6: US4 — Travelling wave, rhythmic glow, safely (P1)

- [X] T-R03G0305-020 [P] [US4] (agent E) Host tests: every tier's glow graph passes `EffectGraphValidator.validate`
  at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce Flashing halves intensity and appends the flash
  limit; tier 3 has no graph; the twin's voice gain over one beat period changes by at most voiceCore · 2π ·
  (waveAmplitude + rhythmAmplitude) ÷ beatPeriod per frame (spec §Wave and rhythm) and equals the formula at beat 0,
  30, 60, 90. — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest)
- [X] T-R03G0305-021 [US4] (agent F) `Experience/PrismSymphonyLitDrawing.swift` and
  `PrismSymphonyPresentation.scene(snapshot:level:settings:tier:reduceFlashing:)`: on the shared `LitPartDrawing`
  keyed by `PrismPartKey`; class order link, prism, ring, voice; coloured voice meshes from `PrismHueColoring`; ring
  states and beat as uniforms (`setBeat(_:)`; Reduce Motion is the caller's beat 0); `EffectScene` with the tier's
  graph, `bypassEffects` without glow using `EffectGraphDescription.passThrough`; `update(snapshot:level:settings:)`
  rebuilds only changed parts; `fallbackReason` with the unlit `PrismSymphonyGeometryDrawing` on a build or draw
  failure; `coloringReason` when a voice cannot be coloured (that voice drawn lit at its constant source hue h(v, 0));
  seams
  `failSetupForTesting`, `failAfterBuildsForTesting`; memory-warning release. — Verified 2026-12-04: lit-27 and lit-26 exit 0, PrismSymphonyLitStillTests 11/11 on iOS 27.2 and 26.5
- [X] T-R03G0305-022 [US4] (agent G) `ExperienceTests/PrismSymphonyLitStillTests.swift`, glow and flash: at 1,290 ×
  1,290 px the 4-px band outside the voice silhouettes (`ProjectedCoverage`) gains ≥ 0.02 from the glow and the far
  background (> 16 px from every part) stays < 0.05 on all 5 levels; over 120 beats at 128 × 128 px every 8 × 8
  region shows ≤ 3 flashes; ps-081 through the presentation with Reduce Flashing has no `lastError`, runs the limiter
  and gains 0.3 … 0.7 of the normal band; two frames at beats 0 and 37 with the beat held at 0 are byte-equal; probes
  `glow-band`, `flashes`, `reduce-flashing`, `held-beat`. — Verified 2026-12-04: lit-27 and lit-26 exit 0: glow-band gain ≥ 0.023 on 5 levels, background 0.000, flashes max 0, reduce-flashing ratio 0.500, held-beat equal

## Phase 7: US5 — Adaptive quality, same picture everywhere, real stills (P2)

- [X] T-R03G0305-023 [P] [US5] (agent E) Host tests: look digest equals a pinned constant (while "RECORD", print
  `PROBE look-digest` and fail); `tier(4)` refused; at least 6 invalid settings refused with exact errors (NaN key
  intensity, rim power 17, glow intensity 1.6, glow soft start ≤ 0.25, beat period 59, wave + rhythm 0.85,
  crossOver 0.05); `governor(level:budget:)` gives levels that are valid tiers and a slow trace from tier 0 reaches
  tier 1 at frame 30. — Verified 2026-12-04: host-look-pin exit 0, PrismSymphonyLookTests 24/24 (host-look exit 1 only on the unpinned digest)
- [X] T-R03G0305-024 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look-pin`); it must be
  printed equal in look-27 and look-26. — Verified 2026-12-04: two host runs agree on look-digest 68acff7e…4da5; pinned; host-look-pin exit 0
- [X] T-R03G0305-025 [US5] (agent G) In the lit still tests: ps-081 at tiers 0 … 3 keeps every section hue within 15°;
  tier 3 band change < 0.005; presentation tier steps 0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and
  keep `fallbackReason` nil; play fingerprint unchanged after 10 lit frames; a forced program failure gives
  `fallbackReason` and a non-empty unlit frame; `releaseGPU`, a context recreation, a resize to 128 px and back, and
  the memory warning each redraw the first frame; 0 leaked GPU objects; `update` with one prism's setting changed
  rebuilds only that prism and the voices whose hues changed; a ring state change rebuilds nothing. — Verified 2026-12-04: lit-27 and lit-26 exit 0: section hues worst 4.7°, tier steps rebuild only changed parts (the shared retire bound releases once, asserted exactly), fallback, lifecycle and setting update checks pass
- [X] T-R03G0305-026 [US5] (agent G, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `ps-0X1.png` for
  the 5 levels (tier 0, target setting, beat 0, 512 × 512 px), prints `PROBE lit-still <id> sha256=<hex>` and asserts
  SC-002's order and section hues; the lead stores them in `docs/apps/prism-symphony/stills-lit/ios27/` and
  `.../ios26/` and runs `--name stills-compare -- python3 scripts/compare_stills.py …` (≤ 2/255 per channel). — Verified 2026-12-04: stills written for ios27 and ios26 under TEST_RUNNER_VC_WRITE_STILLS; stills-compare exit 0, worst 0/255 over 5 stills (identical sha256)

## Phase 8: Polish and evidence

- [ ] T-R03G0305-027 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0305-028 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` (split by
  `--filter` if near the limit) and `check_package_manifest.py --experience r03-g03.prism-symphony --write` then
  without `--write` (`--name manifest`). — Verified 2026-12-04: ci-local exit 0 (whole ExperiencesRound03 host suite); Prism has no package manifest before its G-10 gate (as Ripple's came at R03-G02-10), so manifest and manifest-helix check the Ripple and Helix manifests unchanged, both exit 0
- [X] T-R03G0305-029 VisualCore changed: run `--name reference-1` and `--name reference-2` (two chunks). — Verified 2026-12-04: reference-1 and reference-2 exit 0 (engine xcframework, projectM sim build, clean; ANGLE rendering and projectM reference on iOS 27.2 and 26.5)
- [X] T-R03G0305-030 Docs: README R03-G03 row, `docs/automatedtesting.md` (shared hue parity, lit part drawing, a
  hue carried in uv.x), then `--name docs`. — Verified 2026-12-04: README R03-G03 row and date, docs/automatedtesting.md entry and date; docs exit 0 (505 dossiers, 0 problems)
- [X] T-R03G0305-031 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0, run alone
- [X] T-R03G0305-032 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal,
  `build_catalog.py --check`, record. — Verified 2026-12-04: converge round 1 appended T-033 (done: lit-27-r2, lit-26-r2); converge round 2 appended nothing; sealed, catalog check, record

## Phase 9: Convergence

- [X] T-R03G0305-033 Add a lit-still test that builds `PrismSymphonyLitDrawing` with a snapshot of another setting
  (so `PrismHueColoring.voices` refuses), draws a non-empty frame with no `fallbackReason`, sets `coloringReason`
  and draws every voice at its constant source hue h(v, 0) (uv.x = h(v, 0) ÷ 12 on every vertex), on iOS 27.2 and
  26.5, per T-021 and spec Edge Cases (partial) — Verified 2026-12-04: lit-27-r2 and lit-26-r2 exit 0, PrismSymphonyLitStillTests 12/12; lit-coloring ps-021: 3 voices at h(v, 0), lit frame, coloringReason set, fallbackReason nil

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0305-001 lighting, shared base | T-012, T-013, T-014, T-015 |
| FR-R03G0305-002 emission per class | T-012, T-013, T-014 |
| FR-R03G0305-003 hue colouring, shared wheel | T-004, T-005, T-006, T-016, T-017 |
| FR-R03G0305-004 ring state | T-018, T-019, T-025 |
| FR-R03G0305-005 wave and rhythm | T-020, T-021, T-022 |
| FR-R03G0305-006 parity | T-006, T-015 |
| FR-R03G0305-007 shared glow, emissive pass | T-002, T-003, T-011, T-020, T-021 |
| FR-R03G0305-008 tiers | T-011, T-025 |
| FR-R03G0305-009 governor, digest | T-023, T-024 |
| FR-R03G0305-010 truth untouched | T-025 |
| FR-R03G0305-011 GPU ownership, shared lit drawing, fallback | T-007, T-008, T-021, T-025 |
| FR-R03G0305-012 refusals, stills | T-023, T-026 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0305-001 | T-006, T-015 |
| SC-R03G0305-002 | T-026 |
| SC-R03G0305-003 | T-016 |
| SC-R03G0305-004 | T-018 |
| SC-R03G0305-005 | T-022, T-025 |
| SC-R03G0305-006 | T-020, T-022 |
| SC-R03G0305-007 | T-002, T-004, T-007, T-009, T-023, T-024, T-025 |
| SC-R03G0305-008 | T-026, T-027 |

## Dependencies

- T-001 → agents A, B, C (T-002 … T-008) → T-009, T-010 → D–G. The shared API blocks every story.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-021.
- Polish after all stories.

## Parallel execution

- Agents A, B and C at the same time (disjoint VisualCore files); D, E, F and G draft against the contract at the
  same time and are installed after A–C.
- The lead runs host passes while F's and G's simulator code is installed.

## Implementation strategy

- **Shared first:** the glow setting, hue wheel and lit part drawing in VisualCore, proven on the host and both
  simulators.
- **MVP:** US1 + US2 + US3, the lit prisms, hue tubes and chord rings.
- **Then:** US4 wave, rhythm and safe glow, US5 tiers, determinism and stills.
