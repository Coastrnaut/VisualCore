// PhotonOrchardHighlightParityTests — feature R03-G17-06 T-R03G1706-039 (agent H) (US3; FR-R03G1706-006;
// SC-R03G1706-007; pre-mortem 1 and 2; contracts/interaction.md §Drawing and §Shader variants; research D4 and D5).
// The highlight variants 10 … 13 against the CPU twin `OrchardShading.highlighted`, and what they must leave alone:
//   - testHighlightGridsMatchTheTwin: ten grids, one per class a variant draws. 64 × 64 cells of the shared parity
//     geometry, drawn by the shared `ParityRun` (a 64-point view at the display scale; `ParityGrid.inspect` reads one
//     pixel per cell). Cell column x has code ⌊x ÷ 8⌋; codes 2 … 5 are covered at gain 0.5. Every cell is within
//     2/255 of the twin, before any glow. The same grid at strength 0 and with covered codes no cell has equals the
//     base program's grid byte for byte.
//   - testHighlightThroughPrismGlassMatchesTheTwin: opaque bands, a highlighted body and one plain body before it,
//     both of variant class 11 through the shared `LitPartDrawing`, 64 × 64 pixels at scale 1: within 2/255 of the
//     twin's own two-step blend, rounded to bytes after each layer as the target stores it.
//   - testVariantUniformVectorsStayWithinTheBudget: at most 25 active uniform vectors per variant, limit 32.
//   - testUnselectedFrameIsUnchanged, testSelectedBodyKeepsTheBlendingOrder, testHighlightBuildsOnceAndReleases: the
//     lit drawing of po-081 (4 prisms, 2 fruits, 2 lanterns) at its start setting, tier 0, beat 0, authored camera,
//     without glow, 256 × 256 pixels at scale 1.
//   - testBaseSourcesHaveNoHighlight: the texts of classes 0 … 8, 9 and 10 … 13.
// A missing GL context throws and fails the test. Every host is destroyed with no leaked GPU object. No clock, no
// random source.
#if os(iOS)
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

/// Compiles the highlight variants once on the host's context and keeps their uniform vector counts; releases them at
/// teardown. Draws nothing (the variants' counterpart of `OrchardUniformCountScene`).
@MainActor
final class OrchardVariantCountScene: RenderScene {
    /// The uniform vectors per variant class, filled at setup.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per variant class (for the failure text).
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per class.
    private(set) var failures: [String] = []
    /// The programs built at setup.
    private var programs: [ShaderProgram] = []

    /// Builds each class of `PhotonOrchardHighlightParityTests.variantClasses`.
    func setup(_ context: RenderContext) throws {
        for classIndex in PhotonOrchardHighlightParityTests.variantClasses {
            let source: LitProgramSource = PhotonOrchardShaders.programSource(classIndex: classIndex)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                programs.append(built)
                vectors[classIndex] = OrchardUniformCountScene.count(built)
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

/// Draws background bands, a highlighted prism body and one plain prism body before it, both of variant class 11,
/// through the shared `LitPartDrawing`: the blend, the culling and the depth writes are the shared drawing's own.
@MainActor
final class OrchardGlassHighlightScene: RenderScene {
    /// The class of the background quad (an opaque class).
    nonisolated static let backClass: Int = OrchardProgram.backdrop.rawValue
    /// The class of both bodies: the prism bodies' highlight variant.
    nonisolated static let bodyClass: Int = 11
    /// The key of the highlighted body; key 0 is the background and key 2 the plain body.
    nonisolated static let selectedKey: Int = 1

    /// The shared part drawing.
    let drawing: LitPartDrawing<Int>
    /// The encoded background colour of each band, bottom band first.
    let bands: [SIMD3<Double>]
    /// The look and variety of the bodies.
    let look: OrchardLook
    let variety: OrchardVariety
    /// The error of the last draw, or nil.
    private(set) var failure: String?

    /// The scene of a highlighted and a plain body of class `partClass` over `bands`, handed far to near.
    init(partClass: OrchardPartClass, bands: [SIMD3<Double>], look: OrchardLook, variety: OrchardVariety) {
        self.bands = bands
        self.look = look
        self.variety = variety
        let body: String = PhotonOrchardHighlightParityTests.glassFragment(partClass)
        let back: String = PhotonOrchardLookParityTests.bandFragment(bands.count)
        let vertex: String = OrchardCompositeScene.vertex
        drawing = LitPartDrawing<Int>(label: "photon-orchard-glass-highlight") { (index: Int) -> LitProgramSource in
            LitProgramSource.expanded(vertex: vertex, fragment: index == Self.bodyClass ? body : back,
                                      vertexName: "po-glass.vert", fragmentName: "po-glass-\(index).frag")
        }
        drawing.translucentClasses = [Self.bodyClass]
        let parts: [LitPart<Int>] = [
            LitPart(key: 0, mesh: OrchardCompositeScene.quad(z: 0.5), programClass: Self.backClass),
            LitPart(key: Self.selectedKey, mesh: OrchardCompositeScene.quad(z: 0.25), programClass: Self.bodyClass),
            LitPart(key: 2, mesh: OrchardCompositeScene.quad(z: 0), programClass: Self.bodyClass),
        ]
        drawing.update(parts)
    }

    func setup(_ context: RenderContext) throws {
        drawing.markNeedsSync()
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        var colours: [Float] = []
        for band in bands {
            colours.append(Float(band.x))
            colours.append(Float(band.y))
            colours.append(Float(band.z))
            colours.append(1)
        }
        let size: SIMD2<Float> = SIMD2<Float>(Float(context.pixelWidth), Float(context.pixelHeight))
        let gain: Double = PhotonOrchardHighlightParityTests.gain
        do {
            try drawing.draw(context: context, order: [Self.backClass, Self.bodyClass]) {
                (key: Int, classIndex: Int, program: ShaderProgram) -> Void in
                program.setIfPresent("u_resolution", size)
                program.setIfPresent("u_bands", vec4Floats: colours)
                guard classIndex == Self.bodyClass else { return }
                PhotonOrchardShaders.setLookUniforms(program, look: self.look, variety: self.variety)
                HighlightUniforms.set(program, strength: key == Self.selectedKey ? gain : 0,
                                      code: HighlightUniforms.wholePart)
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
final class PhotonOrchardHighlightParityTests: XCTestCase {
    /// The recorded look parity suite, whose cells, states and fragments these tests reuse.
    typealias Look = PhotonOrchardLookParityTests
    /// The recorded lit still suite, whose entries, drawings and leak check these tests reuse.
    typealias Still = PhotonOrchardLitStillTests

    /// The highlight variant classes: emitters 10, prism bodies 11, fruits 12, pointers 13.
    nonisolated static let variantClasses: [Int] = [10, 11, 12, 13]
    /// The unused class between the programs and the variants.
    static let unusedClass: Int = 9
    /// The define only the variants have.
    static let highlightDefine: String = "PO_HIGHLIGHT"
    /// The prefix of the three uniforms only the variants have.
    static let highlightUniform: String = "u_highlight"
    /// Cells per code column: the code of cell column x is ⌊x ÷ 8⌋ (0 … 7).
    nonisolated static let codeBand: Int = 8
    /// The covered codes of the parity grids (columns 16 … 47).
    static let coveredCodes: ClosedRange<Int> = 2...5
    /// Covered codes that no cell of a grid has.
    static let absentCodes: ClosedRange<Int> = 8...12
    /// The standard gain, 0.5.
    static let gain: Double = OrchardInputSettings.standard.highlightGain
    /// The most active uniform vectors of a variant (contract: 25 declared, limit 32).
    static let variantBudget: Int = 25
    /// The level of the drawing tests: 4 prisms, 2 fruits and 2 lanterns.
    static let levelID: String = "po-081"
    /// The strength that selects a body without a visible change.
    static let faint: Double = 1e-9

    /// One class a variant draws.
    struct HighlightCase: Sendable {
        /// The printed name.
        let name: String
        /// The variant class, 10 … 13.
        let variant: Int
        /// The surface class.
        let partClass: OrchardPartClass
    }

    /// How a case is drawn.
    enum Mode: Int, CaseIterable, Sendable {
        /// The variant, codes 2 … 5 covered at the standard gain.
        case covered
        /// The base program.
        case base
        /// The variant at strength 0.
        case zero
        /// The variant at the standard gain with covered codes no cell has.
        case absent
    }

    /// One frame of the grid test.
    struct GridItem: Sendable {
        let highlight: HighlightCase
        let mode: Mode
    }

    /// The ten cases: every class of every variant (data-model.md §Highlight).
    static func cases() -> [HighlightCase] {
        var out: [HighlightCase] = []
        let table: [(variant: Int, classes: [OrchardPartClass])] = [
            (10, [.lantern, .badge]), (11, [.prismLit, .prismDark]),
            (12, [.crystalRipe, .crystalDark, .warn, .badge]), (13, [.pointerTurn, .pointerPinned]),
        ]
        for row in table {
            for partClass in row.classes {
                out.append(HighlightCase(name: "hl\(row.variant)-\(partClass)", variant: row.variant,
                                         partClass: partClass))
            }
        }
        return out
    }

    // MARK: - Twin

    /// The covered strength of cell column `cx` in the grids of `coveredCodes` at the standard gain.
    static func covered(_ cx: Int) -> Double {
        let code: Int = cx / codeBand
        return SelectionHighlight<Int>.covered(strength: gain, low: Double(coveredCodes.lowerBound),
                                               high: Double(coveredCodes.upperBound), code: code)
    }

    /// The twin's encoded colour of cell (`cx`, `cy`) of `partClass` with highlight strength `strength`.
    static func twin(_ partClass: OrchardPartClass, cx: Int, cy: Int, hue: Int, strength: Double, look: OrchardLook,
                     variety: OrchardVariety) -> SIMD3<Double> {
        let fraction: Double = Look.cellFraction(cx, cy)
        let plain: SIMD3<Double> = OrchardShading.colour(
            partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy), look: look, variety: variety,
            hue: hue, height: fraction, beam: nil, s: fraction, beat: 0)
        let lit: SIMD3<Double> = OrchardShading.highlighted(plain, part: partClass, hue: hue, look: look,
                                                            strength: strength)
        return Look.encoded(lit)
    }

    /// The covered cells of `partClass` whose twin bytes differ from the plain ones.
    static func raisedCells(_ partClass: OrchardPartClass, look: OrchardLook, variety: OrchardVariety) -> Int {
        var count: Int = 0
        for cy in 0..<Look.grid {
            for cx in 0..<Look.grid {
                let strength: Double = covered(cx)
                guard strength > 0 else { continue }
                let hue: Int = Look.cellHue(cx, cy)
                let lit: SIMD3<Double> = twin(partClass, cx: cx, cy: cy, hue: hue, strength: strength, look: look,
                                              variety: variety)
                let plain: SIMD3<Double> = twin(partClass, cx: cx, cy: cy, hue: hue, strength: 0, look: look,
                                                variety: variety)
                var differs: Bool = false
                for c in 0..<3 where ParityGrid.byte(lit[c]) != ParityGrid.byte(plain[c]) { differs = true }
                if differs { count += 1 }
            }
        }
        return count
    }

    // MARK: - Fragments

    /// `source` without its `out` declarations and without its `main` function (brace-matched), so a parity `main`
    /// with the shared cell preamble's `out vec4 color` can follow. Cost: O(text). Deterministic.
    nonisolated static func withoutMain(_ source: String) -> String {
        var kept: [String] = []
        for line in source.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed: String = line.trimmingCharacters(in: .whitespaces)
            let isOutput: Bool = trimmed.hasPrefix("out ") && trimmed.hasSuffix(";") && !trimmed.contains("(")
            if !isOutput { kept.append(String(line)) }
        }
        let text: String = kept.joined(separator: "\n")
        guard let start: Range<String.Index> = text.range(of: "void main(") else { return text }
        var depth: Int = 0
        var index: String.Index = start.upperBound
        while index < text.endIndex {
            let character: Character = text[index]
            index = text.index(after: index)
            if character == "{" { depth += 1 }
            if character == "}" {
                depth -= 1
                if depth == 0 { break }
            }
        }
        return String(text[..<start.lowerBound]) + String(text[index...])
    }

    /// The parity fragment of `item`: the drawn program's own source without its `main`, the shared cell preamble, the
    /// cell's fraction and hue as in the recorded grids, and the encoded fitted colour. A variant passes the colour
    /// through its own `po_highlighted` with the covered strength of its own uniforms.
    static func fragment(_ item: GridItem) -> String {
        let highlight: HighlightCase = item.highlight
        let drawn: Int = item.mode == .base
            ? PhotonOrchardShaders.baseProgram(of: highlight.variant) : highlight.variant
        let number: Int = highlight.partClass.rawValue
        let band: String = GLSLLiteral.float(Double(Look.hueBand))
        let stride: String = GLSLLiteral.float(Double(Look.hueRowStride))
        let steps: String = GLSLLiteral.float(Double(Look.wheelSteps))
        let codeWidth: String = GLSLLiteral.float(Double(codeBand))
        let gate: String = "\(HighlightUniforms.strength), \(HighlightUniforms.code), \(HighlightUniforms.codeHigh)"
        var text: String = withoutMain(PhotonOrchardShaders.programSource(classIndex: drawn).fragment)
        text += "\n"
        text += ParityGrid.glslCellPreamble(grid: Look.grid)
        text += "    float t = (cell.x + cell.y) / \(GLSLLiteral.float(Double(Look.gridSteps)));\n"
        text += "    float k = mod(floor(cell.x / \(band)) + \(stride) * floor(cell.y / \(band)), \(steps));\n"
        text += "    vec3 linear = \(Look.shadeFunction)(\(number), n, v, k, t, t);\n"
        if item.mode != .base {
            text += "    int code = int(floor(cell.x / \(codeWidth)) + 0.5);\n"
            text += "    float hs = vc_highlightCoveredRange(\(gate), code);\n"
            text += "    linear = po_highlighted(linear, \(number), k, hs);\n"
        }
        text += "    color = vec4(vc_srgbEncode(vc_fitLuminance(linear)), 1.0);\n}\n"
        return text
    }

    /// The glass test's body fragment: a body of `partClass` at the cell's normal, view and height, highlighted by the
    /// variant's own uniforms and written as the prism program writes it, premultiplied by `u_film.w`.
    nonisolated static func glassFragment(_ partClass: OrchardPartClass) -> String {
        let source: String = PhotonOrchardShaders.programSource(classIndex: OrchardGlassHighlightScene.bodyClass)
            .fragment
        let number: Int = partClass.rawValue
        let gate: String = "\(HighlightUniforms.strength), \(HighlightUniforms.code), \(HighlightUniforms.codeHigh)"
        var text: String = withoutMain(source)
        text += "\n"
        text += ParityGrid.glslCellPreamble(grid: PhotonOrchardLookParityTests.grid)
        text += "    float t = (cell.x + cell.y) / "
        text += "\(GLSLLiteral.float(Double(PhotonOrchardLookParityTests.gridSteps)));\n"
        text += "    vec3 linear = \(PhotonOrchardLookParityTests.shadeFunction)(\(number), n, v, 0.0, t, 0.0);\n"
        text += "    float hs = vc_highlightCoveredRange(\(gate), 0);\n"
        text += "    linear = po_highlighted(linear, \(number), 0.0, hs);\n"
        text += "    color = vec4(vc_srgbEncode(vc_fitLuminance(linear)) * u_film.w, u_film.w);\n}\n"
        return text
    }

    /// The part kind whose states variant class `variant` reads, by hand from the contract's table: 10 the emitters, 12
    /// the fruits, 11 and 13 the prisms.
    static func partKind(ofVariant variant: Int) -> PhotonPartKind {
        switch variant {
        case 10: return .emitters
        case 12: return .fruits
        default: return .prism
        }
    }

    /// The parity scene of `item`, its look, states, beat and highlight bound as the lit drawing binds them.
    static func scene(_ item: GridItem, look: OrchardLook, variety: OrchardVariety,
                      uploads: [String: [Float]]) -> ParityScene {
        let kind: PhotonPartKind = partKind(ofVariant: item.highlight.variant)
        let mode: Mode = item.mode
        let name: String = "po-parity-\(item.highlight.name)-\(mode.rawValue).frag"
        return ParityScene(fragment: fragment(item), name: name, setUniforms: { (built: ShaderProgram) -> Void in
            PhotonOrchardShaders.setLookUniforms(built, look: look, variety: variety)
            PhotonOrchardShaders.setStates(built, uploads: uploads, kind: kind, index: 0, uncoded: false)
            PhotonOrchardShaders.setBeat(built, beat: 0, look: look)
            switch mode {
            case .covered: HighlightUniforms.set(built, strength: gain, codes: coveredCodes)
            case .base: break
            case .zero: HighlightUniforms.set(built, strength: 0, code: HighlightUniforms.wholePart)
            case .absent: HighlightUniforms.set(built, strength: gain, codes: absentCodes)
            }
        })
    }

    // MARK: - Drawing helpers

    /// The lit drawing of `levelID` at its start setting, tier 0, beat 0, without glow.
    static func startDrawing() throws -> PhotonOrchardLitDrawing {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Still.entry(levelID, in: curriculum)
        let play: PhotonOrchardPlay = PhotonOrchardPlay(level: entry.level)
        return try Still.drawing(entry, setting: play.setting, look: try Still.look(0))
    }

    /// Checks that `drawing` drew lit with every code and that `host` reported no error, then destroys the host and
    /// checks for leaks.
    static func finish(_ host: RenderHost, _ drawing: PhotonOrchardLitDrawing, _ label: String) {
        XCTAssertNil(drawing.fallbackReason, "\(label): \(drawing.fallbackReason ?? "")")
        XCTAssertNil(drawing.codeReason, "\(label): \(drawing.codeReason ?? "")")
        XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
        Still.finish(host, label)
    }

    /// The largest byte difference between two stills of one size; nil when their sizes differ.
    static func largestDifference(_ a: StillImage, _ b: StillImage) -> Int? {
        guard a.width == b.width, a.height == b.height, a.rgba.count == b.rgba.count else { return nil }
        var worst: Int = 0
        for i in 0..<a.rgba.count {
            let difference: Int = abs(Int(a.rgba[i]) - Int(b.rgba[i]))
            worst = max(worst, difference)
        }
        return worst
    }

    // MARK: - T-R03G1706-039

    func testHighlightGridsMatchTheTwin() throws {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: Look.tier)
        let states: (variety: OrchardVariety, uploads: [String: [Float]]) = try Look.gridStates()
        let list: [HighlightCase] = Self.cases()
        var items: [GridItem] = []
        var variants: Set<Int> = []
        for highlight in list {
            variants.insert(highlight.variant)
            let raised: Int = Self.raisedCells(highlight.partClass, look: look, variety: states.variety)
            print("PROBE highlight-raised \(highlight.name) \(raised)")
            XCTAssertGreaterThan(raised, 0, "\(highlight.name): the highlight changes covered cells of the twin")
            for mode in Mode.allCases { items.append(GridItem(highlight: highlight, mode: mode)) }
        }
        XCTAssertEqual(variants, Set(Self.variantClasses), "every variant class has a grid")
        XCTAssertEqual(list.count, 10, "ten highlighted classes")

        let side: Int = Look.grid
        var grids: Int = 0
        var frames: [String: [Mode: [UInt8]]] = [:]
        let leaked: Int = try ParityRun.draw(items, side: side, scene: { (item: GridItem) -> ParityScene in
            Self.scene(item, look: look, variety: states.variety, uploads: states.uploads)
        }, inspect: { (item: GridItem, frame: ParityFrame) -> Void in
            let name: String = "\(item.highlight.name) \(item.mode)"
            guard item.mode == .covered else {
                if !frame.issues.isEmpty { XCTFail(ParityGrid.issuesProblem(name: name, issues: frame.issues)) }
                XCTAssertTrue(ParityGrid.covers(pixels: frame.pixels, width: frame.width, height: frame.height,
                                                grid: side), "\(name): the frame holds the grid")
                frames[item.highlight.name, default: [:]][item.mode] = frame.pixels
                return
            }
            let expected: [SIMD3<Int>] = ParityGrid.expectedTable(grid: side) {
                (cx: Int, cy: Int) -> SIMD3<Double> in
                Self.twin(item.highlight.partClass, cx: cx, cy: cy, hue: Look.cellHue(cx, cy),
                          strength: Self.covered(cx), look: look, variety: states.variety)
            }
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: side, expected: expected,
                tolerance: Look.toleranceBytes, name: name, probe: "highlight-parity \(item.highlight.name)",
                issues: frame.issues)
            for problem in result.problems { XCTFail(problem) }
            if result.worst != nil { grids += 1 }
        })
        XCTAssertEqual(leaked, 0, "highlight grids: \(leaked) leaked GPU objects")
        XCTAssertEqual(grids, list.count, "\(grids) highlight grids compared, not \(list.count)")
        for highlight in list {
            let drawn: [Mode: [UInt8]] = frames[highlight.name] ?? [:]
            guard let base = drawn[.base], let zero = drawn[.zero], let absent = drawn[.absent] else {
                XCTFail("\(highlight.name): \(drawn.count) of 3 unhighlighted frames drawn")
                continue
            }
            print("PROBE highlight-off \(highlight.name) equal=\(zero == base && absent == base)")
            XCTAssertTrue(zero == base, "\(highlight.name): strength 0 equals the base program")
            XCTAssertTrue(absent == base, "\(highlight.name): an uncovered code equals the base program")
        }
    }

    func testHighlightThroughPrismGlassMatchesTheTwin() throws {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: Look.tier)
        let variety: OrchardVariety = .neutral
        var bands: [SIMD3<Double>] = []
        for back in Look.backgrounds(look: look, variety: variety) { bands.append(back.colour) }
        XCTAssertEqual(bands.count * Look.hueBand, Look.grid, "the bands fill the grid")
        let side: Int = Look.grid
        for partClass in [OrchardPartClass.prismLit, OrchardPartClass.prismDark] {
            let name: String = "glass-highlight \(partClass)"
            let alpha: Double = OrchardShading.opacity(partClass, look: look)
            XCTAssertEqual(alpha, look.prismAlpha, "\(name): the body is translucent")
            let scene: OrchardGlassHighlightScene = OrchardGlassHighlightScene(partClass: partClass, bands: bands,
                                                                               look: look, variety: variety)
            let host: RenderHost = try RenderHost(scene: scene)
            let image: StillImage = try host.renderOffscreen(width: side, height: side, time: 0)
            XCTAssertNil(scene.failure, "\(name): \(scene.failure ?? "")")
            XCTAssertNil(host.lastError, "\(name): \(String(describing: host.lastError))")
            XCTAssertEqual(host.destroyCountingLeaks(), 0, "\(name): leaked GPU objects")
            guard image.rgba.count == side * side * 4 else {
                XCTFail("\(name): \(image.width) × \(image.height) pixels")
                continue
            }
            var worst: Int = 0
            var raised: Int = 0
            for cy in 0..<side {
                let behind: SIMD3<Double> = Look.stored(bands[cy / Look.hueBand])
                for cx in 0..<side {
                    let plain: SIMD3<Double> = Self.twin(partClass, cx: cx, cy: cy, hue: 0, strength: 0, look: look,
                                                         variety: variety)
                    let lit: SIMD3<Double> = Self.twin(partClass, cx: cx, cy: cy, hue: 0, strength: Self.gain,
                                                       look: look, variety: variety)
                    // Premultiplied blending, rounded to the stored byte after each layer: the highlighted body over
                    // the band, then the plain body over both.
                    let far: SIMD3<Double> = Look.stored(lit * alpha + behind * (1 - alpha))
                    let near: SIMD3<Double> = Look.stored(plain * alpha + far * (1 - alpha))
                    let farPlain: SIMD3<Double> = Look.stored(plain * alpha + behind * (1 - alpha))
                    let nearPlain: SIMD3<Double> = Look.stored(plain * alpha + farPlain * (1 - alpha))
                    if near != nearPlain { raised += 1 }
                    // Stills are stored top row first; cell row 0 is the bottom row.
                    let i: Int = ((side - 1 - cy) * side + cx) * 4
                    for c in 0..<3 {
                        let difference: Int = abs(Int(image.rgba[i + c]) - ParityGrid.byte(near[c]))
                        worst = max(worst, difference)
                    }
                }
            }
            print("PROBE \(name) max=\(worst) raised=\(raised)")
            XCTAssertGreaterThan(raised, 0, "\(name): the highlight shows through the glass")
            XCTAssertLessThanOrEqual(worst, Look.toleranceBytes, "\(name): max error \(worst)/255")
        }
    }

    func testVariantUniformVectorsStayWithinTheBudget() throws {
        let scene: OrchardVariantCountScene = OrchardVariantCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Look.grid, height: Look.grid, time: 0)
        XCTAssertTrue(scene.failures.isEmpty, "variant builds: \(scene.failures)")
        XCTAssertLessThan(Self.variantBudget, Look.uniformBudget, "the variants keep a reserve")
        for classIndex in Self.variantClasses {
            guard let count = scene.vectors[classIndex] else {
                XCTFail("class \(classIndex) was not built")
                continue
            }
            let names: [String] = scene.names[classIndex] ?? []
            print("PROBE uniform-vectors \(classIndex) \(count)")
            XCTAssertLessThanOrEqual(count, Self.variantBudget, "class \(classIndex): \(count) vectors in \(names)")
            XCTAssertTrue(names.contains(HighlightUniforms.strength), "class \(classIndex): the strength is active")
            // A whole-part variant (11 and 13) may ignore the codes, and the compiler then drops them.
            guard classIndex == 10 || classIndex == 12 else { continue }
            XCTAssertTrue(names.contains(HighlightUniforms.code), "class \(classIndex): the low code is active")
            XCTAssertTrue(names.contains(HighlightUniforms.codeHigh), "class \(classIndex): the high code is active")
        }
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "variant count: leaked GPU objects")
    }

    func testUnselectedFrameIsUnchanged() throws {
        let drawing: PhotonOrchardLitDrawing = try Self.startDrawing()
        let host: RenderHost = try RenderHost(scene: drawing)
        let first: StillImage = try Still.still(host)
        XCTAssertGreaterThan(StillProbe.litPixels(first), 0, "the first frame shows the scene")
        XCTAssertNil(drawing.highlighted, "nothing is highlighted at first")
        drawing.setHighlight(nil, gain: Self.gain)
        let unselected: StillImage = try Still.still(host)
        XCTAssertTrue(unselected == first, "nil draws the first frame")
        XCTAssertTrue(drawing.variantKinds.isEmpty, "nil hands no variant copy")

        let selections: [OrchardSelection] = [.prism(1), .fruit(0), .lantern(0)]
        for selection in selections {
            drawing.setHighlight(selection, gain: Self.gain)
            XCTAssertEqual(drawing.highlighted, selection, "\(selection) is highlighted")
            XCTAssertEqual(drawing.highlightStrength, Self.gain, "\(selection): the strength")
            let selected: StillImage = try Still.still(host)
            XCTAssertFalse(selected == first, "\(selection): the highlight shows")
            drawing.setHighlight(nil, gain: Self.gain)
            let cleared: StillImage = try Still.still(host)
            XCTAssertTrue(cleared == first, "\(selection): clearing draws the first frame again")
        }
        drawing.setHighlight(.prism(1), gain: 0)
        let ungained: StillImage = try Still.still(host)
        XCTAssertTrue(ungained == first, "a gain of 0 draws the first frame")
        drawing.setHighlight(.prism(99), gain: Self.gain)
        let missing: StillImage = try Still.still(host)
        XCTAssertTrue(missing == first, "a prism the snapshot lacks draws the first frame")
        Self.finish(host, drawing, "unselected frame")
    }

    func testSelectedBodyKeepsTheBlendingOrder() throws {
        let drawing: PhotonOrchardLitDrawing = try Self.startDrawing()
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Still.still(host)
        XCTAssertGreaterThan(StillProbe.litPixels(plain), 0, "the first frame shows the scene")
        let prisms: Int = drawing.snapshot.prisms.count
        XCTAssertEqual(prisms, 4, "\(Self.levelID) has four prisms")
        for prism in 0..<prisms {
            drawing.setHighlight(.prism(prism), gain: Self.faint)
            // The faint highlight is a real one: its codes and variant copies are handed.
            XCTAssertNotNil(drawing.highlightCodes(of: .prism, index: prism), "prism \(prism) is covered")
            XCTAssertTrue(drawing.variantKinds.contains(.prism), "prism \(prism): the variant copies are handed")
            let faint: StillImage = try Still.still(host)
            let worst: Int = try XCTUnwrap(Self.largestDifference(faint, plain), "prism \(prism): one frame size")
            print("PROBE highlight-order \(Self.levelID) \(prism) \(worst)")
            XCTAssertLessThanOrEqual(worst, 1, "prism \(prism): \(worst)/255 from the unselected frame")
        }
        Self.finish(host, drawing, "blending order")
    }

    func testBaseSourcesHaveNoHighlight() {
        XCTAssertEqual(OrchardProgram.allCases.count, Self.unusedClass, "nine programs, classes 0 … 8")
        for program in OrchardProgram.allCases {
            let source: LitProgramSource = PhotonOrchardShaders.programSource(classIndex: program.rawValue)
            for text in [source.vertex, source.fragment] {
                XCTAssertFalse(text.contains(Self.highlightDefine), "\(program): no \(Self.highlightDefine)")
                XCTAssertFalse(text.contains(Self.highlightUniform), "\(program): no \(Self.highlightUniform)")
            }
            XCTAssertEqual(PhotonOrchardShaders.baseProgram(of: program.rawValue), program.rawValue, "\(program)")
        }
        let unknown: String = PhotonOrchardShaders.programSource(classIndex: Self.unusedClass).fragment
        XCTAssertTrue(unknown.contains("#error") && unknown.contains("Photon Orchard"), "class 9: \(unknown)")
        for classIndex in Self.variantClasses {
            let text: String = PhotonOrchardShaders.programSource(classIndex: classIndex).fragment
            XCTAssertTrue(text.contains("#define \(Self.highlightDefine)"), "class \(classIndex): the define")
            XCTAssertTrue(text.contains(Self.highlightUniform), "class \(classIndex): the uniforms")
            XCTAssertFalse(text.contains("#error"), "class \(classIndex) is known")
        }
        // The variant of every program, by hand from the contract's table.
        let wanted: [Int: Int] = [2: 10, 3: 11, 4: 12, 8: 13]
        for program in OrchardProgram.allCases {
            let variant: Int? = PhotonOrchardShaders.highlightVariant(of: program.rawValue)
            XCTAssertEqual(variant, wanted[program.rawValue], "\(program): its variant")
            if let variant {
                XCTAssertEqual(PhotonOrchardShaders.baseProgram(of: variant), program.rawValue, "\(program): its base")
            }
        }
    }

    func testHighlightBuildsOnceAndReleases() throws {
        let drawing: PhotonOrchardLitDrawing = try Self.startDrawing()
        let host: RenderHost = try RenderHost(scene: drawing)
        let first: StillImage = try Still.still(host)
        XCTAssertTrue(drawing.variantKinds.isEmpty, "no variant copy before the first highlight")

        // po-081: the first prism highlight builds 4 bodies and 4 pointers and two programs, the first fruit and the
        // first lantern highlight one merged part and one program each; every later selection of a kind builds nothing.
        let steps: [(selection: OrchardSelection, kinds: Set<PhotonPartKind>, parts: Int, programs: Int)] = [
            (.prism(1), [.prism], 8, 2), (.prism(2), [.prism], 0, 0),
            (.fruit(0), [.prism, .fruits], 1, 1), (.fruit(1), [.prism, .fruits], 0, 0),
            (.lantern(0), [.prism, .fruits, .emitters], 1, 1), (.lantern(1), [.prism, .fruits, .emitters], 0, 0),
            (.prism(3), [.prism, .fruits, .emitters], 0, 0),
        ]
        for step in steps {
            let parts: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            drawing.setHighlight(step.selection, gain: Self.gain)
            let frame: StillImage = try Still.still(host)
            XCTAssertFalse(frame == first, "\(step.selection): the highlight shows")
            XCTAssertEqual(drawing.variantKinds, step.kinds, "\(step.selection): the kinds with variant copies")
            XCTAssertEqual(drawing.partBuilds - parts, step.parts, "\(step.selection): parts built")
            XCTAssertEqual(drawing.programBuilds - programs, step.programs, "\(step.selection): programs built")
        }
        print("PROBE highlight-builds parts=\(drawing.gpuParts) retired=\(drawing.retiredCount)")

        drawing.setHighlight(nil, gain: Self.gain)
        drawing.releaseGPU()
        XCTAssertTrue(drawing.variantKinds.isEmpty, "releaseGPU() empties the variant kinds")
        XCTAssertEqual(drawing.gpuParts, 0, "releaseGPU() holds no part")
        let rebuilt: StillImage = try Still.still(host)
        XCTAssertTrue(rebuilt == first, "the frame after releaseGPU()")
        XCTAssertTrue(drawing.variantKinds.isEmpty, "an unselected frame hands no variant copy")
        drawing.setHighlight(.prism(1), gain: Self.gain)
        let again: StillImage = try Still.still(host)
        XCTAssertFalse(again == first, "a highlight after releaseGPU() shows")
        XCTAssertEqual(drawing.variantKinds, [.prism], "only the prisms' copies are handed again")
        Self.finish(host, drawing, "highlight builds")
    }
}
#endif
