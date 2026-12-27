# Feature Specification: R03-G24-04 — Snowflake Foundry: procedural geometry scene compiler

**Feature Branch**: `r03-g24-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Draft

**Ledger gate**: R03-G24-04 (migration ledger, game feature of experience R03-G24) · FR-R03G2404-###, SC-R03G2404-###,
T-R03G2404-###

**Input**: the archived R03-G24-04 `/speckit-specify` prompt (round3.md line 25901) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Product intent: "Configure six symmetric branching rules to make a target ice form." Hero art: "animated
fractal dendrites grow into fragile crystalline spires; Beveled polyhedra, faceted signed-distance fields, instanced
lattices and faux dispersion." Math foundation: "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust
predicates." Solver basis: "exact discrete state BFS + convex clipping check on candidate action."

**Math basis of this game (R03-G24-01, committed)**: the mould is a convex hexagon of lattice cells (q, r) with six
bounds d0 … d5 (1 … 6 each) on the facets q, q + r, r, −q, −q − r, −r; every facet touches a cell, so it holds 7 … 127
cells. One to three seeds are permanent ice. Six dials form the rule: dial k (k = 1 … 6) says what happens to a cell
with exactly k frozen neighbours: 0 inert (stays as it is), 1 freeze, 2 thaw. A cell without a frozen neighbour stays as
it is and a seed never thaws. All cells change at once, T times (1 … 8 ticks). The ice of the last frame is compared
with the target form. The judgement names the first missing target cell (`missing`, row by row), else the first ice cell
outside the target (`excess`), else `solved`. An edit gives one free dial another value. Dials may be locked. In this
document "dial k" is the rule for k neighbours; its part index is k − 1, as in the stored line.

**Source provenance**: the archived prompt (`python3 scripts/planning_index.py prompt --feature R03-G24-04 --stage
specify`); the R03-G24 design in `docs/archive/planning/rounds/round3.md` (sections from line 25601);
`docs/catalog/experience-catalog.json` (R03-G24, premium, family "Crystal solids", `geometry` "generated bevel prisms,
layered facet reflection and gradient interiors", numeric risks "zero-area faces, z-order transparencies, unmanifold
mesh"); R03-G24-01 (level, mould, play), R03-G24-02 (solver, board rule, replay), R03-G24-03 (compiler and the stored
100-level curriculum, file SHA-256 `853fdb53…`, catalog digest `b1f46071…`); the scene compilers of Moire Observatory
(R03-G22-04) and Aurora Geode (R03-G23-04) as the pattern, Phase Garden (R03-G21-04) for a scene with a shown tick; the
shared geometry of VisualCoreScenes (R03-F04, R03-F06, R04-F04). Code was read at commits `2dbb27061` and `5fbe1c5ee`.
Counts come from the draft's independent model (§Model predictions).

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G24 only: no app target, bundle identifier, XcodeGen scheme or store listing, and no presenter or
  registration (R03-G24-10 and X-R03-G24). The experience is premium through the shared purchase controller, which this
  feature does not touch. No advertising of any kind. The source's price, "no IAP" and device-campaign text is ignored.
- **No new renderer, no shader, no GL object in the compiler.** The compiler is pure CPU code. Its meshes are drawn
  through the existing OpenGL ES → ANGLE → Metal path with the shared Lambert part drawing, only to prove the geometry.
  Ice shading, dispersion, frost, fractal detail inside a cell and the growth animation are R03-G24-05's; touch is
  R03-G24-06's.
- **Exact, not "epsilon-scaled".** Mould, neighbours and frames are integers of the kernel. No scene decision uses a
  tolerance.
- **"Fractal dendrites" is read honestly.** The growth is the game's own rule on the lattice. The scene draws one
  snow-star arm between two frozen neighbours, so a branch exists exactly where the rule made one. No decorative branch
  grows into a cell that is not ice.
- **Device-only items:** none in this gate; frame time and memory on D1 … D3 wait for ImplementationLock-100.
  **Owner-only items:** none.
- **Prior completions (traceability):** the two prior completions are R03-G24-03 and R03-G24-02; R03-G24-01 is the base.
  - R03-G24-01 (pass): `SnowflakeFoundryLevel` (SnowflakeFoundryLevel.swift:164), `SnowflakeFoundryRule` (:94),
    `SnowflakeFoundryMould.facets` (SnowflakeFoundryMould.swift:99), `cells` (:107), `neighbours` (:121), `frames`
    (:128), `readout` (:140), `judge` (:155), `physicalJudge` (:165), `applied` (:190), `readoutHash` (:267), the
    colour-free texts `describe` (:294, :318), and `ActionRejected` (SnowflakeFoundryPlay.swift:52).
  - R03-G24-02 (pass): `SnowflakeFoundryPuzzle.isBoard` (SnowflakeFoundrySolver.swift:236) and
    `SnowflakeFoundryReplay.actions` and `verify` (SnowflakeFoundryReplay.swift:39, :68). Its plan binds the renderer:
    ice only in cells that `frames` lists for the shown tick, exact six-fold directions, hints played through the
    replay.
  - R03-G24-03 (pass, 2026-12-27): `SnowflakeFoundryCurriculum.load()` (SnowflakeFoundryCurriculum.swift:471) and its
    entries (`level`, `target`, `moves`, :305 … :329). Its hand-over of 2026-12-27 names four curriculum helpers to lift
    (C10).

## Lessons applied up front

From the executed gates R03-G21-04, R03-G22-04 and R03-G23-04 and their look gates (-05):

- **Contract compile first.** The contract's declarations are compiled with the test-side names before anyone drafts.
- **Debug-only mesh digests.** The optimiser changes the last bit of sine and cosine, so mesh and scene digests are
  values of the debug build. They are pinned and compared in debug only; records digests hold in any build.
- **RECORD rule.** A pinned digest starts as "RECORD" and prints `PROBE scene-digest <id> <hex>`; it is written in after
  two agreeing exit-0 host runs. A sealed gate never holds "RECORD".
- **Short tests.** Shared walks are computed once per process. No wall-clock assertion.
- **Two independent sides.** The fixtures hold their own model of the rule and the records; the compiler is never
  compared with itself.
- **Every named fixture has a scene test**, the certified-impossible `r03-g24-cx-symmetry` too.
- **Unique suite names.** `SnowflakeFoundryCurriculumPinSetTests` exists; this gate's is
  `SnowflakeFoundryScenePinSetTests`.
- **Marks lie at the foot.** In the earlier games a diamond above an object hid others and dots stacked upwards were
  unreadable from above. Here every mark is a shape on the ground, and the picture is seen from a steep camera.
- **State by area, not by a thin line.** Marks of 3 px or less, and lines below 1 px, were lost in 256-pixel stills. The
  numbers of a dial are therefore six tiles with a height, not dots; a locked dial has a wide bar, not another small
  dot.
- **Coverage compares outlines only.** A missing small shape does not lower it, so an omission check per part kind is
  added (US5).
- **Stable vertex runs.** One vertex count per piece and row, and a merge order equal to the record order, so R03-G24-05
  can give every tile, plinth and spire its own code (`VertexCode`, codes 0 … 255) without another mesh. Arms can be
  more than 256 (342 in the rules bound); how they are coded is R03-G24-05's decision.
- **Simulator tests run from an export outside the documents folder**; stills are drawn on the simulator only.

## Clarifications

### Session 2026-12-27 (specify; decisions recorded autonomously)

Decided under the owner's standing delegation. World axes: x to the east, y up, −z to the north. One lattice step is one
world unit. All sizes are proposals until the plan confirms them.

- **C1: Where does everything stand?** → One fixed layout, drawn from integers. Cell (q, r) stands at x = q + r ÷ 2 −
  cx, z = −(r − cr) · √3 ÷ 2. Here (cx, cr) is the middle of the bounding box of the mould's outline.
  - The outline is the kernel's own six half-planes at offset d + 1. Its corners are lattice points, so its shape is
    exact; facet i is d(i−1) + d(i+1) − d(i) + 1 steps long, at least 1.
  - The only irrational number is one constant √3 ÷ 2. No position comes from a repeated rotation, so equal shapes in
    six directions stay equal.
  - The console with the dials lies south of the mould, nearest to the player: its north edge is 0.30 south of the
    outline.
  - P, the pitch of the dials, is the larger of 1.2 and 0.24 times the longer side of the outline's bounding box.
  - Rejected: a round bed as in Phase Garden and Aurora Geode (the hexagonal mould is the identity of this game); a
    scale fitted per level (the lattice step would change between levels).
- **C2: Which objects are shown, and from which shapes?** → Eleven part kinds in this order; every part is one closed
  world-space mesh. Nothing is a new primitive.

| Part | Object | Shape and place | Shared builder | Depends on |
|---|---|---|---|---|
| `mould` 0 | the mould | six-sided slab with the outline of C1, y 0 … 0.20 | `Mesh.flatPrism` (MeshPlacement.swift:61) | level |
| `rim` 0 | its six walls | six bevelled bars on the outline at offset d + 7/8, 0.24 shorter than their side, 0.10 thick, y 0.20 … 0.44, bevel 0.02 | `Mesh.bevelledBox` (MeshShapes.swift:366), `Mesh.framed` | level, row |
| `studs` 0 | cells that must stay empty (none when the target fills the mould) | a bead of radius 0.07 at y 0.20 on every non-target cell | `Mesh.beads` (MeshPlacement+Beads.swift:35) | level |
| `target` 0 | the wanted form | a hexagonal plinth on every target cell, circumradius 0.54, y 0.20 … 0.32 | `Mesh.flatPrism` | level |
| `seeds` 0 | the seeds | a flat six-pointed star on the seed's plinth, tips 0.46, inner 0.27, y 0.32 … 0.35 | `MeshOutline.star` (MeshOutline+Star.swift:21), `Mesh.flatPrism` | level |
| `console` 0 | the panel of the dials | slab 3 P wide and 2.4 P deep, y 0 … 0.20 | `Mesh.flatPrism` | level |
| `dial` k − 1 | the rule for k neighbours | C4; two rows of three, columns 1 P and rows 1.1 P apart | `Mesh.flatPrism`, `Mesh.revolution`, `Mesh.band`, `Mesh.sphere`, `Mesh.bevelledBox` | row, k, value (place and lock are the level's) |
| `clock` 0 | the shown tick | T hexagonal pips of circumradius 0.10 P in a row P ÷ 3 apart; the first `tick` are 0.24 P tall, the others 0.05 P | `Mesh.flatPrism` | tick |
| `arms` 0 | frozen neighbours (none when no two ice cells touch) | between each pair of neighbouring ice cells one snow-star arm, y 0.36 … 0.44, 0.52 long, side tips 0.15 | `MeshOutline.polar` (MeshOutline+Polar.swift:30), `Mesh.flatPrism` | row, rule, tick |
| `ice` 0 | the ice | one six-sided faceted spire per ice cell of the shown frame, radius 0.22, from y 0.20 to 0.62 plus 0.06 per tick of age | `Mesh.revolution` (MeshShapes.swift:75), `Mesh.withFlatNormals` (MeshNormals.swift:131) | row, rule, tick |
| `verdict` 0 | the physical judgement, only at the last tick | C5 | `Mesh.sphere`, `Mesh.capsule`, `Mesh.band` | setting |

- **C3: How are the states of a cell told apart without colour?** → By what stands on it. Every cell shows one of four
  pictures, so all differences are seen at once, not only the one the judgement names.

| Cell | Not wanted | Wanted |
|---|---|---|
| no ice | a small stud on the floor | an empty plinth: still missing |
| ice | a spire on the bare floor beside no plinth: too much | a spire on a plinth: right |

  A seed adds the star under its spire. A taller spire is older ice: its age is the number of ticks since the cell last
  froze (0 … 8). The arms round a spire count its frozen neighbours in the shown frame, which is the number the dials
  speak about.
- **C4: How is a dial read without colour or text?** → A dial is a small lattice. Six hexagonal tiles (circumradius 0.13
  P) stand round its middle at 0.27 P in the order of the kernel's directions; the first k are 0.20 P tall, the others
  0.04 P. So "three tall tiles" reads "three frozen neighbours".
  - The middle shows what then happens: a flat disc (0.10 P) for inert, a spire (radius 0.12 P, height 0.46 P) for
    freeze, a low hollow ring (0.06 P … 0.12 P, height 0.10 P) for thaw.
  - Below it, 0.50 P to the south, a small ball (radius 0.07 P) marks a free dial and a bar (0.60 P × 0.14 P × 0.14 P) a
    locked one.
  - Rejected: a turning knob (its angle needs a legend); ball against cube as in the sibling games (2 to 3 px in a
    256-pixel still, not told apart).
- **C5: What does the verdict look like?** → `solved`: a closed frame of six rods (radius 0.03) with a ball (0.12) on
  each corner floats just above the walls at y 0.56. A rod starts and ends 0.05 from the ball's middle, inside the ball.
  `missing(cell)`: a hollow hexagonal cup (0.44 … 0.54, y 0.32 … 0.60) on that empty plinth. `excess(cell)`: a low
  four-cornered fence (0.34 … 0.46, y 0.20 … 0.32) round the foot of that spire. Round-six against four corners, and on
  a plinth against on the floor, tell the last two apart.
- **C6: Who decides where ice is?** → Only `SnowflakeFoundryMould.readout`. The scene draws `frames[tick]`, compares
  nothing with the target itself and never grows ice. Age is read from the same frames: the ticks since the cell has
  been ice without a break. The verdict comes from `physicalJudge`.
  - Rejected: a second growth in the scene; the union of all frames (it would show thawed cells, counterexample 1).
- **C7: What detail does each tier use?** → Rows of (bevel, ball, rod segments, arm points, spire profile): tier 0: 3,
  6, 3, 12, shouldered; tier 1: 2, 5, 3, 12, shouldered; tier 2: 2, 4, 2, 4, plain; tier 3: 1, 3, 2, 4, plain. A
  shouldered spire has three bands of facets, a plain one two; a twelve-point arm has side tips, a four-point arm is a
  lozenge. Slabs, plinths, studs, stars, tiles, cups and fences are never reduced.
- **C8: What happens between two ticks or two settings?** → The compiler builds settled snapshots only. A picture in
  between is made from two of them by R03-G24-05 and has no truth of its own.
  - Between tick t and t + 1 only cells that differ between the two frames may grow or shrink. A thawed cell must be
    gone at t + 1.
  - Records, clock and verdict of an in-between picture are those of one of its two snapshots.
  - With Reduce Motion the last frame is shown at once (R03-G24-02 plan). The snapshot of the last tick is all that
    needs.
- **C9: What is recorded?** → Integers and letters only, one line per part `<kind> <index> <records>`: mould the six
  bounds; rim the six facet lengths in cells minus one; studs their number; target and seeds the cells as `q.r` joined
  by ","; console the number of dials; dial its value, then `l` when locked; clock `<tick>/<T>`; arms `<q.r>/<j>` for
  the pair of a cell and its neighbour in direction j = 0, 1, 2 (each pair once); ice `<q.r>:<tick it last froze>`;
  verdict the physical judgement's text. All cells are in row-major order. Then `readout <readoutHash>` and `judgement
  <judge text>` (`impossible` on a certified-impossible level). A records digest is the SHA-256 of that text. The scene
  digest is the SHA-256 of "sf-scene 1\n<tier> <detail row>\n", the part lines with each mesh digest before the records,
  and the two closing lines.
- **C10: Is anything lifted into VisualCore?** → Yes, six pieces: the hexagonal world layout (Q5), the nearest-mesh
  raster `ProjectedCoverage.nearest` (test support for the visible area) and the four curriculum helpers
  that R03-G24-03 and R03-G25-03 handed
  over, since both callers exist and none of the four is in VisualCore at `5fbe1c5ee`:

| Helper | Caller 1 | Caller 2 |
|---|---|---|
| `CurriculumBandAssembly.assemble` that stamps slot and attempt | SnowflakeFoundryCompiler.swift:115 … 126, :317 | GeodeLocksmithCompiler.swift:256, :624 … 635 |
| `HexSymmetry`: image of a facet index and sorted images of cells | SnowflakeFoundryCompiler.swift:627, :659 | GeodeLocksmithCompiler.swift:539, :562 |
| the check of an entry's place beside `CurriculumDocument.decodeCatalog` | SnowflakeFoundryCurriculum.swift:516 … 522 | GeodeLocksmithCurriculum.swift:553 … 558 |
| `CurriculumRepair` that locks where the fewest solutions are left | SnowflakeFoundryCompiler.swift:406 … 428 | GeodeLocksmithCompiler.swift:319 |

  Both games forward to them with every pin unchanged (catalog digests, curriculum files, rejection counts). If
  R03-G25-04 or another gate lifts them first, this gate only checks that and drops the task. The spire stays in the
  game (Q5).
- **C11: Which CI group runs the scene suites?** → Snowflake Foundry's suites move from group a to group h, beside
  Aurora Geode. Group a took 397 s on a loaded machine on 2026-12-27 and passed its 432 s warning line when Aurora's
  scene suites were in it; group h took 131 s and, with Aurora's look suites, 170 s. The local mirror of group h is
  measured on the final tree before the push. Rejected: a ninth group for one game; staying in group a.

### Session 2026-12-27 (clarify)

The lead decided these under the owner's standing delegation (CLAUDE.md rule 7).

- Q1: Is the shown tick an input of the compiler? → A: Yes, tick 0 … T beside level, rule and tier, as in Phase Garden.
  The player must be able to follow the growth, and each tick is a settled truth of the kernel.
  - Rejected: only the last frame (R03-G24-05 would have to build the earlier frames without records or pins).
- Q2: Which camera? → A: A steep view of this game, yaw 0 (north is up) and pitch 1.0, with the shared target, distance
  factor and field of view. In the model no spire and only 11 of 1,862 empty plinths are more than half hidden. 355
  plinths under a spire are, but at least a fifth of each stays visible at 512 × 512.
  - Rejected: the shared pitch 0.35, where 170 empty plinths and 2,154 of 2,772 plinths under a spire are more than half
    hidden.
- Q3: One row of six dials or two rows of three? → A: Two rows of three. Neighbouring dials are then at least 46.9
  points apart on a 390 × 844 view for each of the 26,520 legal moulds.
  - Rejected: one row with P a sixth of the mould (38.1 points, below 44) or a quarter (44.1 points, but cells shrink
    from 15.0 to 12.6 points).
- Q4: When is the verdict part built? → A: At the last tick only, always, from `physicalJudge`; the presenter chooses
  when to draw it. An earlier tick can look solved and not be: rule 101000 of sf-046 shows the target at tick 4 of 5 and
  loses it at tick 5.
  - Rejected: at every tick (the frame would announce a result that the judge does not give yet).
- Q5: What is lifted, and by which gate? → A: This gate is implemented before R03-G25-04 and lifts all six pieces that
  both hexagonal games need, in one commit: the four curriculum helpers of C10, the hexagonal world layout and the
  nearest-mesh raster. The
  layout maps an axial cell to a world point with a free origin, because this game centres the outline's bounding box
  and Geode Locksmith the core. R03-G25-04 adopts it.
  - Rejected: leaving the layout to the second caller (both specs exist, and a copy would live for a time); lifting the
    spire (this game revolves a profile, Geode Locksmith cuts exact solids, so nothing is shared).

### Amended at plan, 2026-12-27

The plan's independent model and the lead's rulings changed these statements; they are corrected in place.

| Statement | Before | Now |
|---|---|---|
| Lifted pieces (C10, Q5, files) | five | six: the nearest-mesh raster `ProjectedCoverage.nearest` is added |
| Omission check, clock and arms (US5) | at least 100 pixels | at least 60; only 86 pixels show the clock in sf-001 |
| Cache keys on one row, every tick | 5,966 in all, at most 147 per level | 5,335 in all, at most 132 (sf-100) |
| Cache keys on one row, last ticks | at most 27 per level | at most 26 |
| Eviction on one row during a witness replay | cannot happen | cannot happen; the plan's "by bytes" was a counting error (checklist F1) |
| Eviction limit (FR-R03G2404-010) | 256 entries | 256 entries or 32 MiB |
| Vertex codes (lessons) | every arm its own code | tiles, plinths and spires; arms are left to R03-G24-05 |

### Amended at checklist, 2026-12-27

The findings are listed in [checklists/scene.md](checklists/scene.md):

- F1: one row never evicts during a stored witness replay; the most is 19.0 of 32 MiB (§Model predictions, §Reasons).
- F2: the rods of the solved frame start 0.05 from the middle of their corner balls, so they share no position with each
  other (C5, FR-R03G2404-009, §Reasons).
- F3: a pixel "differs" when any R, G or B byte of the two frames differs, and is "lit" above 8 (US5).
- F4: the estimate of CI group h is 311 … 331 s; its measured times are 131 and 170 s (C11).
- F5: a further CI group would be the ninth and takes the next free letter (C11).
- F6: the limits of the nearest raster are stated (contracts/lift.md L6).
- F7: the place check answers false when bands · perBand is not representable (contracts/lift.md L3).
- F8: the quickstart runs all five suites of the lift.
- F9: the layout's origin is written in one form; the caller adds the height (contracts, research D2).
- F10: a clock mesh is the same on every row, but the cache keeps one per row (FR-R03G2404-010, data model).
- F11: the cache keeps the typed error of a build although `MeshCache` drops its type (contracts/scene.md §5).
- F12: the camera's reset angles are handed on to R03-G24-06 (FR-R03G2404-007, plan).
- F13: the probe lines "least" and "counterexample" have an exact text (contracts/scene.md §7).
- F14: C10 says that none of the four helpers is shared yet; one line number is corrected.

### Corrected at tasks, 2026-12-27

- The API baseline grows from N to N + 10; N is what `api-before` prints (§Exit gates).
- The second chunk of the reference regression has the name `reference-2-x`, as in the plan (§Exit gates).
- `documented-decls-gl` proves that Geode Locksmith's 198 public declarations are unchanged (§Exit gates).
- Only one VisualCore change is open among all gates, until its reference rows are green (plan R4).
- Script-test records of a sibling gate may be cited while `scripts` and `Tools` are unchanged (plan R5).

### Corrected at analyze, 2026-12-27

- A1: the baseline holds N = 6,674 declarations at `23e16e274` (§Exit gates).
- A8: the 51 targets with a cell that froze again are counted on the last frame (§Edge Cases).
- A10: the largest frame and the largest part say which ticks they count (§Model predictions).
- A2 … A7 and A9 change the plan, the tasks and the contracts only (plan §Corrected at analyze).

## Product meaning

The player looks down into a six-sided casting mould. Raised hexagonal plinths join into one platform: the snowflake
that is wanted. Small studs mark the cells that must stay empty. A star shows where each seed crystal sits. South of the
mould lie six dials. Each is a tiny picture of a cell and its six neighbours: as many tall tiles as frozen neighbours,
and in the middle what then happens to the cell. A spire means it freezes, a hollow ring that it thaws, a flat disc that
nothing changes.

Tick by tick crystals rise from the seeds, joined by snow-star arms, and some melt again. A row of pips counts the
ticks. At the end the player compares: a plinth without a spire is still missing, a spire without a plinth is too much.
When every plinth carries its spire and nothing else has frozen, a frame closes above the walls.

This feature turns the exact truth (level, rule and tick) into those meshes and records every dial, ice cell, arm and
judgement, so the picture always agrees with the judge. The meshes are made in code from the level's numbers, stay
inside a fixed vertex budget on every quality tier, and are closed and well formed.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every rule and tick becomes a scene (Priority: P1)

For any curriculum level, any board rule and any tick the compiler produces one scene: mould, walls, studs, plinths,
seed stars, console, six dials, clock, arms, spires and, at the last tick, the verdict.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 levels at their start and target rules on every tier at the last tick, and on tier
3 at every tick, and compare parts, records and counts with the independent model.

**Acceptance Scenarios**:

1. **Given** a level and a rule, **When** the last tick is compiled, **Then** the scene holds 14 … 16 parts in the order
   of C2: 16, less one without studs and one without arms. Earlier ticks have no verdict, so they hold 13 … 15.
2. **Given** tick t, **When** compiled, **Then** a spire stands on exactly the cells of the kernel's frame t, an arm
   joins exactly the neighbouring pairs of that frame, and t pips are tall.
3. **Given** an edit, **When** compiled again at the same tick, **Then** exactly the edited dial changes among the
   dials, and mould, rim, studs, target, seeds, console and clock are unchanged.

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene above its budget would drop frames or run out of memory on older devices.

**Independent Test**: the batch plan of every level, both rules and all tiers stays within the "Crystal solids" budget,
and vertices fall strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** it is within that tier's budget (tier 0: 262,144 vertices,
   32 draw calls, 8,192 instances; tier 3: 52,428, 32, 1,638).
2. **Given** the same rule on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, plinths, studs, tiles, arms and spires in the same places and heights.
3. **Given** a scene over a reduced test budget, **When** compiled, **Then** the compiler steps down one detail row at a
   time and records the row used; it never drops a part or a shape.

### User Story 3 - Well-formed meshes (Priority: P1)

Every part is valid: no degenerate or non-finite triangle, no bad index, closed, manifold and consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later. The catalog names
zero-area faces and non-manifold meshes as this game's numeric risks.

**Independent Test**: validate every part of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated, **Then** the report has no problem and no boundary
   edge.
2. **Given** a mould whose shortest side is one step (the least a legal mould can have), **When** its slab and rim are
   built, **Then** all six sides and all six bars exist and the bars do not touch.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, rule, tick, tier). Compiling never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps shaders portraying, not
deciding.

**Independent Test**: five pinned scene digests and all records digests are equal on the host and iOS 27.2 in debug
builds; the play fingerprint is unchanged after compiling and drawing.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform in a debug build, **Then** the scene digest
   is equal; **When** compiled in a release build, **Then** the records digest of SC-R03G2404-004 is equal (host, check
   `compile-time`).
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a witness, **When** its edits are replayed, **Then** each rule gives one scene and the last one shows
   `solved`.

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on the iOS 27.2 simulator and kept as evidence.

**Why this priority**: the prompt requires code-only art proven by frames captured from the GL renderer, not mockups.

**Independent Test**: draw sf-001, sf-021, sf-041, sf-061 and sf-081 at their target rules and last ticks on tier 0,
save each frame as PNG with its SHA-256 and compare it with the CPU projection.

**Acceptance Scenarios**:

1. **Given** a drawn level, **When** the frame is read back, **Then** at least 95 % of the pixels the CPU projection
   covers have a lit pixel within 1 px, and at most 2 % of the pixels outside the mask widened by 1 px are lit. A pixel
   is lit when its R, G or B byte is above 8 (`StillProbe.isLit`).
2. **Given** the same frame drawn once without one part kind, **When** both frames are compared, **Then** they differ in
   at least 100 pixels for each kind that is present, in at least 60 for `clock` and `arms`, and in at least 10 for
   `studs` and `seeds`, so no kind can be missing unnoticed. A pixel differs when any of its R, G or B bytes differs;
   both frames come from one run on one runtime.
3. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial, and the game state is untouched.

### Edge Cases

- A single seed at tick 0 or with no ice beside it: one spire, no `arms` part (170 of the 200 start and target scenes at
  tick 0 have no arms but do have studs).
- A target that fills the mould (sf-058): no `studs` part. Its start scene has no arms either: 14 parts, the least.
- A cell that thaws and freezes again (in the last frame of 51 of the 100 targets): its age counts from the last
  freezing, so it is short again.
- An edit that leaves the last frame as it was (7 of 310 witness edits, for example the one of sf-027 that sets dial 1
  from thaw to freeze): only the dial and the readout line change.
- Missing and too much at once: all such cells show it although the judgement names one (counterexample 2).
- The largest mould the rules allow (`r03-g24-wide`, 127 cells, eight ticks, three seeds): it compiles on every tier.
- A certified-impossible level (`r03-g24-cx-symmetry`): it compiles; the judgement line reads `impossible`, the verdict
  and every other record stay physical.
- A rule that is not a board, a tick outside 0 … T, or a tier outside 0 … 3: refused (FR-R03G2404-012).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU scene on the next frame.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2404-001**: The compiler MUST be a pure function of (level, rule, tick, tier) that returns an immutable
  snapshot: the parts in the order of C2, each with kind, index, colour role, mesh and records; the ice cells with their
  ages; the readout hash; the judgement text; tick, tier and detail row; vertex and draw-call counts; the bounding
  sphere; a records digest and a scene digest. It MUST NOT read time, randomness, GPU state, UIKit or the curriculum's
  palette and variety.
- **FR-R03G2404-002**: World positions MUST follow the fixed layout of C1 for every level. The mould's outline MUST come
  from the kernel's facets, and all cell shapes MUST lie inside its walls.
- **FR-R03G2404-003**: Mould, rim, studs, target, seeds and console MUST depend on the level and detail row only. There
  MUST be one bar per facet, one plinth per target cell, one stud per other cell and one star per seed. A part without a
  shape MUST be left out, never built empty.
- **FR-R03G2404-004**: Each of the six dials MUST show its number of neighbours by k tall tiles, its value by the middle
  shape and its lock by bar or ball (C4). The clock MUST have T pips, the first `tick` of them tall.
- **FR-R03G2404-005**: The scene MUST hold one spire for exactly the cells of the kernel's frame at the shown tick, with
  the height of its age, and one arm for exactly each neighbouring pair of them. The verdict MUST exist exactly at the
  last tick and follow `physicalJudge` (C5). No state may be told by colour alone.
- **FR-R03G2404-006**: The records MUST state every value of C9 and MUST equal the kernel's frames, readout and
  judgement.
- **FR-R03G2404-007**: The feature MUST provide the authored camera (Q2) and, for R03-G24-06, the world centre of every
  dial and cell (§Hit targets). It adds no gesture. The shared orbit limits reset to other angles (plan, hand-over 3).
- **FR-R03G2404-008**: Each tier MUST have the detail row of C7, and the scene MUST fit the tier's "Crystal solids"
  budget as planned by the shared batch planner. If it does not, the compiler MUST step down one row at a time, record
  the row, and refuse with `budget` when the last row does not fit. Parts and shapes are never dropped.
- **FR-R03G2404-009**: Every part MUST pass the shared validation with closure required, and its vertex and triangle
  counts MUST equal the formulas of §Model predictions. Shapes merged into one part MUST NOT share a position. They may
  run into each other only where a rod of the solved frame ends inside its own corner ball; the two rods of a corner
  MUST NOT touch each other. Within a part the shapes
  MUST be merged in record order with one vertex count per shape and row, so that R03-G24-05 can code them.
- **FR-R03G2404-010**: Level-only parts MUST be built once per detail row. Dial, clock, arms and ice parts MUST be built
  once per key (C2, last column, and the detail row) through the shared `MeshCache`; the key of a rule is its exact
  number 0 … 728 in base three, never a hash. A part evicted past 256 entries or 32 MiB is built again and MUST be
  equal. A cached snapshot MUST equal a fresh one. A probe suite MUST print once: pieces and rules bound per row, parts,
  counts, records digest and judgement of the 200 start and target scenes and of the named fixture scenes, and the cache
  keys.
- **FR-R03G2404-011**: Equal inputs MUST give bit-equal scenes in one build configuration; pins are compared in debug
  builds only. A replay MUST give one scene per rule and tick. A picture in between MUST follow C8. Compiling or drawing
  MUST NOT change the play state. GPU copies MUST belong to the GL context that made them, MUST be released on a memory
  warning or context loss and rebuilt from the CPU scene; a failure MUST be reported with nothing partial drawn.
- **FR-R03G2404-012**: Invalid input MUST be refused with a typed error of reason code `r3-g24.scene` before anything is
  built, in this order: `tier` (outside 0 … 3); `tick` (outside 0 … T); `dials` (not six values); then per dial index i
  in order `dial <i>` (value outside 0 … 2); then per locked dial `locked <i>` (not as stored). The rule checks MUST
  accept exactly what `isBoard` accepts, in its order.

### Input schema

| Field | Type | Range |
|---|---|---|
| `level` | `SnowflakeFoundryLevel` | a checked level: six bounds 1 … 6, every facet touching a cell; 1 … 3 seeds; 1 … 8 ticks; six dials 0 … 2, some locked; a target of 1 … 127 mould cells that holds every seed; budget 1 … 40; start not solved |
| `rule` | `SnowflakeFoundryRule` | a board of the level: six dials 0 … 2, locked dials as stored |
| `tick` | `Int` | 0 … the level's ticks |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: no float decides a neighbour, a frame, an age or a judgement.
- Bounded work: at most 16 parts and 54,101 vertices per scene (rules bound, drafting figure); one cache of at most 256
  entries and the shared default of 32 MiB.
- No part, record or digest depends on the iteration order of a dictionary or set.
- Every part watertight, every edge shared by exactly two consistently wound triangles, faces outward.
- The compiler holds no GL object; `PartMeshDrawing` (PartMeshDrawing.swift:44) owns the GPU copies.
- No new GLSL, asset, font, third-party code, network, purchase or tracking code.
- Test support in a library target stays behind `#if DEBUG || VISUALCORE_AUTOMATION`.

### Key Entities

Public type names take the full prefix `SnowflakeFoundryScene…`.

- **Scene part**: kind, index, colour role, mesh, records.
- **Scene snapshot**: everything listed in FR-R03G2404-001.
- **Ice cell**: cell and the tick it last froze.
- **Detail table**: the four rows of C7.
- **Scene cache**: level-only parts per row and keyed dial, clock, arms and ice parts of one level.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2404-001**: 100 % of the 100 levels compile at start and target on tiers 0 … 3 at the last tick (800 scenes)
  and on tier 3 at every tick (1,004 scenes) with the model's parts, vertices and triangles.
- **SC-R03G2404-002**: 100 % of those scenes fit their tier's budget without a step-down, and each row has strictly
  fewer vertices than the row before.
- **SC-R03G2404-003**: 100 % of their parts validate as closed with no problem.
- **SC-R03G2404-004**: The records of all 200 start and target scenes at the last tick equal the independent model's
  (joined digest `270a534a…`), and those of all 1,004 scenes at every tick (`af8afd9b…`). Both are drafting figures
  re-computed at plan.
- **SC-R03G2404-005**: 5 pinned scene digests (sf-001, sf-021, sf-041, sf-061, sf-081 at their targets, last tick, tier
  0) are equal on the host and iOS 27.2 in debug builds; iOS 26.5 follows at X-R03-G24.
- **SC-R03G2404-006**: 5 stills on iOS 27.2 meet the coverage bounds (at least 95 %, at most 2 % stray) and the omission
  bounds of US5, and are kept as PNG with SHA-256.
- **SC-R03G2404-007**: Each of the 5 refusal reasons that a caller can cause (`tier`, `tick`, `dials`, `dial`, `locked`)
  is shown by at least one input, and `budget` by a reduced test budget, with 0 changes to the play fingerprint; the 3
  counterexamples are caught.
- **SC-R03G2404-008**: Compiling the largest curriculum scene (sf-087 at its target) on tier 0 is printed as `PROBE
  compile-ms <value>` by a release-build probe; the value is read against 50 ms, a higher one is noted as a finding in
  the task, and no test asserts it. Device timing waits for the device campaign.

## Model predictions (drafting figures)

A small Python model was written for this draft on 2026-12-27 from the rule text. It reads the stored curriculum itself
and imports no repository code. It first reproduced the two readout hashes pinned in SnowflakeFoundryMouldTests.swift:46
and :50 (`40487f8c…`, `847bce93…`) and the catalog digest `b1f46071…`; every stored target rule solves its level and no
start does. **Everything below is a drafting figure**: the plan re-computes it and the Swift probe is the evidence.

**Facts of the curriculum**: moulds of 19 … 94 cells, 40 of them regular; one, two and three seeds in 43, 36 and 21
levels; 1 … 8 ticks; targets of 5 … 59 cells; no lock in 16 levels, 1 … 5 locked dials in the others. Starts are
`missing` 98 times and `excess` twice (sf-001, sf-052). The witnesses hold 310 edits (1 … 6 each) over 410 rules.

**Pieces** (vertices / triangles):

| Row | Bevelled bar (wall, lock) | Ball (free dial, frame corner) | Rod | Arm | Spire |
|---|---|---|---|---|---|
| 0 | 380 / 588 | 145 / 264 | 44 / 72 | 72 / 44 | 108 / 36 |
| 1 | 212 / 300 | 101 / 180 | 44 / 72 | 72 / 44 | 108 / 36 |
| 2 | 212 / 300 | 65 / 112 | 22 / 32 | 24 / 12 | 72 / 24 |
| 3 | 92 / 108 | 37 / 60 | 22 / 32 | 24 / 12 | 72 / 24 |

On every row: mould, plinth, tile and pip 36 / 20 each; console 24 / 12; stud 17 / 24; star 72 / 44; inert disc 72 / 44;
thaw ring 288 / 96; cup 144 / 48; fence 96 / 32 (the last three with flat normals, three vertices per triangle). A
dial's freeze spire is the row's spire.

**Scenes at the last tick** (vertices / triangles):

| Scene | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|
| sf-001 target (still) | 16 | 9,538 / 11,024 | 7,506 / 7,472 | 6,378 / 6,324 | 4,954 / 3,988 | solved |
| sf-021 target (still) | 16 | 11,958 / 12,188 | 9,926 / 8,636 | 7,466 / 6,708 | 6,042 / 4,372 | solved |
| sf-041 target (still) | 16 | 12,384 / 12,124 | 10,476 / 8,776 | 8,076 / 6,892 | 6,744 / 4,696 | solved |
| sf-061 target (still) | 16 | 14,927 / 12,784 | 13,267 / 9,844 | 9,535 / 7,116 | 8,387 / 5,200 | solved |
| sf-081 target (still) | 16 | 20,883 / 16,024 | 19,223 / 13,084 | 13,091 / 8,948 | 11,943 / 7,032 | solved |
| sf-087 target (largest, rows 0 and 1) | 16 | 23,526 / 17,028 | 21,990 / 14,292 | 13,386 / 8,572 | 12,330 / 6,796 | solved |
| sf-019 start (least, rows 0 and 2) | 15 | 6,753 / 7,668 | 5,109 / 4,824 | 4,857 / 4,572 | 3,693 / 2,688 | missing:-1.-1 |
| `r03-g24-fx-small` start | 16 | 10,015 / 8,660 | 8,743 / 6,428 | 6,835 / 5,120 | 5,947 / 3,656 | missing:1.-2 |
| `r03-g24-fx-small` target | 16 | 9,637 / 9,912 | 8,101 / 7,176 | 6,517 / 5,620 | 5,461 / 3,844 | solved |
| `r03-g24-cx-symmetry` start | 16 | 8,311 / 7,964 | 7,039 / 5,732 | 5,455 / 4,580 | 4,567 / 3,116 | impossible |
| `r03-g24-wide` target | 16 | 23,993 / 17,548 | 22,457 / 14,812 | 15,185 / 10,112 | 14,129 / 8,336 | solved |
| rules bound | 16 | 54,101 / 35,552 | 51,945 / 31,796 | 30,573 / 18,612 | 29,057 / 16,136 | — |

- The rules bound takes every part at its largest, reachable or not: 127 plinths and spires, 126 studs, 342 arms, three
  seeds, eight pips, six thaw rings, five locks and the solved frame. Its largest part is the arms with 24,624 vertices.
  It fits every tier (262,144, 157,286, 91,750 and 52,428 vertices), so no legal scene steps down; the step-down is
  tested with a reduced budget.
- The least scene of rows 1 and 3 is sf-014's start (5,109 and 3,617 vertices), the largest of rows 2 and 3 sf-099's
  target (13,939 and 12,883). Sums over the 200 scenes: 2,249,058, 1,911,962, 1,506,650 and 1,270,482 vertices on rows 0
  … 3.
- Largest frame of a start or target at any tick: 75 ice cells and 163 arms (11,736 vertices of arms on row 0). At the
  last tick the largest curriculum part has 8,928 vertices (124 arms).
- Memory of one snapshot at the rules bound: about 3.9 MB on row 0 and 2.1 MB on row 3 (64 bytes per vertex and 12 per
  triangle: the `Double` vectors in memory). The cache budget counts the uploaded form, 32 bytes per vertex and 12 per
  triangle (`MeshCache.byteSize`).
- Over the 310 witness edits the dial changes 310 times, the ice 303, the arms 301 and the verdict 253 times.
- Cache keys on one row: at most 26 for a witness shown at its last ticks only, at most 132 when every tick is shown
  (sf-100; 5,335 over all levels). By bytes, every tick of a witness needs at most 19.0 MiB on rows 0 and 1 and 9.0 MiB
  on rows 2 and 3 (sf-085), so one row never evicts. Four rows with every tick can: at most 528 entries (sf-100; 39
  levels pass 256) and 55.8 MiB (sf-085; 6 levels pass 32 MiB). Then the oldest are rebuilt.
- Screen: at pitch 1.0 in a 256 × 256 frame one lattice step is 15.2 px in sf-001, 12.9 px in sf-061 and 9.4 px in
  sf-081. A dial pitch is about 27 … 29 px. The value shape in a dial covers at least 28 px of area and its mark at
  least 10 px (a ball; the locked bar is wider).
- Hiding, over the 200 scenes at 256 × 256 (area of one shape that stays visible, least value): spire 6 px, plinth under
  a spire 12 px, empty plinth 33 px, missing cup 44 px, excess fence 41 px, solved frame 109 px, seed star 5 px. A seed
  star of a large mould is therefore too small in a 256-pixel still. At 512 × 512 the least star has 42 px; R03-G24-05
  checks it at the size of a phone.
- Records of `r03-g24-fx-small` at its solution 112021, tick 4 (records digest `3bd95407…`; the readout is the committed
  pin):

  ```text
  mould 0 2,3,3,2,3,3
  rim 0 4,2,2,4,2,2
  studs 0 17
  target 0 1.-3,-1.-2,1.-2,-1.-1,0.0,2.0,-2.1,0.1,1.1,-1.2,0.2,0.3
  seeds 0 0.0,1.1
  console 0 6
  dial 0 1
  dial 1 1
  dial 2 2
  dial 3 0
  dial 4 2
  dial 5 1
  clock 0 4/4
  arms 0 1.-3/1,-1.-2/1,0.0/1,2.0/2,0.1/0,0.1/1,0.1/2,1.1/2,-1.2/0,0.2/1
  ice 0 1.-3:3,-1.-2:3,1.-2:2,-1.-1:2,0.0:0,2.0:3,-2.1:2,0.1:3,1.1:0,-1.2:3,0.2:4,0.3:2
  verdict 0 solved
  readout 847bce93277ee72af6e6174f8c0990a8a857ad41f5a9b95441f4df86af0cc239
  judgement solved
  ```

- Mesh and scene digests are unknown until the Swift compiler runs.

## Seeds and varieties

"Seed" in this game is a seed crystal, a cell of the level. The compiler has no random seed and draws no random number.
Everything that varies between levels comes from the stored level, whose random seeds belong to R03-G24-03. The stored
palette and variety values (`dendriteGlow`, `facetSheen`, `growthPace`) are look hints for R03-G24-05: this compiler
does not read them, and two levels that differ only in them give equal scenes.

## Hit targets for R03-G24-06

Touchable: the six dials. A tap can step a value; how is R03-G24-06's design. Mould, plinths, spires, clock and verdict
are for reading only, so the small cells need no touch target.

Drafting figures on a view of 390 × 844 points at pitch 1.0:

| Mould | Neighbouring dials apart | One lattice step |
|---|---|---|
| sf-001, bounds 3,3,3,3,3,3 | 52 pt | 26 pt |
| sf-041, bounds 4,2,3,4,4,4 | 52 pt | 23 pt |
| sf-081, bounds 5,5,6,4,4,6 | 49 pt | 16 pt |
| rules, bounds 6,6,6,6,6,6 | 53 pt | 15 pt |
| rules, narrowest dials (bounds 1,4,3,4,6,6) | 47 pt | — |

All dial distances are above 44 points, so each dial can have its own full target. The figures use the whole view; a
header or a bottom bar of R03-G24-07 makes them smaller and must be checked there.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of edits is a list of rules, and each is compiled on its own. Tested twice and compared
  whole: the witnesses of the five still levels and the path of `r03-g24-fx-small` from start to solution, each at every
  tick on tier 3. The step check (only parts whose records changed differ) covers all 310 witness edits at the last
  tick. The other witnesses are bounded by argument: compiling is a pure function of level, rule, tick and row, and
  their start and target scenes are in the sweeps.
- **Response to invalid action**: a refused edit (locked dial, unknown dial, value out of range, unchanged value, spent
  budget, stale tick, ended level) changes nothing in the kernel, so the scene stays the same. A rule that is not a
  board, or an unknown tick, is refused by the compiler (FR-R03G2404-012).
- **UI behaviour**: no controls and no text in this gate. The kernel's `describe` texts give VoiceOver its words later.
- **Limits**: 16 parts, so 16 draw calls and 16 instances of 32 and 1,638 allowed; 127 cells, 342 arms, 8 pips, 3 seeds.
- **Accessibility**: every state is told by shape, count, height or place. The scene has no running time, so Reduce
  Motion belongs to R03-G24-05 and R03-G24-07.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network or tracking code.

## GL-still acceptance (code-only procedural art)

- Five stills at 256 × 256 through the shared off-screen path (RenderHost.swift:499) with the shared Lambert part
  drawing, black clear colour and the authored camera of Q2.
- Colour roles (linear RGBA, for these stills only): mould (0.16, 0.20, 0.28, 1), rim (0.45, 0.60, 0.75, 1), studs
  (0.40, 0.45, 0.55, 1), target (0.90, 0.75, 0.40, 1), seeds (1.00, 0.95, 0.80, 1), console (0.20, 0.22, 0.30, 1), dial
  (0.80, 0.82, 0.88, 1), clock (0.95, 0.85, 0.55, 1), arms (0.60, 0.80, 0.95, 1), ice (0.80, 0.95, 1.00, 1), verdict
  (1.00, 1.00, 1.00, 1).
- **What the stills must show**: the five solved scenes, each with one renderer per part (16 parts each), the coverage
  bounds and the omission bounds of US5. A person or agent also looks at each picture and notes what is seen.
- **What they are not asked to show**: cup and fence, since all five scenes are solved. Those shapes are proved by the
  closed-part, record and place tests on the 100 starts (98 `missing`, two `excess`); R03-G24-05 draws at least one
  start of each.
- Evidence: `PROBE still <id> <runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n> drawn <r>
  stray <r>` per frame, and the PNGs with `SHA256SUMS` under `docs/apps/snowflake-foundry/stills/ios27/`. They are real
  frames of the GL renderer on a simulator, never mockups and never device evidence.

## Counterexamples (real cases the compiler must catch)

Found by the model in the committed curriculum; the scene tests reproduce them.

1. **A thawed cell still drawn as ice.** At sf-022's target rule (mould 2,2,2,2,2,2, seeds 0.-1 and 1.0, two ticks) the
   cells 1.-1 and 0.0 freeze at tick 1 and thaw at tick 2. A compiler that only ever adds crystals shows eight spires on
   a solved level that has six. 69 of the 100 targets, and 248 of the 410 witness rules, lose at least one frozen cell
   on the way.
2. **Only the named fault drawn.** sf-041 starts with the judgement `missing:0.-4`, but 16 target cells are empty and
   eight spires stand outside the target. A compiler that marks what the judgement names hides 23 of the 24 faults. 164
   of the 410 witness rules have both kinds of fault at once.
3. **Six equal arms copied from one.** The rule is symmetric, but the mould and the seed's place are not. sf-001 has its
   only seed in the corner 3.-3, and the wall cuts the growth to seven cells. A compiler that builds one sixth and turns
   it five times draws ice outside the mould. The copy is wrong at 34 of the 43 targets with a single seed.

## Impossible states

A spire on a cell the shown frame does not list, or a listed cell without one; a crystal outside the mould; an arm to an
empty cell or across the wall, or a missing arm between two ice cells; a plinth on a cell outside the target; a stud on
a target cell; a cell with both stud and plinth; a star without a plinth; a seed without a spire at any tick; a dial
with another number of tall tiles than its k, with two middle shapes, or locked with a ball; a clock with tall pips
other than the shown tick; a verdict before the last tick; a frame on a rule that is not solved, or a cup or fence on
another cell than the judgement names; an empty part; a readout line or judgement text other than the kernel's; a scene
of a rule that is not a board; a part with a boundary edge; a scene above its tier's budget; an ice cell computed for a
picture between two ticks.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument |
|---|---|
| `budget` on tiers 0 … 3 | the rules bound per row is below each tier's budget |
| `flatPrism` or `polar` refuses | positive radii and heights; at least 4 distinct points; the outline's sides are at least one step |
| `bevelledBox` refuses | a rim bar is at least 0.635 long; the lock bar at least 0.72 × 0.16 × 0.16; bevels below half the smallest side |
| `framed` refuses | unit axes along the six facets (length error far below 1e-9), finite origins |
| `revolution`, `band`, `sphere` or `capsule` refuses | fixed positive radii; P at least 1.2; frame rods at least 0.775 long |
| `beads` or `star` refuses | called only when there is a stud; at least one seed; equal counts |
| `merged` over its budget | largest part 24,624 vertices of 262,144 |
| an age outside 0 … 8 | age is at most the shown tick, and T is at most 8 |
| a rule number outside 0 … 728 | six values 0 … 2 after the board check |
| cache eviction on one row during a witness replay | at most 132 of 256 entries and 19.0 of 32 MiB for the stored witnesses; over several rows it can happen, and the part is then rebuilt equal |

## Rejection as a duplicate

This feature is rejected if it copies R03-F04 geometry or R03-F06 batching instead of calling the shared builders,
validation, cache, planner, framing, coverage and part drawing; if `SnowflakeFoundry` already held a scene compiler (it
does not: the folder holds `Core` and `CoreTests` only, checked 2026-12-27); if it decides a frame, a neighbour count or
a judgement itself; if it uses another game's scene types; or if it keeps a helper that a second existing game needs
(C10).

Compared with the nearest games:

- **Geode Locksmith (R03-G25)**, the only other hexagonal lattice: rings of crystals turned about a core and one cut
  that lays a key open. It has no growth, no ticks and no neighbour rule; Snowflake Foundry has no ring and no cut. It
  has no scene yet, so its own gate must keep nested rings and avoid a walled mould with plinths and a console of small
  lattices.
- **Phase Garden (R03-G21)**, the nearest scene over ticks: flowers on a round bed that bloom in a cascade, with a loop
  of gust slots. Its places are few and fixed; here cells freeze and thaw in a filled lattice, and there is no round
  bed.
- **Aurora Geode (R03-G23)**, the nearest in material: one cut crystal with light leaving through its facets. It shares
  the camera's angles, not the picture.

Not reused by decision: `Mesh.dialMark` (ball against cube is not readable here, C4), `LatticeLayout` (a square
lattice), `SpokeLayout`, `Mesh.loft` (a spire ends in a point, which it refuses) and `ExactPolytope` (the mould's
corners are lattice points already).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills, in order.
- Checks run through `python3 scripts/migration_ledger.py run-check --gate R03-G24-04 --name <name> -- <argv>` with
  relative paths and no shell. The plan holds the complete list; the core ones are:

| Name | Argv |
|---|---|
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneProbeTests` |
| `host-scene` | `env VC_FULL_SWEEP=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneTests --skip SnowflakeFoundryScenePinSetTests` (twice for the RECORD rule: `host-scene-a2`) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryScenePinSetTests` |
| `host-core`, `host-core-gl` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests`; the same with `GeodeLocksmithCoreTests` (both unchanged after the lift) |
| `lift-tests` | `timeout 540 swift test --package-path Packages/VisualCore --filter <the lift's suites>` |
| `api-before`, `api-after` | `python3 scripts/check_public_api.py`, before the lift and after the baseline update |
| `reference-1`, `reference-2-x` | `python3 scripts/release_check.py --only <steps>`: the seven-step ProjectM reference regression in two chunks, as in the quickstart of R03-G24-03 |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundrySceneTests SnowflakeFoundryExperienceTests --result-name r03g2404-sim-27` |
| `stills-27` | as `sim-27` with `--only-testing SnowflakeFoundryExperienceTests/SnowflakeFoundryStillTests --result-name r03g2404-stills-27`; the stills folder is an exported variable, never an argument |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter <the compile-time probe and the records digest test>` |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2404-sf-api.txt --update` |
| `documented-decls-gl` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2404-gl-api-before.txt` (the file is written before the lift) |
| `ci-mirror-a`, `ci-mirror-h` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group filter of ci.yml, re-read at the run>` |
| `docs`, `catalog` | `python3 scripts/validate_docs.py`; `python3 scripts/build_catalog.py --check` (last) |

- `<export>` is the relative path of an export of the commit outside the documents folder.
- The lift changes VisualCore, so its API baseline grows from N (6,674 declarations at `23e16e274`) to N + 10, the
  lifted declarations, in the same commit, and the reference regression is due. If another gate lifted the helpers
  first, the lift rows and the reference rows are dropped.
- Evidence of this gate: host and iOS 27.2 simulator. At X-R03-G24: the scene suites and stills on iOS 26.5 and the
  comparison of both runtimes within 2/255. No device run before ImplementationLock-100. No figure here is a device
  measurement.
- README.md and `docs/automatedtesting.md` are updated with the record.

## Files (proposed; none exists yet)

- `Packages/ExperiencesRound03/SnowflakeFoundry/Scene/SnowflakeFoundryScene.swift`: kinds, roles, parts, detail table,
  errors, snapshot.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Scene/SnowflakeFoundrySceneCompiler.swift`: layout, parts, records,
  compiler.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Scene/SnowflakeFoundrySceneCache.swift`: the per-level cache.
- `Packages/ExperiencesRound03/SnowflakeFoundry/SceneTests/`: `SnowflakeFoundrySceneFixtures.swift` (independent model,
  shared walks), `SnowflakeFoundrySceneTests.swift`, `SnowflakeFoundryScenePinSetTests.swift`,
  `SnowflakeFoundrySceneProbeTests.swift`.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Experience/SnowflakeFoundryGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/SnowflakeFoundry/ExperienceTests/SnowflakeFoundryStillTests.swift`: the stills.
- `docs/apps/snowflake-foundry/stills/ios27/`: five PNGs and `SHA256SUMS`.
- Lift (Q5): `Packages/VisualCore/Sources/VisualCoreScenes/HexLayout.swift` and `ProjectedCoverage+Nearest.swift` in the
  same folder, with their tests; edits in
  `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift`,
  `CurriculumStore.swift` and `CurriculumRepair.swift` and in
  `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift`, their tests, `docs/api/visualcore-public-api.txt`, and
  the forwarding edits in the compilers and curricula of both games.
- Edits: `Packages/ExperiencesRound03/Package.swift` (targets and products `SnowflakeFoundryScene`,
  `SnowflakeFoundryExperience` and their tests); `.github/workflows/ci.yml` after the measurement of C11; `README.md`;
  `docs/automatedtesting.md`.

## Assumptions

- The shared Lambert part drawing is enough to prove geometry; the look is R03-G24-05's.
- The stored curriculum does not change before this gate is recorded; if it does, every figure above is re-computed.
- `Mesh.band` and `Mesh.revolution` start at the south (+z), so six segments give a hexagon whose corners point north
  and south, like the cells. A test checks it.
- Scene tests rebuild the kernel fixtures they need as literals, since those are internal to
  `SnowflakeFoundryCoreTests`, and compare their fingerprints with R03-G24-01's.
