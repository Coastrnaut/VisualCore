# Feature Specification: R03-G05-04 — Color Alchemy Spires: procedural geometry scene compiler

**Feature Branch**: `r03-g05-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G05-04 (migration ledger, game feature of experience R03-G05) · FR-R03G0504-###,
SC-R03G0504-###, T-R03G0504-###

**Input**: the archived R03-G05-04 `/speckit-specify` prompt (round3.md line 5666) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: luminous radial gradients and faceted glass spires; GLSL hue transforms, procedural glass
polygons, spline light tubes and glow. Math basis: a discrete hue h in Z_12, the edge transfer h_next = (h + δ) mod 12
and a secondary glyph code.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G05 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G05. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer.** Geometry is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters
  of VisualCoreRendering. Glass refraction, hue transforms, radial gradients, glow and animation (the visual
  signature) belong to R03-G05-05; this feature draws its meshes with the shared Lambert mesh drawing only, to prove the
  geometry.
- **Device-only items:** frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G05-02 (pass 2026-12-04): `ColorAlchemySpiresSolver` (fewest-move witness, uniqueness certificate) and
    `ColorAlchemySpiresReplay` (digest, verify).
  - R03-G05-03 (pass 2026-12-05): the 100-level curriculum (cas-001 … cas-100, five bands of 20), a bundled resource
    with a pinned digest; each entry has a level, its solving target stacks and its witness moves.
  - Earlier: R03-G05-01 `ColorAlchemySpiresLevel` (a board of 2 … 6 by 2 … 6 cells on the shared `CellGrid`: plinths,
    rocks and fixed spires; 1 … 3 heights; a tray of 1 … 6 disc kinds with transfers 1 … 11 and counts 1 … 9; 1 … 12
    row and column beams with a source and a target hue), `ColorAlchemySpiresField` (`trace`, `judge`, `trayLeft`)
    and `ColorAlchemySpiresPlay` (place, lift, undo, redo, restart, commit).
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`Mesh.revolution`, `extrusion`,
  `tube`, `bevelledBox`, `Mesh.sphere`, `Mesh.merged`, `MeshValidation`, `Mesh.digest`, `SphereFraming`); R03-F06
  `BatchPlanner` and the Round 3 `FamilyBudget` table (family "Chromatic logic", tiers 0 … 3); the shared
  `ProjectedCoverage` (VisualCoreScenes) and `PartMeshDrawing` (VisualCoreRendering) lifted by R03-G03-04; the scene
  and still patterns of Prism Symphony (R03-G03-04) and Harmonic Archipelago (R03-G04-04).
- **Reuse rule (owner ruling 2026-12-03: maximal logic in VisualCore):** any helper that a second game would copy goes
  to VisualCore with tests and an API baseline update. This feature lifts the helpers that earlier scene compilers
  already copy (clarification 5); a helper that only this game needs stays in the game.

## Clarifications

### Session 2026-12-05

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:
- `Mesh.revolution(profile:segments:)` turns a (radius, height) profile about +y; points on the axis become poles.
- `Mesh.extrusion(outline:depth:caps:)` extrudes an XY outline along z (−depth/2 … +depth/2) with flat side
  normals and ±z caps, `4n + 2n` vertices for n outline points.
- `Mesh.tube(path:radius:sides:caps:closed:)` follows rotation-minimizing frames and drops repeated points.
- `Mesh.bevelledBox` is closed only after welding by position, so it is not used for a part that must validate closed.
- `Mesh.sphere(centre:radius:segments:)` is closed; `Mesh.merged` concatenates meshes.
- The "Chromatic logic" budgets are (instances, draw calls, vertices) tier 0: 2,048, 64, 196,608; tier 1: 1,228,
  64, 117,964; tier 2: 716, 64, 68,812; tier 3: 409, 64, 39,321.
- `ColorAlchemySpiresField.trace(level, stacks:, beam:)` gives the hue after each cell of the beam's line in travel
  order (row beams west to east, column beams north to south); a disc turns the hue only at its own height.
- A level holds 2 … 6 rows and columns, 1 … 3 heights, 1 … 6 tray kinds (counts 1 … 9) and 1 … 12 beams.
- Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago each carry identical private copies of
  `describe(_: MeshError)`, `describe(_: BatchPlanError)` and the "first line of a failed mesh report"; Prism
  Symphony and Harmonic Archipelago also carry identical copies of `bounds(_:)` (the midpoint of the parts' joint
  axis-aligned box and the largest distance from it).

- Q: How do board cells and disc heights become world space? → A: one cell is one world unit, y up. Cell (r, c) is
  centred at x = c − (C − 1) ÷ 2, z = r − (R − 1) ÷ 2, so row 0 lies to the north (−z) and the board is centred on
  the origin. A plinth's top is at y = 0.10. Disc slot i (0 … heights − 1) spans y = 0.12 + 0.20 i … 0.28 + 0.20 i,
  and the beams of height i run through its centre, y = 0.20 + 0.20 i. Rejected: a scale per board size (equal
  spires would differ between levels); slots touching each other (stacked discs would read as one block).
- Q: Which meshes make a cell, and how does a disc show its kind? → A:
  - **Disc:** a regular polygon of k + 3 sides for tray kind k (0 … 5, so 3 … 8 sides), circumradius 0.34 − 0.04 i
    in slot i (a tapering spire), first vertex pointing north, extruded 0.16 deep and turned flat by the proper
    rotation (a, b, c) → (a, c, −b). The side count is the glyph and is never reduced.
  - **Plinth:** a base, the extrusion of a square of half-side 0.42 with corners cut by 0.08 (8 points), 0.10 deep,
    from y = 0 to 0.10, merged with its discs bottom first.
  - **Rock:** the revolution of (0, 0) → (0.40, 0) → (0.42, 0.10) → (0.30, 0.26) → (0, 0.34), faceted by the row's
    revolution segments.
  - **Fixed spire:** a base and its discs like a plinth, plus a glass tip, the revolution of (0, 0) → (0.18, 0) →
    (0, 0.30) standing on its top disc.
  Rejected: colour alone for the kind (counterexample 2); a cylinder per disc (no glyph); `bevelledBox` for the base
  (not closed before welding).
- Q: What does a beam look like, and how are its hues tied to the geometry? → A: one part per beam, merged from a
  capped tube of radius 0.045 and an emitter and a receiver sphere of radius 0.10. The tube's path is the emitter
  point 0.75 before the first cell centre, every cell centre of the line in travel order, and the receiver point 0.75
  past the last, all at the beam's height (n + 2 points for a line of n cells, so n + 1 straight segments). Segment 0
  carries the source hue; segment j (1 … n) carries `trace[j − 1]`, the hue after cell j − 1, so the last segment
  carries the arrival. Rejected: one segment per cell edge (a disc turns the light at its centre, not its edge); a
  spline (counterexample 1).
- Q: Where is the tray, and what detail does each tier use? → A:
  - **Tray:** a row of slots 1.10 south of the last board row (z = (R − 1) ÷ 2 + 1.10), slot k at
    x = (k − (K − 1) ÷ 2) · 0.90. Each slot is a pad, the kind's polygon of circumradius 0.36 extruded 0.04 deep
    (y 0 … 0.04, the empty-slot marker), holding `trayLeft[k]` discs of that polygon at circumradius 0.28, 0.05 deep,
    disc j at y = 0.06 + 0.07 j.
  - **Detail rows** (tube sides, revolution segments, sphere segments): tier 0: 12, 12, 6; tier 1: 10, 10, 5; tier 2:
    8, 8, 4; tier 3: 6, 6, 3. Disc, base and pad outlines are never reduced.
  - Because most vertices belong to glyph prisms that are never reduced, tier 3 has fewer vertices than tier 0 but
    not a fixed share of them (SC-002 changed accordingly).
  - Estimate for the largest shape (36 plinths of 3 discs, 12 beams of 6 cells, 6 kinds of 9 discs) at tier 0: about
    12,000 vertices, below tier 3's 39,321.
- Q: Where do the pieces live, how are stills captured, and which helpers move to VisualCore? → A:
  - A new pure target `ColorAlchemySpiresScene` (host-testable; it depends on ColorAlchemySpiresCore,
    VisualCoreScenes and VisualCoreMath) holds the snapshot, detail table, compiler and level cache.
  - A new iOS target `ColorAlchemySpiresExperience` holds the drawing on the shared `PartMeshDrawing`, with test
    targets `ColorAlchemySpiresSceneTests` (host and simulators) and `ColorAlchemySpiresExperienceTests`
    (simulators).
  - Stills: cas-001, cas-021, cas-041, cas-061 and cas-081 at their target stacks, tier 0, drawn off screen at
    256 × 256 with `SphereFraming.authoredCamera` of the scene's bounding sphere. The test prints
    `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed under
    `docs/apps/color-alchemy-spires/stills/<runtime>/`. Coverage uses the shared `ProjectedCoverage` with the bounds
    of SC-006. Colour roles (linear RGBA, shared Lambert `MeshRenderer`, clear black): plinth (0.80, 0.86, 1.00, 1),
    rock (0.45, 0.40, 0.38, 1), fixed (1.00, 0.85, 0.45, 1), beam (1.00, 1.00, 1.00, 1), tray (0.70, 0.80, 0.95, 1).
  - The scene is never stored; the digest header carries the schema `cas-scene 1`.
  - **Lifted to VisualCoreScenes** (the reuse rule; a fifth copy would otherwise be written): `MeshError.summary` and
    `BatchPlanError.summary` (the one-line texts of the four `describe` copies), `MeshReport.firstLine` (the first
    line of a report's description, "invalid mesh" when empty) and `MeshBounds.sphere(enclosing:)` (the bounding
    sphere of the `bounds` copies, the origin and 0 for no vertex). Harmonic Helix, Ripple Clockwork, Prism Symphony
    and Harmonic Archipelago adopt them with one-line forwards; their pinned scene digests prove the texts and
    spheres unchanged. Found while planning: `Mesh.laidFlat()` (positions and normals mapped (x, y, z) → (x, z, −y),
    the proper rotation that lays an XY extrusion flat) replaces Harmonic Archipelago's crown loop, since the disc
    glyphs would be its second copy.
  - Out of scope here: glass, hue colour, radial gradients, glow and animation (R03-G05-05); input, picking and
    gesture timing (R03-G05-06); persistence (R03-G05-08).
  Rejected: the compiler in `ColorAlchemySpiresCore` (the rule kernel would gain a geometry dependency); pixel-exact
  golden images (rasterization differs between runtimes); lifting each game's `built(_:_:)` (they throw four
  different game error types, so only their shared text parts are lifted).

## Product meaning

The player looks down on a small board of plinths. Each plinth carries a spire of stacked glass discs; each disc's
facet count is its kind (the glyph that shows the kind without colour), so a stack reads as a faceted glass spire.
Rocks sit where nothing may be built, and fixed spires, crowned with a pointed glass tip, hold discs the player cannot
change. Light tubes run straight along rows and columns at each disc height, from an emitter outside the board to a
receiver on the far side; each tube is cut into one segment per cell so that the next feature can give every segment
the hue the judge computes there. Beside the board, the tray shows the discs still left of each kind. This feature
turns the game's exact truth (level and stacks) into the meshes that show it, so what the player sees always matches
what the judge decides. The meshes are made in code from the level's numbers, stay inside a fixed vertex budget on
every quality tier, are closed and well formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any curriculum level with any valid stacks, the compiler produces one scene: one part per board cell, one part per
beam and one tray part.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target stacks on every tier and check the
part counts, positions and disc counts against the level.

**Acceptance Scenarios**:

1. **Given** a level of R rows, C columns and B beams, **When** it is compiled, **Then** the scene holds R · C cell
   parts (row-major), B beam parts (level order) and 1 tray part, each tagged with its kind and index, in that order.
2. **Given** a plinth holding the stack [k0, k1, …] (bottom first), **When** compiled, **Then** its part holds one disc
   per entry, disc i at height slot i, with the facet count of kind k_i; an empty plinth holds the plinth alone.
3. **Given** a change of one plinth's stack only, **When** the scene is compiled again, **Then** only that cell's part
   and the tray part differ; every other part is equal (beam meshes do not depend on stacks).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Chromatic logic"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 64 draw calls, 2,048 instances; tier 3: 39,321, 64, 409).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts and discs.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a disc or a beam segment, and never changes a disc's
   facet count.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** the largest stack (3 discs) of each of the 6 kinds, **When** compiled, **Then** each disc is a closed
   prism whose side count is its kind's facet count, and the stack is closed after merging.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, stacks, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; each beam segment's recorded hue equals the judge's trace.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** beam b and stacks s, **When** compiled, **Then** the beam part records the source hue for its entry
   segment and, for each cell of its line in travel order, the hue of `ColorAlchemySpiresField.trace(level, stacks: s,
   beam: b)` at that cell; the last equals the judge's arrival.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames.

**Independent Test**: draw 5 curriculum levels (one per band) at their target stacks, tier 0, off screen at a fixed
size; save each frame as a PNG with its SHA-256; check coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- A board of 2 × 2 cells and one beam (the smallest): one beam part of 3 segments (entry plus 2 cells).
- A 6 × 6 board with 12 beams and every cell 3 discs high (the largest the level allows; the tray's at most 6 × 9
  discs bound the plinths' discs, so fixed spires fill the rest): 36 + 12 + 1 = 49 parts.
- A rock on a beam's line: the beam segment over it is drawn; a rock never turns a hue (the trace says so).
- A fixed spire: its discs are drawn like a plinth's, plus a glass tip; its stack never changes with the stacks input.
- A tray kind with 0 discs left: no disc for that kind in the tray part, but its empty slot marker remains so the kind
  order stays readable.
- Stacks whose cell count differs from the board, a stack higher than the level's heights, a disc kind outside the
  tray, a disc on a rock, or a fixed spire's stack that differs from the level: refused as `.stacks` (the picture never
  shows a state the play could not hold).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0504-001**: The compiler MUST be a pure function of (level, stacks, tier) returning a scene snapshot: the
  parts in order (cells row-major, beams in level order, the tray), each with kind, index, mesh and colour role, plus
  per beam the segment hues, the tier, the detail row used, the bounding sphere and a digest. It MUST NOT read time,
  randomness, GPU state or UIKit.
- **FR-R03G0504-002**: World positions MUST be cell units with y up: cell (row r, column c) centred at
  x = c − (C − 1) ÷ 2, z = r − (R − 1) ÷ 2 (row 0 to the north, −z), one cell one world unit; disc slot i spans
  y = 0.12 + 0.20 i … 0.28 + 0.20 i and the beams of height i run at y = 0.20 + 0.20 i (clarification 1).
- **FR-R03G0504-003**: Each disc MUST be a closed prism whose side count encodes its kind (the glyph): tray kind k
  (0 … 5) has k + 3 sides, and the side count is never reduced on any tier (clarification 2).
- **FR-R03G0504-004**: Each plinth MUST become one closed part: its base merged with its discs, bottom first; each rock
  one closed part; each fixed spire one closed part: base, discs and a glass tip that marks it as fixed.
- **FR-R03G0504-005**: Each beam MUST become one closed part of straight tube segments along its row (west to east) or
  column (north to south) at its height slot: an entry segment from an emitter outside the board, one segment per cell
  of its line, and a receiver past the last cell. The part MUST record the source hue and the trace hue per cell;
  segments are straight (counterexample 1).
- **FR-R03G0504-006**: The tray MUST become one closed part beside the board: one slot per tray kind in tray order,
  each holding as many discs of that kind as `ColorAlchemySpiresField.trayLeft` reports (0 … 9) and an empty-slot
  marker.
- **FR-R03G0504-007**: Each tier 0 … 3 MUST have the detail row of clarification 4 and the scene MUST fit that
  tier's "Chromatic logic" budget as planned by the shared batch planner. When it does not, the compiler MUST step down
  to the next row and record it, and MUST refuse with `.budget` if row 3 does not fit. Disc side counts, discs and beam
  segments are never reduced.
- **FR-R03G0504-008**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G0504-009**: Meshes that depend only on the level and detail row (rocks, fixed spires, bases, beams) MUST be
  built once and reused; a stacks change MUST rebuild only the changed plinths' parts and the tray part.
- **FR-R03G0504-010**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row) and each
  part's kind, index, mesh digest and (for beams) segment hues in order, and MUST be equal on the host, iOS 27.2 and
  iOS 26.5.
- **FR-R03G0504-011**: Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL
  context that made them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a
  failure MUST be reported with its reason with nothing partial drawn. The drawing MUST use the shared
  `PartMeshDrawing`, and the stills' coverage reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G0504-012**: Invalid inputs (a tier outside 0 … 3; stacks per the edge cases above) MUST be refused with a
  typed error carrying the reason code `r3-g05.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `ColorAlchemySpiresLevel` | valid: 2 … 6 rows and columns, 1 … 3 heights, 1 … 6 kinds, 1 … 12 beams |
| `stacks` | `SpireStacks` | one stack per cell, 0 … heights discs, tray kinds, rocks empty, fixed as the level |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (plinth, rock, fixed, beam, tray), index, mesh, colour role; for a beam its segment hues.
- **Scene snapshot**: the parts in order, the tier, the detail row, the bounding sphere and the digest.
- **Detail table**: per tier, the tube sides, the revolution segments and the sphere segments (clarification 4).
- **Level mesh cache**: the meshes that depend on the level only, keyed by level fingerprint and detail row.
- **Disc glyph**: the side count of each kind's prism.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0504-001**: 100 % of the 100 curriculum levels compile at their start and target stacks on tiers 0 … 3
  (800 scenes) with the right part and disc counts.
- **SC-R03G0504-002**: 100 % of those scenes fit their tier's budget; for every level the tier-3 scene has strictly
  fewer vertices than the tier-0 scene and the same disc, base and pad vertices (clarification 4).
- **SC-R03G0504-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G0504-004**: 100 % of beam parts record segment hues equal to the judge's trace at the start and target
  stacks of all 100 levels, and every beam segment lies on its line at its height slot within 1e-9 world units.
- **SC-R03G0504-005**: 5 pinned scene digests (cas-001, cas-021, cas-041, cas-061, cas-081 at their target stacks,
  tier 0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's witness gives one scene
  digest per step, equal on a second compile.
- **SC-R03G0504-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G0504-007**: At least 5 invalid inputs are refused with `r3-g05.scene`; 0 changes to the play fingerprint.
- **SC-R03G0504-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of moves gives a sequence of stacks; each scene is recompiled from them, so a replay shows the
  same scenes (digest per step).
- **Invalid action**: places and lifts are refused by the rule kernel (R03-G05-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G05-06 makes touchable.
- **Limits**: at most 36 cells, 12 beams of 7 segments, 3 discs per spire, 6 tray kinds of at most 9 discs; at most
  36 + 12 + 1 = 49 parts, so 49 draw calls, within the family's 64.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 196,608 vertices, at 64 bytes per CPU vertex at
  most 12.6 MB); the largest curriculum scene is expected far below it. GPU copies are released on a memory warning
  (FR-011).
- **Accessibility**: kinds are told apart by facet count, never by colour alone; this feature has no controls or text;
  Reduce Motion is honoured by R03-G05-05 and R03-G05-07, since this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A beam drawn as a spline that bends towards the spires it passes would seem to skip or touch cells off its line;
   the judge's light runs straight along one row or column at one height, so every segment is straight and lies on
   that line.
2. Disc kinds told apart only by colour vanish for a colour-blind player and in a grey picture; each kind's prism
   has its own side count, and no tier reduces it.
3. A stack drawn as one tall prism of the top disc's kind hides the lower discs that also turn the beams at their
   heights; every disc is its own prism at its own height slot.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a disc on a rock; a
stack higher than the level's heights; a scene above its tier's budget; a mesh with boundary edges; a beam segment off
its line; a segment hue that differs from the judge's trace; a scene digest that differs between platforms for the
same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared revolution,
extrusion, tube, box, sphere, merge, validation and batch-planning functions, not copy them. It is also rejected if it
adds a private copy of the coverage mask or of the part drawing, reuses another game's scene types, or keeps a private
helper another game would copy instead of lifting it to VisualCore.

## Exit gates

Host tests of the scene compiler and any lifted helper; the same tests on iOS 27.2 and 26.5 with equal digests; the
stills test on both simulators; the CI command locally; the API baseline (if VisualCore changes); the reference
regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresScene.swift` — snapshot, parts, detail
  table.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresSceneCompiler.swift` — the compiler and its
  cache.
- `Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Experience/ColorAlchemySpiresGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresStillTests.swift` — stills.
- `Packages/VisualCore/Sources/VisualCoreScenes/SceneMeshText.swift` (the two error summaries and
  `MeshReport.firstLine`), `MeshBounds.sphere(enclosing:)` in `MeshBounds.swift` and `Mesh.laidFlat()` in
  `MeshPlacement.swift`, with tests in `VisualCoreScenesTests` and the API baseline (clarification 5); one-line
  forwards in the four earlier scene compilers.
- Edits: `Package.swift` (the new targets).

## Assumptions

- One cell is one world unit; a 6 × 6 board then spans 6 world units, and three disc slots stay below 1 world unit of
  height.
- The shared Lambert mesh drawing is enough to prove geometry; glass, hue colour and glow are R03-G05-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
