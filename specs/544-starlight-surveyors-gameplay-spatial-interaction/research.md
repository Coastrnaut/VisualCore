# Research: R02-G25-04

Facts read in committed code on 2026-11-29 (read-only): `StarlightSurveyorsPlay` (`apply(_:expecting:)` validates stage,
fingerprint, the change rule `changed(_:pose:locks:by:)`, then the budget; `spends(_:)` is true for turn and zoom),
`StarlightSurveyorsError.reasonCode`, `StarlightSurveyorsPose` (`degrees(_:)`, `zoomWords(_:)`, zoom in quarters),
`StarlightSurveyorsLevel` (`zooms` ascending, `turnable` ascending, `starDescription`, `lensDescription`,
`pairDescription`, `progressDescription`), `StarlightSurveyorsSceneSnapshot` (level, stage, pose, locks, report,
failure, sky, actions left, `drawnPairs`, `skyPosition(star:)`), `StarlightSurveyorsSceneGeometry` (`centre`,
`ringRadii`, `ringTube`, `ringRotation(_:pose:)`, `scene(_:)`, `lensCentre`, `lensRadius`, `pip(_:_:)`, `anchor(_:)`,
`isHiddenByPlate(_:half:)`, `paintOrder(_:)`, `camera(aspect:)`, `project(_:camera:)` returning 0 … 1 view
coordinates with y down, `fitMargin` 0.06, `boxLow`/`boxHigh`, `eye`, `lookAt`, `backdropDistance` 14; internal
`dialCentre`, `dialInner`/`dialOuter`, `currentInner`/`currentOuter`, `dialGap`, `gaugeFrontY` −0.002, `plateHalf`,
`rimWidth`, `bezelInner`/`bezelOuter`, `toothDepth` 0.02, the sprite half sizes), the adapter's controls
(`gimbal.turn [axis, step]`, `zoom.step [step]`, `checkpoint.lock`, `checkpoint.unlock`; a kernel refusal becomes
`.rule(code: reasonCode)`), the presenter (`refusalText(code:)`, no pointer handling yet) and feature 534's gesture
files (`CrystalQuarryGestureController`, `CrystalQuarryPicker`, `CrystalQuarryViewOrbit`, `CrystalQuarryPreview`).

- **R1 Picking through the drawn camera, in view points.** Decision: at touch-down the picker builds the drawn camera
  `orbit.camera(aspect: width / height)` and maps every candidate with
  `StarlightSurveyorsSceneGeometry.project(_:camera:)` scaled by the view size (0 … 1 → points, origin top left, y
  down); a world extent e at a point of depth t along the view axis becomes e / (t·tan(fovY / 2))·height / 2 points.
  Rationale: the scene draws with exactly this camera, so what the finger sees is what is picked (clarification Q1); the
  existing `project` already handles non-finite points and points behind the eye. Alternatives considered: ray casting
  into the scene for every target (heavier and needs plane intersections for sprites); a fixed pixel radius per kind
  (wrong at small and wide views).
- **R2 Reverse painter's order, kinds of target.** Decision: (1) sprites in reverse of feature 543's sprite order — tray
  markers, edge markers, designated stars of drawn pairs (inside the viewport), bright stars (halo half size 0.058),
  plain stars, drawn sky anchors (skipping those `isHiddenByPlate` omits at the drawn eye), later items first, each
  within its projected half size plus 12 points; (2) pips, then dial segments; (3) lens rings, later lenses first; (4)
  plate with rim and bezel as empty space; (5) rings; never targets: backdrop, constellation lines, ray tubes, gap
  lines, ghost markers, glare crosses, stardust, sparkle, glow. Rationale: the element drawn last is on top (543's
  painter's order without a depth buffer); the never-target elements are thin or decorative and lie over real targets.
  Alternatives considered: nearest centre across all kinds (a star over a lens ring would lose to the ring); ghost
  markers as targets (they repeat locked stars already inspectable from their pip).
- **R3 Gauge plate: pips and dial sectors.** Decision: a pip within its projected radius (min(0.06, 1.4 / (2·count)) /
  2) plus 12 points, the nearest centre of several (ties to the lower index); then the finger is cast onto the gauge
  plane y = −0.002 and, at a distance 0.14 … 0.19 from the dial centre (−0.75, −0.9) widened by 12 points converted at
  the dial centre's depth and at a bearing 0° … 180° about it, picks segment ⌊(180° − angle) / (180° / n)⌋ clamped to 0
  … n − 1. Rationale: the sector rule splits each 0.08-segment gap between its neighbours, so no dead slivers; the
  widest radii (the current segment's 0.14 … 0.19) bound every segment. Alternatives considered: exact per-segment quads
  (leaves gaps that do nothing); a pip by its square (pips are drawn round).
- **R4 Lens rings on the plate plane.** Decision: the finger is cast onto y = −0.002 (the lens plane); a lens is hit
  when the cast point lies within 0.004 (half the line width) plus 12 points (converted at the lens centre's depth) of
  its circle, later lenses first. Rationale: lens rings are thin lines in a plane; the cast is exact at every orbit.
  Alternatives considered: the lens disc (would make the plate inside every lens a lens target and hide stars).
- **R5 Plate and bezel hide the rings.** Decision: a cast onto y = 0 with |x| ≤ 0.52 and |z − 1.0| ≤ 0.52, or onto y =
  0.002 at 0.74 … 0.80 from O, is empty space, tested before the rings. Rationale: feature 543 draws the rings before
  the bezel and the plate (no depth buffer), so any ring part under them is painted over whether it lies in front or
  behind; picking follows the drawing. Alternatives considered: depth comparison (disagrees with the painted image).
- **R6 Ring picking by sampled centre circles.** Decision: for ring r (0 outer z, 1 middle y, 2 inner x) the centre
  circle of radius `ringRadii[r]` in the kernel's x–y plane is turned by `ringRotation(r, pose:)`, mapped by `scene(_:)`
  around O and sampled every 1° (360 chords); the finger hits within the projected tube radius (0.025; on the outer
  ring's outer side 0.045 for the teeth) plus 12 points of the projected polyline, converted at the nearest chord
  point's depth; of several rings the nearest centre line wins, ties to the inner ring; ticks and pivots count as their
  ring (pivot overhang 0.01 lies inside the allowance). Rationale: rings seen nearly edge-on project to thin ellipses or
  lines; a polyline distance is robust and O(1 080). Alternatives considered: analytic ellipse distance (no closed form;
  degenerates edge-on); triangle hit tests on the drawn tubes (needs the tier's mesh in the picker).
- **R7 Sweep math.** Decision: P = project(O) through the touch-down camera, in points; the bearing of a finger point is
  atan2(−(y − P.y), x − P.x) (counter-clockwise as seen positive); it is undefined within 24 points of P. The swept
  angle starts at 0 at the touch-down point (or at the first point outside the dead zone) and adds each move's change of
  bearing folded into (−180°, 180°]; a move inside the dead zone changes nothing and the next point outside continues
  from its own bearing. Steps = trunc(swept / 15°) toward zero. Rationale: a dial-like sweep is independent of how the
  ring is seen (clarification Q2, assumption "drag gimbals"); unwrapping lets one gesture exceed a circle (24 steps, the
  largest budget); the dead zone avoids bearing jumps through the centre. Alternatives considered: following the finger
  along the projected ring (fails when the ring is edge-on); the raw angle difference without unwrapping (caps a sweep
  at ±180°).
- **R8 The sign convention, checked in the scene code.** Decision: counter-clockwise on screen is +1 for every ring.
  Rationale: `ringRotation(0, pose:)` is Rz(z); a +1 step takes the outer ring's local +x (1, 0, 0) to (cos 5°, sin 5°,
  0) in the kernel, drawn by `scene(_:)` at (cos 5°, 0, sin 5°), i.e. right and up in the plate's frame, which the eye
  on the −y side sees turning counter-clockwise at every orbit within bounds (yaw ±60° and pitch −20° … +35° keep the
  eye on the −y side; the outer ring's plane is the fixed x–z plane), so finger and gear agree. For y (Ry: local +x →
  (cos 5°, 0, −sin 5°), toward the eye) and x (Rx: local +y → (0, cos 5°, sin 5°), top away) the rings tilt, so the
  convention is fixed and made visible by the dashed ghost ring and the angle in words before anything is sent.
  Alternatives considered: deriving the sign per ring from the projected tilt (changes with orbit and pose; confusing).
- **R9 Accepted steps by the kernel's own rules; previews by the kernel's own `apply`.** Decision: the controller counts
  the accepted single steps with the kernel's change rule in `apply`'s order — stage, then
  `StarlightSurveyorsPlay.changed(_:pose:locks:by:)` per step, then the budget via `spends(_:)` and the snapshot's
  actions left — stopping at the first refusal (`acceptedSteps(_:snapshot:)`); the presenter computes the full preview
  (`StarlightSurveyorsPreview.of(_:play:)`, reached as `StarlightSurveyorsExperienceCore.preview(_:)`) by applying each
  single action with `apply(_:expecting: copy.fingerprint)` to a copy of the play, stopping at the first refusal and
  keeping the copy's pose, locks, report (its `preview` gives the next checkpoint's pairs at the previewed pose) and
  actions left. A host test proves the two counts equal on 200 seeded previews. Rationale: the snapshot carries no play
  (so the controller cannot call `apply`), as in feature 534; nothing is re-implemented (the change rule is the one
  `apply` calls) and a ghost can never disagree with the send. Alternatives considered: putting the play in the snapshot
  (renderer purity: the renderer would hold the kernel); a second implementation of turn and zoom (forbidden
  duplication).
- **R10 One record per step; partial acceptance.** Decision: a turn or zoom gesture of n net steps sends the accepted k
  ≤ n single actions (`gimbal.turn [axis, ±1]`, `zoom.step [±1]`) one at a time, recomputed on the releasing snapshot;
  the presenter stops at the first engine refusal (dropping the rest, showing and logging that refusal); zero net steps
  send nothing. Rationale: undo stays one record per step and the budget exact (clarification Q2; FR-R02G2504-012, 015);
  unlike feature 534's all-or-nothing split, partial turns are what the preview showed. Alternatives considered: a
  combined multi-step kernel action (no new kernel action allowed); all-or-nothing (would refuse a sweep that overshoots
  the budget by one).
- **R11 Pinch arbitration and steps.** Decision: when a second finger lands the two-finger gesture is undecided; at each
  move the distance ratio d / d₀ and the mean travel of the two fingers are computed; it becomes a pinch when the ratio
  leaves 0.8 … 1.25 while the mean travel is below 16 points and d₀ ≥ 10 points, else an orbit once the mean travel
  reaches 16 points (or at once when d₀ < 10); a pinch's steps are trunc(ln(ratio) / ln 1.25) toward zero (spread +,
  pinch −), previewed as zoom steps and sent when the first of the two fingers lifts. Rationale: one decision avoids a
  gesture flipping between zoom and orbit; the 1.25 factor makes the first step exactly at the band's edge; there is no
  free camera zoom (FR-R02G2504-008). Alternatives considered: simultaneous pinch and orbit (zoom spends budget, so an
  accidental pinch during orbit would cost actions).
- **R12 Dial taps and presses.** Decision: a tap on segment i sends i − c zoom steps (c = the current zoom's index, 0
  when unlisted, as the geometry's `zoomIndex`); a tap on the current segment sends nothing and explains "The zoom is
  already at <factor>×" (`StarlightSurveyorsPose.zoomWords(_:)`); a press of 0.5 s (decided at the first move at or
  after 0.5 s without 16 points of travel) previews the steps and sends them on release over the same segment.
  Rationale: one tap reaches any listed zoom, each step still one action. Alternatives considered: a tap stepping by one
  (the dial would act like the panel buttons only).
- **R13 Pip lock and unlock targets.** Decision: with L locks, pip L (0-based index L, checkpoint L + 1) is the lock
  target when L < count and pip L − 1 the unlock target when L ≥ 1; a tap while playing sends exactly one
  `checkpoint.lock` or `checkpoint.unlock`; a press previews (`[.lock]`: the copy's locked report for that checkpoint;
  `[.unlock]`: `progressDescription` after it) and sends once on release over the same pip; any other pip inspects.
  Rationale: the kernel locks in order and unlocks the last, so only these two pips can act; their refusals (`lock`,
  `unlock`) are unreachable from pips and stay reachable from the panel. Alternatives considered: a tap on any pip
  locking up to it (several records for one tap; unclear undo).
- **R14 Inspection targets and words.** Decision: `StarlightSurveyorsInspection` is `.star(i)`, `.lens(i)`,
  `.gimbal(axis)` or `.checkpoint(k)`; its words come from the snapshot: `starDescription(i, pose:, locks:)`,
  `lensDescription(i, pose:, locks:)`, "<gimbal> at <angle>, turns" or "…, fixed in this level", and for a checkpoint
  `pairDescription` of its locked report's pairs, of the report's `preview` for the next one, otherwise its pairs' stars
  and lenses with "not locked yet"; a second tap on the same target or "Inspect: none" clears; the inspection follows
  later actions (it names a target, not a value). Rationale: the kernel's words are the single source; the panel
  inspects without touching the scene (FR-R02G2504-005, 011). Alternatives considered: inspecting a pixel position
  (stale after a turn).
- **R15 Reasons in words; payload words from the preview.** Decision: stage reasons (`failedReason` "The commit failed:
  undo it or go to the next level", `finishedReason` "The play is over: go to the next level" for won and result,
  `notRunningReason` "The level is not being played"), `emptyDragReason` "Start on a gimbal ring to turn it", and
  refusal words from the kernel error the preview stopped on: `.action("axis")` "Gimbal <x|y|z> is fixed in this level",
  `.action("range")` "Gimbal y stops at ±85°", `.action("zoom")` "No higher zoom in this level" or "No lower zoom in
  this level" by direction, `.budget` "No actions are left", each followed by its reason code. A send refused by the
  engine shows the presenter's `refusalText(code:)` (engine results carry only the bare code, not the payload).
  Rationale: the controller has the kernel error itself; the engine path cannot carry payloads. Alternatives considered:
  extending the adapter's refusal codes with payloads (an adapter contract change outside scope).
- **R16 Orbit, refit and the drawn eye.** Decision: `StarlightSurveyorsViewOrbit` (yaw ±60°, pitch −20° … +35°, authored
  (0, 0)) on feature 534's pattern; yaw += Δx / width · 90°, pitch −= Δy / height · 60° of the two fingers' mean travel
  since touch-down, a third or later finger ignored; `camera(aspect:orbit:)` turns the authored frame by the pitch about
  the authored right axis (+x) and the yaw about +z through (0, 0, 0.7), keeps the authored field of view for the aspect
  and moves the eye back along the turned view axis to max(|eye − lookAt| ≈ 5.60, the distance at which all eight
  corners of 543's box lie inside the view with `fitMargin` 0.06 per side); at the authored orbit it returns
  `camera(aspect:)` bit for bit; the far plane covers the moved backdrop; the backdrop stands perpendicular to the
  turned view axis at the authored offset beyond the target (14 − 5.60), grown to fill every orbit camera for aspects
  0.25 … 4 (`backdropFrame(_:)`); the sprites face the orbit camera (`sprites(_:tier:camera:)` already takes it) and
  `isHiddenByPlate(_:half:eye:)` judges anchors and stardust from the drawn eye (`drawnEye(_:)`). Rationale: the
  instrument keeps ≥ 5 % margin at every orbit and aspect 0.4 … 2.5 (the box is convex and in front of the eye); feature
  543's frames are unchanged at the authored view. Alternatives considered: re-fitting the field of view (changes the
  lens with every orbit); feature 534's third-finger re-basing (the pinch is measured between the first two fingers).
- **R17 Ghosts and outlines with existing materials.** Decision: no GLSL change; the ghost ring is a camera-facing
  dashed line in the `lensRing` material along the grabbed ring's centre circle at the previewed pose, drawn right after
  the rings (so the plate still covers it); previewed designated stars are hollow circles in the `tick` line material of
  radius 0.045 at the preview report's plate points (inside the viewport); the grabbed ring is outlined by two `tick`
  circles at its radius ± (tube + 0.01); the previewed dial segment and the inspected target are outlined with the
  `pipHollow` ring (pips, segments, stars, lenses) or two `tick` circles (rings); a refused preview draws nothing
  ghostly (the refusal is named in words). Without preview, grab and inspection at the authored orbit every mesh is
  feature 543's. Rationale: feature 534 did the same (ghosts as geometry for existing programs); shapes, not hue, carry
  the cues (FR-R02G2504-013). Alternatives considered: new material codes (shader change, shader-source tests and frames
  to re-certify).
- **R18 Presentation state is not saved.** Decision: preview, grabbed ring, inspection and orbit live in the adapter and
  the snapshot as presentation state, excluded from the digest, the payload and `==`; opening, `level.next`, reset and
  restore return them to defaults; an accepted action clears the preview (its plan is gone) and keeps the inspection and
  the orbit. Snapshot schema stays 1, digest domain `r02-g25.starlight-surveyors.v1`. Rationale: no migration for
  presentation (FR-R02G2504-014). Alternatives considered: saving the orbit (a schema 2 with no player value).
- **R19 Constants and time.** Decision: tap under 10 points and 0.5 s, drag from 16 points, double tap 0.35 s and 22
  points, 12-point pick allowance, orbit 90° / 60° per view size and bounds equal feature 534's as implemented; the 15°
  detent, 24-point dead zone, 1.25 pinch factor, 0.8 … 1.25 band and 10-point smallest start distance are new public
  constants; only event timestamps are read; a press is decided at the first move at or after 0.5 s (a press never
  previewed sends nothing, as in feature 534). Rationale: every round-two game feels the same; determinism. Alternatives
  considered: a timer for presses (a clock in the controller).
- **R20 Diagnostics and refusal log.** Decision: the presenter exposes the controller's state, grabbed ring, swept angle
  and steps, the preview, the inspection and the orbit, and keeps `refusalLog` (`StarlightSurveyorsRefusalEntry`: bare
  code, level number; at most 64, oldest dropped) for every refused send and every gesture released on a refusal.
  Rationale: observability without telemetry (FR-R02G2504-013). Alternatives considered: os_log sinks (leave the
  process; not testable).
- **R21 Tests and seeds.** Decision: seed 2_544 (SplitMix64 in the tests); 500 picks and the sweep and pinch readers
  against a restated computation (projection, pick order, bearing, unwrap, ratio, sectors) over certified levels of
  every difficulty band with 1, 2 and 3 turnable gimbals, orbits within bounds including `corners`, aspects 0.4 … 2.5;
  500 scripted controller gestures against the restated actions and inspected targets; 200 previews equal to
  `StarlightSurveyorsPreview.of` and to the kernel's report on the changed play; every refusal path named (stage, axis,
  range, zoom, budget through gestures; lock, unlock through the panel); second and third fingers, cancels, net-zero
  sweeps and pinches, every stage outside playing send nothing; digest unchanged by orbit, previews, grab and
  inspection; panel parity in 10 tests of 10 witnesses (`docs/games/starlight-surveyors/levels/NNN.witness.json`) each
  under 10 s; 12 simulator cases through `pointer(_:viewSize:port:)` on sim-27.2. Explicit types and plain loops (the CI
  type-check lesson); no wall-clock assertion. Rationale: SC-R02G2504-001 … 008. Alternatives considered: fuzzing with a
  random source (not reproducible).
- **R22 Chunk membership and evidence.** Decision: host checks run `swift test --package-path
  Packages/ExperiencesRound02 --filter StarlightSurveyors`; StarlightSurveyors is already in the `round02-host-1` filter
  (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`, used since R02-G25-03) and in CI's
  round02 host half b, so no chunk change; `sim-27` runs `--only-testing StarlightSurveyorsExperienceTests` on sim-27.2;
  `app-unit` and `catalog-search` are not needed (no registration, catalog or app change; feature 534 did not run them).
  Rationale: same evidence set as R02-G24-04. Alternatives considered: a new chunk (the round02-host-1 chunk fits).
- **R23 Risks.** Decision: accept and mitigate these: (a) iOS sends no move while a finger rests, so a perfectly still
  press never previews and sends nothing on release — accepted as in feature 534 (spec edge case: a press acts only if a
  preview was shown); (b) engine refusals carry the bare code only, so a send that fails after an accepted preview is
  named generically (R15); (c) ring picking near rings seen edge-on or crossing on screen — nearest centre line, ties
  inner, tested at the corners; (d) the y and x rings tilt rather than turn, so the counter-clockwise convention may
  surprise — the ghost ring and words show it before sending (R8); (e) the scene's geometry key must include orbit,
  preview, grab and inspection or stale meshes are drawn — covered by the wiring tests; (f) ring sampling cost (≤ 1 080
  projections per touch-down) is bounded and measured once in a host test; (g) long seeded loops must stay under 10 s
  each and avoid nested closure literals (CI slow type-check); (h) no source edits during a running chain. Rationale:
  each is bounded by a named test or an existing lesson. Alternatives considered: a synthetic timer event for still
  presses (a clock in the gesture path); payload-carrying engine codes (adapter contract change).
- **R24 Names.** Decision: every new type carries the `StarlightSurveyors` prefix; no identifier contains a
  ProjectM-denylisted word (projectm, PresetLibrary, MilkDrop). Rationale: the app build's dependency audit fails on
  them (A25-P03 lesson). Alternatives considered: none.
