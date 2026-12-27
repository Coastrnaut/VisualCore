// PendulumTimeglassLookParityTests — feature R03-G19-05 T-R03G1905-014, T-R03G1905-026 (agent A) (US1; US4;
// FR-R03G1905-006, 008; SC-R03G1905-001, 007; contracts/look.md, contracts/shaders.md; plan row 26). The GPU programs
// of Pendulum Timeglass against their CPU twin `TimeglassShading`, on real GL frames of 64 × 64 cells.
//   - surfaceGridsMatchTheTwin: one grid per surface class (15). A grid mixes 8 cases, spread over all cells by a fixed
//     formula of (x, y), taken in turn from every program that draws the class: codes, pendulums, ticks, held flags,
//     shares and verdicts of real snapshots of nine levels, all five palettes, four tiers and five beats, coded and
//     uncoded. The normal turns with x and the view with y (the shared `ParityGrid` directions); the last column has a
//     zero normal and the last row a zero view; the world height runs over the bob, so the film changes with y. Each
//     cell's byte equals round(twin · 255) within 2. Prints `PROBE look-parity <class> <worst>`.
//   - backdropGridsMatchTheTwin: the whole backdrop program in each of the five palettes, q 0.01 … 1.41.
//   - programsStayInTheUniformBudget: every program compiles; its active uniform vectors without `u_mvp` are at most
//     the contract's list (10, 15, 19, 18, 16, 10, 14, 5) and at most 32 (`PROBE uniform-vectors <program> <count>`).
//   - deformedPiecesLandOnTheTwin: every coded piece of the pendulums (shadow, rod, bob, tag) and of the cursor (rail,
//     pointers), drawn alone in white by the deforming vertex stages at six frames of N = 18 in both directions, has
//     its pixel centroid within 0.5 px of the twin-deformed mesh's (`PROBE deform <id> <worst px>`).
//   - shaderDigestsArePrinted (T-R03G1905-049, -051): the table holds `partPrograms` and the backdrop, no more and no
//     less; each source is fully expanded and unlike the others, and its SHA-256 (vertex text, newline, fragment text)
//     is printed as `PROBE shader-digest <program> <hex>`. The pins belong to R03-G19-09.
//   - lookDigestIsPrinted: `PROBE pt-look-digest <hex>`; the pin belongs to the scene tests.
// A grid runs the program's own fragment text: its varyings become plain globals, its `main` is renamed, and a `main`
// added at the end sets the globals per cell and calls it. So the class choice, the states and the fit are compared,
// not only the shading terms. Frames are read by their own width and height. No clock, no random source.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import PendulumTimeglassExperience
@testable import PendulumTimeglassScene

/// One case of a grid: a point class of one part under the states of a real snapshot, with its look and beat.
struct TimeglassGridCase {
    let kind: TimeglassPartKind
    let index: Int
    /// The part code; the tick for echoes.
    let code: Int
    let coded: Bool
    let states: TimeglassStateUniforms
    let look: TimeglassLook
    let palette: TimeglassPalette
    let variety: TimeglassVariety
    let beat: Int

    /// The world z of the case: the middle of the tick's band for echoes, else 0.
    var z: Double {
        kind == .echoes ? TimeglassShading.bandOrigin - TimeglassShading.tickPitch * Double(code) : 0
    }

    /// The twin's class of the case.
    var partClass: TimeglassPartClass {
        TimeglassShading.partClass(kind: kind, index: index, code: code, z: z, states: states, coded: coded)
    }

    /// The part program that draws the case.
    var program: Int { TimeglassProgram(kind: kind).rawValue }
}

/// Draws one grid: a full-screen pass per case, each keeping only its own cells, or the backdrop program once.
@MainActor
final class TimeglassGridScene: RenderScene {
    /// What a grid shows.
    enum Content {
        case surface([TimeglassGridCase])
        case backdrop(TimeglassLook, TimeglassPalette)
    }

    /// A full-screen triangle without attributes.
    static let vertex: String = """
    precision highp float;
    void main() {
        vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
        gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
    }

    """

    /// The `main` added to a part program: it sets the varyings of the cell and calls the program's own `main`.
    static let cellMain: String = """

    uniform vec2 u_cellPixels;  // frame in pixels
    uniform vec4 u_cellCase;    // case, case count, code, side
    uniform vec4 u_cellWorld;   // y of row 0, y span, z, z span
    void main() {
        vec2 cell = floor(gl_FragCoord.xy * u_cellCase.w / u_cellPixels);
        int number = (int(cell.x + 0.5) + 3 * int(cell.y + 0.5)) % int(u_cellCase.y + 0.5);
        if (number != int(u_cellCase.x + 0.5)) { discard; }
        float last = u_cellCase.w - 1.0;
        float a = 1.5707963267948966 * cell.x / last;
        float b = 1.5707963267948966 * cell.y / last;
        v_normal = cell.x > last - 0.5 ? vec3(0.0) : vec3(sin(a), 0.0, cos(a));
        v_toViewer = cell.y > last - 0.5 ? vec3(0.0) : 4.0 * vec3(0.0, sin(b), cos(b));
        v_uv = vec2(u_cellCase.z / 16.0, 0.0);
        v_world = vec3(0.0, u_cellWorld.x + u_cellWorld.y * cell.y / last,
                       u_cellWorld.z + u_cellWorld.w * (cell.x / last - 0.5));
        pt_programMain();
    }

    """

    /// The build failures and text problems, one text each.
    private(set) var problems: [String] = []
    private let content: Content
    private var programs: [Int: ShaderProgram] = [:]

    init(_ content: Content) { self.content = content }

    /// The fragment of part program `index` with its varyings as globals and the cell `main`; nil when the text does
    /// not have exactly one `main` and the four varyings.
    static func cellFragment(_ index: Int) -> String? {
        let text: String = PendulumTimeglassShaders.programSource(classIndex: index).fragment
        var lines: [String] = []
        var varyings: Int = 0
        for line in text.components(separatedBy: "\n") {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("in "), trimmed.contains(" v_") {
                varyings += 1
                lines.append(String(trimmed.dropFirst(3)))
            } else {
                lines.append(line)
            }
        }
        let pieces: [String] = lines.joined(separator: "\n").components(separatedBy: "void main(")
        guard varyings == 4, pieces.count == 2 else { return nil }
        return pieces.joined(separator: "void pt_programMain(") + cellMain
    }

    /// The program indices the grid needs, ascending.
    private var needed: [Int] {
        switch content {
        case .surface(let cases): return Set(cases.map { $0.program }).sorted()
        case .backdrop: return [PendulumTimeglassShaders.backdropProgram]
        }
    }

    func setup(_ context: RenderContext) throws {
        for index in needed {
            let own: String = PendulumTimeglassShaders.programSource(classIndex: index).fragment
            let isBackdrop: Bool = index == PendulumTimeglassShaders.backdropProgram
            guard let fragment = isBackdrop ? own : Self.cellFragment(index) else {
                problems.append("program \(index): not one main and four varyings")
                continue
            }
            do {
                programs[index] = try context.resources.program(
                    vertex: Self.vertex, fragment: fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: "pt-grid.vert", fragmentName: "pt-grid-\(index).frag")
            } catch {
                problems.append("program \(index): \(error)")
            }
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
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
                PendulumTimeglassShaders.setLookUniforms(program, look: item.look, palette: item.palette,
                                                         variety: item.variety)
                PendulumTimeglassShaders.setStates(program, states: item.states, kind: item.kind, index: item.index,
                                                   coded: item.coded)
                PendulumTimeglassShaders.setBeat(program, states: item.states, index: item.index, beat: item.beat)
                program.setIfPresent("u_cellPixels", SIMD2<Float>(Float(width), Float(height)))
                program.setIfPresent("u_cellCase", SIMD4<Float>(Float(number), Float(cases.count), Float(item.code),
                                                                Float(PendulumTimeglassLookParityTests.grid)))
                program.setIfPresent("u_cellWorld", SIMD4<Float>(Float(PendulumTimeglassLookParityTests.lowY),
                                                                 Float(PendulumTimeglassLookParityTests.spanY),
                                                                 Float(item.z),
                                                                 Float(PendulumTimeglassLookParityTests.spanZ)))
                vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
            }
        case .backdrop(let look, let palette):
            guard let program = programs[PendulumTimeglassShaders.backdropProgram] else { return }
            program.use()
            PendulumTimeglassShaders.setBackdrop(program, look: look, palette: palette, centre: SIMD2<Float>(0, 0),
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

/// Builds every program once and counts its active uniform vectors; draws nothing.
@MainActor
final class TimeglassUniformCountScene: RenderScene {
    /// The uniform vectors per program, `u_mvp` left out.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per program.
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per program.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for program in TimeglassProgram.allCases {
            let source: LitProgramSource = PendulumTimeglassShaders.programSource(classIndex: program.rawValue)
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

/// Draws one undeformed coded piece in white through its program's own vertex stage, with the states' uniforms.
@MainActor
final class TimeglassDeformScene: RenderScene {
    /// The piece drawn next: the part, the coded triangles, the camera and the states.
    struct Shot {
        let kind: TimeglassPartKind
        let index: Int
        let mesh: Mesh
        let camera: OrbitCamera
        let states: TimeglassStateUniforms
    }

    /// A white fragment; the vertex stage's outputs stay unread.
    static let white: String = """
    precision highp float;
    out vec4 color;
    void main() { color = vec4(1.0); }

    """

    /// The next piece.
    var shot: Shot? {
        didSet {
            guard let shot else { return }
            parts.update([LitPart(key: 0, mesh: shot.mesh, programClass: TimeglassProgram(kind: shot.kind).rawValue)])
        }
    }

    private let parts: LitPartDrawing<Int> = LitPartDrawing<Int>(label: "pt-deform") { (index: Int) in
        let source: LitProgramSource = PendulumTimeglassShaders.programSource(classIndex: index)
        return LitProgramSource(vertex: source.vertex, fragment: TimeglassDeformScene.white,
                                vertexName: source.vertexName, fragmentName: "pt-deform-white.frag")
    }

    func setup(_ context: RenderContext) throws { parts.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let shot else { return }
        let camera: LitCameraFrame = LitProgramUniforms.frame(shot.camera, width: context.pixelWidth,
                                                              height: context.pixelHeight)
        try parts.draw(context: context, order: [TimeglassProgram(kind: shot.kind).rawValue]) { _, _, program in
            LitProgramUniforms.setCamera(program, mvp: camera.mvp, eye: camera.eye)
            PendulumTimeglassShaders.setStates(program, states: shot.states, kind: shot.kind, index: shot.index,
                                               coded: true)
        }
    }

    func teardown(_ context: RenderContext) { parts.release() }
}

/// The parity, deformation, budget and digest tests (see the file header).
@MainActor
final class PendulumTimeglassLookParityTests: XCTestCase {
    /// Cells per side, 64.
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin · 255).
    static let toleranceBytes: Int = 2
    /// The cases mixed in one grid.
    static let casesPerGrid: Int = 8
    /// The world height of row 0 and the span to the last row: 0.05 below the bob's foot to 0.05 above its top.
    static let lowY: Double = TimeglassShading.filmFloor - 0.05
    static let spanY: Double = TimeglassShading.filmSpan + 0.1
    /// The spread of an echo cell's z inside its tick band of 0.5.
    static let spanZ: Double = 0.4
    /// The beats the cases cycle through (reduced to the period when bound).
    static let beats: [Int] = [0, 37, 120, 239, 511]
    /// The largest uniform vector count of any program.
    static let uniformBudget: Int = 32
    /// The declared vectors per program without `u_mvp`, in `TimeglassProgram` order (contracts/shaders.md); the
    /// compiler may drop one, never add one.
    static let declaredVectors: [Int] = [10, 15, 19, 18, 16, 10, 14, 5]
    /// The deformation frames and their N.
    static let deformFrames: [Int] = [0, 3, 6, 9, 12, 15]
    static let deformLength: Int = 18
    /// The deformation frame edge in pixels.
    static let deformSize: Int = 512
    /// The largest distance of a drawn piece's centroid from the twin's, pixels.
    static let centreTolerance: Double = 0.5
    /// The least share of the twin's pixels drawn within 1 px.
    static let leastDrawn: Double = 0.95

    /// The scenes whose states feed the grids.
    static func shots() throws -> [TimeglassLitShot] {
        var out: [TimeglassLitShot] = []
        for id in ["pt-001", "pt-021", "pt-041", "pt-061", "pt-081", "pt-008"] {
            out.append(try TimeglassLitShot.target(id))
        }
        for frame in [4, 9, 14] { out.append(try TimeglassLitShot.start("pt-058", from: 0, to: 1, frame: frame)) }
        out.append(try TimeglassLitShot.target("pt-093", tick: 9))
        out.append(try TimeglassLitShot.target("pt-049", tick: 8))
        return out
    }

    /// Every (kind, index, code, coded) of a scene with `states`.
    static func points(_ states: TimeglassStateUniforms) -> [(TimeglassPartKind, Int, Int, Bool)] {
        let n: Int = states.pendulumCount
        var out: [(TimeglassPartKind, Int, Int, Bool)] = [(.ground, 0, 0, true), (.frame, 0, 0, true),
                                                         (.window, 0, 0, true), (.marks, 0, 0, false),
                                                         (.cursor, 0, 0, false)]
        for code in 0..<n { out.append((.marks, 0, code, true)) }
        for code in 0...n { out.append((.cursor, 0, code, true)) }
        for index in 0..<n {
            for code in 0...states.loop { out.append((.dial, index, code, true)) }
            for code in 0..<4 { out.append((.pendulum, index, code, true)) }
            for tick in 0...states.horizon { out.append((.echoes, index, tick, true)) }
            out.append((.dial, index, 0, false))
            out.append((.pendulum, index, 0, false))
        }
        if states.verdict == 1 {
            for code in 0..<n { out.append((.verdict, 0, code, true)) }
            out.append((.verdict, 0, 0, false))
        } else if states.verdict == 2 {
            out.append((.verdict, 0, 0, true))
        }
        return out
    }

    /// Every case of every shot, grouped by its twin class and, inside a class, by "<kind> <coded>". The palette, the
    /// tier and the beat cycle with the case's number.
    static func cases() throws -> [TimeglassPartClass: [String: [TimeglassGridCase]]] {
        var out: [TimeglassPartClass: [String: [TimeglassGridCase]]] = [:]
        var number: Int = 0
        for shot in try shots() {
            let states: TimeglassStateUniforms = TimeglassStateUniforms(snapshot: try shot.snapshot(),
                                                                        level: shot.entry.level,
                                                                        present: shot.present)
            for (kind, index, code, coded) in points(states) {
                let look: TimeglassLook = try TimeglassLookTable.standard.look(tier: number % 4)
                let palette: TimeglassPalette = TimeglassPalette.allCases[number % TimeglassPalette.allCases.count]
                let beat: Int = TravellingWave.reducedBeat(beats[number % beats.count],
                                                           period: look.beatPeriod(variety: shot.variety))
                let item: TimeglassGridCase = TimeglassGridCase(
                    kind: kind, index: index, code: code, coded: coded, states: states, look: look, palette: palette,
                    variety: shot.variety, beat: beat)
                out[item.partClass, default: [:]]["\(kind.rawValue) \(coded)", default: []].append(item)
                number += 1
            }
        }
        return out
    }

    /// `casesPerGrid` cases of `groups`: the groups in turn, evenly spread inside each group.
    static func chosen(_ groups: [String: [TimeglassGridCase]]) -> [TimeglassGridCase] {
        let keys: [String] = groups.keys.sorted()
        guard !keys.isEmpty else { return [] }
        let rounds: Int = (casesPerGrid + keys.count - 1) / keys.count
        var out: [TimeglassGridCase] = []
        for round in 0..<rounds {
            for key in keys where out.count < casesPerGrid {
                guard let group = groups[key], !group.isEmpty else { continue }
                out.append(group[round * group.count / rounds])
            }
        }
        return out
    }

    /// The twin's colour of cell (`cx`, `cy`) of the grid of `cases` (row 0 at the bottom).
    static func expected(_ cases: [TimeglassGridCase], cx: Int, cy: Int) -> SIMD3<Double> {
        let item: TimeglassGridCase = cases[(cx + 3 * cy) % cases.count]
        let normal: SIMD3<Double> = cx == grid - 1 ? .zero : ParityGrid.normal(cx)
        let viewer: SIMD3<Double> = cy == grid - 1 ? .zero : ParityGrid.toViewer(cy) * 4
        let y: Double = lowY + spanY * Double(cy) / Double(grid - 1)
        let inputs: TimeglassShadeInputs = TimeglassFootprint.inputs(
            kind: item.kind, index: item.index, code: item.code, y: y, states: item.states, look: item.look,
            palette: item.palette, variety: item.variety, beat: item.beat, coded: item.coded)
        return TimeglassShading.color(class: item.partClass, normal: normal, toViewer: viewer, look: item.look,
                                      inputs: inputs)
    }

    /// Draws `content` at 64 × 64 and compares it with `table` (row 0 at the bottom); every problem fails the test.
    static func compare(_ content: TimeglassGridScene.Content, name: String, table: [SIMD3<Int>]) throws {
        let scene: TimeglassGridScene = TimeglassGridScene(content)
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try host.renderOffscreen(width: grid, height: grid, time: 0)
        var issues: [String] = scene.problems
        if let error = host.lastError { issues.append("host: \(error)") }
        TimeglassLitFixture.finish(host, name)
        let row: Int = image.width * 4
        var bottomUp: [UInt8] = []
        bottomUp.reserveCapacity(image.rgba.count)
        for y in stride(from: image.height - 1, through: 0, by: -1) {
            bottomUp.append(contentsOf: image.rgba[(y * row)..<((y + 1) * row)])
        }
        let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: bottomUp, width: image.width, height: image.height, grid: grid, expected: table,
            tolerance: toleranceBytes, name: name, probe: "look-parity \(name)", issues: issues)
        XCTAssertNotNil(result.worst, "\(name): the grid was not compared")
        for problem in result.problems { XCTFail(problem) }
    }

    // MARK: - T-R03G1905-014 grids

    func testSurfaceGridsMatchTheTwin() throws {
        let all: [TimeglassPartClass: [String: [TimeglassGridCase]]] = try Self.cases()
        var grids: Int = 0
        for partClass in TimeglassPartClass.allCases where partClass != .backdrop {
            let cases: [TimeglassGridCase] = Self.chosen(all[partClass] ?? [:])
            XCTAssertEqual(cases.count, Self.casesPerGrid, "\(partClass): \(cases.count) cases")
            guard !cases.isEmpty else { continue }
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) in
                Self.expected(cases, cx: cx, cy: cy)
            }
            try Self.compare(.surface(cases), name: "\(partClass)", table: table)
            grids += 1
        }
        XCTAssertEqual(grids, 15, "one grid per surface class")
    }

    func testBackdropGridsMatchTheTwin() throws {
        for (number, palette) in TimeglassPalette.allCases.enumerated() {
            let look: TimeglassLook = try TimeglassLookTable.standard.look(tier: number % 4)
            let side: Double = Double(Self.grid)
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) in
                let x: Double = (Double(cx) + 0.5) / side, y: Double = (Double(cy) + 0.5) / side
                return TimeglassShading.backdrop(q: (x * x + y * y).squareRoot(), look: look, palette: palette)
            }
            try Self.compare(.backdrop(look, palette), name: "backdrop-\(palette.rawValue)", table: table)
        }
    }

    // MARK: - T-R03G1905-014 uniform budget and digest

    func testProgramsStayInTheUniformBudget() throws {
        XCTAssertEqual(Self.declaredVectors.count, TimeglassProgram.allCases.count)
        let scene: TimeglassUniformCountScene = TimeglassUniformCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: 8, height: 8, time: 0)
        TimeglassLitFixture.finish(host, "uniform vectors")
        XCTAssertEqual(scene.failures, [], "every program compiles")
        for program in TimeglassProgram.allCases {
            guard let count = scene.vectors[program.rawValue] else {
                XCTFail("\(program): no count")
                continue
            }
            print("PROBE uniform-vectors \(program) \(count)")
            let names: [String] = scene.names[program.rawValue] ?? []
            XCTAssertGreaterThan(count, 0, "\(program)")
            XCTAssertLessThanOrEqual(count, Self.declaredVectors[program.rawValue], "\(program): \(names)")
            XCTAssertLessThanOrEqual(count, Self.uniformBudget, "\(program): \(names)")
        }
    }

    func testLookDigestIsPrinted() {
        let digest: String = TimeglassLookTable.standard.digest
        print("PROBE pt-look-digest \(digest)")
        XCTAssertEqual(digest.count, 64)
        XCTAssertTrue(digest.allSatisfy { "0123456789abcdef".contains($0) }, digest)
        XCTAssertEqual(digest, TimeglassLookTable.standard.digest, "stable across reads")
    }

    // MARK: - T-R03G1905-049, T-R03G1905-051 program table and shader digests

    func testShaderDigestsArePrinted() {
        let listed: [Int] = PendulumTimeglassShaders.partPrograms + [PendulumTimeglassShaders.backdropProgram]
        let every: [Int] = TimeglassProgram.allCases.map { $0.rawValue }
        XCTAssertEqual(listed.sorted(), every, "every program is listed once")
        XCTAssertEqual(PendulumTimeglassShaders.table.keys.sorted(), every, "the table holds the listed programs")
        XCTAssertEqual(PendulumTimeglassShaders.programOrder.sorted(), every, "every program is drawn once")
        var seen: Set<String> = []
        for program in TimeglassProgram.allCases {
            let source: LitProgramSource = PendulumTimeglassShaders.programSource(classIndex: program.rawValue)
            let text: String = source.vertex + "\n" + source.fragment
            // The library's comments may name an include, so only lines that are one count.
            var includes: [String] = []
            for line in text.components(separatedBy: "\n") where line.hasPrefix("#include") { includes.append(line) }
            XCTAssertEqual(includes, [], "\(program): every include is expanded")
            let digest: String = StableHash.sha256Hex(Array(text.utf8))
            print("PROBE shader-digest \(program) \(digest)")
            XCTAssertEqual(digest.count, 64, "\(program)")
            XCTAssertTrue(seen.insert(digest).inserted, "\(program): the sources of another program")
        }
        XCTAssertEqual(seen.count, 8, "eight sources")
    }

    // MARK: - T-R03G1905-026 vertex deformation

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

    func testDeformedPiecesLandOnTheTwin() throws {
        let scene: TimeglassDeformScene = TimeglassDeformScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let size: Int = Self.deformSize
        let routes: [(id: String, from: Int, to: Int, atStart: Bool)] = [
            (id: "pt-058", from: 0, to: 1, atStart: true), (id: "pt-058", from: 1, to: 0, atStart: true),
            (id: "pt-033", from: 2, to: 3, atStart: false),
        ]
        for route in routes {
            var worst: Double = 0
            var measured: Int = 0
            for frame in Self.deformFrames {
                let shot: TimeglassLitShot = route.atStart
                    ? try TimeglassLitShot.start(route.id, from: route.from, to: route.to, frame: frame,
                                                 length: Self.deformLength)
                    : try TimeglassLitShot.target(route.id, from: route.from, to: route.to, frame: frame,
                                                  length: Self.deformLength)
                let snapshot: TimeglassSceneSnapshot = try shot.snapshot()
                let level: PendulumTimeglassLevel = shot.entry.level
                let states: TimeglassStateUniforms = TimeglassStateUniforms(snapshot: snapshot, level: level,
                                                                            present: shot.present)
                let rest: TimeglassStateUniforms = TimeglassStateUniforms(
                    snapshot: snapshot, level: level, present: TimeglassPresent(tick: snapshot.tick))
                let camera: OrbitCamera = PendulumTimeglassSceneCompiler.camera(snapshot)
                let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
                for part in snapshot.parts where part.kind == .pendulum || part.kind == .cursor {
                    let drawn: [TimeglassPiece] = try TimeglassFootprint.pieces(of: part, snapshot: snapshot,
                                                                                level: level, states: rest)
                    let moved: [TimeglassPiece] = try TimeglassFootprint.pieces(of: part, snapshot: snapshot,
                                                                                level: level, states: states)
                    XCTAssertEqual(drawn.count, moved.count, "\(route.id): \(part.kind)")
                    for (before, after) in zip(drawn, moved) {
                        let name: String = "\(route.id) \(route.from)-\(route.to) frame \(frame) \(part.kind) "
                            + "\(part.index) code \(before.code)"
                        scene.shot = TimeglassDeformScene.Shot(kind: part.kind, index: part.index, mesh: before.mesh,
                                                               camera: camera, states: states)
                        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
                        XCTAssertEqual(image.width, image.height, name)
                        var lit: [Bool] = [Bool](repeating: false, count: image.width * image.height)
                        for p in 0..<lit.count { lit[p] = image.rgba[p * 4] > 127 }
                        let mask: ProjectedCoverage = ProjectedCoverage.mask([after.mesh], viewProjection: matrix,
                                                                             size: image.width)
                        guard let there = Self.centroid(lit, size: image.width),
                              let wanted = Self.centroid(mask.cells, size: image.width) else {
                            XCTFail("\(name): nothing drawn or nothing expected")
                            continue
                        }
                        let offset: SIMD2<Double> = there - wanted
                        let distance: Double = (offset * offset).sum().squareRoot()
                        worst = max(worst, distance)
                        measured += 1
                        XCTAssertLessThanOrEqual(distance, Self.centreTolerance, name)
                        XCTAssertGreaterThanOrEqual(mask.ratios(lit: lit).drawn, Self.leastDrawn, name)
                    }
                }
            }
            XCTAssertNil(host.lastError, "\(route.id): \(String(describing: host.lastError))")
            XCTAssertGreaterThan(measured, 0, "\(route.id)")
            print("PROBE deform \(route.id)-\(route.from)\(route.to) \(String(format: "%.4f", worst)) \(measured)")
        }
        TimeglassLitFixture.finish(host, "deformation")
    }
}
#endif
