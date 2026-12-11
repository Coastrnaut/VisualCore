// WaveglassPartCodes — feature R03-G09-05 T-R03G0905-009, 011 (agent A) (FR-R03G0905-002, 004, 005, 006; data-model.md
// §WaveglassPartCodes, §WaveglassStateUniforms; research D1, D2, D4; spec clarifications 1 and 2 and §Input schema
// "Part codes"; plan §Implementation decisions (probe T-002); contract
// specs/r03-g09-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of the iris: the
// polar radius rule ρ(θ), the part code of every rim, gates, shards and lens vertex, and the state uniforms (the 24
// exact rim radii and the reach, per crest bead its state, per gate its holds flag, per shard its crossed flag, the
// solved flag, the palette and the variety). Pure CPU truth from the snapshot's records (built from
// `PolarWaveglassRim` by R03-G09-04); drawing never feeds back into the rules.
//
// The polar radius rule (research D4; twin of `pw_rho`): θ = atan2(y, x) reduced to 0 ..< 2π; u = 24 θ ÷ 2π;
// j = min(⌊u⌋, 23); t = u − j; r = (1 − t) r(j) + t r((j + 1) mod 24); ρ = clamp(r ÷ reach, 0, 1); a point with
// x² + y² below 1e-8 takes spoke 0. The outline of R03-G09-04 (`MeshOutline.polar`) is this interpolation at its sample
// angles, so the glow and the drawn rim agree at every spoke and between them.
//
// Part codes (research D1, clarification 1) follow from the R03-G09-04 merge order and exact vertex counts, never from
// positions, through the shared `VertexCode` (a coded copy writes uv.x = code ÷ scale and keeps positions, normals,
// indices and uv.y). Each run length is the vertex count of the piece built with the compiler's own call, arguments
// and detail row (probe T-002: tube (24 · samples + 1) · (tube sides + 1), sphere 4s² + 1, capsule 74, 44, 44, 22,
// bevelled box 380, 212, 212, 92, band 108, 84, 60, 36 per shard on rows 0 … 3):
// - rim 0 (scale 16): code 0 for the tube, code c + 1 for the bead of the c-th crest in ascending spoke order (at most
//   12 crests);
// - gates 0 (scale 16): code g + 1 for the post of gate g in level order (at most 12 gates);
// - shards 0 (scale 32): code s + 1 for the band of shard s in level order (at most 24 shards);
// - lens i (scale 8): code 0 the centre sphere or lock box, 1 the pointer capsule, 2 the petal marks, 3 the amplitude
//   marks (a mark is a sphere when its dial turns, else a bevelled cube);
// - frame 0 and disk 0: no copy (nil; drawn as compiled, one class each).
// A total that differs from the mesh's vertex count, an index outside the level or the snapshot's records, a refused
// mesh builder or any `VertexCodeError` is `WaveglassLookError.codes(part: "<kind> <index>")`;
// ``WaveglassPartCodes/codedParts(_:level:)`` then keeps that part with uv.x 0 on every vertex (`VertexCode.uncoded`:
// code 0, the tube, a lens centre or the quiet metal class) and names the first failure in its reason.
//
// State uniforms (research D2): from the snapshot's records and the palette and variety arguments only (the level has
// neither; the drawing passes `WaveglassPalette(name: entry.palette)` and `WaveglassVariety(entry:)`, or moonglass and
// `.neutral` outside the curriculum). Arrays are sized at the rules maxima: 24 radii, 12 bead states, 12 gate flags,
// 24 shard flags. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import PolarWaveglassCore
import VisualCoreMath
import VisualCoreScenes

/// The polar radius rule and the part codes of rim, gates, shards and lens meshes (see the file header for the
/// rules).
///
/// Range: parts of a snapshot compiled from the level. Cost: O(vertices) per part plus the reference shapes.
/// Deterministic.
public enum WaveglassPartCodes {
    /// The code scale of the rim part: 16 (codes 0 … 12; a power of two, so code ÷ 16 is exact in float).
    public static let rimScale: Int = 16
    /// The code scale of the gates part: 16 (codes 0 … 12; exact in float).
    public static let gateScale: Int = 16
    /// The code scale of the shards part: 32 (codes 0 … 24; exact in float).
    public static let shardScale: Int = 32
    /// The code scale of a lens part: 8 (codes 0 … 3; exact in float).
    public static let lensScale: Int = 8
    /// The squared distance from the axis below which a point takes spoke 0's radius: 1e-8 (research D4).
    public static let axisGuard: Double = 1e-8

    // MARK: Polar radius rule

    /// The angle θ = atan2(y, x) of the world point (x, y) reduced to 0 ..< 2π; 0 when x² + y² is below 1e-8 or a
    /// coordinate is non-finite (research D4).
    ///
    /// Range: 0 ..< 2π (a value that rounds to 2π gives 0). Cost: O(1): one atan2. Deterministic.
    static func angle(x: Double, y: Double) -> Double {
        guard x.isFinite, y.isFinite, x * x + y * y >= axisGuard else { return 0 }
        var theta: Double = atan2(y, x)
        if theta < 0 { theta += 2 * Double.pi }
        return theta < 2 * Double.pi ? theta : 0
    }

    /// The rim's relative radius ρ at the world point (x, y) (research D4; twin of `pw_rho`): with θ the point's angle
    /// (0 ..< 2π), u = 24 θ ÷ 2π, j = min(⌊u⌋, 23), t = u − j, ρ = clamp(((1 − t) r(j) + t r((j + 1) mod 24)) ÷ reach,
    /// 0, 1). A point within 1e-4 of the axis (x² + y² below 1e-8) takes ρ of spoke 0.
    ///
    /// - Parameters:
    ///   - x: The world x of the point (the disk lies in the plane z = 0, spoke 0 along +x).
    ///   - y: The world y of the point.
    ///   - radii: The rim radii on spokes 0 … 23 in radius units (`PolarRimRecord.radii`); exactly 24.
    ///   - reach: The level's reach in the same units (base + 16 · Σ largest allowed amplitude), finite and > 0.
    /// - Returns: ρ in 0 … 1; 0 for a radii count other than 24, a reach that is not finite and positive, or a
    ///   non-finite result.
    /// - Complexity: O(1): one atan2. Deterministic.
    public static func rho(x: Double, y: Double, radii: [Double], reach: Double) -> Double {
        let spokes: Int = PolarWaveglassLevel.spokes
        guard radii.count == spokes, reach.isFinite, reach > 0 else { return 0 }
        let u: Double = Double(spokes) * angle(x: x, y: y) / (2 * Double.pi)
        let j: Int = min(max(Int(u.rounded(.down)), 0), spokes - 1)
        let t: Double = u - Double(j)
        let r: Double = (1 - t) * radii[j] + t * radii[(j + 1) % spokes]
        let value: Double = r / reach
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }

    /// ``rho(x:y:radii:reach:)`` of integer radii (the snapshot's `PolarRimRecord.radii`).
    ///
    /// Range, cost and determinism as the Double overload.
    public static func rho(x: Double, y: Double, radii: [Int], reach: Double) -> Double {
        rho(x: x, y: y, radii: radii.map { Double($0) }, reach: reach)
    }

    /// ``rho(x:y:radii:reach:)`` of the uniform arrays (`WaveglassStateUniforms.radii` and `.reach`), widened to
    /// Double exactly.
    ///
    /// Range, cost and determinism as the Double overload.
    public static func rho(x: Double, y: Double, radii: [Float], reach: Float) -> Double {
        rho(x: x, y: y, radii: radii.map { Double($0) }, reach: Double(reach))
    }

    /// ``rho(x:y:radii:reach:)`` of the uniform radii (`WaveglassStateUniforms.radii`) with a Double reach.
    ///
    /// Range, cost and determinism as the Double overload.
    public static func rho(x: Double, y: Double, radii: [Float], reach: Double) -> Double {
        rho(x: x, y: y, radii: radii.map { Double($0) }, reach: reach)
    }

    // MARK: Runs

    /// The runs of the rim part showing `radii` and `crests` at `detail`: the closed tube along the outline (code 0),
    /// then per crest in order one run of the bead sphere's count with code c + 1.
    ///
    /// - Parameters:
    ///   - radii: The 24 rim radii (`PolarRimRecord.radii`), each positive.
    ///   - crests: The crest spokes, ascending (`PolarRimRecord.crests`).
    ///   - detail: The snapshot's detail row.
    /// - Throws: `.codes(part: "rim 0")` for more crests than the scale holds, a crest outside 0 … 23 or a refused
    ///   shape.
    /// - Complexity: O(24 · samples · tube sides + sphere segments²). Deterministic.
    public static func rimRuns(radii: [Int], crests: [Int],
                               detail: PolarSceneDetail) throws(WaveglassLookError) -> [VertexCodeRun] {
        let name: String = "\(PolarPartKind.rim.rawValue) 0"
        let spokes: Int = PolarWaveglassLevel.spokes
        guard radii.count == spokes, crests.count < rimScale,
              crests.allSatisfy({ $0 >= 0 && $0 < spokes }) else { throw .codes(part: name) }
        let tube: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            let points: [Vec2] = try PolarWaveglassSceneCompiler.outline(radii, samples: detail.samples)
            var path: [Vec3] = []
            path.reserveCapacity(points.count)
            for point in points { path.append(Vec3(point.x, point.y, PolarWaveglassSceneCompiler.rimTubeZ)) }
            return try Mesh.tube(path: path, radius: PolarWaveglassSceneCompiler.rimTubeRadius,
                                 sides: detail.tubeSides, caps: false, closed: true)
        }
        var runs: [VertexCodeRun] = [VertexCodeRun(count: tube, code: 0)]
        runs.reserveCapacity(crests.count + 1)
        for (index, crest) in crests.enumerated() {
            let bead: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.sphere(centre: PolarWaveglassSceneCompiler.spokePoint(
                                    crest, radius: radii[crest], z: PolarWaveglassSceneCompiler.beadZ),
                                radius: PolarWaveglassSceneCompiler.beadRadius, segments: detail.sphereSegments)
            }
            runs.append(VertexCodeRun(count: bead, code: index + 1))
        }
        return runs
    }

    /// The runs of the gates part of `level` at `detail`: per gate g in level order one run of its post capsule's
    /// count with code g + 1.
    ///
    /// - Throws: `.codes(part: "gates 0")` for no gate, more gates than the scale holds or a refused capsule.
    /// - Complexity: O(gates · capsule segments²). Deterministic.
    public static func gateRuns(level: PolarWaveglassLevel,
                                detail: PolarSceneDetail) throws(WaveglassLookError) -> [VertexCodeRun] {
        let name: String = "\(PolarPartKind.gates.rawValue) 0"
        guard !level.gates.isEmpty, level.gates.count < gateScale else { throw .codes(part: name) }
        let units: Double = PolarWaveglassSceneCompiler.unitsPerWorld
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(level.gates.count)
        for (index, gate) in level.gates.enumerated() {
            let post: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                let centre: Double = Double(gate.lo + gate.hi) / (2 * units)
                let half: Double = max(Double(gate.hi - gate.lo) / (2 * units),
                                       PolarWaveglassSceneCompiler.postMinimumHalf)
                let z: Double = PolarWaveglassSceneCompiler.postZ
                return try Mesh.capsule(from: PolarWaveglassSceneCompiler.onSpoke(gate.spoke, distance: centre - half,
                                                                                   z: z),
                                        to: PolarWaveglassSceneCompiler.onSpoke(gate.spoke, distance: centre + half,
                                                                                z: z),
                                        radius: PolarWaveglassSceneCompiler.postRadius,
                                        segments: detail.capsuleSegments)
            }
            runs.append(VertexCodeRun(count: post, code: index + 1))
        }
        return runs
    }

    /// The runs of the shards part of `level` at `detail`: per shard s in level order one run of its extruded band's
    /// count with code s + 1.
    ///
    /// - Throws: `.codes(part: "shards 0")` for no shard, more shards than the scale holds or a refused band.
    /// - Complexity: O(shards · samples) plus the caps' ear clipping. Deterministic.
    public static func shardRuns(level: PolarWaveglassLevel,
                                 detail: PolarSceneDetail) throws(WaveglassLookError) -> [VertexCodeRun] {
        let name: String = "\(PolarPartKind.shards.rawValue) 0"
        guard !level.shards.isEmpty, level.shards.count < shardScale else { throw .codes(part: name) }
        let units: Double = PolarWaveglassSceneCompiler.unitsPerWorld
        let spokes: Double = Double(PolarWaveglassLevel.spokes)
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(level.shards.count)
        for (index, shard) in level.shards.enumerated() {
            let band: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                let centre: Double = Double(shard.lo + shard.hi) / (2 * units)
                let half: Double = max(Double(shard.hi - shard.lo) / (2 * units),
                                       PolarWaveglassSceneCompiler.bandMinimumHalf)
                let from: Double = 2 * Double.pi * Double(shard.sector) / spokes
                let to: Double = 2 * Double.pi * Double(shard.sector + 1) / spokes
                let points: [Vec2] = try MeshOutline.annularSector(inner: max(centre - half, 0), outer: centre + half,
                                                                   from: from, to: to, steps: detail.samples)
                return try Mesh.extrusion(outline: points, depth: PolarWaveglassSceneCompiler.bandDepth, caps: true)
            }
            runs.append(VertexCodeRun(count: band, code: index + 1))
        }
        return runs
    }

    /// The runs of lens `lens` of `level` showing (`petals`, `amplitude`, `twist`) at `detail`: the centre sphere
    /// (twist turns) or lock box (code 0), the pointer capsule (code 1), the `petals` petal marks (code 2, absent for
    /// 0) and the `amplitude` amplitude marks (code 3, absent for 0), each count from one shape built with the
    /// compiler's own call.
    ///
    /// - Throws: `.codes(part: "lens <lens>")` for a lens outside the level, a negative mark count or a refused shape.
    /// - Complexity: O(sphere segments² + capsule segments² + bevel segments²). Deterministic.
    public static func lensRuns(level: PolarWaveglassLevel, lens: Int, petals: Int, amplitude: Int, twist: Int,
                                detail: PolarSceneDetail) throws(WaveglassLookError) -> [VertexCodeRun] {
        let name: String = "\(PolarPartKind.lens.rawValue) \(lens)"
        guard lens >= 0, lens < level.lenses.count, petals >= 0, amplitude >= 0 else { throw .codes(part: name) }
        let info: PolarWaveglassLevel.Lens = level.lenses[lens]
        let hub: Vec3 = PolarWaveglassSceneCompiler.hubCentre(lens, lenses: level.lenses.count,
                                                              reach: PolarWaveglassSceneCompiler.reach(level))
        let centre: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            if info.twistAdjustable {
                return try Mesh.sphere(centre: hub, radius: PolarWaveglassSceneCompiler.lensCentreRadius,
                                       segments: detail.sphereSegments)
            }
            let size: Double = PolarWaveglassSceneCompiler.lockSize
            return try Mesh.bevelledBox(size: Vec3(size, size, size), radius: PolarWaveglassSceneCompiler.lockBevel,
                                        segments: detail.bevelSegments)
        }
        var runs: [VertexCodeRun] = [VertexCodeRun(count: centre, code: 0)]
        let pointer: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            let heading: Double = 2 * Double.pi * Double(twist) / Double(PolarWaveglassLevel.spokes)
            let length: Double = PolarWaveglassSceneCompiler.pointerLength
            let tip: Vec3 = Vec3(hub.x + length * cos(heading), hub.y + length * sin(heading), hub.z)
            return try Mesh.capsule(from: hub, to: tip, radius: PolarWaveglassSceneCompiler.pointerRadius,
                                    segments: detail.capsuleSegments)
        }
        runs.append(VertexCodeRun(count: pointer, code: 1))
        if petals > 0 {
            let mark: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try PolarWaveglassSceneCompiler.mark(at: hub, adjustable: info.petalsAdjustable, detail: detail)
            }
            runs.append(VertexCodeRun(count: petals * mark, code: 2))
        }
        if amplitude > 0 {
            let mark: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try PolarWaveglassSceneCompiler.mark(at: hub, adjustable: info.amplitudeAdjustable, detail: detail)
            }
            runs.append(VertexCodeRun(count: amplitude * mark, code: 3))
        }
        return runs
    }

    // MARK: Coded parts

    /// The drawable copy of `part` (see the file header): rim, gates, shards and lens coded by their runs and scales;
    /// nil for the frame and the disk (drawn from their own meshes).
    ///
    /// - Parameters:
    ///   - part: A part of `snapshot`.
    ///   - snapshot: The snapshot compiled from `level`; its detail row is `PolarSceneDetail.table[detailTier]`, the
    ///     rim reads `rim.radii` and `rim.crests`, a lens its record `lenses[index]`.
    ///   - level: The checked level.
    /// - Throws: `.codes(part: "<kind> <index>")` for an index outside the level or the records, run totals that
    ///   differ from the vertex count, a refused shape or a refused `VertexCode` call.
    /// - Complexity: O(part vertices) plus the reference shapes. Deterministic.
    public static func coded(_ part: PolarScenePart, snapshot: PolarSceneSnapshot,
                             level: PolarWaveglassLevel) throws(WaveglassLookError) -> Mesh? {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let row: Int = min(max(snapshot.detailTier, 0), PolarSceneDetail.table.count - 1)
        let detail: PolarSceneDetail = PolarSceneDetail.table[row]
        let runs: [VertexCodeRun]
        let scale: Int
        do throws(WaveglassLookError) {
            switch part.kind {
            case .frame, .disk:
                return nil
            case .rim:
                runs = try rimRuns(radii: snapshot.rim.radii, crests: snapshot.rim.crests, detail: detail)
                scale = rimScale
            case .gates:
                runs = try gateRuns(level: level, detail: detail)
                scale = gateScale
            case .shards:
                runs = try shardRuns(level: level, detail: detail)
                scale = shardScale
            case .lens:
                guard part.index >= 0, part.index < snapshot.lenses.count else { throw .codes(part: name) }
                let record: PolarLensRecord = snapshot.lenses[part.index]
                runs = try lensRuns(level: level, lens: part.index, petals: record.petals,
                                    amplitude: record.amplitude, twist: record.twist, detail: detail)
                scale = lensScale
            }
        } catch {
            throw .codes(part: name)
        }
        do throws(VertexCodeError) {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: name)
        }
    }

    /// Every part of `snapshot` ready to draw: rim, gates, shards and lens parts coded (``coded(_:snapshot:level:)``),
    /// the frame and the disk unchanged.
    ///
    /// A part that cannot be coded keeps its mesh with uv.x = 0 on every vertex (`VertexCode.uncoded`: code 0, the
    /// tube, a lens centre, or the quiet metal class of gates and shards) and `reason` is the first failure's
    /// description (for example `codes(part: "rim 0")`); nil when every part was coded. Every other part is
    /// unaffected.
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(Σ part vertices). Deterministic.
    public static func codedParts(_ snapshot: PolarSceneSnapshot,
                                  level: PolarWaveglassLevel) -> (parts: [PolarScenePart], reason: String?) {
        var parts: [PolarScenePart] = []
        var reason: String?
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let mesh: Mesh
            do throws(WaveglassLookError) {
                mesh = try coded(part, snapshot: snapshot, level: level) ?? part.mesh
            } catch {
                mesh = VertexCode.uncoded(part.mesh)
                if reason == nil {
                    reason = String(describing: error)
                }
            }
            parts.append(PolarScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh))
        }
        return (parts, reason)
    }

    // MARK: Helpers

    /// The vertex count of the mesh `make` builds; a `MeshError` becomes `.codes(part: name)`.
    ///
    /// Cost: the build. Deterministic when `make` is.
    static func vertices(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(WaveglassLookError) -> Int {
        do throws(MeshError) {
            return try make().positions.count
        } catch {
            throw .codes(part: name)
        }
    }
}

/// The state uniforms of a snapshot (research D2): the core's truth as recorded in the snapshot, so a setting change
/// changes these values and no gates or shards mesh (FR-R03G0905-004).
///
/// Range: `radii` exactly 24 floats (integers 1 … 511), `reach` an integer 17 … 511 or more as a float, `beads` 12
/// floats each 0 (held), 1 (misplaced) or 2 (stray), `gates` 12 and `shards` 24 floats each 0 or 1; zero padding
/// beyond the counts. Cost: computed once per snapshot, O(24 + crests · gates + gates + shards + lenses).
/// Deterministic.
public struct WaveglassStateUniforms: Sendable, Equatable {
    /// The radius slots (`float u_radii[24]`): 24, one per spoke.
    public static let spokes: Int = PolarWaveglassLevel.spokes
    /// The bead slots (`float u_beads[12]`): 12, the most crests of a 24-spoke rim.
    public static let maxBeads: Int = 12
    /// The gate slots (`float u_gates[12]`): 12, the most gates of a level.
    public static let maxGates: Int = 12
    /// The shard slots (`float u_shards[24]`): 24, the most shards of a level.
    public static let maxShards: Int = 24
    /// The bead state of a crest whose gate holds: 0.
    public static let held: Float = 0
    /// The bead state of a crest on a gate spoke whose gate does not hold: 1.
    public static let misplaced: Float = 1
    /// The bead state of a crest on no gate's spoke: 2.
    public static let stray: Float = 2

    /// The rim radius on spokes 0 … 23 in radius units (`snapshot.rim.radii`, exact in Float); exactly 24.
    public let radii: [Float]
    /// The level's reach in radius units: base + 16 · Σ over lenses of the largest allowed amplitude (exact in Float).
    public let reach: Float
    /// Per crest c in ascending spoke order (`snapshot.rim.crests`): 0 when the gate record with that spoke holds, 1
    /// when such a record exists and does not hold, 2 when no gate has that spoke; 0 beyond the crests; exactly 12.
    public let beads: [Float]
    /// Per gate record in level order, 1 when it holds, else 0; 0 beyond the gates; exactly 12.
    public let gates: [Float]
    /// Per shard record in level order, 1 when it is crossed, else 0; 0 beyond the shards; exactly 24.
    public let shards: [Float]
    /// Whether the judgement is "solved".
    public let solved: Bool
    /// The palette the drawing shows (from the curriculum entry; the level has none).
    public let palette: WaveglassPalette
    /// The variety the drawing applies (from the curriculum entry; `.neutral` outside the curriculum).
    public let variety: WaveglassVariety
    /// The number of crest beads coded in the rim part: min(crests, 12).
    public let crestCount: Int
    /// The number of gate posts coded in the gates part: min(gates, 12).
    public let gateCount: Int
    /// The number of shard bands coded in the shards part: min(shards, 24).
    public let shardCount: Int
    /// Per lens record in level order whether its centre (twist), petal marks and amplitude marks turn; the lens
    /// pieces of a dial that turns are pale glass, the others metal.
    public let lenses: [WaveglassLensFlags]

    /// The uniforms of `snapshot` (see the type's documentation and the file header).
    ///
    /// - Parameters:
    ///   - snapshot: A snapshot compiled from `level`.
    ///   - level: The checked level (its base and largest allowed amplitudes give the reach).
    ///   - palette: The palette of the curriculum entry (`WaveglassPalette(name: entry.palette)`); moonglass by
    ///     default.
    ///   - variety: The variety of the curriculum entry (`WaveglassVariety(entry:)`); `.neutral` by default.
    /// - Complexity: O(24 + crests · gates + gates + shards + lenses). Deterministic; never traps (records beyond the
    ///   rules maxima are ignored, a radii record of another length is padded with 0 or cut at 24).
    public init(snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel, palette: WaveglassPalette = .moonglass,
                variety: WaveglassVariety = .neutral) {
        var radii: [Float] = Array(repeating: 0, count: WaveglassStateUniforms.spokes)
        for (spoke, radius) in snapshot.rim.radii.enumerated() where spoke < WaveglassStateUniforms.spokes {
            radii[spoke] = Float(radius)
        }
        var amplitudes: Int = 0
        for lens in level.lenses { amplitudes += lens.largestAmplitude }
        let reach: Int = level.base + PolarWaveglassLevel.tableScale * amplitudes
        var beads: [Float] = Array(repeating: 0, count: WaveglassStateUniforms.maxBeads)
        for (index, crest) in snapshot.rim.crests.enumerated() where index < WaveglassStateUniforms.maxBeads {
            if let record = snapshot.gates.first(where: { $0.spoke == crest }) {
                beads[index] = record.holds ? WaveglassStateUniforms.held : WaveglassStateUniforms.misplaced
            } else {
                beads[index] = WaveglassStateUniforms.stray
            }
        }
        var gates: [Float] = Array(repeating: 0, count: WaveglassStateUniforms.maxGates)
        for (index, record) in snapshot.gates.enumerated()
        where index < WaveglassStateUniforms.maxGates && record.holds {
            gates[index] = 1
        }
        var shards: [Float] = Array(repeating: 0, count: WaveglassStateUniforms.maxShards)
        for (index, record) in snapshot.shards.enumerated()
        where index < WaveglassStateUniforms.maxShards && record.crossed {
            shards[index] = 1
        }
        var lenses: [WaveglassLensFlags] = []
        lenses.reserveCapacity(snapshot.lenses.count)
        for record in snapshot.lenses {
            lenses.append(WaveglassLensFlags(centre: record.twistAdjustable, petals: record.petalsAdjustable,
                                             amplitude: record.amplitudeAdjustable))
        }
        self.radii = radii
        self.reach = Float(reach)
        self.beads = beads
        self.gates = gates
        self.shards = shards
        self.solved = snapshot.judgement == "solved"
        self.palette = palette
        self.variety = variety
        self.crestCount = min(snapshot.rim.crests.count, WaveglassStateUniforms.maxBeads)
        self.gateCount = min(snapshot.gates.count, WaveglassStateUniforms.maxGates)
        self.shardCount = min(snapshot.shards.count, WaveglassStateUniforms.maxShards)
        self.lenses = lenses
    }

    /// Whether lens `lens`'s centre, petal marks and amplitude marks turn; all false for a lens outside the records
    /// (a fixed lens: lock and cube marks, drawn as metal).
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func lensAdjustable(_ lens: Int) -> (centre: Bool, petals: Bool, amplitude: Bool) {
        guard lens >= 0, lens < lenses.count else { return (false, false, false) }
        let flags: WaveglassLensFlags = lenses[lens]
        return (flags.centre, flags.petals, flags.amplitude)
    }
}

/// Which pieces of one lens turn (from its `PolarLensRecord`): a turning piece is pale glass, a fixed one metal.
///
/// Range: three flags. Cost: O(1). Deterministic.
public struct WaveglassLensFlags: Sendable, Equatable {
    /// Whether the twist turns: the centre is a sphere (else a lock box).
    public let centre: Bool
    /// Whether the petal dial turns: the petal marks are spheres (else cubes).
    public let petals: Bool
    /// Whether the amplitude dial turns: the amplitude marks are spheres (else cubes).
    public let amplitude: Bool

    /// The flags of one lens. Cost: O(1). Deterministic.
    public init(centre: Bool, petals: Bool, amplitude: Bool) {
        self.centre = centre
        self.petals = petals
        self.amplitude = amplitude
    }
}
