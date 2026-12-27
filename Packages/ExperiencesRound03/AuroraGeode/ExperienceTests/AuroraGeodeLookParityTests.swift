// AuroraGeodeLookParityTests — feature R03-G23-05 T-R03G2305-014, -021, -031 (agent D) (SC-R03G2305-001, -002, -008;
// contracts/shaders.md §Parity grids). The GLSL of the lit drawing against its CPU twin `AuroraGeodeShading`, on the
// simulator:
//   - surfacesMatchTheTwin: 24 grids of 64 × 64 cells (19 surface cases and the backdrop in five palettes), at most
//     2/255 per channel; `PROBE look-parity <case> <worst>`. A case may need several draws (codes, bars, beats); its
//     worst value counts. x sweeps the normal, a height, a path distance or an arc share, y the view direction.
//   - compositesMatchTheTwin: one and two curtains over eight grey steps through the shared translucent class.
//   - movedVerticesProjectAlike: every piece of source, fan, marks and verdict of ag-021's second edit at five frames,
//     drawn unmoved through its own vertex stage, lands within 0.5 px of the twin's place at 1,024 px.
//   - uniformVectorsStayBelow32: `PROBE uniform-vectors <program> <count>` of the nine linked programs.
//   - flatBedTop: the nearest and the farthest pixel of the bed's top within 2/255 (1.85 predicted for the whole top).
// A grid runs the program's own fragment: its varyings become plain globals, its `main` is renamed, and a `main` added
// at the end sets the globals of the cell and calls it. Every uniform is written by the drawing's own writer, so the
// class choice, the states, the writer and the fit are compared too. No clock, no random source. Not device evidence.
#if os(iOS)
import AuroraGeodeCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import AuroraGeodeExperience
@testable import AuroraGeodeScene

// MARK: - Cells

/// One draw of a grid: a part under the states of a real scene, a code and a plane of world positions.
struct AuroraGeodeCell {
    /// The grid's case.
    let name: String
    let kind: AuroraGeodeDrawKind
    /// The light of a source or fan, else 0.
    let index: Int
    let code: Int
    let values: AuroraGeodeFrameValues
    /// The world position of cell (0, 0) and the spans to the last column and the last row.
    var origin: SIMD3<Double> = .zero
    var across: SIMD3<Double> = .zero
    var up: SIMD3<Double> = .zero
    /// The twin's colour before the encoding, from the cell's inputs, world position and column share.
    let twin: (AuroraGeodeShadeInputs, SIMD3<Double>, Double) -> SIMD3<Double>
    /// Whether `twin` is already encoded (a curtain).
    var isEncoded: Bool = false

    var program: AuroraGeodeProgram { AuroraGeodeProgram(kind: kind) }

    /// The normal of column `cx`: half a turn in a slanted plane, facing away at the end; zero in the last column.
    static func normal(_ cx: Int) -> SIMD3<Double> {
        guard cx < ParityGrid.side - 1 else { return .zero }
        let a: Double = Double.pi * Double(cx) / Double(ParityGrid.side - 1)
        return SIMD3<Double>(0.6 * cos(a), sin(a), 0.8 * cos(a))
    }

    /// The direction to the viewer of row `cy`, not of unit length; zero in the last row.
    static func toViewer(_ cy: Int) -> SIMD3<Double> {
        cy < ParityGrid.side - 1 ? ParityGrid.toViewer(cy) * 4 : .zero
    }

    /// The twin's encoded colour of cell (`cx`, `cy`).
    func expected(_ cx: Int, _ cy: Int) -> SIMD3<Double> {
        let last: Double = Double(ParityGrid.side - 1)
        let column: Double = Double(cx) / last
        let position: SIMD3<Double> = origin + across * column + up * (Double(cy) / last)
        let inputs: AuroraGeodeShadeInputs = AuroraGeodeShadeInputs(
            normal: Self.normal(cx), toViewer: Self.toViewer(cy), look: values.look, palette: values.palette,
            variety: values.variety, beat: values.beat)
        let colour: SIMD3<Double> = twin(inputs, position, column)
        return isEncoded ? colour : AuroraGeodeShading.encoded(colour)
    }
}

/// The fragments of the grids.
@MainActor
enum AuroraGeodeCellFragment {
    /// The `main` added to a part program; `HAS_*` name the varyings the program has.
    static let cellMain: String = """

    uniform vec2 u_resolution;
    uniform vec4 u_cellOrigin;  // world position of cell (0, 0), uv.x
    uniform vec4 u_cellAcross;  // world span to the last column
    uniform vec4 u_cellUp;      // world span to the last row
    void main() {
        vec2 cell = floor(gl_FragCoord.xy * 64.0 / u_resolution);
        float a = 3.141592653589793 * cell.x / 63.0;
        float b = 1.5707963267948966 * cell.y / 63.0;
        v_normal = cell.x > 62.5 ? vec3(0.0) : vec3(0.6 * cos(a), sin(a), 0.8 * cos(a));
        v_uv = vec2(u_cellOrigin.w, 0.0);
        v_world = u_cellOrigin.xyz + u_cellAcross.xyz * (cell.x / 63.0) + u_cellUp.xyz * (cell.y / 63.0);
    #if AG_PROGRAM != 7
        v_toViewer = cell.y > 62.5 ? vec3(0.0) : 4.0 * vec3(0.0, sin(b), cos(b));
    #endif
    #if AG_PROGRAM == 4
        v_share = cell.x / 63.0;
    #endif
        ag_programMain();
    }

    """

    /// The fragment of `program` with its varyings as globals and the cell `main`; nil when the text does not have one
    /// `main` and one output `color`.
    static func text(_ program: AuroraGeodeProgram) -> String? {
        let source: String = AuroraGeodeShaders.programSource(classIndex: program.rawValue).fragment
        var lines: [String] = []
        for line in source.components(separatedBy: "\n") {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            lines.append(trimmed.hasPrefix("in ") && trimmed.contains(" v_") ? String(trimmed.dropFirst(3)) : line)
        }
        let pieces: [String] = lines.joined(separator: "\n").components(separatedBy: "void main(")
        guard pieces.count == 2, source.components(separatedBy: "out vec4 color;").count == 2 else { return nil }
        return pieces.joined(separator: "void ag_programMain(") + cellMain
    }

    /// The backdrop program with the cell's centre in place of the fragment coordinate.
    static func backdropText() -> String? {
        let source: String = AuroraGeodeShaders.programSource(classIndex: AuroraGeodeProgram.backdrop.rawValue).fragment
        let pieces: [String] = source.components(separatedBy: "gl_FragCoord.xy")
        guard pieces.count == 2 else { return nil }
        let body: String = pieces.joined(separator: "(floor(gl_FragCoord.xy * 64.0 / u_resolution) + 0.5)")
        guard let start = body.range(of: "uniform vec3 u_inner;") else { return nil }
        return body.replacingCharacters(in: start, with: "uniform vec2 u_resolution;\nuniform vec3 u_inner;")
    }

    /// Writes the uniforms of the part and of the cells.
    static func bind(_ program: ShaderProgram, _ cell: AuroraGeodeCell) {
        AuroraGeodeShaders.setPart(program, kind: cell.kind, index: cell.index, coded: true, values: cell.values)
        let u: Double = Double(cell.code) / Double(AuroraGeodePartCodes.scale)
        program.setIfPresent("u_cellOrigin", vector(cell.origin, u))
        program.setIfPresent("u_cellAcross", vector(cell.across, 0))
        program.setIfPresent("u_cellUp", vector(cell.up, 0))
    }

    /// Three Doubles and a fourth as a GL vector.
    static func vector(_ v: SIMD3<Double>, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(v.x), Float(v.y), Float(v.z), Float(w))
    }
}

/// The cases of the surface grids.
@MainActor
enum AuroraGeodeCells {
    typealias Shading = AuroraGeodeShading
    typealias Fixture = AuroraGeodeLitFixture

    /// The 19 surface cases, in the contract's order.
    static let names: [String] = [
        "bed", "bare-slab", "slab-under-band", "pane", "pin", "dark-badge", "matched-badge", "light", "dot", "rod",
        "sign", "bead", "matched-curtain", "stray-bar", "stray-gap", "dark-mark", "ring", "frame", "plate",
    ]
    /// The beats of the classes that breathe or shimmer; every period is above 200.
    static let beats: [Int] = [0, 37, 120, 199]

    /// The scenes whose states feed the grids: a solved and two open boards, and three frames of a step.
    struct Scenes {
        let solved: AuroraGeodeShot
        let dark: AuroraGeodeShot
        let stray: AuroraGeodeShot
        let steps: [AuroraGeodeShot]

        init() throws {
            solved = try AuroraGeodeShot.target("ag-021")
            dark = try AuroraGeodeShot.start("ag-001")
            stray = try AuroraGeodeShot.start("ag-082")
            steps = try [3, 11, 19].map { try AuroraGeodeShot.edit("ag-021", 2, frame: $0, length: 22) }
        }
    }

    /// The values of `shot` with case number `number`'s palette.
    static func values(_ shot: AuroraGeodeShot, _ number: Int, beat: Int = 0) throws -> AuroraGeodeFrameValues {
        let palettes: [AuroraGeodePalette] = AuroraGeodePalette.allCases
        return AuroraGeodeFrameValues(states: try shot.states(), look: try Fixture.look(),
                                      palette: palettes[number % palettes.count], variety: shot.variety, beat: beat)
    }

    /// The codes of `states` whose lane digit is accepted by `wanted`.
    static func lanes(_ states: AuroraGeodeStateUniforms, _ wanted: (Int) -> Bool) -> [Int] {
        (0..<24).filter { wanted(AuroraGeodeFootprint.laneDigit($0, states: states)) }
    }

    /// The draws of case `number`.
    static func cells(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        switch number {
        case 0: return try bed(number, scenes)
        case 1, 2: return try slab(number, scenes)
        case 3, 4, 8, 15: return try dim(number, scenes)
        case 5, 6: return try badges(number, scenes)
        case 7, 9, 10, 11: return try lights(number, scenes)
        case 12, 13, 14: return try curtains(number, scenes)
        default: return try verdicts(number, scenes)
        }
    }

    /// The top, the side in all directions, and the axis below the top.
    private static func bed(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        let v: AuroraGeodeFrameValues = try values(scenes.solved, number)
        let planes: [(SIMD3<Double>, SIMD3<Double>, SIMD3<Double>)] = [
            (SIMD3<Double>(-3, 0.10, -3), SIMD3<Double>(6, 0, 0), SIMD3<Double>(0, 0, 6)),
            (SIMD3<Double>(-3, 0.05, -2), SIMD3<Double>(6, 0, 0), SIMD3<Double>(0, 0, 5)),
            (SIMD3<Double>(0, 0.05, 0), .zero, .zero),
        ]
        return planes.map { plane in
            AuroraGeodeCell(name: names[number], kind: .ground, index: 0, code: 0, values: v, origin: plane.0,
                            across: plane.1, up: plane.2) { inputs, position, _ in
                Shading.bed(position: position, inputs: inputs)
            }
        }
    }

    /// The whole crystal of a frame between two settings, whose moving light leaves no trace, and one path of the
    /// solved board from its light to its exit and across its width.
    private static func slab(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        let shots: [AuroraGeodeShot] = number == 1 ? [scenes.steps[1], scenes.steps[2]] : [scenes.solved, scenes.stray]
        var out: [AuroraGeodeCell] = []
        for (shot, beat) in zip(shots, [0, 120]) {
            let v: AuroraGeodeFrameValues = try values(shot, number, beat: beat)
            let states: AuroraGeodeStateUniforms = v.states
            var origin: SIMD3<Double> = SIMD3<Double>(-1.9, 0.35, -1.9)
            var across: SIMD3<Double> = SIMD3<Double>(3.8, 0, 0)
            var up: SIMD3<Double> = SIMD3<Double>(0, 0, 3.8)
            if number == 2 {
                let start: SIMD3<Double> = SIMD3<Double>(Double(states.paths[0]), 0.35, Double(states.paths[1]))
                let exit: SIMD3<Double> = SIMD3<Double>(Double(states.paths[8]), 0.35, Double(states.paths[9]))
                let way: SIMD3<Double> = exit - start
                let length: Double = (way * way).sum().squareRoot()
                let side: SIMD3<Double> = SIMD3<Double>(-way.z, 0, way.x) / length
                // Off the path's centre line, where two paths of one light could tie at its start.
                origin = start + way * 0.13
                across = way * 0.8
                up = side * (v.look.traceWidth * 1.1)
            }
            out.append(AuroraGeodeCell(name: names[number], kind: .crystal, index: 0, code: 0, values: v,
                                       origin: origin, across: across, up: up) { inputs, position, _ in
                let trace: (weight: Double, colour: SIMD3<Double>) =
                    Shading.trace(x: position.x, z: position.z, states: states, inputs: inputs)
                return Shading.slab(trace: trace.weight, colour: trace.colour,
                                    facetDistance: Shading.facetDistance(x: position.x, z: position.z, states: states),
                                    inputs: inputs)
            })
        }
        return out
    }

    /// The capped classes with a normal: panes, pins, dots and the dark mark.
    private static func dim(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        let shot: AuroraGeodeShot = number == 15 ? scenes.stray : scenes.solved
        let v: AuroraGeodeFrameValues = try values(shot, number)
        let name: String = names[number]
        switch number {
        case 3:
            return (0..<8).map { facet in
                AuroraGeodeCell(name: name, kind: .panes, index: 0, code: facet, values: v) { inputs, _, _ in
                    Shading.pane(facet: facet, inputs: inputs)
                }
            }
        case 4:
            return [AuroraGeodeCell(name: name, kind: .lattice, index: 0, code: 0, values: v) { inputs, _, _ in
                Shading.pin(inputs: inputs)
            }]
        case 8:
            return (1...2).map { code in
                AuroraGeodeCell(name: name, kind: .source, index: 1, code: code, values: v) { inputs, _, _ in
                    Shading.dark(inputs: inputs)
                }
            }
        default:
            let code: Int = Int(AuroraGeodeShaders.darkMark(v.states))
            try #require(code >= 0, "the stray scene has a plate")
            return [AuroraGeodeCell(name: name, kind: .marks, index: 0, code: code, values: v) { inputs, _, _ in
                Shading.dark(inputs: inputs)
            }]
        }
    }

    /// Dark badges of an open board; matched badges over a beat and with every weight of a step.
    private static func badges(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        var out: [AuroraGeodeCell] = []
        let moments: [(AuroraGeodeShot, Int)] = number == 5 ? [(scenes.dark, 0)]
            : beats.map { (scenes.solved, $0) } + scenes.steps.map { ($0, 37) }
        for (shot, beat) in moments {
            let v: AuroraGeodeFrameValues = try values(shot, number, beat: beat)
            let codes: [Int] = number == 6 ? lanes(v.states) { $0 > 3 } : (0..<24).filter { code in
                (shot.entry.level.targets[code / 3] >> (code % 3)) & 1 == 1
                    && AuroraGeodeFootprint.laneDigit(code, states: v.states) == 0
            }
            for code in codes {
                let digit: Int = AuroraGeodeFootprint.laneDigit(code, states: v.states)
                let weight: Double = AuroraGeodeFootprint.laneWeight(digit, states: v.states)
                out.append(AuroraGeodeCell(name: names[number], kind: .target, index: 0, code: code,
                                           values: v) { inputs, _, _ in
                    Shading.badge(band: code % 3, weight: weight, inputs: inputs)
                })
            }
        }
        return out
    }

    /// Lights, rods over their arc share, signs of fans and marks, beads.
    private static func lights(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        var out: [AuroraGeodeCell] = []
        let name: String = names[number]
        for beat in beats {
            let v: AuroraGeodeFrameValues = try values(scenes.solved, number, beat: beat)
            if number == 7 {
                out.append(AuroraGeodeCell(name: name, kind: .source, index: 0, code: 0, values: v) { inputs, _, _ in
                    Shading.source(inputs: inputs)
                })
                continue
            }
            for band in 0..<3 {
                let base: Int = number == 9 ? 0 : (number == 10 ? 4 : 8)
                out.append(AuroraGeodeCell(name: name, kind: .fan, index: 1, code: base + band,
                                           values: v) { inputs, _, share in
                    switch number {
                    case 9: Shading.rod(band: band, share: share, inputs: inputs)
                    case 10: Shading.sign(band: band, inputs: inputs)
                    default: Shading.bead(band: band, inputs: inputs)
                    }
                })
            }
        }
        guard number == 10 else { return out }
        let v: AuroraGeodeFrameValues = try values(scenes.solved, number)
        for code in lanes(v.states, { $0 > 0 }) {
            out.append(AuroraGeodeCell(name: name, kind: .marks, index: 0, code: code, values: v) { inputs, _, _ in
                Shading.sign(band: code % 3, inputs: inputs)
            })
        }
        return out
    }

    /// Matched curtains over their height and a little beyond it, and the bars and gaps of stray ones, whose rows keep
    /// 5 % of a bar's or gap's height from its borders.
    private static func curtains(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        var out: [AuroraGeodeCell] = []
        let isMatched: Bool = number == 12
        let moments: [(AuroraGeodeShot, Int)] = isMatched
            ? beats.map { (scenes.solved, $0) } + scenes.steps.map { ($0, 37) } : [(scenes.stray, 37)]
        for (shot, beat) in moments {
            let v: AuroraGeodeFrameValues = try values(shot, number, beat: beat)
            var spans: [(low: Double, high: Double)] = [(-0.05, 1.05)]
            if !isMatched {
                let share: Double = v.look.barShare
                let from: Double = number == 13 ? 0.05 * share : share + 0.05 * (1 - share)
                let to: Double = number == 13 ? 0.95 * share : 1 - 0.05 * (1 - share)
                spans = []
                var bar: Double = 0
                while (bar + to) / v.look.strayBars <= 1 {
                    spans.append(((bar + from) / v.look.strayBars, (bar + to) / v.look.strayBars))
                    bar += 1
                }
            }
            for code in lanes(v.states, { isMatched ? $0 > 3 : ($0 > 0 && $0 < 4) }) {
                let digit: Int = AuroraGeodeFootprint.laneDigit(code, states: v.states)
                let weight: Double = AuroraGeodeFootprint.laneWeight(digit, states: v.states)
                for span in spans {
                    let foot: Double = Shading.curtainFoot + Shading.curtainHeight * span.low
                    let rise: Double = Shading.curtainHeight * (span.high - span.low)
                    out.append(AuroraGeodeCell(
                        name: names[number], kind: .curtains, index: 0, code: code, values: v,
                        origin: SIMD3<Double>(0, foot, 0), across: SIMD3<Double>(0, rise, 0), twin: { inputs, p, _ in
                            let height: Double = min(max((p.y - Shading.curtainFoot) / Shading.curtainHeight, 0), 1)
                            let drawn: (colour: SIMD3<Double>, opacity: Double) = Shading.curtain(
                                band: code % 3, height: height, matched: isMatched, weight: weight, inputs: inputs)
                            return drawn.colour * drawn.opacity
                        }, isEncoded: true))
                }
            }
        }
        return out
    }

    /// Ring over a beat and at every share of a step, frame and plate.
    private static func verdicts(_ number: Int, _ scenes: Scenes) throws -> [AuroraGeodeCell] {
        let moments: [(AuroraGeodeShot, Int)] = number == 16
            ? beats.map { (scenes.solved, $0) } + [(scenes.steps[2], 37)]
            : [(number == 17 ? scenes.dark : scenes.stray, 0)]
        let kinds: [AuroraGeodeVerdictKind] = [.ring, .frame, .plate]
        return try moments.map { shot, beat in
            let v: AuroraGeodeFrameValues = try values(shot, number, beat: beat)
            let share: Double = v.states.verdict.share
            try #require(v.states.verdict.kind == kinds[number - 16], "\(names[number]): \(v.states.verdict.kind)")
            return AuroraGeodeCell(name: names[number], kind: .verdict, index: 0, code: 0, values: v) { inputs, _, _ in
                switch number {
                case 16: Shading.ring(share: share, inputs: inputs)
                case 17: Shading.frame(inputs: inputs)
                default: Shading.plate(inputs: inputs)
                }
            }
        }
    }
}

// MARK: - Scenes

/// Draws a grey ramp and `layers` curtains over it through the shared `LitPartDrawing`, translucent class included.
@MainActor
final class AuroraGeodeCompositeScene: RenderScene {
    /// The class of the background quad (an opaque one) and of the curtains.
    static let backClass: Int = AuroraGeodeProgram.backdrop.rawValue
    static let curtainClass: Int = AuroraGeodeProgram.curtain.rawValue
    /// The encoded grey steps, 0 … 0.5, bottom band first.
    static let steps: Int = 8

    let drawing: LitPartDrawing<Int>
    let cell: AuroraGeodeCell
    /// The error of the last draw, or nil.
    private(set) var failure: String?

    init(_ cell: AuroraGeodeCell, layers: Int, curtain: String) {
        self.cell = cell
        let quad: String = "precision highp float;\nlayout(location = 0) in vec3 a_position;\n"
            + "void main() { gl_Position = vec4(a_position, 1.0); }\n"
        let back: String = """
        precision highp float;
        uniform vec2 u_resolution;
        out vec4 color;
        void main() { color = vec4(vec3(0.5 * floor(gl_FragCoord.y * 8.0 / u_resolution.y) / 7.0), 1.0); }

        """
        let curtainClass: Int = Self.curtainClass
        drawing = LitPartDrawing<Int>(label: "ag-composite") { (index: Int) -> LitProgramSource in
            LitProgramSource.expanded(vertex: quad, fragment: index == curtainClass ? curtain : back,
                                      vertexName: "ag-composite.vert", fragmentName: "ag-composite-\(index).frag")
        }
        drawing.translucentClasses = [curtainClass]
        var parts: [LitPart<Int>] = [LitPart(key: 0, mesh: Self.quad(z: 0.5), programClass: Self.backClass)]
        for layer in 0..<layers {
            parts.append(LitPart(key: layer + 1, mesh: Self.quad(z: 0.25 - 0.25 * Double(layer)),
                                 programClass: curtainClass))
        }
        drawing.update(parts)
    }

    /// The encoded grey of band `band`.
    static func grey(_ band: Int) -> Double { 0.5 * Double(band) / Double(steps - 1) }

    /// The full-screen quad at clip depth `z`, counter-clockwise.
    static func quad(z: Double) -> Mesh {
        var mesh: Mesh = Mesh.screenQuad
        for i in 0..<mesh.positions.count { mesh.positions[i].z = z }
        return mesh
    }

    func setup(_ context: RenderContext) throws { drawing.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        let size: SIMD2<Float> = SIMD2<Float>(Float(context.pixelWidth), Float(context.pixelHeight))
        let cell: AuroraGeodeCell = self.cell
        do {
            try drawing.draw(context: context, order: [Self.backClass, Self.curtainClass]) { key, _, program in
                program.setIfPresent("u_resolution", size)
                if key > 0 { AuroraGeodeCellFragment.bind(program, cell) }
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
final class AuroraGeodeProgramScene: RenderScene {
    /// The uniform vectors per program, `u_mvp` left out.
    private(set) var vectors: [AuroraGeodeProgram: Int] = [:]
    /// The build failures, one text per program.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for program in AuroraGeodeProgram.allCases {
            let source: LitProgramSource = AuroraGeodeShaders.programSource(classIndex: program.rawValue)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                var total: Int = 0
                for (name, uniform) in built.uniforms where name != LitProgramUniforms.mvpUniform {
                    let columns: Int
                    switch uniform.uniformType {
                    case .mat4: columns = 4
                    case .mat3: columns = 3
                    default: columns = 1
                    }
                    total += Int(uniform.size) * columns
                }
                vectors[program] = total
                context.resources.release(built)
            } catch {
                failures.append("\(program): \(error)")
            }
        }
    }

    func resize(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {}
    func teardown(_ context: RenderContext) {}
}

/// Draws one unmoved piece in white through its program's own vertex stage, with the states' uniforms.
@MainActor
final class AuroraGeodeMotionScene: RenderScene {
    /// The piece drawn next.
    struct Shot {
        let piece: AuroraGeodePiece
        let camera: OrbitCamera
        let values: AuroraGeodeFrameValues
    }

    var shot: Shot? {
        didSet {
            guard let shot else { return }
            parts.update([LitPart(key: 0, mesh: shot.piece.source,
                                  programClass: AuroraGeodeProgram(kind: shot.piece.kind).rawValue)])
        }
    }

    private let parts: LitPartDrawing<Int>

    init() {
        // A white fragment; the vertex stage's outputs stay unread.
        let white: String = "precision highp float;\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n"
        parts = LitPartDrawing<Int>(label: "ag-motion") { (index: Int) -> LitProgramSource in
            let source: LitProgramSource = AuroraGeodeShaders.programSource(classIndex: index)
            return LitProgramSource(vertex: source.vertex, fragment: white, vertexName: source.vertexName,
                                    fragmentName: "ag-motion-white.frag")
        }
    }

    func setup(_ context: RenderContext) throws { parts.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let shot else { return }
        let camera: LitCameraFrame = LitProgramUniforms.frame(shot.camera, width: context.pixelWidth,
                                                              height: context.pixelHeight)
        let program: Int = AuroraGeodeProgram(kind: shot.piece.kind).rawValue
        try parts.draw(context: context, order: [program]) { _, _, program in
            LitProgramUniforms.setCamera(program, mvp: camera.mvp, eye: camera.eye)
            AuroraGeodeShaders.setPart(program, kind: shot.piece.kind, index: shot.piece.index, coded: true,
                                       values: shot.values)
        }
    }

    func teardown(_ context: RenderContext) { parts.release() }
}

// MARK: - The parity suite

/// The parity, composite, motion, budget and bed tests (see the file header).
@Suite(.serialized) @MainActor struct AuroraGeodeLookParityTests {
    typealias Fixture = AuroraGeodeLitFixture

    /// Cells per side, 64.
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin · 255).
    static let toleranceBytes: Int = 2
    /// The largest uniform vectors per program, 0 … 8, without `u_mvp`, and the limit of any program.
    static let mostVectors: [Int] = [8, 25, 9, 10, 15, 20, 10, 16, 5]
    static let uniformLimit: Int = 32
    /// The frames of ag-021's second edit and its length.
    static let motionFrames: [Int] = [0, 4, 11, 18, 22]
    static let motionLength: Int = 22
    /// The largest distance of two centroids, pixels.
    static let centreTolerance: Double = 0.5

    /// 19 surface cases and five backdrops.
    @Test func surfacesMatchTheTwin() throws {
        let scenes: AuroraGeodeCells.Scenes = try AuroraGeodeCells.Scenes()
        var cells: [AuroraGeodeCell] = []
        for number in 0..<AuroraGeodeCells.names.count {
            let own: [AuroraGeodeCell] = try AuroraGeodeCells.cells(number, scenes)
            #expect(!own.isEmpty, "\(AuroraGeodeCells.names[number]): no cell")
            cells += own
        }
        var texts: [AuroraGeodeProgram: String] = [:]
        for program in Set(cells.map { $0.program }) {
            let text: String = try #require(AuroraGeodeCellFragment.text(program), "\(program): one main and output")
            texts[program] = text
        }
        var worst: [String: Int] = [:]
        var problems: [String] = []
        let leaked: Int = try ParityRun.draw(cells, side: Self.grid, scene: { (cell: AuroraGeodeCell) -> ParityScene in
            ParityScene(fragment: texts[cell.program] ?? "", name: "ag-\(cell.name)") { program in
                AuroraGeodeCellFragment.bind(program, cell)
            }
        }, inspect: { (cell: AuroraGeodeCell, frame: ParityFrame) in
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: Self.grid,
                expected: ParityGrid.expectedTable(grid: Self.grid) { cx, cy in cell.expected(cx, cy) },
                tolerance: Self.toleranceBytes, name: "\(cell.name) code \(cell.code)", probe: cell.name,
                issues: frame.issues, log: { _ in })
            if let value = result.worst { worst[cell.name] = max(worst[cell.name] ?? 0, value) }
            problems += result.problems
        })
        #expect(leaked == 0, "\(leaked) leaked GPU objects")
        let backdrops: [String: Int] = try Self.backdrops(&problems)
        worst.merge(backdrops) { first, _ in first }
        for name in worst.keys.sorted() { print("PROBE look-parity \(name) \(worst[name] ?? -1)") }
        #expect(worst.count == 24, "24 grids, not \(worst.count)")
        #expect(problems.isEmpty, "\(problems.prefix(12))")
    }

    /// The backdrop program in five palettes, the centre in the lower left corner.
    static func backdrops(_ problems: inout [String]) throws -> [String: Int] {
        let text: String = try #require(AuroraGeodeCellFragment.backdropText(), "the backdrop reads one coordinate")
        let look: AuroraGeodeLook = try Fixture.look()
        let half: Double = Double(grid)
        var worst: [String: Int] = [:]
        var found: [String] = []
        let leaked: Int = try ParityRun.draw(AuroraGeodePalette.allCases, side: grid, scene: { palette -> ParityScene in
            ParityScene(fragment: text, name: "ag-backdrop") { program in
                AuroraGeodeShaders.setBackdrop(program, look: look, palette: palette, centre: SIMD2<Float>(0, 0),
                                               halfDiagonal: Float(half))
            }
        }, inspect: { (palette: AuroraGeodePalette, frame: ParityFrame) in
            let inputs: AuroraGeodeShadeInputs = AuroraGeodeShadeInputs(
                normal: .zero, toViewer: .zero, look: look, palette: palette, variety: .neutral, beat: 0)
            let name: String = "backdrop-\(palette.rawValue)"
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: ParityGrid.expectedTable(grid: grid) { cx, cy in
                    let q: Double = hypot(Double(cx) + 0.5, Double(cy) + 0.5) / half
                    return AuroraGeodeShading.encoded(AuroraGeodeShading.backdrop(at: q, inputs: inputs))
                }, tolerance: toleranceBytes, name: name, probe: name, issues: frame.issues, log: { _ in })
            if let value = result.worst { worst[name] = value }
            found += result.problems
        })
        #expect(leaked == 0, "\(leaked) leaked GPU objects")
        problems += found
        return worst
    }

    /// One and two curtains over eight grey steps, matched and stray.
    @Test func compositesMatchTheTwin() throws {
        let fragment: String = try #require(AuroraGeodeCellFragment.text(.curtain))
        let scenes: AuroraGeodeCells.Scenes = try AuroraGeodeCells.Scenes()
        let picks: [(name: String, cell: AuroraGeodeCell)] = [
            (name: "matched", cell: try #require(try AuroraGeodeCells.cells(12, scenes).first)),
            (name: "bar", cell: try #require(try AuroraGeodeCells.cells(13, scenes).first)),
            (name: "gap", cell: try #require(try AuroraGeodeCells.cells(14, scenes).first)),
        ]
        for (name, cell) in picks {
            for layers in 1...2 {
                let scene: AuroraGeodeCompositeScene = AuroraGeodeCompositeScene(cell, layers: layers,
                                                                                 curtain: fragment)
                let host: RenderHost = try RenderHost(scene: scene)
                let image: StillImage = try Fixture.frame(host, size: Self.grid)
                #expect(scene.failure == nil, "\(name) ×\(layers): \(scene.failure ?? "")")
                Fixture.finish(host, "composite \(name) ×\(layers)")
                var worst: Int = 0
                for cx in 0..<Self.grid {
                    let front: (colour: SIMD3<Double>, opacity: Double) = Self.curtain(cell, cx: cx)
                    for cy in 0..<Self.grid {
                        let band: Int = cy * AuroraGeodeCompositeScene.steps / Self.grid
                        let grey: Double = AuroraGeodeCompositeScene.grey(band)
                        var expected: SIMD3<Double> = SIMD3<Double>(repeating: grey)
                        for _ in 0..<layers {
                            expected = AuroraGeodeShading.over(front: front.colour, opacity: front.opacity,
                                                               back: expected)
                        }
                        // Stills are stored top row first; cell row 0 is the bottom row.
                        let i: Int = ((Self.grid - 1 - cy) * Self.grid + cx) * 4
                        for c in 0..<3 {
                            worst = max(worst, abs(Int(image.rgba[i + c]) - ParityGrid.byte(expected[c])))
                        }
                    }
                }
                print("PROBE curtain-composite \(name) \(layers) \(worst)")
                #expect(worst <= Self.toleranceBytes, "\(name) ×\(layers): largest difference \(worst)/255")
            }
        }
    }

    /// The twin's curtain of `cell` in column `cx`.
    static func curtain(_ cell: AuroraGeodeCell, cx: Int) -> (colour: SIMD3<Double>, opacity: Double) {
        let y: Double = cell.origin.y + cell.across.y * Double(cx) / Double(grid - 1)
        let digit: Int = AuroraGeodeFootprint.laneDigit(cell.code, states: cell.values.states)
        let inputs: AuroraGeodeShadeInputs = AuroraGeodeShadeInputs(
            normal: .zero, toViewer: .zero, look: cell.values.look, palette: cell.values.palette,
            variety: cell.values.variety, beat: cell.values.beat)
        return AuroraGeodeShading.curtain(
            band: cell.code % 3, height: (y - AuroraGeodeShading.curtainFoot) / AuroraGeodeShading.curtainHeight,
            matched: digit > 3, weight: AuroraGeodeFootprint.laneWeight(digit, states: cell.values.states),
            inputs: inputs)
    }

    // MARK: - Moved vertices

    /// The mean pixel centre and the number of the cells of `box` accepted by `isSet`.
    static func centroid(_ box: (x: ClosedRange<Int>, y: ClosedRange<Int>), size: Int, _ isSet: (Int) -> Bool)
        -> (centre: SIMD2<Double>, count: Int) {
        var sum: SIMD2<Double> = .zero
        var count: Int = 0
        for y in box.y {
            for x in box.x where isSet(y * size + x) {
                sum += SIMD2<Double>(Double(x) + 0.5, Double(y) + 0.5)
                count += 1
            }
        }
        return (count > 0 ? sum / Double(count) : .zero, count)
    }

    /// The pixels around the drawn triangles of `mesh`, 8 px wider on every side.
    static func box(_ mesh: Mesh, viewProjection: Mat4, size: Int) -> (x: ClosedRange<Int>, y: ClosedRange<Int>) {
        var low: SIMD2<Double> = SIMD2<Double>(repeating: Double(size))
        var high: SIMD2<Double> = .zero
        for i in mesh.indices {
            let clip: Vec4 = viewProjection * Vec4(mesh.positions[Int(i)], 1)
            let x: Double = (clip.x / clip.w * 0.5 + 0.5) * Double(size)
            let y: Double = (0.5 - clip.y / clip.w * 0.5) * Double(size)
            low = SIMD2<Double>(min(low.x, x), min(low.y, y))
            high = SIMD2<Double>(max(high.x, x), max(high.y, y))
        }
        func range(_ a: Double, _ b: Double) -> ClosedRange<Int> {
            let first: Int = min(max(Int(a) - 8, 0), size - 1)
            return first...max(first, min(Int(b) + 8, size - 1))
        }
        return (range(low.x, high.x), range(low.y, high.y))
    }

    /// Every moving piece of the step, piece by piece.
    @Test func movedVerticesProjectAlike() throws {
        let look: AuroraGeodeLook = try Fixture.look()
        let size: Int = Fixture.measureSize
        let scene: AuroraGeodeMotionScene = AuroraGeodeMotionScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let moving: Set<AuroraGeodeDrawKind> = [.source, .fan, .marks, .verdict]
        var seen: Set<AuroraGeodeDrawKind> = []
        var worst: Double = 0
        for frame in Self.motionFrames {
            let shot: AuroraGeodeShot = try AuroraGeodeShot.edit("ag-021", 2, frame: frame, length: Self.motionLength)
            let states: AuroraGeodeStateUniforms = try shot.states()
            let camera: OrbitCamera = AuroraGeodeStep.levelCamera(shot.entry.level)
            let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
            let values: AuroraGeodeFrameValues = AuroraGeodeFrameValues(
                states: states, look: look, palette: shot.palette, variety: shot.variety, beat: 0)
            var measured: Int = 0
            let pieces: [AuroraGeodePiece] = try AuroraGeodeFootprint.pieces(shot, tier: 0, states: states)
            for piece in pieces where moving.contains(piece.kind) {
                let name: String = "frame \(frame) \(piece.kind) \(piece.index) code \(piece.code)"
                scene.shot = AuroraGeodeMotionScene.Shot(piece: piece, camera: camera, values: values)
                let image: StillImage = try Fixture.frame(host, size: size)
                let mask: ProjectedCoverage = ProjectedCoverage.mask([piece.mesh], viewProjection: matrix, size: size)
                let box: (x: ClosedRange<Int>, y: ClosedRange<Int>) = Self.box(piece.mesh, viewProjection: matrix,
                                                                               size: size)
                let wanted: (centre: SIMD2<Double>, count: Int) = Self.centroid(box, size: size) { mask.cells[$0] }
                let drawn: (centre: SIMD2<Double>, count: Int) = Self.centroid(box, size: size) {
                    image.rgba[$0 * 4] > 127
                }
                // A bead of growth 0 covers nothing in both.
                guard wanted.count > 0 else {
                    #expect(drawn.count == 0, "\(name): \(drawn.count) px of nothing")
                    continue
                }
                #expect(abs(drawn.count - wanted.count) <= wanted.count / 10 + 8,
                        "\(name): \(drawn.count) px drawn, \(wanted.count) expected")
                let offset: SIMD2<Double> = drawn.centre - wanted.centre
                let distance: Double = (offset * offset).sum().squareRoot()
                worst = max(worst, distance)
                #expect(distance <= Self.centreTolerance, "\(name): \(distance) px from the twin")
                seen.insert(piece.kind)
                measured += 1
            }
            #expect(measured > 0, "frame \(frame)")
        }
        print("PROBE moved ag-021 \(Fixture.text(worst))")
        Fixture.finish(host, "moved vertices")
        #expect(seen == moving, "the moved kinds: \(seen)")
    }

    // MARK: - Programs and the bed

    /// Nine programs link within their vectors, and an unknown class cannot be built.
    @Test func uniformVectorsStayBelow32() throws {
        let scene: AuroraGeodeProgramScene = AuroraGeodeProgramScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Fixture.frame(host, size: 8)
        Fixture.finish(host, "uniform vectors")
        #expect(scene.failures.isEmpty, "\(scene.failures)")
        try #require(Self.mostVectors.count == AuroraGeodeProgram.allCases.count)
        for program in AuroraGeodeProgram.allCases {
            let count: Int = try #require(scene.vectors[program], "\(program): no count")
            print("PROBE uniform-vectors \(program) \(count)")
            #expect(count > 0 && count <= Self.mostVectors[program.rawValue], "\(program): \(count) vectors")
            #expect(count <= Self.uniformLimit, "\(program): \(count) vectors")
        }
        let slots: Int = AuroraGeodeShaders.slotStride * AuroraGeodeShaders.slotCount
        for unknown in [-1, 9, slots] {
            #expect(AuroraGeodeShaders.programSource(classIndex: unknown).fragment.contains("#error"),
                    "class \(unknown) cannot be built")
        }
    }

    /// The bed's top is one colour from the nearest to the farthest pixel that shows it bare.
    @Test func flatBedTop() throws {
        let look: AuroraGeodeLook = try Fixture.steadyLook()
        let size: Int = Fixture.measureSize
        for id in Fixture.stills {
            let shot: AuroraGeodeShot = try AuroraGeodeShot.target(id)
            let camera: OrbitCamera = try shot.authoredCamera()
            let image: StillImage = try Fixture.plain(shot, look: look, camera: camera, size: size)
            let footprint: AuroraGeodeFootprint = try AuroraGeodeFootprint(shot, look: look, camera: camera, size: size)
            let top: ProjectedCoverage = footprint.mask { (piece, sample) -> Bool in
                piece.partClass == .bed && sample.normal.y > 0.5
            }
            var near: Int?
            var far: Int?
            for p in 0..<top.cells.count where top.cells[p] {
                let depth: Double = footprint.samples[p].depth
                if near.map({ depth < footprint.samples[$0].depth }) ?? true { near = p }
                if far.map({ depth > footprint.samples[$0].depth }) ?? true { far = p }
            }
            let a: Int = try #require(near, "\(id): the bed is seen")
            let b: Int = try #require(far)
            #expect(footprint.samples[b].depth > footprint.samples[a].depth, "\(id): two pixels")
            var worst: Int = 0
            for c in 0..<3 { worst = max(worst, abs(Int(image.rgba[a * 4 + c]) - Int(image.rgba[b * 4 + c]))) }
            print("PROBE bed-spread \(id) \(worst)")
            #expect(worst <= Self.toleranceBytes, "\(id): the bed's top differs by \(worst)/255")
        }
    }
}
#endif
