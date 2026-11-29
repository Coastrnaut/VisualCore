# Tasks: R02-G23-04 — Erosion Painter: gameplay spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G23-04. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G23-04 --name <check> -- <command>` (never a scratchpad path; read
`exit=` before ticking). Commit after every task (no trailers). Tests short (< 10 s each), seed 2_524. New sources in
`Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/`. Every `host` check runs `swift test --package-path Packages/ExperiencesRound02 --filter
ErosionPainter`.

## Phase 1: Setup

- [X] T-R02G2304-001 Baselines after R02-G23-03 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-28: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (.autonomy/migration/checks/R02-G23-04.baseline-*.json)
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter`), `-2`, `-3c`, `-3e`, `-3f`

## Phase 2: Foundational

- [X] T-R02G2304-002 Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterViewOrbit.swift` (yaw ±60°, pitch −20° … +35°, — Verified 2026-11-28: run-check R02-G23-04/host exit=0 (136 Swift Testing tests in 13 suites, 37 XCTest; orbit margin at 29 orbits x 7 aspects, 200 previews equal the kernel's, ghosts within budgets); iOS type-check of the experience passes
  re-fitted camera keeping the board, clouds and gauges with ≥ 5 % margin at aspects 0.4 … 2.5); edit
  `ErosionPainterSceneSnapshot.swift` (tool, preview, inspected cell, orbit as presentation state, never in the digest),
  `ErosionPainterSceneGeometry.swift` (dashed ghost streaks of the previewed final drainage, inspection ring, orbit
  camera) and `ErosionPainterExperienceCore.swift` (`previewReport(_:)` over one action or a clear-then-rain pair
  through the kernel's change rule and erosion, refusing with `.budget` when fewer actions are left than it
  previews; presentation state reset at opening, next level, reset and restore);
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterViewOrbitTests.swift` for these; `--name host`

## Phase 3: Stories 1–5 — gestures (P1) 🎯

- [X] T-R02G2304-003 [P] [US1] [US2] [US3] [US4] Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterPicker.swift` (agent A: — Verified 2026-11-28: run-check R02-G23-04/host-2 exit=0 (144 Swift Testing tests in 14 suites, 37 XCTest; picker matches an independent projection on 500 seeded cases; tall mesa hides the cell behind it)
  clarification Q1 priority and hit rules — gauge by the cast onto z = 0, clouds by their main dome's projected radius
  plus 12 points, cells by their projected tops at the shown height in reverse drawing order — and the epoch by the
  gauge formula) with `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterPickerTests.swift` (500 seeded cases against an independent
  projection at several sizes and orbits; a tall mesa hides the cell behind it); `--name host-2`
- [X] T-R02G2304-004 [P] [US1] [US2] [US3] [US4] [US5] Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterGestureController.swift` — Verified 2026-11-28: run-check R02-G23-04/host-3 exit=0 (161 Swift Testing tests in 15 suites, 37 XCTest; controller against the real picker: taps per tool, same-cell release, cloud drags incl. refusal and budget, fixed clouds, scrubs, orbit, outside playing; 200 previews equal the kernel's)
  (agent B: clarification Q2–Q5 state machine, feature 514's constants, reasons in words; a cell press sends its change
  only when the release point picks the same cell, feature 514's convergence lesson; cloud drags as clear-then-rain)
  with `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterGestureControllerTests.swift` (taps with each tool, presses, previews, cloud drags,
  fixed clouds, scrubs, second fingers, cancels, outside playing; 200 previews equal the kernel's); `--name host-3`

## Phase 4: Story 6 — every move without gestures (P1)

- [X] T-R02G2304-005 [US6] Create `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterPanelWinTests.swift` (all 100 certified witnesses won — Verified 2026-11-28: run-check R02-G23-04/host-4 exit=0 (124 Swift Testing tests in 12 suites, 37 XCTest; all 100 witnesses won through panel actions within budget, named buttons on odd levels and tool + Apply at cursor on even levels; undo/redo digests on levels 1, 50, 100)
  through panel actions within their budgets, in groups); `--name host-4`
- [X] T-R02G2304-006 [US1] [US6] Edit `Packages/ExperiencesRound02/ErosionPainter/Experience/ErosionPainterPresenter.swift`, `ErosionPainterBoardScene.swift`, — Verified 2026-11-28: run-check R02-G23-04/sim-27 exit=0 (38 ErosionPainterExperienceTests on iOS 27.2 in 7.8 s, incl. the gesture wiring tests: tool taps, preview and commit, cloud drag, scrub, orbit and reset, finished play, panel buttons)
  `ErosionPainterControls.swift` (pointer routing through the controller, tool buttons Raise, Lower, Spillway and Rain,
  apply at cursor, Inspect: none, Reset view, ghosts and inspection drawn) and create
  `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterGestureWiringTests.swift` (agent C); `--name sim-27`

## Phase 5: Regression, documentation and close

- [X] T-R02G2304-007 Docs: `docs/architecture/erosion-painter.md` (gestures), package README, — Verified 2026-11-28: run-checks R02-G23-04/round02-host-1, -2, -3c, -3e, -3f exit=0; docs: architecture gestures section, package README, automatedtesting.md
  `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`
- [X] T-R02G2304-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-28: run-checks R02-G23-04/rendering-27, rendering-26, experiences, host-full exit=0
  `--name host-full`
- [X] T-R02G2304-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: run-check R02-G23-04/reference-1 exit=0
- [X] T-R02G2304-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: run-check R02-G23-04/reference-2 exit=0
- [X] T-R02G2304-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-28: run-check R02-G23-04/script-tests exit=0
- [ ] T-R02G2304-012 {device} After ImplementationLock-100: touch feel and latency on D1/D2/D3 (SC-R02G2304-008)
- [X] T-R02G2304-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: speckit-converge 2026-11-28: converged, nothing appended (T-012 device task open); README row, feature count and gate list updated
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 (lead) → 006 (agent C) → 007 … 011, 013; 012 stays open. Shared
files (snapshot, geometry, adapter, orbit, docs) stay with the lead. MVP: Stories 1–3. Coverage: FR-001, 002 → 003, 004;
FR-003, 004, 005 → 003, 004; FR-006 → 002, 004; FR-007 → 003; FR-008 → 002, 004; FR-009, 010 → 004; FR-011 → 005, 006;
FR-012 → 003 … 006; FR-013 → 002, 006; FR-014 → 002; SC-001 … 004, 006 → 003, 004; SC-005 → 005; SC-007 → 007 … 011;
SC-008 → 012.
