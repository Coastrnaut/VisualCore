# Tasks: R02-G23-01 — Erosion Painter: playable rule kernel

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G23-01 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G23-01 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Fixture seed
2_521, neighbouring checks seed 2_526; tests stay short (< 10 s each). No {owner} or {device} tasks (pure logic); no
GLSL in this feature (the heights, drains, flow, erosion, deposition and ledger of every epoch are the CPU reference the
renderer of R02-G23-03 will consume). Agents compile but run no tests while the lead's baselines or chain run. Every
`host` … `host-5` check runs `swift test --package-path Packages/ExperiencesRound02 --filter ErosionPainter`. Public
names beyond the contract (memberwise initializers, word helpers, range constants) are listed in contracts/api.md with
their reasons as they are added (feature 501's convergence lesson).

## Phase 1: Setup

- [X] T-R02G2301-001 Baselines after X-R02-G22's follow-through is committed: `--name baseline-host`, `--name — Verified 2026-11-28: 2026-11-28: baseline-round02-1/2/3c/3e/3f exit=0; baseline-host and baseline-timing exit=1 on the first attempt (wall-clock asserts under the load of five drafting agents: manifest load median, analysis timing), rerun alone as baseline-host-2 and baseline-timing-2 exit=0
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters as at R02-G22-10,
  without `ErosionPainter`, on the committed tree before the targets exist); the rendering baseline is X-R02-G22's
  visualcore-rendering run

## Phase 2: Foundational

- [X] T-R02G2301-002 Edit `Packages/ExperiencesRound02/Package.swift` (+ `ErosionPainterCore` depending on — Verified 2026-11-28: 2026-11-28: package targets, CI half b filter, error, erosion, level, fixtures and level tests installed (core agent draft; flood judged after routing with nothing applied, by the lead); host exit=0 (17 tests)
  VisualCoreSimulation and VisualCoreMath, path `ErosionPainter/Core`; `ErosionPainterCoreTests`, path
  `ErosionPainter/CoreTests`, depending on ErosionPainterCore, VisualCoreSimulation and VisualCoreMath; product) and
  `.github/workflows/ci.yml` (job `round02-host-tests`, matrix `group: b`: `|ErosionPainter` appended after
  `MyceliumArchitect` in its `--filter`; half a unchanged; research R12); create
  `Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterError.swift` (codes "r02-g23.level, .action, .budget,
  .stage, .stale, .newer-schema, .malformed"), `Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterErosion.swift`
  (cells "(column, row) from (0, 0)", "ordered by (row, column)"; directions "0 … 3 (N, E, S, W)" with offsets
  "(0,−1), (1,0), (0,1), (−1,0)"; drains "an outlet cell drains `outlet`; a non-outlet cell with no strictly lower
  neighbour is a `pit`; otherwise toward the greatest drop, ties to the lower direction"; order "descending height,
  ties ascending (row, column)"; the law of one epoch of data-model.md: rain a per fixed or placed cloud, flow F = rain
  + Σ donor flow, Q = q · F, u = drop to the receiver (h − floor at an outlet, 0 at a pit), "If L > Q: d = L − Q, e = 0;
  else d = 0, e = min(k · F(c), Q − L, u)", a pit deposits all, outlets export, changes applied together at the epoch's
  end; the ledger "total = ground + reserve + exported"; the judge: after routing `flood` (a basin pit with F > 0,
  first in (row, column)), after the epoch `ridge` (first ridge below its guard), after the last epoch `drainage` (more
  than t_d canyon cells whose drain on the final heights is not toward the target; the first mismatching cell) then
  `depth` (the first canyon cell with |h − target| > t_h), otherwise won; the report "exact; computed after every
  action; never decides by itself"), `Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterLevel.swift`
  ("difficulty 1 … 5, width W 4 … 16, height H 4 … 16, heights [H][W] in floor … ceiling, floor 0 … 59, ceiling
  floor + 1 … 60, outlets (1 … 3, on the edge), ridges (cell, guard floor … ceiling), basin, canyon (cell, target drain
  direction, target height floor … ceiling; 1 … 32 cells), drainageTolerance 0 … 2, depthTolerance 0 … 4, editable,
  reserve 0 … 64, maxClouds 0 … 6, fixedRain (0 … 8), rainAmount 1 … 8, erosionRate k 1 … 4, capacity q k … 8, epochs E
  1 … 32, budget 1 … 24", tutorial, seed, id; refused `r02-g23.level` on every rule of data-model.md (out of range, off
  the board or listed twice, outlet not on the edge, overlaps, a target drain off the board, nothing editable or
  rainable, no rain possible, a starting arrangement that wins); the arrangement "edits (sorted by cell, one per cell),
  clouds (placed, sorted)" with "reserve left = level reserve − Σ delta ≥ 0"; cells, drains, ridges, canyon cells, the
  ledger, failures and progress named in words (FR-R02G2301-014); JSON schema 1 with sorted keys and fingerprint; decode
  order "broken JSON → `malformed`; schema > 1 → `newer-schema`; schema below 1 or a missing field → `malformed`; a value
  the initializer refuses → `level`; a fingerprint mismatch → `malformed`") and
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterFixtures.swift` (seeded levels with known winning
  arrangements, `SeededRandom(seed: 2_521)`: a sloping table-land with an edge outlet, a winning arrangement of edits and
  clouds run through the kernel, the canyon taken from cells of the resulting drainage paths with their final drains and
  heights as targets, ridges and basin chosen among cells that stay above guard and dry, then a starting arrangement that
  does not win) with `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterLevelTests.swift` (ranges, every
  refusal, stored form, drains and order, hand cases of ties, pits, outlets, capacity, deposition, the cut limit and the
  floor, the ledger, fixtures, words); `--name host`

## Phase 3: Story 1 — shape the land so the rain carves the target canyon (P1) 🎯

- [X] T-R02G2301-003 [P] [US1] Create `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterErosionTests.swift` — Verified 2026-11-28: 2026-11-28: ErosionPainterErosionTests (agent A: independent reference from the spec, 500 seeded runs equal to the kernel, ledger exact, 10 hand cases; the over-capacity deposit is unreachable outside pits and is asserted never to fire) installed; host-2 exit=0 (28 tests)
  (agent A: an independent reimplementation of the drains, order, flow, loads, erosion, deposition, export, the epoch
  update, the ledger and the judge, written from the spec's clarifications and data-model.md only, compared with the
  kernel on 500 seeded runs: every epoch's heights, drains, flow, eroded, deposited and exported values, the final
  heights and drains, the ledger and the outcome equal, the ledger total unchanged after every edit and epoch; hand
  cases: a ridge one unit either side of its guard, a canyon depth one unit either side of its tolerance, a drainage
  mismatch count one either side of its tolerance, a basin cell one unit either side of becoming a pit, equal drops
  broken by direction, flat ground a pit, an outlet exporting, a load over capacity deposited, the cut limit stopping at
  the receiver's height, the floor clamp); `--name host-2`

## Phase 4: Stories 2 and 3 — failures, undo, redo, replay (P1)

- [X] T-R02G2301-004 [P] [US1] [US2] [US3] Create `Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterPlay.swift` — Verified 2026-11-28: 2026-11-28: ErosionPainterPlay and its tests (agent B; 15 Swift Testing tests) and the fixtures' action list installed; host-3 exit=0 (28 XCTest + 15 Swift Testing)
  (agent B: stages "loading, tutorial, playing, paused, won, failed, result"; `raise(cell)`, `lower(cell)`,
  `spillway(cell)`, `rain(cell)` and `clearRain(cell)` validated in the order stage, previous fingerprint, action ("raise,
  lower or spillway on a cell off the board or not editable; a raise above the ceiling or without reserve; a lower below
  the floor; a spillway below the floor (h − 2 < floor); rain off the board, on an outlet, on a cell with a fixed or
  placed cloud, or with the cloud count at its limit; clearRain on a cell without a placed cloud"), budget ("no action
  left. `run` never checks the budget"), spending 1 action and recomputing the report; `run` spending nothing and ending
  the level won or failed; records with previous and next fingerprints; full undo and redo (from failed back to playing
  with the arrangement before the run; won is final; undo or redo with nothing to undo or redo refused `.action`);
  replay ("a replayed chain must start at the initial fingerprint and link every next to the following previous")) with
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterPlayTests.swift` (known arrangements win on the
  run on 500 seeded fixtures (SC-R02G2301-001); each failure named; the budget refusal on the exact action with the run
  still allowed; 500 seeded traces replay; undo restores exact fingerprints; every refusal reason reachable); `--name
  host-3`

## Phase 5: Story 4 — contract and invariants (P2)

- [X] T-R02G2301-005 [P] [US4] Create `Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterPuzzle.swift` — Verified 2026-11-28: 2026-11-28: ErosionPainterPuzzle (agent C; applies ErosionPainterPlay.changed so puzzle and play cannot drift) and its tests installed; host-4 exit=0 (28 XCTest + 19 Swift Testing)
  (agent C: `PuzzleRules`: State = position (arrangement, actions spent), Move = an arrangement action; legal moves
  "every legal arrangement action while actions are left" in the order of research R14 (raises on editable cells in
  ascending (row, column), lowers likewise, spillways likewise, rains ascending, then clearRains); goal "the predicted run
  wins"; rulesID "r02-g23-erosion-painter") with
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterPuzzleTests.swift` (agreement with the play on 200
  walks); `--name host-4`
- [X] T-R02G2301-006 [P] Create `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterInvariantTests.swift` — Verified 2026-11-28: 2026-11-28: ErosionPainterInvariantTests (agent D: nine named invariants, seed 2_526) installed; host-5 exit=0 (37 XCTest + 19 Swift Testing)
  (agent D: `testErosionPainterTimeBoundary`, `…InputbudgetBoundary`, `…GoalBoundary`, `…RepeatabilityBoundary`,
  `…UndoBoundary`, `…FailurehonestyBoundary`, `…StabilityBoundary`, `…SaveBoundary`, `…RendererpurityBoundary`, each with
  a seeded neighbouring-input check, seed 2_526); `--name host-5`

## Phase 6: Regression, documentation and close

- [X] T-R02G2301-007 Docs: `docs/architecture/erosion-painter.md` (new: rules), `Packages/ExperiencesRound02/README.md`, — Verified 2026-11-28: 2026-11-28: docs (architecture erosion-painter.md new, package README, automatedtesting; contracts/api.md public names beyond the contract); validate_docs PASS; round02-host-1 (VoxelOrigami|MyceliumArchitect|ErosionPainter)/2/3c/3e/3f exit=0
  `docs/automatedtesting.md` (ErosionPainter in local chunk round02-host-1 and in CI half b); `--name round02-host-1`,
  `-2`, `-3c`, `-3e`, `-3f` (chunk 1 gains ErosionPainter: `swift test --package-path Packages/ExperiencesRound02 --filter
  'VoxelOrigami|MyceliumArchitect|ErosionPainter'`; the other four filters unchanged)
- [X] T-R02G2301-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-28: 2026-11-28: rendering-27, rendering-26, experiences, host-full exit=0
  host-full`
- [X] T-R02G2301-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: 2026-11-28: reference-1 exit=0
- [X] T-R02G2301-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: 2026-11-28: reference-2 exit=0
- [X] T-R02G2301-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-28: 2026-11-28: script-tests exit=0, run alone
- [X] T-R02G2301-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: 2026-11-28: converge round 1 converged (nothing appended); README row, feature count and gate list updated
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B), 005 (agent C), 006 (agent D)} → 007 … 012. Agents C and D code
against the play contract in contracts/api.md; shared files (package, ci.yml, error, erosion, level, fixtures, docs)
stay with the lead. Agents may draft in isolated copies before 001 (new files only). MVP: Story 1. Requirement
coverage: FR-001, 002, 010, 014 → 002; FR-003, 004, 005, 006, 015 → 002, 003; FR-007 … 009, 012 → 004; FR-011 → 005;
FR-013 → 006; SC-001 … 005 → 002 … 006; SC-006 → 007 … 011.
