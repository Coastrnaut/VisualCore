# Feature Specification: R03-G09-04 — Polar Waveglass: procedural geometry scene compiler

**Feature Branch**: `r03-g09-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G09-04 (migration ledger, game feature of experience R03-G09) · FR-R03G0904-###,
SC-R03G0904-###, T-R03G0904-###

**Input**: the archived R03-G09-04 `/speckit-specify` prompt (round3.md:9926) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Hero art: brilliant glasslike polar waves bloom into petal geometry; analytic oscillators, Fourier curve
meshes, interference heightfields and emissive colour. Math basis of this game (R03-G09-01, committed): a glass disk of
base radius `base` whose rim is sampled at 24 spokes; r(j) = base + Σ over lenses of amplitude · C[(petals · j − twist)
mod 24] with the pinned cosine table C (scale 16); a crest is a spoke strictly above both cyclic neighbours; a gate is
a spoke that must be a crest with its radius inside a window lo … hi; a shard is a radius band lo … hi that the rim
must not sweep over its sector (the sweep of sector s is min … max of r(s) and r(s + 1 mod 24),
`CyclicProfile.sweep`); `PolarWaveglassRim.readout` and `judge` give the exact truth.

**Source provenance**: round3.md:9926 (specify prompt); R03-G09-01 (`PolarWaveglassLevel`, `PolarSetting`,
`PolarWaveglassRim`, `PolarWaveglassPuzzle`), R03-G09-02 (solver, replay), R03-G09-03 (compiler and the stored
100-level curriculum, `PolarWaveglassCurriculum`), all recorded pass on 2026-12-11; the scene compiler of Phase Prism
(R03-G08-04, recorded pass) as the pattern; the shared geometry of VisualCoreScenes (R03-F04 geometry, R03-F06
batching) and the shared drawing of VisualCoreRendering.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds targets to `Packages/ExperiencesRound03` for experience R03-G09 only. It
  adds no app target, bundle identifier, scheme or store listing, and the app does not link the experience before its
  integration gate X-R03-G09. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing in this feature touches it.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn
  through the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature
  draws its meshes with the shared Lambert part drawing only, to prove the geometry. Glass, emissive light, the
  interference heightfield and animation (the visual signature) belong to R03-G09-05 and later.
- **Device-only items:** frame time and memory on D1–D3 (after ImplementationLock-100). **Owner-only items:** none.

## Clarifications

### Session 2026-12-11

These were answered autonomously under the owner's standing delegation, starting from the recommended option. The
facts were checked read-only:
- `Mesh.extrusion(outline:depth:caps:)` (MeshShapes.swift) extrudes a simple closed XY outline along z from −depth/2
  to +depth/2 (ear-clipped caps; refused for a self-intersecting or zero-area outline); `Mesh.translated(by:)` moves a
  mesh; three round-three scene compilers already build closed parts with it.
- `Mesh.tube(path:radius:sides:caps:closed:)` builds a closed tube along a closed loop (rotation-minimizing frames,
  the seam joined); `Mesh.sphere(centre:radius:segments:)` has (2s + 1)² vertices; `Mesh.capsule(from:to:radius:
  segments:minimumLength:)` is a closed capsule about any axis; `Mesh.bevelledBox` is closed after the weld by
  position; `Mesh.merged` concatenates.
- `SceneMeshBuild.closed` builds and validates a part with closure required; `SceneRowPlan.firstFitting` steps down
  detail rows and throws `budget(tier:vertices:)` past the last row. The "Wave mathematics" budgets are (instances,
  draw calls, vertices) tier 0: 4,096, 48, 262,144; tier 1: 2,457, 48, 157,286; tier 2: 1,433, 48, 91,750; tier 3:
  819, 48, 52,428.
- `PolarWaveglassRim.radii`, `readout` (radii, crests, sweeps), `judge` (a `PolarJudgement` with `canonicalText`) and
  `PolarWaveglassPuzzle(level:).isBoard(_:)` are public; `PolarSetting` holds `petals`, `amplitudes` and `twists`
  per lens. The curriculum's levels have at most 4 lenses, 6 gates and 8 shards; base 33 … 194; window and band radii
  8 … 319; the largest reachable radius (base + 16 · Σ largest allowed amplitude) is 49 … 370; 112 shards are less
  than 4 radius units wide.

- Q: Where does the disk sit in world space, and at what scale? → A: one radius unit is 1/64 world unit for every
  level (511, the rules' largest radius, is 7.98). The disk lies in the plane z = 0 facing +z, centred on the origin;
  spoke j points at the angle 15° · j counter-clockwise from +x. With R = (base + 16 · Σ largest allowed
  amplitude) ÷ 64, the level's largest reachable radius in world units, lens i of L sits at
  (0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0), so hubs never move when a dial turns. Rejected: a scale fitted to each
  level (equal radii would differ between levels); hubs placed by the current rim (they would jump on every move).
- Q: Which meshes make the frame, the disk, the rim, the lenses, the gates and the shards? → A:
  - **Outline:** n samples per sector (the detail row); sample k of sector j at the angle 15° · (j + k ÷ n) with
    radius (1 − k ÷ n) r(j) + (k ÷ n) r(j + 1 mod 24), all scaled by 1/64, so the 24 spoke points are exact and the
    radius over each sector stays within its sweep.
  - **Frame:** a hub sphere of radius 0.10 at (0, 0, 0.10) and per spoke a mark, a capsule of radius 0.02 from radius
    R + 0.25 to R + 0.45 on its spoke at z = 0.
  - **Disk:** the outline extruded with caps, depth 0.10 (z −0.05 … 0.05).
  - **Rim:** a closed tube of radius 0.035 along the outline at z = 0.05 (the disk's front face), and per crest of the
    readout a bead, a sphere of radius 0.08 at the crest's spoke point at z = 0.12.
  - **Lens:** at its hub a centre, a sphere of radius 0.10 when the twist may change and a bevelled cube 0.18 (bevel
    0.03, a lock) when fixed; a twist pointer, a capsule of radius 0.03 from the centre 0.28 towards the angle
    15° · twist (the direction it turns the petals towards on the disk); `petals` petal marks on a ring of radius 0.22
    at angles 90° + 60° · k (spheres of radius 0.04 when the petals may change, bevelled cubes 0.07 when fixed);
    `amplitude` amplitude marks in a column under the hub from y − 0.38, spacing 0.10 (the same sphere-or-cube rule).
  - **Gates:** per gate a post, a capsule of radius 0.035 on its spoke at z = 0.14 between the radii lo and hi scaled,
    lengthened about its middle to at least 0.12 (counterexample 2).
  - **Shards:** per shard a band, the annular sector between radii lo and hi over its sector (n + 1 points per arc)
    extruded with caps at depth 0.04 and centred at z = 0.09 + 0.0005 · shard (plan research D3), widened about its
    middle to at least 0.06 world units.
  Shapes merged into one part never share a position. Rejected: the smooth cosine sum between spokes
  (counterexample 1); colour for fixed or adjustable dials; posts and bands of their exact length when shorter than
  the minimum (counterexample 2).
- Q: What detail does each tier use, and does the largest scene fit? → A:
  - **Detail rows** (samples per sector, tube sides, sphere segments, capsule segments, bevel segments): tier 0:
    8, 12, 6, 4, 3; tier 1: 6, 10, 5, 3, 2; tier 2: 4, 8, 4, 3, 2; tier 3: 2, 6, 3, 2, 1.
  - **Estimate** for the largest level the rules allow (4 lenses of 6 petals with amplitudes 4, 4, 4 and 3 — the
    radius floor base − 16 · Σ largest allowed amplitude ≥ 1 with base ≤ 255 allows Σ ≤ 15 (analysis A1) — 12 gates,
    24 shards, 12 crests) at tier 0: about 6,700 (lenses) + 2,600 (rim tube) + 2,600 (shards) + 1,700 (beads) +
    1,700 (frame) + 1,200 (disk) + 1,000 (gates) ≈ 17,500 vertices, below tier 3's 52,428. The planning probe
    measures the curriculum's largest scene; the step-down exists for safety and is tested with a reduced budget.
- Q: What exactly is recorded, and what is the digest? → A: the rim: the 24 radii and the crest spokes; per lens:
  index, petals, amplitude, twist and three flags (petals, amplitude, twist may change); per gate: gate, spoke, lo,
  hi, radius, crest (0 or 1) and holds (crest and lo ≤ radius ≤ hi); per shard: shard, sector, lo, hi, swept low,
  swept high and crossed (the sweep meets lo … hi); the scene's judgement text. The digest is SHA-256 over the header
  "pw-scene 1\n<tier> <detail row>\n", per part "<kind> <index> <mesh digest> <records>\n" and a final
  "judgement <text>\n". Rejected: digesting floats of the records (they are integers).
- Q: Where do the pieces live, and how are stills captured? → A:
  - A new pure target `PolarWaveglassScene` (host-testable; it depends on PolarWaveglassCore, VisualCoreScenes and
    VisualCoreMath) holds the snapshot, detail table, compiler and level cache.
  - A new iOS target `PolarWaveglassExperience` holds the drawing on the shared `PartMeshDrawing`, with test targets
    `PolarWaveglassSceneTests` (host and simulators) and `PolarWaveglassExperienceTests` (simulators).
  - Stills: pw-001, pw-021, pw-041, pw-061 and pw-081 at their target settings, tier 0, drawn off screen at 256 × 256
    with `SphereFraming.authoredCamera` of the scene's bounding sphere. The test prints
    `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed under
    `docs/apps/polar-waveglass/stills/<runtime>/`. Coverage uses the shared `ProjectedCoverage`. Colour roles (linear
    RGBA, shared Lambert `MeshRenderer`, clear black): frame (0.70, 0.78, 0.92, 1), disk (0.62, 0.80, 0.95, 1), rim
    (1.00, 0.95, 0.80, 1), lenses (0.85, 0.85, 1.00, 1), gates (0.55, 0.95, 0.70, 1), shards (0.95, 0.55, 0.55, 1).
  - The polar outline sampler and the annular-sector outline were candidates for VisualCore. The plan's copy check
    (research D0) found `MeshOutline.annularSector` already shared, and Harmonic Archipelago's crown repeating the
    polar outline, so `MeshOutline.polar(radii:samples:from:)` is lifted and the crown adopts it byte-identically.
- Not applicable here: camera and gesture timing (R03-G09-06), shading, glass, emissive colour and the interference
  heightfield (R03-G09-05), versioned persistence (R03-G09-07), the level catalog (R03-G09-03, stored). D3 resource
  caps: the tier budgets above; device measurement waits for ImplementationLock-100.

## Product meaning

The player looks at a glass disk lying face-on. Its rim is a closed petal curve: at each of 24 spokes it stands at the
exact radius the lenses give, so turning a lens's petals, amplitude or twist reshapes the outline into an iris. Crests
(spokes higher than both neighbours) carry a bead. Gates are posts on their spokes spanning their radius window;
shards are glass bands over their sector between their two radii. Below the disk, each lens is a hub that shows its
petal count, amplitude and twist, and whether each may change. This feature turns the game's exact truth (level and
setting) into the meshes that show it and records with the rim its 24 radii and crests, with every gate its radius and
whether it holds, and with every shard its sweep and whether it is crossed, so what the player sees always matches
what the judge decides. The meshes are made in code from the level's numbers, stay inside a fixed vertex budget on
every quality tier, are closed and well formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level becomes a scene (Priority: P1)

For any curriculum level at any board setting, the compiler produces one scene: the frame, the disk, the rim, one
part per lens, the gate posts and the shard bands (when the level has shards).

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier and check
the part, crest-bead, gate-post and shard-band counts against the level and its readout.

**Acceptance Scenarios**:

1. **Given** a level of L lenses, G gates and S shards, **When** it is compiled, **Then** the scene holds 1 frame
   part, 1 disk part, 1 rim part, L lens parts in lens order, 1 gates part holding G posts and 1 shards part holding S
   bands when S > 0 (none when S = 0), each tagged with its kind and index, in that order.
2. **Given** a setting, **When** compiled, **Then** the rim part records the 24 radii equal to
   `PolarWaveglassRim.radii(level, setting)` and the crests equal to the readout's, and holds one crest bead exactly
   on each crest spoke and none elsewhere.
3. **Given** one dial step of one lens, **When** the scene is compiled again, **Then** only that lens's part, the disk,
   the rim and the gate and shard records may differ; the frame, the gate and shard meshes and every other lens part
   are equal.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level and tier 0 … 3, the batch plan stays within the "Wave mathematics"
budget of that tier, and the vertex count does not rise with the tier.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, crest beads, posts and bands, and its rim passes through the same 24 spoke points.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a spoke point, a crest bead, a post, a band or a lens
   mark.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid.
2. **Given** a gate whose window is one radius wide (lo = hi; 23 curriculum gates, for example pw-007's gate on spoke
   9 at 108 … 108) and the smallest rim the rules allow, **When** compiled, **Then** the post is a closed solid of a
   fixed minimum visible length and the disk is a simple, closed outline; both parts are closed.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded radius, crest, gate state, shard state
and the judgement equal the rim's.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a setting s, **When** compiled, **Then** each lens record (petals, amplitude, twist and which may change)
   equals the setting and level, the rim record equals `readout(level, s)` (radii and crests), each gate record
   (gate, spoke, lo, hi, radius, crest, holds) holds exactly when the spoke is a crest with its radius in lo … hi,
   each shard record (shard, sector, lo, hi, swept low, swept high, crossed) is crossed exactly when the sweep meets
   lo … hi, and the scene's judgement text equals `judge(level, s).canonicalText`.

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

- The smallest curriculum level (pw-001: 1 lens, 1 gate, no shard): frame, disk, rim, 1 lens, gates: 5 parts.
- The largest level the rules allow (4 lenses, 12 gates, 24 shards): 1 + 1 + 1 + 4 + 1 + 1 = 9 parts, within the
  family's 48 draw calls. The largest curriculum level by parts (pw-090: 4 lenses, 6 gates, 6 shards) has 9 parts; 21
  curriculum levels have no shard.
- A rim with no crest (two lenses of equal petals and amplitude half a turn apart cancel to a constant rim): the rim
  part has its curve and no crest bead; its records keep the empty crest list.
- A plateau: two neighbouring spokes of equal radius are not crests (strictly above both neighbours), so neither gets
  a bead (counterexample 3).
- A gate window of one radius (lo = hi): the post has a fixed minimum visible length centred on that radius; its
  record keeps lo = hi.
- Gate windows and shard bands may reach beyond the rim (curriculum radii reach 319, the largest rim radius any
  curriculum board can reach is 370); posts and bands are drawn at their own radii whatever the rim does.
- A fixed lens dial (petals or amplitude with one allowed value, twist not adjustable) is shown locked by shape, never
  by colour alone.
- A `certifiedImpossible` level (negative fixture, not in the curriculum): the scene compiles; the judgement record is
  `impossible` and the rim, gate and shard records still equal the readout (the rim is physical).
- A setting that is not a board of the level (`PolarWaveglassPuzzle.isBoard` false: wrong count of entries, petals or
  amplitude outside the allowed list, twist outside 0 … 23, a fixed twist moved): refused as `.setting` (the picture
  never shows a state the play could not hold).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0904-001**: The compiler MUST be a pure function of (level, setting, tier) returning a scene snapshot: the
  parts in order (frame, disk, rim, lenses in index order, gates, shards when present), each with kind, index, mesh
  and colour role, plus the rim, lens, gate and shard records, the judgement text, the tier, the detail row used, the
  bounding sphere and a digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G0904-002**: World positions MUST use one fixed scale from radius units to world units for every level, so
  equal radii look equal in every level: one radius unit is 1/64 world unit; the disk centred on the origin in the
  plane z = 0 facing +z, spoke j at the angle 15° · j counter-clockwise from +x; lens i of L at
  (0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0) with R the level's largest reachable radius in world units, so hubs do not
  move when a dial turns (Clarifications).
- **FR-R03G0904-003**: The frame MUST be one closed part depending on the level only: a hub at the centre and one
  spoke mark per spoke at a radius outside the largest reachable rim, so the 24 spokes are visible on every setting.
- **FR-R03G0904-004**: The disk MUST be one closed part: the outline of the rim extruded to a fixed thickness, the rim
  between spokes j and j + 1 drawn with its radius moving linearly in angle from r(j) to r(j + 1), so the drawn radius
  over every sector stays inside that sector's exact sweep and the outline passes exactly through the 24 spoke points.
- **FR-R03G0904-005**: The rim MUST be one closed part: a closed tube along the same outline as the disk, plus one
  crest bead on each crest spoke of the readout and none elsewhere.
- **FR-R03G0904-006**: Each lens MUST become one closed part at its hub showing its petal count as a count of petal
  marks, its amplitude as a count of amplitude marks in a column under the hub (clarification 2), its twist as a pointer
  in one of 24 directions (15° · twist), and which of its dials may change by shape, never by colour alone.
- **FR-R03G0904-007**: Gates MUST become one closed gates part (one post per gate on its spoke from radius lo to hi,
  with a fixed minimum visible length) recording per gate the rim radius there, whether the spoke is a crest and
  whether the gate holds; shards MUST become one closed shards part (absent when the level has no shard: one band per
  shard over its sector between radii lo and hi) recording per shard its sweep and whether the sweep meets its band.
- **FR-R03G0904-008**: Each tier 0 … 3 MUST have a detail row (samples per sector, tube sides, sphere segments) and the
  scene MUST fit that tier's "Wave mathematics" budget as planned by the shared batch planner. When it does not, the
  compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if the last row does not fit.
  Spoke points, crest beads, posts, bands, lens marks and parts are never dropped.
- **FR-R03G0904-009**: Every part MUST pass the shared mesh validation with closure required.
- **FR-R03G0904-010**: Meshes that depend only on the level and detail row (frame, gates, shards) MUST be built once
  and reused; a lens part MUST be built once per (row, lens, petals, amplitude, twist), so a setting change builds
  only the lens parts of keys not seen before plus the disk and rim, and the records MUST be read from the rim per
  snapshot.
- **FR-R03G0904-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, and a closing judgement line, and MUST be equal on the host, iOS 27.2
  and iOS 26.5. Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context
  that made them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a failure
  MUST be reported with its reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills'
  coverage reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G0904-012**: Invalid inputs (a tier outside 0 … 3; a setting that is not a board) MUST be refused with a
  typed error carrying the reason code `r3-g09.scene`.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `PolarWaveglassLevel` | valid: base 1 … 255; 1 … 4 lenses; 1 … 12 gates; 0 … 24 shards; radii 1 … 511 |
| `setting` | `PolarSetting` | one petals, amplitude and twist per lens, a board of the level (`isBoard`) |
| `tier` | `Int` | 0 … 3 |

### Key Entities

- **Scene part**: kind (frame, disk, rim, lens, gates, shards), index, mesh, colour role and its records.
- **Scene snapshot**: the parts in order, the rim, lens, gate and shard records, the judgement text, the tier, the
  detail row, the bounding sphere and the digest.
- **Detail table**: per tier, the samples per sector, tube sides and the segment counts of the shared builders
  (Clarifications).
- **Level mesh cache**: the meshes that depend on the level and detail row only, keyed by level fingerprint and row,
  and the lens parts keyed by (row, lens, dials).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0904-001**: 100 % of the 100 curriculum levels compile at their start and target settings on tiers 0 … 3
  (800 scenes) with the right part, crest-bead, post and band counts.
- **SC-R03G0904-002**: 100 % of those scenes fit their tier's budget, and for every level the tier-3 scene has
  strictly fewer vertices than the tier-0 scene.
- **SC-R03G0904-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G0904-004**: 100 % of recorded radii, crests, gate states, shard states and judgements equal the rim at the
  start and target settings of all 100 levels; every spoke point of the outline lies at its exact radius and every
  crest bead's centre on its crest spoke within 1e-9 world units; the drawn radius of every sector stays inside its
  exact sweep.
- **SC-R03G0904-005**: 5 pinned scene digests (pw-001, pw-021, pw-041, pw-061, pw-081 at their target settings, tier
  0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying each entry's witness gives one scene digest
  per move, equal on a second compile.
- **SC-R03G0904-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G0904-007**: At least 5 invalid inputs are refused with `r3-g09.scene`; 0 changes to the play fingerprint.
- **SC-R03G0904-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); device timing waits for the device campaign.

## Replay, invalid actions, UI and limits

- **Replay**: a replay of moves gives a sequence of settings; each scene is recompiled from them, so a replay shows the
  same scenes (digest per move).
- **Invalid action**: petals or amplitudes outside the allowed lists, turns of a fixed twist and moves past the budget
  are refused by the rule kernel (R03-G09-01); the scene shows the unchanged state.
- **UI**: this feature has no controls; it provides the picture that R03-G09-06 makes touchable.
- **Limits**: at most 4 lenses, 12 gates and 24 shards; at most 9 parts, so 9 draw calls, within the family's 48; at
  most 24 crest beads (in fact at most 12, since two neighbouring spokes cannot both be crests).
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 262,144 vertices, at 64 bytes per CPU vertex at
  most 16.8 MB); the largest curriculum scene is expected far below it. The cache holds one set of level meshes per
  detail row and at most 256 lens parts per row, the oldest dropped first. GPU copies are released on a memory
  warning (FR-011).
- **Accessibility**: lens dials, crests, gates and shards are told apart by shape, count, direction and place, never
  by colour alone; holding gates and crossed shards are recorded here and shown by R03-G09-05 with a colour-free cue;
  this feature has no controls or text; Reduce Motion is honoured by R03-G09-05 and R03-G09-07, since this scene has
  no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code; no asset,
  font, model or third-party code is added.
- **Paid content, privacy, no ads**: the feature adds no network, purchase, tracking or advertising code; entitlement
  stays with the shared purchase controller.

## Counterexamples (real cases the compiler must catch)

1. A rim drawn as the smooth cosine sum between spokes would show a crossing the judge does not count: at pw-026's
   target, shard 0 (sector 12, band 145 … 150) has the exact sweep 116 … 144 and is not crossed, but the smooth curve
   reaches about 145.8 inside that sector (25 such shards in the curriculum's targets). The rim's radius moves
   linearly in angle between spokes, so the drawn radius stays inside the exact sweep.
2. A gate whose window is one radius wide (pw-007's gate on spoke 9 at 108 … 108; 23 such gates in the curriculum)
   drawn from lo to hi would be a post of length 0, a degenerate mesh the validation refuses and a player cannot see.
   Every post has a fixed minimum visible length while its record keeps the exact window.
3. A crest marked by "at least as high as both neighbours" would put a bead on a plateau: at pw-033's start, gate 0's
   spoke 1 has radius 73 and its neighbours 73 and 59, so spoke 1 is not a crest and the gate does not hold. Beads go
   only on the readout's crests, and a gate holds only on a crest.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a rim record that
differs from `readout`; a gate or shard record that differs from the readout; a judgement text that differs from
`judge`; a crest bead on a spoke that is not a crest; an outline that misses a spoke point; a setting that is not a
board; a scene above its tier's budget; a mesh with boundary edges; a scene digest that differs between platforms for
the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared extrusion,
tube, band, sphere, capsule, box, merge, validation, bounds and batch-planning functions and the shared scene helpers,
not copy them. It is also rejected if it adds a private copy of the coverage mask or of the part drawing, reuses
another game's scene types, or keeps a private helper another game would copy instead of lifting it to VisualCore:
the polar outline is lifted as `MeshOutline.polar` and adopted by Harmonic Archipelago's crown, and the shard bands
use the shared `MeshOutline.annularSector` (plan research D0).

## Exit gates

Host tests of the scene compiler and of `MeshOutline.polar`; Harmonic Archipelago's tests unchanged with its
package manifest refreshed; the same tests on iOS 27.2 and 26.5 with equal digests; the
stills test on both simulators; the CI command locally; the API baseline (if VisualCore changes); the reference
regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassScene.swift` — snapshot, parts, records, detail
  table.
- `Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassSceneCompiler.swift` — the compiler and its cache.
- `Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassSceneTests.swift` — host tests.
- `Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassSceneProbeTests.swift` — the planning probe.
- `Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassGeometryDrawing.swift` — iOS drawing.
- `Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests/PolarWaveglassStillTests.swift` — stills.
- `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+Polar.swift` — the shared polar outline (plan research
  D0, D1), with `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlinePolarTests.swift`.
- Edits: `Package.swift` (the new targets); `HarmonicArchipelagoSceneCompiler.swift` (the crown adopts the shared
  outline); `docs/api/visualcore-public-api.txt`; `docs/apps/harmonic-archipelago/package-manifest.json`. The CI
  filter of round-three half b already matches `PolarWaveglass`.

## Assumptions

- The disk with its lens hubs fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the
  scene's bounding sphere.
- The shared Lambert part drawing is enough to prove geometry; glass, emissive light and the interference heightfield
  are R03-G09-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
