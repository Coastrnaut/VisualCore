# Contract K3: MaskHausdorff (VisualCoreScenes)

File: `Packages/VisualCore/Sources/VisualCoreScenes/CoverageMask+Hausdorff.swift` (agent C). Stub:
[CoverageMask+Hausdorff.swift](CoverageMask+Hausdorff.swift). Requirements: FR-R04F03-005, -006, -009, -011;
SC-R04F03-003, -005, -008. Research N5, N10.

```swift
public struct MaskHausdorff: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        case distances(aToB: Int, bToA: Int)
        case undefined
    }
    public let width: Int
    public let height: Int
    public let outcome: Outcome
    public var maximumSquared: Int? { get }                               // nil when undefined
    public init(_ a: CoverageMask, _ b: CoverageMask) throws(ShadowError) // .mismatchedMasks
    public var canonicalBytes: [UInt8] { get }                            // width, height, A→B, B→A (−1, −1)
}
// internal
extension MaskHausdorff { static func boundary(of mask: CoverageMask) -> CoverageMask }
```

## Behaviour

- **Boundary cell:** a covered cell with a 4-neighbour that is uncovered or outside the mask. Cells on the mask edge
  count; a one-cell mask is its own boundary.
- **Directed distance A→B:** the maximum over A's boundary cells of the squared distance to the nearest boundary cell
  of B. It is computed with the exact Meijster transform: an `Int32` buffer of width × height and two row arrays.
  Time O(width · height).
- **Outcomes:** both boundaries empty gives `.distances(0, 0)`; exactly one empty gives `.undefined`.
- **Refusal:** a different `min`, `max`, `width` or `height` throws `ShadowError.mismatchedMasks` before any work.

## Fixtures (model; 64 × 64 masks over any common region, here [0, 64]²)

| Pair | A | B | A→B | B→A | max | IoU |
|---|---|---|---|---|---|---|
| disc-square | disc (2x + 1 − 64)² + (2y + 1 − 64)² ≤ 40² | square 12 ≤ x, y < 52 | 25 | 61 | 61 | 0.7900 |
| disc-disc | disc | disc | 0 | 0 | 0 | 1.0000 |
| rect-spike | rect 10 ≤ x < 54, 20 ≤ y < 44 | rect plus cells (31, 44 … 63) | 1 | 400 | 400 | 0.9814 |
| empty-disc | empty | disc | — | — | undefined | 0.0000 |
| empty-empty | empty | empty | 0 | 0 | 0 | 1.0000 |

Masks are set cell by cell from these integer predicates; the canonical result does not depend on how the cells were
filled. Golden hash over the 5 pairs: `0fc25e237c541774cc4c0cd666d37135f1283668bec993c84b9380d5c64df11f`.

## Tests (`Packages/VisualCore/Tests/VisualCoreScenesTests/MaskHausdorffTests.swift`, agent C)

- The 5 fixtures: values, IoU through `MaskComparison`, and the golden hash.
- A brute-force boundary-pair oracle in the test on the 5 fixtures and on 4 small asymmetric masks.
- A one-cell mask, and cells on the mask edge.
- 2 refusals: a different region, a different size.
- The scale run: two 2,048 × 2,048 squares [100, 1900)², the second moved 5 cells; both directions 25. The duration
  is printed, not asserted.
