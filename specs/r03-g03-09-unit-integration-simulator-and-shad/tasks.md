# Tasks: R03-G03-09 — Prism Symphony: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-09 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; pushes stay held as for the earlier round-three gates.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns every `Package.swift`, the fixtures `PrismSymphony/ExperienceTests/Fixtures/golden-frames.json` and
    `session-transcript.json`, the stills under `docs/apps/prism-symphony/stills-golden/`, the API baselines,
    `scripts/test_scripts.py` (agents hand over a snippet file), the documents, every run and every commit.
  - Wave 1 (shared pieces): agent A `Packages/VisualCore/Sources/VisualCoreExperience/RegressionCheck.swift` and
    `Tests/VisualCoreExperienceTests/RegressionCheckTests.swift`; agent B
    `Sources/VisualCoreTestSupport/RegressionFixtures.swift` (with `ParityGrid`), the `run` addition in
    `Sources/VisualCoreTestSupport/FootprintCycles.swift` and `Tests/VisualCoreTestSupportTests/
    RegressionFixturesTests.swift`; agent C `Packages/VisualCoreRendering/Sources/VisualCoreRendering/
    GoldenFrameRender.swift`.
  - Wave 2: agent D Ripple adoption (`RippleClockwork/Core/RippleClockworkRegression.swift` and the five Ripple
    regression test files); agent E Helix adoption (the same six Helix files); agent F
    `Core/PrismSymphonyRegression.swift`, `CoreTests/PrismSymphonyRegressionTests.swift`; agent G
    `Scene/PrismSymphonyGolden.swift`, `SceneTests/PrismSymphonyGoldenTests.swift`; agent H
    `ExperienceTests/PrismSymphonyGoldenFrameTests.swift` and `ExperienceTests/PrismSymphonyLookParityTests.swift`;
    agent I `ExperienceTests/PrismSymphonySessionTests.swift`; agent J `ExperienceTests/PrismSymphonyMemoryTests.swift`
    and `scripts/prism_symphony_regression.py`.
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Fixtures and seeds:** the R03-G03-03 curriculum and its 100 witnesses (seed 0); the R03-G03-08 save fixtures; the
  golden set of clarification 1; the session script of clarification 3. No test reads a clock or random source.
- **Earlier games' bytes:** Ripple's and Helix's `ExperienceTests/Fixtures/*.json`, shader pins, curriculum pins,
  printed probes and script output are not regenerated; any difference is a defect of the lift.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/PrismSymphony/`.

## Phase 1: Setup

- [X] T-R03G0309-001 Baseline: R03-G03-08 recorded pass at d1394ec39; ExperiencesRound03 at its recorded tests. Do
  not rerun on an unchanged commit. Re-read research §0 and §D9. — Verified 2026-12-04: R03-G03-08 recorded pass at d1394ec39; no rerun on the unchanged commit; research §0 and §D9 re-read
- [X] T-R03G0309-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `PrismSymphonyCore` gains
  `VisualCoreExperience`; `PrismSymphonySceneTests` and `PrismSymphonyExperienceTests` gain `VisualCoreTestSupport`;
  `PrismSymphonyExperienceTests` gains `resources: [.copy("Fixtures")]`; seed `ExperienceTests/Fixtures/` with the
  two schema 1 fixtures (empty until generated). Expected: `swift build --build-tests --package-path
  Packages/ExperiencesRound03` (`--name host-build`). — Verified 2026-12-04: PrismSymphonyCore gains VisualCoreExperience; Scene and Experience test targets gain VisualCoreTestSupport; ExperienceTests gains resources [.copy("Fixtures")]; two schema 1 fixtures seeded; host-build exit=0 (.autonomy/migration/checks/R03-G03-09.host-build.json)

## Phase 2: Foundational (shared lifts; block every story)

- [X] T-R03G0309-003 [P] (agent A) `RegressionCheck` in `VisualCoreExperience` (`catalogItem` "catalog",
  `catalog(_:digest:pinned:check:)`: the digest failure first when `digest != pinned`, then every entry's failures,
  sorted; `entry(level:failing:)`: each failed part at most once, sorted); tests reproduce Ripple's and Helix's
  shipped-catalog results and alteration outputs through closures. `///` on every public declaration. Expected:
  `swift test --package-path Packages/VisualCore --filter RegressionCheck` (`--name shared-host`, with T-004). — Verified 2026-12-04: RegressionCheck (catalogItem, digestPart, catalog, entry) and RegressionCheckTests (6 tests, both games' current algorithms reproduced) pass; shared-host exit=0 (.autonomy/migration/checks/R03-G03-09.shared-host.json)
- [X] T-R03G0309-004 [P] (agent B) `RegressionFixtures` (`writingGoldens` = `VC_WRITE_GOLDENS == "1"`,
  `stillsFolder` from `VC_WRITE_STILLS`, `load(bundle:name:folder:)`, `pins(_:)` splitting `RECORD`, `flipped(_:at:)`,
  `firstQuote(_:)`, transcript `pinned(bundle:name:folder:)` and `write(_:to:)`), `ParityGrid.worstError(pixels:
  width:height:grid:expected:)` (worst byte error and the cells seen) and `FootprintCycles.run(cycles:bound:isolated:
  footprint:body:)` (async; returns the body's messages, the footprint readings' drifts only when isolated) in
  `VisualCoreTestSupport`; the existing members unchanged. Tests on in-memory values and on Ripple's and Helix's
  committed fixtures (loaded and re-encoded byte-equal). — Verified 2026-12-04: RegressionFixtures, ParityGrid, FootprintCycles.run and RegressionFixturesTests (15 tests; both games' fixtures re-encode byte-equal; two test expectations corrected by the lead) pass; shared-host exit=0
- [X] T-R03G0309-005 [P] (agent C) `GoldenFrameRender` in `VisualCoreRendering` (iOS, `@MainActor`): one
  `RenderHost`, for each frame the scene from a closure, an offscreen frame at `size`, `StableHash.sha256Hex` of the
  RGBA bytes, a PNG through `StillImageEncoder.writePNG` when a stills folder is given, the replaced scene's
  `gpuParts` 0, destroy and leak problems; returns the digests by key and named problems (no Testing import). — Verified 2026-12-04: GoldenFrameRender builds for iOS (rendering-build-ios27-2 exit=0) and drives both games' golden frames; adoption-sim27 and adoption-sim26 exit=0 (8 suites, 30 tests each: Ripple and Helix golden, golden-frame, session, memory against unchanged fixtures; .autonomy/migration/checks/R03-G03-09.adoption-sim{27,26}.json)
- [X] T-R03G0309-006 (lead) Install T-003 … T-005; `check_public_api.py --update` then check (`--name api`),
  `check_documented_api.py --sources Packages/VisualCore/Sources` (`--name documented-api`), the shared host tests
  (`--name shared-host`). — Verified 2026-12-04: wave 1 installed; check_public_api.py --update (5037 declarations) then api exit=0; documented-api exit=0; shared-host exit=0 (.autonomy/migration/checks/R03-G03-09.{api,documented-api,shared-host}.json)
- [X] T-R03G0309-007 [P] (agent D) Ripple adoption: `RippleRegression.check` built on `RegressionCheck`; its
  regression, golden, golden-frame, session and memory tests call `RegressionFixtures`, `ParityGrid`,
  `FootprintCycles.run` and `GoldenFrameRender` (the session finish keeps recording a failure after writing). No
  fixture, pin or printed probe changes. — Verified 2026-12-04: Ripple adopts RegressionCheck, RegressionFixtures, ParityGrid, FootprintCycles.run, GoldenFrameRender; host-wave2 exit=0; adoption-sim27 and adoption-sim26 exit=0 (8 suites, 30 tests each: Ripple and Helix golden, golden-frame, session, memory against unchanged fixtures; .autonomy/migration/checks/R03-G03-09.adoption-sim{27,26}.json); ripple-package exit=0
- [X] T-R03G0309-008 [P] (agent E) Helix adoption, as T-007 for the six Helix files (the session finish keeps
  returning after writing). — Verified 2026-12-04: Helix adopts the same pieces; host-wave2 exit=0; adoption-sim27 and adoption-sim26 exit=0 (8 suites, 30 tests each: Ripple and Helix golden, golden-frame, session, memory against unchanged fixtures; .autonomy/migration/checks/R03-G03-09.adoption-sim{27,26}.json); helix-package exit=0
- [X] T-R03G0309-009 (lead) Install T-007, T-008; host `swift test --package-path Packages/ExperiencesRound03 --filter
  "RippleClockwork|HarmonicHelix"` (`--name adoption-host`); both games' golden, session and memory suites on sim-27.2
  and sim-26.5 (`--name adoption-sim27`, `--name adoption-sim26`); `check_package_manifest.py --experience
  r03-g01.harmonic-helix --write` and `--experience r03-g02.ripple-clockwork --write`, then both checks
  (`--name helix-package`, `--name ripple-package`); `git diff --stat` shows no fixture of either game. — Verified 2026-12-04: T-007, T-008 installed; adoption-host = host-wave2 exit=0; adoption-sim27 and adoption-sim26 exit=0 (8 suites, 30 tests each: Ripple and Helix golden, golden-frame, session, memory against unchanged fixtures; .autonomy/migration/checks/R03-G03-09.adoption-sim{27,26}.json); helix-package and ripple-package exit=0 after --write; git diff shows no fixture of either game

## Phase 3: US1 — Every chord stays solvable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; alterations named. **Independent test**: the host suites.

- [X] T-R03G0309-010 [P] [US1] (agent F) `CoreTests/PrismSymphonyRegressionTests.swift` (write first): the shipped
  catalog gives 0 failures, split by band (5 tests of 20 levels, each under 10 s); 100 of 100 witnesses solve through
  `PrismSymphonyPlay` in exactly their fewest sets; each of the five catalog kinds (level geometry, budget, witness
  target, junction chord, curriculum digest) on an in-memory copy gives its named failure and no other level fails
  (counterexample 2: ps-037's budget 8 → 2 gives `level ps-037 budget`); the regression pin equals the R03-G03-03
  curriculum pin. — Verified 2026-12-04: PrismSymphonyRegressionTests (9 tests: 5 bands, 5 alteration kinds named exactly, no other level) pass; host-wave2 exit=0 (6 runs, 751 tests across Prism, Ripple, Helix; .autonomy/migration/checks/R03-G03-09.host-wave2.json); host-regression-serial exit=0 (17 tests, slowest 2.3 s)
- [X] T-R03G0309-011 [P] [US1] (agent F) `Core/PrismSymphonyRegression.swift`: `PrismRegression`
  (`pinnedCurriculumDigest`, `parts` witness, budget, fewest, turns, unique, target, digest, `check(catalog:digest:)`,
  `check(entry:)`) on `RegressionCheck`, re-solving at `PrismSymphonySolver.defaultBudget` (undecided or thrown is
  `fewest`); the witness replays as one `.set(prism:index:tick:)` per prism whose target differs from its start, at
  ticks 0, 1, 2, …, then `.commit`. `///` on every public declaration. — Verified 2026-12-04: PrismRegression on RegressionCheck (pin d6850559…, parts witness, budget, fewest, turns, unique, target, digest) passes its tests; host-wave2 exit=0 (6 runs, 751 tests across Prism, Ripple, Helix; .autonomy/migration/checks/R03-G03-09.host-wave2.json); host-regression-serial exit=0 (17 tests, slowest 2.3 s)
- [X] T-R03G0309-012 [P] [US1] (agent G) `SceneTests/PrismSymphonyGoldenTests.swift` (write first): the golden set (21
  frames, keys `ps-001-t0` … `ps-081-t3` then `hero`, tick 0, size 256, hero ps-100); a changed save byte and an
  altered kept solution are refused by name (R03-G03-08 codes, `RegressionFixtures.flipped`); the 100 witnesses solve
  through `PrismSymphonyExperienceCore` with the sets spent exact; the core digest is equal at tiers 0 … 3 and the
  tier setter clamps (FR-008). — Verified 2026-12-04: PrismSymphonyGoldenTests (8 tests: golden set, save byte r03-g03.save.damaged, kept solution r03-g03.save.badSolution, 100 witnesses through the core, tiers) pass; host-wave2 exit=0 (6 runs, 751 tests across Prism, Ripple, Helix; .autonomy/migration/checks/R03-G03-09.host-wave2.json); host-regression-serial exit=0 (17 tests, slowest 2.3 s)
- [X] T-R03G0309-013 [P] [US1] (agent G) `Scene/PrismSymphonyGolden.swift`: `PrismGolden` (`levels` ps-001, ps-021,
  ps-041, ps-061, ps-081; `heroLevel` ps-100; `tiers` 4; `beat` 0; `size` 256; `frames` from
  `GoldenFrameSet.frames`). — Verified 2026-12-04: PrismGolden (5 band levels × 4 tiers + hero ps-100, beat 0, 256) passes its golden-set tests; host-wave2 exit=0 (6 runs, 751 tests across Prism, Ripple, Helix; .autonomy/migration/checks/R03-G03-09.host-wave2.json); host-regression-serial exit=0 (17 tests, slowest 2.3 s)
- [X] T-R03G0309-014 [US1] (lead) Install T-010 … T-013; host `swift test --package-path Packages/ExperiencesRound03
  --filter PrismSymphony` (`--name host-regression`). — Verified 2026-12-04: T-010 … T-013 installed; host-wave2 exit=0 (6 runs, 751 tests across Prism, Ripple, Helix; .autonomy/migration/checks/R03-G03-09.host-wave2.json); host-regression-serial exit=0 (17 tests, slowest 2.3 s)

## Phase 4: US2 — The picture does not drift (P1)

- [X] T-R03G0309-015 [P] [US2] (agent H) `ExperienceTests/PrismSymphonyGoldenFrameTests.swift`: the manifest names
  every frame (`GoldenManifest.problems`); the 21 frames drawn by `PrismSymphonyLitDrawing` without the glow pass at
  the target settings, beat 0, their tier's look and the R03-G03-05 framing, 256 × 256, through `GoldenFrameRender`
  equal their pins (`VC_WRITE_GOLDENS` writes, `VC_WRITE_STILLS` writes PNGs); the 5 expanded shader sources
  (`vertex`, `fragment-voice`, `fragment-prism`, `fragment-ring`, `fragment-link`) equal their pins (`RECORD` prints a
  probe); alterations named on in-memory copies (missing, extra, malformed entry; `hero`; `shader fragment-prism`,
  counterexample 1). — Verified 2026-12-04: PrismSymphonyGoldenFrameTests (manifest, 21 frames, 5 shader pins fail-closed on RECORD, alterations named) pass on sim27-golden and sim26-golden exit=0 (.autonomy/migration/checks/R03-G03-09.sim{27,26}-golden.json)
- [X] T-R03G0309-016 [P] [US2] (agent H) `ExperienceTests/PrismSymphonyLookParityTests.swift`: 16 parity grids (voice,
  prism, ring sounded, link × tiers 0 … 3, 64 × 64 cells, every cell compared, `ParityGrid.worstError`) within 2/255;
  the existing cases unchanged. — Verified 2026-12-04: 16 parity grids (voice, prism, ring sounded, link × 4 tiers, 64 × 64) within 2/255 (worst 1/255) on both runtimes; sim27-golden and sim26-golden exit=0
- [X] T-R03G0309-017 [US2] (lead) Generate the manifest on sim-27.2 with `TEST_RUNNER_VC_WRITE_GOLDENS=1` and fill the
  shader pins; commit; run the golden and parity suites on sim-27.2 and sim-26.5 with stills (`--name sim27-golden`,
  `--name sim26-golden`). — Verified 2026-12-04: manifest (21 digests) and transcript generated with TEST_RUNNER_VC_WRITE_GOLDENS=1 (prism-write-goldens exit=65 on purpose: the write notes and 5 RECORD pins); pins filled; sim27-golden and sim26-golden exit=0
- [X] T-R03G0309-018 [US2] (lead) `python3 scripts/compare_stills.py --dir docs/apps/prism-symphony/stills-golden`
  (`--name stills`): worst difference at most 2/255. — Verified 2026-12-04: compare_stills.py: worst 0/255 limit 2/255 over 21 stills, both SHA256SUMS ok; stills exit=0 (.autonomy/migration/checks/R03-G03-09.stills.json)

## Phase 5: US3 — A real session works end to end (P1)

- [X] T-R03G0309-019 [P] [US3] (agent I) `ExperienceTests/PrismSymphonySessionTests.swift`: one host of the input view,
  the experience core (seed 0, ps-001), the guide panel and the lit drawing (tier 0, beat 0, 128 × 128) through the 12
  checkpoints of clarification 3; records with `SessionCheckpoint`, compares with `SessionTranscript.differences`,
  writes through `RegressionFixtures` under the switch; refusals leave the digest unchanged and are announced. — Verified 2026-12-04: PrismSymphonySessionTests: 12 checkpoints equal the pinned transcript; sim27-session and sim26-session exit=0 (.autonomy/migration/checks/R03-G03-09.sim{27,26}-session.json)
- [X] T-R03G0309-020 [US3] (lead) Generate the transcript on sim-27.2 with the switch, commit it; run on sim-27.2 and
  sim-26.5 (`--name sim27-session`, `--name sim26-session`). — Verified 2026-12-04: transcript generated on sim-27.2 with the switch (prism-write-goldens), committed; sim27-session and sim26-session exit=0

## Phase 6: US4 — Opening and closing never grows the game (P2)

- [X] T-R03G0309-021 [P] [US4] (agent J) `ExperienceTests/PrismSymphonyMemoryTests.swift`: 12 cycles of the lit and
  geometry drawings through `RenderMemoryCycle.run` inside `FootprintCycles.run` (3 frames at tier 0, warning, 1
  frame, close; 0 `gpuParts` after each warning and close; no leak); bound 16 × 1,048,576 bytes applied only with
  `PRISM_SYMPHONY_MEMORY_ISOLATED=1`. — Verified 2026-12-04: PrismSymphonyMemoryTests: 12 cycles, 0 gpuParts after each warning and close, footprint 28.71 → 28.89 MB (growth 0.18 MB, bound 16 MB, isolated); memory exit=0
- [X] T-R03G0309-022 [US4] (lead) Run the suite alone on sim-27.2 with `TEST_RUNNER_PRISM_SYMPHONY_MEMORY_ISOLATED=1`
  (`--name memory`). — Verified 2026-12-04: run alone on sim-27.2 with TEST_RUNNER_PRISM_SYMPHONY_MEMORY_ISOLATED=1; memory exit=0 (.autonomy/migration/checks/R03-G03-09.memory.json)

## Phase 7: US5 — The checks run on every change, from one shared implementation (P2)

- [X] T-R03G0309-023 [P] [US5] (agent J) `scripts/prism_symphony_regression.py`: settings for the shared runner (parts
  host, sim27, sim26, memory, stills; the golden suite alone with stills, then the other suites except memory; the
  memory suite alone) and a snippet of its script test class. — Verified 2026-12-04: scripts/prism_symphony_regression.py (settings for the shared runner; parts host, sim27, sim26, memory, stills) runs every part: prism-regression exit=0, all parts PASS (.autonomy/migration/checks/R03-G03-09.prism-regression.json)
- [X] T-R03G0309-024 [US5] (lead) `scripts/test_scripts.py`: the Prism class (dry-run plan, `--only`,
  `--skip-simulator`, pass, fail naming the part, NOT RUN for a missing runtime); script tests alone
  (`--name script-tests`). — Verified 2026-12-04: PrismSymphonyRegressionTests class (7 tests) in scripts/test_scripts.py; script-tests exit=0, run alone (.autonomy/migration/checks/R03-G03-09.script-tests.json)
- [X] T-R03G0309-025 [US5] (lead) Run the three commands (`--name prism-regression`, `--name ripple-regression`,
  `--name helix-regression`); CI's round-three host job runs the new host suites unfiltered. — Verified 2026-12-04: prism-regression, ripple-regression and helix-regression exit=0, every part PASS (Ripple and Helix with their package parts; stills unchanged); CI's round-three host job runs the host suites unfiltered (A5)

## Phase 8: Polish and cross-cutting

- [X] T-R03G0309-026 (lead) Every Prism suite on sim-27.2 and sim-26.5 (`--name sim27-all`, `--name sim26-all`). — Verified 2026-12-04: every Prism suite on sim-27.2 and sim-26.5 through the command's sim27 and sim26 parts (Core 107, Scene 171, Experience 35 + 4 golden tests per runtime, 0 failures) and the isolated memory part; prism-regression exit=0 on this commit (no duplicate run)
- [X] T-R03G0309-027 (lead) The reference regression in two chunks (`--name reference-1`, `--name reference-2`). — Verified 2026-12-04: reference-1 and reference-2 exit=0 (7/7 steps), 2026-12-04, .autonomy/migration/checks/R03-G03-09.reference-{1,2}.json
- [X] T-R03G0309-028 (lead) README R03-G03 row, `Packages/VisualCore/README.md` rows, `docs/automatedtesting.md`
  (the six lifts lesson); `validate_docs.py` and `validate_autocreator.py` (`--name docs`). — Verified 2026-12-04: README R03-G03 row (R03-G03-09 pass), Packages/VisualCore/README.md and Packages/VisualCoreRendering/README.md rows, docs/automatedtesting.md lesson and Last-updated line; validate_docs PASS; docs exit=0 (.autonomy/migration/checks/R03-G03-09.docs.json)
- [ ] T-R03G0309-029 [device] After ImplementationLock-100: frame time and memory at each tier on D1–D3 (SC-008).
- [X] T-R03G0309-030 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`--name catalog`) as the last closing step before seal and record. — Verified 2026-12-04: converge round 1 appended nothing; build_catalog --check exit=0, 2026-12-04, .autonomy/migration/checks/R03-G03-09.catalog.json

## Analysis amendment log (2026-12-04, speckit-analyze)

- A1 (T-019, FR-007; MEDIUM, underspecified): `PrismSymphonyPlay` refuses a stale tick (tick below `lastTick`) with
  cue `none`, silently by design (R03-G03-06), so the stale-tick checkpoint also opens the locked ps-002, refused
  `r03-g03.locked` with its text announced; the stale action uses tick `lastTick − 1`; with no presenter before
  X-R03-G03 the recorded accessibility value is the guide label plus each prism element's label and value (the
  input view's elements, `PrismSymphonyInputView`).
- A2 (T-010, T-011; LOW): curriculum entries are indexed from 0 (`index` 36 is ps-037: budget 8, fewest sets 3, turn
  count 5; `index` 99 is ps-100: budget 14, fewest sets 6, 12 turns); level ids come from the entry index + 1.
- A3 (T-011, T-012, FR-001; LOW): sets spent are read as `PrismSymphonyState.movesSpent` (each set is one move); the
  stored ±1 `turns` are checked only through the re-solve's turn count (part `turns`).
- A4 (T-016; LOW): the 16 new grids use the sounded ring; the unsounded ring stays in the R03-G03-05 cases, which keep
  their names and tolerance.
- A5 (T-025; LOW, as R03-G02-09 A5): CI's round-three host job runs `swift test --package-path
  Packages/ExperiencesRound03` unfiltered, so the new host suites run on every push without a workflow edit.

No CRITICAL or HIGH finding; coverage of FR-001 … 012 and SC-001 … 008 is 100 % (SC-008 by the [device] T-029).

## Dependencies

T-001 → T-002 → wave 1 (T-003 … T-005 in parallel) → T-006 → wave 2 (T-007, T-008 and T-010 … T-013, T-015, T-016,
T-019, T-021, T-023 in parallel) → T-009 (adoption) and T-014 (US1) → US2, US3, US4 (independent; they share the
fixtures folder of T-002) → US5 (needs the suites it runs) → Polish → T-030.

## Parallel examples

- Wave 1: A (T-003), B (T-004), C (T-005).
- Wave 2: D (T-007), E (T-008), F (T-010, T-011), G (T-012, T-013), H (T-015, T-016), I (T-019), J (T-021, T-023):
  seven agents against the installed wave-1 code.
- Simulator runs: sim-27.2 and sim-26.5 in parallel; the memory suite alone.

## Implementation strategy

The shared lifts with Ripple and Helix unchanged first (the riskiest), then MVP US1 (host regression), then US2 and
US3 (simulator goldens), US4, and US5 last, since its command runs the other parts.
