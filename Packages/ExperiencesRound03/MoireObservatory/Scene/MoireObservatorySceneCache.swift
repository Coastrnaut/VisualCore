// MoireObservatorySceneCache — feature R03-G22-04 T-R03G2204-024, 025 (FR-R03G2204-008, 010, 012; spec D11; contract
// specs/r03-g22-04-procedural-geometry-scene-compiler/contracts/scene.md §5, §6). The per-level cache of Moire
// Observatory's scene compiler and the one path every snapshot takes: checks, budget, one readout, records, parts row
// by row (`SceneRowPlan.firstFitting`), bounds. Gratings, dials, field and stars live in one shared `MeshCache` under
// exact small-integer keys, so no text is interned and no two settings of a level share a key.
import MoireObservatoryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The level-only meshes of one detail row.
///
/// Range: those of a checked level. Cost: its meshes. Deterministic.
struct MoireLevelMeshes: Sendable, Equatable {
    /// The board part's mesh.
    let board: Mesh
    /// The frame part's mesh.
    let frame: Mesh
    /// The marks part's mesh.
    let marks: Mesh
}

/// The scene cache of one level: the level-only meshes (board, frame, marks) per detail row and one `MeshCache` of 256
/// grating, dial, field and star parts under the keys of `key(row:kind:index:setting:)`. Tally, verdict and records are
/// built per snapshot.
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache (the presenter on the main
/// actor, or one test) and never shares it. Cost: a snapshot builds only the parts it has not kept. Deterministic: a
/// snapshot equals `MoireObservatorySceneCompiler.compile` of the same input, whatever was compiled before.
public final class MoireSceneCache {
    /// The entry cap of the part cache: 256 (a witness of the curriculum needs at most 33 keys × 4 rows = 132).
    static let partCapacity: Int = 256
    /// The codes of one layer's two dials: 48 (rotation · 6 + offset).
    static let layerCodes: UInt64 = 48
    /// The codes of one (row, slot) pair: 48⁴ = 5,308,416, one per setting of four layers.
    static let slotCodes: UInt64 = 48 * 48 * 48 * 48
    /// The slots of one detail row: 10 (0 … 3 gratings, 4 … 7 dials, 8 field, 9 stars).
    static let slotsPerRow: Int = 10

    /// The level the cache serves.
    let level: MoireObservatoryLevel
    /// The level's fingerprint, read once.
    let fingerprint: String
    /// The grating, dial, field and star meshes (least recently used evicted first past either limit).
    let partMeshes: MeshCache
    /// The level-only meshes per detail row (at most 4 entries); read by row only, never iterated.
    private var levelMeshes: [Int: MoireLevelMeshes] = [:]

    /// How many times the level-only meshes of a row were built: at most once per row. Cost: O(1). Deterministic.
    public private(set) var levelBuilds: Int
    /// How many grating, dial, field and star parts were built: the part cache's misses. Cost: O(1). Deterministic.
    public var partBuilds: Int { partMeshes.misses }

    /// An empty cache for `level` that keeps at most 256 part meshes and the shared 32 MiB.
    ///
    /// Range: any level. Cost: the level's fingerprint. Deterministic.
    public convenience init(level: MoireObservatoryLevel) {
        self.init(level: level, partCap: Self.partCapacity)
    }

    /// An empty cache that keeps at most `partCap` part meshes (the eviction seam) and the shared 32 MiB.
    ///
    /// Range: `partCap` below 1 counts as 1. Cost: the level's fingerprint. Deterministic.
    init(level: MoireObservatoryLevel, partCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: max(partCap, 1))
        self.levelBuilds = 0
    }

    /// The exact key of a cached part: (row · 10 + slot) · 48⁴ + code.
    ///
    /// Slots: 0 … 3 grating k, 4 … 7 dial k, 8 field, 9 stars. The code of a grating or dial is its layer's
    /// rotation · 6 + offset (0 … 47); field and stars take the codes of all layers as digits of base 48, layer 0
    /// first.
    /// Range: `row` 0 … 3, `index` a layer of `setting` for grating and dial, `setting` a board of the cache's level.
    /// The largest key is 212,336,639. The kinds that are never cached (board, frame, marks, tally, verdict) give
    /// `UInt64.max`, which no cached part has. Cost: O(layers). Deterministic.
    static func key(row: Int, kind: MoirePartKind, index: Int, setting: MoireSetting) -> UInt64 {
        func code(_ layer: Int) -> UInt64 {
            UInt64(setting.rotations[layer] * MoireObservatoryLevel.maxPeriod + setting.offsets[layer])
        }
        func joined(_ slot: Int, _ code: UInt64) -> UInt64 {
            UInt64(row * slotsPerRow + slot) * slotCodes + code
        }
        switch kind {
        case .grating:
            return joined(index, code(index))
        case .dial:
            return joined(MoireObservatoryLevel.maxLayers + index, code(index))
        case .field, .stars:
            var all: UInt64 = 0
            for layer in 0..<min(setting.rotations.count, setting.offsets.count) {
                all = all * layerCodes + code(layer)
            }
            return joined(kind == .field ? 8 : 9, all)
        case .board, .frame, .marks, .tally, .verdict:
            return UInt64.max
        }
    }

    /// The scene at `setting` and `tier`, reusing kept meshes; equal to `compile`. Fail-closed order: tier, board
    /// reasons, budget lookup, one readout, records, parts per row, batch plan.
    ///
    /// Range: `tier` 0 … 3, `setting` a board of the level. A refused input builds nothing and leaves both counters
    /// unchanged; a mesh or budget refusal returns no snapshot, and the parts finished before it may stay in the cache.
    /// Cost: one readout, one readout hash, one judgement, the parts not kept, tally and verdict. Deterministic.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public func snapshot(_ setting: MoireSetting,
                         tier: Int) throws(MoireObservatorySceneError) -> MoireSceneSnapshot {
        try MoireObservatorySceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do {
            budget = try FamilyBudget.round3(MoireObservatorySceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3.
            throw .tier(tier)
        }
        return try planned(setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam). As the public overload.
    ///
    /// Range, cost and determinism: as the public overload.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    func snapshot(_ setting: MoireSetting, tier: Int,
                  budget: FamilyBudget) throws(MoireObservatorySceneError) -> MoireSceneSnapshot {
        try MoireObservatorySceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting, tier: tier, budget: budget)
    }

    /// The snapshot of validated inputs: the facts of one readout, the parts row by row from `tier` until one fits
    /// `budget` and the bounds of `MeshBounds.sphere(enclosing:)`. Cost: as `snapshot`. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a part or the batch plan (part "scene"); `.budget(tier:vertices:)` past row
    ///   3 with row 3's vertices.
    private func planned(_ setting: MoireSetting, tier: Int,
                         budget: FamilyBudget) throws(MoireObservatorySceneError) -> MoireSceneSnapshot {
        let facts: MoireSceneFacts = MoireObservatorySceneCompiler.facts(level, setting: setting)
        let fitted: (row: Int, parts: [MoireScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: MoireSceneDetail.table.count, budget: budget, as: MoireObservatorySceneError.self,
            mesh: { (part: MoireScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(MoireObservatorySceneError) -> [MoireScenePart] in
            try rowParts(row: row, setting: setting, facts: facts)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return MoireSceneSnapshot(fingerprint: fingerprint, setting: setting, tier: tier, detailTier: fitted.row,
                                  parts: fitted.parts, gratings: facts.gratings,
                                  dials: MoireObservatorySceneCompiler.dialPlaces(level), verdict: facts.verdict,
                                  readout: facts.readout, judgement: facts.judgement,
                                  vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                  boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in the order of `facts.records` (the scene order). Cost: the parts not kept, tally and
    /// verdict. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a builder.
    private func rowParts(row: Int, setting: MoireSetting,
                          facts: MoireSceneFacts) throws(MoireObservatorySceneError) -> [MoireScenePart] {
        typealias Compiler = MoireObservatorySceneCompiler
        let detail: MoireSceneDetail = MoireSceneDetail.table[row]
        let level: MoireObservatoryLevel = self.level
        let layout: MoireSceneLayout = MoireSceneLayout(level)
        let fixed: MoireLevelMeshes = try levelEntry(detail, layout: layout)
        var parts: [MoireScenePart] = []
        parts.reserveCapacity(facts.records.count)
        for record in facts.records {
            let index: Int = record.index
            let mesh: Mesh
            switch record.kind {
            case .board:
                mesh = fixed.board
            case .frame:
                mesh = fixed.frame
            case .marks:
                mesh = fixed.marks
            case .field:
                mesh = try cached(row: row, kind: .field, index: index, setting: setting) {
                    () throws(MeshError) -> Mesh in
                    try Compiler.fieldMesh(layout, counts: facts.counts)
                }
            case .grating:
                mesh = try cached(row: row, kind: .grating, index: index, setting: setting) {
                    () throws(MeshError) -> Mesh in
                    try Compiler.gratingMesh(layout, layer: index, rotation: setting.rotations[index],
                                             lines: facts.gratings[index], lit: facts.lit[index], detail: detail)
                }
            case .dial:
                mesh = try cached(row: row, kind: .dial, index: index, setting: setting) {
                    () throws(MeshError) -> Mesh in
                    try Compiler.dialMesh(layout, layer: index, rotation: setting.rotations[index],
                                          offset: setting.offsets[index], period: level.periods[index],
                                          locked: level.locked.contains(index), detail: detail)
                }
            case .stars:
                mesh = try cached(row: row, kind: .stars, index: index, setting: setting) {
                    () throws(MeshError) -> Mesh in
                    try Compiler.starsMesh(layout, stars: facts.stars, detail: detail)
                }
            case .tally:
                mesh = try Compiler.closedMesh(.tally, index: index) { () throws(MeshError) -> Mesh in
                    try Compiler.tallyMesh(layout, strays: facts.strays, allowance: level.allowance)
                }
            case .verdict:
                mesh = try Compiler.closedMesh(.verdict, index: index) { () throws(MeshError) -> Mesh in
                    try Compiler.verdictMesh(layout, physical: facts.physical, detail: detail)
                }
            }
            parts.append(MoireScenePart(kind: record.kind, index: index, mesh: mesh, records: record.text,
                                        role: Compiler.role(record.kind)))
        }
        return parts
    }

    /// The kept or new part of `kind` and `index` on row `row`, under its exact key. A thrown build is not stored.
    /// Cost: O(layers) on a hit, else the build and one validation. Deterministic.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)`.
    private func cached(row: Int, kind: MoirePartKind, index: Int, setting: MoireSetting,
                        _ make: () throws(MeshError) -> Mesh) throws(MoireObservatorySceneError) -> Mesh {
        let key: UInt64 = Self.key(row: row, kind: kind, index: index, setting: setting)
        do {
            return try partMeshes.mesh(for: key) { () throws -> Mesh in
                try MoireObservatorySceneCompiler.closedMesh(kind, index: index, make)
            }
        } catch {
            // `MeshCache` rethrows untyped; the build throws only the scene's own `.mesh(part:reason:)`.
            if let scene = error as? MoireObservatorySceneError { throw scene }
            throw .mesh(part: "\(kind.rawValue) \(index)", reason: "\(error)")
        }
    }

    /// The kept or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use. Cost: O(1)
    /// after the first use, else board, frame and marks. Deterministic.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    private func levelEntry(_ detail: MoireSceneDetail,
                            layout: MoireSceneLayout) throws(MoireObservatorySceneError) -> MoireLevelMeshes {
        typealias Compiler = MoireObservatorySceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let level: MoireObservatoryLevel = self.level
        let board: Mesh = try Compiler.closedMesh(.board, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.boardMesh(layout)
        }
        let frame: Mesh = try Compiler.closedMesh(.frame, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.frameMesh(layout, detail: detail)
        }
        let marks: Mesh = try Compiler.closedMesh(.marks, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.marksMesh(layout, targets: level.targets, forbidden: level.forbidden, detail: detail)
        }
        let entry: MoireLevelMeshes = MoireLevelMeshes(board: board, frame: frame, marks: marks)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
