// FountainPartCodes — feature R03-G07-05 T-R03G0705-013, 015 (agent C) (FR-R03G0705-002, 004, 005, 006; data-model.md
// §FountainPartCodes, §FountainStateUniforms; research D3, D4, D10; spec clarifications 1, 2; plan §Analysis
// amendments A3; contract specs/r03-g07-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look
// portrays of the basin: the height ramp of the sheet's lit copy, the part code of every crowns, lids, emitter and pump
// vertex, and the state uniforms (crowns passed, slabs touched, the fountain rising, the pump use, per slot its modes
// and level sign). Pure CPU truth from `BesselFountainBasin` and the R03-G07-04 layout; drawing never feeds back into
// the rules.
//
// Height ramp (research D10, clarification 2): the sheet's lit copy is `MeshHeightRamp.ramped(sheet, axis: (0, 1, 0),
// plane: 0, scale: Y)` with Y = ``FountainPartCodes/reach(level:)`` = 1,024 · P · 2⁻¹² world units, the most any
// setting of the level can raise a ring (|h| ≤ `DrumModes.scale` · Σ |level| ≤ 1,024 · P); uv.x = t = (clamp(y ÷ Y,
// −1, 1) + 1) ÷ 2, uv.y, positions, normals and indices kept.
//
// Part codes (research D3, clarification 1) follow from the R03-G07-04 merge order and exact vertex counts, never from
// positions, through the shared `VertexCode` (a coded copy writes uv.x = code ÷ scale and keeps positions, normals,
// indices and uv.y). Each run length is the vertex count of one piece built with the compiler's own shared call and
// detail row:
// - crowns (scale 32): code c + 1 for crown c in level order, the count of its `Mesh.band` (a solid column on ring 0,
//   a sleeve elsewhere; the two have different counts);
// - lids (scale 16): code s + 1 for slab s of `BesselFountainSceneCompiler.lidSlabs` in order, the count of its band
//   (a column when the slab's first ring is 0);
// - emitter i (scale 16): code 0 for the stand (`BesselFountainSceneCompiler.standMesh`), 1 … m for the m mode-bead
//   spheres, m + 1 … m + |ℓ| for the level beads (spheres for ℓ > 0, discs for ℓ < 0), the slot's term from the
//   setting;
// - pump (scale 16): code j + 1 for tile j, the count of its bevelled box (tall for the first Σ |level| tiles, low
//   for the rest);
// - basin (the rim): no copy (nil, drawn as compiled); fountain: the ramped copy above.
// A total that differs from the mesh's vertex count, a slot outside the level or the setting, a refused mesh builder
// or any `VertexCodeError` is `FountainLookError.codes(part: "<kind> <index>")`; ``FountainPartCodes/codedParts(_:
// level:)`` then keeps that part with uv.x 0 on every vertex (`VertexCode.uncoded`) and names it in its reason.
//
// State uniforms (research D4): from `BesselFountainBasin.judge` only: per crown its passed flag (17 slots), per slab
// whether a lid it covers is touched (8 slots; a `.lidContact(lid:ring:)` marks the slab of the same ceiling whose
// ring span contains the lid; repeated rings of one lid set the flag once, amendment A3), the rising flag, the pump in
// use and per slot the term's mode count and level sign. Nothing here reads time, randomness, GPU state or UIKit.
import BesselFountainCore
import VisualCoreMath
import VisualCoreScenes

/// The height ramp of the sheet and the part codes of crowns, lids, emitter and pump meshes (see the file header for
/// the rules).
///
/// Range: parts of a snapshot compiled from the level. Cost: O(vertices) per part plus one reference piece per run.
/// Deterministic.
public enum FountainPartCodes {
    /// The code scale of the crowns part: 32 (codes 0 … 17; a power of two, so code ÷ 32 is exact in float).
    public static let crownScale: Int = 32
    /// The code scale of the lids, emitter and pump parts: 16 (codes 0 … 12 at most; exact in float).
    public static let pieceScale: Int = 16
    /// The ramp axis of the sheet: world up (0, 1, 0).
    static let rampAxis: Vec3 = Vec3(0, 1, 0)

    /// The level's reach Y: the world height of 1,024 · P height units (`DrumModes.scale` times the pump), the most
    /// any setting of the level can raise or lower a ring; the scale of the sheet's height ramp.
    ///
    /// Range: a checked level (P 1 … 12 gives 0.25 … 3.0 world units). Cost: O(1). Deterministic: exact (a product of
    /// integers times 2⁻¹²).
    public static func reach(level: BesselFountainLevel) -> Double {
        BesselFountainSceneCompiler.worldHeight(DrumModes.scale * level.pump)
    }

    /// The basin's outer radius of `level` (the rim's outer edge, `ringRadius(R) + rimOuter`): the ripple position is
    /// a sheet point's radius divided by it (FR-R03G0705-003, research D6).
    ///
    /// Range: a checked level, > 0. Cost: O(1). Deterministic.
    public static func basinRadius(level: BesselFountainLevel) -> Double {
        BesselFountainSceneCompiler.ringRadius(level.rings) + BesselFountainSceneCompiler.rimOuter
    }

    /// The sheet's lit copy: `MeshHeightRamp.ramped(sheet, axis: (0, 1, 0), plane: 0, scale: reach(level:))`, uv.x
    /// the height ramp t of each vertex, everything else kept.
    ///
    /// Range: any mesh; t in 0 … 1 (0.5 for a non-finite height). Cost: O(vertices). Deterministic.
    public static func rampedSheet(_ sheet: Mesh, level: BesselFountainLevel) -> Mesh {
        MeshHeightRamp.ramped(sheet, axis: rampAxis, plane: 0, scale: reach(level: level))
    }

    /// The height ramp t of world height `height` on `level`'s sheet: `MeshHeightRamp.ramp(height, plane: 0, scale:
    /// reach(level:))`, equal to uv.x of a sheet vertex at that height.
    ///
    /// Range: any height; t in 0 … 1. Cost: O(1). Deterministic.
    public static func ramp(height: Double, level: BesselFountainLevel) -> Double {
        MeshHeightRamp.ramp(height, plane: 0, scale: reach(level: level))
    }

    // MARK: Runs

    /// The runs of the crowns part at `detail`: per crown c in level order (crown c + 1), the vertex count of its
    /// band built with the compiler's own call (`Mesh.band` of `crownsMesh`).
    ///
    /// - Throws: `.codes(part: "crowns 0")` for a refused band.
    /// - Complexity: O(crowns · revolution segments). Deterministic.
    public static func crownRuns(level: BesselFountainLevel,
                                 detail: FountainSceneDetail) throws(FountainLookError) -> [VertexCodeRun] {
        let name: String = "\(FountainPartKind.crowns.rawValue) 0"
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(level.crowns.count)
        for (index, crown) in level.crowns.enumerated() {
            let count: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try BesselFountainSceneCompiler.crownSleeve(crown, detail: detail)
            }
            runs.append(VertexCodeRun(count: count, code: index + 1))
        }
        return runs
    }

    /// The runs of the lids part at `detail`: per slab s of `BesselFountainSceneCompiler.lidSlabs` in order (code
    /// s + 1), the vertex count of its band built with the compiler's own call (`Mesh.band` of `lidsMesh`).
    ///
    /// - Throws: `.codes(part: "lids 0")` for a refused band.
    /// - Complexity: O(slabs · revolution segments). Deterministic.
    public static func slabRuns(level: BesselFountainLevel,
                                detail: FountainSceneDetail) throws(FountainLookError) -> [VertexCodeRun] {
        let name: String = "\(FountainPartKind.lids.rawValue) 0"
        let slabs: [FountainLid] = BesselFountainSceneCompiler.lidSlabs(level.lids)
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(slabs.count)
        for (index, slab) in slabs.enumerated() {
            let count: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try BesselFountainSceneCompiler.slabBand(slab, detail: detail)
            }
            runs.append(VertexCodeRun(count: count, code: index + 1))
        }
        return runs
    }

    /// The runs of emitter `slot` showing `term` at `detail`: the stand (code 0; `standMesh`), the m = term.mode
    /// mode-bead spheres (codes 1 … m) and the |ℓ| level beads (codes m + 1 … m + |ℓ|; spheres for ℓ > 0, discs for
    /// ℓ < 0), each count from one piece built with the compiler's own call.
    ///
    /// - Parameters:
    ///   - level: The checked level.
    ///   - slot: The slot, 0 ..< N.
    ///   - term: The term the emitter shows (mode 1 … 5, level −L … L for a board).
    ///   - detail: The snapshot's detail row.
    /// - Throws: `.codes(part: "emitter <slot>")` for a slot outside the level, more codes than the scale holds or a
    ///   refused piece.
    /// - Complexity: O(revolution segments + bevel segments² + sphere segments²). Deterministic.
    public static func emitterRuns(level: BesselFountainLevel, slot: Int, term: DrumTerm,
                                   detail: FountainSceneDetail) throws(FountainLookError) -> [VertexCodeRun] {
        let name: String = "\(FountainPartKind.emitter.rawValue) \(slot)"
        guard slot >= 0, slot < level.slots.count else { throw .codes(part: name) }
        let modes: Int = max(term.mode, 0)
        let levelBeads: Int = abs(term.level)
        guard 1 + modes + levelBeads <= pieceScale else { throw .codes(part: name) }
        let stand: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try BesselFountainSceneCompiler.standMesh(level, slot: slot, detail: detail)
        }
        var runs: [VertexCodeRun] = [VertexCodeRun(count: stand, code: 0)]
        runs.reserveCapacity(1 + modes + levelBeads)
        if modes > 0 || term.level > 0 {
            let sphere: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try BesselFountainSceneCompiler.bead(centre: Vec3(0, 0, 0), positive: true, detail: detail)
            }
            for bead in 0..<modes {
                runs.append(VertexCodeRun(count: sphere, code: bead + 1))
            }
            if term.level > 0 {
                for bead in 0..<levelBeads {
                    runs.append(VertexCodeRun(count: sphere, code: modes + bead + 1))
                }
            }
        }
        if term.level < 0 {
            let disc: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try BesselFountainSceneCompiler.bead(centre: Vec3(0, 0, 0), positive: false, detail: detail)
            }
            for bead in 0..<levelBeads {
                runs.append(VertexCodeRun(count: disc, code: modes + bead + 1))
            }
        }
        return runs
    }

    /// The runs of the pump part of `level` with `used` tiles used at `detail`: per tile j (code j + 1) the vertex
    /// count of its bevelled box built with the compiler's own call (`pumpMesh`), tall for j < `used`, else low.
    ///
    /// - Throws: `.codes(part: "pump 0")` for more tiles than the scale holds or a refused box.
    /// - Complexity: O(bevel segments²) for the two reference tiles plus O(P). Deterministic.
    public static func pumpRuns(level: BesselFountainLevel, used: Int,
                                detail: FountainSceneDetail) throws(FountainLookError) -> [VertexCodeRun] {
        let name: String = "\(FountainPartKind.pump.rawValue) 0"
        let pump: Int = max(level.pump, 0)
        guard pump < pieceScale else { throw .codes(part: name) }
        var counts: [Double: Int] = [:]
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(pump)
        for tile in 0..<pump {
            let height: Double = tile < used
                ? BesselFountainSceneCompiler.usedTileHeight : BesselFountainSceneCompiler.unusedTileHeight
            let count: Int
            if let known = counts[height] {
                count = known
            } else {
                count = try vertices(name) { () throws(MeshError) -> Mesh in
                    try BesselFountainSceneCompiler.pumpTile(height: height, detail: detail)
                }
                counts[height] = count
            }
            runs.append(VertexCodeRun(count: count, code: tile + 1))
        }
        return runs
    }

    // MARK: Coded parts

    /// The drawable copy of `part` (see the file header): the sheet ramped, the crowns coded by crown (scale 32), the
    /// lids by slab, an emitter by stand and bead and the pump by tile (scale 16); nil for the basin (drawn from its
    /// own mesh).
    ///
    /// - Parameters:
    ///   - part: A part of a snapshot compiled from `level` at `setting`.
    ///   - level: The checked level.
    ///   - setting: The snapshot's setting (`FountainSceneSnapshot.setting`); an emitter reads its slot's term, the
    ///     pump the setting's Σ |level|.
    ///   - detail: The snapshot's detail row (`FountainSceneDetail.table[snapshot.detailTier]`).
    /// - Throws: `.codes(part: "<kind> <index>")` for a slot outside the level or the setting, run totals that differ
    ///   from the vertex count, a refused piece or a refused `VertexCode` call.
    /// - Complexity: O(part vertices) plus the reference pieces. Deterministic.
    public static func coded(_ part: FountainScenePart, level: BesselFountainLevel, setting: FountainSetting,
                             detail: FountainSceneDetail) throws(FountainLookError) -> Mesh? {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let runs: [VertexCodeRun]
        let scale: Int
        switch part.kind {
        case .basin:
            return nil
        case .fountain:
            return rampedSheet(part.mesh, level: level)
        case .crowns:
            runs = try crownRuns(level: level, detail: detail)
            scale = crownScale
        case .lids:
            runs = try slabRuns(level: level, detail: detail)
            scale = pieceScale
        case .emitter:
            guard part.index >= 0, part.index < setting.slots.count else { throw .codes(part: name) }
            runs = try emitterRuns(level: level, slot: part.index, term: setting.slots[part.index], detail: detail)
            scale = pieceScale
        case .pump:
            var used: Int = 0
            for term in setting.slots { used += abs(term.level) }
            runs = try pumpRuns(level: level, used: used, detail: detail)
            scale = pieceScale
        }
        do throws(VertexCodeError) {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: name)
        }
    }

    /// Every part of `snapshot` ready to draw: the sheet ramped, crowns, lids, emitters and pump coded
    /// (``coded(_:level:setting:detail:)`` at the snapshot's setting and detail row), the basin unchanged.
    ///
    /// A part that cannot be coded keeps its mesh with uv.x = 0 on every vertex (`VertexCode.uncoded`: crown, slab or
    /// tile code 0, the stand's metal on an emitter) and its "<kind> <index>" is named in `reason` (the names joined
    /// by ", "; nil when every part was coded); every other part is unaffected.
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(Σ part vertices). Deterministic.
    public static func codedParts(_ snapshot: FountainSceneSnapshot,
                                  level: BesselFountainLevel) -> (parts: [FountainScenePart], reason: String?) {
        let row: Int = min(max(snapshot.detailTier, 0), FountainSceneDetail.table.count - 1)
        let detail: FountainSceneDetail = FountainSceneDetail.table[row]
        var parts: [FountainScenePart] = []
        var failures: [String] = []
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let mesh: Mesh
            do throws(FountainLookError) {
                mesh = try coded(part, level: level, setting: snapshot.setting, detail: detail) ?? part.mesh
            } catch {
                mesh = VertexCode.uncoded(part.mesh)
                failures.append("\(part.kind.rawValue) \(part.index)")
            }
            parts.append(FountainScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh))
        }
        return (parts, failures.isEmpty ? nil : failures.joined(separator: ", "))
    }

    /// The slab of `lidSlabs(level.lids)` that covers lid `lid`: the first slab of the same ceiling whose ring span
    /// contains the lid's span (every lid has one, research D4 of R03-G07-04); nil for a lid outside the level.
    ///
    /// Range: any integer. Cost: O(lids³) for the slabs plus O(slabs). Deterministic.
    public static func slab(of lid: Int, level: BesselFountainLevel) -> Int? {
        slab(of: lid, lids: level.lids, slabs: BesselFountainSceneCompiler.lidSlabs(level.lids))
    }

    /// ``slab(of:level:)`` over precomputed `slabs`. Cost: O(slabs). Deterministic.
    static func slab(of lid: Int, lids: [FountainLid], slabs: [FountainLid]) -> Int? {
        guard lid >= 0, lid < lids.count else { return nil }
        let covered: FountainLid = lids[lid]
        for (index, slab) in slabs.enumerated()
        where slab.ceiling == covered.ceiling && slab.first <= covered.first && covered.last <= slab.last {
            return index
        }
        return nil
    }

    // MARK: Helpers

    /// The vertex count of the mesh `make` builds; a `MeshError` becomes `.codes(part: name)`.
    ///
    /// Cost: the build. Deterministic when `make` is.
    static func vertices(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(FountainLookError) -> Int {
        do throws(MeshError) {
            return try make().positions.count
        } catch {
            throw .codes(part: name)
        }
    }
}

/// The state uniforms of a level at a setting (research D4): the core's verdicts only, so a setting change changes
/// these values and no crowns or lids mesh (FR-R03G0705-004).
///
/// Range: `crowns` exactly 17 floats, `lids` exactly 8 floats, each 0 or 1; `modes` and `sign` one entry per slot of
/// the setting. Cost: computed once per setting change, O(slots · R + crowns + lids · R). Deterministic.
public struct FountainStateUniforms: Sendable, Equatable {
    /// The number of crown flags (`float u_crowns[17]`): 17, the most crowns of a level (R + 1 at R = 16).
    public static let crownSlots: Int = 17
    /// The number of slab flags (`float u_lids[8]`): 8, the most lids (so slabs) of a level.
    public static let lidSlots: Int = 8

    /// Per crown in level order, 1 when `judge(level, setting:).crowns[c].passed`, else 0; 0 beyond the crowns;
    /// exactly 17 entries.
    public let crowns: [Float]
    /// Per slab of `lidSlabs` in order, 1 when a lid it covers appears in `judge(level, setting:).lidContacts`, else
    /// 0; 0 beyond the slabs; exactly 8 entries.
    public let lids: [Float]
    /// Whether the fountain rises: `judge(level, setting:).rises`.
    public let rises: Bool
    /// The pump in use: `judge(level, setting:).pumpUsed` (Σ |level|).
    public let pumpUsed: Int
    /// Per slot of the setting, the term's mode (its mode-bead count).
    public let modes: [Int]
    /// Per slot of the setting, the sign of the term's level: −1, 0 or 1.
    public let sign: [Int]

    /// The uniforms of `level` at `setting` (see the type's documentation and the file header).
    ///
    /// - Parameters:
    ///   - level: The checked level.
    ///   - setting: The setting drawn (any; an unreadable setting passes no crown, as the judge says).
    /// - Complexity: O(slots · R + crowns + lids³ + contacts · slabs). Deterministic; never traps for a checked level.
    public init(level: BesselFountainLevel, setting: FountainSetting) {
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        var crowns: [Float] = Array(repeating: 0, count: FountainStateUniforms.crownSlots)
        for state in judgement.crowns.prefix(FountainStateUniforms.crownSlots) where state.passed {
            if state.crown >= 0, state.crown < FountainStateUniforms.crownSlots {
                crowns[state.crown] = 1
            }
        }
        var lids: [Float] = Array(repeating: 0, count: FountainStateUniforms.lidSlots)
        let slabs: [FountainLid] = BesselFountainSceneCompiler.lidSlabs(level.lids)
        for contact in judgement.lidContacts {
            guard case .lidContact(let lid, _) = contact,
                  let slab = FountainPartCodes.slab(of: lid, lids: level.lids, slabs: slabs),
                  slab < FountainStateUniforms.lidSlots else { continue }
            lids[slab] = 1
        }
        var modes: [Int] = []
        var sign: [Int] = []
        modes.reserveCapacity(setting.slots.count)
        sign.reserveCapacity(setting.slots.count)
        for term in setting.slots {
            modes.append(term.mode)
            sign.append(term.level.signum())
        }
        self.crowns = crowns
        self.lids = lids
        self.rises = judgement.rises
        self.pumpUsed = judgement.pumpUsed
        self.modes = modes
        self.sign = sign
    }

    /// The factor on the sheet's height glow (`u_glow`'s rising gain): `look.risingGain` when the fountain rises,
    /// else 1.
    ///
    /// Range: 1 … 4 for a checked look. Cost: O(1). Deterministic.
    public func risingFactor(look: FountainLook) -> Double {
        rises ? look.risingGain : 1
    }
}
