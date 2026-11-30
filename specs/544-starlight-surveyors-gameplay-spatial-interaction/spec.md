# Feature Specification: R02-G25-04 — Starlight Surveyors: gameplay spatial interaction

**Feature Branch**: `544-starlight-surveyors-gameplay-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Draft

**Ledger gate**: R02-G25-04 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2504-###,
SC-R02G2504-###, T-R02G2504-###

**Input**: User description: the archived R02-G25-04 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Implement native gesture-to-world actions, undo and camera behavior" for Starlight Surveyors (player mechanic: "Rotate
a 3D observatory until starlight aligns through viewports"; controls, round2.md 6.25.1: "drag gimbals, pinch zoom
lens, tap lock orientation"), with the canonical overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/544-starlight-surveyors-gameplay-spatial-interaction`; FR-R02G2504-###,
  SC-R02G2504-###, T-R02G2504-###.
- **Packaging (ADR-0009):** the gestures live in the experience `r02-g25.starlight-surveyors` (a registered candidate
  from R02-G25-03, tier free) inside the one app; the source's `Apps/StarlightSurveyors` and
  `Packages/GameModules/StarlightSurveyorsCore` paths are superseded by `Packages/ExperiencesRound02/StarlightSurveyors`
  (Core, Experience and their tests). No app target, bundle identifier, XcodeGen scheme or store listing is created.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and the prior-round device prerequisites
  (entitlement comes from the shared purchase controller, tier free; no advertising, tracking or purchase path of the
  experience's own). The source's "content count 82" is a milestone figure; the 100 certified levels of R02-G25-02
  stand. **Device-only items:** touch feel and latency on D1/D2/D3, recorded as `{device}` tasks for after
  ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F14 (reversible history), R02-F22 (spatial controls and analytic picking), R02-F26
  (input and accessibility contract), the experience host's pointer events (`PointerEvent`: id, phase, location in view
  points, monotonic timestamp), and the kernel, content, adapter, scene snapshot, geometry and camera of R02-G25-01 …
  03; this gate starts after R02-G25-01, R02-G25-02 and R02-G25-03 are recorded.
- **Model:** feature 534 (Crystal Quarry's gameplay spatial interaction: gesture controller, picker, view orbit and
  presenter wiring, itself modelled on features 524, 514 and 504), adapted to drags on the three gimbal rings that turn
  a gimbal in whole 5° steps, a two-finger pinch and taps on the zoom dial that step the instrument's zoom, taps on the
  checkpoint pips that lock or unlock, and inspection of stars, lenses, gimbals and checkpoints.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
534's answers where the games agree. Facts checked in committed code (read-only, 2026-11-29): feature 534's constants as
implemented (`CrystalQuarryGestureController`: `tapDistance` 10 points, `dragDistance` 16 points, `tapDuration` 0.5 s,
`doubleTapWindow` 0.35 s, `doubleTapDistance` 22 points, `yawPerViewWidth` 90°, `pitchPerViewHeight` 60°, a third finger
re-basing the orbit's midpoint; `CrystalQuarryViewOrbit`: yaw ±60°, pitch −20° … +35°, the orbit camera keeping the
authored field of view and moving the eye back along the turned view axis with `refitMargin` 6 % per side;
`CrystalQuarryPicker.allowance` 12 points; the presenter's refusal log of bare codes and level numbers, at most 64
entries). Feature 541's kernel (`StarlightSurveyorsPlay`): `turn` and `zoom` spend one action, `lock`, `unlock` and
`commit` none; x and z wrap modulo 72, y stays in −17 … 17; the change rule refuses with `r02-g25.action` and a
payload (`axis`, `range`, `zoom`, `lock`, `unlock`; `commit`, `undo` and `redo` when nothing can be committed, undone
or redone), a turn or zoom with no action left with `r02-g25.budget` and anything
outside playing with `r02-g25.stage`; undo works in `playing` and `failed`, redo in `playing` only, a won level is
final; the report's `preview` is the next checkpoint's pairs at the current pose; the level's `starDescription`,
`lensDescription`, `pairDescription` and `progressDescription` give the words; the kernel's errors carry codes and
payloads, not sentences (the presenter's `refusalText` gives one sentence per code). Feature 543's scene
(`StarlightSurveyorsSceneGeometry`): O = (0, 0, 1.0); ring tubes of radius 0.025 about circles of radius 1.06 (outer,
gimbal z), 0.96 (middle, y) and 0.86 (inner, x) in the kernel's x–y plane, turned by `ringRotation` (Rz(z), Rz(z)·Ry(y),
Rz(z)·Ry(y)·Rx(x)) and mapped by the adapter (x, y, z) → (x, z, y), drawn before the bezel (annulus 0.74 … 0.80 around
O, y = 0.002) and the plate (x −0.5 … 0.5, z 0.5 … 1.5, y = 0, rim 0.02 outside); a lens ring centred at (0.5·Lx/256,
−0.002, 1.0 + 0.5·Ly/256) with radius 0.5·r/256 and line width 0.008; the gauge plate in y = 0, x −1 … 1, z −1 … −0.5;
the zoom dial centred at (−0.75, −0.9), segment i of n spanning 180° − (i + 1)·180°/n … 180° − i·180°/n less a gap of
0.08 of a segment at each end, radii 0.15 … 0.18 (the current zoom 0.14 … 0.19), the first zoom of the list leftmost;
pip k at (−0.45 + (k + 0.5)·1.4/count, −0.002, −0.62) with diameter min(0.06, 1.4/(2·count)); sprite half sizes:
designated star 0.035, bright star with halo 0.058, plain star 0.016, edge marker 0.03, tray marker 0.025, sky anchor
0.012 (an anchor whose disc falls on the bezel disc seen from the eye is not drawn, `isHiddenByPlate`); the camera from
(0, −5.6, 0.9) looking at (0, 0, 0.7) with +z up, its vertical field of view the smallest that holds the box x −1.45 …
1.45, y −1.45 … 1.45, z −1.05 … 2.45 with `fitMargin` 0.06 per side for the aspect; `project` gives view coordinates
with y down. The drawn sense of a step, from `ringRotation` and the adapter: a +1 step of z takes the outer ring's zero
tick (local +x) from (1, 0) to (cos 5°, sin 5°) in the plate's right–up frame, so the drawn outer ring with its teeth
and ticks turns counter-clockwise on screen, at the authored view and at every orbit within bounds (its plane is always
the scene's x–z plane, facing the eye); a +1 step of y maps the middle ring's local +x to the kernel's (cos 5°, 0, −sin
5°), swinging that side toward the eye, and a +1 step of x maps the inner ring's local +y to (0, cos 5°, sin 5°),
swinging its top away from the eye: those two rings tilt rather than turn on screen.

- Q: How is a touch picked over the rings, pips, zoom dial, plate stars and lenses, and how is a point read in game
  terms? → A: at touch-down every target is projected through the drawn camera (orbit included; view points with origin
  top left and y down; a world extent e at depth t from the eye along the view axis becomes e / (t·tan(fovY / 2))·height
  / 2 points) and the one drawn last wins, in the reverse of feature 543's painter's order: (1) sprites, later kinds
  first and within a kind later items first — tray markers, edge markers, designated stars of drawn pairs, bright stars
  (halo half size 0.058), plain stars, then drawn sky anchors — within their projected half size grown by the 12-point
  allowance of their projected centre, each giving its star; (2) on the gauge plate, a checkpoint pip within its
  projected radius plus 12 points (of several, the nearest centre, ties to the lower index), then a zoom dial segment:
  the finger cast onto the gauge plane y = −0.002 at a distance 0.14 … 0.19 from the dial centre widened by 12 points at
  the dial's depth and at 0° … 180° about it, segment ⌊(180° − angle) / (180° / n)⌋ clamped to 0 … n − 1, so each gap is
  split between its neighbours; the actions bars and the rest of the gauge plate are empty space; (3) a lens ring: the
  finger cast onto y = −0.002 within 0.004 plus 12 points (at the lens centre's depth) of its circle, later lenses
  first; (4) the plate with its rim (|x| ≤ 0.52 and |z − 1.0| ≤ 0.52 on y = 0) and the bezel annulus 0.74 … 0.80 around
  O are empty space and hide every ring part behind them; (5) a gimbal ring: within its projected tube radius (0.025;
  0.045 on the outer side of the outer ring for its teeth) plus 12 points of its projected centre circle, sampled every
  1° (360 chords), the nearest centre line first and ties to the inner ring; teeth, ticks and pivots count as their
  ring; (6) everything else — the backdrop, constellation lines, ray tubes, gap lines, ghost markers, glare crosses,
  stardust, sparkle and glow, which are never targets and hide nothing — and unusable input (a non-finite point, a size
  that is not finite and positive) is empty space. A ring drag is read around the projection P of O = (0, 0, 1.0)
  through the touch-down camera: the finger's angle atan2(−(y − P.y), x − P.x) in view points, counter-clockwise as the
  player sees it positive, so turning never depends on how the ring is seen. Impact: FR-R02G2504-007; SC-R02G2504-001.
- Q: How exactly is a gimbal-ring drag turned into steps, previewed and sent, and how do the pinch and the zoom dial
  step the zoom? → A: a press on a ring becomes a turn once the finger has travelled 16 points while playing (the ring
  is outlined from then on); a release that has moved 10 points or more but never 16 sends nothing. A press on any other
  target (a star mark, a lens ring, a pip or a dial segment) or on empty space that travels 16 points turns nothing,
  sends nothing, clears any preview and inspects nothing; it says "Start on a gimbal ring to turn it" while playing and
  the stage reason (Q3) outside playing. The swept angle is unwrapped from the touch-down point (or from the first point
  outside the dead zone) by adding each move's change of angle folded into (−180°, 180°]; a move within 24 points of P
  changes nothing. The step count is the swept angle divided by 15°, truncated toward zero (24 steps per circle, the
  largest budget), counter-clockwise positive. The sign is checked against the drawing: a +1 step turns the drawn outer
  ring (gimbal z) counter-clockwise on screen at every orbit within bounds, so finger and gear move together; the middle
  (y) and inner (x) rings tilt rather than turn on screen (y +1 swings the ring's zero-tick side toward the eye, x +1
  swings its top away), so for them counter-clockwise = +1 is a fixed convention, made visible by the dashed ghost ring
  at the previewed angle before anything is sent. At each move whose step count changes, the preview applies the steps
  as single turns of ±1 to a copy of the play with the kernel's own `apply`, one at a time, stopping at the first
  refusal: the accepted steps give the ghost ring at the previewed angle, the designated stars of the next checkpoint at
  the previewed pose as hollow outlines, its pair verdicts in the kernel's words (`pairDescription` of the report's
  `preview`), the angle after the turn and the actions left; the refusal that stopped it is named with its code and
  words — payload `axis` "Gimbal x is fixed in this level", `range` "Gimbal y stops at ±85°" (both `r02-g25.action`),
  `r02-g25.budget` "No actions are left". Release recomputes the accepted steps on the releasing snapshot and sends them
  as `gimbal.turn [axis, ±1]` (axis 0 x, 1 y, 2 z), one action per step, each its own record; a send the engine refuses
  drops the remaining steps and shows that refusal; zero net steps send nothing. Two fingers are decided once: a pinch
  when the ratio of their distance to its start leaves 0.8 … 1.25 before their mean travel reaches 16 points, else an
  orbit (a start distance under 10 points makes it an orbit); a pinch's step count is ln(ratio) / ln 1.25 truncated
  toward zero (spreading up the level's zoom list, pinching down), previewed the same way with `zoom.step [±1]` (stopped
  at the end of the list, payload `zoom` "No higher zoom in this level" or "No lower zoom in this level", or at the
  budget) and sent, the accepted steps one action each, when the first of the two fingers lifts. A tap on dial segment i
  sends i − c steps (c the current zoom's position in the list) the same way; a tap on the current segment sends nothing
  and says "The zoom is already at <factor>×"; a press of 0.5 s on a segment previews its steps and sends them on
  release over the same segment. Impact: FR-R02G2504-001, 002, 003, 006, 009, 010, 015; SC-R02G2504-001, 006.
- Q: What do taps and presses on pips, stars, lenses, rings and the dial do, and what happens in stages won and failed?
  → A: with L checkpoints locked, the pip of checkpoint L + 1 (when L < count) is the lock target and the pip of
  checkpoint L (when L ≥ 1) the unlock target. While playing a tap (travel under 10 points, lifted before 0.5 s) on the
  lock target sends exactly one `checkpoint.lock` and on the unlock target exactly one `checkpoint.unlock`; both spend
  nothing, so the budget never refuses them, and the kernel's `lock` and `unlock` refusals are reachable only from the
  panel. A press held 0.5 s without travelling 16 points on such a pip previews it — a lock the next checkpoint's pair
  verdicts at the current pose (the report's `preview`), an unlock the progress after it (`progressDescription`) — and
  sends it once on release over the same pip; released elsewhere, or after travelling 16 points, nothing is sent and the
  preview clears. A tap on a star (its plate sprite, sky anchor, edge marker or tray marker), a lens ring, a gimbal ring
  or any other pip inspects it in any stage: outlined in the scene, with the level's `starDescription` or
  `lensDescription` at the current pose and locks, the gimbal's angle and "turns" or "fixed in this level", or the
  checkpoint's pairs (`pairDescription` of its locked report, of the report's `preview` for the next one, otherwise its
  stars and lenses "not locked yet"); a second tap on it or "Inspect: none" clears it, and it follows later actions. A
  single tap on empty space (the plate included) changes nothing, the inspection included; a second within 0.35 s and 22
  points resets the view (Q4). As in feature 534, a press on a target that only inspects shows and does nothing; the
  commit, undo and redo have no gesture. Outside playing turns, zooms, locks and unlocks send nothing, and a drag,
  pinch, dial tap or tap on a lock or unlock pip says why: "The commit failed: undo it or go to the next level" in
  `failed` (the panel's Undo takes the commit back), "The play is over: go to the next level" in `won` (final) and
  `result`, "The level is not being played" in loading, tutorial and paused; a tap on a lock or unlock pip there also
  inspects that checkpoint; inspection and orbit work in every stage. Impact: FR-R02G2504-004, 005, 009, 011;
  SC-R02G2504-002, 007.
- Q: How do the orbit and the view reset work, and how is the instrument kept in view? → A: as in feature 534: two
  fingers decided as an orbit turn the camera about the authored target (0, 0, 0.7), yaw about +z by 90° per view width
  and pitch about the authored view's right axis by 60° per view height of the two fingers' mean travel since they went
  down (yaw += Δx / width · 90°, pitch −= Δy / height · 60°), clamped to yaw ±60° and pitch −20° … +35°; a third or
  later finger is ignored (unlike feature 534's re-based midpoint, because the pinch is measured between the first two
  fingers); lifting one of the two ends the orbit, and the gesture stays cancelled until every finger has lifted. The
  camera of an orbit keeps the authored field of view for the aspect and moves the eye back along the turned view axis
  to the larger of the authored distance |(0, −5.6, 0.9) − (0, 0, 0.7)| ≈ 5.60 and the distance at which every corner of
  feature 543's box (x −1.45 … 1.45, y −1.45 … 1.45, z −1.05 … 2.45: rings, sky anchors, sparkle and gauges) lies inside
  the view with 543's `fitMargin` 0.06 per side, so the instrument keeps a margin of at least 5 % at every orbit within
  bounds and every aspect 0.4 … 2.5; at the authored orbit it is feature 543's camera bit for bit; the backdrop is
  re-centred on the turned view axis at the same offset beyond the target and grown to fill the view. There is no free
  camera zoom. Two taps on empty space (the plate included) within 0.35 s and 22 points, or "Reset view", return to the
  authored view at once. The orbit is presentation only: never saved, never read by the rules, never in the digest;
  picking always uses the drawn camera. Impact: FR-R02G2504-007, 008, 014; SC-R02G2504-003, 004.
- Q: How are the gestures tested and observed, and how is panel parity proven? → A: host tests drive the gesture
  controller with scripted pointer sequences (event timestamps only): 500 cases drawn from the fixed seed 2_544 by a
  generator in the test (no random source in the controller) over certified levels of every difficulty band with 1, 2
  and 3 turnable gimbals, orbits within bounds including the four corners, and aspects 0.4 … 2.5, compared with an
  independent computation in the test (the projection, pick order, sweep, pinch ratio and dial sectors above restated);
  200 previews compared with the kernel's report on the changed play; every refusal path named (stage, axis, range, zoom
  and budget through gestures; lock and unlock through the panel); second fingers, cancels, net-zero sweeps and pinches
  and every stage outside playing sending nothing; the digest unchanged by orbit, previews, the grabbed ring and
  inspection. The simulator sends 12 of those cases through the experience's pointer entry on the iOS 27 runtime and
  compares the actions (accessibility audits wait for device testing). Panel parity: every certified witness is replayed
  through the panel's controls on the host and wins within its budget, in 10 tests of 10 levels, each under 10 s. The
  presenter exposes its gesture state, grabbed ring, swept angle and steps, preview, inspected target and orbit for
  diagnostics, and logs each refused send and each gesture released on a refusal with its bare reason code and the level
  number (at most 64 entries); no telemetry leaves the device. Impact: FR-R02G2504-011, 012, 013; SC-R02G2504-001, 002,
  003, 005, 006, 007, 008.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Turn a gimbal by dragging its ring (Priority: P1) 🎯

A player puts a finger on one of the three gold gimbal rings around the instrument (outer z, middle y, inner x) and
sweeps it around the instrument's centre like a dial. Once the finger has travelled 16 points the grabbed ring is
outlined; every 15° of sweep is one whole 5° step of that gimbal (counter-clockwise on screen +1, the way the drawn
outer ring turns for +1), and a dashed ghost ring at the previewed angle, the previewed plate stars and the previewed
verdicts of the next checkpoint's pairs are shown, with the steps and the actions they would spend, before anything is
sent. Releasing sends that many turns, one action per step.

**Why this priority**: turning the observatory is the game's main move ("drag gimbals").

**Independent Test**: scripted drags send exactly the turns the kernel accepts for the grabbed gimbal and the swept step
count, up to the first refusal, or nothing with the refusal named, and the ghost shows the kernel's report at the
previewed pose.

**Acceptance Scenarios**:

1. **Given** a playing level whose gimbal y is turnable, **When** the player grabs the middle ring and sweeps 31°
   counter-clockwise around the instrument's centre, **Then** two steps are previewed and, on release, exactly two
   `gimbal.turn [1, 1]` are sent, each spending one action.
2. **Given** a drag held before release, **When** the finger rests, **Then** the ghost ring at the previewed angle, the
   previewed designated stars on the plate, the next checkpoint's pair verdicts at the previewed pose (in the kernel's
   words), the angle after the turn and the actions left after it are shown, and nothing is sent until release.
3. **Given** a drag on the ring of a gimbal the level holds fixed, **When** it is released, **Then** nothing is sent and
   the kernel's refusal (`r02-g25.action`, payload `axis`) is named in words ("Gimbal x is fixed in this level").
4. **Given** a drag that would take gimbal y past ±17 steps (±85°) or spend more actions than are left, **When** the
   finger sweeps on, **Then** the preview stops at the last accepted step, names the refusal (`r02-g25.action` payload
   `range`, "Gimbal y stops at ±85°", or `r02-g25.budget`, "No actions are left") and, on release, only the accepted
   steps are sent.

### User Story 2 - Change the zoom with a pinch or the zoom dial (Priority: P1)

Two fingers spread apart step the instrument's zoom up the level's list, pinched together down it ("pinch zoom lens"); a
tap on a segment of the zoom dial on the gauge plate steps the zoom to that segment. A finger held 0.5 s on a dial
segment, or a pinch held, previews the zoom steps before anything is sent.

**Why this priority**: the zoom is the second kernel action that spends the budget.

**Independent Test**: scripted pinches and dial taps send exactly the `zoom.step` actions the kernel accepts, and the
preview shows the kernel's report at the previewed zoom.

**Acceptance Scenarios**:

1. **Given** a playing level at the second of five zooms, **When** the player taps the dial's fourth segment, **Then**
   exactly two `zoom.step [1]` are sent.
2. **Given** a pinch whose finger distance grows to 1.6 times its start before the fingers' mean travel reaches 16
   points, **When** both fingers rest, **Then** two zoom steps up are previewed (or fewer, stopped at the end of the
   list with `r02-g25.action` payload `zoom` named), and the accepted steps are sent when the first finger lifts.
3. **Given** a tap on the dial segment of the current zoom, **When** it is released, **Then** nothing is sent and the
   description says the zoom is already at that setting.

### User Story 3 - Lock and unlock checkpoints by tapping their pips (Priority: P1)

A tap on the pip of the next checkpoint to lock locks the current pose for it ("tap lock orientation"); a tap on the pip
of the last locked checkpoint removes that lock. A finger held 0.5 s on such a pip first shows what it would give: for a
lock the verdicts of that checkpoint's pairs at the current pose, for an unlock the progress after it.

**Why this priority**: locking poses in sequence is how a level is solved; locks spend nothing.

**Independent Test**: scripted taps on pips send exactly one `checkpoint.lock` or `checkpoint.unlock` each, and a press
shows the kernel's verdicts for that checkpoint.

**Acceptance Scenarios**:

1. **Given** a level with three checkpoints and one locked, **When** the player taps the second pip while playing,
   **Then** exactly one `checkpoint.lock` is sent.
2. **Given** two checkpoints locked, **When** the player taps the second pip, **Then** exactly one `checkpoint.unlock`
   is sent.
3. **Given** two checkpoints locked, **When** the player taps the first pip, **Then** nothing is sent and that
   checkpoint is inspected.

### User Story 4 - Inspect a star, a lens, a gimbal or a checkpoint (Priority: P1)

A tap on a star (on the plate, its sky anchor, its edge chevron or its behind-tray marker), on a lens ring, on a gimbal
ring, or on a pip that is not a lock or unlock target inspects it: the kernel's words for it appear (a star's kind,
depth, place and lenses; a lens's centre, radius and stars; a gimbal's angle and whether it turns; a checkpoint's pairs
and their verdicts) and it is outlined in the scene; a second tap on it clears the inspection. A press on such a target
does nothing. The panel inspects any of them without touching the scene.

**Independent Test**: scripted taps inspect exactly the target under the finger and change nothing in the game.

### User Story 5 - Orbit the instrument and come back (Priority: P1)

Two fingers moving together orbit the camera around the instrument within fixed bounds; a double tap on empty space
returns to the authored view. Orbiting never changes the game.

**Independent Test**: at every orbit within bounds and every supported aspect the instrument, the sky anchors and the
gauges stay inside the view, and the digest never changes.

### User Story 6 - Every move without gestures (Priority: P1)

Every action stays available in the panel (including the commit, undo and redo, which have no gesture), so every
certified level can be won without touching the scene, and every gesture has a labelled panel equivalent for VoiceOver
and Switch Control users.

**Independent Test**: all 100 certified witnesses are replayed through panel actions on the host and win.

### Edge Cases

- **A touch that never moves far enough:** a tap is below 10 points and lifted within 0.5 s; a press lifted at 0.5 s or
  later without moving 16 points sends the previewed lock, unlock or zoom steps only if a preview was shown and the
  finger is over the same pip or segment; a press on a star, lens, ring or other pip does nothing; a release that has
  moved 10 points or more but never 16 sends nothing; two taps on empty space within 0.35 s and 22 points reset the
  view.
- **A sweep near the centre:** while the finger is within 24 points of the projection of the instrument centre the swept
  angle is not updated (no jump through the centre); a drag whose net steps return to 0 sends nothing.
- **Large sweeps:** the sweep is unwrapped (one full circle is 24 steps); x and z wrap modulo 72 steps in the kernel, so
  a long sweep keeps turning, bounded only by the budget.
- **Rings seen edge-on or crossing on screen:** the middle and inner rings can project to thin ellipses (y reaches ±85°)
  and their steps tilt them rather than turn them on screen; a ring is still picked along its projected centre circle
  and turned by the sweep around the centre, so turning never depends on how the ring is seen; where rings lie within
  the allowance of each other the nearest centre line wins, ties to the inner ring.
- **A fixed gimbal:** a tap inspects it ("fixed in this level"); a drag previews the kernel's `axis` refusal and sends
  nothing.
- **A level with one zoom, or the zoom at an end of the list:** a pinch or a dial tap beyond the end previews the
  kernel's `zoom` refusal and sends nothing beyond it.
- **Every checkpoint locked, or none:** with every checkpoint locked only the last pip unlocks; with none locked only
  the first pip locks; other pips inspect. The kernel's `lock` and `unlock` refusals cannot come from a pip; the panel's
  Lock and Unlock still reach them.
- **The budget spent:** a turn or zoom previews the `r02-g25.budget` refusal and sends nothing; locks, unlocks,
  inspection, orbit and the panel's commit, undo and redo still work.
- **Targets under each other** (a star sprite over a lens ring, a lens ring over the plate, a pip or the dial on the
  gauge plate, the plate and bezel over a ring part swinging behind them): the target drawn last is picked, as drawn,
  except between rings, where the nearest centre line wins.
- **Empty space:** the backdrop, the plate with its rim and the bezel away from stars and lenses, the gauge plate away
  from pips and dial, the actions bars, constellation lines, ray tubes, gap lines, ghost markers, glare crosses,
  stardust, sparkle, glow and anything off the instrument; a drag starting there turns nothing (while playing it says
  "Start on a gimbal ring to turn it").
- **After the end (won, failed, result) or a play not running:** turns, zooms, locks and unlocks send nothing
  (inspection and orbit still work); the description says why ("The commit failed: undo it or go to the next level" in
  `failed`, "The play is over: go to the next level" in `won` and `result`, "The level is not being played" otherwise);
  in `failed` the panel's undo still takes the commit back; a won level is final.
- **Two-finger arbitration:** the two-finger gesture is decided once: a pinch when the finger distance leaves 0.8 … 1.25
  times its start before the fingers' mean travel reaches 16 points, else an orbit; a start distance under 10 points
  makes it an orbit; a third or later finger is ignored; lifting one of the two ends the gesture (a pinch sends its
  accepted steps then) and nothing responds until every finger has lifted.
- **A second finger during a one-finger gesture:** cancels it (nothing sent, preview cleared) and starts a two-finger
  gesture.
- **A cancelled touch:** a preview clears and nothing is sent.
- **Unusable input:** a non-finite point or a view size that is not finite and positive is empty space; nothing is sent.
- **Opening, next level, reset and restore:** the preview, the grabbed ring and the inspection return to their defaults
  and the orbit to the authored view.
- **Very small or very wide views, levels with 1 … 3 turnable gimbals, 1 … 7 zooms and 1 … 6 checkpoints:** picking,
  sweeps, pinches and orbit work at every supported aspect 0.4 … 2.5; every projected value stays finite.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2504-001**: A drag that starts on a gimbal ring while playing and travels 16 points MUST turn that ring's
  gimbal (outer z, middle y, inner x) by the whole number of 15° detents swept by the finger around the projection of
  the instrument centre O = (0, 0, 1.0) through the touch-down camera (unwrapped, not updated within 24 points of that
  projection; counter-clockwise on screen +1 step, clockwise −1, truncated toward zero; +1 being the sense in which the
  drawn outer ring turns on screen for a +1 step) and, on release, send that many `gimbal.turn [axis, ±1]` actions one
  at a time, recomputed on the releasing snapshot, only the steps the kernel accepts in order; a step the kernel refuses
  MUST stop the turn there and name the refusal with its reason code and words.
- **FR-R02G2504-002**: While a drag or pinch is held the presenter MUST show the grabbed ring outlined, a dashed ghost
  ring at the previewed angle (a drag) or the previewed dial segment outlined (a zoom), the designated stars of the next
  checkpoint at the previewed pose as hollow outlines, the next checkpoint's pair verdicts at the previewed pose in the
  kernel's words, the angle or zoom after it and the actions left after it, all computed by applying the steps one at a
  time to a copy of the play with the kernel's own `apply`, stopping at the first refusal.
- **FR-R02G2504-003**: A two-finger pinch while playing (decided once, when the finger distance leaves 0.8 … 1.25 times
  its start, of at least 10 points, before the fingers' mean travel reaches 16 points) MUST step the zoom by ln(ratio) /
  ln 1.25 truncated toward zero (spreading up the level's list, pinching down), previewed as FR-R02G2504-002 and sent as
  `zoom.step [±1]` actions, one per step, when the first of the two fingers lifts, only the steps the kernel accepts; a
  tap on a zoom dial segment MUST send the `zoom.step` actions from the current setting to that segment the same way,
  and a press of 0.5 s on a segment MUST preview them first and send them on release over the same segment.
- **FR-R02G2504-004**: With L checkpoints locked, a tap on pip L + 1 while playing MUST send exactly one
  `checkpoint.lock`, and on pip L exactly one `checkpoint.unlock`; a press of 0.5 s on such a pip MUST preview that
  checkpoint's pair verdicts at the current pose (a lock) or the progress after the unlock, computed by the kernel, and
  send it only on release over the same pip.
- **FR-R02G2504-005**: A tap on a star (its plate sprite, sky anchor, edge chevron or tray marker), a lens ring, a
  gimbal ring or a pip that is not a lock or unlock target MUST inspect it in any stage (outlined in the scene; the
  kernel's `starDescription` or `lensDescription` at the current pose and locks, the gimbal's angle and turnability, or
  the checkpoint's pair descriptions, "not locked yet" after the next one); the inspection MUST follow later actions, a
  second tap or "Inspect: none" MUST clear it, and a press on such a target MUST do nothing.
- **FR-R02G2504-006**: Previews MUST be presentation only: the previewed pose, report and verdicts computed by the
  kernel's own rules (ghosts dashed or hollow over the drawn state, a refusal named instead), never entering the digest,
  the snapshot's game state or the kernel; the drawn gimbals keep standing at the kernel's angles.
- **FR-R02G2504-007**: Picking MUST be analytic and deterministic through the drawn camera (orbit included), in the
  reverse of the painter's order of feature 543: (1) tray markers, edge markers, designated stars, bright stars, plain
  stars and drawn sky anchors within their projected half size grown by 12 points (later kinds and items first); (2) the
  checkpoint pips (within the projected radius plus 12 points, the nearest centre first, ties to the lower index) and
  the zoom dial segments (the finger cast onto the gauge plane within the dial's band widened by 12 points, by angle
  sector); the rest of the gauge plate and the actions bars are empty space; (3) lens rings within the projected line
  grown by 12 points, in reverse level order; (4) the plate with its rim and the bezel, empty space that hides any ring
  part behind them; (5) the gimbal rings within the projected tube radius (teeth included) grown by 12 points of their
  centre circle sampled every 1°, the nearest centre line first, ties to the inner ring; anything else is empty space
  and the never-target elements hide nothing.
- **FR-R02G2504-008**: A two-finger orbit MUST turn the camera around the authored target (0, 0, 0.7) by 90° of yaw per
  view width and 60° of pitch per view height of the fingers' mean travel, within yaw ±60° and pitch −20° … +35°,
  keeping the authored field of view and moving the eye back along the turned view axis to at least the authored
  distance (≈ 5.60) so the box of feature 543 stays inside the view with 0.06 per side, a margin of at least 5 % at
  every aspect 0.4 … 2.5 (the authored orbit is feature 543's camera exactly; the backdrop follows the view axis); it
  MUST never enter the digest or the kernel; a double tap on empty space or "Reset view" returns to the authored view at
  once. There is no free camera zoom: a pinch is the instrument's zoom.
- **FR-R02G2504-009**: Gestures outside playing, cancelled gestures, sweeps or pinches that net zero steps, second
  fingers during a one-finger gesture and third fingers MUST send no kernel action, and a gesture that does nothing for
  a stated reason MUST give that reason in words (the stage reasons of `failed`, of `won` and `result`, and of a play
  not running; a refusal's payload in words; the zoom already set; a drag that did not start on a gimbal ring).
- **FR-R02G2504-010**: The gesture constants (tap 10 points and 0.5 s, drag 16 points, double tap 0.35 s and 22 points;
  the 15° turn detent, the 24-point centre dead zone, the 1.25 pinch factor, the 0.8 … 1.25 arbitration band and the
  10-point smallest pinch start distance; the 12-point pick allowance; the orbit rates 90° and 60° and bounds yaw ±60°,
  pitch −20° … +35°) MUST be fixed public constants equal to feature 534's where shared, and only event timestamps MUST
  be read (no clock, no random source).
- **FR-R02G2504-011**: The panel MUST keep every action available without gestures (Turn X/Y/Z − and +, Zoom − and +,
  Lock, Unlock, Commit, Undo, Redo, Next level, Inspect: next star, next lens, gimbal x, y or z, checkpoint, Inspect:
  none, Reset view), each a labelled button with an accessibility label, value and identifier; every certified witness
  MUST be replayable through panel actions within its budget.
- **FR-R02G2504-012**: Gestures MUST be tested on the host by scripted pointer sequences (500 cases from the fixed seed
  2_544 against an independent computation, 200 previews against the kernel) and on the simulator through the
  experience's pointer entry (12 cases on iOS 27); existing tests pass; every new public name is documented. Undo and
  redo stay the kernel's exact undo and redo through the panel (a drag of n steps is n records, undone one record at a
  time).
- **FR-R02G2504-013**: No preview, ghost, grabbed ring or inspection MUST be carried by hue alone (ghost rings dashed,
  previewed stars hollow, the grabbed and inspected targets outlined, a refusal named in words), and the presenter MUST
  expose its gesture state, grabbed ring, swept angle and steps, preview, inspected target and orbit for diagnostics and
  log each refused send and each gesture released on a refusal with its bare reason code and the level number (at most
  64 entries), with no telemetry leaving the device.
- **FR-R02G2504-014**: The snapshot schema MUST stay 1 with no migration step: the orbit, the preview, the grabbed ring
  and the inspected target are not saved, and opening, next level, reset and restore return them to their defaults.
- **FR-R02G2504-015**: Error handling MUST be total: a non-finite pointer location, a view size that is not finite and
  positive, an unknown pointer id or a third finger MUST be ignored or treated as empty space without sending; a send
  the core refuses although its preview was accepted MUST drop the remaining steps and show that refusal; no gesture
  path may crash or leave a preview showing after its fingers have lifted.

### Key Entities

- **Gesture controller**: its state (idle, ring press, turning, dial press, pip press, inspect press, empty press, two
  fingers undecided, pinching, orbiting, cancelled), the touched target, the start and last points, the press time, the
  unwrapped swept angle, the two fingers' start distance and midpoint, and the last tap.
- **Turn**: the grabbed gimbal, the swept angle and its signed whole step count.
- **Zoom change**: the signed whole step count from a pinch's distance ratio or from the current setting to a dial
  segment.
- **Orbit**: yaw and pitch offsets from the authored view.
- **Preview**: the kernel actions of a turn, zoom change, lock or unlock, the previewed pose and report and the actions
  left, or the kernel's refusal that stopped it.
- **Inspection**: the inspected star, lens, gimbal or checkpoint, if any (presentation only).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2504-001**: For 500 scripted taps, presses, drags and pinches drawn from the fixed seed 2_544 on certified
  levels of every difficulty band, with 1, 2 and 3 turnable gimbals, at orbits within bounds (the four corners included)
  and aspects 0.4 … 2.5, the actions and inspected targets equal an independent computation (host), and 12 of them sent
  through the experience's pointer entry on the iOS 27 simulator give the same actions.
- **SC-R02G2504-002**: Second fingers, third fingers, cancels, net-zero sweeps and pinches and gestures outside playing
  send no kernel action in every scripted case.
- **SC-R02G2504-003**: Orbit, previews, the grabbed ring and inspection never change the digest in every scripted case.
- **SC-R02G2504-004**: At every orbit within bounds and every aspect 0.4 … 2.5 the fitted box (instrument, sky anchors,
  gauges) stays inside the view with a margin of at least 5 %.
- **SC-R02G2504-005**: All 100 certified levels are won through panel actions alone, each within its budget (10 tests of
  10 levels).
- **SC-R02G2504-006**: For 200 scripted previews the previewed pose, actions left, pair verdicts and words (or the
  stopping refusal) equal the kernel's for the changed play.
- **SC-R02G2504-007**: Every refusal path is reached by a named scripted case and gives its reason code and words:
  stage, axis, range, zoom and budget through gestures; lock and unlock through the panel (no pip produces them).
- **SC-R02G2504-008**: Existing tests pass; the reference regression passes 7 of 7; each test under 10 seconds.
- **SC-R02G2504-009** {device}: after ImplementationLock-100, touch feel and latency are checked on D1/D2/D3.

## Assumptions

- Hints, failure explanations and progression come in R02-G25-05; announcements, haptics, sound and full accessibility
  (rotor, VoiceOver announcements, the accessibility audits) in R02-G25-06; persistence in R02-G25-07. The snapshot
  schema stays 1 here. No haptic is played by this feature.
- All gestures map onto the adapter's declared controls (`gimbal.turn`, `zoom.step`, `checkpoint.lock`,
  `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo`, `level.next`) or onto presentation state; no new
  kernel action is added. Committing stays a panel button, as in feature 534; undo and redo stay panel actions.
- Thresholds for taps, presses, drags, double taps, the pick allowance and the orbit are feature 534's as implemented
  (tap under 10 points and 0.5 s, drag from 16 points, double tap within 0.35 s and 22 points, allowance 12 points, yaw
  90° per view width, pitch 60° per view height, yaw ±60°, pitch −20° … +35°, the eye moved back to refit) so every
  round-two game feels the same; the third finger is ignored rather than re-basing the midpoint, because the pinch is
  measured between the first two fingers.
- "Drag gimbals" is read as a dial-like sweep of a grabbed ring around the instrument centre, because a gimbal turned
  about an axis in its own plane (y, x) moves points of its ring toward or away from the camera, so following the finger
  along the ring would fail in some poses; 15° per step gives 24 steps per circle, the largest budget. The sign
  (counter-clockwise +1) is the sense in which the drawn outer ring turns on screen for a +1 step (checked in the scene
  code); for the middle and inner rings, which tilt for a step, it is a fixed convention shown by the ghost ring and by
  the angle in the panel's words.
- "Pinch zoom lens" is read as the instrument's zoom (a game action spending the budget), so the camera has no free
  zoom; its distance is refitted to keep the instrument in view. "Tap lock orientation" is read as a tap on the next
  checkpoint's pip (the last locked pip unlocks), since a tap on the plate inspects stars and lenses.
- Multi-step gestures send their steps one action at a time, each its own record, so undo and the budget stay exact; the
  accepted steps up to the first refusal are sent (unlike feature 534's single split, which is all or nothing).
- Reduce Motion changes nothing in this feature: no gesture animates (ghosts appear and clear at once, the orbit follows
  the fingers without inertia, a view reset is immediate).

## Traceability

| Source deliverable | Requirement |
|---|---|
| Native gesture-to-world actions (drag gimbals, pinch zoom lens, tap lock) | FR-R02G2504-001, 002, 003, 004 |
| Inspection of stars, lenses, gimbals and checkpoints | FR-R02G2504-005 |
| Undo | FR-R02G2504-011, 012 |
| Camera behavior | FR-R02G2504-007, 008 |
| Renderer and state purity | FR-R02G2504-006, 014; SC-R02G2504-003 |
| Accessibility (panel parity, non-colour cues, selected control outlined) | FR-R02G2504-011, 013; SC-R02G2504-005 |
| Determinism (fixed constants, event timestamps only, analytic picking) | FR-R02G2504-007, 010; SC-R02G2504-001 |
| Observability | FR-R02G2504-009, 013; SC-R02G2504-007 |
| Schema migration (schema 1 unchanged, presentation state unsaved) | FR-R02G2504-014 |
| Error handling | FR-R02G2504-009, 015; SC-R02G2504-002, 007 |
| Copyright and originality | Negative requirements below |

## Negative Requirements / Excluded scope

- No new kernel action, no gesture for the commit, undo or redo, no hints or progression, no sound or haptics, no
  persistence change, no free camera zoom, no device run before ImplementationLock-100, no availability before
  X-R02-G25; no advertising, tracking, account or purchase path beyond the shared purchase controller.
- Originality: every gesture, ghost and visual is the project's own code; no third-party game's controls, art or
  levels are copied.
