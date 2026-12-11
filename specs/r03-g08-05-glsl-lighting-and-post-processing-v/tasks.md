# Tasks: R03-G08-05 — Phase Prism: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-05 --name <check> -- <command>`.
  Environment switches (`TEST_RUNNER_VC_WRITE_STILLS`) go in the environment of the shell, never in the argv (no home
  paths in attestations); every argv path is relative; a repeated run takes a new name.
- **Commits:** commit after each task with explicit paths and no trailers; push after the pre-push scan passes.
- **Order:** the probe fixes the constants and run lengths first; tests before the code they prove; agents draft
  both against the contract in parallel and the lead installs.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the probe test
    `SceneTests/PhasePrismLookProbeTests.swift`, the stills under `docs/apps/phase-prism/stills-lit/`, the pinned look
    digest, documents, runs and commits.
  - Agent A: `Scene/PhasePrismLook.swift`, `Scene/PrismPartCodes.swift`, `Scene/PrismShading.swift`.
  - Agent B: `SceneTests/PhasePrismLookTests.swift`.
  - Agent C: `Experience/PhasePrismShaders.swift`, `Experience/PhasePrismLitDrawing.swift`.
  - Agent D: `ExperienceTests/PhasePrismLookParityTests.swift`, `ExperienceTests/PhasePrismLitStillTests.swift`.
- **Fixtures:** the R03-G08-03 curriculum (pp-001, pp-021, pp-041, pp-061, pp-081 at their target settings; all 100
  levels at start and target settings for the sweeps); fixed parity grids (64 × 64; cell formulas in the tests).
  Nothing is random, so there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100; no [owner] tasks; no placeholder levels and no open-ended
  generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PhasePrism/`.
- **Lessons carried (R03-G07-05):** use the shared `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`,
  `LitDrawingLifecycle`, `LitPartRenderScene`, `EffectScene.glowWrapped`, `GlassShading` and `vc/glass.glsl`,
  `VertexCode` (`coded`, `uncoded`) and `vc/code.glsl`, `RadialBackdropFrame`, `Mesh.screenQuad`,
  `Mesh.subMesh(triangles:)`, `ProjectedCoverage.meanColour` and `glowBand`, `LitLight.refusal`,
  `RadialGradient.firstChannel(above:prefix:)`, `RadialGradientError.prefixed`, `GlowSettingError.prefixed`,
  `LookConstant` and `LookEncoding.constantsLine`, `ShaderProgram.setIfPresent(_:floats:)`, `ParityRun`,
  `StillProbe`, `FlashCounter` from the start (no copy of any of them); shaders read caps and constants from the look
  types; test kits in library targets stay behind `#if DEBUG || VISUALCORE_AUTOMATION`; the SC-002 order is measured
  on a frame with shimmer and rhythm amplitudes 0 and over masks of at least 4 pixels; the SC-005 band is the 4-px
  dilation of the emitting silhouettes minus those silhouettes only.

## Phase 1: Setup

- [X] T-R03G0805-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering sources are at the R03-G08-04
  record (git diff of their sources since 85c0888e6 is empty); that gate's host, simulator and ci-local checks passed;
  no rerun on an unchanged commit. Re-read research §0. Run `--name baseline`. — Verified 2026-12-10: run-check baseline exit 0 (git diff 85c0888e6..HEAD of the three packages empty); R03-G08-04 record checks reused, no rerun.
- [X] T-R03G0805-002 (lead) Probe first: `Packages/ExperiencesRound03/Package.swift` gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics for `PhasePrismScene` and its tests (plus
  VisualCoreTestSupport for the tests), VisualCoreEffects (iOS only) and the same pure products for
  `PhasePrismExperience` and its tests (plus VisualCoreTestSupport); then `SceneTests/PhasePrismLookProbeTests.swift`
  (1) prints `PROBE runs row=<r> box=<n> capsule=<n> sphere=<n> band=<n> lock=<n>` for the four detail rows, built with
  the compiler's own builders, and (2) evaluates research D3 directly on the shared functions at the proposed
  constants over a fixed set of 64 normals facing a fixed view and prints `PROBE class-luminance <class> mean=<m>
  max=<x>` for bead (each packet colour at t = 1/64, 1/4, 1, unsolved and solved), ringFull, ringDim, cageLit,
  cageDark, chamber glass at dials 0 … 3, hub, lock, pointer, source emitter per packet, marks, frame and the backdrop
  centre per palette; and the four dial film colours' pairwise linear distance. Accept constants when ringFull mean >
  solved bead (t = 1) > source > chamber > metal > backdrop; every capped class's max ≤ its cap; the unsolved bead peak
  at t = 1 with the largest shimmer and rhythm gain stays below the glow threshold 0.55 and the solved t = 1 peak
  exceeds it; ringFull exceeds 0.55 at a face-on normal; film colours differ pairwise ≥ 0.05; otherwise adjust only
  albedos, cores, caps, beadBase, beadSpan, solvedGain and film thicknesses and rerun. Record the run lengths and
  constants in plan §Implementation decisions. Run `--name probe` (`swift test --package-path
  Packages/ExperiencesRound03 --filter PhasePrismLookProbeTests`). — Verified 2026-12-10: run-checks probe and probe-2 exit 0 (2 tests); runs and constants in plan §Implementation decisions; glassCap 0.12 added.

## Phase 2: Foundational (the look)

- [X] T-R03G0805-003 [P] (agent A) `Scene/PhasePrismLook.swift`: `PrismLookError` (reason code "r3-g08.look":
  `.tier`, `.range(field:value:)` with shared refusals mapped through `LitLight.refusal`, `GlowSettingError.prefixed`,
  `RadialGradientError.prefixed` to "light.", "glow.", "backdrop.", `.codes(part:)`), `PrismLook` (fields and ranges of
  data-model.md §PrismLook: packetColours "each channel 0 … 1", beadBase 0 … 1, beadSpan 0 … 2, solvedGain 1 … 4,
  ringCore 0 … 4, cageTint 0 … 1, filmThickness 100 … 800 nm each, filmIndex 1.0 … 2.5, filmShare 0 … 1, sourceCore
  and pointerCore 0 … 1, shimmerLength 0.05 … 1, shimmerAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 with
  shimmerAmplitude + rhythmAmplitude ≤ 0.8 ("amplitudeSum"), beatPeriod 60 … 720, backdrop five palette inners and
  one outer, every channel ≤ 0.05, glow a shared `GlowSetting` with softStartAbove 0.25, every Double finite) in the
  refusal order of research D9, `beadGain(intensity:solved:)`, `PrismLookTable.standard` (tier table of the spec's
  input schema; tier 3: filmShare 0, shimmerAmplitude 0, glow nil), `lines()`/`encoded()` ("pp-look 1", the constants
  line of `PrismShading` through `LookEncoding.constantsLine`, one line per tier, research D9), `digest`,
  `look(tier:)`, `glowGraph(tier:reduceFlashing:)` (nil at tier 3), `governor(level:budget:)`, `PrismPartClass`.
  Expected: T-019 green. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a); constants tuned (plan §Implementation decisions).

## Phase 3: US1 — A lit crystal of interference light in a luminous night (P1)

**Independent test:** twin properties on the host, then GPU parity on both simulators.

- [X] T-R03G0805-004 [P] [US1] (agent B) `SceneTests/PhasePrismLookTests.swift`, twin tests: no NaN for zero
  vectors; ringDim, cageLit, cageDark, chamber glass, hub, lock, pointer, source, marks and unsolved beads linear
  luminance ≤ their caps or below the soft start over a 64 × 64 grid of normals, views, intensities and beats;
  ringFull and solved beads at t = 1 exceed 0.55 at a face-on normal, unsolved beads at t = 1 with the largest shimmer
  gain stay below it; a part facing away from the key light is > 0 (ambient); the bead is monotone in t at a fixed
  normal, view and shimmer gain (US1 AC3); at filmShare 0 the chamber equals the same formula without the film; the
  four dial films differ pairwise ≥ 0.05 (SC-007); the backdrop is brightest at the centre and < 0.05 everywhere for
  every palette. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a).
- [X] T-R03G0805-005 [US1] (agent A) `Scene/PrismShading.swift` per research D3 on `LitShading`, `GlassShading`,
  `TravellingWave` and `RadialGradient`, with the probe's constants (T-002) as `LookConstant`s, `linear`, `color`,
  `backdrop(q:look:palette:)`, `shimmer(layer:layers:look:beat:)`. Expected: T-004 green. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a).
- [X] T-R03G0805-006 [US1] (agent C) `Experience/PhasePrismShaders.swift`: the shared vertex stage
  (`LitProgramUniforms.vertex`), `pp_shade` (GLSL mirror of the twin; includes `vc/lighting.glsl`, `vc/glass.glsl`,
  `vc/wave.glsl`, `vc/code.glsl`, `vc/color.glsl`), `fragment(program:)` with `PP_PROGRAM` 0 frame, 1 cages,
  2 chambers, 3 sources, 4 rings, 5 lights, the backdrop through `RadialBackdropFrame.vertexSource` and
  `vc/radial.glsl`; uniforms of plan §Boundary APIs; caps and constants read from `PrismShading`. — Verified 2026-12-10: run-checks sim-27 and sim-26 exit 0 (PhasePrismLookParityTests + PhasePrismLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 3c5f3918…c24a on both); parity grids within 2/255.
- [X] T-R03G0805-007 [US1] (agent D) `ExperienceTests/PhasePrismLookParityTests.swift`: per class a 64 × 64 grid
  through the shared `ParityRun` (beads per packet at t = 1/64, 1/4, 1 and beats 0 and 120, solved beads, ringFull,
  ringDim, cageLit, cageDark, chamber per dial, hub, lock, pointer, source per packet, marks, frame, backdrop per
  palette) equals `PrismShading.color` within 2/255, 0 leaks, `PROBE look-parity <class> <maxError>`; prints
  `PROBE look-digest`. Runs `--name sim-27` and `--name sim-26` (with T-012 … T-016). — Verified 2026-12-10: run-checks sim-27 and sim-26 exit 0 (PhasePrismLookParityTests + PhasePrismLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 3c5f3918…c24a on both); 0 leaks.

## Phase 4: US2 — The beads show the exact interference pattern (P1)

**Independent test:** intensities and codes against the core on the host; full versus dimmest bead in the stills.

- [X] T-R03G0805-008 [P] [US2] (agent B) Intensity and code tests over the 200 curriculum scenes (100 levels × start
  and target settings) at row 0 and at rows 0 … 3 for the five still levels: `PrismStateUniforms.intensities[p][f]`
  equals `PhasePrismCrystal.readout(level, setting, packet: p).numerator(layer:lane:) ÷ 4^layer` for every facet
  (0 for dark facets and padding); every coded light vertex decodes to f + 1 of a lit facet in R03-G08-04 order and
  lies within the bead's radius of that facet's centre (cross-check); rings decode to r + 1, cages to t + 1 (four
  bars each), chambers to 0 … 3 and sources to 0 … 2 in merge order with exact counts; a light mesh with one vertex
  removed throws `.codes(part:)`; the twin's shimmer crest moves from row 1 towards row L between beats b and b + 1
  (US2 AC2); prints `PROBE codes scenes=200 vertices=<n>`. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a); PROBE codes scenes=200 vertices=1606258.
- [X] T-R03G0805-009 [US2] (agent A) `Scene/PrismPartCodes.swift`: `facetIndex(layer:lane:lanes:)`, run builders per
  research D1 from the compiler's own calls and detail row (`lightRuns`, `ringRuns`, `cageRuns`, `chamberRuns`,
  `sourceRuns`), `coded(_:level:setting:detail:)`, `codedParts(_:level:)`, scales 64 (light), 32 (rings), 16 (cages) and
  8 (chambers, sources) through `VertexCode.coded`. Expected: T-008 green. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a).

## Phase 5: US3 — Rings fill, cages warn, the crystal blazes when solved (P1)

- [X] T-R03G0805-010 [P] [US3] (agent B) State tests over the 200 curriculum scenes: `rings[r]` equals the snapshot's
  `rings[r].full`, `cages[t]` equals `cages[t].lit`, `solved` equals judgement "solved", `dials` equal `setting.phases`,
  `palette` equals `PrismPalette(name: entry.palette)`; padding 0 beyond the counts; every ring full, no cage lit and
  solved at every target setting; the number of start settings with a dim ring and with a lit cage (counted; the cage
  count may be 0); prints `PROBE states scenes=200 dim=<n> lit=<n>`. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a); PROBE states scenes=200 dim=100 lit=66.
- [X] T-R03G0805-011 [US3] (agent A) `PrismStateUniforms(snapshot:level:)` in `Scene/PrismPartCodes.swift` per research
  D2 (arrays sized 48 per packet, 24, 12, 24 at the rules maxima; `PrismPalette(name:)` from the curriculum entry's
  palette, quartz when absent). Expected: T-010 green. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a).

## Phase 6: US4 — Shimmering light and a breathing glow, safely (P1)

- [X] T-R03G0805-012 [P] [US4] (agent B) Host tests: every tier's glow graph passes `EffectGraphValidator.validate`
  at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce Flashing halves intensity and appends the flash
  limit; tier 3 has no graph; the twin's bead gain over one beat period (480) changes by at most
  `TravellingWave.maxStep` per frame at a fixed layer; the intensity order of a packet's beads survives every beat in
  the twin. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a); PROBE bead-order scenes=200 pairs=12600 reversed=0.
- [X] T-R03G0805-013 [US4] (agent C) `Experience/PhasePrismLitDrawing.swift`: a `LitPartRenderScene` on the shared
  `LitPartDrawing` keyed by `PrismLitKey(kind, index)` and `LitDrawingLifecycle`; backdrop quad first (depth writes
  off, centre the projected `boundsCentre` through `RadialBackdropFrame`, the palette's inner colour); program order
  frame, cages, chambers, sources, rings, lights; snapshots from the R03-G08-04 cache at the look's quality tier;
  coded copies rebuilt only for parts whose mesh changed; uniforms from `PrismStateUniforms` (per light draw the
  packet's 48 intensities and colour, per chamber draw its dial); beat as a uniform (`setBeat(_:)`,
  `setReduceMotion(_:)` holds beat 0); `effectScene(...)` through `EffectScene.glowWrapped`; `update(setting:)`;
  `fallbackReason` with the flat `PhasePrismGeometryDrawing`; `codeReason` when a part cannot be coded (drawn lit
  untinted); `releaseGPU()`; seams `failSetupForTesting`, `failAfterBuildsForTesting`. — Verified 2026-12-10: run-checks sim-27 and sim-26 exit 0 (PhasePrismLookParityTests + PhasePrismLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 3c5f3918…c24a on both).
- [X] T-R03G0805-014 [US4] (agent D) `ExperienceTests/PhasePrismLitStillTests.swift`, glow and flash: at 512 × 512 px
  the 4-px band outside the full rings' and full beads' silhouettes (`ProjectedCoverage.glowBand`) gains ≥ 0.02 from
  the glow and the far backdrop (> 16 px from every part) stays < 0.05 on all 5 levels; over 480 frames at 128 × 128
  px for pp-081 at its target setting every 8 × 8 region shows ≤ 3 flashes in any 60-frame window by
  `FlashCounter.mostInWindow`; with Reduce Flashing no `lastError`, the limiter runs and the band gains 0.3 … 0.7 of
  the normal band; with Reduce Motion frames at indices 0 and 137 are byte-equal; probes `glow-band`, `flashes`,
  `reduce-flashing`, `reduce-motion`. — Verified 2026-12-10: run-checks sim-27 and sim-26 exit 0 (PhasePrismLookParityTests + PhasePrismLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 3c5f3918…c24a on both); glow band gain 0.030 … 0.090 on the 5 levels, flashes max 0 per window.

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

- [X] T-R03G0805-015 [US5] (agent D) In the lit still tests: pp-081 at tiers 0 … 3 keeps SC-002's class order and its
  full beads brighter than its dimmest lit bead of the same packet; tier 3 band change < 0.005; tier steps
  0 → 2 → 3 → 0 rebuild only parts whose detail tier changed and keep `fallbackReason` nil; play fingerprint unchanged
  after 10 lit frames; a forced program failure gives `fallbackReason` and a non-empty flat frame; a snapshot whose
  light mesh loses a vertex sets `codeReason`, keeps `fallbackReason` nil and draws a non-empty lit frame;
  `releaseGPU`, a context recreation, a resize to 128 px and back, and the memory warning each redraw the first frame;
  0 leaked GPU objects; a ring or cage state change alone rebuilds no rings or cages mesh; the first of the five levels
  whose start setting leaves a ring dim draws it ≤ 0.25 luminance, and the first curriculum entry whose start lights a
  trap draws its cage red below the soft start (else the reason is printed and the CPU twin check stands). — Verified 2026-12-10: run-checks sim-27 and sim-26 exit 0 (PhasePrismLookParityTests + PhasePrismLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 3c5f3918…c24a on both); dim ring and lit cage measured (pp-001, pp-021).
- [X] T-R03G0805-016 [US5] (agent D, lead runs) Under `TEST_RUNNER_VC_WRITE_STILLS` the test writes `pp-0X1.png` for
  the 5 levels (tier 0, target settings, beat 0, 256 × 256 px), prints `PROBE lit-still <id> sha256=<hex>` through
  `StillProbe` and asserts SC-002's order (class masks from code-split sub-meshes through `Mesh.subMesh(triangles:)`);
  the lead stores them in `docs/apps/phase-prism/stills-lit/ios27/` and `.../ios26/` and runs
  `--name stills-compare -- python3 scripts/compare_stills.py --dir docs/apps/phase-prism/stills-lit` (≤ 2/255). — Verified 2026-12-10: run-checks sim-27 and sim-26 exit 0 (PhasePrismLookParityTests + PhasePrismLitStillTests, 18 tests each on iOS 27.2 and 26.5; look digest 3c5f3918…c24a on both); stills in docs/apps/phase-prism/stills-lit/ios27 and ios26; run-check stills-compare exit 0 (≤ 2/255).
- [X] T-R03G0805-017 [P] [US5] (agent B) Host tests: look digest equals a pinned constant (while "RECORD", print
  `PROBE look-digest` and fail); `look(tier: 4)` refused; at least 6 invalid settings refused with exact errors (NaN
  key intensity, glow intensity 1.6, glow soft start ≤ 0.25, beat period 721, solvedGain 4.5, sourceCore 1.1,
  shimmerAmplitude 0.5 with rhythmAmplitude 0.31, backdrop channel 0.06, packet colour channel 1.2, film thickness
  90); `governor(level:budget:)` gives levels 0 … 3. — Verified 2026-12-10: run-checks host-look and host-look-pin exit 0 (PhasePrismLook filter: 28 tests in 2 suites, digest 3c5f3918…c24a).
- [X] T-R03G0805-018 [US5] (lead) Pin the digest after two agreeing host runs (`--name host-look`, `--name
  host-look-pin`); it must equal `PROBE look-digest` on both simulators (T-007). — Verified 2026-12-10: digest pinned after host-look and host-look-pin agreed; equal on iOS 27.2 and 26.5 (sim-27, sim-26).

## Phase 8: Polish and evidence

- [X] T-R03G0805-019 (lead) Host pass of everything new: `--name host-look-all -- swift test --package-path
  Packages/ExperiencesRound03 --filter "PhasePrismLook|PhasePrismScene"` (the R03-G08-04 scene digests unchanged). — Verified 2026-12-10: run-check host-look-all exit 0 (51 tests in 4 suites; R03-G08-04 scene digests unchanged).
- [ ] T-R03G0805-020 [device] After ImplementationLock-100, on D1–D3: lit frame GPU time per tier, thermal behaviour
  and the look on device screens; evidence ids of the device campaign. Do not update D3 from iPadOS 26.5.
- [X] T-R03G0805-021 Run ci-local half b: `--name ci-local-b -- swift test --package-path Packages/ExperiencesRound03
  --filter "HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism"`; the other games' look digests unchanged. — Verified 2026-12-10: run-check ci-local-b exit 0 (8 test runs, all passed; other games' look digests unchanged).
- [X] T-R03G0805-022 Docs: README R03-G08 row, `docs/automatedtesting.md` (the Phase Prism look tests, the
  probe, the stills), `docs/apps/phase-prism/README.md` if present; `--name docs -- python3
  scripts/validate_docs.py`; `--name script-tests` run alone. — Verified 2026-12-10: docs/automatedtesting.md entry and date; run-check docs exit 0; run-check script-tests exit 0, run alone; README row at record.
- [X] T-R03G0805-023 Push after the pre-push scan; read the next `ci` run with `gh run list` and record it in
  research.md. — Verified 2026-12-10: gh run list: ci 48702447084 completed success; pushed 6d4d89d87, ci 48708587025 queued, recorded in research D10
- [X] T-R03G0805-024 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then `build_catalog.py
  --check` last (`--name catalog`), seal and record. — Verified 2026-12-10: converge round 1 appended T-025, round 2 appended T-026 (both implemented, docs-2 and docs-3 exit 0); round 3 converged with nothing appended; catalog exit 0 (.autonomy/migration/checks/R03-G08-05.catalog.json); sealed and recorded


## Phase 9: Convergence

- [X] T-R03G0805-025 Bring contracts/look.md and data-model.md to the implemented names (the contract said "names fixed
  at implement"): `PrismLook(…, backdrops: [RadialGradient] /* 5, palette order */, glow:)` and `backdrop(_:)`,
  `PrismLook.light/glow/backdrop` builders; `PrismPartCodes.coded(_:snapshot:level:)` (detail row from the snapshot);
  `PrismShading.backdropLinear`, `partClass(kind:code:states:)` (light code 0 → metal), `filmEdgePower`, `glassCap`;
  `PrismPartClass` cases metal, chamber, pointer, source, bead, ringFull, ringDim, cageLit, backdrop; the drawing's
  throwing init, `sceneReason`, `setReduceFlashing(_:)`. Run `--name docs-2 -- python3 scripts/validate_docs.py` per
  contracts/look.md and data-model.md (partial) — Verified 2026-12-10: contracts/look.md and data-model.md name the implemented API (checked against the sources); run-check docs-2 exit 0.

## Phase 10: Convergence

- [X] T-R03G0805-026 Bring research.md D3 to the tuned constants (beadSpan 0.28, solvedGain 2.5, ringCore 1.05) and
  the measured luminances, pointing to plan.md §Implementation decisions for the reason (white fit, whole face-on
  colour); run `--name docs-3 -- python3 scripts/validate_docs.py` per plan: implementation decisions (partial) — Verified 2026-12-10: research.md D3 gives the tuned constants and the measured luminances (host-look log); run-check docs-3 exit 0.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G0805-001 lighting, shared base | T-002, T-004, T-005, T-006, T-007 |
| FR-R03G0805-002 facet glow, solved gain | T-002, T-004, T-005, T-008, T-009 |
| FR-R03G0805-003 shimmer, beat | T-008, T-012, T-013, T-014 |
| FR-R03G0805-004 states as uniforms, ring and cage codes | T-008, T-009, T-010, T-011, T-015 |
| FR-R03G0805-005 ring emission, dim cap, red cages | T-002, T-004, T-010, T-015 |
| FR-R03G0805-006 chamber film, pointer, sources | T-002, T-004, T-008, T-009 |
| FR-R03G0805-007 radial backdrop, palette | T-004, T-013, T-014 |
| FR-R03G0805-008 parity | T-007 |
| FR-R03G0805-009 shared glow, emissive pass | T-003, T-012, T-013, T-014 |
| FR-R03G0805-010 tiers, governor, digest | T-003, T-017, T-018, T-015 |
| FR-R03G0805-011 truth untouched, GPU ownership, fallback | T-013, T-015 |
| FR-R03G0805-012 refusals, stills, flash counter, copy check | T-003, T-014, T-016, T-017; research D0 |

| Success criterion | Tasks |
|---|---|
| SC-R03G0805-001 | T-007 |
| SC-R03G0805-002 | T-015, T-016 |
| SC-R03G0805-003 | T-008 |
| SC-R03G0805-004 | T-004, T-010 |
| SC-R03G0805-005 | T-014, T-015 |
| SC-R03G0805-006 | T-012, T-014 |
| SC-R03G0805-007 | T-004, T-015, T-017, T-018 |
| SC-R03G0805-008 | T-016, T-020 |

## Dependencies

- T-001 → T-002 (probe, constants, run lengths) → agents A–D draft in parallel → the lead installs A and B, runs the
  host tests (T-003 … T-005, T-008 … T-012, T-017, T-018), then installs C and D and runs both simulators.
- US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need T-013.
- Polish after all stories.

## Parallel execution

- Agents A, B, C and D draft against the contract at the same time in isolated copies; the lead installs.
- iOS 27.2 and 26.5 runs go in parallel.

## Implementation strategy

- **Probe first:** run lengths and class constants by probe; nothing shared changes (research D0).
- **MVP:** US1 (lit crystal with parity) on the host and one runtime; then US2–US3 (pure), US4–US5 (drawing, safety,
  stills), then evidence.
