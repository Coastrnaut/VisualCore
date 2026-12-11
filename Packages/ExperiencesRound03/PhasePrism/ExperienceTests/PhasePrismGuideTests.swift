// PhasePrismGuideTests — feature R03-G08-07 T-R03G0807-021 (agent G) (SC-R03G0807-005, SC-R03G0807-006,
// SC-R03G0807-007, SC-R03G0807-008; US2, US4, US5; research D4, D8, D9, D10; plan amendments A1 … A6, A3: the clue
// parity lives here, not in the sealed `PhasePrismLookParityTests`; contracts/guide.md §PhasePrismExperience (iOS)).
// Simulator tests of the Phase Prism guide views, the colour-independent clues of the lit drawing, the calm visuals
// and the portrait first view, modelled on Bessel Fountain's R03-G07-07 guide tests (one frame per check):
//   - levelListShowsEveryLevelAndRefusesLocked (US2): `PhasePrismLevelListView` (the shared `LevelListView` over
//     `PrismLevelRules`) of a fresh `PrismProgress` holds 100 cells labelled with the `PrismLevelList` entries'
//     labels ("Level 23, band 2, …") and identified "pp.level.001" … "pp.level.100"; pp-001 reports
//     `onOpen("pp-001")`, the locked pp-002 reports `locked(previous: 1)`; after solving pp-001 unaided pp-002 opens.
//     Prints `PROBE guide-view cells=100 locked=99 …`.
//   - guideViewAnnouncesAndReplacesFeedback (US1, US3): `PhasePrismGuideView()` (prefix "pp") announces the
//     instruction and each new sentence once; a newer sentence replaces the older one. Prints `PROBE guide-feedback …`.
//   - fallbackNoteShowsUnderTheUnlitFallback (edge case "Clue on the unlit fallback"): a lit drawing forced to fall
//     back to the flat drawing with clues on gives `PrismComfortMapping.notice(cluesOn: true, fallbackActive: true)` =
//     `fallbackNotice` ("Crystal marks need the full renderer."), shown once in the panel's note ("pp.guide.note");
//     clues off or the lit path give nil and hide it. Prints `PROBE guide-note …`.
//   - clueShadingMatchesTheTwin (SC-005; research D4, D9): the production clue fragments (`cagesClueProgram` 11,
//     `sourcesClueProgram` 12, `ringsClueProgram` 13, `lightsClueProgram` 14) drawn full-screen by a test vertex stage
//     whose varyings are linear in the screen position, bound as the lit drawing binds them per draw (look, states,
//     beat 0, grid, celebration factor 1, the part's flags, packet colour and intensities, and the clue uniforms of
//     `PhasePrismLitDrawing.clueKind(for:)`), on pp-021 at a setting that lights its trap (the first setting of the
//     witness path, then of its one-turn neighbours, that lights one): one grid per distinct (program, part class,
//     clue kind) of its cages, sources, rings and lights, plus the unmarked codes (cage and ring code 0, a source's
//     collar, an uncoded light vertex). Every pixel is within 2/255 of `PrismShading.color(class: …, clueCoverage:
//     PrismShading.clueCoverage(kind:position:normal:))`; pixels within 1 % of a clue-cell edge (where `fract` wraps)
//     are skipped and counted. Prints `PROBE guide-clue-parity <case> max=<n> …`.
//   - cluesOffLeaveTheFrameUnchanged (FR-008; research D9): pp-021 lit at that setting with `setClues(false)` equals
//     the frame of a drawing that never had `setClues` byte for byte; clues on change it and publish the cages, the
//     sources, the rings and the lights in classes 11, 12, 13, 14 (the frame and the chambers unchanged); off again
//     restores the frame and the base classes. Prints `PROBE guide-clues-off …`.
//   - reduceMotionHoldsTheFrame (SC-006): under `setReduceMotion(true)` the frames of pp-081 with clues on at beats 0
//     and 30 (0.5 s at 60 Hz) are byte-equal; without it they differ (the shimmer). Prints `PROBE guide-motion …`.
//   - reducedGraphIsTheSharedOne (FR-010): `PhasePrismLitDrawing.graph(look:reduceFlashing: true)` equals the look's
//     `GlowSetting.graph(reduceFlashing: true)` at every tier with glow (pass-through without) and holds the
//     flash-limit pass. Prints `PROBE guide-graph …`.
//   - progressDigestMatchesTheHost (SC-007): the 6 fixture progresses of `CoreTests/Fixtures/progress-fixtures.json`
//     (a CoreTests resource, so rebuilt here by the shared operations in the Fountain form; three canonical texts
//     are compared literally), their canonical encodings' SHA-256 and the combined digest (SHA-256 of the 6 hex
//     digests joined by "\n", the host test's form) printed as `PROBE progress-digest <hex>`; the lead compares it
//     with the host run.
//   - guideStills (SC-005, SC-006, SC-008; research D10): the clue frames of pp-021 (at its trap setting), pp-061 and
//     pp-082 (at their starts) (glowing scene, tier 0, beat 0, 256 × 256 px, clues on; their greyscale differs from
//     the clues-off frame), the Reduce Flashing celebration end frame of pp-001 at its target
//     (`setCelebration(factor:)` with the reduced curve's end, 1.25) and the first view of pp-082 at 390 × 844 (start
//     setting, the camera of `PhasePrismInteraction(…, aspect: 390 / 844)`, every ring and source vertex inside the
//     view). The seven marks are pairwise distinct.
// Every still prints `PROBE guide-still <name> sha256=<hex>` of its PNG bytes; only when `VC_WRITE_STILLS` names a
// folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`) is it written there as <name>.png (pp-021-clues,
// pp-061-clues, pp-082-clues, pp-001-celebration-reduced, pp-082-portrait; the lead copies them to
// docs/apps/phase-prism/stills-guide/<runtime>/). Every host is destroyed with no leaked GPU object. No wall-clock
// assertion. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PhasePrismCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreSimulation
import VisualCoreUI
@testable import PhasePrismExperience
@testable import PhasePrismScene

/// Records what the Prism guide views report through their closures (test only).
@MainActor final class PrismGuideLog {
    var opened: [String] = []
    var refusalTexts: [String] = []
    var lockedPrevious: [Int] = []
    var otherRefusals: Int = 0
    var announcements: [String] = []
}

/// One clue parity grid (test only): the clue program class drawn, the part class and clue kind the twin shades (kind
/// nil: no mark), the kind whose clue uniforms the draw writes (the lit drawing's `clueKind(for:)` of the part), the
/// packet, the bead's intensity and layer, the code's uv.x and the clue cell the twin's cell edges are found on.
struct PrismClueGrid: Sendable {
    let name: String
    let program: Int
    let partClass: PrismPartClass
    let kind: PrismClueKind?
    let uniformKind: PrismClueKind?
    let packet: Int
    let intensity: Double
    let layer: Int
    let uvx: Double
    let cell: Double
}

/// A production clue fragment drawn full-screen with varyings linear in the screen position (test only): s = NDC xy,
/// `v_world` = (s · span + offset.xy, offset.z), `v_normal` = (0.6 s, 1), `v_toViewer` = (0.25 sx, −0.2 sy, 1),
/// `v_uv` = (uvx, 0). Binds what the lit drawing binds per draw: the look and states, beat 0, the level's grid, the
/// celebration factor 1, the clue uniforms of the grid's `uniformKind`, and the base class's flags, packet colour and
/// intensities.
@MainActor final class PhasePrismClueGridScene: RenderScene {
    let look: PrismLook
    let states: PrismStateUniforms
    let palette: PrismPalette
    let layers: Int
    let lanes: Int
    let grid: PrismClueGrid
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: PrismLook, states: PrismStateUniforms, palette: PrismPalette, layers: Int, lanes: Int,
         grid: PrismClueGrid, span: Double, offset: SIMD3<Double>) {
        self.look = look
        self.states = states
        self.palette = palette
        self.layers = layers
        self.lanes = lanes
        self.grid = grid
        self.span = span
        self.offset = offset
    }

    /// The vertex stage: one full-screen triangle whose varyings are linear in s.
    var vertex: String {
        let f: (Double) -> String = GLSLLiteral.float
        return """
        precision highp float;
        out vec3 v_normal;
        out vec3 v_toViewer;
        out vec2 v_uv;
        out vec3 v_world;
        void main() {
            vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
            vec2 s = p * 2.0 - 1.0;
            v_world = vec3(s * \(f(span)) + vec2(\(f(offset.x)), \(f(offset.y))), \(f(offset.z)));
            v_normal = vec3(0.6 * s.x, 0.6 * s.y, 1.0);
            v_toViewer = vec3(0.25 * s.x, -0.2 * s.y, 1.0);
            v_uv = vec2(\(f(grid.uvx)), 0.0);
            gl_Position = vec4(s, 0.0, 1.0);
        }
        """
    }

    func setup(_ context: RenderContext) throws {
        let fragment: String = PhasePrismShaders.fragment(program: grid.program)
        do {
            program = try context.resources.program(vertex: vertex, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "pp-clue-grid.vert",
                                                    fragmentName: "pp-clue-grid-\(grid.name).frag")
            errorMessage = nil
        } catch {
            errorMessage = "clue grid \(grid.name): \(error)"
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let program else {
            vcglClearColor(0, 0, 0, 1)
            vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
            return
        }
        program.use()
        PhasePrismShaders.setLookUniforms(program, look: look, states: states, palette: palette)
        PhasePrismShaders.setBeat(program, beat: 0, look: look)
        PhasePrismShaders.setGrid(program, layers: layers, lanes: lanes)
        PhasePrismShaders.setCelebration(program, look: look, factor: 1)
        PhasePrismShaders.setClue(program, kind: grid.uniformKind)
        switch PhasePrismShaders.baseProgram(of: grid.program) {
        case PhasePrismShaders.cagesProgram:
            PhasePrismShaders.setCages(program, flags: states.cages)
        case PhasePrismShaders.sourcesProgram:
            PhasePrismShaders.setPacket(program, look: look, packet: grid.packet)
        case PhasePrismShaders.ringsProgram:
            PhasePrismShaders.setRings(program, flags: states.rings)
        case PhasePrismShaders.lightsProgram:
            PhasePrismShaders.setPacket(program, look: look, packet: grid.packet)
            let packet: Int = grid.packet
            let values: [Float] = states.intensities.indices.contains(packet) ? states.intensities[packet] : []
            PhasePrismShaders.setIntensities(program, values: values)
        default:
            break
        }
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct PhasePrismGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level of the parity and clues-off checks, drawn at a setting that lights its trap (research D10).
    static let trapID: String = "pp-021"
    /// The levels drawn as clue stills at their start settings (research D10); pp-021 comes first at its trap setting.
    static let startStillIDs: [String] = ["pp-061", "pp-082"]
    /// The level of the Reduce Motion pair (the largest lit still level, as the lit still tests use).
    static let motionID: String = "pp-081"
    /// The level drawn as the celebration still, at its target.
    static let celebrationID: String = "pp-001"
    /// The level drawn as the portrait first-view still (research D10).
    static let portraitID: String = "pp-082"
    /// The reduced celebration's end factor (1 + 0.25 · min(t / 1, 1) at t = 1).
    static let celebrationEnd: Double = 1.25
    /// The second beat of the Reduce Motion pair: 0.5 s at 60 frames per second.
    static let halfSecondBeats: Int = 30
    /// The portrait view of the first-view still, pixels (the 390 × 844 point phone at scale 1).
    static let portraitWidth: Int = 390
    static let portraitHeight: Int = 844
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// A pixel whose clue-cell coordinate |p| exceeds this lies on a cell edge and is skipped.
    static let wrapMargin: Double = 0.99
    /// The parity grid spans this many clue cells per half width.
    static let cellsPerHalf: Double = 2.5
    /// The list view's frame, points (tall, so every cell is laid out).
    static let listFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 3000)
    /// The seven clue kinds of a level with three packets (clarification 1).
    static let allKinds: [PrismClueKind] = [.packet(0), .packet(1), .packet(2), .ringFull, .ringDim, .cageDark,
                                            .cageLit]

    // MARK: - Helpers

    /// The folder stills are written to, nil when none is named.
    static var stillsFolder: String? {
        let environment: [String: String] = ProcessInfo.processInfo.environment
        if let folder = environment["VC_WRITE_STILLS"], !folder.isEmpty { return folder }
        if let folder = environment["TEST_RUNNER_VC_WRITE_STILLS"], !folder.isEmpty { return folder }
        return nil
    }

    /// `root` and every view below it, breadth first.
    static func allViews(_ root: UIView) -> [UIView] {
        var out: [UIView] = [root]
        var i: Int = 0
        while i < out.count {
            out.append(contentsOf: out[i].subviews)
            i += 1
        }
        return out
    }

    /// Every control below `root` whose accessibility label starts with "Level ".
    static func levelCells(_ root: UIView) -> [UIControl] {
        var out: [UIControl] = []
        for view in allViews(root) {
            guard let control = view as? UIControl else { continue }
            if (control.accessibilityLabel ?? "").hasPrefix("Level ") { out.append(control) }
        }
        return out
    }

    /// The texts of every visible label below `root`.
    static func shownTexts(_ root: UIView) -> [String] {
        var out: [String] = []
        for view in allViews(root) {
            guard let label = view as? UILabel, !label.isHidden, let text = label.text, !text.isEmpty else { continue }
            out.append(text)
        }
        return out
    }

    /// `image` in greyscale: each pixel's encoded Rec. 709 luma, rounded, in all three channels; alpha kept.
    static func greyscale(_ image: StillImage) -> StillImage {
        var rgba: [UInt8] = image.rgba
        for p in 0..<(image.width * image.height) {
            let o: Int = p * 4
            let y: Double = 0.2126 * Double(rgba[o]) + 0.7152 * Double(rgba[o + 1]) + 0.0722 * Double(rgba[o + 2])
            let byte: UInt8 = UInt8(min(max(y.rounded(), 0), 255))
            rgba[o] = byte
            rgba[o + 1] = byte
            rgba[o + 2] = byte
        }
        return StillImage(width: image.width, height: image.height, topDownRGBA: rgba) ?? image
    }

    /// The PNG of `image`, its probe line and, only when `folder` is set, the file <name>.png there.
    @discardableResult
    static func publish(_ image: StillImage, name: String, folder: String?) throws -> String {
        let png: Data = try StillImageEncoder.pngData(image)
        let digest: String = StableHash.sha256Hex([UInt8](png))
        print("PROBE guide-still \(name) sha256=\(digest)")
        guard let folder, !folder.isEmpty else { return digest }
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent("\(name).png"))
        return digest
    }

    /// A comfort with clues `clues`, shell Reduce Flashing and Reduce Motion off, the system flags standard.
    static func comfort(clues: Bool) -> GuideComfort {
        GuideComfort(settings: GuideSettings(tutorial: true, clues: clues ? .on : .off),
                     shellReduceFlashing: .off, shellReduceMotion: .off, system: GuideSystemFlags.standard)
    }

    /// The id "pp-NNN" of level `number`.
    static func id(_ number: Int) -> String {
        PrismProgress.id(of: number)
    }

    /// `progress` with level `id` opened (which sets `last`) and solved, `unaided` as given; the progress unchanged
    /// (and an issue) when the level is locked.
    static func openAndSolve(_ progress: PrismProgress, _ id: String, unaided: Bool) -> PrismProgress {
        switch progress.open(id) {
        case .success(let opened):
            return opened.recordSolve(id, unaided: unaided)
        case .failure(let refusal):
            Issue.record("open(\(id)) refused: \(refusal)")
            return progress
        }
    }

    /// `v` scaled to unit length (`v` unchanged when its length is 0).
    static func normalised(_ v: SIMD3<Double>) -> SIMD3<Double> {
        let length: Double = (v * v).sum().squareRoot()
        return length > 0 ? v / length : v
    }

    /// The uv.x that decodes to `code` at `scale` (`VertexCode.value(code:scale:)`, exact in Float).
    static func uvx(code: Int, scale: Int) -> Double {
        VertexCode.value(code: code, scale: scale)
    }

    /// The clue kind the lit drawing writes into the clue uniforms of part (`kind`, `index`).
    static func drawnKind(_ kind: PrismPartKind, _ index: Int) -> PrismClueKind? {
        PhasePrismLitDrawing.clueKind(for: PrismLitKey(kind: kind, index: index))
    }

    /// The first setting of `entry`'s witness path (start, then after each witness turn) that lights a trap, else the
    /// first one-turn neighbour of a path setting (in the puzzle's move order) that does; nil when none does.
    static func trapSetting(_ entry: PrismCurriculumEntry) -> PrismSetting? {
        let level: PhasePrismLevel = entry.level
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        var path: [PrismSetting] = [level.startSetting]
        var current: PrismSetting = level.startSetting
        for move in entry.moves {
            guard let next = puzzle.apply(move, to: current) else { break }
            path.append(next)
            current = next
        }
        for setting in path where PhasePrismLitStillTests.lightsATrap(level, setting: setting) {
            return setting
        }
        for setting in path {
            for move in puzzle.moves(in: setting) {
                guard let next = puzzle.apply(move, to: setting) else { continue }
                if PhasePrismLitStillTests.lightsATrap(level, setting: next) { return next }
            }
        }
        return nil
    }

    /// pp-021, its trap setting and that setting's compiled snapshot (tier 0) with a lit cage record; throws (with an
    /// issue) when no setting lights a trap.
    static func trapCase(_ curriculum: PrismCurriculum) throws
        -> (entry: PrismCurriculumEntry, setting: PrismSetting, snapshot: PrismSceneSnapshot) {
        let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(trapID, in: curriculum)
        guard let setting = trapSetting(entry) else {
            Issue.record("\(trapID): no witness or neighbour setting lights a trap")
            throw MissingPrismLevel(id: trapID)
        }
        let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(entry.level, setting: setting, tier: 0)
        #expect(PrismClueSet.cageKinds(snapshot: snapshot).contains(.cageLit),
                "\(trapID) at \(setting.canonicalLine): a cage record is lit")
        return (entry, setting, snapshot)
    }

    /// One grid of the cages, sources, rings or lights clue program (`base` the part's base class).
    static func grid(_ name: String, base: Int, partClass: PrismPartClass, kind: PrismClueKind?,
                     uniformKind: PrismClueKind?, packet: Int = 0, intensity: Double = 0, layer: Int = 0,
                     code: Int, scale: Int, cell: Double) -> PrismClueGrid {
        PrismClueGrid(name: name, program: PhasePrismShaders.clueVariant(of: base), partClass: partClass, kind: kind,
                      uniformKind: uniformKind, packet: packet, intensity: intensity, layer: layer,
                      uvx: uvx(code: code, scale: scale), cell: cell)
    }

    /// The clue parity grids of `level` at `states` / `snapshot` (see the file header): one per distinct (program,
    /// part class, clue kind) of the cages (code t + 1), the sources' emitters (code 0), the rings (code r + 1) and the
    /// lights (the brightest facet f of each packet, code f + 1), then the unmarked codes.
    static func clueGrids(level: PhasePrismLevel, states: PrismStateUniforms,
                          snapshot: PrismSceneSnapshot) -> [PrismClueGrid] {
        var grids: [PrismClueGrid] = []
        var seen: Set<String> = []
        let id: String = level.id
        let cages: [PrismClueKind] = PrismClueSet.cageKinds(snapshot: snapshot)
        for (trap, kind) in cages.enumerated() {
            let partClass: PrismPartClass = PrismShading.partClass(kind: .cages, code: trap + 1, states: states)
            #expect((partClass == .cageLit) == (kind == .cageLit), "\(id) cage \(trap): the class agrees with the kind")
            guard seen.insert("cage \(partClass) \(kind)").inserted else { continue }
            grids.append(grid("\(id)-cage\(trap)-\(kind)", base: PhasePrismShaders.cagesProgram, partClass: partClass,
                              kind: kind, uniformKind: drawnKind(.cages, 0), code: trap + 1,
                              scale: PrismPartCodes.cageScale, cell: PrismClueSet.cell(kind)))
        }
        for packet in level.packets.indices {
            let kind: PrismClueKind = .packet(packet)
            grids.append(grid("\(id)-source\(packet)", base: PhasePrismShaders.sourcesProgram, partClass: .source,
                              kind: kind, uniformKind: drawnKind(.source, packet), packet: packet, code: 0,
                              scale: PrismPartCodes.sourceScale, cell: PrismClueSet.cell(kind)))
        }
        let rings: [PrismClueKind] = PrismClueSet.ringKinds(snapshot: snapshot)
        for (ring, kind) in rings.enumerated() {
            let partClass: PrismPartClass = PrismShading.partClass(kind: .rings, code: ring + 1, states: states)
            #expect((partClass == .ringFull) == (kind == .ringFull), "\(id) ring \(ring): the class agrees")
            guard seen.insert("ring \(partClass) \(kind)").inserted else { continue }
            grids.append(grid("\(id)-ring\(ring)-\(kind)", base: PhasePrismShaders.ringsProgram, partClass: partClass,
                              kind: kind, uniformKind: drawnKind(.rings, 0), code: ring + 1,
                              scale: PrismPartCodes.ringScale, cell: PrismClueSet.cell(kind)))
        }
        let lanes: Int = max(level.lanes, 1)
        for packet in level.packets.indices {
            let values: [Float] = states.intensities.indices.contains(packet) ? states.intensities[packet] : []
            var facet: Int = 0
            for f in values.indices where values[f] > values[facet] { facet = f }
            let t: Double = values.indices.contains(facet) ? Double(values[facet]) : 0
            let kind: PrismClueKind = .packet(packet)
            grids.append(grid("\(id)-light\(packet)-facet\(facet)", base: PhasePrismShaders.lightsProgram,
                              partClass: .bead, kind: kind, uniformKind: drawnKind(.light, packet), packet: packet,
                              intensity: t, layer: facet / lanes + 1, code: facet + 1,
                              scale: PrismPartCodes.lightScale, cell: PrismClueSet.cell(kind)))
        }
        // The unmarked codes: a cage's and a ring's code 0, a source's collar (code 1), an uncoded light vertex.
        grids.append(grid("cage-code0", base: PhasePrismShaders.cagesProgram, partClass: .metal, kind: nil,
                          uniformKind: drawnKind(.cages, 0), code: 0, scale: PrismPartCodes.cageScale,
                          cell: PrismClueSet.cageCell))
        grids.append(grid("source-collar", base: PhasePrismShaders.sourcesProgram, partClass: .metal, kind: nil,
                          uniformKind: drawnKind(.source, 0), code: 1, scale: PrismPartCodes.sourceScale,
                          cell: PrismClueSet.packetCell))
        grids.append(grid("ring-code0", base: PhasePrismShaders.ringsProgram, partClass: .ringDim, kind: nil,
                          uniformKind: drawnKind(.rings, 0), code: 0, scale: PrismPartCodes.ringScale,
                          cell: PrismClueSet.ringCell))
        grids.append(grid("light-code0", base: PhasePrismShaders.lightsProgram, partClass: .metal, kind: nil,
                          uniformKind: drawnKind(.light, 0), code: 0, scale: PrismPartCodes.lightScale,
                          cell: PrismClueSet.packetCell))
        return grids
    }

    // MARK: - Level list (US2)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let progress: PrismProgress = PrismProgress.fresh
        let list: PrismLevelList = PrismLevelList(progress: progress)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only pp-001: \(locked) locked")

        let log: PrismGuideLog = PrismGuideLog()
        let view: PhasePrismLevelListView = PhasePrismLevelListView(list: list, progress: progress)
        view.frame = Self.listFrame
        view.layoutIfNeeded()
        view.onOpen = { (id: String) in log.opened.append(id) }
        view.onRefused = { refusal in
            log.refusalTexts.append(refusal.text)
            if case .locked(let previous) = refusal {
                log.lockedPrevious.append(previous)
            } else {
                log.otherRefusals += 1
            }
        }
        #expect(view.accessibilityIdentifier == "pp.levels", "list identifier: \(view.accessibilityIdentifier ?? "")")
        let cells: [UIControl] = Self.levelCells(view)
        var labels: Set<String> = []
        for cell in cells { labels.insert(cell.accessibilityLabel ?? "") }
        var expected: Set<String> = []
        for entry in list.entries { expected.insert(entry.accessibilityLabel) }
        #expect(cells.count == 100, "100 level cells: \(cells.count)")
        #expect(view.cells.count == 100, "the list holds 100 cell views: \(view.cells.count)")
        #expect(labels == expected, "the cell labels are the entries' labels")
        for entry in list.entries {
            let cell: LevelListCell? = view.cell(id: entry.id)
            #expect(cell?.accessibilityLabel == entry.accessibilityLabel, "\(entry.id): label")
            #expect(cell?.accessibilityIdentifier == view.identifier(number: entry.number), "\(entry.id): identifier")
        }
        #expect(view.identifier(number: 23) == "pp.level.023", "identifier form: \(view.identifier(number: 23))")
        let label23: String = view.cell(id: "pp-023")?.accessibilityLabel ?? ""
        #expect(label23.hasPrefix("Level 23, band 2, "), "level 23 label: \(label23)")

        let first = list.entries[0]
        let second = list.entries[1]
        #expect(first.id == "pp-001" && second.id == "pp-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["pp-001"], "the open cell reports its id: \(log.opened)")
        #expect(log.refusalTexts.isEmpty, "the open cell is not refused")
        view.select(second.id)
        #expect(log.lockedPrevious == [1], "the locked cell reports locked(previous: 1): \(log.lockedPrevious)")
        #expect(log.otherRefusals == 0, "no other refusal kind")
        #expect(log.opened == ["pp-001"], "the locked cell opens nothing")
        let text: String = log.refusalTexts.first ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")

        let solved: PrismProgress = progress.recordSolve("pp-001", unaided: true)
        let solvedList: PrismLevelList = PrismLevelList(progress: solved)
        view.update(solvedList, progress: solved)
        view.layoutIfNeeded()
        let solvedLabel: String = solvedList.entries[0].accessibilityLabel
        #expect(view.cell(id: "pp-001")?.accessibilityLabel == solvedLabel, "updated label: \(solvedLabel)")
        view.select(second.id)
        #expect(log.opened == ["pp-001", "pp-002"], "pp-002 opens after pp-001 is solved: \(log.opened)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" level23=\"\(label23)\" solved=\"\(solvedLabel)\"")
    }

    // MARK: - Guide panel (US1, US3)

    @Test func guideViewAnnouncesAndReplacesFeedback() throws {
        let log: PrismGuideLog = PrismGuideLog()
        let view: PhasePrismGuideView = PhasePrismGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        #expect(view.identifierPrefix == "pp", "the panel prefix: \(view.identifierPrefix)")
        #expect(view.accessibilityIdentifier == "pp.guide", "panel identifier: \(view.accessibilityIdentifier ?? "")")
        #expect(view.label.accessibilityIdentifier == "pp.guide.text", "text identifier")
        #expect(view.hintButton.accessibilityIdentifier == "pp.guide.hint", "hint button identifier")
        #expect(view.acknowledgeButton.accessibilityIdentifier == "pp.guide.acknowledge", "acknowledge identifier")

        let instruction: String = PrismTutorial.text(stepID: "turn")
        let firstSentence: String = PrismGuideFeedback.hintSentence(.unsolvable)
        let secondSentence: String = PrismGuideFeedback.hintSentence(.ready)
        #expect(!instruction.isEmpty, "the tutorial has a turn step")
        #expect(firstSentence != secondSentence, "two different feedback sentences")

        view.show(instruction: instruction, card: nil, feedback: nil)
        #expect(log.announcements == [instruction], "the instruction is announced: \(log.announcements)")
        view.show(instruction: instruction, card: nil, feedback: firstSentence)
        #expect(log.announcements.last == firstSentence, "the first sentence is announced: \(log.announcements)")
        let afterFirst: Int = log.announcements.count
        view.show(instruction: instruction, card: nil, feedback: firstSentence)
        #expect(log.announcements.count == afterFirst, "an unchanged sentence is not announced again")
        view.show(instruction: instruction, card: nil, feedback: secondSentence)
        #expect(log.announcements.last == secondSentence, "the new sentence is announced: \(log.announcements)")
        #expect(log.announcements.count == afterFirst + 1, "one announcement per new sentence")
        view.layoutIfNeeded()
        let texts: [String] = Self.shownTexts(view)
        #expect(texts.contains(secondSentence), "the new sentence is shown: \(texts)")
        #expect(!texts.contains(firstSentence), "the previous sentence is replaced: \(texts)")
        #expect(view.shownText == secondSentence, "shownText is the newest sentence")
        print("PROBE guide-feedback announcements=\(log.announcements.count) shown=\"\(view.shownText ?? "")\"")
    }

    // MARK: - Fallback note (edge case "Clue on the unlit fallback")

    @Test func fallbackNoteShowsUnderTheUnlitFallback() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(Self.trapID, in: curriculum)
        let drawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(entry,
                                                                               setting: entry.level.startSetting)
        drawing.setClues(true)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let fallbackActive: Bool = drawing.fallbackReason != nil
        #expect(fallbackActive, "the forced failure draws the flat fallback")
        #expect(host.lastError == nil, "the host keeps presenting")
        PhasePrismLitStillTests.finish(host, "fallback note")

        let notice: String? = PrismComfortMapping.notice(cluesOn: true, fallbackActive: fallbackActive)
        #expect(notice == PrismComfortMapping.fallbackNotice, "clues on under the fallback: \(notice ?? "nil")")
        #expect(PrismComfortMapping.fallbackNotice == "Crystal marks need the full renderer.", "the notice text")
        #expect(PrismComfortMapping.notice(comfort: Self.comfort(clues: true), fallbackActive: fallbackActive)
                == notice, "the comfort form agrees")
        let offNotice: String? = PrismComfortMapping.notice(cluesOn: false, fallbackActive: true)
        #expect(offNotice == nil, "clues off: no note")
        #expect(PrismComfortMapping.notice(cluesOn: true, fallbackActive: false) == nil, "lit path: no note")

        let log: PrismGuideLog = PrismGuideLog()
        let panel: PhasePrismGuideView = PhasePrismGuideView()
        panel.announcer = { (text: String) in log.announcements.append(text) }
        panel.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        panel.show(instruction: PrismTutorial.text(stepID: "turn"), card: nil, feedback: nil)
        #expect(panel.noteLabel.isHidden, "no note before the fallback")
        let before: Int = log.announcements.count
        panel.note = notice
        panel.layoutIfNeeded()
        #expect(panel.noteLabel.accessibilityIdentifier == "pp.guide.note", "note identifier")
        #expect(!panel.noteLabel.isHidden, "the note is shown under the fallback")
        #expect(panel.noteLabel.text == PrismComfortMapping.fallbackNotice, "the note text")
        #expect(log.announcements.count == before + 1, "the note is announced once")
        panel.note = notice
        #expect(log.announcements.count == before + 1, "an unchanged note is not announced again")
        panel.note = offNotice
        #expect(panel.noteLabel.isHidden, "clues off hide the note")
        print("PROBE guide-note fallback=\(fallbackActive) note=\"\(notice ?? "nil")\" "
              + "announcements=\(log.announcements.count) reason=\"\(drawing.fallbackReason ?? "nil")\"")
    }

    // MARK: - Clue parity (SC-005, research D4, D9)

    @Test func clueShadingMatchesTheTwin() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let trap = try Self.trapCase(curriculum)
        let level: PhasePrismLevel = trap.entry.level
        let palette: PrismPalette = PhasePrismLitStillTests.palette(trap.entry)
        let states: PrismStateUniforms = PrismStateUniforms(snapshot: trap.snapshot, level: level, palette: palette)
        let look: PrismLook = try PhasePrismLitStillTests.look(0)
        let classes: [Int] = [PhasePrismShaders.cagesClueProgram, PhasePrismShaders.sourcesClueProgram,
                              PhasePrismShaders.ringsClueProgram, PhasePrismShaders.lightsClueProgram]
        #expect(classes == [11, 12, 13, 14], "the clue classes are 11 … 14: \(classes)")
        for program in PhasePrismShaders.cluePrograms {
            let source: String = PhasePrismShaders.fragment(program: program)
            #expect(source.contains("#define PRISM_CLUE") && source.contains("vc_clueSurface("),
                    "program \(program) defines PRISM_CLUE and draws the shared clue")
        }
        for program in 0...10 {
            #expect(!PhasePrismShaders.fragment(program: program).contains("PRISM_CLUE"),
                    "program \(program) carries no clue text")
        }

        let grids: [PrismClueGrid] = Self.clueGrids(level: level, states: states, snapshot: trap.snapshot)
        var programsSeen: Set<Int> = []
        var kindsSeen: [PrismClueKind] = []
        for grid in grids {
            programsSeen.insert(grid.program)
            if let kind = grid.kind, !kindsSeen.contains(kind) { kindsSeen.append(kind) }
        }
        #expect(programsSeen == Set(classes), "cages, sources, rings and lights each have grids: \(programsSeen)")
        #expect(kindsSeen.contains(.cageLit), "the trap setting gives a lit cage grid: \(kindsSeen)")
        for grid in grids {
            let cell: Double = grid.cell
            #expect(cell > 0 && cell.isFinite, "\(grid.name): the clue cell is positive: \(cell)")
            let span: Double = Self.cellsPerHalf * cell
            let offset: SIMD3<Double> = SIMD3<Double>(0.37 * cell, 0.61 * cell, 0.29 * cell)
            let scene: PhasePrismClueGridScene = PhasePrismClueGridScene(look: look, states: states, palette: palette,
                                                                         layers: level.layers, lanes: level.lanes,
                                                                         grid: grid, span: span, offset: offset)
            let host: RenderHost = try RenderHost(scene: scene)
            host.view.frame = CGRect(x: 0, y: 0, width: Self.gridPoints, height: Self.gridPoints)
            host.view.layoutIfNeeded()
            let drawn: Bool = host.renderOneFrame(present: false)
            #expect(drawn, "\(grid.name): grid drawn")
            #expect(scene.errorMessage == nil, "\(grid.name): \(scene.errorMessage ?? "")")
            let pixels: [UInt8] = host.readPixels()
            let size: (width: Int, height: Int) = host.pixelSize
            PhasePrismLitStillTests.finish(host, "clue-parity \(grid.name)")
            let w: Int = size.width
            let h: Int = size.height
            let covered: Bool = w >= Self.gridPoints && h >= Self.gridPoints && pixels.count == w * h * 4
            #expect(covered, "\(grid.name): \(w) × \(h) pixels, \(pixels.count) bytes")
            guard covered else { continue }

            var worst: Int = 0
            var compared: Int = 0
            var skipped: Int = 0
            var darkened: Int = 0
            for y in 0..<h {
                let sy: Double = 2 * (Double(y) + 0.5) / Double(h) - 1
                for x in 0..<w {
                    let sx: Double = 2 * (Double(x) + 0.5) / Double(w) - 1
                    let position: SIMD3<Double> = SIMD3<Double>(sx * span + offset.x, sy * span + offset.y, offset.z)
                    let unit: SIMD3<Double> = Self.normalised(SIMD3<Double>(0.6 * sx, 0.6 * sy, 1))
                    let toViewer: SIMD3<Double> = Self.normalised(SIMD3<Double>(0.25 * sx, -0.2 * sy, 1))
                    // The normal's z dominates (|0.6 s| < 1), so the clue projects onto (x, y).
                    let p: SIMD2<Double> = SurfaceClue.cell(position: position, normal: unit, cell: cell)
                    if abs(p.x) > Self.wrapMargin || abs(p.y) > Self.wrapMargin {
                        skipped += 1
                        continue
                    }
                    let coverage: Double = PrismShading.clueCoverage(kind: grid.kind, position: position,
                                                                     normal: unit)
                    let clued: SIMD3<Double> = PrismShading.color(class: grid.partClass, normal: unit,
                                                                  toViewer: toViewer, look: look,
                                                                  packet: grid.packet, intensity: grid.intensity,
                                                                  solved: states.solved, dial: 0, layer: grid.layer,
                                                                  layers: level.layers, beat: 0,
                                                                  clueCoverage: coverage)
                    if coverage > 0 { darkened += 1 }
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 {
                        let byte: Int = Int((min(max(clued[c], 0), 1) * 255).rounded())
                        worst = max(worst, abs(Int(pixels[i + c]) - byte))
                    }
                    compared += 1
                }
            }
            print("PROBE guide-clue-parity \(grid.name) max=\(worst) program=\(grid.program) class=\(grid.partClass) "
                  + "kind=\(grid.kind.map { "\($0)" } ?? "none") compared=\(compared) skipped=\(skipped) "
                  + "darkened=\(darkened)")
            if grid.kind != nil {
                #expect(darkened > 0, "\(grid.name): the clue covers some pixel of the twin")
            } else {
                #expect(darkened == 0, "\(grid.name): a part without a mark is never darkened")
            }
            #expect(skipped * 10 < compared, "\(grid.name): \(skipped) edge pixels skipped of \(compared)")
            #expect(worst <= Self.toleranceBytes, "\(grid.name): max error \(worst)/255")
        }
    }

    // MARK: - Clues off (FR-008, research D9)

    @Test func cluesOffLeaveTheFrameUnchanged() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let trap = try Self.trapCase(curriculum)
        let plainDrawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(trap.entry, setting: trap.setting)
        plainDrawing.setBeat(0)
        let plainHost: RenderHost = try RenderHost(scene: plainDrawing)
        let untouched: StillImage = try plainHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        PhasePrismLitStillTests.finish(plainHost, "clues-off plain")

        let drawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(trap.entry, setting: trap.setting)
        drawing.setBeat(0)
        drawing.setClues(false)
        let host: RenderHost = try RenderHost(scene: drawing)
        let off: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(true)
        let on: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var clueParts: Int = 0
        var wrongOn: [String] = []
        for part in drawing.snapshot.parts {
            let wanted: Int = PhasePrismShaders.clueVariant(of: PhasePrismShaders.program(of: part.kind))
            let built: Int? = drawing.programClass(part.kind, part.index)
            if built != wanted { wrongOn.append("\(part.kind) \(part.index): \(built.map { "\($0)" } ?? "nil")") }
            if PhasePrismShaders.isClueVariant(wanted) { clueParts += 1 }
        }
        drawing.setClues(false)
        let offAgain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var wrongOff: [String] = []
        for part in drawing.snapshot.parts {
            let built: Int? = drawing.programClass(part.kind, part.index)
            if built != PhasePrismShaders.program(of: part.kind) { wrongOff.append("\(part.kind) \(part.index)") }
        }
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        PhasePrismLitStillTests.finish(host, "clues-off")

        var changed: Int = 0
        var brighter: Int = 0
        for p in 0..<(on.width * on.height) {
            let o: Int = p * 4
            var differs: Bool = false
            for c in 0..<3 {
                let a: Int = Int(on.rgba[o + c])
                let b: Int = Int(untouched.rgba[o + c])
                if a != b { differs = true }
                if a > b + 1 { brighter += 1 }
            }
            if differs { changed += 1 }
        }
        print("PROBE guide-clues-off \(Self.trapID) setting=\(trap.setting.canonicalLine) equal=\(off == untouched) "
              + "restored=\(offAgain == untouched) changed=\(changed) brighter=\(brighter) clueParts=\(clueParts) "
              + "wrongOn=\(wrongOn.count) wrongOff=\(wrongOff.count) traps=\(trap.entry.level.traps.count)")
        #expect(off == untouched, "setClues(false) leaves the frame bit-identical")
        #expect(offAgain == untouched, "switching clues off again restores the frame")
        #expect(on != untouched, "clues on change the frame")
        #expect(clueParts > 0, "the level has clued parts")
        #expect(wrongOn.isEmpty, "clues on: cages 11, sources 12, rings 13, lights 14, others unchanged: \(wrongOn)")
        #expect(wrongOff.isEmpty, "clues off: every part in its base class: \(wrongOff)")
    }

    // MARK: - Reduce Motion (SC-006)

    @Test func reduceMotionHoldsTheFrame() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(Self.motionID, in: curriculum)
        let drawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(entry)
        let scene: EffectScene = try PhasePrismLitStillTests.glowing(drawing, tier: 0)
        drawing.setClues(true)
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = PhasePrismLitStillTests.flashSize
        let later: Double = Double(Self.halfSecondBeats) / 60
        drawing.setReduceMotion(true)
        drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        drawing.setBeat(Self.halfSecondBeats)
        let second: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        #expect(drawing.drawnBeat() == 0, "the drawn beat is held at 0: \(drawing.drawnBeat())")
        drawing.setReduceMotion(false)
        drawing.setBeat(Self.halfSecondBeats)
        let moving: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        PhasePrismLitStillTests.finish(host, "reduce-motion")
        print("PROBE guide-motion \(entry.level.id) equal=\(first == second) animated=\(first != moving) "
              + "beats=\(Self.halfSecondBeats)")
        #expect(first == second, "Reduce Motion: frames 0.5 s apart are byte-equal")
        #expect(first != moving, "without Reduce Motion the shimmer moves")
    }

    // MARK: - Reduced glow graph (FR-010)

    @Test func reducedGraphIsTheSharedOne() throws {
        var line: String = "PROBE guide-graph"
        for tier in 0...3 {
            let look: PrismLook = try PhasePrismLitStillTests.look(tier)
            let graph: EffectGraphDescription = PhasePrismLitDrawing.graph(look: look, reduceFlashing: true)
            if let glow = look.glow {
                let shared: EffectGraphDescription = glow.graph(reduceFlashing: true)
                #expect(graph == shared, "tier \(tier): the drawing's graph is the shared reduced graph")
                var ids: [String] = []
                for pass in graph.passes { ids.append(pass.id) }
                #expect(ids.contains(GlowSetting.flashLimitPassID), "tier \(tier): the flash limit runs: \(ids)")
                line += " tier\(tier)=\(ids.joined(separator: ","))"
            } else {
                #expect(graph == PhasePrismLitDrawing.passThroughGraph, "tier \(tier): no glow, pass-through")
                line += " tier\(tier)=pass-through"
            }
        }
        print(line)
    }

    // MARK: - Progress digest (SC-007)

    @Test func progressDigestMatchesTheHost() {
        // The 6 progresses of the fixture, in fixture order, built by the shared operations (the Fountain form).
        var progresses: [(name: String, progress: PrismProgress)] = []
        progresses.append((name: "fresh", progress: PrismProgress.fresh))

        // "first-solve": pp-001 opened and solved unaided, tutorial at step 2.
        let first: PrismProgress = Self.openAndSolve(PrismProgress.fresh, Self.id(1), unaided: true)
        progresses.append((name: "first-solve", progress: first.setTutorialStep(2)))

        // "chain-1-5": pp-001 … pp-005 solved (pp-002 and pp-004 unaided), pp-006 opened, tutorial finished.
        var chain: PrismProgress = PrismProgress.fresh
        for n in 1...5 { chain = Self.openAndSolve(chain, Self.id(n), unaided: n == 2 || n == 4) }
        switch chain.open(Self.id(6)) {
        case .success(let opened): chain = opened
        case .failure(let refusal): Issue.record("pp-006 refused: \(refusal)")
        }
        progresses.append((name: "chain-1-5", progress: chain.setTutorialStep(4)))

        // "band1-skip-card": pp-001 … pp-010 and pp-021 (unaided), its card seen.
        var skip: PrismProgress = PrismProgress.fresh
        for n in 1...10 { skip = Self.openAndSolve(skip, Self.id(n), unaided: false) }
        skip = Self.openAndSolve(skip, Self.id(21), unaided: true)
        progresses.append((name: "band1-skip-card", progress: skip.markCardSeen(Self.id(21)).setTutorialStep(4)))

        // "band4-skip": 10 levels of each of bands 1 … 4 and pp-081 (pp-061 and pp-081 unaided), the cards of the
        // four band openers seen.
        var band4: [Int] = []
        for start in [1, 21, 41, 61] {
            for n in start..<(start + 10) { band4.append(n) }
        }
        band4.append(81)
        var bands: PrismProgress = PrismProgress.fresh
        for n in band4 { bands = Self.openAndSolve(bands, Self.id(n), unaided: n == 61 || n == 81) }
        for n in [21, 41, 61, 81] { bands = bands.markCardSeen(Self.id(n)) }
        progresses.append((name: "band4-skip", progress: bands.setTutorialStep(4)))

        // "all-100": every level solved in order (unaided unless the number is a multiple of 3), the 8 cards seen.
        var all: PrismProgress = PrismProgress.fresh
        for n in 1...100 { all = Self.openAndSolve(all, Self.id(n), unaided: n % 3 != 0) }
        for card in PrismLevelRules.cardIDs { all = all.markCardSeen(card) }
        progresses.append((name: "all-100", progress: all.setTutorialStep(4)))

        // Three canonical texts of the fixture, compared literally.
        let freshText: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let firstText: String = "{\"cards\":[],\"last\":\"pp-001\",\"schema\":1,\"solved\":[\"pp-001\"],"
            + "\"tutorialStep\":2,\"unaided\":[\"pp-001\"]}"
        let chainText: String = "{\"cards\":[],\"last\":\"pp-006\",\"schema\":1,\"solved\":[\"pp-001\",\"pp-002\","
            + "\"pp-003\",\"pp-004\",\"pp-005\"],\"tutorialStep\":4,\"unaided\":[\"pp-002\",\"pp-004\"]}"
        #expect(progresses.count == 6, "6 fixture progresses")
        let literal: [String] = [freshText, firstText, chainText]
        for index in 0..<min(literal.count, progresses.count) {
            #expect(progresses[index].progress.encoded() == Data(literal[index].utf8),
                    "\(progresses[index].name): the fixture's canonical bytes")
        }
        #expect(Self.id(23) == "pp-023", "the id form: \(Self.id(23))")
        var digests: [String] = []
        for entry in progresses {
            let bytes: Data = entry.progress.encoded()
            let hex: String = entry.progress.digest
            #expect(hex == StableHash.sha256Hex(Array(bytes)), "\(entry.name): digest is the SHA-256 of the bytes")
            #expect(bytes.count < 4_096, "\(entry.name): below 4 KB (\(bytes.count) bytes)")
            print("PROBE progress-digest \(entry.name) \(hex)")
            digests.append(hex)
        }
        let combined: String = StableHash.sha256Hex(Array(digests.joined(separator: "\n").utf8))
        print("PROBE progress-digest \(combined)")
    }

    // MARK: - Stills (SC-005, SC-006, SC-008; research D10)

    /// The clue still of `entry` at `setting`: the glowing frame at tier 0, beat 0, clues on, whose greyscale differs
    /// from the clues-off frame; published as <id>-clues. Returns its digest.
    static func clueStill(_ entry: PrismCurriculumEntry, setting: PrismSetting, folder: String?) throws -> String {
        let id: String = entry.level.id
        let drawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(entry, setting: setting)
        let scene: EffectScene = try PhasePrismLitStillTests.glowing(drawing, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        drawing.setClues(true)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
        PhasePrismLitStillTests.finish(host, "clue still \(id)")

        let grey: StillImage = greyscale(image)
        let greyPlain: StillImage = greyscale(plain)
        var changed: Int = 0
        for p in 0..<(grey.width * grey.height) where grey.rgba[p * 4] != greyPlain.rgba[p * 4] {
            changed += 1
        }
        print("PROBE guide-grey \(id) setting=\(setting.canonicalLine) changed=\(changed) "
              + "packets=\(entry.level.packets.count) traps=\(entry.level.traps.count)")
        #expect(changed > 0, "\(id): the clues show in greyscale")
        return try publish(image, name: "\(id)-clues", folder: folder)
    }

    @Test func guideStills() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let folder: String? = Self.stillsFolder
        var digests: Set<String> = []

        // The seven marks are pairwise distinct (clarification 1).
        var mismatches: Int = 0
        for a in Self.allKinds {
            for b in Self.allKinds where (PrismClueSet.mark(a) == PrismClueSet.mark(b)) != (a == b) {
                mismatches += 1
            }
        }
        #expect(mismatches == 0, "equal marks exactly for equal kinds (\(mismatches) mismatches)")

        // pp-021 at its trap setting, then pp-061 and pp-082 at their starts.
        let trap = try Self.trapCase(curriculum)
        digests.insert(try Self.clueStill(trap.entry, setting: trap.setting, folder: folder))
        for id in Self.startStillIDs {
            let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(id, in: curriculum)
            digests.insert(try Self.clueStill(entry, setting: entry.level.startSetting, folder: folder))
        }
        #expect(digests.count == 1 + Self.startStillIDs.count, "the three clue stills differ")

        // The Reduce Flashing celebration end frame of pp-001 at its target.
        let celebrated: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(Self.celebrationID, in: curriculum)
        let calmDrawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(celebrated, reduceFlashing: true)
        let calm: EffectScene = try PhasePrismLitStillTests.glowing(calmDrawing, tier: 0, reduceFlashing: true)
        calmDrawing.setBeat(0)
        let calmHost: RenderHost = try RenderHost(scene: calm)
        let rest: StillImage = try calmHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let factor: Double = GuideCelebration.glowFactor(t: 1, reduced: true)
        #expect(abs(factor - Self.celebrationEnd) < 1e-12, "the reduced curve ends at 1.25: \(factor)")
        calmDrawing.setCelebration(factor: factor)
        #expect(calmDrawing.celebrationFactor == factor,
                "the drawing keeps the factor: \(calmDrawing.celebrationFactor)")
        let end: StillImage = try calmHost.renderOffscreen(width: Self.size, height: Self.size, time: 1)
        #expect(calmDrawing.fallbackReason == nil, "celebration: \(calmDrawing.fallbackReason ?? "")")
        #expect(calm.lastError == nil, "celebration: \(String(describing: calm.lastError))")
        PhasePrismLitStillTests.finish(calmHost, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        try Self.publish(end, name: "\(Self.celebrationID)-celebration-reduced", folder: folder)

        // The first view of pp-082 at 390 × 844 (FR-009, SC-008): the start setting the level opens with.
        let framed: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(Self.portraitID, in: curriculum)
        let start: PrismSetting = framed.level.startSetting
        let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(framed.level, setting: start, tier: 0)
        let aspect: Double = Double(Self.portraitWidth) / Double(Self.portraitHeight)
        let interaction: PhasePrismInteraction = PhasePrismInteraction(level: framed.level, snapshot: snapshot,
                                                                       settings: .standard, aspect: aspect)
        let camera: OrbitCamera = interaction.camera
        let square: OrbitCamera = PhasePrismSceneCompiler.camera(snapshot)
        #expect(camera.distance >= square.distance, "the portrait first view stands no nearer than the square one")
        let matrix: Mat4 = camera.viewProjection(aspect: aspect)
        var ringOutside: Int = 0
        var ringVertices: Int = 0
        var sourceOutside: Int = 0
        var sourceVertices: Int = 0
        for part in snapshot.parts where part.kind == .rings || part.kind == .source {
            for point in part.mesh.positions {
                let clip: Vec4 = matrix * Vec4(point, 1)
                let inside: Bool = clip.w > 1e-9 && abs(clip.x / clip.w) <= 1 && abs(clip.y / clip.w) <= 1
                if part.kind == .rings {
                    ringVertices += 1
                    if !inside { ringOutside += 1 }
                } else {
                    sourceVertices += 1
                    if !inside { sourceOutside += 1 }
                }
            }
        }
        print("PROBE guide-portrait \(Self.portraitID) distance=\(camera.distance) square=\(square.distance) "
              + "ringVertices=\(ringVertices) ringOutside=\(ringOutside) sourceVertices=\(sourceVertices) "
              + "sourceOutside=\(sourceOutside)")
        #expect(ringVertices > 0 && sourceVertices > 0, "\(Self.portraitID) has ring and source vertices")
        #expect(ringOutside == 0, "every ring vertex is inside the portrait first view (\(ringOutside) outside)")
        #expect(sourceOutside == 0, "every source vertex is inside the portrait first view (\(sourceOutside) outside)")
        let portraitDrawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(framed, setting: start)
        let portrait: EffectScene = try PhasePrismLitStillTests.glowing(portraitDrawing, tier: 0)
        portraitDrawing.camera = camera
        portraitDrawing.setBeat(0)
        let portraitHost: RenderHost = try RenderHost(scene: portrait)
        let tall: StillImage = try portraitHost.renderOffscreen(width: Self.portraitWidth,
                                                                height: Self.portraitHeight, time: 0)
        #expect(portraitDrawing.fallbackReason == nil, "portrait: \(portraitDrawing.fallbackReason ?? "")")
        #expect(portrait.lastError == nil, "portrait: \(String(describing: portrait.lastError))")
        PhasePrismLitStillTests.finish(portraitHost, "portrait still")
        #expect(tall.width == Self.portraitWidth && tall.height == Self.portraitHeight, "portrait size")
        try Self.publish(tall, name: "\(Self.portraitID)-portrait", folder: folder)
    }
}
#endif
