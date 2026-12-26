# Feature Specification: R03-G17-04 — Photon Orchard: procedural geometry scene compiler

**Feature Branch**: `r03-g17-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G17-04 (migration ledger, game feature of experience R03-G17) · FR-R03G1704-###,
SC-R03G1704-###, T-R03G1704-###

**Input**: the archived R03-G17-04 `/speckit-specify` prompt (round3.md lines 18446–18448) with the canonical overrides
of the invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and
context ownership." Product intent: "Route colored beams to activate fruit in a 3D glass orchard." Hero art: "floating
crystalline fruits flare above dark foliage; GLSL hue transforms, procedural glass polygons, spline light tubes and
glow." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12; secondary glyph code." Solver
basis: "constraint propagation + backtracking with uniqueness proof." Math basis of this game (R03-G17-01, committed):
an orchard is a box lattice of 2 … 64 cells, each side 1 … 5 (PhotonOrchardLevel.swift:105–109), holding 1 … 4 emitters
(a cell, an axis direction 0 … 5 and a hue each), 1 … 8 prisms (a cell, a hue shift 0 … 11 and a direction), 1 … 4 of
them turnable, 1 … 6 fruits (a cell and a target hue) and 0 … 16 leaves (:111–119, :132–160); directions are the shared
`LatticeAxis` (+x, +y, +z, −x, −y, −z, raw 0 … 5, LatticeAxis.swift:14–24). A beam leaves its emitter's cell along its
direction and steps cell by cell: an empty cell is passed, a leaf ends it `leaf`, an emitter `emitter`, a fruit
`fruit(i)`; a prism adds its shift to the hue (`HueStep.adding`, h_next = (h + δ) mod 12) and sends the beam along the
prism's direction at the setting, and the beam ends `loop` when a (prism, direction, hue) key repeats; leaving the
lattice ends it `out` (`PhotonOrchardField.trace`, PhotonOrchardField.swift:253, walk :550–597). A fruit is dark when no
beam arrives, ripe when beams arrive and all carry its target hue, bruised otherwise; a setting solves when every fruit
is ripe and no beam is lost (`physicalJudge` :299; `judge` :290 says `impossible` on a `certifiedImpossible` level). The
secondary glyph code is `HueStep.glyph` (HueRing.swift:123–125): shape raw ÷ 3 (circle, triangle, square, diamond) and
marks raw mod 3 + 1. The layer axis is lattice z (the `lift` idea, PhotonOrchardCurriculum.swift:80–81).

**Source provenance**: the archived specify prompt of R03-G17-04 (`python3 scripts/planning_index.py prompt --feature
R03-G17-04 --stage specify`); the R03-G17 design in `docs/archive/planning/rounds/round3.md` §17 (line 18143; the
renderer recipe at lines 18165–18167: "GLSL color wheel, translucent solids and emissive edge tubes", the visual
signature, and "Rebuild resources after EGL context loss from CPU scene descriptor");
`docs/catalog/experience-catalog.json` (R03-G17, family "Chromatic logic", premium, line 13632); R03-G17-01 (level,
field, play, puzzle), R03-G17-02 (solver, replay) and R03-G17-03 (compiler and the stored 100-orchard curriculum
`PhotonOrchardCurriculum.json`, SHA-256 of the file `219456cc…`, catalog digest `135b76fe…`), all recorded pass (commits
d382be26b, 61e36961f, 524cdbbf7); the scene compiler of Color Vaults (R03-G16-04, the latest, converged; its spec,
research and §Converge amendment) as the pattern; the shared geometry of VisualCoreScenes (R03-F04 geometry, R03-F06
batching) and the shared drawing of VisualCoreRendering. Facts were checked read-only at commit `1cbaa20e4`; every
number below comes from the independent model of §Model predictions over the committed resource.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G17 only. It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no
  presenter, registration, `project.yml` link or `xcodegen generate`: Photon Orchard becomes a registered candidate with
  linked products at R03-G17-10 and is integrated at X-R03-G17. The experience is premium; entitlement comes from the
  shared purchase controller, and nothing in this feature touches it. No advertising of any kind.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn through
  the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature draws its
  meshes with the shared Lambert part drawing only, to prove the geometry. GLSL hue transforms, glass, glow, beam
  colours and animation (the visual signature) belong to R03-G17-05 and later.
- **Device-only items:** none in this gate (frame time and memory on D1–D3 belong to the device campaign after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G17-01 (pass): `PhotonOrchardLevel` (PhotonOrchardLevel.swift:101; limits :103–123; `latticeSize` :269,
    `turnablePrisms` :275, `startSetting` :282, `object(at:)` :298, `fingerprint` :241), `PhotonSetting` (Field :62),
    `BeamReadout` (:114; at most 576 prism entries and 2,885 cells per beam, :113), `FruitState` (:140), `FruitReadout`
    (:152), `PrismReadout` (:174), `PhotonJudgement.canonicalText` (:224), `PhotonOrchardField.readout` (:262),
    `judge` (:290), `physicalJudge` (:299), `turned` (:335), `readoutHash` (:420), the colour-free descriptions
    (`describe` fruit :475, prism :493, beam :506) and `PhotonOrchardPuzzle.isBoard` (PhotonOrchardPuzzle.swift:64: one
    direction per prism, every direction 0 … 5, every pinned prism at its level direction).
  - R03-G17-02 (pass): `PhotonOrchardSolver.solve` (PhotonOrchardSolver.swift:159), `PhotonOrchardReplay.verify`
    (PhotonOrchardReplay.swift:78) and `digest` (:45); a witness is a list of prism turns, so a replay is a list of
    settings (FR-R03G1704-011).
  - R03-G17-03 (pass): `PhotonOrchardCurriculum.load()` (PhotonOrchardCurriculum.swift:661) with 100 entries (`level`,
    `target`, `turns`, `contrast`; the witness :591); the scenes of this feature are compiled from them.

## Lessons applied up front

Taken from the latest scene gate (R03-G16-04, converged) and its predecessors (R03-G03-04 … R03-G10-04):

- **Predict from the committed code, not by hand.** Every count here comes from the shared builders' committed vertex
  and triangle formulas, transcribed in the model (`scene.py`), which R03-G16-04's probe re-measured from the Swift
  meshes (its implement amendment corrected the bevelled cube to 6 (2 b + 2)² − 4 vertices; the model uses that form);
  this gate's probe re-measures every piece and scene again.
- **A reason that cannot fire is recorded with its argument and asserted.** `.budget` at the real tier budgets (the
  rules bound is 16,052 vertices at row 0, below tier 3's 39,321), `.mesh` on any curriculum level, every shared shape
  refusal, `Mesh.merged`'s `.budget` (largest part at most 3,548 vertices), `FamilyBudget.round3`'s `unknownBudget`,
  the row plan's `cap` and `invalidItem`, the prism-cache eviction (at most 48 keys per row), the drawn chain's
  `.mesh(part: "beam <e>")` (the path is the field's own walk) and the lifted glyph outline's refusal each name their
  argument in the table of §Reasons that cannot fire, and a test asserts each (FR-R03G1704-012).
- **Documented declarations, exact counts.** PhotonOrchard holds 225 public declarations today, 0 undocumented
  (`python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard`, 2026-12-25: "0
  undocumented, 225 added" against the VisualCore baseline). The plan's contract lists every new public declaration so
  the count after implement is predicted exactly (225 + the contract's count) and checked (`documented-decls`);
  internal declarations carry `///` with their cost and are read at reconcile.
- **Pins and probes (RECORD rule).** Each pinned scene digest starts as "RECORD", which the digest test skips without
  failing while it always prints `PROBE scene-digest <id> <hex>`; the value is written in only after two agreeing
  exit-0 host runs and then must hold on the host and both simulators bit for bit; a separate non-failing probe suite
  prints every promised field of FR-R03G1704-010 (each field named in that requirement has its own `PROBE` line, and a
  test counts the probe's lines against the list); a sealed gate never holds "RECORD" (`pin-set`).
- **No wall-clock assertion.** Compile times are printed as probes and measured locally; no test compares a duration.
- **Tests are short.** Every test stays under 30 s on the host; the replay test runs a named subset and the rest is
  bounded by arithmetic (§Replay strategy), as R03-G16-04's converge amendment did.
- **CI group.** `PhotonOrchard` is in the `round03-host-tests` group c filter of `.github/workflows/ci.yml` (ci.yml:312;
  the matrix entry `- group: c` is :311);
  that group's last local mirrors took 414.8 s (`R03-G16-04.ci-mirror-c`) and 382.2 s (`R03-G21-02.ci-mirror-c`) of
  540 s on the same filter. In the latter's log the Photon Orchard core suites ended within 14.8 s of wall time (they
  run in parallel); Color Vaults' scene suites, the nearest pattern, ended within 58.4 s (`R03-G16-04.ci-mirror-d`).
  Group c with this gate's scene suites would reach about 425 … 475 s, past the 432 s warning (80 %) and possibly the
  459 s move line (85 %). Decision (clarify Q1): Photon Orchard moves as a whole to group a (filter
  `BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago`, ci.yml:292; last local mirror 244.4 s,
  `R03-G09-10.ci-local-a`, 2026-12-22, same filter), about 300 … 320 s there and 367 … 415 s left in group c; both are
  re-measured at implement (`ci-mirror-a`, `ci-mirror-c`). Above 432 s the record notes a warning; past 459 s the
  group's heaviest game moves rather than a test being shortened.
- **Fixtures are not shared across test targets.** The ten fixed levels of `PhotonOrchardTestFixtures.swift` are
  internal to `PhotonOrchardCoreTests`; the scene tests rebuild the ones they use (`r03-g17-fx-small`, `r03-g17-cube`,
  `r03-g17-cx-loop`) as literals and pin their level fingerprints against R03-G17-01's (PhotonOrchardLevelTests.swift:
  34–43).
- **API baseline with the source; install window.** The lift of clarification 6 (`MeshOutline.hueGlyph`), its tests,
  its one baseline line and Color Vaults' adoption are committed together. Today `docs/api/visualcore-public-api.txt`
  holds a one-line header and 6,512 declaration lines (6,513 lines; `check_public_api.py` reports 6,512 baseline
  declarations); the lift adds exactly one declaration line (6,513 declarations, a file of 6,514 lines), re-read at
  implement. The lift is installed only while no other chain compiles `Packages/VisualCore` or
  `Packages/ExperiencesRound03` (`pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing),
  checked again before each install.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation, starting from the recommended option. Every count was
computed by the independent model (§Model predictions), which first reproduces 48 facts pinned by the committed Photon
Orchard tests (the catalog digest `135b76fe…`, the ten authored digest lines, the ten "po-key" fingerprints, the
authored moves and budgets, the ten fixture fingerprints, two readout hashes, two judgement digests, ten solution
counts and nine start judgements) and re-runs the R03-G17-03 decoder checks on all 100 entries (every witness reaches
its target, every target solves uniquely among all settings, no start solves, every contrast reason equals the physical
judgement of the turned target, every turnable prism lies on a beam at the target, 100 distinct fingerprints).
Facts of the shared code used below:

- `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58) extrudes an outline with caps and lays it flat
  ((x, y, z) → (x, z, −y), :38–50): n outline points give 6 n vertices and 4 n − 4 triangles.
  `MeshOutline.polar(radii:samples:from:)` (MeshOutline+Polar.swift:30) gives spoke j at angle 2π j ÷ m + `from`;
  equal radii and `samples` 1 give the regular polygon.
- `Mesh.sphere` (MeshPlacement.swift:121): 4 s² + 1 vertices, 8 s² − 4 s triangles, s ≥ 2; `Mesh.bevelledBox` of a cube
  with bevel below half its edge (MeshShapes.swift:366): 6 (2 b + 2)² − 4 vertices, 12 (2 b + 1)² triangles;
  `Mesh.dialMark` (MeshPlacement+DialMark.swift:23) is that sphere when adjustable and that bevelled cube when fixed;
  `Mesh.tube` open and capped (MeshShapes.swift:228; rotation-minimizing frames, repeated consecutive points dropped,
  refused below 2 distinct points) through m points with n sides: (m + 2)(n + 1) vertices, 2 n m triangles;
  `Mesh.sectorRing` (MeshPlacement+SectorRing.swift:26): 6 S (2 a + 2) vertices, S (8 a + 4) triangles for S sectors of
  a arc steps; `CubicBezierChain` (CurveSplines.swift:27) evaluates the exact Bernstein form (:63).
- `Mesh.merged` (CurveMeshes.swift:145), `Mesh.validate` (MeshValidation.swift:192; non-manifold edge, inconsistent
  winding, boundary edge and inverted faces among its kinds, :28–35), `Mesh.digest` (MeshDigest.swift:11),
  `MeshBounds.sphere(enclosing:)` (MeshBounds.swift:41), `SceneMeshBuild.closed` (SceneMeshBuild.swift:35),
  `SceneRowPlan.firstFitting` (SceneRowPlan.swift:28), `SphereFraming.authoredCamera` (SphereFraming.swift:76),
  `ProjectedCoverage` (ProjectedCoverage.swift:48) and `PartMeshDrawing` (VisualCoreRendering, PartMeshDrawing.swift:44)
  are the shared scene steps of every earlier scene compiler. `MeshCache` (MeshCache.swift:21; `mesh(for:build:)` :65)
  is the shared deterministic least-recently-used cache of built meshes keyed by a 64-bit key, with `hits`, `misses`
  and `evictions` counters. The "Chromatic logic" budgets (BatchPlanner.swift:114–117; instances, draw calls,
  vertices) are tier 0: 2,048, 64, 196,608; tier 1: 1,228, 64, 117,964; tier 2: 716, 64, 68,812; tier 3: 409, 64,
  39,321.
- Curriculum facts (model): 11 lattice sizes from 3 × 3 × 1 to 5 × 4 × 3 (at most 60 cells); at most 3 emitters,
  8 prisms, 3 fruits and 4 leaves per level; 56 levels hold leaves; 155 pinned prisms in 73 levels and 180 turnable
  prisms. Over the 518 start and witness settings (418 turns) the 958 beam readings end at a fruit 383 times, out 407,
  at an emitter 100, in a loop 45 and at a leaf 23; the longest field path enters 37 cells; 71 readings enter a cell
  twice; every loop and every revisit is a reversal (a prism pointing back along the incoming line).

- Q1: Where do the cells sit, and at what scale? → A: One fixed world pitch of 1 unit per cell, lattice z up.
  - Cell (x, y, z) of a level of size (s_x, s_y, s_z) has its centre at world (x − (s_x − 1) ÷ 2, 0.70 + z,
    (s_y − 1) ÷ 2 − y): lattice x is world x, lattice y points to world −z (the `flatPrism` convention), lattice z is
    world up, and layer 0's centres sit 0.70 above the ground's bottom. Axis directions map to world unit vectors
    +x (1, 0, 0), +y (0, 0, −1), +z (0, 1, 0), −x, −y, −z their negatives (a proper rotation).
  - Every object shape stays inside its cell's cube: the largest reach from a cell centre is 0.47 (a pointer's outer
    edge), so shapes of different cells keep at least 0.06 apart (model: cell margin 0.030000 on each side).
  - **Rejected:** a scale fitted per level (equal objects would differ between levels); lattice y up (layers are z in
    the rules and in the `lift` idea); cells packed without a gap (objects of neighbouring cells would touch).
- Q2: Which meshes make each part? → A: Seven part kinds, in this order (each one closed world-space mesh):
  - **ground 0** (level only): a flat prism of the rectangle (±(s_x ÷ 2 + 0.30), ±(s_y ÷ 2 + 0.30)) (4 points,
    counter-clockwise), depth 0.10, centred at (0, 0.05, 0): the dark bed under the orchard.
  - **foliage 0** (level only, only when the level has leaves): per leaf in stored order a tuft, the flat prism of
    `MeshOutline.polar(radii: [0.40, 0.18] × 5, samples: 1, from: π/2)` (10 points), depth 0.30, at the cell centre.
  - **emitters 0** (level only): per emitter in order a lantern, the bevelled cube of edge 0.44 and bevel 0.08 at the
    cell centre, then its hue badge: the flat prism of the lifted `MeshOutline.hueGlyph(HueStep(hue).glyph,
    circumradius: 0.16)` (circle 12 points from π/2, triangle 3 from π/2, square 4 from π/4, diamond 4 from π/2),
    depth 0.04, centred 0.27 above the cell centre, and `marks` spheres of radius 0.03 in a row along x at pitch 0.09,
    0.01 above the badge.
  - **prism k** for k = 0 … n − 1, keyed by (row, k, direction at the setting): the glass body, the flat prism of
    `polar(radii: [0.30] × 3, samples: 1, from: π/2)` (a triangular prism), depth 0.50, at the cell centre; then its
    pointer `Mesh.dialMark` at the cell centre + 0.40 × the direction's world vector (a sphere of radius 0.07 when the
    prism turns, a bevelled cube of edge 0.13 and bevel 0.03 when it is pinned).
  - **fruits 0** (level only): per fruit in order a crystal, `Mesh.sphere` of radius 0.24 with 3 segments on every row
    (faceted), then its target badge as the emitter's, centred 0.30 above the cell centre.
  - **beam e** for every emitter e (always present): one capped spline light tube of radius 0.05 along the beam's drawn
    chain (clarification 4).
  - **flares 0** (only when a fruit is reached): per reached fruit in fruit order a crown, `Mesh.sectorRing(around:
    centre − (0, 0.07, 0), inner: 0.30, outer: 0.36, heights:, share: 0.6, firstSpoke: 0, steps: row crown steps)` of
    6 sectors: all 0.14 tall for a ripe fruit, alternating 0.14 and 0.05 for a bruised one (a broken crown); a dark
    fruit has none.
  - Shapes merged into one part never share a position (distinct cells; gaps of at least 0.01 between the stacked
    shapes of one object, model: smallest shape gap 0.010000). Shapes of different parts may interpenetrate (a beam
    ends inside a fruit's crown, passes a lantern's badge when it leaves upward); closure is the combinatorial check of
    FR-R03G1704-009 on welded positions, proved on every curriculum, fixture and bound scene.
  - **Rejected:** one part for all prisms (a turn would rebuild every prism); a crown drawn for any arrival
    (counterexample 2); colour alone for pinned or turnable prisms, ripe, bruised or dark fruits, or hues (glyph).
- Q3: What detail does each tier use, and does every scene fit? → A:
  - **Detail rows** (bevel segments, sphere segments, tube sides, elbow samples K, crown arc steps): tier 0: 3, 6, 10,
    8, 3; tier 1: 2, 5, 8, 6, 2; tier 2: 2, 4, 6, 4, 2; tier 3: 1, 3, 4, 2, 1. Crystals keep 3 segments; ground,
    leaf, glyph and prism outlines are never reduced.
  - **Measured on the model:** the largest curriculum scene is po-092 at its target (16 parts; 7,486 vertices at row 0,
    2,554 at row 3); the rules bound (every maximum at once: 4 emitters, 8 prisms with the larger pointer, 6 fruits, 16
    leaves, every badge a circle with 3 marks, every beam bending at all 8 prisms, 6 crowns; 17 parts) is 16,052
    vertices at row 0 and 5,708 at row 3. Both are below tier 3's 39,321, so no legal scene steps down; the step-down
    exists for safety and is tested with a reduced budget.
- Q4: How is a beam drawn, and why is it bounded? → A: As its drawn chain: the legs of the field's path up to the first
  leg that repeats, as one spline tube.
  - A leg is the straight run from one object (or the emitter) to the next object along a lattice line, or to the
    lattice boundary. Because every object is fixed and a prism has one exit direction, the geometry after the first
    leg that repeats (undirected) only retraces drawn legs (model: the drawn legs cover every cell of all 958 field
    paths). So the chain visits each prism at most once: at most 8 bends and 9 legs per beam, whatever the path
    length (up to 2,885 cells in theory, 37 in the curriculum, at most 3 bends per chain in the curriculum).
  - Points: the start S = emitter centre + 0.30 u (u its direction); per bend at prism P with incoming axis a and
    outgoing axis b, the entry P − 0.30 a, the K − 1 interior samples t = q ÷ K of the `CubicBezierChain` P − 0.30 a,
    P − 0.10 a, P + 0.10 b, P + 0.30 b, and the exit P + 0.30 b; the end: the face B − 0.30 c of the end object B
    reached along c (a fruit, leaf, emitter, or a prism whose next leg repeats: a reversal or the closing of a loop),
    or last cell + 0.50 c on the lattice boundary for `out`. m = 2 + p (K + 1) points for p bends.
  - Distinct undirected legs never share an end point (an end point P + 0.30 u names the one segment from P along u),
    so the tube's points are pairwise distinct (model: smallest distance 0.053446 between two points of one tube).
  - **Rejected:** a tube through every entered cell (counterexample 1); dropping legs by direction only
    (counterexample 3); straight legs without elbows (the hero art names spline tubes, and the tube's frames would
    turn at a corner point).
- Q5: What exactly is recorded, and what is the digest? → A: Per part (integers only): ground `<s_x>,<s_y>,<s_z>`;
  foliage the leaf cells `<x>,<y>,<z>` joined by ";"; emitters `<e>:<x>,<y>,<z>:d<direction>h<hue>` joined by ";";
  prism k `<x>,<y>,<z>:d<direction>s<shift>[#]:<entries>` (# when pinned; entries the beams' entries into it at the
  setting); fruits `<i>:h<target><r|d|b>[<arriving hues joined by ,>]` joined by ";" (the readout-hash fruit text,
  Field :41–47); beam e `<cells entered>><end text>h<final hue>:<bent prisms joined by ,>`; flares
  `<i><r|b>` joined by ","; and the judgement text `PhotonOrchardField.judge(level, s).canonicalText`.
  - The digest is SHA-256 (`StableHash.sha256Hex`) over "po-scene 1\n<tier> <detail row>\n", per part
    "<kind> <index> <mesh digest> <records>\n" and a final "judgement <text>\n". The model predicts each scene's records
    text exactly (its "records digest" omits the mesh digests); the mesh digests are pinned by the RECORD rule.
  - **Rejected:** digesting world coordinates of the layout (the mesh digests already hold them).
- Q6: Is anything lifted into VisualCore? → A: One piece: the hue glyph outline.
  - Color Vaults' internal static `beaconOutline` (ColorVaultsSceneCompiler.swift:329–357) turns a `HueGlyph` into its
    outline with four `MeshOutline.polar` calls (:342–355: circle 12 radii from π/2, triangle 3 from π/2, square 4 from
    π/4, diamond 4 from π/2, each radius `circumradius`). Photon Orchard's emitter and fruit badges need the same
    outline, so it is lifted (proposal) as `MeshOutline.hueGlyph(_ glyph: HueGlyph, circumradius: Double)
    throws(MeshError) -> [Vec2]` in a new `MeshOutline+HueGlyph.swift` of VisualCoreScenes, and Color Vaults' hue
    targets adopt it bit for bit (the same calls with the same arguments; its dark star stays Color Vaults' own; its
    five pinned scene digests unchanged, `cv-unchanged`). The signature is settled by clarify Q2.
  - Reused unchanged: `Mesh.sectorRing` (the crowns), `Mesh.dialMark` (the pointers), `MeshCache` (the prism parts),
    `CubicBezierChain` and `Mesh.tube` (the beams). Not lifted: the glyph badge with its mark row (Color Vaults scales
    its mark offsets as (m − …) · pitch · r, so a shared badge would not be bit-identical there; clarify Q2); the
    drawn chain (a Photon Orchard rule over its field).
- Not applicable here: camera and gesture timing (R03-G17-06), hue shading, glass, glow and beam colours (R03-G17-05),
  versioned persistence (R03-G17-08), the level catalog (R03-G17-03, stored). D3 resource caps: the tier budgets
  above; device measurement waits for ImplementationLock-100.

### Session 2026-12-26 (clarify)

Five questions, the specify draft's open points, answered autonomously under the owner's standing delegation with the
recommended option. No answer changes a value the model predicts (prediction digest `12c1f2ac…` stands).

- Q: Which CI group runs Photon Orchard's tests after the scene suites are added? → A: Group a. Photon Orchard moves
  as a whole from the group c filter to group a's, with a dated comment, in the commit that adds the scene suites;
  `ci-mirror-a` is measured with the new filter and `ci-mirror-c` without it before that commit is pushed, each under
  432 s. Above 432 s in group a the record notes the warning and the game stays (432 … 459 s is the warning band);
  past 459 s group a's heaviest game moves to group d if `ci-mirror-d` with it stays under 432 s, else to a new group e,
  each move with its own dated comment and `-r2` mirrors (plan amendment 2026-12-26: the first fallback named group b,
  whose last mirror took 502.58 s, `R03-G09-10.ci-local-b`, so it cannot take a game). Rejected: staying in group
  c (the predicted 425 … 475 s crosses the 432 s warning and may cross the 459 s move line); a new group from the
  start (one more runner and SwiftPM cache while group a has room).
- Q: What shape does the shared hue glyph outline take? → A: `MeshOutline.hueGlyph(_ glyph: HueGlyph, circumradius:
  Double) throws(MeshError) -> [Vec2]`, the outline only. The mark row is not lifted, because Color Vaults evaluates
  its offsets in an order a shared version would not reproduce bit for bit. Color Vaults' `beaconOutline` calls the
  lift for its four glyph outlines with its scene digests unchanged (`cv-unchanged`). The copy check is a
  `git grep --no-index -L` for the four literal `MeshOutline.polar` glyph calls in both games' scene compilers.
  Rejected: a shape index 0 … 3 (loses the type); lifting the mark row (not bit-identical for Color Vaults).
- Q: Does a beam that is lost (at a leaf, an emitter, the boundary or in a loop) get a shape cue beyond where its tube
  stops? → A: No. The tube stops where the records say the beam ends, and the end kind is in the records and in the
  field's description. Shape cues for lost beams belong to the visual signature of R03-G17-05. Rejected: an end cap
  shape per end kind in this gate (a new part kind and a new mesh bound without a requirement asking for it).
- Q: Does the prism body show its hue shift without colour? → A: No. The shift stays in the records (`s<shift>`) and
  the field's description; the colour-free cue is R03-G17-05's. Rejected: a shift glyph on the prism body (adds 12
  outline variants and a bound to this gate).
- Q: Are the five target stills enough, or is a start still with a bruised fruit or a reversal added? → A: The five
  target stills suffice. The broken crown and the stopped tube are asserted on records and meshes (counterexamples 1
  and 2, po-031 and po-047), which a still would only repeat. Rejected: a sixth still (more simulator time for no new
  requirement).

## Product meaning

The player looks into a small glass orchard: a box of at most 64 cells, each side 1 … 5, floating above a dark bed.
Lanterns cast beams along the lattice; each beam is a light tube that runs straight between objects and bends in a
smooth elbow inside every triangular glass prism it passes, the prism's pointer showing where it sends the light (a
sphere pointer turns, a cube pointer is pinned). Crystalline fruits float in their cells with the glyph of the hue they
want above them; a fruit reached only by its hue wears a full crown, one reached by a wrong hue a broken crown, a dark
one none. Dark leaf tufts block light. This feature turns the game's exact truth (level and setting) into the meshes
that show it and records with every beam its path length, end and final hue, with every prism its direction and entries,
and with every fruit its arrivals and state, so what the player sees always matches what the judge decides. The meshes
are made in code from the level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well
formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every orchard becomes a scene (Priority: P1)

For any curriculum level at any board setting, the compiler produces one scene: the ground, the foliage (when the level
has leaves), the emitters, one part per prism, the fruits, one beam per emitter and the crowns (when a fruit is
reached).

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier and check the
part kinds and counts, the beams, pointers and crowns against the level and the field.

**Acceptance Scenarios**:

1. **Given** a level of E emitters, P prisms and L leaves at a setting where R fruits are reached, **When** it is
   compiled, **Then** the scene holds the ground, the foliage part when L > 0, the emitters part, P prism parts in
   prism order, the fruits part, E beam parts in emitter order and the flares part when R > 0, each tagged with its
   kind and index, in that order (5 … 16 parts over the curriculum, 17 at most).
2. **Given** a setting, **When** compiled, **Then** every beam record equals the field's trace (cells entered, end,
   final hue), every pointer sits at its prism's direction at the setting, and every crown matches its fruit's state.
3. **Given** one prism turned by ±1, **When** the scene is compiled again, **Then** only that prism's part, the beam
   parts, the flares part and the records may differ; the ground, foliage, emitters, fruits and every other prism part
   are equal (one prism key changes on each of the 418 witness turns).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level, both settings and tier 0 … 3, the batch plan stays within the
"Chromatic logic" budget of that tier, and the vertex count falls strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 64 draw calls, 2,048 instances; tier 3: 39,321, 64, 409).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, lanterns, badges, marks, prisms, pointers, crystals, tubes, bends and crowns, in the same places.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a shape, a mark, a bend or a crown.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed, manifold and
consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid
   (no problem, 0 boundary edges), so every welded edge has exactly two triangles (edges = 3 × triangles ÷ 2).
2. **Given** a beam that reverses at a prism (131 chains over the witness settings, 86 returning to an emitter, 45
   ending in a loop), a pinned prism (a cube pointer; 155 in the curriculum) and the fixture with every object maximum
   (`r03-g17-cube`: 4 emitters, 8 prisms, 6 fruits, 16 leaves), **When** compiled, **Then** each part is closed and its
   vertex and triangle counts equal the model's.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded beam, prism, fruit and the judgement equal
the field's.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a setting s, **When** compiled, **Then** each beam record equals `trace` (cells, end, final hue), each
   prism record's direction and entries equal the readout, each fruit record equals the readout-hash fruit text, the
   crowns equal the reached fruits and their states, and the judgement text equals `judge(level, s).canonicalText`
   (`impossible` on a certified-impossible level, whose other records stay physical).

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames captured from the GL renderer.

**Independent Test**: draw 5 curriculum levels (one per band: po-001, po-021, po-041, po-061, po-081) at their target
settings, tier 0, off screen at a fixed size; save each frame as a PNG with its SHA-256; check coverage with the
shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- The smallest scenes: a level with one emitter, one prism, one fruit and no leaf: ground, emitters, prism 0, fruits,
  beam 0 (5 parts); po-018 at its start has 974 vertices at row 0, the curriculum's least.
- A start where no fruit is reached (89 of the 100 starts): no flares part. Every stored target reaches every fruit
  with its hue (100 of 100 targets hold a full crown on every fruit).
- A beam that leaves at once (an emitter on the boundary facing out): a 2-point tube of length 0.20 from S to the
  boundary face.
- A beam that reverses at a prism and returns to its emitter (86 readings) or ping-pongs between two prisms until its
  key repeats (45 readings, field end `loop`, up to 37 cells): the chain stops at the reversing prism's entry face; the
  records carry the field's end and cell count.
- A bruised fruit (13 readings over the witness settings, 5 with the target hue among the arrivals): a broken crown.
- A pinned prism (155 in the curriculum): a cube pointer, never a sphere; its key never changes, so it is built once
  per row.
- A `certifiedImpossible` level (`r03-g17-cube`, not in the curriculum): the scene compiles; the judgement record is
  `impossible` and every other record stays physical (the model gives `unripe:0,1,2,3,4,5::0,1,2,3` physically).
- A setting that is not a board (`PhotonOrchardPuzzle.isBoard` false: a direction count other than the prisms, a
  direction outside 0 … 5, a pinned prism moved): refused as `.setting` (the picture never shows a state the play could
  not hold).
- A beam passing through another object's cell: impossible (a beam stops at the first object on its line); beams of
  different emitters may cross in an empty cell (separate parts).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame; the
  CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1704-001**: The compiler MUST be a pure function of (level, setting, tier) returning a scene snapshot: the
  parts in order (ground, foliage when present, emitters, prisms in prism order, fruits, beams in emitter order, flares
  when present), each with kind, index, mesh and colour role, plus the beam, prism and fruit records, the judgement
  text, the tier, the detail row used, the vertex and draw-call counts, the bounding sphere and a digest. It MUST NOT
  read time, randomness, GPU state or UIKit.
- **FR-R03G1704-002**: World positions MUST follow one fixed lattice layout for every level (clarification 1): pitch 1,
  cell centre (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y), every object shape within 0.47 of its cell centre, the
  ground the rectangle ±(s_x ÷ 2 + 0.30) × ±(s_y ÷ 2 + 0.30) from y 0 to 0.10, which holds every scene's plan extent.
- **FR-R03G1704-003**: The ground, foliage, emitters and fruits MUST be closed parts depending on the level and detail
  row only: one bed, one tuft per leaf, one lantern with its hue badge per emitter, one crystal with its target badge
  per fruit; the foliage part MUST be absent when the level has no leaf.
- **FR-R03G1704-004**: Each prism MUST become one closed part: its triangular glass body and a pointer toward its
  direction at the setting, a sphere when the prism turns and a cube when it is pinned, never told apart by colour
  alone.
- **FR-R03G1704-005**: Each emitter MUST have one closed beam part: one capped spline tube along the beam's drawn chain
  (clarification 4), from the emitter's face through an elbow in every prism it bends in, to the face of the object it
  ends at or the lattice boundary, so light is drawn exactly where `PhotonOrchardField.trace` sends it; the drawn legs
  MUST cover every cell of the field's path and no leg MUST be drawn twice.
- **FR-R03G1704-006**: Every badge MUST show its hue's glyph (`HueStep.glyph`: shape and 1 … 3 marks): the emitter's hue
  on each lantern and the target hue on each fruit.
- **FR-R03G1704-007**: The flares MUST be one closed part holding one crown per reached fruit, full for a ripe fruit and
  broken for a bruised one, none for a dark fruit; the part MUST be absent when no fruit is reached.
- **FR-R03G1704-008**: Each tier 0 … 3 MUST have a detail row (bevel and sphere segments, tube sides, elbow samples,
  crown steps) and the scene MUST fit that tier's "Chromatic logic" budget as planned by the shared batch planner. When
  it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if the last row
  does not fit. Parts, shapes, marks, bends and crowns are never dropped.
- **FR-R03G1704-009**: Every part MUST pass the shared mesh validation with closure required (no boundary edge,
  non-manifold edge, inconsistent winding or inverted faces), and its vertex and triangle counts MUST equal the shared
  builders' formulas for its shapes.
- **FR-R03G1704-010**: Meshes that depend only on the level and detail row (ground, foliage, emitters, fruits) MUST be
  built once per row and reused; a prism part MUST be built once per (row, prism, direction) through the shared
  `MeshCache`, so a turn rebuilds only the turned prism's part plus the beam and flares parts; the records MUST be read
  from the field per snapshot. A probe suite MUST print every promised field: per level and setting the parts,
  vertices and triangles per row, the records digest and the judgement; the pieces table and the rules bound per row;
  the five still scenes' part counts; the counterexample counts; the prism builds over every witness; the beam-end
  counts.
- **FR-R03G1704-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, and a closing judgement line, and MUST be equal on the host, iOS 27.2
  and iOS 26.5. A replay (a witness's turns) MUST give one scene per setting, equal on a second compile. Compiling or
  drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context that made them, MUST be
  released on a memory warning or context loss and rebuilt from the CPU scene, and a failure MUST be reported with its
  reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills' coverage reference MUST be the
  shared `ProjectedCoverage`.
- **FR-R03G1704-012**: Invalid inputs (a tier outside 0 … 3; a setting that is not a board) MUST be refused with a
  typed error carrying the reason code `r3-g17.scene`, in the order tier, "directions count", "direction <k>" per prism
  in index order, "pinned <k>" per pinned prism in order; every reason that cannot fire on valid input (§Reasons that
  cannot fire) MUST be asserted by a test with its argument.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `PhotonOrchardLevel` | valid: sides 1 … 5, 2 … 64 cells, 1 … 4 emitters, 1 … 8 prisms (1 … 4 turnable), 1 … 6 fruits, 0 … 16 leaves, one object per cell, budget 1 … 60, start not solved |
| `setting` | `PhotonSetting` | one direction 0 … 5 per prism, pinned prisms at their level direction (`PhotonOrchardPuzzle.isBoard`) |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: every record is read from the field; no float decides a path, end, hue, entry, state or verdict.
- Deterministic IEEE 754 arithmetic in the shared builders; the same inputs give bit-equal meshes and digests on the
  host and both simulator runtimes.
- Bounded work: at most 17 parts and 16,052 vertices per scene at row 0 (rules bound), at most 8 bends and 74 tube
  points per beam at row 0; at most 48 prism keys per row (8 prisms × 6 directions), 192 over the four rows, all held
  by one `MeshCache` of 192 entries, so a real level never evicts.
- Manifold rules: every part watertight (0 boundary edges after the validation's weld), every edge shared by exactly
  two consistently wound triangles, outward faces; shapes of one part never share a position.
- GL context ownership: the compiler holds no GL object; `PartMeshDrawing` owns the GPU copies of one context
  generation, released on memory warning, teardown or context loss and rebuilt from the CPU snapshot.
- No new GLSL, no asset, no font, no third-party code, no network, purchase, tracking or advertising code.

### Key Entities

- **Scene part**: kind (ground, foliage, emitters, prism, fruits, beam, flares), index, mesh, colour role, records.
- **Scene snapshot**: the parts in order, the beam, prism and fruit records, the judgement text, the tier, the detail
  row, the vertex and draw-call counts, the bounding sphere and the digest.
- **Detail table**: per tier the bevel and sphere segments, tube sides, elbow samples and crown steps (clarification 3).
- **Drawn chain**: per beam the bends (prism, incoming axis, outgoing axis) and the end (clarification 4).
- **Level mesh cache**: the four level-only parts per detail row and a `MeshCache` of prism parts keyed by (row, prism,
  direction).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1704-001**: 100 % of the 100 curriculum levels compile at their start and target settings on tiers 0 … 3
  (800 scenes) with the model's part kinds, vertex counts and triangle counts (row 0 total 656,410 vertices; largest
  po-092 target 7,486; least po-018 start 974).
- **SC-R03G1704-002**: 100 % of those scenes fit their tier's budget, and for every scene each row has strictly fewer
  vertices than the row before.
- **SC-R03G1704-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G1704-004**: 100 % of recorded beams, prisms, fruits, crowns and judgements equal the field at the start and
  target settings of all 100 levels (the model's records digests; `487de9e7…` over the 200 records texts in catalog
  order, start before target); every tube's start, bend and end points lie at their faces within 1e-9 world units.
- **SC-R03G1704-005**: 5 pinned scene digests (po-001, po-021, po-041, po-061, po-081 at their target settings, tier 0)
  are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying the witnesses of the five still levels and of
  `r03-g17-fx-small` at tier 3 (32 settings) gives one scene digest per setting, equal on a second compile; the field
  check covers all 418 witness turns (one prism key per turn), and the cache over the 100 witnesses builds 753 prism
  parts per row in total (the other 95 witnesses' scenes are bounded by arithmetic, §Replay strategy).
- **SC-R03G1704-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G1704-007**: At least 6 invalid inputs are refused with `r3-g17.scene`; 0 changes to the play fingerprint;
  the 3 counterexamples below are each caught as stated.
- **SC-R03G1704-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted); the host and simulator tests pass in their CI group within its limit; device
  timing waits for the device campaign.

## Model predictions

An independent Python model was written on 2026-12-25 (kept in `.autonomy/private/lead-scripts/g1704`). `porules.py`
writes the R03-G17-01 rules again from the field's rule text and reads the committed resource itself
(`PhotonOrchardCurriculum.json`, file SHA-256 `219456cc…`); `fixtures.py` transcribes the ten fixed levels as data and
reproduces the facts the committed tests pin; `scene.py` holds the proposed layout, parts, drawn chain and records and
the shared builders' counts. No repository Swift is imported. Integers only are hashed; lengths are printed as
micrometre integers. Prediction digest of the whole model output (`python3 run_all.py`, run from the repository root):
`12c1f2ac672fff965e81204c58221c3c05780e7e8166aca3a33a844077fb542e`.

**Reproduced first** (48 of 48; the model stops if one differs): the catalog digest `135b76fe…` (recomputed from the
100 level fingerprints, move counts and target lines, equal to the stored and the pinned value,
PhotonOrchardCurriculumTests.swift:88); the ten authored digest lines (:927–936); the ten "po-key" fingerprints
(:1102–1111); the authored moves 1, 2, 3, 3, 5, 5, 5, 6, 7, 7 and budgets 5, 6, 7, 7, 8, 8, 8, 9, 9, 9 (:32–33); the ten
fixture fingerprints (PhotonOrchardLevelTests.swift:34–43); the readout hashes of fx-small's start and solution and
the judgement digests of fx-small (216 settings) and cube (1,296) (PhotonOrchardFieldTests.swift:34–47); the solution
counts of the ten fixtures (PhotonOrchardReplayTests.swift:112–121); nine fixture start judgements
(PhotonOrchardTestFixtures.swift:60–170). Not reproduced: the replay digest `8dd66352…`
(PhotonOrchardReplayTests.swift:108), which hashes play-state fingerprints the model does not implement.

**Pieces** (vertices / triangles):

| Row | Ground | Leaf | Lantern | Prism body | Pointer sphere | Pointer cube | Crystal | Badge (triangle, 1 mark) | Badge (circle, 3 marks) | Tube, 0 bends | Tube, 1 bend | Tube, 8 bends | Crown |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 24 / 12 | 60 / 36 | 380 / 588 | 18 / 8 | 145 / 264 | 380 / 588 | 37 / 60 | 163 / 272 | 507 / 836 | 44 / 40 | 143 / 220 | 836 / 1,480 | 288 / 168 |
| 1 | 24 / 12 | 60 / 36 | 212 / 300 | 18 / 8 | 101 / 180 | 212 / 300 | 37 / 60 | 119 / 188 | 375 / 584 | 36 / 32 | 99 / 144 | 540 / 928 | 216 / 120 |
| 2 | 24 / 12 | 60 / 36 | 212 / 300 | 18 / 8 | 65 / 112 | 212 / 300 | 37 / 60 | 83 / 120 | 267 / 380 | 28 / 24 | 63 / 84 | 308 / 504 | 216 / 120 |
| 3 | 24 / 12 | 60 / 36 | 92 / 108 | 18 / 8 | 37 / 60 | 92 / 108 | 37 / 60 | 55 / 68 | 183 / 224 | 20 / 16 | 35 / 40 | 140 / 208 | 144 / 72 |

**Scenes** (vertices / triangles per row; edges = 3 T ÷ 2):

| Scene | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|
| po-001 target (still) | g, e, p0, f, b0, c (6) | 1,663 / 2,400 | 1,159 / 1,568 | 943 / 1,168 | 583 / 624 | solved |
| po-001 start | g, e, p0, f, b0 (5) | 1,375 / 2,232 | 943 / 1,448 | 727 / 1,048 | 439 / 552 | `unripe:0::0` |
| po-021 target (still) | g, e, p0–p3, f, b0, c (9) | 3,339 / 5,072 | 2,171 / 3,072 | 1,827 / 2,432 | 1,011 / 1,136 | solved |
| po-041 target (still) | g, e, p0–p2, f, b0, c (8) | 2,462 / 3,708 | 1,666 / 2,352 | 1,350 / 1,764 | 794 / 888 | solved |
| po-061 target (still) | g, l, e, p0–p3, f, b0, b1, c (11) | 4,268 / 6,028 | 2,932 / 3,804 | 2,508 / 3,020 | 1,556 / 1,564 | solved |
| po-081 target (still) | g, l, e, p0–p3, f, b0, b1, c (11) | 4,343 / 6,188 | 3,051 / 4,016 | 2,527 / 3,044 | 1,619 / 1,640 | solved |
| po-092 target (largest) | g, l, e, p0–p7, f, b0–b2, c (16) | 7,486 / 10,860 | 5,026 / 6,720 | 4,294 / 5,364 | 2,554 / 2,664 | solved |
| po-018 start (least) | g, e, p0, f, b0 (5) | 974 / 1,516 | 666 / 968 | 550 / 756 | 338 / 400 | `unripe:0::0` |
| rules bound | 17 parts | 16,052 / 23,356 | 11,100 / 14,884 | 9,092 / 11,148 | 5,708 / 5,812 | — |

Kinds: g ground, l foliage, e emitters, p<k> prism k, f fruits, b<e> beam e, c flares.

| Fixture scene | Parts | Row 0 | Row 3 | Records digest | Judgement |
|---|---|---|---|---|---|
| `r03-g17-fx-small` start | 11 | 3,928 / 5,936 | 1,384 / 1,544 | `e6d81935…` | `unripe:1:0:0` |
| `r03-g17-fx-small` solution | 11 | 4,513 / 6,644 | 1,573 / 1,688 | `cc694269…` | solved |
| `r03-g17-cx-loop` start | 8 | 2,798 / 3,996 | 1,010 / 1,032 | `ab6accbe…` | `unripe:::0` |
| `r03-g17-cube` start (every object maximum) | 16 | 8,662 / 12,864 | 3,478 / 3,672 | `936dadf5…` | `impossible` |

- Still records at the targets (the model's records text, for the tests): po-001 ground `3,3,1`, emitters
  `0:1,1,0:d4h7`, prism 0 `1,0,0:d3s0:1`, fruits `0:h7r[7]`, beam 0 `2>f0h7:0`, flares `0r`; po-081 ground `5,4,3`,
  foliage `4,2,1;1,0,0;2,0,0;2,1,2`, emitters `0:3,0,0:d1h2;1:0,2,2:d5h6`, prisms 0 … 3 `3,3,0:d0s0#:1`,
  `4,3,0:d2s2:1`, `0,2,0:d0s1:1`, `1,2,0:d2s3:1`, fruits `0:h4r[4];1:h10r[10]`, beam 0 `5>f0h4:0,1`, beam 1
  `5>f1h10:2,3`, flares `0r,1r`. The model's output lists every still record and the 16-hex records digest of all 200
  curriculum scenes and 11 fixture scenes.
- Totals over the 800 scenes: rows 0 … 3 sum 656,410, 445,354, 370,506 and 223,642 vertices.
- Bounds: lowest y 0 exactly (the ground's bottom); plan extent the ground's rectangle (x ±(s_x ÷ 2 + 0.30), z
  ±(s_y ÷ 2 + 0.30)); highest y at most 3.250000 over every curriculum scene (an upper bound: tube points widened by the
  tube radius; 5 × 4 × 3 lattices reach 3.20 with a beam leaving upward). The five stills' boxes: po-001 x, z ±1.8, y
  0 … 1.09; po-041 x, z ±2.8, y 0 … 1.165; po-081 x ±2.8, z ±2.3, y 0 … 3.09. The bounding sphere is
  `MeshBounds.sphere(enclosing:)` of the positions.
- Witness cache: over start and witness settings, 753 distinct prism keys in total per row (po-092 the most, 16); each
  turn changes exactly one prism key; 421 beam parts change over the 418 turns.
- Scene digests: unknown until the Swift compiler runs (mesh digests hash binary64 bit patterns); pinned by the RECORD
  rule after two agreeing host runs and reproduced bit for bit on iOS 27.2 and 26.5.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of turns gives a sequence of settings; each scene is recompiled from them, so a replay
  shows the same scenes (one digest per setting); the cache keeps prism parts per (row, prism, direction). Tested
  subset (each test under 30 s): the witnesses of the five still levels (po-001 1 turn, po-021 3, po-041 5, po-061 5,
  po-081 7: 26 settings) and fx-small's 5-turn witness (PhotonOrchardTestFixtures.swift:76; 6 settings) are compiled at
  tier 3 twice each and compared whole, with one digest per setting (32 settings); the field check (exactly one prism
  key changes, and the ground, foliage, emitters and fruits parts are equal) runs over all 418 witness turns; the cache
  is checked against `compile` on all four rows for the five still levels and the cube fixture, and the 753 prism keys
  are counted from the field over all 100 witnesses. **Bound for the other 95 witnesses (492 settings):** each setting
  is reached through the same `PhotonOrchardField.turned` (checked on all 418 turns); `compile` is a pure function of
  level, setting and row (no clock, randomness or shared mutable state; equality on a second compile holds wherever it
  is run, 32 of 32), so a second compile can differ only through state the compiler does not have; the counts and
  records of all 800 start and target scenes are pinned by the sweep's digests; and the probe runs the cache over every
  witness to 753 prism builds (`probe-r2`). Cost of running them all: 518 settings × 2 compiles plus 518 digests,
  measured at implement and printed; the subset stays the test.
- **Response to invalid action**: a turn of a pinned prism or of no prism, a direction other than ±1 and turns past the
  budget are refused by the rule kernel (R03-G17-01, `ActionRejected`); the scene shows the unchanged state. A setting
  that is not a board is refused by the compiler (FR-R03G1704-012) with `r3-g17.scene` and the first failing reason;
  nothing is built before the checks pass, so nothing partial is returned.
- **UI behaviour**: this feature has no controls; it provides the picture that R03-G17-06 makes touchable. The scene
  carries no text; the colour-free descriptions are the field's (`describe`, Field :475, :493, :506).
- **Limits**: at most 4 emitters, 8 prisms, 6 fruits, 16 leaves, 4 beams with at most 8 bends each and 6 crowns; at
  most 17 parts, so 17 draw calls within the family's 64; at most 16,052 vertices at row 0.
- **Memory**: a snapshot holds at most the rules bound, 16,052 vertices and 23,356 triangles at row 0 (at 64 bytes per
  CPU vertex and 12 per triangle about 1.3 MB; the largest curriculum scene about 0.6 MB). The cache holds the four
  level-only parts per detail row (at most 7,796 vertices and 11,660 triangles at row 0, about 0.64 MB) and at most 48
  prism parts per row (largest 398 vertices and 596 triangles, about 32.6 KB; at most 1.57 MB): at most 2.2 MB at row 0
  and 5.5 MB over the four rows (plan research D12). GPU copies are released on a memory warning (FR-R03G1704-011).
- **Accessibility**: turnable and pinned prisms, ripe, bruised and dark fruits, lit and unlit paths and hues are told
  apart by shape, count and place (sphere or cube pointer, full or broken crown or none, tube or none, glyph shape and
  marks), never by colour alone; this feature has no controls or text; Reduce Motion is honoured by R03-G17-05 and
  R03-G17-07, since this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network, purchase,
  tracking or advertising code.

## GL-still acceptance (code-only procedural art)

- Stills: po-001, po-021, po-041, po-061 and po-081 (the first level of each band) at their target settings, tier 0,
  drawn off screen at 256 × 256 through `RenderHost.renderOffscreen` (RenderHost.swift:499) with the shared Lambert
  `MeshRenderer` of `PartMeshDrawing`, clear black, and `SphereFraming.authoredCamera` of the scene's bounding sphere
  (distance 2.2 r, field of view π/3, SphereFraming.swift:48, :61). The scale is about 25 … 39 px per world unit (the
  bounding radius is at most the boxes' half-diagonals, 2.60 for po-001 to 4.00 for po-041), so a tube (diameter 0.10)
  spans at least 2.5 px and a mark (0.06) at least 1.5 px.
- Colour roles (linear RGBA, proposal): ground (0.20, 0.26, 0.22, 1), foliage (0.16, 0.34, 0.20, 1), emitters (0.96,
  0.86, 0.60, 1), prisms (0.78, 0.86, 1.00, 1), fruits (0.86, 0.66, 0.96, 1), beams (1.00, 0.94, 0.72, 1), flares
  (1.00, 0.80, 0.52, 1). The hue colours, glass and glow are R03-G17-05's.
- Evidence: the test prints `PROBE still <id> <runtime> sha256=<hex>` for the PNG bytes (`StillImageEncoder`,
  StillImage.swift:86); with `TEST_RUNNER_VC_WRITE_STILLS` exported as the absolute path of the runtime's folder (the
  tests read it as a folder) it writes the PNGs, committed under `docs/apps/photon-orchard/stills/{ios27,ios26}/` (10
  files). Coverage uses the shared `ProjectedCoverage` of the same
  meshes and camera (≥ 95 % covered within 1 px, ≤ 2 % stray). These are real GL frames from iOS 27.2 and 26.5
  simulators, not mock-ups; simulator frames are never device evidence.

## Counterexamples (real cases the compiler must catch)

Each was found on the model over the committed curriculum (2026-12-25); the scene tests reproduce them on the Swift
compiler.

1. **A tube through every entered cell.** At po-031's start, beam 0 enters 26 cells, only 3 of them distinct: it bends
   at prism 0, reaches prism 1, which points back, and ping-pongs between the two prisms (25 prism entries) until a
   (prism, direction, hue) key repeats (end `loop`). A tube through every entered cell would run 27 points back and
   forth over one segment, a self-overlapping surface whose size grows with the path (up to 2,885 cells in theory). The
   drawn chain has 2 legs and 1 bend: 11 points, 143 vertices and 220 triangles at row 0, and the records still state 26
   cells and `loop`. 71 beam readings over the 518 witness settings enter a cell twice.
2. **A crown for a fruit that receives its hue.** At po-047's witness setting 2 (start = 0; directions 3, 1, 0), fruit 0
   (target hue 1) receives hue 1 from one beam and hue 3 from another: it is bruised (`unripe:1:0:`). A crown drawn when
   the target hue arrives (or for any arrival) would show it as ripe on an unsolved orchard. The model finds 13 bruised
   readings over the witness settings, 5 of them with the target hue among the arrivals. Crowns follow `FruitState`:
   full for ripe, broken for bruised, none for dark.
3. **Legs dropped by direction only.** At po-002's start, beam 0 leaves (1, 0, 0) along +y, enters the prism at
   (1, 2, 0), which points −y, and returns over the same cells to its own emitter (cells (1, 1, 0), (1, 2, 0),
   (1, 1, 0), (1, 0, 0); end `emitter`). Keeping a leg unless the same directed leg was drawn would draw the segment
   twice with a 180° elbow whose first and last control points coincide (143 vertices at row 0 instead of 44). The
   undirected rule draws 1 leg and no bend, and the tube's vertex count catches the difference. 131 chains over the
   witness settings end at such a reversal (86 at an emitter, 45 in a loop).

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a beam record that differs
from `trace`; a prism record whose direction or entries differ from the readout; a fruit record or crown that differs
from the fruit's state; a pointer away from its prism's direction; a drawn leg that leaves a field path cell uncovered
or is drawn twice; a tube point inside an object other than at a face; a flares part when no fruit is reached; a
judgement text that differs from `judge`; a setting that is not a board; a scene above its tier's budget; a mesh with
boundary edges; a scene digest that differs between platforms for the same inputs.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument | Test (proposal) |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 16,052 at row 0 < 39,321 (tier 3) | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 scenes compile closed | `everyCurriculumLevelCompiles`, `everyPartIsClosed` |
| `polar`, `flatPrism` refusals | ≥ 3 positive radii; finite centres; depths 0.04 … 0.50 > 0 | `edgeLevelsAreClosed` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.03, 0.07, 0.24 > 0; segments ≥ 3; finite centres | `prismsShowTheirPointers` |
| `bevelledBox` clamp | bevels 0.08 < 0.22 and 0.03 < 0.065 | `prismsShowTheirPointers` |
| `Mesh.tube` refusals | radius 0.05 > 0; ≥ 2 points, pairwise ≥ 0.053446 apart | `beamsFollowTheField` |
| `CubicBezierChain` refusal | 4 finite control points per bend | `beamsFollowTheField` |
| drawn-chain `.mesh(part: "beam <e>")` | the path is the field's own walk (plan research D4) | `beamsFollowTheField` |
| `sectorRing` refusals | 6 sectors, share 0.6, firstSpoke 0, finite base, heights > 0 | `crownsFollowTheFruits` |
| `MeshOutline.hueGlyph` refusal (lift) | circumradius 0.16 > 0 | `badgesShowTheirGlyphs` |
| `Mesh.merged` `.budget`; empty merge | largest part 3,548 < 262,144; foliage and flares built only when non-empty | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 17 items, each a valid mesh | `everySceneFitsItsTier` |
| prism cache eviction | ≤ 48 keys per row, 192 entries | `prismCacheEvictsOldestPastItsCap` (cap seam 4) |

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared prism, polar
outline, sphere, bevelled box, dial mark, sector ring, Bézier, tube, merge, validation, bounds, cache and batch-planning
functions and the shared scene helpers (`SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`, `ProjectedCoverage`,
`PartMeshDrawing`, `MeshCache`), not copy them. It is also rejected if `PhotonOrchard` already holds a scene compiler
(it does not: `PhotonOrchard/` holds `Core/` and `CoreTests/` only, checked 2026-12-25), if it adds a private copy of
the coverage mask, the part drawing, the cache, the glyph outline or a regular polygon, reuses another game's scene
types, or keeps a private helper another game would copy instead of lifting it to VisualCore (the glyph outline is
lifted, clarification 6); the paths, hues and states come from `PhotonOrchardField`, never a second rule.

Identity: sharing the glyph outline with Color Vaults shares a symbol, not the picture. Color Vaults shows nested
hexagonal pools seen from above with gate wheels; Photon Orchard shows a 3D lattice of lanterns, triangular glass
prisms with pointers, floating crystals with crowns, dark leaf tufts and bending light tubes. This gate adds no shader;
the shader signature is R03-G17-05's.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (each through `python3 scripts/migration_ledger.py run-check --gate R03-G17-04 --name <name> --
  <argv>`, relative paths, no shell; final argvs in the plan's §Run-checks, which is the complete list (38 planned
  checks, 3 fallback-only and 1 conditional row; this table names the core ones); `<base>` is `a3b068ee9`, the
  clarify commit and HEAD when the plan was drafted, or the newer commit of the plan's base rule):

| Name | Argv |
|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhotonOrchard Packages/ExperiencesRound03/ColorVaults Packages/VisualCore/Sources/VisualCoreScenes Packages/VisualCore/Tests/VisualCoreScenesTests` |
| `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter MeshOutlineHueGlyphTests` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` |
| `api` | `python3 scripts/check_public_api.py` |
| `cv-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` |
| `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests --skip PhotonOrchardPinSetTests` |
| `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardPinSetTests` |
| `probe-r2` | as `probe` (phase 2, through the compiler) |
| `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardSceneTests PhotonOrchardExperienceTests --result-name r03g1704-sim-27` |
| `sim-26` | as `sim-27` with `sim-26.5` and `r03g1704-sim-26` |
| `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardStillTests --result-name r03g1704-stills-27` (exported `TEST_RUNNER_VC_WRITE_STILLS`, never in the argv) |
| `stills-26` | as `stills-27` with `sim-26.5` and `r03g1704-stills-26` |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1704-po-api.txt --update` |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests.probeCompileTimeOfTheLargestLevel` |
| `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard'` (only after the committed `ci.yml` move) |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter at that commit, without PhotonOrchard>'` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `docs` | `python3 scripts/validate_docs.py` |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) |

  The pipe characters inside the filters are regular-expression alternation inside one quoted argument (the table
  escapes them), not shell pipes. A rerun after a failure or a change takes the next free `-rN` of its stem; the RECORD
  runs are `host-scene`, `host-scene-a2`, then `-a3` … (`host-scene-r2` is the run with the pins); a phase-1 probe rerun
  is `probe-a2` …; after any edit of the scene tests once pinned, the next free `host-scene-rN` and `pin-set-rN` run
  before the seal.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned scene digests), independent replay proof (the 32-setting replay subset equal on a
  second compile, the other 95 witnesses bounded by arithmetic, and the Swift records equal to the independent model's
  records digests, `487de9e7…` over the 200 curriculum scenes), simulator xcresult, the GL stills (PNG with SHA-256,
  iOS 27.2 and 26.5; the final look is R03-G17-05's). Signed device samples belong to the device campaign after
  ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardScene.swift`: part kinds, colour roles, records,
  detail table, errors, snapshot.
- `Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift`: layout, drawn chain, parts, the
  compiler and its cache (on the shared `MeshCache`).
- `Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift`: host tests and the
  `PhotonOrchardPinSetTests` suite of `pin-set` (the 800-scene sweep, records, closure, cache, refusals,
  counterexamples, replay subset, digests).
- `Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneProbeTests.swift`: the non-failing probe.
- `Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/PhotonOrchard/ExperienceTests/PhotonOrchardStillTests.swift`: stills.
- `docs/apps/photon-orchard/stills/<runtime>/po-001.png` … `po-081.png`: the GL stills (10 files).
- The lift (clarification 6): `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineHueGlyphTests.swift`; edits to
  `ColorVaultsSceneCompiler.swift` (adopts it), `docs/api/visualcore-public-api.txt` and
  `Packages/VisualCore/README.md` (Color Vaults has no package manifest yet, `docs/apps/color-vaults/` holds its stills
  only, so none is refreshed).
- Edits: `Packages/ExperiencesRound03/Package.swift` (the targets `PhotonOrchardScene`, `PhotonOrchardExperience`, their
  test targets and library products); `.github/workflows/ci.yml` (`PhotonOrchard` moves from the round-three group c
  filter to group a's, with a dated comment; clarify Q1); `README.md` and `docs/automatedtesting.md`.

## Assumptions

- The lattice fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the scene's bounding
  sphere; the smallest shapes span about 1.5 px in a 256-pixel still; coverage compares the GL frame with the CPU
  projection of the same meshes, so sub-pixel shapes count on both sides alike.
- The shared Lambert part drawing is enough to prove geometry; hue colours on beams, badges and crystals, glass, glow
  and the tubes' animation are R03-G17-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
- The curriculum facts and counts above were computed by the model from the stored curriculum and the committed rule
  text and are re-checked by the planning probe; the Swift values are the evidence.
- **Traceability:** builds on R03-G17-01 (rules), R03-G17-02 (witnesses and replay) and R03-G17-03 (the curriculum), all
  pass; its shape follows R03-G16-04 (the latest scene compiler, converged).

## Open points

None. The five open points of the specify draft were answered in the clarify session of 2026-12-26.
