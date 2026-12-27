// AuroraGeodeSceneCache — feature R03-G23-04 T-R03G2304-014, 019, 020 (FR-R03G2304-008, 010, 011, 012; research D5 …
// D7; contract specs/r03-g23-04-procedural-geometry-scene-compiler/contracts/scene.md §2, §4, §5). The per-level cache
// of Aurora Geode's scene compiler and the one path every snapshot takes: checks, budget, facts (one readout), parts
// row by row (`SceneRowPlan.firstFitting`), bounds. The source, fan and aurora parts live in one shared `MeshCache`
// under a packed key that holds everything their mesh depends on, so there is no intern table and nothing to reset.
import AuroraGeodeCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The level-only meshes of one detail row.
///
/// Range: those of a checked level. Cost: its meshes. Deterministic.
struct AuroraGeodeLevelMeshes: Sendable, Equatable {
    /// The ground part's mesh.
    let ground: Mesh
    /// The crystal part's mesh.
    let crystal: Mesh
    /// The panes part's mesh.
    let panes: Mesh
    /// The lattice part's mesh.
    let lattice: Mesh
    /// The number of interior points (the lattice part's record).
    let pointCount: Int
    /// The target part's mesh.
    let target: Mesh
}

/// The scene cache of one level: the five level-only meshes per detail row and one `MeshCache` of 256 source, fan and
/// aurora parts keyed `((row · 3 + kind) · 8 + index) · 1,024 + code` (kind 0 source with code (y · 11 + x) · 8, 1 fan
/// with that code + aim, 2 aurora with code mask). The lock flag, the cuts and the facet frame are the level's, so the
/// key is exact. The verdict and the records are built per snapshot.
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache and never shares it.
/// Range: one level. Cost: a snapshot builds only the parts it does not hold. Deterministic: a snapshot equals
/// `AuroraGeodeSceneCompiler.compile` of the same input, whatever was compiled or evicted before.
public final class AuroraGeodeSceneCache {
    /// The entry cap of the part cache: 256 (a witness of the curriculum needs at most 35 keys × 4 rows = 140).
    static let partCapacity: Int = 256
    /// The indices per (row, kind) of the key layout: 8 (sources 0 … 3, facets 0 … 7).
    static let indexSpan: Int = 8
    /// The codes per (row, kind, index) of the key layout: 1,024 (at most 967 is used).
    static let codeSpan: Int = 1_024
    /// The columns per row of a point's code: 11 (x 0 … 10).
    static let columnSpan: Int = 11

    /// The level the cache serves.
    let level: AuroraGeodeLevel
    /// The level's fingerprint, read once.
    let fingerprint: String
    /// The source, fan and aurora part meshes (least recently used evicted first past the cap).
    let partMeshes: MeshCache
    /// The level-only meshes per detail row (at most 4 entries; read by key only, never iterated).
    private var levelMeshes: [Int: AuroraGeodeLevelMeshes] = [:]

    /// How many times the level-only meshes of a row were built: at most once per row. Range: 0 … 4. Cost: O(1).
    /// Deterministic.
    public private(set) var levelBuilds: Int
    /// How many source, fan and aurora parts were built: the part cache's misses. Range: ≥ 0. Cost: O(1).
    /// Deterministic.
    public var partBuilds: Int { partMeshes.misses }

    /// An empty cache for `level` keeping at most 256 part meshes.
    ///
    /// Range: any level. Cost: the level's fingerprint. Deterministic.
    public convenience init(level: AuroraGeodeLevel) {
        self.init(level: level, partCap: Self.partCapacity)
    }

    /// An empty cache keeping at most `partCap` part meshes (the eviction seam).
    ///
    /// Range: `partCap` below 1 counts as 1. Cost: the level's fingerprint. Deterministic.
    init(level: AuroraGeodeLevel, partCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: max(partCap, 1))
        self.levelBuilds = 0
    }

    /// The scene at `setting` and `tier`, reusing cached meshes; equal to `compile`. Fail-closed order: tier, board
    /// reasons, budget lookup, facts, parts per row, batch plan; a throw leaves no partial snapshot and a refused
    /// input builds nothing.
    ///
    /// Range: `tier` 0 … 3, `setting` a board of the level. Cost: one readout, one judgement, one readout hash, the
    /// parts not cached and the verdict. Deterministic.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public func snapshot(setting: AuroraGeodeSetting,
                         tier: Int) throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot {
        try AuroraGeodeSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do {
            budget = try FamilyBudget.round3(AuroraGeodeSceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3.
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam).
    ///
    /// Range, cost and determinism: as the public overload; any `budget`.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    func snapshot(setting: AuroraGeodeSetting, tier: Int,
                  budget: FamilyBudget) throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot {
        try AuroraGeodeSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The snapshot of validated inputs: the facts (one readout), the parts row by row from `tier` until one fits
    /// `budget` (`SceneRowPlan.firstFitting`) and the bounds of `MeshBounds.sphere(enclosing:)`.
    ///
    /// Range: validated inputs. Cost: as `snapshot`. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a part or a plan error (`.mesh(part: "scene", …)`);
    ///   `.budget(tier:vertices:)` past row 3 with row 3's vertices.
    private func planned(setting: AuroraGeodeSetting, tier: Int,
                         budget: FamilyBudget) throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot {
        let facts: AuroraGeodeSceneFacts = AuroraGeodeSceneCompiler.facts(level, setting)
        let fitted: (row: Int, parts: [AuroraGeodeScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: AuroraGeodeSceneDetail.table.count, budget: budget, as: AuroraGeodeSceneError.self,
            mesh: { (part: AuroraGeodeScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(AuroraGeodeSceneError) -> [AuroraGeodeScenePart] in
            try rowParts(row: row, facts: facts)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return AuroraGeodeSceneSnapshot(fingerprint: fingerprint, setting: setting, tier: tier,
                                        detailTier: fitted.row, parts: fitted.parts, sources: facts.sources,
                                        verdict: facts.readout.judgement.canonicalText, readout: facts.readoutHash,
                                        judgement: facts.judgement, vertexCount: fitted.plan.vertexCount,
                                        drawCalls: fitted.plan.drawCalls, boundsCentre: sphere.centre,
                                        boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in scene order with its records text: ground, crystal, panes, lattice, target, the
    /// sources, the fans, the lit facets in compass order and the verdict.
    ///
    /// Range: `row` 0 … 3, `facts` of this cache's level. Cost: the parts not cached and the verdict. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a builder.
    func rowParts(row: Int, facts: AuroraGeodeSceneFacts) throws(AuroraGeodeSceneError) -> [AuroraGeodeScenePart] {
        typealias Compiler = AuroraGeodeSceneCompiler
        let detail: AuroraGeodeSceneDetail = AuroraGeodeSceneDetail.table[row]
        let level: AuroraGeodeLevel = self.level
        let readout: AuroraGeodeReadout = facts.readout
        let fixed: AuroraGeodeLevelMeshes = try levelEntry(detail, facets: readout.facets)
        var parts: [AuroraGeodeScenePart] = []
        func append(_ kind: AuroraGeodeScenePartKind, _ index: Int, _ mesh: Mesh, _ text: String) {
            parts.append(AuroraGeodeScenePart(kind: kind, index: index, mesh: mesh, records: text,
                                              role: Compiler.role(kind)))
        }
        append(.ground, 0, fixed.ground, Compiler.groundText(level))
        append(.crystal, 0, fixed.crystal, Compiler.crystalText(level))
        append(.panes, 0, fixed.panes, CurriculumText.joined(readout.facets))
        append(.lattice, 0, fixed.lattice, String(fixed.pointCount))
        append(.target, 0, fixed.target, Compiler.targetText(level, facets: readout.facets))
        for source in facts.sources {
            let code: Int = Self.pointCode(source)
            let mesh: Mesh = try cached(row: row, kind: .source, index: source.index, code: code) {
                () throws(MeshError) -> Mesh in
                try Compiler.sourceMesh(level, source: source, detail: detail)
            }
            append(.source, source.index, mesh, Compiler.sourceText(source))
        }
        for source in facts.sources {
            let exits: [[Int]] = readout.exits[source.index]
            let code: Int = Self.pointCode(source) + source.aim
            let mesh: Mesh = try cached(row: row, kind: .fan, index: source.index, code: code) {
                () throws(MeshError) -> Mesh in
                try Compiler.fanMesh(level, source: source, exits: exits, detail: detail)
            }
            append(.fan, source.index, mesh, Compiler.fanText(source, exits: exits))
        }
        for facet in readout.facets where readout.aurora[facet] != 0 {
            let mask: Int = readout.aurora[facet]
            let mesh: Mesh = try cached(row: row, kind: .aurora, index: facet, code: mask) {
                () throws(MeshError) -> Mesh in
                try Compiler.auroraMesh(level, facet: facet, mask: mask, detail: detail)
            }
            append(.aurora, facet, mesh, String(mask))
        }
        let verdict: Mesh = try Compiler.closedMesh(.verdict, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.verdictMesh(level, judgement: readout.judgement)
        }
        append(.verdict, 0, verdict, readout.judgement.canonicalText)
        return parts
    }

    /// The code of a source's point: (y · 11 + x) · 8, at most 960; a fan adds its aim.
    ///
    /// Range: x, y 0 … 10. Cost: O(1). Deterministic and one-to-one.
    static func pointCode(_ source: AuroraGeodeSceneSource) -> Int {
        (source.y * columnSpan + source.x) * AuroraGeodeLevel.compassCount
    }

    /// The packed key ((row · 3 + kind) · 8 + index) · 1,024 + code with kind 0 source, 1 fan, 2 aurora.
    ///
    /// Range: row 0 … 3, index 0 … 7, code 0 … 1,023, and one of the three kinds (any other counts as aurora; it is
    /// never cached). Cost: O(1). Deterministic and one-to-one.
    static func partKey(row: Int, kind: AuroraGeodeScenePartKind, index: Int, code: Int) -> UInt64 {
        let kindCode: Int = kind == .source ? 0 : (kind == .fan ? 1 : 2)
        return UInt64(((row * 3 + kindCode) * indexSpan + index) * codeSpan + code)
    }

    /// The cached or new source, fan or aurora part under its packed key. A thrown build is not stored.
    ///
    /// Range: as `partKey`. Cost: O(1) on a hit, else the build and its validation. Deterministic.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)`.
    private func cached(row: Int, kind: AuroraGeodeScenePartKind, index: Int, code: Int,
                        _ make: () throws(MeshError) -> Mesh) throws(AuroraGeodeSceneError) -> Mesh {
        let key: UInt64 = Self.partKey(row: row, kind: kind, index: index, code: code)
        do {
            return try partMeshes.mesh(for: key) { () throws -> Mesh in
                try AuroraGeodeSceneCompiler.closedMesh(kind, index: index, make)
            }
        } catch {
            // `MeshCache` rethrows untyped; the build throws only the scene's own `.mesh(part:reason:)`.
            if let scene = error as? AuroraGeodeSceneError { throw scene }
            throw .mesh(part: "\(kind.rawValue) \(index)", reason: "\(error)")
        }
    }

    /// The cached or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use.
    ///
    /// Range: `facets` the level's present facets. Cost: O(1) after the first use, else five parts. Deterministic.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    private func levelEntry(_ detail: AuroraGeodeSceneDetail,
                            facets: [Int]) throws(AuroraGeodeSceneError) -> AuroraGeodeLevelMeshes {
        typealias Compiler = AuroraGeodeSceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let level: AuroraGeodeLevel = self.level
        let points: [GridPoint] = AuroraGeodeCrystal.interior(level)
        let ground: Mesh = try Compiler.closedMesh(.ground, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.groundMesh(width: level.width, height: level.height)
        }
        let crystal: Mesh = try Compiler.crystalMesh(width: level.width, height: level.height,
                                                     bevels: Compiler.bevels(level))
        let panes: Mesh = try Compiler.closedMesh(.panes, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.panesMesh(level, facets: facets, detail: detail)
        }
        let lattice: Mesh = try Compiler.closedMesh(.lattice, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.latticeMesh(level, points: points)
        }
        let target: Mesh = try Compiler.closedMesh(.target, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.targetMesh(level, facets: facets)
        }
        let entry: AuroraGeodeLevelMeshes = AuroraGeodeLevelMeshes(ground: ground, crystal: crystal, panes: panes,
                                                                   lattice: lattice, pointCount: points.count,
                                                                   target: target)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
