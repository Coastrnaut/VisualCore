# Starlight Surveyors — device campaign plan (R02-G25-10, feature 550)

This is the written plan of feature 550 (FR-R02G2510-002 of
[spec.md](../../../specs/550-starlight-surveyors-device-automation-preparation/spec.md)), dated 2026-11-30. These rows
need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and D3 is
not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then every row
is "pending device campaign", and no launch, frame, memory, thermal, latency, sound, haptic, accessibility or layout
number is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of features 548 and
549 (the regression and the interface journeys) is a development signal, not device evidence. The campaign is UA-F13's
`scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page is its human-readable twin
and says the same things. `python3 scripts/check_device_rows.py --experience r02-g25.starlight-surveyors` checks the
definition: its shape, the scenario names against the manifest, the devices against the ledger, and that every deferred
{device} task is covered; `release_check.py` runs it as the step `device-rows-r02-g25`. Runs are short (minutes at most,
no soak) and a longer session is bounded by arithmetic from the short run (owner ruling of 2026-11-13), except the
30-minute round-two stress session that UA-F13 requires, which only the device campaign runs.

## Starlight Surveyors as built

Starlight Surveyors (`r02-g25.starlight-surveyors`, a free candidate until X-R02-G25) is a puzzle of an observatory and
its starlight: the player turns the observatory's three gimbals (x the inner ring, y the middle, z the outer; 5° per
step, x and z wrap, y stops at ±85°), steps the zoom through the level's list, locks the pose at each checkpoint in turn
and commits, so that every designated star lies inside its lens at every locked pose. A turn or a zoom spends one action
of the level's budget; a lock, an unlock and the commit spend nothing. A commit fails for `depth`, `edge`, `aperture`,
`glare` or `unfinished`; undo works while playing and after a failed commit, and a won play is final. The panel has the
header ("Level n: a of b actions left"), the status ("Ready", "Aligning", "Won" or "Failed: …"), the stars ("Best: s of
3 stars"), the tutorial's Dismiss tutorial, Hint (value "none shown" or "level n of 3"), the summary element
("Observatory"), Campaign, Daily, Practice, Level - and Level + with Play level, the Inspect buttons and "Inspect:
none", Reset view, Turn X -, Turn X +, Turn Z - and Turn Z + (and Turn Y on levels where y turns), the adjustable Gimbal
x, Gimbal y, Gimbal z and Zoom elements, Zoom - and Zoom +, Lock, Unlock, Commit, Undo, Redo, Next level, Replay best
solution with Step and Stop replay and the position line ("Step p of n"), and the Sound button ("on" or "off").
On the touch screen (feature 544, `StarlightSurveyorsGestureController`) a drag on a gimbal ring (from 16 points) turns
it one step per 15° swept, previewed by a dashed ghost ring and hollow designated stars, and on release sends
`gimbal.turn` per accepted step; a drag from anything else says "Start on a gimbal ring to turn it" and sends nothing; a
two-finger pinch steps the zoom and sends `zoom.step` when the first finger lifts; a tap on a zoom-dial segment steps to
it (on the current segment it says "The zoom is already at <factor>×") and a 0.5 s press on a segment previews and sends
on release over it; a tap on the next checkpoint's pip sends `checkpoint.lock`, on the last locked pip
`checkpoint.unlock`, and a 0.5 s press previews either; a tap on a star, lens, ring or other pip inspects it; two
fingers otherwise orbit the camera and a double tap on empty space (the plate included) resets the view. Commit, undo
and redo have no gesture. Level 1 (budget 9, gimbals x and z turnable, one checkpoint and one lens) is won by its
certified plan — Turn X + (x "240°"), Turn Z - (z "275°"), Zoom - ("2×, setting 1 of 2"), Lock ("1 of 1 checkpoints
locked"), then Commit — spending 3 of 9 actions for 3 of 3 stars, and the panel's status then reads "Won". A winning
play can be replayed; its replay ends at "Step 5 of 5".
Details: [starlight-surveyors.md](../../architecture/starlight-surveyors.md) (features 541 … 549).

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R02-G25 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R02-G25 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R02-G25 |

Every row runs on D1, D2 and D3, in that order.

## Device scenario set

The campaign runs these 12 scenarios of Starlight Surveyors' manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough`, `hero` and `fixture-level-1-solved` (a stored win restored on the device). The 80
acceptance rows and the other two fixtures of the manifest (`fixture-commit-fails`, `fixture-undo-redo`) stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, charging and
unplugging, the silent switch, the system haptics setting, turning VoiceOver and the text size on and off, turning the
device between orientations, sweeping the gimbal rings, pinching, tapping and pressing the zoom dial and the checkpoint
pips, tapping stars and lenses, the two-finger orbit and double-tapping empty space, listening and feeling, and ending
the app from the app switcher are done by the owner. Each such step is recorded by the campaign as
`BLOCKED_OWNER_ACTION` with its exact steps when it reaches it, never waited for, and the other rows continue.

## Rows

### STS-D1 — Launch and first frame

- **Devices:** D1, D2, D3.
- **Procedure:** open Starlight Surveyors from the catalog with the testing argument, 200 times per device across the
  three host tiers; the campaign records preparation, shader set-up and first present as stage times.
- **Measurements:** `launch`, `first-frame`.
- **Expected outcome:** the experience opens and presents its first frame each time; the stage times are recorded.
- **Pass:** no shader program is compiled after the experience became interactive; stage times recorded for 200 samples
  per device and tier (docs/performance/budgets.md, proposal).
- **Gating:** yes. **Covers:** UA-F13 `launch`, `first-frame`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### STS-D2 — Frame pacing and frame time per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and the golden levels (1, 21, 41, 61, 81) pinned to tiers
  `level-0`, `level-1` and `level-2` in turn, then with automatic levels; the campaign records each frame's interval
  while the gimbals turn, the starlight rays sweep and the constellations crystallize.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`.
- **Expected outcome:** each frame's interval is recorded per pinned tier and per golden level.
- **Pass:** 60 frames per second with automatic levels (a documented 30 frames per second mode is acceptable on the last
  level), 200 samples per device; frame time per pinned tier and per golden level recorded.
- **Gating:** yes. **Covers:** T-R02G2503-012, T-R02G2508-012; UA-F13 `frame-pacing`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### STS-D3 — Memory, thermal state and the round-two stress session

- **Devices:** D1, D2, D3.
- **Procedure:** run the 30-minute round-two stress session of UA-F13 (levels opened, gimbal rings swept and turned, the
  zoom pinched and stepped on the dial, checkpoints locked and unlocked with pip taps and the press preview, stars,
  lenses and rings inspected, plans committed to wins and failures, actions undone and redone, hints shown, the camera
  orbited, levels retried and replayed) on each device in turn; the campaign samples memory, thermal state and the
  quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Expected outcome:** the session completes; memory, thermal state and the quality tier are sampled throughout.
- **Pass:** memory flat within the declared resource budget over the session (the growth rule of feature 192), 200
  samples per device; memory per tier, thermal state and any tier change recorded.
- **Gating:** yes. **Covers:** T-R02G2508-012; UA-F13 `memory`, `thermal`, `stress`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner keeps the device unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### STS-D4 — Touch feel and touch-to-frame latency

- **Devices:** D1, D2, D3.
- **Procedure:** sweep a gimbal ring to preview and send a turn, start a drag off the rings to see it refused, pinch to
  zoom, tap a zoom-dial segment, tap the next checkpoint's pip to lock it and the locked pip to unlock it, hold a press
  on a pip to preview a lock and release over it to send it, tap a star and a lens to inspect them, orbit the camera
  with two fingers and double-tap empty space to reset the view.
- **Measurements:** `touch-to-frame`.
- **Expected outcome:** each gesture previews, sends, refuses or inspects as the pass condition states.
- **Pass:** touch-to-frame latency recorded for 200 samples per device; a drag (from 16 points) on a gimbal ring turns
  it one step per 15 degrees swept, previewed by a dashed ghost ring and hollow designated stars, and sends
  `gimbal.turn` on release only for accepted steps, while a drag from anything else says "Start on a gimbal ring to
  turn it" and sends nothing; a two-finger pinch steps the zoom and sends `zoom.step` when the first finger lifts; a tap
  (travel under 10 points, lifted within 0.5 s) on a zoom-dial segment steps to it (on the current segment it says "The
  zoom is already at <factor>×"); a tap on the next checkpoint's pip locks it and a tap on the last locked pip unlocks
  it, and a press held 0.5 s on a pip previews that lock or unlock and sends it only when released over the same pip; a
  tap on a star, lens, ring or other pip inspects it; two fingers otherwise orbit the camera; a double tap within 0.35 s
  and 22 points on empty space resets the view; every gesture feels immediate to the owner (recorded observation).
- **Gating:** yes. **Covers:** T-R02G2504-012.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner sweeps the rings, pinches, taps and presses the dial and the pips,
  taps stars and lenses, orbits with two fingers and double-taps empty space; the campaign does not synthesise touches
  on hardware.
- **Status:** pending device campaign.

### STS-D5 — Sound heard and haptics felt

- **Devices:** D1, D2, D3.
- **Procedure:** turn Sound on ("Sound: on") and play level 1 to a win and another play to a failure (a commit with the
  designated star outside its lens) with the haptics switch on, including one refused action (Unlock with no checkpoint
  locked, spoken as "That cannot be done here (…)" with the error haptic); observe the ambient sound and the selection,
  success, warning and error haptics with the announcements of feature 546 ("Gimbal x turned to 240°.", "Zoomed out to
  2×, setting 1 of 2.", "Checkpoint 1 locked at <pose words>.", and on a win "Every required star sits inside its lens
  and the constellations crystallize. Level won spending 3 turns and zooms, 3 of 3 stars."); then turn Sound off
  ("Sound: off") and on again.
- **Measurements:** `sound-audible`, `haptics-felt`.
- **Expected outcome:** the ambient sound plays while Sound is on; each announcement is spoken with its haptic.
- **Pass:** the sound is audible only while it is on, the panel is shown and the scene is active, and follows the silent
  switch; the Sound choice is kept after turning it off and on; each planned haptic is felt, the success haptic on the
  win (where the device has no haptic engine, the haptic part is recorded as not applicable); recorded observation.
- **Gating:** yes. **Covers:** T-R02G2506-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner listens and feels, and sets the silent switch and the system haptics
  setting.
- **Status:** pending device campaign.

### STS-D6 — VoiceOver walk-through (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** with VoiceOver on and the largest accessibility text size, turn gimbals x and z with the adjustable
  Gimbal x and Gimbal z elements, step the zoom with the adjustable Zoom element, read the tutorial and press Hint three
  times, commit early to hear a failure explanation and undo it, then Lock and Commit to hear each change and the win;
  replay it.
- **Measurements:** `voiceover-observation`.
- **Expected outcome:** every element is read and every change and the win are spoken.
- **Pass:** every control, the summary element ("Observatory") and the teaching texts (tutorial, hint and failure
  explanation) are read with their label and value; each change ("Gimbal x turned to 240°.", "Zoomed out to 2×, setting
  1 of 2.", "Checkpoint 1 locked at <pose words>.") and the win ("Every required star sits inside its lens and the
  constellations crystallize. Level won spending a turns and zooms, k of 3 stars.") is spoken; recorded observation,
  non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R02G2506-011, T-R02G2505-011 (its VoiceOver part).
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner turns VoiceOver and the text size on and off in Settings and performs
  the walk-through.
- **Status:** pending device campaign.

### STS-D7 — Progress across a real termination

- **Devices:** D1, D2, D3.
- **Procedure:** win level 1, turn Sound off, leave the app to the background, end it from the app switcher, reopen
  Starlight Surveyors; then turn a gimbal and lock on level 2, end the app again and reopen.
- **Measurements:** `progress-kept`.
- **Expected outcome:** after each reopen the experience shows the state it had before the termination.
- **Pass:** level 1 is solved with its stars, level 2 is open, the Sound choice is kept and the replay of level 1 is
  offered (Replay best solution) after the reopen; an unfinished level restores to the same gimbal angles, zoom, locked
  checkpoints and actions left; recorded observation.
- **Gating:** yes. **Covers:** T-R02G2507-013.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner ends the app from the app switcher.
- **Status:** pending device campaign.

### STS-D8 — Panel journeys in the app

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id and the interface journeys of chunk h4 (`STSPlayUITests` and
  `STSReplayUITests` with `-vcResetData -vcSkipWelcome -vcCandidates -openExperience r02-g25.starlight-surveyors`:
  dismiss the tutorial, win level 1 with Turn X + (gimbal x "240°"), Turn Z - (gimbal z "275°"), Zoom - ("2×, setting
  1 of 2"), Lock ("1 of 1 checkpoints locked") and Commit, reading the panel's "Won" and "Best: 3 of 3 stars", replay
  with Replay best solution, Step to "Step 5 of 5" and Stop replay, relaunch with the stars and level 2 kept).
- **Measurements:** `scenarios`, `journeys`.
- **Expected outcome:** the panel shows the texts named in the procedure at each step.
- **Pass:** every scenario of the device set passes; level 1 is won with its certified plan (Turn X +, Turn Z -, Zoom -,
  Lock, Commit; actions left 9 → 8 → 7 → 6) and the panel reads "Won" and "Best: 3 of 3 stars"; the replay ends at
  "Step 5 of 5" won and the progress survives the relaunch.
- **Gating:** yes. **Covers:** T-R02G2509-013.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### STS-D9 — Teaching panel on iPhone and iPad

- **Devices:** D1, D2, D3.
- **Procedure:** on level 1 read the tutorial's four steps, then press Hint three times ("level 1 of 3" to "level 3 of
  3") while the campaign records frame time around each press, commit early to show a failure explanation, and look at
  each text at the default and the largest accessibility text size, in portrait and (D2, D3) landscape.
- **Measurements:** `teaching-layout`, `teaching-legibility`, `hint-frame-cost`.
- **Expected outcome:** the tutorial, hint and failure texts are shown in full over the instrument; frame time around
  each Hint press is recorded.
- **Pass:** the tutorial, hint and failure texts are unclipped and legible over the instrument at the default and the
  largest text size on D1 in portrait and on D2 and D3 in both orientations; frame time around each Hint press recorded
  and within the frame-pacing pass of STS-D2; recorded observation.
- **Gating:** yes. **Covers:** T-R02G2505-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner sets the text size in Settings and turns the device between
  orientations.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R02G2503-012 (feature 543, renderer): frame time per tier on devices — STS-D2.
- T-R02G2504-012 (feature 544, gestures): touch feel and touch-to-frame latency — STS-D4.
- T-R02G2505-011 (feature 545, progression and teaching): panel layout on iPad, the texts' legibility and the hint
  search's frame cost (STS-D9) and VoiceOver (STS-D6).
- T-R02G2506-011 (feature 546, polish and accessibility): sound heard, haptics felt (STS-D5) and the VoiceOver
  walk-through at the largest text size (STS-D6).
- T-R02G2507-013 (feature 547, persistence and replay): progress kept across a real termination — STS-D7.
- T-R02G2508-012 (feature 548, regression): frame time and memory of the golden levels per tier — STS-D2, STS-D3.
- T-R02G2509-013 (feature 549, in the app): the panel journeys on devices — STS-D8.

Features 541 and 542 have no {device} task.
