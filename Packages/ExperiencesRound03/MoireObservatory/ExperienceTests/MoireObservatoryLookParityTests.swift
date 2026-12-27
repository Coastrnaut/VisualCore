// MoireObservatoryLookParityTests — feature R03-G22-05 T-R03G2205-010, -014, -022 (agent D) (SC-R03G2205-003, -006;
// contracts/shaders.md §Simulator tests). The GLSL of the lit drawing against its CPU twin `MoireShading`:
//   - surfacesMatchTheTwin: 31 grids of 64 × 64 cells (24 classes, the edge opacity, the fringe, the backdrop in five
//     palettes), at most 2/255 per channel; `PROBE look-parity <grid> <worst>`. A grid may take several draws (codes,
//     palettes, beats, contrast modes, frames of an edit); its worst value counts.
//   - verticesMatchTheTwin: marks, tooth, mast, three caps, hoop, bars and balls at rest, turned and slid, drawn white
//     through their own vertex stage against the twin's outline at 256 and 1,024 px; `PROBE vertex-parity …`.
//   - uniformVectorsFit: `PROBE uniform-vectors <program> <count>` of the ten linked programs.
//   - compositeMatchesTheTwin: mo-041's target through the drawing's own route against a CPU picture, gratings blended.
//   - lineStaysCalm: one bar of 0.55 px at 16 shifts of 1/16 px, and an unwidened hard bar as the control.
// A grid runs the program's own fragment: its varyings become plain globals, its `main` is renamed, and a `main` added
// at the end sets the globals of the cell and calls it. Every uniform is written by the drawing's own writers from the
// state of a real part. No clock, no random source. Not device evidence.
#if os(iOS)
import Foundation
import MoireObservatoryCore
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import MoireObservatoryExperience
@testable import MoireObservatoryScene

// MARK: - Cells

/// One draw of a grid: a part in the state of a real scene, a code, and planes of world positions and line values.
@MainActor
struct MoireObservatoryCell {
    /// The grid's name and the class that the twin must give the code.
    let name: String
    let surface: MoireSurface
    let shot: MoireObservatoryShot
    let state: MoirePartState
    let code: Int
    let look: MoireLook
    var palette: MoirePalette
    var isHighContrast: Bool = false
    var beat: Int = 0
    /// Whether every cell has the normal (0, 0, 1) instead of the sweep.
    var isFront: Bool = false
    /// The world position of cell (0, 0) and the spans to the last column and the last row.
    var origin: SIMD3<Double> = .zero
    var across: SIMD3<Double> = .zero
    var up: SIMD3<Double> = .zero
    /// The same for `v_line` of a grating.
    var lineOrigin: SIMD4<Double> = SIMD4<Double>(0, 0, 0.01, 0)
    var lineAcross: SIMD4<Double> = .zero
    var lineUp: SIMD4<Double> = .zero

    var program: MoireProgram { MoireProgram(kind: state.kind) }
    var levels: MoireLevels { look.levels(increasedContrast: isHighContrast) }

    /// The normal of column `cx`: half a turn in a slanted plane, facing away at the end; zero in the last column.
    static func normal(_ cx: Int) -> SIMD3<Double> {
        guard cx < ParityGrid.side - 1 else { return .zero }
        let a: Double = Double.pi * Double(cx) / Double(ParityGrid.side - 1)
        return SIMD3<Double>(0.6 * cos(a), sin(a), 0.8 * cos(a))
    }

    /// The direction to the viewer of row `cy`, not of unit length; zero in the last row.
    static func toViewer(_ cy: Int) -> SIMD3<Double> {
        guard cy < ParityGrid.side - 1 else { return .zero }
        let b: Double = Double.pi / 2 * Double(cy) / Double(ParityGrid.side - 1)
        return SIMD3<Double>(0, 4 * sin(b), 4 * cos(b))
    }

    /// The scalars of one point of a part in `state`: colours, beat, share, post share and, on the front face of the
    /// board over the sky's cells, the fringe of the shown settings.
    static func inputs(normal: SIMD3<Double>, toViewer: SIMD3<Double>, world: SIMD3<Double>, line: SIMD4<Double>,
                       code: Int, state: MoirePartState, shot: MoireObservatoryShot, look: MoireLook,
                       palette: MoirePalette, isHighContrast: Bool, beat: Int) -> MoireShadeInputs {
        let colours: [SIMD3<Double>] = look.colours(palette)
        let period: Int = look.beatPeriod(variety: shot.variety)
        var inputs: MoireShadeInputs = MoireShadeInputs(normal: normal, toViewer: toViewer, light: look.light)
        inputs.colour = colours[state.index]
        inputs.firstColour = colours[0]
        inputs.starLight = colours[4]
        inputs.breath = MoireShading.breath(look: look, beat: beat, period: period)
        inputs.shine = MoireShading.shine(look: look, variety: shot.variety, place: line.w, beat: beat, period: period)
        inputs.share = state.kind == .stars && code < 4 ? 1 : state.share
        inputs.postShare = Double(code) / Double(state.layerCount)
        guard state.kind == .board, code == 0, world.z > -1e-6, normal.z > 0.5 else { return inputs }
        let x: Double = world.x + state.halfSize.x
        let y: Double = world.y + state.halfSize.y
        func weight(_ setting: MoireSetting) -> Double {
            MoireShading.fringe(level: shot.level, setting: setting, x: x, y: y, look: look)
        }
        var share: Double = weight(shot.goal)
        if let edit = shot.edit, let change = MoireChange(level: shot.level, from: shot.setting, to: edit.to) {
            share = state.mix * weight(change.upper) + (1 - state.mix) * weight(change.lower)
        }
        inputs.fringe = share * look.levels(increasedContrast: isHighContrast).fringeLevel * shot.variety.fringeGlow
        return inputs
    }

    /// The twin's encoded colour of cell (`cx`, `cy`), times the opacity for a grating.
    func expected(_ cx: Int, _ cy: Int) -> SIMD3<Double> {
        let column: Double = Double(cx) / Double(ParityGrid.side - 1)
        let row: Double = Double(cy) / Double(ParityGrid.side - 1)
        let line: SIMD4<Double> = lineOrigin + lineAcross * column + lineUp * row
        let inputs: MoireShadeInputs = Self.inputs(
            normal: isFront ? SIMD3<Double>(0, 0, 1) : Self.normal(cx), toViewer: Self.toViewer(cy),
            world: origin + across * column + up * row, line: line, code: code, state: state, shot: shot, look: look,
            palette: palette, isHighContrast: isHighContrast, beat: beat)
        let colour: SIMD3<Double> = MoireShading.encoded(
            MoireShading.colour(surface, inputs: inputs, look: look, levels: levels))
        guard state.kind == .grating else { return colour }
        return colour * MoireShading.gratingOpacity(code: code, line: line, state: state, look: look)
    }
}

/// The fragments of the grids.
@MainActor
enum MoireObservatoryCellFragment {
    /// The `main` added to a part program.
    static let cellMain: String = """

    uniform vec2 u_resolution;
    uniform vec4 u_cellOrigin;  // world position of cell (0, 0), uv.x
    uniform vec4 u_cellAcross;  // world span to the last column, 1 for the front normal
    uniform vec4 u_cellUp;      // world span to the last row
    #if MO_PROGRAM == 8
    uniform vec4 u_lineOrigin;  // the same three of v_line
    uniform vec4 u_lineAcross;
    uniform vec4 u_lineUp;
    #endif
    void main() {
        vec2 cell = floor(gl_FragCoord.xy * 64.0 / u_resolution);
        vec2 share = cell / 63.0;
        float a = 3.141592653589793 * share.x;
        float b = 1.5707963267948966 * share.y;
        v_normal = cell.x > 62.5 ? vec3(0.0) : vec3(0.6 * cos(a), sin(a), 0.8 * cos(a));
        if (u_cellAcross.w > 0.5) { v_normal = vec3(0.0, 0.0, 1.0); }
        v_toViewer = cell.y > 62.5 ? vec3(0.0) : 4.0 * vec3(0.0, sin(b), cos(b));
        v_uv = vec2(u_cellOrigin.w, 0.0);
        v_world = u_cellOrigin.xyz + u_cellAcross.xyz * share.x + u_cellUp.xyz * share.y;
    #if MO_PROGRAM == 8
        v_line = u_lineOrigin + u_lineAcross * share.x + u_lineUp * share.y;
    #endif
        mo_programMain();
    }

    """

    /// The backdrop program with the cell's centre in place of the fragment coordinate: a frame may have several pixels
    /// per cell. Nil when the text does not read the coordinate once.
    static func backdropText() -> String? {
        let source: String = MoireObservatoryShaders.programSource(classIndex: MoireProgram.backdrop.rawValue).fragment
        let pieces: [String] = source.components(separatedBy: "gl_FragCoord.xy")
        guard pieces.count == 2 else { return nil }
        let body: String = pieces.joined(separator: "(floor(gl_FragCoord.xy * 64.0 / u_resolution) + 0.5)")
        guard let start = body.range(of: "uniform vec2 u_centre;") else { return nil }
        return body.replacingCharacters(in: start, with: "uniform vec2 u_resolution;\nuniform vec2 u_centre;")
    }

    /// The fragment of `program` with its varyings as globals and the cell `main`; nil when the text does not have one
    /// `main` and one output `color`.
    static func text(_ program: MoireProgram) -> String? {
        let source: String = MoireObservatoryShaders.programSource(classIndex: program.rawValue).fragment
        var lines: [String] = []
        for line in source.components(separatedBy: "\n") {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            lines.append(trimmed.hasPrefix("in ") && trimmed.contains(" v_") ? String(trimmed.dropFirst(3)) : line)
        }
        let pieces: [String] = lines.joined(separator: "\n").components(separatedBy: "void main(")
        guard pieces.count == 2, source.components(separatedBy: "out vec4 color;").count == 2 else { return nil }
        return pieces.joined(separator: "void mo_programMain(") + cellMain
    }

    /// Writes the uniforms of the part, by the drawing's own writers, and of the cells.
    static func bind(_ program: ShaderProgram, _ cell: MoireObservatoryCell, view: MoireView) {
        let variety: MoireVariety = cell.shot.variety
        MoireObservatoryShaders.setLook(program, look: cell.look, levels: cell.levels, palette: cell.palette,
                                        variety: variety, state: cell.state)
        MoireObservatoryShaders.setState(program, state: cell.state, view: view)
        MoireObservatoryShaders.setBeat(program, look: cell.look, levels: cell.levels, variety: variety,
                                        state: cell.state, beat: cell.beat)
        let u: Float = Float(cell.code) / Float(MoirePartCodes.scale)
        program.setIfPresent("u_cellOrigin", SIMD4<Float>(SIMD3<Float>(cell.origin), u))
        program.setIfPresent("u_cellAcross", SIMD4<Float>(SIMD3<Float>(cell.across), cell.isFront ? 1 : 0))
        program.setIfPresent("u_cellUp", SIMD4<Float>(SIMD3<Float>(cell.up), 0))
        program.setIfPresent("u_lineOrigin", SIMD4<Float>(cell.lineOrigin))
        program.setIfPresent("u_lineAcross", SIMD4<Float>(cell.lineAcross))
        program.setIfPresent("u_lineUp", SIMD4<Float>(cell.lineUp))
    }
}

/// The draws of the 26 grids of part programs.
@MainActor
struct MoireObservatoryCells {
    typealias Shot = MoireObservatoryShot

    /// A frame index in the middle of a beat.
    static let beat: Int = 37

    let look: MoireLook
    /// Solved with strays, a tally and free layers; one locked layer; a forbidden star; a missing target.
    let solved: Shot
    let locked: Shot
    let forbidden: Shot
    let missing: Shot
    /// mo-010's second edit while its old stars go and while its new ones come.
    let going: Shot
    let coming: Shot

    init() throws {
        look = try MoireObservatoryLitFixture.look()
        solved = try Shot.target("mo-061")
        locked = try Shot.target("mo-041")
        forbidden = try Shot.at("mo-061", "0/0,0/0,6/2")
        missing = try Shot.at("mo-001", "0/1,0/0")
        going = try Shot.edit("mo-010", 2, frame: 4)
        coming = try Shot.edit("mo-010", 2, frame: 18)
    }

    /// A draw of `kind` `index` of `shot` with `code`, named after its class unless `name` is given.
    func cell(_ surface: MoireSurface, _ shot: Shot, _ kind: MoirePartKind, _ index: Int = 0, code: Int,
              side: MoireSide = .single, name: String? = nil) throws -> MoireObservatoryCell {
        let state: MoirePartState = try shot.part(kind, index, side: side).state
        #expect(MoireShading.surface(code: code, state: state) == surface, "\(shot.id) \(kind) \(index) code \(code)")
        return MoireObservatoryCell(name: name ?? "\(surface)", surface: surface, shot: shot, state: state, code: code,
                                    look: look, palette: shot.palette)
    }

    /// `cells` in both contrast modes.
    static func modes(_ cells: [MoireObservatoryCell]) -> [MoireObservatoryCell] {
        var out: [MoireObservatoryCell] = cells
        for var cell in cells {
            cell.isHighContrast = true
            out.append(cell)
        }
        return out
    }

    /// `cells` in all five palettes.
    static func palettes(_ cells: [MoireObservatoryCell]) -> [MoireObservatoryCell] {
        var out: [MoireObservatoryCell] = []
        for cell in cells {
            for palette in MoirePalette.allCases {
                var copy: MoireObservatoryCell = cell
                copy.palette = palette
                out.append(copy)
            }
        }
        return out
    }

    /// Every draw.
    func all() throws -> [MoireObservatoryCell] {
        try sky() + structure() + console() + stars() + verdicts() + gratings()
    }

    /// The front of the board over a lit star, the same place on its back, and the fringe over the whole board and
    /// beyond it, at rest and in the middle of an edit.
    private func sky() throws -> [MoireObservatoryCell] {
        var star: MoireObservatoryCell = try cell(.sky, solved, .board, code: 0)
        let point: MoirePoint = try #require(solved.level.targets.first)
        star.origin = SIMD3<Double>(Double(point.x) - star.state.halfSize.x, Double(point.y) - star.state.halfSize.y, 0)
        var behind: MoireObservatoryCell = star
        behind.origin.z = -0.05
        var fringes: [MoireObservatoryCell] = []
        for shot in [solved, try Shot.edit("mo-010", 2, frame: 9)] {
            var fringe: MoireObservatoryCell = try cell(.sky, shot, .board, code: 0, name: "fringe")
            let reach: SIMD2<Double> = fringe.state.halfSize + SIMD2<Double>(repeating: 1)
            fringe.isFront = true
            fringe.origin = SIMD3<Double>(-reach.x, -reach.y, 0)
            fringe.across = SIMD3<Double>(2 * reach.x, 0, 0)
            fringe.up = SIMD3<Double>(0, 2 * reach.y, 0)
            fringes.append(fringe)
        }
        return Self.modes(Self.palettes([star]) + [behind] + fringes)
    }

    /// Console, frame, marks and posts.
    private func structure() throws -> [MoireObservatoryCell] {
        var cells: [MoireObservatoryCell] = [
            try cell(.console, solved, .board, code: 1), try cell(.console, solved, .board, code: 2),
            try cell(.frame, solved, .frame, code: 0), try cell(.ring, solved, .marks, code: 0),
            try cell(.redMark, solved, .marks, code: 1),
        ]
        for count in 0...solved.level.layerCount { cells.append(try cell(.post, solved, .field, code: count)) }
        return Self.modes(cells)
    }

    /// The dials and the tally.
    private func console() throws -> [MoireObservatoryCell] {
        let free: MoirePartState = try locked.part(.dial, 0).state
        #expect(free.raisedRotation == locked.setting.rotations[0], "rotation sectors have the codes 0 … 7")
        #expect(free.raisedOffset == 9 + locked.setting.offsets[0], "offset sectors have the codes from 9")
        let low: Int = (free.raisedRotation + 1) % 8
        return Self.modes([
            try cell(.consoleGlyph, locked, .dial, 0, code: 8), try cell(.consoleGlyph, locked, .dial, 2, code: 15),
            try cell(.raised, locked, .dial, 0, code: free.raisedRotation),
            try cell(.raised, locked, .dial, 0, code: free.raisedOffset),
            try cell(.sector, locked, .dial, 0, code: low),
            try cell(.lockBall, locked, .dial, 0, code: 16), try cell(.lockCube, locked, .dial, 1, code: 16),
            try cell(.freePip, solved, .tally, code: 0), try cell(.usedPip, solved, .tally, code: 1),
            try cell(.diamond, solved, .tally, code: 2),
        ])
    }

    /// Masts and caps at rest, on a beat, and with the shares of an edit.
    private func stars() throws -> [MoireObservatoryCell] {
        let classes: [MoireSurface] = [.mast, .star, .stray, .fault]
        var cells: [MoireObservatoryCell] = []
        for (code, surface) in classes.enumerated() {
            cells.append(try cell(surface, solved, .stars, code: code))
            cells.append(try cell(surface, coming, .stars, code: code + 4, side: .upper))
        }
        // The stars of the lower setting while they go; an edit whose lower setting has no star leaves this out.
        if let going = try? going.part(.stars, side: .lower).state {
            #expect(going.share > 0 && going.share < 1, "the old stars are going: \(going.share)")
            cells.append(try cell(.star, self.going, .stars, code: 5, side: .lower))
        }
        var beating: MoireObservatoryCell = try cell(.star, solved, .stars, code: 1)
        let share: Double = try coming.part(.stars, side: .upper).state.share
        #expect(share > 0 && share < 1, "the new stars are coming: \(share)")
        beating.beat = Self.beat
        return Self.modes(cells) + Self.palettes([beating])
    }

    /// Rods and hoops at rest, and rods while they come.
    private func verdicts() throws -> [MoireObservatoryCell] {
        #expect(try solved.part(.verdict).state.verdict == .rods)
        return Self.modes([
            try cell(.rod, solved, .verdict, code: 0), try cell(.rod, coming, .verdict, code: 0, side: .upper),
            try cell(.hoop, missing, .verdict, code: 0), try cell(.redHoop, forbidden, .verdict, code: 0),
        ])
    }

    /// Bars along their length on two beats, balls and tags; the soft edges of both over the line values.
    private func gratings() throws -> [MoireObservatoryCell] {
        var cells: [MoireObservatoryCell] = [
            try cell(.ball, solved, .grating, 0, code: 1), try cell(.tag, solved, .grating, 1, code: 2),
        ]
        for beat in [0, Self.beat] {
            for layer in 0..<solved.level.layerCount {
                var bar: MoireObservatoryCell = try cell(.bar, solved, .grating, layer, code: 0)
                bar.beat = beat
                bar.lineOrigin.w = -0.6
                bar.lineAcross.w = 1.2
                cells.append(bar)
            }
        }
        let shots: [(shot: Shot, side: MoireSide)] = [(solved, .single), (coming, .upper), (coming, .lower)]
        for (shot, side) in shots {
            for code in 0...1 {
                var edge: MoireObservatoryCell = try cell(code == 0 ? .bar : .ball, shot, .grating, 1, code: code,
                                                          side: side, name: "edge")
                edge.lineOrigin = SIMD4<Double>(-0.35, code == 0 ? 0 : 0.02, 0.004, 0)
                edge.lineAcross.x = 0.7
                edge.lineUp.z = 0.396
                cells.append(edge)
            }
        }
        return Self.modes(cells)
    }
}

// MARK: - The twin's picture

/// The whole frame of a scene at rest as the CPU twin draws it: the opaque footprint, then the gratings far to near,
/// blended after the encode and rounded to bytes as the frame buffer does.
@MainActor
struct MoireObservatoryTwinPicture {
    let size: Int
    /// The encoded colours, rows top down.
    private(set) var pixels: [SIMD3<Double>] = []
    /// Whether an outline runs so near that the GPU may choose the other side: another shape or a turned normal in a
    /// neighbour pixel, or the end of a bar within 2 pixels.
    private(set) var isEdge: [Bool]

    /// The picture of `shot` at rest at `size` × `size` pixels, beat 0.
    init(_ shot: MoireObservatoryShot, look: MoireLook, size: Int) throws {
        let snapshot: MoireSceneSnapshot = try shot.snapshot(tier: look.tier)
        let view: MoireView = MoireView(snapshot: snapshot, width: size, height: size)
        let footprint: MoireFootprint = try MoireFootprint(snapshot: snapshot, level: shot.level, look: look,
                                                           view: view)
        let matrix: Mat4 = view.camera.viewProjection(aspect: 1)
        let eye: Vec3 = view.camera.eye
        self.size = size
        isEdge = [Bool](repeating: false, count: size * size)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(snapshot.boundsCentre, viewProjection: matrix,
                                                              width: size, height: size)
        let half: Double = Double(RadialBackdropFrame.halfDiagonal(width: size, height: size))
        var near: [Double] = []
        for (p, sample) in footprint.samples.enumerated() {
            guard sample.shape >= 0 else {
                let x: Double = Double(p % size) + 0.5 - Double(centre.x)
                let y: Double = Double(size - 1 - p / size) + 0.5 - Double(centre.y)
                pixels.append(MoireShading.encoded(MoireShading.backdropColour(
                    q: (x * x + y * y).squareRoot() / half, look: look, palette: shot.palette,
                    increasedContrast: false)))
                near.append(0)
                continue
            }
            let shape: MoireFootprint.Shape = footprint.shapes[sample.shape]
            let position: SIMD3<Double> = Self.vector(sample.position)
            let normal: SIMD3<Double> = Self.vector(sample.normal)
            let length: Double = (normal * normal).sum().squareRoot()
            let inputs: MoireShadeInputs = MoireObservatoryCell.inputs(
                normal: length > 0 ? normal / length : normal, toViewer: Self.vector(eye) - position, world: position,
                line: .zero, code: shape.code, state: shape.state, shot: shot, look: look, palette: shot.palette,
                isHighContrast: false, beat: 0)
            pixels.append(MoireShading.encoded(MoireShading.colour(
                shape.surface, inputs: inputs, look: look, levels: look.levels(increasedContrast: false))))
            near.append(1 / (matrix * Vec4(sample.position, 1)).w)
        }
        for p in 0..<pixels.count { pixels[p] = Self.stored(pixels[p]) }
        markOutlines(footprint)
        let kept: Set<MoirePoint> = MoirePartCodes.kept(level: shot.level, lower: snapshot.setting,
                                                        upper: snapshot.setting)
        for slot in MoirePartCodes.gratingOrder(level: shot.level, eye: eye, change: nil) {
            for part in snapshot.parts where part.kind == .grating && part.index == slot.layer {
                let mesh: Mesh = try MoirePartCodes.coded(part, snapshot: snapshot, level: shot.level, kept: kept)
                blend(mesh, state: MoirePartState(part: part, snapshot: snapshot, level: shot.level), shot: shot,
                      look: look, view: view, matrix: matrix, near: near)
            }
        }
    }

    /// `v` as a SIMD vector.
    static func vector(_ v: Vec3) -> SIMD3<Double> { SIMD3<Double>(v.x, v.y, v.z) }

    /// `colour` as the frame buffer holds it, in steps of 1/255.
    static func stored(_ colour: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(Double(ParityGrid.byte(colour.x)), Double(ParityGrid.byte(colour.y)),
                      Double(ParityGrid.byte(colour.z))) / 255
    }

    /// Marks both sides of every outline between shapes and of every crease within one.
    private mutating func markOutlines(_ footprint: MoireFootprint) {
        for y in 0..<size {
            for x in 0..<size {
                let p: Int = y * size + x
                for q in [x + 1 < size ? p + 1 : p, y + 1 < size ? p + size : p] where q != p {
                    let a: MoireFootprint.Sample = footprint.samples[p]
                    let b: MoireFootprint.Sample = footprint.samples[q]
                    let turn: SIMD3<Double> = Self.vector(a.normal) - Self.vector(b.normal)
                    if a.shape != b.shape || (turn * turn).sum() > 0.0025 {
                        isEdge[p] = true
                        isEdge[q] = true
                    }
                }
            }
        }
    }

    /// Blends the bars, then the balls of one grating: faces towards the eye, in front of the opaque picture, one
    /// fragment per pixel of a solid. Its tag is part of the footprint already.
    private mutating func blend(_ mesh: Mesh, state: MoirePartState, shot: MoireObservatoryShot, look: MoireLook,
                                view: MoireView, matrix: Mat4, near: [Double]) {
        let levels: MoireLevels = look.levels(increasedContrast: false)
        var lines: [SIMD4<Double>] = []
        var points: [SIMD3<Double>] = []
        var codes: [Int] = []
        for (vertex, position) in mesh.positions.enumerated() {
            let code: Int = VertexCode.code(uvx: mesh.uvs[vertex].x, scale: MoirePartCodes.scale)
            codes.append(code)
            lines.append(MoireShading.lineValues(position, code: code, state: state, view: view, look: look))
            let moved: Vec3 = MoireShading.moved(position, code: code, state: state, view: view, look: look)
            let clip: Vec4 = matrix * Vec4(moved, 1)
            let x: Double = (clip.x / clip.w * 0.5 + 0.5) * Double(size)
            let y: Double = (0.5 - clip.y / clip.w * 0.5) * Double(size)
            points.append(SIMD3<Double>(x, y, 1 / clip.w))
            // Every corner of a bar stands at one of its ends.
            if code == 0 { markSquare(x, y) }
        }
        for wanted in 0...1 {
            var isDrawn: [Bool] = [Bool](repeating: false, count: size * size)
            for t in 0..<mesh.triangleCount {
                let corners: [Int] = [Int(mesh.indices[3 * t]), Int(mesh.indices[3 * t + 1]),
                                      Int(mesh.indices[3 * t + 2])]
                guard codes[corners[0]] == wanted else { continue }
                Self.fill(corners.map { points[$0] }, size: size) { p, weights, depth in
                    guard !isDrawn[p], depth > near[p] else { return }
                    var line: SIMD4<Double> = .zero
                    for c in 0..<3 { line += lines[corners[c]] * weights[c] }
                    let opacity: Double = MoireShading.gratingOpacity(code: wanted, line: line, state: state,
                                                                      look: look)
                    guard opacity > 0 else { return }
                    isDrawn[p] = true
                    let inputs: MoireShadeInputs = MoireObservatoryCell.inputs(
                        normal: .zero, toViewer: .zero, world: .zero, line: line, code: wanted, state: state,
                        shot: shot, look: look, palette: shot.palette, isHighContrast: false, beat: 0)
                    let colour: SIMD3<Double> = MoireShading.encoded(MoireShading.colour(
                        wanted == 0 ? .bar : .ball, inputs: inputs, look: look, levels: levels))
                    pixels[p] = Self.stored(colour * opacity + pixels[p] * (1 - opacity))
                }
            }
        }
    }

    /// Marks the pixels within 2 of (`x`, `y`).
    private mutating func markSquare(_ x: Double, _ y: Double) {
        let column: Int = Int(x.rounded(.down))
        let row: Int = Int(y.rounded(.down))
        for j in max(0, row - 2)...max(0, min(size - 1, row + 2)) {
            for i in max(0, column - 2)...max(0, min(size - 1, column + 2)) { isEdge[j * size + i] = true }
        }
    }

    /// Calls `visit` for every pixel centre inside a triangle that faces the eye, with the perspective-correct weights
    /// of its corners and 1 ÷ clip w. Corners are (pixels from the left, pixels from the top, 1 ÷ clip w).
    static func fill(_ corners: [SIMD3<Double>], size: Int,
                     visit: (_ p: Int, _ weights: SIMD3<Double>, _ near: Double) -> Void) {
        let a: SIMD3<Double> = corners[0]
        let b: SIMD3<Double> = corners[1]
        let c: SIMD3<Double> = corners[2]
        // Rows run down, so a face towards the eye has a negative area.
        let area: Double = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        guard area < -1e-12 else { return }
        let left: Int = max(0, Int(min(a.x, min(b.x, c.x)).rounded(.down)))
        let right: Int = min(size - 1, Int(max(a.x, max(b.x, c.x)).rounded(.up)))
        let top: Int = max(0, Int(min(a.y, min(b.y, c.y)).rounded(.down)))
        let bottom: Int = min(size - 1, Int(max(a.y, max(b.y, c.y)).rounded(.up)))
        guard left <= right, top <= bottom else { return }
        for y in top...bottom {
            let py: Double = Double(y) + 0.5
            for x in left...right {
                let px: Double = Double(x) + 0.5
                let u: Double = ((b.x - px) * (c.y - py) - (b.y - py) * (c.x - px)) / area
                let v: Double = ((c.x - px) * (a.y - py) - (c.y - py) * (a.x - px)) / area
                guard u >= 0, v >= 0, u + v <= 1 else { continue }
                let raw: SIMD3<Double> = SIMD3<Double>(u * a.z, v * b.z, (1 - u - v) * c.z)
                let near: Double = raw.sum()
                visit(y * size + x, raw / near, near)
            }
        }
    }
}

// MARK: - Scenes

/// Builds every program once and counts its active uniform vectors; draws nothing.
@MainActor
final class MoireObservatoryProgramScene: RenderScene {
    /// The uniform vectors per program, `u_mvp` left out.
    private(set) var vectors: [MoireProgram: Int] = [:]
    /// The build failures, one text per program.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for program in MoireProgram.allCases {
            let source: LitProgramSource = MoireObservatoryShaders.programSource(classIndex: program.rawValue)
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

/// Draws one mesh through the vertex stage of its program, in white or with a given fragment.
@MainActor
final class MoireObservatoryPieceScene: RenderScene {
    /// A piece: compiled vertices with their codes, the state, look and view.
    struct Piece {
        let mesh: Mesh
        let shot: MoireObservatoryShot
        let state: MoirePartState
        let look: MoireLook
        let camera: OrbitCamera

        var program: Int { MoireProgram(kind: state.kind).rawValue }
    }

    /// Covers every fragment of a piece in opaque white; the outputs of the vertex stage stay unread.
    static let white: String = "precision highp float;\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n"

    var piece: Piece? {
        didSet {
            guard let piece else { return }
            parts.update([LitPart(key: 0, mesh: piece.mesh, programClass: piece.program)])
        }
    }

    private let parts: LitPartDrawing<Int>

    /// `fragment` nil keeps each program's own; `isTranslucent` culls the faces that turn away and blends.
    init(fragment: String? = white, isTranslucent: Bool = false) {
        parts = LitPartDrawing<Int>(label: "mo-piece") { (index: Int) -> LitProgramSource in
            let source: LitProgramSource = MoireObservatoryShaders.programSource(classIndex: index)
            guard let fragment else { return source }
            return LitProgramSource(vertex: source.vertex, fragment: fragment, vertexName: source.vertexName,
                                    fragmentName: "mo-piece.frag")
        }
        if isTranslucent { parts.translucentClasses = Set(MoireProgram.allCases.map { $0.rawValue }) }
    }

    func setup(_ context: RenderContext) throws { parts.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let piece else { return }
        let camera: LitCameraFrame = LitProgramUniforms.frame(piece.camera, width: context.pixelWidth,
                                                              height: context.pixelHeight)
        let view: MoireView = MoireView(camera: piece.camera, width: context.pixelWidth, height: context.pixelHeight)
        let levels: MoireLevels = piece.look.levels(increasedContrast: false)
        try parts.draw(context: context, order: [piece.program]) { _, _, program in
            LitProgramUniforms.setCamera(program, mvp: camera.mvp, eye: camera.eye)
            MoireObservatoryShaders.setLook(program, look: piece.look, levels: levels, palette: piece.shot.palette,
                                            variety: piece.shot.variety, state: piece.state)
            MoireObservatoryShaders.setState(program, state: piece.state, view: view)
            MoireObservatoryShaders.setBeat(program, look: piece.look, levels: levels, variety: piece.shot.variety,
                                            state: piece.state, beat: 0)
        }
    }

    func teardown(_ context: RenderContext) { parts.release() }
}

// MARK: - The parity suite

/// The parity, vertex, budget, composite and line tests (see the file header).
///
/// Cost: 123 grids of 64 × 64, 18 pieces at two sizes, one frame of 256 × 256 and 32 of 128 × 128.
/// Deterministic on one runtime.
@Suite(.serialized) @MainActor struct MoireObservatoryLookParityTests {
    typealias Fixture = MoireObservatoryLitFixture
    typealias Shot = MoireObservatoryShot

    /// Cells per side, 64.
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin · 255).
    static let toleranceBytes: Int = 2
    /// The largest uniform vectors per program, 0 … 9, without `u_mvp`, and the limit of any program.
    static let mostVectors: [Int] = [20, 8, 11, 8, 12, 14, 8, 10, 15, 5]
    static let uniformLimit: Int = 32
    /// The largest mean distance of two outlines, pixels.
    static let outlineTolerance: Double = 0.5
    /// The most settled pixels of the composite that may differ: outlines too thin for the footprint's neighbours.
    static let mostStray: Int = 4
    /// The largest share of all pixels that may differ at outlines.
    static let mostEdge: Double = 0.01
    /// The line of `lineStaysCalm`: its width in pixels, the shifts of one pixel, and the largest spread of its light.
    static let linePixels: Double = 0.55
    static let lineShifts: Int = 16
    static let lineSpread: Double = 0.12
    static let lineSize: Int = 128

    // MARK: Surfaces

    /// 24 classes, edge, fringe and five backdrops.
    @Test func surfacesMatchTheTwin() throws {
        let cells: [MoireObservatoryCell] = try MoireObservatoryCells().all()
        for surface in MoireSurface.allCases {
            #expect(cells.contains { $0.name == "\(surface)" }, "\(surface): no cell")
        }
        var texts: [MoireProgram: String] = [:]
        for program in Set(cells.map { $0.program }) {
            let text: String = try #require(MoireObservatoryCellFragment.text(program),
                                                "\(program): one main and output")
            texts[program] = text
        }
        let view: MoireView = MoireView(snapshot: try Shot.target("mo-061").snapshot(), width: Self.grid,
                                        height: Self.grid)
        var worst: [String: Int] = [:]
        var problems: [String] = []
        let leaked: Int = try ParityRun.draw(cells, side: Self.grid, scene: { (cell: MoireObservatoryCell) in
            ParityScene(fragment: texts[cell.program] ?? "", name: "mo-\(cell.name)") { program in
                MoireObservatoryCellFragment.bind(program, cell, view: view)
            }
        }, inspect: { (cell: MoireObservatoryCell, frame: ParityFrame) in
            let label: String = "\(cell.name) code \(cell.code) \(cell.palette)\(cell.isHighContrast ? " high" : "")"
            Self.compare(frame, name: cell.name, label: label, worst: &worst, problems: &problems) { cx, cy in
                cell.expected(cx, cy)
            }
        })
        #expect(leaked == 0, "\(leaked) leaked GPU objects")
        try Self.backdrops(&worst, &problems)
        for name in worst.keys.sorted() { print("PROBE look-parity \(name) \(worst[name] ?? -1)") }
        #expect(worst.count == 31, "31 grids, not \(worst.count)")
        #expect(problems.isEmpty, "\(problems.count) problems: \(problems.prefix(12))")
    }

    /// Compares one frame with the twin and keeps the grid's worst value.
    static func compare(_ frame: ParityFrame, name: String, label: String, worst: inout [String: Int],
                        problems: inout [String], expected: (Int, Int) -> SIMD3<Double>) {
        let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
            expected: ParityGrid.expectedTable(grid: grid, expected), tolerance: toleranceBytes, name: label,
            probe: name, issues: frame.issues, log: { _ in })
        if let value = result.worst { worst[name] = max(worst[name] ?? 0, value) }
        problems += result.problems
    }

    /// The backdrop program in five palettes and black, the centre in the lower left corner of the 64 × 64 cells.
    static func backdrops(_ worst: inout [String: Int], _ problems: inout [String]) throws {
        let text: String = try #require(MoireObservatoryCellFragment.backdropText(),
                                        "the backdrop reads one coordinate")
        let look: MoireLook = try Fixture.look()
        var items: [(palette: MoirePalette, isHighContrast: Bool)] = []
        for palette in MoirePalette.allCases { items += [(palette, false), (palette, true)] }
        var found: [String: Int] = [:]
        var issues: [String] = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: { item in
            ParityScene(fragment: text, name: "mo-backdrop") { program in
                MoireObservatoryShaders.setBackdrop(program, look: look, palette: item.palette,
                                                    increasedContrast: item.isHighContrast,
                                                    centre: SIMD2<Float>(0, 0), halfDiagonal: Float(grid))
            }
        }, inspect: { item, frame in
            let name: String = "backdrop-\(item.palette.rawValue)"
            compare(frame, name: name, label: name, worst: &found, problems: &issues) { cx, cy in
                let x: Double = Double(cx) + 0.5
                let y: Double = Double(cy) + 0.5
                return MoireShading.encoded(MoireShading.backdropColour(
                    q: (x * x + y * y).squareRoot() / Double(grid), look: look, palette: item.palette,
                    increasedContrast: item.isHighContrast))
            }
        })
        #expect(leaked == 0, "\(leaked) leaked GPU objects")
        worst.merge(found) { first, _ in first }
        problems += issues
    }

    // MARK: Uniforms

    /// The linked programs against the budget of GLSL ES 3.00's least fragment limit.
    @Test func uniformVectorsFit() throws {
        let scene: MoireObservatoryProgramScene = MoireObservatoryProgramScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Fixture.frame(host, size: Self.grid)
        Fixture.finish(host, "programs")
        #expect(scene.failures.isEmpty, "\(scene.failures)")
        for program in MoireProgram.allCases {
            let count: Int = try #require(scene.vectors[program], "\(program) was not built")
            print("PROBE uniform-vectors \(program) \(count)")
            #expect(count > 0 && count <= Self.mostVectors[program.rawValue], "\(program): \(count) vectors")
            #expect(count < Self.uniformLimit, "\(program): \(count) vectors")
        }
    }

    // MARK: Vertices

    /// A piece to compare: one code of one part.
    struct Piece {
        let name: String
        let shot: Shot
        let kind: MoirePartKind
        var index: Int = 0
        let code: Int
        var side: MoireSide = .single
    }

    /// Marks, tooth, mast, caps, hoop and gratings at rest and in two edits.
    static func pieces() throws -> [Piece] {
        let dense: Shot = try Shot.target("mo-082")
        let turned: Shot = try Shot.edit("mo-082", 1, frame: 9)
        let slid: Shot = try Shot.edit("mo-082", 2, frame: 9)
        let change: MoireChange? = MoireChange(level: dense.level, from: turned.setting, to: turned.goal)
        #expect(change?.turn != 0 && change?.slide == 0, "mo-082's first edit turns a lattice")
        let other: MoireChange? = MoireChange(level: dense.level, from: slid.setting, to: slid.goal)
        #expect(other?.turn == 0 && other?.slide != 0, "mo-082's second edit slides one")
        var pieces: [Piece] = [
            Piece(name: "ring", shot: dense, kind: .marks, code: 0),
            Piece(name: "square", shot: dense, kind: .marks, code: 1),
            Piece(name: "tooth", shot: dense, kind: .dial, code: try dense.part(.dial).state.raisedOffset),
            Piece(name: "mast", shot: dense, kind: .stars, code: 0),
            Piece(name: "star", shot: dense, kind: .stars, code: 1),
            Piece(name: "stray", shot: try Shot.start("mo-004"), kind: .stars, code: 2),
            Piece(name: "fault", shot: try Shot.at("mo-061", "0/0,0/0,6/2"), kind: .stars, code: 3),
            Piece(name: "bar", shot: dense, kind: .grating, code: 0),
            Piece(name: "ball", shot: dense, kind: .grating, code: 1),
        ]
        for (name, shot) in [(name: "turned", shot: turned), (name: "slid", shot: slid)] {
            let layer: Int = try #require(MoireChange(level: shot.level, from: shot.setting, to: shot.goal)).layer
            for side in [MoireSide.lower, .upper] {
                for code in 0...1 {
                    pieces.append(Piece(name: "\(name)-\(code == 0 ? "bar" : "ball")-\(side)", shot: shot,
                                        kind: .grating, index: layer, code: code, side: side))
                }
            }
        }
        // A hoop on its way: from a setting without a target star to the solved one.
        var hoop: Shot = try Shot.at("mo-001", "0/1,0/0")
        hoop.edit = Shot.Edit(to: hoop.entry.target, frame: 3, length: 22)
        for side in [MoireSide.lower, .upper] where try hoop.part(.verdict, side: side).state.verdict == .roundHoop {
            pieces.append(Piece(name: "hoop", shot: hoop, kind: .verdict, code: 0, side: side))
        }
        #expect(pieces.contains { $0.name == "hoop" }, "a hoop is compared")
        return pieces
    }

    /// The triangles of `mesh` whose vertices carry `code`; the whole mesh for a kind without codes.
    static func piece(_ mesh: Mesh, code: Int, kind: MoirePartKind) -> Mesh {
        guard kind != .verdict else { return mesh }
        let wanted: [Int] = (0..<mesh.triangleCount).filter { t in
            VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[3 * t])].x, scale: MoirePartCodes.scale) == code
        }
        return mesh.subMesh(triangles: wanted)
    }

    /// The outline of every piece on both sizes, and the balls once more with the faces that turn away left out.
    @Test func verticesMatchTheTwin() throws {
        let look: MoireLook = try Fixture.look()
        let scenes: [(name: String, scene: MoireObservatoryPieceScene)] = [
            (name: "", scene: MoireObservatoryPieceScene()),
            (name: "-culled", scene: MoireObservatoryPieceScene(isTranslucent: true)),
        ]
        let pieces: [Piece] = try Self.pieces()
        for (suffix, scene) in scenes {
            let host: RenderHost = try RenderHost(scene: scene)
            for item in pieces where suffix.isEmpty || (item.kind == .grating && item.code == 1) {
                let made: (part: MoireScenePart, snapshot: MoireSceneSnapshot, state: MoirePartState) =
                    try item.shot.part(item.kind, item.index, side: item.side)
                let kept: Set<MoirePoint> = MoirePartCodes.kept(level: item.shot.level, lower: made.snapshot.setting,
                                                                upper: made.snapshot.setting)
                let coded: Mesh = try MoirePartCodes.coded(made.part, snapshot: made.snapshot, level: item.shot.level,
                                                           kept: kept)
                let source: Mesh = Self.piece(coded, code: item.code, kind: item.kind)
                #expect(source.triangleCount > 0, "\(item.name): no triangle")
                for size in [Fixture.size, Fixture.measureSize] {
                    let view: MoireView = MoireView(snapshot: made.snapshot, width: size, height: size)
                    var twin: Mesh = source
                    // Vertices of other codes stay where they are; no triangle of the piece uses them.
                    for i in Set(source.indices) {
                        twin.positions[Int(i)] = MoireShading.moved(source.positions[Int(i)], code: item.code,
                                                                    state: made.state, view: view, look: look)
                    }
                    scene.piece = MoireObservatoryPieceScene.Piece(mesh: source, shot: item.shot, state: made.state,
                                                                   look: look, camera: view.camera)
                    let image: StillImage = try Fixture.frame(host, size: size)
                    Self.expectAlike(image, twin, view, "\(item.name)\(suffix) \(size)")
                }
            }
            Fixture.finish(host, "pieces\(suffix)")
        }
        try Self.expectDiscsFaceTheViewer(look)
    }

    /// Compares the white pixels of `image` with the pixel centres inside `twin`.
    static func expectAlike(_ image: StillImage, _ twin: Mesh, _ view: MoireView, _ label: String) {
        let mask: ProjectedCoverage = ProjectedCoverage.mask(
            [twin], viewProjection: view.camera.viewProjection(aspect: 1), size: view.width)
        var drawn: [Bool] = [Bool](repeating: false, count: mask.cells.count)
        let around: ProjectedCoverage = mask.dilated(radius: 1)
        let inside: ProjectedCoverage = mask.eroded(radius: 1)
        var different: Int = 0
        var away: Int = 0
        for p in 0..<drawn.count {
            drawn[p] = image.rgba[p * 4] > 127
            guard drawn[p] != mask.cells[p] else { continue }
            different += 1
            if drawn[p] ? !around.cells[p] : inside.cells[p] { away += 1 }
        }
        let outline: Int = mask.count - inside.count
        let mean: Double = Double(different) / Double(max(outline, 1))
        print("PROBE vertex-parity \(label) \(different) of \(outline) away \(away)")
        #expect(mask.count > 0, "\(label): the twin covers nothing")
        #expect(mean <= outlineTolerance, "\(label): outlines \(mean) px apart in the mean")
        #expect(away == 0, "\(label): \(away) pixels differ away from the twin's outline")
    }

    /// On the twin: the front half of each flattened ball turns to the viewer, the rear half away.
    static func expectDiscsFaceTheViewer(_ look: MoireLook) throws {
        let shot: Shot = try Shot.target("mo-082")
        let made: (part: MoireScenePart, snapshot: MoireSceneSnapshot, state: MoirePartState) = try shot.part(.grating)
        let mesh: Mesh = piece(try MoirePartCodes.coded(made.part, snapshot: made.snapshot, level: shot.level,
                                                        kept: []), code: 1, kind: .grating)
        let view: MoireView = MoireView(snapshot: made.snapshot, width: Fixture.size, height: Fixture.size)
        let matrix: Mat4 = view.camera.viewProjection(aspect: 1)
        var wrong: Int = 0
        var front: Int = 0
        for t in 0..<mesh.triangleCount {
            var points: [SIMD2<Double>] = []
            var up: Double = 0
            for c in 0..<3 {
                let i: Int = Int(mesh.indices[3 * t + c])
                let moved: Vec3 = MoireShading.moved(mesh.positions[i], code: 1, state: made.state, view: view,
                                                     look: look)
                let clip: Vec4 = matrix * Vec4(moved, 1)
                points.append(SIMD2<Double>(clip.x / clip.w, clip.y / clip.w))
                up += mesh.normals[i].z
            }
            let a: SIMD2<Double> = points[1] - points[0]
            let b: SIMD2<Double> = points[2] - points[0]
            let area: Double = a.x * b.y - a.y * b.x
            guard abs(area) > 1e-9, abs(up) > 1e-6 else { continue }
            if up > 0 { front += 1 }
            if (area > 0) != (up > 0) { wrong += 1 }
        }
        #expect(front > 0 && wrong == 0, "\(wrong) triangles of a flat ball turn the wrong way, \(front) in front")
    }

    // MARK: Composite

    /// mo-041's target, before the glow.
    @Test func compositeMatchesTheTwin() throws {
        let look: MoireLook = try Fixture.look()
        let shot: Shot = try Shot.target("mo-041")
        let image: StillImage = try Fixture.plain(shot, look: look)
        let twin: MoireObservatoryTwinPicture = try MoireObservatoryTwinPicture(shot, look: look, size: Fixture.size)
        var worst: Int = 0
        var stray: Int = 0
        var edges: Int = 0
        var settled: Int = 0
        var first: String = ""
        for p in 0..<twin.pixels.count {
            var difference: Int = 0
            for c in 0..<3 {
                difference = max(difference, abs(Int(image.rgba[p * 4 + c]) - ParityGrid.byte(twin.pixels[p][c])))
            }
            let isWrong: Bool = difference > Self.toleranceBytes
            if twin.isEdge[p] {
                if isWrong { edges += 1 }
                continue
            }
            settled += 1
            if isWrong {
                stray += 1
                if first.isEmpty { first = "\(p % Fixture.size), \(p / Fixture.size): \(difference)" }
            } else {
                worst = max(worst, difference)
            }
        }
        print("PROBE composite mo-041 worst \(worst) settled \(settled) stray \(stray) edges \(edges)")
        #expect(settled > twin.pixels.count / 2, "most pixels lie away from outlines: \(settled)")
        #expect(stray <= Self.mostStray, "\(stray) settled pixels are off, the first at \(first)")
        #expect(Double(edges) <= Self.mostEdge * Double(twin.pixels.count), "\(edges) pixels at outlines are off")
    }

    // MARK: Line

    /// (largest − least) ÷ mean of the summed encoded light of one bar over 16 shifts across it.
    static func spread(_ scene: MoireObservatoryPieceScene, _ name: String) throws -> Double {
        let look: MoireLook = try Fixture.look()
        // Rotation 0 has the normal (1, 0): bars parallel to the pixel columns, the worst case for a thin line.
        let shot: Shot = try Shot.at("mo-001", "0/0,0/0")
        let made: (part: MoireScenePart, snapshot: MoireSceneSnapshot, state: MoirePartState) = try shot.part(.grating)
        #expect(made.state.normal == SIMD2<Double>(1, 0), "the bars stand upright")
        let coded: Mesh = try MoirePartCodes.coded(made.part, snapshot: made.snapshot, level: shot.level, kept: [])
        let bars: Mesh = piece(coded, code: 0, kind: .grating)
        // The first bar alone.
        let line: Double = (bars.positions[Int(try #require(bars.indices.first))].x + made.state.halfSize.x).rounded()
        let bar: Mesh = bars.subMesh(triangles: (0..<bars.triangleCount).filter { t in
            (bars.positions[Int(bars.indices[3 * t])].x + made.state.halfSize.x).rounded() == line
        })
        #expect(bar.triangleCount > 0 && bar.triangleCount < bars.triangleCount, "one of several bars")
        // A straight view at the distance where the bar is 0.55 pixels wide.
        let unit: Double = MoireShading.barWidth / linePixels
        var camera: OrbitCamera = OrbitCamera(target: Vec3(line - made.state.halfSize.x, 0, MoireShading.planeBase))
        camera.distance = unit * MoireView(camera: camera, width: lineSize, height: lineSize).focal
        let host: RenderHost = try RenderHost(scene: scene)
        var sums: [Double] = []
        for shift in 0..<lineShifts {
            var moved: OrbitCamera = camera
            moved.target.x += unit * Double(shift) / Double(lineShifts)
            let view: MoireView = MoireView(camera: moved, width: lineSize, height: lineSize)
            #expect(abs(view.unitsPerPixel(at: camera.target, nx: 1, ny: 0) - unit) < 1e-6, "0.55 px")
            scene.piece = MoireObservatoryPieceScene.Piece(mesh: bar, shot: shot, state: made.state, look: look,
                                                           camera: moved)
            let image: StillImage = try Fixture.frame(host, size: lineSize)
            var sum: Double = 0
            for p in 0..<(lineSize * lineSize) {
                for c in 0..<3 { sum += Double(image.rgba[p * 4 + c]) }
            }
            sums.append(sum)
        }
        Fixture.finish(host, name)
        let mean: Double = sums.reduce(0, +) / Double(sums.count)
        try #require(mean > 0, "\(name): the bar is seen")
        let spread: Double = ((sums.max() ?? 0) - (sums.min() ?? 0)) / mean
        print("PROBE line \(name) \(Fixture.text(spread))")
        return spread
    }

    /// The drawn bar keeps its light; the compiled bar without width rule and soft edge does not.
    @Test func lineStaysCalm() throws {
        let calm: Double = try Self.spread(MoireObservatoryPieceScene(fragment: nil, isTranslucent: true), "soft")
        #expect(calm <= Self.lineSpread, "the light of the line varies by \(calm)")
        let hard: String = """
        precision highp float;
        in vec4 v_line;
        out vec4 color;
        void main() {
            color = abs(v_line.x) < \(GLSLLiteral.float(MoireShading.barWidth / 2)) ? vec4(1.0) : vec4(0.0);
        }

        """
        let control: Double = try Self.spread(MoireObservatoryPieceScene(fragment: hard, isTranslucent: true), "hard")
        #expect(control > Self.lineSpread, "the control flickers: \(control)")
    }
}
#endif
