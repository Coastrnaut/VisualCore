# Tasks: R02-G24-01 — Crystal Quarry: playable rule kernel

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-01 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G24-01 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Fixture seed
2_531, neighbouring checks seed 2_536; tests stay short (< 10 s each). No {owner} or {device} tasks (pure logic); no
GLSL in this feature (the pieces, energy, lifts, support, exposure and outcome of the commit report are the CPU
reference the renderer of R02-G24-03 will consume). Agents compile but run no tests while the lead's baselines or chain
run. Every `host` … `host-5` check runs `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`.
Public names beyond the contract (memberwise initializers, word helpers, range constants) are listed in contracts/api.md
with their reasons as they are added (feature 501's convergence lesson).

## Phase 1: Setup

- [X] T-R02G2401-001 Baselines after X-R02-G23's follow-through is committed: `--name baseline-host`, `--name — Verified 2026-11-29: run-checks R02-G24-01/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 on the committed tree after X-R02-G23's follow-through; rendering baseline = X-R02-G23 visualcore-rendering exit=0
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters as at R02-G23-10,
  without `CrystalQuarry`, on the committed tree before the targets exist); the rendering baseline is X-R02-G23's
  visualcore-rendering run

## Phase 2: Foundational

- [X] T-R02G2401-002 Edit `Packages/ExperiencesRound02/Package.swift` (+ `CrystalQuarryCore` depending on — Verified 2026-11-29: run-check R02-G24-01/host exit=0 (16 XCTest level tests in 0.86 s: ranges, refusals, stored form, chunk ties, plane sides, costs, piece names, exposure, support, hand cases, 500 fixtures, words); package targets and CI half b filter + CrystalQuarry; extra public names listed in contracts/api.md
  VisualCoreSimulation and VisualCoreMath, path `CrystalQuarry/Core`; `CrystalQuarryCoreTests`, path
  `CrystalQuarry/CoreTests`, depending on CrystalQuarryCore, VisualCoreSimulation and VisualCoreMath; product) and
  `.github/workflows/ci.yml` (job `round02-host-tests`, matrix `group: b`: `|CrystalQuarry` appended after
  `ErosionPainter` in its `--filter`; half a unchanged); create
  `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryError.swift` (codes "r02-g24.level, .action, .budget,
  .stage, .stale, .newer-schema, .malformed"), `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryRock.swift`
  (cells "(column, row) from (0, 0)", "ordered by (row, column)"; directions N, E, S, W; chunks "least squared distance,
  ties to the lower seed index"; planes "horizontal r < k (k 1 … H − 1), vertical c < k (1 … W − 1), rising c + r < k
  (1 … W + H − 2), falling c − r < k (−(H − 2) … W − 1)"; pieces named by their first cell in (row, column) order; a
  split "both sides non-empty; cost = edge-adjacent pairs of the piece separated"; a seam crossed "both nodes in the
  split piece on different sides"; exposure "north of row 0 off the face, or any neighbour in a lifted piece; sides and
  bed are walls"; support "holds a row H − 1 cell or shares an edge with a supported piece not lifted"; the commit of
  data-model.md: splits in plan order (`energy` when cost > energy left; `gem` when a critical seam is crossed), lifts
  in ascending piece-name order (`gem` when a lifted piece holds a critical node), then `collapse` (first unsupported
  piece), then `buried` (first unexposed target in (row, column)), otherwise won; the report "exact; computed after
  every action; never decides by itself"), `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryLevel.swift`
  ("difficulty 1 … 5, width W 4 … 12, height H 4 … 10, seeds 3 … 12 at distinct cells, bedrock 0 … 3 seed indices whose
  chunks hold a row H − 1 cell, planes 2 … 16 distinct, nodes 2 … 16 at distinct non-bedrock cells with kind plain,
  critical or target (targets 1 … 8), seams 1 … 24 joining nodes within Chebyshev distance 1 … 3 (a < b), energy
  1 … 99, budget 1 … 24", tutorial, seed, id; refused `r02-g24.level` on every rule of data-model.md (out of range,
  duplicate, a disconnected chunk, no plane crossing a non-bedrock chunk, nothing liftable, all targets exposed at
  load); cells, planes, pieces, nodes, seams, energy, failures and progress named in words (FR-R02G2401-013); JSON
  schema 1 with sorted keys and fingerprint; decode order "broken JSON → `malformed`; schema > 1 → `newer-schema`;
  schema below 1 or a missing field → `malformed`; a value the initializer refuses → `level`; a fingerprint mismatch →
  `malformed`") and `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryFixtures.swift` (seeded levels
  with known winning plans, `SeededRandom(seed: 2_531)`: seeds and planes drawn, a winning plan of splits and lifts run
  through the kernel, targets taken from cells the plan exposes, critical seams and nodes chosen among those the plan
  keeps, energy at least the plan's cost, then a starting state that does not win) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryLevelTests.swift` (ranges, every refusal, stored
  form, chunk ties, plane sides, cut costs, piece names, exposure, support, hand cases, fixtures, words); `--name host`

## Phase 3: Story 1 — plan the breaks that open the rock onto the gem network (P1) 🎯

- [X] T-R02G2401-003 [P] [US1] Create `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryRockTests.swift` — Verified 2026-11-29: run-check R02-G24-01/host-2 exit=0 (25 XCTest tests; 9 rock tests: an independent reference equal to the kernel on 500 seeded runs, energy, critical seam, collapse, ties, plane extremes, piece names, open face, walls)
  (agent A: an independent reimplementation of the chunks, planes, splits, costs, piece names, seam crossing,
  exposure, support and the commit judge, written from the spec's clarifications and data-model.md only, compared with
  the kernel on 500 seeded runs: every piece map, cost, exposed node and seam, supported piece and the outcome equal;
  hand cases: a split cost one unit either side of the energy left, a cut one cell either side of a critical seam, a
  lift one piece either side of collapse, ties in chunk membership, each plane direction's side rule, a target exposed
  only through the open face, the side walls never open); `--name host-2`

## Phase 4: Stories 2 and 3 — failures, undo, redo, replay (P1)

- [X] T-R02G2401-004 [P] [US1] [US2] [US3] Create — Verified 2026-11-29: run-check R02-G24-01/host-3 exit=0 (25 XCTest + 18 Swift Testing play tests: 500 fixtures win on commit, every failure named, budget, no refunds, rotation, refusals reachable, undo/redo fingerprints, 500 traces replay, tampered traces refused); fixtures gain the actions helper
  `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryPlay.swift` (agent B: stages "loading, tutorial, playing,
  paused, won, failed, result"; `select(plane)`, `rotate`, `split(cell)`, `unsplit`, `lift(cell)`, `unlift(cell)`
  validated in the order stage, previous fingerprint, action ("a plane not in the set or already selected; rotate with
  one direction; split off the lattice, on a bedrock or lifted piece, with an empty side or repeated; unsplit with no
  split or while a lift names a piece it made; lift off the lattice, on a bedrock piece or a piece already lifted;
  unlift of a piece not lifted"), budget ("no action left; only split and lift spend. `commit` never checks the
  budget"); `commit` spending nothing and ending the level won or failed; records with previous and next fingerprints;
  full undo and redo (from failed back to playing with the plan before the commit; won is final; undo or redo with
  nothing to undo or redo refused `.action`); replay ("a replayed chain must start at the initial fingerprint and link
  every next to the following previous")) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPlayTests.swift` (known plans win on the commit on
  500 seeded fixtures (SC-R02G2401-001); each failure named; the budget refusal on the exact action with the commit
  still allowed; 500 seeded traces replay; undo restores exact fingerprints; every refusal reason reachable); `--name
  host-3`

## Phase 5: Story 4 — contract and invariants (P2)

- [X] T-R02G2401-005 [P] [US4] Create `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryPuzzle.swift` (agent — Verified 2026-11-29: run-check R02-G24-01/host-4b exit=0 (23 Swift Testing tests in 2 suites; puzzle: rules id, goal, R15 order, refusals, determinism, agreement with the play on 200 walks); host-4 exit=1: the walk compared an accepted move naming a non-first cell with the legal list's piece names; the test now names the move's piece before comparing (the puzzle itself unchanged)
  C: `PuzzleRules`: State = position (plan, actions spent), Move = `CrystalQuarryMove` (`split(cell, plane)`,
  `lift(cell)`); legal moves "every legal split and lift while actions are left" in the order of the research (splits
  for each plane of the cleavage set in ascending order and each piece in ascending name, then lifts by piece name);
  goal "the predicted commit wins"; rulesID "r02-g24-crystal-quarry") with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPuzzleTests.swift` (agreement with the play on 200
  walks); `--name host-4`
- [X] T-R02G2401-006 [P] Create `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryInvariantTests.swift` — Verified 2026-11-29: run-check R02-G24-01/host-5 exit=0 (34 XCTest + 23 Swift Testing = 57 tests, about 6 s; the nine named invariants each with a seeded neighbouring-input check, seed 2_536)
  (agent D: `testCrystalQuarryTimeBoundary`, `…InputbudgetBoundary`, `…GoalBoundary`, `…RepeatabilityBoundary`,
  `…UndoBoundary`, `…FailurehonestyBoundary`, `…StabilityBoundary`, `…SaveBoundary`, `…RendererpurityBoundary`, each
  with a seeded neighbouring-input check, seed 2_536); `--name host-5`

## Phase 6: Regression, documentation and close

- [X] T-R02G2401-007 Docs: `docs/architecture/crystal-quarry.md` (new: rules), `Packages/ExperiencesRound02/README.md`, — Verified 2026-11-29: docs: docs/architecture/crystal-quarry.md (new: rules), package README, automatedtesting.md; run-checks round02-host-1 (chunk 1 with CrystalQuarry), -2, -3c, -3e, -3f exit=0
  `docs/automatedtesting.md` (CrystalQuarry in local chunk round02-host-1 and in CI half b); `--name round02-host-1`,
  `-2`, `-3c`, `-3e`, `-3f` (chunk 1 gains CrystalQuarry: `swift test --package-path Packages/ExperiencesRound02
  --filter 'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry'`; the other four filters unchanged)
- [X] T-R02G2401-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: run-checks R02-G24-01/rendering-27, rendering-26, experiences, host-full all exit=0
  host-full`
- [X] T-R02G2401-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G24-01/reference-1 exit=0
- [X] T-R02G2401-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G24-01/reference-2 exit=0 (4 of 4)
- [X] T-R02G2401-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: run-check R02-G24-01/script-tests exit=0 (853 tests, run alone)
- [X] T-R02G2401-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended; README row and gate list updated; seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B), 005 (agent C), 006 (agent D)} → 007 … 012. Agents C and D code
against the play contract in contracts/api.md; shared files (package, ci.yml, error, rock, level, fixtures, docs) stay
with the lead. Agents may draft in isolated copies before 001 (new files only). MVP: Story 1. Requirement coverage:
FR-001, 002, 009, 013 → 002; FR-003, 004, 005, 014 → 002, 003; FR-006 … 008, 011 → 004; FR-010 → 005; FR-012 → 006;
SC-001 … 005 → 002 … 006; SC-006 → 007 … 011.
