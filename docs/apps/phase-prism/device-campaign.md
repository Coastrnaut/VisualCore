# Phase Prism — device campaign plan (R03-G08-10)

This is the written plan of R03-G08-10 (FR-R03G0810-009 and FR-R03G0810-010 of
[spec.md](../../../specs/r03-g08-10-implementation-lock-and-device-read/spec.md), Clarifications Q4), dated 2026-12-11.
These rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 →
D3, and D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until
then every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout
number is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G08-09 and
R03-G08-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g08.phase-prism` checks the definition: its shape, the scenario names against the manifest, the devices against the
ledger, and that every open [device] task of `specs/r03-g08-0[1-9]-*` is covered; `release_check.py` runs it as the step
`device-rows-r03-g08`. Runs are short (minutes at most, no soak) and a longer session is bounded by arithmetic from the
short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a round-three game on
D3, which only the device campaign runs.

## Phase Prism as built

Phase Prism (`r03-g08.phase-prism`, premium, a candidate until X-R03-G08) asks the player to turn the dials of a crystal
so that coherent light fills every gold target ring while leaving every trap cage dark, then to press Check. Up to three
packets of light (cyan, magenta, amber) enter from their sources on the top layer and cross 2 … 8 layers of 2 … 6 lanes
of quarter-turn couplers (chambers); the phase a packet sees in a chamber is (harmonic · arm + dial) mod 4, so every
intensity is an exact fraction n of 4^k at layer k. A chamber's dial turns a quarter at a time and wraps over its four
pointer positions; a fixed chamber never turns, and a packet's harmonic dial moves through its allowed harmonics (a
packet with one allowed harmonic is locked). A turn of one dial by +1 or −1 spends one move; Undo, Redo and Restart are
free, and Check tests whether every target ring is full and every trap cage dark. The 100 levels `pp-001` … `pp-100`
come in 5 bands of 20 with a certified witness each, the largest scene being pp-093 (8 layers, 6 lanes, 8 chambers, 3
packets and 6 traps); four quality tiers (`level-0` … `level-3`) keep the same intensities, rings, cages and silhouettes
at a lower cost, chosen by a quality governor. On the touch screen a sweep round a chamber's hub turns its dial and a
sideways sweep on a source steps its harmonic, one step on release; a tap on a chamber, source, target ring or trap cage
selects it and reads it, a tap on a light bead reads it; a drag elsewhere orbits the camera, a pinch changes its
distance and a double tap on empty space resets the view; a hardware keyboard and VoiceOver's adjustable dial elements
reach the same actions. With clues on, every light bead and source carries its packet's mark and every ring and cage a
mark of its state. A solve in normal play keeps its winning turns, which can be watched step by step. Opening it needs
the premium unlock; the device campaign uses the testing entitlement argument, never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G08 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G08 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G08 |

Every row runs on D1, D2 and D3, in that order, except PP-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Phase Prism's manifest by id on each device: `launch-first-frame`,
`input-response`, `completion`, `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`,
`cancel-prepare`, `full-playthrough` and `hero`. The acceptance rows and the fault cases of the manifest stay
simulator-only: they are pure rule outcomes, which the host and the simulator already prove and which a device cannot
change.

## Owner actions

The devices in hand, unlocking them, trusting the computer, the developer-mode and signing steps, installing the
automation build, charging and unplugging, turning VoiceOver, the text size, Reduce Motion, Reduce Flashing,
Differentiate Without Color and airplane mode on and off, connecting a hardware keyboard, sweeping, tapping, pinching
and double-tapping, holding the phone upright, and ending the app from the app switcher are done by the owner. Each such
step is recorded by the campaign as `BLOCKED_OWNER_ACTION` with its exact steps when it reaches it, never waited for,
and the other rows continue. No purchase is made: the entitlement comes from the testing argument.

## Rows

### PP-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Phase Prism from the catalog with the testing arguments (-vcCandidates -uitestEntitlement premium
  -openExperience r03-g08.phase-prism), 200 times per device across the four tiers level-0 … level-3; the campaign
  records preparation, shader set-up and first present as stage times. Then open it once without the entitlement
  argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the eighteen programs of
  PhasePrismShaders.programOrder, the backdrop, frame, cages, chambers, sources, rings and lights programs, the
  highlighted cages, chambers, sources and rings programs, the clued cages, sources, rings and lights programs and the
  clued-highlighted cages, sources and rings programs built from the 20 pinned expanded sources, compile during
  preparation); stage times recorded for 200 samples per device and tier (docs/performance/budgets.md, proposal).
  Without the entitlement the session is refused with notEntitled, nothing is prepared or drawn and the shared paywall
  is shown instead of the game; no purchase is made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### PP-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and level pp-093 (the curriculum's largest scene: 8 layers,
  6 lanes, 8 chambers, 3 packets and 6 traps) pinned to tiers level-0, level-1, level-2 and level-3 in turn, then with
  automatic tiers (the quality governor); the campaign records each frame's interval and the memory footprint per tier
  while the chambers' phase dials and the packets' harmonic dials are turned one step either way and the beads below
  re-light to the new interference, the sources shimmer, the target rings glow gold as they fill or stay dim, the trap
  cages turn red where a packet lights them, the crystal is checked and the solve celebration plays, and the owner looks
  at the lit picture on the device screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier, the
  pp-093 scene included; the lit frame's cost per tier is the presented-frame interval (time on the graphics processor
  is not observable on this rendering path, docs/performance/budgets.md); the intensity of every light bead, which
  target rings are full and which trap cages are lit, the pointer of every chamber, the harmonic of every source and the
  silhouette of every chamber, source, ring and cage are the same on every tier (recorded observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0804-016, T-R03G0805-020, T-R03G0809-040.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### PP-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, chambers swept round their hubs and sources swept
  sideways and both turned with the Phase and Harmonic buttons of the panel, crystals checked that shine and that do not
  shine yet (a dim bead, a lit trap), refusals provoked (a fixed chamber, a packet with one harmonic, a spent move
  budget, nothing to undo or redo), undo, redo and restart, hints shown at all three levels, chambers, sources, target
  rings, trap cages and light beads tapped and read, the camera orbited, pinched and reset, kept solutions watched, the
  app sent to the background and resumed; the campaign samples memory footprint, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0805-020, T-R03G0809-040.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### PP-D4 — Touch and spatial interaction: the sweep feel of the dials, VoiceOver and the hardware keyboard

- **Devices:** D1, D2, D3.
- **Procedure:** sweep round the hub of an adjustable chamber (the pointer previews one quarter turn forward or back
  while the sweep lasts; near the chamber's projected centre, or where it is seen edge-on, the step follows the finger's
  sideways travel) and release; sweep back the other way; sweep sideways on the source of a packet with two or more
  allowed harmonics; sweep a fixed chamber (from pp-022) and the source of a packet with one harmonic; spend a level's
  move budget and sweep once more; tap a chamber and a source to select them and hear their readings, a target ring and
  a trap cage to select them and hear theirs, and a light bead to hear its reading; choose another part while a step is
  previewed; drag the frame and empty space to orbit the camera, pinch to change the distance and double-tap empty space
  to reset the view; tap empty space to clear the selection. With VoiceOver on, focus a chamber's or a source's
  adjustable element and swipe up or down to step it, focus a target ring's and a trap cage's element, and use the
  custom actions Undo, Redo, Restart and Check and the container's Reset view. Then with a hardware keyboard: Tab and
  Shift-Tab, P and Shift-P, B and Shift-B, T and Shift-T, → and ← (also with no chamber or source selected), Escape, ⌘Z,
  ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `sweep-feel`, `sweep-to-step`, `voiceover-adjust`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a sweep of a dial previews at most one step and its release sends exactly
  one step of +1 or −1 of that dial, while the preview never changes the play; a step over a spent move budget keeps the
  shown setting, shows the cue flashBudget once and on release sends nothing and announces "No moves left — undo or
  restart"; choosing another part discards a previewed step without spending a move; a drag on a fixed chamber is
  refused once with the cue lockDial and "Chamber i is fixed", a drag on the source of a packet with one harmonic once
  with the cue lockDial and "Packet p has one harmonic", and the drag then orbits; a tap on a chamber reads "Chamber i,
  layer k, lanes a and a + 1; adjustable" (or "fixed") with its arm and "pointer <up|right|down|left>, d of 4", a tap on
  a source "Packet p <cyan|magenta|amber>, lane l; harmonic h" with "k of n" or "fixed", a tap on a target ring "Bead
  for packet p at layer k, lane l: needs full, has …" with "lit" or "dim", a tap on a trap cage "Trap at layer k, lane
  l: dark" or "lit by packet p, …", and a tap on a light bead "Packet p <colour>, layer k, lane l: n of 4^k" (or
  "full"), the last leaving the selection as it was and none sending anything; a step key with no dial selected
  announces "Select a chamber or a source first"; a drag elsewhere orbits the camera at π/600 rad per point and a pinch
  or double tap changes only the view, never the play; the VoiceOver adjustment, the keyboard and touch give the same
  actions and move counts for the same intent; the sweep follows the finger and feels immediate to the owner (recorded
  observation).
- **Gating:** yes. **Covers:** T-R03G0806-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner sweeps, taps, pinches and double-taps, turns VoiceOver on
  and off and connects a hardware keyboard to each device; the campaign does not synthesise touches, gestures or key
  presses on hardware.
- **Status:** pending device campaign.

### PP-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels pp-001 and pp-002: step chamber
  1's dial with its adjustable element (increment, decrement), read the target ring's element, solve pp-001 and pp-002
  (pp-002 needs one turn back) with the custom actions Undo, Redo, Restart and Check where needed and acknowledge the
  last instruction; then, at the largest accessibility text size, open the level list and scroll through its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Sweep around a chamber to turn its dial, or select it and use the arrows.", "When
  every gold ring is full and every cage dark, press Check.", "Dials turn both ways: one step back can beat three
  forward.", "Undo, Redo and Restart are free; only turns use moves.") are shown and spoken once each, in order; every
  chamber element reads its label "Chamber i" and its value ("layer k, lanes a and a + 1"; "fixed" or "adjustable"; "arm
  m"; "pointer <up|right|down|left>, d of 4"), every source element its label "Packet p" and its value
  ("<cyan|magenta|amber>, lane l"; "harmonic h"; "k of n" or "fixed"), every target ring element its label "Bead for
  packet p at layer k, lane l", its value ("needs full, has n of 4^k, dim" or "needs full, has full, lit") and, while
  not full, its hint "Short by m of 4^k.", every trap cage element its label "Trap at layer k, lane l" and its value
  ("dark" or "lit by packet p, …"); intensities are read as exact fractions and states in words, the packet number
  always before its colour word, and "Solved — undo or restart to keep playing" is spoken on each solve; at the largest
  text size the level list's 5 bands of 20 levels show number, state and unaided mark unclipped and legible; recorded
  observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0807-024, T-R03G0806-031.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### PP-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level pp-001, open pp-002 and make one accepted turn without checking, send the app to the
  background, end it from the app switcher and reopen Phase Prism. Then turn airplane mode on (Wi-Fi and cellular off),
  end and reopen the app again, and let the campaign open and solve levels pp-001 … pp-100 in order with their bundled
  certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen pp-002 is open with the same chamber pointers and packet harmonics and moves spent (the
  undo history is not kept, by design), pp-001 is solved and its kept solution is offered; with airplane mode on every
  level pp-001 … pp-100 opens and is solved, and no network, store, account or permission prompt appears; recorded
  observation.
- **Gating:** yes. **Covers:** T-R03G0808-023.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### PP-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g08.phase-prism, dismiss the tutorial and solve levels pp-001, pp-002
  and pp-003 with the panel's chamber and packet buttons, Phase −, Phase +, Harmonic −, Harmonic + and Check, reading
  the status after each; end and reopen the app, choose Watch on pp-001, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels pp-001, pp-002 and
  pp-003 read "Every ring is full and every cage dark: the crystal shines." and show as solved in the level list with
  pp-004 open; Watch steps the kept solution of pp-001 to "Step n of n" ending solved, and Stop returns to the play that
  was left with the progress and kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0808-023.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### PP-D8 — Clues, Reduce Flashing, Reduce Motion, the portrait first view and the look on device screens

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level, spend a level's move budget and then try one more turn (a
  refusal whose cue is flashBudget); with Reduce Motion on, sweep a fixed chamber and the source of a packet with one
  harmonic (cue lockDial), reset the view, open a level and watch the sources and beads of a playing level; with
  Differentiate Without Color on, open pp-022 (the first fixed chamber, two traps), pp-082 (three packets, nine
  chambers) and pp-093 (the largest scene, six traps); then turn each setting off and repeat, looking at the lit picture
  of each level on the device screen. On D1 in portrait, open pp-001 and pp-082 and look at the first view.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`,
  `portrait-first-view`, `look-on-screen`.
- **Pass:** With Reduce Flashing on the solve celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow uses the reduced graph
  and the move counter turns bold outlined for 1 s instead of pulsing on flashBudget; with Reduce Motion on no dial
  wobbles (the refusal is still shown and announced), the sources' shimmer and rhythm hold still at beat 0, and the
  camera cuts instead of gliding when the view resets or a level opens; with Differentiate Without Color on every light
  bead and source emitter carries its packet's mark (packet 1 circle solid, packet 2 triangle stripes, packet 3 square
  dots), every target ring diamond solid while full and diamond stripes while not full, and every trap cage plus dots
  while dark and plus crosshatch while lit, each clue changing on the same frame as the glow, while the chambers, the
  frame and the pointers carry none; the lit picture on each device screen shows the frosted chambers, the three packet
  colours, the gold full rings and the red lit cages distinct and legible to the owner (recorded observation); in
  portrait on D1 the centre of every chamber body, every source emitter, every target ring and the middle of every trap
  cage lie at least 22 points inside every edge of the first view; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0807-024, T-R03G0805-020.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings, holds D1 upright for the portrait view and looks at each device screen.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0804-016 (R03-G08-04, scene compiler): frame time and memory of the largest curriculum scene, pp-093 — PP-D2.
- T-R03G0805-020 (R03-G08-05, lighting): the lit frame per tier (PP-D2), thermal behaviour (PP-D3) and the look on
  device screens — PP-D8.
- T-R03G0806-031 (R03-G08-06, touch): touch latency, the sweep feel of the dials, VoiceOver and the hardware keyboard
  (PP-D4) and VoiceOver in the tutorial — PP-D5.
- T-R03G0807-024 (R03-G08-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (PP-D5) and packet, ring and cage clues with Differentiate Without Color, Reduce Flashing, Reduce Motion and the
  portrait first view on the phone — PP-D8.
- T-R03G0808-023 (R03-G08-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (PP-D6) and the kept solution watched after a relaunch — PP-D7.
- T-R03G0809-040 (R03-G08-09, regression): frame time and memory at each tier (PP-D2) and memory over the stress session
  — PP-D3.

PP-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G08-01, R03-G08-02
and R03-G08-03 have no [device] task (pure logic).
