// PendulumTimeglassLitStillTests — feature R03-G19-05 T-R03G1905-018, -022, -030 (agent A) (US2; US3; US5;
// FR-R03G1905-004 … 006, 009 … 011; SC-R03G1905-002, 004, 005, 008; spec §Replay; plan row 28). Real GL frames of the
// lit Pendulum Timeglass, compared with the CPU twin and with each other, never with a stored picture.
//   - litStillsShowTheLook: pt-001, 021, 041, 061 and 081 at their targets and focus ticks (10, 5, 10, 5, 5), tier 0,
//     beat 0, at rest, through `PendulumTimeglassLitDrawing.effectScene` at 256 × 256: prints `PROBE lit-still <id>
//     <runtime> sha256=<hex>`; when `VC_WRITE_STILLS` names a folder the PNGs and one `SHA256SUMS` (shasum format, the
//     five files) are written there. Each stored witness, replayed through `PendulumTimeglassReplay.actions` on a fresh
//     play, reaches the target and draws the same PNG (`PROBE replay-still <id> <equal>`); no play state changes.
//   - classesKeepTheOrder: the five scenes at 512 × 512 before the glow with pulse and rhythm 0. Present echoes, lit
//     marks and rings are each above every capped class, brass and bobs above the bed, the bed above the shadows and
//     every class but the shadows above the backdrop (`PROBE lit-order <id> <class> <mean> <pixels>`, or `skipped`
//     below 4 px); a class skipped in every scene that holds it fails.
//   - ghostsAheadAreGlass: pt-058's start between ticks 0 and 1 (frame 9 of 18) and pt-093's target at tick 9 keep the
//     same order and show future echoes darker than the present ones.
//   - glowBandAndDarkBackdrop: at 512 px the glow raises the 4-px band outside the glowing silhouettes by ≥ 0.02 in 5
//     of 5 and leaves the backdrop beyond 16 px below 0.05; at tier 3 the band changes by < 0.005
//     (`PROBE glow-band <id> <gain>`).
//   - contactIsRedAndDark, passedContactShowsNoRed, brassLevelDrawsItsPalette: pt-058's contact frame; pt-049 at tick
//     8, both bobs on mark 4 after `synced:7`, with no pixel of the contact's hue above the noise measured on pt-021
//     (the same palette) and pt-058 as the positive control; pt-008.
//   - aStepBackDrawsTheSameFrame: frame 9 of N = 18 of pt-058's step 0 → 1 and of the step 1 → 0 are byte-equal, in the
//     drawing and in the final render (`PROBE reversible <id> <equal>`).
// How a class is measured: `TimeglassFootprint` rasterises the scene's pieces on the CPU (triangles of one code, of
// one tick for echoes, deformed by the twin) with a depth test, so each pixel has the piece in front, and shades it
// with the twin. A class mask is its visible pixels without their one-pixel border (with it for a class of fewer than
// 4 inner pixels). On every measured frame the drawn bytes equal the twin's within 4 on at least 90 % of a mask's
// pixels (50 % for a bordered mask; pixels where two pieces share one depth are left out; `PROBE lit-twin <id>
// <class> <share> <pixels>`), so a wrong state or colour fails by itself.
// This file also holds the fixture shared by the three lit suites. Every host is destroyed with no leaked GPU object.
// No clock, no random source, no wall-clock assert.
#if os(iOS)
import Foundation
import PendulumTimeglassCore
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import PendulumTimeglassExperience
@testable import PendulumTimeglassScene

// MARK: - Fixture of the lit suites

/// One drawn moment: a level, a schedule and a tick, or a frame of the step between two adjacent ticks.
struct TimeglassLitShot {
    let entry: TimeglassCurriculumEntry
    let schedule: TimeglassSchedule
    /// The tick at rest; the start tick of a step.
    let tick: Int
    /// The step's end tick, frame and length; nil at rest.
    let step: (to: Int, frame: Int, length: Int)?

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String) throws -> TimeglassCurriculumEntry {
        let curriculum: PendulumTimeglassCurriculum = try PendulumTimeglassCurriculum.load()
        for candidate in curriculum.entries where candidate.level.id == id { return candidate }
        throw MissingTimeglassLevel(id: id)
    }

    /// The target of `id` at rest on `tick` (nil: its focus tick).
    static func target(_ id: String, tick: Int? = nil) throws -> TimeglassLitShot {
        let entry: TimeglassCurriculumEntry = try entry(id)
        let shown: Int = tick ?? PendulumTimeglassSceneCompiler.focusTick(entry.level, entry.target)
        return TimeglassLitShot(entry: entry, schedule: entry.target, tick: shown, step: nil)
    }

    /// Frame `frame` of `length` of the target's step `from` → `to`.
    static func target(_ id: String, from: Int, to: Int, frame: Int, length: Int = 18) throws -> TimeglassLitShot {
        let entry: TimeglassCurriculumEntry = try entry(id)
        return TimeglassLitShot(entry: entry, schedule: entry.target, tick: from, step: (to, frame, length))
    }

    /// Frame `frame` of `length` of the start schedule's step `from` → `to`.
    static func start(_ id: String, from: Int, to: Int, frame: Int, length: Int = 18) throws -> TimeglassLitShot {
        let entry: TimeglassCurriculumEntry = try entry(id)
        return TimeglassLitShot(entry: entry, schedule: entry.level.startSchedule, tick: from,
                                step: (to, frame, length))
    }

    /// The level's palette and variety.
    var palette: TimeglassPalette { TimeglassPalette(name: entry.palette) }
    var variety: TimeglassVariety { TimeglassVariety(entry: entry) }

    /// The drawn present: at rest on `tick`, or the shared blend's.
    var present: TimeglassPresent {
        guard let step, let blend = TickBlend(from: tick, to: step.to, frame: step.frame, length: step.length) else {
            return TimeglassPresent(tick: tick)
        }
        return TimeglassPresent(blend: blend)
    }

    /// The compiled scene of the present's lower tick.
    func snapshot(tier: Int = 0) throws -> TimeglassSceneSnapshot {
        try PendulumTimeglassSceneCompiler.compile(entry.level, schedule: schedule, tick: present.tick, tier: tier)
    }

    /// The CPU picture at `size` × `size` with `look`.
    func footprint(look: TimeglassLook, size: Int) throws -> TimeglassFootprint {
        try TimeglassFootprint(snapshot: try snapshot(tier: look.tier), level: entry.level, present: present,
                               look: look, palette: palette, variety: variety, size: size)
    }
}

/// One class piece of a lit scene: the triangles of one code (echoes: of one tick) of one part, at the drawn present.
struct TimeglassPiece {
    /// The part's kind and index.
    let kind: TimeglassPartKind
    let index: Int
    /// The part code; the tick for echoes; 0 for a part without codes.
    let code: Int
    /// The twin's class of the piece.
    let partClass: TimeglassPartClass
    /// The piece's triangles, deformed by the twin.
    let mesh: Mesh
}

/// The front point of one pixel: the piece in front and the interpolated world position and normal.
struct TimeglassSample {
    var piece: Int
    var position: SIMD3<Double>
    var normal: SIMD3<Double>
    /// Whether another piece lies at the same depth (two bobs on one place), so either may be drawn.
    var contested: Bool
}

/// The CPU picture of a lit scene before the glow: per pixel the piece in front (rows top down, like `StillImage`),
/// with the twin's inputs. The test's expectation comes from the contracts (codes, bands, deformation, classes) and
/// the scene compiler only. Pure and deterministic; it names no shader and no drawing.
struct TimeglassFootprint {
    /// Edge in pixels.
    let size: Int
    /// The pieces in part and code order.
    let pieces: [TimeglassPiece]
    /// Per pixel the front point; `piece` −1 where the backdrop shows.
    let samples: [TimeglassSample]
    /// The scene's states at the drawn present, its look, palette and variety.
    let states: TimeglassStateUniforms
    let look: TimeglassLook
    let palette: TimeglassPalette
    let variety: TimeglassVariety
    /// The camera's eye and view-projection at aspect 1.
    let eye: SIMD3<Double>
    let viewProjection: Mat4

    /// The classes that glow.
    static let glowing: Set<TimeglassPartClass> = [.echoPresent, .markLit, .ringSynced]

    /// The footprint of `snapshot` of `level` at `present` and `size` × `size`.
    init(snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel, present: TimeglassPresent,
         look: TimeglassLook, palette: TimeglassPalette, variety: TimeglassVariety, size: Int) throws {
        let states: TimeglassStateUniforms = TimeglassStateUniforms(snapshot: snapshot, level: level, present: present)
        let camera: OrbitCamera = PendulumTimeglassSceneCompiler.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        var pieces: [TimeglassPiece] = []
        for part in snapshot.parts {
            pieces += try Self.pieces(of: part, snapshot: snapshot, level: level, states: states)
        }
        self.size = size
        self.pieces = pieces
        self.states = states
        self.look = look
        self.palette = palette
        self.variety = variety
        self.eye = SIMD3<Double>(camera.eye.x, camera.eye.y, camera.eye.z)
        self.viewProjection = matrix
        self.samples = Self.front(pieces, viewProjection: matrix, size: size)
    }

    /// The pieces of `part`: triangles grouped by the code of all three vertices (echoes: by the band rule's tick),
    /// each deformed by `TimeglassShading.deformed`. A triangle of mixed codes fails the test.
    static func pieces(of part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel,
                       states: TimeglassStateUniforms) throws -> [TimeglassPiece] {
        let coded: Mesh? = try TimeglassPartCodes.coded(part, snapshot: snapshot, level: level)
        let mesh: Mesh = coded ?? part.mesh
        var codes: [Int] = [Int](repeating: 0, count: mesh.positions.count)
        for v in 0..<codes.count {
            if part.kind == .echoes {
                codes[v] = TimeglassPartCodes.echoTick(z: mesh.positions[v].z)
            } else if coded != nil {
                codes[v] = VertexCode.code(uvx: mesh.uvs[v].x, scale: TimeglassPartCodes.scale)
            }
        }
        var byCode: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let a: Int = codes[Int(mesh.indices[t * 3])]
            let b: Int = codes[Int(mesh.indices[t * 3 + 1])]
            let c: Int = codes[Int(mesh.indices[t * 3 + 2])]
            guard a == b, b == c else {
                XCTFail("\(part.kind.rawValue) \(part.index): triangle \(t) joins codes \(a), \(b) and \(c)")
                continue
            }
            byCode[a, default: []].append(t)
        }
        var out: [TimeglassPiece] = []
        for code in byCode.keys.sorted() {
            let triangles: [Int] = byCode[code] ?? []
            var piece: Mesh = mesh.subMesh(triangles: triangles)
            // `subMesh` keeps every vertex, so the piece's own height is read at one of its corners.
            let z: Double = mesh.positions[Int(mesh.indices[(triangles.first ?? 0) * 3])].z
            let partClass: TimeglassPartClass = TimeglassShading.partClass(kind: part.kind, index: part.index,
                                                                           code: code, z: z, states: states)
            for v in 0..<piece.positions.count {
                let p: Vec3 = piece.positions[v], n: Vec3 = piece.normals[v]
                let moved: (position: SIMD3<Double>, normal: SIMD3<Double>) = TimeglassShading.deformed(
                    kind: part.kind, index: part.index, code: code, position: SIMD3<Double>(p.x, p.y, p.z),
                    normal: SIMD3<Double>(n.x, n.y, n.z), states: states)
                piece.positions[v] = Vec3(moved.position.x, moved.position.y, moved.position.z)
                piece.normals[v] = Vec3(moved.normal.x, moved.normal.y, moved.normal.z)
            }
            out.append(TimeglassPiece(kind: part.kind, index: part.index, code: code, partClass: partClass,
                                      mesh: piece))
        }
        return out
    }

    /// Two surfaces closer than this in normalised depth count as one place.
    static let sameDepth: Double = 2e-6

    /// Per pixel the nearest triangle at the pixel centre (depth test "less"), with perspective-correct position and
    /// normal; a triangle with a vertex behind the eye is skipped.
    static func front(_ pieces: [TimeglassPiece], viewProjection: Mat4, size: Int) -> [TimeglassSample] {
        let empty: TimeglassSample = TimeglassSample(piece: -1, position: .zero, normal: .zero, contested: false)
        var samples: [TimeglassSample] = [TimeglassSample](repeating: empty, count: size * size)
        var depth: [Double] = [Double](repeating: 1, count: size * size)
        let scale: Double = Double(size)
        for (number, piece) in pieces.enumerated() {
            let mesh: Mesh = piece.mesh
            var points: [SIMD4<Double>] = []
            points.reserveCapacity(mesh.positions.count)
            for position in mesh.positions {
                let clip: Vec4 = viewProjection * Vec4(position, 1)
                let w: Double = clip.w > 1e-9 ? 1 / clip.w : 0
                points.append(SIMD4<Double>((clip.x * w * 0.5 + 0.5) * scale, (0.5 - clip.y * w * 0.5) * scale,
                                            clip.z * w, w))
            }
            for t in 0..<mesh.triangleCount {
                let ia: Int = Int(mesh.indices[t * 3]), ib: Int = Int(mesh.indices[t * 3 + 1])
                let ic: Int = Int(mesh.indices[t * 3 + 2])
                let a: SIMD4<Double> = points[ia], b: SIMD4<Double> = points[ib], c: SIMD4<Double> = points[ic]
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
                        let z: Double = u * a.z + v * b.z + s * c.z
                        let p: Int = y * size + x
                        let shared: Bool = samples[p].piece >= 0 && samples[p].piece != number
                            && abs(z - depth[p]) <= sameDepth
                        guard z < depth[p] else {
                            if shared { samples[p].contested = true }
                            continue
                        }
                        depth[p] = z
                        let ku: Double = u * a.w, kv: Double = v * b.w, ks: Double = s * c.w
                        let k: Double = 1 / (ku + kv + ks)
                        samples[p] = TimeglassSample(
                            piece: number,
                            position: (point(mesh.positions[ia]) * ku + point(mesh.positions[ib]) * kv
                                + point(mesh.positions[ic]) * ks) * k,
                            normal: (point(mesh.normals[ia]) * ku + point(mesh.normals[ib]) * kv
                                + point(mesh.normals[ic]) * ks) * k,
                            contested: shared)
                    }
                }
            }
        }
        return samples
    }

    /// A `Vec3` as a SIMD vector.
    static func point(_ v: Vec3) -> SIMD3<Double> { SIMD3<Double>(v.x, v.y, v.z) }

    /// The classes with at least one piece, visible or not.
    var held: Set<TimeglassPartClass> { Set(pieces.map { $0.partClass }) }

    /// The pixels where a piece accepted by `wanted` is in front, without their one-pixel border when at least
    /// `least` pixels remain; a small class keeps its border (`bordered`).
    func visible(least: Int, _ wanted: (TimeglassPiece) -> Bool) -> (mask: ProjectedCoverage, bordered: Bool) {
        let accepted: [Bool] = pieces.map(wanted)
        var cells: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<cells.count where samples[p].piece >= 0 { cells[p] = accepted[samples[p].piece] }
        let whole: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells)
        let inner: ProjectedCoverage = whole.eroded(radius: 1)
        return inner.count >= least ? (inner, false) : (whole, true)
    }

    /// The silhouette of the pieces accepted by `wanted`, whatever lies in front of them.
    func silhouette(_ wanted: (TimeglassPiece) -> Bool) -> ProjectedCoverage {
        ProjectedCoverage.mask(pieces.filter(wanted).map { $0.mesh }, viewProjection: viewProjection, size: size)
    }

    /// The twin's linear colour at pixel `p` of a part, before the fit's encoding, or nil on the backdrop.
    func shaded(_ p: Int, beat: Int = 0) -> SIMD3<Double>? {
        let sample: TimeglassSample = samples[p]
        guard sample.piece >= 0 else { return nil }
        let piece: TimeglassPiece = pieces[sample.piece]
        let inputs: TimeglassShadeInputs = Self.inputs(kind: piece.kind, index: piece.index, code: piece.code,
                                                       y: sample.position.y, states: states, look: look,
                                                       palette: palette, variety: variety, beat: beat)
        return LitShading.fitted(TimeglassShading.linear(class: piece.partClass, normal: sample.normal,
                                                         toViewer: eye - sample.position, look: look,
                                                         inputs: inputs))
    }

    /// The twin's inputs of a point of part (`kind`, `index`) with `code` (echoes: the tick) at height `y`, as
    /// contracts/look.md assigns them: the pendulum's colour, the ghost, sand and presence of the tick, the on-mark
    /// weight, the slot in use, the beat's gains and the film.
    static func inputs(kind: TimeglassPartKind, index: Int, code: Int, y: Double, states: TimeglassStateUniforms,
                       look: TimeglassLook, palette: TimeglassPalette, variety: TimeglassVariety, beat: Int,
                       coded: Bool = true) -> TimeglassShadeInputs {
        let colours: [SIMD3<Double>] = look.colours(palette)
        let pendulum: Int = kind == .marks || kind == .verdict ? (coded ? code : 0) : index
        var inputs: TimeglassShadeInputs = TimeglassShadeInputs(colour: colours[min(max(pendulum, 0), 3)])
        inputs.night = look.backdrop(palette).inner
        inputs.ghostGlow = variety.ghostGlow
        inputs.filmThickness = TimeglassShading.filmThickness(y: y, look: look)
        let period: Int = look.beatPeriod(variety: variety)
        switch kind {
        case .echoes:
            inputs.weight = TimeglassShading.ghostWeight(age: abs(Double(code) - states.present.tau), look: look,
                                                         variety: variety)
            inputs.sand = states.sand(tick: code)
            inputs.presence = states.presence(tick: code)
            inputs.pulse = TimeglassShading.pulse(tick: code, horizon: states.horizon, sand: inputs.sand, look: look,
                                                  beat: beat, period: period)
            inputs.breath = TimeglassShading.breath(look: look, beat: beat, period: period)
        case .marks:
            if coded, code >= 0, code < states.pendulumCount { inputs.onMark = states.onMark[code] }
        case .dial:
            guard coded else { break }
            if code == states.slots.x { inputs.slotUse += 1 - states.present.share }
            if code == states.slots.y { inputs.slotUse += states.present.share }
        default: break
        }
        return inputs
    }
}

/// The drawings and measurements the lit suites share.
@MainActor
enum TimeglassLitFixture {
    /// The levels drawn as stills, the first of each band.
    static let stillIDs: [String] = ["pt-001", "pt-021", "pt-041", "pt-061", "pt-081"]
    /// Their focus ticks at the target.
    static let stillTicks: [Int] = [10, 5, 10, 5, 5]
    /// The measuring edge in pixels.
    static let measureSize: Int = 512
    /// A class with fewer visible pixels is skipped.
    static let leastPixels: Int = 4

    /// The standard look of `tier`.
    static func look(_ tier: Int = 0) throws -> TimeglassLook { try TimeglassLookTable.standard.look(tier: tier) }

    /// The standard look of `tier` with the pulse and rhythm amplitudes 0.
    static func steadyLook(_ tier: Int = 0) throws -> TimeglassLook {
        let l: TimeglassLook = try look(tier)
        return try TimeglassLook(
            tier: l.tier, light: l.light, bedAlbedo: l.bedAlbedo, brassAlbedo: l.brassAlbedo,
            steelAlbedo: l.steelAlbedo, bedCore: l.bedCore, brassCore: l.brassCore, steelCore: l.steelCore,
            bobTint: l.bobTint, sandTint: l.sandTint, glassTint: l.glassTint, echoShare: l.echoShare,
            ghostLife: l.ghostLife, ghostCurve: l.ghostCurve, ghostFloor: l.ghostFloor, presentLevel: l.presentLevel,
            markLevel: l.markLevel, ringLevel: l.ringLevel, dimLevel: l.dimLevel, heldCore: l.heldCore,
            slotGain: l.slotGain, filmMin: l.filmMin, filmMax: l.filmMax, filmIndex: l.filmIndex,
            filmShare: l.filmShare, pulseLength: l.pulseLength, pulseAmplitude: 0, rhythmAmplitude: 0,
            beatPeriod: l.beatPeriod, transitionFrames: l.transitionFrames, palettes: l.palettes,
            backdrops: l.backdrops, glow: l.glow)
    }

    /// The lit drawing of `shot` with `look`, beat 0, without a glow.
    static func drawing(_ shot: TimeglassLitShot, look: TimeglassLook) throws -> PendulumTimeglassLitDrawing {
        let drawing: PendulumTimeglassLitDrawing = try PendulumTimeglassLitDrawing(
            level: shot.entry.level, schedule: shot.schedule, tick: shot.tick, look: look, palette: shot.palette,
            variety: shot.variety, reduceFlashing: false)
        prepare(drawing, shot)
        return drawing
    }

    /// The final render of `shot` with `look`, beat 0: the effect scene with the look's glow, and its drawing.
    static func finalScene(_ shot: TimeglassLitShot, look: TimeglassLook, reduceFlashing: Bool = false) throws
        -> (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) {
        let scene: EffectScene = try PendulumTimeglassLitDrawing.effectScene(
            level: shot.entry.level, schedule: shot.schedule, tick: shot.tick, look: look, palette: shot.palette,
            variety: shot.variety, reduceFlashing: reduceFlashing)
        guard let drawing = PendulumTimeglassLitDrawing.litDrawing(of: scene) else {
            throw MissingTimeglassLevel(id: "\(shot.entry.level.id): the effect scene holds no lit drawing")
        }
        prepare(drawing, shot)
        return (scene, drawing)
    }

    /// Beat 0 and the frame of the shot's step.
    private static func prepare(_ drawing: PendulumTimeglassLitDrawing, _ shot: TimeglassLitShot) {
        drawing.setBeat(0)
        if let step = shot.step {
            drawing.setTransition(from: shot.tick, to: step.to, frame: step.frame, length: step.length)
        }
    }

    /// One `size` × `size` frame of `host`.
    static func frame(_ host: RenderHost, size: Int, time: Double = 0) throws -> StillImage {
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: time)
        XCTAssertEqual(image.width, image.height, "a square frame")
        return image
    }

    /// Checks that `drawing` drew lit, with every part coded and no refused scene.
    static func expectLit(_ drawing: PendulumTimeglassLitDrawing, _ label: String) {
        XCTAssertNil(drawing.fallbackReason, "\(label): \(drawing.fallbackReason ?? "")")
        XCTAssertNil(drawing.codeReason, "\(label): \(drawing.codeReason ?? "")")
        XCTAssertNil(drawing.sceneReason, "\(label): \(drawing.sceneReason ?? "")")
    }

    /// Destroys `host` and checks that no GPU object leaked.
    static func finish(_ host: RenderHost, _ label: String) {
        XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "\(label): leaked GPU objects")
    }

    /// One frame of `shot`'s lit drawing with `look` on its own host, without a glow.
    static func plain(_ shot: TimeglassLitShot, look: TimeglassLook, size: Int) throws -> StillImage {
        let id: String = shot.entry.level.id
        let drawing: PendulumTimeglassLitDrawing = try drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try frame(host, size: size)
        expectLit(drawing, id)
        finish(host, id)
        return image
    }

    /// One frame of `shot`'s final render with `look` on its own host.
    static func final(_ shot: TimeglassLitShot, look: TimeglassLook, size: Int) throws -> StillImage {
        let id: String = shot.entry.level.id
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let image: StillImage = try frame(host, size: size)
        expectLit(made.drawing, id)
        XCTAssertNil(made.scene.lastError, "\(id): \(String(describing: made.scene.lastError))")
        XCTAssertEqual(made.scene.bypassEffects, look.glow == nil, "\(id): the glow runs when the tier has one")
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

    /// A luminance as an sRGB byte value 0 … 1, for comparing within one 8-bit step.
    static func encoded(_ value: Double) -> Double {
        LitShading.encode(SIMD3<Double>(repeating: value)).x
    }
}

// MARK: - The still suite

/// The lit stills and the drawn state checks (see the file header).
@MainActor
final class PendulumTimeglassLitStillTests: XCTestCase {
    /// The stored still edge in pixels.
    static let size: Int = 256
    /// The least band gain of the glow and the largest band change at tier 3.
    static let bandGain: Double = 0.02
    static let bandUnchanged: Double = 0.005
    /// The edge of the draws that the band is judged on, pixels (the glowing beads are too small at 512 px).
    static let bandSize: Int = 1_024
    /// The band's width and the distance of the far backdrop, pixels.
    static let bandRadius: Int = 4
    static let farRadius: Int = 16
    /// The largest mean luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// The largest byte difference of a pixel that agrees with the twin.
    static let twinTolerance: Int = 4
    /// The least share of agreeing pixels in a mask without and with its border.
    static let twinShare: Double = 0.9
    static let borderedShare: Double = 0.5
    /// The largest chromaticity distance from the contact's hue and the least linear red of such a pixel.
    static let hueRadius: Double = 0.05
    static let hueRed: Double = 0.05

    /// A frame measured class by class.
    struct Measure {
        let id: String
        /// The classes of the scene, visible or not.
        let held: Set<TimeglassPartClass>
        /// The mean luminance of each class with enough visible pixels.
        let means: [TimeglassPartClass: Double]
        let footprint: TimeglassFootprint
        let image: StillImage
    }

    /// Draws `shot` before the glow with pulse and rhythm 0 at 512 × 512, prints every class's mean and compares each
    /// mask with the twin.
    static func measure(_ shot: TimeglassLitShot) throws -> Measure {
        let id: String = shot.entry.level.id
        let look: TimeglassLook = try TimeglassLitFixture.steadyLook()
        let image: StillImage = try TimeglassLitFixture.plain(shot, look: look, size: TimeglassLitFixture.measureSize)
        let footprint: TimeglassFootprint = try shot.footprint(look: look, size: image.width)
        var means: [TimeglassPartClass: Double] = [:]
        for partClass in TimeglassPartClass.allCases where footprint.held.contains(partClass) {
            let layer: (mask: ProjectedCoverage, bordered: Bool) = footprint.visible(
                least: TimeglassLitFixture.leastPixels) { $0.partClass == partClass }
            let reading: (mean: Double, pixels: Int) = TimeglassLitFixture.mean(image, layer.mask)
            guard reading.pixels >= TimeglassLitFixture.leastPixels else {
                print("PROBE lit-order \(id) \(partClass) skipped \(reading.pixels)")
                continue
            }
            means[partClass] = reading.mean
            print("PROBE lit-order \(id) \(partClass) \(String(format: "%.5f", reading.mean)) \(reading.pixels)")
            let twin: (share: Double, pixels: Int) = twinShare(image, footprint, mask: layer.mask)
            print("PROBE lit-twin \(id) \(partClass) \(String(format: "%.3f", twin.share)) \(twin.pixels)")
            guard twin.pixels >= TimeglassLitFixture.leastPixels else { continue }
            XCTAssertGreaterThanOrEqual(twin.share, layer.bordered ? borderedShare : twinShare,
                                        "\(id): \(partClass) differs from the twin")
        }
        return Measure(id: id, held: footprint.held, means: means, footprint: footprint, image: image)
    }

    /// The share of `mask`'s pixels whose three bytes are within the tolerance of the twin's, and the pixels compared:
    /// not those where two pieces lie at one depth (pt-058's and pt-049's bobs meet), whose winner the depth test's
    /// last bit decides.
    static func twinShare(_ image: StillImage, _ footprint: TimeglassFootprint,
                          mask: ProjectedCoverage) -> (share: Double, pixels: Int) {
        var agreeing: Int = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] && !footprint.samples[p].contested {
            guard let linear = footprint.shaded(p) else { continue }
            let wanted: SIMD3<Double> = LitShading.encode(linear)
            var worst: Int = 0
            for c in 0..<3 { worst = max(worst, abs(Int(image.rgba[p * 4 + c]) - ParityGrid.byte(wanted[c]))) }
            if worst <= twinTolerance { agreeing += 1 }
            pixels += 1
        }
        return (pixels > 0 ? Double(agreeing) / Double(pixels) : 0, pixels)
    }

    /// Checks SC-002's order on `m`: glowing classes above every capped class, brass and bobs above the bed, the bed
    /// above the shadows, and every class but the shadows above the backdrop.
    static func checkOrder(_ m: Measure) {
        let everything: ProjectedCoverage = m.footprint.silhouette { _ in true }
        let backdrop: (mean: Double, pixels: Int) = TimeglassLitFixture.mean(m.image, everything.background(margin: 1))
        print("PROBE lit-order \(m.id) backdrop \(String(format: "%.5f", backdrop.mean)) \(backdrop.pixels)")
        XCTAssertGreaterThan(backdrop.pixels, 0, "\(m.id): no backdrop pixel")
        var pairs: [(TimeglassPartClass, TimeglassPartClass)] = [(.brass, .bed), (.bob, .bed), (.bed, .shadow)]
        for bright in TimeglassPartClass.allCases where TimeglassFootprint.glowing.contains(bright) {
            for capped in TimeglassPartClass.allCases where !TimeglassFootprint.glowing.contains(capped) {
                pairs.append((bright, capped))
            }
        }
        for (brighter, darker) in pairs {
            guard let high = m.means[brighter], let low = m.means[darker] else { continue }
            XCTAssertGreaterThan(high, low, "\(m.id): \(brighter) \(high) is not above \(darker) \(low)")
        }
        for partClass in TimeglassPartClass.allCases where partClass != .shadow {
            guard let mean = m.means[partClass] else { continue }
            XCTAssertGreaterThan(mean, backdrop.mean, "\(m.id): \(partClass) \(mean) is not above the backdrop")
        }
    }

    /// The pixels of `image` with the contact's hue: chromaticity within `hueRadius` of `hue`, red above `hueRed`.
    static func huePixels(_ image: StillImage, hue: SIMD3<Double>) -> Int {
        var count: Int = 0
        for p in 0..<(image.width * image.height) {
            let c: SIMD3<Double> = TimeglassLitFixture.linear(image, p)
            guard c.x > hueRed else { continue }
            let offset: SIMD3<Double> = c / (c.x + c.y + c.z) - hue
            if (offset * offset).sum().squareRoot() < hueRadius { count += 1 }
        }
        return count
    }

    /// The chromaticity of the contact's tint, 0.8 red over steel.
    static var contactHue: SIMD3<Double> {
        let c: SIMD3<Double> = GlassShading.tint(white: TimeglassShading.steel, colour: TimeglassShading.red,
                                                 share: 0.8)
        return c / (c.x + c.y + c.z)
    }

    // MARK: - T-R03G1905-030 stored stills and replay

    func testLitStillsShowTheLook() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        let look: TimeglassLook = try TimeglassLitFixture.look()
        var sums: String = ""
        for (position, id) in TimeglassLitFixture.stillIDs.enumerated() {
            let shot: TimeglassLitShot = try TimeglassLitShot.target(id)
            let level: PendulumTimeglassLevel = shot.entry.level
            let fingerprint: String = PendulumTimeglassPlay(level: level).fingerprint
            XCTAssertEqual(shot.tick, TimeglassLitFixture.stillTicks[position], "\(id): focus tick")
            let image: StillImage = try TimeglassLitFixture.final(shot, look: look, size: Self.size)
            XCTAssertGreaterThan(StillProbe.litPixels(image), 0, "\(id): an empty picture")
            let hex: String = try StillProbe.record(image, id: id, folder: folder)
            print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))
            sums += "\(hex)  \(id).png\n"

            let entry: TimeglassCurriculumEntry = shot.entry
            let witness: TimeglassWitness = TimeglassWitness(
                target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
                solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
                contradictsFlag: false)
            var play: PendulumTimeglassPlay = PendulumTimeglassPlay(level: level)
            let actions: [PendulumTimeglassAction] = PendulumTimeglassReplay.actions(for: witness, in: level)
            XCTAssertEqual(actions.count, entry.moveCount + 1, "\(id): the witness's toggles and the commit")
            for action in actions {
                if case .failure(let refusal) = play.apply(action) { XCTFail("\(id): refused \(refusal.reason)") }
            }
            XCTAssertEqual(play.outcome, .solved, "\(id): the replay solves the level")
            XCTAssertEqual(play.schedule, entry.target, "\(id): the replay reaches the target")
            let before: String = play.fingerprint
            let replayed: TimeglassLitShot = TimeglassLitShot(entry: entry, schedule: play.schedule, tick: shot.tick,
                                                              step: nil)
            let again: StillImage = try TimeglassLitFixture.final(replayed, look: look, size: Self.size)
            let replayHex: String = try StillProbe.record(again, id: id, folder: nil)
            print("PROBE replay-still \(id) \(replayHex == hex)")
            XCTAssertEqual(replayHex, hex, "\(id): the replayed board draws the still")
            XCTAssertEqual(play.fingerprint, before, "\(id): drawing changes no play state")
            XCTAssertEqual(PendulumTimeglassPlay(level: level).fingerprint, fingerprint, "\(id): the same level")
        }
        if let folder {
            let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
            try Data(sums.utf8).write(to: directory.appendingPathComponent("SHA256SUMS"))
        }
    }

    // MARK: - T-R03G1905-018 order and ghosts

    func testClassesKeepTheOrder() throws {
        var held: Set<TimeglassPartClass> = []
        var measured: Set<TimeglassPartClass> = []
        for id in TimeglassLitFixture.stillIDs {
            let m: Measure = try Self.measure(try TimeglassLitShot.target(id))
            for partClass in [TimeglassPartClass.echoPresent, .markLit, .ringSynced] {
                XCTAssertTrue(m.held.contains(partClass), "\(id): a target at its focus tick holds \(partClass)")
            }
            Self.checkOrder(m)
            held.formUnion(m.held)
            measured.formUnion(m.means.keys)
        }
        for partClass in TimeglassPartClass.allCases where held.contains(partClass) {
            XCTAssertTrue(measured.contains(partClass), "\(partClass) is skipped in every scene that holds it")
        }
    }

    func testGhostsAheadAreGlass() throws {
        let shots: [TimeglassLitShot] = [try TimeglassLitShot.start("pt-058", from: 0, to: 1, frame: 9),
                                         try TimeglassLitShot.target("pt-093", tick: 9)]
        for shot in shots {
            let m: Measure = try Self.measure(shot)
            Self.checkOrder(m)
            guard let future = m.means[.echoFuture], let present = m.means[.echoPresent] else {
                XCTFail("\(m.id): no measured future or present echo")
                continue
            }
            XCTAssertLessThan(future, present, "\(m.id): the future echoes are darker than the present one")
        }
    }

    // MARK: - T-R03G1905-022 drawn state checks

    func testContactIsRedAndDark() throws {
        let shot: TimeglassLitShot = try TimeglassLitShot.start("pt-058", from: 0, to: 1, frame: 9)
        XCTAssertEqual(shot.present.tau, 0.5, accuracy: 1e-12, "half way between the ticks")
        let snapshot: TimeglassSceneSnapshot = try shot.snapshot()
        XCTAssertTrue(snapshot.verdict?.hasPrefix("contact") == true, "\(snapshot.verdict ?? "no verdict")")
        let look: TimeglassLook = try TimeglassLitFixture.look()
        let image: StillImage = try TimeglassLitFixture.plain(shot, look: look, size: TimeglassLitFixture.measureSize)
        let footprint: TimeglassFootprint = try shot.footprint(look: look, size: image.width)
        let layer: (mask: ProjectedCoverage, bordered: Bool) = footprint.visible(
            least: TimeglassLitFixture.leastPixels) { $0.partClass == .contact }
        let colour: (mean: SIMD3<Double>, pixels: Int) = layer.mask.meanColour(rgba: image.rgba,
                                                                               decode: FlashCounter.decodeTable)
        let luminance: Double = LitShading.luminance(colour.mean)
        print("PROBE contact pt-058 \(String(format: "%.5f", luminance)) \(colour.pixels)")
        XCTAssertGreaterThanOrEqual(colour.pixels, TimeglassLitFixture.leastPixels, "the contact frame is visible")
        XCTAssertGreaterThan(colour.mean.x, 2 * colour.mean.y, "red above green")
        XCTAssertGreaterThan(colour.mean.x, 2 * colour.mean.z, "red above blue")
        XCTAssertLessThanOrEqual(TimeglassLitFixture.encoded(luminance),
                                 TimeglassLitFixture.encoded(TimeglassShading.cap) + 1.0 / 255, "the contact is capped")
        let glow: Double = try XCTUnwrap(look.glow).softStart
        XCTAssertLessThan(luminance, glow, "the contact does not reach the glow's soft start")
    }

    func testPassedContactShowsNoRed() throws {
        let shot: TimeglassLitShot = try TimeglassLitShot.target("pt-049", tick: 8)
        let snapshot: TimeglassSceneSnapshot = try shot.snapshot()
        XCTAssertEqual(snapshot.verdict, "synced:7")
        XCTAssertEqual(snapshot.pendulums.map { $0.position }, [4, 4], "both bobs stand on mark 4")
        let size: Int = TimeglassLitFixture.measureSize
        let look: TimeglassLook = try TimeglassLitFixture.steadyLook()
        let hue: SIMD3<Double> = Self.contactHue
        let quiet: TimeglassLitShot = try TimeglassLitShot.target("pt-021")
        XCTAssertEqual(quiet.palette, shot.palette, "the noise is measured in the same palette")
        let noise: Int = Self.huePixels(try TimeglassLitFixture.plain(quiet, look: look, size: size), hue: hue)
        let control: TimeglassLitShot = try TimeglassLitShot.start("pt-058", from: 0, to: 1, frame: 9)
        let seen: Int = Self.huePixels(try TimeglassLitFixture.plain(control, look: look, size: size), hue: hue)
        let m: Measure = try Self.measure(shot)
        let count: Int = Self.huePixels(m.image, hue: hue)
        print("PROBE contact-hue pt-049 \(count) noise \(noise) control \(seen)")
        XCTAssertLessThanOrEqual(count, noise, "a pixel of the contact's hue at tick 8")
        XCTAssertGreaterThan(seen, noise + TimeglassLitFixture.leastPixels, "the hue test sees a real contact")
        XCTAssertFalse(m.held.contains(.contact), "no contact piece")
        Self.checkOrder(m)
        let ring: Double = try XCTUnwrap(m.means[.ringSynced], "the synced rings are visible")
        XCTAssertGreaterThan(ring, TimeglassShading.glowThreshold, "the rings glow after the synced tick")
    }

    func testBrassLevelDrawsItsPalette() throws {
        let shot: TimeglassLitShot = try TimeglassLitShot.target("pt-008")
        XCTAssertEqual(shot.palette, .brass)
        let m: Measure = try Self.measure(shot)
        Self.checkOrder(m)
        XCTAssertNotNil(m.means[.echoPresent], "the present echo is visible")
    }

    func testAStepBackDrawsTheSameFrame() throws {
        let forward: TimeglassLitShot = try TimeglassLitShot.start("pt-058", from: 0, to: 1, frame: 9)
        let backward: TimeglassLitShot = try TimeglassLitShot.start("pt-058", from: 1, to: 0, frame: 9)
        let rest: TimeglassLitShot = TimeglassLitShot(entry: forward.entry, schedule: forward.schedule, tick: 0,
                                                      step: nil)
        let look: TimeglassLook = try TimeglassLitFixture.look()
        let size: Int = Self.size
        let plain: StillImage = try TimeglassLitFixture.plain(forward, look: look, size: size)
        let plainBack: StillImage = try TimeglassLitFixture.plain(backward, look: look, size: size)
        let final: StillImage = try TimeglassLitFixture.final(forward, look: look, size: size)
        let finalBack: StillImage = try TimeglassLitFixture.final(backward, look: look, size: size)
        let still: StillImage = try TimeglassLitFixture.plain(rest, look: look, size: size)
        print("PROBE reversible pt-058 \(plain == plainBack && final == finalBack)")
        XCTAssertEqual(plain, plainBack, "frame 9 forward and backward")
        XCTAssertEqual(final, finalBack, "frame 9 forward and backward with the glow")
        XCTAssertNotEqual(plain, still, "the step moves the picture")
    }

    // MARK: - T-R03G1905-030 glow band

    /// SC-005 at 1,024 px. The 512-px gain is printed and not judged: there the glowing beads cover about 12 pixels, and
    /// the half-size blur spreads their light too thin (research D10, amended 2026-12-26).
    func testGlowBandAndDarkBackdrop() throws {
        let draws: [(tier: Int, size: Int)] = [(0, TimeglassLitFixture.measureSize), (0, Self.bandSize),
                                               (3, Self.bandSize)]
        for id in TimeglassLitFixture.stillIDs {
            let shot: TimeglassLitShot = try TimeglassLitShot.target(id)
            for (tier, size) in draws {
                let look: TimeglassLook = try TimeglassLitFixture.steadyLook(tier)
                let plain: StillImage = try TimeglassLitFixture.plain(shot, look: look, size: size)
                let glowing: StillImage = try TimeglassLitFixture.final(shot, look: look, size: size)
                let footprint: TimeglassFootprint = try shot.footprint(look: look, size: plain.width)
                let source: ProjectedCoverage = footprint.silhouette {
                    TimeglassFootprint.glowing.contains($0.partClass)
                }
                let parts: ProjectedCoverage = footprint.silhouette { _ in true }
                let with: (Int) -> Double = { (p: Int) -> Double in
                    FlashCounter.linearLuminance(rgba: glowing.rgba, offset: p * 4)
                }
                let without: (Int) -> Double = { (p: Int) -> Double in
                    FlashCounter.linearLuminance(rgba: plain.rgba, offset: p * 4)
                }
                let band: GlowBandStatistic = ProjectedCoverage.glowBand(
                    source: source, parts: source, bandRadius: Self.bandRadius, farRadius: Self.farRadius,
                    glowing: with, plain: without)
                let label: String = tier == 0 ? "\(id)-\(size)" : "\(id)-\(size)-t\(tier)"
                print("PROBE glow-band \(label) \(String(format: "%.5f", band.gain))")
                XCTAssertGreaterThan(band.band, 0, "\(label): the band holds no pixel")
                guard size == Self.bandSize else { continue }
                guard tier == 0 else {
                    XCTAssertLessThan(abs(band.gain), Self.bandUnchanged, "\(label): tier 3 has no glow")
                    continue
                }
                XCTAssertGreaterThanOrEqual(band.gain, Self.bandGain, "\(label): band gain \(band.gain)")
                let far: GlowBandStatistic = ProjectedCoverage.glowBand(
                    source: source, parts: parts, bandRadius: Self.bandRadius, farRadius: Self.farRadius,
                    glowing: with, plain: without)
                print("PROBE glow-backdrop \(label) \(String(format: "%.5f", far.far)) \(far.farCount)")
                XCTAssertGreaterThan(far.farCount, 0, "\(label): no backdrop beyond \(Self.farRadius) px")
                XCTAssertLessThan(far.far, Self.farLimit, "\(label): far backdrop luminance \(far.far)")
            }
        }
    }
}
#endif
