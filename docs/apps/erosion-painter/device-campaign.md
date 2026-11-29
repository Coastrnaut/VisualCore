# Erosion Painter — device campaign plan (R02-G23-10, feature 530)

This is the written plan of feature 530 (FR-R02G2310-002 of
[spec.md](../../../specs/530-erosion-painter-device-automation-preparation/spec.md)), dated 2026-11-29. These rows
need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and D3 is
not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then every row
is "pending device campaign", and no launch, frame, memory, thermal, latency, sound, haptic or accessibility number is
claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of features 528 and 529 (the
regression and the interface journeys) is a development signal, not device evidence. The campaign is UA-F13's
`scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page is its human-readable twin
and says the same things. `python3 scripts/check_device_rows.py --experience r02-g23.erosion-painter` checks the
definition: its shape, the scenario names against the manifest, the devices against the ledger, and that every deferred
{device} task is covered; `release_check.py` runs it as the step `device-rows-r02-g23`. Runs are short (minutes at most,
no soak) and a longer session is bounded by arithmetic from the short run (owner ruling of 2026-11-13), except the
30-minute round-two stress session that UA-F13 requires, which only the device campaign runs.

## Erosion Painter as built

Erosion Painter (`r02-g23.erosion-painter`, a free candidate until X-R02-G23) is a puzzle of rain and stone: the player
raises and lowers ground, cuts spillways and places rain clouds over a small desert table-land, then runs the erosion,
so that the water carves a target canyon without wearing away the protected ridges or flooding the basin. Every raise,
lower, spillway, rain or clear spends one action; the run spends nothing and ends the level won or failed. A run fails
when a basin pit receives water (flood), when a ridge is worn below its guard (ridge), when more canyon cells than the
tolerance drain elsewhere than their target (drainage) or when a canyon height is off its target by more than the
tolerance (depth); a change of a cell that is not editable or beyond the floor, the ceiling or the reserve, a cloud off
the level's rain sites and any action with no action left are refused. The panel has the four tool buttons (Raise,
Lower, Spillway, Rain), the cursor with Column -, Column +, Row - and Row + and the adjustable column and row, Apply at
cursor, "Inspect: none" with the inspected cell's words, the preview's verdict, Raise, Lower, Spillway, Rain, Clear
rain, Epoch - and Epoch + with the adjustable shown epoch, Run, Undo, Redo, Next level, Reset view, the tutorial's
Dismiss tutorial, Show a hint, the failure explanation, Campaign, Daily, Practice, Level - and Level + with Play level,
Replay best solution with Step and Stop replay, the Sound toggle and the summary element ("Terrain").
On the touch screen (feature 524, `ErosionPainterGestureController`) a press on a cell previews the current tool's
change (raise, lower, spillway or rain) with the kernel's own erosion report drawn as dashed ghost streaks and sends it
on release over the same cell; a press on a placed cloud previews and sends its clear; a drag of a placed cloud to
another rain site previews the move (clear, then rain) and sends both only when the kernel accepts both (a fixed cloud
does not move); a tap on a cell the tool cannot change inspects it and a second tap clears the inspection; a tap or a
scrub on the ledger gauge shows the epoch under the finger (`erosion.show`, presentation only); a gesture outside play
explains in words why nothing happens; two fingers orbit the camera and a double tap on empty space restores the
authored view. Level 1 is won by its certified plan, one action — one spillway at column 3, row 2 — then Run, with
3 of 3 stars, and the panel's status then reads "Won" (`ErosionPainterPresenter`). A winning play can be replayed.
Details: [erosion-painter.md](../../architecture/erosion-painter.md) (features 521 … 529).

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R02-G23 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R02-G23 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R02-G23 |

Every row runs on D1, D2 and D3, in that order.

## Device scenario set

The campaign runs these 12 scenarios of Erosion Painter's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough`, `hero` and `fixture-level-1-solved` (a stored win restored on the device). The 80
acceptance rows and the other two fixtures of the manifest (`fixture-run-fails`, `fixture-undo-redo`) stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, charging and
unplugging, the silent switch, the system haptics setting, turning VoiceOver and the text size on and off, pressing
cells and placed clouds, dragging a cloud between rain sites, tapping and scrubbing the ledger gauge, double-tapping
empty space and the two-finger orbit, listening and feeling, and ending the app from the app switcher are done by the
owner. Each such step is recorded by the campaign as `BLOCKED_OWNER_ACTION` with its exact steps when it reaches it,
never waited for, and the other rows continue.

## Rows

### ERO-D1 — Launch and first frame

- **Devices:** D1, D2, D3.
- **Procedure:** open Erosion Painter from the catalog with the testing argument, 200 times per device across the
  three host tiers; the campaign records preparation, shader set-up and first present as stage times.
- **Measurements:** `launch`, `first-frame`.
- **Pass:** no shader program is compiled after the experience became interactive; stage times recorded for 200 samples
  per device and tier (docs/performance/budgets.md, proposal).
- **Gating:** yes. **Covers:** UA-F13 `launch`, `first-frame`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### ERO-D2 — Frame pacing and frame time per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and the golden levels (1, 21, 41, 61, 81) pinned to tiers
  0, 1 and 2 in turn, then with automatic levels; the campaign records each frame's interval while the erosion epochs,
  the water streaks and the rain play.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`.
- **Pass:** 60 frames per second with automatic levels (a documented 30 frames per second mode is acceptable on the last
  level), 200 samples per device; frame time per pinned tier and per golden level recorded.
- **Gating:** yes. **Covers:** T-R02G2303-012, T-R02G2308-012; UA-F13 `frame-pacing`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### ERO-D3 — Memory, thermal state and the round-two stress session

- **Devices:** D1, D2, D3.
- **Procedure:** run the 30-minute round-two stress session of UA-F13 (levels opened, ground raised and lowered,
  spillways cut and clouds placed and cleared with the ghost-streak preview, clouds dragged between rain sites, the
  erosion run, the ledger gauge scrubbed, cells inspected, actions undone and redone, the camera orbited, levels retried
  and replayed) on each device in turn; the campaign samples memory, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** memory flat within the declared resource budget over the session (the growth rule of feature 192), 200
  samples per device; memory per tier, thermal state and any tier change recorded.
- **Gating:** yes. **Covers:** T-R02G2308-012; UA-F13 `memory`, `thermal`, `stress`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner keeps the device unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### ERO-D4 — Touch feel and touch-to-frame latency

- **Devices:** D1, D2, D3.
- **Procedure:** press a cell with each tool (raise, lower, spillway, rain) to preview the change with the ghost streaks
  and release it over the same cell to send it, press a placed cloud to clear it, drag a placed cloud to another rain
  site, tap a cell the tool cannot change to inspect it, tap and scrub along the ledger gauge to show an epoch,
  double-tap empty space to reset the view and orbit the camera with two fingers.
- **Measurements:** `touch-to-frame`.
- **Pass:** touch-to-frame latency recorded for 200 samples per device; a tap (travel under 10 points, lifted within 0.5
  s) on a cell sends the current tool's change and on a placed cloud its clear, each exactly once and only when released
  over the same cell (a refused change is sent once so its refusal is shown); a drag (from 16 points) of a placed cloud
  released on another rain site moves it only when both the clear and the rain are accepted; a tap on a cell the tool
  cannot change inspects it; a tap or scrub along the ledger gauge shows each epoch under the finger; a double tap
  within 0.35 s and 22 points resets the view; every gesture feels immediate to the owner (recorded observation).
- **Gating:** yes. **Covers:** T-R02G2304-012.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner presses cells and placed clouds, drags a cloud between rain sites,
  taps and scrubs the gauge, double-taps empty space and orbits with two fingers; the campaign does not synthesise
  touches on hardware.
- **Status:** pending device campaign.

### ERO-D5 — Sound heard and haptics felt

- **Devices:** D1, D2, D3.
- **Procedure:** turn the Sound toggle on and play level 1 to a win (one spillway at column 3, row 2, then Run) and to
  a failure (an immediate run) with the haptics switch on, including one refused action (a rain cloud on a cell that is
  not a rain site, which the rules refuse); observe the ambient sound and the selection, success, warning and error
  haptics, with the announcements of feature 526 ("Spillway cut at (c, r).", and on a win "The water carves the target
  canyon. Level won spending 1 action, 3 of 3 stars." with the success haptic).
- **Measurements:** `sound-audible`, `haptics-felt`.
- **Pass:** the sound is audible only while it is on, the panel is shown and the scene is active, and follows the silent
  switch; each planned haptic is felt, the success haptic with the win (where the device has no haptic engine, the
  haptic part is recorded as not applicable); recorded observation.
- **Gating:** yes. **Covers:** T-R02G2306-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner listens and feels, and sets the silent switch and the system haptics
  setting.
- **Status:** pending device campaign.

### ERO-D6 — VoiceOver walk-through (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** with VoiceOver on and the largest accessibility text size, move the cursor with the adjustable column
  and row, choose the Spillway tool and apply it at the cursor, place and clear a rain cloud, show an epoch with the
  adjustable shown epoch, inspect a cell and run the erosion with Run to hear each change and the win; replay it.
- **Measurements:** `voiceover-observation`.
- **Pass:** every control and the summary element are read with their label and value; each change ("Spillway cut at
  (c, r).", "Rain cloud placed at (c, r).", "Rain cloud cleared from (c, r).") and the win ("The water carves the
  target canyon. Level won spending a actions, k of 3 stars.") is spoken; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R02G2306-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner turns VoiceOver and the text size on and off in Settings and performs
  the walk-through.
- **Status:** pending device campaign.

### ERO-D7 — Progress across a real termination

- **Devices:** D1, D2, D3.
- **Procedure:** win level 1, leave the app to the background, end it from the app switcher, reopen Erosion Painter.
- **Measurements:** `progress-kept`.
- **Pass:** level 1 is solved with its stars, level 2 is open and the replay of level 1 is offered after the reopen; an
  unfinished level restores to the same edits, clouds, actions left and records; recorded observation.
- **Gating:** yes. **Covers:** T-R02G2307-012.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner ends the app from the app switcher.
- **Status:** pending device campaign.

### ERO-D8 — Panel journeys in the app

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id and the interface journeys of chunk f4 (`EROPlayUITests` and
  `EROReplayUITests`: win level 1 with Column + and Row + to column 3, row 2, Spillway and Run, reading the panel's
  win text, replay, relaunch).
- **Measurements:** `scenarios`, `journeys`.
- **Pass:** every scenario of the device set passes; level 1 is won with its certified plan (one spillway at column 3,
  row 2, then the run) and the panel reads "Won" and "Best: 3 of 3 stars"; the replay ends won and the progress
  survives the relaunch.
- **Gating:** yes. **Covers:** T-R02G2309-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R02G2303-012 (feature 523, renderer): frame time per tier on devices — ERO-D2.
- T-R02G2304-012 (feature 524, gestures): touch feel and touch-to-frame latency — ERO-D4.
- T-R02G2306-011 (feature 526, polish and accessibility): sound heard, haptics felt (ERO-D5) and the VoiceOver
  walk-through at the largest text size (ERO-D6).
- T-R02G2307-012 (feature 527, persistence): progress kept across a real termination — ERO-D7.
- T-R02G2308-012 (feature 528, regression): frame time and memory of the golden levels per tier — ERO-D2, ERO-D3.
- T-R02G2309-011 (feature 529, in the app): the panel journeys on devices — ERO-D8.

Features 521, 522 and 525 have no {device} task.
