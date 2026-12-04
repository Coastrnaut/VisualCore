# Harmonic Archipelago — device campaign plan (R03-G04-10)

This is the written plan of R03-G04-10 (FR-R03G0410-009 and FR-R03G0410-010 of
[spec.md](../../../specs/r03-g04-10-implementation-lock-and-device-read/spec.md), research R6), dated 2026-12-04. These
rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and
D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then
every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout number
is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G04-09 and
R03-G04-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g04.harmonic-archipelago` checks the definition: its shape, the scenario names against the manifest, the devices
against the ledger, and that every open [device] task of `specs/r03-g04-0[1-9]-*` is covered; `release_check.py` runs it
as the step `device-rows-r03-g04`. Runs are short (minutes at most, no soak) and a longer session is bounded by
arithmetic from the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a
round-three game on D3, which only the device campaign runs.

## Harmonic Archipelago as built

Harmonic Archipelago (`r03-g04.harmonic-archipelago`, premium, a candidate until X-R03-G04) asks the player to tune up
to eight islands so that every bridge between two of them holds: the bridge's membrane, shaped by the waves of its two
islands, must pass its stepping stones in order, keep clear of the storm and not come too close where bridges cross. An
island's crown sets the phase of its wave (one of S steps) and its rock the wave's mode (one of n); an island may be
fixed in one or both. A tune moves a control one place forward or back and wraps, a set chooses a place directly; each
spends one move. Undo, Redo and Restart are free, and Check tests whether every bridge holds. The 100 levels `ha-001` …
`ha-100` come in 5 bands of 20 with a certified witness each; four quality tiers (`level-0` … `level-3`) keep the same
bridge states and roles at a lower cost, chosen by a quality governor. On the touch screen a twist around an island's
crown previews one step per 24 points of arc and a sideways drag of its rock one place per 24 points, and each applies
one action on release; a tap on a membrane reads its bridge; a drag elsewhere orbits the camera, a pinch changes its
distance and a double tap on empty space resets the view; a hardware keyboard and VoiceOver's adjustable mode and phase
elements reach the same actions. A solve in normal play keeps its winning actions, which can be watched step by step.
Opening it needs the premium unlock; the device campaign uses the testing entitlement argument, never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G04 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G04 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G04 |

Every row runs on D1, D2 and D3, in that order, except HA-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Harmonic Archipelago's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough` and `hero`. The acceptance rows and the fault cases of the manifest stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, installing the
automation build, charging and unplugging, turning VoiceOver, the text size, Reduce Motion, Reduce Flashing,
Differentiate Without Color and airplane mode on and off, connecting a hardware keyboard, twisting, dragging, pinching
and tapping, holding the phone upright, and ending the app from the app switcher are done by the owner. Each such step
is recorded by the campaign as `BLOCKED_OWNER_ACTION` with its exact steps when it reaches it, never waited for, and the
other rows continue. No purchase is made: the entitlement comes from the testing argument.

## Rows

### HA-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Harmonic Archipelago from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g04.harmonic-archipelago), 200 times per device across the four tiers level-0 … level-3;
  the campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the five pinned GLSL ES 3.00
  programs, the vertex program and the island, membrane, stone and storm fragment programs, compile during preparation);
  stage times recorded for 200 samples per device and tier (docs/performance/budgets.md, proposal). Without the
  entitlement the session is refused with notEntitled, nothing is prepared or drawn and the shared paywall is shown
  instead of the game; no purchase is made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### HA-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and a band-5 level (levels ha-081 … ha-100, with drift)
  pinned to tiers level-0, level-1, level-2 and level-3 in turn, then with automatic tiers (the quality governor); the
  campaign records each frame's interval and the memory footprint per tier while island crowns and rocks are tuned, the
  waves of the islands shift and change shape, the bridge membranes beat and turn between held and unsafe, stones and
  the storm are passed or touched and the solve celebration plays, and the owner looks at the lit picture on the device
  screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier; the
  lit frame's cost per tier is the presented-frame interval (time on the graphics processor is not observable on this
  rendering path, docs/performance/budgets.md); the held and unsafe states of the bridges and the roles of islands,
  stones and the storm are the same on every tier (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0404-017, T-R03G0405-025, T-R03G0409-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### HA-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, island crowns twisted and rocks dragged forward and
  back and set directly, plays checked to solves and to bridges that miss a stone, touch the storm or cross too close,
  refusals provoked (a fixed island, a spent move budget), undo, redo and restart, hints shown at all three levels,
  bridges tapped and read, the camera orbited, pinched and reset, kept solutions watched, the app sent to the background
  and resumed; the campaign samples memory footprint, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0405-025, T-R03G0409-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### HA-D4 — Touch and spatial interaction: the twist and drag feel of islands, VoiceOver and the hardware keyboard

- **Devices:** D1, D2, D3.
- **Procedure:** twist an adjustable island's crown (drag around its centre) to preview a pending phase count and
  release to apply it; drag an adjustable island's rock sideways to preview a pending mode count and release; twist a
  crown and return to the start before release; twist one island, then choose another; tap a bridge's membrane to select
  it and hear its reading; tap an island fixed in both and drag the rock of an island with one mode; drag a stone, the
  storm and empty space to orbit the camera, pinch to change the distance and double-tap empty space to reset the view;
  tap empty space to clear the selection. With VoiceOver on, focus an island's mode or phase element, swipe up k times
  and activate it, and use the custom actions Undo, Redo, Restart and Check. Then with a hardware keyboard: Tab and
  Shift-Tab, B and Shift-B, → and ←, ↑ and ↓, the digits 1 … 8, Return, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `twist-feel`, `drag-feel`, `voiceover-adjust`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a twist of a crown previews round(travel ÷ 24 points of arc) steps and a
  drag of a rock round(travel ÷ 24 points of screen x) places, half away from zero, clamped to ±(S − 1) or ±(n − 1),
  with the bridges in their previewed states, and sends exactly one action on release when the count k is not zero (a
  tune for k = ±1, a set of the wrapped place otherwise), nothing otherwise; choosing another part, or the island's
  other control, discards the pending count without spending a move; a tap on a membrane reads its bridge ("Bridge b,
  island x to island y" and its state) and sends nothing; a tap on an island fixed in both announces "Island i is fixed:
  mode m, step s", and a drag of a fixed rock is refused once with the cue lockIsland and the same text, nothing
  pending; a drag elsewhere orbits the camera at π/600 rad per point and a pinch or double tap changes only the view,
  never the play; the VoiceOver adjustment, the keyboard and touch give the same actions and move counts for the same
  intent; the twist and the drag at 24 points per place feel immediate and follow the finger to the owner (recorded
  observation).
- **Gating:** yes. **Covers:** T-R03G0406-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner twists, drags, pinches, taps and double-taps, turns
  VoiceOver on and off and connects a hardware keyboard to each device; the campaign does not synthesise touches,
  gestures or key presses on hardware.
- **Status:** pending device campaign.

### HA-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels ha-001 and ha-002: tune an island
  with its adjustable mode or phase element (increment, decrement, activate), solve ha-001 and ha-002 with the custom
  actions Undo, Redo, Restart and Check where needed, read each bridge's element and acknowledge the last instruction;
  then, at the largest accessibility text size, open the level list and scroll through its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Twist an island's crown to shift its wave, or drag its rock to change the wave's
  shape.", "Make the bridge pass both stepping stones in order, then press Check.", "Tunes wrap round: one step back can
  be shorter than three forward.", "Undo, Redo and Restart are free; only tunes and sets use moves.") are shown and
  spoken once each, in order; every adjustable mode element reads its label "Island i mode" and its value "mode m, place
  a of n", every adjustable phase element "Island i phase" and "step s of S" (plus the pending count while one is
  pending, and the clause of the island's bridges), every island fixed in both "Island i, fixed", every bridge element
  its label "Bridge b, island x to island y" and its state, and "Every bridge holds: solved." is spoken on each solve;
  at the largest text size the level list's 5 bands of 20 levels show number, state and unaided mark unclipped and
  legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0407-025, T-R03G0406-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### HA-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level ha-001, open ha-002 and make two accepted tunes or sets without checking, send the app to
  the background, end it from the app switcher and reopen Harmonic Archipelago. Then turn airplane mode on (Wi-Fi and
  cellular off), end and reopen the app again, and let the campaign open and solve levels ha-001 … ha-100 in order with
  their bundled certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen ha-002 is open at the same island modes and phases and moves spent (the undo history is
  not kept, by design), ha-001 is solved and its kept solution is offered; with airplane mode on every level ha-001 …
  ha-100 opens and is solved, and no network, store, account or permission prompt appears; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0408-024.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### HA-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g04.harmonic-archipelago, dismiss the tutorial and solve levels ha-001,
  ha-002 and ha-003 with the panel's island tune buttons and Check, reading the status after each; end and reopen the
  app, choose Watch on ha-001, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels ha-001, ha-002 and
  ha-003 read "Every bridge holds: solved." and show as solved in the level list with ha-004 open; Watch steps the kept
  solution of ha-001 to "Step n of n" ending solved, and Stop returns to the play that was left with the progress and
  kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0408-024.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### HA-D8 — Reduce Motion, Reduce Flashing, Differentiate Without Color and the portrait first view

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level and spend a level's move budget, then try one more tune (a
  refusal whose cue is flashBudget); with Reduce Motion on, drag the rock of an island with one mode (cue lockIsland),
  let the campaign send a phase set beyond the island's steps through the core's controls (cue shakeIsland), reset the
  view, open a level and watch the membranes of a playing level; with Differentiate Without Color on, open ha-021 (a
  shared island), ha-022 (a storm) and ha-041 (clearance where bridges cross); then turn each setting off and repeat. On
  D1 in portrait, open ha-001 and ha-100 and look at the first view.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`,
  `portrait-first-view`.
- **Pass:** With Reduce Flashing on the solve celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow uses the reduced graph,
  and the move counter turns bold outlined for 1 s instead of pulsing; with Reduce Motion on no island shakes or wobbles
  (the refusal is still shown and announced), the beat of the membranes holds still at 0 with their held and unsafe
  states unchanged, and the camera cuts instead of gliding when the view resets or a level opens; with Differentiate
  Without Color on every membrane carries the shape of its bridge (circle, triangle, square, diamond or star), solid
  while the bridge holds and striped while it is unsafe, its stones carry the same shape dotted and the storm carries
  plus, crosshatched; in portrait on D1 the whole level fits inside the first view; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0407-025.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings and holds D1 upright for the portrait view.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0404-017 (R03-G04-04, scene compiler): frame time and memory of a band-5 scene — HA-D2.
- T-R03G0405-025 (R03-G04-05, lighting): the lit frame per tier, thermal behaviour and the look on device screens —
  HA-D2, HA-D3.
- T-R03G0406-026 (R03-G04-06, touch): touch latency, the twist feel of crowns and the drag feel of rocks at 24 points
  per place, VoiceOver and the hardware keyboard (HA-D4) and VoiceOver in the tutorial — HA-D5.
- T-R03G0407-025 (R03-G04-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (HA-D5) and bridge clues with Differentiate Without Color, Reduce Flashing, Reduce Motion and the portrait first
  view on the phone — HA-D8.
- T-R03G0408-024 (R03-G04-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (HA-D6) and the kept solution watched after a relaunch — HA-D7.
- T-R03G0409-031 (R03-G04-09, regression): frame time and memory at each tier (HA-D2) and memory over the stress session
  — HA-D3.

HA-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G04-01, R03-G04-02
and R03-G04-03 have no [device] task (pure logic).
