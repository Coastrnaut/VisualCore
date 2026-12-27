# Research: R04-F04 — Procedural surface, ribbon and shape compiler improvements (Round 4)

## 0. What was read and what was tried (2026-12-26)

**Sources read** (paths under `Packages/VisualCore/Sources/VisualCoreScenes/`; last commit of the package `c2a675fc2`):

- `MeshPlacement.swift`: `Mesh.translated` (:25), `Mesh.orthonormalFrame` (:99), `Mesh.sphere` (:121), `Mesh.capsule`
  (:144) with the private placement loop at its end.
- `PolytopeMeshes.swift`: `mesh` (:47), `chamfered` (:95), `edgeTubes` (:140); internal `converted`, `uniqueEdges`
  (:206) and `sideRange`.
- `CurveSampler.swift`: `CurveSamples.init(positions:closed:)` with the drop rule in a local function.
- `CurveMeshes.swift`: `RibbonWidth`, `Mesh.ribbon` (:32), `Mesh.tube(samples:)` (:82), `Mesh.merged` (:145).
- `MeshDigest.swift`, `MeshValidation.swift`, `MeshBounds.swift`, `ProjectedCoverage.swift`.
- VisualCoreRendering: `RenderHost.renderOffscreen(width:height:time:)` (RenderHost.swift:499), `PartMeshDrawing`,
  `MeshRenderer` (culls back faces, :173), `StillImageEncoder.writePNG(_:name:folder:)` (RenderMemoryCycle.swift:81).

The line numbers above are those of `c2a675fc2`. After this gate `translated` stands at :28, `orthonormalFrame` at
:102, `sphere` at :124, `capsule` at :147, `mesh` at :49, `chamfered` at :97, `edgeTubes` at :142 and `uniqueEdges` at
:192.

**Feasibility check.** The package was exported to a scratch folder outside the repository, the four lifts were written
there with the three edits of existing files, and a small program printed digests. It is a planning check, not evidence,
and nothing of it is committed. Results:

- the VisualCoreScenes target built in debug and in release; the type-check scan printed no slow expression in the
  sources;
- all 846 existing `VisualCoreScenesTests` tests in 84 suites passed with the edits in place;
- all twelve model digests were reproduced, and the debug and release programs printed the same digests;
- simulators were not run for this check. The evidence runs did so later (§Measurements at implement).

## Decisions

- **G1: L1 is one internal loop with a checked public front** (FR-R04F04-001, -002; clarify Q1).
  - `mapped(origin:x:y:z:scale:)` is the loop; `framed` checks and calls it; `aligned` builds the frame and calls
    `framed`. Vertex positions and normals are mapped in two loops.
  - Rejected: a frame struct (a fourth public type for five arguments); a `Mat4` argument (clarify Q1).
- **G2: the 1e-9 tolerance accepts every frame `Mesh.orthonormalFrame` returns.**
  - Reason: e1 is `direction × axis`, whose components are two components of `direction` and a zero, so
    e1 · `direction` cancels exactly before e1 is normalised. The remaining errors are a few roundings.
  - Measured over 2,000,000 directions, with components shrunk by 1e-5 … 1e-12 and near-equal components among them:
    largest |a · a − 1| 8.9e-16, largest pairwise dot product 1.7e-16, smallest handedness 0.9999999999999991. The
    tolerance is about a million times larger.
  - Precondition: `direction` is unit. `normalized` loses that only where |v|² under- or overflows. Multiples of
    (1, 2, 2) by 1e-155 … 1e150 are accepted; by 1e-160 and below, or 1e155 and above, `aligned` refuses. That is
    fail-closed and documented as a range of 1e-150 … 1e150.
- **G3: `Mesh.capsule` calls the internal loop, not `framed`** (clarify Q2; amendment A3).
  - A capsule from (0, 0, 0) to (1, 2, 2) · 1e-160 returns a mesh today, with normals that are not unit. Through
    `framed` it would throw. Calling `mapped` keeps every input's result.
  - With scale 1, `scale * p.x` is p.x exactly, so the evaluation order is the old one. 2,000 random capsules were
    compared bit by bit with a copy of the old loop: 0 differences.
  - Three pins are recorded from the unchanged source, one per helper axis of `orthonormalFrame`
    ([contract L1](contracts/l1-frame-placement.md)): `b3d87d11…`, `ad2af17c…`, `f3c9ada1…`.
  - A capsule profile uses `sin` and `cos`. `Mesh.uvSphere`, which does too, already has one pin for host and both
    simulators. One value per capsule holds on all three platforms (`capsule-pins-r2`, `scenes-27-x`, `scenes-26-x`).
- **G4: L2 exposes the two internal helpers and moves the tube loop** (FR-R04F04-003 … -005).
  - `PolytopeEdge.init(_:_:)` orders its indices, so first ≤ second always holds and (4, 2) names the edge 2-4.
    Whether it is an edge is checked by `edgeTubes`, which knows the polytope.
  - Rejected: a failable or throwing initialiser (it cannot know the polytope); tuples in the public signature (not
    hashable, no documentation place); an `edges` parameter with a default on the existing function (changes a
    baseline line).
- **G5: the L3 full mesh digest is `7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6`** (SC-R04F04-003;
  fixture, width 0.25, default normal).
  - It was computed twice: by the scratch build (debug and release), and by `model/r04f04_ribbon_check.py`, which
    restates the tangent rule, the double reflection and the ribbon formulas in Python without calling Swift. The two
    agree bit for bit, also for two more cases (`8012d4b8…`, `44649070…`).
  - The path uses only +, −, ×, ÷ and square roots, which IEEE 754 rounds correctly everywhere.
  - The frozen specify model is unchanged; the check is a second file that imports its vector and digest helpers.
- **G6: L3 checks every width and shares one drop rule** (FR-R04F04-006, -007; clarify Q3).
  - `CurveSamples.runs(_:)` returns index runs; the init uses their first positions. The ribbon passes the full position
    list to the init, so both see the same tolerance.
  - `Mesh.ribbon` sees only the widths of the runs' last ticks. A bad width inside a rest would pass unseen, so
    `tickRibbon` checks all T first (amendment A5).
- **G7: L4 refuses a quad when either triangle has no area** (FR-R04F04-009; clarify Q4; amendment A1).
  - The spec's first wording refused "a quad whose normal has zero length" and said a loop collapsed to a point is
    refused by it. That holds for the lower loop only. With the upper loop at one point, b − a and d − a still span a
    plane: the normal has length 1, and triangle (a, c, d) has c = d. The ribbon check prints normal lengths 1, 1, 1, 1
    and second products 0, 0, 0, 0 for the 2 × 2 square under an apex.
  - The contract therefore also requires |(c − a) × (d − a)| > 0, and both products finite. The two fixtures are
    unaffected.
  - Rejected: emitting one triangle for such a quad (changes the stated counts; clarify Q4).
- **G8: stills need a fixed camera; 64 × 64 is enough** (FR-R04F04-012, SC-R04F04-008; amendment A2).
  - The 4-pixel check compares the covered pixels' centre with the projected bounds centre. For an asymmetric shape they
    differ although the drawing is right, and by more the larger the shape is on screen.
  - Predicted with `ProjectedCoverage.mask` over the front-facing triangles, 64 × 64, vertical field of view 60°, camera
    target at the bounds centre, distance = factor × bounds radius:

    | Still | yaw 0.6, pitch 0.35, factor 2.2 (px) | yaw −0.6, pitch 0.35, factor 3.0 (px) | covered pixels at 3.0 |
    |---|---|---|---|
    | framed cube | 1.77 | 0.61 | 337 |
    | wedge cut-edge tubes | 4.65 | 1.33 | 62 |
    | tick ribbon | 6.60 | 1.37 | 110 |
    | frustum loft | 4.88 | 3.38 | 558 |
    | crystal joint | 0.67 | 1.51 | 211 |

  - With the usual framing (`SphereFraming`: yaw 0.6, pitch 0.35, factor 2.2) three of five stills would fail. With yaw
    −0.6, pitch 0.35 and factor 3.0 all five pass, the frustum with 0.62 pixels to spare.
  - A better check is available: compare with the CPU mask itself (`ProjectedCoverage.ratios(lit:)`, as the Round 3
    stills do). The spec and the plan require it beside the centre check
    (amendment A2).
  - `MeshRenderer` culls back faces, and the tubes, the ribbon and the frustum are open. The mask must therefore be
    built from front-facing triangles only, or it counts pixels GL never draws.
- **G9: no fused multiply-add.**
  - The object code of VisualCoreScenes and VisualCoreMath for arm64 macOS holds 0 fused instructions (`fmadd`, `fmsub`,
    `fnmadd`, `fnmsub`, `fmla`, `fmls`) in debug and in release, against 2,046 plain multiplications in the release
    VisualCoreScenes object.
  - The model's twelve digests and the ribbon digest match both builds. The spec's assumption holds on this toolchain;
    the pinned digests would expose a change on another.
- **G10: which CI job runs the suites.**
  - The new host suites join `VisualCoreScenesTests`. The job `host-tests` runs `swift test --package-path
    Packages/VisualCore` without a filter, so there is no group and no filter to edit. The round-two and round-three
    group filters do not apply.
  - The rendering stills need the ANGLE frameworks and run locally only, as every VisualCoreRendering test.
- **G11: cost** (release, planning machine, one run): L1 on 66,049 vertices 0.33 ms; L3 on 65,536 ticks 3.4 ms; L4 on
  16,384 points 0.93 ms; L2 on all edges of the chamfered octahedron with 32 sides (3,168 vertices) 0.18 ms.
  These are scratch figures; the recorded ones stand in §Measurements at implement.

- **G12: API delta.** The checker, run over the scratch copy before and after the lifts, adds 11 lines and removes
  none: seven functions, `PolytopeEdge`, its initialiser and its two properties. 0 declarations are undocumented.

## Checklist findings (2026-12-26)

- **G13: a loft can overflow with finite points.** Lower-loop steps of 1e160 have an infinite length while the cross
  products stay finite when the other side is short, so u would be ∞ ÷ ∞. The contract refuses a non-finite loop length.
- **G14: the five still predictions were computed again** by a separate Python script (its own tube, capsule, chamfer,
  projection and mask code, sharing only the models' vector helpers). All ten centre distances and five pixel counts of
  the G8 table came out the same.
- **G15: checks that could not fail.** The audit probe always exits 0; `check_documented_api.py` skips types the scanned
  folder declares; a test filter without a match exits 0; the `Curve*Tests` files hold free test functions, so no suite
  carries that name. The plan's rows 6, 18, 22, 33 and its tick rule changed for this.

## Round-three lifts in the same module

| Lift | File it adds (proposed there) | Existing files it edits | Overlap with this gate |
|---|---|---|---|
| `Mesh.beads(at:shapes:)`, `BeadShape` (R03-G21-04, **landed** in `f622e65c3`; ruled 2026-12-26 in place of `Mesh.echoStack`) | `MeshPlacement+Beads.swift` | Pendulum Timeglass's scene compiler | none in VisualCoreScenes sources; Pendulum Timeglass is also a capsule caller |
| `SpokeLayout.point` (R03-G21-04, **landed** in `f622e65c3`) | `SpokeLayout.swift` | none | none |
| `SphereFraming.farToNear` (R03-G17-05 or R03-G18-05, whichever implements first; added by analyze) | `SphereFraming+DrawOrder.swift` | `LitPartDrawing.swift` in VisualCoreRendering | none |

- R03-G16-06's `ScenePickCache.swift` landed on 2026-12-26 (`cd247bff2`): 6,556 declarations, 851 scenes tests in 85
  suites. R03-G21-04's `MeshPlacement+Beads.swift` and `SpokeLayout.swift` landed the same day (`f622e65c3`): 6,560
  declarations, 858 tests in 87 suites. The figures 846 and 6,551 above are those of the plan's scratch check.
- None of them edits `MeshPlacement.swift`, `PolytopeMeshes.swift` or `CurveSampler.swift`; this gate is their only
  writer.
- Shared by all gates: `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`,
  `docs/automatedtesting.md` and `README.md`. The lead writes them, one gate at a time (plan § Two writers). Gates that
  add files to other modules of the package are listed there too.

## Analyze findings (2026-12-26)

A small program built from a scratch copy of the plan's prototype (outside the repository; a check, not evidence):

- **G16: the height of the overflow test.** The loft of contract L4's overflow test, at height 1, throws at the area
  check. At height 1e-7 the prototype, which lacks refusal 5, returns a mesh with four texture coordinates that are not
  finite. The test at 1e-7 therefore finds a missing refusal 5, and the test at 1 does not.
- **G17: the tiny capsule.** From (0, 0, 0) to (1, 2, 2) · 1e-160 with radius 0.25 and 4 segments the result has 65
  vertices and 336 indices, not 74 and 384, because the revolution welds the two side rings. All positions are finite;
  the worst normal length is off by 5.6e-6. `framed` with the same axis throws.

## Measurements at implement (2026-12-26)

Build times, printed by `GeometryBuildTimeTests` and asserted by no test. The host-scenes and simulator columns are
debug builds inside a parallel run. No column is a device figure.

| Lift | Vertices / indices | `compile-time` (release host) | `host-scenes` | `scenes-27-x` | `scenes-26-x` |
|---|---|---|---|---|---|
| L1 | 66,049 / 393,216 | 0.364 ms | 87.76 ms | 126.469 ms | 80.265 ms |
| L2 | 3,168 / 9,216 | 0.353 ms | 3.245 ms | 10.724 ms | 7.894 ms |
| L3 | 131,072 / 393,210 | 5.968 ms | 532.35 ms | 592.678 ms | 367.565 ms |
| L4 | 65,532 / 98,298 | 1.117 ms | 161.539 ms | 47.443 ms | 41.157 ms |

Stills on iOS 27.2 (`stills-27-x`). The pixel counts equal the predictions of G8 and the offsets round to them.

| Still | Covered pixels | Offset (px) | Drawn / stray |
|---|---|---|---|
| `framed-cube` | 337 | 0.606 | 1.0 / 0.0 |
| `wedge-edges` | 62 | 1.333 | 1.0 / 0.0 |
| `tick-ribbon` | 110 | 1.366 | 1.0 / 0.0 |
| `frustum-loft` | 558 | 3.378 | 1.0 / 0.0 |
| `crystal-joint` | 211 | 1.514 | 1.0 / 0.0 |

The full SHA-256 of each PNG stands in the audit, §5. Memory of drawn meshes and device frame time: not measured.

## Pre-mortem

See [plan.md](plan.md) § Pre-mortem.
