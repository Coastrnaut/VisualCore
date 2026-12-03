# Ripple Clockwork — device campaign plan (R03-G02-10)

This is the written plan of R03-G02-10 (FR-R03G0210-009 and FR-R03G0210-010 of
[spec.md](../../../specs/r03-g02-10-implementation-lock-and-device-read/spec.md), research R6), dated 2026-12-03. These
rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and
D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then
every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout number
is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G02-09 and
R03-G02-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g02.ripple-clockwork` checks the definition: its shape, the scenario names against the manifest, the devices against
the ledger, and that every open [device] task of `specs/r03-g02-0[1-9]-*` is covered; `release_check.py` runs it as the
step `device-rows-r03-g02`. Runs are short (minutes at most, no soak) and a longer session is bounded by arithmetic from
the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a round-three
game on D3, which only the device campaign runs.

## Ripple Clockwork as built

Ripple Clockwork (`r03-g02.ripple-clockwork`, premium, a candidate until X-R03-G02) asks the player to set a small
clockwork so that a wave point, carried along its path by the turning gears, passes through fixed nodes in order at
their ticks without touching a capsule. Gears carry the controls: a phase dial is turned one step at a time and wraps, a
ratio selector is shifted faster or slower one place and stops at either end. A turn or a shift spends one move; Undo,
Redo and Restart are free, and Check (Commit on the panel) runs the cycle and tests whether the wave point holds in
every node, in order. The 100 levels come in 5 bands of 20 with a certified witness each; four quality tiers (`level-0`
… `level-3`) keep the same colour roles at a lower cost, chosen by a quality governor. On the touch screen a twist
around a dial gear previews one step per 24 points of arc and applies one turn on release; a drag elsewhere orbits the
camera, a pinch changes its distance and a double tap on empty space resets the view; a hardware keyboard and
VoiceOver's adjustable gear elements reach the same actions. A solve in normal play keeps its winning actions, which can
be watched step by step. Opening it needs the premium unlock; the device campaign uses the testing entitlement argument,
never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G02 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G02 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G02 |

Every row runs on D1, D2 and D3, in that order, except RC-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Ripple Clockwork's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough` and `hero`. The acceptance rows and the fault cases of the manifest stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, installing the
automation build, charging and unplugging, turning VoiceOver, the text size, Reduce Motion, Reduce Flashing,
Differentiate Without Color and airplane mode on and off, connecting a hardware keyboard, twisting, dragging, pinching
and tapping, and ending the app from the app switcher are done by the owner. Each such step is recorded by the campaign
as `BLOCKED_OWNER_ACTION` with its exact steps when it reaches it, never waited for, and the other rows continue. No
purchase is made: the entitlement comes from the testing argument.

## Rows

### RC-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Ripple Clockwork from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g02.ripple-clockwork), 200 times per device across the four tiers level-0 … level-3; the
  campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the seven pinned GLSL ES 3.00
  programs, the vertex program and the matte, sheet, path, node, ring and particle fragment programs, compile during
  preparation); stage times recorded for 200 samples per device and tier (docs/performance/budgets.md, proposal).
  Without the entitlement the session is refused with notEntitled, nothing is prepared or drawn and the shared paywall
  is shown instead of the game; no purchase is made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### RC-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and a band-5 level (levels 81 … 100) pinned to tiers
  level-0, level-1, level-2 and level-3 in turn, then with automatic tiers (the quality governor); the campaign records
  each frame's interval and the memory footprint per tier while gears turn, the ripple sheet moves, the wave point runs
  its path through the nodes and the solve celebration plays, and the owner looks at the lit picture on the device
  screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier; the
  lit frame's cost per tier is the presented-frame interval (time on the graphics processor is not observable on this
  rendering path, docs/performance/budgets.md); the colour roles of gears, path, nodes, capsules and particle are the
  same on every tier (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0204-016, T-R03G0205-024, T-R03G0209-027.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### RC-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, dials twisted and stepped, ratio selectors shifted
  faster and slower, plays checked to solves and to missed nodes and touched capsules, refusals provoked, undo, redo and
  restart, hints shown at all three levels, the camera orbited, pinched and reset, kept solutions watched, the app sent
  to the background and resumed; the campaign samples memory footprint, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0205-024, T-R03G0209-027.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### RC-D4 — Touch and spatial interaction: the twist feel of dials

- **Devices:** D1, D2, D3.
- **Procedure:** twist a gear that carries a phase dial (drag around its centre) to preview a pending turn and release
  to apply it; twist a dial and return to the start before release; tap a gear to select it and use Faster and Slower on
  a gear with a ratio selector; drag a selector-only gear and empty space to orbit the camera, pinch to change the
  distance and double-tap empty space to reset the view; tap empty space to clear the selection; provoke one refused
  turn and one refused shift past a ratio end. Then with a hardware keyboard: Tab and Shift-Tab, → and ←, Return,
  Escape, ↑ and ↓, ⌘Z, ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `twist-feel`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a twist on a dial gear previews one step per 24 points of arc around the
  gear's projected centre, clamped to ±(steps − 1), and sends exactly one turn on release when the pending turn is not
  zero, nothing otherwise; choosing another gear discards the pending turn without spending a move; a drag elsewhere
  orbits the camera at π/600 rad per point and a pinch or double tap changes only the view, never the play; a refused
  action shows its cue and announcement and leaves the play unchanged ("No faster ratio" or "No slower ratio" at a ratio
  end); the keyboard gives the same actions and move counts as touch for the same intent; the twist at 24 points per
  step feels immediate and follows the finger around the gear to the owner (recorded observation).
- **Gating:** yes. **Covers:** T-R03G0206-028.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner twists, drags, pinches, taps and double-taps and connects
  a hardware keyboard to each device; the campaign does not synthesise touches or key presses on hardware.
- **Status:** pending device campaign.

### RC-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels 1 and 2, turning each phase dial
  with its adjustable gear element (increment, decrement, activate) and the custom actions Faster, Slower, Undo, Redo,
  Restart and Check, and acknowledge the last instruction; then, at the largest accessibility text size, open the level
  list and scroll through its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Drag around a gear to turn its dial; the wave point follows.", "Bring the wave point
  into the node, then press Check.", "Visit the nodes in order: circle first, then triangle.", "Undo, Redo and Restart
  are free; only turns and shifts use moves.") are shown and spoken once each, in order; every gear element reads its
  label (for example "Gear 2, phase dial 1, diamonds") and its value ("phase step s of N"), every node reads its order,
  clue shape and tick (for example "Node 2 of 3, triangle, tick 288"), and "The wave point holds in every node, in
  order: solved." is spoken on each solve; at the largest text size the level list's 5 bands of 20 levels show number,
  state and unaided mark unclipped and legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0207-028, T-R03G0206-028.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### RC-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level 1, open level 2 and make two accepted turns or shifts without checking, send the app to the
  background, end it from the app switcher and reopen Ripple Clockwork. Then turn airplane mode on (Wi-Fi and cellular
  off), end and reopen the app again, and let the campaign open and solve levels 1 … 100 in order with their bundled
  certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen level 2 is open at the same dial steps, ratio places, moves and history, level 1 is solved
  and its kept solution is offered; with airplane mode on every level 1 … 100 opens and is solved, and no network,
  store, account or permission prompt appears; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0208-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### RC-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g02.ripple-clockwork, dismiss the tutorial and solve levels 1, 2 and 3
  with the panel's dial and selector steppers and Commit, reading the status after each; end and reopen the app, choose
  Watch on level 1, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels 1, 2 and 3 read "The
  wave point holds in every node, in order: solved." and show as solved in the level list with level 4 open; Watch steps
  the kept solution of level 1 to "Step n of n" ending solved, and Stop returns to the play that was left with the
  progress and kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0208-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### RC-D8 — Reduce Motion, Reduce Flashing and Differentiate Without Color

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level and provoke a refusal whose cue is flashBudget; with Reduce
  Motion on, provoke refusals whose cues are shakeDial and lockGear, reset the view, open a level and watch the cycle
  preview of the wave point; with Differentiate Without Color on, open levels with two and three nodes, with capsules
  and with two and three dials; then turn each setting off and repeat.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`.
- **Pass:** With Reduce Flashing on the solve celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow is halved, and the move
  counter turns bold outlined for 1 s instead of pulsing; with Reduce Motion on no gear shakes or wobbles (the refusal
  is still shown and announced), the camera cuts instead of gliding and the cycle preview still advances, drawn in steps
  of 16 ticks; with Differentiate Without Color on each node carries its own solid shape (circle, triangle, square,
  hexagon by order), every capsule the crosshatched plus and each dial's gear its striped clue (diamond, star, ring);
  recorded observation.
- **Gating:** yes. **Covers:** T-R03G0207-028.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0204-016 (R03-G02-04, scene compiler): frame time and memory of a band-5 scene — RC-D2.
- T-R03G0205-024 (R03-G02-05, lighting): the lit frame per tier, thermal behaviour and the look on device screens —
  RC-D2, RC-D3.
- T-R03G0206-028 (R03-G02-06, touch): touch latency, the twist feel of dials at 24 points of arc per step and the
  hardware keyboard (RC-D4) and VoiceOver — RC-D5.
- T-R03G0207-028 (R03-G02-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (RC-D5) and clues with Differentiate Without Color, Reduce Flashing and Reduce Motion — RC-D8. Its Harmonic Helix
  part is held unchanged by HH-D5 and HH-D8 of [the Harmonic Helix plan](../harmonic-helix/device-campaign.md).
- T-R03G0208-026 (R03-G02-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (RC-D6) and the kept solution watched after a relaunch — RC-D7.
- T-R03G0209-027 (R03-G02-09, regression): frame time and memory at each tier (RC-D2) and memory over the stress session
  — RC-D3.

RC-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G02-01, R03-G02-02
and R03-G02-03 have no [device] task (pure logic).
