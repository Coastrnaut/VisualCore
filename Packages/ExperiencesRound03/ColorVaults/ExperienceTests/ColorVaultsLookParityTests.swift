// ColorVaultsLookParityTests — feature R03-G16-05 T-R03G1605-021 (agent E) (US1 AC2; FR-R03G1605-009;
// SC-R03G1605-001, SC-R03G1605-007; spec §Nonfunctional guardrails (portability); research D3, D6; contracts/look.md;
// checklist CHK018, CHK034, F3, F7). The GLSL of `ColorVaultsShaders` equals its CPU twin `VaultShading` within 2/255
// per channel, every grid drawn through the shared `ParityRun.draw` (one host, each `ParityScene` replacing the
// previous one) and destroyed with 0 leaked GPU objects:
//   - surfaceGridsMatchTheTwin: the 12 surface cases of research D3 at the tier-0 look of `VaultLookTable.standard`,
//     each a 64 × 64 grid compared by the shared `ParityGrid.inspect` (`PROBE look-parity <case> <maxError>`):
//     floorLit unsolved and solved, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, the tube over
//     fractional steps at beats 0 and 120 (two grids of one case: the beat is a uniform of the draw, not of a cell),
//     beaconHeld, beaconDim, starHeld and warn. Cell (x, y): the shared `ParityGrid.normal(x)` and
//     `ParityGrid.toViewer(y)`, the pool distance q = (x + y) ÷ 126 (0 … 1), the integer hue
//     (⌊x ÷ 8⌋ + 3 ⌊y ÷ 8⌋) mod 12 (every hue appears) and, for the tube, the arc fraction s = q and the fractional
//     step ⌊x ÷ 8⌋ + (⌊y ÷ 8⌋ + 4) · s (parent hues 0 … 7, shifts 4 … 11). The look, the variety, the states and the
//     beat are written by the shaders' own setters (`setLookUniforms`, `setStates`, `setBeat`) as the lit drawing
//     writes them per draw, with cv-081's palette and variety and its states at the target setting (solved) for the
//     solved floor and at the start setting (open) for every other grid. The GPU colour is
//     `vc_srgbEncode(vc_fitLuminance(cv_shadeLinear(...)))`, the twin `VaultShading.color(...)`
//     (`LitShading.encode(LitShading.fitted(linear(...)))`).
//   - zeroVectorCellsMatchTheTwin: the 12 surface cases again with the zero normal in columns 0 … 31 and the zero view
//     in rows 0 … 31 (four quadrants: both zero, one zero, none), so the shared zero guards are compared separately
//     (`PROBE look-parity zero-<case> <maxError>`).
//   - backdropMatchesTheTwin: the backdrop program of each of the 5 palettes drawn whole (its own `main`,
//     `vc_radialBackdropQ` of the fragment's pixel with the centre at pixel (0, 0) and a half diagonal of 96 px, so
//     q runs past the gradient's radius and its clamp is exercised), compared pixel by pixel with
//     `VaultShading.backdrop(q:look:palette:)` at the same q (`PROBE look-parity backdrop-<palette> <maxError>`).
//   - uniformVectorsStayWithinTheBudget: every program of `VaultProgram` compiled once; its uniform vectors by the
//     counting rule of spec §Nonfunctional guardrails (the active uniforms of `ShaderProgram.uniforms`, array size
//     times matrix columns, without `u_mvp`) are at most 44 (`PROBE uniform-vectors <program> <count>`).
//   - testClassTierGridsMatchTheTwin (R03-G16-09 T-R03G1609-023, -024, agent F; FR-R03G1609-007): 33 more surface
//     grids, each of the 11 surface classes at the look tiers 1, 2 and 3 with the states of the tier-0 snapshot, so
//     with the
//     grids above every one of the 44 (class, tier) pairs is compared. One look feeds the shader and the twin, so an
//     ignored tier would leave both equal: every case's look must have the case's tier, and the expected tables of
//     tube, floorLit and tileOpen must differ between tiers 1 and 2 and between tiers 2 and 3.
//   - testEveryClassAndTierPairIsCovered (R03-G16-09): the pairs of the grids as data; a missing pair is named.
//   - lookDigestIsPrinted: `VaultLookTable.standard.digest` is 64 lowercase hex digits, stable across reads, printed
//     as `PROBE cv-look-digest <hex>` (the host pin suite and both runtimes must print the same value).
// The parity fragment of a surface grid is the class's own program source (`ColorVaultsShaders.programSource`, what
// the drawing compiles) with its `main` and its `out` declaration removed, then a `main` of the shared cell preamble,
// the case's call and the clamped colour; `programsDefineTheComparedFunction` checks that every part program calls the
// compared function. `shadeFunction`, `statements` and `backdropUniforms` are the only places that name the drafted
// GLSL API (the frozen list names only the Swift side). Deterministic: no clock, no random source. Explicit types,
// plain loops.
#if os(iOS)
import ColorVaultsCore
import ColorVaultsScene
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import ColorVaultsExperience

/// Compiles every Color Vaults program once on the host's context and keeps its uniform vector count (the counting
/// rule of spec §Nonfunctional guardrails); releases the programs at teardown. Draws nothing.
@MainActor
final class VaultUniformCountScene: RenderScene {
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
        for name in program.uniforms.keys.sorted() where !name.hasPrefix(ColorVaultsLookParityTests.mvpUniform) {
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

    /// Builds each program of `VaultProgram` from `ColorVaultsShaders.programSource(classIndex:)`.
    func setup(_ context: RenderContext) throws {
        for program in VaultProgram.allCases {
            let source: LitProgramSource = ColorVaultsShaders.programSource(classIndex: program.rawValue)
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

@MainActor
final class ColorVaultsLookParityTests: XCTestCase {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The pool distance of cell (x, y) is (x + y) ÷ `gridSteps` (0 … 1).
    static let gridSteps: Int = 126
    /// Cells per hue band of the grid (8: eight bands per side).
    static let hueBand: Int = 8
    /// The hue of cell (x, y) is (⌊x ÷ 8⌋ + `hueRowStride` · ⌊y ÷ 8⌋) mod 12.
    static let hueRowStride: Int = 3
    /// The tube shift of row band b is b + `tubeShiftBase` (4 … 11).
    static let tubeShiftBase: Int = 4
    /// The 12 wheel steps.
    static let wheelSteps: Int = 12
    /// The beats of the tube grids (0, and 120 inside the pulse period).
    static let tubeBeats: [Int] = [0, 120]
    /// The tier of the grid states' snapshots and of every grid but the class grids of tiers 1 … 3.
    static let tier: Int = 0
    /// The number of look tiers: 4.
    static let tierCount: Int = 4
    /// The number of surface classes: 11 (every part class but the backdrop).
    static let surfaceClassCount: Int = 11
    /// Each surface class's name in the new grids and the earlier case it copies, in class order. The tube is taken at
    /// beat 120, because the pulse amplitude is one of the values that differ by tier.
    static let classTierRepresentatives: [(className: String, base: String)] = [
        (className: "floorLit", base: "floorLit-unsolved"),
        (className: "floorDark", base: "floorDark"),
        (className: "tileOpen", base: "tileOpen"),
        (className: "tileFilter", base: "tileFilter"),
        (className: "pointerPass", base: "pointerPass"),
        (className: "pointerClosed", base: "pointerClosed"),
        (className: "tube", base: "tube-b120"),
        (className: "beaconHeld", base: "beaconHeld"),
        (className: "beaconDim", base: "beaconDim"),
        (className: "starHeld", base: "starHeld"),
        (className: "warn", base: "warn"),
    ]
    /// The classes whose expected colours differ between tiers 1 and 2 and between tiers 2 and 3.
    static let tierSensitiveClasses: [String] = ["tube", "floorLit", "tileOpen"]
    /// The level whose palette, variety and states bind every grid (the largest still level).
    static let stateLevel: String = "cv-081"
    /// The backdrop's half diagonal in pixels (the centre is pixel (0, 0)), so q passes 1 inside the frame.
    static let backdropHalfDiagonal: Double = 96
    /// The largest uniform vector count of a program (spec §Nonfunctional guardrails).
    static let uniformBudget: Int = 44
    /// The excluded matrix of the counting rule.
    static let mvpUniform: String = "u_mvp"
    /// The GLSL shading function every part program calls (plan §Swift ↔ GLSL boundary; the drafted GLSL API).
    static let shadeFunction: String = "cv_shadeLinear"
    /// The frame uniforms of the backdrop fragment (`RadialBackdropFrame`) and the parity scene's resolution.
    static let frameUniforms: Set<String> = [RadialBackdropFrame.centreUniform, RadialBackdropFrame.halfDiagonalUniform,
                                             "u_resolution"]

    /// One parity case: its printed name, the twin class (`.backdrop` for a backdrop grid), the solved flag, the beat,
    /// the palette, whether the zero-vector quadrants replace the normal and the view, and the look tier.
    struct ParityCase: Sendable {
        let name: String
        let partClass: VaultPartClass
        var solved: Bool = false
        var beat: Int = 0
        var palette: VaultPalette = .prism
        var zero: Bool = false
        /// The look tier the grid is drawn and computed at (0 for every earlier grid).
        var tier: Int = 0
    }

    /// The states the grids bind: cv-081 at its target setting (solved) and at its start setting (open), its palette,
    /// variety and the chamber of its first gate.
    struct GridStates: Sendable {
        let solved: VaultStateUniforms
        let open: VaultStateUniforms
        let palette: VaultPalette
        let variety: VaultVariety
        let gate: Int
    }

    /// The 13 surface grids (12 cases, the tube at two beats), in research D3's order.
    static func surfaceCases() -> [ParityCase] {
        var out: [ParityCase] = []
        out.append(ParityCase(name: "floorLit-unsolved", partClass: .floorLit))
        out.append(ParityCase(name: "floorLit-solved", partClass: .floorLit, solved: true))
        out.append(ParityCase(name: "floorDark", partClass: .floorDark))
        out.append(ParityCase(name: "tileOpen", partClass: .tileOpen))
        out.append(ParityCase(name: "tileFilter", partClass: .tileFilter))
        out.append(ParityCase(name: "pointerPass", partClass: .pointerPass))
        out.append(ParityCase(name: "pointerClosed", partClass: .pointerClosed))
        for beat in tubeBeats {
            out.append(ParityCase(name: "tube-b\(beat)", partClass: .tube, beat: beat))
        }
        out.append(ParityCase(name: "beaconHeld", partClass: .beaconHeld))
        out.append(ParityCase(name: "beaconDim", partClass: .beaconDim))
        out.append(ParityCase(name: "starHeld", partClass: .starHeld))
        out.append(ParityCase(name: "warn", partClass: .warn))
        return out
    }

    /// The 12 zero-vector grids: one per surface case of research D3 (the tube at beat 0 only; floorLit open and
    /// solved are two cases, named "zero-floorLit-unsolved" and "zero-floorLit-solved").
    static func zeroCases() -> [ParityCase] {
        var out: [ParityCase] = []
        var seen: Set<Int> = []
        for base in surfaceCases() {
            let key: Int = base.partClass.rawValue * 2 + (base.solved ? 1 : 0)
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            let name: String = base.partClass == .floorLit ? "zero-\(base.name)" : "zero-\(base.partClass)"
            out.append(ParityCase(name: name, partClass: base.partClass, solved: base.solved,
                                  beat: base.beat, palette: base.palette, zero: true))
        }
        return out
    }

    /// The 5 backdrop grids, palette order.
    static func backdropCases() -> [ParityCase] {
        var out: [ParityCase] = []
        for palette in VaultPalette.allCases {
            out.append(ParityCase(name: "backdrop-\(palette.rawValue)", partClass: .backdrop, palette: palette))
        }
        return out
    }

    /// `base` at `tier`, named "<class>-tier<t>"; everything else is the base case's.
    static func atTier(_ base: ParityCase, className: String, tier: Int) -> ParityCase {
        ParityCase(name: "\(className)-tier\(tier)", partClass: base.partClass, solved: base.solved, beat: base.beat,
                   palette: base.palette, zero: base.zero, tier: tier)
    }

    /// The pair slot of a case: its class's raw value, nil for a backdrop grid.
    static func pairSlot(_ parityCase: ParityCase) -> Int? {
        parityCase.partClass == .backdrop ? nil : parityCase.partClass.rawValue
    }

    /// The 33 class grids of tiers 1 … 3, class-major (the shared `ParityGrid.tierCases`; a representative without its
    /// base case would be skipped, so the tests count the grids).
    static func classTierCases() -> [ParityCase] {
        ParityGrid.tierCases(
            representatives: classTierRepresentatives, in: surfaceCases(), tiers: 1..<tierCount,
            name: { (parityCase: ParityCase) -> String in parityCase.name },
            make: { (base: ParityCase, className: String, tier: Int) -> ParityCase in
                atTier(base, className: className, tier: tier)
            })
    }

    /// The (class, tier) pairs of `cases` (the shared `ParityGrid.pairs`).
    static func tierPairs(_ cases: [ParityCase]) -> Set<Int> {
        ParityGrid.pairs(cases, tierCount: tierCount,
                         slot: { (parityCase: ParityCase) -> Int? in pairSlot(parityCase) },
                         tier: { (parityCase: ParityCase) -> Int in parityCase.tier })
    }

    /// The name of the (class, tier) pair `pair`: "<class> tier <t>".
    static func pairName(_ pair: Int) -> String {
        let partClass: VaultPartClass? = VaultPartClass(rawValue: pair / tierCount)
        var name: String = "class \(pair / tierCount)"
        if let partClass { name = "\(partClass)" }
        return "\(name) tier \(pair % tierCount)"
    }

    /// The program that draws `partClass` (research D6): floors the vault, tiles and pointers the gate, the tube the
    /// lights, beacons, the star and the failing dark target's warning the targets.
    static func program(of partClass: VaultPartClass) -> VaultProgram {
        switch partClass {
        case .floorLit, .floorDark: return .vault
        case .tileOpen, .tileFilter, .pointerPass, .pointerClosed: return .gate
        case .tube: return .lights
        case .beaconHeld, .beaconDim, .starHeld, .warn: return .targets
        case .backdrop: return .backdrop
        }
    }

    /// The part kind whose states `program` takes (`setStates`); the vault's for the backdrop.
    static func kind(of program: VaultProgram) -> VaultPartKind {
        switch program {
        case .vault, .backdrop: return .vault
        case .gate: return .gate
        case .lights: return .lights
        case .targets: return .targets
        case .clashes: return .clashes
        }
    }

    // MARK: - Cells

    /// The pool distance q of cell (`cx`, `cy`): (cx + cy) ÷ 126.
    static func cellQ(_ cx: Int, _ cy: Int) -> Double {
        Double(cx + cy) / Double(gridSteps)
    }

    /// The integer hue of cell (`cx`, `cy`): (⌊cx ÷ 8⌋ + 3 ⌊cy ÷ 8⌋) mod 12.
    static func cellHue(_ cx: Int, _ cy: Int) -> Double {
        Double((cx / hueBand + hueRowStride * (cy / hueBand)) % wheelSteps)
    }

    /// The tube's fractional step of cell (`cx`, `cy`): ⌊cx ÷ 8⌋ + (⌊cy ÷ 8⌋ + 4) · q.
    static func tubeStep(_ cx: Int, _ cy: Int) -> Double {
        let parent: Double = Double(cx / hueBand)
        let shift: Double = Double(cy / hueBand + tubeShiftBase)
        return parent + shift * cellQ(cx, cy)
    }

    /// The twin's sRGB colour of cell (`cx`, `cy`) of the surface case `parityCase`.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: VaultLook, states: GridStates) -> SIMD3<Double> {
        let half: Int = grid / 2
        var normal: SIMD3<Double> = ParityGrid.normal(cx)
        var toViewer: SIMD3<Double> = ParityGrid.toViewer(cy)
        if parityCase.zero && cx < half { normal = .zero }
        if parityCase.zero && cy < half { toViewer = .zero }
        let q: Double = cellQ(cx, cy)
        let isTube: Bool = parityCase.partClass == .tube
        let hue: Double = isTube ? tubeStep(cx, cy) : cellHue(cx, cy)
        let s: Double = isTube ? q : 0
        return VaultShading.color(class: parityCase.partClass, normal: normal, toViewer: toViewer, look: look,
                                  hue: hue, q: q, solved: parityCase.solved, s: s, variety: states.variety,
                                  beat: parityCase.beat)
    }

    /// The expected bytes of every cell of a surface case, row-major from cell row 0 (the bottom row).
    static func expectedTable(_ parityCase: ParityCase, look: VaultLook, states: GridStates) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look, states: states)
        }
    }

    // MARK: - Fragments

    /// `source` without its top-level `out` declarations and without its `main` function (brace-matched), so a parity
    /// `main` with the shared cell preamble's `out vec4 color` can follow. Cost: O(text). Deterministic.
    static func withoutMain(_ source: String) -> String {
        var kept: [String] = []
        for line in source.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            let declaration: Bool = trimmed.hasSuffix(";") && !trimmed.contains("(")
            if declaration && trimmed.hasPrefix("out ") { continue }
            if trimmed.hasPrefix("layout(") && trimmed.contains(") out ") && trimmed.hasSuffix(";") { continue }
            kept.append(String(line))
        }
        let text: String = kept.joined(separator: "\n")
        guard let start = text.range(of: "void main(") else { return text }
        guard let open = text.range(of: "{", range: start.upperBound..<text.endIndex) else { return text }
        var depth: Int = 0
        var index: String.Index = open.lowerBound
        var end: String.Index?
        while index < text.endIndex {
            let character: Character = text[index]
            if character == "{" {
                depth += 1
            } else if character == "}" {
                depth -= 1
                if depth == 0 {
                    end = text.index(after: index)
                    break
                }
            }
            index = text.index(after: index)
        }
        guard let end else { return text }
        return String(text[..<start.lowerBound]) + String(text[end...])
    }

    /// The statements of a surface grid's `main` after the shared cell preamble: the cell's q, s and hue (the
    /// twin's `cellQ`, `tubeStep`, `cellHue`), the zero quadrants when asked, and `vec3 o`, the encoded fitted colour
    /// of the shading function (the only place that names its arguments: class, normal, view, hue, q, s).
    static func statements(_ parityCase: ParityCase) -> String {
        let isTube: Bool = parityCase.partClass == .tube
        let band: String = GLSLLiteral.float(Double(hueBand))
        let steps: String = GLSLLiteral.float(Double(gridSteps))
        let hue: String = isTube
            ? "floor(cell.x / \(band)) + (floor(cell.y / \(band)) + \(GLSLLiteral.float(Double(tubeShiftBase)))) * pq"
            : "mod(floor(cell.x / \(band)) + \(GLSLLiteral.float(Double(hueRowStride))) * floor(cell.y / \(band)), "
                + "\(GLSLLiteral.float(Double(wheelSteps))))"
        var text: String = "    float pq = (cell.x + cell.y) / \(steps);\n"
        text += "    float ps = \(isTube ? "pq" : "0.0");\n"
        text += "    float ph = \(hue);\n"
        if parityCase.zero {
            let half: String = GLSLLiteral.float(Double(grid / 2))
            text += "    n = cell.x < \(half) ? vec3(0.0) : n;\n"
            text += "    v = cell.y < \(half) ? vec3(0.0) : v;\n"
        }
        let call: String = "\(shadeFunction)(\(parityCase.partClass.rawValue), n, v, ph, pq, ps)"
        text += "    vec3 o = vc_srgbEncode(vc_fitLuminance(\(call)));\n"
        return text
    }

    /// The parity fragment of a surface case: its program's source without `main`, the fit and colour includes (their
    /// guards make a repeat empty), then the shared cell preamble, the statements and the clamped colour.
    static func fragment(_ parityCase: ParityCase) -> String {
        let program: VaultProgram = program(of: parityCase.partClass)
        let source: String = ColorVaultsShaders.programSource(classIndex: program.rawValue).fragment
        return withoutMain(source) + "\n#include \"vc/fit.glsl\"\n#include \"vc/color.glsl\"\n"
            + ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase)
            + "    color = vec4(clamp(o, 0.0, 1.0), 1.0);\n}\n"
    }

    /// The gradient uniforms of the backdrop program (inner, outer, shape): the names the drawing writes
    /// (`ColorVaultsShaders.Uniform.backdropInner`, `.backdropOuter`, `.backdropShape`); nil when one of them is not
    /// an active uniform of `program`.
    static func backdropUniforms(_ program: ShaderProgram) -> (inner: String, outer: String, shape: String)? {
        let inner: String = ColorVaultsShaders.Uniform.backdropInner
        let outer: String = ColorVaultsShaders.Uniform.backdropOuter
        let shape: String = ColorVaultsShaders.Uniform.backdropShape
        for name in [inner, outer, shape] where frameUniforms.contains(name) || program.uniforms[name] == nil {
            return nil
        }
        return (inner, outer, shape)
    }

    // MARK: - Binding

    /// The grid states of `stateLevel` (see `GridStates`).
    static func gridStates() throws -> GridStates {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try ColorVaultsLitStillTests.entry(stateLevel, in: curriculum)
        let palette: VaultPalette = VaultPalette(name: entry.palette)
        let variety: VaultVariety = VaultVariety(entry: entry)
        let target: VaultSceneSnapshot = try ColorVaultsSceneCompiler.compile(entry.level, setting: entry.target,
                                                                              tier: tier)
        let start: VaultSceneSnapshot = try ColorVaultsSceneCompiler.compile(entry.level,
                                                                             setting: entry.level.startSetting,
                                                                             tier: tier)
        let solved: VaultStateUniforms = VaultStateUniforms(snapshot: target, level: entry.level, palette: palette,
                                                            variety: variety)
        let open: VaultStateUniforms = VaultStateUniforms(snapshot: start, level: entry.level, palette: palette,
                                                          variety: variety)
        XCTAssertTrue(solved.solved, "\(stateLevel) is solved at its target setting")
        XCTAssertFalse(open.solved, "\(stateLevel) is open at its start setting")
        let gate: Int = target.gates.first?.gate ?? 1
        return GridStates(solved: solved, open: open, palette: palette, variety: variety, gate: gate)
    }

    /// Writes the uniforms of one surface grid as the lit drawing writes them per draw: the look and variety
    /// (`setLookUniforms`), the solved or open states of the program's kind (`setStates`) and the beat (`setBeat`).
    static func bind(_ program: ShaderProgram, parityCase: ParityCase, look: VaultLook, states: GridStates) {
        let drawn: VaultProgram = Self.program(of: parityCase.partClass)
        let bound: VaultStateUniforms = parityCase.solved ? states.solved : states.open
        ColorVaultsShaders.setLookUniforms(program, look: look, variety: states.variety)
        ColorVaultsShaders.setStates(program, states: bound, kind: kind(of: drawn), gate: states.gate)
        ColorVaultsShaders.setBeat(program, beat: parityCase.beat, look: look)
    }

    /// Draws the surface cases of `list` on one host, each with the look of its own tier, and inspects each grid with
    /// the shared `ParityGrid.inspect` (probe "look-parity <case>", bound 2/255), failing on each problem and on a look
    /// of another tier than the case's. Returns the grids compared and the classes
    /// seen; the host is destroyed with no leaked GPU object.
    static func compareSurfaceGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, classes: Set<Int>) {
        let table: VaultLookTable = VaultLookTable.standard
        var items: [(parityCase: ParityCase, look: VaultLook)] = []
        for parityCase in list {
            let look: VaultLook = try table.look(tier: parityCase.tier)
            XCTAssertEqual(look.tier, parityCase.tier, "\(parityCase.name): the tier of the look")
            items.append((parityCase: parityCase, look: look))
        }
        let states: GridStates = try gridStates()
        var grids: Int = 0
        var classes: Set<Int> = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: {
            (item: (parityCase: ParityCase, look: VaultLook)) -> ParityScene in
            ParityScene(fragment: fragment(item.parityCase), name: "cv-parity-\(item.parityCase.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            bind(program, parityCase: item.parityCase, look: item.look, states: states)
                        })
        }, inspect: { (item: (parityCase: ParityCase, look: VaultLook), frame: ParityFrame) -> Void in
            let parityCase: ParityCase = item.parityCase
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: item.look, states: states), tolerance: toleranceBytes,
                name: name, probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { XCTFail(problem) }
            guard result.worst != nil else { return }
            grids += 1
            classes.insert(parityCase.partClass.rawValue)
        })
        XCTAssertEqual(leaked, 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, classes)
    }

    // MARK: - T-R03G1605-021

    func testProgramsDefineTheComparedFunction() {
        for program in VaultProgram.allCases where program != .backdrop {
            let source: String = ColorVaultsShaders.programSource(classIndex: program.rawValue).fragment
            XCTAssertTrue(source.contains("\(Self.shadeFunction)("),
                          "program \(program) shades with \(Self.shadeFunction)")
            XCTAssertTrue(source.contains("void main("), "program \(program) has a main")
            XCTAssertFalse(Self.withoutMain(source).contains("void main("), "program \(program): main is removable")
        }
        let backdrop: String = ColorVaultsShaders.programSource(classIndex: VaultProgram.backdrop.rawValue).fragment
        XCTAssertTrue(backdrop.contains("vc_radialBackdropQ("), "the backdrop program reads q by vc_radialBackdropQ")
        var names: Set<String> = []
        let all: [ParityCase] = Self.surfaceCases() + Self.zeroCases() + Self.backdropCases()
        for parityCase in all { names.insert(parityCase.name) }
        XCTAssertEqual(names.count, all.count, "every grid has its own name")
        XCTAssertEqual(Self.surfaceCases().count, 13, "12 surface cases, the tube at two beats")
        XCTAssertEqual(Self.zeroCases().count, 12, "one zero-vector grid per surface case")
        XCTAssertEqual(Self.backdropCases().count, VaultPalette.allCases.count, "one backdrop grid per palette")
    }

    func testSurfaceGridsMatchTheTwin() throws {
        let list: [ParityCase] = Self.surfaceCases()
        let result: (grids: Int, classes: Set<Int>) = try Self.compareSurfaceGrids(list, label: "surface grids")
        XCTAssertEqual(result.grids, list.count, "\(result.grids) surface grids compared, not \(list.count)")
        var every: Set<Int> = []
        for partClass in VaultPartClass.allCases where partClass != .backdrop { every.insert(partClass.rawValue) }
        XCTAssertEqual(result.classes, every, "every surface class has a grid: \(result.classes.sorted())")
    }

    func testZeroVectorCellsMatchTheTwin() throws {
        let list: [ParityCase] = Self.zeroCases()
        let result: (grids: Int, classes: Set<Int>) = try Self.compareSurfaceGrids(list, label: "zero-vector grids")
        XCTAssertEqual(result.grids, list.count, "\(result.grids) zero-vector grids compared, not \(list.count)")
    }

    // MARK: - T-R03G1609-023: every surface class at every look tier

    func testClassTierGridsMatchTheTwin() throws {
        let list: [ParityCase] = Self.classTierCases()
        let wanted: Int = Self.surfaceClassCount * (Self.tierCount - 1)
        XCTAssertEqual(list.count, wanted, "\(list.count) class grids of tiers 1 to 3, not \(wanted)")
        let result: (grids: Int, classes: Set<Int>) = try Self.compareSurfaceGrids(list, label: "class tier grids")
        XCTAssertEqual(result.grids, wanted, "\(result.grids) class tier grids compared, not \(wanted)")
        XCTAssertEqual(result.classes.count, Self.surfaceClassCount, "classes compared: \(result.classes.sorted())")

        // The tier must be able to fail: the expected colours of three classes differ from tier to tier.
        let states: GridStates = try Self.gridStates()
        for className in Self.tierSensitiveClasses {
            var tables: [[SIMD3<Int>]] = []
            for tier in 1..<Self.tierCount {
                let name: String = "\(className)-tier\(tier)"
                let found: ParityCase? = list.first { (parityCase: ParityCase) -> Bool in parityCase.name == name }
                let parityCase: ParityCase = try XCTUnwrap(found, "no grid \(name)")
                let look: VaultLook = try VaultLookTable.standard.look(tier: parityCase.tier)
                tables.append(Self.expectedTable(parityCase, look: look, states: states))
            }
            XCTAssertEqual(tables.count, Self.tierCount - 1, "\(className): one expected table per tier")
            for index in 1..<tables.count {
                XCTAssertFalse(tables[index - 1].isEmpty, "\(className): the expected table of tier \(index) is empty")
                XCTAssertTrue(tables[index - 1] != tables[index],
                              "\(className): tiers \(index) and \(index + 1) give the same colours")
            }
        }
    }

    func testEveryClassAndTierPairIsCovered() {
        let earlier: [ParityCase] = Self.surfaceCases()
        let added: [ParityCase] = Self.classTierCases()
        XCTAssertEqual(added.count, 33, "\(added.count) class grids of tiers 1 to 3")
        let addedPairs: Set<Int> = Self.tierPairs(added)
        XCTAssertEqual(addedPairs.count, 33, "\(addedPairs.count) different pairs in the new grids")
        for parityCase in added {
            XCTAssertTrue(parityCase.tier >= 1 && parityCase.tier < Self.tierCount,
                          "\(parityCase.name) is drawn at tier \(parityCase.tier)")
        }
        for parityCase in earlier {
            XCTAssertEqual(parityCase.tier, 0, "\(parityCase.name) is an earlier grid at tier 0")
        }

        var names: Set<String> = []
        let all: [ParityCase] = earlier + added + Self.zeroCases() + Self.backdropCases()
        for parityCase in all {
            XCTAssertTrue(names.insert(parityCase.name).inserted, "\(parityCase.name) names two grids")
        }

        var slots: [Int] = []
        for partClass in VaultPartClass.allCases where partClass != .backdrop { slots.append(partClass.rawValue) }
        let every: Set<Int> = ParityGrid.everyPair(slots: slots, tierCount: Self.tierCount)
        XCTAssertEqual(every.count, 44, "\(every.count) pairs of 11 classes and 4 tiers")
        let covered: Set<Int> = Self.tierPairs(earlier + added)
        for pair in every.subtracting(covered).sorted() {
            XCTFail("no grid for \(Self.pairName(pair))")
        }
        XCTAssertEqual(covered, every, "the grids cover exactly the 44 pairs")
    }

    func testBackdropMatchesTheTwin() throws {
        let look: VaultLook = try VaultLookTable.standard.look(tier: Self.tier)
        let list: [ParityCase] = Self.backdropCases()
        let source: String = ColorVaultsShaders.programSource(classIndex: VaultProgram.backdrop.rawValue).fragment
        let halfDiagonal: Double = Self.backdropHalfDiagonal
        var grids: Int = 0
        let leaked: Int = try ParityRun.draw(list, side: Self.grid, scene: { (parityCase: ParityCase) -> ParityScene in
            ParityScene(fragment: source, name: "cv-parity-\(parityCase.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            ColorVaultsShaders.setLookUniforms(program, look: look, variety: .neutral)
                            RadialBackdropFrame.setFrame(program, centre: SIMD2<Float>(0, 0),
                                                         halfDiagonal: Float(halfDiagonal))
                            guard let names = Self.backdropUniforms(program) else {
                                XCTFail("\(parityCase.name): no gradient uniforms in \(program.uniforms.keys.sorted())")
                                return
                            }
                            RadialBackdropFrame.setGradient(program, look.backdrop(parityCase.palette),
                                                            inner: names.inner, outer: names.outer,
                                                            shape: names.shape)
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
                    let colour: SIMD3<Double> = VaultShading.backdrop(q: q, look: look, palette: parityCase.palette)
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
        let scene: VaultUniformCountScene = VaultUniformCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.grid, height: Self.grid, time: 0)
        XCTAssertTrue(scene.failures.isEmpty, "program builds: \(scene.failures)")
        for program in VaultProgram.allCases {
            guard let count = scene.vectors[program.rawValue] else {
                XCTFail("program \(program) was not built")
                continue
            }
            print("PROBE uniform-vectors \(program) \(count)")
            XCTAssertLessThanOrEqual(count, Self.uniformBudget,
                                     "program \(program): \(count) vectors in \(scene.names[program.rawValue] ?? [])")
        }
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "uniform count: leaked GPU objects")
    }

    func testLookDigestIsPrinted() {
        let digest: String = VaultLookTable.standard.digest
        print("PROBE cv-look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        XCTAssertTrue(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        XCTAssertEqual(VaultLookTable.standard.digest, digest, "the digest is stable across reads")
    }
}
#endif
