# Research: R03-G17-04 — Photon Orchard: procedural geometry scene compiler

All facts below were read from the committed source on 2026-12-26 (HEAD `a3b068ee9`, the clarify commit). Every count
comes from the independent model `.autonomy/private/lead-scripts/g1704`: `run_all.py` (prediction digest
`12c1f2ac672fff965e81204c58221c3c05780e7e8166aca3a33a844077fb542e`, unchanged by this step) and `derive.py` (added at
this step; it imports `porules`, `scene`, `fixtures` and `run_all` unchanged and prints the derived plan constants below
with its own digest `cd94b3f381699c5cae04764001b8db5e051bb6dd4a414d2279633fbad55ae0a2`), or from the committed builders
the model transcribes. Everything not yet built was a proposal; at reconcile (T-038, 2026-12-26) the values the gate's
runs measured are marked "Measured" with their run-check names (`.autonomy/migration/checks/R03-G17-04.<name>.json` and
the log beside it), and the text follows the installed code.

## D0 — Reuse audit, copy check and the lift (spec clarification 6, clarify Q2)

- **Decision, reuse unchanged:** `MeshOutline.polar(radii:samples:from:)` (MeshOutline+Polar.swift:30),
  `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58), `Mesh.sphere(centre:radius:segments:)` (:121),
  `Mesh.translated(by:)` (:25), `Mesh.bevelledBox(size:radius:segments:)` (MeshShapes.swift:366), `Mesh.dialMark`
  (MeshPlacement+DialMark.swift:23), `Mesh.tube(path:radius:sides:caps:closed:)` (MeshShapes.swift:228),
  `CubicBezierChain(points:closed:)` (CurveSplines.swift:37) and `position(segment:t:)` (:63), `Mesh.sectorRing`
  (MeshPlacement+SectorRing.swift:26), `Mesh.merged` (CurveMeshes.swift:145), `Mesh.validate`, `Mesh.digest`
  (MeshDigest.swift:11), `MeshBounds.sphere(enclosing:)` (MeshBounds.swift:41), `MeshCache` (MeshCache.swift:21;
  `mesh(for:build:)` :65; `misses` and `evictions` :35, :37), `SceneMeshBuild.closed` (SceneMeshBuild.swift:35),
  `SceneRowPlan.firstFitting` (SceneRowPlan.swift:28), `FamilyBudget.round3(.chromaticLogic, tier:)`
  (BatchPlanner.swift:114–117), `SphereFraming.authoredCamera(centre:radius:)` (SphereFraming.swift:76),
  `ProjectedCoverage`, `StableHash.sha256Hex` and, on iOS, `PartMeshDrawing` (PartMeshDrawing.swift:44),
  `RenderHost.renderOffscreen` and `StillImageEncoder`. From the Core: `PhotonOrchardField.trace` (:253), `readout`
  (:262), `judge` (:290), `physicalJudge` (:299), `turned` (:335), `PhotonOrchardPuzzle.isBoard`
  (PhotonOrchardPuzzle.swift:64), `PhotonOrchardLevel.object(at:)` (PhotonOrchardLevel.swift:298), `startSetting`
  (:282), `turnablePrisms` (:275), `fingerprint` (:241), `HueStep.glyph` (VisualCoreMath, HueRing.swift:123).
- **Copy check, the glyph outline:** Color Vaults' internal static `beaconOutline(target:radius:)`
  (ColorVaultsSceneCompiler.swift:329–357; its doc :323–328, :322 is blank) builds the hue-target outline with
  `switch glyph.shape` (:342) and four `MeshOutline.polar` calls (:344–354): circle 12 equal radii from
  `Double.pi / 2`, triangle 3 from `Double.pi / 2`, square 4 from `Double.pi / 4`, diamond (the `default` branch, :352)
  4 from `Double.pi / 2`, each radius `circumradius = glyphRadius * radius` (:340). Photon Orchard's emitter and fruit
  badges need the same outline. **Lift:** `MeshOutline.hueGlyph(_ glyph: HueGlyph, circumradius: Double)
  throws(MeshError) -> [Vec2]` in a new file `MeshOutline+HueGlyph.swift` of VisualCoreScenes (contract §1), whose body
  is exactly those four calls with `Array(repeating: circumradius, count: n)` and the same `from` expressions, switching
  on `glyph.shape` with shape 3 as `default`.
- **Bit-for-bit adoption by Color Vaults (proof):** (a) the lift evaluates `Array(repeating: circumradius, count: n)`
  and `MeshOutline.polar(radii:samples: 1, from:)` with the same literal `from` expressions as :344–354, so every
  point is the same IEEE 754 computation (MeshOutline+Polar.swift:30–52); (b) Color Vaults passes `glyphRadius *
  radius`, the value it computes today at :340, unchanged; (c) the dark star (:330–338) and the mark count
  (`glyph.marks`, :356) stay Color Vaults' own; (d) the adoption replaces :339–356's hue branch by `let glyph: HueGlyph
  = HueStep(wrapping: target).glyph` and `return (try MeshOutline.hueGlyph(glyph, circumradius: glyphRadius * radius),
  glyph.marks)`; (e) the lift's only refusal is `polar`'s (a radius not finite and positive), which cannot fire for
  Color Vaults (r ≥ 0.219488, D1 of R03-G16-04). Proof by run: `cv-unchanged` (every Color Vaults scene suite, its
  five pinned scene digests at ColorVaultsSceneTests.swift:202–206, the records and counts digests), `cv-pins` (lines
  202–206 unedited since `a3b068ee9`) and `no-glyph-copy-cv` (neither `glyph.shape` nor `Double.pi / 4` remains in
  the compiler; both match today at :342 and :351, so the check fails before the adoption and passes after).
- **Considered and left:** HueCompass's glyphs (HueCompassSceneGeometry.swift:421–445, round two) are flat triangle
  fans and quads of its own `HueCompassGlyph` type, not polar outlines of `HueGlyph`: not a copy. `HueGlyphClue`
  (used per fragment, LockShading.swift:198) is a shader coverage clue, not a mesh outline. Not lifted (clarify
  Q2): the badge with its mark row (Color Vaults evaluates its mark offsets as `(Double(m) - Double(beacon.marks - 1)
  / 2) * markPitch * r`, :378, which a
  shared row in world units would not reproduce bit for bit); the drawn chain (a Photon Orchard rule over its field);
  the leaf tuft and the triangular prism (one `polar` call each).
- **Rationale:** owner rulings of 2026-12-03 (maximal reuse, nothing copied across games). The lift brings one API
  baseline line, VisualCore host and documented-API runs, Color Vaults' proof and the reference regression in two
  chunks. **Alternatives:** see spec clarify Q2 (a shape index 0 … 3, lifting the mark row).
- **Name check at T-001:** `hueGlyph` is already a stored property name (`GardenBedReadout.hueGlyph`,
  SpectrumGardenLight.swift:73); the baseline search uses `func hueGlyph` and `MeshOutline.hueGlyph`, not the bare word.

## D1 — Layout (spec clarification 1)

- `PhotonOrchardSceneCompiler.cellCentre(level, cell)` = (x − (s_x − 1) ÷ 2, `layerLift` + z, (s_y − 1) ÷ 2 − y) for
  `level.size` (s_x, s_y, s_z), written as `Double(cell.x) - Double(sx - 1) / 2`, `layerLift + Double(cell.z)`,
  `Double(sy - 1) / 2 - Double(cell.y)` (pitch 1; `cellPitch` documents it). `axisVector`: +x (1, 0, 0), +y (0, 0, −1),
  +z (0, 1, 0), −x (−1, 0, 0), −y (0, 0, 1), −z (0, −1, 0) for `LatticeAxis` raw 0 … 5 (LatticeAxis.swift:14–24).
- Ground: the rectangle (±(s_x ÷ 2 + 0.30), ±(s_y ÷ 2 + 0.30)) counter-clockwise from (−, −), laid flat at depth 0.10
  centred at (0, 0.05, 0): y from 0 to 0.10 exactly. Every object shape lies within 0.47 of its cell centre (model:
  cell margin 0.030000 per side; smallest gap between two shapes of one object 0.010000).
- Bounds (model): lowest y exactly 0 (the ground's bottom); plan extent the ground's rectangle; highest y ≤ 3.250000
  over every curriculum scene (an upper bound with tube points widened by the tube radius). Stills' boxes: po-001 x,
  z ±1.8, y 0 … 1.09; po-021 x ±2.3, z ±1.8, y 0 … 1.09; po-041 x, z ±2.8, y 0 … 1.165; po-061 x ±2.3, z ±1.8, y
  0 … 2.09; po-081 x ±2.8, z ±2.3, y 0 … 3.09 (half-diagonals 2.603, 2.971, 4.002, 3.102, 3.939).
- **As installed:** `cellCentre` reads `level.latticeSize` (a `GridPoint`) and the ground mesh takes the same size;
  the ground records text is `level.size` joined by ",". **Measured** (`layoutIsTheFixedLattice`, `host-scene-r3`):
  every cell of the 100 levels and the three fixtures (2,653 cells) within 1e-9 of the formula; the 800 sweep scenes
  and the three fixture starts (803 boxes) have lowest y exactly 0 and the ground's x and z extent, the curriculum
  scenes highest y ≤ 3.25; the five stills' boxes above within 5e-7.

## D2 — Part meshes (spec clarification 2; plan-level precisions marked ★)

Seven kinds in this order, each one closed merged mesh (model counts per row in spec §Model predictions, "Pieces").

- **ground 0:** `flatPrism(outline: rectangle, depth: 0.10, centre: (0, 0.05, 0))`: 24 / 12 on every row.
- **foliage 0** (only when the level has leaves): per leaf in stored order `flatPrism(outline: polar(radii: [0.40,
  0.18] × 5, samples: 1, from: π / 2), depth: 0.30, centre: cell centre)`: 60 / 36 per leaf.
- **emitters 0:** per emitter in order the lantern ★ `Mesh.bevelledBox(size: (0.44, 0.44, 0.44), radius: 0.08,
  segments: bevel).translated(by: cell centre)`; its badge `flatPrism(outline: MeshOutline.hueGlyph(HueStep(wrapping:
  hue).glyph, circumradius: 0.16), depth: 0.04, centre: cell centre + (0, 0.27, 0))`; then `marks` spheres of radius
  0.03 (`sphereSegments`) ★ centred at x = cell x + (m − (marks − 1) ÷ 2) · 0.09, m = 0 … marks − 1, y = cell y +
  0.27 + 0.02 + 0.01 + 0.03, z = cell z. Lantern 380 / 588 at row 0 (6 (2 b + 2)² − 4, 12 (2 b + 1)²).
- **prism k:** `flatPrism(outline: polar(radii: [0.30] × 3, samples: 1, from: π / 2), depth: 0.50, centre: cell
  centre)` (18 / 8), then `Mesh.dialMark(at: cell centre + 0.40 · axisVector(direction), adjustable: k ∉ pinned,
  radius: 0.07, cubeSize: 0.13, cubeBevel: 0.03, sphereSegments:, bevelSegments:)`; one `Mesh.merged([body,
  pointer])`. Keyed by (row, k, direction at the setting).
- **fruits 0:** per fruit in order `Mesh.sphere(centre: cell centre, radius: 0.24, segments: 3)` (37 / 60 on every
  row), then the target badge as the emitter's but centred 0.30 above the cell centre.
- **beam e** (always, one per emitter): `Mesh.tube(path: drawn-chain points (D4), radius: 0.05, sides: tubeSides, caps:
  true, closed: false)`: (m + 2)(sides + 1) vertices and 2 · sides · m triangles for m points.
- **flares 0** (only when a fruit is reached): per reached fruit in fruit order `Mesh.sectorRing(around: cell centre −
  (0, 0.07, 0), inner: 0.30, outer: 0.36, heights: h_0 … h_5, share: 0.6, firstSpoke: 0, steps: crownSteps)`, h_j =
  0.14 for a ripe fruit, ★ 0.14 for even j and 0.05 for odd j for a bruised fruit; a dark fruit has none. 288 / 168
  per crown at row 0.
- ★ marks the three placements the spec left at "a row along x" and "alternating": the mark centring, the alternation
  starting tall at sector 0, and the lantern through `bevelledBox` + `translated` (the same calls `dialMark` makes for
  a fixed mark, MeshPlacement+DialMark.swift:30–32). None changes a count; the scene digests pin them (D11).

## D3 — Records and digest (spec clarification 5)

- Records (integers): ground `<s_x>,<s_y>,<s_z>`; foliage the leaf cells `<x>,<y>,<z>` joined by ";"; emitters
  `<e>:<x>,<y>,<z>:d<direction>h<hue>` joined by ";"; prism k `<x>,<y>,<z>:d<direction>s<shift>[#]:<entries>` (# when
  pinned; entries = the number of the beams' prism entries into prism k at the setting, the looping entry included,
  i.e. the count of `trace` path cells equal to the prism's cell); fruits `<i>:h<target><r|d|b>[<arrivals>]` joined by
  ";" (the readout-hash fruit text, PhotonOrchardField.swift:41–47); beam e `<cells entered>><end text>h<final hue>:
  <bent prisms joined by ,>`; flares `<i><r|b>` joined by ","; the judgement `judge(level, s).canonicalText`.
- `digest`: `StableHash.sha256Hex` of the UTF-8 of "po-scene 1\n", "<tier> <detail row>\n", per part "<kind> <index>
  <mesh digest> <records>\n", "judgement <text>\n". `recordsText`: the same without the header and the mesh digests,
  "<kind> <index> <records>\n" per part and "judgement <text>\n"; `recordsDigest` its SHA-256, equal to the model's
  `records_digest` (po-001 target `a44c6f2bbfadc9a516dd43184ff40fe63130477804ac7cdbd2e69dc1843b4296`, start
  `fe87a4c475f12d45ac16dfa53e3ec9ebf34ea21c236c47e67234b2ea3c14f982`).
- Curriculum-wide predictions (`derive.py`): over the 200 scenes in curriculum order, start before target, the
  SHA-256 of the concatenated records texts = `487de9e747ffc4a498ea288904071fd665dfd3eb88f6701f88b3ab4cc4036449`
  (spec SC-004), and of the lines "<id> <label> <kinds> <v0> <t0> <v1> <t1> <v2> <t2> <v3> <t3>\n" (kinds like
  `g,e,p0,f,b0`; first line `po-001 start g,e,p0,f,b0 1375 2232 943 1448 727 1048 439 552`) =
  `ee5a696d069926ee76c1df2097f586f094ff0c5f9b6225dcc95e83bd73bfead4`. Both are asserted, not recorded.
- Further records digests (64 hex, `derive.py`): po-021 target `3d8e3967…`, po-041 `cb7ca98c…`, po-061 `463abafc…`,
  po-081 `323f5912…`, po-092 target `e7862dec…`, po-018 start `ac63ef57…`; fixtures fx-small start `e6d81935…`,
  solution `cc694269…`, cx-loop start `ab6accbe…`, cube start `936dadf5…` (judgement `impossible`, physical
  `unripe:0,1,2,3,4,5::0,1,2,3`). The full values are in `derive.py`'s output and are copied into the tests.

## D4 — The drawn chain (spec clarification 4)

- **Decision:** the chain is cut from the field's own trace, not walked a second time. `drawnChain(level, setting,
  beam:)` reads `PhotonOrchardField.trace(level, setting, emitter: e).path` (the cells entered in order,
  PhotonOrchardField.swift:116–118) and splits it into legs at object cells (`level.object(at:)`, :298): a leg runs
  from its start cell (the emitter, then each bent prism) along one axis (the emitter's direction, then the prism's
  direction at the setting) to the next object cell, or to the last path cell when the beam leaves (`out`; an empty
  path is a leg from the emitter cell to itself). A leg's key is the unordered pair of its end cells, or ("out", start,
  axis). At a prism the next leg's key is read from the path's continuation; when the path ends at the prism (`loop`)
  the next leg repeats by construction (the loop key (prism, axis, hue) repeats, so the same directed leg was already
  drawn). The chain bends at the prism when the next key is new and stops at it ("repeat") when it is drawn.
- **Why from the trace:** the spec forbids a second rule (§Rejection as a duplicate); the model computes the same chain
  geometrically (`scene.chain`, `next_stop`), and over all 958 readings of the 518 witness settings the drawn legs
  cover every field path cell (model: True), at most 3 bends in the curriculum, at most 8 by the argument of spec
  clarification 4 (each prism at most once).
- **Points** (m = 2 + p (K + 1) for p bends, K = `elbowSamples`): S = emitter centre + 0.30 u; per bend at prism P
  (incoming axis a, outgoing b): P − 0.30 a, the K − 1 points `chain.position(segment: 0, t: Double(q) / Double(K))`,
  q = 1 … K − 1, of `CubicBezierChain(points: [P − 0.30 a, P − 0.10 a, P + 0.10 b, P + 0.30 b], closed: false)`, and P +
  0.30 b; the end B − 0.30 c at the face of the end object B (a fruit, leaf, emitter, or the reversing prism), or last
  cell + 0.50 c on the lattice boundary for `out`. Smallest distance between two points of one tube 0.053446 (model),
  so `Mesh.tube`'s distinct-point refusal cannot fire; a beam that leaves at once is a 2-point tube of length 0.20.
- **Counts (model, 518 settings):** beam ends emitter 100, fruit 383, leaf 23, loop 45, out 407 (958); longest field
  path 37 cells; 71 readings enter a cell twice; 131 chains end at an undirected repeat (86 returning to an emitter,
  45 in a loop); 13 bruised fruit readings, 5 with the target hue among the arrivals.

## D5 — Validation order and error mapping (FR-R03G1704-012)

`.tier(t)` for t outside 0 … 3; then the setting, first failing check: "directions count" (count ≠ prisms), "direction
<k>" per prism in index order (outside 0 … 5), "pinned <k>" per pinned prism in `level.pinned` order (moved from the
level's direction). The three checks are exactly `PhotonOrchardPuzzle.isBoard` (PhotonOrchardPuzzle.swift:64: one
direction per prism, every direction 0 … 5, every pinned prism at its level direction) split by reason; `refusals`
asserts that `compile` accepts exactly the settings `isBoard` accepts on every refusal fixture and on every
single-prism change of the 100 starts (each prism set to each other raw direction 0 … 5 and to −1 and 6). Nothing is
read from the field or built before the checks pass. `FamilyBudget.round3`'s `unknownBudget` maps to `.tier` (cannot
fire after the tier check); a shape or closure failure is `.mesh(part: "<kind> <index>", reason:)` through
`SceneMeshBuild.closed`; a plan error other than over-budget is `.mesh(part: "scene", …)` from `SceneRowPlan`.

## D6 — Detail rows and budget (spec clarification 3)

| Row | bevel | sphere | tube sides | elbow K | crown steps | budget (inst., draws, vertices) |
|---|---|---|---|---|---|---|
| 0 | 3 | 6 | 10 | 8 | 3 | 2,048 / 64 / 196,608 |
| 1 | 2 | 5 | 8 | 6 | 2 | 1,228 / 64 / 117,964 |
| 2 | 2 | 4 | 6 | 4 | 2 | 716 / 64 / 68,812 |
| 3 | 1 | 3 | 4 | 2 | 1 | 409 / 64 / 39,321 |

Model: rules bound 16,052 / 11,100 / 9,092 / 5,708 vertices (17 parts; largest part 3,548 / 2,472 / 1,916 / 1,320: the
emitters part on rows 0 and 2, the fruits part on rows 1 and 3, 4 × (212 + 375) = 2,348 < 6 × (37 + 375) = 2,472 and 4 ×
(92 + 183) = 1,100 < 6 × (37 + 183) = 1,320); largest curriculum scene po-092 target 7,486 / 5,026 / 4,294 / 2,554 (16
parts); least po-018 start 974 / 666 / 550 / 338 (5 parts); row sums over the 200 scenes 656,410 / 445,354 / 370,506 /
223,642; rows strictly decreasing on every scene. Row 0's bound is below tier 3's 39,321, so no legal scene steps down;
the step-down is tested with a synthetic budget. Row 3's counts lie inside the shared clamps (sphere ≥ 2, bevel 1 … 16,
tube sides ≥ 3, annular steps ≥ 1); crystals keep 3 segments on every row. The probe (phase 1) re-measures every piece
and the rules bound from the Swift builders before the compiler is written.

**Measured:** `probe` (phase 1, on the shared builders) and `probe-r2` (phase 2, through `pieceMeshes(row:)` and
`rulesBoundParts(row:)`) printed the same 13 pieces per row (row 0: ground 24/12, leaf 60/36, lantern 380/588,
prism-body 18/8, pointer-sphere 145/264, pointer-cube 380/588, crystal 37/60, badge-min 163/272, badge-max 507/836,
tube-p0 44/40, tube-p1 143/220, tube-p8 836/1480, crown 288/168) and the four rules bounds 16,052 / 23,356 (largest
3,548), 11,100 / 14,884 (2,472), 9,092 / 11,148 (1,916), 5,708 / 5,812 (1,320), all equal to the model.
`probe-r2` printed the row sums, po-092 target as largest and po-018 start as least on every row with the values
above; `PhotonSceneDetail.table` holds the four rows of the table exactly.

## D7 — Cache (FR-R03G1704-010)

`PhotonSceneCache` (a final class, D10 of the plan's context section) holds per detail row the ground, foliage, emitters
and fruits meshes (`levelMeshes: [Int: PhotonLevelMeshes]`, `levelBuilds` +1 per row on first use) and one shared
`MeshCache(maxEntries: prismCapacity)` (192) of prism parts keyed `UInt64(row * 48 + k * 6 + direction)`
(`prismKeysPerRow` 48) (injective for row 0 … 3, k 0 … 7, direction 0 … 5; no hash collision possible). `prismBuilds` is
the cache's `misses`. A level has at most 8 × 6 = 48 prism keys per row, 192 over four rows, so the public cache never
evicts; `MeshCache.byteSize` of the largest prism part is 19,888 bytes (row 0, 398 vertices and 596 triangles at 32
bytes per vertex and 12 per triangle, MeshCache.swift:8), so 192 entries take at most 2.25 MB of the default 32 MiB
`maxBytes` (derive.py: 2,251,776 bytes) and the byte limit never binds. An internal `init(level:prismCap:)` seam sets
`maxEntries` (at least 1; 4 in the eviction test). Model: over the start and every witness setting, 753 distinct prism
keys per row in total (po-092 the most, 16); the still levels need 2, 7, 8, 9 and 11 keys and fx-small's witness 9; each
of the 418 turns changes exactly one prism key. `compile` uses a fresh cache, so a cache snapshot equals `compile` bit
for bit. The probe lines' cache run (`PROBE prism_builds`, contract §5) uses one cache per level over its start and
witness settings at tier 3 (row 3), so its total is the 753 keys of one row. Typed errors (analyze V2):
`MeshCache.mesh(for:build:)` is `rethrows` over an untyped closure (MeshCache.swift:65), so the typed
`PhotonOrchardSceneError` of a prism build leaves the call as `any Error`; no round-three scene compiler has used
`MeshCache` before. The call sits in a `do` with a plain `catch` (never `catch let … as`, the CI compiler crash of
2026-12-03); as installed the caught error goes to `prismFailure(_:prism:)`, which throws `.mesh(part: "prism <k>",
reason:)` with the builder's own `.mesh` reason when the error is a `PhotonOrchardSceneError` (an `as?` cast) and the
error's description otherwise. `compile` takes the same path through its fresh cache, so cache and compile still fail
alike, and the reason cannot fire on valid input (D13).

**Measured:** `probe-r2` printed `PROBE prism_builds total 753`, po-092 16 and the still levels 2, 7, 8, 9 and 11, and
`probeListsEveryPromisedField` asserts every level's builds equal to its witness's prism keys counted from the field;
`cacheEqualsCompileAndCountsPrismBuilds` and `prismCacheEvictsOldestPastItsCap` pass (`host-scene-r3`).

## D8 — Drawing and stills (spec §GL-still acceptance)

`PhotonOrchardGeometryDrawing` is a `RenderScene` over `PartMeshDrawing<PhotonPartKey>` in the shape of
`ColorVaultsGeometryDrawing` (ColorVaultsGeometryDrawing.swift, R03-G16-04): one Lambert `MeshRenderer` per part,
clear black, the `SphereFraming` camera of the snapshot's bounds, `MemoryWarningObserver` from `setup` to `teardown`,
internal failure seams. Colours (linear RGBA, spec): ground (0.20, 0.26, 0.22, 1), foliage (0.16, 0.34, 0.20, 1),
emitter (0.96, 0.86, 0.60, 1), prism (0.78, 0.86, 1.00, 1), fruit (0.86, 0.66, 0.96, 1), beam (1.00, 0.94, 0.72, 1),
flare (1.00, 0.80, 0.52, 1). Stills: po-001, po-021, po-041, po-061, po-081 at their targets, tier 0, 256 × 256 off
screen; part counts (model, row 0): po-001 6 parts, 1,663 vertices; po-021 9, 3,339; po-041 8, 2,462; po-061 11,
4,268; po-081 11, 4,343. Coverage by `ProjectedCoverage` (≥ 95 % within 1 px, ≤ 2 % stray). `PROBE still <id>
<runtime> sha256=<hex>`; PNGs only when `TEST_RUNNER_VC_WRITE_STILLS` is exported as the absolute path of
`docs/apps/photon-orchard/stills/ios27` (then `ios26` for the iOS 26.5 run); the tests read the value as a folder and
write `<folder>/<id>.png` (ColorVaultsStillTests.swift:95, :125–128), so a value such as `1` would write elsewhere.

## D9 — CI group (spec clarify Q1)

PhotonOrchard leaves the round-three group c filter (ci.yml:312; the matrix entry is :311) and ends group a's filter
(ci.yml:292, entry :291: `BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard`)
with a dated comment directly above :291 ("R03-G17-04 (<date>): PhotonOrchard moves to group a with its scene suites;
clarify Q1"), in the scene commit. The comment of :300 ("R03-G17-01: PhotonOrchard (core only) joins group c too.")
stays as history. Mirrors after that commit, before it is pushed, each alone: `ci-mirror-a` (group a's new filter) and
`ci-mirror-c` (group c's filter without PhotonOrchard, 12 games). Last measured: group a 244.4 s
(`R03-G09-10.ci-local-a`, 2026-12-22, same four games); group c with PhotonOrchard 414.8 s (`R03-G16-04.ci-mirror-c`)
and 382.2 s (`R03-G21-02.ci-mirror-c`). Predicted (spec §Lessons): group a about 300 … 320 s, group c 367 … 415 s.
Above 432 s the record notes a warning; past 459 s the group's heaviest game moves.

- **Fallback (spec clarify Q1 as amended at plan, 2026-12-26):** the first fallback named group b;
  group b's last local mirror took 502.6 s (`R03-G09-10.ci-local-b`, filter
  `HarmonicHelix|PrismSymphony|RippleClockwork`, 2026-12-22), already past the 459 s move line, so group b cannot take
  a game; group d took 396.3 s (`R03-G16-04.ci-mirror-d`). The rule now: past 432 s in group a, the record notes
  the warning and the game stays (432 … 459 s is the warning band); past 459 s group a's heaviest game moves to group
  d only if `ci-mirror-d` with it stays under 432 s, else to a new group e (one more runner), each move with its own
  dated comment and mirrors `-r2`.
- **Fallback argvs (analyze U4):** group a's heaviest game is the game of the longest "Suite … passed after N seconds"
  line in `ci-mirror-a`'s log; at `R03-G09-10.ci-local-a` it was BesselFountain (`BesselFountainScene` 74.7 s,
  `BesselFountainLook` 72.5 s), and Photon Orchard's scene suites are first measured in `ci-mirror-a`. Plan
  §Run-checks rows 39 … 41 write out `ci-mirror-d`, `ci-mirror-e` and `ci-mirror-a-r2` for both candidates. Group d
  has 35.7 s left below 432 s (396.3 s), less than either candidate's suites, so group e is the expected destination;
  `ci-mirror-d` still runs first, as the rule says.
- **Group c and R03-G22-02 (analyze U5):** R03-G22-02's `ci-mirror-c` argv (its plan row 20) still names
  `PhotonOrchard`. Run between this gate's scene install (T-021) and its mirrors (T-025), it would compile and run the
  uncommitted Photon Orchard scene suites and could trip its own 459 s rule, so no other gate's group-c mirror runs in
  that span. If R03-G22-02 moves a group c game to group d first, this gate's `ci-mirror-c` and `ci-mirror-d` filters
  are the committed ones.
- If another gate (for example R03-G22-02 on Moiré Observatory, group c) changes a filter meanwhile, the mirror's argv
  is the committed filter at that commit, and the change is named in the tick.
- **Measured (T-024, T-025):** the move and its dated comment are in commit `52ee78dae` (no other gate had changed
  either filter). `ci-mirror-a` stopped at its 540 s limit (exit 124, 540.1 s) while another project's run held the
  machine at a load average of about 127 (its log shows `PROBE replay-all-ms 134197.934`); the rerun on a quiet
  machine, named `ci-mirror-a-a2` because `ci-mirror-a-r2` is the fallback's row 41, passed in 342.8 s, and
  `ci-mirror-c` (12 games) in 343.8 s: both under 432 s, so no fallback. In `ci-mirror-a-a2` the Photon Orchard scene
  target ran 31 tests in 3 suites in 52.1 s, and the longest suite was still `BesselFountainScene` (67.8 s).
- **Later (R03-G23-02, commit `bfb3a760a`):** AuroraGeode, SnowflakeFoundry and GeodeLocksmith moved from group c to
  group a (group a's mirror with Photon Orchard took 276.3 s at `R03-G23-02.ci-mirror-a-before`); its mirrors took
  379.7 s for group a (8 games) and 350.2 s for group c (9 games), both under 432 s.

## D10 — Numeric stability

Records are the field's integers. Positions use binary64 sums and products of decimal constants and lattice integers
and the shared builders' `cos`/`sin` (Apple's arm64 libm on the host, both simulators and CI, equal across the three in
every earlier round-three scene). The Bézier elbow samples use the shared Bernstein form (CurveSplines.swift:63–70);
`Double(q) / Double(K)` is exact for K ∈ {2, 4, 8} and rounded once for K = 6. No float decides a path, end, hue,
entry, state or verdict. Tests compare positions within 1e-9 (SC-004) and the five scene digests bit for bit (D11);
bounds within 5e-7 of the model's micrometre values.

## D11 — Pins (RECORD rule)

Five scene digests (po-001, po-021, po-041, po-061, po-081 at their targets, tier 0) start as "RECORD": the digest
test prints `PROBE scene-digest <id> <hex>` and compares only when pinned (a non-failing helper in the shape of
Color Vaults' `checkDigest`, ColorVaultsSceneTests.swift:1714–1716). A separate suite `PhotonOrchardPinSetTests` (one
test, `noDigestIsRecord`) fails while any constant is "RECORD"; `host-scene` and `host-scene-a2` skip it (`--skip
PhotonOrchardPinSetTests`). The lead writes the five values only when two exit-0 runs on the same tree print equal
digests, read with the exact pattern `^PROBE scene-digest po-0[02468]1 [0-9a-f]{64}$` (a RECORD run that fails or
disagrees is followed by `host-scene-a3`, `-a4` …), then `host-scene-r2`, `pin-set` and both simulator runs include
it. After any later edit to the scene tests (converge, implement or reconcile, a header included), the next free
`host-scene-rN` and `pin-set-rN` run before the seal. The scene sources and the pinned test file are committed together
after `host-scene-r2`, so no pushed commit holds "RECORD". If a simulator differs, the gate stops on that check and the
builder that differs is traced and fixed in shared code.

**Measured (as executed):** `host-scene` and `host-scene-a2` (exit 0, 29 tests in 2 suites each) printed the same five
digests, so they were pinned on the first pair: po-001 `d184b58c…`, po-021 `364b930d…`, po-041 `e7168d44…`, po-061
`af44a177…`, po-081 `f7d5e6f0…` (64 hex each in `pinnedDigests`). `host-scene-r2` (30 tests in 3 suites) and
`pin-set` passed; the phase-2 probe edit was followed by `host-scene-r3` (31 tests in 3 suites) and `pin-set-r2`;
`sim-27` (iOS 27.2) and `sim-26` (iOS 26.5) printed the same five values, so the digests agree on the host and both
simulators. The pins were committed with the scene (`c1b2ce99d`).

## D12 — Memory budget

CPU vertex 64 bytes (position and normal 2 × 24, uv 16) plus 12 bytes per triangle (derive.py). A snapshot holds at most
the rules bound, 16,052 vertices and 23,356 triangles at row 0: 1,307,600 bytes ≈ 1.31 MB; the largest curriculum scene
(po-092 target, 7,486 / 10,860) ≈ 0.61 MB. The cache per level and row holds the four level-only parts (at most 7,796
vertices and 11,660 triangles at row 0 for every object maximum: 638,864 bytes ≈ 0.64 MB) and at most 48 prism parts
(largest 398 / 596 ≈ 32.6 KB: ≤ 1.57 MB): ≤ 2.2 MB at row 0 and ≤ 5.5 MB over all four rows (5,479,808 bytes). The
spec's §Memory states the same bounds (corrected at checklist: it read "at most 1.6 MB", the prism parts only). GPU: one
vertex and index buffer per part (≤ 17), released on memory warning, teardown or context loss and rebuilt from the CPU
snapshot.

**Measured (T-019):** the scene tests assert the three counts the bytes derive from (the rules bound 16,052 / 23,356 at
row 0; the cube's four level-only parts ≤ 7,796 / 11,660; the largest prism part 398 / 596), passing in
`host-scene-r3`; the byte figures follow by arithmetic. `releaseAndRebuild` shows 0 part renderers after
`releaseGPU()`, the memory warning and `recreateContext()`, and an equal rebuilt frame (`sim-27`, `sim-26`). No
memory was measured on a device (ImplementationLock-100 first).

## D13 — Reasons that cannot fire on valid input (asserted; spec table)

| Reason | Argument | Test |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 16,052 at row 0 < 39,321 (tier 3) | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 scenes compile closed | `everyCurriculumLevelCompiles`, `everyPartIsClosed` |
| `polar`, `flatPrism` refusals | ≥ 3 positive radii; finite centres; depths 0.04 … 0.50 > 0 | `edgeLevelsAreClosed` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.03, 0.07, 0.24 > 0; segments ≥ 3; finite centres | `prismsShowTheirPointers` |
| `bevelledBox` clamp | bevels 0.08 < 0.22 and 0.03 < 0.065 | `prismsShowTheirPointers` |
| `Mesh.tube` refusals | radius 0.05 > 0; ≥ 2 points, pairwise ≥ 0.053446 apart | `beamsFollowTheField` |
| `CubicBezierChain` refusal | 4 finite control points per bend | `beamsFollowTheField` |
| drawn-chain `.mesh(part: "beam <e>")` | the path is the field's own walk (D4) | `beamsFollowTheField` |
| `sectorRing` refusals | 6 sectors, share 0.6, firstSpoke 0, finite base, heights > 0 | `crownsFollowTheFruits` |
| `MeshOutline.hueGlyph` refusal (lift) | circumradius 0.16 > 0 | `badgesShowTheirGlyphs` |
| `Mesh.merged` `.budget`; empty merge | largest part 3,548 < 262,144 (MeshBuilder.swift:13); foliage and flares built only when non-empty | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 17 items, each a valid mesh | `everySceneFitsItsTier` |
| prism cache eviction | ≤ 48 keys per row, 192 entries | `prismCacheEvictsOldestPastItsCap` (cap seam 4) |

The drawn-chain row was added by the plan (its fail-closed path, plan §Swift boundary) and is in the spec's table since
the checklist; all fourteen rows are the spec's. **Measured (T-020):** each row is asserted by the test named beside it
(14 of 14 found in the installed file); all of them pass in `host-scene-r3`, `sim-27` and `sim-26`.

## D14 — Replay strategy (spec §Replay strategy; R03-G16-04's converge amendment applied up front)

- Run: `replayGivesOneDigestPerSetting` compiles the 32 settings of the five still levels' witnesses (po-001 2
  settings, po-021 4, po-041 6, po-061 6, po-081 8: 26) and fx-small's 5-turn witness (6) at tier 3 twice each and
  compares the snapshots whole, with one digest per setting; `oneTurnChangesOnePrismKey` checks the field over all 418
  witness turns (exactly one prism key changes; 421 beam parts change in total) and the meshes over the 26 turns of
  the subset; `cacheEqualsCompileAndCountsPrismBuilds` checks the cache against `compile` on all four rows for the five
  still levels and the cube fixture and counts the 753 prism keys from the field over all 100 witnesses.
- Bound for the other 95 witnesses (492 settings): each setting is reached through the same `PhotonOrchardField.turned`
  (checked on all 418 turns); `compile` is a pure function of level, setting and row (no clock, randomness or shared
  mutable state; equality on a second compile holds wherever it is run, 32 of 32), so a second compile can differ only
  through state the compiler does not have; the counts and records of all 800 start and target scenes are pinned by
  the sweep's two digests (D3); and the probe runs the cache over every witness to 753 prism builds (`probe-r2`).
- Cost of running them all: 518 settings × 2 compiles at tier 3 plus 518 digests, measured at implement and printed
  as `PROBE replay-all-ms` by the phase-2 probe (Color Vaults' digests took about two thirds of its 24.5 s sweep);
  the subset stays the test. Estimate (analyze U6): about 1.16 million row-3 vertices at Color Vaults' 7.2 µs per
  vertex, about 8.3 s; with the shared sweep (about 12.3 s) and the probe lines' cache run (about 4.2 s) the probe test
  takes about 25 s. If its printed duration passes 30 s, the measurement moves into a second non-failing probe test,
  `probeReplayAllCost` (plan §Host SwiftPM commands).
- **Measured:** the measurement was split off at T-023 and runs as `probeReplayAllCost` in the serialized probe
  suite. Printed `PROBE replay-all-ms` (518 settings, twice each at tier 3, debug, one thread): `probe-r2` 22053.221,
  `host-scene-r3` 22370.588, `ci-mirror-a-a2` 22521.507, `sim-27` 24710.197, `sim-26` 29095.878 (and 134197.934 in
  the overloaded `ci-mirror-a`), about 2.7 times the 8.3 s estimate on the host; 0 `PROBE error` lines. In `probe-r2`
  `piecesAndRulesBound` (the shared sweep and the promised lines, in their own process) passed after 16.3 s and
  `probeReplayAllCost` after 22.1 s (suite 38.4 s). No run-check record holds the unsplit form: the 38.4 s quoted in
  the probe's header and T-023 is the split suite's total.

## Measurements at implement (2026-12-26)

- `compile-time` (release, `-DVISUALCORE_AUTOMATION`): `PROBE scene-compile-ms po-092 11.546`, under the 50 ms bound
  of SC-R03G1704-008 (printed, never asserted).
- `probe-r2`: `PROBE replay-all-ms 22053.221` for the 518 witness settings compiled twice at tier 3, about 2.7 times
  D14's 8.3 s estimate (single thread, debug); printed only, so the probe's replay moved into `probeReplayAllCost`
  (T-023), and `host-scene-r3` runs 31 tests in 3 suites in 52 s.
- `host-scene` / `-a2` / `-r2`: 38.1 s, 36.9 s, 39.3 s elapsed; `sim-27` 73 s and `sim-26` 78 s of test time.

## CI state at implement

To be recorded at the close (T-036): the next `ci` run after each push, read with `gh run list` (`ci-read`), and the
local mirrors `ci-mirror-a` and `ci-mirror-c` with their elapsed times. Read at reconcile (2026-12-26, `gh run list
--workflow ci.yml --branch main`, not a run-check): the runs headed by this gate's commits, 51917322091 (lift
`c5bd6e3c7`), 51918224262 (scene `c1b2ce99d`), 51921951025 (experience `53453a4c5`) and 51922386205 (polish
`105dec3b2`), all ended `cancelled` by later pushes (the probe and move commit `52ee78dae` and the mirror commit
`ee1dc5bf8` went out inside pushes headed by other gates' commits); no run headed by a commit of this gate has
completed, so `ci-read` stays open.

Local mirrors after the move (2026-12-26): `ci-mirror-a` stopped at its 540 s limit (exit 124) while another
project's test run held the machine at a load average of about 127; on a quiet machine `ci-mirror-a-a2` passed in
342.8 s (group a with Photon Orchard; 244.4 s before) and `ci-mirror-c` in 343.8 s (group c without it; 455.1 s at
R03-G22-02), both under the 432 s warning, so no fallback move. The move commit 52ee78dae was pushed with T-001 of
R03-G23-02 before these mirrors ran (an ordering slip; the mirrors on the same tree confirm the move).

Since then R03-G23-02 moved AuroraGeode, SnowflakeFoundry and GeodeLocksmith from group c to group a (commit
`bfb3a760a`); its mirrors on the final tree took 379.7 s for group a and 350.2 s for group c, both under 432 s.
