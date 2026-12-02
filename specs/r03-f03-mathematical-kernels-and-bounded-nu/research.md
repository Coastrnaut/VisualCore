# Research: R03-F03 — Mathematical kernels and bounded numeric solvers (Round 3)

## 0. Read-only audit (2026-12-01; signatures verified)

- VisualCoreMath: `Vec3` (`x`, `y`, `z: Double`, `init(_:_:_:)`, `.zero`), `Plane3` (`signedDistance(_:)`,
  `intersect(plane:) -> RayHit3?`), `Ray3` (box, sphere, triangle intersection), `NumericHygiene` (`finite`,
  `normalizedAngle`, `wrapped(_:modulus:) throws(NumericError)`, `quantized(_:step:) throws(NumericError) -> Int64`),
  `StableHash.sha256(_:) -> [UInt8]` and `sha256Hex(_:) -> String`, `PointGroup`, `WallpaperLattice`, orbits and
  cameras. Tests in `Packages/VisualCore/Tests/VisualCoreMathTests` use swift-testing (`@Suite`, `@Test`, `#expect`).
- Package platforms: iOS 26.0, macOS 15.0 (`Packages/VisualCore/Package.swift`), so `Int128` is available on every
  platform the package builds for.
- VisualCoreSimulation: `FixedStepClock`, `FixedStepRunner`, `SeededRandom`, puzzle catalog, generator and certificate
  checking (reused by the timeline and spectral families).
- Not present anywhere in the shared packages: a trigonometric kernel independent of libm, 3D segment–segment
  distance, exact convex polytope clipping. Faceted Forge (R02-G) holds private polytope code inside its experience.

## Decisions

- **D1 — CORDIC sine** (clarification 1): rotation mode in `Int64`, 30 iterations, angle in 65,536 units mapped to a
  2³²-unit internal angle; quadrant reduction first; the arctangent table and the gain reciprocal are committed integer
  literals computed once offline (documented in the source). Bound: |error| ≤ 2⁻²⁶ of full scale, proven against
  `Double` `sin`/`cos` at all 65,536 phases.
- **D2 — Harmonic sums** (clarification 2): `HarmonicKernel.sum(_ harmonics: [Harmonic], tick: Int64) throws ->
  Int64` (Q30), `HarmonicPath.samples(ticks: Range<Int64>) throws -> [HarmonicSample]` and
  `HarmonicPath.hash(ticks:) throws -> String`.
- **D3 — Segment distances** (clarification 3): `SegmentDistance.squared(point:segment:)`,
  `squared(_:_:)` for two segments (the clamped closest-points algorithm with the parallel branch), `bound(...)` and
  `verdict(distanceSquared:radius:bound:) -> ContactVerdict` (`inside`, `outside`, `uncertain`).
- **D4 — Exact polytope** (clarification 4): `ExactPolytope(box:)` from an integer box, `clipped(by:) throws ->
  ExactPolytope` (incremental: classify every vertex by the exact sign, keep inside vertices, add new vertices on cut
  edges as plane triples, add the cut face, drop faces with fewer than 3 distinct vertices), `isEmpty`, `vertices:
  [RationalPoint]`, `faces: [Face]`, `hash() throws -> String`.
- **D5 — Canonical bytes** (clarification 5) as stated in the spec; `StableHash.sha256Hex`.
- **D6 — Reuse for the other two abstractions**: the timeline uses `FixedStepRunner` and `StableHash`; the spectral grid
  uses integer modulo 12. The audit document records both.

## Pre-mortem (all Round 3 families' visual complexity)

If Round 3 fails on math: Wave mathematics games disagree on replay hashes between iOS 26.5 and 27.2 because a float
`sin` changed (D1 prevents it); Harmonic Helix declares a "touch" that the renderer shows as a miss because the
distance was decided inside rounding (D3's "uncertain" forces a tolerance policy in the game); Aurora Geode leaves
slivers that break meshes and hashes (D4 decides exactly). What this feature cannot prevent: a game choosing a bad
tolerance policy for "uncertain" (owned by each game's spec) and visual aliasing (render side, R03-F05/F06).

## Implementation notes

- **N1 — CORDIC precision (2026-12-01).** With a 2³²-unit internal angle and a Q30 datapath (D1's sketch) an exact
  emulation gave a worst error of 15.17 Q30 units, almost the bound of 16. The kernel uses 2⁶² angle units per turn and
  carries x and y in Q60, rounding to Q30 at the end: worst error 2.47 units over all 65,536 phases. The constants were
  computed with 60-digit decimal arithmetic (π by Machin's formula, arctangents by series), documented in the source.
- **N2 — Segment parallel threshold (2026-12-01).** The parallel branch is taken when
  `|d1 × d2|² ≤ ε · max(|d1|², |d2|²) / 4`, which has the units of a squared distance times a squared length and keeps
  the branch's error within ε/4; the general branch's result is also capped by the four endpoint-to-segment distances.
- **N3 — Polytope hash header and closed sets (2026-12-01).** The canonical bytes start with two `Int64` counts
  (vertices, then faces) before the vertex list, so the split between the two lists is never ambiguous; an empty solid
  hashes 16 zero bytes. Face planes are stored divided by the gcd of their coefficients, so one geometric plane is one
  face. Zero-volume results stay exact closed sets (a flat square has 4 vertices and 2 opposite faces); `isEmpty` is true
  only when no point remains.
