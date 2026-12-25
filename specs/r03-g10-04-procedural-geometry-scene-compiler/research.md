# Research: R03-G10-04 — Standing Wave Garden: procedural geometry scene compiler

All facts below were read from the committed source on 2026-12-25 (HEAD 7eb7a5a6c). Everything not yet built is a
proposal until the implement step proves it.

## D0 — Reuse audit and copy check

- **Decision, reuse unchanged:** `Mesh.strip(path:width:thickness:up:sides:caps:)` (MeshShapes+Strip.swift, already
  Harmonic Archipelago's membranes), `Mesh.sphere(centre:radius:segments:)`, `Mesh.capsule(from:to:radius:segments:
  minimumLength:)`, `Mesh.translated(by:)` (MeshPlacement.swift), `Mesh.bevelledBox(size:radius:segments:)`,
  `Mesh.merged`, `Mesh.validate`, `Mesh.digest`, `MeshBounds.sphere(enclosing:)`, `SphereFraming.authoredCamera`,
  `SceneMeshBuild.closed`, `SceneRowPlan.firstFitting`, `FamilyBudget.round3(.waveMathematics, tier:)`,
  `ProjectedCoverage` and `PartMeshDrawing`; from the garden's Core `StandingWaveGardenField.readout`/`judge`/`beds`,
  `StandingWaveGardenPuzzle.isBoard` and `IntervalModes` through the field.
- **Copy check 1, the minimum-length span:** Polar Waveglass widens its gate posts and shard bands about their middle
  (`PolarWaveglassSceneCompiler.swift:346 … 347` and `:363 … 364`: centre (lo + hi) ÷ 128, half max((hi − lo) ÷ 128,
  0.06 or 0.03)); this garden needs the same for its sockets (minimum 0.08) and thorn bands (minimum 0.06). **Lift:**
  `MinimumSpan.widened(low:high:minimumLength:) -> ClosedRange<Double>` in a new file `MinimumSpan.swift` of
  VisualCoreScenes: centre (low + high) ÷ 2, half max((high − low) ÷ 2, minimumLength ÷ 2). Polar Waveglass adopts it
  with low = lo ÷ 64, high = hi ÷ 64 and minimum lengths 0.12 and 0.06. Bit-identity: lo ÷ 64 and hi ÷ 64 are exact
  (integers below 2⁹ over a power of two), so their sum, difference and halves are exact and equal (lo + hi) ÷ 128
  and (hi − lo) ÷ 128; the literal 0.12 is exactly twice the literal 0.06 (and 0.06 twice 0.03), since doubling
  preserves the nearest double, so the halves equal the old constants. Proof by Polar Waveglass's pinned scene,
  golden and still digests unchanged and its package manifest moving only by the compiler's hash.
- **Copy check 2, the dial mark:** Polar Waveglass's `mark(at:adjustable:detail:)` (PolarWaveglassSceneCompiler.swift
  :292) makes a sphere when a dial may change and a translated bevelled cube when fixed (the shape-not-colour lock);
  this garden's mode marks are the same rule with other sizes. **Lift:** `Mesh.dialMark(at:adjustable:radius:
  cubeSize:cubeBevel:sphereSegments:bevelSegments:)` in a new file `MeshPlacement+DialMark.swift` of
  VisualCoreScenes, the same two calls in the same order; Polar Waveglass's `mark` calls it with its constants, so its
  meshes are bit-identical (same calls, same arguments).
- **Copy check 3, other candidates:** the membrane path (garden-specific rule heights; the strip is shared), the end
  posts and walls (bevelled boxes and capsules called directly), the seed rise (one capsule call) and the records (each
  game's own truth) are not copies. Harmonic Archipelago's membranes are strips through its own field samples.
- **Rationale:** the owner rulings of 2026-12-03 (maximal reuse; nothing copied across games). The lifts bring an API
  baseline change, VisualCore host and documented-API runs and the reference regression in two chunks.
- **Alternatives:** private copies in the garden's compiler (rejected: the second copy of each rule); lifting a
  "post with minimum length" mesh (rejected: Polar Waveglass maps the span through `onSpoke` before building the
  capsule, so only the 1-D span is common and only it adopts bit-identically).

## D1 — The bed profile in the Core (proposal)

The membrane needs the rule height at every integer position of a bed; the Core computes it only for seed positions
(`locate` and `height(_:position:)` are private, StandingWaveGardenField.swift:458 … 474). **Decision:** add one public
function to the garden's Core, `StandingWaveGardenField.profile(_ bed: GardenBed) -> [Int]`: length + 1 heights for
positions left … right, 0 at both bounds (the walls and edges are nodes) and `height(bed, position:)` strictly
inside, the same private helper the readout uses. Then every seed in a bed has `profile(bed)[X − left]` equal to its
readout height (tested over the curriculum). Rejected: recomputing the table lookup in the scene (a second copy of the
rule).

## D2 — World layout (spec clarification 1)

One cell = 1/8 world unit, one height unit = 1/32 world unit (powers of two, so scaling is exact). Point (X, h) →
(X ÷ 8, h ÷ 32, z). Depths: membranes z −0.20 … 0.20; seeds and thorns z = 0.30 (+ 0.001 · t for thorn t); sockets
and the ground line z = −0.30. Heights: walls and end posts −2.10 … 2.10 (the highest reachable height is 64 → 2.00);
wall marks y = −2.20; mode marks from y = −2.35 down, spacing 0.10 (at most 6 → −2.85).

Clearances: a wall capsule (radius 0.04) bottoms at −2.14, above the marks' tops (−2.20 + 0.03 = −2.17); the top mode
mark's top (−2.35 + 0.035 = −2.315) lies below the wall marks' bottoms (−2.23), so mode columns and wall marks never
meet whatever their x (a wall's other allowed positions may lie inside a bed). Beds are at least 2 cells (0.25) long,
so the mode columns of neighbouring beds (0.07 wide) stay at least 0.18 apart.

## D3 — Part meshes (spec clarification 2)

As the spec's Clarifications. Membrane: the strip refuses a tangent parallel to up (+y); the path advances 1/8 in x
at every point, so it never does, and it never folds back. Sockets: a capsule from (x, c − h, −0.30) to (x, c + h,
−0.30) with `MinimumSpan.widened(low: lo ÷ 32, high: hi ÷ 32, minimumLength: 0.08)`. Thorns: a bevelled box of size
0.12 × span × 0.06 translated to (x, centre, 0.30 + 0.001 · t) with the span from `MinimumSpan.widened(…, 0.06)`.

Shapes merged into one part never share a position: seed beads and rises lie at distinct x (seed positions strictly
increase); a rise's poles lie inside its bead (radius 0.05 > 0.015); sockets lie at distinct x; two thorns of one seed
lie on distinct z planes; mode marks of one bed are 0.10 apart (> 2 · 0.035); wall marks lie at distinct x within a
wall's list, and two walls' lists are at least 2 cells apart; the end posts are 8 cells or more apart.

## D4 — Records and digest (spec clarification 4)

Records are integers (and booleans as 0/1) read from the field; the digest is `StableHash.sha256Hex` of the UTF-8
text of the header lines "swg-scene 1" and "<tier> <detail row>", one line per part "<kind> <index> <mesh digest>
<records>" (records decimal integers joined by ","), and a final line "judgement <text>". Record order: frame
"<width>"; membrane "<bed>,<left>,<right>,<mode>,<amplitude>,<modeAdjustable>"; wall "<wall>,<position>,<adjustable>";
seeds one group per seed "<seed>,<position>,<place>,<height>,<lo>,<hi>,<inSocket>" joined by ";" (place as the
readout's text `bed<b>` or `wall<i>`); sockets the empty text; thorns per thorn
"<thorn>,<seed>,<lo>,<hi>,<low>,<high>,<snagged>" joined by ";".

## D5 — Detail rows and budget (spec clarification 3)

Rows (strip sides, sphere segments, capsule segments, bevel segments): 0: 12, 6, 4, 3; 1: 10, 5, 3, 2; 2: 8, 4, 3,
2; 3: 6, 3, 2, 1. The rules-maximum estimate is about 19,500 vertices at tier 0; the probe T-R03G1004-002 prints every
curriculum scene's vertex count per tier, the largest and a rules-maximum fixture's before the rows are fixed.
`SceneRowPlan.firstFitting` from the requested tier; past row 3 `.budget(tier:vertices:)`.

Probe result (T-R03G1004-002, run-check `probe`, 2026-12-25): rules maximum 22,459 / 14,271 / 11,817 / 6,101
vertices by row (the estimate of 19,500 was low by 15 %: the wall marks' spheres are larger than counted); the largest
curriculum scene is swg-100 with 14,544 / 9,288 / 7,754 / 4,058. Row 0 lies below tier 3's 52,428 and the counts fall
strictly, so the rows stand.
A sphere of s segments has 4s² + 1 vertices (two poles, 2s − 1 rings of 2s + 1; `Mesh.sphere`'s doc first said
(2s + 1)², corrected and pinned by `MeshDialMarkTests.adjustableIsASphere` at T-R03G1004-028).

## D6 — Validation order

Tier (0 … 3, `.tier`); then the setting: `StandingWaveGardenPuzzle(level:).isBoard(setting)` false is refused as
`.setting(reason:)` with the first failing check, in this order: "walls count", "modes count" (an entry list of
another length), then per wall in index order "wall <i>" (not in its allowed list), then per bed "mode <b>". Nothing
is built before it passes.

## D7 — Cache

Frame, sockets and thorns once per detail row; each membrane part once per (row, bed, left, right, mode); each wall
part once per (row, wall, position); the seeds part per snapshot; records from the field per snapshot. `compile` runs
a fresh cache and every part comes from the same builders, so a cache snapshot equals `compile` bit for bit. At most
256 membrane and wall parts per row, the oldest dropped first.

## D8 — Stills

swg-001, swg-021, swg-041, swg-061, swg-081 at their target settings, tier 0, 256 × 256 off screen, camera
`SphereFraming.authoredCamera` of the snapshot's bounds; colours as the spec; PNGs under `VC_WRITE_STILLS`, committed
in `docs/apps/standing-wave-garden/stills/<runtime>/`; coverage by `ProjectedCoverage` (≥ 95 % within 1 px, ≤ 2 %
stray).

## D9 — Numeric stability

Every position is an integer over a power of two (exact) plus decimal constants; no angle is computed by the scene
(the strip and spheres use the shared builders, whose `cos`/`sin` are Apple's arm64 libm on the host, both simulators
and CI, already equal across the three in every earlier round-three scene). The pinned scene digests are the check.
Records are integers.

## CI state at implement (T-R03G1004-026, 2026-12-25)

After the push of fa4573e06, `gh run list` showed `ci` run 51743314976 (R03-G10-04 T-020) pending and the previous
`ci` run 51739091941 (R03-G10-03 record) still queued; both `push-scan` runs succeeded. Their outcomes are read
again before the record and before the next gate.
