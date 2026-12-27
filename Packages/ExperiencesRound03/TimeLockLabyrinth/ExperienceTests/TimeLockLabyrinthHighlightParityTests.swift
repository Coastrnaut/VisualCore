// TimeLockLabyrinthHighlightParityTests — feature R03-G20-06 T-R03G2006-020 (US3; FR-R03G2006-007, 008;
// SC-R03G2006-004, 007; research D5, D6, D7; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §TimeLockLabyrinthLitDrawing, §Shader
// surface). The highlight variants 10 (dial), 11 (door frame) and 12 (route) against the CPU twin
// `LabyrinthShading.color(…, highlight:)`, what they must leave alone, and the player's camera:
//   - unselectedLitStillsAreUnchanged: the five sums of docs/apps/time-lock-labyrinth/stills-lit/ios27/SHA256SUMS as
//     literals, never written: nothing selected, no camera, 256 × 256, with the glow. Made and compared on iOS 27 only;
//   - clearedHighlightLeavesNoTrace: every version: the frames before a highlight and after it was cleared are equal;
//   - highlightMatchesTheTwin: twelve grids of 64 × 64 cells at gains 0.16 and 0.8 within 2/255 of the twin, no glow. A
//     grid mixes 8 cases of `TimeLockLabyrinthLookParityTests` and runs the variant's own `main`;
//   - strengthZeroEqualsTheBaseProgram: the grids at strength 0, byte for byte, and what a code outside the lit range
//     gives: the base picture on the route (other tiles, exit ring) and the frame, the dial's share on a dial;
//   - uncodedPartsKeepTheBaseProgram: tl-081 gate 1 at gain 0.8 with its dial, its frame or the route uncoded: that
//     part keeps its unselected bytes, the other two are lit; with all three uncoded the whole frame stays;
//   - variantUniformVectors, baseSourcesHoldNoHighlight, variantsStandInTheDrawOrder: budget, texts, order;
//   - wholeSelectionsRise, everyVisiblePartRises, sixtyPixelsRise: `selections` at the start on the focus tick, drawn
//     as the stills are;
//   - onlyTheSelectionChanges, highlightDoesNotGlow: frames without the glow;
//   - panesAreDrawnFarToNear, litAndFlatShareTheCamera: cameras half a turn apart.
//
// Masks and expectations come from `LabyrinthFootprint` and `LabyrinthSelectionMask`, the tests' own projection of the
// parts. Pixels behind a drawn pane, on the light of an open lintel, and within one pixel of either are left out of
// twin, rise and cap: a pane covers what is behind it, and the light belongs to no selected part. The frame's edge is
// read from the picture. "Encoded luminance" is the weighted sum of the encoded channels, as in the plan's models.
//
// A missing GL context throws and fails the test. Every host is destroyed with no leaked GPU object. No clock, no
// random source. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import Testing
import TimeLockLabyrinthCore
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import TimeLockLabyrinthExperience
@testable import TimeLockLabyrinthScene

// MARK: - Expectations without a drawing

/// What a selection lights in the CPU picture of a scene. Pure and deterministic; it names no shader and no drawing.
struct LabyrinthSelectionMask {
    /// The share of the gain on the dial outside the chosen slot and on the floor tile (contract, by hand).
    static let dialShare: Double = 0.6
    static let tileShare: Double = 2

    /// The picture, the selection and the code of the gate's floor tile.
    let footprint: LabyrinthFootprint
    let selection: LabyrinthSelection
    let tile: Int
    /// The pixels left out: behind a drawn pane, on the light of an open lintel, and within one pixel of either.
    let excluded: ProjectedCoverage

    /// The mask of `selection` of `level` in `footprint`.
    init(_ footprint: LabyrinthFootprint, _ selection: LabyrinthSelection, level: TimeLockLabyrinthLevel) {
        var cells: [Bool] = [Bool](repeating: false, count: footprint.samples.count)
        for p in 0..<cells.count {
            let front: Int = footprint.samples[p].piece
            let isLight: Bool = front >= 0 && footprint.pieces[front].partClass == .lintelOpen
            cells[p] = footprint.paneCount[p] > 0 || isLight
        }
        self.footprint = footprint
        self.selection = selection
        tile = level.gateIndices[selection.gate]
        excluded = ProjectedCoverage(size: footprint.size, cells: cells).dilated(radius: 1)
    }

    /// The strength code `code` of part `kind` of the selected gate gets from `gain`: the frame the gain, the chosen
    /// slot too and the rest of the dial its share, the gate's tile twice the gain and at most 1, the rest of the route
    /// nothing.
    static func strength(_ kind: LabyrinthPartKind, code: Int, slot: Int, tile: Int, gain: Double) -> Double {
        switch kind {
        case .dial: return code == slot ? gain : dialShare * gain
        case .door: return code <= 2 ? gain : 0
        case .route: return code == tile ? min(tileShare * gain, 1) : 0
        default: return 0
        }
    }

    /// The strength of `piece` at `gain`; 0 for a part of another gate and for a part without codes.
    func strength(_ piece: LabyrinthPiece, gain: Double) -> Double {
        guard piece.coded, piece.kind == .route || piece.index == selection.gate else { return 0 }
        return Self.strength(piece.kind, code: piece.code, slot: selection.slot, tile: tile, gain: gain)
    }

    /// The name of the lit part `piece` belongs to: "frame", "tile", "hub" or "slot-<code>"; nil for an unlit piece and
    /// for an open lintel, whose light stays.
    func name(_ piece: LabyrinthPiece) -> String? {
        guard strength(piece, gain: 1) > 0, piece.partClass != .lintelOpen else { return nil }
        switch piece.kind {
        case .door: return "frame"
        case .route: return "tile"
        default: return piece.code == footprint.states.loop ? "hub" : "slot-\(piece.code)"
        }
    }

    /// The names of every lit part of a gate.
    var names: [String] {
        var out: [String] = ["frame", "tile", "hub"]
        for slot in 0..<footprint.states.loop { out.append("slot-\(slot)") }
        return out
    }

    /// The visible pixels of every lit part, by name, without the excluded ones and those two pieces share.
    var pixels: [String: [Int]] {
        let labels: [String?] = footprint.pieces.map { name($0) }
        var out: [String: [Int]] = [:]
        for p in 0..<footprint.samples.count where !excluded.cells[p] {
            let sample: LabyrinthSample = footprint.samples[p]
            guard sample.piece >= 0, !sample.contested, let label = labels[sample.piece] else { continue }
            out[label, default: []].append(p)
        }
        return out
    }

    /// The silhouette of frame, tile and dial, taken without the panes and grown by one pixel.
    var silhouette: ProjectedCoverage {
        footprint.silhouette { strength($0, gain: 1) > 0 }.dilated(radius: 1)
    }

    /// The twin's encoded colour of pixel `p` at `gain`; nil where the backdrop or two pieces at one depth lie. A pane
    /// in front is not regarded.
    func shaded(_ p: Int, gain: Double) -> SIMD3<Double>? {
        let sample: LabyrinthSample = footprint.samples[p]
        guard sample.piece >= 0, !sample.contested else { return nil }
        let piece: LabyrinthPiece = footprint.pieces[sample.piece]
        let inputs: LabyrinthShadeInputs = LabyrinthFootprint.inputs(
            kind: piece.kind, index: piece.index, code: piece.code, position: sample.position,
            states: footprint.states, look: footprint.look, palette: footprint.palette,
            variety: footprint.variety, beat: 0, coded: piece.coded)
        return LabyrinthShading.color(class: piece.partClass, normal: sample.normal,
                                      toViewer: footprint.eye - sample.position, look: footprint.look, inputs: inputs,
                                      highlight: strength(piece, gain: gain))
    }
}

/// The CPU picture of the pieces of a footprint from another camera: the opaque piece in front, and every pane before
/// it from near to far. Pure and deterministic.
struct LabyrinthCameraPicture {
    let footprint: LabyrinthFootprint
    let eye: SIMD3<Double>
    let samples: [LabyrinthSample]
    /// Per pixel the front points of the panes before the opaque one, nearest first.
    let panes: [[LabyrinthSample]]

    /// The pieces of `footprint` seen by `camera` at aspect 1.
    init(_ footprint: LabyrinthFootprint, camera: OrbitCamera) {
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let count: Int = footprint.size * footprint.size
        var opaque: [LabyrinthSample] = [LabyrinthSample](repeating: .empty, count: count)
        for number in footprint.pieces.indices where !footprint.pieces[number].isPane {
            LabyrinthFootprint.raster(footprint.pieces[number], number: number, viewProjection: matrix,
                                      size: footprint.size, into: &opaque)
        }
        var layers: [[LabyrinthSample]] = [[LabyrinthSample]](repeating: [], count: count)
        for number in footprint.pieces.indices where footprint.pieces[number].isPane {
            var one: [LabyrinthSample] = [LabyrinthSample](repeating: .empty, count: count)
            LabyrinthFootprint.raster(footprint.pieces[number], number: number, viewProjection: matrix,
                                      size: footprint.size, into: &one)
            for p in 0..<count where one[p].piece >= 0 && one[p].depth < opaque[p].depth { layers[p].append(one[p]) }
        }
        for p in 0..<count where layers[p].count > 1 { layers[p].sort { $0.depth < $1.depth } }
        self.footprint = footprint
        eye = LabyrinthFootprint.point(camera.eye)
        samples = opaque
        panes = layers
    }

    /// The twin's encoded colour of `sample` from this camera.
    private func shaded(_ sample: LabyrinthSample) -> SIMD3<Double> {
        let piece: LabyrinthPiece = footprint.pieces[sample.piece]
        let inputs: LabyrinthShadeInputs = LabyrinthFootprint.inputs(
            kind: piece.kind, index: piece.index, code: piece.code, position: sample.position,
            states: footprint.states, look: footprint.look, palette: footprint.palette,
            variety: footprint.variety, beat: 0, coded: piece.coded)
        return LabyrinthShading.color(class: piece.partClass, normal: sample.normal, toViewer: eye - sample.position,
                                      look: footprint.look, inputs: inputs)
    }

    /// The encoded pixel `p` with its panes laid over the opaque point far to near, or near to far when `reversed`; nil
    /// where the backdrop or two pieces at one depth lie.
    func composite(_ p: Int, reversed: Bool = false) -> SIMD3<Double>? {
        guard samples[p].piece >= 0, !samples[p].contested else { return nil }
        var colour: SIMD3<Double> = shaded(samples[p])
        let order: [LabyrinthSample] = reversed ? panes[p] : Array(panes[p].reversed())
        for pane in order {
            colour = LabyrinthShading.composite(pane: shaded(pane), over: colour, look: footprint.look)
        }
        return colour
    }
}

// MARK: - Grid scene

/// One highlighted grid: cases of one program and the codes lit in each of them.
struct LabyrinthHighlightGrid {
    /// The printed name.
    let name: String
    /// The base class of the cases and its variant.
    let base: Int
    let variant: Int
    /// The cases, spread over the cells as `TimeLockLabyrinthLookParityTests` spreads them.
    let cases: [LabyrinthGridCase]
    /// The lit codes per case, as the drawing writes them for a gate.
    let codes: [ClosedRange<Int>]
}

/// Draws one highlighted grid per frame: a full-screen pass per case, each keeping only its own cells.
@MainActor
final class LabyrinthHighlightGridScene: RenderScene {
    /// What the next frame draws: the grid, its class, the gain, and codes that replace the grid's own.
    struct Shot {
        let grid: LabyrinthHighlightGrid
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
        for index in [1, 2, 4] + TimeLockLabyrinthHighlightParityTests.variantClasses {
            guard let fragment = LabyrinthCellFragment.text(index) else {
                problems.append("class \(index): not one main, one output and four varyings")
                continue
            }
            do {
                programs[index] = try context.resources.program(
                    vertex: LabyrinthGridScene.vertex, fragment: fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: "tl-grid.vert", fragmentName: "tl-highlight-grid-\(index).frag")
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
        guard let shot, let program = programs[shot.classIndex] else { return }
        program.use()
        let count: Int = shot.grid.cases.count
        for (number, item) in shot.grid.cases.enumerated() {
            LabyrinthWriters.bind(program, kind: item.kind, index: item.index, isPane: false, coded: item.coded,
                                  states: item.states, look: item.look, palette: item.palette, variety: item.variety,
                                  beat: item.beat)
            HighlightUniforms.set(program, strength: shot.gain, codes: shot.codes ?? shot.grid.codes[number])
            LabyrinthCellFragment.bind(program, item, number: number, count: count, width: width, height: height,
                                       opaque: true)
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
final class LabyrinthVariantCountScene: RenderScene {
    /// The uniform vectors per variant class, `u_mvp` left out.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per variant class.
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per class.
    private(set) var failures: [String] = []

    func setup(_ context: RenderContext) throws {
        for classIndex in TimeLockLabyrinthHighlightParityTests.variantClasses {
            let source: LitProgramSource = TimeLockLabyrinthShaders.programSource(classIndex: classIndex)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                vectors[classIndex] = LabyrinthProgramScene.count(built)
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

// MARK: - The suite

/// The highlight parity, text, order, luminance and camera tests (see the file header).
@Suite("TimeLockLabyrinthHighlightParityTests", .serialized) @MainActor
struct TimeLockLabyrinthHighlightParityTests {
    typealias Look = TimeLockLabyrinthLookParityTests
    typealias Lit = LabyrinthLitFixture
    typealias Shot = LabyrinthLitShot
    typealias Mask = LabyrinthSelectionMask

    /// The variant classes: dial 10, door frame 11, route 12, and their uniform vectors as predicted (printed only).
    nonisolated static let variantClasses: [Int] = [10, 11, 12]
    static let predictedVectors: [Int] = [23, 18, 19]
    /// The draw order of the contract: each variant right after its base class, the panes last.
    static let wantedOrder: [Int] = [9, 0, 1, 12, 2, 11, 4, 10, 5, 6, 7, 8, 3]
    /// The define only the variants have, and the prefixes of their uniforms and of the shared function.
    static let highlightDefine: String = "TL_HIGHLIGHT"
    static let highlightUniform: String = "u_highlight"
    static let highlightFunction: String = "vc_highlightCovered"
    /// Codes that no part has.
    static let absentCodes: ClosedRange<Int> = 200...201
    /// Codes that hold every part's own.
    static let everyCode: ClosedRange<Int> = 0...199
    /// The default gain and the gain under Increase Contrast, by hand.
    static let gain: Double = 0.16
    static let contrastGain: Double = 0.8
    /// The recorded stills' edge in pixels.
    static let size: Int = TimeLockLabyrinthLitStillTests.size
    /// The selections of the frame tests (SC-007), slot 0 each, and the pixels the plan's model finds up by
    /// `leastRise`.
    static let selections: [(id: String, gate: Int, predicted: Int)] = [
        (id: "tl-001", gate: 0, predicted: 635), (id: "tl-041", gate: 1, predicted: 153),
        (id: "tl-081", gate: 1, predicted: 111),
    ]
    /// The least rise of the mean over a selection, the rise of a pixel that counts, and the least number of those.
    static let leastRise: Double = 0.05
    static let leastRaised: Int = 60
    /// The linear luminance cap of a lit part and the glow threshold.
    static let cap: Double = 0.40
    static let glowThreshold: Double = 0.55
    /// The sums of docs/apps/time-lock-labyrinth/stills-lit/ios27/SHA256SUMS.
    static let litDigests: [(id: String, sha256: String)] = [
        (id: "tl-001", sha256: "c5fbc27d43608b5e824aa8b8def4e1a0b83a49923c64774fe6d0cf42645b179f"),
        (id: "tl-021", sha256: "3393c11539ac934b65488599ea1c1f631654110d9effb7e0e3d5fe7b776fbf8b"),
        (id: "tl-041", sha256: "21ea975ca96589089fc0b2efacb0073e1525bfd2e4236a913be7b2850a9e74c9"),
        (id: "tl-061", sha256: "ac807d48ae95a14afa38cbb0aca00146f1e5de5cba8da17055eaae1e93094bf3"),
        (id: "tl-081", sha256: "084febd084faca40a7702d2c2498bc9b3e741ee3d5a9da8c1eef1c7434548f45"),
    ]
    /// The digests of the ten base texts (vertex and fragment), from the log of run-check R03-G20-05.sim-27-look-x-c1.
    static let baseDigests: [(program: LabyrinthProgram, sha256: String)] = [
        (program: .board, sha256: "ab1f7c2fdbd3374bac70685afe474208bdc3e04828075ae8bbb0b93efa9b3ce5"),
        (program: .route, sha256: "f61171d8cd30b924a609f61b851a72c0192060df2f918af2658c4c947b947c16"),
        (program: .door, sha256: "a37813096eebde32de5e8cc27a5404813909776cc0c57b5fdddc62dc2248662c"),
        (program: .pane, sha256: "d565c66bc2bbbfa9991d64f663528100c4eccbfdef3add2958d6e5891e101b37"),
        (program: .dial, sha256: "c2558c53cd8c52648bae3e1e26081b9f71ac51bee916d51428cbe384ba71e6ef"),
        (program: .echoes, sha256: "bbc29a0db5b7adafdca33b444fb4551b364ee3641dfecc364bddd919aadf518b"),
        (program: .bodies, sha256: "4d1e4c5f4dff4e61c889b8d023ad93933aebfa34d238aa8dfbe8331fd559e13e"),
        (program: .cursor, sha256: "e208f8ca64cb91c6c9c0c8d248715a2017ab04e0c6c91542e9d1412a9675a6ff"),
        (program: .verdict, sha256: "1c567df6c3c4d985172be7fe7eb8af84796c49aefbc07e96a644fc528cd305d2"),
        (program: .backdrop, sha256: "1f7c8a229a1117602b53c4da0838040d8949554a8e4766b244d15508a9376884"),
    ]
    /// The least number of pixels that tell the order of two panes; the CPU picture has 69 and 158.
    static let leastPairs: Int = 40
    /// The edge of the camera frames in points and in pixels, and the largest distance of a drawn vertex in points.
    static let cameraPoints: Int = 256
    static let cameraPixels: Int = 1_024
    static let cameraTolerance: Double = 0.5

    // MARK: - Grids

    /// A grid of 8 cases of `pool`, evenly spread; `codes` gives the lit codes of a case.
    static func grid(_ name: String, _ pool: [LabyrinthGridCase], base: Int, variant: Int,
                     codes: (LabyrinthGridCase) -> ClosedRange<Int>) throws -> LabyrinthHighlightGrid {
        let cases: [LabyrinthGridCase] = Look.chosen([name: pool])
        try #require(cases.count == Look.casesPerGrid, "\(name): \(cases.count) cases of \(pool.count)")
        return LabyrinthHighlightGrid(name: name, base: base, variant: variant, cases: cases, codes: cases.map(codes))
    }

    /// The twelve lit grids: each class of a lit part, a slot once chosen and once not.
    static func litGrids() throws -> [LabyrinthHighlightGrid] {
        let all: [LabyrinthPartClass: [String: [LabyrinthGridCase]]] = try Look.cases()
        func pool(_ partClass: LabyrinthPartClass, _ key: String) -> [LabyrinthGridCase] { all[partClass]?[key] ?? [] }
        func other(_ item: LabyrinthGridCase) -> ClosedRange<Int> {
            let next: Int = (item.code + 1) % item.states.loop
            return next...next
        }
        var out: [LabyrinthHighlightGrid] = []
        for partClass in [LabyrinthPartClass.sectorOpen, .sectorClosed] {
            let slots: [LabyrinthGridCase] = pool(partClass, "dial true")
            out.append(try grid("\(partClass)-chosen", slots, base: 4, variant: 10) { $0.code...$0.code })
            out.append(try grid("\(partClass)-other", slots, base: 4, variant: 10) { other($0) })
        }
        for partClass in [LabyrinthPartClass.hubFree, .hubLocked] {
            out.append(try grid("\(partClass)", pool(partClass, "dial true"), base: 4, variant: 10) { _ in 0...0 })
        }
        let doors: [LabyrinthGridCase] = pool(.brass, "door true")
        out.append(try grid("posts", doors.filter { $0.code < 2 }, base: 2, variant: 11) { _ in 0...2 })
        let lintels: [LabyrinthGridCase] = pool(.lintelOpen, "door true")
        out.append(try grid("lintel", lintels, base: 2, variant: 11) { _ in 0...2 })
        let moving: [LabyrinthGridCase] = lintels.filter { (item: LabyrinthGridCase) in
            let open: Double = 1 - item.states.closure[item.index]
            return open > 0.05 && open < 0.95
        }
        out.append(try grid("lintel-moving", moving, base: 2, variant: 11) { _ in 0...2 })
        out.append(try grid("tile", pool(.tile, "route true"), base: 1, variant: 12) { $0.code...$0.code })
        let walked: [LabyrinthGridCase] = pool(.tileWalked, "route true")
        out.append(try grid("tile-walked", walked, base: 1, variant: 12) { $0.code...$0.code })
        let closed: [LabyrinthGridCase] = (lintels + doors).filter { (item: LabyrinthGridCase) in
            item.code == 2 && item.states.closure[item.index] == 1
        }
        out.append(try grid("lintel-closed", closed, base: 2, variant: 11) { _ in 0...2 })
        return out
    }

    /// The parts of the route that a selection leaves alone: the other tiles and the ring of the exit, lit or not.
    static func restGrids() throws -> [LabyrinthHighlightGrid] {
        let all: [LabyrinthPartClass: [String: [LabyrinthGridCase]]] = try Look.cases()
        var out: [LabyrinthHighlightGrid] = []
        for partClass in [LabyrinthPartClass.tile, .tileWalked, .goalDim, .goalLit] {
            let pool: [LabyrinthGridCase] = all[partClass]?["route true"] ?? []
            out.append(try grid("\(partClass)-rest", pool, base: 1, variant: 12) { (item: LabyrinthGridCase) in
                let tile: Int = item.code == 0 ? 1 : 0
                return tile...tile
            })
        }
        return out
    }

    /// The twin's encoded colour of cell (`cx`, `cy`) lit with `gain`; the cell's geometry is that of
    /// `TimeLockLabyrinthLookParityTests.twin`.
    static func twin(_ grid: LabyrinthHighlightGrid, cx: Int, cy: Int, gain: Double) -> SIMD3<Double> {
        let number: Int = (cx + 3 * cy) % grid.cases.count
        let item: LabyrinthGridCase = grid.cases[number]
        let normal: SIMD3<Double> = cx == Look.grid - 1 ? .zero : ParityGrid.normal(cx)
        let viewer: SIMD3<Double> = cy == Look.grid - 1 ? .zero : ParityGrid.toViewer(cy) * 4
        let inputs: LabyrinthShadeInputs = LabyrinthFootprint.inputs(
            kind: item.kind, index: item.index, code: item.code, position: item.position(cx, cy, grid: Look.grid),
            states: item.states, look: item.look, palette: item.palette, variety: item.variety, beat: item.beat,
            coded: item.coded)
        let code: Int = grid.codes[number].lowerBound
        // A hub has the code behind the last slot, so it is never the chosen one.
        let slot: Int = item.code == item.states.loop ? -1 : code
        let strength: Double = Mask.strength(item.kind, code: item.code, slot: slot, tile: code, gain: gain)
        return LabyrinthShading.color(class: item.partClass, normal: normal, toViewer: viewer, look: item.look,
                                      inputs: inputs, highlight: strength)
    }

    /// One frame of `shot`, rows from the bottom up.
    static func draw(_ host: RenderHost, _ scene: LabyrinthHighlightGridScene,
                     _ shot: LabyrinthHighlightGridScene.Shot) throws -> [UInt8] {
        scene.shot = shot
        let image: StillImage = try Lit.frame(host, size: Look.grid)
        try #require(scene.problems.isEmpty, "\(scene.problems)")
        let row: Int = image.width * 4
        var bottomUp: [UInt8] = []
        bottomUp.reserveCapacity(image.rgba.count)
        for y in stride(from: image.height - 1, through: 0, by: -1) {
            bottomUp.append(contentsOf: image.rgba[(y * row)..<((y + 1) * row)])
        }
        return bottomUp
    }

    // MARK: - Frames

    /// The selection of slot 0 of `gate`.
    static func selection(_ gate: Int) -> LabyrinthSelection { LabyrinthSelection(gate: gate, slot: 0) }

    /// The start patterns of `id` at rest on their focus tick.
    static func startShot(_ id: String) throws -> Shot {
        let entry: LabyrinthCurriculumEntry = try Shot.entry(id)
        let start: LabyrinthPatterns = entry.level.startPatterns
        return try Shot.start(id, tick: TimeLockLabyrinthSceneCompiler.focusTick(entry.level, start))
    }

    /// The encoded luminance of pixel `p`.
    static func encoded(_ image: StillImage, _ p: Int) -> Double {
        let r: Double = Double(image.rgba[p * 4]) / 255
        let g: Double = Double(image.rgba[p * 4 + 1]) / 255
        let b: Double = Double(image.rgba[p * 4 + 2]) / 255
        return LitShading.luminance(SIMD3<Double>(r, g, b))
    }

    /// The mean encoded luminance of `image` over `cells`.
    static func mean(_ image: StillImage, _ cells: [Int]) -> Double {
        var sum: Double = 0
        for p in cells { sum += encoded(image, p) }
        return cells.isEmpty ? 0 : sum / Double(cells.count)
    }

    /// Whether the bytes of pixel `p` are within `tolerance` of `wanted`.
    static func agrees(_ image: StillImage, _ p: Int, _ wanted: SIMD3<Double>, tolerance: Int) -> Bool {
        for c in 0..<3 where abs(Int(image.rgba[p * 4 + c]) - ParityGrid.byte(wanted[c])) > tolerance { return false }
        return true
    }

    /// Whether two pictures have the same bytes at pixel `p`.
    static func same(_ a: StillImage, _ b: StillImage, _ p: Int) -> Bool {
        for c in 0..<4 where a.rgba[p * 4 + c] != b.rgba[p * 4 + c] { return false }
        return true
    }

    /// A number for a probe line.
    static func text(_ value: Double) -> String { String(format: "%.4f", value) }

    /// The pictures of one selection, drawn as the stills are, and the pixels of its parts.
    struct Rise {
        let id: String
        let mask: Mask
        /// Nothing selected, the default gain and the contrast gain, with the glow.
        let still: StillImage
        let lit: StillImage
        let strong: StillImage
        /// The visible pixels per part that the frame without the glow shows as the CPU picture does.
        let cells: [String: [Int]]
    }

    /// Draws `selections[number]`.
    static func rise(_ number: Int) throws -> Rise {
        let item: (id: String, gate: Int, predicted: Int) = selections[number]
        let look: LabyrinthLook = try Lit.look()
        let shot: Shot = try startShot(item.id)
        let bare: StillImage = try Lit.plain(shot, look: look, size: size)
        let mask: Mask = Mask(try shot.footprint(look: look, size: bare.width), selection(item.gate),
                              level: shot.entry.level)
        let made: (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing) = try Lit.finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let still: StillImage = try Lit.frame(host, size: size)
        made.drawing.setHighlight(mask.selection, gain: gain)
        let lit: StillImage = try Lit.frame(host, size: size)
        made.drawing.setHighlight(mask.selection, gain: contrastGain)
        let strong: StillImage = try Lit.frame(host, size: size)
        Lit.expectLit(made.drawing, item.id)
        #expect(made.scene.lastError == nil, "\(item.id): \(String(describing: made.scene.lastError))")
        Lit.finish(host, "\(item.id) rises")

        var cells: [String: [Int]] = [:]
        for (name, seen) in mask.pixels {
            var shown: [Int] = []
            for p in seen {
                guard let wanted = mask.shaded(p, gain: 0) else { continue }
                if agrees(bare, p, wanted, tolerance: Lit.twinTolerance) { shown.append(p) }
            }
            // A few edge pixels may show a neighbour; most of a part must be there.
            if seen.count >= Lit.leastPixels {
                #expect(shown.count * 2 >= seen.count, "\(item.id) \(name): \(shown.count) of \(seen.count) are drawn")
            }
            if !shown.isEmpty { cells[name] = shown }
        }
        return Rise(id: item.id, mask: mask, still: still, lit: lit, strong: strong, cells: cells)
    }

    // MARK: - T-R03G2006-020 the recorded stills

    @Test func unselectedLitStillsAreUnchanged() throws {
        let runtime: String = UIDevice.current.systemVersion
        let recorded: Bool = runtime == "27" || runtime.hasPrefix("27.")
        #expect(Self.litDigests.map { $0.id } == Lit.stills.map { $0.id }, "a sum per recorded still")
        let look: LabyrinthLook = try Lit.look()
        for item in Self.litDigests {
            let made: (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing) = try Lit.finalScene(
                try Shot.target(item.id), look: look)
            #expect(made.drawing.camera == nil, "\(item.id): no camera")
            #expect(made.drawing.highlighted == nil, "\(item.id): no highlight")
            let host: RenderHost = try RenderHost(scene: made.scene)
            let image: StillImage = try Lit.frame(host, size: Self.size)
            #expect(StillProbe.litPixels(image) > 0, "\(item.id): the frame shows the scene")
            let hex: String = try StillProbe.record(image, id: item.id, folder: nil)
            print("PROBE input-unselected \(item.id) \(runtime) compared=\(recorded) sha256=\(hex)")
            if recorded { #expect(hex == item.sha256, "\(item.id): the recorded lit still, byte for byte") }
            Lit.expectLit(made.drawing, item.id)
            Lit.finish(host, "\(item.id) unselected")
        }
    }

    @Test func clearedHighlightLeavesNoTrace() throws {
        let look: LabyrinthLook = try Lit.look()
        for item in Self.selections {
            let shot: Shot = try Self.startShot(item.id)
            let made: (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing) = try Lit.finalScene(shot, look: look)
            let drawing: TimeLockLabyrinthLitDrawing = made.drawing
            let chosen: LabyrinthSelection = Self.selection(item.gate)
            let host: RenderHost = try RenderHost(scene: made.scene)
            let plain: StillImage = try Lit.frame(host, size: Self.size)
            let codings: Int = drawing.codings
            drawing.setHighlight(chosen, gain: Self.gain)
            #expect(drawing.highlighted == chosen && drawing.highlightStrength == Self.gain, "\(item.id): the state")
            #expect(try Lit.frame(host, size: Self.size) != plain, "\(item.id): a selection changes the frame")
            drawing.setHighlight(chosen, gain: 0)
            #expect(drawing.highlighted == nil && drawing.highlightStrength == 0, "\(item.id): no gain, no key")
            #expect(try Lit.frame(host, size: Self.size) == plain, "\(item.id): a gain of 0 draws the plain frame")
            drawing.setHighlight(chosen, gain: Self.contrastGain)
            let strong: StillImage = try Lit.frame(host, size: Self.size)
            #expect(strong != plain, "\(item.id): the contrast gain changes the frame")
            drawing.releaseGPU()
            #expect(try Lit.frame(host, size: Self.size) == strong, "\(item.id): a release keeps the highlight")
            drawing.setHighlight(nil, gain: Self.contrastGain)
            #expect(try Lit.frame(host, size: Self.size) == plain, "\(item.id): a cleared selection leaves no trace")
            let level: TimeLockLabyrinthLevel = shot.entry.level
            for absent in [LabyrinthSelection(gate: level.gateCount, slot: 0), LabyrinthSelection(gate: -1, slot: 0),
                           LabyrinthSelection(gate: 0, slot: level.loop), LabyrinthSelection(gate: 0, slot: -1)] {
                drawing.setHighlight(absent, gain: Self.gain)
                #expect(try Lit.frame(host, size: Self.size) == plain, "\(item.id): \(absent) highlights nothing")
            }
            #expect(drawing.codings == codings, "\(item.id): no mesh was coded for a highlight")
            Lit.expectLit(drawing, item.id)
            Lit.finish(host, "\(item.id) cleared")
        }
    }

    // MARK: - T-R03G2006-020 parity

    @Test func highlightMatchesTheTwin() throws {
        let settings: LabyrinthInputSettings = LabyrinthInputSettings.standard
        #expect(settings.gain(increaseContrast: false) == Self.gain, "the default gain")
        #expect(settings.gain(increaseContrast: true) == Self.contrastGain, "the contrast gain")
        let grids: [LabyrinthHighlightGrid] = try Self.litGrids()
        #expect(grids.count == 12, "one grid per role and way to light it")
        let scene: LabyrinthHighlightGridScene = LabyrinthHighlightGridScene()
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
                var raised: Int = 0
                for cell in 0..<table.count where table[cell] != plain[cell] { raised += 1 }
                print("PROBE highlight-raised \(name) \(raised) of \(table.count)")
                // The light of a fully open lintel stays, so its grid changes only where a door moves.
                if grid.name != "lintel" { #expect(raised * 2 > table.count, "\(name): the twin changes") }
                let pixels: [UInt8] = try Self.draw(host, scene, LabyrinthHighlightGridScene.Shot(
                    grid: grid, classIndex: grid.variant, gain: gain))
                let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                    pixels: pixels, width: Look.grid, height: Look.grid, grid: Look.grid, expected: table,
                    tolerance: Look.toleranceBytes, name: name, probe: "highlight-parity \(name)")
                #expect(result.problems.isEmpty, "\(name): \(result.problems)")
                if result.worst != nil { compared += 1 }
            }
        }
        #expect(compared == grids.count * 2, "every grid is compared at both gains")
        Lit.finish(host, "highlight grids")
    }

    @Test func strengthZeroEqualsTheBaseProgram() throws {
        typealias Shot = LabyrinthHighlightGridScene.Shot
        let grids: [LabyrinthHighlightGrid] = try Self.litGrids()
        let rest: [LabyrinthHighlightGrid] = try Self.restGrids()
        let scene: LabyrinthHighlightGridScene = LabyrinthHighlightGridScene()
        let host: RenderHost = try RenderHost(scene: scene)
        var variants: Set<Int> = []
        for grid in grids + rest {
            let base: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: grid.base))
            var brightest: UInt8 = 0
            for p in stride(from: 0, to: base.count, by: 4) { brightest = max(brightest, base[p], base[p + 1]) }
            #expect(brightest > StillProbe.blackThreshold, "\(grid.name): the base grid is drawn")
            let zero: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: grid.variant))
            #expect(zero == base, "\(grid.name): strength 0 equals the base program")
            let absent: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: grid.variant,
                                                                  gain: Self.contrastGain, codes: Self.absentCodes))
            print("PROBE highlight-off \(grid.name) zero=\(zero == base) absent=\(absent == base)")
            if grid.variant == 10 {
                let share: Double = Mask.dialShare * Self.contrastGain
                let part: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: grid.variant, gain: share,
                                                                    codes: Self.everyCode))
                #expect(absent != base, "\(grid.name): the selected dial is lit outside the chosen slot")
                // The shader multiplies the share in Float, so a byte may round the other way.
                var worst: Int = 0
                for p in 0..<part.count { worst = max(worst, abs(Int(absent[p]) - Int(part[p]))) }
                #expect(worst <= 1, "\(grid.name): outside the chosen slot by its share of the gain, \(worst)")
            } else {
                #expect(absent == base, "\(grid.name): an uncovered code equals the base program")
            }
            variants.insert(grid.variant)
        }
        #expect(variants == Set(Self.variantClasses), "all three variants")
        for grid in rest {
            let base: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: grid.base))
            for gain in [Self.gain, Self.contrastGain] {
                let lit: [UInt8] = try Self.draw(host, scene, Shot(grid: grid, classIndex: grid.variant, gain: gain))
                #expect(lit == base, "\(grid.name): stays as it is at \(gain)")
            }
        }
        Lit.finish(host, "highlight off")
    }

    @Test func uncodedPartsKeepTheBaseProgram() throws {
        let look: LabyrinthLook = try Lit.look()
        let shot: Shot = try Self.startShot("tl-081")
        let level: TimeLockLabyrinthLevel = shot.entry.level
        let chosen: LabyrinthSelection = Self.selection(1)
        let kinds: [LabyrinthPartKind] = [.dial, .door, .route]
        func isOwn(_ kind: LabyrinthPartKind, _ index: Int) -> Bool { kind == .route || index == chosen.gate }
        for missing in kinds.map({ [$0] }) + [kinds] {
            let label: String = "without \(missing.map { $0.rawValue }.joined(separator: ", "))"
            let bad: (snapshot: LabyrinthSceneSnapshot, hit: Int) = TimeLockLabyrinthLitSafetyTests.damaged(
                try shot.snapshot()) { (part: LabyrinthScenePart) in
                    missing.contains(part.kind) && isOwn(part.kind, part.index)
                }
            try #require(bad.hit == missing.count, "\(label): \(bad.hit) damaged parts")
            let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(shot, look: look)
            drawing.useSnapshotForTesting(bad.snapshot)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Lit.frame(host, size: Lit.measureSize)
            drawing.setHighlight(chosen, gain: Self.contrastGain)
            let lit: StillImage = try Lit.frame(host, size: Lit.measureSize)
            let reason: String = drawing.codeReason ?? ""
            for kind in missing {
                let index: Int = kind == .route ? 0 : chosen.gate
                #expect(reason.contains("\(kind.rawValue) \(index)"), "\(label): the reason names it: \(reason)")
            }
            #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
            #expect(drawing.highlighted == chosen, "\(label): the gate is selected")
            if missing.count == kinds.count {
                #expect(lit == plain, "\(label): nothing can be lit")
                Lit.finish(host, label)
                continue
            }

            let footprint: LabyrinthFootprint = LabyrinthFootprint(
                lower: bad.snapshot, upper: nil, level: level, present: shot.present, look: look, palette: shot.palette,
                variety: shot.variety, size: plain.width)
            let mask: Mask = Mask(footprint, chosen, level: level)
            // A pixel beside a lit part may show that part's edge.
            let near: ProjectedCoverage = mask.silhouette
            var kept: Int = 0
            var moved: Int = 0
            for p in 0..<footprint.samples.count {
                let sample: LabyrinthSample = footprint.samples[p]
                guard sample.piece >= 0, !sample.contested else { continue }
                let piece: LabyrinthPiece = footprint.pieces[sample.piece]
                guard missing.contains(piece.kind), isOwn(piece.kind, piece.index) else { continue }
                #expect(!piece.coded, "\(label): the part has no codes")
                if Self.same(lit, plain, p) { kept += 1 } else if !near.cells[p] { moved += 1 }
            }
            print("PROBE highlight-uncoded \(missing[0].rawValue) kept=\(kept) moved=\(moved)")
            #expect(kept >= Lit.leastPixels, "\(label): the uncoded part is in sight")
            #expect(moved == 0, "\(label): \(moved) pixels of the uncoded part changed")
            var raised: Set<LabyrinthPartKind> = []
            for (name, cells) in mask.pixels {
                let before: Double = Self.mean(plain, cells)
                guard Self.mean(lit, cells) > before else { continue }
                raised.insert(name == "frame" ? .door : (name == "tile" ? .route : .dial))
            }
            let others: Set<LabyrinthPartKind> = Set(kinds).subtracting(missing)
            #expect(raised == others, "\(label): the coded parts of the gate are lit, not \(raised)")
            Lit.finish(host, label)
        }
    }

    // MARK: - T-R03G2006-020 programs

    @Test func variantUniformVectors() throws {
        let scene: LabyrinthVariantCountScene = LabyrinthVariantCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: 8, height: 8, time: 0)
        Lit.finish(host, "variant uniform vectors")
        #expect(scene.failures == [], "the variants compile")
        let wanted: [String] = [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh]
        for (position, classIndex) in Self.variantClasses.enumerated() {
            let count: Int = try #require(scene.vectors[classIndex], "class \(classIndex): a count")
            let names: [String] = scene.names[classIndex] ?? []
            print("PROBE uniform-vectors \(classIndex) \(count) predicted \(Self.predictedVectors[position])")
            #expect(count > 0 && count <= Look.uniformLimit, "class \(classIndex): \(count) vectors: \(names)")
            for name in wanted { #expect(names.contains(name), "class \(classIndex): \(name) is active") }
        }
    }

    @Test func baseSourcesHoldNoHighlight() {
        typealias Shaders = TimeLockLabyrinthShaders
        #expect(Self.baseDigests.map { $0.program } == LabyrinthProgram.allCases, "ten base programs")
        let marks: [String] = [Self.highlightDefine, Self.highlightUniform, Self.highlightFunction]
        var texts: Set<String> = []
        var names: Set<String> = []
        for item in Self.baseDigests {
            let source: LitProgramSource = Shaders.programSource(classIndex: item.program.rawValue)
            let digest: String = ShaderSourcePins.digest(source.vertex + source.fragment)
            #expect(digest == item.sha256, "\(item.program): the text of R03-G20-05")
            for mark in marks {
                #expect(!source.vertex.contains(mark) && !source.fragment.contains(mark), "\(item.program): no \(mark)")
            }
            texts.insert(digest)
            names.insert(source.fragmentName)
        }
        for (classIndex, base) in [(10, 4), (11, 2), (12, 1)] {
            let source: LitProgramSource = Shaders.programSource(classIndex: classIndex)
            #expect(!source.fragment.contains("#error"), "class \(classIndex) is known")
            #expect(source.fragment.contains("#define TL_PROGRAM \(base)\n#define \(Self.highlightDefine)\n"),
                    "class \(classIndex): program \(base) with the highlight")
            for name in [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh] {
                #expect(source.fragment.contains("uniform float \(name);"), "class \(classIndex): \(name)")
            }
            #expect(source.fragment.contains(Self.highlightFunction), "class \(classIndex): the shared rule")
            #expect(source.vertex == Shaders.programSource(classIndex: base).vertex, "class \(classIndex): vertex text")
            texts.insert(ShaderSourcePins.digest(source.vertex + source.fragment))
            names.insert(source.fragmentName)
        }
        #expect(texts.count == 13 && names.count == 13, "thirteen texts and names of their own")
        for classIndex in [-1, 13] {
            #expect(Shaders.programSource(classIndex: classIndex).fragment.contains("#error"),
                    "class \(classIndex) has no program")
        }
    }

    @Test func variantsStandInTheDrawOrder() throws {
        #expect(TimeLockLabyrinthShaders.programOrder == Self.wantedOrder, "each variant after its base, panes last")
        let look: LabyrinthLook = try Lit.look()
        for item in Self.selections {
            let shot: Shot = try Self.startShot(item.id)
            let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(shot, look: look)
            drawing.setHighlight(Self.selection(item.gate), gain: Self.gain)
            let host: RenderHost = try RenderHost(scene: drawing)
            let lit: StillImage = try Lit.frame(host, size: Lit.measureSize)
            let mask: Mask = Mask(try shot.footprint(look: look, size: lit.width), drawing.highlighted
                                  ?? Self.selection(item.gate), level: shot.entry.level)
            var agreeing: [String: Int] = [:]
            var seen: [String: Int] = [:]
            for (name, cells) in mask.pixels {
                let group: String = name == "frame" || name == "tile" ? name : "dial"
                for p in cells {
                    guard let wanted = mask.shaded(p, gain: Self.gain) else { continue }
                    seen[group, default: 0] += 1
                    if Self.agrees(lit, p, wanted, tolerance: Lit.twinTolerance) { agreeing[group, default: 0] += 1 }
                }
            }
            for group in ["frame", "tile", "dial"] {
                let pixels: Int = seen[group] ?? 0
                let share: Double = pixels > 0 ? Double(agreeing[group] ?? 0) / Double(pixels) : 0
                print("PROBE highlight-drawn \(item.id) \(group) \(Self.text(share)) \(pixels)")
                #expect(pixels >= Lit.leastPixels, "\(item.id): the selected \(group) is in sight")
                // Every edge pixel is counted here, so the share is that of a mask with its border.
                #expect(share >= Lit.borderedShare, "\(item.id): the selected \(group) is drawn, and lit")
            }
            Lit.expectLit(drawing, item.id)
            Lit.finish(host, "\(item.id) draw order")
        }
    }

    // MARK: - T-R03G2006-020 luminance

    @Test func wholeSelectionsRise() throws {
        for number in 0..<Self.selections.count {
            let made: Rise = try Self.rise(number)
            let cells: [Int] = made.cells.values.flatMap { $0 }.sorted()
            #expect(cells.count >= Lit.leastPixels, "\(made.id): the selection is in sight")
            let before: Double = Self.mean(made.still, cells)
            let rise: Double = Self.mean(made.lit, cells) - before
            let strong: Double = Self.mean(made.strong, cells) - before
            print("PROBE highlight-whole \(made.id) \(Self.text(before)) +\(Self.text(rise)) +\(Self.text(strong)) "
                  + "pixels=\(cells.count)")
            #expect(rise >= Self.leastRise, "\(made.id): \(rise) at \(Self.gain)")
            #expect(strong > rise, "\(made.id): Increase Contrast rises further")
        }
    }

    @Test func everyVisiblePartRises() throws {
        var measured: Int = 0
        for number in 0..<Self.selections.count {
            let made: Rise = try Self.rise(number)
            for name in made.mask.names {
                let label: String = "\(made.id) \(name)"
                guard let cells = made.cells[name] else {
                    print("PROBE highlight-rise \(label) hidden")
                    continue
                }
                let before: Double = Self.mean(made.still, cells)
                let rise: Double = Self.mean(made.lit, cells) - before
                let strong: Double = Self.mean(made.strong, cells) - before
                print("PROBE highlight-rise \(label) \(Self.text(before)) +\(Self.text(rise)) +\(Self.text(strong)) "
                      + "pixels=\(cells.count)")
                #expect(rise > 0, "\(label): \(rise) at \(Self.gain)")
                #expect(strong > rise, "\(label): Increase Contrast rises further, \(strong) to \(rise)")
                measured += 1
            }
        }
        #expect(measured >= 3 * Self.selections.count, "\(measured) parts were measured")
    }

    @Test func sixtyPixelsRise() throws {
        for (number, item) in Self.selections.enumerated() {
            let made: Rise = try Self.rise(number)
            var raised: Int = 0
            for cells in made.cells.values {
                for p in cells where Self.encoded(made.lit, p) - Self.encoded(made.still, p) >= Self.leastRise {
                    raised += 1
                }
            }
            print("PROBE highlight-pixels \(item.id) gate \(item.gate) \(raised) predicted \(item.predicted)")
            #expect(raised >= Self.leastRaised, "\(item.id): \(raised) pixels rise by \(Self.leastRise)")
        }
    }

    @Test func onlyTheSelectionChanges() throws {
        let look: LabyrinthLook = try Lit.look()
        let scenes: [(shot: Shot, gate: Int)] = [
            (shot: try Self.startShot("tl-081"), gate: 1), (shot: try Shot.target("tl-001", tick: 6), gate: 0),
        ]
        for scene in scenes {
            let id: String = scene.shot.entry.level.id
            let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(scene.shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Lit.frame(host, size: Lit.measureSize)
            let footprint: LabyrinthFootprint = try scene.shot.footprint(look: look, size: plain.width)
            if id == "tl-001" { #expect(footprint.held.contains(.goalLit), "\(id): the exit is lit") }
            let near: ProjectedCoverage = Mask(footprint, Self.selection(scene.gate),
                                               level: scene.shot.entry.level).silhouette
            for gain in [Self.gain, Self.contrastGain] {
                drawing.setHighlight(Self.selection(scene.gate), gain: gain)
                let lit: StillImage = try Lit.frame(host, size: Lit.measureSize)
                var inside: Int = 0
                var outside: Int = 0
                for p in 0..<near.cells.count where !Self.same(lit, plain, p) {
                    if near.cells[p] { inside += 1 } else { outside += 1 }
                }
                print("PROBE highlight-frame \(id) at \(gain) inside=\(inside) outside=\(outside)")
                #expect(inside > 0, "\(id): the selection changes its own pixels")
                #expect(outside == 0, "\(id): \(outside) pixels outside the selected parts change")
            }
            Lit.expectLit(drawing, id)
            Lit.finish(host, "\(id) only the selection")
        }
    }

    @Test func highlightDoesNotGlow() throws {
        let look: LabyrinthLook = try Lit.look()
        let glow: GlowSetting = try #require(look.glow, "tier 0 has a glow")
        #expect(glow.threshold == Self.glowThreshold, "the glow's threshold")
        // One 8-bit step above the encoded cap, in linear light.
        let shown: Double = LitShading.encode(SIMD3<Double>(repeating: Self.cap)).x
        let step: Int = Int((shown * 255).rounded(.up)) + 1
        let limit: Double = FlashCounter.decodeTable[step]
        #expect(limit < glow.threshold, "one step above the cap is still below the threshold")
        var largest: Double = 0
        for item in Self.selections {
            let shot: Shot = try Self.startShot(item.id)
            let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Lit.frame(host, size: Lit.measureSize)
            let footprint: LabyrinthFootprint = try shot.footprint(look: look, size: plain.width)
            let mask: Mask = Mask(footprint, Self.selection(item.gate), level: shot.entry.level)
            // A pixel beside a glowing part may show that part's edge.
            var cells: [Bool] = [Bool](repeating: false, count: footprint.samples.count)
            for p in 0..<cells.count where footprint.samples[p].piece >= 0 {
                let partClass: LabyrinthPartClass = footprint.pieces[footprint.samples[p].piece].partClass
                cells[p] = LabyrinthFootprint.glowing.contains(partClass)
            }
            let glowing: ProjectedCoverage = ProjectedCoverage(size: footprint.size, cells: cells).dilated(radius: 1)
            let lit: [Int] = mask.pixels.values.flatMap { $0 }.filter { !glowing.cells[$0] }
            #expect(lit.count >= Lit.leastPixels, "\(item.id): lit pixels in sight")
            for gain in [Self.gain, Self.contrastGain] {
                drawing.setHighlight(mask.selection, gain: gain)
                let image: StillImage = try Lit.frame(host, size: Lit.measureSize)
                #expect(image != plain, "\(item.id): the selection is lit at \(gain)")
                var top: Double = 0
                for p in lit { top = max(top, FlashCounter.linearLuminance(rgba: image.rgba, offset: p * 4)) }
                #expect(top <= limit && top < Self.glowThreshold, "\(item.id) at \(gain): a lit pixel of \(top)")
                largest = max(largest, top)
            }
            Lit.expectLit(drawing, item.id)
            Lit.finish(host, "\(item.id) cap")
        }
        print("PROBE highlight-largest \(Self.text(largest)) limit \(Self.text(limit))")
        #expect(largest > 0.9 * Self.cap, "the cap is reached at the contrast gain")
    }

    // MARK: - T-R03G2006-020 camera

    /// The authored camera of `snapshot` and the same turned by half a turn: yaw 0.6 and 0.6 + π.
    static func cameras(_ snapshot: LabyrinthSceneSnapshot) -> [OrbitCamera] {
        var first: OrbitCamera = TimeLockLabyrinthSceneCompiler.camera(snapshot)
        first.yaw = 0.6
        var second: OrbitCamera = first
        second.yaw = 0.6 + Double.pi
        return [first, second]
    }

    @Test func panesAreDrawnFarToNear() throws {
        let look: LabyrinthLook = try Lit.look()
        // All three doors of tl-061 are closed on tick 0. In the two authored-height views the panes hardly cover each
        // other, so two low views 10 degrees further round follow, in which panes 1 and 2 do.
        let shot: Shot = try Shot.start("tl-061", tick: 0)
        var cameras: [OrbitCamera] = Self.cameras(try shot.snapshot())
        for view in 0..<2 {
            var low: OrbitCamera = cameras[view]
            low.yaw = low.yaw + Double.pi / 18
            low.pitch = 0.05
            cameras.append(low)
        }
        let footprint: LabyrinthFootprint = try shot.footprint(look: look, size: Lit.measureSize)
        let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let authored: StillImage = try Lit.frame(host, size: Lit.measureSize)
        #expect(drawing.paneOrder == [2, 1, 0], "the authored camera: \(drawing.paneOrder)")
        let codings: Int = drawing.codings
        let builds: Int = drawing.partBuilds
        for (number, wanted) in [[2, 1, 0], [0, 1, 2], [2, 1, 0], [0, 1, 2]].enumerated() {
            drawing.camera = cameras[number]
            #expect(drawing.paneOrder == wanted, "view \(number): \(drawing.paneOrder)")
            let image: StillImage = try Lit.frame(host, size: Lit.measureSize)
            #expect((image == authored) == (number == 0), "view \(number): yaw 0.6 is the authored view")
            // Where two panes cover each other the picture tells their order.
            let picture: LabyrinthCameraPicture = LabyrinthCameraPicture(footprint, camera: cameras[number])
            var pairs: Int = 0
            var right: Int = 0
            var wrong: Int = 0
            for p in 0..<picture.panes.count where picture.panes[p].count > 1 {
                guard let far = picture.composite(p), let near = picture.composite(p, reversed: true) else { continue }
                pairs += 1
                if Self.agrees(image, p, far, tolerance: Lit.twinTolerance) { right += 1 }
                if Self.agrees(image, p, near, tolerance: Lit.twinTolerance) { wrong += 1 }
            }
            print("PROBE pane-order view \(number) pairs=\(pairs) far-to-near=\(right) near-to-far=\(wrong)")
            if number >= 2 {
                #expect(pairs >= Self.leastPairs, "view \(number): two panes cover each other")
                #expect(Double(right) >= Lit.borderedShare * Double(pairs), "view \(number): panes far to near")
                #expect(right > wrong, "view \(number): not near to far")
            }
        }
        #expect(drawing.codings == codings, "a camera codes no mesh")
        #expect(drawing.partBuilds == builds, "a camera builds no renderer")
        drawing.camera = nil
        #expect(drawing.paneOrder == [2, 1, 0], "without a camera the authored order")
        #expect(try Lit.frame(host, size: Lit.measureSize) == authored, "without a camera the authored view")
        Lit.expectLit(drawing, "panes")
        Lit.finish(host, "panes")
    }

    /// The box of the pixels of `image` accepted by `isDrawn`, as (left, top, right, bottom) edges in pixels.
    static func box(_ image: StillImage, _ isDrawn: (Int) -> Bool) -> SIMD4<Double>? {
        var box: SIMD4<Double>?
        for y in 0..<image.height {
            for x in 0..<image.width where isDrawn(y * image.width + x) {
                let cell: SIMD4<Double> = SIMD4<Double>(Double(x), Double(y), Double(x + 1), Double(y + 1))
                guard let old = box else {
                    box = cell
                    continue
                }
                box = SIMD4<Double>(min(old.x, cell.x), min(old.y, cell.y), max(old.z, cell.z), max(old.w, cell.w))
            }
        }
        return box
    }

    @Test func litAndFlatShareTheCamera() throws {
        let look: LabyrinthLook = try Lit.look()
        // The traveler alone stands on the entry, off the centre of the board, so its outermost vertices are told in
        // each drawing by the first and last row and column that it colours.
        let whole: LabyrinthSceneSnapshot = try Shot.start("tl-061", tick: 0).snapshot()
        let parts: [LabyrinthScenePart] = whole.parts.filter { $0.kind == .traveler }
        let traveler: LabyrinthScenePart = try #require(parts.first, "a traveler")
        let alone: LabyrinthSceneSnapshot = LabyrinthSceneSnapshot(
            levelFingerprint: whole.levelFingerprint, patterns: whole.patterns, tick: whole.tick, tier: whole.tier,
            detailTier: whole.detailTier, parts: parts, path: whole.path, sentinels: whole.sentinels,
            verdict: whole.verdict, readout: whole.readout, judgement: whole.judgement,
            vertexCount: traveler.mesh.positions.count, drawCalls: 1, boundsCentre: whole.boundsCentre,
            boundsRadius: whole.boundsRadius)
        let size: Int = Self.cameraPixels
        let flat: TimeLockLabyrinthGeometryDrawing = TimeLockLabyrinthGeometryDrawing(snapshot: alone)
        let lit: TimeLockLabyrinthLitDrawing = try Lit.drawing(try Shot.start("tl-061", tick: 0), look: look)
        lit.useSnapshotForTesting(alone)
        let fallen: TimeLockLabyrinthLitDrawing = try Lit.drawing(try Shot.start("tl-061", tick: 0), look: look)
        fallen.useSnapshotForTesting(alone)
        fallen.failSetupForTesting = true
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let litHost: RenderHost = try RenderHost(scene: lit)
        let fallenHost: RenderHost = try RenderHost(scene: fallen)
        // The backdrop alone: the same target, so the same gradient, and the traveler beyond the far plane.
        var away: OrbitCamera = TimeLockLabyrinthSceneCompiler.camera(alone)
        away.distance = away.distance * 0.001
        away.near = away.distance * 0.1
        away.far = away.distance * 2
        lit.camera = away
        let backdrop: StillImage = try Lit.frame(litHost, size: size)

        var tops: [SIMD4<Double>] = []
        for (number, camera) in Self.cameras(alone).enumerated() {
            let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
            var wanted: SIMD4<Double> = SIMD4<Double>(.infinity, .infinity, -.infinity, -.infinity)
            for index in traveler.mesh.indices {
                let clip: Vec4 = matrix * Vec4(traveler.mesh.positions[Int(index)], 1)
                let x: Double = (clip.x / clip.w * 0.5 + 0.5) * Double(size)
                let y: Double = (0.5 - clip.y / clip.w * 0.5) * Double(size)
                wanted = SIMD4<Double>(min(wanted.x, x), min(wanted.y, y), max(wanted.z, x), max(wanted.w, y))
            }
            tops.append(wanted)
            flat.camera = camera
            lit.camera = camera
            fallen.camera = camera
            let flatImage: StillImage = try Lit.frame(flatHost, size: size)
            let litImage: StillImage = try Lit.frame(litHost, size: size)
            let fallenImage: StillImage = try Lit.frame(fallenHost, size: size)
            #expect(fallen.fallbackReason != nil && fallenImage == flatImage, "view \(number): the fallback's camera")
            let flatBox: SIMD4<Double> = try #require(Self.box(flatImage) { (p: Int) in
                flatImage.rgba[p * 4] > 0 || flatImage.rgba[p * 4 + 1] > 0 || flatImage.rgba[p * 4 + 2] > 0
            }, "view \(number): the flat traveler")
            let litBox: SIMD4<Double> = try #require(Self.box(litImage) { (p: Int) in
                (0..<3).contains { abs(Int(litImage.rgba[p * 4 + $0]) - Int(backdrop.rgba[p * 4 + $0])) > 4 }
            }, "view \(number): the lit traveler")
            let scale: Double = Double(Self.cameraPoints) / Double(size)
            for (name, box) in [("flat", flatBox), ("lit", litBox)] {
                var worst: Double = 0
                for side in 0..<4 { worst = max(worst, abs(box[side] - wanted[side]) * scale) }
                print("PROBE camera-vertex view \(number) \(name) \(Self.text(worst)) points")
                #expect(worst <= Self.cameraTolerance, "view \(number) \(name): \(box), not \(wanted)")
            }
        }
        let turned: SIMD4<Double> = tops[0] - tops[1]
        #expect(abs(turned.x) + abs(turned.y) > Double(size) / 10, "the views are told apart: \(turned)")
        #expect(flat.failureReason == nil && lit.fallbackReason == nil, "both drawings drew")
        Lit.finish(flatHost, "flat camera")
        Lit.finish(litHost, "lit camera")
        Lit.finish(fallenHost, "fallback camera")
    }
}
#endif
