// StandingWaveGardenLookParityTests — feature R03-G10-05 T-R03G1005-010 (agent D) (FR-R03G1005-001, 002, 003, 006,
// 007, 008; SC-R03G1005-001; US1; research D3, D4, D5, D6; contracts/look.md). The GLSL shading of
// `StandingWaveGardenShaders` equals its CPU twin `GardenShading` within 2/255 per channel, on a 64 × 64 grid per case
// through the shared `ParityRun.draw` (one host, each `ParityScene` replacing the previous one) and
// `ParityGrid.inspect`, which prints `PROBE look-parity <case> <maxError>`; the host is destroyed with 0 leaked GPU
// objects:
//   - `swg_shade(cls, n, v, eta)` equals `GardenShading.color(class:normal:toViewer:look:palette:variety:eta:solved:
//     beat:)` at the tier-0 look of `GardenLookTable.standard`: the open membrane of each palette at η = 0, 0.5 and 1,
//     each at the pulses of beats 0 and 120; the solved membrane of each palette (η = 0.5, beat 120); placed and
//     unplaced seeds; lit and dark sockets (the dark socket is the metal class); frosted and snagged thorns; pale
//     glass (adjustable walls, turning mode marks); the wall marks; the metal (end posts, ground line, locks). Cell
//     (x, y): the shared `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)`. The class and η are literals of the call;
//     the palette's crest colour, the solved flag (through the state uniforms of swg-081 at its target setting,
//     solved, or at its start setting, open), the variety and the pulse are written per grid by the shaders' own
//     setters (`setLookUniforms`, `setPulse`), as the lit drawing writes them per draw. The pulse is the shared
//     standing gain `GardenShading.pulse(look:variety:beat:)` (`TravellingWave.gain` at wave 0, research D5).
//   - `swg_backdrop(q)` equals `GardenShading.backdrop(q:look:palette:)` (sRGB) for each of the five palettes with
//     q = 1.5 · (x + y) ÷ 126 (0 … 1.5, past the gradient's radius 1, so its clamp is exercised).
//   - `swg_eta(world)` equals `GardenPartCodes.eta(x:heights:left:)` (research D4) as a grey value 0 … 1 (no encode)
//     over 4,096 positions x = X ÷ 8, X = (a − 1) + (n + 2) · (64 y + x) ÷ 4,095 across the longest bed of swg-081 at
//     its target setting (left a, length n), one cell past each wall so the end clamps are exercised, with that bed's
//     heights and left wall in `u_heights` and `u_bed` (`setBed`, plan §Boundary APIs).
//   Every class of `GardenPartClass` (the backdrop included) has a grid.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G1005-021; sim-27 and sim-26 must print the same value).
// The parity fragment is `StandingWaveGardenShaders.header`, `StandingWaveGardenShaders.etaFunction`,
// `StandingWaveGardenShaders.shadingFunction` and a `main` of the shared cell preamble, the case's call and the
// clamped colour. The seven programs are checked to call those same functions, so the grids test what the drawing
// draws. `statements`, `twin`, `etaTwin` and `bind` are the only places that name the drafted shading API. Explicit
// types, plain loops.
#if os(iOS)
import Foundation
import StandingWaveGardenCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import StandingWaveGardenExperience
@testable import StandingWaveGardenScene

@Suite(.serialized) @MainActor struct StandingWaveGardenLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The backdrop's q of cell (x, y) is `backdropReach` × (x + y) ÷ `gridSteps` (0 … 1.5).
    static let gridSteps: Int = 126
    static let backdropReach: Double = 1.5
    /// The GLSL shading function of the programs (research D3; GLSL ES reserves the gl_ prefix, so `swg_`).
    static let shadeFunction: String = "swg_shade"
    /// The GLSL height rule (research D4).
    static let etaFunction: String = "swg_eta"
    /// The GLSL backdrop function of the backdrop fragment.
    static let backdropFunction: String = "swg_backdrop"
    /// The bed uniforms of `swg_eta` (plan §Boundary APIs).
    static let heightsUniform: String = "u_heights"
    static let bedUniform: String = "u_bed"
    /// The tier of the class grids.
    static let tier: Int = 0
    /// The η values of the membrane grids.
    static let etas: [Double] = [0, 0.5, 1]
    /// The beats of the open-membrane grids (0: pulse 1; 120: a quarter of the period 480, the pulse's peak).
    static let membraneBeats: [Int] = [0, 120]
    /// The beat of the solved-membrane grids.
    static let movingBeat: Int = 120
    /// The η of the solved-membrane grids.
    static let solvedEta: Double = 0.5
    /// The six part programs of `StandingWaveGardenShaders.fragment(program:)`: 0 frame, 1 walls, 2 sockets,
    /// 3 thorns, 4 membranes, 5 seeds (contracts/look.md); 6 is the backdrop.
    static let partPrograms: ClosedRange<Int> = 0...5
    static let backdropProgram: Int = 6
    /// The coded part programs (frame, sockets, thorns, membranes, seeds): they decode their part code with
    /// `vc_vertexCode`; the walls are uncoded.
    static let codedPrograms: [Int] = [0, 2, 3, 4, 5]
    /// The program that reads η of the world position (membranes).
    static let etaPrograms: [Int] = [4]
    /// The five palettes, palette order (research D6).
    static let palettes: [GardenPalette] = [.meadow, .tidewater, .dusk, .coral, .frost]
    /// The level whose states, heights and variety bind every grid (the largest still level).
    static let stateLevel: String = "swg-081"
    /// The positions of the η grid: 64 × 64 = 4,096 steps (4,095 intervals) across the bed.
    static let etaSteps: Int = 4_096

    /// What one grid draws: a part class through `swg_shade`, the palette's backdrop, or the height rule.
    enum GridKind: Sendable {
        case shade(GardenPartClass)
        case backdrop
        case eta
    }

    /// One parity case: a printed name, what it draws, η, the solved flag, the beat and the palette.
    struct ParityCase: Sendable {
        let name: String
        let kind: GridKind
        var eta: Double = 0
        var solved: Bool = false
        var beat: Int = 0
        var palette: GardenPalette = .meadow
    }

    /// A stable text of η for case names ("0", "0.5", "1").
    static func etaName(_ eta: Double) -> String {
        eta == eta.rounded() ? "\(Int(eta))" : "\(eta)"
    }

    /// The class grids, the backdrop grids and the η grid (see the file header): 50 cases.
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        for palette in palettes {
            for eta in etas {
                for beat in membraneBeats {
                    out.append(ParityCase(name: "membrane-\(palette)-eta\(etaName(eta))-b\(beat)",
                                          kind: .shade(.membrane), eta: eta, beat: beat, palette: palette))
                }
            }
        }
        for palette in palettes {
            out.append(ParityCase(name: "membrane-solved-\(palette)", kind: .shade(.membrane), eta: solvedEta,
                                  solved: true, beat: movingBeat, palette: palette))
        }
        out.append(ParityCase(name: "seed-placed", kind: .shade(.seedPlaced)))
        out.append(ParityCase(name: "seed-unplaced", kind: .shade(.seedUnplaced)))
        out.append(ParityCase(name: "socket-lit", kind: .shade(.socketLit)))
        out.append(ParityCase(name: "socket-dark", kind: .shade(.metal)))
        out.append(ParityCase(name: "thorn-frost", kind: .shade(.thornFrost)))
        out.append(ParityCase(name: "thorn-snagged", kind: .shade(.thornSnagged)))
        out.append(ParityCase(name: "pale-glass", kind: .shade(.paleGlass)))
        out.append(ParityCase(name: "wall-marks", kind: .shade(.wallMark)))
        out.append(ParityCase(name: "metal", kind: .shade(.metal)))
        for palette in palettes {
            out.append(ParityCase(name: "backdrop-\(palette)", kind: .backdrop, palette: palette))
        }
        out.append(ParityCase(name: "eta", kind: .eta))
        return out
    }()

    /// The class slot of a case (`GardenPartClass.rawValue`; the backdrop's own class), nil for the η grid.
    static func slot(_ parityCase: ParityCase) -> Int? {
        switch parityCase.kind {
        case .shade(let partClass): return partClass.rawValue
        case .backdrop: return GardenPartClass.backdrop.rawValue
        case .eta: return nil
        }
    }

    /// The bed the η grid reads: its index in the bound states, left wall a and length n.
    struct EtaBed {
        let bed: Int
        let left: Int
        let length: Int
    }

    /// The cell coordinate X of η grid cell (`cx`, `cy`): (a − 1) + (n + 2) · (64 cy + cx) ÷ 4,095.
    static func etaCell(_ bed: EtaBed, cx: Int, cy: Int) -> Double {
        let i: Double = Double(cy * grid + cx)
        return Double(bed.left - 1) + Double(bed.length + 2) * i / Double(etaSteps - 1)
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble: `vec3 o`, the case's colour.
    static func statements(_ parityCase: ParityCase, bed: EtaBed) -> String {
        let position: String = "(cell.x + cell.y) / \(GLSLLiteral.float(Double(gridSteps)))"
        switch parityCase.kind {
        case .backdrop:
            return """
                vec3 o = \(backdropFunction)(\(GLSLLiteral.float(backdropReach)) * \(position));

            """
        case .eta:
            let gridText: String = GLSLLiteral.float(Double(grid))
            let start: String = GLSLLiteral.float(Double(bed.left - 1))
            let span: String = GLSLLiteral.float(Double(bed.length + 2))
            let steps: String = GLSLLiteral.float(Double(etaSteps - 1))
            return """
                float cellX = \(start) + \(span) * (cell.y * \(gridText) + cell.x) / \(steps);
                vec3 o = vec3(\(etaFunction)(vec3(cellX / 8.0, 0.0, 0.0)));

            """
        case .shade(let partClass):
            let call: String = "\(shadeFunction)(\(partClass.rawValue), n, v, \(GLSLLiteral.float(parityCase.eta)))"
            return """
                vec3 o = \(call);

            """
        }
    }

    /// The parity fragment of `parityCase`: the shaders' header, height rule and shading function, then a main of the
    /// shared cell preamble (the cell from `gl_FragCoord`, its normal n and view v), the case's statements and the
    /// clamped colour.
    static func fragment(_ parityCase: ParityCase, bed: EtaBed) -> String {
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase, bed: bed) + """
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return StandingWaveGardenShaders.header + "\n" + StandingWaveGardenShaders.etaFunction
            + StandingWaveGardenShaders.shadingFunction + "\n" + main
    }

    /// The states the grids bind: swg-081 at its target setting (solved) and at its start setting (open), with its
    /// curriculum palette and variety, and the bed of the η grid (the longest bed of the solved states).
    struct GridStates {
        let solved: GardenStateUniforms
        let open: GardenStateUniforms
        let bed: EtaBed
    }

    /// The CPU height rule at cell coordinate `cellX` of `bed` (the only place that names the drafted η API).
    static func etaTwin(_ cellX: Double, states: GardenStateUniforms, bed: EtaBed) -> Double {
        GardenPartCodes.eta(x: cellX / 8, heights: states.heights[bed.bed], left: states.lefts[bed.bed])
    }

    /// The expected colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, the palette's backdrop or η.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: GardenLook,
                     states: GridStates) -> SIMD3<Double> {
        let place: Double = Double(cx + cy) / Double(gridSteps)
        switch parityCase.kind {
        case .backdrop:
            return GardenShading.backdrop(q: backdropReach * place, look: look, palette: parityCase.palette)
        case .eta:
            let eta: Double = etaTwin(etaCell(states.bed, cx: cx, cy: cy), states: states.solved, bed: states.bed)
            return SIMD3<Double>(repeating: eta)
        case .shade(let partClass):
            let bound: GardenStateUniforms = parityCase.solved ? states.solved : states.open
            return GardenShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                       toViewer: ParityGrid.toViewer(cy), look: look, palette: parityCase.palette,
                                       eta: parityCase.eta, solved: parityCase.solved, variety: bound.variety,
                                       beat: parityCase.beat)
        }
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: GardenLook, states: GridStates) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look, states: states)
        }
    }

    /// Writes the uniforms of one grid the way the lit drawing writes them per draw: the look uniforms of `look` with
    /// the solved or open states (`setLookUniforms`), the case's palette crest colour and backdrop, the η bed of the
    /// solved states (`setBed`) and the standing pulse of the case's beat (`setPulse`). The only place this test
    /// binds the shaders' uniforms.
    static func bind(_ program: ShaderProgram, parityCase: ParityCase, look: GardenLook, states: GridStates) {
        let bound: GardenStateUniforms = parityCase.solved ? states.solved : states.open
        StandingWaveGardenShaders.setLookUniforms(program, look: look, states: bound)
        program.setIfPresent(StandingWaveGardenShaders.crestColourUniform, look.crestColour(parityCase.palette))
        RadialBackdropFrame.setGradient(program, look.backdrop(parityCase.palette),
                                        inner: StandingWaveGardenShaders.backdropInnerUniform,
                                        outer: StandingWaveGardenShaders.backdropOuterUniform,
                                        shape: StandingWaveGardenShaders.backdropShapeUniform)
        StandingWaveGardenShaders.setBed(program, states: states.solved, bed: states.bed.bed)
        let pulse: Double = GardenShading.pulse(look: look, variety: bound.variety, beat: parityCase.beat)
        StandingWaveGardenShaders.setPulse(program, pulse: pulse)
    }

    /// The grid states of `stateLevel` (see `GridStates`).
    static func gridStates() throws -> GridStates {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try StandingWaveGardenStillTests.entry(stateLevel, in: curriculum)
        let palette: GardenPalette = GardenPalette(name: entry.palette)
        let variety: GardenVariety = GardenVariety(entry: entry)
        let target: GardenSceneSnapshot = try StandingWaveGardenSceneCompiler.compile(entry.level,
                                                                                      setting: entry.target, tier: 0)
        let start: GardenSceneSnapshot = try StandingWaveGardenSceneCompiler.compile(
            entry.level, setting: entry.level.startSetting, tier: 0)
        let solved: GardenStateUniforms = GardenStateUniforms(snapshot: target, palette: palette, variety: variety)
        let open: GardenStateUniforms = GardenStateUniforms(snapshot: start, palette: palette, variety: variety)
        #expect(solved.solved, "\(stateLevel) is solved at its target setting")
        #expect(!open.solved, "\(stateLevel) is open at its start setting")
        var longest: Int = 0
        for (b, record) in target.beds.enumerated()
        where record.right - record.left > target.beds[longest].right - target.beds[longest].left {
            longest = b
        }
        let record: GardenBedRecord = target.beds[longest]
        let bed: EtaBed = EtaBed(bed: longest, left: record.left, length: record.right - record.left)
        #expect(solved.heights[longest].count == bed.length + 1, "bed \(longest) holds length + 1 heights")
        var peak: Float = 0
        for height in solved.heights[longest] { peak = max(peak, abs(height)) }
        #expect(peak > 0, "the η grid's bed \(longest) is not flat")
        return GridStates(solved: solved, open: open, bed: bed)
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s, each bound to the
    /// tier-0 look of `GardenLookTable.standard`) and inspects each grid with the shared `ParityGrid.inspect` (probe
    /// "look-parity <case>", bound 2/255), recording each problem as an issue. Returns the grids compared and the
    /// class slots seen. The host is destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, slots: Set<Int>) {
        let look: GardenLook = try GardenLookTable.standard.look(tier: tier)
        let states: GridStates = try gridStates()
        var grids: Int = 0
        var slots: Set<Int> = []
        let leaked: Int = try ParityRun.draw(list, side: grid, scene: { (parityCase: ParityCase) -> ParityScene in
            ParityScene(fragment: fragment(parityCase, bed: states.bed), name: "swg-parity-\(parityCase.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            bind(program, parityCase: parityCase, look: look, states: states)
                        })
        }, inspect: { (parityCase: ParityCase, frame: ParityFrame) -> Void in
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: look, states: states), tolerance: toleranceBytes,
                name: name, probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            if let s = slot(parityCase) { slots.insert(s) }
        })
        #expect(leaked == 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, slots)
    }

    // MARK: - T-R03G1005-010

    @Test func programsCallTheComparedFunctions() {
        let shading: String = StandingWaveGardenShaders.etaFunction + StandingWaveGardenShaders.shadingFunction
        #expect(shading.contains("vec3 \(Self.shadeFunction)("), "the shading function defines \(Self.shadeFunction)")
        #expect(shading.contains("float \(Self.etaFunction)("), "the height rule defines \(Self.etaFunction)")
        #expect(shading.contains("vec3 \(Self.backdropFunction)("),
                "the shading function defines \(Self.backdropFunction)")
        #expect(shading.contains(Self.heightsUniform) && shading.contains(Self.bedUniform),
                "\(Self.etaFunction) reads \(Self.heightsUniform) and \(Self.bedUniform)")
        for program in Self.partPrograms {
            let source: String = StandingWaveGardenShaders.fragment(program: program)
            #expect(source.contains("\(Self.shadeFunction)("), "program \(program) shades with \(Self.shadeFunction)")
        }
        for program in Self.codedPrograms {
            #expect(StandingWaveGardenShaders.fragment(program: program).contains("vc_vertexCode("),
                    "program \(program) decodes its part code with vc_vertexCode")
        }
        for program in Self.etaPrograms {
            #expect(StandingWaveGardenShaders.fragment(program: program).contains("\(Self.etaFunction)("),
                    "program \(program) reads η with \(Self.etaFunction)")
        }
        #expect(StandingWaveGardenShaders.backdropFragment.contains("\(Self.backdropFunction)("),
                "the backdrop fragment draws \(Self.backdropFunction)")
        var names: Set<String> = []
        for parityCase in Self.cases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count, "every grid has its own name")
        #expect(Self.cases.count == 50, "\(Self.cases.count) parity cases, not 50")
    }

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.cases, label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = []
        for partClass in GardenPartClass.allCases { everyClass.insert(partClass.rawValue) }
        #expect(result.slots == everyClass, "every class and the backdrop have a grid: \(result.slots.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = GardenLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(GardenLookTable.standard.digest == digest, "the digest is stable across reads")
    }
}
#endif
