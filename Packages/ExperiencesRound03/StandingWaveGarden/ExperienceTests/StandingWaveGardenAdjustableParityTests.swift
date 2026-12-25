// StandingWaveGardenAdjustableParityTests — feature R03-G10-05 T-R03G1005-031 (convergence round 1; FR-R03G1005-004,
// FR-R03G1005-006). The per-draw uniform `u_adjustable` is decoded by the real part fragments: the wall program (1)
// shades pale glass for a moving wall and metal for a locked one, and the membrane program (4) shades its mode mark
// (code 1) pale glass for a bed whose mode turns and metal for a fixed one. Each grid draws the shipped fragment text
// of its program (`StandingWaveGardenShaders.fragment(program:)`) with its varyings made globals that a parity `main`
// fills from the shared cell preamble (normal and view per cell, v_uv.x the mark's vertex code value) before calling
// the program's own `main`, renamed; `u_adjustable` is written by `setWall`/`setBed` from the states of the first
// curriculum level whose target holds both a moving and a locked wall and both a turning and a fixed mode. Each cell
// is compared with `GardenShading.color` of the expected class within 2/255 (probe "adjustable-parity <case>").
// Deterministic; no seed.
#if os(iOS)
import Foundation
import StandingWaveGardenCore
import Testing
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import StandingWaveGardenExperience
@testable import StandingWaveGardenScene

@Suite(.serialized) @MainActor struct StandingWaveGardenAdjustableParityTests {
    typealias Parity = StandingWaveGardenLookParityTests

    /// One grid: the program, how `u_adjustable` is written (wall or bed index) and the class it must decode to.
    struct DecodeCase: Sendable {
        let name: String
        let program: Int
        let index: Int
        let expected: GardenPartClass
    }

    /// No target scene holds both kinds of wall and mode.
    struct NoScene: Error {}

    /// The states of the first target scene with both kinds of wall and mode, and the indices of each kind.
    struct Pick {
        let states: GardenStateUniforms
        let level: String
        let movingWall: Int
        let lockedWall: Int
        let turningBed: Int
        let fixedBed: Int
    }

    /// The first curriculum level (in order) whose target scene holds a moving and a locked wall and a turning and a
    /// fixed mode, with the first index of each.
    static func pick() throws -> Pick {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        for entry in curriculum.entries {
            let snapshot: GardenSceneSnapshot = try StandingWaveGardenSceneCompiler.compile(
                entry.level, setting: entry.target, tier: 0)
            let states: GardenStateUniforms = GardenStateUniforms(
                snapshot: snapshot, palette: GardenPalette(name: entry.palette), variety: GardenVariety(entry: entry))
            guard let moving = states.wallAdjustable.firstIndex(of: true),
                  let locked = states.wallAdjustable.firstIndex(of: false),
                  let turning = states.modeAdjustable.firstIndex(of: true),
                  let fixed = states.modeAdjustable.firstIndex(of: false) else { continue }
            return Pick(states: states, level: entry.level.id, movingWall: moving, lockedWall: locked,
                        turningBed: turning, fixedBed: fixed)
        }
        throw NoScene()
    }

    /// The four grids of `pick`.
    static func cases(_ pick: Pick) -> [DecodeCase] {
        [DecodeCase(name: "wall-moving", program: StandingWaveGardenShaders.wallsProgram, index: pick.movingWall,
                    expected: .paleGlass),
         DecodeCase(name: "wall-locked", program: StandingWaveGardenShaders.wallsProgram, index: pick.lockedWall,
                    expected: .metal),
         DecodeCase(name: "mode-turning", program: StandingWaveGardenShaders.membranesProgram,
                    index: pick.turningBed, expected: .paleGlass),
         DecodeCase(name: "mode-fixed", program: StandingWaveGardenShaders.membranesProgram, index: pick.fixedBed,
                    expected: .metal)]
    }

    /// The shipped fragment of `program` with its varyings as globals and its `main` renamed `swg_partMain`, then a
    /// parity `main` that fills the varyings per cell (v_uv.x the mode mark's code value, code 1) and calls it.
    static func fragment(program: Int) throws -> String {
        var text: String = StandingWaveGardenShaders.fragment(program: program)
        for varying in ["vec3 v_normal;", "vec3 v_toViewer;", "vec2 v_uv;", "vec3 v_world;"] {
            #expect(text.contains("in \(varying)"), "program \(program) declares \(varying)")
            text = text.replacingOccurrences(of: "in \(varying)", with: varying)
        }
        #expect(text.components(separatedBy: "void main() {").count == 2, "one main")
        text = text.replacingOccurrences(of: "void main() {", with: "void swg_partMain() {")
        let code: Double = VertexCode.value(code: 1, scale: GardenPartCodes.membraneScale)
        let preamble: String = ParityGrid.glslCellPreamble(grid: Parity.grid)
            .replacingOccurrences(of: "out vec4 color;\n", with: "")
        return text + "\n" + preamble + """
            v_normal = n;
            v_toViewer = v;
            v_uv = vec2(\(GLSLLiteral.float(code)), 0.5);
            v_world = vec3(0.0);
            swg_partMain();
        }
        """
    }

    @Test func adjustableUniformIsDecodedByTheShippedPrograms() throws {
        let pick: Pick = try Self.pick()
        let look: GardenLook = try GardenLookTable.standard.look(tier: Parity.tier)
        let list: [DecodeCase] = Self.cases(pick)
        var sources: [String: String] = [:]
        for item in list { sources[item.name] = try Self.fragment(program: item.program) }
        var grids: Int = 0
        let leaked: Int = try ParityRun.draw(list, side: Parity.grid, scene: { (item: DecodeCase) -> ParityScene in
            ParityScene(fragment: sources[item.name] ?? "", name: "swg-adjustable-\(item.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            StandingWaveGardenShaders.setLookUniforms(program, look: look, states: pick.states)
                            program.setIfPresent(StandingWaveGardenShaders.crestColourUniform,
                                                 look.crestColour(pick.states.palette))
                            if item.program == StandingWaveGardenShaders.wallsProgram {
                                StandingWaveGardenShaders.setWall(program, states: pick.states, wall: item.index)
                            } else {
                                StandingWaveGardenShaders.setBed(program, states: pick.states, bed: item.index)
                            }
                        })
        }, inspect: { (item: DecodeCase, frame: ParityFrame) -> Void in
            let expected: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Parity.grid) {
                (cx: Int, cy: Int) -> SIMD3<Double> in
                GardenShading.color(class: item.expected, normal: ParityGrid.normal(cx),
                                    toViewer: ParityGrid.toViewer(cy), look: look, palette: pick.states.palette,
                                    eta: 0, solved: pick.states.solved, variety: pick.states.variety, beat: 0)
            }
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: Parity.grid,
                expected: expected, tolerance: Parity.toleranceBytes, name: item.name,
                probe: "adjustable-parity \(item.name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            if result.worst != nil { grids += 1 }
        })
        print("PROBE adjustable-level \(pick.level)")
        #expect(grids == 4, "four decoding grids compared")
        #expect(leaked == 0, "no leaked GPU object")
    }
}
#endif
