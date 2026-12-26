# Research: R03-G16-04 — Color Vaults: procedural geometry scene compiler

All facts below were read from the committed source on 2026-12-25 (HEAD 8e14dc566, the clarify commit). Every count
comes from the independent model `.autonomy/private/lead-scripts/g1604` (prediction digest `ea25dd9e…` since the
implement amendment below; `1bbf98a8…` at plan time) or from the committed builders it transcribes. Reconciled with
the installed code on 2026-12-25 (T-R03G1604-035): every decision below is built; values measured by the gate's runs
are marked "Measured".

## D0 — Reuse audit, copy check and the lift (spec clarification 6, clarify 1)

- **Decision, reuse unchanged:** `MeshOutline.polar(radii:samples:from:)` (MeshOutline+Polar.swift:30),
  `MeshOutline.annularSector` (MeshOutline.swift:26), `Mesh.flatPrism(outline:depth:centre:)` (MeshPlacement.swift:58),
  `Mesh.sphere` (:121), `Mesh.capsule` (:144), `Mesh.dialMark` (MeshPlacement+DialMark.swift:23), `Mesh.tube(path:
  radius:sides:caps:closed:)` (MeshShapes.swift:228, rotation-minimizing frames, so a vertical end tangent is legal),
  `CubicBezierChain(points:closed:)` and `position(segment:t:)` (CurveSplines.swift:27), `Mesh.merged`
  (CurveMeshes.swift:145), `Mesh.validate`, `Mesh.digest` (MeshDigest.swift:11), `MeshBounds.sphere(enclosing:)`,
  `SceneMeshBuild.closed`, `SceneRowPlan.firstFitting`, `FamilyBudget.round3(.chromaticLogic, tier:)`,
  `SphereFraming.authoredCamera(centre:radius:)`, `ProjectedCoverage.mask`, `StableHash.sha256Hex` and, on iOS,
  `PartMeshDrawing`, `RenderHost.renderOffscreen` and `StillImageEncoder`. From the Core: `ColorVaultsField.readout`,
  `hues`, `lit`, `walls`, `judge`, `physicalJudge`, `ColorVaultsPuzzle.isBoard`, `ColorVaultsLevel.tree`,
  `turnableGates`, `target(of:)`, `fingerprint`, `HueStep.glyph` (VisualCoreMath, HueRing.swift:121–123).
- **Copy check, the ring of sector prisms:** Gradient Locksmith's `wheelMesh` (GradientLocksmithSceneCompiler.swift:
  197–239) builds S blocks (:213–219) and, for a geared wheel, S teeth (:228–236) as `annularSector` + `flatPrism`
  around the origin, then one `Mesh.merged` (:238). Color Vaults' gate wheel is the same ring with S = 12 around a room
  centre and a height per tile. **Lift:** `Mesh.sectorRing(around:inner:outer:heights:share:firstSpoke:steps:)` in a
  new file `MeshPlacement+SectorRing.swift` of VisualCoreScenes (contract §1): sector j is spoke q = (j + firstSpoke)
  mod S at φ_q = `Double.pi / 2 - 2 * Double.pi * Double(q) / Double(S)`, half span
  `share * (2 * Double.pi / Double(S)) / 2`, outline `annularSector(inner:outer:from: φ − h, to: φ + h, steps:)`, prism
  of depth `heights[j]` centred at `(base.x, base.y + heights[j] / 2, base.z)`; all merged in sector order. Counts:
  6 S (2 steps + 2) vertices and S (8 steps + 4) triangles (S = 12, steps 4: 720 / 432, the model's 12 × 60 / 12 × 36).
- **Bit-for-bit adoption by Gradient Locksmith (proof):** (a) GL's angle is `Double.pi / 2 - spokeAngle(q)` with
  `spokeAngle = 2 * Double.pi * Double(spoke) / Double(sectors)` (:113–115, :185): the same operations in the same
  order; (b) GL's half is `blockShare * sectorAngle / 2` with `sectorAngle = 2 * Double.pi / Double(sectors)`: Swift
  evaluates `share * (…) / 2` left to right, identically; (c) blocks: base (0, 0, 0) gives the centre (0, 0 + d / 2,
  0) = (0, d / 2, 0) exactly; (d) teeth: base y `toothCentre - toothDepth / 2` = 0.17 − 0.03, and (0.17 − 0.03) + 0.03
  is 0.17 in binary64 (checked for this plan: `(0.17 - 0.06 / 2) + 0.06 / 2 == 0.17` is true); (e) `Mesh.merged`
  concatenates positions, normals and uvs and offsets indices by the running vertex count (CurveMeshes.swift:145–166),
  so `merged([merged(blocks), handle])` equals `merged(blocks + [handle])` element for element; (f) the ring's new
  refusals cannot fire for Gradient Locksmith: `offset` is validated to 0 ..< S before any part is built
  (GradientLocksmithSceneCompiler.swift:171), S ≥ 3, the shares are 0.90 and 0.30 and the base is finite. Proof by run:
  `gl-unchanged` (every Gradient Locksmith host suite, its five pinned scene digests at
  GradientLocksmithSceneTests.swift:53–57 and its golden tests unchanged) and `manifest-gl` (only the compiler's hash
  moves in `docs/apps/gradient-locksmith/package-manifest.json`, rewritten with `--write` in the same commit).
- **Considered and left:** `LockPartCodes.blockVertices` (LockPartCodes.swift:58) and its tooth count (:102–109)
  build one sector to count its vertices, not a ring; `GradientLocksmithLookTests.swift:345–367` re-derives one block
  in a test. Neither is a ring copy; both stay. Not lifted (spec Q6): the regular polygon (`polar` with equal radii
  is one), the arched light tube (first use, two shared calls), the nested layout (a game rule).
- **Rationale:** owner rulings of 2026-12-03 (maximal reuse, nothing copied across games). The lift brings one API
  baseline line, VisualCore host and documented-API runs, Gradient Locksmith's proof and the reference regression in
  two chunks. **Alternatives:** see spec clarify 1 (`[Mesh]` return, uniform height, `bottom:` scalar, a private copy).

## D1 — Layout (spec clarification 1)

- Rooms by `ColorVaultsSceneCompiler.layout(_:)` (contract §3), in chamber order: chamber 0 at (0, 0) with radius 4.0,
  depth 0; for each chamber k in index order and its children in chamber order (j = 0 … c − 1, c = child count): φ =
  `Double.pi / 2 + 2 * Double.pi * Double(j) / Double(c)`, offset `childOffset * R`, child x = x_k + offset · cos φ, z =
  z_k − offset · sin φ, radius `childShare * R`, depth d + 1. Floors: bottom `floorStep * Double(d)`, top bottom +
  `floorThickness`. Radii by depth (model, µm): 4,000,000; 1,520,000; 577,600; 219,488.
- Margins (model, over the parent's radius, smallest over the curriculum): ring to hexagon edge 0.007413, ring to
  sibling ring 0.014825, tube start to child ring 0.011600; plan box x ±3.464851 (checklist CHK015:
  a gate pointer on the east or west tile of a depth-1 room at 210° or 330° reaches |x| = 3.464851, 11 times
  at the stored starts and targets; the model's `scene.py` bounds the rooms only), z ±4.000000.
- Measured (`layoutIsTheFixedNest`, every `host-scene*` run): `layout(_:)` equals the formulas above within 1e-9 on
  the 100 levels and the four literal levels; rooms by depth 100 / 191 / 172 / 90, 46 levels reach depth 3; every
  vertex of the 800 scenes lies within x ±3.464851 and z ±4 (+1e-12), the lowest y is exactly 0 and the highest
  y ≤ 1.218700 (lit) or 1.053200 (unlit) within 5e-7; the widest |x| is the pointer sphere's outer edge, 2 cos(π/6) +
  1.14 · 1.52 = 3.4648508…, reached by cv-034, cv-082, cv-086, cv-089 and cv-097. The rooms alone stay within
  x ±3.464102 (`VaultRoom`'s documented range).

## D2 — Part meshes (spec clarification 2; plan-level precisions marked ★)

- **vault 0:** per chamber `flatPrism(outline: polar(radii: [r] × 6, samples: 1, from: π / 2), depth: 0.10, centre:
  (x, bottom + 0.05, z))`, merged in chamber order: 36 n vertices, 20 n triangles. A child's floor bottom lies 0.04
  above its parent's top, so no two floors share a position.
- **gate k:** `Mesh.sectorRing(around: (x_k, bottom_k, z_k), inner: 1.04 r, outer: 1.12 r, heights: h_0 … h_11, share:
  0.8, firstSpoke: 0, steps: arcSteps)` with h_i = 0.18 r when `HueStep(i).isOnArc(from: HueStep(start), width:)` of the
  gate holds, else 0.06 r; then `Mesh.dialMark(at: p, adjustable: !pinned, radius: 0.06 r, cubeSize: 0.12 r, cubeBevel:
  0.03 r, sphereSegments:, bevelSegments:)` with ★ p = (x_k + 1.08 r cos φ_h, bottom_k + h_h + 0.07 r, z_k − 1.08 r sin
  φ_h), φ_h = `hueAngle(h)` = π/2 − 2π h ÷ 12 for the chamber's hue h (laying flat maps outline (u, v) to (u, ·, −v));
  one `Mesh.merged([ring, pointer])`. Vertices: 12 tiles + 145 (sphere, row 0) or 380 (cube, row 0).
- **lights 0:** per lit inner chamber in chamber order a tube through ★ the Q + 1 points `chain.position(segment: 0,
  t: Double(q) / Double(Q))` of `CubicBezierChain(points: [P0, P0 + (0, H, 0), P3 + (0, H, 0), P3], closed: false)`,
  P0 = (x_p + 0.04 R u_x, top_p + 0.02, z_p + 0.04 R u_z) with u the unit plan direction to the child, P3 = (x_k,
  top_k + 0.02, z_k), H = 0.25 + 0.5 · plan distance of the two room centres; `Mesh.tube(path:radius: 0.06 r_k,
  sides:, caps: true, closed: false)`: (Q + 3)(sides + 1) vertices, 2 sides (Q + 1) triangles. The plan projection
  is P0 + (P3 − P0)(3t² − 2t³), strictly increasing on (0, 1], so the samples are distinct and the tube's "2 distinct
  points" refusal cannot fire.
- **targets 0:** per targeted inner chamber a prism of thickness 0.05 r centred at (x, top + 0.40 r, z): a hue target
  t's glyph `HueStep(t).glyph` (shape 0 circle: `polar` 12 equal radii ★ from π/2; 1 triangle: 3 from π/2; 2 square:
  4 from π/4; 3 diamond: 4 from π/2; circumradius 0.30 r) with `marks` spheres of radius 0.05 r ★ centred on the room's
  x at x + (m − (marks − 1) / 2) · 0.14 r, m = 0 … marks − 1, centre y = top + 0.40 r + 0.025 r + 0.01 r + 0.05 r; a
  dark target the star `polar(radii: [0.30 r, 0.12 r] × 4, samples: 1, from: π / 2)`, no marks. Merged in chamber
  order. The part depends on the level and the row only (clarify 2).
- **clashes 0:** per clashing wall [a, b] in the judgement's order (index i) `Mesh.capsule(from: (x_a, y, z_a), to:
  (x_b, y, z_b), radius: 0.03, segments:)`, y = max(top_a, top_b) + 0.30 + 0.01 · i.
- ★ marks the three choices the spec left open (circle start angle, mark row centring, the pointer and sample
  formulas); none changes a count; the scene digests pin them (D11). Spec clarification 2 now states the first two
  (fixed at the checklist step, CHK011 and CHK015).

## D3 — Records and digest (spec clarification 4)

- Records (integers): vault `<k>:<parent or ->:<depth>:<hue>:<l|d>` joined by ";"; gate `<shift>,<start>,<width>,
  <pinned>,<blocked>` with blocked = parent lit ∧ `isOnArc`; lights the lit inner chambers joined by ","; targets
  `<k>:<stored target>:<holds>` joined by ";" with holds = `readout.chambers[k].targetHolds == true`; clashes
  `<a>-<b>` joined by ",", equal to the judgement's clashing walls (physical judgement for a certified level).
- `digest`: `StableHash.sha256Hex` of the UTF-8 of "cv-scene 1\n", "<tier> <detail row>\n", per part "<kind> <index>
  <mesh digest> <records>\n", "judgement <text>\n". `recordsDigest` (new, for the model): the same without the header
  and the mesh digests, "<kind> <index> <records>\n" per part and "judgement <text>\n"; it equals the model's
  `records_digest` (still cv-001 target `675045207d36bced…`, start `a611647d7118de3a…`).
- Curriculum-wide predictions derived from the model's own functions (lead-scripts g1604 `derive.py`, which imports
  `run_all` unchanged): over the 200 scenes in curriculum order, SHA-256 of the lines "<id> <start|target> <64-hex
  recordsDigest>\n" = `aae02070dc576c04d9c994a0e43ac13d00fd311cf7b0572fcfbde2c76603d161`, and of the lines "<id>
  <label> <kinds> <v0> <t0> <v1> <t1> <v2> <t2> <v3> <t3>\n" (kinds like `v0,g1,l0,t0,c0`) =
  `8de3a57387640a931e72ddabd3c8e650e8bc7cbdc4c018203991225e89890dd7`. Both are asserted, not recorded.

## D4 — Detail rows and budget (spec clarification 3)

| Row | arc steps | sphere | capsule | bevel | tube sides | samples Q | budget (inst., draws, vertices) |
|---|---|---|---|---|---|---|---|
| 0 | 4 | 6 | 4 | 3 | 10 | 16 | 2,048 / 64 / 196,608 |
| 1 | 3 | 5 | 3 | 2 | 8 | 12 | 1,228 / 64 / 117,964 |
| 2 | 2 | 4 | 3 | 2 | 6 | 8 | 716 / 64 / 68,812 |
| 3 | 1 | 3 | 2 | 1 | 4 | 6 | 409 / 64 / 39,321 |

Model: rules maximum 21,727 / 15,523 / 12,077 / 7,527 vertices (15 parts); largest curriculum scene cv-096 start
15,721 / 11,421 / 8,767 / 5,513; least cv-019 start 1,106 / 874 / 658 / 458; row sums over the 200 scenes 1,276,758 /
938,586 / 715,558 / 456,606. Row 0's maximum is below tier 3's 39,321, so no legal scene steps down; the step-down is
tested with a synthetic budget. Row 3's counts lie inside the shared clamps (sphere ≥ 2, bevel 1 … 16, tube sides
3 … 256, annular steps ≥ 1). The probe (T-R03G1604-008) re-measures the pieces and the rules maximum from the Swift
builders before the compiler is written.

Measured (2026-12-25): `probe` (phase 1, before the compiler) and `probe-r2` (phase 2, through the compiler, 33.6 s,
334 lines) print every piece and the rules maximum above (row 0 pinned gate 1,100 / 1,020, row 3 380 / 252; rules
maximum 21,727 / 15,523 / 12,077 / 7,527 with 15 parts) and, from the shared sweep, the row sums, cv-096 start as
the largest (15,721) and cv-019 start as the least (1,106) at row 0, equal to the model. `rulesMaximumFitsEveryTier`
asserts the rules maximum per tier. Compile time (`compile-time`, release, `VISUALCORE_AUTOMATION`): cv-096's start
at tier 0 in 18.9 ms (`PROBE scene-compile-ms cv-096 18.898`; printed, not asserted; target under 50 ms). The
800-scene sweep is one `static let sweep` shared by the scene suite and the probe; it reads the scene digest at
tier 3 only (24.5 s for the sweep), the five pinned tier-0 digests being compiled by `digestsArePinned`.

## D5 — Validation order and error mapping (FR-R03G1604-012)

`.tier(t)` for t outside 0 … 3; then the setting, first failing check: "shifts count" (count ≠ chambers), "shift 0"
(outer shift ≠ 0), "shift <k>" per chamber in index order (outside 0 … 11), "pinned <k>" per pinned gate in order
(moved). The four checks are exactly `ColorVaultsPuzzle.isBoard` (ColorVaultsPuzzle.swift:68–73) split by reason; a
test asserts `compile` accepts exactly the settings `isBoard` accepts on every refusal fixture and every one-turn
neighbour of the 100 starts. Nothing is built before the checks pass. `FamilyBudget.round3`'s `unknownBudget` maps to
`.tier` (cannot fire after the tier check); a shape or closure failure is `.mesh(part: "<kind> <index>", reason:)`
through `SceneMeshBuild.closed`; a plan error other than over-budget is `.mesh(part: "scene", …)` from `SceneRowPlan`.

## D6 — Cache (FR-R03G1604-010)

`VaultSceneCache` holds per detail row the vault and targets meshes (`levelBuilds` +1 per row on first use) and the
gate meshes keyed by (row, gate, hue of its chamber) (`gateBuilds` +1 per new key); the lights and clashes parts and
all records are built per snapshot. A level has at most 11 × 12 = 132 gate keys per row, below the cap of 256 per
row (oldest first out), so eviction cannot happen on a real level; an internal `init(level:gateCap:)` seam exercises it
with a cap of 4. Model: over the start and every witness setting, 1,732 gate keys in total per row (cv-081 the most,
56); each turn changes exactly the gate keys of the turned gate's subtree (1 … 8 gates). `compile` uses a fresh cache,
so a cache snapshot equals `compile` bit for bit.

## D7 — Drawing and stills (spec clarification 5)

`ColorVaultsGeometryDrawing` is a `RenderScene` over `PartMeshDrawing<VaultPartKey>` in the shape of
`StandingWaveGardenGeometryDrawing` at R03-G10-04 (commit 263c01177): one Lambert `MeshRenderer` per part, clear
black, `SphereFraming` camera of the snapshot's bounds, `MemoryWarningObserver` from `setup` to `teardown`, internal
failure seams. Colours (linear RGBA): vault (0.62, 0.70, 0.86, 1), gate (0.86, 0.82, 1.00, 1), light (1.00, 0.92,
0.70, 1), target (0.70, 0.95, 0.80, 1), clash (0.98, 0.50, 0.50, 1). Stills: cv-001, cv-021, cv-041, cv-061, cv-081 at
their targets, tier 0, 256 × 256 off screen; part counts (model, row 0): cv-001 4 parts, 1,315 vertices; cv-021 7,
5,658; cv-041 7, 5,278; cv-061 7, 6,027; cv-081 11, 10,148. Coverage by `ProjectedCoverage` (≥ 95 % within 1 px,
≤ 2 % stray). `PROBE still <id> <runtime> sha256=<hex>`; PNGs only under an exported `TEST_RUNNER_VC_WRITE_STILLS`
into `docs/apps/color-vaults/stills/{ios27,ios26}/`. Measured (`sim-27`, `sim-26`, `stills-27`, `stills-26`): the
part counts above (`probe-r2`); covered 12,995 … 13,102 pixels, drawn 1.0, stray 0.0; the 10 PNGs hash equal on
iOS 27.2 and 26.5.

## D8 — Numeric stability

Records are the field's integers. Positions use binary64 products of decimal constants and the shared builders'
`cos`/`sin` (Apple's arm64 libm on the host, both simulators and CI, equal across the three in every earlier
round-three scene). No float decides a hue, light, block, hold or clash. Tests compare positions within 1e-9 (SC-004)
and the five scene digests bit for bit (D11). The layout's cos(π/2) term is 6.1e-17, not 0; it is part of the pinned
digests and of no count.

## D9 — CI group (spec clarify 4)

ColorVaults moves from the round-three group c filter (ci.yml:312) to group d with a dated comment in the block
above group d's filter, which the comment moved to ci.yml:324. As installed, the move is its own commit d8af791d7,
pushed after the scene commit 801b3ea8a (clarify 4). Mirrors: `ci-mirror-c` (group c's new filter,
without `ColorVaults`; it is the committed filter only from the scene commit on, so the mirror never runs before it)
and `ci-mirror-d` (`SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults`). Last measured:
group c with `ColorVaults` 384.0 s (`R03-G20-02.ci-mirror-c`, after R03-G20-02's suites), group d 324.0 s
(`R03-G16-03.ci-mirror-d`). Predicted 361 … 383 s and 366 … 383 s; above 432 s the record notes a warning; past
459 s the group's heaviest game moves. If R03-G20-02 has changed group c's filter meanwhile, the mirror's argv is
the committed filter at that commit.

## D10 — Reasons that cannot fire on valid input (asserted)

| Reason | Argument | Test |
|---|---|---|
| `.budget` at tiers 0 … 3 | rules max 21,727 at row 0 < 39,321 (tier 3) | `rulesMaximumFitsEveryTier` |
| `.mesh` on a curriculum level | all 800 scenes compile closed | `everyCurriculumLevelCompiles`, `everyPartIsClosed` |
| a clashes part at a stored target | a solved vault has no clash (model: 0 of 100) | `clashesFollowTheJudgement` |
| `polar`, `annularSector` refusals | radii ∝ r ≥ 0.219488 > 0; 1.04 r < 1.12 r; φ − h < φ + h | `edgeLevelsAreClosed` |
| `Mesh.tube` refusals | radius 0.06 r > 0; samples distinct (D2) | `lightsFollowTheField` |
| `Mesh.capsule` refusal | two room centres differ (layout margins) | `clashesFollowTheJudgement` |
| `sectorRing` / `dialMark` refusals | share 0.8, firstSpoke 0, finite base; radius 0.06 r > 0 | `gatesShowTheirFilterAndPointer` |
| `CubicBezierChain` refusal | 4 finite points | `lightsFollowTheField` |
| `Mesh.merged` `.budget` | largest part 5,577 < 262,144 (`MeshBudget.default`) | `rulesMaximumFitsEveryTier` |
| `unknownBudget` (→ `.tier`) | tier checked first; table has tiers 0 … 3 | `budgetsExistForEveryTier` |
| plan `cap`, `invalidItem` | ≤ 15 items, each a valid mesh | `everySceneFitsItsTier` |
| gate cache eviction | ≤ 132 keys per row < 256 | `gateCacheEvictsOldestPastItsCap` (cap 4 seam) |

Measured: every test named above passed in `host-scene`, `host-scene-a2` and `host-scene-r2` and on both simulators;
no scene of the 800 failed or stepped down.

## D11 — Pins (spec clarify 5)

Five scene digests (cv-001, cv-021, cv-041, cv-061, cv-081 at their targets, tier 0) start as "RECORD": the digest
test prints `PROBE scene-digest <id> <hex>` and compares only when pinned. A separate suite `ColorVaultsPinSetTests`
(one test, `noDigestIsRecord`) fails while any constant is "RECORD"; `host-scene` and `host-scene-a2` skip it
(`--skip ColorVaultsPinSetTests`), the lead writes the five values only when both exit 0 with equal digests (a
RECORD run that fails or disagrees is followed by `host-scene-a3`, `-a4` …; the pair is the first two exit-0 runs on
the same tree with equal digests), then `host-scene-r2`, `pin-set` (that suite alone) and both simulator runs include
it. After any later edit to the scene tests (converge, implement or reconcile), the next free `host-scene-rN` and
`pin-set-rN` run before the seal. The scene sources and the pinned test
file are committed together after `host-scene-r2`, so no pushed commit holds "RECORD". If a simulator differs, the
gate stops on that check and the builder that differs is traced and fixed in shared code.

Measured (2026-12-25): `host-scene` (60.5 s) and `host-scene-a2` (72.2 s), 26 tests in 2 suites each, exit 0 with
equal values, so no `-a3` run; pinned: cv-001 `bbbc9c02…`, cv-021 `af5b9e60…`, cv-041 `5b223435…`, cv-061
`9ef3f5d4…`, cv-081 `7eb2e3bf…`; `host-scene-r2` exit 0 (27 tests in 3 suites, 107.8 s) and `pin-set` exit 0;
committed with the sources in 801b3ea8a. `sim-27` and `sim-26` print the same five digests (the host, iOS 27.2 and
26.5 agree). The scene test header no longer describes the pins as pending (reconcile).

## D12 — Memory budget

CPU vertex 64 bytes (position, normal 2 × 24, uv 16) plus 12 bytes per triangle. A snapshot holds at most 21,727
vertices (rules maximum, row 0) ≈ 1.4 MB of vertex data; the largest curriculum scene 15,721 ≈ 1.0 MB. The cache per
level and row holds one vault and one targets part and at most 132 gate parts (row 0 pinned gate 1,100 vertices, 1,020
triangles ≈ 82.6 KB): ≤ 10.9 MB at row 0, ≤ 28.5 MB over all four rows; a play session at one row and cv-081's 56
witness keys holds about 4.6 MB. GPU: one vertex and index buffer per part (≤ 15), released on memory warning,
teardown or context loss and rebuilt from the CPU snapshot.

## Implement amendment (2026-12-25)

Implement amendment (2026-12-25): bevelled cube welds 4 vertices; model corrected; prediction digest `ea25dd9e…`.
`Mesh.bevelledBox` of a cube with b bevel segments has 6 (2 b + 2)² − 4 vertices, not 6 (2 b + 2)² (measured
380 / 212 / 212 / 92 at rows 0 … 3 in `PhasePrismLookTests.swift:124` and `PolarWaveglassLookTests.swift:152`); its
12 (2 b + 1)² triangles are unchanged. `scene.py` now uses the measured count. Every vertex count above that holds
pinned gates is 4 lower per pinned gate (pinned gate 1,100 / 788 / 644 / 380 at rows 0 … 3; rules maximum 21,727 at
row 0); counts-digest-200 is `8de3a573…` (was `ea06a13f…`), records-digest-200 `aae02070…` is unchanged, and the
prediction digest was `1bbf98a8…` before the correction.

## Converge amendment (2026-12-25)

Convergence round 1 found that the tests replay fewer witnesses than SC-R03G1604-005 and spec §Exit gates said
("every stored witness"). Decision (CLAUDE.md rule 7: tests are short; measure short, bound by arithmetic): the text
is narrowed to what the tests run, and the rest is bounded.

- Run: `replayGivesOneDigestPerSetting` compiles the 59 settings of the five still levels and the three fixtures at
  tier 3 twice each and compares the snapshots whole, with one digest per setting; `oneTurnChangesOnlyItsSubtree`
  checks the field over all 751 witness turns and the meshes over 51; `cacheEqualsCompileAndCountsGateBuilds` checks
  the cache against `compile` on all four rows for the five still levels and the rules maximum and counts the 1,732
  gate keys from the field over all 100 levels.
- Bound for the other 95 witnesses (711 turns): each setting is reached through the same `ColorVaultsPuzzle.apply`
  (checked on all 751 turns); `compile` is a pure function of level, setting and row (no clock, randomness or shared
  mutable state; equality on a second compile holds wherever it was run, 59 of 59), so a second compile can differ
  only through state the compiler does not have; the counts and records of all 800 start and target scenes are pinned
  by the sweep's two digests; and the probe runs the cache over every witness to 1,732 gate builds (`probe-r2`).
- Cost of running them all: 851 settings × 2 compiles plus 851 digests; digests were about two thirds of the sweep's
  time (24.5 s for 800 scenes with 200 digests), so the full replay would pass the 30 s per-test bound.

## CI state at implement

Recorded at the close (T-R03G1604-034): the next `ci` run after the push, read with `gh run list`.

Local mirrors after the group move (`d8af791d7`), each exit 0 within 540 s: `ci-mirror-c` 415 s (13 games,
above the 361 … 383 s estimate, below the 432 s warning line) and `ci-mirror-d` 396 s (5 games with Color Vaults'
scene suites, 28 tests in 3 suites in 58 s). No game moves.

CI (`ci-read`, 2026-12-26): run 51898274382 on `dc8dd48ea`, which contains the lift, scene and experience commits,
ended `success` in every job; job wall times with setup and cache: round-three group c 1,927 s and group d 1,610 s,
both inside the 45-minute job limit. The runs on `acc2894e1`, `414f94e80` and `a6597104c` (51899847368, 51902350209,
51907612643) were cancelled while queued for runners, not by a failure.
