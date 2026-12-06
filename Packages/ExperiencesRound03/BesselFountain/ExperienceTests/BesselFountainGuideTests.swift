// BesselFountainGuideTests — feature R03-G07-07 T-R03G0707-021 (agent G) (SC-R03G0707-005, SC-R03G0707-006,
// SC-R03G0707-007, SC-R03G0707-008; US2, US4, US5; research D4, D8, D9, D10; contracts/guide.md
// §BesselFountainExperience (iOS)). Simulator tests of the Fountain guide views, the state clues of the lit drawing,
// the calm visuals and the portrait first view, modelled on Gradient Locksmith's R03-G06-07 guide tests (one frame
// per check):
//   - levelListShowsEveryLevelAndRefusesLocked (US2): `BesselFountainLevelListView` (the shared `LevelListView` over
//     `FountainLevelRules`) of a fresh `FountainProgress` holds 100 cells labelled with the `FountainLevelList`
//     entries' labels ("Level 23, band 2, …") and identified "bf.level.001" … "bf.level.100"; bf-001 reports
//     `onOpen("bf-001")`, the locked bf-002 reports `locked(previous: 1)`; after solving bf-001 unaided bf-002 opens.
//     Prints `PROBE guide-view …`.
//   - guideViewAnnouncesAndReplacesFeedback (US1, US3): `BesselFountainGuideView()` (prefix "bf") announces the
//     instruction and each new sentence once; a newer sentence replaces the older one. Prints `PROBE guide-feedback …`.
//   - fallbackNoteShowsUnderTheUnlitFallback (edge case "Clue on the unlit fallback"): a lit drawing forced to fall
//     back to the flat drawing with clues on gives `FountainComfortMapping.notice(cluesOn: true, fallbackActive:
//     true)` = `fallbackNotice` ("Crown marks need the full renderer."), shown once in the panel's note
//     ("bf.guide.note"); clues off or the lit path give nil and hide it. Prints `PROBE guide-note …`.
//   - clueShadingMatchesTheTwin (SC-005; research D4, D9): the production clue fragments (`crownsClueProgram` 10 for
//     the crowns, `lidsClueProgram` 11 for the lid slabs) drawn full-screen by a test vertex stage whose varyings are
//     linear in the screen position, bound with the flags `FountainStateUniforms(level:setting:)` and the crown sides
//     `FountainClueUniforms(level:setting:)` of bf-022 (and bf-042, whose crowns lie below and above) at their start
//     and target settings: one grid per distinct (role, clue state, part class) of `FountainClueSet.crownStates` and
//     `FountainClueSet.slabStates`, plus a crown and a slab of code 0 (no clue). Every pixel is within 2/255 of
//     `FountainShading.color(class: …, clueCoverage: FountainShading.clueCoverage(class, position: world, normal: n̂,
//     state:))`; pixels within 1 % of a clue-cell edge (where `fract` wraps) are skipped and counted. Prints
//     `PROBE guide-clue-parity <case> max=<n> …`.
//   - cluesOffLeaveTheFrameUnchanged (FR-008; research D9): bf-022 lit at its start with `setClues(false)` equals the
//     frame of a drawing that never had `setClues` byte for byte; clues on change it and publish the crowns in class
//     10 and the lids in class 11; off again restores the frame and classes 3 and 4. Prints `PROBE guide-clues-off …`.
//   - reduceMotionHoldsTheFrame (SC-006): under `setReduceMotion(true)` the frames of bf-081 with clues on at beats
//     0 and 30 (0.5 s at 60 Hz) are byte-equal; without it they differ (the ripple). Prints `PROBE guide-motion …`.
//   - reducedGraphIsTheSharedOne (FR-010): `BesselFountainLitDrawing.graph(look:reduceFlashing: true)` equals the
//     look's `GlowSetting.graph(reduceFlashing: true)` at every tier with glow (pass-through without) and holds the
//     flash-limit pass. Prints `PROBE guide-graph …`.
//   - progressDigestMatchesTheHost (SC-007): the 6 fixture progresses of `CoreTests/Fixtures/progress-fixtures.json`
//     (a CoreTests resource, so rebuilt here by the shared operations in the Locksmith form), their canonical
//     encodings' SHA-256 and the combined digest (SHA-256 of the 6 hex digests joined by "\n", the host test's form)
//     printed as `PROBE progress-digest <hex>`; the lead compares it with the host run.
//   - guideStills (SC-005, SC-006, SC-008; research D10): the clue frames of bf-022, bf-042 and bf-081 (glowing
//     scene, tier 0, start settings, beat 0, 256 × 256 px, clues on; their greyscale differs from the clues-off
//     frame), the Reduce Flashing celebration end frame of bf-001 at its target (`setCelebration(factor:)` with the
//     reduced curve's end, 1.25) and the first view of bf-082 at 390 × 844 (start setting, the camera of
//     `BesselFountainInteraction(…, aspect: 390 / 844)`, every crowns vertex inside the view). The five marks are
//     pairwise distinct and no lid mark equals a crown mark.
// Every still prints `PROBE guide-still <name> sha256=<hex>` of its PNG bytes; only when `VC_WRITE_STILLS` names a
// folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`) is it written there as <name>.png (bf-022-clues,
// bf-042-clues, bf-081-clues, bf-001-celebration-reduced, bf-082-portrait; the lead copies them to
// docs/apps/bessel-fountain/stills-guide/<runtime>/). Every host is destroyed with no leaked GPU object. No wall-clock
// assertion. Explicit types, plain loops.
#if os(iOS)
import BesselFountainCore
import CVisualCoreGL
import Foundation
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
@testable import BesselFountainExperience
@testable import BesselFountainScene

/// Records what the Fountain guide views report through their closures (test only).
@MainActor final class FountainGuideLog {
    var opened: [String] = []
    var refusalTexts: [String] = []
    var lockedPrevious: [Int] = []
    var otherRefusals: Int = 0
    var announcements: [String] = []
}

/// One clue parity grid (test only): the program class drawn, the part class and clue state the twin shades (nil: no
/// clue), the code's uv.x, the clue cell written, the crown and slab flags and the crown sides bound, and whether the
/// twin's clue must darken some pixel.
struct FountainClueGrid: Sendable {
    let name: String
    let program: Int
    let partClass: FountainPartClass
    let state: FountainClueState?
    let uvx: Double
    let cell: Double
    let crowns: [Float]
    let lids: [Float]
    let crownSides: [Float]
    let clued: Bool
}

/// A production clue fragment drawn full-screen with varyings linear in the screen position (test only): s = NDC xy,
/// `v_world` = (s · span + offset.xy, offset.z), `v_normal` = (0.6 s, 1), `v_toViewer` = (0.25 sx, −0.2 sy, 1),
/// `v_uv` = (uvx, 0). Binds the look, beat 0, the celebration factor 1, the grid's flags and crown sides and the clue
/// uniforms through `BesselFountainShaders.setClue` with the grid's cell.
@MainActor final class BesselFountainClueGridScene: RenderScene {
    let look: FountainLook
    let grid: FountainClueGrid
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: FountainLook, grid: FountainClueGrid, span: Double, offset: SIMD3<Double>) {
        self.look = look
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
        let fragment: String = BesselFountainShaders.fragment(program: grid.program)
        do {
            program = try context.resources.program(vertex: vertex, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "bf-clue-grid.vert",
                                                    fragmentName: "bf-clue-grid-\(grid.name).frag")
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
        BesselFountainShaders.setLookUniforms(program, look: look)
        BesselFountainShaders.setBeat(program, beat: 0, look: look)
        BesselFountainShaders.setReach(program, reach: 1)
        BesselFountainShaders.setCelebration(program, look: look, factor: 1)
        BesselFountainShaders.setCrowns(program, flags: grid.crowns)
        BesselFountainShaders.setLids(program, flags: grid.lids)
        BesselFountainShaders.setClue(program, cell: grid.cell)
        BesselFountainShaders.setCrownSides(program, sides: grid.crownSides)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct BesselFountainGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level of the parity and clues-off checks (every crown reached and a lid touched at its start).
    static let clueID: String = "bf-022"
    /// The second parity level (crowns below and above at its start).
    static let sideID: String = "bf-042"
    /// The levels drawn as clue stills, each at its start (research D10).
    static let clueStillIDs: [String] = ["bf-022", "bf-042", "bf-081"]
    /// The level of the Reduce Motion pair (the widest basin, as the lit still tests use).
    static let motionID: String = "bf-081"
    /// The level drawn as the celebration still, at its target.
    static let celebrationID: String = "bf-001"
    /// The level drawn as the portrait first-view still (research D10).
    static let portraitID: String = "bf-082"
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

    /// The id "bf-NNN" of level `number`.
    static func id(_ number: Int) -> String {
        FountainProgress.id(of: number)
    }

    /// `progress` with level `id` opened (which sets `last`) and solved, `unaided` as given; the progress unchanged
    /// (and an issue) when the level is locked.
    static func openAndSolve(_ progress: FountainProgress, _ id: String, unaided: Bool) -> FountainProgress {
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

    /// The clue parity grids of `entries` at their start and target settings: one per distinct (role, state, part
    /// class) of the crowns (code c + 1 at `FountainPartCodes.crownScale`, class crownPassed while its flag is set)
    /// and of the slabs (code s + 1 at `pieceScale`, class lidTouched while its flag is set), then a crown and a slab
    /// of code 0 (dim and clear, no clue) at the first entry's start.
    static func clueGrids(_ entries: [FountainCurriculumEntry]) -> [FountainClueGrid] {
        var grids: [FountainClueGrid] = []
        var seen: Set<String> = []
        for entry in entries {
            let level: BesselFountainLevel = entry.level
            for (tag, setting) in [("start", level.startSetting), ("target", entry.target)] {
                let flags: FountainStateUniforms = FountainStateUniforms(level: level, setting: setting)
                let sides: [Float] = FountainClueUniforms(level: level, setting: setting).crownSide
                let crownStates: [FountainClueState] = FountainClueSet.crownStates(level: level, setting: setting)
                for (crown, state) in crownStates.enumerated() {
                    let passed: Bool = crown < flags.crowns.count && flags.crowns[crown] > 0.5
                    let partClass: FountainPartClass = passed ? .crownPassed : .crownDim
                    guard seen.insert("crown \(state) \(partClass)").inserted else { continue }
                    grids.append(FountainClueGrid(name: "\(level.id)-\(tag)-crown\(crown)-\(state)",
                                                  program: BesselFountainShaders.crownsClueProgram,
                                                  partClass: partClass, state: state,
                                                  uvx: uvx(code: crown + 1, scale: FountainPartCodes.crownScale),
                                                  cell: FountainClueSet.crownCell, crowns: flags.crowns,
                                                  lids: flags.lids, crownSides: sides, clued: true))
                }
                let slabStates: [FountainClueState] = FountainClueSet.slabStates(level: level, setting: setting)
                for (slab, state) in slabStates.enumerated() {
                    let partClass: FountainPartClass = state == .lidTouched ? .lidTouched : .lidClear
                    guard seen.insert("slab \(state) \(partClass)").inserted else { continue }
                    grids.append(FountainClueGrid(name: "\(level.id)-\(tag)-slab\(slab)-\(state)",
                                                  program: BesselFountainShaders.lidsClueProgram,
                                                  partClass: partClass, state: state,
                                                  uvx: uvx(code: slab + 1, scale: FountainPartCodes.pieceScale),
                                                  cell: FountainClueSet.slabCell, crowns: flags.crowns,
                                                  lids: flags.lids, crownSides: sides, clued: true))
                }
            }
        }
        if let first = entries.first {
            let level: BesselFountainLevel = first.level
            let flags: FountainStateUniforms = FountainStateUniforms(level: level, setting: level.startSetting)
            let sides: [Float] = FountainClueUniforms(level: level, setting: level.startSetting).crownSide
            grids.append(FountainClueGrid(name: "crown-code0", program: BesselFountainShaders.crownsClueProgram,
                                          partClass: .crownDim, state: nil, uvx: 0,
                                          cell: FountainClueSet.crownCell, crowns: flags.crowns, lids: flags.lids,
                                          crownSides: sides, clued: false))
            grids.append(FountainClueGrid(name: "slab-code0", program: BesselFountainShaders.lidsClueProgram,
                                          partClass: .lidClear, state: nil, uvx: 0, cell: FountainClueSet.slabCell,
                                          crowns: flags.crowns, lids: flags.lids, crownSides: sides, clued: false))
        }
        return grids
    }

    // MARK: - Level list (US2)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let progress: FountainProgress = FountainProgress.fresh
        let list: FountainLevelList = FountainLevelList(progress: progress)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only bf-001: \(locked) locked")

        let log: FountainGuideLog = FountainGuideLog()
        let view: BesselFountainLevelListView = BesselFountainLevelListView(list: list, progress: progress)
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
        #expect(view.accessibilityIdentifier == "bf.levels", "list identifier: \(view.accessibilityIdentifier ?? "")")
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
        #expect(view.identifier(number: 23) == "bf.level.023", "identifier form: \(view.identifier(number: 23))")
        let label23: String = view.cell(id: "bf-023")?.accessibilityLabel ?? ""
        #expect(label23.hasPrefix("Level 23, band 2, "), "level 23 label: \(label23)")

        let first = list.entries[0]
        let second = list.entries[1]
        #expect(first.id == "bf-001" && second.id == "bf-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["bf-001"], "the open cell reports its id: \(log.opened)")
        #expect(log.refusalTexts.isEmpty, "the open cell is not refused")
        view.select(second.id)
        #expect(log.lockedPrevious == [1], "the locked cell reports locked(previous: 1): \(log.lockedPrevious)")
        #expect(log.otherRefusals == 0, "no other refusal kind")
        #expect(log.opened == ["bf-001"], "the locked cell opens nothing")
        let text: String = log.refusalTexts.first ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")

        let solved: FountainProgress = progress.recordSolve("bf-001", unaided: true)
        let solvedList: FountainLevelList = FountainLevelList(progress: solved)
        view.update(solvedList, progress: solved)
        view.layoutIfNeeded()
        let solvedLabel: String = solvedList.entries[0].accessibilityLabel
        #expect(view.cell(id: "bf-001")?.accessibilityLabel == solvedLabel, "updated label: \(solvedLabel)")
        view.select(second.id)
        #expect(log.opened == ["bf-001", "bf-002"], "bf-002 opens after bf-001 is solved: \(log.opened)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" level23=\"\(label23)\" solved=\"\(solvedLabel)\"")
    }

    // MARK: - Guide panel (US1, US3)

    @Test func guideViewAnnouncesAndReplacesFeedback() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.celebrationID, in: curriculum)
        let log: FountainGuideLog = FountainGuideLog()
        let view: BesselFountainGuideView = BesselFountainGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        #expect(view.identifierPrefix == "bf", "the panel prefix: \(view.identifierPrefix)")
        #expect(view.accessibilityIdentifier == "bf.guide", "panel identifier: \(view.accessibilityIdentifier ?? "")")
        #expect(view.label.accessibilityIdentifier == "bf.guide.text", "text identifier")
        #expect(view.hintButton.accessibilityIdentifier == "bf.guide.hint", "hint button identifier")
        #expect(view.acknowledgeButton.accessibilityIdentifier == "bf.guide.acknowledge", "acknowledge identifier")

        let instruction: String = FountainTutorial.text(stepID: "step")
        let firstSentence: String = FountainGuideFeedback.hintSentence(.unsolvable, level: entry.level)
        let secondSentence: String = FountainGuideFeedback.hintSentence(.ready, level: entry.level)
        #expect(!instruction.isEmpty, "the tutorial has a step step")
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
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.clueID, in: curriculum)
        let drawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(
            entry, setting: entry.level.startSetting)
        drawing.setClues(true)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let fallbackActive: Bool = drawing.fallbackReason != nil
        #expect(fallbackActive, "the forced failure draws the flat fallback")
        #expect(host.lastError == nil, "the host keeps presenting")
        BesselFountainLitStillTests.finish(host, "fallback note")

        let notice: String? = FountainComfortMapping.notice(cluesOn: true, fallbackActive: fallbackActive)
        #expect(notice == FountainComfortMapping.fallbackNotice, "clues on under the fallback: \(notice ?? "nil")")
        #expect(FountainComfortMapping.fallbackNotice == "Crown marks need the full renderer.", "the notice text")
        #expect(FountainComfortMapping.notice(comfort: Self.comfort(clues: true), fallbackActive: fallbackActive)
                == notice, "the comfort form agrees")
        let offNotice: String? = FountainComfortMapping.notice(cluesOn: false, fallbackActive: true)
        #expect(offNotice == nil, "clues off: no note")
        #expect(FountainComfortMapping.notice(cluesOn: true, fallbackActive: false) == nil, "lit path: no note")

        let log: FountainGuideLog = FountainGuideLog()
        let panel: BesselFountainGuideView = BesselFountainGuideView()
        panel.announcer = { (text: String) in log.announcements.append(text) }
        panel.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        panel.show(instruction: FountainTutorial.text(stepID: "step"), card: nil, feedback: nil)
        #expect(panel.noteLabel.isHidden, "no note before the fallback")
        let before: Int = log.announcements.count
        panel.note = notice
        panel.layoutIfNeeded()
        #expect(panel.noteLabel.accessibilityIdentifier == "bf.guide.note", "note identifier")
        #expect(!panel.noteLabel.isHidden, "the note is shown under the fallback")
        #expect(panel.noteLabel.text == FountainComfortMapping.fallbackNotice, "the note text")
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
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.clueID, in: curriculum)
        let sides: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.sideID, in: curriculum)
        let look: FountainLook = try BesselFountainLitStillTests.look(0)
        #expect(BesselFountainShaders.crownsClueProgram == 10 && BesselFountainShaders.lidsClueProgram == 11,
                "the clue classes are 10 and 11")
        for program in BesselFountainShaders.cluePrograms {
            let source: String = BesselFountainShaders.fragment(program: program)
            #expect(source.contains("#define FOUNTAIN_CLUE") && source.contains("vc_clueSurface("),
                    "program \(program) defines FOUNTAIN_CLUE and draws the shared clue")
        }
        for program in 0...9 {
            #expect(!BesselFountainShaders.fragment(program: program).contains("FOUNTAIN_CLUE"),
                    "program \(program) carries no clue text")
        }

        let grids: [FountainClueGrid] = Self.clueGrids([entry, sides])
        var crownGrids: Int = 0
        var slabGrids: Int = 0
        for grid in grids where grid.name.hasPrefix(Self.clueID) {
            if grid.program == BesselFountainShaders.crownsClueProgram { crownGrids += 1 } else { slabGrids += 1 }
        }
        #expect(crownGrids > 0 && slabGrids > 0, "bf-022 gives crown (\(crownGrids)) and slab (\(slabGrids)) grids")
        for grid in grids {
            let cell: Double = grid.cell
            #expect(cell > 0 && cell.isFinite, "\(grid.name): the clue cell is positive: \(cell)")
            let span: Double = Self.cellsPerHalf * cell
            let offset: SIMD3<Double> = SIMD3<Double>(0.37 * cell, 0.61 * cell, 0.29 * cell)
            let scene: BesselFountainClueGridScene = BesselFountainClueGridScene(look: look, grid: grid, span: span,
                                                                                 offset: offset)
            let host: RenderHost = try RenderHost(scene: scene)
            host.view.frame = CGRect(x: 0, y: 0, width: Self.gridPoints, height: Self.gridPoints)
            host.view.layoutIfNeeded()
            let drawn: Bool = host.renderOneFrame(present: false)
            #expect(drawn, "\(grid.name): grid drawn")
            #expect(scene.errorMessage == nil, "\(grid.name): \(scene.errorMessage ?? "")")
            let pixels: [UInt8] = host.readPixels()
            let size: (width: Int, height: Int) = host.pixelSize
            BesselFountainLitStillTests.finish(host, "clue-parity \(grid.name)")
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
                    let coverage: Double = FountainShading.clueCoverage(grid.partClass, position: position,
                                                                        normal: unit, state: grid.state)
                    let clued: SIMD3<Double> = FountainShading.color(class: grid.partClass, normal: unit,
                                                                     toViewer: toViewer, look: look,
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
            print("PROBE guide-clue-parity \(grid.name) max=\(worst) class=\(grid.partClass) "
                  + "state=\(grid.state.map { "\($0)" } ?? "none") compared=\(compared) skipped=\(skipped) "
                  + "darkened=\(darkened)")
            if grid.clued {
                #expect(darkened > 0, "\(grid.name): the clue covers some pixel of the twin")
            } else {
                #expect(darkened == 0, "\(grid.name): a part without a clue is never darkened")
            }
            #expect(skipped * 10 < compared, "\(grid.name): \(skipped) edge pixels skipped of \(compared)")
            #expect(worst <= Self.toleranceBytes, "\(grid.name): max error \(worst)/255")
        }
    }

    // MARK: - Clues off (FR-008, research D9)

    @Test func cluesOffLeaveTheFrameUnchanged() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.clueID, in: curriculum)
        let start: FountainSetting = entry.level.startSetting
        let plainDrawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(entry, setting: start)
        plainDrawing.setBeat(0)
        let plainHost: RenderHost = try RenderHost(scene: plainDrawing)
        let untouched: StillImage = try plainHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        BesselFountainLitStillTests.finish(plainHost, "clues-off plain")

        let drawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(entry, setting: start)
        drawing.setBeat(0)
        drawing.setClues(false)
        let host: RenderHost = try RenderHost(scene: drawing)
        let off: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(true)
        let on: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let clueCrowns: Bool = drawing.programClass(.crowns, 0) == BesselFountainShaders.crownsClueProgram
        let clueLids: Bool = drawing.programClass(.lids, 0) == BesselFountainShaders.lidsClueProgram
        drawing.setClues(false)
        let offAgain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let baseCrowns: Bool = drawing.programClass(.crowns, 0) == BesselFountainShaders.crownsProgram
        let baseLids: Bool = drawing.programClass(.lids, 0) == BesselFountainShaders.lidsProgram
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        BesselFountainLitStillTests.finish(host, "clues-off")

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
        print("PROBE guide-clues-off equal=\(off == untouched) restored=\(offAgain == untouched) changed=\(changed) "
              + "brighter=\(brighter) clueCrowns=\(clueCrowns) clueLids=\(clueLids) baseCrowns=\(baseCrowns) "
              + "baseLids=\(baseLids) slabs=\(entry.level.lids.count)")
        #expect(off == untouched, "setClues(false) leaves the frame bit-identical")
        #expect(offAgain == untouched, "switching clues off again restores the frame")
        #expect(on != untouched, "clues on change the frame")
        #expect(clueCrowns, "clues on draw the crowns in class 10")
        #expect(clueLids, "clues on draw the lids in class 11")
        #expect(baseCrowns, "clues off draw the crowns in class 3")
        #expect(baseLids, "clues off draw the lids in class 4")
    }

    // MARK: - Reduce Motion (SC-006)

    @Test func reduceMotionHoldsTheFrame() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.motionID, in: curriculum)
        let drawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(entry)
        let scene: EffectScene = try BesselFountainLitStillTests.glowing(drawing, tier: 0)
        drawing.setClues(true)
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = BesselFountainLitStillTests.flashSize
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
        BesselFountainLitStillTests.finish(host, "reduce-motion")
        print("PROBE guide-motion \(entry.level.id) equal=\(first == second) animated=\(first != moving) "
              + "beats=\(Self.halfSecondBeats)")
        #expect(first == second, "Reduce Motion: frames 0.5 s apart are byte-equal")
        #expect(first != moving, "without Reduce Motion the ripple moves")
    }

    // MARK: - Reduced glow graph (FR-010)

    @Test func reducedGraphIsTheSharedOne() throws {
        var line: String = "PROBE guide-graph"
        for tier in 0...3 {
            let look: FountainLook = try BesselFountainLitStillTests.look(tier)
            let graph: EffectGraphDescription = BesselFountainLitDrawing.graph(look: look, reduceFlashing: true)
            if let glow = look.glow {
                let shared: EffectGraphDescription = glow.graph(reduceFlashing: true)
                #expect(graph == shared, "tier \(tier): the drawing's graph is the shared reduced graph")
                var ids: [String] = []
                for pass in graph.passes { ids.append(pass.id) }
                #expect(ids.contains(GlowSetting.flashLimitPassID), "tier \(tier): the flash limit runs: \(ids)")
                line += " tier\(tier)=\(ids.joined(separator: ","))"
            } else {
                #expect(graph == BesselFountainLitDrawing.passThroughGraph, "tier \(tier): no glow, pass-through")
                line += " tier\(tier)=pass-through"
            }
        }
        print(line)
    }

    // MARK: - Progress digest (SC-007)

    @Test func progressDigestMatchesTheHost() {
        // The 6 progresses of the fixture, in fixture order, built by the shared operations (the Locksmith form).
        var progresses: [(name: String, progress: FountainProgress)] = []
        progresses.append((name: "fresh", progress: FountainProgress.fresh))

        // "first-solve": bf-001 opened and solved unaided, tutorial at step 2.
        let first: FountainProgress = Self.openAndSolve(FountainProgress.fresh, Self.id(1), unaided: true)
        progresses.append((name: "first-solve", progress: first.setTutorialStep(2)))

        // "chain-1-5": bf-001 … bf-005 solved (bf-002 and bf-004 unaided), bf-006 opened, tutorial finished.
        var chain: FountainProgress = FountainProgress.fresh
        for n in 1...5 { chain = Self.openAndSolve(chain, Self.id(n), unaided: n == 2 || n == 4) }
        switch chain.open(Self.id(6)) {
        case .success(let opened): chain = opened
        case .failure(let refusal): Issue.record("bf-006 refused: \(refusal)")
        }
        progresses.append((name: "chain-1-5", progress: chain.setTutorialStep(4)))

        // "band1-skip-card": bf-001 … bf-010 and bf-021 (unaided), its card seen.
        var skip: FountainProgress = FountainProgress.fresh
        for n in 1...10 { skip = Self.openAndSolve(skip, Self.id(n), unaided: false) }
        skip = Self.openAndSolve(skip, Self.id(21), unaided: true)
        progresses.append((name: "band1-skip-card", progress: skip.markCardSeen(Self.id(21)).setTutorialStep(4)))

        // "band4-skip": 10 levels of each of bands 1 … 4 and bf-081 (bf-061 and bf-081 unaided), the cards of the
        // four band openers seen.
        var band4: [Int] = []
        for start in [1, 21, 41, 61] {
            for n in start..<(start + 10) { band4.append(n) }
        }
        band4.append(81)
        var bands: FountainProgress = FountainProgress.fresh
        for n in band4 { bands = Self.openAndSolve(bands, Self.id(n), unaided: n == 61 || n == 81) }
        for n in [21, 41, 61, 81] { bands = bands.markCardSeen(Self.id(n)) }
        progresses.append((name: "band4-skip", progress: bands.setTutorialStep(4)))

        // "all-100": every level solved in order (unaided unless the number is a multiple of 3), the 8 cards seen.
        var all: FountainProgress = FountainProgress.fresh
        for n in 1...100 { all = Self.openAndSolve(all, Self.id(n), unaided: n % 3 != 0) }
        for card in FountainLevelRules.cardIDs { all = all.markCardSeen(card) }
        progresses.append((name: "all-100", progress: all.setTutorialStep(4)))

        let freshText: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        #expect(FountainProgress.fresh.encoded() == Data(freshText.utf8), "the fresh progress's canonical bytes")
        #expect(Self.id(23) == "bf-023", "the id form: \(Self.id(23))")
        #expect(progresses.count == 6, "6 fixture progresses")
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

    @Test func guideStills() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let folder: String? = Self.stillsFolder
        var digests: Set<String> = []

        // The five marks are pairwise distinct, and no lid mark equals a crown mark (clarification 1).
        var mismatches: Int = 0
        let states: [FountainClueState] = FountainClueState.allCases
        for a in states {
            for b in states where (FountainClueSet.mark(a) == FountainClueSet.mark(b)) != (a == b) {
                mismatches += 1
            }
        }
        #expect(mismatches == 0, "equal marks exactly for equal states (\(mismatches) mismatches)")

        for id in Self.clueStillIDs {
            let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(id, in: curriculum)
            let drawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(
                entry, setting: entry.level.startSetting)
            let scene: EffectScene = try BesselFountainLitStillTests.glowing(drawing, tier: 0)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: scene)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setClues(true)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            BesselFountainLitStillTests.finish(host, "clue still \(id)")

            let grey: StillImage = Self.greyscale(image)
            let greyPlain: StillImage = Self.greyscale(plain)
            var changed: Int = 0
            for p in 0..<(grey.width * grey.height) where grey.rgba[p * 4] != greyPlain.rgba[p * 4] {
                changed += 1
            }
            print("PROBE guide-grey \(id) changed=\(changed) crowns=\(entry.level.crowns.count) "
                  + "lids=\(entry.level.lids.count)")
            #expect(changed > 0, "\(id): the clues show in greyscale")
            let digest: String = try Self.publish(image, name: "\(id)-clues", folder: folder)
            digests.insert(digest)
        }
        #expect(digests.count == Self.clueStillIDs.count, "the three clue stills differ")

        // The Reduce Flashing celebration end frame of bf-001 at its target.
        let celebrated: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.celebrationID,
                                                                                        in: curriculum)
        let calmDrawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(celebrated,
                                                                                           reduceFlashing: true)
        let calm: EffectScene = try BesselFountainLitStillTests.glowing(calmDrawing, tier: 0, reduceFlashing: true)
        calmDrawing.setBeat(0)
        let calmHost: RenderHost = try RenderHost(scene: calm)
        let rest: StillImage = try calmHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let factor: Double = GuideCelebration.glowFactor(t: 1, reduced: true)
        #expect(abs(factor - Self.celebrationEnd) < 1e-12, "the reduced curve ends at 1.25: \(factor)")
        calmDrawing.setCelebration(factor: factor)
        let end: StillImage = try calmHost.renderOffscreen(width: Self.size, height: Self.size, time: 1)
        #expect(calmDrawing.fallbackReason == nil, "celebration: \(calmDrawing.fallbackReason ?? "")")
        #expect(calm.lastError == nil, "celebration: \(String(describing: calm.lastError))")
        BesselFountainLitStillTests.finish(calmHost, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        try Self.publish(end, name: "\(Self.celebrationID)-celebration-reduced", folder: folder)

        // The first view of bf-082 at 390 × 844 (FR-009, SC-008): the start setting the level opens with.
        let framed: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.portraitID, in: curriculum)
        let start: FountainSetting = framed.level.startSetting
        let snapshot: FountainSceneSnapshot = try BesselFountainSceneCompiler.compile(framed.level, setting: start,
                                                                                      tier: 0)
        let aspect: Double = Double(Self.portraitWidth) / Double(Self.portraitHeight)
        let interaction: BesselFountainInteraction = BesselFountainInteraction(level: framed.level, snapshot: snapshot,
                                                                               settings: .standard, aspect: aspect)
        let camera: OrbitCamera = interaction.camera
        let square: OrbitCamera = BesselFountainSceneCompiler.camera(snapshot)
        #expect(camera.distance >= square.distance, "the portrait first view stands no nearer than the square one")
        let matrix: Mat4 = camera.viewProjection(aspect: aspect)
        var crownOutside: Int = 0
        var crownVertices: Int = 0
        var emitterOutside: Int = 0
        var emitterVertices: Int = 0
        for part in snapshot.parts where part.kind == .crowns || part.kind == .emitter {
            for point in part.mesh.positions {
                let clip: Vec4 = matrix * Vec4(point, 1)
                let inside: Bool = clip.w > 1e-9 && abs(clip.x / clip.w) <= 1 && abs(clip.y / clip.w) <= 1
                if part.kind == .crowns {
                    crownVertices += 1
                    if !inside { crownOutside += 1 }
                } else {
                    emitterVertices += 1
                    if !inside { emitterOutside += 1 }
                }
            }
        }
        print("PROBE guide-portrait \(Self.portraitID) distance=\(camera.distance) square=\(square.distance) "
              + "crownVertices=\(crownVertices) crownOutside=\(crownOutside) emitterVertices=\(emitterVertices) "
              + "emitterOutside=\(emitterOutside)")
        #expect(crownVertices > 0, "\(Self.portraitID) has crown vertices")
        #expect(crownOutside == 0, "every crown vertex is inside the portrait first view (\(crownOutside) outside)")
        let portraitDrawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(framed,
                                                                                               setting: start)
        let portrait: EffectScene = try BesselFountainLitStillTests.glowing(portraitDrawing, tier: 0)
        portraitDrawing.camera = camera
        portraitDrawing.setBeat(0)
        let portraitHost: RenderHost = try RenderHost(scene: portrait)
        let tall: StillImage = try portraitHost.renderOffscreen(width: Self.portraitWidth,
                                                                height: Self.portraitHeight, time: 0)
        #expect(portraitDrawing.fallbackReason == nil, "portrait: \(portraitDrawing.fallbackReason ?? "")")
        #expect(portrait.lastError == nil, "portrait: \(String(describing: portrait.lastError))")
        BesselFountainLitStillTests.finish(portraitHost, "portrait still")
        #expect(tall.width == Self.portraitWidth && tall.height == Self.portraitHeight, "portrait size")
        try Self.publish(tall, name: "\(Self.portraitID)-portrait", folder: folder)
    }
}
#endif
