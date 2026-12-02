// BatchPlannerTests — feature R03-F06 T-R03F06-005 (tests first for T-R03F06-006; clarifications 1 and 5; research D5,
// D6). The 16 Round 3 family budgets equal docs/architecture/family-budgets-round3.json (read through #filePath) and
// follow `ParticleBudget.standard`'s shares on tiers 1–3 with draw calls unchanged; 32,773 instances with cap 16,384
// give 3 draws covering every instance once; the translucent order equals an independent stable sort by bounds-centre
// view z, and a slab-and-cube fixture shows that order differs from the translation order (counterexample 2); opaque
// draws come before translucent ones; each family's representative scene plans within budget on tiers 0–3 and one
// enlarged scene per family is refused with `overBudget` naming the quantity; refusals of a bad tier, a zero maximum,
// an empty mesh, no models, a NaN model, a zero cap and an unknown budget. Representative scene totals (instances /
// draw calls / vertices): Wave 260 / 5 / 13,824 (4 tubes of 64 rings × 9 = 576 vertices, 256 spheres of 45);
// Chromatic 28 / 2 / 672 (28 cubes of 24); Temporal 9 / 2 / 5,049 (9 spheres of 561); Crystal 64 / 1 / 6,144 (64
// chamfered boxes of 96). Plain loops and explicit types (CI rule); no wall-clock asserts.
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct BatchPlannerTests {
    // MARK: - Helpers

    /// The committed budget document as decoded by `FamilyBudget`'s validating decoder.
    private struct BudgetFile: Decodable {
        let schema: Int
        let round: Int
        let source: String
        let entries: [FamilyBudget]
    }

    /// The same document's per-entry reasons.
    private struct ReasonFile: Decodable {
        struct Entry: Decodable { let reason: String }
        let entries: [Entry]
    }

    private struct MissingFile: Error { let relative: String }

    /// The repository file at `relative`, found by walking up from this source file.
    private static func repositoryData(_ relative: String) throws -> Data {
        var directory: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        for _ in 0..<12 {
            let candidate: URL = directory.appendingPathComponent(relative)
            if FileManager.default.fileExists(atPath: candidate.path) { return try Data(contentsOf: candidate) }
            directory = directory.deletingLastPathComponent()
        }
        throw MissingFile(relative: relative)
    }

    /// The camera of the family scenes: at (0, 2, 8) looking at (0, 0, −4).
    private static let sceneView: Mat4 = Mat4.lookAt(eye: Vec3(0, 2, 8), target: Vec3(0, 0, -4), up: Vec3(0, 1, 0))

    private static func translations(_ points: [Vec3]) -> [Mat4] {
        var models: [Mat4] = []
        for p in points { models.append(Mat4.translation(p)) }
        return models
    }

    /// `count` translations on a grid of `columns` columns at depth `z`.
    private static func grid(_ count: Int, columns: Int, z: Double) -> [Mat4] {
        var models: [Mat4] = []
        for i in 0..<count {
            let x: Double = Double(i % columns) * 0.1 - 2
            let y: Double = Double(i / columns) * 0.1 - 2
            models.append(Mat4.translation(Vec3(x, y, z)))
        }
        return models
    }

    /// Wave mathematics: 4 harmonic tubes (64 samples, 8 sides, open, no caps: 576 vertices each) and `spheres`
    /// instanced marker spheres (8 × 4 segments: 45 vertices each).
    private static func waveScene(spheres: Int) throws -> [DrawItem] {
        var items: [DrawItem] = []
        for harmonic in 1...4 {
            var path: [Vec3] = []
            for i in 0..<64 {
                let x: Double = -2 + 4 * Double(i) / 63
                path.append(Vec3(x, 0.3 * sin(Double(harmonic) * x * 2), -4 - Double(harmonic) * 0.5))
            }
            let tube: Mesh = try Mesh.tube(path: path, radius: 0.04, sides: 8, caps: false, closed: false)
            items.append(DrawItem(mesh: tube, models: [Mat4.identity]))
        }
        let sphere: Mesh = Mesh.uvSphere(segments: 8, rings: 4, radius: 0.05)
        items.append(DrawItem(mesh: sphere, models: grid(spheres, columns: 64, z: -5)))
        return items
    }

    /// Chromatic logic: 16 translucent cubes, each farther than the last, and `edgeItems` opaque thin boxes as edge
    /// tubes, either one item with 12 instances (`edgeItems` = 1) or that many one-instance items.
    private static func chromaticScene(edgeItems: Int) -> [DrawItem] {
        var glass: [Mat4] = []
        for k in 0..<16 {
            glass.append(Mat4.translation(Vec3(Double(k % 4) - 1.5, Double(k / 4) - 1.5, -4 - Double(k))))
        }
        var items: [DrawItem] = [DrawItem(mesh: Mesh.cube(), models: glass, translucent: true)]
        var edges: [Mat4] = []
        for e in 0..<12 {
            let place: Mat4 = Mat4.translation(Vec3(Double(e) * 0.2 - 1.2, 0, -6))
            edges.append(place * Mat4.scale(Vec3(0.05, 2, 0.05)))
        }
        if edgeItems == 1 {
            items.append(DrawItem(mesh: Mesh.cube(), models: edges))
        } else {
            for e in 0..<edgeItems { items.append(DrawItem(mesh: Mesh.cube(), models: [edges[e % 12]])) }
        }
        return items
    }

    /// Temporal puzzles: one opaque solid and 8 translucent ghost copies of the same sphere.
    private static func temporalScene(segments: Int, rings: Int) -> [DrawItem] {
        let solid: Mesh = Mesh.uvSphere(segments: segments, rings: rings, radius: 0.5)
        var ghosts: [Mat4] = []
        for g in 0..<8 { ghosts.append(Mat4.translation(Vec3(Double(g) * 0.3 - 1, 0, -5 - Double(g) * 0.4))) }
        return [DrawItem(mesh: solid, models: [Mat4.translation(Vec3(0, 0, -4))]),
                DrawItem(mesh: solid, models: ghosts, translucent: true)]
    }

    /// Crystal solids: a lattice of `count` chamfered boxes ([0, 4]³ at depth 1: 96 mesh vertices), 4 per row.
    private static func crystalScene(count: Int) throws -> [DrawItem] {
        let box: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (4, 4, 4))
        let mesh: Mesh = PolytopeMeshes.mesh(try PolytopeMeshes.chamfered(box, depth: 1))
        var models: [Mat4] = []
        for i in 0..<count {
            let p: Vec3 = Vec3(Double(i % 4) * 5, Double((i / 4) % 4) * 5, -20 - Double(i / 16) * 5)
            models.append(Mat4.translation(p) * Mat4.scale(Vec3(0.2, 0.2, 0.2)))
        }
        return [DrawItem(mesh: mesh, models: models)]
    }

    /// The translucent (item, instance) pairs of `plan`, in draw order.
    private static func translucentSequence(_ plan: BatchPlan, _ items: [DrawItem]) -> [[Int]] {
        var sequence: [[Int]] = []
        for draw in plan.draws where items[draw.item].translucent {
            for instance in draw.instances { sequence.append([draw.item, instance]) }
        }
        return sequence
    }

    /// The independent reference order: (item, instance) pairs in submission order, stably insertion-sorted by the
    /// view-space z of the bounds centre, ascending (farthest first).
    private static func referenceOrder(_ items: [DrawItem], view: Mat4) -> [[Int]] {
        var pairs: [[Int]] = []
        var depths: [Double] = []
        for index in 0..<items.count where items[index].translucent {
            let center: Vec3 = items[index].mesh.bounds.center ?? Vec3.zero
            for instance in 0..<items[index].models.count {
                pairs.append([index, instance])
                depths.append(view.applyPoint(items[index].models[instance].applyPoint(center)).z)
            }
        }
        var i: Int = 1
        while i < pairs.count {
            var j: Int = i
            while j > 0 && depths[j - 1] > depths[j] {
                depths.swapAt(j - 1, j)
                pairs.swapAt(j - 1, j)
                j -= 1
            }
            i += 1
        }
        return pairs
    }

    // MARK: - Budget table

    @Test func budgetTableEqualsTheCommittedDocument() throws {
        let data: Data = try BatchPlannerTests.repositoryData("docs/architecture/family-budgets-round3.json")
        let file: BudgetFile = try JSONDecoder().decode(BudgetFile.self, from: data)
        #expect(file.schema == 1)
        #expect(file.round == 3)
        #expect(!file.source.isEmpty)
        #expect(file.entries.count == 16)
        #expect(file.entries == FamilyBudget.round3)
        let reasons: ReasonFile = try JSONDecoder().decode(ReasonFile.self, from: data)
        for entry in reasons.entries { #expect(!entry.reason.isEmpty) }

        #expect(FamilyBudget.round3.count == 16)
        var k: Int = 0
        for family in RenderFamily.allCases {
            for tier in 0...3 {
                #expect(FamilyBudget.round3[k].family == family)
                #expect(FamilyBudget.round3[k].tier == tier)
                #expect(try FamilyBudget.round3(family, tier: tier) == FamilyBudget.round3[k])
                k += 1
            }
        }
    }

    @Test func tierZeroValuesAndShareRule() throws {
        #expect(try FamilyBudget.round3(.waveMathematics, tier: 0)
            == FamilyBudget(family: .waveMathematics, tier: 0, maxInstances: 4_096, maxDrawCalls: 48,
                            maxVertices: 262_144))
        #expect(try FamilyBudget.round3(.chromaticLogic, tier: 0)
            == FamilyBudget(family: .chromaticLogic, tier: 0, maxInstances: 2_048, maxDrawCalls: 64,
                            maxVertices: 196_608))
        #expect(try FamilyBudget.round3(.temporalPuzzles, tier: 0)
            == FamilyBudget(family: .temporalPuzzles, tier: 0, maxInstances: 4_096, maxDrawCalls: 48,
                            maxVertices: 196_608))
        #expect(try FamilyBudget.round3(.crystalSolids, tier: 0)
            == FamilyBudget(family: .crystalSolids, tier: 0, maxInstances: 8_192, maxDrawCalls: 32,
                            maxVertices: 262_144))
        for family in RenderFamily.allCases {
            let base: FamilyBudget = try FamilyBudget.round3(family, tier: 0)
            for tier in 0...3 {
                let share: Double = ParticleBudget.standard.share(tier: tier)
                let budget: FamilyBudget = try FamilyBudget.round3(family, tier: tier)
                #expect(budget.maxInstances == Int(Double(base.maxInstances) * share))
                #expect(budget.maxVertices == Int(Double(base.maxVertices) * share))
                #expect(budget.maxDrawCalls == base.maxDrawCalls)
            }
        }
        #expect(RenderFamily.waveMathematics.rawValue == "Wave mathematics")
        #expect(RenderFamily.crystalSolids.rawValue == "Crystal solids")
        #expect(BatchPlanner.defaultCap == 16_384)
    }

    @Test func decodingValidatesTheBudget() throws {
        let good: String = #"{"family": "Chromatic logic", "tier": 2, "maxInstances": 716, "#
            + #""maxDrawCalls": 64, "maxVertices": 68812}"#
        #expect(try JSONDecoder().decode(FamilyBudget.self, from: Data(good.utf8)) == FamilyBudget.round3[6])
        let badTier: String = #"{"family": "Chromatic logic", "tier": 4, "maxInstances": 1, "#
            + #""maxDrawCalls": 1, "maxVertices": 1}"#
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(FamilyBudget.self, from: Data(badTier.utf8))
        }
        let zero: String = #"{"family": "Crystal solids", "tier": 0, "maxInstances": 0, "#
            + #""maxDrawCalls": 1, "maxVertices": 1}"#
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(FamilyBudget.self, from: Data(zero.utf8))
        }
    }

    // MARK: - Splitting and ordering

    @Test func capSplitsLargeItemsCoveringEveryInstanceOnce() throws {
        let count: Int = 32_773
        let budget: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 0, maxInstances: 40_000,
                                                    maxDrawCalls: 8, maxVertices: 1_000_000)
        var models: [Mat4] = []
        for i in 0..<count {
            models.append(Mat4.translation(Vec3(Double(i % 181), Double(i / 181), -1 - Double(i % 97))))
        }
        for translucent in [false, true] {
            let items: [DrawItem] = [DrawItem(mesh: Mesh.cube(), models: models, translucent: translucent)]
            let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget, cap: 16_384)
            #expect(plan.drawCalls == 3)
            #expect(plan.draws.count == 3)
            #expect(plan.instanceCount == count)
            #expect(plan.vertexCount == 24 * count)
            var seen: [Int] = [Int](repeating: 0, count: count)
            for draw in plan.draws {
                #expect(draw.item == 0)
                #expect(!draw.instances.isEmpty && draw.instances.count <= 16_384)
                for instance in draw.instances { seen[instance] += 1 }
            }
            var once: Int = 0
            for s in seen where s == 1 { once += 1 }
            #expect(once == count)
            if !translucent {
                #expect(plan.draws[0].instances == Array(0..<16_384))
                #expect(plan.draws[1].instances == Array(16_384..<32_768))
                #expect(plan.draws[2].instances == Array(32_768..<32_773))
            } else {
                #expect(plan.draws[0].instances.count == 16_384)
                #expect(plan.draws[2].instances.count == 5)
            }
        }
    }

    @Test func translucentOrderEqualsAnIndependentSort() throws {
        let view: Mat4 = BatchPlannerTests.sceneView
        let sphere: Mesh = Mesh.uvSphere(segments: 8, rings: 4, radius: 0.3)
        let first: [Mat4] = BatchPlannerTests.translations([
            Vec3(0, 0, -3), Vec3(1, 0, -9), Vec3(-1, 1, -5), Vec3(0, -1, -12), Vec3(2, 0, -7),
        ])
        let third: [Mat4] = BatchPlannerTests.translations([
            Vec3(0, 0, -6), Vec3(1, 0, -9), Vec3(0, 1, -2), Vec3(-2, 0, -11),
        ])
        let items: [DrawItem] = [
            DrawItem(mesh: Mesh.cube(), models: first, translucent: true),
            DrawItem(mesh: sphere, models: [Mat4.translation(Vec3(0, 0, -8))]),
            DrawItem(mesh: Mesh.cube(), models: third, translucent: true),
        ]
        let budget: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let plan: BatchPlan = try BatchPlanner.plan(items, view: view, budget: budget)
        let expected: [[Int]] = BatchPlannerTests.referenceOrder(items, view: view)
        #expect(expected.count == 9)
        #expect(BatchPlannerTests.translucentSequence(plan, items) == expected)
        // The tie (item 0 instance 1 and item 2 instance 1 share a translation and a centred mesh) keeps item order.
        var tieFirst: Int = -1
        var tieSecond: Int = -1
        for k in 0..<expected.count {
            if expected[k] == [0, 1] { tieFirst = k }
            if expected[k] == [2, 1] { tieSecond = k }
        }
        #expect(tieFirst >= 0 && tieSecond == tieFirst + 1)
        // Runs of one item are merged: no two consecutive translucent draws share an item.
        for k in 1..<plan.draws.count where items[plan.draws[k].item].translucent {
            #expect(plan.draws[k].item != plan.draws[k - 1].item)
        }
        #expect(plan.instanceCount == 10)
        #expect(plan.drawCalls == plan.draws.count)

        // A cap of 2 splits a merged run of one item into 2, 2, 1, still back to front.
        let five: [DrawItem] = [DrawItem(mesh: Mesh.cube(), models: first, translucent: true)]
        let split: BatchPlan = try BatchPlanner.plan(five, view: view, budget: budget, cap: 2)
        var sizes: [Int] = []
        for draw in split.draws { sizes.append(draw.instances.count) }
        #expect(sizes == [2, 2, 1])
        let splitReference: [[Int]] = BatchPlannerTests.referenceOrder(five, view: view)
        #expect(BatchPlannerTests.translucentSequence(split, five) == splitReference)
    }

    @Test func slabAndCubeUseTheBoundsCentreNotTheTranslation() throws {
        // Counterexample 2: the slab's vertices sit 20 units behind its origin, so its translation is near (z = −2)
        // while its bounds centre is far (z = −22); the cube's translation and centre are both at z = −10.
        var slab: Mesh = Mesh.cube()
        for k in 0..<slab.positions.count {
            let p: Vec3 = slab.positions[k]
            slab.positions[k] = Vec3(p.x * 4, p.y * 4, p.z * 0.1 - 20)
        }
        let items: [DrawItem] = [
            DrawItem(mesh: Mesh.cube(), models: [Mat4.translation(Vec3(0, 0, -10))], translucent: true),
            DrawItem(mesh: slab, models: [Mat4.translation(Vec3(0, 0, -2))], translucent: true),
        ]
        let byTranslation: [Int] = try InstanceOrder.backToFront(depths: [-10, -2])
        #expect(byTranslation == [0, 1])
        let budget: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 3)
        let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
        #expect(plan.draws == [BatchDraw(item: 1, instances: [0]), BatchDraw(item: 0, instances: [0])])
        #expect(BatchPlannerTests.translucentSequence(plan, items)
            == BatchPlannerTests.referenceOrder(items, view: Mat4.identity))
    }

    @Test func opaqueDrawsComeBeforeTranslucentOnes() throws {
        let items: [DrawItem] = [
            DrawItem(mesh: Mesh.cube(), models: [Mat4.translation(Vec3(0, 0, -3))], translucent: true),
            DrawItem(mesh: Mesh.cube(), models: [Mat4.translation(Vec3(0, 0, -1))]),
            DrawItem(mesh: Mesh.cube(), models: [Mat4.translation(Vec3(0, 0, -6))], translucent: true),
            DrawItem(mesh: Mesh.cube(), models: [Mat4.translation(Vec3(0, 0, -20)), Mat4.identity]),
        ]
        let budget: FamilyBudget = try FamilyBudget.round3(.temporalPuzzles, tier: 3)
        let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
        let expected: [BatchDraw] = [
            BatchDraw(item: 1, instances: [0]), BatchDraw(item: 3, instances: [0, 1]),
            BatchDraw(item: 2, instances: [0]), BatchDraw(item: 0, instances: [0]),
        ]
        #expect(plan.draws == expected)
        #expect(plan.instanceCount == 5)
        #expect(plan.drawCalls == 4)
        #expect(plan.vertexCount == 5 * 24)

        let empty: BatchPlan = try BatchPlanner.plan([], view: Mat4.identity, budget: budget)
        #expect(empty == BatchPlan(draws: [], instanceCount: 0, drawCalls: 0, vertexCount: 0))
    }

    // MARK: - Family budgets

    @Test func representativeScenesPlanWithinBudgetOnEveryTier() throws {
        let view: Mat4 = BatchPlannerTests.sceneView
        let scenes: [[DrawItem]] = [
            try BatchPlannerTests.waveScene(spheres: 256),
            BatchPlannerTests.chromaticScene(edgeItems: 1),
            BatchPlannerTests.temporalScene(segments: 32, rings: 16),
            try BatchPlannerTests.crystalScene(count: 64),
        ]
        // Totals per family: instances, draw calls, vertices (see the header for the arithmetic).
        let totals: [[Int]] = [[260, 5, 13_824], [28, 2, 672], [9, 2, 5_049], [64, 1, 6_144]]
        let families: [RenderFamily] = RenderFamily.allCases
        for f in 0..<families.count {
            for tier in 0...3 {
                let budget: FamilyBudget = try FamilyBudget.round3(families[f], tier: tier)
                let plan: BatchPlan = try BatchPlanner.plan(scenes[f], view: view, budget: budget)
                #expect([plan.instanceCount, plan.drawCalls, plan.vertexCount] == totals[f])
            }
        }
        // Chromatic glass is drawn far to near: cube k is farther than cube k − 1.
        let chromatic: BatchPlan = try BatchPlanner.plan(scenes[1], view: view,
                                                         budget: try FamilyBudget.round3(.chromaticLogic, tier: 3))
        var farToNear: [Int] = []
        for k in 0..<16 { farToNear.append(15 - k) }
        #expect(chromatic.draws.last == BatchDraw(item: 0, instances: farToNear))
    }

    @Test func enlargedScenesAreRefusedNamingTheQuantity() throws {
        let view: Mat4 = BatchPlannerTests.sceneView
        let wave: [DrawItem] = try BatchPlannerTests.waveScene(spheres: 4_093)
        #expect(throws: BatchPlanError.overBudget(family: .waveMathematics, tier: 0, quantity: "instances",
                                                  value: 4_097, limit: 4_096)) {
            _ = try BatchPlanner.plan(wave, view: view, budget: try FamilyBudget.round3(.waveMathematics, tier: 0))
        }
        let chromatic: [DrawItem] = BatchPlannerTests.chromaticScene(edgeItems: 65)
        #expect(throws: BatchPlanError.overBudget(family: .chromaticLogic, tier: 0, quantity: "drawCalls",
                                                  value: 66, limit: 64)) {
            _ = try BatchPlanner.plan(chromatic, view: view, budget: try FamilyBudget.round3(.chromaticLogic, tier: 0))
        }
        // 257 × 129 = 33,153 vertices × 9 instances = 298,377.
        let temporal: [DrawItem] = BatchPlannerTests.temporalScene(segments: 256, rings: 128)
        #expect(throws: BatchPlanError.overBudget(family: .temporalPuzzles, tier: 0, quantity: "vertices",
                                                  value: 298_377, limit: 196_608)) {
            _ = try BatchPlanner.plan(temporal, view: view, budget: try FamilyBudget.round3(.temporalPuzzles, tier: 0))
        }
        // 2,731 × 96 = 262,176 vertices.
        let crystal: [DrawItem] = try BatchPlannerTests.crystalScene(count: 2_731)
        #expect(throws: BatchPlanError.overBudget(family: .crystalSolids, tier: 0, quantity: "vertices",
                                                  value: 262_176, limit: 262_144)) {
            _ = try BatchPlanner.plan(crystal, view: view, budget: try FamilyBudget.round3(.crystalSolids, tier: 0))
        }
    }

    @Test func overBudgetNamesTheFirstQuantityInOrder() throws {
        let items: [DrawItem] = [
            DrawItem(mesh: Mesh.cube(), models: [Mat4.identity]),
            DrawItem(mesh: Mesh.cube(), models: [Mat4.identity]),
        ]
        let all: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 1, maxInstances: 1, maxDrawCalls: 1,
                                                 maxVertices: 1)
        #expect(throws: BatchPlanError.overBudget(family: .crystalSolids, tier: 1, quantity: "instances",
                                                  value: 2, limit: 1)) {
            _ = try BatchPlanner.plan(items, view: Mat4.identity, budget: all)
        }
        let draws: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 1, maxInstances: 2, maxDrawCalls: 1,
                                                   maxVertices: 1)
        #expect(throws: BatchPlanError.overBudget(family: .crystalSolids, tier: 1, quantity: "drawCalls",
                                                  value: 2, limit: 1)) {
            _ = try BatchPlanner.plan(items, view: Mat4.identity, budget: draws)
        }
    }

    // MARK: - Refusals

    @Test func refusals() throws {
        #expect(throws: BatchPlanError.invalidBudget("tier 4 is outside 0…3")) {
            _ = try FamilyBudget(family: .waveMathematics, tier: 4, maxInstances: 1, maxDrawCalls: 1, maxVertices: 1)
        }
        #expect(throws: BatchPlanError.invalidBudget("tier -1 is outside 0…3")) {
            _ = try FamilyBudget(family: .waveMathematics, tier: -1, maxInstances: 1, maxDrawCalls: 1, maxVertices: 1)
        }
        #expect(throws: BatchPlanError.invalidBudget("maxInstances 0 must be positive")) {
            _ = try FamilyBudget(family: .chromaticLogic, tier: 0, maxInstances: 0, maxDrawCalls: 1, maxVertices: 1)
        }
        #expect(throws: BatchPlanError.invalidBudget("maxDrawCalls 0 must be positive")) {
            _ = try FamilyBudget(family: .chromaticLogic, tier: 0, maxInstances: 1, maxDrawCalls: 0, maxVertices: 1)
        }
        #expect(throws: BatchPlanError.invalidBudget("maxVertices 0 must be positive")) {
            _ = try FamilyBudget(family: .chromaticLogic, tier: 0, maxInstances: 1, maxDrawCalls: 1, maxVertices: 0)
        }
        #expect(throws: BatchPlanError.unknownBudget(family: .waveMathematics, tier: 9)) {
            _ = try FamilyBudget.round3(.waveMathematics, tier: 9)
        }
        #expect(throws: BatchPlanError.unknownBudget(family: .crystalSolids, tier: -1)) {
            _ = try FamilyBudget.round3(.crystalSolids, tier: -1)
        }

        let budget: FamilyBudget = try FamilyBudget.round3(.temporalPuzzles, tier: 0)
        let good: DrawItem = DrawItem(mesh: Mesh.cube(), models: [Mat4.identity])
        let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        #expect(throws: BatchPlanError.invalidItem(item: 0, reason: "the mesh is empty")) {
            _ = try BatchPlanner.plan([DrawItem(mesh: empty, models: [Mat4.identity])], view: Mat4.identity,
                                      budget: budget)
        }
        var noIndices: Mesh = Mesh.cube()
        noIndices.indices = []
        #expect(throws: BatchPlanError.invalidItem(item: 1, reason: "the mesh is empty")) {
            _ = try BatchPlanner.plan([good, DrawItem(mesh: noIndices, models: [Mat4.identity])],
                                      view: Mat4.identity, budget: budget)
        }
        #expect(throws: BatchPlanError.invalidItem(item: 1, reason: "the item has no models")) {
            _ = try BatchPlanner.plan([good, DrawItem(mesh: Mesh.cube(), models: [])], view: Mat4.identity,
                                      budget: budget)
        }
        let nanModels: [Mat4] = [Mat4.identity, Mat4.identity, Mat4.translation(Vec3(.nan, 0, 0))]
        #expect(throws: BatchPlanError.invalidItem(item: 0, reason: "model 2 is not finite")) {
            _ = try BatchPlanner.plan([DrawItem(mesh: Mesh.cube(), models: nanModels, translucent: true)],
                                      view: Mat4.identity, budget: budget)
        }
        let infinite: Mesh = Mesh(positions: [Vec3(0, 0, 0), Vec3(0, 1, 0), Vec3(0, 0, .infinity)],
                                  normals: [], uvs: [], indices: [0, 1, 2])
        #expect(throws: BatchPlanError.invalidItem(item: 1, reason: "instance 0 has a non-finite view depth")) {
            _ = try BatchPlanner.plan([good, DrawItem(mesh: infinite, models: [Mat4.identity], translucent: true)],
                                      view: Mat4.identity, budget: budget)
        }
        #expect(throws: BatchPlanError.cap(0)) {
            _ = try BatchPlanner.plan([good], view: Mat4.identity, budget: budget, cap: 0)
        }
        #expect(throws: BatchPlanError.cap(-3)) {
            _ = try BatchPlanner.plan([], view: Mat4.identity, budget: budget, cap: -3)
        }
    }
}
