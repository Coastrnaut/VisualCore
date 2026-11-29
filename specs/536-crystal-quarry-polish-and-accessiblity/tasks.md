# Tasks: R02-G24-06 — Crystal Quarry: polish and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-06 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G24-06 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_546;
tests stay short (< 10 s each, asserted locally only). Agents model their files on Erosion Painter's (feature 526, as
built) and draft in isolated copies.

## Phase 1: Setup

- [X] T-R02G2406-001 Baselines on the committed tree after R02-G24-05 is recorded: `--name baseline-host`, `--name — Verified 2026-11-29: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-06.baseline-*.json)
  baseline-timing`, `--name baseline-round02-1` (chunk 1 filter
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`), `-2`, `-3c`, `-3e`, `-3f`; the rendering baseline is
  R02-G24-05's rendering runs (exit 0)
- [X] T-R02G2406-002 Edit `Packages/ExperiencesRound02/Package.swift` (`CrystalQuarryCore` and its tests gain — Verified 2026-11-29: run-check R02-G24-06/host exit=0 (CrystalQuarryCore and its tests gain VisualCoreAudioDSP; the experience and its tests gain VisualCoreAudioDSP and iOS VisualCoreAudio, as Erosion Painter's)
  VisualCoreAudioDSP (the tests also VisualCoreExperience if missing); `CrystalQuarryExperience` and its tests gain
  VisualCoreAudioDSP and VisualCoreAudio, iOS-conditioned, as Erosion Painter's targets have; no new target,
  `project.yml` unchanged); `--name host -- swift test --package-path Packages/ExperiencesRound02 --filter
  CrystalQuarry`

## Phase 2: Stories 1, 2 and 3 — feedback plan, lights, shell levels and sound recipes (P1, P2) 🎯

- [X] T-R02G2406-003 [P] [US1] [US3] Create — Verified 2026-11-29: run-check R02-G24-06/host-2 exit=0 (15 feedback-plan tests: every Q1 text, five failure causes, 200 seeded steps from seed 2_546, outcome hold 0.5 s, plane select/rotate silent, several records plan the last)
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryFeedbackPlan.swift`
  (`CrystalQuarryFeedbackPlan` text, kind, haptic and trigger and `CrystalQuarryFeedbackEntry`, per contracts/api.md;
  first match wins, the texts and kinds of clarification Q1 word for word: (1) a level or mode change (`level.next`,
  `level.select`, `mode.*`, reset) → `level` "Level n, band b, <campaign|practice|daily>." plus the tutorial instruction
  while shown, no haptic; (2) a new end (a commit, or a redo that commits again) → `outcome` only: a win "The slate
  parts and every target gem is exposed. Level won spending a actions, k of 3 stars." ("1 action"; practice without the
  stars), haptic `success`; a failure feature 535's `CrystalQuarryFailureExplanation`, haptic `warning`; (3) accepted
  player records → `state`, haptic `selection`: "Split n: <plane words> across piece p, cost c of e energy left." (the
  new report's last step, `stepDescription` capitalised), "Split n taken back.", "Lifted piece p.", "Put back piece p.",
  "Undone.", "Redone." (an undo out of a failed play is a `state`), several records in one change plan the last (a
  stroke's select and split plan the split), each followed by `progressTail` " t of n target gems exposed, energy e of E
  left, committing now would win (or would fail), a actions left." ("1 action left"; t the target nodes among the new
  report's `exposedNodes`; e by `crystalQuarryNumber`); (4) refusals → `rejection`, haptic `error`, one sentence — "The
  level is over: undo a failed commit or go to the next level." (`stage`), the mirror's `action` words capitalised with
  a full stop, "No actions are left: take back a split or a lift, or commit." (`budget`), "The play changed before the
  action arrived." (`stale`), "The next level could not be made." (`level`, `generation`), "That level is not open yet,
  or there is no next open level." (`locked`), "That date cannot be used." (`date`), "The values must be whole numbers."
  (`not-whole`), "This level has no plane of that number." (`plane`), any other code "That action is not available
  now."; the engine's `action.rule.` prefix and `r02-g24.` read off by `bareCode`; (5) a revealed hint → `state` with
  its text, no haptic (`hint(text:)`); a plane selection or rotation alone plans nothing (no announcement, no haptic);
  cursor moves, previews, inspections, the view, the tutorial's dismissal and the Sound toggle plan nothing;
  `outcomeHold` 0.5 s and `speaks(_:at:lastOutcomeAt:)` (a `state` or `rejection` within 0.5 s of the last routed
  `outcome` is logged and felt, not spoken); `after(old:new:)`, `refused(code:)`, `refusalText(code:)`,
  `targetsExposed`, `planeValue` ("plane i of P, <plane words>"), `modeName`, `control(of:)`,
  `summaryText(core:cursor:)` of Q2 ("a actions left. <progressDescription>. Committing now would win. (or: would fail:
  <failureDescription>.) Cursor: <cellDescription>. Plane: plane i of P, <plane words>. Level n, band b.")) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryFeedbackPlanTests.swift` (every refusal code's
  sentence, bare and prefixed; a scripted session of selections, rotations, splits, take-backs, lifts, put-backs, undos
  and redos; one failure of each of the five causes found in the catalog (energy, cleaved, carried, collapse, buried);
  won runs in campaign, daily and practice; level and mode changes; a selection or rotation alone planning nothing; 200
  seeded scripts (8 × 25) compared with a restated plan; the outcome rule at 0.49 s and 0.5 s; equal inputs give equal
  plans; explicit types and plain loops); agent B; `--name host-2 -- swift test --package-path
  Packages/ExperiencesRound02 --filter CrystalQuarry`
- [X] T-R02G2406-004 [P] [US2] [US3] [US4] Create — Verified 2026-11-29: run-check R02-G24-06/host-3 exit=0 (lights: fades 0.15/0.45 s, flicker measure over six patterns; sound: 16 auditions, canAct equals legal-move membership, 400 ambient recipes; geometry: nil shell levels give today's mesh, glowKeys, fading within the 3,000-vertex budget)
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryLights.swift` (glow 0.7 playing / 1 won /
  0.35 failed (only once the play failed, never the report's prediction); won 1 once won, else 0; a shell 1 while
  `glowItems` lists its element (every gem, every exposed seam of the current report, after a commit the first
  `glowFractureLimit` 64 fractures), else 0; shells keyed by `CrystalQuarryShellKey` (gem node i, seam i,
  fracture i); eased linearly over 0.15 s, 0.45 s under Reduce Flashing, a started fade finishing before turning back
  under Reduce Flashing, stepped by the frame clock's elapsed time as a plain Double; the first frame, and a frame
  whose time does not advance, settles; new shells start at 0, vanished shells fade out and are dropped;
  `maxHalfRangeCrossingsPerSecond`, `shortestHalfRangeChange`) and
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySoundRecipe.swift` (`CrystalQuarryPartial`,
  `CrystalQuarryAudition` "tone 220 Hz × 2^(n / 12), n = 2 × min(column, 7); with the tone × 3/2 when the play is
  playing and `CrystalQuarryPuzzle.apply` accepts `split(p, selected plane)` or `lift(p)` for the piece p at the
  cursor, with a partial 3 Hz above the tone when not (bedrock, a lifted piece, no action left, outside playing);
  gain 0.04 each; 0.6 s linear decay"; `CrystalQuarrySoundRecipe` "root 110 Hz × (1, 9/8, 5/4, 4/3) by 4·left >
  3·budget, 2·left > budget, 4·left > budget; one partial per reached quarter ⌊4t / n⌋ of the target gems exposed
  (≤ 4, at root × 5/4, 3/2, 2, 5/2, amplitude 0.6); an energy partial at root × 3 with 0.6 × max(e, 0) / E when
  e > 0; the octave (merged with root × 2) and two swells per loop when won, halved amplitudes and gain 0.2 when
  failed; at most 6 partials, gain ≤ 0.3, 4 … 16 s, a whole number of cycles per partial"); edit
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySceneGeometry.swift` (`glowItems` carries
  each item's key; public `glowKeys(_:)` in drawing order; `glow` and `glowPart` take optional shell levels as each
  shell's factor scale; nil gives today's mesh bit for bit) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryLightsTests.swift` (a scripted win and
  adversarial flicker — a lift planned and taken back, a split taken back and redone, a failed commit undone and
  redone, a level change, each every frame for 2 s — sampled every 1/60 s: at most 3 half-range crossings per second
  and every complete one-way fade over half the range ≥ 0.4 s under Reduce Flashing; shells appearing at 0 and
  vanishing by fading out),
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarrySoundRecipeTests.swift` (pure; equal inputs equal,
  each input changes the recipe; whole cycles; the 400 ambient recipes of the 100 levels (start plan, certified plan,
  won, failed) valid for the shared player; a cell that can act a fifth, any other a 3 Hz beat; `canAct` equal to
  membership in `moves(in:)`) and additions to
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarrySceneGeometryTests.swift` (nil shell levels equal
  today's mesh; fractional levels scale the shell factor; `glowKeys` in drawing order); agent C; `--name host-3 --
  swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`

## Phase 3: Wiring — presenter, scene, sound and panel

- [X] T-R02G2406-005 [US1] [US2] [US3] [US4] Create — Verified 2026-11-29: run-check R02-G24-06/sim-27 exit=0 (63 CrystalQuarryExperienceTests on iOS 27.2 incl. 10 accessibility tests: level 1 won through accessibility operations, scripted feedback equal to the plans, outcome held 0.5 s, selections silent, still frames under Reduce Motion/Flashing, sound state table, equal logs at every tier and the fallback; won blaze settles before lastWonLight == 1; refusal lines read the plan's sentence)
  `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarrySound.swift` (the ambient loop over
  `AmbientLoopPlayer` and the audition over `SoundEffectPlayer`, playing exactly while the Sound toggle is on, the
  controls are on screen and the scene is active; off makes no player and touches no audio session; a failed start
  leaves the game silent and the choice on; the loop rebuilt only on a recipe change); edit
  `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryPresenter.swift` (feedback through
  `ExperienceFeedback` with a feedback log of `CrystalQuarryFeedbackEntry` (at most 256) beside the tier log and the
  refusal log; an injectable `feedbackClock` applying `speaks` so an outcome held 0.5 s is never replaced; lights
  stepped per frame by the frame clock from the drawn snapshot; `reduceMotion || reduceFlashing` passed to
  `snapshot(time:reduceMotion:)` so the lift shows at once under either; a cursor move, an accepted change and a plane
  selection or rotation play the audition when the sound is on, never previews; the refusal sentence from the
  feedback plan in the panel (`CrystalQuarryMirror.refusalText(code:)` forwards to it); a revealed hint announced; a
  tier change or memory warning resets nothing),
  `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryBoardScene.swift` (`u_won` = `lights.won` ×
  `wonLight(won: true, limit:)` for both programs, the glow gain times `lights.glow`, the glow mesh built with
  `lights.shells` on a glow-only rebuild path (when a level crosses a 1/32 step, the set of shells changes or the
  lights settle, at most once per drawn frame); `u_motion` 0 under Reduce Motion or Reduce Flashing; nil lights draw
  the snapshot's levels at once; the unlit fallback unchanged (no blaze or glow)) and
  `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryControls.swift` (a label and a value in words on
  every control of clarification Q2 — the cursor column and row adjustable ("column c of W, <cellDescription>", "row
  r of H, <cellDescription>", presentation only) and the selected plane adjustable ("plane i of P, <plane words>",
  increment and decrement send `plane.select [i ± 1]`, clamped); Rotate, Split, Unsplit, Lift, Unlift, Commit, Undo,
  Redo, Next level, Inspect: none, Reset view, the hint, tutorial, level and mode controls with values; Sound "on" or
  "off", off by default; the summary element; system text styles; button rows wrapping into a column at
  accessibility sizes; `readableWidth` at most 520 points on iPad; never a segmented picker); edit
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryRenderTests.swift`
  (`aWonCommitPartsTheSlate` draws settling frames before it checks `lastWonLight == 1`, because the won blaze now
  fades in) and update in place the refusal-line assertions ("That change was refused: …" becomes the refusal
  sentence) of `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryTeachingTests.swift` and
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryGestureWiringTests.swift`, searched once
  R02-G24-05 is recorded (FR-R02G2406-009); `CrystalQuarryFallbackTests.reduceFlashingCapsTheGlow` and
  `reduceMotionKeepsTheFrameStill` stay unchanged; agent D writes
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryAccessibilityTests.swift` (labels and
  non-empty values; the adjustables; level 1 won through the panel's controls with every step announced; recorded
  announcements and haptics equal the plan; Reduce Motion and Reduce Flashing frames at 0 and 1.3 s after any fade
  byte-identical; the sound state table; the same scripted session at level-0, level-1, level-2 and the fallback
  gives equal feedback logs, sound decisions and fade bounds; a tier change or memory warning mid-fade or mid-rise
  resets nothing), given the presenter's exact texts; `--name sim-27 -- python3 scripts/xcodebuild_package.py
  --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2 --action test
  --only-testing CrystalQuarryExperienceTests`

## Phase 4: Regression, documentation and close

- [X] T-R02G2406-006 Docs: `docs/architecture/crystal-quarry.md` (polish and accessibility), — Verified 2026-11-29: run-checks R02-G24-06/round02-host-1, -2, -3c, -3e, -3f exit=0 (2026-11-29); docs: architecture polish and accessibility, package README, automatedtesting.md
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1` (chunk 1 filter
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`), `-2`, `-3c`, `-3e`, `-3f`
- [X] T-R02G2406-007 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: rendering-27, rendering-26, experiences, host-full, app-unit exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-06.{rendering-27,rendering-26,experiences,host-full,app-unit}.json)
  `--name host-full`, `--name app-unit`
- [X] T-R02G2406-008 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: reference-1 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-06.reference-1.json)
- [X] T-R02G2406-009 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: reference-2 exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-06.reference-2.json)
- [X] T-R02G2406-010 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: script-tests exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-06.script-tests.json)
- [ ] T-R02G2406-011 {device} After ImplementationLock-100: sound, haptics and VoiceOver on D1/D2/D3 (SC-R02G2406-006)
- [X] T-R02G2406-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-011 device task open); README row and gate list updated (236 features); seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent B), 004 (agent C)} → 005 (lead; agent D writes the accessibility tests) → 006 … 010,
012. 011 stays open until device testing. Shared files (Package.swift, presenter, scene, sound player, controls,
render, teaching and gesture-wiring tests, docs) stay with the lead. MVP: Stories 1 and 2. Requirement coverage:
FR-001/005 → 005; FR-002/003 → 003, 005; FR-004 → 004, 005; FR-006 → 004, 005; FR-007 → 004, 005; FR-008 → 003, 005;
FR-009 → 005 … 010. Success criteria: SC-001 → 005; SC-002 → 003, 005; SC-003 → 004, 005; SC-004 → 004, 005;
SC-005 → 005 … 010; SC-006 → 011.
