# Research: R03-G16-06 — Color Vaults touch and spatial interaction

This is Phase 0 of [plan.md](plan.md). The clarify session of 2026-12-26 left no NEEDS CLARIFICATION. Each decision
below records the choice, the reason and what was rejected. Shared and game signatures were read on 2026-12-26 at
HEAD `cf56bf6a7` (every cited name found by grep). The new pieces are built; this text was compared with them on
2026-12-26 (tasks.md §Reconcile amendments).

## D0 — Planning probe (run 2026-12-26; its result is at the end)

A temporary host test, `ColorVaults/SceneTests/ColorVaultsInputPlanProbe.swift` (a test target, so it never ships),
ran twice (`probe`, `probe-r2`); its `PROBE` lines are recorded here as an annotation, and the file was deleted before
the next commit. Over all 100 curriculum levels at their start and target settings, tier 0, it prints:

- **Code split.** For each level: the number of floors (n), gates (n − 1), lit inner rooms (tubes), targeted inner
  rooms (beacons) and clash bars, and whether `VaultPartCodes.codedParts` names a failure. Bound from the rules:
  12 + 11 + 11 + 11 + 21 = 66 pickables, against `ScenePicker.maxPickables` 4,096.
- **Clash bars.** The clashes part's triangle count divided by the bar count (must be whole, D2), per level.
- **Twist ring extent.** `RingTwist(centre: (x_k, bottom_k, z_k), axis: (0, −1, 0), radius: 1.08 r_k, camera:
  <the controller's framed camera>, viewport:, minimumExtent: 0)` for every gate, at 390 × 844 and 1024 × 768, with
  its sense at the authored view. The controller's camera is the one `SphereFramer` frames for the view's aspect
  (R03-G09-06 implement amendment I2: measuring with `ColorVaultsSceneCompiler.camera` alone overstated the extents).
- **Touch reach (added at analyze, I3).** For every gate of the five fixture levels at 390 × 844: whether its
  pointer's projected centre picks the gate, and whether any triangle centroid of the gate does.
- **Room overlap.** On cv-041 and cv-081, how many of the 8 × 8 lattice points land on two or more floors, and on a
  beacon or tube over a floor (the depth-picking cases of SC-002).

Estimates before the probe (arithmetic from the layout of R03-G16-04; not evidence):
- rooms have circumradius 4.0, 1.52, 0.578 and 0.219 at depths 0 … 3, so the ring radius 1.08 r is about 1.64, 0.62
  and 0.24 for gates of depth 1, 2 and 3;
- with the outer vault framed to about 300 points across in a portrait 390-point view (about 37 points per world
  unit) and the ring seen at the authored pitch, a depth-1 ring's extent (`RingTwist.extent`, the largest projected
  radius, not the width) is well over 22 points, a depth-2 ring's is near the limit and a depth-3 ring falls below it:
  the screen +x fallback is expected for depth 3 and possibly depth 2;
- a Python re-reading of the stored fixture levels (not evidence) gives at their start settings: cv-001 two rooms and
  one clash; cv-021 five rooms, four lit inner, two targets, no clash; cv-041 five rooms, three lit inner, two
  targets; cv-061 five rooms, four lit inner, three targets; cv-081 nine rooms, seven lit inner, four targets, 13
  walls, no clash. Picking fixtures for clash bars therefore use cv-001 at its start setting and a setting with a
  clash on cv-041 or cv-081 that the probe names.

Analyze measurement (2026-12-26, a scratch copy outside the repository; a preview of the probe, not evidence):
- at most 40 pickables on any of the 100 levels at start and target; the clashes part always divides by its bars; no
  coding failure;
- ring extents at 390 × 844 in the framed view: 56.9 … 71.4 points at depth 1, 20.3 … 27.9 at depth 2 and
  7.7 … 10.0 at depth 3. Gate 3 of cv-041 measures 21.06 and gate 6 of cv-081 8.17, both below 22, so both −1 sweeps
  of SC-001 read screen x on the phone view;
- the pointer's centre picks another part on 9 of the 21 gates of the five fixture levels at their start settings
  (gates 1 and 3 of cv-041 among them): a room in front hides it. Every one of the 21 gates has a triangle centroid
  that picks it, so D9's touch-down rule always finds a point.

Probe result (2026-12-26, run-check `probe-r2`, exit 0, 1 test; the first run `probe` placed the pointer of a raised
tile at the height of a low one, so only its pointer column was wrong):
- code split: at most 40 pickables over the 200 scenes (100 levels, start and target, tier 0); 0 coding failures; the
  clashes part always divides by its bars;
- ring extents of the five fixture levels at 390 × 844: 58.17 … 65.55 points at depth 1, 21.06 … 23.56 at depth 2 and
  7.87 … 8.42 at depth 3; the sense is −1 for every gate. Gate 3 of cv-041 (21.06) and gate 6 of cv-081 (8.18) read
  screen x on the phone view (plan O5); at 1024 × 768 gate 3 of cv-041 has 35.10 and twists by its ring;
- touch reach: another part hides the pointer's centre on 9 of the 21 gates; all 21 have a triangle centroid that
  picks the gate, so the rule of D9 always finds a point;
- 8 × 8 lattice over the projected scene box: two or more floors at 12 points of cv-041 and 13 of cv-081; a beacon or
  tube over a floor at 0 and 2 points; 20 and 19 points are empty. SC-002's beacon-over-floor case therefore uses
  cv-081.

The lattice of the committed test gives other counts (`interaction-host-3`): of the 64 points, 21 meet a surface on each
of cv-001, cv-041 and cv-081, 16 take a piece through the 22-point fallback and 27 pick nothing. The probe file is gone,
so the difference to its 20 and 19 empty points was not traced; SC-002 rests on the test.

## D1 — The twist flow, unchanged

- **Decision.** The controller drives the shared `TwistControlSession<VaultControl>` (which owns
  `TwistControlGesture<VaultControl>`) through `TwistTouchHandling`, unchanged, exactly as Polar Waveglass does.
  `VaultControl` is `.gate(Int)` (k in 1 … n − 1), `.room(Int)` (c in 0 … n − 1) or `.clash(Int)` (b, a clash record
  index of the touch-down snapshot). Targets:
  - a turnable gate: `.control(.gate(k), twist: ring | nil, limit: 1)`;
  - a pinned gate: `.control(.gate(k), twist: nil, limit: 0)`: a tap selects and reads it; a drag reports `.blocked`
    once, then orbits (clarification Q4);
  - a room (floor, beacon or tube): `.selectable(.room(c))`;
  - a clash bar: `.selectable(.clash(b))`; the game turns its `.select` into a reading and keeps the selection
    (clarification Q3, the Polar Waveglass rim-tube rule);
  - a part that only blocks (D2 code failure): `.blocker`; nothing hit: `.empty`.
- **Rationale.** A Color Vaults move is one ±1 step of one gate (`ColorVaultsAction.turn(gate:direction:tick:)`),
  exactly the stepped twist the flow models; the clamp ±1 gives one turn per gesture (counterexample 3); `.blocked`
  gives the pinned answer without an action; `.explain` gives the ended-level text once per gesture.
- **Alternatives.** A game-local gesture machine (rejected by the reuse ruling); the handle kit (`SpatialHandle`,
  `HandleDrag`, `ControlHistory`): it serves continuous handles, and the play already keeps undo and redo
  (`SnapshotHistory` inside `ColorVaultsPlay`).

## D2 — Picking by part and by code split

- **Decision.** `ColorVaultsPicking.pickables(_ snapshot:, level:)` makes one `Pickable` per piece of the coded parts
  (`VaultPartCodes.coded(_:snapshot:level:)` per part):

  | Piece | Id | Shape | Names |
  |---|---|---|---|
  | floor of chamber c | 100 + c | `PickShape.codedMesh(vault, codes: c...c, scale: 16)` | room c |
  | gate part k | 200 + k | `.mesh` of the whole gate part (tiles and pointer) | gate k |
  | tube j (lights code j) | 300 + j | `PickShape.codedMesh(lights, codes: j...j, scale: 16)` | room `snapshot.lights[j]` |
  | beacon t (targets code t) | 400 + t | `PickShape.codedMesh(targets, codes: t...t, scale: 16)` | room `snapshot.targets[t].chamber` |
  | clash bar b | 500 + b | `.mesh` of the b-th equal triangle slice of the clashes part (`Mesh.subMesh(triangles:)`) | clash b (read only) |

  `pick(at:viewport:camera:pickables:level:snapshot:touchRadius:)` runs the shared `ScenePicker.touchHit`: the nearest
  hit in depth, plus the shared mesh fallback within the touch radius for every id above (all are meshes, so gates,
  rooms and clash bars are all fallback-eligible, as FR-R03G1606-002 asks). The pick maps the id to a `VaultPick`.
  The blocker id 900 is not fallback-eligible.
- **Code failure (Edge Cases).** Each part is coded on its own through `VaultPartCodes.coded(_:snapshot:level:)` with a
  catch per part, as Polar Waveglass's `pieces` does; `codedParts.reason` names only the first failure and cannot say
  which later part failed too. A part whose coding failed:
  - the vault part: its whole mesh, id 100, names chamber 0;
  - the lights part: its whole mesh names `lights[0]` only when `snapshot.lights.count == 1`, else it is a blocker
    (id 900);
  - the targets part: likewise with one target; when both parts only block they are one merged mesh, so the id 900 stays
    unique (the picker refuses a repeated id);
  - gate parts need no codes; clash bars need none.
- **Clash bar slices.** `clashesMesh` merges one capsule per clashing wall in record order, each built with the same
  `capsuleSegments` of the detail row, so every bar has the same triangle count. Bar b is triangles
  [b · T ÷ m, (b + 1) · T ÷ m) of the part (T triangles, m bars). When T is not a multiple of m, no bar pickable is
  made (fail closed); the probe (D0) checks divisibility on every level.
- **Element pickables.** `elementPickables(_:level:)` gives per gate k `PickShape.codedBox(gate k, codes: 0...12,
  scale: 16)` and per room c `PickShape.codedBox(vault, codes: c...c, scale: 16)` (FR-R03G1606-008), with the same
  ids; the input view projects them through the shared `projectedElements(controls:framing:)`.
- **Rationale.**
  - Nested floors overlap in the picture; only an exact hit nearest in depth names the room in front
    (counterexample 1: on the south part of room 3's floor in cv-081 room 2's centre is nearer than room 3's).
  - Beacons and tubes stand above the floors, so a tap on them hits them first and names their room (clarification
    Q2).
  - The R03-G16-04 scene digests and the R03-G16-05 part codes are untouched: the coded copies are the drawing's own
    codes, and the clashes part stays uncoded (clarification Q3).
  - The sub-meshes are cut once per snapshot through L1 (at most 66 pieces).
- **Alternatives.**
  - Nearest-centre room splits (counterexample 1).
  - `PickShape.curve` for clash bars (clarification Q3's first wording): a `.tube` is exact up to the caps and the
    picker's own thin-shape fallback reaches it, but that fallback runs before the mesh fallback
    (`nearestProjectedMesh`), so a near-miss within the touch radius of a bar would take the bar ahead of a nearer
    gate or floor; the triangle slice is the drawn capsule itself and ranks with every other mesh (plan open point
    O6, ruled; clarification Q3 amended).
  - `PickShape.capsule(a:b:radius:)` rebuilt from the layout: exact, but also not fallback-eligible.
  - Coding the clashes part (changes the R03-G16-05 codes and look; rejected in clarification Q3).

## D3 — Twist ring, centre and sense

- **Decision.** The twist of gate k turns about the room's centre `(x_k, bottom_k, z_k)` (`ColorVaultsSceneCompiler.
  layout`) with axis (0, −1, 0) and radius 1.08 r_k (the pointer circle, `pointerRing`).
  - The ring is the shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` with minimumExtent the touch
    radius, then `usable(at:touchRadius:)`.
  - When the ring's projection is below the touch radius, edge-on, or the touch lies within 8 points of the projected
    centre, the twist is nil and travel is screen +x (right is +1).
  - **Amended at implement (2026-12-26).** The dead zone round the centre was the touch radius (22 points) as well.
    Agent D's tests showed what that does on cv-001's gate 1 (390 × 844, extent 58 points): the pointer passes 32.4
    points from the centre after one turn and 15.8 after two, where a 30-point clockwise sweep gave nothing and −1.
    The size test keeps the touch radius; the dead zone is `ColorVaultsPicking.centreReach` = 8 points.
- **Rationale.**
  - `hueAngle(h) = π/2 − 2π h ÷ 12`: hue 0 north, hues clockwise seen from above. A +1 turn raises the room's hue by
    one and moves the pointer one tile clockwise seen from above.
  - `RingTwist` counts a finger moving anticlockwise about its axis as positive; clockwise seen from +y is
    anticlockwise about −y, so the axis −y makes the clockwise sweep +1 (clarification Q1; Gradient Locksmith's
    wheels use the same axis, `GradientLocksmithPicking.twistAxis`).
  - The centre uses the floor's bottom, not the pointer's height (0.07 r above the tile top): the ring's screen
    sense does not depend on the plane offset along the axis, and the room centre is the one every reading already
    names. The code keeps the floor's bottom.
- **Alternatives.** Screen-vertical drags; a per-gate axis through the pointer; counter-clockwise +1 (all rejected in
  clarification Q1).
- **Proofs (tests, not this text):** a clockwise sweep round gate 1 of cv-001 (depth 1, ring usable) gives +1, a
  counter-clockwise one −1; a right sweep on cv-081's gate 6 (depth 3, fallback) gives +1, a left one −1 (open point
  O5).

## D4 — Pending count to action

- **Decision.** A commit `(.gate(k), c)` with c = ±1 is mapped through `SteppedCommit.unitStep(current: shift_k,
  count: c, places: 12)` (current the play's shift of gate k, 0 … 11). A result of ±1 becomes `.turn(gate:
  ColorVaultsField.gateID(level, control: k)!, direction: c, tick:)`, but only when `ColorVaultsField.turned(level,
  play.setting, turn)` is not nil for the unwrapped `DialTurn(control: k, direction: c)`. A nil `gateID`, `unitStep`,
  `DialTurn` or `turned` sends nothing (fail closed; a test forges it).
- The rules may still refuse with `budgetExhausted`, `levelEnded` or `staleTick`; the interaction reports the cue and
  text (D10) and never retries.
- **Rationale.** The shared mapping; one move per gesture; the gate id is the rules' own (`"g<k>"`).
- **Alternatives.** Building the action from c directly (a second mapping); checking the budget locally (the rules own
  it).

## D5 — Preview

- **Decision.** `previewSetting(_ play:)` returns `ColorVaultsField.turned(level, play.setting, turn)`, with turn the
  unwrapped `DialTurn(control: k, direction: c)`, for a pending (k, c ≠ 0) on a play of this level, and nil otherwise.
  - The drawing also takes the controller's camera: `ColorVaultsLitDrawing` gains `public var camera: OrbitCamera?`,
    as Polar Waveglass's drawing has it. Until now it always drew `ColorVaultsSceneCompiler.camera`, so an orbit, a
    pinch or the portrait framing would not have been seen. nil keeps the R03-G16-05 bytes.
  - The caller hands `previewSetting(play) ?? play.setting` to the drawing's existing `update(setting:)`. Its
    `VaultSceneCache` builds at the shown tier only the gate meshes of the turned gate's subtree at hues not cached,
    the lights and the clashes; the vault and targets keep their meshes, and `CodedPartCache` recodes only changed
    parts (clarification Q5).
  - Coalescing: the pending count changes at most once per moved event, and the caller hands a setting only when
    `previewSetting` changed, so a frame sees at most one rebuild; the presenter of R03-G16-10 hands it once per frame.
    A test proves that handing the same setting twice codes nothing more (`codings` unchanged).
  - When the count returns to 0 or the gesture ends, the caller hands `play.setting` back.
  - A refused preview snapshot keeps the previous picture (`sceneReason`).
- **Rationale.** The preview uses the compiler's own parts and the rules' own turn; every room, pointer, tube, beacon
  and clash bar of the turned subtree follows (Edge Cases "A turn moves a whole subtree").
- **Alternatives.** Rotating the pointer by a model matrix (rooms and tubes would not follow); a fixed low tier (a pop
  on release); a second preview cache (duplicates the R03-G16-05 cache) — all rejected in clarification Q5.

## D6 — Highlight

- **Decision.** `VaultShading.linear` and `color` gain `highlight: Double = 0`. Default 0 is the R03-G16-05 path bit
  for bit.
  - s = `SelectionHighlight.strength(gain)`; the shading caps the class at its own cap, adds s · role, and then holds
    the
    sum at `SelectionHighlight.raisedCap(_:)` (max(cap, 0.40)). (Corrected at implement, 2026-12-26: adding the role
    before the class cap let the raised cap uncover thin film that the class cap had held down, so the added light left
    the role's hue by up to 139°; with the order above the worst sample is 9.9° off.)
  - Roles (`highlightRole(_ partClass:, hue:, look:)`): the class's own hue colour h for floorLit, floorDark,
    tileOpen, tileFilter, pointerPass, tube, beaconHeld and beaconDim; `steel` for pointerClosed; `frosted` for
    starHeld; `warnColour(look:)` for warn. `steel` (HSV saturation 0.08) and `frosted` (0.05) are near-grey: their
    added light's saturation stays ≤ 0.25 (SC-007).
  - Uncapped classes (tube, beaconHeld, starHeld, a solved floor's pool) may be fitted to white; their added colour
    goes through the shared `LitShading.saturatedIfWhite(_:role:)` so the selection stays visible, and SC-007's rise is
    then measured as mean saturation.
  - GLSL: only in the highlight variants of the vault, gate and targets programs, under `#define CV_HIGHLIGHT`, as
    program classes 6, 7 and 8 appended to `ColorVaultsShaders.programOrder` and the program table. `VaultProgram`
    (public, 0 … 5) is unchanged, and the base sources 0 … 5 stay byte-identical, so the five lit stills are
    unchanged with nothing selected.
  - Coverage through the shared `HighlightUniforms.set(_:strength:codes:)` and `vc_highlightCoveredRange`:

    | Selection | Part | Codes (scale 16) |
    |---|---|---|
    | gate k | gate part k | 0 … 12 (every tile and the pointer) |
    | room c | vault part | c … c (its floor) |
    | room c with a target | targets part | t … t, t its index among the targeted inner rooms |

    A room's tube is not highlighted (FR-R03G1606-006).
  - `ColorVaultsLitDrawing.setHighlight(_ selection:, gain:)` stores a shared `SelectionHighlight<VaultSelection>`
    and moves only the selected parts' draws to their variant; no GL call.
- **Rationale.** Unselected stills byte-identical; one uniform set per draw; per-room highlight inside the merged vault
  and targets parts needs no new part.
- **Alternatives.** A branch inside the base programs (would change the expanded sources and the shader pins);
  highlighting the room's tube too (not in the spec); a fourth variant for the lights (not needed).

## D7 — Keyboard and accessibility

- **Decision.** `VaultKeyCommand` is a closed set, bound through `SceneKeyBinding` and cycled through
  `SceneSelectionCycle`:

  | Command | Key |
  |---|---|
  | `.nextGate`, `.previousGate` | Tab, ⇧Tab (gates 1 … n − 1, pinned included, wrapping) |
  | `.nextRoom`, `.previousRoom` | C, ⇧C (rooms 0 … n − 1, wrapping) |
  | `.turn(direction:)` | → (+1), ← (−1) |
  | `.clearSelection` | Escape |
  | `.undo`, `.redo`, `.restart`, `.check` | ⌘Z, ⇧⌘Z, ⌘R, Space (`SceneHistoryCommandMap`) |
  | `.resetView` | 0 |

  With nothing selected the forward key selects the first item of its kind and the Shift form the last. Arrows with
  no gate selected send nothing and announce "Select a gate first".

  Accessibility:
  - one `ObjectControl` per gate (id 200 + k, label "Gate k", value the gate reading without the label), adjustable;
    a pinned gate is adjustable too, so its adjustment can answer with `lockGate` and its text;
  - one static element per room (id 100 + c, "Outer vault" or "Chamber c", value the room reading);
  - the shared "Reset view", and the custom actions Undo, Redo, Restart and Check on every element;
  - increment and decrement go through the same path as `.turn`.
- **Rationale.** One command path serves keyboard and VoiceOver (parity, SC-004). History titles come from the shared
  `SceneHistoryCommandMap.title(of:)`.
- **Alternatives.** One element per ring tile (a tile is not a move); a rotor over gates (two-step navigation, no
  parity with the arrows).

## D8 — Lifts into VisualCore (round-three copy check)

- **Method (2026-12-26).**
  - Read Polar Waveglass's four interaction files (`PolarWaveglassPicking`, `PolarWaveglassInteraction`,
    `PolarWaveglassInputMap`, `PolarWaveglassInputView`) and its lit drawing's highlight lines piece by piece against
    what Color Vaults needs, and compared with the other twist-control consumers (Prism Symphony, Harmonic
    Archipelago, Gradient Locksmith, Bessel Fountain, Phase Prism) and their pick and highlight code.
  - Searched VisualCore and VisualCoreRendering for an existing piece first. Already shared and reused as they are:
    the twist flow and session, `TwistTouchHandling`, `RingTwist` (camera form, `usable`), `SteppedCommit`,
    `ScenePicker.touchHit`, `PickShape.codedMesh` / `codedBox` (L1 of R03-G09-06), `SelectionHighlight`,
    `HighlightUniforms`, `LitShading.saturatedIfWhite`, `SceneInteractionView`, `TwistSelectionOutput`,
    `SceneAnnouncements` and the history map.
- **Decision — one lift (L1), new file `ScenePickCache.swift` (VisualCoreScenes, pure):**

  | Lift | Shared piece | Replaces | Equality |
  |---|---|---|---|
  | L1a | `ScenePickCache<Key: Equatable & Sendable>`: `pickables(for key: Key, make: () -> [Pickable]) -> [Pickable]` returns the kept list when `key` equals the last key, else runs `make` once and keeps its result; `clear()`; `cuts` counts the `make` runs | Polar Waveglass's internal `PickCache` struct and the compare-and-store body of `cutPickables` | Polar's key becomes a small `Equatable` struct of (setting, tier, detail tier); same lists, same order |
  | L1b | `Pickable.wholeMeshes(_ meshes: [Mesh]) -> [Pickable]`: one `.mesh` pickable per mesh, id = its index | Polar Waveglass's `wholePickables(_:)` (parts of another level only block) | bit-equal |

  Polar Waveglass adopts both. Its pinned interaction digest (`7205d0a3…ac53`), scene digests, look digest, stills and
  tests stay unchanged; its package manifest is rewritten.
- **Not lifted:**
  - the game types and bodies: control, pick, selection, pending turn, output, settings wrapper, readings, refusal
    tables, targets, key commands and accessibility controls (bound to each game's rules; R03-G07-06, R03-G08-06 and
    R03-G09-06 D8 ruled the same);
  - `consistent`, `belongs`, `shownSetting` (game-typed one-liners over the game's own board test);
  - the `noHighlight` literal `(0, wholePart…wholePart)` held by Bessel Fountain and Polar Waveglass: a literal of two
    shared constants, not logic (plan open point O2, ruled: not lifted in this gate);
  - Polar Waveglass's view state struct: Color Vaults' readings come from `ColorVaultsField.readout` of the play, so
    its driver `State` is `ColorVaultsPlay` alone (as Gradient Locksmith's), and no second copy arises.
- **Rationale.** Owner rulings 2026-12-03 (lift any helper a second game would copy) and CLAUDE.md rule 13.

## D9 — Fixture format

- **Decision.** `ColorVaults/SceneTests/Fixtures/interaction-transcripts.json`, schema 1, sorted keys. The file holds
  the viewport (390 × 844), the step travel (24) and 37 transcripts: 16 touch sweeps (`plus`, `long`, `returned`,
  `minus`), 12 drags on pinned gates and 9 refusals. Per transcript:
  - a name, a kind, a level id, a note, an optional `setup` (a list of actions the Core plays first, in place of a
    setting name) and, for the 16 sweeps, an `intent` {gate, direction};
  - the steps, by `op`:
    - `pointer` {id, phase, at, t}, `at` being "gate <k>" or "here" (no coordinates are stored);
    - `sweep` {gate, direction, path: "ring" | "right" | "left" | "back", points, t, optional `pending` and
      `selection` checked after it}: the test expands a sweep into
      pointer moves from the gate's touch-down point, so a framing change does not break it; "ring" follows the
      projected ring clockwise for +1;
    - `key` {command} (undo and redo), `forge` {action} (an action the controller would not send) and `tick` {n}. The
      keyboard, accessibility, pinch and time cases are written in the test, not in the file;
  - `expect`: the actions (gate id, direction, tick), the moves, the final play fingerprint, the refusals, the cues,
    whether the camera moved and, for the refusals, the announcements.

  Touch-down points (Polar Waveglass's rule): a named piece resolves to the projected centroid of one of its
  triangles, nearest the piece's anchor first (a gate's anchor is its pointer), that the independent ray test names as
  that piece by a surface hit. A drag on a "moved pointer" uses the same rule.

  The picking lattice is the 8 × 8 cell centres over the screen rectangle of the projected scene box inside the
  viewport; over the whole viewport 55 or 56 of the 64 points would be empty space. The expected side is the nearest
  surface hit in depth, else the eligible piece whose projected triangles come nearest within 22 points, else nothing.

  The replay digest is the Core's existing `ColorVaultsReplay.digest(level, actions:)`, combined over the fixture
  transcripts in file order and pinned after two agreeing host runs (`interaction-host-1`, `-2`).
- **Fixture levels.** cv-001, cv-021, cv-041 and cv-081 for the 16 touch transcripts (SC-001; on cv-081 the −1 sweep
  is on gate 6, plan open point O5); cv-001, cv-041 and cv-081 at their start settings for 64 lattice points each plus
  one point on cv-001's start clash bar (SC-002); all five (cv-001 … cv-081) for elements and readings (SC-004); the
  R03-G16-01 fixture `r03-g16-cx-clash`
  (`certifiedImpossible`), rebuilt in the tests, for the impossible play.
- **Rationale.** The same shape as Polar Waveglass's fixtures, with sweeps by intent.

## D10 — Texts

- **Decision.** A fixed English table in `ColorVaultsInputMap` holds the readings of FR-R03G1606-004, the refusal
  table and the commit texts of the spec. Shared phrases come from `SceneAnnouncements` (`noMovesLeft`,
  `nothingToUndo`, `nothingToRedo`, `notPossible`, `solved`, `levelEnded(failed:)`). Hue names are `HueStep.name`.
  - State words come from `ColorVaultsField.readout(level, setting)` (lit, target, holds, gates, clashes) and
    `ColorVaultsField.judge`, so every reading agrees with the snapshot records, `VaultStateUniforms` and the
    judgement (SC-004).
  - The filter of one hue reads "filter of 1 hue from hue a" (as built).
  - Gate words: "no light reaches it" when the gate's parent room is dark; else "passes light" when room k is lit,
    else "absorbs this hue, chamber k is dark".
  - Room verdicts: "holds" / "astray" for a hue target, "holds" / "leaks" for a dark target (as `describe(_:_:
    chamber:)`); "clashes with chamber b" for each clashing wall containing it.
  - `staleTick` announces nothing; its cue is `none`.
- **Rationale.** Exact integers and words; colour is never the only carrier.

## D11 — The interaction's game identity

- **Unique mechanic:** a turn of one gate re-hues its whole nested subtree at once; a gate's tall filter tiles decide
  whether light passes; the result is judged by beacons (hue or dark) and clash bars between neighbouring lit rooms.
- **Shader signature:** a whole gate wheel (12 tiles and the pointer) highlighted in its own part, beside a single
  room's floor and beacon highlighted by code inside the merged vault and targets parts.
- **Rationale.** The identity check of the analysis stage.
