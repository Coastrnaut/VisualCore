# Feature Specification: R03-G02-04 — Ripple Clockwork: procedural geometry scene compiler

**Feature Branch**: `r03-g02-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-04 (migration ledger, game feature of experience R03-G02) · FR-R03G0204-###,
SC-R03G0204-###, T-R03G0204-###

**Input**: the archived R03-G02-04 `/speckit-specify` prompt (round3.md line 2471) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: "nested spectral ripples cross floating gear rings". Math basis: sums of circular waves
u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and phases, and 3D path sampling.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G02 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G02. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer.** Geometry is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters
  of VisualCoreRendering. Lighting, emissive colour, the spectral ripple field and post-processing (the visual
  signature) belong to R03-G02-05; this feature draws its meshes with the shared unlit mesh drawing only, to prove the
  geometry.
- **Device-only items:** gesture feel, frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G02-02 (pass 2026-12-03): `RippleClockworkSolver` (minimal witness) and `RippleClockworkReplay` (digest,
    verify).
  - R03-G02-03 (pass 2026-12-03): the 100-level curriculum (rc-001 … rc-100), a bundled resource with a pinned digest;
    each entry has a level and a witness.
  - Earlier: R03-G02-01 `RippleClockworkLevel` and `RippleClockworkField` (`effectiveGears`, `position`, `cycle`: the
    512 exact tick positions of the particle, 1,024 grid units per world unit).
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`MeshBuilder`, `MeshBudget`,
  `MeshShapes.revolution`/`tube`, `MeshValidation`, `Mesh.digest`); R03-F06 `BatchPlanner` and the Round 3
  `FamilyBudget` table (family "Wave mathematics", tiers 0 … 3); the shared `MeshRenderer` of VisualCoreRendering for
  the stills; the scene, framing and still patterns of Harmonic Helix (R03-G01-04), copied in shape only.

## Clarifications

### Session 2026-12-03

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:

- `MeshShapes.tube(path:radius:sides:caps:closed:)` drops repeated consecutive points (and, for a closed loop, a last
  point equal to the first) and joins a closed tube's seam; a closed tube needs at least 3 distinct points.
- `MeshShapes.revolution(profile:segments:)` makes a pole vertex on the axis.
- `Mesh.validate(requireClosed:)` judges closure on the position-welded topology.
- `Mesh` has no transform.
- `RippleClockworkField.position(_:tick:)` takes 1 … 8 gears; `cycle` gives the 512 exact tick positions.
- `FamilyBudget.round3(.waveMathematics, tier:)` gives the four budgets; the catalog family of R03-G02 is "Wave
  mathematics".

- Q: How is each part's geometry represented and placed in the world? → A: each part is one mesh already in world
  coordinates (the compiler moves its vertices), drawn with the identity model matrix:
  - the path is one closed `MeshShapes.tube` through the 512 tick positions of `cycle` (grid ÷ 1,024);
  - gear i's ring is a closed `MeshShapes.tube` along its own orbit (A_i cos θ, A_i sin θ, V_i sin θ) ÷ 1,024 sampled
    at θ = 2πk / ring segments, translated to the exact chain position of the effective gears 0 … i − 1 at the tick
    (`position` of that prefix; the origin for gear 0);
  - node spheres, volume capsules and the particle marker come from `MeshShapes.revolution` of a pole-to-pole
    profile, capsules then turned onto the volume's axis.

  Rejected: per-part model matrices (instancing), which make the digest and the coverage reference depend on
  matrices; placing a ring at the full position minus its own gear (counterexample 2).
- Q: How large are the tubes and the marker, given that levels differ in size by a factor of ten? → A: sizes scale
  with the level's reach R = Σ_i (radius_i + |lift_i|) ÷ 1,024 world units, which depends on the level only:
  - path tube radius 0.8 % of R, at least 0.02 world units;
  - ring tube radius the smaller of 0.4 % of R and 10 % of the gear's own radius (A_i ÷ 1,024), so a small gear's
    ring never closes on itself;
  - particle marker radius 2.5 % of R;
  - a degenerate path (fewer than 3 distinct points) becomes a sphere of the marker radius at the first position.

  Rejected: fixed world radii as in Harmonic Helix, which would be invisible on the largest levels and swallow the
  smallest.
- Q: What detail does each quality tier use, and how does the compiler fall back when a scene is over budget? → A:
  - Tier detail table, as (path tube sides, ring segments × ring sides, sphere and capsule segments):
    - tier 0: 12, 48 × 8, 16;
    - tier 1: 10, 40 × 8, 12;
    - tier 2: 8, 32 × 6, 10;
    - tier 3: 6, 24 × 6, 8.
  - The 512 path points are never thinned, so every tier keeps every tick position on the centre line.
  - An over-budget scene steps down to the next tier's detail and records it; past tier 3's detail the scene is
    refused with `.budget` (`r3-g02.scene`).
  - Estimate for the largest shape (8 gears, 12 nodes, 16 volumes) at tier 0: about 42,000 vertices, far below
    262,144; tier 3 stays below 60 % of tier 0 because the path is 54 % at most and every other part falls further.
- Q: How are the GL stills captured and kept as evidence? → A:
  - Five curriculum levels are drawn: rc-001, rc-021, rc-041, rc-061 and rc-081, one per band.
  - Each is drawn at its witness setting, tick 0 and tier 0, off screen at 256 × 256 through the existing
    `RenderHost`, with a fixed camera that frames the scene's bounding sphere.
  - The test prints `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes the PNG
    files, which the lead commits under `docs/apps/ripple-clockwork/stills/<runtime>/`.
  - The coverage reference is a CPU rasterization of the same projected triangles. A covered pixel counts as drawn
    when a lit pixel lies within 1 px; "empty" means outside the covered mask dilated by 1 px (the rule Harmonic Helix
    settled on at implementation).
  - Colour roles (linear RGBA, drawn with the shared Lambert `MeshRenderer`): path (0.20, 0.85, 1.00, 1), gear
    (1.00, 0.80, 0.25, 1), node (0.30, 1.00, 0.55, 1), volume (0.60, 0.12, 0.12, 1), particle (0.95, 0.95, 0.95, 1);
    clear colour black.

  Rejected: pixel-exact golden images (GPU rasterization differs between runtimes); whole-app screenshots (the
  experience is not linked before X-R03-G02).
- Q: Where do the new pieces live, and which choices of the prompt do not apply to this feature? → A:
  - A new pure target, `RippleClockworkScene`, holds the compiler and cache and is host-testable. It depends on
    RippleClockworkCore, VisualCoreScenes and VisualCoreMath.
  - A new `RippleClockworkExperience` target holds the iOS-only GL drawing, which owns its `MeshRenderer`s, releases
    them on a memory warning or context loss and rebuilds them. It depends on the scene target and
    VisualCoreRendering.
  - Their test targets are `RippleClockworkSceneTests` (host and simulators) and `RippleClockworkExperienceTests`
    (simulators only).
  - Not in this feature, recorded as such: the spectral ripple heightfield, emission and glow (R03-G02-05); input
    model and gesture timing (R03-G02-06); persistence (R03-G02-08); the level catalog (unchanged from R03-G02-03);
    D3 resource caps, which come from the shared tier table, with no device claim.

  Rejected: putting the compiler in `RippleClockworkCore`, which would give the rule kernel a geometry dependency.

## Product meaning

The player sees each level as a small clockwork floating in space: a chain of gear rings, each turning on the rim of
the one before, carries a glowing particle along a closed looping path; target nodes hang where the particle must
pause at their ticks, and forbidden capsules sit where it must never pass. Turning a phase dial or switching a ratio
changes the whole path at once. This feature turns the game's exact truth (level, control setting, tick) into the
meshes that show it, so that what the player sees always matches what the rules judge. The meshes are made in code
from the level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well formed, and are
the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any level of the curriculum, at any control setting and tick, the compiler produces one scene: a closed tube along
the particle's 512-tick path, a ring for each gear placed on the chain at that tick, a sphere for each target node, a
capsule for each forbidden volume and a marker for the particle.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start setting and their witness setting, tick 0, on
every tier, and check the part counts against the level.

**Acceptance Scenarios**:

1. **Given** a level with g gears, n nodes and v volumes, **When** it is compiled, **Then** the scene holds 1 path
   tube, g gear rings, n node spheres, v volume capsules and 1 particle marker, each tagged with its part kind and
   index.
2. **Given** a change of tick only, **When** the scene is compiled again, **Then** the path tube, node and volume
   meshes are equal; only the gear rings and the particle marker move.
3. **Given** a setting and a tick, **When** compiled, **Then** the path tube's centre line passes through the 512 tick
   positions of `RippleClockworkField.cycle` (within 1e-9 world units) and the particle marker is centred on the
   position at that tick.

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

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; the path tube, gear rings, node
spheres, capsules and the marker are closed manifolds.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared mesh validation, closed required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each mesh is validated with closure required, **Then** the report is valid.
2. **Given** a path whose tick positions collapse to fewer than 3 distinct points after merging coincident
   neighbours, **When** compiled, **Then** its part is a closed sphere at the first position marked `degenerate`, and
   the part counts are unchanged.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, control setting, tick, tier); its digest is the same on the host and both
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

- A level with 1 gear and 1 node; a level with 8 gears, 12 nodes and 16 volumes (the largest shape).
- A gear with zero lift: its ring is a flat circle; with lift its orbit is an ellipse in a tilted plane, still closed.
- A volume of zero length (a sphere): its capsule degenerates to a sphere mesh, still closed.
- Consecutive tick positions that coincide (a slow, small path): they are merged before the tube is built.
- Ticks beyond the cycle (t = 10,000): positions repeat every 512 ticks, so the scene equals that of t mod 512.
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0204-001**: The compiler MUST be a pure function of (level, control setting, tick, tier) returning a scene
  snapshot: a list of parts (kind, index, mesh, colour role) and a digest. It MUST NOT read time, randomness, GPU
  state or UIKit.
- **FR-R03G0204-002**: The particle's path MUST become one closed round tube through all 512 tick positions of
  `RippleClockworkField.cycle` at the setting (converted at 1,024 grid units per world unit), coincident neighbours
  merged; the tube radius is 0.8 % of the level's reach R, at least 0.02 world units (clarification 2); a path with
  fewer than 3 distinct points becomes a sphere of the marker radius at the first position, marked `degenerate`.
- **FR-R03G0204-003**: Each gear i MUST become a closed ring tube along that gear's own orbit (A_i cos θ, A_i sin θ,
  V_i sin θ), centred at the exact position of the chain of gears 0 … i − 1 at the tick (the origin for gear 0), so
  that the last ring passes through the particle within rounding (2 grid units); its tube radius is the smaller of
  0.4 % of R and 10 % of A_i ÷ 1,024 (clarifications 1, 2).
- **FR-R03G0204-004**: Each target node MUST become a closed sphere at its centre with its radius.
- **FR-R03G0204-005**: Each volume MUST become a closed capsule between its end points with its radius; a zero-length
  volume becomes a sphere.
- **FR-R03G0204-006**: The particle MUST have a marker: a closed sphere centred on the exact position at the tick, its
  radius 2.5 % of the level's reach R (clarification 2).
- **FR-R03G0204-007**: Each tier 0 … 3 MUST have a detail table (tube sides, ring segments and sides, sphere and
  capsule segments) and the scene MUST fit that tier's "Wave mathematics" budget (vertices, draw calls, instances) as
  planned by the shared batch planner. When it does not, the compiler MUST step down to the next tier's detail and
  record the step, and MUST refuse with `.budget` if tier 3's detail does not fit. The 512 path points are never
  thinned. The detail rows are those of clarification 3.
- **FR-R03G0204-008**: Every mesh MUST pass the shared mesh validation with closure required.
- **FR-R03G0204-009**: Meshes that depend only on the level (nodes, volumes and each gear's ring shape before it is
  placed) MUST be built once per level and detail row and reused; the path tube is rebuilt only when the setting
  changes; a tick change only moves the rings and the marker.
- **FR-R03G0204-010**: The scene digest MUST be the SHA-256 of the parts' kind, index and mesh digests in order, and
  MUST be equal on the host, iOS 27.2 and iOS 26.5.
- **FR-R03G0204-011**: Compiling or drawing a scene MUST NOT change the play state (fingerprint unchanged). GPU copies
  of the meshes MUST belong to the GL context that made them; they MUST be released on a memory warning or context
  loss and rebuilt from the CPU scene; a failure MUST be reported with its reason and nothing partial drawn.
- **FR-R03G0204-012**: Invalid inputs (a setting with the wrong number of dial steps or ratio indices, a value out of
  range, a tier outside 0 … 3, a negative tick) MUST be refused with a typed error carrying the reason code
  `r3-g02.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `RippleClockworkLevel` | any valid level (1 … 8 gears, 1 … 12 nodes, 0 … 16 volumes) |
| `settings` | `ClockSettings` | one step per dial (0 … steps − 1), one index per selector (within `allowed`) |
| `tick` | `Int` | ≥ 0 (the scene of t equals that of t mod 512) |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (path, gear, node, volume, particle), index, mesh, colour role.
- **Scene snapshot**: the parts in order (path, gears, nodes, volumes, particle), the tier, the detail step and the
  digest.
- **Detail table**: per tier, path tube sides, ring segments and sides, sphere and capsule segments.
- **Level mesh cache**: the meshes that depend on the level only, keyed by level fingerprint and detail row.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0204-001**: 100 % of the 100 curriculum levels compile at their start and witness settings on tiers 0 … 3
  (800 scenes) with the right part counts.
- **SC-R03G0204-002**: 100 % of those scenes fit their tier's budget; tier-3 vertices are at most 60 % of tier-0
  vertices for every level (path points are never thinned).
- **SC-R03G0204-003**: 100 % of meshes validate as closed with no problem.
- **SC-R03G0204-004**: The path tube's centre line passes through 100 % of the 512 tick positions (within 1e-9 world
  units); the particle marker's centre equals the position at the tick; the last gear ring passes within 2 grid units
  of the particle.
- **SC-R03G0204-005**: 5 pinned scene digests (rc-001, rc-021, rc-041, rc-061 and rc-081 at their witness setting,
  tick 0, tier 0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each witness gives one scene
  digest per step, equal on a second compile.
- **SC-R03G0204-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G0204-007**: At least 5 invalid inputs are refused with `r3-g02.scene`; 0 changes to the play fingerprint.
- **SC-R03G0204-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of actions gives a sequence of (setting, tick); each scene is recompiled from them, so a replay
  shows the same scenes (digest per step).
- **Invalid action**: actions are refused by the rule kernel (R03-G02-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G02-06 makes touchable.
- **Limits**: 512 path points, at most 8 gears, 12 nodes and 16 volumes per level; vertex budget per tier as above.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 262,144 vertices, at 64 bytes per CPU vertex at
  most 16 MB); the largest curriculum scene is estimated well under that. GPU copies are released on a memory
  warning (FR-011).
- **Colour roles** (clarification 4, linear RGBA): path (0.20, 0.85, 1.00, 1), gear (1.00, 0.80, 0.25, 1), node
  (0.30, 1.00, 0.55, 1), volume (0.60, 0.12, 0.12, 1), particle (0.95, 0.95, 0.95, 1); clear colour black.
- **Accessibility**: this feature has no controls or text. Reduce Motion is honoured by the caller, which holds the
  tick still (R03-G02-07); the compiler only takes the tick as input.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A closed tube built from the 512 points without merging can meet two equal consecutive points (a small, slow
   gear chain rounds to the same grid point) and make zero-area triangles; coincident neighbours are merged first.
2. A ring placed at the rounded full position minus the gear's own contribution, instead of the exact chain of the
   gears before it, drifts from the particle by the rounding of every gear; the centre is the exact prefix position.
3. A capsule built from two open hemispheres and an open cylinder leaves seams with boundary edges; it must be one
   closed mesh.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a scene above its tier's
budget; a mesh with boundary edges; a path tube that misses a tick position; a scene digest that differs between
platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared tube,
revolution, validation and batch-planning functions, not copy them; a new mesh primitive goes to VisualCoreScenes only
with tests and an API baseline update. It is also rejected if it reuses Harmonic Helix's scene types: the two games
share only the shared features.

## Exit gates

Host tests of the scene compiler; the same tests on iOS 27.2 and 26.5 with equal digests; the stills test on both
simulators; CI command locally; the reference regression in two chunks if VisualCore changes; docs check; script tests;
converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkScene.swift` — the snapshot, parts, detail table.
- `Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkSceneCompiler.swift` — the compiler and cache.
- `Packages/ExperiencesRound03/RippleClockwork/Scene/ClockSceneFraming.swift` — the camera of the stills.
- `Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkGeometryDrawing.swift` — iOS: draws the
  snapshot with the shared mesh renderer and owns the GPU copies.
- `Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkStillTests.swift` — simulator stills.
- `Packages/ExperiencesRound03/Package.swift` — the new targets.

## Assumptions

- The world scale is 1,024 grid units per world unit (R03-G02-01).
- The shared unlit mesh drawing is enough to prove geometry; lighting and the ripple field are R03-G02-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
