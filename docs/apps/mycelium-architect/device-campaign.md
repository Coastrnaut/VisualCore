# Mycelium Architect — device campaign plan (R02-G22-10, feature 520)

This is the written plan of feature 520 (FR-R02G2210-002 of
[spec.md](../../../specs/520-mycelium-architect-device-automation-preparation/spec.md)), dated 2026-11-28. These rows
need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and D3 is
not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then every row
is "pending device campaign", and no launch, frame, memory, thermal, latency, sound, haptic or accessibility number is
claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of features 518 and 519 (the
regression and the interface journeys) is a development signal, not device evidence. The campaign is UA-F13's
`scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page is its human-readable twin
and says the same things. `python3 scripts/check_device_rows.py --experience r02-g22.mycelium-architect` checks the
definition: its shape, the scenario names against the manifest, the devices against the ledger, and that every deferred
{device} task is covered; `release_check.py` runs it as the step `device-rows-r02-g22`. Runs are short (minutes at most,
no soak) and a longer session is bounded by arithmetic from the short run (owner ruling of 2026-11-13), except the
30-minute round-two stress session that UA-F13 requires, which only the device campaign runs.

## Mycelium Architect as built

Mycelium Architect (`r02-g22.mycelium-architect`, a free candidate until X-R02-G22) is a puzzle of living fungal
networks: the player seeds filaments from a root, places nutrients that pull growth toward them and blockers that turn
it away from toxin, then runs the growth pulses, so that the glowing veins join every terminal within a branch-weight
limit without touching toxin or running out of nutrient. Every nutrient, blocker, clear, seed or unseed spends one
action; the run spends nothing and ends the level won or failed. A run fails when a tip grows into toxin (toxic), when a
step would take the branch weight above the nutrient budget (starved), when a terminal is not reached (unreached) or
when the network is above its weight limit (overweight); a placement off the level's sites or beyond its nutrient or
blocker limit, a change of a locked starting seed, a seed beyond the seed limit and any action with no action left are
refused. The panel has the cursor with the adjustable Column and Row controls, the adjustable Direction control,
Nutrient, Blocker, Clear, Seed, Unseed, the Nutrient tool and Blocker tool buttons, Place at cursor, Inspect cursor
with the inspected cell's words, the preview's verdict, the adjustable Pulse control, Run, Undo, Redo, Next level,
Reset view, the tutorial's Dismiss tutorial, Show a hint, the failure explanation, Campaign, Daily, Practice, the level
stepper with Play level, Replay best solution with Step and Stop, the Sound toggle and the summary element ("Network").
On the touch screen (feature 514, `MyceliumArchitectGestureController`) a tap on an empty site places the chosen tool's
nutrient or blocker and a tap on a placed item clears it, each previewed while pressed with the kernel's own growth
report drawn as dashed ghost veins and sent on release over the same cell; a drag from the root (from 16 points, with a
cast travel of at least 0.5 of the board fit scale) previews and sets a seed in the dragged direction; a drag of a
sprout released on the root unseeds it; a tap or a drag on the weight gauge shows the pulse under the finger
(`growth.show`, presentation only); a tap on another cell inspects it and a second tap clears the inspection; a
gesture outside play explains in words why nothing happens; two fingers orbit the camera and a double tap on empty space
restores the authored view. Level 1 is won by its certified plan, one action — one seed east from the root ("direction
east, 3 of 8") — then Run, with 3 of 3 stars, and the panel then says "Every terminal was reached and opened."
(`MyceliumArchitectPresenter`). A winning play can be replayed. Details:
[mycelium-architect.md](../../architecture/mycelium-architect.md) (features 511 … 519).

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R02-G22 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R02-G22 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R02-G22 |

Every row runs on D1, D2 and D3, in that order.

## Device scenario set

The campaign runs these 12 scenarios of Mycelium Architect's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough`, `hero` and `fixture-level-1-solved` (a stored win restored on the device). The 80
acceptance rows and the other two fixtures of the manifest (`fixture-run-fails`, `fixture-undo-redo`) stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, charging and
unplugging, the silent switch, the system haptics setting, turning VoiceOver and the text size on and off, tapping
sites, placed items and cells, dragging from the root and back onto it, dragging along the weight gauge,
double-tapping empty space and the two-finger orbit, listening and feeling, and ending the app from the app switcher
are done by the owner. Each such step is recorded by the campaign as `BLOCKED_OWNER_ACTION` with its exact steps when
it reaches it, never waited for, and the other rows continue.

## Rows

### MYC-D1 — Launch and first frame

- **Devices:** D1, D2, D3.
- **Procedure:** open Mycelium Architect from the catalog with the testing argument, 200 times per device across the
  three host tiers; the campaign records preparation, shader set-up and first present as stage times.
- **Measurements:** `launch`, `first-frame`.
- **Pass:** no shader program is compiled after the experience became interactive; stage times recorded for 200 samples
  per device and tier (docs/performance/budgets.md, proposal).
- **Gating:** yes. **Covers:** UA-F13 `launch`, `first-frame`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### MYC-D2 — Frame pacing and frame time per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and the golden levels (1, 21, 41, 61, 81) pinned to tiers
  0, 1 and 2 in turn, then with automatic levels; the campaign records each frame's interval while the growth pulses
  play.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`.
- **Pass:** 60 frames per second with automatic levels (a documented 30 frames per second mode is acceptable on the last
  level), 200 samples per device; frame time per pinned tier and per golden level recorded.
- **Gating:** yes. **Covers:** T-R02G2203-012, T-R02G2208-012; UA-F13 `frame-pacing`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

### MYC-D3 — Memory, thermal state and the round-two stress session

- **Devices:** D1, D2, D3.
- **Procedure:** run the 30-minute round-two stress session of UA-F13 (levels opened, nutrients and blockers placed and
  cleared on sites with the ghost-vein preview, seeds dragged from the root and sprouts dragged back, the growth run,
  the weight gauge scrubbed, cells inspected, actions undone and redone, the camera orbited, levels retried and
  replayed) on each device in turn; the campaign samples memory, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** memory flat within the declared resource budget over the session (the growth rule of feature 192), 200
  samples per device; memory per tier, thermal state and any tier change recorded.
- **Gating:** yes. **Covers:** T-R02G2208-012; UA-F13 `memory`, `thermal`, `stress`.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner keeps the device unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### MYC-D4 — Touch feel and touch-to-frame latency

- **Devices:** D1, D2, D3.
- **Procedure:** tap an empty site with the nutrient tool and with the blocker tool to place them, tap a placed item to
  clear it (each previewed with the ghost veins while pressed), drag from the root to seed a filament in the dragged
  direction, drag a sprout back onto the root to unseed it, tap and drag along the weight gauge to scrub the shown
  pulse, tap another cell to inspect it, double-tap empty space to reset the view and orbit the camera with two
  fingers.
- **Measurements:** `touch-to-frame`.
- **Pass:** touch-to-frame latency recorded for 200 samples per device; a tap (travel under 10 points, lifted within 0.5
  s) on an empty site places the chosen tool's item and on a placed item clears it, only when released over the same
  cell; a drag (from 16 points) from the root sets a seed when its cast travel reaches 0.5 of the board fit scale; a
  sprout dragged back onto the root unseeds its direction; a drag along the weight gauge shows each pulse it crosses; a
  tap on another cell inspects it; a double tap within 0.35 s and 22 points resets the view; every gesture feels
  immediate to the owner (recorded observation).
- **Gating:** yes. **Covers:** T-R02G2204-012.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner taps sites and cells, drags from the root and back onto it, drags
  along the gauge, double-taps empty space and orbits with two fingers; the campaign does not synthesise touches on
  hardware.
- **Status:** pending device campaign.

### MYC-D5 — Sound heard and haptics felt

- **Devices:** D1, D2, D3.
- **Procedure:** turn the Sound toggle on and play a level to a win and to a failure with the haptics switch on,
  including one refused action (a nutrient beyond the level's limit, which the rules refuse); observe the ambient sound
  and the selection, success, warning and error haptics, with the announcements of feature 516 ("Nutrient placed at
  (c, r).", "Filament seeded to the <direction>.", and on a win "Every terminal reached within the limits. Level won
  spending 1 action, 3 of 3 stars.").
- **Measurements:** `sound-audible`, `haptics-felt`.
- **Pass:** the sound is audible only while it is on, the panel is shown and the scene is active, and follows the silent
  switch; each planned haptic is felt (where the device has no haptic engine, the haptic part is recorded as not
  applicable); recorded observation.
- **Gating:** yes. **Covers:** T-R02G2206-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner listens and feels, and sets the silent switch and the system haptics
  setting.
- **Status:** pending device campaign.

### MYC-D6 — VoiceOver walk-through (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** with VoiceOver on and the largest accessibility text size, move the cursor with the adjustable Column
  and Row controls, place a nutrient, choose a direction with the adjustable Direction control and seed it, scrub the
  pulse with the adjustable Pulse control, inspect a cell and run the growth with Run to hear each change and the win;
  replay it.
- **Measurements:** `voiceover-observation`.
- **Pass:** every control and the summary element are read with their label and value; each placement ("Nutrient
  placed at (c, r)."), seed ("Filament seeded to the <direction>.") and the win ("Every terminal reached within the
  limits. Level won spending a actions, k of 3 stars.") is spoken; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R02G2206-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner turns VoiceOver and the text size on and off in Settings and performs
  the walk-through.
- **Status:** pending device campaign.

### MYC-D7 — Progress across a real termination

- **Devices:** D1, D2, D3.
- **Procedure:** win level 1, leave the app to the background, end it from the app switcher, reopen Mycelium Architect.
- **Measurements:** `progress-kept`.
- **Pass:** level 1 is solved with its stars, level 2 is open and the replay of level 1 is offered after the reopen; an
  unfinished level restores to the same placements, seeds, actions left and records; recorded observation.
- **Gating:** yes. **Covers:** T-R02G2207-012.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's). The owner ends the app from the app switcher.
- **Status:** pending device campaign.

### MYC-D8 — Panel journeys in the app

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id and the interface journeys of chunk e4 (`MYCPlayUITests` and
  `MYCReplayUITests`: win level 1 with Direction + to east, Seed and Run, reading the panel's win text, replay,
  relaunch).
- **Measurements:** `scenarios`, `journeys`.
- **Pass:** every scenario of the device set passes; level 1 is won with its certified plan (one seed east from the
  root, "direction east, 3 of 8", then the run) and the panel reads "Every terminal was reached and opened." and
  "Best: 3 of 3 stars"; the replay ends won and the progress survives the relaunch.
- **Gating:** yes. **Covers:** T-R02G2209-011.
- **Owner steps:** the owner has the device in hand, unlocked, trusted and charged; the automation build is installed by
  the campaign (signing is the owner's).
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R02G2203-012 (feature 513, renderer): frame time per tier on devices — MYC-D2.
- T-R02G2204-012 (feature 514, gestures): touch feel and touch-to-frame latency — MYC-D4.
- T-R02G2206-011 (feature 516, polish and accessibility): sound heard, haptics felt (MYC-D5) and the VoiceOver
  walk-through at the largest text size (MYC-D6).
- T-R02G2207-012 (feature 517, persistence): progress kept across a real termination — MYC-D7.
- T-R02G2208-012 (feature 518, regression): frame time and memory of the golden levels per tier — MYC-D2, MYC-D3.
- T-R02G2209-011 (feature 519, in the app): the panel journeys on devices — MYC-D8.

Features 511, 512 and 515 have no {device} task.
