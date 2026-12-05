# Feature Specification: R03-G06-04 — Gradient Locksmith: procedural geometry scene compiler

**Feature Branch**: `r03-g06-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G06-04 (migration ledger, game feature of experience R03-G06) · FR-R03G0604-###,
SC-R03G0604-###, T-R03G0604-###

**Input**: the archived R03-G06-04 `/speckit-specify` prompt (round3.md line 6731) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: iridescent concentric tori and saturated light rings; GLSL hue transforms, procedural glass
polygons, spline light tubes and glow. Math basis: a discrete hue h in Z_12, the edge transfer h_next = (h + δ) mod 12
and a secondary glyph code.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G06 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G06. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer.** Geometry is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters
  of VisualCoreRendering. Iridescence, hue colour, glass, light rings, glow and animation (the visual signature) belong
  to R03-G06-05; this feature draws its meshes with the shared Lambert mesh drawing only, to prove the geometry.
- **Device-only items:** frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G06-02 (pass 2026-12-05): `GradientLocksmithSolver` (fewest-turn witness, uniqueness certificate over the
    free-wheel space) and `GradientLocksmithReplay` (digest, verify, the shared `PuzzleReplay` loop).
  - R03-G06-03 (pass 2026-12-05): the 100-level curriculum (gl-001 … gl-100, five bands of 20), a bundled resource
    with a pinned digest; each entry has a level, its target offsets and its witness turns.
  - Earlier: R03-G06-01 `GradientLocksmithLevel` (a lock of 2 … 6 concentric wheels of 3 … 12 sectors; wheel 0 the
    fixed core; each wheel fixed, free or geared on a driver nearer the core with sign ±1; 1 … 60 pins on the seams,
    each demanding outer = inner + δ, δ 1 … 11), `GradientLocksmithLock` (`shown`, `turned`, `judge`) and
    `GradientLocksmithPlay` (turn, undo, redo, restart, commit).
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`Mesh.revolution`, `extrusion`,
  `tube`, `Mesh.sphere`, `Mesh.merged`, `Mesh.laidFlat`, `MeshValidation`, `Mesh.digest`,
  `MeshBounds.sphere(enclosing:)`, `MeshError.summary`, `MeshReport.firstLine`, `SphereFraming`); R03-F06
  `BatchPlanner` and the Round 3 `FamilyBudget` table (family "Chromatic logic", tiers 0 … 3); the shared
  `ProjectedCoverage` (VisualCoreScenes) and `PartMeshDrawing` (VisualCoreRendering); the scene and still patterns of
  Color Alchemy Spires (R03-G05-04).
- **Reuse rule (owner ruling 2026-12-03: maximal logic in VisualCore):** any helper that a second game would copy goes
  to VisualCore with tests and an API baseline update; a helper that only this game needs stays in the game.

## Clarifications

### Session 2026-12-05

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:
- `Mesh.extrusion(outline:depth:caps:budget:)` extrudes a closed XY outline along z (−depth/2 … +depth/2),
  caps by ear clipping (so a concave outline such as an annular wedge is allowed), `4n + 2n` vertices for n points.
- `Mesh.tube(path:radius:sides:caps:closed:budget:)` needs 2 distinct points; an open capped tube is closed.
- `Mesh.revolution(profile:segments:budget:)` turns a (radius, height) profile about +y; points on the axis
  become poles. `Mesh.sphere(centre:radius:segments:budget:)` is closed; `Mesh.merged(_:budget:)` concatenates.
- `Mesh.laidFlat()` maps (x, y, z) → (x, z, −y); `MeshBounds.sphere(enclosing:)` gives the bounding sphere.
- The "Chromatic logic" budgets are (instances, draw calls, vertices) tier 0: 2,048, 64, 196,608; tier 1: 1,228,
  64, 117,964; tier 2: 716, 64, 68,812; tier 3: 409, 64, 39,321.
- `GradientLocksmithLock.shown(level, offsets:, wheel:, spoke:)` is `hues[w][(p − r_w) mod S]`;
  `judge(level, offsets:)` gives per pin a `LockPinState` (pin, inner, outer, holds); `GradientLocksmithPuzzle(level:)
  .isBoard(_:)` is true only for offsets of the right count, each 0 … S − 1, reachable from the free wheels.
- A pin's `seam` s lies between wheel s and wheel s + 1 (0 … W − 2). The curriculum's largest lock is gl-082
  (6 wheels × 12 sectors) and no curriculum level has more than 10 pins.

- Q: Where do the rings sit in world space? → A: y up, the lock on y = 0 centred on the origin. Wheel w (0 = core)
  spans radii a_w = 0.50 + 0.60 w … a_w + 0.50, so neighbouring rings leave a 0.10 seam whose centre is at
  1.05 + 0.60 s for seam s; the outermost possible ring ends at 4.00. Spoke p of S points at angle θ = 2π p ÷ S
  clockwise from north (−z): world x = r sin θ, z = −r cos θ. Rejected: radii scaled to the wheel count (equal wheels
  would differ between levels); rings touching (the seams that hold the pins would vanish).
- Q: Which meshes make a wheel, and how does it show its kind? → A:
  - **Block:** for sector j at offset r_w, the annular wedge centred on spoke (j + r_w) mod S spanning 0.90 of the
    sector angle (a gap of 0.10 of it), outline = n + 1 outer-arc points then n + 1 inner-arc points reversed for the
    row's n arc steps, extruded to the kind's height and laid flat, bottom at y = 0.
  - **Heights:** fixed 0.10; geared 0.14; free 0.18.
  - **Handle (free wheels):** a sphere of radius 0.10 on sector 0's block, centred at the block's mid radius and
    y = 0.28, so it turns with the wheel.
  - **Tooth (geared wheels):** one per sector on the block's top at its outer edge: the wedge from radius a_w + 0.38
    to a_w + 0.48 spanning 0.30 of the sector angle, 0.06 high (y 0.14 … 0.20), merged into the wheel part.
  Rejected: colour alone for the kind (counterexample 2); teeth protruding into the seam (they would touch the pegs
  and the next ring); a torus per wheel (no block per sector, so a turn would not show).
- Q: What does a belt look like, and where are the pins? → A:
  - **Belt:** for the k-th geared wheel in wheel order (k = 0 … 3), two capped straight tubes of radius 0.035 at the
    fixed angle π ÷ 4 + k π ÷ 2 from the driver's mid radius to the geared wheel's mid radius, offset ±0.08 across
    that angle. Sign +1: both bars at y = 0.48 (parallel). Sign −1: the bars run from +0.08 to −0.08 and from −0.08 to
    +0.08, one at y = 0.48 and one at y = 0.60, so they cross in the top view without touching. Every ring, tooth,
    handle and peg ends at or below y = 0.38 (the handle's top); the hub rises to y = 0.60 but stays within 0.30 of
    the axis, while every belt runs at least 0.75 − 0.035 from it, so a belt never touches another part.
  - **Peg:** the revolution of (0, 0) → (0.04, 0) → (0.04, 0.26) → (0.07, 0.28) → (0.07, 0.34) → (0, 0.36) at the
    seam's centre radius and the pin's spoke angle: a stem of radius 0.04 in the 0.10 seam (0.01 clear of each ring)
    and a head above the rings. Two pegs at neighbouring spokes of 12 on seam 0 are 0.54 apart, more than one head.
  - **Hub:** a sphere of radius 0.30 at (0, 0.30, 0), inside the core's inner radius.
  Rejected: arched belts through the rings (counterexample 3); one bar per belt (the sign would not show); a peg per
  part (60 draw calls on the largest lock).
- Q: What detail does each tier use, and does it fit? → A: detail rows (arc steps per block edge, tube sides,
  revolution segments, sphere segments): tier 0: 8, 12, 12, 8; tier 1: 6, 10, 10, 6; tier 2: 4, 8, 8, 5; tier 3: 2, 6,
  6, 4. Tooth outlines (one step) are never reduced. Estimate for the largest lock (72 blocks, 48 teeth, 2 handles,
  4 belts, 60 pegs) at tier 0: about 16,000 vertices, below tier 3's 39,321, so the step-down exists for safety and
  is tested with a reduced budget. Rejected: a fixed share of vertices per tier (the tooth prisms are never reduced).
- Q: Where do the pieces live, how are stills captured, and which helpers move to VisualCore? → A:
  - A new pure target `GradientLocksmithScene` (host-testable; it depends on GradientLocksmithCore, VisualCoreScenes
    and VisualCoreMath) holds the snapshot, detail table, compiler and level cache.
  - A new iOS target `GradientLocksmithExperience` holds the drawing on the shared `PartMeshDrawing`, with test
    targets `GradientLocksmithSceneTests` (host and simulators) and `GradientLocksmithExperienceTests` (simulators).
  - Stills: gl-001, gl-021, gl-041, gl-061 and gl-081 at their start offsets, tier 0, drawn off screen at 256 × 256
    with `SphereFraming.authoredCamera` of the scene's bounding sphere. The test prints
    `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed under
    `docs/apps/gradient-locksmith/stills/<runtime>/`. Coverage uses the shared `ProjectedCoverage`. Colour roles
    (linear RGBA, shared Lambert `MeshRenderer`, clear black): wheel (0.80, 0.86, 1.00, 1), belt (1.00, 0.85, 0.45, 1),
    pins (1.00, 1.00, 1.00, 1), hub (0.70, 0.80, 0.95, 1); the per-spoke hues are recorded for R03-G06-05 to shade.
  - The digest header is "gl-scene 1\n<tier> <detail row>\n".
  - The annular wedge outline is a candidate for VisualCore (a ring of blocks is generic); the plan decides with the
    round-three copy check, and any helper a second game would copy moves with tests and an API baseline update.

## Product meaning

The player looks down on a round lock. Its wheels are concentric rings, the core in the middle; each ring is cut into
one glass block per sector, and each block shows the hue of the sector that faces it, so turning a wheel turns its
ring of blocks. What a wheel can do is visible without colour: a fixed wheel is a low, flat ring; a free wheel is
taller and carries a handle; a geared wheel carries teeth on its rim and a belt to its driver, straight when it turns
with the driver and crossed when it turns against it. Pins sit in the seams between rings, one peg at each pinned
place. This feature turns the game's exact truth (level and offsets) into the meshes that show it, and records with
every block the hue the lock shows there and with every pin whether it holds, so what the player sees always matches
what the judge decides. The meshes are made in code from the level's numbers, stay inside a fixed vertex budget on
every quality tier, are closed and well formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any curriculum level at any valid offsets, the compiler produces one scene: one part per wheel, one part per
geared wheel's belt, one part holding the pins and one hub part.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target offsets on every tier and check the
part counts, block counts, handles, teeth, belts and pins against the level.

**Acceptance Scenarios**:

1. **Given** a level of W wheels (G of them geared) and P pins, **When** it is compiled, **Then** the scene holds W
   wheel parts (core outward), G belt parts (wheel order), 1 pin part and 1 hub part, each tagged with its kind and
   index, in that order.
2. **Given** a wheel of S sectors at offset r, **When** compiled, **Then** its part holds S blocks; the block of sector
   j stands at spoke (j + r) mod S, and the part records for every spoke p the hue `GradientLocksmithLock.shown`
   reports there.
3. **Given** a turn of one free wheel, **When** the scene is compiled again, **Then** only the parts of that wheel and
   of the wheels geared on it (along their chains) and the pin part's records differ; every other part is equal.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Chromatic logic"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 64 draw calls, 2,048 instances; tier 3: 39,321, 64, 409).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, blocks, teeth and pins.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a block, a tooth, a handle or a pin.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** the smallest (3 sectors) and largest (12 sectors) wheels of each kind, **When** compiled, **Then** each
   block is a closed annular wedge that does not touch its neighbours, and the wheel part is closed after merging.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, offsets, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded hue equals `shown` and every recorded pin
state equals `judge`.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** offsets o, **When** compiled, **Then** each wheel part's spoke hues equal `shown(level, offsets: o,
   wheel: w, spoke: p)` for every spoke, and the pin part records for each pin in level order whether it holds, equal
   to `judge(level, offsets: o)`.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames.

**Independent Test**: draw 5 curriculum levels (one per band) at their target offsets, tier 0, off screen at a fixed
size; save each frame as a PNG with its SHA-256; check coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- The smallest lock (2 wheels of 3 sectors, 1 pin): 2 wheel parts, no belt, 1 pin part, 1 hub: 4 parts.
- The largest lock (6 wheels of 12 sectors, 4 geared wheels, 60 pins): 6 + 4 + 1 + 1 = 12 parts, 72 blocks, 60 pegs.
- A geared wheel whose driver is not its inner neighbour (a chain over several rings): its belt bridges the rings in
  between above every part (y ≥ 0.445) and never touches them.
- A fixed wheel other than the core: drawn like the core, low and without handle or teeth; its offset is always 0.
- Two pins on one seam at neighbouring spokes: their pegs stay apart (each peg is narrower than half a sector at the
  seam's radius for 12 sectors).
- Offsets of the wrong count, an offset outside 0 … S − 1, a non-zero offset on a fixed wheel, or offsets that the
  gears cannot reach from the start (a geared wheel not at the offset its driver chain implies): refused as
  `.offsets` (the picture never shows a state the play could not hold).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0604-001**: The compiler MUST be a pure function of (level, offsets, tier) returning a scene snapshot: the
  parts in order (wheels core outward, belts in wheel order, the pins, the hub), each with kind, index, mesh and colour
  role, plus per wheel the hue shown at each spoke and per pin whether it holds, the tier, the detail row used, the
  bounding sphere and a digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G0604-002**: World positions MUST put the lock in the plane y = 0 centred on the origin, y up, one ring per
  wheel with fixed radii by wheel index (core innermost) independent of the level, and spoke p at a fixed angle
  2π p ÷ S clockwise from north (−z), so equal wheels look equal in every level: wheel w spans radii 0.50 + 0.60 w
  … 1.00 + 0.60 w (Clarifications).
- **FR-R03G0604-003**: Each wheel MUST become one closed part of S blocks, one per sector, each a closed annular wedge
  between the wheel's radii spanning 0.90 of its sector angle, placed at spoke (j + r_w) mod S for sector j at offset
  r_w, so a turn moves every block by whole spokes. Blocks MUST NOT touch one another.
- **FR-R03G0604-004**: A wheel's kind MUST be visible in its shape, never by colour alone: fixed wheels low with no
  handle (height 0.10); free wheels taller (0.18) with one sphere handle on sector 0 that turns with the wheel;
  geared wheels (0.14) with one tooth per sector on the top of the outer rim (shapes in Clarifications).
- **FR-R03G0604-005**: Each geared wheel MUST have one closed belt part between its driver's ring and its own ring that
  shows the sign: two parallel bars for +1 (turns with the driver) and two crossed bars at two heights for −1
  (against it), straight at a fixed angle per geared wheel and above every other part, so they never touch them.
- **FR-R03G0604-006**: The pins MUST become one closed part: one peg per pin in level order at its seam's centre
  radius (1.05 + 0.60 s) with its stem inside the seam and its head above the rings, at its spoke's angle,
  recording per pin its seam, spoke, δ and whether it holds.
- **FR-R03G0604-007**: Each tier 0 … 3 MUST have a detail row (arc steps per block edge, tube sides, revolution and
  sphere segments; tier 0 … 3: 8, 12, 12, 8 / 6, 10, 10, 6 / 4, 8, 8, 5 / 2, 6, 6, 4) and the scene MUST fit
  that tier's "Chromatic logic" budget as planned by the shared batch planner.
  When it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if row 3
  does not fit. Blocks, teeth, handles, belts and pegs are never dropped.
- **FR-R03G0604-008**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G0604-009**: Meshes that depend only on the level and detail row (hub, belts, pegs, each wheel's block ring
  at each offset) MUST be built once and reused; an offsets change MUST rebuild nothing that is already cached, and the
  pin and hue records MUST be read from the lock per snapshot.
- **FR-R03G0604-010**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row) and each
  part's kind, index, mesh digest and (for wheels) spoke hues and (for pins) pin states in order, and MUST be equal on
  the host, iOS 27.2 and iOS 26.5.
- **FR-R03G0604-011**: Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL
  context that made them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a
  failure MUST be reported with its reason with nothing partial drawn. The drawing MUST use the shared
  `PartMeshDrawing`, and the stills' coverage reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G0604-012**: Invalid inputs (a tier outside 0 … 3; offsets per the edge cases above) MUST be refused with a
  typed error carrying the reason code `r3-g06.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `GradientLocksmithLevel` | valid: 2 … 6 wheels, 3 … 12 sectors, 1 … 60 pins |
| `offsets` | `LockOffsets` | one per wheel, each 0 … S − 1, fixed wheels 0, geared wheels as their chain implies |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (wheel, belt, pins, hub), index, mesh, colour role; for a wheel its spoke hues, for the pins
  each pin's seam, spoke, δ and state.
- **Scene snapshot**: the parts in order, the tier, the detail row, the bounding sphere and the digest.
- **Detail table**: per tier, the arc steps, tube sides, revolution and sphere segments.
- **Level mesh cache**: the meshes that depend on the level only, keyed by level fingerprint and detail row; wheel
  rings also by offset.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0604-001**: 100 % of the 100 curriculum levels compile at their start and target offsets on tiers 0 … 3
  (800 scenes) with the right part, block, tooth, handle, belt and peg counts.
- **SC-R03G0604-002**: 100 % of those scenes fit their tier's budget, and for every level the tier-3 scene has
  strictly fewer vertices than the tier-0 scene.
- **SC-R03G0604-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G0604-004**: 100 % of recorded spoke hues equal the lock's `shown` and 100 % of recorded pin states equal
  `judge`, at the start and target offsets of all 100 levels; every block's centre lies at its spoke's angle and ring
  radius within 1e-9 world units.
- **SC-R03G0604-005**: 5 pinned scene digests (gl-001, gl-021, gl-041, gl-061, gl-081 at their target offsets, tier 0)
  are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's witness gives one scene digest per
  step, equal on a second compile.
- **SC-R03G0604-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G0604-007**: At least 5 invalid inputs are refused with `r3-g06.scene`; 0 changes to the play fingerprint.
- **SC-R03G0604-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of turns gives a sequence of offsets; each scene is recompiled from them, so a replay shows the
  same scenes (digest per step).
- **Invalid action**: turns of fixed or geared wheels and turns past the budget are refused by the rule kernel
  (R03-G06-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G06-06 makes touchable.
- **Limits**: at most 6 wheels of 12 sectors (72 blocks), 4 geared wheels (4 belts), 60 pins; at most 6 + 4 + 1 + 1 =
  12 parts, so 12 draw calls, within the family's 64.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 196,608 vertices, at 64 bytes per CPU vertex at
  most 12.6 MB); the largest curriculum scene is expected far below it. The cache holds at most W · S wheel rings per
  detail row. GPU copies are released on a memory warning (FR-011).
- **Accessibility**: wheel kinds and gear signs are told apart by shape, never by colour alone; the colour-free hue
  clues (the `HueGlyph` of each recorded hue) are drawn by R03-G06-05; this feature has no controls or text; Reduce
  Motion is honoured by R03-G06-05 and R03-G06-07, since this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A wheel drawn as one smooth ring whose colours are painted by angle in a shader would let a fraction of a turn show
   blocks between spokes; the lock only ever sits at whole spokes, so each sector is its own block placed at a whole
   spoke and the picture can never show a half turn as a state.
2. Wheel kinds told apart only by colour vanish for a colour-blind player and in a grey picture: a player could not
   see which wheels have handles or which follow a gear. Each kind has its own shape (low, handled, toothed), and a
   gear's sign is the belt's shape (straight or crossed).
3. A belt drawn straight through the rings between a driver and a geared wheel two rings out would seem to pin the
   middle ring; belts run straight above every part (from y = 0.445 up), so no ring looks connected to a gear it
   does not follow.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a block between spokes;
a non-zero offset on a fixed wheel; a geared wheel at an offset its chain does not imply; a scene above its tier's
budget; a mesh with boundary edges; a recorded hue that differs from `shown`; a recorded pin state that differs from
`judge`; a scene digest that differs between platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared revolution,
extrusion, tube, sphere, merge, laying-flat, validation, bounds and batch-planning functions, not copy them. It is also
rejected if it adds a private copy of the coverage mask or of the part drawing, reuses another game's scene types, or
keeps a private helper another game would copy instead of lifting it to VisualCore.

## Exit gates

Host tests of the scene compiler and any lifted helper; the same tests on iOS 27.2 and 26.5 with equal digests; the
stills test on both simulators; the CI command locally; the API baseline (if VisualCore changes); the reference
regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/GradientLocksmith/Scene/GradientLocksmithScene.swift` — snapshot, parts, detail table.
- `Packages/ExperiencesRound03/GradientLocksmith/Scene/GradientLocksmithSceneCompiler.swift` — the compiler and its
  cache.
- `Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/GradientLocksmith/Experience/GradientLocksmithGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/GradientLocksmith/ExperienceTests/GradientLocksmithStillTests.swift` — stills.
- Any VisualCore helper the plan finds a second game would copy, with tests and the API baseline.
- Edits: `Package.swift` (the new targets).

## Assumptions

- The lock fits a disc of radius below 5 world units, so the shared framing of the earlier games fits it.
- The shared Lambert mesh drawing is enough to prove geometry; iridescence, hue colour and glow are R03-G06-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
