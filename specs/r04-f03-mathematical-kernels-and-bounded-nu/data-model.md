# Data model: R04-F03

All values are immutable `Sendable` value types. No storage and no `Codable`: results are recomputed from the inputs,
and only their canonical bytes are hashed. Ranges come from the spec's input schema; bounds come from research N1 … N7.

## Inputs (existing types)

- **ExactPolytope** (R03-F03): box within ±2¹⁵, cuts with |a|, |b|, |c| ≤ 2¹⁵ and |d| ≤ 2³⁰, at most 64 cuts. Internal
  plane list: the 6 box planes first, then the cuts. Vertices are `RationalPoint` (|x|, |y|, |z| < 2⁶³, 0 < w < 2⁴⁸).
- **GridPoint** (`Int` x, y, z): K2's translation, and K4's direction, normal, refracted direction and reflection.
- **LatticeSymmetry** (R03-G17-03): a permutation of [0, 1, 2] and three reversal flags. As a vector map,
  v′[j] = (reversals[j] ? −1 : 1) · v[permutation[j]].
- **CoverageMask** (R02-F13): region `min`, `max` and `width` × `height` cells (1 … 2,048 each), packed row-major.

## New types

| Type | Module | Fields | Invariants |
|---|---|---|---|
| `ContactClass` | VisualCoreMath | `disjoint` 0, `vertex` 1, `edge` 2, `face` 3, `overlap` 4 (`Int` raw values) | the raw value is the hash code |
| `PolytopeContact` | VisualCoreMath | `contactClass: ContactClass`, `region: ExactPolytope` | `region` is canonical; class by research N1; `(p, q)` equals `(q, p)` |
| `PlacementError` | VisualCoreMath | `rotationIndex(Int)`, `improper`, `box`, `offset` | thrown before any vertex is mapped |
| `LatticeSymmetry.properRotations` | VisualCoreMath | 24 `LatticeSymmetry` values | the order of `symmetries(of:)` for a cube, improper removed; [0] is `identity`; closed under composition |
| `MaskHausdorff` | VisualCoreScenes | `width`, `height`, `outcome: Outcome` | `Outcome.distances(aToB:bToA:)` with 0 ≤ value ≤ 8,380,418, or `.undefined` |
| `RefractionField` | VisualCoreMath | `direction`, `normal`, `numerator`, `denominator` | names the refused field |
| `RefractionError` | VisualCoreMath | `component(RefractionField)`, `ratio(RefractionField)`, `zero(RefractionField)`, `notIncoming` | checked in this order |
| `LatticeRefraction` | VisualCoreMath | `outcome: Outcome`, `reflection: GridPoint` | `Outcome.refracted(GridPoint)` has max |component| exactly 2¹⁵, or `.totalInternalReflection`; |reflection| < 2⁴⁸ |

## Internal working state (bounded memory)

| Kernel | Working state | Bound |
|---|---|---|
| K1 | the running intersection (`ExactPolytope`): planes ≤ 140, vertices V | O(V + P) values; a few kilobytes |
| K2 | the mapped planes and vertices of one solid | O(V + P) |
| K3 | one `Int32` buffer of width × height (column distances) and two row arrays of width (envelope sites, separators) | ≤ 16 MiB + 32 KiB at 2,048 × 2,048; 256 KiB at 256 × 256 |
| K4 | about 20 `Int128` scalars | O(1), no allocation |

## Canonical bytes

Every value is a little-endian `Int64`; the hash is `StableHash.sha256Hex` (research N10).

| Kernel | Bytes per result | Fixture hash covers |
|---|---|---|
| K1 | class code, then `ExactPolytope.canonicalBytes()` of the region (two counts, vertices x, y, z, w, faces a, b, c, d) | 10 pairs in order |
| K2 | rotation index k, then the placed solid's `canonicalBytes()` | k = 0 … 23 |
| K3 | width, height, A→B, B→A (−1, −1 when undefined) | 5 pairs |
| K4 | verdict (0 refracted, 1 total internal reflection), Q (0, 0, 0 when reflected), R | 8 cases |

## State transitions

None. The kernels are pure functions. A refusal returns no value. A K1 region whose cut count reached 64 refuses
further cuts (research N2).
