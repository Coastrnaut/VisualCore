# Research: R03-G07-04 — Bessel Fountain procedural geometry scene compiler

Every decision lists what was chosen, why, and what was rejected. Facts were read from the committed sources on
2026-12-06 (head 52c2be6ff; BesselFountainCore last changed in the R03-G07-03 commits, VisualCoreScenes in R03-G06-04).

## D0 — Shared pieces reused (nothing new where one exists)

- **Decision:** `Mesh.revolution`, `Mesh.sphere` and `Mesh.translated(by:)` (MeshPlacement.swift),
  `Mesh.bevelledBox`, `Mesh.merged`, `Mesh.validate(requireClosed:)`, `Mesh.digest`, `MeshBounds.sphere(enclosing:)`,
  `SceneMeshBuild.closed`, `SceneRowPlan.firstFitting`, `SceneBudgetFailure`, `FamilyBudget.round3(.waveMathematics,
  tier:)`, `SphereFraming.authoredCamera`, `ProjectedCoverage`, `PartMeshDrawing`, `DepthMeshPass`,
  `StillImageEncoder`, `StableHash.sha256Hex`; from the core `BesselFountainBasin.heights`/`judge`,
  `BesselFountainPuzzle(level:).isBoard`, `FountainCurriculum.load()`.
- **Why:** the owner's reuse ruling; six earlier scene compilers build on them and their digests are equal on host,
  iOS 27.2 and iOS 26.5.
- **Rejected:** a heightfield grid for the fountain (it would invent heights between rings, counterexample 1); custom
  GLSL (R03-G07-05's).

## D1 — World layout

- **Decision:** spec clarification 1: y up, rest plane y = 0; ring k at r_k = 0.25 k; a height h at y = h · 0.25 ÷
  1,024 (`worldHeight(_:)`, one multiplication by the exact constant 0.000244140625 = 2⁻¹², so the result is exact in
  binary floating point for every integer h); directions θ clockwise from north (−z), x = r sin θ, z = −r cos θ.
- **Why:** exact scaling keeps the SC-004 1e-9 check trivially true and the digests platform-equal.

## D2 — The lifted closed band of revolution (round-three copy check)

- **Copy check (2026-12-06):** `grep -rn "revolution("` over `Packages/` outside the shapes file: Spires' rock and
  tip, Archipelago's rock, Helix's capsule bodies, Gradient Locksmith's peg, TinyWorlds' props, Infinite Geometry's
  petals, Interactive Anatomy's profiles, Solar System Explorer's open ring annulus, and the shared sphere and capsule.
  None revolves a closed rectangle (a band with a hole) or a rectangle on the axis (a solid cylinder) through a shared
  helper: TinyWorlds' trunk is a tapered column written inline, Saturn's ring is an open annulus. VisualCoreScenes has
  no cylinder or band function (`grep -n "cylinder\|annulus"`).
- **Decision:** lift `Mesh.band(inner:outer:bottom:top:segments:budget:)` into VisualCoreScenes (MeshPlacement.swift):
  - `inner == 0`: the solid cylinder, profile (0, bottom), (outer, bottom), (outer, top), (0, top): two poles, 2 rings,
    2 (s + 1) + 2 vertices;
  - `inner > 0`: the closed band, profile (inner, bottom), (outer, bottom), (outer, top), (inner, top), (inner,
    bottom): the first point repeated at the end so the last ring meets the first; 5 (s + 1) vertices, closed after
    the validation's weld by position (the same rule `bevelledBox` relies on);
  - `.invalidInput` unless all values are finite with 0 ≤ inner < outer and bottom < top.
  This game uses it eleven ways (rim, crown sleeves and the ring-0 column, lid slabs and the axis disc, plinths,
  columns, negative level discs), and any round scene (a dial, a drum, a pillar, a coin) would copy it: by the owner
  ruling it goes to VisualCore with its own tests and the API baseline, as `MeshOutline.annularSector` did on its first
  use in R03-G06-04. No earlier game changes (no copy to forward), so no earlier digest moves.
- **Rejected:** a private `band` in the game (the next round game would copy it); `Mesh.extrusion` of a polygon ring
  laid flat (faceted, and a ring outline with a hole is not one simple outline).

## D3 — Fountain sheet

- **Decision:** spec clarification 2: profile (0, y₀ − 0.04), (r_k, y_k − 0.04) for k = 1 … R, (r_R, y_R), then
  (r_k, y_k) for k = R − 1 … 1, (0, y₀); both ends are poles, so the sheet is closed; 2R + 2 points, 2R non-pole
  rings. y_R = 0 always (h(R) = 0). The revolution reverses a clockwise profile itself.
- **Why:** the top row at ring k is (r_k, y_k) exactly; straight between rings.
- **Check:** the probe confirms validation closed for the curriculum's most folded sheet (largest |h(k) − h(k+1)|).
- **Rejected:** a single surface without thickness (not closed).

## D4 — Crowns and lids

- **Decision:** crown sleeve `band(inner: r_k − 0.05, outer: r_k + 0.05, bottom: y(low) − 0.01, top: y(high) + 0.01)`,
  `inner 0, outer 0.05` on ring 0. Lid slab `band(inner: r_first − 0.10, outer: r_last + 0.10, bottom: y(c), top: y(c)
  + 0.05)`, inner 0 when first = 0. The crown part merges the sleeves in crown order, the lid part the slabs in lid
  order. Records: crown (ring, low, high, height = heights[ring], passed = `judge.crowns[i].passed`); lid (first,
  last, ceiling, touched = any `lidContact(lid: i, ring:)` in `judge.lidContacts`).
- **Overlap rule:** shapes merged into one part must not share a position (the validation welds equal positions).
  Two sleeves are on different rings (`BesselFountainLevel` refuses two crowns on one ring), 0.25 apart in radius and
  0.10 wide, so they never meet. The level allows equal neighbouring lids (`checkLids`: "equal neighbours are
  allowed"); lids of one ceiling whose ring spans overlap would give slabs with an identical wall ring (the weld
  then makes edges shared by four triangles), and the curriculum has such pairs (bf-064: 6 … 7 and 7 … 7 at −188;
  bf-085: 1 … 3 and 2 … 3 at −844). So lids of one ceiling with overlapping spans share one slab over the union of
  their spans, in the position of the first of them (`lidSlabs`, implement-log I1 of 2026-12-06); every lid keeps its
  own record. Two slabs of different ceilings never share a position (heights y(c) and y(c) + 0.05 differ from
  every y(c′) because 0.05 is 204.8 units, not an integer), but they can interpenetrate when ring spans overlap and
  ceilings differ by under 205 units; the validation accepts that (no shared positions). The probe prints the smallest
  such gap in the curriculum.
- **Probe outcome (T-002, 2026-12-06):** `PROBE lid-gap 15`: some curriculum lids over overlapping rings differ by 15
  units. A per-pair thickness of 15 · 2⁻¹² ÷ 2 ≈ 0.002 would make those slabs invisible, so the slab stays 0.05 thick
  for every lid and such pairs interpenetrate, which shows truthfully that the two ceilings almost coincide; no shared
  position arises (above), so the lid part still validates closed. A shared pole (a plinth's top and a column's
  bottom on the axis) is a shared position without a shared edge, which the validation accepts. `PROBE fold 4085`:
  the most folded curriculum sheet validates closed; a closed band (125 vertices at 24 segments) and a column (52)
  validate closed.
- **Rejected:** one part per crown (up to 17 draw calls; 9 parts is the budget-friendly shape).

## D5 — Emitters

- **Decision:** spec clarification 3. Slot i centre c_i at radius 4.80, θ_i = π ÷ 4 + i π ÷ 2. Pieces, each moved to
  c_i: plinth `band(inner: 0, outer: 0.36, bottom: 0, top: b)`; fixed: lock `bevelledBox(size: (0.24, 0.24, 0.24),
  radius: 0.04)` centred at y = b + 0.12; amplitude and full: column `band(inner: 0, outer: 0.03, bottom: b, top: b +
  0.14 L + 0.08)`; mode beads `sphere(radius: 0.06)` at y = b + 0.06 on the circle of radius 0.24, bead j at θ_i-local
  angle 2π j ÷ m clockwise from north; level beads at top + 0.14 j: `sphere(radius: 0.06)` for ℓ > 0, `band(inner: 0,
  outer: 0.09, bottom: −0.015, top: 0.015)` moved to that height for ℓ < 0. `top` is the column top (lock top b +
  0.24 for fixed slots).
- **Clearances:** mode beads (centre radius 0.24 ± 0.06) clear the column (0.03) and stay inside the plinth (0.36);
  level bead 1 sits 0.08 above the top; beads 0.14 apart with radius ≤ 0.09 ⇒ no contact. Emitters 4.80 · √2 ≈ 6.79
  apart; the largest hoop ends at 4.25.
- **Cache split:** the stand (plinth + lock or column) depends on the level only; the beads on the slot's term.

## D6 — Pump gauge

- **Decision:** spec clarification 4. Tile j of P at θ_j = (j − (P − 1) ÷ 2) · 0.09 on radius 5.60, a
  `bevelledBox(size: (0.30, h, 0.30), radius: 0.04)` centred at y = h ÷ 2 with h 0.40 for j < pumpUsed, else 0.12;
  axis-aligned (not turned to face the centre).
- **Why axis-aligned:** neighbouring centres are 2 · 5.60 · sin 0.045 ≈ 0.504 apart, more than a tile's diagonal
  (0.30 √2 ≈ 0.42), so no two tiles touch; a turn would need a rotation helper for no gain the player judges.

## D7 — Detail rows and the vertex estimate

- **Decision:** rows (revolution segments, sphere segments, bevel segments): tier 0: 64, 6, 3; tier 1: 48, 5, 2;
  tier 2: 32, 4, 2; tier 3: 24, 3, 1 (spec clarification 4).
- **Estimate (tier 0, largest the rules allow):** fountain 32 · 65 + 2 = 2,082; crowns 17 · 325 = 5,525; lids 8 · 325
  = 2,600; rim 325; emitters 4 × (plinth 132 + column 132 + 8 spheres · 169) = 6,464; pump 12 × ≈ 150 = 1,800; total
  ≈ 18,800, below tier 3's 52,428. Probe (T-002, 2026-12-06): `PROBE scene-vertices` 20,402 / 14,226 / 10,322 /
  6,610 for rows 0 … 3: row 0 below 52,428 and strictly falling, so the rows stand.
- **Fallback:** `SceneRowPlan.firstFitting` steps down while over budget; tested with an internal
  `compile(_:setting:tier:budget:)` and a reduced `FamilyBudget`.

## D8 — Digest

- **Decision:** SHA-256 hex of "bf-scene 1\n<tier> <detailTier>\n" then one line per part "<kind> <index> <mesh
  digest>" followed by its records: fountain " heights h0,…,hR"; crowns " crowns ring:low:high:height:passed;…";
  lids " lids first:last:ceiling:touched;…"; emitter " term kind:mode:level"; pump " pump P:used" (booleans 0/1),
  each line ending "\n".
- **Why:** the scheme of Spires ("cas-scene 1") and Gradient Locksmith ("gl-scene 1"), extended by this game's
  records.

## D9 — Validation order

- **Decision:** tier 0 … 3 else `.tier(t)`; then the setting: slot count ≠ N → `.setting(reason: "count")`; then
  `!BesselFountainPuzzle(level:).isBoard(setting)` → `.setting(reason: "board")`. Reason code "r3-g07.scene".
- **Why:** first bad value wins, cheapest first; `isBoard` already covers fixed slots, modes, ±L and the pump.

## D10 — Cache

- **Decision:** `FountainSceneCache(level:)` keeps per detail row the basin, crown and lid parts and each emitter's
  stand; per (row, slot, term) the emitter's merged part; per (row, pumpUsed) the pump part. The fountain is built per
  snapshot (one revolution). Counters `levelBuilds`, `emitterBuilds`, `pumpBuilds`, `fountainBuilds` let the tests
  prove that one step rebuilds only the fountain, that slot's emitter and (when Σ |level| changes) the pump.
- **Why:** FR-010; bounded by N · |domain| emitters and P + 1 pumps per row.

## D11 — Stills and colour roles

- **Decision:** spec clarification 5: bf-001, bf-021, bf-041, bf-061, bf-081 at their target settings (entry
  `target`), tier 0, 256 × 256 off screen, `SphereFraming.authoredCamera` of the bounds, the colour roles of the spec,
  clear black, coverage by `ProjectedCoverage` (≥ 0.95 drawn within 1 px, ≤ 0.02 stray).

## D12 — Test time and CI

- **Decision:** one sweep of 100 levels × (start, target) × 4 tiers = 800 scenes; at ≈ 10 k vertices a tier-0
  curriculum scene this is a few seconds on the host (measured once; CI is about 3× slower). The round03-host-tests job
  took 32 min of its 45-minute limit at 384a333db (71 %). If the first CI run with this feature's suites passes 80 %
  (36 min), the job is split into two halves by game, as round02-host-tests was; the split is a convergence task, not
  done in advance.
- **Measured (2026-12-06):** the first ci run with the scene suites (47665417190 at 0ff6c6b4b) passed;
  round03-host-tests took 36 min 2 s of 45 (80.1 %), just past the line, so the job was split by game into half a
  (`BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago`, the ci-local-a filter) and half b
  (`HarmonicHelix|PrismSymphony|RippleClockwork`). A new round-three game joins one half's filter.

## D13 — Game identity and shader signature

- **Unique mechanic:** choosing radial drum modes and levels so the integer ring heights pass every crown window under
  every lid within the pump (R03-G07-01). The shader signature (liquid sheet, emissive crowns, ripples) is R03-G07-05's;
  this gate adds no GLSL and keeps the shared mesh program (GLSL ES 3.00).
