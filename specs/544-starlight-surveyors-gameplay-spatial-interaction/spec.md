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

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Turn a gimbal by dragging its ring (Priority: P1) 🎯

A player puts a finger on one of the three gold gimbal rings around the instrument (outer z, middle y, inner x) and
sweeps it around the instrument's centre like a dial. The grabbed ring is outlined; every 15° of sweep is one whole 5°
step of that gimbal, and a dashed ghost ring at the previewed angle, the previewed plate stars and the previewed
verdicts of the next checkpoint's pairs are shown, with the steps and the actions they would spend, before anything is
sent. Releasing sends that many turns.

**Why this priority**: turning the observatory is the game's main move ("drag gimbals").

**Independent Test**: scripted drags send exactly the turns the kernel accepts for the grabbed gimbal and the swept
step count, or nothing with the refusal named, and the ghost shows the kernel's report at the previewed pose.

**Acceptance Scenarios**:

1. **Given** a playing level whose gimbal y is turnable, **When** the player grabs the middle ring and sweeps 31°
   counter-clockwise around the instrument's centre, **Then** two steps are previewed and, on release, exactly two
   `gimbal.turn [1, 1]` are sent, each spending one action.
2. **Given** a drag held before release, **When** the finger rests, **Then** the ghost ring at the previewed angle, the
   previewed designated stars on the plate, the next checkpoint's pair verdicts at the previewed pose (in the kernel's
   words), the angle after the turn and the actions left after it are shown, and nothing is sent until release.
3. **Given** a drag on the ring of a gimbal the level holds fixed, **When** it is released, **Then** nothing is sent and
   the kernel's refusal (`r02-g25.action`, "the x gimbal is fixed in this level") is named.
4. **Given** a drag that would take gimbal y past ±17 steps (±85°) or spend more actions than are left, **When** the
   finger sweeps on, **Then** the preview stops at the last accepted step, names the refusal (`r02-g25.action` range or
   `r02-g25.budget`) and, on release, only the accepted steps are sent.

### User Story 2 - Change the zoom with a pinch or the zoom dial (Priority: P1)

Two fingers spread apart step the instrument's zoom up the level's list, pinched together down it ("pinch zoom lens");
a tap on a segment of the zoom dial on the gauge plate steps the zoom to that segment. A finger resting on a dial
segment, or a pinch held, previews the zoom steps before anything is sent.

**Why this priority**: the zoom is the second kernel action that spends the budget.

**Independent Test**: scripted pinches and dial taps send exactly the `zoom.step` actions the kernel accepts, and the
preview shows the kernel's report at the previewed zoom.

**Acceptance Scenarios**:

1. **Given** a playing level at the second of five zooms, **When** the player taps the dial's fourth segment, **Then**
   exactly two `zoom.step [1]` are sent.
2. **Given** a pinch whose finger distance grows to 1.6 times its start, **When** both fingers rest, **Then** two zoom
   steps up are previewed (or fewer, stopped at the end of the list with `r02-g25.action` named), and the accepted steps
   are sent when a finger lifts.
3. **Given** a tap on the dial segment of the current zoom, **When** it is released, **Then** nothing is sent and the
   description says the zoom is already at that setting.

### User Story 3 - Lock and unlock checkpoints by tapping their pips (Priority: P1)

A tap on the pip of the next checkpoint to lock locks the current pose for it ("tap lock orientation"); a tap on the pip
of the last locked checkpoint removes that lock. A finger resting on such a pip first shows what the lock would give:
the verdicts of that checkpoint's pairs at the current pose.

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
and their verdicts) and it is outlined in the scene; a second tap on it clears the inspection. The panel inspects any of
them without touching the scene.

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
  later without moving 16 points sends the previewed lock, unlock or zoom steps only if a preview was shown (a press on
  a star, lens, gimbal or other pip inspects it on release); a release that has moved 10 points or more but never 16
  sends nothing; two taps on empty space within 0.35 s and 22 points reset the view.
- **A sweep near the centre:** while the finger is within 24 points of the instrument centre's projection the swept
  angle is not updated (no jump through the centre); a drag whose net steps return to 0 sends nothing.
- **Large sweeps:** the sweep is unwrapped (one full circle is 24 steps); x and z wrap modulo 72 steps in the kernel,
  so a long sweep keeps turning, bounded only by the budget.
- **Rings seen edge-on or crossing on screen:** the middle and inner rings can project to thin ellipses (y reaches
  ±85°); a ring is still picked along its projected centre line and turned by the sweep around the centre, so turning
  never depends on how the ring is seen; where rings overlap on screen the nearest centre line wins, ties to the inner
  ring.
- **A fixed gimbal:** a tap inspects it ("fixed in this level"); a drag previews the kernel's `axis` refusal and sends
  nothing.
- **A level with one zoom, or the zoom at an end of the list:** a pinch or a dial tap beyond the end previews the
  kernel's `zoom` refusal and sends nothing beyond it.
- **Every checkpoint locked, or none:** with every checkpoint locked only the last pip unlocks; with none locked only
  the first pip locks; other pips inspect.
- **The budget spent:** a turn or zoom previews the `r02-g25.budget` refusal and sends nothing; locks, unlocks,
  inspection, orbit and the panel's commit, undo and redo still work.
- **Targets under each other** (a star sprite over a lens ring, a lens ring over the plate, the plate and bezel over a
  ring part swinging behind them): the target drawn last is picked, as drawn.
- **Empty space:** the backdrop, the plate and bezel away from stars and lenses, the actions bars, constellation lines,
  ray tubes, ghost markers and anything off the instrument; a stroke starting there turns nothing.
- **After the end (won, failed, result) or a play not running:** turns, zooms, locks and unlocks send nothing
  (inspection and orbit still work); the description says why ("The play is over: undo or go to the next level" or
  "The level is not being played"); in `failed` the panel's undo still takes the commit back; a won level is final.
- **Two-finger arbitration:** the two-finger gesture is decided once: a pinch when the finger distance leaves 0.8 … 1.25
  times its start before the fingers' mean travel reaches 16 points, else an orbit; a third or later finger is ignored.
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

- **FR-R02G2504-001**: A drag that starts on a gimbal ring while playing MUST turn that ring's gimbal (outer z, middle
  y, inner x) by the whole number of 15° detents swept by the finger around the projection of the instrument centre O =
  (0, 0, 1.0) (counter-clockwise on screen +1 step, clockwise −1, truncated toward zero) and, on release, send that
  many `gimbal.turn [axis, ±1]` actions one at a time, only the steps the kernel accepts in order; a step the kernel
  refuses MUST stop the turn there and name the refusal with its reason code.
- **FR-R02G2504-002**: While a drag or pinch is held the presenter MUST show the grabbed ring outlined, a dashed ghost
  ring at the previewed angle (a drag) or the previewed dial segment outlined (a zoom), the designated stars inside the
  viewport at the previewed pose as hollow outlines, the next checkpoint's pair verdicts at the previewed pose in the
  kernel's words, the angle or zoom after it and the actions left after it, all computed by applying the steps to a
  copy of the play with the kernel's own rules.
- **FR-R02G2504-003**: A two-finger pinch while playing MUST step the zoom by the whole number of factors 1.25 in the
  finger distance from its start (spreading up the level's list, pinching down), previewed as FR-R02G2504-002 and sent
  as `zoom.step [±1]` actions when a finger lifts, only the steps the kernel accepts; a tap on a zoom dial segment MUST
  send the `zoom.step` actions from the current setting to that segment the same way, and a press on a segment MUST
  preview them first.
- **FR-R02G2504-004**: A tap on the pip of the next checkpoint to lock while playing MUST send exactly one
  `checkpoint.lock`, and on the pip of the last locked checkpoint exactly one `checkpoint.unlock`; a press on such a pip
  MUST preview that checkpoint's pair verdicts at the current pose (a lock) or the progress after the unlock, computed
  by the kernel, and send it only on release over the same pip.
- **FR-R02G2504-005**: A tap on a star (its plate sprite, sky anchor, edge chevron or tray marker), a lens ring, a
  gimbal ring or a pip that is not a lock or unlock target MUST inspect it in any stage (outlined in the scene; the
  kernel's `starDescription` or `lensDescription` at the current pose and locks, the gimbal's angle and turnability, or
  the checkpoint's pair descriptions); the inspection MUST follow later actions, and a second tap or "Inspect: none"
  MUST clear it.
- **FR-R02G2504-006**: Previews MUST be presentation only: the previewed pose, report and verdicts computed by the
  kernel's own rules (ghosts dashed or hollow over the drawn state, a refusal named instead), never entering the digest,
  the snapshot's game state or the kernel; the drawn gimbals keep standing at the kernel's angles.
- **FR-R02G2504-007**: Picking MUST be analytic and deterministic through the drawn camera (orbit included), in the
  reverse of the painter's order of feature 543: (1) star sprites, edge chevrons, tray markers and sky anchors within
  their projected half size grown by 12 points (later-drawn first); (2) the checkpoint pips and zoom dial segments; (3)
  lens rings within the projected line grown by 12 points, in reverse level order; (4) the plate and bezel, empty space
  that hides any ring behind them; (5) the gimbal rings within the projected tube radius grown by 12 points, the nearest
  centre line first, ties to the inner ring; anything else is empty space.
- **FR-R02G2504-008**: A two-finger orbit MUST turn the camera around the authored target (0, 0, 0.7) by 90° of yaw per
  view width and 60° of pitch per view height of the fingers' mean travel, within yaw ±60° and pitch −20° … +35°,
  refitting the distance so the fitted box of feature 543 stays inside the view with a margin of at least 5 % at every
  aspect 0.4 … 2.5; it MUST never enter the digest or the kernel; a double tap on empty space or "Reset view" returns to
  the authored view. There is no free camera zoom: a pinch is the instrument's zoom.
- **FR-R02G2504-009**: Gestures outside playing, cancelled gestures, sweeps or pinches that net zero steps and second
  fingers MUST send no kernel action, and a gesture that does nothing for a stated reason MUST give that reason in
  words.
- **FR-R02G2504-010**: The gesture constants (tap, press, drag and double-tap thresholds; the 15° turn detent, the
  24-point centre dead zone, the 1.25 pinch factor and the 0.8 … 1.25 arbitration band; the 12-point pick allowance;
  the orbit rates and bounds) MUST be fixed public constants equal to feature 534's where shared, and only event
  timestamps MUST be read (no clock, no random source).
- **FR-R02G2504-011**: The panel MUST keep every action available without gestures (Turn X/Y/Z − and +, Zoom − and +,
  Lock, Unlock, Commit, Undo, Redo, Next level, Inspect: next star, next lens, gimbal x, y or z, checkpoint, Inspect:
  none, Reset view), each a labelled button with an accessibility label, value and identifier; every certified witness
  MUST be replayable through panel actions within its budget.
- **FR-R02G2504-012**: Gestures MUST be tested on the host by scripted pointer sequences and on the simulator through
  the experience's pointer entry; existing tests pass; every new public name is documented. Undo and redo stay the
  kernel's exact undo and redo through the panel (a drag of n steps is n records, undone one record at a time).
- **FR-R02G2504-013**: No preview, ghost, grabbed ring or inspection MUST be carried by hue alone (ghost rings dashed,
  previewed stars hollow, the grabbed and inspected targets outlined, a refusal named in words), and the presenter MUST
  expose its gesture state, grabbed ring, swept steps, preview, inspected target and orbit for diagnostics and log each
  refusal with its reason code and the level id, with no telemetry leaving the device.
- **FR-R02G2504-014**: The snapshot schema MUST stay 1 with no migration step: the orbit, the preview, the grabbed ring
  and the inspected target are not saved, and opening, next level, reset and restore return them to their defaults.
- **FR-R02G2504-015**: Error handling MUST be total: a non-finite pointer location, a view size that is not finite and
  positive, an unknown pointer id or a third finger MUST be ignored or treated as empty space without sending; a send
  the core refuses although its preview was accepted MUST drop the remaining steps and show that refusal; no gesture
  path may crash or leave a preview showing after its fingers have lifted.

### Key Entities

- **Gesture controller**: its state (idle, ring press, turning, dial press, pip press, inspect press, empty press,
  pinching, orbiting, cancelled), the touched target, the start and last points, the press time, the unwrapped swept
  angle and the last tap.
- **Turn**: the grabbed gimbal, the swept angle and its signed whole step count.
- **Zoom change**: the signed whole step count from a pinch's distance ratio or from the current setting to a dial
  segment.
- **Orbit**: yaw and pitch offsets from the authored view.
- **Preview**: the kernel actions of a turn, zoom change, lock or unlock, the previewed pose and report and the actions
  left, or the kernel's refusal that stopped it.
- **Inspection**: the inspected star, lens, gimbal or checkpoint, if any (presentation only).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2504-001**: For 500 seeded scripted taps, presses, drags and pinches on certified levels of every difficulty
  band, with 1, 2 and 3 turnable gimbals, at orbits within bounds and aspects 0.4 … 2.5, the actions and inspected
  targets equal an independent computation (host), and 12 of them sent through the experience's pointer entry on the
  iOS 27 simulator give the same actions.
- **SC-R02G2504-002**: Second fingers, cancels, net-zero sweeps and pinches and gestures outside playing send no kernel
  action in every scripted case.
- **SC-R02G2504-003**: Orbit, previews, the grabbed ring and inspection never change the digest in every scripted case.
- **SC-R02G2504-004**: At every orbit within bounds and every aspect 0.4 … 2.5 the fitted box (instrument, sky anchors,
  gauges) stays inside the view with a margin of at least 5 %.
- **SC-R02G2504-005**: All 100 certified levels are won through panel actions alone, each within its budget.
- **SC-R02G2504-006**: For 200 scripted previews the previewed pose, actions left, pair verdicts and words (or the
  stopping refusal) equal the kernel's for the changed play.
- **SC-R02G2504-007**: Every refusal path (stage, axis, range, zoom, lock, unlock, budget) is reached by a named
  scripted case and gives its reason code and words.
- **SC-R02G2504-008**: Existing tests pass; the reference regression passes 7 of 7; each test under 10 seconds.
- **SC-R02G2504-009** {device}: after ImplementationLock-100, touch feel and latency are checked on D1/D2/D3.

## Assumptions

- Hints, failure explanations and progression come in R02-G25-05; announcements, haptics, sound and full accessibility
  (rotor, VoiceOver announcements, the accessibility audits) in R02-G25-06; persistence in R02-G25-07. The snapshot
  schema stays 1 here. No haptic is played by this feature.
- All gestures map onto the adapter's declared controls (`gimbal.turn`, `zoom.step`, `checkpoint.lock`,
  `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo`, `level.next`) or onto presentation state; no new
  kernel action is added. Committing stays a panel button, as in feature 534; undo and redo stay panel actions.
- Thresholds for taps, presses, drags, double taps, the pick allowance and the orbit follow features 534 and 524 (tap
  under 10 points and 0.5 s, drag from 16 points, double tap within 0.35 s and 22 points, allowance 12 points, yaw 90°
  per view width, pitch 60° per view height) so every round-two game feels the same.
- "Drag gimbals" is read as a dial-like sweep of a grabbed ring around the instrument centre, because a gimbal turned
  about an axis in its own plane (y, x) moves points of its ring toward or away from the camera, so following the
  finger along the ring would fail in some poses; 15° per step gives 24 steps per circle, the largest budget. The sign
  (counter-clockwise +1) is a fixed convention, documented in the panel's words by the angle shown.
- "Pinch zoom lens" is read as the instrument's zoom (a game action spending the budget), so the camera has no free
  zoom; its distance is refitted to keep the instrument in view. "Tap lock orientation" is read as a tap on the next
  checkpoint's pip (the last locked pip unlocks), since a tap on the plate inspects stars and lenses.
- Multi-step gestures send their steps one action at a time, each its own record, so undo and the budget stay exact;
  the accepted prefix is sent when a later step is refused (unlike feature 534's single split, which is all or
  nothing).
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
