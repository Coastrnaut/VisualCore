// CoverageMask+Hausdorff — feature R04-F03 K3 (FR-R04F03-005, FR-R04F03-006, FR-R04F03-009, FR-R04F03-011;
// SC-R04F03-003, SC-R04F03-008; clarifications Q3, Q4; research N5). CONTRACT STUB (plan step): signatures and
// documentation; the bodies are written at implement.
//
// Boundary cell: a covered cell with a 4-neighbour that is uncovered or outside the mask. Directed squared distance
// A→B: the largest, over boundary cells of A, of the smallest squared Euclidean cell distance (Δx² + Δy²) to a boundary
// cell of B. Computed by an exact two-pass squared Euclidean distance transform of B's boundary (Meijster, Roerdink and
// Hesselink 2000; integer separator, no floating point), O(width · height), then a maximum over A's boundary; the
// same for B→A. Values are exact integers ≤ 2 · 2,047² = 8,380,418 (they fit `Int32`). Memory: one `Int32` working
// buffer of width · height (16 MiB at 2,048 × 2,048) and two row buffers of width; nothing else beyond the result.

/// The exact boundary (Hausdorff) distance between two ``CoverageMask`` values of the same region and size, in cell
/// units.
///
/// Range: masks with equal `min`, `max`, `width` and `height` (1 … 2,048 per side). Exact: squared integer distances in
/// cell units only (a caller with square cells multiplies the root by its cell size). Cost: O(width · height) time,
/// one `Int32` buffer of width · height.
public struct MaskHausdorff: Sendable, Equatable {
    /// The distances, or the statement that they are undefined.
    public enum Outcome: Sendable, Equatable {
        /// The directed squared distances A→B and B→A (both 0 when both boundaries are empty).
        case distances(aToB: Int, bToA: Int)
        /// Exactly one of the two boundaries is empty, so no distance exists (neither 0 nor infinity).
        case undefined
    }

    /// The mask width in cells (1 … 2,048).
    public let width: Int
    /// The mask height in cells (1 … 2,048).
    public let height: Int
    /// The directed squared distances, or `.undefined`.
    public let outcome: Outcome

    /// The squared Hausdorff distance max(A→B, B→A) in squared cell units; nil when ``outcome`` is `.undefined`.
    /// Cost: O(1).
    public var maximumSquared: Int? {
        switch outcome {
        case let .distances(aToB, bToA): return Swift.max(aToB, bToA)
        case .undefined: return nil
        }
    }

    /// The boundary distance of `a` and `b`.
    ///
    /// - Throws: ``ShadowError/mismatchedMasks`` when the regions or sizes differ (the error of ``MaskComparison``).
    /// - Complexity: O(width · height); 2,048 × 2,048 in well under 1 s on the host (measured, not asserted).
    public init(_ a: CoverageMask, _ b: CoverageMask) throws(ShadowError) {
        guard a.min == b.min, a.max == b.max, a.width == b.width, a.height == b.height else {
            throw .mismatchedMasks
        }
        fatalError("R04-F03 contract stub")
    }

    /// The canonical bytes of this result, 4 little-endian `Int64` values: width, height, A→B, B→A (−1, −1 when
    /// undefined). A fixture hash is `StableHash.sha256Hex` over the concatenated bytes of its pairs. Cost: 32 bytes.
    public var canonicalBytes: [UInt8] {
        fatalError("R04-F03 contract stub")
    }

    /// The boundary cells of `mask` as a mask of the same region (internal; tests and the transform use it).
    /// Cost: O(width · height).
    static func boundary(of mask: CoverageMask) -> CoverageMask {
        fatalError("R04-F03 contract stub: \(mask.width)")
    }
}
