# Feature Specification: R02-G24-04 — Crystal Quarry: gameplay spatial interaction

**Feature Branch**: `534-crystal-quarry-gameplay-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-04 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2404-###,
SC-R02G2404-###, T-R02G2404-###

**Input**: User description: the archived R02-G24-04 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Implement native gesture-to-world actions, undo and camera behavior" for Crystal Quarry (player mechanic: "choose
fracture paths to reveal a target gem network in rock"; controls, round2.md 6.24.1: "drag guided cleavage stroke, tap
inspect mineral glow, rotate core"), with the canonical overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/534-crystal-quarry-gameplay-spatial-interaction`; FR-R02G2404-###,
  SC-R02G2404-###, T-R02G2404-###.
- **Packaging (ADR-0009):** the gestures live in the experience `r02-g24.crystal-quarry` (a registered candidate from
  R02-G24-03) inside the one app; the source's `Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore` paths
  are superseded by `Packages/ExperiencesRound02/CrystalQuarry` (Core, Experience and their tests).
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and the prior-round device prerequisites
  (entitlement comes from the shared purchase controller, tier free). The source's "content count 86" is a milestone
  figure; the 100 certified levels of R02-G24-02 stand. **Device-only items:** touch feel and latency on D1/D2/D3,
  recorded as `{device}` tasks for after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F14 (reversible history), R02-F22 (spatial controls and analytic picking), R02-F26
  (input and accessibility contract), the experience host's pointer events, and the kernel, content, adapter, scene
  snapshot, geometry and camera of R02-G24-01 … 03; this gate starts after R02-G24-01, R02-G24-02 and R02-G24-03 are
  recorded.
- **Model:** feature 524 (Erosion Painter's gameplay spatial interaction: gesture controller, picker, view orbit and
  presenter wiring, itself modelled on features 514 and 504), adapted to cleavage strokes across the slab that select
  and split, touches on loose pieces that lift or put them back, and inspection of gems and cells.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
524's answers where the games agree. Facts checked in committed code (read-only, 2026-11-29): feature 524's constants as
implemented (`ErosionPainterGestureController`: `tapDistance` 10 points, `dragDistance` 16 points, `tapDuration` 0.5 s,
`doubleTapWindow` 0.35 s, `doubleTapDistance` 22 points, `yawPerViewWidth` 90°, `pitchPerViewHeight` 60°;
`ErosionPainterViewOrbit`: yaw ±60°, pitch −20° … +35°; `ErosionPainterPicker.allowance` 12 points). Feature 531's
kernel (`CrystalQuarryPlay`): cells (column, row) from (0, 0) at the top left; `selected` is always one of the level's
`planes`; `select` and `rotate`, `unsplit`, `unlift` and `commit` spend no action, `split` and `lift` spend one; the
change rule refuses with `r02-g24.action` and a reason (`plane`, `selected`, `rotate`, `cell`, `bedrock`, `lifted`,
`repeated`, `empty side`, `unsplit`, `unsplit lifted`, `not lifted`), with no action left (`r02-g24.budget`) and outside
playing (`r02-g24.stage`); planes: horizontal r < k, vertical c < k, rising c + r < k, falling c − r < k, so plane k of
each direction runs where the matching value (r, c, c + r or c − r, in cell-centre coordinates) equals k − 0.5; the
report judges any plan. Feature 533's scene (spec Q on the scene): the front face at y = −0.2, s = min(1.9 / W, 1.5 /
H), cell (c, r) centred at ((c + 0.5 − W/2)·s, −0.2, 0.1 + (H − r − 0.5)·s); before a commit lifted pieces are drawn
raised 0.05, after it up to 0.45 above their place; gems of radius ≤ 0.32·s at node centres; the gauge plate in y =
−0.34, x −0.95 … 0.95, z −0.36 … 0.0; the authored eye (0, −3.2, 1.6) looking at (0, 0, 0.75) fitted with a 5 % margin.

- Q: How is a touch picked, and how is a point on the slab read in lattice terms? → A: at touch-down the targets are
  projected through the drawn camera (orbit included) and the one drawn last wins, in the reverse of the painter's
  order: (1) the gauge plate, the pips and the actions bars are empty space; (2) a lifted piece: its own gems first (as
  below), then the projected front face of one of its cells at its drawn height (pieces in the reverse of their drawing
  order); (3) a gem: within its projected radius grown by feature 524's 12-point allowance (later gems first); (4) a
  cell of a remaining piece: its projected front-face square contains the finger; (5) anything else, and unusable input
  (a non-finite point, a size that is not finite and positive), is empty space. A finger point is read on the slab by
  casting it onto the plane y = −0.2 and converting to fractional cell-centre coordinates c = x / s + W/2 − 0.5 and r =
  H − 0.5 − (z − 0.1) / s, so directions and planes never depend on the orbit. Impact: FR-R02G2404-007; SC-R02G2404-001.
- Q: How exactly is a cleavage stroke recognised, classified, snapped and sent? → A: a press on any slab target (a cell,
  a gem: its node's cell, or a lifted piece: its cell under the finger) becomes a stroke once the finger has moved 16
  points (feature 524's drag distance) while playing; a release that has moved 10 points or more but never 16 sends
  nothing. The stroke's segment runs from the touch-down point to the current point, clipped to the slab rectangle −0.5
  ≤ c ≤ W − 0.5, −0.5 ≤ r ≤ H − 0.5 (a segment wholly outside gives "start the stroke on the slab"). Its angle θ =
  atan2(−Δr, Δc) folded into [0°, 180°) picks the sector centred on horizontal 0°, rising 45°, vertical 90° or falling
  135° (each 45° wide); within 5° of a sector boundary (22.5°, 67.5°, 112.5°, 157.5°) the direction is ambiguous. With
  the segment's midpoint (c, r), the plane is the level plane of that direction whose k − 0.5 is nearest to r, c, c + r
  or c − r respectively, ties to the lower k; with no plane of that direction it says "no <direction> plane in this
  level". The split cell is the cell picked at touch-down (the stroke's start). The preview applies `select(plane)`
  (omitted when that plane is already selected) then `split(cell)` to a copy of the play with the kernel's own `apply`
  (the split needs one action left; the select is free), giving its split record (cost, energy before, crossed seams),
  the plan's report and its verdict, or the first refusal with its reason code. Release sends the same actions in the
  same order, as the adapter's controls `plane.select [index]` (the plane's index in the level's planes in ascending
  order) and `cell.split [column, row]`, each once, only when the preview was accepted; otherwise nothing, the selection
  unchanged. Undo then takes back the split, and a second undo the selection, one record at a time. Impact:
  FR-R02G2404-001, 002, 009, 010, 012; SC-R02G2404-001, 006.
- Q: What do taps and presses on pieces, gems and bedrock do? → A: while playing, a tap (under 10 points and 0.5 s) on a
  plain cell of a remaining non-bedrock piece sends `lift(cell)` (`cell.lift [column, row]`), on a lifted piece
  `unlift(cell)` (`cell.unlift [column, row]`); a tap on a gem (of a remaining or a lifted piece) or on a bedrock cell,
  and any tap on a cell outside playing, inspects that cell (ringed; the description gives the kernel's
  `cellDescription` for the current plan and report); a second tap on the inspected cell or "Inspect: none" clears it. A
  press (held 0.5 s or more without moving 16 points) on a loose piece, its gems included, previews its `lift` or
  `unlift` on a copy of the play with the kernel's `apply` (exposure, support and verdict of the changed plan, or the
  refusal) and sends it once on release over the same piece; release elsewhere sends nothing. A press on bedrock
  previews nothing and says "Bedrock stays". A refused tap action is sent once and its refusal shown with its reason
  code, as feature 524 does. Outside playing kernel actions send nothing and say "The play is over: undo or go to the
  next level" (won or failed) or "The level is not being played" (loading, tutorial, paused). Impact: FR-R02G2404-003,
  004, 005, 009.
- Q: How do the orbit and the view reset work? → A: two fingers orbit around the authored target (0, 0, 0.75): yaw
  changes by 90° per view width and pitch by 60° per view height of the two fingers' mean travel, clamped to yaw ±60°
  and pitch −20° … +35° (feature 524's constants and bounds); the camera distance is refitted at each orbit so the box
  of feature 533 (the slab, lifted pieces at their highest, the gauges) stays inside the view with a 5 % margin at every
  aspect 0.4 … 2.5. A second finger cancels any one-finger gesture (nothing sent) and starts the orbit; lifting one of
  two fingers ends it. Two taps on empty space within 0.35 s and 22 points, or "Reset view", return to the authored
  view. The orbit is never saved and never enters the digest. Impact: FR-R02G2404-008, 014; SC-R02G2404-003, 004.
- Q: How are the gestures tested and observed, and how is panel parity proven? → A: host tests drive the gesture
  controller with scripted pointer sequences: 500 cases drawn from the fixed seed 2_524 (no random source) over
  certified levels of every lattice size band, orbits within bounds and aspects 0.4 … 2.5, compared with an independent
  computation in the test (the projection and the formulas above restated); 200 previews compared with the kernel's
  report on the changed plan; every refusal path named. The simulator sends 12 of those cases through the experience's
  pointer entry on the iOS 27 runtime and compares the actions. Panel parity: every certified witness is replayed
  through the panel's controls (cell cursor, plane −/+, rotate, split, unsplit, lift, unlift, commit, undo, redo, next
  level) on the host and wins within its budget, split into 10 tests of 10 levels, each under 10 s. The presenter
  exposes its gesture state, preview, inspected cell and orbit for diagnostics, and logs each refusal with its reason
  code and the level id; no telemetry leaves the device. Impact: FR-R02G2404-011, 012, 013; SC-R02G2404-001, 002, 005,
  006, 007.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Split a piece with a cleavage stroke (Priority: P1) 🎯

A player drags a finger across the slab along one of the cleavage directions (horizontal, vertical, rising or
falling). The stroke snaps to the nearest plane of that direction in the level's cleavage set, and a ghost fracture is
drawn along that plane through the piece under the stroke, with the split's energy cost and the seams it would cross
named, before anything is sent. Releasing plans that split (selecting the plane first when it is not selected).

**Why this priority**: choosing the fracture path is the game's main move.

**Independent Test**: scripted strokes send exactly the selection and the split the kernel accepts for the snapped
plane and the piece under the stroke, or nothing with the refusal named, and the ghost shows the kernel's cost and
crossed seams for that split.

**Acceptance Scenarios**:

1. **Given** a playing level whose cleavage set has a rising plane, **When** the player strokes up and to the right
   across a non-bedrock piece, **Then** the nearest rising plane is previewed and, on release, exactly one
   `select(plane)` (only when that plane is not already selected) and one `split(cell)` for the stroke's starting cell
   are sent.
2. **Given** a stroke held before release, **When** the finger rests, **Then** the ghost fracture of the snapped plane
   through that piece, its cost of the energy left and its crossed seams (critical ones named) are shown, together with
   the predicted verdict of the changed plan, and nothing is sent until release.
3. **Given** a stroke whose split the kernel would refuse (bedrock, lifted, repeated, empty side, no action left),
   **When** it is released, **Then** nothing is sent, the selection stays as it was and the refusal is named with its
   reason code.

### User Story 2 - Lift a loose piece away, or put it back (Priority: P1)

A tap on a loose (non-bedrock) piece that is not lifted plans its lift; a tap on a lifted piece takes the lift back.
Resting a finger on a loose piece first shows what that change would give as a ghost: which gems would be exposed or
carried away and which pieces would stay supported.

**Why this priority**: lifting pieces is how the gem network is exposed.

**Independent Test**: scripted taps on pieces send exactly one lift or unlift each, and a press-and-release shows the
ghost exposure and support the kernel predicts for that change.

**Acceptance Scenarios**:

1. **Given** a loose piece not lifted, **When** the player taps one of its cells (not a gem) while playing, **Then**
   exactly one `lift(cell)` is sent for that cell.
2. **Given** a lifted piece, **When** the player taps it, **Then** exactly one `unlift(cell)` is sent for that cell.
3. **Given** a finger resting on a loose piece (on a gem or not), **When** it is held, **Then** the ghost exposure and
   support and the predicted verdict of the lift or unlift are shown and nothing is sent until release.

### User Story 3 - Inspect a gem or a cell (Priority: P1)

A tap on a gem, on a bedrock cell, or on any cell while the play cannot be changed inspects it: the kernel's words for
that cell appear (chunk, bedrock, piece, gem and its seams, lifted or exposed or buried, supported or unsupported) and
the cell is ringed in the scene; a second tap on it clears the inspection. The panel inspects any cell at its cursor.

**Independent Test**: scripted taps inspect exactly the cell under the finger and change nothing in the game.

### User Story 4 - Rotate the core and come back (Priority: P1)

Two fingers orbit the camera around the core within fixed bounds; a double tap on empty space returns to the authored
view. Orbiting never changes the game.

**Independent Test**: at every orbit within bounds and every supported aspect the slab, the lifted pieces and the
gauges stay inside the view, and the digest never changes.

### User Story 5 - Every move without gestures (Priority: P1)

Every action stays available in the panel (including the commit, unsplit, undo and redo, which have no gesture), so
every certified level can be won without touching the slab.

**Independent Test**: all 100 certified witnesses are replayed through panel actions on the host and win.

### Edge Cases

- **A touch that never moves far enough:** a tap is below 10 points and lifted within 0.5 s; a press lifted at 0.5 s or
  later without moving commits the previewed lift or unlift only if a ghost was shown; a release that has moved 10
  points or more but never 16 sends nothing; two taps on empty space within 0.35 s and 22 points reset the view.
- **An ambiguous stroke direction:** the stroke's direction is measured in lattice coordinates on the slab's front face
  (so the orbit never changes it), in four sectors 45° wide centred on horizontal (0°), rising (45°), vertical (90°)
  and falling (135°); a stroke within 5° of a sector boundary is ambiguous: no ghost, nothing sent, "ambiguous
  direction" shown.
- **A direction outside the level's cleavage set:** nothing is sent and the description names it ("no rising plane in
  this level").
- **Strokes off the slab:** a stroke that starts on empty space sends nothing ("start the stroke on the slab"); a stroke
  that leaves the slab uses its part inside the slab rectangle for direction and plane, and releasing beyond the slab
  still sends.
- **Bedrock and lifted pieces:** a stroke starting on a bedrock or lifted piece previews and names the kernel's refusal
  (`bedrock`, `lifted`) and sends nothing; a tap on a bedrock cell inspects it; a press on a bedrock cell previews
  nothing and names "bedrock stays"; a tap on a lifted piece sends its unlift.
- **A lift or unlift the kernel refuses** (no action left for a lift): it is sent once and the refusal is shown with its
  reason and code, as feature 524 does; its preview names the refusal and draws nothing ghostly. An unlift spends
  nothing and is still accepted with the budget spent.
- **The budget spent:** a stroke previews the `r02-g24.budget` refusal and sends nothing; inspection, unlift, orbit and
  the panel's commit, unsplit, undo and redo still work.
- **Targets under each other** (a gem above its cell, a raised lifted piece over the slab behind it): the target drawn
  last is picked, as drawn.
- **After the end (won, failed, result) or a play not running:** strokes and lift toggles send nothing (inspection and
  orbit still work); the description says why ("the level has ended"); in `failed` the panel's undo still takes the
  commit back.
- **A second finger during a gesture:** cancels it (nothing sent) and starts an orbit.
- **A cancelled touch:** a ghost clears and nothing is sent.
- **Opening, next level, reset and restore:** the ghost and the inspection return to their defaults and the orbit to
  the authored view.
- **Very small or very wide views, lattices 4 × 4 … 12 × 10, lifted pieces at their highest:** picking, strokes and
  orbit work at every supported aspect; every projected value stays finite.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2404-001**: A stroke that starts on a cell of the slab while playing MUST classify its direction, snap to
  the nearest plane of that direction in the level's cleavage set (to the stroke's midpoint inside the slab, ties to
  the lower offset) and, on release, send `select(plane)` when that plane is not selected and then `split(cell)` for
  the starting cell, only when the kernel would accept both; otherwise it MUST send nothing and name the refusal with
  its reason code.
- **FR-R02G2404-002**: While a stroke is held the presenter MUST show the ghost fracture of the snapped plane through
  the piece under the stroke, its cost and the energy left, the seams it crosses (critical ones named) and the
  predicted verdict of the changed plan, all computed by the kernel's own rules.
- **FR-R02G2404-003**: A tap on a loose piece's cell (not a gem) while playing MUST send exactly one `lift(cell)` when
  the piece is not lifted and one `unlift(cell)` when it is; a lift or unlift the kernel refuses MUST be sent once and
  its refusal shown with its reason code.
- **FR-R02G2404-004**: A press held on a loose piece while playing MUST show the ghost exposure (gems that would be
  exposed, buried or carried away) and support (pieces that would be unsupported) and the verdict of the lift or
  unlift, computed by the kernel's own rules, and send it only on release over the same piece.
- **FR-R02G2404-005**: A tap on a gem, on a bedrock cell, or on any cell outside playing MUST inspect that cell in any
  stage (ringed in the scene, the kernel's words for it in the description); a second tap or "Inspect: none" MUST
  clear the inspection.
- **FR-R02G2404-006**: Previews MUST be presentation only: the previewed report and verdict computed by the kernel's
  own rules (ghost fractures and lifts dashed over the planned ones, a refusal named instead), never entering the
  digest, the snapshot's game state or the kernel.
- **FR-R02G2404-007**: Picking MUST be analytic and deterministic: each lifted piece's projected faces at its drawn
  height, each gem's projected shape, each cell's projected front face, through the drawn camera (orbit included), the
  one drawn last first; anything else is empty space. Stroke directions and planes MUST be read in lattice coordinates
  on the slab's front face.
- **FR-R02G2404-008**: Two-finger orbit MUST stay within fixed yaw and pitch bounds, keep the slab, the lifted pieces at
  their highest and the gauges inside the view with a margin of at least 5 % at every aspect 0.4 … 2.5 and never enter
  the digest or the kernel; a double tap on empty space or "Reset view" returns to the authored view.
- **FR-R02G2404-009**: Gestures outside playing, ambiguous or cancelled strokes and second fingers MUST send no kernel
  action, and a gesture that does nothing for a stated reason MUST give that reason in words.
- **FR-R02G2404-010**: The gesture constants (tap, press, double-tap and stroke thresholds, direction sectors and the
  ambiguity band) MUST be fixed public constants equal to feature 524's where shared, and only event timestamps MUST
  be read.
- **FR-R02G2404-011**: The panel MUST keep every action available without gestures (cell cursor, plane −/+, rotate,
  split, unsplit, lift, unlift, commit, undo, redo, next level, inspect, inspect none, reset view); every certified
  witness MUST be replayable through panel actions within its budget.
- **FR-R02G2404-012**: Gestures MUST be tested on the host by scripted pointer sequences and on the simulator through
  the experience's pointer entry; existing tests pass; every new public name is documented; refusals are logged with
  their reason code. Undo and redo stay the kernel's exact undo and redo (a stroke's selection and split are undone one
  record at a time).
- **FR-R02G2404-013**: No preview, ghost or inspection MUST be carried by hue alone (ghost fractures dashed zigzags,
  ghost lifts dashed outlines, a refused ghost named in words, the inspected cell ringed), and the presenter MUST expose
  its gesture state, preview, inspected cell and orbit for diagnostics, with no telemetry leaving the device.
- **FR-R02G2404-014**: The snapshot schema MUST stay 1: the orbit, the preview and the inspected cell are not saved, and
  opening, next level, reset and restore return them to their defaults.

### Key Entities

- **Gesture controller**: its state (idle, piece press, gem press, bedrock press, stroke, empty press, orbiting,
  cancelled), the touched target, the start and last points, the press time and the last tap.
- **Stroke**: its start cell, its segment inside the slab, its classified direction (or ambiguous) and its snapped
  plane.
- **Orbit**: yaw and pitch offsets from the authored view.
- **Preview**: the split (with its selection) or the lift or unlift as kernel actions and the previewed report and
  verdict, or the kernel's refusal.
- **Inspection**: the inspected cell, if any (presentation only).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2404-001**: For 500 seeded scripted taps, presses and strokes on certified levels at several sizes and
  orbits, the actions and inspected cells equal an independent computation (host), and a sample of them sent through
  the experience's pointer entry on the iOS 27 simulator gives the same actions.
- **SC-R02G2404-002**: Second fingers, cancels, ambiguous strokes and gestures outside playing send no kernel action in
  every scripted case.
- **SC-R02G2404-003**: Orbit, previews and inspection never change the digest in every scripted case.
- **SC-R02G2404-004**: At every orbit within bounds and every aspect 0.4 … 2.5 the slab, the lifted pieces and the
  gauges stay inside the view with a margin of at least 5 %.
- **SC-R02G2404-005**: All 100 certified levels are won through panel actions alone, each within its budget.
- **SC-R02G2404-006**: For 200 scripted previews the previewed cost, crossed seams, report and verdict (or refusal)
  equal the kernel's for the changed plan.
- **SC-R02G2404-007**: Existing tests pass; the reference regression passes 7 of 7; each test under 10 seconds.
- **SC-R02G2404-008** {device}: after ImplementationLock-100, touch feel and latency are checked on D1/D2/D3.

## Assumptions

- Hints, failure explanations and progression come in R02-G24-05; announcements, haptics, sound and full accessibility
  in R02-G24-06; persistence in R02-G24-07. The snapshot schema stays 1 here.
- All gestures map onto the adapter's declared controls (`plane.select`, `plane.rotate`, `cell.split`, `plan.unsplit`,
  `cell.lift`, `cell.unlift`, `quarry.commit`, `play.undo`, `play.redo`, `level.next`) or onto presentation state; no
  new kernel action is added.
- Thresholds for taps, presses, strokes and double taps follow feature 524 so every round-two game feels the same.
- "Drag guided cleavage stroke" is read as a stroke that selects the nearest plane of its direction and splits the
  piece under it, snapping to the level's planes; "tap inspect mineral glow" as a tap that inspects a gem or cell in the
  kernel's words (a tap on a loose piece's plain cell lifts or puts it back); "rotate core" as a two-finger view orbit,
  presentation only. Committing stays a panel button, as feature 524's run did; unsplit, undo and redo stay panel
  actions.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Native gesture-to-world actions (cleavage stroke: select and split; lift, unlift) | FR-R02G2404-001, 002, 003, 004 |
| Tap inspect mineral glow | FR-R02G2404-005 |
| Undo | FR-R02G2404-011, 012 |
| Camera behavior (rotate core) | FR-R02G2404-007, 008 |
| Renderer and state purity | FR-R02G2404-006, 014; SC-R02G2404-003 |
| Accessibility (panel parity, non-colour cues) | FR-R02G2404-011, 013 |
| Observability | FR-R02G2404-009, 013 |

## Negative Requirements / Excluded scope

- No new kernel action, no hints or progression, no sound or haptics, no persistence change, no device run before
  ImplementationLock-100, no availability before X-R02-G24.
- Originality: every gesture, ghost and visual is the project's own code; no third-party game's controls, art or
  levels are copied.
