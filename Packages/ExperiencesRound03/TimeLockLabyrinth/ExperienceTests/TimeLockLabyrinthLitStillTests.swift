// TimeLockLabyrinthLitStillTests — feature R03-G20-05 T-R03G2005-021, -025, -029, -033 (agent A) (US1 … US5;
// FR-R03G2005-003, 004, 006, 007, 010, 011; SC-R03G2005-002, 004, 005, 008; plan §Tests by name, row 34). Real GL
// frames of the lit Time-Lock Labyrinth, compared with the CPU twin and with each other, never with a stored picture.
//   - litStillsShowTheLook: tl-001, 021, 041, 061 and 081 at their targets and escape ticks (5, 9, 11, 15, 24), tier 0,
//     beat 0, at rest, through `TimeLockLabyrinthLitDrawing.effectScene` at 256 × 256: `PROBE lit-still <id> <runtime>
//     sha256=<hex>`; the PNGs and one `SHA256SUMS` are written only when `VC_WRITE_STILLS` names a folder. Each stored
//     witness, played through `TimeLockLabyrinthReplay.actions`, reaches the target and draws the same PNG
//     (`PROBE replay-still <id> <equal>`); no play state changes.
//   - classOrderHoldsInStillsAndDrawnChecks: those five, tl-001's start at tick 4 and tl-063's start between ticks 4
//     and 5 (frame 9 of 18), at 512 × 512 before the glow with pulse and rhythm 0: traveler, ring, lit goal, present
//     echo and open lintel each above every capped class, walked tile above tile above bed, open above closed sector,
//     and everything above the backdrop (`PROBE lit-order <id> <class> <mean> <pixels>`, or `skipped` below 4 px). A
//     class skipped in every scene that holds it fails.
//   - glowLeavesTheSilhouettes: at 1,024 px the glow raises the 4-px band outside the glowing silhouettes by ≥ 0.02 and
//     leaves the backdrop beyond 16 px below 0.05; at tier 3 the band changes by < 0.005 (`PROBE glow-band <id>-<size>
//     <gain>`; the 512-px gains are printed and not judged).
//   - aStepIsByteEqualInBothDirections: tl-001's step 4 → 5 at N = 18, frames 9 and 15, against 5 → 4, frames 9 and 3.
//   - caughtRunsStayDim: the two caught starts: a dim goal, a red frame at or below the cap, no such red elsewhere.
//   - brassPaletteDraws: tl-002's target at tick 5.
// How a class is measured: `LabyrinthFootprint` rasterises the scene's pieces on the CPU (triangles of one code, of one
// tick for echoes, moved by the twin) with a depth test and shades the piece in front with the twin. A pixel behind a
// pane counts for no class; the pane's own mask is where exactly one pane is in front, and its expected colour is the
// twin's composite. A mask loses its one-pixel border unless fewer than 4 pixels would remain. On every measured frame
// the drawn bytes equal the twin's within 4 on at least 90 % of a mask (50 % with its border); `PROBE lit-twin <id>
// <class> <share> <pixels>`. So a wrong state or colour fails by itself, whatever the order says.
// This file also holds the fixture the three lit suites share. Every host is destroyed with no leaked GPU object.
// No clock, no random source, no wall-clock assertion. Simulator frames are never device evidence.
#if os(iOS)
import Foundation
import Testing
import TimeLockLabyrinthCore
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import TimeLockLabyrinthExperience
@testable import TimeLockLabyrinthScene

// MARK: - Fixture of the lit suites

/// A level or a drawing a lit suite needs and did not find.
struct MissingLabyrinthScene: Error {
    let what: String
}

/// One drawn moment: a level, its patterns and a tick, or a frame of the step between two adjacent ticks.
struct LabyrinthLitShot {
    let entry: LabyrinthCurriculumEntry
    let patterns: LabyrinthPatterns
    /// The tick at rest; the start tick of a step.
    let tick: Int
    /// The step's end tick, frame and length; nil at rest.
    let step: (to: Int, frame: Int, length: Int)?

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String) throws -> LabyrinthCurriculumEntry {
        let curriculum: TimeLockLabyrinthCurriculum = try TimeLockLabyrinthCurriculum.load()
        for candidate in curriculum.entries where candidate.level.id == id { return candidate }
        throw MissingLabyrinthScene(what: id)
    }

    /// The target of `id` at rest on `tick` (nil: its focus tick).
    static func target(_ id: String, tick: Int? = nil) throws -> LabyrinthLitShot {
        let entry: LabyrinthCurriculumEntry = try entry(id)
        let shown: Int = tick ?? TimeLockLabyrinthSceneCompiler.focusTick(entry.level, entry.target)
        return LabyrinthLitShot(entry: entry, patterns: entry.target, tick: shown, step: nil)
    }

    /// Frame `frame` of `length` of the target's step `from` → `to`.
    static func target(_ id: String, from: Int, to: Int, frame: Int, length: Int = 18) throws -> LabyrinthLitShot {
        let entry: LabyrinthCurriculumEntry = try entry(id)
        return LabyrinthLitShot(entry: entry, patterns: entry.target, tick: from, step: (to, frame, length))
    }

    /// The start patterns of `id` at rest on `tick`.
    static func start(_ id: String, tick: Int) throws -> LabyrinthLitShot {
        let entry: LabyrinthCurriculumEntry = try entry(id)
        return LabyrinthLitShot(entry: entry, patterns: entry.level.startPatterns, tick: tick, step: nil)
    }

    /// Frame `frame` of `length` of the start patterns' step `from` → `to`.
    static func start(_ id: String, from: Int, to: Int, frame: Int, length: Int = 18) throws -> LabyrinthLitShot {
        let entry: LabyrinthCurriculumEntry = try entry(id)
        return LabyrinthLitShot(entry: entry, patterns: entry.level.startPatterns, tick: from,
                                step: (to, frame, length))
    }

    /// The level's palette and variety.
    var palette: LabyrinthPalette { LabyrinthPalette(name: entry.palette) }
    var variety: LabyrinthVariety { LabyrinthVariety(entry: entry) }

    /// The drawn present: at rest on `tick`, or the shared blend's.
    var present: LabyrinthPresent {
        guard let step, let blend = TickBlend(from: tick, to: step.to, frame: step.frame, length: step.length) else {
            return LabyrinthPresent(tick: tick)
        }
        return LabyrinthPresent(blend: blend)
    }

    /// The compiled scene of the present's (lower) tick.
    func snapshot(tier: Int = 0) throws -> LabyrinthSceneSnapshot {
        try TimeLockLabyrinthSceneCompiler.compile(entry.level, patterns: patterns, tick: present.tick, tier: tier)
    }

    /// The compiled scene of the tick after it; nil at rest.
    func upper(tier: Int = 0) throws -> LabyrinthSceneSnapshot? {
        guard present.share != 0 else { return nil }
        return try TimeLockLabyrinthSceneCompiler.compile(entry.level, patterns: patterns, tick: present.tick + 1,
                                                          tier: tier)
    }

    /// The states the look shows at the drawn present.
    func states(look: LabyrinthLook) throws -> LabyrinthStateUniforms {
        LabyrinthStateUniforms(lower: try snapshot(tier: look.tier), upper: try upper(tier: look.tier),
                               level: entry.level, present: present, look: look)
    }

    /// The CPU picture at `size` × `size` with `look`.
    func footprint(look: LabyrinthLook, size: Int) throws -> LabyrinthFootprint {
        LabyrinthFootprint(lower: try snapshot(tier: look.tier), upper: try upper(tier: look.tier),
                           level: entry.level, present: present, look: look, palette: palette, variety: variety,
                           size: size)
    }
}

/// One class piece of a lit scene: the triangles of one code (echoes: of one tick) of one part, at the drawn present.
struct LabyrinthPiece {
    /// The part's kind and index.
    let kind: LabyrinthPartKind
    let index: Int
    /// The part code; the tick for echoes; 0 for a part without codes.
    let code: Int
    /// Whether the part's codes could be built.
    let coded: Bool
    /// The twin's class of the piece.
    let partClass: LabyrinthPartClass
    /// The piece as compiled.
    let source: Mesh
    /// The piece moved by the twin; nil for a pane at closure 0, which is not drawn.
    let mesh: Mesh?

    /// Whether the piece is a translucent pane.
    var isPane: Bool { kind == .door && coded && code == 3 }

    /// The program that draws the piece.
    var program: LabyrinthProgram { isPane ? .pane : LabyrinthProgram(kind: kind) }
}

/// The front point of one pixel: the piece in front, the interpolated world position and normal, and its depth.
struct LabyrinthSample {
    var piece: Int
    var position: SIMD3<Double>
    var normal: SIMD3<Double>
    var depth: Double
    /// Whether another piece lies at the same depth, so either may be drawn.
    var contested: Bool

    /// No piece: the far plane.
    static let empty: LabyrinthSample = LabyrinthSample(piece: -1, position: .zero, normal: .zero, depth: 1,
                                                        contested: false)
}

/// The CPU picture of a lit scene before the glow: per pixel the opaque piece in front and the panes before it (rows
/// top down, like `StillImage`). The expectation comes from the contracts (codes, bands, motion, classes) and the scene
/// compiler only. Pure and deterministic; it names no shader and no drawing.
struct LabyrinthFootprint {
    /// Edge in pixels.
    let size: Int
    /// The pieces in part and code order; panes of either snapshot included.
    let pieces: [LabyrinthPiece]
    /// Per pixel the opaque front point; `piece` −1 where the backdrop shows.
    let samples: [LabyrinthSample]
    /// Per pixel the number of panes before the opaque point, and the nearest one's front point.
    let paneCount: [Int]
    let panes: [LabyrinthSample]
    /// The scene's states at the drawn present, its look, palette and variety.
    let states: LabyrinthStateUniforms
    let look: LabyrinthLook
    let palette: LabyrinthPalette
    let variety: LabyrinthVariety
    /// The camera's eye and view-projection at aspect 1.
    let eye: SIMD3<Double>
    let viewProjection: Mat4

    /// The classes that glow.
    static let glowing: Set<LabyrinthPartClass> = [.traveler, .ring, .goalLit, .echoPresent, .lintelOpen]
    /// Two surfaces closer than this in normalised depth count as one place.
    static let sameDepth: Double = 2e-6

    /// The footprint of the scene of `lower` (and, during a step, `upper`) of `level` at `present`.
    init(lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?, level: TimeLockLabyrinthLevel,
         present: LabyrinthPresent, look: LabyrinthLook, palette: LabyrinthPalette, variety: LabyrinthVariety,
         size: Int) {
        let states: LabyrinthStateUniforms = LabyrinthStateUniforms(lower: lower, upper: upper, level: level,
                                                                    present: present, look: look)
        let camera: OrbitCamera = TimeLockLabyrinthSceneCompiler.camera(lower)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let pieces: [LabyrinthPiece] = Self.pieces(lower: lower, upper: upper, level: level, states: states)
        self.size = size
        self.pieces = pieces
        self.states = states
        self.look = look
        self.palette = palette
        self.variety = variety
        self.eye = Self.point(camera.eye)
        self.viewProjection = matrix
        var opaque: [LabyrinthSample] = [LabyrinthSample](repeating: .empty, count: size * size)
        for number in pieces.indices where !pieces[number].isPane {
            Self.raster(pieces[number], number: number, viewProjection: matrix, size: size, into: &opaque)
        }
        var counts: [Int] = [Int](repeating: 0, count: size * size)
        var nearest: [LabyrinthSample] = [LabyrinthSample](repeating: .empty, count: size * size)
        for number in pieces.indices where pieces[number].isPane && pieces[number].mesh != nil {
            var one: [LabyrinthSample] = [LabyrinthSample](repeating: .empty, count: size * size)
            Self.raster(pieces[number], number: number, viewProjection: matrix, size: size, into: &one)
            for p in 0..<one.count where one[p].piece >= 0 && one[p].depth < opaque[p].depth {
                counts[p] += 1
                if one[p].depth < nearest[p].depth { nearest[p] = one[p] }
            }
        }
        self.samples = opaque
        self.paneCount = counts
        self.panes = nearest
    }

    /// The pieces a frame draws: every part of `lower`, and the panes only `upper` holds. A door of `lower` whose codes
    /// cannot be built is whole and takes none.
    static func pieces(lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?, level: TimeLockLabyrinthLevel,
                       states: LabyrinthStateUniforms) -> [LabyrinthPiece] {
        var out: [LabyrinthPiece] = []
        var closed: Set<Int> = []
        for part in lower.parts {
            for piece in pieces(of: part, snapshot: lower, level: level, states: states) {
                if piece.isPane || (piece.kind == .door && !piece.coded) { closed.insert(piece.index) }
                out.append(piece)
            }
        }
        guard let upper else { return out }
        for part in upper.parts where part.kind == .door && !closed.contains(part.index) {
            for piece in pieces(of: part, snapshot: upper, level: level, states: states) where piece.isPane {
                out.append(piece)
            }
        }
        return out
    }

    /// The pieces of `part`: triangles grouped by the code of all three vertices (echoes: by the band rule's tick),
    /// each moved by `LabyrinthShading.moved`. A part whose codes cannot be built is one uncoded piece. A triangle of
    /// mixed codes fails the test.
    static func pieces(of part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot, level: TimeLockLabyrinthLevel,
                       states: LabyrinthStateUniforms) -> [LabyrinthPiece] {
        var mesh: Mesh = part.mesh
        var hasCodes: Bool = false
        var isCoded: Bool = true
        do {
            if let copy = try LabyrinthPartCodes.coded(part, snapshot: snapshot, level: level) {
                mesh = copy
                hasCodes = true
            }
        } catch {
            isCoded = false
        }
        let isEcho: Bool = part.kind == .path || part.kind == .sweep
        let scale: Int = part.kind == .route ? LabyrinthPartCodes.routeScale : LabyrinthPartCodes.scale
        var codes: [Int] = [Int](repeating: 0, count: mesh.positions.count)
        for v in 0..<codes.count {
            if isEcho {
                codes[v] = LabyrinthPartCodes.echoTick(y: mesh.positions[v].y)
            } else if hasCodes {
                codes[v] = VertexCode.code(uvx: mesh.uvs[v].x, scale: scale)
            }
        }
        var byCode: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let a: Int = codes[Int(mesh.indices[t * 3])]
            let b: Int = codes[Int(mesh.indices[t * 3 + 1])]
            let c: Int = codes[Int(mesh.indices[t * 3 + 2])]
            guard a == b, b == c else {
                Issue.record("\(part.kind.rawValue) \(part.index): triangle \(t) joins codes \(a), \(b) and \(c)")
                continue
            }
            byCode[a, default: []].append(t)
        }
        var out: [LabyrinthPiece] = []
        for code in byCode.keys.sorted() {
            let triangles: [Int] = byCode[code] ?? []
            let source: Mesh = mesh.subMesh(triangles: triangles)
            // `subMesh` keeps every vertex, so the piece's own height is read at one of its corners.
            let y: Double = mesh.positions[Int(mesh.indices[(triangles.first ?? 0) * 3])].y
            let partClass: LabyrinthPartClass = LabyrinthShading.partClass(
                kind: part.kind, index: part.index, code: code, y: y, states: states, coded: isCoded)
            let drawn: Mesh? = moved(source, kind: part.kind, index: part.index, code: code, states: states,
                                     coded: isCoded)
            out.append(LabyrinthPiece(kind: part.kind, index: part.index, code: code, coded: isCoded,
                                      partClass: partClass, source: source, mesh: drawn))
        }
        return out
    }

    /// `source` moved vertex by vertex by the twin; nil when the twin does not draw it.
    static func moved(_ source: Mesh, kind: LabyrinthPartKind, index: Int, code: Int, states: LabyrinthStateUniforms,
                      coded: Bool) -> Mesh? {
        var piece: Mesh = source
        for v in 0..<piece.positions.count {
            guard let vertex = LabyrinthShading.moved(
                kind: kind, index: index, code: code, position: point(piece.positions[v]),
                normal: point(piece.normals[v]), states: states, coded: coded) else { return nil }
            piece.positions[v] = Vec3(vertex.position.x, vertex.position.y, vertex.position.z)
            piece.normals[v] = Vec3(vertex.normal.x, vertex.normal.y, vertex.normal.z)
        }
        return piece
    }

    /// Adds `piece` to `samples`: per pixel the nearest triangle at the pixel centre (depth test "less"), with
    /// perspective-correct position and normal; a triangle with a vertex behind the eye is skipped.
    static func raster(_ piece: LabyrinthPiece, number: Int, viewProjection: Mat4, size: Int,
                       into samples: inout [LabyrinthSample]) {
        guard let mesh = piece.mesh else { return }
        let scale: Double = Double(size)
        var points: [SIMD4<Double>] = []
        points.reserveCapacity(mesh.positions.count)
        for position in mesh.positions {
            let clip: Vec4 = viewProjection * Vec4(position, 1)
            let w: Double = clip.w > 1e-9 ? 1 / clip.w : 0
            let x: Double = (clip.x * w * 0.5 + 0.5) * scale
            let y: Double = (0.5 - clip.y * w * 0.5) * scale
            points.append(SIMD4<Double>(x, y, clip.z * w, w))
        }
        for t in 0..<mesh.triangleCount {
            let ia: Int = Int(mesh.indices[t * 3])
            let ib: Int = Int(mesh.indices[t * 3 + 1])
            let ic: Int = Int(mesh.indices[t * 3 + 2])
            let a: SIMD4<Double> = points[ia]
            let b: SIMD4<Double> = points[ib]
            let c: SIMD4<Double> = points[ic]
            guard a.w > 0, b.w > 0, c.w > 0 else { continue }
            let area: Double = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
            guard abs(area) > 1e-12 else { continue }
            let x0: Int = max(0, Int(min(a.x, min(b.x, c.x)).rounded(.down)))
            let x1: Int = min(size - 1, Int(max(a.x, max(b.x, c.x)).rounded(.up)))
            let y0: Int = max(0, Int(min(a.y, min(b.y, c.y)).rounded(.down)))
            let y1: Int = min(size - 1, Int(max(a.y, max(b.y, c.y)).rounded(.up)))
            guard x0 <= x1, y0 <= y1 else { continue }
            for y in y0...y1 {
                let py: Double = Double(y) + 0.5
                for x in x0...x1 {
                    let px: Double = Double(x) + 0.5
                    let u: Double = ((b.x - px) * (c.y - py) - (b.y - py) * (c.x - px)) / area
                    let v: Double = ((c.x - px) * (a.y - py) - (c.y - py) * (a.x - px)) / area
                    let s: Double = 1 - u - v
                    guard u >= 0, v >= 0, s >= 0 else { continue }
                    let depth: Double = u * a.z + v * b.z + s * c.z
                    let p: Int = y * size + x
                    let before: LabyrinthSample = samples[p]
                    let shared: Bool = before.piece >= 0 && before.piece != number
                        && abs(depth - before.depth) <= sameDepth
                    guard depth < before.depth else {
                        if shared { samples[p].contested = true }
                        continue
                    }
                    let ku: Double = u * a.w
                    let kv: Double = v * b.w
                    let ks: Double = s * c.w
                    let k: Double = 1 / (ku + kv + ks)
                    var position: SIMD3<Double> = point(mesh.positions[ia]) * ku
                    position += point(mesh.positions[ib]) * kv
                    position += point(mesh.positions[ic]) * ks
                    var normal: SIMD3<Double> = point(mesh.normals[ia]) * ku
                    normal += point(mesh.normals[ib]) * kv
                    normal += point(mesh.normals[ic]) * ks
                    samples[p] = LabyrinthSample(piece: number, position: position * k, normal: normal * k,
                                                 depth: depth, contested: shared)
                }
            }
        }
    }

    /// A `Vec3` as a SIMD vector.
    static func point(_ v: Vec3) -> SIMD3<Double> { SIMD3<Double>(v.x, v.y, v.z) }

    /// The classes with at least one drawn piece, visible or not.
    var held: Set<LabyrinthPartClass> {
        var out: Set<LabyrinthPartClass> = []
        for piece in pieces where piece.mesh != nil { out.insert(piece.partClass) }
        return out
    }

    /// The pixels that show `partClass` alone: an opaque class where no pane is in front, the pane where exactly one
    /// is. Without the one-pixel border when at least `least` pixels remain; else with it (`bordered`).
    func visible(_ partClass: LabyrinthPartClass, least: Int) -> (mask: ProjectedCoverage, bordered: Bool) {
        var cells: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<cells.count {
            if partClass == .pane {
                cells[p] = paneCount[p] == 1
            } else if paneCount[p] == 0, samples[p].piece >= 0 {
                cells[p] = pieces[samples[p].piece].partClass == partClass
            }
        }
        let whole: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells)
        let inner: ProjectedCoverage = whole.eroded(radius: 1)
        return inner.count >= least ? (inner, false) : (whole, true)
    }

    /// The silhouette of the pieces accepted by `wanted`, whatever lies in front of them.
    func silhouette(_ wanted: (LabyrinthPiece) -> Bool) -> ProjectedCoverage {
        var meshes: [Mesh] = []
        for piece in pieces where wanted(piece) {
            if let mesh = piece.mesh { meshes.append(mesh) }
        }
        return ProjectedCoverage.mask(meshes, viewProjection: viewProjection, size: size)
    }

    /// The twin's encoded colour of `sample`; nil where no piece is.
    func shaded(_ sample: LabyrinthSample, beat: Int = 0) -> SIMD3<Double>? {
        guard sample.piece >= 0 else { return nil }
        let piece: LabyrinthPiece = pieces[sample.piece]
        let inputs: LabyrinthShadeInputs = Self.inputs(
            kind: piece.kind, index: piece.index, code: piece.code, position: sample.position, states: states,
            look: look, palette: palette, variety: variety, beat: beat, coded: piece.coded)
        return LabyrinthShading.color(class: piece.partClass, normal: sample.normal, toViewer: eye - sample.position,
                                      look: look, inputs: inputs)
    }

    /// The twin's encoded pixel at index `p`: the opaque point, or one pane's composite over it. Nil where the backdrop
    /// shows, where two panes overlap and where two pieces share one depth.
    func expected(_ p: Int) -> SIMD3<Double>? {
        guard paneCount[p] <= 1, !samples[p].contested, let behind = shaded(samples[p]) else { return nil }
        guard paneCount[p] == 1 else { return behind }
        guard let pane = shaded(panes[p]) else { return nil }
        return LabyrinthShading.composite(pane: pane, over: behind, look: look)
    }

    /// The across coordinate of a pane at `position`: 0 … 1 toward +x for a door along x and toward −z along z.
    static func across(_ position: SIMD3<Double>, gate: Int, states: LabyrinthStateUniforms) -> Double {
        let centre: SIMD2<Double> = states.centres[gate]
        let offset: Double = states.spansZ[gate] ? centre.y - position.z : position.x - centre.x
        return 0.5 + offset / LabyrinthShading.paneWidth
    }

    /// The palette stop of a point: sentinel j's 2 + j; the corridors' by code; 2 where no sentinel colour is used.
    static func stop(kind: LabyrinthPartKind, index: Int, code: Int, coded: Bool) -> Int {
        switch kind {
        case .sweep, .sentinel: 2 + index
        case .corridors: coded ? 2 + code / 2 : 2
        default: 2
        }
    }

    /// The twin's inputs of a point of part (`kind`, `index`) with `code` (echoes: the tick) at `position`, as
    /// contracts/shaders.md assigns them.
    static func inputs(kind: LabyrinthPartKind, index: Int, code: Int, position: SIMD3<Double>,
                       states: LabyrinthStateUniforms, look: LabyrinthLook, palette: LabyrinthPalette,
                       variety: LabyrinthVariety, beat: Int, coded: Bool = true) -> LabyrinthShadeInputs {
        let pick: Int = stop(kind: kind, index: index, code: code, coded: coded)
        var inputs: LabyrinthShadeInputs = LabyrinthShadeInputs(look: look, palette: palette, stop: pick)
        let period: Int = look.beatPeriod(variety: variety)
        let share: Double = states.present.share
        let tau: Double = states.present.tau
        inputs.breath = LabyrinthShading.breath(look: look, beat: beat, period: period)
        switch kind {
        case .route:
            guard coded else { break }
            inputs.goal = states.goal
            inputs.walked = code <= states.indices.x ? 1 : (code <= states.indices.y ? share : 0)
        case .door:
            guard coded else { break }
            inputs.openness = 1 - states.closure[index]
            inputs.doorGlow = variety.doorGlow
            guard code == 3 else { break }
            inputs.bright = LabyrinthShading.slatIsOpen(x: across(position, gate: index, states: states),
                                                        open: states.open[index], loop: states.loop)
            inputs.filmThickness = LabyrinthShading.filmThickness(y: position.y, look: look)
        case .dial:
            guard coded else { break }
            var use: Double = 0
            if code == states.slots.x { use += 1 - share }
            if code == states.slots.y { use += share }
            inputs.slotUse = use
            inputs.pulse = TravellingWave.gain(core: 1, wave: look.pulseAmplitude, length: 1, rhythm: 0,
                                               position: Double(code) / Double(states.loop), beat: beat,
                                               period: period)
        case .path:
            let past: Double = GhostTrail.past(tick: code, present: tau)
            inputs.past = past
            inputs.presence = GhostTrail.presence(tick: code, present: tau)
            inputs.weight = GhostTrail.weight(age: abs(Double(code) - tau), life: look.ghostLife,
                                              curve: look.ghostCurve, ghostFloor: look.ghostFloor,
                                              opacity: variety.trailOpacity)
            inputs.pulse = TravellingWave.gain(core: 1, wave: look.pulseAmplitude * past, length: look.pulseLength,
                                               rhythm: 0, position: Double(code) / Double(max(states.horizon, 1)),
                                               beat: beat, period: period)
        case .sweep:
            inputs.weight = GhostTrail.weight(age: abs(Double(code) - tau), life: look.ghostLife,
                                              curve: look.ghostCurve, ghostFloor: look.ghostFloor, opacity: 1)
        default: break
        }
        return inputs
    }
}

/// The drawings and measurements the lit suites share.
@MainActor
enum LabyrinthLitFixture {
    /// The levels drawn as stills, the first of each band, with the escape tick of their target.
    static let stills: [(id: String, tick: Int)] = [
        (id: "tl-001", tick: 5), (id: "tl-021", tick: 9), (id: "tl-041", tick: 11), (id: "tl-061", tick: 15),
        (id: "tl-081", tick: 24),
    ]
    /// The measuring edge in pixels.
    static let measureSize: Int = 512
    /// A class with fewer visible pixels is skipped.
    static let leastPixels: Int = 4
    /// The largest byte difference of a pixel that agrees with the twin.
    static let twinTolerance: Int = 4
    /// The least share of agreeing pixels in a mask without and with its border.
    static let twinShare: Double = 0.9
    static let borderedShare: Double = 0.5
    /// The glow band's width and the distance of the far backdrop, pixels.
    static let bandRadius: Int = 4
    static let farRadius: Int = 16

    /// The standard look of `tier`.
    static func look(_ tier: Int = 0) throws -> LabyrinthLook { try LabyrinthLookTable.standard.look(tier: tier) }

    /// The standard look of `tier` with the pulse and rhythm amplitudes 0.
    static func steadyLook(_ tier: Int = 0) throws -> LabyrinthLook {
        var values: LabyrinthLookValues = LabyrinthLookValues(tier: tier)
        values.pulseAmplitude = 0
        values.rhythmAmplitude = 0
        return try LabyrinthLook(values: values)
    }

    /// The lit drawing of `shot` with `look`, beat 0, without a glow.
    static func drawing(_ shot: LabyrinthLitShot, look: LabyrinthLook) throws -> TimeLockLabyrinthLitDrawing {
        let drawing: TimeLockLabyrinthLitDrawing = try TimeLockLabyrinthLitDrawing(
            level: shot.entry.level, patterns: shot.patterns, tick: shot.tick, look: look, palette: shot.palette,
            variety: shot.variety, reduceFlashing: false)
        prepare(drawing, shot)
        return drawing
    }

    /// The final render of `shot` with `look`, beat 0: the effect scene with the look's glow, and its drawing.
    static func finalScene(_ shot: LabyrinthLitShot, look: LabyrinthLook, reduceFlashing: Bool = false) throws
        -> (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing) {
        let scene: EffectScene = try TimeLockLabyrinthLitDrawing.effectScene(
            level: shot.entry.level, patterns: shot.patterns, tick: shot.tick, look: look, palette: shot.palette,
            variety: shot.variety, reduceFlashing: reduceFlashing)
        guard let drawing = TimeLockLabyrinthLitDrawing.litDrawing(of: scene) else {
            throw MissingLabyrinthScene(what: "\(shot.entry.level.id): the effect scene holds no lit drawing")
        }
        prepare(drawing, shot)
        return (scene, drawing)
    }

    /// Beat 0 and the frame of the shot's step.
    private static func prepare(_ drawing: TimeLockLabyrinthLitDrawing, _ shot: LabyrinthLitShot) {
        drawing.setBeat(0)
        if let step = shot.step {
            drawing.setTransition(from: shot.tick, to: step.to, frame: step.frame, length: step.length)
        }
    }

    /// One `size` × `size` frame of `host`.
    static func frame(_ host: RenderHost, size: Int, time: Double = 0) throws -> StillImage {
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: time)
        try #require(image.width == size && image.height == size, "\(image.width) × \(image.height), wanted \(size)")
        return image
    }

    /// Checks that `drawing` drew lit, with every part coded and no refused scene.
    static func expectLit(_ drawing: TimeLockLabyrinthLitDrawing, _ label: String) {
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.gpuParts > 0, "\(label): lit renderers are held")
    }

    /// Destroys `host` and checks that no GPU object leaked.
    static func finish(_ host: RenderHost, _ label: String) {
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
    }

    /// One frame of `shot`'s lit drawing with `look` on its own host, without a glow.
    static func plain(_ shot: LabyrinthLitShot, look: LabyrinthLook, size: Int) throws -> StillImage {
        let id: String = shot.entry.level.id
        let drawing: TimeLockLabyrinthLitDrawing = try drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try frame(host, size: size)
        expectLit(drawing, id)
        finish(host, id)
        return image
    }

    /// One frame of `shot`'s final render with `look` on its own host.
    static func final(_ shot: LabyrinthLitShot, look: LabyrinthLook, size: Int) throws -> StillImage {
        let id: String = shot.entry.level.id
        let made: (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing) = try finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let image: StillImage = try frame(host, size: size)
        expectLit(made.drawing, id)
        #expect(made.scene.lastError == nil, "\(id): \(String(describing: made.scene.lastError))")
        #expect(made.scene.bypassEffects == (look.glow == nil), "\(id): the glow runs when the tier has one")
        finish(host, id)
        return image
    }

    /// The linear colour of the pixel at index `p`.
    static func linear(_ image: StillImage, _ p: Int) -> SIMD3<Double> {
        let table: [Double] = FlashCounter.decodeTable
        return SIMD3<Double>(table[Int(image.rgba[p * 4])], table[Int(image.rgba[p * 4 + 1])],
                             table[Int(image.rgba[p * 4 + 2])])
    }

    /// The mean linear luminance of `image` over `mask` and the number of pixels.
    static func mean(_ image: StillImage, _ mask: ProjectedCoverage) -> (mean: Double, pixels: Int) {
        var sum: Double = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            sum += FlashCounter.linearLuminance(rgba: image.rgba, offset: p * 4)
            pixels += 1
        }
        return (pixels > 0 ? sum / Double(pixels) : 0, pixels)
    }

    /// Whether the mean luminance `value` is at most `limit`, up to one 8-bit step of the encoding.
    static func isAtMost(_ value: Double, _ limit: Double) -> Bool {
        let shown: Double = LitShading.encode(SIMD3<Double>(repeating: value)).x
        let bound: Double = LitShading.encode(SIMD3<Double>(repeating: limit)).x
        return shown <= bound + 1.0 / 255
    }

    /// The share of `mask`'s pixels whose three bytes are within the tolerance of the twin's, and the pixels compared.
    static func agreement(_ image: StillImage, _ footprint: LabyrinthFootprint,
                          mask: ProjectedCoverage) -> (share: Double, pixels: Int) {
        var agreeing: Int = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            guard let wanted = footprint.expected(p) else { continue }
            var worst: Int = 0
            for c in 0..<3 { worst = max(worst, abs(Int(image.rgba[p * 4 + c]) - ParityGrid.byte(wanted[c]))) }
            if worst <= twinTolerance { agreeing += 1 }
            pixels += 1
        }
        return (pixels > 0 ? Double(agreeing) / Double(pixels) : 0, pixels)
    }

    /// The mean luminance of each class of `footprint` with enough visible pixels in `image`, printed under `id`; every
    /// mask is compared with the twin.
    static func means(_ image: StillImage, _ footprint: LabyrinthFootprint,
                      id: String) -> [LabyrinthPartClass: Double] {
        var means: [LabyrinthPartClass: Double] = [:]
        let held: Set<LabyrinthPartClass> = footprint.held
        for partClass in LabyrinthPartClass.allCases where held.contains(partClass) {
            let layer: (mask: ProjectedCoverage, bordered: Bool) = footprint.visible(partClass, least: leastPixels)
            let reading: (mean: Double, pixels: Int) = mean(image, layer.mask)
            guard reading.pixels >= leastPixels else {
                print("PROBE lit-order \(id) \(partClass) skipped \(reading.pixels)")
                continue
            }
            means[partClass] = reading.mean
            print("PROBE lit-order \(id) \(partClass) \(String(format: "%.5f", reading.mean)) \(reading.pixels)")
            let twin: (share: Double, pixels: Int) = agreement(image, footprint, mask: layer.mask)
            print("PROBE lit-twin \(id) \(partClass) \(String(format: "%.3f", twin.share)) \(twin.pixels)")
            guard twin.pixels >= leastPixels else { continue }
            let least: Double = layer.bordered ? borderedShare : twinShare
            #expect(twin.share >= least, "\(id): \(partClass) agrees with the twin on \(twin.share) of its pixels")
        }
        return means
    }

    /// The glow band of `glowing` against `plain` outside the glowing silhouettes of `footprint`; with `beyondAll` the
    /// far backdrop is measured beyond every part, else beyond the glowing ones.
    static func band(_ glowing: StillImage, _ plain: StillImage, _ footprint: LabyrinthFootprint,
                     beyondAll: Bool) -> GlowBandStatistic {
        let source: ProjectedCoverage = footprint.silhouette { (piece: LabyrinthPiece) -> Bool in
            LabyrinthFootprint.glowing.contains(piece.partClass)
        }
        var parts: ProjectedCoverage = source
        if beyondAll { parts = footprint.silhouette { (_: LabyrinthPiece) -> Bool in true } }
        return ProjectedCoverage.glowBand(
            source: source, parts: parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: { (p: Int) -> Double in FlashCounter.linearLuminance(rgba: glowing.rgba, offset: p * 4) },
            plain: { (p: Int) -> Double in FlashCounter.linearLuminance(rgba: plain.rgba, offset: p * 4) })
    }
}

// MARK: - The still suite

/// The lit stills and the drawn state checks (see the file header).
@Suite(.serialized) @MainActor struct TimeLockLabyrinthLitStillTests {
    /// The stored still edge in pixels.
    static let size: Int = 256
    /// The edge of the draws the band is judged on, pixels.
    static let bandSize: Int = 1_024
    /// The least band gain of the glow and the largest band change at tier 3.
    static let bandGain: Double = 0.02
    static let bandUnchanged: Double = 0.005
    /// The largest luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// The largest chromaticity distance from the contact frame's hue and the least linear red of such a pixel.
    static let hueRadius: Double = 0.05
    static let hueRed: Double = 0.05

    /// A frame measured class by class.
    struct Measure {
        let id: String
        /// The classes of the scene, visible or not.
        let held: Set<LabyrinthPartClass>
        /// The mean luminance of each class with enough visible pixels.
        let means: [LabyrinthPartClass: Double]
        let footprint: LabyrinthFootprint
        let image: StillImage
    }

    /// Draws `shot` before the glow with pulse and rhythm 0 at 512 × 512 and measures every class.
    static func measure(_ shot: LabyrinthLitShot, label: String) throws -> Measure {
        let look: LabyrinthLook = try LabyrinthLitFixture.steadyLook()
        let image: StillImage = try LabyrinthLitFixture.plain(shot, look: look, size: LabyrinthLitFixture.measureSize)
        let footprint: LabyrinthFootprint = try shot.footprint(look: look, size: image.width)
        return Measure(id: label, held: footprint.held,
                       means: LabyrinthLitFixture.means(image, footprint, id: label), footprint: footprint,
                       image: image)
    }

    /// The pairs (brighter, darker) of the class order.
    static var orderPairs: [(LabyrinthPartClass, LabyrinthPartClass)] {
        var pairs: [(LabyrinthPartClass, LabyrinthPartClass)] = [(.tileWalked, .tile), (.tile, .bed),
                                                                 (.tileWalked, .bed), (.sectorOpen, .sectorClosed)]
        for bright in LabyrinthPartClass.allCases where LabyrinthFootprint.glowing.contains(bright) {
            for capped in LabyrinthPartClass.allCases {
                // A pane shows what is behind it, so it is judged against the backdrop only.
                let isCapped: Bool = !LabyrinthFootprint.glowing.contains(capped) && capped != .pane
                    && capped != .backdrop
                if isCapped { pairs.append((bright, capped)) }
            }
        }
        return pairs
    }

    /// Checks SC-002's order on `m`.
    static func checkOrder(_ m: Measure) {
        let everything: ProjectedCoverage = m.footprint.silhouette { (_: LabyrinthPiece) -> Bool in true }
        let backdrop: (mean: Double, pixels: Int) = LabyrinthLitFixture.mean(m.image, everything.background(margin: 1))
        print("PROBE lit-order \(m.id) backdrop \(String(format: "%.5f", backdrop.mean)) \(backdrop.pixels)")
        #expect(backdrop.pixels > 0, "\(m.id): no backdrop pixel")
        for (brighter, darker) in orderPairs {
            guard let high = m.means[brighter], let low = m.means[darker] else { continue }
            #expect(high > low, "\(m.id): \(brighter) \(high) is not above \(darker) \(low)")
        }
        for partClass in LabyrinthPartClass.allCases {
            guard let mean = m.means[partClass] else { continue }
            #expect(mean > backdrop.mean, "\(m.id): \(partClass) \(mean) is not above the backdrop \(backdrop.mean)")
        }
    }

    /// The pixels of `image` outside `mask` with a chromaticity within `hueRadius` of `hue` and red above `hueRed`.
    static func huePixels(_ image: StillImage, hue: SIMD3<Double>, outside mask: ProjectedCoverage) -> Int {
        var count: Int = 0
        for p in 0..<(image.width * image.height) where !mask.cells[p] {
            let c: SIMD3<Double> = LabyrinthLitFixture.linear(image, p)
            guard c.x > hueRed else { continue }
            let offset: SIMD3<Double> = c / (c.x + c.y + c.z) - hue
            if (offset * offset).sum().squareRoot() < hueRadius { count += 1 }
        }
        return count
    }

    // MARK: - T-R03G2005-033 stored stills and replay

    /// The five final stills, their files and their replayed witnesses.
    @Test func litStillsShowTheLook() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        let look: LabyrinthLook = try LabyrinthLitFixture.look()
        var sums: String = ""
        for still in LabyrinthLitFixture.stills {
            let id: String = still.id
            let shot: LabyrinthLitShot = try LabyrinthLitShot.target(id)
            let entry: LabyrinthCurriculumEntry = shot.entry
            let level: TimeLockLabyrinthLevel = entry.level
            let fingerprint: String = TimeLockLabyrinthPlay(level: level).fingerprint
            #expect(shot.tick == still.tick, "\(id): focus tick \(shot.tick)")
            let image: StillImage = try LabyrinthLitFixture.final(shot, look: look, size: Self.size)
            #expect(StillProbe.litPixels(image) > 0, "\(id): an empty picture")
            let hex: String = try StillProbe.record(image, id: id, folder: folder)
            print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))
            sums += "\(hex)  \(id).png\n"

            let witness: LabyrinthWitness = LabyrinthWitness(
                target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
                solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
                contradictsFlag: false)
            var play: TimeLockLabyrinthPlay = TimeLockLabyrinthPlay(level: level)
            let actions: [TimeLockLabyrinthAction] = TimeLockLabyrinthReplay.actions(for: witness, in: level)
            #expect(actions.count == entry.moveCount + 1, "\(id): the witness's toggles and the commit")
            for action in actions {
                if case .failure(let refusal) = play.apply(action) {
                    Issue.record("\(id): refused \(refusal.reason)")
                }
            }
            #expect(play.outcome == .solved, "\(id): the replay solves the level")
            #expect(play.patterns == entry.target, "\(id): the replay reaches the target")
            let before: String = play.fingerprint
            let replayed: LabyrinthLitShot = LabyrinthLitShot(entry: entry, patterns: play.patterns, tick: shot.tick,
                                                              step: nil)
            let again: StillImage = try LabyrinthLitFixture.final(replayed, look: look, size: Self.size)
            let replayHex: String = try StillProbe.record(again, id: id, folder: nil)
            print("PROBE replay-still \(id) \(replayHex == hex)")
            #expect(replayHex == hex, "\(id): the replayed run draws the still")
            #expect(play.fingerprint == before, "\(id): drawing changes no play state")
            #expect(TimeLockLabyrinthPlay(level: level).fingerprint == fingerprint, "\(id): the same level")
        }
        if let folder {
            let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
            try Data(sums.utf8).write(to: directory.appendingPathComponent("SHA256SUMS"))
        }
    }

    // MARK: - T-R03G2005-021 class order

    /// SC-002 in the five stills and the two drawn checks; every class is measured in at least one scene.
    @Test func classOrderHoldsInStillsAndDrawnChecks() throws {
        var scenes: [(label: String, shot: LabyrinthLitShot)] = []
        for still in LabyrinthLitFixture.stills {
            scenes.append((label: still.id, shot: try LabyrinthLitShot.target(still.id)))
        }
        scenes.append((label: "tl-001-start-4", shot: try LabyrinthLitShot.start("tl-001", tick: 4)))
        scenes.append((label: "tl-063-start-4-5", shot: try LabyrinthLitShot.start("tl-063", from: 4, to: 5, frame: 9)))
        var held: Set<LabyrinthPartClass> = []
        var measured: Set<LabyrinthPartClass> = []
        for scene in scenes {
            let m: Measure = try Self.measure(scene.shot, label: scene.label)
            Self.checkOrder(m)
            held.formUnion(m.held)
            measured.formUnion(m.means.keys)
        }
        for partClass in LabyrinthPartClass.allCases where partClass != .backdrop {
            #expect(held.contains(partClass), "\(partClass): no scene holds the class")
            #expect(measured.contains(partClass), "\(partClass) is skipped in every scene that holds it")
        }
    }

    // MARK: - T-R03G2005-025 drawn state checks

    /// The two caught runs: the goal stays dim, the contact frame is red and capped, and no other pixel has its hue
    /// beyond what the same level's target shows at the same moment.
    @Test func caughtRunsStayDim() throws {
        let scenes: [(label: String, shot: LabyrinthLitShot, quiet: LabyrinthLitShot)] = [
            (label: "caught-001", shot: try LabyrinthLitShot.start("tl-001", tick: 4),
             quiet: try LabyrinthLitShot.target("tl-001", tick: 4)),
            (label: "caught-063", shot: try LabyrinthLitShot.start("tl-063", from: 4, to: 5, frame: 9),
             quiet: try LabyrinthLitShot.target("tl-063", from: 4, to: 5, frame: 9)),
        ]
        for (label, shot, quiet) in scenes {
            let verdict: String = try shot.snapshot().verdict ?? "no verdict"
            #expect(verdict.hasPrefix("caught:"), "\(label): \(verdict)")
            let m: Measure = try Self.measure(shot, label: label)
            #expect(m.held.contains(.goalDim) && !m.held.contains(.goalLit), "\(label): the goal is not lit")
            #expect(!m.held.contains(.ring), "\(label): no escape ring")
            let goal: Double = try #require(m.means[.goalDim], "\(label): the goal ring is visible")
            #expect(LabyrinthLitFixture.isAtMost(goal, LabyrinthShading.cap), "\(label): goal mean \(goal)")
            let layer: (mask: ProjectedCoverage, bordered: Bool) = m.footprint.visible(
                .contact, least: LabyrinthLitFixture.leastPixels)
            let colour: (mean: SIMD3<Double>, pixels: Int) = layer.mask.meanColour(rgba: m.image.rgba,
                                                                                   decode: FlashCounter.decodeTable)
            let luminance: Double = LitShading.luminance(colour.mean)
            print("PROBE contact \(label) \(String(format: "%.5f", luminance)) \(colour.pixels)")
            #expect(colour.pixels >= LabyrinthLitFixture.leastPixels, "\(label): the contact frame is visible")
            #expect(colour.mean.x > 2 * colour.mean.y && colour.mean.x > 2 * colour.mean.z,
                    "\(label): the frame is red: \(colour.mean)")
            #expect(LabyrinthLitFixture.isAtMost(luminance, LabyrinthShading.cap), "\(label): frame mean \(luminance)")

            let sum: Double = colour.mean.x + colour.mean.y + colour.mean.z
            try #require(sum > 0, "\(label): a black frame has no hue")
            let hue: SIMD3<Double> = colour.mean / sum
            let frame: ProjectedCoverage = m.footprint.silhouette { (piece: LabyrinthPiece) -> Bool in
                piece.partClass == .contact
            }
            let nowhere: ProjectedCoverage = ProjectedCoverage(
                size: m.image.width, cells: [Bool](repeating: false, count: frame.cells.count))
            let calm: StillImage = try LabyrinthLitFixture.plain(quiet, look: m.footprint.look, size: m.image.width)
            let noise: Int = Self.huePixels(calm, hue: hue, outside: nowhere)
            let stray: Int = Self.huePixels(m.image, hue: hue, outside: frame.dilated(radius: 1))
            let seen: Int = Self.huePixels(m.image, hue: hue, outside: nowhere)
            print("PROBE contact-hue \(label) \(stray) noise \(noise) control \(seen)")
            #expect(stray <= noise, "\(label): \(stray) pixels of the frame's red elsewhere, \(noise) without a frame")
            #expect(seen > noise, "\(label): the hue test sees the frame")
        }
    }

    /// tl-002 draws in brass, and the order holds there too.
    @Test func brassPaletteDraws() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-002", tick: 5)
        #expect(shot.palette == .brass)
        let m: Measure = try Self.measure(shot, label: "tl-002")
        Self.checkOrder(m)
        #expect(m.means[.echoPresent] != nil, "the present echo is visible")
        #expect(m.means[.traveler] != nil, "the traveler is visible")
    }

    // MARK: - T-R03G2005-029 reversible steps and glow band

    /// Forward frame i and backward frame N − i draw the same bytes, before and after the glow.
    @Test func aStepIsByteEqualInBothDirections() throws {
        let look: LabyrinthLook = try LabyrinthLitFixture.look()
        let length: Int = 18
        let rest: LabyrinthLitShot = try LabyrinthLitShot.target("tl-001", tick: 4)
        let still: StillImage = try LabyrinthLitFixture.plain(rest, look: look, size: Self.size)
        for frame in [9, 15] {
            let forward: LabyrinthLitShot = try LabyrinthLitShot.target("tl-001", from: 4, to: 5, frame: frame,
                                                                        length: length)
            let backward: LabyrinthLitShot = try LabyrinthLitShot.target("tl-001", from: 5, to: 4,
                                                                         frame: length - frame, length: length)
            let plain: StillImage = try LabyrinthLitFixture.plain(forward, look: look, size: Self.size)
            let plainBack: StillImage = try LabyrinthLitFixture.plain(backward, look: look, size: Self.size)
            let final: StillImage = try LabyrinthLitFixture.final(forward, look: look, size: Self.size)
            let finalBack: StillImage = try LabyrinthLitFixture.final(backward, look: look, size: Self.size)
            print("PROBE reversible tl-001-\(frame) \(plain == plainBack && final == finalBack)")
            #expect(plain == plainBack, "frame \(frame) forward and \(length - frame) backward")
            #expect(final == finalBack, "frame \(frame) forward and \(length - frame) backward with the glow")
            #expect(plain != still, "frame \(frame): the step moves the picture")
        }
    }

    /// SC-005 at 1,024 px; the 512-px gain is printed and not judged (P1).
    @Test func glowLeavesTheSilhouettes() throws {
        let draws: [(tier: Int, size: Int)] = [(tier: 0, size: LabyrinthLitFixture.measureSize),
                                               (tier: 0, size: Self.bandSize), (tier: 3, size: Self.bandSize)]
        for still in LabyrinthLitFixture.stills {
            let shot: LabyrinthLitShot = try LabyrinthLitShot.target(still.id)
            for (tier, size) in draws {
                let look: LabyrinthLook = try LabyrinthLitFixture.steadyLook(tier)
                let plain: StillImage = try LabyrinthLitFixture.plain(shot, look: look, size: size)
                let glowing: StillImage = try LabyrinthLitFixture.final(shot, look: look, size: size)
                let footprint: LabyrinthFootprint = try shot.footprint(look: look, size: size)
                let band: GlowBandStatistic = LabyrinthLitFixture.band(glowing, plain, footprint, beyondAll: false)
                let label: String = tier == 0 ? "\(still.id)-\(size)" : "\(still.id)-\(size)-t\(tier)"
                print("PROBE glow-band \(label) \(String(format: "%.5f", band.gain))")
                #expect(band.band > 0, "\(label): the band holds no pixel")
                guard size == Self.bandSize else { continue }
                guard tier == 0 else {
                    #expect(abs(band.gain) < Self.bandUnchanged, "\(label): tier 3 has no glow, gain \(band.gain)")
                    continue
                }
                #expect(band.gain >= Self.bandGain, "\(label): band gain \(band.gain)")
                let far: GlowBandStatistic = LabyrinthLitFixture.band(glowing, plain, footprint, beyondAll: true)
                print("PROBE glow-backdrop \(label) \(String(format: "%.5f", far.far)) \(far.farCount)")
                #expect(far.farCount > 0, "\(label): no backdrop beyond \(LabyrinthLitFixture.farRadius) px")
                #expect(far.far < Self.farLimit, "\(label): far backdrop luminance \(far.far)")
            }
        }
    }
}
#endif
