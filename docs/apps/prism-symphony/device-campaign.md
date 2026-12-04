# Prism Symphony — device campaign plan (R03-G03-10)

This is the written plan of R03-G03-10 (FR-R03G0310-009 and FR-R03G0310-010 of
[spec.md](../../../specs/r03-g03-10-implementation-lock-and-device-read/spec.md), research R6), dated 2026-12-04. These
rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and
D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then
every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout number
is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G03-09 and
R03-G03-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g03.prism-symphony` checks the definition: its shape, the scenario names against the manifest, the devices against
the ledger, and that every open [device] task of `specs/r03-g03-0[1-9]-*` is covered; `release_check.py` runs it as the
step `device-rows-r03-g03`. Runs are short (minutes at most, no soak) and a longer session is bounded by arithmetic from
the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a round-three
game on D3, which only the device campaign runs.

## Prism Symphony as built

Prism Symphony (`r03-g03.prism-symphony`, premium, a candidate until X-R03-G03) asks the player to tune three voices,
each a source hue of 12 carried along its path through glass prisms, so that where the voices meet every chord ring
sounds its chord (major, minor, diminished, augmented, suspended or quartal, some on a fixed root) and no two linked
voices carry the same hue. A fixed prism has one transfer; an adjustable prism has a list of 2 … 11 transfers, is
turned one place forward or back and wraps, or is set directly to a place. A turn or a set spends one move; Undo, Redo
and Restart are free, and Check (Commit on the panel) tests whether every ring sounds its chord. The 100 levels
`ps-001` … `ps-100` come in 5 bands of 20 with a certified witness each; four quality tiers (`level-0` … `level-3`)
keep the same hues and ring states at a lower cost, chosen by a quality governor. On the touch screen a twist around an
adjustable prism previews one place per 24 points of arc and applies one action on release; a tap on a chord ring reads
it out; a drag elsewhere orbits the camera, a pinch changes its distance and a double tap on empty space resets the
view; a hardware keyboard and VoiceOver's adjustable prism elements reach the same actions. A solve in normal play keeps
its winning actions, which can be watched step by step. Opening it needs the premium unlock; the device campaign uses
the testing entitlement argument, never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G03 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G03 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G03 |

Every row runs on D1, D2 and D3, in that order, except PS-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Prism Symphony's manifest by id on each device: `launch-first-frame`,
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

### PS-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Prism Symphony from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g03.prism-symphony), 200 times per device across the four tiers level-0 … level-3; the
  campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the five pinned GLSL ES 3.00
  programs, the vertex program and the voice, prism, ring and link fragment programs, compile during preparation); stage
  times recorded for 200 samples per device and tier (docs/performance/budgets.md, proposal). Without the entitlement
  the session is refused with notEntitled, nothing is prepared or drawn and the shared paywall is shown instead of the
  game; no purchase is made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### PS-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and a band-5 level (levels ps-081 … ps-100) pinned to tiers
  level-0, level-1, level-2 and level-3 in turn, then with automatic tiers (the quality governor); the campaign records
  each frame's interval and the memory footprint per tier while prisms turn, the three voices change hue through them,
  the travelling wave and the rhythm run along the voice tubes, the chord rings sound and fall silent and the solve
  celebration plays, and the owner looks at the lit picture on the device screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier; the
  lit frame's cost per tier is the presented-frame interval (time on the graphics processor is not observable on this
  rendering path, docs/performance/budgets.md); the hues of the voices, the sounding and silent states of the rings and
  the roles of prisms and links are the same on every tier (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0304-020, T-R03G0305-027, T-R03G0309-029.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### PS-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, prisms twisted forward and back and set directly,
  plays checked to solves and to silent rings and linked voices that carry one hue, refusals provoked (a fixed prism, a
  spent move budget), undo, redo and restart, hints shown at all three levels, rings tapped and read, the camera
  orbited, pinched and reset, kept solutions watched, the app sent to the background and resumed; the campaign samples
  memory footprint, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0305-027, T-R03G0309-029.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### PS-D4 — Touch and spatial interaction: the twist feel of prisms, VoiceOver and the hardware keyboard

- **Devices:** D1, D2, D3.
- **Procedure:** twist an adjustable prism (drag around the touched occurrence's centre) to preview a pending count and
  release to apply it; twist a prism and return to the start before release; twist one prism, then choose another; tap a
  chord ring to select it and hear its reading; tap a fixed prism and then twist it; drag a voice and empty space to
  orbit the camera, pinch to change the distance and double-tap empty space to reset the view; tap empty space to clear
  the selection. With VoiceOver on, focus a prism's element, swipe up k times and activate it, and use the custom
  actions Undo, Redo, Restart and Check. Then with a hardware keyboard: Tab and Shift-Tab, R and Shift-R, → and ←, the
  digits 1 … 9, Return, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `twist-feel`, `voiceover-adjust`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a twist on an adjustable prism previews round(travel ÷ 24 points of arc)
  places, half away from zero, clamped to ±(n − 1), with the voices through it in their new hues and the rings in their
  new states, and sends exactly one action on release when the count k is not zero (a turn for k = ±1, a set of place (i
  + k) mod n otherwise), nothing otherwise; choosing another part discards the pending count without spending a move; a
  tap on a ring reads "Ring j: wants <kind>" ("on <hue>" for a fixed root) and "sounding" or "silent" and sends nothing;
  a tap on a fixed prism announces "Prism p is fixed: transfer +δ" and its twist is refused once with the cue lockPrism
  and the same text, nothing pending; a drag elsewhere orbits the camera at π/600 rad per point and a pinch or double
  tap changes only the view, never the play; the VoiceOver adjustment, the keyboard and touch give the same actions and
  move counts for the same intent; the twist at 24 points per place feels immediate and follows the finger around the
  prism to the owner (recorded observation).
- **Gating:** yes. **Covers:** T-R03G0306-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner twists, drags, pinches, taps and double-taps, turns
  VoiceOver on and off and connects a hardware keyboard to each device; the campaign does not synthesise touches,
  gestures or key presses on hardware.
- **Status:** pending device campaign.

### PS-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels ps-001 and ps-002: turn a prism
  with its adjustable element (increment, decrement, activate), solve ps-001 and ps-002 with the custom actions Undo,
  Redo, Restart and Check where needed, read each chord ring's element and acknowledge the last instruction; then, at
  the largest accessibility text size, open the level list and scroll through its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Drag around a prism to turn it; the voices passing through change hue.", "Make the
  three voices sound the ring's chord, then press Check.", "A prism turns both ways: going back round its list can be
  shorter.", "Undo, Redo and Restart are free; only turns and sets use moves.") are shown and spoken once each, in
  order; every adjustable prism element reads its label "Prism p" and its value "transfer +δ, place i + 1 of n" (plus
  the pending count while one is pending), every fixed prism "Prism p, fixed", every ring element its label "Ring j,
  <kind>" ("on <hue>" for a fixed root) and its value "sounding" or "silent", and "Every ring sounds its chord: solved."
  is spoken on each solve; at the largest text size the level list's 5 bands of 20 levels show number, state and unaided
  mark unclipped and legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0307-024, T-R03G0306-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### PS-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level ps-001, open ps-002 and make two accepted turns or sets without checking, send the app to
  the background, end it from the app switcher and reopen Prism Symphony. Then turn airplane mode on (Wi-Fi and cellular
  off), end and reopen the app again, and let the campaign open and solve levels ps-001 … ps-100 in order with their
  bundled certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen ps-002 is open at the same prism settings and moves spent (the undo history is not kept,
  by design), ps-001 is solved and its kept solution is offered; with airplane mode on every level ps-001 … ps-100 opens
  and is solved, and no network, store, account or permission prompt appears; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0308-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### PS-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g03.prism-symphony, dismiss the tutorial and solve levels ps-001,
  ps-002 and ps-003 with the panel's prism Turn and Set and Commit, reading the status after each; end and reopen the
  app, choose Watch on ps-001, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels ps-001, ps-002 and
  ps-003 read "Every ring sounds its chord: solved." and show as solved in the level list with ps-004 open; Watch steps
  the kept solution of ps-001 to "Step n of n" ending solved, and Stop returns to the play that was left with the
  progress and kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0308-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### PS-D8 — Reduce Motion, Reduce Flashing and Differentiate Without Color

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level and spend a level's move budget, then try one more turn (a
  refusal whose cue is flashBudget); with Reduce Motion on, twist a fixed prism (cue lockPrism), let the campaign send a
  prism set beyond the prism's places through the core's controls (cue shakePrism), reset the view, open a level and
  watch the voices of a playing level; with Differentiate Without Color on, open ps-022 (a shared prism), ps-041 (linked
  neighbours) and ps-061 (a fixed root); then turn each setting off and repeat.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`.
- **Pass:** With Reduce Flashing on the solve celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow uses the reduced graph,
  and the move counter turns bold outlined for 1 s instead of pulsing; with Reduce Motion on no prism shakes or wobbles
  (the refusal is still shown and announced), the travelling wave and the rhythm of the voices hold still at beat 0 with
  their hues unchanged, and the camera cuts instead of gliding when the view resets or a level opens; with Differentiate
  Without Color on every voice segment carries the glyph of its hue (circle, triangle, square or diamond, solid, striped
  or dotted), two segments carry the same clue exactly when they carry the same hue, and a ring with a fixed root
  carries its root's shape crosshatched; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0307-024.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0304-020 (R03-G03-04, scene compiler): frame time and memory of a band-5 scene — PS-D2.
- T-R03G0305-027 (R03-G03-05, lighting): the lit frame per tier, thermal behaviour and the look on device screens —
  PS-D2, PS-D3.
- T-R03G0306-026 (R03-G03-06, touch): touch latency, the twist feel of prisms at 24 points of arc per place, VoiceOver
  and the hardware keyboard (PS-D4) and VoiceOver in the tutorial — PS-D5.
- T-R03G0307-024 (R03-G03-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (PS-D5) and hue clues with Differentiate Without Color, Reduce Flashing and Reduce Motion — PS-D8.
- T-R03G0308-026 (R03-G03-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (PS-D6) and the kept solution watched after a relaunch — PS-D7.
- T-R03G0309-029 (R03-G03-09, regression): frame time and memory at each tier (PS-D2) and memory over the stress session
  — PS-D3.

PS-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G03-01, R03-G03-02
and R03-G03-03 have no [device] task (pure logic).
