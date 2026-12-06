// ProjectedCoverage+Exclusive.swift — feature R03-G06-06 T-R03G0606-039 (agent S) (CLAUDE.md rule 13). The measured
// pixels of the selection stills, lifted from the identical `exclusivePixels` copies of the Gradient Locksmith and
// Color Alchemy Spires input tests (and the same steps inlined in Harmonic Archipelago's `partPixels`): the cells
// `own` covers under one view-projection and none of `others` covers, eroded by a (2 · erosion + 1)-cell square,
// as pixel indices y × size + x, rows top down like `StillImage`. Same masks, same erosion, same order, so every
// measured set is unchanged. Test support (rule R5): compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`.
#if DEBUG || VISUALCORE_AUTOMATION
import VisualCoreMath

extension ProjectedCoverage {
    /// The pixel indices (y × size + x, ascending) covered by `own` and by none of `others` under `viewProjection`
    /// at `size` × `size`, eroded by `erosion` cells (``eroded(radius:)``); empty when `own` is empty.
    ///
    /// Precondition: `size` in ``sizeRange``, `erosion` ≥ 0. Range: 0 … size² indices. Cost: two
    /// ``mask(_:viewProjection:size:)`` passes plus O(size²). Deterministic.
    public static func exclusivePixels(own: [Mesh], others: [Mesh], viewProjection: Mat4, size: Int,
                                       erosion: Int = 1) -> [Int] {
        guard !own.isEmpty else { return [] }
        let mine: ProjectedCoverage = ProjectedCoverage.mask(own, viewProjection: viewProjection, size: size)
        let rest: ProjectedCoverage = ProjectedCoverage.mask(others, viewProjection: viewProjection, size: size)
        let count: Int = size * size
        var cells: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count { cells[p] = mine.cells[p] && !rest.cells[p] }
        let eroded: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: erosion)
        var out: [Int] = []
        for p in 0..<count where eroded.cells[p] { out.append(p) }
        return out
    }
}
#endif
