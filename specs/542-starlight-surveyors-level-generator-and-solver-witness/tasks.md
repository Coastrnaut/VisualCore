# Tasks: R02-G25-02 — Starlight Surveyors: level generator and solver witness

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-02. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G25-02 --name <check> -- <command>` (never a scratchpad path; recorded
only after every agent has reported; read `exit=` before ticking). Commit after every task (no trailers). Tests short
(each test's own work < 10 s on a debug host build; the shared per-process catalog build is paid once by the first test
that touches it, measured locally and recorded in research R4, never asserted on CI). No {owner} or {device} tasks
(host-only proof, spec Excluded scope). Every `host` … `host-6` check runs `swift test --package-path
Packages/ExperiencesRound02 --filter StarlightSurveyors`. New sources go in `StarlightSurveyors/Core/Content/` (feature
541's non-recursive scan of `Core/` keeps its list). Neighbouring-input seeds 2_542 (content) and 2_547 (novelty). No
agent sets `STARLIGHT_SURVEYORS_WRITE_WITNESSES` (an isolated copy's `docs` is the repo's); the lead checks `git status
--short docs/` after every agent run.

## Phase 1: Setup

- [X] T-R02G2502-001 Baselines after R02-G25-01 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-29: run-checks R02-G25-02/baseline-host, baseline-timing, baseline-round02-1 (with StarlightSurveyors), -2, -3c, -3e, -3f all exit=0 after R02-G25-01's record
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`, `-3c`,
  `-3e`, `-3f` on the committed tree

## Phase 2: Foundational

- [X] T-R02G2502-002 Edit `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsError.swift` — Verified 2026-11-29: run-check R02-G25-02/host exit=0: StarlightSurveyorsManifestTests 17 (100 entries, 20 per band, budgets, period-5 emphasis, pinned seeds, provenance, error codes generation and witness)
  (`generation(Int)` → "r02-g25.generation", `witness(String)` → "r02-g25.witness"; no other kernel change, no play
  refusal added, research R1); create `Core/Content/StarlightSurveyorsManifest.swift` (the 100 entries with
  provenance; `witnessPath` "docs/games/starlight-surveyors/levels/NNN.witness.json") with
  `CoreTests/StarlightSurveyorsManifestTests.swift` (agent C may draft: 100 entries, 20 per band, budgets 8 … 11,
  10 … 13, 12 … 15, 14 … 17, 16 … 19 by band; "emphasis, concept and keep-out repeat with period 5 in manifest order,
  4 of each per band"; seeds and pinned entries equal `planning_index.py levels --experience R02-G25`); `--name host`

## Phase 3: Stories 1 and 2 — solvable levels from planned seeds (P1) 🎯

- [X] T-R02G2502-003 [US1] [US2] Create `Core/Content/StarlightSurveyorsDifficulty.swift` (loss, solution, difficulty; — Verified 2026-11-29: run-check R02-G25-02/host-2 exit=0 (sources compile with the kernel; all kernel and manifest tests pass); research R4 records the measured catalog: 100 levels within 1,024 candidates, build 4.1-4.9 s, digest c964…6e53
  loss ordered by unlocked, failing, then the exact error sum over a common denominator in `Int128`, compared by
  `multipliedFullWidth`, research R5), `StarlightSurveyorsSolver.swift` (clarification Q3: breadth-first by turns and
  zooms over states (pose, checkpoints locked), visited across all depths, a layer settled in discovery order, one unit
  of work per settled state, a free lock only where the next checkpoint passes, depth ≤ p and never beyond the budget,
  pass verdict memoised per (checkpoint, pose), `workBound` 486_031, nearest miss below the witness length, replay
  through the play), `StarlightSurveyorsGenerator.swift` (clarifications Q1–Q2: draw order, band profiles
  turnable/zooms/checkpoints/pairs/p/bright/plain/radius/near 2/2/1/1/3/1/4/16/16, 2/3/2/1/4/1/5/14/32,
  3/3/2/2/5/2/6/12/48, 3/4/3/2/6/2/7/10/64, 3/5/3/2/7/3/8/8/64; `align aperture` radius − 4 on the last checkpoint,
  `commit alignment` one checkpoint more; skips `draw`, `refused`, `plan`, `shorter`, `solver`, `sameSky`; `drawTries`
  64; at most `candidateBound` 1_024 candidates, then `generation(n)`) and `StarlightSurveyorsCatalog.swift` (cached
  catalog with `Mutex`, digest id "starlight-surveyors", progression); measure the whole catalog once in an isolated
  copy (accepted candidate index and skip reasons per band, work per level and catalog, witness lengths, slowest level
  and group of five, enumeration and validator times) and record it in research R4 (profile changes by the R4 ladder
  written back to spec Q2, research, data model and plan in the same commit); `--name host-2`
- [X] T-R02G2502-004 [P] [US1] Create `CoreTests/StarlightSurveyorsSolverTests.swift` (agent A: minimal plans of — Verified 2026-11-29: run-check R02-G25-02/host-3 exit=0: StarlightSurveyorsSolverTests (minimal plans on all 100, counted work and recount, exact loss order, kernel agreement (failing-pair errors only, spec Q3), replay, nil below p, validator in bands 1-2, enumeration in bands 3-5)
  length p on all 100; work counted and ≤ 486_031; loss order and exact error sums; plans replay through the play; nil
  below the minimal length; independent check on the two levels with the least solver work per band:
  `PuzzleValidator.certify` with `FairnessBudget(minLength: p + C, maxLength: p + C, maxBranching: 9, nodeBudget:
  1_000_000)` valid with shortest p + C in bands 1–2; every sequence of exactly p − 1 turns and zooms (no visited set,
  greedy earliest passing locks, kernel verdict memo) finds no win in bands 3–5, one test per band); `--name host-3`
- [X] T-R02G2502-005 [P] [US2] Create `CoreTests/StarlightSurveyorsGeneratorTests.swift` (agent C: determinism, — Verified 2026-11-29: run-check R02-G25-02/host-4 exit=0: StarlightSurveyorsGeneratorTests 21 (band profiles, emphasis rules, skip reasons, determinism, generation refusal)
  manifest budgets, band profiles respected, emphasis rules (first action, tightest radius, extra checkpoint), plan
  never turns back, bright stars glare at no locked pose, skip reasons forced, neighbour rule, `generation(n)` on an
  impossible profile, source scan of `Core/Content/` for clock and floating-point tokens); `--name host-4`

## Phase 4: Stories 3 and 4 — difficulty and witnesses (P2)

- [X] T-R02G2502-006 [P] [US4] Create `Core/Content/StarlightSurveyorsWitness.swift` and — Verified 2026-11-29: run-check R02-G25-02/host-5 exit=0: StarlightSurveyorsWitnessTests (stored form, digests, decode refusals newer-schema/malformed/witness, replay)
  `CoreTests/StarlightSurveyorsWitnessTests.swift` (agent B: clarification Q5 and research R7 layout; state digests
  of `pose=[x,y,z,q];locks=[x,y,z,q],…;spent=s` (16 hex), fingerprints, terminal report (per locked checkpoint its
  pose; per pair star, lens, camera, u, v, residual, error as reduced fractions; outcome), counterexample, difficulty,
  skipped; schema 1 sorted keys, one final newline; damaged, edited and newer refused (`malformed("unreadable")`,
  `malformed("level")`, `newer-schema`); `verify()` replays and names the first differing part); `--name host-5`
- [X] T-R02G2502-007 [US3] [US4] Create `CoreTests/StarlightSurveyorsCatalogTests.swift` (20 groups of 5 levels: — Verified 2026-11-29: run-checks R02-G25-02/witnesses-write exit=0 (100 witness files written with STARLIGHT_SURVEYORS_WRITE_WITNESSES=1) and host-6 exit=0 without the switch: 99 tests in 8 suites (catalog digest c964…6e53 pinned, 20 witness groups, progression 3…7, content boundary 2_542, novelty boundary 2_547)
  witness replay wins within budget, minimality counts, byte-identical witness files, pinned digest, progression rule
  on witness lengths 3, 4, 5, 6, 7, band means not falling, neighbour rule, `testStarlightSurveyorsContentBoundary`
  and `testStarlightSurveyorsNoveltyBoundary` (removing any one turn or zoom fails the commit) with seeded
  neighbouring-input checks, seeds 2_542 and 2_547) and write `docs/games/starlight-surveyors/levels/001.witness.json`
  … `100` once in the repo with `--name witnesses-write -- env STARLIGHT_SURVEYORS_WRITE_WITNESSES=1 swift test
  --package-path Packages/ExperiencesRound02 --no-parallel --filter StarlightSurveyorsCatalogTests`; `--name host-6`
  without the flag

## Phase 5: Regression, documentation and close

- [X] T-R02G2502-008 Docs: `docs/architecture/starlight-surveyors.md` (content pipeline), — Verified 2026-11-29: docs updated (architecture generator and witness, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2502-009 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: run-checks R02-G25-02/rendering-27, rendering-26, experiences, host-full all exit=0
  host-full`
- [X] T-R02G2502-010 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G25-02/reference-1 exit=0
- [X] T-R02G2502-011 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G25-02/reference-2 exit=0
- [X] T-R02G2502-012 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: run-check R02-G25-02/script-tests exit=0 (run alone)
- [X] T-R02G2502-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: round 1 appended T-014 (contract list), implemented; round 2 converged, nothing appended; README row and gate list updated; seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → 002 → 003 (lead) → {004 (agent A), 005 (agent C), 006 (agent B)} → 007 (lead) → 008 … 013. Shared files
(error, manifest, difficulty, solver, generator, catalog, catalog tests, witness files, docs) stay with the lead. MVP:
Stories 1 and 2. Coverage: FR-001, 007 → 003, 005; FR-002 → 003, 004; FR-003, 005 → 003, 007; FR-004 → 006, 007;
FR-006 → 002, 008 … 012; FR-008 → 007; FR-009 → 002, 003, 005, 007; SC-001 … 005, 007 → 003 … 007; SC-006 → 003,
008 … 012.

## Phase 7: Convergence

- [X] T-R02G2502-014 List in `specs/542-starlight-surveyors-level-generator-and-solver-witness/contracts/api.md`, — Verified 2026-11-29: contracts/api.md lists every public name beyond the contract with its reason (a scripted comparison of the public declarations of Core/Content/*.swift against the contract text found no other); validate_docs PASS
  each with its reason, the public names the implementation added beyond the contract (the memberwise initializers of
  `StarlightSurveyorsLoss`, `StarlightSurveyorsSolution`, `StarlightSurveyorsDifficulty`,
  `StarlightSurveyorsGeneratedLevel`, `StarlightSurveyorsBandProfile` and `StarlightSurveyorsManifestEntry`, and the
  public stored fields of the witness types) per plan: contract rule (partial)
