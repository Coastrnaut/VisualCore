# Research: R03-G02-04 — Ripple Clockwork: procedural geometry scene compiler

## §0 Audit (read-only, 2026-12-03)

- `MeshShapes.tube(path:radius:sides:caps:closed:budget:) throws(MeshError) -> Mesh` drops repeated consecutive
  points and, for a closed loop, a last point equal to the first; a closed tube needs at least 3 distinct points and
  joins its seam (residual twist spread by arc length). Sides are clamped to 3 … 256.
- `MeshShapes.revolution(profile:segments:budget:)` revolves around the y axis; axis points become poles.
- `Mesh` has public `positions`, `normals`, `uvs`, `indices` and no transform; `validate(requireClosed:budget:)` judges
  edges on position-welded topology; `digest` gives a hex string.
- `BatchPlanner.plan(_:view:budget:cap:)` and `FamilyBudget.round3(.waveMathematics, tier:)` as used by Harmonic Helix;
  the catalog family of R03-G02 is "Wave mathematics".
- `RippleClockworkField.effectiveGears(_:_:)` traps (precondition) on a setting with the wrong counts or a ratio index
  out of range; `position(_:tick:)` needs 1 … 8 gears and tick ≥ 0; `cycle(_:_:)` gives the 512 exact tick positions.
  The compiler therefore validates the setting itself before calling the Core.
- Gear i contributes x = A_i cos θ, y = A_i sin θ, z = V_i sin θ (the field header: x uses phase + 16,384), so its
  orbit is an ellipse in a plane through the x axis, closed after one turn.
- `ClockCurriculumEntry` carries `band`, `level`, `target` (the witness setting) and `moves`.
- The rendering side as found for Harmonic Helix: `MeshRenderer`, `DepthMeshPass` (the off-screen and window targets
  have no depth buffer), `RenderScene`, `RenderHost.renderOffscreen`, `StillImageEncoder`, `OrbitCamera`.
- Package facts settled at R03-G01-04: VisualCoreRendering only on iOS (`condition: .when(platforms: [.iOS])`); the
  simulator scheme is `ExperiencesRound03-Package`; `check_experience_packages.py` already allows every target named
  after an unregistered catalog experience whose Core exists.

Conclusion at plan time: no VisualCore change was needed. Superseded during implement by the owner ruling of
2026-12-03 (maximal reuse, CLAUDE.md rule 13): see D8.

## D1 Part meshes in world coordinates

- **Decision** (clarification 1): build each mesh with a shared primitive, then move its vertices (rotation also turns
  normals).
  - Path: `MeshShapes.tube(closed: true)` through `cycle` ÷ 1,024; radius r_p = max(0.008 · R, 0.02), R the reach
    Σ (radius + |lift|) ÷ 1,024. Fewer than 3 distinct points → a sphere of the marker radius at point 0, `degenerate`.
  - Gear i: `MeshShapes.tube(closed: true)` along (A cos θ, A sin θ, V sin θ) ÷ 1,024 at θ = 2πk / ringSegments,
    tube radius min(0.004 · R, 0.1 · A ÷ 1,024), translated to `position(prefix of i effective gears, tick)` ÷ 1,024
    (origin for i = 0).
  - Node: sphere of the node's radius at its centre. Volume: capsule as Harmonic Helix (shorter than 1 grid unit →
    sphere). Marker: sphere of 0.025 · R at `position(all effective gears, tick)`.
- **Rationale:** an identity model matrix keeps the digest, batch plan and CPU coverage reference matrix-free.
- **Alternatives:** instancing; ring at full position minus own gear (rejected, counterexample 2).

## D2 Tier detail and fallback

- **Decision** (clarification 3): rows (path sides, ring segments, ring sides, sphere/capsule segments): tier 0 12, 48,
  8, 16; tier 1 10, 40, 8, 12; tier 2 8, 32, 6, 10; tier 3 6, 24, 6, 8. Plan at the requested tier's row; while over
  the requested tier's budget, take the next row; past row 3 throw `.budget`. An internal overload takes an explicit
  budget so the fallback and refusal are testable.
- **Estimate:** largest shape at tier 0: path 513 × 13 ≈ 6.7 k, rings 8 × 49 × 9 ≈ 3.5 k, 29 spheres and capsules
  ≈ 1.1 k each ≈ 32 k; total ≈ 42 k (≤ 52,428 even at tier 3). Smallest shape (1 gear, 1 node): tier 3 ≈ 47 % of tier
  0, below the 60 % bound.

## D3 Digest

- **Decision:** SHA-256 hex (`StableHash`) of `"rc-scene 1\n<tier> <detailTier>\n"` followed by one line per part,
  `<kind> <index> <mesh digest>\n`; computed when read (the Harmonic Helix lesson: digests dominate debug compiles).

## D4 Cache

- **Decision:** `ClockSceneCache`, a value type for one level, keyed by detail row. It keeps the node and volume parts,
  each gear's ring shape at the origin and the marker sphere at the origin; it keeps the path part keyed by the
  setting. A tick change only translates ring shapes and the marker. Counters `levelBuilds` and `pathBuilds` prove
  reuse (FR-009). A cache snapshot equals `compile` for the same inputs.
- **Alternatives:** a global cache (shared mutable state across actors).

## D5 Ticks

- **Decision:** the compiler takes tick ≥ 0 and uses t mod 512 everywhere; the snapshot stores the reduced tick, so the
  scene and digest of t and t mod 512 are equal.

## D6 Stills and coverage

- **Decision** (clarification 4): rc-001, rc-021, rc-041, rc-061 and rc-081 at the entry's `target`, tick 0, tier 0,
  256 × 256, clear black. `ClockSceneFraming.camera` targets the bounds centre with yaw 0.6 and pitch 0.35 at 2.2 × the
  bounds radius. CPU reference: the same projected triangles rasterized (pixel-centre inclusion); a mask pixel is drawn
  when a lit pixel lies within 1 px; "empty" is outside the mask dilated by 1 px. `PROBE still <id> <runtime>
  sha256=<hex>`; PNGs under `VC_WRITE_STILLS`.

## D7 Not applicable here (prompt list)

Ripple heightfield, emission and glow (R03-G02-05); input and gesture timing (R03-G02-06); persistence (R03-G02-08);
the level catalog (R03-G02-03, unchanged); D3 resource caps (shared tier table; device numbers wait for the campaign).

## D8 Implementation record (2026-12-03)

- **VisualCore lift** (owner ruling, 2026-12-03): the private sphere, capsule, translate and basis helpers that Harmonic
  Helix and this compiler each carried became shared API in `VisualCoreScenes/MeshPlacement.swift`
  (`Mesh.translated(by:)`, `Mesh.orthonormalFrame(_:)`, `Mesh.sphere(centre:radius:segments:budget:)`,
  `Mesh.capsule(from:to:radius:segments:minimumLength:budget:)`) with tests; Harmonic Helix is not rewritten
  (completed work stays completed). API baseline +6; the reference regression runs because VisualCore changed.
- **Loop period:** when every effective ratio is even the 512-tick cycle repeats after 256 ticks, and a closed tube
  through both laps is non-manifold (20 curriculum scenes). The path is drawn over ticks 0 … p − 1, p the minimal
  period (`VisualCoreMath/LoopPeriod.swift`, `LoopPeriod.minimal`); a path with fewer than 3 distinct points is the
  degenerate sphere.
- **Validation speed:** `Mesh.validate` keeps corner tuples and an edge slot table instead of per-edge arrays (same
  results and order; about 22 % faster in debug). A trial welding change gave no gain and was reverted.
- **Test cost:** one `ClockSceneCache` per level, the cycle reused across detail rows, and closure re-checks scoped to
  the parts a row changes; the 800-scene sweep fell from 77 s to about 31 s run alone (53 s inside the
  full suite, host-scene-r5).
