// PhasePrismLookParityTests — feature R03-G08-05 T-R03G0805-007 (agent D) (FR-R03G0805-001, 005, 007, 008;
// SC-R03G0805-001, SC-R03G0805-007; US1; research D3, D4, D5, D6; contracts/look.md). The GLSL shading of
// `PhasePrismShaders` equals its CPU twin `PrismShading` within 2/255 per channel:
//   - `pp_shade(cls, n, v, t, dial, layer)` equals `PrismShading.color(class:normal:toViewer:look:packet:intensity:
//     solved:dial:layer:layers:beat:)` on a 64 × 64 grid per case at the tier-0 look of `PrismLookTable.standard`:
//     beads of each packet at intensities t = 1/64, 1/4 and 1, each at beats 0 and 120; solved beads of each packet
//     (t = 1, beat 120); ringFull; ringDim; cageLit; metal (the class of the frame, arm marks, hub, lock, harmonic
//     marks, collar and dark cages); chamber at each of the four dials; pointer; source of each packet (beat 120).
//     Cell (x, y): the shared `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)` (normal angle π/2 · x/63 about y,
//     view angle π/2 · y/63 about x). The class, intensity, dial and layer are literals of the call; the packet
//     colour, solved flag, grid layers and beat are written per grid by the shaders' own setters (`setLookUniforms`,
//     `setPacket`, `setSolved`, `setGrid`, `setBeat`), as the lit drawing writes them per draw. A bead's layer is
//     x + y of 126 layers (shimmer position 0 … 1, research D4), every other class uses layer 0 (the source's shimmer
//     is at position 0 on both sides), so the travelling wave is compared too (beat 120 is a quarter of the period
//     480).
//   - `pp_backdrop(q)` equals `PrismShading.backdrop(q:look:palette:)` (sRGB) for each of the five palettes on the
//     same grid with q = 1.5 · (x + y) ÷ 126 (0 … 1.5, past the gradient's radius 1, so its clamp is exercised); the
//     palette's inner colour is a look uniform (`setLookUniforms`).
//   - tierGridsMatchTheTwin: a full bead (packet 0, t = 1, beat 120) and the chamber at dial 1 at tiers 1 … 3 (tier 3
//     has no film and no shimmer), each bound to its own tier's look.
//   Every grid goes through the shared `ParityRun.draw` (one host, each `ParityScene` replacing the previous one) and
//   `ParityGrid.inspect`, which prints `PROBE look-parity <case> <maxError>`; the host is destroyed with 0 leaked GPU
//   objects. Every class of `PrismPartClass` (the backdrop included) has a grid.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0805-018; look-27 and look-26 must print the same value).
// The parity fragment is `PhasePrismShaders.header`, `PhasePrismShaders.shadingFunction` and a `main` of the shared
// cell preamble, the case's call and the clamped colour. The six part programs and the backdrop fragment are checked to
// call those same functions, so the grids test what the drawing draws. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhasePrismCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PhasePrismExperience
@testable import PhasePrismScene

@Suite(.serialized) @MainActor struct PhasePrismLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The bead layers of the grid: a bead's layer is x + y of `gridLayers` (shimmer position 0 … 1).
    static let gridLayers: Int = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × (x + y) ÷ `gridLayers` (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The GLSL shading function of the programs (research D3; GLSL ES reserves the gl_ prefix, so `pp_`).
    static let shadeFunction: String = "pp_shade"
    /// The GLSL shimmer gain (`vc_travellingGain` at the look's wave, research D4).
    static let shimmerFunction: String = "pp_shimmer"
    /// The GLSL backdrop function of the backdrop fragment.
    static let backdropFunction: String = "pp_backdrop"
    /// The tier of the class grids.
    static let tier: Int = 0
    /// The look tiers, 0 … 3 (`PrismLookTable.standard.looks.count`).
    static let tierCount: Int = 4
    /// The bead intensities and beats of the bead grids (T-R03G0805-007).
    static let beadIntensities: [Double] = [1.0 / 64, 0.25, 1]
    static let beadBeats: [Int] = [0, 120]
    /// The beat of the solved-bead, source and tier grids (a quarter of the period, the wave's crest moves).
    static let movingBeat: Int = 120
    /// The six part programs of `PhasePrismShaders.fragment(program:)`: 0 frame, 1 cages, 2 chambers, 3 sources,
    /// 4 rings, 5 lights (contracts/look.md).
    static let partPrograms: ClosedRange<Int> = 0...5
    /// The packets of the look (three colours).
    static let packets: Int = 3
    /// The chamber dials 0 … 3 (one film thickness each).
    static let dials: Int = 4

    /// One parity case: a printed name, the part class (nil for the backdrop), the packet, intensity, solved flag,
    /// dial, beat, palette and look tier.
    struct ParityCase: Sendable {
        let name: String
        let partClass: PrismPartClass?
        var packet: Int = 0
        var intensity: Double = 0
        var solved: Bool = false
        var dial: Int = 0
        var beat: Int = 0
        var palette: PrismPalette = .quartz
        var tier: Int = 0
    }

    /// A short, stable text of an intensity for case names ("1/64", "1/4", "1").
    static func intensityName(_ t: Double) -> String {
        if t >= 1 { return "1" }
        return "1/\(Int((1 / t).rounded()))"
    }

    /// The class grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        for packet in 0..<packets {
            for t in beadIntensities {
                for beat in beadBeats {
                    out.append(ParityCase(name: "bead-p\(packet)-t\(intensityName(t))-b\(beat)", partClass: .bead,
                                          packet: packet, intensity: t, beat: beat))
                }
            }
            out.append(ParityCase(name: "bead-solved-p\(packet)", partClass: .bead, packet: packet, intensity: 1,
                                  solved: true, beat: movingBeat))
        }
        out.append(ParityCase(name: "ringFull", partClass: .ringFull))
        out.append(ParityCase(name: "ringDim", partClass: .ringDim))
        out.append(ParityCase(name: "cageLit", partClass: .cageLit))
        out.append(ParityCase(name: "metal", partClass: .metal))
        for dial in 0..<dials {
            out.append(ParityCase(name: "chamber-d\(dial)", partClass: .chamber, dial: dial))
        }
        out.append(ParityCase(name: "pointer", partClass: .pointer))
        for packet in 0..<packets {
            out.append(ParityCase(name: "source-p\(packet)", partClass: .source, packet: packet, beat: movingBeat))
        }
        for palette in PrismPalette.allCases {
            out.append(ParityCase(name: "backdrop-\(palette.name)", partClass: nil, palette: palette))
        }
        return out
    }()

    /// The tier grids: a full bead (packet 0, beat 120) and the chamber at dial 1 at tiers 1 … 3.
    static let tierCases: [ParityCase] = {
        var out: [ParityCase] = []
        for tier in 1..<tierCount {
            out.append(ParityCase(name: "bead-p0-t1-b120-tier\(tier)", partClass: .bead, intensity: 1,
                                  beat: movingBeat, tier: tier))
            out.append(ParityCase(name: "chamber-d1-tier\(tier)", partClass: .chamber, dial: 1, tier: tier))
        }
        return out
    }()

    /// The (class, tier) slot of a case: the class's raw value (the backdrop has its own class) × `tierCount` + tier.
    static func slot(_ parityCase: ParityCase) -> Int {
        (parityCase.partClass ?? .backdrop).rawValue * tierCount + parityCase.tier
    }

    /// Whether the case's class shimmers along the grid (a bead: its layer is x + y; every other class layer 0).
    static func movesAlongGrid(_ parityCase: ParityCase) -> Bool {
        parityCase.partClass == .bead
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble: `vec3 o`, the case's colour. The packet
    /// colour, solved flag, grid layers and beat are uniforms (`bind`); the class, intensity, dial and layer are
    /// literals of the call (a bead's layer is x + y, every other class layer 0).
    static func statements(_ parityCase: ParityCase) -> String {
        let position: String = "(cell.x + cell.y)"
        guard let partClass = parityCase.partClass else {
            let layers: String = GLSLLiteral.float(Double(gridLayers))
            return """
                vec3 o = \(backdropFunction)(\(GLSLLiteral.float(backdropReach)) * \(position) / \(layers));

            """
        }
        let layer: String = movesAlongGrid(parityCase) ? position : "0.0"
        let call: String = "\(shadeFunction)(\(partClass.rawValue), n, v, "
            + "\(GLSLLiteral.float(parityCase.intensity)), \(parityCase.dial), \(layer))"
        return """
            vec3 o = \(call);

        """
    }

    /// The parity fragment of `parityCase`: the shaders' header and shading function, then a main of the shared cell
    /// preamble (the cell from `gl_FragCoord`, its normal n and view v), the case's statements and the clamped colour.
    static func fragment(_ parityCase: ParityCase) -> String {
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase) + """
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return PhasePrismShaders.header + "\n" + PhasePrismShaders.shadingFunction + "\n" + main
    }

    /// The expected sRGB colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, or the palette's backdrop.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: PrismLook) -> SIMD3<Double> {
        guard let partClass = parityCase.partClass else {
            let q: Double = backdropReach * Double(cx + cy) / Double(gridLayers)
            return PrismShading.backdrop(q: q, look: look, palette: parityCase.palette)
        }
        let layer: Int = movesAlongGrid(parityCase) ? cx + cy : 0
        return PrismShading.color(class: partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                                  look: look, packet: parityCase.packet, intensity: parityCase.intensity,
                                  solved: parityCase.solved, dial: parityCase.dial, layer: layer,
                                  layers: gridLayers, beat: parityCase.beat)
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: PrismLook) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look)
        }
    }

    /// Writes the uniforms of one grid the way the lit drawing writes them per draw: the look uniforms of `look`
    /// with `states` and the case's palette (`setLookUniforms`), then the case's packet colour, solved flag, the grid's
    /// layers (`gridLayers`, lanes 1) and the beat. The only place this test binds the shaders' uniforms.
    static func bind(_ program: ShaderProgram, parityCase: ParityCase, look: PrismLook, states: PrismStateUniforms) {
        PhasePrismShaders.setLookUniforms(program, look: look, states: states, palette: parityCase.palette)
        PhasePrismShaders.setPacket(program, look: look, packet: parityCase.packet)
        PhasePrismShaders.setSolved(program, solved: parityCase.solved)
        PhasePrismShaders.setGrid(program, layers: gridLayers, lanes: 1)
        PhasePrismShaders.setBeat(program, beat: parityCase.beat, look: look)
    }

    /// State uniforms for `setLookUniforms` (its solved flag is overwritten per case by `setSolved`): those of pp-001
    /// at its start setting.
    static func anyStates() throws -> PrismStateUniforms {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        guard let entry = curriculum.entries.first else {
            Issue.record("the curriculum has no entry")
            throw MissingPrismLevel(id: "pp-001")
        }
        let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(entry.level,
                                                                               setting: entry.level.startSetting,
                                                                               tier: 0)
        return PrismStateUniforms(snapshot: snapshot, level: entry.level, palette: PrismPalette(name: entry.palette))
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s, each bound to
    /// `PrismLookTable.standard`'s look of the case's own tier) and inspects each grid with the shared
    /// `ParityGrid.inspect` (probe "look-parity <case>", bound 2/255), recording each problem as an issue. Returns
    /// the grids compared and the (class, tier) slots seen. The host is destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, slots: Set<Int>) {
        var items: [(parityCase: ParityCase, look: PrismLook)] = []
        for parityCase in list {
            let look: PrismLook = try PrismLookTable.standard.look(tier: parityCase.tier)
            items.append((parityCase, look))
        }
        let states: PrismStateUniforms = try anyStates()
        var grids: Int = 0
        var slots: Set<Int> = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: {
            (item: (parityCase: ParityCase, look: PrismLook)) -> ParityScene in
            let look: PrismLook = item.look
            let parityCase: ParityCase = item.parityCase
            return ParityScene(fragment: fragment(parityCase), name: "pp-parity-\(parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   bind(program, parityCase: parityCase, look: look, states: states)
                               })
        }, inspect: { (item: (parityCase: ParityCase, look: PrismLook), frame: ParityFrame) -> Void in
            let parityCase: ParityCase = item.parityCase
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: item.look), tolerance: toleranceBytes, name: name,
                probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            slots.insert(slot(parityCase))
        })
        #expect(leaked == 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, slots)
    }

    // MARK: - T-R03G0805-007

    @Test func programsCallTheComparedFunctions() {
        let shading: String = PhasePrismShaders.shadingFunction
        #expect(shading.contains("vec3 \(Self.shadeFunction)("), "the shading function defines \(Self.shadeFunction)")
        #expect(shading.contains("float \(Self.shimmerFunction)("),
                "the shading function defines \(Self.shimmerFunction)")
        #expect(shading.contains("vec3 \(Self.backdropFunction)("),
                "the shading function defines \(Self.backdropFunction)")
        for program in Self.partPrograms {
            let source: String = PhasePrismShaders.fragment(program: program)
            #expect(source.contains("\(Self.shadeFunction)("), "program \(program) shades with \(Self.shadeFunction)")
        }
        for program in 1...5 {
            #expect(PhasePrismShaders.fragment(program: program).contains("vc_vertexCode("),
                    "program \(program) decodes its part code with vc_vertexCode")
        }
        let lights: String = PhasePrismShaders.fragment(program: 5)
        #expect(lights.contains("\(Self.shimmerFunction)("), "the lights program shimmers with \(Self.shimmerFunction)")
        #expect(lights.contains("u_intensity"), "the lights read u_intensity")
        #expect(PhasePrismShaders.fragment(program: 4).contains("u_rings"), "the rings read u_rings")
        #expect(PhasePrismShaders.fragment(program: 1).contains("u_cages"), "the cages read u_cages")
        #expect(PhasePrismShaders.fragment(program: 2).contains("u_dial"), "the chambers read u_dial")
        #expect(PhasePrismShaders.backdropFragment.contains("\(Self.backdropFunction)("),
                "the backdrop fragment draws \(Self.backdropFunction)")
        var names: Set<String> = []
        for parityCase in Self.cases + Self.tierCases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count + Self.tierCases.count, "every grid has its own name")
        #expect(Self.cases.count == 38, "\(Self.cases.count) parity cases, not 38")
    }

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.cases, label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = []
        for partClass in PrismPartClass.allCases { everyClass.insert(partClass.rawValue * Self.tierCount + Self.tier) }
        #expect(result.slots == everyClass, "every class and the backdrop have a grid: \(result.slots.sorted())")
    }

    @Test func tierGridsMatchTheTwin() throws {
        #expect(PrismLookTable.standard.looks.count == Self.tierCount,
                "the standard table has \(Self.tierCount) tiers")
        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.tierCases, label: "tier grids")
        #expect(result.grids == Self.tierCases.count,
                "\(result.grids) tier grids compared, not \(Self.tierCases.count)")
        var wanted: Set<Int> = []
        for tier in 1..<Self.tierCount {
            wanted.insert(PrismPartClass.bead.rawValue * Self.tierCount + tier)
            wanted.insert(PrismPartClass.chamber.rawValue * Self.tierCount + tier)
        }
        #expect(result.slots == wanted, "bead and chamber have a grid at tiers 1 … 3: \(result.slots.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = PrismLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(PrismLookTable.standard.digest == digest, "the digest is stable across reads")
    }
}
#endif
