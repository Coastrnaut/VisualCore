# Tasks: R02-G24-05 — Crystal Quarry: progression and player teaching

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-05 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G24-05 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported; read `exit=` before ticking). Commit after every task with its check
record (no trailers). Seed 2_535; tests stay short (< 10 s each). No {owner} or {device} tasks (the spec names no
device-only item; the round's device campaign covers the game). Agents model their files on Erosion Painter's
(feature 525: `ErosionPainterHints.swift`, `ErosionPainterProgress.swift`) and draft in isolated copies. No GLSL
change: the texts are panel text; the CPU reference for hints and failures is the kernel itself.

## Phase 1: Setup

- [X] T-R02G2405-001 Baselines on the committed tree after R02-G24-04 is recorded: `--name baseline-host`, `--name — Verified 2026-11-29: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-05.baseline-*.json); rendering baseline is R02-G24-04's rendering runs (exit 0)
  baseline-timing`, `--name baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`),
  `-2`, `-3c`, `-3e`, `-3f`; the rendering baseline is R02-G24-04's rendering runs (exit 0)

## Phase 2: Stories 2 and 3 — hints and failure explanation (P1) 🎯

- [X] T-R02G2405-002 [P] [US2] [US3] Create `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryHints.swift` (the hint plan, kinds select, rotate, — Verified 2026-11-29: run-check R02-G24-05/host-2 exit=0 (hints: exact hints from the opening win all 100 certified levels within the certified count; 200 seeded reachable states accepted by the kernel; 500 seeded failures over all five causes; bounded search equals a reference and a brute force; work bound 2,000)
  split, lift, commit, stuck, retry, and `CrystalQuarryHint` with levels 1 … 3 and the texts of clarification Q1 —
  level 1 the kind of step, level 2 adding the direction and the quarter of the slab (a column with 2·column < W is
  left, a row with 2·row < H upper), level 3 the exact plane and piece in the level's words; already winning the commit
  text; stuck "No way to win was found in the actions left: undo the last action or retry the level."; failed play
  "Undo the last action or retry the level."; won, loading, tutorial or paused play nil — while the current plan equals
  the plan after a prefix of the certified witness's moves (splits in order, lifts as a set, the selected plane
  ignored) and the actions left cover the rest, the hint is the next witness move with a `plane.select` first when
  the split needs another plane; otherwise a breadth-first search "within min(actions left, 2) actions" over
  `CrystalQuarryPuzzle.moves(in:)` in its fixed order, each reached plan judged once by `CrystalQuarryRock.report`,
  "at most 2,000 plans judged", the first winning sequence found; `CrystalQuarryFailureExplanation`: the level's
  `failureDescription`, first letter capitalised, then ". Undo the last action or retry the level.") with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryHintsTests.swift` (following exact hints from the opening, then the commit, wins all
  100 certified levels within the certified count, in groups under 10 s each; 200 seeded reachable states (seed
  2_535): every exact hint is accepted by the kernel; 500 seeded failures covering all five causes (energy, cleaved,
  carried, collapse, buried) explained in the kernel's words; a hint never changes the play; the bounded search finds a
  winning plan off the witness prefix when one exists within two actions; the work bound refuses a search set below
  the space); agent B; `--name host-2 -- swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`

## Phase 3: Stories 1 and 4 — tutorial and progress (P1, P2)

- [X] T-R02G2405-003 [P] [US1] [US4] Create `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryProgress.swift` (`CrystalQuarryTutorialStep` — Verified 2026-11-29: run-check R02-G24-05/host-3 exit=0 (19 progress tests: tutorial walks on levels 1-3 by the witnesses, stars and frontier over 100 levels, every date 2026-2036 and 100-day coverage, Q4 known values, Codable round trips)
  cleave → lift → recover → done with the texts of clarification Q2, advanced by the first accepted split or lift
  (cleave → lift), a second accepted split or lift in this opening (lift → recover) or the level's end (→ done), never
  moved by select, rotate, unsplit, unlift, undo or redo; `CrystalQuarryProgress` "3 when at most the certified
  split-and-lift count, 2 when at most that + 2, else 1" by accepted split and lift records, undone ones included,
  frontier 1 … 100 with level 1 open, best count and stars per level, a better result replacing a worse one and never
  the reverse; `dailyLevel(year:month:day:)` "(days from 2026-01-01 × 3) mod 100 + 1, negative day counts wrapped
  into 0 … 99", proleptic Gregorian in integer arithmetic, nil for an impossible date; `CrystalQuarryMode` campaign,
  practice, daily(level)) with `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryProgressTests.swift` (tutorial steps on levels 1 … 3 by
  scripted plays following the witnesses; stars and frontier over a 100-level script; every date 2026-01-01 …
  2036-12-31 gives a level in 1 … 100, stable, and every 100 consecutive days visit each level once; the known values
  of clarification Q4; impossible dates nil; Codable round trips); agent C; `--name host-3 -- swift test
  --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`

## Phase 4: Adapter, scenarios, presenter

- [X] T-R02G2405-004 Edit `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryExperienceCore.swift` (controls `level.select — Verified 2026-11-29: run-check R02-G24-05/host-4 exit=0 (209 Swift Testing + 68 XCTest in the CrystalQuarry filter: 15 controls, schema 2 and migration from schema 1 for every level, digest v2, locked and date refusals, practice budget 24, daily plays while locked, level.next without wrap; manifest regenerated)
  [1 … 100]`, `mode.daily [year, month, day]`, `mode.practice`, `mode.campaign`, `tutorial.dismiss` (10 → 15);
  codes `r02-g24.locked`, `r02-g24.date`, non-whole values `r02-g24.not-whole`; practice budget 24 on a copy of the
  level, no stars, no unlocks; the daily level playable even while locked in the campaign, a daily win recording the
  level's best result and opening nothing; choosing a level or mode starts a fresh play (tutorial at its first step on
  levels 1 … 3, presentation state at its defaults); digest domain `"r02-g24.crystal-quarry.v2"` over level, play
  fingerprint, progress and mode, the tutorial step snapshotted but not digested, the lift fraction and presentation
  state unchanged; snapshot schema 2 `{level, mode, progress, records, tutorial}` (sorted keys) with the migration
  from 1 of clarification Q5; a damaged payload, a level or frontier outside 1 … 100, stars outside 1 … 3 or a trace
  the kernel refuses throws the restore refusal; `level.next` to the next open level in campaign mode, refused with
  `r02-g24.locked` when none (no wrap from 100 to 1); the certified plan of the prepared level exposed for hints and
  stars; no level gated by payment) with tests in `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryProgressionCoreTests.swift` (new
  controls, refusals, a locked daily level played without opening it, schema 2 round trip, migration from a schema-1
  payload of every level 1 … 100, damaged and newer payloads refused); update in place only the assertions the plan
  names in `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryExperienceCoreTests.swift`, `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryExperienceIdentityTests.swift`
  and any R02-G24-04 test pinning the control list, schema or wrap; update `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryScenarios.swift`
  (`nextLevel(after:)` without wrap; full-playthrough's wins open each next level before `level.next`, rows that
  move past a level first win its certified plan, a row on level 100 uses `level.select [1]`) and regenerate
  `Packages/ExperiencesRound02/CrystalQuarry/scenario-manifest.json` (`UPDATE_SCENARIO_MANIFEST=1`); lead; `--name host-4 -- swift test --package-path
  Packages/ExperiencesRound02 --filter CrystalQuarry`
- [X] T-R02G2405-005 Edit `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryPresenter.swift` (the tutorial step text replacing the single — Verified 2026-11-29: run-check R02-G24-05/sim-27 exit=0 (53 CrystalQuarryExperienceTests on iOS 27.2 incl. 11 teaching tests: tutorial steps, three hint levels equal the engine, stale search never owns the hint, hints followed to a 3-star win, failure explanation, band/goal/stars, practice/daily/campaign, locked and impossible-date refusals in words)
  tutorial sentence, the hint at its current level — "Hint" raises the level 1 → 2 → 3, any play change resets it, the
  search off the main actor with a generation counter — and the failure explanation as panel text, with "Band b of 5",
  the goal "Win in at most k actions for 3 stars" and "Best: s of 3 stars" or "Best: not won yet"; wrapping panel
  text, never over the scene) and `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryControls.swift` (Hint, Dismiss tutorial, level picker
  for open levels, Practice, Daily, Campaign — Buttons, never a segmented picker); agent D writes
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryTeachingTests.swift` (the panel shows the tutorial, the three hint levels, the
  failure text, the band, goal and stars; mode and level controls reach the adapter; a refusal reads in words), given
  the presenter's exact texts; `--name sim-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing
  CrystalQuarryExperienceTests`

## Phase 5: Regression, documentation and close

- [X] T-R02G2405-006 Docs: `docs/architecture/crystal-quarry.md` (teaching and progression), — Verified 2026-11-29: run-checks R02-G24-05/round02-host-1, -2, -3c, -3e, -3f exit=0 (2026-11-29); docs: architecture teaching and progression, package README, automatedtesting.md
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2405-007 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: rendering-27, rendering-26, experiences, host-full, app-unit exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-05.{rendering-27,rendering-26,experiences,host-full,app-unit}.json)
  `--name host-full`, `--name app-unit`
- [X] T-R02G2405-008 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: reference-1 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-05.reference-1.json)
- [X] T-R02G2405-009 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: reference-2 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-05.reference-2.json)
- [X] T-R02G2405-010 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: script-tests exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-05.script-tests.json)
- [X] T-R02G2405-011 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended; README row and gate list updated (235 features); seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → {002 (agent B), 003 (agent C)} → 004 (lead) → 005 (lead; agent D writes the teaching tests) → 006 … 010, 011.
Agents may draft in isolated copies before 001 (new files only). MVP: Stories 2 and 3. Requirement coverage: FR-001 →
003, 005; FR-002 → 002, 005; FR-003 → 002, 005; FR-004 → 003, 004, 005; FR-005 → 003, 004; FR-006 → 004; FR-007 →
004, 006 … 010; FR-008 → 005; FR-009 → 002, 003, 004; FR-010 → 004, 005. Success criteria: SC-001 → 003; SC-002,
003 → 002; SC-004 → 003, 004; SC-005 → 004; SC-006 → 006 … 010.
