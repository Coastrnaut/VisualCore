# Tasks: R02-G24-02 — Crystal Quarry: level generator and solver witness

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-02. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G24-02 --name <check> -- <command>` (never a scratchpad path; recorded
only after every agent has reported; read `exit=` before ticking). Commit after every task (no trailers). Tests short (<
10 s each). No {owner} or {device} tasks. Every `host` … `host-6` check runs `swift test --package-path
Packages/ExperiencesRound02 --filter CrystalQuarry`. New sources go in `CrystalQuarry/Core/Content/`. No agent sets
`CRYSTAL_QUARRY_WRITE_WITNESSES` (an isolated copy's `docs` may be the repo's); the lead checks `git status --short
docs/` after every agent run.

## Phase 1: Setup

- [X] T-R02G2402-001 Baselines after R02-G24-01 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-29: run-checks R02-G24-02/baseline-host, baseline-timing, baseline-round02-1 (with CrystalQuarry), -2, -3c, -3e, -3f all exit=0 after R02-G24-01's record
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`), `-2`, `-3c`, `-3e`, `-3f` on the
  committed tree

## Phase 2: Foundational

- [X] T-R02G2402-002 Edit `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryError.swift` (`generation(Int)` — Verified 2026-11-29: run-check R02-G24-02/host exit=0 (34 XCTest + 29 Swift Testing; manifest tests: 100 entries, bands, budgets, emphases, concepts and pinned entries equal the archived manifest); error cases generation and witness added
  → "r02-g24.generation", `witness(String)` → "r02-g24.witness"; no other kernel change); create
  `Core/Content/CrystalQuarryManifest.swift` (the 100 entries with provenance) with
  `CoreTests/CrystalQuarryManifestTests.swift` (agent C may draft: 100 entries, bands, budgets, emphases and concepts
  equal the archived manifest); `--name host`

## Phase 3: Stories 1 and 2 — solvable levels from planned seeds (P1) 🎯

- [X] T-R02G2402-003 [US1] [US2] Create `Core/Content/CrystalQuarryDifficulty.swift`, `CrystalQuarrySolver.swift` — Verified 2026-11-29: run-check R02-G24-02/host-2 exit=0 (existing CrystalQuarry tests pass with the pipeline); the whole catalog measured in an isolated copy: all 100 entries accepted at the spec's profiles, witness lengths 2,2,3,3,4, highest work 1 840 (bound 50 000), catalog about 15 s, slowest group of five 3.4–4.0 s; recorded in research R4; generator interpretations (energy at least 1, seam rule, target cells) written into spec Q1
  (clarification Q3: breadth-first by action count, loss 16 × buried + 1 024 on `energy`, `gem` or `collapse`, plans as
  ordered splits and a set of lifts, reachability, depth ≤ p, work bound 50 000, replay through the play),
  `CrystalQuarryGenerator.swift` (clarifications Q1–Q2: draw order, band profiles, the probe with the kernel's rock
  rules, targets, nodes, seams and critical parts from the winning plan, skips including too few qualifying cells, at
  most 1 024 candidates, `generation(n)`) and `CrystalQuarryCatalog.swift` (cached catalog, digest, progression);
  measure the whole catalog once in an isolated copy (accepted candidate index per band, work, witness lengths, slowest
  level and group of five) and record it in research R4 (profile changes written back to spec Q2, research, data model
  and plan in the same commit); `--name host-2`
- [X] T-R02G2402-004 [P] [US1] Create `CoreTests/CrystalQuarrySolverTests.swift` (agent A: minimal plans; the — Verified 2026-11-29: run-check R02-G24-02/host-3 exit=0 (35 Swift Testing tests in 4 suites; 6 solver tests: minimal plans on all 100, independent enumeration on the two smallest per band, work counts, loss formula, replay through the play, nil below the minimal length)
  independent enumeration of every shorter action sequence through the puzzle moves, no visited set, on the two levels
  with the smallest move space per band; per-depth counts equal; work counted; plans replay); `--name host-3`
- [X] T-R02G2402-005 [P] [US2] Create `CoreTests/CrystalQuarryGeneratorTests.swift` (agent C: determinism, manifest — Verified 2026-11-29: run-check R02-G24-02/host-4 exit=0 (53 Swift Testing tests in 5 suites; 17 generator tests: band profiles, determinism, gems and plan rules, energy at least 1, skip reasons forced, neighbour rule, generation(7), content source scan)
  budgets, band profiles respected, skip reasons, neighbour rule, `generation(n)` on an impossible profile, source scan
  of `Core/Content/` for clock and floating-point tokens); `--name host-4`

## Phase 4: Stories 3 and 4 — difficulty and witnesses (P2)

- [X] T-R02G2402-006 [P] [US4] Create `Core/Content/CrystalQuarryWitness.swift` and — Verified 2026-11-29: run-check R02-G24-02/host-5 exit=0 (67 Swift Testing tests in 6 suites; 14 witness tests: round trip byte-identical, digests pinned, chunk grid and adjacency against the seeds, every refusal and tampering named)
  `CoreTests/CrystalQuarryWitnessTests.swift` (agent B: clarification Q5 layout; digests, fingerprints, terminal commit
  report (reachable exposed seam count, pieces, support graph, energy), chunk grid and adjacency checked against the
  seeds, counterexample, difficulty, skipped; schema 1 sorted keys; damaged, edited and newer refused; verify replays);
  `--name host-5`
- [X] T-R02G2402-007 [US3] [US4] Create `CoreTests/CrystalQuarryCatalogTests.swift` (20 groups of 5 levels: witness — Verified 2026-11-29: witnesses-write (CRYSTAL_QUARRY_WRITE_WITNESSES=1) wrote 001 … 100 (SHA-256 of the concatenation 5377e66b…3883, equal to the isolated copy's); its exit=1 was only the file-count test racing the parallel writes; host-6 exit=0 without the flag (74 Swift Testing tests in 7 suites: 20 witness groups byte-identical and verified, pinned digest eae8c1a8…01ef, progression, neighbour rule, content and novelty boundaries)
  replay wins within budget, minimality counts, byte-identical witness files, pinned digest, progression rule, band
  means not falling, neighbour rule, `testCrystalQuarryContentBoundary` and `testCrystalQuarryNoveltyBoundary` with
  seeded neighbouring-input checks, seeds 2_532 and 2_537) and write `docs/games/crystal-quarry/levels/001.witness.json`
  … `100` once with `CRYSTAL_QUARRY_WRITE_WITNESSES=1`; `--name host-6`

## Phase 5: Regression, documentation and close

- [X] T-R02G2402-008 Docs: `docs/architecture/crystal-quarry.md` (content pipeline), — Verified 2026-11-29: docs: architecture content pipeline, package README, automatedtesting.md (with the --no-parallel witness-write lesson); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2402-009 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: rendering-27, rendering-26, experiences, host-full all exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-02.{rendering-27,rendering-26,experiences,host-full}.json)
  host-full`
- [X] T-R02G2402-010 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: reference-1 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-02.reference-1.json)
- [X] T-R02G2402-011 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: reference-2 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-02.reference-2.json)
- [X] T-R02G2402-012 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: script-tests exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-02.script-tests.json)
- [X] T-R02G2402-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended; README row and gate list updated (232 features); seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → 002 → 003 (lead) → {004 (agent A), 005 (agent C), 006 (agent B)} → 007 (lead) → 008 … 013. Shared files
(error, manifest, difficulty, solver, generator, catalog, catalog tests, witness files, docs) stay with the lead. MVP:
Stories 1 and 2. Coverage: FR-001, 007 → 003, 005; FR-002 → 003, 004; FR-003, 005 → 003, 007; FR-004 → 006, 007;
FR-006 → 002, 008 … 012; FR-008 → 007; SC-001 … 005, 007 → 003 … 007; SC-006 → 008 … 012.
