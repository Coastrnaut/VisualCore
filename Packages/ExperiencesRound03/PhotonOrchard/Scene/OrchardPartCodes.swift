// OrchardPartCodes — feature R03-G17-05 T-R03G1705-022, 026 (agent B) (FR-R03G1705-003 … 006; data-model.md
// §OrchardPartCodes, §OrchardBeamKnots, §OrchardStateUniforms; research D1, D2, D4, D15; contract
// specs/r03-g17-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look reads from a snapshot: the
// part code of every emitters, fruits, prism and flares vertex, the drawn copy of a beam, the split of a prism into
// body and pointer, the far-to-near order of the bodies, each beam's knot table and the state uniforms. Pure CPU truth
// from the snapshot's records and meshes; nothing is traced or judged here and drawing never feeds back.
//
// Part codes (research D1) follow from R03-G17-04's merge order and the shared builders' vertex counts at the
// snapshot's detail row, never from positions, through the shared `VertexCode` at scale 16:
// - emitters: per emitter e the lantern, 6 (2b + 2)² − 4 vertices, code 2e, then badge and marks, code 2e + 1;
// - fruits: per fruit i the crystal, 4 · 3² + 1 = 37 vertices, code 2i, then badge and marks, code 2i + 1;
// - prism: the body, 18 vertices, code 0, then the pointer, code 1 (a sphere 4s² + 1, or a bevelled cube when pinned);
// - flares: the j-th reached fruit's crown, 6 · 6 (2a + 2) vertices, code j;
// a badge is a flat prism of 6 vertices per outline point and `marks` spheres. A total that differs from the part's
// vertex count, an index outside the snapshot or any `VertexCodeError` is `.codes(part:)`. Ground and foliage are drawn
// as compiled. A beam carries no code; its two caps are re-marked by `VertexCode.cappedTube`, so uv.y is the arc
// fraction at every vertex.
//
// Knots (research D4): with p bends, K elbow samples and n tube sides a beam's tube has m = 2 + p (K + 1) rings of
// n + 1 vertices and two caps; bend j enters at ring 1 + j (K + 1) and leaves at ring 1 + j (K + 1) + K, and uv.y there
// is the chord-length fraction the builder wrote. A beam part of another vertex count is `.knots(beam:)`: its rings
// cannot be told from its caps, so its copy gets uv.y 1 everywhere and its table is `OrchardBeamKnots.failed(hue:)`,
// which draws all of it as the end of a lost beam (at most 0.25).
import PhotonOrchardCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource

/// The part coding rules: runs by R03-G17-04's merge order and the shared builders' vertex counts (research D1).
///
/// Range: parts of a snapshot compiled from the level given. Cost: per function. Deterministic: pure functions.
public enum OrchardPartCodes {
    /// The number of codes of the shared `VertexCode`: 16 (codes 0 … 11 are used).
    public static let scale: Int = 16
    /// The code of a prism's pointer: 1 (its body is 0).
    static let pointerCode: Int = 1
    /// The vertices of a prism body, a flat prism of 3 outline points: 18.
    static let bodyVertices: Int = 18

    /// The code runs of `part` at the snapshot's detail row (emitters: lantern 2e, badge and marks 2e + 1; fruits:
    /// crystal 2i, badge and marks 2i + 1; prism: body 0, pointer 1; flares: crown j), nil for ground, foliage and beam
    /// parts.
    ///
    /// - Throws: `.codes(part:)` when the runs' total differs from the part's vertex count or the part names an object
    ///   the snapshot does not hold.
    /// - Complexity: O(objects). Deterministic.
    public static func runs(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel)
        throws(OrchardLookError) -> [VertexCodeRun]? {
        let detail: PhotonSceneDetail = detailRow(snapshot)
        var runs: [VertexCodeRun] = []
        switch part.kind {
        case .ground, .foliage, .beam:
            return nil
        case .emitters:
            let lantern: Int = cubeVertices(detail)
            for (emitter, hue) in level.emitterHues.enumerated() {
                runs.append(VertexCodeRun(count: lantern, code: 2 * emitter))
                runs.append(VertexCodeRun(count: badgeVertices(hue: hue, detail: detail), code: 2 * emitter + 1))
            }
        case .fruits:
            let crystal: Int = sphereVertices(PhotonOrchardSceneCompiler.crystalSegments)
            for (index, fruit) in snapshot.fruits.enumerated() {
                runs.append(VertexCodeRun(count: crystal, code: 2 * index))
                runs.append(VertexCodeRun(count: badgeVertices(hue: fruit.target, detail: detail), code: 2 * index + 1))
            }
        case .prism:
            guard part.index >= 0, part.index < snapshot.prisms.count else { throw .codes(part: name(part)) }
            let pinned: Bool = snapshot.prisms[part.index].pinned
            runs.append(VertexCodeRun(count: bodyVertices, code: 0))
            runs.append(VertexCodeRun(count: pinned ? cubeVertices(detail) : sphereVertices(detail.sphereSegments),
                                      code: pointerCode))
        case .flares:
            let sectors: Int = PhotonOrchardSceneCompiler.crownSectors
            let crown: Int = sectors * 6 * (2 * detail.crownSteps + 2)
            for fruit in snapshot.fruits where fruit.state != .dark {
                runs.append(VertexCodeRun(count: crown, code: runs.count))
            }
        }
        var total: Int = 0
        for run in runs { total += run.count }
        guard total == part.mesh.positions.count else { throw .codes(part: name(part)) }
        return runs
    }

    /// The drawn copy of `part`: a coded part through `VertexCode.coded(_:runs:scale: 16)`; a beam part with its two
    /// caps re-marked by `VertexCode.cappedTube` (uv.y 0 and 1, start 0, the row's tube sides, m points), so uv.y is
    /// the arc fraction at every vertex; ground and foliage as compiled. A refused coded part is `VertexCode.uncoded`
    /// with `.codes(part:)`. A beam part whose vertex count is not (m + 2)(n + 1) gets uv.y 1 at every vertex with
    /// `.knots(beam:)`: its rings cannot be told from its caps, so all of it is drawn as the end of a lost beam
    /// (at most 0.25).
    ///
    /// Range: any part; `reason` nil when the copy is as intended. Cost: O(vertices). Deterministic.
    public static func coded(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel)
        -> (mesh: Mesh, reason: OrchardLookError?) {
        if part.kind == .beam { return beamCopy(part, snapshot: snapshot) }
        do {
            guard let runs = try runs(part, snapshot: snapshot, level: level) else { return (part.mesh, nil) }
            return (try VertexCode.coded(part.mesh, runs: runs, scale: scale), nil)
        } catch {
            return (VertexCode.uncoded(part.mesh), .codes(part: name(part)))
        }
    }

    // MARK: Counts

    /// The part's name in a `.codes(part:)` refusal: "prism <k>", else the kind ("emitters", "fruits", "flares").
    /// Cost: O(1). Deterministic.
    static func name(_ part: PhotonScenePart) -> String {
        part.kind == .prism ? "prism \(part.index)" : part.kind.rawValue
    }

    /// The snapshot's detail row, clamped into the table. Cost: O(1). Deterministic.
    static func detailRow(_ snapshot: PhotonSceneSnapshot) -> PhotonSceneDetail {
        PhotonSceneDetail.table[min(max(snapshot.detailTier, 0), PhotonSceneDetail.table.count - 1)]
    }

    /// The vertices of `Mesh.bevelledBox` at the row's b bevel segments: 6 (2b + 2)² − 4. Cost: O(1). Deterministic.
    static func cubeVertices(_ detail: PhotonSceneDetail) -> Int {
        let side: Int = 2 * detail.bevelSegments + 2
        return 6 * side * side - 4
    }

    /// The vertices of `Mesh.sphere` with s `segments`: 4 s² + 1. Cost: O(1). Deterministic.
    static func sphereVertices(_ segments: Int) -> Int {
        4 * segments * segments + 1
    }

    /// The vertices of the badge and marks of `hue`: 6 per point of the shared glyph outline and one sphere per mark; 0
    /// for a refused outline (cannot fire; the run is then refused). Cost: O(12). Deterministic.
    static func badgeVertices(hue: Int, detail: PhotonSceneDetail) -> Int {
        let glyph: HueGlyph = HueStep(wrapping: hue).glyph
        let radius: Double = PhotonOrchardSceneCompiler.badgeRadius
        guard let outline = try? MeshOutline.hueGlyph(glyph, circumradius: radius) else { return 0 }
        return 6 * outline.count + glyph.marks * sphereVertices(detail.sphereSegments)
    }

    // MARK: Beams

    /// The drawn copy of a beam part (see ``coded(_:snapshot:level:)``). Cost: O(vertices). Deterministic.
    static func beamCopy(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot)
        -> (mesh: Mesh, reason: OrchardLookError?) {
        do {
            let points: Int = try tubePoints(part, beam: part.index, snapshot: snapshot)
            let sides: Int = detailRow(snapshot).tubeSides
            return (try VertexCode.cappedTube(part.mesh, start: 0, points: points, sides: sides), nil)
        } catch {
            var mesh: Mesh = part.mesh
            for vertex in mesh.uvs.indices { mesh.uvs[vertex].y = 1 }
            return (mesh, .knots(beam: part.index))
        }
    }

    /// The rings m = 2 + p (K + 1) of the tube of beam record `beam` with p bends at the snapshot's detail row.
    ///
    /// - Throws: `.knots(beam:)` for a beam without a record, or a mesh that does not hold (m + 2)(n + 1) vertices with
    ///   a uv each.
    /// - Complexity: O(1). Deterministic.
    static func tubePoints(_ part: PhotonScenePart, beam: Int, snapshot: PhotonSceneSnapshot)
        throws(OrchardLookError) -> Int {
        guard beam >= 0, beam < snapshot.beams.count else { throw .knots(beam: beam) }
        let detail: PhotonSceneDetail = detailRow(snapshot)
        let points: Int = 2 + snapshot.beams[beam].bends.count * (detail.elbowSamples + 1)
        let vertices: Int = (points + 2) * (detail.tubeSides + 1)
        guard part.mesh.positions.count == vertices, part.mesh.uvs.count == vertices else { throw .knots(beam: beam) }
        return points
    }
}

extension OrchardPartCodes {
    /// A coded prism part split into its body (vertices 0 … 17) and its pointer (the rest), each keeping every vertex
    /// (`Mesh.subMesh(triangles:)`); an uncoded part is all body (nil pointer).
    ///
    /// Range: body and pointer triangles together are the part's, in order. Cost: O(triangles). Deterministic.
    public static func splitPrism(_ mesh: Mesh, coded: Bool) -> (body: Mesh, pointer: Mesh?) {
        guard coded else { return (mesh, nil) }
        var body: [Int] = []
        var pointer: [Int] = []
        for triangle in 0..<(mesh.indices.count / 3) {
            var inBody: Bool = true
            for corner in 0..<3 where Int(mesh.indices[3 * triangle + corner]) >= bodyVertices { inBody = false }
            if inBody { body.append(triangle) } else { pointer.append(triangle) }
        }
        return (mesh.subMesh(triangles: body), pointer.isEmpty ? nil : mesh.subMesh(triangles: pointer))
    }

    /// The prism indices in drawing order: `SphereFraming.farToNear` of the prisms' cell centres, which
    /// `PhotonOrchardSceneCompiler.cellCentre(_:_:)` places by the size of `level`.
    ///
    /// Range: every prism of the snapshot once. Cost: O(n log n). Deterministic.
    public static func bodyOrder(snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel, eye: Vec3) -> [Int] {
        var centres: [Vec3] = []
        centres.reserveCapacity(snapshot.prisms.count)
        for prism in snapshot.prisms { centres.append(PhotonOrchardSceneCompiler.cellCentre(level, prism.cell)) }
        return SphereFraming.farToNear(centres, eye: eye)
    }
}

/// The knot table of one beam (research D4): per bend (s_in, s_out, unreduced hue step entering, shift).
///
/// Range: fractions 0 … 1, rising along the beam; steps ≤ 99 by the rules. Cost: O(bends) to hold. Deterministic.
public struct OrchardBeamKnots: Sendable, Equatable {
    /// The most knots of a beam, the rules' prism limit: 8.
    static let limit: Int = PhotonOrchardLevel.maxPrisms
    /// The shortest elbow and last leg a division uses, as in the GLSL: 1e-6.
    static let shortest: Double = 1e-6

    /// At most 8 knots (the rules' bend limit); the curriculum uses at most 3.
    public let knots: [SIMD4<Double>]
    /// The emitter's hue step, the bend count, the last leg's start s_L (0 without a bend) and 1 when it arrives.
    public let beam: SIMD4<Double>

    /// The knot table of beam record `index`.
    ///
    /// - Throws: `.knots(beam:)` when the snapshot holds no such beam, the beam part's vertex count is not
    ///   (m + 2)(n + 1), or the record bends at a prism the snapshot does not hold or more than 8 times.
    /// - Complexity: O(parts + bends). Deterministic.
    public init(index: Int, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel) throws(OrchardLookError) {
        guard index >= 0, index < level.emitterHues.count,
              let part = snapshot.parts.first(where: { $0.kind == .beam && $0.index == index }) else {
            throw .knots(beam: index)
        }
        _ = try OrchardPartCodes.tubePoints(part, beam: index, snapshot: snapshot)
        let record: PhotonBeamRecord = snapshot.beams[index]
        guard record.bends.count <= OrchardBeamKnots.limit else { throw .knots(beam: index) }
        let detail: PhotonSceneDetail = OrchardPartCodes.detailRow(snapshot)
        let width: Int = detail.tubeSides + 1
        let hue: Int = level.emitterHues[index]
        var step: Int = hue
        var knots: [SIMD4<Double>] = []
        knots.reserveCapacity(record.bends.count)
        for (bend, prism) in record.bends.enumerated() {
            guard prism >= 0, prism < snapshot.prisms.count else { throw .knots(beam: index) }
            let shift: Int = snapshot.prisms[prism].shift
            let ring: Int = 1 + bend * (detail.elbowSamples + 1)
            knots.append(SIMD4<Double>(part.mesh.uvs[ring * width].y,
                                       part.mesh.uvs[(ring + detail.elbowSamples) * width].y,
                                       Double(step), Double(shift)))
            step += shift
        }
        self.init(knots: knots, beam: SIMD4<Double>(Double(hue), Double(knots.count), knots.last?.y ?? 0,
                                                    record.end.isLost ? 0 : 1))
    }

    /// A table of the given values, unchecked. Cost: O(1). Deterministic.
    init(knots: [SIMD4<Double>], beam: SIMD4<Double>) {
        self.knots = knots
        self.beam = beam
    }

    /// The fail-closed table of a beam whose knots were refused: no knots and beam (hue, 0, 0, 0), a lost beam without
    /// a sweep. With the drawn copy's uv.y of 1 (`OrchardPartCodes.coded`) the whole tube shows its end: tailLevel of
    /// the core, capped at 0.25. Cost: O(1). Deterministic.
    public static func failed(hue: Int) -> OrchardBeamKnots {
        OrchardBeamKnots(knots: [], beam: SIMD4<Double>(Double(hue), 0, 0, 0))
    }

    /// The unreduced hue step at arc fraction s (a fraction inside a sweep): the entering step up to s_in, linear to
    /// step + shift at s_out, constant between bends; a zero-length interval takes the outgoing step.
    ///
    /// Range: any s. Cost: O(knots). Deterministic.
    public func step(at s: Double) -> Double {
        var step: Double = beam.x
        for knot in knots {
            if s >= knot.y {
                step = knot.z + knot.w
            } else if s > knot.x {
                return knot.z + knot.w * min((s - knot.x) / max(knot.y - knot.x, OrchardBeamKnots.shortest), 1)
            } else {
                break
            }
        }
        return step
    }

    /// The fade factor f(s): 1, or linear to `tailLevel` along a lost beam's last leg (1 at s_L, `tailLevel` at 1).
    ///
    /// Range: any s; `tailLevel` … 1. Cost: O(1). Deterministic.
    public func fade(at s: Double, tailLevel: Double) -> Double {
        guard beam.w < 0.5, s > beam.z else { return 1 }
        let along: Double = min((s - beam.z) / max(1 - beam.z, OrchardBeamKnots.shortest), 1)
        return 1 - (1 - tailLevel) * along
    }

    /// True where a lost beam's class is capped at 0.25 (s ≥ (s_L + 1) ÷ 2). Cost: O(1). Deterministic.
    public func capped(at s: Double) -> Bool {
        beam.w < 0.5 && s >= (beam.z + 1) / 2
    }
}

/// The state uniforms of one snapshot (research D2).
///
/// Range: per field, within the rules' maxima; records past a maximum are left out. Cost: computed once per snapshot.
/// Deterministic.
public struct OrchardStateUniforms: Sendable, Equatable {
    /// The hue 0 … 11 of each emitter, at most 4.
    public let emitters: [Double]
    /// Per fruit (target hue, 0 ripe / 1 dark / 2 bruised), at most 6.
    public let fruits: [SIMD2<Double>]
    /// Per reached fruit, in fruit order, (target hue, 0 full / 2 broken), at most 6.
    public let crowns: [SIMD2<Double>]
    /// Per prism (1 when entered, 1 when pinned, shift 0 … 11, the cell centre's y), at most 8.
    public let prisms: [SIMD4<Double>]
    /// One knot table per beam record, at most 4.
    public let beams: [OrchardBeamKnots]
    /// The entry counts (emitters, fruits, crowns, prisms).
    public let counts: SIMD4<Double>
    /// The first beam whose knots were refused (it holds `OrchardBeamKnots.failed(hue:)`), nil otherwise.
    public let knotReason: OrchardLookError?
    /// True exactly when the judgement text is "solved".
    public let solved: Bool
    /// The palette of the backdrop.
    public let palette: OrchardPalette
    /// The checked variety values.
    public let variety: OrchardVariety

    /// The uniforms of `snapshot` for `level` (whose fingerprint equals `snapshot.levelFingerprint`).
    /// Never throws: a refused knot table is replaced and named in `knotReason`; a level mismatch is the caller's
    /// `sceneReason`. Cost: O(records + bends). Deterministic.
    public init(snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel, palette: OrchardPalette,
                variety: OrchardVariety) {
        var emitters: [Double] = []
        for hue in level.emitterHues.prefix(PhotonOrchardLevel.maxEmitters) { emitters.append(Double(hue)) }
        var fruits: [SIMD2<Double>] = []
        var crowns: [SIMD2<Double>] = []
        for fruit in snapshot.fruits.prefix(PhotonOrchardLevel.maxFruits) {
            let state: Double
            switch fruit.state {
            case .ripe: state = 0
            case .dark: state = 1
            case .bruised: state = 2
            }
            let entry: SIMD2<Double> = SIMD2<Double>(Double(fruit.target), state)
            fruits.append(entry)
            if fruit.state != .dark { crowns.append(entry) }
        }
        var prisms: [SIMD4<Double>] = []
        for prism in snapshot.prisms.prefix(PhotonOrchardLevel.maxPrisms) {
            prisms.append(SIMD4<Double>(prism.entries > 0 ? 1 : 0, prism.pinned ? 1 : 0, Double(prism.shift),
                                        PhotonOrchardSceneCompiler.cellCentre(level, prism.cell).y))
        }
        var beams: [OrchardBeamKnots] = []
        var reason: OrchardLookError?
        for index in 0..<min(snapshot.beams.count, PhotonOrchardLevel.maxEmitters) {
            do throws(OrchardLookError) {
                beams.append(try OrchardBeamKnots(index: index, snapshot: snapshot, level: level))
            } catch {
                beams.append(.failed(hue: index < level.emitterHues.count ? level.emitterHues[index] : 0))
                if reason == nil { reason = error }
            }
        }
        self.emitters = emitters
        self.fruits = fruits
        self.crowns = crowns
        self.prisms = prisms
        self.beams = beams
        self.counts = SIMD4<Double>(Double(emitters.count), Double(fruits.count), Double(crowns.count),
                                    Double(prisms.count))
        self.knotReason = reason
        self.solved = snapshot.judgement == "solved"
        self.palette = palette
        self.variety = variety
    }

    /// The flat float arrays uploaded to the programs, by uniform name, padded with zeros by
    /// `UniformArrayPadding.padded(_:count:)` to the rules' maxima. Whole uniforms: "u_emitters" (4: hue), "u_fruits"
    /// (6 × 2: target, state), "u_crowns" (6 × 2), "u_counts" (4) and "u_solved" (1: 0 or 1). Tables with one slice per
    /// draw: "u_prism" (8 × 4; prism k's vector at 4k), "u_beam" (4 × 4; beam e's vector at 4e) and "u_knots"
    /// (4 × 8 × 4; beam e's knots at 32e).
    ///
    /// Range: exactly these eight keys. Cost: O(1): 210 floats. Deterministic.
    public var uploads: [String: [Float]] {
        var hues: [Float] = []
        for hue in emitters { hues.append(Float(hue)) }
        var body: [Float] = []
        for prism in prisms { OrchardStateUniforms.append(prism, to: &body) }
        var ends: [Float] = []
        var table: [Float] = []
        for beam in beams {
            OrchardStateUniforms.append(beam.beam, to: &ends)
            var row: [Float] = []
            for knot in beam.knots { OrchardStateUniforms.append(knot, to: &row) }
            table += UniformArrayPadding.padded(row, count: 4 * OrchardBeamKnots.limit)
        }
        var total: [Float] = []
        OrchardStateUniforms.append(counts, to: &total)
        let maxBeams: Int = PhotonOrchardLevel.maxEmitters
        return [
            "u_emitters": UniformArrayPadding.padded(hues, count: maxBeams),
            "u_fruits": OrchardStateUniforms.pairs(fruits),
            "u_crowns": OrchardStateUniforms.pairs(crowns),
            "u_counts": total,
            "u_solved": [solved ? 1 : 0],
            "u_prism": UniformArrayPadding.padded(body, count: 4 * PhotonOrchardLevel.maxPrisms),
            "u_beam": UniformArrayPadding.padded(ends, count: 4 * maxBeams),
            "u_knots": UniformArrayPadding.padded(table, count: 4 * OrchardBeamKnots.limit * maxBeams),
        ]
    }

    /// Appends the four components of `value`. Cost: O(1). Deterministic.
    private static func append(_ value: SIMD4<Double>, to list: inout [Float]) {
        for lane in 0..<4 { list.append(Float(value[lane])) }
    }

    /// The pairs of `values`, flattened and padded to 6 fruits. Cost: O(1). Deterministic.
    private static func pairs(_ values: [SIMD2<Double>]) -> [Float] {
        var list: [Float] = []
        for value in values {
            list.append(Float(value.x))
            list.append(Float(value.y))
        }
        return UniformArrayPadding.padded(list, count: 2 * PhotonOrchardLevel.maxFruits)
    }
}
