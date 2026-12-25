// GardenPartCodes — feature R03-G10-05 T-R03G1005-012, 014 (agent A) (FR-R03G1005-002, 004, 005, 006; data-model.md
// §GardenPartCodes, §GardenStateUniforms; research D1, D2, D4; spec clarifications 1 and 2 and §Input schema "Part
// codes"; contract specs/r03-g10-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of
// the garden: the height rule η(x), the part code of every frame, membrane, seeds, sockets and thorns vertex, and the
// state uniforms (per bed record its exact cell heights and left wall, per seed its placed flag, per thorn its snagged
// flag, the solved flag, per wall and bed whether its dial turns, the palette and the variety). Pure CPU truth from the
// snapshot's records (built from `StandingWaveGardenField` by R03-G10-04); drawing never feeds back into the rules.
//
// The height rule (research D4; twin of `swg_eta`): X = 8 · x; n = heights.count − 1 (the bed's length e − a);
// k = clamp(⌊X − a⌋, 0, n − 1); t = clamp(X − a − k, 0, 1); h = (1 − t) · heights[k] + t · heights[k + 1];
// η = clamp(|h| ÷ 64, 0, 1). The membrane strip of R03-G10-04 joins the cell points (X ÷ 8, h(X) ÷ 32) linearly, so
// the glow and the drawn membrane agree at every cell and between them; beyond a wall the end value (0) holds.
//
// Part codes (research D1, clarification 1) follow from the R03-G10-04 merge order and exact vertex counts, never from
// positions, through the shared `VertexCode` (a coded copy writes uv.x = code ÷ scale and keeps positions, normals,
// indices and uv.y). Each run length is the vertex count of the piece built with the compiler's own builders, sizes
// and the snapshot's detail row (`GardenSceneDetail.table[detailTier]`):
// - frame 0 (scale 4): code 0 for the two end posts and the ground line, then code 1 for the wall marks (one sphere
//   per allowed position of every adjustable wall, wall order, list order; `frameMesh`);
// - membrane b (scale 4): code 0 for the strip through the bed's cell points, then code 1 for its `mode` mode marks
//   (`Mesh.dialMark`: a sphere when the mode may change, a bevelled cube otherwise; `membraneMesh`);
// - seeds 0 (scale 16): per seed s in level order code s + 1 for its bead and, when its height is not 0, its rise
//   (`seedsMesh`; at most 12 seeds);
// - sockets 0 (scale 16): code s + 1 for the socket post of seed s (`socketsMesh`);
// - thorns 0 (scale 16): code t + 1 for the band of thorn t (`thornsMesh`; at most 12 thorns);
// - wall i: no copy (nil; one class each, drawn as compiled).
// A total that differs from the mesh's vertex count, an index outside the level or the snapshot's records, a refused
// mesh builder or any `VertexCodeError` is `GardenLookError.codes(part: "<kind> <index>")`;
// ``GardenPartCodes/codedParts(_:level:)`` then keeps that part with uv.x 0 on every vertex (`VertexCode.uncoded`:
// code 0, the strip, the posts or the quiet metal class) and names the first failure in its reason.
//
// State uniforms (research D2): from the snapshot's records and the palette and variety arguments only (the level has
// neither; the drawing passes `GardenPalette(name: entry.palette)` and `GardenVariety(entry:)`, or meadow and
// `.neutral` outside the curriculum). Arrays are sized at the rules maxima: at most 97 heights per bed, 12 placed
// flags, 12 snagged flags. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import StandingWaveGardenCore
import VisualCoreMath
import VisualCoreScenes

/// The height rule and the part codes of frame, membrane, seeds, sockets and thorns meshes (see the file header for
/// the rules).
///
/// Range: parts of a snapshot compiled from the level. Cost: O(vertices) per part plus the reference shapes.
/// Deterministic.
public enum GardenPartCodes {
    /// The code scale of the frame part: 4 (codes 0 … 1; a power of two, so code ÷ 4 is exact in float).
    public static let frameScale: Int = 4
    /// The code scale of a membrane part: 4 (codes 0 … 1; exact in float).
    public static let membraneScale: Int = 4
    /// The code scale of the seeds part: 16 (codes 0 … 12; exact in float).
    public static let seedScale: Int = 16
    /// The code scale of the sockets part: 16 (codes 0 … 12; exact in float).
    public static let socketScale: Int = 16
    /// The code scale of the thorns part: 16 (codes 0 … 12; exact in float).
    public static let thornScale: Int = 16
    /// The height that gives η = 1: 64 height units, the garden's peak (`StandingWaveGardenLevel.heightRange`).
    public static let peakHeight: Double = 64

    // MARK: Height rule

    /// The relative height η at world x of a bed whose exact cell heights are `heights` and whose left wall is `left`
    /// (research D4; twin of `swg_eta`): X = 8 · x, n = heights.count − 1, k = clamp(⌊X − left⌋, 0, n − 1),
    /// t = clamp(X − left − k, 0, 1), h = (1 − t) · heights[k] + t · heights[k + 1], η = clamp(|h| ÷ 64, 0, 1).
    ///
    /// - Parameters:
    ///   - x: The world x of the point (one cell is 1/8 world unit; the strip lies along x).
    ///   - heights: The bed's exact cell heights in height units (`StandingWaveGardenField.profile`, length + 1 values,
    ///     0 at both walls); at least 2.
    ///   - left: The bed's left wall in cells.
    /// - Returns: η in 0 … 1; 0 for fewer than 2 heights or a non-finite input or result.
    /// - Complexity: O(1). Deterministic.
    public static func eta(x: Double, heights: [Double], left: Double) -> Double {
        let n: Int = heights.count - 1
        guard n >= 1, x.isFinite, left.isFinite else { return 0 }
        let offset: Double = StandingWaveGardenSceneCompiler.cellsPerWorld * x - left
        let floored: Double = offset.rounded(.down)
        let k: Int = floored < 0 ? 0 : (floored > Double(n - 1) ? n - 1 : Int(floored))
        let t: Double = min(max(offset - Double(k), 0), 1)
        let h: Double = (1 - t) * heights[k] + t * heights[k + 1]
        let value: Double = abs(h) / peakHeight
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }

    /// ``eta(x:heights:left:)`` of integer heights and wall (`StandingWaveGardenField.profile`,
    /// `GardenBedRecord.left`).
    ///
    /// Range, cost and determinism as the Double overload.
    public static func eta(x: Double, heights: [Int], left: Int) -> Double {
        eta(x: x, heights: heights.map { Double($0) }, left: Double(left))
    }

    /// ``eta(x:heights:left:)`` of the uniform arrays (`GardenStateUniforms.heights[b]` and `.lefts[b]`), widened to
    /// Double exactly.
    ///
    /// Range, cost and determinism as the Double overload.
    public static func eta(x: Double, heights: [Float], left: Float) -> Double {
        eta(x: x, heights: heights.map { Double($0) }, left: Double(left))
    }

    // MARK: Runs

    /// The runs of the frame part of `level` at `detail`: the two end posts and the ground line (code 0), then the
    /// wall marks of every adjustable wall (code 1, absent when no wall moves), each count from the shapes built with
    /// the compiler's own calls and sizes.
    ///
    /// - Throws: `.codes(part: "frame 0")` for a refused shape.
    /// - Complexity: O(bevel segments² + capsule segments² + sphere segments²). Deterministic.
    public static func frameRuns(level: StandingWaveGardenLevel,
                                 detail: GardenSceneDetail) throws(GardenLookError) -> [VertexCodeRun] {
        typealias C = StandingWaveGardenSceneCompiler
        let name: String = "\(GardenPartKind.frame.rawValue) 0"
        let post: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.bevelledBox(size: C.postSize, radius: C.postBevel, segments: detail.bevelSegments)
        }
        let ground: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: C.world(position: 0, height: 0, z: C.backZ),
                             to: C.world(position: level.width, height: 0, z: C.backZ),
                             radius: C.groundRadius, segments: detail.capsuleSegments)
        }
        var runs: [VertexCodeRun] = [VertexCodeRun(count: 2 * post + ground, code: 0)]
        var marks: Int = 0
        for wall in level.walls where wall.isAdjustable {
            marks += wall.allowedPositions.count
        }
        if marks > 0 {
            let mark: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.sphere(centre: Vec3(0, C.wallMarkY, 0), radius: C.wallMarkRadius,
                                segments: detail.sphereSegments)
            }
            runs.append(VertexCodeRun(count: marks * mark, code: 1))
        }
        return runs
    }

    /// The runs of the membrane part of bed `index` showing `bed` at `detail`: the strip through its cell points
    /// (code 0), then its `bed.mode` mode marks (code 1, absent for mode 0), each count from one shape built with the
    /// compiler's own call (`Mesh.strip` over `membranePath`, `Mesh.dialMark`).
    ///
    /// - Parameters:
    ///   - bed: The bed as the compiler builds it: the record's bounds and mode with the level bed's amplitude.
    ///   - index: The bed index (names a refusal).
    ///   - modeAdjustable: Whether the bed's mode may change (spheres, else cubes).
    ///   - detail: The snapshot's detail row.
    /// - Throws: `.codes(part: "membrane <index>")` for a negative mode or a refused shape.
    /// - Complexity: O(length · strip sides + sphere or bevel segments²). Deterministic.
    public static func membraneRuns(bed: GardenBed, index: Int, modeAdjustable: Bool,
                                    detail: GardenSceneDetail) throws(GardenLookError) -> [VertexCodeRun] {
        typealias C = StandingWaveGardenSceneCompiler
        let name: String = "\(GardenPartKind.membrane.rawValue) \(index)"
        guard bed.mode >= 0 else { throw .codes(part: name) }
        let strip: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.strip(path: C.membranePath(bed), width: C.membraneWidth, thickness: C.membraneThickness,
                           up: Vec3(0, 1, 0), sides: detail.stripSides, caps: true)
        }
        var runs: [VertexCodeRun] = [VertexCodeRun(count: strip, code: 0)]
        if bed.mode > 0 {
            let mark: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.dialMark(at: Vec3(0, C.modeTop, 0), adjustable: modeAdjustable, radius: C.modeMarkRadius,
                                  cubeSize: C.modeMarkSize, cubeBevel: C.modeMarkBevel,
                                  sphereSegments: detail.sphereSegments, bevelSegments: detail.bevelSegments)
            }
            runs.append(VertexCodeRun(count: bed.mode * mark, code: 1))
        }
        return runs
    }

    /// The runs of the seeds part of `level` with seed heights `heights` at `detail`: per seed s in level order one
    /// run of its bead sphere's count plus, when its height is not 0, its rise capsule's count, with code s + 1.
    ///
    /// - Parameters:
    ///   - level: The checked level.
    ///   - heights: One height per seed in level order (`GardenSeedRecord.height`); a missing one counts as 0, as in
    ///     the compiler.
    ///   - detail: The snapshot's detail row.
    /// - Throws: `.codes(part: "seeds 0")` for no seed, more seeds than the scale holds or a refused shape.
    /// - Complexity: O(seeds · (sphere + capsule segments²)). Deterministic.
    public static func seedRuns(level: StandingWaveGardenLevel, heights: [Int],
                                detail: GardenSceneDetail) throws(GardenLookError) -> [VertexCodeRun] {
        typealias C = StandingWaveGardenSceneCompiler
        let name: String = "\(GardenPartKind.seeds.rawValue) 0"
        guard !level.seeds.isEmpty, level.seeds.count < seedScale else { throw .codes(part: name) }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(level.seeds.count)
        for (index, seed) in level.seeds.enumerated() {
            let height: Int = index < heights.count ? heights[index] : 0
            let bead: Vec3 = C.world(position: seed.position, height: height, z: C.frontZ)
            var count: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.sphere(centre: bead, radius: C.beadRadius, segments: detail.sphereSegments)
            }
            if height != 0 {
                count += try vertices(name) { () throws(MeshError) -> Mesh in
                    try Mesh.capsule(from: C.world(position: seed.position, height: 0, z: C.frontZ), to: bead,
                                     radius: C.riseRadius, segments: detail.capsuleSegments)
                }
            }
            runs.append(VertexCodeRun(count: count, code: index + 1))
        }
        return runs
    }

    /// The runs of the sockets part of `level` at `detail`: per seed s in level order one run of its socket post's
    /// count with code s + 1.
    ///
    /// - Throws: `.codes(part: "sockets 0")` for no seed, more seeds than the scale holds or a refused capsule.
    /// - Complexity: O(seeds · capsule segments²). Deterministic.
    public static func socketRuns(level: StandingWaveGardenLevel,
                                  detail: GardenSceneDetail) throws(GardenLookError) -> [VertexCodeRun] {
        typealias C = StandingWaveGardenSceneCompiler
        let name: String = "\(GardenPartKind.sockets.rawValue) 0"
        guard !level.seeds.isEmpty, level.seeds.count < socketScale else { throw .codes(part: name) }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(level.seeds.count)
        for (index, seed) in level.seeds.enumerated() {
            let post: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                let x: Double = Double(seed.position) / C.cellsPerWorld
                let span: ClosedRange<Double> = MinimumSpan.widened(low: Double(seed.lo) / C.heightsPerWorld,
                                                                    high: Double(seed.hi) / C.heightsPerWorld,
                                                                    minimumLength: C.socketMinimum)
                return try Mesh.capsule(from: Vec3(x, span.lowerBound, C.backZ), to: Vec3(x, span.upperBound, C.backZ),
                                        radius: C.socketRadius, segments: detail.capsuleSegments)
            }
            runs.append(VertexCodeRun(count: post, code: index + 1))
        }
        return runs
    }

    /// The runs of the thorns part of `level` at `detail`: per thorn t in level order one run of its band's count
    /// with code t + 1.
    ///
    /// - Throws: `.codes(part: "thorns 0")` for no thorn, more thorns than the scale holds, a thorn naming no seed or a
    ///   refused band.
    /// - Complexity: O(thorns · bevel segments²). Deterministic.
    public static func thornRuns(level: StandingWaveGardenLevel,
                                 detail: GardenSceneDetail) throws(GardenLookError) -> [VertexCodeRun] {
        typealias C = StandingWaveGardenSceneCompiler
        let name: String = "\(GardenPartKind.thorns.rawValue) 0"
        guard !level.thorns.isEmpty, level.thorns.count < thornScale else { throw .codes(part: name) }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(level.thorns.count)
        for (index, thorn) in level.thorns.enumerated() {
            guard thorn.seed >= 0, thorn.seed < level.seeds.count else { throw .codes(part: name) }
            let band: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                let span: ClosedRange<Double> = MinimumSpan.widened(low: Double(thorn.lo) / C.heightsPerWorld,
                                                                    high: Double(thorn.hi) / C.heightsPerWorld,
                                                                    minimumLength: C.thornMinimum)
                let size: Vec3 = Vec3(C.thornWidth, span.upperBound - span.lowerBound, C.thornDepth)
                return try Mesh.bevelledBox(size: size, radius: C.thornBevel, segments: detail.bevelSegments)
            }
            runs.append(VertexCodeRun(count: band, code: index + 1))
        }
        return runs
    }

    // MARK: Coded parts

    /// The detail row of `snapshot`: `GardenSceneDetail.table[detailTier]`, the tier clamped into the table.
    ///
    /// Cost: O(1). Deterministic.
    static func detail(_ snapshot: GardenSceneSnapshot) -> GardenSceneDetail {
        let row: Int = min(max(snapshot.detailTier, 0), GardenSceneDetail.table.count - 1)
        return GardenSceneDetail.table[row]
    }

    /// The drawable copy of `part` (see the file header): frame, membrane, seeds, sockets and thorns coded by their
    /// runs and scales; nil for a wall part (drawn from its own mesh, one class).
    ///
    /// - Parameters:
    ///   - part: A part of `snapshot`.
    ///   - snapshot: The snapshot compiled from `level`; its detail row is `GardenSceneDetail.table[detailTier]`, a
    ///     membrane reads its record `beds[index]`, the seeds part the records' heights.
    ///   - level: The checked level.
    /// - Throws: `.codes(part: "<kind> <index>")` for an index outside the level or the records, run totals that
    ///   differ from the vertex count, a refused shape or a refused `VertexCode` call.
    /// - Complexity: O(part vertices) plus the reference shapes. Deterministic.
    public static func coded(_ part: GardenScenePart, snapshot: GardenSceneSnapshot,
                             level: StandingWaveGardenLevel) throws(GardenLookError) -> Mesh? {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let row: GardenSceneDetail = detail(snapshot)
        let runs: [VertexCodeRun]
        let scale: Int
        do throws(GardenLookError) {
            switch part.kind {
            case .wall:
                return nil
            case .frame:
                runs = try frameRuns(level: level, detail: row)
                scale = frameScale
            case .membrane:
                guard part.index >= 0, part.index < snapshot.beds.count, part.index < level.beds.count else {
                    throw .codes(part: name)
                }
                let record: GardenBedRecord = snapshot.beds[part.index]
                let source: StandingWaveGardenLevel.Bed = level.beds[part.index]
                let bed: GardenBed = GardenBed(left: record.left, right: record.right, mode: record.mode,
                                               amplitude: source.amplitude)
                runs = try membraneRuns(bed: bed, index: part.index, modeAdjustable: source.isAdjustable,
                                        detail: row)
                scale = membraneScale
            case .seeds:
                var heights: [Int] = []
                heights.reserveCapacity(snapshot.seeds.count)
                for record in snapshot.seeds { heights.append(record.height) }
                runs = try seedRuns(level: level, heights: heights, detail: row)
                scale = seedScale
            case .sockets:
                runs = try socketRuns(level: level, detail: row)
                scale = socketScale
            case .thorns:
                runs = try thornRuns(level: level, detail: row)
                scale = thornScale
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

    /// Every part of `snapshot` ready to draw: frame, membrane, seeds, sockets and thorns parts coded
    /// (``coded(_:snapshot:level:)``), the walls unchanged.
    ///
    /// A part that cannot be coded keeps its mesh with uv.x = 0 on every vertex (`VertexCode.uncoded`: code 0, the
    /// posts, the strip, or the quiet metal class of seeds, sockets and thorns) and `reason` is the first failure's
    /// description (for example `codes(part: "seeds 0")`); nil when every part was coded. Every other part is
    /// unaffected.
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(Σ part vertices). Deterministic.
    public static func codedParts(_ snapshot: GardenSceneSnapshot,
                                  level: StandingWaveGardenLevel) -> (parts: [GardenScenePart], reason: String?) {
        var parts: [GardenScenePart] = []
        var reason: String?
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let mesh: Mesh
            do throws(GardenLookError) {
                mesh = try coded(part, snapshot: snapshot, level: level) ?? part.mesh
            } catch {
                mesh = VertexCode.uncoded(part.mesh)
                if reason == nil {
                    reason = String(describing: error)
                }
            }
            parts.append(GardenScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh))
        }
        return (parts, reason)
    }

    // MARK: Helpers

    /// The vertex count of the mesh `make` builds; a `MeshError` becomes `.codes(part: name)`.
    ///
    /// Cost: the build. Deterministic when `make` is.
    static func vertices(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(GardenLookError) -> Int {
        do throws(MeshError) {
            return try make().positions.count
        } catch {
            throw .codes(part: name)
        }
    }
}

/// The state uniforms of a snapshot (research D2): the core's truth as recorded in the snapshot, so a setting change
/// changes these values and no sockets or thorns mesh (FR-R03G1005-004).
///
/// Range: `heights` one array per bed record, each length + 1 ≤ 97 floats (integers −64 … 64, exact in Float, 0 at
/// both walls); `lefts` one float per bed record; `placed` and `snagged` exactly 12 floats each 0 or 1, zero beyond the
/// counts; `wallAdjustable` one flag per wall record, `modeAdjustable` one per bed record. Cost: computed once per
/// snapshot, O(Σ bed lengths + seeds + thorns + walls). Deterministic.
public struct GardenStateUniforms: Sendable, Equatable {
    /// The seed slots (`float u_placed[12]`): 12, the most seeds of a level.
    public static let maxSeeds: Int = 12
    /// The thorn slots (`float u_snagged[12]`): 12, the most thorns of a level.
    public static let maxThorns: Int = 12
    /// The height slots of one bed (`float u_heights[97]`): 97, the cell points of the widest bed (width 96).
    public static let maxHeights: Int = 97

    /// Per bed record b (left to right) its exact cell heights `StandingWaveGardenField.profile` of the record's bed
    /// (length + 1 values, 0 at both walls, exact in Float), cut at 97.
    public let heights: [[Float]]
    /// Per bed record b its left wall in cells (exact in Float).
    public let lefts: [Float]
    /// Per seed record s in level order, 1 when it lies in its socket (`inSocket`), else 0; 0 beyond the seeds;
    /// exactly 12.
    public let placed: [Float]
    /// Per thorn record t in level order, 1 when it is snagged, else 0; 0 beyond the thorns; exactly 12.
    public let snagged: [Float]
    /// Whether the judgement is "solved".
    public let solved: Bool
    /// The palette the drawing shows (from the curriculum entry; the level has none).
    public let palette: GardenPalette
    /// The variety the drawing applies (from the curriculum entry; `.neutral` outside the curriculum).
    public let variety: GardenVariety
    /// The number of seeds coded in the seeds and sockets parts: min(seeds, 12).
    public let seedCount: Int
    /// The number of thorn bands coded in the thorns part: min(thorns, 12).
    public let thornCount: Int
    /// Per wall record in level order whether it may move (an adjustable wall is pale glass, a lock metal).
    public let wallAdjustable: [Bool]
    /// Per bed record in level order whether its mode may change (its mode marks pale glass, else metal).
    public let modeAdjustable: [Bool]

    /// The uniforms of `snapshot` (see the type's documentation and the file header).
    ///
    /// - Parameters:
    ///   - snapshot: A compiled snapshot (its records are the core's truth).
    ///   - palette: The palette of the curriculum entry (`GardenPalette(name: entry.palette)`); meadow by default.
    ///   - variety: The variety of the curriculum entry (`GardenVariety(entry:)`); `.neutral` by default.
    /// - Complexity: O(Σ bed lengths + seeds + thorns + walls). Deterministic; never traps (records beyond the rules
    ///   maxima are ignored, a bed longer than 96 cells is cut at 97 heights).
    public init(snapshot: GardenSceneSnapshot, palette: GardenPalette = .meadow, variety: GardenVariety = .neutral) {
        var heights: [[Float]] = []
        var lefts: [Float] = []
        heights.reserveCapacity(snapshot.beds.count)
        lefts.reserveCapacity(snapshot.beds.count)
        var modes: [Bool] = []
        modes.reserveCapacity(snapshot.beds.count)
        for record in snapshot.beds {
            let bed: GardenBed = GardenBed(left: record.left, right: record.right, mode: record.mode,
                                           amplitude: record.amplitude)
            var profile: [Float] = []
            profile.reserveCapacity(min(max(bed.length + 1, 0), GardenStateUniforms.maxHeights))
            for value in StandingWaveGardenField.profile(bed) where profile.count < GardenStateUniforms.maxHeights {
                profile.append(Float(value))
            }
            heights.append(profile)
            lefts.append(Float(record.left))
            modes.append(record.modeAdjustable)
        }
        var placed: [Float] = Array(repeating: 0, count: GardenStateUniforms.maxSeeds)
        for (index, record) in snapshot.seeds.enumerated()
        where index < GardenStateUniforms.maxSeeds && record.inSocket {
            placed[index] = 1
        }
        var snagged: [Float] = Array(repeating: 0, count: GardenStateUniforms.maxThorns)
        for (index, record) in snapshot.thorns.enumerated()
        where index < GardenStateUniforms.maxThorns && record.snagged {
            snagged[index] = 1
        }
        var walls: [Bool] = []
        walls.reserveCapacity(snapshot.walls.count)
        for record in snapshot.walls { walls.append(record.adjustable) }
        self.heights = heights
        self.lefts = lefts
        self.placed = placed
        self.snagged = snagged
        self.solved = snapshot.judgement == "solved"
        self.palette = palette
        self.variety = variety
        self.seedCount = min(snapshot.seeds.count, GardenStateUniforms.maxSeeds)
        self.thornCount = min(snapshot.thorns.count, GardenStateUniforms.maxThorns)
        self.wallAdjustable = walls
        self.modeAdjustable = modes
    }

    /// The bed uniform of bed record `bed` (`vec2 u_bed`): its left wall and its length (heights − 1), in cells;
    /// (0, 0) for a bed outside the records.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func bed(_ bed: Int) -> SIMD2<Float> {
        guard bed >= 0, bed < heights.count, bed < lefts.count else { return SIMD2<Float>(0, 0) }
        return SIMD2<Float>(lefts[bed], Float(max(heights[bed].count - 1, 0)))
    }

    /// η of bed record `bed` at world x: ``GardenPartCodes/eta(x:heights:left:)`` over `heights[bed]` and
    /// `lefts[bed]`; 0 for a bed outside the records.
    ///
    /// Range: any x and integer. Cost: O(heights) for the widening. Deterministic.
    public func eta(x: Double, bed: Int) -> Double {
        guard bed >= 0, bed < heights.count, bed < lefts.count else { return 0 }
        return GardenPartCodes.eta(x: x, heights: heights[bed], left: lefts[bed])
    }

    /// Whether wall record `wall` may move; false for a wall outside the records (a lock, drawn as metal).
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func wallTurns(_ wall: Int) -> Bool {
        wall >= 0 && wall < wallAdjustable.count && wallAdjustable[wall]
    }

    /// Whether the mode of bed record `bed` may change; false for a bed outside the records (fixed marks, metal).
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func modeTurns(_ bed: Int) -> Bool {
        bed >= 0 && bed < modeAdjustable.count && modeAdjustable[bed]
    }
}
