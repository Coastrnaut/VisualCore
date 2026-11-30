# Tasks: R02-G25-06 — Starlight Surveyors: polish and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-06 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G25-06 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported and its draft is retested in the repository; read `exit=` before ticking;
a rerun after a fix takes the next suffix, `host-4`, `sim-27-2` …). Commit after every task with its check record (no
trailers). Seed 2_556 (2_546 is taken by Crystal Quarry's tests and `StarlightSurveyorsInvariantTests`; SplitMix64 in
the tests); tests stay short (< 10 s each, asserted locally only, never on CI), explicit types and plain loops (no
nested closure literals). Every `host` check runs `swift test --package-path Packages/ExperiencesRound02 --filter
StarlightSurveyors`; the `sim-27` check runs `python3 scripts/xcodebuild_package.py --package
Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing
StarlightSurveyorsExperienceTests`; the other commands are verbatim in [quickstart.md](quickstart.md). Prefix
`Packages/ExperiencesRound02/StarlightSurveyors/` below is written out in full for every file. Agents B, C and D model
their files on Crystal Quarry's (feature 536, as built: `CrystalQuarryFeedbackPlan.swift`, `CrystalQuarryLights.swift`,
`CrystalQuarrySoundRecipe.swift`, `CrystalQuarryAccessibilityTests.swift`) and draft in isolated copies; agents run no
`swift test` during baselines. New Core files go in `Core/Presentation/` and take elapsed time and the feedback clock as
plain `Double`s (the kernel invariant test scans `Core/` for clock tokens). No {owner} task; one {device} task. No GLSL,
`project.yml`, state, digest, snapshot schema or VisualCore change; `Package.swift` gains audio products only.

## Phase 1: Setup

- [X] T-R02G2506-001 Baselines on the committed tree after R02-G25-05 is recorded, once on that commit: — Verified 2026-11-29: 2026-11-29: baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-06.baseline-*.json)
  `--name baseline-host` (`swift test --package-path Packages/VisualCore`), `--name baseline-timing` (the five timing
  tests with `VC_TIMING_ASSERTS=1`, names verbatim from `R02-G25-05.baseline-timing.json`), `--name
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`,
  `-3c`, `-3e`, `-3f` (filters of `.autonomy/migration/checks/R02-G25-05.*.json`); the rendering baseline is
  R02-G25-05's rendering runs (exit 0)
- [X] T-R02G2506-002 Edit `Packages/ExperiencesRound02/Package.swift` (`StarlightSurveyorsCore` and — Verified 2026-11-29: 2026-11-29: host exit=0 (.autonomy/migration/checks/R02-G25-06.host.json)
  `StarlightSurveyorsCoreTests` gain VisualCoreAudioDSP; `StarlightSurveyorsExperience` and
  `StarlightSurveyorsExperienceTests` gain VisualCoreAudioDSP and VisualCoreAudio, VisualCoreAudio iOS-conditioned, as
  Crystal Quarry's targets have since feature 536 (cee43699c); no new target or product, `project.yml` unchanged); lead;
  `--name host`

## Phase 2: Stories 1, 2 and 3 — feedback plan, lights, shell levels and sound recipes (P1, P2) 🎯

- [X] T-R02G2506-003 [P] [US1] [US3] Create — Verified 2026-11-29: 2026-11-29: host-2 exit=0 (.autonomy/migration/checks/R02-G25-06.host-2.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsFeedbackPlan.swift`
  (`StarlightSurveyorsFeedbackPlan` text, kind, haptic and trigger and `StarlightSurveyorsFeedbackEntry`, per
  contracts/api.md; first match wins, the texts and kinds of clarification Q1 word for word: (1) a level or mode change
  (`level.next`, `level.select`, `mode.*`, reset) → `level` "Level n, band b, <campaign|practice|daily>." plus feature
  545's tutorial step text while shown (the same untouched play reopened with its tutorial shown plans the same), no
  haptic, trigger "level"; (2) a new end (a commit, or a redo that commits again after an undo out of a failed play) →
  `outcome` only: a win `wonText` "Every required star sits inside its lens and the constellations crystallize." then
  "Level won spending a turns and zooms, k of 3 stars." ("1 turn or zoom"; practice without the stars; a by
  `StarlightSurveyorsProgress.actionsSpent(_:)`, k by `stars(actionsSpent:certified:)` against
  `certifiedActionCount`), haptic `success`; a failure `failureExplanation?.text` (its advice alone when there is
  none), haptic `warning`; (3) accepted player records → `state`, haptic `selection`, trigger the control
  (`gimbal.turn`, `zoom.step`, `checkpoint.lock`, `checkpoint.unlock`, `play.undo`, `play.redo`): "Gimbal y turned to
  −15°." (`StarlightSurveyorsPose.degrees`), "Zoomed in to 2.5×, setting 3 of 4." or "Zoomed out to 2×, setting 2 of
  4." (`zoomWords`, the place in the level's list), "Checkpoint k locked at x 30°, y −15°, z 0°, zoom 2.5×."
  (`StarlightSurveyorsPose.words` of the locked pose), "Checkpoint k unlocked.", "Undone.", "Redone." (an undo out of a
  failed play is a `state`), several records in one change plan the last, event records alone and the tutorial's
  dismissal plan `none`, each followed by the progress tail of the data model: " i of n required stars inside their
  lenses at checkpoint k[, bright star s glaring through lens l …], c of K checkpoints locked, committing now would win
  (or would fail), a actions left."; with no checkpoint next " every checkpoint locked, committing now would …, a
  actions left."; "1 action left" for one" (`starsInside(_:)` counting the preview's pairs that are `projected`,
  `insideViewport` and `insideLens`, nil with every checkpoint locked; `progressTail(_:)`); (4) refusals →
  `rejection`, haptic `error`, trigger the bare code, one sentence each — "The level is over: undo a failed commit or go
  to the next level." (`stage`), "That cannot be done here (a fixed gimbal, gimbal y at its limit, no wider or narrower
  zoom, every checkpoint already locked, none locked), or there is nothing to undo or redo." (`action`), "No actions
  are left: undo a turn or a zoom, or lock, unlock or commit, which spend nothing." (`budget`), "The play changed
  before the action arrived." (`stale`), "The next level could not be made." (`level`, `generation`), "That level is
  not open yet, or there is no next open level." (`locked`), "That date does not exist." (`date`), "The values must be
  whole numbers." (`not-whole`), "A turn or a zoom needs a step of one up or one down." (`step`), any other code
  `defaultRefusalText` "That action is not available now."; `rulePrefix` "action.rule." and `gamePrefix` "r02-g25."
  read off by `bareCode(_:)`; `refused(code:)`, `refusalText(code:)`; (5) a revealed hint → `state` with its text, no
  haptic, trigger "hint" (`hint(text:)`); previews, the grabbed ring, inspections, the view orbit and its reset and the
  Sound toggle plan nothing; `outcomeHold` 0.5 s and `speaks(_:at:lastOutcomeAt:)` ("A `state` or `rejection` within
  0.5 s of the last routed `outcome` is logged and felt, not spoken."); `gimbalValue(_:play:)` ("−15°", a true minus
  sign), `zoomValue(_:)` ("2.5×, setting 3 of 4"), `lockValue(_:)` ("c of K checkpoints locked, checkpoint k would
  pass" or "would not pass", or "every checkpoint locked"), `unlockValue(_:)`, `commitValue(_:)` ("would win", "would
  fail: <words>"), `availability(_:)`, `modeName(_:)`, `control(of:)` and `summaryText(core:)` of the data model ("a
  actions left. <Progress>. Committing now would win. (or: Committing now would fail: <failureDescription>.)
  Checkpoint k: i of n required stars inside their lenses. (with "Bright star s glares through lens l." per glare
  entry; or: Every checkpoint is locked.) Level n, band b.", the progress being `progressDescription` without its
  closing actions left, capitalised)) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsFeedbackPlanTests.swift` (every refusal
  code's sentence, bare and with both prefixes; a scripted session of turns, zooms, locks, unlocks, undos, redos and
  refusals; one failure of each of the five causes — aperture, edge and unfinished within a campaign budget, depth in
  practice mode (budget 24) where the campaign budget is short, glare on level 36 or 41; won runs in campaign, daily and
  practice; level and mode changes with and without the tutorial; glare clauses and the tail with every checkpoint
  locked; 200 seeded scripts (8 × 25, seed 2_556) compared with a restated plan; the outcome rule at 0.49 s and 0.5 s;
  the adjustables' values; the summary; equal inputs give equal plans); agent B; `--name host-2`
- [X] T-R02G2506-004 [P] [US2] [US3] [US4] Create — Verified 2026-11-29: 2026-11-29: host-3 exit=0 (.autonomy/migration/checks/R02-G25-06.host-3.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsLights.swift` (per
  contracts/api.md and the data model: "glow 0.7 playing, 1 won, 0.35 failed (stage `failed`, or `result` with a
  failure); won 1 once won, else 0; a shell 1 while `glowItems` lists its element (every drawn designated star inside
  the viewport, every held lens, every ray tube of a drawn pair, after a won commit every constellation line), else 0;
  a started fade finishes before turning back under Reduce Flashing; the first frame settles" — never the snapshot's
  `failure` prediction; `StarlightSurveyorsShellKey` `designatedStar(checkpoint:star:)`, `heldLens(_:)`,
  `rayTube(checkpoint:star:)`, `constellationLine(checkpoint:line:)`; linear easing over `normalDuration` 0.15 s,
  `reducedFlashDuration` 0.45 s, stepped by the frame clock's elapsed time as a plain Double; a frame whose time does
  not advance settles; new shells start at 0, vanished shells fade out and are dropped; `isSettled`,
  `maxHalfRangeCrossingsPerSecond`, `shortestHalfRangeChange`) and
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsSoundRecipe.swift`
  (`StarlightSurveyorsPartial`; `StarlightSurveyorsAudition` "q = ⌊4 · i / n⌋ (4 with every checkpoint locked); tone
  220 Hz × 2^(3 · q / 12); with the tone × 3/2 when the next checkpoint passes at the pose
  (`StarlightSurveyorsSolver.passes`; the report winning when every checkpoint is locked), with a partial 3 Hz above
  the tone when not", gain 0.04 each, 0.6 s linear decay, `quarters(inside:total:)`, `tone(quarters:)`, `passes(_:)`,
  `of(quarters:passes:)`, `of(play:)`; `StarlightSurveyorsSoundRecipe` "root 110 Hz × (1, 9/8, 5/4, 4/3) by the
  actions-left share; one partial per quarter of the checkpoints locked (⌊4c / K⌋ ≤ 4, at root × 5/4, 3/2, 2, 5/2,
  amplitude 0.6); a share partial at root × 3 with 0.6 × i / n when a checkpoint is next and i > 0; the octave
  (merged) and two swells per loop when won, halved amplitudes and gain when failed; ≤ 6 partials, gain ≤ 0.3 (0.2
  base), 4 … 16 s, a whole number of cycles per partial", root step by 4·left > 3·budget, 2·left > budget, 4·left >
  budget in integer comparisons, 16 s or 15 s for the 4/3 root; the residuals, the glare and the zoom do not enter);
  edit `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsSceneGeometry.swift`
  (`GlowItem` carries its `StarlightSurveyorsShellKey`, built in `glowItems` from `layout.drawn`'s `checkpoint` and
  `star`, the lens index and the line's index in `constellationLines(checkpoint:)`; public `glowKeys(_:)` in drawing
  order; `glow` and `glowPart` take optional shell levels scaling shell k's factor 1 − (k − 1) / shells; nil gives
  today's mesh bit for bit) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsLightsTests.swift` (a scripted win and
  adversarial flicker — a turn that takes a designated star in and out of the viewport and holds and releases a lens,
  made and undone every frame; a lock and unlock every frame; a failed commit undone and redone every frame; a level
  change every frame; each for 2 s — sampled every 1/60 s: at most 3 half-range crossings per second and every complete
  one-way fade over half the range ≥ 0.4 s under Reduce Flashing; shells appearing at 0 and vanishing by fading out;
  the glow 0.35 only on the play's failure; the crystallization at once with `reduceMotion || reduceFlashing`),
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsSoundRecipeTests.swift` (pure; equal
  inputs equal, each input changes the recipe; whole cycles; the 400 ambient recipes of the 100 levels (opening,
  certified plan applied before the commit, won, failed) valid for the shared player; a passing pose a fifth, a
  failing one a 3 Hz beat, never silence; `passes` equal to `StarlightSurveyorsSolver.passes`) and additions to
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsSceneGeometryTests.swift` (nil shell
  levels equal today's mesh; fractional levels scale the shell factor; `glowKeys` in drawing order and stable under a
  turn that reorders the drawn stars); agent C; `--name host-3`

## Phase 3: Wiring — presenter, scene, sound and panel

- [X] T-R02G2506-005 [US1] [US2] [US3] [US4] Create — Verified 2026-11-29: 2026-11-29: sim-27 exit=0 (.autonomy/migration/checks/R02-G25-06.sim-27.json; 66 tests incl. 12 accessibility tests); no fix to B's or C's files, so no host-4
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsSound.swift` (`StarlightSurveyorsSound`
  with `setWanted`, `setOnScreen`, `setActive`, `offer(_:)`, `audition(_:)` and `shouldPlay` over the
  `StarlightSurveyorsLoopPlaying` and `StarlightSurveyorsAuditionPlaying` seams (`AmbientLoopPlayer`,
  `StarlightSurveyorsAuditionVoice` over `SoundEffectPlayer`), playing exactly while the Sound choice is on, the
  controls are on screen and the scene is active; off makes no player and touches no audio session; a failed start
  leaves the game silent and the choice on; the loop rebuilt only on a recipe change); edit
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsPresenter.swift` (`feedback`
  (`ExperienceFeedback.shared` by default), `route(_:)` and a `feedbackLog` of `StarlightSurveyorsFeedbackEntry` (at
  most `feedbackLogLimit` 256) beside the tier log and the refusal log; an injectable `feedbackClock`
  (`CACurrentMediaTime` by default) applying `speaks` so an outcome held 0.5 s is never talked over; `lights` stepped
  per frame by the frame clock from the drawn snapshot; `reduceMotion || reduceFlashing` passed to
  `snapshot(time:reduceMotion:)` so the crystallization shows at once under either; `sound`, `setSound(on:)`,
  `controlsAppeared()`, `controlsDisappeared()`, `sceneActive(_:)`; an accepted turn, zoom, lock, unlock, undo or redo
  that leaves the play playing plays the audition when the sound is on, never a preview, a refusal or the commit;
  `summaryText`; `adjustGimbal(_:step:port:)` and `adjustZoom(step:port:)`, one send each through `send(_:_:port:)`;
  a revealed hint announced; a gesture's own explanation shown and logged, not announced; in `StarlightSurveyorsMirror`
  `refusalText(code:control:)` and `refusalMessage(code:control:)` forward to
  `StarlightSurveyorsFeedbackPlan.refusalText(code:)`, so the panel shows the sentence alone, and `lockedText`,
  `noNextText` and `dateText` are removed; a tier change or memory warning resets nothing),
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsInstrumentScene.swift` (`lights`;
  `u_won` = `lights.won` × `wonLight(won: true, limit:)` for the instrument and glow programs, the glow gain times
  `lights.glow`, the glow mesh built with `lights.shells` on a glow-only rebuild path (when a level crosses a 1/32
  step, the set of shells changes or the lights settle, at most once per drawn frame); `motion(reduceMotion:
  reducedMotion || reducedFlash)`, so `u_motion` is 0 under either; nil lights draw the snapshot's levels at once; the
  unlit fallback unchanged (no blaze or glow)) and
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsControls.swift` (a label and a value in
  words on every control of clarification Q2: one adjustable element per turnable gimbal ("Gimbal x", value "−15°",
  `gimbal-x`, `gimbal-y`, `gimbal-z`; increment and decrement send `gimbal.turn [axis, ±1]`) and one for the zoom
  ("Zoom", value "2.5×, setting 3 of 4", `zoom`; increment `zoom.step [1]`, decrement `[−1]`); the Turn and Zoom
  buttons with the gimbal's angle and the zoom value; Lock, Unlock, Commit, Undo, Redo, Next level, the Inspect buttons
  and Inspect: none, Reset view, the hint, Dismiss tutorial, the level and mode controls with values; Sound (`sound`,
  "on" or "off", off by default); the summary element ("Observatory", `summary`); the new identifiers in
  `identifierNames`; system text styles and colours; button rows wrapping into a column at accessibility sizes;
  `readableWidth` at most 520 points on iPad; never a segmented picker); update in place only the refusal-line
  assertions of `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsTeachingTests.swift`
  (`lockedLevelRefusedInWords` with the mirror's `refusalText(code:control:)`,
  `nextLevelOnTheLastOpenLevelRefusedInWords`, `impossibleDateRefusedInWords` and the
  `Teaching.refusalMessage(_:control:)` helper take "That level is not open yet, or there is no next open level." and
  "That date does not exist.") and, only if its still at `settledTime` does not settle `u_won` 1,
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsRenderTests.swift`
  (`aWonCommitCrystallizesTheConstellations` gains one settling still and a lights assertion, as feature 536's
  `aWonCommitPartsTheSlate`) (FR-R02G2506-009);
  `StarlightSurveyorsExperienceIdentityTests.refusalsAreNamedInWords`,
  `StarlightSurveyorsFallbackTests.reduceFlashingCapsTheGlow`, `reduceMotionKeepsTheFrameStill` and
  `StarlightSurveyorsGestureWiringTests` stay unchanged; lead (sound player, presenter, scene, controls, changed
  tests); agent D writes
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsAccessibilityTests.swift` (labels
  and non-empty values on every control; the adjustable gimbals and zoom, a refusal at gimbal y's ±85° or an end of
  the zoom list announced; level 1 won within its budget through the panel's controls with every step announced;
  recorded announcements and haptics equal the plan; the refusal sentences in the panel; Reduce Motion and Reduce
  Flashing frames at 0 and 1.3 s after any fade byte-identical; the sound state table; the same scripted session at
  level-0, level-1, level-2 and in the fallback gives equal feedback logs, sound decisions and fade bounds; a tier
  change or memory warning mid-fade or mid-crystallization resets nothing), given the presenter's exact texts;
  `--name sim-27`, then `--name host-4` after any fix to B's or C's files

## Phase 4: Regression, documentation and close

- [X] T-R02G2506-006 Docs: `docs/architecture/starlight-surveyors.md` (polish and accessibility), — Verified 2026-11-30: 2026-11-30: round02-host-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-06.round02-host-*.json)
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f` (the filters of the baselines; Starlight Surveyors in chunk 1)
- [X] T-R02G2506-007 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-30: 2026-11-30: rendering-27, rendering-26, experiences, host-full, app-unit exit=0 (.autonomy/migration/checks/R02-G25-06.{rendering-27,rendering-26,experiences,host-full,app-unit}.json)
  `--name host-full`, `--name app-unit` (`python3 scripts/release_check.py --only app-build-for-testing-ios27
  app-unit-ios27`, because `Package.swift` gains audio products for a product the app links)
- [X] T-R02G2506-008 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-30: 2026-11-30: reference-1 exit=0 (.autonomy/migration/checks/R02-G25-06.reference-1.json)
- [X] T-R02G2506-009 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-30: 2026-11-30: reference-2 exit=0 (.autonomy/migration/checks/R02-G25-06.reference-2.json)
- [X] T-R02G2506-010 Script tests, run alone as `python3 scripts/test_scripts.py` (`--name script-tests`) — Verified 2026-11-30: 2026-11-30: script-tests exit=0 (.autonomy/migration/checks/R02-G25-06.script-tests.json)
- [ ] T-R02G2506-011 {device} After ImplementationLock-100: sound, haptics and VoiceOver on D1, then D2 and D3 (D3
  stays on iPadOS 26.5) (SC-R02G2506-006)
- [X] T-R02G2506-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-30: 2026-11-30: converged in two rounds (round one appended T-013, round two appended nothing); README updated; seal and record follow
  README row (polish and accessibility) and gate list updated, round-two game-feature count 245 → 246

## Dependencies and parallel work

R02-G25-05 recorded → 001 → 002 (lead) → {003 (agent B), 004 (agent C)} → 005 (lead; agent D writes the
accessibility tests) → 006 … 010, 012; 011 stays open until device testing. Agents B and C may draft their files in
isolated copies before 001 but run no `swift test` during baselines. One writer per file: B owns
`StarlightSurveyorsFeedbackPlan.swift` and its tests; C `StarlightSurveyorsLights.swift`,
`StarlightSurveyorsSoundRecipe.swift`, `StarlightSurveyorsSceneGeometry.swift` and their tests; D
`StarlightSurveyorsAccessibilityTests.swift`; `Package.swift`, the sound player, presenter (with the mirror), scene,
controls, the teaching and render tests, docs and README stay with the lead. Parallel: 003 and 004 ([P]); 005's
accessibility tests are drafted alongside the presenter from its exact texts. No `{owner}` task. Not needed:
`catalog-search`, `packages` (no registration or catalog change); CI's round02 half b filter already includes
`StarlightSurveyors`.

Implementation strategy: MVP Stories 1 and 2 (the feedback plan, then lights and shell levels in the Core), then the
sound recipes, then the sound player, scene, presenter and panel with the accessibility tests, then regression and
close.

Coverage: FR-R02G2506-001 → 003, 005; FR-R02G2506-002 → 003, 005; FR-R02G2506-003 → 003, 005; FR-R02G2506-004 →
004, 005; FR-R02G2506-005 → 005; FR-R02G2506-006 → 004, 005; FR-R02G2506-007 → 004, 005; FR-R02G2506-008 → 003,
005; FR-R02G2506-009 → 002, 005 … 010; SC-R02G2506-001 → 003, 005; SC-R02G2506-002 → 003, 005; SC-R02G2506-003 →
004, 005; SC-R02G2506-004 → 004, 005; SC-R02G2506-005 → 005 … 010; SC-R02G2506-006 → 011.

## Phase 5: Convergence

- [X] T-R02G2506-013 List in `specs/546-starlight-surveyors-polish-and-accessiblity/contracts/api.md`, with their — Verified 2026-11-30: Verified 2026-11-30: contracts/api.md (with features 541–545's) lists every public name of Core and Core/Presentation (scripted comparison found no other); validate_docs PASS
  reason, the public names the implementation added beyond the contract (`StarlightSurveyorsSoundRecipe.stepRatios`,
  `quarterRatios` and `shareRatio`, modelled on feature 536's recipe) per plan: contract rule (partial)
