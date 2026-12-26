# Feature Specification: R03-G16-04 — Color Vaults: procedural geometry scene compiler

**Feature Branch**: `r03-g16-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G16-04 (migration ledger, game feature of experience R03-G16) · FR-R03G1604-###,
SC-R03G1604-###, T-R03G1604-###

**Input**: the archived R03-G16-04 `/speckit-specify` prompt with the canonical overrides of the invocation. Feature
contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context ownership." Product
intent: "Route light through nested chambers with subtractive filter gates." Hero art: colourful refracted-looking
pools inside faceted rooms; GLSL hue transforms, procedural glass polygons, spline light tubes and glow. Math
foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12; secondary glyph code." Solver basis:
"constraint propagation + backtracking with uniqueness proof." Math basis of this game (R03-G16-01, committed): a vault
of 2 … 12 chambers nested as a tree (chamber 0 the outer vault, every other chamber inside an earlier one, depth at
most 3, at most 3 chambers inside one chamber); the outer vault shows the source hue; chamber k shows its parent's hue
plus its gate's shift on the 12-step ring (`ColorVaultsField.hues`, ColorVaultsField.swift:215); it is lit when its
parent is lit and its hue lies off its gate's filter arc, start s and width 0 … 6 (`ColorVaultsField.lit`, :228, by
`HueStep.isOnArc`, HueStep+Arc.swift:14: (hue − s) mod 12 < width); a vault is solved when every hue target is lit
with its hue, every dark target is dark and no wall (a parent–child or sibling pair, `DriveTree.adjacentPairs()`,
DriveTree+Adjacency.swift:14) joins two lit chambers of one hue (`ColorVaultsField.judge`, :262). The secondary glyph
code is `HueStep.glyph` (HueRing.swift:121–123): shape raw ÷ 3 (circle, triangle, square, diamond) and marks
raw mod 3 + 1.

**Source provenance**: the archived specify prompt of R03-G16-04 (`python3 scripts/planning_index.py prompt --feature
R03-G16-04 --stage specify`); the R03-G16 design in `docs/archive/planning/rounds/round3.md` §16 (line 17078: pitch,
hero art, "GLSL color wheel, translucent solids and emissive edge tubes", the renderer recipe of §5.16.4 at line
17099); `docs/catalog/experience-catalog.json` (R03-G16, family "Chromatic logic", premium); R03-G16-01 (level, field,
play, puzzle), R03-G16-02 (solver, replay) and R03-G16-03 (compiler and the stored 100-level curriculum
`ColorVaultsCurriculum.json`, digest `933083ea…`, commit `a00a91376`), all recorded pass; the scene compilers of
Standing Wave Garden (R03-G10-04, the latest), Gradient Locksmith (R03-G06-04, the hue wheel of sector blocks) and
Color Alchemy Spires (R03-G05-04, flat polygon prisms) as the pattern; the shared geometry of VisualCoreScenes
(R03-F04 geometry, R03-F06 batching) and the shared drawing of VisualCoreRendering. Every number below comes from the
independent model of §Model predictions over the committed resource.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G16 only. It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no
  presenter, registration, `project.yml` link or `xcodegen generate`: Color Vaults becomes a registered candidate
  with linked products at R03-G16-10 and is integrated at X-R03-G16. The experience is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn
  through the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature
  draws its meshes with the shared Lambert part drawing only, to prove the geometry. GLSL hue transforms, the colour
  wheel's hues, glass, glow and animation (the visual signature) belong to R03-G16-05 and later.
- **Device-only items:** none in this gate (frame time and memory on D1–D3 belong to the device campaign after
  ImplementationLock-100). **Owner-only items:** none.
- **Faster gates.** Started on 2026-12-25 while R03-G20-02 implements; nothing here depends on it. R03-G20-02 adds
  suites to CI group c, and this gate moves Color Vaults to group d (clarify 4, §Lessons).
- **Prior completions (traceability):**
  - R03-G16-01 (pass): `ColorVaultsLevel` (ColorVaultsLevel.swift:117; 2 … 12 chambers :121–123, depth ≤ 3 :125,
    ≤ 3 children :127, 1 … 4 turnable gates :129, filter width ≤ 6 :131, targets −1 none, 0 … 11 a hue, 12 dark
    :135–137; `tree` :270, `turnableGates` :277, `target(of:)` :298), `VaultSetting` (ColorVaultsField.swift:59),
    `ColorVaultsField` (`walls` :205, `hues` :215, `lit` :228, `readout` :236, `judge` :262, `physicalJudge` :271),
    `VaultJudgement.canonicalText` (:166) and `ColorVaultsPuzzle.isBoard` (ColorVaultsPuzzle.swift:68: one shift per
    chamber, every shift 0 … 11, shift 0 for chamber 0, every pinned gate at its level shift).
  - R03-G16-02 (pass): `ColorVaultsSolver`, `VaultWitness` and `ColorVaultsReplay`; a witness is a list of gate turns,
    so a replay is a list of settings (FR-R03G1604-011).
  - R03-G16-03 (pass): `ColorVaultsCurriculum.load()` (ColorVaultsCurriculum.swift:570) with 100 entries
    (`VaultCurriculumEntry`, :389: `level`, `target`, `turns`); the scenes of this feature are compiled from them.

## Lessons applied up front

Taken from the prior scene gates (R03-G03-04 … R03-G10-04) and the latest gates (R03-G19-03, R03-G20-02):

- **Predict from the committed code, not by hand.** R03-G10-04's hand estimate of its rules maximum was 19,500 vertices;
  its probe measured 22,459. Every count here comes from the builders' committed vertex and triangle formulas,
  transcribed in the model (`scene.py`), and the probe re-measures them from the Swift meshes.
- **A reason that cannot fire is recorded with its argument and asserted.** `.budget` at the real tier budgets (the
  rules maximum is 21,727 vertices at row 0, below tier 3's 39,321), `.mesh` on any curriculum level, the clashes
  part at any stored target (a solved vault has no clash), the shared outline and tube refusals (every radius
  positive, every path of distinct points) and `FamilyBudget.round3`'s `unknownBudget` for tiers 0 … 3 each name
  their argument here; the capsule, sector-ring, dial-mark and Bézier refusals, `Mesh.merged`'s `.budget` (largest
  part 5,577 vertices), the row plan's `cap` and `invalidItem` and the gate-cache eviction (at most 132 keys per row
  under a cap of 256) complete the twelve rows of plan research D10, each with its argument and its test, and a test
  asserts each (FR-R03G1604-012).
- **Documented declarations, exact counts.** ColorVaults holds 218 public declarations today, 0 undocumented
  (`check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults`, 2026-12-25). The plan's contract lists
  every new public declaration, so the count after implement is predicted exactly, 218 + 85 = 303 (74 in the Scene
  target, 11 in the Experience target, contracts/scene.md §3), and checked (`documented-decls`); internal
  declarations carry `///` with their cost and are read at reconcile.
- **Pins and probes.** Each pinned scene digest starts as "RECORD", which the digest test skips without failing
  while it always prints `PROBE scene-digest <id> <hex>`; the value is written in only after two agreeing exit-0
  host runs and then must hold on the host and both simulators bit for bit (clarify 5); a separate non-failing probe
  suite prints every promised field (FR-R03G1604-010); a sealed gate never holds "RECORD" (`pin-set`).
- **No wall-clock assertion.** Compile times are printed as probes and measured locally; no test compares a duration.
- **CI group d.** `ColorVaults` is in the `round03-host-tests` group c filter of `.github/workflows/ci.yml` (line
  312), whose local mirror took 348.3 s of its 540 s limit (`R03-G19-03.ci-mirror-c`, 2026-12-25) and, with
  R03-G20-02's suites, 384.0 s (`R03-G20-02.ci-mirror-c`, inside the predicted rise of about 20 … 35 s); this gate's
  scene bundle adds about 35 … 52 s (Standing Wave Garden's scene suite ended within
  51.4 s in that mirror), so group c alone would reach about 400 … 435 s. Color Vaults therefore moves as a whole to
  group d (line 323; last mirror 324.0 s, `R03-G16-03.ci-mirror-d`) in this gate's implement: about 366 … 383 s
  there and 361 … 383 s left in group c (clarify 4), both re-measured at implement (`ci-mirror-c`, `ci-mirror-d`).
  Above 432 s (80 %) the record notes a warning for the next gate of that group; past 459 s (85 %) the group's
  heaviest game moves to another group rather than a test being shortened.
- **Fixtures are not shared across test targets.** The ten fixed levels of `ColorVaultsTestFixtures.swift` are internal
  to `ColorVaultsCoreTests`; the scene tests rebuild the three they use (`r03-g16-fx-small`, `r03-g16-cx-clash`,
  `r03-g16-dozen`) as literals and pin their level fingerprints against R03-G16-01's.
- **API baseline with the source; install window.** The lift of clarification 6 (`Mesh.sectorRing`, clarify 1), its
  tests, its one baseline line and Gradient Locksmith's adoption are committed together. The baseline is counted in
  declaration lines: today `docs/api/visualcore-public-api.txt` holds a one-line header and 6,510 declaration lines
  (6,511 lines; "public declarations: 6510"); the lift adds exactly one declaration line (6,511 declarations, a file
  of 6,512 lines). The lift is installed only while no other chain compiles `Packages/ExperiencesRound03` (`pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing); Gradient Locksmith's package manifest is
  refreshed in the same commit.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation, starting from the recommended option. Facts were checked
read-only at commit `2ebea3131`, and every count was computed by the independent model (§Model predictions), which
first reproduces all 100 stored targets as solved, every stored witness and contrast reason, and the start hues and
judgements pinned for the ten fixed levels of R03-G16-01. Facts of the shared code used below:

- `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58) extrudes an outline with caps and lays it flat
  ((x, y, z) → (x, z, −y), so the outline's +y points to world −z); n outline points give 6 n vertices and 4 n − 4
  triangles. `MeshOutline.polar(radii:samples:from:)` (MeshOutline+Polar.swift:30) gives spoke j at angle 2π j ÷ m +
  `from`; with equal radii and `samples` 1 it is the regular polygon. `MeshOutline.annularSector(inner:outer:from:to:
  steps:)` (MeshOutline.swift:26) gives 2 a + 2 points for a steps.
- `Mesh.sphere` (MeshPlacement.swift:121): 4 s² + 1 vertices, 8 s² − 4 s triangles; `Mesh.capsule` (:144): 4 s² +
  2 s + 2 vertices, 8 s² triangles; `Mesh.bevelledBox` of a cube with bevel below half its edge (MeshShapes.swift:366):
  6 (2 b + 2)² − 4 vertices (4 welded; measured 380 / 212 / 92 at b = 3 / 2 / 1 in PhasePrismLookTests.swift:124
  and PolarWaveglassLookTests.swift:152), 12 (2 b + 1)² triangles; `Mesh.tube` open and capped (:228) through m
  points with n sides: (m + 2)(n + 1) vertices, 2 n m triangles; `Mesh.dialMark` (MeshPlacement+DialMark.swift:23)
  is a sphere when adjustable and a bevelled cube when fixed.
- `CubicBezierChain` (CurveSplines.swift:27) evaluates the exact Bernstein form (:63); `MeshBounds.sphere(enclosing:)`
  (MeshBounds.swift:41), `SceneMeshBuild.closed` (SceneMeshBuild.swift:35), `SceneRowPlan.firstFitting`
  (SceneRowPlan.swift:28), `SphereFraming.authoredCamera` (SphereFraming.swift:76), `ProjectedCoverage`
  (ProjectedCoverage.swift:21) and `PartMeshDrawing` (VisualCoreRendering) are the shared scene steps of every earlier
  scene compiler. The "Chromatic logic" budgets (BatchPlanner.swift:114–117; instances, draw calls, vertices) are tier
  0: 2,048, 64, 196,608; tier 1: 1,228, 64, 117,964; tier 2: 716, 64, 68,812; tier 3: 409, 64, 39,321.
- Curriculum facts (model): 46 levels reach depth 3; 100 rooms at depth 0, 191 at depth 1, 172 at depth 2, 90 at
  depth 3; 273 pinned and 180 turnable gates; 264 hue targets (glyph shapes circle 66, triangle 59, square 61,
  diamond 78) and 24 dark targets; at the 100 starts 9 vaults light no inner chamber and 20 show a clash; at the 100
  targets none shows a clash.

- Q1: Where do the chambers sit, and at what scale? → A: Nested rooms seen from above, one fixed scale for every level.
  - The outer vault is a regular hexagon of circumradius 4.0 centred at the origin, y up, north −z. A chamber with c
    children places child j (its j-th child in chamber order) at 0.5 R from its centre, at the plan angle
    φ_j = π/2 + 2π j ÷ c (point (cos φ, −sin φ) · 0.5 R), with circumradius 0.38 R (R the parent's circumradius).
    Room radii by depth: 4.0, 1.52, 0.5776, 0.219488. Every φ_j points at a hexagon vertex (c = 1, 2, 3).
  - The floor of a chamber at depth d spans y 0.14 d … 0.14 d + 0.10 (top_k).
  - Layout margins (model, over the parent's radius, smallest over the curriculum): each child's gate ring (radius
    1.12 r) clears the parent's hexagon edges by 0.0074 R and its siblings' rings by 0.0148 R, and a light tube's start
    (0.04 R from the parent's centre, with its radius) clears every child's ring by 0.0116 R. So no two rooms or rings
    meet. Rooms, rings, tubes, beacons and bars stay inside chamber 0's hexagon (x ±3.464102, z ±4.000000); only a
    pointer (half size 0.06 r) on the east or west tile (hue 3 or 9) of a depth-1 room at φ 210° or 330° reaches
    past its edge in plan, to |x| = √3 + 1.14 · 1.52 = 3.464851, above the floor (11 gate readings at the curriculum
    starts and targets: cv-034, cv-082, cv-086, cv-089, cv-097). So every scene's plan box is x ±3.464851,
    z ±4.000000.
  - **Rejected:** a scale fitted per level (equal rooms would differ between levels); a flat tree diagram (the
    product is nested chambers); children at the parent's centre (a light tube from the parent would share its start
    with the child's floor).
- Q2: Which meshes make each part? → A: Five part kinds, in this order (each one closed world-space mesh):
  - **vault 0** (level only): per chamber in chamber order its floor, a flat prism of the hexagon
    `MeshOutline.polar(radii: [r] × 6, samples: 1, from: π/2)` (6 points, never reduced), depth 0.10, centred at
    (x_k, 0.14 d + 0.05, z_k).
  - **gate k** for k = 1 … n − 1, keyed by (row, k, hue of chamber k): the gate's colour wheel of 12 tiles around room
    k, tile i for absolute hue i at φ_i = π/2 − 2π i ÷ 12 (hue 0 north, hues clockwise seen from above), built by
    the lifted `Mesh.sectorRing(around: (x_k, 0.14 d_k, z_k), inner: 1.04 r_k, outer: 1.12 r_k, heights: the 12
    tile heights, share: 0.8, firstSpoke: 0, steps: row arc steps)` (clarify 1): tile i is the flat prism of
    `annularSector` over φ_i ± 0.8 · (2π ÷ 12) ÷ 2 with its bottom at 0.14 d_k, height 0.18 r_k when hue i lies on
    the gate's filter arc (a filter tile) and 0.06 r_k otherwise (an open tile); then the pointer, `Mesh.dialMark`
    on the tile of chamber k's hue at radius 1.08 r_k, centre y = 0.14 d_k + tile height + 0.07 r_k (sphere of
    radius 0.06 r_k when the gate turns, bevelled cube of edge 0.12 r_k and bevel 0.03 r_k when pinned).
  - **lights 0** (only when an inner chamber is lit): per lit inner chamber in chamber order a spline light tube,
    `Mesh.tube` (radius 0.06 r_k, the row's sides, capped) through the row's Q + 1 samples t = q ÷ Q of the
    `CubicBezierChain` P0, P0 + (0, H, 0), P3 + (0, H, 0), P3, with P0 on the parent's floor 0.04 R from its centre
    toward room k at top_parent + 0.02, P3 at room k's centre at top_k + 0.02 and H = 0.25 + 0.5 × the plan distance
    of the two centres.
  - **targets 0** (always; every level has an inner target): per targeted inner chamber a beacon above its centre: a
    flat prism of thickness 0.05 r_k centred at top_k + 0.40 r_k, outline by the target's glyph (circle a 12-gon
    from π/2, triangle 3 points from π/2, square 4 points from π/4, diamond 4 points from π/2, circumradius 0.30 r_k),
    then marks spheres of radius 0.05 r_k in a row along x at pitch 0.14 r_k centred on the room's centre, 0.01 r_k
    above the prism (plan research D2); a dark target is a
    four-point star (`polar` radii 0.30 r_k and 0.12 r_k alternating, 8 points, from π/2) with no marks.
  - **clashes 0** (only when a wall clashes): per clashing wall [a, b] in the judgement's order a capsule of radius
    0.03 between the two room centres at y = max(top_a, top_b) + 0.30 + 0.01 · its index.
  - Shapes merged into one part never share a position (distinct centres, gaps of 0.01 r between stacked shapes,
    tube starts offset per child, clash bars stepped by index).
    Shapes of one part may interpenetrate (the tube into room k and the tubes out of k meet near k's centre; bars of
    one room meet at its centre); closure is the combinatorial check of FR-R03G1604-009 on welded positions, proved
    on every curriculum, fixture and rules-maximum scene.
  - **Rejected:** the pointer at the gate's shift (counterexample 1); a tube from a gate's own filter alone
    (counterexample 2); a bar for every lit same-hue pair (counterexample 3); colour alone for pinned or turnable
    gates, filter or open tiles, hue or dark targets.
- Q3: What detail does each tier use, and does the largest scene fit? → A:
  - **Detail rows** (arc steps per tile, sphere, capsule and bevel segments, tube sides, path samples Q): tier 0: 4, 6,
    4, 3, 10, 16; tier 1: 3, 5, 3, 2, 8, 12; tier 2: 2, 4, 3, 2, 6, 8; tier 3: 1, 3, 2, 1, 4, 6. Hexagon and glyph
    outlines are never reduced.
  - **Measured on the model:** the largest curriculum scene is cv-096 at its start (15 parts; 15,721 vertices at row 0,
    5,513 at row 3); the rules maximum (12 chambers in three levels of three, 10 pinned gates, every inner chamber lit
    with one hue so all 21 walls clash, a circle-with-three-marks target on every inner chamber) is 21,727 vertices at
    row 0 and 7,527 at row 3, 15 parts. Both are below tier 3's 39,321, so no curriculum or legal scene steps down;
    the step-down exists for safety and is tested with a reduced budget.
- Q4: What exactly is recorded, and what is the digest? → A: Per chamber: chamber, parent, depth, hue, lit; per gate:
  shift, filter start, filter width, pinned, blocked (its parent lit and its hue on the arc); the lit inner chambers;
  per targeted chamber: chamber, stored target (0 … 11 or 12) and holds; the clashing walls; the judgement text
  `ColorVaultsField.judge(level, s).canonicalText`.
  - Records text per part (integers only): vault `<k>:<parent or ->:<depth>:<hue>:<l|d>` joined by ";"; gate
    `<shift>,<start>,<width>,<pinned 0|1>,<blocked 0|1>`; lights the chambers joined by ","; targets
    `<k>:<target>:<holds 0|1>` joined by ";"; clashes `<a>-<b>` joined by ",".
  - The digest is SHA-256 (`StableHash.sha256Hex`) over "cv-scene 1\n<tier> <detail row>\n", per part
    "<kind> <index> <mesh digest> <records>\n" and a final "judgement <text>\n". The model predicts each scene's
    records text exactly (its "records digest" omits the mesh digests); the mesh digests are pinned by the RECORD rule.
  - **Rejected:** digesting world coordinates of the layout (the mesh digests already hold them).
- Q5: Where do the pieces live, and how are stills captured? → A:
  - A new pure target `ColorVaultsScene` (host-testable; it depends on ColorVaultsCore, VisualCoreScenes and
    VisualCoreMath) holds the snapshot, detail table, compiler and level cache. A new iOS target
    `ColorVaultsExperience` holds the drawing on the shared `PartMeshDrawing`, with test targets
    `ColorVaultsSceneTests` (host and simulators) and `ColorVaultsExperienceTests` (simulators).
  - Stills: cv-001, cv-021, cv-041, cv-061 and cv-081 (the first level of each band) at their target settings,
    tier 0, drawn off screen at 256 × 256 with `SphereFraming.authoredCamera` of the scene's bounding sphere. The test
    prints `PROBE still <id> <runtime> sha256=<hex>`; with `VC_WRITE_STILLS=<folder>` it also writes PNGs, committed
    under `docs/apps/color-vaults/stills/<runtime>/`. Coverage uses the shared `ProjectedCoverage`. Colour roles
    (linear RGBA, shared Lambert `MeshRenderer`, clear black): vault (0.62, 0.70, 0.86, 1), gates (0.86, 0.82, 1.00, 1),
    lights (1.00, 0.92, 0.70, 1), targets (0.70, 0.95, 0.80, 1), clashes (0.98, 0.50, 0.50, 1).
- Q6: Is anything lifted into VisualCore? → A: One piece: the ring of sector prisms.
  - The ring of sector prisms (per sector an `annularSector` around a centre, laid flat, each with its own height
    from a common bottom) is written privately in Gradient Locksmith's wheel (GradientLocksmithSceneCompiler.swift:
    202–238: φ = π/2 − 2π p ÷ S, half span share · (2π ÷ S) ÷ 2, `flatPrism` centred at depth ÷ 2) and would be copied
    by this gate's gate wheel. It is lifted as `Mesh.sectorRing` in VisualCoreScenes, returning the merged ring in
    sector order, and Gradient Locksmith's blocks and teeth adopt it bit for bit (its pinned scene digests unchanged,
    its package manifest refreshed); the copy check, the signature and the bit-for-bit argument are clarify 1.
  - Not lifted: the regular polygon (`MeshOutline.polar` with equal radii already is one; Color Alchemy Spires' older
    private `polygon` is equal to it term for term and is left unchanged); the arched light tube (a first use, built
    from the shared `CubicBezierChain` and `Mesh.tube`); the nested-room layout (a game rule).
- Not applicable here: camera and gesture timing (R03-G16-06), hue shading, glass, glow and the colour wheel's colours
  (R03-G16-05), versioned persistence (R03-G16-08), the level catalog (R03-G16-03, stored). D3 resource caps: the tier
  budgets above; device measurement waits for ImplementationLock-100.

### Session 2026-12-25 (clarify)

Five questions, answered autonomously under the owner's standing delegation with the recommended option and
integrated in the sections named; referred to below as clarify 1 … 5. Facts were checked read-only at commit
`672201ea8`; the model was re-run on a copy and its prediction digest is unchanged (`1bbf98a8…`).

- Q: Is the ring of sector prisms lifted, with which signature, and does Gradient Locksmith adopt it bit for bit? →
  A: Yes, lifted as `Mesh.sectorRing` and adopted bit for bit.
  - Copy check (GradientLocksmithSceneCompiler.swift): the wheel's blocks (:213–219) are, per sector j, spoke
    q = (j + offset) mod S at φ_q = π/2 − 2π q ÷ S (`outlineAngle` :185 over `spokeAngle` :113–115, evaluated as
    `Double.pi / 2 - 2 * Double.pi * Double(q) / Double(S)`), half span `blockShare * sectorAngle / 2` with
    `sectorAngle = 2 * Double.pi / Double(S)` (:208–209), `MeshOutline.annularSector(inner:outer:from: φ − half,
    to: φ + half, steps:)` and `Mesh.flatPrism(outline:depth:centre: (0, depth / 2, 0))`; a geared wheel's teeth
    (:228–236) are the same ring with their own radii, share 0.30, 1 step, depth 0.06 and centre y 0.17; then one
    `Mesh.merged` (:238). Color Vaults' gate wheel is the same ring with S = 12, hue i on spoke i (φ_i = π/2 − 2π i ÷
    12), share 0.8, a centre at the room and a height per tile from one common bottom.
  - Signature (VisualCoreScenes, `MeshPlacement+SectorRing.swift`, declared like `Mesh.dialMark`,
    MeshPlacement+DialMark.swift:23): `public static func sectorRing(around base: Vec3, inner: Double, outer:
    Double, heights: [Double], share: Double, firstSpoke: Int, steps: Int) throws(MeshError) -> Mesh`. With
    S = `heights.count`, sector j is the flat prism of `annularSector(inner, outer, φ_q − h, φ_q + h, steps)` at
    q = (j + firstSpoke) mod S, h = `share * (2 * Double.pi / Double(S)) / 2`, depth `heights[j]`, centre (base.x,
    base.y + heights[j] / 2, base.z), all merged in sector order: 6 S (2 steps + 2) vertices, S (8 steps + 4)
    triangles. `.invalidInput` for no sector, a non-finite `base`, `share` outside (0, 1] or `firstSpoke` outside
    0 ..< S; the outline and prism refusals (a height not finite and positive, bad radii) pass through.
  - Bit for bit, by construction: the angle and half-span expressions are Gradient Locksmith's, in the same order;
    a base of (0, 0, 0) gives the centre (0, 0 + depth / 2, 0) = (0, depth / 2, 0) exactly; the teeth pass base y
    `toothCentre - toothDepth / 2`, and (0.17 − 0.03) + 0.03 is 0.17 exactly in binary64 (checked); `Mesh.merged`
    concatenates positions, normals and uvs and offsets indices (CurveMeshes.swift:145–166), so merging a merged
    ring with the handle or the teeth equals the one merge of today. Gradient Locksmith's five pinned scene digests
    (GradientLocksmithSceneTests.swift:53–57) must stay unchanged (`gl-unchanged`), and a VisualCoreScenes test
    compares the ring with the direct calls mesh for mesh (equal `Mesh.digest`). `LockPartCodes.blockVertices`
    (LockPartCodes.swift:58) only counts one block's vertices, which the ring keeps, and stays as it is.
  - **Rejected:** a ring returning `[Mesh]` (merge is associative here, so callers gain nothing and every caller
    would repeat the merge); a uniform `height:` (Color Vaults' filter and open tiles differ); a `bottom:` scalar
    with the centre at the origin (Color Vaults' rings sit at room centres); calling `annularSector` and `flatPrism`
    directly in Color Vaults (a second copy of the same ring, which the reuse ruling of 2026-12-03 forbids).
- Q: Does a target beacon move aside where its room's light tube passes? → A: No; the tube and the beacon are
  separate parts and may overlap.
  - Each tube ends at its room's centre and arrives from straight above (its last control point is P3 + (0, H, 0)),
    so it passes through the beacon centred 0.40 r_k above the floor top: on the model, all 264 lit targeted rooms
    at the stored targets are threaded through the glyph's inscribed circle. A threaded beacon reads as a target
    reached by light; a dark room's beacon stands alone.
  - Testable rationale: the targets part depends on the level and detail row only (FR-R03G1604-010), so a turn
    leaves it equal (User Story 1, scenario 3); a test asserts the targets part's mesh digest is equal at a level's
    start and target settings. Each part is still validated closed on its own.
  - **Rejected:** moving or shrinking a beacon over a lit room (the targets part would depend on the setting and be
    rebuilt per turn, and its place would no longer mark its room); bending the tube around the beacon (the tube
    would no longer end at the room's centre, SC-R03G1604-004).
- Q: Do depth-3 rooms get a minimum size in the stills? → A: No; one scale for every room and every level.
  - The authored still camera sits 2.2 r from the bounding sphere's centre with a field of view of π/3
    (SphereFraming.swift:61, :76–80); every bounding sphere holds the hexagon vertices (0, 0, ±4), so r ≥ 4 and the
    scale is at most 256 ÷ (2 · 2.2 · 4 · tan(π/6)) ≈ 25.2 px per world unit near the centre. A depth-3 room
    (diameter 0.438976) spans at most about 11 px; its pointer sphere (diameter 0.0263) and marks stay below 1 px.
    Of the five stills, cv-021 holds 1 depth-3 room and cv-081 holds 4.
  - Testable rationale: the coverage bounds (≥ 95 % covered within 1 px, ≤ 2 % stray) compare the GL frame with the
    CPU projection of the same meshes, so sub-pixel shapes count on both sides alike; depth-3 geometry is proved on
    the host instead (User Story 3, scenario 2: closed parts and exact counts on the 90 depth-3 rooms).
  - **Rejected:** a minimum room radius (it breaks the 0.38 ratio and the layout margins of clarification 1, as
    small as 0.0074 R); a per-level scale (rejected in clarification 1); larger stills (the earlier scene gates use
    256 × 256; framing a single room is R03-G16-06's camera).
- Q: In which CI group do the new scene suites run? → A: Color Vaults moves as a whole from `round03-host-tests`
  group c to group d in this gate's implement, with a dated comment in `.github/workflows/ci.yml`.
  - Facts: group c's filter holds `ColorVaults` (ci.yml:312), its latest local mirror took 348.3 s
    (`R03-G19-03.ci-mirror-c`), R03-G20-02 adds about 20 … 35 s; group d's filter (ci.yml:323) holds Spectrum
    Garden, Surface Sonata, Interference Orchard and Polar Waveglass, its latest mirror took 324.0 s
    (`R03-G16-03.ci-mirror-d`). In the group-c mirror log the Color Vaults core suites ended within 7.4 s of wall
    time (they run in parallel), and Standing Wave Garden's scene suite, the nearest pattern, within 51.4 s.
  - Prediction: group d about 324 + 7 + 35 … 52 ≈ 366 … 383 s; group c about 348 + 20 … 35 − up to 7 ≈ 361 …
    383 s; both below the 432 s warning (80 % of 540 s). Group c alone would reach about 400 … 435 s. Both mirrors are
    measured at implement (`ci-mirror-c`, `ci-mirror-d`); the warning and the 459 s move rule of §Lessons apply to
    each group.
  - **Rejected:** only the scene target in group d (the filter is a regular expression over test identifiers, so
    group c would have to name `ColorVaultsCore` and every later Color Vaults test target would need a filter edit
    in two places, or run twice under the bare `ColorVaults`); staying in group c (no margin to the warning for the
    look, interaction and persistence suites of R03-G16-05 … 08).
- Q: How are the five scene digests pinned, given that mesh digests hash floats? → A: As R03-G10-04 and R03-G06-04
  pinned theirs: exact bit patterns, no quantizing.
  - `Mesh.digest` hashes each position, normal and uv as its binary64 bit pattern with −0 written as +0
    (MeshDigest.swift:11–25). The digest test always prints `PROBE scene-digest <id> <hex>` and compares only when
    the constant is not "RECORD" (StandingWaveGardenSceneTests.swift:1580–1601; GradientLocksmithSceneTests.swift:
    1368–1387), so it passes while unpinned. The lead runs `host-scene` and `host-scene-a2`, writes the five values
    only when both runs exit 0 and print equal digests, then runs `host-scene-r2` with them (R03-G10-04
    T-R03G1004-017); `sim-27` and `sim-26` run the same suite with the pinned constants, so iOS 27.2 and 26.5 must
    reproduce the host bit for bit; `pin-set` proves no "RECORD" is left before the seal.
  - If a simulator differs, the gate stops on that check and the cause is traced to the builder that differs and
    fixed in shared code; the digest is never weakened to pass.
  - **Rejected:** a digest over quantized positions (it would hide a real platform difference, and the earlier
    scene gates' float digests already agree on all three platforms); pinning from a single run; a failing
    "RECORD" placeholder (it would turn the first host run red although nothing is wrong).

## Product meaning

The player looks down into a vault of faceted rooms. Each chamber is a hexagonal pool floor inside its parent's floor,
raised one step per level of nesting. Around every inner room runs its gate: a wheel of twelve tiles, one per hue,
whose filter tiles stand tall and whose open tiles lie low, with a pointer on the tile of the hue the light carries
into that room; a sphere pointer turns, a cube pointer is pinned. When light reaches a room, a spline light tube arcs
from its parent's pool into it; a dark room has none. Each target floats above its room as the glyph of its hue (a
shape with one to three marks) or as a star for a dark target, and a bar spans any wall where two lit neighbours share
a hue. This feature turns the game's exact truth (level and setting) into the meshes that show it and records with
every chamber its hue and light, with every gate its pointer and whether it blocks, and with every target whether it
holds, so what the player sees always matches what the judge decides. The meshes are made in code from the level's
numbers, stay inside a fixed vertex budget on every quality tier, are closed and well formed, and are the same on every
platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every vault becomes a scene (Priority: P1)

For any curriculum level at any board setting, the compiler produces one scene: the vault, one gate per inner chamber,
the light tubes (when an inner chamber is lit), the targets and the clash bars (when a wall clashes).

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target settings on every tier and check
the part kinds and counts, the tubes, beacons and bars against the level and the field.

**Acceptance Scenarios**:

1. **Given** a level of n chambers, L lit inner chambers and C clashing walls at a setting, **When** it is compiled,
   **Then** the scene holds 1 vault part (n floors), n − 1 gate parts in chamber order, 1 lights part holding L tubes
   when L > 0, 1 targets part holding one beacon per targeted inner chamber and 1 clashes part holding C bars when
   C > 0, each tagged with its kind and index, in that order (3 … 15 parts over the curriculum).
2. **Given** a setting, **When** compiled, **Then** the chamber records equal `readout(level, setting)` (hue, lit),
   every pointer sits on the tile of its chamber's hue, and a tube exists exactly for each lit inner chamber.
3. **Given** one gate turned by ±1, **When** the scene is compiled again, **Then** only the gate parts of the turned
   gate's subtree, the lights part, the clashes part and the records may differ; the vault, the targets and every
   other gate part are equal (the subtree holds 1 … 8 gates over the curriculum's witnesses).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level, both settings and tier 0 … 3, the batch plan stays within the
"Chromatic logic" budget of that tier, and the vertex count falls strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 64 draw calls, 2,048 instances; tier 3: 39,321, 64, 409).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, tiles, pointers, tubes, beacons and bars, with the same room layout.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a tile, a pointer, a tube, a beacon, a mark or a bar.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed and manifold.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid
   (no problem, 0 boundary edges), so every welded edge has exactly two triangles (edges = 3 × triangles ÷ 2).
2. **Given** a room at depth 3 (radius 0.219488; 90 such rooms in the curriculum), a pinned gate (a cube pointer) and
   a gate of filter width 0 (all twelve tiles open; 95 gates), **When** compiled, **Then** each part is closed and
   its vertex and triangle counts equal the model's.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, setting, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded hue, light, block, hold, clash and the
judgement equal the field's.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a setting s, **When** compiled, **Then** each chamber record equals the readout, each gate record's
   blocked flag holds exactly when its parent is lit and its hue lies on its arc, each target record holds exactly as
   the readout's `targetHolds`, the clashes equal the judgement's clashing walls, and the judgement text equals
   `judge(level, s).canonicalText` (`impossible` on a certified-impossible level, whose other records stay physical).

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames captured from the GL renderer.

**Independent Test**: draw 5 curriculum levels (one per band: cv-001, cv-021, cv-041, cv-061, cv-081) at their
target settings, tier 0, off screen at a fixed size; save each frame as a PNG with its SHA-256; check coverage with
the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- The smallest scenes: a 2-chamber vault (20 levels): vault, gate 1, lights (when chamber 1 is lit), targets: 3 or 4
  parts; cv-019 at its start (chamber 1 dark) has 3 parts and 1,106 vertices at row 0, the curriculum's least.
- A vault whose inner chambers are all dark (9 starts, for example cv-008 and cv-019): no lights part.
- A clash at the start (20 starts, for example cv-001: chambers 0 and 1 both hue 3 and lit; cv-096: wall 5-6): a
  clashes part; at every stored target none.
- A room at depth 3 (radius 0.219488): its tiles, pointer, tube and beacon scale with it and stay closed.
- A gate of filter width 0 (95 gates): twelve open tiles, never blocked. A blocking gate (its parent lit, its hue on
  the arc; 76 gate readings at the starts, 50 at the targets) and a gate behind a dark parent: the pointer still marks
  the chamber's hue, but no tube enters the room.
- A dark target that holds (the room is dark): a star beacon over a room with no tube; a lit dark target: the tube
  shows the leak.
- A pinned gate (273 in the curriculum): a cube pointer, never a sphere; its key never changes, so it is built once per
  row unless an ancestor turns.
- A `certifiedImpossible` level (the committed fixture `r03-g16-cx-clash`, not in the curriculum): the scene compiles;
  the judgement record is `impossible` and the chamber, gate and target records still equal the readout (the vault is
  physical; the model gives `unmatched:3::` physically).
- A setting that is not a board (`ColorVaultsPuzzle.isBoard` false: a shift count other than the chambers, a nonzero
  outer shift, a shift outside 0 … 11, a pinned gate moved): refused as `.setting` (the picture never shows a state
  the play could not hold).
- A light tube passing a beacon above the same room: the tube arrives from straight above its room's centre, so it
  threads the beacon (all 264 lit targeted rooms at the stored targets); the two are separate parts and may overlap,
  the beacon never moves (clarify 2); no part's own mesh shares a position between its shapes.
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame;
  the CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1604-001**: The compiler MUST be a pure function of (level, setting, tier) returning a scene snapshot: the
  parts in order (vault, gates in chamber order, lights when present, targets, clashes when present), each with kind,
  index, mesh and colour role, plus the chamber, gate, light, target and clash records, the judgement text, the tier,
  the detail row used, the vertex and draw-call counts, the bounding sphere and a digest. It MUST NOT read time,
  randomness, GPU state or UIKit.
- **FR-R03G1604-002**: World positions MUST follow one fixed nested layout for every level (clarification 1): the
  outer vault a hexagon of circumradius 4.0 at the origin, child j of c at 0.5 R toward φ_j = π/2 + 2π j ÷ c with
  circumradius 0.38 R, floors 0.14 d … 0.14 d + 0.10; every child's ring inside its parent's hexagon and clear of its
  siblings, so every scene's plan box is chamber 0's hexagon widened only by a depth-1 pointer: x ±3.464851,
  z ±4.000000 (clarification 1).
- **FR-R03G1604-003**: The vault MUST be one closed part depending on the level only: one hexagonal floor prism per
  chamber at its layout place and depth.
- **FR-R03G1604-004**: Each inner chamber MUST become one closed gate part: its wheel of 12 hue tiles, filter tiles
  (hues on the gate's arc) taller than open tiles by shape, and a pointer on the tile of the chamber's hue, a sphere
  when the gate turns and a cube when it is pinned, never told apart by colour alone.
- **FR-R03G1604-005**: The lights MUST be one closed part holding one spline light tube from the parent's floor into
  each lit inner chamber and none into a dark chamber, so light is shown exactly where `ColorVaultsField.lit` puts
  it; the part MUST be absent when no inner chamber is lit.
- **FR-R03G1604-006**: The targets MUST be one closed part holding one beacon per targeted inner chamber: the glyph of
  its target hue (shape and 1 … 3 marks, `HueStep.glyph`) or the star of a dark target; the part MUST record per
  target whether it holds.
- **FR-R03G1604-007**: The clashes MUST be one closed part holding one bar per clashing wall of the judgement and none
  for a lit same-hue pair that shares no wall; the part MUST be absent when no wall clashes.
- **FR-R03G1604-008**: Each tier 0 … 3 MUST have a detail row (arc steps, sphere, capsule and bevel segments, tube
  sides, path samples) and the scene MUST fit that tier's "Chromatic logic" budget as planned by the shared batch
  planner. When it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget`
  if the last row does not fit. Parts, tiles, pointers, tubes, beacons, marks and bars are never dropped.
- **FR-R03G1604-009**: Every part MUST pass the shared mesh validation with closure required, and its vertex and
  triangle counts MUST equal the shared builders' formulas for its shapes.
- **FR-R03G1604-010**: Meshes that depend only on the level and detail row (vault, targets) MUST be built once and
  reused; a gate part MUST be built once per (row, gate, hue of its chamber) while cached, so a turn rebuilds only the
  gate parts of the turned gate's subtree plus the lights and clashes parts; the records MUST be read from the field
  per snapshot. A probe suite MUST print every promised field: per level and setting the parts, vertices and
  triangles per row, the records digest and the judgement; the rules maximum per row; the five still scenes' part
  counts; the counterexample counts; the gate builds over every witness.
- **FR-R03G1604-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, and a closing judgement line, and MUST be equal on the host, iOS 27.2
  and iOS 26.5. A replay (a witness's turns) MUST give one scene per setting, equal on a second compile. Compiling or
  drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context that made them, MUST be
  released on a memory warning or context loss and rebuilt from the CPU scene, and a failure MUST be reported with its
  reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills' coverage reference MUST be the
  shared `ProjectedCoverage`.
- **FR-R03G1604-012**: Invalid inputs (a tier outside 0 … 3; a setting that is not a board) MUST be refused with a
  typed error carrying the reason code `r3-g16.scene`, in the order tier, "shifts count", "shift 0", "shift <k>" per
  chamber in index order, "pinned <k>" per pinned gate in order; every reason that cannot fire on valid input
  (§Lessons; the twelve rows of plan research D10) MUST be asserted by a test with its argument.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `ColorVaultsLevel` | valid: 2 … 12 chambers, depth ≤ 3, ≤ 3 children per chamber, 1 … 4 turnable gates, filter widths 0 … 6, targets −1, 0 … 11 or 12, at least one inner target |
| `setting` | `VaultSetting` | one shift per chamber, a board of the level (`ColorVaultsPuzzle.isBoard`) |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: every record is read from the field; no float decides a hue, light, block, hold or clash.
- Deterministic IEEE 754 arithmetic in the shared builders; the same inputs give bit-equal meshes and digests on the
  host and both simulator runtimes.
- Bounded work: at most 15 parts, 21 bars and 21,727 vertices per scene at row 0 (rules maximum); at most 132 gate keys
  per row (11 gates × 12 hues), below a cache cap of 256 gate parts per row with the oldest dropped first.
- No new GLSL, no asset, no font, no third-party code, no network, purchase, tracking or advertising code.

### Key Entities

- **Scene part**: kind (vault, gate, lights, targets, clashes), index, mesh, colour role and its records.
- **Scene snapshot**: the parts in order, the chamber, gate, light, target and clash records, the judgement text, the
  tier, the detail row, the vertex and draw-call counts, the bounding sphere and the digest.
- **Detail table**: per tier the arc steps, segment counts, tube sides and path samples (clarification 3).
- **Level mesh cache**: the vault and targets parts per detail row and the gate parts keyed by (row, gate, hue).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1604-001**: 100 % of the 100 curriculum levels compile at their start and target settings on tiers 0 … 3
  (800 scenes) with the model's part kinds, vertex counts and triangle counts (row 0 total 1,276,758 vertices; largest
  cv-096 start 15,721; least cv-019 start 1,106).
- **SC-R03G1604-002**: 100 % of those scenes fit their tier's budget, and for every scene each row has strictly fewer
  vertices than the row before.
- **SC-R03G1604-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G1604-004**: 100 % of recorded hues, lights, blocks, holds, clashes and judgements equal the field at the
  start and target settings of all 100 levels (the model's records digests); every pointer centre lies on its hue's
  tile and every tube end at its room's centre within 1e-9 world units.
- **SC-R03G1604-005**: 5 pinned scene digests (cv-001, cv-021, cv-041, cv-061, cv-081 at their target settings,
  tier 0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying the witnesses of the five still levels
  and the three fixtures at tier 3 (59 settings) gives one scene digest per setting, equal on a second compile, the
  field check covers all 751 witness turns, and a per-level cache over the 100 witnesses builds 1,732 gate parts per
  row in total (converge amendment 2026-12-25: the other 95 witnesses are bounded by arithmetic, research §Converge
  amendment).
- **SC-R03G1604-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G1604-007**: At least 6 invalid inputs are refused with `r3-g16.scene`; 0 changes to the play fingerprint;
  the 3 counterexamples below are each caught as stated.
- **SC-R03G1604-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted on CI); the host and simulator tests pass in CI group d within its limit; device
  timing waits for the device campaign.

## Model predictions

An independent Python model was written on 2026-12-25 (kept in `.autonomy/private/lead-scripts/g1604`, with
`derive.py` for the plan's two derived digests). `cvrules.py` writes the R03-G16-01 rules again from the field's rule
text and checks them on the committed resource (`ColorVaultsCurriculum.json`, SHA-256 `e7353290…`): all 100 stored
targets solve, no start solves, every stored turn list leads from the start to the target, every stored contrast reason
equals the physical judgement of the turned target. `fixtures.py` reproduces the start hues and judgements pinned for
the ten fixed levels of `ColorVaultsTestFixtures.swift`. `scene.py` holds the proposed layout and parts and the shared
builders' counts. Integers only are hashed; lengths are printed as micrometre integers. Prediction digest of the whole
model output (`python3 run_all.py`, run from the repository root; corrected at implement on 2026-12-25, the
bevelled cube welds 4 vertices, research §Implement amendment):
`ea25dd9e32fc0979b426ca9b1c5c77f3af772ac906e61f8a3c200813d2ff4cbc`.

**Pieces** (vertices / triangles):

| Row | Tile | Gate (turns) | Gate (pinned) | Floor | Tube | Clash bar | Beacon (circle, 3 marks) | Dark star |
|---|---|---|---|---|---|---|---|---|
| 0 | 60 / 36 | 865 / 696 | 1,100 / 1,020 | 36 / 20 | 209 / 340 | 74 / 128 | 507 / 836 | 48 / 28 |
| 1 | 48 / 28 | 677 / 516 | 788 / 636 | 36 / 20 | 135 / 208 | 44 / 72 | 375 / 584 | 48 / 28 |
| 2 | 36 / 20 | 497 / 352 | 644 / 540 | 36 / 20 | 77 / 108 | 44 / 72 | 267 / 380 | 48 / 28 |
| 3 | 24 / 12 | 325 / 204 | 380 / 252 | 36 / 20 | 45 / 56 | 22 / 32 | 183 / 224 | 48 / 28 |

**Scenes** (vertices / triangles per row; edges = 3 T ÷ 2):

| Scene | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|
| cv-001 target (still) | vault, gate 1, lights, targets | 1,315 / 1,352 | 1,009 / 956 | 735 / 624 | 503 / 372 | solved |
| cv-001 start | + clashes | 1,389 / 1,480 | 1,053 / 1,028 | 779 / 696 | 525 / 404 | `unmatched:1::0-1` |
| cv-021 target (still) | vault, gates 1–4, lights, targets | 5,658 / 6,028 | 4,106 / 3,916 | 3,154 / 2,860 | 1,978 / 1,484 | solved |
| cv-041 target (still) | vault, gates 1–4, lights, targets | 5,278 / 5,440 | 3,894 / 3,616 | 2,942 / 2,560 | 1,886 / 1,376 | solved |
| cv-061 target (still) | vault, gates 1–4, lights, targets | 6,027 / 6,772 | 4,423 / 4,528 | 3,291 / 3,132 | 2,095 / 1,688 | solved |
| cv-081 target (still) | vault, gates 1–8, lights, targets | 10,148 / 10,144 | 7,508 / 6,736 | 5,836 / 5,024 | 3,732 / 2,672 | solved |
| cv-096 start (largest) | vault, gates 1–11, lights, targets, clashes | 15,721 / 16,856 | 11,421 / 10,980 | 8,767 / 8,008 | 5,513 / 4,180 | `unmatched:6,7,11::5-6` |
| cv-019 start (least) | vault, gate 1, targets | 1,106 / 1,012 | 874 / 748 | 658 / 516 | 458 / 316 | `unmatched:1::` |
| `r03-g16-fx-small` start | vault, gates 1–6, lights, targets | 8,441 / 8,972 | 6,263 / 6,032 | 4,749 / 4,276 | 3,085 / 2,344 | `unmatched:2,3,4,6:5:` |
| `r03-g16-cx-clash` start | vault, gates 1–4, lights, targets | 5,803 / 6,292 | 4,207 / 4,096 | 3,219 / 2,972 | 2,015 / 1,544 | `impossible` |
| `r03-g16-dozen` start | vault, gates 1–11, lights, targets | 14,983 / 15,516 | 10,899 / 10,056 | 8,527 / 7,588 | 5,355 / 3,920 | `unmatched:1,7::` |
| rules maximum | 15 parts | 21,727 | 15,523 | 12,077 | 7,527 | — |

- Still records at the targets (the model's records text, for the tests): cv-001 vault `0:-:0:3:l;1:0:1:6:l`, gate 1
  `3,11,3,0,0`, lights `1`, targets `1:6:1`; cv-081 vault `0:-:0:3:l;1:0:1:7:l;2:1:2:4:d;3:2:3:1:d;4:1:2:6:l;
  5:4:3:5:d;6:4:3:10:l;7:0:1:1:l;8:4:3:2:d`, gates 2, 5 and 8 blocked, lights `1,4,6,7`, targets
  `3:12:1;4:6:1;6:10:1;7:1:1`. The model's output lists every still record and the 16-hex records digest of all
  200 curriculum scenes and 11 fixture scenes.
- Totals over the 800 scenes: rows 0 … 3 sum 1,276,758, 938,586, 715,558 and 456,606 vertices.
- Bounds: lowest y 0 exactly (chamber 0's floor bottom); plan box x ±3.464851 (the model's ±3.464102 is chamber 0's
  hexagon; a depth-1 pointer adds 0.000749, clarification 1), z ±4.000000; highest y at most 1.218700 over every
  curriculum scene with a lit depth-1 chamber (the tube apex plus its radius bounds it) and 1.053200 for a vault with
  no lit inner chamber, both compared with a tolerance of 5e-7: the model prints lengths as micrometre integers, so a
  printed bound stands for a true maximum within ±5e-7, and binary64 rounding alone exceeds the decimal value (a
  depth-1 beacon's top mark, 0.24 + 0.535 · 1.52, evaluates to 1.0532000000000001); 5e-7 lies far below the
  smallest geometric step (0.01 r at depth 3, 2.2e-3). The bounding sphere is `MeshBounds.sphere(enclosing:)` of these
  positions.
- Witness cache: over start and witness settings, 1,732 distinct gate keys in total per row (cv-081 the most, 56);
  each turn changes exactly the gate keys of the turned gate's subtree.
- Scene digests: unknown until the Swift compiler runs (mesh digests hash binary64 bit patterns); pinned by the
  RECORD rule after two agreeing host runs and reproduced bit for bit on iOS 27.2 and 26.5 (clarify 5).

## Replay, invalid actions, UI and limits

- **Replay strategy**: a replay of turns gives a sequence of settings; each scene is recompiled from them, so a replay
  shows the same scenes (digest per setting); the cache keeps gate parts per (row, gate, hue).
- **Response to invalid action**: a turn of a pinned gate or of chamber 0, a direction other than ±1 and turns past
  the budget are refused by the rule kernel (R03-G16-01, `ActionRejected`); the scene shows the unchanged state. A
  setting that is not a board is refused by the compiler (FR-R03G1604-012).
- **UI behaviour**: this feature has no controls; it provides the picture that R03-G16-06 makes touchable.
- **Limits**: at most 12 chambers, 11 gates, 11 tubes, 11 beacons with up to 3 marks and 21 bars; at most 15 parts, so
  15 draw calls, within the family's 64; at most 21,727 vertices at row 0.
- **Memory**: a scene holds at most its tier's vertex budget (tier 0: 196,608 vertices, at 64 bytes per CPU vertex at
  most 12.6 MB); the largest legal scene is 21,727 vertices (about 1.4 MB). The cache holds one vault and one targets
  part per detail row and at most 256 gate parts per row (132 reachable). At 64 bytes per vertex and 12 per triangle
  the reachable gate parts take at most 10.9 MB at row 0 and 28.5 MB over the four rows, and a play session at one
  row about 4.6 MB (cv-081's 56 witness keys; plan research D12). GPU copies are released on a memory warning
  (FR-R03G1604-011).
- **Accessibility**: turnable and pinned gates, filter and open tiles, hue and dark targets, lit and dark rooms and
  clashes are told apart by shape, count and place, never by colour alone; the glyph carries the hue without colour;
  this feature has no controls or text; Reduce Motion is honoured by R03-G16-05 and R03-G16-07, since this scene has
  no clock.
- **Portability**: no new GLSL; the shared mesh program already compiles on both simulator runtimes.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network, purchase,
  tracking or advertising code.

## Counterexamples (real cases the compiler must catch)

Each was found on the model over the committed curriculum (2026-12-25); the scene tests reproduce them on the Swift
compiler.

1. **A pointer at the shift instead of the hue.** At cv-011's target, gate 1 has shift 9, the source hue is 5, so
   chamber 1 shows hue 2, off its filter arc 8 … 10, lit and holding its target hue 2. A pointer drawn at the shift
   (tile 9, a filter tile) would show a blocked gate on a solved vault; conversely cv-081's gate 2 at its target has
   shift 9 (an open tile) while chamber 2's hue 4 lies on its arc 3 … 6 and the room is dark. The model finds 206 such
   gate readings at the starts and targets (103 at the targets). Every pointer sits on its chamber's hue tile.
2. **Light shown by a gate's own filter alone.** At cv-081's target, chamber 3's hue 1 lies off its own filter arc
   3 … 6, but its parent, chamber 2, is dark (hue 4 on its arc), so chamber 3 is dark and its dark target holds. A tube
   drawn from the own filter alone would light chamber 3 and show a leak on a solved vault (44 such readings, 13 at the
   targets). A tube is drawn exactly for `ColorVaultsField.lit`.
3. **A clash bar for a same-hue pair that shares no wall.** At cv-027's target (parents −1, 0, 0, 2, 3; hues 0, 11,
   8, 0, 8; all lit), chambers 0 and 3 share hue 0 and chambers 2 and 4 share hue 8, but neither pair is a parent–child
   or sibling wall, and the vault is solved. A bar for every lit same-hue pair would draw two clashes on it (55 such
   pairs in 35 target scenes). Bars are drawn exactly for the judgement's clashing walls.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a chamber, gate or
target record that differs from `readout`; a pointer off its chamber's hue tile; a tube into a dark chamber or no tube
into a lit one; a bar on a wall that does not clash or none on one that does; a clashes part at a solved target; a
judgement text that differs from `judge`; a setting that is not a board; a scene above its tier's budget; a mesh with
boundary edges; a scene digest that differs between platforms for the same inputs.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared prism, polar
outline, annular sector, sphere, capsule, cube, dial mark, Bézier, tube, merge, validation, bounds and batch-planning
functions and the shared scene helpers (`SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`, `ProjectedCoverage`,
`PartMeshDrawing`), not copy them. It is also rejected if `ColorVaults` already holds a scene compiler (it does not:
`ColorVaults/` holds `Core/` and `CoreTests/` only, checked 2026-12-25), if it adds a private copy of the coverage mask,
the part drawing or a regular polygon, reuses another game's scene types, or keeps a private helper another game would
copy instead of lifting it to VisualCore (the sector ring is lifted as `Mesh.sectorRing`, clarification 6 and
clarify 1); the hues, lights and clashes come from `ColorVaultsField`, never a second rule.

Identity: sharing the ring with Gradient Locksmith shares geometry, not the picture. Gradient Locksmith shows
concentric wheels of equal blocks around one centre; Color Vaults shows nested hexagonal pools stepping up by depth,
one height-coded 12-tile ring per inner room, a dial pointer per room, arched light tubes from parent to child, glyph
and star beacons and clash bars (plan §Game identity). This gate adds no shader; the shader signature is R03-G16-05's.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (names as recorded for R03-G10-04; exact argvs in the plan's §Run-checks): `probe` (the planning probe
  of the shared shapes) and `probe-r2` (the same suite through the compiler, every FR-R03G1604-010 field),
  `host-scene` (the scene tests on the host, the probe included, since the filter selects the whole test target;
  `host-scene-a2` the second run that agrees before pinning, both skipping the pin-set suite; a RECORD run that fails
  or disagrees is followed by `host-scene-a3`, `-a4` …, never by `-r2`; `host-scene-r2` … with the pins, clarify 5;
  after any later edit of the scene tests the next free `host-scene-rN` and `pin-set-rN`; a phase-1 probe rerun is
  `probe-a2` …, since `probe-r2` is phase 2), `sim-27` and `sim-26` (the scene and still tests on
  iOS 27.2 and 26.5 with equal digests), `stills-27` and `stills-26` (the PNGs written and committed), `pin-set` (the
  suite `ColorVaultsPinSetTests` alone, which fails while any digest is "RECORD"), `ci-mirror-c` and `ci-mirror-d`
  (each within 540 s, §Lessons, clarify 4; `ci-mirror-c` only after the committed `ci.yml` move, whose group c
  filter it runs), `documented-decls`, `type-check-scan` (slow type-checking of test
  literals), `compile-time` (SC-R03G1604-008, release, printed), `docs`, `baseline`, `script-tests-a`,
  `script-tests-b`, `script-tests-c`, `catalog` last; for the lift also `host-shared` (its VisualCoreScenes tests),
  `host-visualcore-scenes` (the whole VisualCoreScenes test target), `type-check-scan-vc` (slow type-checking of
  the ring's VisualCore tests), `api` (only its baseline line added),
  `documented-api`, `gl-unchanged` (Gradient Locksmith's host tests with every pinned digest), `manifest-gl`,
  `reference-1` and `reference-2` (the seven-step ProjectM reference regression in two chunks).
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned scene digests), independent replay proof (the witnesses of the five still levels and
  the three fixtures replayed to one scene digest per setting, equal on a second compile, the other 95 bounded by
  arithmetic as research §Converge amendment states, and the Swift records equal to the independent model's records
  digests, `aae02070…` over the 200 curriculum scenes), simulator xcresult and this gate's final render screenshots,
  the GL stills (PNG with SHA-256, iOS 27.2 and 26.5; the final look is R03-G16-05's). Signed device samples belong to
  the device campaign after ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsScene.swift`: snapshot, parts, records, detail table,
  errors.
- `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift`: layout, the compiler and its cache.
- `Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift`: host tests and the
  `ColorVaultsPinSetTests` suite of `pin-set` (the 800-scene sweep,
  records, closure, cache, refusals, counterexamples, digests).
- `Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneProbeTests.swift`: the non-failing probe.
- `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsGeometryDrawing.swift`: iOS drawing.
- `Packages/ExperiencesRound03/ColorVaults/ExperienceTests/ColorVaultsStillTests.swift`: stills.
- `docs/apps/color-vaults/stills/<runtime>/cv-001.png` … `cv-081.png`: the GL stills (10 files).
- The lift (clarification 6, clarify 1):
  `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+SectorRing.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshSectorRingTests.swift`; edits to
  `GradientLocksmithSceneCompiler.swift` (adopts it), `docs/api/visualcore-public-api.txt`,
  `docs/apps/gradient-locksmith/package-manifest.json` and `Packages/VisualCore/README.md`.
- Edits: `Packages/ExperiencesRound03/Package.swift` (the targets `ColorVaultsScene`, `ColorVaultsExperience`, their
  test targets and library products); `.github/workflows/ci.yml` (`ColorVaults` moves from the round-three group c
  filter to group d's, with a dated comment; clarify 4); `README.md` and `docs/automatedtesting.md`.

## Assumptions

- The nested vault fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the scene's
  bounding sphere; a depth-3 room (radius 0.219488 in a vault of radius 4) spans at most about 11 px of a 256-pixel
  still and its pointer less than 1 px; it keeps the one scale, with no minimum size (clarify 3).
- The shared Lambert part drawing is enough to prove geometry; hue colours on tiles, pools, tubes and glyphs, glass,
  glow and the light tubes' animation are R03-G16-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
- The curriculum facts and counts above were computed by the model from the stored curriculum and the committed rule
  text and are re-checked by the planning probe; the Swift values are the evidence.
- **Traceability:** builds on R03-G16-01 (rules), R03-G16-02 (witnesses and replay) and R03-G16-03 (the curriculum),
  all pass; its shape follows R03-G10-04 (pass), the latest scene compiler.

## Open points

None. The three open points of specify (the lift's signature and bit-for-bit adoption, a beacon where a tube passes,
a minimum size for depth-3 rooms) and two further questions (the CI group of the scene suites, the pinning of the
float-hashed scene digests) were answered in the clarify session of 2026-12-25 (clarify 1 … 5).
