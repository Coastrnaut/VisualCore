# Tasks: R02-G23-06 — Erosion Painter: polish and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G23-06 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G23-06 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_526;
tests stay short (< 10 s each). Agents model their files on Mycelium Architect's (feature 516) and draft in isolated copies.

## Phase 1: Setup

- [X] T-R02G2306-001 Baselines on the committed tree after R02-G23-05 is recorded: `--name baseline-host`, `--name — Verified 2026-11-28: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (.autonomy/migration/checks/R02-G23-06.baseline-*.json); rendering baseline: R02-G23-05's rendering runs exit 0
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f`; the rendering baseline is R02-G23-05's
  rendering runs (exit 0)
- [X] T-R02G2306-002 Edit `Packages/ExperiencesRound02/Package.swift` (`ErosionPainterCore` and its tests gain — Verified 2026-11-28: run-check R02-G23-06/host exit=0 (205 Swift Testing tests in 18 suites, 37 XCTest) with VisualCoreAudioDSP on the Core and its tests and VisualCoreAudioDSP + VisualCoreAudio (iOS) on the experience and its tests
  VisualCoreAudioDSP (the tests also VisualCoreExperience if missing); `ErosionPainterExperience` and its tests gain
  VisualCoreAudioDSP and VisualCoreAudio, iOS-conditioned, as Mycelium Architect's targets have); `--name host -- swift
  test --package-path Packages/ExperiencesRound02 --filter ErosionPainter`

## Phase 2: Stories 1, 2 and 3 — feedback plan, lights, shell levels and sound recipes (P1, P2) 🎯

- [X] T-R02G2306-003 [P] [US1] [US3] Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterFeedbackPlan.swift` (text, kind, — Verified 2026-11-28: run-check R02-G23-06/host-2 exit=0 (218 Swift Testing tests in 19 suites, 37 XCTest; feedback plan texts, kinds, haptics and triggers for every action, refusal code, outcome and level change)
  haptic and trigger; the texts and kinds of clarification Q1 word for word — "Raised (c, r).", "Lowered (c, r).",
  "Spillway cut at (c, r).", "Rain cloud placed at (c, r).", "Rain cloud cleared from (c, r).",
  "Undone.", "Redone.", each followed by " t of n canyon cells on target, running now would win (or fail), a actions left."
  ("1 action left" singular; t from the play's report of the current arrangement); wins "The water carves the target
  canyon. Level won spending a actions, k of 3 stars." (no stars in practice) and failures (feature 525's
  `ErosionPainterFailureExplanation`) as `outcome`; level and mode changes "Level n, band b, <mode>." with the
  tutorial step text when shown as `level`; refusals `rejection` as one sentence — the presenter's refusal words
  capitalised with a full stop, for every code (locked, date, action, budget, stage, stale, level, generation,
  not-whole, epoch) and the default "That action is not available now.", the engine's `action.rule.` prefix read as
  the bare code; a revealed hint as `state` (`hint(text:)`); haptics of Q2 — selection for an accepted raise, lower,
  spillway, rain, clear, undo or redo, success for a win, warning for a failure, error for a refusal, nothing for the cursor,
  previews, the shown epoch, the view, tools or level changes; the run plans only its outcome;
  `after(old:new:)`, `refused(code:)`, `refusalText(code:)`, `summaryText(core:cursor:)` of Q4 ("a actions left.
  <progress>. Cursor: <cell in words>. Shown: epoch e of E. Level n, band b."), `canyonOnTarget`, `modeName`) with
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterFeedbackPlanTests.swift` (scripted sequences of every arrangement action, undos, redos,
  refusals of every code (bare and prefixed), won runs in campaign, daily and practice, failed runs of every failure kind
  (flood, ridge, drainage, depth), level and mode changes compare texts, kinds, haptics and triggers exactly;
  showing an epoch plans nothing; equal inputs give equal plans); agent B; `--name host-2 -- swift test --package-path
  Packages/ExperiencesRound02 --filter ErosionPainter`
- [X] T-R02G2306-004 [P] [US2] [US3] [US4] Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterLights.swift` ("glow 0.7 — Verified 2026-11-28: run-check R02-G23-06/host-3 exit=0 (237 Swift Testing tests in 21 suites, 37 XCTest; lights within 3 half-range crossings/s and >= 0.4 s fades under Reduce Flashing; sound recipes pure and valid for all 100 levels; nil shell levels give today's glow mesh)
  playing / 1 won / 0.35 failed (only once the run failed); won 1 once won, else 0; a shell 1 when its element glows at
  the drawn shown epoch or the level is won, else 0", shells keyed by `ErosionPainterShellKey` (outlet i,
  the pool at cell c, the canyon outline at cell c), eased linearly over 0.15 s, 0.45 s under Reduce Flashing, a started fade finishing before turning
  back under Reduce Flashing, stepped by the frame clock's elapsed time as a plain Double; the first frame settles; new
  shells start at 0, vanished shells fade out; `maxHalfRangeCrossingsPerSecond`, `shortestHalfRangeChange`) and
  `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterSoundRecipe.swift` (`ErosionPainterPartial`, `ErosionPainterAudition`
  "tone 220 Hz × 2^(n / 12), n = 2 × min(column, 7); with the tone × 3/2 when a change can be made on the cell (playing
  and the puzzle's legal moves hold a raise, lower, spillway, rain or clear on it), with a partial 3 Hz above the tone when not;
  gain 0.04 each; 0.6 s linear decay"; the ambient recipe "root 110 Hz × (1, 9/8, 5/4, 4/3) by the actions-left share;
  one partial per quarter of the canyon cells on target (≤ 4, at root × 5/4, 3/2, 2, 5/2); a ridge partial at root × 3 with
  the base amplitude × held / ridges when the level has ridges; the octave (merged) and two swells per loop when won, halved
  amplitudes and gain when failed; ≤ 6 partials, gain ≤ 0.3, 4 … 16 s, a whole number of cycles per partial"); edit
  `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterSceneGeometry.swift` (`glow` and `glowPart` take optional shell levels as each
  shell's factor; nil gives today's mesh bit for bit) with `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterLightsTests.swift` (a scripted
  win and adversarial flicker — a change undone and redone every frame, a failed run undone and redone every frame,
  the shown epoch stepped back and forth every frame, level changes — sampled every 1/60 s: at most 3 half-range
  crossings per second and every complete one-way fade over half the range ≥ 0.4 s under Reduce Flashing),
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterSoundRecipeTests.swift` (pure; equal inputs equal, different inputs different; whole
  cycles; every reachable recipe of the 100 levels (start, certified, won, failed) within the shared player's limits; a
  changeable cell a fifth, any other a 3 Hz beat) and additions to `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterSceneGeometryTests.swift`
  (nil shell levels equal today's mesh; fractional levels set the shell factor); agent C; `--name host-3 -- swift test
  --package-path Packages/ExperiencesRound02 --filter ErosionPainter`

## Phase 3: Wiring — presenter, scene, sound and panel

- [X] T-R02G2306-005 [US1] [US2] [US3] [US4] Create `Packages/ExperiencesRound02/ErosionPainter/Experience/ErosionPainterSound.swift` (the ambient loop over — Verified 2026-11-28: run-check R02-G23-06/sim-27 exit=0 (64 ErosionPainterExperienceTests on iOS 27.2 in 12.3 s, incl. 13 accessibility tests: labels and values, adjustables, level 1 won through accessibility operations, feedback logs equal the plan, fade bounds and stillness, tier parity, sound state table); render, teaching and wiring refusal/won-look assertions updated in place
  `AmbientLoopPlayer` and the audition over `SoundEffectPlayer`, playing exactly while the Sound toggle is on, the
  controls are on screen and the scene is active); edit `Packages/ExperiencesRound02/ErosionPainter/Experience/ErosionPainterPresenter.swift` (feedback
  through `ExperienceFeedback` with a feedback log beside the tier log and the refusal log; lights stepped per frame by
  the frame clock from the drawn snapshot; a cursor move plays its audition when the sound is on, never previews; the
  refusal sentence from the feedback plan in the panel; a revealed hint announced; a tier change or memory warning
  resets nothing), `Packages/ExperiencesRound02/ErosionPainter/Experience/ErosionPainterBoardScene.swift` (the glow gain times the glow level, each shell's
  factor its eased level (glow mesh rebuilt when a level crosses a 1/32 step), `u_won` the won level, the time held at 0
  under Reduce Motion or Reduce Flashing; in the fallback the not-won and won colours blended by `lights.won`, rebuilt
  when it moves by a tenth or more) and `Packages/ExperiencesRound02/ErosionPainter/Experience/ErosionPainterControls.swift` (a label and a value in words on
  every control of clarification Q4 — the cursor column and row and shown epoch adjustable (presentation
  only); every button with a value; Sound "on" or "off"; the summary element; the Sound toggle off by default; button
  rows wrapping into a column at accessibility sizes; at most 520 points wide on iPad; never a segmented picker); edit
  `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterRenderTests.swift` (`aWonLevelCarvesTheCanyon` draws settling frames before its checked
  frame, because the won look now fades in) and update in place the refusal lines of
  `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterTeachingTests.swift` (its refusal-line assertions) and
  `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterGestureWiringTests.swift` (its refusal-line assertions), the tests asserting the refusal line
  (FR-R02G2306-009); agent D writes `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterAccessibilityTests.swift` (labels and non-empty
  values; the adjustables; level 1 won through accessibility operations with every step announced; recorded
  announcements and haptics equal the plan; Reduce Motion and Reduce Flashing frames still between actions; the sound
  state table; a won level in fallback mode under Reduce Flashing brightens over at least 0.4 s; the same scripted
  session at level-0, level-1, level-2 and the fallback gives equal feedback logs), given the presenter's exact texts;
  `--name sim-27 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
  ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing ErosionPainterExperienceTests`

## Phase 4: Regression, documentation and close

- [X] T-R02G2306-006 Docs: `docs/architecture/erosion-painter.md` (polish and accessibility), — Verified 2026-11-28: run-checks R02-G23-06/round02-host-1, -2, -3c, -3e, -3f exit=0; docs: architecture polish section, package README, automatedtesting.md
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2306-007 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-28: run-checks R02-G23-06/rendering-27, rendering-26, experiences, host-full, app-unit exit=0
  `--name host-full`, `--name app-unit`
- [X] T-R02G2306-008 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: run-check R02-G23-06/reference-1 exit=0
- [X] T-R02G2306-009 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: run-check R02-G23-06/reference-2 exit=0
- [X] T-R02G2306-010 Script tests, run alone (`--name script-tests`) — Verified 2026-11-28: run-check R02-G23-06/script-tests exit=0
- [ ] T-R02G2306-011 {device} After ImplementationLock-100: sound, haptics and VoiceOver on D1/D2/D3 (SC-R02G2306-006)
- [X] T-R02G2306-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: speckit-converge 2026-11-28: converged, nothing appended (T-011 device task open); README row, feature count and gate list updated
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent B), 004 (agent C)} → 005 (lead; agent D writes the accessibility tests) → 006 … 010,
012. 011 stays open until device testing. Shared files (Package.swift, presenter, scene, controls, render and teaching
tests, docs) stay with the lead. MVP: Stories 1 and 2. Requirement coverage: FR-001/005 → 005; FR-002/003 → 003, 005;
FR-004 → 004, 005; FR-006 → 004, 005; FR-007 → 004, 005; FR-008 → 003, 005; FR-009 → 005 … 010.
