# Tasks: R02-G24-04 — Crystal Quarry: gameplay spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-04. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G24-04 --name <check> -- <command>` (never a scratchpad path; read
`exit=` before ticking). Commit after every task (no trailers). Tests short (< 10 s each), seed 2_524. New sources in
`Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/`. Every `host` check runs `swift test --package-path
Packages/ExperiencesRound02 --filter CrystalQuarry`. No GLSL change: ghosts and the ring are geometry for feature 533's
programs; the CPU reference is the kernel's `apply` on a copy of the play.

## Phase 1: Setup

- [X] T-R02G2404-001 Baselines after R02-G24-03 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-29: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-04.baseline-*.json)
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`), `-2`, `-3c`, `-3e`, `-3f`

## Phase 2: Foundational

- [X] T-R02G2404-002 Create `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryViewOrbit.swift` — Verified 2026-11-29: run-check R02-G24-04/host exit=0 (12 orbit tests: 203 orbit x aspect cameras within 5 %, 200 previews equal the kernel's copy-apply on seed 2_524, digest and payload unchanged by preview, inspection and orbit, ghosts and ring within budgets); existing geometry, adapter and shader tests unchanged
  (yaw ±60°, pitch −20° … +35°, around the authored target (0, 0, 0.75), camera re-fitted keeping feature 533's box —
  the slab, lifted pieces at their highest, the gauges — with ≥ 5 % margin at aspects 0.4 … 2.5); edit
  `CrystalQuarrySceneSnapshot.swift` (preview, inspected cell, orbit as presentation state, never in the digest),
  `CrystalQuarrySceneGeometry.swift` (ghost fractures as dashed zigzags of the previewed split, ghost lifts as dashed
  outlines of the previewed lift or unlift, inspection ring, orbit camera) and `CrystalQuarryExperienceCore.swift`
  (`preview(_:)` applying the actions to a copy of the play with `CrystalQuarryPlay.apply`, giving the split's step,
  the report and verdict or the first refusal; presentation state reset at opening, next level, reset and restore);
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryViewOrbitTests.swift` for these (orbit margin at
  every orbit grid point × aspect; 200 previews equal the kernel's; ghosts within mesh budgets); `--name host`

## Phase 3: Stories 1–4 — gestures (P1) 🎯

- [X] T-R02G2404-003 [P] [US1] [US2] [US3] [US4] Create — Verified 2026-11-29: run-check R02-G24-04/host-2 exit=0 (picker and stroke: 500 seeded picks and 500 seeded strokes equal an independent computation at several sizes, orbits and aspects; ambiguous bands, missing directions, off-slab segments, unusable input; a lifted piece's own gems are picked before its cells)
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryPicker.swift` and `CrystalQuarryStroke.swift`
  (agent A: clarification Q1 priority and hit rules — lifted pieces by their projected front faces at their drawn
  height, gems by projected radius plus 12 points, cells by projected front-face squares, the gauges empty space —
  and the lattice conversion c = x / s + W/2 − 0.5, r = H − 0.5 − (z − 0.1) / s on y = −0.2; clarification Q2's
  classifier: θ = atan2(−Δr, Δc) folded to [0°, 180°), four 45° sectors, 5° ambiguity band, segment clipped to
  −0.5 ≤ c ≤ W − 0.5 and −0.5 ≤ r ≤ H − 0.5, nearest level plane by k − 0.5 at the midpoint, ties to the lower k) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPickerTests.swift` (500 cases from seed 2_524
  against an independent computation at several sizes, orbits and aspects; ambiguous bands; missing directions;
  unusable input); `--name host-2`
- [X] T-R02G2404-004 [P] [US1] [US2] [US3] [US4] Create — Verified 2026-11-29: run-check R02-G24-04/host-3 exit=0 (15 controller tests: strokes in every direction sending what the kernel accepts, refused strokes, taps, presses, second fingers, cancels, outside playing, double-tap reset, undo of a stroke one record at a time); test compares the kernel code inside the adapter's action.rule. prefix
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryGestureController.swift` (agent B:
  clarification Q2–Q4 state machine, feature 524's constants, reasons in words; a stroke sends `plane.select` (only
  when another plane is selected) then `cell.split` only when the preview was accepted; a press sends its lift or
  unlift only when the release point picks the same piece; second fingers orbit) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryGestureControllerTests.swift` (strokes in every
  direction, refused strokes, taps on plain cells, lifted pieces, gems and bedrock, presses, second fingers, cancels,
  outside playing, double-tap reset; undo of a stroke one record at a time); `--name host-3`

## Phase 4: Story 5 — every move without gestures (P1)

- [X] T-R02G2404-005 [US5] Create `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPanelWinTests.swift` — Verified 2026-11-29: run-check R02-G24-04/host-4 exit=0 (all 100 certified witnesses won through panel actions within budget in 10 groups, plane chosen by Plane -/+ on odd levels and Rotate then Plane on even levels; undo/redo digests on levels 1, 50, 100)
  (all 100 certified witnesses won through panel actions within their budgets, 10 tests of 10 levels); `--name host-4`
- [X] T-R02G2404-006 [US1] [US5] Edit `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryPresenter.swift`, — Verified 2026-11-29: run-check R02-G24-04/sim-27 exit=0 (41 CrystalQuarryExperienceTests on iOS 27.2 incl. 12 gesture wiring cases: stroke split, refused stroke explained and logged, tap lift and unlift, gem inspect, press preview and release, orbit and double-tap reset, finished play, Inspect at cursor, Inspect: none, Reset view, refused budget tap logged with code and level)
  `CrystalQuarryBoardScene.swift`, `CrystalQuarryControls.swift` (pointer routing through the controller, buttons
  Inspect at cursor, Inspect: none and Reset view, ghosts and inspection drawn, refusals logged with reason code and
  level id) and create `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryGestureWiringTests.swift`
  (agent C: 12 scripted cases through the pointer entry); `--name sim-27`

## Phase 5: Regression, documentation and close

- [X] T-R02G2404-007 Docs: `docs/architecture/crystal-quarry.md` (gestures), `Packages/ExperiencesRound02/README.md`, — Verified 2026-11-29: run-checks R02-G24-04/round02-host-1, -2, -3c, -3e, -3f exit=0 (2026-11-29); docs: architecture gestures section, package README, automatedtesting.md
  `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`
- [X] T-R02G2404-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: rendering-27, rendering-26, experiences, host-full exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-04.{rendering-27,rendering-26,experiences,host-full}.json)
  `--name host-full`
- [X] T-R02G2404-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: reference-1 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-04.reference-1.json)
- [X] T-R02G2404-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: reference-2 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-04.reference-2.json)
- [X] T-R02G2404-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: script-tests exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-04.script-tests.json)
- [ ] T-R02G2404-012 {device} After ImplementationLock-100: touch feel and latency on D1/D2/D3 (SC-R02G2404-008)
- [X] T-R02G2404-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-012 device task open); README row and gate list updated (234 features); seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 (lead) → 006 (agent C) → 007 … 011, 013; 012 stays open. Shared
files (snapshot, geometry, adapter, orbit, docs) stay with the lead. No `{owner}` task. MVP: Stories 1–3. Coverage:
FR-001, 002 → 003, 004; FR-003, 004, 005 → 003, 004; FR-006 → 002, 004; FR-007 → 003; FR-008 → 002, 004; FR-009, 010 →
004; FR-011 → 005, 006; FR-012 → 003 … 006; FR-013 → 002, 006; FR-014 → 002; SC-001 … 004, 006 → 002 … 004, 006;
SC-005 → 005; SC-007 → 007 … 011; SC-008 → 012.
