// TimeLockLabyrinthLookParityTests — feature R03-G20-05 T-R03G2005-017, -029, -033 (agent A) (US1; US4; US5;
// FR-R03G2005-001, 009, 010; SC-R03G2005-001, 007; contracts/look.md, contracts/shaders.md; plan §Tests by name, row
// 32). The GPU programs of the Time-Lock Labyrinth against their CPU twin `LabyrinthShading`, on real GL frames.
//   - everyClassMatchesTheTwin: 27 grids of 64 × 64 cells, one per surface class (22) and the backdrop in five
//     palettes. A grid mixes 8 cases, spread over all cells by a fixed formula of (x, y) and taken in turn from every
//     part that draws the class: codes, ticks, slots, shares and verdicts of real snapshots of seven levels at rest and
//     in a step, all palettes, tiers and five beats, coded and uncoded. The normal turns with x and the view with y
//     (the shared `ParityGrid` directions); the last column has a zero normal and the last row a zero view. A pane's
//     points stand in every slot and one slot beyond both ends, a quarter of a slot away from every border, and its
//     height runs over the film. Each byte equals round(twin · 255) within 2 (`PROBE look-parity <class> <worst>`).
//   - panesCompositeLikeTheTwin: the pane program over eight backgrounds, one and two panes deep, through the shared
//     `LitPartDrawing` with the drawing's own translucent class: within 2/255 of `LabyrinthShading.composite`, each
//     layer rounded to the bytes the target stores, and never brighter than the pane and what is behind it.
//   - movedVerticesProjectWithinHalfAPixel: traveler, sentinel, rail, pointers and pane, each piece alone in white at
//     512 × 512 px by its program's own vertex stage, have their pixel centroid within 0.5 px of the twin-moved mesh's;
//     a pane at closure 0 draws nothing; an uncoded sentinel and cursor (coded: false) stay at rest during the step
//     (`PROBE moved <route> <worst px> <pieces>`). The refused part's step case of T-R03G2005-025 is covered here,
//     because the drawing's test seam is replaced by the next step.
//   - uniformVectorsStayWithinTheLimit, everyProgramCompiles: `PROBE uniform-vectors <program> <count>`, at most the
//     contract's list and 32; `PROBE shader-digest <program> <hex>` of the expanded source, printed and not pinned.
//   - digestEqualsTheHost: `PROBE tl-look-digest <hex>`, its form only; the pin belongs to the scene's pin suite.
// A grid runs the program's own fragment text: its varyings become plain globals, its `main` is renamed, and a `main`
// added at the end sets the globals per cell and calls it. Every uniform is written by the drawing's own writers in the
// drawing's own order (`LabyrinthWriters`), so the class choice, the states, the writers and the fit are compared, not
// only the shading terms. No clock, no random source. Simulator frames are never device evidence.
#if os(iOS)
import CVisualCoreGL
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import TimeLockLabyrinthExperience
@testable import TimeLockLabyrinthScene

/// The uniforms of one part, written as the drawing writes them.
@MainActor
enum LabyrinthWriters {
    /// Look, then states (a pane: its slats), then every vector that mixes look values with a state or the beat.
    static func bind(_ program: ShaderProgram, kind: LabyrinthPartKind, index: Int, isPane: Bool, coded: Bool,
                     states: LabyrinthStateUniforms, look: LabyrinthLook, palette: LabyrinthPalette,
                     variety: LabyrinthVariety, beat: Int) {
        TimeLockLabyrinthShaders.setLookUniforms(program, look: look, palette: palette, variety: variety)
        if isPane {
            TimeLockLabyrinthShaders.setPane(program, states: states, gate: index)
        } else {
            TimeLockLabyrinthShaders.setStates(program, states: states, kind: kind, index: index, coded: coded)
        }
        TimeLockLabyrinthShaders.setBeat(program, states: states, look: look, variety: variety, kind: kind,
                                         index: index, coded: coded, beat: beat)
    }
}

/// One case of a grid: a point class of one part under the states of a real scene, with its look and beat.
struct LabyrinthGridCase {
    let kind: LabyrinthPartKind
    let index: Int
    /// The part code; the tick for echoes.
    let code: Int
    let coded: Bool
    let states: LabyrinthStateUniforms
    let look: LabyrinthLook
    let palette: LabyrinthPalette
    let variety: LabyrinthVariety
    let beat: Int

    /// Whether the case is a point of a pane.
    var isPane: Bool { kind == .door && coded && code == 3 }

    /// Whether the case is an echo.
    var isEcho: Bool { kind == .path || kind == .sweep }

    /// The program that draws the case.
    var program: Int { isPane ? LabyrinthProgram.pane.rawValue : LabyrinthProgram(kind: kind).rawValue }

    /// The code as the vertices carry it in uv.x.
    var uvx: Double {
        let scale: Int = kind == .route ? LabyrinthPartCodes.routeScale : LabyrinthPartCodes.scale
        return isEcho ? 0 : Double(code) / Double(scale)
    }

    /// The world height of row 0 and the span to the last row: an echo's 0.2 inside its tick's band, a pane's height
    /// and 0.05 beyond both ends, else 0 … 1.
    var heights: SIMD2<Double> {
        if isEcho {
            let middle: Double = LabyrinthShading.bandOrigin + LabyrinthShading.tickPitch * Double(code)
            return SIMD2<Double>(middle - 0.1, 0.2)
        }
        guard isPane else { return SIMD2<Double>(0, 1) }
        return SIMD2<Double>(LabyrinthShading.paneTop - LabyrinthShading.paneHeight - 0.05,
                             LabyrinthShading.paneHeight + 0.1)
    }

    /// The twin's class of the case.
    var partClass: LabyrinthPartClass {
        LabyrinthShading.partClass(kind: kind, index: index, code: code, y: heights.x + heights.y / 2, states: states,
                                   coded: coded)
    }

    /// The world position of cell (`cx`, `cy`) of a `grid` × `grid` grid; the same formula as the cell `main`.
    func position(_ cx: Int, _ cy: Int, grid: Int) -> SIMD3<Double> {
        let row: Double = Double(cy) / Double(grid - 1)
        let y: Double = heights.x + heights.y * row
        guard isPane else { return SIMD3<Double>(0, y, 0) }
        let slot: Double = Double(cx % (states.loop + 2)) - 1
        let across: Double = (slot + 0.25 + 0.5 * row) / Double(states.loop)
        let offset: Double = (across - 0.5) * LabyrinthShading.paneWidth
        let centre: SIMD2<Double> = states.centres[index]
        guard states.spansZ[index] else { return SIMD3<Double>(centre.x + offset, y, centre.y) }
        return SIMD3<Double>(centre.x, y, centre.y - offset)
    }
}

/// The fragments of the grids: a program's own text with the varyings as globals and one more `main`.
enum LabyrinthCellFragment {
    /// The `main` added to a part program: it sets the varyings of the cell, calls the program's own `main` and, for an
    /// opaque reading of a pane, takes its opacity back out.
    static let cellMain: String = """

    uniform vec2 u_cellPixels;  // frame in pixels
    uniform vec4 u_cellCase;    // case, case count, uv.x, side
    uniform vec4 u_cellWorld;   // y of row 0, y span, pane loop (0: no pane), 1 to divide by the opacity
    uniform vec4 u_cellPane;    // door centre x, z, along z, pane width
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
        v_world = vec3(0.0, u_cellWorld.x + u_cellWorld.y * cell.y / last, 0.0);
        if (u_cellWorld.z > 0.5) {
            float slot = float(int(cell.x + 0.5) % (int(u_cellWorld.z + 0.5) + 2)) - 1.0;
            float across = (slot + 0.25 + 0.5 * cell.y / last) / u_cellWorld.z;
            float offset = (across - 0.5) * u_cellPane.w;
            v_world.x = u_cellPane.x + (u_cellPane.z < 0.5 ? offset : 0.0);
            v_world.z = u_cellPane.y - (u_cellPane.z < 0.5 ? 0.0 : offset);
        }
        tl_programMain();
        if (u_cellWorld.w > 0.5) { color = vec4(color.rgb / color.a, 1.0); }
    }

    """

    /// The fragment of part program `index` with its varyings as globals and the cell `main`; nil when the text does
    /// not have one `main`, the output `color` and the four varyings.
    static func text(_ index: Int) -> String? {
        let source: String = TimeLockLabyrinthShaders.programSource(classIndex: index).fragment
        var lines: [String] = []
        var varyings: Int = 0
        for line in source.components(separatedBy: "\n") {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("in "), trimmed.contains(" v_") {
                varyings += 1
                lines.append(String(trimmed.dropFirst(3)))
            } else {
                lines.append(line)
            }
        }
        let pieces: [String] = lines.joined(separator: "\n").components(separatedBy: "void main(")
        guard varyings == 4, pieces.count == 2, source.contains("out vec4 color;") else { return nil }
        return pieces.joined(separator: "void tl_programMain(") + cellMain
    }

    /// Writes the cell uniforms of case `number` of `count` for a frame of `width` × `height` pixels.
    @MainActor
    static func bind(_ program: ShaderProgram, _ item: LabyrinthGridCase, number: Int, count: Int, width: Int,
                     height: Int, opaque: Bool) {
        let heights: SIMD2<Double> = item.heights
        let side: Float = Float(ParityGrid.side)
        program.setIfPresent("u_cellPixels", SIMD2<Float>(Float(width), Float(height)))
        program.setIfPresent("u_cellCase", SIMD4<Float>(Float(number), Float(count), Float(item.uvx), side))
        program.setIfPresent("u_cellWorld", SIMD4<Float>(Float(heights.x), Float(heights.y),
                                                         item.isPane ? Float(item.states.loop) : 0,
                                                         item.isPane && opaque ? 1 : 0))
        guard item.isPane else { return }
        let centre: SIMD2<Double> = item.states.centres[item.index]
        program.setIfPresent("u_cellPane", SIMD4<Float>(Float(centre.x), Float(centre.y),
                                                        item.states.spansZ[item.index] ? 1 : 0,
                                                        Float(LabyrinthShading.paneWidth)))
    }
}

/// Draws one grid: a full-screen pass per case, each keeping only its own cells, or the backdrop program once.
@MainActor
final class LabyrinthGridScene: RenderScene {
    /// What a grid shows.
    enum Content {
        case surface([LabyrinthGridCase])
        case backdrop(LabyrinthLook, LabyrinthPalette)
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
        case .surface(let cases): return Set(cases.map { $0.program }).sorted()
        case .backdrop: return [TimeLockLabyrinthShaders.backdropProgram]
        }
    }

    func setup(_ context: RenderContext) throws {
        for index in needed {
            let own: String = TimeLockLabyrinthShaders.programSource(classIndex: index).fragment
            let isBackdrop: Bool = index == TimeLockLabyrinthShaders.backdropProgram
            guard let fragment = isBackdrop ? own : LabyrinthCellFragment.text(index) else {
                problems.append("program \(index): not one main, one output and four varyings")
                continue
            }
            do {
                programs[index] = try context.resources.program(
                    vertex: Self.vertex, fragment: fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: "tl-grid.vert", fragmentName: "tl-grid-\(index).frag")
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
                guard let program = programs[item.program] else { continue }
                program.use()
                LabyrinthWriters.bind(program, kind: item.kind, index: item.index, isPane: item.isPane,
                                      coded: item.coded, states: item.states, look: item.look, palette: item.palette,
                                      variety: item.variety, beat: item.beat)
                LabyrinthCellFragment.bind(program, item, number: number, count: cases.count, width: width,
                                           height: height, opaque: true)
                vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
            }
        case .backdrop(let look, let palette):
            guard let program = programs[TimeLockLabyrinthShaders.backdropProgram] else { return }
            program.use()
            TimeLockLabyrinthShaders.setBackdrop(program, look: look, palette: palette, centre: SIMD2<Float>(0, 0),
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

/// Draws the background bands and `layers` panes over them through the shared `LitPartDrawing` with the game's
/// translucent class: the blend, the culling and the depth writes are the shared drawing's own.
@MainActor
final class LabyrinthCompositeScene: RenderScene {
    /// The class of the background quad (the backdrop's number: an opaque class) and of the panes.
    static let backClass: Int = LabyrinthProgram.backdrop.rawValue
    static let paneClass: Int = LabyrinthProgram.pane.rawValue
    /// The full-screen vertex stage that keeps the quad's clip depth.
    static let vertex: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    void main() { gl_Position = vec4(a_position, 1.0); }

    """

    /// The shared part drawing (keys: 0 the background, 1 … the panes).
    let drawing: LitPartDrawing<Int>
    /// The encoded background colour of each band, bottom band first.
    let bands: [SIMD3<Double>]
    /// The pane.
    let item: LabyrinthGridCase
    /// The error of the last draw, or nil.
    private(set) var failure: String?

    /// The scene of `layers` panes of `item` over `bands`, handed far to near.
    init(_ item: LabyrinthGridCase, layers: Int, bands: [SIMD3<Double>], pane: String) {
        self.item = item
        self.bands = bands
        let back: String = Self.bandFragment(bands.count)
        let quad: String = Self.vertex
        let paneClass: Int = Self.paneClass
        drawing = LitPartDrawing<Int>(label: "tl-composite") { (index: Int) -> LitProgramSource in
            LitProgramSource.expanded(vertex: quad, fragment: index == paneClass ? pane : back,
                                      vertexName: "tl-composite.vert", fragmentName: "tl-composite-\(index).frag")
        }
        drawing.translucentClasses = [paneClass]
        var parts: [LitPart<Int>] = [LitPart(key: 0, mesh: Self.quad(z: 0.5), programClass: Self.backClass)]
        for layer in 0..<layers {
            parts.append(LitPart(key: layer + 1, mesh: Self.quad(z: 0.25 - 0.25 * Double(layer)),
                                 programClass: paneClass))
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
        let item: LabyrinthGridCase = self.item
        do {
            try drawing.draw(context: context, order: [Self.backClass, Self.paneClass]) { key, _, program in
                guard key > 0 else {
                    program.setIfPresent("u_cellPixels", SIMD2<Float>(Float(width), Float(height)))
                    program.setIfPresent("u_bands", vec4Floats: colours)
                    return
                }
                LabyrinthWriters.bind(program, kind: item.kind, index: item.index, isPane: true, coded: true,
                                      states: item.states, look: item.look, palette: item.palette,
                                      variety: item.variety, beat: item.beat)
                LabyrinthCellFragment.bind(program, item, number: 0, count: 1, width: width, height: height,
                                           opaque: false)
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
final class LabyrinthProgramScene: RenderScene {
    /// The uniform vectors per program, `u_mvp` left out.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per program.
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per program.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for program in LabyrinthProgram.allCases {
            let source: LitProgramSource = TimeLockLabyrinthShaders.programSource(classIndex: program.rawValue)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                vectors[program.rawValue] = Self.count(built)
                names[program.rawValue] = built.uniforms.keys.sorted()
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
final class LabyrinthMotionScene: RenderScene {
    /// The piece drawn next.
    struct Shot {
        let piece: LabyrinthPiece
        let camera: OrbitCamera
        let states: LabyrinthStateUniforms
        let look: LabyrinthLook
        let palette: LabyrinthPalette
        let variety: LabyrinthVariety
    }

    /// The next piece.
    var shot: Shot? {
        didSet {
            guard let shot else { return }
            parts.update([LitPart(key: 0, mesh: shot.piece.source, programClass: shot.piece.program.rawValue)])
        }
    }

    private let parts: LitPartDrawing<Int>

    init() {
        // A white fragment; the vertex stage's outputs stay unread.
        let white: String = "precision highp float;\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n"
        parts = LitPartDrawing<Int>(label: "tl-motion") { (index: Int) -> LitProgramSource in
            let source: LitProgramSource = TimeLockLabyrinthShaders.programSource(classIndex: index)
            return LitProgramSource(vertex: source.vertex, fragment: white, vertexName: source.vertexName,
                                    fragmentName: "tl-motion-white.frag")
        }
    }

    func setup(_ context: RenderContext) throws { parts.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let shot else { return }
        let camera: LitCameraFrame = LitProgramUniforms.frame(shot.camera, width: context.pixelWidth,
                                                              height: context.pixelHeight)
        try parts.draw(context: context, order: [shot.piece.program.rawValue]) { _, _, program in
            LitProgramUniforms.setCamera(program, mvp: camera.mvp, eye: camera.eye)
            LabyrinthWriters.bind(program, kind: shot.piece.kind, index: shot.piece.index, isPane: shot.piece.isPane,
                                  coded: shot.piece.coded, states: shot.states, look: shot.look,
                                  palette: shot.palette, variety: shot.variety, beat: 0)
        }
    }

    func teardown(_ context: RenderContext) { parts.release() }
}

/// The parity, composite, motion, budget and digest tests (see the file header).
@Suite(.serialized) @MainActor struct TimeLockLabyrinthLookParityTests {
    /// Cells per side, 64.
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin · 255).
    static let toleranceBytes: Int = 2
    /// The cases mixed in one grid.
    static let casesPerGrid: Int = 8
    /// The surface classes, each with one grid; the backdrop has five.
    static let surfaceClasses: Int = 22
    /// The beats the cases cycle through (reduced to the period when bound).
    static let beats: [Int] = [0, 37, 120, 239, 511]
    /// The largest uniform vector count of any program.
    static let uniformLimit: Int = 32
    /// The declared vectors per program without `u_mvp`, in `LabyrinthProgram` order (contracts/shaders.md); the
    /// compiler may drop one, never add one.
    static let declaredVectors: [Int] = [17, 16, 15, 17, 20, 17, 17, 12, 14, 5]
    /// The frames of a step drawn by the motion test and their N: the door still held, and past `doorHold`.
    static let motionFrames: [Int] = [0, 3, 9, 13, 15, 17]
    static let motionLength: Int = 18
    /// The motion frame's edge in pixels, the largest centroid distance and the least share of the twin's pixels drawn
    /// within 1 px.
    static let motionSize: Int = 512
    static let centreTolerance: Double = 0.5
    static let leastDrawn: Double = 0.95

    // MARK: - Cases

    /// The scenes whose states feed the grids: the stills, a brass level, a caught run at rest and in a step, and three
    /// frames of a step whose door closes.
    static func shots() throws -> [LabyrinthLitShot] {
        var out: [LabyrinthLitShot] = []
        for still in LabyrinthLitFixture.stills { out.append(try LabyrinthLitShot.target(still.id)) }
        out.append(try LabyrinthLitShot.target("tl-002", tick: 5))
        out.append(try LabyrinthLitShot.start("tl-001", tick: 4))
        for frame in [4, 9, 14] { out.append(try LabyrinthLitShot.start("tl-063", from: 4, to: 5, frame: frame)) }
        for frame in [9, 15, 17] { out.append(try LabyrinthLitShot.target("tl-001", from: 4, to: 5, frame: frame)) }
        return out
    }

    /// Every (kind, index, code, coded) of a scene of `level` with `states`.
    static func points(_ states: LabyrinthStateUniforms, level: TimeLockLabyrinthLevel)
        -> [(LabyrinthPartKind, Int, Int, Bool)] {
        var out: [(LabyrinthPartKind, Int, Int, Bool)] = [
            (.ground, 0, 0, true), (.traveler, 0, 0, true), (.route, 0, 0, false), (.corridors, 0, 0, false),
            (.cursor, 0, 0, false),
        ]
        for code in 0...states.tileCount { out.append((.route, 0, code, true)) }
        for code in 0..<(2 * level.sentinelCount) { out.append((.corridors, 0, code, true)) }
        for code in 0...level.gateCount { out.append((.cursor, 0, code, true)) }
        for gate in 0..<level.gateCount {
            for code in 0..<3 { out.append((.door, gate, code, true)) }
            if states.hasPane(gate) { out.append((.door, gate, 3, true)) }
            for code in 0...states.loop { out.append((.dial, gate, code, true)) }
            out.append((.door, gate, 0, false))
            out.append((.dial, gate, 0, false))
        }
        for tick in 0...states.horizon { out.append((.path, 0, tick, true)) }
        for sentinel in 0..<level.sentinelCount {
            for tick in 0...states.horizon { out.append((.sweep, sentinel, tick, true)) }
            out.append((.sentinel, sentinel, 0, true))
            out.append((.sentinel, sentinel, 1, true))
            out.append((.sentinel, sentinel, 0, false))
        }
        if states.verdict != 0 { out.append((.verdict, 0, 0, true)) }
        return out
    }

    /// Every case of every shot, grouped by its twin class and, inside a class, by "<kind> <coded>". The palette, the
    /// tier and the beat cycle with the case's number.
    static func cases() throws -> [LabyrinthPartClass: [String: [LabyrinthGridCase]]] {
        let palettes: [LabyrinthPalette] = LabyrinthPalette.allCases
        var out: [LabyrinthPartClass: [String: [LabyrinthGridCase]]] = [:]
        var number: Int = 0
        for shot in try shots() {
            let states: LabyrinthStateUniforms = try shot.states(look: try LabyrinthLitFixture.look())
            for (kind, index, code, coded) in points(states, level: shot.entry.level) {
                let look: LabyrinthLook = try LabyrinthLitFixture.look(number % 4)
                let beat: Int = TravellingWave.reducedBeat(beats[number % beats.count],
                                                           period: look.beatPeriod(variety: shot.variety))
                let item: LabyrinthGridCase = LabyrinthGridCase(
                    kind: kind, index: index, code: code, coded: coded, states: states, look: look,
                    palette: palettes[number % palettes.count], variety: shot.variety, beat: beat)
                out[item.partClass, default: [:]]["\(kind.rawValue) \(coded)", default: []].append(item)
                number += 1
            }
        }
        return out
    }

    /// `casesPerGrid` cases of `groups`: the groups in turn, evenly spread inside each group.
    static func chosen(_ groups: [String: [LabyrinthGridCase]]) -> [LabyrinthGridCase] {
        let keys: [String] = groups.keys.sorted()
        guard !keys.isEmpty else { return [] }
        let rounds: Int = (casesPerGrid + keys.count - 1) / keys.count
        var out: [LabyrinthGridCase] = []
        for round in 0..<rounds {
            for key in keys where out.count < casesPerGrid {
                guard let group = groups[key], !group.isEmpty else { continue }
                out.append(group[round * group.count / rounds])
            }
        }
        return out
    }

    /// The twin's colour of `item` at cell (`cx`, `cy`) (row 0 at the bottom).
    static func twin(_ item: LabyrinthGridCase, cx: Int, cy: Int) -> SIMD3<Double> {
        let normal: SIMD3<Double> = cx == grid - 1 ? .zero : ParityGrid.normal(cx)
        let viewer: SIMD3<Double> = cy == grid - 1 ? .zero : ParityGrid.toViewer(cy) * 4
        let inputs: LabyrinthShadeInputs = LabyrinthFootprint.inputs(
            kind: item.kind, index: item.index, code: item.code, position: item.position(cx, cy, grid: grid),
            states: item.states, look: item.look, palette: item.palette, variety: item.variety, beat: item.beat,
            coded: item.coded)
        return LabyrinthShading.color(class: item.partClass, normal: normal, toViewer: viewer, look: item.look,
                                      inputs: inputs)
    }

    /// Draws `content` at 64 × 64 and compares it with `table` (row 0 at the bottom); every problem fails the test.
    static func compare(_ content: LabyrinthGridScene.Content, name: String, table: [SIMD3<Int>]) throws {
        let scene: LabyrinthGridScene = LabyrinthGridScene(content)
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try LabyrinthLitFixture.frame(host, size: grid)
        let issues: [String] = scene.problems
        LabyrinthLitFixture.finish(host, name)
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

    // MARK: - T-R03G2005-017 grids

    /// 22 surface grids and five backdrops, each byte within 2 of the twin's.
    @Test func everyClassMatchesTheTwin() throws {
        let all: [LabyrinthPartClass: [String: [LabyrinthGridCase]]] = try Self.cases()
        var grids: Int = 0
        for partClass in LabyrinthPartClass.allCases where partClass != .backdrop {
            let cases: [LabyrinthGridCase] = Self.chosen(all[partClass] ?? [:])
            #expect(cases.count == Self.casesPerGrid, "\(partClass): \(cases.count) cases")
            guard !cases.isEmpty else { continue }
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) in
                Self.twin(cases[(cx + 3 * cy) % cases.count], cx: cx, cy: cy)
            }
            try Self.compare(.surface(cases), name: "\(partClass)", table: table)
            grids += 1
        }
        #expect(grids == Self.surfaceClasses, "one grid per surface class, not \(grids)")
        let side: Double = Double(Self.grid)
        for (number, palette) in LabyrinthPalette.allCases.enumerated() {
            let look: LabyrinthLook = try LabyrinthLitFixture.look(number % 4)
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) in
                let x: Double = (Double(cx) + 0.5) / side
                let y: Double = (Double(cy) + 0.5) / side
                return LabyrinthShading.backdrop(q: (x * x + y * y).squareRoot(), look: look, palette: palette)
            }
            try Self.compare(.backdrop(look, palette), name: "backdrop-\(palette.rawValue)", table: table)
            grids += 1
        }
        #expect(grids == Self.surfaceClasses + 5, "27 grids, not \(grids)")
    }

    // MARK: - T-R03G2005-017 composite

    /// The eight encoded backgrounds, bottom band first, from the twin at an upward normal and a slanted view.
    static func backgrounds(look: LabyrinthLook, palette: LabyrinthPalette) -> [SIMD3<Double>] {
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let view: SIMD3<Double> = SIMD3<Double>(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6))
        var inputs: LabyrinthShadeInputs = LabyrinthShadeInputs(look: look, palette: palette)
        inputs.presence = 1
        inputs.weight = 1
        var out: [SIMD3<Double>] = [.zero]
        for partClass in [LabyrinthPartClass.bed, .tile, .contact, .echoPresent, .traveler] {
            out.append(LabyrinthShading.color(class: partClass, normal: up, toViewer: view, look: look, inputs: inputs))
        }
        out.append(LabyrinthShading.backdrop(q: 0, look: look, palette: palette))
        out.append(SIMD3<Double>(1, 1, 1))
        return out
    }

    /// An encoded colour rounded to the bytes the target stores.
    static func stored(_ colour: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(Double(ParityGrid.byte(colour.x)), Double(ParityGrid.byte(colour.y)),
                      Double(ParityGrid.byte(colour.z))) / 255
    }

    /// One and two panes over eight backgrounds.
    @Test func panesCompositeLikeTheTwin() throws {
        let look: LabyrinthLook = try LabyrinthLitFixture.look()
        let fragment: String = try #require(LabyrinthCellFragment.text(LabyrinthProgram.pane.rawValue))
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-041")
        let states: LabyrinthStateUniforms = try shot.states(look: look)
        let gate: Int = try #require((0..<shot.entry.level.gateCount).first { states.hasPane($0) }, "a closed door")
        let item: LabyrinthGridCase = LabyrinthGridCase(
            kind: .door, index: gate, code: 3, coded: true, states: states, look: look, palette: shot.palette,
            variety: shot.variety, beat: 0)
        #expect(item.partClass == .pane)
        let bands: [SIMD3<Double>] = Self.backgrounds(look: look, palette: shot.palette)
        try #require(bands.count == 8)
        let bandRows: Int = Self.grid / bands.count
        // One 8-bit step in every channel, the rounding slack of the brightness comparison.
        let slack: Double = 1.0 / 255
        var worstOfAll: Int = 0
        for layers in 1...2 {
            let scene: LabyrinthCompositeScene = LabyrinthCompositeScene(item, layers: layers, bands: bands,
                                                                         pane: fragment)
            let host: RenderHost = try RenderHost(scene: scene)
            let image: StillImage = try LabyrinthLitFixture.frame(host, size: Self.grid)
            #expect(scene.failure == nil, "×\(layers): \(scene.failure ?? "")")
            LabyrinthLitFixture.finish(host, "composite ×\(layers)")
            var worst: Int = 0
            var brighter: Int = 0
            for cy in 0..<Self.grid {
                let behind: SIMD3<Double> = Self.stored(bands[cy / bandRows])
                for cx in 0..<Self.grid {
                    let pane: SIMD3<Double> = Self.twin(item, cx: cx, cy: cy)
                    var expected: SIMD3<Double> = behind
                    for _ in 0..<layers {
                        expected = Self.stored(LabyrinthShading.composite(pane: pane, over: expected, look: look))
                    }
                    // Stills are stored top row first; cell row 0 is the bottom row.
                    let i: Int = ((Self.grid - 1 - cy) * Self.grid + cx) * 4
                    var drawn: SIMD3<Double> = .zero
                    for c in 0..<3 {
                        worst = max(worst, abs(Int(image.rgba[i + c]) - ParityGrid.byte(expected[c])))
                        drawn[c] = max(Double(image.rgba[i + c]) / 255 - slack, 0)
                    }
                    let limit: Double = max(PerceptualColor.relativeLuminance(sRGB: pane),
                                            PerceptualColor.relativeLuminance(sRGB: behind))
                    if PerceptualColor.relativeLuminance(sRGB: drawn) > limit { brighter += 1 }
                }
            }
            worstOfAll = max(worstOfAll, worst)
            #expect(worst <= Self.toleranceBytes, "×\(layers): largest difference \(worst)/255")
            #expect(brighter == 0, "×\(layers): \(brighter) pixels brighter than the pane and its background")
        }
        print("PROBE pane-composite \(worstOfAll)")
    }

    // MARK: - T-R03G2005-029 moved vertices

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

    /// The pieces the motion test draws: every moving piece of the scene, and its sentinels and cursor once more as
    /// parts whose codes could not be built.
    static func movingPieces(_ all: [LabyrinthPiece], lower: LabyrinthSceneSnapshot) -> [LabyrinthPiece] {
        var out: [LabyrinthPiece] = []
        for piece in all {
            let moving: [LabyrinthPartKind] = [.traveler, .sentinel, .cursor]
            if piece.isPane || moving.contains(piece.kind) { out.append(piece) }
        }
        for part in lower.parts where part.kind == .sentinel || part.kind == .cursor {
            let mesh: Mesh = VertexCode.uncoded(part.mesh)
            out.append(LabyrinthPiece(kind: part.kind, index: part.index, code: 0, coded: false,
                                      partClass: part.kind == .sentinel ? .body : .hubFree, source: mesh, mesh: mesh))
        }
        return out
    }

    /// Every moving piece of four steps lands where the twin moves it: tl-001's door closes (both directions) and
    /// opens, by the shared window from `doorHold` to 1, and tl-063 has two sentinels and three doors.
    @Test func movedVerticesProjectWithinHalfAPixel() throws {
        let look: LabyrinthLook = try LabyrinthLitFixture.look()
        let scene: LabyrinthMotionScene = LabyrinthMotionScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let size: Int = Self.motionSize
        // `closes`: gate 0's lower tick is open and its upper one closed; false: the reverse; nil: not stated here.
        let routes: [(id: String, from: Int, to: Int, atStart: Bool, closes: Bool?)] = [
            (id: "tl-001", from: 4, to: 5, atStart: false, closes: true),
            (id: "tl-001", from: 5, to: 4, atStart: false, closes: true),
            (id: "tl-001", from: 3, to: 4, atStart: false, closes: false),
            (id: "tl-063", from: 4, to: 5, atStart: true, closes: nil),
        ]
        var kinds: Set<String> = []
        var hidden: Int = 0
        for route in routes {
            let label: String = "\(route.id)-\(route.from)\(route.to)"
            var worst: Double = 0
            var measured: Int = 0
            for frame in Self.motionFrames {
                let shot: LabyrinthLitShot = route.atStart
                    ? try LabyrinthLitShot.start(route.id, from: route.from, to: route.to, frame: frame,
                                                 length: Self.motionLength)
                    : try LabyrinthLitShot.target(route.id, from: route.from, to: route.to, frame: frame,
                                                  length: Self.motionLength)
                let lower: LabyrinthSceneSnapshot = try shot.snapshot()
                let states: LabyrinthStateUniforms = try shot.states(look: look)
                let share: Double = shot.present.share
                if let closes = route.closes, share != 0 {
                    let turned: Double = TickBlend.windowShare(share, from: look.doorHold, to: 1)
                    let closure: Double = closes ? turned : 1 - turned
                    #expect(abs(states.closure[0] - closure) <= 1e-12,
                            "\(label) frame \(frame): closure \(states.closure[0]), expected \(closure)")
                }
                let camera: OrbitCamera = TimeLockLabyrinthSceneCompiler.camera(lower)
                let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
                let all: [LabyrinthPiece] = LabyrinthFootprint.pieces(lower: lower, upper: try shot.upper(),
                                                                      level: shot.entry.level, states: states)
                for piece in Self.movingPieces(all, lower: lower) {
                    let name: String = "\(label) frame \(frame) \(piece.kind.rawValue) \(piece.index) "
                        + "code \(piece.code) coded \(piece.coded)"
                    scene.shot = LabyrinthMotionScene.Shot(piece: piece, camera: camera, states: states, look: look,
                                                           palette: shot.palette, variety: shot.variety)
                    let image: StillImage = try LabyrinthLitFixture.frame(host, size: size)
                    var lit: [Bool] = [Bool](repeating: false, count: size * size)
                    for p in 0..<lit.count { lit[p] = image.rgba[p * 4] > 127 }
                    let drawn: SIMD2<Double>? = Self.centroid(lit, size: size)
                    guard let mesh = piece.mesh else {
                        #expect(drawn == nil, "\(name): an open pane is drawn")
                        hidden += 1
                        continue
                    }
                    let mask: ProjectedCoverage = ProjectedCoverage.mask([mesh], viewProjection: matrix, size: size)
                    guard let drawn, let wanted = Self.centroid(mask.cells, size: size) else {
                        Issue.record("\(name): nothing drawn or nothing expected")
                        continue
                    }
                    let offset: SIMD2<Double> = drawn - wanted
                    let distance: Double = (offset * offset).sum().squareRoot()
                    worst = max(worst, distance)
                    measured += 1
                    kinds.insert(piece.isPane ? "pane" : "\(piece.kind.rawValue) \(piece.code > 0) \(piece.coded)")
                    #expect(distance <= Self.centreTolerance, "\(name): \(distance) px from the twin")
                    #expect(mask.ratios(lit: lit).drawn >= Self.leastDrawn, "\(name): the twin's pixels are drawn")
                }
            }
            #expect(measured > 0, "\(label)")
            print("PROBE moved \(label) \(String(format: "%.4f", worst)) \(measured)")
        }
        LabyrinthLitFixture.finish(host, "moved vertices")
        #expect(hidden > 0, "a pane at closure 0 was looked at")
        let wanted: Set<String> = ["pane", "traveler false true", "sentinel false true", "sentinel true true",
                                   "sentinel false false", "cursor false true", "cursor true true",
                                   "cursor false false"]
        #expect(kinds == wanted, "the moved pieces: \(kinds.sorted())")
    }

    // MARK: - T-R03G2005-017 programs

    /// The active uniform vectors of the ten programs.
    @Test func uniformVectorsStayWithinTheLimit() throws {
        try #require(Self.declaredVectors.count == LabyrinthProgram.allCases.count)
        let scene: LabyrinthProgramScene = LabyrinthProgramScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try LabyrinthLitFixture.frame(host, size: 8)
        LabyrinthLitFixture.finish(host, "uniform vectors")
        for program in LabyrinthProgram.allCases {
            let count: Int = try #require(scene.vectors[program.rawValue], "\(program): no count")
            print("PROBE uniform-vectors \(program) \(count)")
            let names: [String] = scene.names[program.rawValue] ?? []
            #expect(count > 0, "\(program)")
            #expect(count <= Self.declaredVectors[program.rawValue], "\(program): \(count) vectors in \(names)")
            #expect(count <= Self.uniformLimit, "\(program): \(count) vectors in \(names)")
        }
    }

    /// Ten programs compile and link, each from its own expanded text; an unknown class gets the `#error` program.
    @Test func everyProgramCompiles() throws {
        let scene: LabyrinthProgramScene = LabyrinthProgramScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try LabyrinthLitFixture.frame(host, size: 8)
        LabyrinthLitFixture.finish(host, "programs")
        #expect(scene.failures.isEmpty, "\(scene.failures)")
        #expect(scene.vectors.count == 10, "\(scene.vectors.count) programs were built")
        var digests: Set<String> = []
        for program in LabyrinthProgram.allCases {
            let source: LitProgramSource = TimeLockLabyrinthShaders.programSource(classIndex: program.rawValue)
            let digest: String = ShaderSourcePins.digest(source.vertex + source.fragment)
            print("PROBE shader-digest \(program) \(digest)")
            digests.insert(digest)
        }
        #expect(digests.count == 10, "every program has its own text")
        let unknown: LitProgramSource = TimeLockLabyrinthShaders.programSource(classIndex: 13)
        #expect(unknown.fragment.contains("#error"), "an unknown class cannot be built")
    }

    // MARK: - T-R03G2005-033 digest

    /// The digest is printed for the comparison with the host's; `TimeLockLabyrinthLookPinTests` holds the pin.
    @Test func digestEqualsTheHost() {
        let digest: String = LabyrinthLookTable.standard.digest
        print("PROBE tl-look-digest \(digest)")
        #expect(digest.count == 64)
        #expect(digest.allSatisfy { "0123456789abcdef".contains($0) }, "\(digest)")
        #expect(digest == LabyrinthLookTable.standard.digest, "stable across reads")
    }
}
#endif
