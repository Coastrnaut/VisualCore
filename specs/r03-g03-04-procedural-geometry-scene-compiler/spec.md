# Feature Specification: R03-G03-04 — Prism Symphony: procedural geometry scene compiler

**Feature Branch**: `r03-g03-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G03-04 (migration ledger, game feature of experience R03-G03) · FR-R03G0304-###,
SC-R03G0304-###, T-R03G0304-###

**Input**: the archived R03-G03-04 `/speckit-specify` prompt (round3.md line 3536) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: "rotating spectral wave tubes and rhythmic animated glow; GLSL hue transforms, procedural glass
polygons, spline light tubes and glow". Math basis: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G03 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G03. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer.** Geometry is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters
  of VisualCoreRendering. Hue colour, glass refraction, glow, rotation animation and post-processing (the visual
  signature) belong to R03-G03-05; this feature draws its meshes with the shared unlit mesh drawing only, to prove the
  geometry.
- **Device-only items:** gesture feel, frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G03-02 (pass 2026-12-03): `PrismSymphonySolver` (fewest-turn witness, uniqueness proof) and
    `PrismSymphonyReplay` (digest, verify).
  - R03-G03-03 (pass 2026-12-03): the 100-level curriculum (ps-001 … ps-100, five bands of 20), a bundled resource with
    a pinned digest; each entry has a level, its solving target setting and its turns.
  - Earlier: R03-G03-01 `PrismSymphonyLevel` (prisms, three voices, junctions, neighbour pairs) and
    `PrismSymphonyField` (`transfers`, `hues`, `judge`).
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`MeshShapes.extrusion`, `tube`,
  `revolution`, `Mesh.sphere`, `Mesh.merged`, `MeshValidation`, `Mesh.digest`, `CatmullRomSpline`, `CurveSampler`,
  `SphereFraming`); R03-F06 `BatchPlanner` and the Round 3 `FamilyBudget` table (family "Chromatic logic", tiers
  0 … 3); the shared `MeshRenderer` and `RenderHost` of VisualCoreRendering for the stills; the scene and still
  patterns of Harmonic Helix (R03-G01-04) and Ripple Clockwork (R03-G02-04).
- **Shared pieces lifted by this feature (owner ruling 2026-12-03: maximal logic in VisualCore):** two helpers that
  the two earlier games copied and a third would copy again:
  - the CPU projected-triangle coverage mask with its 1-pixel dilation and erosion, today three private copies in the
    still tests of Harmonic Helix and Ripple Clockwork, becomes a public pure type in VisualCoreScenes;
  - the per-part GPU mesh drawing (one renderer per part, built lazily, rebuilt only for changed parts, released on a
    memory warning or context loss, failing closed), today two near-identical copies in the two games' experience
    targets, becomes a public generic type in VisualCoreRendering.

  Prism Symphony uses both; Ripple Clockwork adopts both, and Harmonic Helix adopts the coverage helper, their own
  tests proving the behaviour unchanged.

## Clarifications

### Session 2026-12-03

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:

- A level has no spatial layout: three voices A, B, C, each a source hue and an ordered path of 1 … 12 prisms; a prism
  may lie on the paths of two or three voices (a shared prism); positions (v, k) are the hue of voice v after its first
  k prisms; 1 … 6 junctions, each three positions [k_A, k_B, k_C], non-decreasing in every voice from one junction to
  the next, the last at the three path ends; 0 … 32 listed neighbour pairs.
- The setting is one index per prism into its allowed transfers (1 … 11 entries); a prism with one entry is fixed.
- `BatchPlanner.plan` counts one draw call per opaque item; the "Chromatic logic" budgets are (instances, draw calls,
  vertices) tier 0: 2,048, 64, 196,608; tier 1: 1,228, 64, 117,964; tier 2: 716, 64, 68,812; tier 3: 409, 64, 39,321.
- `Mesh.merged` joins valid meshes without welding, so a merge of closed meshes is closed and draws in one call.
- `MeshShapes.extrusion(outline:depth:caps:)` with caps gives a closed prism of a convex outline.
- `VisualCoreScenes` already has a `CoverageMask` (polygon cells for shadows); the lifted helper needs another name.

- Q: Where does each part of an abstract level go in space? → A: a deterministic layered layout in world units, a
  function of the level only:
  - voice v runs along its own lane, y = +1, 0, −1 for A, B, C, at z = 0, from left to right (+x);
  - the junctions stand at columns X_0 < X_1 < … < X_{J−1}; the gap g before junction g (g = 0 from the start
    column X_{−1} = 0) holds, for each voice, the prisms k with exactly g junctions having k_v < k, which is a prefix
    of the junctions because positions never decrease, so the layout always exists;
  - gap g has width (m_g + 1) × 0.8, m_g the largest number of prisms any voice has in it; voice v's m prisms in the gap
    sit at X_{g−1} + width · i ÷ (m + 1), i = 1 … m;
  - so every position (v, k_v) of junction j spans the column X_j: the prisms before it are left of the ring and the
    prisms after it are right of it.

  Rejected: one column per prism shared by all voices through it (two voices may pass two shared prisms in opposite
  orders, which has no solution, counterexample 1); forcing a junction's three positions onto one point (two junctions
  may share one voice's position).
- Q: Which meshes make the scene, and how many draw calls? → A: one part per drawn element, each one closed
  world-space mesh drawn with the identity model matrix:
  - voice v: one spline light tube, a Catmull-Rom curve through the start point (−0.4, lane, 0), every prism centre of
    the voice in path order and the end point (X_{J−1} + 0.4, lane, 0), with a midpoint between each two consecutive
    points lifted to z = ±0.3 alternately (the waveform), tube radius 0.06, capped;
  - prism p: one glass polygon per voice occurrence, an extrusion along x of the keyed n-gon (circumradius 0.28, the key
    vertex at 0.36), n = max(3, allowed count), depth 0.3, centred on the occurrence and turned about x by 2π · i ÷ n (i
    the setting's index, 0 for a fixed prism), so the setting changes the geometry; the occurrences of a shared prism
    are joined by straight bridge tubes of radius 0.03 between consecutive centres (A–B, B–C), each stopping 0.1 short
    of both centres; all of one prism's polygons and bridges are merged into one part;
  - junction j: one chord ring, a closed tube circle of radius 1.4 in the plane x = X_j around (X_j, 0, 0), tube radius
    0.05;
  - neighbour links: one straight capped tube of radius 0.025 per listed pair between the midpoints of the two
    positions' lane segments, stopping 0.06 short of both (a link between lanes two apart, A–C, bends through its middle
    lifted to z + 0.2), all merged into one part (absent when the level lists none).

  At most 3 + 24 + 6 + 1 = 34 parts, so 34 draw calls, within the family's 64. Rejected: one part per occurrence (up to
  36 polygons, 12 chained bridges and 32 links, above 64 draw calls); instancing with model matrices (the digest and the
  coverage reference would depend on matrices).
- Q: What detail does each tier use, and how does the compiler fall back? → A:
  - tier detail rows, as (curve samples per span, voice tube sides, ring segments × ring sides, bridge and link
    sides): tier 0: 12, 12, 64 × 8, 8; tier 1: 10, 10, 48 × 8, 8; tier 2: 8, 8, 40 × 6, 6; tier 3: 6, 6, 32 × 6, 6;
  - prism outlines are never reduced: n is the prism's number of transfers, part of the truth;
  - an over-budget scene steps down to the next tier's detail and records it; past tier 3's detail the scene is
    refused with `.budget` (`r3-g03.scene`);
  - estimate for the largest shape (24 prisms, 12 per voice, every prism of 11 transfers, 6 junctions, 32 links) at
    tier 0: about 20,000 vertices, far below 196,608 and below tier 3's 39,321.
- Q: How are the GL stills captured and kept as evidence? → A:
  - five curriculum levels are drawn: ps-001, ps-021, ps-041, ps-061 and ps-081, one per band, each at its target
    setting and tier 0, off screen at 256 × 256 through the existing `RenderHost`, with the shared `SphereFraming`
    camera of the scene's bounding sphere;
  - the test prints `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes the PNG
    files, which the lead commits under `docs/apps/prism-symphony/stills/<runtime>/`;
  - the coverage reference is the lifted CPU projection of the same triangles: a covered pixel counts as drawn when a
    lit pixel lies within 1 px; "stray" means a lit pixel outside the covered mask dilated by 1 px;
  - colour roles (linear RGBA, drawn with the shared Lambert `MeshRenderer`): voice A (1.00, 0.35, 0.35, 1), voice B
    (0.35, 1.00, 0.45, 1), voice C (0.40, 0.55, 1.00, 1), prism (0.80, 0.90, 1.00, 1), ring (1.00, 0.85, 0.30, 1), link
    (0.55, 0.55, 0.65, 1); clear colour black. Hue-driven colour is R03-G03-05.

  Rejected: pixel-exact golden images (GPU rasterization differs between runtimes); whole-app screenshots (the
  experience is not linked before X-R03-G03).
- Q: Where do the new pieces live, and what is out of scope? → A:
  - a new pure target `PrismSymphonyScene` holds the layout, the compiler and its cache and is host-testable; it
    depends on PrismSymphonyCore, VisualCoreScenes and VisualCoreMath;
  - a new `PrismSymphonyExperience` target holds the iOS-only GL drawing through the lifted part drawing; it depends on
    the scene target and VisualCoreRendering;
  - their test targets are `PrismSymphonySceneTests` (host and simulators) and `PrismSymphonyExperienceTests`
    (simulators only);
  - the lifted coverage helper lives in VisualCoreScenes (tests in `VisualCoreScenesTests`), the lifted part drawing
    in VisualCoreRendering (tests in its simulator tests);
  - not in this feature, recorded as such: hue colour, glass, glow and rotation animation (R03-G03-05); input and
    picking (R03-G03-06); persistence (R03-G03-08); the curriculum (unchanged from R03-G03-03); D3 caps, which come
    from the shared tier table, with no device claim.

  Rejected: the compiler in `PrismSymphonyCore` (the rule kernel would gain a geometry dependency).

### Session 2026-12-03 (second pass, `/speckit-clarify`)

The archived clarify prompt asks for every open choice in input model, camera and gesture timing, geometry
representation, normals, shading, versioned persistence, level catalog, fallback paths and D3 resource caps. The
first pass settled representation, detail rows, the stills' shading and packaging; these five close the rest. Checked
read-only: `MeshShapes.extrusion` extrudes an XY outline along z with one flat outward normal per side (vertices split
per edge) and ±z caps; `MeshShapes.tube` drops repeated points and caps an open tube with end fans;
`CatmullRomSpline(points:closed:)` passes through its points and exposes `position(segment:t:)` per segment;
`Mesh` has `translated(by:)` and no rotation; `SphereFraming.authoredCamera(centre:radius:)` frames a bounding sphere
(yaw 0.6, pitch 0.35, 2.2 radii, field of view π/3); the coverage code of the earlier still tests projects every
triangle with `projection(aspect: 1) · view()`, fills pixel centres inside either winding (edges included, rows top
down) and dilates or erodes with a 3 × 3 square.

- Q: How are a prism's polygons turned and given normals, given that a mesh has no rotation? → A: the compiler turns the
  2D outline itself: the keyed n-gon's vertices are (r_m cos(θ_m + 2π i ÷ n), r_m sin(θ_m + 2π i ÷ n)), θ_m = 2π m ÷ n
  for m = 0 … n − 1, r_0 = 0.36 (the key vertex) and r_m = 0.28 otherwise, since a regular n-gon turned by 2π i ÷ n maps
  onto itself and would hide the setting (implement amendment); it is extruded along z with caps, and every position and
  normal (a, b, c) is mapped to (c, a, b), a cyclic axis permutation (a proper rotation, so winding and outward normals
  survive exactly), then translated to the occurrence centre. Flat side normals show the facets (glass); tubes and rings
  keep their smooth rotation-minimizing normals; nothing else is shaded here. Rejected: a new `Mesh.rotated` helper (the
  permutation needs none, and a matrix rotation would add rounding to every vertex); smooth prism normals (the facet
  count is the setting's meaning and must stay visible).
- Q: How is a voice's spline turned into tube points so the centre line hits every prism exactly? → A: fixed sampling
  per span: for each segment s of the spline, the points `position(segment: s, t: q ÷ samples)` for
  q = 0 … samples − 1, then the last control point; the detail row gives `samples`. Every control point (start, each
  prism centre, end) is then a tube centre point, equal to the control point within 1e-9 world units. Rejected:
  `CurveSampler.sample` by tolerance (its point count depends on the curve and would break the tier bound); a
  polyline without a spline (the hero art asks for spline light tubes).
- Q: What camera do the stills use, and what of input and gesture timing? → A: the bounding sphere of all part
  positions (centre the midpoint of their axis-aligned box, radius the largest distance from it) framed with
  `SphereFraming.authoredCamera(centre:radius:)` at aspect 1; the scene exposes the sphere so later features frame it
  the same way. Input, picking and gesture timing are R03-G03-06; this feature takes no input and has no clock.
  Rejected: a per-game framing file (Ripple Clockwork's was lifted to `SphereFraming` already).
- Q: What are the shapes of the two lifted shared pieces? → A:
  - `ProjectedCoverage` (VisualCoreScenes, pure): the mask of a list of meshes under a view-projection at size × size,
    rows top down, exactly the rule of the earlier tests; `dilated(radius:)` (a (2r + 1)-pixel square) and
    `eroded(radius:)`; and the two still ratios, `drawn` (covered pixels with a lit pixel within 1 px ÷ covered pixels)
    and `stray` (lit pixels outside the 1-px dilation ÷ pixels outside it), taking the lit pixels as a Boolean mask so
    the type needs no image type. Its tests are host tests with hand-computed masks.
  - `PartMeshDrawing<Key: Hashable>` (VisualCoreRendering, iOS): holds one `MeshRenderer` per key; `sync` takes the
    keyed meshes in draw order and builds a renderer only for a key that is new or whose mesh digest changed,
    retiring the rest; `release` drops every GPU copy (memory warning, context loss); a build failure releases
    everything and reports the reason, so nothing partial is drawn. Game colours, clue lightness and lighting stay in
    the games. Its tests are simulator tests with two small meshes.

  Rejected: lifting only for Prism Symphony (a third private copy is what the owner ruling forbids); moving Harmonic
  Helix's drawing too (its drawing carries per-step helix logic; it adopts only the coverage helper, recorded so).
- Q: What is versioned, what falls back, and which resource caps apply? → A: the scene is never stored: it is
  recompiled from the level and setting, so there is no persistence here (R03-G03-08 stores the setting); the digest
  header carries the scene schema `ps-scene 1` so a layout change shows as a schema change. The level catalog is the
  R03-G03-03 curriculum, unchanged. Fallbacks: an over-budget scene steps down detail rows (clarification 3); a mesh
  build or validation failure is refused as `.mesh(part:reason:)` and the drawing shows nothing for that frame with
  the reason kept; a GL failure fails closed (FR-011). Resource caps on D3 are the tier table's (tier chosen by the
  shared quality governor); no device claim is made here.

## Product meaning

The player sees each level as three ribbons of light, one per voice, flowing left to right through floating glass
polygons; a polygon with more facets offers more transfers, and turning it rotates it to its next facet. Where two or
three voices pass the same prism, thin glass bridges join its copies, and golden chord rings stand where the three
voices must sound a chord together; grey links mark pairs of positions that must differ. This feature turns the
game's exact truth (level and prism setting) into the meshes that show it, so that what the player sees always
matches what the rules judge. The meshes are made in code from the level's numbers, stay inside a fixed vertex budget
on every quality tier, are closed and well formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any level of the curriculum at any setting, the compiler produces one scene: a light tube per voice, a glass part
per prism (one polygon per voice through it, bridged when shared), a chord ring per junction and the neighbour links.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier and check
the part counts and positions against the level.

**Acceptance Scenarios**:

1. **Given** a level with P prisms, J junctions and L listed pairs, **When** it is compiled, **Then** the scene holds 3
   voice tubes, P prism parts, J rings and 1 link part when L > 0 (none when L = 0), each tagged with its kind and
   index, in that order.
2. **Given** junction j, **When** compiled, **Then** for each voice the prism occurrences before position k_v lie left
   of X_j and the others right of it, and each voice tube passes through every prism centre of its path in order.
3. **Given** a change of one prism's index only, **When** the scene is compiled again, **Then** only that prism's part
   differs; voice tubes, rings and links are equal.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Chromatic logic"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 64 draw calls, 2,048 instances; tier 3: 39,321, 64, 409).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** a prism with one transfer (fixed) or with eleven, **When** compiled, **Then** its polygon is a closed
   triangle prism or a closed 11-gon prism.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.

### User Story 5 - Real stills from the GL renderer, with shared helpers (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators and the frames are kept as evidence;
the coverage reference and the part drawing are shared VisualCore pieces that the earlier games use too.

**Why this priority**: the prompt requires code-only art proven by actual frames; the owner requires reusable logic.

**Independent Test**: draw 5 curriculum levels (one per band) at their target setting, tier 0, off screen at a fixed
size; save each frame as a PNG with its SHA-256; check coverage with the shared helper; rerun the Harmonic Helix and
Ripple Clockwork still tests on the shared helpers.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.
3. **Given** Ripple Clockwork and Harmonic Helix on the shared helpers, **When** their still tests run, **Then** they
   pass with their pinned scene digests unchanged.

### Edge Cases

- A level whose voices share no prism (no bridges) and one where a prism lies on all three paths (three polygons,
  two chained bridges A–B, B–C).
- A first junction at positions (0, 0, 0): gap 0 holds no prism and keeps width 0.8.
- Two junctions sharing one voice's position: that voice's segment spans both columns.
- A level with no listed pairs: no link part; with 32: one part of 32 tubes.
- A setting index outside the list (the field reduces it modulo n): refused by the compiler as `.settings`, so the
  picture never depends on a reduction the play state would not make.
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0304-001**: The compiler MUST be a pure function of (level, setting, tier) returning a scene snapshot: the
  parts in order (voices A, B, C; prisms in level order; junctions in order; links), each with kind, index, mesh and
  colour role, plus the tier, the detail row used and a digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G0304-002**: The layout MUST place lanes, junction columns and prism occurrences as clarification 1 states,
  as a function of the level only, so that for every junction j and voice v the occurrences of prisms 1 … k_v lie left
  of X_j and the others right of it.
- **FR-R03G0304-003**: Each voice MUST become one capped spline tube (clarification 2) whose centre line passes through
  every prism centre of its path in order (within 1e-9 world units) and stays inside the ring radius minus the ring's
  tube radius at every junction column; its points are the fixed per-span samples of second pass Q2.
- **FR-R03G0304-004**: Each prism MUST become one part: a closed keyed n-gon extrusion (n = max(3, allowed count),
  circumradius 0.28 with the key vertex at 0.36, depth 0.3) per voice occurrence, turned about x by 2π · i ÷ n for its
  setting index i, and one bridge tube between each two consecutive occurrences of a shared prism (inset 0.1 at both
  ends), merged into one mesh; the polygon is turned by turning its outline and mapping axes (second pass, Q1).
- **FR-R03G0304-005**: Each junction MUST become a closed ring tube of radius 1.4 at its column around the three lanes.
- **FR-R03G0304-006**: The listed neighbour pairs MUST become one part of capped link tubes between the midpoints of the
  two positions' lane segments, inset 0.06 at both ends, an A–C link bent through its middle lifted to z + 0.2 (tubes of
  one part must not touch, plan amendment I3); a level with no listed pairs has no link part.
- **FR-R03G0304-007**: Each tier 0 … 3 MUST have the detail row of clarification 3 and the scene MUST fit that tier's
  "Chromatic logic" budget as planned by the shared batch planner. When it does not, the compiler MUST step down to
  the next row and record it, and MUST refuse with `.budget` if row 3 does not fit. Prism outlines are never reduced.
- **FR-R03G0304-008**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G0304-009**: Meshes that depend only on the level (voice tubes, rings, links, each prism's unturned polygons
  and bridges) MUST be built once per level and detail row and reused; a setting change MUST rebuild only the parts of
  the prisms whose index changed.
- **FR-R03G0304-010**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row) and each
  part's kind, index and mesh digest in order, and MUST be equal on the host, iOS 27.2 and iOS 26.5.
- **FR-R03G0304-011**: Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL
  context that made them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a
  failure MUST be reported with its reason with nothing partial drawn. The drawing MUST use the lifted shared part
  drawing of VisualCoreRendering; Ripple Clockwork MUST adopt it with its still tests unchanged.
- **FR-R03G0304-012**: Invalid inputs (a tier outside 0 … 3; a setting with a count other than the prism count or an
  index outside its prism's list) MUST be refused with a typed error carrying the reason code `r3-g03.scene`. The
  stills' coverage reference MUST be the lifted shared helper of VisualCoreScenes; Harmonic Helix and Ripple Clockwork
  MUST adopt it with their still tests unchanged.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `PrismSymphonyLevel` | valid: 1 … 24 prisms, 3 voices of 1 … 12, 1 … 6 junctions, 0 … 32 pairs |
| `settings` | `PrismSettings` | one index per prism, each 0 … allowed count − 1 |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (voice, prism, ring, links), index, mesh, colour role.
- **Scene snapshot**: the parts in order, the tier, the detail row, the bounding sphere (second pass Q3) and the
  digest.
- **Scene layout**: lane heights, junction columns, the centre of every prism occurrence, the segment of every
  position; a function of the level only.
- **Detail table**: per tier, curve samples per span, voice tube sides, ring segments and sides, bridge and link
  sides.
- **Level mesh cache**: the meshes that depend on the level only, keyed by level fingerprint and detail row.
- **Projected coverage (shared)**: the CPU mask of the pixels a list of triangles covers under a view-projection, its
  1-pixel dilation and erosion and the two coverage ratios.
- **Part drawing (shared)**: GPU copies of a list of keyed meshes, one renderer per part, rebuilt only for changed
  keys, released and rebuilt on demand, failing closed.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0304-001**: 100 % of the 100 curriculum levels compile at their start and target settings on tiers 0 … 3
  (800 scenes) with the right part counts.
- **SC-R03G0304-002**: 100 % of those scenes fit their tier's budget; tier-3 vertices are at most 60 % of tier-0
  vertices for every level.
- **SC-R03G0304-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G0304-004**: 100 % of prism occurrences lie on the correct side of every junction column; every voice tube
  passes within 1e-9 world units of every prism centre of its path.
- **SC-R03G0304-005**: 5 pinned scene digests (ps-001, ps-021, ps-041, ps-061, ps-081 at their target setting, tier 0)
  are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's turns gives one scene digest per
  step, equal on a second compile.
- **SC-R03G0304-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256; the Harmonic Helix and Ripple
  Clockwork still tests pass on the shared helpers with unchanged digests.
- **SC-R03G0304-007**: At least 5 invalid inputs are refused with `r3-g03.scene`; 0 changes to the play fingerprint.
- **SC-R03G0304-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of turns gives a sequence of settings; each scene is recompiled from them, so a replay shows
  the same scenes (digest per step).
- **Invalid action**: turns are refused by the rule kernel (R03-G03-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G03-06 makes touchable.
- **Limits**: at most 24 prisms, 12 per voice, 6 junctions, 32 listed pairs; at most 34 parts; vertex budget per tier
  as above.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 196,608 vertices, at 64 bytes per CPU vertex at
  most 12.6 MB); the largest curriculum scene is estimated near 20,000 vertices. GPU copies are released on a memory
  warning (FR-011).
- **Colour roles** (clarification 4, linear RGBA) as listed there; clear colour black.
- **Accessibility**: this feature has no controls or text; Reduce Motion is honoured by R03-G03-05 and R03-G03-07,
  since this scene has no animation input.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. Voice A passes shared prisms p then q while voice B passes q then p: a layout with one column per prism has no
   solution; occurrences are placed per voice and joined by bridges.
2. Junctions (2, 1, 3) and (2, 2, 3) share voice A's position 2: forcing each junction's positions to one point puts
   A's position at two columns; positions are lane segments that may span several columns.
3. A regular polygon of 1 or 2 sides (a fixed prism, a two-transfer prism) is no closed solid; n is at least 3, and a
   two-transfer prism shows a triangle turned by a third of a turn per index, so its two settings still differ.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a scene above its tier's
budget; a mesh with boundary edges; a prism occurrence on the wrong side of a junction column; a scene digest that
differs between platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared extrusion,
tube, spline, merge, validation and batch-planning functions, not copy them; a new mesh helper goes to VisualCoreScenes
only with tests and an API baseline update. It is also rejected if it adds a third private copy of the coverage mask or
of the part drawing instead of the shared ones, or reuses another game's scene types.

## Exit gates

Host tests of the scene compiler and the shared coverage helper; the same tests on iOS 27.2 and 26.5 with equal
digests; the stills test and the shared part-drawing tests on both simulators; the Harmonic Helix and Ripple Clockwork
still tests on both simulators; the CI command locally; the API baseline; the reference regression in two chunks
(VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreScenes/ProjectedCoverage.swift` — the shared CPU coverage mask.
- `Packages/VisualCore/Tests/VisualCoreScenesTests/ProjectedCoverageTests.swift` — its tests.
- `Packages/VisualCoreRendering/Sources/VisualCoreRendering/PartMeshDrawing.swift` — the shared part drawing.
- `Packages/VisualCoreRendering/Tests/…/PartMeshDrawingTests.swift` — its simulator tests.
- `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyScene.swift` — snapshot, parts, detail table, layout.
- `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonySceneCompiler.swift` — the compiler and cache.
- `Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonySceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyStillTests.swift` — simulator stills.
- Edits: Ripple Clockwork's geometry drawing and still tests, Harmonic Helix's still tests, `Package.swift`.

## Assumptions

- World units are free of a grid: the level has no coordinates, so the layout's sizes are fixed (lane pitch 1, prism
  pitch 0.8, prism circumradius 0.28, key vertex 0.36).
- The shared unlit mesh drawing is enough to prove geometry; hue colour and glow are R03-G03-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
