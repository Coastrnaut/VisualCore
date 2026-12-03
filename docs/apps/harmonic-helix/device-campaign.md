# Harmonic Helix — device campaign plan (R03-G01-10)

This is the written plan of R03-G01-10 (FR-R03G0110-009 of
[spec.md](../../../specs/r03-g01-10-implementation-lock-and-device-read/spec.md), research R6), dated 2026-12-03. These
rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and
D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then
every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout number
is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G01-09 and
R03-G01-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g01.harmonic-helix` checks the definition: its shape, the scenario names against the manifest, the devices against
the ledger, and that every open [device] task of `specs/r03-g01-0[1-9]-*` is covered; `release_check.py` runs it as the
step `device-rows-r03-g01`. Runs are short (minutes at most, no soak) and a longer session is bounded by arithmetic from
the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a round-three
game on D3, which only the device campaign runs.

## Harmonic Helix as built

Harmonic Helix (`r03-g01.harmonic-helix`, premium, a candidate until X-R03-G01) asks the player to adjust phase offsets
so that up to three spirals touch fixed target rings. Each spiral is shaped by dials (up to six, 64 steps each); a turn
of a dial spends one move, Undo, Redo and Restart are free, and Check (Commit on the panel) tests whether every spiral
threads its rings in order, from the bottom up. The 100 levels come in 5 bands of 20 with a certified witness each; four
quality tiers (`level-0` … `level-3`) keep the same colour roles at a lower cost, chosen by a quality governor. On the
touch screen a drag along a spiral previews one step per 24 points and applies one turn on release; a drag elsewhere
orbits the camera, a pinch changes its distance and a double tap on empty space resets the view; a hardware keyboard and
VoiceOver's adjustable dial elements reach the same actions. A solve in normal play keeps its winning actions, which can
be watched step by step. Opening it needs the premium unlock; the device campaign uses the testing entitlement argument,
never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G01 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G01 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G01 |

Every row runs on D1, D2 and D3, in that order, except HH-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Harmonic Helix's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough` and `hero`. The 80 acceptance rows (`acceptance-01` … `acceptance-80`) and the 50
fault cases (`fault-01` … `fault-50`) of the manifest stay simulator-only: they are pure rule outcomes, which the host
and the simulator already prove and which a device cannot change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, installing the
automation build, charging and unplugging, turning VoiceOver, the text size, Reduce Motion, Reduce Flashing,
Differentiate Without Color and airplane mode on and off, connecting a hardware keyboard, dragging, pinching and
tapping, and ending the app from the app switcher are done by the owner. Each such step is recorded by the campaign as
`BLOCKED_OWNER_ACTION` with its exact steps when it reaches it, never waited for, and the other rows continue. No
purchase is made: the entitlement comes from the testing argument.

## Rows

### HH-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Harmonic Helix from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g01.harmonic-helix), 200 times per device across the four tiers level-0 … level-3; the
  campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the four pinned GLSL ES 3.00 programs
  compile during preparation); stage times recorded for 200 samples per device and tier (docs/performance/budgets.md,
  proposal). Without the entitlement the session is refused with notEntitled, nothing is prepared or drawn and the
  shared paywall is shown instead of the game; no purchase is made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### HH-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and a band-5 level (levels 81 … 100) pinned to tiers
  level-0, level-1, level-2 and level-3 in turn, then with automatic tiers (the quality governor); the campaign records
  each frame's interval and the memory footprint per tier while spirals turn, rings light and the solve celebration
  plays, and the owner looks at the lit picture on the device screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier; the
  lit frame's cost per tier is the presented-frame interval (time on the graphics processor is not observable on this
  rendering path, docs/performance/budgets.md); the colour roles are the same on every tier and tier 3 shows no glow and
  no iridescence (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0104-016, T-R03G0105-018, T-R03G0109-021.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### HH-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, spirals dragged and dials stepped, plays committed to
  solves and failures, refusals provoked, undo, redo and restart, hints shown at all three levels, the camera orbited,
  pinched and reset, kept solutions watched, the app sent to the background and resumed; the campaign samples memory
  footprint, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0105-018, T-R03G0109-021.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### HH-D4 — Touch and spatial interaction

- **Devices:** D1, D2, D3.
- **Procedure:** drag a spiral along its braid to preview a pending turn and release to apply it; drag a spiral and
  return to the start before release; drag from empty space to orbit the camera, pinch to change the distance and
  double-tap empty space to reset the view; tap a spiral to select its dial and empty space to clear the selection;
  provoke one refused turn. Then with a hardware keyboard: Tab and Shift-Tab, → and ←, Return, Escape, ⌘Z, ⇧⌘Z, ⌘R,
  Space and 0.
- **Measurements:** `touch-to-frame`, `drag-feel`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a drag on a spiral previews round(travel / 24 points) steps, clamped to
  ±(steps − 1), and sends exactly one turn on release when the pending turn is not zero, nothing otherwise; a drag
  elsewhere orbits the camera at π/600 rad per point and a pinch or double tap changes only the view, never the play; a
  refused action shows its cue and announcement and leaves the play unchanged; the keyboard gives the same actions and
  move counts as touch for the same intent; the drag at 24 points per step feels immediate to the owner (recorded
  observation).
- **Gating:** yes. **Covers:** T-R03G0106-021.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner drags, pinches, taps and double-taps and connects a
  hardware keyboard to each device; the campaign does not synthesise touches or key presses on hardware.
- **Status:** pending device campaign.

### HH-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels 1 and 2, turning each dial with
  its adjustable element (increment, decrement, activate) and the custom actions Undo, Redo, Restart and Check, and
  acknowledge the last instruction; then, at the largest accessibility text size, open the level list and scroll through
  its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Drag the glowing spiral along the braid to turn its dial.", "Thread the ring, then
  press Check.", "A spiral threads its rings in order, from the bottom up.", "Undo, Redo and Restart are free; only
  turns use moves.") are shown and spoken once each, in order; every dial element reads its label (colour role name,
  number and clue shape) and its value ("step s of n", with "pending ±k" while a turn is pending), and "Every spiral
  threads its rings: solved." is spoken on each solve; at the largest text size the level list's 5 bands of 20 levels
  show number, state and unaided mark unclipped and legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0107-021, T-R03G0106-021.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### HH-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level 1, open level 2 and make two accepted turns without checking, send the app to the
  background, end it from the app switcher and reopen Harmonic Helix. Then turn airplane mode on (Wi-Fi and cellular
  off), end and reopen the app again, and let the campaign open and solve levels 1 … 100 in order with their bundled
  certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen level 2 is open at the same dial steps, moves and history, level 1 is solved and its kept
  solution is offered; with airplane mode on every level 1 … 100 opens and is solved, and no network, store, account or
  permission prompt appears; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0108-019.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### HH-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g01.harmonic-helix, dismiss the tutorial and solve levels 1, 2 and 3
  with the panel's dial steppers and Commit, reading the status after each; end and reopen the app, choose Watch on
  level 1, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels 1, 2 and 3 read "Every
  spiral threads its rings: solved." and show as solved in the level list with level 4 open; Watch steps the kept
  solution of level 1 to "Step n of n" ending solved, and Stop returns to the play that was left with the progress and
  kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0108-019.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### HH-D8 — Reduce Motion, Reduce Flashing and Differentiate Without Color

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level and provoke a refusal whose cue is flashBudget; with Reduce
  Motion on, provoke a refusal whose cue is shakeDial, reset the view, open a level and play a spinning level; with
  Differentiate Without Color on, open levels with one, two and three spirals; then turn each setting off and repeat.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`.
- **Pass:** With Reduce Flashing on the solve celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), and the move counter turns bold
  outlined for 1 s instead of pulsing; with Reduce Motion on no spiral shakes (the refusal is still shown and
  announced), the camera cuts instead of gliding and the rule spin still advances per tick, drawn as steps; with
  Differentiate Without Color on each spiral and its rings carry their own distinct clue; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0107-021.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0104-016 (R03-G01-04, scene compiler): frame time and memory of a band-5 scene — HH-D2.
- T-R03G0105-018 (R03-G01-05, lighting): the lit frame per tier, thermal behaviour and the look on device screens —
  HH-D2, HH-D3.
- T-R03G0106-021 (R03-G01-06, touch): touch latency, drag feel at 24 points per step and the hardware keyboard (HH-D4)
  and VoiceOver — HH-D5.
- T-R03G0107-021 (R03-G01-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (HH-D5) and clues with Differentiate Without Color, Reduce Flashing and Reduce Motion — HH-D8.
- T-R03G0108-019 (R03-G01-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (HH-D6) and the kept solution watched after a relaunch — HH-D7.
- T-R03G0109-021 (R03-G01-09, regression): frame time and memory at each tier (HH-D2) and memory over the stress session
  — HH-D3.

HH-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G01-01, R03-G01-02
and R03-G01-03 have no [device] task (pure logic).
