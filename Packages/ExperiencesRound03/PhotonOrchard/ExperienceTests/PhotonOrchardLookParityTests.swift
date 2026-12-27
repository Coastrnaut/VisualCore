// PhotonOrchardLookParityTests — feature R03-G17-05 T-R03G1705-020, 024 (agent E) (US1 AC2; US2 AC3; FR-R03G1705-009,
// 013; SC-R03G1705-001, 007; research D3 … D6, D9, D15; contracts/look.md, contracts/translucent.md §Semantics 4, 5).
// The GLSL of `PhotonOrchardShaders` equals its CPU twin `OrchardShading` within 2/255 per channel, every grid drawn
// through the shared `ParityRun.draw` (one host, each `ParityScene` replacing the previous one) and destroyed with 0
// leaked GPU objects:
//   - surfaceGridsMatchTheTwin: the 14 surface classes at the tier-0 look of `OrchardLookTable.standard`, 64 × 64 cells
//     each, compared by the shared `ParityGrid.inspect` (`PROBE look-parity <case> <maxError>`); the beam in four grids
//     (an arriving and a lost beam with three sweeps and one zero-length sweep at beats 0 and 120, and the refused
//     knots' table). Cell (x, y): the shared `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)`, the fraction
//     t = (x + y) ÷ 126 (0 … 1; the film height of the prism bodies, the arc fraction s of the beam) and the integer
//     hue (⌊x ÷ 8⌋ + 3 ⌊y ÷ 8⌋) mod 12 (every hue appears). Look, variety, states, knots and beat are written by the
//     shaders' own setters (`setLookUniforms`, `setStates`, `setBeat`) as the lit drawing writes them per draw. The GPU
//     colour is the straight `vc_srgbEncode(vc_fitLuminance(po_shadeLinear(...)))` (the opacity is the composite
//     test's), the twin `LitShading.encode(LitShading.fitted(OrchardShading.colour(...)))`.
//   - zeroVectorCellsMatchTheTwin: the 14 classes again with the zero normal in columns 0 … 31 and the zero view in
//     rows 0 … 31 (four quadrants), so the shared zero guards are compared apart (`PROBE look-parity zero-<class> …`).
//   - backdropMatchesTheTwin: the backdrop program of each of the 5 palettes drawn whole (its own `main`, the centre at
//     pixel (0, 0), half diagonal 80 px, so q passes 1), compared pixel by pixel with `OrchardShading.backdrop`.
//   - compositeMatchesTheTwin (T-024): the drawing's own route for a prism body, `LitPartDrawing.translucentClasses`
//     with `OrchardProgram.translucent`: an opaque quad of eight background bands (black, ground, leaf, the prism
//     palette's backdrop centre, capped warn, a beam, a ripe crystal, white; the twin's own colours) under one and two
//     body quads whose fragment calls `po_shadeLinear` and writes the premultiplied colour and `u_film.w`; every pixel
//     equals `encode(fit(body)) · a + behind · (1 − a)` applied once or twice, within 2/255, and is no brighter in
//     linear light than the brighter of body and background (`PROBE glass-composite <maxError>`).
//   - uniformVectorsStayWithinTheBudget: every program of `OrchardProgram` compiled once; its active uniforms (array
//     size times matrix columns, without `u_mvp`) are at most 32 (`PROBE uniform-vectors <program> <count>`; the model
//     declares 16, 16, 20, 17, 22, 25, 22, 5, 17 for programs 0 … 8, and a compiler may drop unread ones, so a count
//     above the model is a failure and a lower one is not).
//   - lookDigestIsPrinted: `OrchardLookTable.standard.digest` is 64 lowercase hex digits, stable across reads, printed
//     as `PROBE po-look-digest <hex>` and equal to `hostPin` once the lead has recorded it there.
//   - programsDefineTheComparedFunction: every part program calls the compared function, the game's source defines no
//     shared (`vc_`) function, and an unknown class gives the program that names "Photon Orchard".
// Deterministic: no clock, no random source. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PhotonOrchardCore
import UIKit
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import PhotonOrchardExperience
@testable import PhotonOrchardScene

/// Compiles every Photon Orchard program once on the host's context and keeps its uniform vector count; releases the
/// programs at teardown. Draws nothing.
@MainActor
final class OrchardUniformCountScene: RenderScene {
    /// The uniform vectors per program class, filled at setup.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per program class (for the failure text).
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per program.
    private(set) var failures: [String] = []
    /// The programs built at setup.
    private var programs: [ShaderProgram] = []

    /// The uniform vectors of `program`: per active uniform but `u_mvp`, its array size times its matrix columns
    /// (4 for mat4, 3 for mat3, else 1). Cost: O(uniforms). Deterministic.
    static func count(_ program: ShaderProgram) -> Int {
        var total: Int = 0
        for name in program.uniforms.keys.sorted() where name != PhotonOrchardShaders.Uniform.mvp {
            guard let uniform = program.uniforms[name] else { continue }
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

    /// Builds each program of `OrchardProgram` from `PhotonOrchardShaders.programSource(classIndex:)`.
    func setup(_ context: RenderContext) throws {
        for program in OrchardProgram.allCases {
            let source: LitProgramSource = PhotonOrchardShaders.programSource(classIndex: program.rawValue)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                programs.append(built)
                vectors[program.rawValue] = Self.count(built)
                names[program.rawValue] = built.uniforms.keys.sorted()
            } catch {
                failures.append("\(program): \(error)")
            }
        }
    }

    /// Nothing changes with the size.
    func resize(_ context: RenderContext) {}

    /// Draws nothing (the programs are only measured).
    func render(_ context: RenderContext, frame: FrameInfo) throws {}

    /// Releases every program.
    func teardown(_ context: RenderContext) {
        for program in programs { context.resources.release(program) }
        programs = []
    }
}

/// Draws the background bands and `layers` prism bodies over them through the shared `LitPartDrawing` with the game's
/// translucent classes: the blend, the culling and the depth writes are the shared drawing's own.
@MainActor
final class OrchardCompositeScene: RenderScene {
    /// The class of the background quad (the backdrop's number: an opaque class).
    nonisolated static let backClass: Int = OrchardProgram.backdrop.rawValue
    /// The class of the body quads.
    nonisolated static let bodyClass: Int = OrchardProgram.prism.rawValue
    /// The full-screen vertex stage that keeps the quad's clip depth.
    nonisolated static let vertex: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    void main() {
        gl_Position = vec4(a_position, 1.0);
    }

    """

    /// The shared part drawing (keys: 0 the background, 1 … the bodies).
    let drawing: LitPartDrawing<Int>
    /// The encoded background colour of each band, bottom band first.
    let bands: [SIMD3<Double>]
    /// The look and variety of the bodies.
    let look: OrchardLook
    let variety: OrchardVariety
    /// The error of the last draw, or nil.
    private(set) var failure: String?

    /// The scene of `layers` bodies of class `partClass` over `bands`. The bodies are handed far to near.
    init(partClass: OrchardPartClass, layers: Int, bands: [SIMD3<Double>], look: OrchardLook,
         variety: OrchardVariety) {
        self.bands = bands
        self.look = look
        self.variety = variety
        let body: String = PhotonOrchardLookParityTests.bodyFragment(partClass)
        let back: String = PhotonOrchardLookParityTests.bandFragment(bands.count)
        drawing = LitPartDrawing<Int>(label: "photon-orchard-composite") { (index: Int) -> LitProgramSource in
            LitProgramSource.expanded(vertex: Self.vertex, fragment: index == Self.bodyClass ? body : back,
                                      vertexName: "po-composite.vert", fragmentName: "po-composite-\(index).frag")
        }
        drawing.translucentClasses = OrchardProgram.translucent
        var parts: [LitPart<Int>] = [LitPart(key: 0, mesh: Self.quad(z: 0.5), programClass: Self.backClass)]
        for layer in 0..<layers {
            parts.append(LitPart(key: layer + 1, mesh: Self.quad(z: 0.25 - 0.25 * Double(layer)),
                                 programClass: Self.bodyClass))
        }
        drawing.update(parts)
    }

    /// The full-screen quad at clip depth `z`, counter-clockwise.
    static func quad(z: Double) -> Mesh {
        var mesh: Mesh = Mesh.screenQuad
        for i in 0..<mesh.positions.count { mesh.positions[i].z = z }
        return mesh
    }

    func setup(_ context: RenderContext) throws {
        drawing.markNeedsSync()
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        var colours: [Float] = []
        for band in bands { colours.append(contentsOf: [Float(band.x), Float(band.y), Float(band.z), 1]) }
        let size: SIMD2<Float> = SIMD2<Float>(Float(context.pixelWidth), Float(context.pixelHeight))
        do {
            try drawing.draw(context: context, order: [Self.backClass, Self.bodyClass]) { _, _, program in
                program.setIfPresent("u_resolution", size)
                program.setIfPresent("u_bands", vec4Floats: colours)
                PhotonOrchardShaders.setLookUniforms(program, look: self.look, variety: self.variety)
            }
        } catch {
            failure = "\(error)"
            drawing.release()
        }
    }

    func teardown(_ context: RenderContext) {
        drawing.release()
    }
}

@MainActor
final class PhotonOrchardLookParityTests: XCTestCase {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    nonisolated static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The fraction of cell (x, y) is (x + y) ÷ `gridSteps` (0 … 1).
    nonisolated static let gridSteps: Int = 126
    /// Cells per hue band of the grid (8: eight bands per side); also the rows of a background band.
    nonisolated static let hueBand: Int = 8
    /// The hue of cell (x, y) is (⌊x ÷ 8⌋ + `hueRowStride` · ⌊y ÷ 8⌋) mod 12.
    nonisolated static let hueRowStride: Int = 3
    /// The 12 wheel steps.
    nonisolated static let wheelSteps: Int = 12
    /// The beats of the beam grids (0, and 120 inside the period).
    static let beamBeats: [Int] = [0, 120]
    /// The tier of every grid.
    static let tier: Int = 0
    /// The level whose palette, variety and states bind every grid.
    static let stateLevel: String = "po-081"
    /// The backdrop's half diagonal in pixels (the centre is pixel (0, 0)), so q passes 1 inside the frame.
    static let backdropHalfDiagonal: Double = 80
    /// The largest uniform vector count of a program (spec §Nonfunctional guardrails).
    static let uniformBudget: Int = 32
    /// The declared uniform vectors of programs 0 … 8 (research D6, the model's counts).
    static let modelVectors: [Int] = [16, 16, 20, 17, 22, 25, 22, 5, 17]
    /// The GLSL shading function every part program calls.
    nonisolated static let shadeFunction: String = "po_shadeLinear"
    /// The digest pinned by the host pin suite (`PhotonOrchardLookPinTests`); "RECORD" until the lead has recorded it.
    static let hostPin: String = "a0113e2c6a47080ebf82568276283ace0b939f523433334667b8448531b1044b"

    /// One parity case: its printed name, the twin class (`.backdrop` for a backdrop grid), the beam table, the beat,
    /// the palette and whether the zero-vector quadrants replace the normal and the view.
    struct ParityCase: Sendable {
        let name: String
        let partClass: OrchardPartClass
        var knots: OrchardBeamKnots?
        var beat: Int = 0
        var palette: OrchardPalette = .prism
        var zero: Bool = false
    }

    /// A beam from hue 2 with three sweeps (shifts 5, 11 and 1) and a zero-length sweep (shift 3) between the first
    /// two, its last leg from s = 0.7; lost or arriving. No knot lies on a cell fraction k ÷ 126 where the step jumps.
    static func beamKnots(arrives: Bool) -> OrchardBeamKnots {
        let knots: [SIMD4<Double>] = [
            SIMD4<Double>(0.15, 0.3, 2, 5), SIMD4<Double>(0.4, 0.4, 7, 3), SIMD4<Double>(0.45, 0.55, 10, 11),
            SIMD4<Double>(0.6, 0.7, 21, 1),
        ]
        return OrchardBeamKnots(knots: knots, beam: SIMD4<Double>(2, 4, 0.7, arrives ? 1 : 0))
    }

    /// The surface grids: one per class of `OrchardPartClass` but the backdrop, the beam as described in the header.
    static func surfaceCases() -> [ParityCase] {
        var out: [ParityCase] = []
        for partClass in OrchardPartClass.allCases where partClass != .backdrop && partClass != .beam {
            out.append(ParityCase(name: "\(partClass)", partClass: partClass))
        }
        for beat in beamBeats {
            out.append(ParityCase(name: "beam-arrives-b\(beat)", partClass: .beam, knots: beamKnots(arrives: true),
                                  beat: beat))
            out.append(ParityCase(name: "beam-lost-b\(beat)", partClass: .beam, knots: beamKnots(arrives: false),
                                  beat: beat))
        }
        out.append(ParityCase(name: "beam-refused", partClass: .beam, knots: OrchardBeamKnots.failed(hue: 4)))
        return out
    }

    /// The 14 zero-vector grids: one per surface class (the arriving beam at beat 0).
    static func zeroCases() -> [ParityCase] {
        var out: [ParityCase] = []
        var seen: Set<Int> = []
        for base in surfaceCases() where !seen.contains(base.partClass.rawValue) {
            seen.insert(base.partClass.rawValue)
            out.append(ParityCase(name: "zero-\(base.partClass)", partClass: base.partClass, knots: base.knots,
                                  zero: true))
        }
        return out
    }

    /// The 5 backdrop grids, palette order.
    static func backdropCases() -> [ParityCase] {
        var out: [ParityCase] = []
        for palette in OrchardPalette.allCases {
            out.append(ParityCase(name: "backdrop-\(palette.rawValue)", partClass: .backdrop, palette: palette))
        }
        return out
    }

    /// The program that draws `partClass` (research D6; badge and warn, which two programs draw, by their first).
    nonisolated static func program(of partClass: OrchardPartClass) -> OrchardProgram {
        switch partClass {
        case .ground: return .ground
        case .foliage: return .foliage
        case .lantern, .badge: return .emitters
        case .prismLit, .prismDark: return .prism
        case .pointerTurn, .pointerPinned: return .pointers
        case .crystalRipe, .crystalDark, .warn: return .fruits
        case .crownHeld, .crownBlaze: return .flares
        case .beam: return .beam
        case .backdrop: return .backdrop
        }
    }

    /// The part kind whose states `program` takes (`setStates`); the ground's for the backdrop.
    static func kind(of program: OrchardProgram) -> PhotonPartKind {
        switch program {
        case .ground, .backdrop: return .ground
        case .foliage: return .foliage
        case .emitters: return .emitters
        case .prism, .pointers: return .prism
        case .fruits: return .fruits
        case .beam: return .beam
        case .flares: return .flares
        }
    }

    // MARK: - Cells

    /// The fraction t of cell (`cx`, `cy`): (cx + cy) ÷ 126.
    static func cellFraction(_ cx: Int, _ cy: Int) -> Double {
        Double(cx + cy) / Double(gridSteps)
    }

    /// The integer hue of cell (`cx`, `cy`): (⌊cx ÷ 8⌋ + 3 ⌊cy ÷ 8⌋) mod 12.
    static func cellHue(_ cx: Int, _ cy: Int) -> Int {
        (cx / hueBand + hueRowStride * (cy / hueBand)) % wheelSteps
    }

    /// The fitted, sRGB-encoded colour of a linear colour, 0 … 1 (what an opaque class writes).
    static func encoded(_ linear: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(linear))
    }

    /// The twin's encoded colour of cell (`cx`, `cy`) of the surface case `parityCase`.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: OrchardLook,
                     variety: OrchardVariety) -> SIMD3<Double> {
        let half: Int = grid / 2
        var normal: SIMD3<Double> = ParityGrid.normal(cx)
        var toViewer: SIMD3<Double> = ParityGrid.toViewer(cy)
        if parityCase.zero && cx < half { normal = .zero }
        if parityCase.zero && cy < half { toViewer = .zero }
        let fraction: Double = cellFraction(cx, cy)
        let linear: SIMD3<Double> = OrchardShading.colour(
            parityCase.partClass, normal: normal, toViewer: toViewer, look: look, variety: variety,
            hue: cellHue(cx, cy), height: fraction, beam: parityCase.knots, s: fraction, beat: parityCase.beat)
        return encoded(linear)
    }

    // MARK: - Fragments

    /// The parity fragment of a surface case: the program's own prelude (define, includes, look uniforms, `po_`
    /// functions), the shared cell preamble, the cell's fraction and hue, the zero quadrants when asked, and the
    /// encoded fitted colour of the shading function.
    static func fragment(_ parityCase: ParityCase) -> String {
        let band: String = GLSLLiteral.float(Double(hueBand))
        let stride: String = GLSLLiteral.float(Double(hueRowStride))
        let steps: String = GLSLLiteral.float(Double(wheelSteps))
        var text: String = PhotonOrchardShaders.prelude(program: program(of: parityCase.partClass))
        text += ParityGrid.glslCellPreamble(grid: grid)
        text += "    float t = (cell.x + cell.y) / \(GLSLLiteral.float(Double(gridSteps)));\n"
        text += "    float k = mod(floor(cell.x / \(band)) + \(stride) * floor(cell.y / \(band)), \(steps));\n"
        if parityCase.zero {
            let half: String = GLSLLiteral.float(Double(grid / 2))
            text += "    n = cell.x < \(half) ? vec3(0.0) : n;\n"
            text += "    v = cell.y < \(half) ? vec3(0.0) : v;\n"
        }
        text += "    vec3 linear = \(shadeFunction)(\(parityCase.partClass.rawValue), n, v, k, t, t);\n"
        text += "    color = vec4(vc_srgbEncode(vc_fitLuminance(linear)), 1.0);\n}\n"
        return text
    }

    /// The composite's body fragment: the body of class `partClass` at the cell's normal, view and height, written as
    /// the prism program writes it: premultiplied by `u_film.w`.
    nonisolated static func bodyFragment(_ partClass: OrchardPartClass) -> String {
        var text: String = PhotonOrchardShaders.prelude(program: .prism)
        text += ParityGrid.glslCellPreamble(grid: grid)
        text += "    float t = (cell.x + cell.y) / \(GLSLLiteral.float(Double(gridSteps)));\n"
        text += "    vec3 linear = \(shadeFunction)(\(partClass.rawValue), n, v, 0.0, t, 0.0);\n"
        text += "    color = vec4(vc_srgbEncode(vc_fitLuminance(linear)) * u_film.w, u_film.w);\n}\n"
        return text
    }

    /// The composite's background fragment: `count` horizontal bands of `u_bands`, bottom band first.
    nonisolated static func bandFragment(_ count: Int) -> String {
        """
        precision highp float;
        uniform vec2 u_resolution;
        uniform vec4 u_bands[\(count)];
        out vec4 color;
        void main() {
            int band = int(floor(gl_FragCoord.y * \(GLSLLiteral.float(Double(count))) / u_resolution.y));
            color = vec4(u_bands[clamp(band, 0, \(count - 1))].rgb, 1.0);
        }

        """
    }

    // MARK: - Binding

    /// The curriculum entry of `stateLevel` with its variety and the uploaded state arrays of its target setting.
    static func gridStates() throws -> (variety: OrchardVariety, uploads: [String: [Float]]) {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try PhotonOrchardLitStillTests.entry(stateLevel, in: curriculum)
        let variety: OrchardVariety = OrchardVariety(entry: entry)
        let snapshot: PhotonSceneSnapshot = try PhotonOrchardSceneCompiler.compile(entry.level, setting: entry.target,
                                                                                   tier: tier)
        let states: OrchardStateUniforms = OrchardStateUniforms(snapshot: snapshot, level: entry.level,
                                                                palette: OrchardPalette(name: entry.palette),
                                                                variety: variety)
        XCTAssertTrue(states.solved, "\(stateLevel) is solved at its target setting")
        XCTAssertNil(states.knotReason, "\(stateLevel): every knot table is built")
        return (variety, states.uploads)
    }

    /// `uploads` with beam 0's knots and vector replaced by `knots`, in the layout of `OrchardStateUniforms.uploads`.
    static func withBeam(_ uploads: [String: [Float]], _ knots: OrchardBeamKnots) -> [String: [Float]] {
        let row: Int = 4 * PhotonOrchardShaders.knotSlots
        var table: [Float] = uploads[PhotonOrchardShaders.Uniform.knots] ?? []
        var ends: [Float] = uploads[PhotonOrchardShaders.Uniform.beam] ?? []
        XCTAssertGreaterThanOrEqual(table.count, row, "the knot table holds beam 0")
        XCTAssertGreaterThanOrEqual(ends.count, 4, "the beam table holds beam 0")
        guard table.count >= row, ends.count >= 4 else { return uploads }
        var flat: [Float] = []
        for knot in knots.knots { for c in 0..<4 { flat.append(Float(knot[c])) } }
        flat = UniformArrayPadding.padded(flat, count: row)
        for i in 0..<row { table[i] = flat[i] }
        for c in 0..<4 { ends[c] = Float(knots.beam[c]) }
        var out: [String: [Float]] = uploads
        out[PhotonOrchardShaders.Uniform.knots] = table
        out[PhotonOrchardShaders.Uniform.beam] = ends
        return out
    }

    /// Draws the surface cases of `list` on one host and inspects each grid with the shared `ParityGrid.inspect`
    /// (probe "look-parity <case>", bound 2/255), failing on each problem. Returns the grids compared and the classes
    /// seen; the host is destroyed with no leaked GPU object.
    static func compareSurfaceGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, classes: Set<Int>) {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: tier)
        let states: (variety: OrchardVariety, uploads: [String: [Float]]) = try gridStates()
        var grids: Int = 0
        var classes: Set<Int> = []
        let leaked: Int = try ParityRun.draw(list, side: grid, scene: { (parityCase: ParityCase) -> ParityScene in
            let drawn: OrchardProgram = program(of: parityCase.partClass)
            let uploads: [String: [Float]] = parityCase.knots.map { withBeam(states.uploads, $0) } ?? states.uploads
            return ParityScene(fragment: fragment(parityCase), name: "po-parity-\(parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   PhotonOrchardShaders.setLookUniforms(program, look: look, variety: states.variety)
                                   PhotonOrchardShaders.setStates(program, uploads: uploads, kind: kind(of: drawn),
                                                                  index: 0, uncoded: false)
                                   PhotonOrchardShaders.setBeat(program, beat: parityCase.beat, look: look)
                               })
        }, inspect: { (parityCase: ParityCase, frame: ParityFrame) -> Void in
            let name: String = parityCase.name
            let expected: [SIMD3<Int>] = ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
                twin(parityCase, cx: cx, cy: cy, look: look, variety: states.variety)
            }
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid, expected: expected,
                tolerance: toleranceBytes, name: name, probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { XCTFail(problem) }
            guard result.worst != nil else { return }
            grids += 1
            classes.insert(parityCase.partClass.rawValue)
        })
        XCTAssertEqual(leaked, 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, classes)
    }

    /// Every surface class number (all of `OrchardPartClass` but the backdrop).
    static func surfaceClasses() -> Set<Int> {
        var every: Set<Int> = []
        for partClass in OrchardPartClass.allCases where partClass != .backdrop { every.insert(partClass.rawValue) }
        return every
    }

    // MARK: - T-R03G1705-020

    func testProgramsDefineTheComparedFunction() throws {
        for program in OrchardProgram.allCases where program != .backdrop {
            let source: String = PhotonOrchardShaders.programSource(classIndex: program.rawValue).fragment
            XCTAssertTrue(source.contains("\(Self.shadeFunction)("), "program \(program) shades with the function")
            XCTAssertTrue(source.contains("void main("), "program \(program) has a main")
            XCTAssertFalse(source.contains("#include"), "program \(program) is expanded")
        }
        let backdrop: String = PhotonOrchardShaders.programSource(classIndex: OrchardProgram.backdrop.rawValue).fragment
        XCTAssertTrue(backdrop.contains("vc_radialBackdropQ("), "the backdrop program reads q by vc_radialBackdropQ")
        let own: String = PhotonOrchardShaders.fragmentBody + PhotonOrchardShaders.backdropDeclarations
        let definition: String = "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\\("
        XCTAssertNil(own.range(of: definition, options: .regularExpression), "the game defines no shared function")
        let unknown: String = PhotonOrchardShaders.programSource(classIndex: OrchardProgram.allCases.count).fragment
        XCTAssertTrue(unknown.contains("#error") && unknown.contains("Photon Orchard"), "an unknown class: \(unknown)")
        var names: Set<String> = []
        let all: [ParityCase] = Self.surfaceCases() + Self.zeroCases() + Self.backdropCases()
        for parityCase in all { names.insert(parityCase.name) }
        XCTAssertEqual(names.count, all.count, "every grid has its own name")
        XCTAssertEqual(Self.zeroCases().count, Self.surfaceClasses().count, "one zero-vector grid per surface class")
        XCTAssertEqual(Self.surfaceClasses().count, 14, "fourteen surface classes")
        XCTAssertEqual(Self.backdropCases().count, 5, "one backdrop grid per palette")
    }

    func testSurfaceGridsMatchTheTwin() throws {
        let list: [ParityCase] = Self.surfaceCases()
        let result: (grids: Int, classes: Set<Int>) = try Self.compareSurfaceGrids(list, label: "surface grids")
        XCTAssertEqual(result.grids, list.count, "\(result.grids) surface grids compared, not \(list.count)")
        XCTAssertEqual(result.classes, Self.surfaceClasses(), "every surface class has a grid")
    }

    func testZeroVectorCellsMatchTheTwin() throws {
        let list: [ParityCase] = Self.zeroCases()
        let result: (grids: Int, classes: Set<Int>) = try Self.compareSurfaceGrids(list, label: "zero-vector grids")
        XCTAssertEqual(result.grids, list.count, "\(result.grids) zero-vector grids compared, not \(list.count)")
        XCTAssertEqual(result.classes, Self.surfaceClasses(), "every surface class has a zero-vector grid")
    }

    func testBackdropMatchesTheTwin() throws {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: Self.tier)
        let list: [ParityCase] = Self.backdropCases()
        let source: String = PhotonOrchardShaders.programSource(classIndex: OrchardProgram.backdrop.rawValue).fragment
        let halfDiagonal: Double = Self.backdropHalfDiagonal
        var grids: Int = 0
        let leaked: Int = try ParityRun.draw(list, side: Self.grid, scene: { (parityCase: ParityCase) -> ParityScene in
            ParityScene(fragment: source, name: "po-parity-\(parityCase.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            PhotonOrchardShaders.setBackdrop(program, look: look, palette: parityCase.palette,
                                                             centre: SIMD2<Float>(0, 0),
                                                             halfDiagonal: Float(halfDiagonal))
                        })
        }, inspect: { (parityCase: ParityCase, frame: ParityFrame) -> Void in
            let name: String = parityCase.name
            if !frame.issues.isEmpty { XCTFail(ParityGrid.issuesProblem(name: name, issues: frame.issues)) }
            guard frame.width > 0, frame.height > 0, frame.pixels.count == frame.width * frame.height * 4 else {
                XCTFail(ParityGrid.coverageProblem(name: name, width: frame.width, height: frame.height,
                                                   bytes: frame.pixels.count))
                return
            }
            var worst: Int = 0
            for y in 0..<frame.height {
                for x in 0..<frame.width {
                    let fx: Double = Double(x) + 0.5
                    let fy: Double = Double(y) + 0.5
                    let q: Double = (fx * fx + fy * fy).squareRoot() / halfDiagonal
                    let colour: SIMD3<Double> = Self.encoded(
                        OrchardShading.backdrop(q: q, palette: parityCase.palette, look: look))
                    let i: Int = (y * frame.width + x) * 4
                    for c in 0..<3 {
                        worst = max(worst, abs(Int(frame.pixels[i + c]) - ParityGrid.byte(colour[c])))
                    }
                }
            }
            print(ParityGrid.probeLine("look-parity \(name)", worst: worst))
            if worst > Self.toleranceBytes { XCTFail(ParityGrid.toleranceProblem(name: name, worst: worst)) }
            grids += 1
        })
        XCTAssertEqual(leaked, 0, "backdrop grids: \(leaked) leaked GPU objects")
        XCTAssertEqual(grids, list.count, "\(grids) backdrop grids compared, not \(list.count)")
    }

    func testUniformVectorsStayWithinTheBudget() throws {
        let scene: OrchardUniformCountScene = OrchardUniformCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.grid, height: Self.grid, time: 0)
        XCTAssertTrue(scene.failures.isEmpty, "program builds: \(scene.failures)")
        XCTAssertEqual(OrchardProgram.allCases.count, Self.modelVectors.count, "nine programs")
        for program in OrchardProgram.allCases {
            guard let count = scene.vectors[program.rawValue] else {
                XCTFail("program \(program) was not built")
                continue
            }
            print("PROBE uniform-vectors \(program) \(count)")
            let names: [String] = scene.names[program.rawValue] ?? []
            XCTAssertLessThanOrEqual(count, Self.uniformBudget, "program \(program): \(count) vectors in \(names)")
            XCTAssertLessThanOrEqual(count, Self.modelVectors[program.rawValue],
                                     "program \(program): \(count) vectors, more than declared, in \(names)")
        }
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "uniform count: leaked GPU objects")
    }

    func testLookDigestIsPrinted() {
        let digest: String = OrchardLookTable.standard.digest
        print("PROBE po-look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        XCTAssertTrue(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        XCTAssertEqual(OrchardLookTable.standard.digest, digest, "the digest is stable across reads")
        if Self.hostPin != "RECORD" {
            XCTAssertEqual(digest, Self.hostPin, "the look digest equals the host pin")
        }
    }

    // MARK: - T-R03G1705-024 composite

    /// The eight encoded backgrounds of the composite, bottom band first, from the twin at an upward normal and the
    /// authored view.
    static func backgrounds(look: OrchardLook, variety: OrchardVariety) -> [(name: String, colour: SIMD3<Double>)] {
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let view: SIMD3<Double> = SIMD3<Double>(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6))
        func surface(_ partClass: OrchardPartClass, hue: Int) -> SIMD3<Double> {
            let beam: OrchardBeamKnots? = partClass == .beam ? beamKnots(arrives: true) : nil
            return encoded(OrchardShading.colour(partClass, normal: up, toViewer: view, look: look, variety: variety,
                                                 hue: hue, height: 0, beam: beam, s: 0.5, beat: 0))
        }
        return [
            (name: "black", colour: .zero),
            (name: "ground", colour: surface(.ground, hue: 0)),
            (name: "leaf", colour: surface(.foliage, hue: 0)),
            (name: "backdrop", colour: encoded(OrchardShading.backdrop(q: 0, palette: .prism, look: look))),
            (name: "warn", colour: surface(.warn, hue: 0)),
            (name: "beam", colour: surface(.beam, hue: 0)),
            (name: "crystal", colour: surface(.crystalRipe, hue: 5)),
            (name: "white", colour: SIMD3<Double>(1, 1, 1)),
        ]
    }

    /// An encoded colour rounded to the bytes the target stores.
    static func stored(_ colour: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(Double(ParityGrid.byte(colour.x)), Double(ParityGrid.byte(colour.y)),
                      Double(ParityGrid.byte(colour.z))) / 255
    }

    func testCompositeMatchesTheTwin() throws {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: Self.tier)
        let variety: OrchardVariety = .neutral
        let backs: [(name: String, colour: SIMD3<Double>)] = Self.backgrounds(look: look, variety: variety)
        XCTAssertEqual(backs.count * Self.hueBand, Self.grid, "the bands fill the grid")
        var bands: [SIMD3<Double>] = []
        for back in backs { bands.append(back.colour) }
        // One 8-bit step in every channel, the rounding slack of the brightness comparison.
        let slack: Double = 1.0 / 255
        var worstOfAll: Int = 0
        for partClass in [OrchardPartClass.prismLit, .prismDark] {
            let alpha: Double = OrchardShading.opacity(partClass, look: look)
            XCTAssertEqual(alpha, look.prismAlpha, "\(partClass) is translucent")
            for layers in 1...2 {
                let name: String = "\(partClass) ×\(layers)"
                let scene: OrchardCompositeScene = OrchardCompositeScene(partClass: partClass, layers: layers,
                                                                         bands: bands, look: look, variety: variety)
                let host: RenderHost = try RenderHost(scene: scene)
                let image: StillImage = try host.renderOffscreen(width: Self.grid, height: Self.grid, time: 0)
                XCTAssertNil(scene.failure, "\(name): \(scene.failure ?? "")")
                XCTAssertNil(host.lastError, "\(name): \(String(describing: host.lastError))")
                XCTAssertEqual(host.destroyCountingLeaks(), 0, "\(name): leaked GPU objects")
                guard image.rgba.count == Self.grid * Self.grid * 4 else {
                    XCTFail("\(name): \(image.width) × \(image.height)")
                    continue
                }
                var worst: Int = 0
                var brighter: Int = 0
                for cy in 0..<Self.grid {
                    let behind: SIMD3<Double> = Self.stored(bands[cy / Self.hueBand])
                    for cx in 0..<Self.grid {
                        let body: SIMD3<Double> = Self.encoded(OrchardShading.colour(
                            partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy), look: look,
                            variety: variety, hue: 0, height: Self.cellFraction(cx, cy), beam: nil, s: 0, beat: 0))
                        var expected: SIMD3<Double> = behind
                        for _ in 0..<layers { expected = Self.stored(body * alpha + expected * (1 - alpha)) }
                        // Stills are stored top row first; cell row 0 is the bottom row.
                        let i: Int = ((Self.grid - 1 - cy) * Self.grid + cx) * 4
                        var drawn: SIMD3<Double> = .zero
                        for c in 0..<3 {
                            worst = max(worst, abs(Int(image.rgba[i + c]) - ParityGrid.byte(expected[c])))
                            drawn[c] = max(Double(image.rgba[i + c]) / 255 - slack, 0)
                        }
                        let limit: Double = max(PerceptualColor.relativeLuminance(sRGB: body),
                                                PerceptualColor.relativeLuminance(sRGB: behind))
                        if PerceptualColor.relativeLuminance(sRGB: drawn) > limit { brighter += 1 }
                    }
                }
                worstOfAll = max(worstOfAll, worst)
                XCTAssertLessThanOrEqual(worst, Self.toleranceBytes, "\(name): max error \(worst)/255")
                XCTAssertEqual(brighter, 0, "\(name): \(brighter) pixels brighter than body and background")
            }
        }
        print("PROBE glass-composite \(worstOfAll)")
    }
}
#endif
