// GeodeLocksmithSceneCache — feature R03-G25-04 T-R03G2504-016, 018, 022 (FR-R03G2504-001, 002, 008 … 011; contract
// specs/r03-g25-04-procedural-geometry-scene-compiler/contracts/scene.md §1, §2.5, §5). The per-level cache of Geode
// Locksmith's scene compiler and the one path every snapshot takes: checks, budget, one readout, parts row by row
// (`SceneRowPlan.firstFitting`), the sphere of the geode part. Shell, crystals and cut live in one shared `MeshCache`
// under a packed key that holds everything their mesh depends on, so there is no hash and no intern table.
import GeodeLocksmithCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The level-only meshes of one detail row.
///
/// Range: those of a checked level. Cost: its meshes. Deterministic.
private struct GeodeLocksmithLevelMeshes {
    /// The geode part's mesh.
    let geode: Mesh
    /// The druse part's mesh.
    let druse: Mesh
    /// The seats part's mesh.
    let seats: Mesh
}

/// The scene cache of one level: the level-only meshes per detail row and one `MeshCache` of 256 shell, crystals and
/// cut parts. Which rings are locked is the level's, so it is not in the key; the verdict, the fault and the records
/// are built per snapshot.
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache and never shares it.
/// Range: one level. Cost: a snapshot builds only the parts it does not hold. Deterministic: a snapshot equals
/// `GeodeLocksmithSceneCompiler.compile` of the same inputs, whatever was built before.
public final class GeodeLocksmithSceneCache {
    /// How many rows built their level-only parts: at most once per row. Range: 0 … 4. Cost: O(1). Deterministic.
    public private(set) var levelBuilds: Int = 0
    /// How many shell, crystals and cut parts were built: the part cache's misses. Range: ≥ 0. Cost: O(1).
    /// Deterministic.
    public var partBuilds: Int { partMeshes.misses }

    /// The level the cache serves.
    let level: GeodeLocksmithLevel
    /// The shell, crystals and cut meshes (the least recently used is evicted first past the limits).
    let partMeshes: MeshCache
    /// The level's fingerprint, read once.
    private let fingerprint: String
    /// The level-only meshes per detail row (at most 4 entries; read by key only, never iterated).
    private var levelMeshes: [Int: GeodeLocksmithLevelMeshes] = [:]

    /// An empty cache of `level` with room for 256 keyed parts (a curriculum witness needs at most 84 on four rows)
    /// and the shared default of 32 MiB.
    ///
    /// Range: any level. Cost: the level's fingerprint. Deterministic.
    public convenience init(level: GeodeLocksmithLevel) { self.init(level: level, partCap: 256) }

    /// An empty cache keeping at most `partCap` keyed parts (the eviction seam).
    ///
    /// Range: a `partCap` of 0 or less stores none. Cost: the level's fingerprint. Deterministic.
    init(level: GeodeLocksmithLevel, partCap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: partCap)
    }

    /// The scene at `setting` on `tier`, reusing cached meshes; equal to a fresh compile. A throw leaves no partial
    /// snapshot, and an input refused by the checks builds nothing.
    ///
    /// Range: `tier` 0 … 3, `setting` a board of the level (checked in the order of contract §4). Cost: one readout,
    /// one judgement, one readout hash, the parts not cached, the verdict and the fault. Deterministic.
    /// - Throws: `.tier`, `.setting(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public func snapshot(setting: GeodeLocksmithState,
                         tier: Int) throws(GeodeLocksmithSceneError) -> GeodeLocksmithSceneSnapshot {
        try GeodeLocksmithSceneCompiler.validate(level, setting: setting, tier: tier)
        let budget: FamilyBudget
        do {
            budget = try FamilyBudget.round3(GeodeLocksmithSceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3.
            throw .tier(tier)
        }
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam).
    ///
    /// Range, cost and determinism: as the public overload; any `budget`.
    /// - Throws: as the public overload.
    func snapshot(setting: GeodeLocksmithState, tier: Int,
                  budget: FamilyBudget) throws(GeodeLocksmithSceneError) -> GeodeLocksmithSceneSnapshot {
        try GeodeLocksmithSceneCompiler.validate(level, setting: setting, tier: tier)
        return try planned(setting: setting, tier: tier, budget: budget)
    }

    /// The snapshot of checked inputs: one readout, the parts row by row from `tier` until one fits `budget`, and the
    /// sphere of the geode part alone, so the camera does not move with the board.
    ///
    /// Range: checked inputs. Cost: as `snapshot`. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a part or a plan error (`.mesh(part: "scene", …)`);
    ///   `.budget(tier:vertices:)` past row 3 with row 3's vertices.
    private func planned(setting: GeodeLocksmithState, tier: Int,
                         budget: FamilyBudget) throws(GeodeLocksmithSceneError) -> GeodeLocksmithSceneSnapshot {
        let readout: GeodeLocksmithReadout = GeodeLocksmithGeode.readout(level, setting)
        let fitted: (row: Int, parts: [GeodeLocksmithScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: GeodeLocksmithSceneDetail.table.count, budget: budget,
            as: GeodeLocksmithSceneError.self, mesh: { (part: GeodeLocksmithScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(GeodeLocksmithSceneError) -> [GeodeLocksmithScenePart] in
            try rowParts(row: row, setting: setting, readout: readout)
        }
        var geode: [Mesh] = []
        for part in fitted.parts where part.kind == .geode { geode.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: geode)
        var rings: [GeodeLocksmithSceneRing] = []
        for (index, turn) in setting.turns.enumerated() {
            rings.append(GeodeLocksmithSceneRing(index: index, turn: turn, locked: level.locked.contains(index)))
        }
        return GeodeLocksmithSceneSnapshot(fingerprint: fingerprint, setting: setting, tier: tier,
                                           detailTier: fitted.row, parts: fitted.parts, rings: rings,
                                           cutNormal: setting.cutNormal, cutOffset: setting.cutOffset,
                                           verdict: readout.judgement.canonicalText,
                                           readout: GeodeLocksmithGeode.readoutHash(level, setting),
                                           judgement: GeodeLocksmithGeode.judge(level, setting).canonicalText,
                                           vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                           boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in scene order with its records text; no fault part when solved.
    ///
    /// Range: `row` 0 … 3, a board `setting` and its `readout`. Cost: the parts not cached, the verdict and the fault.
    /// Deterministic.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` from a builder or for a mesh that is not closed.
    func rowParts(row: Int, setting: GeodeLocksmithState,
                  readout: GeodeLocksmithReadout) throws(GeodeLocksmithSceneError) -> [GeodeLocksmithScenePart] {
        typealias Compiler = GeodeLocksmithSceneCompiler
        let detail: GeodeLocksmithSceneDetail = GeodeLocksmithSceneDetail.table[row]
        let level: GeodeLocksmithLevel = self.level
        let judgement: GeodeLocksmithJudgement = readout.judgement
        let fixed: GeodeLocksmithLevelMeshes = try levelEntry(detail)
        var parts: [GeodeLocksmithScenePart] = []
        func append(_ kind: GeodeLocksmithScenePartKind, _ index: Int, _ mesh: Mesh, _ text: String) {
            parts.append(GeodeLocksmithScenePart(kind: kind, index: index, mesh: mesh, records: text,
                                                 role: Compiler.role(kind)))
        }
        append(.geode, 0, fixed.geode, String(level.rings))
        append(.druse, 0, fixed.druse, String(level.rings))
        append(.seats, 0, fixed.seats, Compiler.seatsText(level.target))
        for (ring, turn) in setting.turns.enumerated() {
            let locked: Bool = level.locked.contains(ring)
            let key: UInt64 = Self.partKey(row: row, kind: .shell, ring: ring, turn: turn, mask: 0)
            let mesh: Mesh = try cached(key) { () throws(GeodeLocksmithSceneError) -> Mesh in
                try Self.closed(.shell, ring) { () throws(MeshError) -> Mesh in
                    try Compiler.shellMesh(ring: ring, turn: turn, locked: locked, detail: detail)
                }
            }
            append(.shell, ring, mesh, Compiler.shellText(turn: turn, locked: locked))
        }
        for (ring, turn) in setting.turns.enumerated() {
            let locked: Bool = level.locked.contains(ring)
            let cells: [HexCell] = readout.placed[ring]
            let kept: Int = Compiler.keptBits(cells, key: readout.key)
            let key: UInt64 = Self.partKey(row: row, kind: .crystals, ring: ring, turn: turn, mask: kept)
            let mesh: Mesh = try cached(key) { () throws(GeodeLocksmithSceneError) -> Mesh in
                try Self.finished(.crystals, ring) { () throws(GeodeLocksmithSceneError) -> Mesh in
                    try Compiler.crystalsMesh(cells: cells, kept: kept, turn: turn, locked: locked, detail: detail)
                }
            }
            append(.crystals, ring, mesh, Compiler.crystalsText(cells: cells, kept: kept, locked: locked))
        }
        let normal: Int = setting.cutNormal
        let offset: Int = setting.cutOffset
        let cutKey: UInt64 = Self.partKey(row: 0, kind: .cut, ring: 0, turn: normal, mask: offset + level.rings)
        let cut: Mesh = try cached(cutKey) { () throws(GeodeLocksmithSceneError) -> Mesh in
            try Self.closed(.cut, 0) { () throws(MeshError) -> Mesh in
                try Compiler.cutMesh(rings: level.rings, normal: normal, offset: offset)
            }
        }
        append(.cut, 0, cut, Compiler.cutText(normal: normal, offset: offset))
        let verdict: Mesh = try Self.closed(.verdict, 0) { () throws(MeshError) -> Mesh in
            try Compiler.verdictMesh(judgement)
        }
        append(.verdict, 0, verdict, Compiler.verdictText(judgement))
        var sign: Mesh?
        do {
            sign = try Compiler.faultMesh(judgement)
        } catch {
            throw .mesh(part: "\(GeodeLocksmithScenePartKind.fault.rawValue) 0", reason: error.summary)
        }
        if let sign {
            let fault: Mesh = try Self.closed(.fault, 0) { () throws(MeshError) -> Mesh in sign }
            append(.fault, 0, fault, judgement.canonicalText)
        }
        return parts
    }

    /// The packed key ((((row · 3 + k) · 3 + ring) · 6 + turn) << 18) | mask with k 0 shell, 1 crystals, 2 cut.
    ///
    /// The mask is 0 for a shell, the kept bits for crystals and offset + R for the cut, whose row is always 0. Range:
    /// row 0 … 3, ring 0 … 2, turn 0 … 5, mask 0 ..< 2^18, one of the three kinds (any other counts as cut; it is
    /// never cached). Cost: O(1). Deterministic and one-to-one.
    static func partKey(row: Int, kind: GeodeLocksmithScenePartKind, ring: Int, turn: Int, mask: Int) -> UInt64 {
        let code: Int
        switch kind {
        case .shell: code = 0
        case .crystals: code = 1
        default: code = 2
        }
        return UInt64(((((row * 3 + code) * 3 + ring) * 6 + turn) << 18) | mask)
    }

    // MARK: Building

    /// `SceneMeshBuild.closed` under the part name "<kind> <index>".
    ///
    /// Range: any closure. Cost: the build and one validation. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a build error or an open mesh.
    private static func closed(_ kind: GeodeLocksmithScenePartKind, _ index: Int,
                               _ make: () throws(MeshError) -> Mesh) throws(GeodeLocksmithSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: GeodeLocksmithSceneError.self, make)
    }

    /// `closed` for a builder that throws the scene's own error: the mesh is built first, a `.mesh` error gets the
    /// part's name in place of the solid's, and the finished mesh is validated.
    ///
    /// Range: any closure. Cost: the build and one validation. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)`; another scene error unchanged.
    private static func finished(_ kind: GeodeLocksmithScenePartKind, _ index: Int,
                                 _ make: () throws(GeodeLocksmithSceneError) -> Mesh)
        throws(GeodeLocksmithSceneError) -> Mesh {
        let mesh: Mesh
        do {
            mesh = try make()
        } catch {
            if case .mesh(_, let reason) = error { throw .mesh(part: "\(kind.rawValue) \(index)", reason: reason) }
            throw error
        }
        return try closed(kind, index) { () throws(MeshError) -> Mesh in mesh }
    }

    /// The cached or new part under `key`. A thrown build is not stored.
    ///
    /// Range: a key of `partKey`. Cost: O(1) on a hit, else the build and its validation. Deterministic.
    /// - Throws: what `make` throws.
    private func cached(_ key: UInt64, _ make: () throws(GeodeLocksmithSceneError) -> Mesh)
        throws(GeodeLocksmithSceneError) -> Mesh {
        do {
            return try partMeshes.mesh(for: key) { () throws -> Mesh in try make() }
        } catch {
            // `MeshCache` rethrows untyped; the build throws only the scene's own errors.
            if let scene = error as? GeodeLocksmithSceneError { throw scene }
            throw .mesh(part: "scene", reason: "\(error)")
        }
    }

    /// The cached or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use.
    ///
    /// Range: a row of the table. Cost: O(1) after the first use, else three parts. Deterministic.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    private func levelEntry(_ detail: GeodeLocksmithSceneDetail)
        throws(GeodeLocksmithSceneError) -> GeodeLocksmithLevelMeshes {
        typealias Compiler = GeodeLocksmithSceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let level: GeodeLocksmithLevel = self.level
        let geode: Mesh = try Self.closed(.geode, 0) { () throws(MeshError) -> Mesh in
            try Compiler.geodeMesh(rings: level.rings)
        }
        let druse: Mesh = try Self.finished(.druse, 0) { () throws(GeodeLocksmithSceneError) -> Mesh in
            try Compiler.druseMesh(rings: level.rings, detail: detail)
        }
        let seats: Mesh = try Self.closed(.seats, 0) { () throws(MeshError) -> Mesh in try Compiler.seatsMesh(level) }
        let entry: GeodeLocksmithLevelMeshes = GeodeLocksmithLevelMeshes(geode: geode, druse: druse, seats: seats)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
