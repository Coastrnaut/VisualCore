// SceneRowPlan — feature R03-G06-04 T-R03G0604-027 (convergence 1; owner ruling 2026-12-03: reusable logic lives in
// VisualCore). The detail-row fallback of a scene compiler, lifted from Harmonic Helix, Ripple Clockwork, Prism
// Symphony, Harmonic Archipelago, Color Alchemy Spires and Gradient Locksmith, which each planned their parts the same
// way: one opaque identity-model `DrawItem` per part through `BatchPlanner.plan`; an over-budget plan steps to the next
// (coarser) row; the last row's over-budget plan becomes the game's `.budget(tier:vertices:)` with the summed part
// vertices; any other plan error becomes `.mesh(part: "scene", reason: error.summary)`. The order of the steps is the
// copies', so the games' snapshots, digests and refusal texts are unchanged.

import VisualCoreMath

/// A scene error that can also carry a budget refusal from ``SceneRowPlan``. The games' scene error enums conform
/// with their existing cases `mesh(part:reason:)` and `budget(tier: Int, vertices: Int)`.
public protocol SceneBudgetFailure: SceneMeshFailure {
    /// Even the coarsest detail row of quality `tier` needs `vertices` vertices, more than the budget allows.
    static func budget(tier: Int, vertices: Int) -> Self
}

/// The shared detail-row fallback of the scene compilers. A namespace; no state.
public enum SceneRowPlan {
    /// The parts of the first row from `tier` on whose plan fits `budget`, with that row and its batch plan.
    ///
    /// Rows are tried in order `tier`, `tier + 1`, … `rowCount - 1`; `parts(row)` builds a row's parts and `mesh`
    /// gives a part's mesh. Range: `0 <= tier < rowCount` (the caller validates the tier). Cost: one `parts` call and
    /// one batch plan per row tried. Deterministic when `parts` is.
    /// - Throws: whatever `parts` throws; `Failure.mesh(part: "scene", reason:)` with the plan error's `summary` for a
    ///   plan error other than over-budget; `Failure.budget(tier: tier, vertices:)` with the summed vertex count of
    ///   the last row's parts when even that row is over budget.
    public static func firstFitting<Part, Failure: SceneBudgetFailure>(
        from tier: Int, rowCount: Int, budget: FamilyBudget, as failure: Failure.Type,
        mesh: (Part) -> Mesh, parts: (Int) throws(Failure) -> [Part]
    ) throws(Failure) -> (row: Int, parts: [Part], plan: BatchPlan) {
        var row: Int = tier
        while true {
            let built: [Part] = try parts(row)
            var items: [DrawItem] = []
            items.reserveCapacity(built.count)
            for part in built { items.append(DrawItem(mesh: mesh(part), models: [Mat4.identity], translucent: false)) }
            do throws(BatchPlanError) {
                let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
                return (row: row, parts: built, plan: plan)
            } catch {
                guard case .overBudget = error else { throw Failure.mesh(part: "scene", reason: error.summary) }
                guard row + 1 < rowCount else {
                    var vertices: Int = 0
                    for part in built { vertices += mesh(part).positions.count }
                    throw Failure.budget(tier: tier, vertices: vertices)
                }
                row += 1
            }
        }
    }
}
