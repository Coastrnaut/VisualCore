# Research: R03-G23-04 — Aurora Geode: procedural geometry scene compiler

Inputs: the clarified spec (C1 … C9, Q1 … Q5 binding); the archived `/speckit-plan` prompt with its canonical
overrides; the executed plans of R03-G21-04 (Phase Garden) and R03-G20-04 (Time-Lock Labyrinth); the code at
`8470fde07`; the independent model of this step. "Model" marks a value of the model; "after <row>" marks a value only
Swift can give. No value here is a device measurement.

## Model

Place: `.autonomy/private/lead-scripts/g2304` (`run_all.py`, `agrules.py`, `agfixtures.py`, `agsolid.py`, `agmesh.py`,
`agscene.py`; outputs `out.txt`, `probe.txt`). It is written again from the rule text and imports no repository code
and none of the specify draft's scripts. Rules use integers and cross-multiplication; the crystal uses exact plane
triples; vertex counts come from the builders' formulas and are checked against meshes built again in Python. Floats
measure places and gaps and decide no fact. Result: 89 passed, 0 failed, 3 figures of the spec differ; about 5 s.

It reproduces 26 committed facts first and stops on a mismatch:

- resource file SHA-256 `221b1d0d046bace9797632c80c0f226ceb0757729f8397d8a8f51fed87027715` and catalog digest
  `264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455` (AuroraGeodeCurriculumTests.swift:47);
- the readouts of `r03-g23-fx-small` at its start (`8c06f581…`) and at `3.1/3,2.1/5` (`c2156876…`)
  (AuroraGeodeCrystalTests.swift:43, :47);
- the ten fixture fingerprints (AuroraGeodeLevelTests.swift:33–42) and nine judgement digests
  (AuroraGeodeCrystalTests.swift); `wide` has none, since it passes the digest limit of 8,192 settings;
- the ids in order; every witness legal, ending on its stored and solved target; 99 dark starts and one stray (ag-082).

### Figures that differed from the spec's draft

The spec was corrected on 2026-12-26 (plan R7), so its column shows the draft's figures.

| Figure | Spec draft | Model or code | Effect |
|---|---|---|---|
| Shortest rod | 0.42 | 0.427 (0.7071 − 0.28), so 0.43 | text only |
| Lane span on a facet | ±0.41 | ±0.41 for curtains, ±0.42 for badges and curtain glyphs, ±0.54 for the dark frame | all fit: the frame stands 0.70 outward, where nothing else is |
| VisualCore public declarations | 6,571 | 6,591 at `8470fde07` | the row compares with the committed file, not with a number |

Everything else the spec states is reproduced: parts, all vertices and triangles of its two tables, the rules bound, the
row sums, the records digest, 3,003 rays with 880 spills and 305 half steps, 89 targets, 81 and 219 of the
counterexamples, 1,897 and 35 keys, the step counts and all eight hit distances after rounding. The model adds four
crystals of the rules' extremes and all fixtures: 79 crystals instead of 74.

## D1 — Reuse audit

| Need | Shared code used | Owning module |
|---|---|---|
| place on the lattice | `LatticeLayout.cellCentre` (:17) with size (W + 1, H + 1, 1) | VisualCoreScenes |
| bed, ring, frame | `Mesh.band` (MeshPlacement.swift:80) | VisualCoreScenes |
| crystal | `ExactPolytope(boxMin:boxMax:)` (ExactPolytope.swift:180), `clipped(by:)` (:232), `PolytopeMeshes.chamfered` (PolytopeMeshes.swift:97), `mesh` (:49), `Mesh.framed` (MeshPlacement+Frame.swift:35) | VisualCoreMath (`ExactPolytope`), VisualCoreScenes (the rest) |
| panes, curtains | `Mesh.bevelledBox` (MeshShapes.swift:366), `Mesh.framed`, `Mesh.merged` (CurveMeshes.swift:145) | VisualCoreScenes |
| pins, pips, badges, corner beads | `Mesh.beads` (MeshPlacement+Beads.swift:35), `BeadShape` (:13), `MeshOutline.glyphShape` (MeshOutline+HueGlyph.swift:40) | VisualCoreScenes |
| ball or block | `Mesh.dialMark` (MeshPlacement+DialMark.swift:23) | VisualCoreScenes |
| rods, diamond | `Mesh.capsule` (MeshPlacement.swift:147), `Mesh.flatPrism` (:61) | VisualCoreScenes |
| closure, budget, cache | `SceneMeshBuild.closed` (:35), `SceneRowPlan.firstFitting` (:28), `FamilyBudget.round3` (BatchPlanner.swift:132), `MeshCache` (:21, `mesh(for:)` :65) | VisualCoreScenes |
| bounds, camera, coverage | `MeshBounds.sphere` (:41), `SphereFraming.authoredCamera(centre:radius:aspect:)` (:138), `ProjectedCoverage` (:48, :136) | VisualCoreScenes; `OrbitCamera` in VisualCoreMath |
| drawing | `PartMeshDrawing` (:44), `RenderHost.renderOffscreen` (:499) | VisualCoreRendering (iOS) |
| hashes, vectors | `StableHash.sha256Hex` (StableHash.swift:53), `Vec3`, `HalfSpace` | VisualCoreMath |
| record text, reason codes | `CurriculumText.joined`, `ReasonCodedError` | VisualCoreSimulation |
| still files in tests | `StillProbe` | VisualCoreRendering (iOS) |
| stills folder in tests | `RegressionFixtures` | VisualCoreTestSupport |

The game's own types live in `AuroraGeodeScene` and `AuroraGeodeExperience`; no VisualCore module gains a component.

**Search for a helper with two real callers** (round-three games at `8470fde07`):

| Candidate | Other real caller | Decision |
|---|---|---|
| facet frame (edge middle, outward, along, up) | none: Wavefront Weaver builds its slab from `orthonormalFrame`, Gradient Locksmith from polar spokes, and Snowflake Foundry and Geode Locksmith have no scene | stays in the game (C9) |
| chamfered polytope slab laid flat | none: no game calls `PolytopeMeshes.chamfered` yet | stays |
| exit point of a ray | none | stays |
| steep authored camera | none: Moire Observatory keeps the shared view | stays (Q2) |
| **glyph badge** (a flat prism of `glyphShape`) | **three private copies**: `glyphBead` in TimeLockLabyrinthSceneCompiler.swift:262, `badgeMesh` in PhaseGarden's (:302) and PendulumTimeglass's (:245) | a true lift candidate. It would change VisualCore, so it is not done here; Aurora Geode adds no fourth copy (plan R5) |

**Copy check.** No public name of contracts/scene.md occurs in `Packages/` at `8470fde07`. The prefix is the full
`AuroraGeodeScene…`, since `Aurora…` belongs to the experiences Aurora and Aurora Loom.

**Packaged manifests.** None of the nine `docs/apps/*/package-manifest.json` names Aurora Geode (`manifest-none`).

## D2 — The crystal solid

In sixteenths of a step: box (0, 0, 0) … (16 W, 16 H, 4), then per bevel k its own half-space with the offset times 16,
then `chamfered(depth: 1)`, then one `framed` call with origin (−W ÷ 2, 0.10, H ÷ 2), x → (1, 0, 0), y → (0, 0, −1),
z → (0, 1, 0), scale 1/16. The frame is right-handed: x × y = (0, 1, 0).

- n facets give 3 n chamfers, 24 n vertices and 16 n − 4 triangles (model, exact, 79 crystals: 69 of the curriculum,
  the fixtures and four extremes). Each solid is closed (every edge shared by two faces, V − E + F = 2) and keeps every
  original face.
- At most 28 of 64 cuts (4 bevels + 24 chamfers); coefficients at most 2; the largest offset is 431.
- The builder tests closure in Swift: all 800 focus and 20 fixture scenes (`host-scene`).

## D3 — Facts and places

One `readout` per snapshot gives present facets, exits, aurora and the physical judgement. `readoutHash` and `judge`
evaluate the kernel again for the two closing lines; `judge` differs only on a certified-impossible level. The scene
computes places only:

- **Exit point.** With (dx, dy) the band's compass step and (a, b, d) the plane of the first facet the readout names for
  it: t = (d − a x − b y) ÷ (a dx + b dy) and exit = (x + t dx, y + t dy). `HalfSpace.slack(at:)` gives the numerator.
  t is a whole or half number, so the point is exact. For a spill both facets give the same point (880 of 3,003 rays).
- **Facet frame.** Corners counter-clockwise: E (W, se) → (W, H − ne); NE → (W − ne, H); N → (nw, H); NW → (0, H − nw);
  W → (0, sw); SW → (sw, 0); S → (W − se, 0); SE → (W, se). Middle = half the sum; outward = (dx, 0, −dy) as a unit
  vector; along = (−dy, 0, −dx) as a unit vector; up = (0, 1, 0). `framed(x: along, y: up, z: outward)` is
  right-handed: along × up = outward.
- **Lane b** lies (b − 1) · 0.30 along from the middle.

## D4 — Records and digests

The texts are those of contracts/scene.md §3. Model: the 200 records texts joined give `d94f22a1…` (equal to the
draft); fx-small's solution gives `cf5aba27…`. Two settings of one level have equal records exactly when they are equal,
because the source and fan lines hold every x, y and aim.

## D5 — Refusals

Order: `tier`; `sources`; per source aim, point, shared; then locked sources. `isBoard` (AuroraGeodeSolver.swift:263)
checks the same conditions. Model: 8,000 altered settings of 20 levels are accepted by the ordered list exactly when the
unordered condition holds, and all five setting reasons occur. They come from Python's random generator, so they stay a
figure of the model only. The Swift test compares with `isBoard` itself on 2,541 enumerated settings (contracts/scene.md
§7, plan point P6); the model gives 759 boards, 30 `sources`, 56 `aim`, 1,562 `point`, 36 `shared` and 98 `locked`.

## D6 — Detail rows and budget

`FamilyBudget.round3(.crystalSolids, tier:)`: 262,144 / 157,286 / 91,750 / 52,428 vertices, 32 draw calls,
8,192 / 4,915 / 2,867 / 1,638 instances.

| Row | Rules bound (vertices / triangles) | Share of the budget | Curriculum maximum |
|---|---|---|---|
| 0 | 18,981 / 26,952 | 7.2 % | 12,563 |
| 1 | 13,057 / 16,788 | 8.3 % | 8,457 |
| 2 | 12,317 / 15,448 | 13.4 % | 8,003 |
| 3 | 8,089 / 8,676 | 15.4 % | 5,095 |

No legal scene steps down, so the step-down is tested through the internal budget parameter: ag-077's target (12,563 /
8,443 / 7,933 / 4,997) with 9,000, 8,000, 5,000 and 4,900 vertices takes rows 1, 2 and 3 and is refused once. Rows 1 and
2 share the bevel (2); they differ in the ball, the rod and the small sphere, and every scene still shrinks strictly
from row to row.

## D7 — Cache

`MeshCache(maxEntries: 256)` with the packed key of contracts/scene.md §5. Points have y · 11 + x ≤ 120, so a code is at
most 967 and fits 1,024. No two parts share a key on the 100 witnesses (model). Phase Garden needs an intern table
because its records are long strings; here the key is short and exact, so there is nothing to reset.

- Witness replay: at most 35 keys per row and level, 140 on four rows, so nothing is evicted; at most 994,896 bytes on
  row 0 at the cache's 32 bytes per vertex and 4 per index.
- Free play on a 10 × 10 level with four sources can reach 11,888 keys. The cache then evicts the oldest; a later use
  builds again and gives an equal mesh. `sceneCacheEvictsOldestPastItsCap` tests this with a small cap.
- `partBuilds` after the witness of a level equals its key count (`PROBE cache_keys`).

## D8 — Camera, drawing, stills

`camera` = `SphereFraming.authoredCamera(centre:radius:aspect:)` of the snapshot's sphere, then yaw 0 and pitch 1.0
(both are settable on `OrbitCamera`, OrbitCamera.swift:17, :19). Bounds: the bed's 48-gon has corners on both axes, so
the box is ±R and the sphere is centred at (0, top ÷ 2, 0) with radius √(R² + (top ÷ 2)²). The top is 1.065 (curtain
mark), 0.99 + 0.10 (n − 1) (pips of n sources) or 1.225 (stray diamond), whichever is highest.

| Still | Radius | One step | Rod | Curtain | Badge |
|---|---|---|---|---|---|
| ag-001 | 4.334 | 23.5 px | 1.41 | 5.2 | 5.6 |
| ag-021 | 4.336 | 23.5 px | 1.41 | 5.2 | 5.6 |
| ag-041 | 5.429 | 18.7 px | 1.12 | 4.1 | 4.5 |
| ag-061 | 4.343 | 23.3 px | 1.40 | 5.1 | 5.6 |
| ag-081 | 5.847 | 17.3 px | 1.04 | 3.8 | 4.2 |

A rod of about one pixel is covered by at least one sample in most rows of pixels only; the coverage test allows one
pixel of slack for this. Measured: 100 % drawn, 0 % stray (`sim-27-r2`).

### Hidden badges

The model casts 13 sample points of every matched target badge (its curtain is lit) against all lit curtains, from the
authored camera, over the 100 targets. "Hidden" means more than half of the points.

| Facet | E | NE | N | NW | W | SW | S | SE | All |
|---|---|---|---|---|---|---|---|---|---|
| hidden | 10 | 21 | 139 | 15 | 5 | 0 | 0 | 0 | 190 |
| matched badges | 159 | 61 | 139 | 53 | 136 | 65 | 144 | 59 | 816 |

A curtain 0.90 high hides 0.90 ÷ tan 1.0 = 0.58 behind it, and the badge stands 0.34 behind. An unlit badge is never
affected by its own curtain, since it has none. Variants tried:

| Variant | Hidden of 816 | N alone (139) |
|---|---|---|
| curtain top 0.62 | 170 | 139 |
| curtain top 0.52 | 139 | 139 |
| curtain top 0.42 | 0 | 0 |
| badge 1.00 outward | 175 | 139 |
| badge 1.10 outward | 153 | 139 |

In the five opaque stills 13 of 47 badges are more than half hidden, at least one in each still (on N, W and other
facets; checklist measurement on the model's row-3 meshes at 1,024 px, without the slab). At least 0.40 of every
curtain, 0.82 of every corner bead and the whole of every curtain mark stay in sight.

This is ruling R1. The stray diamond covers about 54 % of the circle below it.

## D9 — Closed parts and gaps

The model merges every part of 13 scenes on four rows (764 parts without the crystals), welds equal positions and finds
each one closed, consistently wound and with positive volume, so no two shapes of one part share a position. Gaps:

| Between | Gap | Between | Gap |
|---|---|---|---|
| neighbouring curtains | 0.080 | ball and first pip | 0.060 |
| neighbouring badges | 0.060 | ball and rod | 0.050 |
| curtain and its mark | 0.015 | pip and pip | 0.020 |
| rod and its mark | 0.015 | dark frame's flat and the badge (seen from above) | 0.007 |
| pane top and rod | 0.070 | | |

Nothing reaches more than 0.94 out from its facet, and everything stays at least 0.61 inside the bed's flat sides (205
scenes). Different parts may cross: a rod passes through another light's mark (C2). Of 3,003 rod marks, 98 touch another
light's mark, none lies inside one, and 40 overlap a mark of another fan.

## D10 — Determinism and pins

Five pins: ag-001, ag-021, ag-041, ag-061 and ag-081 at their targets, tier 0. They start as "RECORD", print
`PROBE scene-digest <id> <hex>` and are written after two agreeing exit-0 host runs; `pin-set` fails while one is
left. Values: quickstart, §Measured values. The optimiser changes the last bit of sine and cosine (R03-G21-04), so
pins are compared only in debug builds; records digests hold in every build. iOS 26.5 at X-R03-G23.

## D11 — CI

`R03-G23-03.ci-mirror-a` 352.6 s + 90 … 115 s = 443 … 468 s, above 432 s before any other gate's additions. Aurora
Geode alone: core suites about 63 s and scene suites about 130 s, so the new group is expected at 150 … 200 s. The rule
and the edit are in plan.md §CI. On CI the runners are about three times slower; 200 s locally is about 10 minutes of
the job's 45.

## D12 — Replay and test cost

One sweep is computed once per process: 200 settings on four rows, 4,195,380 vertices. Phase Garden's focus sweep had
3,352,972 and 1,696 further scenes at row 3; its host run took 123 … 137 s. Expected here: 100 … 150 s. The replay test
compiles 26 settings twice at row 3. The step test compares records and mesh digests of 411 settings through one cache
per level. No test asserts a time.

## D13 — Memory

A snapshot at the rules bound: 1,538,208 bytes on row 0 and 621,808 on row 3 (64 bytes per vertex, 12 per triangle). A
drawing keeps one snapshot and one set of GPU copies. Device figures wait for the device campaign.

## D14 — Rejected as duplicates

`Mesh.sectorRing`, `SpokeLayout`, `Mesh.loft` and `Mesh.tickRibbon` fit no shape here; `PolytopeMeshes.edgeTubes` gives
open tubes. Wavefront Weaver's facet slab is a single tilted plate with its own frame, not a crystal.

## Risks carried on

| Risk | Handling |
|---|---|
| R03-G23-03's ledger gate is still open | wave 1 checks it; this gate is not recorded before it |
| Another gate takes group h or edits `ci.yml` first | the letter and filters are read at the edit |
| Another gate changes a builder of `VisualCoreScenes` before the pins are written | pins are written from the tree of the scene commit; the tick names the tree hash of `Packages/VisualCore` |
| The manifest is shared with other gates' uncommitted work | the lead stages this gate's hunks only |
