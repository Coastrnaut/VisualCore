# Tasks: R03-G06-09 — Gradient Locksmith: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-09 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; pushes batched at gate boundaries or about every 30 minutes,
  each after `python3 scripts/prepush_scan.py` passes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns every `Package.swift`, `scripts/experience_regression.py`, `scripts/test_scripts.py` (agents hand
    over a snippet file), the fixtures `GradientLocksmith/ExperienceTests/Fixtures/golden-frames.json` and
    `session-transcript.json`, the stills under `docs/apps/gradient-locksmith/stills-golden/`, the API baseline, the
    package manifests, the documents, every run and every commit.
  - Wave 1 (Locksmith's own files and the N1 lift, research §D9): agent A `Core/GradientLocksmithRegression.swift`
    and `CoreTests/GradientLocksmithRegressionTests.swift`; agent B `Scene/GradientLocksmithGolden.swift` and
    `SceneTests/GradientLocksmithGoldenTests.swift`; agent C `ExperienceTests/GradientLocksmithGoldenFrameTests.swift`;
    agent D `ExperienceTests/GradientLocksmithLookParityTests.swift`; agent E
    `ExperienceTests/GradientLocksmithSessionTests.swift`; agent F `ExperienceTests/GradientLocksmithMemoryTests.swift`
    and `scripts/gradient_locksmith_regression.py`; agent G `FootprintCycles.recordMessages` in
    `Packages/VisualCore/Sources/VisualCoreTestSupport/RegressionBodies.swift` with its test in
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/`.
  - Wave 2 (adoption on the installed N1): agent H the five `<Game>MemoryTests.swift` files of ColorAlchemySpires,
    HarmonicArchipelago, PrismSymphony, RippleClockwork and HarmonicHelix (the `frame(_:_:)` body only).
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Fixtures and seeds:** the R03-G06-03 curriculum and its 100 witnesses (seed 0, pin 86a64718…cc80); the R03-G06-08
  save fixtures; the golden set of clarification 1; the session script of clarification 3. No test reads a clock or
  random source.
- **Earlier games' bytes:** the five earlier games' `ExperienceTests/Fixtures/*.json`, shader pins, curriculum pins,
  printed probes, memory lines, transcripts and script output are not regenerated; any difference is a defect of the
  lift.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/GradientLocksmith/`.

## Phase 1: Setup

- [X] T-R03G0609-001 Baseline: R03-G06-08 recorded pass; ExperiencesRound03 at its recorded tests. Do not rerun on an
  unchanged commit. Re-read research §0 and §D9. — Verified 2026-12-06: R03-G06-08 recorded pass at b7aebaffd; no rerun on the unchanged commit; research §0 and §D9 re-read
- [X] T-R03G0609-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `GradientLocksmithCore` gains
  `VisualCoreExperience`; `GradientLocksmithExperienceTests` gains `resources: [.copy("Fixtures")]`; seed
  `ExperienceTests/Fixtures/` with the two schema 1 fixtures (empty until generated). Expected: `swift build
  --build-tests --package-path Packages/ExperiencesRound03` (`--name host-build`). — Verified 2026-12-06: GradientLocksmithCore gains VisualCoreExperience; ExperienceTests gains resources [.copy("Fixtures")]; two schema 1 fixtures seeded; host-build exit=0 (.autonomy/migration/checks/R03-G06-09.host-build.json)

## Phase 2: Foundational (the N1 lift and its adoption; block US4 and the closing checks)

- [X] T-R03G0609-003 [P] (agent G) N1 `FootprintCycles.recordMessages(name:cycles:bound:earlyStop:footprint:body:)
  -> [String]` in `Packages/VisualCore/Sources/VisualCoreTestSupport/RegressionBodies.swift`: returns
  `recordRun(cycles:bound:isolatedKey: isolatedKey(game: name), name:earlyStop:footprint:body:).messages`; `///` docs;
  a host test in `Tests/VisualCoreTestSupportTests/` (write first) shows equal messages to `recordRun(…).messages` for
  both early-stop choices with a fixed footprint sequence and that the isolated key is
  `isolatedKey(game: name)`. Expected: `swift test --package-path Packages/VisualCore --filter FootprintCycles`. — Verified 2026-12-06: FootprintCycles.recordMessages installed (signature amended: environment, isolation, log defaults as recordRun; async rethrows) with 3 host tests; shared-host exit 0
- [X] T-R03G0609-004 (lead) Install T-003; `check_public_api.py --update` then check (`--name api`),
  `check_documented_api.py --sources Packages/VisualCore/Sources` (`--name documented-api`), `swift test
  --package-path Packages/VisualCore` (`--name shared-host`). — Verified 2026-12-06: api exit 0 after --update (6140 declarations, 0 undocumented), documented-api exit 0, shared-host exit 0 (R03-G06-09.api, .documented-api, .shared-host)
- [X] T-R03G0609-005 [P] (agent H) Adoption: each earlier game's `ExperienceTests/<Game>MemoryTests.swift`
  `frame(_:_:)` becomes one `FootprintCycles.recordMessages` call (Prism keeps `.summarize`, the others the default);
  header comments name R03-G06-09 N1. No other line changes. — Verified 2026-12-06: 2026-12-06: five MemoryTests frames on FootprintCycles.recordMessages (Prism .summarize); .autonomy/migration/checks/R03-G06-09.adoption-memory-sim27.json, .autonomy/migration/checks/R03-G06-09.adoption-memory-sim26.json exit 0
- [X] T-R03G0609-006 (lead) Install T-005; the five memory suites on sim-27.2 and sim-26.5 (one run per runtime,
  `--only-testing` of the five suites, `--name adoption-memory-sim27`, `--name adoption-memory-sim26`); the printed
  memory lines match the earlier runs' form; `check_package_manifest.py --write` for the five experiences, then each
  check (`--name <game>-package`); `git diff --stat` shows no fixture. — Verified 2026-12-06: 2026-12-06: five suites pass on sim-27.2 and sim-26.5 (12 PROBE memory cycles each, same form); package manifests rewritten, .autonomy/migration/checks/R03-G06-09.<game>-package.json exit 0 ×5; no earlier fixture changed

## Phase 3: US1 — Every lock stays openable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; alterations named. **Independent test**: the host suites.

- [X] T-R03G0609-007 [P] [US1] (agent A) `CoreTests/GradientLocksmithRegressionTests.swift` (write first): the
  shipped catalog gives 0 failures, split by band (5 tests of 20 levels through `RegressionExpect.band`, each under
  10 s); 100 of 100 witnesses open through `GradientLocksmithPlay` in exactly their `turnCount` turns; each of the five
  catalog kinds (level layout; budget; witness target; witness turns; curriculum digest) on an in-memory copy gives
  its named failure and no other level fails (counterexample 2: gl-037 budget 8 → 4 gives `level gl-037 budget` and
  `level gl-037 witness`, research D2); the digest alteration through `RegressionExpect.digestAlterationProblems`; the
  regression pin equals the R03-G06-03 curriculum pin. — Verified 2026-12-06: host GradientLocksmith 131 and 208 tests pass, PROBE regression band 0-4 failures=0, counterexample gl-037 budget 8 -> 4 named (R03-G06-09.host-regression, exit 0)
- [X] T-R03G0609-008 [P] [US1] (agent A) `Core/GradientLocksmithRegression.swift`: `LockRegression`
  (`pinnedCurriculumDigest`, `catalogItem`, `parts` witness, budget, fewest, moves, unique, target, digest,
  `check(catalog:digest:)`, `check(entry:)`) on `RegressionCheck` and `RegressionCheck.replay`; re-solve at
  `GradientLocksmithSolver.defaultBudget` (refused, undecided or unsolvable is `fewest`); the witness replays each
  stored `LockMove` as `.turn(wheel:direction:control:tick:)` (control `wheel.<n>`, amended) at ticks 0, 1, 2, …, then `.commit`. `///` on
  every public declaration. — Verified 2026-12-06: host GradientLocksmith 131 and 208 tests pass, PROBE regression band 0-4 failures=0, counterexample gl-037 budget 8 -> 4 named (R03-G06-09.host-regression, exit 0)
- [X] T-R03G0609-009 [P] [US1] (agent B) `SceneTests/GradientLocksmithGoldenTests.swift` (write first): the golden set
  (`GoldenFrameSet.problems` empty: 21 frames, keys `gl-001-t0` … `gl-081-t3` then `hero`, tick 0, size 256, hero
  gl-100); a changed save byte and an altered kept solution refused by name (R03-G06-08 codes, through
  `PuzzleSaveAlteration`); the 100 witnesses open through `GradientLocksmithExperienceCore` (`CoreDriver.witnessRun`,
  `lock.turn` then `play.commit`) with the turns spent exact; `TierChecks.problems` empty for tiers 0 … 3 (FR-008). — Verified 2026-12-06: golden set 21 frames, flipped save byte and kept solution refused, 100 witnesses through the core, tiers presentation-only (R03-G06-09.host-regression, exit 0)
- [X] T-R03G0609-010 [P] [US1] (agent B) `Scene/GradientLocksmithGolden.swift`: `LockGolden` (`levels` gl-001, gl-021,
  gl-041, gl-061, gl-081; `heroLevel` gl-100; `tiers` 4; `beat` 0; `size` 256; `frames` from `GoldenFrameSet.frames`). — Verified 2026-12-06: golden set 21 frames, flipped save byte and kept solution refused, 100 witnesses through the core, tiers presentation-only (R03-G06-09.host-regression, exit 0)
- [X] T-R03G0609-011 [US1] (lead) Install T-007 … T-010; host `swift test --package-path Packages/ExperiencesRound03
  --filter GradientLocksmith` (`--name host-regression`); serial timing of the new suites (`swift test --package-path
  Packages/ExperiencesRound03 --no-parallel --filter "GradientLocksmithRegressionTests|GradientLocksmithGoldenTests"`,
  `--name serial-times`): every test under 10 s (FR-012). — Verified 2026-12-06: host-regression exit 0 (131 and 208 tests); serial-times exit 0: slowest test 0.135 s, suites 0.258 s and 0.125 s, all under 10 s

## Phase 4: US2 — The picture does not drift (P1)

- [X] T-R03G0609-012 [P] [US2] (agent C) `ExperienceTests/GradientLocksmithGoldenFrameTests.swift` on
  `GoldenFrameSuite`: the manifest names every frame; the 21 frames drawn by `GradientLocksmithLitDrawing` without the
  glow pass at the stored target offsets, beat 0, clues off, no highlight, no celebration, their tier's look and the
  R03-G06-05 framing, 256 × 256, through `GoldenFrameRender` and `GoldenManifest.checkOrWrite` equal their pins; the
  14 expanded shader sources (`vertex`, `backdrop-vertex`, `fragment-0` … `fragment-11`) pass `ShaderSourcePins.check`
  (`RECORD` prints a probe); `GoldenManifest.alterationProblems` names missing, extra and malformed entries, `hero` and
  a shader pin (counterexample 1: the pins program). — Verified 2026-12-06: 2026-12-06: golden and shader suites pass, .autonomy/migration/checks/R03-G06-09.sim27-golden.json, .autonomy/migration/checks/R03-G06-09.sim26-golden.json exit 0
- [X] T-R03G0609-013 [P] [US2] (agent D) `ExperienceTests/GradientLocksmithLookParityTests.swift`: the 36 tier grids
  (glass, silver, gold, stem, ring held at beat 0, dim, belt at beat 0, hub open, hub closed × tiers 0 … 3, 64 × 64
  cells, every cell compared) within 2/255 through `ParityScene` and `ParityGrid.inspect`; an existing R03-G06-05 …
  07 case that already covers a class and tier counts as that grid; new cases are named `<class>-tier<t>`; the
  existing cases keep their names, tolerance and results. — Verified 2026-12-06: 2026-12-06: parity suite passes with the golden run (9 tests in 2 suites), .autonomy/migration/checks/R03-G06-09.sim27-golden.json, .autonomy/migration/checks/R03-G06-09.sim26-golden.json exit 0
- [X] T-R03G0609-014 [US2] (lead) Generate the manifest on sim-27.2 with `TEST_RUNNER_VC_WRITE_GOLDENS=1` and fill the
  14 shader pins; commit; run the golden and parity suites on sim-27.2 and sim-26.5 with stills (`--name
  sim27-golden`, `--name sim26-golden`). — Verified 2026-12-06: 2026-12-06: manifest of 21 frames and 14 shader pins recorded on sim-27.2; stills with the env outside argv, .autonomy/migration/checks/R03-G06-09.sim27-golden-stills.json, .autonomy/migration/checks/R03-G06-09.sim26-golden-stills.json exit 0
- [X] T-R03G0609-015 [US2] (lead) `python3 scripts/compare_stills.py --dir docs/apps/gradient-locksmith/stills-golden`
  (`--name stills`): worst difference at most 2/255. — Verified 2026-12-06: 2026-12-06: worst 0/255 over 21 stills, .autonomy/migration/checks/R03-G06-09.stills-compare.json exit 0

## Phase 5: US3 — A real session works end to end (P1)

- [X] T-R03G0609-016 [P] [US3] (agent E) `ExperienceTests/GradientLocksmithSessionTests.swift`: one host of the input
  view, the experience core (seed 0, gl-001, `CoreDriver`), the guide panel and the lit drawing (tier 0, beat 0, 128 ×
  128) on `PuzzleSessionHosting` and `PuzzleSessionTestHosting`, through the 12 checkpoints of clarification 3
  (`fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`, `save`, `restore`, `watch-start`,
  `watch-end`); `stale` and the tail through `PuzzleSessionScript.staleAndLocked` and `saveRestoreWatch`; records with
  `SessionCheckpoint`, compares or writes with `SessionTranscript.checkOrWrite`; refusals leave the digest unchanged
  and are announced. — Verified 2026-12-06: 2026-12-06: 12 checkpoints pass; the reverse drag uses the shared ScenePointerScript.twist(direction: -1) lifted to VisualCoreScenes with a host test (no local copy); .autonomy/migration/checks/R03-G06-09.sim27-session.json exit 0
- [X] T-R03G0609-017 [US3] (lead) Generate the transcript on sim-27.2 with the switch, commit it; run on sim-27.2 and
  sim-26.5 (`--name sim27-session`, `--name sim26-session`). — Verified 2026-12-06: 2026-12-06: transcript of 12 checkpoints written on sim-27.2; .autonomy/migration/checks/R03-G06-09.sim27-session.json, .autonomy/migration/checks/R03-G06-09.sim26-session.json exit 0

## Phase 6: US4 — Opening and closing never grows the game (P2)

- [X] T-R03G0609-018 [P] [US4] (agent F) `ExperienceTests/GradientLocksmithMemoryTests.swift`: 12 cycles of the lit and
  geometry drawings through `PuzzleMemoryCycles.run` with the N1 frame (3 frames at tier 0, warning, 1 frame, close;
  0 `gpuParts` after each warning and close; no leak); bound 16 × 1,048,576 bytes applied only with
  `GRADIENT_LOCKSMITH_MEMORY_ISOLATED=1` (`FootprintCycles.isolatedKey(game:)`). — Verified 2026-12-06: 2026-12-06: 12 cycles, footprint flat after cycle 2; .autonomy/migration/checks/R03-G06-09.memory.json exit 0
- [X] T-R03G0609-019 [US4] (lead) Run the suite alone on sim-27.2 with
  `TEST_RUNNER_GRADIENT_LOCKSMITH_MEMORY_ISOLATED=1` (`--name memory`). — Verified 2026-12-06: 2026-12-06: run alone isolated through gradient_locksmith_regression.py --only memory; .autonomy/migration/checks/R03-G06-09.memory.json exit 0

## Phase 7: US5 — The checks run on every change, from one shared implementation (P2)

- [X] T-R03G0609-020 [P] [US5] (agent F) `scripts/gradient_locksmith_regression.py`: `Settings.for_game` settings
  (parts host, sim27, sim26, memory, stills; the golden suite alone with stills, then the other suites except memory;
  the memory suite alone) and a snippet of its script test class on `GameRegressionScriptCase`. — Verified 2026-12-06: 2026-12-06: Settings.for_game with parts host, sim27, sim26, memory, stills; .autonomy/migration/checks/R03-G06-09.locksmith-regression.json exit 0
- [X] T-R03G0609-021 [US5] (lead) `scripts/test_scripts.py`: the Locksmith class on `GameRegressionScriptCase`
  (dry-run plan, `--only`, `--skip-simulator`, pass, fail naming the part, NOT RUN for a missing runtime); the earlier
  classes unchanged; script tests alone (`--name script-tests`). — Verified 2026-12-06: 2026-12-06: GradientLocksmithRegressionTests (8 tests) on GameRegressionScriptCase, earlier classes unchanged; script tests alone, .autonomy/migration/checks/R03-G06-09.script-tests.json exit 0
- [X] T-R03G0609-022 [US5] (lead) Run the six commands (`--name locksmith-regression`; `--name spires-regression`,
  `--name archipelago-regression`, `--name prism-regression`, `--name ripple-regression`, `--name helix-regression`
  with `--only host`); CI's round-three host job runs the new host suites. — Verified 2026-12-06: 2026-12-06: six commands pass, .autonomy/migration/checks/R03-G06-09.{locksmith,spires,archipelago,prism,ripple,helix}-regression.json exit 0

## Phase 8: Polish and cross-cutting

- [X] T-R03G0609-023 (lead) Every Locksmith suite on sim-27.2 and sim-26.5 (`--name sim27-all`, `--name sim26-all`). — Verified 2026-12-06: 2026-12-06: every Locksmith suite on both runtimes, .autonomy/migration/checks/R03-G06-09.sim27-all.json, .autonomy/migration/checks/R03-G06-09.sim26-all.json exit 0
- [X] T-R03G0609-024 (lead) Closing checks: ci-local a/b (`swift test --package-path Packages/ExperiencesRound03
  --filter "GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago"`, `--filter
  "HarmonicHelix|PrismSymphony|RippleClockwork"`), the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`), every existing package manifest checked. — Verified 2026-12-06: 2026-12-06: ci-local a (134 + 195 tests) and b (92 + 122) pass, .autonomy/migration/checks/R03-G06-09.ci-local-a.json, .autonomy/migration/checks/R03-G06-09.ci-local-b.json; reference .autonomy/migration/checks/R03-G06-09.reference-1.json, .autonomy/migration/checks/R03-G06-09.reference-2.json exit 0; the five existing manifests .autonomy/migration/checks/R03-G06-09.<game>-package.json exit 0; shared kit .autonomy/migration/checks/R03-G06-09.vc-scenes-host.json exit 0
- [X] T-R03G0609-025 (lead) README R03-G06 row, `Packages/VisualCore/README.md` row for N1, `docs/automatedtesting.md`
  (the R03-G06-09 bullet); `validate_docs.py` and `validate_autocreator.py` (`--name docs`, `--name docs-steering`). — Verified 2026-12-06: 2026-12-06: README R03-G06 row and totals, VisualCore README rows (N1, twist direction), testing doc bullet; .autonomy/migration/checks/R03-G06-09.docs.json, .autonomy/migration/checks/R03-G06-09.docs-steering.json, .autonomy/migration/checks/R03-G06-09.docs-readme.json exit 0
- [ ] T-R03G0609-026 [device] After ImplementationLock-100: frame time and memory at each tier on D1–D3 (SC-008).
- [X] T-R03G0609-027 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`--name catalog`) as the last closing step before seal and record. — Verified 2026-12-06: 2026-12-06: converged in two rounds (round 1 appended T-028, round 2 nothing); .autonomy/migration/checks/R03-G06-09.catalog.json exit 0 as the last closing check

## Analysis amendment log (2026-12-06, speckit-analyze)

- A1 (T-013, FR-005; MEDIUM, underspecified): the parity file holds 18 tier-0 grids (`static let tier = 0`) plus the
  backdrop and the highlight grids; each class is covered at tier 0 by `glass-h0`, `silver`, `gold`, `stem`,
  `ring-h0`, `dim-h0`, `belt-b0`, `hubOpen` and `hubClosed`. The 36 grids of FR-005 are those nine plus 27 new grids
  `<class>-tier<t>` at tiers 1 … 3 (hue 0, beat 0), which needs a per-case tier in `ParityCase`; every existing case
  keeps tier 0, its name and its result.
- A2 (T-012, T-016; LOW): "no celebration" is the drawing's default factor 1 (`setCelebration` untouched); the golden
  and session frames never call it.
- A3 (T-007, FR-003; LOW): counterexample 2 lowers gl-037's budget 8 → 4, below its 5 turns, so the replay is refused
  at the fifth turn (`witness`) and the budget part fails (`budget`); 8 → 5 would still admit the witness.
- A4 (T-009, T-016; LOW): `GradientLocksmithGame` conforms to `PuzzleSessionGame` (R03-G06-08), so the shared
  `PuzzleSaveAlteration`, `CoreDriver.witnessRun` and `PuzzleSessionScript` apply unchanged.

Stale assumptions to verify before execution: the golden-frame framing helpers of `GradientLocksmithLitStillTests`
are reachable from the new suite (`@testable import` in the same test target); `RegressionExpect.band`'s probe line
format is the earlier games'.

No CRITICAL or HIGH finding; coverage of FR-001 … 012 and SC-001 … 008 is 100 % (SC-008 by the [device] T-026).
Unique mechanic and shader signature unchanged by this feature: the geared drive-tree wheel turn and the thin-film
glass wheel with emissive pin rings (pinned by the 14 shader pins).

## Dependencies

T-001 → T-002 → wave 1 (T-003 with T-007 … T-010, T-012, T-013, T-016, T-018, T-020 drafted in parallel) → T-004 (N1
installed) → wave 2 (T-005) → T-006 (adoption) and T-011 (US1) → US2, US3, US4 (independent; they share the fixtures
folder of T-002; US4 needs T-004) → US5 (needs the suites it runs) → Polish → T-027.

## Parallel examples

- Wave 1: A (T-007, T-008), B (T-009, T-010), C (T-012), D (T-013), E (T-016), F (T-018, T-020), G (T-003): seven
  agents.
- Wave 2: H (T-005) against the installed N1.
- Simulator runs: sim-27.2 and sim-26.5 in parallel; the memory suite alone.

## Implementation strategy

The N1 lift with the five earlier games unchanged first (small and risky only in bytes), then MVP US1 (host
regression), then US2 and US3 (simulator goldens), US4, and US5 last, since its command runs the other parts.

## Phase 9: Convergence

- [X] T-R03G0609-028 Keep `ScenePointerScript.twist(from:twist:arc:moves:t0:release:)` byte-for-byte as it was
  (no `direction` parameter) and have it forward to a new declaration
  `twist(from:twist:arc:moves:t0:release:direction:)` (no default; the body moved there, not copied) in
  `Packages/VisualCore/Sources/VisualCoreScenes/SceneInputTestKit.swift`; API baseline gains the new line; the
  SceneInputTestKitTests and the Locksmith session suite unchanged and passing per FR-R03G0609-012 (contradicts) — Verified 2026-12-06: 2026-12-06: original declaration restored and forwarding, the direction form a new declaration (baseline 6141); .autonomy/migration/checks/R03-G06-09.t028-vc-scenes.json, .autonomy/migration/checks/R03-G06-09.t028-api.json, .autonomy/migration/checks/R03-G06-09.t028-documented-api.json, .autonomy/migration/checks/R03-G06-09.t028-sim27-session.json exit 0, transcript unchanged
