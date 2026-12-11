// PolarWaveglassLookParityTests — feature R03-G09-05 T-R03G0905-007 (agent D) (FR-R03G0905-001, 002, 006, 007, 008;
// SC-R03G0905-001; US1; research D3, D4, D5, D6; contracts/look.md). The GLSL shading of `PolarWaveglassShaders`
// equals its CPU twin `WaveglassShading` within 2/255 per channel, on a 64 × 64 grid per case through the shared
// `ParityRun.draw` (one host, each `ParityScene` replacing the previous one) and `ParityGrid.inspect`, which prints
// `PROBE look-parity <case> <maxError>`; the host is destroyed with 0 leaked GPU objects:
//   - `pw_shade(cls, n, v, rho, position)` equals `WaveglassShading.color(class:normal:toViewer:look:palette:variety:
//     rho:solved:position:beat:)` at the tier-0 look of `WaveglassLookTable.standard`: the open rim of each palette at
//     ρ = 0, 0.5 and 1, each at beats 0 and 120; the solved rim of each palette (ρ = 0.5, beat 120); held, misplaced
//     and stray beads (beat 120); holding gates and idle gates; crossed and uncrossed (frost) shards; the disk at
//     ρ = 0, 0.5 and 1; the lens centre; the lock; the pointer; the adjustable marks; the frame. Cell (x, y): the
//     shared `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)`. The class, ρ and shimmer position are literals of
//     the call; the rim and beads move along the grid (position (x + y) ÷ 126, 0 … 1, research D5), every other class
//     takes position 0. The palette, the solved flag (through the state uniforms of pw-081 at its target setting,
//     solved, or at its start setting, open), the variety and the beat are written per grid by the shaders' own
//     setters (`setLookUniforms`, `setBeat`), as the lit drawing writes them per draw.
//   - `pw_backdrop(q)` equals `WaveglassShading.backdrop(q:look:palette:)` (sRGB) for each of the five palettes with
//     q = 1.5 · (x + y) ÷ 126 (0 … 1.5, past the gradient's radius 1, so its clamp is exercised).
//   - `pw_rho(world)` equals `WaveglassPartCodes.rho(x:y:radii:reach:)` (research D4) as a grey value 0 … 1 (no
//     encode) over 4,096 angles θ = 2π · (64 y + x) ÷ 4,096 of the unit circle, with the radii and the reach of pw-081
//     at its target setting in `u_radii` and `u_reach` (plan §Boundary APIs).
//   Every class of `WaveglassPartClass` (the backdrop included) has a grid; idle gates, the lock and the frame share
//   the metal class, the adjustable marks the lens glass.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0905-018; sim-27 and sim-26 must print the same value).
// The parity fragment is `PolarWaveglassShaders.header`, `PolarWaveglassShaders.shadingFunction` and a `main` of the
// shared cell preamble, the case's call and the clamped colour. The six part programs and the backdrop fragment are
// checked to call those same functions, so the grids test what the drawing draws. `statements`, `twin` and `bind` are
// the only places that name the drafted shading API. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

@Suite(.serialized) @MainActor struct PolarWaveglassLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The shimmer positions of the grid: a rim or bead cell's position is (x + y) ÷ `gridSteps` (0 … 1).
    static let gridSteps: Int = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × (x + y) ÷ `gridSteps` (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The GLSL shading function of the programs (research D3; GLSL ES reserves the gl_ prefix, so `pw_`).
    static let shadeFunction: String = "pw_shade"
    /// The GLSL polar radius rule (research D4).
    static let rhoFunction: String = "pw_rho"
    /// The GLSL backdrop function of the backdrop fragment.
    static let backdropFunction: String = "pw_backdrop"
    /// The radius uniforms of `pw_rho` (plan §Boundary APIs).
    static let radiiUniform: String = "u_radii"
    static let reachUniform: String = "u_reach"
    /// The tier of the class grids.
    static let tier: Int = 0
    /// The ρ values of the rim and disk grids.
    static let rhos: [Double] = [0, 0.5, 1]
    /// The beats of the open-rim grids.
    static let rimBeats: [Int] = [0, 120]
    /// The beat of the solved-rim and bead grids (a quarter of the period 480, the shimmer's crest moves).
    static let movingBeat: Int = 120
    /// The six part programs of `PolarWaveglassShaders.fragment(program:)`: 0 frame, 1 shards, 2 disk, 3 lenses,
    /// 4 gates, 5 rim (contracts/look.md).
    static let partPrograms: ClosedRange<Int> = 0...5
    /// The coded part programs (shards, lenses, gates, rim): they decode their part code with `vc_vertexCode`.
    static let codedPrograms: [Int] = [1, 3, 4, 5]
    /// The programs that read ρ of the world position (disk and rim).
    static let rhoPrograms: [Int] = [2, 5]
    /// The five palettes, palette order (research D6).
    static let palettes: [WaveglassPalette] = [.moonglass, .tidepool, .nacre, .aurora, .ember]
    /// The level whose states, radii and variety bind every grid (the largest still level).
    static let stateLevel: String = "pw-081"
    /// The angles of the ρ grid: 64 × 64 = 4,096 steps of the full turn.
    static let angleSteps: Int = 4_096

    /// What one grid draws: a part class through `pw_shade`, the palette's backdrop, or the polar radius rule.
    enum GridKind: Sendable {
        case shade(WaveglassPartClass)
        case backdrop
        case rho
    }

    /// One parity case: a printed name, what it draws, ρ, the solved flag, the beat and the palette.
    struct ParityCase: Sendable {
        let name: String
        let kind: GridKind
        var rho: Double = 0
        var solved: Bool = false
        var beat: Int = 0
        var palette: WaveglassPalette = .moonglass
    }

    /// A stable text of ρ for case names ("0", "0.5", "1").
    static func rhoName(_ rho: Double) -> String {
        rho == rho.rounded() ? "\(Int(rho))" : "\(rho)"
    }

    /// The class grids, the backdrop grids and the ρ grid (see the file header): 56 cases.
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        for palette in palettes {
            for rho in rhos {
                for beat in rimBeats {
                    out.append(ParityCase(name: "rim-\(palette)-rho\(rhoName(rho))-b\(beat)", kind: .shade(.rim),
                                          rho: rho, beat: beat, palette: palette))
                }
            }
        }
        for palette in palettes {
            out.append(ParityCase(name: "rim-solved-\(palette)", kind: .shade(.rim), rho: 0.5, solved: true,
                                  beat: movingBeat, palette: palette))
        }
        out.append(ParityCase(name: "bead-held", kind: .shade(.beadHeld), beat: movingBeat))
        out.append(ParityCase(name: "bead-misplaced", kind: .shade(.beadMisplaced), beat: movingBeat))
        out.append(ParityCase(name: "bead-stray", kind: .shade(.beadStray), beat: movingBeat))
        out.append(ParityCase(name: "gate-holds", kind: .shade(.gateHeld)))
        out.append(ParityCase(name: "gate-idle", kind: .shade(.metal)))
        out.append(ParityCase(name: "shard-crossed", kind: .shade(.shardCrossed)))
        out.append(ParityCase(name: "shard-frost", kind: .shade(.shardFrost)))
        for rho in rhos {
            out.append(ParityCase(name: "disk-rho\(rhoName(rho))", kind: .shade(.disk), rho: rho))
        }
        out.append(ParityCase(name: "lens-centre", kind: .shade(.lensGlass)))
        out.append(ParityCase(name: "lock", kind: .shade(.metal)))
        out.append(ParityCase(name: "pointer", kind: .shade(.pointer)))
        out.append(ParityCase(name: "marks", kind: .shade(.lensGlass)))
        out.append(ParityCase(name: "frame", kind: .shade(.metal)))
        for palette in palettes {
            out.append(ParityCase(name: "backdrop-\(palette)", kind: .backdrop, palette: palette))
        }
        out.append(ParityCase(name: "rho", kind: .rho))
        return out
    }()

    /// The class slot of a case (`WaveglassPartClass.rawValue`; the backdrop's own class), nil for the ρ grid.
    static func slot(_ parityCase: ParityCase) -> Int? {
        switch parityCase.kind {
        case .shade(let partClass): return partClass.rawValue
        case .backdrop: return WaveglassPartClass.backdrop.rawValue
        case .rho: return nil
        }
    }

    /// Whether the case's class shimmers along the grid (rim and beads: position (x + y) ÷ 126; others 0).
    static func movesAlongGrid(_ partClass: WaveglassPartClass) -> Bool {
        switch partClass {
        case .rim, .beadHeld, .beadMisplaced, .beadStray: return true
        default: return false
        }
    }

    /// The angle of cell (`cx`, `cy`) of the ρ grid: 2π · (64 cy + cx) ÷ 4,096.
    static func angle(cx: Int, cy: Int) -> Double {
        2 * Double.pi * Double(cy * grid + cx) / Double(angleSteps)
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble: `vec3 o`, the case's colour.
    static func statements(_ parityCase: ParityCase) -> String {
        let position: String = "(cell.x + cell.y) / \(GLSLLiteral.float(Double(gridSteps)))"
        switch parityCase.kind {
        case .backdrop:
            return """
                vec3 o = \(backdropFunction)(\(GLSLLiteral.float(backdropReach)) * \(position));

            """
        case .rho:
            let turn: String = GLSLLiteral.float(2 * Double.pi)
            let gridText: String = GLSLLiteral.float(Double(grid))
            return """
                float th = \(turn) * (cell.y * \(gridText) + cell.x) / \(GLSLLiteral.float(Double(angleSteps)));
                vec3 o = vec3(\(rhoFunction)(vec3(cos(th), sin(th), 0.05)));

            """
        case .shade(let partClass):
            let place: String = movesAlongGrid(partClass) ? position : "0.0"
            let call: String = "\(shadeFunction)(\(partClass.rawValue), n, v, \(GLSLLiteral.float(parityCase.rho)), "
                + "\(place))"
            return """
                vec3 o = \(call);

            """
        }
    }

    /// The parity fragment of `parityCase`: the shaders' header and shading function, then a main of the shared cell
    /// preamble (the cell from `gl_FragCoord`, its normal n and view v), the case's statements and the clamped colour.
    static func fragment(_ parityCase: ParityCase) -> String {
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase) + """
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return PolarWaveglassShaders.header + "\n" + PolarWaveglassShaders.rhoFunction
            + PolarWaveglassShaders.shadingFunction + "\n" + main
    }

    /// The states the grids bind: pw-081 at its target setting (solved) and at its start setting (open), with its
    /// curriculum palette and variety; both share the level's variety.
    struct GridStates {
        let solved: WaveglassStateUniforms
        let open: WaveglassStateUniforms
    }

    /// The expected colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, the palette's backdrop or ρ.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: WaveglassLook,
                     states: GridStates) -> SIMD3<Double> {
        let place: Double = Double(cx + cy) / Double(gridSteps)
        switch parityCase.kind {
        case .backdrop:
            return WaveglassShading.backdrop(q: backdropReach * place, look: look, palette: parityCase.palette)
        case .rho:
            let theta: Double = angle(cx: cx, cy: cy)
            let rho: Double = WaveglassPartCodes.rho(x: cos(theta), y: sin(theta), radii: states.solved.radii,
                                                     reach: states.solved.reach)
            return SIMD3<Double>(repeating: rho)
        case .shade(let partClass):
            let bound: WaveglassStateUniforms = parityCase.solved ? states.solved : states.open
            return WaveglassShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                          toViewer: ParityGrid.toViewer(cy), look: look,
                                          palette: parityCase.palette, rho: parityCase.rho,
                                          solved: parityCase.solved,
                                          position: movesAlongGrid(partClass) ? place : 0, variety: bound.variety,
                                          beat: parityCase.beat)
        }
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: WaveglassLook, states: GridStates) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look, states: states)
        }
    }

    /// Writes the uniforms of one grid the way the lit drawing writes them per draw: the look uniforms of `look` with
    /// the solved or open states and the case's palette (`setLookUniforms`), the radii and reach of the solved states
    /// (`u_radii`, `u_reach`) and the beat. The only place this test binds the shaders' uniforms.
    static func bind(_ program: ShaderProgram, parityCase: ParityCase, look: WaveglassLook, states: GridStates) {
        let bound: WaveglassStateUniforms = parityCase.solved ? states.solved : states.open
        PolarWaveglassShaders.setLookUniforms(program, look: look, states: bound)
        program.setIfPresent(PolarWaveglassShaders.rimColourUniform, look.rimColour(parityCase.palette))
        RadialBackdropFrame.setGradient(program, look.backdrop(parityCase.palette),
                                        inner: PolarWaveglassShaders.backdropInnerUniform,
                                        outer: PolarWaveglassShaders.backdropOuterUniform,
                                        shape: PolarWaveglassShaders.backdropShapeUniform)
        var radii: [Float] = []
        for radius in states.solved.radii { radii.append(Float(radius)) }
        program.setIfPresent(radiiUniform, floats: radii)
        program.setIfPresent(reachUniform, Double(states.solved.reach))
        PolarWaveglassShaders.setBeat(program, beat: parityCase.beat, look: look)
    }

    /// The grid states of `stateLevel` (see `GridStates`).
    static func gridStates() throws -> GridStates {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try PolarWaveglassStillTests.entry(stateLevel, in: curriculum)
        let palette: WaveglassPalette = WaveglassPalette(name: entry.palette)
        let variety: WaveglassVariety = try WaveglassVariety(entry: entry)
        let target: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(entry.level, setting: entry.target,
                                                                                tier: 0)
        let start: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(entry.level,
                                                                               setting: entry.level.startSetting,
                                                                               tier: 0)
        let solved: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: target, level: entry.level,
                                                                    palette: palette, variety: variety)
        let open: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: start, level: entry.level,
                                                                  palette: palette, variety: variety)
        #expect(solved.solved, "\(stateLevel) is solved at its target setting")
        #expect(!open.solved, "\(stateLevel) is open at its start setting")
        return GridStates(solved: solved, open: open)
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s bound to the tier-0
    /// look) and inspects each grid with the shared `ParityGrid.inspect` (probe "look-parity <case>", bound 2/255),
    /// recording each problem as an issue. Returns the grids compared and the class slots seen. The host is destroyed
    /// with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, slots: Set<Int>) {
        let look: WaveglassLook = try WaveglassLookTable.standard.look(tier: tier)
        let states: GridStates = try gridStates()
        var grids: Int = 0
        var slots: Set<Int> = []
        let leaked: Int = try ParityRun.draw(list, side: grid, scene: { (parityCase: ParityCase) -> ParityScene in
            ParityScene(fragment: fragment(parityCase), name: "pw-parity-\(parityCase.name).frag",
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

    // MARK: - T-R03G0905-007

    @Test func programsCallTheComparedFunctions() {
        let shading: String = PolarWaveglassShaders.rhoFunction + PolarWaveglassShaders.shadingFunction
        #expect(shading.contains("vec3 \(Self.shadeFunction)("), "the shading function defines \(Self.shadeFunction)")
        #expect(shading.contains("float \(Self.rhoFunction)("), "the shading function defines \(Self.rhoFunction)")
        #expect(shading.contains("vec3 \(Self.backdropFunction)("),
                "the shading function defines \(Self.backdropFunction)")
        #expect(shading.contains(Self.radiiUniform) && shading.contains(Self.reachUniform),
                "\(Self.rhoFunction) reads \(Self.radiiUniform) and \(Self.reachUniform)")
        for program in Self.partPrograms {
            let source: String = PolarWaveglassShaders.fragment(program: program)
            #expect(source.contains("\(Self.shadeFunction)("), "program \(program) shades with \(Self.shadeFunction)")
        }
        for program in Self.codedPrograms {
            #expect(PolarWaveglassShaders.fragment(program: program).contains("vc_vertexCode("),
                    "program \(program) decodes its part code with vc_vertexCode")
        }
        for program in Self.rhoPrograms {
            #expect(PolarWaveglassShaders.fragment(program: program).contains("\(Self.rhoFunction)("),
                    "program \(program) reads ρ with \(Self.rhoFunction)")
        }
        #expect(PolarWaveglassShaders.backdropFragment.contains("\(Self.backdropFunction)("),
                "the backdrop fragment draws \(Self.backdropFunction)")
        var names: Set<String> = []
        for parityCase in Self.cases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count, "every grid has its own name")
        #expect(Self.cases.count == 56, "\(Self.cases.count) parity cases, not 56")
    }

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.cases, label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = []
        for partClass in WaveglassPartClass.allCases { everyClass.insert(partClass.rawValue) }
        #expect(result.slots == everyClass, "every class and the backdrop have a grid: \(result.slots.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = WaveglassLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(WaveglassLookTable.standard.digest == digest, "the digest is stable across reads")
    }
}
#endif
