# Feature Specification: R03-G19-04 — Pendulum Timeglass: procedural geometry scene compiler

**Feature Branch**: `r03-g19-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G19-04 (migration ledger, game feature of experience R03-G19) · FR-R03G1904-###,
SC-R03G1904-###, T-R03G1904-###

**Input**: the archived R03-G19-04 `/speckit-specify` prompt (round3.md line 20576) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Product intent: "Shift timelines to synchronize three moving pendulum shadows." Hero art: "phase-offset
ghosted machinery and stacked motion echoes; Deterministic timeline buffers, ghost trails, reversible deformation
shaders." Math foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and hash canonical state."
Solver basis: "bounded time-expanded search with cycle memoization." Math basis of this game (R03-G19-01, committed): a
level is a line of 2 … 24 positions with 1 … 4 pendulums (pivot, amplitude 1 … 4, start offset, start direction, a
mark on its own track), a loop of 2 … 8 slots, the start holds, the locked pendulums (at most n − 1), a horizon of
1 … 120 ticks, a window [first, last] and an edit budget 1 … 40 (PendulumTimeglassLevel.swift:154–207). The puzzle
state is a `TimeglassSchedule` (:102): per slot the held pendulums. The run (PendulumTimeglassRun.swift:360): at tick 0
every bob stands at pivot + offset; the step from t to t + 1 moves every pendulum not held in slot t mod L by one
`ShuttleStep.stepped()` (a held bob keeps offset and direction; `isHeld` Level :116). The physical judgement (`scan`
:392) checks, tick by tick from 0, the first contact (`BodyContact.first`: a shared position, or a swap between t − 1
and t) → `contact(t, i, j)`; else a window tick with every bob on its mark → `synced(t)`; else `unsynced` at the
horizon; `judge` (:153) says `impossible` on a `certifiedImpossible` level.

**Source provenance**: the archived specify prompt of R03-G19-04 (`python3 scripts/planning_index.py prompt --feature
R03-G19-04 --stage specify`); the R03-G19 design in `docs/archive/planning/rounds/round3.md` §19 (heading at line
20273: "Renderer consumes immutable snapshots and interpolates between previous and current tick"; GLES3 pipeline:
"Rebuild resources after EGL context loss from CPU scene descriptor"; the shared pipeline line at :1086: "motion trails,
reversible shader deformation and ghost snapshots"); `docs/catalog/experience-catalog.json` (R03-G19, family "Temporal
puzzles", premium, code at line 13930); R03-G19-01 (level, run, play, puzzle), R03-G19-02 (solver, replay) and
R03-G19-03 (compiler and the stored 100-level curriculum `PendulumTimeglassCurriculum.json`, file SHA-256 `9eb661fd…`,
catalog digest `1a6bfd92…`), all recorded pass (commits ad37a3c86, c09915de5, acc2894e1); the scene compilers of
Wavefront Weaver (R03-G18-04, planned), Photon Orchard (R03-G17-04, implemented, close pending) and Color Vaults
(R03-G16-04, pass) as the pattern; the shared geometry of VisualCoreScenes (R03-F04 geometry, R03-F06 batching) and the
shared drawing of VisualCoreRendering. Facts were checked read-only at commit `307afe932`; every number below comes
from the independent model of §Model predictions over the committed resource.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G19 only. It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no
  presenter, registration, `project.yml` link or `xcodegen generate`: Pendulum Timeglass becomes a registered candidate
  with linked products at R03-G19-10 and is integrated at X-R03-G19. The experience is premium; entitlement comes from
  the shared purchase controller, and nothing in this feature touches it. No advertising of any kind. The source's
  price, "no IAP" and device-campaign text is ignored.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn through
  the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature draws its
  meshes with the shared Lambert part drawing only, to prove the geometry. Ghost translucency, trails, reversible
  deformation, emission and the tick-to-tick interpolation (the visual signature) belong to R03-G19-05 and later.
- **Device-only items:** none in this gate (frame time and memory on D1–D3 belong to the device campaign after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G19-01 (pass): `PendulumTimeglassLevel` (Level.swift:154; `pendulumCount` :314, `freePendulums` :320,
    `startSchedule` :327, `fingerprint` :287), `TimeglassSchedule` (:102; `isHeld` :116, `line` :125),
    `TimeglassTick` (Run.swift:51), `TimeglassJudgement` (:74; `canonicalText` :87), `TimeglassReadout` (:104),
    `PendulumTimeglassRun.positions` (:129), `readout` (:137), `judge` (:153), `physicalJudge` (:162), `moves` (:171),
    `applied` (:185), `readoutHash` (:268), the colour-free descriptions (`describe` pendulum :313, tick :332),
    `PendulumTimeglassAction` and `ActionRejected` (PendulumTimeglassPlay.swift:29, :51).
  - R03-G19-02 (pass): `PendulumTimeglassPuzzle.isBoard` (PendulumTimeglassPuzzle.swift:67: exactly `loop` slots,
    each hold list strictly ascending with every index a pendulum, every locked pendulum held in exactly its start
    slots, checked in that order), `PendulumTimeglassSolver.solve` (PendulumTimeglassSolver.swift:160) and
    `PendulumTimeglassReplay.verify` (PendulumTimeglassReplay.swift:81); a witness is a list of toggles, so a replay is
    a list of schedules (FR-R03G1904-011).
  - R03-G19-03 (pass): `PendulumTimeglassCurriculum.load()` (PendulumTimeglassCurriculum.swift:678) with 100 entries
    (`TimeglassCurriculumEntry` :494: `level` :510, `target` :512, `moves` :514); the scenes of this feature are
    compiled from them.

## Lessons applied up front

Taken from the executed scene-compiler gates R03-G16-04 (pass) and R03-G17-04 (its Analyze amendments A1–A17 and
Implement amendments M1–M13) and from the latest specify of R03-G18-04:

- **Contract compile first.** Before any agent drafts, the lead compiles the contract's declarations (near-real or
  trivial bodies, the test-side fixture API and the probe's helpers) in a scratch copy outside the repository and
  counts its public declarations there; a signature that does not compile is corrected in the contract first, and the
  frozen name list is the compiled one.
- **README facts named exactly as the code names them.** R03-G17-04's convergence round 1 (commit b230723e5) had to
  rename the README row's part kinds to the code's. Here the README row is written from the installed
  `TimeglassPartKind` raw values (`ground`, `frame`, `marks`, `window`, `dial`, `echoes`, `pendulum`, `cursor`,
  `verdict`, proposal) and the installed suite names, copied, never paraphrased.
- **Still tests run only on the simulators.** The still suite lives in the iOS-only experience test target (as
  `PhotonOrchardStillTests` in `PhotonOrchard/ExperienceTests`); it never runs in `swift test` on the host, so it is
  never counted in a host run, a CI host group or a `ci-mirror`; its evidence is `stills-27` and `stills-26`.
- **CI group time planned.** `PendulumTimeglass` is in the `round03-host-tests` group c filter of
  `.github/workflows/ci.yml` (:316; the matrix entry `- group: c` is :315), whose last local mirror took 350.2 s
  (`R03-G23-02.ci-mirror-c`, exit 0, 2026-12-26) of 540 s. Photon Orchard's scene suites, the nearest pattern, took 60.4
  s (`R03-G17-04.host-scene-r3`) and 52.9 s (`R03-G17-04.probe-r2`) alone, builds included, and R03-G18-04 plans
  Wavefront Weaver's scene suites in group c too (its estimate 395 … 430 s). With both, group c could pass the 459 s
  move line; clarify Q9 keeps group c with fallback group e. The rule stands: the mirror is measured on the final tree
  before the scene suites are pushed; above 432 s (80 %) the record notes a warning; past 459 s (85 %) a game moves
  (dated comment, `-r2` mirrors), never a test shortened.
- **Run-check argument lists only.** Every run-check is `python3 scripts/migration_ledger.py run-check --gate
  R03-G19-04 --name <name> -- <argv>` with an argument list, relative paths, no `bash -c`, no pipe, no `<…>`
  placeholder left at implement; a "no copy left" check is `git grep --no-index -L`, one file per check; a "no RECORD
  left" check is a test suite (`PendulumTimeglassPinSetTests`); a stills folder is exported, never in an argv.
- **Reasons that cannot fire are listed.** Every refusal that valid input cannot reach is named with its argument in
  §Reasons that cannot fire and asserted by a named test (FR-R03G1904-012), as R03-G17-04's fourteen rows were.
- **Predict from the committed code, not by hand.** Every count here comes from the shared builders' committed vertex
  and triangle formulas, transcribed in the model; a phase-1 probe re-measures every piece and the rules bound from the
  Swift builders before the compiler exists.
- **Pins and probes (RECORD rule).** Each pinned scene digest starts as "RECORD", which the digest test skips without
  failing while it prints `PROBE scene-digest <id> <hex>`; the value is written in only after two agreeing exit-0 host
  runs and must then hold on the host and both simulators bit for bit; a probe suite prints every promised field of
  FR-R03G1904-010 and a test counts its lines against the list; a sealed gate never holds "RECORD" (`pin-set`).
- **No wall-clock assertion; short tests.** Compile times are printed as probes; every test stays under 30 s on the
  host; the replay test runs a named subset and the rest is bounded by arithmetic (§Replay strategy).
- **Fixtures are not shared across test targets.** The ten fixed levels of `PendulumTimeglassTestFixtures.swift`
  (:57–139) are internal to `PendulumTimeglassCoreTests`; the scene tests rebuild the ones they use (`r03-g19-fx-small`,
  `r03-g19-cx-swap`, `r03-g19-cx-after`, `r03-g19-locked` for the "locked <k>" refusal, `r03-g19-wide`) as literals
  and pin their fingerprints against R03-G19-01's (PendulumTimeglassLevelTests.swift:33, :34, :36, :39, :41).
- **API baseline with the source; install window.** The lift of clarification 6, its tests, its baseline line and
  the adopters' unchanged pins (Color Vaults, Photon Orchard) are committed together. At `307afe932`
  `docs/api/visualcore-public-api.txt` held 6,517 lines (`hueGlyph` at :3797); R03-G18-04's `LatticeLayout` lift
  (`64eb91fc1`, +3 / −0) has since made it 6,520 lines, a one-line header and 6,519 declarations (`glowBand` at
  :3797, `hueGlyph` at :3800). The lift adds exactly its contract's one line (6,520 declarations in 6,521 lines if no
  other gate changes the file first); the totals are re-read at the install and the reviewed diff must be +1 / −0. The
  lift is installed only while no other chain compiles `Packages/VisualCore` or `Packages/ExperiencesRound03` (`pgrep
  -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing) and neither package holds another gate's
  uncommitted change (plan §Order of work 1), checked again before each install.
- **Documented declarations, exact counts.** PendulumTimeglass holds 210 public declarations today, 0 undocumented
  (`python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass`, 2026-12-26). The
  plan's contract lists every new public declaration so the count after implement is predicted exactly and checked
  (`documented-decls`).

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation, starting from the recommended option. Every count was
computed by the independent model (§Model predictions), which first reproduces 26 facts pinned by the committed
Pendulum Timeglass tests (the catalog digest `1a6bfd92…`, ten authored digest lines, ten fixture fingerprints, two
readout hashes, three judgement digests) and re-runs the R03-G19-03 decoder checks on all 100 entries. Facts of the
shared code used below:

- `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58) and `Mesh.extrusion(outline:depth:caps:)`
  (MeshShapes.swift:160): n outline points give 6 n vertices and 4 n − 4 triangles (caps on). `Mesh.sphere`
  (MeshPlacement.swift:121): 4 g² + 1 vertices, 8 g² − 4 g triangles, g ≥ 2. `Mesh.capsule(from:to:radius:segments:)`
  (MeshPlacement.swift:144; a revolution of 2 c + 2 profile points in 2 c steps, MeshShapes.swift:75): 4 c² + 2 c + 2
  vertices, 8 c² triangles. `Mesh.bevelledBox` (MeshShapes.swift:366) with a bevel below half its smallest side:
  6 (2 b + 2)² − 4 vertices, 12 (2 b + 1)² triangles; with radius 0 a plain box of 24 and 12. `Mesh.dialMark`
  (MeshPlacement+DialMark.swift:23) is that sphere when adjustable and that bevelled cube when fixed. `Mesh.band`
  (MeshPlacement.swift:77): inner 0 a disc of 2 (s + 1) + 2 vertices and 4 s triangles; with a hole 5 (s + 1) vertices
  and 8 s triangles (s clamped to 3 … 256, so 4 gives a square frame). `Mesh.sectorRing(around:inner:outer:heights:
  share:firstSpoke:steps:)` (MeshPlacement+SectorRing.swift:26; spoke 0 points to −z, spokes run clockwise from
  above): S sectors give 6 S (2 steps + 2) vertices and S (8 steps + 4) triangles. `MeshOutline.hueGlyph`
  (MeshOutline+HueGlyph.swift:22): shape 0 a 12-gon, 1 a triangle, 2 a square, 3 a diamond, by `MeshOutline.polar`
  (MeshOutline+Polar.swift:30); `HueGlyph` has an internal initializer (HueRing.swift:24); a game without hues could
  reach a glyph only by faking a hue (`HueStep(wrapping: 3 · s).glyph`, HueRing.swift:86, :123), which couples it to
  the hue numbering.
- `Mesh.merged` (CurveMeshes.swift:145), `Mesh.translated(by:)` (MeshPlacement.swift:25), `Mesh.validate`
  (MeshValidation.swift:192), `Mesh.digest` (MeshDigest.swift:11), `MeshBounds.sphere(enclosing:)`
  (MeshBounds.swift:41), `SceneMeshBuild.closed` (SceneMeshBuild.swift:35), `SceneRowPlan.firstFitting`
  (SceneRowPlan.swift:28), `SphereFraming.authoredCamera` (SphereFraming.swift:76), `ProjectedCoverage.mask`
  (ProjectedCoverage.swift:48), `MeshCache` (MeshCache.swift:21; `mesh(for:build:)` :65, default 16 entries and 32 MiB)
  and `PartMeshDrawing` (VisualCoreRendering, PartMeshDrawing.swift:44) are the shared scene steps of every earlier
  scene compiler. The "Temporal puzzles" budgets (BatchPlanner.swift:118–121; instances, draw calls, vertices) are tier
  0: 4,096, 48, 196,608; tier 1: 2,457, 48, 117,964; tier 2: 1,433, 48, 68,812; tier 3: 819, 48, 39,321.
- Color Vaults draws its gates with `Mesh.sectorRing` (ColorVaultsSceneCompiler.swift:19, :265) and its beacon badges
  with `MeshOutline.hueGlyph` (:340); Photon Orchard's badges are its second caller
  (PhotonOrchardSceneCompiler.swift:468).
- Curriculum facts (model): widths 3 … 23; 1, 2, 3 and 4 pendulums in 20, 40, 24 and 16 levels; loops 2 … 5;
  horizons 3 … 12; 65 locked pendulums in 57 levels; 62 single-tick windows; starts judged `contact` 19 times (one by
  swap) and `unsynced` 81 times. The 100 witnesses hold 366 toggles over 466 settings (start and every step).

- Q1: Where does everything sit? → A: A fixed layout for every level (pitch 1 along the line, 0.5 per tick).
  - Line position x has world X(x) = x − (W − 1) ÷ 2. The **present** is the front plane z = 1.0: the marks lie on the
    bed there and the pendulums hang over it from a beam at y 1.90. The **past** recedes behind it: tick t of the run
    sits at z_t = 0.20 − 0.5 t. The **timeline buffers** (one dial per pendulum) stand in a row at z = 2.40, dial k at
    X = k − (n − 1) ÷ 2.
  - The bed spans X ±(max(W, n) ÷ 2 + 0.30) and z from −(0.22 + 0.5 H) to 3.10, y 0 … 0.10, so every shape lies over
    it in plan; the highest point is the beam's top at y 1.96.
  - **Rejected:** a scale fitted per level; time stacked upward (it runs through the hanging machinery); a tick pitch
    of 1 (a 120-tick run would be 120 units deep).
- Q2: Which meshes make each part? → A: Nine part kinds, in this order (each one closed world-space mesh):
  - **ground 0** (level only): the bed, `Mesh.flatPrism` of its rectangle, depth 0.10.
  - **frame 0** (level only): the beam, a bevelled box (W + 0.40) × 0.12 × 0.12, bevel 0.03, at (0, 1.90, 1.0).
  - **marks 0** (level only): per pendulum k in order a flat badge of glyph shape k (circumradius 0.30, depth 0.04) at
    (X(m_k), 0.12, 1.0): a 12-gon, a triangle, a square, a diamond (the lift of Q6).
  - **window 0** (level only): a rail at z_first and, when first < last, one at z_last: bevelled boxes
    (W + 0.20) × 0.04 × 0.08, bevel 0.015, at y 0.12.
  - **dial k** for k = 0 … n − 1, keyed by (row, k, the pendulum's slot flags): the timeline buffer,
    `Mesh.sectorRing` of L sectors (inner 0.22, outer 0.40, share 0.8, first spoke 0) on y 0.10, a sector 0.18 tall
    where the pendulum is held in that slot and 0.06 where it is not, and in its middle a flat badge of glyph k
    (circumradius 0.16, depth 0.04).
  - **echoes k**, keyed like the dial: the stacked motion echoes, one per tick t = 0 … H at (X(x_k(t)), 0.30, z_t):
    `Mesh.dialMark` with `adjustable` = not held, a sphere of radius 0.12 when the bob moved into tick t (and at
    tick 0), a plain box of edge 0.20 (bevel 0) when it was held during the step into t, which is slot (t − 1) mod L.
  - **pendulum k** at the shown tick s, keyed by (row, k, x_k(s)): its **shadow**, a disc `Mesh.band(inner: 0, outer:
    0.24, bottom: 0.145, top: 0.16)` at (X(x), ·, 1.0) on the line; the **rod**, `Mesh.capsule` of radius 0.03 from
    the pivot (X(p_k), 1.84, 1.0) to the bob centre (X(x), 0.62, 1.0); the **bob**, `Mesh.dialMark` (a sphere of
    radius 0.22 when free, a bevelled cube of edge 0.36 and bevel 0.06 when locked); and a glyph-k tag
    (`Mesh.extrusion`, circumradius 0.10, depth 0.03) on the bob's face at z 1.23 … 1.26.
  - **cursor 0** at the shown tick: a capsule of radius 0.025 across the stack at z_s (X ±(W ÷ 2 + 0.10), y 0.30),
    and per dial a pointer sphere of radius 0.05 at (dial X + 0.55 sin θ, 0.16, 2.40 − 0.55 cos θ), θ = 2π (s mod L)
    ÷ L, the slot of the step from s to s + 1.
  - **verdict 0** from `physicalJudge` (only when synced or contact): `synced(t)`, per pendulum a ring
    `Mesh.band(inner: 0.16, outer: 0.21, bottom: −0.03, top: 0.03)` around the echo on its mark at (X(m_k), 0.30,
    z_t); `contact(t, i, j)`, one square frame (the same band with 4 segments) at the contact: on the shared position
    at z_t, or for a swap halfway between the two positions at (z_{t−1} + z_t) ÷ 2.
  - Shapes merged into one part never share a position (model gaps: echoes of one pendulum 0.26 at least; bob tag in
    front of the bob 0.01; shadow below the bob 0.24; every rod vertex lies within 0.03 of the pivot or of the bob
    centre, inside the beam or the bob; dial glyph inside the ring 0.06; marks, rings and rails at least 0.40 apart).
    Shapes of different parts may interpenetrate (two bobs on one position, the cursor through its tick's echoes);
    closure is the combinatorial check of FR-R03G1904-009 on welded positions.
  - **Rejected:** colour alone for a pendulum's identity, free or locked, held or moving, synced or contact (shape tells
    them: glyph, sphere or cube, sphere or box, rings or square frame); contact markers from every contact of the run
    (counterexample 3); a held flag read from slot t mod L (counterexample 1).
- Q3: What is the timeline, and why is it bounded? → A: The whole run of the schedule, ticks 0 … H, read from the
  rules once per (pendulum, its holds).
  - A pendulum's run depends only on its own holds (Run.swift:360: each bob steps alone), so its dial and echoes are a
    function of (level, k, its slot flags); a toggle of pendulum k rebuilds only dial k and echoes k (model: over the
    366 witness steps no other pendulum's dial or echoes changes).
  - Bounded by the rules: at most 121 echoes per pendulum (horizon 120), 8 sectors per dial, 4 pendulums.
  - **Rejected:** echoes as one tube through the space-time path (corners every half period, a closed tube cannot
    follow an open run); only the echoes up to the shown tick (the whole run is the puzzle's state; the cursor shows
    the present).
- Q4: What detail does each tier use, and does every scene fit? → A:
  - **Detail rows** (bevel segments, sphere segments, capsule segments, ring segments, sector arc steps, echo sphere
    segments): tier 0: 3, 6, 3, 24, 6, 3; tier 1: 2, 5, 3, 18, 4, 3; tier 2: 2, 4, 2, 12, 3, 2; tier 3: 1, 3, 2, 8,
    2, 2. The bed, the glyphs, the echo boxes and the square frame are never reduced.
  - **Measured on the model:** the largest curriculum scene is pt-093 at its target (18 parts; 6,726 vertices at row 0,
    3,032 at row 3); the rules bound (4 pendulums, 3 locked, width 24, horizon 120 with every echo the larger shape,
    loop 8, two rails, four synced rings; 18 parts) is 24,535 vertices at row 0 and 14,233 at row 3. Both are below
    tier 3's 39,321, so no legal scene steps down; the step-down exists for safety and is tested with a reduced budget.
- Q5: What exactly is recorded, and what is the digest? → A: Per part (integers only): ground `<W>,<n>,<H>`; frame
  `<W>`; marks the marks in pendulum order joined by ","; window `<first>,<last>`; dial k the slot flags `0`/`1` of
  the normalized schedule in slot order, then `l` when locked; echoes k the positions of ticks 0 … H joined by ",",
  then "|", then the held flags of ticks 1 … H; pendulum k `<pivot>,<x>` then `l` when locked and `m` when x is its
  mark; cursor `<s>,<s mod L>`; verdict `synced:<t>` or `contact:<t>:<i>,<j>` then `s` for a swap, then
  `@<x_i(t) + x_j(t)>`; then `readout <PendulumTimeglassRun.readoutHash(level, schedule)>` and the judgement text
  `PendulumTimeglassRun.judge(level, schedule).canonicalText`.
  - The digest is SHA-256 (`StableHash.sha256Hex`) over "pt-scene 1\n<tier> <detail row>\n", per part
    "<kind> <index> <mesh digest> <records>\n", "readout <hex>\n" and "judgement <text>\n". The model predicts each
    scene's records text exactly (its "records digest" omits the header and the mesh digests); the mesh digests are
    pinned by the RECORD rule.
  - **Rejected:** digesting world coordinates (the mesh digests hold them); omitting the readout hash (it ties the
    picture to the committed rule digest of R03-G19-01).
- Q6: Is anything lifted into VisualCore? → A: One piece: the glyph outline by shape index.
  - Pendulum Timeglass needs the four colour-free glyph shapes of `MeshOutline.hueGlyph` for its pendulums but has no
    `HueGlyph` (internal initializer), so it would copy the four `polar` calls. They are lifted (proposal) as
    `MeshOutline.glyphShape(_ shape: Int, circumradius: Double) throws(MeshError) -> [Vec2]` (shape 0 … 2 as
    `hueGlyph`, any other the diamond) in `MeshOutline+HueGlyph.swift`, with the same calls in the same order;
    `hueGlyph` forwards to it bit for bit, so Color Vaults and Photon Orchard (its two callers) keep their pinned
    scene digests (`cv-unchanged`, `po-unchanged`) and their sources are not edited.
  - Reused unchanged: `Mesh.flatPrism`, `Mesh.extrusion`, `Mesh.sectorRing`, `Mesh.dialMark`, `Mesh.sphere`,
    `Mesh.bevelledBox`, `Mesh.capsule`, `Mesh.band`, `Mesh.translated(by:)`, `Mesh.merged`, `MeshCache`,
    `SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`, `ProjectedCoverage`, `PartMeshDrawing`. Not used: `Mesh.tube`
    (the rods are straight; a capsule is its closed two-point case). Not lifted now: the motion-echo stack (clarify
    Q7: built in Pendulum Timeglass's scene target, lifted when R03-G20-04 is specified).
- Not applicable here: camera and gesture timing (R03-G19-06), ghost translucency, trails, reversible deformation and
  interpolation between ticks (R03-G19-05), versioned persistence (R03-G19-08), the level catalog (R03-G19-03, stored).
  D3 resource caps: the tier budgets above; device measurement waits for ImplementationLock-100.

### Session 2026-12-26 (clarify; the specify draft's three open points, resolved under owner delegation)

- Q7: Should the motion-echo stack be lifted into VisualCoreScenes now? → A: No. It is built inside Pendulum
  Timeglass's scene target now and lifted (as a `Mesh` builder) when R03-G20-04, Time-Lock Labyrinth's scene, is
  specified and gives a second contract to test the lift against (R03-G18-04 clarify Q13 precedent). Rejected: lift
  now, adopted by one game alone (no second caller to prove the shape; a later reshape would break the baseline twice).
  Testable: the gate adds exactly one VisualCore declaration group, `MeshOutline.glyphShape(_:circumradius:)` (Q6).
- Q8: Is the shown tick an input to the compiler? → A: Yes, an `Int` 0 … H (the schedule's horizon); stills, sweeps
  and records use the focus tick (the synchronizing or contact tick, else the window's first). Rejected: no tick input
  with the pendulums fixed at the focus tick (simpler records, but R03-G19-05's interpolation and R03-G19-06's scrub
  would each need another entry point). Testable: a tick outside 0 … H is refused before any part is built
  (§Input schema), and the records digest is computed at the focus ticks only.
- Q9: Which CI host group runs the scene suites? → A: Group c, where `PendulumTimeglass` already is; `ci-mirror-c` runs
  on the final tree before the scene suites are pushed (after R03-G18-04's suites if those land first, so the mirror
  measures both). Above 432 s the record notes a warning; past 459 s Pendulum Timeglass moves to group e, the
  fallback group R03-G18-04 already plans (created by whichever gate needs it first, dated `ci.yml` comment,
  `ci-mirror-c-r2` and `ci-mirror-e`). Rejected: group b now (unmeasured since 2026-12-11, when its half `b-a` took
  460.4 s); moving before a measurement. No model value changes; the prediction digest `a99cf75d…` stands.

## Product meaning

The player looks at a small machine of time. Up to four pendulums hang from a beam over a straight line; each bob
swings one position per tick and throws a round shadow on the line, where a flat badge marks the spot it must reach.
Behind the line the whole run lies stacked as motion echoes, one bead per tick receding into the past, so the player
sees where every bob will be at every tick; an echo is a ball where the bob moved and a block where it waited. In front
stand the timeglass dials, one per pendulum: a ring of loop slots, tall where that pendulum is held. A rail crosses the
echoes at the shown tick, pointers on the dials show the slot that tick uses, two rails mark the target window, rings
gather the echoes on their marks at the tick of synchronization, and a square frame marks the first touch of two bobs.
Each pendulum carries its own glyph (circle, triangle, square, diamond) on its badge, its dial and its bob. This feature
turns the game's exact truth (level, hold schedule, tick) into the meshes that show it and records every position,
hold and verdict, so what the player sees always matches what the judge decides. The meshes are made in code from the
level's numbers, stay inside a fixed vertex budget on every quality tier, are closed and well formed, and are the same
on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every schedule becomes a scene (Priority: P1)

For any curriculum level, any schedule of its board and any tick of its run, the compiler produces one scene: the bed,
the beam, the marks, the window rails, one dial, one echo stack and one pendulum per pendulum, the cursor, and the
verdict when the run is synchronized or ends in a contact.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target schedules at the focus tick on
every tier and at every tick 0 … H on tier 3, and check the part kinds and counts, the echoes, dials, pendulums,
cursor and verdict against the run and the judgement.

**Acceptance Scenarios**:

1. **Given** a level of n pendulums and a schedule, **When** it is compiled at tick s, **Then** the scene holds
   ground, frame, marks, window, n dials, n echo stacks, n pendulums in pendulum order, the cursor and the verdict when
   `physicalJudge` is synced or contact, each tagged with its kind and index, in that order (8 … 18 parts over the
   curriculum, 18 at most).
2. **Given** a schedule, **When** compiled, **Then** every echo stands at the run's position of its tick, is a box
   exactly when the bob was held during the step into that tick, every dial sector is tall exactly where the pendulum
   is held, and every pendulum hangs at its position of tick s.
3. **Given** one toggle of pendulum k, **When** the scene is compiled again at the same tick, **Then** only dial k,
   echoes k, pendulum k, the verdict and the records may differ; the ground, frame, marks, window, cursor and every
   other pendulum's parts are equal (model: over the 366 witness steps at the window's first tick dial k and echoes k
   change 366 times, pendulum k 343 times, the verdict 159 times, nothing else).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level, both schedules and tier 0 … 3, the batch plan stays within the
"Temporal puzzles" budget of that tier, and the vertex count falls strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 48 draw calls, 4,096 instances; tier 3: 39,321, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, echoes, sectors, glyphs, rails, rings and frames, in the same places.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, an echo, a sector, a glyph or a ring.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed, manifold and
consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid
   (no problem, 0 boundary edges), so every welded edge has exactly two triangles (edges = 3 × triangles ÷ 2).
2. **Given** a run held at every tick (pt-001's target), a swap contact (pt-058's start), the longest run (the fixture
   `r03-g19-wide`: width 24, horizon 120, loop 8) and four pendulums with locks (pt-093's target), **When** compiled,
   **Then** each part is closed and its vertex and triangle counts equal the model's.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, schedule, tick, tier); its digest is the same on the host and both simulators,
and compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 and 26.5; the play
state's fingerprint is unchanged after compiling and drawing; every recorded position, hold, verdict and the
judgement equal the rules'.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a schedule, **When** compiled, **Then** each echoes record equals `PendulumTimeglassRun.readout`'s
   positions and held flags for that pendulum, each dial its slots of the normalized schedule, the readout line
   `readoutHash`, the verdict `physicalJudge`, and the judgement text `judge(level, schedule).canonicalText`
   (`impossible` on a certified-impossible level, whose other records stay physical).

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on both simulators, and the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames captured from the GL renderer.

**Independent Test**: draw 5 curriculum levels (one per band: pt-001, pt-021, pt-041, pt-061, pt-081) at their target
schedules and synchronizing ticks, tier 0, off screen at a fixed size; save each frame as a PNG with its SHA-256; check
coverage with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- One pendulum (20 levels): no contact is possible; pt-011's start (width 3, horizon 3, unsynced) is the curriculum's
  least scene, 8 parts and 1,638 vertices at row 0. 81 of the 100 starts are unsynced and draw no verdict.
- A pendulum held in every slot (pt-001's target `0|0`): the bob never moves; every echo after tick 0 is a box and the
  verdict is `synced:10`.
- A single-tick window (62 levels): one rail.
- A contact by swap (pt-058's start `-|0,1|-`, positions 4, 5 then 5, 4 at tick 1; the only swap among 75 contact
  judgements over the 466 witness settings): no shared position; the square frame stands halfway, at X(4.5) and
  z −0.05 (counterexample 2).
- A contact after the synchronizing tick (pt-049's target: `synced:7`, both bobs on 4 at tick 8): no frame
  (counterexample 3).
- A bob on its mark outside the window or in a contact (`r03-g19-cx-swap` at tick 3: both on their marks while they
  swap): `m` is recorded, the verdict is the contact.
- A `certifiedImpossible` level (`r03-g19-cx-swap`, `r03-g19-cx-repeat`, not in the curriculum): the scene compiles;
  the judgement record is `impossible` and every other record stays physical.
- The longest run (`r03-g19-wide`, horizon 120, loop 8, width 24): 14 parts and 17,831 vertices at row 0 at tick 60.
- A tick past the judgement: the run continues (the readout is always the whole run), so the bobs keep swinging.
- A schedule that is not a board (`PendulumTimeglassPuzzle.isBoard` false: a slot count other than the loop, a hold
  list not strictly ascending or naming no pendulum, a locked pendulum's holds changed) or a tick outside 0 … H:
  refused (FR-R03G1904-012).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame; the
  CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1904-001**: The compiler MUST be a pure function of (level, schedule, tick, tier) returning a scene
  snapshot: the parts in order (ground, frame, marks, window, dials, echoes and pendulums each in pendulum order,
  cursor, verdict when present), each with kind, index, mesh and colour role, plus the records, the readout line, the
  judgement text, the tick, the tier, the detail row used, the vertex and draw-call counts, the bounding sphere and a
  digest. It MUST NOT read time, randomness, GPU state or UIKit.
- **FR-R03G1904-002**: World positions MUST follow one fixed layout for every level (clarification 1): X(x) =
  x − (W − 1) ÷ 2, tick t at z 0.20 − 0.5 t, the present at z 1.0, the dials at z 2.40; the bed MUST hold every
  scene's plan extent.
- **FR-R03G1904-003**: The ground, frame, marks and window MUST be closed parts whose meshes depend on the level and
  detail row only: one bed, one beam, one glyph badge per pendulum on its mark, one rail per distinct window end.
- **FR-R03G1904-004**: Each pendulum MUST have one closed dial part: L sectors, tall exactly in the slots of the
  normalized schedule that hold it, with its glyph in the middle.
- **FR-R03G1904-005**: Each pendulum MUST have one closed echoes part with one echo per tick 0 … H at the run's
  position, a sphere when the bob moved into that tick (and at tick 0) and a box when it was held during the step into
  it (slot (t − 1) mod L), never told apart by colour alone.
- **FR-R03G1904-006**: Each pendulum MUST have one closed part at the shown tick: its shadow on the line under the bob,
  the rod from its pivot, the bob (a sphere when free, a cube when locked) and its glyph tag.
- **FR-R03G1904-007**: The cursor MUST mark the shown tick across the echoes and the slot (tick mod L) on every dial;
  the verdict MUST follow `physicalJudge` only: rings on the marks' echoes at the synchronizing tick, or one square
  frame at the first contact (halfway for a swap), and no part for `unsynced`. The records MUST state every position,
  held flag, slot flag, locked flag, on-mark flag, the verdict, the readout hash and the judgement text
  (clarification 5).
- **FR-R03G1904-008**: Each tier 0 … 3 MUST have a detail row (bevel, sphere, capsule, ring, sector-arc and echo
  segments) and the scene MUST fit that tier's "Temporal puzzles" budget as planned by the shared batch planner. When
  it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if the last
  row does not fit. Parts and shapes are never dropped.
- **FR-R03G1904-009**: Every part MUST pass the shared mesh validation with closure required (no boundary edge,
  non-manifold edge, inconsistent winding or inverted faces), and its vertex and triangle counts MUST equal the shared
  builders' formulas for its shapes.
- **FR-R03G1904-010**: Meshes that depend only on the level and detail row (ground, frame, marks, window) MUST be built
  once per row and reused; a dial and an echoes part MUST be built once per (row, pendulum, slot flags) and a pendulum
  part once per (row, pendulum, position) through the shared `MeshCache`, so a toggle rebuilds at most that pendulum's
  dial, echoes and pendulum part (amendment A5), and a new tick only the pendulum parts whose position changed; the
  cursor and the verdict are built per snapshot (a new tick changes the cursor's mesh, never the verdict's). A probe
  suite MUST print every promised field: per level and schedule the parts, vertices and triangles per row, the records
  digest and the judgement; the pieces table and the rules bound per row; the five still scenes' part counts; the
  counterexample counts; the cache keys over every witness; the step-check counts.
- **FR-R03G1904-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, the readout line and a closing judgement line, and MUST be equal on
  the host, iOS 27.2 and iOS 26.5. A replay (a witness's toggles) MUST give one scene per schedule, equal on a second
  compile. Compiling or drawing a scene MUST NOT change the play state. GPU copies MUST belong to the GL context that
  made them, MUST be released on a memory warning or context loss and rebuilt from the CPU scene, and a failure MUST
  be reported with its reason with nothing partial drawn, through the shared `PartMeshDrawing`; the stills' coverage
  reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G1904-012**: Invalid inputs MUST be refused with a typed error carrying the reason code `r3-g19.scene`, in
  the order "tier" (outside 0 … 3), "tick" (outside 0 … H), then `isBoard`'s checks in its order: "slots" (a slot
  count other than the loop), "slot <s>" (a hold list not strictly ascending or naming no pendulum), "locked <k>" (a
  locked pendulum's holds differ from the start); nothing is built before the checks pass. Every reason that cannot
  fire on valid input (§Reasons that cannot fire) MUST be asserted by a test with its argument.

### Input schema (proposal)

| Field | Type | Range |
|---|---|---|
| `level` | `PendulumTimeglassLevel` | valid: width 2 … 24, 1 … 4 pendulums (amplitude 1 … 4, track on the line, distinct marks on their tracks), loop 2 … 8, at most n − 1 locked, horizon 1 … 120, window 0 ≤ first ≤ last ≤ horizon, budget 1 … 40, start not synced |
| `schedule` | `TimeglassSchedule` | a board of the level (`PendulumTimeglassPuzzle.isBoard`) |
| `tick` | `Int` | 0 … horizon (stills and sweeps use the focus tick: the synchronizing or contact tick, else the window's first) |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: every record is read from the run, the readout and the judgement; no float decides a position,
  a hold, a contact or a verdict. Geometry is placed from those integers.
- Deterministic IEEE 754 arithmetic in the shared builders; the same inputs give bit-equal meshes and digests on the
  host and both simulator runtimes.
- Bounded work: at most 18 parts and 24,535 vertices per scene at row 0 (rules bound); at most 121 echoes per stack and
  8 sectors per dial; a toggle rebuilds at most three cached parts (the toggled pendulum's dial, echoes and pendulum);
  one `MeshCache` of 256 entries (and the default 32 MiB) holds every key of a witness replay on all four rows (at most
  38 keys per row, 152 entries).
- No pseudorandom generator and no hash-seed dependence: no record, digest or part order depends on `Dictionary` or
  `Set` iteration (the level-only builds per row and `MeshCache` are looked up by key only, and `MeshCache` evicts
  the least recently used entry by its own counter, MeshCache.swift:62–63) or on the completion order of the tests'
  parallel sweeps (each result is stored at its index).
- Manifold rules: every part watertight (0 boundary edges after the validation's weld), every edge shared by exactly
  two consistently wound triangles, outward faces; shapes of one part never share a position.
- GL context ownership: the compiler holds no GL object; `PartMeshDrawing` owns the GPU copies of one context
  generation, released on memory warning, teardown or context loss and rebuilt from the CPU snapshot.
- No new GLSL, no asset, no font, no third-party code, no network, purchase, tracking or advertising code.

### Key Entities

- **Scene part**: kind (ground, frame, marks, window, dial, echoes, pendulum, cursor, verdict), index, mesh, colour
  role, records.
- **Scene snapshot**: the parts in order, the records, the readout line, the judgement text, the tick, the tier, the
  detail row, the vertex and draw-call counts, the bounding sphere and the digest.
- **Detail table**: per tier the bevel, sphere, capsule, ring, sector-arc and echo segments (clarification 4).
- **Motion echo stack**: per pendulum the run's positions and held flags of ticks 0 … H (clarification 3).
- **Glyph shape** (lift): the four colour-free outlines by shape index, shared with Color Vaults' `hueGlyph`.
- **Level mesh cache**: the four level-only parts per detail row and a `MeshCache` of dial, echoes and pendulum parts
  keyed by (row, kind, pendulum, slot flags or position).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1904-001**: 100 % of the 100 curriculum levels compile at their start and target schedules at the focus
  tick on tiers 0 … 3 (800 scenes) with the model's part kinds, vertex counts and triangle counts (row 0 total 707,161
  vertices; largest pt-093 target 6,726; least pt-011 start 1,638), and at every tick 0 … H of both schedules on
  tier 3 (1,548 scenes, largest 3,032).
- **SC-R03G1904-002**: 100 % of those scenes fit their tier's budget with no step-down, and for every scene each row
  has strictly fewer vertices than the row before.
- **SC-R03G1904-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G1904-004**: 100 % of recorded positions, holds, slot flags, verdicts, readout lines and judgements equal the
  rules at the start and target schedules of all 100 levels (the model's records digests; `616bd199…` over the 200
  records texts in catalog order, start before target, at the focus tick).
- **SC-R03G1904-005**: 5 pinned scene digests (pt-001, pt-021, pt-041, pt-061, pt-081 at their target schedules and
  synchronizing ticks, tier 0) are equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); replaying the witnesses of
  the five still levels and the three-toggle path to `r03-g19-fx-small`'s solution at tier 3 (29 schedules) gives one
  scene digest per schedule, equal on a second compile; the step check covers all 366 witness steps, and the cache
  over the 100 witnesses meets 1,795 keys per row in total (the other 95 witnesses' scenes are bounded by arithmetic,
  §Replay strategy).
- **SC-R03G1904-006**: 5 stills per runtime drawn off screen through the GL path meet the coverage bounds (≥ 95 %
  covered within 1 px, ≤ 2 % stray) and are kept as PNG evidence with their SHA-256.
- **SC-R03G1904-007**: At least 5 invalid inputs are refused with `r3-g19.scene` (one per reason of FR-R03G1904-012);
  0 changes to the play fingerprint; the 3 counterexamples below are each caught as stated.
- **SC-R03G1904-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted); the host suites pass in their CI group within its limit and the simulator
  suites on both runtimes; device timing waits for the device campaign.

## Model predictions

An independent Python model was written on 2026-12-26 (kept in `.autonomy/private/lead-scripts/g1904`). `ptrules.py`
writes the R03-G19-01 rules again from the run's rule text (its own stepping, contact scan, readout hash, reachable
digest and catalog digest) and reads the committed resource itself (`PendulumTimeglassCurriculum.json`, file SHA-256
`9eb661fdb37f475354071041845024f08129cfcb46c791276fe1d0f02bfa0b75`); `ptfixtures.py` transcribes the ten fixed levels
as data and the values the committed tests pin; `ptscene.py` holds the proposed layout, parts and records and the
shared builders' counts. No repository Swift is imported. Integers only are hashed. Prediction digest of the whole
model output (`python3 .autonomy/private/lead-scripts/g1904/run_all.py`, run from the repository root, `out.txt`):
`a99cf75d3fd26af8873994085d0d3abac64ac01bd12b84add76ab23c589c3f97` (two runs agree).

**Reproduced first** (26 of 26; the model stops if one differs): the ten fixture fingerprints
(PendulumTimeglassLevelTests.swift:33–42); the readout hashes of fx-small's start and solution and the judgement
digests of fx-small (4,096 schedules), cx-swap and cx-after (16 each) (PendulumTimeglassRunTests.swift:39–55); the
catalog digest `1a6bfd92…` (recomputed from the 100 level fingerprints, move counts and target lines, equal to the
stored and the pinned value, PendulumTimeglassCurriculumTests.swift:85); the ten authored digest lines (:831–844). Then
the decoder checks on all 100 entries (ids and positions, no start synced, every target a board that synchronizes,
every witness legal and reaching its target within the budget, the rows exactly the differing toggles, every contrast
the target's first toggle with its stored reason, no certified-impossible entry) and 100 distinct fingerprints. Not
reproduced: the replay digest `325b0a4e…` (PendulumTimeglassReplayTests.swift:102) and the play chain `4a37b57b…`
(PendulumTimeglassPlayTests.swift:49), which hash play-state fingerprints the model does not implement.

**Pieces** (vertices / triangles):

| Row | Bed | Bevelled box (beam, rail, locked bob) | Free bob | Capsule (rod, cursor) | Shadow disc | Synced ring | Square frame | Dial, L = 3 | Dial, L = 8 | Echo sphere | Echo box | Glyph 12-gon / triangle / square, diamond |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 24 / 12 | 380 / 588 | 145 / 264 | 44 / 72 | 52 / 96 | 125 / 192 | 25 / 32 | 252 / 156 | 672 / 416 | 37 / 60 | 24 / 12 | 72 / 44, 18 / 8, 24 / 12 |
| 1 | 24 / 12 | 212 / 300 | 101 / 180 | 44 / 72 | 40 / 72 | 95 / 144 | 25 / 32 | 180 / 108 | 480 / 288 | 37 / 60 | 24 / 12 | 72 / 44, 18 / 8, 24 / 12 |
| 2 | 24 / 12 | 212 / 300 | 65 / 112 | 22 / 32 | 28 / 48 | 65 / 96 | 25 / 32 | 144 / 84 | 384 / 224 | 17 / 24 | 24 / 12 | 72 / 44, 18 / 8, 24 / 12 |
| 3 | 24 / 12 | 92 / 108 | 37 / 60 | 22 / 32 | 20 / 32 | 45 / 64 | 25 / 32 | 108 / 60 | 288 / 160 | 17 / 24 | 24 / 12 | 72 / 44, 18 / 8, 24 / 12 |

**Scenes** (vertices / triangles per row; edges = 3 T ÷ 2):

| Scene | Tick | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|---|
| pt-001 target (still) | 10 | g, f, m, w, d0, e0, p0, c, v (9) | 1,892 / 2,360 | 1,422 / 1,596 | 1,236 / 1,288 | 916 / 788 | synced:10 |
| pt-021 target (still) | 5 | g, f, m, w, d0–d1, e0–e1, p0–p1, c, v (12) | 3,151 / 3,860 | 2,327 / 2,640 | 1,925 / 2,028 | 1,385 / 1,240 | synced:5 |
| pt-041 target (still) | 10 | g, f, m, w, d0–d1, e0–e1, p0–p1, c, v (12) | 3,144 / 4,128 | 2,492 / 3,144 | 1,838 / 2,048 | 1,414 / 1,416 | synced:10 |
| pt-061 target (still) | 5 | g, f, m, w, d0–d2, e0–e2, p0–p2, c, v (15) | 4,864 / 6,300 | 3,566 / 4,368 | 2,812 / 3,180 | 1,956 / 1,928 | synced:5 |
| pt-081 target (still) | 5 | g, f, m, w, d0–d3, e0–e3, p0–p3, c, v (18) | 5,165 / 6,244 | 3,977 / 4,584 | 3,079 / 3,188 | 2,331 / 2,136 | synced:5 |
| pt-093 target (largest) | 9 | g, f, m, w, d0–d3, e0–e3, p0–p3, c, v (18) | 6,726 / 8,084 | 5,150 / 5,868 | 4,040 / 4,148 | 3,032 / 2,732 | synced:9 |
| pt-011 start (least) | 3 | g, f, m, w, d0, e0, p0, c (8) | 1,638 / 2,228 | 1,198 / 1,512 | 982 / 1,144 | 682 / 676 | unsynced |
| rules bound | — | 18 parts | 24,535 / 36,488 | 22,547 / 33,876 | 15,477 / 9,688 | 14,233 / 8,036 | — |

Kinds: g ground, f frame, m marks, w window, d<k> dial k, e<k> echoes k, p<k> pendulum k, c cursor, v verdict. The
rules bound is the scene of every part at its largest vertex count under the rules (amendment A1); its largest part is
one echo stack, 4,477 vertices at rows 0 and 1 (121 spheres) and 2,904 at rows 2 and 3 (121 boxes). Its triangle
column gives that scene's triangles, not a triangle maximum: at rows 2 and 3 a sphere echo has fewer vertices (17)
but more triangles (24) than a box (24 / 12), so a scene whose bobs all move can hold up to 15,496 and 13,844
triangles there (the per-part triangle maxima) with fewer vertices. No tier budget counts triangles, and the memory
bound is row 0's, where the sphere echo has the most of both.

| Fixture scene | Tick | Parts | Row 0 | Row 3 | Records digest | Judgement |
|---|---|---|---|---|---|---|
| `r03-g19-fx-small` start | 6 | 15 | 5,304 / 7,232 | 2,276 / 2,500 | `295620c3…` | `contact:6:0,1` |
| `r03-g19-fx-small` solution | 11 | 15 | 5,498 / 7,200 | 2,470 / 2,516 | `1818e8ca…` | `synced:11` |
| `r03-g19-cx-swap` start | 3 | 12 | 2,987 / 4,188 | 1,225 / 1,316 | `a48d2960…` | `impossible` |
| `r03-g19-cx-after` solution `1\|0` | 3 | 12 | 3,060 / 4,132 | 1,298 / 1,292 | `fc1ef2b1…` | `synced:3` |
| `r03-g19-wide` start (longest run) | 60 | 14 | 17,831 / 26,544 | 7,987 / 10,196 | `0f5fc4f6…` | `unsynced` |

- Proposed records text of fx-small's solution at tick 11 (the scene digest text without its header and mesh digests;
  its SHA-256 is the records digest `1818e8ca6264251bba62b99c145d9be202665db49b565b29588f08f3dcbb8278`; the readout
  line is the committed pin of PendulumTimeglassRunTests.swift:43):

  ```text
  ground 0 11,3,16
  frame 0 11
  marks 0 8,4,10
  window 0 8,16
  dial 0 0000
  dial 1 0001
  dial 2 0011
  echoes 0 7,8,9,8,7,6,5,6,7,8,9,8,7,6,5,6,7|0000000000000000
  echoes 1 5,4,5,6,6,5,4,5,5,6,5,4,4,5,6,5,5|0001000100010001
  echoes 2 8,9,10,10,10,9,8,8,8,9,10,10,10,9,8,8,8|0011001100110011
  pendulum 0 7,8m
  pendulum 1 5,4m
  pendulum 2 9,10m
  cursor 0 11,3
  verdict 0 synced:11
  readout 3adfb972f8e119137762fd652ec79c70f4589e871edc9e9874b93f925b831ec8
  judgement synced:11
  ```

  The cx-swap start at tick 3 reads `echoes 0 3,2,1,2,3,4,5,4|0000000`, `echoes 1 4,3,2,1,0,1,2,3|0000000`,
  `pendulum 0 3,2m`, `pendulum 1 2,1m`, `verdict 0 contact:3:0,1s@3` and `judgement impossible` (records digest
  `a48d296086bd071b35d5f40999b7281daf0a9c6459f97dbd1c224bbccce029c1`). The scene digest of each is its records text
  with the header "pt-scene 1\n<tier> <detail row>\n" and every part's mesh digest inserted; it is unknown until the
  Swift compiler runs (mesh digests hash binary64 bit patterns) and is pinned by the RECORD rule.
- Still records at the targets (the model's records text, for the tests): pt-001 `ground 0 4,1,10`, `marks 0 1`,
  `window 0 10,10`, `dial 0 11`, `echoes 0 1,1,1,1,1,1,1,1,1,1,1|1111111111`, `pendulum 0 2,1m`, `cursor 0 10,0`,
  `verdict 0 synced:10` (records digest `c14dd812743250d8a28586d89b32e23d237a1e18b58a7ab5f1553395927ced35`); pt-021
  `8b1dd4bb…`, pt-041 `ddfab9a5…`, pt-061 `f443e5da…`, pt-081 `a22dc984…`. The model's output lists every value.
- Totals over the 800 scenes: rows 0 … 3 sum 707,161, 535,273, 424,769 and 312,833 vertices; parts per scene 8 … 18;
  119 of the 200 start and target scenes draw a verdict.
- Bounds: lowest y 0 exactly (the bed's bottom), highest y 1.96 (the beam's top); plan extent the bed's rectangle. The
  bounding sphere is `MeshBounds.sphere(enclosing:)` of the positions.
- Witness cache: over the 466 witness settings at their focus ticks, 1,795 distinct dial, echoes and pendulum keys per
  row in total (pt-081 and pt-100 the most, 38 each); the largest cached curriculum part is 27,136 GPU bytes by
  `MeshCache`'s own measure.
- Step-down seam: the largest scene at tier 0 with a test budget of 5,000 vertices steps to row 2 (4,040); with 3,000
  it is refused `.budget(tier: 0, vertices: 3,032)`.
- Scene digests: unknown until the Swift compiler runs; pinned by the RECORD rule after two agreeing host runs and
  reproduced bit for bit on iOS 27.2 and 26.5.

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of toggles gives a sequence of schedules; each scene is recompiled from them, so a
  replay shows the same scenes (one digest per schedule); the cache keeps dial and echoes parts per (row, pendulum,
  slot flags) and pendulum parts per (row, pendulum, position). Tested subset (each test under 30 s): the witnesses of
  the five still levels (pt-001 2 toggles, pt-021 2, pt-041 3, pt-061 4, pt-081 9: 25 schedules) and the three-toggle
  path from fx-small's empty start to its solution (4 schedules) are compiled at tier 3 at their focus ticks twice each
  and compared whole, with one digest per schedule (29 schedules); the step check (at the window's first tick, only
  the toggled pendulum's dial, echoes and pendulum, the verdict and the records may change) runs over all 366 witness
  steps; the cache is checked against `compile` on all four rows for the five still levels and `r03-g19-wide`, and the
  1,795 keys are counted over all 100 witnesses. **Bound for the other 95 witnesses (441 schedules):** each schedule is
  reached through the same `PendulumTimeglassRun.applied` (checked on all 366 steps); `compile` is a pure function of
  level, schedule, tick and row (no clock, randomness or shared mutable state; equality on a second compile holds
  wherever it is run, 29 of 29), so a second compile can differ only through state the compiler does not have; the
  counts and records of all 800 start and target scenes are pinned by the sweep's digests; and the probe runs the
  cache over every witness to 1,795 keys (`probe-r2`). The cost of running them all is measured at implement and
  printed; the subset stays the test.
- **Response to invalid action**: a toggle of a locked pendulum, an unknown pendulum or a bad slot, a stale tick and a
  toggle past the budget are refused by the rule kernel (R03-G19-01, `ActionRejected`, PendulumTimeglassPlay.swift:51);
  the scene shows the unchanged schedule. A schedule that is not a board or a tick outside the run is refused by the
  compiler (FR-R03G1904-012) with `r3-g19.scene` and the first failing reason; nothing is built before the checks
  pass, so nothing partial is returned.
- **UI behaviour**: this feature has no controls; it provides the picture that R03-G19-06 makes touchable (the dials
  are the hold controls, the cursor the time scrubber). The scene carries no text; the colour-free descriptions are
  the run's (`describe`, Run.swift:313, :332).
- **Limits**: at most 4 pendulums, 4 dials of at most 8 sectors, 4 echo stacks of at most 121 echoes, 2 rails, 4
  synced rings or 1 frame; at most 18 parts, so 18 draw calls and 18 instances (one draw item per part,
  `SceneRowPlan`) within the family's 48 and 819 (tier 3); at most 24,535 vertices at row 0.
- **Memory**: a snapshot holds at most the rules bound, 24,535 vertices and 36,488 triangles at row 0 (at 64 bytes per
  CPU vertex and 12 per triangle about 2.0 MB; the largest curriculum scene about 0.53 MB). The level-only parts hold
  at most 1,302 vertices and 1,852 triangles at row 0 over the curriculum; a cached part is at most 230,384 GPU bytes by
  `MeshCache`'s measure under the rules (an echo stack of 121 spheres), 27,136 in the curriculum, and the cache's
  32 MiB byte cap bounds the rest. GPU copies are released on a memory warning (FR-R03G1904-011).
- **Accessibility**: pendulum identity, free or locked bobs, moving or held ticks, held slots, synchronization and
  contact are told apart by shape, count and place (glyph circle, triangle, square or diamond on badge, dial and bob;
  sphere or cube bob; sphere or box echo; tall or low sector; rings or a square frame), never by colour alone; this
  feature has no controls or text; Reduce Motion is honoured by R03-G19-05 and R03-G19-07, since this scene has no
  clock.
- **Portability**: no new GLSL; the shared mesh program (`MeshRenderer`, MeshRenderer.swift:31–66, expanded under
  `#version 300 es`, ShaderLibrary.swift:71) already compiles on both simulator runtimes. Its resource use stays far
  inside the GLSL ES 3.00 minimums: 3 vertex attributes (of 16), 3 `mat4` vertex uniforms (12 of 256 vectors), 5
  fragment uniforms (5 of 224 vectors), 3 varyings (of 15 vectors) and 32-bit indices (`GL_UNSIGNED_INT`, core in
  ES 3.00, :175); the largest part has 4,477 vertices. This gate adds no uniform, attribute or shader stage. The
  prompt's GLSL ES 3.00 work (ghost echoes, trails, reversible deformation, emission, the tick interpolation, their
  precision and uniform budgets and their compile on both runtimes) is R03-G19-05's and is specified there.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network, purchase,
  tracking or advertising code.

## GL-still acceptance (code-only procedural art)

- Stills: pt-001, pt-021, pt-041, pt-061 and pt-081 (the first level of each band) at their target schedules and
  synchronizing ticks, tier 0, drawn off screen at 256 × 256 through `RenderHost.renderOffscreen` (RenderHost.swift:499)
  with the shared Lambert `MeshRenderer` of `PartMeshDrawing`, clear black, and `SphereFraming.authoredCamera` of the
  scene's bounding sphere. The scenes span widths 4 … 19 and horizons 5 … 10. The authored camera stands 2.2 r from
  the centre with a field of view of π/3 (SphereFraming.swift:6), so 256 px span about 2.54 r at the centre's
  distance, 100.8 ÷ r px per world unit: about 20.8 for pt-001 (r 4.853) down to 9.8 for pt-081 (r 10.270, the plan
  step's scratch radii, research D1). An echo (0.20 … 0.24) spans about 2.0 … 5.0 px (a box echo of pt-081 1.96 px),
  a rod (0.06) 0.59 … 1.25 px and the cursor (0.05) 0.49 … 1.04 px.
- Colour roles (linear RGBA, proposal): ground (0.16, 0.17, 0.22, 1), frame (0.55, 0.50, 0.42, 1), marks (0.92, 0.90,
  0.80, 1), window (0.70, 0.70, 0.76, 1), dials (0.80, 0.66, 0.40, 1), echoes (0.50, 0.62, 0.86, 1), pendulums (0.96,
  0.80, 0.50, 1), cursor (0.90, 0.90, 0.95, 1), verdict (1.00, 0.96, 0.80, 1). Ghost translucency, trails and
  emission are R03-G19-05's.
- Evidence: the test prints `PROBE still <id> <runtime> sha256=<hex>` for the PNG bytes (`StillImageEncoder`,
  StillImage.swift:86); with `TEST_RUNNER_VC_WRITE_STILLS` exported as the absolute path of the runtime's folder it
  writes the PNGs, committed under `docs/apps/pendulum-timeglass/stills/{ios27,ios26}/` (10 files). Coverage uses the
  shared `ProjectedCoverage` of the same meshes and camera (≥ 95 % covered within 1 px, ≤ 2 % stray). These are real GL
  frames from iOS 27.2 and 26.5 simulators, not mock-ups; simulator frames are never device evidence.

## Counterexamples (real cases the compiler must catch)

Each was found on the model over the committed curriculum (2026-12-26); the scene tests reproduce them on the Swift
compiler.

1. **A held echo read from the wrong slot.** At pt-001's witness schedule `0|-` (after its first toggle), the step from
   tick 0 to 1 uses slot 0, which holds pendulum 0, so echo 1 is a box and the bob stays on 1. A compiler that reads
   the held flag of tick t from slot t mod L (slot 1, empty) would draw a sphere there and a moved bob that did not
   move. Over the 466 witness settings 3,175 of the 8,529 echo readings of ticks 1 … H differ between the two slot
   rules; the proposal follows `TimeglassTick.held` (slot (t − 1) mod L) only.
2. **A contact by swap.** At pt-058's start `-|0,1|-` the bobs stand on 4 and 5 at tick 0 and on 5 and 4 at tick 1:
   `contact:1:0,1` with no shared position. A compiler that marks contacts only where two bobs share a position would
   draw no frame and leave the failure unexplained; the proposal draws the square frame halfway (record
   `contact:1:0,1s@9`). It is the only swap among the 75 contact judgements over the witness settings.
3. **A contact after the synchronization.** At pt-049's target `0,1|0,1|0,1|0` the run is `synced:7` and both bobs
   stand on 4 at tick 8. A compiler that marks every contact of the readout (`TimeglassTick.contact`) would put a
   contact frame on a won level; the proposal follows `physicalJudge` only (rings at tick 7, no frame). One of the 100
   targets has such a later contact.

## Impossible states

A part with an index outside the pendulums; a scene whose parts disagree with the level's counts; an echo off the
run's position of its tick, a box echo on a tick the bob moved into, a sphere echo on a held tick; a dial sector tall
where the schedule does not hold the pendulum; a pendulum part whose position, bob shape or glyph disagrees with the
tick, the locked list or its index; a cursor off the shown tick or its slot; synced rings on an unsynchronized run, a
contact frame on a synchronized one, or a verdict other than `physicalJudge`'s; a readout line other than `readoutHash`;
a judgement text other than `judge`'s; a schedule that is not a board; a tick outside the run; a scene above its tier's
budget; a mesh with boundary edges; a scene digest that differs between platforms for the same inputs.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument | Test (proposal) |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 24,535 at row 0 < 39,321 (tier 3) | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 focus scenes and 1,548 tick scenes compile closed | `everyCurriculumLevelCompiles`, `everyTickCompiles`, `everyPartIsClosed` |
| `flatPrism` / `extrusion` refusals (bed, badges, tags) | 4, 3 or 12 distinct points of positive area; depths 0.10, 0.04, 0.03 > 0 | `marksAndDialsShowTheGlyphs` |
| `sectorRing` refusals | L ≥ 2 sectors, heights 0.06 and 0.18 > 0, share 0.8, first spoke 0, 0 < inner 0.22 < outer 0.40 | `dialsFollowTheSchedule` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.05, 0.12, 0.22 > 0; segments ≥ 2; finite centres | `echoesFollowTheRun`, `pendulumsHangAtTheTick` |
| `bevelledBox` clamp | bevels 0.03 < 0.06, 0.015 < 0.02, 0.06 < 0.18; the echo box radius 0 | `pendulumsHangAtTheTick` |
| `Mesh.capsule` refusals | radii 0.03, 0.025 > 0; segments ≥ 2; rod length ≥ 1.22, cursor length ≥ 2.2 > 0 | `pendulumsHangAtTheTick`, `cursorMarksTheTick` |
| `Mesh.band` refusals | 0 ≤ inner 0 or 0.16 < outer 0.21 or 0.24; bottom < top; segments ≥ 4 | `verdictFollowsThePhysicalJudge` |
| `glyphShape` refusal (lift) | circumradius 0.30, 0.16, 0.10 finite and > 0 | `glyphShapeMatchesHueGlyph` |
| `Mesh.merged` `.budget`; empty merge | largest part 4,477 vertices and 21,780 indices (an echo stack, rules bound, row 0) within `MeshBudget.default`'s 262,144 and 1,572,864 (MeshBuilder.swift:13); every merge has at least one shape (n ≥ 1, H ≥ 1) | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 18 items, each a valid mesh | `everySceneFitsItsTier` |
| cache eviction on a witness replay | ≤ 38 keys per row × 4 rows = 152 < 256 entries; ≤ 152 × 27,136 = 4,124,672 bytes < 32 MiB | `sceneCacheEvictsOldestPastItsCap` (cap seam 4) |
| `cacheFailure` (`.mesh` through `MeshCache`) | the cached builders' refusals above cannot fire | `cacheEqualsCompileAndCountsPartBuilds` |

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared prism,
extrusion, sector ring, dial mark, sphere, bevelled box, capsule, band, merge, validation, bounds, cache and
batch-planning functions and the shared scene helpers (`SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`,
`ProjectedCoverage`, `PartMeshDrawing`, `MeshCache`, the lifted `MeshOutline.glyphShape`), not copy them. It is also
rejected if `PendulumTimeglass` already holds a scene compiler (it does not: `PendulumTimeglass/` holds `Core/` and
`CoreTests/` only, checked 2026-12-26), if it adds a private copy of the coverage mask, the part drawing, the cache, a
glyph outline or a sector ring, reuses another game's scene types, or keeps a private helper another game would copy
instead of lifting it to VisualCore (the glyph shape is lifted, clarification 6; the echo stack is clarify Q7); the
positions, holds, contacts and verdicts come from `PendulumTimeglassRun`, never a second rule.

Identity: sharing the glyph shapes and the sector ring with Color Vaults shares outlines, not the picture. Color Vaults
shows hexagonal chambers, hue beacons and gate rings of colour tiles; Pendulum Timeglass shows hanging pendulums over a
line, their shadows, a receding stack of motion echoes over the run, timeglass dials of hold slots and the rails of the
target window. Time-Lock Labyrinth (R03-G20) shares the fixed-step timeline and the contact rule but has no scene, and
its traveler, gates and sentinels on a grid are another mechanic. This gate adds no shader; the shader signature is
R03-G19-05's.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (each through `python3 scripts/migration_ledger.py run-check --gate R03-G19-04 --name <name> --
  <argv>`, relative paths, no shell; final argvs in the plan's §Run-checks, which is the complete list; this table
  names the core ones); `<base>` is the clarify commit or the newer commit of the plan's base rule:

| Name | Argv |
|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PendulumTimeglass Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineHueGlyphTests.swift` |
| `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshOutlineGlyphShapeTests\|MeshOutlineHueGlyphTests'` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` |
| `api` | `python3 scripts/check_public_api.py` |
| `cv-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` |
| `po-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` |
| `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests --skip PendulumTimeglassPinSetTests` |
| `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassPinSetTests` |
| `probe-r2` | as `probe` (phase 2, through the compiler) |
| `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests PendulumTimeglassExperienceTests --result-name r03g1904-sim-27` |
| `sim-26` | as `sim-27` with `sim-26.5` and `r03g1904-sim-26` |
| `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassStillTests --result-name r03g1904-stills-27` (exported `TEST_RUNNER_VC_WRITE_STILLS`, never in the argv) |
| `stills-26` | as `stills-27` with `sim-26.5` and `r03g1904-stills-26` |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1904-pt-api.txt --update` |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests.probeCompileTimeOfTheLargestLevel` |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` (the group c filter of ci.yml:316 at that commit; past 459 s the plan's fallback rows `ci-mirror-e` and `ci-mirror-c-r2`, clarify Q9) |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `docs` | `python3 scripts/validate_docs.py` |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) |

  The pipe characters inside the filters are regular-expression alternation inside one quoted argument (the table
  escapes them), not shell pipes. The reference regression (`reference-1`, `reference-2`) runs because the lift
  changes VisualCore (CLAUDE.md rule 13); without a VisualCore change it would not. A rerun after a failure or a change
  takes the next free `-rN` of its stem; the RECORD runs are `host-scene`, `host-scene-a2`, then `-a3` …
  (`host-scene-r2` is the run with the pins); a phase-1 probe rerun is `probe-a2` …; after any edit of the scene tests
  once pinned, the next free `host-scene-rN` and `pin-set-rN` run before the seal. `script-tests-a/b/c` take
  run-check's `--timeout 900`.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned scene digests), independent replay proof (the 29-schedule replay subset equal on a
  second compile, the other 95 witnesses bounded by arithmetic, and the Swift records equal to the independent model's
  records digests, `616bd199…` over the 200 curriculum scenes), simulator xcresult, the GL stills (PNG with SHA-256,
  iOS 27.2 and 26.5; the final look is R03-G19-05's). Signed device samples belong to the device campaign after
  ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassScene.swift`: part kinds, colour roles,
  records, detail table, errors, snapshot.
- `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift`: the layout, the parts,
  the compiler and its cache (on the shared `MeshCache`).
- `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift`: host tests and the
  `PendulumTimeglassPinSetTests` suite of `pin-set` (the 800-scene and 1,548-tick sweeps, records, closure, cache,
  refusals, counterexamples, replay subset, digests).
- `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneProbeTests.swift`: the non-failing
  probe.
- `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/PendulumTimeglass/ExperienceTests/PendulumTimeglassStillTests.swift`: stills (iOS
  only).
- `docs/apps/pendulum-timeglass/stills/<runtime>/pt-001.png` … `pt-081.png`: the GL stills (10 files).
- The lift (clarification 6): `MeshOutline.glyphShape` added to
  `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift` (with `hueGlyph` forwarding to it) and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineGlyphShapeTests.swift`; edits to
  `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md`. Color Vaults' and Photon Orchard's sources
  are not edited.
- Edits: `Packages/ExperiencesRound03/Package.swift` (the targets `PendulumTimeglassScene`,
  `PendulumTimeglassExperience`, their test targets and library products); `.github/workflows/ci.yml` only if the
  mirror rule of clarify Q9 moves Pendulum Timeglass to group e; `README.md` and `docs/automatedtesting.md`.

## Assumptions

- The scene fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the scene's bounding
  sphere; the thinnest shapes span about 0.5 … 1.2 px over the five stills (the cursor 0.49 px and a rod 0.59 px in the
  widest, pt-081, width 19); coverage compares the GL frame with the CPU projection of the same meshes, so sub-pixel
  shapes count on both sides alike.
- The shared Lambert part drawing is enough to prove geometry; ghost translucency, motion trails, reversible
  deformation, emission, bloom and the interpolation between ticks are R03-G19-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
- The curriculum facts and counts above were computed by the model from the stored curriculum and the committed rule
  text and are re-checked by the planning probe; the Swift values are the evidence.
- **Traceability:** builds on R03-G19-01 (rules), R03-G19-02 (witnesses and replay) and R03-G19-03 (the curriculum),
  all pass; its shape follows R03-G18-04 (the latest scene specify), R03-G17-04 (the latest executed scene compiler,
  converged, close pending) and R03-G16-04 (pass).

## Open points for clarify

All three were resolved at clarify (2026-12-26): Q7 (motion-echo stack), Q8 (shown tick), Q9 (CI group).
