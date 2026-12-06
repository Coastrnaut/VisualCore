# Tasks: R03-G07-09 — Bessel Fountain: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-09 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; pushes batched at gate boundaries or about every 30 minutes,
  each after `python3 scripts/prepush_scan.py` passes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns every `Package.swift`, `scripts/experience_regression.py`, `scripts/test_scripts.py` (agents hand
    over a snippet file), the fixtures `BesselFountain/ExperienceTests/Fixtures/golden-frames.json` and
    `session-transcript.json`, the stills under `docs/apps/bessel-fountain/stills-golden/`, the API baseline, the
    package manifests, the documents, every run and every commit.
  - One wave (the Fountain's own files; research §D9: no lift): agent A `Core/BesselFountainRegression.swift` and
    `CoreTests/BesselFountainRegressionTests.swift`; agent B `Scene/BesselFountainGolden.swift` and
    `SceneTests/BesselFountainGoldenTests.swift`; agent C `ExperienceTests/BesselFountainGoldenFrameTests.swift`;
    agent D `ExperienceTests/BesselFountainLookParityTests.swift`; agent E
    `ExperienceTests/BesselFountainSessionTests.swift`; agent F `ExperienceTests/BesselFountainMemoryTests.swift` and
    `scripts/bessel_fountain_regression.py`.
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Fixtures and seeds:** the R03-G07-03 curriculum and its 100 witnesses (seed 0, pin 0fad9415…fbcf); the R03-G07-08
  save fixtures; the golden set of clarification 1; the session script of clarification 3. No test reads a clock or
  random source.
- **Earlier games' bytes:** the six earlier games' files, fixtures, pins, probes and script output are not touched.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/BesselFountain/`.

## Phase 1: Setup

- [X] T-R03G0709-001 Baseline: R03-G07-08 recorded pass at dd0c8d74d; ExperiencesRound03 at its recorded tests. Do
  not rerun on an unchanged commit. Re-read research §0 and §D9. — Verified 2026-12-06: R03-G07-08 recorded pass at dd0c8d74d; no rerun on the unchanged commit; research §0 and §D9 re-read
- [X] T-R03G0709-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `BesselFountainCore` gains
  `VisualCoreExperience`; `BesselFountainExperienceTests` gains `resources: [.copy("Fixtures")]`; seed
  `ExperienceTests/Fixtures/` with the two schema 1 fixtures (empty until generated). Expected: `swift build
  --build-tests --package-path Packages/ExperiencesRound03` (`--name host-build`) exit 0. — Verified 2026-12-06: BesselFountainCore gains VisualCoreExperience; ExperienceTests gains resources [.copy("Fixtures")]; two schema 1 fixtures seeded; .autonomy/migration/checks/R03-G07-09.host-build.json exit 0

## Phase 2: Foundational (reuse without forking)

- [X] T-R03G0709-003 (lead) Reuse check: every shared piece named in contracts/regression.md exists with its
  R03-G02-09 … R03-G06-09 signature (`grep` of the declarations in `Packages/VisualCore/Sources/VisualCoreExperience`,
  `VisualCoreTestSupport` and `Packages/VisualCoreRendering/Sources`); the agents' briefs name them; nothing is
  copied. Expected: the declarations found; `check_public_api.py` (`--name api-before`) exit 0. — Verified 2026-12-06: all 23 shared pieces of contracts/regression.md declared in VisualCoreExperience, VisualCoreTestSupport or VisualCoreRendering (SessionTranscript a struct, analyze A4); agent briefs name them; .autonomy/migration/checks/R03-G07-09.api-before.json exit 0

## Phase 3: US1 — Every fountain stays raisable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; alterations named. **Independent test**: the host suites.

- [X] T-R03G0709-004 [P] [US1] (agent A) `CoreTests/BesselFountainRegressionTests.swift` (write first): the shipped
  catalog gives 0 failures, split by band (5 tests of 20 levels through `RegressionExpect.band`, each under 10 s); 100
  of 100 witnesses raise the fountain through `BesselFountainPlay` in exactly their `stepCount` steps; each of the five
  catalog kinds (level layout; budget; witness target; witness steps; curriculum digest) on an in-memory copy gives
  its named failure and no other level fails (counterexample 2: bf-037 budget 8 → 4 gives `level bf-037 budget` and
  `level bf-037 witness`, research D2); the digest alteration through `RegressionExpect.digestAlterationProblems`; the
  regression pin equals `BesselFountainCurriculumTests.pinnedDigest`. — Verified 2026-12-06: host BesselFountain 137 and 210 tests pass, PROBE regression band 0-4 failures=0, counterexample bf-037 budget 8 -> 4 named, PROBE geometry-alteration bf-001 crown-up-0 (.autonomy/migration/checks/R03-G07-09.host-regression.json exit 0)
- [X] T-R03G0709-005 [P] [US1] (agent A) `Core/BesselFountainRegression.swift`: `FountainRegression`
  (`pinnedCurriculumDigest`, `catalogItem`, `parts` witness, budget, fewest, moves, unique, target, digest,
  `check(catalog:digest:)`, `check(entry:)`) on `RegressionCheck` and `RegressionCheck.replay`; re-solve at
  `BesselFountainSolver.defaultBudget` (refused, undecided or unsolvable is `fewest`); the witness replays the actions
  of `BesselFountainReplay.actions(for:)` built from the stored steps (ticks 1 … n, canonical control, commit at
  n + 1). `///` on every public declaration. — Verified 2026-12-06: host BesselFountain 137 and 210 tests pass, PROBE regression band 0-4 failures=0, counterexample bf-037 budget 8 -> 4 named, PROBE geometry-alteration bf-001 crown-up-0 (.autonomy/migration/checks/R03-G07-09.host-regression.json exit 0)
- [X] T-R03G0709-006 [P] [US1] (agent B) `SceneTests/BesselFountainGoldenTests.swift` (write first): the golden set
  (`GoldenFrameSet.problems` empty: 21 frames, keys `bf-001-t0` … `bf-081-t3` then `hero`, tick 0, size 256, hero
  bf-100); a changed save byte and an altered kept solution refused by name (R03-G07-08 codes, through
  `PuzzleSaveAlteration`); the 100 witnesses raise the fountain through `BesselFountainExperienceCore`
  (`CoreDriver.witnessRun`, `fountain.step` then `play.commit`) with the steps spent exact; `TierChecks.problems`
  empty for tiers 0 … 3 (FR-008). — Verified 2026-12-06: golden set 21 frames, flipped save byte and reversed kept solution refused, PROBE core-witness solved=100/100, tiers presentation-only (.autonomy/migration/checks/R03-G07-09.host-regression.json exit 0)
- [X] T-R03G0709-007 [P] [US1] (agent B) `Scene/BesselFountainGolden.swift`: `FountainGolden` (`levels` bf-001,
  bf-021, bf-041, bf-061, bf-081; `heroLevel` bf-100; `tiers` 4; `beat` 0; `size` 256; `frames` from
  `GoldenFrameSet.frames`). — Verified 2026-12-06: golden set 21 frames, flipped save byte and reversed kept solution refused, PROBE core-witness solved=100/100, tiers presentation-only (.autonomy/migration/checks/R03-G07-09.host-regression.json exit 0)
- [X] T-R03G0709-008 [US1] (lead) Install T-004 … T-007; host `swift test --package-path Packages/ExperiencesRound03
  --filter BesselFountain` (`--name host-regression`) exit 0; serial timing (`swift test --package-path
  Packages/ExperiencesRound03 --no-parallel --filter "BesselFountainRegressionTests|BesselFountainGoldenTests"`,
  `--name serial-times`): every test under 10 s (FR-012); API baseline and documented API for the new public
  declarations (`--name api`, `--name documented-api`). — Verified 2026-12-06: host-regression exit 0; serial-times exit 0 (slowest test 0.127 s, suites 0.239 s and 0.171 s, all under 10 s); api exit 0 (game modules outside the baseline, 6247 declarations unchanged); documented-api-2 exit 0 (the first attempt, documented-api, exit 2 on wrong arguments, stays on record)

## Phase 4: US2 — The picture does not drift (P1)

- [X] T-R03G0709-009 [P] [US2] (agent C) `ExperienceTests/BesselFountainGoldenFrameTests.swift` on
  `GoldenFrameSuite`: the manifest names every frame; the 21 frames drawn by `BesselFountainLitDrawing` without the
  glow pass at the stored target settings, beat 0, clues off, no highlight, no celebration, their tier's look and the
  R03-G07-05 framing, 256 × 256, through `GoldenFrameRender` and `GoldenManifest.checkOrWrite` equal their pins; the
  16 expanded shader sources (`vertex`, `backdrop-vertex`, the fourteen fragment programs) pass
  `ShaderSourcePins.check` (`RECORD` prints a probe); `GoldenManifest.alterationProblems` names missing, extra and
  malformed entries, `hero` and a shader pin (counterexample 1: the crowns program). — Verified 2026-12-06: golden manifest, 21 frames, 16 shader pins and alterations (crowns pin) pass on both runtimes; .autonomy/migration/checks/R03-G07-09.sim27-golden.json, .autonomy/migration/checks/R03-G07-09.sim26-golden.json exit 0
- [X] T-R03G0709-010 [P] [US2] (agent D) `ExperienceTests/BesselFountainLookParityTests.swift`: the 48 class × tier
  grids (the 12 `FountainPartClass` classes × tiers 0 … 3, 64 × 64 cells, every cell compared; 30 new, A1) within
  2/255 through `ParityScene` and `ParityGrid.inspect`; an existing R03-G07-05 … 07 case that already covers a class and tier counts
  as that grid; new cases are named `<class>-tier<t>`; the existing cases keep their names, tolerance and results. — Verified 2026-12-06: 30 new <class>-tier<t> grids within 2/255 (max 1/255), 48 pairs covered, existing cases unchanged; .autonomy/migration/checks/R03-G07-09.sim27-golden.json, .autonomy/migration/checks/R03-G07-09.sim26-golden.json exit 0
- [X] T-R03G0709-011 [US2] (lead) Generate the manifest on sim-27.2 with `TEST_RUNNER_VC_WRITE_GOLDENS=1` and fill the
  16 shader pins; commit; run the golden and parity suites on sim-27.2 and sim-26.5 with stills (`--name
  sim27-golden`, `--name sim26-golden`) exit 0. — Verified 2026-12-06: manifest of 21 frames and 16 shader pins recorded on sim-27.2 with the switch (write run fails on purpose, not attested); .autonomy/migration/checks/R03-G07-09.sim27-golden.json, .autonomy/migration/checks/R03-G07-09.sim26-golden.json exit 0
- [X] T-R03G0709-012 [US2] (lead) `python3 scripts/compare_stills.py --dir docs/apps/bessel-fountain/stills-golden`
  (`--name stills-compare`): worst difference at most 2/255. — Verified 2026-12-06: worst 0/255 limit 2/255 over 21 stills; .autonomy/migration/checks/R03-G07-09.stills-compare.json exit 0

## Phase 5: US3 — A real session works end to end (P1)

- [X] T-R03G0709-013 [P] [US3] (agent E) `ExperienceTests/BesselFountainSessionTests.swift`: one host of the input
  view, the experience core (seed 0, bf-001, `CoreDriver`), the guide panel and the lit drawing (tier 0, beat 0, 128 ×
  128) on `PuzzleSessionHosting` and `PuzzleSessionTestHosting`, through the 12 checkpoints of clarification 3
  (`fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`, `save`, `restore`, `watch-start`,
  `watch-end`); `stale` and the tail through `PuzzleSessionScript.staleAndLocked` and `saveRestoreWatch`; records with
  `SessionCheckpoint`, compares or writes with `SessionTranscript.checkOrWrite`; refusals leave the digest unchanged
  and are announced. — Verified 2026-12-06: 12 checkpoints (drag level 0 -> -1 via ScenePointerScript.drag, VoiceOver increment back to 0, blocked check naming ring 3, solve, save, restore, watch) match the transcript; .autonomy/migration/checks/R03-G07-09.sim27-session.json, .autonomy/migration/checks/R03-G07-09.sim26-session.json exit 0
- [X] T-R03G0709-014 [US3] (lead) Generate the transcript on sim-27.2 with the switch, commit it; run on sim-27.2 and
  sim-26.5 (`--name sim27-session`, `--name sim26-session`) exit 0. — Verified 2026-12-06: transcript of 12 checkpoints written on sim-27.2 with the switch; .autonomy/migration/checks/R03-G07-09.sim27-session.json, .autonomy/migration/checks/R03-G07-09.sim26-session.json exit 0

## Phase 6: US4 — Opening and closing never grows the game (P2)

- [X] T-R03G0709-015 [P] [US4] (agent F) `ExperienceTests/BesselFountainMemoryTests.swift`: 12 cycles of the lit and
  geometry drawings through `PuzzleMemoryCycles.run` with the `FootprintCycles.recordMessages` frame (3 frames at tier
  0, warning, 1 frame, close; 0 `gpuParts` after each warning and close; no leak); bound 16 × 1,048,576 bytes applied
  only with `BESSEL_FOUNTAIN_MEMORY_ISOLATED=1` (`FootprintCycles.isolatedKey(game:)`). — Verified 2026-12-06: 12 cycles, footprint 31,328,560 -> 31,426,864 bytes (+98,304, flat from cycle 4), gpuParts 0 after each warning and close; run alone isolated through bessel_fountain_regression.py --only memory; .autonomy/migration/checks/R03-G07-09.memory.json exit 0
- [X] T-R03G0709-016 [US4] (lead) Run the suite alone on sim-27.2 with
  `TEST_RUNNER_BESSEL_FOUNTAIN_MEMORY_ISOLATED=1` (`--name memory`) exit 0. — Verified 2026-12-06: 12 cycles, footprint 31,328,560 -> 31,426,864 bytes (+98,304, flat from cycle 4), gpuParts 0 after each warning and close; run alone isolated through bessel_fountain_regression.py --only memory; .autonomy/migration/checks/R03-G07-09.memory.json exit 0

## Phase 7: US5 — The checks run on every change, from one shared implementation (P2)

- [X] T-R03G0709-017 [P] [US5] (agent F) `scripts/bessel_fountain_regression.py`: `Settings.for_game` settings (parts
  host, sim27, sim26, memory, stills; the golden suite alone with stills, then the other suites except memory; the
  memory suite alone) and a snippet of its script test class on `GameRegressionScriptCase`. — Verified 2026-12-06: Settings.for_game with parts host, sim27, sim26, memory, stills (no presenter run, no package part); the memory part ran it (.autonomy/migration/checks/R03-G07-09.memory.json exit 0); script test class 8 tests
- [X] T-R03G0709-018 [US5] (lead) `scripts/test_scripts.py`: the Fountain class on `GameRegressionScriptCase`
  (dry-run plan, `--only`, `--skip-simulator`, pass, fail naming the part, NOT RUN for a missing runtime); the earlier
  classes unchanged; script tests alone (`--name script-tests`) exit 0. — Verified 2026-12-06: BesselFountainRegressionTests (8 tests) on GameRegressionScriptCase, earlier classes unchanged; script tests alone, .autonomy/migration/checks/R03-G07-09.script-tests.json exit 0
- [X] T-R03G0709-019 [US5] (lead) Run the seven commands (`--name fountain-regression`; `--name
  locksmith-regression`, `--name spires-regression`, `--name archipelago-regression`, `--name prism-regression`,
  `--name ripple-regression`, `--name helix-regression` with `--only host`) exit 0; CI's round-three host job (half a
  filter) runs the new host suites. — Verified 2026-12-06: seven commands pass: .autonomy/migration/checks/R03-G07-09.fountain-regression.json (host, sim27, sim26, memory, stills PASS) and .autonomy/migration/checks/R03-G07-09.{locksmith,spires,archipelago,prism,ripple,helix}-regression.json (--only host) exit 0; CI half a filter already names BesselFountain

## Phase 8: Polish and cross-cutting

- [X] T-R03G0709-020 (lead) Every Fountain suite on sim-27.2 and sim-26.5 (`--name sim27-all`, `--name sim26-all`). — Verified 2026-12-06: .autonomy/migration/checks/R03-G07-09.sim27-all.json, .autonomy/migration/checks/R03-G07-09.sim26-all.json exit 0 (Core, Scene and Experience suites pass on both runtimes)
- [X] T-R03G0709-021 (lead) Closing checks: ci-local a/b (`swift test --package-path Packages/ExperiencesRound03
  --filter "BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago"`, `--filter
  "HarmonicHelix|PrismSymphony|RippleClockwork"`), the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`), every existing package manifest checked. — Verified 2026-12-06: .autonomy/migration/checks/R03-G07-09.ci-local-a.json, ci-local-b, reference-1, reference-2 and the six <game>-package checks exit 0 (the Fountain has no package manifest yet; it joins at R03-G07-10)
- [X] T-R03G0709-022 (lead) README R03-G07 row, `docs/automatedtesting.md` (the R03-G07-09 bullet);
  `validate_docs.py` and `validate_autocreator.py` (`--name docs`, `--name docs-steering`). — Verified 2026-12-06: .autonomy/migration/checks/R03-G07-09.docs.json, .autonomy/migration/checks/R03-G07-09.docs-steering.json exit 0; README R03-G07 row and docs/automatedtesting.md bullet
- [ ] T-R03G0709-023 [device] After ImplementationLock-100: frame time and memory at each tier on D1–D3 (SC-008).
- [X] T-R03G0709-024 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`--name catalog`) as the last closing step before seal and record. — Verified 2026-12-06: converge appended nothing (2026-12-06: 12 FR and 7 buildable SC traced); .autonomy/migration/checks/R03-G07-09.catalog.json exit 0

## Analysis amendment log (2026-12-06, speckit-analyze)

- A1 (T-010, FR-005; MEDIUM, underspecified): the parity file already holds every class at tier 0 (`water-t…-b…`,
  `waterRising`, the neutral-ramp loop over the other ten classes) and six tier grids (`water-t1-b120-tier<t>` and
  `lidClear-tier<t>`, tiers 1 … 3); `ParityCase` already carries a per-case `tier`. The 48 pairs of FR-005 are those
  18 plus 30 new grids `<class>-tier<t>` (the ten other classes at tiers 1 … 3, neutral ramp, beat 0); every
  existing case keeps its name, tier and result.
- A2 (T-009, T-013; LOW): "no celebration" is the drawing's default (`setCelebration` untouched); the golden and
  session frames never call it.
- A3 (T-004, FR-003; LOW): counterexample 2 lowers bf-037's budget 8 → 4, below its 5 steps, so the replay is refused
  at the fifth step (`budgetExhausted`, part `witness`) and the budget part fails (`budget`).
- A4 (T-006, T-013; LOW): `BesselFountainGame` conforms to `PuzzleSessionGame` (R03-G07-08,
  `Scene/BesselFountainSave.swift`), so the shared `PuzzleSaveAlteration`, `CoreDriver.witnessRun` and
  `PuzzleSessionScript` apply unchanged; `SessionTranscript` is a shared struct (`checkOrWrite(_:names:fixture:…)`).
- A5 (T-013; LOW): checkpoint `drag` steps slot 0's level from 0 to −1 (allowed: level limit 1); `voiceover`
  increments it back to 0; `check` commits at level 0 and is blocked (a crown unmet), so the status names it.

Source checks (2026-12-06): every shared piece of contracts/regression.md is declared in
`Packages/VisualCore/Sources/VisualCoreExperience`, `VisualCoreTestSupport` or
`Packages/VisualCoreRendering/Sources/VisualCoreRendering`; `FountainPartClass` has the 12 classes of data-model.md.

Stale assumptions to verify before execution: the framing helpers of `BesselFountainLitStillTests` are reachable from
the new suite (`@testable import` in the same test target); `RegressionExpect.band`'s probe line format is the
earlier games'.

No CRITICAL or HIGH finding; coverage of FR-001 … 012 and SC-001 … 008 is 100 % (SC-008 by the [device] T-023).
Unique mechanic and shader signature unchanged by this feature: radial drum-mode slots whose summed wave raises the
fountain through crown windows past lids, and the glass basin with an emissive ring-wave water sheet (pinned by the
16 shader pins).

## Dependencies

T-001 → T-002 → T-003 → one wave (T-004 … T-007, T-009, T-010, T-013, T-015, T-017 drafted in parallel) → T-008 (US1)
→ US2, US3, US4 (independent; they share the fixtures folder of T-002) → US5 (needs the suites it runs) → Polish →
T-024.

## Parallel examples

- The wave: A (T-004, T-005), B (T-006, T-007), C (T-009), D (T-010), E (T-013), F (T-015, T-017): six agents.
- Simulator runs: sim-27.2 and sim-26.5 in parallel; the memory suite alone.

## Implementation strategy

MVP US1 (host regression) first, then US2 and US3 (simulator goldens and session), US4, and US5 last, since its
command runs the other parts.
