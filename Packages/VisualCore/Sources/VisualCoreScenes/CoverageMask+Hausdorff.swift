// CoverageMask+Hausdorff — feature R04-F03 K3 T-R04F03-008 (FR-R04F03-005, FR-R04F03-006, FR-R04F03-009,
// FR-R04F03-011; SC-R04F03-003, SC-R04F03-008; clarifications Q3, Q4; research N5, N10).
//
// Boundary cell: a covered cell with a 4-neighbour that is uncovered or outside the mask. Directed squared distance
// A→B: the largest, over boundary cells of A, of the smallest squared Euclidean cell distance (Δx² + Δy²) to a boundary
// cell of B. Computed by an exact two-pass squared Euclidean distance transform of B's boundary (Meijster, Roerdink and
// Hesselink 2000; integer separator, no floating point), O(width · height), then a maximum over A's boundary; the
// same for B→A. Values are exact integers ≤ 2 · 2,047² = 8,380,418 (they fit `Int32`).
//
// Memory (every buffer, analyze amendment A8): the two boundary masks (width · height bits each, 512 KiB each at
// 2,048²), one `Int32` column-distance buffer of width · height (16 MiB at 2,048², reused for both directions) and two
// `Int` row arrays of width (the parabola sites and their start columns, 16 KiB each at 2,048²); about 17 MiB in all at
// 2,048 × 2,048, nothing else beyond the 32-byte result. The boundary masks are built through the existing internal
// `CoverageMask(validatedMin:max:width:height:words:)` (analyze amendment A9).

/// The exact boundary (Hausdorff) distance between two ``CoverageMask`` values of the same region and size, in cell
/// units.
///
/// Range: masks with equal `min`, `max`, `width` and `height` (1 … 2,048 per side). Exact: squared integer distances in
/// cell units only (a caller with square cells multiplies the root by its cell size). Cost: O(width · height) time;
/// memory two boundary masks, one `Int32` buffer of width · height and two row arrays of width (about 17 MiB at
/// 2,048²).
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
    /// - Complexity: O(width · height); 2,048 × 2,048 in well under 1 s on the host (measured, not asserted). Memory as
    ///   in the type documentation.
    public init(_ a: CoverageMask, _ b: CoverageMask) throws(ShadowError) {
        guard a.min == b.min, a.max == b.max, a.width == b.width, a.height == b.height else {
            throw .mismatchedMasks
        }
        width = a.width
        height = a.height
        let boundaryA = Self.boundary(of: a), boundaryB = Self.boundary(of: b)
        let emptyA = boundaryA.words.allSatisfy { $0 == 0 }, emptyB = boundaryB.words.allSatisfy { $0 == 0 }
        if emptyA && emptyB {
            outcome = .distances(aToB: 0, bToA: 0)
        } else if emptyA || emptyB {
            outcome = .undefined
        } else {
            var columns = [Int32](repeating: 0, count: a.width * a.height)
            let aToB = Self.directed(from: boundaryA, to: boundaryB, columns: &columns)
            let bToA = Self.directed(from: boundaryB, to: boundaryA, columns: &columns)
            outcome = .distances(aToB: aToB, bToA: bToA)
        }
    }

    /// The canonical bytes of this result, 4 little-endian `Int64` values: width, height, A→B, B→A (−1, −1 when
    /// undefined). A fixture hash is `StableHash.sha256Hex` over the concatenated bytes of its pairs. Cost: 32 bytes.
    public var canonicalBytes: [UInt8] {
        let pair: (Int64, Int64)
        switch outcome {
        case let .distances(aToB, bToA): pair = (Int64(aToB), Int64(bToA))
        case .undefined: pair = (-1, -1)
        }
        var bytes: [UInt8] = []
        bytes.reserveCapacity(32)
        for value in [Int64(width), Int64(height), pair.0, pair.1] {
            let bits = UInt64(bitPattern: value)
            for k in 0..<8 { bytes.append(UInt8(truncatingIfNeeded: bits >> UInt64(8 * k))) }
        }
        return bytes
    }

    /// The boundary cells of `mask` as a mask of the same region (internal; tests and the transform use it).
    /// Word-parallel: a covered cell stays unless all four neighbours are covered; cells outside read as uncovered,
    /// so edge cells are boundary and a one-cell mask is its own boundary. Padding bits stay zero.
    /// Cost: O(width · height / 64) word operations, one mask of the same size.
    static func boundary(of mask: CoverageMask) -> CoverageMask {
        let perRow = mask.wordsPerRow
        let source = mask.words
        var out = [UInt64](repeating: 0, count: source.count)
        for y in 0..<mask.height {
            let row = y * perRow
            for k in 0..<perRow {
                let c = source[row + k]
                if c == 0 { continue }
                let before: UInt64 = k > 0 ? source[row + k - 1] >> 63 : 0
                let after: UInt64 = k + 1 < perRow ? source[row + k + 1] << 63 : 0
                let left = (c << 1) | before   // bit x: cell x − 1 covered
                let right = (c >> 1) | after   // bit x: cell x + 1 covered (padding reads as uncovered)
                let up: UInt64 = y > 0 ? source[row - perRow + k] : 0
                let down: UInt64 = y + 1 < mask.height ? source[row + perRow + k] : 0
                out[row + k] = c & ~(left & right & up & down)
            }
        }
        return CoverageMask(validatedMin: mask.min, max: mask.max, width: mask.width, height: mask.height, words: out)
    }

    /// The largest, over set cells of `from`, of the exact squared distance to the nearest set cell of `to`; `to` must
    /// have at least one set cell. Meijster two-pass transform: `columns` (width · height `Int32`, overwritten) holds
    /// the vertical distance to the nearest set cell of `to` in the same column (or width + height when the column has
    /// none); each row then takes the lower envelope of the parabolas (x − i)² + columns(i)² with two row arrays and
    /// an exact integer separator. Exact: all arithmetic in `Int`, values ≤ 2 · 2,047². Cost: O(width · height).
    static func directed(from: CoverageMask, to: CoverageMask, columns: inout [Int32]) -> Int {
        let width = to.width, height = to.height, perRow = to.wordsPerRow
        var sites = [Int](repeating: 0, count: width)
        var starts = [Int](repeating: 0, count: width)
        // Unsafe buffer pointers and no generic calls in the loops: the result is the same, the debug build is faster.
        return to.words.withUnsafeBufferPointer { target in
            from.words.withUnsafeBufferPointer { source in
                columns.withUnsafeMutableBufferPointer { g in
                    sites.withUnsafeMutableBufferPointer { s in
                        starts.withUnsafeMutableBufferPointer { t in
                            transform(
                                width: width, height: height, perRow: perRow, target: target.baseAddress!,
                                source: source.baseAddress!, g: g.baseAddress!, s: s.baseAddress!, t: t.baseAddress!)
                        }
                    }
                }
            }
        }
    }

    /// The body of ``directed(from:to:columns:)`` over raw buffers: `target` and `source` are the packed words of `to`
    /// and `from` (`perRow` words per row), `g` the width · height column buffer, `s` and `t` the two row arrays of
    /// width (parabola sites and the first column of each). Exact integer arithmetic; cost O(width · height).
    private static func transform(
        width: Int, height: Int, perRow: Int, target: UnsafePointer<UInt64>, source: UnsafePointer<UInt64>,
        g: UnsafeMutablePointer<Int32>, s: UnsafeMutablePointer<Int>, t: UnsafeMutablePointer<Int>
    ) -> Int {
        let infinity = Int32(width + height)
        // Pass 1: per column the vertical distance to the nearest target cell, top to bottom then bottom to top,
        // walked row-major for locality.
        var y = 0
        while y < height {
            let row = y * width, wordRow = y * perRow
            var x = 0
            while x < width {
                if (target[wordRow + x >> 6] >> UInt64(x & 63)) & 1 == 1 {
                    g[row + x] = 0
                } else if y == 0 {
                    g[row + x] = infinity
                } else {
                    let above = g[row - width + x]
                    g[row + x] = above < infinity ? above + 1 : infinity
                }
                x += 1
            }
            y += 1
        }
        y = height - 2
        while y >= 0 {
            let row = y * width
            var x = 0
            while x < width {
                let below = g[row + width + x] + 1
                if below < g[row + x] { g[row + x] = below }
                x += 1
            }
            y -= 1
        }
        // Pass 2: per row the lower envelope of the parabolas (x − i)² + g(i)², evaluated at the source cells only.
        var best = 0
        y = 0
        while y < height {
            let wordRow = y * perRow
            var any: UInt64 = 0
            var k = 0
            while k < perRow {
                any |= source[wordRow + k]
                k += 1
            }
            if any == 0 {
                y += 1
                continue
            }
            let base = g + y * width
            var q = 0
            s[0] = 0
            t[0] = 0
            var u = 1
            while u < width {
                let gu = Int(base[u]) * Int(base[u])
                while q >= 0 {
                    let sq = s[q], gs = Int(base[sq])
                    let dt = t[q] - sq, du = t[q] - u
                    if dt * dt + gs * gs > du * du + gu { q -= 1 } else { break }
                }
                if q < 0 {
                    q = 0
                    s[0] = u
                } else {
                    let si = s[q], gi = Int(base[si])
                    let numerator = u * u - si * si + gu - gi * gi
                    let denominator = 2 * (u - si)
                    // Floor division (the numerator may be negative).
                    let separator = numerator >= 0
                        ? numerator / denominator
                        : -((-numerator + denominator - 1) / denominator)
                    let w = 1 + separator
                    if w < width {
                        q += 1
                        s[q] = u
                        t[q] = w
                    }
                }
                u += 1
            }
            var x = width - 1
            while x >= 0 {
                if (source[wordRow + x >> 6] >> UInt64(x & 63)) & 1 == 1 {
                    let site = s[q], gs = Int(base[site])
                    let dx = x - site
                    let d = dx * dx + gs * gs
                    if d > best { best = d }
                }
                if x == t[q] { q -= 1 }
                x -= 1
            }
            y += 1
        }
        return best
    }
}
