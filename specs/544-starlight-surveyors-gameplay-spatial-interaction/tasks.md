# Tasks: R02-G25-04 — Starlight Surveyors: gameplay spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-04. Evidence: `python3
scripts/migration_ledger.py run-check --gate R02-G25-04 --name <check> -- <command>` (never a scratchpad path; recorded
only after every agent has reported; read `exit=` before ticking; a rerun after a fix takes the next suffix, `host-5`,
`sim-27-2` …). Commit after every task (no trailers). Tests short (< 10 s each), seed 2_544 (SplitMix64 in the tests),
explicit types and plain loops (no nested closure literals). New sources in
`Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/`; the kernel sources in `Core/`, `Core/Content/` and
feature 543's tests are not edited; no `Package.swift` change. Every `host` check runs `swift test --package-path
Packages/ExperiencesRound02 --filter StarlightSurveyors`; every `sim-27` check runs `python3
scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination
sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests`. No GLSL change: ghosts and outlines are
geometry for feature 543's three programs; the CPU reference of a preview is the kernel's `apply` on a copy of the play.

## Phase 1: Setup

- [X] T-R02G2504-001 Baselines after R02-G25-03 is recorded (`4bd199548`), once on the recorded commit: — Verified 2026-11-29: 2026-11-29: baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-04.baseline-*.json)
  `--name baseline-host`, `--name baseline-timing` (R02-G25-03's filter), `--name baseline-round02-1`
  (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`, `-3c`, `-3e`, `-3f`
  (filters of `.autonomy/migration/checks/R02-G25-03.*.json`)

## Phase 2: Foundational

- [X] T-R02G2504-002 [US5] Create `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/` — Verified 2026-11-29: 2026-11-29: host exit=0 (.autonomy/migration/checks/R02-G25-04.host.json; 158 tests in the StarlightSurveyors filter)
  `StarlightSurveyorsViewOrbit.swift` (data model: "yaw ±60°, pitch −20° … +35°; camera keeps the authored fov and
  moves the eye back (≥ 5.60) so 543's box keeps ≥ 5 % margin at aspects 0.4 … 2.5; authored = 543's camera bit for
  bit"; `authored`, `corners`, `clamped()`, `isWithinBounds`, `isAuthored`, `camera(aspect:)`); edit
  `StarlightSurveyorsSceneSnapshot.swift` (stored `preview`, `grabbed`, `inspected`, `orbit` with `previewing`,
  `clearingPreview`, `grabbing`, `inspecting`, `orbiting`: "presentation only; every initialiser leaves none and the
  authored orbit; schema stays 1"; `StarlightSurveyorsPreview` with `of(_:play:)` — "computed by `apply` on a copy of
  the play, stopping at the first refusal; never in the digest"; `StarlightSurveyorsInspection` with `words(in:)` —
  "words from the level's descriptions at the current pose and locks; follows later actions"),
  `StarlightSurveyorsSceneGeometry.swift` (research R16, R17: `camera(aspect:orbit:)`, `drawnEye(_:)`,
  `backdropFrame(_:)`, `isHiddenByPlate(_:half:eye:)`, `previewStarPoints(_:)`, `previewRing` 0.045, `outlineGap`
  0.01; the dashed ghost ring in `lensRing` after the rings, hollow previewed stars in `tick`, grabbed ring outlined by
  two `tick` circles, previewed dial segment and inspected target outlined; every mesh feature 543's without preview,
  grab and inspection at the authored orbit) and `StarlightSurveyorsExperienceCore.swift` (`previewed`, `grabbed`,
  `inspected`, `orbit`: "excluded from digest, payload and `==`; defaults at opening, `level.next`, reset, restore; an
  accepted action clears the preview"; `preview(_:)`, `setPreview`, `clearPreview`, `grab`, `inspect`, `setOrbit`,
  `resetView`); create `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsViewOrbitTests.swift`
  (orbit margin ≥ 5 % at every orbit grid point and the four corners × aspects 0.4 … 2.5; the authored orbit equal to
  `camera(aspect:)` bit for bit; 200 previews from seed 2_544 equal to the kernel's report on the changed play (pose,
  actions left, pair verdicts and words, or the stopping refusal); digest and payload unchanged by orbit, previews,
  grab and inspection; defaults after opening, `level.next`, reset and restore; ghosts and outlines within feature
  543's mesh budgets; feature 543's meshes unchanged at the authored view); lead; `--name host`

## Phase 3: Stories 1–5 — gestures (P1) 🎯

- [X] T-R02G2504-003 [P] [US1] [US2] [US3] [US4] Create — Verified 2026-11-29: 2026-11-29: host-2 exit=0 (.autonomy/migration/checks/R02-G25-04.host-2.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsPicker.swift` and
  `StarlightSurveyorsSweep.swift` (agent A: clarification Q1 and research R1 … R8, R11, R12 —
  `StarlightSurveyorsStarMark`, `StarlightSurveyorsPickTarget` ("reverse painter's order (research R2); allowance 12
  points; unusable input is empty"): sprites (tray, edge, designated, bright with halo 0.058, plain, drawn sky
  anchors) within their projected half size plus 12 points, later kinds and items first; pips within the projected radius plus 12 points (nearest
  centre, ties to the lower index), then dial segments cast onto y = −0.002 at 0.14 … 0.19 widened by 12 points,
  segment ⌊(180° − angle) / (180° / n)⌋ clamped to 0 … n − 1; lens rings within 0.004 plus 12 points, later lenses
  first; the plate with its rim and the bezel as empty space hiding the rings; rings by 360 centre-circle samples
  within the tube radius (0.045 on the outer ring's outer side) plus 12 points, nearest centre line, ties to the inner
  ring; `centre`, `gaugePoint`, `dialSegment`; `StarlightSurveyorsSweep`: "bearing atan2(−(y − P.y), x − P.x); changes
  folded into (−180°, 180°]; dead zone 24 points; steps = trunc(swept / 15°)"; `StarlightSurveyorsPinch`: "pinch when
  d / d₀ leaves 0.8 … 1.25 before mean travel 16 and d₀ ≥ 10; steps = trunc(ln(d / d₀) / ln 1.25)") with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsPickerTests.swift` (500 cases from seed
  2_544 against an independent computation over certified levels of every difficulty band with 1, 2 and 3 turnable
  gimbals, orbits within bounds including the four corners, aspects 0.4 … 2.5; overlapping targets, rings seen edge-on,
  gaps between dial segments, unwrapped sweeps and the dead zone, pinch decisions and steps, unusable input; ring
  sampling cost measured once); `--name host-2`
- [X] T-R02G2504-004 [P] [US1] [US2] [US3] [US4] [US5] Create — Verified 2026-11-29: 2026-11-29: host-3 exit=0 (.autonomy/migration/checks/R02-G25-04.host-3.json; 18 controller tests against the installed picker)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsGestureController.swift` (agent
  B: clarification Q2 … Q4 and the data model's state transitions; "only event timestamps read; kernel sends only while
  playing; a second finger cancels a one-finger gesture; a third finger is ignored"; feature 534's constants where
  shared; `StarlightSurveyorsGestureAction` ("one `send` per single step; presentation actions applied through the
  adapter by the presenter"); a ring drag sends `gimbal.turn [axis, ±1]` per accepted step on the releasing snapshot,
  a pinch or dial tap or press `zoom.step [±1]`, a pip tap or press `checkpoint.lock` or `checkpoint.unlock`, taps
  inspect, two fingers orbit, a double tap on empty space resets the view; stage, `axis`, `range`, `zoom`, budget,
  zoom-already and empty-drag reasons in words) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsGestureControllerTests.swift` (500
  scripted taps, presses, drags and pinches from seed 2_544 against an independent computation of actions and
  inspected targets; the named state-machine paths; every refusal path through gestures (stage, axis, range, zoom,
  budget); second and third fingers, cancels, net-zero sweeps and pinches and every stage outside playing sending
  nothing; a send refused after an accepted preview dropping the remaining steps; no preview left after the fingers
  lift; undo of an n-step drag one record at a time; digest unchanged by the controller's presentation actions);
  `--name host-3`

## Phase 4: Story 6 — every move without gestures (P1)

- [X] T-R02G2504-005 [US6] Create — Verified 2026-11-29: 2026-11-29: host-4 exit=0 (.autonomy/migration/checks/R02-G25-04.host-4.json; 100 witnesses won through the panel in 10 groups)
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsPanelWinTests.swift` (all 100 certified
  witnesses of `docs/games/starlight-surveyors/levels/NNN.witness.json` won through panel actions within their budgets,
  10 tests of 10 levels, each under 10 s; the kernel's `lock` and `unlock` refusals reached through the panel's Lock and
  Unlock); lead; `--name host-4`
- [X] T-R02G2504-006 [US1] [US2] [US3] [US4] [US5] [US6] Edit — Verified 2026-11-29: 2026-11-29: sim-27 exit=0 (.autonomy/migration/checks/R02-G25-04.sim-27.json; 42 tests incl. 12 gesture wiring cases); no fix to A's or B's files, so no host rerun
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsPresenter.swift`
  (`pointer(_:viewSize:port:)` routing through the controller with the drawn snapshot, view size and orbit; kernel
  actions sent one at a time, a refused send dropping the rest; `gestures`, `orbit`, `refusalLog` with
  `StarlightSurveyorsRefusalEntry` ("at most 64, oldest dropped; never leaves the device"), `resetPresentation()`,
  `inspect(_:)`, mirror `inspectedLabel` and `previewLabel`), `StarlightSurveyorsInstrumentScene.swift` (orbit camera;
  geometry key with orbit, preview, grab and inspection) and `StarlightSurveyorsControls.swift` (buttons only, never a
  segmented picker: Inspect: next star, next lens, gimbal x, y, z, checkpoint, Inspect: none, Reset view with
  identifiers `inspect-next-star`, `inspect-next-lens`, `inspect-gimbal-x`, `inspect-gimbal-y`, `inspect-gimbal-z`,
  `inspect-checkpoint`, `inspect-none`, `reset-view`, each with label and value) and create
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsGestureWiringTests.swift` (agent C:
  12 scripted cases through the pointer entry — ring drag turns, refused drag explained and logged, pinch zoom, dial
  tap, pip lock and unlock, star inspect, press preview and release, orbit and double-tap reset, finished play sends
  nothing, Inspect buttons, Inspect: none, Reset view); `--name sim-27`, then `--name host` rerun (suffixed) after any
  fix to A's or B's files

## Phase 5: Regression, documentation and close

- [X] T-R02G2504-007 Docs: `docs/architecture/starlight-surveyors.md` (gestures), — Verified 2026-11-29: 2026-11-29: round02-host-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-04.round02-host-*.json)
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2504-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: 2026-11-29: rendering-27, rendering-26, experiences, host-full exit=0 (.autonomy/migration/checks/R02-G25-04.{rendering-27,rendering-26,experiences,host-full}.json)
  `--name host-full`
- [X] T-R02G2504-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: 2026-11-29: reference-1 exit=0 (.autonomy/migration/checks/R02-G25-04.reference-1.json)
- [X] T-R02G2504-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: 2026-11-29: reference-2 exit=0 (.autonomy/migration/checks/R02-G25-04.reference-2.json)
- [X] T-R02G2504-011 Script tests, run alone as `python3 scripts/test_scripts.py` (`--name script-tests`) — Verified 2026-11-29: 2026-11-29: script-tests exit=0 (.autonomy/migration/checks/R02-G25-04.script-tests.json)
- [ ] T-R02G2504-012 {device} After ImplementationLock-100: touch feel and latency on D1/D2/D3 (SC-R02G2504-009)
- [X] T-R02G2504-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: 2026-11-29: converged in two rounds (round one appended T-014, round two appended nothing); README updated; seal and record follow
  README row (gestures) and gate list updated, round-two game-feature count 243 → 244

## Dependencies and parallel work

R02-G25-03 recorded → 001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 (lead) → 006 (agent C) → 007 … 011,
013; 012 stays open until device testing. Agents A and B draft their own new files in parallel; C edits the three
Experience files and creates the wiring test. Shared files (snapshot, geometry, adapter, orbit, panel-win test, docs,
README) stay with the lead; one writer per file. No `{owner}` task. Not needed: `app-unit`, `catalog-search`,
`packages` (no registration, catalog or app change). MVP: Stories 1–3. Implementation strategy: orbit and presentation
state first, then the pure picker and controller in parallel, panel parity, presenter wiring, regression.

Coverage: FR-001 → 003, 004; FR-002 → 002, 004, 006; FR-003 → 003, 004; FR-004 → 004; FR-005 → 002, 004, 006; FR-006 →
002; FR-007 → 003; FR-008 → 002, 004; FR-009 → 004; FR-010 → 003, 004; FR-011 → 005, 006; FR-012 → 003 … 006; FR-013
→ 002, 006; FR-014 → 002; FR-015 → 003, 004, 006; SC-001 → 003, 004, 006; SC-002 → 004; SC-003 → 002, 004; SC-004 →
002; SC-005 → 005; SC-006 → 002, 004; SC-007 → 004, 005, 006; SC-008 → 007 … 011; SC-009 → 012.

## Phase 6: Convergence

- [X] T-R02G2504-014 List in `specs/544-starlight-surveyors-gameplay-spatial-interaction/contracts/api.md`, each — Verified 2026-11-29: Verified 2026-11-29: contracts/api.md (with feature 543's) lists every public name of Core/Presentation (scripted comparison found no other) and the internal Experience additions; validate_docs PASS
  with its reason, the public names the implementation added beyond the contract (`StarlightSurveyorsInspection`'s
  `exists(in:)`, the memberwise initialiser of `StarlightSurveyorsPreview`, and any further public names of
  `Core/Presentation` and `Experience` that neither this contract nor feature 543's lists) per plan: contract rule
  (partial)
