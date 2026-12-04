# Tasks: R03-G04-09 — Harmonic Archipelago: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-09 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; pushes batched at gate boundaries or about every 30 minutes,
  each after `python3 scripts/prepush_scan.py` passes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns every `Package.swift`, `scripts/experience_regression.py` (L10), the fixtures
    `HarmonicArchipelago/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, the stills under
    `docs/apps/harmonic-archipelago/stills-golden/`, the API baselines, `scripts/test_scripts.py` (agents hand over a
    snippet file), the package manifests, the documents, every run and every commit.
  - Wave 1 (shared lifts, research §D9): agent A `Packages/VisualCore/Sources/VisualCoreExperience/
    RegressionCheck.swift` (L2) and `GoldenFrameSet.swift` (L4) with `Tests/VisualCoreExperienceTests/
    RegressionCheckTests.swift` and a new `GoldenFrameSetProblemsTests.swift`; agent B new
    `Sources/VisualCoreTestSupport/CoreDriver.swift` (L1) and `RegressionExpect.swift` (L3, L5 `TierChecks`) with
    `Tests/VisualCoreTestSupportTests/CoreDriverTests.swift` and `RegressionExpectTests.swift`; agent C new
    `Sources/VisualCoreTestSupport/RegressionBodies.swift` (L6 `GoldenManifest.checkOrWrite`, `alterationProblems`,
    `ShaderSourcePins.check`; L8 `FootprintCycles.recordRun`; L9 `SessionTranscript.checkOrWrite`,
    `SessionCheckpoint.probe`) with `Tests/VisualCoreTestSupportTests/RegressionBodiesTests.swift`; agent D new
    `Packages/VisualCoreRendering/Sources/VisualCoreRendering/ParityScene.swift` and new
    `Packages/VisualCore/Sources/VisualCoreTestSupport/ParityGeometry.swift` (L7 `ParityGrid.normal`, `toViewer`) with
    `Tests/VisualCoreTestSupportTests/ParityGeometryTests.swift`.
  - Wave 2: agent E Prism adoption (`PrismSymphony/Core/PrismSymphonyRegression.swift`, its regression, golden,
    save, golden-frame, parity, session and memory test files, `scripts/prism_symphony_regression.py`); agent F
    Ripple adoption (the same files of `RippleClockwork`, `scripts/ripple_clockwork_regression.py`); agent G Helix
    adoption (the same files of `HarmonicHelix`, `scripts/harmonic_helix_regression.py`); agent H
    `Core/HarmonicArchipelagoRegression.swift`, `CoreTests/HarmonicArchipelagoRegressionTests.swift`; agent I
    `Scene/HarmonicArchipelagoGolden.swift`, `SceneTests/HarmonicArchipelagoGoldenTests.swift`,
    `SceneTests/HarmonicArchipelagoSaveTests.swift` (L1 adoption); agent J
    `ExperienceTests/HarmonicArchipelagoGoldenFrameTests.swift` and
    `ExperienceTests/HarmonicArchipelagoLookParityTests.swift`;
    agent K `ExperienceTests/HarmonicArchipelagoSessionTests.swift`; agent L
    `ExperienceTests/HarmonicArchipelagoMemoryTests.swift` and `scripts/harmonic_archipelago_regression.py`.
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Fixtures and seeds:** the R03-G04-03 curriculum and its 100 witnesses (seed 0); the R03-G04-08 save fixtures; the
  golden set of clarification 1; the session script of clarification 3. No test reads a clock or random source.
- **Earlier games' bytes:** Prism's, Ripple's and Helix's `ExperienceTests/Fixtures/*.json`, shader pins, curriculum
  pins, printed probes and script output are not regenerated; any difference is a defect of the lift.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/HarmonicArchipelago/`.

## Phase 1: Setup

- [X] T-R03G0409-001 Baseline: R03-G04-08 recorded pass at 47b642e19; ExperiencesRound03 at its recorded tests. Do
  not rerun on an unchanged commit. Re-read research §0 and §D9. — Verified 2026-12-04: R03-G04-08 recorded pass at 47b642e19; no rerun on the unchanged commit; research §0 and §D9 re-read
- [X] T-R03G0409-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `HarmonicArchipelagoCore` gains
  `VisualCoreExperience`; `HarmonicArchipelagoSceneTests` and `HarmonicArchipelagoExperienceTests` gain
  `VisualCoreTestSupport`; `HarmonicArchipelagoExperienceTests` gains `resources: [.copy("Fixtures")]`; seed
  `ExperienceTests/Fixtures/` with the two schema 1 fixtures (empty until generated). Expected: `swift build
  --build-tests --package-path Packages/ExperiencesRound03` (`--name host-build`). — Verified 2026-12-04: HarmonicArchipelagoCore gains VisualCoreExperience; Scene and Experience test targets gain VisualCoreTestSupport; ExperienceTests gains resources [.copy("Fixtures")]; two schema 1 fixtures seeded; host-build exit=0 (.autonomy/migration/checks/R03-G04-09.host-build.json)

## Phase 2: Foundational (shared lifts; block every story)

- [X] T-R03G0409-003 [P] (agent A) L2 `RegressionCheck.replay` (generic over the game's play: fresh play, the
  actions at ticks 0, 1, 2, …, the commit; true only when every action is accepted, the play is solved and the moves
  spent equal the expected count) and L4 `GoldenFrameSet.problems(frames:levels:tiers:heroLevel:tick:size:catalogIDs:)`
  (named problems for a wrong count, key, order, hero position, tick, size or a level outside the catalog); tests
  reproduce Prism's, Ripple's and Helix's replay results through closures and their golden-set shape checks.
  `///` on every public declaration. Expected: `swift test --package-path Packages/VisualCore --filter
  "RegressionCheck|GoldenFrameSet"` (`--name shared-host`, with T-004 … T-006). — Verified 2026-12-04: RegressionCheck.replay and GoldenFrameSet.problems installed; 66 lift tests pass on the host; run-check shared-host-lifts exit 0 (whole VisualCore host suite, 0 failures).
- [X] T-R03G0409-004 [P] (agent B) L1 `CoreDriver<Core: ExperienceCore>` (the tick counter, `act(_:_:)` returning the
  core's result, `must(_:_:)` recording a named problem on refusal, `digest(domain:)` over `DigestBuilder`,
  `watchToEnd(limit:)`); L3 `RegressionExpect` (`expected(level:parts:)`, `wellFormed(_:parts:)`,
  `flippedDigest(_:)` (last hex digit changed), `band(entries:band:size:check:)` printing `PROBE regression band=<n>`)
  and L5 `TierChecks.problems(cores:digest:save:)`; tests on a test-only core and on the earlier games' expected texts
  byte-equal. — Verified 2026-12-04: CoreDriver (+ WatchRun, a digest-free watchToEnd overload instead of a default throwing closure), RegressionExpect, TierChecks installed; shared-host-lifts exit 0.
- [X] T-R03G0409-005 [P] (agent C) L6 `GoldenManifest.checkOrWrite(digests:frames:pins:fixturePath:)` (compare, or
  write under `VC_WRITE_GOLDENS` and return the purposeful failure), `GoldenManifest.alterationProblems(frames:pins:)`
  (missing, extra, malformed entry, a changed hero digest named by key) and `ShaderSourcePins.check(sources:pins:)`
  (unrecorded pins as `PROBE shader <name> <sha>` lines, mismatches by name); L8 `FootprintCycles.recordRun(cycles:
  bound:isolatedKey:name:body:)`; L9 `SessionTranscript.checkOrWrite(checkpoints:pinned:fixturePath:)` and
  `SessionCheckpoint.probe`; tests on in-memory values and on the earlier games' committed fixtures (re-encoded
  byte-equal). — Verified 2026-12-04: RegressionBodies.swift (GoldenManifest, ShaderSourcePins, FootprintCycles, SessionCheckpoint, SessionTranscript bodies, printing through log:) installed; test fixture's hero pin made non-palindromic; shared-host-lifts exit 0.
- [X] T-R03G0409-006 [P] (agent D) L7 `ParityScene(fragment:name:setUniforms:)` in `VisualCoreRendering` (iOS,
  `@MainActor`; the full-screen quad, compile failure named, `gpuParts`) and `ParityGrid.normal(_:)`,
  `ParityGrid.toViewer(_:)` in `VisualCoreTestSupport` (the 64-cell angle grid of the earlier games, values equal to
  theirs); host tests for the geometry; the iOS scene through the games' simulator runs. — Verified 2026-12-04: ParityScene (VisualCoreRendering) and ParityGrid.normal/toViewer installed; ParityGeometryTests pass in shared-host-lifts exit 0; rendering-build-ios27-b exit 0 (sim-27.2 build). The scene's simulator use is proven in T-011/T-019.
- [X] T-R03G0409-007 (lead) L10 `Settings.for_game(...)` in `scripts/experience_regression.py` (the shared PACKAGE,
  SCHEME, PARTS, RUNTIMES, MEMORY_DESTINATION, MAX_SECONDS; suite lists from the module prefix; extras as
  arguments); install T-003 … T-006; `check_public_api.py --update` then check (`--name api`),
  `check_documented_api.py --sources Packages/VisualCore/Sources` (`--name documented-api`), the shared host tests
  (`--name shared-host`), VisualCoreRendering iOS build (`--name rendering-build`). — Verified 2026-12-04: Settings.for_game (commit 9fb1c4f80); VisualCoreTestSupportTests gains VisualCoreExperience and VisualCorePersistence; api-lifts exit 0 after --update (5,268 declarations), documented-api-lifts exit 0, shared-host-lifts exit 0, rendering-build-ios27-b exit 0 (the first rendering-build-ios27 run exit 2: --max-seconds is no longer an option).
- [X] T-R03G0409-008 [P] (agent E) Prism adoption: `PrismRegression` replays through `RegressionCheck.replay`; its
  regression, golden, save, golden-frame, parity, session and memory tests call L1, L3–L9 instead of their local
  copies (the local `LookParityScene`, `loadManifest`, `pins` and inline grid loops go); its script uses
  `Settings.for_game`. No fixture, pin, printed probe or script output changes. — Verified 2026-12-04: Prism regression, golden, save, golden-frame, parity, session and memory code on the lifts; adoption-host exit 0; adoption-sim27-prism-script and adoption-sim26-prism-script exit 0, adoption-memory-prism exit 0; no Prism fixture, pin or still changed (git status).
- [X] T-R03G0409-009 [P] (agent F) Ripple adoption, as T-008 for Ripple's files (the session finish keeps recording a
  failure after writing). — Verified 2026-12-04: Ripple as T-008 (parity forwarders normal/toViewer kept for the input tests); adoption-host exit 0; adoption-sim27-ripple-script, adoption-sim26-ripple-script, adoption-memory-ripple exit 0; no fixture changed.
- [X] T-R03G0409-010 [P] (agent G) Helix adoption, as T-008 for Helix's files (the session finish keeps returning
  after writing; the local wrappers at GoldenFrameTests 84-111 and 265-281 go). — Verified 2026-12-04: Helix as T-008 (local wrappers gone, pins() guard kept); adoption-host exit 0; adoption-sim27-helix-script, adoption-sim26-helix-script, adoption-memory-helix exit 0; no fixture changed.
- [X] T-R03G0409-011 (lead) Install T-008 … T-010; host `swift test --package-path Packages/ExperiencesRound03 --filter
  "PrismSymphony|RippleClockwork|HarmonicHelix"` (`--name adoption-host`); the three games' golden, golden-frame,
  parity, session and memory suites on sim-27.2 and sim-26.5 (`--name adoption-sim27`, `--name adoption-sim26`);
  `check_package_manifest.py --write` for the three experiences, then each check (`--name prism-package`,
  `--name ripple-package`, `--name helix-package`); `git diff --stat` shows no fixture of any of them. — Verified 2026-12-04: adoption-host exit 0 (761 tests); manifests written, prism-package, ripple-package-b, helix-package exit 0; the first combined runs (adoption-sim27/26-prism, -b) exit 65 with .readback because the memory suite ran beside the presenter and still suites (each passes alone); rerun per game script with memory alone: all exit 0.

## Phase 3: US1 — Every archipelago stays solvable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; alterations named. **Independent test**: the host suites.

- [X] T-R03G0409-012 [P] [US1] (agent H) `CoreTests/HarmonicArchipelagoRegressionTests.swift` (write first): the
  shipped catalog gives 0 failures, split by band (5 tests of 20 levels through `RegressionExpect.band`, each under
  10 s); 100 of 100 witnesses solve through `HarmonicArchipelagoPlay` in exactly their `tuneCount` tunes; each of the
  five catalog kinds (level geometry: a stepping stone removed; budget; witness target; witness tunes; curriculum
  digest) on an in-memory copy gives its named failure and no other level fails (counterexample 2: ha-037's budget
  7 → 3 gives `level ha-037 budget`); the regression pin equals the R03-G04-03 curriculum pin. — Verified 2026-12-04: HarmonicArchipelagoRegressionTests: 5 bands PROBE failures=0; 100/100 witnesses; geometry alteration PROBE ha-001 remove-stone-0; ha-037 budget 3 gives exactly budget + witness (a budget below the tunes refuses the last tune); run-check host-regression exit 0.
- [X] T-R03G0409-013 [P] [US1] (agent H) `Core/HarmonicArchipelagoRegression.swift`: `ArchipelagoRegression`
  (`pinnedCurriculumDigest`, `catalogItem`, `parts` witness, budget, fewest, tunes, unique, target, digest,
  `check(catalog:digest:)`, `check(entry:)`) on `RegressionCheck` and `RegressionCheck.replay`, re-solving at
  `HarmonicArchipelagoSolver.defaultBudget` (refused, undecided or unsolvable is `fewest`); the witness replays the
  stored tunes as `.tuneMode` / `.tunePhase(island:by:tick:)` at ticks 0, 1, 2, …, then `.commit`. `///` on every
  public declaration. — Verified 2026-12-04: ArchipelagoRegression on RegressionCheck and RegressionCheck.replay, parts witness, budget, fewest, tunes, unique, target, digest; host-regression exit 0.
- [X] T-R03G0409-014 [P] [US1] (agent I) `SceneTests/HarmonicArchipelagoGoldenTests.swift` (write first): the golden
  set (`GoldenFrameSet.problems` empty: 21 frames, keys `ha-001-t0` … `ha-081-t3` then `hero`, tick 0, size 256, hero
  ha-100); a changed save byte and an altered kept solution are refused by name (R03-G04-08 codes,
  `RegressionFixtures.flipped`); the 100 witnesses solve through `HarmonicArchipelagoExperienceCore` (`CoreDriver`)
  with the tunes spent exact; `TierChecks.problems` empty for tiers 0 … 3 (FR-008); `SaveTests` use `CoreDriver`
  instead of its local driver and digest helper, its 12 pinned save digests unchanged. — Verified 2026-12-04: HarmonicArchipelagoGoldenTests (6 tests: golden set, flipped save byte damaged, reversed kept tune badSolution, PROBE core-witness solved=100/100, 4 tiers, TierChecks empty); SaveTests on CoreDriver with its pins unchanged; host-regression exit 0.
- [X] T-R03G0409-015 [P] [US1] (agent I) `Scene/HarmonicArchipelagoGolden.swift`: `ArchipelagoGolden` (`levels`
  ha-001, ha-021, ha-041, ha-061, ha-081; `heroLevel` ha-100; `tiers` 4; `beat` 0; `size` 256; `frames` from
  `GoldenFrameSet.frames`). — Verified 2026-12-04: ArchipelagoGolden (levels ha-001/021/041/061/081, hero ha-100, 4 tiers, beat 0, size 256, 21 GoldenFrameSet frames); host-regression exit 0.
- [X] T-R03G0409-016 [US1] (lead) Install T-012 … T-015; host `swift test --package-path Packages/ExperiencesRound03
  --filter HarmonicArchipelago` (`--name host-regression`). — Verified 2026-12-04: run-check host-regression exit 0 (swift test --filter HarmonicArchipelago: 296 tests in 24 suites on the first compile).

## Phase 4: US2 — The picture does not drift (P1)

- [X] T-R03G0409-017 [P] [US2] (agent J) `ExperienceTests/HarmonicArchipelagoGoldenFrameTests.swift`: the manifest
  names every frame; the 21 frames drawn by `HarmonicArchipelagoLitDrawing` without the glow pass at the target
  settings, beat 0 (membrane tick 0), their tier's look and the R03-G04-05 framing, 256 × 256, through
  `GoldenFrameRender` and `GoldenManifest.checkOrWrite` equal their pins; the 5 expanded shader sources (`vertex`,
  `fragment-island`, `fragment-membrane`, `fragment-stone`, `fragment-storm`) pass `ShaderSourcePins.check` (`RECORD`
  prints a probe); `GoldenManifest.alterationProblems` names missing, extra and malformed entries, `hero` and
  `shader fragment-membrane` (counterexample 1). — Verified 2026-12-04: HarmonicArchipelagoGoldenFrameTests (naming, 21 frames, 5 shader pins, alterations named); a String + String Comment fixed in the parity file; sim27-all and sim26-all exit 0 (4 golden-frame tests pass on each).
- [X] T-R03G0409-018 [P] [US2] (agent J) `ExperienceTests/HarmonicArchipelagoLookParityTests.swift`: 16 parity grids
  (island, membrane held, stone, storm × tiers 0 … 3, 64 × 64 cells, every cell compared) through `ParityScene`,
  `ParityGrid.normal` / `toViewer` and `ParityGrid.worstError` within 2/255; the local `LookParityScene` and
  `worstError` go; the existing cases keep their names, tolerance and results. — Verified 2026-12-04: LookParityTests on ParityScene and ParityGrid; 16 tier grids (island, membrane-held, stone, storm × t0-t3) PROBE look-parity … 0 on sim-27.2; existing cases unchanged (all 0); sim27-all and sim26-all exit 0.
- [X] T-R03G0409-019 [US2] (lead) Generate the manifest on sim-27.2 with `TEST_RUNNER_VC_WRITE_GOLDENS=1` and fill the
  shader pins; commit; run the golden and parity suites on sim-27.2 and sim-26.5 with stills (`--name sim27-golden`,
  `--name sim26-golden`). — Verified 2026-12-04: manifest written with TEST_RUNNER_VC_WRITE_GOLDENS=1 on sim-27.2 (21 frames); 5 shader pins filled from the PROBE shader-digest lines; sim27-all exit 0 and sim26-all exit 0 (golden suite alone with stills, then the other suites).
- [X] T-R03G0409-020 [US2] (lead) `python3 scripts/compare_stills.py --dir
  docs/apps/harmonic-archipelago/stills-golden` (`--name stills`): worst difference at most 2/255. — Verified 2026-12-04: run-check stills exit 0: worst 0/255 (limit 2/255) over 21 stills, iOS 27.2 against iOS 26.5.

## Phase 5: US3 — A real session works end to end (P1)

- [X] T-R03G0409-021 [P] [US3] (agent K) `ExperienceTests/HarmonicArchipelagoSessionTests.swift`: one host of the
  input view, the experience core (seed 0, ha-001, `CoreDriver`), the guide panel and the lit drawing (tier 0, beat 0,
  128 × 128) through the 12 checkpoints of clarification 3 (`fresh`, `tutorial`, `stale`, `twist`, `voiceover`,
  `check`, `undo`, `solve`, `save`, `restore`, `watch-start`, `watch-end`); records with `SessionCheckpoint` and
  `SessionCheckpoint.probe`, compares or writes with `SessionTranscript.checkOrWrite`; refusals leave the digest
  unchanged and are announced. — Verified 2026-12-04: HarmonicArchipelagoSessionTests: one host through the 12 checkpoints (stale refused staleTick then locked ha-002; check leaves the play blocked, A2 corrected); sim27-all and sim26-all exit 0 against the written transcript.
- [X] T-R03G0409-022 [US3] (lead) Generate the transcript on sim-27.2 with the switch, commit it; run on sim-27.2 and
  sim-26.5 (`--name sim27-session`, `--name sim26-session`). — Verified 2026-12-04: transcript written on sim-27.2 with the switch (12 checkpoints); sim27-all and sim26-all exit 0 (the session suite is in the second chunk of each).

## Phase 6: US4 — Opening and closing never grows the game (P2)

- [X] T-R03G0409-023 [P] [US4] (agent L) `ExperienceTests/HarmonicArchipelagoMemoryTests.swift`: 12 cycles of the lit
  and geometry drawings through `RenderMemoryCycle.run` inside `FootprintCycles.recordRun` (3 frames at tier 0,
  warning, 1 frame, close; 0 `gpuParts` after each warning and close; no leak); bound 16 × 1,048,576 bytes applied
  only with `HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED=1`. — Verified 2026-12-04: HarmonicArchipelagoMemoryTests on FootprintCycles.recordRun and RenderMemoryCycle; passes unbounded in sim27-all and sim26-all.
- [X] T-R03G0409-024 [US4] (lead) Run the suite alone on sim-27.2 with
  `TEST_RUNNER_HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED=1` (`--name memory`). — Verified 2026-12-04: run-check memory exit 0 (TEST_RUNNER_HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED=1, sim-27.2): footprint 30,312,728 at cycle 1, 30,509,336 from cycle 2, growth 0.19 MB of the 16 MB bound.

## Phase 7: US5 — The checks run on every change, from one shared implementation (P2)

- [X] T-R03G0409-025 [P] [US5] (agent L) `scripts/harmonic_archipelago_regression.py`: `Settings.for_game` settings
  (parts host, sim27, sim26, memory, stills; the golden suite alone with stills, then the other suites except memory;
  the memory suite alone) and a snippet of its script test class. — Verified 2026-12-04: written by the lead (not agent L) at 9fb1c4f80: Settings.for_game with parts host, sim27, sim26, memory, stills; the golden suite alone with stills, the other suites, the memory suite alone; run-check script-tests-scripts exit 0.
- [X] T-R03G0409-026 [US5] (lead) `scripts/test_scripts.py`: the Archipelago class (dry-run plan, `--only`,
  `--skip-simulator`, pass, fail naming the part, NOT RUN for a missing runtime) and a `Settings.for_game` test; the
  earlier classes unchanged; script tests alone (`--name script-tests`). — Verified 2026-12-04: HarmonicArchipelagoRegressionTests (7 tests: dry-run plan, --only, for_game reproducing the three earlier games' Settings) in scripts/test_scripts.py; run-check script-tests-scripts exit 0 (whole script suite, ledger tree unchanged).
- [X] T-R03G0409-027 [US5] (lead) Run the four commands (`--name archipelago-regression`, `--name prism-regression`,
  `--name ripple-regression`, `--name helix-regression`; the earlier three with `--only host`); CI's round-three host
  jobs run the new host suites. — Verified 2026-12-04: archipelago-regression exit 0 (host, sim27, sim26, memory, stills); prism-regression, ripple-regression, helix-regression exit 0 (--only host); CI's round-three host job runs ExperiencesRound03 unfiltered, so the new suites run there.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0409-028 (lead) Every Archipelago suite on sim-27.2 and sim-26.5 (`--name sim27-all`, `--name sim26-all`). — Verified 2026-12-04: run-check sim27-all exit 0 and sim26-all exit 0 (harmonic_archipelago_regression.py --only sim27 / --only sim26: the golden suite alone with stills, then 338 tests of the other suites on each runtime).
- [X] T-R03G0409-029 (lead) Closing checks: ci-local a/b (`swift test --package-path Packages/ExperiencesRound03
  --filter HarmonicArchipelago`, `--filter 'HarmonicHelix|PrismSymphony|RippleClockwork'`), `vc-host`
  (`swift test --package-path Packages/VisualCore`), the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`), `check_package_manifest.py --experience r03-g04.harmonic-archipelago` if a manifest exists. — Verified 2026-12-04: ci-local-a and ci-local-b exit 0, vc-host exit 0, reference-1 and reference-2 exit 0; Archipelago has no package manifest yet (registered at X-R03-G04), so no manifest check.
- [X] T-R03G0409-030 (lead) README R03-G04 row, `Packages/VisualCore/README.md` rows, `docs/automatedtesting.md`
  (the ten lifts lesson); `validate_docs.py` and `validate_autocreator.py` (`--name docs`). — Verified 2026-12-04: README R03-G04 row (R03-G04-09), VisualCore and VisualCoreRendering README rows (CoreDriver … ParityScene), docs/automatedtesting.md lessons (ten lifts, rethrows default closure, palindrome digest, memory beside presenter .readback); run-check docs (validate_docs) exit 0 and autocreator (validate_autocreator) exit 0.
- [ ] T-R03G0409-031 [device] After ImplementationLock-100: frame time and memory at each tier on D1–D3 (SC-008).
- [X] T-R03G0409-032 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`--name catalog`) as the last closing step before seal and record. — Verified 2026-12-04: speckit-converge round 1 appended nothing (FR-001…012, SC-001…007 met; T-031 device stays open); run-check catalog exit 0 as the last closing step.

## Analysis amendment log (2026-12-04, speckit-analyze)

- A1 (T-021, FR-007; MEDIUM, underspecified): `HarmonicArchipelagoPlay` refuses a stale tick (tick below `lastTick`)
  with cue `none`, silently by design (R03-G04-01), so the `stale` checkpoint also opens the locked ha-002, refused
  `r03-g04.locked` with its text announced; the stale action uses tick `lastTick − 1`; with no presenter before
  X-R03-G04 the recorded accessibility value is the guide label plus each island element's label and value (the
  input view's elements, `HarmonicArchipelagoInputView`).
- A2 (T-021, spec clarification 3; LOW): ha-001's witness is mode +1 then phase +1 twice on island 0 (3 tunes, budget
  7). The `twist` checkpoint is one phase +1, `voiceover` the mode +1, `check` a commit that does not solve: the play
  is `blocked` (corrected at implement: it ends `failed` only when the moves reach the budget, 2 of 7 here) and the
  status names its first failure (the judge's reason order, not necessarily a missed stone); `undo` returns to
  playing; `solve` is the second phase +1 and a commit. The spec's "(the status names the missed stone)" is read as
  "names the first failure".
- A3 (T-012; LOW): the level-geometry alteration is taken from a fixed list (remove one cutting stone or storm volume,
  then move one stone) on band levels in index order; the test uses the first alteration whose failures are non-empty
  and all on that level (`unique`, `fewest`, `tunes`, `target` or `witness`), and prints `PROBE geometry-alteration
  <level> <kind>` so the choice is pinned by the run, not guessed.
- A4 (T-004; LOW): `CoreDriver` is generic over the shared `ExperienceCore` protocol (`apply(_:) -> ActionResult`)
  and builds digests with the shared `DigestBuilder`; the games' local `act`, `must` and `digest` helpers (Prism
  SaveTests 53-60, 187) have exactly these shapes.
- A5 (T-027; LOW, as R03-G03-09 A5): CI's round-three host job runs `swift test --package-path
  Packages/ExperiencesRound03` unfiltered, so the new Archipelago host suites run on every push without a workflow
  edit.

No CRITICAL or HIGH finding; coverage of FR-001 … 012 and SC-001 … 008 is 100 % (SC-008 by the [device] T-031).

## Dependencies

T-001 → T-002 → wave 1 (T-003 … T-006 in parallel) → T-007 → wave 2 (T-008 … T-010 and T-012 … T-015, T-017, T-018,
T-021, T-023, T-025 in parallel) → T-011 (adoption) and T-016 (US1) → US2, US3, US4 (independent; they share the
fixtures folder of T-002) → US5 (needs the suites it runs) → Polish → T-032.

## Parallel examples

- Wave 1: A (T-003), B (T-004), C (T-005), D (T-006).
- Wave 2: E (T-008), F (T-009), G (T-010), H (T-012, T-013), I (T-014, T-015), J (T-017, T-018), K (T-021),
  L (T-023, T-025): eight agents against the installed wave-1 code.
- Simulator runs: sim-27.2 and sim-26.5 in parallel; the memory suite alone.

## Implementation strategy

The shared lifts with the three earlier games unchanged first (the riskiest), then MVP US1 (host regression), then
US2 and US3 (simulator goldens), US4, and US5 last, since its command runs the other parts.
