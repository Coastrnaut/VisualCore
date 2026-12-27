// WavefrontWeaverHighlightParityTests — feature R03-G18-06 T-R03G1806-035 (agent H) (US3; FR-R03G1806-007;
// SC-R03G1806-007; research D7; data-model.md §WeaveDrawnState; contracts/interaction.md §Highlight and §iOS drawing).
// The highlight variants 6 (marks) and 7 (one source) against the CPU twin `WeaveShading.colour(…, highlight:)`, and
// what they must leave alone:
//   - testHighlightMatchesTheTwin: 13 grids at gain 0.5 and at 1.0, 64 × 64 cells each, within 2/255 of the twin and
//     before any glow. The grids are those of `WavefrontWeaverLookParityTests` (its cells, angles, beat and uniforms,
//     reused) with the variant's own program in place of its base, its own `main` included. So the variant's class,
//     its code and its test of the covered range are compared too, and no GLSL function name of the variant is
//     assumed. Five grids are the marks: the code is the lattice cell, 20 … 43 of the 64 are covered. Five are the
//     pieces of a source, each covered as data-model.md says (ball 0 … 0, dial 1 … 2). Three hold all pieces side by
//     side, with the ball, the dial and the whole source covered.
//   - testZeroStrengthAndUncoveredCodesEqualTheBaseProgram: the same 13 grids by the base program, by the variant at
//     strength 0 and by the variant over codes no fragment has: three equal frames.
//   - testNothingOutsideThePartChanges: real frames of four levels at their start, without glow, 512 × 512. Each
//     source, each piece of a source with two controls and each kind of mark is lit once; outside the projection of
//     its triangles, grown by one pixel for the rasteriser's edges, no pixel changes.
//   - testVariantUniformVectors: at most 32 active uniform vectors; 28 and 15 are predicted and printed.
//   - testBaseSourcesHoldNoHighlight: the texts of classes 0 … 5 and of the variants, the variant of every class and
//     the class order.
//   - testUnknownAndUncodedSelectionsDrawNothing: selections the level does not have, gains that light nothing and a
//     source whose part codes failed draw the plain frame; a sound source beside it is still lit.
//   - testFallbackDrawsNoHighlight: the flat scene after a failed setup, a failed first build and a failed build of
//     the variant itself.
// A missing GL context throws and fails the test. Every host is destroyed with no leaked GPU object. No clock, no
// random source. Explicit types, plain loops.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import WavefrontWeaverCore
import XCTest
@testable import WavefrontWeaverExperience
@testable import WavefrontWeaverScene

/// Compiles the highlight variants once on the host's context and keeps their uniform vector counts; releases them at
/// teardown. Draws nothing (the variants' counterpart of `WeaveUniformCountScene`).
@MainActor
final class WeaveVariantCountScene: RenderScene {
    /// The uniform vectors per variant class, filled at setup.
    private(set) var vectors: [Int: Int] = [:]
    /// The active uniform names per variant class.
    private(set) var names: [Int: [String]] = [:]
    /// The build failures, one text per class.
    private(set) var failures: [String] = []
    /// The programs built at setup.
    private var programs: [ShaderProgram] = []

    /// Builds each class of `WavefrontWeaverHighlightParityTests.variantClasses`.
    func setup(_ context: RenderContext) throws {
        for classIndex in WavefrontWeaverHighlightParityTests.variantClasses {
            let source: LitProgramSource = WavefrontWeaverShaders.programSource(classIndex: classIndex)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                programs.append(built)
                vectors[classIndex] = WeaveUniformCountScene.count(built)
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

/// Thrown when a fragment, a cell or a pair of frames is not what a test needs.
struct WeaveHighlightSetupError: Error {
    /// What is missing.
    let text: String
}

@MainActor
final class WavefrontWeaverHighlightParityTests: XCTestCase {
    /// The look parity suite of R03-G18-05, whose cells, uniforms and fragments these tests reuse.
    typealias Look = WavefrontWeaverLookParityTests
    /// The lit still suite of R03-G18-05, whose drawings, frames and leak check these tests reuse.
    typealias Lit = WavefrontWeaverLitStillTests
    /// The lit safety suite of R03-G18-05, whose doctored snapshots these tests reuse.
    typealias Safety = WavefrontWeaverLitSafetyTests

    /// The variant classes: marks 6, one source 7.
    nonisolated static let variantClasses: [Int] = [6, 7]
    /// The uniform vectors predicted by the plan, in the order of `variantClasses` (printed, not asserted).
    static let predictedVectors: [Int] = [28, 15]
    /// The class order of the contract: each variant right after its base class.
    static let wantedOrder: [Int] = [5, 0, 2, 7, 3, 1, 6, 4]
    /// The define only the variants have.
    static let highlightDefine: String = "WW_HIGHLIGHT"
    /// The prefix of the three uniforms only the variants have.
    static let highlightUniform: String = "u_highlight"
    /// The default gain and the gain with increased contrast.
    static let gain: Double = WeaveInputSettings.standard.highlightGain
    static let fullGain: Double = 1
    /// The covered codes of the mark grids: 24 of the 64 lattice cells, three rows of blocks.
    static let coveredCells: ClosedRange<Int> = 20...43
    /// The covered codes of a ball, a dial and a whole source (data-model.md §WeaveDrawnState).
    static let ballCodes: ClosedRange<Int> = 0...0
    static let dialCodes: ClosedRange<Int> = 1...2
    static let sourceCodes: ClosedRange<Int> = 0...2
    /// Codes no fragment of a grid has.
    static let absentCodes: ClosedRange<Int> = 64...70
    /// The levels of the frame test: one source that turns; one that moves and turns; two layers; three sources.
    static let frameLevels: [String] = ["ww-001", "ww-026", "ww-061", "ww-081"]
    /// The level of the refused selections, with an uncoded source beside sound ones.
    static let uncodedLevel: String = "ww-081"

    /// One highlighted grid.
    struct HighlightCase: Sendable {
        /// The printed name.
        let name: String
        /// The R03-G18-05 grid it is drawn on.
        let item: Look.ParityCase
        /// The lit codes.
        let codes: ClosedRange<Int>
        /// Whether the three pieces of a source stand side by side, code (x + y) mod 3, instead of one class.
        var allPieces: Bool = false
    }

    /// How a grid is drawn.
    enum Mode: Int, CaseIterable, Sendable {
        /// The base program.
        case base
        /// The variant at strength 0 over the lit codes.
        case zero
        /// The variant at the default gain over codes no fragment has.
        case absent
    }

    /// One frame of a grid; `mode` nil lights the case's codes with `strength`.
    struct GridItem: Sendable {
        let highlight: HighlightCase
        var strength: Double = 0
        var mode: Mode?
    }

    /// The 13 grids of the file header.
    static func cases() -> [HighlightCase] {
        var out: [HighlightCase] = []
        let marks: [WeavePartClass] = [.ringLit, .ringBlaze, .ringDark, .frameQuiet, .frameBurning]
        for partClass in marks {
            out.append(HighlightCase(name: "hl-\(partClass)", item: Look.ParityCase(partClass: partClass),
                                     codes: coveredCells))
        }
        let pieces: [(partClass: WeavePartClass, source: Int, codes: ClosedRange<Int>)] = [
            (.bodyBall, 0, ballCodes), (.bodyBlock, 1, ballCodes), (.oscillator, 2, dialCodes),
            (.handTurn, 0, dialCodes), (.handLocked, 0, dialCodes),
        ]
        for piece in pieces {
            out.append(HighlightCase(name: "hl-\(piece.partClass)",
                                     item: Look.ParityCase(partClass: piece.partClass, source: piece.source),
                                     codes: piece.codes))
        }
        let wholes: [(name: String, source: Int, codes: ClosedRange<Int>)] = [
            ("ball", 3, ballCodes), ("dial", 1, dialCodes), ("source", 0, sourceCodes),
        ]
        for whole in wholes {
            // The oscillator grid sets the fragment on the source's ring, so the chase runs; the other pieces do not
            // read the position.
            out.append(HighlightCase(name: "hl-pieces-\(whole.name)",
                                     item: Look.ParityCase(partClass: .oscillator, source: whole.source),
                                     codes: whole.codes, allPieces: true))
        }
        return out
    }

    // MARK: - Twin

    /// The part code of grid cell (`cx`, `cy`): the lattice cell for a mark, the piece for a source.
    static func code(_ highlight: HighlightCase, _ cx: Int, _ cy: Int) -> Int {
        if highlight.allPieces { return (cx + cy) % 3 }
        if Look.program(of: highlight.item.partClass) == .marks { return Look.latticeIndex(cx, cy) }
        return Look.pieceCode(highlight.item.partClass)
    }

    /// The class of grid cell (`cx`, `cy`); side by side they are a ball, its oscillator and its free hand.
    static func partClass(_ highlight: HighlightCase, _ cx: Int, _ cy: Int) -> WeavePartClass {
        guard highlight.allPieces else { return highlight.item.partClass }
        switch (cx + cy) % 3 {
        case 0: return .bodyBall
        case 1: return .oscillator
        default: return .handTurn
        }
    }

    /// The strength of grid cell (`cx`, `cy`) when the case's codes are lit with `strength`.
    static func covered(_ highlight: HighlightCase, _ cx: Int, _ cy: Int, strength: Double) -> Double {
        SelectionHighlight<Int>.covered(strength: strength, low: Double(highlight.codes.lowerBound),
                                        high: Double(highlight.codes.upperBound), code: code(highlight, cx, cy))
    }

    /// The twin's encoded colour of grid cell (`cx`, `cy`) lit with `strength` (0: the plain colour).
    static func twin(_ highlight: HighlightCase, cx: Int, cy: Int, strength: Double, look: WeaveLook,
                     variety: WeaveVariety) -> SIMD3<Double> {
        let drawn: WeavePartClass = partClass(highlight, cx, cy)
        var gain: Double = 1
        if drawn == .oscillator {
            gain = WeaveShading.chaseGain(theta: Look.angle(cx, cy), phase: Look.gridPhase, look: look,
                                          beat: Look.gridBeat)
        }
        let linear: SIMD3<Double> = WeaveShading.colour(
            drawn, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy), look: look, variety: variety,
            source: highlight.item.source, v: 0, gain: gain, highlight: strength)
        return LitShading.encode(LitShading.fitted(linear))
    }

    /// The covered cells of a grid, and those of them whose twin bytes differ from the plain ones.
    static func coverage(_ highlight: HighlightCase, strength: Double, look: WeaveLook,
                         variety: WeaveVariety) -> (covered: Int, raised: Int) {
        var cells: Int = 0
        var raised: Int = 0
        for cy in 0..<Look.grid {
            for cx in 0..<Look.grid {
                let value: Double = covered(highlight, cx, cy, strength: strength)
                guard value > 0 else { continue }
                cells += 1
                let lit: SIMD3<Double> = twin(highlight, cx: cx, cy: cy, strength: value, look: look,
                                              variety: variety)
                let plain: SIMD3<Double> = twin(highlight, cx: cx, cy: cy, strength: 0, look: look, variety: variety)
                var differs: Bool = false
                for c in 0..<3 where ParityGrid.byte(lit[c]) != ParityGrid.byte(plain[c]) { differs = true }
                if differs { raised += 1 }
            }
        }
        return (cells, raised)
    }

    // MARK: - Fragments

    /// The parity fragment of a case: the recorded grid's own fragment, with the source of its variant in place of
    /// the base program when `variant` is true, and the pieces side by side when the case asks for them.
    static func fragment(_ highlight: HighlightCase, variant: Bool) throws -> String {
        let base: Int = Look.program(of: highlight.item.partClass).rawValue
        var text: String = Look.fragment(highlight.item)
        if variant {
            guard let classIndex = WavefrontWeaverShaders.highlightVariant(of: base) else {
                throw WeaveHighlightSetupError(text: "\(highlight.name): class \(base) has no variant")
            }
            let old: (text: String, colour: String?) = Look.openedSource(
                WavefrontWeaverShaders.programSource(classIndex: base).fragment)
            let new: (text: String, colour: String?) = Look.openedSource(
                WavefrontWeaverShaders.programSource(classIndex: classIndex).fragment)
            guard text.hasPrefix(old.text), new.colour != nil, new.colour == old.colour else {
                throw WeaveHighlightSetupError(text: "\(highlight.name): the grid's fragment or output changed")
            }
            text = new.text + String(text.dropFirst(old.text.count))
        }
        guard highlight.allPieces else { return text }
        let anchor: String = "    v_normal = n;\n"
        guard text.components(separatedBy: anchor).count == 2 else {
            throw WeaveHighlightSetupError(text: "\(highlight.name): no single place for the piece code")
        }
        let scale: String = GLSLLiteral.float(Double(WeavePartCodes.scale))
        let codes: String = "    v_uv = vec2(mod(cell.x + cell.y, 3.0) / \(scale), 0.0);\n"
        return text.replacingOccurrences(of: anchor, with: codes + anchor)
    }

    /// The parity scenes of `items` by their index: the fragments are built first, so a failure throws.
    static func scenes(_ items: [GridItem], look: WeaveLook, variety: WeaveVariety) throws -> [ParityScene] {
        var out: [ParityScene] = []
        for (index, item) in items.enumerated() {
            let text: String = try fragment(item.highlight, variant: item.mode != .base)
            out.append(ParityScene(fragment: text, name: "ww-\(item.highlight.name)-\(index).frag",
                                   setUniforms: { (program: ShaderProgram) -> Void in
                Look.bind(program, item: item.highlight.item, look: look, variety: variety)
                switch item.mode {
                case .base: break
                case .zero: HighlightUniforms.set(program, strength: 0, codes: item.highlight.codes)
                case .absent: HighlightUniforms.set(program, strength: gain, codes: absentCodes)
                case nil: HighlightUniforms.set(program, strength: item.strength, codes: item.highlight.codes)
                }
            }))
        }
        return out
    }

    // MARK: - Frame helpers

    /// A stored cell [x, y, z] as a lattice point.
    static func point(_ cell: [Int]) throws -> GridPoint {
        guard cell.count == 3 else { throw WeaveHighlightSetupError(text: "a cell has three entries: \(cell)") }
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    /// The triangles a highlight lights in `snapshot`, as one mesh: the pieces of a source by their vertex code, a mark
    /// by the cell of each triangle's centre.
    static func litMesh(_ highlight: WeaveHighlight, snapshot: WavefrontSceneSnapshot,
                        level: WavefrontWeaverLevel) throws -> (slot: Int, mesh: Mesh) {
        var kind: WavefrontPartKind = .marks
        var index: Int = 0
        var codes: ClosedRange<Int> = sourceCodes
        var cell: GridPoint?
        switch highlight.selection {
        case .source(let source):
            kind = .source
            index = source
            if highlight.piece == .ball { codes = ballCodes }
            if highlight.piece == .dial { codes = dialCodes }
        case .mark(.target(let i)): cell = try point(level.targetCells[i])
        case .mark(.forbidden(let i)): cell = try point(level.forbiddenCells[i])
        }
        let slot: Int = try XCTUnwrap(snapshot.parts.firstIndex(where: { $0.kind == kind && $0.index == index }),
                                      "\(highlight): its part")
        let drawn: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(snapshot.parts[slot],
                                                                                snapshot: snapshot, level: level)
        XCTAssertNil(drawn.reason, "\(highlight): the part is coded")
        var mesh: Mesh = drawn.mesh
        var kept: [UInt32] = []
        for t in 0..<mesh.triangleCount {
            let a: Int = Int(mesh.indices[t * 3])
            let b: Int = Int(mesh.indices[t * 3 + 1])
            let c: Int = Int(mesh.indices[t * 3 + 2])
            let isLit: Bool
            if let cell {
                let centre: Vec3 = (mesh.positions[a] + mesh.positions[b] + mesh.positions[c]) / 3
                isLit = WeaveShading.cell(at: centre, size: level.latticeSize) == cell
            } else {
                isLit = codes.contains(VertexCode.code(uvx: mesh.uvs[a].x, scale: WeavePartCodes.scale))
            }
            if isLit { kept.append(contentsOf: mesh.indices[(t * 3)..<(t * 3 + 3)]) }
        }
        XCTAssertFalse(kept.isEmpty, "\(highlight): it has triangles")
        mesh.indices = kept
        return (slot, mesh)
    }

    /// The highlights of the frame test on `level`: every source whole, both pieces of a source with two controls, the
    /// first and the last target and the first forbidden cell.
    static func highlights(_ level: WavefrontWeaverLevel) -> [WeaveHighlight] {
        var out: [WeaveHighlight] = []
        for source in 0..<level.sourceCells.count {
            out.append(WeaveHighlight(.source(source)))
            if level.movableSources.contains(source) && level.tunableSources.contains(source) {
                out.append(WeaveHighlight(.source(source), piece: .ball))
                out.append(WeaveHighlight(.source(source), piece: .dial))
            }
        }
        out.append(WeaveHighlight(.mark(.target(0))))
        let last: Int = level.targetCells.count - 1
        if last > 0 { out.append(WeaveHighlight(.mark(.target(last)))) }
        if !level.forbiddenCells.isEmpty { out.append(WeaveHighlight(.mark(.forbidden(0)))) }
        return out
    }

    /// The pixels in which two frames of one size differ.
    static func changes(_ a: StillImage, _ b: StillImage) throws -> [Int] {
        guard a.width == b.width, a.height == b.height, a.rgba.count == b.rgba.count else {
            throw WeaveHighlightSetupError(text: "two frames of one size")
        }
        var out: [Int] = []
        for p in 0..<(a.width * a.height) where !Lit.same(a, b, p) { out.append(p) }
        return out
    }

    /// Checks that `drawing` drew lit and that `host` reported no error, then destroys the host.
    static func finish(_ host: RenderHost, _ drawing: WavefrontWeaverLitDrawing, _ label: String) {
        XCTAssertNil(drawing.fallbackReason, "\(label): \(drawing.fallbackReason ?? "")")
        XCTAssertNil(drawing.sceneReason, "\(label): \(drawing.sceneReason ?? "")")
        XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
        Lit.finish(host, label)
    }

    // MARK: - T-R03G1806-035

    func testHighlightMatchesTheTwin() throws {
        let look: WeaveLook = try Look.look()
        let variety: WeaveVariety = try Look.variety()
        let list: [HighlightCase] = Self.cases()
        XCTAssertEqual(list.count, 13, "five marks, five pieces, three whole sources")
        XCTAssertEqual(Self.gain, 0.5, "the default gain")
        var items: [GridItem] = []
        var lit: Set<Int> = []
        for strength in [Self.gain, Self.fullGain] {
            for highlight in list {
                let label: String = "\(highlight.name) at \(strength)"
                let cells: (covered: Int, raised: Int) = Self.coverage(highlight, strength: strength, look: look,
                                                                       variety: variety)
                print("PROBE highlight-raised \(label) \(cells.raised) of \(cells.covered)")
                XCTAssertGreaterThan(cells.raised, 0, "\(label): the highlight changes the twin")
                if highlight.codes == Self.coveredCells || highlight.name == "hl-pieces-ball" {
                    XCTAssertLessThan(cells.covered, Look.grid * Look.grid, "\(label): some cells stay plain")
                }
                items.append(GridItem(highlight: highlight, strength: strength))
            }
        }
        for highlight in list where !highlight.allPieces { lit.insert(highlight.item.partClass.rawValue) }
        for partClass in WeavePartClass.allCases {
            let role: SIMD3<Double> = WeaveShading.highlightRole(partClass, look: look, source: 0)
            XCTAssertEqual(lit.contains(partClass.rawValue), role != .zero, "\(partClass): a grid for every role")
        }

        let scenes: [ParityScene] = try Self.scenes(items, look: look, variety: variety)
        var grids: Int = 0
        let leaked: Int = try ParityRun.draw(Array(items.indices), side: Look.grid, scene: { (index: Int) in
            scenes[index]
        }, inspect: { (index: Int, frame: ParityFrame) -> Void in
            let item: GridItem = items[index]
            let name: String = "\(item.highlight.name) at \(item.strength)"
            let expected: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Look.grid) {
                (cx: Int, cy: Int) -> SIMD3<Double> in
                Self.twin(item.highlight, cx: cx, cy: cy,
                          strength: Self.covered(item.highlight, cx, cy, strength: item.strength), look: look,
                          variety: variety)
            }
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: Look.grid, expected: expected,
                tolerance: Look.toleranceBytes, name: name, probe: "highlight-parity \(name)", issues: frame.issues)
            for problem in result.problems { XCTFail(problem) }
            if result.worst != nil { grids += 1 }
        })
        XCTAssertEqual(leaked, 0, "highlight grids: \(leaked) leaked GPU objects")
        XCTAssertEqual(grids, items.count, "every grid is compared at both gains")
    }

    func testZeroStrengthAndUncoveredCodesEqualTheBaseProgram() throws {
        let look: WeaveLook = try Look.look()
        let variety: WeaveVariety = try Look.variety()
        let list: [HighlightCase] = Self.cases()
        var items: [GridItem] = []
        for highlight in list {
            for mode in Mode.allCases { items.append(GridItem(highlight: highlight, mode: mode)) }
        }
        let scenes: [ParityScene] = try Self.scenes(items, look: look, variety: variety)
        var frames: [String: [Mode: [UInt8]]] = [:]
        let leaked: Int = try ParityRun.draw(Array(items.indices), side: Look.grid, scene: { (index: Int) in
            scenes[index]
        }, inspect: { (index: Int, frame: ParityFrame) -> Void in
            let item: GridItem = items[index]
            guard let mode = item.mode else { return }
            let name: String = "\(item.highlight.name) \(mode)"
            if !frame.issues.isEmpty { XCTFail(ParityGrid.issuesProblem(name: name, issues: frame.issues)) }
            // The frame is drawn at the display scale, so its size is read, not assumed.
            XCTAssertTrue(ParityGrid.covers(pixels: frame.pixels, width: frame.width, height: frame.height,
                                            grid: Look.grid), "\(name): the frame holds the grid")
            frames[item.highlight.name, default: [:]][mode] = frame.pixels
        })
        XCTAssertEqual(leaked, 0, "highlight off: \(leaked) leaked GPU objects")
        for highlight in list {
            let drawn: [Mode: [UInt8]] = frames[highlight.name] ?? [:]
            guard let base = drawn[.base], let zero = drawn[.zero], let absent = drawn[.absent] else {
                XCTFail("\(highlight.name): \(drawn.count) of \(Mode.allCases.count) frames drawn")
                continue
            }
            print("PROBE highlight-off \(highlight.name) equal=\(zero == base && absent == base)")
            XCTAssertTrue(zero == base, "\(highlight.name): strength 0 equals the base program")
            XCTAssertTrue(absent == base, "\(highlight.name): an uncovered code equals the base program")
        }
    }

    func testNothingOutsideThePartChanges() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        let look: WeaveLook = try Lit.look(0)
        let size: Int = Lit.measureSize
        var pieces: Int = 0
        var forbidden: Int = 0
        for id in Self.frameLevels {
            let entry: WeaveCurriculumEntry = try Lit.entry(id, in: curriculum)
            let drawing: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.level.startState, look: look)
            let snapshot: WavefrontSceneSnapshot = try XCTUnwrap(drawing.litContent, "\(id): the drawn snapshot")
            let matrix: Mat4 = Lit.viewProjection(snapshot)
            let map: WeaveSceneMap = WeaveSceneMap(snapshot, level: entry.level, states: Lit.states(entry, snapshot),
                                                   viewProjection: matrix, size: size)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try Safety.still(host, size: size)
            XCTAssertGreaterThan(StillProbe.litPixels(plain), 0, "\(id): the plain frame shows the scene")
            for highlight in Self.highlights(entry.level) {
                let label: String = "\(id) \(highlight.selection) \(highlight.piece)"
                if highlight.piece != .all { pieces += 1 }
                if case .mark(.forbidden) = highlight.selection { forbidden += 1 }
                let part: (slot: Int, mesh: Mesh) = try Self.litMesh(highlight, snapshot: snapshot,
                                                                     level: entry.level)
                let own: ProjectedCoverage = ProjectedCoverage.mask([part.mesh], viewProjection: matrix, size: size)
                let near: [Bool] = own.dilated(radius: 1).cells
                drawing.setHighlight(highlight, gain: Self.gain)
                let lit: StillImage = try Safety.still(host, size: size)
                let changed: [Int] = try Self.changes(lit, plain)
                var outside: Int = 0
                var inside: Set<Int> = []
                for p in changed {
                    if near[p] { inside.insert(p) } else { outside += 1 }
                }
                // Where the part is the nearest opaque surface its light must show, through any shell before it. The
                // map holds whole parts: a piece may hide a fifth of the other piece, hence more than half, not all.
                var visible: Int = 0
                var shown: Int = 0
                for p in 0..<own.cells.count where own.cells[p] && map.slots[p] == part.slot {
                    visible += 1
                    if inside.contains(p) { shown += 1 }
                }
                print("PROBE highlight-frame \(label) changed=\(changed.count) outside=\(outside) "
                      + "shown=\(shown) of \(visible)")
                XCTAssertEqual(outside, 0, "\(label): \(outside) pixels outside the part change")
                XCTAssertGreaterThan(visible, 0, "\(label): the part is in sight")
                XCTAssertGreaterThan(shown * 2, visible, "\(label): the part is lit, \(shown) of \(visible)")
            }
            drawing.setHighlight(nil, gain: Self.gain)
            let cleared: StillImage = try Safety.still(host, size: size)
            XCTAssertTrue(cleared == plain, "\(id): clearing draws the plain frame again")
            XCTAssertNil(drawing.codeReason, "\(id): \(drawing.codeReason ?? "")")
            Self.finish(host, drawing, "\(id) highlight frames")
        }
        XCTAssertGreaterThan(pieces, 0, "a source with two controls was lit piece by piece")
        XCTAssertGreaterThan(forbidden, 0, "a forbidden cell was lit")
    }

    func testVariantUniformVectors() throws {
        let scene: WeaveVariantCountScene = WeaveVariantCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Look.grid, height: Look.grid, time: 0)
        XCTAssertTrue(scene.failures.isEmpty, "variant builds: \(scene.failures)")
        let wanted: [String] = [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh]
        for (slot, classIndex) in Self.variantClasses.enumerated() {
            guard let count = scene.vectors[classIndex] else {
                XCTFail("class \(classIndex) was not built")
                continue
            }
            let names: [String] = scene.names[classIndex] ?? []
            print("PROBE uniform-vectors \(classIndex) \(count)")
            print("PROBE uniform-vectors-model \(classIndex) \(Self.predictedVectors[slot])")
            XCTAssertLessThanOrEqual(count, Look.uniformBudget, "class \(classIndex): \(count) vectors in \(names)")
            for name in wanted { XCTAssertTrue(names.contains(name), "class \(classIndex): \(name) is active") }
        }
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "variant count: leaked GPU objects")
    }

    func testBaseSourcesHoldNoHighlight() {
        typealias Shaders = WavefrontWeaverShaders
        XCTAssertEqual(WeaveProgram.allCases.count, 6, "six programs, classes 0 … 5")
        // The variant of every class, by hand from the contract: marks 1 → 6, source 2 → 7.
        let variants: [Int: Int] = [1: 6, 2: 7]
        for classIndex in -1...8 {
            XCTAssertEqual(Shaders.highlightVariant(of: classIndex), variants[classIndex], "class \(classIndex)")
        }
        XCTAssertEqual([Shaders.marksHighlightProgram, Shaders.sourceHighlightProgram], Self.variantClasses)
        XCTAssertEqual(Shaders.drawOrder, Self.wantedOrder, "each variant right after its base class")
        var without: [Int] = []
        for classIndex in Shaders.drawOrder where !Self.variantClasses.contains(classIndex) {
            without.append(classIndex)
        }
        XCTAssertEqual(without, WeaveProgram.drawOrder, "without a variant the order of R03-G18-05")

        for program in WeaveProgram.allCases {
            let source: LitProgramSource = Shaders.programSource(classIndex: program.rawValue)
            XCTAssertFalse(source.fragment.contains("#error"), "\(program) is known")
            for text in [source.vertex, source.fragment] {
                XCTAssertFalse(text.contains(Self.highlightDefine), "\(program): no \(Self.highlightDefine)")
                XCTAssertFalse(text.contains(Self.highlightUniform), "\(program): no \(Self.highlightUniform)")
            }
        }
        for classIndex in Self.variantClasses {
            let text: String = Shaders.programSource(classIndex: classIndex).fragment
            XCTAssertFalse(text.contains("#error"), "class \(classIndex) is known")
            XCTAssertTrue(text.contains("#define \(Self.highlightDefine)"), "class \(classIndex): the define")
            XCTAssertTrue(text.contains(Self.highlightUniform), "class \(classIndex): the uniforms")
        }
        XCTAssertTrue(Shaders.programSource(classIndex: 8).fragment.contains("#error"), "class 8 has no program")
    }

    func testUnknownAndUncodedSelectionsDrawNothing() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry(Self.uncodedLevel)
        let level: WavefrontWeaverLevel = entry.level
        let sources: Int = level.sourceCells.count
        let targets: Int = level.targetCells.count
        let cells: Int = level.forbiddenCells.count
        XCTAssertGreaterThan(sources, 1, "a sound source stands beside the uncoded one")
        let drawing: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: level.startState, look: try Lit.look(0))
        let base: WavefrontSceneSnapshot = try XCTUnwrap(drawing.litContent, "the drawn snapshot")
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Safety.still(host, size: Lit.size)
        XCTAssertGreaterThan(StillProbe.litPixels(plain), 0, "the plain frame shows the scene")

        let unknown: [WeaveHighlight] = [
            WeaveHighlight(.source(-1)), WeaveHighlight(.source(sources)), WeaveHighlight(.source(99), piece: .ball),
            WeaveHighlight(.mark(.target(-1))), WeaveHighlight(.mark(.target(targets))),
            WeaveHighlight(.mark(.forbidden(-1))), WeaveHighlight(.mark(.forbidden(cells))),
        ]
        for highlight in unknown {
            drawing.setHighlight(highlight, gain: Self.fullGain)
            let frame: StillImage = try Safety.still(host, size: Lit.size)
            XCTAssertTrue(frame == plain, "\(highlight): the level does not have it")
        }
        let known: [WeaveHighlight] = [WeaveHighlight(.source(0)), WeaveHighlight(.mark(.target(0)))]
        for highlight in known {
            for gain in [0, -1, Double.nan, Double.infinity] {
                drawing.setHighlight(highlight, gain: gain)
                let frame: StillImage = try Safety.still(host, size: Lit.size)
                XCTAssertTrue(frame == plain, "\(highlight): gain \(gain) lights nothing")
            }
            drawing.setHighlight(highlight, gain: Self.gain)
            let lit: StillImage = try Safety.still(host, size: Lit.size)
            XCTAssertFalse(lit == plain, "\(highlight): the level has it")
        }

        // Source 0 loses its last vertex, so its part codes fail and it is drawn uncoded.
        var parts: [WavefrontScenePart] = base.parts
        let slot: Int = try XCTUnwrap(parts.firstIndex(where: { $0.kind == .source && $0.index == 0 }), "source 0")
        let whole: WavefrontScenePart = parts[slot]
        parts[slot] = WavefrontScenePart(kind: whole.kind, index: whole.index, role: whole.role,
                                         mesh: Safety.withoutLastVertex(whole.mesh), records: whole.records)
        // It is lit while the snapshot changes: the highlight must go with the codes.
        drawing.setHighlight(WeaveHighlight(.source(0)), gain: Self.fullGain)
        drawing.useSnapshotForTesting(Safety.snapshot(base, parts: parts, lost: 1))
        let reason: String = drawing.codeReason ?? "nil"
        XCTAssertTrue(reason.contains("source 0"), "the uncoded source is recorded: \(reason)")
        let stale: StillImage = try Safety.still(host, size: Lit.size)
        drawing.setHighlight(nil, gain: Self.fullGain)
        let uncoded: StillImage = try Safety.still(host, size: Lit.size)
        XCTAssertGreaterThan(StillProbe.litPixels(uncoded), 0, "the uncoded frame shows the scene")
        XCTAssertTrue(stale == uncoded, "a source that loses its codes loses its highlight")
        for piece in [WeavePiece.all, WeavePiece.ball, WeavePiece.dial] {
            drawing.setHighlight(WeaveHighlight(.source(0), piece: piece), gain: Self.fullGain)
            let frame: StillImage = try Safety.still(host, size: Lit.size)
            XCTAssertTrue(frame == uncoded, "\(piece) of the uncoded source is not lit")
        }
        drawing.setHighlight(WeaveHighlight(.source(1)), gain: Self.gain)
        let sound: StillImage = try Safety.still(host, size: Lit.size)
        XCTAssertFalse(sound == uncoded, "the coded source beside it is lit")
        Self.finish(host, drawing, "refused selections")
    }

    func testFallbackDrawsNoHighlight() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-061")
        let state: WeaveState = entry.level.startState
        let snapshot: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(entry.level, state: state,
                                                                                        tier: 0)
        let flatHost: RenderHost = try RenderHost(scene: WavefrontWeaverGeometryDrawing(snapshot: snapshot))
        let flat: StillImage = try Safety.still(flatHost, size: Lit.size)
        XCTAssertGreaterThan(StillProbe.litPixels(flat), 0, "the flat frame shows the scene")
        Lit.finish(flatHost, "flat")

        let highlights: [WeaveHighlight] = [WeaveHighlight(.source(0)), WeaveHighlight(.mark(.target(0)))]
        for name in ["setup", "first-build", "variant-build"] {
            for highlight in highlights {
                let label: String = "\(name) \(highlight.selection)"
                let drawing: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: state, look: try Lit.look(0))
                if name == "setup" { drawing.failSetupForTesting = true }
                if name == "first-build" { drawing.failAfterBuildsForTesting = 2 }
                let host: RenderHost = try RenderHost(scene: drawing)
                if name == "variant-build" {
                    let lit: StillImage = try Safety.still(host, size: Lit.size)
                    XCTAssertNil(drawing.fallbackReason, "\(label): lit at first")
                    XCTAssertFalse(lit == flat, "\(label): the lit frame is not the flat one")
                    // The next build is the lit part in its variant class.
                    drawing.failAfterBuildsForTesting = drawing.partBuilds
                }
                drawing.setHighlight(highlight, gain: Self.fullGain)
                let first: StillImage = try Safety.still(host, size: Lit.size)
                XCTAssertNotNil(drawing.fallbackReason, "\(label): the lit path failed")
                XCTAssertTrue(first == flat, "\(label): the flat frame, without a highlight")
                drawing.setHighlight(nil, gain: Self.fullGain)
                let cleared: StillImage = try Safety.still(host, size: Lit.size)
                XCTAssertTrue(cleared == flat, "\(label): clearing changes nothing")
                drawing.setHighlight(highlight, gain: Self.gain)
                let again: StillImage = try Safety.still(host, size: Lit.size)
                XCTAssertTrue(again == flat, "\(label): lighting it again changes nothing")
                XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
                Lit.finish(host, "fallback \(label)")
            }
        }
    }
}
#endif
