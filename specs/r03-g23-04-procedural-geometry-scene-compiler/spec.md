# Feature Specification: R03-G23-04 — Aurora Geode: procedural geometry scene compiler

**Feature Branch**: `r03-g23-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G23-04 (migration ledger, game feature of experience R03-G23) · FR-R03G2304-###,
SC-R03G2304-###, T-R03G2304-###

**Input**: the archived R03-G23-04 `/speckit-specify` prompt (round3.md line 24836) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Product intent: "Tune internal light sources to project a matching aurora outside crystal." Hero art:
"refraction-style caustics across faceted shells; Beveled polyhedra, faceted signed-distance fields, instanced lattices
and faux dispersion." Math foundation: "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust predicates."
Solver basis: "exact discrete state BFS + convex clipping check on candidate action."

**Math basis of this game (R03-G23-01, committed)**: a crystal of width W and height H (4 … 10 each) with four corner
cuts (NE, NW, SW, SE; each 0 … min(W, H) − 2, every side at least 1 long) has 4 … 8 facets with compass normals (0 E,
1 NE, … 7 SE; a bevel exists when its cut is positive). It holds 1 … 4 light sources on distinct lattice points
strictly inside it, each with an aim 0 … 7; some sources may be locked, never all. A source sends three bands: band b
runs along compass direction aim + b − 1 and leaves through the facet its ray meets first; at a corner it leaves
through both facets (a spill). A facet's aurora is the set of bands it receives. The judgement names the first missing
target band (`dark`), else the first band outside the target (`stray`), else `solved`. An edit turns a free source or
steps it by one lattice point.

**Source provenance**: the archived prompt (`python3 scripts/planning_index.py prompt --feature R03-G23-04 --stage
specify`); the R03-G23 design in `docs/archive/planning/rounds/round3.md` (sections from line 24536);
`docs/catalog/experience-catalog.json` (R03-G23, premium, family "Crystal solids", `geometry` "generated bevel prisms,
layered facet reflection and gradient interiors"); R03-G23-01 (level, crystal, play), R03-G23-02 (solver, board rule,
replay), R03-G23-03 (compiler and the stored 100-level curriculum, file SHA-256 `221b1d0d…`, catalog digest
`264830f1…`); the scene compilers of Time-Lock Labyrinth (R03-G20-04) and Phase Garden (R03-G21-04) as the pattern; the
shared geometry of VisualCoreScenes (R03-F04, R03-F06, R04-F04) and `docs/architecture/geometry-audit-round4.md`. Code
was read at commit `a03bc168c`. Counts come from the draft's independent model (§Model predictions).

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G23 only: no app target, bundle identifier, XcodeGen scheme or store listing, and no presenter or
  registration (R03-G23-10 and X-R03-G23). The experience is premium through the shared purchase controller, which this
  feature does not touch. No advertising of any kind. The source's price, "no IAP" and device-campaign text is ignored.
- **No new renderer, no shader, no GL object in the compiler.** The compiler is pure CPU code. Its meshes are drawn
  through the existing OpenGL ES → ANGLE → Metal path with the shared Lambert part drawing, only to prove the geometry.
  Caustics, dispersion, translucent shells, glow and motion are R03-G23-05's. It must draw the lit curtains
  translucent: at pitch 1.0 an opaque curtain hides more than half of 190 of 816 matched badges, among them all 139 on
  facet N (plan R1). Its readability check covers ag-021, ag-061 and ag-081 and
  the starts of ag-001 (dark) and ag-082 (stray); touch is R03-G23-06's.
- **Exact, not "epsilon-scaled".** The kernel compares exits as exact fractions, so no scene decision uses a tolerance.
- **Device-only items:** none in this gate; frame time and memory on D1 … D3 wait for ImplementationLock-100.
  **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G23-01 (pass): `AuroraGeodeLevel`, `AuroraGeodeSetting` (the puzzle state), `AuroraGeodeEdit`,
    `AuroraGeodeCrystal.facets` (AuroraGeodeCrystal.swift:129), `interior` (:137), `readout` (:171; facets, exits,
    aurora, judgement), `judge` (:193), `physicalJudge` (:202), `applied` (:236), `readoutHash` (:335), the colour-free
    texts `describe` (:364, :396), and `ActionRejected` (AuroraGeodePlay.swift:56).
  - R03-G23-02 (pass): `AuroraGeodePuzzle.isBoard` (AuroraGeodeSolver.swift:263) and `AuroraGeodeReplay.verify`
    (AuroraGeodeReplay.swift:74).
  - R03-G23-03 (implemented; its ledger gate is still pending on 2026-12-26 and MUST pass before this gate is
    recorded): `AuroraGeodeCurriculum.load()` (AuroraGeodeCurriculum.swift:449) and its entries (`level`, `target`,
    `moves`, :300 … :304). Its hand-over asks to check ag-081 … ag-100 first (widest crystals, three sources).

## Lessons applied up front

From the executed gates R03-G20-04 and R03-G21-04 and their reconcile amendments of 2026-12-26:

- **Contract compile first.** The contract's declarations are compiled with the test-side names before anyone drafts;
  Phase Garden's first runs failed because the probe used fixture names that did not exist (A31 there).
- **Debug-only mesh digests.** The optimiser changes the last bit of sine and cosine, so a mesh digest and a scene
  digest are values of the debug build. They are pinned and compared in debug only; records digests hold in any build.
- **RECORD rule.** A pinned digest starts as "RECORD" and prints `PROBE scene-digest <id> <hex>`; it is written in after
  two agreeing exit-0 host runs. A sealed gate never holds "RECORD".
- **Short tests.** Shared walks are computed once per process. Tests that wait for them reported 69 … 112 s in the two
  gates, so this gate states measured times and promises no per-test limit. No wall-clock assertion.
- **Two independent sides.** The fixtures hold their own model of the rules and records; the compiler is never compared
  with itself.
- **Every named fixture has a scene test** (Time-Lock Labyrinth named one certified-impossible level without a test,
  A46 there). This spec names one: `r03-g23-cx-spill`.
- **Unique suite names.** `AuroraGeodeCurriculumPinSetTests` exists; this gate's is `AuroraGeodeScenePinSetTests`.
- **Simulator tests run from an export outside the documents folder**; stills are drawn on the simulator only.
- **CI wording.** The state of CI is stated with its open runs; a gate does not wait for it.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Decided under the owner's standing delegation. World axes: x to the east, y up, −z to the north. One lattice step is one
world unit. "Outward", "along" and "up" name a facet's own frame: its outward normal, its edge counter-clockwise seen
from above, and world up.

- **C1: Where does everything stand?** → One fixed layout. Lattice point (x, y) stands at (x − W ÷ 2, h, H ÷ 2 − y):
  `LatticeLayout.cellCentre` with the size (W + 1, H + 1, 1). The crystal lies flat in the middle of a round bed; light
  travels at height 0.65; the aurora stands outside the facets.
  - Every corner is a lattice point and every exit point has coordinates that are multiples of ½, because an exit
    distance is a whole or half number of steps. Both are exact in binary64.
  - The bed radius is R = ½ √(W² + H²) + 1.10. Nothing reaches more than 0.94 out from its facet, so everything lies
    over the bed.
  - Rejected: an upright crystal (its facets would hide the interior); a scale fitted per level (the lattice step would
    change between levels).
- **C2: Which objects are shown, and from which shapes?** → Nine part kinds in this order; every part is one closed
  world-space mesh. The table maps each object to a shared builder; nothing is a new primitive.

| Part | Object | Shape and place | Shared builder | Depends on |
|---|---|---|---|---|
| `ground` 0 | the round bed | disc of radius R, y 0 … 0.10, 48 segments | `Mesh.band` with inner 0 (MeshPlacement.swift:80) | level |
| `crystal` 0 | the bevelled crystal slab | the level's own half-planes as an exact solid, y 0.10 … 0.35, every edge cut by 1/16 | `ExactPolytope` clipped, `PolytopeMeshes.chamfered` (PolytopeMeshes.swift:97), `PolytopeMeshes.mesh` (:49), `Mesh.framed` (MeshPlacement+Frame.swift:35) | level |
| `panes` 0 | one low glass rim per facet | bevelled box, edge length − 0.08 long, 0.45 high (y 0.10 … 0.55), 0.08 thick, 0.05 … 0.13 outward, bevel 0.02 | `Mesh.bevelledBox` (MeshShapes.swift:366), `Mesh.framed` | level, row |
| `lattice` 0 | a pin on every interior point | spheres of 0.05 at y 0.35 | `Mesh.beads` (MeshPlacement+Beads.swift:35) | level |
| `target` 0 | the wanted aurora | per target band a flat glyph badge (circumradius 0.12, depth 0.04) on the bed, 0.70 outward in the band's lane | `Mesh.beads`, `MeshOutline.glyphShape` (MeshOutline+HueGlyph.swift:40) | level |
| `source` i | light source i | a sphere of 0.20 when free, a cube of 0.32 (bevel 0.04) when locked, at y 0.65; above it i + 1 pips of 0.04 at y 0.95 + 0.10 k | `Mesh.dialMark` (MeshPlacement+DialMark.swift:23), `Mesh.beads` | row, i, point |
| `fan` i | its three bands | per band a rod of radius 0.03 from 0.28 off the source to the exit point; half-way a flat glyph badge (circumradius 0.10, depth 0.03, y 0.71); at a spill a bead of 0.07 on the corner | `Mesh.capsule` (MeshPlacement.swift:147), `Mesh.beads` | row, point, aim |
| `aurora` k | the light on facet k (only when some band leaves there) | per received band an upright curtain 0.22 × 0.90 × 0.05 (bevel 0.02) at y 0.12 … 1.02, 0.36 outward in the band's lane, with the band's glyph (0.12, depth 0.03) on top at y 1.05 | `Mesh.bevelledBox`, `Mesh.framed`, `Mesh.beads` | row, k, mask |
| `verdict` 0 | the physical judgement | `solved`: a ring on the bed (R − 0.14 … R − 0.04, y 0.10 … 0.16, 48 segments); `dark(k, b)`: a hollow square frame (0.18 … 0.24, y 0.20 … 0.26) over the unlit target badge; `stray(k, b)`: a solid diamond (0.16, depth 0.05, y 1.20) over the unwanted curtain | `Mesh.band`, `Mesh.flatPrism` (MeshPlacement.swift:61) | setting |

- **C3: How are bands told apart without colour?** → By shape and by place. Band 0 is the circle, band 1 the triangle,
  band 2 the square (`glyphShape(b)`), on the rod, on the target and on the curtain. Lane b of a facet lies (b − 1) ·
  0.30 along the edge from its middle, so the lanes run in the order of the fan. The lanes span ±0.41 for curtains and
  ±0.42 for badges, and fit the shortest edge (1.0). The dark frame spans up to ±0.54; it may pass the end of that edge,
  since it stands 0.70 outward, where the next facet's shapes have turned away. A badge without a curtain is missing
  light, a curtain without a badge is a stray, both together match. Sources are told apart by 1 … 4 pips, locked from
  free by cube and sphere.
- **C4: Who decides what is lit?** → Only `AuroraGeodeCrystal.readout`. The scene reads facets, exits, aurora and
  judgement from it. The exit point is source + direction · slack ÷ (normal · direction) on the plane of the first exit
  facet the readout names; this places the rod and decides nothing.
  - Rejected: a second exit comparison in the scene; a new public kernel function for one caller.
- **C5: How is the crystal solid built?** → The box 16 W × 16 H × 4 (sixteenths of a step), clipped by each bevel's own
  half-space with its offset times 16, every edge chamfered by depth 1, then scaled by 1/16 and laid down by one
  `Mesh.framed` call. For n facets the solid has 24 n vertices and 16 n − 4 triangles. The plan's model confirmed this
  with exact fractions on 79 crystals (69 of the curriculum, the fixtures and four extreme ones); 28 cuts at most of the
  64 allowed.
- **C6: What detail does each tier use?** → Rows of (bevel, source sphere, rod, small sphere) segments: tier 0: 3, 6, 3,
  3; tier 1: 2, 5, 3, 3; tier 2: 2, 4, 2, 2; tier 3: 1, 3, 2, 2. "Small sphere" is pips and spill beads. The bed, the
  crystal, the pins (2 segments), the badges, the ring and the frame are never reduced.
- **C7: What is recorded?** → Integers only, one line per part `<kind> <index> <records>`: ground `<W>,<H>`; crystal
  `<W>,<H>|<cuts>`; panes the facet indices; lattice the number of points; target `<k>:<mask>` for each facet with a
  target, joined by ";"; source `<x>.<y>` then `l` when locked; fan `<x>.<y>/<aim>|` and per band its exit facets joined
  by "+", bands joined by ";"; aurora the mask; verdict the physical judgement's text. Then `readout <readoutHash>` and
  `judgement <judge text>` (`impossible` on a certified-impossible level). A records digest is the SHA-256 of that text.
  The scene digest is the SHA-256 of "ag-scene 1\n<tier> <detail row>\n", the part lines with each mesh digest before
  the records, and the two closing lines.
- **C8: What happens between two settings?** → The compiler builds settled settings only. A picture in between is made
  from two settled snapshots and has no truth of its own.
  - A turn takes the shorter way round; a half turn (4 steps) runs counter-clockwise. A step moves in a straight line,
    which stays inside the crystal because the crystal is convex. Undo, redo and restart move each source on its own.
  - The aurora, the verdict and the records of an in-between picture are those of one of its two snapshots, never
    computed from an in-between pose.
  - The snapshot carries each source's point and aim, which is all R03-G23-05 needs. Who builds the moving shapes is
    clarify Q5.
- **C9: Is anything lifted into VisualCore?** → No. A lift needs two real callers. The facet frame (edge middle,
  outward, along, up) and the exit point have one caller each today; the round-four crystal games are not built. All
  shapes above are existing shared builders. If a second game needs the facet frame, that gate lifts it and this game
  forwards to it with its pins unchanged.

### Session 2026-12-26 (clarify)

Decided by the lead under the owner's standing delegation, each as the draft recommended.

- Q1: How does the player see into the crystal? → A: an open geode in this gate: a slab as floor and a low rim whose top
  (0.55) lies under the light plane (0.65); R03-G23-05 may add a translucent upper shell as a part of its own. Rejected:
  panes up to 1.02 now (this gate draws opaque, so they would hide the interior in its stills).
- Q2: Which camera? → A: a steep view of this game, yaw 0 (north is up) and pitch 1.0, with the shared target, distance
  factor and field of view; both values lie inside the shared orbit limits. One caller, so it stays in the game.
  Rejected: the shared view (pitch 0.35), in which a near curtain hides everything up to 1.01 units behind it at light
  height, against 0.24 units at pitch 1.0.
- Q3: Is the verdict part always built? → A: yes, from `physicalJudge`; the presenter chooses when to draw it, and
  R03-G23-07 decides that. Rejected: only after a commit (the compiler would need the outcome as input).
- Q4: Which CI group runs the scene suites? → A: group a (353 s today, before these suites), measured on the final tree
  before the push; above the 432 s warning line Aurora Geode moves to a new group h, because the suites are expected to
  add 90 to 115 s. Rejected: group e now (R03-G19 and R03-G20 still add suites there).
- Q5: Who builds the moving fan of a turn or step? → A: R03-G23-05 moves the settled meshes with a matrix and fades rods
  between two snapshots. Rejected: a second, unpinned entry point for fractional poses (a rod whose length follows no
  rule).

## Product meaning

The player looks down on a cut crystal lying on a dark round bed. Its bevelled floor carries a small pin on every point
where a light may stand, and a low glass rim runs along each facet. Balls are lights the player can move, blocks are
fixed ones, and the dots above a light count its number. Each light throws a narrow fan of three rays. A circle, a
triangle and a square mark them, and the same marks wait on the bed outside the facets that want them. Where a ray
leaves the crystal, a curtain of light rises outside that facet under the ray's mark. When a ray meets a corner, a bead
glows there and both neighbouring facets get their curtain. A mark without a curtain is still dark; a curtain without a
mark is stray. When every mark has its curtain and no curtain is alone, a ring closes around the bed.

This feature turns the exact truth (level and setting) into those meshes and records every source, exit, aurora and
judgement, so the picture always agrees with the judge. The meshes are made in code from the level's numbers, stay
inside a fixed vertex budget on every quality tier, and are closed and well formed.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every setting becomes a scene (Priority: P1)

For any curriculum level and any board setting the compiler produces one scene: bed, crystal, panes, pins, targets,
one light and one fan per source, one aurora part per lit facet, and the verdict.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 levels at their start and target settings on every tier and compare parts,
records and counts with the independent model.

**Acceptance Scenarios**:

1. **Given** a level of n sources and a setting, **When** it is compiled, **Then** the scene holds ground, crystal,
   panes, lattice, target, n sources, n fans, one aurora part per lit facet in compass order and one verdict (9 … 20
   parts over the curriculum, at most 22).
2. **Given** a setting, **When** compiled, **Then** every rod ends on its exit point, every spill has its corner bead
   and lights both facets, and every curtain stands exactly where the readout's aurora has that band.
3. **Given** a turn, **When** compiled again, **Then** the ground, crystal, panes, lattice, target, every source mark
   and every other fan are unchanged; **Given** a step, **Then** only the moved source's mark also changes.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene above its budget would drop frames or run out of memory on older devices.

**Independent Test**: the batch plan of every level, both settings and all tiers stays within the "Crystal solids"
budget, and vertices fall strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** it is within that tier's budget (tier 0: 262,144 vertices,
   32 draw calls, 8,192 instances; tier 3: 52,428, 32, 1,638).
2. **Given** the same setting on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, rods, marks, curtains, pins and pips in the same places.
3. **Given** a scene over a reduced test budget, **When** compiled, **Then** the compiler steps down one detail row at a
   time and records the row used; it never drops a part or a shape.

### User Story 3 - Well-formed meshes (Priority: P1)

Every part is valid: no degenerate or non-finite triangle, no bad index, closed, manifold and consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every part of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated, **Then** the report has no problem and no boundary
   edge.
2. **Given** a crystal with 4, 5, 6, 7 or 8 facets, **When** its solid is built, **Then** it has 24 n vertices and
   16 n − 4 triangles and every original facet survives the bevel.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier). Compiling never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps shaders portraying, not
deciding.

**Independent Test**: five pinned scene digests and all records digests are equal on the host and iOS 27.2 in debug
builds; the play fingerprint is unchanged after compiling and drawing.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform in a debug build, **Then** the scene digest
   is equal; **When** compiled in a release build, **Then** the records digest of SC-R03G2304-004 is equal (host, check
   `compile-time`).
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a witness, **When** its edits are replayed, **Then** each setting gives one scene and the last one shows
   `solved`.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on the iOS 27.2 simulator and kept as evidence.

**Why this priority**: the prompt requires code-only art proven by frames captured from the GL renderer, not mockups.

**Independent Test**: draw ag-001, ag-021, ag-041, ag-061 and ag-081 at their targets on tier 0, save each frame as PNG
with its SHA-256 and compare it with the CPU projection.

**Acceptance Scenarios**:

1. **Given** a drawn level, **When** the frame is read back, **Then** at least 95 % of the pixels the CPU projection
   covers have a lit pixel within 1 px, and at most 2 % of the pixels outside the mask widened by 1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial, and the game state is untouched.

### Edge Cases

- A crystal without cuts (40 levels): four facets; a corner spill lights two sides.
- A side of length 1 (the N side of ag-061, 4 × 5 with cuts 1, 2, 1, 1): the three lanes still fit.
- The shortest ray (a diagonal ray to a bevel one step away): 0.71 long; its rod is still 0.43 long.
- A source on another source's ray: rods pass through the mark; they are different parts and may cross.
- Two sources sending the same band to the same facet: one curtain (counterexample 2).
- Dark and stray at once: every stray curtain is drawn although the judgement names the dark band (counterexample 3).
- Four sources (allowed by the rules, not in the curriculum): the fixture `r03-g23-wide`, 10 × 10, 21 parts.
- A certified-impossible level (`r03-g23-cx-spill`): it compiles; the judgement line reads `impossible`, the verdict
  and every other record stay physical.
- A facet that is absent, or present without target and light: no badge and no curtain.
- A setting that is not a board, or a tier outside 0 … 3: refused (FR-R03G2304-012).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU scene on the next frame.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2304-001**: The compiler MUST be a pure function of (level, setting, tier) that returns an immutable
  snapshot: the parts in the order of C2, each with kind, index, colour role, mesh and records; the source poses; the
  readout hash; the judgement text; the tier and detail row; vertex and draw-call counts; the bounding sphere; a records
  digest and a scene digest. It MUST NOT read time, randomness, GPU state, UIKit or the curriculum's variety record.
- **FR-R03G2304-002**: World positions MUST follow the fixed layout of C1 for every level, and every shape MUST lie over
  the bed.
- **FR-R03G2304-003**: The ground, crystal, panes, lattice and target parts MUST depend on the level and detail row
  only. The crystal MUST be built from the level's own half-planes (C5). There MUST be one pane per present facet, one
  pin per interior point and one badge per target band.
- **FR-R03G2304-004**: Each source MUST have one mark (ball when free, block when locked, i + 1 pips) and one fan of
  exactly three rods that end on the exit points of the readout's facets, each with its band's glyph, and a corner bead
  exactly where a band leaves through two facets.
- **FR-R03G2304-005**: Facet k MUST have an aurora part exactly when its aurora mask is not 0, with one curtain per set
  bit in that band's lane. The verdict MUST follow `physicalJudge`: the ring for `solved`, the hollow frame on the named
  target for `dark`, the solid diamond on the named curtain for `stray`. No state may be told by colour alone. This is a
  rule about shapes and places in the scene. Whether each badge can be seen behind a lit curtain is not required here:
  the opaque curtains of C2 make that impossible, and R03-G23-05 must solve it (plan R1).
- **FR-R03G2304-006**: The records MUST state every value of C7 and MUST equal the kernel's readout and judgement.
- **FR-R03G2304-007**: The feature MUST provide the authored camera (clarify Q2) and, for R03-G23-06, the world centre
  of every source and interior point (§Hit targets). It adds no gesture.
- **FR-R03G2304-008**: Each tier MUST have the detail row of C6, and the scene MUST fit the tier's "Crystal solids"
  budget as planned by the shared batch planner. If it does not, the compiler MUST step down one row at a time, record
  the row, and refuse with `budget` when the last row does not fit. Parts and shapes are never dropped.
- **FR-R03G2304-009**: Every part MUST pass the shared validation with closure required, and its vertex and triangle
  counts MUST equal the formulas of §Model predictions. Shapes merged into one part MUST NOT share a position. They
  may run into each other only where a rod ends inside its own corner bead; every other pair of one part keeps a gap.
- **FR-R03G2304-010**: Level-only parts MUST be built once per detail row. Source, fan and aurora parts MUST be built
  once per key (C2, last column) through the shared `MeshCache`, so an edit rebuilds only parts whose key it does not
  hold. A part evicted past 256 entries is built again and MUST be equal. A cached snapshot MUST equal a fresh one. A
  probe suite MUST print every promised line of contracts/scene.md §7 once: pieces and rules bound per row, parts,
  counts, records digest and judgement of the 200 start and target scenes and of five fixture scenes, the cache keys and
  the step counts. The compile time is printed by the release test of SC-R03G2304-008, not by this suite.
- **FR-R03G2304-011**: Equal inputs MUST give bit-equal scenes in one build configuration; pins are compared in debug
  builds only. A replay MUST give one scene per setting. A picture between two settings MUST follow C8. Compiling or
  drawing MUST NOT change the play state. GPU copies MUST belong to the GL context that made them, MUST be released on a
  memory warning or context loss and rebuilt from the CPU scene; a failure MUST be reported with nothing partial drawn.
- **FR-R03G2304-012**: Invalid input MUST be refused with a typed error of reason code `r3-g23.scene` before anything is
  built, in this order: `tier` (outside 0 … 3); `sources` (another source count); then per source i `aim <i>` (outside
  0 … 7), `point <i>` (not interior), `shared <i>` (on an earlier source's point); then per locked source `locked <i>`
  (not as stored). The setting checks are those of `isBoard` in its order and MUST accept exactly what it accepts.

### Input schema

| Field | Type | Range |
|---|---|---|
| `level` | `AuroraGeodeLevel` | a checked level: W, H 4 … 10; four cuts; 1 … 4 sources; locked sources fewer than all; 8 target masks 0 … 7, at least one not 0; budget 1 … 40; start not solved |
| `setting` | `AuroraGeodeSetting` | a board of the level: one source per level source, aims 0 … 7, distinct interior points, locked sources as stored |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: no float decides an exit, a spill, an aurora or a judgement.
- Bounded work: at most 22 parts and 18,981 vertices per scene (rules bound, drafting figure); one cache of at most 256
  entries and the shared default of 32 MiB.
- No part, record or digest depends on the iteration order of a dictionary or set.
- Every part watertight, every edge shared by exactly two consistently wound triangles, faces outward.
- The compiler holds no GL object; `PartMeshDrawing` (PartMeshDrawing.swift:44) owns the GPU copies.
- No new GLSL, asset, font, third-party code, network, purchase or tracking code.

### Key Entities

Public type names take the full prefix `AuroraGeodeScene…`, since the shorter `Aurora…` is used by the experiences
Aurora and Aurora Loom.

- **Scene part**: kind, index, colour role, mesh, records.
- **Scene snapshot**: everything listed in FR-R03G2304-001.
- **Source pose**: point, aim and lock of one source.
- **Detail table**: the four rows of C6.
- **Scene cache**: level-only parts per row and keyed source, fan and aurora parts of one level.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2304-001**: 100 % of the 100 levels compile at start and target on tiers 0 … 3 (800 scenes) with the model's
  parts, vertices and triangles.
- **SC-R03G2304-002**: 100 % of those scenes fit their tier's budget without a step-down, and each row has strictly
  fewer vertices than the row before.
- **SC-R03G2304-003**: 100 % of their parts validate as closed with no problem.
- **SC-R03G2304-004**: The records of all 200 start and target settings equal the independent model's (joined digest
  `d94f22a1…`, a drafting figure re-computed at plan).
- **SC-R03G2304-005**: 5 pinned scene digests (ag-001, ag-021, ag-041, ag-061, ag-081 at their targets, tier 0) are
  equal on the host and iOS 27.2 in debug builds; iOS 26.5 follows at X-R03-G23.
- **SC-R03G2304-006**: 5 stills on iOS 27.2 meet the coverage bounds (at least 95 %, at most 2 % stray) and are kept as
  PNG with SHA-256.
- **SC-R03G2304-007**: Each of the 6 refusal reasons is shown by at least one input, with 0 changes to the play
  fingerprint, and the 3 counterexamples are caught.
- **SC-R03G2304-008**: Compiling the largest curriculum scene on tier 0 is printed as `PROBE compile-ms <value>` by a
  release-build probe; the value is read against 50 ms, a higher one is noted as a finding in the task, and no test
  asserts it. Device timing waits for the device campaign.

## Model predictions (drafting figures)

A light Python model was written for this draft on 2026-12-26 from the rule text. It reads the stored curriculum itself
and imports no repository code. It first reproduced the two readout hashes pinned in AuroraGeodeCrystalTests.swift:43
and :47 (`8c06f581…`, `c2156876…`) and the catalog digest `264830f1…`; every stored target is `solved` and no start is.
**Everything below is a drafting figure**: the plan re-computes it and the Swift probe is the evidence.

**Facts of the curriculum**: 1, 2 and 3 sources in 20, 40 and 40 levels; no, one and two locked sources in 28, 52 and 20
levels; 0, 2, 3 and 4 cuts in 40, 14, 21 and 25 levels; sides 4 … 8; at most 40 interior points. Starts are `dark` 99
times and `stray` once (ag-082). The witnesses hold 311 edits (107 turns, 204 steps) over 411 settings.

**Pieces** (vertices / triangles):

| Row | Bevelled box (pane, curtain, block) | Source ball | Rod | Small sphere |
|---|---|---|---|---|
| 0 | 380 / 588 | 145 / 264 | 44 / 72 | 37 / 60 |
| 1 | 212 / 300 | 101 / 180 | 44 / 72 | 37 / 60 |
| 2 | 212 / 300 | 65 / 112 | 22 / 32 | 17 / 24 |
| 3 | 92 / 108 | 37 / 60 | 22 / 32 | 17 / 24 |

On every row: bed 100 / 192; crystal 24 n / 16 n − 4 for n facets; pin 17 / 24; circle badge 72 / 44; triangle 18 / 8;
square and diamond 24 / 12; ring 245 / 384; frame 25 / 32.

**Scenes** (vertices / triangles):

| Scene | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|
| ag-001 target (still) | 9 | 3,961 / 5,772 | 2,741 / 3,672 | 2,619 / 3,448 | 1,751 / 2,052 | solved |
| ag-021 target (still) | 14 | 7,381 / 10,472 | 5,109 / 6,560 | 4,785 / 5,968 | 3,169 / 3,368 | solved |
| ag-041 target (still) | 16 | 8,567 / 12,224 | 5,835 / 7,532 | 5,567 / 7,044 | 3,619 / 3,920 | solved |
| ag-061 target (still) | 20 | 12,003 / 17,140 | 8,051 / 10,348 | 7,561 / 9,456 | 4,745 / 4,936 | solved |
| ag-081 target (still) | 18 | 11,697 / 16,764 | 7,913 / 10,260 | 7,443 / 9,404 | 4,747 / 5,076 | solved |
| ag-077 target (largest, row 0) | 18 | 12,563 / 17,964 | 8,443 / 10,884 | 7,933 / 9,956 | 4,997 / 5,244 | solved |
| ag-098 target (largest, rows 1 … 3) | 19 | 12,533 / 17,952 | 8,457 / 10,956 | 8,003 / 10,132 | 5,095 / 5,472 | solved |
| ag-010 start (least) | 10 | 3,690 / 5,348 | 2,470 / 3,248 | 2,348 / 3,024 | 1,480 / 1,628 | dark:0.1 |
| `r03-g23-fx-small` start | 14 | 7,242 / 10,460 | 4,802 / 6,260 | 4,498 / 5,704 | 2,762 / 2,912 | dark:4.1 |
| `r03-g23-wide` start | 21 | 12,030 / 17,236 | 8,494 / 11,140 | 7,846 / 9,956 | 5,334 / 5,908 | dark:0.0 |
| rules bound | 22 | 18,981 / 26,952 | 13,057 / 16,788 | 12,317 / 15,448 | 8,089 / 8,676 | — |

- The rules bound takes every part at its largest, reachable or not: 8 facets, 81 points, all 24 bands wanted and lit, 4
  sources with 3 locked, 12 spills. Its largest part is the panes with 3,040 vertices. It fits every tier (262,144,
  157,286, 91,750 and 52,428 vertices), so no legal scene steps down; the step-down is tested with a reduced budget.
- Sums over the 200 settings: 1,538,637, 1,043,701, 982,845 and 630,197 vertices on rows 0 … 3.
- Memory of one snapshot at the rules bound: about 1.5 MB on row 0 and 0.6 MB on row 3 (64 bytes per vertex and 12 per
  triangle, assumed).
- Over the 311 witness edits the fan changes 311 times, the source mark 204 times (the steps) and the verdict 200 times;
  0 … 7 aurora parts change, none at all in 21 edits. All 100 witnesses need 1,897 cached parts per row; one level needs
  at most 35 (ag-081), so 140 entries on four rows.
- Of 3,003 rays, 880 spill at a corner and 305 end on a half step. 89 of the 100 targets need a spill.
- Records of `r03-g23-fx-small` at `3.1/3,2.1/5` (records digest `cf5aba27…`; the readout is the committed pin):

  ```text
  ground 0 5,4
  crystal 0 5,4|0,0,2,2
  panes 0 0,2,4,5,6,7
  lattice 0 10
  target 0 2:3;4:2;5:7;6:4
  source 0 3.1
  source 1 2.1
  fan 0 3.1/3|2;2+4;5
  fan 1 2.1/5|5;5;5+6
  aurora 2 3
  aurora 4 2
  aurora 5 7
  aurora 6 4
  verdict 0 solved
  readout c21568769c04683684a0c192c94e73307aa98ca6c618055bf0f24fe2db7227e8
  judgement solved
  ```

- Mesh and scene digests are unknown until the Swift compiler runs.

## Seeds and varieties

The compiler has no seed and draws no random number. Everything that varies between levels (crystal, cuts, sources,
targets) comes from the stored level, whose seeds belong to R03-G23-03. The stored palette and variety values
(`causticGlow`, `facetSheen`, `shimmerPace`) are look hints for R03-G23-05: this compiler does not read them, and two
levels that differ only in them give equal scenes.

## Hit targets for R03-G23-06

Touchable: the source marks, and the interior points around a selected source as step targets. A turn needs an aim
control that R03-G23-06 designs. Panes, badges, curtains and the verdict are for reading only.

Distance between neighbouring lattice points at light height on a view of 390 × 844 points (drafting figures, least
value over each crystal):

| Crystal | Steep view (chosen, clarify Q2) | Shared view (rejected, clarify Q2) |
|---|---|---|
| ag-001, 5 × 4 | 32 pt | 19 pt |
| ag-041, 7 × 5 | 25 pt | 14 pt |
| ag-081, 8 × 5 | 24 pt | 13 pt |
| rules, 10 × 10 | 16 pt | 9 pt |

All are below 44 points, so R03-G23-06 cannot give each point its own full target. It must choose the nearest source or
point within the shared touch radius (at least 22 points, `ScenePicker.touchPick`), or let the player select a source
first and then a direction, or zoom. This feature supplies the world centres and does not settle the gesture.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of edits is a list of settings, and each is compiled on its own. Tested twice and
  compared whole: the witnesses of the five still levels (21 settings with their starts) and the four-edit path of
  `r03-g23-fx-small` (5 settings), at tier 3. The step check (only parts whose records changed differ) covers all 311
  witness edits. The other 95 witnesses are bounded by argument: compiling is a pure function of level, setting and row,
  and their start and target scenes are in the 800-scene sweep.
- **Response to invalid action**: a refused edit (locked source, outside the crystal, occupied point, unchanged aim,
  spent budget, stale tick) changes nothing in the kernel, so the scene stays the same. A setting that is not a board is
  refused by the compiler (FR-R03G2304-012).
- **UI behaviour**: no controls and no text in this gate. The kernel's `describe` texts give VoiceOver its words later.
- **Limits**: 22 parts, so 22 draw calls and 22 instances of 32 and 1,638 allowed; 81 pins, 12 rods, 24 badges, 24
  curtains, 10 pips.
- **Accessibility**: every state is told by shape, count or place. The scene has no clock, so Reduce Motion belongs to
  R03-G23-05 and R03-G23-07.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network or tracking code.

## GL-still acceptance (code-only procedural art)

- Five stills at 256 × 256 through the shared off-screen path (RenderHost.swift:499) with the shared Lambert part
  drawing, black clear colour and the authored camera of clarify Q2.
- Drafting sizes with the steep view: one lattice step is about 23 px in ag-001 and 17 px in ag-081; a rod is then about
  1.4 and 1.0 px wide, a curtain 5 and 4 px, a badge 5.6 and 4.1 px. The plan measures the bounding radii.
- Colour roles (linear RGBA, for these stills only): ground (0.16, 0.20, 0.28, 1), crystal (0.45, 0.55, 0.70, 1), panes
  (0.60, 0.75, 0.85, 1), lattice (0.80, 0.82, 0.88, 1), target (0.90, 0.75, 0.40, 1), source (1.00, 0.95, 0.80, 1), fan
  (0.95, 0.85, 0.55, 1), aurora (0.45, 0.95, 0.75, 1), verdict (1.00, 1.00, 1.00, 1).
- **What the stills must show**: the five solved scenes, each with one renderer per part (9, 14, 16, 20 and 18 parts, in
  the order above) and the coverage bounds of US5. The coverage compares outlines only: most of a picture is the bed,
  so a missing curtain in front of it would not lower the figure. The renderer count and the look at the pictures cover
  that.
- **What they are not asked to show**: a badge behind a lit curtain (plan R1), and the frame and the diamond, since all
  five scenes are solved. Those two shapes are proved by the closed-part, record and place tests on the 100 starts (99
  `dark`, one `stray`).
- Evidence: `PROBE still <id> <runtime> sha256=<hex>` and the measured coverage
  (`PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`) per frame, and the PNGs with `SHA256SUMS`
  under `docs/apps/aurora-geode/stills/ios27/`. They are real frames of the GL renderer on a simulator, never mockups
  and never device evidence.

## Counterexamples (real cases the compiler must catch)

Found by the model in the committed curriculum; the scene tests reproduce them.

1. **A corner spill drawn on one facet.** At ag-002's target `1.1/0` (4 × 4, no cuts) band 2 runs from (1, 1) to the
   corner (4, 4) and leaves through E and N. A compiler that takes only the first exit facet leaves the wanted square on
   N without a curtain although the level is solved. 880 of 3,003 rays spill, and 89 of 100 targets need it.
2. **An aurora taken from the moved source alone.** The second edit of ag-021 turns source 1 at (2, 2) from aim 7 to 4;
   its band 0 leaves the S facet. Source 0 at (2, 3), aim 0, still sends band 0 through the corner of S and E, so the S
   curtain of band 0 must stay. This happens in 81 of the 311 witness edits.
3. **Only the named fault drawn.** ag-001 starts at `1.1/0` with the judgement `dark:4.0`, and three stray curtains
   stand on E (band 1), N (band 2) and S (band 0). A compiler that draws what the judgement names hides them. 219 of the
   411 witness settings are dark and stray at once.

## Impossible states

A rod that ends off its exit point; a spill without a corner bead or a bead without a spill; a curtain for a band the
facet does not receive, or a missing one for a band it receives; a badge without a target band; an aurora part on an
absent or unlit facet; a locked source drawn as a ball; a pip count other than i + 1; a pin off an interior point; a
ring on a setting that is not solved, or a frame or diamond on another band than the judgement names; a readout line or
judgement text other than the kernel's; a scene of a setting that is not a board; a part with a boundary edge; a scene
above its tier's budget; an aurora computed for a picture between two settings.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument |
|---|---|
| `budget` on tiers 0 … 3 | the rules bound per row is below each tier's budget |
| the exact solid refuses (range, cut limit, facet removed, emptied) | coefficients at most 2, offsets below 500, at most 28 of 64 cuts; every side is at least 16 units long and the slab 4 thick against a bevel of 1 |
| `framed` refuses | unit axes built from compass normals (length error far below 1e-9), scale 1/16 or 1, finite origins |
| `bevelledBox` refuses | pane length at least 0.92; all sizes positive; bevels below half the smallest side |
| `capsule` or `sphere` refuses | the shortest ray is 0.71 long and the rod starts at 0.28; radii positive; at least 2 segments |
| `beads` refuses | at least one interior point (the source stands on it), at least one target band, equal counts |
| `glyphShape`, `flatPrism`, `band` refuse | fixed positive radii and depths; R at least 3.92 |
| `merged` over its budget | largest part 3,040 vertices of 262,144 |
| cache eviction during a witness replay | at most 140 of 256 entries for the stored witnesses |

## Rejection as a duplicate

This feature is rejected if it copies R03-F04 geometry or R03-F06 batching instead of calling the shared builders,
validation, cache, planner, framing, coverage and part drawing; if `AuroraGeode` already held a scene compiler (it does
not: the folder holds `Core` and `CoreTests` only, checked 2026-12-26); if it decides an exit, an aurora or a judgement
itself; if it uses another game's scene types; or if it keeps a helper that a second existing game needs.

Compared with the nearest games:

- **Geode Locksmith (R03-G25)**, the nearest in name and material: nested hexagonal rings turned about a core, crystals
  on their cells and one cut that lays a key open. It has no light, no ray and no facet that receives anything; Aurora
  Geode has no ring, no cut move and no key. Geode Locksmith has no scene yet (`Core` and `CoreTests` only), so its
  own gate must keep the hexagonal rings and avoid the round bed with curtains.
- **Color Alchemy Spires (R03-G05)**, the nearest picture with beams: spires of stacked discs on a grid, tubes of light
  that cross the board and change hue at each disc. Its light enters from outside, passes through pieces and is read by
  colour steps; here the light starts inside one solid, never changes, and is read where it leaves.
- **Phase Garden and Time-Lock Labyrinth** share the round bed or the lattice pitch and the glyph shapes, not the
  picture: both show a run over time, and this scene has no time.

Not reused by decision: `Mesh.sectorRing`, `SpokeLayout`, `Mesh.loft`, `Mesh.tickRibbon` and
`PolytopeMeshes.edgeTubes` (open tubes, so a part made of them is not closed; an edge glow is R03-G23-05's choice).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills, in order.
- Checks run through `python3 scripts/migration_ledger.py run-check --gate R03-G23-04 --name <name> -- <argv>` with
  relative paths and no shell. The plan holds the complete list; the core ones are:

| Name | Argv |
|---|---|
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests --skip AuroraGeodeScenePinSetTests` (twice for the RECORD rule: `host-scene-a2`) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeScenePinSetTests` |
| `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` (R03-G23-01 … 03 unchanged) |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeSceneTests AuroraGeodeExperienceTests --result-name r03g2304-sim-27` |
| `stills-27` | as `sim-27` with `--only-testing AuroraGeodeExperienceTests/AuroraGeodeStillTests --result-name r03g2304-stills-27`; the stills folder is an exported variable, never an argument |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter 'AuroraGeodeSceneTests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` (the `\|` is a plain `|`) |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2304-ag-api.txt --update` (208 declarations, 0 undocumented before this gate) |
| `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group a filter of ci.yml, re-read at the run>` |
| `docs`, `catalog` | `python3 scripts/validate_docs.py`; `python3 scripts/build_catalog.py --check` (last) |

- `<export>` is the relative path of an export of the commit outside the documents folder. No VisualCore file changes,
  so the API baseline (6,591 declarations at `8470fde07`) stays and the reference regression is not due.
- Evidence of this gate: host and iOS 27.2 simulator. At X-R03-G23: the scene suites and stills on iOS 26.5 and the
  comparison of both runtimes within 2/255. No device run before ImplementationLock-100. No figure here is a device
  measurement.
- README.md and `docs/automatedtesting.md` are updated with the record.

## Files (proposed; none exists yet)

- `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeScene.swift`: kinds, roles, parts, detail table, errors,
  snapshot.
- `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCompiler.swift`: layout, parts, records, compiler.
- `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCache.swift`: the per-level cache.
- `Packages/ExperiencesRound03/AuroraGeode/SceneTests/`: `AuroraGeodeSceneFixtures.swift` (independent model, shared
  walks), `AuroraGeodeSceneTests.swift`, `AuroraGeodeScenePinSetTests.swift`, `AuroraGeodeSceneProbeTests.swift`.
- `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeStillTests.swift`: the stills.
- `docs/apps/aurora-geode/stills/ios27/`: five PNGs and `SHA256SUMS`.
- Edits: `Packages/ExperiencesRound03/Package.swift` (targets and products `AuroraGeodeScene`,
  `AuroraGeodeExperience` and their tests); `.github/workflows/ci.yml` only after the measurement of clarify Q4;
  `README.md`; `docs/automatedtesting.md`.

## Assumptions

- The shared Lambert part drawing is enough to prove geometry; the look is R03-G23-05's.
- The stored curriculum does not change before this gate is recorded; if it does, every figure above is re-computed.
- The curriculum has no level with four sources; the fixture `r03-g23-wide` stands for them.
- Scene tests rebuild the kernel fixtures they need as literals, since those are internal to `AuroraGeodeCoreTests`, and
  compare their fingerprints with R03-G23-01's.
