// VaultPartCodes — feature R03-G16-05 T-R03G1605-023, 025 (agent B) (FR-R03G1605-004 … 007; data-model.md
// §VaultPartCodes, §VaultStateUniforms; research D1, D2, D4; contract
// specs/r03-g16-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of the vault: the
// part code of every vault, gate, lights and targets vertex and the per-draw state uniforms (rooms, tiles, pointers,
// tubes, targets and the solved flag). Pure CPU truth from the snapshot's records (built from the core by
// R03-G16-04); drawing never feeds back into the rules.
//
// Part codes (research D1, clarification 1) follow from the R03-G16-04 merge order and the shared builders' exact
// vertex counts at the snapshot's detail row, never from positions, through the shared `VertexCode` at scale 16 (a
// coded copy writes uv.x = code ÷ 16 and keeps positions, normals, indices and uv.y). Each run length is the vertex
// count of the piece built with the compiler's own call and constants:
// - vault: code c for chamber c (its hexagonal floor prism, 36 vertices on every row);
// - gate k: code i for tile i of the ring (6 · (2a + 2) vertices, a the row's arc steps), then code 12 for the
//   pointer (a sphere 4s² + 1, or a bevelled cube 6(2b + 2)² − 4 when the gate is pinned);
// - lights: code j for the j-th lit inner chamber's capped tube ((Q + 3)(sides + 1) vertices), each tube then
//   re-marked by `VertexCode.cappedTube(_:start:points: Q + 1, sides:)` so its fans read s = 0 and s = 1;
// - targets: code t for the t-th targeted inner chamber (its beacon prism plus its mark spheres);
// - clashes: not coded (one class; nil).
// A total that differs from the part's vertex count, an index outside the level, a refused builder or any
// `VertexCodeError` is `VaultLookError.codes(part:)` ("vault", "gate <k>", "lights", "targets"), mapped with a plain
// `catch` and never rethrown; `VaultPartCodes.codedParts(_:level:)` then keeps that part with uv.x 0 on every vertex
// (`VertexCode.uncoded`) and names the first failure in its reason.
//
// State uniforms (research D2): from the snapshot's records and judgement, the level's room layout
// (`ColorVaultsSceneCompiler.layout`) and the drawing's palette and variety only. Arrays are padded with zeros to the
// rules maxima (12 rooms, 11 tubes, 11 targets). Nothing here reads time, randomness, GPU state or UIKit.
import ColorVaultsCore
import Foundation
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource

/// The per-vertex part codes of the Color Vaults parts (research D1): `VertexCode` in uv.x at scale 16.
///
/// Range: parts of a snapshot compiled from the level. Cost: O(part vertices) per part plus the reference pieces.
/// Deterministic.
public enum VaultPartCodes {
    /// The code scale: 16 (codes 0 … 12 used; a power of two, so code ÷ 16 is exact in Float).
    public static let scale: Int = 16
    /// The pointer's code in a gate part: 12 (after the 12 tiles 0 … 11).
    public static let pointerCode: Int = 12

    /// The runs of `part` at the snapshot's detail row, in vertex order; nil for the clashes part.
    ///
    /// - Parameters:
    ///   - part: A part of `snapshot`.
    ///   - snapshot: The snapshot compiled from `level` (its `detailTier` names the row; `lights` the lit chambers).
    ///   - level: The checked level.
    /// - Throws: `.codes(part:)` when the runs do not add up to the part's vertex count, the index lies outside the
    ///   level, or a reference piece cannot be built.
    /// - Complexity: O(chambers · reference piece vertices). Deterministic.
    public static func runs(_ part: VaultScenePart, snapshot: VaultSceneSnapshot,
                            level: ColorVaultsLevel) throws(VaultLookError) -> [VertexCodeRun]? {
        let name: String = partName(part)
        let detail: VaultSceneDetail = detailRow(snapshot)
        let rooms: [VaultRoom] = ColorVaultsSceneCompiler.layout(level)
        let runs: [VertexCodeRun]
        switch part.kind {
        case .clashes:
            return nil
        case .vault:
            runs = try vaultRuns(rooms: rooms, name: name)
        case .gate:
            runs = try gateRuns(level: level, gate: part.index, rooms: rooms, detail: detail, name: name)
        case .lights:
            runs = try lightsRuns(level: level, lights: snapshot.lights, rooms: rooms, detail: detail, name: name)
        case .targets:
            runs = try targetsRuns(level: level, rooms: rooms, detail: detail, name: name)
        }
        var total: Int = 0
        for run in runs { total += run.count }
        guard total == part.mesh.positions.count else { throw .codes(part: name) }
        return runs
    }

    /// The coded copy of `part` (tubes re-marked by `VertexCode.cappedTube`); nil for the clashes part.
    ///
    /// - Throws: `.codes(part:)` for a run mismatch or a `VertexCodeError` (mapped, never rethrown).
    /// - Complexity: O(part vertices) plus the reference pieces. Deterministic.
    public static func coded(_ part: VaultScenePart, snapshot: VaultSceneSnapshot,
                             level: ColorVaultsLevel) throws(VaultLookError) -> Mesh? {
        guard let runs = try runs(part, snapshot: snapshot, level: level) else { return nil }
        let name: String = partName(part)
        let detail: VaultSceneDetail = detailRow(snapshot)
        do throws(VertexCodeError) {
            var mesh: Mesh = try VertexCode.coded(part.mesh, runs: runs, scale: scale)
            if part.kind == .lights {
                var start: Int = 0
                for run in runs {
                    mesh = try VertexCode.cappedTube(mesh, start: start, points: detail.pathSamples + 1,
                                                     sides: detail.tubeSides)
                    start += run.count
                }
            }
            return mesh
        } catch {
            throw .codes(part: name)
        }
    }

    /// Every part coded where possible; a part that cannot be coded is `VertexCode.uncoded` and named in `reason`.
    /// Never throws. Cost: O(vertices).
    ///
    /// The clashes part is kept as compiled. `reason` is the first failure's description (for example
    /// `codes(part: "lights")`); nil when every part was coded. Range: `snapshot` compiled from `level`.
    /// Deterministic.
    public static func codedParts(_ snapshot: VaultSceneSnapshot,
                                  level: ColorVaultsLevel) -> (parts: [VaultScenePart], reason: String?) {
        var parts: [VaultScenePart] = []
        var reason: String?
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let mesh: Mesh
            do throws(VaultLookError) {
                mesh = try coded(part, snapshot: snapshot, level: level) ?? part.mesh
            } catch {
                mesh = VertexCode.uncoded(part.mesh)
                if reason == nil {
                    reason = String(describing: error)
                }
            }
            parts.append(VaultScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh,
                                        records: part.records))
        }
        return (parts, reason)
    }

    // MARK: Runs

    /// The name of `part` in a `.codes(part:)` refusal: "vault", "gate <k>", "lights", "targets" or "clashes".
    /// Cost: O(1). Deterministic.
    static func partName(_ part: VaultScenePart) -> String {
        part.kind == .gate ? "gate \(part.index)" : part.kind.rawValue
    }

    /// The snapshot's detail row (`VaultSceneDetail.table[detailTier]`, clamped into the table). Cost: O(1).
    /// Deterministic.
    static func detailRow(_ snapshot: VaultSceneSnapshot) -> VaultSceneDetail {
        let row: Int = min(max(snapshot.detailTier, 0), VaultSceneDetail.table.count - 1)
        return VaultSceneDetail.table[row]
    }

    /// The vault runs: per chamber c one run of its floor prism's count with code c.
    ///
    /// - Throws: `.codes(part: name)` for no chamber or a refused prism. Cost: O(chambers). Deterministic.
    static func vaultRuns(rooms: [VaultRoom], name: String) throws(VaultLookError) -> [VertexCodeRun] {
        guard !rooms.isEmpty else { throw .codes(part: name) }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(rooms.count)
        for (chamber, room) in rooms.enumerated() {
            let floor: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try ColorVaultsSceneCompiler.vaultMesh([room])
            }
            runs.append(VertexCodeRun(count: floor, code: chamber))
        }
        return runs
    }

    /// The runs of gate `gate`: tile i of the ring (code i, 0 … 11), then the pointer (code 12), each count from the
    /// compiler's own call (`Mesh.sectorRing` with the gate's tile heights, `Mesh.dialMark`).
    ///
    /// - Throws: `.codes(part: name)` for a gate outside 1 ..< chambers, a ring whose count is not 12 equal tiles, or
    ///   a refused piece. Cost: O(12 · arc steps + sphere or bevel segments²). Deterministic.
    static func gateRuns(level: ColorVaultsLevel, gate: Int, rooms: [VaultRoom], detail: VaultSceneDetail,
                         name: String) throws(VaultLookError) -> [VertexCodeRun] {
        guard gate >= 1, gate < level.chamberCount, gate < rooms.count else { throw .codes(part: name) }
        let room: VaultRoom = rooms[gate]
        let r: Double = room.radius
        let tiles: Int = ColorVaultsSceneCompiler.tileCount
        let ring: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.sectorRing(around: Vec3(room.x, room.bottom, room.z),
                                inner: ColorVaultsSceneCompiler.ringInner * r,
                                outer: ColorVaultsSceneCompiler.ringOuter * r,
                                heights: ColorVaultsSceneCompiler.tileHeights(level, gate: gate, radius: r),
                                share: ColorVaultsSceneCompiler.tileShare, firstSpoke: 0, steps: detail.arcSteps)
        }
        guard ring > 0, ring % tiles == 0 else { throw .codes(part: name) }
        let pointer: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.dialMark(at: Vec3(room.x, room.bottom, room.z), adjustable: !level.pinned.contains(gate),
                              radius: ColorVaultsSceneCompiler.pointerRadius * r,
                              cubeSize: ColorVaultsSceneCompiler.pointerCube * r,
                              cubeBevel: ColorVaultsSceneCompiler.pointerBevel * r,
                              sphereSegments: detail.sphereSegments, bevelSegments: detail.bevelSegments)
        }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(tiles + 1)
        for tile in 0..<tiles {
            runs.append(VertexCodeRun(count: ring / tiles, code: tile))
        }
        runs.append(VertexCodeRun(count: pointer, code: pointerCode))
        return runs
    }

    /// The lights runs: per lit inner chamber in `lights` order (the j-th) one run of its capped tube's count with
    /// code j (`ColorVaultsSceneCompiler.lightPath` and `Mesh.tube` with caps, as the compiler calls them).
    ///
    /// - Throws: `.codes(part: name)` for no lit chamber, a chamber outside 1 ..< chambers or a refused tube.
    ///   Cost: O(lit · Q · tube sides). Deterministic.
    static func lightsRuns(level: ColorVaultsLevel, lights: [Int], rooms: [VaultRoom], detail: VaultSceneDetail,
                           name: String) throws(VaultLookError) -> [VertexCodeRun] {
        guard !lights.isEmpty else { throw .codes(part: name) }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(lights.count)
        for (index, chamber) in lights.enumerated() {
            guard chamber >= 1, chamber < level.chamberCount, chamber < rooms.count else {
                throw .codes(part: name)
            }
            let tube: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                let path: [Vec3] = try ColorVaultsSceneCompiler.lightPath(level, chamber: chamber, rooms: rooms,
                                                                          samples: detail.pathSamples)
                return try Mesh.tube(path: path, radius: ColorVaultsSceneCompiler.tubeRadius * rooms[chamber].radius,
                                     sides: detail.tubeSides, caps: true, closed: false)
            }
            runs.append(VertexCodeRun(count: tube, code: index))
        }
        return runs
    }

    /// The targets runs: per targeted inner chamber in chamber order (the t-th) one run of its beacon prism's count
    /// plus its marks' sphere counts with code t (`ColorVaultsSceneCompiler.beaconOutline`, `Mesh.flatPrism`,
    /// `Mesh.sphere`, as the compiler calls them).
    ///
    /// - Throws: `.codes(part: name)` for a level without inner targets or a refused piece.
    ///   Cost: O(targets · sphere segments²). Deterministic.
    static func targetsRuns(level: ColorVaultsLevel, rooms: [VaultRoom], detail: VaultSceneDetail,
                            name: String) throws(VaultLookError) -> [VertexCodeRun] {
        var runs: [VertexCodeRun] = []
        for chamber in 1..<max(level.chamberCount, 1) where chamber < rooms.count {
            let target: VaultTarget = level.target(of: chamber)
            guard target != .none else { continue }
            let r: Double = rooms[chamber].radius
            let beacon: (outline: [Vec2], marks: Int) = try outline(target: target.stored, radius: r, name: name)
            let prism: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.flatPrism(outline: beacon.outline, depth: ColorVaultsSceneCompiler.glyphThickness * r,
                                   centre: Vec3(rooms[chamber].x, rooms[chamber].top, rooms[chamber].z))
            }
            var count: Int = prism
            if beacon.marks > 0 {
                let mark: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                    try Mesh.sphere(centre: Vec3(rooms[chamber].x, rooms[chamber].top, rooms[chamber].z),
                                    radius: ColorVaultsSceneCompiler.markRadius * r, segments: detail.sphereSegments)
                }
                count += beacon.marks * mark
            }
            runs.append(VertexCodeRun(count: count, code: runs.count))
        }
        guard !runs.isEmpty else { throw .codes(part: name) }
        return runs
    }

    /// The beacon outline and mark count of a stored target (`ColorVaultsSceneCompiler.beaconOutline`).
    ///
    /// - Throws: `.codes(part: name)` for a refused outline. Cost: O(12). Deterministic.
    static func outline(target: Int, radius: Double,
                        name: String) throws(VaultLookError) -> (outline: [Vec2], marks: Int) {
        do throws(MeshError) {
            return try ColorVaultsSceneCompiler.beaconOutline(target: target, radius: radius)
        } catch {
            throw .codes(part: name)
        }
    }

    /// The vertex count of the mesh `make` builds; a `MeshError` becomes `.codes(part: name)`.
    ///
    /// Cost: the build. Deterministic when `make` is.
    static func vertices(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(VaultLookError) -> Int {
        do throws(MeshError) {
            return try make().positions.count
        } catch {
            throw .codes(part: name)
        }
    }
}

/// The per-draw state values of one snapshot, from its records and judgement only (research D2).
///
/// Range: `rooms` and `roomLit` exactly 12, `tubes` and `targets` exactly 11 (zero padding past the counts); `tiles`
/// and `pointers` one entry per chamber (index 0, the outer vault, has no gate: 12 zero flags and (0, 0)). Cost:
/// computed once per snapshot. Deterministic.
public struct VaultStateUniforms: Sendable, Equatable {
    /// Rules maxima: 12 rooms, 11 tubes, 11 targets.
    public static let maxRooms: Int = 12, maxTubes: Int = 11, maxTargets: Int = 11
    /// Per chamber (x, z, radius, hue), padded with zeros to 12.
    public let rooms: [SIMD4<Float>]
    /// Per chamber 1 when lit, padded to 12.
    public let roomLit: [Float]
    /// Per gate 1 … n − 1 (index = chamber; index 0 empty, all zero): 12 flags, 1 on the filter arc.
    public let tiles: [[Float]]
    /// Per gate (pass 0/1, chamber hue); index 0 unused (0, 0).
    public let pointers: [SIMD2<Float>]
    /// Per lit inner chamber in chamber order (parent hue, shift δ), padded to 11.
    public let tubes: [SIMD2<Float>]
    /// Per targeted inner chamber in chamber order (stored target 0 … 12, holds 0/1), padded to 11.
    public let targets: [SIMD2<Float>]
    /// Exactly judgement "solved".
    public let solved: Bool
    /// The used counts of rooms (≤ 12), tubes (≤ 11) and targets (≤ 11).
    public let roomCount: Int, tubeCount: Int, targetCount: Int
    /// The drawing's backdrop palette (from the curriculum entry; the level has none).
    public let palette: VaultPalette
    /// The drawing's variety (from the curriculum entry; `.neutral` outside the curriculum).
    public let variety: VaultVariety

    /// The states of `snapshot`; `level` gives the room layout (`ColorVaultsSceneCompiler.layout`). Cost:
    /// O(chambers²) for the layout, O(records) otherwise. Deterministic.
    ///
    /// Rooms take the record hue; a pointer passes exactly when its parent record is lit and its gate record is not
    /// `blocked`; tile i of gate k is 1 exactly when `HueStep(wrapping: i).isOnArc(from: HueStep(wrapping:
    /// filterStart), width: filterWidth)`; a tube is (parent record hue, gate shift) for each of `snapshot.lights`; a
    /// target is (stored target, holds). Records beyond the maxima are ignored (never traps).
    public init(snapshot: VaultSceneSnapshot, level: ColorVaultsLevel, palette: VaultPalette,
                variety: VaultVariety) {
        let layout: [VaultRoom] = ColorVaultsSceneCompiler.layout(level)
        let chambers: [VaultChamberRecord] = snapshot.chambers
        var rooms: [SIMD4<Float>] = Array(repeating: .zero, count: VaultStateUniforms.maxRooms)
        var lit: [Float] = []
        lit.reserveCapacity(VaultStateUniforms.maxRooms)
        for (index, record) in chambers.enumerated() where index < VaultStateUniforms.maxRooms {
            if index < layout.count {
                let room: VaultRoom = layout[index]
                rooms[index] = SIMD4<Float>(Float(room.x), Float(room.z), Float(room.radius), Float(record.hue))
            } else {
                rooms[index] = SIMD4<Float>(0, 0, 0, Float(record.hue))
            }
            lit.append(record.lit ? 1 : 0)
        }
        let tileCount: Int = ColorVaultsSceneCompiler.tileCount
        var tiles: [[Float]] = Array(repeating: Array(repeating: 0, count: tileCount), count: max(chambers.count, 1))
        var pointers: [SIMD2<Float>] = Array(repeating: .zero, count: max(chambers.count, 1))
        for record in snapshot.gates where record.gate >= 1 && record.gate < chambers.count {
            let start: HueStep = HueStep(wrapping: record.filterStart)
            var flags: [Float] = []
            flags.reserveCapacity(tileCount)
            for tile in 0..<tileCount {
                flags.append(HueStep(wrapping: tile).isOnArc(from: start, width: record.filterWidth) ? 1 : 0)
            }
            tiles[record.gate] = flags
            let shown: VaultChamberRecord = chambers[record.gate]
            var parentLit: Bool = false
            if let parent = shown.parent, parent >= 0, parent < chambers.count {
                parentLit = chambers[parent].lit
            }
            let pass: Bool = parentLit && !record.blocked
            pointers[record.gate] = SIMD2<Float>(pass ? 1 : 0, Float(shown.hue))
        }
        var tubes: [SIMD2<Float>] = Array(repeating: .zero, count: VaultStateUniforms.maxTubes)
        var tubeCount: Int = 0
        for chamber in snapshot.lights where tubeCount < VaultStateUniforms.maxTubes {
            guard chamber >= 1, chamber < chambers.count, let parent = chambers[chamber].parent,
                  parent >= 0, parent < chambers.count else { continue }
            var shift: Int = 0
            for record in snapshot.gates where record.gate == chamber {
                shift = record.shift
            }
            tubes[tubeCount] = SIMD2<Float>(Float(chambers[parent].hue), Float(shift))
            tubeCount += 1
        }
        var targets: [SIMD2<Float>] = Array(repeating: .zero, count: VaultStateUniforms.maxTargets)
        var targetCount: Int = 0
        for record in snapshot.targets where targetCount < VaultStateUniforms.maxTargets {
            targets[targetCount] = SIMD2<Float>(Float(record.target), record.holds ? 1 : 0)
            targetCount += 1
        }
        self.rooms = rooms
        self.roomLit = UniformArrayPadding.padded(lit, count: VaultStateUniforms.maxRooms)
        self.tiles = tiles
        self.pointers = pointers
        self.tubes = tubes
        self.targets = targets
        self.solved = snapshot.judgement == "solved"
        self.roomCount = min(chambers.count, VaultStateUniforms.maxRooms)
        self.tubeCount = tubeCount
        self.targetCount = targetCount
        self.palette = palette
        self.variety = variety
    }
}
