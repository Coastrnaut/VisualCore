# Feature Specification: R02-G22-06 — Mycelium Architect: polish and accessibility

**Feature Branch**: `516-mycelium-architect-polish-and-accessiblity` (spec directory only; work on `main`)

**Created**: 2026-11-27

**Status**: Clarified

**Ledger gate**: R02-G22-06 (migration ledger, game feature of experience R02-G22) · ID namespace FR-R02G2206-###,
SC-R02G2206-###, T-R02G2206-###

**Input**: User description: the archived R02-G22-06 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Ship clear native overlays, accessibility, reduce-flashing, audio and haptics" for Mycelium Architect, with the
canonical overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/516-mycelium-architect-polish-and-accessiblity` (the archived spelling of the
  directory is kept); FR-R02G2206-###, SC-R02G2206-###, T-R02G2206-###.
- **Packaging (ADR-0009):** polish and accessibility live in the experience `r02-g22.mycelium-architect` (a registered
  candidate since R02-G22-03) inside the one app; no app target, bundle identifier, XcodeGen scheme or store listing.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock, "content count 84" (the 100 certified
  levels of R02-G22-02 stand) and the paths `Apps/MyceliumArchitect` and `Packages/GameModules/MyceliumArchitectCore`
  (the experience lives in `Packages/ExperiencesRound02/MyceliumArchitect`); entitlement is the shared purchase
  controller's, tier free. **Device-only items:** sound, haptics and VoiceOver on D1/D2/D3, recorded as `{device}` items
  for after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F26 (input and accessibility contract, shared feedback route), the shared ambient loop
  player and one-shot sound player, and the kernel, content, adapter, renderer, gestures and teaching of
  R02-G22-01 … 05 in code.
- **Model:** feature 506 (Binary Gardens' polish and accessibility), adapted to placements on sites, seeds from the
  root, the growth run pulse by pulse, the terminals reached, the branch weight against its limit and the toxic,
  starved, unreached and overweight failures.

## Clarifications

### Session 2026-11-27

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
506's answers where the games agree. Facts checked in committed code (read-only, 2026-11-27):

- **Shared facilities:** the shared route `ExperienceFeedback` (VisualCoreExperienceHost: `haptic(_:)`,
  `announce(_:kind:)`, `flush()`), `AnnouncementKind` (`rejection`, `outcome`, `level`, `state`) and `HapticKind`
  (`selection`, `success`, `warning`, `error`) whose announcement planner posts at most one announcement per 0.5 s and
  merges a burst to its newest; `AmbientLoopPlayer` (ambient session category, no input) playing one fixed
  `AmbientLoopRecipe` (48 kHz, 4 … 16 s, 1 … 6 partials, gain 0 … 0.3); `SoundEffectPlayer` (at most 4 voices) for
  one-shot sounds. Feature 506 uses exactly these (`BinaryGardensFeedbackPlan`, `BinaryGardensLights`,
  `BinaryGardensSoundRecipe`, `BinaryGardensSound`).
- **Kernel, adapter and teaching (features 511 … 515):** the adapter declares `cell.nutrient`, `cell.blocker`,
  `cell.clear [column, row]`, `root.seed`, `root.unseed [direction]` (each spends 1 action), `growth.run` (spends none
  and always ends the level), `play.undo`, `play.redo` (undo in playing and failed plays; a won run is final),
  `level.next`, `growth.show [pulse]` (presentation), and feature 515's `level.select`, `mode.daily`, `mode.practice`,
  `mode.campaign`, `tutorial.dismiss`; refusal codes `r02-g22.action`, `budget`, `stage`, `stale`, `level`,
  `generation`, `locked`, `date`, `not-whole`, `pulse`, reported as `action.rule.<code>`. The level gives words:
  `cellDescription`, `terminalDescription`, `failureDescription`, `progressDescription` ("branch weight 41 of 48,
  budget 60; 2 of 3 terminals reached; running now would win | would fail: …; 4 actions left"); a report has
  `terminalsReached`, `totalWeight`, `failure`; directions have compass names. Feature 515 gives the failure
  explanation, hints, tutorial text, progress and stars.
- **Presenter, panel and scene (features 513 … 515):** the presenter takes `reduceMotion` and `reduceFlashing` at
  creation; `u_motion` = `motion(reduceMotion:)` stills the vein pulses (0.5 cycles per second), toxin ripples (0.25),
  fuzz sway (0.5) and drifting spores (0.1 loops per second) under Reduce Motion only; `u_won` is 0 or 1 from
  `snapshot.isWon` (no easing); the glow gain is `glowGain(for:)` (level-0 1.5, level-1 1.0, level-2 0) capped by
  `u_glowLimit` = `glowLimit(reduceFlashing:)` (0.5 under Reduce Flashing); the glow shells (the root, each open
  terminal, each bloom of a consumed nutrient at the shown pulse) switch at once when the shown pulse changes. The
  panel is a vertical `ScrollView` with buttons for the cursor's column and row, the direction, the placements, seed,
  unseed, the pulse, run, undo, redo, next level, feature 514's tools and view controls and feature 515's teaching and
  progression controls; a refusal shows as "That change was refused: …" with lower-case words from
  `MyceliumArchitectMirror.refusalText(code:)`. There is no announcement, haptic, sound, feedback log or sound choice
  in the experience today.

- Q: What exactly is announced, and with which kind? → A: after an accepted action (`state`), the change then the
  progress: "Nutrient placed at (c, r)." / "Blocker placed at (c, r)." / "Cleared (c, r)." / "Filament seeded to the
  <direction>." / "Filament to the <direction> removed."; undo and redo "Undone." / "Redone."; each followed by " t of
  n terminals reached, running now would win (or fail), a actions left." ("1 action left" singular; cells in the level's
  words, directions by compass name, t the play's report of the current arrangement's terminals reached); a win
  (`outcome`): "Every terminal reached within the limits. Level won spending a actions, k of 3 stars." (without the
  stars in practice; a and k by feature 515's rules); a failure (`outcome`): the failure explanation of feature 515; a
  level or mode change (`level`): "Level n, band b, <campaign|practice|daily>." with the tutorial instruction when
  shown; a refusal (`rejection`) as one sentence: the presenter's refusal words with the first letter capitalised and a
  full stop ("That level is not open yet.", "No actions are left: run the growth or undo a change.", any unknown code
  "That action is not available now."), the engine's `action.rule.` prefix read as the bare code; the panel shows the
  same sentence in place of today's "That change was refused: …" line. A revealed hint is announced (`state`) with its
  text. Moving the cursor or direction, previews, the shown pulse, an inspection, the view, choosing a tool,
  dismissing the tutorial and the Sound toggle are not announced (the controls speak their own values). Texts are a
  pure function of the old and new core (and the refusal code), so tests compare them exactly. Impact:
  FR-R02G2206-002; SC-R02G2206-002.
- Q: Which haptics play, how are bursts handled, and how do fades and stillness work under Reduce Flashing at every
  tier? → A: haptics: `selection` for an accepted placement, clear, seed, unseed, undo or redo; `success` for a won
  run; `warning` for a failed run; `error` for a refusal; nothing else (the run plays only its outcome; the shared
  planners' intervals apply). Fades as feature 506: the presenter keeps eased light levels for the glow (0.7 while
  playing, 1 once won, 0.35 once failed; a failure counts only once the run has failed, never the report's predicted
  failure), the won look (1 once won, else 0) and each glow shell (its target the factor the scene draws today: 1 when
  its element glows at the shown pulse or the level is won, else 0), each easing toward its target by the frame clock's
  elapsed time between drawn frames (0.15 s normally, 0.45 s under Reduce Flashing, linear; under Reduce Flashing a fade
  that has started finishes before it may turn back); the scene draws the eased levels (the glow gain times the glow
  level, each shell's factor its eased level — the factor is vertex data, so the glow mesh is rebuilt when a level
  crosses a 1/32 step —, `u_won` the won level, and in the fallback the not-won and won colours blended by the won
  level, rebuilt when it moves by a tenth or more); the state and digest never see them. Placements, seeds, the grown
  veins up to the shown pulse, blooms, caps and gauges change only with the player's actions and the shown pulse and are
  not faded. The vein pulses, toxin ripples, fuzz and spores move at under 1 cycle per second normally; under Reduce
  Motion or Reduce Flashing their time is held at 0, so the board is still between actions. Measure: sampling the drawn
  levels every 1/60 s through a scripted win and adversarial flicker (a placement undone and redone every frame, a
  failed run undone and redone every frame, the shown pulse stepped back and forth every frame, level changes), no
  eased element crosses half its range more than 3 times per second, and every complete one-way fade of more than half
  the range takes at least 0.4 s under Reduce Flashing. Every tier (level-0, level-1, level-2) and the unlit fallback
  give the same announcements, haptics, sound, panel and comfort behaviour; at level-2 (no glow shells) and in the
  fallback the eased won level still drives the won look; a tier change or memory warning resets no eased level,
  feedback log or sound state. Impact: FR-R02G2206-003, 004, 007; SC-R02G2206-002, 003, 005.
- Q: Where does the sound choice live, and what are the audition and ambient recipes? → A: a Sound toggle in the panel,
  off by default, held by the presenter (presentation only; saving it is R02-G22-07). The cursor cell's tone is
  220 Hz × 2^(n / 12) with n = 2 × min(column, 7) (0, 2 … 14: cells further east sound higher); a cell where a change
  can be made now (the play is playing and the puzzle's legal moves from the current arrangement and actions spent
  include a nutrient, blocker or clear on that cell) sounds its tone and the tone × 3/2 at gain 0.04 each, a clean
  fifth; any other cell sounds its tone with a second partial 3 Hz above it at gain 0.04 each, so it beats audibly;
  0.6 s with a linear decay to silence; played once per move of the panel's cursor and once after an accepted change of
  the cursor cell, a new one replacing the last; never for previews. The audition is a pure function of (column, can
  change). The ambient recipe is a pure function of the terminals reached, the terminals, the branch weight against the
  limit, the actions left as a share of the budget and the stage: a root at 110 Hz times (1, 9/8, 5/4, 4/3) for more
  than three quarters of the actions left, more than half, more than a quarter, or less (integer comparisons
  4·left > 3·budget, 2·left > budget, 4·left > budget); one partial per quarter of the terminals reached (⌊4 × t / n⌋,
  up to four), at the root times (5/4, 3/2, 2, 5/2)[q − 1] for q = 1 … quarters, each with the base amplitude; the root
  alone when fewer than a quarter are reached; a weight partial at the root × 3 with the base amplitude × min(weight,
  limit) / limit when the network has weight above 0; a won play adds the octave (merged with an equal partial, so at
  most 6 partials) and swells twice per loop; a failed play halves every amplitude and the gain; the loop's length is
  the longest the shared player accepts at which every partial has a whole number of cycles (tested). The presenter
  rebuilds the loop only when the level opens, or an action, undo, redo or the run changes the quarters, the root step,
  the weight partial or the stage, or the toggle turns on, never per frame. Sound plays exactly while the choice is
  on, the controls are on screen and the scene is active. Impact: FR-R02G2206-006; SC-R02G2206-004.
- Q: What do Larger Text and Increase Contrast require of the panel, and which elements are adjustable? → A: the panel
  scrolls vertically, uses system text styles that grow with Dynamic Type up to the largest accessibility size, wraps
  rather than truncates labels and uses system colours, so Increase Contrast applies; button rows wrap into a column at
  accessibility sizes; the cursor's column and row, the direction and the shown pulse are accessibility-adjustable
  elements with labels and values in words ("column c of W, <the cell in words>", "row r of H, <the cell in words>",
  "direction <compass name>, d of 8", "pulse p of P"); incrementing or decrementing them changes only the presentation
  (the cursor, the direction and the shown pulse are presentation; the pulse through `growth.show`); a summary element
  reads "a actions left. <the progress in words>. Cursor: <the cursor cell in words>. Shown: pulse p of P. Level n,
  band b."; on iPad the panel keeps a readable width (at most 520 points). Impact: FR-R02G2206-001, 005;
  SC-R02G2206-001.
- Q: Which existing tests may change? → A: only the assertions this feature deliberately changes, updated in place and
  named in the tasks: the refusal line ("That change was refused: …" becomes the refusal sentence) in
  `MyceliumArchitectTeachingTests` and any other test asserting it, and `MyceliumArchitectRenderTests.aWonLevelOpensEveryTerminal`
  if it checks the won look on the first frame (it draws settling frames first, because the won look now fades in);
  every other existing test passes unchanged; no state, digest or snapshot schema change. Impact: FR-R02G2206-009;
  SC-R02G2206-005.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play Mycelium Architect with VoiceOver (Priority: P1) 🎯

A blind or low-vision player can learn the level's state (the board's sites, rocks, toxins, nutrients, blockers and
terminals, the seeds, which terminals the growth reaches, the branch weight against its limit and budget, whether
running now would win and why not, the panel's cursor cell and direction, the shown pulse, the actions left), place
nutrients and blockers, clear them, seed and unseed filaments, step the shown pulse, run the growth, undo and redo, ask
for hints, read failures, choose levels and modes, and hear every change and result, without seeing the board. Cells
are named by column and row, directions by compass name and every amount in words, so no colour or shape needs to be
seen.

**Why this priority**: an experience that cannot be played with VoiceOver is not shippable in the one app.

**Independent Test**: every native control has a label and value; the panel's cursor, direction and shown pulse are
adjustable; every accepted placement, clear, seed, unseed, run, undo, redo, refusal, win, failure and level change
produces one announcement through the shared route while VoiceOver runs.

**Acceptance Scenarios**:

1. **Given** VoiceOver runs, **When** the player places a nutrient or seeds a filament, **Then** it is applied and one
   announcement names the change, the terminals reached and the actions left.
2. **Given** a run fails, **When** the level fails, **Then** the failure explanation is announced as an outcome.
3. **Given** VoiceOver runs, **When** an action is refused, **Then** the refusal is announced in words and the panel
   shows the same sentence.
4. **Given** VoiceOver runs, **When** the player increments the shown pulse, **Then** the pulse element speaks its new
   value and no announcement is posted.

### User Story 2 - Comfort settings are honoured (Priority: P1)

Players who choose Reduce Motion, Reduce Flashing, Larger Text or Increase Contrast get a still board, no flashing,
text that grows and stays readable, and controls that stay usable.

**Why this priority**: photosensitivity and motion sensitivity are safety concerns; pulsing veins, rippling toxin, a
network that brightens all at once on a win and glow shells that switch with the shown pulse are bright and moving
subjects.

**Independent Test**: with Reduce Flashing, no eased element changes brightness more than three times a second and the
glow stays capped; with Reduce Motion, two frames of the same state at different times are identical; the panel lays
out at the largest accessibility text size without clipping the controls.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing, **When** the level is won or fails, **Then** every change of the glow and of the won look
   is a fade of at least 0.4 s, not a flash (what the player's action changes — placements, seeds, the grown veins, the
   gauges — appears with the action).
2. **Given** Reduce Flashing, **When** the shown pulse is stepped back and forth every frame, **Then** no glow shell
   crosses half its range more than 3 times per second.
3. **Given** Reduce Motion or Reduce Flashing, **When** two frames of the same state are drawn at different times
   (after any fade has finished), **Then** they are identical.

### User Story 3 - Gentle sound and haptics (Priority: P2)

Each accepted placement, clear, seed, unseed, undo or redo gives a light selection haptic; a win a success haptic; a
failure a warning; a refused action an error haptic; all subject to the person's haptics switch. Moving the panel's
cursor plays a short tone made in code from that cell and whether a change can be made there (the audition), and an
optional ambient sound, made in code from the terminals reached, the branch weight, the actions left and the stage,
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

- **Many quick actions (rapid placements, undos and redos):** haptics and announcements obey the shared rate limits (a
  burst of announcements posts its newest); an outcome is never lost.
- **A run, which always ends the level:** only the outcome (win or failure) is announced and felt.
- **Undo out of a failed play:** the play returns to playing and is a `state` announcement with the progress.
- **Undo or redo of a won play:** refused (a won run is final) and announced in words.
- **A refused change (not a site, a limit reached, a starting seed):** announced in words; nothing changes.
- **Moving the cursor or direction, previews, the shown pulse, an inspection and the view:** not announced (the
  adjustable controls speak their own values); moving the cursor plays its audition only when the sound choice is on.
- **A cursor cell where no change can be made:** its audition is audibly different, never silence.
- **VoiceOver off:** no announcement is made; haptics still follow the switch.
- **Audio session unavailable or interrupted:** no sound starts or it stops; the game is unaffected and the sound choice
  stays on.
- **Sound choice off:** no player is made and no audio session is touched.
- **Largest text on the smallest iPhone:** the panel scrolls rather than clipping controls.
- **Tier change or memory warning mid-fade:** the fade continues from its current level; nothing is announced.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2206-001**: Every native control (cursor column and row, direction, Nutrient, Blocker, Clear, Seed, Unseed,
  Run, Undo, Redo, the pulse, the tool buttons, Place at cursor, Inspect, Reset view, the teaching and progression
  controls and Sound) MUST have an accessibility label and value; a summary element MUST read the actions left, the
  progress in words (whether running now would win), the cursor cell, the shown pulse and the level; and the panel's
  cursor, direction and shown pulse MUST be adjustable with VoiceOver.
- **FR-R02G2206-002**: Every accepted placement, clear, seed, unseed, undo and redo MUST be announced with what changed,
  the terminals reached and the actions left (kind `state`); wins and failures (with the explanation) as `outcome`;
  level and mode changes as `level`; refusals in words as `rejection`, through the shared route, with exact texts; the
  panel MUST show the same refusal sentence.
- **FR-R02G2206-003**: Haptics MUST map selection → accepted placement, clear, seed, unseed, undo or redo, success →
  win, warning → failure, error → refused action, through the shared route and the person's switch; they never change
  state.
- **FR-R02G2206-004**: Reduce Flashing MUST cap the glow and turn every brightness change of the glow, of each glow
  shell and of the won look into fades of at least 0.4 s, with every periodic motion below 3 cycles per second; Reduce
  Motion and Reduce Flashing MUST keep the board still between actions; neither changes the state or its digest.
- **FR-R02G2206-005**: The panel MUST support Dynamic Type up to the largest accessibility size and Increase Contrast on
  iPhone and iPad, scrolling instead of clipping, wrapping button rows into a column at accessibility sizes and keeping
  at most 520 points of width on iPad.
- **FR-R02G2206-006**: A cursor audition and an optional ambient sound MUST be synthesized in code, play only while
  wanted, on screen and active, and never touch audio when off.
- **FR-R02G2206-007**: Announcements, haptics, sound, the panel and the comfort behaviour MUST be identical at every
  host tier and in the unlit fallback; a tier change or memory warning MUST NOT reset an eased level, the feedback log
  or the sound state.
- **FR-R02G2206-008**: The presenter MUST keep a feedback log (each announcement's kind and text and each haptic's kind
  with its trigger), alongside the tier log and the refusal log, for tests and diagnostics; nothing leaves the device.
- **FR-R02G2206-009**: Existing tests pass except the assertions this feature deliberately changes (the refusal line of
  `MyceliumArchitectTeachingTests` and any other test asserting "That change was refused: …", which becomes the refusal
  sentence, and `MyceliumArchitectRenderTests.aWonLevelOpensEveryTerminal` if it checks the won look on the first frame,
  which then draws settling frames first because the won look fades in), updated in place and named in the tasks; no
  state, digest or snapshot schema change; new public names documented; the reference regression passes.

### Key Entities

- **Announcement plan**: kind and text for each state change or refusal.
- **Haptic plan**: kind for each outcome of an action.
- **Light levels**: the glow, each glow shell and the won look, eased by the frame clock's elapsed time.
- **Audition recipe**: partials (frequencies, gains, decay) derived from the cursor cell and whether a change can be
  made there.
- **Ambient recipe**: partials (frequencies, gains, swell) derived from the terminals reached, the branch weight, the
  actions left and the stage.
- **Feedback log**: the announcements and haptics posted, in order, with their triggers.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2206-001**: 100 % of native controls expose a label and value; level 1 is won within its budget using only
  the operations VoiceOver performs on the panel's native controls, with every step announced.
- **SC-R02G2206-002**: For scripted sequences of placements, clears, seeds, unseeds, undos, redos, refusals of every
  listed code, wins and failures of each of the four causes, the recorded announcements and haptics equal the plan
  exactly (kinds and texts).
- **SC-R02G2206-003**: With Reduce Flashing, no eased element crosses half its brightness range more than 3 times per
  second over a scripted win and adversarial flicker, and every complete one-way fade of more than half the range takes
  at least 0.4 s; with Reduce Motion or Reduce Flashing, two frames of the same state at different times are identical.
- **SC-R02G2206-004**: The audition and ambient recipes are identical for equal inputs and differ when an input differs;
  every ambient recipe the catalog's 100 levels can reach in their start arrangement, their certified arrangement and
  the won and failed stages is a valid recipe of the shared player; sound plays exactly while wanted, on screen and
  active (state-table test).
- **SC-R02G2206-005**: The same scripted session at the three tiers and in the fallback yields equal feedback logs and
  sound decisions; existing tests pass unchanged except where this feature changes assertions on purpose; each new
  test runs under 10 s; the reference regression passes 7 of 7.
- **SC-R02G2206-006** {device}: after ImplementationLock-100, sound, haptics and VoiceOver are checked on D1/D2/D3.

## Assumptions

- The shared feedback route (R02-F26), the ambient loop player and the one-shot sound player already exist and are
  reused; no new framework.
- Real-hardware observation of sound, haptics and VoiceOver happens in D1–D3 after ImplementationLock-100.
- All text is original; no third-party sounds or images; the sound is synthesized.
- Schema migration: none; this feature adds no stored state (snapshot schema 2 and digest domain v2 of R02-G22-05 are
  unchanged); the sound choice is presentation state (saving it is R02-G22-07). Observability: the feedback log,
  alongside the tier log and the refusal log.
- Error handling: a refused action changes nothing and is explained in words; an unavailable audio session leaves the
  game silent and playable; a failed shader program keeps every feedback path (the fallback).
- Copyright and originality: the design is the project's own archived design; the code and texts are original.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Clear native overlays | FR-R02G2206-001, 005 |
| Accessibility (cells, directions and amounts in words) | FR-R02G2206-001, 002, 005 |
| Reduce flashing (and reduce motion) | FR-R02G2206-004 |
| Audio (audition and ambient sound) | FR-R02G2206-006 |
| Haptics | FR-R02G2206-003 |
| Tier-safe presentation | FR-R02G2206-007 |
| Observability | FR-R02G2206-008 |
| No Stage One breakage | FR-R02G2206-009 |

## Negative Requirements / Excluded scope

- No saving of progress or of the sound choice to disk (R02-G22-07); no new levels, gestures or teaching beyond
  features 514 and 515; no purchases, ads or tracking; no recorded audio; no system accessibility audits before device
  testing; no device run before ImplementationLock-100; no availability before X-R02-G22.
