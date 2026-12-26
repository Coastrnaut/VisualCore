# Feature Specification: R03-G18-04 — Wavefront Weaver: procedural geometry scene compiler

**Feature Branch**: `r03-g18-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G18-04 (migration ledger, game feature of experience R03-G18) · FR-R03G1804-###,
SC-R03G1804-###, T-R03G1804-###

**Input**: the archived R03-G18-04 `/speckit-specify` prompt (round3.md line 19511) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Product intent: "Place wave sources so peak interference draws a target contour." Hero art: "expanding
translucent wave shells converge into bright nodes; Analytic oscillators, Fourier curve meshes, interference
heightfields and emissive color." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i
ratios and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision." Math
basis of this game (R03-G18-01, committed): a level is a box lattice of 2 … 64 cells, each side 1 … 4, one wavelength
λ of 2, 3, 4, 6 or 12 cells, 1 … 4 sources (a cell and a phase 0 … 11 each; anchored sources never move, locked ones
never turn), 0 … 16 rocks, 1 … 8 target cells and 0 … 8 forbidden cells (WavefrontWeaverLevel.swift:127–150). Source s
at cell p with phase φ arrives at cell c with index a = ((12 ÷ λ) · |p − c|₁ + φ) mod 12; the intensity is Σₛ table[aₛ]
on the 12-step cosine table of scale 8 (WavefrontWeaverField.swift:12–16, `cosineTable` :173); c is a **bright node**
exactly when every arrival is 0 (`readCell` :474, the test at :490). The level is **woven** when every target is a node
and no forbidden cell is (`physicalJudge` :224); `judge` (:214) says `impossible` on a `certifiedImpossible` level.

**Source provenance**: the archived specify prompt of R03-G18-04 (`python3 scripts/planning_index.py prompt --feature
R03-G18-04 --stage specify`); the R03-G18 design in `docs/archive/planning/rounds/round3.md` §18 (heading at line 19207;
its GLES3 pipeline at :19232: "Rebuild resources after EGL context loss from CPU scene descriptor"; the shared pipeline
line at :1085: "parallel-transport ribbons, interference color and normal-based emission");
`docs/catalog/experience-catalog.json` (R03-G18, family "Wave mathematics", premium, code at line 13780); R03-G18-01
(level, field, play, puzzle), R03-G18-02 (solver, replay) and R03-G18-03 (compiler and the stored 100-level curriculum
`WavefrontWeaverCurriculum.json`, file SHA-256 `650dd09b…`, catalog digest `83abe769…`), all recorded pass (commits
a8558af4e, 80551cb10, acc2894e1); the scene compiler of Photon Orchard (R03-G17-04, implemented and converged, close
pending) as the pattern, with its Analyze and Implement amendments; Color Vaults' scene (R03-G16-04, pass); the shared
geometry of VisualCoreScenes (R03-F04 geometry, R03-F06 batching) and the shared drawing of VisualCoreRendering. Facts
were checked read-only at commit `04c3e88b2`; every number below comes from the independent model of §Model predictions
over the committed resource.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G18 only. It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no
  presenter, registration, `project.yml` link or `xcodegen generate`: Wavefront Weaver becomes a registered candidate
  with linked products at R03-G18-10 and is integrated at X-R03-G18. The experience is premium; entitlement comes from
  the shared purchase controller, and nothing in this feature touches it. No advertising of any kind. The source's
  price, "no IAP" and device-campaign text is ignored.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn through
  the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature draws its
  meshes with the shared Lambert part drawing only, to prove the geometry. Translucency, interference colour, emission,
  bloom and shell animation (the visual signature) belong to R03-G18-05 and later.
- **Device-only items:** none in this gate (frame time and memory on D1–D3 belong to the device campaign after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G18-01 (pass): `WavefrontWeaverLevel` (WavefrontWeaverLevel.swift:124; `latticeSize` :284, `waveNumber`
    :290, `cells` :297 (x fastest), `cellIndex` :311, `startState` :334, `isRock` :341, `fingerprint` :256),
    `WeaveState` (:94; `line` :109), `WeaveCellReadout` (Field :50), `WeaveMarkState` (:76; letters l, d, b, q :87),
    `WavefrontReadout` (:100; `nodes` :116), `WeaveJudgement.canonicalText` (:138), `WavefrontWeaverField.readout`
    (:195), `judge` (:214), `physicalJudge` (:224), `moves` (:246), `applied` (:274), `readoutHash` (:367), the
    colour-free descriptions (`describe` target :418, forbidden :432, source :446) and `WavefrontWeaverPuzzle.isBoard`
    (WavefrontWeaverPuzzle.swift:67: one cell and phase per source, inside, on no rock, distinct, phase 0 … 11,
    anchored sources on their start cell, locked sources at their start phase, checked per source in that order,
    :68–79).
  - R03-G18-02 (pass): `WavefrontWeaverSolver.solve` (WavefrontWeaverSolver.swift:174) and
    `WavefrontWeaverReplay.verify` (WavefrontWeaverReplay.swift:82); a witness is a list of moves and turns, so a replay
    is a list of weave states (FR-R03G1804-011).
  - R03-G18-03 (pass): `WavefrontWeaverCurriculum.load()` (WavefrontWeaverCurriculum.swift:686) with 100 entries
    (`WeaveCurriculumEntry` :501: `level`, `target` :519, `moves` :521, `contrast`); the scenes of this feature are
    compiled from them.

## Lessons applied up front

Taken from the model gate R03-G17-04 (Photon Orchard's scene compiler, as executed: its Analyze amendments A1–A17 and
Implement amendments M1–M13) and its predecessors:

- **Contract compile first.** Before any agent drafts, the lead compiles the contract's declarations (near-real or
  trivial bodies, the test-side fixture API and the probe's helpers) in a scratch copy outside the repository and
  counts its public declarations there (the form R03-G23-02 used, its task T-R03G2302-002); a signature that
  does not compile is corrected in the contract first, and the frozen name list is the compiled one.
- **README facts named exactly as the code names them.** R03-G17-04's convergence round 1 (commit b230723e5) had to
  rename the README row's part kinds to the code's seven and state that the still tests run on the simulators only.
  Here the README row is written from the installed `WavefrontPartKind` raw values (`ground`, `rocks`, `marks`,
  `source`, `shells`, `nodes`, proposal) and the installed suite names, copied, never paraphrased.
- **Still tests run only on the simulators.** The still suite lives in the iOS-only experience test target (as
  `PhotonOrchardStillTests` in `PhotonOrchard/ExperienceTests`); it never runs in `swift test` on the host, so it is
  never counted in a host run, a CI host group or a `ci-mirror`; its evidence is `stills-27` and `stills-26`.
- **CI group time planned.** `WavefrontWeaver` is in the `round03-host-tests` group c filter of
  `.github/workflows/ci.yml` (:316; the matrix entry `- group: c` is :315), whose last local mirror took 350.2 s
  (`R03-G23-02.ci-mirror-c`, exit 0, 2026-12-26) of 540 s. Photon Orchard's scene suites, the nearest pattern, took
  60.4 s (`R03-G17-04.host-scene-r3`) and 52.9 s (`R03-G17-04.probe-r2`) alone, builds included; with the new suites
  group c would reach an estimated 390 … 420 s (research D9), below the 432 s warning (80 %) but without much room.
  The rule: `ci-mirror-c` is measured on the final tree before the scene suites are pushed; above 432 s the record
  notes a warning; past 459 s (85 %) Wavefront Weaver moves with a dated comment in `ci.yml`: to group d only if
  `ci-mirror-d` with it stays ≤ 432 s (not expected: group d's last mirror took 442.8 s, `R03-G16-05.ci-mirror-d`),
  else to a new group e (`ci-mirror-e`), and `ci-mirror-c-r2` proves group c without it; never a test shortened. The
  suites stay in group c (clarify Q15).
- **Run-check argument lists only.** Every run-check is `python3 scripts/migration_ledger.py run-check --gate
  R03-G18-04 --name <name> -- <argv>` with an argument list, relative paths, no `bash -c`, no pipe, no `<…>`
  placeholder left at implement; a "no copy left" check is `git grep --no-index -L`, one file per check; a "no RECORD
  left" check is a test suite (`WavefrontWeaverPinSetTests`); a stills folder is exported, never in an argv.
- **Reasons that cannot fire are listed.** Every refusal that valid input cannot reach is named with its argument in
  §Reasons that cannot fire and asserted by a named test (FR-R03G1804-012), as R03-G17-04's fourteen rows were.
- **Predict from the committed code, not by hand.** Every count here comes from the shared builders' committed vertex
  and triangle formulas, transcribed in the model; a phase-1 probe re-measures every piece and the rules bound from the
  Swift builders before the compiler exists.
- **Pins and probes (RECORD rule).** Each pinned scene digest starts as "RECORD", which the digest test skips without
  failing while it prints `PROBE scene-digest <id> <hex>`, five lines per run, read from the run's log with
  `^PROBE scene-digest ww-0[02468]1 [0-9a-f]{64}$`; the values are written in only after two agreeing exit-0 host runs
  on one tree (`host-scene`, `host-scene-a2`, then `-a3` … on a failure or a disagreement) and must then hold on the
  host and both simulators bit for bit (a difference is traced to the builder or libm call that made it and fixed,
  never pinned per platform or compared with a tolerance); a probe suite prints every promised field of
  FR-R03G1804-010 and a test counts its lines against the list; a sealed gate never holds "RECORD" (`pin-set`).
- **No wall-clock assertion; short tests.** Compile times are printed as probes; every test stays under 30 s on the
  host; the replay test runs a named subset and the rest is bounded by arithmetic (§Replay strategy).
- **Fixtures are not shared across test targets.** The ten fixed levels of `WavefrontWeaverTestFixtures.swift` are
  internal to `WavefrontWeaverCoreTests`; the scene tests rebuild the ones they use (`r03-g18-fx-small`,
  `r03-g18-cube`, `r03-g18-cx-coherence`) as literals and pin their fingerprints against R03-G18-01's
  (WavefrontWeaverLevelTests.swift:34–43).
- **API baseline with the source; install window.** The lift of clarification 6, its tests, its baseline lines and
  Photon Orchard's adoption are committed together. At `04c3e88b2` `docs/api/visualcore-public-api.txt` held a
  one-line header and 6,513 declaration lines; R03-G16-05's lift (`d03dc8474`) added three, so at `561d3e0fe` it holds
  6,516 (6,517 file lines) and this lift makes 6,519 (plan §Run-checks); the count is re-read at implement and the
  lift adds exactly its contract's three lines. The lift is installed only while no other chain compiles
  `Packages/VisualCore` or `Packages/ExperiencesRound03` (`pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing), checked again before each install.
- **Documented declarations, exact counts.** WavefrontWeaver holds 222 public declarations today, 0 undocumented
  (`python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver`, 2026-12-26: "0
  undocumented, 222 added"); Photon Orchard holds 302 (same command). The plan's contract lists every new public
  declaration so the counts after implement are predicted exactly and checked (`documented-decls`,
  `documented-decls-po`).

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation, starting from the recommended option. Every count was
computed by the independent model (§Model predictions), which first reproduces 28 facts pinned by the committed
Wavefront Weaver tests (the catalog digest `83abe769…`, ten authored digest lines, ten fixture fingerprints, two
readout hashes, two judgement digests, fx-small's witness) and re-runs the R03-G18-03 decoder checks on all 100 entries.
Facts of the shared code used below:

- `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58) and `Mesh.extrusion(outline:depth:caps:)`
  (MeshShapes.swift:160): n outline points give 6 n vertices and 4 n − 4 triangles (caps on). `Mesh.sphere`
  (MeshPlacement.swift:121): 4 g² + 1 vertices, 8 g² − 4 g triangles, g ≥ 2. `Mesh.bevelledBox` of a cube with bevel
  below half its edge (MeshShapes.swift:366): 6 (2 b + 2)² − 4 vertices, 12 (2 b + 1)² triangles. `Mesh.dialMark`
  (MeshPlacement+DialMark.swift:23) is that sphere when adjustable and that bevelled cube when fixed. `Mesh.band`
  (MeshPlacement.swift:77) with a hole: 5 (s + 1) vertices, 8 s triangles (s clamped to 3 … 256, so 4 gives a square
  frame). `Mesh.tube` closed (MeshShapes.swift:228, counts :241–242): N distinct points, n sides: (N + 1)(n + 1)
  vertices, 2 n N triangles.
- `Mesh.merged` (CurveMeshes.swift:145), `Mesh.validate` (MeshValidation.swift:192; non-manifold edge, inconsistent
  winding, boundary edge and inverted faces among its kinds, :29–35), `Mesh.digest` (MeshDigest.swift:11),
  `MeshBounds.sphere(enclosing:)` (MeshBounds.swift:41), `SceneMeshBuild.closed` (SceneMeshBuild.swift:35),
  `SceneRowPlan.firstFitting` (SceneRowPlan.swift:28), `SphereFraming.authoredCamera` (SphereFraming.swift:76),
  `ProjectedCoverage.mask` (ProjectedCoverage.swift:48), `MeshCache` (MeshCache.swift:21; `mesh(for:build:)` :65,
  default 16 entries :23) and `PartMeshDrawing` (VisualCoreRendering, PartMeshDrawing.swift:44) are the shared scene
  steps of every earlier scene compiler. The "Wave mathematics" budgets (BatchPlanner.swift:110–113; instances, draw
  calls, vertices) are tier 0: 4,096, 48, 262,144; tier 1: 2,457, 48, 157,286; tier 2: 1,433, 48, 91,750; tier 3:
  819, 48, 52,428 (`FamilyBudget.round3(_:tier:)` :132).
- Photon Orchard places a lattice cell with `PhotonOrchardSceneCompiler.cellCentre` (PhotonOrchardSceneCompiler.swift:
  147: (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y)) and its bed with `groundMesh` (:416–421: the flat prism of the
  rectangle ±(s_x ÷ 2 + 0.30) × ±(s_y ÷ 2 + 0.30), depth 0.10, centred at (0, 0.05, 0)).
- Curriculum facts (model): 9 lattice sizes from 3 × 3 × 1 to 4 × 4 × 3 (60 flat levels, s_z = 1); λ 12 in 86 levels,
  4 in 9, 6 in 5; 1, 2 and 3 sources in 51, 29 and 20 levels (71 anchored, 109 locked in all); 0 … 3 rocks, 1 … 4
  targets, 0 … 4 forbidden cells. The 100 witnesses hold 415 steps (285 moves, 130 turns) over 515 settings (start,
  every step, target).

- Q1: Where do the cells sit, and is the layout shared? → A: Photon Orchard's lattice layout, lifted (clarification 6).
  - Cell (x, y, z) of a level of size (s_x, s_y, s_z) has its centre at world (x − (s_x − 1) ÷ 2, 0.70 + z,
    (s_y − 1) ÷ 2 − y): lattice x is world x, lattice y points to world −z, lattice z is world up (a proper rotation);
    the bed is Photon Orchard's (margin 0.30, depth 0.10).
  - Every object shape stays inside its cell's cube: the largest reach from a cell centre is 0.40 across (the marks)
    and 0.46 up or down (the marks' floor; model: cell margin 0.04). Shells alone span cells (Q3).
  - **Rejected:** a scale fitted per level; lattice y up (layers are z in the rules); a second private copy of the
    layout formula (rule 13).
- Q2: Which meshes make each part? → A: Six part kinds, in this order (each one closed world-space mesh):
  - **ground 0** (level only): the bed.
  - **rocks 0** (level only, only when the level has rocks): per rock in stored order a bevelled cube of edge 0.40,
    bevel 0.06, at the cell centre.
  - **marks 0** (level only): per target in stored order a round ring `Mesh.band(inner: 0.30, outer: 0.40, bottom:
    −0.46, top: −0.42)` (ring segments of the row) on the cell's floor, then per forbidden cell the same band with 4
    segments, a square frame; the shape tells target from forbidden.
  - **source k** for k = 0 … n − 1, keyed by (row, k, cell, phase): the body, a sphere of radius 0.18 when the source
    moves, a bevelled cube of edge 0.32 and bevel 0.06 when it is anchored; the **oscillator**, one closed tube of
    radius 0.025 through N samples θⱼ = 2π j ÷ N of c + 0.30 (sin θ, 0, −cos θ) + (0, 0.05 cos(θ − α), 0) with
    α = 2π φ ÷ 12 (a Fourier ring whose crest points along the phase); the **hand** `Mesh.dialMark` at
    c + 0.30 (sin α, 0, −cos α) + (0, 0.24, 0) (a sphere of radius 0.05 when the dial turns, a bevelled cube of edge
    0.09 and bevel 0.02 when it is locked), so phase 0 points to lattice +y and phases run clockwise seen from above.
  - **shells k** for every source k with at least one facet, keyed by (row, k, cell, phase): the source's crest
    shells clipped to the lattice (Q3).
  - **nodes 0** (only when the state has a node): per node cell in cells order a bright bead, `Mesh.sphere` of radius
    0.08 at c + (0, 0.38, 0) (on rock and source cells too).
  - Shapes merged into one part never share a position (model gaps: hand above body 0.0100, oscillator inside past
    the body 0.0487, hand above the oscillator crest 0.1150; distinct cells otherwise; shell facets of one source meet
    only along their octant edges, where their slabs cross without a shared vertex). Shapes of different parts may
    interpenetrate (a shell passes through objects; a node bead sits 0.01 above a hand); closure is the combinatorial
    check of FR-R03G1804-009 on welded positions, proved on every curriculum, fixture and bound scene.
  - **Rejected:** colour alone for movable or anchored sources, tunable or locked dials, targets or forbidden cells,
    lit or dark targets (shape, place and the node bead tell them); a node test by equal arrivals or by |intensity|
    (counterexample 3).
- Q3: How is a wave shell drawn, and why is it bounded? → A: As the source's taxicab crest surfaces clipped to the
  lattice walls, one thin slab per octant facet.
  - Distance is taxicab, so the cells a source reaches at arrival 0 lie on octahedra |Δx| + |Δy| + |Δz| = r. The
    crest radii at the reference tick are r = (12 m − φ) ÷ k for integers m with r > 0, k = 12 ÷ λ; a cell centre at
    taxicab distance d is on the crest exactly when d is such a radius, i.e. when its arrival is 0 (model: 5,431 of
    5,431 crest cells over the 515 witness settings lie on a drawn facet; the source's own cell at phase 0, radius 0,
    has none, 85 readings).
  - Per radius and per octant σ ∈ {±1}³ the facet is the plane Σ σᵢ (xᵢ − pᵢ) = r inside the octant's part of the
    box between the lattice walls (−0.5 … sᵢ − 0.5 in lattice coordinates): a convex polygon of 3 … 6 points, kept
    when it has at least 3 distinct points (model: smallest kept area 0.024056, smallest edge 0.235702), extruded
    0.03 thick along its normal by `Mesh.extrusion` and placed by a rigid frame. Radii run up to the largest corner
    distance, so the part is bounded: at most 6 radii and 28 facets per source, at most 612 vertices (model, over
    every lattice size, cell, wavelength and phase).
  - The shells of different sources cross exactly at the nodes: a node is a cell centre on a facet of every source.
  - **Rejected:** shells at whole radii only (counterexample 1); a box between cell centres (counterexample 2); full
    octahedra (radius up to 10.5 cells, they would dwarf a lattice of at most 4 cells a side and the framing); layer
    contours as tubes (a closed tube cannot follow a clipped diamond without corner frames). Home: clarify Q13.
- Q4: What detail does each tier use, and does every scene fit? → A:
  - **Detail rows** (bevel segments, sphere segments, tube sides, oscillator samples N, ring segments): tier 0: 3, 6,
    10, 24, 24; tier 1: 2, 5, 8, 18, 18; tier 2: 2, 4, 6, 12, 12; tier 3: 1, 3, 4, 8, 8. Shell facets, the bed and the
    square frame are never reduced.
  - **Measured on the model:** the largest curriculum scene is ww-084 at its target (10 parts; 5,687 vertices at row
    0, 2,085 at row 3); the rules bound (16 rocks, 8 rings, 8 frames, 4 sources with the larger body and hand, 4 shells
    parts of 612 vertices, 32 node beads (the most crest cells of one source); 12 parts) is 18,532 vertices at row 0
    and 6,604 at row 3. Both are below tier 3's 52,428, so no legal scene steps down; the step-down exists for safety
    and is tested with a reduced budget.
- Q5: What exactly is recorded, and what is the digest? → A: Per part (integers only): ground `<s_x>,<s_y>,<s_z>`;
  rocks the rock cells `<x>,<y>,<z>` joined by ";"; marks the targets `<x>,<y>,<z><l|d>` joined by ";", then "|", then
  the forbidden cells `<x>,<y>,<z><b|q>` joined by ";" (the readout's mark letters, Field :87); source k
  `<x>,<y>,<z>p<φ>[a][l]` (the readout hash's source text without its index, :373); shells k `k<k>:` then per drawn
  radius `<12 m − φ>f<facets>` joined by ","; nodes the node cells joined by ";"; then a line `field` with every
  cell's intensity in cells order joined by "," (the readout hash's intensity line, :390) and the judgement text
  `WavefrontWeaverField.judge(level, s).canonicalText`.
  - The digest is SHA-256 (`StableHash.sha256Hex`) over "ww-scene 1\n<tier> <detail row>\n", per part
    "<kind> <index> <mesh digest> <records>\n", "field <intensities>\n" and "judgement <text>\n". The model predicts
    each scene's records text exactly (its "records digest" omits the header and the mesh digests); the mesh digests
    are pinned by the RECORD rule.
  - **Rejected:** digesting world coordinates of the layout (the mesh digests hold them); omitting the field line
    (the interference field is what R03-G18-05 colours).
- Q6: Is anything lifted into VisualCore? → A: One piece: the lattice layout.
  - Photon Orchard's public `cellCentre` (PhotonOrchardSceneCompiler.swift:147) and internal `groundMesh` (:416) are
    exactly what Wavefront Weaver needs, so they are lifted (proposal) as `LatticeLayout.cellCentre(_ cell: GridPoint,
    size: GridPoint, lift: Double) -> Vec3` and `LatticeLayout.bed(size: GridPoint, margin: Double, thickness: Double)
    throws(MeshError) -> Mesh` in a new `LatticeLayout.swift` of VisualCoreScenes, with the same arithmetic in the same
    order; Photon Orchard's two functions forward to it bit for bit (its public `cellCentre(_:_:)` keeps its signature;
    its five pinned scene digests unchanged, `po-unchanged`; its 302 declarations unchanged, `documented-decls-po`).
  - Reused unchanged: `Mesh.extrusion` (the facets), `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.dialMark`, `Mesh.band`,
    `Mesh.tube` (the oscillator), `Mesh.merged`, `MeshCache` (the source and shells parts). Not lifted: the shell
    facets (a Wavefront Weaver rule over its taxicab field; Interference Orchard, R03-G15, uses the same distance but
    has no scene yet; clarify Q13); the oscillator ring.
- Not applicable here: camera and gesture timing (R03-G18-06), translucency, interference colour, emission and shell
  animation (R03-G18-05), versioned persistence (R03-G18-08), the level catalog (R03-G18-03, stored). D3 resource caps:
  the tier budgets above; device measurement waits for ImplementationLock-100.

### Session 2026-12-26 (clarify; the lead under the owner's standing delegation)

Each open point of the specify draft was settled with its recommended option; no model value changed (prediction
digest `6f10fdb8…` stands).

- Q13: Where do the crest shells live, and how are they drawn? → A: as clipped octahedral facets (clarification 3),
  built inside Wavefront Weaver's scene target. The facet builder is lifted to VisualCoreScenes (rule 13) only when a
  second game asks for it; Interference Orchard (R03-G15-04) shares the taxicab distance but has no scene spec yet.
  **Rejected:** layer contours as tubes (corner frames needed on every clipped diamond); crest beads only (no shell
  reads as a surface); lifting now (one consumer, no second contract to test it against).
- Q14: Is the interference heightfield geometry in this gate? → A: no. Every cell's intensity is written to the
  records (the `field` line) and pinned by the records digests; its portrayal is R03-G18-05's interference colour on
  the shells. **Rejected:** a per-cell column part here (a seventh part kind with its own bound, still and cache key,
  and a geometric claim R03-G18-05 would restyle).
- Q15: Which CI host group runs the scene suites? → A: group c, unchanged in `ci.yml`; `ci-mirror-c` is measured on
  the final tree before the scene suites are pushed, with the 432 s warning and 459 s move rule. **Rejected:** moving
  to group a now (379.7 s, and it receives the R03-G24-02 and R03-G25-02 solver suites); group d (396.3 s, receiving
  R03-G16-05's look suites).

## Product meaning

The player looks into a small glass lattice of at most 64 cells, each side 1 … 4, floating above a dark bed. Each wave
source is a ball (it slides) or a block (anchored) ringed by a wavy oscillator whose crest and clock hand show its phase
(a ball hand turns, a block hand is locked). Thin translucent shells spread from every source along the lattice's
taxicab metric, octahedral facets clipped at the glass walls; where the shells of every source cross at a cell, a bright
bead marks a node. Round rings on the floor mark the target contour, square frames the forbidden cells; rocks are
blocks. This feature turns the game's exact truth (level and weave state) into the meshes that show it and records with
every source its cell and phase, with every shell its radii, with every mark its state, the node cells and the whole
interference field, so what the player sees always matches what the judge decides. The meshes are made in code from the
level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well formed, and are the same
on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every lattice becomes a scene (Priority: P1)

For any curriculum level at any board state, the compiler produces one scene: the ground, the rocks (when the level has
rocks), the marks, one part per source, one shells part per source with a facet, and the nodes (when there is a node).

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target states on every tier and check the
part kinds and counts, the shells, hands, marks and node beads against the level and the field.

**Acceptance Scenarios**:

1. **Given** a level of n sources and R rocks at a state with w sources owning a facet and N nodes, **When** it is
   compiled, **Then** the scene holds the ground, the rocks part when R > 0, the marks, n source parts in source order,
   w shells parts in source order and the nodes part when N > 0, each tagged with its kind and index, in that order
   (3 … 10 parts over the curriculum, 12 at most).
2. **Given** a state, **When** compiled, **Then** every node bead stands on a cell the readout lists as a node, every
   mark record equals the readout's target and forbidden states, and every hand points along its source's phase.
3. **Given** one source moved or turned, **When** the scene is compiled again, **Then** only that source's part, its
   shells part, the nodes part and the records may differ; the ground, rocks, marks mesh and every other source and
   shells part are equal (model: over the 415 witness steps no other source's part changes).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level, both states and tier 0 … 3, the batch plan stays within the "Wave
mathematics" budget of that tier, and the vertex count falls strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 262,144 vertices, 48 draw calls, 4,096 instances; tier 3: 52,428, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, bodies, oscillators, hands, facets, rings, frames, rocks and beads, in the same places.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a shape, a facet or a bead.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed, manifold and
consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid
   (no problem, 0 boundary edges), so every welded edge has exactly two triangles (edges = 3 × triangles ÷ 2).
2. **Given** a source with fractional crest radii (55 source readings over the witness settings), a source on its own
   crest (85), the smallest facet (area 0.024056) and the fixture with every object maximum (`r03-g18-cube`: 64 cells,
   4 sources, 16 rocks, 8 targets, 8 forbidden cells), **When** compiled, **Then** each part is closed and its vertex
   and triangle counts equal the model's.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, state, tier); its digest is the same on the host and both simulators, and
compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded mark, node, intensity and the judgement
equal the field's.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a state s, **When** compiled, **Then** each source record equals the readout hash's source text, the marks
   record the readout's letters, the nodes record `readout.nodes`, the field line every cell's intensity, and the
   judgement text `judge(level, s).canonicalText` (`impossible` on a certified-impossible level, whose other records
   stay physical).

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames captured from the GL renderer.

**Independent Test**: draw 5 curriculum levels (one per band: ww-001, ww-021, ww-041, ww-061, ww-081) at their target
states, tier 0, off screen at a fixed size; save each frame as a PNG with its SHA-256; check coverage with the shared
helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- The smallest scenes: one source whose crest lies beyond the lattice, no rock, no node: ground, marks, source 0 (3
  parts); ww-019 at its start has 949 vertices at row 0, the curriculum's least. 8 of the 100 starts have no shell at
  all; 53 have no node.
- A source at phase 0 sits on its own crest (radius 0): no facet for that radius, the next radius is λ (85 readings).
- A source with fractional crest radii (λ 4 or 6 and a phase that 12 ÷ λ does not divide): its shells pass between cell
  centres, so no cell is on its crest and the state has no node at all (55 readings, counterexample 1).
- A node on a rock cell (42 readings over the witness settings) or on a source's own cell (21): the bead is drawn
  there like any other; the readout lists it.
- Equal non-zero arrivals at a cell (603 readings with two or more sources; 66 of them troughs, every arrival 6,
  intensity −8 n): not a node, no bead (counterexample 3).
- A `certifiedImpossible` level (`r03-g18-cube`, not in the curriculum): the scene compiles; the judgement record is
  `impossible` and every other record stays physical.
- A state that is not a board (`WavefrontWeaverPuzzle.isBoard` false: a list length other than the sources, a cell
  outside the lattice or on a rock, two sources on one cell, a phase outside 0 … 11, an anchored source moved, a locked
  dial turned): refused as `.state` (the picture never shows a state the play could not hold).
- Two sources on one cell: impossible on a board; a source on a target or forbidden cell is legal (marks and source
  are separate parts; the ring sits on the floor below the body).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame; the
  CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1804-001**: The compiler MUST be a pure function of (level, state, tier) returning a scene snapshot: the
  parts in order (ground, rocks when present, marks, sources in source order, shells in source order when present,
  nodes when present), each with kind, index, mesh and colour role, plus the records, the field line, the judgement
  text, the tier, the detail row used, the vertex and draw-call counts, the bounding sphere and a digest. It MUST NOT
  read time, randomness, GPU state or UIKit.
- **FR-R03G1804-002**: World positions MUST follow one fixed lattice layout for every level (clarification 1) through
  the shared `LatticeLayout` (clarification 6): pitch 1, cell centre (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y),
  every object shape within 0.40 across and 0.46 up or down of its cell centre, the bed the rectangle
  ±(s_x ÷ 2 + 0.30) × ±(s_y ÷ 2 + 0.30) from y 0 to 0.10, which holds every scene's plan extent.
- **FR-R03G1804-003**: The ground, rocks and marks MUST be closed parts whose meshes depend on the level and detail row
  only: one bed, one block per rock, one round ring per target and one square frame per forbidden cell; the rocks part
  MUST be absent when the level has no rock.
- **FR-R03G1804-004**: Each source MUST become one closed part: a ball body when it moves and a block when it is
  anchored, the oscillator ring whose crest points along its phase, and a hand at its phase, a ball when the dial turns
  and a block when it is locked, never told apart by colour alone.
- **FR-R03G1804-005**: Each source with a crest radius that meets the lattice MUST have one closed shells part: one
  0.03-thick slab per non-degenerate octant facet of every crest radius r = (12 m − φ) ÷ (12 ÷ λ) > 0, clipped to the
  lattice walls (clarification 3), so every cell whose arrival from that source is 0 lies on a drawn facet; the part
  MUST be absent when no radius gives a facet.
- **FR-R03G1804-006**: The nodes part MUST hold one bead exactly on every cell that `WavefrontWeaverField.readout` lists
  as a node (every arrival 0), rock and source cells included, and none elsewhere; it MUST be absent when there is no
  node.
- **FR-R03G1804-007**: The records MUST state, from the field: every source's cell and phase with its anchored and
  locked flags, every target lit or dark and every forbidden cell burning or quiet, every shells part's wave number,
  radii and facet counts, the node cells, every cell's intensity and the judgement text (clarification 5).
- **FR-R03G1804-008**: Each tier 0 … 3 MUST have a detail row (bevel and sphere segments, tube sides, oscillator
  samples, ring segments) and the scene MUST fit that tier's "Wave mathematics" budget as planned by the shared batch
  planner. When it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget`
  if the last row does not fit. Parts, shapes, facets and beads are never dropped.
- **FR-R03G1804-009**: Every part MUST pass the shared mesh validation with closure required (no boundary edge,
  non-manifold edge, inconsistent winding or inverted faces), and its vertex and triangle counts MUST equal the shared
  builders' formulas for its shapes.
- **FR-R03G1804-010**: Meshes that depend only on the level and detail row (ground, rocks, marks) MUST be built once
  per row and reused; a source part and a shells part MUST be built once per (row, source, cell, phase) through the
  shared `MeshCache`, so a move or turn rebuilds only that source's two parts plus the nodes part; the records MUST be
  read from the field per snapshot. A probe suite MUST print every promised field: per level and state the parts,
  vertices and triangles per row, the records digest and the judgement; the pieces table and the rules bound per row;
  the five still scenes' part counts; the counterexample counts; the cache keys over every witness; the shell and
  facet extremes.
- **FR-R03G1804-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, the field line and a closing judgement line, and MUST be equal on the
  host, iOS 27.2 and iOS 26.5. A replay (a witness's steps) MUST give one scene per state, equal on a second compile.
  Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context that made them,
  MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a failure MUST be reported
  with its reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills' coverage reference MUST
  be the shared `ProjectedCoverage`.
- **FR-R03G1804-012**: Invalid inputs (a tier outside 0 … 3; a state that is not a board) MUST be refused with a typed
  error carrying the reason code `r3-g18.scene`, in the order tier, "lists count", then per source in index order
  "cell <k>" (outside the lattice or on a rock), "shared <k>" (on an earlier source's cell), "phase <k>" (outside
  0 … 11), "anchored <k>" (moved), "locked <k>" (turned) — the order of `isBoard`'s checks; every reason that cannot
  fire on valid input (§Reasons that cannot fire) MUST be asserted by a test with its argument.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `WavefrontWeaverLevel` | valid: sides 1 … 4, 2 … 64 cells, λ ∈ {2, 3, 4, 6, 12}, 1 … 4 sources (phases 0 … 11; anchored and locked sorted, not every source both), 0 … 16 rocks, 1 … 8 targets, 0 … 8 forbidden cells, budget 1 … 60, start not woven |
| `state` | `WeaveState` | one cell and one phase per source, a board of the level (`WavefrontWeaverPuzzle.isBoard`) |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: every record is read from the field; no float decides an arrival, a node, a mark state, an
  intensity or a verdict. The shells' facet kept-or-dropped decision is exact on the model (radii in sixths, walls in
  halves) and in Swift decides distinctness exactly in integers, with no tolerance (amendment A2).
- Deterministic IEEE 754 arithmetic in the shared builders; the same inputs give bit-equal meshes and digests on the
  host and both simulator runtimes.
- No hash-seed or scheduling dependence: no record, digest or part order depends on a `Dictionary` or `Set` iteration
  order (Swift seeds hashing per process) or on the completion order of the sweep's parallel compiles; parts and
  records are emitted in the fixed scene order, `MeshCache` (recency by a use counter, MeshCache.swift:15–16) and the
  level-mesh dictionary serve lookups only, and the sweep stores each scene at its catalog index. No pseudorandom
  generator is used (the curriculum is stored, R03-G18-03).
- Bounded work: at most 12 parts and 18,532 vertices per scene at row 0 (rules bound); at most 6 radii and 28 facets
  per shells part; a step rebuilds at most two cached parts and the nodes part; one `MeshCache` of 128 entries holds
  every key of a witness replay on all four rows (at most 12 keys per row and 2 parts per key, 96 entries).
- Manifold rules: every part watertight (0 boundary edges after the validation's weld), every edge shared by exactly
  two consistently wound triangles, outward faces; shapes of one part never share a position.
- GL context ownership: the compiler holds no GL object; `PartMeshDrawing` owns the GPU copies of one context
  generation, released on memory warning, teardown or context loss and rebuilt from the CPU snapshot.
- No new GLSL, no asset, no font, no third-party code, no network, purchase, tracking or advertising code.

### Key Entities

- **Scene part**: kind (ground, rocks, marks, source, shells, nodes), index, mesh, colour role, records.
- **Scene snapshot**: the parts in order, the records, the field line, the judgement text, the tier, the detail row,
  the vertex and draw-call counts, the bounding sphere and the digest.
- **Detail table**: per tier the bevel and sphere segments, tube sides, oscillator samples and ring segments
  (clarification 4).
- **Crest shell**: per source the crest radii that meet the lattice and per radius its octant facets (clarification 3).
- **Lattice layout** (lift): the cell centre and the bed, shared with Photon Orchard.
- **Level mesh cache**: the three level-only parts per detail row and a `MeshCache` of source and shells parts keyed by
  (row, kind, source, cell, phase).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1804-001**: 100 % of the 100 curriculum levels compile at their start and target states on tiers 0 … 3
  (800 scenes) with the model's part kinds, vertex counts and triangle counts (row 0 total 552,009 vertices; largest
  ww-084 target 5,687; least ww-019 start 949).
- **SC-R03G1804-002**: 100 % of those scenes fit their tier's budget with no step-down, and for every scene each row
  has strictly fewer vertices than the row before.
- **SC-R03G1804-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G1804-004**: 100 % of recorded sources, marks, shells, nodes, field lines and judgements equal the field at
  the start and target states of all 100 levels (the model's records digests; `bc5fd415…` over the 200 records texts
  in catalog order, start before target); every crest cell lies on a drawn facet within 1e-9 world units.
- **SC-R03G1804-005**: 5 pinned scene digests (ww-001, ww-021, ww-041, ww-061, ww-081 at their target states, tier 0)
  are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying the witnesses of the five still levels and of
  `r03-g18-fx-small` at tier 3 (29 states) gives one scene digest per state, equal on a second compile; the step check
  covers all 415 witness steps (one source's two keys per step), and the cache over the 100 witnesses meets 584
  (source, cell, phase) keys per row in total (the other 95 witnesses' scenes are bounded by arithmetic, §Replay
  strategy).
- **SC-R03G1804-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G1804-007**: At least 7 invalid inputs are refused with `r3-g18.scene` (one per reason of FR-R03G1804-012);
  0 changes to the play fingerprint; the 3 counterexamples below are each caught as stated.
- **SC-R03G1804-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted); the host suites pass in their CI group within its limit and the simulator
  suites on both runtimes; device timing waits for the device campaign.

## Model predictions

An independent Python model was written on 2026-12-26 (kept in `.autonomy/private/lead-scripts/g1804`). `wwrules.py`
writes the R03-G18-01 rules again from the field's rule text and reads the committed resource itself
(`WavefrontWeaverCurriculum.json`, file SHA-256 `650dd09b…`); `wwfixtures.py` transcribes the ten fixed levels as data
and the values the committed tests pin; `wwscene.py` holds the proposed layout, parts, shells and records and the shared
builders' counts. No repository Swift is imported. Integers only are hashed; facets are computed in exact fractions.
Prediction digest of the whole model output (`python3 .autonomy/private/lead-scripts/g1804/run_all.py`, run from the
repository root): `6f10fdb8413fce89bea67a197a7d2d40226236885ba82baf9e4ccb7d15bfee3d`.

**Reproduced first** (28 of 28; the model stops if one differs): the ten fixture fingerprints
(WavefrontWeaverLevelTests.swift:34–43); the readout hashes of fx-small's start and solution and the judgement digests
of fx-small (3,264 states) and cx-coherence (144) (WavefrontWeaverFieldTests.swift:34–48); fx-small's witness
(WavefrontWeaverReplayTests.swift:146) reaching its solution (WavefrontWeaverTestFixtures.swift:69); the catalog digest
`83abe769…` (recomputed from the 100 level fingerprints, move counts and target lines, equal to the stored and the
pinned value, WavefrontWeaverCurriculumTests.swift:81); the ten authored digest lines (:904–914); the decoder checks on
all 100 entries (every witness legal and reaching its target, every target a woven board, no start woven, every
contrast legal with its stored reason); 100 distinct fingerprints. Not reproduced: the replay digest `42cbc6ae…`
(WavefrontWeaverReplayTests.swift:107), which hashes play-state fingerprints the model does not implement.

**Pieces** (vertices / triangles):

| Row | Ground | Rock | Target ring | Forbidden frame | Ball body | Block body | Oscillator | Ball hand | Block hand | Node bead | Facet, 3 points | Facet, 6 points |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 24 / 12 | 380 / 588 | 125 / 192 | 25 / 32 | 145 / 264 | 380 / 588 | 275 / 480 | 145 / 264 | 380 / 588 | 145 / 264 | 18 / 8 | 36 / 20 |
| 1 | 24 / 12 | 212 / 300 | 95 / 144 | 25 / 32 | 101 / 180 | 212 / 300 | 171 / 288 | 101 / 180 | 212 / 300 | 101 / 180 | 18 / 8 | 36 / 20 |
| 2 | 24 / 12 | 212 / 300 | 65 / 96 | 25 / 32 | 65 / 112 | 212 / 300 | 91 / 144 | 65 / 112 | 212 / 300 | 65 / 112 | 18 / 8 | 36 / 20 |
| 3 | 24 / 12 | 92 / 108 | 45 / 64 | 25 / 32 | 37 / 60 | 92 / 108 | 45 / 64 | 37 / 60 | 92 / 108 | 37 / 60 | 18 / 8 | 36 / 20 |

**Scenes** (vertices / triangles per row; edges = 3 T ÷ 2):

| Scene | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|
| ww-001 target (still) | g, m, s0, w0, n (5) | 1,653 / 2,592 | 1,145 / 1,680 | 861 / 1,168 | 543 / 624 | woven |
| ww-021 target (still) | g, r, m, s0, w0, n (6) | 2,226 / 3,468 | 1,506 / 2,184 | 1,186 / 1,604 | 720 / 816 | woven |
| ww-041 target (still) | g, m, s0, w0, n (5) | 1,312 / 2,120 | 878 / 1,340 | 660 / 944 | 390 / 484 | woven |
| ww-061 target (still) | g, r, m, s0, w0, n (6) | 2,823 / 4,504 | 1,861 / 2,800 | 1,475 / 2,104 | 841 / 1,040 | woven |
| ww-081 target (still) | g, r, m, s0–s2, w0–w2, n (10) | 4,569 / 6,972 | 2,969 / 4,152 | 2,489 / 3,284 | 1,451 / 1,568 | woven |
| ww-084 target (largest) | g, r, m, s0–s2, w0–w2, n (10) | 5,687 / 8,388 | 3,895 / 5,220 | 3,247 / 4,052 | 2,085 / 2,116 | woven |
| ww-019 start (least) | g, m, s0 (3) | 949 / 1,536 | 603 / 924 | 457 / 664 | 243 / 308 | unwoven |
| rules bound | 12 parts | 18,532 / 27,532 | 12,436 / 16,780 | 10,724 / 13,644 | 6,604 / 6,796 | — |

Kinds: g ground, r rocks, m marks, s<k> source k, w<k> shells k, n nodes.

| Fixture scene | Parts | Row 0 | Row 3 | Records digest | Judgement |
|---|---|---|---|---|---|
| `r03-g18-fx-small` start | g, r, m, s0, s1, w0, w1 (7) | 2,619 / 3,764 | 1,019 / 976 | `6daba1f4…` | `unwoven:0,1,2:` |
| `r03-g18-fx-small` solution | g, r, m, s0, s1, w0, w1, n (8) | 3,399 / 5,308 | 1,151 / 1,296 | `55b48fee…` | `woven` |
| `r03-g18-cx-coherence` start | g, m, s0, s1, w0 (5) | 1,917 / 2,948 | 585 / 620 | `70c67b02…` | `unwoven:0:` |
| `r03-g18-cube` start (every object maximum) | g, r, m, s0–s3, w1–w3 (10) | 10,792 / 16,684 | 3,040 / 3,580 | `dc58463d…` | `impossible` |

- Proposed records text of fx-small's solution (the scene digest text without its header and mesh digests; its
  SHA-256 is the records digest `55b48fee811e7e798aa011ef44f698e4e112df3718c7e187a45022df6a8f9b40`):

  ```text
  ground 0 3,3,2
  rocks 0 0,1,1
  marks 0 2,2,0l;0,1,0l;1,1,1l|2,1,1q
  source 0 0,0,1p4l
  source 1 2,2,0p0
  shells 0 k4:8f7,20f2
  shells 1 k4:12f6,24f1
  nodes 0 1,0,0;0,1,0;2,2,0;2,0,1;1,1,1;0,2,1
  field -8,16,-8,16,-8,-8,-8,-8,16,-8,-8,16,-8,16,-8,16,-8,-8
  judgement woven
  ```

  fx-small's start reads `source 1 2,0,0p10`, `shells 1 k4:2f8,14f4`, no nodes line, `marks 0
  2,2,0d;0,1,0d;1,1,1d|2,1,1q`, field `-12,12,0,12,-12,0,0,0,0,0,-12,12,0,12,-12,0,0,0` and judgement
  `unwoven:0,1,2:` (records digest `6daba1f461e3b51a40b49651d091bd5fe57ade971550002eaa2f7c2bad0ea773`); the cube's
  start has no `shells 0` (phase 0, next radius 12 beyond the lattice) and records digest
  `dc58463d1742a4c7a79537981c5e004dcba2ecb7025e0f5bfaab3c11a505284e`. The scene digest of each is its records text
  with the header "ww-scene 1\n<tier> <detail row>\n" and every part's mesh digest inserted; it is unknown until the
  Swift compiler runs (mesh digests hash binary64 bit patterns) and is pinned by the RECORD rule.
- Still records at the targets (the model's records text, for the tests): ww-001 ground `3,3,1`, marks
  `2,0,0l;1,1,0l|`, source 0 `0,0,0p10a`, shells 0 `k1:2f6`, nodes `2,0,0;1,1,0;0,2,0`; ww-081 ground `4,4,2`, rocks
  `2,1,0;0,0,0;2,3,1`, marks `1,1,0l;0,1,1l|0,2,0q;0,1,0q;2,0,0q`, sources `3,3,1p7a`, `3,0,1p8l`, `3,1,1p9a`, shells
  `k1:5f4`, `k1:4f6`, `k1:3f7`, nodes `1,1,0;0,1,1`. The model's output lists every still record.
- Totals over the 800 scenes: rows 0 … 3 sum 552,009, 367,969, 298,593 and 180,017 vertices.
- Bounds: lowest y 0 exactly (the bed's bottom); plan extent the bed's rectangle (shell slabs reach at most 0.0087 past
  a wall); highest y at most s_z + 0.2087 (a shell slab at the top wall; a node bead's top is s_z + 0.16); the lowest
  shell point is at y 0.1913, above the bed's top. The bounding sphere is `MeshBounds.sphere(enclosing:)` of the
  positions.
- Witness cache: over start and witness settings, 584 distinct (source, cell, phase) keys per row in total (ww-099 the
  most, 12); each step changes exactly one source's key; over the 415 steps the shells part of the stepped source is
  present before and after 377 times, appears or vanishes 17 times and is absent both times 21 times; the nodes part
  changes 273 times and the marks records 211 times.
- Step-down seam: the largest scene at tier 0 with a test budget of 3,500 vertices steps to row 2 (3,247); with 2,000
  it is refused `.budget(tier: 0, vertices: 2,085)`.
- Scene digests: unknown until the Swift compiler runs; pinned by the RECORD rule after two agreeing host runs and
  reproduced bit for bit on iOS 27.2 and 26.5.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of steps gives a sequence of states; each scene is recompiled from them, so a replay
  shows the same scenes (one digest per state); the cache keeps source and shells parts per (row, kind, source, cell,
  phase). Tested subset (each test under 30 s): the witnesses of the five still levels (ww-001 1 step, ww-021 3,
  ww-041 3, ww-061 5, ww-081 7: 24 states) and fx-small's 4-step witness (5 states) are compiled at tier 3 twice each
  and compared whole, with one digest per state (29 states); the step check (exactly one source's key changes, and the
  ground, rocks, marks mesh and every other source and shells part are equal) runs over all 415 witness steps; the
  cache is checked against `compile` on all four rows for the five still levels and the cube fixture, and the 584 keys
  are counted from the field over all 100 witnesses. **Bound for the other 95 witnesses (491 states):** each state is
  reached through the same `WavefrontWeaverField.applied` (checked on all 415 steps); `compile` is a pure function of
  level, state and row (no clock, randomness or shared mutable state; equality on a second compile holds wherever it
  is run, 29 of 29), so a second compile can differ only through state the compiler does not have; the counts and
  records of all 800 start and target scenes are pinned by the sweep's digests; and the probe runs the cache over every
  witness to 584 keys (`probe-r2`). The cost of running them all is measured at implement and printed; the subset
  stays the test.
- **Response to invalid action**: a move of an anchored source, a turn of a locked dial, a move into a rock, another
  source or out of the lattice and steps past the budget are refused by the rule kernel (R03-G18-01, `ActionRejected`,
  WavefrontWeaverPlay.swift:57); the scene shows the unchanged state. A state that is not a board is refused by the
  compiler (FR-R03G1804-012) with `r3-g18.scene` and the first failing reason; nothing is built before the checks
  pass, so nothing partial is returned. The compiler's validation accepts exactly the states `isBoard` accepts: on
  the refusal fixtures and on every single-source change of the 100 starts (each source to every lattice cell, to
  the six cells one step past the lattice on each axis from its start cell, and to every phase −1 … 12):
  7,582 changes, 2,848 boards and 4,734 refused (model, counted at analyze), compared without building a mesh.
- **UI behaviour**: this feature has no controls; it provides the picture that R03-G18-06 makes touchable. The scene
  carries no text; the colour-free descriptions are the field's (`describe`, Field :418, :432, :446).
- **Limits**: at most 4 sources, 16 rocks, 8 targets, 8 forbidden cells, 4 shells parts of at most 6 radii and 28
  facets each, 32 node beads; at most 12 parts, so 12 draw calls and 12 instances within the family's 48 and 819
  (tier 3); at most 18,532 vertices at row 0.
- **Memory**: a snapshot holds at most the rules bound, 18,532 vertices and 27,532 triangles at row 0 (at 64 bytes per
  CPU vertex and 12 per triangle about 1.5 MB; the largest curriculum scene about 0.46 MB). The level-only parts hold
  at most 7,304 vertices and 11,212 triangles at row 0 (about 0.6 MB); a cached part is at most 52,992 GPU bytes by
  `MeshCache`'s own measure (a block body, oscillator and block hand), so 128 entries hold at most about 6.8 MB, below
  its 32 MiB byte cap. The GPU copies of a drawn scene (`MeshRenderer` uploads interleaved Float32 positions and
  normals, 24 bytes per vertex, and 4 bytes per index, MeshRenderer.swift:115–118) take at most 775,152 bytes for the
  rules bound at row 0 (237,144 for ww-084's target); `PartMeshDrawing` releases superseded renderers together (at
  most `retiredLimit` 16 held). Every figure is arithmetic: nothing is measured at this gate, and device memory waits
  for ImplementationLock-100. GPU copies are released on a memory warning (FR-R03G1804-011).
- **Accessibility**: movable and anchored sources, tunable and locked dials, targets and forbidden cells, nodes and
  phases are told apart by shape, count and place (ball or block body, ball or block hand, round ring or square frame,
  a bead or none, the hand's and the oscillator crest's direction), never by colour alone; this feature has no
  controls or text; Reduce Motion is honoured by R03-G18-05 and R03-G18-07, since this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program (`MeshRenderer`, MeshRenderer.swift:31–66, expanded under
  `#version 300 es`, ShaderLibrary.swift:71) already compiles on both simulator runtimes. Its resource use stays far
  inside the GLSL ES 3.00 minimums: 3 vertex attributes (of 16), 3 `mat4` vertex uniforms (12 of 256 vectors), 5
  fragment uniforms (5 of 224 vectors), 3 varyings (of 15 vectors) and 32-bit indices (`GL_UNSIGNED_INT`, core in
  ES 3.00, :175); the largest part has 6,080 vertices. This gate adds no uniform, attribute or shader stage.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network, purchase,
  tracking or advertising code.

## GL-still acceptance (code-only procedural art)

- Stills: ww-001, ww-021, ww-041, ww-061 and ww-081 (the first level of each band) at their target states, tier 0,
  drawn off screen at 256 × 256 through `RenderHost.renderOffscreen` (RenderHost.swift:499) with the shared Lambert
  `MeshRenderer` of `PartMeshDrawing`, clear black, and `SphereFraming.authoredCamera` of the scene's bounding sphere.
  The authored camera (distance 2.2 r, field of view π/3; SphereFraming.swift:48, :61) draws
  256 ÷ (2 · 2.2 r · tan(π/6)) ≈ 100.8 ÷ r px per world unit at the framing centre, r being the bounds radius
  (`MeshBounds.sphere`: the half-diagonal of the box from a bed corner to the top; about 2.62 for ww-001's 3 × 3 × 1
  lattice, 3.31 for ww-041's 4 × 4 × 1 and 3.44 for ww-081's 4 × 4 × 2), so the stills draw about 29 … 39 px per world
  unit (27.8 for the tallest curriculum lattice, 4 × 4 × 3); an oscillator tube (diameter 0.05) spans about
  1.5 … 1.9 px and a hand (0.09 … 0.10) at least 2.6 px.
- Colour roles (linear RGBA, proposal): ground (0.18, 0.20, 0.26, 1), rocks (0.40, 0.38, 0.36, 1), marks (0.92, 0.92,
  0.86, 1), sources (0.96, 0.78, 0.46, 1), shells (0.46, 0.72, 0.96, 1), nodes (1.00, 0.98, 0.86, 1). Translucency,
  interference colour and emission are R03-G18-05's.
- Evidence: the test prints `PROBE still <id> <runtime> sha256=<hex>` for the PNG bytes (`StillImageEncoder`,
  StillImage.swift:86); with `TEST_RUNNER_VC_WRITE_STILLS` exported as the absolute path of the runtime's folder it
  writes the PNGs, committed under `docs/apps/wavefront-weaver/stills/{ios27,ios26}/` (10 files). Coverage uses the
  shared `ProjectedCoverage` of the same meshes and camera (≥ 95 % covered within 1 px, ≤ 2 % stray). These are real
  GL frames from iOS 27.2 and 26.5 simulators, not mock-ups; simulator frames are never device evidence.

## Counterexamples (real cases the compiler must catch)

Each was found on the model over the committed curriculum (2026-12-26); the scene tests reproduce them on the Swift
compiler.

1. **Shells only at whole radii.** At ww-082's witness state `1,1,1p7;3,1,2p0;0,3,0p2`, source 0 (λ 6, k 2, phase 7)
   has crest radii (12 m − 7) ÷ 2 = 2.5, 8.5, …: its shells pass between cell centres, so no cell is on its crest and
   the state has no node (`unwoven:0,1:`). A compiler that draws shells only through cell centres would show no shell
   for that source and hide why its phase cannot weave; the proposal draws `shells 0 k2:5f8` (8 facets, 240 vertices,
   128 triangles). 55 source readings over the 515 witness settings have fractional radii (40 at λ 4, 15 at λ 6).
2. **Shells clipped between cell centres.** At ww-001's target (3 × 3 × 1, source (0, 0, 0), phase 10, radius 2) the
   box between cell centres has zero height, so every facet collapses to a segment: 0 facets instead of 6, and the
   picture would show no shell on any flat level. Over the 200 curriculum start and target scenes 190 would lose
   facets (1,796 in all); 60 levels are flat. The shells are clipped to the lattice walls.
3. **A node by equal arrivals.** At ww-044's witness state `3,1,0p10;1,0,0p9`, target cell (3, 0, 0) receives both
   sources at index 11 (equal, intensity 14) and is not a node (`unwoven:0,1:`). A coherence test that compares
   arrivals with each other instead of with 0 would light a bead on a dark target. Over the witness settings 603 cell
   readings with two or more sources have equal non-zero arrivals; 66 are troughs (every arrival 6, intensity −8 n;
   first at ww-082 `1,1,1p10;3,3,2p0;0,3,0p2`, cell (2, 3, 0), intensity −24), which a |intensity| = 8 n test would
   also light. Beads follow `isNode` (every arrival 0) only.

## Impossible states

A part with an index outside the level; a scene whose parts disagree with the level's counts; a source part whose cell,
phase, body or hand disagrees with the state and the anchored and locked lists; a shells part with a radius whose
arrival is not 0, a missing crest radius that meets the lattice, or a degenerate facet; a crest cell off every drawn
facet; a node bead on a cell that is not a node or a node without a bead; a marks record that differs from the
readout; a field line that differs from the readout's intensities; a judgement text that differs from `judge`; a state
that is not a board; a scene above its tier's budget; a mesh with boundary edges; a scene digest that differs between
platforms for the same inputs.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument | Test (proposal) |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 18,532 at row 0 < 52,428 (tier 3) | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 scenes compile closed | `everyCurriculumLevelCompiles`, `everyPartIsClosed` |
| `Mesh.extrusion` refusals (facets) | ≥ 3 distinct points, area ≥ 0.024056, edge ≥ 0.235702, depth 0.03 > 0 | `shellsFollowTheCrests` |
| `flatPrism` refusal (bed, lift) | 4 points, margin 0.30, depth 0.10 > 0 | `latticeLayoutBed` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.05, 0.08, 0.18 > 0; segments ≥ 3; finite centres | `sourcesShowTheirDials` |
| `bevelledBox` clamp | bevels 0.06 < 0.16, 0.06 < 0.20 and 0.02 < 0.045 | `sourcesShowTheirDials` |
| `Mesh.band` refusals | 0 < inner 0.30 < outer 0.40; bottom −0.46 < top −0.42; segments ≥ 4 | `marksFollowTheReadout` |
| `Mesh.tube` refusals (oscillator) | radius 0.025 > 0; N ≥ 8 distinct points on a circle of radius 0.30 | `sourcesShowTheirDials` |
| shells `.mesh(part: "shells <k>")` | radii and facets come from the field's own arrival rule | `shellsFollowTheCrests` |
| `LatticeLayout` refusals (lift) | `bed`: sides 1 … 4 of a checked level, margin 0.30 finite and ≥ 0, thickness 0.10 > 0; `cellCentre` is total | `latticeLayoutBed` |
| `Mesh.merged` `.budget`; empty merge | largest part 6,080 (rocks, rules bound, row 0; amendment A1) < 262,144; rocks, shells and nodes built only when non-empty | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 12 items, each a valid mesh | `everySceneFitsItsTier` |
| cache eviction on a witness replay | ≤ 12 keys per row × 2 parts × 4 rows = 96 < 128 entries | `sceneCacheEvictsOldestPastItsCap` (cap seam 4) |

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared extrusion,
sphere, bevelled box, dial mark, band, tube, merge, validation, bounds, cache and batch-planning functions and the
shared scene helpers (`SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`, `ProjectedCoverage`, `PartMeshDrawing`,
`MeshCache`, the lifted `LatticeLayout`, `ConvexHull2D.hull` for a facet's corner order and `CurriculumText.joined`
for the field line), not copy them. It is also rejected if `WavefrontWeaver` already holds a scene
compiler (it does not: `WavefrontWeaver/` holds `Core/` and `CoreTests/` only, checked 2026-12-26), if it adds a
private copy of the coverage mask, the part drawing, the cache, the lattice layout or a ring, reuses another game's
scene types, or keeps a private helper another game would copy instead of lifting it to VisualCore (the lattice layout
is lifted, clarification 6); the arrivals, nodes, marks and intensities come from `WavefrontWeaverField`, never a
second rule.

Identity: sharing the lattice layout with Photon Orchard shares a formula, not the picture. Photon Orchard shows
lanterns, triangular glass prisms with pointers, floating crystals with crowns, leaf tufts and bending light tubes;
Wavefront Weaver shows balls and blocks ringed by phase oscillators, octahedral taxicab shells clipped at the glass
walls, node beads where every shell crosses, floor rings and square frames. Interference Orchard (R03-G15) shares the
taxicab distance but has no scene, and its emitters, power dials and spots are another mechanic. This gate adds no
shader; the shader signature is R03-G18-05's.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (each through `python3 scripts/migration_ledger.py run-check --gate R03-G18-04 --name <name> --
  <argv>`, relative paths, no shell; final argvs in the plan's §Run-checks, which is the complete list; this table
  names the core ones); `<base>` is the clarify commit or the newer commit of the plan's base rule:

| Name | Argv |
|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/WavefrontWeaver Packages/ExperiencesRound03/PhotonOrchard Packages/VisualCore/Sources/VisualCoreScenes Packages/VisualCore/Tests/VisualCoreScenesTests` |
| `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter LatticeLayoutTests` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` |
| `api` | `python3 scripts/check_public_api.py` |
| `po-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` |
| `documented-decls-po` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1804-po-api.txt --update` |
| `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests --skip WavefrontWeaverPinSetTests` |
| `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverPinSetTests` |
| `probe-r2` | as `probe` (phase 2, through the compiler) |
| `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverSceneTests WavefrontWeaverExperienceTests --result-name r03g1804-sim-27` |
| `sim-26` | as `sim-27` with `sim-26.5` and `r03g1804-sim-26` |
| `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverStillTests --result-name r03g1804-stills-27` (exported `TEST_RUNNER_VC_WRITE_STILLS`, never in the argv) |
| `stills-26` | as `stills-27` with `sim-26.5` and `r03g1804-stills-26` |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1804-ww-api.txt --update` |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests.probeCompileTimeOfTheLargestLevel` |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` (the group c filter of ci.yml:316 at that commit) |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `docs` | `python3 scripts/validate_docs.py` |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) |

  The pipe characters inside the filter are regular-expression alternation inside one quoted argument (the table
  escapes them), not shell pipes. A rerun after a failure or a change takes the next free `-rN` of its stem; the RECORD
  runs are `host-scene`, `host-scene-a2`, then `-a3` … (`host-scene-r2` is the run with the pins); a phase-1 probe rerun
  is `probe-a2` …; after any edit of the scene tests once pinned, the next free `host-scene-rN` and `pin-set-rN` run
  before the seal.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned scene digests), independent replay proof (the 29-state replay subset equal on a second
  compile, the other 95 witnesses bounded by arithmetic, and the Swift records equal to the independent model's records
  digests, `bc5fd415…` over the 200 curriculum scenes), simulator xcresult, the GL stills (PNG with SHA-256, iOS 27.2
  and 26.5; the final look is R03-G18-05's). Signed device samples belong to the device campaign after
  ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.


### Amendments 2026-12-26 (plan)

- **A1.** §Reasons that cannot fire, `Mesh.merged` row: 1,035 was the largest source part; the largest part of any
  scene is the rules bound's rocks part, 6,080 vertices at row 0 (largest curriculum part 1,140). The conclusion
  (< 262,144) stands.
- **A2.** §Nonfunctional guardrails: distinctness of facet corners is decided exactly in integers (research D4), so no
  tolerance exists; no float decides a facet.
- **A3.** §Exit gates: this table is not the complete list; plan §Run-checks adds 12 planned rows and the fallback rows,
  and `script-tests-a/b/c` take run-check's `--timeout 900`.

### Amendments 2026-12-26 (analyze)

- **A4.** §Rejection as a duplicate: the facet corners are ordered by the shared `ConvexHull2D.hull` (the plan's
  scratch draft held a private copy of the same monotone chain) and the field line is `CurriculumText.joined`
  (nine games hold a private joiner); research D0, D3, D4.
- **A5.** §Replay strategy, invalid actions: the population on which the validation equals `isBoard` is stated
  (7,582 single-source changes of the 100 starts; research D5).

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverScene.swift`: part kinds, colour roles, records,
  detail table, errors, snapshot.
- `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverSceneCompiler.swift`: crest shells and facets, the
  parts, the compiler and its cache (on the shared `MeshCache`).
- `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverSceneTests.swift`: host tests and the
  `WavefrontWeaverPinSetTests` suite of `pin-set` (the 800-scene sweep, records, closure, cache, refusals,
  counterexamples, replay subset, digests).
- `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverSceneProbeTests.swift`: the non-failing probe.
- `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/WavefrontWeaver/ExperienceTests/WavefrontWeaverStillTests.swift`: stills (iOS only).
- `docs/apps/wavefront-weaver/stills/<runtime>/ww-001.png` … `ww-081.png`: the GL stills (10 files).
- The lift (clarification 6): `Packages/VisualCore/Sources/VisualCoreScenes/LatticeLayout.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/LatticeLayoutTests.swift`; edits to
  `PhotonOrchardSceneCompiler.swift` (adopts it), `docs/api/visualcore-public-api.txt` and
  `Packages/VisualCore/README.md` (Photon Orchard has no package manifest under `docs/apps/photon-orchard/`, which
  holds its stills only, so none is refreshed; re-checked at implement).
- Edits: `Packages/ExperiencesRound03/Package.swift` (the targets `WavefrontWeaverScene`, `WavefrontWeaverExperience`,
  their test targets and library products); `.github/workflows/ci.yml` only if the mirror rule moves a game
  (clarify Q15); `README.md` and `docs/automatedtesting.md`.

## Assumptions

- The lattice fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the scene's bounding
  sphere; the thinnest shapes span about 1.5 px in a 256-pixel still; coverage compares the GL frame with the CPU
  projection of the same meshes, so sub-pixel shapes count on both sides alike.
- The shared Lambert part drawing is enough to prove geometry; translucent shells, interference colour on the shells
  and the field, node emission, bloom and the shells' expansion are R03-G18-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
- The curriculum facts and counts above were computed by the model from the stored curriculum and the committed rule
  text and are re-checked by the planning probe; the Swift values are the evidence.
- **Traceability:** builds on R03-G18-01 (rules), R03-G18-02 (witnesses and replay) and R03-G18-03 (the curriculum),
  all pass; its shape follows R03-G17-04 (the latest scene compiler, converged, close pending) and R03-G16-04.

## Open points

None. The three points of the specify draft were settled by clarify Q13 … Q15 (§Clarifications).
