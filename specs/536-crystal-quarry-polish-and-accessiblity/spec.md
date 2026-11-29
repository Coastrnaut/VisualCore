# Feature Specification: R02-G24-06 — Crystal Quarry: polish and accessibility

**Feature Branch**: `536-crystal-quarry-polish-and-accessiblity` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Draft

**Ledger gate**: R02-G24-06 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2406-###,
SC-R02G2406-###, T-R02G2406-###

**Input**: User description: the archived R02-G24-06 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Ship clear native overlays, accessibility, reduce-flashing, audio and haptics" for Crystal Quarry (player mechanic:
"Choose fracture paths to reveal a target gem network in rock"), with the canonical overrides of ADR-0009 and
Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/536-crystal-quarry-polish-and-accessiblity` (the archived spelling of the
  directory is kept); FR-R02G2406-###, SC-R02G2406-###, T-R02G2406-###.
- **Packaging (ADR-0009):** polish and accessibility live in the experience `r02-g24.crystal-quarry` (a registered
  candidate since R02-G24-03) inside the one app; no app target, bundle identifier, XcodeGen scheme or store listing.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and the prior-round device
  prerequisites, "content count 86" (a milestone figure; the 100 certified levels of R02-G24-02 stand) and the paths
  `Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore` (the experience lives in
  `Packages/ExperiencesRound02/CrystalQuarry`); entitlement is the shared purchase controller's, tier free.
  **Device-only items:** sound, haptics and VoiceOver on D1/D2/D3, recorded as `{device}` items for after
  ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F26 (input and accessibility contract, shared feedback route), the shared ambient loop
  player and one-shot sound player, and the kernel, content, adapter, renderer, gestures and teaching of
  R02-G24-01 … 05 in code.
- **Model:** feature 526 (Erosion Painter's polish and accessibility, as built in `ErosionPainterFeedbackPlan`,
  `ErosionPainterLights`, `ErosionPainterSoundRecipe` and `ErosionPainterSound`), adapted to plane selections,
  rotations, splits, take-backs, lifts and put-backs on pieces of the slab, the commit that ends the level, the target
  gems exposed, the critical gems kept whole, the pieces supported, the energy left and the energy, gem, collapse and
  buried failures.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play Crystal Quarry with VoiceOver (Priority: P1) 🎯

A blind or low-vision player can learn the level's state (each cell's chunk, piece, gem and seams, bedrock, which
pieces are lifted, which gems are exposed or buried, which pieces are supported, the cleavage planes and the selected
one, the planned splits with their costs and the energy left, whether committing now would win and why not, the
panel's cursor cell, the actions left), select and rotate planes, split, take back a split, lift and put back pieces,
commit, undo and redo, ask for hints, read failures, choose levels and modes, and hear every change and result,
without seeing the slab. Cells and pieces are named by column and row, planes by direction and number and every amount
in words, so no colour, glow or shape needs to be seen.

**Why this priority**: an experience that cannot be played with VoiceOver is not shippable in the one app.

**Independent Test**: every native control has a label and value; the panel's cursor and selected plane are
adjustable; every accepted split, take-back, lift, put-back, undo, redo, refusal, win, failure and level change
produces one announcement through the shared route while VoiceOver runs.

**Acceptance Scenarios**:

1. **Given** VoiceOver runs, **When** the player splits a piece or lifts one, **Then** it is applied and one
   announcement names the change, the target gems exposed and the actions left.
2. **Given** a commit fails, **When** the level fails, **Then** the failure explanation is announced as an outcome.
3. **Given** VoiceOver runs, **When** an action is refused, **Then** the refusal is announced in words and the panel
   shows the same sentence.
4. **Given** VoiceOver runs, **When** the player increments the selected plane, **Then** the plane element speaks its
   new value (the plane in words) and no further announcement is posted.

### User Story 2 - Comfort settings are honoured (Priority: P1)

Players who choose Reduce Motion, Reduce Flashing, Larger Text or Increase Contrast get a still slab, no flashing,
text that grows and stays readable, and controls that stay usable.

**Why this priority**: photosensitivity and motion sensitivity are safety concerns; the hero moment — black slate
parting to show incandescent crystalline constellations — is a bright, moving subject: twinkling sparkle, drifting
dust, marching plane dashes, lifted pieces rising, exposed gems and seams that blaze all at once on a win and glow
shells that switch with every lift.

**Independent Test**: with Reduce Flashing, no eased element changes brightness more than three times a second and the
glow stays capped; with Reduce Motion, two frames of the same state at different times are identical; the panel lays
out at the largest accessibility text size without clipping the controls.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing, **When** the level is won or fails, **Then** every change of the glow, of the glow shells
   and of the won blaze is a fade of at least 0.4 s, not a flash (what the player's action changes — the planned
   fractures, the lift outlines, the gauges and the plan's exposure — appears with the action).
2. **Given** Reduce Flashing, **When** a lift is planned and taken back every frame, **Then** no glow shell crosses
   half its range more than 3 times per second.
3. **Given** Reduce Motion or Reduce Flashing, **When** two frames of the same state are drawn at different times
   (after any fade and any rise has finished), **Then** they are identical.

### User Story 3 - Gentle sound and haptics (Priority: P2)

Each accepted split, take-back, lift, put-back, undo or redo gives a light selection haptic; a win a success haptic; a
failure a warning; a refused action an error haptic; all subject to the person's haptics switch. Moving the panel's
cursor plays a short tone made in code from that cell and whether a split or a lift can be made there (the audition),
and an optional ambient sound, made in code from the target gems exposed, the energy left, the actions left and the
stage, plays while the experience is on screen and the sound choice is on, and falls silent off screen.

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

- **Many quick actions (rapid splits, lifts, undos and redos, a stroke's select-then-split):** haptics and
  announcements obey the shared rate limits (a burst of announcements posts its newest); an outcome is never lost.
- **A commit, which always ends the level:** only the outcome (win or failure) is announced and felt.
- **Undo out of a failed play:** the play returns to playing (the commit taken back) and is a `state` announcement
  with the progress.
- **Undo or redo of a won play:** refused (a won commit is final) and announced in words.
- **A redo that commits again:** announced and felt as the outcome it reaches (the same failure, or a win).
- **A refused change (off the lattice, bedrock, a lifted piece, a repeated split, an empty side, a piece not lifted,
  no action left, outside playing, a locked level, an impossible date):** announced in words; nothing changes.
- **Moving the cursor, previews (a held stroke's ghost fracture, a held press's ghost exposure), an inspection and the
  view:** not announced (the adjustable controls speak their own values); moving the cursor plays its audition only
  when the sound choice is on.
- **A plane selection or rotation** (spends nothing; from the panel, the adjustable plane element or a stroke): its
  announcement and haptic are settled in `/speckit-clarify` (see the checklist notes).
- **A cursor cell where no split or lift can be made (bedrock, outside playing, no action left):** its audition is
  audibly different, never silence.
- **VoiceOver off:** no announcement is made; haptics still follow the switch.
- **Audio session unavailable or interrupted:** no sound starts or it stops; the game is unaffected and the sound choice
  stays on.
- **Sound choice off:** no player is made and no audio session is touched.
- **Largest text on the smallest iPhone:** the panel scrolls rather than clipping controls.
- **Tier change or memory warning mid-fade or mid-rise:** the fade and the rise continue from their current level;
  nothing is announced.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2406-001**: Every native control (cursor column and row, the cursor cell, Plane − and +, Rotate, Split,
  Unsplit, Lift, Unlift, Commit, Undo, Redo, Next level, Inspect: none, Reset view, the hint, tutorial, level and mode
  controls and Sound) MUST have an accessibility label and value; a summary element MUST read the actions left, the
  progress in words (whether committing now would win), the cursor cell, the selected plane and the level; and the
  panel's cursor and selected plane MUST be adjustable with VoiceOver.
- **FR-R02G2406-002**: Every accepted split, take-back, lift, put-back, undo and redo MUST be announced with what
  changed, the target gems exposed and the actions left (kind `state`); wins and failures (with the explanation) as
  `outcome`; level and mode changes as `level`; refusals in words as `rejection`, through the shared route, with exact
  texts; the panel MUST show the same refusal sentence.
- **FR-R02G2406-003**: Haptics MUST map selection → accepted split, take-back, lift, put-back, undo or redo, success →
  win, warning → failure, error → refused action, through the shared route and the person's switch; they never change
  state.
- **FR-R02G2406-004**: Reduce Flashing MUST cap the glow and turn every brightness change of the glow, of each glow
  shell and of the won blaze (`CrystalQuarryShaders.wonLight`, and the won sparkle it raises) into fades of at least
  0.4 s, with every periodic motion below 3 cycles per second; Reduce Motion (`u_motion` 0, the lift fraction 1 at
  once) and Reduce Flashing MUST keep the slab still between actions; neither changes the state or its digest.
- **FR-R02G2406-005**: The panel MUST support Dynamic Type up to the largest accessibility size and Increase Contrast on
  iPhone and iPad, scrolling instead of clipping, wrapping button rows into a column at accessibility sizes and keeping
  at most 520 points of width on iPad.
- **FR-R02G2406-006**: A cursor audition and an optional ambient sound MUST be synthesized in code, play only while
  wanted, on screen and active, and never touch audio when off.
- **FR-R02G2406-007**: Announcements, haptics, sound, the panel and the comfort behaviour MUST be identical at every
  host tier and in the unlit fallback; a tier change or memory warning MUST NOT reset an eased level, the lift rise,
  the feedback log or the sound state.
- **FR-R02G2406-008**: The presenter MUST keep a feedback log (each announcement's kind and text and each haptic's kind
  with its trigger), alongside the tier log and the refusal log, for tests and diagnostics; nothing leaves the device.
- **FR-R02G2406-009**: Existing tests pass except the assertions this feature deliberately changes (any test asserting
  the panel's "That change was refused: …" line, which becomes the refusal sentence, and
  `CrystalQuarryRenderTests.aWonCommitPartsTheSlate` and any other frame check of `u_won` 1 on the first won frame,
  which then draws settling frames first because the won blaze fades in), updated in place and named in the tasks; no
  state, digest or snapshot schema change; new public names documented; the reference regression passes.

### Key Entities

- **Announcement plan**: kind and text for each state change or refusal.
- **Haptic plan**: kind for each outcome of an action.
- **Light levels**: the glow, each glow shell and the won blaze, eased by the frame clock's elapsed time.
- **Audition recipe**: partials (frequencies, gains, decay) derived from the cursor cell and whether a split or a lift
  can be made there.
- **Ambient recipe**: partials (frequencies, gains, swell) derived from the target gems exposed, the energy left, the
  actions left and the stage.
- **Feedback log**: the announcements and haptics posted, in order, with their triggers.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2406-001**: 100 % of native controls expose a label and value; level 1 is won within its budget using only
  the operations VoiceOver performs on the panel's native controls, with every step announced.
- **SC-R02G2406-002**: For scripted sequences of selections, rotations, splits, take-backs, lifts, put-backs, undos,
  redos, refusals of every listed code, wins and failures of each of the five causes (energy, cleaved, carried,
  collapse, buried), the recorded announcements and haptics equal the plan exactly (kinds and texts).
- **SC-R02G2406-003**: With Reduce Flashing, no eased element crosses half its brightness range more than 3 times per
  second over a scripted win and adversarial flicker, and every complete one-way fade of more than half the range takes
  at least 0.4 s; with Reduce Motion or Reduce Flashing, two frames of the same state at different times are identical.
- **SC-R02G2406-004**: The audition and ambient recipes are identical for equal inputs and differ when an input differs;
  every ambient recipe the catalog's 100 levels can reach in their start plan, their certified plan and the won and
  failed stages is a valid recipe of the shared player; sound plays exactly while wanted, on screen and active
  (state-table test).
- **SC-R02G2406-005**: The same scripted session at the three tiers and in the fallback yields equal feedback logs and
  sound decisions; existing tests pass unchanged except where this feature changes assertions on purpose; each new
  test runs under 10 s; the reference regression passes 7 of 7.
- **SC-R02G2406-006** {device}: after ImplementationLock-100, sound, haptics and VoiceOver are checked on D1/D2/D3.

## Assumptions

- The shared feedback route (R02-F26), the ambient loop player and the one-shot sound player already exist and are
  reused; no new framework.
- The gestures (R02-G24-04) and the teaching and progression (R02-G24-05) are built before this feature's
  implementation; their controls, texts and refusal codes are the ones this feature announces.
- Real-hardware observation of sound, haptics and VoiceOver happens in D1–D3 after ImplementationLock-100.
- All text is original; no third-party sounds or images; the sound is synthesized.
- Schema migration: none; this feature adds no stored state (snapshot schema 2 and digest domain v2 of R02-G24-05 are
  unchanged); the sound choice is presentation state (saving it is R02-G24-07). Observability: the feedback log,
  alongside the tier log and the refusal log.
- Error handling: a refused action changes nothing and is explained in words; an unavailable audio session leaves the
  game silent and playable; a failed shader program keeps every feedback path (the fallback).
- Copyright and originality: the design is the project's own archived design; the code and texts are original.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Clear native overlays | FR-R02G2406-001, 005 |
| Accessibility (cells, pieces, planes and amounts in words) | FR-R02G2406-001, 002, 005 |
| Reduce flashing (and reduce motion) | FR-R02G2406-004 |
| Audio (audition and ambient sound) | FR-R02G2406-006 |
| Haptics | FR-R02G2406-003 |
| Tier-safe presentation | FR-R02G2406-007 |
| Observability | FR-R02G2406-008 |
| Deterministic tests | SC-R02G2406-002 … 005 |
| No Stage One breakage | FR-R02G2406-009 |

## Negative Requirements / Excluded scope

- No saving of progress or of the sound choice to disk (R02-G24-07); no new levels, gestures or teaching beyond
  features 534 and 535; no new art, model or shader program (the existing code-drawn slab, seams, gems and glow are
  eased, not redrawn); no purchases, ads or tracking; no recorded audio; no system accessibility audits before device
  testing; no device run before ImplementationLock-100; no availability before X-R02-G24.
