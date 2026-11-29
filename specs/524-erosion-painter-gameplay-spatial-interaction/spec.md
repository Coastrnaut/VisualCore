# Feature Specification: R02-G23-04 — Erosion Painter: gameplay spatial interaction

**Feature Branch**: `524-erosion-painter-gameplay-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Draft

**Ledger gate**: R02-G23-04 (migration ledger, game feature of experience R02-G23) · ID namespace FR-R02G2304-###,
SC-R02G2304-###, T-R02G2304-###

**Input**: User description: the archived R02-G23-04 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Implement native gesture-to-world actions, undo and camera behavior" for Erosion Painter (player mechanic: "raise and
lower terrain to coax rain into carving a target canyon"), with the canonical overrides of ADR-0009 and Auto-Creator.md
sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/524-erosion-painter-gameplay-spatial-interaction`; FR-R02G2304-###,
  SC-R02G2304-###, T-R02G2304-###.
- **Packaging (ADR-0009):** the gestures live in the experience `r02-g23.erosion-painter` (a registered candidate from
  R02-G23-03) inside the one app; the source's `Apps/ErosionPainter` and `Packages/GameModules/ErosionPainterCore` paths
  are superseded by `Packages/ExperiencesRound02/ErosionPainter` (Core, Experience and their tests).
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and the prior-round device prerequisites
  (entitlement comes from the shared purchase controller, tier free). The source's "content count 76" is a milestone
  figure; the 100 certified levels of R02-G23-02 stand. **Device-only items:** touch feel and latency on D1/D2/D3,
  recorded as `{device}` tasks for after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F14 (reversible history), R02-F22 (spatial controls and analytic picking), R02-F26
  (input and accessibility contract), the experience host's pointer events, and the kernel, content, adapter, scene
  snapshot, geometry and camera of R02-G23-01 … 03.
- **Model:** feature 514 (Mycelium Architect's gameplay spatial interaction: gesture controller, picker, view orbit and
  presenter wiring, itself modelled on feature 504), adapted to terrain tools on editable cells, clouds dragged between
  rain sites, the epoch scrub on the ledger gauge and cell inspection.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Shape the terrain by touching a cell (Priority: P1) 🎯

A player picks a tool (raise, lower, spillway or rain) and taps a cell of the table-land: the terrain changes by one
step (or a cloud is placed) and the predicted erosion updates. Tapping a placed cloud clears it. Resting a finger on a
cell first shows the erosion that change would give as a ghost, so the player can try before committing.

**Why this priority**: raising, lowering and placing rain is the game's main move.

**Independent Test**: scripted taps on cells send exactly one change or clear each, and a press-and-release shows the
ghost drainage the kernel predicts for that change.

**Acceptance Scenarios**:

1. **Given** the raise tool and an editable cell, **When** the player taps it while playing, **Then** exactly one raise
   is sent for that cell.
2. **Given** a placed cloud, **When** the player taps it, **Then** exactly one clear is sent for that cell.
3. **Given** a finger resting on an editable cell, **When** it is held, **Then** the ghost drainage and the predicted
   verdict of that change are shown and nothing is sent until release.

### User Story 2 - Move a cloud by dragging it (Priority: P1)

A drag that starts on a placed cloud and ends over another rain site moves the cloud there; a drag that ends off the
board removes it.

**Independent Test**: scripted drags from a cloud send exactly the clear and the rain the kernel accepts, or nothing
with the refusal named.

### User Story 3 - Scrub the erosion epochs (Priority: P1)

A drag along the ledger gauge scrubs the shown epoch, so the player watches the water carve and the mesas wear epoch by
epoch; scrubbing never changes the game.

**Independent Test**: scripted scrubs set the shown epoch under the finger and never change the digest.

### User Story 4 - Inspect a cell (Priority: P1)

A tap on a cell the current tool cannot change (a ridge, the basin, an outlet, a fixed cloud, a cell that is not
editable) inspects it: its words appear (height, drain, flow) and the cell is ringed; a second tap clears the
inspection.

**Independent Test**: scripted taps inspect exactly the cell under the finger and change nothing in the game.

### User Story 5 - Look around and come back (Priority: P1)

Two fingers orbit the camera within fixed bounds; a double tap on empty space returns to the authored view.

**Independent Test**: at every orbit within bounds and every supported aspect the board stays inside the view.

### User Story 6 - Every move without gestures (Priority: P1)

Every action stays available in the panel, so every certified level can be won without touching the board.

**Independent Test**: all 100 certified witnesses are replayed through panel actions on the host and win.

### Edge Cases

- **A touch that never moves far enough:** a tap is below 10 points and lifted within 0.5 s; a press lifted at 0.5 s or
  later without moving commits the previewed change only if a ghost was shown; two taps on empty space within 0.35 s
  and 22 points reset the view.
- **A change the kernel refuses** (a raise above the ceiling or with no reserve left, a lower or spillway below the
  floor, rain off a rain site, on an outlet, on a cloud or past the cloud limit, no action left): it is sent once and
  the refusal is shown with its reason and code, as feature 514 does; its preview names the refusal and draws nothing
  ghostly.
- **A cloud drag onto a refused cell, or with fewer than two actions left:** nothing is sent and the refusal is named;
  a drag off the board sends only the clear.
- **Targets under each other** (a cloud above a mesa, a tall mesa hiding a lower cell behind it): the target drawn last
  is picked, as drawn.
- **A finished play or a play not running:** changes and cloud drags send nothing (scrubbing and inspecting still
  work); the description says why; orbit still works.
- **A second finger during a gesture:** cancels it (nothing sent) and starts an orbit.
- **A cancelled touch:** a ghost clears and nothing is sent.
- **Opening, next level, reset and restore:** the ghost, the inspection and the tool return to their defaults, the
  orbit to the authored view and the shown epoch to the epochs run.
- **Very small or very wide views, boards 4 … 16 cells wide, heights up to the cap:** picking, scrubbing and orbit work
  at every supported aspect; every projected value stays finite.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2304-001**: A tap on a cell with the raise, lower or spillway tool, or with the rain tool on a cell without a
  cloud, while playing MUST send exactly one change of that kind for that cell; a tap on a placed cloud MUST send
  exactly one clear; a change the kernel refuses MUST be sent once and its refusal shown with its reason code.
- **FR-R02G2304-002**: A press held on a cell while playing MUST show the ghost drainage and verdict of the change the
  tool would make (or the clear), computed by the kernel's own rules, and send it only on release over the same cell.
- **FR-R02G2304-003**: A drag that starts on a placed cloud while playing MUST preview the move to the cell under the
  finger (clear, then rain there) by the kernel's own rules and, on release over an accepted cell, send exactly the
  clear and the rain; a release off the board MUST send only the clear; any other release MUST send nothing.
- **FR-R02G2304-004**: A press or drag on the ledger gauge MUST show the epoch under the finger (presentation only) in
  any stage and send no kernel action.
- **FR-R02G2304-005**: A tap on a cell the tool cannot change MUST inspect it in any stage (ringed in the scene, the
  kernel's words for it in the description); a second tap or "Inspect: none" MUST clear the inspection.
- **FR-R02G2304-006**: Previews MUST be presentation only: the previewed report and verdict computed by the kernel's own
  rules (ghost streaks dashed over the committed ones, a refusal named instead), never entering the digest, the
  snapshot's game state or the kernel.
- **FR-R02G2304-007**: Picking MUST be analytic and deterministic: each cloud's projected disc, each cell's projected
  top at its shown height, the gauge's cast plate, through the drawn camera (orbit included), the one drawn last first;
  anything else is empty space.
- **FR-R02G2304-008**: Two-finger orbit MUST stay within fixed yaw and pitch bounds, keep the board, the clouds and the
  gauges inside the view with a margin of at least 5 % at every aspect 0.4 … 2.5 and never enter the digest or the
  kernel; a double tap on empty space or "Reset view" returns to the authored view.
- **FR-R02G2304-009**: Gestures outside playing, cancelled touches and second fingers MUST send no kernel action, and a
  gesture that does nothing for a stated reason MUST give that reason in words.
- **FR-R02G2304-010**: The gesture constants MUST be fixed public constants equal to feature 514's where shared, and
  only event timestamps MUST be read.
- **FR-R02G2304-011**: The panel MUST keep every action available without gestures (tool choice, change at the cursor,
  clear, run, undo, redo, epoch, inspect, reset view); every certified witness MUST be replayable through panel actions
  within its budget.
- **FR-R02G2304-012**: Gestures MUST be tested on the host by scripted pointer sequences and on the simulator through
  the experience's pointer entry; existing tests pass; every new public name is documented; refusals are logged with
  their reason code. Undo and redo stay the kernel's exact undo and redo.
- **FR-R02G2304-013**: No preview, ghost or inspection MUST be carried by hue alone (ghost streaks dashed, a refused
  ghost named in words, the inspected cell ringed), and the presenter MUST expose its gesture state, preview, inspected
  cell, tool and orbit for diagnostics, with no telemetry leaving the device.
- **FR-R02G2304-014**: The snapshot schema MUST stay 1: the orbit, the tool, the preview, the inspected cell and the
  shown epoch are not saved, and opening, next level, reset and restore return them to their defaults.

### Key Entities

- **Gesture controller**: its state (idle, cell press, cloud press, cloud drag, gauge press, scrub drag, empty press,
  orbiting, cancelled), the touched target, the start and last points, the press time and the last tap.
- **Tool**: raise, lower, spillway or rain (presentation state of the panel and gestures).
- **Orbit**: yaw and pitch offsets from the authored view.
- **Preview**: the change (or the cloud move) as kernel actions and the previewed report and verdict, or the kernel's
  refusal.
- **Inspection**: the inspected cell, if any (presentation only).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2304-001**: For 500 seeded scripted taps and drags on certified levels at several sizes and orbits, the
  actions, shown epochs and inspected cells equal an independent computation.
- **SC-R02G2304-002**: Second fingers, cancels and gestures outside playing send no kernel action in every scripted
  case.
- **SC-R02G2304-003**: Orbit, previews, inspection and scrubbing never change the digest in every scripted case.
- **SC-R02G2304-004**: At every orbit within bounds and every aspect 0.4 … 2.5 the board, clouds and gauges stay inside
  the view with a margin of at least 5 %.
- **SC-R02G2304-005**: All 100 certified levels are won through panel actions alone, each within its budget.
- **SC-R02G2304-006**: For 200 scripted previews the previewed report and verdict (or refusal) equal the kernel's for
  the changed arrangement.
- **SC-R02G2304-007**: Existing tests pass; the reference regression passes 7 of 7; each test under 10 seconds.
- **SC-R02G2304-008** {device}: after ImplementationLock-100, touch feel and latency are checked on D1/D2/D3.

## Assumptions

- Hints, failure explanations and progression come in R02-G23-05; announcements, haptics, sound and full accessibility
  in R02-G23-06; persistence in R02-G23-07. The snapshot schema stays 1 here.
- All gestures map onto the adapter's declared controls (`cell.raise`, `cell.lower`, `cell.spillway`, `cell.rain`,
  `cell.clear`, `erosion.run`, `play.undo`, `play.redo`, `level.next`, `erosion.show`) or onto presentation state; no
  new kernel action is added.
- Thresholds for taps, drags and double taps follow feature 514 so every round-two game feels the same.
- "Raise and lower terrain to coax rain" is read as tapping cells with a chosen tool and placing or moving clouds;
  "undo" as the kernel's undo through the panel (a tap on a placed cloud also clears it).

## Traceability

| Source deliverable | Requirement |
|---|---|
| Native gesture-to-world actions (raise, lower, spillway, rain, clear, move a cloud) | FR-R02G2304-001, 002, 003 |
| Erosion epochs shown | FR-R02G2304-004 |
| Undo | FR-R02G2304-011, 012 |
| Camera behavior | FR-R02G2304-007, 008 |
| Renderer and state purity | FR-R02G2304-006, 014; SC-R02G2304-003 |
| Accessibility (panel parity, non-colour cues) | FR-R02G2304-011, 013 |
| Observability | FR-R02G2304-009, 013 |

## Negative Requirements / Excluded scope

- No new kernel action, no hints or progression, no sound or haptics, no persistence change, no device run before
  ImplementationLock-100, no availability before X-R02-G23.
- Originality: every gesture, ghost and visual is the project's own code; no third-party game's controls, art or
  levels are copied.
