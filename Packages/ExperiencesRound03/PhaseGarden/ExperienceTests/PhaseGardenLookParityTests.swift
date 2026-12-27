// PhaseGardenLookParityTests — feature R03-G21-05 T-R03G2105-007, -011, -019, -023 (agent D) (US1; US2; US4; US5;
// FR-R03G2105-004, 009, 010; SC-R03G2105-001, 007; contracts/look.md, contracts/motion.md, contracts/shaders.md; plan
// row 23). The GPU programs of Phase Garden against their CPU twin `BloomShading`, on real GL frames.
//   - gpuMatchesTwin: 28 grids of 64 × 64 cells, one per surface case of SC-R03G2105-001 (23) and the backdrop in five
//     palettes. A grid mixes 8 cases, spread over all cells by a fixed formula of (x, y) and taken in turn from every
//     part that draws the class: codes, ticks, slots, births, shares and verdicts of real snapshots of eight levels at
//     rest and in a step, all palettes, tiers and five beats, coded and uncoded. The normal turns with x and the view
//     with y (the shared `ParityGrid` directions); the last column has a zero normal and the last row a zero view. The
//     bed's points lie inside the first ring or on the rosette, a bead's on both sides of its centre up to 0.16 along
//     its spoke, so that its tick is read by the band rule. Each byte equals round(twin · 255) within 2 (`PROBE
//     look-parity <case> <worst>`). The petals' premultiplied output is divided by its opacity for this reading.
//   - petalsCompositeLikeTheTwin: the petals' program over eight backgrounds, one and two different petals deep, far to
//     near, through the shared `LitPartDrawing` with the translucent class 5: within 2/255 of `BloomShading.composite`,
//     each layer rounded to the bytes the target stores, and never brighter than the petals and what is behind them.
//   - movedVerticesProjectLikeTheTwin: petals, pips, corollas, tick ring and pointer, each piece alone in white at 512
//     × 512 px by its program's own vertex stage, have their pixel centroid within 0.5 px of the twin-moved mesh's; a
//     corolla at share 0 draws nothing; an uncoded flower and cursor stay at rest during the step (`PROBE moved <route>
//     <worst px> <pieces>`).
//   - uniformVectorsStayInBudget: `PROBE uniform-vectors <program> <count>`, at most the contract's list and 32; `PROBE
//     shader-digest <program> <hex>` of the expanded source, printed and not pinned.
//   - lookDigestOnTheSimulator: `PROBE pg-look-digest <hex>`, its form only; the pin belongs to the scene's pin suite.
// A grid runs the program's own fragment text: its varyings become plain globals, its `main` is renamed, and a `main`
// added at the end sets the globals per cell and calls it. The uniforms are written here by name from the table of
// contracts/shaders.md (`PhaseGardenUniformTable`), so the shader and the table are compared with the twin; the
// drawing's own writers are compared with the twin by `PhaseGardenLitStillTests`. No clock, no random source. Simulator
// frames are never device evidence.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PhaseGardenCore
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PhaseGardenExperience
@testable import PhaseGardenScene

/// The uniform table of contracts/shaders.md §Programs and uniform vectors, written by name.
@MainActor
enum PhaseGardenUniformTable {
    /// The backdrop's program number.
    static let backdropProgram: Int = 9
    /// The petals' program number, the one translucent class.
    static let petalProgram: Int = 5

    /// A linear colour and a fourth component.
    static func vec4(_ c: SIMD3<Double>, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(c.x), Float(c.y), Float(c.z), Float(w))
    }

    /// Four numbers.
    static func vec4(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(x), Float(y), Float(z), Float(w))
    }

    /// `values` as the floats of a vec4 array of `count` numbers; missing ones are 0.
    static func floats(_ values: [Double], count: Int) -> [Float] {
        UniformArrayPadding.padded(values.map { Float($0) }, count: count)
    }

    /// Writes every uniform but the camera's for a part of kind `kind` and index `index`.
    static func bind(_ program: ShaderProgram, kind: BloomDrawKind, index: Int, coded: Bool,
                     states: BloomStateUniforms, look: BloomLook, palette: BloomPalette, variety: BloomVariety,
                     beat: Int) {
        LitProgramUniforms.setLight(program, look.light)
        let stops: [SIMD3<Double>] = look.colours(palette)
        let light: SIMD3<Double> = stops[4]
        let period: Int = look.beatPeriod(variety: variety)
        let frame: Int = TravellingWave.reducedBeat(beat, period: period)
        let breath: Double = BloomShading.breath(look: look, beat: frame, period: period)
        let level: Double = BloomShading.level(look: look, variety: variety, breath: breath)
        let tau: Double = states.present.tau
        switch kind {
        case .ground:
            program.setIfPresent("u_light", light)
            program.setIfPresent("u_bed", vec4(look.bedAlbedo, look.bedCore, look.mandalaShare, look.scallop))
            program.setIfPresent("u_rings", vec4(Double(states.flowerCount), tau, look.lineSharp, look.ghostLife))
            program.setIfPresent("u_fade", SIMD2<Float>(Float(look.ghostCurve), Float(look.ghostFloor)))
        case .loop:
            setPalette(program, Array(stops.prefix(4)))
            program.setIfPresent("u_cores", vec4(look.calmCore, look.gustCore, look.dimLevel, look.steelCore))
            program.setIfPresent("u_slots", vec4Floats: floats(states.slotFlowers.map { Double($0) }, count: 8))
            program.setIfPresent("u_dial", vec4(coded ? Double(states.loop) : -1, Double(states.slots.x),
                                                Double(states.slots.y), states.present.share))
            program.setIfPresent("u_wave", vec4(look.slotGain, look.pulseAmplitude, Double(frame), Double(period)))
            program.setIfPresent("u_albedo", look.steelAlbedo)
        case .pollen:
            setPalette(program, stops)
            program.setIfPresent("u_source", vec4Floats: floats(states.linkSources.map { Double($0) }, count: 12))
            let released: [Double] = coded ? states.released : []
            program.setIfPresent("u_released", vec4Floats: floats(released, count: 4))
            program.setIfPresent("u_pollen", vec4(look.arcTint, look.arcCore, look.nudgeCore, look.releaseGain))
        case .plant:
            program.setIfPresent("u_colour", vec4(stops[index], coded ? 1 : 0))
            program.setIfPresent("u_plant", SIMD3<Double>(look.stemCore, look.dimLevel, look.spentCore))
            program.setIfPresent("u_spent", vec4Floats: floats(states.spent[index], count: 8))
            program.setIfPresent("u_rise", vec4Floats: floats(states.pipScales[index], count: 8))
        case .corolla:
            setFlower(program, colour: stops[index], grey: states.greys[index], look: look)
            program.setIfPresent("u_corolla", vec4(look.corollaCore, states.corollas[index], states.lights[index],
                                                   level))
        case .petals:
            let grey: Double = states.greys[index]
            setFlower(program, colour: stops[index], grey: grey, look: look)
            program.setIfPresent("u_share", vec4Floats: floats(states.petalShades[index], count: 12))
            program.setIfPresent("u_rise", vec4Floats: floats(states.petalScales[index], count: 12))
            program.setIfPresent("u_glass", vec4(look.petalTint, look.petalCore, look.petalAlpha,
                                                 states.lights[index]))
            program.setIfPresent("u_film", vec4(look.filmMin, look.filmMax, look.filmIndex,
                                                look.filmShare * (1 - grey)))
            program.setIfPresent("u_head", SIMD2<Float>(Float(states.periods[index]), Float(level)))
        case .trail:
            program.setIfPresent("u_colour", stops[index])
            program.setIfPresent("u_light", light)
            program.setIfPresent("u_night", look.backdrop(palette).inner)
            program.setIfPresent("u_ghost", vec4(look.ghostLife, look.ghostCurve, look.ghostFloor,
                                                 variety.ghostTrail))
            program.setIfPresent("u_bead", vec4(look.pastTint, look.futureTint, look.trailShare, look.trailCore))
            program.setIfPresent("u_wave", vec4(look.pulseLength, look.pulseAmplitude, Double(frame),
                                                Double(period)))
            program.setIfPresent("u_stack", SIMD3<Double>(tau, Double(states.horizon), look.presentLevel * breath))
        case .cursor:
            program.setIfPresent("u_cursor", SIMD3<Double>(look.dimLevel, states.ringShift, coded ? 1 : 0))
            program.setIfPresent("u_pointer", SIMD2<Float>(Float(states.pointerShift.x),
                                                           Float(states.pointerShift.y)))
        case .verdict:
            program.setIfPresent("u_light", light)
            program.setIfPresent("u_verdict", vec4(Double(states.verdict), coded ? states.synced : 0,
                                                   coded ? states.held : 0, coded ? 1 : 0))
            program.setIfPresent("u_frame", vec4(look.syncCore, look.syncGain, look.holdLevel, look.dimLevel))
        }
    }

    /// `u_palette`: linear stops with w unused.
    private static func setPalette(_ program: ShaderProgram, _ stops: [SIMD3<Double>]) {
        var values: [Float] = []
        for stop in stops { values += [Float(stop.x), Float(stop.y), Float(stop.z), 1] }
        program.setIfPresent("u_palette", vec4Floats: values)
    }

    /// `u_colour` and `u_hue` of a corolla or a petal part: tint(c, ash, ashShare · A).
    private static func setFlower(_ program: ShaderProgram, colour: SIMD3<Double>, grey: Double, look: BloomLook) {
        program.setIfPresent("u_colour", colour)
        program.setIfPresent("u_hue", GlassShading.tint(white: colour, colour: BloomShading.ash,
                                                        share: look.ashShare * grey))
    }

    /// The backdrop's five uniforms.
    static func bindBackdrop(_ program: ShaderProgram, look: BloomLook, palette: BloomPalette, centre: SIMD2<Float>,
                             halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: "u_inner", outer: "u_outer",
                                        shape: "u_radial")
    }
}

/// The 23 surface cases of SC-R03G2105-001, in the spec's order.
enum PhaseGardenGrid: String, CaseIterable, Hashable {
    case bed, rosette, gust, calm, glyph, frosted, steel, arc, nudge, stem, pip
    case corollaDark, corollaLit, petalRaised, petalLow, petalGrey, petalLit
    case beadPast, beadPresent, beadFuture, sync, holdReached, contact

    /// The case of a point of `kind` with `code` (trail: the tick) under `states`. An unreached hold ring is dim pollen
    /// light like the sync ring and joins its grid; a petal between two shares counts as raised.
    init(kind: BloomDrawKind, index: Int, code: Int, coded: Bool, states: BloomStateUniforms) {
        let surface: BloomSurface = BloomShading.surface(kind: kind, code: code, states: states, coded: coded)
        switch surface {
        case .bed: self = .bed
        case .gust: self = .gust
        case .calm: self = .calm
        case .glyph: self = .glyph
        case .frosted: self = .frosted
        case .steel: self = .steel
        case .arc: self = .arc
        case .nudge: self = .nudge
        case .stem: self = .stem
        case .pip: self = .pip
        case .corolla: self = states.lights[index] > 0 ? .corollaLit : .corollaDark
        case .petal:
            if states.lights[index] > 0 {
                self = .petalLit
            } else if states.greys[index] > 0 {
                self = .petalGrey
            } else {
                self = states.petalShares[index][code - 8] > 0 ? .petalRaised : .petalLow
            }
        case .bead:
            let age: Double = states.present.tau - Double(code)
            if abs(age) < 1 {
                self = .beadPresent
            } else {
                self = age > 0 ? .beadPast : .beadFuture
            }
        case .sync: self = .sync
        case .hold: self = states.held > 0 ? .holdReached : .sync
        case .contact: self = .contact
        }
    }
}

/// A point class of one part under the states of a real scene.
struct PhaseGardenGridPoint {
    let kind: BloomDrawKind
    let index: Int
    /// The part code; the tick for a trail.
    let code: Int
    let coded: Bool
    let states: BloomStateUniforms
    let variety: BloomVariety
}

/// One case of a grid: a point class with its look, palette, beat and the world positions of its cells.
struct PhaseGardenGridCase {
    let point: PhaseGardenGridPoint
    let look: BloomLook
    let palette: BloomPalette
    let beat: Int
    /// The world position of cell (0, 0) and the steps to the last column and the last row.
    let origin: SIMD3<Double>
    let across: SIMD3<Double>
    let along: SIMD3<Double>

    /// Case `number` of the grid `grid`: the palette, the tier and the beat cycle with the number.
    init(_ point: PhaseGardenGridPoint, grid: PhaseGardenGrid, number: Int, looks: [BloomLook], beats: [Int]) {
        let palettes: [BloomPalette] = BloomPalette.allCases
        self.point = point
        look = looks[number % looks.count]
        palette = palettes[number % palettes.count]
        beat = beats[number % beats.count]
        let side: Double = number % 2 == 0 ? 1 : -1
        switch grid {
        case .bed:
            // Inside the first ring's band, which begins at radius 2.20: no rosette.
            origin = SIMD3<Double>(-1.5 * side, 0.1, -1.5)
            across = SIMD3<Double>(3 * side, 0, 0)
            along = SIMD3<Double>(0, 0, 3)
        case .rosette:
            // Radius 2.3 and more, on all four sides of the garden.
            let isAlongX: Bool = number % 4 < 2
            origin = isAlongX ? SIMD3<Double>(2.3 * side, 0.1, -4) : SIMD3<Double>(-4, 0.1, 2.3 * side)
            across = isAlongX ? SIMD3<Double>(3 * side, 0, 0) : SIMD3<Double>(0, 0, 3 * side)
            along = isAlongX ? SIMD3<Double>(0, 0, 8) : SIMD3<Double>(8, 0, 0)
        case .beadPast, .beadPresent, .beadFuture:
            // Along the flower's spoke from 0.16 before the bead's centre to 0.16 after it.
            let angle: Double = 2 * Double.pi * Double(point.index) / Double(max(point.states.flowerCount, 1))
            let spoke: SIMD3<Double> = SIMD3<Double>(sin(angle), 0, -cos(angle))
            let radius: Double = BloomShading.tickOrigin + BloomShading.tickPitch * Double(point.code)
            origin = spoke * (radius - 0.16) + SIMD3<Double>(0, 0.24, 0)
            across = spoke * 0.32
            along = SIMD3<Double>(0, 0.16, 0)
        default:
            origin = .zero
            across = .zero
            along = .zero
        }
    }

    /// The code as the vertices carry it in uv.x; a trail has none.
    var uvx: Double { point.kind == .trail ? 0 : Double(point.code) / Double(BloomPartCodes.scale) }

    /// The world position of cell (`cx`, `cy`) of a `grid` × `grid` grid; the same formula as the cell `main`.
    func position(_ cx: Int, _ cy: Int, grid: Int) -> SIMD3<Double> {
        let last: Double = Double(grid - 1)
        return origin + across * (Double(cx) / last) + along * (Double(cy) / last)
    }
}

/// The fragments of the grids: a program's own text with the varyings as globals and one more `main`.
@MainActor
enum PhaseGardenCellFragment {
    /// The varyings of the shared and the game's vertex stage, by name, with their declarations as globals.
    static let varyings: [(name: String, global: String)] = [
        (name: "v_normal", global: "vec3 v_normal;"), (name: "v_toViewer", global: "vec3 v_toViewer;"),
        (name: "v_uv", global: "vec2 v_uv;"), (name: "v_world", global: "vec3 v_world;"),
    ]

    /// The `main` added to a part program with the output `color`: it sets the varyings of the cell, calls the
    /// program's own `main` and, for an opaque reading of the petals, takes their opacity back out.
    static func cellMain(_ color: String) -> String {
        """

        uniform vec2 u_cellPixels;  // frame in pixels
        uniform vec4 u_cellCase;    // case, case count, uv.x, side
        uniform vec4 u_cellOrigin;  // world position of cell (0, 0), 1 to divide by the opacity
        uniform vec4 u_cellAcross;  // the way to the last column
        uniform vec4 u_cellAlong;   // the way to the last row
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * u_cellCase.w / u_cellPixels);
            int number = (int(cell.x + 0.5) + 3 * int(cell.y + 0.5)) % int(u_cellCase.y + 0.5);
            if (number != int(u_cellCase.x + 0.5)) { discard; }
            float last = u_cellCase.w - 1.0;
            float a = 1.5707963267948966 * cell.x / last;
            float b = 1.5707963267948966 * cell.y / last;
            v_normal = cell.x > last - 0.5 ? vec3(0.0) : vec3(sin(a), 0.0, cos(a));
            v_toViewer = cell.y > last - 0.5 ? vec3(0.0) : 4.0 * vec3(0.0, sin(b), cos(b));
            v_uv = vec2(u_cellCase.z, 0.0);
            v_world = u_cellOrigin.xyz + u_cellAcross.xyz * (cell.x / last) + u_cellAlong.xyz * (cell.y / last);
            pg_programMain();
            if (u_cellOrigin.w > 0.5) { \(color) = vec4(\(color).rgb / \(color).a, 1.0); }
        }

        """
    }

    /// The fragment of part program `index` with its varyings as globals and the cell `main`; nil when the text has no
    /// `main` or no single vec4 output.
    static func text(_ index: Int) -> String? {
        let source: String = PhaseGardenShaders.programSource(classIndex: index).fragment
        var lines: [String] = []
        var found: Set<String> = []
        var outputs: Set<String> = []
        for line in source.components(separatedBy: "\n") {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("in "), let varying = varyings.first(where: { trimmed.contains(" \($0.name)") }) {
                found.insert(varying.name)
                lines.append(String(trimmed.dropFirst(3)))
                continue
            }
            if trimmed.hasPrefix("out vec4 "), let end = trimmed.firstIndex(of: ";") {
                outputs.insert(String(trimmed[..<end].dropFirst(9)))
            }
            lines.append(line)
        }
        let pieces: [String] = lines.joined(separator: "\n").components(separatedBy: "void main(")
        guard pieces.count > 1, outputs.count == 1, let color = outputs.first else { return nil }
        var text: String = pieces.joined(separator: "void pg_programMain(") + "\n"
        for varying in varyings where !found.contains(varying.name) { text += varying.global + "\n" }
        return text + cellMain(color)
    }

    /// Writes the cell uniforms of case `number` of `count` for a frame of `width` × `height` pixels.
    static func bind(_ program: ShaderProgram, _ item: PhaseGardenGridCase, number: Int, count: Int, width: Int,
                     height: Int, opaque: Bool) {
        let divides: Double = opaque && item.point.kind == .petals ? 1 : 0
        program.setIfPresent("u_cellPixels", SIMD2<Float>(Float(width), Float(height)))
        program.setIfPresent("u_cellCase", PhaseGardenUniformTable.vec4(Double(number), Double(count), item.uvx,
                                                                        Double(ParityGrid.side)))
        program.setIfPresent("u_cellOrigin", PhaseGardenUniformTable.vec4(item.origin, divides))
        program.setIfPresent("u_cellAcross", PhaseGardenUniformTable.vec4(item.across, 0))
        program.setIfPresent("u_cellAlong", PhaseGardenUniformTable.vec4(item.along, 0))
    }

    /// Writes the part uniforms and the cell uniforms of `item`.
    static func bindAll(_ program: ShaderProgram, _ item: PhaseGardenGridCase, number: Int, count: Int, width: Int,
                        height: Int, opaque: Bool) {
        let point: PhaseGardenGridPoint = item.point
        PhaseGardenUniformTable.bind(program, kind: point.kind, index: point.index, coded: point.coded,
                                     states: point.states, look: item.look, palette: item.palette,
                                     variety: point.variety, beat: item.beat)
        bind(program, item, number: number, count: count, width: width, height: height, opaque: opaque)
    }
}

/// Draws one grid: a full-screen pass per case, each keeping only its own cells, or the backdrop program once.
@MainActor
final class PhaseGardenGridScene: RenderScene {
    /// What a grid shows.
    enum Content {
        case surface([PhaseGardenGridCase])
        case backdrop(BloomLook, BloomPalette)
    }

    /// A full-screen triangle without attributes.
    static let vertex: String = """
    precision highp float;
    void main() {
        vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
        gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
    }

    """

    /// The build failures and text problems, one text each.
    private(set) var problems: [String] = []
    private let content: Content
    private var programs: [Int: ShaderProgram] = [:]

    init(_ content: Content) { self.content = content }

    /// The program indices the grid needs, ascending.
    private var needed: [Int] {
        switch content {
        case .surface(let cases): return Set(cases.map { $0.point.kind.rawValue }).sorted()
        case .backdrop: return [PhaseGardenUniformTable.backdropProgram]
        }
    }

    func setup(_ context: RenderContext) throws {
        for index in needed {
            let own: String = PhaseGardenShaders.programSource(classIndex: index).fragment
            let isBackdrop: Bool = index == PhaseGardenUniformTable.backdropProgram
            guard let fragment = isBackdrop ? own : PhaseGardenCellFragment.text(index) else {
                problems.append("program \(index): no main or not one output")
                continue
            }
            do {
                programs[index] = try context.resources.program(
                    vertex: Self.vertex, fragment: fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: "pg-grid.vert", fragmentName: "pg-grid-\(index).frag")
            } catch {
                problems.append("program \(index): \(error)")
            }
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        let width: Int = context.pixelWidth
        let height: Int = context.pixelHeight
        vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), context.framebuffer)
        vcglViewport(0, 0, GLsizei(width), GLsizei(height))
        vcglDisable(GLenum(GL_BLEND))
        vcglDisable(GLenum(GL_DEPTH_TEST))
        vcglDisable(GLenum(GL_CULL_FACE))
        vcglClearColor(0, 0, 0, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        switch content {
        case .surface(let cases):
            for (number, item) in cases.enumerated() {
                guard let program = programs[item.point.kind.rawValue] else { continue }
                program.use()
                PhaseGardenCellFragment.bindAll(program, item, number: number, count: cases.count, width: width,
                                                height: height, opaque: true)
                vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
            }
        case .backdrop(let look, let palette):
            guard let program = programs[PhaseGardenUniformTable.backdropProgram] else { return }
            program.use()
            PhaseGardenUniformTable.bindBackdrop(program, look: look, palette: palette, centre: SIMD2<Float>(0, 0),
                                                 halfDiagonal: Float(width))
            vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
        }
    }

    func teardown(_ context: RenderContext) {
        for index in programs.keys.sorted() {
            if let program = programs[index] { context.resources.release(program) }
        }
        programs = [:]
    }
}

/// Draws the background bands and the petals `items` over them, far to near, through the shared `LitPartDrawing` with
/// the translucent class: the blend, the culling and the depth writes are the shared drawing's own.
@MainActor
final class PhaseGardenCompositeScene: RenderScene {
    /// The class of the background quad (the backdrop's number: an opaque class) and of the petals.
    static let backClass: Int = PhaseGardenUniformTable.backdropProgram
    static let petalClass: Int = PhaseGardenUniformTable.petalProgram
    /// The full-screen vertex stage that keeps the quad's clip depth.
    static let vertex: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    void main() { gl_Position = vec4(a_position, 1.0); }

    """

    /// The shared part drawing (keys: 0 the background, 1 … the petals).
    let drawing: LitPartDrawing<Int>
    /// The encoded background colour of each band, bottom band first.
    let bands: [SIMD3<Double>]
    /// The petals, far to near.
    let items: [PhaseGardenGridCase]
    /// The error of the last draw, or nil.
    private(set) var failure: String?

    init(_ items: [PhaseGardenGridCase], bands: [SIMD3<Double>], petal: String) {
        self.items = items
        self.bands = bands
        let back: String = Self.bandFragment(bands.count)
        let quad: String = Self.vertex
        let petalClass: Int = Self.petalClass
        drawing = LitPartDrawing<Int>(label: "pg-composite") { (index: Int) -> LitProgramSource in
            LitProgramSource.expanded(vertex: quad, fragment: index == petalClass ? petal : back,
                                      vertexName: "pg-composite.vert", fragmentName: "pg-composite-\(index).frag")
        }
        drawing.translucentClasses = [petalClass]
        var parts: [LitPart<Int>] = [LitPart(key: 0, mesh: Self.quad(z: 0.5), programClass: Self.backClass)]
        for layer in 0..<items.count {
            parts.append(LitPart(key: layer + 1, mesh: Self.quad(z: 0.25 - 0.25 * Double(layer)),
                                 programClass: petalClass))
        }
        drawing.update(parts)
    }

    /// The full-screen quad at clip depth `z`, counter-clockwise.
    static func quad(z: Double) -> Mesh {
        var mesh: Mesh = Mesh.screenQuad
        for i in 0..<mesh.positions.count { mesh.positions[i].z = z }
        return mesh
    }

    /// The background fragment: `count` horizontal bands of `u_bands`, bottom band first.
    static func bandFragment(_ count: Int) -> String {
        """
        precision highp float;
        uniform vec2 u_cellPixels;
        uniform vec4 u_bands[\(count)];
        out vec4 color;
        void main() {
            int band = int(floor(gl_FragCoord.y * \(GLSLLiteral.float(Double(count))) / u_cellPixels.y));
            color = vec4(u_bands[clamp(band, 0, \(count - 1))].rgb, 1.0);
        }

        """
    }

    func setup(_ context: RenderContext) throws { drawing.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        var colours: [Float] = []
        for band in bands { colours += [Float(band.x), Float(band.y), Float(band.z), 1] }
        let width: Int = context.pixelWidth
        let height: Int = context.pixelHeight
        let items: [PhaseGardenGridCase] = self.items
        do {
            try drawing.draw(context: context, order: [Self.backClass, Self.petalClass]) { key, _, program in
                guard key > 0 else {
                    program.setIfPresent("u_cellPixels", SIMD2<Float>(Float(width), Float(height)))
                    program.setIfPresent("u_bands", vec4Floats: colours)
                    return
                }
                PhaseGardenCellFragment.bindAll(program, items[key - 1], number: 0, count: 1, width: width,
                                                height: height, opaque: false)
            }
        } catch {
            failure = "\(error)"
            drawing.release()
        }
    }

    func teardown(_ context: RenderContext) { drawing.release() }
}

/// Builds every program once and counts its active uniform vectors; draws nothing.
@MainActor
final class PhaseGardenProgramScene: RenderScene {
    /// The programs of contracts/shaders.md.
    static let programs: ClosedRange<Int> = 0...9
    /// The uniform vectors per program, `u_mvp` left out.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per program.
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per program.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for program in Self.programs {
            let source: LitProgramSource = PhaseGardenShaders.programSource(classIndex: program)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                vectors[program] = Self.count(built)
                names[program] = built.uniforms.keys.sorted()
                context.resources.release(built)
            } catch {
                failures.append("\(program): \(error)")
            }
        }
    }

    /// Per active uniform but `u_mvp`: its array size times its matrix columns.
    static func count(_ program: ShaderProgram) -> Int {
        var total: Int = 0
        for (name, uniform) in program.uniforms where name != LitProgramUniforms.mvpUniform {
            let columns: Int
            switch uniform.uniformType {
            case .mat4: columns = 4
            case .mat3: columns = 3
            default: columns = 1
            }
            total += Int(uniform.size) * columns
        }
        return total
    }

    func resize(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {}
    func teardown(_ context: RenderContext) {}
}

/// Draws one unmoved piece in white through its program's own vertex stage, with the states' uniforms.
@MainActor
final class PhaseGardenMotionScene: RenderScene {
    /// The piece drawn next.
    struct Shot {
        let piece: PhaseGardenPiece
        let camera: OrbitCamera
        let states: BloomStateUniforms
        let look: BloomLook
        let palette: BloomPalette
        let variety: BloomVariety
    }

    /// The next piece.
    var shot: Shot? {
        didSet {
            guard let shot else { return }
            parts.update([LitPart(key: 0, mesh: shot.piece.source, programClass: shot.piece.kind.rawValue)])
        }
    }

    private let parts: LitPartDrawing<Int>

    init() {
        // A white fragment; the vertex stage's outputs stay unread.
        let white: String = "precision highp float;\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n"
        parts = LitPartDrawing<Int>(label: "pg-motion") { (index: Int) -> LitProgramSource in
            let source: LitProgramSource = PhaseGardenShaders.programSource(classIndex: index)
            return LitProgramSource(vertex: source.vertex, fragment: white, vertexName: source.vertexName,
                                    fragmentName: "pg-motion-white.frag")
        }
    }

    func setup(_ context: RenderContext) throws { parts.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let shot else { return }
        let camera: LitCameraFrame = LitProgramUniforms.frame(shot.camera, width: context.pixelWidth,
                                                              height: context.pixelHeight)
        try parts.draw(context: context, order: [shot.piece.kind.rawValue]) { _, _, program in
            LitProgramUniforms.setCamera(program, mvp: camera.mvp, eye: camera.eye)
            PhaseGardenUniformTable.bind(program, kind: shot.piece.kind, index: shot.piece.index,
                                         coded: shot.piece.coded, states: shot.states, look: shot.look,
                                         palette: shot.palette, variety: shot.variety, beat: 0)
        }
    }

    func teardown(_ context: RenderContext) { parts.release() }
}

/// The parity, composite, motion, budget and digest tests (see the file header).
@Suite(.serialized) @MainActor struct PhaseGardenLookParityTests {
    /// Cells per side, 64.
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin · 255).
    static let toleranceBytes: Int = 2
    /// The cases mixed in one grid.
    static let casesPerGrid: Int = 8
    /// The surface cases, each with one grid; the backdrop has five.
    static let surfaceGrids: Int = 23
    /// The beats the cases cycle through (reduced to the period when bound).
    static let beats: [Int] = [0, 37, 120, 239, 511]
    /// The largest uniform vector count of any program.
    static let uniformLimit: Int = 32
    /// The declared vectors of programs 0 … 9 without `u_mvp` (contracts/shaders.md); the compiler may drop one, never
    /// add one.
    static let declaredVectors: [Int] = [11, 17, 17, 13, 10, 18, 14, 9, 10, 5]
    /// The frames of a step drawn by the motion test and their N: the ring grows at 9, the corolla opens at 13 and 16.
    static let motionFrames: [Int] = [9, 13, 16]
    static let motionLength: Int = 18
    /// The motion frame's edge in pixels, the largest centroid distance and the least share of the twin's pixels drawn
    /// within 1 px.
    static let motionSize: Int = 512
    static let centreTolerance: Double = 0.5
    static let leastDrawn: Double = 0.95

    // MARK: - Cases

    /// The scenes whose states feed the grids: the stills, the drawn checks, and steps in which corollas open, close,
    /// turn grey or light up and the rings are reached.
    static func shots() throws -> [PhaseGardenLitShot] {
        var out: [PhaseGardenLitShot] = []
        for still in PhaseGardenLitFixture.stills {
            out.append(try PhaseGardenLitShot.target(still.id, tick: still.tick))
        }
        out.append(try PhaseGardenLitShot.target("pg-022", tick: 1))
        out.append(try PhaseGardenLitShot.target("pg-001", tick: 4))
        out.append(try PhaseGardenLitShot.start("pg-005", tick: 4))
        out.append(try PhaseGardenLitShot.start("pg-061", tick: 6))
        out.append(try PhaseGardenLitShot.start("pg-061", from: 5, to: 6, frame: 15))
        out.append(try PhaseGardenLitShot.target("pg-022", from: 0, to: 1, frame: 15))
        out.append(try PhaseGardenLitShot.target("pg-022", from: 1, to: 2, frame: 5))
        out.append(try PhaseGardenLitShot.target("pg-001", from: 3, to: 4, frame: 15))
        for frame in [5, 9, 15] {
            out.append(try PhaseGardenLitShot.target("pg-042", from: 6, to: 7, frame: frame))
        }
        return out
    }

    /// Every (kind, index, code, coded) of a scene of `level` with `states`.
    static func points(_ states: BloomStateUniforms, level: PhaseGardenLevel)
        -> [(kind: BloomDrawKind, index: Int, code: Int, coded: Bool)] {
        var out: [(kind: BloomDrawKind, index: Int, code: Int, coded: Bool)] = [
            (.ground, 0, 0, true), (.loop, 0, 0, false), (.cursor, 0, 0, true), (.cursor, 0, 1, true),
            (.cursor, 0, 0, false),
        ]
        for slot in 0..<level.loop {
            out.append((.loop, 0, slot, true))
            if states.slotFlowers[slot] > 0 { out.append((.loop, 0, 8 + slot, true)) }
            out.append((.loop, 0, level.locked.contains(slot) ? 17 : 16, true))
        }
        for link in 0..<level.linkCount {
            out.append((.pollen, 0, 2 * link, true))
            out.append((.pollen, 0, 2 * link + 1, true))
        }
        if level.linkCount > 0 { out.append((.pollen, 0, 0, false)) }
        for flower in 0..<level.flowerCount {
            out.append((.plant, flower, 0, true))
            out.append((.plant, flower, 1, true))
            out.append((.plant, flower, 0, false))
            for pip in 0..<level.stamina[flower] { out.append((.plant, flower, 24 + pip, true)) }
            for petal in 0..<level.periods[flower] { out.append((.petals, flower, 8 + petal, true)) }
            if states.corollas[flower] > 0 { out.append((.corolla, flower, 2, true)) }
            for tick in 0...states.horizon { out.append((.trail, flower, tick, true)) }
        }
        if states.verdict != 0 { out.append((.verdict, 0, 0, true)) }
        if states.verdict == 1 {
            out.append((.verdict, 0, 0, false))
            if level.hold > 0 { out.append((.verdict, 0, 1, true)) }
        }
        return out
    }

    /// Every point class of every shot, grouped by its grid and, inside a grid, by "<kind> <coded>".
    static func gridPoints() throws -> [PhaseGardenGrid: [String: [PhaseGardenGridPoint]]] {
        let look: BloomLook = try PhaseGardenLitFixture.look()
        var out: [PhaseGardenGrid: [String: [PhaseGardenGridPoint]]] = [:]
        for shot in try shots() {
            let states: BloomStateUniforms = try shot.states(look: look)
            for (kind, index, code, coded) in points(states, level: shot.level) {
                let point: PhaseGardenGridPoint = PhaseGardenGridPoint(
                    kind: kind, index: index, code: code, coded: coded, states: states, variety: shot.variety)
                let name: PhaseGardenGrid = PhaseGardenGrid(kind: kind, index: index, code: code, coded: coded,
                                                            states: states)
                let key: String = "\(kind) \(coded)"
                out[name, default: [:]][key, default: []].append(point)
                // The bed is looked at twice: inside the first ring and on the rosette.
                if name == .bed { out[.rosette, default: [:]][key, default: []].append(point) }
            }
        }
        return out
    }

    /// The cases of `grid`: the groups in turn, evenly spread inside each group; a group with fewer points gives them
    /// again under another palette, tier and beat.
    static func cases(_ grid: PhaseGardenGrid, _ groups: [String: [PhaseGardenGridPoint]],
                      looks: [BloomLook]) -> [PhaseGardenGridCase] {
        let keys: [String] = groups.keys.sorted()
        guard !keys.isEmpty else { return [] }
        let rounds: Int = (casesPerGrid + keys.count - 1) / keys.count
        var out: [PhaseGardenGridCase] = []
        for round in 0..<rounds {
            for key in keys where out.count < casesPerGrid {
                guard let group = groups[key], !group.isEmpty else { continue }
                let point: PhaseGardenGridPoint = group[round * group.count / rounds]
                out.append(PhaseGardenGridCase(point, grid: grid, number: out.count, looks: looks, beats: beats))
            }
        }
        return out
    }

    /// The twin's colour of `item` at cell (`cx`, `cy`) (row 0 at the bottom).
    static func twin(_ item: PhaseGardenGridCase, cx: Int, cy: Int) -> SIMD3<Double> {
        let point: PhaseGardenGridPoint = item.point
        let normal: SIMD3<Double> = cx == grid - 1 ? .zero : ParityGrid.normal(cx)
        let viewer: SIMD3<Double> = cy == grid - 1 ? .zero : ParityGrid.toViewer(cy) * 4
        let inputs: BloomShadeInputs = BloomShading.inputs(
            kind: point.kind, index: point.index, code: point.code, position: item.position(cx, cy, grid: grid),
            states: point.states, look: item.look, palette: item.palette, variety: point.variety, beat: item.beat,
            coded: point.coded)
        let surface: BloomSurface = BloomShading.surface(kind: point.kind, code: point.code, states: point.states,
                                                         coded: point.coded)
        return BloomShading.color(class: surface, normal: normal, toViewer: viewer, look: item.look, inputs: inputs)
    }

    /// Draws `content` at 64 × 64 and compares it with `table` (row 0 at the bottom); every problem fails the test.
    static func compare(_ content: PhaseGardenGridScene.Content, name: String, table: [SIMD3<Int>]) throws {
        let scene: PhaseGardenGridScene = PhaseGardenGridScene(content)
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try PhaseGardenLitFixture.frame(host, size: grid)
        let issues: [String] = scene.problems
        PhaseGardenLitFixture.finish(host, name)
        let row: Int = image.width * 4
        var bottomUp: [UInt8] = []
        bottomUp.reserveCapacity(image.rgba.count)
        for y in stride(from: image.height - 1, through: 0, by: -1) {
            bottomUp.append(contentsOf: image.rgba[(y * row)..<((y + 1) * row)])
        }
        let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: bottomUp, width: image.width, height: image.height, grid: grid, expected: table,
            tolerance: toleranceBytes, name: name, probe: "look-parity \(name)", issues: issues)
        #expect(result.worst != nil, "\(name): the grid was not compared")
        #expect(result.problems.isEmpty, "\(name): \(result.problems)")
    }

    // MARK: - T-R03G2105-007, -011 grids

    /// 23 surface grids and five backdrops, each byte within 2 of the twin's.
    @Test func gpuMatchesTwin() throws {
        let all: [PhaseGardenGrid: [String: [PhaseGardenGridPoint]]] = try Self.gridPoints()
        var looks: [BloomLook] = []
        for tier in 0...3 { looks.append(try PhaseGardenLitFixture.look(tier)) }
        var grids: Int = 0
        for name in PhaseGardenGrid.allCases {
            let cases: [PhaseGardenGridCase] = Self.cases(name, all[name] ?? [:], looks: looks)
            #expect(cases.count == Self.casesPerGrid, "\(name): \(cases.count) cases")
            guard !cases.isEmpty else { continue }
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) in
                Self.twin(cases[(cx + 3 * cy) % cases.count], cx: cx, cy: cy)
            }
            try Self.compare(.surface(cases), name: "\(name)", table: table)
            grids += 1
        }
        #expect(grids == Self.surfaceGrids, "one grid per surface case, not \(grids)")
        let side: Double = Double(Self.grid)
        for (number, palette) in BloomPalette.allCases.enumerated() {
            let look: BloomLook = looks[number % looks.count]
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) in
                let x: Double = (Double(cx) + 0.5) / side
                let y: Double = (Double(cy) + 0.5) / side
                return BloomShading.backdrop(q: (x * x + y * y).squareRoot(), look: look, palette: palette)
            }
            try Self.compare(.backdrop(look, palette), name: "backdrop-\(palette.rawValue)", table: table)
            grids += 1
        }
        #expect(grids == Self.surfaceGrids + 5, "28 grids, not \(grids)")
    }

    // MARK: - T-R03G2105-007 composite

    /// The eight encoded backgrounds, bottom band first, from the twin at an upward normal and a slanted view.
    static func backgrounds(look: BloomLook, palette: BloomPalette) -> [SIMD3<Double>] {
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let view: SIMD3<Double> = SIMD3<Double>(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6))
        let stops: [SIMD3<Double>] = look.colours(palette)
        var inputs: BloomShadeInputs = BloomShadeInputs()
        inputs.colour = stops[1]
        inputs.light = stops[4]
        inputs.night = look.backdrop(palette).inner
        inputs.presence = 1
        inputs.weight = 1
        var out: [SIMD3<Double>] = [.zero]
        for surface in [BloomSurface.bed, .gust, .stem, .contact, .bead] {
            out.append(BloomShading.color(class: surface, normal: up, toViewer: view, look: look, inputs: inputs))
        }
        out.append(BloomShading.backdrop(q: 0, look: look, palette: palette))
        out.append(SIMD3<Double>(1, 1, 1))
        return out
    }

    /// An encoded colour rounded to the bytes the target stores.
    static func stored(_ colour: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(Double(ParityGrid.byte(colour.x)), Double(ParityGrid.byte(colour.y)),
                      Double(ParityGrid.byte(colour.z))) / 255
    }

    /// One raised petal, and a low one with a raised one before it, over eight backgrounds.
    @Test func petalsCompositeLikeTheTwin() throws {
        let look: BloomLook = try PhaseGardenLitFixture.look()
        let fragment: String = try #require(PhaseGardenCellFragment.text(PhaseGardenUniformTable.petalProgram))
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-041", tick: 5)
        let states: BloomStateUniforms = try shot.states(look: look)
        // The flower with a raised and a low petal: 17 of its 21 petals are raised in this scene.
        var found: (flower: Int, raised: Int, low: Int)?
        for flower in 0..<shot.level.flowerCount where found == nil {
            let shares: [Double] = Array(states.petalShares[flower].prefix(shot.level.periods[flower]))
            if let raised = shares.lastIndex(of: 1), let low = shares.firstIndex(of: 0) {
                found = (flower, raised, low)
            }
        }
        let choice: (flower: Int, raised: Int, low: Int) = try #require(found, "a flower with both petal states")
        var petals: [PhaseGardenGridCase] = []
        for petal in [choice.raised, choice.low] {
            let point: PhaseGardenGridPoint = PhaseGardenGridPoint(
                kind: .petals, index: choice.flower, code: 8 + petal, coded: true, states: states,
                variety: shot.variety)
            petals.append(PhaseGardenGridCase(point, grid: .petalRaised, number: 0, looks: [look], beats: [0]))
        }
        let bands: [SIMD3<Double>] = Self.backgrounds(look: look, palette: petals[0].palette)
        try #require(bands.count == 8)
        let bandRows: Int = Self.grid / bands.count
        let opacity: Double = BloomShading.opacity(look: look, bloom: states.lights[choice.flower])
        #expect(opacity == look.petalAlpha, "no bloom light: the petals keep their least opacity")
        // One 8-bit step in every channel, the rounding slack of the brightness comparison.
        let slack: Double = 1.0 / 255
        var worstOfAll: Int = 0
        for items in [[petals[0]], [petals[1], petals[0]]] {
            let label: String = "×\(items.count)"
            let scene: PhaseGardenCompositeScene = PhaseGardenCompositeScene(items, bands: bands, petal: fragment)
            let host: RenderHost = try RenderHost(scene: scene)
            let image: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.grid)
            #expect(scene.failure == nil, "\(label): \(scene.failure ?? "")")
            PhaseGardenLitFixture.finish(host, "composite \(label)")
            var worst: Int = 0
            var brighter: Int = 0
            for cy in 0..<Self.grid {
                let behind: SIMD3<Double> = Self.stored(bands[cy / bandRows])
                for cx in 0..<Self.grid {
                    var expected: SIMD3<Double> = behind
                    var limit: Double = PerceptualColor.relativeLuminance(sRGB: behind)
                    for item in items {
                        let petal: SIMD3<Double> = Self.twin(item, cx: cx, cy: cy)
                        expected = Self.stored(BloomShading.composite(petal: petal, opacity: opacity, over: expected))
                        limit = max(limit, PerceptualColor.relativeLuminance(sRGB: petal))
                    }
                    // Stills are stored top row first; cell row 0 is the bottom row.
                    let i: Int = ((Self.grid - 1 - cy) * Self.grid + cx) * 4
                    var drawn: SIMD3<Double> = .zero
                    for c in 0..<3 {
                        worst = max(worst, abs(Int(image.rgba[i + c]) - ParityGrid.byte(expected[c])))
                        drawn[c] = max(Double(image.rgba[i + c]) / 255 - slack, 0)
                    }
                    if PerceptualColor.relativeLuminance(sRGB: drawn) > limit { brighter += 1 }
                }
            }
            worstOfAll = max(worstOfAll, worst)
            #expect(worst <= Self.toleranceBytes, "\(label): largest difference \(worst)/255")
            #expect(brighter == 0, "\(label): \(brighter) pixels brighter than the petals and their background")
        }
        print("PROBE petal-composite \(worstOfAll)")
    }

    // MARK: - T-R03G2105-019 moved vertices

    /// The mean pixel centre of the true cells of a `size` × `size` picture, or nil for none.
    static func centroid(_ cells: [Bool], size: Int) -> SIMD2<Double>? {
        var sum: SIMD2<Double> = .zero
        var count: Int = 0
        for p in 0..<cells.count where cells[p] {
            sum += SIMD2<Double>(Double(p % size) + 0.5, Double(p / size) + 0.5)
            count += 1
        }
        return count > 0 ? sum / Double(count) : nil
    }

    /// The pieces the motion test draws: corollas, pips, both cursor pieces, the first, middle and last petal of every
    /// flower, and the flowers and the cursor once more as parts whose codes could not be built.
    static func movingPieces(_ all: [PhaseGardenPiece], lower: BloomSceneSnapshot,
                             level: PhaseGardenLevel) -> [PhaseGardenPiece] {
        var out: [PhaseGardenPiece] = []
        for piece in all {
            switch piece.kind {
            case .corolla, .cursor: out.append(piece)
            case .plant where piece.code >= 24: out.append(piece)
            case .petals:
                let period: Int = level.periods[piece.index]
                if [0, period / 2, period - 1].contains(piece.code - 8) { out.append(piece) }
            default: break
            }
        }
        for part in lower.parts where part.kind == .flower || part.kind == .cursor {
            let mesh: Mesh = VertexCode.uncoded(part.mesh)
            let isFlower: Bool = part.kind == .flower
            out.append(PhaseGardenPiece(kind: isFlower ? .plant : .cursor, index: part.index, code: 0, coded: false,
                                        shown: isFlower ? .stem : .tickRing, source: mesh, mesh: mesh))
        }
        return out
    }

    /// Every moving piece of four steps lands where the twin moves it: two dark blooms with spent pips (forward) and
    /// the step after them (backward), the cascade of pg-042, and pg-001's bloom, where the pointer passes the loop's
    /// end.
    @Test func movedVerticesProjectLikeTheTwin() throws {
        let look: BloomLook = try PhaseGardenLitFixture.look()
        let scene: PhaseGardenMotionScene = PhaseGardenMotionScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let size: Int = Self.motionSize
        let routes: [(id: String, from: Int, to: Int)] = [
            (id: "pg-022", from: 0, to: 1), (id: "pg-022", from: 2, to: 1), (id: "pg-042", from: 6, to: 7),
            (id: "pg-001", from: 2, to: 3),
        ]
        var kinds: Set<String> = []
        var hidden: Int = 0
        for route in routes {
            let label: String = "\(route.id)-\(route.from)\(route.to)"
            var worst: Double = 0
            var measured: Int = 0
            for frame in Self.motionFrames {
                let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target(
                    route.id, from: route.from, to: route.to, frame: frame, length: Self.motionLength)
                let lower: BloomSceneSnapshot = try shot.snapshot()
                let picture: PhaseGardenPicture = try shot.picture(look: look)
                let camera: OrbitCamera = PhaseGardenSceneCompiler.camera(lower)
                #expect(abs(picture.states.ringShift - BloomShading.tickPitch * shot.present.share) <= 1e-12,
                        "\(label) frame \(frame): ring shift \(picture.states.ringShift)")
                for piece in Self.movingPieces(picture.pieces, lower: lower, level: shot.level) {
                    let name: String = "\(label) frame \(frame) \(piece.kind) \(piece.index) code \(piece.code) "
                        + "coded \(piece.coded)"
                    scene.shot = PhaseGardenMotionScene.Shot(piece: piece, camera: camera, states: picture.states,
                                                             look: look, palette: shot.palette, variety: shot.variety)
                    let image: StillImage = try PhaseGardenLitFixture.frame(host, size: size)
                    var lit: [Bool] = [Bool](repeating: false, count: size * size)
                    for p in 0..<lit.count { lit[p] = image.rgba[p * 4] > 127 }
                    let drawn: SIMD2<Double>? = Self.centroid(lit, size: size)
                    guard let mesh = piece.mesh else {
                        #expect(drawn == nil, "\(name): a closed corolla is drawn")
                        hidden += 1
                        continue
                    }
                    let mask: ProjectedCoverage = ProjectedCoverage.mask([mesh], viewProjection: picture.viewProjection,
                                                                         size: size)
                    guard let drawn, let wanted = Self.centroid(mask.cells, size: size) else {
                        Issue.record("\(name): nothing drawn or nothing expected")
                        continue
                    }
                    let offset: SIMD2<Double> = drawn - wanted
                    let distance: Double = (offset * offset).sum().squareRoot()
                    worst = max(worst, distance)
                    measured += 1
                    kinds.insert("\(piece.kind) \(piece.kind == .cursor ? piece.code : 0) \(piece.coded)")
                    #expect(distance <= Self.centreTolerance, "\(name): \(distance) px from the twin")
                    #expect(mask.ratios(lit: lit).drawn >= Self.leastDrawn, "\(name): the twin's pixels are drawn")
                }
            }
            #expect(measured > 0, "\(label)")
            print("PROBE moved \(label) \(String(format: "%.4f", worst)) \(measured)")
        }
        PhaseGardenLitFixture.finish(host, "moved vertices")
        #expect(hidden > 0, "a corolla at share 0 was looked at")
        let wanted: Set<String> = ["petals 0 true", "plant 0 true", "corolla 0 true", "cursor 0 true", "cursor 1 true",
                                   "plant 0 false", "cursor 0 false"]
        #expect(kinds == wanted, "the moved pieces: \(kinds.sorted())")
    }

    // MARK: - T-R03G2105-007 programs

    /// Ten programs compile, each from its own text, and stay inside the contract's uniform vectors.
    @Test func uniformVectorsStayInBudget() throws {
        let scene: PhaseGardenProgramScene = PhaseGardenProgramScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try PhaseGardenLitFixture.frame(host, size: 8)
        PhaseGardenLitFixture.finish(host, "uniform vectors")
        #expect(scene.failures.isEmpty, "\(scene.failures)")
        var digests: Set<String> = []
        for program in PhaseGardenProgramScene.programs {
            let count: Int = try #require(scene.vectors[program], "program \(program): no count")
            print("PROBE uniform-vectors \(program) \(count)")
            let names: [String] = scene.names[program] ?? []
            #expect(count > 0, "program \(program)")
            #expect(count <= Self.declaredVectors[program], "program \(program): \(count) vectors in \(names)")
            #expect(count <= Self.uniformLimit, "program \(program): \(count) vectors in \(names)")
            let source: LitProgramSource = PhaseGardenShaders.programSource(classIndex: program)
            let digest: String = ShaderSourcePins.digest(source.vertex + source.fragment)
            print("PROBE shader-digest \(program) \(digest)")
            digests.insert(digest)
        }
        #expect(digests.count == Self.declaredVectors.count, "every program has its own text")
    }

    // MARK: - T-R03G2105-023 digest

    /// The digest is printed for the comparison with the host's; `PhaseGardenLookPinTests` holds the pin.
    @Test func lookDigestOnTheSimulator() {
        let digest: String = BloomLookTable.standard.digest
        print("PROBE pg-look-digest \(digest)")
        #expect(digest.count == 64)
        #expect(digest.allSatisfy { "0123456789abcdef".contains($0) }, "\(digest)")
        #expect(digest == BloomLookTable.standard.digest, "stable across reads")
    }
}
#endif
