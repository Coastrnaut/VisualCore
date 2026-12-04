# Research: R03-G03-04 — Prism Symphony: procedural geometry scene compiler

## §0 Audit (read-only, 2026-12-03)

- `MeshShapes.extrusion(outline:depth:caps:budget:) throws(MeshError) -> Mesh`: an XY outline extruded along z from
  −depth/2 to +depth/2; repeated points and a closing duplicate dropped, a clockwise outline reversed; each side a
  quad with a flat outward normal; caps by ear clipping with normals ±z.
- `MeshShapes.tube(path:radius:sides:caps:closed:budget:)`: repeated consecutive points dropped; an open tube with caps
  gets end fans; a closed tube needs 3 distinct points and joins its seam; sides clamped 3 … 256.
- `CatmullRomSpline(points:closed:) throws(MeshError)`: centripetal, passes through its points, `segmentCount` and
  `position(segment:t:)`; repeated points dropped.
- `Mesh.merged(_:budget:) throws(MeshError)`: concatenation without welding; `Mesh.translated(by:)`; `Mesh` has no
  rotation. `validate(requireClosed:budget:)` and `digest` as used by both earlier games.
- `BatchPlanner.plan(_:view:budget:cap:)`: one draw per opaque item; `FamilyBudget.round3(.chromaticLogic, tier:)`;
  the catalog family of R03-G03 is "Chromatic logic".
- `SphereFraming.authoredCamera(centre:radius:)`: yaw 0.6, pitch 0.35, 2.2 radii, π/3.
- `PrismSymphonyLevel`: `prisms` (`allowed`, `start`), `voices` (`source`, `path`), `junctions` (`at`, `kind`,
  `root`), `neighbours` (`a`, `b` of `VoicePosition(voice:k:)`), `fingerprint`; `PrismSettings.indices`.
  `PrismCurriculumEntry` has `band`, `level`, `target` and `turns`.
- The two copies to lift: the projected-triangle mask, `morph` and `dilate` of `HarmonicHelixStillTests`,
  `RippleClockworkStillTests` and `RippleClockworkLitStillTests`; the renderer table and `syncRenderers` of
  `RippleClockworkGeometryDrawing` and `RippleClockworkLitDrawing` (and Harmonic Helix's drawing, which also carries
  per-step logic and is not rewritten).
- Package facts: VisualCoreRendering only on iOS (`condition: .when(platforms: [.iOS])`); the simulator scheme is
  `ExperiencesRound03-Package`.

## D1 Layout

- **Decision** (clarification 1): lanes y = +1, 0, −1; gap g holds voice v's prisms k with #{j : k_v(j) < k} = g;
  gap width (m_g + 1) · 0.8 with m_g the largest per-voice count; X_{−1} = 0, X_g = X_{g−1} + width_g; occurrence i of
  m at X_{g−1} + width_g · i ÷ (m + 1). Start point x = −0.4, end x = X_{J−1} + 0.4. Position (v, k) spans from
  occurrence k (the start for k = 0) to occurrence k + 1 (the end for k = L); its midpoint anchors links.
- **Proof of existence:** k_v(j) is non-decreasing in j, so {j : k_v(j) < k} is a prefix; the last junction has
  k_v = L, so every prism lies before X_{J−1}.

## D2 Part meshes

- **Voice:** control points start, prism centres, end; between consecutive control points a wave point at their
  midpoint with z = +0.3 for an even span s and −0.3 for an odd one (s = 0 first); spline through all; samples per
  span from the detail row; capped tube radius 0.06.
- **Prism:** outline (r_m cos(2π(m + i) ÷ n), r_m sin(2π(m + i) ÷ n)) with r_0 = 0.36 (the key vertex) and r_m = 0.28
  otherwise (a regular n-gon turned by 2πi ÷ n maps onto itself), extrusion depth 0.3 with caps, (a, b, c) → (c, a, b)
  on positions and normals, translate to the occurrence; bridges: for each two consecutive occurrences (by voice), a
  capped two-point tube of radius 0.03 from 0.1 past the first centre to 0.1 before the second; merge in order
  (occurrences by voice, then bridges A–B, B–C).
- **Ring:** closed tube through (X_j, 1.4 cos θ, 1.4 sin θ), θ = 2πk ÷ segments, tube radius 0.05.
- **Links:** per listed pair in stored order a capped two-point tube of radius 0.025 between the two segment midpoints,
  inset 0.06 at both ends; a link between lanes two apart (A–C) bends through the midpoint of its ends lifted to z +
  0.2, each end inset along its own segment; merged; absent with no pairs. A pair whose midpoints coincide cannot occur
  (different lanes).

## D3 Tier detail and fallback

- **Decision** (clarification 3): rows (samples, voice sides, ring segments, ring sides, thin sides): tier 0: 12, 12,
  64, 8, 8; tier 1: 10, 10, 48, 8, 8; tier 2: 8, 8, 40, 6, 6; tier 3: 6, 6, 32, 6, 6.
- **Estimate**, largest shape at tier 0: voices 3 × (26 spans × 12 + 1) × 13 ≈ 12.2 k; 36 polygons × 66 ≈ 2.4 k; at most
  36 bridges (12 when chained) × 2 × 9 + fans ≈ 0.8 k; 6 rings × 65 × 9 ≈ 3.5 k; 32 links × 22 ≈ 0.7 k; total ≈ 19.6 k ≤
  39,321 even at tier 3. Tier 3 of the same: voices ≈ 3.3 k, rings ≈ 1.4 k, others unchanged ≈ 8.6 k (44 %). The
  smallest shape (3 voices of 1 prism, 1 junction): tier 0 ≈ 3 × 49 × 13 + 66 · 3 + 585 ≈ 2.7 k, tier 3 ≈ 0.9 k (33 %).

## D4 Digest

- **Decision:** `StableHash.sha256Hex` of `"ps-scene 1\n<tier> <detailTier>\n"` then one line per part,
  `<kind> <index> <mesh digest>\n`; computed when read.

## D5 Cache

- **Decision:** `PrismSceneCache`, a value type for one level, keyed by detail row: the layout once; voices, rings and
  links once per row; each prism's part per (row, prism, setting index) so a setting change rebuilds only the prisms
  whose index changed. Counters `levelBuilds` and `prismBuilds`. A cache snapshot equals `compile` for the same inputs.

## D6 Stills and coverage

- **Decision** (clarification 4): ps-001, ps-021, ps-041, ps-061 and ps-081 at the entry's `target`, tier 0,
  256 × 256, clear black; camera `SphereFraming.authoredCamera(centre:radius:)` of the snapshot's bounds. The
  reference is `ProjectedCoverage.mask` of the snapshot's meshes; drawn ≥ 0.95, stray ≤ 0.02. `PROBE still <id>
  <runtime> sha256=<hex>`; PNGs under `VC_WRITE_STILLS`.

## D7 Test cost

- **Estimate:** a tier-0 compile of the largest scene validates about 20 k vertices once; the shared validation takes
  about 2 µs per vertex in debug, so ≈ 40 ms plus building; 800 scenes ≈ 25 s worst case. The sweep therefore uses
  one `PrismSceneCache` per level (start and target share the level parts, a row's prisms rebuilt only when their
  index changes), which cuts the work to about 100 × 4 level builds plus the changed prisms; measured and recorded at
  implement.

## D8 Shared lifts

- **`ProjectedCoverage`:** `mask(_ meshes: [Mesh], viewProjection: Mat4, size: Int) -> ProjectedCoverage` (rows top
  down, pixel-centre inclusion, edges included, either winding, vertices with clip w ≤ 1e-9 skip their triangle);
  `dilated(radius:)`, `eroded(radius:)` (outside counts as unset), `count`, `subscript(x, y)`, and
  `ratios(lit: [Bool]) -> (drawn: Double, stray: Double)` with the 1-pixel rules of the stills. The earlier tests'
  results must be unchanged: the rule is theirs, byte for byte.
- **`PartMeshDrawing<Key: Hashable & Sendable>`:** `@MainActor final class`; `update(_ parts: [(key: Key, mesh:
  Mesh)])`; `sync(_ registry:) throws`; `draw(colors:view:projection:fog:context:) throws` through one owned
  `DepthMeshPass` (clear colour settable); `release()`; `renderer(for:)`; `gpuParts`; `partBuilds`; the test seam
  `failAfterBuildsForTesting`; `retiredLimit` 16. Ripple's drawings keep `gpuParts`, `partBuilds`, `renderer(_:_:)`
  and their seams by forwarding.

## D9 Not applicable here (prompt list)

Input and gesture timing (R03-G03-06); hue shading, glass, glow and animation (R03-G03-05); persistence (R03-G03-08);
the level catalog (R03-G03-03, unchanged); D3 resource caps (shared tier table; device numbers wait for the campaign).
