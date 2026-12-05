// HarmonicArchipelagoGuideTests — feature R03-G04-07 T-R03G0407-022 (agent H) (FR-R03G0407-004, 005, 008, 010, 011,
// 012; SC-R03G0407-005, SC-R03G0407-006, SC-R03G0407-007, SC-R03G0407-008; US2, US4, US5; research D4, D8, D9;
// contracts/guide.md §HarmonicArchipelagoExperience). Simulator tests of the Archipelago guide views, the bridge
// clues of the lit drawing, the calm visuals and the portrait first view, modelled on Prism Symphony's R03-G03-07
// guide tests (one frame per check):
//   - levelListShowsEveryLevelAndRefusesLocked (US2): `HarmonicArchipelagoLevelListView` (the shared `LevelListView`
//     over `ArchipelagoLevelRules`) of a fresh `ArchipelagoProgress` holds 100 cells labelled with the
//     `ArchipelagoLevelList` entries' labels ("Level 23, band 2, …") and identified "ha.level.001" … "ha.level.100";
//     ha-001 reports `onOpen("ha-001")`, the locked ha-002 reports `locked(previous: 1)`. Prints `PROBE guide-view …`.
//   - guideViewAnnouncesAndReplacesFeedback (FR-005): `HarmonicArchipelagoGuideView()` (prefix "ha") announces each new
//     sentence once; a newer sentence replaces the older one. Prints `PROBE guide-feedback …`.
//   - fallbackNoteShowsUnderTheUnlitFallback (edge case "Clue on the unlit fallback"): a lit drawing forced to fall
//     back with clues on gives `ArchipelagoComfortMapping.fallbackNotice` ("Bridge marks need the full renderer."),
//     shown once in the panel's note ("ha.guide.note"); clues off hide it. Prints `PROBE guide-note …`.
//   - clueShadingMatchesTheTwin (SC-005; research D4): the production clued fragments of the membrane (holding:
//     solid; unsafe: stripes) and stone classes with ha-041's bridge-0 clues, drawn full-screen by a test vertex stage
//     whose varyings are linear in the screen position; every pixel is within 2/255 of
//     `ArchipelagoShading.color(…, clueCoverage:)` with `ArchipelagoShading.clueCoverage`; pixels within 1 % of a
//     clue-cell edge (where `fract` wraps) are skipped and counted. Prints `PROBE guide-clue-parity <case> max=<n> …`.
//   - cluesOffLeaveTheFrameUnchanged (FR-008): ha-041 lit with `setClues(level: nil, on: false)` equals the frame of a
//     drawing that never had `setClues` byte for byte; clues on change it. Prints `PROBE guide-clues-off …`.
//   - reduceMotionHoldsTheFrame (SC-006): under `setReduceMotion(true)` the frames of ha-041 at beats 0 and 30 (0.5 s
//     at 60 Hz) are byte-equal; without it they differ. Prints `PROBE guide-motion …`.
//   - reducedGraphIsTheSharedOne (FR-010): `HarmonicArchipelagoLitDrawing.graph(look:reduceFlashing: true)` equals the
//     look's `GlowSetting.graph(reduceFlashing: true)` at every tier with glow (pass-through without) and holds the
//     flash-limit pass. Prints `PROBE guide-graph …`.
//   - progressDigestMatchesTheHost (SC-007): the 6 fixture progresses of `CoreTests/Fixtures/progress-fixtures.json`
//     (a CoreTests resource, so rebuilt here by the shared operations, as the host test does), their canonical
//     encodings' SHA-256 and the combined digest (SHA-256 of the 6 hex digests joined by "\n", the host test's form)
//     printed as `PROBE progress-digest <hex>`; the lead compares it with the host run.
//   - guideStills (SC-005, SC-006, SC-008): the clue frames of ha-021, ha-041 and ha-081 (presentation scene, tier 0,
//     target setting, beat 0, 256 × 256 px, clues on; their greyscale differs from the clues-off frame), the Reduce
//     Flashing celebration end frame of ha-001 (`setCelebration(factor:)` with the reduced curve's end, 1.25) and the
//     first view of ha-041 at 390 × 844 (the camera of `HarmonicArchipelagoInteraction(…, aspect: 390 / 844)`, every
//     island vertex inside the view). Two membranes carry equal clues exactly when they are the same bridge in the
//     same verdict.
// Every still prints `PROBE guide-still <name> sha256=<hex>` of its PNG bytes; only when `VC_WRITE_STILLS` names a
// folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`) is it written there as <name>.png (ha-021-clues,
// ha-041-clues, ha-081-clues, ha-001-celebration-reduced, ha-041-portrait). Every host is destroyed with no leaked GPU
// object. No wall-clock assertion. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-007 (agent J): on the shared lift M8: the `VC_WRITE_STILLS` folder is read through
// `RegressionFixtures.stillsFolder` (VisualCoreTestSupport; unset or empty is none); the runner's
// `TEST_RUNNER_VC_WRITE_STILLS` fallback stays. Every probe line and still name is unchanged.
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicArchipelagoCore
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
import VisualCoreTestSupport
import VisualCoreUI
@testable import HarmonicArchipelagoExperience
@testable import HarmonicArchipelagoScene

/// Records what the Archipelago guide views report through their closures (test only).
@MainActor final class ArchipelagoGuideLog {
    var opened: [String] = []
    var refusalTexts: [String] = []
    var lockedPrevious: [Int] = []
    var otherRefusals: Int = 0
    var announcements: [String] = []
}

/// The production clued fragment of one part class drawn full-screen with varyings linear in the screen position
/// (test only): s = NDC xy, `v_world` = (s · span + offset.xy, offset.z), `v_normal` = (0.6 s, 1), `v_toViewer` =
/// (0.25 sx, −0.2 sy, 1), `v_uv` = (uvx, uvy). Binds the look, the role, beat 0, the held flag, `u_select` = 0 and the
/// clue uniforms (through the shared `SurfaceClueUniforms.write`).
@MainActor final class HarmonicArchipelagoClueGridScene: RenderScene {
    let look: ArchipelagoLook
    let partClass: ArchipelagoPartClass
    let role: SIMD3<Double>
    let uvx: Double
    let uvy: Double
    let held: Bool
    let clue: ArchipelagoClue
    let cell: Double
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: ArchipelagoLook, partClass: ArchipelagoPartClass, role: SIMD3<Double>, uvx: Double, uvy: Double,
         held: Bool, clue: ArchipelagoClue, cell: Double, span: Double, offset: SIMD3<Double>) {
        self.look = look
        self.partClass = partClass
        self.role = role
        self.uvx = uvx
        self.uvy = uvy
        self.held = held
        self.clue = clue
        self.cell = cell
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
            v_uv = vec2(\(f(uvx)), \(f(uvy)));
            gl_Position = vec4(s, 0.0, 1.0);
        }
        """
    }

    func setup(_ context: RenderContext) throws {
        do {
            program = try context.resources.program(vertex: vertex,
                                                    fragment: HarmonicArchipelagoShaders.fragment(partClass: partClass),
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "ha-clue-grid.vert",
                                                    fragmentName: "ha-clue-grid.frag")
            errorMessage = nil
        } catch {
            errorMessage = "clue grid: \(error)"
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
        HarmonicArchipelagoShaders.setRole(program, role: role)
        HarmonicArchipelagoShaders.setLookUniforms(program, look: look, partClass: partClass)
        HarmonicArchipelagoShaders.setBeat(program, beat: 0, look: look)
        HarmonicArchipelagoShaders.setHeld(program, held: held)
        HarmonicArchipelagoShaders.setSelect(program, gain: 0)
        SurfaceClueUniforms.write(program, shape: clue.shape, pattern: clue.pattern, cell: cell)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct HarmonicArchipelagoGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level of the parity, clues-off, Reduce Motion and portrait checks (crossing bridges).
    static let clueID: String = "ha-041"
    /// The levels drawn as clue stills (a shared island; crossing bridges; drift).
    static let clueStillIDs: [String] = ["ha-021", "ha-041", "ha-081"]
    /// The level drawn as the celebration still.
    static let celebrationID: String = "ha-001"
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
    /// The uv of the parity draws: interference value 0.5 (uv.x 0.75) and arc fraction 0.25 (exact in Float).
    static let gridUVX: Double = 0.75
    static let gridUVY: Double = 0.25
    /// The list view's frame, points (tall, so every cell is laid out).
    static let listFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 3000)

    // MARK: - Helpers

    /// The folder stills are written to, nil when none is named.
    static var stillsFolder: String? {
        if let folder = RegressionFixtures.stillsFolder { return folder }
        let environment: [String: String] = ProcessInfo.processInfo.environment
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

    /// The id "ha-NNN" of level `number`.
    static func id(_ number: Int) -> String {
        ArchipelagoProgress.id(of: number)
    }

    /// `progress` with level `id` opened (which sets `last`) and solved, `unaided` as given; the progress unchanged
    /// (and an issue) when the level is locked.
    static func openAndSolve(_ progress: ArchipelagoProgress, _ id: String, unaided: Bool) -> ArchipelagoProgress {
        switch progress.open(id) {
        case .success(let opened):
            return opened.recordSolve(id, unaided: unaided)
        case .failure(let refusal):
            Issue.record("open(\(id)) refused: \(refusal)")
            return progress
        }
    }

    // MARK: - Level list (US2)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let progress: ArchipelagoProgress = ArchipelagoProgress.fresh
        let list: ArchipelagoLevelList = ArchipelagoLevelList(progress: progress)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only ha-001: \(locked) locked")

        let log: ArchipelagoGuideLog = ArchipelagoGuideLog()
        let view: HarmonicArchipelagoLevelListView = HarmonicArchipelagoLevelListView(list: list, progress: progress)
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
        #expect(view.accessibilityIdentifier == "ha.levels", "list identifier: \(view.accessibilityIdentifier ?? "")")
        let cells: [UIControl] = Self.levelCells(view)
        var labels: Set<String> = []
        for cell in cells { labels.insert(cell.accessibilityLabel ?? "") }
        var expected: Set<String> = []
        for entry in list.entries { expected.insert(entry.accessibilityLabel) }
        #expect(cells.count == 100, "100 level cells: \(cells.count)")
        #expect(labels == expected, "the cell labels are the entries' labels")
        for entry in list.entries {
            let cell: LevelListCell? = view.cell(id: entry.id)
            #expect(cell?.accessibilityLabel == entry.accessibilityLabel, "\(entry.id): label")
            #expect(cell?.accessibilityIdentifier == view.identifier(number: entry.number), "\(entry.id): identifier")
        }
        #expect(view.identifier(number: 23) == "ha.level.023", "identifier form: \(view.identifier(number: 23))")
        let label23: String = view.cell(id: "ha-023")?.accessibilityLabel ?? ""
        #expect(label23.hasPrefix("Level 23, band 2, "), "level 23 label: \(label23)")

        let first = list.entries[0]
        let second = list.entries[1]
        #expect(first.id == "ha-001" && second.id == "ha-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["ha-001"], "the open cell reports its id: \(log.opened)")
        view.select(second.id)
        #expect(log.lockedPrevious == [1], "the locked cell reports locked(previous: 1): \(log.lockedPrevious)")
        #expect(log.otherRefusals == 0, "no other refusal kind")
        #expect(log.opened == ["ha-001"], "the locked cell opens nothing")
        let text: String = log.refusalTexts.first ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" level23=\"\(label23)\"")
    }

    // MARK: - Guide panel (FR-005)

    @Test func guideViewAnnouncesAndReplacesFeedback() {
        let log: ArchipelagoGuideLog = ArchipelagoGuideLog()
        let view: HarmonicArchipelagoGuideView = HarmonicArchipelagoGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        #expect(view.accessibilityIdentifier == "ha.guide", "panel identifier: \(view.accessibilityIdentifier ?? "")")
        #expect(view.label.accessibilityIdentifier == "ha.guide.text", "text identifier")
        #expect(view.hintButton.accessibilityIdentifier == "ha.guide.hint", "hint button identifier")

        let instruction: String = ArchipelagoTutorial.text(stepID: "tune")
        let firstSentence: String = ArchipelagoHint.unsolvable.text
        let secondSentence: String = ArchipelagoHint.ready.text
        #expect(!instruction.isEmpty, "the tutorial has a tune step")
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
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(Self.clueID, in: curriculum)
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(0)
        let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: entry.level,
                                                                                   settings: entry.target, look: look,
                                                                                   reduceFlashing: false)
        drawing.setClues(level: entry.level, on: true)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let fallbackActive: Bool = drawing.fallbackReason != nil
        #expect(fallbackActive, "the forced failure draws the unlit fallback")
        #expect(host.lastError == nil, "the host keeps presenting")
        HarmonicArchipelagoLitStillTests.finish(host, "fallback note")

        let notice: String? = ArchipelagoComfortMapping.notice(comfort: Self.comfort(clues: true),
                                                               fallbackActive: fallbackActive)
        #expect(notice == ArchipelagoComfortMapping.fallbackNotice, "clues on under the fallback: \(notice ?? "nil")")
        #expect(ArchipelagoComfortMapping.fallbackNotice == "Bridge marks need the full renderer.", "the notice text")
        let offNotice: String? = ArchipelagoComfortMapping.notice(comfort: Self.comfort(clues: false),
                                                                  fallbackActive: true)
        #expect(offNotice == nil, "clues off: no note")

        let log: ArchipelagoGuideLog = ArchipelagoGuideLog()
        let panel: HarmonicArchipelagoGuideView = HarmonicArchipelagoGuideView()
        panel.announcer = { (text: String) in log.announcements.append(text) }
        panel.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        panel.show(instruction: ArchipelagoTutorial.text(stepID: "tune"), card: nil, feedback: nil)
        #expect(panel.noteLabel.isHidden, "no note before the fallback")
        let before: Int = log.announcements.count
        panel.note = notice
        panel.layoutIfNeeded()
        #expect(panel.noteLabel.accessibilityIdentifier == "ha.guide.note", "note identifier")
        #expect(!panel.noteLabel.isHidden, "the note is shown under the fallback")
        #expect(panel.noteLabel.text == ArchipelagoComfortMapping.fallbackNotice, "the note text")
        #expect(log.announcements.count == before + 1, "the note is announced once")
        panel.note = offNotice
        #expect(panel.noteLabel.isHidden, "clues off hide the note")
        print("PROBE guide-note fallback=\(fallbackActive) note=\"\(notice ?? "nil")\" "
              + "reason=\"\(drawing.fallbackReason ?? "nil")\"")
    }

    // MARK: - Clue parity (SC-005, research D4)

    @Test func clueShadingMatchesTheTwin() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(Self.clueID, in: curriculum)
        let level: HarmonicArchipelagoLevel = entry.level
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(0)
        guard let membrane = ArchipelagoClueSet.clue(kind: .membrane, index: 0, level: level, settings: entry.target),
              let stone = ArchipelagoClueSet.clue(kind: .stones, index: 0, level: level, settings: entry.target),
              let unsafe = ArchipelagoClueSet.membrane(bridge: 0, holds: false) else {
            Issue.record("\(Self.clueID): bridge 0 has no membrane or stone clue")
            return
        }
        #expect(membrane.clue.pattern == .solid, "\(Self.clueID): bridge 0 holds at the target (solid)")
        #expect(stone.clue.pattern == .dots, "\(Self.clueID): the stone clue is dotted")

        struct Grid {
            let name: String
            let partClass: ArchipelagoPartClass
            let role: SIMD3<Double>
            let held: Bool
            let clue: ArchipelagoClue
            let cell: Double
        }
        let membraneRole: SIMD3<Double> = ArchipelagoColorRole.membrane.linear
        let grids: [Grid] = [
            Grid(name: "membrane-holds", partClass: .membrane, role: membraneRole, held: true, clue: membrane.clue,
                 cell: membrane.cell),
            Grid(name: "membrane-unsafe", partClass: .membrane, role: membraneRole, held: false, clue: unsafe,
                 cell: ArchipelagoClueSet.membraneCell),
            Grid(name: "stone", partClass: .stone, role: ArchipelagoColorRole.stone.linear, held: false,
                 clue: stone.clue, cell: stone.cell),
        ]
        for grid in grids {
            #expect(grid.cell > 0 && grid.cell.isFinite, "\(grid.name): the clue cell is positive: \(grid.cell)")
            let span: Double = Self.cellsPerHalf * grid.cell
            let offset: SIMD3<Double> = SIMD3<Double>(0.37 * grid.cell, 0.61 * grid.cell, 0.29 * grid.cell)
            let scene: HarmonicArchipelagoClueGridScene = HarmonicArchipelagoClueGridScene(
                look: look, partClass: grid.partClass, role: grid.role, uvx: Self.gridUVX, uvy: Self.gridUVY,
                held: grid.held, clue: grid.clue, cell: grid.cell, span: span, offset: offset)
            let host: RenderHost = try RenderHost(scene: scene)
            host.view.frame = CGRect(x: 0, y: 0, width: Self.gridPoints, height: Self.gridPoints)
            host.view.layoutIfNeeded()
            let drawn: Bool = host.renderOneFrame(present: false)
            #expect(drawn, "\(grid.name): grid drawn")
            #expect(scene.errorMessage == nil, "\(grid.name): \(scene.errorMessage ?? "")")
            let pixels: [UInt8] = host.readPixels()
            let size: (width: Int, height: Int) = host.pixelSize
            HarmonicArchipelagoLitStillTests.finish(host, "clue-parity \(grid.name)")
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
                    let normal: SIMD3<Double> = SIMD3<Double>(0.6 * sx, 0.6 * sy, 1)
                    let toViewer: SIMD3<Double> = SIMD3<Double>(0.25 * sx, -0.2 * sy, 1)
                    // The normal's z dominates (|0.6 s| < 1), so the clue projects onto (x, y).
                    let p: SIMD2<Double> = SurfaceClue.cell(position: position, normal: normal, cell: grid.cell)
                    if abs(p.x) > Self.wrapMargin || abs(p.y) > Self.wrapMargin {
                        skipped += 1
                        continue
                    }
                    let coverage: Double = ArchipelagoShading.clueCoverage(grid.partClass, position: position,
                                                                           normal: normal, shape: grid.clue.shape,
                                                                           pattern: grid.clue.pattern,
                                                                           cell: grid.cell)
                    let clued: SIMD3<Double> = ArchipelagoShading.color(grid.partClass, role: grid.role,
                                                                        normal: normal, toViewer: toViewer,
                                                                        look: look, uvx: Self.gridUVX,
                                                                        uvy: Self.gridUVY, beat: 0, held: grid.held,
                                                                        select: 0, clueCoverage: coverage)
                    if coverage > 0 { darkened += 1 }
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 {
                        let byte: Int = Int((min(max(clued[c], 0), 1) * 255).rounded())
                        worst = max(worst, abs(Int(pixels[i + c]) - byte))
                    }
                    compared += 1
                }
            }
            print("PROBE guide-clue-parity \(grid.name) max=\(worst) compared=\(compared) skipped=\(skipped) "
                  + "darkened=\(darkened)")
            #expect(darkened > 0, "\(grid.name): the clue covers some pixel of the twin")
            #expect(skipped * 10 < compared, "\(grid.name): \(skipped) edge pixels skipped of \(compared)")
            #expect(worst <= Self.toleranceBytes, "\(grid.name): max error \(worst)/255")
        }
    }

    // MARK: - Clues off (FR-008)

    @Test func cluesOffLeaveTheFrameUnchanged() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(Self.clueID, in: curriculum)
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(0)
        let plainDrawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        plainDrawing.setBeat(0)
        let plainHost: RenderHost = try RenderHost(scene: plainDrawing)
        let untouched: StillImage = try plainHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        HarmonicArchipelagoLitStillTests.finish(plainHost, "clues-off plain")

        let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(0)
        drawing.setClues(level: nil, on: false)
        let host: RenderHost = try RenderHost(scene: drawing)
        let off: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(level: entry.level, on: true)
        let on: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        HarmonicArchipelagoLitStillTests.finish(host, "clues-off")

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
        print("PROBE guide-clues-off equal=\(off == untouched) changed=\(changed) brighter=\(brighter)")
        #expect(off == untouched, "setClues(level: nil, on: false) leaves the frame bit-identical")
        #expect(on != untouched, "clues on change the frame")
    }

    // MARK: - Reduce Motion (SC-006)

    @Test func reduceMotionHoldsTheFrame() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(Self.clueID, in: curriculum)
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(0)
        let scene: EffectScene = HarmonicArchipelagoLitDrawing.effectScene(level: entry.level, settings: entry.target,
                                                                           look: look, reduceFlashing: false)
        guard let drawing = HarmonicArchipelagoLitDrawing.litDrawing(of: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        drawing.setClues(level: entry.level, on: true)
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = HarmonicArchipelagoLitStillTests.flashSize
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
        HarmonicArchipelagoLitStillTests.finish(host, "reduce-motion")
        print("PROBE guide-motion equal=\(first == second) animated=\(first != moving) beats=\(Self.halfSecondBeats)")
        #expect(first == second, "Reduce Motion: frames 0.5 s apart are byte-equal")
        #expect(first != moving, "without Reduce Motion the shimmer and rhythm move")
    }

    // MARK: - Reduced glow graph (FR-010)

    @Test func reducedGraphIsTheSharedOne() throws {
        var line: String = "PROBE guide-graph"
        for tier in 0...3 {
            let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(tier)
            let graph: EffectGraphDescription = HarmonicArchipelagoLitDrawing.graph(look: look, reduceFlashing: true)
            if let glow = look.glow {
                let shared: EffectGraphDescription = glow.graph(reduceFlashing: true)
                #expect(graph == shared, "tier \(tier): the drawing's graph is the shared reduced graph")
                var ids: [String] = []
                for pass in graph.passes { ids.append(pass.id) }
                #expect(ids.contains(GlowSetting.flashLimitPassID), "tier \(tier): the flash limit runs: \(ids)")
                line += " tier\(tier)=\(ids.joined(separator: ","))"
            } else {
                #expect(graph == HarmonicArchipelagoLitDrawing.passThroughGraph, "tier \(tier): no glow, pass-through")
                line += " tier\(tier)=pass-through"
            }
        }
        print(line)
    }

    // MARK: - Progress digest (SC-007)

    @Test func progressDigestMatchesTheHost() {
        // The 6 progresses of the fixture, in fixture order, built by the shared operations.
        var progresses: [(name: String, progress: ArchipelagoProgress)] = []
        progresses.append((name: "fresh", progress: ArchipelagoProgress.fresh))

        // "first-solve": ha-001 opened and solved unaided, tutorial at step 2.
        let first: ArchipelagoProgress = Self.openAndSolve(ArchipelagoProgress.fresh, Self.id(1), unaided: true)
        progresses.append((name: "first-solve", progress: first.setTutorialStep(2)))

        // "chain-1-5": ha-001 … ha-005 solved (ha-002 and ha-004 unaided), ha-006 opened, tutorial finished.
        var chain: ArchipelagoProgress = ArchipelagoProgress.fresh
        for n in 1...5 { chain = Self.openAndSolve(chain, Self.id(n), unaided: n == 2 || n == 4) }
        switch chain.open(Self.id(6)) {
        case .success(let opened): chain = opened
        case .failure(let refusal): Issue.record("ha-006 refused: \(refusal)")
        }
        progresses.append((name: "chain-1-5", progress: chain.setTutorialStep(4)))

        // "band1-skip-card": ha-001 … ha-010 and ha-021 (unaided), its card seen.
        var skip: ArchipelagoProgress = ArchipelagoProgress.fresh
        for n in 1...10 { skip = Self.openAndSolve(skip, Self.id(n), unaided: false) }
        skip = Self.openAndSolve(skip, Self.id(21), unaided: true)
        progresses.append((name: "band1-skip-card", progress: skip.markCardSeen(Self.id(21)).setTutorialStep(4)))

        // "band4-skip": 10 levels of each of bands 1 … 4 and ha-081 (ha-061 and ha-081 unaided), the cards of the four
        // band openers seen.
        var band4: [Int] = []
        for start in [1, 21, 41, 61] {
            for n in start..<(start + 10) { band4.append(n) }
        }
        band4.append(81)
        var bands: ArchipelagoProgress = ArchipelagoProgress.fresh
        for n in band4 { bands = Self.openAndSolve(bands, Self.id(n), unaided: n == 61 || n == 81) }
        for n in [21, 41, 61, 81] { bands = bands.markCardSeen(Self.id(n)) }
        progresses.append((name: "band4-skip", progress: bands.setTutorialStep(4)))

        // "all-100": every level solved in order (unaided unless the number is a multiple of 3), the 8 cards seen.
        var all: ArchipelagoProgress = ArchipelagoProgress.fresh
        for n in 1...100 { all = Self.openAndSolve(all, Self.id(n), unaided: n % 3 != 0) }
        for card in ArchipelagoLevelRules.cardIDs { all = all.markCardSeen(card) }
        progresses.append((name: "all-100", progress: all.setTutorialStep(4)))

        let freshText: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        #expect(ArchipelagoProgress.fresh.encoded() == Data(freshText.utf8), "the fresh progress's canonical bytes")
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

    // MARK: - Stills (SC-005, SC-006, SC-008)

    @Test func guideStills() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let folder: String? = Self.stillsFolder
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(0)
        var digests: Set<String> = []

        for id in Self.clueStillIDs {
            let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(id, in: curriculum)
            let level: HarmonicArchipelagoLevel = entry.level
            // Two membranes carry equal clues exactly when they are the same bridge in the same verdict (FR-008).
            var mismatches: Int = 0
            let bridges: Int = level.bridges.count
            for a in 0..<bridges {
                for b in 0..<bridges {
                    for holdsA in [true, false] {
                        for holdsB in [true, false] {
                            let same: Bool = ArchipelagoClueSet.membrane(bridge: a, holds: holdsA)
                                == ArchipelagoClueSet.membrane(bridge: b, holds: holdsB)
                            if same != (a == b && holdsA == holdsB) { mismatches += 1 }
                        }
                    }
                }
            }
            #expect(mismatches == 0, "\(id): equal clues exactly for the same bridge and verdict (\(mismatches))")

            let scene: EffectScene = HarmonicArchipelagoLitDrawing.effectScene(level: level, settings: entry.target,
                                                                               look: look, reduceFlashing: false)
            guard let drawing = HarmonicArchipelagoLitDrawing.litDrawing(of: scene) else {
                Issue.record("\(id): the effect scene holds no lit drawing")
                continue
            }
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: scene)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setClues(level: level, on: true)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            HarmonicArchipelagoLitStillTests.finish(host, "clue still \(id)")

            let grey: StillImage = Self.greyscale(image)
            let greyPlain: StillImage = Self.greyscale(plain)
            var changed: Int = 0
            for p in 0..<(grey.width * grey.height) where grey.rgba[p * 4] != greyPlain.rgba[p * 4] {
                changed += 1
            }
            print("PROBE guide-grey \(id) changed=\(changed) bridges=\(bridges)")
            #expect(changed > 0, "\(id): the clues show in greyscale")
            let digest: String = try Self.publish(image, name: "\(id)-clues", folder: folder)
            digests.insert(digest)
        }
        #expect(digests.count == Self.clueStillIDs.count, "the three clue stills differ")

        // The Reduce Flashing celebration end frame of ha-001.
        let celebrated: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(Self.celebrationID,
                                                                                                in: curriculum)
        let calm: EffectScene = HarmonicArchipelagoLitDrawing.effectScene(level: celebrated.level,
                                                                          settings: celebrated.target, look: look,
                                                                          reduceFlashing: true)
        guard let calmDrawing = HarmonicArchipelagoLitDrawing.litDrawing(of: calm) else {
            Issue.record("\(Self.celebrationID): the effect scene holds no lit drawing")
            return
        }
        calmDrawing.setBeat(0)
        let calmHost: RenderHost = try RenderHost(scene: calm)
        let rest: StillImage = try calmHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let factor: Double = GuideCelebration.glowFactor(t: 1, reduced: true)
        #expect(abs(factor - Self.celebrationEnd) < 1e-12, "the reduced curve ends at 1.25: \(factor)")
        calmDrawing.setCelebration(factor: factor)
        let end: StillImage = try calmHost.renderOffscreen(width: Self.size, height: Self.size, time: 1)
        #expect(calmDrawing.fallbackReason == nil, "celebration: \(calmDrawing.fallbackReason ?? "")")
        #expect(calm.lastError == nil, "celebration: \(String(describing: calm.lastError))")
        HarmonicArchipelagoLitStillTests.finish(calmHost, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        try Self.publish(end, name: "\(Self.celebrationID)-celebration-reduced", folder: folder)

        // The first view of ha-041 at 390 × 844 (FR-012, SC-008).
        let framed: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(Self.clueID, in: curriculum)
        let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoLitStillTests.scene(framed)
        let aspect: Double = Double(Self.portraitWidth) / Double(Self.portraitHeight)
        let interaction: HarmonicArchipelagoInteraction = HarmonicArchipelagoInteraction(level: framed.level,
                                                                                         snapshot: snapshot,
                                                                                         aspect: aspect)
        let camera: OrbitCamera = interaction.camera
        let square: OrbitCamera = HarmonicArchipelagoSceneCompiler.camera(snapshot)
        #expect(camera.distance > square.distance, "the portrait first view stands farther back than the square one")
        let matrix: Mat4 = camera.projection(aspect: aspect) * camera.view()
        var outside: Int = 0
        var vertices: Int = 0
        for part in snapshot.parts where part.kind == .island {
            for point in part.mesh.positions {
                let clip: Vec4 = matrix * Vec4(point, 1)
                vertices += 1
                let inside: Bool = clip.w > 1e-9 && abs(clip.x / clip.w) <= 1 && abs(clip.y / clip.w) <= 1
                if !inside { outside += 1 }
            }
        }
        print("PROBE guide-portrait \(Self.clueID) distance=\(camera.distance) square=\(square.distance) "
              + "islandVertices=\(vertices) outside=\(outside)")
        #expect(vertices > 0, "\(Self.clueID) has island vertices")
        #expect(outside == 0, "every island vertex is inside the portrait first view (\(outside) outside)")
        let portrait: EffectScene = HarmonicArchipelagoLitDrawing.effectScene(level: framed.level,
                                                                              settings: framed.target, look: look,
                                                                              reduceFlashing: false)
        guard let portraitDrawing = HarmonicArchipelagoLitDrawing.litDrawing(of: portrait) else {
            Issue.record("\(Self.clueID): the effect scene holds no lit drawing")
            return
        }
        portraitDrawing.camera = camera
        portraitDrawing.setBeat(0)
        let portraitHost: RenderHost = try RenderHost(scene: portrait)
        let tall: StillImage = try portraitHost.renderOffscreen(width: Self.portraitWidth,
                                                                height: Self.portraitHeight, time: 0)
        #expect(portraitDrawing.fallbackReason == nil, "portrait: \(portraitDrawing.fallbackReason ?? "")")
        #expect(portrait.lastError == nil, "portrait: \(String(describing: portrait.lastError))")
        HarmonicArchipelagoLitStillTests.finish(portraitHost, "portrait still")
        #expect(tall.width == Self.portraitWidth && tall.height == Self.portraitHeight, "portrait size")
        try Self.publish(tall, name: "\(Self.clueID)-portrait", folder: folder)
    }
}
#endif
