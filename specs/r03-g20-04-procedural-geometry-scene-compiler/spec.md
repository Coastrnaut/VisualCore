# Feature Specification: R03-G20-04 — Time-Lock Labyrinth: procedural geometry scene compiler

**Feature Branch**: `r03-g20-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G20-04 (migration ledger, game feature of experience R03-G20) · FR-R03G2004-###,
SC-R03G2004-###, T-R03G2004-###

**Input**: the archived R03-G20-04 `/speckit-specify` prompt (round3.md line 21641) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Product intent: "Synchronize repeating gates with a moving light traveler." Hero art: "clockwork doors
pulse in offset temporal loops; Deterministic timeline buffers, ghost trails, reversible deformation shaders." Math
foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and hash canonical state." Solver basis:
"bounded time-expanded search with cycle memoization." Math basis of this game (R03-G20-01, committed): a level is a
grid of 2 … 12 columns and rows, a route of 2 … 32 distinct neighbouring cells (entry first, exit last), 1 … 6 gates
on route indices 1 … last, each with a pattern of `loop` slots (2 … 8; 1 open), the locked gates (at most g − 1),
1 … 3 sentinels (pivot, axis, amplitude 1 … 4, start offset, start direction) on disjoint corridors, a hold 0 … 6, a
horizon 1 … 120 and an edit budget 1 … 40 (TimeLockLabyrinthLevel.swift:176–243). The puzzle state is a
`LabyrinthPatterns` (:121): per gate its open slots. The run (TimeLockLabyrinthRun.swift:385): at tick 0 the traveler
stands at route index 0 and every sentinel at its start offset; in the step from t to t + 1 the traveler moves one
route index unless the gate on the next index is closed in slot t mod L (`isOpen` Level :135; then it waits), and
every sentinel takes one `ShuttleStep.stepped()`. The physical judgement (`scan` :436) checks, tick by tick from 0,
the first contact (`BodyContact.first` with the traveler as body 0: a shared cell, or a swap between t − 1 and t) →
`caught(t, j)`; else, with a the first tick on the exit, the tick a + hold → `escaped(a)`; else `stranded` at the
horizon; `judge` (:171) says `impossible` on a `certifiedImpossible` level.

**Source provenance**: the archived specify prompt of R03-G20-04 (`python3 scripts/planning_index.py prompt --feature
R03-G20-04 --stage specify`); the R03-G20 design in `docs/archive/planning/rounds/round3.md` §20 (heading at line
21338; renderer line "The renderer consumes immutable snapshots and interpolates between previous and current tick";
GLES3 pipeline "Rebuild resources after EGL context loss from CPU scene descriptor"; geometry "motion trails,
reversible shader deformation and ghost snapshots"); `docs/catalog/experience-catalog.json` (R03-G20, family
"Temporal puzzles", premium, code at line 14079); R03-G20-01 (level, run, play, puzzle), R03-G20-02 (solver, replay)
and R03-G20-03 (compiler and the stored 100-level curriculum `TimeLockLabyrinthCurriculum.json`, file SHA-256
`59820218…`, catalog digest `1923e77f…`), all recorded pass (commits 832629711, acc2894e1, 0cccd49e1); the scene
compilers of Pendulum Timeglass (R03-G19-04, pass, commit b0d93b04d; the same family and the same fixed-step
timeline), Photon Orchard (R03-G17-04) and Color Vaults (R03-G16-04) as the pattern; the shared geometry of
VisualCoreScenes (R03-F04 geometry, R03-F06 batching, `LatticeLayout` of R03-G18-04) and the shared drawing of
VisualCoreRendering. Facts were checked read-only at commit `cf56bf6a7`; every number below comes from the
independent model of §Model predictions over the committed resource.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G20 only. It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no
  presenter, registration, `project.yml` link or `xcodegen generate`: Time-Lock Labyrinth becomes a registered
  candidate with linked products at R03-G20-10 and is integrated at X-R03-G20. The experience is premium; entitlement
  comes from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind. The
  source's price, "no IAP" and device-campaign text is ignored.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn through
  the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature draws its
  meshes with the shared Lambert part drawing only, to prove the geometry. The door pulse, ghost translucency, trails,
  reversible deformation, emission and the tick-to-tick interpolation (the visual signature) belong to R03-G20-05 and
  later.
- **Device-only items:** none in this gate (frame time and memory on D1–D3 belong to the device campaign after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G20-01 (pass): `TimeLockLabyrinthLevel` (Level.swift:176; `grid` :384, `freeGates` :403, `startPatterns`
    :410, `corridor` :428, `sentinelCell` :439, `fingerprint` :356), `LabyrinthPatterns` (:121; `isOpen` :135, `line`
    :144), `LabyrinthToggle` (:158), `LabyrinthTick` (Run.swift:59; `waited` :68, `contact` :71),
    `LabyrinthJudgement` (:86; `canonicalText` :100), `LabyrinthReadout` (:117), `TimeLockLabyrinthRun.readout`
    (:155), `judge` (:171), `physicalJudge` (:180), `moves` (:189), `applied` (:202), `readoutHash` (:282), the
    colour-free descriptions (`describe` gate :336, tick :355), `TimeLockLabyrinthAction` and `ActionRejected`
    (TimeLockLabyrinthPlay.swift:29, :51).
  - R03-G20-02 (pass): `TimeLockLabyrinthPuzzle.isBoard` (TimeLockLabyrinthPuzzle.swift:67: exactly one list per
    gate, each exactly `loop` values of 0 or 1, every locked gate's list its stored pattern, checked in that order),
    `TimeLockLabyrinthSolver.solve` (TimeLockLabyrinthSolver.swift:172) and `TimeLockLabyrinthReplay.verify`
    (TimeLockLabyrinthReplay.swift:84); a witness is a list of toggles, so a replay is a list of pattern sets
    (FR-R03G2004-011).
  - R03-G20-03 (pass): `TimeLockLabyrinthCurriculum.load()` (TimeLockLabyrinthCurriculum.swift:706) with 100 entries
    (`LabyrinthCurriculumEntry` :524: `level` :540, `target` :542, `moves` :544, `contrast` :555); the scenes of this
    feature are compiled from them.

## Lessons applied up front

Taken from the executed scene-compiler gates R03-G16-04, R03-G17-04 and R03-G19-04 (pass; its Analyze amendments and
Reconcile amendments R1–R7) and from R03-G18-04 (in progress, the `LatticeLayout` lift and its forwarding):

- **Contract compile first.** Before any agent drafts, the lead compiles the contract's declarations (near-real or
  trivial bodies, the test-side fixture API and the probe's helpers) in a scratch copy outside the repository and
  counts its public declarations there; a signature that does not compile is corrected in the contract first, and the
  frozen name list is the compiled one.
- **README facts named exactly as the code names them.** The README row is written from the installed
  `LabyrinthPartKind` raw values (`ground`, `route`, `corridors`, `door`, `dial`, `path`, `sweep`, `traveler`,
  `sentinel`, `cursor`, `verdict`, proposal) and the installed suite names, copied, never paraphrased.
- **Piece and step counts named once, as the code builds them.** R03-G19-04 R1 corrected a piece count ("14" → 15)
  in five documents and R2 a step rule ("mesh differs" → "absent from one scene, or mesh or records differ"). Here
  the probe's piece list (§Model predictions, Pieces) and the step rule (FR-R03G2004-010: a part absent from one of
  the two scenes or whose mesh or records differ) are frozen in the contract before implement.
- **Still tests run only on the simulators.** The still suite lives in the iOS-only experience test target (as
  `PendulumTimeglassStillTests` in `PendulumTimeglass/ExperienceTests`); it never runs in `swift test` on the host,
  so it is never counted in a host run, a CI host group or a `ci-mirror`; its evidence is `stills-27` here and the iOS
  26.5 run of X-R03-G20.
- **CI group time planned.** `TimeLockLabyrinth` is in the `round03-host-tests` group c filter of
  `.github/workflows/ci.yml` (:316), whose last local mirror took 350.2 s (`R03-G20-03.ci-mirror-c`, exit 0,
  2026-12-26) of 540 s. Pendulum Timeglass's scene suites, the nearest pattern, pushed group c to 465.4 s
  (`R03-G19-04.ci-mirror-c`), past the 459 s move line, and Pendulum Timeglass moved to group e (`ci.yml` comment of
  R03-G19-04; `R03-G19-04.ci-mirror-e` 143.3 s with its core and scene suites); R03-G18-04 adds Wavefront Weaver's
  scene suites to group c. Clarify Q1 moves Time-Lock Labyrinth to group e from the start. The rule stands: the
  mirror is measured on the final tree before the scene suites are pushed; above 432 s (80 %) the record notes a
  warning; past 459 s (85 %) a game moves (dated comment, `-r2` mirrors), never a test shortened.
- **Shared walks are slow in the full suite.** R03-G19-04 R5: tests reading the shared sweeps took 3 … 11 times the
  plan's estimates (33 … 99 s, waiting on shared statics); `host-scene-r4` took 104.8 s. The plan budgets each scene
  run from that record, not from a probe alone, and nothing is asserted on time.
- **Run-check argument lists only.** Every run-check is `python3 scripts/migration_ledger.py run-check --gate
  R03-G20-04 --name <name> -- <argv>` with an argument list, relative paths, no `bash -c`, no pipe, no `<…>`
  placeholder left at implement; a "no copy left" check is `git grep --no-index -L`, one file per check; a "no RECORD
  left" check is a test suite (`TimeLockLabyrinthPinSetTests`); a stills folder is exported, never in an argv.
- **Reasons that cannot fire are listed.** Every refusal that valid input cannot reach is named with its argument in
  §Reasons that cannot fire and asserted by a named test (FR-R03G2004-012).
- **Predict from the committed code, not by hand.** Every count here comes from the shared builders' committed vertex
  and triangle formulas, transcribed in the model; a phase-1 probe re-measures every piece and the rules bound from the
  Swift builders before the compiler exists.
- **Pins and probes (RECORD rule).** Each pinned scene digest starts as "RECORD", which the digest test skips without
  failing while it prints `PROBE scene-digest <id> <hex>`; the value is written in only after two agreeing exit-0 host
  runs and must then hold bit for bit on the host and iOS 27.2, and on iOS 26.5 at X-R03-G20; a probe suite prints every
  promised field of FR-R03G2004-010 and a test counts its lines against the list; a sealed gate never holds "RECORD"
  (`pin-set`).
- **No wall-clock assertion; short tests.** Compile times are printed as probes; every test stays under 30 s on the
  host on its own; the replay test runs a named subset and the rest is bounded by arithmetic (§Replay strategy).
- **Fixtures are not shared across test targets.** The ten fixed levels of `TimeLockLabyrinthTestFixtures.swift`
  (:63–163) are internal to `TimeLockLabyrinthCoreTests`; the scene tests rebuild the ones they use
  (`r03-g20-fx-small`, `r03-g20-cx-swap`, `r03-g20-cx-after`, `r03-g20-locked`, `r03-g20-wide`) as literals and pin
  their fingerprints against R03-G20-01's (TimeLockLabyrinthLevelTests.swift:34, :35, :37, :40, :42).
- **API baseline with the source; install window; forwarding in the same commit.** The lift of clarification 6, its
  tests, its baseline line, Pendulum Timeglass's forwarding (the R03-G18-04 precedent: an adopter's private code is
  replaced by a call to the lift in the same commit) and Pendulum Timeglass's unchanged pins (`pt-unchanged`) are
  committed together. At `cf56bf6a7` `docs/api/visualcore-public-api.txt` held 6,552 lines (a one-line header and
  6,551 declarations; `dialMark` at :3810, `glyphShape` at :3826). The lift adds exactly four lines
  (`BeadShape`, `beads`, and `SpokeLayout` with `point`, plan O6); the totals are re-read at the install and the
  reviewed diff must be +4 / −0 (6,555
  declarations; no change on branch B). The lift is installed only while no other
  chain compiles `Packages/VisualCore` or `Packages/ExperiencesRound03` (`pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing) and neither package holds another gate's
  uncommitted change, checked again before each install.
- **Documented declarations, exact counts.** TimeLockLabyrinth holds 223 public declarations today, 0 undocumented
  (`python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth`, 2026-12-26). The
  plan's contract lists every new public declaration so the count after implement is predicted exactly and checked
  (`documented-decls`).

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation, starting from the recommended option. Every count was
computed by the independent model (§Model predictions), which first reproduces 16 facts pinned by the committed
Time-Lock Labyrinth tests (the catalog digest `1923e77f…`, ten fixture fingerprints, two readout hashes, three
judgement digests) and re-runs the R03-G20-03 decoder checks on all 100 entries. Facts of the shared code used below:

- `LatticeLayout.cellCentre(_:size:lift:)` (LatticeLayout.swift:17: (x − (s_x − 1) ÷ 2, lift + z, (s_y − 1) ÷ 2 − y))
  and `LatticeLayout.bed(size:margin:thickness:)` (:30; 24 vertices, 12 triangles), lifted by R03-G18-04.
- `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58): n outline points give 6 n vertices and 4 n − 4
  triangles. `Mesh.sphere` (MeshPlacement.swift:121): 4 g² + 1 vertices, 8 g² − 4 g triangles, g ≥ 2.
  `Mesh.capsule(from:to:radius:segments:)` (MeshPlacement.swift:144): 4 c² + 2 c + 2 vertices, 8 c² triangles.
  `Mesh.bevelledBox` (MeshShapes.swift:366) with a bevel below half its smallest side: 6 (2 b + 2)² − 4 vertices,
  12 (2 b + 1)² triangles; with radius 0 a plain box of 24 and 12. `Mesh.dialMark` (MeshPlacement+DialMark.swift:23)
  is that sphere when adjustable and that bevelled cube when fixed. `Mesh.band` (MeshPlacement.swift:77): with a hole
  5 (s + 1) vertices and 8 s triangles (s clamped to 3 … 256, so 4 gives a square frame).
  `Mesh.sectorRing(around:inner:outer:heights:share:firstSpoke:steps:)` (MeshPlacement+SectorRing.swift:26; spoke 0
  points to −z, spokes run clockwise from above): S sectors give 6 S (2 steps + 2) vertices and S (8 steps + 4)
  triangles. `MeshOutline.glyphShape(_:circumradius:)` (MeshOutline+HueGlyph.swift:40, R03-G19-04's lift): shape 0 a
  12-gon, 1 a triangle, 2 a square (from π/4), any other a diamond.
- `Mesh.merged` (CurveMeshes.swift:145), `Mesh.translated(by:)` (MeshPlacement.swift:25), `Mesh.validate`
  (MeshValidation.swift:192), `Mesh.digest` (MeshDigest.swift:11), `MeshBounds.sphere(enclosing:)`
  (MeshBounds.swift:41: the box centre and the largest distance to it), `SceneMeshBuild.closed`
  (SceneMeshBuild.swift:35), `SceneRowPlan.firstFitting` (SceneRowPlan.swift:28), `SphereFraming.authoredCamera`
  (SphereFraming.swift:76: yaw 0.6, pitch 0.35, 2.2 r, field of view π/3), `ProjectedCoverage.mask`
  (ProjectedCoverage.swift:48), `MeshCache` (MeshCache.swift:21; `mesh(for:build:)` :65, default 16 entries and 32
  MiB) and `PartMeshDrawing` (Packages/VisualCoreRendering, PartMeshDrawing.swift:44) are the shared scene steps of
  every earlier scene compiler. The "Temporal puzzles" budgets (BatchPlanner.swift:118–121; instances, draw calls,
  vertices) are tier 0: 4,096, 48, 196,608; tier 1: 2,457, 48, 117,964; tier 2: 1,433, 48, 68,812; tier 3: 819, 48,
  39,321.
- Pendulum Timeglass builds its motion echoes as one `Mesh.dialMark` per tick (a sphere where the bob moved, a plain
  box where it was held) merged (`echoesMesh`, PendulumTimeglassSceneCompiler.swift:306); R03-G19-04 clarify Q7
  deferred lifting that stack until this gate gives it a second contract.
- Curriculum facts (model): columns 4 … 9, rows 3 … 7; routes 4 … 16 cells; 1, 2, 3 and 4 gates in 20, 45, 25 and 10
  levels; 1, 2 and 3 sentinels in 44, 40 and 16 levels; loops 2 … 5; horizons 4 … 30; holds 0 … 3; 50 locked gates
  in 50 levels; starts judged `caught` 86 times (13 by swap) and `stranded` 14 times; every target `escaped`. The 100
  witnesses hold 362 toggles over 462 settings (start and every step).

- Q1: Where does everything sit? → A: A fixed layout for every level: the grid on the floor, the time stacked above it.
  - Cell c (column x = c mod C, row y = c ÷ C) sits at `LatticeLayout.cellCentre(GridPoint(x, y, 0), size:
    GridPoint(C, R, 1), lift:)`: world X = x − (C − 1) ÷ 2, Z = (R − 1) ÷ 2 − y (row 0 nearest the authored camera).
    The **present** is the floor: tiles, rails, doors and the bodies at the shown tick stand on the bed (y ≤ 1.22).
    The **timeline buffers** rise above it: tick t of the run sits at y_t = 1.60 + 0.25 t, so every body's whole run
    is a column of echoes over the cells it visits.
  - The bed is `LatticeLayout.bed(size: (C, R, 1), margin: 0.40, thickness: 0.10)`: X ±(C ÷ 2 + 0.40), Z ±(R ÷ 2 +
    0.40), y 0 … 0.10, so every shape lies over it in plan; the highest point is at most 1.70 + 0.25 H (9.20 in the
    curriculum, 31.70 at the rules' horizon 120).
  - **Rejected:** time receding along −z as in Pendulum Timeglass (the grid already uses both plan axes); only a flat
    trail on the floor (a sentinel shuttles over the same cells and a waiting traveler stays on one, so ticks would
    stack on one spot and share positions); a pitch of 0.5 (a 30-tick run 15 units tall over a 9 × 7 grid, the
    stills' camera then far from the doors).
- Q2: Which meshes make each part? → A: Eleven part kinds, in this order (each one closed world-space mesh):
  - **ground 0** (level only): the bed.
  - **route 0** (level only): per route cell a flat tile (`Mesh.flatPrism`, depth 0.04, y 0.10 … 0.14): the entry
    a diamond (`glyphShape(3, circumradius: 0.36)`), every other cell a square (`glyphShape(2, circumradius: 0.40)`,
    side about 0.57); around the exit tile a ring `Mesh.band(inner: 0.42, outer: 0.48, bottom: 0.10, top: 0.16)`.
  - **corridors 0** (level only): per sentinel j its rail, a flat prism (2 A + 0.60) × 0.12 along its axis centred on
    the pivot, depth 0.02 (y 0.10 … 0.12), and at the pivot a glyph-j badge (`glyphShape(j, circumradius: 0.20)`,
    depth 0.03, y 0.13 … 0.16): a 12-gon, a triangle, a square.
  - **door k** for k = 0 … g − 1 at the shown tick s, keyed by (row, k, open in slot s mod L): on the gate's cell,
    across the step into it (route[i − 1] → route[i]), two posts (bevelled boxes 0.12 × 0.78 × 0.12, bevel 0.02, at
    ±0.36 across, y 0.10 … 0.88), a lintel (0.84 × 0.10 × 0.12, bevel 0.02, y 0.90 … 1.00) and, only when the gate is
    closed in slot s mod L (the slot of the step from s to s + 1), a panel (0.56 × 0.68 × 0.06, bevel 0.02, y 0.16 …
    0.84) between the posts. An open door is the frame alone.
  - **dial k**, keyed by (row, k, the gate's normalized pattern): the timeline buffer of the gate's loop, lying on its
    lintel: `Mesh.sectorRing` of L sectors around (cell, 1.02) (inner 0.22, outer 0.40, share 0.8, first spoke 0), a
    sector 0.18 tall where the gate is open in that slot and 0.06 where it is closed, and in its middle a hub
    `Mesh.dialMark` at (cell, 1.12) with `adjustable` = free (a sphere of radius 0.10 for a free gate, a cube of edge
    0.16 and bevel 0.03 for a locked one).
  - **path 0**, keyed by (row, the normalized patterns): the traveler's ghost trail, one echo per tick t = 0 … H at
    (cell of route[i_t], y_t): through the lift of Q6, a sphere of radius 0.10 when the traveler moved into tick t
    (and at tick 0), a plain box of edge 0.16 (bevel 0) when it waited during the step into t
    (`LabyrinthTick.waited`, the step that read slot (t − 1) mod L).
  - **sweep j** (level only: a sentinel's run never depends on the patterns): one flat glyph-j prism per tick
    (`glyphShape(j, circumradius: 0.12)`, depth 0.05) at (its cell at tick t, y_t).
  - **traveler 0** at the shown tick, keyed by (row, i_s): the light traveler, a sphere of radius 0.24 at (cell, 0.40).
  - **sentinel j** at the shown tick, keyed by (row, j, offset at s): a bevelled cube of edge 0.40 (bevel 0.06) at
    (cell, 0.36) and on it a glyph-j tag (`glyphShape(j, circumradius: 0.14)`, depth 0.03, y 0.57 … 0.60).
  - **cursor 0** at the shown tick: a capsule of radius 0.03 along the front edge at y_s (X ±(C ÷ 2 + 0.30), Z
    R ÷ 2 + 0.30), and per dial a pointer sphere of radius 0.05 at (door X + 0.50 sin θ, 1.10, door Z − 0.50 cos θ),
    θ = 2π (s mod L) ÷ L, the slot of the step from s to s + 1.
  - **verdict 0** from `physicalJudge` (only when escaped or caught): `escaped(a)`, one ring `Mesh.band(inner: 0.16,
    outer: 0.21, bottom: −0.03, top: 0.03)` around each path echo on the exit at ticks a … a + hold; `caught(t, j)`,
    one square frame (the same band with 4 segments) at the contact: on the shared cell at y_t, or for a swap halfway
    between the two cells at 1.60 + 0.25 (t − 0.5).
  - Shapes merged into one part never share a position (model gaps: echoes of one body 0.05 at least (0.25 − 0.10 −
    0.10); sweep prisms 0.20; route tiles 0.43; the exit ring 0.02 outside its tile; door panel 0.02 inside the
    posts, lintel 0.02 above them; dial hub at least 0.10 inside the ring; badge and tag 0.01 above rail and cube;
    escape rings 0.19 apart; cursor pointers 1 apart (one θ for every dial) and at least 0.42 below the capsule).
    Shapes of different parts may interpenetrate (a traveler in a doorway, a sweep echo and a path echo in one cell at
    a contact, the door frame under the dial); closure is the combinatorial check of FR-R03G2004-009 on welded
    positions.
  - **Rejected:** colour alone for a sentinel's identity, free or locked, open or closed, moved or waited, escaped or
    caught (shape tells them: glyph, sphere or cube hub, panel or no panel, sphere or box echo, rings or square
    frame); the door state read from slot (s − 1) mod L (it would show the step that led to s, not the one the
    cursor points at); escape rings from the first arrival on the exit (counterexample 3); a held flag read from slot
    t mod L (counterexample 1); one dial row in front of the grid (six gates have no six colour-free glyphs; a dial on
    its own door needs none).
- Q3: What is the timeline, and why is it bounded? → A: The whole run of the patterns, ticks 0 … H, read from the
  rules once per snapshot (`TimeLockLabyrinthRun.readout`).
  - A sentinel's run depends on the level only, so the sweeps are level-only parts; the traveler's run depends on
    every gate's pattern (a toggle of any gate can move every later echo), so the path is keyed by the whole normalized
    patterns (at most 6 · 8 = 48 bits); a toggle of gate k rebuilds dial k, the path when its record changes, door k
    when its shown slot changes, the traveler when its index at s changes, and the verdict (model: over the 362 witness
    steps at the horizon tick dial k changes 362 times, the path 285, the verdict 244, the traveler 122, door k 109,
    nothing else).
  - Bounded by the rules: at most 121 echoes per stack (horizon 120), 4 stacks (1 path, 3 sweeps), 6 doors and dials
    of at most 8 sectors, 7 escape rings (hold 6).
  - **Rejected:** echoes as tubes through the space-time path (a waiting traveler makes a vertical run, a shuttle a
    zig-zag with corners every A ticks; a closed tube cannot follow an open run); only the echoes up to the shown tick
    (the whole run is the puzzle's state; the cursor shows the present).
- Q4: What detail does each tier use, and does every scene fit? → A:
  - **Detail rows** (bevel segments, sphere segments, capsule segments, ring segments, sector arc steps, echo sphere
    segments; Pendulum Timeglass's table values): tier 0: 3, 6, 3, 24, 6, 3; tier 1: 2, 5, 3, 18, 4, 3; tier 2: 2,
    4, 2, 12, 3, 2; tier 3: 1, 3, 2, 8, 2, 2. The bed, the tiles, the rails, the glyph prisms, the echo boxes and the
    square frame are never reduced.
  - **Measured on the model:** the largest curriculum scene is tl-087 at its target (tick 27, 21 parts; 15,438
    vertices at row 0, 7,748 at row 3); the rules bound (12 × 12, route 32, 6 gates closed at the shown slot with 5
    locked, loop 8, 3 sentinels, horizon 120 with every echo the larger shape, hold 6; 25 parts) is 37,003 vertices
    at row 0 and 23,000 at row 3. Both are below tier 3's 39,321, so no legal scene steps down; the step-down exists
    for safety and is tested with a reduced budget.
- Q5: What exactly is recorded, and what is the digest? → A: Per part (integers only): ground `<C>,<R>,<H>`; route the
  route cells joined by ","; corridors per sentinel `<pivot>,<axis>,<A>` joined by ";"; door k `<route index>,<cell>,
  <1 open | 0 closed at slot s mod L>` then `l` when locked; dial k the normalized pattern's slot values then `l` when
  locked; path the route indices of ticks 0 … H joined by ",", then "|", then the waited flags of ticks 1 … H; sweep j
  its cells of ticks 0 … H joined by ","; traveler `<i_s>,<cell>` then `e` on the exit; sentinel j `<offset>,<cell>`;
  cursor `<s>,<s mod L>`; verdict `escaped:<a>+<hold>` or `caught:<t>:<j>@<cell>`, for a swap
  `caught:<t>:<j>s@<traveler cell>,<sentinel cell>` (the cells at t); then `readout
  <TimeLockLabyrinthRun.readoutHash(level, patterns)>` and the judgement text `judge(level,
  patterns).canonicalText`.
  - The digest is SHA-256 (`StableHash.sha256Hex`) over "tl-scene 1\n<tier> <detail row>\n", per part
    "<kind> <index> <mesh digest> <records>\n", "readout <hex>\n" and "judgement <text>\n". The model predicts each
    scene's records text exactly (its "records digest" omits the header and the mesh digests); the mesh digests are
    pinned by the RECORD rule.
  - **Rejected:** digesting world coordinates (the mesh digests hold them); omitting the readout hash (it ties the
    picture to the committed rule digest of R03-G20-01).
- Q6: Is anything lifted into VisualCore? → A: One piece: the bead stack of the motion echoes (R03-G19-04 clarify Q7).
  - Both temporal games build a ghost trail as one `Mesh.dialMark` per tick, a sphere or a plain box by a per-tick
    flag, merged. The shared builder is `Mesh.beads(at: [Vec3], shapes: [BeadShape]) throws(MeshError) -> Mesh` in
    `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift`, with `BeadShape` `.sphere(radius:
    segments:)`, `.cube(edge:bevel:segments:)` and `.badge(outline:depth:)`: one bead per centre, merged in index
    order, bit-equal to the same dial marks merged; refused with `.invalidInput` before any shape for no centre, a
    count mismatch or a non-finite centre (contracts/beads.md, the same contract as R03-G21-04's). Both echo loops of
    Pendulum Timeglass forward to it: `echoesMesh` (centres (X(x_k(t)), 0.30, z_t), a cube when t > 0 and
    held[t − 1], else a sphere) and the rules-bound loop, bit for bit, so its pinned scene digests hold
    (`pt-unchanged`). Time-Lock Labyrinth's path calls it with a cube where tick t `waited`, else a sphere. (Amended
    at checklist, 2026-12-26: this session first proposed the name `Mesh.echoStack` and one forwarded loop.)
  - Reused unchanged: `LatticeLayout.cellCentre`, `LatticeLayout.bed`, `Mesh.flatPrism`, `MeshOutline.glyphShape`,
    `Mesh.sectorRing`, `Mesh.dialMark`, `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.capsule`, `Mesh.band`,
    `Mesh.translated(by:)`, `Mesh.merged`, `MeshCache`, `SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`,
    `ProjectedCoverage`, `PartMeshDrawing`. Not used: `Mesh.tube` (Q3), `Mesh.extrusion` (every tag lies flat, so
    `flatPrism` serves). Not lifted: the sweep (one flat prism per tick of one outline; a third temporal game that
    needs it lifts it), the door (one game's shape).
- Not applicable here: camera and gesture timing (R03-G20-06), the door pulse, ghost translucency, trails, reversible
  deformation and interpolation between ticks (R03-G20-05), versioned persistence (R03-G20-08), the level catalog
  (R03-G20-03, stored). D3 resource caps: the tier budgets above; device measurement waits for ImplementationLock-100.

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation with the recommended option of each
specify open point (1 … 3) and one reconciling question; rejected alternatives recorded.

- Q1 (clarify Q1): Which CI host group runs the scene suites? → A: `TimeLockLabyrinth` moves from group c to group e
  with its scene suites, next to `PendulumTimeglass` (group e at 143.3 s; group c at 350.2 s before Wavefront Weaver's
  scene suites, and Pendulum Timeglass's scene suites alone pushed it to 465.4 s); measured by `ci-mirror-e` and
  `ci-mirror-c-r2` on the final tree; past 459 s in group e, a new group at the next free letter (f is Color
  Vaults' in R03-G16-06). Rejected: stay in group c and measure first
  (it would very likely cross 459 s and cost one more push and mirror).
- Q2 (clarify Q2): Which tick do stills, sweeps and records use for a stranded run? → A: the horizon (the last tick,
  where the stranding is decided); an escaped run uses the arrival tick a, a caught run the contact tick. Rejected: tick
  0 (shows no consequence of the patterns); the traveler's last wait (undefined when it never waits).
- Q3 (clarify Q3): Are the sentinel sweeps glyph prisms? → A: yes, one flat glyph-j prism per tick (identity by shape
  in the stack, never by colour), accepting that sweep 0's twelve-gons make the largest part (8,712 vertices under the
  rules, 2,232 in the curriculum's 30-tick horizon); the rules bound stays below tier 3's budget. Rejected: spheres (the
  traveler's trail would look the same); a triangle for every sentinel (identity lost).
- Q4 (lead, reconciling R03-G21-04 clarify Q1): Who lifts the shared bead stack? → A: whichever of R03-G20-04 and
  R03-G21-04 reaches implement first. Either way the builder is `Mesh.beads(at:shapes:)` with `BeadShape` (all three
  shapes, the badge included; clarification 6), one contract in both gates. Branch A: this gate is first and lifts it,
  with both Pendulum Timeglass loops forwarding bit for bit (`pt-unchanged`, its pins equal), and Phase Garden adopts
  it. Branch B: R03-G21-04 is first and this gate adopts it. Rejected: two lifts of one builder (rule 13); a Time-Lock
  Labyrinth copy. (Amended at checklist, 2026-12-26, by the plan's O1 and O3 rulings: the first answer named
  `Mesh.echoStack` without the badge and forwarded `echoesMesh` only.)

## Product meaning

The player looks down on a small labyrinth of stepping stones. A light traveler walks the route from the diamond
entry to the ringed exit, one stone per tick; clockwork doors stand on some stones, each with a dial on its lintel: a
ring of loop slots, tall where the door is open. Sentinels slide on straight rails, each marked by its glyph (circle,
triangle, square). Above the floor the whole run rises as ghost echoes, one layer per tick: the traveler's trail is a
column of beads (a ball where it moved, a block where a closed door made it wait), and each sentinel's sweep is a
column of its glyph, so the player sees where every body will be at every tick. A rail marks the shown tick in the
stack, pointers on the dials show the slot that tick reads, closed doors carry their panel, rings gather the trail on
the exit for the ticks of the escape, and a square frame marks the first touch of the traveler and a sentinel. This
feature turns the game's exact truth (level, patterns, tick) into the meshes that show it and records every position,
wait, slot and verdict, so what the player sees always matches what the judge decides. The meshes are made in code
from the level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well formed, and are
the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every pattern set becomes a scene (Priority: P1)

For any curriculum level, any pattern set of its board and any tick of its run, the compiler produces one scene: the
bed, the route, the corridors, one door and one dial per gate, the traveler's path, one sweep per sentinel, the
traveler, the sentinels, the cursor, and the verdict when the run escapes or is caught.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target patterns at the focus tick on every
tier and at every tick 0 … H on tier 3, and check the part kinds and counts, the doors, dials, path, sweeps, bodies,
cursor and verdict against the run and the judgement.

**Acceptance Scenarios**:

1. **Given** a level of g gates and n sentinels and a pattern set, **When** it is compiled at tick s, **Then** the
   scene holds ground, route, corridors, g doors, g dials, the path, n sweeps, the traveler, n sentinels in index
   order, the cursor and the verdict when `physicalJudge` is escaped or caught, each tagged with its kind and index,
   in that order (10 … 21 parts over the curriculum, 25 at most).
2. **Given** a pattern set, **When** compiled, **Then** every path echo stands on the run's cell of its tick and is a
   box exactly when the traveler waited during the step into that tick, every sweep echo stands on its sentinel's cell
   of its tick, every dial sector is tall exactly where the gate is open, every door has its panel exactly when the
   gate is closed in slot s mod L, and every body stands on its cell of tick s.
3. **Given** one toggle of gate k, **When** the scene is compiled again at the same tick, **Then** only door k, dial
   k, the path, the traveler, the verdict and the records may differ; the ground, route, corridors, sweeps, sentinels,
   cursor and every other door and dial are equal (model: over the 362 witness steps at the horizon tick, dial k
   changes 362 times, the path 285, the verdict 244, the traveler 122, door k 109, nothing else).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level, both pattern sets and tier 0 … 3, the batch plan stays within the
"Temporal puzzles" budget of that tier, and the vertex count falls strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 48 draw calls, 4,096 instances; tier 3: 39,321, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, echoes, sectors, panels, glyphs, rings and frames, in the same places.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, an echo, a sector, a panel, a glyph or a ring.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed, manifold and
consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid
   (no problem, 0 boundary edges), so every welded edge has exactly two triangles (edges = 3 × triangles ÷ 2).
2. **Given** waits before a door (tl-001's target), a swap contact (tl-063's start), the longest run (the fixture
   `r03-g20-wide`: 12 × 12, route 32, 6 gates, loop 8, 3 sentinels, horizon 120) and the largest curriculum scene
   (tl-087's target), **When** compiled, **Then** each part is closed and its vertex and triangle counts equal the
   model's.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, patterns, tick, tier); its digest is the same on the host and both
simulators, and compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 (iOS 26.5 at
X-R03-G20, owner's faster-gates rule); the play state's fingerprint is unchanged after compiling and drawing; every
recorded position, wait, slot, verdict and the judgement equal the rules'.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a pattern set, **When** compiled, **Then** the path record equals `TimeLockLabyrinthRun.readout`'s route
   indices and wait flags, each sweep its sentinel's cells, each dial the gate's normalized pattern, each door its
   value in slot s mod L, the readout line `readoutHash`, the verdict `physicalJudge`, and the judgement text
   `judge(level, patterns).canonicalText` (`impossible` on a certified-impossible level, whose other records stay
   physical).

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on the iOS 27.2 simulator (iOS 26.5 at X-R03-G20), and
the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames captured from the GL renderer.

**Independent Test**: draw 5 curriculum levels (the first of each band: tl-001, tl-021, tl-041, tl-061, tl-081) at
their target patterns and escape ticks, tier 0, off screen at a fixed size; save each frame as a PNG with its
SHA-256; check coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- One gate and one sentinel (20 levels with one gate, 44 with one sentinel): tl-010's start (4 × 4, route 4, horizon
  4, caught:3:0) is the curriculum's least scene, 11 parts and 2,934 vertices at row 0.
- A traveler waiting before a closed door (tl-001's target `010`): echoes 3 and 4 are boxes on cell 2, the trail then
  steps onto the exit; the verdict is `escaped:5+1` (counterexample 1).
- A traveler on the exit: it stays (`waited` false once there), so its echoes stack straight up over the exit ring.
- A locked gate (50 levels): its dial hub is a cube, its pattern never changes, and a toggle never names it.
- A contact by swap (tl-063's start `0001|0100|0001`: the traveler 13 → 12 while sentinel 1 goes 12 → 13 between
  ticks 4 and 5; 13 of the 100 starts are caught by a swap, 42 of the 296 caught witness settings): no shared cell;
  the square frame stands halfway, on the edge between cells 12 and 13 at y 2.725 (counterexample 2).
- A contact during the hold (tl-001's start `111`: on the exit at tick 3, caught there at tick 4 with hold 1; 77 of
  the 296 caught witness settings): a square frame, no escape rings (counterexample 3).
- A contact after the hold (the fixture `r03-g20-cx-after` at `001`, escaped:7, the sentinel on the exit after the
  hold; no curriculum target has one, since each target's horizon is its arrival plus its hold): escape rings at ticks
  7 … 9, no frame; the later contact (tick 10, both on the exit cell 17) shows
  only as two echoes in one cell.
- A `certifiedImpossible` level (`r03-g20-cx-swap`, `r03-g20-cx-hold`, not in the curriculum): the scene compiles;
  the judgement record is `impossible` and every other record stays physical (cx-swap's verdict `caught:3:0s@3,2`).
- The longest run (`r03-g20-wide` start at the horizon, tick 120): 24 parts, 32,879 vertices at row 0 and 22,289 at
  row 3, stranded.
- A tick past the judgement: the run continues (the readout is always the whole run), so the sentinels keep sweeping
  and the stack keeps its height.
- A pattern set that is not a board (`TimeLockLabyrinthPuzzle.isBoard` false: a gate count other than the level's, a
  list not exactly `loop` values of 0 or 1, a locked gate's list changed) or a tick outside 0 … H: refused
  (FR-R03G2004-012).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame; the
  CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2004-001**: The compiler MUST be a pure function of (level, patterns, tick, tier) returning a scene
  snapshot: the parts in order (ground, route, corridors, doors and dials each in gate order, path, sweeps in sentinel
  order, traveler, sentinels in sentinel order, cursor, verdict when present), each with kind, index, mesh and colour
  role, plus the records, the readout line, the judgement text, the tick, the tier, the detail row used, the vertex
  and draw-call counts, the bounding sphere and a digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G2004-002**: World positions MUST follow one fixed layout for every level (clarification 1): every cell at
  `LatticeLayout.cellCentre`, tick t at y 1.60 + 0.25 t, the present on the floor; the bed (`LatticeLayout.bed`,
  margin 0.40) MUST hold every scene's plan extent.
- **FR-R03G2004-003**: The ground, route, corridors and sweeps MUST be closed parts whose meshes depend on the level and
  detail row only: one bed, one tile per route cell (a diamond entry, an exit ring), one rail and glyph badge per
  sentinel, one glyph prism per sentinel per tick at its cell.
- **FR-R03G2004-004**: Each gate MUST have one closed door part at the shown tick (posts and lintel, and the panel
  exactly when the gate is closed in slot s mod L) and one closed dial part: L sectors, tall exactly in the slots of
  the normalized patterns where it is open, with a sphere hub when free and a cube hub when locked.
- **FR-R03G2004-005**: The traveler MUST have one closed path part with one echo per tick 0 … H on the run's cell, a
  sphere when it moved into that tick (and at tick 0) and a box when it waited during the step into it
  (`LabyrinthTick.waited`, slot (t − 1) mod L), built by the shared `Mesh.beads` and never told apart by colour
  alone.
- **FR-R03G2004-006**: The traveler and each sentinel MUST have one closed part at the shown tick on their cell: a
  sphere for the traveler, a bevelled cube with its glyph tag for a sentinel.
- **FR-R03G2004-007**: The cursor MUST mark the shown tick across the stack and the slot (tick mod L) on every dial;
  the verdict MUST follow `physicalJudge` only: rings on the path echoes on the exit at the escape ticks a … a + hold,
  or one square frame at the first contact (halfway for a swap), and no part for `stranded`. The records MUST state
  every route index, cell, wait flag, slot value, locked flag, exit flag, the verdict, the readout hash and the
  judgement text (clarification 5).
- **FR-R03G2004-008**: Each tier 0 … 3 MUST have a detail row (bevel, sphere, capsule, ring, sector-arc and echo
  segments) and the scene MUST fit that tier's "Temporal puzzles" budget as planned by the shared batch planner. When
  it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if the last
  row does not fit. Parts and shapes are never dropped.
- **FR-R03G2004-009**: Every part MUST pass the shared mesh validation with closure required (no boundary edge,
  non-manifold edge, inconsistent winding or inverted faces), and its vertex and triangle counts MUST equal the shared
  builders' formulas for its shapes.
- **FR-R03G2004-010**: Meshes that depend only on the level and detail row (ground, route, corridors, sweeps) MUST be
  built once per row and reused; a door MUST be built once per (row, gate, open bit), a dial once per (row, gate,
  pattern), the path once per (row, normalized patterns), the traveler once per (row, route index) and a sentinel once
  per (row, sentinel, offset) through the shared `MeshCache`, so a toggle rebuilds at most door k, dial k, the path
  and the traveler, and a new tick only the doors, traveler and sentinels whose key changed; the cursor and the
  verdict are built per snapshot. A step's changed parts are those absent from one of the two scenes or whose mesh or
  records differ. A probe suite MUST print every promised field: per level and pattern set the parts, vertices and
  triangles per row, the records digest and the judgement; the pieces table and the rules bound per row; the five
  still scenes' part counts; the counterexample counts; the cache keys over every witness; the step-check counts.
- **FR-R03G2004-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, the readout line and a closing judgement line, and MUST be equal on
  the host, iOS 27.2 and iOS 26.5 (the iOS 26.5 proof is a run of X-R03-G20). A replay (a witness's toggles) MUST give
  one scene per pattern set, equal on a second compile. Compiling or drawing a scene MUST NOT change the play state. GPU
  copies MUST belong to the GL context that made them, MUST be released on a memory warning or context loss and rebuilt
  from the CPU scene, and a failure MUST be reported with its reason with nothing partial drawn, through the shared
  `PartMeshDrawing`; the stills' coverage reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G2004-012**: Invalid inputs MUST be refused with a typed error carrying the reason code `r3-g20.scene`, in
  the order "tier" (outside 0 … 3), "tick" (outside 0 … H), then `isBoard`'s checks in its order: "gates" (a gate
  count other than the level's), "gate <k>" (a list not exactly `loop` values of 0 or 1), "locked <k>" (a locked
  gate's list differs from its stored pattern); nothing is built before the checks pass. Every reason that cannot fire
  on valid input (§Reasons that cannot fire) MUST be asserted by a test with its argument.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `TimeLockLabyrinthLevel` | valid: 2 … 12 columns and rows, a route of 2 … 32 distinct neighbouring cells, 1 … 6 gates on route indices 1 … last, loop 2 … 8, at most g − 1 locked, 1 … 3 sentinels on disjoint in-grid corridors (amplitude 1 … 4), hold 0 … 6, horizon 1 … 120, budget 1 … 40, no start contact, start not escaped |
| `patterns` | `LabyrinthPatterns` | a board of the level (`TimeLockLabyrinthPuzzle.isBoard`) |
| `tick` | `Int` | 0 … horizon (stills and sweeps use the focus tick: the escape or contact tick, else the horizon) |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: every record is read from the run, the readout and the judgement; no float decides a position,
  a wait, a contact or a verdict. Geometry is placed from those integers.
- Deterministic IEEE 754 arithmetic in the shared builders; the same inputs give bit-equal meshes and digests on the
  host and both simulator runtimes.
- Bounded work: at most 25 parts and 37,003 vertices per scene at row 0 (rules bound); at most 121 echoes per stack, 4
  stacks, 6 doors and dials of at most 8 sectors; a toggle rebuilds at most four cached parts (door k, dial k, the
  path, the traveler); one `MeshCache` of 256 entries (and the default 32 MiB) holds every key of a witness replay on
  all four rows (at most 45 keys per row, 180 entries).
- No pseudorandom generator and no hash-seed dependence: no record, digest or part order depends on `Dictionary` or
  `Set` iteration (the level-only builds per row and `MeshCache` are looked up by key only, and `MeshCache` evicts the
  least recently used entry by its own counter) or on the completion order of the tests' parallel sweeps (each result
  is stored at its index).
- Manifold rules: every part watertight (0 boundary edges after the validation's weld), every edge shared by exactly
  two consistently wound triangles, outward faces; shapes of one part never share a position.
- GL context ownership: the compiler holds no GL object; `PartMeshDrawing` owns the GPU copies of one context
  generation, released on memory warning, teardown or context loss and rebuilt from the CPU snapshot.
- No new GLSL, no asset, no font, no third-party code, no network, purchase, tracking or advertising code.

### Key Entities

- **Scene part**: kind (ground, route, corridors, door, dial, path, sweep, traveler, sentinel, cursor, verdict), index,
  mesh, colour role, records.
- **Scene snapshot**: the parts in order, the records, the readout line, the judgement text, the tick, the tier, the
  detail row, the vertex and draw-call counts, the bounding sphere and the digest.
- **Detail table**: per tier the bevel, sphere, capsule, ring, sector-arc and echo segments (clarification 4).
- **Timeline stack**: the path (the traveler's route indices and wait flags of ticks 0 … H) and the sweeps (each
  sentinel's cells of ticks 0 … H) (clarification 3).
- **Bead stack** (`Mesh.beads`, shared): the merged per-tick sphere or box beads, as in Pendulum Timeglass's echoes.
- **Level mesh cache**: the level-only parts per detail row and a `MeshCache` of door, dial, path, traveler and
  sentinel parts keyed by (row, kind, index, value).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2004-001**: 100 % of the 100 curriculum levels compile at their start and target patterns at the focus tick
  on tiers 0 … 3 (800 scenes) with the model's part kinds, vertex counts and triangle counts (row 0 total 1,490,489
  vertices; largest tl-087 target 15,438; least tl-010 start 2,934), and at every tick 0 … H of both pattern sets on
  tier 3 (2,930 scenes, largest 7,761).
- **SC-R03G2004-002**: 100 % of those scenes fit their tier's budget with no step-down, and for every scene each row
  has strictly fewer vertices than the row before.
- **SC-R03G2004-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G2004-004**: 100 % of recorded route indices, cells, wait flags, slot values, verdicts, readout lines and
  judgements equal the rules at the start and target patterns of all 100 levels (the model's records digests;
  `5cf6284c…` over the 200 records texts in catalog order, start before target, at the focus tick).
- **SC-R03G2004-005**: 5 pinned scene digests (tl-001, tl-021, tl-041, tl-061, tl-081 at their target patterns and
  escape ticks, tier 0) are equal on 2 of 2 platforms of this gate (host, iOS 27.2), and iOS 26.5 reproduces them at
  X-R03-G20; replaying the witnesses of the five
  still levels and the three-toggle path to `r03-g20-fx-small`'s solution at tier 3 gives one scene digest per pattern
  set, equal on a second compile; the step check covers all 362 witness steps, and the cache over the 100 witnesses
  meets 2,151 keys per row (the other 95 witnesses' scenes are bounded by arithmetic, §Replay strategy).
- **SC-R03G2004-006**: 5 stills drawn off screen through the GL path on iOS 27.2 (5 more on iOS 26.5 at X-R03-G20) meet
  the coverage bounds (≥ 95 % covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G2004-007**: At least 5 invalid inputs are refused with `r3-g20.scene` (one per reason of
  FR-R03G2004-012); 0 changes to the play fingerprint; the 3 counterexamples below are each caught as stated; the
  lift leaves Pendulum Timeglass's pinned scene digests unchanged.
- **SC-R03G2004-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted; the tick compares the printed value with 50 ms and records a finding above it);
  the host suites pass in their CI group within its limit and the simulator suites on iOS 27.2; device timing waits for
  the device campaign.

## Model predictions

An independent Python model was written on 2026-12-26 (the specify draft's copy, to be kept by the lead in
`.autonomy/private/lead-scripts/g2004`). `tlrules.py` writes the R03-G20-01 rules again from the run's rule text (its
own traveler walk with a `t % loop` slot, its own shuttle stepping, contact scan, readout hash, reachable digest and
catalog digest) and reads the committed resource itself (`TimeLockLabyrinthCurriculum.json`, file SHA-256
`59820218e6bd84a6643baaf7c0f56afabb0ce1d260afcc456ccfcf9e20c92d9c`); `tlfixtures.py` transcribes the ten fixed
levels as data and the values the committed tests pin; `tlscene.py` holds the proposed layout, parts and records and
the shared builders' counts. No repository Swift is imported. Integers only are hashed. Prediction digest of the
whole model output (`python3 -I .autonomy/private/lead-scripts/g2004/run_all.py`, run from the repository root):
`60725005a7ea971eacb5666ba2db6aeae6a3b76816d5a356cc8a2d3497453947` (two runs agree).

**Reproduced first** (16 of 16; the model stops if one differs): the ten fixture fingerprints
(TimeLockLabyrinthLevelTests.swift:34–43); the readout hashes of fx-small's start and solution and the judgement
digests of fx-small (4,096 pattern sets), cx-swap (4) and cx-after (8) (TimeLockLabyrinthRunTests.swift:39–56); the
catalog digest `1923e77f…` (recomputed from the 100 level fingerprints, move counts and target lines, equal to the
stored and the pinned value, TimeLockLabyrinthCurriculumTests.swift:77). Then the decoder checks on all 100 entries
(ids and positions, no start escaped, every target escaping, every witness legal and reaching its target within the
budget, the rows exactly the differing toggles, every contrast's stored reason, no certified-impossible entry) and
100 distinct fingerprints. Not reproduced: the R03-G20-02 replay digest and the play chain, which hash play-state
fingerprints the model does not implement.

**Pieces** (vertices / triangles; flat prisms are never reduced: square or diamond 24 / 12, triangle 18 / 8, 12-gon
72 / 44; the plain echo box 24 / 12; the square frame 25 / 32):

| Row | Bevelled box (post, lintel, panel, locked hub, sentinel) | Traveler sphere | Capsule (cursor) | Ring (exit, escape) | Dial, L = 3 | Dial, L = 8 | Echo sphere (path, free hub, pointer) |
|---|---|---|---|---|---|---|---|
| 0 | 380 / 588 | 145 / 264 | 44 / 72 | 125 / 192 | 252 / 156 | 672 / 416 | 37 / 60 |
| 1 | 212 / 300 | 101 / 180 | 44 / 72 | 95 / 144 | 180 / 108 | 480 / 288 | 37 / 60 |
| 2 | 212 / 300 | 65 / 112 | 22 / 32 | 65 / 96 | 144 / 84 | 384 / 224 | 17 / 24 |
| 3 | 92 / 108 | 37 / 60 | 22 / 32 | 45 / 64 | 108 / 60 | 288 / 160 | 17 / 24 |

**Scenes** (vertices / triangles per row; edges = 3 T ÷ 2):

| Scene | Tick | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|---|
| tl-001 target (still) | 5 | g, r, c, d0, l0, p, w0, t, s0, u, v (11) | 3,815 / 4,920 | 2,769 / 3,204 | 2,445 / 2,676 | 1,721 / 1,544 | escaped:5 |
| tl-021 target (still) | 9 | g, r, c, d0–d1, l0–l1, p, w0, t, s0, u, v (13) | 5,542 / 7,068 | 3,950 / 4,488 | 3,540 / 3,840 | 2,440 / 2,140 | escaped:9 |
| tl-041 target (still) | 11 | g, r, c, d0–d1, l0–l1, p, w0, t, s0, u, v (13) | 6,005 / 7,536 | 4,383 / 4,908 | 3,903 / 4,140 | 2,783 / 2,408 | escaped:11 |
| tl-061 target (still) | 15 | g, r, c, d0–d2, l0–l2, p, w0–w1, t, s0–s1, u, v (17) | 10,104 / 12,800 | 7,204 / 8,060 | 6,538 / 7,004 | 4,522 / 3,872 | escaped:15 |
| tl-081 target (still) | 24 | g, r, c, d0–d2, l0–l2, p, w0–w2, t, s0–s2, u, v (19) | 11,907 / 13,604 | 9,103 / 9,104 | 8,301 / 7,844 | 6,369 / 4,880 | escaped:24 |
| tl-087 target (largest) | 27 | 21 | 15,438 / 17,912 | 11,404 / 11,508 | 10,516 / 10,208 | 7,748 / 5,996 | escaped:27 |
| tl-010 start (least) | 3 | 11 | 2,934 / 3,816 | 2,140 / 2,500 | 1,888 / 2,076 | 1,336 / 1,208 | caught:3:0 |
| rules bound | — | 25 parts | 37,003 / 39,168 | 30,191 / 28,716 | 27,604 / 21,780 | 23,000 / 14,944 | — |

Kinds: g ground, r route, c corridors, d<k> door k, l<k> dial k, p path, w<j> sweep j, t traveler, s<j> sentinel j, u
cursor, v verdict. The rules bound is the scene of every part at its largest vertex count under the rules; its
largest part is sweep 0, 8,712 vertices at every row (121 twelve-gon prisms). Its triangle column gives that scene's
triangles, not a triangle maximum: at rows 2 and 3 a sphere echo has fewer vertices (17) but more triangles (24) than
a box (24 / 12). No tier budget counts triangles, and the memory bound is row 0's.

| Fixture scene | Tick | Parts | Row 0 | Row 3 | Records digest | Judgement |
|---|---|---|---|---|---|---|
| `r03-g20-fx-small` start | 17 | 16 | 9,397 / 11,192 | 4,439 / 3,464 | `ae69e735…` | `stranded` |
| `r03-g20-fx-small` solution | 15 | 17 | 9,522 / 11,660 | 4,412 / 3,668 | `7ee528a0…` | `escaped:15` |
| `r03-g20-cx-swap` start | 3 | 11 | 4,021 / 4,772 | 2,155 / 1,720 | `820271f9…` | `impossible` |
| `r03-g20-cx-after` `001` | 7 | 11 | 4,424 / 5,552 | 2,170 / 1,904 | `49f85451…` | `escaped:7` |
| `r03-g20-wide` start (longest run) | 120 | 24 | 32,879 / 29,520 | 22,289 / 14,112 | `20e2859f…` | `stranded` |

- Proposed records text of fx-small's solution `0001|1000|0010` at tick 15 (the scene digest text without its header
  and mesh digests; its SHA-256 is the records digest
  `7ee528a0d225946e2fc8bac531f1466304520dc9bedbd9c937ec18810ff10a5a`; the readout line is the committed pin of
  TimeLockLabyrinthRunTests.swift:44):

  ```text
  ground 0 6,6,17
  route 0 6,7,8,9,10,16,22,28,29
  corridors 0 15,1,2;23,1,1
  door 0 1,7,1
  door 1 3,9,0
  door 2 4,10,0
  dial 0 0001
  dial 1 1000
  dial 2 0010
  path 0 0,0,0,0,1,2,2,2,2,3,3,4,5,6,7,8,8,8|11100111010000000
  sweep 0 9,15,21,27,21,15,9,3,9,15,21,27,21,15,9,3,9,15
  sweep 1 17,23,29,23,17,23,29,23,17,23,29,23,17,23,29,23,17,23
  traveler 0 8,29e
  sentinel 0 -2,3
  sentinel 1 0,23
  cursor 0 15,3
  verdict 0 escaped:15+2
  readout 42dd94923820b759f458c17afa39a480694ff586c8672e376e1e25a526432d4f
  judgement escaped:15
  ```

  The cx-swap start at tick 3 reads `path 0 0,1,2,3,3,3,3,3,3,3,3,3|00011111111`, `sweep 0
  5,4,3,2,1,2,3,4,5,4,3,2`, `traveler 0 3,3`, `sentinel 0 -1,2`, `verdict 0 caught:3:0s@3,2` and `judgement
  impossible` (records digest `820271f90cd9f2f632ff3177059dca76665eeeee01975d81b07966ada83ec2f2`). The scene digest of
  each is its records text with the header "tl-scene 1\n<tier> <detail row>\n" and every part's mesh digest inserted;
  it is unknown until the Swift compiler runs (mesh digests hash binary64 bit patterns) and is pinned by the RECORD
  rule.
- Still records at the targets (the model's records text, for the tests): tl-001 `ground 0 4,4,6`, `route 0
  0,1,2,3`, `corridors 0 7,1,1`, `door 0 3,3,0`, `dial 0 010`, `path 0 0,1,2,2,2,3,3|001100`, `sweep 0
  3,7,11,7,3,7,11`, `traveler 0 3,3e`, `sentinel 0 0,7`, `cursor 0 5,2`, `verdict 0 escaped:5+1` (records digest
  `24bbd19cf820eedc324c9c9cf629b2762362850b0e7887c371955647dd56aae7`); tl-021 `22bfd8b2…`, tl-041 `9509114d…`,
  tl-061 `366c15b3…`, tl-081 `c90e78e2…`. The model's output lists every value.
- Totals over the 800 scenes: rows 0 … 3 sum 1,490,489, 1,086,721, 984,541 and 705,261 vertices; parts per scene
  10 … 21; 186 of the 200 start and target scenes draw a verdict (100 escapes, 86 contacts).
- Bounds: lowest y 0 exactly (the bed's bottom), highest at most 1.70 + 0.25 H; plan extent the bed's rectangle. The
  bounding sphere is `MeshBounds.sphere(enclosing:)` of the positions.
- Witness cache: over the 462 witness settings at their focus ticks, 2,151 distinct door, dial, path, traveler and
  sentinel keys per row in total (tl-097 the most, 45); the largest cached curriculum part is 76,864 GPU bytes by
  `MeshCache`'s own measure (a closed door at row 0; 32 bytes per vertex and 12 per triangle).
- Step-down seam: the largest scene at tier 0 with a test budget of 11,000 vertices steps to row 2 (10,516); with
  7,000 it is refused `.budget(tier: 0, vertices: 7,748)`.
- Scene digests: unknown until the Swift compiler runs; pinned by the RECORD rule after two agreeing host runs and
  reproduced bit for bit on iOS 27.2, and on iOS 26.5 at X-R03-G20.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of toggles gives a sequence of pattern sets; each scene is recompiled from them, so a
  replay shows the same scenes (one digest per pattern set); the cache keeps doors, dials, the path, the traveler and
  the sentinels by their keys. Tested subset (each test under 30 s): the witnesses of the five still levels (tl-001,
  tl-021, tl-041, tl-061, tl-081) and the three-toggle path from fx-small's all-closed start to its solution are
  compiled at tier 3 at their focus ticks twice each and compared whole, with one digest per pattern set; the step
  check (at the horizon tick, only door k, dial k, the path, the traveler, the verdict and the records may change)
  runs over all 362 witness steps; the cache is checked against `compile` on all four rows for the five still levels
  and `r03-g20-wide`, and the 2,151 keys per row are counted over all 100 witnesses. **Bound for the other 95
  witnesses:** each pattern set is reached through the same `TimeLockLabyrinthRun.applied` (checked on all 362
  steps); `compile` is a pure function of level, patterns, tick and row (no clock, randomness or shared mutable
  state; equality on a second compile holds wherever it is run), so a second compile can differ only through state
  the compiler does not have; the counts and records of all 800 start and target scenes are pinned by the sweep's
  digests; and the probe runs the cache over every witness to 2,151 keys per row (`probe-r2`). The cost of running
  them all is measured at implement and printed; the subset stays the test.
- **Response to invalid action**: a toggle of a locked gate, an unknown gate or a bad slot, a stale tick and a toggle
  past the budget are refused by the rule kernel (R03-G20-01, `ActionRejected`, TimeLockLabyrinthPlay.swift:51); the
  scene shows the unchanged patterns. A pattern set that is not a board or a tick outside the run is refused by the
  compiler (FR-R03G2004-012) with `r3-g20.scene` and the first failing reason; nothing is built before the checks
  pass, so nothing partial is returned.
- **UI behaviour**: this feature has no controls; it provides the picture that R03-G20-06 makes touchable (the dial
  sectors are the slot toggles, the cursor the time scrubber). The scene carries no text; the colour-free
  descriptions are the run's (`describe`, Run.swift:336, :355).
- **Limits**: at most 6 doors and 6 dials of at most 8 sectors, 4 stacks of at most 121 echoes, 3 sentinels, 7 escape
  rings or 1 frame; at most 25 parts, so 25 draw calls and 25 instances (one draw item per part, `SceneRowPlan`)
  within the family's 48 and 819 (tier 3); at most 37,003 vertices at row 0.
- **Memory**: a snapshot holds at most the rules bound, 37,003 vertices and 39,168 triangles at row 0 (at 64 bytes per
  CPU vertex and 12 per triangle about 2.8 MB; the largest curriculum scene about 1.2 MB). The level-only parts hold
  at most 4,229 vertices and 2,468 triangles at row 0 over the curriculum (tl-098); a cached part is at most 230,384
  GPU bytes by `MeshCache`'s measure under the rules (a path of 121 spheres), 76,864 in the curriculum (180 entries ×
  76,864 bytes = 13,835,520 < 32 MiB), and the cache's byte cap bounds the rest. GPU copies are released on a memory
  warning (FR-R03G2004-011).
- **Accessibility**: sentinel identity, free or locked gates, open or closed doors, moved or waiting ticks, open
  slots, escape and contact are told apart by shape, count and place (glyph circle, triangle or square on badge,
  sweep and tag; sphere or cube hub; panel or no panel; sphere or box echo; tall or low sector; rings or a square
  frame), never by colour alone; this feature has no controls or text; Reduce Motion is honoured by R03-G20-05 and
  R03-G20-07, since this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program of `PartMeshDrawing` (the Lambert `MeshRenderer` under
  `#version 300 es`) already compiles on both simulator runtimes and draws Pendulum Timeglass's parts; its resource
  use stays far inside the GLSL ES 3.00 minimums (3 vertex attributes, 3 `mat4` vertex uniforms, 5 fragment
  uniforms, 3 varyings, 32-bit indices, as R03-G19-04 measured); the largest part has 8,712 vertices. This gate adds
  no uniform, attribute or shader stage. The prompt's GLSL ES 3.00 work (door pulse, ghost echoes, trails, reversible
  deformation, emission, the tick interpolation, their precision and uniform budgets and their compile on both
  runtimes) is R03-G20-05's and is specified there.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network, purchase,
  tracking or advertising code.

## GL-still acceptance (code-only procedural art)

- Stills: tl-001, tl-021, tl-041, tl-061 and tl-081 (the first level of each band) at their target patterns and escape
  ticks, tier 0, drawn off screen at 256 × 256 through `RenderHost.renderOffscreen` (RenderHost.swift:499) with the
  shared Lambert `MeshRenderer` of `PartMeshDrawing`, clear black, and `SphereFraming.authoredCamera` of the scene's
  bounding sphere. The scenes span 4 … 8 columns, 4 … 6 rows and horizons 6 … 26. The authored camera stands 2.2 r
  from the centre with a field of view of π/3, so 256 px span about 2.54 r at the centre's distance, 100.8 ÷ r px per
  world unit: about 26.9 for tl-001 (r about 3.75) down to 16.0 for tl-081 (r about 6.32; the model's box estimate,
  re-measured by the plan step). A path echo (0.16 … 0.20) spans about 2.6 … 5.4 px, a sweep prism 0.8 … 1.3 px tall
  and 3.8 … 6.5 px wide, the cursor capsule (0.06) 0.96 … 1.61 px.
- Colour roles (linear RGBA, proposal): ground (0.14, 0.15, 0.20, 1), route (0.62, 0.58, 0.50, 1), corridors (0.40,
  0.42, 0.50, 1), doors (0.72, 0.56, 0.30, 1), dials (0.86, 0.70, 0.40, 1), path (0.96, 0.92, 0.70, 1), sweeps (0.55,
  0.66, 0.90, 1), traveler (1.00, 0.95, 0.75, 1), sentinels (0.70, 0.74, 0.88, 1), cursor (0.90, 0.90, 0.95, 1),
  verdict (1.00, 0.96, 0.80, 1). The door pulse, ghost translucency, trails and emission are R03-G20-05's.
- Evidence: the test prints `PROBE still <id> <runtime> sha256=<hex>` for the PNG bytes (`StillImageEncoder`,
  StillImage.swift:86); with `TEST_RUNNER_VC_WRITE_STILLS` exported as the absolute path of the runtime's folder it
  writes the PNGs, committed under `docs/apps/time-lock-labyrinth/stills/ios27/` (5 files and `SHA256SUMS`; `ios26` is
  written at X-R03-G20, which also compares the two runtimes within 2/255). The variable is set for `stills-27` only,
  and the five hashes printed by `sim-27` must equal `SHA256SUMS`. Coverage uses the shared `ProjectedCoverage` of the
  same meshes and camera (≥ 95 % covered within 1 px, ≤ 2 % stray). These are real GL frames from the iOS 27.2
  simulator, not mock-ups; simulator frames are never device evidence.

## Counterexamples (real cases the compiler must catch)

Each was found on the model over the committed curriculum (2026-12-26); the scene tests reproduce them on the Swift
compiler.

1. **A wait read from the wrong slot.** At tl-001's target `010` (route 0 … 3, the gate on the exit, loop 3) the
   traveler reaches cell 2 at tick 2, waits during the steps 2 → 3 and 3 → 4 (slots 2 and 0, closed) and walks onto
   the exit in the step 4 → 5 (slot 1, open): wait flags of ticks 1 … 6 `001100`. A compiler that reads the wait of
   tick t from slot t mod L gives `001010`: a ball at tick 4 where the traveler waited and a block at tick 5 where it
   moved onto the exit. Over the 462 witness settings 1,489 of the 7,618 readings of ticks 1 … H differ between the
   two slot rules; the proposal follows `LabyrinthTick.waited` (slot (t − 1) mod L) only.
2. **A contact by swap.** At tl-063's start `0001|0100|0001` the traveler goes 13 → 12 while sentinel 1 goes 12 → 13
   between ticks 4 and 5: `caught:5:1` with no shared cell. A compiler that marks contacts only where two bodies share
   a cell would draw no frame and leave the failure unexplained; the proposal draws the square frame halfway (record
   `caught:5:1s@12,13`). 13 of the 100 starts and 42 of the 296 caught witness settings are swaps.
3. **A contact during the hold.** At tl-001's start `111` the traveler reaches the exit at tick 3 and sentinel 0
   steps onto it at tick 4, inside the hold of 1: `caught:4:0`. A compiler that draws the escape from the first
   arrival on the exit would put escape rings on a caught run; the proposal follows `physicalJudge` only (a square
   frame at cell 3, tick 4, no rings). 77 of the 296 caught witness settings are caught on the exit after arriving.

## Impossible states

A part with an index outside the gates or sentinels; a scene whose parts disagree with the level's counts; a path echo
off the run's cell of its tick, a box echo on a tick the traveler moved into, a sphere echo on a tick it waited; a
sweep echo off its sentinel's cell; a dial sector tall where the gate is closed; a door with a panel where the gate is
open in slot s mod L, or without one where it is closed; a locked gate with a sphere hub; a body off its cell of the
shown tick; a cursor off the shown tick or its slot; escape rings on a caught or stranded run, a contact frame on an
escaped one, or a verdict other than `physicalJudge`'s; a readout line other than `readoutHash`; a judgement text other
than `judge`'s; a pattern set that is not a board; a tick outside the run; a scene above its tier's budget; a mesh with
boundary edges; a scene digest that differs between platforms for the same inputs.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument | Test (proposal) |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 37,003 at row 0 < 39,321 (tier 3) | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 focus scenes and 2,930 tick scenes compile closed | `everyCurriculumLevelCompiles`, `everyTickCompiles`, `everyPartIsClosed` |
| `LatticeLayout.bed` refusals | sides C, R ≥ 2; margin 0.40 finite ≥ 0; thickness 0.10 > 0 | `routeAndCorridorsFollowTheLevel` |
| `flatPrism` refusals (tiles, rails, badges, sweeps, tags) | 3, 4 or 12 distinct points of positive area; depths 0.02, 0.03, 0.04, 0.05 > 0 | `routeAndCorridorsFollowTheLevel`, `sweepsFollowTheSentinels` |
| `glyphShape` refusal | circumradius 0.12, 0.14, 0.20, 0.36, 0.40 finite and > 0 | `routeAndCorridorsFollowTheLevel` |
| `sectorRing` refusals | L ≥ 2 sectors, heights 0.06 and 0.18 > 0, share 0.8, first spoke 0, 0 < inner 0.22 < outer 0.40 | `dialsFollowThePatterns` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.05, 0.10, 0.24 > 0; segments ≥ 2; finite centres | `pathFollowsTheRun`, `bodiesStandAtTheTick` |
| `bevelledBox` clamp | bevels 0.02 < 0.03 (panel), 0.02 < 0.05 (lintel), 0.03 < 0.08 (hub), 0.06 < 0.20 (sentinel); the echo box radius 0 | `doorsFollowTheShownSlot`, `bodiesStandAtTheTick` |
| `Mesh.capsule` refusals | radius 0.03 > 0; segments ≥ 2; length C + 0.60 ≥ 2.6 > 0 | `cursorMarksTheTick` |
| `Mesh.band` refusals | 0 < inner 0.16 or 0.42 < outer 0.21 or 0.48; bottom < top; segments ≥ 4 | `verdictFollowsThePhysicalJudge`, `routeAndCorridorsFollowTheLevel` |
| `Mesh.beads` refusals | centres non-empty (H + 1 ≥ 2), finite, and as many as the shapes | `refusals` and `equalsTheDialMarksBitForBit` (`MeshBeadsTests`), `pathFollowsTheRun` |
| `Mesh.merged` `.budget`; empty merge | largest part 8,712 vertices and 15,972 indices (sweep 0, rules bound) within `MeshBudget.default`'s 262,144 and 1,572,864 (MeshBuilder.swift:13); every merge has at least one shape | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 25 items, each a valid mesh | `everySceneFitsItsTier` |
| cache eviction on a witness replay | ≤ 45 keys per row × 4 rows = 180 < 256 entries; ≤ 180 × 76,864 = 13,835,520 bytes < 32 MiB | `sceneCacheEvictsOldestPastItsCap` (cap seam 4) |
| `cacheFailure` (`.mesh` through `MeshCache`) | the cached builders' refusals above cannot fire | `cacheEqualsCompileAndCountsPartBuilds` |

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared lattice
layout, bed, prism, glyph outline, sector ring, dial mark, sphere, bevelled box, capsule, band, merge, validation,
bounds, cache and batch-planning functions and the shared scene helpers (`SceneMeshBuild`, `SceneRowPlan`,
`SphereFraming`, `ProjectedCoverage`, `PartMeshDrawing`, `MeshCache`, the shared `Mesh.beads`), not copy them. It
is also rejected if `TimeLockLabyrinth` already holds a scene compiler (it does not: `TimeLockLabyrinth/` holds
`Core/` and `CoreTests/` only, checked 2026-12-26), if it adds a private copy of the coverage mask, the part drawing,
the cache, the lattice placement, a glyph outline, a sector ring or the bead stack, reuses another game's scene types
(Pendulum Timeglass's `TimeglassSceneDetail`, `TimeglassEchoRecord` or its compiler), leaves Pendulum Timeglass's
private echo loops in place after the lift, or keeps a private helper another game would copy instead of lifting it to
VisualCore; the cells, waits, contacts and verdicts come from `TimeLockLabyrinthRun`, never a second rule.

Identity: sharing the bead stack, the dial and the lattice with Pendulum Timeglass and the round-three lattice games
shares builders, not the picture. Pendulum Timeglass shows hanging pendulums over one line, a stack of echoes
receding behind it and a dial row in front; Time-Lock Labyrinth shows a grid of stepping stones with clockwork doors
on the route, a dial on every lintel, sentinels on straight rails and the whole run rising above the floor as a
column of ghost layers, with the traveler's trail and each sentinel's glyph sweep. This gate adds no shader; the
shader signature (the doors' offset pulse) is R03-G20-05's.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (each through `python3 scripts/migration_ledger.py run-check --gate R03-G20-04 --name <name> --
  <argv>`, relative paths, no shell; final argvs in the plan's §Run-checks, which is the complete list; this table
  names the core ones); `<base>` is the clarify commit or the newer commit of the plan's base rule;
  `<export>` and `<clone>` are the relative paths of the export and the APFS clone outside `~/Documents` (plan
  §Simulator route), written out only in the attested argv:

| Name | Argv |
|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/TimeLockLabyrinth Packages/ExperiencesRound03/PendulumTimeglass/Scene Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+DialMark.swift` |
| `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests\|MeshDialMarkTests'` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` |
| `api` | `python3 scripts/check_public_api.py` |
| `pt-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` |
| `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests --skip TimeLockLabyrinthPinSetTests` |
| `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthPinSetTests` |
| `probe-r2` | as `probe` (phase 2, through the compiler) |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests --result-name r03g2004-sim-27` |
| `stills-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2004-stills-27` (exported `TEST_RUNNER_VC_WRITE_STILLS`, never in the argv) |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/time-lock-labyrinth/stills/ios27 --b <export>/docs/apps/time-lock-labyrinth/stills/ios27 --limit 0` |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2004-tl-api.txt --update` |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests.probeCompileTimeOfTheLargestLevel` |
| `ci-mirror-e` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|TimeLockLabyrinth'` (the group e filter of ci.yml after clarify Q1's move; `ci-mirror-c-r2` the group c filter without `TimeLockLabyrinth`) |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `docs` | `python3 scripts/validate_docs.py` |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) |

  The pipe characters inside the filters are regular-expression alternation inside one quoted argument (the table
  escapes them), not shell pipes. The reference regression (`reference-1`, `reference-2`) runs on branch A, because
  the lift changes VisualCore (CLAUDE.md rule 13), and not on branch B; its two iOS 26 steps belong to that seven-step
  regression and stay, while every iOS 26.5 run of this game is X-R03-G20's. A rerun after a failure or a change
  takes the next free `-rN` of its stem; the RECORD runs are `host-scene`, `host-scene-a2`, then `-a3` …
  (`host-scene-r2` is the run with the pins); a phase-1 probe rerun is `probe-a2` …; after any edit of the scene tests
  once pinned, the next free `host-scene-rN` and `pin-set-rN` run before the seal. `script-tests-a/b/c` take
  run-check's `--timeout 900`.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned scene digests), independent replay proof (the replay subset equal on a second compile,
  the other 95 witnesses bounded by arithmetic, and the Swift records equal to the independent model's records
  digests, `5cf6284c…` over the 200 curriculum scenes), simulator xcresult, the GL stills (PNG with SHA-256, iOS
  27.2; iOS 26.5 at X-R03-G20; the final look is R03-G20-05's). Signed device samples belong to the device campaign
  after ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthScene.swift`: part kinds, colour roles,
  records, detail table, errors, snapshot.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthSceneCompiler.swift`: the layout, the parts,
  the compiler and its cache (on the shared `MeshCache`).
- `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneTests.swift`: host tests and the
  `TimeLockLabyrinthPinSetTests` suite of `pin-set` (the 800-scene and 2,930-tick sweeps, records, closure, cache,
  refusals, counterexamples, replay subset, digests).
- `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneFixtures.swift`: the rebuilt fixed
  levels and the test helpers.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneProbeTests.swift`: the non-failing
  probe.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthStillTests.swift`: stills (iOS
  only).
- `docs/apps/time-lock-labyrinth/stills/ios27/tl-001.png` … `tl-081.png` and `SHA256SUMS`: the GL stills (5 PNGs).
- The lift (clarification 6, branch A only): `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift`
  and `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBeadsTests.swift`; edits to
  `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md`; the forwarding edit of `echoesMesh` and the
  rules-bound echo loop in
  `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift` (its pins unchanged).
- Edits: `Packages/ExperiencesRound03/Package.swift` (the targets `TimeLockLabyrinthScene`,
  `TimeLockLabyrinthExperience`, their test targets and library products); `.github/workflows/ci.yml` (clarify
  Q1); `README.md` and `docs/automatedtesting.md`.

## Assumptions

- The scene fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the scene's bounding
  sphere; the thinnest shapes span about 1 px in the stills (the cursor capsule 0.96 px and a sweep prism's height
  0.8 px in tl-081); coverage compares the GL frame with the CPU projection of the same meshes, so sub-pixel shapes
  count on both sides alike.
- The shared Lambert part drawing is enough to prove geometry; the door pulse, ghost translucency, motion trails,
  reversible deformation, emission, bloom and the interpolation between ticks are R03-G20-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
- The curriculum facts and counts above were computed by the model from the stored curriculum and the committed rule
  text and are re-checked by the planning probe; the Swift values are the evidence. The bounding radii of the stills
  are the model's box estimates (bed corners and the top echo), re-measured by the plan step.
- **Traceability:** builds on R03-G20-01 (rules), R03-G20-02 (witnesses and replay) and R03-G20-03 (the curriculum),
  all pass; its shape follows R03-G19-04 (the latest executed scene compiler, pass, and the same family), R03-G17-04
  and R03-G16-04, and uses R03-G18-04's `LatticeLayout` lift.
