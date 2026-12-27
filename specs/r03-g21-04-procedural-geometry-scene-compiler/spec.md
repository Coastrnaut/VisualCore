# Feature Specification: R03-G21-04 — Phase Garden: procedural geometry scene compiler

**Feature Branch**: `r03-g21-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented; close pending (reconciled 2026-12-26 with the installed code, tasks.md §Reconcile amendments)

**Ledger gate**: R03-G21-04 (migration ledger, game feature of experience R03-G21) · FR-R03G2104-###,
SC-R03G2104-###, T-R03G2104-###

**Input**: the archived R03-G21-04 `/speckit-specify` prompt (round3.md line 22706) with the canonical overrides of the
invocation. Feature contract: "Generate all mesh geometry in code with bounded vertices, manifold rules and context
ownership." Product intent: "Bring three time-shifted flowers into bloom at the same instant." Hero art: "overlapping
spectral petal states form temporal mandalas; Deterministic timeline buffers, ghost trails, reversible deformation
shaders." Math foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and hash canonical state."
Solver basis: "bounded time-expanded search with cycle memoization." Math basis of this game (R03-G21-01, committed): a
level has 2 … 4 flowers, each a cycle (period) of 3 … 12 ticks, a start phase below it and a stamina of 0 … 6 lone
blooms; 0 … 12 pollen links (from, to, nudge 1 … 3; sorted, no self link, no pair twice); a gust loop of 2 … 8 slots
(0 calm, k a gust on flower k − 1); the locked slots (never every slot); a hold of 0 … 6; a horizon of 1 … 120 ticks
and an edit budget of 1 … 40 (PhaseGardenLevel.swift:142–248). The puzzle state is a `GustLoop` (:94). The run
(PhaseGardenRun.swift header and `run`, :398): tick 0 holds the start phases; the step from t to t + 1 adds 1 to every
phase and 1 more to the flower gusted by slot t mod L; flowers at their period bloom in index order; the cascade gives
every link of a bloomed source whose target has not bloomed its nudge, which may bloom the target too; every bloomed
flower resets to 0 (excess growth is lost); when fewer than n flowers bloomed, each bloomed flower's lone count rises.
The judgement (`scan`, :449): the first tick T on which all n flowers bloom is the sync; T + hold past the horizon is
`unsynced`; a lone bloom above stamina before the sync or within its hold is `wilted(t, f)` (lowest index); T + hold
with no wilt is `synced(T)`; no sync is `unsynced`; `judge` (:154) says `impossible` on a `certifiedImpossible` level.

**Source provenance**: the archived specify prompt of R03-G21-04 (`python3 scripts/planning_index.py prompt --feature
R03-G21-04 --stage specify`); the R03-G21 design in `docs/archive/planning/rounds/round3.md` §21 (heading at line
22403; renderer: "The renderer consumes immutable snapshots and interpolates between previous and current tick"; GLES3
pipeline: "Rebuild resources after EGL context loss from CPU scene descriptor"; the shared pipeline line at :1088:
"motion trails, reversible shader deformation and ghost snapshots"); `docs/catalog/experience-catalog.json` (R03-G21,
family "Temporal puzzles", premium, code at line 14228, design `geometry` "motion trails, reversible shader deformation
and ghost snapshots", controls "Edit events in a short loop to produce a future alignment"); R03-G21-01 (level, run,
play, puzzle), R03-G21-02 (solver, board rule, replay) and R03-G21-03 (compiler and the stored 100-level curriculum
`PhaseGardenCurriculum.json`, file SHA-256 `5e8d5e20…`, catalog digest `4bc24892…`), all recorded pass (commits
2ba888512, 65d21c83a, 3e5732f59); the scene compilers of Pendulum Timeglass (R03-G19-04, the closest pattern, recorded
2026-12-26), Photon Orchard (R03-G17-04) and Color Vaults (R03-G16-04) as the pattern; the shared geometry of
VisualCoreScenes (R03-F04 geometry, R03-F06 batching) and the shared drawing of VisualCoreRendering. Facts were checked
read-only at commit `290b8a8d2`; every count below comes from the specify draft's independent model (§Model
predictions) over the committed resource and is re-computed at plan.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds targets to `Packages/ExperiencesRound03` for
  experience R03-G21 only. It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no
  presenter, registration, `project.yml` link or `xcodegen generate`: Phase Garden becomes a registered candidate with
  linked products at R03-G21-10 and is integrated at X-R03-G21. The experience is premium; entitlement comes from the
  shared purchase controller, and nothing in this feature touches it. No advertising of any kind. The source's price,
  "no IAP" and device-campaign text is ignored.
- **No new renderer and no GL context in the compiler.** The scene compiler is pure CPU code. Geometry is drawn through
  the existing OpenGL ES → ANGLE → Metal path with the shared adapters of VisualCoreRendering; this feature draws its
  meshes with the shared Lambert part drawing only, to prove the geometry. The overlapping spectral petal states (ghost
  translucency), trails' glow, reversible deformation, emission and the tick-to-tick interpolation (the visual
  signature) belong to R03-G21-05 and later; so does the curriculum's variety record (`petalGlow`, `ghostTrail`,
  `swayPace`, outside every digest), which the scene compiler does not read.
- **Device-only items:** none in this gate (frame time and memory on D1–D3 belong to the device campaign after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability):**
  - R03-G21-01 (pass): `PhaseGardenLevel` (Level.swift:142; `flowerCount` :319, `linkCount` :324, `freeSlots` :330,
    `startGusts` :337, `fingerprint` :294), `GustLoop` (:94; `gust(atTick:)` :107, `line` :114), `GustEdit` (:124),
    `BloomTick` (Run.swift:61: phases, bloom list in cascade order, lone counts), `BloomJudgement` (:83;
    `canonicalText` :95), `BloomReadout` (:112), `PhaseGardenRun.ticks` (:138), `readout` (:145), `judge` (:154),
    `physicalJudge` (:163), `moves` (:172), `applied` (:188), `readoutHash` (:289), the colour-free descriptions
    (`describe` flower :340, tick :361), `PhaseGardenAction` and `ActionRejected` (PhaseGardenPlay.swift:31, :53).
  - R03-G21-02 (pass): `PhaseGardenPuzzle.isBoard` (PhaseGardenSolver.swift:266: exactly `loop` values, each 0 … n,
    every locked slot equal to its stored gust, checked in that order), `PhaseGardenSolver.solve`
    (PhaseGardenSolver.swift:160) and `PhaseGardenReplay.verify` (PhaseGardenReplay.swift:81); a witness is a list of
    `GustEdit`s, so a replay is a list of gust loops (FR-R03G2104-011).
  - R03-G21-03 (pass): `PhaseGardenCurriculum.load()` (PhaseGardenCurriculum.swift:616) with 100 entries
    (`PhaseGardenCurriculumEntry` :421: `level` :438, `target` :440, `moves` :442); the scenes of this feature are
    compiled from them.

## Lessons applied up front

Taken from the executed scene-compiler gates R03-G16-04, R03-G17-04 and R03-G19-04 (all recorded) and from R03-G18-04:

- **Contract compile first.** Before any agent drafts, the lead compiles the contract's declarations (near-real or
  trivial bodies, the test-side fixture API and the probe's helpers) in a scratch copy outside the repository and
  counts its public declarations there; the frozen name list is the compiled one.
- **README facts named exactly as the code names them.** The README row is written from the installed part-kind raw
  values (`ground`, `loop`, `pollen`, `flower`, `trail`, `cursor`, `verdict`) and the installed suite names,
  copied, never paraphrased.
- **Still tests run only on the simulators.** The still suite lives in the iOS-only experience test target (as
  `PendulumTimeglassStillTests` in `PendulumTimeglass/ExperienceTests`); it is never counted in a host run, a CI host
  group or a `ci-mirror`; its evidence is `stills-27-x` (iOS 26.5 at X-R03-G21).
- **Pin-set suite name unique.** `PhaseGardenCoreTests` already holds `PhaseGardenCurriculumPinSetTests`
  (CoreTests/PhaseGardenCurriculumPinSetTests.swift); this feature's pin-set suite is `PhaseGardenScenePinSetTests`, and
  every `--filter` in §Exit gates is checked against both names so no filter matches the other suite by accident.
- **CI group time planned.** `PhaseGarden` is in the `round03-host-tests` group c filter of `.github/workflows/ci.yml`
  (:316), whose latest local mirror took 397.6 s (`R03-G21-03.ci-mirror-c`, exit 0, 2026-12-26) of 540 s. Pendulum
  Timeglass's scene suites raised group c from about 350 s to 465.4 s and moved it to group e (ci.yml:329–333; group
  e's mirror 143.3 s, `R03-G19-04.ci-mirror-e`). `5063511ad` then moved Time-Lock Labyrinth from
  group c to group e. Group c took 455 s with Phase Garden's scene suites, and the game moved to the new group g (150 s)
  instead; the move rule is clarify Q4.
- **Run-check argument lists only.** Every run-check is `python3 scripts/migration_ledger.py run-check --gate
  R03-G21-04 --name <name> -- <argv>` with an argument list, relative paths, no `bash -c`, no pipe, no `<…>`
  placeholder left at implement; a stills folder is exported, never in an argv.
- **Reasons that cannot fire are listed.** Every refusal that valid input cannot reach is named with its argument in
  §Reasons that cannot fire and asserted by a named test (FR-R03G2104-012).
- **Predict from the committed code, not by hand.** Every count here comes from the shared builders' committed vertex
  and triangle formulas, transcribed in the model; a phase-1 probe re-measures every piece and the rules bound from the
  Swift builders before the compiler exists.
- **Pins and probes (RECORD rule).** Each pinned scene digest starts as "RECORD", which the digest test skips without
  failing while it prints `PROBE scene-digest <id> <hex>`; the value is written in only after two agreeing exit-0 host
  runs and must then hold bit for bit on the host and iOS 27.2 here and on iOS 26.5 at X-R03-G21; a probe suite prints
  every promised field of FR-R03G2104-010 and counts its lines against the list, and the lead compares them with the
  model's `probe.txt`; a sealed gate never holds "RECORD" (`pin-set`).
- **No wall-clock assertion; short tests.** Compile times are printed as probes; no walk is repeated, but tests that
  wait for the shared sweeps report up to 112.1 s (`host-scene-r2`; research §Measurements at implement); the replay
  test runs a named subset and the rest is bounded by arithmetic (§Replay strategy).
- **Fixtures are not shared across test targets.** The ten fixed levels of `PhaseGardenTestFixtures.swift` (:59–137)
  are internal to `PhaseGardenCoreTests`; the scene tests rebuild the ones they use (`r03-g21-fx-small`,
  `r03-g21-cx-wilt` for `impossible`, `r03-g21-locked`, `r03-g21-wide`) as literals and pin their fingerprints against
  R03-G21-01's.
- **API baseline with the source; install window.** Any lift (clarify Q1, Q2) is committed with its tests, its baseline
  lines and the adopters' unchanged pins. `docs/api/visualcore-public-api.txt` holds 6,557 lines at analyze (a one-line
  header and 6,556 declarations; R03-G16-06 added five); the totals are re-read at the install and the reviewed diff
  must equal the contract's lines (measured: 6,560 declarations at `f622e65c3`, +4 / −0). A lift is installed only while
  no other chain compiles `Packages/VisualCore` or `Packages/ExperiencesRound03` (`pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing).
- **Documented declarations, exact counts.** PhaseGarden held 212 public declarations before this gate, 0 undocumented
  (`python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden`, 2026-12-26). The plan's
  contract lists every new public declaration so the count after implement is predicted exactly and checked
  (`documented-decls`: 286, 0 undocumented); the script counts equal lines of one target once.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

These were decided under the owner's standing delegation, starting from the recommended option. Every count was
computed by the specify draft's independent model (§Model predictions), which first reproduces the two readout hashes
pinned by the committed run tests and the curriculum's stored judgements. Facts of the shared code used below:

- `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58) and `Mesh.extrusion(outline:depth:caps:)`
  (MeshShapes.swift:160): n outline points give 6 n vertices and 4 n − 4 triangles (caps on). `Mesh.sphere`
  (MeshPlacement.swift:121): 4 g² + 1 vertices, 8 g² − 4 g triangles, g ≥ 2. `Mesh.capsule(from:to:radius:segments:)`
  (MeshPlacement.swift:144): 4 c² + 2 c + 2 vertices, 8 c² triangles. `Mesh.bevelledBox` (MeshShapes.swift:366) with a
  bevel below half its smallest side: 6 (2 b + 2)² − 4 vertices, 12 (2 b + 1)² triangles; with radius 0 a plain box of
  24 and 12. `Mesh.dialMark` (MeshPlacement+DialMark.swift:23) is that sphere when adjustable and that bevelled cube
  when fixed. `Mesh.band` (MeshPlacement.swift:77): inner 0 a disc of 2 (s + 1) + 2 vertices and 4 s triangles; with a
  hole 5 (s + 1) vertices and 8 s triangles (s clamped to 3 … 256, so 4 gives a square frame).
  `Mesh.sectorRing(around:inner:outer:heights:share:firstSpoke:steps:)` (MeshPlacement+SectorRing.swift:26; spoke 0
  points to −z, spokes run clockwise from above): S sectors give 6 S (2 steps + 2) vertices and S (8 steps + 4)
  triangles. `MeshOutline.glyphShape(_:circumradius:)` (MeshOutline+HueGlyph.swift:40, lifted by R03-G19-04): shape 0 a
  12-gon, 1 a triangle, 2 a square, any other a diamond.
- `Mesh.merged` (CurveMeshes.swift:145), `Mesh.translated(by:)` (MeshPlacement.swift:25), `Mesh.validate`
  (MeshValidation.swift:192), `Mesh.digest` (MeshDigest.swift:11), `MeshBounds.sphere(enclosing:)`
  (MeshBounds.swift:41), `SceneMeshBuild.closed` (SceneMeshBuild.swift:35), `SceneRowPlan.firstFitting`
  (SceneRowPlan.swift:28), `SphereFraming.authoredCamera` (SphereFraming.swift:76), `ProjectedCoverage.mask`
  (ProjectedCoverage.swift:48), `MeshCache` (MeshCache.swift:21; `mesh(for:build:)` :65, default 16 entries and 32 MiB)
  and `PartMeshDrawing` (VisualCoreRendering, PartMeshDrawing.swift:44) are the shared scene steps of every earlier
  scene compiler. The "Temporal puzzles" budgets (BatchPlanner.swift:118–121; instances, draw calls, vertices) are tier
  0: 4,096, 48, 196,608; tier 1: 2,457, 48, 117,964; tier 2: 1,433, 48, 68,812; tier 3: 819, 48, 39,321.
- Not used: `LatticeLayout` (Phase Garden has no lattice), `Mesh.tube` (every rod is straight; a capsule is its closed
  two-point case).
- Curriculum facts (model, over the committed resource): 2 flowers in 20 levels and 3 in 80 (4 flowers only under the
  rules); loops 3, 4, 5, 7 and 8 in 20 levels each; horizons 3 … 16; periods 3 … 12; 0, 1, 2 and 3 links in 40, 34, 21
  and 5 levels (7 opposite pairs, two links between the same flowers in both directions); 0, 1, 2 and 3 locked slots
  in 4, 33, 35 and 28 levels; holds 0 … 3; stamina at most 2. The starts are judged `wilted` 96 times and `unsynced` 4
  times; every target `synced`. The 100 witnesses hold 311 edits over 411 loops (start and every step).

- Q1: Where does everything sit? → A: A fixed polar layout, a "temporal mandala" around the garden centre.
  - The **gust loop** dial stands at the centre. Flower k stands on its **ray** at angle 2π k ÷ n (spoke 0 toward −z,
    clockwise from above, the convention of `Mesh.sectorRing`): direction u_k = (sin α_k, 0, −cos α_k), its head at
    radius 1.60. Its **ghost trail** runs outward along the same ray: tick t at radius ρ_t = 2.40 + 0.40 t, at height
    y_t = 0.24 + 0.06 · phase_k(t), so the trail rises with the phase and drops at every bloom (a sawtooth of the
    flower's cycle). A **tick ring** of radius ρ_t is the same tick on every ray: a common bloom puts every flower's
    bloom bead on one ring.
  - The bed is a disc of radius ρ_H + 0.60, y 0 … 0.10, so every shape lies over it in plan; the highest point is the
    top pollen arc's beads (y 1.40 + 0.12 (links − 1) + 0.05, at most 2.77).
  - **Rejected:** a linear time axis (Pendulum Timeglass's receding stack; the identity would blur, §Rejection as a
    duplicate); ticks wound around the loop as a spiral (a loop of 2 and a horizon of 120 make 61 laps); a radius
    fitted per level (every level would read differently).
- Q2: Which meshes make each part? → A: Seven part kinds, in this order (each one closed world-space mesh):
  - **ground 0** (level only): the bed, `Mesh.band(inner: 0, outer: ρ_H + 0.60, bottom: 0, top: 0.10, segments: 48)`
    (never reduced, so its 48-gon holds the trails' extent on every row).
  - **loop 0**, keyed by (row, normalized loop line): the gust dial, `Mesh.sectorRing` of L sectors (inner 0.30, outer
    0.70, share 0.8, first spoke 0) on y 0.10, a sector 0.18 tall where the slot gusts a flower and 0.06 where it is
    calm; on each gusting sector a flat badge of the gusted flower's glyph (`MeshOutline.glyphShape(value − 1,
    circumradius: 0.10)`, depth 0.03, centre at radius 0.50 on the slot's spoke, y 0.30); and per slot at radius 0.85 a
    `Mesh.dialMark` at y 0.16: a sphere of 0.06 when free, a cube of 0.12 (bevel 0.02) when locked.
  - **pollen 0** (level only; only when the level has links): per link i in stored order a capsule of radius 0.025
    between the two heads at height 1.40 + 0.12 i, and `nudge` spheres of 0.05 on it at 0.62, 0.72 and 0.82 of the way
    from source to target, so the beads sit near the target and their count is the nudge.
  - **flower k** at the shown tick s, keyed by (row, k, phase_k(s), its bloom code at s, lone_k(s)): the stem, a capsule
    of 0.04 from (1.60 u_k, 0.10) to (1.60 u_k, 0.86); the head, `Mesh.sectorRing` of P_k sectors (one petal per tick
    of the cycle; inner 0.10, outer 0.42, share 0.8) on y 0.86, petal j 0.12 tall when j < phase_k(s) and 0.04
    otherwise; a glyph-k tag (`glyphShape(k, circumradius: 0.08)`, depth 0.03) at y 1.10; when the flower bloomed into
    s a corolla `Mesh.band(inner: 0.46, outer: 0.52, bottom: 0.86, top: 0.92)`; and when its stamina S_k ≥ 1 a pip ring,
    `Mesh.sectorRing` of S_k sectors (inner 0.12, outer 0.24) at the stem's foot, a pip 0.10 tall when spent (j <
    lone_k(s)) and 0.04 when left.
  - **trail k**, keyed by (row, k, its trail record): one bead per tick t = 0 … H at (ρ_t u_k, y_t): a sphere of 0.08
    when the flower did not bloom into t (and at tick 0); a flat glyph-k badge (circumradius 0.16, depth 0.05) when it
    bloomed with every flower (a common bloom); a plain box of edge 0.16 when it bloomed while some flower did not (a
    lone bloom, which spends stamina).
  - **cursor 0** at the shown tick: the tick ring `Mesh.band(inner: ρ_s − 0.03, outer: ρ_s + 0.03, bottom: 0.10, top:
    0.19)`, 0.03 above the verdict rings so that it stays visible at a sync tick and at the end of a hold, and a pointer
    sphere of 0.05 on the loop dial at radius 1.00 on the spoke of slot s mod L (the slot of the step from s to s + 1),
    y 0.16.
  - **verdict 0** from `physicalJudge` (only when synced or wilted): `synced(T)`, the sync ring `Mesh.band(inner: ρ_T −
    0.20, outer: ρ_T + 0.20, bottom: 0.10, top: 0.16)` under the bloom beads and, when hold > 0, the hold ring (inner
    ρ_{T+hold} − 0.05, outer ρ_{T+hold} + 0.05, same heights); `wilted(t, f)`, one square frame (`Mesh.band(inner:
    0.20, outer: 0.26, bottom: −0.04, top: 0.04, segments: 4)`) around flower f's bead of tick t.
  - Shapes merged into one part never share a position (model gaps: beads of one trail 0.08 at least, 0.40 apart
    radially with the largest bead reach 0.16; loop badges on top of their sectors, 0.005 above; slot marks and the
    sectors 0.065 apart; pollen arcs 0.12 apart in height with beads of 0.05, so 0.02 at least; the tag 0.105 above the
    tallest petal; the corolla 0.04 outside the petals; the pip ring around the stem 0.08; the stem stands in the
    head's hole, 0.06 inside the petals). Shapes of different parts may
    interpenetrate (the tick ring stands in the sync or hold ring of its tick and touches a bead at phase 0); closure is
    the combinatorial check of FR-R03G2104-009 on welded positions.
  - **Rejected:** colour alone for a flower's identity, a gust, a locked slot, a bloom, a lone bloom, a spent pip, a
    sync or a wilt (shape and count tell them: glyph, tall or low sector, sphere or cube, sphere, badge or box, rings or
    a square frame); a sync ring at the first common bloom (counterexample 3); blooms judged from a flower's own growth
    without the cascade (counterexample 1).
- Q3: What is the trail, and why is it bounded? → A: The whole run of the loop, ticks 0 … H, read once per snapshot.
  - The pollen cascade and the lone rule couple the flowers, so one edit may change every flower's trail (model: over
    the 311 witness edits 52 change one trail, 122 two and 137 three). A trail and a flower part are therefore keyed by
    their records, not by the edited slot; the ground and pollen parts never change within a level.
  - Bounded by the rules: at most 121 beads per trail (horizon 120), 12 petals and 6 pips per flower, 8 sectors on the
    dial, 12 links with 36 nudge beads, 4 flowers.
  - **Rejected:** only the beads up to the shown tick (the whole run is the puzzle's state; the cursor shows the
    present); one petal ring per tick (a 120-tick run of 12-petal rings would be about 121 · 1,008 vertices per flower
    at row 0, beyond every budget).
- Q4: What detail does each tier use, and does every scene fit? → A:
  - **Detail rows** (bevel segments, sphere segments, capsule segments, ring segments, sector arc steps, bead sphere
    segments), the rows of Pendulum Timeglass except the ring segments (plan O8): tier 0: 3, 6, 3, 24, 6, 3; tier 1: 2,
    5, 3, 24, 4, 3; tier 2: 2, 4, 2, 12, 3, 2; tier 3: 1, 3, 2, 12, 2, 2. A multiple of 12 ring segments puts a ring
    corner on every ray of 2, 3 and 4 flowers. The bed, the glyph badges, the box beads and the square frame are never
    reduced.
  - **Measured on the model:** the largest curriculum scene is pg-096 at its target (11 parts; 9,887 vertices at row 0,
    4,263 at row 3); the rules bound (4 flowers of period 12 and stamina 6, 12 links of nudge 3, loop 8 every slot
    gusting flower 0, 7 slots locked (a level locks at most loop − 1), horizon 120 with every bead the largest shape of
    its row, both verdict rings; 13 parts) is 39,426 vertices at row 0, 34,658 at row 1, 26,839 at row 2 and 23,975 at
    row 3. Each row fits its own tier's budget, so no legal scene steps down; the step-down exists for safety and is
    tested with a reduced budget.
- Q5: What exactly is recorded, and what is the digest? → A: Per part (integers only): ground `<n>,<L>,<H>`; loop the
  normalized loop line, then "|", then the locked slots joined by "," (`-` when none); pollen the links
  `<from>><to>+<nudge>` joined by ";"; flower k `<phase>,<lone>/<stamina>` then `c` when it bloomed into s with every
  flower or `l` when it bloomed alone; trail k the phases of ticks 0 … H joined by ",", then "|", then per tick `.`
  (no bloom), `c` or `l`; cursor `<s>,<s mod L>`; verdict `synced:<T>+<hold>` or `wilted:<t>:<f>`; then `readout
  <PhaseGardenRun.readoutHash(level, loop)>` and `judgement <PhaseGardenRun.judge(level, loop).canonicalText>`.
  - The digest is SHA-256 (`StableHash.sha256Hex`) over "pg-scene 1\n<tier> <detail row>\n", per part
    "<kind> <index> <mesh digest> <records>\n", "readout <hex>\n" and "judgement <text>\n". The model predicts each
    scene's records text exactly (its "records digest" omits the header and the mesh digests); the mesh digests are
    pinned by the RECORD rule.
  - **Rejected:** digesting world coordinates (the mesh digests hold them); omitting the readout hash (it ties the
    picture to the committed readout of R03-G21-01); recording the bloom order (the readout hash holds it; the picture
    does not show it).
- Q6: Is anything lifted into VisualCore? → A: Yes, accepted at clarify (clarify Q1, Q2): the bead stack of the
  trails (shared with Pendulum Timeglass's echoes and, per R03-G19-04 clarify Q7, Time-Lock Labyrinth's R03-G20-04) and
  the spoke point (r sin θ, y, −r cos θ) about a centre. Reused unchanged: `Mesh.flatPrism`, `Mesh.extrusion`,
  `Mesh.sectorRing`, `Mesh.dialMark`, `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.capsule`, `Mesh.band`,
  `Mesh.translated(by:)`, `Mesh.merged`, `MeshOutline.glyphShape`, `MeshCache`, `SceneMeshBuild`, `SceneRowPlan`,
  `SphereFraming`, `ProjectedCoverage`, `PartMeshDrawing`.
- Not applicable here: camera and gesture timing (R03-G21-06), ghost translucency, trails' glow, reversible
  deformation and interpolation between ticks (R03-G21-05), versioned persistence (R03-G21-08), the level catalog
  (R03-G21-03, stored). D3 resource caps: the tier budgets above; device measurement waits for ImplementationLock-100.

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation with the recommended option of each specify open point
(O1 … O5); rejected alternatives recorded.

- Q1 (clarify Q1): Who lifts the shared bead stack (trail / echo builder)? → A: whichever of R03-G20-04 and R03-G21-04
  reaches implement first lifts it (named `Mesh.beads(at:shapes:)` with `BeadShape`, plan O1, in VisualCoreScenes, one
  merged mesh of sphere, box and flat-badge beads in order), with Pendulum Timeglass's echoes forwarding to it bit for
  bit (`pt-unchanged`, its five pins equal); the other gate adopts it, adding a shape to the list only if its pins and
  the first caller's pins stay equal. Rejected: a Phase Garden copy (rule 13: the third copy of one builder); waiting
  for R03-G20-04 (couples two gates' schedules).
- Q2 (clarify Q2): Is the spoke point lifted? → A: yes, as `SpokeLayout.point(around:radius:spoke:of:y:)` with Phase
  Garden its first caller. Amended by the lead at analyze (2026-12-26): Pendulum Timeglass's dial pointer, whose
  expression the function is, forwards to it in the same commit as its bead loops, with its five pins unchanged, so no
  private copy stays without an owner (CLAUDE.md rule 13). Bessel Fountain and Gradient Locksmith adopt it later only
  with their pins unchanged, since a +0.0 offset can flip a zero's sign and a mesh digest. Rejected: editing those two
  now (re-pins risked for no player-visible gain).
- Q3 (clarify Q3): Is the shown tick an input, and which tick do stills and records use? → A: an `Int` 0 … H is an
  input; stills, sweeps and records use the focus tick: the sync tick T when synced, the wilt tick when wilted, else the
  horizon (R03-G19-04 Q8 precedent; R03-G21-05 and R03-G21-06 need the tick input). Rejected: always the horizon (hides
  the sync moment).
- Q4 (clarify Q4): Which CI host group runs the scene suites? → A: group c, where `PhaseGarden` is; `ci-mirror-c` runs
  on the final tree before the scene suites are pushed; above 432 s the record notes a warning; past 459 s Phase Garden
  moves to group e with Pendulum Timeglass (dated `ci.yml` comment, `ci-mirror-c-r2`, `ci-mirror-e`), and if group e
  then passes 459 s, to a new group alone at the next free letter (f is taken by Color Vaults in R03-G16-06; plan O4).
  Never moved before a measurement. Rejected: a new group up front (an idle runner for an unmeasured need).
- Q5 (clarify Q5): Which layout and tick pitch? → A: the polar mandala of clarification 1 with a radial tick pitch of
  0.40 (curriculum beds of radius 4.2 … 9.4; the rules' 120-tick bed 51.0), distinct from Pendulum Timeglass's straight
  stack. Rejected: a pitch fitted per level (scene scale would differ between levels); a linear axis (repeats Pendulum
  Timeglass).

## Product meaning

The player looks down on a small garden laid out as a mandala. Two to four flowers stand around a central dial; each
flower's head is a ring of petals, one per tick of its cycle, and the raised petals count how far it has grown. Its
stem carries a ring of pips for the lone blooms it can survive, raised as they are spent, and its head carries its own
glyph (circle, triangle, square, diamond). The dial in the middle is the gust loop: one sector per slot, tall and marked
with a flower's glyph where that slot gusts the flower, low where it is calm, with a ball beside each free slot and a
block beside each locked one. Arcs between the heads are the pollen links, their beads near the target counting the
nudge. From each flower a ghost trail runs outward, one bead per tick: the bead climbs as the flower grows and drops
when it blooms; a bloom with every flower is the flower's glyph, a bloom alone is a block. A ring at the shown tick
crosses every trail and a pointer on the dial shows the slot that drives the next step; when the garden syncs, a wide
ring gathers every flower's bloom on one circle and a thin ring marks the end of the hold, and a square frame marks the
first wilt. This feature turns the game's exact truth (level, gust loop, tick) into the meshes that show it and
records every phase, bloom, lone count and verdict, so what the player sees always matches what the judge decides. The
meshes are made in code from the level's numbers, stay inside a fixed vertex budget on every quality tier, are closed
and well formed, and are the same on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every gust loop becomes a scene (Priority: P1)

For any curriculum level, any board loop and any tick of its run, the compiler produces one scene: the bed, the gust
dial, the pollen arcs when there are links, one flower and one trail per flower, the cursor, and the verdict when the
run syncs or wilts.

**Why this priority**: without the scene nothing can be shown; every later visual feature builds on it.

**Independent Test**: compile all 100 curriculum levels at their start and target loops at the focus tick on every
tier and at every tick 0 … H on tier 3, and check the part kinds and counts, the trails, dial, flowers, cursor and
verdict against the run and the judgement.

**Acceptance Scenarios**:

1. **Given** a level of n flowers and a loop, **When** it is compiled at tick s, **Then** the scene holds ground, loop,
   pollen (when links ≥ 1), n flowers, n trails in flower order, the cursor and the verdict when `physicalJudge` is
   synced or wilted, each tagged with its kind and index, in that order (7 … 11 parts over the curriculum, 13 at most).
2. **Given** a loop, **When** compiled, **Then** every bead stands at its tick's radius and phase height, is a badge
   exactly when every flower bloomed into that tick, a box exactly when the flower bloomed while another did not, every
   dial sector is tall exactly where the slot gusts a flower and carries that flower's glyph, and every flower shows
   its phase, bloom and spent pips of tick s.
3. **Given** one edit of a free slot, **When** the scene is compiled again at the same tick, **Then** the ground and
   pollen parts are equal and only the loop, the flowers, trails, cursor and verdict whose records changed differ
   (model: over the 311 witness edits at the focus tick of the edited loop, every loop part changes, and 52, 122 and
   137 edits change one, two and three trails).

### User Story 2 - Bounded geometry on every tier (Priority: P1)

Each quality tier has a vertex, draw-call and instance budget; the scene of every level fits it.

**Why this priority**: a scene that exceeds its budget would drop frames or run out of memory on older devices.

**Independent Test**: for every curriculum level, both loops and tier 0 … 3, the batch plan stays within the
"Temporal puzzles" budget of that tier, and the vertex count falls strictly from row to row.

**Acceptance Scenarios**:

1. **Given** tier k, **When** the scene is planned, **Then** its vertices, draw calls and instances are within the
   tier's budget (tier 0: 196,608 vertices, 48 draw calls, 4,096 instances; tier 3: 39,321, 48, 819).
2. **Given** the same level on tiers 0 and 3, **When** compiled, **Then** the tier-3 scene has fewer vertices and the
   same parts, beads, petals, pips, sectors, glyphs, arcs, rings and frames, in the same places.
3. **Given** a scene over budget at its tier's detail, **When** compiled, **Then** the compiler steps down a detail row
   until it fits and records the step; it never drops a part, a bead, a petal, a pip, a glyph or a ring.

### User Story 3 - Well-formed meshes (Priority: P1)

Every mesh is valid: no degenerate or non-finite triangle, no out-of-range index; every part is closed, manifold and
consistently wound.

**Why this priority**: open or broken meshes show cracks and break lighting and picking later.

**Independent Test**: validate every mesh of every compiled scene with the shared validation, closure required.

**Acceptance Scenarios**:

1. **Given** any compiled scene, **When** each part is validated with closure required, **Then** the report is valid
   (no problem, 0 boundary edges), so every welded edge has exactly two triangles (edges = 3 × triangles ÷ 2).
2. **Given** a cascade sync (pg-042's target), a two-flower lone bloom (pg-022 after its first edit), the longest run
   (the fixture `r03-g21-wide`: 4 flowers, loop 8, horizon 120, stamina 6) and the largest curriculum scene (pg-096's
   target), **When** compiled, **Then** each part is closed and its vertex and triangle counts equal the model's.

### User Story 4 - The same scene everywhere, separate from the truth (Priority: P1)

The scene is a pure function of (level, loop, tick, tier); its digest is the same on the host and both simulators
(iOS 27.2 in this gate, iOS 26.5 at X-R03-G21), and compiling it never changes the play state.

**Why this priority**: a deterministic scene makes visual regressions testable and keeps the shaders portraying, not
deciding.

**Independent Test**: digests of a fixed set of scenes pinned on the host and equal on iOS 27.2 (iOS 26.5 at
X-R03-G21); the play state's fingerprint is unchanged after compiling and drawing; every recorded phase, bloom, lone
count, verdict and the judgement equal the rules'.

**Acceptance Scenarios**:

1. **Given** the same inputs, **When** compiled twice or on another platform, **Then** the scene digest is equal.
2. **Given** a play state, **When** its scene is compiled and drawn, **Then** the state fingerprint is unchanged.
3. **Given** a loop, **When** compiled, **Then** each trail record equals `PhaseGardenRun.readout`'s phases and bloom
   lists for that flower, each flower record its phase, bloom and lone count at tick s, the loop record the normalized
   loop, the readout line `readoutHash`, the verdict `physicalJudge`, and the judgement text `judge(level,
   loop).canonicalText` (`impossible` on a certified-impossible level, whose other records stay physical).

### User Story 5 - Real stills from the GL renderer (Priority: P2)

The meshes are drawn through the existing GL path off screen on the iOS 27.2 simulator (iOS 26.5 at X-R03-G21), and
the frames are kept as evidence.

**Why this priority**: the prompt requires code-only art proven by actual frames captured from the GL renderer.

**Independent Test**: draw 5 curriculum levels (one per band: pg-001, pg-021, pg-041, pg-061, pg-081) at their target
loops and sync ticks, tier 0, off screen at a fixed size; save each frame as a PNG with its SHA-256; check coverage
with the shared helper.

**Acceptance Scenarios**:

1. **Given** a level drawn off screen, **When** the frame is read back, **Then** at least 95 % of the covered pixels of
   the CPU projection have a lit pixel within 1 px, and at most 2 % of the pixels outside the covered mask dilated by
   1 px are lit.
2. **Given** a GL program or buffer failure, **When** a frame is drawn, **Then** the drawing reports the reason and
   draws nothing partial; the game state is untouched.

### Edge Cases

- Two flowers (the 20 levels of band 0, all without links): no pollen part; pg-018's start (`120`, `wilted:2:1`) is
  the least curriculum scene on rows 0 … 2, 8 parts and 2,682 vertices at row 0 (on row 3 pg-017's start is, 1,237
  against 1,274).
- Stamina 0 (146 of the 280 curriculum flowers): no pip ring; the first lone bloom wilts.
- Two of three flowers blooming together (pg-022 after its first edit, `2332`, tick 1: flowers 1 and 2): both are lone
  blooms, so both beads are boxes and both spend a pip (counterexample 2).
- A cascade bloom (pg-042's target `22212`, tick 7): flower 0 reaches only 8 of 9 by growth and blooms by the nudge
  of link 2>0+2; its bead is the common-bloom badge (counterexample 1).
- A common bloom too late for its hold (pg-091 after two edits, `31222020`: every flower blooms at 15 = H, hold 2):
  `unsynced`, no verdict part (counterexample 3).
- A common bloom after a wilt (the fixture `r03-g21-fx-small` at its start `010101`: `wilted:8:2`, every flower blooms
  at 24): the trails show badges at tick 24, the verdict is the frame at tick 8.
- Excess growth (225 blooms over the 411 witness loops reach their period with growth to spare): the phase resets to 0,
  never to phase − period; the bead drops to the base height.
- A `certifiedImpossible` level (`r03-g21-cx-wilt`, `r03-g21-cx-late`, not in the curriculum): the scene compiles; the
  judgement record is `impossible` and every other record stays physical.
- The longest run (`r03-g21-wide`, horizon 120, loop 8, 4 flowers, 4 links; start `wilted:43:3`): 13 parts and 26,620
  vertices at row 0 at tick 43.
- A tick past the judgement: the run continues (the readout is always the whole run), so the flowers keep growing.
- A loop that is not a board (`PhaseGardenPuzzle.isBoard` false: a slot count other than the loop, a value outside
  0 … n, a locked slot changed) or a tick outside 0 … H: refused (FR-R03G2104-012).
- A memory warning or a lost GL context: GPU copies are released and rebuilt from the CPU meshes on the next frame; the
  CPU scene is never lost.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2104-001**: The compiler MUST be a pure function of (level, loop, tick, tier) returning a scene snapshot:
  the parts in order (ground, loop, pollen when present, flowers and trails each in flower order, cursor, verdict when
  present), each with kind, index, mesh and colour role, plus the records, the readout line, the judgement text, the
  tick, the tier, the detail row used, the vertex and draw-call counts, the bounding sphere and a digest. It MUST NOT
  read time, randomness, GPU state, UIKit or the curriculum's variety record.
- **FR-R03G2104-002**: World positions MUST follow one fixed polar layout for every level (clarification 1): flower k
  on the ray at angle 2π k ÷ n, its head at radius 1.60, tick t at radius 2.40 + 0.40 t and height 0.24 + 0.06 ·
  phase; the gust dial at the centre; the bed MUST hold every scene's plan extent.
- **FR-R03G2104-003**: The ground and pollen parts MUST be closed parts whose meshes depend on the level and detail row
  only: one bed; one arc per link with exactly `nudge` beads near its target.
- **FR-R03G2104-004**: The loop MUST be one closed part: L sectors, tall exactly in the slots of the normalized loop
  that gust a flower, each carrying that flower's glyph, and per slot a sphere when free and a cube when locked.
- **FR-R03G2104-005**: Each flower MUST have one closed trail part with one bead per tick 0 … H at its tick's radius and
  phase height: a sphere when it did not bloom into that tick (and at tick 0), its glyph badge when every flower
  bloomed into that tick, and a box when it bloomed while some flower did not, never told apart by colour alone.
- **FR-R03G2104-006**: Each flower MUST have one closed part at the shown tick: the stem, the head of P_k petals raised
  exactly below its phase, its glyph tag, the corolla when it bloomed into the tick, and a pip ring of S_k pips raised
  exactly below its lone count when S_k ≥ 1.
- **FR-R03G2104-007**: The cursor MUST mark the shown tick across every trail and the slot (tick mod L) on the dial; the
  tick, sync and hold rings MUST have a corner on every flower ray, within 1e-9 of the ring's inner and outer radius,
  for 2, 3 and 4 flowers on all four detail rows (host test `ringsHaveACornerOnEveryRay`); the verdict MUST follow
  `physicalJudge` only: the sync ring at T and the hold ring at T + hold (when hold > 0), or one square frame on the
  wilting flower's bead, and no part for `unsynced`. The records MUST state every phase, bloom code, lone count, gust,
  locked slot, link, the verdict, the readout hash and the judgement text (clarification 5).
- **FR-R03G2104-008**: Each tier 0 … 3 MUST have a detail row (bevel, sphere, capsule, ring, sector-arc and bead
  segments) and the scene MUST fit that tier's "Temporal puzzles" budget as planned by the shared batch planner. When
  it does not, the compiler MUST step down to the next row and record it, and MUST refuse with `.budget` if the last
  row does not fit. Parts and shapes are never dropped.
- **FR-R03G2104-009**: Every part MUST pass the shared mesh validation with closure required (no boundary edge,
  non-manifold edge, inconsistent winding or inverted faces), and its vertex and triangle counts MUST equal the shared
  builders' formulas for its shapes.
- **FR-R03G2104-010**: Meshes that depend only on the level and detail row (ground, pollen) MUST be built once per row
  and reused; the loop part MUST be built once per (row, loop line), a flower part once per (row, flower, its flower
  record) and a trail part once per (row, flower, its trail record) through the shared `MeshCache`, so an edit or a new
  tick rebuilds only the parts whose records changed; the cursor and the verdict are built per snapshot. A probe suite
  MUST print every promised field: per level and loop the parts, vertices and triangles per row, the records digest
  and the judgement; the pieces table and the rules bound per row; the five still scenes' part counts; the
  counterexample counts; the cache keys over every witness; the step-check counts.
- **FR-R03G2104-011**: The scene digest MUST be the SHA-256 of a header (scene schema, tier, detail row), each part's
  kind, index, mesh digest and records in order, the readout line and a closing judgement line, and MUST be equal on
  the host, iOS 27.2 and iOS 26.5 (the iOS 26.5 run is made at X-R03-G21). A replay (a witness's edits) MUST give one
  scene per loop, equal on a second compile. Compiling or drawing a scene MUST NOT change the play state. GPU copies
  MUST belong to the GL context that made them, MUST be released on a memory warning or context loss and rebuilt from
  the CPU scene, and a failure MUST be reported with its reason with nothing partial drawn, through the shared
  `PartMeshDrawing`; the stills' coverage reference MUST be the shared `ProjectedCoverage`.
- **FR-R03G2104-012**: Invalid inputs MUST be refused with a typed error carrying the reason code `r3-g21.scene`, in
  the order "tier" (outside 0 … 3), "tick" (outside 0 … H), then `isBoard`'s checks in its order: "slots" (a value
  count other than the loop), "slot <s>" (a value outside 0 … n), "locked <s>" (a locked slot's value differs from
  the stored gust); nothing is built before the checks pass. Every reason that cannot fire on valid input (§Reasons
  that cannot fire) MUST be asserted by a test with its argument.

### Input schema

| Field | Type | Range |
|---|---|---|
| `level` | `PhaseGardenLevel` | valid: 2 … 4 flowers (period 3 … 12, phase below it, stamina 0 … 6), 0 … 12 links (nudge 1 … 3, sorted, no self link, no pair twice), loop 2 … 8, gusts 0 … n, locked sorted and fewer than the loop, hold 0 … 6, horizon 1 … 120, budget 1 … 40, start not synced |
| `loop` | `GustLoop` | a board of the level (`PhaseGardenPuzzle.isBoard`) |
| `tick` | `Int` | 0 … horizon (stills and sweeps use the focus tick: the sync tick, else the wilt tick, else the horizon) |
| `tier` | `Int` | 0 … 3 |

### Nonfunctional guardrails

- Integer truth only: every record is read from the run, the readout and the judgement; no float decides a phase, a
  bloom, a lone count or a verdict. Geometry is placed from those integers.
- Deterministic IEEE 754 arithmetic in the shared builders; the same inputs give bit-equal meshes and digests on the
  host and both simulator runtimes.
- Bounded work: at most 13 parts and 39,426 vertices per scene at row 0 (rules bound); at most 121 beads per trail, 12
  petals and 6 pips per flower, 8 sectors on the dial, 12 arcs and 36 nudge beads; one `MeshCache` of 256 entries
  (amendment A4; the default 32 MiB) holds every key of a witness replay on all four rows (at most 38 keys per level
  and row, 152 entries, model). Records are interned to exact ids in a table of at most 4,096 ids that is cleared
  together with the cache (plan O2).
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

Public scene types take the prefix `Bloom…` (as the Core's `BloomTick`), not `Garden…`, which Standing Wave Garden's
scene owns (amendment A7; contracts/scene.md §3).

- **Scene part**: kind (ground, loop, pollen, flower, trail, cursor, verdict), index, mesh, colour role, records.
- **Scene snapshot**: the parts in order, the records, the readout line, the judgement text, the tick, the tier, the
  detail row, the vertex and draw-call counts, the bounding sphere and the digest.
- **Detail table**: per tier the bevel, sphere, capsule, ring, sector-arc and bead segments (clarification 4).
- **Ghost trail**: per flower the run's phases and bloom codes of ticks 0 … H (clarification 3).
- **Garden mesh cache**: the level-only parts per detail row and a `MeshCache` of loop, flower and trail parts keyed by
  (row, kind, flower, records).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2104-001**: 100 % of the 100 curriculum levels compile at their start and target loops at the focus tick on
  tiers 0 … 3 (800 scenes) with the model's part kinds, vertex counts and triangle counts (row 0 total 1,201,391
  vertices; largest pg-096 target 9,887; least pg-018 start 2,682), and at every tick 0 … H of both loops on tier 3
  (1,696 scenes, largest 4,263).
- **SC-R03G2104-002**: 100 % of those scenes fit their tier's budget with no step-down, and for every scene each row has
  strictly fewer vertices than the row before.
- **SC-R03G2104-003**: 100 % of parts validate as closed with no problem.
- **SC-R03G2104-004**: 100 % of recorded phases, bloom codes, lone counts, gusts, verdicts, readout lines and judgements
  equal the rules at the start and target loops of all 100 levels (the model's records digests; `271add8b…` over the
  200 records texts in catalog order, start before target, at the focus tick).
- **SC-R03G2104-005**: 5 pinned scene digests (pg-001, pg-021, pg-041, pg-061, pg-081 at their target loops and sync
  ticks, tier 0) are equal on the host and iOS 27.2 (the third platform, iOS 26.5, at X-R03-G21); replaying the
  witnesses of the five still levels and the three-edit path from `r03-g21-fx-small`'s start to `020202` at tier 3 (24
  loops) gives one scene digest per loop, equal on a second compile; the step check covers all 311 witness edits, and
  the cache over the 100 witnesses meets 985 trail keys and 2,245 keys (loop, flower, trail) per row in total (the other
  95 witnesses' scenes are bounded by arithmetic, §Replay strategy).
- **SC-R03G2104-006**: 5 stills on iOS 27.2 (5 more on iOS 26.5, and their comparison within 2/255 per channel, at
  X-R03-G21) drawn off screen through the GL path meet the coverage bounds (≥ 95 % covered within 1 px, ≤ 2 % stray) and
  are kept as PNG evidence with their SHA-256.
- **SC-R03G2104-007**: At least 5 invalid inputs are refused with `r3-g21.scene` (one per reason of FR-R03G2104-012);
  0 changes to the play fingerprint; the 3 counterexamples below are each caught as stated.
- **SC-R03G2104-008**: Compiling one tier-0 scene of the largest curriculum level takes under 50 ms on the host
  (measured and printed, not asserted; the tick reads the value against 50 ms and records a finding above it); the host
  suites pass in their CI group within its limit and the simulator suites on iOS 27.2 (iOS 26.5 at X-R03-G21); device
  timing waits for the device campaign.

## Model predictions

An independent Python model was written for this draft on 2026-12-26 (outside the repository; the lead keeps it under
`.autonomy/private/lead-scripts/g2104`). `pgrules.py` writes the R03-G21-01 rules again from the run's rule text (its
own growth, cascade, resets, lone counts, judgement and readout hash) and reads the committed resource itself
(`PhaseGardenCurriculum.json`, file SHA-256 `5e8d5e204828c8fbc40063cf2919956291ef1531da1ac12523521d62f25c34ca`);
`pgfixtures.py` holds the ten fixed levels and the committed pins, `pgscene.py` the layout, the parts, the shared
builders' counts and the records text; `run_all.py` writes `out.txt` and `probe.txt`, the 342 lines the phase-2 probe
must print. No repository Swift is imported. Integers only are hashed.

**Reproduced first**: the readout hashes of `r03-g21-fx-small`'s start `010101` and `020202`
(PhaseGardenRunTests.swift:47–52, `790d7c7b…` and `4630d7a1…`) and their judgements `wilted:8:2` and `synced:8`; every
stored target judged `synced`, no start synced. The plan's model (2026-12-26, extended at analyze; prediction digest
`010f56a3…`) also reproduces the catalog digest `4bc24892…`, the ten fixture fingerprints and the nine judgement
digests, 29 facts in all, before any count is used; the counts below are the plan's (amendments A1 … A4 and A8). The
installed code reproduces them: the 342 lines of `probe-r2` and `sim-27-x` equal the model's `probe.txt`.

**Pieces** (vertices / triangles):

| Row | Bed | Bead sphere | Sphere (slot, nudge, pointer) | Locked cube | Capsule (stem, arc) | Ring band | Petal ring, P = 3 | Petal ring, P = 12 | Dial, L = 8 | Pip ring, S = 6 | Box bead | Square frame |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 100 / 192 | 37 / 60 | 145 / 264 | 380 / 588 | 44 / 72 | 125 / 192 | 252 / 156 | 1,008 / 624 | 672 / 416 | 504 / 312 | 24 / 12 | 25 / 32 |
| 1 | 100 / 192 | 37 / 60 | 101 / 180 | 212 / 300 | 44 / 72 | 125 / 192 | 180 / 108 | 720 / 432 | 480 / 288 | 360 / 216 | 24 / 12 | 25 / 32 |
| 2 | 100 / 192 | 17 / 24 | 65 / 112 | 212 / 300 | 22 / 32 | 65 / 96 | 144 / 84 | 576 / 336 | 384 / 224 | 288 / 168 | 24 / 12 | 25 / 32 |
| 3 | 100 / 192 | 17 / 24 | 37 / 60 | 92 / 108 | 22 / 32 | 65 / 96 | 108 / 60 | 432 / 240 | 288 / 160 | 216 / 120 | 24 / 12 | 25 / 32 |

Glyph badges and tags (every row): 12-gon 72 / 44, triangle 18 / 8, square and diamond 24 / 12.

**Scenes** (vertices / triangles per row; edges = 3 T ÷ 2):

| Scene | Tick | Parts | Row 0 | Row 1 | Row 2 | Row 3 | Judgement |
|---|---|---|---|---|---|---|---|
| pg-001 target `222` (still) | 3 | g, l, f0–f1, t0–t1, c, v (8) | 3,267 / 3,792 | 2,707 / 3,200 | 1,867 / 1,952 | 1,563 / 1,616 | synced:3 |
| pg-021 target `0223` (still) | 4 | g, l, f0–f2, t0–t2, c, v (10) | 4,868 / 5,728 | 3,872 / 4,548 | 2,774 / 2,932 | 2,186 / 2,216 | synced:4 |
| pg-041 target `30311` (still) | 6 | g, l, p, f0–f2, t0–t2, c, v (11) | 6,108 / 7,248 | 4,860 / 5,736 | 3,472 / 3,656 | 2,740 / 2,744 | synced:6 |
| pg-061 target `2113111` (still) | 10 | g, l, p, f0–f2, t0–t2, c, v (11) | 8,437 / 9,664 | 6,765 / 7,760 | 4,797 / 4,820 | 3,841 / 3,692 | synced:10 |
| pg-081 target `32333333` (still) | 8 | g, l, p, f0–f2, t0–t2, c, v (11) | 8,323 / 9,964 | 6,567 / 7,840 | 4,593 / 4,852 | 3,577 / 3,584 | synced:8 |
| pg-096 target `22222113` (largest) | 14 | g, l, p, f0–f2, t0–t2, c, v (11) | 9,887 / 11,904 | 7,799 / 9,328 | 5,487 / 5,796 | 4,263 / 4,244 | synced:14 |
| pg-018 start `120` (least) | 2 | g, l, f0–f1, t0–t1, c, v (8) | 2,682 / 3,072 | 2,170 / 2,512 | 1,554 / 1,604 | 1,274 / 1,284 | wilted:2:1 |
| pg-022 `2332` (after its first edit) | 4 | g, l, f0–f2, t0–t2, c, v (10) | 4,114 / 4,556 | 3,242 / 3,580 | 2,388 / 2,352 | 1,892 / 1,776 | wilted:4:2 |
| `r03-g21-fx-small` start | 8 | 11 | 7,849 / 9,224 | 6,609 / 7,960 | 4,349 / 4,392 | 3,681 / 3,680 | wilted:8:2 |
| `r03-g21-fx-small` `020202` | 8 | 11 | 8,246 / 9,908 | 7,006 / 8,644 | 4,506 / 4,692 | 3,838 / 3,980 | synced:8 |
| `r03-g21-wide` start | 43 | 13 | 26,620 / 35,828 | 24,140 / 33,300 | 13,760 / 15,592 | 12,424 / 14,168 | wilted:43:3 |
| rules bound | — | 13 | 39,426 / 48,528 | 34,658 / 42,040 | 26,839 / 20,080 | 23,975 / 16,120 | — |

Kinds: g ground, l loop, p pollen, f<k> flower k, t<k> trail k, c cursor, v verdict. The rules bound is the scene of
every part at its largest vertex count under the rules (amendment A1 of R03-G17-04, reachability ignored); its largest
part is trail 0, 8,712 vertices on every row (121 twelve-gon badges, 5,324 triangles). It
locks 7 of the 8 slots, since a level refuses locking every slot (amendment A1).

- Records text of `r03-g21-fx-small` at `020202`, tick 8 (records digest
  `2b4ce48add3b126d95e3e00b419a81e21f1fb70509916b545ade9bc1d8396327`; the readout line is the committed pin of
  PhaseGardenRunTests.swift:52):

  ```text
  ground 0 3,6,24
  loop 0 020202|-
  pollen 0 1>2+1
  flower 0 0,0/1c
  flower 1 0,0/1c
  flower 2 0,0/0c
  trail 0 0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7,0|........c.......c.......c
  trail 1 0,1,3,4,6,7,9,10,0,1,3,4,6,7,9,10,0,1,3,4,6,7,9,10,0|........c.......c.......c
  trail 2 1,2,3,4,5,6,7,8,0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7,0|........c.......c.......c
  cursor 0 8,2
  verdict 0 synced:8+4
  readout 4630d7a12429fb287c5a5f999e27176b63e3907ca46e24dfd52dfb8702897398
  judgement synced:8
  ```

  The start `010101` at tick 8 reads `flower 2 0,1/0l`, `trail 0 …|......l.....l.....l.....c`,
  `verdict 0 wilted:8:2` and `judgement wilted:8:2` (records digest
  `2101368debaba621c07752508344142056688792c7805a4e58f9780e343774b7`). The scene digest of each is its records text
  with the header "pg-scene 1\n<tier> <detail row>\n" and every part's mesh digest inserted; it is unknown until the
  Swift compiler runs (mesh digests hash binary64 bit patterns) and is pinned by the RECORD rule.
- Still records at the targets: pg-001 `ground 0 2,3,4`, `loop 0 222|-`, `flower 0 0,0/0c`, `flower 1 0,0/0c`,
  `trail 0 4,5,6,0,1|...c.`, `trail 1 0,2,4,0,2|...c.`, `cursor 0 3,0`, `verdict 0 synced:3+1` (records digest
  `bfbf205a6aca0cd96e804ba455826ebea4004e998f3a96dc2ec77f762794e14d`); pg-021 `8c35b7c6…`; pg-042 (counterexample 1)
  `c3f8e66a…`. The plan's model lists every value.
- Totals over the 800 scenes: rows 0 … 3 sum 1,201,391, 941,759, 680,367 and 529,455 vertices; parts per scene 7 … 11;
  196 of the 200 start and target scenes draw a verdict (the 4 unsynced starts do not).
- Bounds: lowest y 0 exactly (the bed's bottom; a wilt frame reaches 0.04 below its bead, which stands at y 0.24 or
  higher); highest y the top arc's beads (the glyph tags' 1.115 without links); plan extent the bed's disc. The
  bounding sphere is `MeshBounds.sphere(enclosing:)` of the positions.
- Witness cache: over the 411 witness loops, 985 distinct (level, flower, trail record) keys in total and at most 18
  in one level; with the loop and flower parts 2,245 keys per row, at most 38 in one level (pg-096), so 152 entries
  on four rows (amendment A3; 1,123 counted full bloom lists, which the mesh does not show).
- Step-down seam: tested with a reduced test budget at plan (the values follow from the rows above).
- Scene digests: unknown until the Swift compiler runs; pinned by the RECORD rule after two agreeing host runs and
  reproduced bit for bit on iOS 27.2 (iOS 26.5 at X-R03-G21).

## Replay strategy, invalid actions, UI and limits

- **Replay strategy**: a replay of edits gives a sequence of gust loops; each scene is recompiled from them, so a
  replay shows the same scenes (one digest per loop); the cache keeps loop, flower and trail parts by their records.
  Tested subset: the witnesses of the five still levels (pg-001 1 edit, pg-021 2, pg-041 3,
  pg-061 4, pg-081 5: 20 loops with their starts) and the three-edit path from `r03-g21-fx-small`'s start to `020202`
  (4 loops; 24 in all) are compiled at tier 3 at their focus ticks twice each and compared whole, with one digest per
  loop; the
  step check (ground and pollen equal; every other part equal exactly when its records are) runs over all 311 witness
  edits; the cache is checked against `compile` on all four rows for the five still levels and `r03-g21-wide`, and the
  985 trail keys and the 2,245 keys per row are counted over all 100 witnesses. **Bound for the other 95 witnesses:**
  each loop is reached through the same `PhaseGardenRun.applied` (checked on all 311 edits); `compile` is a pure
  function of level, loop, tick and row (no clock, randomness or shared mutable state; equality on a second compile
  holds wherever it is run), so a second compile can differ only through state the compiler does not have; the counts
  and records of all 800 start and target scenes are pinned by the sweep's digests; and the probe runs the cache over
  every witness. The cost of running them all is measured at implement and printed; the subset stays the test.
- **Response to invalid action**: an edit of a locked slot, an unknown slot or flower, an unchanged value, a stale tick
  and an edit past the budget are refused by the rule kernel (R03-G21-01, `ActionRejected`, PhaseGardenPlay.swift:53);
  the scene shows the unchanged loop. A loop that is not a board or a tick outside the run is refused by the compiler
  (FR-R03G2104-012) with `r3-g21.scene` and the first failing reason; nothing is built before the checks pass, so
  nothing partial is returned.
- **UI behaviour**: this feature has no controls; it provides the picture that R03-G21-06 makes touchable (the dial
  sectors are the gust controls, the tick rings the time scrubber). The scene carries no text; the colour-free
  descriptions are the run's (`describe`, Run.swift:340, :361), and every phase, stamina, gust and bloom is also shown
  by a count or a shape, as R03-G21-01's spec promised.
- **Limits**: at most 4 flowers, 4 trails of at most 121 beads, 12 petals and 6 pips per flower, 8 dial sectors, 12
  arcs with 36 nudge beads, 2 verdict rings or 1 frame; at most 13 parts, so 13 draw calls and 13 instances (one draw
  item per part, `SceneRowPlan`) within the family's 48 and 819 (tier 3); at most 39,426 vertices at row 0.
- **Memory**: a snapshot holds at most the rules bound, 39,426 vertices at row 0 (at 64 bytes per CPU vertex about
  2.5 MB before its indices; the largest curriculum scene about 0.8 MB with its indices; the plan computes both);
  the cache's 32 MiB byte cap bounds the rest. GPU copies are released on a memory warning (FR-R03G2104-011).
- **Accessibility**: flower identity, gusts, locked slots, blooms (common or lone), spent stamina, sync and wilt are
  told apart by shape, count and place (glyph circle, triangle, square or diamond on head, dial and badge beads; tall
  or low sector, petal or pip; sphere or cube slot mark; sphere, badge or box bead; rings or a square frame), never by
  colour alone; this feature has no controls or text; Reduce Motion is honoured by R03-G21-05 and R03-G21-07, since
  this scene has no clock.
- **Portability**: no new GLSL; the shared mesh program of `PartMeshDrawing` already compiles on both simulator
  runtimes (recorded by R03-G19-04's stills). This gate adds no uniform, attribute or shader stage; the largest part has
  8,712 vertices under the rules, within 32-bit indices. The prompt's GLSL ES 3.00 work (the spectral petal states,
  ghost trails' glow, reversible deformation, the tick interpolation, their precision and uniform budgets and their
  compile on both runtimes) is R03-G21-05's and is specified there.
- **Originality and licensing**: every mesh comes from the level's numbers and the repository's own code.
- **Paid content, privacy, no ads**: entitlement stays with the shared purchase controller; no network, purchase,
  tracking or advertising code.

## GL-still acceptance (code-only procedural art)

- Stills: pg-001, pg-021, pg-041, pg-061 and pg-081 (the first level of each band) at their target loops and sync
  ticks, tier 0, drawn off screen at 256 × 256 through `RenderHost.renderOffscreen` (RenderHost.swift:499) with the
  shared Lambert drawing of `PartMeshDrawing`, clear black, and `SphereFraming.authoredCamera` of the scene's bounding
  sphere. The scenes span 2 … 3 flowers, loops 3 … 8 and horizons 4 … 13; their beds have radii 4.6, 5.0, 5.8, 8.2 and
  7.4. With R03-G19-04's framing arithmetic (256 px span about 2.54 r at the centre's distance, 100.8 ÷ r px per world
  unit) and r at least the bed radius, that is at most 21.9 px per unit (pg-001) and about 12.3 (pg-061): a sphere bead
  (0.16) spans at most 3.5 … 2.0 px, a pollen arc (0.05) 1.1 … 0.6 px and the cursor ring (0.06 wide) 1.3 … 0.7 px. The
  plan measures the bounding radii.
- Colour roles (linear RGBA): ground (0.12, 0.14, 0.12, 1), loop (0.70, 0.66, 0.52, 1), pollen (0.95, 0.85,
  0.45, 1), flowers (0.90, 0.62, 0.78, 1), trails (0.62, 0.70, 0.95, 1), cursor (0.90, 0.90, 0.95, 1), verdict (1.00,
  0.96, 0.80, 1). The spectral petal states, ghost translucency, trails' glow and emission are R03-G21-05's.
- Evidence: the test prints `PROBE still <id> <runtime> sha256=<hex>` for the PNG bytes (`StillImageEncoder`); with
  `TEST_RUNNER_VC_WRITE_STILLS` exported as the absolute path of the runtime's folder it writes the PNGs, committed
  under `docs/apps/phase-garden/stills/ios27/` (5 files; `ios26/`, 5 more, at X-R03-G21). Coverage uses the shared
  `ProjectedCoverage` of the same meshes and camera (≥ 95 % covered within 1 px, ≤ 2 % stray). These are real GL frames
  from the iOS 27.2 simulator, not mock-ups; simulator frames are never device evidence.

## Counterexamples (real cases the compiler must catch)

Each was found on the model over the committed curriculum (2026-12-26); the scene tests reproduce them on the Swift
compiler.

1. **A cascade bloom read from growth alone.** At pg-042's target `22212` (periods 9, 9, 9; link 2>0+2), the step from
   tick 6 to 7 uses slot 1 (a gust on flower 1): flower 1 reaches 9, flower 2 reaches 9, flower 0 only 8; flower 2's
   bloom nudges flower 0 to 10, so all three bloom at 7 (`synced:7`, bloom order 1, 2, 0). A compiler that judges a
   bead's bloom from phase + 1 + gust alone would draw flower 0's tick-7 bead as a sphere and a common bloom that never
   happened. Over the 411 witness loops 226 blooms are cascade blooms, and 52 of the 100 targets need one at the sync
   tick; the compiler reads the bloom lists of `PhaseGardenRun.ticks` only.
2. **A lone bloom shared by two flowers.** At pg-022's loop `2332` (after its first edit; its target `2312` too)
   flowers 1 and 2 of three bloom together at tick 1; fewer than n bloomed, so both are lone blooms and both lone counts
   rise to 1. A compiler that calls a bloom "common" when it is not alone would draw two glyph badges and no spent pip.
   Over the 411 witness loops 284 ticks hold such partial blooms; the compiler codes `c` only when the bloom list has
   all n flowers.
3. **A common bloom too late for its hold.** At pg-091's loop `31222020` (after two edits; hold 2, horizon 15) every
   flower blooms first at tick 15, so T + hold = 17 passes the horizon and the run is `unsynced`. A compiler that draws
   the sync ring at the first common bloom would put a won picture on a lost loop; the compiler follows
   `physicalJudge` only (no verdict part). Over the 411 witness loops 6 such loops occur (pg-091, pg-096, pg-097 twice,
   pg-099 twice).

## Impossible states

A part with an index outside the flowers; a scene whose parts disagree with the level's counts; a bead off its tick's
radius or phase height; a badge bead on a tick where some flower did not bloom; a box bead on a tick where every flower
bloomed or this flower did not; a sphere bead on a bloom; a dial sector tall on a calm slot or carrying another
flower's glyph; a locked slot drawn as a sphere; a flower whose raised petals, corolla or spent pips disagree with its
phase, bloom or lone count at the tick; a cursor off the shown tick or its slot; a sync ring on a run that is not
`synced`, a wilt frame on one that is not `wilted`, or a verdict other than `physicalJudge`'s; a pollen arc whose bead
count differs from its nudge; a readout line other than `readoutHash`; a judgement text other than `judge`'s; a loop
that is not a board; a tick outside the run; a scene above its tier's budget; a mesh with boundary edges; a scene
digest that differs between platforms for the same inputs.

## Reasons that cannot fire on valid input (asserted)

| Reason | Argument | Test |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound per row 39,426 / 34,658 / 26,839 / 23,975 within tiers 0 … 3 (196,608 / 117,964 / 68,812 / 39,321) | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 focus scenes and 1,696 tick scenes compile closed | `everyCurriculumLevelCompiles`, `everyTickCompiles`, `everyPartIsClosed` |
| `flatPrism` / `extrusion` refusals (badges, tags) | 3, 4 or 12 distinct points of positive area; depths 0.03, 0.05 > 0 | `trailsFollowTheRun`, `loopShowsTheGusts` |
| `sectorRing` refusals | L ≥ 2, P ≥ 3, S ≥ 1 sectors; heights 0.04 … 0.18 > 0; share 0.8; first spoke 0; 0 < inner < outer | `loopShowsTheGusts`, `flowersShowTheTick` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.05, 0.06, 0.08 > 0; segments ≥ 2; finite centres | `trailsFollowTheRun`, `cursorMarksTheTick` |
| `bevelledBox` clamp | lock cube bevel 0.02 < 0.06; box beads radius 0 | `loopShowsTheGusts` |
| `Mesh.capsule` refusals | radii 0.04, 0.025 > 0; segments ≥ 2; stem length 0.76 > 0; arc length ≥ 1.60 · 2 sin(π ÷ 4) > 0 (distinct heads) | `flowersShowTheTick`, `pollenShowsTheLinks` |
| `Mesh.band` refusals | 0 ≤ inner < outer (ρ_t − 0.20 ≥ 2.20 > 0); bottom < top; segments ≥ 4 | `verdictFollowsThePhysicalJudge` |
| `glyphShape` refusal | circumradius 0.08, 0.10, 0.16 finite and > 0 | `trailsFollowTheRun` |
| `Mesh.beads` refusals (lift) | H + 1 ≥ 2 centres, one shape each, all finite | `trailsFollowTheRun`, `MeshBeadsTests.refusals` |
| `Mesh.merged` `.budget`; empty merge | largest part 8,712 vertices within `MeshBudget.default`'s 262,144 (MeshBuilder.swift:13); every merge has at least one shape (H ≥ 1, L ≥ 2, n ≥ 2) | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 13 items, each a valid mesh | `everySceneFitsItsTier` |
| cache eviction on a witness replay | 152 ≤ 256 entries hold one level's keys on four rows; ≤ 5,370,944 bytes < 32 MiB | `sceneCacheEvictsOldestPastItsCap` (cap seam) |
| `cacheFailure` (`.mesh` through `MeshCache`) | the cached builders' refusals above cannot fire | `cacheEqualsCompileAndCountsPartBuilds` |

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F04 geometry or R03-F06 batching: it must call the shared prism,
extrusion, sector ring, dial mark, sphere, bevelled box, capsule, band, merge, validation, bounds, cache and
batch-planning functions and the shared scene helpers (`SceneMeshBuild`, `SceneRowPlan`, `SphereFraming`,
`ProjectedCoverage`, `PartMeshDrawing`, `MeshCache`, `MeshOutline.glyphShape`), not copy them. It is also rejected if
`PhaseGarden` already held a scene compiler (it did not: before this gate `PhaseGarden/` held `Core/` and `CoreTests/`
only, checked 2026-12-26), if it adds a private copy of the coverage mask, the part drawing, the cache, a glyph outline
or a sector ring, reuses another game's scene types, or keeps a private helper another game would copy instead of
lifting it to VisualCore (the bead stack and the spoke point, clarify Q1, Q2); the phases, blooms, lone counts and
verdicts come from `PhaseGardenRun`, never a second rule.

Identity: sharing glyph shapes, sector rings and bead shapes with Pendulum Timeglass and Color Vaults shares outlines,
not the picture. Pendulum Timeglass shows hanging pendulums over a straight line with motion echoes receding in a
straight stack and one hold dial per pendulum; Phase Garden shows a radial mandala: flowers with petal rings counting
their phase on rays around one gust dial, sawtooth ghost trails rising with the phase along the rays, pollen arcs
between the heads and concentric tick rings where blooms line up. Time-Lock Labyrinth (R03-G20) shares the fixed-step
timeline but moves a traveler through gates on a grid, another mechanic. This gate adds no shader; the shader
signature is R03-G21-05's.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (each through `python3 scripts/migration_ledger.py run-check --gate R03-G21-04 --name <name> --
  <argv>`, relative paths, no shell; final argvs in the plan's §Run-checks, which is the complete list; this table
  names the core ones); `<base>` is the clarify commit or the newer commit of the plan's base rule; `<export>` is the
  relative path of a `git archive HEAD` export outside `~/Documents` (plan §Simulator route; amendment A5):

| Name | Argv |
|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden Packages/ExperiencesRound03/PendulumTimeglass` |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneProbeTests` |
| `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests --skip PhaseGardenScenePinSetTests` |
| `host-scene-a2` | as `host-scene` (further RECORD runs `host-scene-a3`, `-a4` …) |
| `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenScenePinSetTests` |
| `probe-r2` | as `probe` (phase 2, through the compiler) |
| `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` (R03-G21-01 … 03 unchanged; plan row 48) |
| `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenSceneTests PhaseGardenExperienceTests --result-name r03g2104-sim-27-x` (no stills folder exported) |
| `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenStillTests --result-name r03g2104-stills-27-x` (exported `TEST_RUNNER_VC_WRITE_STILLS`, never in the argv) |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2104-pg-api.txt --update` |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests.probeCompileTimeOfTheLargestLevel` |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PhaseGarden\|MoireObservatory'` (the group c filter of ci.yml:316 since `5063511ad`, re-read at the run; past 459 s the fallback rows of clarify Q4) |
| `docs` | `python3 scripts/validate_docs.py` |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run alone) |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (run alone) |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (run alone) |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) |

  Both lifts of clarify Q1 and Q2 are accepted, so the plan adds the VisualCore rows (`host-shared`, `documented-api`,
  `api`, `type-check-scan-vc`, `host-visualcore-scenes`), Pendulum Timeglass's unchanged-pin rows (`pt-unchanged`,
  `pt-pins`, `pt-forwards`, `pt-no-spoke-copy`, `documented-decls-pt`) and the seven-step reference regression in two
  chunks (`reference-1`, and `reference-2-x` from a clone outside `~/Documents`), because VisualCore changes (CLAUDE.md
  rule 13). The iOS 26.5 runs of this game and the still comparison between the runtimes are X-R03-G21's (plan O5). The
  pipe characters inside the filters are regular-expression alternation inside one quoted argument (the table escapes
  them), not shell pipes. A filter matches the full test identifier (module, suite, test): `PhaseGardenSceneTests`
  selects the scene test target, its pin-set suite included, and `PhaseGardenScenePinSetTests` never matches
  `PhaseGardenCurriculumPinSetTests`; the plan checks each filter against the installed suite names. A rerun after a
  failure or a change takes the next free `-rN` of its stem; the RECORD runs are `host-scene`, `host-scene-a2`, then
  `-a3` …; after any edit of the scene tests once pinned, the next free `host-scene-rN` and `pin-set-rN` run before the
  seal. `script-tests-a/b/c` take run-check's `--timeout 900`.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned scene digests), independent replay proof (the replay subset equal on a second compile,
  the other 95 witnesses bounded by arithmetic, and the Swift records equal to the independent model's records
  digests, `271add8b…` over the 200 curriculum scenes), simulator xcresult, the GL stills (PNG with SHA-256, iOS 27.2;
  iOS 26.5 at X-R03-G21; the final look is R03-G21-05's). Signed device samples belong to the device campaign after
  ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Files (installed; line counts in the plan's file table)

- `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift`: part kinds, colour roles, records, part,
  detail table, errors, snapshot, part key.
- `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift`: the layout, the parts, the records and
  the compiler.
- `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift`: the cache on the shared `MeshCache`.
- `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneFixtures.swift`: the ten fixed levels and the
  shared sweeps (800 focus scenes, 1,696 tick scenes, 311 step rows, 411 witness loops).
- `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift`: host tests (counts, records,
  closure, cache, refusals, counterexamples, replay subset, digests).
- `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenScenePinSetTests.swift`: the suite of `pin-set`.
- `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneProbeTests.swift`: the probe; it asserts only the
  number of its lines per kind, never a value.
- `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift`: iOS drawing on
  `PartMeshDrawing`.
- `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenStillTests.swift`: stills (iOS only).
- `docs/apps/phase-garden/stills/ios27/pg-001.png` … `pg-081.png` and `SHA256SUMS`: the GL stills (5 PNGs; the
  `ios26` folder at X-R03-G21).
- Lifts, accepted at clarify (Q1, Q2) and installed in `f622e65c3` (forwarding `0579eafa2`): their VisualCoreScenes
  source and test files, edits to `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md`, and Pendulum
  Timeglass's forwarding edits.
- Edits: `Packages/ExperiencesRound03/Package.swift` (the targets `PhaseGardenScene`, `PhaseGardenExperience`, their
  test targets and library products); `.github/workflows/ci.yml` only if the mirror rule of clarify Q4 moves Phase
  Garden; `README.md` and `docs/automatedtesting.md`.

## Assumptions

- The scene fits the shared sphere framing of the earlier games (`SphereFraming`), sized from the scene's bounding
  sphere; coverage compares the GL frame with the CPU projection of the same meshes, so sub-pixel shapes (the arcs at
  about 0.6 px in pg-061) count on both sides alike.
- The shared Lambert part drawing is enough to prove geometry; the spectral petal states, ghost translucency, trails'
  glow, reversible deformation, emission, bloom and the interpolation between ticks are R03-G21-05.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
- The curriculum facts and counts above were computed by the specify draft's model from the stored curriculum and the
  committed rule text and are re-checked by the plan's model and the planning probe; the Swift values are the
  evidence.
- **Traceability:** builds on R03-G21-01 (rules), R03-G21-02 (board rule, witnesses and replay) and R03-G21-03 (the
  curriculum), all pass; its shape follows R03-G19-04 (the latest recorded scene compiler), R03-G17-04 and R03-G16-04.
