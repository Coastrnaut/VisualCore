# Feature Specification: R02-G25-06 — Starlight Surveyors: polish and accessibility

**Feature Branch**: `546-starlight-surveyors-polish-and-accessiblity` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G25-06 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2506-###,
SC-R02G2506-###, T-R02G2506-###

**Input**: User description: the archived R02-G25-06 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Ship clear native overlays, accessibility, reduce-flashing, audio and haptics" for Starlight Surveyors (player
mechanic: "Rotate a 3D observatory until starlight aligns through viewports"), with the canonical overrides of ADR-0009
and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/546-starlight-surveyors-polish-and-accessiblity` (the archived spelling of the
  directory is kept); FR-R02G2506-###, SC-R02G2506-###, T-R02G2506-###.
- **Packaging (ADR-0009):** polish and accessibility live in the experience `r02-g25.starlight-surveyors` (a registered
  candidate since R02-G25-03) inside the one app; no app target, bundle identifier, XcodeGen scheme or store listing.
- **Superseded parts of the source prompt:** price ("$1.99–$4.99"), "no IAP", the Round 2 lock and the prior-round
  device prerequisites, "content count 82" (a milestone figure; the 100 certified levels of R02-G25-02 stand) and the
  paths `Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore` (the experience lives in
  `Packages/ExperiencesRound02/StarlightSurveyors`); entitlement is the shared purchase controller's, tier free; no
  advertising or tracking of any kind. **Device-only items:** sound, haptics and VoiceOver on D1/D2/D3, recorded as
  `{device}` items for after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F26 (input and accessibility contract, shared feedback route), the shared ambient loop
  player and one-shot sound player, and the kernel, content, adapter, renderer, gestures and teaching of R02-G25-01 … 05
  in code.
- **Model:** feature 536 (Crystal Quarry's polish and accessibility, as built in `CrystalQuarryFeedbackPlan`,
  `CrystalQuarryLights`, `CrystalQuarrySoundRecipe` with `CrystalQuarryAudition`, and `CrystalQuarrySound`), adapted to
  gimbal turns and zoom steps (one action each), locks and unlocks of checkpoints (no action spent), the commit that
  ends the level, the next checkpoint's required stars inside their lenses, the checkpoints locked, the actions left and
  the depth, edge, aperture, glare and unfinished failures.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
536's answers (Crystal Quarry, as built) where the games agree. Facts checked in committed code (read-only, 2026-11-29):

- **Shared facilities and the model (feature 536, as built):** the shared route `ExperienceFeedback`
  (VisualCoreExperienceHost); `AnnouncementKind` (`rejection`, `outcome`, `level`, `state`) and `HapticKind`
  (`selection`, `success`, `warning`, `error`) with `AnnouncementPlanner` (at most one announcement per 0.5 s; a burst
  is held as its newest and posted by `flush(now:)`; VoiceOver off posts and holds nothing) and the haptic planner (at
  most one per 0.05 s, extras dropped); `AmbientLoopRecipe` (48 kHz, `secondsRange` 4 … 16 s, 1 … 6 partials,
  `gainRange` 0 … 0.3) played by `AmbientLoopPlayer`, and `SoundEffectPlayer` for one-shot sounds, both in the ambient
  session category. Feature 536 built `CrystalQuarryFeedbackPlan` (first-match classification of the old and new core,
  `outcomeHold` 0.5 s, one refusal sentence per bare code with the engine's `action.rule.` and the game's prefix read
  off, `summaryText(core:cursor:)`, `CrystalQuarryFeedbackEntry`), `CrystalQuarryLights` (linear fades of 0.15 s, 0.45 s
  under Reduce Flashing, a started fade finishing before it may turn back; glow 0.7 playing, 1 won, 0.35 failed; one
  level per glow shell keyed by element; the glow mesh rebuilt when a level crosses a 1/32 step),
  `CrystalQuarrySoundRecipe` (audition 220 Hz × 2^(n / 12), gain 0.04, a fifth × 3/2 when the player can act or a
  partial 3 Hz above, 0.6 s linear decay; ambient root 110 Hz × (1, 9/8, 5/4, 4/3) by the actions left, quarter partials
  × (5/4, 3/2, 2, 5/2), base amplitude 0.6, gain 0.2, swell 1 or 2 cycles, equal frequencies merged, loop 16 s or 15 s)
  and `CrystalQuarrySound` (plays exactly while wanted, on screen and active); its tests use seed 2_546.
- **Kernel and adapter (features 541, 543, as built):** play records `turn`, `zoom`, `lock`, `unlock`, `commit`, `undo`,
  `redo` (plus `begin`, `dismissTutorial`, `pause`, `resume`, `showResult`); a turn or zoom spends 1 action, a lock,
  unlock or the commit none; refusals `r02-g25.action` (axis, range, zoom, lock, unlock, undo, redo), `budget` (turns
  and zooms only), `stage`, `stale`, `level`, `generation`, and the adapter's `not-whole` and `step`; undo works in
  playing and failed (it takes a failed commit back), redo only in playing, a won play is final; controls `gimbal.turn
  [0…2, −1…1]`, `zoom.step [−1…1]`, `checkpoint.lock`, `checkpoint.unlock`, `alignment.commit`, `play.undo`,
  `play.redo`, `level.next`; zoom lists are ascending, so `zoom.step [1]` zooms in; words `StarlightSurveyorsAxis.words`
  ("gimbal y"), `StarlightSurveyorsPose.degrees` ("−15°"), `zoomWords` ("2.5×"), `StarlightSurveyorsPose.words` ("x 30°,
  y −15°, z 0°, zoom 2.5×"), `progressDescription` ("gimbal x at 30°, gimbal y at −15°, zoom 2.5×; checkpoints locked 1
  of 3; actions left 4 of 11"), `pairDescription`, `lensDescription`, `failureDescription`; failures `depth`, `edge`,
  `aperture`, `glare`, `unfinished`; the report's `preview` holds the next checkpoint's pairs (`projected`, `edge`,
  `insideLens`) and glare entries, and `StarlightSurveyorsSolver.passes(_:checkpoint:pose:)` says whether it would pass;
  1 … 4 pairs per checkpoint, 1 … 4 checkpoints and budgets 8 … 19 in the catalog.
- **Presentation (features 543, 544, as built):**
  `StarlightSurveyorsExperienceCore.crystalFraction(time:reduceMotion:)`: 0 unless won; after a won commit smoothstep
  over `crystalSeconds` 0.5 s from `noteShown(time:)`; 1 at once under Reduce Motion. The scene passes `u_motion` =
  `motion(reduceMotion:)` (Reduce Motion only, not Reduce Flashing) to the twinkle (`twinkleRate` 0.5 /s, ±15 %),
  sparkle (`sparkleRate` 0.5 /s), stardust (`dustRate` 0.05 /s) and ray pulse (`pulseRate` 0.25 /s); `u_won` =
  `wonLight(won:limit:)` (0 or 1, 0.5 under Reduce Flashing, no easing), which with `u_crystal` blazes won constellation
  lines and held lenses toward glow by at most `blazeMax` 0.5, makes the rings radiate by `ringRadiance` 0.3 and raises
  the won constellations' glow; glow gain level-0 1.5, level-1 1.0, level-2 0, capped by `glowGainCap` 0.5 under Reduce
  Flashing; glow shells (`StarlightSurveyorsSceneGeometry.glowItems`) around every drawn designated star inside the
  viewport, along every held lens, along every ray tube of a drawn pair and, once won, along every constellation line,
  switching at once; a won commit also turns the constellation lines solid and faceted and the ray tubes from 70 % to
  100 % (geometry, at once); the unlit fallback draws no blaze or glow. The panel is a vertical `ScrollView` of Buttons
  ("Turn X -" … "Zoom +", "Lock", "Unlock", "Commit", …, each with a label and value) with a "That change was refused:
  …" line (`StarlightSurveyorsMirror.refusalMessage(code:control:)`) and the refusal log (64 entries); a gesture's own
  explanation (`explainedRefusalCode`) is shown in words and sends nothing. There is no announcement, haptic, sound,
  feedback log, summary element, adjustable element or sound choice today.
- **Feature 545 (adapter, hints, progress and tutorial committed as T-R02G2505-001 … 004; presenter and panel,
  T-R02G2505-005, being implemented):** controls `level.select [1…100]`, `mode.campaign`, `mode.practice`, `mode.daily
  [y, m, d]`, `tutorial.dismiss`; codes `r02-g25.locked` and `r02-g25.date` (panel words "that level is not open yet:
  win the level before it", "there is no next open level", "that date does not exist"); tutorial steps `aim`, `lock`,
  `commit`, `done`; hints at levels 1 … 3, "Hint" with value "none shown" or "level n of 3";
  `StarlightSurveyorsFailureExplanation` ("… Undo the last action or retry the level.");
  `StarlightSurveyorsProgress.actionsSpent(_:)` (turn and zoom records, undone ones included),
  `stars(actionsSpent:certified:)`, `certifiedActionCount`, `band`, `StarlightSurveyorsMode`; digest
  `"r02-g25.starlight-surveyors.v2"`, snapshot schema 2. Seed 2_546 is taken (`StarlightSurveyorsInvariantTests`,
  `StarlightSurveyorsSkyTests` and Crystal Quarry's tests); 2_556 appears nowhere in `Packages`.

- Q: What is announced, felt and heard, with which kind and text, including turns and zooms sent from the adjustable
  elements and refused gestures? → A: a pure plan of the old and new core (or a refusal code, or a hint's text), first
  match wins, as `CrystalQuarryFeedbackPlan`: (1) a level or mode change (`level.next`, `level.select`, `mode.*`, reset)
  → `level`, "Level n, band b, <campaign|practice|daily>." plus the tutorial step's text while shown, no haptic; (2) a
  new end (a commit, or a redo that commits again after an undo out of a failed play) → `outcome` only: a win "Every
  required star sits inside its lens and the constellations crystallize. Level won spending a turns and zooms, k of 3
  stars." ("1 turn or zoom"; practice without the stars; a by `StarlightSurveyorsProgress.actionsSpent(_:)`, k by
  `stars(actionsSpent:certified:)` against `certifiedActionCount`), haptic `success`; a failure feature 545's failure
  explanation (`failureExplanation?.text`, its advice alone when there is none), haptic `warning`; (3) accepted player
  records → `state`, haptic `selection`: "Gimbal y turned to −15°." (the new angle by `StarlightSurveyorsPose.degrees`),
  "Zoomed in to 2.5×, setting 3 of 4." or "Zoomed out to 2×, setting 2 of 4." (`zoomWords`, the place in the level's
  list), "Checkpoint k locked at x 30°, y −15°, z 0°, zoom 2.5×." (`StarlightSurveyorsPose.words` of the locked pose),
  "Checkpoint k unlocked.", "Undone.", "Redone." (an undo out of a failed play is a `state`; undo or redo of a won play
  is a refusal), each followed by the progress tail " i of n required stars inside their lenses at checkpoint k, c of K
  checkpoints locked, committing now would win, a actions left." ("… would fail" when the report fails; i counts the
  preview's pairs that pass — beyond the near depth, on the viewport and `insideLens` —; ", bright star s glaring
  through lens l" follows the count for each glare entry of the preview; with no checkpoint next (`report.preview`
  nil) "every checkpoint locked" replaces both the stars clause and "c of K checkpoints locked", the tail reading
  " every checkpoint locked, committing now would win, a actions left."; "1 action left" for one); several records in
  one change plan the last one; (4) a refusal →
  `rejection`, haptic `error`, one sentence the panel shows in place of its "That change was refused: …" line: "The
  level is over: undo a failed commit or go to the next level." (`stage`), "That cannot be done here (a fixed gimbal,
  gimbal y at its limit, no wider or narrower zoom, every checkpoint already locked, none locked), or there is nothing
  to undo or redo." (`action`, the mirror's words of R02-G25-04 capitalised with a full stop), "No actions are left:
  undo a turn or a zoom, or lock, unlock or commit, which spend nothing." (`budget`),
  "The play changed before the action arrived." (`stale`), "The next level could not be made." (`level`, `generation`),
  "That level is not open yet, or there is no next open level." (`locked`), "That date does not exist." (`date`), "The
  values must be whole numbers." (`not-whole`, which covers the gimbal, the step, the level and the date), "A turn or a
  zoom needs a step of one up or one down." (`step`), any other code "That action is not available now."; the trigger is
  the bare code, the engine's `action.rule.` prefix and the game's `r02-g25.` read off; (5) a revealed hint → `state`
  with its text, no haptic, trigger "hint". Open choice 1: a turn or zoom sent from an adjustable element goes through
  the action port like the buttons and is planned in full like any other — it spends an action and changes the stars
  inside their lenses and the actions left, which the element's value does not say — so the element speaks its new value
  and the announcement follows. A send the engine refuses (a button, an adjustable element or one step of a gesture) is
  announced and felt; a gesture's own explanation (a drag from empty space or outside playing, a tap on the current zoom
  segment, zero net steps, the step refused at the end of a ring drag, which the controller never sends) stays shown in
  words and logged as built at R02-G25-04, not announced and not felt. Never announced or felt: previews (the ghost
  ring, the hollow previewed stars, a held pip or dial segment), the grabbed ring, inspections, the view orbit and its
  reset, the tutorial's dismissal and the Sound toggle. Bursts follow the shared planners; in addition an `outcome` is
  never talked over: a `state` or `rejection` routed within 0.5 s of it is logged and felt but not spoken. The feedback
  log (`StarlightSurveyorsFeedbackEntry`: kind, text, haptic, trigger — the control, the bare code, "hint" or "level")
  records every plan routed, with VoiceOver on or off. Impact: FR-R02G2506-002, 003, 008; SC-R02G2506-001, 002.
- Q: Which VoiceOver elements, labels, values and adjustable controls does the panel have? → A: every native control
  keeps or gains a label and a value in words: each turnable gimbal is one adjustable element (label "Gimbal x", "Gimbal
  y" or "Gimbal z", value the angle, "−15°", identifiers `gimbal-x`, `gimbal-y`, `gimbal-z`; increment and decrement
  send `gimbal.turn [axis, ±1]`) and the zoom is one (label "Zoom", value "2.5×, setting 3 of 4", identifier `zoom`;
  increment sends `zoom.step [1]`, zoom in, decrement `[−1]`), each send planned as the first answer says (a refusal at
  gimbal y's ±85°, an end of the zoom list or with no action left is announced); the Turn and Zoom buttons stay for
  interface tests and switch users, the Turn buttons with the gimbal's angle as value and the Zoom buttons with the zoom
  value; Lock (value "c of K checkpoints locked, checkpoint k would pass" or "… would not pass", or "every checkpoint
  locked"), Unlock (value "c of K checkpoints locked"), Commit ("would win" or "would fail: <failureDescription>"), Undo
  and Redo ("available" or "not available"), Next level, the Inspect buttons and Inspect: none (the inspected target in
  words), Reset view, the hint ("none shown" or "level n of 3"), Dismiss tutorial, the level and mode controls of
  feature 545 and Sound ("on" or "off"). A summary element (label "Observatory", identifier `summary`) reads "a actions
  left. <progress>. Committing now would win. (or: Committing now would fail: <failureDescription>.) Checkpoint k: i of
  n required stars inside their lenses. (with "Bright star s glares through lens l." for each glare entry; or: Every
  checkpoint is locked.) Level n, band b." — the progress being `progressDescription` without its closing actions left,
  capitalised. Gimbals are named "gimbal x", angles in degrees with a true minus sign, zooms as factors, stars, lenses
  and checkpoints by number from 1 and amounts in words; no colour, glow or shape is needed. Impact: FR-R02G2506-001;
  SC-R02G2506-001.
- Q: What exactly do Reduce Motion and Reduce Flashing change (crystallization, blaze, glow, shells, twinkle, sparkle,
  stardust, pulse)? → A: `StarlightSurveyorsLights` as `CrystalQuarryLights`: eased levels for the glow (0.7 while
  playing, 1 once won, 0.35 once failed — the play's failure, never the report's prediction), the won level (1 once won,
  else 0) and one level per glow shell keyed by element (`StarlightSurveyorsShellKey`: designated star (checkpoint,
  star) of a drawn pair, held lens i, ray tube (checkpoint, star) of a drawn pair, won constellation line (checkpoint,
  j); target 1 while `glowItems` lists it, else 0; a new shell starts at 0, a vanished one fades out and is dropped).
  Each moves linearly toward its target by the frame clock's elapsed time: 0.15 s normally, 0.45 s under Reduce
  Flashing, where a fade that has started finishes before it may turn back; the first snapshot settles at once and a
  frame whose clock does not move forward settles. The scene draws the glow gain times the glow level, each shell's
  factor times its level (the glow mesh rebuilt when a level crosses a 1/32 step) and `u_won` = the won level ×
  `wonLight(won: true, limit:)` (so 1 or 0.5 at rest), which fades the blaze of the constellation lines and held lenses,
  the rings' radiance and the won glow together; the fallback keeps the same levels and logs. Open choice 2: under
  Reduce Flashing the crystallization shows at once like Reduce Motion (the presenter asks `crystalFraction` with Reduce
  Motion or Reduce Flashing, so f is 1 on the first won frame) and the blaze, the radiance and the won shells fade in
  over 0.45 s from that frame. Under Reduce Motion or Reduce Flashing `u_motion` is 0, holding the twinkle, the sparkle,
  the stardust and the ray pulse still; every periodic motion runs at most 0.5 cycles per second normally. What the
  player's action changes — the stars' places, the lens rings dashed or solid, the ghost markers, the pips, the zoom
  dial, the gauges and, at a win, the constellation lines turning solid and the ray tubes 70 % → 100 % (once, since a
  won play is final) — appears with the action, not faded. Measure: sampling every 1/60 s through a scripted win and
  adversarial flicker (a turn that takes a designated star in and out of the viewport and holds and releases a lens,
  made and undone every frame; a lock and unlock every frame; a failed commit undone and redone every frame; a level
  change every frame; each for 2 s), no eased element crosses half its range more than 3 times per second and every
  complete one-way fade of more than half the range takes at least 0.4 s under Reduce Flashing; two frames of one state
  at times 0 and 1.3 s after any fade are byte-identical under either setting. State and digest never see these levels.
  Impact: FR-R02G2506-004, 007; SC-R02G2506-003.
- Q: What does the sound play, from which inputs, at what level and when? → A: a Sound button in the panel, off by
  default, held by the presenter (presentation only; nothing saved before R02-G25-07). Open choice 3, audition
  (`StarlightSurveyorsAudition`): a pure function of (quarters q, passes): q = ⌊4 · i / n⌋ for the next checkpoint's
  required stars inside their lenses i of n (the pairs that pass, as the tail counts them), the tone 220 Hz × 2^(3 · q /
  12) (A3 up to A4 with every star inside); "passes" when `StarlightSurveyorsSolver.passes` holds for the next
  checkpoint at the pose (glare and the near depth included); with every checkpoint locked q is 4 and "passes" is the
  report winning; then the tone and its fifth (× 3/2), otherwise the tone and a partial 3 Hz above it, an audible beat,
  never silence; gain 0.04 each, 0.6 s with a linear decay, through `SoundEffectPlayer`; played once after each accepted
  turn, zoom, lock, unlock, undo or redo that leaves the play playing, a new one replacing the last; never for previews,
  refusals or the commit. Ambient (`StarlightSurveyorsSoundRecipe`): a pure function of the checkpoints locked c of K,
  the next checkpoint's stars inside i of n, the actions left of the budget and the stage: root 110 Hz × (1, 9/8, 5/4,
  4/3) by 4·left > 3·budget, 2·left > budget, 4·left > budget; one partial per reached quarter q = ⌊4c / K⌋ at the root
  × (5/4, 3/2, 2, 5/2)[q − 1], amplitude 0.6; a partial at the root × 3 with 0.6 × i / n when a checkpoint is next and i
  > 0; a won play adds the octave (merged with the root × 2 partial) and swells twice per loop; a failed play halves
  every amplitude and the gain 0.2; at most 6 partials (1 + 3 + 1 while a checkpoint is next, 1 + 4 with every
  checkpoint locked, the octave merged); the loop is the longest of 4 … 16 s at which every partial has whole cycles (16
  s, 15 s for the 4/3 root). The residuals, the glare and the zoom do not enter the ambient (the panel and the
  announcements say them; glare enters the audition through "passes"). The loop is rebuilt only on a level opening, an
  accepted change that alters the root step, the quarters, the share i / n or the stage, or the toggle turning on, never
  per frame. Sound plays exactly while the choice is on, the controls are on screen and the scene is active; off makes
  no player and touches no audio session; a failed start leaves the game silent and the choice on; the silent switch
  mutes it. Impact: FR-R02G2506-006, 007; SC-R02G2506-004.
- Q: What proves tier parity, text size and contrast, and which tests change? → A: the panel uses system text styles up
  to the largest accessibility size, wraps rather than truncates, uses system colours (Increase Contrast applies), wraps
  button rows into a column at accessibility sizes and keeps at most 520 points of width on iPad. New tests (host,
  deterministic, seed 2_556, explicit types and plain loops, each under 10 s asserted locally only):
  `StarlightSurveyorsFeedbackPlanTests` (every refusal code's sentence; a scripted session with turns, zooms, locks,
  unlocks, undo, redo, refusals and one failure of each of the five causes — aperture, edge and unfinished within a
  campaign budget, depth in practice mode (budget 24) where the campaign budget is short, glare on level 36 or 41 —; 200
  seeded scripts, 8 × 25, compared with a restated plan), `StarlightSurveyorsLightsTests` (the flash measure, shells,
  the crystallization at once), `StarlightSurveyorsSoundRecipeTests` (equal inputs equal, each input changes the recipe;
  400 ambient recipes — the 100 levels' opening, certified plan applied before the commit, won and failed stages — valid
  for the shared player) and `StarlightSurveyorsAccessibilityTests` (level 1 won through the panel's controls with every
  step announced; labels and values; the adjustable elements; the sound state table; the same scripted session at
  level-0, level-1, level-2 and in the fallback giving equal feedback logs, sound decisions and fade bounds; a tier
  change or memory warning mid-fade or mid-crystallization resets nothing). Changed in place and named in the tasks:
  `StarlightSurveyorsRenderTests.aWonCommitCrystallizesTheConstellations` (draws settling frames before checking `u_won`
  1 if its settled still does not already settle the blaze) and any test of feature 545 asserting the panel's "That
  change was refused: …" line (`StarlightSurveyorsTeachingTests`' three refusal tests and their `refusalMessage` helper;
  `StarlightSurveyorsExperienceIdentityTests.refusalsAreNamedInWords` checks only that the mirror's words differ and is
  expected unchanged); `StarlightSurveyorsFallbackTests.reduceFlashingCapsTheGlow` and `reduceMotionKeepsTheFrameStill`
  are expected unchanged (their plays are committed before the first frame or checked after settling); the gesture
  explanations of `StarlightSurveyorsGestureWiringTests` are unchanged; every other test passes unchanged; no state,
  digest or snapshot schema change; the reference regression passes 7 of 7. {device}: sound, haptics and VoiceOver on
  D1/D2/D3 after ImplementationLock-100. Impact: FR-R02G2506-005, 007, 009; SC-R02G2506-005, 006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play Starlight Surveyors with VoiceOver (Priority: P1) 🎯

A blind or low-vision player can learn the level's state (the turnable gimbals and their angles, the zoom and its place
in the level's list, every star's kind, depth and place on the viewport, every lens with the stars it must hold at which
checkpoints, the next checkpoint's required stars inside or outside their lenses with their residuals, any bright star
glaring through a lens, the checkpoints locked and their poses, whether committing now would win and why not, the
actions left), turn gimbals, change the zoom, lock and unlock checkpoints, commit, undo and redo, ask for hints, read
failures, choose levels and modes, and hear every change and result, without seeing the instrument. Gimbals are named
"gimbal x", "gimbal y", "gimbal z", angles in degrees with a true minus sign, zooms as factors, stars, lenses and
checkpoints by number and every amount in words, so no colour, glow or shape needs to be seen.

**Why this priority**: an experience that cannot be played with VoiceOver is not shippable in the one app.

**Independent Test**: every native control has a label and value; a summary element reads the whole state; each turnable
gimbal and the zoom are adjustable; every accepted turn, zoom, lock, unlock, undo, redo, refusal, win, failure and level
change produces one announcement through the shared route while VoiceOver runs.

**Acceptance Scenarios**:

1. **Given** VoiceOver runs, **When** the player turns a gimbal or changes the zoom, **Then** it is applied and one
   announcement names the new angle or zoom, the next checkpoint's required stars inside their lenses, the checkpoints
   locked, whether committing now would win and the actions left ("Gimbal y turned to −15°. 2 of 3 required stars inside
   their lenses at checkpoint 1, 0 of 2 checkpoints locked, committing now would fail, 7 actions left.").
2. **Given** VoiceOver runs, **When** the player locks a checkpoint, **Then** one announcement names the checkpoint and
   the pose it was locked at, followed by the same progress.
3. **Given** a commit fails, **When** the level fails, **Then** the failure explanation of R02-G25-05 is announced as an
   outcome.
4. **Given** VoiceOver runs, **When** an action is refused, **Then** the refusal sentence is announced and the panel
   shows the same sentence.
5. **Given** VoiceOver runs, **When** the player increments the adjustable element of gimbal y, **Then** one turn of
   gimbal y up is sent, the element speaks its new angle and, when accepted, the turn is announced like any turn.

### User Story 2 - Comfort settings are honoured (Priority: P1)

Players who choose Reduce Motion, Reduce Flashing, Larger Text or Increase Contrast get a still instrument, no flashing,
text that grows and stays readable, and controls that stay usable.

**Why this priority**: photosensitivity and motion sensitivity are safety concerns; the hero moment — geometric
constellations crystallizing into a radiant planetary instrument — is a bright, moving subject: stars that twinkle by
±15 %, sparkle, drifting stardust, a pulse running along the ray tubes, constellation lines that crystallize and blaze
on a win, lens rings that turn solid and glow when their star is held and glow shells that switch with every turn.

**Independent Test**: with Reduce Flashing, no eased element changes brightness more than three times a second and the
glow stays capped; with Reduce Motion or Reduce Flashing, two frames of the same state at different times are identical;
the panel lays out at the largest accessibility text size without clipping the controls.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing, **When** the level is won or fails, **Then** the crystallization shows at once and every
   change of the glow, of the glow shells and of the won blaze is a fade of 0.45 s, not a flash (what the player's
   action changes — the stars' places, the lens rings dashed or solid, the ghost markers, the pips, the zoom dial, the
   gauges and, at a win, the solid constellation lines and the ray tubes at 100 % — appears with the action).
2. **Given** Reduce Flashing, **When** a turn is made and undone every frame (a designated star entering and leaving the
   viewport, a lens held and released), **Then** no glow shell crosses half its range more than 3 times per second.
3. **Given** Reduce Motion or Reduce Flashing, **When** two frames of the same state are drawn at different times (after
   any fade and any crystallization has finished), **Then** they are identical.

### User Story 3 - Gentle sound and haptics (Priority: P2)

Each accepted turn, zoom, lock, unlock, undo or redo gives a light selection haptic; a win a success haptic; a failure a
warning; a refused action an error haptic; all subject to the person's haptics switch. With the Sound choice on (off by
default), each accepted turn, zoom, lock, unlock, undo or redo that leaves the play playing plays a short tone made in
code from the share of the next checkpoint's required stars inside their lenses and whether that checkpoint would pass
now (the audition), and an ambient sound, made in code from the checkpoints locked, the next checkpoint's required stars
inside their lenses, the actions left and the stage, plays while the experience is on screen and active, and falls
silent off screen.

**Why this priority**: feedback helps, but the game must work silently.

**Independent Test**: scripted actions produce the planned haptic kinds through a recording sink; the audition and
ambient recipes are pure functions of the state they are made from; sound plays only while wanted, on screen and active.

### User Story 4 - The same experience at every quality tier (Priority: P2)

A player on a device the quality controller moves to a lower tier, or whose shader programs fail and fall back to the
unlit path, still gets every announcement, haptic, sound, panel control and comfort setting.

**Why this priority**: the one app runs on every supported device; accessibility may not depend on the GPU.

**Independent Test**: the same scripted session at level-0, level-1, level-2 and in the fallback yields equal feedback
logs, equal sound decisions and, under Reduce Flashing, the same fade bounds.

### Edge Cases

- **Many quick actions (rapid turns, zooms, undos and redos, a ring drag that sends several turns, a pinch that sends
  several zoom steps):** haptics and announcements obey the shared rate limits (a burst of announcements posts its
  newest; several records taken in at once plan the last one); an outcome is never lost: a `state` or `rejection` within
  0.5 s of it is logged and felt but not spoken.
- **A commit, which always ends the level:** only the outcome (win or failure) is announced and felt; it plays no
  audition.
- **Undo out of a failed play:** the play returns to playing (the commit taken back) and is a `state` announcement
  ("Undone.") with the progress.
- **Undo or redo of a won play:** refused `r02-g25.stage` (a won commit is final) and announced in words.
- **A redo that commits again:** announced and felt as the outcome it reaches (the same failure).
- **A refused change (a fixed gimbal, gimbal y at ±85°, no wider or narrower zoom, every checkpoint already locked, none
  locked, nothing to undo or redo, a step of 0, a value that is not whole, no action left, outside playing, a locked
  level, an impossible date):** announced in its sentence; the panel shows the same sentence; nothing changes.
- **A turn or zoom from an adjustable element:** sent like a button press; the element speaks its new value and the
  accepted change is announced in full; a refused one is announced as a refusal.
- **Rare failures:** a required star behind the near depth (reachable within the campaign budget on 48 levels, within
  practice's 24 on all 100) and a bright star glaring through a lens (reachable only on levels 36 and 41) are announced
  by the same rule as every failure.
- **Previews (a held ring's ghost ring, the hollow previewed stars, a held pip or dial segment), the grabbed ring, an
  inspection, the view orbit and its reset, the tutorial's dismissal and the Sound toggle:** not announced and not felt
  (the panel's preview and inspection lines and the adjustable controls speak their own values); previews play no
  audition.
- **A gesture that sends nothing** (a drag from empty space, a drag outside playing, a tap on the current zoom segment,
  a turn released with zero net steps, the step refused at the end of a ring drag): its explanation is shown in words
  and logged as today, not announced and not felt; a step the engine refuses is announced.
- **Lock and unlock** (they spend nothing and change only the locked poses): announced and felt like a turn, with an
  audition.
- **A pose where the next checkpoint would not pass (a glare included), or every checkpoint locked with the alignment
  failing:** its audition beats audibly, never silence.
- **VoiceOver off:** no announcement is made; haptics still follow the switch; the feedback log still records every
  plan.
- **Audio session unavailable or interrupted:** no sound starts or it stops; the game is unaffected and the sound choice
  stays on.
- **Sound choice off:** no player is made and no audio session is touched.
- **Largest text on the smallest iPhone:** the panel scrolls rather than clipping controls.
- **Tier change or memory warning mid-fade or mid-crystallization:** the fade and the crystallization continue from
  their current level; nothing is announced.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2506-001**: Every native control (Turn X, Y and Z − and + of the turnable gimbals, Zoom − and +, Lock,
  Unlock, Commit, Undo, Redo, Next level, the Inspect buttons, Inspect: none, Reset view, the hint, Dismiss tutorial,
  level and mode controls and Sound) MUST have an accessibility label and a value in words (values as clarified); a
  summary element ("Observatory") MUST read the actions left, the progress in words, whether committing now would win
  (or the failure it would name), the next checkpoint's required stars inside their lenses (and any bright star glaring
  through a lens) or that every checkpoint is locked, and the level and band; and each turnable gimbal ("Gimbal x",
  value its angle) and the zoom ("Zoom", value the factor and its setting) MUST be adjustable with VoiceOver, increment
  and decrement sending one turn or one zoom step through the action port, planned like any other send.
- **FR-R02G2506-002**: Every accepted turn, zoom, lock, unlock, undo and redo MUST be announced with what changed, the
  next checkpoint's required stars inside their lenses (and any glare), the checkpoints locked, whether committing now
  would win and the actions left (kind `state`, the texts of clarification Q1); wins (with the turns and zooms spent
  and, outside practice, the stars) and failures (with the failure explanation of R02-G25-05) as `outcome`; level and
  mode changes as `level` (with the tutorial step while shown); refusals the engine returns, from any control or gesture
  step, as one sentence per reason code as `rejection`; a revealed hint as `state` with its text; through the shared
  route, with exact texts; an outcome is never talked over (0.5 s); the panel MUST show the same refusal sentence in
  place of its "That change was refused: …" line. A gesture's own explanation (one that sends nothing) MUST stay shown
  in words and logged, not announced.
- **FR-R02G2506-003**: Haptics MUST map selection → accepted turn, zoom, lock, unlock, undo or redo, success → win,
  warning → failure, error → refused action, none → level change, hint, preview, gesture explanation and presentation
  change, through the shared route and the person's switch; they never change state.
- **FR-R02G2506-004**: Reduce Flashing MUST cap the glow (0.5) and turn every brightness change of the glow (0.7
  playing, 1 won, 0.35 failed), of each glow shell (around designated stars, along held lenses, along ray tubes and
  along won constellation lines, keyed by element) and of the won blaze (`StarlightSurveyorsShaders.wonLight` times the
  eased won level, which also lights the held lenses and the rings' radiance) into linear fades of 0.45 s (0.15 s
  normally) that finish before they may turn back, with every periodic motion below 3 cycles per second; Reduce Motion
  and Reduce Flashing MUST keep the instrument still between actions (`u_motion` 0 under either, holding the twinkle,
  the sparkle, the stardust and the ray pulse; the crystal fraction 1 at once under either); neither changes the state
  or its digest.
- **FR-R02G2506-005**: The panel MUST support Dynamic Type up to the largest accessibility size and Increase Contrast on
  iPhone and iPad with system text styles and colours, scrolling instead of clipping, wrapping button rows into a column
  at accessibility sizes and keeping at most 520 points of width on iPad.
- **FR-R02G2506-006**: An audition after each accepted turn, zoom, lock, unlock, undo or redo that leaves the play
  playing and an ambient sound, both synthesized in code from the inputs of clarification Q4, MUST play only while the
  Sound choice (off by default) is on, the experience is on screen and the scene is active, and never touch audio when
  off.
- **FR-R02G2506-007**: Announcements, haptics, sound, the panel and the comfort behaviour MUST be identical at every
  host tier and in the unlit fallback; a tier change or memory warning MUST NOT reset an eased level, the crystal
  fraction, the feedback log or the sound state.
- **FR-R02G2506-008**: The presenter MUST keep a feedback log (each routed plan's announcement kind and text, haptic
  kind and trigger, with VoiceOver on or off), alongside the tier log and the refusal log, for tests and diagnostics;
  nothing leaves the device.
- **FR-R02G2506-009**: Existing tests pass except the assertions this feature deliberately changes
  (`StarlightSurveyorsRenderTests.aWonCommitCrystallizesTheConstellations` and any other frame check of `u_won` 1 or of
  the glow on the first won frame, which then draws settling frames first because the won blaze fades in, and any test
  of feature 545 asserting the panel's "That change was refused: …" line, which becomes the refusal sentence), updated
  in place and named in the tasks; no state, digest or snapshot schema change; new public names documented; the
  reference regression passes.

### Key Entities

- **Announcement plan**: kind, text and trigger for each state change, refusal or revealed hint, a pure function of the
  old and new core (or the reason code, or the hint's text).
- **Haptic plan**: kind for each outcome of an action.
- **Summary**: the words of the summary element, a pure function of the core.
- **Light levels**: the glow, each glow shell (keyed by its designated star, held lens, ray tube or won constellation
  line) and the won blaze, eased by the frame clock's elapsed time.
- **Audition recipe**: two partials (the tone and its fifth, or the tone and a partial 3 Hz above), gain 0.04, 0.6 s
  decay, derived from the share of the next checkpoint's required stars inside their lenses and whether that checkpoint
  would pass now (or, with every checkpoint locked, whether committing now would win).
- **Ambient recipe**: partials (frequencies, gains, swell) derived from the checkpoints locked, the next checkpoint's
  required stars inside their lenses, the actions left and the stage.
- **Sound choice**: on or off, off by default, presentation state of the presenter.
- **Feedback log**: the plans routed (kind, text, haptic, trigger), in order.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2506-001**: 100 % of native controls expose a label and value; level 1 is won within its budget using only
  the operations VoiceOver performs on the panel's native controls (the adjustable elements and buttons), with every
  step announced.
- **SC-R02G2506-002**: For scripted sequences of turns, zooms, locks, unlocks, undos, redos, refusals of every listed
  code, wins and failures of each of the five causes (depth, edge, aperture, glare, unfinished), and 200 seeded scripts
  (seed 2_556), the recorded announcements and haptics equal the plan exactly (kinds and texts).
- **SC-R02G2506-003**: With Reduce Flashing, sampling every 1/60 s, no eased element crosses half its brightness range
  more than 3 times per second over a scripted win and adversarial flicker, and every complete one-way fade of more than
  half the range takes at least 0.4 s; with Reduce Motion or Reduce Flashing, two frames of the same state at 0 and 1.3
  s after any fade are identical.
- **SC-R02G2506-004**: The audition and ambient recipes are identical for equal inputs and differ when an input differs;
  the 400 ambient recipes the catalog's 100 levels reach at their opening, with their certified plan applied before the
  commit, and in the won and failed stages are valid recipes of the shared player; sound plays exactly while wanted, on
  screen and active (state-table test).
- **SC-R02G2506-005**: The same scripted session at the three tiers and in the fallback yields equal feedback logs and
  sound decisions; existing tests pass unchanged except where this feature changes assertions on purpose; each new test
  runs under 10 s (asserted locally only); the reference regression passes 7 of 7.
- **SC-R02G2506-006** {device}: after ImplementationLock-100, sound, haptics and VoiceOver are checked on D1/D2/D3.

## Assumptions

- The shared feedback route (R02-F26: `ExperienceFeedback`, `AnnouncementKind`, `HapticKind` and their planners), the
  ambient loop player and the one-shot sound player already exist and are reused, as Crystal Quarry's experience uses
  them since R02-G24-06; no new framework.
- The gestures (R02-G25-04) are built, and the teaching and progression (R02-G25-05) are built before this feature's
  implementation; their controls (`level.select`, `mode.campaign`, `mode.practice`, `mode.daily`, `tutorial.dismiss`),
  tutorial steps, hints, failure explanations and refusal codes (`r02-g25.locked`, `r02-g25.date`) are the ones this
  feature announces, as specified in feature 545 and its contract.
- Settled in clarification (the draft's three open choices): a turn or zoom sent from an adjustable element is announced
  in full like any other (Q1); the crystallization shows at once under Reduce Flashing too, the blaze, radiance and won
  shells then fading in over 0.45 s (Q3); the audition is made from the share of the next checkpoint's required stars
  inside their lenses and whether it would pass (glare included), and the ambient from the checkpoints locked, those
  stars, the actions left and the stage, without the residuals or the zoom (Q4).
- A gesture's own explanation (one that sends nothing, or the refused step at the end of a ring drag) stays shown in
  words and logged by code as built at R02-G25-04 and is not announced or felt; a send the engine refuses is announced
  and felt.
- Real-hardware observation of sound, haptics and VoiceOver happens in D1–D3 after ImplementationLock-100.
- All text is original; no third-party, recorded or purchased sounds or images; the sound is synthesized in code.
- Schema migration: none; this feature adds no stored state (snapshot schema 2 and digest domain v2 of R02-G25-05 are
  unchanged); the sound choice is presentation state (saving it is R02-G25-07). Observability: the feedback log,
  alongside the tier log and the refusal log.
- Error handling: a refused action changes nothing and is explained in words; an unavailable audio session leaves the
  game silent and playable; a failed shader program keeps every feedback path (the fallback).
- Copyright and originality: the design is the project's own archived design; the code and texts are original.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Clear native overlays | FR-R02G2506-001, 005 |
| Accessibility (gimbals, angles, zooms, stars, lenses, checkpoints and amounts in words) | FR-R02G2506-001, 002, 005 |
| Reduce flashing (and reduce motion) | FR-R02G2506-004 |
| Audio (audition and ambient sound) | FR-R02G2506-006 |
| Haptics | FR-R02G2506-003 |
| Tier-safe presentation | FR-R02G2506-007 |
| Observability | FR-R02G2506-008 |
| Deterministic tests | SC-R02G2506-002 … 005 |
| No Stage One breakage | FR-R02G2506-009 |

## Negative Requirements / Excluded scope

- No saving of progress or of the sound choice to disk (R02-G25-07); no new levels, gestures or teaching beyond features
  544 and 545; no new art, model or shader program (the existing code-drawn instrument, stars, lenses, constellations
  and glow are eased, not redrawn); no purchases, ads or tracking; no recorded audio; no system accessibility audits
  before device testing; no device run before ImplementationLock-100; no availability before X-R02-G25.
