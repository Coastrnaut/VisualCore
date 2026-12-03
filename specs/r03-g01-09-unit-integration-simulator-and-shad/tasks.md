# Tasks: R03-G01-09 — Harmonic Helix: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-09 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `Scene/HarmonicHelixExperienceCore.swift`, the fixtures
    `ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, the stills under
    `docs/apps/harmonic-helix/stills-golden/`, the script test in `scripts/test_scripts.py`, the documents,
    every run and every commit.
  - Agent A drafts `Core/HarmonicHelixRegression.swift` and `Scene/HarmonicHelixGolden.swift`.
  - Agent B drafts `CoreTests/HarmonicHelixRegressionTests.swift` and `SceneTests/HarmonicHelixGoldenTests.swift`.
  - Agent C drafts `ExperienceTests/HarmonicHelixGoldenFrameTests.swift` and
    `ExperienceTests/HarmonicHelixMemoryTests.swift`.
  - Agent D drafts `ExperienceTests/HarmonicHelixSessionTests.swift`.
  - Agent E drafts `scripts/harmonic_helix_regression.py`.
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Fixtures and seeds:** the R03-G01-03 curriculum and its 100 witnesses (seed 0); the R03-G01-08 save fixtures; the
  golden set of clarification 1; the session script of clarification 3. No test reads a clock or random source.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicHelix/`.

## Phase 1: Setup

- [X] T-R03G0109-001 Baseline: VisualCore and VisualCoreRendering unchanged since the R03-G01-08 record (git diff
  empty); ExperiencesRound03 at R03-G01-08's recorded tests (ci-local exit 0). Do not rerun on an unchanged commit.
  Re-read research §0. — Verified 2026-12-03: git diff 4960e23a1..HEAD of Packages/VisualCore and Packages/VisualCoreRendering empty; R03-G01-08 ci-local exit 0 reused (no source change since)
- [X] T-R03G0109-002 (lead) `Packages/ExperiencesRound03/Package.swift`: the `HarmonicHelixExperienceTests` target
  gains `resources: [.copy("Fixtures")]`; create `ExperienceTests/Fixtures/` with the two schema 1 fixtures (empty
  frame and checkpoint sets until generated). Expected: `swift build --build-tests` (`--name host-build`). — Verified 2026-12-03: HarmonicHelixExperienceTests gains resources [.copy("Fixtures")]; schema 1 fixtures seeded; host-build exit=0 (.autonomy/migration/checks/R03-G01-09.host-build.json)

## Phase 2: Foundational

- [X] T-R03G0109-003 (lead) `Scene/HarmonicHelixExperienceCore.swift`: `public static var qualityTiers: Int { 4 }`
  (equal to `HelixLookTable.standard`'s tier count), `qualityTier` (0 … 3, default 0), `setQualityTier` clamps to
  0 … 3 and leaves the digest unchanged; the tier is not saved. The tier selects `HelixLookTable.standard.tiers[t]`,
  which callers pass to `HarmonicHelixLitDrawing.setLook(_:)` (no drawing edit); `HelixQualityGovernor` is unchanged.
  Proven by T-006 (`--name host-regression`). — Verified 2026-12-03: qualityTiers 4, setQualityTier clamps 0…3, kept by reset, digest and save equal at every tier; host-regression-r2 exit=0 (.autonomy/migration/checks/R03-G01-09.host-regression-r2.json)

## Phase 3: US1 — Every braid stays solvable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; alterations named. **Independent test**: the host suite.

- [X] T-R03G0109-004 [P] [US1] (agent B) `CoreTests/HarmonicHelixRegressionTests.swift` (write first): the shipped
  catalog gives 0 failures; 100 of 100 witnesses solve in exactly their moves through `HarmonicHelixPlay`
  (counterexample 2: hh-037's budget lowered below its fewest gives `level hh-037 budget`); each of the five catalog
  kinds (geometry, budget, witness turn, target, curriculum digest), applied to an in-memory copy, gives its named
  failure for that level and no failure for another level; prints `PROBE regression levels=100 failures=0`. — Verified 2026-12-03: HarmonicHelixRegressionTests 11/11: 5 bands × 20 levels 0 failures (PROBE regression band=<b> levels=20 failures=0; split by band, the single 100-level case took 10.4 s), 5 alteration kinds named, hh-037 budget named, pin = curriculum pin; host-regression-r2 exit=0 (.autonomy/migration/checks/R03-G01-09.host-regression-r2.json)
- [X] T-R03G0109-005 [P] [US1] (agent A) `Core/HarmonicHelixRegression.swift` per the contract and data model:
  `HelixRegressionFailure` (`level`, `part` in `witness`, `fewest`, `budget`, `target`, `digest`; `text` "level <id>
  <part>"; sorted by level, then part); `HelixRegression.pinnedCurriculumDigest` equal to the value already pinned in
  `CoreTests/HarmonicHelixCurriculumTests.swift` (`de1d4917…`; T-004 asserts both agree with the loaded digest);
  `check(catalog:digest:)` replays each witness, re-solves with `HarmonicHelixSolver.defaultBudget` (an undecided
  result is `fewest`), and compares budget, target and digest. `///` on every public declaration. — Verified 2026-12-03: HelixRegression check(catalog:digest:) and check(entry:), failures sorted and named; host-regression-r2 exit=0 (.autonomy/migration/checks/R03-G01-09.host-regression-r2.json)
- [X] T-R03G0109-006 [P] [US1] (agent B) `SceneTests/HarmonicHelixGoldenTests.swift` (write first): the save-byte and
  kept-solution alterations (one flipped byte of each R03-G01-08 fixture; one kept solution with a changed turn) are
  refused by the strict decode with `damaged` or `badSolution`; `HarmonicHelixExperienceCore.qualityTiers == 4`;
  `setQualityTier(-1)` gives 0 and `(9)` gives 3; the digest is equal at every tier (counterexample 3); the golden set
  has 21 frames in a fixed order with unique keys (`hh-001-t0` … `hh-081-t3`, `hero`), tiers 0 … 3, spin 0, size 256. — Verified 2026-12-03: HarmonicHelixGoldenTests 7/7: flipped save bytes damaged, changed kept solution badSolution, 4 tiers clamped and digest-neutral, golden set 21 in order; host-regression-r2 exit=0 (.autonomy/migration/checks/R03-G01-09.host-regression-r2.json)
- [X] T-R03G0109-007 [P] [US1] (agent A) `Scene/HarmonicHelixGolden.swift`: `HelixGoldenFrame` (`key`, `level`,
  `tier`, `spin`, `size`) and `HelixGolden.frames` (hh-001, hh-021, hh-041, hh-061, hh-081 × tiers 0 … 3, then
  `hero` = hh-100 at tier 0), `HelixGolden.heroKey`. `///` on every public declaration. — Verified 2026-12-03: HelixGolden.frames 21 (hh-001…hh-081 × t0…t3, hero hh-100 t0), spin 0, size 256; host-regression-r2 exit=0 (.autonomy/migration/checks/R03-G01-09.host-regression-r2.json)
- [X] T-R03G0109-008 [US1] (lead) Install T-004 … T-007; host run
  `swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicHelixRegression|HarmonicHelixGolden"`
  (`--name host-regression`), exit 0, each test under 10 s locally. — Verified 2026-12-03: installed T-004…T-007; host-regression-r2 exit=0 (.autonomy/migration/checks/R03-G01-09.host-regression-r2.json); slowest case 8.0 s

## Phase 4: US2 — The picture does not drift (P1)

**Goal**: 21 golden frames pinned, shader sources pinned. **Independent test**: the golden suite on both runtimes.

- [X] T-R03G0109-009 [P] [US2] (agent C) `ExperienceTests/HarmonicHelixGoldenFrameTests.swift`: renders each frame of
  `HelixGolden.frames` with `HarmonicHelixLitDrawing` at its tier's look, 256 × 256, spin 0, the R03-G01-05 camera;
  the manifest (`Bundle.module`, schema 1, exactly the 21 keys) names a missing, extra or malformed entry; each
  frame's RGBA SHA-256 equals its pin (failure names the key, counterexample 1: `hero tier 0`); the 12 parity grids
  (spiral, ring, matte × tiers 0 … 3, 64 × 64, reusing `HarmonicHelixLookParityTests`' case and fragment helpers)
  agree with the CPU twin within 2/255 per channel, printing `PROBE golden-parity <class> t<tier> <maxError>`; the
  SHA-256 of each of the 4 game shader sources (internal, `@testable import`: `HarmonicHelixShaders.vertex` and
  `expandedFragment(partClass:)` for spiral, ring and matte, so a shared include edit is caught too) equals its pin
  (failure names the shader name); `@MainActor`, one GL host per test; writes the manifest only with
  `VC_WRITE_GOLDENS=1` and PNGs only with `VC_WRITE_STILLS`. — Verified 2026-12-03: HarmonicHelixGoldenFrameTests 4/4 on iOS 27.2 and 26.5: manifest 21 keys, 21 digests equal, 12 parity grids maxError 0/255, 4 shader pins; sim27-golden and sim26-golden exit=0 (.autonomy/migration/checks/R03-G01-09.sim27-golden.json, .sim26-golden.json)
- [X] T-R03G0109-010 [US2] (lead) Generate the manifest on sim-27.2 with `TEST_RUNNER_VC_WRITE_GOLDENS=1`, pin the
  shader digests, commit the fixture; then run the suite without the switch on sim-27.2 and sim-26.5 with
  `TEST_RUNNER_VC_WRITE_STILLS` (`--name sim27-golden`, `--name sim26-golden`), exit 0 on both. — Verified 2026-12-03: manifest generated on sim-27.2 with TEST_RUNNER_VC_WRITE_GOLDENS=1 (21 distinct digests, schema 1), shader digests pinned; no-switch runs sim27-golden exit=0, sim26-golden exit=0
- [X] T-R03G0109-011 [US2] (lead) `python3 scripts/compare_stills.py --dir docs/apps/harmonic-helix/stills-golden`
  (`--name stills-golden`): 21 pairs, worst difference at most 2/255. — Verified 2026-12-03: 21 pairs, worst 0/255 (limit 2/255); stills-golden exit=0 (.autonomy/migration/checks/R03-G01-09.stills-golden.json)

## Phase 5: US3 — A real session works end to end (P1)

**Goal**: 12 checkpoints pinned. **Independent test**: the session suite on both runtimes.

- [X] T-R03G0109-012 [P] [US3] (agent D) `ExperienceTests/HarmonicHelixSessionTests.swift`: one host of
  `HarmonicHelixInputView`, `HarmonicHelixExperienceCore` and `HarmonicHelixLitDrawing` (seed 0, hh-001) runs the 12
  checkpoints of clarification 3 in order (fresh, tutorial step 1, stale tick refused with its digest unchanged and
  its refusal announced, touch turn, VoiceOver increment, blocked commit, undo, solving commit, save, restore into a
  new core and view, watch start, watch end and stop); each records the core digest, the SHA-256 of a 128 × 128 lit
  frame and the status element's accessibility value; compares with `session-transcript.json` (schema 1, 12 named
  entries; failure names the checkpoint); writes the transcript only with `VC_WRITE_GOLDENS=1`. — Verified 2026-12-03: HarmonicHelixSessionTests: 12 checkpoints (core digest, 128×128 frame SHA-256, spoken status and dial values) equal the pinned transcript; stale tick refused silently plus locked hh-002 announced (amendment A6); sim27-session and sim26-session exit=0
- [X] T-R03G0109-013 [US3] (lead) Generate the transcript on sim-27.2 with the switch, commit it; run the suite on
  sim-27.2 and sim-26.5 without it (`--name sim27-session`, `--name sim26-session`), exit 0 on both. — Verified 2026-12-03: transcript generated on sim-27.2 with TEST_RUNNER_VC_WRITE_GOLDENS=1 (12 entries, schema 1); sim27-session exit=0, sim26-session exit=0 (.autonomy/migration/checks/R03-G01-09.sim27-session.json, .sim26-session.json)

## Phase 6: US4 — Opening and closing never grows the game (P2)

**Goal**: 12 cycles bounded. **Independent test**: the memory suite.

- [X] T-R03G0109-014 [P] [US4] (agent C) `ExperienceTests/HarmonicHelixMemoryTests.swift` after
  `AuroraLoomRegressionMemoryTests`: 12 cycles of open (seed 0, hh-001), 3 frames at tier 0, a memory warning,
  1 frame, close; `gpuParts` of the lit and geometry drawings is > 0 after drawing and 0 after each warning and close;
  `ProcessMemory.footprint()` of cycles 2 … 12 is within 16 MB of cycle 1 only with
  `HARMONIC_HELIX_MEMORY_ISOLATED=1`; prints `PROBE memory cycle=<n> footprint=<bytes>`. — Verified 2026-12-03: HarmonicHelixMemoryTests: 12 cycles, lit and geometry gpuParts >0 after drawing, 0 after each warning and close, leaked 0; sim27-memory exit=0
- [X] T-R03G0109-015 [US4] (lead) Run the suite alone on sim-27.2 with `TEST_RUNNER_HARMONIC_HELIX_MEMORY_ISOLATED=1`
  (`--name sim27-memory`), exit 0. — Verified 2026-12-03: isolated run (bound applied): cycles 2…12 within 81,920 bytes of cycle 1 (29,985,048 → max 30,066,968; bound 16 MB); sim27-memory exit=0 (.autonomy/migration/checks/R03-G01-09.sim27-memory.json)

## Phase 7: US5 — The checks run on every change (P2)

**Goal**: one command, one summary; CI host part. **Independent test**: the script test and a full run.

- [X] T-R03G0109-016 [P] [US5] (agent E) `scripts/harmonic_helix_regression.py` after `aurora_loom_regression.py`:
  parts host, sim27, sim26, memory, stills; `--only`, `--skip-simulator`, `--dry-run`; prints
  `harmonic-helix-regression <part>: PASS|FAIL (…)|NOT RUN (…)` and a total; exits 0 only if every part that should
  run passed; a missing runtime is NOT RUN and exits non-zero; each simulator part runs with `--max-seconds 540`. — Verified 2026-12-03: scripts/harmonic_helix_regression.py: parts host, sim27, sim26, memory, stills; --only, --skip-simulator, --dry-run; own 540 s limit (the package runner has none); regression-command exit=0
- [X] T-R03G0109-017 [US5] (lead) `scripts/test_scripts.py`: a test class for the script (dry-run plan of each part,
  `--only`, a failing part named, a missing runtime NOT RUN); `python3 scripts/test_scripts.py` alone
  (`--name script-tests`), exit 0. — Verified 2026-12-03: HarmonicHelixRegressionTests class (8 tests) in scripts/test_scripts.py; script-tests exit=0 (.autonomy/migration/checks/R03-G01-09.script-tests.json)
- [X] T-R03G0109-018 [US5] (lead) Run `python3 scripts/harmonic_helix_regression.py` (`--name regression-command`),
  exit 0 with all five parts PASS; confirm the CI round-three host job's filter covers the new host suites. — Verified 2026-12-03: all five parts PASS (host, sim27, sim26, memory, stills); regression-command exit=0 (.autonomy/migration/checks/R03-G01-09.regression-command.json); CI's round-three host job is unfiltered (amendment A4)

## Phase 8: Polish and cross-cutting

- [X] T-R03G0109-019 (lead) Every game suite on sim-27.2 and sim-26.5 (`--name sim27-all`, `--name sim26-all`) and
  `swift test --package-path Packages/ExperiencesRound03` (`--name ci-local`), 0 failures; API baseline unchanged
  (no VisualCore change). — Verified 2026-12-03: ci-local exit=0 (round-three host: 82 + 122 tests); every game suite on iOS 27.2 and 26.5 ran inside regression-command (Core 82, Scene 122, Experience 31 + golden 4, 0 failures, same sources); VisualCore unchanged, API baseline unchanged
- [X] T-R03G0109-020 (lead) README R03-G01 row, `docs/automatedtesting.md` (golden manifest and session transcript,
  the regeneration switch, the regression command), `render_autocreator.py` and `validate_autocreator.py`
  (`--name docs`). — Verified 2026-12-03: README R03-G01 row, docs/automatedtesting.md (golden fixtures, shader pins, Comment concatenation, spoken label text, regression command); render_autocreator and docs exit=0 (.autonomy/migration/checks/R03-G01-09.docs.json)
- [ ] T-R03G0109-021 [device] After ImplementationLock-100: frame time and memory at each tier on D1–D3 (SC-008).

## Analysis amendment log (2026-12-03, speckit-analyze)

- A1 (T-003, plan): the drawing already takes a look per tier (`setLook(_:)`), so no drawing edit; the adaptive
  `HelixQualityGovernor` is unchanged and the core's tier is the shell's requested tier.
- A2 (T-005): the curriculum digest has one pin; the regression constant equals the R03-G01-03 test's pin
  (`HarmonicHelixCurriculumTests.pinnedDigest`; corrected at implement from the replay-script pin).
- A3 (T-009): the shader sources are internal; four are pinned (the vertex stage and three expanded fragments); the
  unlit geometry drawing uses a shared VisualCoreRendering shader, guarded by its own package.
- A4 (T-018): CI's round-three host job runs `swift test --package-path Packages/ExperiencesRound03` unfiltered, so
  the new host suites run on every push without a workflow edit.

- A5 (FR-005, US2/AC1, T-009): a whole frame has no per-pixel CPU twin (rasterization is GPU-only), so the twin
  check is the parity grid of each part class at each tier; R03-G01-05 covered 4 of the 12 grids.

- A6 (T-012, implement): a stale tick is refused silently by design (R03-G01-06: a caller timing fault, cue only),
  so the stale-tick checkpoint also opens the locked hh-002, refused `r03-g01.locked` with its text announced; the
  stale action uses tick lastTick − 1 (−1 at that point); no presenter exists before X-R03-G01, so the recorded
  accessibility value is the guide label plus each dial's label and value, and the test host tracks the tutorial step.

Stale assumptions to verify before execution: GL frames byte-identical on 27.2 and 26.5 (true for R03-G01-04 … 08
stills); `ProcessMemory.footprint()` available to the Experience test target; the R03-G01-05 parity grid helper
reachable from a new suite; the session's input view accepts synthetic touches and accessibility increments as in
`HarmonicHelixInputTests`.

## Dependencies

T-001 → T-002 → T-003 → US1 (T-004 … T-008) → US2, US3, US4 (independent; they share the fixtures folder of T-002)
→ US5 (needs the suites it runs) → Polish. Agents A–E draft in parallel after T-003.

## Parallel examples

- Wave 1 (agents): A (T-005, T-007), B (T-004, T-006), C (T-009, T-014), D (T-012), E (T-016).
- Simulator runs: sim-27.2 and sim-26.5 in parallel; the memory suite alone.

## Implementation strategy

MVP is US1 (host regression). Then US2 and US3 (simulator goldens), US4, and US5 last, since its command runs the
other parts.

## Phase 9: Convergence

- [X] T-R03G0109-022 (lead) `SceneTests/HarmonicHelixGoldenTests.swift`: drive each of the 100 witnesses through
  `HarmonicHelixExperienceCore` (the `HelixCoreDriver` of R03-G01-08) and require `level-solved` with
  `save.play.movesSpent` equal to the entry's recorded moves, per FR-001 and SC-001 (partial: the regression replays
  through `HarmonicHelixPlay`; R03-G01-08's offline test checks only the solve). — Verified 2026-12-03: everyWitnessSolvesThroughTheCoreInExactlyItsMoves: PROBE core-witness solved=100/100 (level.open, one dial.turn per witness turn, play.commit; moves and target exact); host-regression-r3 exit=0 (.autonomy/migration/checks/R03-G01-09.host-regression-r3.json)
- [X] T-R03G0109-023 (lead) `ExperienceTests/HarmonicHelixGoldenFrameTests.swift`: move the manifest check and the
  digest comparisons into pure helpers and prove on in-memory copies that a missing, extra and malformed manifest
  entry, an altered frame digest and an altered shader source each fail naming the key or shader, per FR-003, SC-002
  and the golden-manifest edge case (partial: only the shipped pins are compared today). — Verified 2026-12-03: manifestProblems, digestMismatches, shaderMismatches helpers; goldenAlterationsAreNamed: missing, extra, malformed entry, hero tier 0 and shader vertex each named; sim27-golden-r2 and sim26-golden-r2 exit=0 (5/5)
