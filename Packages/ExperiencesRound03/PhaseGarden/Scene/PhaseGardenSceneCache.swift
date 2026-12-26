// PhaseGardenSceneCache — feature R03-G21-04 T-R03G2104-029 (FR-R03G2104-008, 010, 011, 012; research D5 … D7;
// contract specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/scene.md §5, §6). The per-level cache of
// Phase Garden's scene compiler and the one path every snapshot takes: checks, budget, records, parts row by row
// (`SceneRowPlan.firstFitting`), bounds. The loop, flower and trail parts live in one shared `MeshCache` under exact
// keys: a trail's records do not fit in 64 bits, so each "<kind> <index> <records>" text is interned to an id in
// first-seen order. The table is read by key only, never iterated.
import PhaseGardenCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The level-only meshes of one detail row.
///
/// Range: those of a checked level. Cost: its meshes. Deterministic.
struct BloomLevelMeshes: Sendable, Equatable {
    /// The ground part's mesh.
    let ground: Mesh
    /// The pollen part's mesh; nil for a level without links.
    let pollen: Mesh?
}

/// The scene cache of one level: the level-only meshes (ground, pollen) per detail row and one `MeshCache` of 256
/// loop, flower and trail parts keyed `UInt64(((row · 3 + kind) · 4 + index) · 4,096 + id)` (kind 0 loop, 1 flower,
/// 2 trail; `id` the interned records). When 4,096 ids are interned, the table and the `MeshCache` are cleared
/// together before the next one, so an id names one record as long as a mesh is stored under it. The cursor, the
/// verdict and the records are built per snapshot (research D7).
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache (the presenter on the main
/// actor, or one test) and never shares it. Cost: a snapshot builds only the parts it has not seen. Deterministic: a
/// snapshot equals `PhaseGardenSceneCompiler.compile` of the same input, whatever was compiled before.
public final class BloomSceneCache {
    /// The entry cap of the part cache: 256 (a witness of the curriculum needs at most 38 keys × 4 rows = 152).
    static let partCapacity: Int = 256
    /// The ids per (row, kind, index) of the key layout and the largest cap of the intern table: 4,096.
    static let internCapacity: Int = 4_096
    /// The level the cache serves.
    let level: PhaseGardenLevel
    /// The level's fingerprint, read once.
    let fingerprint: String
    /// The loop, flower and trail part meshes (least recently used evicted first past the cap).
    let partMeshes: MeshCache
    /// The number of ids after which the table and the part cache are cleared, 1 … 4,096.
    let internCap: Int
    /// The id of every interned "<kind> <index> <records>" text (at most `internCap` entries).
    private(set) var recordIDs: [String: Int] = [:]
    /// The level-only meshes per detail row (at most 4 entries).
    private var levelMeshes: [Int: BloomLevelMeshes] = [:]

    /// How many times the level-only meshes of a row were built: at most once per row. Cost: O(1). Deterministic.
    public private(set) var levelBuilds: Int
    /// How many loop, flower and trail parts were built: the part cache's misses. Cost: O(1). Deterministic.
    public var partBuilds: Int { partMeshes.misses }

    /// An empty cache for `level` keeping at most 256 part meshes and 4,096 interned records.
    ///
    /// Range: any level. Cost: the level's fingerprint. Deterministic.
    public convenience init(level: PhaseGardenLevel) {
        self.init(level: level, partCap: Self.partCapacity)
    }

    /// An empty cache keeping at most `partCap` part meshes (the eviction seam).
    ///
    /// Range: `partCap` below 1 counts as 1. Cost: the level's fingerprint. Deterministic.
    convenience init(level: PhaseGardenLevel, partCap: Int) {
        self.init(level: level, partCap: partCap, internCap: Self.internCapacity)
    }

    /// An empty cache keeping at most `partCap` part meshes and `internCap` interned records (the reset seam).
    ///
    /// Range: `partCap` below 1 counts as 1; `internCap` is clamped to 1 … 4,096. Cost: the level's fingerprint.
    /// Deterministic.
    init(level: PhaseGardenLevel, partCap: Int, internCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: max(partCap, 1))
        self.internCap = min(max(internCap, 1), Self.internCapacity)
        self.levelBuilds = 0
    }

    /// The scene at `gusts`, `tick` and `tier`, reusing cached meshes; equal to `compile`. Fail-closed order: tier,
    /// tick, board reasons, budget lookup, records, parts per row, batch plan; a throw leaves no partial snapshot and
    /// a refused input builds nothing.
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … horizon, `gusts` a board of the level. Cost: one readout, one judgement, one
    /// readout hash, the parts not cached, the cursor and the verdict. Deterministic.
    /// - Throws: `.tier`, `.tick`, `.gusts(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public func snapshot(gusts: GustLoop, tick: Int, tier: Int) throws(PhaseGardenSceneError) -> BloomSceneSnapshot {
        try PhaseGardenSceneCompiler.validate(level, gusts: gusts, tick: tick, tier: tier)
        let budget: FamilyBudget
        do {
            budget = try FamilyBudget.round3(PhaseGardenSceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3 (research D13).
            throw .tier(tier)
        }
        return try planned(gusts: gusts, tick: tick, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam). As the public overload.
    /// - Throws: `.tier`, `.tick`, `.gusts(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    func snapshot(gusts: GustLoop, tick: Int, tier: Int,
                  budget: FamilyBudget) throws(PhaseGardenSceneError) -> BloomSceneSnapshot {
        try PhaseGardenSceneCompiler.validate(level, gusts: gusts, tick: tick, tier: tier)
        return try planned(gusts: gusts, tick: tick, tier: tier, budget: budget)
    }

    /// The snapshot of validated inputs: the records (one readout), the parts row by row from `tier` until one fits
    /// `budget` (`SceneRowPlan.firstFitting`) and the bounds of `MeshBounds.sphere(enclosing:)`. Cost: as `snapshot`.
    /// Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a part or a plan error (`.mesh(part: "scene", …)`);
    ///   `.budget(tier:vertices:)` past row 3 with row 3's vertices.
    private func planned(gusts: GustLoop, tick: Int, tier: Int,
                         budget: FamilyBudget) throws(PhaseGardenSceneError) -> BloomSceneSnapshot {
        let found: BloomSceneRecords = PhaseGardenSceneCompiler.records(level, gusts: gusts, tick: tick)
        let fitted: (row: Int, parts: [BloomScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: BloomSceneDetail.table.count, budget: budget, as: PhaseGardenSceneError.self,
            mesh: { (part: BloomScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(PhaseGardenSceneError) -> [BloomScenePart] in
            try rowParts(row: row, gusts: gusts, tick: tick, records: found)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return BloomSceneSnapshot(fingerprint: fingerprint, gusts: gusts, tick: tick, tier: tier,
                                  detailTier: fitted.row, parts: fitted.parts, trails: found.trails,
                                  flowers: found.flowers, verdict: found.verdict?.text, readout: found.readout,
                                  judgement: found.judgement, vertexCount: fitted.plan.vertexCount,
                                  drawCalls: fitted.plan.drawCalls, boundsCentre: sphere.centre,
                                  boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in scene order: ground, loop, pollen (with links), flowers, trails, cursor and the
    /// verdict (when synced or wilted), with their records texts. Cost: the parts not cached, the cursor and the
    /// verdict. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a builder.
    private func rowParts(row: Int, gusts: GustLoop, tick: Int,
                          records: BloomSceneRecords) throws(PhaseGardenSceneError) -> [BloomScenePart] {
        typealias Compiler = PhaseGardenSceneCompiler
        let detail: BloomSceneDetail = BloomSceneDetail.table[row]
        let fixed: BloomLevelMeshes = try levelEntry(detail)
        let level: PhaseGardenLevel = self.level
        let count: Int = level.flowerCount
        var parts: [BloomScenePart] = []
        func append(_ kind: BloomPartKind, _ index: Int, _ mesh: Mesh, _ text: String) {
            parts.append(BloomScenePart(kind: kind, index: index, mesh: mesh, records: text,
                                        role: Compiler.role(kind)))
        }
        append(.ground, 0, fixed.ground, Compiler.groundText(level))
        let loopText: String = Compiler.loopText(level, gusts: gusts)
        let loop: Mesh = try cached(row: row, kind: .loop, index: 0, records: loopText) {
            () throws(MeshError) -> Mesh in
            try Compiler.loopMesh(values: gusts.values, locked: level.locked, detail: detail)
        }
        append(.loop, 0, loop, loopText)
        if let pollen = fixed.pollen { append(.pollen, 0, pollen, Compiler.pollenText(level)) }
        for record in records.flowers {
            let mesh: Mesh = try cached(row: row, kind: .flower, index: record.flower, records: record.text) {
                () throws(MeshError) -> Mesh in
                try Compiler.flowerMesh(record, of: count, period: level.periods[record.flower], detail: detail)
            }
            append(.flower, record.flower, mesh, record.text)
        }
        for record in records.trails {
            let text: String = record.text
            let mesh: Mesh = try cached(row: row, kind: .trail, index: record.flower, records: text) {
                () throws(MeshError) -> Mesh in
                try Compiler.trailMesh(record, of: count, detail: detail)
            }
            append(.trail, record.flower, mesh, text)
        }
        let cursor: Mesh = try Compiler.closedMesh(.cursor, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.cursorMesh(tick: tick, loop: level.loop, detail: detail)
        }
        append(.cursor, 0, cursor, CurriculumText.joined([tick, tick % level.loop]))
        if let verdict = records.verdict {
            let mesh: Mesh = try Compiler.closedMesh(.verdict, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.verdictMesh(verdict, of: count, detail: detail)
            }
            append(.verdict, 0, mesh, verdict.text)
        }
        return parts
    }

    /// The cached or new loop, flower or trail part of `index` on row `row` with `records`, under the key of the type
    /// comment. A thrown build is not stored. Cost: O(records) on a hit, else the build. Deterministic.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)`.
    private func cached(row: Int, kind: BloomPartKind, index: Int, records: String,
                        _ make: () throws(MeshError) -> Mesh) throws(PhaseGardenSceneError) -> Mesh {
        let kindCode: Int = kind == .loop ? 0 : (kind == .flower ? 1 : 2)
        let id: Int = recordID("\(kind.rawValue) \(index) " + records)
        let key: UInt64 = UInt64(((row * 3 + kindCode) * 4 + index) * Self.internCapacity + id)
        do {
            return try partMeshes.mesh(for: key) { () throws -> Mesh in
                try PhaseGardenSceneCompiler.closedMesh(kind, index: index, make)
            }
        } catch {
            // `MeshCache` rethrows untyped; the build throws only the scene's own `.mesh(part:reason:)`.
            if let scene = error as? PhaseGardenSceneError { throw scene }
            throw .mesh(part: "\(kind.rawValue) \(index)", reason: "\(error)")
        }
    }

    /// The id of `text`: its stored id, else the next one in first-seen order. A full table is cleared together with
    /// the part cache first, so no mesh outlives the id it is stored under. Cost: O(text). Deterministic.
    private func recordID(_ text: String) -> Int {
        if let id = recordIDs[text] { return id }
        if recordIDs.count >= internCap {
            recordIDs.removeAll(keepingCapacity: true)
            partMeshes.removeAll()
        }
        let id: Int = recordIDs.count
        recordIDs[text] = id
        return id
    }

    /// The cached or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use. Cost:
    /// O(1) after the first use, else the bed and the pollen. Deterministic.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    private func levelEntry(_ detail: BloomSceneDetail) throws(PhaseGardenSceneError) -> BloomLevelMeshes {
        typealias Compiler = PhaseGardenSceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let level: PhaseGardenLevel = self.level
        let ground: Mesh = try Compiler.closedMesh(.ground, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.bedMesh(horizon: level.horizon)
        }
        var pollen: Mesh?
        if level.linkCount > 0 {
            pollen = try Compiler.closedMesh(.pollen, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.pollenMesh(links: Compiler.links(level), of: level.flowerCount, detail: detail)
            }
        }
        let entry: BloomLevelMeshes = BloomLevelMeshes(ground: ground, pollen: pollen)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
