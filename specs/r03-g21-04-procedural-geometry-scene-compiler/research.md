# Research: R03-G21-04 — Phase Garden: procedural geometry scene compiler

Inputs: the clarified spec (specify session and clarify session of 2026-12-26, binding: clarifications 1 … 5 and
clarify Q1 … Q5); the archived `/speckit-plan` prompt of R03-G21-04 with its two canonical overrides; the independent
model of this plan step (`.autonomy/private/lead-scripts/g2104` once the lead installs it: `pgrules.py`,
`pgfixtures.py`, `pgscene.py`, `run_all.py`, `out.txt`; run from the repository root with
`python3 -I .autonomy/private/lead-scripts/g2104/run_all.py`; prediction digest, the SHA-256 of its `out.txt`,
`010f56a3f4dad15253d8e8e81389b2264c55a3aca933a764ffea36a44be3e3f7`), written again from the rule text, not imported
from the specify draft's scratch model, whose structure it follows; the code at `54f1aa76a`; the executed plans of
R03-G19-04 (Pendulum Timeglass, the closest pattern) and R03-G18-04 (Wavefront Weaver, its reconcile R1 … R40); the
simulator route of R04-F03 ("As run (2026-12-26)") and the plan of R03-G16-06 (§Simulator route). Every number below
comes from the model or from committed code with its line; "scratch" marks a value measured by this plan step's
contract compile (a `git archive HEAD Packages/VisualCore` copy outside the repository; §Contract compile).

## Model reproduction first (stops on a mismatch)

`run_all.py` reproduces 29 committed facts before it predicts anything; every one holds:

- the ten fixture fingerprints of R03-G21-01 (PhaseGardenLevelTests.swift:33–42) from the literal levels of
  PhaseGardenTestFixtures.swift:58–137 (canonical JSON, sorted keys, no whitespace, one LF);
- the readout hashes of `r03-g21-fx-small` at its start `010101` and at `020202`
  (PhaseGardenRunTests.swift:47–52): `790d7c7bd9155716261786055abadc0422a1288e6d7fe50ab5f49ecaf00a6d0a` and
  `4630d7a12429fb287c5a5f999e27176b63e3907ca46e24dfd52dfb8702897398`, judged `wilted:8:2` and `synced:8`;
- the nine judgement digests of PhaseGardenRunTests.swift:56–65 (breadth-first over `moves` in slot and value order,
  `impossible` on the two certified levels, so cx-wilt and cx-late share `54b99edf…`); r03-g21-wide's start
  `wilted:43:3`;
- the resource file SHA-256 `5e8d5e204828c8fbc40063cf2919956291ef1531da1ac12523521d62f25c34ca` and R03-G21-03's
  catalog digest `4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9`, both stored and recomputed
  from the fingerprints ("phase-garden" then "<fingerprint> <moveCount> <target line>" per entry,
  `CurriculumText.catalogDigest`, CurriculumText.swift:72);
- per entry: ids pg-001 … pg-100 in order, no start synced, every target synced and a board, the stored moves reach
  the target, the move count equals the moves.

The specify draft's records digest `271add8b…` is reproduced exactly (below); its vertex counts are not (D6,
amendment A2), nor its trail-key count (D7, amendment A3).

## D0 — Reuse audit and the two lifts (clarify Q1, Q2)

- **Bead stack (clarify Q1).** Nothing named `beads`, `BeadShape` or `echoStack` exists in `Packages/VisualCore` at
  `54f1aa76a`, nor at the analyze step; R03-G20-04 (Time-Lock Labyrinth) plans the same lift with the same API since
  its checklist step (it first proposed `Mesh.echoStack` with sphere and box beads only). This gate
  installed one builder for both temporal games and Phase Garden's badges: `Mesh.beads(at:shapes:)` with
  `BeadShape` (`.sphere(radius:segments:)`, `.cube(edge:bevel:segments:)`, `.badge(outline:depth:)`) in
  `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift` (contracts/beads.md). A sphere bead is
  exactly `Mesh.sphere(centre:radius:segments:)` and a cube bead exactly `Mesh.bevelledBox(…).translated(by:)`, the
  two branches of `Mesh.dialMark` (MeshPlacement+DialMark.swift:23–34), then `Mesh.merged` (CurveMeshes.swift:145),
  so Pendulum Timeglass's `echoesMesh` (PendulumTimeglassSceneCompiler.swift:306–318) forwards bit for bit: centres
  (X(x_k(t)), 0.30, z_t), shape `.cube(edge: 0.20, bevel: 0, segments: bevel)` when held into t, else
  `.sphere(radius: 0.12, segments: echo)`. Scratch: `equalsTheDialMarksBitForBit` (a six-tick PT-shaped stack equal to
  the merged dial marks, mesh and digest) passes. **Branch taken:** this
  gate installed first: `f622e65c3` lifts `Mesh.beads` (three shapes) and `SpokeLayout`, `0579eafa2` forwards Pendulum
  Timeglass's two loops and its dial pointer; R03-G20-04 adopts both (O1, ruled).
- **Spoke point (clarify Q2).** `SpokeLayout.point(around:radius:spoke:of:y:)` in
  `Packages/VisualCore/Sources/VisualCoreScenes/SpokeLayout.swift` (contracts/spoke-layout.md): (c.x + r sin θ, y, c.z −
  r cos θ), θ = 2π · spoke ÷ count, the expressions of Pendulum Timeglass's dial pointer (before the forwarding; now
  :365–367 of its compiler) in the same order, and the convention of `Mesh.sectorRing` (spoke 0 to −z, clockwise from
  above; MeshPlacement+SectorRing.swift:11–13). Phase Garden is its first caller, and Pendulum Timeglass's pointer
  forwards to it with the bead loops (lead ruling at analyze, which amends Q2; bits equal, contract §Adopters). Scratch:
  `equalsThePendulumPointerExpression` (bit patterns, counts 2 … 8, every slot) and `sectorsSitOnTheirSpokes` pass;
  installed, `host-shared-r2`.
- **Reused unchanged:** `Mesh.flatPrism` (MeshPlacement.swift:58), `Mesh.band` (:77), `Mesh.sphere` (:121),
  `Mesh.capsule` (:144), `Mesh.translated(by:)` (:25), `Mesh.extrusion` (MeshShapes.swift:160), `Mesh.bevelledBox`
  (MeshShapes.swift:366), `Mesh.sectorRing` (MeshPlacement+SectorRing.swift:26), `Mesh.dialMark`
  (MeshPlacement+DialMark.swift:23), `MeshOutline.glyphShape` (MeshOutline+HueGlyph.swift:40), `Mesh.merged`,
  `Mesh.validate` (MeshValidation.swift:192), `Mesh.digest` (MeshDigest.swift:11), `MeshBounds.sphere(enclosing:)`
  (MeshBounds.swift:41), `MeshCache` (MeshCache.swift:21, `mesh(for:build:)` :65), `SceneMeshBuild.closed`
  (SceneMeshBuild.swift:35), `SceneRowPlan.firstFitting` (SceneRowPlan.swift:28), `FamilyBudget.round3`
  (BatchPlanner.swift:132), `SphereFraming.authoredCamera` (SphereFraming.swift:76), `ProjectedCoverage.mask`
  (ProjectedCoverage.swift:48), `StableHash.sha256Hex` (StableHash.swift:53), `CurriculumText.joined`
  (CurriculumText.swift:60), `PartMeshDrawing` (VisualCoreRendering, PartMeshDrawing.swift:44). Not used:
  `LatticeLayout`, `Mesh.tube`.
- **Copy check.** None of the contract's new names occurs in `Packages/` at `54f1aa76a`: `BloomPartKind`,
  `BloomColorRole`, `BloomTrailRecord`, `BloomFlowerRecord`, `BloomScenePart`, `BloomSceneDetail`,
  `PhaseGardenSceneError`, `BloomSceneSnapshot`, `PhaseGardenSceneCompiler`, `BloomSceneCache`,
  `PhaseGardenGeometryDrawing`, `BloomPartKey`, `BeadShape`, `SpokeLayout`, and the suites
  `PhaseGardenSceneTests`, `PhaseGardenScenePinSetTests`, `PhaseGardenSceneProbeTests`, `PhaseGardenStillTests`,
  `MeshBeadsTests`, `SpokeLayoutTests`. The prefix is `Bloom…` (the Core's `BloomTick`, `BloomJudgement`), not
  `Garden…`: Standing Wave Garden already declares `GardenPartKind`, `GardenColorRole`, `GardenScenePart`,
  `GardenSceneDetail`, `GardenSceneSnapshot` and `GardenSceneCache` (StandingWaveGarden/Scene, used by its
  Experience at StandingWaveGardenGeometryDrawing.swift:33). `PhaseGarden/` holds `Core/` and `CoreTests/` only. The
  compiler holds no `polar(` call, no `Double.pi / 4` and no `sin(`/`cos(` (every spoke through `SpokeLayout`,
  every bead through `Mesh.beads`; checked by `no-copy-pg` over the three scene files).
- **API baseline.** `docs/api/visualcore-public-api.txt` has 6,552 lines at `54f1aa76a` (one `#` header, 6,551
  declarations). The lifts add four lines and remove none: `VisualCoreScenes | enum | public enum BeadShape:
  Sendable, Equatable`, `VisualCoreScenes | func | public static func beads(at centres: [Vec3], shapes:
  [BeadShape]) throws(MeshError) -> Mesh`, `VisualCoreScenes | enum | public enum SpokeLayout` and `VisualCoreScenes |
  func | public static func point(around centre: Vec3, radius: Double, spoke: Int, of count: Int, y: Double) ->
  Vec3` (cases carry no `public` and are not counted, `check_public_api.py`'s DECL pattern): R03-G16-06
  has since added five (`cd247bff2`), so the file holds 6,556 declarations at analyze and 6,560 in 6,561 lines after
  this lift if nothing else lands first. The totals are re-read at the install and the reviewed diff must be +4 / −0 for
  this gate (+0 / −0 when R03-G20-04 lifted both first).
- **Packaged manifests.** None of the nine `docs/apps/*/package-manifest.json` names `PhaseGarden`,
  `PendulumTimeglass`, `VisualCoreScenes` or `MeshPlacement` (`git grep -l` exits 1 at `54f1aa76a`); Pendulum
  Timeglass and Phase Garden are not packaged before their X gates, so the forwarding refreshes no manifest.

## D1 — Layout (clarification 1, clarify Q5)

One fixed polar layout about the origin: flower k on spoke k of n (`SpokeLayout.point(around: .zero, radius:,
spoke: k, of: n, y:)`), its head at radius 1.60; tick t at radius ρ_t = 2.40 + 0.40 t (`tickRadius`) and height
y = 0.24 + 0.06 · phase (`beadHeight`); the gust dial at the centre, slot s on spoke s of L (badge radius 0.50, slot
mark 0.85, pointer 1.00). The bed is `Mesh.band(inner: 0, outer: ρ_H + 0.60, bottom: 0, top: 0.10, segments: 48)`;
its 48-gon has vertices on both axes, so the joint box is ±R in x and z and `MeshBounds.sphere(enclosing:)` centres
at (0, y_max ÷ 2, 0) with radius √(R² + (y_max ÷ 2)²) from the bed's bottom rim. Bed radii over the curriculum 4.2 …
9.4 (pitch 0.40, Q5), the rules' 51.0; lowest y 0 (the bed's bottom; a wilt frame reaches 0.04 below a bead at
y ≥ 0.24), highest y 1.69 (pg levels with three links: 1.40 + 0.12 · 2 + 0.05; 1.115, the glyph tags, without links);
bounding radii 4.237 … 9.438 (analytic; the Swift values are printed by `probe-r2`, `PROBE bounds`). Still radii:
pg-001 4.634, pg-021 5.031, pg-041 5.845, pg-061 8.232, pg-081 7.442.

## D2 — Part meshes (clarification 2)

Seven kinds in scene order: ground 0, loop 0, pollen 0 (only with links), flower 0 … n − 1, trail 0 … n − 1, cursor
0, verdict 0 (only when `physicalJudge` is synced or wilted). The 16 pieces (vertices / triangles; model, and scratch
through the shared builders on all four rows, each closed; names are the probe's):

| Piece | Row 0 | Row 1 | Row 2 | Row 3 |
|---|---|---|---|---|
| `bed` (band, inner 0, 48 segments) | 100 / 192 | 100 / 192 | 100 / 192 | 100 / 192 |
| `bead-sphere` (0.08, bead segments) | 37 / 60 | 37 / 60 | 17 / 24 | 17 / 24 |
| `sphere` (0.05 / 0.06: nudge, slot, pointer) | 145 / 264 | 101 / 180 | 65 / 112 | 37 / 60 |
| `lock-cube` (0.12, bevel 0.02) | 380 / 588 | 212 / 300 | 212 / 300 | 92 / 108 |
| `capsule` (stem 0.04, arc 0.025) | 44 / 72 | 44 / 72 | 22 / 32 | 22 / 32 |
| `ring` (band: corolla, tick ring, sync and hold rings) | 125 / 192 | 125 / 192 | 65 / 96 | 65 / 96 |
| `petals-3` / `petals-12` (sector ring 0.10 … 0.42) | 252 / 156, 1,008 / 624 | 180 / 108, 720 / 432 | 144 / 84, 576 / 336 | 108 / 60, 432 / 240 |
| `dial-8` (sector ring 0.30 … 0.70) | 672 / 416 | 480 / 288 | 384 / 224 | 288 / 160 |
| `pips-6` (sector ring 0.12 … 0.24) | 504 / 312 | 360 / 216 | 288 / 168 | 216 / 120 |
| `box-bead` (0.16, bevel 0) | 24 / 12 | 24 / 12 | 24 / 12 | 24 / 12 |
| `square-frame` (band, 4 segments) | 25 / 32 | 25 / 32 | 25 / 32 | 25 / 32 |
| `glyph-0` … `glyph-3` (flat prisms) | 72 / 44, 18 / 8, 24 / 12, 24 / 12 | same | same | same |

Placements (contract §3 constants; every centre a `SpokeLayout.point` about the origin):

- ground: the bed alone.
- loop: `Mesh.sectorRing(around: (0, 0.10, 0), inner: 0.30, outer: 0.70, heights: 0.18 gusting / 0.06 calm per
  slot, share: 0.8, firstSpoke: 0, steps: arc)`; per gusting slot s in slot order a flat prism of
  `glyphShape(v − 1, circumradius: 0.10)`, depth 0.03, centre on spoke s at radius 0.50, y 0.30; per slot s in order
  a `Mesh.dialMark` at spoke s, radius 0.85, y 0.16: sphere 0.06 when free, cube 0.12 with bevel 0.02 when locked.
  Merge order: ring, badges, marks.
- pollen: per link i in stored order a capsule of 0.025 between the two heads at y 1.40 + 0.12 i, then `nudge`
  spheres of 0.05 at 0.62, 0.72 and 0.82 of the way from source to target (the first `nudge` of the three).
- flower k at tick s: stem capsule of 0.04 from (head, 0.10) to (head, 0.86); the head, `Mesh.sectorRing` of P_k
  sectors (inner 0.10, outer 0.42, share 0.8, first spoke 0) on y 0.86, petal j 0.12 tall when j < phase_k(s), else
  0.04; the tag, flat prism of `glyphShape(k, 0.08)`, depth 0.03, centre y 1.10; the corolla `Mesh.band(0.46, 0.52,
  0.86, 0.92)` moved to the head when k bloomed into s; when S_k ≥ 1 the pip ring, `Mesh.sectorRing` of S_k sectors
  (inner 0.12, outer 0.24) on y 0.10 at the head, pip j 0.10 tall when j < lone_k(s), else 0.04.
- trail k: `Mesh.beads(at:shapes:)` of one bead per tick t = 0 … H at (spoke k, ρ_t, y_t): `.sphere(radius: 0.08,
  segments: bead)` when k did not bloom into t (and at t = 0); `.badge(outline: glyphShape(k, 0.16), depth: 0.05)`
  when every flower bloomed into t; `.cube(edge: 0.16, bevel: 0, segments: bevel)` when k bloomed while some flower
  did not.
- cursor: `Mesh.band(ρ_s − 0.03, ρ_s + 0.03, 0.10, 0.19)` (0.03 above the verdict rings) and a sphere of 0.05 on spoke
  (s mod L) of L at radius 1.00, y 0.16 (the slot of the step from s to s + 1).
- verdict: `synced(T)`, the sync ring `Mesh.band(ρ_T − 0.20, ρ_T + 0.20, 0.10, 0.16)` and, when hold > 0, the hold
  ring `Mesh.band(ρ_{T+hold} − 0.05, ρ_{T+hold} + 0.05, 0.10, 0.16)`; `wilted(t, f)`, one `Mesh.band(0.20, 0.26,
  −0.04, 0.04, segments: 4)` moved to flower f's bead of tick t.

Shapes merged into one part never share a position (model gaps, printed by `PROBE gaps`): beads 0.080 radially (pitch
0.40, largest reach 0.16), loop badges 0.005 above their sectors, slot marks 0.065 outside the sectors (a cube's
corner 0.085 from its centre), arcs 0.020 apart between neighbouring beads (pitch 0.12, beads 0.05), tag 0.105 above
the tallest petal, corolla 0.040 outside the petals, pip ring 0.080 around the stem, stem 0.060 inside the head's hole.
A nudge bead sits on its own arc and a stem's cap ends inside no other shape; interpenetration within a part is
allowed (Pendulum Timeglass's rod enters its bob); closure is the combinatorial check of the shared validation on
welded positions. Shapes of different parts may interpenetrate (the tick ring, y 0.10 … 0.19,
stands in the sync or hold ring of its tick, whose top is 0.16, and touches a bead at phase 0, whose bottom is 0.16).

## D3 — Records and digest (clarification 5)

Records per part (integers only, every list joined by `CurriculumText.joined`): ground `<n>,<L>,<H>`; loop the
normalized loop line, "|", the locked slots or `-`; pollen `<from>><to>+<nudge>` joined by ";"; flower k
`<phase>,<lone>/<stamina>` then `c` (bloomed with every flower) or `l` (bloomed alone); trail k the phases of ticks
0 … H, "|", per tick `.`, `c` or `l`; cursor `<s>,<s mod L>`; verdict `synced:<T>+<hold>` or `wilted:<t>:<f>`; then
`readout <PhaseGardenRun.readoutHash>` and `judgement <PhaseGardenRun.judge(…).canonicalText>`. `recordsText` = per
part "<kind> <index> <records>\n" and the two closing lines; `recordsDigest` = `StableHash.sha256Hex` of it;
`digest` hashes "pg-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest> <records>\n" and the
same two closing lines. Model values:

- records digest over the 200 curriculum texts at the focus tick, catalog order, start before target:
  `271add8b2eda5b65507f06479c8356d49746d5e080b1f1c28a7c48258bf9e4cb` (the specify draft's value, reproduced);
- counts digest (per scene "<id> <start|target> <kinds> <v0> <t0> … <v3> <t3>\n", kinds g, l, p, f<k>, t<k>, c, v):
  `ee6932837eeec353db4c668c1defd5f10e7069ed1a08ebfc2cd29ec039448265` (first line `pg-001 start g,l,f0,f1,t0,t1,c,v
  2857 3212 2297 2620 1637 1660 1333 1324`);
- still targets: pg-001 `bfbf205a…`, pg-021 `8c35b7c6…`, pg-041 `ac2ebe7c…`, pg-061 `3c866448…`, pg-081
  `cb658e55…`; pg-096 target `3b642e22…`; pg-018 start `a421530e…`; pg-042 target `c3f8e66a…`; pg-022 start
  `472c074d…`;
- fixtures: fx-small start `2101368d…`, `020202` `2b4ce48a…` (both the specify draft's), cx-wilt start `f23cab42…`
  (`judgement impossible`, verdict `wilted:1:1`), locked start `39353b4f…`, wide start `a8d61b72…`.

## D4 — The run as geometry (clarification 3)

One `PhaseGardenRun.readout(level, gusts)` (Run.swift:145) per snapshot gives every tick's phases, bloom list (cascade
order) and lone counts; every flower, trail, cursor and verdict record is read from it. The verdict is
`readout.judgement` (= `physicalJudge`, Run.swift:163; never `impossible`); the judgement text is `judge(…)`
(Run.swift:154); the readout line `readoutHash` (Run.swift:289). A bloom code is `c` exactly when the tick's bloom list
holds all n flowers and `l` when the flower is in a shorter list (counterexample 2); a bloom is read from the list,
never from phase + 1 + gust (counterexample 1). Because the cascade and the lone rule couple the flowers, a trail and
a flower part depend on the whole loop; they are keyed by their records (D7). A board needs no normalization:
`isBoard` (PhaseGardenSolver.swift:266) implies every value is 0 … n, so `normalized` (Run.swift:385) returns it.

## D5 — Validation order and error mapping (FR-R03G2104-012)

Tier (0 … 3) → tick (0 … H) → `isBoard`'s checks split by reason in its order: "slots" (count ≠ loop), per slot s in
order "slot <s>" (a value outside 0 … n), per locked slot s in the level's order "locked <s>" (value ≠ stored gust)
→ budget lookup (`FamilyBudget.round3(.temporalPuzzles, tier:)`, its error → `.tier`) → records → per row parts and
plan. `PhaseGardenSceneError.reasonCode` is "r3-g21.scene" for every case. Refusal cases for `refusals` (eight):
tier −1 and 4, tick −1 and H + 1, "slots" (one value more), "slot 1" (value n + 1), "slot 0" (value −1), "locked 1"
(r03-g21-locked with slot 1 changed); a refused snapshot leaves a fresh cache's `levelBuilds` and `partBuilds` at 0.
Population (R03-G19-04 analyze A5's shape, `run_all.py`): per curriculum start and slot s, slot s set to each of −1 …
n + 1, plus each start with one value more and one fewer: 3,380 loops, 1,556 boards, refused "slots" 200, "slot <s>"
1,080, "locked <s>" 544; `boardReason` must be nil exactly where `isBoard` holds (model: it is, on all 3,380).

## D6 — Detail rows and budget (clarification 4)

Rows (bevel, sphere, capsule, ring, arc steps, bead segments): 0: 3, 6, 3, 24, 6, 3; 1: 2, 5, 3, 24, 4, 3; 2: 2, 4, 2,
12, 3, 2; 3: 1, 3, 2, 12, 2, 2. The ring segments are multiples of 12, so a ring has a corner on every ray of 2, 3 and 4
flowers (plan O8, A8). Budgets (BatchPlanner.swift:118–121): vertices 196,608 / 117,964 / 68,812 / 39,321, draw calls
48, instances 4,096 / 2,457 / 1,433 / 819.

- **Curriculum (800 scenes):** row sums 1,201,391 / 941,759 / 680,367 / 529,455 vertices and 1,394,620 / 1,086,172 /
  700,272 / 515,376 triangles; parts 7 (1 scene), 8 (39), 10 (43), 11 (117); 196 verdict parts of 200; 0
  step-downs; every scene strictly fewer vertices row by row. Largest pg-096 target (tick 14, 11 parts) 9,887 /
  7,799 / 5,487 / 4,263; least pg-018 start (tick 2, 8 parts) 2,682 / 2,170 / 1,554 / 1,274
  (on row 3 pg-017's start is the least, 1,237).
- **Every tick 0 … H** of the 200 loops at row 3: 1,696 scenes, largest 4,263 (pg-096 target at tick 14).
- **Rules bound** (amendment A1 of R03-G17-04, reachability ignored; 13 parts: 4 flowers of period 12, stamina 6,
  all bloomed; 12 links of nudge 3; loop 8, every slot gusting flower 0, **7 slots locked** (the level refuses
  locking every slot, PhaseGardenLevel.swift:16, :194); horizon 120 with every bead the shape of most vertices for its
  flower; both verdict rings): 39,426 / 48,528, 34,658 / 42,040, 26,839 / 20,080, 23,975 / 16,120 (vertices /
  triangles). The specify draft's 39,661 / 34,559 / 26,986 / 23,890 locked all eight slots (amendment A1). Each row
  fits its own tier (no legal scene steps down); row 0's bound exceeds tier 3's 39,321, which matters to nothing
  (tier 3 uses row 3). Largest part trail 0: 121 twelve-gon badges, 8,712 / 5,324 on every row.
- **Step-down seam** (pg-096 target, tier 0): a 6,000-vertex budget gives row 2 (5,487), 5,000 row 3 (4,263), 4,000
  `.budget(tier: 0, vertices: 4263)`.

## D7 — Cache (FR-R03G2104-010)

`BloomSceneCache`: the level-only meshes (ground, pollen) per row in a dictionary (`levelBuilds`, read by key only);
loop, flower and trail parts in one `MeshCache(maxEntries: 256)` (default 32 MiB). A key must name the part's records
exactly, and a trail record does not fit in 64 bits (up to 121 phases), so the cache interns each "<kind> <index>
<records>" text to an id in first-seen order (`recordIDs: [String: Int]`, looked up by key only, never iterated) and
keys `UInt64(((row · 3 + kind) · 4 + index) · 4,096 + id)`, kind 0 loop, 1 flower, 2 trail. When 4,096 ids are
interned, the table and the `MeshCache` are cleared together (`removeAll`) before the next text is interned, so an
id names one record until the reset and no stored mesh outlives its id; a level's witness walk interns at most 38. Exact
(no hash collision possible) and deterministic. The cursor and the verdict are built per snapshot.
`partBuilds` = `MeshCache.misses`.

- Model over the 411 witness loops at their focus ticks: 2,245 distinct (kind, index, records) keys per row in total,
  at most 38 in one level (pg-096); trail keys 985 in total, at most 18 per level. 38 keys × 4 rows = 152 entries:
  above the spec's proposed 128, so the plan takes 256 (Pendulum Timeglass's capacity; amendment A4).
- Bytes (`Mesh.byteSize`, MeshCache.swift:8: 32 per vertex, 4 per index): largest cached curriculum part 141,520
  (3,005 / 3,780 at row 0); one level's witness keys on four rows at most 5,370,944 (pg-096); a rules-bound trail part
  342,672, so 128 such entries would hold 43,862,016 bytes and the 32 MiB cap evicts first under the rules.
- Step check over all 311 witness edits, both loops compiled at the focus tick of the edited loop, a part counted as
  changed when present in only one scene or when its mesh or records differ: loop 311, flower 307, trail 311 (52, 122
  and 137 edits change one, two and three trails), verdict 193, ground, pollen and cursor 0 (`PROBE steps`).
- Eviction seam `init(level:partCap:)` (cap 4 in `sceneCacheEvictsOldestPastItsCap`); intern seam
  `init(level:partCap:internCap:)` (cap 8 in `internTableResetsWithTheCache`).

## D8 — Drawing and stills (spec §GL-still acceptance)

`PhaseGardenGeometryDrawing` is Pendulum Timeglass's drawing (PendulumTimeglassGeometryDrawing.swift, 206 lines,
11 public lines; `color(_:)` at :111) with Phase Garden's types and the seven colours of the spec, over the shared
`PartMeshDrawing<BloomPartKey>`. Stills: pg-001, pg-021, pg-041, pg-061, pg-081 at their targets and sync ticks (3,
4, 6, 10, 8), tier 0, 256 × 256, clear black. Still scenes (parts / vertices / witness cache keys / witness edits):
pg-001 8 / 3,267 / 10 / 1; pg-021 10 / 4,868 / 19 / 2; pg-041 11 / 6,108 / 25 / 3; pg-061 11 / 8,437 / 27 / 4;
pg-081 11 / 8,323 / 32 / 5. Scale: the authored camera stands 2.2 r away with a field of view of π/3
(SphereFraming.swift:72–79), so 256 px span about 2.54 r: 21.8 px per unit for pg-001 (r 4.634) down to 12.2 for
pg-061 (r 8.232). A sphere bead (0.16) spans 3.5 … 2.0 px, a pollen arc (0.05) 1.1 … 0.6 px, the cursor ring (0.06
wide) 1.3 … 0.7 px; coverage compares the GL frame with the CPU projection of the same meshes
(`ProjectedCoverage`), so sub-pixel shapes count alike on both sides.

Installed: PhaseGardenGeometryDrawing.swift, 205 lines. `stills-27-x` and `sim-27-x` (iOS 27.2) print equal values, and
`docs/apps/phase-garden/stills/ios27/SHA256SUMS` holds the same hashes; stray is 0.0 on all five:

| Still | SHA-256 | Covered pixels | Drawn |
|---|---|---|---|
| pg-001 | `9766898e…` | 16,085 | 0.98471 |
| pg-021 | `8cbb20be…` | 15,972 | 0.98516 |
| pg-041 | `abec1eb9…` | 15,994 | 0.98581 |
| pg-061 | `9f3aa0ec…` | 15,718 | 0.99071 |
| pg-081 | `53dff46a…` | 15,852 | 0.98959 |

## D9 — CI group (clarify Q4)

Group c (ci.yml:316, filter `PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|`
`TimeLockLabyrinth|PhaseGarden|MoireObservatory`) last mirrored at 397.6 s (`R03-G21-03.ci-mirror-c`; Phase Garden's
core target "165 tests in 14 suites" in 25.4 s of it). Pendulum Timeglass's scene target took 96.4 s inside its
mirror; Phase Garden's scene work is about 1.7 times larger (row sums 3.35 M against 1.98 M vertices; 1,696 against
1,548 tick scenes), so its scene suites are estimated at 100 … 170 s, and group c with them at 500 … 570 s: above the
459 s move line. Rule (Q4): `ci-mirror-c` on the committed scene tree before the scene commit is pushed; above 432 s a
recorded warning; above 459 s Phase Garden moves to group e beside Pendulum Timeglass in its own dated `ci.yml`
commit, proven by `ci-mirror-e` and `ci-mirror-c-r2`; if group e then passes 459 s, a new group with Phase Garden
alone at the next free letter (R03-G16-06 takes f, so g is expected: `ci-mirror-g`, `ci-mirror-e-r2`). R03-G20-04
plans to move Time-Lock Labyrinth to group e; with it there, group e (143.3 s plus Time-Lock
Labyrinth's) plus Phase Garden's 125 … 195 s is likely above 459 s, so the new group is the probable end (O4, ruled:
measure first). Never moved before a measurement. The committed filters are read from `ci.yml` at the run, since both
groups move with other gates. A mirror that stops at 540 s leaves a failed attestation; `seal` lists it under failed
attempts and still seals on the passing ones, so the measurement does not block the gate.

State at reconcile (2026-12-26): `5063511ad` moved Time-Lock Labyrinth from group c to group e. Group c (ci.yml:316) is
`PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PhaseGarden|MoireObservatory`, group e
(:335) `PendulumTimeglass|TimeLockLabyrinth`, group f (:339) `ColorVaults`. The estimate above was made with Time-Lock
Labyrinth in group c. Group c took 455 s; Phase Garden moved to the new group g, 150 s.

## D10 — Numeric stability

Integer records only. Positions are binary64 from integers and decimal constants: ρ_t = 2.40 + 0.40 t (one product,
one sum), y = 0.24 + 0.06 · phase, the spoke point's libm `sin` and `cos` of 2π · spoke ÷ count, the pollen bead's
a + f · (b − a) per component, and the shared builders' libm `cos`/`sin` (spheres, capsules, bands, sector rings) and
`sqrt` (capsule frame), equal on the host, iOS 27.2 and 26.5 in every earlier round-three scene. With n = 2, spoke 1
gives sin π ≈ 1.2e-16, not 0: deterministic, and the same on every platform. No float decides a phase, bloom, lone
count or verdict. Tests compare positions within 1e-9 and the five scene digests bit for bit.

## D11 — Pins (RECORD rule)

The five scene digests (pg-001, pg-021, pg-041, pg-061, pg-081 at their targets and sync ticks, tier 0) started as
"RECORD"; `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and passes while a value is "RECORD";
`PhaseGardenScenePinSetTests.noDigestIsRecord` fails while any is, so `host-scene` and `host-scene-a2` skip that
suite. The lead writes them only when two exit-0 runs on one tree print equal values (each log holds exactly five lines
matching `^PROBE scene-digest pg-0[02468]1 [0-9a-f]{64}$`), then runs `host-scene-r2` and `pin-set`. A simulator digest
that differs fails `sim-27-x` (or the iOS 26.5 run of X-R03-G21); the difference is traced to its builder or libm call,
never pinned per platform. No scratch digest exists (the compiler was not drafted at plan; §Contract compile).

Pinned 2026-12-26 after `host-scene-b` and `host-scene-a2-b` printed equal values; held by `host-scene-r2` and, on
iOS 27.2, `sim-27-x`; `pin-set` shows that none is "RECORD":

| Level | Scene digest (debug build, tier 0) |
|---|---|
| pg-001 | `b978d477967d0762c2eb90181966defa039e10393fc2b2e7c23b4314d4437f7f` |
| pg-021 | `df69d7b24675308ad2caa3e2bfb735ce2f76e4daa048e87988498a34f69598ea` |
| pg-041 | `b0967088e692729ce12b8d1ad48f6114da5e09c574d2efe8fe64203fd1b398d6` |
| pg-061 | `4539316c792d12e80628bb28c18732bab93809269688d5d68ccf1cc63e0fd1d5` |
| pg-081 | `e1a38993ccb8436b3e586f5f87d377e71d5c4c5f304e3101f60f388e92e4d9f4` |

Amendment 2026-12-26: the pins are debug values. An agent's release run in a clone printed five other digests; on
pg-001 every position was bit-identical and 16 normals differed by at most 5.6e-16, because optimised code returned
another last bit of sin or cos for some angles in the shared `MeshOutline.annularSector`. `digestsArePinned` is
therefore run in debug only; the release run-check filters to the probe test and compares no digest.

## D12 — Memory budget

At 64 bytes per CPU vertex and 12 per triangle (the snapshot's `Mesh` arrays of `Double` vectors and `UInt32`
indices): rules bound row 0 3,105,600 bytes; largest curriculum scene (pg-096 target, 9,887 / 11,904) 775,616 bytes.
GPU copies (`MeshRenderer`: 24 bytes per vertex, 4 per index): rules bound 1,528,560 bytes, pg-096 380,136. Cache: D7.
Arithmetic only (`PROBE memory`); device memory waits for ImplementationLock-100.

## D13 — Reasons that cannot fire on valid input (asserted; spec table)

| Reason | Argument | Test |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules bound 39,426 / 34,658 / 26,839 / 23,975 within 196,608 / 117,964 / 68,812 / 39,321 | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | 800 focus scenes and 1,696 tick scenes compile closed | `everyCurriculumLevelCompiles`, `everyTickCompiles`, `everyPartIsClosed` |
| `flatPrism` refusals (badges, tags) | 3, 4 or 12 distinct points of positive area; depths 0.03, 0.05 | `loopShowsTheGusts`, `trailsFollowTheRun` |
| `sectorRing` refusals | L ≥ 2, P ≥ 3, S ≥ 1; heights 0.04 … 0.18; share 0.8; first spoke 0; 0 < inner < outer | `loopShowsTheGusts`, `flowersShowTheTick` |
| `Mesh.sphere`, `dialMark` refusals | radii 0.05, 0.06, 0.08; segments ≥ 2; finite centres | `trailsFollowTheRun`, `cursorMarksTheTick` |
| `bevelledBox` clamp | lock cube bevel 0.02 < 0.06; box beads bevel 0 | `loopShowsTheGusts` |
| `Mesh.capsule` refusals | radii 0.04, 0.025; segments ≥ 2; stem 0.76; arc ≥ 2 · 1.60 sin(π ÷ 4) | `flowersShowTheTick`, `pollenShowsTheLinks` |
| `Mesh.band` refusals | 0 ≤ inner < outer (ρ_t − 0.20 ≥ 2.20); bottom < top; segments ≥ 4 | `verdictFollowsThePhysicalJudge` |
| `glyphShape` refusal | circumradius 0.08, 0.10, 0.16 | `trailsFollowTheRun` |
| `Mesh.beads` refusals (lift) | H + 1 ≥ 2 centres, one shape each, finite | `trailsFollowTheRun`, `MeshBeadsTests.refusals` |
| `Mesh.merged` `.budget`; empty merge | largest part 8,712 vertices within `MeshBudget.default` 262,144 (MeshBuilder.swift:13); every merge ≥ 1 shape | `rulesBoundFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; tiers 0 … 3 in the table | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 13 items, each a valid mesh | `everySceneFitsItsTier` |
| cache eviction on a witness replay | 152 ≤ 256 entries; ≤ 5,370,944 bytes < 32 MiB | `sceneCacheEvictsOldestPastItsCap` |
| `cacheFailure` (`.mesh` through `MeshCache`) | the cached builders' refusals above cannot fire | `cacheEqualsCompileAndCountsPartBuilds` |

## D14 — Replay strategy and test cost (spec §Replay strategy)

Subset at tier 3, compiled twice and compared whole: the witnesses of the five still levels (pg-001 1 edit, pg-021 2,
pg-041 3, pg-061 4, pg-081 5: 20 loops with the starts) and fx-small's three-edit path to `020202` (4 loops), 24 in
all; the step check over all 311 edits; the cache against `compile` on all four rows for the five still levels and
`r03-g21-wide`; the 2,245 keys over all 100 witnesses (`probeLines`). Cost bound for the other 95 witnesses:
the 411 settings at tier 3 hold 1,169,988 vertices (model; 1,144,468 before amendment A8), printed at implement as
`PROBE replay-all-ms` (one serial compile each; estimate 8 … 16 s from Pendulum Timeglass's 7.2 s for 813,161 vertices).
Estimates of the shared walks in debug, from Pendulum Timeglass's measurements scaled by 1.7 (D9): sweep 11 … 26 s
alone, 70 … 100 s inside a full run; tick sweep 70 … 150 s inside a full run; step rows and the cache walk 25 … 60 s
each. Each is a `static let` computed once per process in parallel; no test re-runs them; a test above 30 s whose time
is the wait for a shared static is recorded at implement, not shortened. Measured: §Measurements at implement.

## D15 — Simulator route (2026-12-26 environment)

Simulator test runs started from the repository under ~/Documents hang (the runner blocks in `open()`; memory note of
2026-12-26). As R04-F03 ran its runs (plan "As run (2026-12-26)", tasks T-012, T-014) and R03-G16-06 planned them:
commit first; replace the export folder `<export>` (outside ~/Documents) with `git archive HEAD` of the whole tree;
APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` into the same relative place (the
VisualCoreRendering binary targets, Package.swift:25–27 of that package, are not in an archive; settled for an
ExperiencesRound03 export on 2026-12-26 by a 61-test suite on iOS 27.2, O3); run the export's own
`scripts/xcodebuild_package.py` from the repository root by a relative path (its `ROOT` is the script's parent,
xcodebuild_package.py:25, so the package, DerivedData and result bundle are the export's); stills go to the export's
`docs/apps/phase-garden/stills/<runtime>` (an exported `TEST_RUNNER_VC_WRITE_STILLS`, never in an argv), are copied into
the repository and compared byte for byte. The reference regression's chunk 2 runs from an APFS clone `<clone>` of the
working tree as `R04-F03.reference-2-x` did; chunk 1 (no simulator test) runs in the repository. The script knows
`build`, `build-for-testing` and `test`, but no `test-without-building`, so row 23 stays one `test` run; a warm-up with
`--action build-for-testing` in the same export fills the same DerivedData first. The script's 180 s execution
allowance did not stop a Swift Testing test of 218 s (`R03-G04-09.adoption-sim27-ripple-script`), so a scene test that
waits longer than that for a shared static still finishes. Each tick records the
exported HEAD and the tree hashes of `Packages/ExperiencesRound03`, `Packages/VisualCore` and
`Packages/VisualCoreRendering`.

As run: `sim-27-x` and `stills-27-x` ran from one export of `e4068247a`, whose folder and warm build were shared with
R03-G16-06; `reference-2-x` ran from the clone at `0579eafa2`.

## Contract compile (plan step, 2026-12-26; scratch, not evidence)

`git archive HEAD Packages/VisualCore` (at `54f1aa76a`) into a scratch folder outside the repository; the two lift
files of contracts/beads.md and contracts/spoke-layout.md and two test files added; `swift test --filter
'MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests'`: build and run 33.9 s, exit 0, all tests passed
(`MeshBeadsTests` 4: three of the contract's tests and a pieces table; `SpokeLayoutTests` 3; `MeshDialMarkTests` 4).
Printed: bead sphere 37 / 60, box 24 / 12, badge 72 / 44; a 121-bead trail of mixed shapes 5,392 / 4,684, closed; the 16
pieces of D2 on all four rows equal to the model and each closed. Not compiled at plan: the Phase Garden scene and
experience (the ExperiencesRound03 package needs the ANGLE binary targets, and the 5-minute budget of this step), and
Pendulum Timeglass's forwarding (its five pins under `Mesh.beads` were proven at implement by `pt-unchanged`; the
bit-for-bit equality of the call sequence is proven by the scratch test above). The installed files are the agents',
retested by the lead.

## Spec amendments found at plan (applied to the spec at checklist, 2026-12-26)

- **A1** Rules bound: 7 locked slots, not 8 (a level locks at most loop − 1): 39,426 / 34,658 / 26,839 / 23,975
  vertices with triangles 48,528 / 42,040 / 20,080 / 16,120 (clarification Q4, nonfunctional guardrails, §Reasons,
  §Limits, §Memory, `rulesBoundFitsEveryTier`).
- **A2** Vertex counts: a plain box bead has 24 vertices (`bevelledBox` radius 0, MeshShapes.swift:357–358; scratch
  24 / 12), not 20; every scene with a lone bloom gains 4 vertices per box bead (462 box beads over the 200
  scenes of each row, so 1,848 vertices per row sum): row sums 1,201,391 / 941,759 / 680,367 / 529,455; largest pg-096
  9,887 (row 3 4,263); least pg-018 2,682; pg-041 6,108, pg-061 8,437, pg-081 8,323; fx-small start 7,849; wide start
  26,620; tick sweep largest 4,263 (SC-R03G2104-001, §Model predictions, Edge cases). Triangles and records are
  unchanged.
- **A3** Trail keys: 985 distinct (trail record) keys over the 100 witnesses (at most 18 per level), not 1,123 (the
  draft keyed by the full bloom lists, which the mesh does not show); all cached keys 2,245, at most 38 per level
  (SC-R03G2104-005, FR-R03G2104-010).
- **A4** Cache capacity 256, not 128 (38 keys × 4 rows = 152; nonfunctional guardrails, §Reasons).
- **A5** Exit gates: the simulator rows run from a `git archive` export (`sim-27-x`, `stills-27-x`,
  `reference-2-x`; D15; iOS 26.5 at X-R03-G21); the table is not the complete list (plan §Run-checks); the lift rows are
  added (Q1, Q2 accepted).
- **A6** Edge case wording: pg-022's lone pair blooms at tick 1 both after its first edit (`2332`) and at its target
  (`2312`); the spec calls `2312` "after its first edit".
- **A7** Type prefix `Bloom…` (D0 copy check: the `Garden…` scene names are Standing Wave Garden's).
- **A8** Ring segments 24, 24, 12, 12 (plan O8, accepted 2026-12-26; clarification Q4, FR-R03G2104-007): the counts
  first proposed for rows 1 and 3 put ring edges, not corners, on some flower rays. Rows 0 and 2 and every record are
  unchanged; the vertex and triangle counts of rows 1 and 3, the counts digest and the prediction digest above are the
  rerun's.

## Analyze additions (2026-12-26)

The model gained the `pips-6` piece, pg-022 after its first edit (`2332`: tick 4, 10 parts, 4,114 / 4,556, 3,242 /
3,580, 2,388 / 2,352, 1,892 / 1,776, `wilted:4:2`), the largest and least scene of every row, the box-bead total (462)
and `probe.txt`. No predicted value changed: only these lines differ from the plan's `out.txt` (digest `5b3fc9eb` then,
the digest above now). The amendments are listed at the end of tasks.md.

## Measurements at implement

Elapsed seconds are the run-check records' `elapsed_seconds` (2026-12-26, host, debug builds); test counts are copied
from the logs. The full list is quickstart §Measured values.

| Check | Elapsed | Test time and count | Estimate (plan) |
|---|---|---|---|
| `host-shared-r2` | 11.1 s | 11 tests in 2 suites | 40 s |
| `host-visualcore-scenes` | 45.2 s | 40.9 s, 858 tests in 87 suites | 60 … 120 s |
| `pt-unchanged` | 192.1 s | 131.6 s, 34 tests in 3 suites | 100 … 140 s |
| `probe` | 21.7 s | 1 test | 60 … 120 s |
| `host-scene-b` / `host-scene-a2-b` | 129.9 s / 122.7 s | 116.6 s / 111.3 s, 37 tests in 2 suites | 100 … 170 s |
| `host-scene-r2` | 136.7 s | 124.5 s, 38 tests in 3 suites | 100 … 170 s |
| `probe-r2` | 128.4 s | 117.6 s, 3 tests | — |
| `host-core` | 40.5 s | 28.5 s, 165 tests in 14 suites | 60 s |
| `sim-27-x` | 160.1 s | 143.9 s, 38 tests in 3 suites; 1.35 s, 3 tests in 1 suite | 150 … 250 s |
| `stills-27-x` | 21.9 s | 3 tests in 1 suite | 15 … 30 s |

- **Failed first runs, kept on record (exit 1):** `build-scene`, `build-scene-b`, `host-scene` and `host-scene-a2`. The
  probe file used fixture names that do not exist, so the test target did not compile. The passing runs are
  `build-scene-c`, `host-scene-b` and `host-scene-a2-b`.
- **`PROBE replay-all-ms`** (411 scenes, 1,169,988 vertices): 11,136.1 (`host-scene-b`), 13,572.5 (`host-scene-a2-b`),
  11,146.5 (`host-scene-r2`), 12,557.5 (`probe-r2`), 10,873.6 (`sim-27-x`); the estimate 8 … 16 s held.
- **Tests above 30 s.** Swift Testing's per-test time includes the wait for the shared statics. In `host-scene-r2`
  `probeLines` reports 112.1 s, the 14 tests that read `sweep` about 110 s, `everyTickCompiles` 103.5 s and
  `witnessStepsRebuildOnlyTheirParts` 98.0 s; the other scene tests report 56.8 s each. No test was shortened and
  nothing is asserted on time. No run came near 540 s, so none was split.
- **Compile time (SC-R03G2104-008):** 12.390 ms for pg-096 in release (`compile-time`, 2026-12-27). The debug values of
  `PROBE scene-compile-ms pg-096` printed
  inside parallel runs (429.5, 214.3 and 418.4 ms on the host, 616.1 ms on iOS 27.2) are not that figure.
- **Model:** the 342 promised lines equal `probe.txt` in every full run, so the counts in those lines (scenes, row
  sums, rules bound, cached keys, steps, bounds, memory) are now also printed by the installed code.
