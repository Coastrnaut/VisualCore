// AuroraGeodePartCodes — feature R03-G23-05 T-R03G2305-007, 018, 024, 029 (agent B) (FR-R03G2305-004 … 008; spec C1,
// C5, C10, O5, §Step shares; data-model.md; contract
// specs/r03-g23-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the shading knows about one or two
// snapshots: the vertex codes of the merged parts, the marks and curtains of a union of two auroras, the draw order of
// the curtains, the reversible step over the shared `TickBlend` with its three windows, and every state as uniforms.
//
// The code runs follow the merge order of the scene compiler and the vertex counts of its shared builders on the
// snapshot's detail row; a part whose runs do not add up to its vertex count is refused and drawn uncoded, never
// guessed. Every fact (curtain, target, corner, verdict) comes from the integer masks of the records and the level;
// floats only place things. The direction of a step is unknown to every value here, so an undo shows the frames of the
// step forward, bit for bit.
import AuroraGeodeCore
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreSimulation

/// What a draw call shows. The program of a kind is `AG_PROGRAM` of contracts/shaders.md, not the raw value.
///
/// Range: ten kinds in draw order; the scene's aurora parts become `marks` and `curtains`. Cost: O(1). Deterministic.
public enum AuroraGeodeDrawKind: Int, Sendable, CaseIterable {
    /// The bed, the slab, the panes, the pins, the badges, a light, its rods with marks and beads, the curtains' marks,
    /// the verdict and the translucent curtains.
    case ground, crystal, panes, lattice, target, source, fan, marks, verdict, curtains
}

/// One curtain, mark or badge; its code is 3 · facet + band.
///
/// Range: facet 0 … 7 and band 0 … 2, so codes 0 … 23. Cost: O(1). Deterministic.
public struct AuroraGeodeLane: Sendable, Hashable {
    /// The facet's compass index, 0 … 7.
    public let facet: Int
    /// The band, 0 … 2.
    public let band: Int

    /// A lane of the two indices (not checked). Range: any. Cost: O(1). Deterministic.
    public init(facet: Int, band: Int) {
        self.facet = facet
        self.band = band
    }

    /// The vertex code 3 · facet + band. Range: 0 … 23 for a valid lane. Cost: O(1). Deterministic.
    var code: Int { AuroraGeodeLevel.bandCount * facet + band }
}

/// The part codes and the parts of a frame that the codes make.
///
/// Range: parts of a compiled snapshot. Cost: O(part vertices). Deterministic.
public enum AuroraGeodePartCodes {
    /// The code scale: 64 (codes 0 … 23 are used). Range: one constant. Cost: O(1). Deterministic.
    public static let scale: Int = 64
    /// The vertices of the flat glyph of band 0, 1 and 2: a 12-gon, a triangle and a square.
    private static let glyphVertices: [Int] = [72, 18, 24]

    /// The runs of a coded part from its record and detail row, in vertex order; nil for an uncoded kind (ground,
    /// crystal, lattice, verdict).
    ///
    /// Codes: panes k; target 3k + b; source 0 the mark and 1 + j pip j; fan b the rod, 4 + b its glyph, 8 + b its
    /// corner bead; an aurora part of the scene 3k + b for its curtains and again for its glyphs.
    /// Range: a part of a compiled snapshot and its row 0 … 3 (clamped); the runs of a foreign record or row do not
    /// add up, which `coded` refuses. Cost: O(pieces). Deterministic.
    public static func runs(_ part: AuroraGeodeScenePart, detailTier: Int) -> [VertexCodeRun]? {
        let rows: [AuroraGeodeSceneDetail] = AuroraGeodeSceneDetail.table
        let detail: AuroraGeodeSceneDetail = rows[min(max(detailTier, 0), rows.count - 1)]
        let box: Int = boxVertices(detail.bevelSegments)
        var runs: [VertexCodeRun] = []
        switch part.kind {
        case .ground, .crystal, .lattice, .verdict:
            return nil
        case .panes:
            for facet in integers(part.records, separator: ",") { runs.append(VertexCodeRun(count: box, code: facet)) }
        case .target:
            for entry in part.records.split(separator: ";") {
                let pair: [Int] = integers(entry, separator: ":")
                guard pair.count == 2 else { return [] }
                for band in AuroraGeodeSceneCompiler.bands(pair[1]) {
                    runs.append(VertexCodeRun(count: glyphVertices[band],
                                              code: AuroraGeodeLane(facet: pair[0], band: band).code))
                }
            }
        case .source:
            let locked: Bool = part.records.hasSuffix("l")
            runs.append(VertexCodeRun(count: locked ? box : ballVertices(detail.ballSegments), code: 0))
            for pip in 0...max(part.index, 0) {
                runs.append(VertexCodeRun(count: ballVertices(detail.smallSegments), code: 1 + pip))
            }
        case .fan:
            let exits: [[Int]] = fanExits(part.records)
            let g: Int = detail.rodSegments
            for band in exits.indices { runs.append(VertexCodeRun(count: 2 * g * (2 * g + 1) + 2, code: band)) }
            for band in exits.indices { runs.append(VertexCodeRun(count: glyphVertices[band], code: 4 + band)) }
            for band in exits.indices where exits[band].count > 1 {
                runs.append(VertexCodeRun(count: ballVertices(detail.smallSegments), code: 8 + band))
            }
        case .aurora:
            let bands: [Int] = AuroraGeodeSceneCompiler.bands(auroraMask(part))
            for band in bands {
                runs.append(VertexCodeRun(count: box, code: AuroraGeodeLane(facet: part.index, band: band).code))
            }
            for band in bands {
                runs.append(VertexCodeRun(count: glyphVertices[band],
                                          code: AuroraGeodeLane(facet: part.index, band: band).code))
            }
        }
        return runs
    }

    /// The coded copy of `part`: uv.x carries code ÷ 64, everything else is kept; an uncoded kind gives its mesh.
    ///
    /// Range: as `runs`. Cost: O(part vertices). Deterministic.
    /// - Throws: `codes(part: "<kind> <index>")` when the runs miss the vertex count.
    public static func coded(_ part: AuroraGeodeScenePart, detailTier: Int) throws(AuroraGeodeLookError) -> Mesh {
        guard let runs = runs(part, detailTier: detailTier) else { return part.mesh }
        do {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: "\(part.kind.rawValue) \(part.index)")
        }
    }

    /// Marks and curtains of the union of two auroras, coded and merged in lane order; at rest both arguments are one
    /// snapshot. A lane of both snapshots stands there once.
    ///
    /// Range: snapshots of one level, tier and detail row (a step has no others); at most 24 lanes. Cost: O(vertices
    /// of both auroras). Deterministic.
    /// - Throws: `codes(part: "aurora <facet>")` for a part whose runs miss its vertex count, `codes(part: "aurora 0")`
    ///   for a union without a curtain (never on a board).
    public static func aurora(older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot)
        throws(AuroraGeodeLookError) -> (marks: Mesh, curtains: Mesh, lanes: [AuroraGeodeLane]) {
        let laneCount: Int = AuroraGeodeLevel.compassCount * AuroraGeodeLevel.bandCount
        var marks: [Mesh?] = Array(repeating: nil, count: laneCount)
        var curtains: [Mesh?] = Array(repeating: nil, count: laneCount)
        let single: Bool = older.setting == newer.setting && older.detailTier == newer.detailTier
        for snapshot in single ? [newer] : [older, newer] {
            for part in snapshot.parts where part.kind == .aurora {
                let mesh: Mesh = try coded(part, detailTier: snapshot.detailTier)
                let runs: [VertexCodeRun] = runs(part, detailTier: snapshot.detailTier) ?? []
                var start: Int = 0
                for (place, run) in runs.enumerated() where run.code < laneCount {
                    let piece: Mesh = piece(of: mesh, start: start, count: run.count)
                    if place < runs.count / 2 { curtains[run.code] = piece } else { marks[run.code] = piece }
                    start += run.count
                }
            }
        }
        var lanes: [AuroraGeodeLane] = []
        for facet in 0..<AuroraGeodeLevel.compassCount {
            for band in 0..<AuroraGeodeLevel.bandCount {
                let lane: AuroraGeodeLane = AuroraGeodeLane(facet: facet, band: band)
                if curtains[lane.code] != nil { lanes.append(lane) }
            }
        }
        do {
            return (marks: try Mesh.merged(marks.compactMap { $0 }),
                    curtains: try Mesh.merged(curtains.compactMap { $0 }), lanes: lanes)
        } catch {
            throw .codes(part: "\(AuroraGeodeScenePartKind.aurora.rawValue) 0")
        }
    }

    /// The lanes far to near for `eye`: the shared `farToNear` over the curtain centres; equal distances keep their
    /// order in `lanes`.
    ///
    /// Range: lanes with facet 0 … 7. Cost: O(n log n) for at most 24 lanes. Deterministic.
    public static func order(_ lanes: [AuroraGeodeLane], level: AuroraGeodeLevel, eye: Vec3) -> [AuroraGeodeLane] {
        typealias Compiler = AuroraGeodeSceneCompiler
        var centres: [Vec3] = []
        for lane in lanes {
            centres.append(Compiler.lanePoint(level, facet: lane.facet, band: lane.band,
                                              outward: Compiler.curtainOutward, y: Compiler.curtainY))
        }
        return SphereFraming.farToNear(centres, eye: eye).map { lanes[$0] }
    }

    /// `curtains` with its triangles in the order of `lanes` (the result of `order`); codes and vertices stay.
    ///
    /// Range: a coded union mesh and all of its lanes; a lane left out of `lanes` is not drawn. Cost: O(lanes ·
    /// triangles). Deterministic.
    public static func ordered(_ curtains: Mesh, lanes: [AuroraGeodeLane]) -> Mesh {
        var triangles: [Int] = []
        triangles.reserveCapacity(curtains.indices.count / 3)
        for lane in lanes {
            triangles += VertexCode.triangles(of: curtains, codes: lane.code...lane.code, scale: scale)
        }
        return curtains.subMesh(triangles: triangles)
    }
}

// MARK: - Records and counts

extension AuroraGeodePartCodes {
    /// The vertices of a bevelled box of `s` bevel segments: 6 (2s + 2)² − 4. Cost: O(1). Deterministic.
    private static func boxVertices(_ s: Int) -> Int { 6 * (2 * s + 2) * (2 * s + 2) - 4 }

    /// The vertices of a sphere of `g` segments: 4g² + 1. Cost: O(1). Deterministic.
    private static func ballVertices(_ g: Int) -> Int { 4 * g * g + 1 }

    /// The canonical integers of `text` between `separator`s; [] when one is none. Cost: O(length). Deterministic.
    private static func integers(_ text: some StringProtocol, separator: Character) -> [Int] {
        var values: [Int] = []
        for field in text.split(separator: separator, omittingEmptySubsequences: false) {
            guard let value = CurriculumText.canonicalInteger(Substring(field)) else { return [] }
            values.append(value)
        }
        return values
    }

    /// The exit facets of the bands 0 … 2 in a fan's records "<x>.<y>/<aim>|<b0>;<b1>;<b2>"; [] for another form.
    /// Cost: O(length). Deterministic.
    static func fanExits(_ records: String) -> [[Int]] {
        guard let bar = records.firstIndex(of: "|") else { return [] }
        let texts: [Substring] = records[records.index(after: bar)...].split(separator: ";",
                                                                             omittingEmptySubsequences: false)
        guard texts.count == AuroraGeodeLevel.bandCount else { return [] }
        return texts.map { integers($0, separator: "+") }
    }

    /// The band mask in an aurora part's records; 0 for another text. Cost: O(1). Deterministic.
    static func auroraMask(_ part: AuroraGeodeScenePart) -> Int {
        CurriculumText.canonicalInteger(part.records[...]) ?? 0
    }

    /// The `count` vertices of `mesh` from `start` with the triangles that begin among them, as a mesh of its own.
    ///
    /// Range: a run of a merged mesh, whose triangles never cross runs. Cost: O(count + triangles). Deterministic.
    private static func piece(of mesh: Mesh, start: Int, count: Int) -> Mesh {
        let range: Range<Int> = start..<(start + count)
        var indices: [UInt32] = []
        for triangle in 0..<(mesh.indices.count / 3) where range.contains(Int(mesh.indices[triangle * 3])) {
            for corner in 0..<3 { indices.append(mesh.indices[triangle * 3 + corner] - UInt32(start)) }
        }
        var result: Mesh = mesh
        result.positions = Array(mesh.positions[range])
        result.normals = Array(mesh.normals[range])
        result.uvs = Array(mesh.uvs[range])
        result.indices = indices
        return result
    }
}

// MARK: - Step

/// A step: the shared blend of older (0) and newer (1) and its three window shares.
///
/// Range: 20 frames or more. An undo is the same blend run backward: its frame i equals the forward frame length − i.
/// Cost: O(1). Deterministic.
public struct AuroraGeodeStep: Sendable, Equatable {
    /// The least length of a step; a shorter one cuts (FR-R03G2305-007).
    static let minimumLength: Int = 20

    /// The shared blend from the older snapshot (0) to the newer one (1). Cost: O(1). Deterministic.
    public let blend: TickBlend

    /// Frame `frame` of a step of `length` frames, counted from the newer snapshot when `undo`. nil means a cut:
    /// `length` below 20 or `frame` outside 0 … length; the caller then draws the snapshot the step was going to.
    /// Range: any integers. Cost: O(1). Deterministic.
    public init?(frame: Int, length: Int, undo: Bool) {
        guard length >= Self.minimumLength,
              let blend = TickBlend(from: undo ? 1 : 0, to: undo ? 0 : 1, frame: frame, length: length) else {
            return nil
        }
        self.blend = blend
    }

    /// r = 1 − TickBlend.windowShare(p, from: 0, to: 0.25): what is left of the older snapshot, 1 … 0. Cost: O(1).
    /// Deterministic.
    public var older: Double { 1 - TickBlend.windowShare(blend.progress, from: 0, to: 0.25) }

    /// m = TickBlend.windowShare(p, from: 0.25, to: 0.75): how far a changed light has come, 0 … 1. Cost: O(1).
    /// Deterministic.
    public var travel: Double { TickBlend.windowShare(blend.progress, from: 0.25, to: 0.75) }

    /// g = TickBlend.windowShare(p, from: 0.75, to: 1): how much of the newer snapshot has come, 0 … 1. Cost: O(1).
    /// Deterministic.
    public var newer: Double { TickBlend.windowShare(blend.progress, from: 0.75, to: 1) }

    /// p ≥ 0.5: whether fans and verdict are the newer snapshot's. Cost: O(1). Deterministic.
    public var showsNewer: Bool { blend.progress >= 0.5 }

    /// The one camera of play, steps and safety draws (R3); equal for every setting of `level`: the authored view (yaw
    /// 0, pitch 1.0) of the sphere of centre (0, top ÷ 2, 0) and radius hypot(bed radius, top ÷ 2), top = max(1.225,
    /// 0.99 + 0.10 · (lights − 1)), the higher of a stray plate and the last light's highest pip as compiled.
    ///
    /// Range: any level; an aspect (width ÷ height) that is not finite and positive is framed as 1. Cost: O(1).
    /// Deterministic.
    public static func levelCamera(_ level: AuroraGeodeLevel, aspect: Double = 1) -> OrbitCamera {
        typealias Compiler = AuroraGeodeSceneCompiler
        let plateTop: Double = Compiler.diamondY + Compiler.diamondDepth / 2
        let pipTop: Double = Compiler.pipBase + Compiler.pipRadius + Compiler.pipRise * Double(level.sourceCount - 1)
        let middle: Double = max(plateTop, pipTop) / 2
        let bed: Double = Compiler.bedRadius(width: level.width, height: level.height)
        var camera: OrbitCamera = SphereFraming.authoredCamera(centre: Vec3(0, middle, 0),
                                                               radius: (bed * bed + middle * middle).squareRoot(),
                                                               aspect: aspect)
        camera.yaw = Compiler.cameraYaw
        camera.pitch = Compiler.cameraPitch
        return camera
    }
}

// MARK: - States

/// One light's pose. Built by the states only.
///
/// Range: an unchanged light has turn (1, 0) and growth 1. Cost: O(1). Deterministic.
public struct AuroraGeodeLightPose: Sendable, Equatable {
    /// The drawn place: world x.
    public let x: Double
    /// The drawn place: world z.
    public let z: Double
    /// The cosine of the turn of the drawn fan, counter-clockwise seen from above.
    public let cosine: Double
    /// The sine of the turn of the drawn fan: a direction (x, z) turns to (c x + s z, c z − s x).
    public let sine: Double
    /// Growth of its rods, 0 … 1; also the scale of its beads and the weight of its traces.
    public let growth: Double
    /// Whether the newer snapshot's fan is the one drawn.
    public let newer: Bool
}

/// What the verdict part shows.
///
/// Range: four kinds. Cost: O(1). Deterministic.
public enum AuroraGeodeVerdictKind: Int, Sendable, CaseIterable {
    /// Nothing; the ring of `solved`; the frame of a dark band; the plate of a stray band.
    case none, ring, frame, plate
}

/// The drawn verdict. Built by the states only.
///
/// Range: as its fields. Cost: O(1). Deterministic.
public struct AuroraGeodeVerdictState: Sendable, Equatable {
    /// `none` at share 0 and without `showsVerdict`.
    public let kind: AuroraGeodeVerdictKind
    /// The lane it names; nil for ring and none.
    public let lane: AuroraGeodeLane?
    /// 0 … 1; 1 at rest and while both snapshots have the same verdict.
    public let share: Double
    /// World x of the centre of frame (0.70 outward) or plate (0.36); 0 for ring and none.
    public let x: Double
    /// World z of the same centre.
    public let z: Double

    /// Nothing is drawn. Cost: O(1). Deterministic.
    static let hidden: AuroraGeodeVerdictState = AuroraGeodeVerdictState(kind: .none, lane: nil, share: 0, x: 0, z: 0)
}

/// Every state of FR-008 for one frame, from the records of one or two snapshots, the level and the step only.
///
/// Range: finite values; the arrays are sized for the uniforms they fill. Cost: O(records) to build. Deterministic.
public struct AuroraGeodeStateUniforms: Sendable, Equatable {
    /// 8 × (x, z of the facet's curtain row at band 1, 0.36 outward; digits; 0). Digit b (base 8) is 0 without a
    /// curtain, else 1 + weight class (0 both snapshots, 1 older only, 2 newer only) + 3 when the target wants it.
    public let lanes: [Float]
    /// (r, g), the weights of the classes 1 and 2; (1, 1) at rest, where every lane has class 0.
    public let shares: [Float]
    /// One per light, in source order.
    public let poses: [AuroraGeodeLightPose]
    /// Slab, 36 values: 2 light rows (x, z of two lights each), 6 exit rows (x, z of two paths 3 · light + band each)
    /// and 1 weight row; zeros for an absent light. Lights and exits are those the drawn fan was built with, so a path
    /// is always one the rules know; its weight is 0 while the light is under way.
    public let paths: [Float]
    /// 8 distances of the facet planes from the world's axis by compass index, 1,000 when absent.
    public let facets: [Float]
    /// Per light 4 values: the three full lengths of the drawn fan's rods and its built aim, 0 … 7.
    public let rods: [Float]
    /// Per light 4 values: built x, z (of the snapshot whose fan is drawn) and drawn x, z.
    public let homes: [Float]
    /// The drawn verdict.
    public let verdict: AuroraGeodeVerdictState

    /// The distance written for an absent facet: 1,000.
    static let absentDistance: Float = 1_000

    /// The states of a frame; `step` nil shows `newer` at rest. A step between snapshots of different level, tier or
    /// detail row is no step: it too shows `newer` at rest. The direction of a step is not known here, so the caller of
    /// an undo hands over the snapshot it is going to as `newer` when it cuts.
    ///
    /// Range: snapshots compiled from `level`. Cost: O(records). Deterministic.
    public init(older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot, level: AuroraGeodeLevel,
                step: AuroraGeodeStep?, showsVerdict: Bool) {
        let fits: Bool = older.fingerprint == newer.fingerprint && older.tier == newer.tier
            && older.detailTier == newer.detailTier
        let step: AuroraGeodeStep? = fits ? step : nil
        let first: AuroraGeodeSceneSnapshot = step == nil ? newer : older
        let left: Double = step?.older ?? 1
        let come: Double = step?.newer ?? 1
        let late: Bool = step?.showsNewer ?? true
        let lights: Lights = Self.lights(first, newer, level: level, travel: step?.travel ?? 1,
                                         growth: late ? come : left, late: late)
        self.lanes = Self.lanes(Self.masks(first), Self.masks(newer), level: level)
        self.shares = [Float(left), Float(come)]
        self.poses = lights.poses
        self.paths = UniformArrayPadding.padded(lights.places, count: 8)
            + UniformArrayPadding.padded(lights.exits, count: 24) + UniformArrayPadding.padded(lights.weights, count: 4)
        self.facets = Self.facetDistances(level)
        self.rods = lights.rods
        self.homes = lights.homes
        self.verdict = showsVerdict
            ? Self.verdict(first.verdict, newer.verdict, level: level, share: late ? come : left, late: late) : .hidden
    }
}

extension AuroraGeodeStateUniforms {
    /// The per-light values while they are collected.
    private struct Lights {
        var poses: [AuroraGeodeLightPose] = []
        var places: [Float] = []
        var exits: [Float] = []
        var weights: [Float] = []
        var rods: [Float] = []
        var homes: [Float] = []
    }

    /// The aurora masks of `snapshot` by compass index, from its records. Cost: O(parts). Deterministic.
    private static func masks(_ snapshot: AuroraGeodeSceneSnapshot) -> [Int] {
        var masks: [Int] = Array(repeating: 0, count: AuroraGeodeLevel.compassCount)
        for part in snapshot.parts where part.kind == .aurora && masks.indices.contains(part.index) {
            masks[part.index] = AuroraGeodePartCodes.auroraMask(part)
        }
        return masks
    }

    /// The eight lane rows of the union of two auroras (see `lanes`). Range: 8 masks each. Cost: O(24).
    /// Deterministic.
    private static func lanes(_ older: [Int], _ newer: [Int], level: AuroraGeodeLevel) -> [Float] {
        var rows: [Float] = []
        rows.reserveCapacity(4 * AuroraGeodeLevel.compassCount)
        for facet in 0..<AuroraGeodeLevel.compassCount {
            var packed: Int = 0
            for band in 0..<AuroraGeodeLevel.bandCount {
                let was: Bool = (older[facet] >> band) & 1 == 1
                let stands: Bool = (newer[facet] >> band) & 1 == 1
                guard was || stands else { continue }
                let weightClass: Int = was && stands ? 0 : (was ? 1 : 2)
                let matched: Bool = (level.targets[facet] >> band) & 1 == 1
                packed += (1 + weightClass + (matched ? 3 : 0)) << (3 * band)
            }
            let row: Vec3 = AuroraGeodeSceneCompiler.lanePoint(
                level, facet: facet, band: 1, outward: AuroraGeodeSceneCompiler.curtainOutward, y: 0)
            rows += [Float(row.x), Float(row.z), Float(packed), 0]
        }
        return rows
    }

    /// Poses, paths, rods and places of the lights between `older` and `newer` (one snapshot twice at rest).
    ///
    /// Range: `travel` m, `growth` r before the middle and g from there on (`late`). Cost: O(lights · bands · facets).
    /// Deterministic.
    private static func lights(_ older: AuroraGeodeSceneSnapshot, _ newer: AuroraGeodeSceneSnapshot,
                               level: AuroraGeodeLevel, travel: Double, growth: Double, late: Bool) -> Lights {
        typealias Compiler = AuroraGeodeSceneCompiler
        let shown: AuroraGeodeSceneSnapshot = late ? newer : older
        var exits: [Int: [[Int]]] = [:]
        for part in shown.parts where part.kind == .fan {
            exits[part.index] = AuroraGeodePartCodes.fanExits(part.records)
        }
        var result: Lights = Lights()
        for (from, to) in zip(older.sources, newer.sources) {
            let changed: Bool = from != to
            let start: Vec3 = Compiler.lightPoint(level, x: from.x, y: from.y)
            let end: Vec3 = Compiler.lightPoint(level, x: to.x, y: to.y)
            let place: Vec3 = changed ? start + (end - start) * travel : end
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: from.aim, to: to.aim,
                                                                count: AuroraGeodeLevel.compassCount)
            let way: Double = Double(plan.delta * plan.count) * Double.pi / 4
            let angle: Double = changed ? way * (late ? travel - 1 : travel) : 0
            let grown: Double = changed ? growth : 1
            result.poses.append(AuroraGeodeLightPose(x: place.x, z: place.z, cosine: cos(angle), sine: sin(angle),
                                                     growth: grown, newer: !changed || late))

            let built: AuroraGeodeSceneSource = late || !changed ? to : from
            let home: Vec3 = late || !changed ? end : start
            let source: AuroraGeodeSource = AuroraGeodeSource(x: built.x, y: built.y, aim: built.aim)
            let facets: [[Int]] = exits[built.index] ?? []
            for band in 0..<AuroraGeodeLevel.bandCount {
                let facet: Int = band < facets.count ? facets[band].first ?? -1 : -1
                let exit: Vec3 = Compiler.exitPoint(level, source: source, band: band, facet: facet)
                result.exits += [Float(exit.x), Float(exit.z)]
                result.rods.append(Float((exit - home).length))
            }
            result.rods.append(Float(built.aim))
            result.places += [Float(home.x), Float(home.z)]
            result.weights.append(Float(grown))
            result.homes += [Float(home.x), Float(home.z), Float(place.x), Float(place.z)]
        }
        return result
    }

    /// The distance of every facet's plane from the world's axis, 1,000 for an absent facet. Cost: O(8).
    /// Deterministic.
    private static func facetDistances(_ level: AuroraGeodeLevel) -> [Float] {
        var distances: [Float] = Array(repeating: absentDistance, count: AuroraGeodeLevel.compassCount)
        for (index, _) in AuroraGeodeCrystal.facets(level) {
            let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) =
                AuroraGeodeSceneCompiler.facetFrame(level, facet: index)
            distances[index] = Float(frame.middle.dot(frame.outward))
        }
        return distances
    }

    /// The drawn verdict between two verdict records: an equal one stands with share 1, else the older one before the
    /// middle and the newer one from there on with `share`; nothing at share 0.
    ///
    /// Range: canonical judgement texts; another text shows nothing. Cost: O(length). Deterministic.
    private static func verdict(_ older: String, _ newer: String, level: AuroraGeodeLevel, share: Double,
                                late: Bool) -> AuroraGeodeVerdictState {
        typealias Compiler = AuroraGeodeSceneCompiler
        let share: Double = older == newer ? 1 : share
        guard share > 0 else { return .hidden }
        let fields: [Substring] = (late ? newer : older).split { $0 == ":" || $0 == "." }
        if fields == ["solved"] { return AuroraGeodeVerdictState(kind: .ring, lane: nil, share: share, x: 0, z: 0) }
        guard fields.count == 3, fields[0] == "dark" || fields[0] == "stray",
              let facet = CurriculumText.canonicalInteger(fields[1]), facet < AuroraGeodeLevel.compassCount,
              let band = CurriculumText.canonicalInteger(fields[2]), band < AuroraGeodeLevel.bandCount else {
            return .hidden
        }
        let dark: Bool = fields[0] == "dark"
        let centre: Vec3 = Compiler.lanePoint(level, facet: facet, band: band,
                                              outward: dark ? Compiler.badgeOutward : Compiler.curtainOutward, y: 0)
        return AuroraGeodeVerdictState(kind: dark ? .frame : .plate, lane: AuroraGeodeLane(facet: facet, band: band),
                                       share: share, x: centre.x, z: centre.z)
    }
}
