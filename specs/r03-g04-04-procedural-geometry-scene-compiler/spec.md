# Feature Specification: R03-G04-04 — Harmonic Archipelago: procedural geometry scene compiler

**Feature Branch**: `r03-g04-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-04 (migration ledger, game feature of experience R03-G04) · FR-R03G0404-###,
SC-R03G0404-###, T-R03G0404-###

**Input**: the archived R03-G04-04 `/speckit-specify` prompt (round3.md line 4601) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: "glowing wave membranes form ephemeral walkways; Analytic oscillators, Fourier curve meshes,
interference heightfields and emissive color". Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) and 3D path sampling, with
quantized frequency ratios and phases.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G04 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G04. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer.** Geometry is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters
  of VisualCoreRendering. Membrane glow, emissive colour, interference shading and animation (the visual signature)
  belong to R03-G04-05; this feature draws its meshes with the shared unlit mesh drawing only, to prove the geometry.
- **Device-only items:** frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G04-02 (pass 2026-12-04): `HarmonicArchipelagoSolver` (fewest-tune witness, uniqueness certificate) and
    `HarmonicArchipelagoReplay` (digest, verify).
  - R03-G04-03 (pass 2026-12-04): the 100-level curriculum (ha-001 … ha-100, five bands of 20), a bundled resource
    with a pinned digest; each entry has a level, its solving target setting and its tunes.
  - Earlier: R03-G04-01 `HarmonicArchipelagoLevel` (islands with anchors in grid units, oscillators, bridges of 8, 16
    or 32 segments, stepping stones, storm volumes, clearance, drift) and `HarmonicArchipelagoField` (`samples`,
    `judge`, the 7-tick hold).
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`MeshShapes.revolution`,
  `extrusion`, `tube`, `Mesh.sphere`, `Mesh.capsule`, `Mesh.merged`, `MeshValidation`, `Mesh.digest`,
  `SphereFraming`); R03-F06 `BatchPlanner` and the Round 3 `FamilyBudget` table (family "Wave mathematics", tiers
  0 … 3); the shared `ProjectedCoverage` (VisualCoreScenes) and `PartMeshDrawing` (VisualCoreRendering) lifted by
  R03-G03-04; the scene and still patterns of Prism Symphony (R03-G03-04).
- **Reuse rule (owner ruling 2026-12-03: maximal logic in VisualCore):** any helper that a second game would copy goes
  to VisualCore with tests and an API baseline update. This feature lifts one: a closed membrane strip along a
  sampled path (clarification 3), since the shared ribbon is open and no shared helper makes a closed thin strip.

## Clarifications

### Session 2026-12-04

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:
- `MeshShapes.revolution(profile:segments:)` turns a (radius, height) profile about +y.
- `MeshShapes.extrusion(outline:depth:caps:)` extrudes an XY outline along z, with one flat outward normal per side
  and ±z caps.
- `MeshShapes.tube(path:radius:sides:caps:closed:)` has a circular cross-section on rotation-minimizing frames and
  drops repeated points.
- `CurveMeshes.ribbon` is an open surface.
- `Mesh.sphere(centre:radius:segments:)` and `Mesh.capsule(from:to:radius:segments:)` are closed and take
  hemisphere arc steps.
- `OrbitCamera` is right-handed and y-up, and `SphereFraming.authoredCamera(centre:radius:)` frames a bounding sphere.
- The "Wave mathematics" budgets are (instances, draw calls, vertices) tier 0: 4,096, 48, 262,144; tier 1: 2,457,
  48, 157,286; tier 2: 1,433, 48, 91,750; tier 3: 819, 48, 52,428.
- `HarmonicArchipelagoField.samples` returns M + 1 exact grid points with samples 0 and M on the anchors.
- A level holds 2 … 8 islands, 1 … 8 bridges, ≤ 24 stones and ≤ 16 volumes.
- Curriculum anchors lie on a 4u lattice (u = 16,384) at heights u … 6u.

- Q: How do grid units become world space, given that the level's z is height and the shared camera and revolution
  are y-up? → A: world = (x, z, −y) ÷ u with u = 16,384. This is a proper rotation (it keeps the winding and outward
  normals) followed by an exact scale, so one lattice step is 4 world units and heights run up world +y. Rejected:
  keeping z up (every shared shape and camera would need turning); a per-level fit to a unit box (the scale would
  depend on the level, so equal walkways would differ between levels).
- Q: Which meshes make an island, and how do they show mode and phase? → A: one merged part per island:
  - a rock, the revolution of the profile (0, 0) → (0.55, −0.10) → (0.62, −0.30) → (0.35, −0.75) → (0, −1.05)
    (radius, height below the anchor);
  - a crown, a keyed star extruded 0.08 deep, standing on the anchor 0.04 above it. The star has L = mode + 2 lobes:
    2L vertices alternating radius 0.42 (outer) and 0.30 (inner), the first outer vertex at 0.52 (the key) on an
    island of more than one step. All vertices are turned by 2π · step ÷ steps, and the outline is extruded and its axes mapped
    (a, b, c) → (a, c, −b), a proper rotation, to lie flat. A fixed island (one step) has no key vertex, all outer
    vertices at 0.42.
  Flat side normals show the lobes. Outlines are never reduced: the lobe count is the mode, part of the truth.
  Rejected: a regular polygon per mode (counterexample 2); a mode shown by size alone (sizes cannot be read at a
  glance).
- Q: What is a membrane strip, and is it a new shared piece? → A: a new shared helper in VisualCoreScenes,
  `MeshShapes.strip(path:width:thickness:up:sides:caps:)`:
  - a closed capped tube whose cross-section is an ellipse of half-width `width ÷ 2` across and half-thickness
    `thickness ÷ 2`, along `sides` points;
  - the frame at each point keeps the flat side facing `up`: side = normalize(T × up), normal = side × T, with T the
    centred tangent;
  - the centre line is the path's points exactly;
  - it refuses a path whose tangent is parallel to `up` (`.invalidInput`).
  The membrane uses width 0.30, thickness 0.05 and up +y, and passes through the bridge's M + 1 samples in world space.
  A walkway never runs vertical, because its two anchors lie on different lattice cells. Rejected: the open ribbon
  (counterexample 3); a circular tube (no membrane); a spline through the samples (counterexample 1); a private
  strip in the game (the owner's reuse rule: any game that draws a flat band along a curve would copy it).
- Q: What detail does each tier use, and what are the stones and storms? → A:
  - Each stone is `Mesh.sphere` at centre ÷ u (mapped) with radius ÷ u. Each storm is `Mesh.capsule` (a sphere when
    a = b) with radius ÷ u. Both are merged per part.
  - Detail rows, as (rock segments, strip sides, sphere and capsule arc steps):
    - tier 0: 32, 12, 6;
    - tier 1: 24, 10, 5;
    - tier 2: 20, 8, 4;
    - tier 3: 16, 6, 3.
  - Crowns and walkway samples are never reduced. An over-budget scene steps down a row and records it; past row 3 it
    is refused with `.budget`.
  - Estimate for the largest level shape (8 islands, 8 bridges of 33 samples, 24 stones, 16 capsules) at tier 0:
    about 14,000 vertices, below tier 3's 52,428.
- Q: Where do the pieces live, how are stills captured, and what is versioned or out of scope? → A:
  - A new pure target `HarmonicArchipelagoScene` (host-testable; it depends on HarmonicArchipelagoCore,
    VisualCoreScenes and VisualCoreMath) holds the snapshot, detail table, compiler and level cache.
  - A new iOS target `HarmonicArchipelagoExperience` holds the drawing on the shared `PartMeshDrawing`, with test
    targets `HarmonicArchipelagoSceneTests` (host and simulators) and `HarmonicArchipelagoExperienceTests`
    (simulators).
  - Stills: ha-001, ha-021, ha-041, ha-061 and ha-081 at their target setting, tick 0, tier 0, drawn off screen at
    256 × 256 with `SphereFraming.authoredCamera` of the scene's bounding sphere (centre the midpoint of the parts'
    axis-aligned box, radius the largest distance from it).
    - The test prints `PROBE still <id> <runtime> sha256=<hex>`.
    - With `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed under
      `docs/apps/harmonic-archipelago/stills/<runtime>/`.
    - Coverage uses the shared `ProjectedCoverage` with the bounds of SC-006.
    - Colour roles (linear RGBA, shared Lambert `MeshRenderer`, clear black): island (rock and crown in one part) (1.00,
      0.85, 0.30, 1), membrane (0.35, 0.85, 1.00, 1), stone (0.80, 0.90, 1.00, 1), storm (0.70, 0.35, 0.90, 1).
  - The scene is never stored; the digest header carries the schema `ha-scene 1`.
  - The level catalog is the R03-G04-03 curriculum, unchanged. A mesh failure is refused as `.mesh(part:reason:)`. D3
    caps are the tier table's, with no device claim.
  - Out of scope here: glow, emissive colour, interference shading and animation (R03-G04-05); input, picking and
    gesture timing (R03-G04-06); persistence (R03-G04-08). This feature takes no input and has no clock: the tick
    is an argument.
  Rejected: the compiler in `HarmonicArchipelagoCore` (the rule kernel would gain a geometry dependency); pixel-exact
  golden images (rasterization differs between runtimes).

## Product meaning

The player sees floating islands at their places in the sky, each carrying an oscillator crown whose lobes show its
mode and whose key shows its phase step. Between islands, a glowing membrane strip follows each bridge's walkway as
the standing waves lift it; stepping stones float where a walkway must pass, and storm capsules mark the places it
must avoid. Turning an oscillator re-shapes the membranes of its bridges, and over the 7 membrane ticks they sway with
the drift. This feature turns the game's exact truth (level, setting and tick) into the meshes that show it, so what
the player sees always matches what the judge decides. The meshes are made in code from the level's numbers, stay
inside a fixed vertex budget on every quality tier, are closed and well formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any curriculum level at any setting and membrane tick, the compiler produces one scene: an island part per
island, a membrane part per bridge, a stone part per bridge with stones, and one storm part when the level has
volumes.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings, tick 0, on every tier
and check the part counts and positions against the level.

**Acceptance Scenarios**:

1. **Given** a level with I islands, B bridges, S stones on B_s bridges and V volumes, **When** it is compiled,
   **Then** the scene holds I island parts, B membrane parts, B_s stone parts and 1 storm part when V > 0 (none when
   V = 0), each tagged with its kind and index, in that order.
2. **Given** bridge b at setting s and tick t, **When** compiled, **Then** the membrane's centre line passes through
   every walkway sample of `HarmonicArchipelagoField.samples(level, bridge: b, settings: s, tick: t)`, scaled to world
   units, in order.
3. **Given** a change of one island's mode or phase step only, **When** the scene is compiled again, **Then** only
   that island's part and the membranes of its bridges differ; every other part is equal.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Wave mathematics"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part or a walkway sample.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** a fixed island (one mode, one step) and a tuned island of mode 8 and 16 steps, **When** compiled, **Then**
   both crowns are closed solids, and the tuned crown's key turns with the phase step.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tick, tier); its digest is the same on the host and both simulators,
and compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a level with drift 0, **When** compiled at ticks 0 … 6, **Then** the 7 scenes are equal; with drift > 0
   the membranes of bridges with a non-zero lift differ between ticks.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames.

**Independent Test**: draw 5 curriculum levels (one per band) at their target setting, tick 0, tier 0, off screen at
a fixed size; save each frame as a PNG with its SHA-256; check coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- A walkway sample far below its anchors (a large negative lift): the membrane follows it exactly; the scene's
  bounding sphere grows to hold it.
- A bridge that crosses another in plan view: both membranes are drawn; a crossing is the judge's matter, not the
  scene's.
- A level without stones or volumes: no stone or storm part.
- A volume with a = b: a sphere; with a ≠ b: a capsule.
- A setting index outside an island's lists: refused by the compiler as `.settings`, so the picture never shows a
  setting the play state could not hold.
- A tick outside 0 … 6: refused as `.tick`.
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0404-001**: The compiler MUST be a pure function of (level, setting, tick, tier) returning a scene
  snapshot: the parts in order (islands in level order, membranes in bridge order, stone parts in bridge order, the
  storm part), each with kind, index, mesh and colour role, plus the tier, the detail row used, the bounding sphere and
  a digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G0404-002**: World positions MUST be grid units divided by the curriculum unit u = 16,384 (an island lattice
  step of 4u is 4 world units), with the level's z as world height; the mapping is exact in `Double`.
- **FR-R03G0404-003**: Each island MUST become one closed part: a floating rock (a solid of revolution under the
  anchor) merged with an oscillator crown above it whose lobe count shows the mode number and whose key vertex is
  turned by 2π · step ÷ steps for the phase step (no key on a one-step island).
- **FR-R03G0404-004**: Each bridge MUST become one closed membrane strip whose centre line passes through all M + 1
  walkway samples of the field at the setting and tick (within 1e-9 world units), in order from the from-island to
  the to-island.
- **FR-R03G0404-005**: The stones of each bridge MUST become one part of closed spheres at their centres with their
  radii (world units); a bridge without stones has no stone part.
- **FR-R03G0404-006**: The storm volumes MUST become one part of closed capsules (a sphere when a = b) with their
  radii; a level without volumes has no storm part.
- **FR-R03G0404-007**: Each tier 0 … 3 MUST have the detail row of clarification 4 and the scene MUST fit that tier's
  "Wave mathematics" budget as planned by the shared batch planner. When it does not, the compiler MUST step down to
  the next row and record it, and MUST refuse with `.budget` if row 3 does not fit. Walkway samples and crown
  outlines are never reduced.
- **FR-R03G0404-008**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G0404-009**: Meshes that depend only on the level and detail row (the rocks, the stone parts, the storm
  part) MUST be built once and reused; a setting change MUST rebuild only the changed islands' crowns and the
  membranes of their bridges, and a tick change only the membranes.
- **FR-R03G0404-010**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row, tick) and each
  part's kind, index and mesh digest in order, and MUST be equal on the host, iOS 27.2 and iOS 26.5.
- **FR-R03G0404-011**: Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL
  context that made them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a
  failure MUST be reported with its reason with nothing partial drawn. The drawing MUST use the shared
  `PartMeshDrawing`, and the stills' coverage reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G0404-012**: Invalid inputs (a tier outside 0 … 3; a tick outside 0 … 6; a setting whose counts differ from
  the island count or whose index lies outside an island's lists) MUST be refused with a typed error carrying the
  reason code `r3-g04.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `HarmonicArchipelagoLevel` | valid: 2 … 8 islands, 1 … 8 bridges of 8, 16 or 32 segments, ≤ 24 stones (≤ 6 per bridge), ≤ 16 volumes |
| `settings` | `ArchipelagoSettings` | one mode index and one phase step per island, in range |
| `tick` | `Int` | 0 … 6 (the membrane hold) |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (island, membrane, stones, storm), index, mesh, colour role.
- **Scene snapshot**: the parts in order, the tier, the detail row, the tick, the bounding sphere and the digest.
- **Detail table**: per tier, the rock revolution segments, the strip sides and the sphere and capsule arc steps
  (clarification 4).
- **Level mesh cache**: the meshes that depend on the level only, keyed by level fingerprint and detail row.
- **Membrane strip (shared)**: `MeshShapes.strip` (clarification 3), a closed capped tube of elliptical section whose
  flat side faces a given up direction, along a list of points.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0404-001**: 100 % of the 100 curriculum levels compile at their start and target settings, tick 0, on tiers
  0 … 3 (800 scenes) with the right part counts.
- **SC-R03G0404-002**: 100 % of those scenes fit their tier's budget; tier-3 vertices are at most 60 % of tier-0
  vertices for every level.
- **SC-R03G0404-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G0404-004**: 100 % of membrane centre lines pass within 1e-9 world units of every walkway sample of their
  bridge, at the start and target settings and at all 7 ticks of every band-5 level.
- **SC-R03G0404-005**: 5 pinned scene digests (ha-001, ha-021, ha-041, ha-061, ha-081 at their target setting, tick 0,
  tier 0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's tunes gives one scene
  digest per step, equal on a second compile.
- **SC-R03G0404-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G0404-007**: At least 5 invalid inputs are refused with `r3-g04.scene`; 0 changes to the play fingerprint.
- **SC-R03G0404-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of tunes gives a sequence of settings; each scene is recompiled from them, so a replay shows the
  same scenes (digest per step).
- **Invalid action**: tunes are refused by the rule kernel (R03-G04-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G04-06 makes touchable.
- **Limits**: at most 8 islands, 8 bridges of 33 samples, 24 stones, 16 volumes; at most 8 + 8 + 8 + 1 = 25 parts, so
  25 draw calls, within the family's 48.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 262,144 vertices, at 64 bytes per CPU vertex at
  most 16.8 MB); the largest curriculum scene is expected far below it. GPU copies are released on a memory warning
  (FR-011).
- **Accessibility**: this feature has no controls or text; Reduce Motion is honoured by R03-G04-05 and R03-G04-07,
  since this scene takes the tick as an input and has no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A membrane drawn as a smooth spline through its samples overshoots between them and can seem to touch a storm the
   judge says it clears; the centre line is the judge's own polyline of samples, not an interpolation.
2. A crown drawn as a regular m-gon for mode m hides the phase step, since turning a regular polygon by a step of its
   symmetry maps it onto itself; the crown carries a key vertex that only the step turns.
3. The shared ribbon is an open surface: a membrane built with it fails closure validation; the membrane is a closed
   strip with thickness and end caps.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a scene above its tier's
budget; a mesh with boundary edges; a membrane whose centre line misses a walkway sample; a scene digest that differs
between platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared revolution,
extrusion, tube, sphere, capsule, merge, validation and batch-planning functions, not copy them. It is also rejected if
it adds a private copy of the coverage mask or of the part drawing, reuses another game's scene types, or keeps a
private helper another game would copy instead of lifting it to VisualCore.

## Exit gates

Host tests of the scene compiler and any lifted helper; the same tests on iOS 27.2 and 26.5 with equal digests; the
stills test on both simulators; the CI command locally; the API baseline (if VisualCore changes); the reference
regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoScene.swift` — snapshot, parts, detail
  table.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoSceneCompiler.swift` — the compiler and
  its cache.
- `Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoStillTests.swift` — stills.
- `Packages/VisualCore/Sources/VisualCoreScenes/MeshShapes+Strip.swift` and its tests in `VisualCoreScenesTests`,
  with the API baseline (clarification 3).
- Edits: `Package.swift` (the new targets).

## Assumptions

- The curriculum unit u = 16,384 grid units maps to 1 world unit; all curriculum anchors then lie within ±12.3 world
  units, and heights within 6 world units of the lowest island.
- The shared Lambert mesh drawing (clarification 5) is enough to prove geometry; glow and emissive colour are
  R03-G04-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
