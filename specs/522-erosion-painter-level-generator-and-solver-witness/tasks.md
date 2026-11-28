# Tasks: R02-G23-02 — Mycelium Architect: level generator and solver witness

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G23-02. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G23-02 --name <check> -- <command>` (never a scratchpad path; recorded
only after every agent has reported; read `exit=` before ticking). Commit after every task (no trailers). Tests short
(< 10 s each). No {owner} or {device} tasks. Every `host` … `host-5` check runs `swift test --package-path
Packages/ExperiencesRound02 --filter ErosionPainter`. New sources go in `ErosionPainter/Core/Content/`.

## Phase 1: Setup

- [X] T-R02G2302-001 Baselines after R02-G23-01 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-28: 2026-11-28: baseline-host, baseline-timing, baseline-round02-1 (VoxelOrigami|MyceliumArchitect|ErosionPainter)/2/3c/3e/3f exit=0
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter`), `-2`, `-3c`, `-3e`, `-3f` on the committed tree

## Phase 2: Foundational

- [X] T-R02G2302-002 Kernel extension: before editing record one literal fingerprint of a hand level from the — Verified 2026-11-28: 2026-11-28: rain-sites extension (level, play, puzzle, error generation/witness) and ErosionPainterRainSitesTests (pinned fingerprint 99e87910… and stored form without rain sites unchanged) installed; host exit=0 (37 XCTest + 25 Swift Testing)
  unchanged kernel; edit `Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterLevel.swift` (optional
  `rainSites`: "nil or 2 … 12 distinct cells, on the board, not an outlet or a fixed rain cell, ascending; refusals
  "rain site count", "rain site", "rain site taken" after the overlap checks and before "nothing playable"; omitted from
  the stored form and fingerprint when nil"), `ErosionPainterPlay.swift` (`changed` refuses `.action("not a rain
  site")` for a rain off the level's rain sites), `ErosionPainterPuzzle.swift` (rains on rain sites only, through the
  play's rule), `ErosionPainterError.swift` (`generation(Int)` → "r02-g23.generation", `witness(String)` →
  "r02-g23.witness"); create `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterRainSitesTests.swift`
  (the pinned fingerprint and byte-identical stored form without rain sites, round trip with rain sites, the refusals
  in order, the play's and puzzle's off-site refusal); `--name host`

## Phase 3: Stories 1 and 2 — solvable levels from planned seeds (P1) 🎯

- [X] T-R02G2302-003 [US1] [US2] Create `Core/Content/ErosionPainterManifest.swift` (the 100 entries with — Verified 2026-11-28: 2026-11-28: manifest, difficulty, solver (loss with the drainage tolerance), generator and the lean judge with its equivalence tests installed; catalog measured in an isolated copy (all 100 generate, about 21 s; research R4) with band 4 and 5 epochs and the candidate bound 4 096 written back to spec Q2, research, data model and plan; host-2 exit=0 (37 XCTest + 28 Swift Testing)
  provenance), `ErosionPainterDifficulty.swift`, `ErosionPainterSolver.swift` (clarification Q3: breadth-first by
  action count, loss order, reachability, depth ≤ p, work bound 20 000, replay through the play) and
  `ErosionPainterGenerator.swift` (clarification Q2: draw order, band profiles, canyon, ridges and basin from the
  winning run, skips, at most 4 096 candidates (measured, research R4), `generation(n)`, catalog, digest); measure the whole catalog once in an isolated copy
  (accepted candidate index per band, work, witness lengths, slowest level and group of five) and record it in
  research R4 (profile changes written back to spec Q2, research, data model and plan in the same commit); `--name
  host-2`
- [X] T-R02G2302-004 [P] [US1] Create `CoreTests/ErosionPainterSolverTests.swift` (agent A: minimal plans; the — Verified 2026-11-28: 2026-11-28: ErosionPainterSolverTests (agent A: minimal plans, independent enumeration on the two smallest levels per band, work and loss on one shared sweep per band, replay; each test under 7 s serially) installed; host-3 exit=0 (37 XCTest + 36 Swift Testing)
  independent enumeration of every shorter action sequence through the puzzle moves, no visited set, on the two levels
  with the smallest move space per band; per-depth counts equal; work counted; plans replay); `--name host-3`
- [X] T-R02G2302-005 [P] [US2] Create `CoreTests/ErosionPainterGeneratorTests.swift` (agent C: determinism, — Verified 2026-11-28: 2026-11-28: ErosionPainterGeneratorTests (agent C: manifest, pinned band profiles as measured, determinism, grid rules, skip reasons, neighbour rule, generation(n), source scan; 16 tests) installed; host-4 exit=0 (37 XCTest + 52 Swift Testing)
  manifest budgets, band profiles respected, skip reasons, neighbour rule, `generation(n)` on an impossible profile,
  source scan of `Core/Content/` for clock and floating-point tokens); `--name host-4`

## Phase 4: Stories 3 and 4 — difficulty and witnesses (P2)

- [X] T-R02G2302-006 [P] [US4] Create `Core/Content/ErosionPainterWitness.swift` and — Verified 2026-11-28: 2026-11-28: ErosionPainterWitness (agent B: schema 1, digests, fingerprints, erosion report with ledger and outlet graph, counterexample, difficulty; unbalanced ledger refused) and its tests (12) installed; host-5 exit=0 (37 XCTest + 64 Swift Testing)
  `CoreTests/ErosionPainterWitnessTests.swift` (agent B: clarification Q5 layout; digests, fingerprints, terminal
  erosion report (ledger and outlet graph; an unbalanced ledger refused), counterexample, difficulty, skipped; schema 1 sorted keys; damaged, edited and newer refused; verify replays);
  `--name host-5`
- [X] T-R02G2302-007 [US3] [US4] Create `CoreTests/ErosionPainterCatalogTests.swift` (20 groups of 5 levels: witness — Verified 2026-11-28: 2026-11-28: ErosionPainterCatalogTests (pinned digest 4237a40d…, progression, band means 1, 2, 3, 3, 4, neighbour rule, content and novelty boundaries seed 2_527, 20 groups each under 3 s) and the 100 witness files (written once with EROSION_PAINTER_WRITE_WITNESSES=1, then byte-identical) installed; host-6 exit=0 (37 XCTest + 73 Swift Testing)
  replay wins within budget, minimality counts, byte-identical witness files, pinned digest, progression rule, band
  means not falling, neighbour rule, `testErosionPainterContentBoundary` and `testErosionPainterNoveltyBoundary`
  with seeded neighbouring-input checks) and write `docs/games/erosion-painter/levels/001.witness.json` … `100` once
  with `EROSION_PAINTER_WRITE_WITNESSES=1`; `--name host-6`

## Phase 5: Regression, documentation and close

- [X] T-R02G2302-008 Docs: `docs/architecture/erosion-painter.md` (content pipeline), — Verified 2026-11-28: 2026-11-28: docs (architecture content pipeline, package README, automatedtesting; contracts/api.md public names beyond the contract); validate_docs PASS; round02-host-1/2/3c/3e/3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2302-009 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-28: 2026-11-28: rendering-27, rendering-26, experiences, host-full exit=0
  host-full`
- [X] T-R02G2302-010 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: 2026-11-28: reference-1 exit=0
- [X] T-R02G2302-011 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: 2026-11-28: reference-2 exit=0
- [X] T-R02G2302-012 Script tests, run alone (`--name script-tests`) — Verified 2026-11-28: 2026-11-28: script-tests exit=0, run alone
- [X] T-R02G2302-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: 2026-11-28: converge round 1 converged (nothing appended); README row, feature count and gate list updated
  README row and gate list updated

## Dependencies and parallel work

001 → 002 → 003 (lead) → {004 (agent A), 005 (agent C), 006 (agent B)} → 007 (lead) → 008 … 013. Shared files
(kernel, manifest, difficulty, solver, generator, catalog tests, docs) stay with the lead. MVP: Stories 1 and 2.
Coverage: FR-001, 007 → 003, 005; FR-002 → 003, 004; FR-003, 005 → 003, 007; FR-004 → 006, 007; FR-006 → 002, 008 …
012; FR-008 → 007; FR-009 → 002; SC-001 … 005, 007 → 003 … 007; SC-006 → 008 … 012.
