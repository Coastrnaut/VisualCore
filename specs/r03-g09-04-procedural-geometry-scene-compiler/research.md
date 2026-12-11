# Research: R03-G09-04 — Polar Waveglass: procedural geometry scene compiler

All facts below were read from the committed source on 2026-12-11 (HEAD 72c3921d9). Everything not yet built is a
proposal until the implement step proves it.

## D0 — Reuse audit and copy check

- **Decision:** reuse, unchanged, `Mesh.extrusion(outline:depth:caps:)` (MeshShapes.swift), `Mesh.tube(path:radius:
  sides:caps:closed:)`, `Mesh.sphere(centre:radius:segments:)`, `Mesh.capsule(from:to:radius:segments:
  minimumLength:)`, `Mesh.translated(by:)` (MeshPlacement.swift), `Mesh.bevelledBox`, `Mesh.merged`, `Mesh.validate`,
  `Mesh.digest`, `MeshOutline.annularSector(inner:outer:from:to:steps:)` (MeshOutline.swift, already used by Gradient
  Locksmith), `MeshBounds.sphere(enclosing:)`, `SphereFraming.authoredCamera`, `SceneMeshBuild.closed`,
  `SceneRowPlan.firstFitting`, `FamilyBudget.round3(.waveMathematics, tier:)`, `ProjectedCoverage` and
  `PartMeshDrawing`.
- **Copy check, annular-sector outline:** already shared (`MeshOutline.annularSector`, counter-clockwise from +x, the
  angle convention of this game's spokes). Nothing to lift.
- **Copy check, polar outline sampler:** Harmonic Archipelago's `crown(lobes:step:steps:)`
  (HarmonicArchipelagoSceneCompiler.swift:172) builds a closed XY outline from one radius per equally spaced angle
  plus a turn (`radius · cos(angle)`, `radius · sin(angle)`), and this feature needs the same with n samples per
  segment and the radius moving linearly in angle. That is the logic a second game copies. **Lift:**
  `MeshOutline.polar(radii:samples:from:)` in a new file `MeshOutline+Polar.swift` of VisualCoreScenes, and adopt it
  in Harmonic Archipelago's crown byte-identically (samples 1, `from` = the crown's turn; proof: Harmonic
  Archipelago's pinned scene digests unchanged and its package manifest moving only by the compiler's hash).
- **Rationale:** the owner rulings of 2026-12-03 (maximal reuse; nothing copied across games). The lift brings an API
  baseline change, VisualCore host and documented-API runs and the reference regression in two chunks.
- **Alternatives:** a private sampler in the Polar Waveglass scene (rejected: a copy of the crown loop); leaving the
  crown alone (rejected: two copies of one rule in the repository).

## D1 — The shared polar outline (proposal)

`MeshOutline.polar(radii: [Double], samples: Int, from: Double = 0) throws(MeshError) -> [Vec2]`. With m =
radii.count and n = samples, point (j, k) for j = 0 … m − 1, k = 0 … n − 1 lies at the angle
2π · (Double(j) + Double(k) ÷ Double(n)) ÷ Double(m) + from and the radius r_j when k = 0, else
(1 − k ÷ n) r_j + (k ÷ n) r_(j+1 mod m); m · n points, counter-clockwise. Range: m ≥ 3, every radius finite and
positive, n ≥ 1, `from` finite; else `.invalidInput`. For k = 0 the angle is 2π · Double(j) ÷ Double(m) + from and
the radius r_j exactly, which is the crown's expression term for term (IEEE addition commutes), so the adoption is
bit-identical. The outline is star-shaped about the origin with positive radii and strictly increasing angles, so
it never self-intersects (`Mesh.extrusion` accepts it).

## D2 — World layout (spec clarification 1)

One radius unit = 1/64 world unit (a power of two, so scaling is exact). Spoke j at 15° · j counter-clockwise from +x,
computed as 2π · j ÷ 24 inside the shared sampler. R = (base + 16 · Σ largest allowed amplitude) ÷ 64. Lens i of L at
(0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0). Depths: disk z −0.05 … 0.05; rim tube z = 0.05; shards about z = 0.09;
crest beads z = 0.12; gate posts z = 0.14; frame hub z = 0.10.

Clearances: a hub's highest point is its top petal mark at y + 0.26 (ring 0.22 plus radius 0.04) or its upward
pointer at y + 0.31 (0.28 plus radius 0.03), so the hub row tops out at −(R + 0.59), below the lowest frame spoke
mark (spoke 18 reaches −(R + 0.47)); neighbouring hubs 0.9 apart reach 0.31 + 0.31 = 0.62 at most.

## D3 — Part meshes (spec clarification 2)

As the spec's Clarifications. Gate posts: a capsule on the spoke from radius c − h to c + h at z = 0.14, with
c = (lo + hi) ÷ 128 and h = max((hi − lo) ÷ 128, 0.06), so the shortest post is 0.12 long. Shard bands:
`MeshOutline.annularSector(inner: max(c − w, 0), outer: c + w, from: 2π s ÷ 24, to: 2π (s + 1) ÷ 24, steps: n)`
with c = (lo + hi) ÷ 128 and w = max((hi − lo) ÷ 128, 0.03), so the narrowest band is 0.06 wide; extruded at depth
0.04. The inner radius reaches 0 only for bands near the centre that the rules allow (lo = hi = 1 gives c − w < 0)
and the curriculum never uses (its smallest lo is 8); `annularSector` then emits a pie slice. Petal marks at
90° + 60° · k keep 6 marks apart (60° on a ring of 0.22: chord 0.22 > 2 · 0.04).

Shapes merged into one part never share a position. Posts lie on distinct spokes (gate spokes strictly increase).
Two shards of one sector may have touching or equal-edged bands, so shard s's band is centred at
z = 0.09 + 0.0005 · s (plan amendment of the spec's z = 0.09), which keeps every pair of bands on different depth
planes.

## D4 — Records and digest (spec clarification 4)

Records are integers read from `PolarWaveglassRim`; the digest is `StableHash.sha256Hex` of the UTF-8 text of the
header lines "pw-scene 1" and "<tier> <detail row>", one line per part "<kind> <index> <mesh digest> <records>"
(records decimal integers joined by ","; the frame's records empty), and a final line "judgement <text>". Record
order: disk "<24 radii>"; rim "<24 radii>;<crests>"; lens "<index>,<petals>,<amplitude>,<twist>,<p>,<a>,<t>"; gates
one group per gate "<gate>,<spoke>,<lo>,<hi>,<radius>,<crest>,<holds>" joined by ";"; shards per shard
"<shard>,<sector>,<lo>,<hi>,<low>,<high>,<crossed>" joined by ";".

## D5 — Detail rows and budget (spec clarification 3)

Rows (samples per sector, tube sides, sphere segments, capsule segments, bevel segments): 0: 8, 12, 6, 4, 3;
1: 6, 10, 5, 3, 2; 2: 4, 8, 4, 3, 2; 3: 2, 6, 3, 2, 1. The rules-maximum estimate is about 17,500 vertices at
tier 0 (analysis A1); the probe T-R03G0904-002 prints every curriculum scene's vertex count per tier and the largest, and a rules-maximum
fixture's, before the rows are fixed. `SceneRowPlan.firstFitting` from the requested tier; past row 3
`.budget(tier:vertices:)`.

## D6 — Validation order

Tier (0 … 3, `.tier`); then the setting: `PolarWaveglassPuzzle(level:).isBoard(setting)` false is refused as
`.setting(reason:)` with the first failing check, in this order: "petals count", "amplitude count", "twist count"
(an entry list of another length than the lenses), then per lens in index order "petals <i>" (not in the allowed
list), "amplitude <i>", "twist <i>" (outside 0 … 23, or a fixed twist moved). Nothing is built before it passes.

## D7 — Cache

Frame, gates and shards once per detail row; each lens part once per (row, lens, petals, amplitude, twist); the disk
and rim per snapshot (they follow every dial); records from the rim per snapshot. `compile` runs a fresh cache and
every part comes from the same builders, so a cache snapshot equals `compile` bit for bit.

## D8 — Stills

pw-001, pw-021, pw-041, pw-061, pw-081 at their target settings, tier 0, 256 × 256 off screen, camera
`SphereFraming.authoredCamera` of the snapshot's bounds; colours as the spec; PNGs under `VC_WRITE_STILLS`, committed
in `docs/apps/polar-waveglass/stills/<runtime>/`; coverage by `ProjectedCoverage` (≥ 95 % within 1 px, ≤ 2 % stray).

## D9 — Numeric stability

Positions use `cos` and `sin` of the sampler's angles (Foundation libm). The host, both simulators and CI's macOS
runners use Apple's arm64 libm, which Gradient Locksmith's `annularSector` scenes already showed equal on the three
platforms (its scene digests pinned in R03-G06-04); the pinned scene digests here are the check. Radii are integers
divided by 64 (exact); every other size is a decimal constant. Records are integers.

## CI outcome (T-R03G0904-025, 2026-12-11)

- Run 48804307505 (R03-G09-03's commits) completed with success before this gate's push.
- This gate's push (up to 1da7ab8c9) started run 48826083673, queued at the close; its outcome is read with
  `gh run list --workflow ci` at the next gate, which fixes any failure first. It is the first run with
  `round03-host-tests` in three parts (a; b Harmonic Helix, Prism Symphony, Ripple Clockwork; c Phase Prism, Polar
  Waveglass).
