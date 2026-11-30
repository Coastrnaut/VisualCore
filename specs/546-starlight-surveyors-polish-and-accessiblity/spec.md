# Feature Specification: R02-G25-06 — Starlight Surveyors: polish and accessibility

**Feature Branch**: `546-starlight-surveyors-polish-and-accessiblity` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Draft

**Ledger gate**: R02-G25-06 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2506-###,
SC-R02G2506-###, T-R02G2506-###

**Input**: User description: the archived R02-G25-06 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Ship clear native overlays, accessibility, reduce-flashing, audio and haptics" for Starlight Surveyors (player
mechanic: "Rotate a 3D observatory until starlight aligns through viewports"), with the canonical overrides of ADR-0009
and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/546-starlight-surveyors-polish-and-accessiblity` (the archived spelling of the
  directory is kept); FR-R02G2506-###, SC-R02G2506-###, T-R02G2506-###.
- **Packaging (ADR-0009):** polish and accessibility live in the experience `r02-g25.starlight-surveyors` (a
  registered candidate since R02-G25-03) inside the one app; no app target, bundle identifier, XcodeGen scheme or store
  listing.
- **Superseded parts of the source prompt:** price ("$1.99–$4.99"), "no IAP", the Round 2 lock and the prior-round
  device prerequisites, "content count 82" (a milestone figure; the 100 certified levels of R02-G25-02 stand) and the
  paths `Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore` (the experience lives in
  `Packages/ExperiencesRound02/StarlightSurveyors`); entitlement is the shared purchase controller's, tier free; no
  advertising or tracking of any kind. **Device-only items:** sound, haptics and VoiceOver on D1/D2/D3, recorded as
  `{device}` items for after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F26 (input and accessibility contract, shared feedback route), the shared ambient loop
  player and one-shot sound player, and the kernel, content, adapter, renderer, gestures and teaching of
  R02-G25-01 … 05 in code.
- **Model:** feature 536 (Crystal Quarry's polish and accessibility, as built in `CrystalQuarryFeedbackPlan`,
  `CrystalQuarryLights`, `CrystalQuarrySoundRecipe` with `CrystalQuarryAudition`, and `CrystalQuarrySound`), adapted
  to gimbal turns and zoom steps (one action each), locks and unlocks of checkpoints (no action spent), the commit that
  ends the level, the next checkpoint's required stars inside their lenses, the checkpoints locked, the actions left
  and the depth, edge, aperture, glare and unfinished failures.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play Starlight Surveyors with VoiceOver (Priority: P1) 🎯

A blind or low-vision player can learn the level's state (the turnable gimbals and their angles, the zoom and its
place in the level's list, every star's kind, depth and place on the viewport, every lens with the stars it must hold
at which checkpoints, the next checkpoint's required stars inside or outside their lenses with their residuals, any
bright star glaring through a lens, the checkpoints locked and their poses, whether committing now would win and why
not, the actions left), turn gimbals, change the zoom, lock and unlock checkpoints, commit, undo and redo, ask for
hints, read failures, choose levels and modes, and hear every change and result, without seeing the instrument.
Gimbals are named "gimbal x", "gimbal y", "gimbal z", angles in degrees with a true minus sign, zooms as factors,
stars, lenses and checkpoints by number and every amount in words, so no colour, glow or shape needs to be seen.

**Why this priority**: an experience that cannot be played with VoiceOver is not shippable in the one app.

**Independent Test**: every native control has a label and value; each turnable gimbal and the zoom are adjustable;
every accepted turn, zoom, lock, unlock, undo, redo, refusal, win, failure and level change produces one announcement
through the shared route while VoiceOver runs.

**Acceptance Scenarios**:

1. **Given** VoiceOver runs, **When** the player turns a gimbal or changes the zoom, **Then** it is applied and one
   announcement names the new angle or zoom, the next checkpoint's required stars inside their lenses, the checkpoints
   locked, whether committing now would win and the actions left.
2. **Given** VoiceOver runs, **When** the player locks a checkpoint, **Then** one announcement names the checkpoint
   and the pose it was locked at, followed by the same progress.
3. **Given** a commit fails, **When** the level fails, **Then** the failure explanation of R02-G25-05 is announced as
   an outcome.
4. **Given** VoiceOver runs, **When** an action is refused, **Then** the refusal is announced in words and the panel
   shows the same sentence.
5. **Given** VoiceOver runs, **When** the player increments the adjustable element of gimbal y, **Then** one turn of
   gimbal y up is sent and, when accepted, announced like any turn.

### User Story 2 - Comfort settings are honoured (Priority: P1)

Players who choose Reduce Motion, Reduce Flashing, Larger Text or Increase Contrast get a still instrument, no
flashing, text that grows and stays readable, and controls that stay usable.

**Why this priority**: photosensitivity and motion sensitivity are safety concerns; the hero moment — geometric
constellations crystallizing into a radiant planetary instrument — is a bright, moving subject: stars that twinkle by
±15 %, sparkle, drifting stardust, a pulse running along the ray tubes, constellation lines that crystallize and blaze
on a win, lens rings that turn solid and glow when their star is held and glow shells that switch with every turn.

**Independent Test**: with Reduce Flashing, no eased element changes brightness more than three times a second and the
glow stays capped; with Reduce Motion, two frames of the same state at different times are identical; the panel lays
out at the largest accessibility text size without clipping the controls.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing, **When** the level is won or fails, **Then** every change of the glow, of the glow shells
   and of the won blaze is a fade of at least 0.4 s, not a flash (what the player's action changes — the stars'
   places, the lens rings dashed or solid, the ghost markers, the pips, the zoom dial, the gauges — appears with the
   action).
2. **Given** Reduce Flashing, **When** a turn is made and undone every frame (a designated star entering and leaving
   the viewport, a lens held and released), **Then** no glow shell crosses half its range more than 3 times per
   second.
3. **Given** Reduce Motion or Reduce Flashing, **When** two frames of the same state are drawn at different times
   (after any fade and any crystallization has finished), **Then** they are identical.

### User Story 3 - Gentle sound and haptics (Priority: P2)

Each accepted turn, zoom, lock, unlock, undo or redo gives a light selection haptic; a win a success haptic; a failure
a warning; a refused action an error haptic; all subject to the person's haptics switch. Each accepted change of the
pose or the locks plays a short tone made in code from how many of the next checkpoint's required stars lie inside
their lenses and whether that checkpoint would pass now (the audition), and an optional ambient sound, made in code
from the checkpoints locked, the next checkpoint's required stars inside their lenses, the actions left and the stage,
plays while the experience is on screen and the sound choice is on, and falls silent off screen.

**Why this priority**: feedback helps, but the game must work silently.

**Independent Test**: scripted actions produce the planned haptic kinds through a recording sink; the audition and
ambient recipes are pure functions of the state they are made from; sound plays only while wanted, on screen and
active.

### User Story 4 - The same experience at every quality tier (Priority: P2)

A player on a device the quality controller moves to a lower tier, or whose shader programs fail and fall back to the
unlit path, still gets every announcement, haptic, sound, panel control and comfort setting.

**Why this priority**: the one app runs on every supported device; accessibility may not depend on the GPU.

**Independent Test**: the same scripted session at level-0, level-1, level-2 and in the fallback yields equal feedback
logs, equal sound decisions and, under Reduce Flashing, the same fade bounds.

### Edge Cases

- **Many quick actions (rapid turns, zooms, undos and redos, a ring drag that sends several turns, a pinch that sends
  several zoom steps):** haptics and announcements obey the shared rate limits (a burst of announcements posts its
  newest; several records taken in at once plan the last one); an outcome is never lost.
- **A commit, which always ends the level:** only the outcome (win or failure) is announced and felt.
- **Undo out of a failed play:** the play returns to playing (the commit taken back) and is a `state` announcement
  with the progress.
- **Undo or redo of a won play:** refused (a won commit is final) and announced in words.
- **A redo that commits again:** announced and felt as the outcome it reaches (the same failure).
- **A refused change (a fixed gimbal, gimbal y at ±85°, no wider or narrower zoom, every checkpoint already locked,
  none locked, a step of 0, a value that is not whole, no action left, outside playing, a locked level, an impossible
  date):** announced in words; nothing changes.
- **Rare failures:** a required star behind the near depth (reachable within the campaign budget on 48 levels, within
  practice's 24 on all 100) and a bright star glaring through a lens (reachable only on levels 36 and 41) are announced
  by the same rule as every failure.
- **Previews (a held ring's ghost ring, the hollow previewed stars, a held pip or dial segment), the grabbed ring, an
  inspection, the view orbit and its reset:** not announced and not felt (the panel's preview and inspection lines and
  the adjustable controls speak their own values); previews play no audition.
- **A gesture that sends nothing** (a drag from empty space, a drag outside playing, a tap on the current zoom
  segment, a turn released with zero net steps): its explanation is shown in words as today, not announced.
- **Lock and unlock** (they spend nothing and change only the locked poses): announced and felt like a turn.
- **A pose where the next checkpoint would not pass, or every checkpoint locked with the alignment failing:** its
  audition is audibly different, never silence.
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
  Unlock, Commit, Undo, Redo, Next level, the Inspect buttons, Inspect: none, Reset view, the hint, tutorial, level and
  mode controls and Sound) MUST have an accessibility label and a value in words; a summary element MUST read the
  actions left, the progress in words, whether committing now would win (or the failure it would name), the next
  checkpoint's required stars inside their lenses (and any bright star glaring through a lens) and the level; and each
  turnable gimbal and the zoom MUST be adjustable with VoiceOver, increment and decrement sending one turn or one zoom
  step through the action port.
- **FR-R02G2506-002**: Every accepted turn, zoom, lock, unlock, undo and redo MUST be announced with what changed, the
  next checkpoint's required stars inside their lenses, the checkpoints locked, whether committing now would win and
  the actions left (kind `state`); wins (with the turns and zooms spent and the stars) and failures (with the failure
  explanation of R02-G25-05) as `outcome`; level and mode changes as `level`; refusals in words as `rejection`; a
  revealed hint as `state` with its text; through the shared route, with exact texts; the panel MUST show the same
  refusal sentence in place of its "That change was refused: …" line.
- **FR-R02G2506-003**: Haptics MUST map selection → accepted turn, zoom, lock, unlock, undo or redo, success → win,
  warning → failure, error → refused action, through the shared route and the person's switch; they never change
  state.
- **FR-R02G2506-004**: Reduce Flashing MUST cap the glow and turn every brightness change of the glow, of each glow
  shell (around designated stars, along held lenses, along ray tubes and along won constellation lines) and of the won
  blaze (`StarlightSurveyorsShaders.wonLight`, which also lights the held lenses and the rings' radiance) into fades of
  at least 0.4 s, with every periodic motion below 3 cycles per second; Reduce Motion and Reduce Flashing MUST keep the
  instrument still between actions (`u_motion` 0, holding the twinkle, the sparkle, the stardust and the ray pulse; the
  crystal fraction 1 at once under Reduce Motion); neither changes the state or its digest.
- **FR-R02G2506-005**: The panel MUST support Dynamic Type up to the largest accessibility size and Increase Contrast on
  iPhone and iPad, scrolling instead of clipping, wrapping button rows into a column at accessibility sizes and keeping
  at most 520 points of width on iPad.
- **FR-R02G2506-006**: An audition of each accepted change of the pose or the locks and an optional ambient sound MUST
  be synthesized in code, play only while wanted, on screen and active, and never touch audio when off.
- **FR-R02G2506-007**: Announcements, haptics, sound, the panel and the comfort behaviour MUST be identical at every
  host tier and in the unlit fallback; a tier change or memory warning MUST NOT reset an eased level, the crystal
  fraction, the feedback log or the sound state.
- **FR-R02G2506-008**: The presenter MUST keep a feedback log (each announcement's kind and text and each haptic's kind
  with its trigger), alongside the tier log and the refusal log, for tests and diagnostics; nothing leaves the device.
- **FR-R02G2506-009**: Existing tests pass except the assertions this feature deliberately changes (any test asserting
  the panel's "That change was refused: …" line or the mirror's lower-case refusal words, which become the refusal
  sentence, and any frame check of `u_won` 1 or of the glow on the first won frame, which then draws settling frames
  first because the won blaze fades in), updated in place and named in the tasks; no state, digest or snapshot schema
  change; new public names documented; the reference regression passes.

### Key Entities

- **Announcement plan**: kind and text for each state change, refusal or revealed hint.
- **Haptic plan**: kind for each outcome of an action.
- **Light levels**: the glow, each glow shell and the won blaze, eased by the frame clock's elapsed time.
- **Audition recipe**: partials (frequencies, gains, decay) derived from the next checkpoint's required stars inside
  their lenses and whether that checkpoint would pass now (or, with every checkpoint locked, whether committing now
  would win).
- **Ambient recipe**: partials (frequencies, gains, swell) derived from the checkpoints locked, the next checkpoint's
  required stars inside their lenses, the actions left and the stage.
- **Feedback log**: the announcements and haptics posted, in order, with their triggers.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2506-001**: 100 % of native controls expose a label and value; level 1 is won within its budget using only
  the operations VoiceOver performs on the panel's native controls, with every step announced.
- **SC-R02G2506-002**: For scripted sequences of turns, zooms, locks, unlocks, undos, redos, refusals of every listed
  code, wins and failures of each of the five causes (depth, edge, aperture, glare, unfinished), the recorded
  announcements and haptics equal the plan exactly (kinds and texts).
- **SC-R02G2506-003**: With Reduce Flashing, no eased element crosses half its brightness range more than 3 times per
  second over a scripted win and adversarial flicker, and every complete one-way fade of more than half the range takes
  at least 0.4 s; with Reduce Motion or Reduce Flashing, two frames of the same state at different times are identical.
- **SC-R02G2506-004**: The audition and ambient recipes are identical for equal inputs and differ when an input differs;
  every ambient recipe the catalog's 100 levels can reach at their opening, with their certified plan applied before
  the commit, and in the won and failed stages is a valid recipe of the shared player; sound plays exactly while
  wanted, on screen and active (state-table test).
- **SC-R02G2506-005**: The same scripted session at the three tiers and in the fallback yields equal feedback logs and
  sound decisions; existing tests pass unchanged except where this feature changes assertions on purpose; each new
  test runs under 10 s; the reference regression passes 7 of 7.
- **SC-R02G2506-006** {device}: after ImplementationLock-100, sound, haptics and VoiceOver are checked on D1/D2/D3.

## Assumptions

- The shared feedback route (R02-F26: `ExperienceFeedback`, `AnnouncementKind`, `HapticKind` and their planners), the
  ambient loop player and the one-shot sound player already exist and are reused, as Crystal Quarry's experience uses
  them since R02-G24-06; no new framework.
- The gestures (R02-G25-04) are built, and the teaching and progression (R02-G25-05) are built before this feature's
  implementation; their controls (`level.select`, `mode.campaign`, `mode.practice`, `mode.daily`,
  `tutorial.dismiss`), tutorial steps, hints, failure explanations and refusal codes (`r02-g25.locked`,
  `r02-g25.date`) are the ones this feature announces, as specified in feature 545 and its contract.
- Draft choices, each open to `/speckit-clarify` (see the checklist notes): a turn or zoom sent from an adjustable
  element is announced in full like any other; the crystallization (0.5 s after a won commit, already instant under
  Reduce Motion) shows at once under Reduce Flashing too, the blaze and glow then fading in; the audition is made from
  the next checkpoint's required stars inside their lenses and whether it would pass, and the ambient from the
  checkpoints locked, those stars, the actions left and the stage.
- A gesture's own explanation (one that sends nothing, or the refused step at the end of a ring drag) stays shown in
  words and logged by code as built at R02-G25-04 and is not announced; a send the engine refuses is announced.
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

- No saving of progress or of the sound choice to disk (R02-G25-07); no new levels, gestures or teaching beyond
  features 544 and 545; no new art, model or shader program (the existing code-drawn instrument, stars, lenses,
  constellations and glow are eased, not redrawn); no purchases, ads or tracking; no recorded audio; no system
  accessibility audits before device testing; no device run before ImplementationLock-100; no availability before
  X-R02-G25.
