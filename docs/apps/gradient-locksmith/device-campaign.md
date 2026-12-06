# Gradient Locksmith — device campaign plan (R03-G06-10)

This is the written plan of R03-G06-10 (FR-R03G0610-009 and FR-R03G0610-010 of
[spec.md](../../../specs/r03-g06-10-implementation-lock-and-device-read/spec.md), research R6), dated 2026-12-06. These
rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and
D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then
every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout number
is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G06-09 and
R03-G06-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g06.gradient-locksmith` checks the definition: its shape, the scenario names against the manifest, the devices
against the ledger, and that every open [device] task of `specs/r03-g06-0[1-9]-*` is covered; `release_check.py` runs it
as the step `device-rows-r03-g06`. Runs are short (minutes at most, no soak) and a longer session is bounded by
arithmetic from the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a
round-three game on D3, which only the device campaign runs.

## Gradient Locksmith as built

Gradient Locksmith (`r03-g06.gradient-locksmith`, premium, a candidate until X-R03-G06) asks the player to turn the free
wheels of a lock of concentric glass hue wheels, one sector at a time, until every pin on a seam between two wheels sees
its colour step, then to press Check. Hues are the twelve steps of a colour wheel; a pin between wheel s and wheel s + 1
at a spoke holds when the outer wheel shows the inner wheel's hue shifted by the pin's step, modulo 12. A lock has 2 … 6
wheels of 3 … 12 sectors and 1 … 10 pins; wheel 1, the core, is fixed, a fixed ring never turns, and a geared wheel
follows its driver with it or against it. A turn of a free wheel spends one move whatever geared wheels it drags; Undo,
Redo and Restart are free, and Check tests whether every pin holds and no unpinned seam place shows one hue on both
sides. The 100 levels `gl-001` … `gl-100` come in 5 bands of 20 with a certified witness each, the largest lock being
gl-082 (6 wheels × 12 sectors); four quality tiers (`level-0` … `level-3`) keep the same hues, pins and wheel
silhouettes at a lower cost, chosen by a quality governor. On the touch screen a free wheel is twisted by a drag around
its ring and turns one sector on release; a tap on a wheel, pin or belt selects it and reads it; a drag elsewhere orbits
the camera, a pinch changes its distance and a double tap on empty space resets the view; a hardware keyboard and
VoiceOver's adjustable wheel elements reach the same actions. With clues on, every glass block and peg carries a hue
glyph. A solve in normal play keeps its winning turns, which can be watched step by step. Opening it needs the premium
unlock; the device campaign uses the testing entitlement argument, never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G06 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G06 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G06 |

Every row runs on D1, D2 and D3, in that order, except GL-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Gradient Locksmith's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough` and `hero`. The acceptance rows and the fault cases of the manifest stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, installing the
automation build, charging and unplugging, turning VoiceOver, the text size, Reduce Motion, Reduce Flashing,
Differentiate Without Color and airplane mode on and off, connecting a hardware keyboard, dragging, tapping, pinching
and double-tapping, holding the phone upright, and ending the app from the app switcher are done by the owner. Each such
step is recorded by the campaign as `BLOCKED_OWNER_ACTION` with its exact steps when it reaches it, never waited for,
and the other rows continue. No purchase is made: the entitlement comes from the testing argument.

## Rows

### GL-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Gradient Locksmith from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g06.gradient-locksmith), 200 times per device across the four tiers level-0 … level-3; the
  campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the twelve programs of
  GradientLocksmithShaders.programOrder, the backdrop, the wheel, pins, belt and hub programs and the highlighted and
  clued wheel, pins and belt programs built from the 14 pinned expanded sources, compile during preparation); stage
  times recorded for 200 samples per device and tier (docs/performance/budgets.md, proposal). Without the entitlement
  the session is refused with notEntitled, nothing is prepared or drawn and the shared paywall is shown instead of the
  game; no purchase is made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### GL-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and level gl-082 (the curriculum's largest lock, 6 wheels ×
  12 sectors) pinned to tiers level-0, level-1, level-2 and level-3 in turn, then with automatic tiers (the quality
  governor); the campaign records each frame's interval and the memory footprint per tier while free wheels are twisted
  one sector either way and their geared wheels follow, the belts pulse, the pegs glow as their pins hold or differ, the
  lock is checked and the open celebration plays, and the owner looks at the lit picture on the device screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier, the
  gl-082 scene included; the lit frame's cost per tier is the presented-frame interval (time on the graphics processor
  is not observable on this rendering path, docs/performance/budgets.md); the hue of every glass sector block, whether
  every pin holds and the silhouette of every wheel kind (handles, teeth, belts with parallel or crossed bars) are the
  same on every tier (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0604-020, T-R03G0605-024, T-R03G0609-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### GL-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, free wheels twisted forward and back by drags around
  their rings and turned with the arrows of the panel, plays checked to open locks and to locks not yet open (an unmet
  pin, one hue on both sides of a seam), refusals provoked (the core, a fixed ring, a geared wheel, a spent move
  budget), undo, redo and restart, hints shown at all three levels, wheels, pins and belts tapped and read, the camera
  orbited, pinched and reset, kept solutions watched, the app sent to the background and resumed; the campaign samples
  memory footprint, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0605-024, T-R03G0609-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### GL-D4 — Touch and spatial interaction: the sweep feel of wheels, VoiceOver and the hardware keyboard

- **Devices:** D1, D2, D3.
- **Procedure:** drag a free wheel around its ring (the wheel previews one sector forward or back while the drag lasts)
  and release; twist it back the other way; start a twist close to the lock's centre, where the twist follows the
  finger's sideways travel; drag the core or a fixed ring and a geared wheel; tap a wheel, a pin and the belt of a
  geared wheel to select them and hear their readings; choose another part while a turn is previewed; drag a pin, the
  hub and empty space to orbit the camera, pinch to change the distance and double-tap empty space to reset the view;
  tap empty space to clear the selection. With VoiceOver on, focus a wheel's adjustable element and swipe up or down to
  turn it, focus a pin's element, and use the custom actions Undo, Redo, Restart and Check and the container's Reset
  view. Then with a hardware keyboard: ↑ and ↓, Tab and Shift-Tab, P and Shift-P, → and ← (also with no wheel selected),
  Escape, ⌘Z, ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `sweep-feel`, `twist-to-turn`, `voiceover-adjust`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a twist of a free wheel previews at most one sector and its release sends
  exactly one turn of +1 or −1, the geared wheels of its train following it, while the preview never changes the play;
  choosing another part discards a previewed turn without spending a move; a drag on the core or a fixed ring is refused
  once with the cue lockWheel and "Wheel w is fixed", a drag on a geared wheel once with the cue showDriver and "Wheel w
  follows wheel d — turn wheel d", and the drag then orbits; a tap on a pin reads "Pin p, between wheel s and wheel s +
  1, spoke q: …" with "holds" or "differs" and sends nothing; a tap on a belt selects its geared wheel; → or ← with no
  wheel selected announces "Select a wheel first"; a drag elsewhere orbits the camera at π/600 rad per point and a pinch
  or double tap changes only the view, never the play; the VoiceOver adjustment, the keyboard and touch give the same
  actions and move counts for the same intent; the sweep follows the finger and feels immediate to the owner (recorded
  observation).
- **Gating:** yes. **Covers:** T-R03G0606-033.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner drags, taps, pinches and double-taps, turns VoiceOver on
  and off and connects a hardware keyboard to each device; the campaign does not synthesise touches, gestures or key
  presses on hardware.
- **Status:** pending device campaign.

### GL-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels gl-001 and gl-002: select and turn
  a wheel with its adjustable element (increment, decrement), read each pin's element, solve gl-001 and gl-002 (the
  shorter way round may be a turn back) with the custom actions Undo, Redo, Restart and Check where needed and
  acknowledge the last instruction; then, at the largest accessibility text size, open the level list and scroll through
  its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Drag a wheel around the lock to turn it one sector, or select it and use the
  arrows.", "Turn until every pin sees its colour step, then press Check.", "A wheel turns both ways: the shorter way
  round may be backward.", "Undo, Redo and Restart are free; only turns use moves.") are shown and spoken once each, in
  order; every wheel element reads its label "Wheel w" and its value (its kind, "fixed", "free" or "geared on wheel d,
  with it" or "against it"; "sector r of S"; the hue it shows at each pinned spoke; and "same hue as wheel k at spoke q"
  for each clash), every pin element its label "Pin p" and its value ("between wheel s and wheel s + 1, spoke q: inner
  …, needs …, shows …, holds" or "differs"), hues are named by number and glyph, never by colour name, and "Solved —
  undo or restart to keep playing" is spoken on each solve; at the largest text size the level list's 5 bands of 20
  levels show number, state and unaided mark unclipped and legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0607-026, T-R03G0606-033.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### GL-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level gl-001, open gl-002 and make two accepted turns without checking, send the app to the
  background, end it from the app switcher and reopen Gradient Locksmith. Then turn airplane mode on (Wi-Fi and cellular
  off), end and reopen the app again, and let the campaign open and solve levels gl-001 … gl-100 in order with their
  bundled certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen gl-002 is open with the same wheel offsets and moves spent (the undo history is not kept,
  by design), gl-001 is solved and its kept solution is offered; with airplane mode on every level gl-001 … gl-100 opens
  and is solved, and no network, store, account or permission prompt appears; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0608-024.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### GL-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g06.gradient-locksmith, dismiss the tutorial and solve levels gl-001,
  gl-002 and gl-003 with the panel's wheel buttons, Turn left, Turn right and Check, reading the status after each; end
  and reopen the app, choose Watch on gl-001, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels gl-001, gl-002 and
  gl-003 read "Every pin holds: the lock opens." and show as solved in the level list with gl-004 open; Watch steps the
  kept solution of gl-001 to "Step n of n" ending solved, and Stop returns to the play that was left with the progress
  and kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0608-024.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### GL-D8 — Reduce Motion, Reduce Flashing, Differentiate Without Color and the portrait first view

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level, spend a level's move budget and then try one more turn (a
  refusal whose cue is flashBudget); with Reduce Motion on, drag the core (cue lockWheel) and a geared wheel (cue
  showDriver), reset the view, open a level and watch the belts of a playing level with a geared wheel; with
  Differentiate Without Color on, open gl-021 (two free wheels), gl-061 (a fixed ring and a geared wheel) and gl-081
  (the big lock); then turn each setting off and repeat. On D1 in portrait, open gl-001 and gl-082 and look at the first
  view.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`,
  `portrait-first-view`.
- **Pass:** With Reduce Flashing on the open celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow uses the reduced graph
  and the move counter turns bold outlined for 1 s instead of pulsing; with Reduce Motion on no wheel shakes or wobbles
  (the refusal is still shown and announced), the driver highlight of showDriver stays steady, the belt pulse holds
  still at beat 0 with every hue unchanged, and the camera cuts instead of gliding when the view resets or a level
  opens; with Differentiate Without Color on every glass sector block carries the hue glyph clue of the hue it shows (4
  shapes × solid, stripes or dots) and every peg the clue of the hue its pin needs, so a pin holds exactly when its peg
  and the outer block at its spoke carry the same clue, while handles, teeth, belts and the hub carry none and every
  wheel kind keeps its silhouette; in portrait on D1 the centre of every glass block's top face and of every peg head
  lies at least 22 points inside every edge of the first view; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0607-026.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings and holds D1 upright for the portrait view.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0604-020 (R03-G06-04, scene compiler): frame time and memory of the gl-082 scene — GL-D2.
- T-R03G0605-024 (R03-G06-05, lighting): the lit frame per tier, thermal behaviour and the look on device screens —
  GL-D2, GL-D3.
- T-R03G0606-033 (R03-G06-06, touch): touch latency, the sweep feel of wheels, VoiceOver and the hardware keyboard
  (GL-D4) and VoiceOver in the tutorial — GL-D5.
- T-R03G0607-026 (R03-G06-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (GL-D5) and hue clues with Differentiate Without Color, Reduce Flashing, Reduce Motion and the portrait first
  view on the phone — GL-D8.
- T-R03G0608-024 (R03-G06-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (GL-D6) and the kept solution watched after a relaunch — GL-D7.
- T-R03G0609-026 (R03-G06-09, regression): frame time and memory at each tier (GL-D2) and memory over the stress session
  — GL-D3.

GL-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G06-01, R03-G06-02
and R03-G06-03 have no [device] task (pure logic).
