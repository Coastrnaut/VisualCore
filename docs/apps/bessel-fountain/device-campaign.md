# Bessel Fountain — device campaign plan (R03-G07-10)

This is the written plan of R03-G07-10 (FR-R03G0710-009 and FR-R03G0710-010 of
[spec.md](../../../specs/r03-g07-10-implementation-lock-and-device-read/spec.md), research R6), dated 2026-12-06. These
rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and
D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then
every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout number
is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G07-09 and
R03-G07-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g07.bessel-fountain` checks the definition: its shape, the scenario names against the manifest, the devices against
the ledger, and that every open [device] task of `specs/r03-g07-0[1-9]-*` is covered; `release_check.py` runs it as the
step `device-rows-r03-g07`. Runs are short (minutes at most, no soak) and a longer session is bounded by arithmetic from
the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a round-three
game on D3, which only the device campaign runs.

## Bessel Fountain as built

Bessel Fountain (`r03-g07.bessel-fountain`, premium, a candidate until X-R03-G07) asks the player to set the emitters of
a round basin so that the crest of the water passes through every crown while staying below every lid, then to press
Check. The basin has 8, 12 or 16 rings, ring 0 the jet and the last ring the rim; each of its 1 … 4 emitters (slots)
plays a radial drum mode at a signed level in −L … L, and the water's height at a ring is the sum of the slots' modes
there, a negative level being the same mode in opposite phase. A fixed slot never changes, a level-only slot turns its
level and a mode-and-level slot also cycles its mode through 2 … 5 allowed modes; the pump caps the sum of the levels'
sizes. A step of one dial by +1 or −1 spends one move; Undo, Redo and Restart are free, and Check tests whether every
crown is reached and no lid is touched. The 100 levels `bf-001` … `bf-100` come in 5 bands of 20 with a certified
witness each, the largest scene being bf-081 (16 rings, three emitters, 4 crowns and 2 lids); four quality tiers
(`level-0` … `level-3`) keep the same water heights, crowns, lids and silhouettes at a lower cost, chosen by a quality
governor. On the touch screen a sideways sweep on an emitter's level beads steps its level and a twist of its mode beads
round the emitter steps its mode, one step on release; a tap on an emitter, crown or lid selects it and reads it, a tap
on a water ring or the pump reads it; a drag elsewhere orbits the camera, a pinch changes its distance and a double tap
on empty space resets the view; a hardware keyboard and VoiceOver's adjustable dial elements reach the same actions.
With clues on, every crown and lid slab carries a mark of its state. A solve in normal play keeps its winning steps,
which can be watched step by step. Opening it needs the premium unlock; the device campaign uses the testing entitlement
argument, never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G07 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G07 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G07 |

Every row runs on D1, D2 and D3, in that order, except BF-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Bessel Fountain's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough` and `hero`. The acceptance rows and the fault cases of the manifest stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, installing the
automation build, charging and unplugging, turning VoiceOver, the text size, Reduce Motion, Reduce Flashing,
Differentiate Without Color and airplane mode on and off, connecting a hardware keyboard, sweeping, twisting, tapping,
pinching and double-tapping, holding the phone upright, and ending the app from the app switcher are done by the owner.
Each such step is recorded by the campaign as `BLOCKED_OWNER_ACTION` with its exact steps when it reaches it, never
waited for, and the other rows continue. No purchase is made: the entitlement comes from the testing argument.

## Rows

### BF-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Bessel Fountain from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g07.bessel-fountain), 200 times per device across the four tiers level-0 … level-3; the
  campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the fourteen programs of
  BesselFountainShaders.programOrder, the backdrop, rim, emitter, pump, crowns, lids and water-sheet programs, the
  highlighted emitter, crowns and lids programs and the clued and clued-highlighted crowns and lids programs built from
  the 16 pinned expanded sources, compile during preparation); stage times recorded for 200 samples per device and tier
  (docs/performance/budgets.md, proposal). Without the entitlement the session is refused with notEntitled, nothing is
  prepared or drawn and the shared paywall is shown instead of the game; no purchase is made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### BF-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and level bf-081 (the curriculum's largest scene: 16 rings,
  three emitters, 4 crowns and 2 lids) pinned to tiers level-0, level-1, level-2 and level-3 in turn, then with
  automatic tiers (the quality governor); the campaign records each frame's interval and the memory footprint per tier
  while the emitters' mode and level dials are stepped one step either way and the water sheet rises and sinks, the
  ripple runs, the crowns glow as they are reached or not, the lids show where the water touches them, the pump tiles
  fill, the fountain is checked and the rise celebration plays, and the owner looks at the lit picture on the device
  screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier, the
  bf-081 scene included; the lit frame's cost per tier is the presented-frame interval (time on the graphics processor
  is not observable on this rendering path, docs/performance/budgets.md); the height of every water ring, which crowns
  are reached and which lids are touched, the pump tiles in use and the silhouette of every emitter, crown sleeve and
  lid slab are the same on every tier (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0704-017, T-R03G0705-023, T-R03G0709-023.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### BF-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, level dials swept sideways and mode dials twisted
  round their emitters and both stepped with the Mode and Level buttons of the panel, fountains checked that rise and
  that do not rise yet (an unmet crown, a touched lid), refusals provoked (a fixed slot, the mode dial of a level-only
  slot, a level at its limit, a full pump, a spent move budget), undo, redo and restart, hints shown at all three
  levels, crowns, lids, water rings and the pump tapped and read, the camera orbited, pinched and reset, kept solutions
  watched, the app sent to the background and resumed; the campaign samples memory footprint, thermal state and the
  quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0705-023, T-R03G0709-023.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### BF-D4 — Touch and spatial interaction: the sweep feel of emitters, VoiceOver and the hardware keyboard

- **Devices:** D1, D2, D3.
- **Procedure:** sweep sideways on the level beads of an emitter (the upper part of its column; the level previews one
  step up or down while the sweep lasts) and release; sweep back the other way; twist the mode beads of a mode-and-level
  slot round its emitter (where the ring is small on screen the step follows the finger's sideways travel); sweep a
  fixed slot and the mode beads of a level-only slot; step a level past its limit and a level over a full pump; tap an
  emitter, a crown and a lid to select them and hear their readings, and a water ring and the pump to hear theirs;
  choose another part while a step is previewed; drag a crown, a lid, the rim and empty space to orbit the camera, pinch
  to change the distance and double-tap empty space to reset the view; tap empty space to clear the selection. With
  VoiceOver on, focus a slot's mode or level adjustable element and swipe up or down to step it, focus a crown's, a
  lid's and the pump's element, and use the custom actions Undo, Redo, Restart and Check and the container's Reset view.
  Then with a hardware keyboard: Tab and Shift-Tab, C and Shift-C, L and Shift-L, → and ←, ↑ and ↓ (also with no slot
  selected), Escape, ⌘Z, ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `sweep-feel`, `sweep-to-step`, `voiceover-adjust`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a sweep or twist of a dial previews at most one step and its release sends
  exactly one step of +1 or −1 of that dial, while the preview never changes the play; a step the rules refuse keeps the
  shown setting, shows its cue once (shakeSlot at a level's limit, flashPump over a full pump) and on release sends
  nothing and announces "Slot s is at its limit, level ±L" or "The pump is full — lower another slot first"; choosing
  another part discards a previewed step without spending a move; a drag on a fixed slot is refused once with the cue
  lockSlot and "Slot s is fixed", a drag on the mode beads of a level-only slot once with the cue lockSlot and "Slot s
  plays one mode — change its level", and the drag then orbits; a tap on a crown reads "Crown at ring k: needs … to …,
  height …" with "reached" or "not reached", a tap on a lid "Lid over rings a to b: ceiling …" with "clear" or "touched
  at ring k", a tap on a water ring "Ring k: height …" and a tap on the pump "Pump n of P in use", the last two leaving
  the selection as it was and none sending anything; a step key with no slot selected announces "Select a slot first"; a
  drag elsewhere orbits the camera at π/600 rad per point and a pinch or double tap changes only the view, never the
  play; the VoiceOver adjustment, the keyboard and touch give the same actions and move counts for the same intent; the
  sweep follows the finger and feels immediate to the owner (recorded observation).
- **Gating:** yes. **Covers:** T-R03G0706-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner sweeps, twists, taps, pinches and double-taps, turns
  VoiceOver on and off and connects a hardware keyboard to each device; the campaign does not synthesise touches,
  gestures or key presses on hardware.
- **Status:** pending device campaign.

### BF-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels bf-001 and bf-002: step slot 1's
  level with its adjustable element (increment, decrement), read the crown's element, solve bf-001 and bf-002 (bf-002
  needs a level below zero) with the custom actions Undo, Redo, Restart and Check where needed and acknowledge the last
  instruction; then, at the largest accessibility text size, open the level list and scroll through its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Sweep sideways on an emitter's column to step its level, or select it and use the
  arrows.", "When the crest passes through every crown, press Check.", "A level can go below zero: the sunken wave lifts
  the outer rings.", "Undo, Redo and Restart are free; only steps use moves.") are shown and spoken once each, in order;
  every dial element reads its label "Slot s mode" or "Slot s level" and its value (its kind, "fixed", "level only" or
  "mode and level"; "mode m, k of M"; "level ℓ of ±L", signed and "0" at rest), every crown element its label "Crown at
  ring k" and its value ("needs … to …, height …, reached", or "not reached" with "raise by …" or "lower by …"), every
  lid element its label "Lid over rings a to b" and its value ("ceiling …, clear" or "touched at ring k"), the pump
  element "Pump n of P in use"; heights are read with two decimals and states in words, never by colour name, and
  "Solved — undo or restart to keep playing" is spoken on each solve; at the largest text size the level list's 5 bands
  of 20 levels show number, state and unaided mark unclipped and legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0707-024, T-R03G0706-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### BF-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level bf-001, open bf-002 and make one accepted step without checking, send the app to the
  background, end it from the app switcher and reopen Bessel Fountain. Then turn airplane mode on (Wi-Fi and cellular
  off), end and reopen the app again, and let the campaign open and solve levels bf-001 … bf-100 in order with their
  bundled certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen bf-002 is open with the same slot modes and levels and moves spent (the undo history is
  not kept, by design), bf-001 is solved and its kept solution is offered; with airplane mode on every level bf-001 …
  bf-100 opens and is solved, and no network, store, account or permission prompt appears; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0708-022.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### BF-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g07.bessel-fountain, dismiss the tutorial and solve levels bf-001,
  bf-002 and bf-003 with the panel's slot buttons, Mode down, Mode up, Level down, Level up and Check, reading the
  status after each; end and reopen the app, choose Watch on bf-001, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels bf-001, bf-002 and
  bf-003 read "Every crown is reached and no lid is touched: the fountain rises." and show as solved in the level list
  with bf-004 open; Watch steps the kept solution of bf-001 to "Step n of n" ending solved, and Stop returns to the play
  that was left with the progress and kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0708-022.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### BF-D8 — Reduce Motion, Reduce Flashing, Differentiate Without Color and the portrait first view

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level, step a level over a full pump (a refusal whose cue is
  flashPump), spend a level's move budget and then try one more step (a refusal whose cue is flashBudget); with Reduce
  Motion on, step a level past its limit (cue shakeSlot) and sweep a fixed slot (cue lockSlot), reset the view, open a
  level and watch the water of a playing level; with Differentiate Without Color on, open bf-022 (two emitters under a
  lid), bf-042 (crowns below and above their windows, a fixed slot) and bf-081 (16 rings, the largest scene); then turn
  each setting off and repeat. On D1 in portrait, open bf-001 and bf-082 and look at the first view.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`,
  `portrait-first-view`.
- **Pass:** With Reduce Flashing on the rise celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow uses the reduced graph,
  the move counter turns bold outlined for 1 s instead of pulsing on flashBudget and the pump readout "Pump n of P" does
  the same on flashPump, while the pump tiles in the scene never flash; with Reduce Motion on no emitter shakes or
  wobbles (the refusal is still shown and announced), the water's ripple holds still at beat 0, and the camera cuts
  instead of gliding when the view resets or a level opens; with Differentiate Without Color on every crown carries
  circle solid while reached, triangle stripes while too low and square stripes while too high, and every lid slab ring
  dots while clear and plus crosshatch while touched, each clue changing on the same frame as the glow, while the water,
  emitters, pump tiles and rim carry none; in portrait on D1 every crown's four mid-height sleeve points, the top centre
  of every emitter's plinth and of every pump tile lie at least 22 points inside every edge of the first view; recorded
  observation.
- **Gating:** yes. **Covers:** T-R03G0707-024.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings and holds D1 upright for the portrait view.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0704-017 (R03-G07-04, scene compiler): frame time and memory of the largest curriculum scene, bf-081 — BF-D2.
- T-R03G0705-023 (R03-G07-05, lighting): the lit frame per tier, thermal behaviour and the look on device screens —
  BF-D2, BF-D3.
- T-R03G0706-031 (R03-G07-06, touch): touch latency, the sweep feel of emitters, VoiceOver and the hardware keyboard
  (BF-D4) and VoiceOver in the tutorial — BF-D5.
- T-R03G0707-024 (R03-G07-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (BF-D5) and crown and lid clues with Differentiate Without Color, Reduce Flashing, Reduce Motion and the portrait
  first view on the phone — BF-D8.
- T-R03G0708-022 (R03-G07-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (BF-D6) and the kept solution watched after a relaunch — BF-D7.
- T-R03G0709-023 (R03-G07-09, regression): frame time and memory at each tier (BF-D2) and memory over the stress session
  — BF-D3.

BF-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G07-01, R03-G07-02
and R03-G07-03 have no [device] task (pure logic).
