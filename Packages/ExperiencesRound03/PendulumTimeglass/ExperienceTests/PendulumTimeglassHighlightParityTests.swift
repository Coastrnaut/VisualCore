// PendulumTimeglassHighlightParityTests — feature R03-G19-06 T-R03G1906-031 (agent I) (US3; FR-R03G1906-008;
// SC-R03G1906-007; research D11; contracts/interaction.md §Shader surface). The highlight variants 8 (dial) and 9
// (pendulum) against the CPU twin `TimeglassShading.color(…, highlight:)`, and what they must leave alone:
//   - testUnselectedLitStillsAreUnchanged: the five digests of docs/apps/pendulum-timeglass/stills-lit/ios27/SHA256SUMS
//     as literals, never written: nothing selected, no camera set, 256 × 256. They were made on iOS 27, so only that
//     major version compares them; every runtime compares the frame before and after a cleared highlight byte for byte.
//   - testHighlightMatchesTheTwin: ten grids of 64 × 64 cells at gain 0.2 and at 0.8 within 2/255 of the twin, before
//     any glow. A grid mixes 8 cases of `PendulumTimeglassLookParityTests` (real snapshots, all palettes, four tiers)
//     and runs the variant's own `main`: held and free sectors, chosen and not; badge; bob, steel bob and tag; a dial
//     and a pendulum without codes, lit whole. The strengths are computed here from the contract.
//   - testStrengthZeroAndUncoveredCodesEqualTheBaseProgram: the grids and one of shadows and rods, byte for byte. A
//     code outside the range is unlit in class 9. In class 8 it is lit by the dial's share, because class 8 draws only
//     the selected dial: at gain 0.8 it equals the whole dial lit with 0.4.
//   - testVariantUniformVectors: at most 32 active uniform vectors; 22 and 19 are predicted and printed.
//   - testBaseSourcesHoldNoHighlight: the texts of classes 0 … 7 and of the variants, the two tables, unknown classes.
//   - testVariantsStandInTheDrawOrder: the order, and a drawn frame: the selected dial and pendulum agree with the
//     highlighted twin, and outside their silhouettes, grown by one pixel, nothing changes.
//   - testEverySelectedPartRises: every pendulum of pt-001, pt-041 and pt-081 (every slot of pendulum 0 chosen once,
//     slot 0 of the others) in the recorded stills' picture (target, focus tick, 256 × 256, with the glow): the mean
//     encoded luminance of chosen slot, rest of the dial, badge, bob and tag rises by at least 0.05, and further at
//     the contrast gain (SC-007). A part with fewer than 8 visible pixels has no bound: it is printed as
//     `small` and counted; it must rise, without a bound, and the count equals the CPU picture's: 0, 5 and 21. The
//     start picture is not used: there the badge of pendulum 0 of pt-041 lies behind another part.
//   - testHighlightDoesNotGlow: every pendulum and slot of the three levels without the glow, at both gains: no lit
//     pixel above 0.40 linear luminance by more than one 8-bit step, so below the glow's threshold.
// A missing GL context throws and fails the test. Every host is destroyed with no leaked GPU object. No clock, no
// random source. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PendulumTimeglassCore
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import PendulumTimeglassExperience
@testable import PendulumTimeglassScene

/// Thrown when a grid, a part or a frame is not what a test needs.
struct TimeglassHighlightSetupError: Error {
    /// What is missing.
    let text: String
}

/// One highlighted grid: cases of one program and the codes lit in each of them.
struct TimeglassHighlightGrid {
    /// The printed name.
    let name: String
    /// The cases, spread over the cells as `PendulumTimeglassLookParityTests.expected` spreads them.
    let cases: [TimeglassGridCase]
    /// The lit codes per case; −1 … −1 is the whole part.
    let codes: [ClosedRange<Int>]
}

/// Draws one highlighted grid per frame: a full-screen pass per case, each keeping only its own cells. The program is
/// the base class of the cases or its variant.
@MainActor
final class TimeglassHighlightGridScene: RenderScene {
    /// What the next frame draws: the grid, its class, the gain, and codes that replace the grid's own.
    struct Shot {
        let grid: TimeglassHighlightGrid
        let classIndex: Int
        var gain: Double = 0
        var codes: ClosedRange<Int>?
    }

    /// The next grid.
    var shot: Shot?
    /// The build failures and text problems, one text each.
    private(set) var problems: [String] = []
    private var programs: [Int: ShaderProgram] = [:]

    func setup(_ context: RenderContext) throws {
        for index in [2, 4] + PendulumTimeglassHighlightParityTests.variantClasses {
            guard let fragment = TimeglassGridScene.cellFragment(index) else {
                problems.append("class \(index): not one main and four varyings")
                continue
            }
            do {
                programs[index] = try context.resources.program(
                    vertex: TimeglassGridScene.vertex, fragment: fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: "pt-grid.vert", fragmentName: "pt-highlight-grid-\(index).frag")
            } catch {
                problems.append("class \(index): \(error)")
            }
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        typealias Look = PendulumTimeglassLookParityTests
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), context.framebuffer)
        vcglViewport(0, 0, GLsizei(width), GLsizei(height))
        vcglDisable(GLenum(GL_BLEND))
        vcglDisable(GLenum(GL_DEPTH_TEST))
        vcglDisable(GLenum(GL_CULL_FACE))
        vcglClearColor(0, 0, 0, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        guard let shot, let program = programs[shot.classIndex] else { return }
        program.use()
        for (number, item) in shot.grid.cases.enumerated() {
            PendulumTimeglassShaders.setLookUniforms(program, look: item.look, palette: item.palette,
                                                     variety: item.variety)
            PendulumTimeglassShaders.setStates(program, states: item.states, kind: item.kind, index: item.index,
                                               coded: item.coded)
            HighlightUniforms.set(program, strength: shot.gain, codes: shot.codes ?? shot.grid.codes[number])
            program.setIfPresent("u_cellPixels", SIMD2<Float>(Float(width), Float(height)))
            program.setIfPresent("u_cellCase", SIMD4<Float>(Float(number), Float(shot.grid.cases.count),
                                                            Float(item.code), Float(Look.grid)))
            program.setIfPresent("u_cellWorld", SIMD4<Float>(Float(Look.lowY), Float(Look.spanY), Float(item.z),
                                                             Float(Look.spanZ)))
            vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
        }
    }

    func teardown(_ context: RenderContext) {
        for index in programs.keys.sorted() {
            if let program = programs[index] { context.resources.release(program) }
        }
        programs = [:]
    }
}

/// Compiles the variants with their own vertex stages and keeps their uniform vector counts; draws nothing.
@MainActor
final class TimeglassVariantCountScene: RenderScene {
    /// The uniform vectors per variant class, `u_mvp` left out.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per variant class.
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per class.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for classIndex in PendulumTimeglassHighlightParityTests.variantClasses {
            let source: LitProgramSource = PendulumTimeglassShaders.programSource(classIndex: classIndex)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                vectors[classIndex] = TimeglassUniformCountScene.count(built)
                names[classIndex] = built.uniforms.keys.sorted()
                context.resources.release(built)
            } catch {
                failures.append("class \(classIndex): \(error)")
            }
        }
    }

    func resize(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {}
    func teardown(_ context: RenderContext) {}
}

/// The highlight parity, text, order and luminance tests (see the file header).
@MainActor
final class PendulumTimeglassHighlightParityTests: XCTestCase {
    /// The look parity suite of R03-G19-05, whose cases and grid constants these tests reuse.
    typealias Look = PendulumTimeglassLookParityTests
    /// The fixture of the lit suites of R03-G19-05: drawings, final scenes, frames and the leak check.
    typealias Lit = TimeglassLitFixture

    /// The variant classes: dial 8, pendulum 9.
    nonisolated static let variantClasses: [Int] = [8, 9]
    /// The uniform vectors predicted by the plan, in the order of `variantClasses` (printed, not asserted).
    static let predictedVectors: [Int] = [22, 19]
    /// The draw order of the contract: each variant right after its base class.
    static let wantedOrder: [Int] = [7, 0, 2, 8, 3, 1, 4, 9, 5, 6]
    /// The define only the variants have, and the prefixes of their uniforms and of the shared function.
    static let highlightDefine: String = "PT_HIGHLIGHT"
    static let highlightUniform: String = "u_highlight"
    static let highlightFunction: String = "vc_highlightCovered"
    /// The share of the gain on the selected dial outside the chosen slot (contract, by hand).
    static let dialShare: Double = 0.5
    /// The codes of bob and tag, of the whole part, and codes no part has (codes end at 8).
    static let pendulumCodes: ClosedRange<Int> = 2...3
    static let wholePart: ClosedRange<Int> = (-1)...(-1)
    static let absentCodes: ClosedRange<Int> = 12...13
    /// The default gain and the gain under Increase Contrast.
    static let gain: Double = TimeglassInputSettings.standard.gain(increaseContrast: false)
    static let contrastGain: Double = TimeglassInputSettings.standard.gain(increaseContrast: true)
    /// The levels of the frame tests (SC-008) and the edge of their frames, the recorded stills' edge in pixels.
    static let frameLevels: [String] = ["pt-001", "pt-041", "pt-081"]
    static let size: Int = PendulumTimeglassLitStillTests.size
    /// The least rise of the mean encoded luminance of a selected part with at least `smallPart` visible pixels.
    static let leastRise: Double = 0.05
    /// A part with fewer visible pixels is counted as small, and the small parts per level of `frameLevels` that the
    /// CPU picture has (one of the 21, the badge of pendulum 1 of pt-081, is hidden altogether).
    static let smallPart: Int = 8
    static let smallParts: [Int] = [0, 5, 21]
    /// The linear luminance cap of a selected part.
    static let cap: Double = 0.40
    /// The sums of docs/apps/pendulum-timeglass/stills-lit/ios27/SHA256SUMS.
    static let litDigests: [(id: String, sha256: String)] = [
        (id: "pt-001", sha256: "d7692a19d7638c5be8a1c51f05bf2092515cdabe454a8faab609aa2c28589287"),
        (id: "pt-021", sha256: "a8708fa01e3da7e588c8b83609b4e6c748d62127cb85f627c4ed3fbd667405c7"),
        (id: "pt-041", sha256: "a6af94c21e78db799fb34d12316bed2c9690ef57ad8cd752eefa6b3e158064bb"),
        (id: "pt-061", sha256: "d24aede0f70ffe9538720996b104e87b08e1356af8e3e9ddb4fb58e4684f8ee5"),
        (id: "pt-081", sha256: "14ab0e6721f41d8a8b9827d0592fa3430ef2065bf2e84ea0c06a5749725ba27f"),
    ]

    // MARK: - Grids

    /// A grid of 8 cases of `pool`, evenly spread; `codes` gives the lit codes of a case.
    static func grid(_ name: String, _ pool: [TimeglassGridCase],
                     codes: (TimeglassGridCase) -> ClosedRange<Int>) throws -> TimeglassHighlightGrid {
        let cases: [TimeglassGridCase] = Look.chosen([name: pool])
        guard cases.count == Look.casesPerGrid else {
            throw TimeglassHighlightSetupError(text: "\(name): \(cases.count) cases of \(pool.count)")
        }
        return TimeglassHighlightGrid(name: name, cases: cases, codes: cases.map(codes))
    }

    /// The ten lit grids of the file header, one per role and way to light it.
    static func litGrids() throws -> [TimeglassHighlightGrid] {
        let all: [TimeglassPartClass: [String: [TimeglassGridCase]]] = try Look.cases()
        func pool(_ partClass: TimeglassPartClass, _ key: String) -> [TimeglassGridCase] {
            all[partClass]?[key] ?? []
        }
        var out: [TimeglassHighlightGrid] = []
        for partClass in [TimeglassPartClass.sectorHeld, .sectorFree] {
            let sectors: [TimeglassGridCase] = pool(partClass, "dial true")
            out.append(try grid("\(partClass)-chosen", sectors) { $0.code...$0.code })
            out.append(try grid("\(partClass)-other", sectors) { (item: TimeglassGridCase) in
                let next: Int = (item.code + 1) % item.states.loop
                return next...next
            })
        }
        out.append(try grid("badge", pool(.glyph, "dial true")) { _ in 0...0 })
        out.append(try grid("dial-uncoded", pool(.sectorFree, "dial false")) { _ in wholePart })
        out.append(try grid("bob", pool(.bob, "pendulum true")) { _ in pendulumCodes })
        out.append(try grid("bob-locked", pool(.steel, "pendulum true")) { _ in pendulumCodes })
        out.append(try grid("tag", pool(.glyph, "pendulum true")) { _ in pendulumCodes })
        out.append(try grid("pendulum-uncoded", pool(.brass, "pendulum false")) { _ in wholePart })
        return out
    }

    /// The parts of a selected pendulum that stay unlit: its shadow and its rod.
    static func restGrid() throws -> TimeglassHighlightGrid {
        let all: [TimeglassPartClass: [String: [TimeglassGridCase]]] = try Look.cases()
        let shadows: [TimeglassGridCase] = all[.shadow]?["pendulum true"] ?? []
        let rods: [TimeglassGridCase] = all[.brass]?["pendulum true"] ?? []
        guard !shadows.isEmpty, !rods.isEmpty else {
            throw TimeglassHighlightSetupError(text: "a shadow and a rod")
        }
        var pool: [TimeglassGridCase] = []
        for number in 0..<min(shadows.count, rods.count) { pool += [shadows[number], rods[number]] }
        // Eight neighbours keep both classes; an even spread could take one of them only.
        return try grid("shadow-and-rod", Array(pool.prefix(Look.casesPerGrid))) { _ in pendulumCodes }
    }

    /// The base class of a grid and its variant.
    static func base(_ grid: TimeglassHighlightGrid) -> Int { grid.cases[0].program }
    static func variant(_ grid: TimeglassHighlightGrid) throws -> Int {
        switch base(grid) {
        case 2: return 8
        case 4: return 9
        default: throw TimeglassHighlightSetupError(text: "\(grid.name): class \(base(grid)) has no variant")
        }
    }

    /// The strength of code `code` of a selected part when `codes` are lit with `gain`: the covered range at the full
    /// gain, every other code of a dial at the dial's share (contract §Shader surface).
    static func strength(_ kind: TimeglassPartKind, code: Int, codes: ClosedRange<Int>, gain: Double) -> Double {
        let covered: Double = codes.lowerBound < 0 || codes.contains(code) ? gain : 0
        return kind == .dial ? max(covered, dialShare * gain) : covered
    }

    /// The twin's encoded colour of cell (`cx`, `cy`) lit with `gain` (0: the plain colour); the geometry of a cell is
    /// that of `PendulumTimeglassLookParityTests.expected`.
    static func twin(_ grid: TimeglassHighlightGrid, cx: Int, cy: Int, gain: Double) -> SIMD3<Double> {
        let number: Int = (cx + 3 * cy) % grid.cases.count
        let item: TimeglassGridCase = grid.cases[number]
        let normal: SIMD3<Double> = cx == Look.grid - 1 ? .zero : ParityGrid.normal(cx)
        let viewer: SIMD3<Double> = cy == Look.grid - 1 ? .zero : ParityGrid.toViewer(cy) * 4
        let y: Double = Look.lowY + Look.spanY * Double(cy) / Double(Look.grid - 1)
        let inputs: TimeglassShadeInputs = TimeglassFootprint.inputs(
            kind: item.kind, index: item.index, code: item.code, y: y, states: item.states, look: item.look,
            palette: item.palette, variety: item.variety, beat: item.beat, coded: item.coded)
        let value: Double = strength(item.kind, code: item.code, codes: grid.codes[number], gain: gain)
        return TimeglassShading.color(class: item.partClass, normal: normal, toViewer: viewer, look: item.look,
                                      inputs: inputs, highlight: value)
    }

    /// The bytes of `table` (row 0 at the bottom) that differ from `other`, as a number of cells.
    static func changed(_ table: [SIMD3<Int>], _ other: [SIMD3<Int>]) -> Int {
        var count: Int = 0
        for cell in 0..<min(table.count, other.count) where table[cell] != other[cell] { count += 1 }
        return count
    }

    /// One frame of `shot`, rows from the bottom up.
    static func draw(_ host: RenderHost, _ scene: TimeglassHighlightGridScene,
                     _ shot: TimeglassHighlightGridScene.Shot) throws -> (pixels: [UInt8], width: Int, height: Int) {
        scene.shot = shot
        let image: StillImage = try host.renderOffscreen(width: Look.grid, height: Look.grid, time: 0)
        guard scene.problems.isEmpty else {
            throw TimeglassHighlightSetupError(text: scene.problems.joined(separator: "; "))
        }
        guard ParityGrid.covers(pixels: image.rgba, width: image.width, height: image.height, grid: Look.grid) else {
            throw TimeglassHighlightSetupError(text: "\(shot.grid.name): \(image.width) × \(image.height) pixels")
        }
        let row: Int = image.width * 4
        var bottomUp: [UInt8] = []
        bottomUp.reserveCapacity(image.rgba.count)
        for y in stride(from: image.height - 1, through: 0, by: -1) {
            bottomUp.append(contentsOf: image.rgba[(y * row)..<((y + 1) * row)])
        }
        return (bottomUp, image.width, image.height)
    }

    // MARK: - Frames

    /// The target of `id` at rest on its focus tick: the recorded stills' picture.
    static func shot(_ id: String) throws -> TimeglassLitShot { try TimeglassLitShot.target(id) }

    /// The highlight strength of `piece` under `selection`.
    static func strength(_ piece: TimeglassPiece, _ selection: TimeglassSelection, gain: Double) -> Double {
        guard piece.index == selection.pendulum else { return 0 }
        switch piece.kind {
        case .dial: return strength(.dial, code: piece.code, codes: selection.slot...selection.slot, gain: gain)
        case .pendulum: return strength(.pendulum, code: piece.code, codes: pendulumCodes, gain: gain)
        default: return 0
        }
    }

    /// Whether a part (`kind`, `index`) is drawn in a variant class under `selection`.
    static func isSelected(_ piece: TimeglassPiece, _ selection: TimeglassSelection) -> Bool {
        (piece.kind == .dial || piece.kind == .pendulum) && piece.index == selection.pendulum
    }

    /// The five parts a selection lights, by name, for the masks of `TimeglassFootprint.visible`.
    static func partName(_ piece: TimeglassPiece, _ selection: TimeglassSelection, loop: Int) -> String? {
        guard isSelected(piece, selection) else { return nil }
        if piece.kind == .pendulum {
            switch piece.code {
            case 2: return "bob"
            case 3: return "tag"
            default: return nil
            }
        }
        if piece.code == loop { return "badge" }
        return piece.code == selection.slot ? "chosen" : "rest"
    }

    /// The names of `partName`.
    static let partNames: [String] = ["chosen", "rest", "badge", "bob", "tag"]

    /// Whether the bytes of pixel `p` are within the lit suite's tolerance of the twin's under `selection`; nil where
    /// the backdrop or two pieces at one depth lie.
    static func agrees(_ image: StillImage, _ footprint: TimeglassFootprint, _ p: Int, _ selection: TimeglassSelection,
                       gain: Double) -> Bool? {
        let sample: TimeglassSample = footprint.samples[p]
        guard sample.piece >= 0, !sample.contested else { return nil }
        let piece: TimeglassPiece = footprint.pieces[sample.piece]
        let inputs: TimeglassShadeInputs = TimeglassFootprint.inputs(
            kind: piece.kind, index: piece.index, code: piece.code, y: sample.position.y, states: footprint.states,
            look: footprint.look, palette: footprint.palette, variety: footprint.variety, beat: 0)
        let wanted: SIMD3<Double> = TimeglassShading.color(
            class: piece.partClass, normal: sample.normal, toViewer: footprint.eye - sample.position,
            look: footprint.look, inputs: inputs, highlight: strength(piece, selection, gain: gain))
        for c in 0..<3 {
            let difference: Int = abs(Int(image.rgba[p * 4 + c]) - ParityGrid.byte(wanted[c]))
            if difference > PendulumTimeglassLitStillTests.twinTolerance { return false }
        }
        return true
    }

    /// The mean encoded luminance of `image` over the pixels `cells`.
    static func meanEncoded(_ image: StillImage, _ cells: [Int]) -> Double {
        var sum: Double = 0
        for p in cells { sum += Lit.encoded(FlashCounter.linearLuminance(rgba: image.rgba, offset: p * 4)) }
        return cells.isEmpty ? 0 : sum / Double(cells.count)
    }

    /// A number for a probe line.
    static func text(_ value: Double) -> String { String(format: "%.4f", value) }

    // MARK: - T-R03G1906-031 the recorded stills

    func testUnselectedLitStillsAreUnchanged() throws {
        let runtime: String = UIDevice.current.systemVersion
        let recorded: Bool = runtime == "27" || runtime.hasPrefix("27.")
        XCTAssertEqual(Self.litDigests.map { $0.id }, Lit.stillIDs, "a sum per recorded still")
        let look: TimeglassLook = try Lit.look()
        for item in Self.litDigests {
            let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try Lit.finalScene(
                try Self.shot(item.id), look: look)
            XCTAssertNil(made.drawing.camera, "\(item.id): no camera is set")
            let host: RenderHost = try RenderHost(scene: made.scene)
            let plain: StillImage = try Lit.frame(host, size: Self.size)
            XCTAssertGreaterThan(StillProbe.litPixels(plain), 0, "\(item.id): the frame shows the scene")
            let hex: String = try StillProbe.record(plain, id: item.id, folder: nil)
            print("PROBE input-unselected \(item.id) \(runtime) compared=\(recorded) sha256=\(hex)")
            if recorded { XCTAssertEqual(hex, item.sha256, "\(item.id): the recorded lit still, byte for byte") }

            let selection: TimeglassSelection = TimeglassSelection(pendulum: 0, slot: 0)
            made.drawing.setHighlight(selection, gain: Self.gain)
            let lit: StillImage = try Lit.frame(host, size: Self.size)
            XCTAssertFalse(lit == plain, "\(item.id): a selection changes the frame")
            made.drawing.setHighlight(selection, gain: 0)
            let off: StillImage = try Lit.frame(host, size: Self.size)
            XCTAssertTrue(off == plain, "\(item.id): a gain of 0 draws the plain frame")
            made.drawing.setHighlight(selection, gain: Self.contrastGain)
            made.drawing.setHighlight(nil, gain: Self.contrastGain)
            let cleared: StillImage = try Lit.frame(host, size: Self.size)
            XCTAssertTrue(cleared == plain, "\(item.id): a cleared selection draws the plain frame")
            Lit.expectLit(made.drawing, item.id)
            XCTAssertNil(made.scene.lastError, "\(item.id): \(String(describing: made.scene.lastError))")
            Lit.finish(host, "\(item.id) unselected")
        }
    }

    // MARK: - T-R03G1906-031 parity

    func testHighlightMatchesTheTwin() throws {
        XCTAssertEqual(Self.gain, 0.2, "the default gain")
        XCTAssertEqual(Self.contrastGain, 0.8, "the contrast gain")
        let grids: [TimeglassHighlightGrid] = try Self.litGrids()
        XCTAssertEqual(grids.count, 10, "one grid per role and way to light it")
        let scene: TimeglassHighlightGridScene = TimeglassHighlightGridScene()
        let host: RenderHost = try RenderHost(scene: scene)
        var compared: Int = 0
        for grid in grids {
            let plain: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Look.grid) { (cx: Int, cy: Int) in
                Self.twin(grid, cx: cx, cy: cy, gain: 0)
            }
            for gain in [Self.gain, Self.contrastGain] {
                let name: String = "\(grid.name) at \(gain)"
                let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Look.grid) { (cx: Int, cy: Int) in
                    Self.twin(grid, cx: cx, cy: cy, gain: gain)
                }
                let raised: Int = Self.changed(table, plain)
                print("PROBE highlight-raised \(name) \(raised) of \(table.count)")
                XCTAssertGreaterThan(raised * 2, table.count, "\(name): the highlight changes the twin")
                let frame: (pixels: [UInt8], width: Int, height: Int) = try Self.draw(
                    host, scene, TimeglassHighlightGridScene.Shot(grid: grid, classIndex: try Self.variant(grid),
                                                                  gain: gain))
                let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                    pixels: frame.pixels, width: frame.width, height: frame.height, grid: Look.grid, expected: table,
                    tolerance: Look.toleranceBytes, name: name, probe: "highlight-parity \(name)")
                for problem in result.problems { XCTFail(problem) }
                if result.worst != nil { compared += 1 }
            }
        }
        XCTAssertEqual(compared, grids.count * 2, "every grid is compared at both gains")
        Lit.finish(host, "highlight grids")
    }

    func testStrengthZeroAndUncoveredCodesEqualTheBaseProgram() throws {
        typealias Shot = TimeglassHighlightGridScene.Shot
        let grids: [TimeglassHighlightGrid] = try Self.litGrids()
        let rest: TimeglassHighlightGrid = try Self.restGrid()
        let restClasses: Set<TimeglassPartClass> = Set(rest.cases.map { $0.partClass })
        XCTAssertEqual(restClasses, [.shadow, .brass], "shadows and rods")
        let scene: TimeglassHighlightGridScene = TimeglassHighlightGridScene()
        let host: RenderHost = try RenderHost(scene: scene)
        for grid in grids + [rest] {
            let variant: Int = try Self.variant(grid)
            let base: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: Self.base(grid))).pixels
            var brightest: UInt8 = 0
            for p in stride(from: 0, to: base.count, by: 4) { brightest = max(brightest, base[p], base[p + 1]) }
            XCTAssertGreaterThan(brightest, StillProbe.blackThreshold, "\(grid.name): the base grid is drawn")
            let zero: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: variant)).pixels
            XCTAssertTrue(zero == base, "\(grid.name): strength 0 equals the base program")
            let absent: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: variant,
                                                                  gain: Self.contrastGain,
                                                                  codes: Self.absentCodes)).pixels
            print("PROBE highlight-off \(grid.name) zero=\(zero == base) absent=\(absent == base)")
            if variant == 9 {
                XCTAssertTrue(absent == base, "\(grid.name): an uncovered code equals the base program")
            } else {
                let half: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: variant,
                                                                    gain: Self.contrastGain * Self.dialShare,
                                                                    codes: Self.wholePart)).pixels
                XCTAssertFalse(absent == base, "\(grid.name): the selected dial is lit outside the chosen slot")
                XCTAssertTrue(absent == half, "\(grid.name): outside the chosen slot by half the gain")
            }
        }
        // Shadow and rod of the selected pendulum, with the codes the drawing uses.
        let plain: [UInt8] = try Self.draw(host, scene, Shot(grid: rest, classIndex: 4)).pixels
        for gain in [Self.gain, Self.contrastGain] {
            let lit: [UInt8] = try Self.draw(host, scene, Shot(grid: rest, classIndex: 9, gain: gain)).pixels
            XCTAssertTrue(lit == plain, "shadow and rod stay as they are at \(gain)")
        }
        Lit.finish(host, "highlight off")
    }

    // MARK: - T-R03G1906-031 programs

    func testVariantUniformVectors() throws {
        let scene: TimeglassVariantCountScene = TimeglassVariantCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: 8, height: 8, time: 0)
        Lit.finish(host, "variant uniform vectors")
        XCTAssertEqual(scene.failures, [], "both variants compile")
        let wanted: [String] = [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh]
        for (position, classIndex) in Self.variantClasses.enumerated() {
            guard let count = scene.vectors[classIndex] else {
                XCTFail("class \(classIndex): no count")
                continue
            }
            let names: [String] = scene.names[classIndex] ?? []
            print("PROBE uniform-vectors \(classIndex) \(count)")
            print("PROBE uniform-vectors-model \(classIndex) \(Self.predictedVectors[position])")
            XCTAssertGreaterThan(count, 0, "class \(classIndex)")
            XCTAssertLessThanOrEqual(count, Look.uniformBudget, "class \(classIndex): \(names)")
            for name in wanted { XCTAssertTrue(names.contains(name), "class \(classIndex): \(name) is active") }
        }
    }

    func testBaseSourcesHoldNoHighlight() {
        typealias Shaders = PendulumTimeglassShaders
        XCTAssertEqual(TimeglassProgram.allCases.map { $0.rawValue }, Array(0...7), "eight programs, classes 0 … 7")
        XCTAssertEqual(Shaders.table.keys.sorted(), Array(0...7), "the recorded table keeps its programs")
        XCTAssertEqual(Shaders.variantTable.keys.sorted(), Self.variantClasses, "the variants have their own table")
        XCTAssertEqual([Shaders.dialHighlightProgram, Shaders.pendulumHighlightProgram], Self.variantClasses)
        let marks: [String] = [Self.highlightDefine, Self.highlightUniform, Self.highlightFunction]
        for classIndex in 0...7 {
            let source: LitProgramSource = Shaders.programSource(classIndex: classIndex)
            XCTAssertFalse(source.fragment.contains("#error"), "class \(classIndex) is known")
            for text in [source.vertex, source.fragment] {
                for mark in marks { XCTAssertFalse(text.contains(mark), "class \(classIndex): no \(mark)") }
            }
        }
        for (classIndex, base) in [(8, 2), (9, 4)] {
            let source: LitProgramSource = Shaders.programSource(classIndex: classIndex)
            XCTAssertFalse(source.fragment.contains("#error"), "class \(classIndex) is known")
            XCTAssertTrue(source.fragment.contains("#define PT_PROGRAM \(base)\n"), "class \(classIndex): its program")
            XCTAssertTrue(source.fragment.contains("#define \(Self.highlightDefine)"), "class \(classIndex): define")
            for name in [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh] {
                XCTAssertTrue(source.fragment.contains("uniform float \(name);"), "class \(classIndex): \(name)")
            }
            XCTAssertTrue(source.fragment.contains(Self.highlightFunction), "class \(classIndex): the shared rule")
            XCTAssertEqual(source.vertex, Shaders.programSource(classIndex: base).vertex,
                           "class \(classIndex): the vertex text of class \(base)")
        }
        for classIndex in [-1, 10] {
            XCTAssertTrue(Shaders.programSource(classIndex: classIndex).fragment.contains("#error"),
                          "class \(classIndex) has no program")
        }
    }

    func testVariantsStandInTheDrawOrder() throws {
        typealias Shaders = PendulumTimeglassShaders
        XCTAssertEqual(Shaders.drawOrder, Self.wantedOrder, "each variant right after its base class")
        XCTAssertEqual(Shaders.drawOrder.filter { !Self.variantClasses.contains($0) }, Shaders.programOrder,
                       "without the variants the order of R03-G19-05")

        let look: TimeglassLook = try Lit.look()
        let size: Int = Lit.measureSize
        for id in Self.frameLevels {
            let shot: TimeglassLitShot = try Self.shot(id)
            let selection: TimeglassSelection = TimeglassSelection(pendulum: 0, slot: 0)
            let drawing: PendulumTimeglassLitDrawing = try Lit.drawing(shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Lit.frame(host, size: size)
            drawing.setHighlight(selection, gain: Self.gain)
            let lit: StillImage = try Lit.frame(host, size: size)
            let footprint: TimeglassFootprint = try shot.footprint(look: look, size: lit.width)
            for kind in [TimeglassPartKind.dial, .pendulum] {
                let layer: (mask: ProjectedCoverage, bordered: Bool) = footprint.visible(least: Lit.leastPixels) {
                    $0.kind == kind && $0.index == selection.pendulum
                }
                var agreeing: Int = 0
                var pixels: Int = 0
                for p in 0..<layer.mask.cells.count where layer.mask.cells[p] {
                    guard let same = Self.agrees(lit, footprint, p, selection, gain: Self.gain) else { continue }
                    pixels += 1
                    if same { agreeing += 1 }
                }
                let share: Double = pixels > 0 ? Double(agreeing) / Double(pixels) : 0
                print("PROBE highlight-drawn \(id) \(kind) \(Self.text(share)) \(pixels)")
                XCTAssertGreaterThanOrEqual(pixels, Lit.leastPixels, "\(id): the selected \(kind) is in sight")
                XCTAssertGreaterThanOrEqual(share, layer.bordered ? PendulumTimeglassLitStillTests.borderedShare
                                                : PendulumTimeglassLitStillTests.twinShare,
                                            "\(id): the selected \(kind) is drawn, and lit")
            }
            let near: ProjectedCoverage = footprint.silhouette { Self.isSelected($0, selection) }.dilated(radius: 1)
            var outside: Int = 0
            var inside: Int = 0
            for p in 0..<near.cells.count {
                var same: Bool = true
                for c in 0..<4 where lit.rgba[p * 4 + c] != plain.rgba[p * 4 + c] { same = false }
                if same { continue }
                if near.cells[p] { inside += 1 } else { outside += 1 }
            }
            print("PROBE highlight-frame \(id) inside=\(inside) outside=\(outside)")
            XCTAssertGreaterThan(inside, 0, "\(id): the selection changes its own pixels")
            XCTAssertEqual(outside, 0, "\(id): \(outside) pixels outside the selected parts change")
            Lit.expectLit(drawing, id)
            Lit.finish(host, "\(id) draw order")
        }
    }

    // MARK: - T-R03G1906-031 luminance

    /// The visible pixels of every part of `selection` in the CPU picture, by name; 0 for a hidden part.
    static func visiblePixels(_ footprint: TimeglassFootprint, _ selection: TimeglassSelection,
                              loop: Int) -> [String: Int] {
        let names: [String?] = footprint.pieces.map { partName($0, selection, loop: loop) }
        var out: [String: Int] = [:]
        for sample in footprint.samples where sample.piece >= 0 {
            if let name = names[sample.piece] { out[name, default: 0] += 1 }
        }
        return out
    }

    func testEverySelectedPartRises() throws {
        let look: TimeglassLook = try Lit.look()
        var least: Double = .infinity
        for (position, id) in Self.frameLevels.enumerated() {
            let shot: TimeglassLitShot = try Self.shot(id)
            let loop: Int = shot.entry.level.loop
            // The frame without the glow tells which pixels show the part the CPU picture has there.
            let bare: StillImage = try Lit.plain(shot, look: look, size: Self.size)
            XCTAssertEqual(bare.width, Self.size, "\(id): the recorded stills' edge")
            let footprint: TimeglassFootprint = try shot.footprint(look: look, size: bare.width)
            let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try Lit.finalScene(shot, look: look)
            let host: RenderHost = try RenderHost(scene: made.scene)
            let still: StillImage = try Lit.frame(host, size: Self.size)
            XCTAssertEqual(still.width, bare.width, "\(id): one size")
            var selections: [TimeglassSelection] = []
            for slot in 0..<loop { selections.append(TimeglassSelection(pendulum: 0, slot: slot)) }
            for pendulum in 1..<max(shot.entry.level.pendulumCount, 1) {
                selections.append(TimeglassSelection(pendulum: pendulum, slot: 0))
            }
            var small: Int = 0
            for selection in selections {
                made.drawing.setHighlight(selection, gain: Self.gain)
                let lit: StillImage = try Lit.frame(host, size: Self.size)
                made.drawing.setHighlight(selection, gain: Self.contrastGain)
                let strong: StillImage = try Lit.frame(host, size: Self.size)
                let seen: [String: Int] = Self.visiblePixels(footprint, selection, loop: loop)
                for name in Self.partNames {
                    let label: String = "\(id) pendulum \(selection.pendulum) slot \(selection.slot) \(name)"
                    let pixels: Int = seen[name] ?? 0
                    let isSmall: Bool = pixels < Self.smallPart
                    if isSmall { small += 1 }
                    var cells: [Int] = []
                    var masked: Int = 0
                    if pixels > 0 {
                        let mask: ProjectedCoverage = footprint.visible(least: Lit.leastPixels) {
                            Self.partName($0, selection, loop: loop) == name
                        }.mask
                        for p in 0..<mask.cells.count where mask.cells[p] {
                            masked += 1
                            if Self.agrees(bare, footprint, p, selection, gain: 0) == true { cells.append(p) }
                        }
                    }
                    let before: Double = Self.meanEncoded(still, cells)
                    let rise: Double = Self.meanEncoded(lit, cells) - before
                    let strongRise: Double = Self.meanEncoded(strong, cells) - before
                    print("PROBE highlight-rise \(label) \(Self.text(before)) +\(Self.text(rise)) "
                          + "+\(Self.text(strongRise)) measured=\(cells.count) of \(pixels)\(isSmall ? " small" : "")")
                    if isSmall {
                        // Too few pixels for a bound; one that is measured must still rise.
                        if cells.isEmpty { continue }
                        XCTAssertGreaterThan(rise, 0, "\(label): the small part rises")
                    } else {
                        XCTAssertGreaterThan(cells.count, 0, "\(label): the part is measured")
                        XCTAssertGreaterThanOrEqual(cells.count * 2, masked, "\(label): most of it is measured")
                        XCTAssertGreaterThanOrEqual(rise, Self.leastRise, "\(label): the rise at \(Self.gain)")
                        least = min(least, rise)
                    }
                    XCTAssertGreaterThan(strongRise, rise, "\(label): Increase Contrast rises further")
                }
            }
            print("PROBE highlight-small \(id) \(small) of \(selections.count * Self.partNames.count)")
            XCTAssertEqual(small, Self.smallParts[position], "\(id): the parts with too few pixels for a bound")
            Lit.expectLit(made.drawing, id)
            XCTAssertNil(made.scene.lastError, "\(id): \(String(describing: made.scene.lastError))")
            Lit.finish(host, "\(id) rises")
        }
        XCTAssertTrue(least.isFinite, "a part was measured against its bound")
        print("PROBE highlight-least-rise \(Self.text(least))")
    }

    func testHighlightDoesNotGlow() throws {
        let look: TimeglassLook = try Lit.look()
        let glow: GlowSetting = try XCTUnwrap(look.glow, "tier 0 has a glow")
        XCTAssertGreaterThan(glow.threshold, Self.cap, "the cap lies below the glow's threshold")
        // One 8-bit step above the encoded cap, in linear light.
        let step: Int = Int((Lit.encoded(Self.cap) * 255).rounded(.up)) + 1
        let limit: Double = FlashCounter.decodeTable[step]
        XCTAssertLessThan(limit, glow.threshold, "one step above the cap is still below the threshold")
        var largest: Double = 0
        for id in Self.frameLevels {
            let shot: TimeglassLitShot = try Self.shot(id)
            let drawing: PendulumTimeglassLitDrawing = try Lit.drawing(shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Lit.frame(host, size: Self.size)
            let footprint: TimeglassFootprint = try shot.footprint(look: look, size: plain.width)
            // A neighbour of a glowing part may show that part's edge.
            let glowing: ProjectedCoverage = footprint.visible(least: Int.max) {
                TimeglassFootprint.glowing.contains($0.partClass)
            }.mask.dilated(radius: 1)
            for pendulum in 0..<shot.entry.level.pendulumCount {
                for slot in 0..<shot.entry.level.loop {
                    let selection: TimeglassSelection = TimeglassSelection(pendulum: pendulum, slot: slot)
                    for gain in [Self.gain, Self.contrastGain] {
                        let label: String = "\(id) pendulum \(pendulum) slot \(slot) at \(gain)"
                        drawing.setHighlight(selection, gain: gain)
                        let lit: StillImage = try Lit.frame(host, size: Self.size)
                        XCTAssertFalse(lit == plain, "\(label): the selection is lit")
                        var pixels: Int = 0
                        var top: Double = 0
                        for p in 0..<footprint.samples.count where !glowing.cells[p] {
                            let sample: TimeglassSample = footprint.samples[p]
                            guard sample.piece >= 0, !sample.contested,
                                  Self.strength(footprint.pieces[sample.piece], selection, gain: gain) > 0 else {
                                continue
                            }
                            pixels += 1
                            top = max(top, FlashCounter.linearLuminance(rgba: lit.rgba, offset: p * 4))
                        }
                        XCTAssertGreaterThan(pixels, 0, "\(label): lit pixels in sight")
                        XCTAssertLessThanOrEqual(top, limit, "\(label): the brightest lit pixel")
                        largest = max(largest, top)
                    }
                }
            }
            Lit.expectLit(drawing, id)
            Lit.finish(host, "\(id) cap")
        }
        print("PROBE highlight-largest \(Self.text(largest)) limit \(Self.text(limit)) "
              + "threshold \(Self.text(glow.threshold))")
    }
}
#endif
