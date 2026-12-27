// WavefrontWeaverLookParityTests — feature R03-G18-05 T-R03G1805-008, T-R03G1805-012 (agent D) (US1, US2;
// FR-R03G1805-003, FR-R03G1805-008; SC-R03G1805-001, SC-R03G1805-007; contracts/look.md, contracts/shaders.md). The
// GLSL of `WavefrontWeaverShaders` equals its CPU twin `WeaveShading` within 2/255 per channel, alpha included. Every
// grid is drawn through the shared `ParityRun.draw` and its host destroyed with 0 leaked GPU objects.
//   - classGridsMatchTheTwin: the 15 surface classes at the tier-0 look, 64 × 64 cells. Cell (x, y): the shared
//     `ParityGrid.normal(x)` and `toViewer(y)`; block (x ÷ 8, y ÷ 8) is one of the 64 cells of a 4 × 4 × 4 lattice
//     whose field runs from −1 to 1; the radius code is (x + y) mod 6; the oscillator's angle runs from −π to π; the
//     four hue steps are spread over the ball, block, oscillator and shell grids; beat 75. A second draw of each grid
//     writes the alpha as grey (`PROBE look-parity <case>-alpha <worst>`), because the shared inspection reads RGB.
//   - The parity fragment is the class's own program source, unchanged but for its interface: the `in` varyings and
//     the `out` colour become plain globals and `main` is renamed, then a parity `main` sets the varyings of the cell,
//     calls the renamed main and writes its result. So the class decoding, the cell lookup, the fit, the encoding and
//     the premultiplication are compared too, and no GLSL function name but `ww_cell` is assumed.
//   - zeroVectorCellsMatchTheTwin: the same 15 grids with a zero normal in the left half, a zero view in the lower
//     half and the oscillator's fragment at its source's centre (θ = 0).
//   - backdropsMatchTheTwin: the 5 palettes; the twin's linear colour, fitted and encoded.
//   - everyCellIndexReadsItsValue: 4,096 points of a 4 × 4 × 4 lattice, walls and boundaries included, looked up by
//     the GLSL `ww_cell` and compared with `WeaveShading.cell(at:size:)`; the arrays `u_field` and `u_marks` hold 64
//     different values written by the test (analyze A29).
//   - uniformValuesFollowLookVarietyAndState, frameWritersMatchTheTwin (T-R03G1805-044): the uniform writers of real
//     frames. Every value function of `WavefrontWeaverShaders` equals the vector written out here, and `setPart` binds
//     the grids of two real states whose fragments reach all 15 classes. Their look has 17 different numbers, so two
//     swapped fields show. The backdrop grids are bound by `setBackdrop`.
//   - shellCompositeMatchesTheBlend: one shell quad over the backdrop and two in draw order equal src + dst · (1 − α).
//   - uniformVectorsStayWithinTheBudget, lookDigestIsPrinted.
// Runs only on the iOS simulators. Deterministic: no clock, no random source. Explicit types, plain loops.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import WavefrontWeaverCore
import WavefrontWeaverScene
import XCTest
@testable import WavefrontWeaverExperience

/// Compiles every program once on the host's context and keeps its uniform vector count; draws nothing.
@MainActor
final class WeaveUniformCountScene: RenderScene {
    /// The uniform vectors per program class, filled at setup.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per program class (for the failure text).
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per program.
    private(set) var failures: [String] = []
    /// The programs built at setup.
    private var programs: [ShaderProgram] = []

    /// The uniform vectors of `program`: per active uniform but `u_mvp`, its array size times its matrix columns.
    static func count(_ program: ShaderProgram) -> Int {
        var total: Int = 0
        for (name, uniform) in program.uniforms where !name.hasPrefix(LitProgramUniforms.mvpUniform) {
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

    /// Builds each program of `WeaveProgram`.
    func setup(_ context: RenderContext) throws {
        for program in WeaveProgram.allCases {
            let source: LitProgramSource = WavefrontWeaverShaders.programSource(classIndex: program.rawValue)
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

/// One flat shell layer of the composite scene: a quad in clip space with one field value and one source.
struct WeaveCompositeLayer: Sendable {
    /// The part key.
    let key: String
    /// The source index (its hue).
    let source: Int
    /// The interference value of the layer's cell.
    let value: Double
    /// The radius code.
    let code: Int
    /// Half the quad's edge in clip units.
    let half: Double
    /// The clip depth, below 0 (the backdrop quad is at 0).
    let depth: Double
}

/// Draws the backdrop and flat shell layers through `LitPartDrawing` with the game's own programs and class order.
@MainActor
final class WeaveCompositeScene: RenderScene {
    /// The key of the backdrop quad.
    nonisolated static let backdropKey: String = "backdrop"
    /// The shared part drawing with the game's program table.
    let drawing: LitPartDrawing<String> = LitPartDrawing<String>(
        label: "ww-composite", programs: { WavefrontWeaverShaders.programSource(classIndex: $0) })
    /// The layers by key.
    private var layers: [String: WeaveCompositeLayer] = [:]
    /// The text of the last thrown draw.
    private(set) var failure: String?
    private let look: WeaveLook
    private let variety: WeaveVariety
    private let palette: WeavePalette

    /// A scene of `list` in draw order over the palette's backdrop.
    init(_ list: [WeaveCompositeLayer], look: WeaveLook, variety: WeaveVariety, palette: WeavePalette) {
        self.look = look
        self.variety = variety
        self.palette = palette
        var parts: [LitPart<String>] = []
        parts.append(LitPart<String>(key: Self.backdropKey, mesh: Self.quad(half: 1, depth: 0, code: 0),
                                     programClass: WeaveProgram.backdrop.rawValue))
        for layer in list {
            layers[layer.key] = layer
            parts.append(LitPart<String>(key: layer.key,
                                         mesh: Self.quad(half: layer.half, depth: layer.depth, code: layer.code),
                                         programClass: WeaveProgram.shells.rawValue))
        }
        drawing.translucentClasses = WeaveProgram.translucent
        drawing.update(parts)
    }

    /// A counter-clockwise square facing +z with the radius code in its u coordinate.
    static func quad(half: Double, depth: Double, code: Int) -> Mesh {
        var mesh: Mesh = Mesh.plane()
        var positions: [Vec3] = []
        var uvs: [Vec2] = []
        for p in mesh.positions {
            positions.append(Vec3(p.x * 2 * half, p.y * 2 * half, depth))
            uvs.append(Vec2(Double(code) / Double(WeavePartCodes.scale), 0))
        }
        mesh.positions = positions
        mesh.uvs = uvs
        return mesh
    }

    func setup(_ context: RenderContext) throws { drawing.markNeedsSync() }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        do {
            try drawing.draw(context: context, order: WeaveProgram.drawOrder) {
                (key: String, _: Int, program: ShaderProgram) in
                guard let layer = self.layers[key] else {
                    WavefrontWeaverLookParityTests.bindBackdrop(program, look: self.look, palette: self.palette,
                                                               centre: SIMD2<Float>(0, 0))
                    return
                }
                LitProgramUniforms.setCamera(program, mvp: Mat4.identity.floats,
                                             eye: WavefrontWeaverLookParityTests.compositeEye)
                let field: [Float] = [Float](repeating: Float(layer.value), count: 64)
                WavefrontWeaverLookParityTests.bindShell(program, look: self.look, variety: self.variety,
                                                         source: layer.source, beat: 0,
                                                         lattice: SIMD4<Float>(1, 1, 1, 1), field: field)
            }
        } catch {
            failure = "\(error)"
            drawing.release()
        }
    }

    func teardown(_ context: RenderContext) { drawing.release() }
}

@MainActor
final class WavefrontWeaverLookParityTests: XCTestCase {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The largest uniform vector count of a program (contracts/shaders.md).
    static let uniformBudget: Int = 32
    /// The model's uniform vector counts in program order (printed beside the measured ones, not asserted: a compiler
    /// may drop an unused uniform).
    static let modelVectors: [Int] = [8, 25, 12, 28, 26, 5]
    /// The beat of the class grids: the gains differ from 1 there.
    static let gridBeat: Int = 75
    /// The phase of the grids' source.
    static let gridPhase: Int = 4
    /// The world centre of the grids' source.
    static let gridCentre: SIMD3<Double> = SIMD3<Double>(0.5, 0.7, -0.5)
    /// The distance of the oscillator grid's fragments from the source's centre.
    static let ringRadius: Double = 0.4
    /// The steps of the oscillator's angle and of the radius code over a grid's diagonal.
    static let angleSteps: Int = 127
    /// The backdrop's half diagonal in pixels, so q passes 1 inside the frame.
    static let backdropHalfDiagonal: Double = 96
    /// The backdrop grids' centre in pixels: off the origin and off the diagonal.
    static let backdropCentre: SIMD2<Float> = SIMD2<Float>(-8, -4)
    /// The eye of the composite scene.
    static let compositeEye: SIMD3<Float> = SIMD3<Float>(0.5, 0.25, 4)
    /// The renamed main of a program under test.
    static let innerMain: String = "ww_testedMain"
    /// The varyings of the shared vertex stage and their types.
    static let varyings: [(type: String, name: String)] = [
        ("vec3", "v_normal"), ("vec3", "v_toViewer"), ("vec2", "v_uv"), ("vec3", "v_world"),
    ]

    /// One class grid.
    struct ParityCase: Sendable {
        let partClass: WeavePartClass
        /// The source index of the hue (ball 0, block 1, oscillator 2, shell 3: all four hue steps).
        var source: Int = 0
        /// Whether the zero-vector halves replace the normal and the view.
        var zero: Bool = false
        /// Whether the alpha is written as grey in place of the colour.
        var alpha: Bool = false

        var name: String { "\(zero ? "zero-" : "")\(partClass)\(alpha ? "-alpha" : "")" }
    }

    /// The program of `partClass` (contracts/shaders.md §Programs).
    static func program(of partClass: WeavePartClass) -> WeaveProgram {
        switch partClass {
        case .bed, .rock: return .ground
        case .ringLit, .ringBlaze, .ringDark, .frameQuiet, .frameBurning: return .marks
        case .bodyBall, .bodyBlock, .oscillator, .handTurn, .handLocked: return .source
        case .shell: return .shells
        case .nodeBead, .nodeFault: return .nodes
        case .backdrop: return .backdrop
        }
    }

    /// The 15 class grids, each followed by its alpha grid.
    static func classCases(zero: Bool) -> [ParityCase] {
        var out: [ParityCase] = []
        for partClass in WeavePartClass.allCases where partClass != .backdrop {
            var source: Int = 0
            if partClass == .bodyBlock { source = 1 }
            if partClass == .oscillator { source = 2 }
            if partClass == .shell { source = 3 }
            out.append(ParityCase(partClass: partClass, source: source, zero: zero))
            out.append(ParityCase(partClass: partClass, source: source, zero: zero, alpha: true))
        }
        return out
    }

    /// The tier-0 look.
    static func look() throws -> WeaveLook { try WeaveLookTable.standard.look(tier: 0) }

    /// The variety of the grids: every value off 1.
    static func variety() throws -> WeaveVariety {
        try WeaveVariety(nodeGlow: 1.1, shellOpacity: 0.9, wavePace: 1.05)
    }

    // MARK: - Cells

    /// The lattice index of grid cell (`cx`, `cy`): 8 × 8 blocks of 8 × 8 cells.
    static func latticeIndex(_ cx: Int, _ cy: Int) -> Int { cx / 8 + 8 * (cy / 8) }

    /// The field value of lattice cell `index`: −1 … 1 over the 64 cells.
    static func fieldValue(_ index: Int) -> Double { -1 + 2 * Double(index) / 63 }

    /// The oscillator's angle of cell (`cx`, `cy`), inside −π … π.
    static func angle(_ cx: Int, _ cy: Int) -> Double {
        -Double.pi + 2 * Double.pi * (Double(cx + cy) + 0.5) / Double(angleSteps)
    }

    /// The radius code of cell (`cx`, `cy`), 0 … 5.
    static func radiusCode(_ cx: Int, _ cy: Int) -> Int { (cx + cy) % WeavePartCodes.maxRadii }

    /// The twin's premultiplied output (rgb, alpha) of cell (`cx`, `cy`).
    static func twin(_ item: ParityCase, cx: Int, cy: Int, look: WeaveLook, variety: WeaveVariety) -> SIMD4<Double> {
        var normal: SIMD3<Double> = ParityGrid.normal(cx)
        var toViewer: SIMD3<Double> = ParityGrid.toViewer(cy)
        if item.zero && cx < grid / 2 { normal = .zero }
        if item.zero && cy < grid / 2 { toViewer = .zero }
        let v: Double = item.partClass == .shell ? fieldValue(latticeIndex(cx, cy)) : 0
        var gain: Double = 1
        if item.partClass == .shell {
            gain = WeaveShading.pulseGain(code: radiusCode(cx, cy), count: WeavePartCodes.maxRadii, look: look,
                                          variety: variety, beat: gridBeat)
        } else if item.partClass == .oscillator {
            gain = WeaveShading.chaseGain(theta: item.zero ? 0 : angle(cx, cy), phase: gridPhase, look: look,
                                          beat: gridBeat)
        } else if item.partClass == .nodeBead {
            gain = WeaveShading.beadGain(look: look, beat: gridBeat)
        }
        let linear: SIMD3<Double> = WeaveShading.colour(item.partClass, normal: normal, toViewer: toViewer, look: look,
                                                        variety: variety, source: item.source, v: v, gain: gain)
        let alpha: Double = WeaveShading.opacity(item.partClass, v: v, look: look, variety: variety)
        let encoded: SIMD3<Double> = LitShading.encode(LitShading.fitted(linear)) * alpha
        return SIMD4<Double>(encoded.x, encoded.y, encoded.z, alpha)
    }

    // MARK: - Fragments

    /// `source` with its interface made plain: every top-level `in` varying and `out` colour is a global, every `main`
    /// is `innerMain`; a varying the source does not declare is added. Returns the text and the colour's name.
    static func openedSource(_ source: String) -> (text: String, colour: String?) {
        var lines: [String] = []
        var declared: Set<String> = []
        var colour: String?
        for line in source.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            let plain: Bool = trimmed.hasSuffix(";") && !trimmed.contains("(") && !trimmed.contains(")")
            let isIn: Bool = plain && trimmed.hasPrefix("in ")
            let isOut: Bool = plain && trimmed.hasPrefix("out ")
            guard isIn || isOut else {
                lines.append(String(line))
                continue
            }
            let words: [Substring] = trimmed.dropLast().split(separator: " ")
            let name: String = words.last.map { String($0) } ?? ""
            if isIn { declared.insert(name) } else { colour = name }
            lines.append(String(trimmed.dropFirst(isIn ? 3 : 4)))
        }
        for varying in varyings where !declared.contains(varying.name) {
            lines.append("\(varying.type) \(varying.name);")
        }
        let text: String = lines.joined(separator: "\n").replacingOccurrences(of: "void main(",
                                                                              with: "void \(innerMain)(")
        return (text, colour)
    }

    /// The shared cell preamble with an output name no program uses.
    static func preamble() -> String {
        ParityGrid.glslCellPreamble(grid: grid).replacingOccurrences(of: "out vec4 color;",
                                                                     with: "out vec4 ww_parityColour;")
            .replacingOccurrences(of: "void main() {", with: "void main() {\n    ww_parityColour = vec4(0.0);")
    }

    /// The piece code of a source class: body 0, oscillator 1, hand 2.
    static func pieceCode(_ partClass: WeavePartClass) -> Int {
        switch partClass {
        case .oscillator: return 1
        case .handTurn, .handLocked: return 2
        default: return 0
        }
    }

    /// The parity fragment of `item` (see the file header).
    static func fragment(_ item: ParityCase) -> String {
        let program: WeaveProgram = Self.program(of: item.partClass)
        let source: String = WavefrontWeaverShaders.programSource(classIndex: program.rawValue).fragment
        let opened: (text: String, colour: String?) = openedSource(source)
        guard let colour = opened.colour else {
            XCTFail("\(item.name): program \(program) declares no out colour")
            return source
        }
        let half: String = GLSLLiteral.float(Double(grid / 2))
        let scale: String = GLSLLiteral.float(Double(WeavePartCodes.scale))
        var text: String = opened.text + "\n" + preamble()
        text += "    float ix = floor(cell.x / 8.0);\n"
        text += "    float iy = floor(cell.y / 8.0);\n"
        text += "    float index = ix + 8.0 * iy;\n"
        text += "    vec3 at = vec3(mod(index, 4.0), floor(mod(index, 16.0) / 4.0), floor(index / 16.0));\n"
        text += "    v_world = vec3(at.x - 1.5, 0.70 + at.z, 1.5 - at.y);\n"
        if item.partClass == .oscillator {
            let centre: String = GLSLLiteral.vec3(gridCentre)
            let radius: String = item.zero ? "0.0" : GLSLLiteral.float(ringRadius)
            let pi: String = GLSLLiteral.float(Double.pi)
            let steps: String = GLSLLiteral.float(Double(angleSteps))
            text += "    float turn = -\(pi) + 2.0 * \(pi) * (cell.x + cell.y + 0.5) / \(steps);\n"
            text += "    v_world = \(centre) + \(radius) * vec3(sin(turn), 0.0, -cos(turn));\n"
        }
        if item.partClass == .shell {
            let radii: String = GLSLLiteral.float(Double(WeavePartCodes.maxRadii))
            text += "    v_uv = vec2(mod(cell.x + cell.y, \(radii)) / \(scale), 0.0);\n"
        } else {
            let code: String = GLSLLiteral.float(Double(pieceCode(item.partClass)))
            text += "    v_uv = vec2(\(code) / \(scale), 0.0);\n"
        }
        if item.zero {
            text += "    n = cell.x < \(half) ? vec3(0.0) : n;\n"
            text += "    v = cell.y < \(half) ? vec3(0.0) : v;\n"
        }
        text += "    v_normal = n;\n    v_toViewer = v;\n    \(innerMain)();\n"
        let output: String = item.alpha ? "vec4(vec3(\(colour).a), 1.0)" : "vec4(\(colour).rgb, 1.0)"
        text += "    ww_parityColour = clamp(\(output), 0.0, 1.0);\n}\n"
        return text
    }

    // MARK: - Binding (uniform names and layouts of contracts/shaders.md §Uniforms)

    /// The four Doubles as one rounded vector.
    static func vector(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(x), Float(y), Float(z), Float(w))
    }

    /// The shells program's uniforms for one source and an array of 64 field values.
    static func bindShell(_ program: ShaderProgram, look: WeaveLook, variety: WeaveVariety, source: Int, beat: Int,
                          lattice: SIMD4<Float>, field: [Float]) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent("u_wheel", HueWheel.z12.uniforms)
        program.setIfPresent("u_lattice", lattice)
        program.setIfPresent("u_field", vec4Floats: field)
        program.setIfPresent("u_shell", vector(Double(WeaveShading.hueSteps[source]), Double(WeavePartCodes.maxRadii),
                                               Double(beat), Double(look.beatPeriod)))
        program.setIfPresent("u_shellLook", vector(look.crestOpacity(variety: variety), look.alphaFloor,
                                                   look.shellHueShare, look.shellGlow))
        program.setIfPresent("u_shellWave", vector(look.shellRim, look.pulseAmplitude,
                                                   look.pulseLength(variety: variety), 0))
    }

    /// The backdrop's uniforms with `backdropHalfDiagonal` around the pixel `centre`, by the frame's own writer.
    static func bindBackdrop(_ program: ShaderProgram, look: WeaveLook, palette: WeavePalette, centre: SIMD2<Float>) {
        WavefrontWeaverShaders.setBackdrop(program, look: look, palette: palette, centre: centre,
                                           halfDiagonal: Float(backdropHalfDiagonal))
    }

    /// The mark code that selects `partClass` in the marks and nodes programs.
    static func markCode(_ partClass: WeavePartClass) -> Float {
        switch partClass {
        case .ringLit, .ringBlaze, .nodeBead: return 1
        case .ringDark: return 2
        case .frameQuiet: return 3
        case .frameBurning, .nodeFault: return 4
        default: return 0
        }
    }

    /// The uniforms of one class grid.
    static func bind(_ program: ShaderProgram, item: ParityCase, look: WeaveLook, variety: WeaveVariety) {
        let lattice: SIMD4<Float> = SIMD4<Float>(4, 4, 4, 1)
        let beat: Double = Double(gridBeat)
        let period: Double = Double(look.beatPeriod)
        let marks: [Float] = [Float](repeating: markCode(item.partClass), count: 64)
        LitProgramUniforms.setLight(program, look.light)
        switch Self.program(of: item.partClass) {
        case .ground:
            program.setIfPresent("u_class", item.partClass == .rock ? Float(1) : Float(0))
        case .marks:
            program.setIfPresent("u_lattice", lattice)
            program.setIfPresent("u_marks", vec4Floats: marks)
            program.setIfPresent("u_markLook", vector(look.ringCore, look.ringDim, look.warnTint,
                                                      item.partClass == .ringBlaze ? 1 : 0))
        case .source:
            program.setIfPresent("u_wheel", HueWheel.z12.uniforms)
            program.setIfPresent("u_source", vector(Double(WeaveShading.hueSteps[item.source]), Double(gridPhase),
                                                    item.partClass == .bodyBlock ? 1 : 0,
                                                    item.partClass == .handLocked ? 1 : 0))
            program.setIfPresent("u_centre", vector(gridCentre.x, gridCentre.y, gridCentre.z, 3))
            program.setIfPresent("u_sourceLook", vector(look.oscCore, look.handCore, look.bodyTint,
                                                        look.chaseAmplitude))
            program.setIfPresent("u_beat", vector(beat, period, look.shellRim, 0))
        case .shells:
            var field: [Float] = []
            for index in 0..<64 { field.append(Float(fieldValue(index))) }
            bindShell(program, look: look, variety: variety, source: item.source, beat: gridBeat, lattice: lattice,
                      field: field)
        case .nodes:
            program.setIfPresent("u_lattice", lattice)
            program.setIfPresent("u_marks", vec4Floats: marks)
            program.setIfPresent("u_nodeLook", vector(look.nodeLevel(variety: variety), look.ringDim, look.warnTint, 0))
            program.setIfPresent("u_beat", vector(beat, period, 0, look.rhythmAmplitude))
        case .backdrop:
            break
        }
    }

    /// Draws and compares `list`; returns the grids compared.
    static func compare(_ list: [ParityCase], label: String) throws -> Int {
        let look: WeaveLook = try Self.look()
        let variety: WeaveVariety = try Self.variety()
        var grids: Int = 0
        let leaked: Int = try ParityRun.draw(list, side: grid, scene: { (item: ParityCase) -> ParityScene in
            ParityScene(fragment: fragment(item), name: "ww-parity-\(item.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            bind(program, item: item, look: look, variety: variety)
                        })
        }, inspect: { (item: ParityCase, frame: ParityFrame) -> Void in
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
                let value: SIMD4<Double> = twin(item, cx: cx, cy: cy, look: look, variety: variety)
                if item.alpha { return SIMD3<Double>(repeating: value.w) }
                return SIMD3<Double>(value.x, value.y, value.z)
            }
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid, expected: table,
                tolerance: toleranceBytes, name: item.name, probe: "look-parity \(item.name)", issues: frame.issues)
            for problem in result.problems { XCTFail(problem) }
            if result.worst != nil { grids += 1 }
        })
        XCTAssertEqual(leaked, 0, "\(label): \(leaked) leaked GPU objects")
        return grids
    }

    // MARK: - T-R03G1805-008

    func testClassGridsMatchTheTwin() throws {
        let list: [ParityCase] = Self.classCases(zero: false)
        XCTAssertEqual(list.count, 30, "15 classes, colour and alpha")
        XCTAssertEqual(try Self.compare(list, label: "class grids"), list.count, "every grid is compared")
    }

    func testZeroVectorCellsMatchTheTwin() throws {
        let list: [ParityCase] = Self.classCases(zero: true)
        XCTAssertEqual(try Self.compare(list, label: "zero grids"), list.count, "every zero-vector grid is compared")
    }

    func testBackdropsMatchTheTwin() throws {
        let look: WeaveLook = try Self.look()
        let list: [WeavePalette] = WeavePalette.allCases
        let source: String = WavefrontWeaverShaders.programSource(classIndex: WeaveProgram.backdrop.rawValue).fragment
        var grids: Int = 0
        let leaked: Int = try ParityRun.draw(list, side: Self.grid, scene: { (palette: WeavePalette) -> ParityScene in
            ParityScene(fragment: source, name: "ww-parity-backdrop-\(palette.rawValue).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            Self.bindBackdrop(program, look: look, palette: palette, centre: Self.backdropCentre)
                        })
        }, inspect: { (palette: WeavePalette, frame: ParityFrame) -> Void in
            let name: String = "backdrop-\(palette.rawValue)"
            if !frame.issues.isEmpty { XCTFail(ParityGrid.issuesProblem(name: name, issues: frame.issues)) }
            guard ParityGrid.covers(pixels: frame.pixels, width: frame.width, height: frame.height,
                                    grid: Self.grid) else {
                XCTFail(ParityGrid.coverageProblem(name: name, width: frame.width, height: frame.height,
                                                   bytes: frame.pixels.count))
                return
            }
            var worst: Int = 0
            for y in 0..<frame.height {
                for x in 0..<frame.width {
                    let fx: Double = Double(x) + 0.5 - Double(Self.backdropCentre.x)
                    let fy: Double = Double(y) + 0.5 - Double(Self.backdropCentre.y)
                    let q: Double = (fx * fx + fy * fy).squareRoot() / Self.backdropHalfDiagonal
                    let linear: SIMD3<Double> = WeaveShading.backdrop(q: q, palette: palette, look: look)
                    let colour: SIMD3<Double> = LitShading.encode(LitShading.fitted(linear))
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
        XCTAssertEqual(leaked, 0, "backdrops: \(leaked) leaked GPU objects")
        XCTAssertEqual(grids, 5, "every palette is compared")
    }

    func testUniformVectorsStayWithinTheBudget() throws {
        let scene: WeaveUniformCountScene = WeaveUniformCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.grid, height: Self.grid, time: 0)
        XCTAssertTrue(scene.failures.isEmpty, "program builds: \(scene.failures)")
        for program in WeaveProgram.allCases {
            guard let count = scene.vectors[program.rawValue] else {
                XCTFail("program \(program) was not built")
                continue
            }
            print("PROBE uniform-vectors \(program) \(count)")
            print("PROBE uniform-vectors-model \(program) \(Self.modelVectors[program.rawValue])")
            XCTAssertLessThanOrEqual(count, Self.uniformBudget,
                                     "program \(program): \(count) vectors in \(scene.names[program.rawValue] ?? [])")
        }
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "uniform count: leaked GPU objects")
    }

    func testLookDigestIsPrinted() {
        let digest: String = WeaveLookTable.standard.digest
        print("PROBE ww-look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        XCTAssertTrue(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
    }

    // MARK: - T-R03G1805-044 the uniform writers of real frames

    /// One real state with the uniforms a frame of it uses.
    struct RealScene {
        let name: String
        let size: GridPoint
        let snapshot: WavefrontSceneSnapshot
        let states: WeaveStateUniforms

        /// The drawn radius count of source `index` by the shell records.
        func radii(_ index: Int) -> Int {
            for record in snapshot.shells where record.source == index { return record.radii.count }
            return 0
        }
    }

    /// One grid bound by `setPart`.
    struct RealGrid {
        let scene: RealScene
        let kind: WavefrontPartKind
        var index: Int = 0
        var uncoded: Bool = false

        var name: String { "real-\(scene.name)-\(kind.rawValue)-\(index)\(uncoded ? "-uncoded" : "")" }
    }

    /// A look with 17 different numbers, none a standard value but the light, the backdrops and the glow.
    static func distinctLook() throws -> WeaveLook {
        let l: WeaveLook = try look()
        return try WeaveLook(tier: l.tier, light: l.light, shellAlpha: 0.31, alphaFloor: 0.37, shellHueShare: 0.29,
                             shellGlow: 0.17, shellRim: 0.41, nodeCore: 0.71, ringCore: 0.61, ringDim: 0.33,
                             oscCore: 0.19, handCore: 0.47, bodyTint: 0.53, warnTint: 0.83, pulseLength: 0.59,
                             pulseAmplitude: 0.23, chaseAmplitude: 0.27, rhythmAmplitude: 0.11, beatPeriod: 300,
                             backdrops: l.backdrops, glow: l.glow)
    }

    /// The start of ww-058 (4 × 4 × 1, not woven, a node on a burning cell) and the target of ww-085 (4 × 3 × 3,
    /// woven, three sources).
    static func realScenes() throws -> [RealScene] {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        let variety: WeaveVariety = try Self.variety()
        var out: [RealScene] = []
        for id in ["ww-058", "ww-085"] {
            let entry: WeaveCurriculumEntry = try WavefrontWeaverLitStillTests.entry(id, in: curriculum)
            let state: WeaveState = id == "ww-058" ? entry.level.startState : entry.target
            let snapshot: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(entry.level, state: state,
                                                                                            tier: 0)
            let states: WeaveStateUniforms = WeaveStateUniforms(snapshot: snapshot, level: entry.level,
                                                                palette: .twilight, variety: variety)
            out.append(RealScene(name: id, size: entry.level.latticeSize, snapshot: snapshot, states: states))
        }
        return out
    }

    /// The world centre of `cell` in a lattice of `size`: x right, the layers up from 0.70, y away from the viewer.
    static func worldCentre(_ cell: GridPoint, size: GridPoint) -> SIMD3<Double> {
        let x: Double = Double(cell.x) - Double(size.x - 1) / 2
        let z: Double = Double(size.y - 1) / 2 - Double(cell.y)
        return SIMD3<Double>(x, 0.70 + Double(cell.z), z)
    }

    func testUniformValuesFollowLookVarietyAndState() throws {
        typealias Shaders = WavefrontWeaverShaders
        let look: WeaveLook = try Self.distinctLook()
        let variety: WeaveVariety = try Self.variety()
        XCTAssertEqual(Shaders.markLook(look, woven: false), Self.vector(0.61, 0.33, 0.83, 0), "u_markLook")
        XCTAssertEqual(Shaders.markLook(look, woven: true), Self.vector(0.61, 0.33, 0.83, 1), "u_markLook, woven")
        XCTAssertEqual(Shaders.sourceLook(look), Self.vector(0.19, 0.47, 0.53, 0.27), "u_sourceLook")
        let crest: Double = look.shellAlpha * variety.shellOpacity
        XCTAssertEqual(Shaders.shellLook(look, variety: variety), Self.vector(crest, 0.37, 0.29, 0.17), "u_shellLook")
        let length: Double = look.pulseLength * variety.wavePace
        XCTAssertEqual(Shaders.shellWave(look, variety: variety), Self.vector(0.41, 0.23, length, 0), "u_shellWave")
        let bead: Double = look.nodeCore * variety.nodeGlow
        XCTAssertEqual(Shaders.nodeLook(look, variety: variety), Self.vector(bead, 0.33, 0.83, 0), "u_nodeLook")

        let beats: [(given: Int, drawn: Int)] = [(given: 0, drawn: 0), (given: 7, drawn: 7),
                                                 (given: look.beatPeriod + 7, drawn: 7)]
        let scenes: [RealScene] = try Self.realScenes()
        for beat in beats {
            XCTAssertEqual(Shaders.reducedBeat(beat.given, look: look), beat.drawn, "beat \(beat.given)")
            XCTAssertEqual(Shaders.beat(look, beat: beat.given), Self.vector(Double(beat.drawn), 300, 0.41, 0.11),
                           "u_beat at \(beat.given)")
            for scene in scenes {
                for record in scene.snapshot.sources {
                    let k: Int = record.source
                    let hue: Double = Double(WeaveShading.hueSteps[k])
                    let coded: SIMD4<Float> = Self.vector(hue, Double(scene.radii(k)), Double(beat.drawn), 300)
                    let plain: SIMD4<Float> = Self.vector(hue, 0, Double(beat.drawn), 300)
                    XCTAssertEqual(Shaders.shell(scene.states, index: k, uncoded: false, look: look, beat: beat.given),
                                   coded, "\(scene.name): u_shell \(k) at \(beat.given)")
                    XCTAssertEqual(Shaders.shell(scene.states, index: k, uncoded: true, look: look, beat: beat.given),
                                   plain, "\(scene.name): u_shell \(k) uncoded at \(beat.given)")
                }
            }
        }
        for scene in scenes {
            let count: Int = scene.snapshot.sources.count
            XCTAssertEqual(Shaders.lattice(scene.states), Self.vector(Double(scene.size.x), Double(scene.size.y),
                                                                      Double(scene.size.z), Double(count)),
                           "\(scene.name): u_lattice")
            var drawnRadii: Int = 0
            for record in scene.snapshot.sources {
                let k: Int = record.source
                drawnRadii += scene.radii(k)
                let want: SIMD4<Float> = Self.vector(Double(WeaveShading.hueSteps[k]), Double(record.phase),
                                                     record.anchored ? 1 : 0, record.locked ? 1 : 0)
                XCTAssertEqual(Shaders.source(scene.states, index: k), want, "\(scene.name): u_source \(k)")
                let at: SIMD3<Double> = Self.worldCentre(record.cell, size: scene.size)
                XCTAssertEqual(Shaders.centre(scene.states, index: k, uncoded: false),
                               Self.vector(at.x, at.y, at.z, 3), "\(scene.name): u_centre \(k)")
                XCTAssertEqual(Shaders.centre(scene.states, index: k, uncoded: true),
                               Self.vector(at.x, at.y, at.z, 0), "\(scene.name): u_centre \(k) uncoded")
            }
            XCTAssertGreaterThan(drawnRadii, 0, "\(scene.name): a shell is drawn")
            XCTAssertEqual(Shaders.source(scene.states, index: count), .zero, "\(scene.name): no such source")
        }
    }

    /// The lattice cell of grid cell (`cx`, `cy`): the 8 × 8 blocks run through the cells, x fastest, and repeat.
    static func realCell(_ cx: Int, _ cy: Int, size: GridPoint) -> (index: Int, cell: GridPoint) {
        let i: Int = latticeIndex(cx, cy) % (size.x * size.y * size.z)
        return (i, GridPoint(x: i % size.x, y: (i / size.x) % size.y, z: i / (size.x * size.y)))
    }

    /// The part code of grid cell (`cx`, `cy`): the pieces 0 … 2 of a source, the radii 0 … 5 of shells, else 0.
    static func realCode(_ kind: WavefrontPartKind, _ cx: Int, _ cy: Int) -> Int {
        switch kind {
        case .source: return (cx + cy) % 3
        case .shells: return radiusCode(cx, cy)
        case .ground, .rocks, .marks, .nodes: return 0
        }
    }

    /// The program of the grid's kind, unchanged but for its interface, fed with the cell, code and angle.
    static func realFragment(_ item: RealGrid) -> String {
        let program: WeaveProgram = WeaveProgram(kind: item.kind)
        let source: String = WavefrontWeaverShaders.programSource(classIndex: program.rawValue).fragment
        let opened: (text: String, colour: String?) = openedSource(source)
        guard let colour = opened.colour else {
            XCTFail("\(item.name): program \(program) declares no out colour")
            return source
        }
        let size: GridPoint = item.scene.size
        let half: String = GLSLLiteral.vec3(SIMD3<Double>(Double(size.x - 1) / 2, 0.70, Double(size.y - 1) / 2))
        var text: String = opened.text + "\n" + preamble()
        text += "    int gx = int(cell.x + 0.5);\n    int gy = int(cell.y + 0.5);\n"
        text += "    int at = (gx / 8 + 8 * (gy / 8)) % \(size.x * size.y * size.z);\n"
        text += "    vec3 q = vec3(float(at % \(size.x)), float((at / \(size.x)) % \(size.y)), "
        text += "float(at / \(size.x * size.y)));\n"
        text += "    vec3 mid = \(half);\n"
        text += "    v_world = vec3(q.x - mid.x, mid.y + q.z, mid.z - q.y);\n"
        var code: String = "0"
        if item.kind == .shells { code = "(gx + gy) % \(WeavePartCodes.maxRadii)" }
        if item.kind == .source {
            code = "(gx + gy) % 3"
            let centre: SIMD3<Double> = worldCentre(item.scene.snapshot.sources[item.index].cell, size: size)
            let pi: String = GLSLLiteral.float(Double.pi)
            let steps: String = GLSLLiteral.float(Double(angleSteps))
            text += "    float turn = -\(pi) + 2.0 * \(pi) * (cell.x + cell.y + 0.5) / \(steps);\n"
            text += "    v_world = \(GLSLLiteral.vec3(centre)) + \(GLSLLiteral.float(ringRadius)) "
            text += "* vec3(sin(turn), 0.0, -cos(turn));\n"
        }
        text += "    v_uv = vec2(float(\(code)) / \(GLSLLiteral.float(Double(WeavePartCodes.scale))), 0.0);\n"
        text += "    v_normal = n;\n    v_toViewer = v;\n    \(innerMain)();\n"
        text += "    ww_parityColour = clamp(vec4(\(colour).rgb, 1.0), 0.0, 1.0);\n}\n"
        return text
    }

    /// The twin's class and premultiplied colour of grid cell (`cx`, `cy`) at `gridBeat`.
    static func realTwin(_ item: RealGrid, cx: Int, cy: Int, look: WeaveLook,
                         variety: WeaveVariety) -> (partClass: WeavePartClass, colour: SIMD3<Double>) {
        let scene: RealScene = item.scene
        let at: (index: Int, cell: GridPoint) = realCell(cx, cy, size: scene.size)
        let code: Int = realCode(item.kind, cx, cy)
        let partClass: WeavePartClass = WeaveShading.partClass(kind: item.kind, index: item.index, code: code,
                                                               cell: at.cell, states: scene.states,
                                                               coded: !item.uncoded)
        let v: Double = partClass == .shell ? scene.states.field[at.index] : 0
        var gain: Double = 1
        if partClass == .shell {
            gain = WeaveShading.pulseGain(code: code, count: item.uncoded ? 0 : scene.radii(item.index), look: look,
                                          variety: variety, beat: gridBeat)
        } else if partClass == .oscillator {
            gain = WeaveShading.chaseGain(theta: angle(cx, cy), phase: scene.snapshot.sources[item.index].phase,
                                          look: look, beat: gridBeat)
        } else if partClass == .nodeBead {
            gain = WeaveShading.beadGain(look: look, beat: gridBeat)
        }
        let linear: SIMD3<Double> = WeaveShading.colour(partClass, normal: ParityGrid.normal(cx),
                                                        toViewer: ParityGrid.toViewer(cy), look: look,
                                                        variety: variety, source: item.index, v: v, gain: gain)
        let alpha: Double = WeaveShading.opacity(partClass, v: v, look: look, variety: variety)
        return (partClass, LitShading.encode(LitShading.fitted(linear)) * alpha)
    }

    /// The grids of `scenes`: every kind and source, and one uncoded source and shells part of the last scene.
    static func realGrids(_ scenes: [RealScene]) -> [RealGrid] {
        var out: [RealGrid] = []
        for scene in scenes {
            out.append(RealGrid(scene: scene, kind: .marks))
            out.append(RealGrid(scene: scene, kind: .nodes))
            for index in 0..<scene.snapshot.sources.count {
                out.append(RealGrid(scene: scene, kind: .source, index: index))
                out.append(RealGrid(scene: scene, kind: .shells, index: index))
            }
        }
        if let last = scenes.last {
            out.append(RealGrid(scene: last, kind: .ground))
            out.append(RealGrid(scene: last, kind: .rocks))
            out.append(RealGrid(scene: last, kind: .source, index: 1, uncoded: true))
            out.append(RealGrid(scene: last, kind: .shells, index: 1, uncoded: true))
        }
        return out
    }

    func testFrameWritersMatchTheTwin() throws {
        let look: WeaveLook = try Self.distinctLook()
        let variety: WeaveVariety = try Self.variety()
        let scenes: [RealScene] = try Self.realScenes()
        let list: [RealGrid] = Self.realGrids(scenes)
        var seen: Set<Int> = []
        var grids: Int = 0
        let leaked: Int = try ParityRun.draw(list, side: Self.grid, scene: { (item: RealGrid) -> ParityScene in
            ParityScene(fragment: Self.realFragment(item), name: "ww-parity-\(item.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            WavefrontWeaverShaders.setPart(
                                program, kind: item.kind, index: item.index, states: item.scene.states,
                                uploads: item.scene.states.uploads, look: look, beat: look.beatPeriod + Self.gridBeat,
                                uncoded: item.uncoded)
                        })
        }, inspect: { (item: RealGrid, frame: ParityFrame) -> Void in
            let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) {
                (cx: Int, cy: Int) -> SIMD3<Double> in
                let twin: (partClass: WeavePartClass, colour: SIMD3<Double>) = Self.realTwin(
                    item, cx: cx, cy: cy, look: look, variety: variety)
                seen.insert(twin.partClass.rawValue)
                return twin.colour
            }
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: Self.grid, expected: table,
                tolerance: Self.toleranceBytes, name: item.name, probe: "look-parity \(item.name)",
                issues: frame.issues)
            for problem in result.problems { XCTFail(problem) }
            if result.worst != nil { grids += 1 }
        })
        XCTAssertEqual(leaked, 0, "frame writers: \(leaked) leaked GPU objects")
        XCTAssertEqual(grids, list.count, "every grid is compared")
        for partClass in WeavePartClass.allCases where partClass != .backdrop {
            XCTAssertTrue(seen.contains(partClass.rawValue), "no fragment of \(partClass)")
        }
    }

    // MARK: - T-R03G1805-008 composite

    /// The twin's premultiplied source of `layer` at offscreen pixel (`x`, `y`) (top down) of a `size`-px frame.
    static func layerSource(_ layer: WeaveCompositeLayer, x: Int, y: Int, size: Int, look: WeaveLook,
                            variety: WeaveVariety) -> SIMD4<Double> {
        let px: Double = (Double(x) + 0.5) / Double(size) * 2 - 1
        let py: Double = 1 - (Double(y) + 0.5) / Double(size) * 2
        let eye: SIMD3<Double> = SIMD3<Double>(compositeEye)
        let toViewer: SIMD3<Double> = eye - SIMD3<Double>(px, py, layer.depth)
        let gain: Double = WeaveShading.pulseGain(code: layer.code, count: WeavePartCodes.maxRadii, look: look,
                                                  variety: variety, beat: 0)
        let linear: SIMD3<Double> = WeaveShading.colour(.shell, normal: SIMD3<Double>(0, 0, 1), toViewer: toViewer,
                                                        look: look, variety: variety, source: layer.source,
                                                        v: layer.value, gain: gain)
        let alpha: Double = WeaveShading.opacity(.shell, v: layer.value, look: look, variety: variety)
        let rgb: SIMD3<Double> = LitShading.encode(LitShading.fitted(linear)) * alpha
        return SIMD4<Double>(rgb.x, rgb.y, rgb.z, alpha)
    }

    /// One offscreen frame of `layers` over the backdrop, on its own host.
    static func compositeFrame(_ layers: [WeaveCompositeLayer], look: WeaveLook, variety: WeaveVariety,
                               size: Int) throws -> StillImage {
        let scene: WeaveCompositeScene = WeaveCompositeScene(layers, look: look, variety: variety, palette: .twilight)
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNil(scene.failure, scene.failure ?? "")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "composite: leaked GPU objects")
        return image
    }

    func testShellCompositeMatchesTheBlend() throws {
        let look: WeaveLook = try Self.look()
        let variety: WeaveVariety = try Self.variety()
        let size: Int = Self.grid
        let far: WeaveCompositeLayer = WeaveCompositeLayer(key: "far", source: 0, value: 1, code: 1, half: 0.75,
                                                           depth: -0.2)
        let near: WeaveCompositeLayer = WeaveCompositeLayer(key: "near", source: 1, value: -0.5, code: 3, half: 0.5,
                                                            depth: -0.4)
        let ground: StillImage = try Self.compositeFrame([], look: look, variety: variety, size: size)
        XCTAssertGreaterThan(StillProbe.litPixels(ground), 0, "the known background is not black")
        let cases: [(name: String, layers: [WeaveCompositeLayer])] = [
            (name: "one", layers: [far]), (name: "two", layers: [far, near]),
        ]
        var twoFrame: StillImage?
        for item in cases {
            let frame: StillImage = try Self.compositeFrame(item.layers, look: look, variety: variety, size: size)
            if item.layers.count == 2 { twoFrame = frame }
            var worst: Int = 0
            var covered: Int = 0
            for y in 0..<size {
                for x in 0..<size {
                    let px: Double = abs((Double(x) + 0.5) / Double(size) * 2 - 1)
                    let py: Double = abs((Double(y) + 0.5) / Double(size) * 2 - 1)
                    let below: SIMD4<UInt8> = ground.pixel(x: x, y: y)
                    var want: SIMD3<Double> = SIMD3<Double>(Double(below.x), Double(below.y), Double(below.z)) / 255
                    var hits: Int = 0
                    for layer in item.layers where px < layer.half && py < layer.half {
                        let source: SIMD4<Double> = Self.layerSource(layer, x: x, y: y, size: size, look: look,
                                                                     variety: variety)
                        want = SIMD3<Double>(source.x, source.y, source.z) + want * (1 - source.w)
                        hits += 1
                    }
                    if hits == item.layers.count { covered += 1 }
                    let got: SIMD4<UInt8> = frame.pixel(x: x, y: y)
                    for c in 0..<3 { worst = max(worst, abs(Int(got[c]) - ParityGrid.byte(want[c]))) }
                }
            }
            print(ParityGrid.probeLine("look-parity composite-\(item.name)", worst: worst))
            XCTAssertGreaterThan(covered, 0, "\(item.name): no pixel holds every layer")
            XCTAssertLessThanOrEqual(worst, Self.toleranceBytes, "\(item.name): \(worst)/255 from the blend")
        }
        let reversed: StillImage = try Self.compositeFrame([near, far], look: look, variety: variety, size: size)
        XCTAssertNotEqual(twoFrame, reversed, "the order of two layers shows, so the comparison can fail")
    }

    // MARK: - T-R03G1805-012

    /// The 16 sampled lattice coordinates along x and along the depth: walls, boundaries, centres and near misses.
    /// The halves are exact in 32 bits, so the half-up rule itself is tested.
    static let wallSamples: [Double] = [-0.5087, -0.5, -0.25, 0, 0.4913, 0.5, 0.5087, 1, 1.4913, 1.5, 2, 2.5, 2.9, 3,
                                        3.5, 3.5087]
    /// The 16 sampled layers: as above without exact halves (the lift 0.70 is not exact in 32 bits).
    static let layerSamples: [Double] = [-0.5087, -0.49, -0.25, 0, 0.4913, 0.51, 0.75, 1, 1.4913, 1.51, 2, 2.4913,
                                         2.51, 3, 3.49, 3.5087]

    /// `values` as a GLSL float array constructor.
    static func array(_ values: [Double]) -> String {
        var texts: [String] = []
        for value in values { texts.append(GLSLLiteral.float(value)) }
        return "float[\(values.count)](\(texts.joined(separator: ", ")))"
    }

    func testEveryCellIndexReadsItsValue() throws {
        let cases: [(program: WeaveProgram, name: String)] = [
            (program: .shells, name: "u_field"), (program: .marks, name: "u_marks"), (program: .nodes, name: "u_marks"),
        ]
        var values: [Float] = []
        for index in 0..<64 { values.append(Float(index * 4) / 255) }
        var xs: [Double] = []
        var zs: [Double] = []
        var ys: [Double] = []
        for sample in Self.wallSamples {
            xs.append(sample - 1.5)
            zs.append(1.5 - sample)
        }
        for sample in Self.layerSamples { ys.append(0.70 + sample) }
        let size: GridPoint = GridPoint(x: 4, y: 4, z: 4)
        let grid: Int = Self.grid
        var seen: Set<Int> = []
        let leaked: Int = try ParityRun.draw(cases, side: grid, scene: {
            (item: (program: WeaveProgram, name: String)) -> ParityScene in
            let source: String = WavefrontWeaverShaders.programSource(classIndex: item.program.rawValue).fragment
            var text: String = Self.openedSource(source).text + "\n" + Self.preamble()
            text += "    float xs[16] = \(Self.array(xs));\n"
            text += "    float ys[16] = \(Self.array(ys));\n"
            text += "    float zs[16] = \(Self.array(zs));\n"
            text += "    int cx = int(cell.x);\n    int cy = int(cell.y);\n"
            text += "    int layer = cx / 16 + 4 * (cy / 16);\n"
            text += "    int i = ww_cell(vec3(xs[cx % 16], ys[layer], zs[cy % 16]));\n"
            text += "    float read = \(item.name)[i >> 2][i & 3];\n"
            text += "    ww_parityColour = vec4(float(i) * 4.0 / 255.0, read, 0.0, 1.0);\n}\n"
            return ParityScene(fragment: text, name: "ww-cell-\(item.program).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   program.setIfPresent("u_lattice", SIMD4<Float>(4, 4, 4, 1))
                                   program.setIfPresent(item.name, vec4Floats: values)
                               })
        }, inspect: { (item: (program: WeaveProgram, name: String), frame: ParityFrame) -> Void in
            XCTAssertTrue(frame.issues.isEmpty, "\(item.program): \(frame.issues)")
            guard ParityGrid.covers(pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid) else {
                XCTFail("\(item.program): \(frame.width) × \(frame.height) pixels")
                return
            }
            var wrong: Int = 0
            for y in 0..<frame.height {
                let cy: Int = min(grid - 1, y * grid / frame.height)
                for x in 0..<frame.width {
                    let cx: Int = min(grid - 1, x * grid / frame.width)
                    let layer: Int = cx / 16 + 4 * (cy / 16)
                    let point: Vec3 = Vec3(xs[cx % 16], ys[layer], zs[cy % 16])
                    let cell: GridPoint = WeaveShading.cell(at: point, size: size)
                    let index: Int = cell.x + 4 * (cell.y + 4 * cell.z)
                    seen.insert(index)
                    let i: Int = (y * frame.width + x) * 4
                    if Int(frame.pixels[i]) != index * 4 || Int(frame.pixels[i + 1]) != index * 4 { wrong += 1 }
                }
            }
            print("PROBE cell-lookup \(item.program) wrong \(wrong)")
            XCTAssertEqual(wrong, 0, "\(item.program): \(wrong) wrong lookups")
        })
        XCTAssertEqual(seen.count, 64, "the points reach every cell")
        XCTAssertEqual(leaked, 0, "cell lookup: \(leaked) leaked GPU objects")
    }
}
#endif
