// PhaseGardenLitStillTests — feature R03-G21-05 T-R03G2105-007, -011, -015, -019, -023 (agent D) (US1 … US5;
// FR-R03G2105-004, 006, 007, 009, 010, 011; SC-R03G2105-002, 004, 005, 008; contracts/shaders.md §Simulator tests; plan
// row 25). Real GL frames of the lit Phase Garden, compared with the CPU twin and with each other, never with a stored
// picture.
//   - litStillsShowTheLook: pg-001, 021, 041, 061 and 081 at their targets and ticks 3, 4, 5, 10 and 7. First the class
//     order at 512 × 512 before the glow with pulse and rhythm 0 (`PROBE lit-order <id> <class> <mean> <pixels>`, or
//     `skipped` below 4 px): every glowing class above every capped class, badge above gust above calm, raised above
//     low petal, left above spent pip, reached above unreached sync ring, and everything above the backdrop. A class
//     skipped in every scene that holds it fails. Then the 256-px still, tier 0, beat 0, at rest, through
//     `PhaseGardenLitDrawing.effectScene`: `PROBE lit-still <id> <runtime> sha256=<hex>`; the five PNGs and one
//     `SHA256SUMS` are written only when `VC_WRITE_STILLS` names a folder. The stored moves, played through
//     `PhaseGardenReplay.actions`, reach the target and draw the same PNG (`PROBE replay-still <id> <equal>`); drawing
//     changes no play state.
//   - glowBandAndDarkBackdrop: at 1,024 px the glow raises the 4-px band outside the glowing silhouettes by ≥ 0.02 and
//     leaves the backdrop beyond 16 px of every part below 0.05; at tier 3 the band changes by < 0.005 (`PROBE
//     glow-band <id> <tier> <px> <gain>`). Coverage masks only.
//   - cascadeStepIsReversible: pg-042's step 6 → 7 at N = 18, frames 9 and 15, against 7 → 6, frames 9 and 3.
//   - drawnChecks: pg-022 at tick 1 and pg-005's start at tick 4 (open dark corollas), pg-061's start at tick 6 (a dim
//     red frame, no such red elsewhere, a grey flower) and pg-001 at tick 4 (the reached hold ring).
//   - tiersKeepTheLook: the class order of pg-021 at tiers 1, 2 and 3.
// How a class is measured: `PhaseGardenFootprint` rasterises the scene's pieces on the CPU (triangles of one code, of
// one tick for beads, moved by the twin) with a depth test and shades the piece in front with the twin. The petals are
// translucent, so an opaque class is measured in the frame drawn without the petals' program, and a petal class where
// exactly one petal face lies before the opaque scene; there the expected colour is the twin's composite. A mask loses
// its one-pixel border unless fewer than 4 pixels would remain. On every measured mask the drawn bytes equal the twin's
// within 4 on at least 90 % of the pixels (50 % with the border); `PROBE lit-twin <id> <class> <share> <pixels>`. So a
// wrong state or colour fails by itself, whatever the order says.
// This file also holds the fixture the three lit suites share. Every host is destroyed with no leaked GPU object. No
// clock, no random source, no wall-clock assertion. Simulator frames are never device evidence.
#if os(iOS)
import Foundation
import PhaseGardenCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PhaseGardenExperience
@testable import PhaseGardenScene

// MARK: - Fixture of the lit suites

/// A level or a drawing a lit suite needs and did not find.
struct MissingPhaseGardenScene: Error {
    let what: String
}

/// One drawn moment: a level, a gust loop and a tick, or a frame of the step between two adjacent ticks.
struct PhaseGardenLitShot {
    let entry: PhaseGardenCurriculumEntry
    let gusts: GustLoop
    /// The tick at rest; the start tick of a step.
    let tick: Int
    /// The step's end tick, frame and length; nil at rest.
    let step: (to: Int, frame: Int, length: Int)?

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String) throws -> PhaseGardenCurriculumEntry {
        let curriculum: PhaseGardenCurriculum = try PhaseGardenCurriculum.load()
        for candidate in curriculum.entries where candidate.level.id == id { return candidate }
        throw MissingPhaseGardenScene(what: id)
    }

    /// The target of `id` at rest on `tick`.
    static func target(_ id: String, tick: Int) throws -> PhaseGardenLitShot {
        let entry: PhaseGardenCurriculumEntry = try entry(id)
        return PhaseGardenLitShot(entry: entry, gusts: entry.target, tick: tick, step: nil)
    }

    /// Frame `frame` of `length` of the target's step `from` → `to`.
    static func target(_ id: String, from: Int, to: Int, frame: Int, length: Int = 18) throws -> PhaseGardenLitShot {
        let entry: PhaseGardenCurriculumEntry = try entry(id)
        return PhaseGardenLitShot(entry: entry, gusts: entry.target, tick: from, step: (to, frame, length))
    }

    /// The start loop of `id` at rest on `tick`.
    static func start(_ id: String, tick: Int) throws -> PhaseGardenLitShot {
        let entry: PhaseGardenCurriculumEntry = try entry(id)
        return PhaseGardenLitShot(entry: entry, gusts: entry.level.startGusts, tick: tick, step: nil)
    }

    /// Frame `frame` of `length` of the start loop's step `from` → `to`.
    static func start(_ id: String, from: Int, to: Int, frame: Int, length: Int = 18) throws -> PhaseGardenLitShot {
        let entry: PhaseGardenCurriculumEntry = try entry(id)
        return PhaseGardenLitShot(entry: entry, gusts: entry.level.startGusts, tick: from, step: (to, frame, length))
    }

    /// The level, its palette and its variety.
    var level: PhaseGardenLevel { entry.level }
    var palette: BloomPalette { BloomPalette(name: entry.palette) }
    var variety: BloomVariety { BloomVariety(entry: entry) }

    /// The drawn present: at rest on `tick`, or the shared blend's.
    var present: BloomPresent {
        guard let step, let blend = TickBlend(from: tick, to: step.to, frame: step.frame, length: step.length) else {
            return BloomPresent(tick: tick)
        }
        return BloomPresent(blend: blend)
    }

    /// The compiled scene of the present's (lower) tick.
    func snapshot(tier: Int = 0) throws -> BloomSceneSnapshot {
        try PhaseGardenSceneCompiler.compile(level, gusts: gusts, tick: present.tick, tier: tier)
    }

    /// The compiled scene of the tick after it; nil at rest.
    func upper(tier: Int = 0) throws -> BloomSceneSnapshot? {
        guard present.share != 0 else { return nil }
        return try PhaseGardenSceneCompiler.compile(level, gusts: gusts, tick: present.tick + 1, tier: tier)
    }

    /// The states the look shows at the drawn present.
    func states(look: BloomLook) throws -> BloomStateUniforms {
        BloomStateUniforms(lower: try snapshot(tier: look.tier), upper: try upper(tier: look.tier), level: level,
                           present: present, look: look)
    }

    /// The pieces and the camera of the drawn moment.
    func picture(look: BloomLook) throws -> PhaseGardenPicture {
        PhaseGardenPicture(lower: try snapshot(tier: look.tier), upper: try upper(tier: look.tier), level: level,
                           present: present, look: look)
    }

    /// The CPU picture at `size` × `size` with `look`.
    func footprint(look: BloomLook, size: Int) throws -> PhaseGardenFootprint {
        PhaseGardenFootprint(try picture(look: look), look: look, palette: palette, variety: variety, size: size)
    }
}

/// The classes the suites measure: the surfaces of the look's contract, split by the states a player tells apart.
enum PhaseGardenClass: String, CaseIterable, Hashable {
    case bed, gust, calm, badge, freeMark, lockedMark, arc, pollen, stem, tag, pipLeft, pipSpent
    case corollaDark, corollaLit, petalRaised, petalLow, petalLit
    case beadPast, beadPresent, beadFuture, tickRing, pointer, syncAhead, syncReached, holdAhead, holdReached, frame

    /// The classes that glow.
    static let glowing: Set<PhaseGardenClass> = [.beadPresent, .petalLit, .corollaLit, .holdReached]
    /// The classes of the translucent program.
    static let petals: Set<PhaseGardenClass> = [.petalRaised, .petalLow, .petalLit]

    /// The class of a piece of kind `kind` with `code` (trail: the tick) under `states`, by the state table and the
    /// code table of contracts/motion.md. A share between two states counts as the nearer one.
    init(kind: BloomDrawKind, index: Int, code: Int, coded: Bool, states: BloomStateUniforms) {
        switch kind {
        case .ground: self = .bed
        case .loop:
            if !coded {
                self = .calm
            } else if code < 8 {
                self = states.slotFlowers[code] > 0 ? .gust : .calm
            } else if code < 16 {
                self = .badge
            } else {
                self = code == 17 ? .lockedMark : .freeMark
            }
        case .pollen: self = coded && code % 2 == 1 ? .pollen : .arc
        case .plant:
            if !coded || code == 0 {
                self = .stem
            } else if code == 1 {
                self = .tag
            } else {
                self = states.spent[index][code - 24] >= 0.5 ? .pipSpent : .pipLeft
            }
        case .corolla: self = states.lights[index] > 0 ? .corollaLit : .corollaDark
        case .petals:
            if states.lights[index] > 0 {
                self = .petalLit
            } else {
                self = states.petalShares[index][code - 8] >= 0.5 ? .petalRaised : .petalLow
            }
        case .trail:
            let age: Double = states.present.tau - Double(code)
            if abs(age) < 1 {
                self = .beadPresent
            } else {
                self = age > 0 ? .beadPast : .beadFuture
            }
        case .cursor: self = coded && code == 1 ? .pointer : .tickRing
        case .verdict:
            if states.verdict == 2 {
                self = .frame
            } else if coded && code == 1 {
                self = states.held >= 0.5 ? .holdReached : .holdAhead
            } else {
                self = coded && states.synced >= 0.5 ? .syncReached : .syncAhead
            }
        }
    }
}

/// One piece of a lit scene: the triangles of one code (trails: of one tick) of one part, at the drawn present.
struct PhaseGardenPiece {
    /// The drawn kind, whose raw value is the program, and the part's index.
    let kind: BloomDrawKind
    let index: Int
    /// The part code; the tick for a trail; 0 for a part without codes.
    let code: Int
    /// Whether the part's codes could be built.
    let coded: Bool
    /// The measured class of the piece.
    let shown: PhaseGardenClass
    /// The piece as compiled.
    let source: Mesh
    /// The piece moved by the twin; nil for a corolla at share 0, which is not drawn.
    let mesh: Mesh?

    /// Whether the piece belongs to the translucent program.
    var isPetal: Bool { kind == .petals }
}

/// The pieces of a lit scene at one present, with its states and its authored camera at aspect 1. The expectation comes
/// from the contracts (codes, band rule, motion) and the scene compiler only; it names no shader and no drawing.
struct PhaseGardenPicture {
    /// The pieces in part and code order; a corolla only the upper snapshot holds comes last.
    let pieces: [PhaseGardenPiece]
    let states: BloomStateUniforms
    let eye: SIMD3<Double>
    let viewProjection: Mat4

    /// The picture of the scene of `lower` (and, during a step, `upper`) of `level` at `present`.
    init(lower: BloomSceneSnapshot, upper: BloomSceneSnapshot?, level: PhaseGardenLevel, present: BloomPresent,
         look: BloomLook) {
        let states: BloomStateUniforms = BloomStateUniforms(lower: lower, upper: upper, level: level, present: present,
                                                            look: look)
        let camera: OrbitCamera = PhaseGardenSceneCompiler.camera(lower)
        self.pieces = Self.pieces(lower: lower, upper: upper, level: level, states: states)
        self.states = states
        self.eye = Self.point(camera.eye)
        self.viewProjection = camera.projection(aspect: 1) * camera.view()
    }

    /// The pieces a frame draws: every part of `lower`, and the corollas only `upper` holds. A flower of `lower` whose
    /// codes cannot be built is whole and takes none.
    static func pieces(lower: BloomSceneSnapshot, upper: BloomSceneSnapshot?, level: PhaseGardenLevel,
                       states: BloomStateUniforms) -> [PhaseGardenPiece] {
        var out: [PhaseGardenPiece] = []
        var closed: Set<Int> = []
        for part in lower.parts {
            for piece in pieces(of: part, snapshot: lower, level: level, states: states) {
                if piece.kind == .corolla || (piece.kind == .plant && !piece.coded) { closed.insert(piece.index) }
                out.append(piece)
            }
        }
        guard let upper else { return out }
        for part in upper.parts where part.kind == .flower && !closed.contains(part.index) {
            for piece in pieces(of: part, snapshot: upper, level: level, states: states) where piece.kind == .corolla {
                out.append(piece)
            }
        }
        return out
    }

    /// The drawn kind of the triangles of `code` of a part.
    static func kind(_ part: BloomPartKind, code: Int, coded: Bool) -> BloomDrawKind {
        switch part {
        case .ground: return .ground
        case .loop: return .loop
        case .pollen: return .pollen
        case .flower:
            guard coded else { return .plant }
            if code == 2 { return .corolla }
            return (8...19).contains(code) ? .petals : .plant
        case .trail: return .trail
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// The pieces of `part`: triangles grouped by the code of all three vertices (trails: by the band rule's tick),
    /// each moved by `BloomShading.moved`. A part whose codes cannot be built is one uncoded piece. A triangle of mixed
    /// codes fails the test.
    static func pieces(of part: BloomScenePart, snapshot: BloomSceneSnapshot, level: PhaseGardenLevel,
                       states: BloomStateUniforms) -> [PhaseGardenPiece] {
        var mesh: Mesh = part.mesh
        var hasCodes: Bool = false
        var isCoded: Bool = true
        do {
            if let copy = try BloomPartCodes.coded(part, snapshot: snapshot, level: level) {
                mesh = copy
                hasCodes = true
            }
        } catch {
            isCoded = false
        }
        var codes: [Int] = [Int](repeating: 0, count: mesh.positions.count)
        for v in 0..<codes.count {
            if part.kind == .trail {
                codes[v] = BloomPartCodes.beadTick(x: mesh.positions[v].x, z: mesh.positions[v].z)
            } else if hasCodes {
                codes[v] = VertexCode.code(uvx: mesh.uvs[v].x, scale: BloomPartCodes.scale)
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
        var out: [PhaseGardenPiece] = []
        for code in byCode.keys.sorted() {
            let source: Mesh = mesh.subMesh(triangles: byCode[code] ?? [])
            let kind: BloomDrawKind = kind(part.kind, code: code, coded: isCoded)
            let shown: PhaseGardenClass = PhaseGardenClass(kind: kind, index: part.index, code: code, coded: isCoded,
                                                           states: states)
            let drawn: Mesh? = moved(source, kind: kind, index: part.index, code: code, states: states, coded: isCoded)
            out.append(PhaseGardenPiece(kind: kind, index: part.index, code: code, coded: isCoded, shown: shown,
                                        source: source, mesh: drawn))
        }
        return out
    }

    /// `source` moved vertex by vertex by the twin; nil for a corolla at share 0.
    static func moved(_ source: Mesh, kind: BloomDrawKind, index: Int, code: Int, states: BloomStateUniforms,
                      coded: Bool) -> Mesh? {
        if kind == .corolla, states.corollas[index] <= 0 { return nil }
        var piece: Mesh = source
        for v in 0..<piece.positions.count {
            let vertex: (position: SIMD3<Double>, normal: SIMD3<Double>) = BloomShading.moved(
                kind: kind, index: index, code: code, position: point(piece.positions[v]),
                normal: point(piece.normals[v]), states: states, coded: coded)
            piece.positions[v] = Vec3(vertex.position.x, vertex.position.y, vertex.position.z)
            piece.normals[v] = Vec3(vertex.normal.x, vertex.normal.y, vertex.normal.z)
        }
        return piece
    }

    /// A `Vec3` as a SIMD vector.
    static func point(_ v: Vec3) -> SIMD3<Double> { SIMD3<Double>(v.x, v.y, v.z) }

    /// The classes with at least one drawn piece, visible or not.
    var held: Set<PhaseGardenClass> {
        var out: Set<PhaseGardenClass> = []
        for piece in pieces where piece.mesh != nil { out.insert(piece.shown) }
        return out
    }

    /// The silhouette at `size` × `size` of the pieces accepted by `wanted`, whatever lies in front of them.
    func silhouette(size: Int, _ wanted: (PhaseGardenPiece) -> Bool) -> ProjectedCoverage {
        var meshes: [Mesh] = []
        for piece in pieces where wanted(piece) {
            if let mesh = piece.mesh { meshes.append(mesh) }
        }
        return ProjectedCoverage.mask(meshes, viewProjection: viewProjection, size: size)
    }
}

/// The front point of one pixel: the piece in front, the interpolated world position and normal, and its depth.
struct PhaseGardenSample {
    var piece: Int
    var position: SIMD3<Double>
    var normal: SIMD3<Double>
    var depth: Double
    /// Whether another piece lies at the same depth, so either may be drawn.
    var contested: Bool

    /// No piece: the far plane.
    static let empty: PhaseGardenSample = PhaseGardenSample(piece: -1, position: .zero, normal: .zero, depth: 1,
                                                            contested: false)
}

/// The CPU picture of a lit scene before the glow: per pixel the opaque piece in front and the petal faces before it
/// (rows top down, like `StillImage`). Pure and deterministic.
struct PhaseGardenFootprint {
    /// Edge in pixels.
    let size: Int
    let picture: PhaseGardenPicture
    let look: BloomLook
    let palette: BloomPalette
    let variety: BloomVariety
    /// Per pixel the opaque front point; `piece` −1 where the backdrop shows.
    private(set) var samples: [PhaseGardenSample]
    /// Per pixel the number of front-facing petal triangles before the opaque point, and the nearest one's point.
    private(set) var petalCount: [Int]
    private(set) var petals: [PhaseGardenSample]

    /// Two surfaces closer than this in normalised depth count as one place.
    static let sameDepth: Double = 2e-6

    /// The footprint of `picture`: the opaque pieces first, then the petals against their depth.
    init(_ picture: PhaseGardenPicture, look: BloomLook, palette: BloomPalette, variety: BloomVariety, size: Int) {
        self.size = size
        self.picture = picture
        self.look = look
        self.palette = palette
        self.variety = variety
        samples = [PhaseGardenSample](repeating: .empty, count: size * size)
        petals = samples
        petalCount = [Int](repeating: 0, count: size * size)
        for number in picture.pieces.indices where !picture.pieces[number].isPetal { raster(number) }
        for number in picture.pieces.indices where picture.pieces[number].isPetal { raster(number) }
    }

    /// Adds piece `number`: per pixel centre the nearest triangle (depth test "less"), with perspective-correct
    /// position and normal. A petal triangle counts only when it faces the view (the translucent pass culls back faces)
    /// and lies before the opaque point. A triangle with a vertex behind the eye is skipped.
    private mutating func raster(_ number: Int) {
        let piece: PhaseGardenPiece = picture.pieces[number]
        guard let mesh = piece.mesh else { return }
        let scale: Double = Double(size)
        var points: [SIMD4<Double>] = []
        points.reserveCapacity(mesh.positions.count)
        for position in mesh.positions {
            let clip: Vec4 = picture.viewProjection * Vec4(position, 1)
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
            // Rows run downwards, so a counter-clockwise front has a negative area here.
            if piece.isPetal, area > 0 { continue }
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
                    let before: PhaseGardenSample = piece.isPetal ? petals[p] : samples[p]
                    if piece.isPetal {
                        guard depth < samples[p].depth else { continue }
                        petalCount[p] += 1
                    }
                    let shared: Bool = before.piece >= 0 && before.piece != number
                        && abs(depth - before.depth) <= Self.sameDepth
                    guard depth < before.depth else {
                        if shared, !piece.isPetal { samples[p].contested = true }
                        continue
                    }
                    let ku: Double = u * a.w
                    let kv: Double = v * b.w
                    let ks: Double = s * c.w
                    let k: Double = 1 / (ku + kv + ks)
                    var position: SIMD3<Double> = PhaseGardenPicture.point(mesh.positions[ia]) * ku
                    position += PhaseGardenPicture.point(mesh.positions[ib]) * kv
                    position += PhaseGardenPicture.point(mesh.positions[ic]) * ks
                    var normal: SIMD3<Double> = PhaseGardenPicture.point(mesh.normals[ia]) * ku
                    normal += PhaseGardenPicture.point(mesh.normals[ib]) * kv
                    normal += PhaseGardenPicture.point(mesh.normals[ic]) * ks
                    let sample: PhaseGardenSample = PhaseGardenSample(
                        piece: number, position: position * k, normal: normal * k, depth: depth, contested: shared)
                    if piece.isPetal { petals[p] = sample } else { samples[p] = sample }
                }
            }
        }
    }

    /// The pixels that show a piece accepted by `wanted`: for petals those under exactly one petal face; for opaque
    /// pieces those where the piece is in front, petals left out of the question. Without the one-pixel border when at
    /// least `least` pixels remain; else with it (`bordered`).
    func visible(petals isPetal: Bool, least: Int,
                 _ wanted: (PhaseGardenPiece) -> Bool) -> (mask: ProjectedCoverage, bordered: Bool) {
        var cells: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<cells.count {
            if isPetal {
                cells[p] = petalCount[p] == 1 && wanted(picture.pieces[petals[p].piece])
            } else if samples[p].piece >= 0 {
                cells[p] = wanted(picture.pieces[samples[p].piece])
            }
        }
        let whole: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells)
        let inner: ProjectedCoverage = whole.eroded(radius: 1)
        return inner.count >= least ? (inner, false) : (whole, true)
    }

    /// The pixels of class `shown`.
    func visible(_ shown: PhaseGardenClass, least: Int) -> (mask: ProjectedCoverage, bordered: Bool) {
        visible(petals: PhaseGardenClass.petals.contains(shown), least: least) { $0.shown == shown }
    }

    /// The twin's encoded colour of `sample`, with the flower's grey replaced by `grey` when given; nil where no piece
    /// is.
    func shaded(_ sample: PhaseGardenSample, grey: Double? = nil) -> SIMD3<Double>? {
        guard sample.piece >= 0 else { return nil }
        let piece: PhaseGardenPiece = picture.pieces[sample.piece]
        var inputs: BloomShadeInputs = BloomShading.inputs(
            kind: piece.kind, index: piece.index, code: piece.code, position: sample.position, states: picture.states,
            look: look, palette: palette, variety: variety, beat: 0, coded: piece.coded)
        if let grey { inputs.grey = grey }
        let surface: BloomSurface = BloomShading.surface(kind: piece.kind, code: piece.code, states: picture.states,
                                                         coded: piece.coded)
        return BloomShading.color(class: surface, normal: sample.normal, toViewer: picture.eye - sample.position,
                                  look: look, inputs: inputs)
    }

    /// The twin's encoded pixel at index `p`: the opaque point, or with `petals` one petal's composite over it. Nil
    /// where the backdrop shows and where two opaque pieces share one depth.
    func expected(_ p: Int, petals isPetal: Bool, grey: Double? = nil) -> SIMD3<Double>? {
        guard !samples[p].contested, let behind = shaded(samples[p]) else { return nil }
        guard isPetal else { return behind }
        guard petalCount[p] == 1, let petal = shaded(petals[p], grey: grey) else { return nil }
        let flower: Int = picture.pieces[petals[p].piece].index
        let opacity: Double = BloomShading.opacity(look: look, bloom: picture.states.lights[flower])
        return BloomShading.composite(petal: petal, opacity: opacity, over: behind)
    }
}

/// The drawings and measurements the lit suites share.
@MainActor
enum PhaseGardenLitFixture {
    /// The levels drawn as stills, the first of each band: the drawn tick and the target's focus tick (spec §GL-still
    /// acceptance: pg-041 and pg-081 stand one tick before their bloom).
    static let stills: [(id: String, tick: Int, focus: Int)] = [
        (id: "pg-001", tick: 3, focus: 3), (id: "pg-021", tick: 4, focus: 4), (id: "pg-041", tick: 5, focus: 6),
        (id: "pg-061", tick: 10, focus: 10), (id: "pg-081", tick: 7, focus: 8),
    ]
    /// The program order of contracts/motion.md without the petals' program 5, for the opaque classes.
    static let orderWithoutPetals: [Int] = [9, 0, 1, 2, 3, 4, 6, 7, 8]
    /// The measuring edge in pixels.
    static let measureSize: Int = 512
    /// A class with fewer visible pixels is skipped.
    static let leastPixels: Int = 4
    /// The largest byte difference of a pixel that agrees with the twin.
    static let twinTolerance: Int = 4
    /// The least share of agreeing pixels in a mask without and with its border.
    static let twinShare: Double = 0.9
    static let borderedShare: Double = 0.5
    /// The luminance cap of every class that does not glow (spec §Surface classes).
    static let cap: Double = 0.25
    /// The glow band's width and the distance of the far backdrop, pixels.
    static let bandRadius: Int = 4
    static let farRadius: Int = 16

    /// The standard look of `tier`.
    static func look(_ tier: Int = 0) throws -> BloomLook { try BloomLookTable.standard.look(tier: tier) }

    /// The standard look of `tier` with the pulse and rhythm amplitudes 0.
    static func steadyLook(_ tier: Int = 0) throws -> BloomLook {
        let s: BloomLook = try look(tier)
        return try BloomLook(
            tier: s.tier, light: s.light, bedAlbedo: s.bedAlbedo, steelAlbedo: s.steelAlbedo, bedCore: s.bedCore,
            calmCore: s.calmCore, gustCore: s.gustCore, dimLevel: s.dimLevel, steelCore: s.steelCore,
            arcCore: s.arcCore, nudgeCore: s.nudgeCore, stemCore: s.stemCore, spentCore: s.spentCore,
            petalCore: s.petalCore, corollaCore: s.corollaCore, syncCore: s.syncCore, trailCore: s.trailCore,
            mandalaShare: s.mandalaShare, scallop: s.scallop, lineSharp: s.lineSharp, slotGain: s.slotGain,
            releaseGain: s.releaseGain, syncGain: s.syncGain, arcTint: s.arcTint, petalTint: s.petalTint,
            ashShare: s.ashShare, pastTint: s.pastTint, futureTint: s.futureTint, petalFloor: s.petalFloor,
            budShade: s.budShade, petalAlpha: s.petalAlpha, trailShare: s.trailShare, ghostLife: s.ghostLife,
            ghostCurve: s.ghostCurve, ghostFloor: s.ghostFloor, presentLevel: s.presentLevel,
            bloomLevel: s.bloomLevel, holdLevel: s.holdLevel, filmMin: s.filmMin, filmMax: s.filmMax,
            filmIndex: s.filmIndex, filmShare: s.filmShare, pulseLength: s.pulseLength, pulseAmplitude: 0,
            rhythmAmplitude: 0, beatPeriod: s.beatPeriod, transitionFrames: s.transitionFrames,
            bloomHold: s.bloomHold, palettes: s.palettes, backdrops: s.backdrops, glow: s.glow)
    }

    /// The lit drawing of `shot` with `look`, beat 0, without a glow.
    static func drawing(_ shot: PhaseGardenLitShot, look: BloomLook) throws -> PhaseGardenLitDrawing {
        let drawing: PhaseGardenLitDrawing = try PhaseGardenLitDrawing(
            level: shot.level, gusts: shot.gusts, tick: shot.tick, look: look, palette: shot.palette,
            variety: shot.variety, reduceFlashing: false)
        prepare(drawing, shot)
        return drawing
    }

    /// The final render of `shot` with `look`, beat 0: the effect scene with the look's glow, and its drawing.
    static func finalScene(_ shot: PhaseGardenLitShot, look: BloomLook, reduceFlashing: Bool = false) throws
        -> (scene: EffectScene, drawing: PhaseGardenLitDrawing) {
        let scene: EffectScene = try PhaseGardenLitDrawing.effectScene(
            level: shot.level, gusts: shot.gusts, tick: shot.tick, look: look, palette: shot.palette,
            variety: shot.variety, reduceFlashing: reduceFlashing)
        guard let drawing = PhaseGardenLitDrawing.litDrawing(of: scene) else {
            throw MissingPhaseGardenScene(what: "\(shot.level.id): the effect scene holds no lit drawing")
        }
        prepare(drawing, shot)
        return (scene, drawing)
    }

    /// Beat 0 and the frame of the shot's step.
    private static func prepare(_ drawing: PhaseGardenLitDrawing, _ shot: PhaseGardenLitShot) {
        drawing.setBeat(0)
        if let step = shot.step {
            drawing.setStep(from: shot.tick, to: step.to, frame: step.frame, length: step.length)
        }
    }

    /// One `size` × `size` frame of `host`.
    static func frame(_ host: RenderHost, size: Int, time: Double = 0) throws -> StillImage {
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: time)
        try #require(image.width == size && image.height == size, "\(image.width) × \(image.height), wanted \(size)")
        return image
    }

    /// Checks that `drawing` drew lit, with every part coded and no refused scene.
    static func expectLit(_ drawing: PhaseGardenLitDrawing, _ label: String) {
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
    static func plain(_ shot: PhaseGardenLitShot, look: BloomLook, size: Int) throws -> StillImage {
        let id: String = shot.level.id
        let drawing: PhaseGardenLitDrawing = try drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try frame(host, size: size)
        expectLit(drawing, id)
        finish(host, id)
        return image
    }

    /// One frame of `shot`'s final render with `look` on its own host.
    static func final(_ shot: PhaseGardenLitShot, look: BloomLook, size: Int) throws -> StillImage {
        let id: String = shot.level.id
        let made: (scene: EffectScene, drawing: PhaseGardenLitDrawing) = try finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let image: StillImage = try frame(host, size: size)
        expectLit(made.drawing, id)
        #expect(made.scene.lastError == nil, "\(id): \(String(describing: made.scene.lastError))")
        #expect(made.scene.bypassEffects == (look.glow == nil), "\(id): the glow runs when the tier has one")
        finish(host, id)
        return image
    }

    /// The frame of `drawing` on `host` and the same frame without the petals' program.
    static func pair(_ drawing: PhaseGardenLitDrawing, _ host: RenderHost,
                     size: Int) throws -> (whole: StillImage, bare: StillImage) {
        let whole: StillImage = try frame(host, size: size)
        drawing.drawOrderForTesting = orderWithoutPetals
        let bare: StillImage = try frame(host, size: size)
        drawing.drawOrderForTesting = nil
        return (whole, bare)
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
    static func agreement(_ image: StillImage, _ footprint: PhaseGardenFootprint, mask: ProjectedCoverage,
                          petals: Bool, grey: Double? = nil) -> (share: Double, pixels: Int) {
        var agreeing: Int = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            guard let wanted = footprint.expected(p, petals: petals, grey: grey) else { continue }
            var worst: Int = 0
            for c in 0..<3 { worst = max(worst, abs(Int(image.rgba[p * 4 + c]) - ParityGrid.byte(wanted[c]))) }
            if worst <= twinTolerance { agreeing += 1 }
            pixels += 1
        }
        return (pixels > 0 ? Double(agreeing) / Double(pixels) : 0, pixels)
    }

    /// The mean luminance of each class of `footprint` with enough visible pixels, printed under `id`: petal classes in
    /// `whole`, the others in `bare`. Every mask is compared with the twin.
    static func means(whole: StillImage, bare: StillImage, _ footprint: PhaseGardenFootprint,
                      id: String) -> [PhaseGardenClass: Double] {
        var means: [PhaseGardenClass: Double] = [:]
        let held: Set<PhaseGardenClass> = footprint.picture.held
        for shown in PhaseGardenClass.allCases where held.contains(shown) {
            let isPetal: Bool = PhaseGardenClass.petals.contains(shown)
            let image: StillImage = isPetal ? whole : bare
            let layer: (mask: ProjectedCoverage, bordered: Bool) = footprint.visible(shown, least: leastPixels)
            let reading: (mean: Double, pixels: Int) = mean(image, layer.mask)
            guard reading.pixels >= leastPixels else {
                print("PROBE lit-order \(id) \(shown) skipped \(reading.pixels)")
                continue
            }
            means[shown] = reading.mean
            print("PROBE lit-order \(id) \(shown) \(String(format: "%.5f", reading.mean)) \(reading.pixels)")
            let twin: (share: Double, pixels: Int) = agreement(image, footprint, mask: layer.mask, petals: isPetal)
            print("PROBE lit-twin \(id) \(shown) \(String(format: "%.3f", twin.share)) \(twin.pixels)")
            guard twin.pixels >= leastPixels else { continue }
            let least: Double = layer.bordered ? borderedShare : twinShare
            #expect(twin.share >= least, "\(id): \(shown) agrees with the twin on \(twin.share) of its pixels")
        }
        return means
    }

    /// The glow band of `glowing` against `plain` outside the glowing silhouettes of `picture`; with `beyondAll` the
    /// far backdrop is measured beyond every part, else beyond the glowing ones.
    static func band(_ glowing: StillImage, _ plain: StillImage, _ picture: PhaseGardenPicture,
                     beyondAll: Bool) -> GlowBandStatistic {
        let size: Int = plain.width
        let source: ProjectedCoverage = picture.silhouette(size: size) { (piece: PhaseGardenPiece) -> Bool in
            PhaseGardenClass.glowing.contains(piece.shown)
        }
        var parts: ProjectedCoverage = source
        if beyondAll { parts = picture.silhouette(size: size) { (_: PhaseGardenPiece) -> Bool in true } }
        return ProjectedCoverage.glowBand(
            source: source, parts: parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: { (p: Int) -> Double in FlashCounter.linearLuminance(rgba: glowing.rgba, offset: p * 4) },
            plain: { (p: Int) -> Double in FlashCounter.linearLuminance(rgba: plain.rgba, offset: p * 4) })
    }
}

/// A frame measured class by class before the glow, with pulse and rhythm 0.
@MainActor
struct PhaseGardenMeasure {
    let id: String
    let footprint: PhaseGardenFootprint
    /// The whole frame and the frame without the petals.
    let whole: StillImage
    let bare: StillImage
    /// The mean luminance of each class with enough visible pixels.
    let means: [PhaseGardenClass: Double]

    /// Draws `shot` at 512 × 512 with the steady look of `tier` and measures every class.
    init(_ shot: PhaseGardenLitShot, tier: Int = 0, label: String) throws {
        let look: BloomLook = try PhaseGardenLitFixture.steadyLook(tier)
        let size: Int = PhaseGardenLitFixture.measureSize
        let drawing: PhaseGardenLitDrawing = try PhaseGardenLitFixture.drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let images: (whole: StillImage, bare: StillImage) = try PhaseGardenLitFixture.pair(drawing, host, size: size)
        PhaseGardenLitFixture.expectLit(drawing, label)
        PhaseGardenLitFixture.finish(host, label)
        self.init(whole: images.whole, bare: images.bare, footprint: try shot.footprint(look: look, size: size),
                  label: label)
    }

    /// Measures the drawn frames `whole` and `bare` over `footprint`.
    init(whole: StillImage, bare: StillImage, footprint: PhaseGardenFootprint, label: String) {
        id = label
        self.footprint = footprint
        self.whole = whole
        self.bare = bare
        means = PhaseGardenLitFixture.means(whole: whole, bare: bare, footprint, id: label)
    }

    /// The classes of the scene, visible or not.
    var held: Set<PhaseGardenClass> { footprint.picture.held }

    /// The pairs (brighter, darker) of the class order of the spec's still acceptance.
    static var orderPairs: [(PhaseGardenClass, PhaseGardenClass)] {
        var pairs: [(PhaseGardenClass, PhaseGardenClass)] = [
            (.badge, .gust), (.gust, .calm), (.petalRaised, .petalLow), (.pipLeft, .pipSpent),
            (.syncReached, .syncAhead),
        ]
        for bright in PhaseGardenClass.allCases where PhaseGardenClass.glowing.contains(bright) {
            for capped in PhaseGardenClass.allCases where !PhaseGardenClass.glowing.contains(capped) {
                pairs.append((bright, capped))
            }
        }
        return pairs
    }

    /// Checks SC-R03G2105-002's order.
    func checkOrder() {
        let everything: ProjectedCoverage = footprint.picture.silhouette(size: footprint.size) { _ in true }
        let backdrop: (mean: Double, pixels: Int) = PhaseGardenLitFixture.mean(whole, everything.background(margin: 1))
        print("PROBE lit-order \(id) backdrop \(String(format: "%.5f", backdrop.mean)) \(backdrop.pixels)")
        #expect(backdrop.pixels > 0, "\(id): no backdrop pixel")
        for (brighter, darker) in Self.orderPairs {
            guard let high = means[brighter], let low = means[darker] else { continue }
            #expect(high > low, "\(id): \(brighter) \(high) is not above \(darker) \(low)")
        }
        for shown in PhaseGardenClass.allCases {
            guard let mean = means[shown] else { continue }
            #expect(mean > backdrop.mean, "\(id): \(shown) \(mean) is not above the backdrop \(backdrop.mean)")
        }
    }
}

// MARK: - The still suite

/// The lit stills and the drawn state checks (see the file header).
@Suite(.serialized) @MainActor struct PhaseGardenLitStillTests {
    /// The stored still edge in pixels.
    static let size: Int = 256
    /// The edge of the draws the band is judged on, pixels.
    static let bandSize: Int = 1_024
    /// The least band gain of the glow and the largest band change at tier 3.
    static let bandGain: Double = 0.02
    static let bandUnchanged: Double = 0.005
    /// The largest luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// The least mean of the reached hold ring.
    static let holdLeast: Double = 0.55
    /// The largest chromaticity distance from the wilt frame's hue and the least linear red of such a pixel.
    static let hueRadius: Double = 0.05
    static let hueRed: Double = 0.05

    // MARK: - T-R03G2105-007, -011, -023 stills

    /// The class order of the five still scenes, their final pictures and files, and their replayed moves.
    @Test func litStillsShowTheLook() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        var held: Set<PhaseGardenClass> = []
        var measured: Set<PhaseGardenClass> = []
        var sums: String = ""
        for still in PhaseGardenLitFixture.stills {
            let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target(still.id, tick: still.tick)
            let focus: Int = PhaseGardenSceneCompiler.focusTick(shot.level, gusts: shot.gusts)
            #expect(focus == still.focus, "\(still.id): focus tick \(focus)")
            let measure: PhaseGardenMeasure = try PhaseGardenMeasure(shot, label: still.id)
            measure.checkOrder()
            #expect(measure.means[.beadPresent] != nil, "\(still.id): the present beads are visible")
            held.formUnion(measure.held)
            measured.formUnion(measure.means.keys)
            let hex: String = try Self.store(shot, folder: folder, runtime: runtime)
            sums += "\(hex)  \(still.id).png\n"
        }
        for shown in PhaseGardenClass.allCases where held.contains(shown) {
            #expect(measured.contains(shown), "\(shown) is skipped in every scene that holds it")
        }
        if let folder {
            let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
            try Data(sums.utf8).write(to: directory.appendingPathComponent("SHA256SUMS"))
        }
    }

    /// Draws the still of `shot`, stores it in `folder` when given, replays the stored moves to the same picture and
    /// returns the PNG's SHA-256.
    static func store(_ shot: PhaseGardenLitShot, folder: String?, runtime: String) throws -> String {
        let id: String = shot.level.id
        let entry: PhaseGardenCurriculumEntry = shot.entry
        let look: BloomLook = try PhaseGardenLitFixture.look()
        let fresh: String = PhaseGardenPlay(level: shot.level).fingerprint
        let image: StillImage = try PhaseGardenLitFixture.final(shot, look: look, size: size)
        #expect(StillProbe.litPixels(image) > 0, "\(id): an empty picture")
        let hex: String = try StillProbe.record(image, id: id, folder: folder)
        print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))

        let witness: BloomWitness = BloomWitness(
            target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
            solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
            contradictsFlag: false)
        var play: PhaseGardenPlay = PhaseGardenPlay(level: shot.level)
        let actions: [PhaseGardenAction] = PhaseGardenReplay.actions(for: witness, in: shot.level)
        #expect(actions.count == entry.moveCount + 1, "\(id): the stored moves and the commit")
        for action in actions {
            if case .failure(let refusal) = play.apply(action) { Issue.record("\(id): refused \(refusal.reason)") }
        }
        #expect(play.outcome == .solved, "\(id): the replay solves the level")
        #expect(play.gusts == entry.target, "\(id): the replay reaches the target")
        let before: String = play.fingerprint
        let replayed: PhaseGardenLitShot = PhaseGardenLitShot(entry: entry, gusts: play.gusts, tick: shot.tick,
                                                              step: nil)
        let again: StillImage = try PhaseGardenLitFixture.final(replayed, look: look, size: size)
        let replayHex: String = try StillProbe.record(again, id: id, folder: nil)
        print("PROBE replay-still \(id) \(replayHex == hex)")
        #expect(replayHex == hex, "\(id): the replayed run draws the still")
        #expect(play.fingerprint == before, "\(id): drawing changes no play state")
        #expect(PhaseGardenPlay(level: shot.level).fingerprint == fresh, "\(id): the same level")
        return hex
    }

    // MARK: - T-R03G2105-019 glow band and reversible step

    /// SC-R03G2105-005 at 1,024 px for all five stills, one host at a time.
    @Test func glowBandAndDarkBackdrop() throws {
        for still in PhaseGardenLitFixture.stills {
            let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target(still.id, tick: still.tick)
            for tier in [0, 3] {
                let look: BloomLook = try PhaseGardenLitFixture.steadyLook(tier)
                let plain: StillImage = try PhaseGardenLitFixture.plain(shot, look: look, size: Self.bandSize)
                let glowing: StillImage = try PhaseGardenLitFixture.final(shot, look: look, size: Self.bandSize)
                let picture: PhaseGardenPicture = try shot.picture(look: look)
                let band: GlowBandStatistic = PhaseGardenLitFixture.band(glowing, plain, picture, beyondAll: false)
                let label: String = "\(still.id) tier \(tier)"
                print("PROBE glow-band \(still.id) \(tier) \(Self.bandSize) \(String(format: "%.5f", band.gain))")
                #expect(band.band > 0, "\(label): the band holds no pixel")
                guard tier == 0 else {
                    #expect(abs(band.gain) < Self.bandUnchanged, "\(label) has no glow, gain \(band.gain)")
                    continue
                }
                #expect(band.gain >= Self.bandGain, "\(label): band gain \(band.gain)")
                let far: GlowBandStatistic = PhaseGardenLitFixture.band(glowing, plain, picture, beyondAll: true)
                let reach: ProjectedCoverage = picture.silhouette(size: Self.bandSize) { _ in true }
                    .dilated(radius: PhaseGardenLitFixture.farRadius)
                var largest: Double = 0
                for p in 0..<reach.cells.count where !reach.cells[p] {
                    largest = max(largest, FlashCounter.linearLuminance(rgba: glowing.rgba, offset: p * 4))
                }
                print("PROBE glow-backdrop \(still.id) \(String(format: "%.5f %.5f", far.far, largest)) "
                    + "\(far.farCount)")
                #expect(far.farCount > 0, "\(label): no backdrop beyond \(PhaseGardenLitFixture.farRadius) px")
                #expect(far.far < Self.farLimit, "\(label): far backdrop luminance \(far.far)")
                #expect(largest < Self.farLimit, "\(label): brightest far backdrop pixel \(largest)")
            }
        }
    }

    /// Forward frame i and backward frame N − i of the bloom cascade draw the same bytes, before and after the glow.
    @Test func cascadeStepIsReversible() throws {
        let look: BloomLook = try PhaseGardenLitFixture.look()
        let length: Int = 18
        let rest: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-042", tick: 6)
        let still: StillImage = try PhaseGardenLitFixture.plain(rest, look: look, size: Self.size)
        // Model: p 0.5, G 0.8333, O 0 at frame 9; p 0.9330, G 1, O 0.8325 at frame 15.
        let shares: [(frame: Int, share: Double, growth: Double, opening: Double)] = [
            (frame: 9, share: 0.5, growth: 0.8333, opening: 0), (frame: 15, share: 0.9330, growth: 1, opening: 0.8325),
        ]
        for (frame, share, growth, opening) in shares {
            let forward: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-042", from: 6, to: 7, frame: frame,
                                                                            length: length)
            let backward: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-042", from: 7, to: 6,
                                                                             frame: length - frame, length: length)
            let present: BloomPresent = forward.present
            #expect(present == backward.present, "frame \(frame): one present in both directions")
            #expect(abs(present.share - share) < 1e-4, "frame \(frame): share \(present.share)")
            #expect(abs(present.growth(hold: look.bloomHold) - growth) < 1e-4, "frame \(frame): growth")
            #expect(abs(present.opening(hold: look.bloomHold) - opening) < 1e-4, "frame \(frame): opening")
            let plain: StillImage = try PhaseGardenLitFixture.plain(forward, look: look, size: Self.size)
            let plainBack: StillImage = try PhaseGardenLitFixture.plain(backward, look: look, size: Self.size)
            let final: StillImage = try PhaseGardenLitFixture.final(forward, look: look, size: Self.size)
            let finalBack: StillImage = try PhaseGardenLitFixture.final(backward, look: look, size: Self.size)
            print("PROBE reversible pg-042-\(frame) \(plain == plainBack && final == finalBack)")
            #expect(plain == plainBack, "frame \(frame) forward and \(length - frame) backward")
            #expect(final == finalBack, "frame \(frame) forward and \(length - frame) backward with the glow")
            #expect(plain != still, "frame \(frame): the step moves the picture")
        }
    }

    // MARK: - T-R03G2105-015 drawn state checks

    /// Checks that the scene of `m` has exactly the corollas `open`, all dark, and no bloom light.
    static func checkDarkBloom(_ m: PhaseGardenMeasure, open: [Int], of flowers: Int) throws {
        let states: BloomStateUniforms = m.footprint.picture.states
        for flower in 0..<flowers {
            let share: Double = open.contains(flower) ? 1 : 0
            #expect(states.corollas[flower] == share, "\(m.id): corolla \(flower) at \(states.corollas[flower])")
            #expect(states.lights[flower] == 0, "\(m.id): flower \(flower) has a bloom light")
        }
        #expect(!m.held.contains(.petalLit) && !m.held.contains(.corollaLit), "\(m.id): no bloom light")
        for flower in open {
            let layer: (mask: ProjectedCoverage, bordered: Bool) = m.footprint.visible(
                petals: false, least: PhaseGardenLitFixture.leastPixels) { (piece: PhaseGardenPiece) -> Bool in
                    piece.kind == .corolla && piece.index == flower
                }
            let reading: (mean: Double, pixels: Int) = PhaseGardenLitFixture.mean(m.bare, layer.mask)
            print("PROBE dark-corolla \(m.id) \(flower) \(String(format: "%.5f", reading.mean)) \(reading.pixels)")
            #expect(reading.pixels >= PhaseGardenLitFixture.leastPixels, "\(m.id): corolla \(flower) is visible")
            #expect(PhaseGardenLitFixture.isAtMost(reading.mean, PhaseGardenLitFixture.cap),
                    "\(m.id): corolla \(flower) mean \(reading.mean)")
        }
        let dark: Double = try #require(m.means[.corollaDark], "\(m.id): the dark corollas are visible")
        #expect(PhaseGardenLitFixture.isAtMost(dark, PhaseGardenLitFixture.cap), "\(m.id): dark corolla mean \(dark)")
    }

    /// The pixels of `image` outside `mask` with a chromaticity within `hueRadius` of `hue` and red above `hueRed`.
    static func huePixels(_ image: StillImage, hue: SIMD3<Double>, outside mask: ProjectedCoverage?) -> Int {
        var count: Int = 0
        for p in 0..<(image.width * image.height) where !(mask?.cells[p] ?? false) {
            let c: SIMD3<Double> = PhaseGardenLitFixture.linear(image, p)
            guard c.x > hueRed else { continue }
            let offset: SIMD3<Double> = c / (c.x + c.y + c.z) - hue
            if (offset * offset).sum().squareRoot() < hueRadius { count += 1 }
        }
        return count
    }

    /// The wilt frame of `m` is red and capped, and no other pixel has its hue beyond what `quiet`, the same level's
    /// target at the same tick, shows.
    static func checkFrame(_ m: PhaseGardenMeasure, quiet: PhaseGardenLitShot) throws {
        let layer: (mask: ProjectedCoverage, bordered: Bool) = m.footprint.visible(
            .frame, least: PhaseGardenLitFixture.leastPixels)
        let colour: (mean: SIMD3<Double>, pixels: Int) = layer.mask.meanColour(rgba: m.bare.rgba,
                                                                               decode: FlashCounter.decodeTable)
        let luminance: Double = LitShading.luminance(colour.mean)
        print("PROBE wilt-frame \(m.id) \(String(format: "%.5f", luminance)) \(colour.pixels)")
        #expect(colour.pixels >= PhaseGardenLitFixture.leastPixels, "\(m.id): the frame is visible")
        #expect(colour.mean.x > 2 * colour.mean.y && colour.mean.x > 2 * colour.mean.z,
                "\(m.id): the frame is red: \(colour.mean)")
        #expect(PhaseGardenLitFixture.isAtMost(luminance, PhaseGardenLitFixture.cap), "\(m.id): frame \(luminance)")
        let sum: Double = colour.mean.x + colour.mean.y + colour.mean.z
        try #require(sum > 0, "\(m.id): a black frame has no hue")
        let hue: SIMD3<Double> = colour.mean / sum
        let frame: ProjectedCoverage = m.footprint.picture.silhouette(size: m.footprint.size) { $0.shown == .frame }
        let calm: StillImage = try PhaseGardenLitFixture.plain(quiet, look: m.footprint.look, size: m.footprint.size)
        let noise: Int = huePixels(calm, hue: hue, outside: nil)
        let stray: Int = huePixels(m.whole, hue: hue, outside: frame.dilated(radius: 1))
        let seen: Int = huePixels(m.whole, hue: hue, outside: nil)
        print("PROBE wilt-hue \(m.id) \(stray) noise \(noise) control \(seen)")
        #expect(stray <= noise, "\(m.id): \(stray) pixels of the frame's red elsewhere, \(noise) without a frame")
        #expect(seen > noise, "\(m.id): the hue test sees the frame")
    }

    /// The petals of `flower` are drawn grey: they agree with the twin, and not with the twin of a healthy flower.
    static func checkGrey(_ m: PhaseGardenMeasure, flower: Int, of flowers: Int) {
        for k in 0..<flowers {
            let grey: Double = m.footprint.picture.states.greys[k]
            #expect(grey == (k == flower ? 1 : 0), "\(m.id): flower \(k) has grey \(grey)")
        }
        let layer: (mask: ProjectedCoverage, bordered: Bool) = m.footprint.visible(
            petals: true, least: PhaseGardenLitFixture.leastPixels) { (piece: PhaseGardenPiece) -> Bool in
                piece.index == flower
            }
        let wilted: (share: Double, pixels: Int) = PhaseGardenLitFixture.agreement(
            m.whole, m.footprint, mask: layer.mask, petals: true)
        let healthy: (share: Double, pixels: Int) = PhaseGardenLitFixture.agreement(
            m.whole, m.footprint, mask: layer.mask, petals: true, grey: 0)
        print("PROBE grey-flower \(m.id) \(flower) \(String(format: "%.3f %.3f", wilted.share, healthy.share)) "
            + "\(wilted.pixels)")
        #expect(wilted.pixels >= PhaseGardenLitFixture.leastPixels, "\(m.id): petals of flower \(flower) are visible")
        let least: Double = layer.bordered ? PhaseGardenLitFixture.borderedShare : PhaseGardenLitFixture.twinShare
        #expect(wilted.share >= least, "\(m.id): the wilted flower is grey on \(wilted.share) of its pixels")
        #expect(healthy.share < PhaseGardenLitFixture.borderedShare, "\(m.id): a healthy flower looks the same")
    }

    /// The four states no still holds, at 512 px, not stored.
    @Test func drawnChecks() throws {
        // Two of three corollas are open and dark; the level has no hold and draws in amber.
        let cascade: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-022", tick: 1)
        #expect(cascade.level.hold == 0 && cascade.palette == .amber && cascade.level.flowerCount == 3)
        let first: PhaseGardenMeasure = try PhaseGardenMeasure(cascade, label: "pg-022-1")
        first.checkOrder()
        try Self.checkDarkBloom(first, open: [1, 2], of: 3)
        #expect(!first.held.contains(.holdAhead) && !first.held.contains(.holdReached), "no hold ring")
        #expect(first.means[.pipLeft] != nil && first.means[.pipSpent] != nil, "a left and a spent pip are visible")

        // A lost garden: every corolla is open at once, and none is lit.
        let lost: PhaseGardenLitShot = try PhaseGardenLitShot.start("pg-005", tick: 4)
        #expect(lost.gusts.values == [1, 2, 0], "pg-005 starts with loop \(lost.gusts.line)")
        #expect(try lost.snapshot().verdict == "wilted:2:0")
        let second: PhaseGardenMeasure = try PhaseGardenMeasure(lost, label: "pg-005-start-4")
        second.checkOrder()
        try Self.checkDarkBloom(second, open: [0, 1], of: 2)

        // The wilt: a dim red frame and a grey flower.
        let wilt: PhaseGardenLitShot = try PhaseGardenLitShot.start("pg-061", tick: 6)
        #expect(try wilt.snapshot().verdict == "wilted:6:2")
        let third: PhaseGardenMeasure = try PhaseGardenMeasure(wilt, label: "pg-061-start-6")
        third.checkOrder()
        try Self.checkFrame(third, quiet: try PhaseGardenLitShot.target("pg-061", tick: 6))
        Self.checkGrey(third, flower: 2, of: 3)

        // The hold is reached (model: mean 0.8531 on 2,387 px).
        let fourth: PhaseGardenMeasure = try PhaseGardenMeasure(try PhaseGardenLitShot.target("pg-001", tick: 4),
                                                                label: "pg-001-4")
        fourth.checkOrder()
        let ring: Double = try #require(fourth.means[.holdReached], "the reached hold ring is visible")
        #expect(ring >= Self.holdLeast, "hold ring mean \(ring)")
    }

    // MARK: - T-R03G2105-023 tiers

    /// The class order of pg-021 holds at every lower tier.
    @Test func tiersKeepTheLook() throws {
        for tier in 1...3 {
            let measure: PhaseGardenMeasure = try PhaseGardenMeasure(
                try PhaseGardenLitShot.target("pg-021", tick: 4), tier: tier, label: "pg-021-t\(tier)")
            measure.checkOrder()
            for shown in [PhaseGardenClass.beadPresent, .petalLit, .corollaLit] {
                let mean: Double = try #require(measure.means[shown], "tier \(tier): \(shown) is visible")
                #expect(mean > PhaseGardenLitFixture.cap, "tier \(tier): \(shown) \(mean) glows")
            }
        }
    }
}
#endif
