// AuroraGeodeLitStillTests — feature R03-G23-05 T-R03G2305-016, -021, -026, -031, -036 (agent D) (SC-R03G2305-002, 003,
// -006, -007, -008; contracts/shaders.md §Simulator checks). The lit stills and what they must show, on the simulator:
//   - writesFiveStills: ag-001, 021, 041, 061 and 081 at their targets, reached by playing the witness, 256 px, tier 0,
//     beat 0, authored camera, with the glow; `PROBE lit-still <id> <runtime> sha256=<hex>`. Files are written only if
//     `VC_WRITE_STILLS` names a folder, then with the starts of ag-001 and ag-082 and `SHA256SUMS`.
//   - classOrderAndGlowBand: the five targets at 1,024 px, shimmer and rhythm 0. Before the glow: light, bead, ring and
//     matched badge above rod and sign, above the slab under a ray, above the bare slab, over masks of a depth-tested
//     CPU footprint outside every curtain; then the glow band at tiers 0 and 3 and the far backdrop.
//   - dotsAreCounted: ag-081's three lights show one, two and three dark dots.
//   - stepIsByteEqualBothWays: ag-021's second edit forward and undone, equal bytes at mirrored frames.
//   - AuroraGeodeLitReadableTests.signsAreReadable: every badge of five scenes against the same picture without badges.
// The footprint places every piece with the CPU twin (`AuroraGeodeShading.moved`) and never reads a drawn frame. This
// file also holds the fixture of the parity and the safety suite. No clock, no random source. Simulator frames are
// never device evidence; predictions of the plan's model are named in comments and never asserted as pins.
#if os(iOS)
import AuroraGeodeCore
import Foundation
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import AuroraGeodeExperience
@testable import AuroraGeodeScene

// MARK: - Fixture of the lit suites

/// A level or drawing a lit suite needs and did not find.
struct MissingAuroraScene: Error {
    let what: String
}

/// One drawn moment: a level at a setting, or at a frame of the step between two settings.
struct AuroraGeodeShot {
    /// The step from `setting` (older) to `to` (newer).
    struct Step {
        let to: AuroraGeodeSetting
        let frame: Int
        let length: Int
        let undo: Bool
    }

    let entry: AuroraGeodeCurriculumEntry
    /// The setting at rest; the older one of a step.
    let setting: AuroraGeodeSetting
    let step: Step?

    var id: String { entry.level.id }
    var palette: AuroraGeodePalette { AuroraGeodePalette(name: entry.palette) }
    var variety: AuroraGeodeVariety { AuroraGeodeVariety(entry: entry) }

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String) throws -> AuroraGeodeCurriculumEntry {
        guard let found = try AuroraGeodeCurriculum.load().entries.first(where: { $0.level.id == id }) else {
            throw MissingAuroraScene(what: "no curriculum entry \(id)")
        }
        return found
    }

    /// Level `id` at its target.
    static func target(_ id: String) throws -> AuroraGeodeShot {
        let entry: AuroraGeodeCurriculumEntry = try entry(id)
        return AuroraGeodeShot(entry: entry, setting: entry.target, step: nil)
    }

    /// Level `id` at its start.
    static func start(_ id: String) throws -> AuroraGeodeShot {
        let entry: AuroraGeodeCurriculumEntry = try entry(id)
        return AuroraGeodeShot(entry: entry, setting: entry.level.startSetting, step: nil)
    }

    /// Frame `frame` of `length` of the witness edit `number` (1 …) of level `id`, or of its undo.
    static func edit(_ id: String, _ number: Int, frame: Int, length: Int, undo: Bool = false) throws
        -> AuroraGeodeShot {
        let entry: AuroraGeodeCurriculumEntry = try entry(id)
        var settings: [AuroraGeodeSetting] = [entry.level.startSetting]
        for move in entry.moves.prefix(number) {
            guard let last = settings.last,
                  let next = AuroraGeodeCrystal.applied(entry.level, last, move) else {
                throw MissingAuroraScene(what: "\(id): the witness edit does not apply")
            }
            settings.append(next)
        }
        guard number >= 1, settings.count == number + 1 else {
            throw MissingAuroraScene(what: "\(id) has no edit \(number)")
        }
        return AuroraGeodeShot(entry: entry, setting: settings[number - 1],
                               step: Step(to: settings[number], frame: frame, length: length, undo: undo))
    }

    /// The step's older or newer setting at rest.
    func resting(newer: Bool) -> AuroraGeodeShot {
        AuroraGeodeShot(entry: entry, setting: newer ? step?.to ?? setting : setting, step: nil)
    }

    /// The step's value; nil at rest.
    var blend: AuroraGeodeStep? {
        step.flatMap { AuroraGeodeStep(frame: $0.frame, length: $0.length, undo: $0.undo) }
    }

    /// The older and the newer snapshot at `tier`; the same one twice at rest.
    func snapshots(tier: Int = 0) throws -> (older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot) {
        let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: entry.level)
        let older: AuroraGeodeSceneSnapshot = try cache.snapshot(setting: setting, tier: tier)
        guard let step else { return (older, older) }
        return (older, try cache.snapshot(setting: step.to, tier: tier))
    }

    /// The states of the moment, the verdict shown.
    func states(tier: Int = 0) throws -> AuroraGeodeStateUniforms {
        let both: (older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot) = try snapshots(tier: tier)
        return AuroraGeodeStateUniforms(older: both.older, newer: both.newer, level: entry.level, step: blend,
                                        showsVerdict: true)
    }

    /// The authored camera of the resting snapshot, which the stills use.
    func authoredCamera() throws -> OrbitCamera {
        AuroraGeodeSceneCompiler.camera(try snapshots().newer, aspect: 1)
    }
}

/// What a piece of the footprint shows.
enum AuroraGeodePieceClass: String, CaseIterable {
    case light, bead, ring, badgeLit, rod, sign, slab, badgeDark, bed, pane, pin, dot, frame, plate, darkMark, curtain
    /// The classes that the glow leaves (contracts/look.md §Classes); a matched curtain is added by its lane.
    static let glowing: Set<AuroraGeodePieceClass> = [.light, .bead, .ring, .badgeLit]
}

/// One piece of a part: the triangles of one code, as built and where the twin moves them.
struct AuroraGeodePiece {
    let kind: AuroraGeodeDrawKind
    /// The light of a source or fan, else 0.
    let index: Int
    /// The vertex code; 0 for a kind without codes.
    let code: Int
    let partClass: AuroraGeodePieceClass
    /// Whether a curtain is wanted; false for every other piece.
    let isMatched: Bool
    let source: Mesh
    let mesh: Mesh
}

/// The nearest opaque point of a pixel.
struct AuroraGeodeSample {
    /// The piece's place in the footprint, or −1 for the backdrop.
    var piece: Int = -1
    var position: SIMD3<Double> = .zero
    var normal: SIMD3<Double> = .zero
    var depth: Double = .infinity
}

/// The pieces of one moment and their depth-tested pixels, computed on the CPU.
struct AuroraGeodeFootprint {
    let size: Int
    let pieces: [AuroraGeodePiece]
    let samples: [AuroraGeodeSample]
    /// Whether a curtain stands before the opaque point.
    let curtained: [Bool]
    /// Whether the pixel shows a glowing piece or a matched curtain.
    let emits: [Bool]
    let viewProjection: Mat4
    private let states: AuroraGeodeStateUniforms
    private let inputs: AuroraGeodeShadeInputs

    /// The footprint of `shot` at tier `tier` under `camera` at `size` × `size` pixels.
    init(_ shot: AuroraGeodeShot, look: AuroraGeodeLook, camera: OrbitCamera, size: Int) throws {
        let states: AuroraGeodeStateUniforms = try shot.states(tier: look.tier)
        let pieces: [AuroraGeodePiece] = try Self.pieces(shot, tier: look.tier, states: states)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        var samples: [AuroraGeodeSample] = [AuroraGeodeSample](repeating: AuroraGeodeSample(), count: size * size)
        for (number, piece) in pieces.enumerated() where piece.partClass != .curtain {
            Self.raster(piece.mesh, viewProjection: matrix, size: size) { p, depth, position, normal in
                guard depth < samples[p].depth else { return }
                samples[p] = AuroraGeodeSample(piece: number, position: position, normal: normal, depth: depth)
            }
        }
        var curtained: [Bool] = [Bool](repeating: false, count: size * size)
        var emits: [Bool] = samples.map {
            $0.piece >= 0 && AuroraGeodePieceClass.glowing.contains(pieces[$0.piece].partClass)
        }
        for piece in pieces where piece.partClass == .curtain {
            Self.raster(piece.mesh, viewProjection: matrix, size: size) { p, depth, _, _ in
                guard depth < samples[p].depth else { return }
                curtained[p] = true
                if piece.isMatched { emits[p] = true }
            }
        }
        self.size = size
        self.pieces = pieces
        self.samples = samples
        self.curtained = curtained
        self.emits = emits
        self.viewProjection = matrix
        self.states = states
        self.inputs = AuroraGeodeShadeInputs(normal: SIMD3<Double>(0, 1, 0), toViewer: SIMD3<Double>(0, 1, 0),
                                             look: look, palette: shot.palette, variety: shot.variety, beat: 0)
    }

    /// The drawn pieces of `shot`: per light the source and fan of the snapshot its pose names, the union's marks and
    /// curtains with a weight above 0, and the verdict when it shows something.
    static func pieces(_ shot: AuroraGeodeShot, tier: Int, states: AuroraGeodeStateUniforms) throws
        -> [AuroraGeodePiece] {
        let both: (older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot) = try shot.snapshots(tier: tier)
        var out: [AuroraGeodePiece] = []
        let sources: [(snapshot: AuroraGeodeSceneSnapshot, isNewer: Bool)] = shot.step == nil
            ? [(both.newer, true)] : [(both.older, false), (both.newer, true)]
        // The verdict of both snapshots when they agree, else the one of the drawn half of the step.
        let late: Bool = both.older.verdict == both.newer.verdict || shot.blend?.showsNewer ?? true
        for (snapshot, isNewer) in sources {
            for part in snapshot.parts {
                guard let kind = drawKind(part.kind) else { continue }
                let isDrawn: Bool
                switch kind {
                case .source, .fan: isDrawn = states.poses[part.index].newer == isNewer
                case .verdict: isDrawn = states.verdict.kind != .none && late == isNewer
                default: isDrawn = isNewer
                }
                guard isDrawn else { continue }
                let mesh: Mesh = try AuroraGeodePartCodes.coded(part, detailTier: snapshot.detailTier)
                let isCoded: Bool = AuroraGeodePartCodes.runs(part, detailTier: snapshot.detailTier) != nil
                out += split(mesh, kind: kind, index: part.index, isCoded: isCoded, states: states)
            }
        }
        let aurora: (marks: Mesh, curtains: Mesh, lanes: [AuroraGeodeLane]) =
            try AuroraGeodePartCodes.aurora(older: both.older, newer: both.newer)
        out += split(aurora.marks, kind: .marks, index: 0, isCoded: true, states: states)
        out += split(aurora.curtains, kind: .curtains, index: 0, isCoded: true, states: states)
        return out
    }

    /// The draw kind of a scene part; nil for an aurora.
    static func drawKind(_ kind: AuroraGeodeScenePartKind) -> AuroraGeodeDrawKind? {
        switch kind {
        case .ground: .ground
        case .crystal: .crystal
        case .panes: .panes
        case .lattice: .lattice
        case .target: .target
        case .source: .source
        case .fan: .fan
        case .verdict: .verdict
        case .aurora: nil
        }
    }

    /// `mesh` by the codes of its triangles, each piece moved by the twin; one that has shrunk to nothing is left out.
    static func split(_ mesh: Mesh, kind: AuroraGeodeDrawKind, index: Int, isCoded: Bool,
                      states: AuroraGeodeStateUniforms) -> [AuroraGeodePiece] {
        var byCode: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let u: Double = mesh.uvs[Int(mesh.indices[t * 3])].x
            let code: Int = isCoded ? VertexCode.code(uvx: u, scale: AuroraGeodePartCodes.scale) : 0
            byCode[code, default: []].append(t)
        }
        var out: [AuroraGeodePiece] = []
        for code in byCode.keys.sorted() {
            let digit: Int = laneDigit(code, states: states)
            let weight: Double = laneWeight(digit, states: states)
            if kind == .marks || kind == .curtains, weight == 0 { continue }
            let source: Mesh = mesh.subMesh(triangles: byCode[code] ?? [])
            var moved: Mesh = source
            for v in 0..<moved.positions.count {
                let p: Vec3 = source.positions[v]
                let q: SIMD3<Double> = AuroraGeodeShading.moved(position: SIMD3<Double>(p.x, p.y, p.z), kind: kind,
                                                                index: index, code: code, states: states)
                moved.positions[v] = Vec3(q.x, q.y, q.z)
            }
            out.append(AuroraGeodePiece(
                kind: kind, index: index, code: code,
                partClass: partClass(kind, code: code, isLit: digit > 3 && weight > 0.5, states: states),
                isMatched: kind == .curtains && digit > 3, source: source, mesh: moved))
        }
        return out
    }

    /// The lane digit of `code`; 0 past the lanes.
    static func laneDigit(_ code: Int, states: AuroraGeodeStateUniforms) -> Int {
        guard code >= 0, code < 24 else { return 0 }
        return (Int(states.lanes[4 * (code / 3) + 2]) >> (3 * (code % 3))) & 7
    }

    /// The weight of a lane digit: 1 for both snapshots, else the older or the newer share; 0 for an absent lane.
    static func laneWeight(_ digit: Int, states: AuroraGeodeStateUniforms) -> Double {
        guard digit > 0 else { return 0 }
        let weights: [Double] = [1, Double(states.shares[0]), Double(states.shares[1])]
        return weights[(digit - 1) % 3]
    }

    /// The class of a piece.
    static func partClass(_ kind: AuroraGeodeDrawKind, code: Int, isLit: Bool,
                          states: AuroraGeodeStateUniforms) -> AuroraGeodePieceClass {
        switch kind {
        case .ground: return .bed
        case .crystal: return .slab
        case .panes: return .pane
        case .lattice: return .pin
        case .target: return isLit ? .badgeLit : .badgeDark
        case .source: return code == 0 ? .light : .dot
        case .fan: return code < 4 ? .rod : (code < 8 ? .sign : .bead)
        case .marks:
            let named: Int? = states.verdict.kind == .plate ? states.verdict.lane.map { 3 * $0.facet + $0.band } : nil
            return code == named ? .darkMark : .sign
        case .verdict:
            return states.verdict.kind == .plate ? .plate : (states.verdict.kind == .frame ? .frame : .ring)
        case .curtains: return .curtain
        }
    }

    /// Calls `visit` for every pixel centre inside a triangle of `mesh` with the depth and the perspective-correct
    /// position and normal; a triangle with a vertex behind the eye is skipped.
    static func raster(_ mesh: Mesh, viewProjection: Mat4, size: Int,
                       visit: (_ p: Int, _ depth: Double, _ position: SIMD3<Double>, _ normal: SIMD3<Double>) -> Void) {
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
                    let ku: Double = u * a.w
                    let kv: Double = v * b.w
                    let ks: Double = s * c.w
                    let k: Double = 1 / (ku + kv + ks)
                    let depth: Double = u * a.z + v * b.z + s * c.z
                    let position: Vec3 = (mesh.positions[ia] * ku + mesh.positions[ib] * kv
                        + mesh.positions[ic] * ks) * k
                    let normal: Vec3 = (mesh.normals[ia] * ku + mesh.normals[ib] * kv + mesh.normals[ic] * ks) * k
                    visit(y * size + x, depth, SIMD3<Double>(position.x, position.y, position.z),
                          SIMD3<Double>(normal.x, normal.y, normal.z))
                }
            }
        }
    }

    /// The pixels accepted by `wanted` that no curtain covers, without their one-pixel border when at least 4 remain.
    func mask(_ wanted: (AuroraGeodePiece, AuroraGeodeSample) -> Bool) -> ProjectedCoverage {
        var cells: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<cells.count where samples[p].piece >= 0 && !curtained[p] {
            cells[p] = wanted(pieces[samples[p].piece], samples[p])
        }
        let whole: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells)
        let inner: ProjectedCoverage = whole.eroded(radius: 1)
        return inner.count >= AuroraGeodeLitFixture.leastPixels ? inner : whole
    }

    /// The trace weight at `sample`, by the twin.
    func traceWeight(_ sample: AuroraGeodeSample) -> Double {
        AuroraGeodeShading.trace(x: sample.position.x, z: sample.position.z, states: states, inputs: inputs).weight
    }

    /// The union silhouette of the pieces accepted by `wanted`, whatever stands before them.
    func silhouette(_ wanted: (AuroraGeodePiece) -> Bool) -> ProjectedCoverage {
        ProjectedCoverage.mask(pieces.filter(wanted).map { $0.mesh }, viewProjection: viewProjection, size: size)
    }
}

/// The drawings and measurements the lit suites share.
@MainActor
enum AuroraGeodeLitFixture {
    /// The levels drawn as stills, the first of each band.
    static let stills: [String] = ["ag-001", "ag-021", "ag-041", "ag-061", "ag-081"]
    /// The measuring edge in pixels.
    static let measureSize: Int = 1_024
    /// A class with fewer visible pixels is skipped.
    nonisolated static let leastPixels: Int = 4
    /// The glow band's width and the distance of the far backdrop, pixels.
    static let bandRadius: Int = 4
    static let farRadius: Int = 16

    /// The standard look of `tier`.
    static func look(_ tier: Int = 0) throws -> AuroraGeodeLook { try AuroraGeodeLookTable.standard.look(tier: tier) }

    /// The standard look of `tier` with shimmer and rhythm 0.
    static func steadyLook(_ tier: Int = 0) throws -> AuroraGeodeLook {
        let l: AuroraGeodeLook = try look(tier)
        return try AuroraGeodeLook(
            tier: l.tier, light: l.light, bedAlbedo: l.bedAlbedo, bedCore: l.bedCore, slabTint: l.slabTint,
            traceCore: l.traceCore, traceWidth: l.traceWidth, causticPitch: l.causticPitch,
            causticSharp: l.causticSharp, causticShare: l.causticShare, filmMin: l.filmMin, filmMax: l.filmMax,
            filmIndex: l.filmIndex, filmShare: l.filmShare, signLevel: l.signLevel, rodLevel: l.rodLevel,
            strayLevel: l.strayLevel, badgeLevel: l.badgeLevel, sourceLevel: l.sourceLevel, beadLevel: l.beadLevel,
            ringLevel: l.ringLevel, auroraLevel: l.auroraLevel, alphaFoot: l.alphaFoot, alphaTop: l.alphaTop,
            alphaPower: l.alphaPower, strayBars: l.strayBars, barShare: l.barShare, shimmer: 0, rhythm: 0,
            beatPeriod: l.beatPeriod, transitionFrames: l.transitionFrames, palettes: l.palettes,
            backdrops: l.backdrops, glow: l.glow)
    }

    /// The lit drawing of `shot`, beat 0, without a glow; `camera` nil is the level camera.
    static func drawing(_ shot: AuroraGeodeShot, look: AuroraGeodeLook,
                        camera: OrbitCamera? = nil) throws -> AuroraGeodeLitDrawing {
        let drawing: AuroraGeodeLitDrawing = try AuroraGeodeLitDrawing(
            level: shot.entry.level, setting: shot.setting, look: look, palette: shot.palette, variety: shot.variety)
        prepare(drawing, shot, camera: camera)
        return drawing
    }

    /// The effect scene of `shot` with the look's glow, beat 0, and its drawing.
    static func finalScene(_ shot: AuroraGeodeShot, look: AuroraGeodeLook, camera: OrbitCamera? = nil,
                           reduceFlashing: Bool = false) throws
        -> (scene: EffectScene, drawing: AuroraGeodeLitDrawing) {
        let scene: EffectScene = try AuroraGeodeLitDrawing.effectScene(
            level: shot.entry.level, setting: shot.setting, look: look, palette: shot.palette, variety: shot.variety,
            reduceFlashing: reduceFlashing)
        guard let drawing = AuroraGeodeLitDrawing.litDrawing(of: scene) else {
            throw MissingAuroraScene(what: "\(shot.id): the effect scene holds no lit drawing")
        }
        prepare(drawing, shot, camera: camera)
        return (scene, drawing)
    }

    /// Beat 0, the camera and the frame of the shot's step.
    static func prepare(_ drawing: AuroraGeodeLitDrawing, _ shot: AuroraGeodeShot, camera: OrbitCamera?) {
        drawing.setBeat(0)
        drawing.setCamera(camera)
        guard let step = shot.step else { return }
        drawing.setStep(from: shot.setting, to: step.to, frame: step.frame, length: step.length, undo: step.undo)
    }

    /// One `size` × `size` frame of `host`.
    static func frame(_ host: RenderHost, size: Int) throws -> StillImage {
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        try #require(image.width == size && image.height == size, "\(image.width) × \(image.height), wanted \(size)")
        return image
    }

    /// Checks that `drawing` drew lit, with every part coded and no refused setting.
    static func expectLit(_ drawing: AuroraGeodeLitDrawing, _ label: String) {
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

    /// One frame of `shot` before the glow, on its own host.
    static func plain(_ shot: AuroraGeodeShot, look: AuroraGeodeLook, camera: OrbitCamera? = nil,
                      size: Int) throws -> StillImage {
        let drawing: AuroraGeodeLitDrawing = try drawing(shot, look: look, camera: camera)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try frame(host, size: size)
        expectLit(drawing, shot.id)
        finish(host, shot.id)
        return image
    }

    /// One frame of `shot` with the look's glow, on its own host.
    static func final(_ shot: AuroraGeodeShot, look: AuroraGeodeLook, camera: OrbitCamera? = nil,
                      size: Int) throws -> StillImage {
        let made: (scene: EffectScene, drawing: AuroraGeodeLitDrawing) = try finalScene(shot, look: look,
                                                                                        camera: camera)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let image: StillImage = try frame(host, size: size)
        expectLit(made.drawing, shot.id)
        #expect(made.scene.lastError == nil, "\(shot.id): \(String(describing: made.scene.lastError))")
        #expect(made.scene.bypassEffects == (look.glow == nil), "\(shot.id): the glow runs when the tier has one")
        finish(host, shot.id)
        return image
    }

    /// The linear luminance of the pixel at index `p`.
    static func luminance(_ image: StillImage, _ p: Int) -> Double {
        FlashCounter.linearLuminance(rgba: image.rgba, offset: p * 4)
    }

    /// The mean linear luminance of `image` over `mask` and the number of pixels.
    static func mean(_ image: StillImage, _ mask: ProjectedCoverage) -> (mean: Double, pixels: Int) {
        var sum: Double = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            sum += luminance(image, p)
            pixels += 1
        }
        return (pixels > 0 ? sum / Double(pixels) : 0, pixels)
    }

    /// The glow band of `glowing` against `plain` around the pixels that show an emitting piece or a matched curtain.
    static func band(_ glowing: StillImage, _ plain: StillImage,
                     _ footprint: AuroraGeodeFootprint) -> GlowBandStatistic {
        let source: ProjectedCoverage = ProjectedCoverage(size: footprint.size, cells: footprint.emits)
        return ProjectedCoverage.glowBand(
            source: source, parts: source, bandRadius: bandRadius, farRadius: farRadius,
            glowing: { (p: Int) -> Double in luminance(glowing, p) },
            plain: { (p: Int) -> Double in luminance(plain, p) })
    }

    /// `value` with `digits` decimals.
    static func text(_ value: Double, _ digits: Int = 4) -> String { String(format: "%.\(digits)f", value) }
}

// MARK: - The still suite

/// The lit stills, their class order, dots and reversible step (see the file header).
@Suite(.serialized) @MainActor struct AuroraGeodeLitStillTests {
    typealias Fixture = AuroraGeodeLitFixture

    /// The stored still edge in pixels.
    static let size: Int = 256
    /// The least band gain of the glow (0.0333, 0.0303, 0.0280, 0.0281 and 0.0263 predicted) and the largest at tier 3.
    static let bandGain: Double = 0.02
    static let bandUnchanged: Double = 0.005
    /// The largest luminance of the far backdrop (0.0174 predicted).
    static let farLimit: Double = 0.05
    /// The least trace weight of the slab under a ray.
    static let tracedWeight: Double = 0.25
    /// The luminance between a dot (at most 0.04) and its light (at least 0.58), and a dot's least pixels.
    static let dotDark: Double = 0.10
    static let dotPixels: Int = 9
    /// The most draws of a frame.
    static let mostDraws: Int = 17

    /// The setting of `entry` that a fresh play reaches with its witness, which must solve the level.
    static func played(_ entry: AuroraGeodeCurriculumEntry) -> AuroraGeodeSetting {
        let witness: AuroraGeodeWitness = AuroraGeodeWitness(
            target: entry.target, moves: entry.moves, solutionCount: entry.solutionCount, searchWork: entry.work,
            states: 0, contrast: entry.contrast, certificate: nil, contradictsFlag: false)
        let id: String = entry.level.id
        var play: AuroraGeodePlay = AuroraGeodePlay(level: entry.level)
        let actions: [AuroraGeodeAction] = AuroraGeodeReplay.actions(for: witness, in: entry.level)
        #expect(actions.count == entry.moveCount + 1, "\(id): the witness's edits and the commit")
        for action in actions {
            if case .failure(let refusal) = play.apply(action) { Issue.record("\(id): refused \(refusal.reason)") }
        }
        #expect(play.outcome == .solved, "\(id): the replay solves the level")
        #expect(play.setting == entry.target, "\(id): the replay reaches the target")
        return play.setting
    }

    /// The five stills, and with a folder their files, two starts and the sums.
    @Test func writesFiveStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        let look: AuroraGeodeLook = try Fixture.look()
        var sums: String = ""
        var hexes: Set<String> = []
        for id in Fixture.stills {
            let entry: AuroraGeodeCurriculumEntry = try AuroraGeodeShot.entry(id)
            let shot: AuroraGeodeShot = AuroraGeodeShot(entry: entry, setting: Self.played(entry), step: nil)
            let image: StillImage = try Fixture.final(shot, look: look, camera: try shot.authoredCamera(),
                                                      size: Self.size)
            #expect(StillProbe.litPixels(image) > 0, "\(id): an empty picture")
            let hex: String = try StillProbe.record(image, id: id, folder: folder)
            print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))
            sums += "\(hex)  \(id).png\n"
            hexes.insert(hex)
        }
        #expect(hexes.count == Fixture.stills.count, "five different pictures")
        guard let folder else { return }
        for id in ["ag-001", "ag-082"] {
            let shot: AuroraGeodeShot = try AuroraGeodeShot.start(id)
            let image: StillImage = try Fixture.final(shot, look: look, camera: try shot.authoredCamera(),
                                                      size: Self.size)
            let hex: String = try StillProbe.record(image, id: "\(id)-start", folder: folder)
            print(StillProbe.line(id: "\(id)-start \(runtime)", sha256: hex))
            sums += "\(hex)  \(id)-start.png\n"
        }
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try Data(sums.utf8).write(to: directory.appendingPathComponent("SHA256SUMS"))
    }

    /// The classes of SC-007's order, brightest rank first.
    enum Rank: String, CaseIterable {
        case light, bead, ring, badgeLit, rod, sign, slabTraced, slabBare
        /// 0 for the emitting classes, 1 rods and signs, 2 the slab under a ray, 3 the bare slab.
        var level: Int {
            switch self {
            case .light, .bead, .ring, .badgeLit: 0
            case .rod, .sign: 1
            case .slabTraced: 2
            case .slabBare: 3
            }
        }
    }

    /// The mean luminance of each ranked class of `footprint` in `image`, printed under `id`.
    static func means(_ image: StillImage, _ footprint: AuroraGeodeFootprint, id: String) -> [Rank: Double] {
        var out: [Rank: Double] = [:]
        for rank in Rank.allCases {
            let mask: ProjectedCoverage = footprint.mask { (piece, sample) -> Bool in
                switch rank {
                case .slabTraced:
                    return piece.partClass == .slab && sample.normal.y > 0.5
                        && footprint.traceWeight(sample) > tracedWeight
                case .slabBare:
                    return piece.partClass == .slab && sample.normal.y > 0.5 && footprint.traceWeight(sample) == 0
                default: return piece.partClass.rawValue == rank.rawValue
                }
            }
            let reading: (mean: Double, pixels: Int) = Fixture.mean(image, mask)
            guard reading.pixels >= Fixture.leastPixels else {
                print("PROBE lit-order \(id) \(rank) skipped")
                continue
            }
            print("PROBE lit-order \(id) \(rank) \(Fixture.text(reading.mean, 5)) \(reading.pixels)")
            out[rank] = reading.mean
        }
        return out
    }

    /// Order, band and backdrop of the five targets.
    @Test func classOrderAndGlowBand() throws {
        let size: Int = Fixture.measureSize
        let look: AuroraGeodeLook = try Fixture.steadyLook()
        let last: AuroraGeodeLook = try Fixture.steadyLook(3)
        var measured: Set<Rank> = []
        for id in Fixture.stills {
            let shot: AuroraGeodeShot = try AuroraGeodeShot.target(id)
            let camera: OrbitCamera = try shot.authoredCamera()
            let plain: StillImage = try Fixture.plain(shot, look: look, camera: camera, size: size)
            let footprint: AuroraGeodeFootprint = try AuroraGeodeFootprint(shot, look: look, camera: camera, size: size)
            let means: [Rank: Double] = Self.means(plain, footprint, id: id)
            measured.formUnion(means.keys)
            for (brighter, high) in means {
                for (darker, low) in means where darker.level > brighter.level {
                    #expect(high > low, "\(id): \(brighter) \(high) is not above \(darker) \(low)")
                }
            }
            let opaque: ProjectedCoverage = footprint.mask { (_, _) -> Bool in true }
            var black: Int = 0
            for p in 0..<opaque.cells.count where opaque.cells[p] {
                if plain.rgba[p * 4] == 0, plain.rgba[p * 4 + 1] == 0, plain.rgba[p * 4 + 2] == 0 { black += 1 }
            }
            #expect(black == 0, "\(id): \(black) black pixels on opaque parts")

            let glowing: StillImage = try Fixture.final(shot, look: look, camera: camera, size: size)
            let band: GlowBandStatistic = Fixture.band(glowing, plain, footprint)
            print("PROBE glow-band \(id) 0 \(Fixture.text(band.gain, 5))")
            #expect(band.band > 0, "\(id): the band holds no pixel")
            #expect(band.gain >= Self.bandGain, "\(id): band gain \(band.gain)")
            let far: ProjectedCoverage = footprint.silhouette { (_: AuroraGeodePiece) -> Bool in true }
                .background(margin: Fixture.farRadius)
            let backdrop: (mean: Double, pixels: Int) = Fixture.mean(glowing, far)
            print("PROBE glow-backdrop \(id) \(Fixture.text(backdrop.mean, 5)) \(backdrop.pixels)")
            #expect(backdrop.pixels > 0, "\(id): no backdrop beyond \(Fixture.farRadius) px")
            #expect(backdrop.mean < Self.farLimit, "\(id): far backdrop luminance \(backdrop.mean)")

            // Tier 3 has its own geometry, so its band is measured on its own footprint.
            let coarse: AuroraGeodeFootprint = try AuroraGeodeFootprint(shot, look: last, camera: camera, size: size)
            let without: GlowBandStatistic = Fixture.band(
                try Fixture.final(shot, look: last, camera: camera, size: size),
                try Fixture.plain(shot, look: last, camera: camera, size: size), coarse)
            print("PROBE glow-band \(id) 3 \(Fixture.text(without.gain, 5))")
            #expect(abs(without.gain) < Self.bandUnchanged, "\(id): tier 3 has no glow, gain \(without.gain)")
        }
        for rank in Rank.allCases { #expect(measured.contains(rank), "\(rank) is skipped in all five scenes") }
    }

    /// The sizes of the 4-connected regions of true cells of a `size` × `size` picture, largest first.
    static func regions(_ cells: [Bool], size: Int) -> [Int] {
        var open: [Bool] = cells
        var out: [Int] = []
        for first in 0..<cells.count where open[first] {
            var queue: [Int] = [first]
            var count: Int = 0
            open[first] = false
            while let p = queue.popLast() {
                count += 1
                let x: Int = p % size
                let y: Int = p / size
                if x > 0, open[p - 1] { open[p - 1] = false; queue.append(p - 1) }
                if x < size - 1, open[p + 1] { open[p + 1] = false; queue.append(p + 1) }
                if y > 0, open[p - size] { open[p - size] = false; queue.append(p - size) }
                if y < size - 1, open[p + size] { open[p + size] = false; queue.append(p + size) }
            }
            out.append(count)
        }
        return out.sorted(by: >)
    }

    /// Light j shows j + 1 separate dark dots (37 to 42 px each predicted).
    @Test func dotsAreCounted() throws {
        let size: Int = Fixture.measureSize
        let look: AuroraGeodeLook = try Fixture.steadyLook()
        let shot: AuroraGeodeShot = try AuroraGeodeShot.target("ag-081")
        let camera: OrbitCamera = try shot.authoredCamera()
        let image: StillImage = try Fixture.plain(shot, look: look, camera: camera, size: size)
        let footprint: AuroraGeodeFootprint = try AuroraGeodeFootprint(shot, look: look, camera: camera, size: size)
        let lights: Int = shot.entry.level.sourceCount
        #expect(lights == 3)
        for light in 0..<lights {
            // The light with its own dots, which stand partly beyond the ball's edge; without the border pixels.
            let mask: ProjectedCoverage = footprint.silhouette { (piece: AuroraGeodePiece) -> Bool in
                piece.kind == .source && piece.index == light
            }.eroded(radius: 1)
            var dark: [Bool] = mask.cells
            for p in 0..<dark.count where dark[p] { dark[p] = Fixture.luminance(image, p) < Self.dotDark }
            let sizes: [Int] = Self.regions(dark, size: size)
            print("PROBE lit-dots ag-081 \(light) \(sizes)")
            #expect(sizes.filter { $0 >= Self.dotPixels }.count == light + 1, "light \(light): dark regions \(sizes)")
        }
    }

    /// ag-021's second edit and its undo at mirrored frames, before and after the glow, with the level camera.
    @Test func stepIsByteEqualBothWays() throws {
        let look: AuroraGeodeLook = try Fixture.look()
        let length: Int = 22
        let still: StillImage = try Fixture.plain(
            try AuroraGeodeShot.edit("ag-021", 2, frame: 0, length: length).resting(newer: false), look: look,
            size: Self.size)
        for frame in [4, 11, 18] {
            let shots: [AuroraGeodeShot] = [
                try AuroraGeodeShot.edit("ag-021", 2, frame: frame, length: length),
                try AuroraGeodeShot.edit("ag-021", 2, frame: length - frame, length: length, undo: true),
            ]
            var plain: [StillImage] = []
            var final: [StillImage] = []
            for shot in shots {
                let drawing: AuroraGeodeLitDrawing = try Fixture.drawing(shot, look: look)
                let host: RenderHost = try RenderHost(scene: drawing)
                plain.append(try Fixture.frame(host, size: Self.size))
                #expect(drawing.drawCountForTesting > 0 && drawing.drawCountForTesting <= Self.mostDraws,
                        "frame \(frame): \(drawing.drawCountForTesting) draws")
                Fixture.expectLit(drawing, "frame \(frame)")
                Fixture.finish(host, "frame \(frame)")
                final.append(try Fixture.final(shot, look: look, size: Self.size))
            }
            print("PROBE reversible ag-021-\(frame) \(plain[0] == plain[1] && final[0] == final[1])")
            #expect(plain[0] == plain[1], "frame \(frame) forward and \(length - frame) of the undo")
            #expect(final[0] == final[1], "frame \(frame) forward and \(length - frame) of the undo, with the glow")
            #expect(plain[0] != still, "frame \(frame): the step moves the picture")
        }
    }
}

// MARK: - The readable suite

/// Every badge of five scenes, read against the same picture without badges (see the file header).
@Suite(.serialized) @MainActor struct AuroraGeodeLitReadableTests {
    typealias Fixture = AuroraGeodeLitFixture

    /// The least mean contrast of a matched badge (4.15, 4.05, 4.33 and 3.93 predicted) and of a dark one (2.87).
    static let leastMatched: Double = 3
    static let leastDark: Double = 2.4
    /// The radius of the eight outer sample points: 0.6 of a badge's radius.
    static let sampleRadius: Double = 0.072

    /// The sample points about the centre of a badge of `band`, x and z: the centre and eight at `sampleRadius` on the
    /// disc and the square; on the triangle of band 1, whose inner radius is less than that, the centres of its 64
    /// equal triangles (ruling R12). The vertex points towards −z.
    static func samples(band: Int) -> [SIMD2<Double>] {
        var points: [SIMD2<Double>] = []
        guard band == 1 else {
            points.append(.zero)
            for number in 0..<8 {
                let angle: Double = Double(number) * Double.pi / 4
                points.append(SIMD2<Double>(sampleRadius * cos(angle), sampleRadius * sin(angle)))
            }
            return points
        }
        let radius: Double = AuroraGeodeSceneCompiler.badgeRadius
        let half: Double = radius * 0.75.squareRoot()
        let top: SIMD2<Double> = SIMD2<Double>(0, -radius)
        let across: SIMD2<Double> = (SIMD2<Double>(-half, radius / 2) - top) / 8
        let down: SIMD2<Double> = (SIMD2<Double>(half, radius / 2) - top) / 8
        for i in 0..<8 {
            for j in 0..<(8 - i) {
                let low: SIMD2<Double> = top + across * Double(i) + down * Double(j)
                points.append(low + (across + down) / 3)
                if i + j < 7 { points.append(low + (across + down) * 2 / 3) }
            }
        }
        return points
    }

    /// The pixel of world point `point` in a `size` × `size` frame, rows top down.
    static func pixel(_ point: Vec3, viewProjection: Mat4, size: Int) -> Int? {
        let clip: Vec4 = viewProjection * Vec4(point, 1)
        guard clip.w > 0 else { return nil }
        let x: Int = Int(((clip.x / clip.w * 0.5 + 0.5) * Double(size)).rounded(.down))
        let y: Int = Int(((0.5 - clip.y / clip.w * 0.5) * Double(size)).rounded(.down))
        guard x >= 0, x < size, y >= 0, y < size else { return nil }
        return y * size + x
    }

    /// The mean contrast of the sample points of the badge at `lane`; a point that badges do not change counts 1 : 1.
    static func contrast(_ lane: AuroraGeodeLane, level: AuroraGeodeLevel, with: StillImage, without: StillImage,
                         viewProjection: Mat4) throws -> Double {
        typealias Compiler = AuroraGeodeSceneCompiler
        let centre: Vec3 = Compiler.lanePoint(level, facet: lane.facet, band: lane.band, outward: Compiler.badgeOutward,
                                              y: Compiler.badgeY + Compiler.badgeDepth / 2)
        var sum: Double = 0
        let offsets: [SIMD2<Double>] = samples(band: lane.band)
        for offset in offsets {
            let point: Vec3 = centre + Vec3(offset.x, 0, offset.y)
            let p: Int = try #require(pixel(point, viewProjection: viewProjection, size: with.width),
                                      "a badge point outside the frame")
            var isChanged: Bool = false
            for c in 0..<3 where with.rgba[p * 4 + c] != without.rgba[p * 4 + c] { isChanged = true }
            let a: Double = Fixture.luminance(with, p) + 0.05
            let b: Double = Fixture.luminance(without, p) + 0.05
            sum += isChanged ? max(a, b) / min(a, b) : 1
        }
        return sum / Double(offsets.count)
    }

    /// Three targets and two starts with the authored camera.
    @Test func signsAreReadable() throws {
        let scenes: [(shot: AuroraGeodeShot, name: String, matched: Int, dark: Int)] = [
            (shot: try AuroraGeodeShot.target("ag-021"), name: "target", matched: 9, dark: 0),
            (shot: try AuroraGeodeShot.target("ag-061"), name: "target", matched: 14, dark: 0),
            (shot: try AuroraGeodeShot.target("ag-081"), name: "target", matched: 13, dark: 0),
            (shot: try AuroraGeodeShot.start("ag-001"), name: "start", matched: 0, dark: 3),
            (shot: try AuroraGeodeShot.start("ag-082"), name: "start", matched: 9, dark: 0),
        ]
        let look: AuroraGeodeLook = try Fixture.steadyLook()
        let size: Int = Fixture.measureSize
        for scene in scenes {
            let level: AuroraGeodeLevel = scene.shot.entry.level
            let camera: OrbitCamera = try scene.shot.authoredCamera()
            let drawing: AuroraGeodeLitDrawing = try Fixture.drawing(scene.shot, look: look, camera: camera)
            let host: RenderHost = try RenderHost(scene: drawing)
            let with: StillImage = try Fixture.frame(host, size: size)
            drawing.hiddenKindsForTesting = [.target]
            let without: StillImage = try Fixture.frame(host, size: size)
            let label: String = "\(scene.shot.id) \(scene.name)"
            Fixture.expectLit(drawing, label)
            Fixture.finish(host, label)

            // The facts come from the rules, not from the states that the drawing writes.
            let aurora: [Int] = AuroraGeodeCrystal.aurora(level, scene.shot.setting)
            let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
            var counts: (matched: Int, dark: Int) = (0, 0)
            for facet in 0..<8 {
                for band in 0..<3 where (level.targets[facet] >> band) & 1 == 1 {
                    let isMatched: Bool = (aurora[facet] >> band) & 1 == 1
                    let lane: AuroraGeodeLane = AuroraGeodeLane(facet: facet, band: band)
                    let ratio: Double = try Self.contrast(lane, level: level, with: with, without: without,
                                                          viewProjection: matrix)
                    print("PROBE badge-contrast \(label) \(facet).\(band) \(isMatched ? "matched" : "dark") "
                        + Fixture.text(ratio, 2))
                    #expect(ratio >= (isMatched ? Self.leastMatched : Self.leastDark),
                            "\(label) \(facet).\(band): \(ratio)")
                    if isMatched { counts.matched += 1 } else { counts.dark += 1 }
                }
            }
            #expect(counts.matched == scene.matched && counts.dark == scene.dark, "\(label): \(counts)")
            guard scene.shot.id == "ag-082" else { continue }
            var strays: Int = 0
            for facet in 0..<8 {
                for band in 0..<3 where (aurora[facet] & ~level.targets[facet]) >> band & 1 == 1 {
                    strays += 1
                    // The hidden badges change nothing where no badge stands.
                    let ratio: Double = try Self.contrast(AuroraGeodeLane(facet: facet, band: band), level: level,
                                                          with: with, without: without, viewProjection: matrix)
                    #expect(ratio == 1, "\(label): a badge in the stray lane \(facet).\(band)")
                }
            }
            #expect(strays == 2, "\(label): \(strays) stray curtains")
        }
    }
}
#endif
