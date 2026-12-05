# Color Alchemy Spires — device campaign plan (R03-G05-10)

This is the written plan of R03-G05-10 (FR-R03G0510-009 and FR-R03G0510-010 of
[spec.md](../../../specs/r03-g05-10-implementation-lock-and-device-read/spec.md), research R6), dated 2026-12-05. These
rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 → D3, and
D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until then
every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout number
is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G05-09 and
R03-G05-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g05.color-alchemy-spires` checks the definition: its shape, the scenario names against the manifest, the devices
against the ledger, and that every open [device] task of `specs/r03-g05-0[1-9]-*` is covered; `release_check.py` runs it
as the step `device-rows-r03-g05`. Runs are short (minutes at most, no soak) and a longer session is bounded by
arithmetic from the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a
round-three game on D3, which only the device campaign runs.

## Color Alchemy Spires as built

Color Alchemy Spires (`r03-g05.color-alchemy-spires`, premium, a candidate until X-R03-G05) asks the player to stack
hue-shifting glass discs from a tray onto plinths so that every beam, shifted by each disc it passes, arrives at the hue
its receiver shows. Hues are the twelve steps of a colour wheel; a disc of kind k has k + 2 sides and turns a beam's hue
by its kind's step, modulo 12. A board has at most 36 cells (plinths, rocks and fixed spires), up to 12 beams and up to
three discs per spire, and the tray holds up to six kinds. A place puts a disc of a kind on a plinth and a lift takes
the top disc back to the tray; each spends one move. Undo, Redo and Restart are free, and Check tests whether every beam
arrives. The 100 levels `cas-001` … `cas-100` come in 5 bands of 20 with a certified witness each; four quality tiers
(`level-0` … `level-3`) keep the same hues, arrivals and disc shapes at a lower cost, chosen by a quality governor. On
the touch screen a disc is carried from the tray onto a plinth, or from a spire back to the tray, and applies one action
on release, or a tray kind is armed by a tap and placed by a tap on a plinth; a tap on a beam reads it; a drag elsewhere
orbits the camera, a pinch changes its distance and a double tap on empty space resets the view; a hardware keyboard and
VoiceOver's adjustable plinth elements and tray buttons reach the same actions. A solve in normal play keeps its winning
actions, which can be watched step by step. Opening it needs the premium unlock; the device campaign uses the testing
entitlement argument, never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G05 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G05 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G05 |

Every row runs on D1, D2 and D3, in that order, except CAS-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Color Alchemy Spires' manifest by id on each device: `launch-first-frame`,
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

### CAS-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Color Alchemy Spires from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g05.color-alchemy-spires), 200 times per device across the four tiers level-0 … level-3;
  the campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the nine programs of
  ColorAlchemySpiresShaders.programOrder, the backdrop and the plain, highlighted and clued spire, rock and beam
  programs built from the eleven pinned expanded sources, compile during preparation); stage times recorded for 200
  samples per device and tier (docs/performance/budgets.md, proposal). Without the entitlement the session is refused
  with notEntitled, nothing is prepared or drawn and the shared paywall is shown instead of the game; no purchase is
  made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### CAS-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and a band-5 level (levels cas-081 … cas-100, with rocks
  and no spare disc in the tray) pinned to tiers level-0, level-1, level-2 and level-3 in turn, then with automatic
  tiers (the quality governor); the campaign records each frame's interval and the memory footprint per tier while glass
  discs are carried from the tray and stacked on plinths and lifted again, the spires grow and shrink, the beams change
  hue at every disc they pass and their pulses travel, receivers are reached or missed and the solve celebration plays,
  and the owner looks at the lit picture on the device screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier, the
  band-5 scene included; the lit frame's cost per tier is the presented-frame interval (time on the graphics processor
  is not observable on this rendering path, docs/performance/budgets.md); the hue of every beam segment, the arrival of
  every beam at its receiver and the side count of every disc kind are the same on every tier (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0504-020, T-R03G0505-026, T-R03G0509-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### CAS-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, discs dragged from the tray onto plinths and back to
  the tray and placed and lifted by taps, plays checked to solves and to beams that arrive at the wrong hue, refusals
  provoked (a rock, a fixed spire, a full stack, an empty tray kind, a spent move budget), undo, redo and restart, hints
  shown at all three levels, plinths and beams tapped and read, the camera orbited, pinched and reset, kept solutions
  watched, the app sent to the background and resumed; the campaign samples memory footprint, thermal state and the
  quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0505-026, T-R03G0509-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### CAS-D4 — Touch and spatial interaction: the carry feel of discs, VoiceOver and the hardware keyboard

- **Devices:** D1, D2, D3.
- **Procedure:** drag a disc from a tray slot onto a plinth (the spire previews the disc while the carry hovers over it)
  and release; drag the top disc of a spire back to the tray and release; carry a disc and release it over empty space;
  tap a tray slot to arm its kind and then a plinth to place it, tap the armed slot again to disarm it, and tap the slot
  of the top disc of a selected plinth to lift it; drag an empty tray slot and a fixed spire; tap a beam to select it
  and hear its reading; drag a rock and empty space to orbit the camera, pinch to change the distance and double-tap
  empty space to reset the view; tap empty space to clear the selection. With VoiceOver on, focus a plinth's element,
  swipe up or down to choose the kind to place and activate it, use its action Lift top disc, activate a tray kind's
  button, and use the custom actions Undo, Redo, Restart and Check. Then with a hardware keyboard: the arrows, Tab and
  Shift-Tab, B and Shift-B, the digits 1 … 6, Return, Delete, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `carry-feel`, `tap-to-place`, `voiceover-adjust`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a carry from the tray onto a plinth sends exactly one place and a carry
  from a spire to the tray exactly one lift on release, a carry released anywhere else sends nothing, and while it
  hovers the target spire shows the previewed stack without changing the play; a tap on a slot arms or disarms its kind
  and a tap on a plinth places the armed kind (rocks, fixed spires and full stacks are refused by the rules); a drag on
  an empty slot is refused once with the cue flashTray and "Kind k: none left", a drag on a fixed spire once with the
  cue lockSpire and "Fixed spires cannot change", and the drag then orbits; a tap on a beam reads "Beam b, …" with its
  arrival, need and "holds" or "differs" and sends nothing; a drag elsewhere orbits the camera at π/600 rad per point
  and a pinch or double tap changes only the view, never the play; the VoiceOver adjustment, the keyboard and touch give
  the same actions and move counts for the same intent; the carry follows the finger and feels immediate to the owner
  (recorded observation).
- **Gating:** yes. **Covers:** T-R03G0506-032.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner drags, taps, pinches and double-taps, turns VoiceOver on
  and off and connects a hardware keyboard to each device; the campaign does not synthesise touches, gestures or key
  presses on hardware.
- **Status:** pending device campaign.

### CAS-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels cas-001 and cas-002: arm a kind
  with its tray button, choose and place a disc on a plinth with its adjustable element (increment, decrement,
  activate), lift a wrong disc with Lift top disc, solve cas-001 and cas-002 with the custom actions Undo, Redo, Restart
  and Check where needed, read each beam's element and acknowledge the last instruction; then, at the largest
  accessibility text size, open the level list and scroll through its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Drag a disc from the tray onto a plinth, or tap a tray disc and then the plinth.",
  "Make every beam arrive at the hue its receiver shows, then press Check.", "A wrong disc must come off first: drag it
  back to the tray.", "Undo, Redo and Restart are free; only places and lifts use moves.") are shown and spoken once
  each, in order; every plinth element reads its label "Plinth row r column c" and its value (the discs from the bottom,
  "n free" and the hues each crossing beam enters and leaves with, plus "to place: kind k" while a kind is armed), every
  rock and fixed spire "Rock row r column c" or "Fixed spire row r column c", every tray button "Kind k, s sides, turns
  hue by t" and its count, every beam element its label "Beam b, …" and its state ("arrives hue a, needs hue t, holds"
  or "differs"), and "Every beam arrives: solved." is spoken on each solve; at the largest text size the level list's 5
  bands of 20 levels show number, state and unaided mark unclipped and legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0507-022, T-R03G0506-032.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### CAS-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level cas-001, open cas-002 and make two accepted places or lifts without checking, send the app
  to the background, end it from the app switcher and reopen Color Alchemy Spires. Then turn airplane mode on (Wi-Fi and
  cellular off), end and reopen the app again, and let the campaign open and solve levels cas-001 … cas-100 in order
  with their bundled certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen cas-002 is open with the same discs on its plinths, the same tray counts and moves spent
  (the undo history is not kept, by design), cas-001 is solved and its kept solution is offered; with airplane mode on
  every level cas-001 … cas-100 opens and is solved, and no network, store, account or permission prompt appears;
  recorded observation.
- **Gating:** yes. **Covers:** T-R03G0508-025.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### CAS-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g05.color-alchemy-spires, dismiss the tutorial and solve levels
  cas-001, cas-002 and cas-003 with the panel's plinth and kind buttons, Place, Lift and Check, reading the status after
  each; end and reopen the app, choose Watch on cas-001, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels cas-001, cas-002 and
  cas-003 read "Every beam arrives: solved." and show as solved in the level list with cas-004 open; Watch steps the
  kept solution of cas-001 to "Step n of n" ending solved, and Stop returns to the play that was left with the progress
  and kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0508-025.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### CAS-D8 — Reduce Motion, Reduce Flashing, Differentiate Without Color and the portrait first view

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level, tap the slot of a kind with none left (cue flashTray), spend a
  level's move budget and then try one more place (a refusal whose cue is flashBudget); with Reduce Motion on, place a
  disc on a rock (cue shakeSpire) and drag a fixed spire (cue lockSpire), reset the view, open a level and watch the
  beams of a playing level; with Differentiate Without Color on, open cas-021 (crossing beams), cas-061 (two heights)
  and cas-081 (the wide board); then turn each setting off and repeat. On D1 in portrait, open cas-001 and cas-100 and
  look at the first view.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`,
  `portrait-first-view`.
- **Pass:** With Reduce Flashing on the solve celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow uses the reduced graph,
  the move counter turns bold outlined for 1 s instead of pulsing and the tray slot is outlined for 1 s instead of
  pulsing; with Reduce Motion on no spire shakes or wobbles (the refusal is still shown and announced), the beam pulse
  holds still at beat 0 with every hue unchanged, and the camera cuts instead of gliding when the view resets or a level
  opens; with Differentiate Without Color on every beam segment carries the hue glyph clue of the hue it carries (4
  shapes × solid, stripes or dots), the emitter that of its source hue and the receiver that of its target hue, so a
  beam arrives exactly when its last segment and its receiver carry the same clue, and every disc kind keeps its side
  count; in portrait on D1 the centre of every cell's base top and of every tray pad lies at least 22 points inside
  every edge of the first view; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0507-022.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings and holds D1 upright for the portrait view.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0504-020 (R03-G05-04, scene compiler): frame time and memory of a band-5 scene — CAS-D2.
- T-R03G0505-026 (R03-G05-05, lighting): the lit frame per tier, thermal behaviour and the look on device screens —
  CAS-D2, CAS-D3.
- T-R03G0506-032 (R03-G05-06, touch): touch latency, the carry feel of discs, VoiceOver and the hardware keyboard
  (CAS-D4) and VoiceOver in the tutorial — CAS-D5.
- T-R03G0507-022 (R03-G05-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (CAS-D5) and hue clues with Differentiate Without Color, Reduce Flashing, Reduce Motion and the portrait first
  view on the phone — CAS-D8.
- T-R03G0508-025 (R03-G05-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (CAS-D6) and the kept solution watched after a relaunch — CAS-D7.
- T-R03G0509-031 (R03-G05-09, regression): frame time and memory at each tier (CAS-D2) and memory over the stress
  session — CAS-D3.

CAS-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G05-01, R03-G05-02
and R03-G05-03 have no [device] task (pure logic).
