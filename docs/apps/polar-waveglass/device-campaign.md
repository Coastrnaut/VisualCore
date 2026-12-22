# Polar Waveglass — device campaign plan (R03-G09-10)

This is the written plan of R03-G09-10 (FR-R03G0910-009 and FR-R03G0910-010 of
[spec.md](../../../specs/r03-g09-10-implementation-lock-and-device-read/spec.md), Clarifications Q4), dated 2026-12-22.
These rows need real devices. They run only after `ImplementationLock-100` (CLAUDE.md rule 5), in the order D1 → D2 →
D3, and D3 is not updated from iPadOS 26.5; a campaign that finds D3 on another version is refused, not adapted. Until
then every row is "pending device campaign", and no launch, frame, memory, thermal, latency, accessibility or layout
number is claimed anywhere. Simulator results never stand in for these rows: the simulator evidence of R03-G09-09 and
R03-G09-10 (the regression, the golden frames and the interface journey) is a development signal, not device evidence.
The campaign is UA-F13's `scripts/run_device_campaign.py`, which reads [device-rows.json](device-rows.json); this page
is its human-readable twin and says the same things. `python3 scripts/check_device_rows.py --experience
r03-g09.polar-waveglass` checks the definition: its shape, the scenario names against the manifest, the devices against
the ledger, and that every open [device] task of `specs/r03-g09-0[1-9]-*` is covered; `release_check.py` runs it as the
step `device-rows-r03-g09`. Runs are short (minutes at most, no soak) and a longer session is bounded by arithmetic from
the short run (owner ruling of 2026-11-13), except the 30-minute stress session that OD-08 requires of a round-three
game on D3, which only the device campaign runs.

## Polar Waveglass as built

Polar Waveglass (`r03-g09.polar-waveglass`, premium, a candidate until X-R03-G09) asks the player to shape the rim of a
glass disk into an iris whose crests sit inside every gate while the rim sweeps through no shard, then to press Check.
The rim stands at 24 spokes; its radius at each is the disk's base radius plus one cosine wave per lens (1 … 4 lenses),
each wave set by three dials: petals (the angular mode, 1 … 6), amplitude (1 … 4) and twist (on the ring of 24, 15° a
step). A crest is a spoke higher than both neighbours and carries a bead; a gate is a post on its spoke that must hold a
crest inside its radius window, and a shard is a radius band between two spokes that the rim must not sweep through.
Petals and amplitude step cyclically over their allowed values and twist round the ring; a dial with one allowed value,
or a twist marked fixed, never turns. A step of one dial by +1 or −1 spends one move of the level's budget; Undo, Redo
and Restart are free, and Check judges every gate, then stray crests, then every shard. The 100 levels `pw-001` …
`pw-100` come in 5 bands of 20 with a certified witness each, the largest scene being pw-095 (4 lenses, 4 gates and 8
shards); four quality tiers (`level-0` … `level-3`) keep the same radii, states, rim glow by radius and palette colours
at a lower cost (tier 3 without glow, shimmer or film), chosen by a quality governor. On the touch screen a sweep round
a lens's hub turns its twist and a sideways sweep on its petal or amplitude marks steps that dial, one step on release;
a tap on a dial, crest, gate or shard selects it and reads it, a tap on the rim tube reads its spoke; a drag elsewhere
orbits the camera, a pinch changes its distance and a double tap on empty space resets the view; a hardware keyboard and
VoiceOver's adjustable dial elements reach the same actions. With clues on, every crest bead, gate and shard carries a
mark of its state. A solve in normal play keeps its winning steps, which can be watched step by step. Opening it needs
the premium unlock; the device campaign uses the testing entitlement argument, never a purchase.

## Devices

| Device | Model | Ledger row |
|---|---|---|
| D1 | iPhone 15 | DEV1-R03-G09 |
| D2 | iPad Pro 13-inch (M5) | DEV2-R03-G09 |
| D3 | iPad (A16) on iPadOS 26.5 (not updated) | DEV3-R03-G09 |

Every row runs on D1, D2 and D3, in that order, except PW-D3: the 30-minute stress session runs on D3 only (OD-08).

## Device scenario set

The campaign runs these 11 scenarios of Polar Waveglass's manifest by id on each device: `launch-first-frame`,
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

### PW-D1 — Launch, first frame and the premium lock

- **Devices:** D1, D2, D3.
- **Procedure:** open Polar Waveglass from the catalog with the testing arguments (-vcCandidates -uitestEntitlement
  premium -openExperience r03-g09.polar-waveglass), 200 times per device across the four tiers level-0 … level-3; the
  campaign records preparation, shader set-up and first present as stage times. Then open it once without the
  entitlement argument and observe the premium lock.
- **Measurements:** `launch`, `first-frame`, `premium-lock`.
- **Pass:** No shader program is compiled after the experience became interactive (the seventeen programs of
  PolarWaveglassShaders.programOrder, the backdrop, frame, shards, disk, lenses, gates and rim programs, the highlighted
  lenses, gates, shards and rim programs, the clued shards, gates and rim programs and the clued-highlighted shards,
  gates and rim programs built from the 19 pinned sources, compile during preparation); stage times recorded for 200
  samples per device and tier (docs/performance/budgets.md, proposal). Without the entitlement the session is refused
  with notEntitled, nothing is prepared or drawn and the shared paywall is shown instead of the game; no purchase is
  made (recorded observation).
- **Gating:** yes. **Covers:** launch, first-frame.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. No purchase is made in this row: the entitlement comes from the
  testing argument, and buying is owner-only.
- **Status:** pending device campaign.

### PW-D2 — Frame time and memory per tier

- **Devices:** D1, D2, D3.
- **Procedure:** run the hero and full-playthrough scenarios and level pw-095 (the curriculum's largest scene: 4 lenses,
  4 gates and 8 shards) pinned to tiers level-0, level-1, level-2 and level-3 in turn, then with automatic tiers (the
  quality governor); the campaign records each frame's interval and the memory footprint per tier while the lenses'
  petal, amplitude and twist dials are stepped one step either way and the rim re-forms to the new sum of waves, the
  crest beads glow gold where a gate holds them, amber where they miss their window and red where no gate stands, the
  gates glow cyan as they hold, the shards turn red where the rim sweeps through their band, the rim shimmers, the iris
  is checked and the solve celebration blooms, and the owner looks at the lit picture on the device screen.
- **Measurements:** `frame-pacing`, `frame-time-per-tier`, `memory-per-tier`, `look-on-screen`.
- **Pass:** 60 frames per second with automatic tiers (30 frames per second is acceptable at tier 3, level-3) and at
  least 95% of refreshes on time, 200 samples per device; frame time and memory footprint recorded per pinned tier, the
  pw-095 scene included; the lit frame's cost per tier is the presented-frame interval (time on the graphics processor
  is not observable on this rendering path, docs/performance/budgets.md); the rim's radius at every spoke, which crests
  are held, misplaced or stray, which gates hold, which shards are crossed, the dials of every lens, the rim glow by
  radius and the palette colours are the same on every tier, tier 3 drawing no glow, shimmer or film (recorded
  observation).
- **Gating:** yes. **Covers:** frame-pacing, T-R03G0904-020, T-R03G0905-020, T-R03G0909-043.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### PW-D3 — Memory, thermal state and the 30-minute stress session (D3 only)

- **Devices:** D3.
- **Procedure:** on D3 only (OD-08: 30 minutes on D3 for a round-three game), run the 30-minute stress session at the
  tier the quality governor chooses: levels opened from the list, twist dials swept round their hubs and petal and
  amplitude dials swept sideways and all three stepped with the panel's lens and dial pickers and step buttons, irises
  checked that bloom and that do not bloom yet (a gate with no crest, a crest outside its window, a stray crest, a
  crossed shard), refusals provoked (a fixed dial, a spent move budget, nothing to undo or redo), undo, redo and
  restart, hints shown at all three levels, dials, crests, gates, shards and rim spokes tapped and read, the camera
  orbited, pinched and reset, kept solutions watched, the app sent to the background and resumed; the campaign samples
  memory footprint, thermal state and the quality tier.
- **Measurements:** `memory`, `thermal`, `stress`.
- **Pass:** Memory flat within the declared resource budget over the session (the growth rule of feature 192); the tier
  steps down under serious thermal state and never moves more than one tier per 30 frames; thermal state and every tier
  change recorded.
- **Gating:** yes. **Covers:** memory, thermal, stress, T-R03G0905-020, T-R03G0909-043.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner keeps D3 unplugged for the stress session and tells the
  campaign the starting battery level.
- **Status:** pending device campaign.

### PW-D4 — Touch and spatial interaction: the sweep feel of the dials, VoiceOver and the hardware keyboard

- **Devices:** D1, D2, D3.
- **Procedure:** sweep round the hub of a lens with an adjustable twist (the pointer previews one step of 15° forward or
  back while the sweep lasts; near the hub's projected centre the step follows the finger's sideways travel) and
  release; sweep back the other way; sweep sideways on the amplitude marks of a lens with two or more allowed amplitudes
  (from pw-002) and on the petal marks of a lens with two or more allowed petal counts (from pw-021); sweep a fixed dial
  (pw-001's petals and amplitude, pw-002's twist); spend a level's move budget and sweep once more; tap a dial, a crest,
  a gate and a shard to select them and hear their readings, and the rim tube to hear its spoke's reading; choose
  another part while a step is previewed; drag the frame, the disk and empty space to orbit the camera, pinch to change
  the distance and double-tap empty space to reset the view; tap empty space to clear the selection. With VoiceOver on,
  focus a dial's adjustable element and swipe up or down to step it, focus a crest's, a gate's and a shard's element,
  and use the custom actions Undo, Redo, Restart and Check and the container's Reset view. Then with a hardware
  keyboard: Tab and Shift-Tab, C and Shift-C, G and Shift-G, S and Shift-S, → and ← (also with no dial selected),
  Escape, ⌘Z, ⇧⌘Z, ⌘R, Space and 0.
- **Measurements:** `touch-to-frame`, `sweep-feel`, `sweep-to-step`, `voiceover-adjust`, `hardware-keyboard`.
- **Pass:** Touch-to-frame latency recorded for 200 samples per device (median under 80 ms and 95th percentile under 150
  ms, docs/performance/budgets.md, proposal); a sweep of a dial previews at most one step and its release sends exactly
  one step of +1 or −1 of that dial, while the preview never changes the play; a step over a spent move budget is
  refused with the cue flashBudget and announces "No moves left — undo or restart", the shown setting unchanged;
  choosing another part discards a previewed step without spending a move; a drag on a fixed dial is refused once with
  the cue lockDial and "Lens i's twist is fixed", "Lens i's petals are fixed" or "Lens i's amplitude is fixed", and the
  drag then orbits; a tap on a dial reads "Lens i twist t, 15·t°, adjustable" (or "fixed"), "Lens i petals p, k of n" or
  "Lens i amplitude a, k of n" (or "fixed"), a tap on a crest "Crest at spoke s, 15·s°: radius r, " then "held by gate g
  (lo to hi)", "misplaced, gate g wants lo to hi" or "stray, no gate here", a tap on a gate "Gate g at spoke s, 15·s°,
  window lo to hi, " then "holds, crest radius r", "no crest here, radius r" or "crest radius r is outside", a tap on a
  shard "Shard s, spokes a to b, band lo to hi, clear" or "…, crossed, the rim sweeps low to high", and a tap on the rim
  tube "Rim at spoke s, 15·s°: radius r", the last leaving the selection as it was and none sending anything; a step key
  with no dial selected announces "Select a dial first"; a drag elsewhere orbits the camera at π/600 rad per point and a
  pinch or double tap changes only the view, never the play; the VoiceOver adjustment, the keyboard and touch give the
  same actions and move counts for the same intent; the sweep follows the finger and feels immediate to the owner
  (recorded observation).
- **Gating:** yes. **Covers:** T-R03G0906-029.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner sweeps, taps, pinches and double-taps, turns VoiceOver on
  and off and connects a hardware keyboard to each device; the campaign does not synthesise touches, gestures or key
  presses on hardware.
- **Status:** pending device campaign.

### PW-D5 — Tutorial, VoiceOver and Dynamic Type (manual, non-gating)

- **Devices:** D1, D2, D3.
- **Procedure:** from a reset progress with VoiceOver on, play the tutorial on levels pw-001 and pw-002: step lens 1's
  twist with its adjustable element (increment, decrement), read the gate's element and its hint, solve pw-001 (the
  twist two steps back) and pw-002 (the amplitude raised into the gate's window) with the custom actions Undo, Redo,
  Restart and Check where needed and acknowledge the last instruction; then, at the largest accessibility text size,
  open the level list and scroll through its five bands.
- **Measurements:** `voiceover-observation`, `tutorial-observation`, `dynamic-type-layout`.
- **Pass:** The four instructions ("Sweep around a lens to turn its dial, or select it and use the arrows.", "When every
  gate holds a crest and every shard is clear, press Check.", "Dials turn both ways: one step back can beat many
  forward.", "Undo, Redo and Restart are free; only dial steps use moves.") are shown and spoken once each, in order;
  every dial element reads its label "Lens i twist", "Lens i petals" or "Lens i amplitude" and its value ("t, 15·t°"
  then "adjustable" or "fixed"; "p" or "a" then "k of n" or "fixed"), every crest element its label "Crest at spoke s"
  and its value ("15·s°: radius r, held by gate g (lo to hi)", "…, misplaced, gate g wants lo to hi" or "…, stray, no
  gate here"), every gate element its label "Gate g", its value ("at spoke s, 15·s°, window lo to hi" then "holds, crest
  radius r", "no crest here, radius r" or "crest radius r is outside") and, while it does not hold, its hint "Needs a
  crest on this spoke.", "Raise the crest by d." or "Lower the crest by d.", every shard element its label "Shard s" and
  its value ("spokes a to b, band lo to hi" then "clear" or "crossed, the rim sweeps low to high"); radii are read in
  whole radius units, angles in degrees and states in words, and "Solved — undo or restart to keep playing" is spoken on
  each solve; at the largest text size the level list's 5 bands of 20 levels show number, state and unaided mark
  unclipped and legible; recorded observation, non-gating (P-08).
- **Gating:** no (non-gating, P-08). **Covers:** T-R03G0907-024, T-R03G0906-029.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns VoiceOver and the text size on and off in Settings
  and performs the walk-through.
- **Status:** pending device campaign.

### PW-D6 — Progress across a real termination and offline play

- **Devices:** D1, D2, D3.
- **Procedure:** solve level pw-001, open pw-002 and make one accepted dial step without checking, send the app to the
  background, end it from the app switcher and reopen Polar Waveglass. Then turn airplane mode on (Wi-Fi and cellular
  off), end and reopen the app again, and let the campaign open and solve levels pw-001 … pw-100 in order with their
  bundled certified witnesses through the core's controls.
- **Measurements:** `progress-kept`, `offline-completion`.
- **Pass:** After each reopen pw-002 is open with the same petals, amplitude and twist of every lens and the same moves
  spent (the undo history is not kept, by design), pw-001 is solved and its kept solution is offered; with airplane mode
  on every level pw-001 … pw-100 opens and is solved, and no network, store, account or permission prompt appears;
  recorded observation.
- **Gating:** yes. **Covers:** T-R03G0908-023.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner ends the app from the app switcher and turns airplane
  mode on and off.
- **Status:** pending device campaign.

### PW-D7 — Full playthrough of levels 1–3 and watching a kept solution

- **Devices:** D1, D2, D3.
- **Procedure:** run the device scenario set by id; then, with -vcResetData -vcSkipWelcome -vcCandidates
  -uitestEntitlement premium -openExperience r03-g09.polar-waveglass, dismiss the tutorial and solve levels pw-001,
  pw-002 and pw-003 with the panel's lens and dial pickers (pw.choose-lens.<i>,
  pw.choose-dial.<petals|amplitude|twist>), the step buttons pw.step-minus and pw.step-plus and Check (pw.commit),
  reading the status after each; end and reopen the app, choose Watch on pw-001, Step to its last step and Stop.
- **Measurements:** `scenarios`, `journeys`, `watch`.
- **Pass:** Every scenario of the device set reaches the digests of the scenario manifest; levels pw-001, pw-002 and
  pw-003 read "Every gate holds a crest and every shard is clear: the iris blooms." and show as solved in the level list
  with pw-004 open; Watch steps the kept solution of pw-001 to "Step n of n" ending solved, and Stop returns to the play
  that was left with the progress and kept solutions unchanged; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0908-023.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue.
- **Status:** pending device campaign.

### PW-D8 — Clues, Reduce Flashing, Reduce Motion, the portrait first view and the look on device screens

- **Devices:** D1, D2, D3.
- **Procedure:** with Reduce Flashing on, solve a level, spend a level's move budget and then try one more step (a
  refusal whose cue is flashBudget); with Reduce Motion on, sweep a fixed dial (cue lockDial), reset the view, open a
  level and watch the rim and beads of a playing level; with Differentiate Without Color on, open pw-022 (the first
  shards: one lens, two gates, two shards), pw-082 (four lenses, three gates, three shards) and pw-095 (the largest
  scene: four lenses, four gates, eight shards); then turn each setting off and repeat, looking at the lit picture of
  each level on the device screen. On D1 in portrait, open pw-001 and pw-082 and look at the first view.
- **Measurements:** `reduce-flashing-observation`, `reduce-motion-observation`, `clues-observation`,
  `portrait-first-view`, `look-on-screen`.
- **Pass:** With Reduce Flashing on the solve celebration ramps the glow from 1.0 to 1.25 over 1.0 s and holds it, with
  no flash (the shared limiter of 0.3 mean-luminance change per second never clips it), the glow uses the reduced graph
  and the move counter turns bold outlined for 1 s instead of pulsing on flashBudget; with Reduce Motion on no lens
  shakes or wobbles (the refusal is still shown and announced), the rim's shimmer holds still at beat 0, and the camera
  cuts instead of gliding when the view resets or a level opens; with Differentiate Without Color on every crest bead
  carries the mark of its state (held circle solid, misplaced circle stripes, stray circle crosshatch), every gate
  diamond solid while it holds and diamond stripes otherwise, and every shard hexagon dots while clear and hexagon
  crosshatch while crossed, each clue changing on the same frame as the colours, while the frame, the disk, the rim
  tube, the lens parts and the backdrop carry none; the lit picture on each device screen shows the frosted disk, the
  glowing rim, the gold held beads, the cyan holding gates and the red crossed shards distinct and legible to the owner
  (recorded observation); in portrait on D1 the centre of every gate post, every shard band and every lens hub lies at
  least 22 points inside every edge of the first view; recorded observation.
- **Gating:** yes. **Covers:** T-R03G0907-024, T-R03G0905-020.
- **Owner steps:** Owner-only: the device in hand, unlocked, trusted and charged, and the signing and installing of the
  automation build; D3 stays on iPadOS 26.5 and is never updated. A step not done is recorded as BLOCKED_OWNER_ACTION
  with its exact steps, and the other rows continue. The owner turns Reduce Motion, Reduce Flashing and Differentiate
  Without Color on and off in Settings, holds D1 upright for the portrait view and looks at each device screen.
- **Status:** pending device campaign.

## The earlier tasks these rows close

- T-R03G0904-020 (R03-G09-04, scene compiler): frame time and memory of the largest curriculum scene, pw-095 — PW-D2.
- T-R03G0905-020 (R03-G09-05, lighting): the lit frame per tier (PW-D2), thermal behaviour (PW-D3) and the look on
  device screens — PW-D8.
- T-R03G0906-029 (R03-G09-06, touch): touch latency, the sweep feel of the dials, VoiceOver and the hardware keyboard
  (PW-D4) and VoiceOver in the tutorial — PW-D5.
- T-R03G0907-024 (R03-G09-07, onboarding and accessibility): the tutorial with VoiceOver and Dynamic Type in the level
  list (PW-D5) and bead, gate and shard clues with Differentiate Without Color, Reduce Flashing, Reduce Motion and the
  portrait first view on the phone — PW-D8.
- T-R03G0908-023 (R03-G09-08, persistence): a real termination and relaunch mid-level and airplane-mode play to level
  100 (PW-D6) and the kept solution watched after a relaunch — PW-D7.
- T-R03G0909-043 (R03-G09-09, regression): frame time and memory at each of the four tiers (PW-D2) and memory over the
  stress session — PW-D3.

PW-D1 closes no earlier task: it holds UA-F13's `launch` and `first-frame` and the premium lock. R03-G09-01, R03-G09-02
and R03-G09-03 have no [device] task (pure logic).
