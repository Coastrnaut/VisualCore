// CoverageLayers.swift — feature R03-G05-05 T-R03G0505-036 (CLAUDE.md rule 13). The layer arithmetic and the glow-band
// statistic that the lit still tests of Color Alchemy Spires, Harmonic Archipelago, Prism Symphony, Ripple Clockwork
// and Harmonic Helix each kept privately, lifted byte for byte so that every game measures its masks the same way and
// keeps its exact probe values:
//   - `depth(_:)`: per cell, the number of layers (masks of one size) that cover it;
//   - `union(_:size:)`: the cells any layer covers;
//   - `exclusive(depth:erode:)`: the cells of a layer that no other layer covers (depth exactly 1), eroded by `erode`
//     cells (edge rasterisation) — the games' `only(_:)`;
//   - `background(margin:)`: the cells farther than `margin` cells (square neighbourhood) from every set cell;
//   - `glowBand(...)`: SC-005's band statistic. The band is `source` dilated by `bandRadius` minus `parts`; its gain is
//     (Σ glowing − Σ plain) ÷ band cells over the band in cell order, 0 when the band is empty. The far backdrop is
//     every cell outside `parts` dilated by `farRadius` (and inside `farAllowed` when given); its mean is Σ glowing ÷
//     far cells in cell order, 0 when there is none. The per-cell linear luminance of the two frames is the caller's
//     (a closure of the cell index), so this module needs no image decoding: the summation order and the arithmetic
//     are those of the games' `glowStatistics`, so every `PROBE glow-band` value stays the same.
// Pure and deterministic; no GPU, no randomness, no clock.
import Foundation

/// SC-005's glow-band statistic of one glowing frame against the same frame without glow (see the file header).
///
/// Range: `band` and `farCount` 0 … size²; `gain` and `far` are means of the caller's luminance (0 when their count is
/// 0). Cost: O(1). Deterministic.
public struct GlowBandStatistic: Sendable, Equatable {
    /// The mean luminance the glow adds over the band (glowing minus plain), 0 for an empty band.
    public let gain: Double
    /// The number of band cells.
    public let band: Int
    /// The mean glowing luminance of the far backdrop, 0 when there is no far cell.
    public let far: Double
    /// The number of far backdrop cells.
    public let farCount: Int

    /// A statistic of the given values (not checked). Cost: O(1).
    public init(gain: Double, band: Int, far: Double, farCount: Int) {
        self.gain = gain
        self.band = band
        self.far = far
        self.farCount = farCount
    }
}

extension ProjectedCoverage {
    /// Per cell, the number of `layers` that cover it (0 … layers.count), row-major like `cells`; empty when `layers`
    /// is empty. Precondition: every layer has the first layer's size. Cost: O(layers · size²). Deterministic.
    public static func depth(_ layers: [ProjectedCoverage]) -> [Int] {
        guard let first = layers.first else { return [] }
        let count: Int = first.size * first.size
        var depth: [Int] = [Int](repeating: 0, count: count)
        for layer in layers {
            precondition(layer.size == first.size, "ProjectedCoverage depth needs layers of one size")
            for p in 0..<count where layer.cells[p] { depth[p] += 1 }
        }
        return depth
    }

    /// The cells that any of `layers` covers, at `size` × `size` (an empty list gives the empty mask). Precondition:
    /// `size` in `sizeRange` and every layer of that size. Cost: O(layers · size²). Deterministic.
    public static func union(_ layers: [ProjectedCoverage], size: Int) -> ProjectedCoverage {
        precondition(sizeRange.contains(size), "ProjectedCoverage size \(size) outside 1…4096")
        let count: Int = size * size
        var cells: [Bool] = [Bool](repeating: false, count: count)
        for layer in layers {
            precondition(layer.size == size, "ProjectedCoverage union needs layers of one size")
            for p in 0..<count where layer.cells[p] { cells[p] = true }
        }
        return ProjectedCoverage(size: size, cells: cells)
    }

    /// The cells of this layer that no other layer covers (`depth` exactly 1 there), eroded by `erode` cells
    /// (`eroded(radius:)`); `depth` is `ProjectedCoverage.depth(_:)` of a layer list that holds this layer.
    /// Precondition: `depth.count == size * size`, `erode` ≥ 0. Cost: O(size²). Deterministic.
    public func exclusive(depth: [Int], erode: Int = 1) -> ProjectedCoverage {
        precondition(depth.count == size * size, "ProjectedCoverage exclusive needs size × size depths")
        let count: Int = size * size
        var only: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count { only[p] = cells[p] && depth[p] == 1 }
        return ProjectedCoverage(size: size, cells: only).eroded(radius: erode)
    }

    /// The cells farther than `margin` cells from every set cell: the complement of `dilated(radius: margin)`.
    /// Precondition: `margin` ≥ 0. Cost: O(size²). Deterministic.
    public func background(margin: Int = 1) -> ProjectedCoverage {
        let near: ProjectedCoverage = dilated(radius: margin)
        var far: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<(size * size) { far[p] = !near.cells[p] }
        return ProjectedCoverage(size: size, cells: far)
    }

    /// SC-005's glow-band statistic (see the file header): the band `source` dilated by `bandRadius` minus `parts`,
    /// its mean gain `glowing(p) − plain(p)`, and the mean `glowing(p)` of the cells outside `parts` dilated by
    /// `farRadius` that `farAllowed` (when given) covers.
    ///
    /// - Parameters:
    ///   - source: The silhouettes whose glow is measured (the held beams, membranes, voices, path or spirals).
    ///   - parts: Every drawn part.
    ///   - bandRadius: The band width in cells (the games use 4); ≥ 0.
    ///   - farRadius: The distance beyond which a cell is far backdrop (the games use 16); ≥ 0.
    ///   - farAllowed: When given, only its cells count as far backdrop (Ripple Clockwork leaves its sheet out).
    ///   - glowing: The linear luminance of cell p (row-major, rows top down) of the frame with glow.
    ///   - plain: The linear luminance of cell p of the frame without glow (read on band cells only).
    /// - Precondition: every mask has `source`'s size; both radii ≥ 0.
    /// - Complexity: O(size²) plus one `glowing` call per band and far cell and one `plain` call per band cell.
    ///   Deterministic: cells are summed in index order.
    public static func glowBand(source: ProjectedCoverage, parts: ProjectedCoverage, bandRadius: Int,
                                farRadius: Int, farAllowed: ProjectedCoverage? = nil, glowing: (Int) -> Double,
                                plain: (Int) -> Double) -> GlowBandStatistic {
        let size: Int = source.size
        precondition(parts.size == size, "ProjectedCoverage glowBand needs masks of one size")
        precondition(farAllowed.map { $0.size == size } ?? true, "ProjectedCoverage glowBand needs masks of one size")
        let count: Int = size * size
        let near: [Bool] = source.dilated(radius: bandRadius).cells
        let reach: [Bool] = parts.dilated(radius: farRadius).cells
        let partCells: [Bool] = parts.cells
        let allowed: [Bool]? = farAllowed?.cells
        var withSum: Double = 0
        var withoutSum: Double = 0
        var band: Int = 0
        var farSum: Double = 0
        var farCount: Int = 0
        for p in 0..<count {
            if near[p] && !partCells[p] {
                withSum += glowing(p)
                withoutSum += plain(p)
                band += 1
            }
            if !reach[p] && (allowed?[p] ?? true) {
                farSum += glowing(p)
                farCount += 1
            }
        }
        let gain: Double = band > 0 ? (withSum - withoutSum) / Double(band) : 0
        let far: Double = farCount > 0 ? farSum / Double(farCount) : 0
        return GlowBandStatistic(gain: gain, band: band, far: far, farCount: farCount)
    }
}
