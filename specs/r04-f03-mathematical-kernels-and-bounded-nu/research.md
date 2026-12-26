# Research: R04-F03 — Mathematical kernels and bounded numeric solvers (Round 4)

## 0. Read-only audit (2026-12-26; signatures verified)

The need-by-need audit is drafted as `docs/architecture/math-audit-round4.md` (written at implement, task of the lead).
It covers 51 needs: 35 reuse, 2 adapters, 5 new (4 kernels), 4 game-only and 5 portrayal. The declarations this plan
builds on were opened and read on 2026-12-26 (paths under `Packages/VisualCore/Sources/`):

- **`VisualCoreMath/ExactPolytope.swift`:**
  - `HalfSpace` (:29) and `RationalPoint`; `ExactPolytope` (:149) with `init(boxMin:boxMax:)`, `clipped(by:)` (:232),
    `isEmpty`, `vertices`, `faces` and `hash()` (:261).
  - Private members: `planes` (box planes first, then cuts), `points`, `incidence`, `faceList`; `rebuilt(points:planes:
    cutCount:)` (private static), `meet`, `side`, `cutCount` (internal) and `maximumCuts` = 64 (internal).
  - The overflow proof in the file header (every intermediate below 2¹¹¹) depends only on the coefficient limits and on
    every vertex lying in the starting box, not on the number of planes.
- **`VisualCoreMath/LatticeSymmetry.swift`:** `LatticeSymmetry` (:15) has `permutation`, `reversals`, `identity`
  and `symmetries(of:)` (:49): permutations 012, 021, 102, 120, 201, 210, each with masks 0 … 7 (m = 4·rx + 2·ry + rz).
  It has no public initialiser; its init is `private`.
- **`VisualCoreMath/HalfSpace+Ray.swift`:** `HalfSpace.firstExits(from:along:planes:)` (:50) takes `GridPoint`
  directions with components within ±2¹⁵ (`rayDirectionLimit`). K4's lattice direction is made for it.
- **`VisualCoreMath/GridPoint.swift`:** `GridPoint` (:14) has `Int` components; the integer vector type of the lattice
  queries.
- **`VisualCoreScenes/CoverageMask.swift`:**
  - `CoverageMask` (:13): `min`, `max`, `width`, `height` (1 … 2,048), packed `words` (row-major, bit `x % 64`), a
    subscript that reads outside cells as uncovered.
  - `MaskComparison` (:145) throws `ShadowError.mismatchedMasks` for a different region or size.
- **Package:** `Packages/VisualCore/Package.swift` targets iOS 26 and macOS 15, so `Int128` and `UInt128` are available
  everywhere. VisualCoreScenes depends on VisualCoreMath, never the reverse. No new module, target, dependency or
  product is needed.
- **Tests:** swift-testing (`@Suite`, `@Test`, `#expect`). `@testable import VisualCoreMath` is already used by the
  math tests, so internal helpers can be tested directly.

Model and predictions: the independent stdlib Python model `r04f03_model.py`. The lead keeps it as
`specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py`. Its output is the source of every number
below; prediction digest `0f2b5cce50bda032e7582e29ec239a3dc89c85260a65c95f79e6b5419e8dc607`.

Plan-time feasibility check (scratch copy of the package, not evidence and not committed):

- **Build:** the contract stubs and the `ExactPolytope.swift` access edits of N8 built (`swift build`, exit 0).
- **Existing tests:** `ExactPolytopeTests`, `LatticeSymmetryTests` and the `CoverageMask` suites passed unchanged
  (40 tests, exit 0).
- **K1 and K2 hashes:** a throw-away test using the planned internal paths gave the K1 fixture hash `1318680e…3159bf90`
  (10 classes as expected, both orders equal) and the K2 hash `d5bc8cb9…1e84f38a4`, equal to the model.
- **Rotation order:** `LatticeSymmetry.properRotations` listed the same 24 elements in the same order as the model.

## Decisions

- **N1: K1 contact by the canonical intersection** (FR-R04F03-001, -002; clarification Q2).
  - The intersection P ∩ Q is P cut by every plane of Q (its 6 box planes and its cuts, in order). The cuts use
    `ExactPolytope.cut(by:)`, the body of `clipped(by:)` without the 64-cut guard (N8).
  - The class comes from the canonical result alone: 0 vertices disjoint, 1 vertex, 2 edge; 3 or more vertices with a
    pair of opposite reduced face planes (a, b, c, d) and (−a, −b, −c, −d) face; otherwise overlap.
  - Why the opposite pair is decisive: a convex set whose affine hull is a plane H has exactly the planes equal to H
    as tight constraints. A positive combination of their normals is zero, so both orientations occur. Both appear as
    faces, because each holds the polygon's 3 or more vertices (R03-F03 N3: a flat square has 2 opposite faces).
  - A full-dimensional polytope has no opposite face pair, because opposite planes at the same offset would bound a
    zero-width slab.
  - Symmetry: P ∩ Q and Q ∩ P are the same point set, so their canonical vertices and faces are equal (`==` ignores the
    plane history).
  - Rejected:
    - a separating-axis test in `Double`: it gives no region, has a tolerance and fails on the exact touching cases
      that decide a joint;
    - brute force over all plane triples of 140 planes: about 450,000 triples × 140 side tests, too slow per call;
    - a linear-programming feasibility test: it gives the class only, not the region the games draw.
- **N2: K1 plane limit and cut count** (clarification Q2).
  - The intersection path accepts any plane count. Overflow does not depend on the count (N0), because every vertex
    lies in P's box.
  - For inputs built by the public API the count is at most 2 × (6 + 64) = 140, as clarified. K1 therefore never
    refuses (SC-R04F03-005: K1 has no refusal case).
  - The region's cut count is P's cuts plus Q's planes. A further `clipped(by:)` on a region is refused with
    `tooManyCuts` once that reaches 64, which keeps every later plane list bounded.
  - A region passed again to K1 brings its own planes and costs proportionally more; it is never refused (open point
    O1).
  - Rejected: refusing above 64 planes (clarification Q2) and pruning redundant planes (more code for no game need).
- **N3: K2 rotation order** (FR-R04F03-003).
  - The 24 proper rotations are the elements of `LatticeSymmetry.symmetries(of: GridPoint(x: 1, y: 1, z: 1))` with
    determinant +1, in that order. The determinant is the permutation's sign times the product of the reversal
    signs.
  - The rotation acts on vectors by its linear part v′[j] = s_j · v[π(j)], without the box offset `size − 1 − p` of
    the cell map. Index 0 is `identity`.
  - The list is public as `LatticeSymmetry.properRotations` and built from public members only, because
    `LatticeSymmetry`'s init is private to its file.
  - Rejected:
    - an own enumeration of signed permutations: a second order to keep in step;
    - quaternions or axis-angle in `Double`: cos(π/2) = 6.12 × 10⁻¹⁷ moves vertices off the lattice (counterexample 3).
- **N4: K2 construction** (FR-R04F03-003, -004).
  - Each plane (n, d) maps to (R·n, d + (R·n)·t) and each vertex (x, y, z, w) to (R·(x, y, z) + w·t, w). The vertex
    stays reduced, because a signed permutation keeps the gcd and gcd(x + w·t, w) = gcd(x, w).
  - The canonical form is rebuilt with the now-internal `ExactPolytope.rebuilt` (N8), which recomputes the order,
    incidences and faces. Cost O(V log V + V·P). The cut count is kept.
  - The mapped box planes are again an axis box and stay first in the plane list. A box plane's offset is a box
    coordinate.
  - Checks, before any vertex is mapped, in this order:
    1. index 0 … 23, else `rotationIndex`;
    2. a proper symmetry, else `improper`;
    3. the placed box within ±2¹⁵, else `box`;
    4. every placed offset within ±2³⁰, else `offset`.
  - The R03-F03 overflow proof therefore holds for the placed solid.
  - Offset refusal fixture (it passes the box check): the box [0, 1]³ cut by (32768, 32768, 0, 65536), translated by
    (32767, 32767, 0). The placed box [32767, 32768]² × [0, 1] is in range, but the offset is
    65536 + 32768 · 65534 = 2³¹ > 2³⁰.
  - Test oracles:
    - the solid rebuilt from the placed box plus the mapped cuts in order, through the public API;
    - the model's 24 hashes;
    - the volume 19/3 by an exact fan sum in the test.
  - Rejected: rebuilding by re-clipping in production (64 × the cost for the same set) and a `Double` transform.
- **N5: K3 boundary distance by an exact distance transform** (FR-R04F03-005, -006; clarifications Q3, Q4).
  - A boundary cell is a covered cell with a 4-neighbour that is uncovered or outside the mask.
  - The directed squared distance A→B comes from the exact two-pass squared Euclidean distance transform of B's
    boundary (Meijster, Roerdink and Hesselink 2000):
    - column pass: g(x, y), the vertical distance to the nearest boundary cell, with "none" as width + height;
    - row pass: the lower envelope of the parabolas (x − i)² + g(i)², with the integer separator
      ⌊(u² − i² + g(u)² − g(i)²) / (2(u − i))⌋.
  - All values are exact integers ≤ 2 · 2,047² = 8,380,418, so `Int32` holds them. The maximum over A's boundary
    cells is taken row by row while the row pass runs, so no second full buffer is needed.
  - Memory: one `Int32` buffer of width × height (16 MiB at 2,048²) and two `Int` row arrays of width. Time:
    O(width · height) per direction.
  - Outcomes: both boundaries empty gives `.distances(0, 0)`; exactly one empty gives `.undefined`.
  - Refusal: a different region or size throws `ShadowError.mismatchedMasks`, the error of `MaskComparison`.
  - Rejected:
    - brute force over boundary pairs, up to 2¹⁴ × 2¹⁴ pairs at the limit (the model's method, kept as the test
      oracle on small masks);
    - the floating-point Felzenszwalb–Huttenlocher envelope (the same envelope with a `Double` intersection);
    - chamfer or 8-neighbour distances, which are approximate;
    - repeated dilation, which costs O(H · width · height).
- **N6: K4 exact Snell verdict** (FR-R04F03-007, -008; counterexample 2).
  - Inputs: d, n integer, s = d·n < 0, η = p/q, D = |d|², N = |n|². Then cos² θ₁ = s² / (D·N) and Snell gives
    sin² θ₂ = η²(1 − cos² θ₁).
  - Refraction exists exactly when 1 − sin² θ₂ ≥ 0. Multiplied by q²·D·N > 0, that is
    K = q²·D·N − p²·(D·N − s²) ≥ 0.
  - K < 0 is total internal reflection and K = 0 the exact critical angle; the refracted ray then runs along the
    surface, `(15, 0, 0)` scaled for counterexample 2.
  - The refracted direction is a positive multiple of p·N·d − (p·s + √K)·n. The mirror R = N·d − 2·s·n is exact
    (N times the unit-normal form).
  - Checks before any arithmetic, in the model's order:
    1. a component beyond ±2¹⁵: `component(field)`, direction before normal;
    2. p or q outside 1 … 1,024: `ratio(field)`;
    3. a zero vector: `zero(field)`;
    4. s ≥ 0: `notIncoming` (grazing included).
  - Bounds: D, N ≤ 3·2³⁰, |s| ≤ 3·2³⁰, so K < 2⁸⁴ (`Int128`); |R| < 2⁴⁸ (`Int`).
  - Rejected:
    - `Double` Snell, which misjudges the critical angle (counterexample 2) and differs in the last bit between
      platforms;
    - exact algebraic directions (√K kept symbolic): no caller can use them, because `firstExits` needs integer
      directions.
- **N7: K4 lattice rounding and its bound** (clarification Q5).
  1. With a guard of 20 bits, T = 2²⁰·(p·N·d − p·s·n) − r·n, where r = round(√(K·2⁴⁰)). K·2⁴⁰ < 2¹²⁴ (`UInt128`),
     |T| < 2⁸⁰.
  2. Q = round_half_away(Tᵢ · 2¹⁵ / max|Tᵢ|), so the largest component is exactly 2¹⁵, as `firstExits` accepts.
  3. The square root is an exact integer Newton iteration on `UInt128`, rounded to the nearest (a tie cannot occur for
     integers). There is no floating point and no platform function in the decision path.
  - Angle bound, first order: 1 / (2²¹ · q · √(D·N)) for the square-root rounding, plus √3 · 2⁻¹⁶ for the final
    rounding of at most ½ per component at scale 2¹⁵.
  - Measured by the model: at most 0.59 of the bound on the grid and 0.27 on the fixtures.
  - The tests check the angle with `Double` against the closed-form direction. Its error is far below the bound of
    about 2.6 × 10⁻⁵ rad.
  - Only the scaled direction and the verdict are public. No `Int128` appears in a signature (clarification Q5).
  - Rejected: the unscaled `Int128` T (Q5), and normalising to unit `Double` vectors (not replay-exact).
- **N8: access changes and canonical bytes in `ExactPolytope.swift`** (lead-owned, done before agents A and B start).
  - `planes`: `private` → internal. K1 needs every plane of Q; a flat Q's boundary edges are not faces, so its
    `faces` are not enough. K2 maps every plane.
  - `rebuilt(points:planes:cutCount:)`: `private` → internal (K2).
  - `clipped(by:)` keeps its guard and calls a new internal `cut(by:)` that holds the unchanged body (K1).
  - New public `canonicalBytes() throws(PolytopeError) -> [UInt8]`. `hash()` becomes
    `StableHash.sha256Hex(try canonicalBytes())`, so the bytes are unchanged and R03-F03's 64-cut hash still passes
    (checked in the scratch copy). K1 and K2 fixture hashes concatenate polytope bytes; games hashing several solids
    need the same.
  - Rejected:
    - putting K1 and K2 into `ExactPolytope.swift`: about 700 lines and one file shared by two agents;
    - using only the public API: it breaks on flat solids and on the 64-cut guard.
- **N9: error types.**
  - New `PlacementError` (`rotationIndex(Int)`, `improper`, `box`, `offset`).
  - New `RefractionError` (`component`, `ratio` and `zero`, each naming a `RefractionField`, and `notIncoming`).
  - K3 reuses `ShadowError.mismatchedMasks`, as the spec requires.
  - Rejected: new cases on `PolytopeError`. A public enum gaining cases breaks exhaustive `switch` statements in
    callers.
- **N10: canonical bytes and fixture hashes** (FR-R04F03-009). Every value is a little-endian `Int64`.
  - K1, per pair: the class code (`ContactClass.rawValue`), then `region.canonicalBytes()`.
  - K2, per rotation k: k, then the placed solid's `canonicalBytes()`.
  - K3: width, height, A→B and B→A (−1, −1 when undefined).
  - K4: verdict, Q (0, 0, 0 for total internal reflection) and R.
  - Each result type exposes `canonicalBytes`. A fixture hash is `StableHash.sha256Hex` over the concatenation in
    fixture order. No per-kernel hash helper is public: one way to hash.
- **N11: tests are fixed and short** (nonfunctional guardrails; memory rules on CI type-checking).
  - Fixtures are those of the model, written as explicit literals in plain loops with explicit types.
  - Oracles independent of the code under test:
    - K1: a plane-triple brute force inside the test, as in R03's `ExactPolytopeTests`;
    - K2: the public re-clip construction;
    - K3: brute force on the 64 × 64 fixtures;
    - K4: an independent total-internal-reflection test for n = (0, 1, 0), p²·(dx² + dz²) > q²·D, on the 1,296-case grid
      (dx, dz ∈ −4 … 4, dy ∈ −4 … −1, η ∈ {3/2, 5/3, 2/1, 121/50}).
  - The K3 suite builds two 2,048 × 2,048 masks and prints its duration: the square [100, 1900)² and the same square
    moved 5 cells along x. Every boundary cell then lies exactly 5 cells from the other outline, so A→B = B→A = 25. It
    asserts only the values, not the time (SC-R04F03-008: measured, not asserted).

## Pre-mortem

See [plan.md](plan.md) § Pre-mortem (one pre-mortem for the visual complexity of all Round 4 families).
