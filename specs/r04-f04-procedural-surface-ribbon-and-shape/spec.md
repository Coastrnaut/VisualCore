# Feature Specification: R04-F04 — Procedural surface, ribbon and shape compiler improvements (Round 4)

**Feature Branch**: `r04-f04-procedural-surface-ribbon-and-shape` (spec directory only; work stays on `main`)

**Created**: 2026-12-26

**Status**: Implemented 2026-12-27; the ledger holds the record

**Ledger gate**: R04-F04 (migration ledger, shared round feature) · FR-R04F04-###, SC-R04F04-###, T-R04F04-###

**Input**: the archived R4-F04 `/speckit-specify` prompt (docs/archive/planning/rounds/round4.md:406) with the canonical
overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13, row Rnn-F04):** extend. The row names "(new) VisualCoreGeometry" as the
  home; as in R03-F04, the mesh, ribbon and surface compilers live in VisualCoreScenes, so every addition goes there
  and **no new module is created**. Only genuinely missing geometry with two or more Round 4 callers is added (CLAUDE.md
  rule 13); everything else is reused and named in the audit. A shape of one game only stays in that game's scene
  feature (Rnn-Gxx-04).
- **Superseded source items:**
  - "no IAP": the one USD 1.99 non-consumable of UA-F08 is the only purchase.
  - The prerequisite of a completed earlier device campaign: devices are tested only after ImplementationLock-100.
  - One app target per game: there is one app (ADR-0009).
  - "VisualCoreGeometry" as a new module: superseded by the R03-F04 precedent above.
- **Device-only items:** none. The builders are CPU geometry proven on the host and the two simulator runtimes; frame
  time, memory and thermals of drawn meshes are measured in the device campaign after ImplementationLock-100.
  **Owner-only:** none.
- **Who the users are:**
  - The engineer writing the 25 Round 4 games. Each family's geometry must be built from code, validated against
    `MeshBudget`, owned explicitly (a `Mesh` value per part, never shared mutable state) and kept apart from the game's
    logic snapshot, which serializes rule state and never a mesh.
  - The verification runner, which compares mesh digests across the host and both simulators.
  - The player, who sees the same geometry for the same state on every device.
- **Consumers named by the source:** Icy Polyhedron, Crystal Phase Shift, Diamond Pulse, Octahedral Orchard and Echo
  Harmonics. **Coverage:** all 25 Round 4 games in their 8 families (catalog field `family`): Crystal solids 7 (G01,
  G02, G03, G04, G19, G20, G25), Temporal puzzles 5 (G06, G07, G08, G15, G21), Shadow construction 5 (G10, G11, G12,
  G14, G17), Chromatic logic 3 (G09, G13, G18), Wave optics 2 (G22, G24), Wave mathematics 1 (G05), Spatial puzzles 1
  (G16), Acoustic geometry 1 (G23).
- **Audit summary (read-only audit of 2026-12-26; every declaration named was found in the sources by a script):**
  58 geometry needs were taken from the catalog `design.geometry`, `design.hero_art` and `design.pitch` fields of
  R04-G01 … G25 (section 4 of each game in round4.md repeats the family text verbatim) and mapped to `public`
  declarations of VisualCoreScenes and VisualCoreMath. Result:

  | Verdict | Needs | Examples |
  |---|---|---|
  | covered (one existing builder) | 20 | `PolytopeMeshes.chamfered`, `PolytopeMeshes.mesh`, `PolytopeMeshes.edgeTubes`, `HarmonicCurves.samples` + `Mesh.ribbon`, `Mesh.tube(samples:)`, `HeightField.mesh`, `Mesh.band`, `Mesh.sphere(centre:)`, `Mesh.revolution`, `Mesh.flatPrism`, `Mesh.beads` |
  | composition (existing builders composed, no new code) | 17 | `ExactPolytope.placed` → `PolytopeMeshes.mesh`; `LatticeLayout.cellCentre` + `DrawItem` + `BatchPlanner.plan` + `InstanceOrder.backToFront`; `ShadowProjector.project` → `Mesh.flatPrism`; `Mesh.tube(path:)` + `Mesh.sphere(centre:)` + `Mesh.merged` |
  | gap, two or more Round 4 callers (the lifts of this gate) | 12 needs, 4 lifts | L1 frame placement (7 needs), L2 polytope points and edge subsets (2), L3 tick-coded trail ribbon (1), L4 loft between two loops (2) |
  | pending round-three lift | 0 | none; the draft counted need 24 here |
  | portrayal (shader or render features R04-F05, R04-F06; not geometry) | 9 | faceted SDFs, facet reflection, faux dispersion, contours, deformation, caustics, particles, distance bands |

  The draft counted 19 covered and 1 pending. Then R03-G21-04 landed `Mesh.beads` with `BeadShape` and
  `SpokeLayout.point` (commit `f622e65c3`, 2026-12-26), so need 24 (ghost snapshots) is **covered**.

  The need-by-need table with file and line of every declaration is `docs/architecture/geometry-audit-round4.md`
  (FR-R04F04-012). The audit probe and the independent model are kept with the spec (§Files).
- **The four lifts (built 2026-12-26; each reason describes the sources before this gate):**
  - **L1 frame placement** `Mesh.framed(origin:x:y:z:scale:)` and `Mesh.aligned(along:at:scale:)`. No public function
    moves a mesh by a rotation: three copies of the same loop already exist (`Mesh.capsule` internally, Wavefront
    Weaver's facet slab, Harmonic Helix's capsule). Round 4 callers: 13 games (tilted rings G11, G14, G20; oriented
    prisms G16; beam cones G22, G24; lenses G24; tilted glass G23; nested crystal shells in the 7 Crystal solids).
  - **L2 polytope points and edge subsets** `PolytopeMeshes.points(_:)`, `PolytopeMeshes.edges(_:)`, `PolytopeEdge`
    and `PolytopeMeshes.edgeTubes(_:edges:radius:sides:budget:)`. The vertex conversion and the unique edge list are
    `internal`, and an edge or vertex contact region (R04-F03 K1) has no faces, so `mesh` and `edgeTubes` draw nothing
    for it. Round 4 callers: the 7 Crystal solids (contact regions; G01, G03, G04 chosen edges) and G16.
  - **L3 tick-coded trail ribbon** `Mesh.tickRibbon(_:width:initialNormal:budget:)`. `Mesh.ribbon` codes texture v by
    arc length and `CurveSamples` merges the ticks an object rests, so no composition can tell the shader which tick a
    trail point belongs to. Round 4 callers: the 5 Temporal puzzles.
  - **L4 loft** `Mesh.loft(lower:upper:closed:budget:)`, the side wall between two point loops of equal count. No
    builder joins two loops (`Mesh.surface` needs a closure that re-indexes u and averages normals across the shaft's
    corners; `Mesh.revolution` is circular). Round 4 callers: the 5 Shadow construction games (light shafts, penumbra
    bands).
- **Round-three lifts that overlap (referenced; this feature does not build or duplicate them). The first two have
  landed (`f622e65c3`); the others were not in the shared sources at reconcile:**
  - `Mesh.beads(at:shapes:)` with `BeadShape`: one merged bead per tick, lifted by whichever of R03-G20-04 and
    R03-G21-04 implements first (the lead's ruling of 2026-12-26; it replaces R03-G20-04's name `Mesh.echoStack`).
    Round 4's ghost snapshots (need 24: G06 marbles, G08 pearls, G15 vessels) adopt it. L3 is the continuous trail
    between beads and builds no bead.
  - `SpokeLayout.point(around:radius:spoke:of:y:)` (R03-G21-04 clarify Q2): placement of points on a ring. Round 4
    users (G09 emitters, G11 rings, G15 vessels) adopt it; it is a layout, not a mesh, and L1 does not cover it.
  - `HexSymmetry` (R03-G24-03 clarify Q2): no Round 4 geometry need uses hexagonal symmetry (the Round 4 lattices
    are cubic; K2 uses `LatticeSymmetry`).
  - `LitShading.levelled` (R03-G17-05 clarify Q1) and `TickBlend` (R03-G19-05 clarify Q1): shading and tick blending,
    which belong to R04-F05 (needs 10, 21, 25); not geometry.
  - `SphereFraming.farToNear` (R03-G17-05 or R03-G18-05, whichever implements first): a draw order for translucent
    parts; not geometry.

## Clarifications

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation with the recommended option of each specify open point
(O1 … O5).

- Q1 (O1): Does L1 carry a uniform scale? → A: yes, `scale` (default 1), applied to local positions before the frame;
  normals stay unit. It serves nested crystal shells (need 9) and expanding rings. Rejected: rigid only (nested shells
  need another copied loop); a general `Mat4` transform (mirrors and non-uniform scale need the inverse transpose and
  break winding).
- Q2 (O2): Who forwards to L1 in this gate? → A: `Mesh.capsule` only, inside VisualCore. Three capsule digests are
  pinned in a test before the change and must hold after it, and so must the Round 3 scene digests of its callers.
  "Forwards" means it shares L1's internal loop, not the checked `framed` (amendment A3). Wavefront Weaver's facet slab
  and Harmonic Helix's capsule adopt L1 later, only with their pins unchanged. Rejected:
  no forwarding (a fourth copy stays); editing both games now (re-pin risk for no player-visible gain).
- Q3 (O3): Which tick codes a resting run in L3? → A: the run's last tick (the departure), so the segment after a rest
  starts at the tick the object leaves. Rejected: the first tick (the seam jumps ahead at a rest); two vertex pairs per
  rest (zero-length segments, degenerate triangles for `Mesh.validate`).
- Q4 (O4): Which normals does a loft carry, and may a loop collapse to a point? → A: flat normals per quad and no
  collapsed loop; a point-light pyramid is drawn as a truncated shaft from the occluder's silhouette. Rejected: averaged
  normals (`Mesh.surface` already gives them); an apex loop (changes the stated counts).
- Q5 (O5): How are the GL stills taken? → A: one new simulator suite in VisualCoreRenderingTests on iOS 27.2 with five
  offscreen 64 × 64 stills through `PartMeshDrawing`, numeric coverage checks, PNGs kept as evidence. Rejected: no
  stills (the prompt requires them); golden-pixel comparison (GPU rounding differs between runtimes).

Fact confirmed from the source: `ExactPolytope.vertices` is sorted by exact comparison of x, then y, then z.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A mesh is placed along any direction without a copied loop (Priority: P1)

The engineer writing Umbra Rings builds an orbital ring with `Mesh.band` about +y and stands it on the ring's own tilted
plane; the engineer writing Refraction Foundry builds a lens by `Mesh.revolution` and turns it onto the optical axis.
Both call one shared function; the turned mesh keeps its outward winding and unit normals.

**Why this priority**: 13 of 25 games orient a built shape; three private copies of the loop already exist, and a
fourth copy is what rule 13 forbids.

**Independent Test**: `Mesh.cube()` placed by three fixed frames (aligned along (1, 2, 2) at (1, 2, 3); the cyclic
frame (z, x, y) at (−1, 0.5, 4) with scale 2.5; aligned along +z with scale 0.75) gives the three model digests on the
host and both simulators; the identity frame returns the committed cube digest; each placed cube validates closed.

**Acceptance Scenarios**:
1. **Given** a mesh and a right-handed orthonormal frame, **When** it is framed, **Then** every position p becomes
   origin + x·(s·p.x) + y·(s·p.y) + z·(s·p.z), every normal n becomes x·n.x + y·n.y + z·n.z, and texture coordinates
   and indices are unchanged.
2. **Given** a left-handed frame, axes that are not orthonormal, a non-finite value, a scale ≤ 0 or a zero direction,
   **Then** the request is refused with `MeshError.invalidInput` and no mesh is returned.

---

### User Story 2 - A crystal's chosen edges and contact regions glow (Priority: P1)

The engineer writing Octahedral Orchard shows the joint two octahedra form: a face joint as a faceted patch, an edge or
vertex joint as a glowing capsule or bead, and the edges being reconfigured as tubes, all at the exact positions the
solid's mesh uses.

**Why this priority**: all 7 Crystal solids judge "adjacency topology"; an edge or vertex contact is valid play that
today draws nothing.

**Independent Test**: for the wedge (box [0, 4]³ cut by 2x + y + z ≤ 7), the octahedron |x| + |y| + |z| ≤ 2 and the unit
cube, `points` and `edges` hash to the model predictions (8, 6 and 8 points; 12 edges each); the subset form with
every edge of the unit cube equals the committed edge-tube digest `c29ca9b9…`.

**Acceptance Scenarios**:
1. **Given** a polytope, **When** its points are asked, **Then** they are its vertices in `ExactPolytope.vertices`
   order, converted exactly as `PolytopeMeshes.mesh` converts them.
2. **Given** an edge not of the polytope, an index out of range or a repeated edge, **Then** the edge-subset request is
   refused with `MeshError.invalidInput`.

---

### User Story 3 - A trail tells past from future by tick (Priority: P2)

The engineer writing Hourglass Gravity splits a pearl's trail into past and future at the shown tick; the pearl rested
for three ticks. The trail's texture v is the tick of each point divided by the horizon, so a shader comparing v with
the shown tick draws the seam exactly where the pearl was.

**Why this priority**: all 5 Temporal puzzles draw "motion trails"; ghosts are served by `Mesh.beads`.

**Independent Test**: an 8-tick fixture with two rests gives 5 runs, departure ticks 0, 3, 4, 6, 7, texture v 0, 3/7,
4/7, 6/7, 1, the model's texture-stream digest, 10 vertices and 24 indices, and validates.

**Acceptance Scenarios**:
1. **Given** one position per tick, **When** the tick ribbon is built, **Then** its geometry is `Mesh.ribbon` over the
   distinct positions and each pair's v is (last tick of its run) ÷ (ticks − 1).
2. **Given** fewer than 2 ticks, fewer than 2 distinct positions, a width count that differs from the tick count, a
   non-finite value or a width ≤ 0 at any tick, **Then** it is refused with `MeshError.invalidInput`.

---

### User Story 4 - A light shaft joins the lamp side to the shadow (Priority: P2)

The engineer writing Candle Geometry draws the shaft between an occluder's silhouette loop and its shadow outline on
the floor, with flat faces that read as a faceted volume, and a penumbra band between the outline and an outset copy.

**Why this priority**: all 5 Shadow construction games name "light shaft geometry"; it is portrayal on top of the
exact shadow truth that already exists.

**Independent Test**: a closed frustum (a 2 × 2 square at y = 0 to a 1 × 1 square at y = 2) gives 16 vertices, 24
indices, outward normals and the model digest; an open three-point band gives 8 vertices, 12 indices and its digest.

**Acceptance Scenarios**:
1. **Given** two loops of equal count, **When** they are lofted, **Then** each consecutive pair gives one quad of four
   own vertices with the flat normal normalize((b − a) × (d − a)), u along the lower loop's length and v 0 (lower) or 1
   (upper).
2. **Given** loops of different count, too few points, a non-finite point or a quad with a zero-area triangle, **Then**
   it is refused with `MeshError.invalidInput`; counts above the budget throw `MeshError.budget`.

---

### User Story 5 - The audit tells each Round 4 game which builder to call (Priority: P2)

The engineer opens one audit and finds, for each of the 58 geometry needs of the 25 games, the existing builder (file
and line), the composition, the new lift, the round-three lift or the render feature that owns it; and a GL
capture of each lift drawn by the real renderer.

**Why this priority**: it prevents copies (owner reuse ruling 2026-12-03) but adds no runtime behaviour itself.

**Independent Test**: the audit lists 58 needs in 8 families; a script confirms every declaration it names exists at
commit time; five stills captured from the GL renderer on the iOS 27.2 simulator pass their coverage checks.

**Acceptance Scenarios**:
1. **Given** a Round 4 family, **When** the engineer reads the audit, **Then** every catalog geometry need has a
   verdict.
2. **Given** a lift, **Then** the audit names its callers, its digests and its still.

---

### Edge Cases

- L1: the identity frame with scale 1 returns an equal mesh (`==` and digest; −0 may become +0, which both treat as
  equal); an empty mesh stays empty; a frame within 1e-9 of orthonormal is accepted, beyond it refused. Finite inputs
  whose products overflow give a non-finite position, which `Mesh.validate` reports; L1 does not scan its result.
- L2: an empty polytope gives no points and no edges; a segment or point polytope (K1 edge or vertex region) gives its
  2 or 1 points and no edges (edges come from faces, as in `edgeTubes`); a flat polygon's edges appear once although
  two opposite faces hold them; an empty subset gives the empty mesh.
- L3: an object resting at the start gives v = (last resting tick) ÷ (ticks − 1) at the first point; an object at rest
  for the whole run has 1 distinct position and is refused (the game draws a bead); a trail is open (never closed).
- L4: an open loft of 2 points gives one quad; a closed loft needs 3 or more points; collapsing a loop to one point
  (a pyramid) is refused, whichever loop it is, because each quad then has a zero-area triangle (clarify Q4). With the
  upper loop collapsed the quad's normal still has length 1, so a check of the normal alone would accept it.
- No user interface; accessibility is not applicable to builders (the games' gates own it); stated.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R04F04-001**: `Mesh.framed(origin:x:y:z:scale:)` MUST map every position p to
  ((origin + x·(s·p.x)) + y·(s·p.y)) + z·(s·p.z) and every normal n to ((x·n.x) + y·n.y) + z·n.z in that evaluation
  order and keep texture coordinates and indices. For the identity frame (origin 0, the coordinate axes) with s = 1 a
  mesh of finite values MUST come back equal by `==` and by `Mesh.digest`; a −0 component may become +0.
- **FR-R04F04-002**: L1 MUST refuse, with `MeshError.invalidInput` and no mesh, a non-finite origin, axis or scale, a
  scale ≤ 0, axes whose squared lengths differ from 1 or whose pairwise dot products differ from 0 by more than 1e-9,
  and a frame that is not right-handed ((x × y)·z ≤ 0). `Mesh.aligned(along:at:scale:)` MUST use
  d = direction.normalized and the frame (e1, d, e2) of `Mesh.orthonormalFrame(d)`, and refuse a zero or non-finite
  direction and one whose normalized copy is not unit within the same 1e-9; every direction of length
  1e-150 … 1e150 MUST be accepted.
- **FR-R04F04-003**: `PolytopeMeshes.points(_:)` MUST return the vertices of an `ExactPolytope` in
  `ExactPolytope.vertices` order, each coordinate `Double(x) / Double(w)` exactly as `PolytopeMeshes.mesh` converts it.
- **FR-R04F04-004**: `PolytopeMeshes.edges(_:)` MUST return each edge once as a `PolytopeEdge` (first < second), sorted
  by (first, second), taken from the faces as `edgeTubes` takes them; a polytope without faces has no edges.
  `PolytopeEdge.init(_:_:)` MUST order its two indices, so (4, 2) and (2, 4) are the same edge; it refuses nothing, and
  equal or unknown indices are refused where the edge is used (FR-R04F04-005).
- **FR-R04F04-005**: `PolytopeMeshes.edgeTubes(_:edges:radius:sides:budget:)` MUST build one open tube per given edge in
  the given order and merge them as `edgeTubes(_:radius:sides:budget:)` does, refuse an edge not of the polytope, an
  index out of range, a repeated edge and an edge whose converted end points coincide within the `CurveSamples`
  tolerance, and the existing function MUST forward to it with `edges(_:)` so that its committed digest `c29ca9b9…` and
  its refusals are unchanged.
- **FR-R04F04-006**: `Mesh.tickRibbon(_:width:initialNormal:budget:)` MUST take one position per tick (T ≥ 2), group
  consecutive positions into runs by the rule `CurveSamples` uses to drop positions (shared, not copied), build
  `Mesh.ribbon` over the runs' positions with the width of each run's last tick, and set each vertex pair's texture v to
  Double(last tick of the run) ÷ Double(T − 1), keeping u (0 and 1).
- **FR-R04F04-007**: L3 MUST refuse fewer than 2 ticks, fewer than 2 distinct positions, a per-tick width count other
  than T, a per-tick width that is not finite and positive at any tick (also inside a rest, where no vertex uses it) and
  every input `Mesh.ribbon` refuses, with `MeshError`; every texture v MUST lie in 0 … 1.
- **FR-R04F04-008**: `Mesh.loft(lower:upper:closed:budget:)` MUST give, for each of the n − 1 (open) or n (closed)
  consecutive pairs, a quad a = lower[i], b = lower[i+1], c = upper[i+1], d = upper[i] of four own vertices with flat
  normal normalize((b − a) × (d − a)), texture u the lower loop's length fraction (the last quad ends at exactly 1) and
  v 0 on the lower and 1 on the upper loop, and triangles (a, b, c), (a, c, d).
- **FR-R04F04-009**: L4 MUST refuse loops of different count, fewer than 2 points (3 when closed), a non-finite point,
  a lower loop whose length is not finite, and a quad in which either triangle has zero area (|(b − a) × (d − a)| or
  |(c − a) × (d − a)| is 0 or not finite), with `MeshError.invalidInput`, and MUST check 4·q vertices and 6·q indices
  against the budget before building (`MeshError.budget`, no partial mesh).
- **FR-R04F04-010**: The lifts MUST live in VisualCoreScenes, be pure (no GPU, UIKit, time or randomness), carry `///`
  documentation naming range, exactness and cost, and be in the API baseline; no new module, no general `Mat4` mesh
  transform and no copy of an existing builder is added.
- **FR-R04F04-011**: Each lift's fixture digests MUST equal the independent model on the host, iOS 27.2 and iOS 26.5;
  the committed pins of `Mesh.cube`, `PolytopeMeshes` and the harmonic ribbon MUST stay unchanged, and `Mesh.capsule`
  MUST stay bit-equal for every input (three capsule digests are pinned before it forwards, clarify Q2). `Mesh.capsule`
  MUST call L1's internal unchecked loop, not the checked `framed`, which would refuse capsules about 1e-160 long that
  return a mesh today. The seven-step reference regression MUST pass in two chunks.
- **FR-R04F04-012**: The audit document MUST map all 58 needs of the 25 games to a verdict and to declarations by file
  and line, and five stills of the lifts MUST be captured from the GL renderer (not mockups); the VisualCore README,
  `docs/automatedtesting.md`, `docs/catalog/shared-feature-map.json` and the repository README MUST be updated.

### Input schema

- **L1**: a `Mesh`; `origin`, `x`, `y`, `z` as `Vec3` (finite; orthonormal and right-handed within 1e-9); `scale`
  finite > 0 (default 1). `aligned`: `direction` finite, of length 1e-150 … 1e150; `origin` finite; `scale` as above.
- **L2**: an `ExactPolytope` (any, including empty, flat, segment or point); for the subset: `[PolytopeEdge]` (each an
  edge of the polytope, no repeats), `radius` finite > 0, `sides` 3 … 32, a `MeshBudget`.
- **L3**: `[Vec3]` with one finite position per tick (T ≥ 2, at least 2 distinct); `width` as `RibbonWidth`
  (`.constant` or `.perSample` with T values); `initialNormal` optional; a `MeshBudget`.
- **L4**: `lower` and `upper` as `[Vec3]` of equal count (≥ 2 open, ≥ 3 closed), finite; `closed`; a `MeshBudget`.
- **Impossible states (refused):** a mirrored or skewed frame; scale ≤ 0; a subset edge not of the polytope; a trail
  that never moves; loops of different count; a quad with a zero-area triangle. **Cannot occur by construction:** a
  placed closed mesh with inward winding; a tick v outside 0 … 1; a loft quad sharing vertices with its neighbour.

### Nonfunctional guardrails

- Deterministic: the same inputs give bit-equal meshes; every formula fixes its evaluation order; no fused multiply-add
  is relied on (the model assumes none; the plan confirms on the host, simulator and CI).
- Costs: L1 O(vertices); L2 O(V + Σ k log Σ k + E · sides) for faces of k vertices and E given edges; L3 O(T) plus the
  ribbon; L4 O(n). Counts are checked against `MeshBudget` before any vertex is built. L1 keeps its input's counts and
  takes no budget; L3 first groups the T ticks, O(T) memory, because its count is the number of runs.
- Tests are short (each new suite under 2 s on the host, measured and recorded, not asserted); fixed inputs, no random
  generation; plain loops and explicit types (CI type-check rule); no wall-clock assertion.
- Values only (`Sendable`); no global state; public Apple APIs only; no new module, package, dependency or GLSL file, so
  GLSL ES 3.00 portability is not touched.
- Original code written for this app: no third-party source, model, texture or generated image. No network, storage,
  logging, analytics, advertising SDK or identifier; the one USD 1.99 purchase and every entitlement are untouched.
- Logic snapshots stay independent: games serialize rule state (ticks, exact polytopes, outlines), never a mesh; a mesh
  is rebuilt from the snapshot.

### Key Entities

- **Frame**: origin, three right-handed orthonormal axes and a uniform scale.
- **Polytope edge** (`PolytopeEdge`): two vertex indices, first ≤ second by its initialiser; an edge of an
  `ExactPolytope` always has first < second.
- **Tick run**: consecutive ticks whose positions `CurveSamples` would merge; its last tick codes v.
- **Loft**: the side wall of quads between two loops of equal count.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R04F04-001**: L1 gives the model digests on 3 of 3 platforms (host, iOS 27.2, iOS 26.5): aligned (1, 2, 2) at
  (1, 2, 3) `01cc5914d4da7a117b73cf4eefd2cbbfee698a291b04bc5aba99beac8d956ceb`; cyclic frame, scale 2.5
  `540cb35372e5e457e30f15609d26c676a566533a0cf8c283efb3529c9b83bf31`; aligned +z, scale 0.75
  `0b2fc5ff9ce8bc355519c937f207703b0d25d4ec850ca38d84b9dedf63325c79`; the identity frame returns the cube pin
  `b4801697…2899e682`; 3 of 3 placed cubes validate closed.
- **SC-R04F04-002**: L2 point and edge hashes equal the model on 3 of 3 platforms (wedge 8 points / 12 edges:
  `a610f700…fd072c0a` / `5f018764…3938ab3b`; octahedron 6 / 12: `23d666d7…1dc6a484` / `e7eab410…34848f74`; unit cube
  8 / 12: `6b43e5e3…31c795aa` / `2ae3a5ff…a98751b6`), and the all-edges subset equals the committed `c29ca9b9…`.
- **SC-R04F04-003**: L3's fixture gives runs (0), (1–3), (4), (5–6), (7), v 0, 3/7, 4/7, 6/7, 1, the texture-stream
  digest `3e02dbbab275269d4270c99d5944be3f40caf613ba8af904f3e391053e4a98b4`, 10 vertices and 24 indices, validates, and
  its full mesh digest (width 0.25, default normal), computed by two independent routes, is
  `7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6` on 3 of 3 platforms.
- **SC-R04F04-004**: L4 gives the closed frustum (16 vertices, 24 indices, 4 of 4 quads facing outward)
  `45f82917113932ddeb9a9f77270e77265f8383361cf86d6985899733966a9158` and the open band (8, 12)
  `8d17dcb9fa8973d657574504b5a580e4b4a35f189eb67328bfc3f650b55de7b2` on 3 of 3 platforms.
- **SC-R04F04-005**: At least 18 refusal cases (L1 6, L2 3, L3 4, L4 5) each throw their typed error and return no
  mesh.
- **SC-R04F04-006**: The API check shows only added lines (+11, measured) and 0 undocumented declarations; the committed
  pins named in FR-R04F04-011 are unchanged; the seven-step reference regression passes 7 of 7 in two chunks.
- **SC-R04F04-007**: The audit lists 58 of 58 needs in 8 of 8 families of 25 games, and 100 % of the declarations it
  names exist at the file and line it gives: 54, that is the 44 existing ones of the draft, `Mesh.beads` and
  `BeadShape` (landed since, need 24), and the 8 of the lifts. The audit script checks this at commit and exits 1 on any
  miss.
- **SC-R04F04-008**: 5 of 5 stills (one per lift and one composed crystal joint) are captured from the GL renderer
  offscreen on the iOS 27.2 simulator with the fixed camera (yaw −0.6, pitch 0.35, distance 3.0 × the bounds radius).
  Each passes its coverage checks: more than 0 and fewer than all pixels lit; the lit pixels' centre within 4 pixels of
  the projected bounds centre; against the CPU mask of the front-facing triangles, drawn ≥ 0.95 and stray ≤ 0.02. The
  five PNGs are kept in `docs/architecture/geometry-audit-round4/ios27/`, linked from the audit.

The digests were predicted by an independent stdlib Python model, and the installed builders give the same values on the
host, iOS 27.2 and iOS 26.5 (`host-scenes`, `scenes-27-x`, `scenes-26-x`). The model reproduces the
committed `Mesh.cube()` pin `b480169715d578c85a67d1817629ad16c2448101954d4f3e606fc2a32899e682`, which anchors its byte
layout. The prediction digest over the twelve hashes is
`06aa1fcd928365298f73ddac9242d5f4663eb79007c6e43053b96841c35a7702`.

## Replay, invalid actions, UI and limits

- **Replay strategy:** every lift is a pure function with a fixed evaluation order. Mesh outputs are hashed with
  `Mesh.digest` (SHA-256 over the documented little-endian stream). Three further layouts, all SHA-256:
  - L2 points: the count as `UInt64`, then x, y, z of each point as binary64 (−0 as +0).
  - L2 edges: the count as `Int64`, then first and second of each edge as `Int64`.
  - L3 texture stream: the texture coordinate count as `UInt64`, then u, v as binary64 (the texture part of
    `Mesh.digest`).
  Golden values are committed and compared on the host and both simulators. Games replay from their logic snapshot
  (ticks, exact solids, outlines) and rebuild meshes; no mesh is serialized.
- **Response to invalid input:** a typed `MeshError` naming the field; no partial mesh; no clamp, wrap or fallback
  (unlike the older builders' clamped `sides`, the lifts refuse).
- **UI behaviour:** none. **Accessibility:** not applicable (no user interface).
- **Code-only procedural art acceptance (screenshots):** a simulator suite draws each lift's fixture through the real
  OpenGL ES → ANGLE → Metal path (`RenderHost.renderOffscreen` with `PartMeshDrawing`, 64 × 64): the framed cube, the
  wedge's chosen edge tubes, the tick ribbon, the frustum loft, and one composed crystal joint (a chamfered octahedron
  with a capsule on the edge contact region of the unchamfered solids). The camera is an `OrbitCamera` at the centre of
  the parts' common bounds with yaw −0.6, pitch 0.35, distance 3.0 × the bounds radius and a vertical field of view of
  60°; the background is black. Each still is checked numerically (more than 0 and fewer than all pixels are lit; the
  lit pixels' centre lies within 4 pixels of the CPU projection of the bounds centre; against `ProjectedCoverage.mask`
  of the front-facing triangles, drawn ≥ 0.95 and stray ≤ 0.02) and written as a PNG by `StillImageEncoder.writePNG`.
  No golden pixels are compared (GPU rounding differs); no mockup, no generated or purchased art.
- **Limits:** every count is checked against `MeshBudget` (default 262,144 vertices, 1,572,864 indices); L2 inherits
  `ExactPolytope`'s 64-cut limit; L3 T ≤ the ribbon's budget (2 vertices per run); L4 4 vertices per quad.

## Counterexamples (real cases the lifts must get right)

1. **Arc length is not time.** In L3's fixture the marble rests at (1, 0, 0) for ticks 1–3. With the existing
   `Mesh.ribbon` and `repeatLength` equal to the trail's length (5.1463), a past/future seam at tick 3 (3/7 = 0.4286 of
   the length) lands 85 % of the way from the resting point to the tick-4 point, as if the marble were there at tick
   3.85. L3 puts v = 3/7 exactly at the resting point and v = 4/7 at the tick-4 point.
2. **A mirrored frame turns a solid inside out.** The frame x = (1, 0, 0), y = (0, 1, 0), z = (0, 0, −1) is orthonormal
   but (x × y)·z = −1: every triangle of the placed cube winds clockwise seen from outside, so with back-face culling
   the viewer sees the inside. L1 refuses it.
3. **A valid joint that draws nothing.** Two unit cubes sharing only an edge have the K1 class "edge" and a region of 2
   vertices and no faces; `PolytopeMeshes.mesh` and `edgeTubes` both return the empty mesh for it (as documented), so
   the joint is invisible. L2's `points` gives its two end points, drawn as one `Mesh.capsule`.

## Rejection as a duplicate

A lift is not added, and the feature is reduced to the audit and composition notes, when an existing VisualCore
declaration with tests already provides its contract: L1 if any public function moves a `Mesh` by a rotation; L2 if
the polytope vertex conversion or the unique edge list is public; L3 if any ribbon codes texture v by tick; L4 if any
builder joins two loops of points. The 2026-12-26 audit found none of the four. It also rejects, as duplicates or out
of scope: a second ribbon, tube, surface, revolution or polytope mesher; a bead stack (`Mesh.beads` exists); a spoke
layout (`SpokeLayout.point` exists); a CPU SDF polygonizer (no Round 4 rule needs SDF geometry on the CPU; SDFs are
drawn by `SDFShape.glslFunction`); a general `Mat4` mesh transform (mirrors and non-uniform scale break winding and
normals). Game code is never reused across games directly; a shape of one game stays in its scene feature.

## Exit gates

- Every Spec Kit step with its skill (specify, clarify, plan, checklist, tasks, analyze, implement, converge in rounds
  until nothing is appended).
- Host `swift test` of VisualCoreScenesTests and of the whole VisualCore package, then VisualCoreScenesTests on the
  iOS 27.2 simulator and once on iOS 26.5, each with run-check evidence; the golden digests equal on all three. The one
  iOS 26.5 run stays here because this shared feature has no X gate that could carry it (ruling O2 of 2026-12-26).
- The stills suite in VisualCoreRenderingTests on the iOS 27.2 simulator with run-check evidence (5 PNGs kept in
  `docs/architecture/geometry-audit-round4/ios27/`).
- API baseline updated (`check_public_api.py --update`), 0 undocumented declarations.
- Seven-step ProjectM reference regression in two chunks.
- `docs/architecture/geometry-audit-round4.md`, VisualCore README, `docs/automatedtesting.md`, the shared feature map
  note (rendered into Auto-Creator.md section 13) and the repository README updated; the gate sealed and recorded.
- Evidence types: command exit as run-checks, the independent model replay, final render stills with their SHA-256, the
  source revision and tree hashes, and the simulator result bundles (xcresult). Signed device samples come only in the
  device campaign. A ticked box is never evidence, and a test run that reports 0 tests is not a pass.
- No install, launch or test on a physical device before ImplementationLock-100.

## Traceability to prior completions

- Feature 205 / R02-F05 (`Mesh`, `MeshBuilder`, `MeshBudget`, `Mesh.validate`, `Mesh.digest`, surface, revolution,
  extrusion, tube, bevelled box): L1 and L4 build on its conventions and digest.
- Feature 208 / R02-F08 (`CurveSamples`, `CurveFrames.parallelTransport`, `Mesh.ribbon`, `Mesh.merged`): L3 wraps the
  ribbon and shares the sample merge rule.
- R03-F04 (`PolytopeMeshes.mesh`, `chamfered`, `edgeTubes`; `HarmonicCurves.samples`): L2 opens its conversion and edge
  list and forwards `edgeTubes`; its digests are pins of this gate.
- R04-F03 (`PolytopeContact`, `ExactPolytope.placed`): L2 draws K1's regions; K2's placed solids are meshed unchanged.
  Its audit rows 10, 11, 27, 34 and 48 (bevel meshes, instanced lattices, trails, shadow stencil, dispersion) are
  this audit's needs 1, 7, 23, 39–41 and 10/51.
- R03-G05-04 (`Mesh.laidFlat`, `Mesh.flatPrism`, `Mesh.capsule`, `Mesh.orthonormalFrame`): L1 generalises the frame
  loop that `Mesh.capsule` holds.

## Files (built)

- `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Frame.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshFrameTests.swift` (L1)
- `Packages/VisualCore/Sources/VisualCoreScenes/PolytopeMeshes+Edges.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/PolytopeEdgesTests.swift` (L2)
- `Packages/VisualCore/Sources/VisualCoreScenes/CurveMeshes+Ticks.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/TickRibbonTests.swift` (L3)
- `Packages/VisualCore/Sources/VisualCoreScenes/MeshShapes+Loft.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshLoftTests.swift` (L4)
- `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshCapsulePinTests.swift` (three capsule digests, committed before
  any source changes and not edited afterwards) and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/GeometryBuildTimeTests.swift` (printed build times, none asserted)
- `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4GeometryStillsTests.swift` (the five GL stills)
- `docs/architecture/geometry-audit-round4.md` (the audit) and `docs/architecture/geometry-audit-round4/ios27/` (the
  five PNGs)
- `specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_model.py` (the independent model) and
  `specs/r04-f04-procedural-surface-ribbon-and-shape/model/audit_round4_geometry.py` (the audit probe, extended at
  implementation), `specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_ribbon_check.py` (the L3 full-mesh
  check)
- Modified: `Packages/VisualCore/Sources/VisualCoreScenes/PolytopeMeshes.swift` (`edgeTubes` forwards to the subset
  form), `Packages/VisualCore/Sources/VisualCoreScenes/CurveSampler.swift` (the merge rule as one internal helper both
  `CurveSamples` and L3 call, positions unchanged), `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement.swift`
  (`Mesh.capsule` calls L1's internal loop, clarify Q2), `docs/api/visualcore-public-api.txt`,
  `Packages/VisualCore/README.md`, `docs/automatedtesting.md`, `README.md`, `docs/catalog/shared-feature-map.json` and
  the `Auto-Creator.md` rendered from it.

## Assumptions

- VisualCoreScenes already depends on VisualCoreMath, so L2 adds no dependency; VisualCoreRenderingTests can import
  VisualCoreScenes (the existing `PartMeshDrawingTests` do).
- `ExactPolytope.vertices` is sorted by exact comparison of x, then y, then z (read in `ExactPolytope.swift`).
- Swift does not contract `a * b + c` into a fused multiply-add in these builders (the model's digests assume it).
  Confirmed by the plan's scratch check (research G9) and by equal digests on the three platforms.
- Source provenance: the archived R4-F04 prompt (round4.md:406), the catalog `design` fields of R04-G01 … G25, section 4
  of each Round 4 game in round4.md, Auto-Creator.md section 13 row Rnn-F04, the constitution (principles II, IV, VI,
  IX), docs/architecture/geometry-audit-round3.md and docs/architecture/math-audit-round4.md, and the prior completions
  above.
