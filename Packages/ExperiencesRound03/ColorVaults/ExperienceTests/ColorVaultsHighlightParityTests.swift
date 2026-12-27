// ColorVaultsHighlightParityTests — feature R03-G16-06 T-R03G1606-034 (agent G) (US3; FR-R03G1606-006;
// SC-R03G1606-007; research D6). The highlight variants 6 (vault), 7 (gate) and 8 (targets) of `ColorVaultsShaders`
// against the CPU twin `VaultShading.color(…, highlight:)`. Every grid is 64 × 64, drawn through the shared
// `ParityRun.draw` with the cells, hues, looks, states and setters of `ColorVaultsLookParityTests` (reused):
//   - testHighlightGridsMatchTheTwin: 11 grids (the open and filter tile, the passing and closed pointer, the lit floor
//     unsolved and solved, the dark floor, the held and dim beacon, the held star, the failing dark target's lamp) at
//     the standard gain, each within 2/255 of the twin. The code of a cell is ⌊x ÷ 8⌋ (0 … 7) and the covered range
//     2 … 5, so the fragment's own gate `vc_highlightCoveredRange` over the three uniforms written by
//     `HighlightUniforms.set` is compared too: every grid has covered and uncovered columns
//     (`PROBE highlight-parity <case> <maxError>`).
//   - testStrengthZeroAndUncoveredCodesEqualTheBaseProgram: the same 11 cases drawn by the base program, by the
//     variant at strength 0 over the whole part and by the variant at the standard gain over the codes 8 … 12 that no
//     cell has: the three frames are byte-equal (`PROBE highlight-off <case> equal=<bool>`).
//   - testVariantUniformVectorsStayWithinTheBudget: classes 6 … 8 have at most 44 uniform vectors by the counting rule
//     of `VaultUniformCountScene.count` (`PROBE uniform-vectors <class> <count>`).
//   - testBaseSourcesCarryNoHighlight: the sources 0 … 5 contain neither `CV_HIGHLIGHT` nor `u_highlight`; the three
//     variants contain both. The text itself is pinned by ColorVaultsGoldenFrameTests (R03-G16-09).
//   - testOutOfRangeSelectionDrawsThePlainFrame: on cv-081 a gate or room the snapshot lacks draws the plain frame in
//     the base classes; gate 1 and chamber 1 do change it; clearing restores it.
// Every host is destroyed with no leaked GPU object. No clock, no random source. Explicit types, plain loops.
#if os(iOS)
import ColorVaultsCore
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

/// Compiles the highlight variants once on the host's context and keeps their uniform vector counts; releases them at
/// teardown. Draws nothing (the variants' counterpart of `VaultUniformCountScene`).
@MainActor
final class VaultVariantCountScene: RenderScene {
    /// The uniform vectors per variant class, filled at setup.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per variant class (for the failure text).
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per class.
    private(set) var failures: [String] = []
    /// The programs built at setup.
    private var programs: [ShaderProgram] = []

    /// Builds each class of `ColorVaultsHighlightParityTests.variantClasses`.
    func setup(_ context: RenderContext) throws {
        for classIndex in ColorVaultsHighlightParityTests.variantClasses {
            let source: LitProgramSource = ColorVaultsShaders.programSource(classIndex: classIndex)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                programs.append(built)
                vectors[classIndex] = VaultUniformCountScene.count(built)
                names[classIndex] = built.uniforms.keys.sorted()
            } catch {
                failures.append("class \(classIndex): \(error)")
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
final class ColorVaultsHighlightParityTests: XCTestCase {
    /// The parity case of the R03-G16-05 grids (name, class, solved flag, beat, palette, zero vectors).
    typealias ParityCase = ColorVaultsLookParityTests.ParityCase
    /// The states the grids bind (cv-081 at its target and start settings).
    typealias GridStates = ColorVaultsLookParityTests.GridStates

    /// The highlight variant classes (data-model.md: vault 6, gate 7, targets 8).
    static let variantClasses: [Int] = [6, 7, 8]
    /// The define only the variants have.
    static let highlightDefine: String = "CV_HIGHLIGHT"
    /// The prefix of the three uniforms only the variants have.
    static let highlightUniform: String = "u_highlight"
    /// Cells per code column: the code of cell x is ⌊x ÷ 8⌋ (0 … 7).
    static let codeBand: Int = 8
    /// The covered codes of the parity grids (columns 16 … 47).
    static let coveredCodes: ClosedRange<Int> = 2...5
    /// Covered codes that no cell of a grid has.
    static let absentCodes: ClosedRange<Int> = 8...12
    /// The whole part (`HighlightUniforms.wholePart`).
    static let wholePart: ClosedRange<Int> = HighlightUniforms.wholePart...HighlightUniforms.wholePart
    /// The standard gain (0.5).
    static let gain: Double = VaultInputSettings.standard.highlightGain
    /// The frame edge of the out-of-range test, pixels.
    static let frameSize: Int = 256

    /// How a case is drawn: by the base program, or by its variant with a strength and covered codes.
    enum Mode: Int, CaseIterable, Sendable {
        case base
        case strengthZero
        case absent
    }

    /// One frame of the equality test.
    struct ModeItem: Sendable {
        let parityCase: ParityCase
        let mode: Mode
    }

    /// The 11 highlighted grids: every class the three variants draw, the lit floor unsolved and solved.
    static func highlightCases() -> [ParityCase] {
        var out: [ParityCase] = []
        out.append(ParityCase(name: "hl-tileOpen", partClass: .tileOpen))
        out.append(ParityCase(name: "hl-tileFilter", partClass: .tileFilter))
        out.append(ParityCase(name: "hl-pointerPass", partClass: .pointerPass))
        out.append(ParityCase(name: "hl-pointerClosed", partClass: .pointerClosed))
        out.append(ParityCase(name: "hl-floorLit-unsolved", partClass: .floorLit))
        out.append(ParityCase(name: "hl-floorLit-solved", partClass: .floorLit, solved: true))
        out.append(ParityCase(name: "hl-floorDark", partClass: .floorDark))
        out.append(ParityCase(name: "hl-beaconHeld", partClass: .beaconHeld))
        out.append(ParityCase(name: "hl-beaconDim", partClass: .beaconDim))
        out.append(ParityCase(name: "hl-starHeld", partClass: .starHeld))
        out.append(ParityCase(name: "hl-warn", partClass: .warn))
        return out
    }

    /// The variant class that draws `partClass` highlighted: the floors 6, tiles and pointers 7, beacons, star and lamp
    /// 8 (data-model.md §Highlight coverage); nil for a class no variant draws.
    static func variantClass(of partClass: VaultPartClass) -> Int? {
        switch partClass {
        case .floorLit, .floorDark: return 6
        case .tileOpen, .tileFilter, .pointerPass, .pointerClosed: return 7
        case .beaconHeld, .beaconDim, .starHeld, .warn: return 8
        case .tube, .backdrop: return nil
        }
    }

    /// The covered strength of cell column `cx` under `codes` at the standard gain (the twin of the fragment's gate).
    static func covered(_ cx: Int, codes: ClosedRange<Int>) -> Double {
        SelectionHighlight<Int>.covered(strength: gain, low: Double(codes.lowerBound), high: Double(codes.upperBound),
                                        code: cx / codeBand)
    }

    /// The twin's sRGB colour of cell (`cx`, `cy`) of `parityCase` with highlight strength `highlight`.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, highlight: Double, look: VaultLook,
                     states: GridStates) -> SIMD3<Double> {
        VaultShading.color(class: parityCase.partClass, normal: ParityGrid.normal(cx),
                           toViewer: ParityGrid.toViewer(cy), look: look,
                           hue: ColorVaultsLookParityTests.cellHue(cx, cy),
                           q: ColorVaultsLookParityTests.cellQ(cx, cy), solved: parityCase.solved, s: 0,
                           variety: states.variety, beat: parityCase.beat, highlight: highlight)
    }

    /// The expected bytes of a highlighted grid, row-major from the bottom row: covered columns with the gain, the
    /// others plain.
    static func expectedTable(_ parityCase: ParityCase, look: VaultLook, states: GridStates) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: ColorVaultsLookParityTests.grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, highlight: covered(cx, codes: coveredCodes), look: look, states: states)
        }
    }

    /// The covered cells of `parityCase` whose twin bytes differ from the plain ones.
    static func raisedCells(_ parityCase: ParityCase, look: VaultLook, states: GridStates) -> Int {
        var count: Int = 0
        for cy in 0..<ColorVaultsLookParityTests.grid {
            for cx in 0..<ColorVaultsLookParityTests.grid {
                let strength: Double = covered(cx, codes: coveredCodes)
                guard strength > 0 else { continue }
                let lit: SIMD3<Double> = twin(parityCase, cx: cx, cy: cy, highlight: strength, look: look,
                                              states: states)
                let plain: SIMD3<Double> = twin(parityCase, cx: cx, cy: cy, highlight: 0, look: look, states: states)
                var differs: Bool = false
                for c in 0..<3 where ParityGrid.byte(lit[c]) != ParityGrid.byte(plain[c]) { differs = true }
                if differs { count += 1 }
            }
        }
        return count
    }

    /// The statements of a grid's `main` after the cell preamble: q and hue of the cell as the R03-G16-05 grids, the
    /// code of its column and `vec3 o`, the encoded fitted colour. With `variant` the shading takes the covered
    /// strength of the variant's own uniforms as its last argument, else it is the base program's call.
    static func statements(_ parityCase: ParityCase, variant: Bool) -> String {
        var text: String = ColorVaultsLookParityTests.statements(parityCase)
        guard variant else { return text }
        let band: String = GLSLLiteral.float(Double(codeBand))
        let gate: String = "\(HighlightUniforms.strength), \(HighlightUniforms.code), \(HighlightUniforms.codeHigh)"
        let shade: String = ColorVaultsLookParityTests.shadeFunction
        let call: String = "\(shade)(\(parityCase.partClass.rawValue), n, v, ph, pq, ps, hs)"
        text += "    int code = int(floor(cell.x / \(band)) + 0.5);\n"
        text += "    float hs = vc_highlightCoveredRange(\(gate), code);\n"
        text += "    o = vc_srgbEncode(vc_fitLuminance(\(call)));\n"
        return text
    }

    /// The parity fragment of `parityCase` over program class `classIndex`'s own source without its `main`.
    static func fragment(_ parityCase: ParityCase, classIndex: Int, variant: Bool) -> String {
        let source: String = ColorVaultsShaders.programSource(classIndex: classIndex).fragment
        return ColorVaultsLookParityTests.withoutMain(source)
            + "\n#include \"vc/fit.glsl\"\n#include \"vc/color.glsl\"\n"
            + ParityGrid.glslCellPreamble(grid: ColorVaultsLookParityTests.grid)
            + statements(parityCase, variant: variant)
            + "    color = vec4(clamp(o, 0.0, 1.0), 1.0);\n}\n"
    }

    /// The parity scene of `parityCase` by its base program (`highlight` nil) or by its variant with the strength and
    /// codes of `highlight`; the look, states and beat are bound as the lit drawing binds them.
    static func scene(_ parityCase: ParityCase, name: String, look: VaultLook, states: GridStates,
                      highlight: (strength: Double, codes: ClosedRange<Int>)?) -> ParityScene {
        let base: Int = ColorVaultsLookParityTests.program(of: parityCase.partClass).rawValue
        let classIndex: Int = highlight == nil ? base : (variantClass(of: parityCase.partClass) ?? base)
        let text: String = fragment(parityCase, classIndex: classIndex, variant: highlight != nil)
        return ParityScene(fragment: text, name: name, setUniforms: { (program: ShaderProgram) -> Void in
            ColorVaultsLookParityTests.bind(program, parityCase: parityCase, look: look, states: states)
            if let highlight {
                HighlightUniforms.set(program, strength: highlight.strength, codes: highlight.codes)
            }
        })
    }

    /// The strength and codes of `mode`; nil for the base program.
    static func highlight(of mode: Mode) -> (strength: Double, codes: ClosedRange<Int>)? {
        switch mode {
        case .base: return nil
        case .strengthZero: return (0, wholePart)
        case .absent: return (gain, absentCodes)
        }
    }

    // MARK: - T-R03G1606-034

    func testHighlightGridsMatchTheTwin() throws {
        let look: VaultLook = try VaultLookTable.standard.look(tier: ColorVaultsLookParityTests.tier)
        let states: GridStates = try ColorVaultsLookParityTests.gridStates()
        let list: [ParityCase] = Self.highlightCases()
        var variants: Set<Int> = []
        for parityCase in list {
            if let variant = Self.variantClass(of: parityCase.partClass) { variants.insert(variant) }
            let raised: Int = Self.raisedCells(parityCase, look: look, states: states)
            print("PROBE highlight-raised \(parityCase.name) \(raised)")
            // The held star is already near white and is exempt from the rise (SC-007).
            if parityCase.partClass != .starHeld {
                XCTAssertGreaterThan(raised, 0, "\(parityCase.name): the highlight changes covered cells of the twin")
            }
        }
        XCTAssertEqual(variants, Set(Self.variantClasses), "every variant class has a grid")
        var grids: Int = 0
        let side: Int = ColorVaultsLookParityTests.grid
        let leaked: Int = try ParityRun.draw(list, side: side, scene: { (parityCase: ParityCase) -> ParityScene in
            Self.scene(parityCase, name: "cv-parity-\(parityCase.name).frag", look: look, states: states,
                       highlight: (Self.gain, Self.coveredCodes))
        }, inspect: { (parityCase: ParityCase, frame: ParityFrame) -> Void in
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: side,
                expected: Self.expectedTable(parityCase, look: look, states: states),
                tolerance: ColorVaultsLookParityTests.toleranceBytes, name: name,
                probe: "highlight-parity \(name)", issues: frame.issues)
            for problem in result.problems { XCTFail(problem) }
            if result.worst != nil { grids += 1 }
        })
        XCTAssertEqual(leaked, 0, "highlight grids: \(leaked) leaked GPU objects")
        XCTAssertEqual(grids, list.count, "\(grids) highlight grids compared, not \(list.count)")
    }

    func testStrengthZeroAndUncoveredCodesEqualTheBaseProgram() throws {
        let look: VaultLook = try VaultLookTable.standard.look(tier: ColorVaultsLookParityTests.tier)
        let states: GridStates = try ColorVaultsLookParityTests.gridStates()
        var items: [ModeItem] = []
        for parityCase in Self.highlightCases() {
            for mode in Mode.allCases { items.append(ModeItem(parityCase: parityCase, mode: mode)) }
        }
        let side: Int = ColorVaultsLookParityTests.grid
        var frames: [String: [Mode: [UInt8]]] = [:]
        let leaked: Int = try ParityRun.draw(items, side: side, scene: { (item: ModeItem) -> ParityScene in
            Self.scene(item.parityCase, name: "cv-off-\(item.parityCase.name)-\(item.mode.rawValue).frag", look: look,
                       states: states, highlight: Self.highlight(of: item.mode))
        }, inspect: { (item: ModeItem, frame: ParityFrame) -> Void in
            let name: String = "\(item.parityCase.name) \(item.mode)"
            if !frame.issues.isEmpty { XCTFail(ParityGrid.issuesProblem(name: name, issues: frame.issues)) }
            // The offscreen frame is drawn at the display scale, so it holds a whole number of pixels per grid cell.
            XCTAssertTrue(frame.width >= side && frame.width % side == 0, "\(name): width \(frame.width)")
            XCTAssertEqual(frame.height, frame.width, "\(name): the frame is square")
            XCTAssertEqual(frame.pixels.count, frame.width * frame.height * 4, "\(name): the frame is complete")
            frames[item.parityCase.name, default: [:]][item.mode] = frame.pixels
        })
        XCTAssertEqual(leaked, 0, "highlight off: \(leaked) leaked GPU objects")
        for parityCase in Self.highlightCases() {
            let drawn: [Mode: [UInt8]] = frames[parityCase.name] ?? [:]
            guard let base = drawn[.base], let zero = drawn[.strengthZero], let absent = drawn[.absent] else {
                XCTFail("\(parityCase.name): \(drawn.count) of \(Mode.allCases.count) frames drawn")
                continue
            }
            print("PROBE highlight-off \(parityCase.name) equal=\(zero == base && absent == base)")
            XCTAssertTrue(zero == base, "\(parityCase.name): strength 0 equals the base program")
            XCTAssertTrue(absent == base, "\(parityCase.name): an uncovered code equals the base program")
        }
    }

    func testVariantUniformVectorsStayWithinTheBudget() throws {
        let scene: VaultVariantCountScene = VaultVariantCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let side: Int = ColorVaultsLookParityTests.grid
        _ = try host.renderOffscreen(width: side, height: side, time: 0)
        XCTAssertTrue(scene.failures.isEmpty, "variant builds: \(scene.failures)")
        let highlightNames: [String] = [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh]
        for classIndex in Self.variantClasses {
            guard let count = scene.vectors[classIndex] else {
                XCTFail("class \(classIndex) was not built")
                continue
            }
            let names: [String] = scene.names[classIndex] ?? []
            print("PROBE uniform-vectors \(classIndex) \(count)")
            XCTAssertLessThanOrEqual(count, ColorVaultsLookParityTests.uniformBudget,
                                     "class \(classIndex): \(count) vectors in \(names)")
            for name in highlightNames {
                XCTAssertTrue(names.contains(name), "class \(classIndex): \(name) is active")
            }
        }
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "variant count: leaked GPU objects")
    }

    func testBaseSourcesCarryNoHighlight() {
        for program in VaultProgram.allCases {
            let source: LitProgramSource = ColorVaultsShaders.programSource(classIndex: program.rawValue)
            for text in [source.vertex, source.fragment] {
                XCTAssertFalse(text.contains(Self.highlightDefine), "\(program): no \(Self.highlightDefine)")
                XCTAssertFalse(text.contains(Self.highlightUniform), "\(program): no \(Self.highlightUniform)")
            }
        }
        for classIndex in Self.variantClasses {
            let text: String = ColorVaultsShaders.programSource(classIndex: classIndex).fragment
            XCTAssertTrue(text.contains("#define \(Self.highlightDefine)"), "class \(classIndex): the define")
            XCTAssertTrue(text.contains(Self.highlightUniform), "class \(classIndex): the uniforms")
        }
    }

    func testOutOfRangeSelectionDrawsThePlainFrame() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try ColorVaultsLitStillTests.entry("cv-081", in: curriculum)
        let drawing: ColorVaultsLitDrawing = try ColorVaultsLitStillTests.drawing(
            entry, setting: entry.level.startSetting, look: try ColorVaultsLitStillTests.look(0))
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = Self.frameSize
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        let chambers: Int = entry.level.parents.count
        let outside: [VaultSelection] = [
            .gate(-1), .gate(0), .gate(chambers), .gate(chambers + 3), .room(-1), .room(chambers), .room(12), .room(99),
        ]
        for selection in outside {
            drawing.setHighlight(selection, gain: Self.gain)
            let frame: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertTrue(frame == plain, "\(selection): an out-of-range selection draws the plain frame")
            for part in drawing.snapshot.parts {
                let label: String = "\(selection) \(part.kind) \(part.index)"
                XCTAssertEqual(drawing.highlight(part.kind, part.index).strength, 0, "\(label): no strength")
                XCTAssertEqual(drawing.programClass(part.kind, part.index), VaultProgram(kind: part.kind).rawValue,
                               "\(label): the base class")
            }
        }
        for selection in [VaultSelection.gate(1), VaultSelection.room(1)] {
            drawing.setHighlight(selection, gain: Self.gain)
            let frame: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertFalse(frame == plain, "\(selection): a selection of the level changes the frame")
        }
        for gain in [0, -1, Double.nan] {
            drawing.setHighlight(.gate(1), gain: gain)
            let frame: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertTrue(frame == plain, "gain \(gain) highlights nothing")
        }
        drawing.setHighlight(nil, gain: Self.gain)
        let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertTrue(cleared == plain, "clearing restores the plain frame")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        ColorVaultsLitStillTests.finish(host, "out of range")
    }
}
#endif
