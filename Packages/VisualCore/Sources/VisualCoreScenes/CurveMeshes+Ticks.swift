// CurveMeshes+Ticks.swift — feature R04-F04 T-R04F04-014 (lift L3; FR-R04F04-006, FR-R04F04-007, FR-R04F04-010;
// contract specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l3-tick-ribbon.md). A trail ribbon whose
// texture v is the tick, so a shader can part past from future at an exact tick. `Mesh.ribbon` codes v by arc length
// and `CurveSamples` drops the ticks an object rests; this builder groups those ticks with the same rule
// (`CurveSamples.runs`, shared, not copied) and writes each run's last tick. Pure and deterministic.

import VisualCoreMath

extension Mesh {
    /// An open ribbon along a trail with one position per tick, whose texture v is the tick ÷ (ticks − 1).
    ///
    /// Consecutive ticks at one place form a run, by the rule `CurveSamples` drops positions with: a run takes every
    /// following position within 1e-9 × (1 + extent) per component of the run's first position, where the extent is the
    /// largest coordinate magnitude of the trail. The ribbon is `Mesh.ribbon` over the runs' first positions with the
    /// width of each run's last tick, and both vertices of a run get v = last tick of the run ÷ (T − 1) for T ticks.
    /// So after a rest the coloured part starts at the tick the object leaves. Texture u stays 0 and 1 across the
    /// ribbon; v grows strictly from run to run and ends at exactly 1.
    ///
    /// The ribbon is an open, one-sided surface facing its frame normal: `MeshRenderer` culls its back. A trail that
    /// never moved has no ribbon and is refused; draw a bead there (``beads(at:shapes:)``).
    ///
    /// - Parameters:
    ///   - positions: the position at tick 0, 1, … T − 1; T ≥ 2, finite, at least 2 of them distinct.
    ///   - width: one finite positive width, or T of them, one per tick. A width inside a run is checked but not used.
    ///   - initialNormal: the wished surface normal at the start, as in `Mesh.ribbon`; nil chooses one.
    ///   - budget: the limit for 2 · runs vertices and 6 · (runs − 1) indices.
    /// - Returns: 2 · runs vertices and 6 · (runs − 1) indices.
    /// - Throws: with no mesh: `MeshError.invalidInput` for fewer than 2 ticks, a non-finite position, fewer than 2
    ///   distinct positions, a per-tick width count other than T, and a per-tick width that is not finite and positive
    ///   at any tick; then what `Mesh.ribbon` refuses: `.invalidInput` for a bad constant width or a non-finite
    ///   `initialNormal`, `.budget` when the counts exceed `budget`.
    /// - Exactness: positions, normals and indices are bit-equal to that `Mesh.ribbon`; v is one correctly rounded
    ///   division of two integers. Equal inputs give bit-equal meshes.
    /// - Complexity: O(T) time and memory.
    public static func tickRibbon(_ positions: [Vec3], width: RibbonWidth, initialNormal: Vec3? = nil,
                                  budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        let ticks: Int = positions.count
        guard ticks >= 2 else { throw .invalidInput("a tick ribbon needs at least 2 ticks") }
        // The full list goes in, so the samples and the runs see one extent and one tolerance.
        let samples: CurveSamples = try CurveSamples(positions: positions, closed: false)
        let runs: [ClosedRange<Int>] = CurveSamples.runs(positions)
        let runWidth: RibbonWidth
        switch width {
        case .constant:
            runWidth = width
        case .perSample(let values):
            guard values.count == ticks else {
                throw .invalidInput("a tick ribbon needs \(ticks) widths, got \(values.count)")
            }
            for value in values {
                guard value.isFinite, value > 0 else {
                    throw .invalidInput("tick ribbon widths must be finite and positive at every tick")
                }
            }
            var kept: [Double] = []
            kept.reserveCapacity(runs.count)
            for run in runs { kept.append(values[run.upperBound]) }
            runWidth = .perSample(kept)
        }
        var mesh: Mesh = try Mesh.ribbon(samples, width: runWidth, initialNormal: initialNormal, budget: budget)
        let last: Double = Double(ticks - 1)
        for (k, run) in runs.enumerated() {
            let v: Double = Double(run.upperBound) / last
            mesh.uvs[2 * k].y = v
            mesh.uvs[2 * k + 1].y = v
        }
        return mesh
    }
}
