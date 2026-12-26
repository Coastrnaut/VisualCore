# Research: R03-G18-04 — Wavefront Weaver: procedural geometry scene compiler

Inputs: the clarified spec; the independent model `.autonomy/private/lead-scripts/g1804` (`run_all.py`, prediction
digest `6f10fdb8…`, reproduced 2026-12-26 in 24.9 s, 176 lines) and its plan-step companion `derive.py` (imports the
model unchanged; derived digest `d3f26ce3fe2fde8d179005bdf43c5083f76dc45f99a6633da1c01aae3fb96c27`); the code at
`561d3e0fe`; R03-G17-04's executed plan, research and tasks. Every number below comes from the model, from
`derive.py` or from committed code with its line; "scratch" marks a value measured by the plan step's contract compile
(a copy of the three packages outside the repository, deleted with the session's temporary files; the repository
was not changed).

## D0 — Reuse audit, copy check and the lift (spec clarification 6)

- **Lift.** `LatticeLayout` in VisualCoreScenes, new file `LatticeLayout.swift`: `cellCentre(_ cell: GridPoint, size:
  GridPoint, lift: Double) -> Vec3` returns `Vec3(Double(cell.x) - Double(size.x - 1) / 2, lift + Double(cell.z),
  Double(size.y - 1) / 2 - Double(cell.y))`, Photon Orchard's expression (PhotonOrchardSceneCompiler.swift:149–150)
  with `layerLift` as the parameter; `bed(size: GridPoint, margin: Double, thickness: Double) throws(MeshError) ->
  Mesh` is Photon Orchard's `groundMesh(size:)` (:416–421): the outline (−hx, −hz), (hx, −hz), (hx, hz), (−hx, hz)
  with hx = s_x ÷ 2 + margin and hz = s_y ÷ 2 + margin, `Mesh.flatPrism(outline:depth: thickness, centre: (0,
  thickness ÷ 2, 0))`. Same operations in the same order, so the results are bit-identical (scratch:
  `bedEqualsTheFlatPrism` and `cellCentreEqualsTheFormula` compare bit patterns over every size 1 … 4 per side, 1,000
  cells, and the mesh digest).
- **Refusals added by the lift** (Photon Orchard never reaches them): a side below 1, a margin not finite or below 0
  (`.invalidInput("lattice bed …")`); a thickness ≤ 0 is `flatPrism`'s own refusal. `cellCentre` is total.
- **Photon Orchard forwarding** (agent A drafts, lead installs): `cellCentre(_:_:)` keeps its public signature and doc
  and returns `LatticeLayout.cellCentre(cell, size: level.latticeSize, lift: layerLift)`; `groundMesh(size:)` keeps
  its internal signature and returns `try LatticeLayout.bed(size: size, margin: groundMargin, thickness:
  groundThickness)`. Its callers (:723, :791, :1203; `cellCentre` at :361–378, :1053, test :1342) are unchanged.
  Scratch: `PhotonOrchardScene` builds and its scene target passes 31 tests in 3 suites (60.7 s of test time) with the
  five pins at PhotonOrchardSceneTests.swift:243–247 unchanged. Its public declaration count stays 302 (scratch).
  Installed in `c2a675fc2` (after `g1704-recorded` exit 0): `po-unchanged` 31 tests in 3 suites (55.4 s of test
  time) with the five pins, `po-pins` equal, `documented-decls-po` 302 / 0.
- **Copy check.** No game holds a rigid frame placement helper besides `Mesh.capsule`'s inline map
  (MeshPlacement.swift ~171–177); none of the 17 new type names of the contract occurs in `Packages/` today (`git grep
  -lw` count 0 each). `WavefrontWeaver/` holds `Core/` and `CoreTests/` only.
- **Not lifted** (clarify Q13): the crest facet builder (one consumer); the oscillator ring (a `Mesh.tube` call). The
  facet slab's frame map (local x → e₂, y → e₁, z → n) is 6 lines inside Wavefront Weaver; `Mesh.capsule` holds the
  same shape inline. If a reviewer asks for a shared `Mesh.placed(in:)`, the lift is a later gate's (capsule adoption
  would touch the pins of every game that draws a capsule). The cell text "<x>,<y>,<z>" (`WavefrontSceneText.cell`,
  as `PhotonSceneText.cell`, PhotonOrchardScene.swift:366) is a one-line interpolation, not logic; it is recorded for
  a later text lift and not lifted here (a lift would reopen Photon Orchard's pins window).
- **Shared helpers adopted at analyze** (CLAUDE.md rule 13; spec amendment A4): the facet corners are ordered by
  `ConvexHull2D.hull` (VisualCoreScenes, ConvexHull2D.swift:14; D4), not a private monotone chain, and the field line
  is `CurriculumText.joined` (VisualCoreSimulation, CurriculumText.swift:60; D3), not a private joiner (nine games
  hold one); `WavefrontWeaverScene` gains the `VisualCoreSimulation` product dependency (plan §Package dependency
  graph). Both give the same values as the scratch draft's private copies, so no model or scratch value changes.
- **API baseline:** +3 lines (plan §Run-checks); scratch `check_public_api.py --root <copy>`: "public declarations:
  6519", "3 added, 0 removed". Installed in `64eb91fc1`: `--update` gave +3 / −0 (6,517 → 6,520 file lines), `api`
  "public declarations: 6519; undocumented: 0"; `host-shared` 5 tests in 1 suite, `host-visualcore-scenes` 831 tests
  in 82 suites.

## D1 — Layout (spec clarification 1)

Pitch 1; lift 0.70 (Photon Orchard's `layerLift`); bed margin 0.30, thickness 0.10 (its `groundMargin`,
`groundThickness`, :70, :72). Every object shape stays inside its cell (largest reach 0.40 across, 0.46 down; model
cell margin 0.04). Shells reach at most 0.0087 past a wall (slab half-thickness times the normal's tilt) and the
lowest shell point is at y 0.1913, above the bed's top 0.10 (model). Installed: `layoutIsTheSharedLattice` asserts
the box on every sweep scene (lowest shell y ≥ 0.1913, wall reach ≤ 0.0087), and `probe-r2` printed `PROBE edges
gap-hand=0.0100 gap-oscillator=0.0487 gap-crest=0.1150 wall-reach=0.0087`.

## D2 — Part meshes (spec clarification 2)

Six kinds in scene order: ground, rocks (when present), marks, source k, shells k (when present), nodes (when
present). Shapes and counts (vertices / triangles, row 0 … 3; model, reproduced by the scratch draft on all rows):

| Piece | Row 0 | Row 1 | Row 2 | Row 3 |
|---|---|---|---|---|
| ground | 24 / 12 | 24 / 12 | 24 / 12 | 24 / 12 |
| rock (bevelled cube 0.40, bevel 0.06) | 380 / 588 | 212 / 300 | 212 / 300 | 92 / 108 |
| target ring (band 0.30 … 0.40, ring segments) | 125 / 192 | 95 / 144 | 65 / 96 | 45 / 64 |
| forbidden frame (band, 4 segments) | 25 / 32 | 25 / 32 | 25 / 32 | 25 / 32 |
| ball body (sphere 0.18) | 145 / 264 | 101 / 180 | 65 / 112 | 37 / 60 |
| block body (bevelled cube 0.32, bevel 0.06) | 380 / 588 | 212 / 300 | 212 / 300 | 92 / 108 |
| oscillator (closed tube, N samples, radius 0.025) | 275 / 480 | 171 / 288 | 91 / 144 | 45 / 64 |
| ball hand (`dialMark` adjustable, radius 0.05) | 145 / 264 | 101 / 180 | 65 / 112 | 37 / 60 |
| block hand (`dialMark` fixed, cube 0.09, bevel 0.02) | 380 / 588 | 212 / 300 | 212 / 300 | 92 / 108 |
| node bead (sphere 0.08) | 145 / 264 | 101 / 180 | 65 / 112 | 37 / 60 |
| facet, 3 points (slab 0.03) | 18 / 8 | 18 / 8 | 18 / 8 | 18 / 8 |
| facet, 6 points (slab 0.03) | 36 / 20 | 36 / 20 | 36 / 20 | 36 / 20 |

The oscillator samples θⱼ = 2π j ÷ N of c + (0.30 sin θ, 0.05 cos(θ − α), −0.30 cos θ), α = 2π φ ÷ 12; the hand sits
at c + (0.30 sin α, 0.24, −0.30 cos α). Shapes merged into one part never share a position (model gaps 0.0100, 0.0487,
0.1150).

## D3 — Records and digest (spec clarification 5)

Per part records (integers only) as the spec states; the snapshot's `recordsText` is "<kind> <index> <records>\n" per
part, then "field <intensities>\n" and "judgement <text>\n"; `recordsDigest` = `StableHash.sha256Hex` of it; `digest`
hashes "ww-scene 1\n<tier> <detailTier>\n", then "<kind> <index> <mesh digest> <records>\n" per part and the same two
closing lines. Model and scratch values: the 200 curriculum records texts in catalog order, start before target,
concatenated: `bc5fd415f3d91c44ac862b4c44bd657baaedca9eefd68cf3242dce8a0f9b79b5`; the counts text (per scene a line
"<id> <start|target> <kinds> <v0> <t0> … <v3> <t3>"): `d58c69f3ea5e1c2fcd1a00045b67dfc2685d7e24a15fe73f8570628fe6842fc7`
(first line `ww-001 start g,m,s0,w0,n 1544 2344 1080 1516 832 1072 542 580`). Per-level records digests at the five
still targets (`derive.py`): ww-001 `cb944282…`, ww-021 `4a9fbd0c…`, ww-041 `9de0eeec…`, ww-061 `6828cdf0…`, ww-081
`63745a15…`; ww-084 target `ea1181d0…`; ww-019 start `5fb0264d…`; fixtures fx-small start `6daba1f4…`, solution
`55b48fee…`, cx-coherence start `70c67b02…`, cube start `dc58463d…`. The field line joins the intensities with the
shared `CurriculumText.joined` (","; negative values with "-"), the same text as the scratch draft's joiner. The cube
twin (`cubeTwin()`, the cube with `certifiedImpossible: false`) has the cube's parts and part records and the
physical judgement `unwoven:0,1,2,3,4,5,6,7:` (the model's `physical` at the cube's start, run at analyze; the
fixture's doc comment, WavefrontWeaverTestFixtures.swift:148), so its judgement line and digests differ from the
cube's `impossible`.

## D4 — Crest shells (spec clarification 3; plan-level precisions marked ★)

- k = 12 ÷ λ; radius numerators R = 12 m − φ for m = 0, 1, … while 2R ≤ the largest octant corner sum; R > 0 only.
- ★ **Exact frame.** All coordinates are integers in units of 1 ÷ (2 k): a radius is 2R, the wall extent of octant σ
  along axis i is k (2 s_i − 1 − 2 p_i) for σ_i = +1 and k (2 p_i + 1) for σ_i = −1. The facet of (R, σ) is the set
  {u ∈ box, u₀ + u₁ + u₂ = 2R}; its vertices are the points of that plane on the box's 12 edges, found by fixing two
  coordinates at 0 or their extent and solving the third; duplicates are removed exactly (`[Int]` equality); a facet
  is kept with ≥ 3 distinct points. No float tolerance (the spec's "distinctness tolerance" is not needed: the test
  is exact).
- ★ **Order** (amended at analyze, spec A4). The distinct points are ordered by the shared `ConvexHull2D.hull`
  (counter-clockwise from the lexicographically smallest corner; Andrew's monotone chain) of their (u₀, u₁)
  projection converted to `Double`, and u₂ = 2R − u₀ − u₁ is restored in integers. The coordinates are integers of
  at most 7 k ≤ 42, so every cross product is an exact integer and the hull's collinearity threshold
  1e-12 × s² (below 4e-9) decides exactly as the integer test `≤ 0` did; no three distinct points of one facet are
  collinear (a polygon edge lies in one box face and meets its boundary twice, and the normal (1, 1, 1) is parallel
  to no box edge), so the hull keeps every distinct point; a differing count (installed: `hullOrdered` returns nil,
  the facet keeps its found order with `ordered` false and `shellsMesh` throws, reported as `.mesh(part: "shells
  <k>")`) cannot fire. The keep decision (≥ 3 distinct points by `[Int]` equality) stays integer. The projection is
  injective (the plane's normal has a non-zero third component). The plan step's scratch draft ran a private copy of
  the same chain with integer cross products, so its values stand. `Mesh.extrusion` reverses a clockwise outline itself
  (MeshShapes.swift:171–174), so the octant's mirror does not need a separate orientation rule.
- ★ **Placement.** World point = `LatticeLayout.cellCentre(source cell)` + (σx uₓ, σz u_z, −σy u_y) ÷ (2 k); world
  normal n = (σx, σz, −σy) ÷ √3. The slab: the polygon's centroid o; the frame (e₁, e₂) of `Mesh.orthonormalFrame(n)`
  (MeshPlacement.swift:99; e₁ = n × h, e₂ = e₁ × n, so (e₂, e₁, n) is right-handed); outline (d·e₂, d·e₁) per point;
  `Mesh.extrusion(outline:depth: 0.03, caps: true)` centred on z = 0; each position mapped o + e₂ x + e₁ y + n z and
  each normal e₂ x + e₁ y + n z. A proper rotation, so closure and winding survive (scratch: every part closed).
- **Octant order** σx, σy, σz each in (+1, −1), nested x outermost: index 0 = (+,+,+) … 7 = (−,−,−). Facets of one
  radius in that order; radii ascending.
- **Bounds (model):** at most 6 radii and 28 facets per source; facet points 3 … 6; smallest kept area 0.024056,
  smallest edge 0.235702; the largest shells part is 612 vertices / 312 triangles (size 4 × 4 × 4, cell (0, 0, 0),
  λ 2, φ 7); every one of the 5,431 crest cells over the 515 witness settings lies on a drawn facet; the own cell at
  φ 0 (85 readings) has none.
- **Installed** (`8fdb4372d`): `crestShell` takes each octant's `distinctSlicePoints` and orders them with
  `hullOrdered` (the `slicePoints` seam composes the two); `probe-r2` printed `PROBE shells max-vertices=612
  max-triangles=312 radii=6 facets=28 crest-cells=32`, `PROBE facets points=3..6 min-area=0.024056
  min-edge=0.235702` and `PROBE crest cells=5431 on-facet=5431 own-phase0=85`, the model's values.

## D5 — Validation order and error mapping (FR-R03G1804-012)

Tier (0 … 3) → `WavefrontWeaverPuzzle.isBoard`'s order split by reason (WavefrontWeaverPuzzle.swift:67): "lists
count" (positions or phases count ≠ sources), then per source k in index order "cell k" (outside the lattice or on a
rock), "shared k" (equal to an earlier source's cell), "phase k" (outside 0 … 11), "anchored k" (an anchored source
off its start cell), "locked k" (a locked source off its start phase) → budget lookup (`FamilyBudget.round3`'s error
→ `.tier`) → records → per row parts and plan. The error is `WavefrontWeaverSceneError` with `reasonCode`
"r3-g18.scene" for every case; `.budget(tier:vertices:)` and `.mesh(part:reason:)` come through `SceneBudgetFailure`
and `SceneMeshBuild`. Eight refusals (SC-007 asks for at least seven, one per reason): tier −1 and 4, and one state
for each of the six board reasons; the tests hold nine refusal fixtures (the "cell k" reason twice: outside the
lattice and on a rock). **Validation equals `isBoard`** (analyze): on the refusal fixtures and on every
single-source change of the 100 starts, in catalog order, source order, then cells in `cells` order, then the six
cells one step past the lattice from the source's start cell (x −1, x s_x, y −1, y s_y, z −1, z s_z), then phases
−1 … 12 at the start cell (the other sources at their start): 7,582 changes, 2,848 boards, 4,734 refused (model
`is_board`, counted at analyze); `validate` passes exactly the boards and refuses the rest, compared without a mesh.

## D6 — Detail rows and budget (spec clarification 4)

Rows (bevel, sphere, tube sides, oscillator samples, ring segments): 0: 3, 6, 10, 24, 24; 1: 2, 5, 8, 18, 18; 2: 2, 4,
6, 12, 12; 3: 1, 3, 4, 8, 8. "Wave mathematics" budgets (BatchPlanner.swift:110–113): vertices 262,144 / 157,286 /
91,750 / 52,428, draw calls 48. Rules bound (12 synthetic parts on a 4 × 4 × 4 lattice: rocks cells 0 … 15, targets 16
… 23, forbidden 24 … 31, four anchored and locked sources, four copies of the largest shells part, 32 crest beads):
18,532 / 27,532, 12,436 / 16,780, 10,724 / 13,644, 6,604 / 6,796 (scratch equal). Largest part of the rules bound per
row (`derive.py`): rocks 6,080 at row 0 (3,392, 3,392 … 1,472); largest curriculum part per row 1,140, 636, 636, 306.
Curriculum: 800 scenes, 3 … 10 parts, row totals 552,009 / 367,969 / 298,593 / 180,017, strictly decreasing per scene,
0 step-downs (scratch equal). Step-down seam: ww-084 target at tier 0 with a 3,500-vertex budget steps to row 2
(3,247); with 2,000 it is refused `.budget(tier: 0, vertices: 2,085)`. Installed: `WavefrontSceneDetail.table`
holds these rows; `rulesBoundFitsEveryTier` asserts the four rules-bound rows, the largest parts 6,080 / 3,392 /
3,392 / 1,472 and the largest curriculum parts 1,140, 636, 636, 306; `overBudgetStepsDown` and
`tooSmallBudgetIsRefused` pass with the values above; `probe-r2` printed the rules-bound and row-sum lines with these
values.

## D7 — Cache (FR-R03G1804-010)

`WavefrontSceneCache`: the level-only meshes (ground, rocks, marks) per row in a dictionary (`levelBuilds` counts
them); source and shells parts in one `MeshCache(maxEntries: 128)` keyed `UInt64((((row · 2 + kind) · 4 + source) ·
64 + cellIndex) · 12 + phase)` with kind 0 source, 1 shells (distinct for every row 0 … 3, kind, source 0 … 3, cell
index 0 … 63, phase 0 … 11; 4 · 2 · 4 · 64 · 12 = 24,576 keys, largest 24,575). `partBuilds` = `MeshCache.misses`.
Model: 584 distinct (source, cell, phase) keys per row over the 100 witnesses (ww-099 the most, 12); at most 12 keys ×
2 parts × 4 rows = 96 < 128 entries. Each witness step changes exactly one source's key; the stepped source's shells
part is present before and after 377 times, appears or vanishes 17 times, absent both 21 times; the nodes part changes
273 times, marks records 211 times. Eviction seam `init(level:partCap:)` (cap 4 in
`sceneCacheEvictsOldestPastItsCap`). The step check compares meshes over all 415 steps, as spec §Replay strategy
states (analyze): one compile per witness state at tier 3 (515 compiles, 521,529 vertices; about 5.4 s at the
scratch sweep's rate of 1,398,588 vertices in 14.5 s), printed, never asserted. Installed: `partCapacity` 128;
`probe-r2` printed `PROBE cache_keys total 584` and `PROBE steps total=415 moves=285 turns=130 source-own=415
shells-both=377 shells-flip=17 shells-none=21 nodes=273 marks=211`. The step check's compiles (`witnessCompile`,
515 states at tier 3, one job per level in parallel) printed `scene-tests witness-compile-ms` 10,617.9 … 11,545.4 in
the four host scene runs, where they run beside the sweep, and 1,804.0 in `probe-r2`.

## D8 — Drawing and stills (spec §GL-still acceptance)

`WavefrontWeaverGeometryDrawing` is Photon Orchard's drawing (PhotonOrchardGeometryDrawing.swift, 196 lines, 11
public entries) with Wavefront Weaver's types and the six colours of the spec (scratch: the renamed copy compiles on
the host as an empty module; it is iOS-only and is first compiled for iOS at `build-experience`/`sim-27`). Stills:
ww-001, ww-021, ww-041, ww-061, ww-081 at their targets, tier 0, 256 × 256; still scenes (parts / vertices / cache keys
/ witness steps, `derive.py`): ww-001 5 / 1,653 / 2 / 1; ww-021 6 / 2,226 / 4 / 3; ww-041 5 / 1,312 / 4 / 3; ww-061
6 / 2,823 / 6 / 5; ww-081 10 / 4,569 / 10 / 7.

## D9 — CI group (clarify Q15)

Group c (ci.yml:315–316) keeps Wavefront Weaver. Its last local mirror took 350.2 s (`R03-G23-02.ci-mirror-c`);
R03-G17-04's took 343.8 s. The new scene suites add the sweep (about 15 … 22 s), the probe (about 20 … 30 s) and the
other scene tests: estimated 390 … 420 s, below the 432 s warning but close. Rule: `ci-mirror-c` above 432 s and up to
459 s passes with a recorded warning; above 459 s Wavefront Weaver moves to group d if `ci-mirror-d` with it stays
≤ 432 s, else to a new group e (`ci-mirror-e`), and `ci-mirror-c-r2` proves group c without it. Group d's last mirror
took 442.8 s (`R03-G16-05.ci-mirror-d`, exit 0, 2026-12-26, with R03-G16-05's look suites; R03-G16-04's was 396.3 s),
already above 432 s, so the move is expected to go to group e. **Group d skipped by arithmetic** (analyze): when
group d's latest recorded mirror over its current filter is already above 432 s, adding a game only adds suites,
so `ci-mirror-d` cannot stay ≤ 432 s and is not run; the tick names that record. If another gate opened group e
first (R03-G16-05's T-039 is conditional), the new group takes the next free letter and its check that letter's
name (`ci-mirror-f`). The move edits `ci.yml` with a dated comment in its own commit after the mirrors (the scene
commit is already made when `ci-mirror-c` runs on it). **Measured at implement:** `ci-mirror-c` alone on the
committed scene tree `8fdb4372d` (group c's filter re-read at ci.yml:316, 9 names, unchanged) exited 0 in 374.9 s,
below the 432 s warning, with the scene suites inside it (32 tests in 3 suites); Wavefront Weaver stays in group c,
`ci.yml` was not edited and rows 42 … 44 did not run; `ww-in-group-c` exit 0.

## D10 — Numeric stability

As plan §Numeric stability. The facet decision is exact integers (D4); positions are binary64 from integers divided by 2
k (λ ∈ {2, 3, 4, 6, 12} gives k ∈ {6, 4, 3, 2, 1} and 2 k ∈ {12, 8, 6, 4, 2}; divisions by 2, 4 and 8 are exact, by 6
and 12 correctly rounded, identically on every IEEE 754 platform), the centroid sum and division, the dot products and
the frame. `Mesh.orthonormalFrame` uses `abs`, cross products and `normalized` (one `sqrt`), all correctly rounded.
Tests compare positions within 1e-9 and digests bit for bit; the crest-cell check measures the cell centre's distance to
its facet plane (≤ 1e-9).

## D11 — Pins (RECORD rule)

The five scene digests (ww-001, ww-021, ww-041, ww-061, ww-081 at their targets, tier 0) start as "RECORD";
`digestsArePinned` (scene suite) prints `PROBE scene-digest <id> <hex>` and passes while a value is "RECORD";
`WavefrontWeaverPinSetTests.noDigestIsRecord` fails while any is "RECORD", so `host-scene` and `host-scene-a2` skip that
suite only. The lead writes them only when two exit-0 runs on one tree print equal values (each run's log holds
exactly five lines matching `^PROBE scene-digest ww-0[02468]1 [0-9a-f]{64}$`), then runs `host-scene-r2` and
`pin-set`. A simulator digest that differs from the pin fails `sim-27` or `sim-26`; the difference is traced to its
builder or libm call and fixed, never pinned per platform or compared with a tolerance. Scratch values (not pins; the
draft is not the installed code): ww-001 `682663d0…`, ww-021 `9660842a…`, ww-041 `c2c53a25…`, ww-061 `4237452e…`,
ww-081 `3c45d375…`; they show the digests are computable on the host and give agent C a cross-check if B's installed
compiler follows the contract exactly. **Pinned at implement** (T-025): `host-scene` and `host-scene-a2` (exit 0, 30
tests in 2 suites each) printed the same five values, equal to the scratch values above (ww-001 `682663d0…`, ww-021
`9660842a…`, ww-041 `c2c53a25…`, ww-061 `4237452e…`, ww-081 `3c45d375…`), and they were written into
`pinnedDigests`; `host-scene-r2` (31 tests in 3 suites), `pin-set` and `pin-set-r2` exit 0; `sim-27` and `sim-26`
printed the same five digests (5 of 5 on 3 of 3 platforms).

## D12 — Memory budget

At 64 bytes per CPU vertex and 12 per triangle (the snapshot's `Mesh` arrays): rules bound row 0 1,516,432 bytes;
largest curriculum scene (ww-084 target) 464,624 bytes; level-only parts at most 7,304 vertices and 11,212 triangles
(602,000 bytes). `MeshCache`'s byte measure (32 bytes per vertex, 4 per index): the largest source part (block body,
oscillator, block hand: 1,035 vertices, 1,656 triangles) 52,992 bytes; the largest shells part 23,328 bytes; 128
entries ≤ 6,782,976 bytes, below its 32 MiB cap. GPU copies (`MeshRenderer`: interleaved Float32 position and normal,
24 bytes per vertex, 4 per index, MeshRenderer.swift:115–118): rules bound row 0 775,152 bytes, ww-084 target 237,144
bytes. Installed: `rulesBoundFitsEveryTier` asserts the counts behind these figures at row 0 (rules bound 18,532 /
27,532 and 1,516,432 bytes; level-only 7,304 / 11,212; largest source part 1,035 / 1,656; largest shells part 612 /
312; T-021); they are stated, not measured on a device.

## D13 — Reasons that cannot fire on valid input (asserted; spec table)

| Reason | Argument | Test |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 18,532 at row 0, 6,604 at row 3 < 52,428 | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 scenes compile closed | `everyCurriculumLevelCompiles`, `everyPartIsClosed` |
| `Mesh.extrusion` refusals (facets) | ≥ 3 distinct points (exact), area ≥ 0.024056, edge ≥ 0.235702, depth 0.03 | `shellsFollowTheCrests` |
| `flatPrism` refusal (bed) | 4 points, margin 0.30, depth 0.10 > 0 | `latticeLayoutBed` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.05, 0.08, 0.18 > 0; segments ≥ 3; finite centres | `sourcesShowTheirDials` |
| `bevelledBox` clamp | bevels 0.06 < 0.16, 0.06 < 0.20, 0.02 < 0.045 | `sourcesShowTheirDials` |
| `Mesh.band` refusals | 0 < 0.30 < 0.40; −0.46 < −0.42; segments ≥ 4 | `marksFollowTheReadout` |
| `Mesh.tube` refusals | radius 0.025; N ≥ 8 distinct points on a circle of radius 0.30 | `sourcesShowTheirDials` |
| shells `.mesh(part: "shells <k>")` | radii and facets from the field's own arrival rule | `shellsFollowTheCrests` |
| `LatticeLayout` refusals | sides 1 … 4 and finite margin of a checked level | `latticeLayoutBed` |
| `Mesh.merged` `.budget`; empty merge | largest part of the rules bound 6,080 (rocks, row 0) < 262,144 (spec amendment A1: the spec wrote 1,035, the largest source part); rocks, shells and nodes built only when non-empty | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 12 items, each a valid mesh | `everySceneFitsItsTier` |
| cache eviction on a witness replay | 96 < 128 entries | `sceneCacheEvictsOldestPastItsCap` (cap seam 4) |

Installed: each of the fourteen rows maps to a named test of the installed scene suite (agent F, 14 of 14, T-022),
and every one passed in `host-scene`, `host-scene-a2` and `host-scene-r2`.

## D14 — Replay strategy (spec §Replay strategy)

Subset at tier 3, compiled twice and compared whole: the witnesses of the five still levels (24 states) and fx-small's
4-step witness (5 states), 29 states; the step check over all 415 witness steps; the cache against `compile` on all
four rows for the five still levels and the cube fixture; the 584 keys counted over all 100 witnesses (probe). Cost
bound for the other 491 states: 521,529 vertices at row 3 over all 515 witness settings (`derive.py`), about 4 s at
the scratch rate; printed at implement as `PROBE replay-all-ms` (split into `probeReplayAllCost` if the probe test
passes 30 s). **Measured at implement:** the joined probe test took 48.4 s at agent E's draft run, so
`probeReplayAllCost` is its own test; it compiles every one of the 515 witness states twice at tier 3 (1,030
compiles, each through a fresh `WavefrontSceneCache`, one after another) and compares them whole: `probe-r2` printed
`PROBE replay-all-ms 26624.6` and `replay-all states=515 equal=515 distinct=515 per-level-distinct=515`
(`host-scene-r3` 27,156.7 ms; `ci-mirror-c` 26,724.7 ms; simulator figures `sim-27` 25,603.6 ms, `sim-26` 27,568.9
ms). The estimate of about 4 s counted one compile per state at the scratch sweep's rate; the measured figure is
printed, never asserted. The step check (D7) compiles each of the 515 states once at tier 3 for its mesh comparison;
the 29-state subset is the one compiled twice and compared whole.

## Spec amendments found at plan (for analyze)

- **A1.** §Reasons that cannot fire, `Mesh.merged` row: "largest part 1,035" is the largest source part; the largest
  part of any scene is the rules bound's rocks part, 6,080 vertices at row 0 (largest curriculum part 1,140). The
  conclusion (< 262,144) stands.
- **A2.** §Nonfunctional guardrails: "a distinctness tolerance … in Swift" — the plan decides distinctness exactly in
  integers (D4), so no tolerance exists; the guardrail's intent (no float decides a facet) holds more strongly.
- **A3.** §Exit gates: the table is not the complete list; the plan adds 12 planned rows and the fallback rows (plan
  §Run-checks), and `script-tests-a/b/c` take `--timeout 900`.

## Analyze decisions (2026-12-26)

- **Commits:** the lift alone; the forwarding after `g1704-recorded` exits 0 (joined to the lift only if it already
  does at the lift install); the phase-1 probe has no commit of its own and joins the scene commit, as R03-G17-04's
  `c1b2ce99d` held its phase-1 probe.
- **`g1704-recorded`:** run once, after a hand read of the same pattern prints 1, as R03-G17-04 ran
  `g1604-recorded` (one record, exit 0).
- **Simulators:** `sim-27` and `sim-26` run as a parallel pair (owner ruling of 2026-11-14). R03-G17-04's pair took
  440.6 / 427.0 s, starting minutes after a foreign load of about 127 had timed out its `ci-mirror-a`; R03-G16-05's
  later pairs took 148.8 / 148.0 s and 139.4 / 139.3 s; the sequential rule of T-031 stays as the fallback.
- **`ww-core-unchanged-r2`:** the planned rerun of row 38 just before the seal, so the end state is a run-check.
- **End reconcile:** the lead edits the spec documents; a read-only agent may report mismatches, never edits.
- **`derive.py`:** at analyze it existed only in the plan step's session temporary folder; the lead copies it to
  `.autonomy/private/lead-scripts/g1804/` (git-ignored) and reruns it there before the briefs (derived digest
  `d3f26ce3…`, reproduced at analyze in 25.6 s).

## Measurements at implement

Elapsed times from the run-check records (`.autonomy/migration/checks/R03-G18-04.<name>.json`, every one exit 0,
2026-12-26) and printed values from their logs (`.autonomy/logs/migration/R03-G18-04.<name>.log`). Host figures are
the development Mac's; `sim-*` and `stills-*` figures are simulator figures, never device evidence.

| Check | Elapsed | Printed |
|---|---|---|
| `host-shared` | 10.0 s | 5 tests in 1 suite (0.015 s) |
| `documented-api`, `api` | 4.1 s, 0.5 s | "public declarations: 6519; undocumented: 0" |
| `type-check-scan-vc` | 8.3 s | no warning naming a `LatticeLayout` file |
| `host-visualcore-scenes` | 29.1 s | 831 tests in 82 suites (26.441 s) |
| `probe` (phase 1) | 29.1 s | 1 test in 1 suite (0.482 s); the 8 phase-1 lines equal to the model |
| `build-scene` | 11.2 s | exit 0 |
| `host-scene` | 38.4 s | 30 tests in 2 suites (24.594 s); `sweep-ms` 18,288.9; `witness-compile-ms` 11,545.4; `PROBE scene-compile-ms ww-084 262.499` (debug) |
| `host-scene-a2` | 32.8 s | 30 tests in 2 suites (24.430 s); 17,996.1; 11,030.1; 172.155 (debug) |
| `host-scene-r2` | 35.3 s | 31 tests in 3 suites (24.169 s); 17,787.5; 10,911.3; 157.561 (debug) |
| `pin-set` | 8.9 s | 1 test in 1 suite |
| `probe-r2` | 62.9 s | 2 tests in 1 suite (47.985 s; `piecesAndRulesBound` 21.360 s, `probeReplayAllCost` 26.624 s); 341 PROBE lines, 0 `PROBE error`; `PROBE replay-all-ms 26624.6`; `sweep-ms` 11,263.3; `witness-compile-ms` 1,804.0 |
| `no-layout-copy-ww` | 0.0 s | lists the compiler |
| `host-scene-r3` | 61.1 s | 32 tests in 3 suites (52.323 s); 18,375.0; 10,617.9; 290.062 (debug); `PROBE replay-all-ms 27156.7` |
| `pin-set-r2` | 8.8 s | 1 test in 1 suite |
| `ci-mirror-c` | 374.9 s | group c, 9 games; the Wavefront Weaver scene target 32 tests in 3 suites (51.885 s); `PROBE replay-all-ms 26724.7` |
| `build-experience` | 6.2 s | exit 0 |
| `sim-27` | 124.7 s | 32 tests in 3 suites (64.014 s) and 3 tests in 1 suite (0.831 s); five scene digests equal to the pins; `PROBE replay-all-ms 25603.6`; `sweep-ms` 30,120.7 |
| `sim-26` | 128.0 s | 32 tests in 3 suites (66.060 s) and 3 tests in 1 suite (0.953 s); five scene digests equal to the pins; `PROBE replay-all-ms 27568.9`; `sweep-ms` 29,351.5 |
| `stills-27`, `stills-26` | 12.5 s, 14.0 s | 3 tests in 1 suite each; five `PROBE still` lines each, equal across runtimes |
| `documented-decls` | 0.0 s | "public declarations: 292; undocumented: 0" |
| `type-check-scan` | 19.9 s | no long-expression warning in a Wavefront Weaver, Photon Orchard or `LatticeLayout` file |
| `compile-time` | 73.1 s | `PROBE scene-compile-ms ww-084 7.240` (release; under 50 ms, printed, never asserted) |
| `reference-1`, `reference-2` | 31.0 s, 33.0 s | exit 0 |
| `docs` | 0.7 s | exit 0 |
| `po-unchanged` | 128.1 s | Photon Orchard 31 tests in 3 suites (55.378 s), five pins |
| `po-pins`, `no-layout-copy-po`, `documented-decls-po`, `type-check-scan-po` | 0.0 s, 0.0 s, 0.0 s, 6.9 s | lines 243 … 247 equal; lists the compiler; 302 / 0; no warning |

Stills (tier 0, 256 × 256, both runtimes equal; `PROBE still-coverage` covered pixels, drawn 1.0, stray 0.0 each):
ww-001 10,806 `038c93f2…`, ww-021 10,022 `5d7b5a64…`, ww-041 11,188 `580287c9…`, ww-061 14,716 `b7b300db…`, ww-081
15,558 `f4d7eff9…` (SHA-256 of the PNG; the `SHA256SUMS` files list the same values).

## CI state at implement

Read 2026-12-26 with `gh run list` and `gh run view` (the planned `ci-read` run-check has not run; T-039 is open). The
gate's commits `64eb91fc1` … `76395e8b6` (lift, scene, mirror, experience, polish, docs, reference) are contained in
`05e09f506`, whose `ci` run 51985209407 ended with 9 jobs `success` (checks, simulator-build, app-build,
round03-host-tests a, b, d and e, round02-host-tests a and b) and 3 jobs cancelled by runner capacity ("The job was
not acquired by Runner of type hosted even after multiple attempts"): host-tests, round02-host-tests c and
round03-host-tests c (the job of group c, which holds Wavefront Weaver). `gh run rerun --failed` was requested on
2026-12-26; afterwards the run read `pending` with no job listed. By the owner ruling of 2026-12-26 ("dont wait on
ci, keep working") the CI read is deferred: group c's duration on CI is not read yet, and the local mirror stands at
374.9 s (`ci-mirror-c`). The device record commit `f8fd56483` and the forwarding commit `c2a675fc2` are not in that
run; the `ci` run of `c2a675fc2` (52013337912) ended `cancelled` after 16 s, so the forwarding has no CI result yet.
