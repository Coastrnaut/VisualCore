# Crystal Quarry — device campaign plan (R02-G24-10, feature 540)

This is the written plan of feature 540 (FR-R02G2410-002 of
[spec.md](../../../specs/540-crystal-quarry-device-automation-preparation/spec.md)), dated 2026-11-29. These rows
need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and D3 is
not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then every row
is "pending device campaign", and no launch, frame, memory, thermal, latency, sound, haptic or accessibility number is
claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of features 538 and 539 (the
regression and the interface journeys) is a development signal, not device evidence. The campaign is UA-F13's
`scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page is its human-readable twin
and says the same things. `python3 scripts/check_device_rows.py --experience r02-g24.crystal-quarry` checks the
definition: its shape, the scenario names against the manifest, the devices against the ledger, and that every deferred
{device} task is covered; `release_check.py` runs it as the step `device-rows-r02-g24`. Runs are short (minutes at most,
no soak) and a longer session is bounded by arithmetic from the short run (owner ruling of 2026-11-13), except the
30-minute round-two stress session that UA-F13 requires, which only the device campaign runs.

## Crystal Quarry as built

Crystal Quarry (`r02-g24.crystal-quarry`, a free candidate until X-R02-G24) is a puzzle of rock and buried gems: the
player chooses cleavage planes, plans splits of the rock's convex chunks along them and lifts loose pieces away, then
commits the plan, so that every target gem node lies open to the air while the rock left behind still stands on its
bed. A split and a lift each spend one action of the level's budget; a take-back (Unsplit, Unlift) never refunds; the
commit spends nothing and ends the level won or failed. A commit fails when a split costs more than the energy left
(energy), when a split crosses a critical seam or a lifted piece holds a critical node (gem), when a remaining piece is
unsupported (collapse) or when a target is not exposed (buried); an action the change rule forbids and a split or lift
with no action left are refused. The panel has the header ("Level n: a of b actions left"), the plan line, the status
("Ready", "Planning", "Won" or "Failed: " with the failure), the tutorial's Dismiss tutorial, Hint, the summary element
("Quarry"), Campaign, Daily, Practice, Level - and Level + with Play level, Inspect at cursor and "Inspect: none" with
the inspected cell's words, Reset view, the cursor with Column -, Column +, Row - and Row + and the adjustable column
and row, Plane -, Plane + and Rotate with the selected plane, Split, Unsplit, Lift, Unlift, Commit, Undo, Redo, Next
level, Replay best solution with Step and Stop replay and the position line ("Step p of n"), and the Sound toggle.
On the touch screen (feature 534, `CrystalQuarryGestureController`) a cleavage stroke across the slab (a drag of 16
points or more from a cell while playing) snaps to a plane, previews that plane's select and split and on release sends
`plane.select` then `cell.split` when the kernel accepts them (a refused stroke explains why, "Ambiguous direction"
within 5° of a sector boundary, "Start the stroke on the slab" off it); a tap on a loose piece lifts it and a tap on a
lifted piece puts it back (`cell.lift`, `cell.unlift`); a press held 0.5 s on a loose piece previews that lift or unlift
and sends it on release over the same piece; a tap on a gem or a bedrock cell inspects it ("Bedrock stays" for a held
press on bedrock); a gesture outside play explains in words why nothing happens; two fingers orbit the camera and a
double tap on empty space restores the authored view. Level 1 (5 × 4 cells, budget 9) is won by its certified plan,
two actions — `split (2, 0)` on the default plane, `lift (2, 0)` — then the commit, with 3 of 3 stars, and the panel's
status then reads "Won" (`CrystalQuarryPresenter`). A winning play can be replayed.
Details: [crystal-quarry.md](../../architecture/crystal-quarry.md) (features 531 … 539).

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R02-G24 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R02-G24 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R02-G24 |

Every row runs on D1, D2 and D3, in that order.

## Device scenario set

The campaign runs these 12 scenarios of Crystal Quarry's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough`, `hero` and `fixture-level-1-solved` (a stored win restored on the device). The 80
acceptance rows and the other two fixtures of the manifest (`fixture-commit-fails`, `fixture-undo-redo`) stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, charging and
unplugging, the silent switch, the system haptics setting, turning VoiceOver and the text size on and off, drawing
cleavage strokes across the slab, tapping and holding loose pieces, tapping gems and bedrock cells, double-tapping
empty space and the two-finger orbit, listening and feeling, and ending the app from the app switcher are done by the
owner. Each such step is recorded by the campaign as `BLOCKED_OWNER_ACTION` with its exact steps when it reaches it,
never waited for, and the other rows continue.

## Rows

### CQ-D1 — Launch and first frame

- **Devices:** D1, D2, D3.
- **Procedure:** open Crystal Quarry from the catalog with the testing argument, 200 times per device across the three
  host tiers; the campaign records preparation, shader set-up and first present as stage times.
- **Measurements:** `launch`, `first-frame`.
- **Pass:** no shader program is compiled after the experience became interactive; stage times recorded for 200 samples
  per device and tier (docs/performance/budgets.md, proposal).
- **Gating:** yes. **Covers:** UA-F13 `launch`, `first-frame`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### CQ-D2 — Frame pacing and frame time per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and the golden levels (1, 21, 41, 61, 81) pinned to tiers
  0, 1 and 2 in turn, then with automatic levels; the campaign records each frame's interval while the slab, its pieces
  and gems, the plane preview and the lifts play.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`.
- **Pass:** 60 frames per second with automatic levels (a documented 30 frames per second mode is acceptable on the last
  level), 200 samples per device; frame time per pinned tier and per golden level recorded.
- **Gating:** yes. **Covers:** T-R02G2403-012, T-R02G2408-012; UA-F13 `frame-pacing`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### CQ-D3 — Memory, thermal state and the round-two stress session

- **Devices:** D1, D2, D3.
- **Procedure:** run the 30-minute round-two stress session of UA-F13 (levels opened, planes selected and rotated,
  cleavage strokes previewed and sent, pieces lifted and put back, splits and lifts taken back, plans committed, gems
  and bedrock cells inspected, actions undone and redone, the camera orbited and reset, levels retried and replayed) on
  each device in turn; the campaign samples memory, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** memory flat within the declared resource budget over the session (the growth rule of feature 192), 200
  samples per device; memory per tier, thermal state and any tier change recorded.
- **Gating:** yes. **Covers:** T-R02G2408-012; UA-F13 `memory`, `thermal`, `stress`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner keeps the device unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### CQ-D4 — Touch feel and touch-to-frame latency

- **Devices:** D1, D2, D3.
- **Procedure:** draw a cleavage stroke across the slab from a cell to preview a plane's select and split and release it
  to send them; tap a loose piece to lift it and tap it again to put it back; hold a press 0.5 s on a loose piece to
  preview its lift or unlift and release it over the same piece to send it; tap a gem and a bedrock cell to inspect
  them; double-tap empty space to reset the view and orbit the camera with two fingers.
- **Measurements:** `touch-to-frame`.
- **Pass:** touch-to-frame latency recorded for 200 samples per device; a stroke (from 16 points) released on a plane
  the kernel accepts sends `plane.select` (omitted when that plane is already selected) then `cell.split` exactly once,
  and a refused or ambiguous stroke sends nothing and explains why; a tap (travel under 10 points, lifted within 0.5 s)
  on a loose piece sends its lift or unlift exactly once and only when released over the same piece (a refused toggle is
  sent once so its refusal is shown); a held press sends only when its preview showed and it is released over the same
  piece; a tap on a gem or a bedrock cell inspects it; a double tap within 0.35 s and 22 points resets the view; every
  gesture feels immediate to the owner (recorded observation).
- **Gating:** yes. **Covers:** T-R02G2404-012.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner draws strokes across the slab, taps and holds loose pieces, taps gems
  and bedrock cells, double-taps empty space and orbits with two fingers; the campaign does not synthesise touches on
  hardware.
- **Status:** pending device campaign.

### CQ-D5 — Sound heard and haptics felt

- **Devices:** D1, D2, D3.
- **Procedure:** turn the Sound toggle on and play level 1 to a win (`split (2, 0)` on the default plane, `lift (2, 0)`,
  then Commit) and to a failure (an immediate Commit, the target buried) with the haptics switch on, including one
  refused action (a split with no actions left, which the rules refuse); observe the ambient loop, the cursor audition
  and the selection, success, warning and error haptics, with the announcements of feature 536 ("Lifted piece p.", and
  on the win "The slate parts and every target gem is exposed. Level won spending 2 actions, 3 of 3 stars." with the
  success haptic).
- **Measurements:** `sound-audible`, `haptics-felt`.
- **Pass:** the sound is audible only while it is on, the panel is shown and the scene is active, and follows the silent
  switch; each planned haptic is felt, the success haptic with the win (where the device has no haptic engine, the
  haptic part is recorded as not applicable); recorded observation.
- **Gating:** yes. **Covers:** T-R02G2406-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner listens and feels, and sets the silent switch and the system haptics
  setting.
- **Status:** pending device campaign.

### CQ-D6 — VoiceOver walk-through (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** with VoiceOver on and the largest accessibility text size, move the cursor with the adjustable column
  and row, select a plane with Plane + and Plane -, split the cursor's piece with Split, lift it with Lift and take the
  lift back with Unlift, inspect the cursor's cell with Inspect at cursor and commit the plan with Commit to hear each
  change and the win; replay it with Replay best solution, Step and Stop replay.
- **Measurements:** `voiceover-observation`.
- **Pass:** every control and the summary element ("Quarry") are read with their label and value; each change ("Split n:
  <plane words> across piece p, cost c of e energy left.", "Lifted piece p.", "Put back piece p.") and the win ("The
  slate parts and every target gem is exposed. Level won spending a actions, k of 3 stars.") is spoken; recorded
  observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R02G2406-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner turns VoiceOver and the text size on and off in Settings and performs
  the walk-through.
- **Status:** pending device campaign.

### CQ-D7 — Progress across a real termination

- **Devices:** D1, D2, D3.
- **Procedure:** win level 1, leave the app to the background, end it from the app switcher, reopen Crystal Quarry.
- **Measurements:** `progress-kept`.
- **Pass:** level 1 is solved with its stars, level 2 is open and the replay of level 1 is offered after the reopen; an
  unfinished level restores to the same plan (selected plane, splits and lifts), actions left and records; recorded
  observation.
- **Gating:** yes. **Covers:** T-R02G2407-012.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner ends the app from the app switcher.
- **Status:** pending device campaign.

### CQ-D8 — Panel journeys in the app

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id and the interface journeys of chunk g4 (`CQPlayUITests` and
  `CQReplayUITests`: dismiss the tutorial, win level 1 with Column + to column 3 of 5 (row 1 of 4, plane 1 of 3
  unchanged), Split, Lift and Commit, reading the panel's win text, replay with Replay best solution, Step and Stop
  replay, relaunch).
- **Measurements:** `scenarios`, `journeys`.
- **Pass:** every scenario of the device set passes; level 1 is won with its certified plan (`split (2, 0)`, `lift (2,
  0)`, then the commit) and the panel reads "Won" and "Best: 3 of 3 stars"; the replay ends won and returns to the
  campaign; the stars and level 2 survive the relaunch.
- **Gating:** yes. **Covers:** T-R02G2409-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R02G2403-012 (feature 533, renderer): frame time per tier on devices — CQ-D2.
- T-R02G2404-012 (feature 534, gestures): touch feel and touch-to-frame latency — CQ-D4.
- T-R02G2406-011 (feature 536, polish and accessibility): sound heard, haptics felt (CQ-D5) and the VoiceOver
  walk-through at the largest text size (CQ-D6).
- T-R02G2407-012 (feature 537, persistence and replay): progress kept across a real termination — CQ-D7.
- T-R02G2408-012 (feature 538, regression): frame time and memory of the golden levels per tier — CQ-D2, CQ-D3.
- T-R02G2409-011 (feature 539, in the app): the panel journeys on devices — CQ-D8.

Features 531, 532 and 535 have no {device} task.
