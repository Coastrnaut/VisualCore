// PhaseGardenHighlightParityTests — feature R03-G21-06 T-R03G2106-020 (agent I) (US3; FR-R03G2106-008;
// SC-R03G2106-007; research D5 … D8; contract
// specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md §Shader surface, §PhaseGardenExperience). The
// drawn highlight on the simulator; written from the contract, before the shaders. A test reads the pixel size of a
// frame, it does not assume it. Checked:
//   - unselectedLitStillsAreUnchanged: nothing selected and no camera set: the five digests of
//     docs/apps/phase-garden/stills-lit/ios27/SHA256SUMS on iOS 27.x (they were recorded there, so no other version
//     compares them). Every version compares the frame before a highlight with the ones after a gain of 0 and after a
//     cleared selection, byte for byte. Nothing is written;
//   - highlightMatchesTheTwin: 64 × 64 grids of normals and viewer directions per lit class, within 2/255 of
//     `BloomShading` at both gains; a mark is found by its angle on the dial;
//   - strengthZeroEqualsTheBaseProgram: the same grids at strength 0 and with codes that are not wanted, byte for byte
//     the base program's; the pips of a chosen flower too; and a dial and a flower without codes stay as they are;
//   - variantUniformVectors: the vectors of the five variants, printed beside the plan's 20, 16, 13, 21 and 17;
//   - baseSourcesHoldNoHighlight: the ten recorded texts of R03-G21-05 by their digests;
//   - variantsStandInTheDrawOrder: the order, and selections that are drawn and agree with the twin;
//   - onlyTheChosenHeadChanges: two heads that overlap in a low view of pg-041, without the glow: no pixel changes
// outside the chosen flower,
//     and a highlight too small to see leaves the whole frame as it was, so the heads keep their order;
//   - wholeSelectionsRise, everyVisiblePieceRises: mean encoded luminance over the visible pixels that agree with the
//     CPU picture before the highlight, without pixels lit by bloom or present light;
//   - highlightDoesNotGlow: without the glow no such pixel lies above 0.40 linear by more than one 8-bit step.
// A missing GL context throws and fails the test. Every host is destroyed with no leaked GPU object. No clock, no
// random source. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PhaseGardenCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PhaseGardenExperience
@testable import PhaseGardenScene

/// One case of a highlighted grid: a point class, the code the highlight reads for it, the codes that are wanted, and
/// for a dial the place on it.
struct PhaseGardenLitCase {
    let item: PhaseGardenGridCase
    /// The slot on a dial, the part code elsewhere.
    let code: Int
    let wanted: ClosedRange<Int>
    /// World position of every cell of a dial's case; nil keeps the case's own.
    let place: SIMD3<Double>?

    /// Case `number`: point class `item` as the only wanted one of its part.
    init(_ item: PhaseGardenGridCase, number: Int) {
        let point: PhaseGardenGridPoint = item.point
        self.item = item
        guard point.kind == .loop else {
            code = point.code
            wanted = point.kind == .plant ? 0...1 : (-1)...(-1)
            place = nil
            return
        }
        let loop: Int = max(point.states.loop, 1)
        let slot: Int = point.code < 16 ? point.code % 8 : number % loop
        // A mark spans about four degrees to each side of its slot's direction.
        let angle: Double = 2 * Double.pi * Double(slot) / Double(loop) + (number % 2 == 0 ? 0.07 : -0.07)
        code = slot
        wanted = slot...slot
        place = SIMD3<Double>(0.9 * sin(angle), 0.2, -0.9 * cos(angle))
    }

    /// Codes the part does not have at this point: another slot, or none of a plant's; nil for a kind without codes.
    var others: ClosedRange<Int>? {
        switch item.point.kind {
        case .loop:
            let next: Int = (code + 1) % max(item.point.states.loop, 1)
            return next...next
        case .plant: return 30...31
        default: return nil
        }
    }
}

/// Draws one highlighted grid per frame: a full-screen pass per case, each keeping only its own cells, in the base
/// program of its kind or in its variant.
@MainActor
final class PhaseGardenHighlightGridScene: RenderScene {
    /// What the next frame draws.
    struct Shot {
        let cases: [PhaseGardenLitCase]
        /// Whether the variants draw, or the base programs.
        let isVariant: Bool
        var gain: Double = 0
        /// Whether codes are wanted that the points do not have.
        var wantsOthers: Bool = false
    }

    /// The next grid.
    var shot: Shot?
    /// The build failures and text problems, one text each.
    private(set) var problems: [String] = []
    private var programs: [Int: ShaderProgram] = [:]

    func setup(_ context: RenderContext) throws {
        for index in [1, 3, 4, 5, 6] + PhaseGardenHighlightParityTests.variantClasses {
            guard let fragment = PhaseGardenCellFragment.text(index) else {
                problems.append("class \(index): no main or not one output")
                continue
            }
            do {
                programs[index] = try context.resources.program(
                    vertex: PhaseGardenGridScene.vertex, fragment: fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: "pg-grid.vert", fragmentName: "pg-highlight-grid-\(index).frag")
            } catch {
                problems.append("class \(index): \(error)")
            }
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        let width: Int = context.pixelWidth
        let height: Int = context.pixelHeight
        vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), context.framebuffer)
        vcglViewport(0, 0, GLsizei(width), GLsizei(height))
        vcglDisable(GLenum(GL_BLEND))
        vcglDisable(GLenum(GL_DEPTH_TEST))
        vcglDisable(GLenum(GL_CULL_FACE))
        vcglClearColor(0, 0, 0, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        guard let shot else { return }
        for (number, one) in shot.cases.enumerated() {
            let kind: BloomDrawKind = one.item.point.kind
            let variant: Int? = PhaseGardenHighlightParityTests.variants[kind]
            guard let program = programs[shot.isVariant ? variant ?? -1 : kind.rawValue] else { continue }
            program.use()
            PhaseGardenCellFragment.bindAll(program, one.item, number: number, count: shot.cases.count, width: width,
                                            height: height, opaque: true)
            if let place = one.place {
                program.setIfPresent("u_cellOrigin", PhaseGardenUniformTable.vec4(place, 0))
            }
            HighlightUniforms.set(program, strength: shot.gain,
                                  codes: shot.wantsOthers ? one.others ?? one.wanted : one.wanted)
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

/// Compiles the variants with their own vertex stages and counts their uniform vectors; draws nothing.
@MainActor
final class PhaseGardenVariantCountScene: RenderScene {
    /// The uniform vectors per variant class, `u_mvp` left out.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per variant class.
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per class.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for classIndex in PhaseGardenHighlightParityTests.variantClasses {
            let source: LitProgramSource = PhaseGardenShaders.programSource(classIndex: classIndex)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                vectors[classIndex] = PhaseGardenProgramScene.count(built)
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

/// The CPU picture of a selection: which pixels show it, and what the twin says they are.
@MainActor
struct PhaseGardenSelectionPicture {
    let footprint: PhaseGardenFootprint
    let part: BloomHighlightPart
    let loop: Int

    /// The slot of the dial whose direction is nearest to a place, written out here.
    static func slot(of position: SIMD3<Double>, loop: Int) -> Int {
        var best: Int = 0
        var most: Double = -Double.infinity
        for slot in 0..<loop {
            let angle: Double = 2 * Double.pi * Double(slot) / Double(loop)
            let along: Double = position.x * sin(angle) - position.z * cos(angle)
            if along > most { (best, most) = (slot, along) }
        }
        return best
    }

    /// The name of the selected piece at a place of `piece`; nil when it is not lit by the selection.
    func name(_ piece: PhaseGardenPiece, at position: SIMD3<Double>) -> String? {
        guard piece.coded else { return nil }
        switch part {
        case .slot(let slot):
            guard piece.kind == .loop else { return nil }
            if piece.code < 8 { return piece.code == slot ? "sector" : nil }
            if piece.code < 16 { return piece.code == 8 + slot ? "badge" : nil }
            return Self.slot(of: position, loop: loop) == slot ? "mark" : nil
        case .flower(let flower):
            guard piece.index == flower else { return nil }
            switch piece.kind {
            case .plant: return piece.code == 0 ? "stem" : (piece.code == 1 ? "tag" : nil)
            case .corolla: return "corolla"
            case .petals: return piece.shown == .petalLow ? "low-petal" : "raised-petal"
            case .trail: return "bead"
            default: return nil
            }
        }
    }

    /// The piece names of a selection.
    var names: [String] {
        switch part {
        case .slot: return ["sector", "badge", "mark"]
        case .flower: return ["stem", "tag", "corolla", "raised-petal", "low-petal", "bead"]
        }
    }

    /// The name of the selected piece pixel `p` shows without bloom or present light; nil for every other pixel. A
    /// petal over another one or over a glowing part is left out.
    func shown(_ p: Int) -> String? {
        let behind: PhaseGardenSample = footprint.samples[p]
        guard behind.piece >= 0, !behind.contested,
              !PhaseGardenClass.glowing.contains(footprint.picture.pieces[behind.piece].shown) else { return nil }
        if footprint.petalCount[p] == 0 {
            return name(footprint.picture.pieces[behind.piece], at: behind.position)
        }
        let petal: PhaseGardenSample = footprint.petals[p]
        let piece: PhaseGardenPiece = footprint.picture.pieces[petal.piece]
        guard footprint.petalCount[p] == 1, piece.shown != .petalLit else { return nil }
        return name(piece, at: petal.position)
    }

    /// The twin's encoded colour of `sample` with the selection at `gain`.
    private func shaded(_ sample: PhaseGardenSample, gain: Double) -> SIMD3<Double> {
        let piece: PhaseGardenPiece = footprint.picture.pieces[sample.piece]
        let states: BloomStateUniforms = footprint.picture.states
        let inputs: BloomShadeInputs = BloomShading.inputs(
            kind: piece.kind, index: piece.index, code: piece.code, position: sample.position, states: states,
            look: footprint.look, palette: footprint.palette, variety: footprint.variety, beat: 0, coded: piece.coded)
        let surface: BloomSurface = BloomShading.surface(kind: piece.kind, code: piece.code, states: states,
                                                         coded: piece.coded)
        return BloomShading.color(class: surface, normal: sample.normal,
                                  toViewer: footprint.picture.eye - sample.position, look: footprint.look,
                                  inputs: inputs, highlight: name(piece, at: sample.position) == nil ? 0 : gain)
    }

    /// Whether pixel `p` of a frame without glow is the twin's at `gain`; for pixels `shown` names.
    func agrees(_ image: StillImage, _ p: Int, gain: Double) -> Bool {
        var want: SIMD3<Double> = shaded(footprint.samples[p], gain: gain)
        if footprint.petalCount[p] == 1 {
            want = BloomShading.composite(petal: shaded(footprint.petals[p], gain: gain),
                                          opacity: BloomShading.opacity(look: footprint.look, bloom: 0), over: want)
        }
        for c in 0..<3 {
            let byte: Int = Int((want[c] * 255).rounded())
            if abs(byte - Int(image.rgba[p * 4 + c])) > PhaseGardenLitFixture.twinTolerance { return false }
        }
        return true
    }

    /// The silhouette of the selection, whatever lies in front of it, from the authored view or from `viewProjection`.
    func silhouette(viewProjection: Mat4? = nil) -> ProjectedCoverage {
        var meshes: [Mesh] = []
        for piece in footprint.picture.pieces {
            guard let mesh = piece.mesh else { continue }
            var triangles: [Int] = []
            for t in 0..<mesh.triangleCount {
                var centre: SIMD3<Double> = .zero
                for corner in 0..<3 {
                    centre += PhaseGardenPicture.point(mesh.positions[Int(mesh.indices[t * 3 + corner])]) / 3
                }
                if name(piece, at: centre) != nil { triangles.append(t) }
            }
            if !triangles.isEmpty { meshes.append(mesh.subMesh(triangles: triangles)) }
        }
        return ProjectedCoverage.mask(meshes, viewProjection: viewProjection ?? footprint.picture.viewProjection,
                                      size: footprint.size)
    }
}

/// The highlight parity, text, order and luminance tests (see the file header).
@Suite("PhaseGardenHighlightParityTests", .serialized) @MainActor struct PhaseGardenHighlightParityTests {
    typealias Look = PhaseGardenLookParityTests
    typealias Lit = PhaseGardenLitFixture
    typealias Shot = PhaseGardenLitShot
    typealias Selection = PhaseGardenSelectionPicture
    typealias Safety = PhaseGardenLitSafetyTests

    // MARK: Constants

    /// The variant class of each lit kind (contract §Shader surface).
    static let variants: [BloomDrawKind: Int] = [.loop: 10, .plant: 11, .corolla: 12, .petals: 13, .trail: 14]
    static let variantClasses: [Int] = [10, 11, 12, 13, 14]
    /// The uniform vectors the plan predicts, in the order of `variantClasses`; printed, not asserted.
    static let predictedVectors: [Int] = [20, 16, 13, 21, 17]
    /// The draw order of the contract: each variant after its base class, the petals last.
    static let wantedOrder: [Int] = [9, 0, 1, 10, 2, 3, 11, 4, 12, 6, 14, 7, 8, 5, 13]
    /// The default gain and the gain under Increase Contrast.
    static let gain: Double = BloomInputSettings.standard.gain(increaseContrast: false)
    static let contrastGain: Double = BloomInputSettings.standard.gain(increaseContrast: true)
    /// The least rise of the mean encoded luminance of a whole selection, and the cap of a selected part.
    static let leastRise: Double = 0.05
    static let cap: Double = 0.40
    /// The edge of the recorded stills.
    static let size: Int = 256
    /// The levels of SC-R03G2106-008 with the slot chosen on each; flower 1 is chosen on all.
    static let levels: [(id: String, slot: Int)] = [("pg-001", 1), ("pg-041", 3), ("pg-081", 4)]

    /// The sums of docs/apps/phase-garden/stills-lit/ios27/SHA256SUMS.
    static let litDigests: [(id: String, sha256: String)] = [
        (id: "pg-001", sha256: "a4b58ca2f9a60305f20aa5d61e20f6267cb6958def26a207d33e72c714ad4f6e"),
        (id: "pg-021", sha256: "ce25fed947f5f729d5fd499a04b372c3f84fd8c2fd2621461fd6575cf7702091"),
        (id: "pg-041", sha256: "80c28887bc7ed2e0630f05a06f315a3f50e3b9667171ed62e834cfea55181a28"),
        (id: "pg-061", sha256: "37c3f89e7e4c474ea98d41debdee2bc94f9a6288c1164637bf858f167c453842"),
        (id: "pg-081", sha256: "b84d436e0172c2c720bd243aedd7f26b57aa464f7eb78c9599530fce5dcf9b99"),
    ]

    /// The digests of the ten base programs, vertex and fragment text, as the look suite of R03-G21-05 printed them.
    static let baseDigests: [String] = [
        "16d4453e3025c3feb533edc2f015592aca99ff74980335590834a954a5047fdb",
        "db60e5e9b00c058a9c29d2b90ef62171bf1f5a19abb69be3a0a6ba6b553b4295",
        "cca6bf4b8da6df154010edda69c6fdf95844c9dcad162f4b03e3dd56dfe72bd2",
        "101c5ff950f9a331aae098b91cfaca30d20f2e931d4384f4225a4a5c9ca244cd",
        "18e1bf6be91c7e5fb9afbe8d7de53475899a31d469a0fd07096f5865e9632600",
        "2e81c53a975960063207174420564f01c921a6d8c6ff5bf8116fe2ae550da974",
        "4cc578bbb577b7ac6644c5f1c943a783f12d07e8d98461f2023dea057b4df53a",
        "7f7a2e53b6b3a58d9b7b14e69c014e77aaf0db02ffaf555adfcb9ab7f847fe8a",
        "0f008d52688c86aaeaffaf31356cf31ce34afbdf65ff7170c907c6dc7d8d492a",
        "ccf253e9a389f22721c1356f4f3b7fe38a16529c6b5f143dc906ffc347269663",
    ]

    /// The grids of lit classes, and those whose light is the bloom's or the present's.
    static let litGrids: [PhaseGardenGrid] = [
        .gust, .calm, .glyph, .frosted, .steel, .stem, .corollaDark, .corollaLit, .petalRaised, .petalLow, .petalGrey,
        .petalLit, .beadPast, .beadPresent, .beadFuture,
    ]
    static let glowingGrids: Set<PhaseGardenGrid> = [.corollaLit, .petalLit, .beadPresent]

    // MARK: Helpers — grids

    /// The cases of `grid`, points of coded parts of the lit kinds only.
    static func cases(_ grid: PhaseGardenGrid, _ all: [PhaseGardenGrid: [String: [PhaseGardenGridPoint]]],
                      looks: [BloomLook]) throws -> [PhaseGardenLitCase] {
        var groups: [String: [PhaseGardenGridPoint]] = [:]
        for (key, points) in all[grid] ?? [:] {
            let lit: [PhaseGardenGridPoint] = points.filter { (point: PhaseGardenGridPoint) -> Bool in
                point.coded && variants[point.kind] != nil
            }
            if !lit.isEmpty { groups[key] = lit }
        }
        let items: [PhaseGardenGridCase] = Look.cases(grid, groups, looks: looks)
        try #require(items.count == Look.casesPerGrid, "\(grid): \(items.count) cases")
        var out: [PhaseGardenLitCase] = []
        for (number, item) in items.enumerated() { out.append(PhaseGardenLitCase(item, number: number)) }
        return out
    }

    /// The looks of the four tiers.
    static func looks() throws -> [BloomLook] {
        var out: [BloomLook] = []
        for tier in 0...3 { out.append(try Lit.look(tier)) }
        return out
    }

    /// The twin's colour of `one` at cell (`cx`, `cy`) with the highlight, `Look.twin` with its last argument.
    static func twin(_ one: PhaseGardenLitCase, cx: Int, cy: Int, gain: Double) -> SIMD3<Double> {
        let item: PhaseGardenGridCase = one.item
        let point: PhaseGardenGridPoint = item.point
        let normal: SIMD3<Double> = cx == Look.grid - 1 ? .zero : ParityGrid.normal(cx)
        let viewer: SIMD3<Double> = cy == Look.grid - 1 ? .zero : ParityGrid.toViewer(cy) * 4
        let inputs: BloomShadeInputs = BloomShading.inputs(
            kind: point.kind, index: point.index, code: point.code,
            position: one.place ?? item.position(cx, cy, grid: Look.grid), states: point.states, look: item.look,
            palette: item.palette, variety: point.variety, beat: item.beat, coded: point.coded)
        let surface: BloomSurface = BloomShading.surface(kind: point.kind, code: point.code, states: point.states,
                                                         coded: point.coded)
        let strength: Double = SelectionHighlight<Int>.covered(
            strength: gain, low: Double(one.wanted.lowerBound), high: Double(one.wanted.upperBound), code: one.code)
        return BloomShading.color(class: surface, normal: normal, toViewer: viewer, look: item.look, inputs: inputs,
                                  highlight: strength)
    }

    /// The expected bytes of a grid at `gain` (row 0 at the bottom).
    static func table(_ cases: [PhaseGardenLitCase], gain: Double) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: Look.grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(cases[(cx + 3 * cy) % cases.count], cx: cx, cy: cy, gain: gain)
        }
    }

    /// One frame of `shot`, a pixel per cell.
    static func draw(_ host: RenderHost, _ scene: PhaseGardenHighlightGridScene,
                     _ shot: PhaseGardenHighlightGridScene.Shot) throws -> StillImage {
        scene.shot = shot
        return try Lit.frame(host, size: Look.grid)
    }

    // MARK: Helpers — frames

    /// The start picture of `id` at the first tick shown.
    static func start(_ id: String) throws -> Shot {
        let first: Shot = try Shot.start(id, tick: 0)
        return try Shot.start(id, tick: PhaseGardenSceneCompiler.focusTick(first.level, gusts: first.gusts))
    }

    /// The mean encoded luminance of `image` over the pixels `cells`.
    static func meanEncoded(_ image: StillImage, _ cells: [Int]) -> Double {
        guard !cells.isEmpty else { return 0 }
        var sum: Double = 0
        for p in cells {
            let red: Double = Double(image.rgba[p * 4])
            let green: Double = Double(image.rgba[p * 4 + 1])
            let blue: Double = Double(image.rgba[p * 4 + 2])
            sum += (0.2126 * red + 0.7152 * green + 0.0722 * blue) / 255
        }
        return sum / Double(cells.count)
    }

    /// The largest byte difference of two frames at pixel `p`.
    static func difference(_ a: StillImage, _ b: StillImage, _ p: Int) -> Int {
        var most: Int = 0
        for c in 0..<4 { most = max(most, abs(Int(a.rgba[p * 4 + c]) - Int(b.rgba[p * 4 + c]))) }
        return most
    }

    /// The pixels in and outside `area` that differ.
    static func changes(_ a: StillImage, _ b: StillImage, area: ProjectedCoverage) -> (inside: Int, outside: Int) {
        var out: (inside: Int, outside: Int) = (0, 0)
        for p in 0..<area.cells.count where difference(a, b, p) > 0 {
            if area.cells[p] { out.inside += 1 } else { out.outside += 1 }
        }
        return out
    }

    static func text(_ value: Double) -> String { String(format: "%.4f", value) }

    // MARK: - The unselected picture

    @Test func unselectedLitStillsAreUnchanged() throws {
        let runtime: String = UIDevice.current.systemVersion
        let isRecorded: Bool = runtime == "27" || runtime.hasPrefix("27.")
        #expect(Self.litDigests.map { $0.id } == Lit.stills.map { $0.id }, "a sum per recorded still")
        for (still, item) in zip(Lit.stills, Self.litDigests) {
            let made: (scene: EffectScene, drawing: PhaseGardenLitDrawing) = try Lit.finalScene(
                try Shot.target(still.id, tick: still.tick), look: try Lit.look())
            #expect(made.drawing.camera == nil, "\(item.id): no camera is set")
            let host: RenderHost = try RenderHost(scene: made.scene)
            let plain: StillImage = try Lit.frame(host, size: Self.size)
            #expect(StillProbe.litPixels(plain) > 0, "\(item.id): the frame shows the scene")
            let hex: String = try StillProbe.record(plain, id: item.id, folder: nil)
            print("PROBE input-unselected \(item.id) \(runtime) compared=\(isRecorded) sha256=\(hex)")
            if isRecorded { #expect(hex == item.sha256, "\(item.id): the recorded lit still, byte for byte") }
            for part in [BloomHighlightPart.slot(0), .flower(0)] {
                made.drawing.setHighlight(part, gain: Self.contrastGain)
                #expect(try Lit.frame(host, size: Self.size) != plain, "\(item.id): \(part) changes the frame")
                made.drawing.setHighlight(part, gain: 0)
                #expect(try Lit.frame(host, size: Self.size) == plain, "\(item.id): a gain of 0 draws the plain frame")
                made.drawing.setHighlight(part, gain: Self.gain)
                made.drawing.setHighlight(nil, gain: Self.gain)
                #expect(try Lit.frame(host, size: Self.size) == plain, "\(item.id): a cleared \(part) is gone")
            }
            #expect(made.scene.lastError == nil, "\(item.id): \(String(describing: made.scene.lastError))")
            Lit.expectLit(made.drawing, item.id)
            Lit.finish(host, "\(item.id) unselected")
        }
    }

    // MARK: - Grids

    @Test func highlightMatchesTheTwin() throws {
        #expect(Self.gain == 0.2 && Self.contrastGain == 0.8, "the gains")
        let all: [PhaseGardenGrid: [String: [PhaseGardenGridPoint]]] = try Look.gridPoints()
        let looks: [BloomLook] = try Self.looks()
        let scene: PhaseGardenHighlightGridScene = PhaseGardenHighlightGridScene()
        let host: RenderHost = try RenderHost(scene: scene)
        var compared: Int = 0
        var kinds: Set<BloomDrawKind> = []
        for grid in Self.litGrids {
            let cases: [PhaseGardenLitCase] = try Self.cases(grid, all, looks: looks)
            kinds.formUnion(cases.map { $0.item.point.kind })
            let plain: [SIMD3<Int>] = Self.table(cases, gain: 0)
            for gain in [Self.gain, Self.contrastGain] {
                let name: String = "\(grid) at \(gain)"
                let table: [SIMD3<Int>] = Self.table(cases, gain: gain)
                var raised: Int = 0
                for (a, b) in zip(table, plain) where a != b { raised += 1 }
                print("PROBE highlight-raised \(name) \(raised) of \(table.count)")
                if !Self.glowingGrids.contains(grid) {
                    #expect(raised * 2 > table.count, "\(name): the highlight changes the twin")
                }
                let image: StillImage = try Self.draw(
                    host, scene, PhaseGardenHighlightGridScene.Shot(cases: cases, isVariant: true, gain: gain))
                let row: Int = image.width * 4
                var bottomUp: [UInt8] = []
                for y in stride(from: image.height - 1, through: 0, by: -1) {
                    bottomUp.append(contentsOf: image.rgba[(y * row)..<((y + 1) * row)])
                }
                let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                    pixels: bottomUp, width: image.width, height: image.height, grid: Look.grid, expected: table,
                    tolerance: Look.toleranceBytes, name: name, probe: "highlight-parity \(name)",
                    issues: scene.problems)
                #expect(result.problems.isEmpty, "\(name): \(result.problems)")
                if result.worst != nil { compared += 1 }
            }
        }
        #expect(compared == Self.litGrids.count * 2, "every grid is compared at both gains")
        #expect(kinds == Set(Self.variants.keys), "every variant draws a grid: \(kinds)")
        Lit.finish(host, "highlight grids")
    }

    @Test func strengthZeroEqualsTheBaseProgram() throws {
        typealias GridShot = PhaseGardenHighlightGridScene.Shot
        let all: [PhaseGardenGrid: [String: [PhaseGardenGridPoint]]] = try Look.gridPoints()
        let looks: [BloomLook] = try Self.looks()
        let scene: PhaseGardenHighlightGridScene = PhaseGardenHighlightGridScene()
        let host: RenderHost = try RenderHost(scene: scene)
        for grid in Self.litGrids + [.pip] {
            let cases: [PhaseGardenLitCase] = try Self.cases(grid, all, looks: looks)
            let base: StillImage = try Self.draw(host, scene, GridShot(cases: cases, isVariant: false))
            #expect(StillProbe.litPixels(base) > 0, "\(grid): the base grid is drawn")
            let zero: StillImage = try Self.draw(host, scene, GridShot(cases: cases, isVariant: true))
            #expect(zero == base, "\(grid): strength 0 equals the base program")
            let lit: StillImage = try Self.draw(host, scene, GridShot(cases: cases, isVariant: true,
                                                                      gain: Self.contrastGain))
            #expect((lit == base) == (grid == .pip), "\(grid): the wanted codes are lit, a pip never")
            guard cases.allSatisfy({ $0.others != nil }) else { continue }
            let other: StillImage = try Self.draw(host, scene, GridShot(cases: cases, isVariant: true,
                                                                        gain: Self.contrastGain, wantsOthers: true))
            #expect(other == base, "\(grid): codes that are not wanted equal the base program")
        }
        #expect(scene.problems.isEmpty, "\(scene.problems)")
        Lit.finish(host, "highlight off")
        try Self.checkUncoded()
    }

    /// A dial and a flower that lost a vertex have no codes; a selection leaves them, trail included, as they are.
    static func checkUncoded() throws {
        let shot: Shot = try start("pg-041")
        let snapshot: BloomSceneSnapshot = try shot.snapshot()
        var parts: [BloomScenePart] = []
        for part in snapshot.parts {
            let isDial: Bool = part.kind == .loop
            parts.append(BloomScenePart(kind: part.kind, index: part.index,
                                        mesh: isDial ? Safety.withoutLastVertex(part.mesh) : part.mesh,
                                        records: part.records, role: part.role))
        }
        let bad: BloomSceneSnapshot = Safety.damaged(Safety.copy(snapshot, parts: parts), flower: 1)
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(shot, look: try Lit.look())
        drawing.useSnapshotForTesting(bad)
        try #require(drawing.uncoded == [PhaseGardenDrawKey(kind: .loop, index: 0),
                                         PhaseGardenDrawKey(kind: .plant, index: 1)], "\(drawing.uncoded)")
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Lit.frame(host, size: size)
        for part in [BloomHighlightPart.slot(0), .slot(3), .flower(1), .slot(99), .flower(9), .flower(-1)] {
            drawing.setHighlight(part, gain: contrastGain)
            #expect(try Lit.frame(host, size: size) == plain, "\(part) has no codes or is not there")
        }
        drawing.setHighlight(.flower(0), gain: contrastGain)
        #expect(try Lit.frame(host, size: size) != plain, "a flower with codes is lit")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        Lit.finish(host, "without codes")
    }

    // MARK: - Programs

    @Test func variantUniformVectors() throws {
        let scene: PhaseGardenVariantCountScene = PhaseGardenVariantCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Lit.frame(host, size: 8)
        Lit.finish(host, "variant uniform vectors")
        #expect(scene.failures.isEmpty, "\(scene.failures)")
        for (classIndex, predicted) in zip(Self.variantClasses, Self.predictedVectors) {
            let count: Int = try #require(scene.vectors[classIndex], "class \(classIndex): no count")
            let names: [String] = scene.names[classIndex] ?? []
            print("PROBE uniform-vectors \(classIndex) \(count) predicted \(predicted)")
            #expect(count > 0 && count <= Look.uniformLimit, "class \(classIndex): \(count) vectors in \(names)")
            for name in [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh] {
                #expect(names.contains(name), "class \(classIndex): \(name) is active")
            }
        }
    }

    @Test func baseSourcesHoldNoHighlight() {
        for (classIndex, digest) in Self.baseDigests.enumerated() {
            let source: LitProgramSource = PhaseGardenShaders.programSource(classIndex: classIndex)
            #expect(ShaderSourcePins.digest(source.vertex + source.fragment) == digest, "program \(classIndex)")
            for mark in ["PG_HIGHLIGHT", "u_highlight", "vc_highlight", "pg_lit(", "#error"] {
                #expect(!source.vertex.contains(mark) && !source.fragment.contains(mark), "\(classIndex): \(mark)")
            }
        }
        for (kind, classIndex) in Self.variants {
            let source: LitProgramSource = PhaseGardenShaders.programSource(classIndex: classIndex)
            let base: LitProgramSource = PhaseGardenShaders.programSource(classIndex: kind.rawValue)
            #expect(source.vertex == base.vertex, "class \(classIndex): the vertex text of \(kind)")
            #expect(!source.fragment.contains("#error"), "class \(classIndex) is known")
            for line in ["#define PG_PROGRAM \(kind.rawValue)\n", "#define PG_HIGHLIGHT\n",
                         "vc_highlightCoveredRange("] {
                #expect(source.fragment.contains(line), "class \(classIndex): \(line)")
            }
            #expect(source.fragmentName != base.fragmentName, "class \(classIndex) has its own name")
        }
        for classIndex in [-1, 15, 16] {
            #expect(PhaseGardenShaders.programSource(classIndex: classIndex).fragment.contains("#error"),
                    "class \(classIndex) has no program")
        }
    }

    @Test func variantsStandInTheDrawOrder() throws {
        #expect(PhaseGardenShaders.programOrder == Self.wantedOrder, "\(PhaseGardenShaders.programOrder)")
        let look: BloomLook = try Lit.look()
        for level in Self.levels {
            let shot: Shot = try Self.start(level.id)
            let drawing: PhaseGardenLitDrawing = try Lit.drawing(shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Lit.frame(host, size: Lit.measureSize)
            let footprint: PhaseGardenFootprint = try shot.footprint(look: look, size: plain.width)
            for part in [BloomHighlightPart.slot(level.slot), .flower(1)] {
                let label: String = "\(level.id) \(part)"
                drawing.setHighlight(part, gain: Self.gain)
                let lit: StillImage = try Lit.frame(host, size: Lit.measureSize)
                let picture: Selection = Selection(footprint: footprint, part: part, loop: shot.level.loop)
                var pixels: Int = 0
                var agreeing: Int = 0
                for p in 0..<footprint.samples.count where picture.shown(p) != nil {
                    pixels += 1
                    if picture.agrees(lit, p, gain: Self.gain) { agreeing += 1 }
                }
                let changed: (inside: Int, outside: Int) = Self.changes(
                    lit, plain, area: picture.silhouette().dilated(radius: 1))
                print("PROBE highlight-drawn \(label) \(agreeing) of \(pixels) in=\(changed.inside) "
                      + "out=\(changed.outside)")
                #expect(pixels >= Lit.leastPixels, "\(label) is in sight")
                #expect(Double(agreeing) >= Lit.borderedShare * Double(pixels), "\(label) is drawn, and lit")
                #expect(changed.inside > 0 && changed.outside == 0, "\(label): only its own pixels change")
            }
            Lit.expectLit(drawing, level.id)
            Lit.finish(host, "\(level.id) draw order")
        }
    }

    // MARK: - Heads

    /// A low view of pg-041 across the garden, in which the heads of flowers 0 and 2 stand one behind the other. No
    /// level has overlapping heads in its authored view.
    static func overlappingView(_ shot: Shot) throws -> OrbitCamera {
        var camera: OrbitCamera = PhaseGardenSceneCompiler.camera(try shot.snapshot())
        camera.yaw = 5 * Double.pi / 6
        camera.pitch = 0.03
        return camera
    }

    @Test func onlyTheChosenHeadChanges() throws {
        let look: BloomLook = try Lit.look()
        let shot: Shot = try Self.start("pg-041")
        let camera: OrbitCamera = try Self.overlappingView(shot)
        let view: Mat4 = camera.projection(aspect: 1) * camera.view()
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(shot, look: look)
        drawing.camera = camera
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Lit.frame(host, size: Lit.measureSize)
        let footprint: PhaseGardenFootprint = try shot.footprint(look: look, size: plain.width)
        var heads: [ProjectedCoverage] = []
        for flower in 0..<shot.level.flowerCount {
            let meshes: [Mesh] = footprint.picture.pieces.filter { $0.isPetal && $0.index == flower }
                .compactMap { $0.mesh }
            heads.append(ProjectedCoverage.mask(meshes, viewProjection: view, size: footprint.size))
        }
        var overlap: [Int] = []
        for p in 0..<heads[0].cells.count where heads[0].cells[p] && heads[2].cells[p] { overlap.append(p) }
        try #require(overlap.count >= 8 * Lit.leastPixels, "heads 0 and 2 overlap in \(overlap.count) pixels")
        for flower in heads.indices {
            let picture: Selection = Selection(footprint: footprint, part: .flower(flower), loop: shot.level.loop)
            let area: ProjectedCoverage = picture.silhouette(viewProjection: view).dilated(radius: 1)
            for gain in [Self.gain, Self.contrastGain] {
                drawing.setHighlight(.flower(flower), gain: gain)
                let lit: StillImage = try Lit.frame(host, size: Lit.measureSize)
                let changed: (inside: Int, outside: Int) = Self.changes(lit, plain, area: area)
                let shared: Int = overlap.filter { Self.difference(lit, plain, $0) > 0 }.count
                print("PROBE highlight-head \(flower) at \(gain) in=\(changed.inside) out=\(changed.outside) "
                      + "overlap=\(shared) of \(overlap.count)")
                #expect(changed.inside > 0 && changed.outside == 0, "flower \(flower) at \(gain): \(changed)")
                if flower != 1 { #expect(shared > 0, "flower \(flower): its petals show where the heads overlap") }
            }
            // Every program of the selection draws, and its light is far below one 8-bit step: a head drawn in another
            // order would still change the pixels where two heads overlap.
            drawing.setHighlight(.flower(flower), gain: 1e-6)
            let faint: StillImage = try Lit.frame(host, size: Lit.measureSize)
            var most: Int = 0
            for p in 0..<footprint.samples.count { most = max(most, Self.difference(faint, plain, p)) }
            print("PROBE highlight-head-order \(flower) \(most)")
            #expect(most <= 1, "flower \(flower): the petals keep their order, \(most) bytes")
        }
        Lit.expectLit(drawing, "heads")
        Lit.finish(host, "heads")
    }

    // MARK: - Luminance

    /// The visible pixels of a selection by piece, those that agree with the CPU picture before the highlight, and the
    /// count of all.
    static func cells(_ bare: StillImage, _ picture: Selection) -> (byName: [String: [Int]], visible: Int) {
        var byName: [String: [Int]] = [:]
        var visible: Int = 0
        for p in 0..<picture.footprint.samples.count {
            guard let name = picture.shown(p) else { continue }
            visible += 1
            if picture.agrees(bare, p, gain: 0) { byName[name, default: []].append(p) }
        }
        return (byName, visible)
    }

    /// The rises of the mean encoded luminance over `cells` at the two gains.
    static func rises(_ frames: [StillImage], _ cells: [Int]) -> (first: Double, second: Double) {
        let before: Double = meanEncoded(frames[0], cells)
        return (meanEncoded(frames[1], cells) - before, meanEncoded(frames[2], cells) - before)
    }

    /// Draws `parts` of the final render of `id` at gain 0, 0.2 and 0.8 and hands each to `body` with its label.
    static func measure(_ id: String, _ parts: (PhaseGardenLevel) -> [BloomHighlightPart],
                        _ body: (String, [StillImage], [String: [Int]], Int) throws -> Void) throws {
        let look: BloomLook = try Lit.look()
        let shot: Shot = try start(id)
        // The frame without the glow tells which pixels show the piece the CPU picture has there.
        let bare: StillImage = try Lit.plain(shot, look: look, size: size)
        let footprint: PhaseGardenFootprint = try shot.footprint(look: look, size: bare.width)
        let made: (scene: EffectScene, drawing: PhaseGardenLitDrawing) = try Lit.finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let still: StillImage = try Lit.frame(host, size: size)
        try #require(still.width == bare.width, "\(id): one size")
        for part in parts(shot.level) {
            var frames: [StillImage] = [still]
            for gain in [gain, contrastGain] {
                made.drawing.setHighlight(part, gain: gain)
                frames.append(try Lit.frame(host, size: size))
            }
            let found: (byName: [String: [Int]], visible: Int) = cells(
                bare, Selection(footprint: footprint, part: part, loop: shot.level.loop))
            try body("\(id) \(part)", frames, found.byName, found.visible)
        }
        Lit.expectLit(made.drawing, id)
        #expect(made.scene.lastError == nil, "\(id): \(String(describing: made.scene.lastError))")
        Lit.finish(host, "\(id) rises")
    }

    @Test func wholeSelectionsRise() throws {
        var least: Double = Double.infinity
        for level in Self.levels {
            try Self.measure(level.id, { _ in [.slot(level.slot), .flower(1)] }) { label, frames, byName, visible in
                let cells: [Int] = byName.values.flatMap { $0 }
                let rise: (first: Double, second: Double) = Self.rises(frames, cells)
                print("PROBE highlight-rise \(label) +\(Self.text(rise.first)) +\(Self.text(rise.second)) "
                      + "measured=\(cells.count) of \(visible)")
                #expect(visible >= 8 && cells.count * 2 >= visible, "\(label): most of it is measured")
                #expect(rise.first >= Self.leastRise, "\(label): the rise at \(Self.gain)")
                #expect(rise.second > rise.first, "\(label): Increase Contrast rises further")
                least = min(least, rise.first)
            }
        }
        print("PROBE highlight-least-rise \(Self.text(least))")
        #expect(least.isFinite, "six selections were measured")
    }

    @Test func everyVisiblePieceRises() throws {
        var measured: Set<String> = []
        for level in Self.levels {
            let every: (PhaseGardenLevel) -> [BloomHighlightPart] = { (level: PhaseGardenLevel) in
                (0..<level.loop).map { .slot($0) } + (0..<level.flowerCount).map { .flower($0) }
            }
            try Self.measure(level.id, every) { label, frames, byName, _ in
                let isSlot: Bool = label.contains("slot")
                let names: [String] = isSlot ? ["sector", "badge", "mark"]
                    : ["stem", "tag", "corolla", "raised-petal", "low-petal", "bead"]
                let whole: [Int] = byName.values.flatMap { $0 }
                for (name, cells) in [("whole", whole)] + names.map({ ($0, byName[$0] ?? []) }) {
                    guard !cells.isEmpty else {
                        print("PROBE highlight-piece \(label) \(name) no pixel")
                        continue
                    }
                    let rise: (first: Double, second: Double) = Self.rises(frames, cells)
                    print("PROBE highlight-piece \(label) \(name) +\(Self.text(rise.first)) "
                          + "+\(Self.text(rise.second)) pixels=\(cells.count)")
                    #expect(rise.first > 0 && rise.second > 0, "\(label): the \(name) rises")
                    measured.insert(name)
                }
            }
        }
        print("PROBE highlight-pieces \(measured.sorted())")
        #expect(measured.isSuperset(of: ["whole", "sector", "mark", "stem", "raised-petal", "low-petal", "bead"]),
                "\(measured.sorted())")
    }

    @Test func highlightDoesNotGlow() throws {
        let look: BloomLook = try Lit.look()
        let glow: GlowSetting = try #require(look.glow, "tier 0 has a glow")
        // One 8-bit step above the encoded cap, in linear light.
        let encoded: Double = LitShading.encode(SIMD3<Double>(repeating: Self.cap)).x
        let limit: Double = FlashCounter.decodeTable[Int((encoded * 255).rounded(.up)) + 1]
        try #require(limit < glow.threshold, "one step above the cap is still below the threshold")
        var largest: Double = 0
        for level in Self.levels {
            let shot: Shot = try Self.start(level.id)
            let drawing: PhaseGardenLitDrawing = try Lit.drawing(shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Lit.frame(host, size: Self.size)
            let footprint: PhaseGardenFootprint = try shot.footprint(look: look, size: plain.width)
            // A neighbour of a glowing part may show that part's edge.
            let glowing: ProjectedCoverage = footprint.picture.silhouette(size: footprint.size) {
                (piece: PhaseGardenPiece) -> Bool in PhaseGardenClass.glowing.contains(piece.shown)
            }.dilated(radius: 1)
            var parts: [BloomHighlightPart] = (0..<shot.level.loop).map { .slot($0) }
            for flower in 0..<shot.level.flowerCount { parts.append(.flower(flower)) }
            var pixels: Int = 0
            for part in parts {
                let picture: Selection = Selection(footprint: footprint, part: part, loop: shot.level.loop)
                let area: ProjectedCoverage = picture.silhouette()
                for gain in [Self.gain, Self.contrastGain] {
                    drawing.setHighlight(part, gain: gain)
                    let lit: StillImage = try Lit.frame(host, size: Self.size)
                    var top: Double = 0
                    for p in 0..<area.cells.count
                    where area.cells[p] && !glowing.cells[p] && Self.difference(lit, plain, p) > 0 {
                        pixels += 1
                        top = max(top, FlashCounter.linearLuminance(rgba: lit.rgba, offset: p * 4))
                    }
                    #expect(top <= limit, "\(level.id) \(part) at \(gain): \(top)")
                    largest = max(largest, top)
                }
            }
            #expect(pixels > 0, "\(level.id): lit pixels in sight")
            Lit.expectLit(drawing, level.id)
            Lit.finish(host, "\(level.id) cap")
        }
        print("PROBE highlight-largest \(Self.text(largest)) limit \(Self.text(limit)) "
              + "threshold \(Self.text(glow.threshold))")
    }
}
#endif
