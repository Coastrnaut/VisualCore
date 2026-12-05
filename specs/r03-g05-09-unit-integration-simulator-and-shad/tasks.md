# Tasks: R03-G05-09 — Color Alchemy Spires: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-09 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; pushes batched at gate boundaries or about every 30 minutes,
  each after `python3 scripts/prepush_scan.py` passes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns every `Package.swift`, `scripts/experience_regression.py`, `scripts/test_scripts.py` (the M7
    `GameRegressionScriptCase` mixin; agents hand over a snippet file), the fixtures
    `ColorAlchemySpires/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, the stills under
    `docs/apps/color-alchemy-spires/stills-golden/`, the API baselines, the package manifests, the documents, every
    run and every commit.
  - Wave 1 (Spires' own files and the shared lifts, research §D9): agent A
    `Core/ColorAlchemySpiresRegression.swift` and `CoreTests/ColorAlchemySpiresRegressionTests.swift`; agent B
    `Scene/ColorAlchemySpiresGolden.swift` and `SceneTests/ColorAlchemySpiresGoldenTests.swift`; agent C
    `ExperienceTests/ColorAlchemySpiresGoldenFrameTests.swift`; agent D
    `ExperienceTests/ColorAlchemySpiresLookParityTests.swift`; agent E
    `ExperienceTests/ColorAlchemySpiresSessionTests.swift`; agent F
    `ExperienceTests/ColorAlchemySpiresMemoryTests.swift` and `scripts/color_alchemy_spires_regression.py`; agent G
    new `Packages/VisualCore/Sources/VisualCoreTestSupport/GoldenFrameSuite.swift` (M1), `ParityInspect.swift` (M2
    `ParityGrid.inspect`) and `RegressionKeys.swift` (M4 `RegressionExpect.pair|parts|digestAlterationProblems`, M5
    `FootprintCycles.isolatedKey(game:)`) with their tests under `Tests/VisualCoreTestSupportTests/`;
    agent H new `Sources/VisualCoreTestSupport/PuzzleSaveAlteration.swift` (M3 `refusal`, `flippedByteProblems`,
    `keptProblems`), `CoreDriverWitness.swift` (M3 `CoreDriver.witnessRun`), `PuzzleSessionScript.swift` (M6
    `PuzzleSessionHosting`, `saveRestoreWatch`, `staleAndLocked`) with their tests; agent I new
    `Packages/VisualCoreRendering/Sources/VisualCoreRendering/PuzzleMemoryCycles.swift` (M5 `run(name:prepare:
    drawings:)`, iOS) and its host-compilable part's test.
  - Wave 2 (adoption on the installed wave-1 code): agent J Archipelago (`HarmonicArchipelago/Core/…Regression.swift`
    for the inline replay, its CoreTests regression, SceneTests golden and save, ExperienceTests golden-frame, parity,
    session, memory, guide and persistence-still test files); agent K Prism (the same files of `PrismSymphony`);
    agent L Ripple (the same files of `RippleClockwork`); agent M Helix (the same files of `HarmonicHelix`, M1, M2,
    M4, M5, M8 only).
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Fixtures and seeds:** the R03-G05-03 curriculum and its 100 witnesses (seed 0, pin 9b05a9f4…84a3); the R03-G05-08
  save fixtures; the golden set of clarification 1; the session script of clarification 3. No test reads a clock or
  random source.
- **Earlier games' bytes:** Archipelago's, Prism's, Ripple's and Helix's `ExperienceTests/Fixtures/*.json`, shader
  pins, curriculum pins, printed probes, transcripts and script output are not regenerated; any difference is a defect
  of the lift.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/ColorAlchemySpires/`.

## Phase 1: Setup

- [X] T-R03G0509-001 Baseline: R03-G05-08 recorded pass; ExperiencesRound03 at its recorded tests. Do not rerun on an
  unchanged commit. Re-read research §0, P1 and §D9. — Verified 2026-12-05: Verified 2026-12-05: R03-G05-08 recorded
  pass at 6109c6320; no rerun on the unchanged commit; research §0, P1 and §D9 re-read
- [X] T-R03G0509-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `ColorAlchemySpiresCore` gains
  `VisualCoreExperience`; `ColorAlchemySpiresExperienceTests` gains `resources: [.copy("Fixtures")]`; seed
  `ExperienceTests/Fixtures/` with the two schema 1 fixtures (empty until generated). Expected: `swift build
  --build-tests --package-path Packages/ExperiencesRound03` (`--name host-build`). — Verified 2026-12-05: Verified
  2026-12-05: ColorAlchemySpiresCore gains VisualCoreExperience; ExperienceTests gains resources [.copy("Fixtures")];
  two schema 1 fixtures seeded; host-build exit=0 (.autonomy/migration/checks/R03-G05-09.host-build.json)

## Phase 2: Foundational (shared lifts and adoption; block every story)

- [X] T-R03G0509-003 [P] (agent G) M1 `GoldenFrameSuite` (`keyTiers(_:)`, `wanted(_:)`, `pinsOrIssue(bundle:)`,
  `shaderSources(vertex:fragments:)`, `committedPins(bundle:writing:)`), M2 `ParityGrid.inspect(pixels:width:height:
  grid:expected:tolerance:name:probe:) -> (worst: Int?, problems: [String])` (the probe label passed in), M4
  `RegressionExpect.pair`, `parts(_:level:)`, `digestAlterationProblems(check:)`, M5 `FootprintCycles.isolatedKey(
  game:)`; host tests reproduce the four games' values and probe texts byte-equal. `///` on every public declaration.
  Expected: `swift test --package-path Packages/VisualCore --filter "GoldenFrameSuite|ParityInspect|RegressionExpect|
  FootprintCycles"` (part of `--name shared-host`, T-006). — Verified 2026-12-05: Verified 2026-12-05: GoldenFrameSuite,
  ParityGrid.inspect, RegressionExpect.pair|parts|digestAlterationProblems with RegressionCurriculum,
  FootprintCycles.isolatedKey(game:) installed; 18 lift tests pass (isolated keys and bundle pins equal the four
  games'); shared-host exit 0
- [X] T-R03G0509-004 [P] (agent H) M3 `PuzzleSaveAlteration.refusal(_:catalog:)`, `flippedByteProblems` (Prism's extra
  `quote + 1` position as an argument), `keptProblems` (the "alter one action" step as a closure) and
  `CoreDriver.witnessRun` (controls per move as a closure); M6 `PuzzleSessionHosting` (core, fresh host,
  `checkpoint(name:)`), `PuzzleSessionScript.saveRestoreWatch` and `staleAndLocked`; generic over `PuzzleSessionGame` /
  `PuzzleExperienceCore`; host tests on a test-only puzzle core. `///` on every public declaration. Expected: part of
  `--name shared-host`. — Verified 2026-12-05: Verified 2026-12-05: PuzzleSaveAlteration, CoreDriver.witnessRun
  (WitnessMove, WitnessRunReport), PuzzleSessionHosting, PuzzleSessionTail,
  PuzzleSessionScript.staleAndLocked|saveRestoreWatch installed with a test-only tally puzzle; 19 tests pass;
  VisualCoreTestSupportTests gains VisualCoreSimulation; shared-host exit 0
- [X] T-R03G0509-005 [P] (agent I) M5 `PuzzleMemoryCycles.run(name:prepare:drawings:)` in `VisualCoreRendering` (iOS,
  `@MainActor`; the cycle constants, the `cycle(_:gpuParts:label:)` wrapper, prepare and tier set, inside
  `FootprintCycles.recordRun` with the bound applied only under `isolatedKey(game:)`); proven through the games'
  simulator memory suites. Expected: VisualCoreRendering iOS build (`--name rendering-build`). — Verified 2026-12-05:
  Verified 2026-12-05: PuzzleMemoryCycles (VisualCoreRendering; frame and record closures, since the shipped library
  cannot depend on test support; withoutActuallyEscaping for prepare) and 4 simulator tests; rendering-build-b and
  rendering-build-c exit 0 on sim-27.2 (the first rendering-build exit 65: non-escaping prepare captured)
- [X] T-R03G0509-006 (lead) Install T-003 … T-005; `check_public_api.py --update` then check (`--name api`),
  `check_documented_api.py --sources Packages/VisualCore/Sources` (`--name documented-api`), `swift test --package-path
  Packages/VisualCore` (`--name shared-host`), VisualCoreRendering iOS build (`--name rendering-build`); M7
  `GameRegressionScriptCase` mixin in `scripts/test_scripts.py` with the four classes (5715, 5954, 6092, 6231) keeping
  their names and test ids; script tests alone (`--name script-tests-mixin`). — Verified 2026-12-05: Verified
  2026-12-05: lifts installed; api exit 0 after --update, documented-api exit 0, shared-host exit 0 (whole VisualCore
  host suite), rendering-build-c exit 0; M7 GameRegressionScriptCase mixin with the four classes' test ids unchanged (29
  tests), script-tests-mixin exit 0
- [X] T-R03G0509-007 [P] (agent J) Archipelago adoption: the inline replay (Regression 215-242) on
  `RegressionCheck.replay`; regression tests on M4; Scene golden and save tests on M3; golden-frame tests on M1; parity
  on M2; session tail and step 3 on M6; memory on M5; `GuideTests:194` and `PersistenceStillTests:162` on
  `RegressionFixtures.stillsFolder` (M8). No fixture, pin, printed probe or script output changes. — Verified
  2026-12-05: installed (commit 3c9106aab); host suites pass (`R03-G05-09.adoption-host-b`, exit 0); sim27, sim26,
  memory and stills parts pass with stills 0/255 (`R03-G05-09.adoption-archipelago-sim27`, `-sim26`, `-memory`,
  `-stills`); no fixture changed since f0059dbef.
- [X] T-R03G0509-008 [P] (agent K) Prism adoption, as T-007 for Prism's files (its stills reads on M8). — Verified
  2026-12-05: installed (commit 9cf08ebc4); host (`R03-G05-09.adoption-host-a`), sim27, sim26, memory and stills 0/255
  (`R03-G05-09.adoption-prism-*`) pass; no fixture changed.
- [X] T-R03G0509-009 [P] (agent L) Ripple adoption, as T-007 for Ripple's files. — Verified 2026-12-05: installed
  (commit 9cf08ebc4); host (`R03-G05-09.adoption-host-b`), sim27, sim26, memory and stills 0/255
  (`R03-G05-09.adoption-ripple-*`) pass; no fixture changed.
- [X] T-R03G0509-010 [P] (agent M) Helix adoption of M1, M2, M4, M5 and M8 only (Helix is not a `PuzzleExperienceCore`;
  its session tail and witness run stay). — Verified 2026-12-05: installed (commit 90cf5ce72); host
  (`R03-G05-09.adoption-host-a`), sim27, sim26, memory and stills 0/255 (`R03-G05-09.adoption-helix-*`) pass; no fixture
  changed.
- [X] T-R03G0509-011 (lead) Install T-007 … T-010; host halves `swift test --package-path Packages/ExperiencesRound03
  --filter "HarmonicHelix|PrismSymphony"` and `--filter "RippleClockwork|HarmonicArchipelago"` (`--name
  adoption-host-a`, `--name adoption-host-b`); each earlier game's regression command (sim27, sim26, memory, stills)
  with the memory suite alone (`--name adoption-<game>-sim27`, `-sim26`, `-memory`); `check_package_manifest.py --write`
  for every experience whose packaged file changed, then each check (`--name <game>-package`); `git diff --stat` shows
  no fixture of any of them. — Verified 2026-12-05: `R03-G05-09.adoption-host-a` (92 and 122 tests) and
  `.adoption-host-b` (120 and 186 tests) exit 0; 16 adoption simulator, memory and stills checks exit 0; four manifests
  rewritten (commit 5eb262ba2) and checked (`R03-G05-09.<game>-package`, exit 0); git diff --stat f0059dbef~1 shows only
  the package manifests, no fixture.

## Phase 3: US1 — Every spire stays solvable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; alterations named. **Independent test**: the host suites.

- [X] T-R03G0509-012 [P] [US1] (agent A) `CoreTests/ColorAlchemySpiresRegressionTests.swift` (write first): the shipped
  catalog gives 0 failures, split by band (5 tests of 20 levels through `RegressionExpect.band`, each under 10 s); 100
  of 100 witnesses solve through `ColorAlchemySpiresPlay` in exactly their `moveCount` moves; each of the five catalog
  kinds (level layout; budget; witness target; witness moves; curriculum digest) on an in-memory copy gives its named
  failure and no other level fails (counterexample 2: cas-037 budget 6 → 2 gives `level cas-037 budget` and `level
  cas-037 witness`, research D2); the digest alteration through `RegressionExpect.digestAlterationProblems`; the
  regression pin equals the R03-G05-03 curriculum pin. — Verified 2026-12-05: installed; host `swift test --filter
  ColorAlchemySpires` passes, 124 and 195 tests (`R03-G05-09.host-regression`, exit 0).
- [X] T-R03G0509-013 [P] [US1] (agent A) `Core/ColorAlchemySpiresRegression.swift`: `SpireRegression`
  (`pinnedCurriculumDigest`, `catalogItem`, `parts` witness, budget, fewest, moves, unique, target, digest,
  `check(catalog:digest:)`, `check(entry:)`) on `RegressionCheck` and `RegressionCheck.replay`; re-solve at
  `ColorAlchemySpiresSolver.defaultBudget` (refused, undecided or unsolvable is `fewest`); the witness replays `[cell,
  kind]` as `.place(cell:kind:tick:)` and `[cell, -1]` as `.lift(cell:tick:)` at ticks 0, 1, 2, …, then `.commit`. `///`
  on every public declaration. — Verified 2026-12-05: installed; host `swift test --filter ColorAlchemySpires` passes,
  124 and 195 tests (`R03-G05-09.host-regression`, exit 0).
- [X] T-R03G0509-014 [P] [US1] (agent B) `SceneTests/ColorAlchemySpiresGoldenTests.swift` (write first): the golden set
  (`GoldenFrameSet.problems` empty: 21 frames, keys `cas-001-t0` … `cas-081-t3` then `hero`, tick 0, size 256, hero
  cas-100); a changed save byte and an altered kept solution refused by name (R03-G05-08 codes, through
  `PuzzleSaveAlteration`); the 100 witnesses solve through `ColorAlchemySpiresExperienceCore` (`CoreDriver.witnessRun`)
  with the moves spent exact; `TierChecks.problems` empty for tiers 0 … 3 (FR-008). — Verified 2026-12-05: installed;
  host `swift test --filter ColorAlchemySpires` passes, 124 and 195 tests (`R03-G05-09.host-regression`, exit 0).
- [X] T-R03G0509-015 [P] [US1] (agent B) `Scene/ColorAlchemySpiresGolden.swift`: `SpireGolden` (`levels` cas-001,
  cas-021, cas-041, cas-061, cas-081; `heroLevel` cas-100; `tiers` 4; `beat` 0; `size` 256; `frames` from
  `GoldenFrameSet.frames`). — Verified 2026-12-05: installed; host `swift test --filter ColorAlchemySpires` passes, 124
  and 195 tests (`R03-G05-09.host-regression`, exit 0).
- [X] T-R03G0509-016 [US1] (lead) Install T-012 … T-015; host `swift test --package-path Packages/ExperiencesRound03
  --filter ColorAlchemySpires` (`--name host-regression`). — Verified 2026-12-05: `R03-G05-09.host-regression` exit 0
  (124 tests in 10 suites, 195 tests in 17 suites).

## Phase 4: US2 — The picture does not drift (P1)

- [X] T-R03G0509-017 [P] [US2] (agent C) `ExperienceTests/ColorAlchemySpiresGoldenFrameTests.swift` on
  `GoldenFrameSuite`: the manifest names every frame; the 21 frames drawn by `ColorAlchemySpiresLitDrawing` without the
  glow pass at the stored target, beat 0, clues off, no highlight, their tier's look and the R03-G05-05 framing, 256 ×
  256, through `GoldenFrameRender` and `GoldenManifest.checkOrWrite` equal their pins; the 11 expanded shader sources
  (`vertex`, `backdrop-vertex`, `fragment-0` … `fragment-8`) pass `ShaderSourcePins.check` (`RECORD` prints a probe);
  `GoldenManifest.alterationProblems` names missing, extra and malformed entries, `hero` and a shader pin
  (counterexample 1). — Verified 2026-12-05: 21 frames equal their pins and 11 shader pins pass on sim-27.2 and sim-26.5
  (`R03-G05-09.sim27-golden`, `.sim26-golden`, `.sim27-all`, `.sim26-all`, exit 0).
- [X] T-R03G0509-018 [P] [US2] (agent D) `ExperienceTests/ColorAlchemySpiresLookParityTests.swift`: the 28 tier grids
  (stone, glass turn 4, tip, rock, beam held hue 3 beat 0, emitter held, receiver held × tiers 0 … 3, 64 × 64 cells,
  every cell compared) within 2/255: tier 0 is the existing R03-G05-05 case of each class and tier 3 of glass the
  existing `glass-tier3`; the 20 others are new cases `<class>-tier<t>` through `ParityScene` and `ParityGrid.inspect`;
  the existing cases keep their names, tolerance and results. — Verified 2026-12-05: 28 tier grids within 2/255 on
  sim-27.2 and sim-26.5, existing cases unchanged (`R03-G05-09.sim27-golden`, `.sim26-golden`, `.sim27-all`,
  `.sim26-all`, exit 0).
- [X] T-R03G0509-019 [US2] (lead) Generate the manifest on sim-27.2 with `TEST_RUNNER_VC_WRITE_GOLDENS=1` and fill the
  11 shader pins; commit; run the golden and parity suites on sim-27.2 and sim-26.5 with stills (`--name sim27-golden`,
  `--name sim26-golden`). — Verified 2026-12-05: manifest written on sim-27.2 with the switch, 11 pins filled (commit
  026036afd); golden and parity suites pass on both runtimes (`R03-G05-09.sim27-golden`, `.sim26-golden`, exit 0).
- [X] T-R03G0509-020 [US2] (lead) `python3 scripts/compare_stills.py --dir docs/apps/color-alchemy-spires/stills-golden`
  (`--name stills`): worst difference at most 2/255. — Verified 2026-12-05: worst 0/255, limit 2/255, over 21 stills
  (`R03-G05-09.stills-b`, exit 0; the first `stills` run failed because a relative stills path wrote nothing).

## Phase 5: US3 — A real session works end to end (P1)

- [X] T-R03G0509-021 [P] [US3] (agent E) `ExperienceTests/ColorAlchemySpiresSessionTests.swift`: one host of the input
  view, the experience core (seed 0, cas-001, `CoreDriver`), the guide panel and the lit drawing (tier 0, beat 0, 128 ×
  128) through the 12 checkpoints of clarification 3 (`fresh`, `tutorial`, `stale`, `carry`, `voiceover`, `check`,
  `undo`, `solve`, `save`, `restore`, `watch-start`, `watch-end`); `stale` and the tail through
  `PuzzleSessionScript.staleAndLocked` and `saveRestoreWatch`; records with `SessionCheckpoint`, compares or writes with
  `SessionTranscript.checkOrWrite`; refusals leave the digest unchanged and are announced. — Verified 2026-12-05: the 12
  checkpoints run through `PuzzleSessionScript.staleAndLocked` and `saveRestoreWatch`; the stale refusal
  `action.rule.r03-g05.locked` leaves the digest unchanged (`R03-G05-09.sim27-session`, `.sim26-session`, exit 0).
- [X] T-R03G0509-022 [US3] (lead) Generate the transcript on sim-27.2 with the switch, commit it; run on sim-27.2 and
  sim-26.5 (`--name sim27-session`, `--name sim26-session`). — Verified 2026-12-05: transcript of 12 checkpoints written
  on sim-27.2 with the switch (commit 251710f24); equal on sim-27.2 and sim-26.5 (`R03-G05-09.sim27-session`,
  `.sim26-session`, exit 0).

## Phase 6: US4 — Opening and closing never grows the game (P2)

- [X] T-R03G0509-023 [P] [US4] (agent F) `ExperienceTests/ColorAlchemySpiresMemoryTests.swift`: 12 cycles of the lit and
  geometry drawings through `PuzzleMemoryCycles.run` (3 frames at tier 0, warning, 1 frame, close; 0 `gpuParts` after
  each warning and close; no leak); bound 16 × 1,048,576 bytes applied only with
  `COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED=1` (`FootprintCycles.isolatedKey(game:)`). — Verified 2026-12-05: 12 cycles, 0
  gpuParts after each warning and close (`R03-G05-09.memory`, exit 0).
- [X] T-R03G0509-024 [US4] (lead) Run the suite alone on sim-27.2 with
  `TEST_RUNNER_COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED=1` (`--name memory`). — Verified 2026-12-05: isolated on sim-27.2:
  footprint 30,361,880 → 30,542,104 bytes, growth 0.17 MB of the 16 MB bound (`R03-G05-09.memory`, exit 0).

## Phase 7: US5 — The checks run on every change, from one shared implementation (P2)

- [X] T-R03G0509-025 [P] [US5] (agent F) `scripts/color_alchemy_spires_regression.py`: `Settings.for_game` settings
  (parts host, sim27, sim26, memory, stills; the golden suite alone with stills, then the other suites except memory;
  the memory suite alone) and a snippet of its script test class on the M7 mixin. — Verified 2026-12-05: settings only
  on `Settings.for_game` (parts host, sim27, sim26, memory, stills); its parts passed as `R03-G05-09.sim27-all`,
  `.sim26-all`, `.memory`, `.stills-b` (exit 0).
- [X] T-R03G0509-026 [US5] (lead) `scripts/test_scripts.py`: the Spires class on `GameRegressionScriptCase` (dry-run
  plan, `--only`, `--skip-simulator`, pass, fail naming the part, NOT RUN for a missing runtime); the earlier classes
  unchanged in names and ids; script tests alone (`--name script-tests`). — Verified 2026-12-05: Spires class and the
  four earlier classes on `GameRegressionScriptCase`, ids unchanged; 1,170 script tests OK, run alone
  (`R03-G05-09.script-tests`, exit 0).
- [X] T-R03G0509-027 [US5] (lead) Run the five commands (`--name spires-regression`; `--name archipelago-regression`,
  `--name prism-regression`, `--name ripple-regression`, `--name helix-regression` with `--only host`); CI's round-three
  host job runs the new host suites. — Verified 2026-12-05: the full Spires command (host, sim27, sim26, memory, stills:
  PASS; `R03-G05-09.spires-regression`) and the four earlier commands with `--only host` (`.archipelago-regression`,
  `.prism-regression`, `.ripple-regression`, `.helix-regression`) exit 0.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0509-028 (lead) Every Spires suite on sim-27.2 and sim-26.5 (`--name sim27-all`, `--name sim26-all`). —
  Verified 2026-12-05: every Spires suite except memory passes on sim-27.2 and sim-26.5 through the regression script
  (`R03-G05-09.sim27-all`, `.sim26-all`, exit 0).
- [X] T-R03G0509-029 (lead) Closing checks: ci-local a/b (`swift test --package-path Packages/ExperiencesRound03
  --filter "ColorAlchemySpires|HarmonicArchipelago"`, `--filter "HarmonicHelix|PrismSymphony|RippleClockwork"`),
  `vc-host` (`swift test --package-path Packages/VisualCore`), the reference regression in two chunks (`--name
  reference-1`, `--name reference-2`), every existing package manifest checked. — Verified 2026-12-05:
  `R03-G05-09.ci-local-a`, `.ci-local-b`, `.vc-host`, `.reference-1`, `.reference-2` exit 0; the four package manifests
  checked (`.<game>-package`, exit 0).
- [X] T-R03G0509-030 (lead) README R03-G05 row, `Packages/VisualCore/README.md` and VisualCoreRendering README rows for
  M1–M6, `docs/automatedtesting.md` (the M1–M8 lifts lesson); `validate_docs.py` and `validate_autocreator.py` (`--name
  docs`). — Verified 2026-12-05: README R03-G05 row, both package README rows and the testing lesson (commit 46e5ad1af);
  `R03-G05-09.docs` (529 dossiers, 0 problems) and `.docs-steering` (16 checks, 0 problems) exit 0.
- [ ] T-R03G0509-031 [device] After ImplementationLock-100: frame time and memory at each tier on D1–D3 (SC-008).
- [X] T-R03G0509-032 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check` (`--name
  catalog`) as the last closing step before seal and record. — Verified 2026-12-05: converge round 1 appended T-033,
  implemented and verified (`R03-G05-09.serial-times`); converge round 2 appended nothing; catalog (build_catalog.py
  --check) last; sealed and recorded pass.

## Analysis amendment log (2026-12-05, speckit-analyze)

- A1 (T-012, FR-003; MEDIUM, inconsistency): counterexample 2 is cas-037's budget 6 → 2 (below its 3 moves), named
  `budget` and `witness` as research D2; 6 → 3 would still admit the witness.
- A2 (T-018, FR-005; MEDIUM, underspecified): the parity file already holds 28 tier-0 cases, three decode grids,
  `glass-tier3` and seven highlight grids; the 28 grids of FR-005 are one case per class at each tier, so 20 new grids
  at tiers 1 … 3 join seven existing tier-0 cases and `glass-tier3`.
- A3 (T-013; LOW): the re-solve budget is `ColorAlchemySpiresSolver.defaultBudget` (1,000,000), as at R03-G05-03.
- A4 (T-007 … T-010; LOW): `RegressionFixtures.stillsFolder` already exists; M8 is adoption of the 19 hand reads only.

No CRITICAL or HIGH finding; coverage of FR-001 … 012 and SC-001 … 008 is 100 % (SC-008 by the [device] T-031).

## Dependencies

T-001 → T-002 → wave 1 (T-003 … T-005 with T-012 … T-015, T-017, T-018, T-021, T-023, T-025 drafted in parallel) →
T-006 (lifts installed) → wave 2 (T-007 … T-010 in parallel) → T-011 (adoption) and T-016 (US1) → US2, US3, US4
(independent; they share the fixtures folder of T-002) → US5 (needs the suites it runs) → Polish → T-032.

## Parallel examples

- Wave 1: A (T-012, T-013), B (T-014, T-015), C (T-017), D (T-018), E (T-021), F (T-023, T-025), G (T-003),
  H (T-004), I (T-005): nine agents.
- Wave 2: J (T-007), K (T-008), L (T-009), M (T-010): four agents against the installed wave-1 code.
- Simulator runs: sim-27.2 and sim-26.5 in parallel; the memory suite alone.

## Implementation strategy

The shared lifts with the four earlier games unchanged first (the riskiest), then MVP US1 (host regression), then
US2 and US3 (simulator goldens), US4, and US5 last, since its command runs the other parts.

## Phase 9: Convergence

- [X] T-R03G0509-033 (lead) Measure the new Spires regression suites serially (`swift test --package-path
  Packages/ExperiencesRound03 --no-parallel --filter "ColorAlchemySpiresRegressionTests|ColorAlchemySpiresGoldenTests"`,
  `--name serial-times`) and show every test under 10 s on the host per FR-R03G0509-012 (partial: only parallel-run
  times were read). — Verified 2026-12-05: serial host run of the 17 regression and golden tests: slowest 0.752 s (the
  five band cases together), suites 0.856 s and 0.314 s, all under 10 s (`R03-G05-09.serial-times`, exit 0).
