# Feature Specification: R03-G25-04 — Geode Locksmith: procedural geometry scene compiler

**Feature Branch**: `r03-g25-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Draft

**Ledger gate**: R03-G25-04 (migration ledger, game feature of experience R03-G25) · FR-R03G2504-###,
SC-R03G2504-###, T-R03G2504-###

**Input**: the archived R03-G25-04 `/speckit-specify` prompt (round3.md line 26966) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Product intent: "Cut and rotate nested geode rings to align hidden crystalline keys." Hero art: "iridescent
concentric shells and sparkling interior facets; Beveled polyhedra, faceted signed-distance fields, instanced lattices
and faux dispersion." Math foundation: "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust predicates."
Solver basis: "exact discrete state BFS + convex clipping check on candidate action."

**Math basis of this game (R03-G25-01, committed)**: a geode is the hexagonal disc of axial cells within R = 2 or 3
rings of an empty core. Each ring holds at least one crystal and has a turn 0 … 5; turn t moves its crystals t
sixth-turns counter-clockwise about the core, one being (q, r) → (−r, q + r). Some rings may be locked. One cleavage cut
is a normal 0 … 5, for (1, 0), (1, 1), (0, 1), (−1, 0), (−1, −1), (0, −1), and an offset −R … R. A cell lies on the
cut's side when n·(q, r) ≤ offset. The key is the set of placed crystals on that side. The judgement names the first
target cell missing from the key (`missing`), else the first key cell outside the target (`excess`), else `solved`. An
edit turns a free ring, turns the cut or shifts it, by one step.

**Source provenance**: the archived prompt (`python3 scripts/planning_index.py prompt --feature R03-G25-04 --stage
specify`); the R03-G25 design in `docs/archive/planning/rounds/round3.md` (from line 26663);
`docs/catalog/experience-catalog.json` (from line 14824: premium, family "Crystal solids", geometry "generated bevel
prisms, layered facet reflection and gradient interiors", risks "zero-area faces, z-order transparencies, unmanifold
mesh"); R03-G25-01 … 03 (below); the scene compilers of Moire Observatory (R03-G22-04) and Aurora Geode (R03-G23-04) as
the pattern and their look gates R03-G22-05 and R03-G23-05 for what a look needs later; the shared geometry of
VisualCoreScenes; `docs/architecture/batching-picking-audit-round3.md`. Code was read at commit `2dbb27061` and the
commits after it on 2026-12-27. Counts come from this draft's independent model (§Model predictions).

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G25 only: no app target, bundle identifier, scheme or store listing, and no presenter or registration
  (R03-G25-10 and X-R03-G25). The experience is premium through the shared purchase controller, which this feature does
  not touch. No advertising of any kind. The source's price, "no IAP" and device-campaign text is ignored.
- **No new renderer, no shader, no GL object in the compiler.** The compiler is pure CPU code. Its meshes are drawn
  through the existing OpenGL ES → ANGLE → Metal path with the shared Lambert part drawing, only to prove the geometry.
  Iridescence, faux dispersion, glints, translucency and motion are R03-G25-05's; touch is R03-G25-06's.
- **Exact, not "epsilon-scaled".** The kernel compares integers. No scene decision uses a tolerance; the search and the
  clipping check named in the source belong to R03-G25-02 and are not repeated here.
- **Device-only items:** none in this gate; frame time and memory on D1 … D3 wait for ImplementationLock-100.
  **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G25-01 (pass): `GeodeLocksmithLevel` (GeodeLocksmithLevel.swift:166), `GeodeLocksmithState` (:94);
    `GeodeLocksmithGeode.normals` (GeodeLocksmithGeode.swift:77), `placed` (:108), `readout` (:124; rings, key, target,
    judgement), `judge` (:137), `physicalJudge` (:147), `ringID` (:247), `readoutHash` (:274), the colour-free texts
    `describe` (:300, :323) and `describeCut` (:338); `ActionRejected` (GeodeLocksmithPlay.swift:57).
  - R03-G25-02 (pass): `GeodeLocksmithPuzzle.isBoard` (GeodeLocksmithSolver.swift:271), `GeodeLocksmithReplay.actions`
    (GeodeLocksmithReplay.swift:31) and `verify` (:62).
  - R03-G25-03 (pass): `GeodeLocksmithCurriculum.load()` (GeodeLocksmithCurriculum.swift:510), 100 levels, file SHA-256
    `661e7d85…`, catalog digest `e18d068d…`. It is the direct dependency of this gate.
- **What those gates asked of this one, and where it is answered:**

| Request | From | Answer |
|---|---|---|
| Draw each crystal at its CPU cell at rest; animate only between two CPU states | G25-01 plan, residual risk | C1, C8, FR-002 |
| Draw the cut exactly between the last kept row and the first dropped row, never through a crystal | G25-01 and G25-02 plans | C1, FR-005 |
| Keep decoration inside each crystal's footprint | G25-01 and G25-02 plans | C5, FR-004 |
| Distinct marks for key, missing and excess cells | G25-01 plan | C3, FR-004, FR-006 |
| Show a crystal as opened only when `key` lists it; the drawn key equals `key` | G25-02 plan | C4, FR-004 |
| Show the lock of every locked ring | G25-02 plan | C3, FR-003, FR-004 |
| Draw gl-093 (19 crystals) and gl-100 first; if unreadable, narrow band 5 | G25-03 plan §Pre-mortem | US5, SC-006, Q5 |
| Lift the four curriculum helpers shared with Snowflake Foundry | G25-03 tasks | C9, Q2 |

## Lessons applied up front

From the executed gates R03-G20-04 … R03-G23-04 and the look gates R03-G22-05 and R03-G23-05:

- **Contract compile first.** The contract's declarations and the test-side names are compiled before anyone drafts.
- **Debug-only mesh digests.** The optimiser changes the last bit of sine and cosine, so mesh and scene digests are
  pinned and compared in debug builds only. Records digests hold in every build.
- **RECORD rule.** A pin starts as "RECORD", prints itself and is written in after two agreeing exit-0 host runs. A
  sealed gate never holds "RECORD".
- **One level-only camera.** A bounding sphere that moves with the verdict makes the picture jump. Here centre and
  radius depend on R only.
- **Marks lie flat and side by side.** Pips stacked upright were 1.3 px high at 256 px, raised badges hid each other,
  and a frame hid its own badge. No mark here is stacked over another mark, and no mark relies on being counted.
- **Readable means a number.** Every kind of mark has a visible-pixel count at 256 × 256 with all occluders drawn.
- **Coverage alone proves an outline.** A missing part in front of the bed does not change it, so the stills have a
  second measure per part kind.
- **Flat normals.** `Mesh.band` smooths its top into a dome. Every flat shape here is a flat prism or an exact solid.
- **A stable vertex layout for the look.** R03-G25-05 will give pieces of a part their own codes. The merge order and
  the vertex count of every piece follow from the records and the detail row alone.
- **Unique suite names, short tests, no wall-clock assertion**, simulator tests from an export outside the documents
  folder, and the state of CI stated as it is without waiting for it.

## Clarifications

### Session 2026-12-27 (specify; decisions recorded autonomously)

Decided under the owner's standing delegation. All of it is a proposal until built. World axes: x to the east, y up, −z
to the north. One lattice step is one world unit.

- **C1: Where does everything stand?** → One fixed layout. Cell (q, r) stands at x = q + r ÷ 2, z = −r · √3 ÷ 2.
  - A sixth-turn of the kernel is then a turn by 60° counter-clockwise seen from above. A position is always computed
    from the cell `placed` returns, never by repeated rotation.
  - Normal n points to the angle −30° + 60° · n from east. Rows of cells across it are √3 ÷ 2 ≈ 0.866 apart. The cut
    stands at n·(q, r) = offset + ½, at the signed distance (offset + ½) · √3 ÷ 2 from the core, so it is 0.433 from the
    nearest cell centres on both sides and passes through none.
  - The rings are hexagonal, corners at 0°, 60°, …, like the cells of a ring. A sixth-turn maps each ring onto itself.
  - Rejected: a scale fitted per level (the step would differ between levels); the cut drawn at n·(q, r) = offset, which
    would split 386 crystals in 191 of the 200 start and target scenes (model).
- **C2: What does the picture look like?** → An opened geode seen steeply from above: a six-sided rind crusted with
  small crystals, and inside it two or three flat hexagonal shells around a small core. Eight part kinds in this order;
  every part is one closed world-space mesh. With A = R + ½, "circumradius" is measured to a corner:

| Part | Object | Shape and place | Shared builder | Depends on |
|---|---|---|---|---|
| `geode` 0 | floor, core plate, rim, crust | hexagon floor, circumradius A + 0.20, y −0.16 … −0.10; core plate 0.44, y −0.08 … 0.02; rim ring A + 0.05 … A + 0.45, y −0.16 … 0.10; crust ring A + 0.50 … A + 0.95, y −0.40 … −0.06 | `Mesh.flatPrism` (MeshPlacement.swift:61), `MeshOutline.polar` (MeshOutline+Polar.swift:30), `Mesh.sectorRing` with 6 sectors of 1 step (MeshPlacement+SectorRing.swift:26) | level |
| `druse` 0 | small crystals on the crust | 96, 72, 48 or 24 pointed crystals (scale 0.22, 0.26, 0.30) in two staggered lines per side | `ExactPolytope`, `PolytopeMeshes.mesh` (PolytopeMeshes.swift:49), `Mesh.framed` (MeshPlacement+Frame.swift:35) | level, row |
| `seats` 0 | the wanted cells | per target cell a hollow hexagon 0.32 … 0.44, y 0.005 … 0.05 | `Mesh.sectorRing` | level |
| `shell` i | ring i + 1 | hexagonal band i + 0.545 … i + 1.455, y −0.08 … 0, and one turn stud: a ball of radius 0.085 on a free ring, a cube of 0.14 (bevel 0.02) on a locked one | `Mesh.sectorRing`, `Mesh.beads` (MeshPlacement+Beads.swift:35) | row, i, turn |
| `crystals` i | the crystals of ring i + 1 | per crystal, on its cell: standing in full when in the key, a flat stub when cleaved off; pointed six-sided on a free ring, square block on a locked one (C5) | `ExactPolytope`, `PolytopeMeshes.chamfered` (blocks), `PolytopeMeshes.mesh`, `Mesh.framed` | row, i, turn, kept set |
| `cut` 0 | the cleavage cut | a low ridge 0.05 thick, y 0.01 … 0.16, along the line of C1 from rim to rim; at each end on the rim a triangle (0.26, y 0.105 … 0.19) whose tip points to the kept side | `Mesh.flatPrism`, `MeshOutline.polar` | normal, offset |
| `verdict` 0 | the physical judgement, on the core | `solved`: a disc (0.34); `missing`: a triangle (0.36); `excess`: a six-pointed star (0.38, 0.22); y 0.025 … 0.085 | `Mesh.flatPrism`, `MeshOutline.glyphShape`, `MeshOutline.polar` | judgement |
| `fault` 0 | the named cell (absent when solved) | `missing`: a triangle (0.24, y 0.135 … 0.185) over the cell; `excess`: a six-pointed star (0.45, 0.30, y 0.005 … 0.06) around the crystal's foot | as `verdict` | judgement |

  The ridge ends 0.20 before the middle of each triangle. That middle lies on the middle line of the rim at every
  setting. Nothing is a new primitive.
- **C3: How is every rule element told apart without colour?** → By shape and place.

| Rule element | Shape that tells it |
|---|---|
| ring membership | concentric hexagonal bands with a dark groove between them |
| free or locked ring | pointed six-sided crystals and a ball stud, or square blocks and a cube stud |
| a ring's turn | the place of its stud: between ring-corner t and the next corner; it moves one corner per turn |
| the cut and its kept side | the straight ridge; both end triangles point to the kept side |
| kept or cleaved crystal | full height (0.595 or 0.62 pointed, 0.50 block) or a flat stub (0.12) |
| wanted cell | a hollow hexagon around the cell |
| matched, missing, excess, idle | seat with full crystal; seat with nothing or a stub; full crystal without seat; stub or bare floor |
| the judgement and its cell | disc, triangle or star on the core; the same triangle or star on the named cell |

- **C4: Who decides what is kept?** → Only `GeodeLocksmithGeode.readout`. The scene reads the placed crystals, the key
  and the judgement from it and stands a crystal up exactly when the key lists its cell. The place of the ridge follows
  from the normal and offset and decides nothing. Rejected: a side test in the scene.
- **C5: How are the crystals built?** → As exact solids in thousandths of a step, laid down by one `Mesh.framed` call.
  - The pointed crystal uses the six integer side normals (±26, 0, ±15) and (0, 0, ±30) with offset 7,280, so its
    corners are 0.2802 from its middle. The cap normals add 28 upwards, with offset 17,360. All six caps then meet in
    one point at height 620 and meet the sides exactly at 360: no sliver face can arise.
  - With the ridge bevels of rows 0 and 1 the tip ends at 595; on rows 2 and 3 it is at 620.
  - The bevels are explicit further half-spaces: upright edges and cap ridges on rows 0 and 1, the shoulder (and a
    stub's top edge) on row 0. `PolytopeMeshes.chamfered` is not used here: it adds reduced normals. Four of
    the sides are then 30 long, two are 3 and the base is 1, so its cuts would lean to one side or remove faces.
  - The block is a box 380 × 380 × 500 (or 120) with every edge chamfered by 40 on row 0 and 24 on row 1. Its normals
    have equal length, so `chamfered` is right for it. Blocks turn with their ring.
  - Every crystal lies within 0.2802 of its cell centre. A seat's inner edge starts at 0.2796 on its flat sides, where
    the pointed crystal reaches 0.243. A block's corner reaches at most 0.2687 and stays 0.020 clear of the seat.
- **C6: What detail does each tier use?** → Rows of (druse crystals, crystal bevels, ball segments): tier 0: 96, all, 4;
  tier 1: 72, uprights and ridges, 3; tier 2: 48, none, 3; tier 3: 24, none, 3. Floor, bands, seats, ridge, marks and
  cube studs are never reduced. No tier leaves out a rule element.
- **C7: What is recorded?** → Integers only, one line per part `<kind> <index> <records>`: geode and druse `<R>`; seats
  the target cells joined by ";"; shell the turn, then `l` when locked; crystals each placed cell with "+" (kept) or "-"
  (cleaved), joined by ";", then `l` when locked; cut `<normal>/<offset>`; verdict `solved`, `missing` or `excess`;
  fault the judgement's text. Then `readout <readoutHash>` and `judgement <judge text>` (`impossible` on a
  certified-impossible level). A records digest is the SHA-256 of that text and does not depend on the tier. The scene
  digest is the SHA-256 of "gl-scene 1\n<tier> <detail row>\n", the part lines with each mesh digest before the records,
  and the two closing lines.
- **C8: What happens between two settings?** → The compiler builds settled settings only; the snapshot carries each
  ring's turn and lock and the cut's normal and offset. A picture in between comes from two settled snapshots, has no
  truth of its own, and takes its key, verdict and records from one of them.
  - **Hand-over to R03-G25-05:** a hexagonal ring cannot turn in its own plane. Its corners reach i + 1.455 while the
    next ring starts at (i + 1.545) · 0.874 on its flat sides, so it would cut through its neighbours. The look must
    lift a turning ring clear (a full crystal is at most 0.62 high) or crossfade. With Reduce Motion it shows the final
    setting only.
- **C9: What is shared with Snowflake Foundry?** → Six pieces of VisualCore that R03-G24-04 lifts before this gate
  implements (its clarify Q5); this gate adopts them and lifts nothing.
  - Four curriculum helpers: a `CurriculumBandAssembly.assemble` that stamps slot and attempt; the image of a facet
    index and sorted images of cells for `HexSymmetry`; the check of an entry's place beside
    `CurriculumDocument.decodeCatalog`; and a `CurriculumRepair` that keeps the fewest solutions. R03-G24-04 forwards
    this game's curriculum code to them.
  - The hexagonal world layout (cell → world point by C1, origin at the core).
  - A test-side raster beside `ProjectedCoverage` that names the nearest mesh and triangle at each pixel (SC-006).
  - Every stored digest and pin of this game stays unchanged.

### Session 2026-12-27 (clarify)

The lead decided these under the owner's standing delegation (CLAUDE.md rule 7).

- Q1: Which camera? → A: A steep view of this game, yaw 0 (north is up) and pitch 1.1, with the shared target, distance
  factor and field of view; it lies inside the shared orbit limit of 1.2. At 256 px every seat then shows at least 57 %
  of its area, and at least 65 px.
  - Rejected: pitch 1.0 as in Aurora Geode (least 50 % and 52 px, for slightly taller crystals); the shared pitch 0.35,
    at which neighbouring cells of a three-ring geode are 18 pt apart on a phone instead of 32 pt.
- Q2: Who lifts the shared helpers? → A: R03-G24-04, which is implemented first, lifts all six of C9 in one commit.
  This gate changes nothing in VisualCore, so no API baseline and no reference regression are due here.
  - Rejected: a lift by this gate, which would make the other one wait; a local copy of the layout.
- Q3: Which CI group runs the new suites? → A: Group a is measured on the final tree, after Snowflake Foundry has moved
  to group h (R03-G24-04 C11). Above the 432 s warning line Geode Locksmith moves to a new group i (a … h are used).
  Group a took 336.5 s in the check `R03-G23-04.ci-mirror-a-r2`.
  - Rejected: moving at once without a measurement.
- Q4: Is the verdict always built? → A: Yes, from `physicalJudge`, as in the earlier games; the presenter decides when
  to draw `verdict` and `fault` (R03-G25-07).
  - Rejected: building it only after a commit, which would make the outcome an input of the compiler.
- Q5: When would band 5 be narrowed? → A: Only if a still of gl-093 or gl-100 on tier 3 misses a floor of
  SC-R03G2504-006. The model passes them, so no change of the curriculum is expected.
  - Rejected: narrowing now, which would reset a recorded gate's stored levels without need.

### Amended at plan, 2026-12-27

The plan's independent model computed every figure again; the lead ruled on the differences (plan.md §Rulings). Changed
statements, with the values that hold now: crystal reach 0.2802 (C5, FR-R03G2504-004); height of a full pointed crystal
0.595 on rows 0 and 1, 0.62 on rows 2 and 3 (C3, C5, C8); why `chamfered` is not used (C5); a seat's inner flat side
0.2796 (C5) and a ring's flat side at 0.874 of its circumradius (C8); three ball segments on tiers 2 and 3 (C6), with
the piece table, the scene table and the row sums of those rows; six lifted pieces with the nearest-mesh raster (C9,
Q2, Exit gates); seat visibility 57 % (Q1, §Model predictions); the gaps from ridge to seat, ridge to stud and seat to
stud; the least pixels of the stud and of the filled geode; 84 cache entries on four rows; the drafting counts of the
stills; the row `sim-build` (Exit gates).

### Amended at checklist, 2026-12-27

An independent reader checked the documents; the findings are in [checklists/scene.md](checklists/scene.md).

- F1: the probe suite prints each promised line once, and the whole log is compared (FR-R03G2504-010).
- F2: each end triangle has a floor of 28 visible pixels (SC-R03G2504-006, §Model predictions).
- F3: the gaps of the end triangles and of the crystals are stated and tested (FR-R03G2504-005, C5).
- F4: the row for the lift names patterns that no older function matches (plan, quickstart).
- F5: the readability test passes the rim alone, cut out of the geode part (contract §7).
- F6: there are 72 cuts, 30 for R = 2 and 42 for R = 3 (FR-R03G2504-005).
- F7: every filtered row states its number of tests (plan).
- F8: the readability floors are shown to hold on rows 1 and 2 as well (§Model predictions).
- F9: the 550 settings of the refusal test are listed (contract §4).
- F10: camera, bounding sphere and poses each have a named test (FR-R03G2504-002, contract §7).
- F11: the second measure of the stills defines a differing pixel and keeps the camera (§GL-still acceptance).
- F12: later commits and the slow-expression row are covered (plan).
- F13: the floor ends inside the rim, not under it (FR-R03G2504-009).
- F14: the variety values are not part of the compiler's input (§Seeds and varieties).
- F15: the byte limit of the cache cannot act before its entry limit (contract §5).
- F16: group a took 336.5 s in all documents (Q3).

### Corrected at tasks, 2026-12-27

The lead accepted K1 … K8 of the tasks step. No shape, count, floor or record changed.

- K1: a mesh has 32 bytes per vertex, not 64 (§Model predictions). The promised probe line `memory` and with it the
  SHA-256 of the 341 lines changed (contract §8).
- K2: the slow-expression scan counts only after the module's build folders were removed (plan).
- K3: a new row shows at the close that the kernel, solver and curriculum stayed as the lift left them (plan).
- K4: the dense geode of §Edge Cases has settings, counts and pixel floors, and it shows the ring that looks alike after
  a turn (contract §7). Its least pixels were 122, 90 and 73 without the cut and the marks; with them and over all cuts
  they are 122, 55 and 53 (§Model predictions). Every floor still holds.
- K5: the empty key of §Edge Cases is tested on the two stored settings that have one (contract §7).
- K6: the experience commit is pushed only after its first iOS compile (plan).
- K7: a new row builds the scene target in Release without test support (plan).
- K8: only the model's print of the largest part was wrong; 5,184 stands.

## Product meaning

The player looks down into a cracked-open geode. A rough six-sided rind sparkles with tiny crystals. Inside lie two or
three flat hexagonal shells, one in the other, and crystals grow on them. Rings with pointed crystals can be turned;
rings with square blocks are stuck. A straight ridge crosses the whole geode: the cleavage. On the side its end
triangles point to, crystals stand tall; on the other side they are broken down to flat stubs. Hollow hexagons on the
floor mark where the key wants tall crystals. An empty hexagon, or one with only a stub in it, is still missing; a tall
crystal without a hexagon is too much. A triangle or a star on the core says which of the two is wrong first, and the
same sign stands on that cell. When every hexagon holds a tall crystal and none stands elsewhere, a disc closes the
core.

This feature turns the exact truth (level and setting) into those meshes and records every turn, crystal, cut and
judgement, so the picture always agrees with the judge. The meshes are made in code from the level's numbers, stay
inside a fixed vertex budget on every quality tier, and are closed and well formed.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every setting becomes a scene (Priority: P1)

For any curriculum level and any board setting the compiler produces one scene: geode, druse, seats, one shell and one
crystal part per ring, the cut, the verdict and, when unsolved, the named cell.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 levels at their start and target on every tier and compare parts, records and
counts with the independent model.

**Acceptance Scenarios**:

1. **Given** a level of R rings and a setting, **When** it is compiled, **Then** the scene holds geode, druse, seats, R
   shells, R crystal parts, cut and verdict, and a fault part exactly when it is not solved: 9 or 10 parts for R = 2, 11
   or 12 for R = 3.
2. **Given** a setting, **When** compiled, **Then** the cells of the standing crystals are exactly the kernel's key.
3. **Given** a turn of ring i, **When** compiled again, **Then** only that ring's shell and crystals, and possibly the
   verdict and fault, change; **Given** a cut edit, **Then** only the cut, crystal parts, verdict and fault may change.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene above its budget would drop frames or run out of memory on older devices.

**Independent Test**: the batch plan of every level, both settings and all tiers stays within the "Crystal solids"
budget, and vertices fall strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** it is within that tier's budget (262,144, 157,286, 91,750
   or 52,428 vertices; 32 draw calls; 8,192, 4,915, 2,867 or 1,638 instances).
2. **Given** the same setting on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, records, crystals, seats and marks in the same places.
3. **Given** a scene over a reduced test budget, **When** compiled, **Then** the compiler steps down one detail row at a
   time and records the row used; it never drops a part or a rule element.

### User Story 3 - Well-formed meshes (Priority: P1)

Every part is valid: no degenerate or non-finite triangle, no bad index, closed, manifold and consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every part of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated, **Then** the report has no problem and no boundary
   edge.
2. **Given** either crystal shape, full or stub, on any row, **When** its solid is built, **Then** every half-space of
   its recipe still carries a face and the counts equal the table of §Model predictions.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier). Compiling never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps shaders portraying, not
deciding.

**Independent Test**: five pinned scene digests and all records digests are equal on the host and iOS 27.2 in debug
builds; the play fingerprint is unchanged after compiling and drawing.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform in a debug build, **Then** the scene digest
   is equal; **When** compiled in a release build, **Then** the records digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a witness, **When** its edits are replayed, **Then** each setting gives one scene and the last shows
   `solved`.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on the iOS 27.2 simulator and kept as evidence, the most
crowded geode first.

**Why this priority**: the prompt requires code-only art proven by frames captured from the GL renderer, not mockups.

**Independent Test**: draw the nine stills of §GL-still acceptance, save each as PNG with its SHA-256 and compare it
with the CPU projection.

**Acceptance Scenarios**:

1. **Given** gl-093 at its target on tier 3, **When** it is drawn before any other still, **Then** each of its 19
   crystals is recognisable as standing or cleaved by the floors of SC-R03G2504-006.
2. **Given** a drawn still, **When** the frame is read back, **Then** at least 95 % of the pixels the CPU projection
   covers have a lit pixel within 1 px, and at most 2 % of the pixels outside the mask widened by 1 px are lit.
3. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial, and the game state is untouched.

### Edge Cases

- The cut at offset R or −R: at R the ridge runs just inside the rim and everything stands; at −R only the outermost row
  stands. At every offset both triangles stay on the rim.
- An empty key (every crystal cleaved): only stubs; the judgement is `missing`.
- A cleaved crystal on a wanted cell: a stub inside a hexagon, still missing (counterexample 1).
- Missing and excess at once: every state is drawn although the judgement names one cell (counterexample 2).
- Two settings with the same key (counterexample 3): same standing crystals, other turn or cut.
- A ring whose crystals look alike after a turn: the stud still moves.
- A full ring of 6, 12 or 18 crystals and 36 wanted cells (allowed by the rules): every seat stays visible.
- A locked ring 2 with a free ring 1 (2 levels, and the fixture `r03-g25-locked`).
- A certified-impossible level (`r03-g25-cx-mass`, `-cx-shape`, `-cx-cleave`): it compiles; the judgement line reads
  `impossible`, the verdict and all other records stay physical.
- A setting that is not a board, or a tier outside 0 … 3: refused (FR-R03G2504-012).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU scene on the next frame.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2504-001**: The compiler MUST be a pure function of (level, setting, tier) that returns an immutable
  snapshot: the parts in the order of C2, each with kind, index, colour role, mesh and records; the poses of C8; the
  readout hash; the judgement text; the tier and detail row; vertex and draw-call counts; the bounding sphere; a records
  digest and a scene digest. It MUST NOT read time, randomness, GPU state, UIKit or the curriculum's variety record.
- **FR-R03G2504-002**: World positions MUST follow C1 for every level. The bounding sphere MUST come from the `geode`
  part alone, so it depends on R only, and every vertex of every part MUST lie inside it, to 1e-9.
- **FR-R03G2504-003**: The geode, druse and seats parts MUST depend on the level and detail row only, with one seat per
  target cell. Each ring MUST have one shell part with exactly one stud at the place of its turn, a ball when free and a
  cube when locked.
- **FR-R03G2504-004**: Each ring MUST have one crystal part with exactly its placed crystals, each within 0.2802 of its
  cell centre. A crystal MUST stand in full exactly when the kernel's key lists its cell and be a stub otherwise; it
  MUST be pointed on a free ring and a block on a locked one.
- **FR-R03G2504-005**: The cut MUST be one ridge on the line of C1 with a triangle at each end that points to the kept
  side. Ridge and triangles MUST keep a gap, seen from above, to every seat, crystal, stud, core mark and fault mark
  that can stand there, at each of the 6 · (2R + 1) cuts (30 for R = 2, 42 for R = 3).
- **FR-R03G2504-006**: The verdict and fault parts MUST follow `physicalJudge`: the disc and no fault for `solved`, the
  triangles for `missing` and the stars for `excess`, the fault on exactly the named cell. No state of C3 may be told by
  colour alone. The records MUST state every value of C7 and equal the kernel's readout and judgement.
- **FR-R03G2504-007**: The feature MUST provide the authored camera of Q1 and, for R03-G25-06, the world centre of every
  cell and the end points of the cut (§Hit targets). It adds no gesture.
- **FR-R03G2504-008**: Each tier MUST have the detail row of C6, and the scene MUST fit the tier's "Crystal solids"
  budget as planned by the shared batch planner. If it does not, the compiler MUST step down one row at a time, record
  the row, and refuse with `budget` when the last row does not fit. Parts and rule elements are never dropped.
- **FR-R03G2504-009**: Every part MUST pass the shared validation with closure required, and its counts MUST equal the
  formulas of §Model predictions. Pieces merged into one part MUST NOT share a position. They keep a gap, except that
  the floor's edge ends inside the rim, whose foot fills the same heights. The merge order and each
  piece's vertex count MUST follow from the records and the detail row, so that R03-G25-05 can code pieces without a
  change here.
- **FR-R03G2504-010**: Level-only parts MUST be built once per detail row. Shell, crystal and cut parts MUST be built
  once per key (C2, last column) through the shared `MeshCache`. A part evicted past 256 entries is built again and MUST
  be equal. A cached snapshot MUST equal a fresh one. A probe suite MUST print the pieces and rules bound per row, the
  parts, counts, records digest and judgement of the 200 start and target scenes and of the fixtures, and the cache
  keys, each once: its log holds the promised lines and no other `PROBE` line.
- **FR-R03G2504-011**: Equal inputs MUST give bit-equal scenes in one build configuration; pins are compared in debug
  builds only. A replay MUST give one scene per setting. A picture between two settings MUST follow C8. Compiling or
  drawing MUST NOT change the play state. GPU copies MUST belong to the GL context that made them, MUST be released on a
  memory warning or context loss and rebuilt from the CPU scene; a failure MUST be reported with nothing partial drawn.
- **FR-R03G2504-012**: Invalid input MUST be refused with a typed error of reason code `r3-g25.scene` before anything is
  built, in this order: `tier` (outside 0 … 3); `rings` (another number of turns than R); `turn <i>` (outside 0 … 5);
  `normal` (outside 0 … 5); `offset` (outside −R … R); `locked <i>` (a locked ring not at its stored turn). The setting
  checks are those of `isBoard` in its order and MUST accept exactly what it accepts.

### Input schema

| Field | Type | Range |
|---|---|---|
| `level` | `GeodeLocksmithLevel` | a checked level: R 2 or 3; 1 … 36 crystals on rings 1 … R, each ring at least one; locked ring indices; 1 … 36 target cells; budget 1 … 40 |
| `setting` | `GeodeLocksmithState` | a board of the level: R turns 0 … 5, normal 0 … 5, offset −R … R, locked rings at their stored turn |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: no float decides a place, a side, a key or a judgement.
- Bounded work: at most 12 parts and 17,112 vertices per scene (rules bound, drafting figure); one cache of at most 256
  entries and the shared default of 32 MiB.
- No part, record or digest depends on the iteration order of a dictionary or set.
- Every part watertight, every edge shared by exactly two consistently wound triangles, faces outward.
- The compiler holds no GL object; `PartMeshDrawing` owns the GPU copies.
- No new GLSL, asset, font, third-party code, network, purchase or tracking code.

### Key Entities

- **Scene part**: kind, index, colour role, mesh, records.
- **Scene snapshot**: everything listed in FR-R03G2504-001.
- **Poses**: per ring its turn and lock; the cut's normal and offset.
- **Detail table**: the four rows of C6.
- **Scene cache**: level-only parts per row and keyed shell, crystal and cut parts of one level.

Public type names take the full prefix `GeodeLocksmithScene…`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2504-001**: 100 % of the 100 levels compile at start and target on tiers 0 … 3 (800 scenes) with the model's
  parts, vertices and triangles, and in 100 % of them the standing crystals equal the kernel's key.
- **SC-R03G2504-002**: 100 % of those scenes fit their tier's budget without a step-down, and each row has strictly
  fewer vertices than the row before.
- **SC-R03G2504-003**: 100 % of their parts validate as closed with no problem.
- **SC-R03G2504-004**: The records of all 200 start and target settings equal the independent model's (joined digest
  `81412dcf…`, a drafting figure re-computed at plan).
- **SC-R03G2504-005**: 5 pinned scene digests (gl-001, gl-021, gl-041, gl-061, gl-081 at their targets, tier 0) are
  equal on the host and iOS 27.2 in debug builds; iOS 26.5 follows at X-R03-G25.
- **SC-R03G2504-006**: 9 stills on iOS 27.2 meet the coverage bounds (at least 95 %, at most 2 % stray). In the CPU
  projection of the 200 scenes at 256 × 256, on tiers 0 and 3, with everything drawn, every standing crystal shows at
  least 90 px, every stub 45, every seat 50, every verdict 70, every fault mark 28, every stud 6, the ridge 100 and
  each of the two end triangles 28.
- **SC-R03G2504-007**: Each of the 6 refusal reasons is shown by at least one input, with 0 changes to the play
  fingerprint, and the 3 counterexamples are caught.
- **SC-R03G2504-008**: Compiling the largest curriculum scene on tier 0 is printed as `PROBE compile-ms <value>` by a
  release-build probe; the value is read against 50 ms, a higher one is noted as a finding, and no test asserts it.
  Device timing waits for the device campaign.

## Model predictions (drafting figures)

A light Python model was written for this draft on 2026-12-27 from the rule text. It reads the stored curriculum itself
and imports no repository code. It first reproduced the three readout hashes pinned in
GeodeLocksmithGeodeTests.swift:46, :50 and :54 (`dce7103b…`, `c28f5afb…`, `b8d0269b…`), and all 100 stored witnesses end
`solved`. It builds the exact crystals with fractions and takes the counts of the other builders from their documented
formulas. **Everything below is a drafting figure**: the plan re-computes it and the Swift probe is the evidence. The
model does not prove closure.

**Facts of the curriculum**: R is 2 in 60 levels and 3 in 40; 5 … 19 crystals (gl-093 has 19); 2 … 14 target cells; 66
levels without a lock, 32 with ring 1 locked, 2 with ring 2 locked. Starts are `missing` 94 times and `excess` 6 times
(gl-003, gl-004, gl-025, gl-027, gl-053, gl-059). The witnesses hold 366 edits (195 ring turns, 86 cut turns, 85 shifts)
over 466 settings. No target keeps all its crystals: 398 crystals are cleaved off over the 100 targets.

**Pieces** (vertices / triangles):

| Row | Pointed, full | Pointed, stub | Block, full or stub | Ball stud | Druse |
|---|---|---|---|---|---|
| 0 | 168 / 106 | 108 / 68 | 96 / 60 | 65 / 112 | 96 × 48 / 22 |
| 1 | 132 / 82 | 72 / 44 | 96 / 60 | 37 / 60 | 72 × 48 / 22 |
| 2 | 48 / 22 | 36 / 20 | 24 / 12 | 37 / 60 | 48 × 48 / 22 |
| 3 | 48 / 22 | 36 / 20 | 24 / 12 | 37 / 60 | 24 × 48 / 22 |

On every row: geode 360 / 184; seat and band 144 / 72; cube stud 92 / 108; cut 60 / 28; disc and star 72 / 44; triangle
18 / 8. Every half-space of every solid carries a face.

**Scenes** (vertices / triangles):

| Scene | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|
| gl-001 target | 9 | 7,090 / 3,652 | 5,630 / 2,852 | 4,034 / 2,012 | 2,882 / 1,484 | solved |
| gl-021 target | 9 | 7,498 / 3,872 | 6,038 / 3,072 | 4,346 / 2,160 | 3,194 / 1,632 | solved |
| gl-041 target | 9 | 8,434 / 4,406 | 6,866 / 3,534 | 4,922 / 2,442 | 3,770 / 1,914 | solved |
| gl-061 target | 11 | 8,547 / 4,548 | 6,915 / 3,600 | 4,983 / 2,520 | 3,831 / 1,992 | solved |
| gl-081 target | 11 | 8,667 / 4,642 | 6,927 / 3,622 | 4,935 / 2,506 | 3,783 / 1,978 | solved |
| gl-093 target (most crystals) | 11 | 9,690 / 5,208 | 7,906 / 4,192 | 5,578 / 2,848 | 4,426 / 2,320 | solved |
| gl-100 target | 11 | 8,598 / 4,594 | 6,958 / 3,674 | 4,846 / 2,486 | 3,694 / 1,958 | solved |
| gl-088 target (largest) | 11 | 10,311 / 5,548 | 8,499 / 4,480 | 6,099 / 3,064 | 4,947 / 2,536 | solved |
| gl-023 start (least) | 10 | 6,430 / 3,268 | 5,042 / 2,516 | 3,614 / 1,796 | 2,462 / 1,268 | missing |
| `r03-g25-fx-small` start | 10 | 6,778 / 3,450 | 5,390 / 2,698 | 3,914 / 1,942 | 2,762 / 1,414 | missing:2.-1 |
| `r03-g25-wide` start | 12 | 10,275 / 5,558 | 8,427 / 4,466 | 5,847 / 2,918 | 4,695 / 2,390 | missing:0.-3 |
| rules bound | 12 | 17,112 / 9,360 | 14,664 / 7,968 | 10,488 / 5,280 | 9,336 / 4,752 | — |

- The rules bound takes every part at its largest, reachable or not: 36 full pointed crystals, 36 seats, three cube
  studs, both stars. Its largest part is the seats with 5,184 vertices. It fits every tier, so no legal scene steps
  down. The step-down is tested on gl-088's target with vertex budgets of 9,000 (row 1), 7,000 (row 2), 5,000 (row 3)
  and 4,800 (refused).
- Sums over the 200 settings: 1,568,316, 1,262,372, 899,420 and 669,020 vertices on rows 0 … 3.
- Memory of one snapshot at the rules bound: 659,904 bytes (0.66 MB) on row 0 and 355,776 bytes (0.36 MB) on row 3, as
  `Mesh.byteSize` counts them (32 bytes per vertex and 12 per triangle).
- The 100 witnesses need 1,408 cached parts per row; one level needs at most 24 (gl-093), and at most 84 on
  four rows, since the cut has one mesh for all rows.
- Bounding radius 3.459 for R = 2 and 4.457 for R = 3, centre (0, −0.15, 0). No vertex of the 200 scenes lies outside.
- Least gaps seen from above, over all cuts of both sizes: ridge to seat 0.024, to an excess star 0.018, to a stud
  0.032, to the core marks 0.048, to its triangles 0.031, to a crystal 0.148; an end triangle to a seat 0.005 (it also
  floats 0.055 above it), to the core marks 1.786, to an excess star 0.130, to a crystal 0.141, to a stud 0.187; seat to
  stud 0.105; seat to seat 0.12; a crystal to its seat 0.037, a block without bevels 0.020.
- **Readability at 256 × 256, pitch 1.1, row 0, all occluders drawn, over the 200 scenes** (least visible pixels):

| Shape | R = 2 | R = 3 |
|---|---|---|
| standing pointed crystal | 197 | 122 |
| standing block | 181 | 113 |
| pointed stub | 101 | 79 |
| block stub | 58 | 61 |
| seat | 106 | 65 |
| verdict on the core | 140 | 88 |
| fault mark | 54 | 35 |
| ridge | 157 | 136 |
| both triangles together | 122 | 78 |
| the smaller of the two triangles | 61 | 36 |
| turn stud | 14 | 9 |

  Every seat keeps at least 60 % of its area on row 0 and 57 % on row 3. One lattice step is about 30 px for R = 2 and
  23 px for R = 3. The outlines of a standing crystal and its stub differ by at least 27 px. With all 36 cells filled
  with pointed crystals and wanted, standing crystals show at least 122 px, stubs 55 and seats 53 over all 42 cuts.
  **The stud is the weakest mark**: 9 px is a dot, and ball and cube cannot be told apart at that size, so the lock is
  told by the crystals and the stud only shows the turn. On row 3 the least values over both sizes are 116 (standing),
  72 (stub), 65 (seat), 88 (verdict), 35 (fault mark), 136 (ridge), 36 (one end triangle) and 8 (stud). The floors of
  SC-R03G2504-006 lie a fifth to a quarter below the least values of rows 0 and 3. Row 2 has the shapes of row 3 but for
  the druse, which hides nothing, so its values are the same. Row 1 has 115, 64, 65, 88, 35, 136, 36 and 8 in the same
  order. The floors therefore hold on all four rows; the test measures rows 0 and 3.
- Records of `r03-g25-fx-small` at `43/2/1` (records digest `cb7c2655…`; the readout is the committed pin):

  ```text
  geode 0 2
  druse 0 2
  seats 0 2.-1;-2.0;-1.0;-1.1
  shell 0 4
  shell 1 3
  crystals 0 -1.0+;-1.1+
  crystals 1 2.-1+;-2.0+;-2.2-
  cut 0 2/1
  verdict 0 solved
  readout c28f5afb0eb0482150ce7ad7a7349ab590f57436c3ea3aaf000cb3eb98a01c34
  judgement solved
  ```

- Mesh and scene digests are unknown until the Swift compiler runs.

## Seeds and varieties

The compiler has no seed and draws no random number. Everything that varies between levels comes from the stored level,
whose seeds belong to R03-G25-03. The druse follows a fixed formula of side and index. The stored palette and variety
values (`facetGlow`, `shellIridescence`, `sparkleRate`) are look hints for R03-G25-05. They belong to the stored entry,
not to `GeodeLocksmithLevel`, so the compiler's input does not hold them and it cannot read them; no test is needed.

## Hit targets for R03-G25-06

Touchable: the free rings (their bands and crystals) and the cut (its ridge and end triangles). Seats, core, crust and
druse are for reading only. On a view of 390 × 844 points at pitch 1.1 (drafting figures) neighbouring cells are at
least 42 pt apart for R = 2 and 32 pt for R = 3, and the geode is about 345 pt wide. A ring is therefore a narrower band
than 44 pt, but there are at most three of them. R03-G25-06 must choose the nearest ring or the cut within the shared
touch radius (at least 22 pt), or add controls beside the picture. This feature supplies the places and does not settle
the gesture.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of edits is a list of settings, and each is compiled on its own. Tested twice and
  compared whole: the witnesses of the five pinned levels (23 settings with their starts), at tier 3. The step check
  (only parts whose records changed differ) covers all 366 witness edits. The other witnesses are bounded by argument:
  compiling is a pure function of level, setting and row.
- **Response to invalid action**: a refused edit (locked ring, offset at the rim, spent budget, stale tick) changes
  nothing in the kernel, so the scene stays the same. A setting that is not a board is refused by the compiler
  (FR-R03G2504-012). Of 550 settings around the starts of the ten fixtures and five pinned levels (contract §4 lists
  them), the model accepts 382 and refuses 30 for `rings`, 68 `turn`, 30 `normal`, 30 `offset` and 10 `locked`.
- **UI behaviour**: no controls and no text in this gate. The kernel's `describe` texts give VoiceOver its words later.
- **Limits**: 12 parts, so 12 draw calls and 12 instances of 32 and 1,638 allowed; 36 crystals, 36 seats, 3 studs.
- **Accessibility**: every state is told by shape, height or place (C3). The scene has no clock, so Reduce Motion
  belongs to R03-G25-05 and R03-G25-07.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code. No purchased,
  downloaded or generated art.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network or tracking code.

## GL-still acceptance (code-only procedural art)

- Nine stills at 256 × 256 through the shared off-screen path (RenderHost.swift:499) with the shared Lambert part
  drawing, black clear colour and the camera of Q1, in this order: gl-093 and gl-100 at their targets on tier 3; then on
  tier 0 gl-001, gl-021, gl-041, gl-061 and gl-081 at their targets, gl-001 at its start (`missing:1.0`) and gl-003 at
  its start (`excess:-2.1`). The two starts prove the triangle and star, which no solved scene shows.
- **First measure**: the coverage bounds of US5. The model covers 25,496 … 25,569 px in every one of them, because the
  outline is always the geode's. It therefore cannot show a missing part.
- **Second measure**: each still is drawn again without the parts of one kind, with the same camera. A pixel differs
  when any colour channel of the two frames differs. Among the pixels where the CPU projection of the whole scene has
  that kind in front, at least half must differ, and there must be at least one such pixel. Drafting counts on row 0:
  crystals 1,355 … 2,352, seats 524 … 1,508, cut 390 … 620, verdict 140 … 288, fault 66 and 120. A kind whose colour
  equals what lies behind it would fail here.
- Colour roles (linear RGBA, for these stills only): geode (0.20, 0.17, 0.26, 1), druse (0.55, 0.45, 0.75, 1), seats
  (0.95, 0.72, 0.25, 1), shell (0.30, 0.38, 0.52, 1), crystals (0.75, 0.88, 1.00, 1), cut (0.90, 0.35, 0.28, 1), verdict
  and fault (1.00, 1.00, 1.00, 1).
- Evidence: `PROBE still <id> <runtime> sha256=<hex>` and the measured values per frame, and the PNGs with `SHA256SUMS`
  under `docs/apps/geode-locksmith/stills/ios27/`. They are real frames of the GL renderer on a simulator, never mockups
  and never device evidence. The pictures of the drafting model are not evidence.

## Counterexamples (real cases the compiler must catch)

Found by the model in the committed curriculum; the scene tests reproduce them.

1. **A crystal on every wanted cell, still unsolved.** gl-015 starts at `21/5/0` with a crystal on each of its five
   target cells. The one on 2.-1 lies beyond the cut, so the judgement is `missing:2.-1`. A compiler that stands up
   every placed crystal, or fills a seat because a crystal is there, shows a finished key. It must show a stub in that
   hexagon. This happens in 20 settings on the stored witnesses.
2. **Only the named fault drawn.** gl-001 starts at `30/5/0` with the judgement `missing:1.0`, and at the same time the
   standing crystal on 0.1 is not wanted. A compiler that draws what the judgement names hides the excess. 91 of the 100
   starts are missing and excess at once.
3. **A scene cached by its key.** The first edit of gl-002 shifts the cut from `51/4/2` to `51/4/1`. The key stays 1.-2,
   -1.0, -2.1, 0.1, 0.2 and the judgement stays `missing:2.-1`, but the ridge must move. A cache or change test that
   looks at the key alone shows the old cut. 16 of the 366 witness edits leave the key unchanged.

## Impossible states

A crystal off its placed cell or on the core; a standing crystal outside the key, or a stub inside it; a pointed crystal
on a locked ring or a block on a free one; a stud that does not show the ring's turn; a ridge through a cell centre, a
crystal or a seat; an end triangle that points away from the kept side or stands off the rim; a seat on an unwanted cell
or a wanted cell without one; a disc on a setting that is not solved; a fault mark on a solved setting or on another
cell than the judgement names; a triangle for `excess` or a star for `missing`; a readout line or judgement text other
than the kernel's; a bounding sphere that differs between two settings of one level; a scene of a setting that is not a
board; a part with a boundary edge; a scene above its tier's budget; a key computed for a picture between two settings.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument |
|---|---|
| `budget` on tiers 0 … 3 | the rules bound per row is below each tier's budget |
| the exact solid refuses (range, cut limit, facet removed, emptied) | fixed recipes with coefficients at most 60, offsets below 2¹⁶ and at most 30 of 64 cuts; four solids per row, each tested |
| `framed` refuses | axes turned by multiples of 60° (length error far below 1e-9), positive scales, finite origins |
| `sectorRing`, `flatPrism`, `polar`, `glyphShape` refuse | fixed positive radii and depths, inner below outer, share 0.97 |
| `beads` refuses | exactly one centre and one shape per stud |
| an empty crystals or seats part | every ring holds a crystal and every level has a target cell |
| `merged` over its budget | largest part 5,184 vertices of 262,144 |
| cache eviction during a witness replay | at most 84 of 256 entries for the stored witnesses |

## Rejection as a duplicate

This feature is rejected if it copies the shared geometry, batching, cache, framing, coverage or part drawing instead of
calling it; if `GeodeLocksmith` already held a scene compiler (it does not: the folder holds `Core` and `CoreTests`
only, checked 2026-12-27); if it decides a side, a key or a judgement itself; if it uses another game's scene types; or
if it keeps a helper that Snowflake Foundry holds or needs too (C9).

Compared with the nearest games:

- **Aurora Geode (R03-G23)**, the nearest in name: a square-lattice crystal slab with up to eight facets on a round bed,
  balls and blocks as lamps with rods and curtains of light around it. This scene has a six-sided rind, nested hexagonal
  shells, many upright crystals and one straight cut; it has no bed disc, lamp, ray, curtain or glass rim. Its own rule
  that this gate "must keep the hexagonal rings and avoid the round bed with curtains" is kept.
- **Snowflake Foundry (R03-G24)**, the only other hexagonal lattice: ice grows in a mould under dials over ticks. It has
  no turning ring and no cut. Both share the lattice layout and must not share the picture.
- **Gradient Locksmith (R03-G06)** and other wheel games: round wheels with teeth or colour steps, read at a pointer.
  Here a ring is read by which crystals survive a cut across all rings.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills, in order.
- Checks run through `python3 scripts/migration_ledger.py run-check --gate R03-G25-04 --name <name> -- <argv>` with
  relative paths and no shell. The plan holds the complete list; the core ones are:

| Name | Argv |
|---|---|
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneTests --skip GeodeLocksmithScenePinSetTests` (twice for the RECORD rule: `host-scene-a2`) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithScenePinSetTests` |
| `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` (R03-G25-01 … 03 unchanged) |
| `sim-build` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing GeodeLocksmithSceneTests GeodeLocksmithExperienceTests --result-name r03g2504-sim-27` |
| `stills-27` | as `sim-27` with `--only-testing GeodeLocksmithExperienceTests/GeodeLocksmithStillTests --result-name r03g2504-stills-27`; the stills folder is an exported variable, never an argument |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter 'GeodeLocksmithSceneTests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` (the `\|` is a plain `|`) |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2504-gl-api.txt --update` (198 declarations, 0 undocumented before this gate) |
| `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group a filter of ci.yml, re-read at the run>` |
| `docs`, `catalog` | `python3 scripts/validate_docs.py`; `python3 scripts/build_catalog.py --check` (last) |

- VisualCore is unchanged by this gate (Q2), so neither the API baseline nor the reference regression is due. The plan
  checks that the six pieces of C9 are in HEAD; if they are not, the scene waits for R03-G24-04.
- `<export>` is the relative path of an export of the commit outside the documents folder.
- Evidence of this gate: host and iOS 27.2 simulator. At X-R03-G25: the scene suites and stills on iOS 26.5 and the
  comparison of both runtimes. No device run before ImplementationLock-100. No figure here is a device measurement.
- README.md and `docs/automatedtesting.md` are updated with the record.

## Files (proposed; none exists yet)

- `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneTypes.swift`: kinds, roles, parts, poses, detail
  table, errors, snapshot.
- `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCompiler.swift`: parts, records, compiler,
  camera.
- `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCrystals.swift`: the exact crystal recipes.
- `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCache.swift`: the per-level cache.
- `Packages/ExperiencesRound03/GeodeLocksmith/SceneTests/`: `GeodeLocksmithSceneFixtures.swift` (independent model,
  shared walks), `GeodeLocksmithSceneTests.swift`, `GeodeLocksmithScenePinSetTests.swift`,
  `GeodeLocksmithSceneProbeTests.swift`.
- `Packages/ExperiencesRound03/GeodeLocksmith/Experience/GeodeLocksmithGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/GeodeLocksmith/ExperienceTests/GeodeLocksmithStillTests.swift`: the stills.
- `docs/apps/geode-locksmith/stills/ios27/`: nine PNGs and `SHA256SUMS`.
- Edits: `Packages/ExperiencesRound03/Package.swift` (targets and products `GeodeLocksmithScene`,
  `GeodeLocksmithExperience` and their tests); `.github/workflows/ci.yml` only after the measurement of Q3; `README.md`;
  `docs/automatedtesting.md`.

## Assumptions

- The shared Lambert part drawing is enough to prove geometry; the look is R03-G25-05's.
- The stored curriculum does not change before this gate is recorded; if it does, every figure above is re-computed.
- No curriculum level fills a ring completely with every cell wanted; a test-side level of 36 crystals stands for it.
- Scene tests rebuild the kernel fixtures they need as literals, since those are internal to `GeodeLocksmithCoreTests`,
  and compare their fingerprints with R03-G25-01's.
