# Feature Specification: R03-G10-04 — Standing Wave Garden: procedural geometry scene compiler

**Feature Branch**: `r03-g10-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G10-04 (migration ledger, game feature of experience R03-G10) · FR-R03G1004-###,
SC-R03G1004-###, T-R03G1004-###

**Input**: the archived R03-G10-04 `/speckit-specify` prompt with the canonical overrides of the invocation. Feature
contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context ownership." Hero art:
rippling 3D membrane meshes and glowing resonant crest lines; analytic oscillators, Fourier curve meshes, interference
heightfields and emissive colour. Math basis of this game (R03-G10-01, committed): a garden of `width` cells
(positions 0 … width) split by 1 … 4 walls into beds; bed b runs from boundary a to boundary e (the boundaries are 0,
the wall positions and the width; length L = e − a ≥ 2) with a mode m (1 … 6) and an amplitude A (1 … 4); a seed at
position X standing on a wall has height 0, otherwise it lies in the bed with a < X < e and has height
A · S[q mod 48] with q = round-half-away-from-zero(24 · m · (X − a) ÷ L) and S the pinned 48-entry sine table
(scale 16: 0, 2, 4, 6, 8, 10, 11, 13, 14, 15, 15, 16, 16, 16, 15, …, then the same negated); a seed fails when its
height lies outside its socket lo … hi; a thorn on a seed fails when the seed's rise min(0, h) … max(0, h) meets its
band lo … hi. `StandingWaveGardenField.readout` (beds, places, heights, sweeps) and `judge` give the exact truth.

**Source provenance**: the archived specify prompt of R03-G10-04 (`python3 scripts/planning_index.py prompt --feature
R03-G10-04 --stage specify`); R03-G10-01 (`StandingWaveGardenLevel`, `GardenSetting`, `StandingWaveGardenField`,
`StandingWaveGardenPuzzle`), R03-G10-02 (solver, replay), R03-G10-03 (compiler and the stored 100-level curriculum,
`StandingWaveGardenCurriculum`, digest `1f954616…`), all recorded pass; the scene compilers of Polar Waveglass
(R03-G09-04) and Harmonic Archipelago (R03-G04-04, whose membranes are the shared `Mesh.strip`) as the pattern; the
shared geometry of VisualCoreScenes (R03-F04 geometry, R03-F06 batching) and the shared drawing of
VisualCoreRendering.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G10 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G10. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn
  through the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature
  draws its meshes with the shared Lambert part drawing only, to prove the geometry. Emissive crest lines, the
  interference heightfield and animation (the visual signature) belong to R03-G10-05 and later.
- **Device-only items:** frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only items:** none.

## Clarifications

### Session 2026-12-25

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:
- `Mesh.strip(path:width:thickness:up:sides:caps:)` (MeshShapes+Strip.swift) sweeps an elliptical section along a
  path with its wide side perpendicular to `up`; m distinct points and n sides give m (n + 1) + 2 (n + 1) vertices
  with caps, closed; it refuses fewer than 2 distinct points or a tangent parallel to `up`. Harmonic Archipelago's
  membranes already use it (width 0.30, thickness 0.05, up +y).
- `Mesh.capsule(from:to:radius:segments:minimumLength:)` (MeshPlacement.swift) returns a sphere at the midpoint when
  the segment is shorter than `minimumLength`; it does not lengthen. Polar Waveglass lengthens its gate posts about
  their middle itself (`max(half, postMinimumHalf)`, PolarWaveglassSceneCompiler.swift), so a minimum-length post is a
  lift candidate for the plan's copy check.
- `Mesh.sphere(centre:radius:segments:)` has 4s² + 1 vertices (two poles, 2s − 1 rings of 2s + 1);
  `Mesh.bevelledBox(size:radius:segments:)` is closed after the weld by position; `SceneMeshBuild.closed` builds and
  validates a part with closure required;
  `SceneRowPlan.firstFitting` steps down detail rows and throws past the last row. The "Wave mathematics" budgets are
  (instances, draw calls, vertices) tier 0: 4,096, 48, 262,144; tier 1: 2,457, 48, 157,286; tier 2: 1,433, 48,
  91,750; tier 3: 819, 48, 52,428.
- `StandingWaveGardenField.readout` (beds, places, heights, sweeps), `judge` (a `GardenJudgement` with
  `canonicalText`) and `StandingWaveGardenPuzzle(level:).isBoard(_:)` are public. The curriculum: widths 12 … 96,
  1 … 4 walls, 1 … 8 seeds, 0 … 3 thorns, amplitude ≤ 4, at most 8 allowed positions per wall; target heights reach
  ±64.

- Q: Where does the garden sit in world space, and at what scale? → A: one cell is 1/8 world unit and one height unit
  1/32 world unit for every level (width 96 is 12; height ±64 is ±2). Position X at height h is the world point
  (X ÷ 8, h ÷ 32, 0): the garden runs along +x from the origin, heights along +y with the ground line at y = 0, the
  membranes' width along z. Rejected: a scale fitted to each level (equal heights would differ between levels); one
  scale for both axes (a width-96 garden would flatten every wave).
- Q: Which meshes make the frame, the membranes, the walls, the seeds, the sockets and the thorns? → A:
  - **Frame:** two end posts, bevelled boxes 0.08 × 4.20 × 0.08 (bevel 0.02) centred at (0, 0, 0) and (width ÷ 8, 0,
    0); a ground line, a capsule of radius 0.01 from (0, 0, −0.30) to (width ÷ 8, 0, −0.30); and per allowed position
    p of every adjustable wall a mark, a sphere of radius 0.03 at (p ÷ 8, −2.20, 0).
  - **Membrane** of bed b (bounds a … e): `Mesh.strip` through the world points of the positions a, a + 1, …, e at
    their rule heights (0 at both bounds), width 0.40, thickness 0.04, up +y, the row's strip sides and caps; and
    `mode` mode marks in a column under the bed's middle ((a + e) ÷ 16) from y = −2.35 down, spacing 0.10: spheres of
    radius 0.035 when the mode may change, bevelled cubes 0.06 (bevel 0.015) when fixed.
  - **Wall** w at position p: a post from (p ÷ 8, −2.10, 0) to (p ÷ 8, 2.10, 0): a capsule of radius 0.04 when it may
    move, a bevelled box 0.08 × 4.20 × 0.08 (bevel 0.02, a lock) when fixed.
  - **Seeds:** per seed a bead, a sphere of radius 0.05 at (X ÷ 8, h ÷ 32, 0.30), and when h ≠ 0 a rise, a capsule of
    radius 0.015 from (X ÷ 8, 0, 0.30) to the bead's centre.
  - **Sockets:** per seed a post, a capsule of radius 0.03 at z = −0.30 on the seed's column between heights lo and
    hi scaled, lengthened about its middle to at least 0.08 (counterexample 2).
  - **Thorns:** per thorn t a band, a bevelled box 0.12 × max((hi − lo) ÷ 32, 0.06) × 0.06 (bevel 0.01) centred on
    its seed's column at height (lo + hi) ÷ 64 and z = 0.30 + 0.001 · t, so two thorns of one seed never share a
    position.
  Shapes merged into one part never share a position. Rejected: the smooth sine between or at cells (counterexample
  1); a seed drawn as a bead alone (counterexample 3); posts and bands of their exact length when shorter than the
  minimum (counterexample 2); colour for fixed or adjustable dials.
- Q: What detail does each tier use, and does the largest scene fit? → A:
  - **Detail rows** (strip sides, sphere segments, capsule segments, bevel segments): tier 0: 12, 6, 4, 3; tier 1:
    10, 5, 3, 2; tier 2: 8, 4, 3, 2; tier 3: 6, 3, 2, 1.
  - **Estimate** for the largest level the rules allow (width 96, 4 adjustable walls of 8 allowed positions, 5 beds
    at mode 6, three of them adjustable, inside the 1,000,000-setting cap; 12 seeds, 12 thorns) at tier 0: about
    5,400 (wall marks) + 5,100 (mode marks) + 3,100 (seeds) + 2,400 (thorns) + 1,500 (membranes) + 1,100 (sockets) +
    900 (end posts, ground line, walls) ≈ 19,500
    vertices, below tier 3's 52,428. The planning probe measures the curriculum's largest scene; the step-down exists
    for safety and is tested with a reduced budget.
- Q: What exactly is recorded, and what is the digest? → A: the frame: width; per bed: bed, left, right, mode,
  amplitude and whether the mode may change; per wall: wall, position and whether it may move; per seed: seed,
  position, place text (`bed<b>` or `wall<i>`), height, lo, hi and inSocket (lo ≤ height ≤ hi); per thorn: thorn,
  seed, lo, hi, swept low, swept high and snagged (the sweep meets lo … hi); the scene's judgement text. The digest is
  SHA-256 over the header "swg-scene 1\n<tier> <detail row>\n", per part "<kind> <index> <mesh digest>
  <records>\n" (the seed records with the seeds part, the thorn records with the thorns part) and a final
  "judgement <text>\n". Rejected: digesting floats of the records (they are integers).
- Q: Where do the pieces live, and how are stills captured? → A:
  - A new pure target `StandingWaveGardenScene` (host-testable; it depends on StandingWaveGardenCore,
    VisualCoreScenes and VisualCoreMath) holds the snapshot, detail table, compiler and level cache.
  - A new iOS target `StandingWaveGardenExperience` holds the drawing on the shared `PartMeshDrawing`, with test
    targets `StandingWaveGardenSceneTests` (host and simulators) and `StandingWaveGardenExperienceTests` (simulators).
  - Stills: swg-001, swg-021, swg-041, swg-061 and swg-081 at their target settings, tier 0, drawn off screen at
    256 × 256 with `SphereFraming.authoredCamera` of the scene's bounding sphere. The test prints
    `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed under
    `docs/apps/standing-wave-garden/stills/<runtime>/`. Coverage uses the shared `ProjectedCoverage`. Colour roles
    (linear RGBA, shared Lambert `MeshRenderer`, clear black): frame (0.70, 0.78, 0.92, 1), membranes (0.55, 0.85,
    0.95, 1), walls (0.85, 0.85, 1.00, 1), seeds (1.00, 0.95, 0.80, 1), sockets (0.55, 0.95, 0.70, 1), thorns (0.95,
    0.55, 0.55, 1).
  - The minimum-length post (Polar Waveglass's gates and shards, this garden's sockets) is a candidate for
    VisualCore; the plan's copy check decides whether it is lifted and adopted by Polar Waveglass byte-identically.
- Not applicable here: camera and gesture timing (R03-G10-06), shading, emissive crest lines and the interference
  heightfield (R03-G10-05), versioned persistence (R03-G10-07), the level catalog (R03-G10-03, stored). D3 resource
  caps: the tier budgets above; device measurement waits for ImplementationLock-100.

## Product meaning

The player looks at a long garden from slightly above. Each bed between two walls is a glowing membrane: a ribbon
whose height at every cell is exactly the height the rules give a seed there, so moving a wall or changing a bed's
mode visibly reshapes the standing wave. Seeds are beads on their columns, each risen from the ground line to its
height; sockets are posts on the seed's column spanning the socket window; thorns are bands on the seed's column that
the rise must not touch. Walls are posts at their positions, with marks at every position the wall may take. This
feature turns the game's exact truth (level and setting) into the meshes that show it and records with every bed its
bounds and mode, with every seed its place and height and whether it lies in its socket, and with every thorn the
seed's rise and whether it is snagged, so what the player sees always matches what the judge decides. The meshes are
made in code from the level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well
formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any curriculum level at any board setting, the compiler produces one scene: the frame, one membrane per bed, one
part per wall, the seeds, the sockets and the thorns (when the level has thorns).

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier and check
the part, seed, socket and thorn counts against the level and its readout.

**Acceptance Scenarios**:

1. **Given** a level of W walls (so W + 1 beds), N seeds and T thorns, **When** it is compiled, **Then** the scene
   holds 1 frame part, W + 1 membrane parts in bed order, W wall parts in wall order, 1 seeds part holding N seed
   columns, 1 sockets part holding N socket posts and 1 thorns part holding T bands when T > 0 (none when T = 0),
   each tagged with its kind and index, in that order.
2. **Given** a setting, **When** compiled, **Then** the bed records equal `readout(level, setting).beds` (left, right,
   mode, amplitude), the seed records equal its places and heights, and every seed bead sits exactly at its seed's
   position and height.
3. **Given** one dial step (one wall moved or one bed's mode changed), **When** the scene is compiled again, **Then**
   only the membranes of the beds whose bounds or mode changed, the moved wall's part, the seeds part and the seed and
   thorn records may differ; the frame, the sockets, the thorns and every other membrane and wall part are equal.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Wave mathematics"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, seeds, sockets and thorns, and its membranes pass through the same cell points.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a cell point, a seed, a socket, a thorn or a wall mark.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** a socket one height wide (lo = hi; 3 curriculum sockets, for example swg-015's seed 0 at 13 … 13) or a
   thorn one height wide (2 curriculum thorns, for example swg-062's thorn 0 at −28 … −28), and a seed of height 0 (a
   seed on a wall, or a node of its bed), **When** compiled, **Then** the post and the band are closed solids of a
   fixed minimum visible length, the seed is a bead with no zero-length rise, and every part is closed.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded bed, place, height, sweep and the
judgement equal the field's.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a setting s, **When** compiled, **Then** each bed record (bed, left, right, mode, amplitude, whether the
   mode may change) equals the readout and level, each wall record (wall, position, whether it may move) equals the
   setting and level, each seed record (seed, position, place, height, lo, hi, inSocket) holds exactly when lo ≤
   height ≤ hi, each thorn record (thorn, seed, lo, hi, swept low, swept high, snagged) is snagged exactly when the
   sweep meets lo … hi, and the scene's judgement text equals `judge(level, s).canonicalText`.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames.

**Independent Test**: draw 5 curriculum levels (one per band: swg-001, swg-021, swg-041, swg-061, swg-081) at their
target settings, tier 0, off screen at a fixed size; save each frame as a PNG with its SHA-256; check coverage with
the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- The smallest curriculum level (swg-001: width 19, 1 wall, 2 beds, 1 seed, no thorn): frame, 2 membranes, 1 wall,
  seeds, sockets: 6 parts.
- The largest level the rules allow (4 walls, 5 beds, 12 seeds, 12 thorns, width 96): 1 + 5 + 4 + 1 + 1 + 1 = 13
  parts, within the family's 48 draw calls. The largest curriculum levels have 4 walls and 8 seeds (swg-100: width
  86, no thorn: 12 parts); the widest is swg-084 (width 96); 76 curriculum levels have no thorn.
- A seed on a wall (height 0 whatever the modes; 3 at the curriculum's targets, for example swg-064's seed 0 on
  wall 0 at position 10) or at a node of its bed: its rise is empty, so only its bead is drawn, on the ground line.
- A seed below the ground line (negative height; 133 seed readings at the curriculum's targets): its rise runs
  downward from 0 to h, and a thorn below the ground line can snag it.
- A socket or thorn one height wide (lo = hi): the post or band has a fixed minimum visible length centred on that
  height; its record keeps lo = hi.
- Socket windows and thorn bands may lie anywhere in −64 … 64 whatever the membrane does; posts and bands are drawn at
  their own heights.
- A fixed dial (a wall with one allowed position, a bed with one allowed mode) is shown locked by shape, never by
  colour alone.
- A `certifiedImpossible` level (negative fixture, not in the curriculum): the scene compiles; the judgement record is
  `impossible` and the bed, seed and thorn records still equal the readout (the garden is physical).
- A setting that is not a board of the level (`StandingWaveGardenPuzzle.isBoard` false: wrong count of entries, a wall
  position or mode outside its allowed list): refused as `.setting` (the picture never shows a state the play could
  not hold).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1004-001**: The compiler MUST be a pure function of (level, setting, tier) returning a scene snapshot: the
  parts in order (frame, membranes in bed order, walls in wall order, seeds, sockets, thorns when present), each with
  kind, index, mesh and colour role, plus the bed, wall, seed and thorn records, the judgement text, the tier, the
  detail row used, the bounding sphere and a digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G1004-002**: World positions MUST use one fixed scale from cells and height units to world units for every
  level, so equal widths and heights look equal in every level: one cell is 1/8 world unit and one height unit 1/32
  world unit; position X at height h is the world point (X ÷ 8, h ÷ 32, 0), the ground line at y = 0, the membranes'
  width along z (Clarifications).
- **FR-R03G1004-003**: The frame MUST be one closed part depending on the level only: the two end posts at positions 0
  and width, the ground line, and one mark below it (a sphere at (p ÷ 8, −2.20, 0)) at every allowed position p of
  every adjustable wall, so where each wall may go is visible on every setting.
- **FR-R03G1004-004**: Each bed MUST become one closed membrane part: a strip through the bed's cell points (x, height)
  for every integer position a … e, with the exact height the rules give a seed at that position (0 at both walls),
  straight between neighbouring cells, so every seed bead lies on its membrane and no membrane shows a height the
  rules do not give at a cell; the bed's mode MUST also be shown by a count of mode marks, adjustable or fixed by
  shape.
- **FR-R03G1004-005**: Each wall MUST become one closed part at its position, adjustable or fixed by shape, never by
  colour alone.
- **FR-R03G1004-006**: Seeds MUST become one closed seeds part: per seed a bead at its position and height and, when
  the height is not 0, a rise from the ground line to the bead covering exactly min(0, h) … max(0, h); the part MUST
  record per seed its place, height and whether it lies in its socket.
- **FR-R03G1004-007**: Sockets MUST become one closed sockets part (one post per seed on its column from lo to hi, with
  a fixed minimum visible length), and thorns one closed thorns part (absent when the level has no thorn: one band per
  thorn on its seed's column from lo to hi, with the same minimum), recording per thorn the seed's sweep and whether
  it meets the band.
- **FR-R03G1004-008**: Each tier 0 … 3 MUST have a detail row (strip sides, sphere and capsule segments, bevel
  segments) and the scene MUST fit that tier's "Wave mathematics" budget as planned by the shared batch planner. When
  it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if the last
  row does not fit. Cell points, seeds, sockets, thorns, wall marks and parts are never dropped.
- **FR-R03G1004-009**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G1004-010**: Meshes that depend only on the level and detail row (frame, sockets, thorns) MUST be built once
  and reused; a membrane part MUST be built once per (row, bed, left, right, mode) and a wall part once per (row, wall,
  position), so a setting change builds only the parts of keys not seen before plus the seeds part, and the records
  MUST be read from the field per snapshot.
- **FR-R03G1004-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, and a closing judgement line, and MUST be equal on the host, iOS 27.2
  and iOS 26.5. Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context
  that made them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a failure
  MUST be reported with its reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills'
  coverage reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G1004-012**: Invalid inputs (a tier outside 0 … 3; a setting that is not a board) MUST be refused with a
  typed error carrying the reason code `r3-g10.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `StandingWaveGardenLevel` | valid: width 8 … 96; 1 … 4 walls; walls + 1 beds; 1 … 12 seeds; 0 … 12 thorns |
| `setting` | `GardenSetting` | one position per wall and one mode per bed, a board of the level (`isBoard`) |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (frame, membrane, wall, seeds, sockets, thorns), index, mesh, colour role and its records.
- **Scene snapshot**: the parts in order, the bed, wall, seed and thorn records, the judgement text, the tier, the
  detail row, the bounding sphere and the digest.
- **Detail table**: per tier, the strip sides and the segment counts of the shared builders (Clarifications).
- **Level mesh cache**: the meshes that depend on the level and detail row only, keyed by level fingerprint and row,
  the membrane parts keyed by (row, bed, bounds, mode) and the wall parts by (row, wall, position).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1004-001**: 100 % of the 100 curriculum levels compile at their start and target settings on tiers 0 … 3
  (800 scenes) with the right part, seed, socket and thorn counts.
- **SC-R03G1004-002**: 100 % of those scenes fit their tier's budget, and for every level the tier-3 scene has
  strictly fewer vertices than the tier-0 scene.
- **SC-R03G1004-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G1004-004**: 100 % of recorded beds, places, heights, sweeps, socket and thorn states and judgements equal
  the field at the start and target settings of all 100 levels; every membrane cell point lies at its exact height and
  every seed bead's centre at its seed's position and height within 1e-9 world units.
- **SC-R03G1004-005**: 5 pinned scene digests (swg-001, swg-021, swg-041, swg-061, swg-081 at their target settings,
  tier 0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's witness gives one scene
  digest per move, equal on a second compile.
- **SC-R03G1004-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G1004-007**: At least 5 invalid inputs are refused with `r3-g10.scene`; 0 changes to the play fingerprint.
- **SC-R03G1004-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of moves gives a sequence of settings; each scene is recompiled from them, so a replay shows the
  same scenes (digest per move).
- **Invalid action**: a wall moved past the end of its allowed list, a mode outside the allowed list, a fixed dial
  turned and moves past the budget are refused by the rule kernel (R03-G10-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G10-06 makes touchable.
- **Limits**: at most 4 walls, 5 beds, 12 seeds and 12 thorns; at most 13 parts, so 13 draw calls, within the family's
  48; at most 101 cell points over all membrane strips (width 96 and 5 beds, each bed's two bounds included).
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 262,144 vertices, at 64 bytes per CPU vertex at
  most 16.8 MB); the largest curriculum scene is expected far below it. The cache holds one set of level meshes per
  detail row and at most 256 membrane and wall parts per row, the oldest dropped first. GPU copies are released on a
  memory warning (FR-011).
- **Accessibility**: adjustable and fixed dials, seeds, sockets and thorns are told apart by shape, count and place,
  never by colour alone; seeds in their sockets and snagged thorns are recorded here and shown by R03-G10-05 with a
  colour-free cue; this feature has no controls or text; Reduce Motion is honoured by R03-G10-05 and R03-G10-07, since
  this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A membrane drawn as the smooth sine A · 16 · sin(180° · m · (X − a) ÷ L) instead of the table would show seeds in
   the wrong place: at swg-002's target, seed 0 (position 12, in bed 4 … 13 of mode 1 and amplitude 2) has the exact
   height 12 (q = 21, S[21] = 6) and lies in its socket 12 … 14, but the smooth curve gives about 10.94, outside it
   (40 such seed readings at the curriculum's targets). Every membrane cell point uses the rules' height.
2. A socket one height wide (swg-015's seed 0 at 13 … 13; 3 such sockets and 2 such thorns, for example swg-062's
   thorn 0 at −28 … −28) drawn from lo to hi would be a post of length 0, a degenerate mesh the validation refuses and
   a player cannot see. Every post and band has a fixed minimum visible length while its record keeps the exact window.
3. A seed drawn only as a bead at its height would hide a snag: at swg-098's start, seed 4 (position 75) has height 30,
   above thorn 0's band 19 … 26, yet its rise 0 … 30 meets the band, so the thorn is snagged. Every seed with a nonzero
   height is drawn with its rise from the ground line, and a thorn is snagged exactly when that rise meets its band.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a bed, place or height
record that differs from `readout`; a thorn record that differs from the readout's sweep; a judgement text that
differs from `judge`; a membrane cell point off its exact height; a seed bead off its seed's height; a membrane that is
not 0 at its walls; a setting that is not a board; a scene above its tier's budget; a mesh with boundary edges; a scene
digest that differs between platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared strip, sphere,
capsule (with its minimum length), box, merge, validation, bounds and batch-planning functions and the shared scene
helpers (`SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`, `ProjectedCoverage`, `PartMeshDrawing`), not copy them. It
is also rejected if it adds a private copy of the coverage mask or of the part drawing, reuses another game's scene
types, or keeps a private helper another game would copy instead of lifting it to VisualCore: the span widened about
its middle is lifted as `MinimumSpan.widened` and the sphere-or-locked-cube dial mark as `Mesh.dialMark`, both
adopted by Polar Waveglass bit-identically, and the bed's cell heights come from the Core's new
`StandingWaveGardenField.profile`, not a copy of the height rule (plan research D0, D1).

## Exit gates

Host tests of the scene compiler, of `MinimumSpan` and `Mesh.dialMark` and of the Core's `profile`; Polar Waveglass's
tests unchanged with its package manifest refreshed; the same scene tests on iOS 27.2 and 26.5 with equal digests;
the stills test on both simulators; the CI command locally; the API baseline (VisualCore changes); the reference
regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/StandingWaveGarden/Scene/StandingWaveGardenScene.swift` — snapshot, parts, records,
  detail table.
- `Packages/ExperiencesRound03/StandingWaveGarden/Scene/StandingWaveGardenSceneCompiler.swift` — the compiler and its
  cache.
- `Packages/ExperiencesRound03/StandingWaveGarden/SceneTests/StandingWaveGardenSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/StandingWaveGarden/SceneTests/StandingWaveGardenSceneProbeTests.swift` — the planning
  probe.
- `Packages/ExperiencesRound03/StandingWaveGarden/Experience/StandingWaveGardenGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/StandingWaveGarden/ExperienceTests/StandingWaveGardenStillTests.swift` — stills.
- `Packages/VisualCore/Sources/VisualCoreScenes/MinimumSpan.swift` and `MeshPlacement+DialMark.swift` — the shared
  span and dial mark (plan research D0), with `Packages/VisualCore/Tests/VisualCoreScenesTests/MinimumSpanTests.swift`
  and `MeshDialMarkTests.swift`.
- Edits: `Packages/ExperiencesRound03/Package.swift` (the new targets `StandingWaveGardenScene`,
  `StandingWaveGardenExperience` and their test targets); `StandingWaveGardenField.swift` (`profile`) with a test in
  `StandingWaveGardenFieldTests.swift`; `PolarWaveglassSceneCompiler.swift` (adopts the two shared helpers);
  `docs/api/visualcore-public-api.txt`; `docs/apps/polar-waveglass/package-manifest.json`. The CI filter of
  round-three group c already matches `StandingWaveGarden` and `PolarWaveglass`.

## Assumptions

- The garden with its walls fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the
  scene's bounding sphere; a wide garden (up to 96 cells) is framed whole.
- The shared Lambert part drawing is enough to prove geometry; emissive crest lines and the interference heightfield
  are R03-G10-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
- The curriculum facts above were computed from the stored curriculum with the rules of R03-G10-01 and are re-checked
  by the planning probe.
