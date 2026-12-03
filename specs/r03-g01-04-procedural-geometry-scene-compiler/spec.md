# Feature Specification: R03-G01-04 — Harmonic Helix: procedural geometry scene compiler

**Feature Branch**: `r03-g01-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-04 (migration ledger, game feature of experience R03-G01) · FR-R03G0104-###,
SC-R03G0104-###, T-R03G0104-###

**Input**: the archived R03-G01-04 `/speckit-specify` prompt (round3.md line 1406) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: "spinning luminous helices form a suspended braid". Math basis: integer harmonic sums and 3D
path sampling.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G01 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G01. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer.** Geometry is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters
  of VisualCoreRendering. Lighting, emissive colour and post-processing (the visual signature) belong to R03-G01-05;
  this feature draws its meshes with the shared unlit mesh drawing only, to prove the geometry.
- **Device-only items:** gesture feel, frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G01-02 (pass 2026-12-03): `HarmonicHelixSolver` (minimal witness) and `HarmonicHelixReplay` (digest, verify).
  - R03-G01-03 (pass 2026-12-03): the 100-level curriculum, a bundled resource with a pinned digest; each entry has a
    level and a witness.
  - Earlier: R03-G01-01 `HarmonicHelixLevel`, `HarmonicHelixField.samples` (the grid points of a spiral at a dial
    setting and spin tick, 1,024 grid units per world unit).
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`MeshBuilder`, `MeshBudget`,
  `CurveSamples`, `CurveMeshes.tube`, `MeshShapes.revolution`/`tube`, `MeshValidation`, `Mesh.digest`); R03-F06
  `BatchPlanner` and the Round 3 `FamilyBudget` table (family "Wave mathematics", tiers 0 … 3); the shared
  `MeshRenderer` of VisualCoreRendering for the stills.

## Clarifications

### Session 2026-12-03

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:

- `CurveMeshes.tube(samples:radius:sides:caps:)` puts a fan cap at each end of an open curve.
- `MeshShapes.tube(path:radius:sides:caps:closed:)` builds a closed tube along a closed path.
- `MeshShapes.revolution(profile:segments:)` makes a pole vertex on the axis.
- `Mesh.validate(requireClosed:)` judges closure on the position-welded topology, so texture seams are not boundary
  edges.
- `Mesh` has no transform.
- `MeshRenderer` draws one mesh with Lambert lighting and a flat colour.
- `RenderHost` renders off screen and reads back RGBA8.
- `StillImageEncoder` writes PNG.
- `FamilyBudget.round3(.waveMathematics, tier:)` gives the four budgets.

- Q: How is each part's geometry represented and placed in the world? → A: each part is one mesh already in world
  coordinates (the compiler moves and turns its vertices), drawn with the identity model matrix:
  - spiral tubes come from `CurveMeshes.tube` with caps along the samples;
  - ring tori are a closed `MeshShapes.tube` along a circle in the plane z = centre.z;
  - capsules and spheres come from `MeshShapes.revolution` of a pole-to-pole profile, then turned onto the volume's
    axis.

  Rejected:
  - unit meshes with per-part model matrices (instancing), which saves little for at most 16 capsules and makes the
    digest and the coverage reference depend on matrices;
  - a new torus or capsule primitive in VisualCoreScenes, which would need an API change that the shared tube and
    revolution already cover.
- Q: What detail does each quality tier use, and how does the compiler fall back when a scene is over budget? → A:
  - Tier detail table, as (tube sides, ring segments × ring sides, capsule segments):
    - tier 0: 12, 48 × 8, 16;
    - tier 1: 10, 40 × 8, 12;
    - tier 2: 8, 32 × 6, 10;
    - tier 3: 6, 24 × 6, 8.
  - Spiral samples are never thinned, so every tier keeps the exact centre line.
  - An over-budget scene steps down to the next tier's detail and records it.
  - Past tier 3's detail the scene is refused with `.budget` (`r3-g01.scene`).
  - Consequently SC-002 bounds tier 3 at 60 %, not 30 %, of tier 0's vertices. Rejected: thinning samples, which
    would break the centre-line guarantee that keeps the picture equal to the judged spiral.
- Q: Which normals and colours does this feature draw with, given that lighting is R03-G01-05? → A:
  - Normals are the smooth normals of the shared builders.
  - Every part has a colour role. The stills draw each role in a fixed flat colour with the shared Lambert
    `MeshRenderer`:
    - spiral 0 cyan, spiral 1 magenta, spiral 2 gold;
    - rings white;
    - volumes dim red;
    - markers white.
  - Emission, glow and post-processing wait for R03-G01-05.

  Rejected: writing the game's own shaders now, which would duplicate R03-G01-05.
- Q: How are the GL stills captured and kept as evidence? → A:
  - Five curriculum levels are drawn: hh-001, hh-021, hh-041, hh-061 and hh-081, one per band.
  - Each is drawn at its witness setting, tick 0 and tier 0, off screen at 256 × 256 through the existing
    `RenderHost`.
  - A fixed camera frames the scene's bounding sphere.
  - The test prints `PROBE still <id> <runtime> sha256=<hex>`.
  - With `VC_WRITE_STILLS=<folder>` it also writes the PNG files. The lead commits them under
    `docs/apps/harmonic-helix/stills/<runtime>/`.
  - The coverage reference is a CPU rasterization of the same projected triangles. A covered pixel counts as drawn
    when a lit pixel lies within 1 px; "empty" means outside the mask dilated by 1 px. (Revised at implementation,
    2026-12-03: the first rule, the mask eroded by 1 px, left no pixel to judge, because tubes and rings are only
    1–2 px wide at this framing.)

  Rejected:
  - pixel-exact golden images, because GPU rasterization rules differ between runtimes;
  - screenshots of the whole app, because the experience is not linked before X-R03-G01.
- Q: Where do the new pieces live, and which choices of the prompt do not apply to this feature? → A:
  - A new pure target, `HarmonicHelixScene`, holds the compiler and cache and is host-testable. It depends on
    HarmonicHelixCore, VisualCoreScenes and VisualCoreMath.
  - A new `HarmonicHelixExperience` target holds the iOS-only GL drawing, which owns its `MeshRenderer`s, releases
    them on a memory warning or context loss and rebuilds them. It depends on the scene target and
    VisualCoreRendering.
  - Their test targets are `HarmonicHelixSceneTests` (host and simulators) and `HarmonicHelixExperienceTests`
    (simulators only).
  - The following do not apply here and are recorded as such:
    - input model and camera or gesture timing (R03-G01-06);
    - persistence (R03-G01-08);
    - the level catalog (unchanged from R03-G01-03);
    - D3 resource caps, which come from the shared tier table, with no device claim.

  Rejected: putting the compiler in `HarmonicHelixCore`, which would give the rule kernel a geometry dependency and
  blur the line between truth and picture.

## Product meaning

The player sees each level as a small suspended sculpture: one to three luminous spirals that rise and turn, the rings
they must thread in order, and the forbidden volumes they must not touch. Turning a dial changes a spiral's shape; the
spin animates every spiral around its axis. This feature turns the game's exact truth (level, dial setting, spin tick)
into the meshes that show it, so that what the player sees always matches what the rules judge. The meshes are made in
code from the level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well formed,
and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any level of the curriculum, at any dial setting and spin tick, the compiler produces one scene: a tube along each
spiral, a ring for each ring, a capsule for each forbidden volume, and a marker at the start of each spiral.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start setting and their witness setting, tick 0, on
every tier, and check the part counts against the level.

**Acceptance Scenarios**:

1. **Given** a level with s spirals, r rings and v volumes, **When** it is compiled, **Then** the scene holds s spiral
   tubes, r ring tori, v volume capsules and s start markers, each tagged with its part kind and index.
2. **Given** a dial setting that changes one spiral, **When** the scene is compiled again, **Then** only that spiral's
   tube changes; ring, volume and marker meshes are equal.
3. **Given** spin tick t and t + hold, **When** compiled, **Then** the spiral tubes follow `HarmonicHelixField.samples`
   at those ticks (each tube's centre line passes through the sample points within 1e-9 world units).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan of the scene stays within the
"Wave mathematics" budget of that tier, and the vertex count falls as the tier rises.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts.
3. **Given** a level whose geometry would exceed the budget at the tier's detail, **When** compiled, **Then** the
   compiler steps down to the next tier's detail until it fits and records the step; it never drops a part.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; rings, capsules, markers and spiral
tubes (with end caps) are closed manifolds.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared mesh validation, closed required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each mesh is validated with closure required, **Then** the report is valid.
2. **Given** a spiral whose samples all coincide (zero amplitudes and zero rise are impossible, so this needs fewer
   than 2 distinct points after merging), **When** compiled, **Then** its part is a closed sphere of radius 0.12 at
   that point marked `degenerate`, and the part counts are unchanged.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, dial setting, spin tick, tier); its digest is the same on the host and both
simulators, and compiling it never changes the game state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The compiled meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as
evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames, not mock-ups.

**Independent Test**: draw 5 curriculum levels (one per band) at their witness setting, tick 0, tier 0, off screen at
a fixed size; save each frame as a PNG with its SHA-256; check coverage against a CPU projection of the same meshes.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the pixels the CPU
   projection marks as covered by a part have a non-background pixel within 1 px, and at most 2 % of the pixels
   farther than 1 px from any covered pixel are non-background.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the scene reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- A level with 1 spiral and no volume; a level with 3 spirals, 6 rings and 16 volumes (the largest shape).
- A volume of zero length (a sphere): its capsule degenerates to a sphere mesh, still closed.
- A ring whose radius is at the minimum: the torus keeps a minor radius below its major radius.
- Spin ticks far beyond the hold (t = 10,000): samples are periodic in the spin, so the scene is finite and valid.
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0104-001**: The compiler MUST be a pure function of (level, dial setting, spin tick, tier) returning a
  scene snapshot: a list of parts (kind, index, mesh, colour role) and a digest. It MUST NOT read time, randomness,
  GPU state or UIKit.
- **FR-R03G0104-002**: Each spiral MUST become a capped round tube of radius 0.12 world units (clarification 1)
  along all of its
  `HarmonicHelixField.samples` points at the setting and tick, converted at 1,024 grid units per world unit.
- **FR-R03G0104-003**: Each ring MUST become a closed torus around its centre in the plane z = centre.z, with major
  radius equal to the ring radius (world units) and minor radius 6 % of the major radius, at least 0.02 world units
  and below the major radius (clarification 1).
- **FR-R03G0104-004**: Each volume MUST become a closed capsule between its end points with its radius; a zero-length
  volume becomes a sphere.
- **FR-R03G0104-005**: Each spiral MUST have a start marker: a closed sphere of radius 0.3 world units centred on its
  first sample.
- **FR-R03G0104-006**: Each tier 0 … 3 MUST have a detail table (tube sides, ring segments, capsule segments) and the
  scene MUST fit that tier's "Wave mathematics" budget (vertices, draw calls, instances) as planned by the shared
  batch planner. When it does not, the compiler MUST step down to the next tier's detail and record the step, and MUST
  refuse with `.budget` if tier 3's detail does not fit (clarification 2).
- **FR-R03G0104-007**: Every mesh MUST pass the shared mesh validation with closure required.
- **FR-R03G0104-008**: Meshes that depend only on the level (rings and volumes) MUST be built once per level and detail
  row and reused across dial settings and ticks; a spiral's tube and its start marker (which sits on the spiral's first
  sample) are rebuilt only when that spiral's dials or the tick change (implementation note 2026-12-03).
- **FR-R03G0104-009**: The scene digest MUST be the SHA-256 of the parts' kind, index and mesh digests in order, and
  MUST be equal on the host, iOS 27.2 and iOS 26.5.
- **FR-R03G0104-010**: Compiling or drawing a scene MUST NOT change the play state (fingerprint unchanged).
- **FR-R03G0104-011**: GPU copies of the meshes MUST belong to the GL context that made them; they MUST be released on
  a memory warning or context loss and rebuilt from the CPU scene; a failure MUST be reported with its reason and
  nothing partial drawn.
- **FR-R03G0104-012**: Invalid inputs (a dial setting of the wrong length or out of range, a tier outside 0 … 3, a
  negative tick) MUST be refused with a typed error carrying the reason code `r3-g01.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `HarmonicHelixLevel` | any valid level (1 … 3 spirals, rings, 0 … 16 volumes) |
| `steps` | `[Int]` | one per dial, each 0 … steps − 1 |
| `spinTick` | `Int` | ≥ 0 |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (spiral, ring, volume, marker), index, mesh, colour role (spiral i, ring, volume, marker).
- **Scene snapshot**: the parts in order (spirals, rings, volumes, markers), the tier, the detail step and the digest.
- **Detail table**: per tier, tube sides, samples per segment, ring segments and capsule segments.
- **Level mesh cache**: the meshes that depend on the level only, keyed by level fingerprint and tier.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0104-001**: 100 % of the 100 curriculum levels compile at their start and witness settings on tiers 0 … 3
  (800 scenes) with the right part counts.
- **SC-R03G0104-002**: 100 % of those scenes fit their tier's budget; tier-3 vertices are at most 60 % of tier-0
  vertices for every level (samples are never thinned; clarification 2).
- **SC-R03G0104-003**: 100 % of meshes validate as closed with no problem.
- **SC-R03G0104-004**: Spiral tube centre lines pass through 100 % of the sample points (within 1e-9 world units).
- **SC-R03G0104-005**: 5 pinned scene digests (hh-001, hh-021, hh-041, hh-061 and hh-081 at their witness setting,
  tick 0, tier 0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each witness gives one scene
  digest per step, equal on a second compile.
- **SC-R03G0104-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256 (clarification 4).
- **SC-R03G0104-007**: At least 5 invalid inputs are refused with `r3-g01.scene`; 0 changes to the play fingerprint.
- **SC-R03G0104-008**: Compiling one tier-0 scene of the largest level takes under 50 ms on the host (measured and
  printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of actions gives a sequence of (setting, tick); each scene is recompiled from them, so a replay
  shows the same scenes (digest per step).
- **Invalid action**: actions are refused by the rule kernel (R03-G01-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G01-06 makes touchable.
- **Limits**: at most 3 spirals × 512 samples, 6 rings, 16 volumes per level; vertex budget per tier as above.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 262,144 vertices). At 64 bytes per CPU vertex
  (position, normal and texture coordinate as Double) that is at most 16 MB; the largest curriculum scene is
  estimated at about 30 k vertices (about 2 MB). GPU copies are released on a memory warning (FR-011).
- **Colour roles** (clarification 3, linear RGBA): spiral 0 (0.20, 0.85, 1.00, 1), spiral 1 (1.00, 0.30, 0.85, 1),
  spiral 2 (1.00, 0.80, 0.25, 1), ring (0.95, 0.95, 0.95, 1), volume (0.60, 0.12, 0.12, 1), marker (0.95, 0.95,
  0.95, 1); clear colour black.
- **Accessibility**: this feature has no controls or text. Reduce Motion is honoured by the caller, which holds the
  spin tick still (R03-G01-07); the compiler only takes the tick as input.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A torus whose minor radius equals its major radius self-intersects at the centre; the minor radius is bounded.
2. A tube along coincident samples makes zero-area triangles; coincident samples are merged before the tube is built.
3. A capsule built from two open hemispheres and an open cylinder leaves seams with boundary edges; it must be one
   closed mesh.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a scene above its tier's
budget; a mesh with boundary edges; a scene digest that differs between platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared tube,
revolution, validation and batch-planning functions, not copy them; a new mesh primitive goes to VisualCoreScenes only
with tests and an API baseline update.

## Exit gates

Host tests of the scene compiler; the same tests on iOS 27.2 and 26.5 with equal digests; the stills test on both
simulators; CI command locally; the reference regression in two chunks if VisualCore changes; docs check; script tests;
converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixScene.swift` — the snapshot, parts, detail table.
- `Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixSceneCompiler.swift` — the compiler and cache.
- `Packages/ExperiencesRound03/HarmonicHelix/Scene/HelixSceneFraming.swift` — the camera of the stills.
- `Packages/ExperiencesRound03/HarmonicHelix/SceneTests/HarmonicHelixSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/HarmonicHelix/Experience/HarmonicHelixGeometryDrawing.swift` — iOS: draws the
  snapshot with the shared mesh renderer and owns the GPU copies (clarification 5).
- `Packages/ExperiencesRound03/HarmonicHelix/ExperienceTests/HarmonicHelixStillTests.swift` — simulator stills.
- `Packages/ExperiencesRound03/Package.swift` — the new targets.

## Assumptions

- The world scale is 1,024 grid units per world unit (R03-G01-01); rise along +z.
- The shared unlit mesh drawing is enough to prove geometry; lighting is R03-G01-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
