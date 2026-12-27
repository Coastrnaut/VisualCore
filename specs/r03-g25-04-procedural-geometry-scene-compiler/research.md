# Research: R03-G25-04 — Geode Locksmith scene

Date: 2026-12-27. Read-only study of the repository at `65e290bd5` and an independent Python model. **Run** here means
the Python model was run; no Swift code was built or run for this plan. The contract's declarations were type-checked.

## Model

Folder `g2504` of the lead's private script copies (the lead installs it). Standard library only; it imports nothing
from the repository and reads the shipped curriculum resource as data.

| File | What it does |
|---|---|
| `rules.py` | the kernel's rules again, the ten fixtures, the stored levels |
| `builders.py` | the shared builders again: sphere, bevelled box, closure and winding check |
| `plan_solids.py` | the exact solids in fractions: faces, counts, edges, reach |
| `plan_scene.py` | contract §2 and §3 again as real meshes; camera; nearest-piece raster |
| `plan_run.py` | all figures; writes `plan_out.txt`; ends `RESULT all checks passed` |
| `plan_gaps.py`, `plan_extra.py`, `plan_stills.py` | gaps; outline differences and the dense geode; still pixels |
| `plan_dense.py` | the filled geode over all cuts (added at tasks) |
| `plan_probe.py` | writes the 341 promised lines `probe.txt` |

It reproduced first the three committed readout hashes (GeodeLocksmithGeodeTests.swift:46, :50, :54), and all 100
stored witnesses end solved. All its meshes were checked for closure, winding and positive volume: 3,528 different
parts, no fault, no position shared by two pieces.

Not covered: the Swift floating-point bits (so no mesh digest), the shared validation itself, GPU output, times.

## Figures computed again

Each figure stands in the amended spec, in the contract or here; the model computed all of them.

| Figure | Value |
|---|---|
| row sums, vertices | 1,568,316 / 1,262,372 / 899,420 / 669,020 |
| row sums, triangles | 820,152 / 650,456 / 451,976 / 346,376 |
| largest scene (gl-088 target) | 10,311 / 8,499 / 6,099 / 4,947 vertices |
| least scene (gl-023 start) | 6,430 / 5,042 / 3,614 / 2,462 vertices |
| rules bound | 17,112 / 14,664 / 10,488 / 9,336 vertices; 9,360 / 7,968 / 5,280 / 4,752 triangles |
| records digests | `81412dcf…`, `cb7c2655…` (full values in the contract; no detail row enters them) |
| parts | 9, 10 for R = 2 (60 scenes each); 11, 12 for R = 3 (40 each) |
| cache keys | 1,408 on one row, at most 24 per level; 4,819 and at most 84 on four rows |
| bounds | radius 3.459, 4.457, centre (0, −0.15, 0); every vertex inside |
| refusal population | 550: 382 boards, 30 `rings`, 68 `turn`, 30 `normal`, 30 `offset`, 10 `locked` |
| edits, settings, pinned witnesses | 366, 466, 23 |
| counterexamples | 20 settings, 91 starts, 16 edits |
| still coverage | 25,496 … 25,569 px |
| phone, 390 × 844 | cells 42.4 pt (R = 2) and 32.1 pt (R = 3) apart; geode 345 pt wide |

### The rows against the tier budgets

| Tier | Budget, vertices | Rules bound | Share | Largest curriculum scene |
|---|---|---|---|---|
| 0 | 262,144 | 17,112 | 6.5 % | 10,311 |
| 1 | 157,286 | 14,664 | 9.3 % | 8,499 |
| 2 | 91,750 | 10,488 | 11.4 % | 6,099 |
| 3 | 52,428 | 9,336 | 17.8 % | 4,947 |

Draw calls and instances: at most 12 of 32 and of 1,638. The rules bound takes three cube studs (92 vertices, 108
triangles each); a ball has 37 and 60 on rows 1 … 3, so its segments do not enter the bound. Every scene has strictly
fewer vertices on each next row.

## What the plan changed in the spec

The lead ruled that the spec is amended in place (2026-12-27). Ten statements were corrected:

| # | Statement | Value now | Why |
|---|---|---|---|
| 1 | FR-004, C5: reach of a crystal | 0.2802 | the integer offset 7,280 gives a corner at 0.280156 |
| 2 | C3, C5, C8: height of a full pointed crystal | 0.595 on rows 0, 1; 0.62 on rows 2, 3 | the ridge bevels cut the tip |
| 3 | C6: ball segments on tiers 2 and 3 | 3 | the stud then shows at least 8 px on row 3, so the floor of 6 holds on all tiers |
| 4 | stud on row 0, R = 2 | 14 px | a faceted ball is smaller than its sphere |
| 5 | gap ridge to seat; a ring's flat side | 0.024; 0.874 of the circumradius | the sectors end 0.9° before the corner |
| 6 | gaps ridge to stud, seat to stud | 0.032, 0.105 | outlines of cube and ball, not their circles |
| 7 | C5: why `chamfered` is not used | four reduced side normals are 30 long, two 3, the base 1 | `HalfSpace.reduced` (ExactPolytope.swift:66); at depth 400 and 700 it removes 6 and 8 faces |
| 8 | pixel counts of the stills on row 0 | crystals 1,355 … 2,352, cut 390 … 620 | counted on the meshes |
| 9 | filled geode; seat visibility on row 3 | 122, 55 and 53 px with cut and marks (K4 below); 57 % of the area | counted on the meshes |
| 10 | Exit gates | row `sim-build` | build once |

Besides: 84 cache entries on four rows (the cut has no row) and six lifted pieces (ruling R1).

## What the checklist added

Computed on 2026-12-27 with the same model (its shapes, camera and raster), beside `plan_run.py`, whose output and
`probe.txt` were unchanged by it:

| Figure | Value |
|---|---|
| least visible pixels of one end triangle | 61 (R = 2, row 0), 36 (R = 3, every row) |
| least visible pixels on row 1 | standing 115, stub 64, seat 65, verdict 88, fault 35, ridge 136, stud 8; row 2 equals row 3 |
| end triangle, seen from above | to a seat 0.005, an excess star on a kept cell 0.130, a crystal 0.141, a stud 0.187 |
| ridge to a crystal; crystal to its seat | 0.148; 0.037 pointed, 0.020 block on rows 2 and 3 |
| ring 2 turning over the crystals of ring 3 | seen from above it overlaps them by up to 0.067; lifted by 0.62 it keeps 0.104, below a lift of 0.52 it would touch them |

An end triangle also comes within 0.001 of a druse crystal seen from above. In space they are apart: at the triangle's
height the druse crystal is only its tip.

## Corrected at tasks, 2026-12-27

- **Bytes (K1).** `plan_probe.py` and `plan_run.py` counted 64 bytes per vertex. `Mesh.byteSize` (MeshCache.swift:8)
  counts 32 per vertex and 12 per triangle: 659,904, 564,864, 398,976 and 355,776 bytes for the four rows
  of the rules bound. Of the 341 promised lines only `memory` changed.
- **Largest part (K8).** `plan_run.py` added the crystals of all three rings as one part and printed 6,048 on row 0. It
  now lists 12 parts and prints 5,184, as the documents and the probe say.
- **Dense geode (K4)**, 36 crystals, 36 targets, R = 3:

| Setting | Standing, stubs | Parts | Row 0 | Row 3 | Judgement |
|---|---|---|---|---|---|
| `000/2/0` | 21, 15 | 12 | 16,023 / 8,730 | 8,883 / 4,506 | missing:-3.1 |
| `000/0/3` | 36, 0 | 11 | 16,959 / 9,328 | 9,099 / 4,564 | solved |
| `100/2/0` | 21, 15 | 12 | 16,023 / 8,730 | 8,883 / 4,506 | missing:-3.1 |

  Least visible pixels with every occluder drawn, rows 0 and 3: `000/2/0` standing 140, stub 64, seat 87; `000/0/3`
  standing 122, seat 73. Over all 42 cuts: standing 122 (`000/0/-1`), stub 55 (`000/2/2`), seat 53 (`000/5/-3`), above
  the floors of 90, 45 and 50. The older 122, 90 and 73 left out the cut and the marks.
- **Empty key (K5).** Two of the 466 witness settings have one: gl-060 at `13/5/-2` (`missing:-2.1`) and gl-086 at
  `334/2/-3` (`missing:2.-3`). No witness edit turns a ring onto itself, so only the dense geode shows that case.

## Decisions

### D1. Inputs

`GeodeLocksmithGeode.readout` gives the placed cells per ring (row-major), the key, the target and the physical
judgement in one call. `judge` and `readoutHash` give only the two closing lines. *Rejected*: `onCutSide` in the scene,
a second place that could decide.

### D2. Counts

A solid's mesh has Σk vertices and Σ(k − 2) triangles over its k-sided faces (PolytopeMeshes.swift:49). A 6-sided prism
has 36 / 20, a sector of one step 24 / 12, a 12-sided outline 72 / 44. The table stands in contract §2.2 and §2.5.

### D3. Crystals as exact solids

- `HalfSpace` allows coefficients to 32,768 and offsets to 2³⁰; `ExactPolytope` allows 64 cuts. The recipes need 60,
  33,320 and 30.
- The offsets of the caps make all six meet in one point: 28 · 620 = 17,360, and they meet the sides at
  17,360 − 28 · 360 = 7,280.
- The stub is a lower start box, not one more cut, so its flat top needs no half-space.
- `chamfered(_:depth:)` takes the sum of two *reduced* face normals. The block's normals are all of length 1, so its
  cuts are even. On the pointed crystal they are not (change 7).
- *Rejected*: `Mesh.bevelledBox` for the block (rounded, more vertices, another look than the druse); revolved shapes
  (not six-sided planes).

### D4. Frames without trigonometry

The six layout points of `HexCell.directions` are unit vectors to 1.2e-16. Using them ties a block's turn to the same
constants as its place, so the two cannot drift. Turning a pointed crystal would give the same shape in other vertex
order and needlessly other bits; the druse uses the same frame. Only the end triangle's `polar` needs an angle.

### D5. Cache

Kept bits rather than the key's cells: they are exact, at most 18 and independent of the target. The cut has the same
mesh on all rows. On four rows a level needs at most 84 keys so 256 entries never evict; the
eviction test uses a limit of 2 (the nearest game's seam). The turn is in the shell's key although two rings could give
equal bits by chance; the ring is in it as well.

### D6. Outlines

`glyphShape` 0 and 1 give disc and triangle with the first corner to the north. The six-pointed star is
`polar([outer, inner] · 6)` from 0. *Rejected*: `MeshOutline.star(points:outer:inner:)`, whose tips stand 30° away: a
fault star of 0.45 would then come within 0.008 of the ridge.

### D7. Visible pixels

`ProjectedCoverage.mask` answers "is anything here" and `CoverageLayers` "how many layers", not "what is in front".
Four look suites keep a private depth raster: AuroraGeodeLitStillTests.swift:315, PhaseGardenLitStillTests.swift:406,
TimeLockLabyrinthLitStillTests.swift:320 and PendulumTimeglassLitStillTests.swift:225. SC-006 needs one on the host, and
Snowflake Foundry's spec needs one too. Ruling R1: R03-G24-04 lifts it, this gate adopts it, and no private copy is
written. Dropping back faces first gives the same picture in the nine stills and halves the work; it stays optional.

Pixel tests per picture (model, bounding boxes of the triangles): row 0 mean 340 thousand, most 432 thousand without
floor plate, core plate, crust and druse; row 3 mean 323 thousand.

### D8. Stills

Least visible pixels per kind over the nine stills: seats 524, cut 388, verdict 140, fault 66, crystals 1,355, druse
235, shells 7,718, geode 10,131. The second measure redraws with `PartMeshDrawing` without one kind and counts pixels
that differ; at least half of the CPU count must. The verdict's 140 px (gl-001 start) and the fault's 66 px are the
tightest.

### D9. Time and CI

Group a took 336.5 s after Aurora Geode left (`R03-G23-04.ci-mirror-a-r2`). Aurora Geode's scene suites took 72 … 75 s
for 38 tests. This scene has 82 % of its largest scene's vertices, 466 witness settings (411 there) and the readability
pass on top. So 40 … 90 s more are likely, and group a, relieved of Snowflake Foundry, probably stays below 432 s. This
is an estimate; the row decides.

## Interface with R03-G24-04

Read from its `contracts/lift.md` of 2026-12-27; both contracts use the same names.

| Piece | Name (its contract section) | Use here |
|---|---|---|
| stamped assembly | `CurriculumBandAssembly.assemble(…, stamped:)` (L1) | forwarded there, checked by `host-core` |
| facet and cell images | `HexSymmetry.facetIndex(_:)`, `images(of:shift:)` (L2) | the same |
| place check | `CurriculumDocument.standsInPlace(bands:perBand:idPrefix:place:)` (L3) | the same |
| fewest-left repair | `CurriculumRepair.locked(_:maxRounds:mostLocked:probe:variables:)` (L4) | the same |
| layout | `HexLayout.point(_:origin:)`, `direction(_:)`, `rowStep` (L5) | `cellCentre`, frames, cut, stud and druse places |
| raster | `ProjectedCoverage.nearest(_:viewProjection:size:)` (L6), debug and automation builds only | `readabilityFloors`, `everyKindIsSeen` |

R03-G24-04 forwards this game's curriculum code itself. This gate only checks that `host-core` passes with every stored
digest unchanged.

## Open until Swift runs

Mesh and scene digests, compile time, suite time, the raster's exact counts, still hashes, lit coverage.
