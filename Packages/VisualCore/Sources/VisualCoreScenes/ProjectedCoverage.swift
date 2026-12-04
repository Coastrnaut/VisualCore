// ProjectedCoverage.swift — feature R03-G03-04 T-R03G0304-003 (agent A) (FR-R03G0304-012; SC-R03G0304-006;
// research D6, D8; contracts/scene.md §ProjectedCoverage). The CPU mask of the pixels that a list of meshes covers
// under one view-projection, lifted byte for byte from the private copies in the Ripple Clockwork and Harmonic Helix
// still tests (`coverageMask`/`coverage`, `morph`, `dilate`), so those tests keep their exact results:
//   - every vertex goes through `viewProjection · (position, 1)`; a vertex with clip w ≤ 1e-9 skips every triangle
//     that uses it; NDC → pixels as (ndc · 0.5 + 0.5) · size;
//   - a triangle whose doubled signed area is at most 1e-12 in magnitude is skipped;
//   - a cell is set when its centre (i + 0.5, j + 0.5) lies inside a triangle, edges included, either winding;
//   - row j of the projection (y up) is stored at row size − 1 − j, so rows run top down like `StillImage`;
//   - meshes and triangles unite (logical or).
// `dilated(radius:)` sets a cell when any cell of its (2r + 1)-cell square is set (cells outside the mask are
// ignored); `eroded(radius:)` keeps a cell only when every cell of that square is set (cells outside count as unset).
// Both run separably with running counts in O(size²) and equal the stills' 3 × 3 `morph` at radius 1.
// `ratios(lit:)` is the stills' measure: drawn = set cells with a lit cell within 1 (3 × 3) ÷ set cells (1 when
// none is set); stray = lit cells outside the mask dilated by 1 ÷ cells outside it (0 when there is none).
// Pure and deterministic; no GPU, no randomness.
import Foundation
import VisualCoreMath

/// A square boolean mask of the cells that projected triangles cover, rows top down (see the file header).
public struct ProjectedCoverage: Sendable, Equatable {
    /// The accepted edge lengths, in cells.
    public static let sizeRange: ClosedRange<Int> = 1...4_096

    /// The edge length in cells (1 … 4,096); the mask holds size × size cells.
    public let size: Int
    /// The cells, row-major, `size` per row, rows top down (index `y × size + x`).
    public private(set) var cells: [Bool]

    /// A mask of `size` × `size` given cells, row-major, rows top down. Precondition: `size` in `sizeRange` and
    /// `cells.count == size * size`. Cost: O(1) beyond the copy.
    public init(size: Int, cells: [Bool]) {
        precondition(Self.sizeRange.contains(size), "ProjectedCoverage size \(size) outside 1…4096")
        precondition(cells.count == size * size, "ProjectedCoverage needs size × size cells")
        self.size = size
        self.cells = cells
    }

    /// The signed doubled area of (a, b, p): positive when p lies left of a → b.
    static func edge(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double, _ px: Double, _ py: Double) -> Double {
        (bx - ax) * (py - ay) - (by - ay) * (px - ax)
    }

    /// The cells that `meshes` cover at `size` × `size` under `viewProjection` (the file header's rule, unchanged
    /// from the still tests). Triangles past the index list's last full triple are ignored; an index outside the
    /// positions traps, as in the originals. Precondition: `size` in `sizeRange`. Cost: O(vertices + covered bounding
    /// boxes). Deterministic.
    public static func mask(_ meshes: [Mesh], viewProjection: Mat4, size: Int) -> ProjectedCoverage {
        precondition(sizeRange.contains(size), "ProjectedCoverage size \(size) outside 1…4096")
        let scale: Double = Double(size)
        var mask: [Bool] = [Bool](repeating: false, count: size * size)
        for mesh in meshes {
            var xs: [Double] = []
            var ys: [Double] = []
            var valid: [Bool] = []
            xs.reserveCapacity(mesh.positions.count)
            ys.reserveCapacity(mesh.positions.count)
            valid.reserveCapacity(mesh.positions.count)
            for position in mesh.positions {
                let clip: Vec4 = viewProjection * Vec4(position, 1)
                let ok: Bool = clip.w > 1e-9
                let w: Double = ok ? clip.w : 1
                xs.append((clip.x / w * 0.5 + 0.5) * scale)
                ys.append((clip.y / w * 0.5 + 0.5) * scale)
                valid.append(ok)
            }
            var t: Int = 0
            while t + 2 < mesh.indices.count {
                let a: Int = Int(mesh.indices[t])
                let b: Int = Int(mesh.indices[t + 1])
                let c: Int = Int(mesh.indices[t + 2])
                t += 3
                guard valid[a], valid[b], valid[c] else { continue }
                let area: Double = edge(xs[a], ys[a], xs[b], ys[b], xs[c], ys[c])
                guard abs(area) > 1e-12 else { continue }
                let minX: Double = max(0, min(xs[a], min(xs[b], xs[c])).rounded(.down))
                let maxX: Double = min(scale - 1, max(xs[a], max(xs[b], xs[c])).rounded(.up))
                let minY: Double = max(0, min(ys[a], min(ys[b], ys[c])).rounded(.down))
                let maxY: Double = min(scale - 1, max(ys[a], max(ys[b], ys[c])).rounded(.up))
                guard minX <= maxX, minY <= maxY else { continue }
                var j: Int = Int(minY)
                while j <= Int(maxY) {
                    let py: Double = Double(j) + 0.5
                    var i: Int = Int(minX)
                    while i <= Int(maxX) {
                        let px: Double = Double(i) + 0.5
                        let w0: Double = edge(xs[b], ys[b], xs[c], ys[c], px, py)
                        let w1: Double = edge(xs[c], ys[c], xs[a], ys[a], px, py)
                        let w2: Double = edge(xs[a], ys[a], xs[b], ys[b], px, py)
                        let inside: Bool = area > 0 ? (w0 >= 0 && w1 >= 0 && w2 >= 0)
                                                    : (w0 <= 0 && w1 <= 0 && w2 <= 0)
                        if inside { mask[(size - 1 - j) * size + i] = true }
                        i += 1
                    }
                    j += 1
                }
            }
        }
        return ProjectedCoverage(size: size, cells: mask)
    }

    /// Whether cell (x, y) is set (row y counted from the top); indices outside the mask read as unset. Cost: O(1).
    public subscript(x x: Int, y y: Int) -> Bool {
        guard x >= 0, x < size, y >= 0, y < size else { return false }
        return cells[y * size + x]
    }

    /// The number of set cells (0 … size²). Cost: O(size²).
    public var count: Int {
        var n: Int = 0
        for cell in cells where cell { n += 1 }
        return n
    }

    /// The mask dilated by a (2 · radius + 1)-cell square: a cell is set when any cell of its square is set, cells
    /// outside the mask ignored. Radius 0 returns the mask; radius 1 equals the stills' 3 × 3 dilation.
    /// Precondition: radius ≥ 0. Cost: O(size²), separable with running counts. Deterministic.
    public func dilated(radius: Int) -> ProjectedCoverage {
        precondition(radius >= 0, "ProjectedCoverage radius must not be negative")
        return ProjectedCoverage(size: size, cells: Self.morph(cells, size: size, radius: radius, all: false))
    }

    /// The mask eroded by a (2 · radius + 1)-cell square: a cell stays set only when every cell of its square is set,
    /// cells outside the mask counting as unset (so the outer `radius` rows and columns clear). Radius 0 returns the
    /// mask; radius 1 equals the stills' 3 × 3 erosion. Precondition: radius ≥ 0. Cost: O(size²), separable with
    /// running counts. Deterministic.
    public func eroded(radius: Int) -> ProjectedCoverage {
        precondition(radius >= 0, "ProjectedCoverage radius must not be negative")
        return ProjectedCoverage(size: size, cells: Self.morph(cells, size: size, radius: radius, all: true))
    }

    /// The still measure against `lit` (size × size, row-major, rows top down): `drawn` is the share of set cells
    /// with a lit cell within 1 (3 × 3), 1 when no cell is set; `stray` is the share of cells outside the mask dilated
    /// by 1 that are lit, 0 when no such cell exists. Both lie in 0 … 1. Precondition: `lit.count == size * size`.
    /// Cost: O(size²). Deterministic.
    public func ratios(lit: [Bool]) -> (drawn: Double, stray: Double) {
        precondition(lit.count == size * size, "ProjectedCoverage ratios need size × size lit cells")
        let near: [Bool] = Self.morph(lit, size: size, radius: 1, all: false)
        let grown: [Bool] = Self.morph(cells, size: size, radius: 1, all: false)
        var coveredCount: Int = 0
        var coveredLit: Int = 0
        var emptyCount: Int = 0
        var emptyLit: Int = 0
        for p in 0..<(size * size) {
            if cells[p] {
                coveredCount += 1
                if near[p] { coveredLit += 1 }
            } else if !grown[p] {
                emptyCount += 1
                if lit[p] { emptyLit += 1 }
            }
        }
        let drawn: Double = coveredCount == 0 ? 1 : Double(coveredLit) / Double(coveredCount)
        let stray: Double = emptyCount == 0 ? 0 : Double(emptyLit) / Double(emptyCount)
        return (drawn: drawn, stray: stray)
    }

    /// `mask` dilated (`all` false: any cell of the square set, outside ignored) or eroded (`all` true: every cell of
    /// the square set, outside counts as unset) by a (2 · radius + 1)-cell square, rows then columns with prefix
    /// counts. Cost: O(size²).
    static func morph(_ mask: [Bool], size: Int, radius: Int, all: Bool) -> [Bool] {
        let full: Int = 2 * radius + 1
        var rows: [Bool] = [Bool](repeating: false, count: size * size)
        var prefix: [Int] = [Int](repeating: 0, count: size + 1)
        for y in 0..<size {
            for x in 0..<size { prefix[x + 1] = prefix[x] + (mask[y * size + x] ? 1 : 0) }
            for x in 0..<size {
                let lo: Int = Swift.max(0, x - radius)
                let hi: Int = Swift.min(size - 1, x + radius)
                let n: Int = prefix[hi + 1] - prefix[lo]
                rows[y * size + x] = all ? n == full : n > 0
            }
        }
        var out: [Bool] = [Bool](repeating: false, count: size * size)
        for x in 0..<size {
            for y in 0..<size { prefix[y + 1] = prefix[y] + (rows[y * size + x] ? 1 : 0) }
            for y in 0..<size {
                let lo: Int = Swift.max(0, y - radius)
                let hi: Int = Swift.min(size - 1, y + radius)
                let n: Int = prefix[hi + 1] - prefix[lo]
                out[y * size + x] = all ? n == full : n > 0
            }
        }
        return out
    }
}
