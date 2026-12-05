# Research: R03-G06-04 — Gradient Locksmith procedural geometry scene compiler

Every decision lists what was chosen, why, and what was rejected. Facts were read from the committed sources on
2026-12-05 (head bec31caa0; ExperiencesRound03 and VisualCore last changed in ee4dff575).

## D0 — Shared pieces reused (nothing new where one exists)

- **Decision:** `Mesh.extrusion`, `Mesh.tube`, `Mesh.revolution`, `Mesh.sphere`,
  `Mesh.merged`, `Mesh.laidFlat`, `Mesh.translated(by:)`, `Mesh.validate(requireClosed:)`, `Mesh.digest`,
  `MeshBounds.sphere(enclosing:)`, `MeshError.summary`, `BatchPlanError.summary`, `MeshReport.firstLine`,
  `BatchPlanner.plan`, `RenderFamily.chromaticLogic`, `SphereFraming.authoredCamera`, `ProjectedCoverage`,
  `PartMeshDrawing`, `DepthMeshPass`, `StillImageEncoder`.
- **Why:** the owner's reuse ruling and five earlier scene compilers built on them; their digests are already equal
  on host, iOS 27.2 and iOS 26.5.
- **Rejected:** a torus or SDF ring renderer (a second path, and no block per sector); custom GLSL (R03-G06-05's).

## D1 — World layout

- **Decision:** y up; the lock on y = 0 centred on the origin. Wheel w spans radii a_w = 0.50 + 0.60 w … a_w + 0.50;
  seam s centre radius 1.05 + 0.60 s. Spoke p of S at θ = 2π p ÷ S clockwise from north (−z): x = r sin θ,
  z = −r cos θ. In the outline plane (before `laidFlat`, which maps (x, y, z) → (x, z, −y)) the same point is
  (r sin θ, r cos θ), so the math angle passed to the outline is φ = π/2 − θ.
- **Why:** fixed radii make equal wheels equal in every level; the 0.10 seam holds the pegs.
- **Rejected:** radii scaled by W; touching rings.

## D2 — Blocks and the lifted annular sector

- **Decision:** sector j of wheel w at offset r sits at spoke q = (j + r) mod S. Its outline is
  `MeshOutline.annularSector(inner: a_w, outer: a_w + 0.50, from: φ_q − 0.45 · 2π ÷ S, to: φ_q + 0.45 · 2π ÷ S,
  steps: n)`: n + 1 outer points from `from` to `to`, then n + 1 inner points back, counter-clockwise. It becomes a
  block with `Mesh.flatPrism(outline, depth: h_kind, centre: (0, h_kind ÷ 2, 0))`, bottom at y = 0. Extrusion caps use
  ear clipping, so the concave outline is allowed; 6 · 2(n + 1) vertices per block.
- **Why:** a whole-spoke turn moves a block to the next spoke exactly; the gap keeps blocks apart (no shared points).
- **Rejected:** one revolution per ring (no per-sector blocks); blocks without gap (welded into one shell).

## D3 — Wheel kinds

- **Decision:** heights fixed 0.10, geared 0.14, free 0.18. Free: one handle `Mesh.sphere(centre: (mid radius a_w +
  0.25 at sector 0's spoke angle, y 0.28), radius: 0.10)`. Geared: per sector a tooth
  `annularSector(inner: a_w + 0.38, outer: a_w + 0.48, ±0.15 · 2π ÷ S about the spoke, steps: 1)` flat-prism 0.06
  deep centred at y = 0.17 (spanning 0.14 … 0.20). Each wheel part = merged blocks (+ handle or teeth).
- **Why:** shape tells the kinds apart (counterexample 2); the tooth's corners are inside the block's top face and the
  handle pole at the mid radius, never at a block vertex, so validation welds nothing across shapes.
- **Rejected:** teeth into the seam (touch pegs and the next ring); colour only.

## D4 — Belts

- **Decision:** the k-th geared wheel (k in wheel order, 0 … 3) at angle θ_k = π/4 + k π/2. Bars run from radius
  m_d = a_driver + 0.25 to m_g = a_geared + 0.25 along θ_k, offset ±0.08 along the tangent; tubes of radius 0.035,
  capped, 2 points each. Sign +1: both at y = 0.48. Sign −1: bar 1 from +0.08 to −0.08 at y = 0.48, bar 2 from −0.08
  to +0.08 at y = 0.60. The belt part is the merge of its two bars.
- **Why:** every ring, tooth, handle and peg ends at or below y = 0.38 (handle top) and the hub (top 0.60) stays
  within 0.30 of the axis, at least 0.75 − 0.035 from any belt, so a belt touches nothing; the crossed bars do not
  intersect; fixed angles keep belts apart (at most 4).
- **Rejected:** arched splines through the rings (counterexample 3); a single bar (sign invisible).

## D5 — Pegs and hub

- **Decision:** peg = `Mesh.revolution(profile: (0, 0), (0.04, 0), (0.04, 0.26), (0.07, 0.28), (0.07, 0.34),
  (0, 0.36), segments: row)` translated to (seam radius at the pin's spoke angle, 0). The pins part merges the pegs
  in level order. Hub = `Mesh.sphere(centre: (0, 0.30, 0), radius: 0.30, segments: row)`.
- **Why:** the stem (radius 0.04) fits the 0.10 seam with 0.01 clearance; neighbouring pegs on seam 0 at S = 12 are
  0.54 apart; one part for all pins keeps draw calls at 12.
- **Rejected:** one part per peg (up to 60 draw calls).

## D6 — Detail rows and the vertex estimate

- **Decision:** rows (arc steps n, tube sides, revolution segments, sphere segments): tier 0: 8, 12, 12, 8; tier 1: 6,
  10, 10, 6; tier 2: 4, 8, 8, 5; tier 3: 2, 6, 6, 4. Teeth (1 step) are never reduced.
- **Estimate (tier 0, largest shape: 72 blocks, 48 teeth, 2 handles, 4 belts, 60 pegs, hub):** blocks 72 × 108 =
  7,776; teeth 48 × 24 = 1,152; handles and hub ≈ 3 × 150; belts 8 bars ≈ 8 × 60; pegs 60 × ≈ 90 = 5,400; total
  ≈ 15,300, below tier 3's 39,321. The probe T-R03G0604-002 prints the real counts before the rows are fixed.
- **Fallback:** step down while `BatchPlanner.plan` exceeds the budget; tested through an internal
  `compile(_:offsets:tier:budget:)` with a reduced `FamilyBudget`.
- **Rejected:** a fixed share of vertices per tier.

## D7 — Digest

- **Decision:** SHA-256 hex (`StableHash.sha256Hex`) of "gl-scene 1\n<tier> <detailTier>\n" and per part
  "<kind> <index> <mesh digest>", with " hues h0,…,h(S−1)" for a wheel and " pins seam:spoke:delta:holds;…" (holds
  as 0/1) for the pins part, each line ending "\n".
- **Why:** the same scheme as Spires ("cas-scene 1"), extended by the records this game shows.

## D8 — Validation order

- **Decision:** tier 0 … 3 else `.tier(t)`; then offsets: count ≠ W → `.offsets(wheel: -1, reason: "count")`; per
  wheel in order an offset outside 0 … S − 1 → `.offsets(wheel: w, reason: "range")`, a non-zero fixed wheel →
  `.offsets(wheel: w, reason: "fixed")`; finally `!GradientLocksmithPuzzle(level:).isBoard(offsets)` →
  `.offsets(wheel: -1, reason: "unreachable")`. Reason code "r3-g06.scene".
- **Why:** first bad value wins, cheapest checks first, the board check last (it covers geared wheels).

## D9 — Cache

- **Decision:** `LockSceneCache(level:)` keeps per detail row the hub, belts and pins meshes, and per (row, wheel,
  offset) the wheel mesh. Pin records and spoke hues are recomputed per snapshot (cheap, exact). Counters
  `levelBuilds` and `wheelBuilds` let tests prove an offsets change rebuilds only new (wheel, offset) rings.
- **Why:** FR-009; bounded by W · S rings per row.

## D10 — Lifts into VisualCoreScenes (round-three copy check)

- **Copy check (2026-12-05):** `built(_:_:)` (build, map `MeshError` to `.mesh(part:reason:)`, validate closed,
  map the report's first line) exists in five scene compilers — Harmonic Helix (206), Ripple Clockwork (306), Prism
  Symphony (300), Harmonic Archipelago (321), Color Alchemy Spires (385) — and `meshed` in Archipelago and Spires;
  every game's scene error has `case mesh(part: String, reason: String)`. `prism(_:depth:centre:)` exists in Spires
  and Gradient Locksmith needs the same. No annular-sector outline exists anywhere (grep of all packages).
- **Decision:** lift `SceneMeshFailure` (a protocol whose requirement `static func mesh(part:reason:) -> Self` an
  enum case satisfies), `SceneMeshBuild.meshed(_:as:_:)` and `closed(_:as:_:)`, `Mesh.flatPrism` and
  `MeshOutline.annularSector`. The five copies become one-line forwards; their pinned digests and refusal texts are
  the proof.
- **Rejected:** a sixth private copy (owner ruling); a game-specific `GearRing` in VisualCore (only the outline is
  generic).

## D11 — Stills and colour roles

- **Decision:** gl-001, gl-021, gl-041, gl-061, gl-081 at `level.startOffsets`, tier 0, 256 × 256 off screen,
  `SphereFraming.authoredCamera` of the bounds; roles wheel (0.80, 0.86, 1.00, 1), belt (1.00, 0.85, 0.45, 1), pins
  (1.00, 1.00, 1.00, 1), hub (0.70, 0.80, 0.95, 1) on the shared Lambert `MeshRenderer`, clear black. Coverage
  between 0.05 and 0.95 of the frame (`ProjectedCoverage` as in Spires).

## D12 — Test time

- **Decision:** one sweep over 100 levels × (start and target offsets) × 4 tiers = 800 scenes (SC-001); at ≈ 15 k
  vertices per tier-0 scene it is well inside 30 s on the host (measured once, bounded by arithmetic for CI's 3×);
  if the measurement says otherwise the sweep is split by band into classes.
- **Measured (2026-12-05):** the sweep takes 15.0 s on the host and 20.6 s on the iOS 27.2 simulator, so it stays one
  class. CI run 47573923455 (commit 9f23ef548, the first with GradientLocksmithScene and GradientLocksmithExperience)
  passed `round03-host-tests` in 30 min 58 s, 69 % of its 45-minute limit (the run before, without them, took 25 min 46
  s); below 80 %, so the job is not split in this gate. The next round-three gate that adds a scene suite is expected to
  cross 80 % and splits the job into two halves by game, as round02-host-tests was.
