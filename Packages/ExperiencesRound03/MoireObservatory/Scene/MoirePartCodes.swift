// MoirePartCodes — feature R03-G22-05 T-R03G2205-007, 024 (agent A) (FR-R03G2205-005 … 009; data-model.md; contract
// specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/look.md §Codes, §The change). What the shading knows
// about a compiled scene: which shape a vertex belongs to, how one edit runs between two settings, and the state of one
// part's draw. Drawing never feeds back into the rules.
//
// Codes follow from the merge order of `MoireObservatorySceneCompiler` at the snapshot's detail row, never from
// positions, through the shared `VertexCode` at scale 64. Every run length is the vertex count of the piece built by
// the compiler's own builder, so no count formula is written here; a part whose runs do not add up to its mesh is
// refused, never guessed. There is one run per shape: a mast and its cap are two, a dial has one per sector.
//
// A change is stored from the setting with the smaller number (lower) to the one with the larger (upper), whatever the
// direction of the edit. So a frame of an edit and the mirrored frame of its undo evaluate the same expressions with
// the same numbers. The far-to-near order is the shared `SphereFraming.farToNear`.
import Foundation
import MoireObservatoryCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes

/// The drawn programs; raw values equal `MO_PROGRAM`.
///
/// Range: nine part programs and the backdrop, 0 … 9. Cost: O(1). Deterministic.
public enum MoireProgram: Int, Sendable, CaseIterable {
    /// One program per part kind in this order, then the backdrop quad's.
    case board = 0, frame, marks, field, dial, stars, tally, verdict, grating, backdrop

    /// The raw values of the blended programs: the grating's alone. Range: one constant. Cost: O(1). Deterministic.
    public static let translucent: Set<Int> = [MoireProgram.grating.rawValue]

    /// The program of a part of `kind`; never `backdrop`. Range: every kind. Cost: O(1). Deterministic.
    public init(kind: MoirePartKind) {
        switch kind {
        case .board: self = .board
        case .frame: self = .frame
        case .marks: self = .marks
        case .field: self = .field
        case .grating: self = .grating
        case .dial: self = .dial
        case .stars: self = .stars
        case .tally: self = .tally
        case .verdict: self = .verdict
        }
    }
}

/// The coded copy of a part: which shape each vertex belongs to, in the merge order of the scene compiler; and the draw
/// order of the gratings.
///
/// Range: parts of a snapshot compiled from the level given. Cost: per function. Deterministic: pure functions.
public enum MoirePartCodes {
    /// The number of codes of the shared `VertexCode`: 64 (0 … 16 are used; a power of two, so code ÷ 64 is exact in
    /// Float). Range: one constant. Cost: O(1). Deterministic.
    public static let scale: Int = 64

    /// The code of a dial's needle, after the 8 rotation sectors.
    static let needleCode: Int = 8
    /// The code of offset sector 0; sector o has 9 + o, at most 14.
    static let offsetCode: Int = 9
    /// The code of the glyph in the offset dial.
    static let glyphCode: Int = 15
    /// The code of the lock mark.
    static let lockCode: Int = 16
    /// What is added to the code 0 … 3 of a star that only one side of a change shows.
    static let changingCode: Int = 4

    /// The drawn copy of `part` with its codes in uv.x; `kept` are the stars that keep the codes 0 … 3 (at rest every
    /// star), any other star gets 4 … 7.
    ///
    /// Range: a part of `snapshot`, compiled from `level`; frame and verdict carry no code, return the mesh itself and
    /// never throw. Cost: O(vertices) and one build of each kind of piece. Deterministic.
    /// - Throws: `.codes(part: "<kind> <index>")` when the runs do not add up to the mesh's vertex count or the records
    ///   are not those of a compiled part.
    public static func coded(_ part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                             kept: Set<MoirePoint>) throws(MoireLookError) -> Mesh {
        guard let runs = runs(part, snapshot: snapshot, level: level, kept: kept) else { return part.mesh }
        do {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: "\(part.kind.rawValue) \(part.index)")
        }
    }

    /// The runs of a part in the merge order of the scene compiler, one per shape; nil for frame and verdict.
    ///
    /// Range: empty (which `coded` refuses) for an index outside the level, a refused piece or records of another form.
    /// Cost: O(shapes) and one build of each kind of piece. Deterministic.
    static func runs(_ part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                     kept: Set<MoirePoint>) -> [VertexCodeRun]? {
        let row: Int = min(max(snapshot.detailTier, 0), MoireSceneDetail.table.count - 1)
        let detail: MoireSceneDetail = MoireSceneDetail.table[row]
        do {
            switch part.kind {
            case .frame, .verdict: return nil
            case .board: return try boardRuns(level)
            case .marks: return try marksRuns(level, detail: detail)
            case .field: return try fieldRuns(part.records)
            case .grating: return try gratingRuns(part.index, snapshot: snapshot, detail: detail)
            case .dial: return try dialRuns(part.index, level: level, detail: detail)
            case .stars: return try starsRuns(part.records, detail: detail, kept: kept)
            case .tally: return try tallyRuns(part.records)
            }
        } catch {
            return []
        }
    }

    /// The stars that both settings light, which keep the codes 0 … 3; equal settings give every star.
    ///
    /// Range: boards of the level (another setting lights nothing). Cost: O(points · layers). Deterministic.
    public static func kept(level: MoireObservatoryLevel, lower: MoireSetting, upper: MoireSetting) -> Set<MoirePoint> {
        let stars: Set<MoirePoint> = Set(MoireObservatorySky.stars(level, lower))
        guard lower != upper else { return stars }
        return stars.intersection(MoireObservatorySky.stars(level, upper))
    }

    /// The triangles of a coded stars mesh with the codes 4 … 7: what the lower side of a change draws.
    ///
    /// Range: a mesh of `coded` for a stars part; a mesh without such a code gives no triangle. The vertices stay.
    /// Cost: O(triangles). Deterministic.
    public static func changingStars(_ coded: Mesh) -> Mesh {
        var chosen: [Int] = []
        for triangle in 0..<(coded.indices.count / 3) {
            let vertex: Int = Int(coded.indices[3 * triangle])
            if VertexCode.code(uvx: coded.uvs[vertex].x, scale: scale) >= changingCode { chosen.append(triangle) }
        }
        return coded.subMesh(triangles: chosen)
    }

    /// The gratings far to near for an eye: `SphereFraming.farToNear` of the middles of the layers; the changing layer
    /// gives its lower and then its upper slot at its one place.
    ///
    /// Range: any eye; one slot per layer, one more during a change. The order changes only when the eye crosses a
    /// plane. Cost: O(n log n), n ≤ 4. Deterministic.
    public static func gratingOrder(level: MoireObservatoryLevel, eye: Vec3,
                                    change: MoireChange?) -> [MoireGratingSlot] {
        let layout: MoireSceneLayout = MoireSceneLayout(level)
        var middles: [Vec3] = []
        for layer in 0..<layout.layers { middles.append(Vec3(0, 0, layout.plane(layer))) }
        var slots: [MoireGratingSlot] = []
        for layer in SphereFraming.farToNear(middles, eye: eye) {
            if let change, change.layer == layer {
                slots.append(MoireGratingSlot(layer: layer, side: .lower))
                slots.append(MoireGratingSlot(layer: layer, side: .upper))
            } else {
                slots.append(MoireGratingSlot(layer: layer, side: .single))
            }
        }
        return slots
    }

    // MARK: Runs per kind

    /// Sky board 0, console board 1, foot 2. Cost: one bed and one box. - Throws: `MeshError` from a builder.
    private static func boardRuns(_ level: MoireObservatoryLevel) throws(MeshError) -> [VertexCodeRun] {
        let size: GridPoint = GridPoint(x: level.width, y: level.height, z: 1)
        let sky: Mesh = try LatticeLayout.bed(size: size, margin: MoireObservatorySceneCompiler.boardMargin,
                                              thickness: MoireObservatorySceneCompiler.boardDepth)
        let box: Int = try boxCount()
        return [VertexCodeRun(count: sky.positions.count, code: 0), VertexCodeRun(count: box, code: 1),
                VertexCodeRun(count: box, code: 2)]
    }

    /// One run per target's ring, 0, then one per forbidden point's frame, 1. Cost: two bands. - Throws: `MeshError`.
    private static func marksRuns(_ level: MoireObservatoryLevel,
                                  detail: MoireSceneDetail) throws(MeshError) -> [VertexCodeRun] {
        typealias Compiler = MoireObservatorySceneCompiler
        let ring: Mesh = try Compiler.ring(around: .zero, inner: Compiler.markInner, outer: Compiler.ringOuter,
                                           back: 0, front: Compiler.markTop, segments: detail.ringSegments)
        let square: Mesh = try Compiler.ring(around: .zero, inner: Compiler.markInner, outer: Compiler.squareOuter,
                                             back: 0, front: Compiler.markTop, segments: Compiler.squareSegments)
        let round: VertexCodeRun = VertexCodeRun(count: ring.positions.count, code: 0)
        let cornered: VertexCodeRun = VertexCodeRun(count: square.positions.count, code: 1)
        return Array(repeating: round, count: level.targets.count)
            + Array(repeating: cornered, count: level.forbidden.count)
    }

    /// One run per post, row by row, with the number of layers that light it. Range: records of digits 0 … 4 and "/";
    /// empty for another text. Cost: O(points). - Throws: `MeshError` from the box.
    private static func fieldRuns(_ records: String) throws(MeshError) -> [VertexCodeRun] {
        let box: Int = try boxCount()
        var runs: [VertexCodeRun] = []
        for letter in records where letter != "/" {
            guard let count = letter.wholeNumberValue, count <= MoireObservatoryLevel.maxLayers else { return [] }
            runs.append(VertexCodeRun(count: box, code: count))
        }
        return runs
    }

    /// One run per bar, 0, one per ball, 1, and the tag, 2. Range: empty for a layer outside the snapshot. Cost: three
    /// pieces. - Throws: `MeshError` from a builder.
    private static func gratingRuns(_ layer: Int, snapshot: MoireSceneSnapshot,
                                    detail: MoireSceneDetail) throws(MeshError) -> [VertexCodeRun] {
        typealias Compiler = MoireObservatorySceneCompiler
        guard snapshot.gratings.indices.contains(layer) else { return [] }
        let lines: [MoireGratingLine] = snapshot.gratings[layer]
        var balls: Int = 0
        for line in lines { balls += line.count }
        let bar: Int = try stripCount()
        let ball: Mesh = try Mesh.beads(at: [.zero], shapes: [.sphere(radius: Compiler.ballRadius,
                                                                      segments: detail.beadSegments)])
        let tag: Mesh = try Compiler.glyph(layer, radius: Compiler.tagRadius, depth: Compiler.tagDepth, centre: .zero)
        return Array(repeating: VertexCodeRun(count: bar, code: 0), count: lines.count)
            + Array(repeating: VertexCodeRun(count: ball.positions.count, code: 1), count: balls)
            + [VertexCodeRun(count: tag.positions.count, code: 2)]
    }

    /// Eight rotation sectors 0 … 7, the needle 8, the offset sectors 9 …, the glyph 15 and the lock mark 16. Range:
    /// empty for a layer outside the level. Cost: two sector rings and three pieces. - Throws: `MeshError`.
    private static func dialRuns(_ layer: Int, level: MoireObservatoryLevel,
                                 detail: MoireSceneDetail) throws(MeshError) -> [VertexCodeRun] {
        typealias Compiler = MoireObservatorySceneCompiler
        guard level.periods.indices.contains(layer), level.periods[layer] >= 1 else { return [] }
        let pitch: Double = MoireSceneLayout(level).pitch
        let period: Int = level.periods[layer]
        let eight: Int = MoireObservatoryLevel.rotationCount
        let turns: Mesh = try Compiler.dialRing(count: eight, value: 0, pitch: pitch, centre: .zero, detail: detail)
        let steps: Mesh = try Compiler.dialRing(count: period, value: 0, pitch: pitch, centre: .zero, detail: detail)
        let badge: Mesh = try Compiler.glyph(layer, radius: Compiler.dialGlyphRadius * pitch,
                                             depth: Compiler.dialGlyphDepth, centre: .zero)
        let mark: Mesh = try Compiler.lockMark(at: .zero, locked: level.locked.contains(layer), pitch: pitch,
                                               detail: detail)
        var runs: [VertexCodeRun] = []
        for sector in 0..<eight { runs.append(VertexCodeRun(count: turns.positions.count / eight, code: sector)) }
        runs.append(VertexCodeRun(count: try stripCount(), code: needleCode))
        for sector in 0..<period {
            runs.append(VertexCodeRun(count: steps.positions.count / period, code: offsetCode + sector))
        }
        runs.append(VertexCodeRun(count: badge.positions.count, code: glyphCode))
        runs.append(VertexCodeRun(count: mark.positions.count, code: lockCode))
        return runs
    }

    /// Per star its mast, 0, and its cap, 1 on a target, 2 for a stray, 3 on a forbidden point; 4 more for a star
    /// outside `kept`. Range: empty for records of another form. Cost: O(stars) and four pieces. - Throws: `MeshError`.
    private static func starsRuns(_ records: String, detail: MoireSceneDetail,
                                  kept: Set<MoirePoint>) throws(MeshError) -> [VertexCodeRun] {
        typealias Compiler = MoireObservatorySceneCompiler
        let mast: Mesh = try Mesh.capsule(from: .zero, to: Vec3(0, 0, 1), radius: Compiler.mastRadius,
                                          segments: detail.capsuleSegments)
        let target: Mesh = try Compiler.capMesh(.target, centre: .zero, detail: detail)
        let stray: Mesh = try Compiler.capMesh(.stray, centre: .zero, detail: detail)
        let fault: Mesh = try Compiler.capMesh(.forbidden, centre: .zero, detail: detail)
        var runs: [VertexCodeRun] = []
        for text in records.split(separator: ",") {
            guard let letter = text.last, let kind = MoireStarKind(rawValue: String(letter)),
                  let point = point(text.dropLast()) else { return [] }
            let first: Int = kept.contains(point) ? 0 : changingCode
            runs.append(VertexCodeRun(count: mast.positions.count, code: first))
            switch kind {
            case .target: runs.append(VertexCodeRun(count: target.positions.count, code: first + 1))
            case .stray: runs.append(VertexCodeRun(count: stray.positions.count, code: first + 2))
            case .forbidden: runs.append(VertexCodeRun(count: fault.positions.count, code: first + 3))
            }
        }
        return runs
    }

    /// One run per pip, 1 for a used and 0 for a free one, then the diamond, 2, when the strays exceed the allowance.
    /// Range: empty for records other than "<strays>/<allowance>". Cost: O(pips). - Throws: `MeshError`.
    private static func tallyRuns(_ records: String) throws(MeshError) -> [VertexCodeRun] {
        let parts: [Substring] = records.split(separator: "/")
        guard parts.count == 2, let strays = Int(parts[0]), let allowance = Int(parts[1]), strays >= 0,
              allowance >= 0, allowance <= MoireObservatoryLevel.maxAllowance else { return [] }
        let box: Int = try boxCount()
        var runs: [VertexCodeRun] = []
        for slot in 0..<allowance { runs.append(VertexCodeRun(count: box, code: slot < strays ? 1 : 0)) }
        if strays > allowance {
            let diamond: Mesh = try MoireObservatorySceneCompiler.glyph(
                3, radius: MoireObservatorySceneCompiler.diamondRadius, depth: MoireObservatorySceneCompiler.pipHigh,
                centre: .zero)
            runs.append(VertexCodeRun(count: diamond.positions.count, code: 2))
        }
        return runs
    }

    /// The vertices of one box of the compiler. Cost: one box. - Throws: `MeshError`.
    private static func boxCount() throws(MeshError) -> Int {
        try MoireObservatorySceneCompiler.box(x: 0, y: 0, width: 1, height: 1, back: 0, front: 1).positions.count
    }

    /// The vertices of one bar or needle. Cost: one prism. - Throws: `MeshError`.
    private static func stripCount() throws(MeshError) -> Int {
        try MoireObservatorySceneCompiler.strip(centre: .zero, direction: Vec2(1, 0), half: 1, halfWidth: 1,
                                                depth: 1).positions.count
    }

    /// The sky point of a record text "<x>.<y>"; nil for another text. Cost: O(text). Deterministic.
    static func point(_ text: Substring) -> MoirePoint? {
        let numbers: [Substring] = text.split(separator: ".", omittingEmptySubsequences: false)
        guard numbers.count == 2, let x = Int(numbers[0]), let y = Int(numbers[1]) else { return nil }
        return MoirePoint(x: x, y: y)
    }
}

/// One edit of one layer as a mirrored pair of settings, stored from the smaller to the larger number.
///
/// Range: made only for two boards of one level that differ in one dial. Cost: O(1) to hold. Deterministic.
public struct MoireChange: Sendable, Equatable {
    /// The layer whose dial changes, 0 ..< layer count.
    public let layer: Int
    /// The setting with the smaller rotation number or offset of the layer.
    public let lower: MoireSetting
    /// The setting with the larger one.
    public let upper: MoireSetting
    /// Whether the edit goes from `lower` to `upper`.
    public let forward: Bool
    /// Whether the verdict stays: equal physical verdicts, or both settings solved.
    public let sameVerdict: Bool
    /// The turn of the layer's lines from `lower` to `upper` in radians, −π/2 < turn ≤ π/2; 0 for an offset edit.
    public let turn: Double
    /// The slide of the layer's lines from `lower` to `upper` in world units along the lower normal, at most half a
    /// period either way; 0 for a rotation edit.
    public let slide: Double

    /// The change from `old` to `new`; nil, and the caller cuts, unless both are boards of `level` and exactly one
    /// layer differs in exactly one of rotation and offset.
    ///
    /// Range: any settings. Cost: two judgements. Deterministic: `old` and `new` exchanged give the same value but for
    /// `forward`.
    public init?(level: MoireObservatoryLevel, from old: MoireSetting, to new: MoireSetting) {
        guard MoireObservatorySceneCompiler.settingReason(level, setting: old) == nil,
              MoireObservatorySceneCompiler.settingReason(level, setting: new) == nil else { return nil }
        var turned: [Int] = []
        var moved: [Int] = []
        for layer in 0..<level.layerCount {
            if old.rotations[layer] != new.rotations[layer] { turned.append(layer) }
            if old.offsets[layer] != new.offsets[layer] { moved.append(layer) }
        }
        guard turned.count + moved.count == 1, let layer = turned.first ?? moved.first else { return nil }
        let turns: Bool = moved.isEmpty
        let forward: Bool = turns ? old.rotations[layer] < new.rotations[layer]
            : old.offsets[layer] < new.offsets[layer]
        let lower: MoireSetting = forward ? old : new
        let upper: MoireSetting = forward ? new : old
        self.layer = layer
        self.lower = lower
        self.upper = upper
        self.forward = forward
        self.sameVerdict = Self.agree(MoireObservatorySky.physicalJudge(level, lower),
                                      MoireObservatorySky.physicalJudge(level, upper))
        self.turn = turns ? Self.turn(from: lower.rotations[layer], to: upper.rotations[layer]) : 0
        self.slide = turns ? 0 : Self.slide(steps: upper.offsets[layer] - lower.offsets[layer],
                                            period: level.periods[layer], rotation: lower.rotations[layer])
    }

    /// The shares at frame `frame` of `length`, counted from the setting the edit starts at; nil when `length` is
    /// outside 18 … 60 or `TickBlend` refuses the frame, and the caller cuts.
    ///
    /// Range: `frame` 0 … `length`. Cost: O(1). Deterministic: frame i of an edit and frame `length` − i of its undo
    /// are equal bit for bit.
    public func frame(_ frame: Int, of length: Int, look: MoireLook) -> MoireChangeFrame? {
        guard length >= MoireLook.leastChange, length <= MoireLook.mostChange,
              let blend = TickBlend(from: forward ? 0 : 1, to: forward ? 1 : 0, frame: frame, length: length) else {
            return nil
        }
        let q: Double = blend.progress
        let amount: Double = turn + slide
        return MoireChangeFrame(progress: q, lowerMotion: q * amount, upperMotion: -(1 - q) * amount,
                                lowerWeight: 1 - q, upperWeight: q,
                                lowerStars: 1 - TickBlend.windowShare(q, from: 0, to: look.starOut),
                                upperStars: TickBlend.windowShare(q, from: look.starIn, to: 1))
    }

    /// The angle from the normal of `rotation` to that of `other` as lines, reduced to −π/2 < angle ≤ π/2 on the
    /// integers, so a right angle is exactly +π/2. Range: 0 … 7 both. Cost: O(1). Deterministic.
    private static func turn(from rotation: Int, to other: Int) -> Double {
        let m: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
        let n: (a: Int, b: Int) = MoireObservatorySky.normals[other]
        let along: Int = m.a * n.a + m.b * n.b
        let across: Int = m.a * n.b - m.b * n.a
        if along == 0 { return Double.pi / 2 }
        return along > 0 ? atan2(Double(across), Double(along)) : atan2(Double(-across), Double(-along))
    }

    /// The way of the lines along their normal when the offset grows by `steps`: −t ÷ |n| for t = `steps` mod `period`
    /// up to half a period, else (`period` − t) ÷ |n|. Range: `period` ≥ 1. Cost: O(1). Deterministic.
    private static func slide(steps: Int, period: Int, rotation: Int) -> Double {
        let normal: (a: Int, b: Int) = MoireObservatorySky.normals[rotation]
        let length: Double = Double(normal.a * normal.a + normal.b * normal.b).squareRoot()
        let t: Int = ((steps % period) + period) % period
        return Double(2 * t <= period ? -t : period - t) / length
    }

    /// Equal judgements, or two solved ones with any number of strays. Cost: O(1). Deterministic.
    private static func agree(_ a: MoireJudgement, _ b: MoireJudgement) -> Bool {
        if case .solved = a, case .solved = b { return true }
        return a == b
    }
}

/// The shares of one frame of a change, made from lower to upper.
///
/// Range: as the fields. Cost: O(1). Deterministic: the same bits for a frame and its mirror.
public struct MoireChangeFrame: Sendable, Equatable {
    /// The share q of the change, exactly 0 at `lower` and exactly 1 at `upper`.
    public let progress: Double
    /// The motion of the lower grating, q · amount: radians of a turn or world units of a slide.
    public let lowerMotion: Double
    /// The motion of the upper grating, −(1 − q) · amount.
    public let upperMotion: Double
    /// The weight of the lower grating, 1 − q.
    public let lowerWeight: Double
    /// The weight of the upper grating, q.
    public let upperWeight: Double
    /// The share of stars and verdict that only `lower` has: 1 at q = 0, 0 from q = starOut on.
    public let lowerStars: Double
    /// The share of stars and verdict that only `upper` has: 0 up to q = starIn, 1 at q = 1.
    public let upperStars: Double
}

/// Which of the two settings of a change a part belongs to; `single` at rest and for what is drawn once.
///
/// Range: three cases. Cost: O(1). Deterministic.
public enum MoireSide: Int, Sendable {
    /// At rest, a part drawn once, or one side of a change.
    case single = 0, upper = 1, lower = 2
}

/// The shape of the verdict part; raw values equal the kinds of the verdict program.
///
/// Range: 0 … 3. Cost: O(1). Deterministic.
public enum MoireVerdictKind: Int, Sendable {
    /// No verdict, four solved rods, the hoop of a missing target, the hoop of a forbidden star.
    case none = 0, rods, roundHoop, squareHoop
}

/// One grating to draw: its layer and the side of a change it belongs to.
///
/// Range: a layer of the level. Cost: O(1). Deterministic.
public struct MoireGratingSlot: Sendable, Equatable {
    /// The layer, 0 ..< layer count.
    public let layer: Int
    /// `single`, or one side for the changing layer.
    public let side: MoireSide
}

/// Everything one part's draw needs beside look, palette, view and beat; made on the CPU from records only.
///
/// Range: neutral at rest and for every field that the part's kind does not use. Cost: O(layers) to make.
/// Deterministic: the two sides of a mirrored frame have equal states.
public struct MoirePartState: Sendable, Equatable {
    /// The part's kind.
    public let kind: MoirePartKind
    /// The layer of a grating or dial, else 0.
    public let index: Int
    /// Whether the drawn mesh carries codes; an uncoded part takes the dim class of the contract's last column.
    public let coded: Bool
    /// The number of layers n, 2 … 4.
    public let layerCount: Int
    /// ((W − 1) ÷ 2, (H − 1) ÷ 2): sky point = world (x, y) + this.
    public let halfSize: SIMD2<Double>
    /// max(W, H), the unit of the place along a bar.
    public let longerSide: Double
    /// Four rows a, b, o, p of the lower setting, the drawn setting's at rest; (0, 0, 0, 1) past n.
    public let lowerPhases: [SIMD4<Double>]
    /// Four rows a, b, o, p of the upper setting, the drawn setting's at rest.
    public let upperPhases: [SIMD4<Double>]
    /// The share q of the upper fringe, 1 at rest.
    public let mix: Double
    /// (a, b) of a grating's layer in the snapshot's setting, (1, 0) for other parts.
    public let normal: SIMD2<Double>
    /// The turn of a changing grating about the middle of the sky in radians, 0 at rest.
    public let turn: Double
    /// The slide of a changing grating along its normal in world units, 0 at rest.
    public let slide: Double
    /// The weight of a grating's opacity, 1 at rest.
    public let weight: Double
    /// The weight of a grating's tag: 0 on the lower side, else 1.
    public let tagWeight: Double
    /// The share of the star codes 4 … 7 or of the verdict, 1 at rest; exactly 0 where it would lie below
    /// `MoireShading.leastShare` or the upper side draws an unchanged verdict: not drawn.
    public let share: Double
    /// The centre of a dial part's rotation dial, (0, 0) for other parts.
    public let rotationCentre: SIMD2<Double>
    /// The centre of a dial part's offset dial, (0, 0) for other parts.
    public let offsetCentre: SIMD2<Double>
    /// The column pitch P of the console in world units.
    public let pitch: Double
    /// The code 0 … 7 of a dial's raised rotation sector, 0 for other parts.
    public let raisedRotation: Int
    /// The code 9 … 14 of a dial's raised offset sector, 9 for other parts.
    public let raisedOffset: Int
    /// Whether a dial's layer is locked, false for other parts.
    public let locked: Bool
    /// The shape of a verdict part, `none` for other parts.
    public let verdict: MoireVerdictKind
    /// The centre of a verdict part's hoop, the origin otherwise.
    public let verdictCentre: Vec3

    /// The state of `part` of `snapshot`. With `change` and `frame` the fringe mixes both settings, and `side` names
    /// the setting of a changing grating, of the stars and of a changing verdict; without either the part is at rest.
    ///
    /// Range: a part of `snapshot`, compiled from `level`; for `upper` and `lower` the snapshot of that setting. Cost:
    /// O(layers). Deterministic.
    public init(part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                side: MoireSide = .single, change: MoireChange? = nil, frame: MoireChangeFrame? = nil,
                coded: Bool = true) {
        let layout: MoireSceneLayout = MoireSceneLayout(level)
        let setting: MoireSetting = snapshot.setting
        var turn: Double = 0
        var slide: Double = 0
        var weight: Double = 1
        var share: Double = 1
        if let change, let frame {
            self.lowerPhases = MoireShading.phases(level: level, setting: change.lower)
            self.upperPhases = MoireShading.phases(level: level, setting: change.upper)
            self.mix = frame.progress
            if side != .single {
                let lower: Bool = side == .lower
                if part.kind == .grating, part.index == change.layer {
                    let motion: Double = lower ? frame.lowerMotion : frame.upperMotion
                    turn = change.turn != 0 ? motion : 0
                    slide = change.turn != 0 ? 0 : motion
                    weight = lower ? frame.lowerWeight : frame.upperWeight
                } else if part.kind == .stars || part.kind == .verdict {
                    share = lower ? frame.lowerStars : frame.upperStars
                    if part.kind == .verdict, change.sameVerdict { share = lower ? 0 : 1 }
                    if share < MoireShading.leastShare { share = 0 }
                }
            }
        } else {
            let phases: [SIMD4<Double>] = MoireShading.phases(level: level, setting: setting)
            self.lowerPhases = phases
            self.upperPhases = phases
            self.mix = 1
        }
        let dial: Bool = part.kind == .dial && setting.rotations.indices.contains(part.index)
            && setting.offsets.indices.contains(part.index)
        let upperDial: Vec3 = dial ? layout.dialCentre(part.index, .rotation) : .zero
        let lowerDial: Vec3 = dial ? layout.dialCentre(part.index, .offset) : .zero
        let row: SIMD4<Double> = MoireShading.phase(level: level, setting: setting, layer: part.index)
        let bars: Bool = part.kind == .grating && (row.x != 0 || row.y != 0)
        let judged: (kind: MoireVerdictKind, centre: Vec3) = part.kind == .verdict
            ? Self.verdict(snapshot.verdict, layout: layout) : (.none, .zero)
        self.kind = part.kind
        self.index = part.index
        self.coded = coded
        self.layerCount = level.layerCount
        self.halfSize = SIMD2<Double>(layout.outermostX, layout.outermostY)
        self.longerSide = Double(max(level.width, level.height))
        self.normal = bars ? SIMD2<Double>(row.x, row.y) : SIMD2<Double>(1, 0)
        self.turn = turn
        self.slide = slide
        self.weight = weight
        self.tagWeight = part.kind == .grating && side == .lower ? 0 : 1
        self.share = share
        self.rotationCentre = SIMD2<Double>(upperDial.x, upperDial.y)
        self.offsetCentre = SIMD2<Double>(lowerDial.x, lowerDial.y)
        self.pitch = layout.pitch
        self.raisedRotation = dial ? setting.rotations[part.index] : 0
        self.raisedOffset = MoirePartCodes.offsetCode + (dial ? setting.offsets[part.index] : 0)
        self.locked = dial && level.locked.contains(part.index)
        self.verdict = judged.kind
        self.verdictCentre = judged.centre
    }

    /// The shape and centre of the verdict that `text` records: "solved:<k>", "missing:<x>.<y>" or
    /// "forbidden:<x>.<y>". Range: `none` for nil or another text. Cost: O(text). Deterministic.
    private static func verdict(_ text: String?,
                                layout: MoireSceneLayout) -> (kind: MoireVerdictKind, centre: Vec3) {
        guard let words = text?.split(separator: ":"), words.count == 2 else { return (.none, .zero) }
        if words[0] == "solved" { return (.rods, .zero) }
        guard let point = MoirePartCodes.point(words[1]) else { return (.none, .zero) }
        let place: Vec3 = layout.position(point, layer: 0)
        let middle: Double = (MoireObservatorySceneCompiler.hoopBack + MoireObservatorySceneCompiler.hoopFront) / 2
        let centre: Vec3 = Vec3(place.x, place.y, layout.front + middle)
        switch words[0] {
        case "missing": return (.roundHoop, centre)
        case "forbidden": return (.squareHoop, centre)
        default: return (.none, .zero)
        }
    }
}
