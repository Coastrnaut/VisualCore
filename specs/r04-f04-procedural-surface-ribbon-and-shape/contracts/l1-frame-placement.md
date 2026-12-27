# Contract L1: frame placement (VisualCoreScenes)

File: `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Frame.swift` (built; agent A). Requirements:
FR-R04F04-001, -002, -010, -011; SC-R04F04-001, -005. Research G1, G2, G3, G9.

```swift
extension Mesh {
    public func framed(origin: Vec3, x: Vec3, y: Vec3, z: Vec3, scale: Double = 1) throws(MeshError) -> Mesh
    public func aligned(along direction: Vec3, at origin: Vec3, scale: Double = 1) throws(MeshError) -> Mesh
    // internal
    static let frameTolerance: Double                                              // 1e-9
    func mapped(origin: Vec3, x: Vec3, y: Vec3, z: Vec3, scale: Double) -> Mesh    // the loop, no checks
}
```

## Behaviour

- **`mapped`**, for every position p and every normal n (two separate loops, so differing counts never trap):

  ```swift
  origin + x * (scale * p.x) + y * (scale * p.y) + z * (scale * p.z)
  x * n.x + y * n.y + z * n.z
  ```

  Texture coordinates and indices are untouched. An empty mesh stays empty.
- **`framed`** checks its input, then calls `mapped`. The identity frame with scale 1 returns an equal mesh and the same
  digest. A −0 component may become +0; `==` and `Mesh.digest` treat the two as equal.
- **`aligned`** uses d = `direction.normalized`, (e1, e2) = `Mesh.orthonormalFrame(d)` and the frame (e1, d, e2), so the
  mesh's +y axis points along `direction`.
- **`Mesh.capsule`** (MeshPlacement.swift:147, lead) keeps its own checks and profile. Its closing loop is
  `mesh.mapped(origin: midpoint, x: frame.e1, y: direction, z: frame.e2, scale: 1)`. It calls the internal loop and not
  the checked `framed`: a capsule about 1e-160 long has an axis that is not unit within 1e-9, and it returns a mesh
  instead of throwing, before and after the forward (research G3).
- **Overflow:** finite inputs near the end of the `Double` range can give a non-finite position. L1 does not scan its
  result; `Mesh.validate` reports it, and the `///` comment says so.

## Refusals (`MeshError.invalidInput`, in this order, no mesh)

1. a non-finite `origin`;
2. a non-finite axis;
3. a `scale` that is not finite and positive;
4. |a · a − 1| > 1e-9 for an axis a;
5. |a · b| > 1e-9 for a pair of axes;
6. (x × y) · z ≤ 0.

`aligned` first refuses a zero or non-finite `direction`. A finite direction too short or too long to normalise fails
check 4. Measured on multiples of (1, 2, 2): 1e-155 … 1e150 are accepted, 1e-160 and 1e155 are refused. The documented
range is lengths 1e-150 … 1e150.

## Fixtures (`Mesh.cube()`)

| Call | Digest |
|---|---|
| `aligned(along: (1, 2, 2), at: (1, 2, 3))` | `01cc5914d4da7a117b73cf4eefd2cbbfee698a291b04bc5aba99beac8d956ceb` |
| `framed(origin: (−1, 0.5, 4), x: (0, 0, 1), y: (1, 0, 0), z: (0, 1, 0), scale: 2.5)` | `540cb35372e5e457e30f15609d26c676a566533a0cf8c283efb3529c9b83bf31` |
| `aligned(along: (0, 0, 3), at: (0, 0, 0), scale: 0.75)` | `0b2fc5ff9ce8bc355519c937f207703b0d25d4ec850ca38d84b9dedf63325c79` |
| identity frame, scale 1 | `b480169715d578c85a67d1817629ad16c2448101954d4f3e606fc2a32899e682` (committed cube pin) |

## Tests

`Packages/VisualCore/Tests/VisualCoreScenesTests/MeshFrameTests.swift` (agent A, 13 tests, one of them
`overflowIsReportedByTheMeshCheck`):
- the four digests; the three placed cubes validate with `requireClosed: true`; texture coordinates and indices equal
  the input;
- at least 6 refusals: origin, axis, scale 0 and NaN, axis length (1 + 1e-6), skew, the mirror (1, 0, 0), (0, 1, 0),
  (0, 0, −1), and a zero direction; each throws `.invalidInput`;
- the tolerance: a frame off by 1e-10 is accepted, one off by 1e-8 is refused;
- the frame of `Mesh.orthonormalFrame` is accepted for fixed directions that reach each helper axis, each tie and a
  component of 1e-12;
- the range of `aligned`: (1, 2, 2) times 1e-150 and 1e150 is accepted, times 1e-160 and 1e155 refused;
- the empty mesh;
- the order of the refusals: each call also holds every later fault, and the message names the first check;
- the tiny capsule: `Mesh.capsule` from (0, 0, 0) to (1, 2, 2) · 1e-160, radius 0.25, 4 segments, returns a mesh with 65
  vertices and 336 indices, all positions finite. The two side rings lie closer than the revolution's weld tolerance and
  become one, so there are fewer vertices than the 74 of an ordinary 4-segment capsule. The test passes before and
  after the forward and fails if `Mesh.capsule` ever calls the checked `framed`.

`Packages/VisualCore/Tests/VisualCoreScenesTests/MeshCapsulePinTests.swift` (lead, committed before `Mesh.capsule`
changes):

| Capsule | Helper axis | Vertices / indices | Digest |
|---|---|---|---|
| (−1, 0.5, 2) → (3, −1, 0), radius 0.4, 8 segments | y | 274 / 1,536 | `b3d87d11ab426d651f75db51c2da23a36016b463d968ccdfbd0a3135c7a38c71` |
| (0, −0.22, 0) → (0, 0.22, 0), radius 0.025, 4 segments | x | 74 / 384 | `ad2af17c86c6ef497d799bd6a3706210dc4a806af54bd300d9763bc3deaae3d3` |
| (−1, 0.5, 0) → (1, −0.25, 0), radius 0.04, 6 segments | z | 158 / 864 | `f3c9ada17bad4eb73aae3c6ca10059253269cb35f6e3450df7bcc675f4b4da23` |
