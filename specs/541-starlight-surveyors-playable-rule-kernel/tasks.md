# Tasks: R02-G25-01 — Starlight Surveyors: playable rule kernel

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-01 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G25-01 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported; read `exit=` before ticking). Commit after every task with its check
record (no trailers). Fixture seed 2_541, neighbouring checks seed 2_546; tests stay short (< 10 s each). No {owner} or
{device} tasks (pure logic; the spec names no device-only item); no GLSL in this feature (the camera coordinates,
projections, residuals, errors, glare and outcome of the alignment report are the CPU reference the renderer of
R02-G25-03 will consume). Agents compile but run no tests while the lead's baselines or chain run. Every `host` …
`host-5` check runs `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`. Public names
beyond the contract (memberwise initializers, word helpers, range constants) are listed in contracts/api.md with their
reasons as they are added (feature 501's convergence lesson).

## Phase 1: Setup

- [X] T-R02G2501-001 Baselines after X-R02-G24 is recorded and its follow-through committed: `--name baseline-host` — Verified 2026-11-29: run-checks R02-G25-01/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 after X-R02-G24's record and follow-through
  (`swift test --package-path Packages/VisualCore`), `--name baseline-timing` (`env VC_TIMING_ASSERTS=1 swift test
  --package-path Packages/VisualCore --filter` with the five timing tests of quickstart.md), `--name
  baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters as at R02-G24-10, chunk 1
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry` without `StarlightSurveyors`, on the committed tree
  before the targets exist); the rendering baseline is X-R02-G24's visualcore-rendering run

## Phase 2: Foundational

- [X] T-R02G2501-002 Edit `Packages/ExperiencesRound02/Package.swift` (product `StarlightSurveyorsCore` after the — Verified 2026-11-29: run-check R02-G25-01/host exit=0: StarlightSurveyorsLevelTests 8 (ranges and table, turns and wrapping, fractions, hand cases, every refusal, stored form, 500 fixtures, words); Package.swift targets and CI half b filter added
  `CrystalQuarryExperience` product; target `StarlightSurveyorsCore` depending on VisualCoreSimulation and
  VisualCoreMath, path `StarlightSurveyors/Core`; `StarlightSurveyorsCoreTests`, path `StarlightSurveyors/CoreTests`,
  depending on StarlightSurveyorsCore, VisualCoreSimulation and VisualCoreMath; both appended after
  `CrystalQuarryExperienceTests`) and `.github/workflows/ci.yml` (job `round02-host-tests`, matrix `group: b`:
  `|StarlightSurveyors` appended after `CrystalQuarry` in its `--filter`; half a unchanged); create
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsError.swift` (codes "r02-g25.level, .action,
  .budget, .stage, .stale, .newer-schema, .malformed"),
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsSky.swift` (axes "0 x (inner), 1 y (middle),
  2 z (outer)"; pose "x 0 … 71, y −17 … 17, z 0 … 71, zoom q ∈ {4, 5, 6, 8, 10, 12, 16}; turning x or z wraps modulo
  72; y never wraps"; the 19 literals of research R3 with "sin a = t[a] (a ≤ 18), t[36 − a] (≤ 36), −t[a − 36]
  (≤ 54), −t[72 − a] (else), for a mod 72; cos a = sin(a + 18)"; "P = Rz·Ry·Rx exactly at scale S³; R = round(P,
  S²)"; "c_j = round(Σᵢ Rᵢⱼ·wᵢ, S); d = c_z. round(n, D) = sign(n)·⌊(|n| + D/2)/D⌋"; "Projected ⟺ d > near";
  "inside the viewport ⟺ q·|c_x| ≤ 4d ∧ q·|c_y| ≤ 4d"; "N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)²; inside ⟺
  N ≤ (d·r)²; residual N/(256·d)²; error max(0, N − (d·r)²)/(256·d)²"; reduced fractions "ordered by cross
  multiplication"; the commit of data-model.md: locked checkpoints in lock order, pairs in level order (`depth`, then
  the x edge before the y edge with overshoot "(q·|c_x| − 4d)/(4d)", then `aperture` against r²/256²), then glare
  ("for each bright star b ascending, for each pair (s, l) of checkpoint k in order"), then `unfinished(locks.count,
  locks.count, checkpoints.count)`, otherwise won; plain stars never judged; the report "exact; computed after every
  action; the preview never decides the failure or the outcome"),
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsLevel.swift` ("difficulty 1 … 5, stars
  (2 … 24; 1 … 8 designated, 0 … 4 bright; level order), lenses (1 … 8, level order), near 1 … 256, zooms (1 … 7,
  ascending, distinct, from the seven quarters), zoom (starting, listed), start (x, y, z in range), turnable (1 … 3
  distinct axes, ascending), checkpoints (1 … 6, each 1 … 4 pairs), budget 1 … 24", stars "x, y, z (−1024 … 1024
  each, not all zero)", lenses "|Lx| + r ≤ 256 and |Ly| + r ≤ 256 (wholly inside the viewport); lenses distinct",
  tutorial, seed, id; refused `r02-g25.level` on every rule of research R12 (zero vector, two stars on one ray, equal
  lenses, a lens leaving the viewport, a pair naming a missing or non-designated star or a missing lens, a lens with
  two pairs on one checkpoint, an unrequired designated star, bad zoom list or starting zoom, repeated axes, a start
  pose that wins with every checkpoint locked there); stars, lenses, gimbals, checkpoints, angles, zoom, positions,
  depths, residuals, failures and progress named in words (FR-R02G2501-013); JSON schema 1 with sorted keys and
  fingerprint; decode order "broken JSON → `malformed`; schema > 1 → `newer-schema`; schema below 1, a missing field
  or a tuple of the wrong length → `malformed`; a value the initializer refuses → `level`; a fingerprint mismatch →
  `malformed`") and `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsFixtures.swift`
  (seeded constructed levels with known pose sequences, `SeededRandom(seed: 2_541)`: for each checkpoint a pose within
  the budget's reach of the start, star directions w = round(R·c*, S) for chosen camera points c* well beyond near, c
  recomputed, a lens placed around the projection inside the viewport, bright stars kept only where they glare through
  no lens in use, a candidate whose start pose already wins skipped with bounded retries and the seed named) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsLevelTests.swift` (ranges, every
  refusal, stored form round trips, damaged, edited and newer forms, wrong tuple lengths, hand cases, 500 fixtures,
  words); `--name host`

## Phase 3: Story 1 — turn the observatory until the starlight threads the lenses (P1) 🎯

- [X] T-R02G2501-003 [P] [US1] Create — Verified 2026-11-29: run-check R02-G25-01/host-2 exit=0: StarlightSurveyorsSky suite (table within 0.5 and the 23,171 bound, identity pose, closed-form basis, rounding, 500 seeded runs equal to an independent reference, one-unit boundary hand cases)
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsSkyTests.swift` (agent A: the 19 table
  entries within 0.5 of 16384·sin, the only use of platform trigonometry, and |sin² + cos² − 16384²| ≤ 23,171 for all
  72 angles; pose (0, 0, 0) gives exactly 16384·I and c = w; rounding half away from zero on both signs; an independent
  reimplementation written from the spec's clarifications and data-model.md only (its own copy of the 19 literals, the
  nine closed-form entries of Rz·Ry·Rx at scale S³, its own rounding helper, cross-multiplied rational comparisons)
  compared with the kernel on 500 seeded runs: every basis entry, camera coordinate, projected flag, position, N,
  residual, error, verdict and outcome equal; hand cases one unit of the compared integer either side of the near
  depth (d = near vs near + 1), the viewport edge (q·|c| = 4d vs 4d + 1) and a lens rim (N = (d·r)² vs (d·r)² + 1), a
  bright star either side of a lens in use, a bright star inside a lens the checkpoint does not use, a star behind the
  observatory, the x edge before the y edge, x and z wrapping at 71 → 0 and 0 → 71); `--name host-2`

## Phase 4: Stories 2 and 3 — failures, undo, redo, replay (P1)

- [X] T-R02G2501-004 [P] [US1] [US2] [US3] Create — Verified 2026-11-29: run-check R02-G25-01/host-3 exit=0: StarlightSurveyorsPlayTests 21 (stages, validation order, spending, records and fingerprints, undo and redo, replay, failures named, 500 fixtures win on the commit)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsPlay.swift` (agent B: stages "loading,
  tutorial, playing, paused, won, failed, result"; `turn(axis, step)`, `zoom(step)`, `lock`, `unlock` validated in the
  order stage, previous fingerprint, action ("turn of an axis not turnable ("axis") or of y beyond ±17 ("range"); zoom
  past either end of the list ("zoom"); lock with every checkpoint locked ("lock"); unlock with none locked
  ("unlock")"), budget ("turn or zoom with no action left. `lock`, `unlock` and `commit` never check the budget;
  `commit` is checked by stage and fingerprint only"); `commit` spending nothing and ending the level won or failed;
  records with previous and next fingerprints and the play fingerprint of research R11; full undo and redo (from failed
  back to playing with the pose and locks before the commit; a won level is final; undo or redo with nothing to undo
  or redo refused `.action`; a new action clears redo); replay ("a replayed chain must start at the initial
  fingerprint and link every next to the following previous")) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsPlayTests.swift` (known pose sequences
  win on the commit on 500 seeded fixtures (SC-R02G2501-001); `viewport` (depth and edge), `aperture`, `glare` and
  `unfinished` each named with checkpoint, star, lens and value; one unit beyond the right edge fails with overshoot
  1/(4d); a star on the near plane fails `viewport`; the budget refusal on the exact turn or zoom with lock, unlock and
  commit still allowed; 500 seeded traces replay; undo restores exact fingerprints; every refusal reason reachable;
  tampered traces refused); `--name host-3`

## Phase 5: Story 4 — contract and invariants (P2)

- [X] T-R02G2501-005 [P] [US4] Create — Verified 2026-11-29: run-check R02-G25-01/host-4 exit=0: StarlightSurveyorsPuzzleTests (rulesID, nine moves in order, refusals and spent budget, 200 walks agreeing with the play)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsPuzzle.swift` (agent C: `PuzzleRules`: State
  = `Position` (pose, locks, actions spent), Move = `StarlightSurveyorsMove` (`turn(axis, step)`, `zoom(step)`,
  `lock`); legal moves in the order of research R15 (turn x −1, x +1, y −1, y +1, z −1, z +1 for turnable axes, y
  inside ±17 and actions left; zoom −1, zoom +1 to a listed neighbour with actions left; then lock with a checkpoint
  left), at most 9; unlock and commit not moves; goal "every checkpoint locked and the judge wins"; rulesID
  "r02-g25-starlight-surveyors") with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsPuzzleTests.swift` (rules id, move
  order, refusals, determinism, agreement with the play on 200 walks); `--name host-4`
- [X] T-R02G2501-006 [P] Create — Verified 2026-11-29: run-check R02-G25-01/host-5 exit=0: Starlight Surveyors invariants suite (nine invariants, seed 2_546)
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsInvariantTests.swift` (agent D:
  `testStarlightSurveyorsTimeBoundary`, `…InputbudgetBoundary`, `…GoalBoundary`, `…RepeatabilityBoundary`,
  `…UndoBoundary`, `…FailurehonestyBoundary`, `…StabilityBoundary`, `…SaveBoundary`, `…RendererpurityBoundary`, each
  with a seeded neighbouring-input check, seed 2_546); `--name host-5`

## Phase 6: Regression, documentation and close

- [X] T-R02G2501-007 Docs: `docs/architecture/starlight-surveyors.md` (new: rules), — Verified 2026-11-29: docs added and updated (architecture starlight-surveyors.md, package README, automatedtesting.md); run-checks round02-host-1 (chunk 1 with StarlightSurveyors), -2, -3c, -3e, -3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md` (StarlightSurveyors in local chunk
  round02-host-1 and in CI half b); `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f` (chunk 1 gains
  StarlightSurveyors: `swift test --package-path Packages/ExperiencesRound02 --filter
  'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'`; the other four filters unchanged)
- [X] T-R02G2501-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: run-checks R02-G25-01/rendering-27, rendering-26, experiences, host-full all exit=0
  host-full`
- [X] T-R02G2501-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G25-01/reference-1 exit=0
- [X] T-R02G2501-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G25-01/reference-2 exit=0
- [X] T-R02G2501-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: run-check R02-G25-01/script-tests exit=0 (868 tests, run alone)
- [X] T-R02G2501-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: round 1 appended T-013 (contract list), implemented; round 2 converged, nothing appended; README row and gate list updated; seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B), 005 (agent C), 006 (agent D)} → 007 … 012. Agents C and D code
against the play contract in contracts/api.md; shared files (package, ci.yml, error, sky, level, fixtures, docs) stay
with the lead. Agents may draft in isolated copies before 001 (new files only). MVP: Story 1. Requirement coverage:
FR-001, 009, 013 → 002; FR-002, 003, 004, 005, 014 → 002, 003; FR-006, 007, 008 → 004; FR-011 → 002, 004; FR-010 →
005; FR-012 → 006; SC-001 → 002, 004; SC-002 → 004; SC-003 → 003; SC-004 → 003, 004; SC-005 → 002; SC-006 → 007 … 011.

## Phase 7: Convergence

- [X] T-R02G2501-013 List in `specs/541-starlight-surveyors-playable-rule-kernel/contracts/api.md`, each with its — Verified 2026-11-29: contracts/api.md lists every public name beyond the contract with its reason (a scripted comparison of the public declarations of Core/*.swift against the contract text found no other); validate_docs PASS
  reason, the public names the implementation added beyond the contract (the `StarlightSurveyorsLevel` range
  constants, `StarlightSurveyorsPose.stepsPerTurn`, `angles` and `tilts`, the memberwise initializers of
  `StarlightSurveyorsCamera`, `PairReport`, `Glare`, `CheckpointReport` and `Report`, `StarlightSurveyorsFraction`'s
  reducing Codable conformance and `StarlightSurveyorsRecord.init(schema:levelSeed:index:kind:action:previous:next:)`)
  per plan: contract rule (partial)
