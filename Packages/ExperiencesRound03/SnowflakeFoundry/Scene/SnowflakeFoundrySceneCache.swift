// SnowflakeFoundrySceneCache — feature R03-G24-04 T-R03G2404-023, 028, 029 (FR-R03G2404-008, 009, 010, 011, 012;
// contract specs/r03-g24-04-procedural-geometry-scene-compiler/contracts/scene.md §2, §4, §5). The per-level cache of
// Snowflake Foundry's scene compiler and the one path every snapshot takes: checks, budget, facts (one readout), parts
// row by row (`SceneRowPlan.firstFitting`), bounds. The dial, clock, arms and ice parts live in one shared `MeshCache`
// under a packed key that holds everything their mesh depends on, so there is no intern table and nothing to reset.
import SnowflakeFoundryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The level-only meshes of one detail row.
///
/// Range: those of a checked level. Cost: its meshes. Deterministic.
struct SnowflakeFoundryLevelMeshes: Sendable, Equatable {
    /// The mould part's mesh.
    let mould: Mesh
    /// The rim part's mesh.
    let rim: Mesh
    /// The studs part's mesh; nil when the target fills the mould.
    let studs: Mesh?
    /// The number of studs (the studs part's record).
    let studCount: Int
    /// The target part's mesh.
    let target: Mesh
    /// The seeds part's mesh.
    let seeds: Mesh
    /// The console part's mesh.
    let console: Mesh
}

/// The scene cache of one level: the level-only meshes per detail row and one `MeshCache` of 256 dial, clock, arms and
/// ice parts keyed `((row · 4 + kind) · 8 + index) · 8,192 + code` (kind 0 dial with its value, 1 clock with the tick,
/// 2 arms and 3 ice with rule number · 9 + tick). Places, locks and the tick count are the level's, so the key is
/// exact. The verdict and the records are built per snapshot.
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache and never shares it.
/// Range: one level. Cost: a snapshot builds only the parts it does not hold. Deterministic: a snapshot equals
/// `SnowflakeFoundrySceneCompiler.compile` of the same input, whatever was compiled or evicted before.
public final class SnowflakeFoundrySceneCache {
    /// The entry cap of the part cache: 256 (a full replay of a curriculum witness on one row needs at most 132).
    static let partCapacity: Int = 256
    /// The cached kinds per row of the key layout: 4.
    static let kindSpan: Int = 4
    /// The indices per (row, kind) of the key layout: 8 (dials 0 … 5).
    static let indexSpan: Int = 8
    /// The codes per (row, kind, index) of the key layout: 8,192 (at most 6,560 is used).
    static let codeSpan: Int = 8_192
    /// The ticks per rule number of an arms or ice code: 9 (0 … 8).
    static let tickSpan: Int = SnowflakeFoundryLevel.maxTicks + 1

    /// The level the cache serves.
    let level: SnowflakeFoundryLevel
    /// The level's places, computed once.
    let layout: SnowflakeFoundrySceneLayout
    /// The level's fingerprint, read once.
    let fingerprint: String
    /// The dial, clock, arms and ice part meshes (least recently used evicted first past the caps).
    let partMeshes: MeshCache
    /// The level-only meshes per detail row (at most 4 entries; read by key only, never iterated).
    private var levelMeshes: [Int: SnowflakeFoundryLevelMeshes] = [:]

    /// How many times the level-only meshes of a row were built: at most once per row. Range: 0 … 4. Cost: O(1).
    /// Deterministic.
    public private(set) var levelBuilds: Int
    /// How many dial, clock, arms and ice parts were built: the part cache's misses. Range: ≥ 0. Cost: O(1).
    /// Deterministic.
    public var partBuilds: Int { partMeshes.misses }

    /// An empty cache for `level` keeping at most 256 part meshes and the shared default of 32 MiB.
    ///
    /// Range: any level. Cost: the level's fingerprint. Deterministic.
    public convenience init(level: SnowflakeFoundryLevel) {
        self.init(level: level, partCap: Self.partCapacity)
    }

    /// An empty cache keeping at most `partCap` part meshes (the eviction seam).
    ///
    /// Range: `partCap` below 1 counts as 1. Cost: the level's fingerprint. Deterministic.
    init(level: SnowflakeFoundryLevel, partCap: Int) {
        self.level = level
        self.layout = SnowflakeFoundrySceneLayout(level: level)
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: max(partCap, 1))
        self.levelBuilds = 0
    }

    /// The scene at `rule`, `tick` and `tier`, reusing cached meshes; equal to `compile`. Fail-closed order: tier,
    /// tick, board reasons, budget lookup, facts, parts per row, batch plan; a throw leaves no partial snapshot and an
    /// input refused by the checks builds nothing.
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … the level's ticks, `rule` a board of the level. Cost: one readout, one
    /// judgement, one readout hash, the parts not cached and the verdict. Deterministic.
    /// - Throws: `.tier`, `.tick`, `.rule(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public func snapshot(rule: SnowflakeFoundryRule, tick: Int, tier: Int)
        throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot {
        try SnowflakeFoundrySceneCompiler.validate(level, rule: rule, tick: tick, tier: tier)
        let budget: FamilyBudget
        do {
            budget = try FamilyBudget.round3(SnowflakeFoundrySceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3.
            throw .tier(tier)
        }
        return try planned(rule: rule, tick: tick, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam).
    ///
    /// Range, cost and determinism: as the public overload; any `budget`.
    /// - Throws: `.tier`, `.tick`, `.rule(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    func snapshot(rule: SnowflakeFoundryRule, tick: Int, tier: Int, budget: FamilyBudget)
        throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot {
        try SnowflakeFoundrySceneCompiler.validate(level, rule: rule, tick: tick, tier: tier)
        return try planned(rule: rule, tick: tick, tier: tier, budget: budget)
    }

    /// The snapshot of validated inputs: the facts (one readout), the parts row by row from `tier` until one fits
    /// `budget` (`SceneRowPlan.firstFitting`) and the bounds of `MeshBounds.sphere(enclosing:)`.
    ///
    /// Range: validated inputs. Cost: as `snapshot`. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a part or a plan error (`.mesh(part: "scene", …)`);
    ///   `.budget(tier:vertices:)` past row 3 with row 3's vertices.
    private func planned(rule: SnowflakeFoundryRule, tick: Int, tier: Int, budget: FamilyBudget)
        throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot {
        let facts: SnowflakeFoundrySceneFacts = SnowflakeFoundrySceneCompiler.facts(level, rule: rule, tick: tick)
        let fitted: (row: Int, parts: [SnowflakeFoundryScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: SnowflakeFoundrySceneDetail.table.count, budget: budget,
            as: SnowflakeFoundrySceneError.self, mesh: { (part: SnowflakeFoundryScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(SnowflakeFoundrySceneError) -> [SnowflakeFoundryScenePart] in
            try rowParts(row: row, facts: facts)
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(fitted.parts.count)
        for part in fitted.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        return SnowflakeFoundrySceneSnapshot(fingerprint: fingerprint, rule: rule, tick: tick, tier: tier,
                                             detailTier: fitted.row, parts: fitted.parts, ice: facts.ice,
                                             verdict: facts.verdict?.canonicalText, readout: facts.readoutHash,
                                             judgement: facts.judgement, vertexCount: fitted.plan.vertexCount,
                                             drawCalls: fitted.plan.drawCalls, boundsCentre: sphere.centre,
                                             boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in scene order with its records text. No studs part stands when the target fills the
    /// mould, no arms part when no two ice cells touch, and no verdict part before the last tick.
    ///
    /// Range: `row` 0 … 3, `facts` of this cache's level. Cost: the parts not cached and the verdict. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a builder.
    func rowParts(row: Int, facts: SnowflakeFoundrySceneFacts)
        throws(SnowflakeFoundrySceneError) -> [SnowflakeFoundryScenePart] {
        typealias Compiler = SnowflakeFoundrySceneCompiler
        let detail: SnowflakeFoundrySceneDetail = SnowflakeFoundrySceneDetail.table[row]
        let layout: SnowflakeFoundrySceneLayout = self.layout
        let tick: Int = facts.tick
        let ticks: Int = level.ticks
        let fixed: SnowflakeFoundryLevelMeshes = try levelEntry(detail, readout: facts.readout)
        var parts: [SnowflakeFoundryScenePart] = []
        func append(_ kind: SnowflakeFoundryScenePartKind, _ index: Int, _ mesh: Mesh, _ text: String) {
            parts.append(SnowflakeFoundryScenePart(kind: kind, index: index, mesh: mesh, records: text,
                                                   role: Compiler.role(kind)))
        }
        append(.mould, 0, fixed.mould, CurriculumText.joined(level.mould))
        append(.rim, 0, fixed.rim, CurriculumText.joined(SnowflakeFoundrySceneLayout.facetSteps(level.mould)))
        if let studs = fixed.studs { append(.studs, 0, studs, String(fixed.studCount)) }
        append(.target, 0, fixed.target, Compiler.cellsText(facts.readout.target))
        append(.seeds, 0, fixed.seeds, Compiler.cellsText(level.seeds))
        append(.console, 0, fixed.console, String(SnowflakeFoundryLevel.dialCount))
        for (index, value) in facts.rule.dials.enumerated() {
            let locked: Bool = level.locked.contains(index)
            let mesh: Mesh = try cached(row: row, kind: .dial, index: index, code: value) {
                () throws(MeshError) -> Mesh in
                try Compiler.dialMesh(layout, index: index, value: value, locked: locked, detail: detail)
            }
            append(.dial, index, mesh, Compiler.dialText(value: value, locked: locked))
        }
        let clock: Mesh = try cached(row: row, kind: .clock, index: 0, code: tick) { () throws(MeshError) -> Mesh in
            try Compiler.clockMesh(layout, tick: tick, ticks: ticks)
        }
        append(.clock, 0, clock, "\(tick)/\(ticks)")
        let frameCode: Int = Compiler.ruleNumber(facts.rule) * Self.tickSpan + tick
        if !facts.arms.isEmpty {
            let arms: Mesh = try cached(row: row, kind: .arms, index: 0, code: frameCode) {
                () throws(MeshError) -> Mesh in
                try Compiler.armsMesh(layout, arms: facts.arms, detail: detail)
            }
            append(.arms, 0, arms, Compiler.armsText(facts.arms))
        }
        let ice: Mesh = try cached(row: row, kind: .ice, index: 0, code: frameCode) { () throws(MeshError) -> Mesh in
            try Compiler.iceMesh(layout, ice: facts.ice, detail: detail)
        }
        append(.ice, 0, ice, Compiler.iceText(facts.ice))
        if let judgement = facts.verdict {
            let verdict: Mesh = try Compiler.closedMesh(.verdict, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.verdictMesh(layout, judgement: judgement, detail: detail)
            }
            append(.verdict, 0, verdict, judgement.canonicalText)
        }
        return parts
    }

    /// The packed key ((row · 4 + kind) · 8 + index) · 8,192 + code with kind 0 dial, 1 clock, 2 arms, 3 ice.
    ///
    /// Range: row 0 … 3, index 0 … 7, code 0 … 8,191, and one of the four kinds (any other counts as ice; it is never
    /// cached). Cost: O(1). Deterministic and one-to-one.
    static func partKey(row: Int, kind: SnowflakeFoundryScenePartKind, index: Int, code: Int) -> UInt64 {
        let kindCode: Int
        switch kind {
        case .dial: kindCode = 0
        case .clock: kindCode = 1
        case .arms: kindCode = 2
        default: kindCode = 3
        }
        return UInt64(((row * kindSpan + kindCode) * indexSpan + index) * codeSpan + code)
    }

    /// The cached or new dial, clock, arms or ice part under its packed key. A thrown build is not stored.
    ///
    /// Range: as `partKey`. Cost: O(1) on a hit, else the build and its validation. Deterministic.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)`.
    private func cached(row: Int, kind: SnowflakeFoundryScenePartKind, index: Int, code: Int,
                        _ make: () throws(MeshError) -> Mesh) throws(SnowflakeFoundrySceneError) -> Mesh {
        let key: UInt64 = Self.partKey(row: row, kind: kind, index: index, code: code)
        do {
            return try partMeshes.mesh(for: key) { () throws -> Mesh in
                try SnowflakeFoundrySceneCompiler.closedMesh(kind, index: index, make)
            }
        } catch {
            // `MeshCache` rethrows untyped; the build throws only the scene's own `.mesh(part:reason:)`.
            if let scene = error as? SnowflakeFoundrySceneError { throw scene }
            throw .mesh(part: "\(kind.rawValue) \(index)", reason: "\(error)")
        }
    }

    /// The cached or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use.
    ///
    /// Range: a `readout` of this cache's level (its cells and target are read). Cost: O(1) after the first use, else
    /// at most six parts. Deterministic.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    private func levelEntry(_ detail: SnowflakeFoundrySceneDetail, readout: SnowflakeFoundryReadout)
        throws(SnowflakeFoundrySceneError) -> SnowflakeFoundryLevelMeshes {
        typealias Compiler = SnowflakeFoundrySceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let layout: SnowflakeFoundrySceneLayout = self.layout
        let seeds: [SnowflakeFoundryCell] = level.seeds
        let empty: [SnowflakeFoundryCell] = Compiler.studCells(readout.cells, target: readout.target)
        let mouldMesh: Mesh = try Compiler.closedMesh(.mould, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.mouldMesh(layout)
        }
        let rimMesh: Mesh = try Compiler.closedMesh(.rim, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.rimMesh(layout, detail: detail)
        }
        var studsMesh: Mesh?
        if !empty.isEmpty {
            studsMesh = try Compiler.closedMesh(.studs, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.studsMesh(layout, cells: empty)
            }
        }
        let targetMesh: Mesh = try Compiler.closedMesh(.target, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.targetMesh(layout, cells: readout.target)
        }
        let seedsMesh: Mesh = try Compiler.closedMesh(.seeds, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.seedsMesh(layout, cells: seeds)
        }
        let consoleMesh: Mesh = try Compiler.closedMesh(.console, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.consoleMesh(layout)
        }
        let entry: SnowflakeFoundryLevelMeshes = SnowflakeFoundryLevelMeshes(
            mould: mouldMesh, rim: rimMesh, studs: studsMesh, studCount: empty.count, target: targetMesh,
            seeds: seedsMesh, console: consoleMesh)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
