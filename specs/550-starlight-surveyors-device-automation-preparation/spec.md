# Feature Specification: R02-G25-10 — Starlight Surveyors: device automation preparation

**Feature Branch**: `550-starlight-surveyors-device-automation-preparation` (spec directory only; work on `main`)

**Created**: 2026-11-30

**Status**: Draft

**Ledger gate**: R02-G25-10 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2510-###,
SC-R02G2510-###, T-R02G2510-###

**Input**: User description: the archived R02-G25-10 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Build automation runner and acceptance contract but do not launch a device yet" for Starlight Surveyors (player
mechanic: "Rotate a 3D observatory until starlight aligns through viewports"), with the canonical overrides of ADR-0009
and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/550-starlight-surveyors-device-automation-preparation`; FR-R02G2510-###,
  SC-R02G2510-###, T-R02G2510-###.
- **Scope (Auto-Creator.md section 21, round-two feature 10):** "scenario set and device-row definition only; no device
  contact before ImplementationLock-100 (UA-F13)". The automation runner is UA-F13's campaign script, written in that
  feature; this feature defines what it will run and measure for Starlight Surveyors and the conditions each row must
  meet. No device is contacted, installed or listed.
- **Packaging (ADR-0009):** experience R02-G25 (`r02-g25.starlight-surveyors`, free; a registered candidate since
  R02-G25-03, available only at X-R02-G25) in the one app. No app target, bundle identifier, scheme or store listing;
  the source's `Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore` paths are superseded by
  `Packages/ExperiencesRound02/StarlightSurveyors`; the source's price ("$1.99–$4.99") and "no IAP" are replaced by the
  shared purchase controller (tier free). The source's "content count 82" is a milestone figure; the 100 certified
  levels of R02-G25-02 (feature 542) stand.
- **Prerequisites:** features 545 … 549 (R02-G25-05 … 09) are recorded in the ledger before this gate is recorded; the
  rows describe the experience as those features leave it (progress, stars and the tutorial, announcements, haptics and
  the Sound choice, saved progress and replay, the golden levels and the interface journeys).
- **Device rules:** devices in fixed order D1 iPhone 15, D2 iPad Pro 13-inch (M5), D3 iPad (A16) on iPadOS 26.5 (never
  updated); manual VoiceOver testing is non-gating (P-08). Every device row stays pending until after
  ImplementationLock-100. **Owner-only items:** every device handling step (unlock, trust, signing, settings,
  charging) is the owner's, written as such in the plan and recorded by the campaign as BLOCKED_OWNER_ACTION with its
  steps.

## Clarifications

### Session 2026-11-30

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
540's answers (the games agree on the scenario set, the definition, the check and the pass conditions; only the
gestures, the panel journey, the identifiers and the teaching panel's row differ). Facts checked (read-only,
2026-11-30): the ledger holds DEV1-R02-G25 (D1 iPhone 15), DEV2-R02-G25 (D2 iPad Pro 13-inch (M5)) and DEV3-R02-G25 (D3
iPad (A16), must stay on iPadOS 26.5), each pending; Starlight Surveyors' manifest
(`Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json`) is at schema 1 with 17 controls and 94
scenarios; the open {device} tasks of features 541 … 549 are exactly the 7 named in the Assumptions (T-R02G2503-012,
T-R02G2504-012, T-R02G2505-011, T-R02G2506-011, T-R02G2507-013, T-R02G2508-012, T-R02G2509-013);
`scripts/check_device_rows.py` is generic over experience ids, has no `EXTRA_ITEMS` entry for R02-G25 and needs none;
`release_check.py` ends its device-row steps with `device-rows-r02-g24` (feature 540) and its serial interface chunk of
feature 549 is `h4`.

- Q: Which device rows exist and which tasks does each cover? → A: STS-D1 launch and first frame (UA-F13 `launch`,
  `first-frame`); STS-D2 frame pacing and frame time per tier (T-R02G2503-012, T-R02G2508-012, UA-F13 `frame-pacing`);
  STS-D3 memory per tier, thermal state and the round-two stress session (T-R02G2508-012, UA-F13 `memory`, `thermal`,
  `stress`); STS-D4 touch feel and touch-to-frame latency of a gimbal-ring drag previewed by the ghost ring and sent on
  release, a pinch that steps the zoom, a tap on a zoom-dial segment, a tap on the next checkpoint's pip that locks it
  and on the locked pip that unlocks it, a held press that previews a lock, a tap that inspects a star, a two-finger
  orbit and a double tap on empty space that resets the view (T-R02G2504-012); STS-D5 sound heard and haptics felt, with
  feature 546's spoken win announcement "Every required star sits inside its lens and the constellations crystallize.
  Level won spending 3 turns and zooms, 3 of 3 stars.", the success haptic, one refused Unlock with the error haptic and
  the Sound choice turned off and on (T-R02G2506-011); STS-D6 VoiceOver walk-through at the largest text size, non-
  gating (T-R02G2506-011 and the VoiceOver part of T-R02G2505-011, P-08); STS-D7 progress across a real termination
  (T-R02G2507-013); STS-D8 panel journeys as feature 549 pins them: dismiss the tutorial, win level 1 with Turn X + (x
  "240°"), Turn Z - (z "275°"), Zoom - ("2×, setting 1 of 2"), Lock and Commit, actions left 9 → 8 → 7 → 6, reading
  "Won" and "Best: 3 of 3 stars", replay with Replay best solution, Step to "Step 5 of 5" and Stop replay, relaunch with
  the stars and level 2 kept (T-R02G2509-013); STS-D9 teaching panel on iPhone and iPad: the tutorial, hint and failure
  texts laid out without clipping at the default and the largest text size, legible on the instrument's background, and
  the hint search's frame cost (Hint pressed at levels 1, 2 and 3 of a level, frame time recorded around each press)
  (T-R02G2505-011 except its VoiceOver part), gating. All rows run on D1, D2, D3 in that order. Impact: FR-R02G2510-001,
  003, 007; SC-R02G2510-001, 005.
- Q: What is the device scenario set? → A: the 11 standard and game scenarios (`launch-first-frame`, `input-response`,
  `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`, `cancel-prepare`, `full-
  playthrough`, `hero`) and `fixture-level-1-solved` (12); the 80 acceptance rows and the fixtures `fixture-commit-
  fails` and `fixture-undo-redo` stay simulator-only. Impact: FR-R02G2510-001.
- Q: What does the machine-readable definition look like? → A: `docs/apps/starlight-surveyors/device-rows.json`, the
  schema of feature 310 (schema 1, sorted keys: `devices` with the ledger row of each (DEV1-R02-G25 … DEV3-R02-G25),
  `experience`, `rows` with `id`, `title`, `devices`, `procedure`, `measurements`, `pass`, `gating` (true except
  STS-D6), `covers`, `owner_steps`, `status` "pending device campaign", `scenarios`, `schema`); the written plan is
  `docs/apps/starlight-surveyors/device-campaign.md`. Impact: FR-R02G2510-001, 002.
- Q: Where does the check run? → A: the existing `scripts/check_device_rows.py --experience r02-g25.starlight-surveyors`
  unchanged in its rules; `release_check.py` gains the step `device-rows-r02-g25` after `device-rows-r02-g24`;
  `scripts/test_scripts.py` gains `StarlightSurveyorsDeviceRowsCheckTests`, which the real definition passes (9 rows, 12
  scenarios) and in which removing a covered task, a row field or a scenario, or adding a result field, fails with a
  named reason. Impact: FR-R02G2510-004, 006; SC-R02G2510-001, 002.
- Q: What pass conditions do the rows use? → A: those of features 310 … 540: the app's proposed budgets where they exist
  (no shader compiled after interaction; 60 fps with automatic levels, 30 fps acceptable on the last level; memory flat
  over the stress session; 200 samples per device), otherwise "recorded" or a stated observation (sound audible, haptic
  felt or not applicable without a haptic engine, VoiceOver reads every control, the teaching texts unclipped and
  legible, progress kept, level 1 won with 3 of 3 stars). Every row stays "pending device campaign". Impact:
  FR-R02G2510-002; SC-R02G2510-004.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The device campaign knows exactly what to run for Starlight Surveyors (Priority: P1) 🎯

When the device lab starts after the lock, it finds a single, checked definition of Starlight Surveyors' device
scenarios and rows, so nothing is improvised on the devices and every earlier "after the lock" promise is measured.

**Why this priority**: without it the device campaign would have to guess what each earlier deferred promise means.

**Independent Test**: a check reads the definition and confirms every scenario exists in the experience's scenario set,
every row names its devices, procedure and pass condition, and every deferred device item of features 541–549 is
covered by a row.

**Acceptance Scenarios**:

1. **Given** the device row definition, **When** it is checked, **Then** every scenario it names exists in Starlight
   Surveyors' scenario manifest and every row has devices D1, D2, D3 (or a stated subset), a procedure, a pass
   condition and the status "pending device campaign".
2. **Given** the {device} tasks of features 541–549, **When** they are compared with the rows, **Then** each one is
   covered by at least one row, including the teaching panel's item of feature 545 (panel layout on iPad, legibility,
   VoiceOver and the hint search's frame cost), which no earlier game had.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `device-rows-r02-g25` running the
   check for `r02-g25.starlight-surveyors`.

### User Story 2 - A person can follow the plan on the devices (Priority: P2)

The owner (who handles the devices) and the campaign script read the same plan: what to do, what the owner must do by
hand, what is measured and what counts as pass.

**Why this priority**: the plan is read by a person only once the campaign starts; the checked definition comes first.

**Independent Test**: the written plan lists each row with its owner steps and pass condition and claims no device
number.

**Acceptance Scenarios**:

1. **Given** the written plan, **When** a person reads any row, **Then** it states the devices in order, the owner
   steps, the procedure (real steps on the instrument or the panel: a gimbal ring dragged, a pinch, a pip tapped, a
   panel button pressed), what is measured, the expected observable outcome and the pass condition, and no measured
   value.
2. **Given** the written plan and the definition, **When** their rows are compared, **Then** they have the same ids,
   titles, devices and gating (a lead review step recorded in the task, as for feature 540; the check reads only the
   definition).
3. **Given** a row that drives level 1, **When** a person follows it, **Then** the steps and the expected panel texts
   are those of the certified plan (Turn X +, Turn Z -, Zoom -, Lock, Commit; actions left 9 → 8 → 7 → 6; "Won",
   "Best: 3 of 3 stars"; a replay ending at "Step 5 of 5"), so a different outcome on a device is a finding, not a
   guess.

### Edge Cases

- **No device numbers before the lock:** the plan and the definition contain no measured device value; every row is
  "pending device campaign"; a result field on a row fails the check.
- **D3's operating system:** the plan states D3 stays on iPadOS 26.5 and that a campaign finding another version is
  refused, not adapted.
- **Long measurements:** the 30-minute round-two stress session (UA-F13) runs only on devices; nothing here runs it.
- **A missing scenario:** a definition naming a scenario that the manifest lacks fails the check, naming it.
- **A missing or unreadable definition, a schema other than 1, or an unknown experience:** the check fails naming the
  file or the id; it never passes by default.
- **Prerequisites not yet recorded:** at this writing features 541 … 547 are recorded, 548 is under implementation and
  549 has its tasks but no implementation; the coverage is read from their task lists as they stand when this gate is
  recorded, so a {device} task one of them adds later fails the check until a row covers it.
- **A control named before it exists:** the level description's identifier `target` is planned by feature 549 and not
  in the code today; a row that names it (or any other control a not-yet-recorded feature adds) is written from that
  feature's specification and confirmed against the code before this gate is recorded.
- **A device without a haptic engine:** the haptic part of the sound and haptics row is recorded as not applicable,
  never as a failure or a pass.
- **A level with fewer than three turnable gimbals:** level 1 has no Turn Y row and no Gimbal y element (gimbals x and
  z turn); a row never asks for a control the level does not show.
- **Owner-needed device states** (locked device, trust, signing, settings, charging, the silent switch, VoiceOver and
  text size, touches on hardware, ending the app from the app switcher): each row lists them as owner steps; the
  campaign records them as BLOCKED_OWNER_ACTION with the steps and never waits for input (UA-F13).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2510-001**: A machine-readable definition MUST name Starlight Surveyors' device scenario set (scenarios from
  its manifest) and its device rows (id, title, devices, procedure, measurements, pass condition, gating, the earlier
  tasks it covers, owner steps, status pending).
- **FR-R02G2510-002**: A written plan MUST describe every row for a person: devices in order, owner steps, procedure,
  expected observable outcome, pass condition, and that no number is claimed before the campaign.
- **FR-R02G2510-003**: Every {device} task of features 541–549 and UA-F13's per-experience measurements (launch, first
  frame, frame pacing, memory, thermal state, the round-two stress session) MUST be covered by a row.
- **FR-R02G2510-004**: A check MUST validate the definition against the scenario manifest, the ledger's device rows of
  R02-G25 and the {device} tasks, and fail naming any mismatch.
- **FR-R02G2510-005**: No device MUST be contacted; existing tests MUST pass; the reference regression passes.
- **FR-R02G2510-006**: The release check MUST run the check for `r02-g25.starlight-surveyors` as its own step, and the
  script self-tests MUST prove the real definition passes and that each named defect fails.
- **FR-R02G2510-007**: Every row procedure MUST consist of steps a person or the campaign can perform on D1/D2/D3
  (touches on the instrument, panel buttons, Settings switches, the app switcher, launch arguments) with the outcome
  that can be observed (a panel text, a value, a spoken sentence, a felt haptic, an audible sound, a recorded
  measurement), drawn from the experience as built; no row relies on a simulator-only facility.

### Key Entities

- **Device scenario set**: the manifest scenarios the campaign runs on each device.
- **Device row**: id (STS-D1 …, following feature 549's interface namespace `STS`), title, devices, procedure,
  measurements, pass condition, gating, covered tasks, owner steps, status.
- **Coverage**: the mapping from each deferred {device} task and UA-F13 measurement to its rows.
- **Owner step**: a device-handling action only the owner performs, recorded as BLOCKED_OWNER_ACTION when reached.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2510-001**: The check passes and prints
  `device-rows r02-g25.starlight-surveyors: PASS (9 rows, 12 scenarios)`: every named scenario exists, every row is
  complete, all 7 {device} tasks of 541–549 and all 6 UA-F13 measurements are covered.
- **SC-R02G2510-002**: Removing a scenario from the manifest copy, a field from a row or a covered task from the
  definition each makes the check fail with a named reason (4 or more self-tests, each with its exact message).
- **SC-R02G2510-003**: No device is contacted; existing tests pass; the reference regression passes 7 of 7.
- **SC-R02G2510-004** {device}: after ImplementationLock-100, the rows are run by the device campaign on D1/D2/D3.
- **SC-R02G2510-005**: A reviewer comparing the written plan with the definition finds the same 9 row ids, titles,
  devices and gating, and every procedure step of level 1 matches the certified plan pinned by feature 549.

## Assumptions

- UA-F13's campaign script will read the definition; until it exists, the check and the written plan are the contract.
- Pass conditions use the experience's own budgets (frame pacing, memory) where a budget exists and otherwise
  "recorded" (a measurement taken and reported, not judged) or a stated observation.
- Feature 540 (Crystal Quarry, as built at R02-G24-10, recorded pass) is the model: the same definition schema
  (feature 310: schema 1, sorted keys `devices`, `experience`, `rows`, `scenarios`, `schema`), the existing
  `scripts/check_device_rows.py` unchanged in its rules (it reads features 541 … 549 for R02-G25 by its round-two
  numbering, `EXTRA_ITEMS` has no entry for R02-G25 and none is needed), the plan layout of
  `docs/apps/crystal-quarry/device-campaign.md` and a self-test class like `CrystalQuarryDeviceRowsCheckTests`; the
  definition is `docs/apps/starlight-surveyors/device-rows.json`, the plan
  `docs/apps/starlight-surveyors/device-campaign.md`, the self-test class `StarlightSurveyorsDeviceRowsCheckTests` in
  `scripts/test_scripts.py`, and the release step `device-rows-r02-g25` follows `device-rows-r02-g24`.
- The ledger holds DEV1-R02-G25 (D1 iPhone 15), DEV2-R02-G25 (D2 iPad Pro 13-inch (M5)) and DEV3-R02-G25 (D3 iPad
  (A16), must stay on iPadOS 26.5), each pending and depending on ImplementationLock-100 and UA-F13.
- The open {device} tasks at this writing (7) are T-R02G2503-012 (frame time per tier), T-R02G2504-012 (touch feel and
  latency), T-R02G2505-011 (panel layout on iPad, the texts' legibility, VoiceOver and the hint search's frame cost),
  T-R02G2506-011 (sound, haptics and VoiceOver), T-R02G2507-013 (a save survives a real app termination),
  T-R02G2508-012 (frame time and memory of the golden levels at each tier) and T-R02G2509-013 (the journeys); features
  541 and 542 have none. Unlike Crystal Quarry (feature 535 had none), feature 545 has one, so this game has 7 tasks
  and one more row than feature 540.
- The device scenario set is drawn from `Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json`
  (schema 1, 17 controls, 94 scenarios: 11 standard and game scenarios, 3 fixtures `fixture-level-1-solved`,
  `fixture-commit-fails`, `fixture-undo-redo`, and 80 acceptance rows); the device set is the 11 standard and game
  scenarios (`launch-first-frame`, `input-response`, `completion`, `rejection`, `save-restore`, `reset`,
  `suspend-resume`, `teardown-reentry`, `cancel-prepare`, `full-playthrough`, `hero`) plus `fixture-level-1-solved`
  (12); the acceptance rows and the other two fixtures stay simulator-only (pure rule outcomes a device cannot change).
- The rows, in feature 540's coverage split plus one row for feature 545's item (clarification Q1):
  STS-D1 launch and first frame (UA-F13 `launch`, `first-frame`); STS-D2 frame pacing and frame time per tier
  (T-R02G2503-012, T-R02G2508-012, UA-F13 `frame-pacing`); STS-D3 memory, thermal state and the stress session
  (T-R02G2508-012, UA-F13 `memory`, `thermal`, `stress`); STS-D4 touch feel and touch-to-frame latency
  (T-R02G2504-012); STS-D5 sound heard and haptics felt, with one refused action (T-R02G2506-011); STS-D6 VoiceOver
  walk-through, non-gating (T-R02G2506-011, the VoiceOver part of T-R02G2505-011); STS-D7 progress across a real
  termination (T-R02G2507-013); STS-D8 panel journeys (T-R02G2509-013); STS-D9 teaching panel on iPhone and iPad:
  layout, legibility and the hint search's frame cost (T-R02G2505-011), gating. All rows run on D1, D2, D3 in order.
- Starlight Surveyors as built (features 541 … 547, recorded): the player turns an observatory's three gimbals (x the
  inner ring, y the middle, z the outer; 5° per step, x and z wrap, y stops at ±85°), steps the zoom through the level's
  list, locks the pose at each checkpoint in turn and commits; a turn or zoom spends one action of the budget, a lock,
  unlock or commit none; a commit wins when every designated star lies inside its lens at every locked pose, and fails
  for `depth`, `edge`, `aperture`, `glare` or `unfinished`; undo works while playing and after a failed commit, a won
  play is final. The snapshot is at schema 3 (`StarlightSurveyorsExperienceCore.schemaVersion = 3`); the saved state
  holds the level, the play's records, the mode, progress with verified traces, the tutorial step and the Sound choice
  (saved since feature 547 through `settings.sound`).
- The gestures the touch row exercises are those of feature 544 (`StarlightSurveyorsGestureController`: tap under 10
  points and 0.5 s, drag from 16 points, double tap within 0.35 s and 22 points): a drag on a gimbal ring turns it, one
  step per 15° swept counter-clockwise positive, previewed by a dashed ghost ring and hollow designated stars and sent
  on release as `gimbal.turn [axis, ±1]` per accepted step; a drag from anything else says "Start on a gimbal ring to
  turn it" and sends nothing; a two-finger pinch (distance ratio leaving 0.8 … 1.25 before 16 points of mean travel)
  steps the zoom by ln(ratio) / ln 1.25 and sends `zoom.step` when the first finger lifts; a tap on zoom-dial segment i
  sends i − c steps (on the current segment it says "The zoom is already at <factor>×"), a 0.5 s press on a segment
  previews and sends on release over it; a tap on the next checkpoint's pip sends `checkpoint.lock`, on the last locked
  pip `checkpoint.unlock`, a 0.5 s press previews either; a tap on a star, lens, ring or other pip inspects it; two
  fingers otherwise orbit (yaw ±60°, pitch −20° … +35°); a double tap on empty space (the plate included) resets the
  view. Commit, undo and redo have no gesture.
- The panel names the rows use are those of `StarlightSurveyorsControls` (identifiers
  `experience.r02-g25.starlight-surveyors.<name>`, 56 names today; feature 549 adds `target`, making 57): "Turn X -",
  "Turn X +", "Turn Z -", "Turn Z +" (and Turn Y on levels where y turns), "Zoom -", "Zoom +", "Lock", "Unlock",
  "Commit", "Undo", "Redo", "Next level", the Inspect buttons and "Inspect: none", "Reset view", "Dismiss tutorial",
  "Hint" (value "none shown" or "level n of 3"), "Campaign", "Daily", "Practice", "Level -", "Level +", "Play level",
  "Replay best solution", "Step", "Stop replay" (position "Step p of n"), the Sound button ("on" or "off"), the summary
  element ("Observatory") and the adjustable elements "Gimbal x", "Gimbal y", "Gimbal z" and "Zoom"; texts "Level n: a
  of b actions left", the status ("Ready", "Aligning", "Won" or "Failed: …") and the stars ("Best: s of 3 stars").
- Level 1 (`docs/games/starlight-surveyors/levels/001.witness.json`): budget 9, tutorial, start pose x 235°, y −20°,
  z 280°, zoom 2.5× (setting 2 of 2), turnable gimbals x and z, one checkpoint and one lens; the certified plan is Turn
  X + (x "240°"), Turn Z - (z "275°"), Zoom - ("2×, setting 1 of 2"), Lock (Unlock reads "1 of 1 checkpoints
  locked"), Commit, spending 3 of 9 actions for 3 of 3 stars, and its replay reads "Step 5 of 5" at the end (feature
  549's pins). Feature 546's announcements: "Gimbal x turned to 240°.", "Zoomed out to 2×, setting 1 of 2.",
  "Checkpoint 1 locked at <pose words>.", and on the win "Every required star sits inside its lens and the
  constellations crystallize. Level won spending 3 turns and zooms, 3 of 3 stars." with the success haptic; a failure
  speaks feature 545's failure explanation ending "Undo the last action or retry the level." with the warning haptic; a
  refusal speaks one sentence with the error haptic (for an Unlock with no checkpoint locked, "That cannot be done
  here (…), or there is nothing to undo or redo.").
- The golden levels are 1, 21, 41, 61 and 81 at quality tiers `level-0`, `level-1` and `level-2`
  (`Packages/ExperiencesRound02/StarlightSurveyors/golden-frames.json`, with the `hero` and `failed` frames; feature
  548); its simulator memory test (12 open–draw–warning–close cycles within 16 MB) is a development signal, not device
  evidence. Reduce Motion and Reduce Flashing (feature 546) hold the twinkle, sparkle, stardust and ray pulse still and
  show the crystallization at once; under Reduce Flashing the blaze and glow fade in over 0.45 s.
- The interface journeys row follows feature 549's `STS` namespace (`STSPlayUITests` and `STSReplayUITests`, serial
  chunk `h4`, launch arguments `-vcResetData -vcSkipWelcome -vcCandidates -openExperience
  r02-g25.starlight-surveyors`) on D1/D2/D3.
- This feature adds no code, visuals or layout: the code-only graphics (geometric constellations crystallizing into a
  radiant planetary instrument), their licensing and the iPhone and iPad layout stay those of features 543, 545, 546
  and 549; simulator proof of the game is features 548 and 549.

## Traceability

| Source item (round2.md R2-G25-10) | Requirement |
|---|---|
| Automation runner (device part) | UA-F13 (superseded here); FR-R02G2510-001 defines its input |
| Acceptance contract | FR-R02G2510-001, 002, 004, 006, 007 |
| Do not launch a device | FR-R02G2510-005 |
| User journeys | User Stories 1 and 2; the journeys row (T-R02G2509-013) |
| Acceptance tests | SC-R02G2510-001, 002, 005 |
| Deterministic tests, error handling | FR-R02G2510-004, 006; Edge Cases |
| Observability | the check's one line per problem and its PASS line; the plan's rows |
| Accessibility | the VoiceOver row (non-gating, P-08), the teaching panel row; FR-R02G2510-003 |
| Copyright/originality | no new visual or audio content; the experience is unchanged |
| Schema migration | none (no saved state changes; the snapshot stays at schema 3) |
| Traceable nonfunctional requirements | the UA-F13 measurements of FR-R02G2510-003; SC-R02G2510-003, 004 |
| Excluded scope | device contact, measured numbers, the campaign script (UA-F13), price, per-game app |
| Content count 82 | a milestone figure; the 100 certified levels of R02-G25-02 stand |

## Excluded Scope

- Any device contact, install, launch, listing or measurement before ImplementationLock-100; any measured device value.
- The campaign script itself (UA-F13) and the 30-minute stress session's execution.
- Updating D3 from iPadOS 26.5; signing, trust, certificates, profiles and every other owner-only step.
- New code, rules, visuals, sound, layout or saved-state schema for Starlight Surveyors; changes to
  `scripts/check_device_rows.py`'s rules.
- The source's price, "no IAP", per-game app target, bundle identifier, scheme and store listing; advertising,
  tracking, accounts or network paths of any kind.
- System accessibility audits (they wait for device testing) and simulator results presented as device evidence.
