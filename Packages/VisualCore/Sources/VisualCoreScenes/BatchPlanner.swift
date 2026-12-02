// BatchPlanner.swift — feature R03-F06 T-R03F06-006 (tests T-R03F06-005; clarifications 1 and 5; research D5, D6;
// contracts/picking-batching-api.md, section BatchPlanner.swift). Per-family draw budgets for the four Round 3 render
// families on quality tiers 0…3, and a pure planner that turns a scene's draw items into instanced draws: opaque items
// first in submission order, each split by the renderer cap; then every translucent instance of every item sorted
// together back to front by the view-space z of its bounds centre (`InstanceOrder.backToFront`), consecutive instances
// of one item merged into one draw and split again by the cap. The plan is refused when it exceeds the family budget.
// The budget table is written out here and in docs/architecture/family-budgets-round3.json; a test checks both agree
// and that tiers 1–3 follow `ParticleBudget.standard`'s shares.
import VisualCoreMath

/// The four Round 3 render families; the raw value is the catalog family name.
public enum RenderFamily: String, CaseIterable, Sendable, Codable {
    /// Harmonic tubes, ribbons and instanced markers.
    case waveMathematics = "Wave mathematics"
    /// Translucent coloured solids sorted far to near, with edge tubes.
    case chromaticLogic = "Chromatic logic"
    /// One solid and its translucent ghost copies.
    case temporalPuzzles = "Temporal puzzles"
    /// Instanced lattices of faceted polytopes.
    case crystalSolids = "Crystal solids"
}

/// Why a budget was refused or a batch plan could not be made.
public enum BatchPlanError: Error, Sendable, Equatable {
    /// The budget's tier lies outside 0…3, or one of its maxima is ≤ 0; the text names the problem.
    case invalidBudget(String)
    /// `FamilyBudget.round3` has no entry for this family and tier.
    case unknownBudget(family: RenderFamily, tier: Int)
    /// Item `item` (its index in the submitted list) is unusable: an empty mesh, no models, a non-finite model, or a
    /// translucent instance whose view-space depth is not finite.
    case invalidItem(item: Int, reason: String)
    /// The renderer cap is ≤ 0; the value is the refused cap.
    case cap(Int)
    /// The plan exceeds the budget; `quantity` is "instances", "drawCalls" or "vertices" (the first one exceeded, in
    /// that order), `value` the plan's total and `limit` the budget's maximum.
    case overBudget(family: RenderFamily, tier: Int, quantity: String, value: Int, limit: Int)
}

/// The most one family may draw in one frame on one quality tier.
///
/// Values come from clarification 1: tier 0 from each family's signature objects; tiers 1–3 keep the draw calls and
/// floor the instances and vertices by the shares 0.6, 0.35 and 0.2 of `ParticleBudget.standard`.
public struct FamilyBudget: Sendable, Equatable, Codable {
    /// The family this budget belongs to.
    public let family: RenderFamily
    /// The quality tier, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// The most instances drawn per frame (> 0).
    public let maxInstances: Int
    /// The most draw calls per frame (> 0).
    public let maxDrawCalls: Int
    /// The most vertices submitted per frame (> 0), counted as mesh vertices × instances of each draw.
    public let maxVertices: Int

    /// The accepted quality tiers.
    static let tierRange: ClosedRange<Int> = 0...3

    /// A validated budget.
    ///
    /// - Throws: `BatchPlanError.invalidBudget` when `tier` lies outside 0…3 or a maximum is ≤ 0 (checked in the order
    ///   tier, instances, draw calls, vertices).
    /// - Complexity: O(1).
    public init(family: RenderFamily, tier: Int, maxInstances: Int, maxDrawCalls: Int,
                maxVertices: Int) throws(BatchPlanError) {
        guard FamilyBudget.tierRange.contains(tier) else { throw .invalidBudget("tier \(tier) is outside 0…3") }
        guard maxInstances > 0 else { throw .invalidBudget("maxInstances \(maxInstances) must be positive") }
        guard maxDrawCalls > 0 else { throw .invalidBudget("maxDrawCalls \(maxDrawCalls) must be positive") }
        guard maxVertices > 0 else { throw .invalidBudget("maxVertices \(maxVertices) must be positive") }
        self.init(checked: family, tier, maxInstances, maxDrawCalls, maxVertices)
    }

    /// The unvalidated initialiser behind the written-out table (its literals are valid by construction and tested).
    private init(checked family: RenderFamily, _ tier: Int, _ maxInstances: Int, _ maxDrawCalls: Int,
                 _ maxVertices: Int) {
        self.family = family
        self.tier = tier
        self.maxInstances = maxInstances
        self.maxDrawCalls = maxDrawCalls
        self.maxVertices = maxVertices
    }

    private enum CodingKeys: String, CodingKey {
        case family, tier, maxInstances, maxDrawCalls, maxVertices
    }

    /// Decodes a budget and validates it like `init(family:tier:maxInstances:maxDrawCalls:maxVertices:)`.
    ///
    /// - Throws: `DecodingError.dataCorrupted` for a tier outside 0…3 or a maximum ≤ 0, and the decoder's errors.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let family: RenderFamily = try container.decode(RenderFamily.self, forKey: .family)
        let tier: Int = try container.decode(Int.self, forKey: .tier)
        let instances: Int = try container.decode(Int.self, forKey: .maxInstances)
        let drawCalls: Int = try container.decode(Int.self, forKey: .maxDrawCalls)
        let vertices: Int = try container.decode(Int.self, forKey: .maxVertices)
        let budget: FamilyBudget
        do {
            budget = try FamilyBudget(family: family, tier: tier, maxInstances: instances, maxDrawCalls: drawCalls,
                                      maxVertices: vertices)
        } catch {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "\(error)"))
        }
        self = budget
    }

    /// The 16 Round 3 budgets, family-major in `RenderFamily.allCases` order, tiers 0…3 within each family
    /// (clarification 1; the same values as docs/architecture/family-budgets-round3.json).
    public static let round3: [FamilyBudget] = [
        FamilyBudget(checked: .waveMathematics, 0, 4_096, 48, 262_144),
        FamilyBudget(checked: .waveMathematics, 1, 2_457, 48, 157_286),
        FamilyBudget(checked: .waveMathematics, 2, 1_433, 48, 91_750),
        FamilyBudget(checked: .waveMathematics, 3, 819, 48, 52_428),
        FamilyBudget(checked: .chromaticLogic, 0, 2_048, 64, 196_608),
        FamilyBudget(checked: .chromaticLogic, 1, 1_228, 64, 117_964),
        FamilyBudget(checked: .chromaticLogic, 2, 716, 64, 68_812),
        FamilyBudget(checked: .chromaticLogic, 3, 409, 64, 39_321),
        FamilyBudget(checked: .temporalPuzzles, 0, 4_096, 48, 196_608),
        FamilyBudget(checked: .temporalPuzzles, 1, 2_457, 48, 117_964),
        FamilyBudget(checked: .temporalPuzzles, 2, 1_433, 48, 68_812),
        FamilyBudget(checked: .temporalPuzzles, 3, 819, 48, 39_321),
        FamilyBudget(checked: .crystalSolids, 0, 8_192, 32, 262_144),
        FamilyBudget(checked: .crystalSolids, 1, 4_915, 32, 157_286),
        FamilyBudget(checked: .crystalSolids, 2, 2_867, 32, 91_750),
        FamilyBudget(checked: .crystalSolids, 3, 1_638, 32, 52_428),
    ]

    /// The Round 3 budget of `family` on `tier`.
    ///
    /// - Throws: `BatchPlanError.unknownBudget` when the table has no entry (any tier outside 0…3).
    /// - Complexity: O(16).
    public static func round3(_ family: RenderFamily, tier: Int) throws(BatchPlanError) -> FamilyBudget {
        for budget in FamilyBudget.round3 where budget.family == family && budget.tier == tier {
            return budget
        }
        throw .unknownBudget(family: family, tier: tier)
    }
}

/// One mesh drawn once per model matrix, opaque or translucent.
public struct DrawItem: Sendable, Equatable {
    /// The mesh; it must have positions and indices.
    public let mesh: Mesh
    /// One model matrix per instance (at least one, all entries finite).
    public let models: [Mat4]
    /// Whether the instances are blended and must be sorted back to front.
    public let translucent: Bool

    /// An item; validation happens in `BatchPlanner.plan`.
    public init(mesh: Mesh, models: [Mat4], translucent: Bool = false) {
        self.mesh = mesh
        self.models = models
        self.translucent = translucent
    }
}

/// One instanced draw call: some instances of one item.
public struct BatchDraw: Sendable, Equatable {
    /// The item's index in the submitted list.
    public let item: Int
    /// The item's instance indices in draw order: non-empty, each below the item's model count, at most the cap.
    public let instances: [Int]
}

/// The draws of one frame and their totals.
public struct BatchPlan: Sendable, Equatable {
    /// The draws in submission order: opaque first, then translucent back to front.
    public let draws: [BatchDraw]
    /// The instances drawn (every submitted instance exactly once).
    public let instanceCount: Int
    /// The draw calls (`draws.count`).
    public let drawCalls: Int
    /// Σ mesh vertices × instances over all draws.
    public let vertexCount: Int
}

/// Plans instanced draws for one family scene within its budget (research D5, D6).
public enum BatchPlanner {
    /// The default renderer cap per draw; equals `InstancedMeshRenderer.maxInstances` (asserted in a test).
    public static let defaultCap: Int = 16_384

    /// The draws of `items` seen through `view`, checked against `budget`.
    ///
    /// Opaque items come first, in item order, each split into consecutive chunks of at most `cap` instances. Then
    /// every translucent instance of every item is sorted by the view-space z of `view · model · bounds.center` with
    /// `InstanceOrder.backToFront` (farthest first; ties keep item order, then instance order); runs of one item are
    /// merged into one draw and split again by `cap`. An empty list gives an empty plan.
    ///
    /// - Throws: `.cap` for `cap` ≤ 0; `.invalidItem` for the first item with an empty mesh (no positions or no
    ///   indices), no models or a non-finite model entry, or a translucent instance whose view depth is not finite;
    ///   `.overBudget` naming the first quantity exceeded, in the order instances, draw calls, vertices.
    /// - Complexity: O(N log N) for N translucent instances plus O(M) for M opaque instances and the meshes' vertices
    ///   (one bounds pass per translucent item).
    public static func plan(_ items: [DrawItem], view: Mat4, budget: FamilyBudget,
                            cap: Int = defaultCap) throws(BatchPlanError) -> BatchPlan {
        guard cap > 0 else { throw .cap(cap) }
        for index in 0..<items.count {
            let item: DrawItem = items[index]
            guard !item.mesh.positions.isEmpty, !item.mesh.indices.isEmpty else {
                throw .invalidItem(item: index, reason: "the mesh is empty")
            }
            guard !item.models.isEmpty else { throw .invalidItem(item: index, reason: "the item has no models") }
            for model in 0..<item.models.count where !isFinite(item.models[model]) {
                throw .invalidItem(item: index, reason: "model \(model) is not finite")
            }
        }

        var draws: [BatchDraw] = []
        for index in 0..<items.count where !items[index].translucent {
            let count: Int = items[index].models.count
            var start: Int = 0
            while start < count {
                let end: Int = min(start + cap, count)
                draws.append(BatchDraw(item: index, instances: Array(start..<end)))
                start = end
            }
        }

        var owners: [Int] = []
        var instances: [Int] = []
        var depths: [Double] = []
        for index in 0..<items.count where items[index].translucent {
            let item: DrawItem = items[index]
            let center: Vec3 = item.mesh.bounds.center ?? Vec3.zero
            for instance in 0..<item.models.count {
                owners.append(index)
                instances.append(instance)
                depths.append(view.applyPoint(item.models[instance].applyPoint(center)).z)
            }
        }
        let order: [Int]
        do {
            order = try InstanceOrder.backToFront(depths: depths)
        } catch {
            var bad: Int = 0
            while bad < depths.count && depths[bad].isFinite { bad += 1 }
            let owner: Int = bad < depths.count ? owners[bad] : 0
            let instance: Int = bad < depths.count ? instances[bad] : 0
            throw .invalidItem(item: owner, reason: "instance \(instance) has a non-finite view depth")
        }
        var runItem: Int = -1
        var run: [Int] = []
        for position in order {
            if owners[position] != runItem || run.count == cap {
                if !run.isEmpty { draws.append(BatchDraw(item: runItem, instances: run)) }
                runItem = owners[position]
                run = []
            }
            run.append(instances[position])
        }
        if !run.isEmpty { draws.append(BatchDraw(item: runItem, instances: run)) }

        var instanceCount: Int = 0
        var vertexCount: Int = 0
        for draw in draws {
            instanceCount += draw.instances.count
            vertexCount += items[draw.item].mesh.positions.count * draw.instances.count
        }
        let plan: BatchPlan = BatchPlan(draws: draws, instanceCount: instanceCount, drawCalls: draws.count,
                                        vertexCount: vertexCount)
        if plan.instanceCount > budget.maxInstances {
            throw .overBudget(family: budget.family, tier: budget.tier, quantity: "instances",
                              value: plan.instanceCount, limit: budget.maxInstances)
        }
        if plan.drawCalls > budget.maxDrawCalls {
            throw .overBudget(family: budget.family, tier: budget.tier, quantity: "drawCalls",
                              value: plan.drawCalls, limit: budget.maxDrawCalls)
        }
        if plan.vertexCount > budget.maxVertices {
            throw .overBudget(family: budget.family, tier: budget.tier, quantity: "vertices",
                              value: plan.vertexCount, limit: budget.maxVertices)
        }
        return plan
    }

    /// Whether all 16 entries of `m` are finite.
    private static func isFinite(_ m: Mat4) -> Bool {
        let columns: [Vec4] = [m.c0, m.c1, m.c2, m.c3]
        for c in columns where !(c.x.isFinite && c.y.isFinite && c.z.isFinite && c.w.isFinite) {
            return false
        }
        return true
    }
}
