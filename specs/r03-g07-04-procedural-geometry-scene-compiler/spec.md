# Feature Specification: R03-G07-04 — Bessel Fountain: procedural geometry scene compiler

**Feature Branch**: `r03-g07-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-04 (migration ledger, game feature of experience R03-G07) · FR-R03G0704-###,
SC-R03G0704-###, T-R03G0704-###

**Input**: the archived R03-G07-04 `/speckit-specify` prompt (round3.md) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: concentric liquid-looking waves form a glowing tower; analytic oscillators, Fourier curve meshes,
interference heightfields and emissive colour. Math basis of this game (R03-G07-01): the fountain's height at ring k
is h(k) = Σ level · D_R(mode, k) over the slots, from the shared drum-mode table, in integer units of 1/1024.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G07 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G07. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer.** Geometry is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters
  of VisualCoreRendering. Liquid shading, emissive glow, ripples and animation (the visual signature) belong to
  R03-G07-05; this feature draws its meshes with the shared Lambert part drawing only, to prove the geometry.
- **Device-only items:** frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G07-02 (pass 2026-12-06): `BesselFountainSolver` (fewest-step witness in a pump-safe order, uniqueness
    certificate over the adjustable space) and `BesselFountainReplay` (digest, actions, verify, certificate check).
  - R03-G07-03 (pass 2026-12-06): the 100-level curriculum (bf-001 … bf-100, five bands of 20), a bundled resource
    with a pinned digest; each entry has a level, its target setting and its witness steps.
  - Earlier: R03-G07-01 `BesselFountainLevel` (a basin of R = 8, 12 or 16 rings; a level limit L 1 … 3; a pump
    P 1 … 12 bounding Σ |level|; 1 … 4 slots, each fixed, amplitude-only or full, with its allowed modes, mode and
    level; 1 … R + 1 crowns, each a window low … high at one ring; 0 … 8 lids, each a ceiling over rings first … last),
    `BesselFountainBasin` (`heights`, `judge`), `BesselFountainPuzzle` (`isBoard`) and `BesselFountainPlay`.
- **Shared features reused (never forked):** R03-F04 geometry in VisualCoreScenes (`Mesh.revolution`, `Mesh.merged`,
  `Mesh.sphere`, `Mesh.translated(by:)` (MeshPlacement.swift), `Mesh.bevelledBox`, `Mesh.validate`,
  `Mesh.digest`, `MeshBounds.sphere(enclosing:)`, `SphereFraming`); the scene helpers lifted in R03-G05-04 and
  R03-G06-04 (`SceneMeshBuild`, `SceneRowPlan`, `MeshOutline`); R03-F06 `BatchPlanner` and the Round 3 `FamilyBudget`
  table (family "Wave mathematics", tiers 0 … 3); the shared `ProjectedCoverage` (VisualCoreScenes) and
  `PartMeshDrawing` (VisualCoreRendering); the scene and still patterns of Gradient Locksmith (R03-G06-04).
- **Reuse rule (owner ruling 2026-12-03: maximal logic in VisualCore):** any helper that a second game would copy goes
  to VisualCore with tests and an API baseline update; a helper that only this game needs stays in the game.

## Clarifications

### Session 2026-12-06

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:
- `Mesh.revolution(profile:segments:budget:)` turns a (radius, height) profile about +y, reverses a clockwise profile
  (shoelace over the profile closed along the axis), makes a point with radius ≤ 1e-9 one pole vertex, joins
  consecutive points only (no wrap from the last point to the first) and duplicates the seam vertex of each ring.
- `Mesh.sphere(centre:radius:segments:budget:)` (MeshPlacement.swift) is closed with (2s + 1)² vertices;
  `Mesh.bevelledBox(size:radius:segments:budget:)` is closed after welding by position; `Mesh.merged`
  concatenates.
- `SceneMeshBuild.closed(_:as:_:)` builds and validates a part with closure required; `SceneRowPlan.firstFitting(from:
  rowCount:budget:as:mesh:parts:)` steps down detail rows until the batch plan fits.
- The "Wave mathematics" budgets are (instances, draw calls, vertices) tier 0: 4,096, 48, 262,144; tier 1: 2,457,
  48, 157,286; tier 2: 1,433, 48, 91,750; tier 3: 819, 48, 52,428.
- `DrumModes`: every row starts at 1,024 (ring 0, the centre) and ends at 0 (ring R, the fixed rim), so h(R) = 0 for
  every setting; |h| ≤ 12 · 1,024 = 12,288 (R03-G07-01). The curriculum's heights and windows lie in −7,264 … 7,296;
  its largest level has 16 rings, 4 slots, 6 crowns, 4 lids and pump 10.
- `BesselFountainBasin.judge(level, setting:)` gives `heights` (rings 0 … R), `crowns` (crown, height, passed),
  `lidContacts` (`lidContact(lid:ring:)` in lid, then ring order) and `pumpUsed`; `BesselFountainPuzzle(level:)
  .isBoard(_:)` is the board test.

- Q: Where does the basin sit in world space? → A: y up, the rest plane y = 0 centred on the origin. Ring k lies at
  radius 0.25 k (ring 16 at 4.00); a height of h units lies at y = h · 0.25 ÷ 1,024 (the largest |h|, 12,288, at
  ±3.00). Directions around the basin are angles θ clockwise from north (−z): world x = r sin θ, z = −r cos θ.
  Rejected: radii scaled to the ring count (equal rings would differ between levels); heights scaled per level (equal
  crests would differ).
- Q: Which meshes make the basin, the fountain, the crowns and the lids? → A: all are solids of revolution about the
  axis; a profile that does not touch the axis repeats its first point at its end, so its last ring meets its first
  (a closed band):
  - **Basin:** the rim hoop, the band of the rectangle r_R + 0.05 … r_R + 0.25 × y −0.20 … 0.20 (no floor: the
    membrane spans the hoop).
  - **Fountain:** a sheet 0.04 thick: from the pole (0, y₀ − 0.04) out along (r_k, y_k − 0.04) for k = 0 … R, up to
    (r_R, y_R) and back along (r_k, y_k) for k = R … 0 to the pole (0, y₀), with y_k the scaled h(k); straight between
    rings. The top row at ring k is exactly (r_k, y_k).
  - **Crown:** the band r_k − 0.05 … r_k + 0.05 × low − 0.01 … high + 0.01 (world heights), so an exact crown is 0.02
    high; on ring 0 the solid column 0 … 0.05 × the same heights.
  - **Lid:** the slab r_first − 0.10 … r_last + 0.10 × c … c + 0.05 for c the scaled ceiling; from the axis when
    first = 0.
  Rejected: a smooth sheet between rings (counterexample 1); a basin floor below −3.00 (it would double the scene's
  height for nothing the player judges); crowns as rings of spheres (no window height to see).
- Q: What does an emitter look like, and where does it stand? → A: slot i stands at radius 4.80 and θ = π ÷ 4 + i π ÷ 2
  (north-east, south-east, south-west, north-west), outside the largest hoop (4.25). One merged part:
  - **Plinth:** the solid cylinder of radius 0.36 and height b: fixed 0.10, amplitude 0.16, full 0.28.
  - **Lock (fixed):** a bevelled box 0.24 on each side (bevel 0.04) on the plinth; no column.
  - **Column (amplitude, full):** a solid cylinder of radius 0.03 from b to b + 0.14 L + 0.08, so its length shows L.
  - **Mode beads:** m spheres of radius 0.06 on the circle of radius 0.24 at height b + 0.06, the first towards
    north, evenly spaced.
  - **Level beads:** |ℓ| beads on the column (on the lock for fixed slots) at heights top + 0.14 j for j = 1 … |ℓ|:
    spheres of radius 0.06 for ℓ > 0, discs of radius 0.09 and height 0.03 for ℓ < 0.
  Rejected: colour for the sign or the kind (counterexample 2); emitters inside the basin (they would cross the
  sheet).
- Q: What does the pump gauge look like, and what detail does each tier use, and does it fit? → A:
  - **Pump:** P bevelled boxes 0.30 × h × 0.30 (bevel 0.04) at radius 5.60, tile j at θ = (j − (P − 1) ÷ 2) · 0.09
    around north, standing on y = 0; the first Σ |level| tiles are used (h 0.40), the others unused (h 0.12).
  - **Detail rows** (revolution segments, sphere segments, bevel segments): tier 0: 64, 6, 3; tier 1: 48, 5, 2; tier 2:
    32, 4, 2; tier 3: 24, 3, 1.
  - **Estimate** for the largest level the rules allow (16 rings, 17 crowns, 8 lids, 4 full slots with 5 mode beads
    and 3 level beads each, pump 12) at tier 0: about 2,200 (fountain) + 5,600 (crowns) + 2,700 (lids) + 300 (rim) +
    7,200 (emitters) + 1,800 (pump) ≈ 20,000 vertices, below tier 3's 52,428; the step-down exists for safety and is
    tested with a reduced budget. Rejected: a fixed share of vertices per tier.
- Q: Where do the pieces live, how are stills captured, and which helpers move to VisualCore? → A:
  - A new pure target `BesselFountainScene` (host-testable; it depends on BesselFountainCore, VisualCoreScenes and
    VisualCoreMath) holds the snapshot, detail table, compiler and level cache.
  - A new iOS target `BesselFountainExperience` holds the drawing on the shared `PartMeshDrawing`, with test targets
    `BesselFountainSceneTests` (host and simulators) and `BesselFountainExperienceTests` (simulators).
  - Stills: bf-001, bf-021, bf-041, bf-061 and bf-081 at their target settings, tier 0, drawn off screen at 256 × 256
    with `SphereFraming.authoredCamera` of the scene's bounding sphere. The test prints
    `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed under
    `docs/apps/bessel-fountain/stills/<runtime>/`. Coverage uses the shared `ProjectedCoverage`. Colour roles (linear
    RGBA, shared Lambert `MeshRenderer`, clear black): rim (0.75, 0.80, 0.90, 1), fountain (0.55, 0.80, 1.00, 1),
    crowns (1.00, 0.85, 0.45, 1), lids (0.85, 0.85, 0.95, 1), emitters (0.80, 0.86, 1.00, 1), pump (1.00, 1.00, 1.00,
    1).
  - The digest header is "bf-scene 1\n<tier> <detail row>\n".
  - The closed band of revolution (a rectangle between two radii and two heights, or a column on the axis) is used by
    the rim, crowns and lids here and is generic for any round scene; the plan decides with the round-three copy
    check, and any helper a second game would copy moves with tests and an API baseline update.

## Product meaning

The player looks across a round basin. Its floor is a drum membrane: the sum of the chosen radial modes lifts or
lowers it ring by ring, and the raised water forms the fountain's tower. Around the basin stand the emitters, one per
slot, whose shapes say what each one may change: a fixed emitter is locked, an amplitude emitter carries a level
column, a full emitter also carries a taller stand for its mode. Glowing crowns float at the rings where the fountain
must pass a window, and lids hang over the rings it must not reach. A pump gauge shows how much of the pump the
setting uses. This feature turns the game's exact truth (level and setting) into the meshes that show it, and records
with every ring its exact height, with every crown whether it is passed and with every lid whether it is touched, so
what the player sees always matches what the judge decides. The meshes are made in code from the level's numbers,
stay inside a fixed vertex budget on every quality tier, are closed and well formed, and are the same on every
platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any curriculum level at any board setting, the compiler produces one scene: the basin, the fountain, the crowns,
the lids (when the level has any), one emitter per slot and the pump gauge.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier and check
the part counts, crown, lid, emitter and pump-tile counts against the level.

**Acceptance Scenarios**:

1. **Given** a level of N slots, C crowns and D lids, **When** it is compiled, **Then** the scene holds 1 basin part,
   1 fountain part, 1 crown part holding C sleeves, 1 lid part holding D slabs when D > 0 (none when D = 0), N emitter
   parts in slot order and 1 pump part holding P tiles, each tagged with its kind and index, in that order.
2. **Given** a setting, **When** compiled, **Then** the fountain part records the height of every ring 0 … R equal to
   `BesselFountainBasin.heights`, and its sheet passes through those exact heights at those exact radii.
3. **Given** one step of one slot, **When** the scene is compiled again, **Then** only the fountain, that slot's
   emitter, the pump part (when Σ |level| changes) and the crown and lid records may differ; the basin, crown and lid
   meshes and every other emitter are equal.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Wave mathematics"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, sleeves, slabs, beads and tiles.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a ring height, a sleeve, a slab, a bead or a tile.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** an exact crown (low = high) and a crown on ring 0 (the axis), **When** compiled, **Then** each sleeve is a
   closed solid of non-zero size, and the crown part is closed after merging.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded height, crown state, lid state and pump
use equals `judge`.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a setting s, **When** compiled, **Then** the fountain's ring heights equal `heights(level, setting: s)`,
   each crown record (ring, low, high, height, passed) equals `judge(level, setting: s).crowns`, each lid record
   (first, last, ceiling, touched) agrees with `judge(...).lidContacts`, and the pump record equals `pumpUsed`.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames.

**Independent Test**: draw 5 curriculum levels (one per band) at their target settings, tier 0, off screen at a fixed
size; save each frame as a PNG with its SHA-256; check coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- The smallest level (8 rings, 1 amplitude slot, 1 crown, no lid, pump 1): basin, fountain, crowns, 1 emitter, pump:
  5 parts.
- The largest curriculum level (16 rings, 4 slots, 6 crowns, 4 lids, pump 10): 1 + 1 + 1 + 1 + 4 + 1 = 9 parts; the
  largest level the rules allow (16 rings, 4 slots, 17 crowns, 8 lids, pump 12) also has 9 parts.
- An exact crown (low = high, allowed after a repair): the sleeve gets a fixed minimum visible height around the
  window while its record keeps the exact window.
- A crown or lid at ring 0 (the axis): a solid column or a disc slab instead of a ring, closed at the axis.
- A trough (a negative crown, bands 4–5) or a fountain below the rest level: the sheet goes below the rest plane (at
  most to y = −3.00); the basin is a rim hoop with no floor, so nothing stands in its way.
- Two lids over overlapping rings at different ceilings: two slabs in one lid part that share no position (they may
  interpenetrate when the ceilings are under 205 units apart; research D4). Lids of one ceiling over overlapping
  rings, which the level allows, share one slab over the union of their rings and keep one record each.
- Level 0 on a slot: its emitter carries no level bead; a negative level shows flat discs, a positive one spheres.
- A setting that is not a board of the level (`BesselFountainPuzzle.isBoard` false: wrong slot count, a moved fixed
  slot, an amplitude slot off its mode, a full slot's mode outside its list, a level beyond ±L or Σ |level| over the
  pump): refused as `.setting` (the picture never shows a state the play could not hold).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0704-001**: The compiler MUST be a pure function of (level, setting, tier) returning a scene snapshot: the
  parts in order (basin, fountain, crowns, lids when present, emitters in slot order, pump), each with kind, index,
  mesh and colour role, plus the ring heights, each crown's and each lid's state, each slot's term, the pump use, the
  tier, the detail row used, the bounding sphere and a digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G0704-002**: World positions MUST put the basin's rest plane at y = 0 centred on the origin, y up, ring k at
  a fixed radius by ring index independent of the level, and heights at one fixed scale, so equal rings and equal
  heights look equal in every level: ring k at radius 0.25 k, a height of h units at y = h · 0.25 ÷ 1,024
  (Clarifications).
- **FR-R03G0704-003**: The fountain MUST be one closed part whose upper surface passes through the exact point
  (radius of ring k, scaled h(k)) for every ring 0 … R and is straight between neighbouring rings (no invented
  heights between rings), a thin closed sheet of revolution about the axis.
- **FR-R03G0704-004**: Each crown MUST become a closed sleeve around its ring (a solid column on ring 0) spanning its
  window low … high in world height, with a fixed minimum visible height for an exact crown; all sleeves form one
  closed crown part that records per crown its ring, window, the height there and whether it is passed.
- **FR-R03G0704-005**: Each lid MUST become a closed flat slab over its rings first … last at its ceiling; all slabs
  form one closed lid part (absent when the level has no lid) that records per lid its span, ceiling and whether the
  fountain touches it.
- **FR-R03G0704-006**: Each slot MUST become one closed emitter part at a fixed place beside the basin by slot index,
  whose kind is visible in its shape, never by colour alone (fixed: locked and low; amplitude: a level column; full:
  a level column on a taller stand), whose mode is shown by a count of mode beads and whose level is shown by |level|
  level beads, spheres for positive and flat discs for negative; the column's length shows the level limit L.
- **FR-R03G0704-007**: The pump MUST become one closed part of P tiles at a fixed place beside the basin, the first
  Σ |level| of them tall (used) and the rest low, recording the pump and its use.
- **FR-R03G0704-008**: Each tier 0 … 3 MUST have a detail row (revolution segments, sphere segments, bevel segments) and
  the scene MUST fit that tier's "Wave mathematics" budget as planned by the shared batch planner. When it does not,
  the compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if the last row does not
  fit. Ring heights, sleeves, slabs, beads and tiles are never dropped.
- **FR-R03G0704-009**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G0704-010**: Meshes that depend only on the level and detail row (basin, crown sleeves, lid slabs, each
  emitter's stand) MUST be built once and reused; a setting change MUST rebuild only the fountain, the changed
  emitters' beads and the pump tiles, and the state records MUST be read from the judge per snapshot.
- **FR-R03G0704-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row) and each
  part's kind, index, mesh digest and records in order, and MUST be equal on the host, iOS 27.2 and iOS 26.5.
  Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context that made
  them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a failure MUST be
  reported with its reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills' coverage
  reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G0704-012**: Invalid inputs (a tier outside 0 … 3; a setting that is not a board) MUST be refused with a
  typed error carrying the reason code `r3-g07.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `BesselFountainLevel` | valid: R 8, 12 or 16; 1 … 4 slots; 1 … R + 1 crowns; 0 … 8 lids; P 1 … 12 |
| `setting` | `FountainSetting` | one term per slot, a board of the level (`BesselFountainPuzzle.isBoard`) |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (basin, fountain, crowns, lids, emitter, pump), index, mesh, colour role and its records.
- **Scene snapshot**: the parts in order, the ring heights, the crown, lid, slot and pump records, the tier, the
  detail row, the bounding sphere and the digest.
- **Detail table**: per tier, the revolution segments, sphere segments and bevel segments.
- **Level mesh cache**: the meshes that depend on the level and detail row only, keyed by level fingerprint and row.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0704-001**: 100 % of the 100 curriculum levels compile at their start and target settings on tiers 0 … 3
  (800 scenes) with the right part, sleeve, slab, emitter, bead and tile counts.
- **SC-R03G0704-002**: 100 % of those scenes fit their tier's budget, and for every level the tier-3 scene has
  strictly fewer vertices than the tier-0 scene.
- **SC-R03G0704-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G0704-004**: 100 % of recorded ring heights, crown states, lid states and pump uses equal the judge at the
  start and target settings of all 100 levels; the fountain sheet's top vertex row at every ring lies at the ring's
  radius and scaled height within 1e-9 world units.
- **SC-R03G0704-005**: 5 pinned scene digests (bf-001, bf-021, bf-041, bf-061, bf-081 at their target settings, tier
  0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's witness gives one scene digest
  per step, equal on a second compile.
- **SC-R03G0704-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G0704-007**: At least 5 invalid inputs are refused with `r3-g07.scene`; 0 changes to the play fingerprint.
- **SC-R03G0704-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of steps gives a sequence of settings; each scene is recompiled from them, so a replay shows the
  same scenes (digest per step).
- **Invalid action**: steps of fixed slots, steps past ±L or past the pump and steps past the budget are refused by the
  rule kernel (R03-G07-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G07-06 makes touchable.
- **Limits**: at most 16 rings, 4 slots, 17 crowns, 8 lids and a pump of 12; at most 9 parts, so 9 draw calls, within
  the family's 48.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 262,144 vertices, at 64 bytes per CPU vertex at
  most 16.8 MB); the largest curriculum scene is expected far below it. The cache holds one set of level meshes per
  detail row. GPU copies are released on a memory warning (FR-011).
- **Accessibility**: slot kinds and level signs are told apart by shape, never by colour alone; crowns passed and lids
  touched are recorded here and shown by R03-G07-05 with a colour-free cue; this feature has no controls or text;
  Reduce Motion is honoured by R03-G07-05 and R03-G07-07, since this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A fountain drawn as a smooth Bessel curve between rings (or shaded from J₀ in a shader) would show heights the
   judge never reads, and a crest could seem to pass a crown that the integer ring height misses. The sheet passes
   through the exact ring heights only and is straight between rings, and every crown sits on a ring.
2. Level signs and slot kinds told apart only by colour vanish for a colour-blind player and in a grey picture: a
   player could not see which emitter is locked or whether a level is negative. Kinds have their own shapes (locked
   cap, column, taller stand), and signs their own bead shapes (sphere or flat disc).
3. An exact crown (low = high) drawn as its window would be a sleeve of zero height: a degenerate mesh that the
   validation refuses and the player cannot see. The sleeve gets a fixed minimum visible height around the window,
   and its record keeps the exact window.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a ring height that
differs from `heights`; a crown record or lid record that differs from `judge`; a setting that is not a board; a scene
above its tier's budget; a mesh with boundary edges; a scene digest that differs between platforms for the same
inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared revolution,
band, sphere, box, merge, validation, bounds and batch-planning functions and the shared scene helpers, not copy them.
It is also rejected if it adds a private copy of the coverage mask or of the part drawing, reuses another game's scene
types, or keeps a private helper another game would copy instead of lifting it to VisualCore.

## Exit gates

Host tests of the scene compiler and any lifted helper; the same tests on iOS 27.2 and 26.5 with equal digests; the
stills test on both simulators; the CI command locally; the API baseline (if VisualCore changes); the reference
regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainScene.swift` — snapshot, parts, detail table.
- `Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainSceneCompiler.swift` — the compiler and its cache.
- `Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainSceneProbeTests.swift` — the planning probe.
- `Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/BesselFountain/ExperienceTests/BesselFountainStillTests.swift` — stills.
- `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement.swift` (addition `Mesh.band`) and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBandTests.swift`, with the API baseline (plan research D2).
- Edits: `Package.swift` (the new targets).

## Assumptions

- The basin with its emitters and pump gauge fits a sphere of radius below 7 world units (pump at radius 5.60,
  heights within ±3.05), so the shared framing of the earlier games fits it.
- The shared Lambert part drawing is enough to prove geometry; liquid shading, glow and ripples are R03-G07-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
