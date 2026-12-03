# Tasks: R03-G01-05 — Harmonic Helix: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-05 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes, whichever comes
  first.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, the stills under `docs/apps/harmonic-helix/stills-lit/`, the pinned look digest
    (set after two agreeing host runs), the documents, every run and every commit.
  - Agent A drafts `Scene/HarmonicHelixLook.swift`, `Scene/HelixShading.swift` and
    `Scene/HelixQualityGovernor.swift`.
  - Agent B drafts `SceneTests/HarmonicHelixLookTests.swift`.
  - Agent C drafts `Experience/HarmonicHelixShaders.swift` and `Experience/HarmonicHelixLitDrawing.swift`.
  - Agent D drafts `ExperienceTests/HarmonicHelixLookParityTests.swift` and
    `ExperienceTests/HarmonicHelixLitStillTests.swift`.
- **Fixtures:** the R03-G01-03 curriculum (hh-001, hh-021, hh-041, hh-061, hh-081 at their witness setting); fixed
  parity grids (64 × 64 cells; the cell formulas are in the tests); six synthetic frame-time traces with fixed
  numbers. Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicHelix/`.

## Phase 1: Setup

- [X] T-R03G0105-001 Baseline: — Verified 2026-12-03: no VisualCore, VisualCoreRendering or ExperiencesRound03 change since the R03-G01-04 record (git diff empty); no rerun
  - VisualCore must be unchanged since R03-G01-04, and ExperiencesRound03 must be at R03-G01-04's recorded commit,
    which ran host-scene, scene-27, scene-26 and ci-local with exit 0. Do not rerun the baseline on an unchanged
    commit.
  - Re-read research §0.
- [X] T-R03G0105-002 (lead) `Packages/ExperiencesRound03/Package.swift`: — Verified 2026-12-03: dependencies added; swift build --build-tests complete on the host
  - add VisualCoreShaderSource and VisualCoreEffectsGraph (products of the VisualCore package) to
    `HarmonicHelixScene`;
  - add VisualCoreEffects (iOS only, `condition: .when(platforms: [.iOS])`) to `HarmonicHelixExperience`;
  - add VisualCoreRendering (iOS only) to `HarmonicHelixExperienceTests` if it is missing.

  Expected: `swift build --build-tests` succeeds on the host.

## Phase 2: Foundational

- [X] T-R03G0105-003 [P] (agent A) `Scene/HarmonicHelixLook.swift`: write `HarmonicHelixLookError` (reason code — Verified 2026-12-03: HarmonicHelixLook.swift per contract (glow fields named glow.<field>, cap breach .range(field: "softStart")); host-look-pin exit 0
  "r3-g01.look"), `HelixGlow`, `HelixLook`, `HelixLookTable.standard`, `encoded()`, `digest`,
  `glowGraph(reduceFlashing:)` and `HelixPartClass`, following contracts/look.md and the ranges in data-model.md:
  - glow: threshold 0 … 16 with `threshold · (1 − knee)` > 0.25, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16;
  - look: keyIntensity 0 … 4, specularPower 1 … 128, specularIntensity 0 … 1, rimPower 0.5 … 16, rimIntensity
    0 … 4, spiralCore 0 … 4, film 100 … 1,000 nm and index 1.2 … 2.0, ambient channels 0 … 1, unit key light, tier
    0 … 3;
  - every Double must be finite.

  `glowGraph` returns one `emissive` pass with id "glow", input "scene" and output "out". Its params are the tier's
  values, with exposure 0 and tone map 0. It returns nil when the tier has no glow. Also add
  `extension HelixColorRole { public var linear: SIMD3<Double> }` with the R03-G01-04 clarification 3 values
  (spiral 0 (0.20, 0.85, 1.00), spiral 1 (1.00, 0.30, 0.85), spiral 2 (1.00, 0.80, 0.25), ring and marker
  (0.95, 0.95, 0.95), volume (0.60, 0.12, 0.12)); the twin and the lit drawing use it, and agent D's tests assert it
  equals `HarmonicHelixGeometryDrawing.color(_:)` for every role.

## Phase 3: US1 — Lit, luminous spirals (P1)

**Independent test:** the twin's luminance properties on the host, then GPU parity on both simulators.

- [X] T-R03G0105-004 [P] [US1] (agent B) `SceneTests/HarmonicHelixLookTests.swift`, twin tests: — Verified 2026-12-03: twin tests (caps ≤ 0.25, spiral peaks 0.98/1.0/1.0, zero vectors finite); host-look-pin exit 0
  - zero vectors give no NaN;
  - ring and matte luminance (before encoding) stays ≤ 0.25 over a 32 × 32 grid of normal and view angles, for
    every role and tier;
  - each spiral role reaches peak luminance ≥ 0.7 over the grid at tier 0;
  - the back-facing light still gives an ambient term > 0;
  - every output lies in 0 … 1.
- [X] T-R03G0105-005 [US1] (agent A) `Scene/HelixShading.swift`: write `shade`, `luminance` (Rec. 709) and `encode` — Verified 2026-12-03: HelixShading.swift; host-look-pin exit 0
  (exact piecewise sRGB), term by term as in data-model.md, using `SurfaceShading.rimEmission` and `thinFilm`. Run
  as `--name host-look`; expected: T-004 passes.
- [X] T-R03G0105-006 [US1] (agent C) `Experience/HarmonicHelixShaders.swift`: write the shared vertex stage, the — Verified 2026-12-03: HarmonicHelixShaders.swift; fragments pre-expanded against ShaderBundle.visualCoreIncludes (research amendment 7); parity 0/255 in look-27-r4 and look-26 (exit 0)
  shading function `hh_shade` (a GLSL mirror of the twin: uniforms `u_keyLight`, `u_keyIntensity`, `u_ambientSky`,
  `u_ambientGround`, `u_specular` (power, intensity), `u_rim`, `u_spiralCore`, `u_iridescence`, `u_film`) and
  `fragment(partClass:)`, which defines `HH_CLASS` and includes `vc/surface.glsl`. Zero-length guards use 1e-20.
- [X] T-R03G0105-007 [US1] (agent D) `ExperienceTests/HarmonicHelixLookParityTests.swift`: for each class, a — Verified 2026-12-03: HarmonicHelixLookParityTests.swift; PROBE look-parity spiral/ring/matte/ring-tier3 0 on iOS 27.2 (look-27-r4) and 26.5 (look-26), 0 leaks
  64 × 64 grid through `FullScreenShaderScene`. A cell (x, y) uses normal angle π/2 · x/63 and view angle
  π/2 · y/63 in the light's plane, with role cyan for the spiral, white for the ring and red for matte. The GPU must
  equal `HelixShading.shade` within 2/255 per channel, leave 0 leaked objects, and print `PROBE look-parity <class>
  <maxError>`. Run as `--name look-27` and `--name look-26`.

## Phase 4: US2 — Safe glow (P1)

**Independent test:** the glow band and background statistics on the stills, plus the flash count over 60 ticks.

- [X] T-R03G0105-008 [P] [US2] (agent B) Host tests in the look tests file: — Verified 2026-12-03: glow graphs validate at 1290×2796 and 2048×2732, halving, tier 3 nil, cap refusals; host-look-pin exit 0
  - every tier's glow passes `EffectGraphValidator.validate` at 1,290 × 2,796 and at 2,048 × 2,732 within the
    default quota;
  - `glowGraph(reduceFlashing: true)` halves the intensity;
  - tier 3 has no graph;
  - the cap rule refuses a knee whose soft start is ≤ 0.25.
- [X] T-R03G0105-009 [US2] (agent C) `Experience/HarmonicHelixLitDrawing.swift` and the — Verified 2026-12-03: HarmonicHelixLitDrawing.swift and HarmonicHelixPresentation; lit stills draw without fallback in look-27-r4 and look-26 (exit 0)
  `HarmonicHelixPresentation.scene` factory:
  - draw into an owned depth target, in the order matte, spirals, rings;
  - blit the colour, then wrap the drawing in `EffectScene` with the tier's graph;
  - set `bypassEffects` when there is no glow;
  - forward `reduceFlashing`.
- [X] T-R03G0105-010 [US2] (agent D) `ExperienceTests/HarmonicHelixLitStillTests.swift`, glow and flash tests: — Verified 2026-12-03: glow band at 1290 px gains 0.021…0.050 on all 5 levels, far background 0; PROBE flashes max=1 (≤ 3); look-27-r4, look-26 exit 0
  - **Masks:** per research D7, draw three passes: the unlit masks, lit with the glow bypassed, and lit with the
    glow.
  - **Stills:** for each of the 5 levels, drawn at 1,290 × 1,290 px for this measure (research amendment 6), the
    4-px band outside the spirals gains at least +0.02 mean linear luminance from the glow, and the background
    farther than 16 px stays below 0.05 luminance.
  - **Flashes:** over 60 ticks at 128 × 128 px, every 8 × 8 region shows at most 3 flashes (research D8).
  - **Probes:** print `PROBE glow-band` and `PROBE flashes`.

## Phase 5: US3 — Adaptive quality (P1)

**Independent test:** the governor traces on the host; one still per tier on the simulator.

- [X] T-R03G0105-011 [P] [US3] (agent B) Governor tests in the look tests file. Run six traces from tier 0 with a — Verified 2026-12-03: governor traces (slow 30:1, fast 120:1, recovery 30:1,155:0, alternating and spikes no change, bounds); host-look-pin exit 0
  budget of 1/60 s, plus the refusals:
  - **Slow:** 35 frames of 0.02 s step down once, at frame 30.
  - **Fast:** 150 frames of 0.005 s starting at tier 2 step up once, at frame 120.
  - **Recovery:** slow and then fast steps down, then up.
  - **Alternating:** 0.02 / 0.005 for 300 frames causes no change.
  - **Spike:** NaN, −1 and one 1 s spike within normal frames cause no change.
  - **Bounds:** the tier stays within 0 … 3 under a constant slow or fast input of 1,000 frames.
  - **Refusals:** `init(tier: 4)` and a budget ≤ 0 are refused with `r3-g01.look`.
- [X] T-R03G0105-012 [US3] (agent A) `Scene/HelixQualityGovernor.swift` per data-model.md: down after 30 slow — Verified 2026-12-03: HelixQualityGovernor.swift; host-look-pin exit 0
  frames, up after 120 fast frames (< 0.7 × budget), a cooldown of 30 frames, a clamp to 0 … 3, and non-finite or
  negative deltas ignored. Expected: T-011 passes.
- [X] T-R03G0105-013 [US3] (agent D) In the lit still tests, draw hh-081 at tiers 0 … 3: — Verified 2026-12-03: hh-081 tiers 0…3 keep role hue within 15°; tier 3 band change 0.00000; look-27-r4, look-26 exit 0
  - the colour-role hue is within 15° on every tier;
  - tier 3 has no glow band (the band changes by < 0.005).

## Phase 6: US4 — Same picture everywhere, separate from the truth (P1)

**Independent test:** the pinned look digest and the play fingerprint.

- [X] T-R03G0105-014 [P] [US4] (agent B) Host tests: — Verified 2026-12-03: digest pinned, exact refusals (host-look exit 1: radius field is glow.radius, test corrected); host-look-pin exit 0
  - the look digest equals a pinned constant; while the constant is "RECORD", the test prints `PROBE look-digest`
    and fails;
  - `look(tier: 4)` is refused;
  - at least 5 invalid settings are each refused with their exact error: NaN key intensity, rim power 17, glow
    intensity 1.6, knee cap breach, film 99 nm.
- [X] T-R03G0105-015 [US4] (lead) Pin the digest after two agreeing host runs (`--name host-look-pin`). It must also — Verified 2026-12-03: digest 8cf1e420…26f2 pinned (host-look-pin) and printed equal in look-27-r4 and look-26
  be equal in look-27 and look-26.
- [X] T-R03G0105-016 [US4] (agent D) In the lit still tests: — Verified 2026-12-03: fingerprint unchanged, fallback reason with unlit frame (PROBE lit-fallback), release rebuild same pixels, 0 leaks; look-27-r4, look-26 exit 0
  - the play fingerprint is unchanged after 10 lit frames;
  - `failProgramForTesting` gives a `fallbackReason` and an unlit frame that is not empty;
  - `releaseGPU` and a rebuild redraw the same pixels;
  - 0 leaked GPU objects after `destroy`.

## Phase 7: US5 — Real hero stills (P2)

- [X] T-R03G0105-017 [US5] (agent D, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS`, the lit still test writes — Verified 2026-12-03: stills-27, stills-26 exit 0; 5 PNGs per runtime in docs/apps/harmonic-helix/stills-lit/ios27|ios26; stills-compare (scripts/compare_stills.py) exit 0, byte-identical, max 0/255; order and hue asserted in the same test
  `hh-0X1.png` for the 5 levels (tier 0, witness setting, tick 0, 256 × 256 px) and prints `PROBE lit-still <id>
  sha256=<hex>`. The lead writes the stills to `docs/apps/harmonic-helix/stills-lit/ios27/` and `.../ios26/`, then
  compares the two runtimes' PNGs: every pixel may differ by at most 2/255 (a short Python check, logged as a
  run-check `--name stills-compare`). The lead also checks the luminance order and hue (SC-002), which the same test
  asserts.

## Phase 8: Polish and evidence

- [ ] T-R03G0105-018 [device] After ImplementationLock-100, on D1–D3: the lit frame's GPU time per tier, thermal
  behaviour over the device campaign's run, and the look on device screens. Evidence ids are those of the device
  campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0105-019 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: ci-local exit 0 (swift test, ExperiencesRound03 host)
- [X] T-R03G0105-020 VisualCore is unchanged. Run the reference regression in two chunks: `--name reference-1` and — Verified 2026-12-03: VisualCore and VisualCoreRendering diff empty since R03-G01-04; reference-1 and reference-2 exit 0
  `--name reference-2`.
- [X] T-R03G0105-021 Docs: — Verified 2026-12-03: README R03-G01 row and automatedtesting bullet (twin parity, GL-mask stills, WCAG flash count, Target/Suite, include expansion); render, docs exit 0
  - update the README R03-G01 row and `docs/automatedtesting.md` (parity of a game shader with its CPU twin, the
    still statistics from GL masks, the WCAG flash count);
  - render the docs, then run `--name docs`.
- [X] T-R03G0105-022 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (run alone)
- [X] T-R03G0105-023 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converge round 1 appended T-024 … T-026 (implemented, look-27-r6 and look-26-r2 exit 0); converge round 2 appended nothing; seal, catalog check, record follow

## Traceability

| Requirement | Topic | Tasks |
|---|---|---|
| FR-R03G0105-001 | lighting | T-004, T-005, T-006, T-007 |
| FR-R03G0105-002 | emission per class | T-004, T-005, T-006 |
| FR-R03G0105-003 | parity | T-007 |
| FR-R03G0105-004 | shared emissive pass | T-003, T-009 |
| FR-R03G0105-005 | glow safety | T-003, T-008, T-010 |
| FR-R03G0105-006 | tiers | T-003, T-013 |
| FR-R03G0105-007 | governor | T-011, T-012 |
| FR-R03G0105-008 | look digest | T-014, T-015 |
| FR-R03G0105-009 | truth untouched | T-016 |
| FR-R03G0105-010 | GPU ownership | T-009, T-016 |
| FR-R03G0105-011 | fallback and refusals | T-014, T-016 |
| FR-R03G0105-012 | stills | T-017 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0105-001 | T-007 |
| SC-R03G0105-002 | T-017 (asserted in T-010's test file) |
| SC-R03G0105-003 | T-010, T-013 |
| SC-R03G0105-004 | T-008, T-010 |
| SC-R03G0105-005 | T-011 |
| SC-R03G0105-006 | T-015 |
| SC-R03G0105-007 | T-014, T-016 |
| SC-R03G0105-008 | T-017, T-018 |

## Dependencies

- T-001 → T-002 → T-003, which blocks every story.
- US1 comes first, because the lit drawing needs the shaders.
- US2 needs T-006.
- US3's governor is independent; its tier still needs T-009.
- US4 and US5 need T-009.
- The polish tasks come after all stories.

## Parallel execution

- Agents A, B, C and D draft at the same time against the contract, since their files are disjoint.
- The lead runs the host pass while agent C's and D's simulator code is installed.

## Implementation strategy

- **MVP:** US1 + US2, the lit, glowing scene, safely.
- **Cost:** US3 adds adaptive quality.
- **Determinism:** US4 pins it and proves fail-closed behaviour.
- **Evidence:** US5 keeps the stills.

## Phase 9: Convergence

- [X] T-R03G0105-024 (agent D, lead runs) In the lit still tests, draw hh-081 at tier 0 through
  `HarmonicHelixPresentation.scene(reduceFlashing: true)` at 1,290 × 1,290 px: the effect scene has no `lastError`,
  its renderer runs the limiter, and the band gain lies between 0.3 and 0.7 of the gain without Reduce Flashing;
  prints `PROBE reduce-flashing`. Run as look-27 and look-26 reruns per FR-R03G0105-005, US2/AC3 (partial) — Verified 2026-12-03: PROBE reduce-flashing ratio 0.500 (0.01957/0.03915), passes glow,__flashLimit, no lastError; look-27-r6 and look-26-r2 exit 0
- [X] T-R03G0105-025 (agent D, lead runs) In the lit still tests, a presentation of hh-001 at tier 0: after
  `RenderHost.recreateContext()`, after a resize to 128 px and back, and after the system memory warning, the frame
  equals the first frame and every host ends with 0 leaked GPU objects per FR-R03G0105-010 (partial) — Verified 2026-12-03: memory warning, resize 128 px and back, recreateContext each redraw the first frame, 0 leaks; look-27-r6, look-26-r2 exit 0
- [X] T-R03G0105-026 (agent D, lead runs) In the lit still tests, through `partBuilds`: `update(snapshot:)` with one
  changed part rebuilds exactly one renderer, and `HarmonicHelixPresentation.apply` of tiers 0 → 2 → 3 rebuilds none
  and keeps `fallbackReason` nil per contracts/look.md update/setLook (partial) — Verified 2026-12-03: update of hh-021 dial 0 rebuilds 2 of 4 parts (total 6); apply tiers 2, 3, 0 rebuild none, no error; look-27-r6, look-26-r2 exit 0
