// WeavePartCodes — feature R03-G18-05 T-R03G1805-013, 017 (agent A) (FR-R03G1805-002, 003, 004, 007, 011;
// data-model.md; research D1, D2; contract
// specs/r03-g18-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of the weave: the
// part code of every source and shells vertex and the state uniforms of a snapshot. Drawing never feeds back into the
// rules.
//
// Part codes follow from the merge order of `WavefrontWeaverSceneCompiler` at the snapshot's detail row, never from
// positions, through the shared `VertexCode` at scale 16 (uv.x = code ÷ 16; positions, normals, indices and uv.y are
// kept):
// - source k: 0 for the body, 1 for the oscillator, 2 for the hand; each run length is the vertex count of the piece
//   built by the compiler's own builder (`bodyMesh`, `oscillatorMesh`, `handMesh`), so no builder's count formula is
//   repeated here;
// - shells k: i for the i-th drawn radius of the compiler's `crestShell`, 6 vertices per facet point (a capped
//   extrusion of n points has n + n cap and 4 n side vertices). `crestShell` needs the lattice size and the wave
//   number, which the snapshot does not hold, so the level comes beside it (analyze A23);
// - ground, rocks, marks and nodes: not coded (nil); their fragments find their state by cell.
// A total other than the part's vertex count, an index without a source record, a refused builder or a
// `VertexCodeError` is `WeaveLookError.codes(part:)`; `coded(_:snapshot:level:)` then returns the part with code 0 on
// every vertex.
//
// State uniforms: intensities, sources, shell radii, mark states and judgement come from the snapshot's records, the
// cells of targets and forbidden cells from the level in the same order (research D2). No arrival, intensity or
// judgement is computed, no records text is parsed, and the far-to-near order is the shared
// `SphereFraming.farToNear`. Nothing here reads time, randomness, GPU state or UIKit.
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource
import WavefrontWeaverCore

/// The part coding rules: runs by R03-G18-04's merge order and the shared builders' vertex counts (research D1).
///
/// Range: parts of a snapshot compiled from the level given. Cost: per function. Deterministic: pure functions.
public enum WeavePartCodes {
    /// The number of codes of the shared `VertexCode`: 16 (codes 0 … 5 are used; a power of two, so code ÷ 16 is
    /// exact in Float).
    public static let scale: Int = 16
    /// The most drawn radii of one source: 6, also the unit of the pulse position (research D9).
    public static let maxRadii: Int = 6

    /// The code of a source's body.
    static let bodyCode: Int = 0
    /// The code of a source's oscillator ring.
    static let oscillatorCode: Int = 1
    /// The code of a source's hand.
    static let handCode: Int = 2
    /// The vertices of a facet slab per facet point: one on each cap and four on the side face.
    static let verticesPerFacetPoint: Int = 6

    /// The code runs of `part` in vertex order: source body 0, oscillator 1, hand 2; shells radius i; nil for the
    /// other kinds. `level` (the snapshot's fingerprint) gives the lattice size and wave number that `crestShell`
    /// needs.
    ///
    /// Range: `part` of `snapshot`, `snapshot` compiled from `level`; 3 runs or 1 … 6.
    /// - Throws: `.codes(part:)` ("source 1", "shells 0") when the runs' total differs from the part's vertex count,
    ///   the part's index has no source record, no radius or more than 6 are drawn, or a piece cannot be built.
    /// - Complexity: O(facets) for a shells part; one build of the three pieces for a source part. Deterministic.
    public static func runs(_ part: WavefrontScenePart, snapshot: WavefrontSceneSnapshot,
                            level: WavefrontWeaverLevel) throws(WeaveLookError) -> [VertexCodeRun]? {
        guard part.kind == .source || part.kind == .shells else { return nil }
        let name: String = partName(part)
        guard snapshot.sources.indices.contains(part.index) else { throw .codes(part: name) }
        let record: WavefrontSourceRecord = snapshot.sources[part.index]
        let runs: [VertexCodeRun]
        if part.kind == .source {
            runs = try sourceRuns(record, detail: detailRow(snapshot), level: level, name: name)
        } else {
            runs = shellRuns(record, level: level)
            guard !runs.isEmpty, runs.count <= maxRadii else { throw .codes(part: name) }
        }
        var total: Int = 0
        for run in runs { total += run.count }
        guard total == part.mesh.positions.count else { throw .codes(part: name) }
        return runs
    }

    /// The drawn copy: coded parts through `VertexCode.coded`, the other kinds as compiled; a refused part is
    /// `VertexCode.uncoded` (code 0 on every vertex) with its reason.
    ///
    /// Range: as `runs(_:snapshot:level:)`; never throws; `reason` is nil unless the part was refused.
    /// Cost: O(vertices). Deterministic.
    public static func coded(_ part: WavefrontScenePart, snapshot: WavefrontSceneSnapshot,
                             level: WavefrontWeaverLevel) -> (mesh: Mesh, reason: WeaveLookError?) {
        let found: [VertexCodeRun]?
        do throws(WeaveLookError) {
            found = try runs(part, snapshot: snapshot, level: level)
        } catch {
            return (mesh: VertexCode.uncoded(part.mesh), reason: error)
        }
        guard let found else { return (mesh: part.mesh, reason: nil) }
        do throws(VertexCodeError) {
            return (mesh: try VertexCode.coded(part.mesh, runs: found, scale: scale), reason: nil)
        } catch {
            return (mesh: VertexCode.uncoded(part.mesh), reason: .codes(part: partName(part)))
        }
    }

    /// The name of `part` in a refusal: "<kind> <index>". Cost: O(1). Deterministic.
    static func partName(_ part: WavefrontScenePart) -> String {
        "\(part.kind.rawValue) \(part.index)"
    }

    /// The snapshot's detail row, clamped into the table. Cost: O(1). Deterministic.
    static func detailRow(_ snapshot: WavefrontSceneSnapshot) -> WavefrontSceneDetail {
        let last: Int = WavefrontSceneDetail.table.count - 1
        return WavefrontSceneDetail.table[min(max(snapshot.detailTier, 0), last)]
    }

    /// The three runs of a source part, counted on the pieces the compiler merges, in its merge order.
    ///
    /// - Throws: `.codes(part: name)` for a refused piece. Cost: one build of the three pieces. Deterministic.
    static func sourceRuns(_ record: WavefrontSourceRecord, detail: WavefrontSceneDetail, level: WavefrontWeaverLevel,
                           name: String) throws(WeaveLookError) -> [VertexCodeRun] {
        typealias Compiler = WavefrontWeaverSceneCompiler
        let centre: Vec3 = Compiler.cellCentre(level, record.cell)
        do throws(MeshError) {
            let body: Mesh = try Compiler.bodyMesh(centre: centre, anchored: record.anchored, detail: detail)
            let ring: Mesh = try Compiler.oscillatorMesh(centre: centre, phase: record.phase, detail: detail)
            let hand: Mesh = try Compiler.handMesh(centre: centre, phase: record.phase, locked: record.locked,
                                                   detail: detail)
            return [VertexCodeRun(count: body.positions.count, code: bodyCode),
                    VertexCodeRun(count: ring.positions.count, code: oscillatorCode),
                    VertexCodeRun(count: hand.positions.count, code: handCode)]
        } catch {
            throw .codes(part: name)
        }
    }

    /// One run per drawn radius of the source's crest shell, inner radius first; empty without a kept facet.
    /// Cost: O(facets). Deterministic (integers only).
    static func shellRuns(_ record: WavefrontSourceRecord, level: WavefrontWeaverLevel) -> [VertexCodeRun] {
        let shell: WavefrontCrestShell = WavefrontWeaverSceneCompiler.crestShell(
            size: level.latticeSize, waveNumber: level.waveNumber, cell: record.cell, phase: record.phase)
        var runs: [VertexCodeRun] = []
        for (radius, facets) in shell.facets.enumerated() {
            var points: Int = 0
            for facet in facets { points += facet.points.count }
            runs.append(VertexCodeRun(count: verticesPerFacetPoint * points, code: radius))
        }
        return runs
    }
}

/// The state uniforms of one snapshot (research D2).
///
/// Range: a snapshot and the level of the same fingerprint; at most 64 cells and 4 sources. Cost: derived once per
/// snapshot. Deterministic: a plain value.
public struct WeaveStateUniforms: Sendable, Equatable {
    /// The length of the uploaded field and mark arrays: the most cells of a level, 64.
    static let uploadCount: Int = WavefrontWeaverLevel.maxCells

    /// (sizeX, sizeY, sizeZ, source count).
    public let lattice: SIMD4<Double>
    /// Every cell's interference value v = I ÷ 8n in cells order, x fastest (2 … 64 values, each −1 … 1; 1 exactly on
    /// the nodes).
    public let field: [Double]
    /// Every cell's mark code in cells order: 0 none, 1 lit target, 2 dark target, 3 quiet forbidden, 4 burning
    /// forbidden.
    public let marks: [Int]
    /// Per source (hue step, phase, 1 when anchored, 1 when locked).
    public let sources: [SIMD4<Double>]
    /// Per source its cell's world centre.
    public let centres: [SIMD3<Double>]
    /// Per source its drawn radius count, 0 … 6.
    public let radii: [Int]
    /// True exactly when the judgement text is "woven".
    public let woven: Bool
    /// The palette of the backdrop.
    public let palette: WeavePalette
    /// The checked variety values.
    public let variety: WeaveVariety

    /// The uniforms of `snapshot`; `level` (the same fingerprint) gives the target and forbidden cells, whose states
    /// the snapshot records hold in the same order. The drawing refuses another fingerprint before it calls this.
    ///
    /// Range: never traps; a mark whose cell lies outside the lattice is left out. Cost: O(cells + records).
    /// Deterministic.
    public init(snapshot: WavefrontSceneSnapshot, level: WavefrontWeaverLevel, palette: WeavePalette,
                variety: WeaveVariety) {
        let size: GridPoint = level.latticeSize
        let count: Int = snapshot.sources.count
        self.lattice = SIMD4<Double>(Double(size.x), Double(size.y), Double(size.z), Double(count))
        let largest: Double = Double(max(WavefrontWeaverLevel.scale * count, 1))
        var field: [Double] = []
        field.reserveCapacity(snapshot.intensities.count)
        for intensity in snapshot.intensities { field.append(Double(intensity) / largest) }
        self.field = field
        var marks: [Int] = Array(repeating: 0, count: field.count)
        let states: [WeaveMarkState] = snapshot.targets + snapshot.forbidden
        let cells: [[Int]] = level.targetCells + level.forbiddenCells
        for (cell, state) in zip(cells, states) {
            guard let index = level.cellIndex(WavefrontWeaverSceneCompiler.gridPoint(cell)), index < marks.count else {
                continue
            }
            marks[index] = WeaveStateUniforms.markCode(state)
        }
        self.marks = marks
        var sources: [SIMD4<Double>] = []
        var centres: [SIMD3<Double>] = []
        for record in snapshot.sources {
            sources.append(SIMD4<Double>(Double(WeaveShading.hueStep(source: record.source)), Double(record.phase),
                                         record.anchored ? 1 : 0, record.locked ? 1 : 0))
            let centre: Vec3 = WavefrontWeaverSceneCompiler.cellCentre(level, record.cell)
            centres.append(SIMD3<Double>(centre.x, centre.y, centre.z))
        }
        self.sources = sources
        self.centres = centres
        var radii: [Int] = Array(repeating: 0, count: count)
        for record in snapshot.shells where radii.indices.contains(record.source) {
            radii[record.source] = record.radii.count
        }
        self.radii = radii
        self.woven = snapshot.judgement == WeaveJudgement.woven.canonicalText
        self.palette = palette
        self.variety = variety
    }

    /// The flat float arrays `u_field` and `u_marks`, 64 values each through `UniformArrayPadding.padded(_:count:)`
    /// (zeros past the last cell).
    ///
    /// Range: exactly these two keys. Cost: O(64). Deterministic: each value is rounded once.
    public var uploads: [String: [Float]] {
        var values: [Float] = []
        for value in field { values.append(Float(value)) }
        var codes: [Float] = []
        for code in marks { codes.append(Float(code)) }
        return ["u_field": UniformArrayPadding.padded(values, count: WeaveStateUniforms.uploadCount),
                "u_marks": UniformArrayPadding.padded(codes, count: WeaveStateUniforms.uploadCount)]
    }

    /// The source indices of the shells parts far to near: `SphereFraming.farToNear` of `centres` (equal distances by
    /// source index), without the sources whose `radii` entry is 0 (they have no shells part).
    ///
    /// Range: any eye. Cost: O(n log n), n ≤ 4. Deterministic.
    public func shellOrder(eye: Vec3) -> [Int] {
        var points: [Vec3] = []
        for centre in centres { points.append(Vec3(centre.x, centre.y, centre.z)) }
        var order: [Int] = []
        for source in SphereFraming.farToNear(points, eye: eye) where radii[source] > 0 { order.append(source) }
        return order
    }

    /// The mark code of a record state: 1 lit, 2 dark, 3 quiet, 4 burning. Cost: O(1). Deterministic.
    static func markCode(_ state: WeaveMarkState) -> Int {
        switch state {
        case .lit: return 1
        case .dark: return 2
        case .quiet: return 3
        case .burning: return 4
        }
    }

    /// The mark code of `cell`; 0 for a cell outside the lattice. Cost: O(1). Deterministic.
    func mark(at cell: GridPoint) -> Int {
        let size: GridPoint = GridPoint(x: Int(lattice.x), y: Int(lattice.y), z: Int(lattice.z))
        guard cell.isInside(size: size) else { return 0 }
        let index: Int = cell.x + size.x * (cell.y + size.y * cell.z)
        return index < marks.count ? marks[index] : 0
    }
}
