// GradientLocksmithGuideTests — feature R03-G06-07 T-R03G0607-023 (agent G) (SC-R03G0607-005, SC-R03G0607-006,
// SC-R03G0607-007, SC-R03G0607-008; US2, US4, US5; research D4, D8, D9, D10; contracts/guide.md
// §GradientLocksmithExperience (iOS)). Simulator tests of the Locksmith guide views, the hue clues of the lit drawing,
// the calm visuals and the portrait first view, modelled on Color Alchemy Spires' R03-G05-07 guide tests (one frame
// per check):
//   - levelListShowsEveryLevelAndRefusesLocked (US2): `GradientLocksmithLevelListView` (the shared `LevelListView`
//     over `LockLevelRules`) of a fresh `LockProgress` holds 100 cells labelled with the `LockLevelList` entries'
//     labels ("Level 23, band 2, …") and identified "gl.level.001" … "gl.level.100"; gl-001 reports
//     `onOpen("gl-001")`, the locked gl-002 reports `locked(previous: 1)`; after solving gl-001 unaided gl-002 opens.
//     Prints `PROBE guide-view …`.
//   - guideViewAnnouncesAndReplacesFeedback (US1, US3): `GradientLocksmithGuideView()` (prefix "gl") announces the
//     instruction and each new sentence once; a newer sentence replaces the older one. Prints `PROBE guide-feedback …`.
//   - fallbackNoteShowsUnderTheUnlitFallback (edge case "Clue on the unlit fallback"): a lit drawing forced to fall
//     back to the Lambert drawing with clues on gives `LockComfortMapping.notice(cluesOn: true, fallbackActive: true)`
//     = `fallbackNotice` ("Hue marks need the full renderer."), shown once in the panel's note ("gl.guide.note");
//     clues off or the lit path give nil and hide it. Prints `PROBE guide-note …`.
//   - clueShadingMatchesTheTwin (SC-005; research D4, D9): the production clue fragments (`wheelClueProgram` 8 for the
//     glass blocks, `pinsClueProgram` 9 for the pegs) drawn full-screen by a test vertex stage whose varyings are
//     linear in the screen position, with gl-021's uniforms (`LockPinUniforms` of its target offsets; the dim peg
//     from its start offsets): two glass blocks (wheel code spoke + 1), the handle (code 0, no clue), a held peg's ring
//     (above `LockShading.headHeight`) and an unheld dim peg; every pixel is within 2/255 of `LockShading.color(class:
//     …, clueCoverage: LockShading.clueCoverage(class, position: world, normal: n̂, hue:))`; pixels within 1 % of a
//     clue-cell edge (where `fract` wraps) are skipped and counted. Prints `PROBE guide-clue-parity <case> max=<n> …`.
//   - cluesOffLeaveTheFrameUnchanged (FR-008; research D9): gl-021 lit with `setClues(false)` equals the frame of a
//     drawing that never had `setClues` byte for byte; clues on change it and publish every wheel in class 8 and the
//     pins in class 9; off again restores the frame and classes 0 and 1. Prints `PROBE guide-clues-off …`.
//   - reduceMotionHoldsTheFrame (SC-006): under `setReduceMotion(true)` the frames of the still level with the most
//     belts (`GradientLocksmithLitStillTests.flashEntry`) with clues on at beats 0 and 30 (0.5 s at 60 Hz) are
//     byte-equal; without it they differ (the belt pulse). Prints `PROBE guide-motion …`.
//   - reducedGraphIsTheSharedOne (FR-010): `GradientLocksmithLitDrawing.graph(look:reduceFlashing: true)` equals the
//     look's `GlowSetting.graph(reduceFlashing: true)` at every tier with glow (pass-through without) and holds the
//     flash-limit pass. Prints `PROBE guide-graph …`.
//   - progressDigestMatchesTheHost (SC-007): the 6 fixture progresses of `CoreTests/Fixtures/progress-fixtures.json`
//     (a CoreTests resource, so rebuilt here by the shared operations in the Spires form), their canonical encodings'
//     SHA-256 and the combined digest (SHA-256 of the 6 hex digests joined by "\n", the host test's form) printed as
//     `PROBE progress-digest <hex>`; the lead compares it with the host run.
//   - guideStills (SC-005, SC-006, SC-008; research D10): the clue frames of gl-021, gl-061 and gl-081 (effect scene,
//     tier 0, target offsets, beat 0, 256 × 256 px, clues on; their greyscale differs from the clues-off frame), the
//     Reduce Flashing celebration end frame of gl-001 (`setCelebration(factor:)` with the reduced curve's end, 1.25)
//     and the first view of gl-082 at 390 × 844 (start offsets, the camera of `GradientLocksmithInteraction(…,
//     aspect: 390 / 844)`, every peg head vertex inside the view). Two clued parts carry equal clues exactly when
//     they carry the same hue.
// Every still prints `PROBE guide-still <name> sha256=<hex>` of its PNG bytes; only when `VC_WRITE_STILLS` names a
// folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`) is it written there as <name>.png (gl-021-clues,
// gl-061-clues, gl-081-clues, gl-001-celebration-reduced, gl-082-portrait). Every host is destroyed with no leaked GPU
// object. No wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import GradientLocksmithCore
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
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

/// Records what the Locksmith guide views report through their closures (test only).
@MainActor final class LocksmithGuideLog {
    var opened: [String] = []
    var refusalTexts: [String] = []
    var lockedPrevious: [Int] = []
    var otherRefusals: Int = 0
    var announcements: [String] = []
}

/// One clue parity grid (test only): the program class drawn, the part class and hue the twin shades, the code's
/// uv.x, the clue cell written, the wheel hues and packed pins bound, the world height added (a ring needs
/// y ≥ `LockShading.headHeight`) and whether the twin's clue must darken some pixel.
struct LocksmithClueGrid: Sendable {
    let name: String
    let program: Int
    let partClass: LockPartClass
    let hue: Int
    let uvx: Double
    let cell: Double
    let wheelHues: [Int]
    let packed: [Float]
    let lift: Double
    let clued: Bool
}

/// A production clue fragment drawn full-screen with varyings linear in the screen position (test only): s = NDC xy,
/// `v_world` = (s · span + offset.xy, offset.z), `v_normal` = (0.6 s, 1), `v_toViewer` = (0.25 sx, −0.2 sy, 1),
/// `v_uv` = (uvx, uvy). Binds the look, beat 0, the grid's wheel hues (silver metal) and packed pins and the clue
/// uniforms through the shared `HueClueUniforms.write` with the grid's cell.
@MainActor final class GradientLocksmithClueGridScene: RenderScene {
    let look: LockLook
    let grid: LocksmithClueGrid
    let uvy: Double
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: LockLook, grid: LocksmithClueGrid, uvy: Double, span: Double, offset: SIMD3<Double>) {
        self.look = look
        self.grid = grid
        self.uvy = uvy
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
            v_uv = vec2(\(f(grid.uvx)), \(f(uvy)));
            gl_Position = vec4(s, 0.0, 1.0);
        }
        """
    }

    func setup(_ context: RenderContext) throws {
        let fragment: String = GradientLocksmithShaders.fragment(program: grid.program)
        do {
            program = try context.resources.program(vertex: vertex, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "gl-clue-grid.vert",
                                                    fragmentName: "gl-clue-grid-\(grid.name).frag")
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
        GradientLocksmithShaders.setLookUniforms(program, look: look)
        GradientLocksmithShaders.setBeat(program, beat: 0, look: look)
        GradientLocksmithShaders.setWheel(program, hues: grid.wheelHues, gold: false)
        GradientLocksmithShaders.setPins(program, packed: grid.packed)
        HueClueUniforms.write(program, on: true, cell: grid.cell, antialias: LockClueSet.antialias,
                              darkening: LockClueSet.darkening, root: nil)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct GradientLocksmithGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level of the parity and clues-off checks.
    static let clueID: String = "gl-021"
    /// The levels drawn as clue stills (research D10).
    static let clueStillIDs: [String] = ["gl-021", "gl-061", "gl-081"]
    /// The level drawn as the celebration still.
    static let celebrationID: String = "gl-001"
    /// The level drawn as the portrait first-view still (six wheels, twelve sectors: the hardest fit, research D10).
    static let portraitID: String = "gl-082"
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
    /// The arc fraction (uv.y) of the parity draws: 0.25, exact in Float.
    static let gridArc: Double = 0.25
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

    /// The id "gl-NNN" of level `number`.
    static func id(_ number: Int) -> String {
        LockProgress.id(of: number)
    }

    /// `progress` with level `id` opened (which sets `last`) and solved, `unaided` as given; the progress unchanged
    /// (and an issue) when the level is locked.
    static func openAndSolve(_ progress: LockProgress, _ id: String, unaided: Bool) -> LockProgress {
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

    /// The five parity grids of `entry` (see the file header): blocks at wheel 0 spoke 0 and at the last wheel's
    /// spoke 1 (their shown hues at the target), the handle (code 0), the ring of pin 0 (held at the target) and an
    /// unheld dim peg (the first pin unheld at the start offsets; pin 0 packed unheld in its demanded hue when every
    /// pin holds there).
    static func clueGrids(_ entry: LockCurriculumEntry) -> [LocksmithClueGrid] {
        let target: LockPinUniforms = LockPinUniforms(level: entry.level, offsets: entry.target)
        let start: LockPinUniforms = LockPinUniforms(level: entry.level, offsets: entry.level.startOffsets)
        let wheelScale: Int = LockPartCodes.wheelScale
        let pinScale: Int = LockPartCodes.pinScale
        var grids: [LocksmithClueGrid] = []
        let lastWheel: Int = max(target.wheelHues.count - 1, 0)
        let blocks: [(name: String, wheel: Int, spoke: Int)] = [("block-w0s0", 0, 0), ("block-last-s1", lastWheel, 1)]
        for block in blocks {
            guard target.wheelHues.indices.contains(block.wheel),
                  target.wheelHues[block.wheel].indices.contains(block.spoke) else {
                Issue.record("\(entry.level.id): no spoke \(block.spoke) on wheel \(block.wheel)")
                continue
            }
            let hues: [Int] = target.wheelHues[block.wheel]
            grids.append(LocksmithClueGrid(name: block.name, program: GradientLocksmithShaders.wheelClueProgram,
                                           partClass: .glass, hue: ((hues[block.spoke] % 12) + 12) % 12,
                                           uvx: uvx(code: block.spoke + 1, scale: wheelScale),
                                           cell: LockClueSet.blockCell, wheelHues: hues, packed: target.packed,
                                           lift: 0, clued: true))
        }
        let firstHues: [Int] = target.wheelHues.first ?? []
        grids.append(LocksmithClueGrid(name: "handle", program: GradientLocksmithShaders.wheelClueProgram,
                                       partClass: .silver, hue: 0, uvx: 0, cell: LockClueSet.blockCell,
                                       wheelHues: firstHues, packed: target.packed, lift: 0, clued: false))
        let held: Float = target.packed.first ?? 0
        if held > 0.5 {
            grids.append(LocksmithClueGrid(name: "ring-p0", program: GradientLocksmithShaders.pinsClueProgram,
                                           partClass: .ring, hue: Int(held.rounded()) - 1,
                                           uvx: uvx(code: 1, scale: pinScale), cell: LockClueSet.pegCell,
                                           wheelHues: firstHues, packed: target.packed,
                                           lift: LockShading.headHeight, clued: true))
        } else {
            Issue.record("\(entry.level.id): pin 0 does not hold at the target (\(held))")
        }
        var dimPin: Int?
        for (pin, value) in start.packed.enumerated() where pin < entry.level.pins.count && value < -0.5 {
            dimPin = pin
            break
        }
        var packed: [Float] = start.packed
        if dimPin == nil, !target.dim.isEmpty {
            packed = target.packed
            packed[0] = -Float(target.dim[0] + 1)
            dimPin = 0
        }
        if let pin = dimPin {
            grids.append(LocksmithClueGrid(name: "dim-p\(pin)", program: GradientLocksmithShaders.pinsClueProgram,
                                           partClass: .dim, hue: -Int(packed[pin].rounded()) - 1,
                                           uvx: uvx(code: pin + 1, scale: pinScale), cell: LockClueSet.pegCell,
                                           wheelHues: firstHues, packed: packed, lift: 0, clued: true))
        }
        return grids
    }

    // MARK: - Level list (US2)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let progress: LockProgress = LockProgress.fresh
        let list: LockLevelList = LockLevelList(progress: progress)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only gl-001: \(locked) locked")

        let log: LocksmithGuideLog = LocksmithGuideLog()
        let view: GradientLocksmithLevelListView = GradientLocksmithLevelListView(list: list, progress: progress)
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
        #expect(view.accessibilityIdentifier == "gl.levels", "list identifier: \(view.accessibilityIdentifier ?? "")")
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
        #expect(view.identifier(number: 23) == "gl.level.023", "identifier form: \(view.identifier(number: 23))")
        let label23: String = view.cell(id: "gl-023")?.accessibilityLabel ?? ""
        #expect(label23.hasPrefix("Level 23, band 2, "), "level 23 label: \(label23)")

        let first = list.entries[0]
        let second = list.entries[1]
        #expect(first.id == "gl-001" && second.id == "gl-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["gl-001"], "the open cell reports its id: \(log.opened)")
        #expect(log.refusalTexts.isEmpty, "the open cell is not refused")
        view.select(second.id)
        #expect(log.lockedPrevious == [1], "the locked cell reports locked(previous: 1): \(log.lockedPrevious)")
        #expect(log.otherRefusals == 0, "no other refusal kind")
        #expect(log.opened == ["gl-001"], "the locked cell opens nothing")
        let text: String = log.refusalTexts.first ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")

        let solved: LockProgress = progress.recordSolve("gl-001", unaided: true)
        let solvedList: LockLevelList = LockLevelList(progress: solved)
        view.update(solvedList, progress: solved)
        view.layoutIfNeeded()
        let solvedLabel: String = solvedList.entries[0].accessibilityLabel
        #expect(view.cell(id: "gl-001")?.accessibilityLabel == solvedLabel, "updated label: \(solvedLabel)")
        view.select(second.id)
        #expect(log.opened == ["gl-001", "gl-002"], "gl-002 opens after gl-001 is solved: \(log.opened)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" level23=\"\(label23)\" solved=\"\(solvedLabel)\"")
    }

    // MARK: - Guide panel (US1, US3)

    @Test func guideViewAnnouncesAndReplacesFeedback() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(Self.celebrationID, in: curriculum)
        let log: LocksmithGuideLog = LocksmithGuideLog()
        let view: GradientLocksmithGuideView = GradientLocksmithGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        #expect(view.identifierPrefix == "gl", "the panel prefix: \(view.identifierPrefix)")
        #expect(view.accessibilityIdentifier == "gl.guide", "panel identifier: \(view.accessibilityIdentifier ?? "")")
        #expect(view.label.accessibilityIdentifier == "gl.guide.text", "text identifier")
        #expect(view.hintButton.accessibilityIdentifier == "gl.guide.hint", "hint button identifier")
        #expect(view.acknowledgeButton.accessibilityIdentifier == "gl.guide.acknowledge", "acknowledge identifier")

        let instruction: String = LockTutorial.text(stepID: "turn")
        let firstSentence: String = LockGuideFeedback.hintSentence(.unsolvable, level: entry.level)
        let secondSentence: String = LockGuideFeedback.hintSentence(.ready, level: entry.level)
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(Self.clueID, in: curriculum)
        let drawing: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(entry)
        drawing.setClues(true)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let fallbackActive: Bool = drawing.fallbackReason != nil
        #expect(fallbackActive, "the forced failure draws the Lambert fallback")
        #expect(host.lastError == nil, "the host keeps presenting")
        GradientLocksmithLitStillTests.finish(host, "fallback note")

        let notice: String? = LockComfortMapping.notice(cluesOn: true, fallbackActive: fallbackActive)
        #expect(notice == LockComfortMapping.fallbackNotice, "clues on under the fallback: \(notice ?? "nil")")
        #expect(LockComfortMapping.fallbackNotice == "Hue marks need the full renderer.", "the notice text")
        #expect(LockComfortMapping.notice(comfort: Self.comfort(clues: true), fallbackActive: fallbackActive)
                == notice, "the comfort form agrees")
        let offNotice: String? = LockComfortMapping.notice(cluesOn: false, fallbackActive: true)
        #expect(offNotice == nil, "clues off: no note")
        #expect(LockComfortMapping.notice(cluesOn: true, fallbackActive: false) == nil, "lit path: no note")

        let log: LocksmithGuideLog = LocksmithGuideLog()
        let panel: GradientLocksmithGuideView = GradientLocksmithGuideView()
        panel.announcer = { (text: String) in log.announcements.append(text) }
        panel.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        panel.show(instruction: LockTutorial.text(stepID: "turn"), card: nil, feedback: nil)
        #expect(panel.noteLabel.isHidden, "no note before the fallback")
        let before: Int = log.announcements.count
        panel.note = notice
        panel.layoutIfNeeded()
        #expect(panel.noteLabel.accessibilityIdentifier == "gl.guide.note", "note identifier")
        #expect(!panel.noteLabel.isHidden, "the note is shown under the fallback")
        #expect(panel.noteLabel.text == LockComfortMapping.fallbackNotice, "the note text")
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(Self.clueID, in: curriculum)
        let look: LockLook = try GradientLocksmithLitStillTests.look(0)
        #expect(GradientLocksmithShaders.wheelClueProgram == 8 && GradientLocksmithShaders.pinsClueProgram == 9,
                "the clue classes are 8 and 9")
        for program in [GradientLocksmithShaders.wheelClueProgram, GradientLocksmithShaders.pinsClueProgram] {
            let source: String = GradientLocksmithShaders.fragment(program: program)
            #expect(source.contains("LOCK_CLUE") && source.contains("vc_hueClueSurface("),
                    "program \(program) defines LOCK_CLUE and draws the shared clue")
        }
        for program in 0...7 {
            #expect(!GradientLocksmithShaders.fragment(program: program).contains("#define LOCK_CLUE"),
                    "program \(program) defines no clue")
        }

        let grids: [LocksmithClueGrid] = Self.clueGrids(entry)
        #expect(grids.count == 5, "\(grids.count) clue grids, not 5")
        for grid in grids {
            let cell: Double = grid.cell
            #expect(cell > 0 && cell.isFinite, "\(grid.name): the clue cell is positive: \(cell)")
            let span: Double = Self.cellsPerHalf * cell
            // A ring needs every fragment at or above the head height; the others sit at the origin's height.
            let liftY: Double = grid.lift > 0 ? grid.lift + span + 0.5 * cell : 0
            let offset: SIMD3<Double> = SIMD3<Double>(0.37 * cell, 0.61 * cell + liftY, 0.29 * cell)
            let scene: GradientLocksmithClueGridScene = GradientLocksmithClueGridScene(
                look: look, grid: grid, uvy: Self.gridArc, span: span, offset: offset)
            let host: RenderHost = try RenderHost(scene: scene)
            host.view.frame = CGRect(x: 0, y: 0, width: Self.gridPoints, height: Self.gridPoints)
            host.view.layoutIfNeeded()
            let drawn: Bool = host.renderOneFrame(present: false)
            #expect(drawn, "\(grid.name): grid drawn")
            #expect(scene.errorMessage == nil, "\(grid.name): \(scene.errorMessage ?? "")")
            let pixels: [UInt8] = host.readPixels()
            let size: (width: Int, height: Int) = host.pixelSize
            GradientLocksmithLitStillTests.finish(host, "clue-parity \(grid.name)")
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
                    let coverage: Double = LockShading.clueCoverage(grid.partClass, position: position,
                                                                    normal: unit, hue: grid.hue)
                    let clued: SIMD3<Double> = LockShading.color(class: grid.partClass, normal: unit,
                                                                 toViewer: toViewer, look: look, hue: grid.hue,
                                                                 arc: Self.gridArc, beat: 0, highlight: 0,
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
            print("PROBE guide-clue-parity \(grid.name) max=\(worst) hue=\(grid.hue) class=\(grid.partClass) "
                  + "compared=\(compared) skipped=\(skipped) darkened=\(darkened)")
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(Self.clueID, in: curriculum)
        let plainDrawing: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(entry)
        plainDrawing.setBeat(0)
        let plainHost: RenderHost = try RenderHost(scene: plainDrawing)
        let untouched: StillImage = try plainHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        GradientLocksmithLitStillTests.finish(plainHost, "clues-off plain")

        let drawing: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(entry)
        drawing.setBeat(0)
        drawing.setClues(false)
        let host: RenderHost = try RenderHost(scene: drawing)
        let off: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(true)
        let on: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let wheelCount: Int = entry.level.wheels.count
        var clueWheels: Int = 0
        for w in 0..<wheelCount
        where drawing.programClass(.wheel, w) == GradientLocksmithShaders.wheelClueProgram {
            clueWheels += 1
        }
        let cluePins: Bool = drawing.programClass(.pins, 0) == GradientLocksmithShaders.pinsClueProgram
        drawing.setClues(false)
        let offAgain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var baseWheels: Int = 0
        for w in 0..<wheelCount where drawing.programClass(.wheel, w) == GradientLocksmithShaders.wheelProgram {
            baseWheels += 1
        }
        let basePins: Bool = drawing.programClass(.pins, 0) == GradientLocksmithShaders.pinsProgram
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        GradientLocksmithLitStillTests.finish(host, "clues-off")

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
              + "brighter=\(brighter) clueWheels=\(clueWheels)/\(wheelCount) cluePins=\(cluePins) "
              + "baseWheels=\(baseWheels)/\(wheelCount) basePins=\(basePins)")
        #expect(off == untouched, "setClues(false) leaves the frame bit-identical")
        #expect(offAgain == untouched, "switching clues off again restores the frame")
        #expect(on != untouched, "clues on change the frame")
        #expect(wheelCount > 0 && clueWheels == wheelCount, "clues on draw every wheel in class 8: \(clueWheels)")
        #expect(cluePins, "clues on draw the pins in class 9")
        #expect(baseWheels == wheelCount, "clues off draw every wheel in class 0: \(baseWheels)")
        #expect(basePins, "clues off draw the pins in class 1")
    }

    // MARK: - Reduce Motion (SC-006)

    @Test func reduceMotionHoldsTheFrame() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.flashEntry(curriculum)
        #expect(GradientLocksmithLitStillTests.beltCount(entry.level) > 0, "\(entry.level.id) has a belt to pulse")
        let look: LockLook = try GradientLocksmithLitStillTests.look(0)
        let scene: EffectScene = GradientLocksmithLitDrawing.effectScene(level: entry.level, offsets: entry.target,
                                                                         look: look, reduceFlashing: false)
        guard let drawing = GradientLocksmithLitDrawing.litDrawing(of: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        drawing.setClues(true)
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = GradientLocksmithLitStillTests.flashSize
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
        GradientLocksmithLitStillTests.finish(host, "reduce-motion")
        print("PROBE guide-motion \(entry.level.id) equal=\(first == second) animated=\(first != moving) "
              + "beats=\(Self.halfSecondBeats)")
        #expect(first == second, "Reduce Motion: frames 0.5 s apart are byte-equal")
        #expect(first != moving, "without Reduce Motion the belt pulse moves")
    }

    // MARK: - Reduced glow graph (FR-010)

    @Test func reducedGraphIsTheSharedOne() throws {
        var line: String = "PROBE guide-graph"
        for tier in 0...3 {
            let look: LockLook = try GradientLocksmithLitStillTests.look(tier)
            let graph: EffectGraphDescription = GradientLocksmithLitDrawing.graph(look: look, reduceFlashing: true)
            if let glow = look.glow {
                let shared: EffectGraphDescription = glow.graph(reduceFlashing: true)
                #expect(graph == shared, "tier \(tier): the drawing's graph is the shared reduced graph")
                var ids: [String] = []
                for pass in graph.passes { ids.append(pass.id) }
                #expect(ids.contains(GlowSetting.flashLimitPassID), "tier \(tier): the flash limit runs: \(ids)")
                line += " tier\(tier)=\(ids.joined(separator: ","))"
            } else {
                #expect(graph == GradientLocksmithLitDrawing.passThroughGraph, "tier \(tier): no glow, pass-through")
                line += " tier\(tier)=pass-through"
            }
        }
        print(line)
    }

    // MARK: - Progress digest (SC-007)

    @Test func progressDigestMatchesTheHost() {
        // The 6 progresses of the fixture, in fixture order, built by the shared operations (the Spires form).
        var progresses: [(name: String, progress: LockProgress)] = []
        progresses.append((name: "fresh", progress: LockProgress.fresh))

        // "first-solve": gl-001 opened and solved unaided, tutorial at step 2.
        let first: LockProgress = Self.openAndSolve(LockProgress.fresh, Self.id(1), unaided: true)
        progresses.append((name: "first-solve", progress: first.setTutorialStep(2)))

        // "chain-1-5": gl-001 … gl-005 solved (gl-002 and gl-004 unaided), gl-006 opened, tutorial finished.
        var chain: LockProgress = LockProgress.fresh
        for n in 1...5 { chain = Self.openAndSolve(chain, Self.id(n), unaided: n == 2 || n == 4) }
        switch chain.open(Self.id(6)) {
        case .success(let opened): chain = opened
        case .failure(let refusal): Issue.record("gl-006 refused: \(refusal)")
        }
        progresses.append((name: "chain-1-5", progress: chain.setTutorialStep(4)))

        // "band1-skip-card": gl-001 … gl-010 and gl-021 (unaided), its card seen.
        var skip: LockProgress = LockProgress.fresh
        for n in 1...10 { skip = Self.openAndSolve(skip, Self.id(n), unaided: false) }
        skip = Self.openAndSolve(skip, Self.id(21), unaided: true)
        progresses.append((name: "band1-skip-card", progress: skip.markCardSeen(Self.id(21)).setTutorialStep(4)))

        // "band4-skip": 10 levels of each of bands 1 … 4 and gl-081 (gl-061 and gl-081 unaided), the cards of the
        // four band openers seen.
        var band4: [Int] = []
        for start in [1, 21, 41, 61] {
            for n in start..<(start + 10) { band4.append(n) }
        }
        band4.append(81)
        var bands: LockProgress = LockProgress.fresh
        for n in band4 { bands = Self.openAndSolve(bands, Self.id(n), unaided: n == 61 || n == 81) }
        for n in [21, 41, 61, 81] { bands = bands.markCardSeen(Self.id(n)) }
        progresses.append((name: "band4-skip", progress: bands.setTutorialStep(4)))

        // "all-100": every level solved in order (unaided unless the number is a multiple of 3), the 8 cards seen.
        var all: LockProgress = LockProgress.fresh
        for n in 1...100 { all = Self.openAndSolve(all, Self.id(n), unaided: n % 3 != 0) }
        for card in LockLevelRules.cardIDs { all = all.markCardSeen(card) }
        progresses.append((name: "all-100", progress: all.setTutorialStep(4)))

        let freshText: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        #expect(LockProgress.fresh.encoded() == Data(freshText.utf8), "the fresh progress's canonical bytes")
        #expect(Self.id(23) == "gl-023", "the id form: \(Self.id(23))")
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let folder: String? = Self.stillsFolder
        let look: LockLook = try GradientLocksmithLitStillTests.look(0)
        var digests: Set<String> = []

        // Two clued parts carry equal clues exactly when they carry the same hue (clarification 1).
        var mismatches: Int = 0
        for a in 0..<HueStep.count {
            for b in 0..<HueStep.count where (LockClueSet.clue(hue: a) == LockClueSet.clue(hue: b)) != (a == b) {
                mismatches += 1
            }
        }
        #expect(mismatches == 0, "equal clues exactly for equal hues (\(mismatches) mismatches)")

        for id in Self.clueStillIDs {
            let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(id, in: curriculum)
            let scene: EffectScene = GradientLocksmithLitDrawing.effectScene(level: entry.level, offsets: entry.target,
                                                                             look: look, reduceFlashing: false)
            guard let drawing = GradientLocksmithLitDrawing.litDrawing(of: scene) else {
                Issue.record("\(id): the effect scene holds no lit drawing")
                continue
            }
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: scene)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setClues(true)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            GradientLocksmithLitStillTests.finish(host, "clue still \(id)")

            let grey: StillImage = Self.greyscale(image)
            let greyPlain: StillImage = Self.greyscale(plain)
            var changed: Int = 0
            for p in 0..<(grey.width * grey.height) where grey.rgba[p * 4] != greyPlain.rgba[p * 4] {
                changed += 1
            }
            print("PROBE guide-grey \(id) changed=\(changed) wheels=\(entry.level.wheels.count) "
                  + "pins=\(entry.level.pins.count)")
            #expect(changed > 0, "\(id): the clues show in greyscale")
            let digest: String = try Self.publish(image, name: "\(id)-clues", folder: folder)
            digests.insert(digest)
        }
        #expect(digests.count == Self.clueStillIDs.count, "the three clue stills differ")

        // The Reduce Flashing celebration end frame of gl-001.
        let celebrated: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(Self.celebrationID,
                                                                                       in: curriculum)
        let calm: EffectScene = GradientLocksmithLitDrawing.effectScene(level: celebrated.level,
                                                                        offsets: celebrated.target, look: look,
                                                                        reduceFlashing: true)
        guard let calmDrawing = GradientLocksmithLitDrawing.litDrawing(of: calm) else {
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
        GradientLocksmithLitStillTests.finish(calmHost, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        try Self.publish(end, name: "\(Self.celebrationID)-celebration-reduced", folder: folder)

        // The first view of gl-082 at 390 × 844 (FR-012, SC-008): the start offsets the level opens with.
        let framed: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(Self.portraitID, in: curriculum)
        let start: LockOffsets = framed.level.startOffsets
        let snapshot: LockSceneSnapshot = try GradientLocksmithSceneCompiler.compile(framed.level, offsets: start,
                                                                                     tier: 0)
        let aspect: Double = Double(Self.portraitWidth) / Double(Self.portraitHeight)
        let interaction: GradientLocksmithInteraction = GradientLocksmithInteraction(level: framed.level,
                                                                                     snapshot: snapshot,
                                                                                     aspect: aspect)
        let camera: OrbitCamera = interaction.camera
        let square: OrbitCamera = GradientLocksmithSceneCompiler.camera(snapshot)
        #expect(camera.distance > square.distance, "the portrait first view stands farther back than the square one")
        let matrix: Mat4 = camera.projection(aspect: aspect) * camera.view()
        var headOutside: Int = 0
        var heads: Int = 0
        var wheelOutside: Int = 0
        var wheelVertices: Int = 0
        for part in snapshot.parts where part.kind == .pins || part.kind == .wheel {
            for point in part.mesh.positions {
                let clip: Vec4 = matrix * Vec4(point, 1)
                let inside: Bool = clip.w > 1e-9 && abs(clip.x / clip.w) <= 1 && abs(clip.y / clip.w) <= 1
                if part.kind == .wheel {
                    wheelVertices += 1
                    if !inside { wheelOutside += 1 }
                } else if Double(point.y) >= LockShading.headHeight {
                    heads += 1
                    if !inside { headOutside += 1 }
                }
            }
        }
        print("PROBE guide-portrait \(Self.portraitID) distance=\(camera.distance) square=\(square.distance) "
              + "headVertices=\(heads) headOutside=\(headOutside) wheelVertices=\(wheelVertices) "
              + "wheelOutside=\(wheelOutside)")
        #expect(heads > 0, "\(Self.portraitID) has peg head vertices")
        #expect(headOutside == 0, "every peg head vertex is inside the portrait first view (\(headOutside) outside)")
        let portrait: EffectScene = GradientLocksmithLitDrawing.effectScene(level: framed.level, offsets: start,
                                                                            look: look, reduceFlashing: false)
        guard let portraitDrawing = GradientLocksmithLitDrawing.litDrawing(of: portrait) else {
            Issue.record("\(Self.portraitID): the effect scene holds no lit drawing")
            return
        }
        portraitDrawing.camera = camera
        portraitDrawing.setBeat(0)
        let portraitHost: RenderHost = try RenderHost(scene: portrait)
        let tall: StillImage = try portraitHost.renderOffscreen(width: Self.portraitWidth,
                                                                height: Self.portraitHeight, time: 0)
        #expect(portraitDrawing.fallbackReason == nil, "portrait: \(portraitDrawing.fallbackReason ?? "")")
        #expect(portrait.lastError == nil, "portrait: \(String(describing: portrait.lastError))")
        GradientLocksmithLitStillTests.finish(portraitHost, "portrait still")
        #expect(tall.width == Self.portraitWidth && tall.height == Self.portraitHeight, "portrait size")
        try Self.publish(tall, name: "\(Self.portraitID)-portrait", folder: folder)
    }
}
#endif
