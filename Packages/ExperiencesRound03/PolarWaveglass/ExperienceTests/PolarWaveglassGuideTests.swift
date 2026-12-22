// PolarWaveglassGuideTests — feature R03-G09-07 T-R03G0907-021 (agent G) (SC-R03G0907-005, SC-R03G0907-006,
// SC-R03G0907-007, SC-R03G0907-008; US2, US4, US5; research D9, D10; contracts/guide.md §PolarWaveglassExperience
// (iOS)). Simulator tests of the Polar Waveglass guide views, the colour-independent clues of the lit drawing, the calm
// visuals and the portrait first view, modelled on Phase Prism's R03-G08-07 guide tests (one frame per check):
//   - levelListShowsEveryLevelAndRefusesLocked (US2): `PolarWaveglassLevelListView` (the shared `LevelListView` over
//     `PolarLevelRules`) of a fresh `PolarProgress` holds 100 cells labelled with the `PolarLevelList` entries' labels
//     ("Level 23, band 2, …") and identified "pw.level.001" … "pw.level.100"; pw-001 reports `onOpen("pw-001")`, the
//     locked pw-002 reports `locked(previous: 1)`; after solving pw-001 unaided pw-002 opens. Prints
//     `PROBE guide-view cells=100 locked=99 …`.
//   - guideViewAnnouncesAndReplacesFeedback (US1, US3): `PolarWaveglassGuideView()` (prefix "pw") announces the
//     instruction and each new sentence once; a newer sentence replaces the older one. Prints `PROBE guide-feedback …`.
//   - fallbackNoteShowsUnderTheUnlitFallback (edge case "Clue on the unlit fallback"): a lit drawing forced to fall
//     back to the flat drawing with clues on gives `PolarComfortMapping.notice(cluesOn: true, fallbackActive: true)` =
//     `fallbackNotice` ("Iris marks need the full renderer."), shown once in the panel's note ("pw.guide.note"); clues
//     off or the lit path give nil and hide it. Prints `PROBE guide-note …`.
//   - clueShadingMatchesTheTwin (SC-005; research D9): the production clue fragments (`shardsClueProgram` 11,
//     `gatesClueProgram` 12, `rimClueProgram` 13) drawn full-screen by a test vertex stage whose varyings are linear in
//     the screen position, bound as the lit drawing binds them per draw (look and states, the level's state arrays and
//     counts, beat 0, celebration factor 1 and the clue uniforms of `PolarWaveglassLitDrawing.clueKind(for:)`), on
//     pw-022 at its catalog contrast setting and pw-082 at its start: one grid per distinct (program, part class, clue
//     kind) of its rim beads (code c + 1), gates (code g + 1) and shards (code s + 1), plus the unmarked codes (the rim
//     tube, a gate's and a shard's code 0). Every pixel is within 2/255 of `WaveglassShading.color(class: …,
//     clueCoverage: WaveglassShading.clueCoverage(kind:position:normal:))` with ρ (`WaveglassPartCodes.rho`, the tube
//     only) and the shimmer position (`WaveglassShading.position`, the rim program only) of the pixel's world point;
//     pixels within 1 % of a clue-cell edge (where `fract` wraps) are skipped and counted. Prints
//     `PROBE guide-clue-parity <case> max=<n> …`.
//   - cluesOffLeaveTheFrameUnchanged (FR-008; research D9): pw-022 lit at its contrast setting with `setClues(false)`
//     equals the frame of a drawing that never had `setClues` byte for byte; clues on change it and publish the shards,
//     the gates and the rim in classes 11, 12, 13 (the frame, the disk and the lenses unchanged); off again restores
//     the frame and the base classes. Prints `PROBE guide-clues-off …`.
//   - reduceMotionHoldsTheFrame (SC-006): under `setReduceMotion(true)` the frames of pw-081 (target) with clues on at
//     beats 0 and 30 (0.5 s at 60 Hz) are byte-equal; without it they differ (the shimmer). Prints
//     `PROBE guide-motion …`.
//   - reducedGraphIsTheSharedOne (FR-010): `PolarWaveglassLitDrawing.graph(look:variety:reduceFlashing: true)` equals
//     the scaled glow's `GlowSetting.graph(reduceFlashing: true)` at every tier with glow (pass-through without), for
//     the neutral variety and pw-081's, and holds the flash-limit pass. Prints `PROBE guide-graph …`.
//   - progressDigestMatchesTheHost (SC-007): the 6 fixture progresses of `CoreTests/Fixtures/progress-fixtures.json`
//     (a CoreTests resource, so rebuilt here by the shared operations in the Prism form; three canonical texts are
//     compared literally), their canonical encodings' SHA-256 and the combined digest (SHA-256 of the 6 hex digests
//     joined by "\n", the host test's form) printed as `PROBE progress-digest <hex>`; the lead compares it with the
//     host run (the fresh progress's line is the first).
//   - guideStills (SC-005, SC-006, SC-008; research D10): the clue frames of pw-002 and pw-022 (at their catalog
//     contrast settings) and pw-082 (at its start) (glowing scene, tier 0, beat 0, 256 × 256 px, clues on; their
//     greyscale differs from the clues-off frame), the Reduce Flashing celebration end frame of pw-001 at its target
//     (`setCelebration(factor:)` with the reduced curve's end, 1.25) and the first view of pw-082 at 390 × 844 (start
//     setting, the camera of `PolarWaveglassInteraction(…, aspect: 390 / 844)`, every rim, gate and lens vertex inside
//     the view). The seven marks are pairwise distinct.
// Every still prints `PROBE guide-still <name> sha256=<hex>` of its PNG bytes; only when `VC_WRITE_STILLS` names a
// folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`) is it written there as <name>.png (pw-002-clues,
// pw-022-clues, pw-082-clues, pw-001-celebration-reduced, pw-082-portrait; the lead copies them to
// docs/apps/polar-waveglass/stills-guide/<runtime>/). Every host is destroyed with no leaked GPU object. No wall-clock
// assertion. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PolarWaveglassCore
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
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

/// Records what the Polar guide views report through their closures (test only).
@MainActor final class PolarGuideLog {
    var opened: [String] = []
    var refusalTexts: [String] = []
    var lockedPrevious: [Int] = []
    var otherRefusals: Int = 0
    var announcements: [String] = []
}

/// One clue parity grid (test only): the clue program class drawn, the part class and clue kind the twin shades (kind
/// nil: no mark), the code's uv.x, the clue cell the twin's cell edges are found on, and whether the twin reads ρ (the
/// rim tube) and the shimmer position (the rim program) of the pixel's world point.
struct PolarClueGrid: Sendable {
    let name: String
    let program: Int
    let partClass: WaveglassPartClass
    let kind: PolarClueKind?
    let uvx: Double
    let cell: Double
    let readsRho: Bool
    let readsPosition: Bool
}

/// A production clue fragment drawn full-screen with varyings linear in the screen position (test only): s = NDC xy,
/// `v_world` = (s · span + offset.xy, offset.z), `v_normal` = (0.6 s, 1), `v_toViewer` = (0.25 sx, −0.2 sy, 1),
/// `v_uv` = (uvx, 0). Binds what the lit drawing binds per draw: the look and states, the state arrays and counts,
/// beat 0, the celebration factor 1 and the clue uniforms of the grid's part (`PolarWaveglassLitDrawing.clueKind`).
@MainActor final class PolarWaveglassClueGridScene: RenderScene {
    let look: WaveglassLook
    let states: WaveglassStateUniforms
    let counts: (crests: Int, gates: Int, shards: Int)
    let grid: PolarClueGrid
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: WaveglassLook, states: WaveglassStateUniforms, counts: (crests: Int, gates: Int, shards: Int),
         grid: PolarClueGrid, span: Double, offset: SIMD3<Double>) {
        self.look = look
        self.states = states
        self.counts = counts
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

    /// The part kind of the grid's program (shards, gates or rim), whose clue uniforms the draw writes.
    var partKind: PolarPartKind? {
        switch PolarWaveglassShaders.baseProgram(of: grid.program) {
        case PolarWaveglassShaders.shardsProgram: return .shards
        case PolarWaveglassShaders.gatesProgram: return .gates
        case PolarWaveglassShaders.rimProgram: return .rim
        default: return nil
        }
    }

    func setup(_ context: RenderContext) throws {
        let fragment: String = PolarWaveglassShaders.fragment(program: grid.program)
        do {
            program = try context.resources.program(vertex: vertex, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "pw-clue-grid.vert",
                                                    fragmentName: "pw-clue-grid-\(grid.name).frag")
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
        PolarWaveglassShaders.setLookUniforms(program, look: look, states: states)
        PolarWaveglassShaders.setBeat(program, beat: 0, look: look)
        PolarWaveglassShaders.setStates(program, states: states, counts: counts)
        PolarWaveglassShaders.setCelebration(program, look: look, solved: states.solved, factor: 1)
        let key: WaveglassLitKey = WaveglassLitKey(kind: partKind, index: 0)
        PolarWaveglassShaders.setClue(program, kind: PolarWaveglassLitDrawing.clueKind(for: key))
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct PolarWaveglassGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level of the clues-off check and the first parity level, drawn at its catalog contrast setting.
    static let contrastID: String = "pw-022"
    /// The levels drawn as clue stills at their catalog contrast settings (research D10).
    static let contrastStillIDs: [String] = ["pw-002", "pw-022"]
    /// The level drawn as a clue still and a parity level at its start setting (research D10).
    static let startID: String = "pw-082"
    /// The level of the fallback note (its start setting).
    static let fallbackID: String = "pw-002"
    /// The level of the Reduce Motion pair (the largest lit still level, as the lit still tests use).
    static let motionID: String = "pw-081"
    /// The level drawn as the celebration still, at its target.
    static let celebrationID: String = "pw-001"
    /// The level drawn as the portrait first-view still (research D10).
    static let portraitID: String = "pw-082"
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
    /// The world point the parity grids are centred near: inside the first quadrant, away from the axis, so the
    /// shimmer position θ ÷ 2π never wraps and ρ is defined.
    static let gridCentre: SIMD2<Double> = SIMD2<Double>(1.0, 1.2)
    /// The list view's frame, points (tall, so every cell is laid out).
    static let listFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 3000)
    /// The seven clue kinds (clarification 1).
    static let allKinds: [PolarClueKind] = [.beadHeld, .beadMisplaced, .beadStray, .gateHolds, .gateOpen, .shardClear,
                                            .shardCrossed]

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

    /// The id "pw-NNN" of level `number`.
    static func id(_ number: Int) -> String {
        PolarProgress.id(of: number)
    }

    /// `progress` with level `id` opened (which sets `last`) and solved, `unaided` as given; the progress unchanged
    /// (and an issue) when the level is locked.
    static func openAndSolve(_ progress: PolarProgress, _ id: String, unaided: Bool) -> PolarProgress {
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

    /// The catalog contrast setting of `entry` (the scene clue tests' form: the contrast move applied to the target);
    /// nil (with an issue) when the entry has none or the move does not apply.
    static func contrastSetting(_ entry: PolarCurriculumEntry) -> PolarSetting? {
        guard let contrast = entry.contrast else {
            Issue.record("\(entry.level.id): no catalog contrast")
            return nil
        }
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: entry.level)
        guard let moved = puzzle.apply(contrast.move, to: entry.target) else {
            Issue.record("\(entry.level.id): the contrast move does not apply to the target")
            return nil
        }
        return moved
    }

    /// The entry `id` and its contrast setting; throws (with an issue) when there is none.
    static func contrastCase(_ id: String, in curriculum: PolarCurriculum) throws
        -> (entry: PolarCurriculumEntry, setting: PolarSetting) {
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(id, in: curriculum)
        guard let setting = contrastSetting(entry) else { throw MissingPolarLevel(id: id) }
        return (entry, setting)
    }

    /// The part class the base programs give a bead, gate or shard of clue kind `kind` (the twin's class).
    static func partClass(_ kind: PolarClueKind) -> WaveglassPartClass {
        switch kind {
        case .beadHeld: return .beadHeld
        case .beadMisplaced: return .beadMisplaced
        case .beadStray: return .beadStray
        case .gateHolds: return .gateHeld
        case .gateOpen: return .metal
        case .shardClear: return .shardFrost
        case .shardCrossed: return .shardCrossed
        }
    }

    /// The part class the base program decodes from `states` for code `code` of `program` (rim, gates or shards), the
    /// GLSL decoding re-read on the CPU (a code past its count, or 0 off the rim, is metal; the rim's 0 the tube).
    static func decodedClass(program: Int, code: Int, states: WaveglassStateUniforms) -> WaveglassPartClass {
        switch PolarWaveglassShaders.baseProgram(of: program) {
        case PolarWaveglassShaders.rimProgram:
            if code == 0 { return .rim }
            guard code <= states.crestCount, code - 1 < states.beads.count else { return .metal }
            let state: Int = Int(states.beads[code - 1] + 0.5)
            return state == 0 ? .beadHeld : (state == 1 ? .beadMisplaced : .beadStray)
        case PolarWaveglassShaders.gatesProgram:
            guard code > 0, code <= states.gateCount, code - 1 < states.gates.count else { return .metal }
            return states.gates[code - 1] > 0.5 ? .gateHeld : .metal
        case PolarWaveglassShaders.shardsProgram:
            guard code > 0, code <= states.shardCount, code - 1 < states.shards.count else { return .metal }
            return states.shards[code - 1] > 0.5 ? .shardCrossed : .shardFrost
        default:
            return .metal
        }
    }

    /// One grid of the shards, gates or rim clue program (`base` the part's base program class).
    static func grid(_ name: String, base: Int, partClass: WaveglassPartClass, kind: PolarClueKind?, code: Int,
                     scale: Int, cell: Double) -> PolarClueGrid {
        let rim: Bool = base == PolarWaveglassShaders.rimProgram
        return PolarClueGrid(name: name, program: PolarWaveglassShaders.clueVariant(of: base), partClass: partClass,
                             kind: kind, uvx: uvx(code: code, scale: scale), cell: cell,
                             readsRho: rim && code == 0, readsPosition: rim)
    }

    /// The clue parity grids of `level` at `snapshot` / `states` (see the file header): one per distinct (program,
    /// part class, clue kind) of the rim beads (code c + 1), the gates (code g + 1) and the shards (code s + 1), then
    /// the unmarked codes (the rim tube, a gate's and a shard's code 0).
    static func clueGrids(level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot,
                          states: WaveglassStateUniforms) -> [PolarClueGrid] {
        var grids: [PolarClueGrid] = []
        var seen: Set<String> = []
        let id: String = level.id
        let rim: Int = PolarWaveglassShaders.rimProgram
        let gates: Int = PolarWaveglassShaders.gatesProgram
        let shards: Int = PolarWaveglassShaders.shardsProgram
        let beadKinds: [PolarClueKind] = PolarClueSet.beadKinds(snapshot: snapshot, level: level)
        for (bead, kind) in beadKinds.enumerated() {
            let decoded: WaveglassPartClass = decodedClass(program: rim, code: bead + 1, states: states)
            #expect(decoded == partClass(kind), "\(id) bead \(bead): the decoded class agrees with \(kind)")
            guard seen.insert("bead \(kind)").inserted else { continue }
            grids.append(grid("\(id)-bead\(bead)-\(kind)", base: rim, partClass: partClass(kind), kind: kind,
                              code: bead + 1, scale: WaveglassPartCodes.rimScale, cell: PolarClueSet.cell(kind)))
        }
        let gateKinds: [PolarClueKind] = PolarClueSet.gateKinds(snapshot: snapshot)
        for (gate, kind) in gateKinds.enumerated() {
            let decoded: WaveglassPartClass = decodedClass(program: gates, code: gate + 1, states: states)
            #expect(decoded == partClass(kind), "\(id) gate \(gate): the decoded class agrees with \(kind)")
            guard seen.insert("gate \(kind)").inserted else { continue }
            grids.append(grid("\(id)-gate\(gate)-\(kind)", base: gates, partClass: partClass(kind), kind: kind,
                              code: gate + 1, scale: WaveglassPartCodes.gateScale, cell: PolarClueSet.cell(kind)))
        }
        let shardKinds: [PolarClueKind] = PolarClueSet.shardKinds(snapshot: snapshot)
        for (shard, kind) in shardKinds.enumerated() where shard < WaveglassStateUniforms.maxShards {
            let decoded: WaveglassPartClass = decodedClass(program: shards, code: shard + 1, states: states)
            #expect(decoded == partClass(kind), "\(id) shard \(shard): the decoded class agrees with \(kind)")
            guard seen.insert("shard \(kind)").inserted else { continue }
            grids.append(grid("\(id)-shard\(shard)-\(kind)", base: shards, partClass: partClass(kind), kind: kind,
                              code: shard + 1, scale: WaveglassPartCodes.shardScale, cell: PolarClueSet.cell(kind)))
        }
        // The unmarked codes: the rim tube (code 0), a gate's and a shard's code 0 (metal, no mark).
        grids.append(grid("\(id)-rim-tube", base: rim, partClass: .rim, kind: nil, code: 0,
                          scale: WaveglassPartCodes.rimScale, cell: PolarClueSet.beadCell))
        grids.append(grid("\(id)-gate-code0", base: gates, partClass: .metal, kind: nil, code: 0,
                          scale: WaveglassPartCodes.gateScale, cell: PolarClueSet.gateCell))
        grids.append(grid("\(id)-shard-code0", base: shards, partClass: .metal, kind: nil, code: 0,
                          scale: WaveglassPartCodes.shardScale, cell: PolarClueSet.shardCell))
        return grids
    }

    /// Draws `grid` at the states of one level and compares every pixel with the twin (see the file header). Returns
    /// whether the grid was compared and darkened by the twin anywhere.
    static func compareGrid(_ grid: PolarClueGrid, look: WaveglassLook, states: WaveglassStateUniforms,
                            counts: (crests: Int, gates: Int, shards: Int)) throws -> (compared: Bool, darkened: Bool) {
        let cell: Double = grid.cell
        #expect(cell > 0 && cell.isFinite, "\(grid.name): the clue cell is positive: \(cell)")
        let span: Double = cellsPerHalf * cell
        let offset: SIMD3<Double> = SIMD3<Double>(gridCentre.x + 0.37 * cell, gridCentre.y + 0.61 * cell, 0.29 * cell)
        let scene: PolarWaveglassClueGridScene = PolarWaveglassClueGridScene(look: look, states: states, counts: counts,
                                                                             grid: grid, span: span, offset: offset)
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: gridPoints, height: gridPoints)
        host.view.layoutIfNeeded()
        let drawn: Bool = host.renderOneFrame(present: false)
        #expect(drawn, "\(grid.name): grid drawn")
        #expect(scene.errorMessage == nil, "\(grid.name): \(scene.errorMessage ?? "")")
        let pixels: [UInt8] = host.readPixels()
        let size: (width: Int, height: Int) = host.pixelSize
        PolarWaveglassLitStillTests.finish(host, "clue-parity \(grid.name)")
        let w: Int = size.width
        let h: Int = size.height
        let covered: Bool = w >= gridPoints && h >= gridPoints && pixels.count == w * h * 4
        #expect(covered, "\(grid.name): \(w) × \(h) pixels, \(pixels.count) bytes")
        guard covered else { return (false, false) }

        var worst: Int = 0
        var compared: Int = 0
        var skipped: Int = 0
        var darkened: Int = 0
        for y in 0..<h {
            let sy: Double = 2 * (Double(y) + 0.5) / Double(h) - 1
            for x in 0..<w {
                let sx: Double = 2 * (Double(x) + 0.5) / Double(w) - 1
                let position: SIMD3<Double> = SIMD3<Double>(sx * span + offset.x, sy * span + offset.y, offset.z)
                let unit: SIMD3<Double> = normalised(SIMD3<Double>(0.6 * sx, 0.6 * sy, 1))
                let toViewer: SIMD3<Double> = normalised(SIMD3<Double>(0.25 * sx, -0.2 * sy, 1))
                // The normal's z dominates (|0.6 s| < 1), so the clue projects onto (x, y).
                let p: SIMD2<Double> = SurfaceClue.cell(position: position, normal: unit, cell: cell)
                if abs(p.x) > wrapMargin || abs(p.y) > wrapMargin {
                    skipped += 1
                    continue
                }
                let rho: Double = grid.readsRho
                    ? WaveglassPartCodes.rho(x: position.x, y: position.y, radii: states.radii, reach: states.reach)
                    : 0
                let place: Double = grid.readsPosition ? WaveglassShading.position(x: position.x, y: position.y) : 0
                let coverage: Double = WaveglassShading.clueCoverage(kind: grid.kind, position: position, normal: unit)
                let clued: SIMD3<Double> = WaveglassShading.color(class: grid.partClass, normal: unit,
                                                                  toViewer: toViewer, look: look,
                                                                  palette: states.palette, rho: rho,
                                                                  solved: states.solved, position: place,
                                                                  variety: states.variety, beat: 0,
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
        let kindText: String = grid.kind.map { "\($0)" } ?? "none"
        print("PROBE guide-clue-parity \(grid.name) max=\(worst) program=\(grid.program) class=\(grid.partClass) "
              + "kind=\(kindText) compared=\(compared) skipped=\(skipped) darkened=\(darkened)")
        if grid.kind != nil {
            #expect(darkened > 0, "\(grid.name): the clue covers some pixel of the twin")
        } else {
            #expect(darkened == 0, "\(grid.name): a part without a mark is never darkened")
        }
        #expect(skipped * 10 < compared, "\(grid.name): \(skipped) edge pixels skipped of \(compared)")
        #expect(worst <= toleranceBytes, "\(grid.name): max error \(worst)/255")
        return (true, darkened > 0)
    }

    // MARK: - Level list (US2)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let progress: PolarProgress = PolarProgress.fresh
        let list: PolarLevelList = PolarLevelList(progress: progress)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only pw-001: \(locked) locked")

        let log: PolarGuideLog = PolarGuideLog()
        let view: PolarWaveglassLevelListView = PolarWaveglassLevelListView(list: list, progress: progress)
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
        #expect(view.accessibilityIdentifier == "pw.levels", "list identifier: \(view.accessibilityIdentifier ?? "")")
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
        #expect(view.identifier(number: 23) == "pw.level.023", "identifier form: \(view.identifier(number: 23))")
        let label23: String = view.cell(id: "pw-023")?.accessibilityLabel ?? ""
        #expect(label23.hasPrefix("Level 23, band 2, "), "level 23 label: \(label23)")

        let first = list.entries[0]
        let second = list.entries[1]
        #expect(first.id == "pw-001" && second.id == "pw-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["pw-001"], "the open cell reports its id: \(log.opened)")
        #expect(log.refusalTexts.isEmpty, "the open cell is not refused")
        view.select(second.id)
        #expect(log.lockedPrevious == [1], "the locked cell reports locked(previous: 1): \(log.lockedPrevious)")
        #expect(log.otherRefusals == 0, "no other refusal kind")
        #expect(log.opened == ["pw-001"], "the locked cell opens nothing")
        let text: String = log.refusalTexts.first ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")

        let solved: PolarProgress = progress.recordSolve("pw-001", unaided: true)
        let solvedList: PolarLevelList = PolarLevelList(progress: solved)
        view.update(solvedList, progress: solved)
        view.layoutIfNeeded()
        let solvedLabel: String = solvedList.entries[0].accessibilityLabel
        #expect(view.cell(id: "pw-001")?.accessibilityLabel == solvedLabel, "updated label: \(solvedLabel)")
        view.select(second.id)
        #expect(log.opened == ["pw-001", "pw-002"], "pw-002 opens after pw-001 is solved: \(log.opened)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" level23=\"\(label23)\" solved=\"\(solvedLabel)\"")
    }

    // MARK: - Guide panel (US1, US3)

    @Test func guideViewAnnouncesAndReplacesFeedback() throws {
        let log: PolarGuideLog = PolarGuideLog()
        let view: PolarWaveglassGuideView = PolarWaveglassGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        #expect(view.identifierPrefix == "pw", "the panel prefix: \(view.identifierPrefix)")
        #expect(view.accessibilityIdentifier == "pw.guide", "panel identifier: \(view.accessibilityIdentifier ?? "")")
        #expect(view.label.accessibilityIdentifier == "pw.guide.text", "text identifier")
        #expect(view.hintButton.accessibilityIdentifier == "pw.guide.hint", "hint button identifier")
        #expect(view.acknowledgeButton.accessibilityIdentifier == "pw.guide.acknowledge", "acknowledge identifier")

        let instruction: String = PolarTutorial.text(stepID: "turn")
        let firstSentence: String = PolarGuideFeedback.hintSentence(.unsolvable)
        let secondSentence: String = PolarGuideFeedback.hintSentence(.ready)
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
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.fallbackID, in: curriculum)
        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(
            entry, setting: entry.level.startSetting)
        drawing.setClues(true)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let fallbackActive: Bool = drawing.fallbackReason != nil
        #expect(fallbackActive, "the forced failure draws the flat fallback")
        #expect(host.lastError == nil, "the host keeps presenting")
        PolarWaveglassLitStillTests.finish(host, "fallback note")

        let notice: String? = PolarComfortMapping.notice(cluesOn: true, fallbackActive: fallbackActive)
        #expect(notice == PolarComfortMapping.fallbackNotice, "clues on under the fallback: \(notice ?? "nil")")
        #expect(PolarComfortMapping.fallbackNotice == "Iris marks need the full renderer.", "the notice text")
        #expect(PolarComfortMapping.notice(comfort: Self.comfort(clues: true), fallbackActive: fallbackActive)
                == notice, "the comfort form agrees")
        let offNotice: String? = PolarComfortMapping.notice(cluesOn: false, fallbackActive: true)
        #expect(offNotice == nil, "clues off: no note")
        #expect(PolarComfortMapping.notice(cluesOn: true, fallbackActive: false) == nil, "lit path: no note")

        let log: PolarGuideLog = PolarGuideLog()
        let panel: PolarWaveglassGuideView = PolarWaveglassGuideView()
        panel.announcer = { (text: String) in log.announcements.append(text) }
        panel.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        panel.show(instruction: PolarTutorial.text(stepID: "turn"), card: nil, feedback: nil)
        #expect(panel.noteLabel.isHidden, "no note before the fallback")
        let before: Int = log.announcements.count
        panel.note = notice
        panel.layoutIfNeeded()
        #expect(panel.noteLabel.accessibilityIdentifier == "pw.guide.note", "note identifier")
        #expect(!panel.noteLabel.isHidden, "the note is shown under the fallback")
        #expect(panel.noteLabel.text == PolarComfortMapping.fallbackNotice, "the note text")
        #expect(log.announcements.count == before + 1, "the note is announced once")
        panel.note = notice
        #expect(log.announcements.count == before + 1, "an unchanged note is not announced again")
        panel.note = offNotice
        #expect(panel.noteLabel.isHidden, "clues off hide the note")
        print("PROBE guide-note fallback=\(fallbackActive) note=\"\(notice ?? "nil")\" "
              + "announcements=\(log.announcements.count) reason=\"\(drawing.fallbackReason ?? "nil")\"")
    }

    // MARK: - Clue parity (SC-005, research D9)

    @Test func clueShadingMatchesTheTwin() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let classes: [Int] = [PolarWaveglassShaders.shardsClueProgram, PolarWaveglassShaders.gatesClueProgram,
                              PolarWaveglassShaders.rimClueProgram]
        #expect(classes == [11, 12, 13], "the clue classes are 11 … 13: \(classes)")
        #expect(PolarWaveglassShaders.cluePrograms == Array(11...16), "the clue variants are 11 … 16")
        for program in PolarWaveglassShaders.cluePrograms {
            let source: String = PolarWaveglassShaders.fragment(program: program)
            #expect(source.contains("#define PW_CLUE") && source.contains("vc_clueSurface("),
                    "program \(program) defines PW_CLUE and draws the shared clue")
        }
        for program in 0...10 {
            #expect(!PolarWaveglassShaders.fragment(program: program).contains("PW_CLUE"),
                    "program \(program) carries no clue text")
        }

        let look: WaveglassLook = try PolarWaveglassLitStillTests.look(0)
        let contrast = try Self.contrastCase(Self.contrastID, in: curriculum)
        // R03-G09-07 T-R03G0907-031 (SC-005): pw-002 at its contrast setting brings the misplaced bead.
        let misplaced = try Self.contrastCase("pw-002", in: curriculum)
        let started: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.startID, in: curriculum)
        let cases: [(entry: PolarCurriculumEntry, setting: PolarSetting)] = [
            (entry: misplaced.entry, setting: misplaced.setting),
            (entry: contrast.entry, setting: contrast.setting),
            (entry: started, setting: started.level.startSetting),
        ]
        var programsSeen: Set<Int> = []
        var kindsSeen: [PolarClueKind] = []
        var gridCount: Int = 0
        for item in cases {
            let level: PolarWaveglassLevel = item.entry.level
            let snapshot: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(level, setting: item.setting,
                                                                                      tier: 0)
            let states: WaveglassStateUniforms = WaveglassStateUniforms(
                snapshot: snapshot, level: level, palette: PolarWaveglassLitStillTests.palette(item.entry),
                variety: try PolarWaveglassLitStillTests.variety(item.entry))
            let counts: (crests: Int, gates: Int, shards: Int) = PolarWaveglassLitDrawing.counts(snapshot)
            let grids: [PolarClueGrid] = Self.clueGrids(level: level, snapshot: snapshot, states: states)
            print("PROBE guide-clue-level \(level.id) judgement=\(snapshot.judgement) grids=\(grids.count) "
                  + "crests=\(counts.crests) gates=\(counts.gates) shards=\(counts.shards)")
            for grid in grids {
                programsSeen.insert(grid.program)
                if let kind = grid.kind, !kindsSeen.contains(kind) { kindsSeen.append(kind) }
                let result: (compared: Bool, darkened: Bool) = try Self.compareGrid(grid, look: look, states: states,
                                                                                    counts: counts)
                if result.compared { gridCount += 1 }
            }
        }
        #expect(programsSeen == Set(classes), "shards, gates and rim each have grids: \(programsSeen.sorted())")
        #expect(Set(kindsSeen) == Set(Self.allKinds), "the grids cover every clue kind (SC-005): \(kindsSeen)")
        var unsettled: Int = 0
        for kind in kindsSeen where kind != .beadHeld && kind != .gateHolds && kind != .shardClear { unsettled += 1 }
        #expect(unsettled > 0, "the contrast setting gives an unsettled kind: \(kindsSeen)")
        print("PROBE guide-clue-parity-summary grids=\(gridCount) kinds=\(kindsSeen.count) unsettled=\(unsettled)")
    }

    // MARK: - Clues off (FR-008, research D9)

    @Test func cluesOffLeaveTheFrameUnchanged() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let contrast = try Self.contrastCase(Self.contrastID, in: curriculum)
        let plainDrawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(contrast.entry,
                                                                                            setting: contrast.setting)
        plainDrawing.setBeat(0)
        let plainHost: RenderHost = try RenderHost(scene: plainDrawing)
        let untouched: StillImage = try plainHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        PolarWaveglassLitStillTests.finish(plainHost, "clues-off plain")

        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(contrast.entry,
                                                                                       setting: contrast.setting)
        drawing.setBeat(0)
        drawing.setClues(false)
        let host: RenderHost = try RenderHost(scene: drawing)
        let off: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(true)
        let on: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var clueParts: Int = 0
        var wrongOn: [String] = []
        for part in drawing.snapshot.parts {
            let wanted: Int = PolarWaveglassShaders.clueVariant(of: PolarWaveglassShaders.program(of: part.kind))
            let built: Int? = drawing.programClass(part.kind, part.index)
            if built != wanted { wrongOn.append("\(part.kind) \(part.index): \(built.map { "\($0)" } ?? "nil")") }
            if PolarWaveglassShaders.isClueVariant(wanted) { clueParts += 1 }
        }
        drawing.setClues(false)
        let offAgain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var wrongOff: [String] = []
        for part in drawing.snapshot.parts {
            let built: Int? = drawing.programClass(part.kind, part.index)
            if built != PolarWaveglassShaders.program(of: part.kind) { wrongOff.append("\(part.kind) \(part.index)") }
        }
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        PolarWaveglassLitStillTests.finish(host, "clues-off")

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
        print("PROBE guide-clues-off \(Self.contrastID) judgement=\(drawing.snapshot.judgement) "
              + "equal=\(off == untouched) restored=\(offAgain == untouched) changed=\(changed) brighter=\(brighter) "
              + "clueParts=\(clueParts) wrongOn=\(wrongOn.count) wrongOff=\(wrongOff.count)")
        #expect(off == untouched, "setClues(false) leaves the frame bit-identical")
        #expect(offAgain == untouched, "switching clues off again restores the frame")
        #expect(on != untouched, "clues on change the frame")
        #expect(clueParts > 0, "the level has clued parts")
        #expect(wrongOn.isEmpty, "clues on: shards 11, gates 12, rim 13, others unchanged: \(wrongOn)")
        #expect(wrongOff.isEmpty, "clues off: every part in its base class: \(wrongOff)")
    }

    // MARK: - Reduce Motion (SC-006)

    @Test func reduceMotionHoldsTheFrame() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.motionID, in: curriculum)
        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry)
        let scene: EffectScene = try PolarWaveglassLitStillTests.glowing(drawing, entry: entry, tier: 0)
        drawing.setClues(true)
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = PolarWaveglassLitStillTests.flashSize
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
        PolarWaveglassLitStillTests.finish(host, "reduce-motion")
        print("PROBE guide-motion \(entry.level.id) equal=\(first == second) animated=\(first != moving) "
              + "beats=\(Self.halfSecondBeats)")
        #expect(first == second, "Reduce Motion: frames 0.5 s apart are byte-equal")
        #expect(first != moving, "without Reduce Motion the shimmer moves")
    }

    // MARK: - Reduced glow graph (FR-010)

    @Test func reducedGraphIsTheSharedOne() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.motionID, in: curriculum)
        let varieties: [WaveglassVariety] = [.neutral, try PolarWaveglassLitStillTests.variety(entry)]
        var line: String = "PROBE guide-graph"
        for tier in 0...3 {
            let look: WaveglassLook = try PolarWaveglassLitStillTests.look(tier)
            for (slot, variety) in varieties.enumerated() {
                let graph: EffectGraphDescription = PolarWaveglassLitDrawing.graph(look: look, variety: variety,
                                                                                   reduceFlashing: true)
                if let glow = PolarWaveglassLitDrawing.glow(of: look, variety: variety) {
                    let shared: EffectGraphDescription = glow.graph(reduceFlashing: true)
                    #expect(graph == shared, "tier \(tier) variety \(slot): the drawing's graph is the shared one")
                    let table: EffectGraphDescription? = WaveglassLookTable.standard.glowGraph(
                        tier: tier, reduceFlashing: true, variety: variety)
                    #expect(table == graph, "tier \(tier) variety \(slot): the look table gives the same graph")
                    var ids: [String] = []
                    for pass in graph.passes { ids.append(pass.id) }
                    #expect(ids.contains(GlowSetting.flashLimitPassID),
                            "tier \(tier) variety \(slot): the flash limit runs: \(ids)")
                    if slot == 0 { line += " tier\(tier)=\(ids.joined(separator: ","))" }
                } else {
                    #expect(look.glow == nil, "tier \(tier): no scaled glow only without a glow")
                    #expect(graph == PolarWaveglassLitDrawing.passThroughGraph,
                            "tier \(tier) variety \(slot): no glow, pass-through")
                    if slot == 0 { line += " tier\(tier)=pass-through" }
                }
            }
        }
        print(line)
    }

    // MARK: - Progress digest (SC-007)

    @Test func progressDigestMatchesTheHost() {
        // The 6 progresses of the fixture, in fixture order, built by the shared operations (the Prism form).
        var progresses: [(name: String, progress: PolarProgress)] = []
        progresses.append((name: "fresh", progress: PolarProgress.fresh))

        // "first-solve": pw-001 opened and solved unaided, tutorial at step 2.
        let first: PolarProgress = Self.openAndSolve(PolarProgress.fresh, Self.id(1), unaided: true)
        progresses.append((name: "first-solve", progress: first.setTutorialStep(2)))

        // "chain-1-5": pw-001 … pw-005 solved (pw-002 and pw-004 unaided), pw-006 opened, tutorial finished.
        var chain: PolarProgress = PolarProgress.fresh
        for n in 1...5 { chain = Self.openAndSolve(chain, Self.id(n), unaided: n == 2 || n == 4) }
        switch chain.open(Self.id(6)) {
        case .success(let opened): chain = opened
        case .failure(let refusal): Issue.record("pw-006 refused: \(refusal)")
        }
        progresses.append((name: "chain-1-5", progress: chain.setTutorialStep(4)))

        // "band1-skip-card": pw-001 … pw-010 and pw-021 (unaided), its card seen.
        var skip: PolarProgress = PolarProgress.fresh
        for n in 1...10 { skip = Self.openAndSolve(skip, Self.id(n), unaided: false) }
        skip = Self.openAndSolve(skip, Self.id(21), unaided: true)
        progresses.append((name: "band1-skip-card", progress: skip.markCardSeen(Self.id(21)).setTutorialStep(4)))

        // "band4-skip": 10 levels of each of bands 1 … 4 and pw-081 (pw-061 and pw-081 unaided), the cards of the
        // four band openers seen.
        var band4: [Int] = []
        for start in [1, 21, 41, 61] {
            for n in start..<(start + 10) { band4.append(n) }
        }
        band4.append(81)
        var bands: PolarProgress = PolarProgress.fresh
        for n in band4 { bands = Self.openAndSolve(bands, Self.id(n), unaided: n == 61 || n == 81) }
        for n in [21, 41, 61, 81] { bands = bands.markCardSeen(Self.id(n)) }
        progresses.append((name: "band4-skip", progress: bands.setTutorialStep(4)))

        // "all-100": every level solved in order (unaided unless the number is a multiple of 3), the 8 cards seen.
        var all: PolarProgress = PolarProgress.fresh
        for n in 1...100 { all = Self.openAndSolve(all, Self.id(n), unaided: n % 3 != 0) }
        for card in PolarLevelRules.cardIDs { all = all.markCardSeen(card) }
        progresses.append((name: "all-100", progress: all.setTutorialStep(4)))

        // Three canonical texts of the fixture, compared literally.
        let freshText: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let firstText: String = "{\"cards\":[],\"last\":\"pw-001\",\"schema\":1,\"solved\":[\"pw-001\"],"
            + "\"tutorialStep\":2,\"unaided\":[\"pw-001\"]}"
        let chainText: String = "{\"cards\":[],\"last\":\"pw-006\",\"schema\":1,\"solved\":[\"pw-001\",\"pw-002\","
            + "\"pw-003\",\"pw-004\",\"pw-005\"],\"tutorialStep\":4,\"unaided\":[\"pw-002\",\"pw-004\"]}"
        #expect(progresses.count == 6, "6 fixture progresses")
        let literal: [String] = [freshText, firstText, chainText]
        for index in 0..<min(literal.count, progresses.count) {
            #expect(progresses[index].progress.encoded() == Data(literal[index].utf8),
                    "\(progresses[index].name): the fixture's canonical bytes")
        }
        #expect(Self.id(23) == "pw-023", "the id form: \(Self.id(23))")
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
    static func clueStill(_ entry: PolarCurriculumEntry, setting: PolarSetting, folder: String?) throws -> String {
        let id: String = entry.level.id
        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry, setting: setting)
        let scene: EffectScene = try PolarWaveglassLitStillTests.glowing(drawing, entry: entry, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        drawing.setClues(true)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        let judgement: String = drawing.snapshot.judgement
        #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
        PolarWaveglassLitStillTests.finish(host, "clue still \(id)")

        let grey: StillImage = greyscale(image)
        let greyPlain: StillImage = greyscale(plain)
        var changed: Int = 0
        for p in 0..<(grey.width * grey.height) where grey.rgba[p * 4] != greyPlain.rgba[p * 4] {
            changed += 1
        }
        print("PROBE guide-grey \(id) judgement=\(judgement) changed=\(changed) "
              + "gates=\(entry.level.gates.count) shards=\(entry.level.shards.count)")
        #expect(changed > 0, "\(id): the clues show in greyscale")
        return try publish(image, name: "\(id)-clues", folder: folder)
    }

    @Test func guideStills() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let folder: String? = Self.stillsFolder
        var digests: Set<String> = []

        // The seven marks are pairwise distinct (clarification 1).
        var mismatches: Int = 0
        for a in Self.allKinds {
            for b in Self.allKinds where (PolarClueSet.mark(a) == PolarClueSet.mark(b)) != (a == b) {
                mismatches += 1
            }
        }
        #expect(mismatches == 0, "equal marks exactly for equal kinds (\(mismatches) mismatches)")

        // pw-002 and pw-022 at their catalog contrast settings, then pw-082 at its start.
        for id in Self.contrastStillIDs {
            let contrast = try Self.contrastCase(id, in: curriculum)
            digests.insert(try Self.clueStill(contrast.entry, setting: contrast.setting, folder: folder))
        }
        let started: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.startID, in: curriculum)
        digests.insert(try Self.clueStill(started, setting: started.level.startSetting, folder: folder))
        #expect(digests.count == Self.contrastStillIDs.count + 1, "the three clue stills differ")

        // The Reduce Flashing celebration end frame of pw-001 at its target.
        let celebrated: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.celebrationID,
                                                                                     in: curriculum)
        let calmDrawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(celebrated,
                                                                                           reduceFlashing: true)
        let calm: EffectScene = try PolarWaveglassLitStillTests.glowing(calmDrawing, entry: celebrated, tier: 0,
                                                                        reduceFlashing: true)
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
        PolarWaveglassLitStillTests.finish(calmHost, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        try Self.publish(end, name: "\(Self.celebrationID)-celebration-reduced", folder: folder)

        // The first view of pw-082 at 390 × 844 (FR-009, SC-008): the start setting the level opens with.
        let framed: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.portraitID, in: curriculum)
        let start: PolarSetting = framed.level.startSetting
        let snapshot: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(framed.level, setting: start,
                                                                                  tier: 0)
        let aspect: Double = Double(Self.portraitWidth) / Double(Self.portraitHeight)
        let interaction: PolarWaveglassInteraction = PolarWaveglassInteraction(level: framed.level, snapshot: snapshot,
                                                                               settings: .standard, aspect: aspect)
        let camera: OrbitCamera = interaction.camera
        let square: OrbitCamera = PolarWaveglassSceneCompiler.camera(snapshot)
        #expect(camera.distance >= square.distance, "the portrait first view stands no nearer than the square one")
        let matrix: Mat4 = camera.viewProjection(aspect: aspect)
        var vertices: [PolarPartKind: Int] = [:]
        var outside: [PolarPartKind: Int] = [:]
        let checked: [PolarPartKind] = [.rim, .gates, .lens]
        for part in snapshot.parts where checked.contains(part.kind) {
            for point in part.mesh.positions {
                let clip: Vec4 = matrix * Vec4(point, 1)
                let inside: Bool = clip.w > 1e-9 && abs(clip.x / clip.w) <= 1 && abs(clip.y / clip.w) <= 1
                vertices[part.kind, default: 0] += 1
                if !inside { outside[part.kind, default: 0] += 1 }
            }
        }
        var counts: String = ""
        for kind in checked {
            counts += " \(kind)Vertices=\(vertices[kind] ?? 0) \(kind)Outside=\(outside[kind] ?? 0)"
        }
        print("PROBE guide-portrait \(Self.portraitID) distance=\(camera.distance) square=\(square.distance)\(counts)")
        for kind in checked {
            #expect((vertices[kind] ?? 0) > 0, "\(Self.portraitID) has \(kind) vertices")
            #expect((outside[kind] ?? 0) == 0,
                    "every \(kind) vertex is inside the portrait first view (\(outside[kind] ?? 0) outside)")
        }
        let portraitDrawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(framed, setting: start)
        let portrait: EffectScene = try PolarWaveglassLitStillTests.glowing(portraitDrawing, entry: framed, tier: 0)
        portraitDrawing.camera = camera
        portraitDrawing.setBeat(0)
        let portraitHost: RenderHost = try RenderHost(scene: portrait)
        let tall: StillImage = try portraitHost.renderOffscreen(width: Self.portraitWidth,
                                                                height: Self.portraitHeight, time: 0)
        #expect(portraitDrawing.fallbackReason == nil, "portrait: \(portraitDrawing.fallbackReason ?? "")")
        #expect(portrait.lastError == nil, "portrait: \(String(describing: portrait.lastError))")
        PolarWaveglassLitStillTests.finish(portraitHost, "portrait still")
        #expect(tall.width == Self.portraitWidth && tall.height == Self.portraitHeight, "portrait size")
        try Self.publish(tall, name: "\(Self.portraitID)-portrait", folder: folder)
    }
}
#endif
