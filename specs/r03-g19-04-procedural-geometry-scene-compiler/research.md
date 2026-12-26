# Research: R03-G19-04 — Pendulum Timeglass: procedural geometry scene compiler

Inputs: the clarified spec (Q1 … Q9, sessions of 2026-12-26); the independent model
`.autonomy/private/lead-scripts/g1904` (`run_all.py`, prediction digest
`a99cf75d3fd26af8873994085d0d3abac64ac01bd12b84add76ab23c589c3f97`, reproduced unchanged at this step, 26 of 26 pinned
facts) and its plan-step companion `derive.py` (imports `ptrules`, `ptfixtures` and `ptscene` unchanged; derived digest
`f1a6d69dc09f40483b13dc2a38685db659b9ad7e6079ae2dba7d8588adc81af3`; kept beside the model as
`.autonomy/private/lead-scripts/g1904/derive.py`, reproduced at the checklist); the code at `215989dc4`; the executed
plans of R03-G17-04 (the hue-glyph lift and Photon Orchard's scene) and R03-G16-04, and the latest scene plan
R03-G18-04. Every number below comes from the model, from `derive.py` or from committed code with its line; "scratch"
marks a value measured by the plan step's contract compile (a copy of `Packages/VisualCore`,
`Packages/VisualCoreRendering` and the three game folders of `Packages/ExperiencesRound03` outside the repository, with
a trimmed manifest; the repository was not changed). Reconciled with the installed code and the run-check records on
2026-12-26 (T-039): the lift commit `64756e575`, the scene commit `6b0fd7885`, the CI move commit `1c6db33e2` and the
experience in the working tree; values measured at implement are marked "installed" or "measured" and collected in
§Measurements at implement.

## D0 — Reuse audit, copy check and the lift (spec clarification 6, clarify Q7)

- **Lift.** `MeshOutline.glyphShape(_ shape: Int, circumradius: Double) throws(MeshError) -> [Vec2]` in
  `MeshOutline+HueGlyph.swift` (VisualCoreScenes): the body of `hueGlyph` (MeshOutline+HueGlyph.swift:22–33) keyed by
  `shape` instead of `glyph.shape`, the same four `polar` calls in the same order; `hueGlyph` becomes `try
  glyphShape(glyph.shape, circumradius: circumradius)`. Same operations, so bit-identical outlines (scratch:
  `equalsTheDirectPolarCalls` over shapes −1, 0 … 4 and `Int.max`, four radii; `hueGlyphForwardsBitForBit` over the 12
  hues; bit patterns compared).
- **Callers of `hueGlyph` today** (two, not one): Color Vaults' beacon outline (ColorVaultsSceneCompiler.swift:340) and
  Photon Orchard's badges (PhotonOrchardSceneCompiler.swift:468, plus its scene tests :916, :1596). Neither source is
  edited. Scratch with the forwarding: `ColorVaultsSceneTests` 61 tests in 6 suites pass (its five pins at
  ColorVaultsSceneTests.swift:202–206 and the look pin unchanged; 63.7 s of test time) and `PhotonOrchardSceneTests` 31
  tests in 3 suites pass (five pins at PhotonOrchardSceneTests.swift:243–247; 53.7 s). Spec amendment A2.
- **Why a lift and not `HueStep(wrapping: 3 k).glyph`.** `HueGlyph`'s initializer is internal (HueRing.swift:24), but a
  glyph of each shape is reachable as `HueStep(wrapping: 3 · s).glyph` (HueRing.swift:86, :123). A hue-free game that
  fakes hue steps to reach an outline would couple Pendulum Timeglass to the hue ring's numbering (shape = step ÷ 3);
  `glyphShape` names the outline by its shape. Spec amendment A2 corrects "cannot reach it".
- **Shared joiner (analyze A3).** Every integer list of the records (ground `W,n,H`, marks, window, echo positions) is
  joined by `CurriculumText.joined` (VisualCoreSimulation, CurriculumText.swift:60), as R03-G18-04 adopted it (its
  analyze A15); `TimeglassSceneText` keeps `flags(_:)` only and `PendulumTimeglassScene` gains the VisualCoreSimulation
  product. The public count is unchanged.
- **Not lifted (clarify Q7):** the motion-echo stack (built in the game; lifted when R03-G20-04 gives a second
  contract). The verdict ring and frame are `Mesh.band` calls; the cursor is a `Mesh.capsule` and `Mesh.sphere` calls;
  nothing else a second game would copy.
- **Copy check.** None of the new type names of the contract (`TimeglassPartKind`, `TimeglassColorRole`,
  `TimeglassEchoRecord`, `TimeglassPendulumRecord`, `TimeglassScenePart`, `TimeglassSceneDetail`,
  `PendulumTimeglassSceneError`, `TimeglassSceneSnapshot`, `PendulumTimeglassSceneCompiler`, `TimeglassSceneCache`,
  `PendulumTimeglassGeometryDrawing`, `glyphShape`) occurs in `Packages/` at `215989dc4`; `PendulumTimeglass/` holds
  `Core/` and `CoreTests/` only. The compiler holds no `MeshOutline.polar` call and no `Double.pi / 4` (checked by
  `no-glyph-copy-pt`).
- **API baseline:** +1 line, `VisualCoreScenes | func | public static func glyphShape(_ shape: Int, circumradius:
  Double) throws(MeshError) -> [Vec2]`, sorted between `glowBand` and `gridPoint` (:3794 and :3795 at `215989dc4`;
  :3797 and :3798 at `64eb91fc1`). Scratch `check_public_api.py --root <copy>`: "public declarations: 6517", "1 added,
  0 removed" (6,516 → 6,517 declarations, 6,517 → 6,518 file lines at `215989dc4`). R03-G18-04's lift (`64eb91fc1`,
  +3) made the committed baseline 6,519 declarations in 6,520 lines, so this gate's line gives 6,520 in 6,521 if
  nothing else lands first; totals are re-read at the install and the reviewed diff must stay +1 / −0 for this gate.
- **Installed** (lift commit `64756e575`, T-005 … T-007): `MeshOutline+HueGlyph.swift` has 52 lines with `glyphShape`
  declared at :40 and `hueGlyph` forwarding to it; `check_public_api.py --update` gave exactly +1 / −0, the line at
  :3798 between `glowBand` and `gridPoint` (6,520 → 6,521 file lines), and `api` printed "public declarations: 6520";
  `host-shared` "10 tests in 2 suites", `host-visualcore-scenes` "836 tests in 83 suites"; the adopters
  `cv-unchanged` "61 tests in 6 suites" and `po-unchanged` "31 tests in 3 suites" passed with their pin lines equal to
  the base (`cv-pins` :202–206, `po-pins` :243–247), `documented-decls-cv` 390 / 0 and `documented-decls-po` 302 / 0.
  `no-glyph-copy-pt` exited 0 on the committed compiler (no `polar(` and no `Double.pi / 4`). R03-G20-03's lift
  (`b7ab43820`, +2) later made the baseline 6,522 declarations.

## D1 — Layout (spec clarification 1)

Pitch 1 along the line: X(x) = x − (W − 1) ÷ 2 (`lineX`); tick t at z_t = 0.20 − 0.5 t (`tickZ`); the present plane z
1.0; the dials at z 2.40, dial k at X = k − (n − 1) ÷ 2. The bed: outline (−h, −3.10), (h, −3.10), (h, b), (−h, b) with
h = max(W, n) ÷ 2 + 0.30 and b = 0.22 + 0.5 H, `Mesh.flatPrism(depth: 0.10, centre: (0, 0.05, 0))`; `laidFlat` maps
outline y to world −z, so the bed spans z −(0.22 + 0.5 H) … 3.10 and y 0 … 0.10 (MeshPlacement.swift:31–61). Heights:
badges and rails on the bed (y 0.10 … 0.14), dial sectors from y 0.10 (0.06 or 0.18 tall), echoes and the cursor at y
0.30, shadows 0.145 … 0.16, bobs at 0.62, pivots at 1.84, the beam 1.84 … 1.96 (lowest y 0, highest 1.96: the bed's
bottom and the beam's top). The bounding sphere is `MeshBounds.sphere(enclosing:)`; scratch radii of the five stills:
pt-001 4.853, pt-021 6.563, pt-041 6.809, pt-061 6.563, pt-081 10.270. Installed: `probe-r2` prints `PROBE bounds
lowest-y=0 highest-y=1.96 radius-min=4.853 radius-max=10.270`, equal to the scratch extremes (the probe prints only
the smallest and the largest radius).

## D2 — Part meshes (spec clarification 2)

Nine kinds in scene order: ground 0, frame 0, marks 0, window 0, dial 0 … n − 1, echoes 0 … n − 1, pendulum 0 … n − 1,
cursor 0, verdict 0 (only when `physicalJudge` is synced or contact). The 15 pieces (seven single shapes, two dials,
two echoes and four glyphs; vertices / triangles; model, scratch and the installed builders equal on all four rows,
printed by `probe` through phase 1's inline builders and by `probe-r2` through `pieceMeshes(row:)`; names are the
probe's):

| Piece | Row 0 | Row 1 | Row 2 | Row 3 |
|---|---|---|---|---|
| `bed` (flat prism of 4 points) | 24 / 12 | 24 / 12 | 24 / 12 | 24 / 12 |
| `box` (bevelled: beam, rail, locked bob) | 380 / 588 | 212 / 300 | 212 / 300 | 92 / 108 |
| `free-bob` (sphere 0.22) | 145 / 264 | 101 / 180 | 65 / 112 | 37 / 60 |
| `capsule` (rod, cursor) | 44 / 72 | 44 / 72 | 22 / 32 | 22 / 32 |
| `shadow` (band, inner 0) | 52 / 96 | 40 / 72 | 28 / 48 | 20 / 32 |
| `synced-ring` (band 0.16 … 0.21) | 125 / 192 | 95 / 144 | 65 / 96 | 45 / 64 |
| `contact-frame` (band, 4 segments) | 25 / 32 | 25 / 32 | 25 / 32 | 25 / 32 |
| `dial-3` / `dial-8` (sector ring) | 252 / 156, 672 / 416 | 180 / 108, 480 / 288 | 144 / 84, 384 / 224 | 108 / 60, 288 / 160 |
| `echo-sphere` (0.12) / `echo-box` (0.20, bevel 0) | 37 / 60, 24 / 12 | 37 / 60, 24 / 12 | 17 / 24, 24 / 12 | 17 / 24, 24 / 12 |
| `glyph-0` … `glyph-3` (12-gon, triangle, square, diamond) | 72 / 44, 18 / 8, 24 / 12, 24 / 12 | same | same | same |

Builders (all shared, unchanged): `Mesh.flatPrism` (MeshPlacement.swift:58), `Mesh.extrusion` (MeshShapes.swift:160),
`Mesh.bevelledBox` (MeshShapes.swift:366), `Mesh.dialMark` (MeshPlacement+DialMark.swift:23), `Mesh.sphere`
(MeshPlacement.swift:121), `Mesh.capsule` (:144), `Mesh.band` (:77), `Mesh.sectorRing`
(MeshPlacement+SectorRing.swift:26), `Mesh.merged`, `Mesh.translated(by:)`, the lifted `MeshOutline.glyphShape`.
Placements (contract §3 constants):

- frame: one `bevelledBox` (W + 0.40) × 0.12 × 0.12, bevel 0.03, at (0, 1.90, 1.0) (the beam of every pivot);
- marks: per pendulum k a flat prism of `glyphShape(k, 0.30)`, depth 0.04, centre (X(m_k), 0.12, 1.0);
- window: one bevelled box (W + 0.20) × 0.04 × 0.08, bevel 0.015, at (0, 0.12, z_first), a second at z_last when
  first < last;
- dial k: `sectorRing(around: (X_k, 0.10, 2.40), inner: 0.22, outer: 0.40, heights: 0.18 held / 0.06 free per slot,
  share: 0.8, firstSpoke: 0, steps: arc)` and a flat prism of `glyphShape(k, 0.16)`, depth 0.04, at (X_k, 0.12, 2.40);
- echoes k: per tick t `dialMark(at: (X(x_k(t)), 0.30, z_t), adjustable: !held(t), radius: 0.12, cubeSize: 0.20,
  cubeBevel: 0, …)`, held(0) false, held(t) = `TimeglassTick.held[k]` of tick t (slot (t − 1) mod L);
- pendulum k: shadow `band(inner: 0, outer: 0.24, bottom: 0.145, top: 0.16)` moved by (X(x), 0, 1.0); rod
  `capsule(from: (X(p_k), 1.84, 1.0), to: (X(x), 0.62, 1.0), radius: 0.03)`; bob `dialMark(at: (X(x), 0.62, 1.0),
  adjustable: !locked, radius: 0.22, cubeSize: 0.36, cubeBevel: 0.06, …)`; tag `extrusion(glyphShape(k, 0.10), depth:
  0.03)` moved by (X(x), 0.62, 1.245);
- cursor: `capsule(from: (−(W ÷ 2 + 0.10), 0.30, z_s), to: (W ÷ 2 + 0.10, 0.30, z_s), radius: 0.025)` and per dial k a
  sphere of radius 0.05 (echo segments) at (X_k + 0.55 sin θ, 0.16, 2.40 − 0.55 cos θ), θ = 2π (s mod L) ÷ L;
- verdict: synced at t, per pendulum `band(0.16, 0.21, −0.03, 0.03, ring segments)` moved to (X(m_k), 0.30, z_t);
  contact at t, one such band with 4 segments at (S ÷ 2 − (W − 1) ÷ 2, 0.30, z) with S = x_i(t) + x_j(t), z = z_t for a
  shared position and (z_{t−1} + z_t) ÷ 2 for a swap (`BodyContact.swapped`, BodyContact.swift:18, of tick t's
  `TimeglassTick.contact`).

Spoke 0 of the sector ring points to −z and spokes run clockwise from above (MeshPlacement+SectorRing.swift:11–13), so
sector j is slot j and the pointer of slot s sits on spoke s. Shapes merged into one part never share a position
(model gaps: echoes 0.26, tag 0.01, shadow 0.24, dial glyph 0.06; every rod vertex within 0.03 of the pivot or the bob
centre); shapes of different parts may interpenetrate. A dial pointer at θ = π/2 reaches X_k + 0.60, the next dial's
sector edge X_{k+1} − 0.40 (touching in plan at most; different parts, allowed).

## D3 — Records and digest (spec clarification 5)

Per part records as the spec states; the dial reads the board's holds directly (a board is already normalized:
`isBoard`'s checks imply `PendulumTimeglassRun.normalized` returns it unchanged, Run.swift:419, so no internal Core
function is needed). `recordsText` = per part "<kind> <index> <records>\n", "readout <hex>\n", "judgement <text>\n";
`recordsDigest` = `StableHash.sha256Hex` of it; `digest` hashes "pt-scene 1\n<tier> <detailTier>\n", per part "<kind>
<index> <mesh digest> <records>\n" and the same two closing lines. Model and scratch values: the 200 curriculum records
texts at the focus tick in catalog order, start before target:
`616bd19971dd9c7750c04dd2798833c7cda69d5a18dd5162038b69e8426762e5`;
the counts text (per scene "<id> <start|target> <kinds> <v0> <t0> … <v3> <t3>\n", kinds g, f, m, w, d<k>, e<k>, p<k>,
c, v; `derive.py`): `ab655c67c607b4d1385a616d8d068794fd551910936e1773066ff38e7655c28c` (first line `pt-001 start
g,f,m,w,d0,e0,p0,c 1897 2648 1457 1932 1101 1312 801 844`). Still targets: pt-001 `c14dd812…`, pt-021 `8b1dd4bb…`,
pt-041 `ddfab9a5…`, pt-061 `f443e5da…`, pt-081 `a22dc984…`; pt-093 target `648d50aa…`; pt-011 start `cdef33b0…`;
fixtures fx-small start `295620c3…`, solution `1818e8ca…`, cx-swap start `a48d2960…`, cx-after solution `fc1ef2b1…`,
wide start `0f5fc4f6…` (all reproduced by the scratch draft). Installed (`probe-r2`): `PROBE records_digest` and
`PROBE counts_digest` print the two full digests above, and every `PROBE scene` records prefix named here is equal to
the model's.

## D4 — The run as geometry (spec clarification 3)

One `PendulumTimeglassRun.readout(level, schedule)` (Run.swift:137) per snapshot gives every tick's positions, held
flags and first contact; the records and every echo, pendulum, cursor and verdict placement are read from it. The
verdict is `readout.judgement` (equal to `physicalJudge`, Run.swift:162; never `impossible`); the judgement text is
`judge(level, schedule).canonicalText` (Run.swift:153) and the readout line `readoutHash` (Run.swift:268). A pendulum's
run depends only on its own holds (Run.swift:360–389: each bob steps alone), so dial k and echoes k are functions of
(level, k, slot flags) and are cached by them (D7).

## D5 — Validation order and error mapping (FR-R03G1904-012)

Tier (0 … 3) → tick (0 … horizon) → `PendulumTimeglassPuzzle.isBoard`'s checks split by reason in its order
(PendulumTimeglassPuzzle.swift:67–85): "slots" (slot count ≠ loop), then per slot s in order "slot <s>" (a hold list
not strictly ascending or an index outside 0 ..< n), then per locked pendulum k in the level's order "locked <k>"
(held in a slot other than its start holds or missing one) → budget lookup (`FamilyBudget.round3(.temporalPuzzles,
tier:)`; its error → `.tier`) → records → per row parts and plan. `PendulumTimeglassSceneError` with `reasonCode`
"r3-g19.scene" for every case. Scratch refusals: `tier(4)`, `tick(17)` (fx-small, horizon 16), `schedule(reason:
"slots")`, `"slot 0"` ([[1, 0], …]), `"slot 1"` ([[], [3], …]), `"locked 1"` (r03-g19-locked with empty holds).
Installed: `boardReason(_:_:)` returns these reasons in this order (PendulumTimeglassSceneCompiler.swift:196–214) and
`refusals` passes in every `host-scene*` run.
SC-007 asks for at least five; `refusals` has eight cases (tier −1 and 4, tick −1 and H + 1, "slots", "slot 0" not
strictly ascending, "slot 1" naming no pendulum, "locked 1"; analyze A4), and a refused snapshot leaves a fresh cache's
`levelBuilds` and `partBuilds` at 0. Population (analyze A5, R03-G18-04 analyze A5's shape): per curriculum start and
slot s, slot s replaced by each ascending subset of 0 ..< n, by `[n]` and by `[0, 0]`, plus each start with one slot
more and one fewer: 3,428 schedules, 1,354 boards and 2,074 refused ("slots" 200, "slot <s>" 694, "locked <k>" 1,180;
57 levels have a locked pendulum), counted at analyze from the stored curriculum (`refusal_population.py` beside the
model); `boardReason` must be nil exactly where `isBoard` holds.

## D6 — Detail rows and budget (spec clarification 4)

Rows (bevel, sphere, capsule, ring, arc steps, echo segments): 0: 3, 6, 3, 24, 6, 3; 1: 2, 5, 3, 18, 4, 3; 2: 2, 4, 2,
12, 3, 2; 3: 1, 3, 2, 8, 2, 2. "Temporal puzzles" budgets (BatchPlanner.swift:118–121): vertices 196,608 / 117,964 /
68,812 / 39,321, draw calls 48, instances 4,096 / 2,457 / 1,433 / 819. Curriculum (800 scenes): row totals 707,161 /
535,273 / 424,769 / 312,833, strictly decreasing per scene, 0 step-downs, 8 … 18 parts, 119 verdict parts of 200 at
row 0 (scratch equal). Every tick 0 … H of the 200 schedules at row 3: 1,548 scenes, largest 3,032 (scratch equal).
Installed (`probe-r2`): `PROBE rows_sum` 707,161 / 535,273 / 424,769 / 312,833, `PROBE largest` pt-093 target 6,726 /
5,150 / 4,040 / 3,032, `PROBE least` pt-011 start 1,638 / 1,198 / 982 / 682, `PROBE verdicts parts=119 of=200` and
`PROBE every_tick scenes=1548 largest-row3=3032`, all equal to the model.

**Rules bound (attained by synthetic parts, `rulesBoundParts(row:)`, 18 parts):** vertices 24,535 / 22,547 / 15,477 /
14,233 (model and scratch equal); triangles 36,488 / 33,876 / **9,688 / 8,036** (scratch; `derive.py` equal). The
specify model's triangle column 15,496 / 13,844 for rows 2 and 3 took, per echo, the box's 24 vertices with the sphere's
24 triangles (`max` per component, ptscene.py `rules_bound`), which no single shape has; the attained bound uses 121
boxes (24 / 12 each). Vertices, which decide the budget, are unchanged. Spec amendment A1. Installed: `probe`
(phase 1) and `probe-r2` print `PROBE rules_bound` 24,535 / 36,488, 22,547 / 33,876, 15,477 / 9,688 and 14,233 /
8,036 with `parts=18`. The triangle column is that
scene's, not a triangle maximum: with sphere echoes a legal scene at rows 2 and 3 holds up to 15,496 / 13,844 triangles
(12,089 / 10,845 vertices); no tier budget counts triangles and the memory bound (D12) is row 0's, where the sphere echo
has the most vertices and triangles (959,648 and 860,208 CPU bytes < 2,008,096). Largest part per row (an echo stack of
121 shapes), vertices / triangles: 4,477 / 7,260 at rows 0 and 1 (spheres), 2,904 / 1,452 at rows 2 and 3 (boxes); the
probe's `largest=` prints the vertices (analyze A14).

Step-down seam (scratch): pt-093 target at tier 0 with a 5,000-vertex budget steps to row 2 (4,040); with 3,000 it is
refused `.budget(tier: 0, vertices: 3032)`. Installed: `overBudgetStepsDown` and `tooSmallBudgetIsRefused` pass in
every `host-scene*` run.

## D7 — Cache (FR-R03G1904-010)

`TimeglassSceneCache`: the level-only meshes (ground, frame, marks, window) per row in a dictionary (`levelBuilds`);
dial, echoes and pendulum parts in one `MeshCache(maxEntries: 256)` (MeshCache.swift:21; default 32 MiB byte cap)
keyed `UInt64(((row · 3 + kind) · 4 + pendulum) · 256 + value)`, kind 0 dial, 1 echoes, 2 pendulum; value the slot-flag
mask (bit s set when slot s holds the pendulum; L ≤ 8, so < 256) for dial and echoes, the position (0 … 23) for the
pendulum. Distinct for every row 0 … 3, kind, pendulum 0 … 3 and value; largest key 12,287. The cursor and the verdict
are built per snapshot (they depend on the tick and the judgement; at most 1,025 and 500 vertices at row 0).
`partBuilds` = `MeshCache.misses`. Model and scratch: over the 466 witness settings at their focus ticks 1,795
distinct keys per row in total, at most 38 per level (pt-081 and pt-100); 38 × 4 rows = 152 < 256 entries. Step check
at the window's first tick over all 366 witness steps (scratch equal to the model): dial 366, echoes 366, pendulum 343,
verdict 159, every other part 0, and only the toggled pendulum's dial, echoes and pendulum; computed once per process as
the scene tests' `stepRows` (analyze A1). A new tick adds only (pendulum, position) keys not seen before
(`cacheEqualsCompileAndCountsPartBuilds`, analyze A11). Installed (`probe-r2`): `PROBE cache_keys total 1795`
(pt-081 and pt-100 38) and `PROBE steps total=366 dial=366 echoes=366 pendulum=343 verdict=159 other=0`, equal to
the model. As installed, `stepRows` names a part as changed when it is present in only one of the two scenes or its
mesh or its records differ (`changedParts`, PendulumTimeglassSceneTests.swift:669–685); the counts above are that
rule's (contract §6 says so since the reconcile). Eviction seam
`init(level:partCap:)` (cap 4 in `sceneCacheEvictsOldestPastItsCap`). Bytes: largest cached curriculum part 27,136
(scratch `Mesh.byteSize`, MeshCache.swift:8: 12 + 12 + 8 bytes per vertex, 4 per index); rules bound 230,384 (an echo
stack of 121 spheres at row 0); 256 such entries would exceed the 32 MiB cap (58,978,304 bytes), so under the rules
the byte cap evicts first, while the curriculum's 152 entries stay ≤ 4,124,672 bytes.

## D8 — Drawing and stills (spec §GL-still acceptance)

`PendulumTimeglassGeometryDrawing` is Photon Orchard's drawing (PhotonOrchardGeometryDrawing.swift, 196 lines, 11 public
entries) with Pendulum Timeglass's types and the nine colours of the spec (scratch: the renamed copy compiles on the
host as an empty module; it is iOS-only and first compiled for iOS at `sim-27`). Installed (T-029, d1af1c0ca):
`PendulumTimeglassGeometryDrawing.swift` 206 lines over the shared `PartMeshDrawing<TimeglassPartKey>`, 11 public lines;
`PendulumTimeglassStillTests.swift` 215 lines, 3 tests; `build-experience` exit 0 (6.4 s, host build with tests). iOS
runs: `sim-27` (147.8 s) and `sim-26` (134.4 s), run as a parallel pair, exit 0 each: "34 tests in 3 suites" and "3
tests in 1 suite", the five scene digests equal to the host pins (5 of 5 on 3 of 3 platforms). Stills: pt-001, pt-021,
pt-041, pt-061, pt-081 at their target schedules and synchronizing ticks (10, 5, 10, 5, 5), tier 0, 256 × 256; still
scenes (parts / vertices / cache keys / witness steps, `derive.py`; the installed `PROBE still_scene` lines of
`probe-r2` are equal): pt-001 9 / 1,892 / 9 / 2; pt-021 12 / 3,151 / 12 / 2; pt-041 12 / 3,144 / 15 / 3; pt-061 15 /
4,864 / 22 / 4; pt-081 18 / 5,165 / 38 / 9. Stills: `stills-27` and `stills-26` exit 0, coverage drawn 1.0 and stray 0.0
on every still (covered pixels 8,640, 7,778, 9,141, 7,786 and 5,114 on iOS 27.2); hashes pt-001 8a5b6938…, pt-021
99011f46…, pt-041 e6bda28b…, pt-061 643c240f…, pt-081 759e9510…, equal across runtimes; `stills-compare` worst 0/255
(limit 2/255), both `SHA256SUMS` ok. Scale: the authored camera stands 2.2 r from the centre with a field of view of π/3
(SphereFraming.swift:72–79), so 256 px span about 2.54 r: about 20.8 px per world unit for pt-001 (r 4.853) and 9.8 for
pt-081 (r 10.270). The rod (0.06) spans 0.6 … 1.2 px, the cursor (0.05) 0.5 … 1.0 px, an echo (0.20 … 0.24) about 2 px
or more (a box echo of pt-081 1.96 px); coverage compares the GL frame with the CPU projection of the same meshes, so
sub-pixel shapes count alike on both sides.

## D9 — CI group (clarify Q9)

**Result: Pendulum Timeglass moved from group c to a new group e** (T-026, 2026-12-26; measured, not predicted).

Planned: group c (ci.yml:315–316) keeps Pendulum Timeglass unless the mirror rule moves it. Last local mirrors before
this gate: 350.2 s (`R03-G23-02.ci-mirror-c`), 343.8 s (`R03-G17-04.ci-mirror-c`). Adding Photon Orchard's scene
suites to group a moved its mirror from 276.3 s (`R03-G23-02.ci-mirror-a-before`) to 342.8 … 379.7 s; Pendulum
Timeglass's suites are of the same size (sweep about 7 s in parallel, the tick sweep, the probe), and R03-G18-04
planned Wavefront Weaver's in group c too. Estimate at plan: group c with both 470 … 520 s, above the 459 s move line;
with Pendulum Timeglass alone 410 … 440 s. Measured at analyze: R03-G18-04's mirror with Wavefront Weaver's scene
suites took 374.9 s (`R03-G18-04.ci-mirror-c`, exit 0, no move; +24.7 s over 350.2 s), so the estimate with Pendulum
Timeglass's suites added became 400 … 460 s (analyze A16). Rule (Q9): `ci-mirror-c` on the committed scene tree before
the scene commit is pushed; above 432 s and up to 459 s a recorded warning; above 459 s Pendulum Timeglass moves to
group e (created by whichever gate needs it first, a dated `ci.yml` comment in its own commit after the scene commit;
R03-G18-04 analyze A18; analyze A7), proven by `ci-mirror-e` and `ci-mirror-c-r2` before either commit is pushed.

Measured (the three figures, run-check `elapsed_seconds`, each exit 0):

- `ci-mirror-c` on the committed scene tree (`6b0fd7885`; group c's filter re-read at ci.yml:316, nine games):
  **465.4 s**, above the 459 s move line. In its log Pendulum Timeglass's scene target ran "34 tests in 3 suites" in
  96.4 s and its core target "170 tests in 10 suites" in 39.8 s (`PendulumTimeglassProbeTests` 39.8 s,
  `PendulumTimeglassCurriculumTests` 27.0 s).
- The move: a new matrix entry `- group: e` with the filter `'PendulumTimeglass'` and a dated comment in the
  `round03-host-tests` job, its own commit `1c6db33e2` after the scene commit; group c's filter loses
  `PendulumTimeglass`; groups a, b and d are unchanged (group d's latest mirror, 442.8 s, is above 432 s).
- `ci-mirror-e` (`--filter 'PendulumTimeglass'`) on the committed move: **143.3 s**.
- `ci-mirror-c-r2` (`'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|TimeLockLabyrinth|`
  `PhaseGarden|MoireObservatory'`, one argument): **331.6 s**.

Both are below 432 s; the records were committed (`a3ea8d45c`) and the scene and move commits are on `origin/main`.
`pt-in-group-c` (T-031) is not run; its tick names the reviewed `ci.yml` diff. R03-G20-03 later
measured group c at 350.2 s on the same filter (`R03-G20-03.ci-mirror-c`, no move). The CI duration of group e is read
at T-037 (§CI state at implement).

## D10 — Numeric stability

Integer records only (positions, held and slot flags, locks, marks, tick and slot, verdict, readout hash, judgement).
Positions are binary64 from integers and decimal constants: X(x) = x − (W − 1) ÷ 2 (a half-integer or integer,
exact), z_t = 0.20 − 0.5 t (one correctly rounded subtraction), the swap midpoint (z_{t−1} + z_t) ÷ 2, the pointer's
`sin` and `cos` of 2π s ÷ L (libm; the shared builders already use libm `cos`/`sin` in spheres, capsules, bands and
sector rings, equal on the host, iOS 27.2 and 26.5 in every earlier round-three scene). `Mesh.capsule`'s frame uses
`orthonormalFrame` (one `sqrt`). No float decides a position, hold, contact or verdict. Tests compare positions within
1e-9 and the five scene digests bit for bit.

## D11 — Pins (RECORD rule)

The five scene digests (pt-001, pt-021, pt-041, pt-061, pt-081 at their targets and synchronizing ticks, tier 0) start
as "RECORD"; `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and passes while a value is "RECORD";
`PendulumTimeglassPinSetTests.noDigestIsRecord` fails while any is "RECORD", so `host-scene` and `host-scene-a2` skip
that suite only. The lead writes them only when two exit-0 runs on one tree print equal values (each log holds exactly
five lines matching `^PROBE scene-digest pt-0[02468]1 [0-9a-f]{64}$`), then runs `host-scene-r2` and `pin-set`. A
simulator digest that differs fails `sim-27` or `sim-26`; the difference is traced to its builder or libm call, never
pinned per platform. Scratch values (not pins; the draft is not the installed code): pt-001 `ef0263e5…`, pt-021
`c67f099c…`, pt-041 `ace6f955…`, pt-061 `438ede83…`, pt-081 `36fb7c02…`; they give agent C a cross-check if B's
compiler follows the contract exactly (any changed constant, expression order or merge order changes them).

**Pinned (T-023, 2026-12-26).** `host-scene` and `host-scene-a2` exited 0 ("Test run with 32 tests in 2 suites",
85.9 s and 85.0 s of test time), and each log held exactly five matching lines with equal values, which equal the
scratch values above. The lead wrote them into `PendulumTimeglassSceneTests.pinnedDigests`:

| Id | Pinned scene digest (tier 0, target schedule, focus tick) |
|---|---|
| pt-001 (tick 10) | `ef0263e5aba7814379f9e1b09eace6aa15b8aa1bdb8243e4cd868d46c96d9be1` |
| pt-021 (tick 5) | `c67f099c71b0c60829376435c704bb2d7d50aa48310590463d5a1c888277e001` |
| pt-041 (tick 10) | `ace6f95595785d4b72f40187ece3c0fa7b4df3428f0cefc7ef288cd7f7308b26` |
| pt-061 (tick 5) | `438ede838cc7cde35e118d0c54444397f0ed04f76f999730f8640f476a9e93e7` |
| pt-081 (tick 5) | `36fb7c02bccf310dbc70a6b358f38e2fa59d5e89102728ce02404826485e4d94` |

`host-scene-r2` ("33 tests in 3 suites") and `pin-set` ("1 test in 1 suite") passed with them; after the phase-2
probe `host-scene-r3` ("34 tests in 3 suites") and `pin-set-r2` passed, and the same five values were printed by all
four host runs and by `ci-mirror-c` and `ci-mirror-e`. No pushed commit held "RECORD" (scene commit `6b0fd7885`).
Simulators: `sim-27` and `sim-26` printed the five digests equal to the host pins (5 of 5 on 3 of 3 platforms).

## D12 — Memory budget

Installed (`probe-r2`): `PROBE memory bound-cpu=2008096 bound-gpu=1026696 largest-part-bytes=27136
bound-part-bytes=230384`, equal to the figures below; the test file asserts the counts (T-019).

At 64 bytes per CPU vertex and 12 per triangle (the snapshot's `Mesh` arrays): rules bound row 0 2,008,096 bytes;
largest curriculum scene (pt-093 target, 6,726 / 8,084) 527,472 bytes; level-only parts at most 1,302 vertices and
1,852 triangles at row 0 over the curriculum. GPU copies (`MeshRenderer`: 24 bytes per vertex, 4 per index):
rules bound row 0 1,026,696 bytes, pt-093 target 258,432 bytes. Cache: D7. Arithmetic only; device memory waits for
ImplementationLock-100.

## D13 — Reasons that cannot fire on valid input (asserted; spec table)

| Reason | Argument | Test |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 24,535 at row 0 < 39,321 (tier 3) | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | 800 focus scenes and 1,548 tick scenes compile closed (scratch) | `everyCurriculumLevelCompiles`, `everyTickCompiles`, `everyPartIsClosed` |
| `flatPrism` / `extrusion` refusals | 4, 3 or 12 distinct points of positive area; depths 0.10, 0.04, 0.03 | `marksAndDialsShowTheGlyphs` |
| `sectorRing` refusals | L ≥ 2, heights 0.06 / 0.18, share 0.8, first spoke 0, 0 < 0.22 < 0.40 | `dialsFollowTheSchedule` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.05, 0.12, 0.22; segments ≥ 2; finite centres | `echoesFollowTheRun`, `pendulumsHangAtTheTick` |
| `bevelledBox` clamp | bevels 0.03 < 0.06, 0.015 < 0.02, 0.06 < 0.18; echo box radius 0 | `pendulumsHangAtTheTick` |
| `Mesh.capsule` refusals | radii 0.03, 0.025; segments ≥ 2; rod ≥ 1.22, cursor ≥ 2.2 long | `pendulumsHangAtTheTick`, `cursorMarksTheTick` |
| `Mesh.band` refusals | inner 0 or 0.16 < outer 0.24 or 0.21; bottom < top; segments ≥ 4 | `verdictFollowsThePhysicalJudge` |
| `glyphShape` refusal (lift) | circumradius 0.30, 0.16, 0.10 finite and > 0 | `glyphShapeMatchesHueGlyph` |
| `Mesh.merged` `.budget`; empty merge | largest part 4,477 vertices / 21,780 indices < `MeshBudget.default` 262,144 / 1,572,864 (MeshBuilder.swift:13); every merge has ≥ 1 shape (n ≥ 1, H ≥ 1) | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; the table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 18 items, each a valid mesh | `everySceneFitsItsTier` |
| cache eviction on a witness replay | 152 < 256 entries; ≤ 4,124,672 bytes < 32 MiB | `sceneCacheEvictsOldestPastItsCap` |
| `cacheFailure` (`.mesh` through `MeshCache`) | the cached builders' refusals above cannot fire | `cacheEqualsCompileAndCountsPartBuilds` |

Installed: each row's test exists in PendulumTimeglassSceneTests.swift, one function each (T-020, 14 of 14), and
passes in `host-scene`, `host-scene-a2`, `host-scene-r2` and `host-scene-r3`; the 800 focus and 1,548 tick scenes
compile closed in the installed compiler (no `PROBE error` in `probe-r2`).

## D14 — Replay strategy and test cost (spec §Replay strategy)

Subset at tier 3, compiled twice and compared whole: the witnesses of the five still levels (25 schedules) and
fx-small's three-toggle path (4 schedules), 29; the step check over all 366 witness steps at the window's first tick,
row 0; the cache against `compile` on all four rows for the five still levels and `r03-g19-wide`; the 1,795 keys over
all 100 witnesses (the shared `promisedProbeLines`, printed by the probe). Cost bound for the other 441 schedules:
813,161 vertices at row 3 over all 466 witness settings (`derive.py`), printed at implement as `PROBE replay-all-ms`
(466 compiles at tier 3, serially and once each; about 8 … 15 s at the scratch's 18 ms per debug compile; R03-G18-04's
two-compile replay of 515 states took 26.6 s; analyze A1).

Measured in the scratch draft (debug, host, 2026-12-26; not evidence): 800 focus scenes serially 31.7 s (above the
30 s per-test rule), in parallel (`DispatchQueue.concurrentPerform`, 200 schedules × 4 tiers) 6.7 s; the 1,548 tick
scenes, the 466-state cache run and the 732 step-check compiles serially 50.1 s together; pt-093 target at tier 0 best
of five 59.2 ms (debug; `compile-time` measures release). Hence: the sweep, the tick sweep and the step check
(`stepRows`) are each computed once per process in parallel (`static let`), the cache walk runs once inside
`promisedProbeLines` (printed by the probe's `probeCacheAndSteps`), and no test re-runs them (analyze A1).

Measured at implement (2026-12-26): `probe-r2` printed `PROBE replay-all-ms 7152.9` and `replay-all settings=466
failed=0 vertices=813161` (the model's 813,161), inside the 8 … 15 s estimate; the same test printed 11,215.7 ms in
`host-scene-r3`, 11,536.3 ms in `ci-mirror-c` and 11,385.0 ms in `ci-mirror-e`, where it shares the machine with the
other targets' tests. The 29-schedule subset passes in `replayGivesOneDigestPerSchedule`. The shared walks' times are
in §Measurements at implement.

## Spec amendments found at plan (for analyze)

The exact old and new texts are the spec diff of the plan commit (`d9e7249dc`): A1 rules-bound triangles at rows 2
and 3; A2 the two callers of `hueGlyph` (`po-unchanged` added) and the reachability of `HueGlyph`; A3 the exit-gates
table is not the complete list (plan §Run-checks adds rows), the `baseline` argv names the two lift files instead of
the `VisualCoreScenesTests` folder, and `script-tests-a/b/c` take `--timeout 900`; A4 the cache's byte cap under the
rules bound; A5 a toggle rebuilds at most three cached parts (dial, echoes and pendulum), not two.

## Analyze decisions (2026-12-26)

- **Probe and step walk (A1):** one cache walk (inside `promisedProbeLines`) and one step walk (`stepRows`) per process;
  `probeCacheAndSteps` prints their lines and times its own serial `replay-all`.
- **Install order (A2):** the lift waits for `R03-G18-04.ci-mirror-c` (its scene commit `8fdb4372d` has landed);
  R03-G20-03's VisualCoreMath lift and this lift install one after the other.
- **Shared joiner (A3):** `CurriculumText.joined`; the scene target depends on VisualCoreSimulation.
- **Refusals (A4, A5):** eight named cases and the 3,428-schedule population (D5).
- **Simulator sources (A6):** the install-window status check names `Packages/VisualCoreRendering`.
- **CI move (A7):** its own commit after the scene commit (D9).
- **Counts (A8):** the derived test counts of tasks.md stand; plan §Host SwiftPM commands lists them.
- **Adopters (A15):** `cv-unchanged` and `po-unchanged` stay inside the lift window, before the lift commit.

## Measurements at implement

Elapsed seconds are the run-check records' `elapsed_seconds` (2026-12-26, host, debug builds unless noted; each exit
0); test counts are copied from the logs.

| Check | Elapsed | Logged |
|---|---|---|
| `host-shared` | 7.5 s | 10 tests in 2 suites |
| `documented-api` / `api` / `type-check-scan-vc` | 4.2 s / 0.5 s / 6.9 s | "public declarations: 6520; undocumented: 0" (`api`) |
| `cv-unchanged` / `po-unchanged` | 83.2 s / 65.1 s | 61 tests in 6 suites / 31 tests in 3 suites |
| `host-visualcore-scenes` | 29.4 s | 836 tests in 83 suites |
| `probe` (phase 1) | 12.5 s | 1 test in 1 suite; the 8 phase-1 lines equal to the model |
| `build-scene` | 9.7 s | build complete, no compile fix |
| `host-scene` / `host-scene-a2` | 98.3 s / 93.7 s | 32 tests in 2 suites (85.9 s / 85.0 s of test time) |
| `host-scene-r2` | 100.4 s | 33 tests in 3 suites (86.3 s) |
| `pin-set` / `pin-set-r2` | 11.9 s / 8.8 s | 1 test in 1 suite |
| `probe-r2` (phase 2) | 87.2 s | 2 tests in 1 suite (74.9 s); 343 PROBE lines (342 + `replay-all-ms`), 0 `PROBE error` |
| `no-glyph-copy-pt` | 0.0 s | the compiler file listed |
| `host-scene-r3` | 114.3 s | 34 tests in 3 suites (104.7 s) |
| `ci-mirror-c` / `ci-mirror-e` / `ci-mirror-c-r2` | 465.4 s / 143.3 s / 331.6 s | research D9 (the move) |
| `build-experience` | 6.4 s | build complete (the experience module is empty on macOS) |
| `sim-27` / `sim-26` | 147.8 s / 134.4 s | 34 tests in 3 suites and 3 tests in 1 suite each; digests equal to the host |
| `stills-27` / `stills-26` / `stills-compare` | exit 0 each | 10 PNGs, hashes equal across runtimes and to their `SHA256SUMS` lines |
| `documented-decls` / `type-check-scan` / `compile-time` (release) | exit 0 each | 281 / 0; no warning in a Pendulum Timeglass file or `MeshOutline+HueGlyph.swift`; pt-093 8.246 ms |

Shared walks of the scene tests (the plain `scene-tests … -ms` lines, milliseconds):

| Walk | `host-scene` | `-a2` | `-r2` | `-r3` | `probe-r2` | Plan estimate |
|---|---|---|---|---|---|---|
| `sweep` (800 scenes) | 40,331.0 | 40,576.4 | 41,607.9 | 56,688.8 | 15,414.0 | 7 … 15 s |
| `tickSweep` (1,548 scenes) | 68,236.8 | 76,236.2 | 75,413.3 | 89,605.1 | 39,684.6 | 3 … 8 s |
| `stepRows` (366 steps) | 31,591.1 | 33,920.8 | 35,800.4 | 31,616.8 | 6,281.9 | 8 … 15 s with the cache walk |
| cache walk (100 levels) | 27,806.6 | 26,899.4 | 27,147.9 | 24,031.7 | 2,651.8 | (as above) |

The estimates held only where the walks ran almost alone (`probe-r2`); in the full `host-scene*` runs the walks are
computed while every other test of the target runs, and each took about 3 … 11 times its upper estimate. No run came
near 432 s (largest `host-scene-r3`, 114.3 s), so no run was split. `PROBE scene-compile-ms pt-093` (debug, printed
while the walks run): 245.6, 236.7, 288.0 and 299.2 ms in `host-scene` … `host-scene-r3` (scratch alone 59.2 ms);
the release figure is `compile-time`'s: 8.246 ms (`compile-time`, pt-093, under 50 ms).

The 30 s per-test rule (tasks.md §Test time): Swift Testing's per-test times include the wait for the shared statics
and for the shared thread pool, so tests that read the walks report 33 … 99 s (for example `everyTickCompiles`
90.7 s and `cursorMarksTheTick` 99.2 s in `host-scene-r3`), and even tests that read no walk report the wait
(`budgetsExistForEveryTier` 17.4 s in `host-scene`, 38.2 s in `host-scene-r3`). The tick sweep itself, computed once
per process, takes 68.2 … 89.6 s in a full run. Recorded here as the rule asks; no test was shortened, nothing is
asserted on time, and each walk runs once per process.

## CI state at implement

Local mirrors: research D9. Pushed: the lift commit `64756e575`, the scene commit `6b0fd7885` and the move commit
`1c6db33e2` with their records (`a3ea8d45c`). The `ci` runs, their outcome and group e's duration: recorded at T-037
(the runs were still queued or cancelled by runner capacity at reconcile).
