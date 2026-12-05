// SceneRowPlanTests.swift — feature R03-G06-04 T-R03G0604-027 (convergence 1): the lifted detail-row fallback
// `SceneRowPlan.firstFitting` through `SceneBudgetFailure`: the first fitting row, the step to a coarser row, the
// budget refusal on the last row and the mapping of any other plan error.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// A scene error like the games' own: its cases satisfy the protocol requirements as written.
private enum RowProbeError: SceneBudgetFailure, Equatable {
    case mesh(part: String, reason: String)
    case budget(tier: Int, vertices: Int)
}

/// The rows of the probe: row r is `5 - r` cubes (24 vertices each), so coarser rows have fewer vertices.
private func cubes(_ row: Int) -> [Mesh] {
    [Mesh](repeating: Mesh.cube(), count: 5 - row)
}

/// A budget of `vertices` vertices and ample instances and draw calls.
private func budget(vertices: Int) throws -> FamilyBudget {
    try FamilyBudget(family: .chromaticLogic, tier: 0, maxInstances: 100, maxDrawCalls: 100, maxVertices: vertices)
}

/// The failure `body` throws, or nil when it returns.
private func failure(_ body: () throws(RowProbeError) -> Void) -> RowProbeError? {
    do {
        try body()
        return nil
    } catch {
        return error
    }
}

@Test func firstFittingKeepsTheRequestedRowWhenItFits() throws {
    var calls: [Int] = []
    let result = try SceneRowPlan.firstFitting(from: 1, rowCount: 4, budget: try budget(vertices: 1_000),
                                               as: RowProbeError.self,
                                               mesh: { $0 }) { (row: Int) throws(RowProbeError) -> [Mesh] in
        calls.append(row)
        return cubes(row)
    }
    #expect(calls == [1])
    #expect(result.row == 1 && result.parts.count == 4)
    let direct: BatchPlan = try BatchPlanner.plan(cubes(1).map { DrawItem(mesh: $0, models: [Mat4.identity],
                                                                            translucent: false) },
                                                  view: Mat4.identity, budget: try budget(vertices: 1_000))
    #expect(result.plan == direct)
}

@Test func firstFittingStepsToTheFirstCoarserRowThatFits() throws {
    // 5, 4, 3, 2 cubes are 120, 96, 72, 48 vertices: a 72-vertex budget first fits row 2.
    var calls: [Int] = []
    let result = try SceneRowPlan.firstFitting(from: 0, rowCount: 4, budget: try budget(vertices: 72),
                                               as: RowProbeError.self,
                                               mesh: { $0 }) { (row: Int) throws(RowProbeError) -> [Mesh] in
        calls.append(row)
        return cubes(row)
    }
    #expect(calls == [0, 1, 2])
    #expect(result.row == 2 && result.plan.vertexCount == 72)
}

@Test func firstFittingRefusesWithTheLastRowsVertices() throws {
    let limit: FamilyBudget = try budget(vertices: 30)
    let refused: RowProbeError? = failure { () throws(RowProbeError) -> Void in
        _ = try SceneRowPlan.firstFitting(from: 1, rowCount: 4, budget: limit, as: RowProbeError.self,
                                      mesh: { $0 }) { (row: Int) throws(RowProbeError) -> [Mesh] in cubes(row) }
    }
    // The last row (3) has 2 cubes, 48 vertices; the refusal names the requested tier.
    #expect(refused == .budget(tier: 1, vertices: 48))
}

@Test func firstFittingMapsAnyOtherPlanErrorToASceneMeshFailure() throws {
    let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
    let items: [DrawItem] = [DrawItem(mesh: Mesh.cube(), models: [Mat4.identity], translucent: false),
                             DrawItem(mesh: empty, models: [Mat4.identity], translucent: false)]
    let limit: FamilyBudget = try budget(vertices: 1_000)
    var direct: BatchPlanError?
    do throws(BatchPlanError) {
        _ = try BatchPlanner.plan(items, view: Mat4.identity, budget: limit)
    } catch {
        direct = error
    }
    guard case .invalidItem? = direct, let direct else {
        Issue.record("the empty mesh was not refused as an invalid item")
        return
    }
    var calls: Int = 0
    let refused: RowProbeError? = failure { () throws(RowProbeError) -> Void in
        _ = try SceneRowPlan.firstFitting(from: 0, rowCount: 4, budget: limit, as: RowProbeError.self,
                                      mesh: { $0 }) { (_: Int) throws(RowProbeError) -> [Mesh] in
            calls += 1
            return [Mesh.cube(), empty]
        }
    }
    #expect(refused == .mesh(part: "scene", reason: direct.summary))
    #expect(calls == 1)
}

@Test func firstFittingPassesThePartsFailureThrough() throws {
    let limit: FamilyBudget = try budget(vertices: 1_000)
    let refused: RowProbeError? = failure { () throws(RowProbeError) -> Void in
        _ = try SceneRowPlan.firstFitting(from: 0, rowCount: 4, budget: limit,
                                      as: RowProbeError.self,
                                      mesh: { $0 }) { (_: Int) throws(RowProbeError) -> [Mesh] in
            throw .mesh(part: "wheel 0", reason: "probe")
        }
    }
    #expect(refused == .mesh(part: "wheel 0", reason: "probe"))
}
