// PrismSymphonyGuideTests — feature R03-G03-07 T-R03G0307-021 (agent H) (FR-R03G0307-008, 009, 010, 011;
// SC-R03G0307-005, SC-R03G0307-006, SC-R03G0307-008; US2, US4, US5; research D3, D5, D9, D10, analyze A3;
// contracts/guide.md §VisualCoreUI, §Prism Symphony Scene, §iOS (Prism)). Simulator tests of the Prism guide views,
// the hue clues of the lit drawing and the calm visuals, modelled on Ripple Clockwork's R03-G02-07 guide tests:
//   - levelListShowsEveryLevelAndRefusesLocked (US2): `PrismSymphonyLevelListView` (the shared `LevelListView` over
//     `PrismLevelRules`) of a fresh `PrismProgress` holds 100 cells labelled with the `PrismLevelList` entries' labels
//     and identified "ps.level.001" … "ps.level.100"; ps-001 reports `onOpen("ps-001")`, the locked ps-002 reports
//     `locked(previous: 1)`; after solving ps-001 unaided ps-002 opens. Prints `PROBE guide-view …`.
//   - guideViewAnnouncesAndReplacesFeedback (US1, US3): `PrismSymphonyGuideView()` (prefix "ps") announces the
//     instruction, the ps-022 idea card and each new sentence once; a newer sentence replaces the older one.
//     Prints `PROBE guide-feedback …`.
//   - fallbackNoteShowsUnderTheUnlitFallback (research D3): a lit drawing forced to fall back with clues on gives
//     `PrismComfortMapping.notice(comfort:fallbackActive: true)` = `fallbackNotice`, shown once in the panel's note
//     ("ps.guide.note") and announced once; no fallback or clues off gives nil and hides the note.
//     Prints `PROBE guide-note …`.
//   - clueShadingMatchesTheTwin (SC-005; research D5): the production voice and ring fragments drawn full-screen by a
//     test vertex stage whose varyings are linear in the screen position, once per distinct voice hue step of ps-061
//     at its target and once per fixed-root ring, with the clue uniforms on; every pixel is within 2/255 of
//     `PrismShading.shade(…, clueCoverage:)`; pixels within 1 % of a clue-cell edge (where `fract` wraps) are skipped
//     and counted. Prints `PROBE guide-clue-parity <kind> <index> max=<n> …`.
//   - cluesOffLeaveTheFrameUnchanged (research D5): ps-061 lit with no `setClues` equals the frame with
//     `setClues(false, roots:)` byte for byte; clues on only darken; switching off again restores the first frame.
//     Prints `PROBE guide-clues-off …`.
//   - reduceMotionHoldsTheFrame (SC-006; research D9): with `setComfort` of Reduce Motion the frames of ps-041
//     at beats 0 and 30 (0.5 s apart at 60 Hz) are byte-equal; without it they differ. Prints `PROBE guide-motion …`.
//   - reducedGraphIsTheSharedOne (analyze A3): the iOS glow graph with Reduce Flashing equals the look's
//     `GlowSetting.graph(reduceFlashing: true)` at every tier with glow (pass-through without) and holds the
//     flash-limit pass. Prints `PROBE guide-graph …`.
//   - closeUpCluesShowAVoiceSegment (SC-008): a close-up of the widest segment of voice A of ps-061; at least a tenth
//     of the lit tube pixels of that segment are darkened by the clue, and no channel brightens.
//   - guideStills (SC-005, SC-008; research D10): the greyscale clue frames of ps-022, ps-041 and ps-061
//     (presentation scene, tier 0, target setting, beat 0, 256 × 256 px, clues on), whose voice pixels differ in
//     greyscale from the clues-off frame, and the Reduce Flashing celebration end frame of ps-001 (the reduced curve
//     `GuideCelebration.glowFactor(t:reduced: true)` over 1 s at 60 Hz, ending at 1.25). Two segments carry equal
//     clues exactly when they carry equal hues.
// Every still prints `PROBE guide-still <name> sha256=<hex>` of its PNG bytes; only when `VC_WRITE_STILLS` names a
// folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`, pointed at docs/apps/prism-symphony/stills-guide/<runtime>/)
// is it written there as <name>.png (guide-ps-022-clues, guide-ps-041-clues, guide-ps-061-clues,
// guide-ps-061-closeup-voice-a, guide-ps-001-celebration). Every host is destroyed with no leaked GPU object. No
// wall-clock assertion. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-008 (agent K) (research D9, lift M8): the VC_WRITE_STILLS read is the shared
// `RegressionFixtures.stillsFolder`; the runner's TEST_RUNNER_VC_WRITE_STILLS fallback stays (the shared switch does
// not read it). Every PROBE line and written still is unchanged.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreShaderSource
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import PrismSymphonyExperience

/// Records what the Prism guide views report through their closures (test only).
@MainActor final class PrismGuideLog {
    var opened: [String] = []
    var refusalTexts: [String] = []
    var lockedPrevious: [Int] = []
    var otherRefusals: Int = 0
    var announcements: [String] = []
    var hints: Int = 0
    var acknowledgements: Int = 0
}

/// The production fragment of one part class drawn full-screen with varyings linear in the screen position (test
/// only): s = NDC xy, `v_world` = (s · span + offset.xy, offset.z), `v_normal` = (0.6 s, 1), `v_toViewer` =
/// (0.25 sx, −0.2 sy, 1), `v_uv` = (uvx, 0.5). Binds the look, the role, beat 0, the ring state, `u_highlight` = 0
/// and the clue uniforms (on, with `ringClue` for a ring) with the production writers of `PrismSymphonyShaders`.
@MainActor final class PrismSymphonyClueGridScene: RenderScene {
    let look: PrismLook
    let partClass: PrismPartClass
    let role: SIMD3<Double>
    let uvx: Double
    let sounded: Bool
    let chord: SIMD3<Double>
    let ringClue: HueGlyphClue?
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: PrismLook, partClass: PrismPartClass, role: SIMD3<Double>, uvx: Double, sounded: Bool,
         chord: SIMD3<Double>, ringClue: HueGlyphClue?, span: Double, offset: SIMD3<Double>) {
        self.look = look
        self.partClass = partClass
        self.role = role
        self.uvx = uvx
        self.sounded = sounded
        self.chord = chord
        self.ringClue = ringClue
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
            v_uv = vec2(\(f(uvx)), 0.5);
            gl_Position = vec4(s, 0.0, 1.0);
        }
        """
    }

    func setup(_ context: RenderContext) throws {
        do {
            program = try context.resources.program(vertex: vertex,
                                                    fragment: PrismSymphonyShaders.fragment(partClass: partClass),
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "ps-clue-grid.vert",
                                                    fragmentName: "ps-clue-grid.frag")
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
        PrismSymphonyShaders.setRole(program, role: role)
        PrismSymphonyShaders.setLookUniforms(program, look: look, partClass: partClass)
        PrismSymphonyShaders.setBeat(program, beat: 0, look: look)
        PrismSymphonyShaders.setRing(program, sounded: sounded, chord: chord)
        PrismSymphonyShaders.setHighlight(program, gain: 0)
        PrismSymphonyGuideTests.bindClue(program, ringClue: ringClue)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct PrismSymphonyGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level of the parity, clues-off and close-up checks (a fixed root, research D10).
    static let rootID: String = "ps-061"
    /// The level of the Reduce Motion frames.
    static let motionID: String = "ps-041"
    /// The levels drawn as clue stills (a shared prism; linked neighbours; a fixed root).
    static let clueStillIDs: [String] = ["ps-022", "ps-041", "ps-061"]
    /// The level drawn as the celebration still.
    static let celebrationID: String = "ps-001"
    /// The reduced celebration's end factor (1 + 0.25 · min(t / 1, 1) at t = 1).
    static let celebrationEnd: Double = 1.25
    /// The frames of the reduced celebration curve (1 s at 60 Hz, both ends included).
    static let celebrationFrames: Int = 60
    /// The second beat of the Reduce Motion pair: 0.5 s at 60 frames per second.
    static let halfSecondBeats: Int = 30
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// A pixel whose wrapped clue coordinate |p| exceeds this lies on a cell edge and is skipped.
    static let wrapMargin: Double = 0.99
    /// The parity grid spans this many clue cells per half width.
    static let cellsPerHalf: Double = 2.5
    /// The list view's frame, points (tall, so every cell is laid out).
    static let listFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 3000)
    /// The close-up eye distance in tube radii.
    static let closeUpRadii: Double = 12
    /// An encoded channel sum above this marks a lit pixel of a close-up.
    static let litSum: Int = 30
    /// The least lit tube pixels of the close-up.
    static let minimumCloseUpPixels: Int = 2_000

    // MARK: - Helpers

    /// Writes the clue uniforms of one parity draw: clues on, the shared cell, antialias and darkening, and the ring's
    /// root clue (none for a voice, which derives its clue per fragment). The one call site the lead adapts to the
    /// `PrismSymphonyShaders` clue writer of T-R03G0307-018.
    static func bindClue(_ program: ShaderProgram, ringClue: HueGlyphClue?) {
        PrismSymphonyShaders.setClue(program, on: true, root: ringClue)
    }

    /// The twin of one parity pixel: `PrismShading.shade` with the clue coverage of the part class at `position`.
    /// The one call site the lead adapts to the final `PrismShading` clue overload.
    static func twin(_ partClass: PrismPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                     toViewer: SIMD3<Double>, look: PrismLook, uvx: Double, position: SIMD3<Double>, sounded: Bool,
                     chord: SIMD3<Double>, ringClue: HueGlyphClue?) -> (clued: SIMD3<Double>, plain: SIMD3<Double>) {
        let coverage: Double = PrismShading.clueCoverage(partClass, position: position, normal: normal, uvx: uvx,
                                                         ringClue: ringClue)
        let clued: SIMD3<Double> = PrismShading.shade(partClass, role: role, normal: normal, toViewer: toViewer,
                                                      look: look, uvx: uvx, x: position.x, beat: 0,
                                                      sounded: sounded, chord: chord, clueCoverage: coverage)
        let plain: SIMD3<Double> = PrismShading.shade(partClass, role: role, normal: normal, toViewer: toViewer,
                                                      look: look, uvx: uvx, x: position.x, beat: 0,
                                                      sounded: sounded, chord: chord)
        return (clued, plain)
    }

    /// Sets the celebration glow factor of `drawing` for the next frame. The one call site the lead adapts to the
    /// Prism celebration writer (Ripple and Helix: `setCelebration(factor:)`).
    static func celebrate(_ drawing: PrismSymphonyLitDrawing, factor: Double) {
        drawing.setCelebration(factor: factor)
    }

    /// The root clues of `level`'s fixed-root rings, keyed by junction index (`PrismClueSet.ring(root:)`).
    static func roots(_ level: PrismSymphonyLevel) -> [Int: HueGlyphClue] {
        var out: [Int: HueGlyphClue] = [:]
        for j in level.junctions.indices {
            guard let raw = level.junctions[j].root, let step = HueStep(raw) else { continue }
            if let clue = PrismClueSet.ring(root: step) { out[j] = clue }
        }
        return out
    }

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

    /// The part `kind` number `index` of `snapshot`, nil when it has none.
    static func part(_ snapshot: PrismSceneSnapshot, kind: PrismPartKind, index: Int) -> PrismScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The centre of the axis-aligned box of `positions` (zero when empty).
    static func centre(_ positions: [Vec3]) -> Vec3 {
        guard let first = positions.first else { return Vec3(0, 0, 0) }
        var low: Vec3 = first
        var high: Vec3 = first
        for p in positions {
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }
        return Vec3((low.x + high.x) / 2, (low.y + high.y) / 2, (low.z + high.z) / 2)
    }

    /// A comfort with clues `clues`, Reduce Flashing `reduceFlashing` and Reduce Motion `reduceMotion`, shell choices
    /// on or off, the system flags standard.
    static func comfort(clues: Bool, reduceFlashing: Bool = false, reduceMotion: Bool = false) -> GuideComfort {
        GuideComfort(settings: GuideSettings(tutorial: true, clues: clues ? .on : .off),
                     shellReduceFlashing: reduceFlashing ? .on : .off,
                     shellReduceMotion: reduceMotion ? .on : .off, system: GuideSystemFlags.standard)
    }

    // MARK: - Level list (US2)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let progress: PrismProgress = PrismProgress.fresh
        let list: PrismLevelList = PrismLevelList(progress: progress)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only ps-001: \(locked) locked")

        let log: PrismGuideLog = PrismGuideLog()
        let view: PrismSymphonyLevelListView = PrismSymphonyLevelListView(list: list, progress: progress)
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
        #expect(view.accessibilityIdentifier == "ps.levels", "list identifier: \(view.accessibilityIdentifier ?? "")")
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
        #expect(view.identifier(number: 23) == "ps.level.023", "identifier form: \(view.identifier(number: 23))")

        let first = list.entries[0]
        let second = list.entries[1]
        #expect(first.id == "ps-001" && second.id == "ps-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["ps-001"], "the open cell reports its id: \(log.opened)")
        #expect(log.refusalTexts.isEmpty, "the open cell is not refused")
        view.select(second.id)
        #expect(log.lockedPrevious == [1], "the locked cell reports locked(previous: 1): \(log.lockedPrevious)")
        #expect(log.otherRefusals == 0, "no other refusal kind")
        #expect(log.opened == ["ps-001"], "the locked cell opens nothing")
        let text: String = log.refusalTexts.first ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")

        let solved: PrismProgress = progress.recordSolve("ps-001", unaided: true)
        let solvedList: PrismLevelList = PrismLevelList(progress: solved)
        view.update(solvedList, progress: solved)
        view.layoutIfNeeded()
        let solvedLabel: String = solvedList.entries[0].accessibilityLabel
        #expect(view.cell(id: "ps-001")?.accessibilityLabel == solvedLabel, "updated label: \(solvedLabel)")
        #expect(view.cell(id: "ps-001")?.symbol == .filledRing(unaided: true), "ps-001 shows the unaided ring")
        view.select(second.id)
        #expect(log.opened == ["ps-001", "ps-002"], "ps-002 opens after ps-001 is solved: \(log.opened)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" second=\"\(second.accessibilityLabel)\" "
              + "solved=\"\(solvedLabel)\"")
    }

    // MARK: - Guide panel (US1, US3)

    @Test func guideViewAnnouncesAndReplacesFeedback() {
        let log: PrismGuideLog = PrismGuideLog()
        let view: PrismSymphonyGuideView = PrismSymphonyGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.onHint = { log.hints += 1 }
        view.onAcknowledge = { log.acknowledgements += 1 }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        #expect(view.accessibilityIdentifier == "ps.guide", "panel identifier: \(view.accessibilityIdentifier ?? "")")
        #expect(view.label.accessibilityIdentifier == "ps.guide.text", "text identifier")
        #expect(view.hintButton.accessibilityIdentifier == "ps.guide.hint", "hint button identifier")

        let instruction: String = PrismTutorial.text(stepID: "turn")
        let card: String? = PrismTutorial.ideaCard(levelID: "ps-022", progress: PrismProgress.fresh, enabled: true)
        let firstSentence: String = PrismHint.notFound.text
        let secondSentence: String = PrismHint.ready.text
        #expect(!instruction.isEmpty, "the tutorial has a turn step")
        #expect(card != nil, "ps-022 has an idea card")
        #expect(firstSentence != secondSentence, "two different feedback sentences")

        view.show(instruction: instruction, card: nil, feedback: nil)
        #expect(log.announcements == [instruction], "the instruction is announced: \(log.announcements)")
        view.show(instruction: instruction, card: card, feedback: nil)
        #expect(view.shownText == card, "the idea card wins over the instruction")
        view.show(instruction: instruction, card: card, feedback: firstSentence)
        #expect(log.announcements.last == firstSentence, "the first sentence is announced: \(log.announcements)")
        let afterFirst: Int = log.announcements.count
        view.show(instruction: instruction, card: card, feedback: firstSentence)
        #expect(log.announcements.count == afterFirst, "an unchanged sentence is not announced again")
        view.show(instruction: instruction, card: card, feedback: secondSentence)
        #expect(log.announcements.last == secondSentence, "the new sentence is announced: \(log.announcements)")
        #expect(log.announcements.count == afterFirst + 1, "one announcement per new sentence")
        view.layoutIfNeeded()
        let texts: [String] = Self.shownTexts(view)
        #expect(texts.contains(secondSentence), "the new sentence is shown: \(texts)")
        #expect(!texts.contains(firstSentence), "the previous sentence is replaced: \(texts)")
        #expect(view.shownText == secondSentence, "shownText is the newest sentence")

        view.hintLevel = 2
        let value: String = view.hintButton.accessibilityValue ?? ""
        #expect(value == "Level 2 of 3", "hint value: \(value)")
        #expect(view.hintButton.allTargets.contains(view), "the Hint button is wired to the guide")
        #expect(view.acknowledgeButton.allTargets.contains(view), "the Got it button is wired to the guide")
        view.requestHint()
        view.acknowledge()
        #expect(log.hints == 1, "the hint button calls onHint once")
        #expect(log.acknowledgements == 1, "the acknowledge button calls onAcknowledge once")
        print("PROBE guide-feedback announcements=\(log.announcements.count) hints=\(log.hints) "
              + "acknowledged=\(log.acknowledgements) shown=\"\(view.shownText ?? "")\"")
    }

    // MARK: - Fallback note (research D3)

    @Test func fallbackNoteShowsUnderTheUnlitFallback() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(Self.rootID, in: curriculum)
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry)
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                       settings: entry.target, look: look,
                                                                       reduceFlashing: false)
        drawing.setClues(true, roots: Self.roots(entry.level))
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let fallbackActive: Bool = drawing.fallbackReason != nil
        #expect(fallbackActive, "the forced failure draws the unlit fallback")
        #expect(host.lastError == nil, "the host keeps presenting")
        PrismSymphonyLitStillTests.finish(host, "fallback note")

        let cluesOn: GuideComfort = Self.comfort(clues: true)
        let cluesOff: GuideComfort = Self.comfort(clues: false)
        let notice: String? = PrismComfortMapping.notice(comfort: cluesOn, fallbackActive: fallbackActive)
        #expect(notice == PrismComfortMapping.fallbackNotice, "clues on under the fallback: \(notice ?? "nil")")
        #expect(PrismComfortMapping.fallbackNotice == "Hue marks need the full renderer.", "the notice text")
        #expect(PrismComfortMapping.notice(comfort: cluesOff, fallbackActive: true) == nil, "clues off: no note")
        #expect(PrismComfortMapping.notice(comfort: cluesOn, fallbackActive: false) == nil, "lit path: no note")

        let log: PrismGuideLog = PrismGuideLog()
        let panel: PrismSymphonyGuideView = PrismSymphonyGuideView()
        panel.announcer = { (text: String) in log.announcements.append(text) }
        panel.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        let instruction: String = PrismTutorial.text(stepID: "turn")
        panel.show(instruction: instruction, card: nil, feedback: nil)
        #expect(panel.noteLabel.isHidden, "no note before the fallback")
        let before: Int = log.announcements.count
        panel.note = notice
        panel.layoutIfNeeded()
        #expect(panel.noteLabel.accessibilityIdentifier == "ps.guide.note", "note identifier")
        #expect(!panel.noteLabel.isHidden, "the note is shown under the fallback")
        #expect(panel.noteLabel.text == PrismComfortMapping.fallbackNotice, "the note text")
        #expect(log.announcements.count == before + 1, "the note is announced once")
        #expect(log.announcements.last == PrismComfortMapping.fallbackNotice, "the announced note")
        panel.note = notice
        #expect(log.announcements.count == before + 1, "an unchanged note is not announced again")
        panel.show(instruction: instruction, card: nil, feedback: PrismHint.ready.text)
        #expect(panel.note == PrismComfortMapping.fallbackNotice, "a sentence never replaces the note")
        #expect(panel.shownText == PrismHint.ready.text, "the note never replaces the sentence")
        panel.note = PrismComfortMapping.notice(comfort: cluesOff, fallbackActive: fallbackActive)
        #expect(panel.noteLabel.isHidden, "clues off hide the note")
        print("PROBE guide-note fallback=\(fallbackActive) note=\"\(notice ?? "nil")\" "
              + "announcements=\(log.announcements.count) reason=\"\(drawing.fallbackReason ?? "nil")\"")
    }

    // MARK: - Clue parity (SC-005, research D5)

    @Test func clueShadingMatchesTheTwin() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(Self.rootID, in: curriculum)
        let level: PrismSymphonyLevel = entry.level
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let cell: Double = PrismClueSet.cell
        #expect(cell > 0 && cell.isFinite, "the clue cell is positive: \(cell)")

        // One grid per distinct voice hue step at the target, then one per fixed-root ring.
        var steps: [Int] = []
        let segments: [[HueStep]] = PrismClueSet.segments(level: level, settings: entry.target)
        for voice in segments {
            for step in voice where !steps.contains(step.rawValue) { steps.append(step.rawValue) }
        }
        steps.sort()
        let states: PrismRingStates = PrismRingStates(level: level, settings: entry.target)
        let roots: [Int: HueGlyphClue] = Self.roots(level)
        #expect(!steps.isEmpty, "\(Self.rootID): the voices carry hue steps")
        #expect(!roots.isEmpty, "\(Self.rootID): a ring has a fixed root")

        struct Grid {
            let name: String
            let partClass: PrismPartClass
            let role: SIMD3<Double>
            let uvx: Double
            let sounded: Bool
            let chord: SIMD3<Double>
            let ringClue: HueGlyphClue?
        }
        var grids: [Grid] = []
        for step in steps {
            grids.append(Grid(name: "voice \(step)", partClass: .voice, role: PrismColorRole.voiceA.linear,
                              uvx: Double(step) / Double(HueStep.count), sounded: false, chord: .zero,
                              ringClue: nil))
        }
        for j in roots.keys.sorted() {
            let sounded: Bool = states.sounded.indices.contains(j) ? states.sounded[j] : false
            let chord: SIMD3<Double> = states.chord.indices.contains(j) ? states.chord[j] : PrismLook.unsoundedGrey
            grids.append(Grid(name: "ring \(j)", partClass: .ring, role: PrismColorRole.ring.linear, uvx: 0,
                              sounded: sounded, chord: chord, ringClue: roots[j]))
        }

        let span: Double = Self.cellsPerHalf * cell
        let offset: SIMD3<Double> = SIMD3<Double>(0.37 * cell, 0.61 * cell, 0.29 * cell)
        for grid in grids {
            let scene: PrismSymphonyClueGridScene = PrismSymphonyClueGridScene(
                look: look, partClass: grid.partClass, role: grid.role, uvx: grid.uvx, sounded: grid.sounded,
                chord: grid.chord, ringClue: grid.ringClue, span: span, offset: offset)
            let host: RenderHost = try RenderHost(scene: scene)
            host.view.frame = CGRect(x: 0, y: 0, width: Self.gridPoints, height: Self.gridPoints)
            host.view.layoutIfNeeded()
            let drawn: Bool = host.renderOneFrame(present: false)
            #expect(drawn, "\(grid.name): grid drawn")
            #expect(scene.errorMessage == nil, "\(grid.name): \(scene.errorMessage ?? "")")
            let pixels: [UInt8] = host.readPixels()
            let size: (width: Int, height: Int) = host.pixelSize
            PrismSymphonyLitStillTests.finish(host, "clue-parity \(grid.name)")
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
                    // The normal's z dominates (|0.6 s| < 1), so the clue projects onto (x, y).
                    let qx: Double = position.x / cell
                    let qy: Double = position.y / cell
                    let px: Double = 2 * (qx - qx.rounded(.down)) - 1
                    let py: Double = 2 * (qy - qy.rounded(.down)) - 1
                    if abs(px) > Self.wrapMargin || abs(py) > Self.wrapMargin {
                        skipped += 1
                        continue
                    }
                    let normal: SIMD3<Double> = SIMD3<Double>(0.6 * sx, 0.6 * sy, 1)
                    let toViewer: SIMD3<Double> = SIMD3<Double>(0.25 * sx, -0.2 * sy, 1)
                    let shaded: (clued: SIMD3<Double>, plain: SIMD3<Double>) = Self.twin(
                        grid.partClass, role: grid.role, normal: normal, toViewer: toViewer, look: look,
                        uvx: grid.uvx, position: position, sounded: grid.sounded, chord: grid.chord,
                        ringClue: grid.ringClue)
                    if shaded.clued != shaded.plain { darkened += 1 }
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 {
                        let byte: Int = Int((min(max(shaded.clued[c], 0), 1) * 255).rounded())
                        worst = max(worst, abs(Int(pixels[i + c]) - byte))
                    }
                    compared += 1
                }
            }
            print("PROBE guide-clue-parity \(grid.name) max=\(worst) compared=\(compared) skipped=\(skipped) "
                  + "darkened=\(darkened)")
            #expect(darkened > 0, "\(grid.name): the clue darkens some pixel of the twin")
            #expect(skipped * 10 < compared, "\(grid.name): \(skipped) edge pixels skipped of \(compared)")
            #expect(worst <= Self.toleranceBytes, "\(grid.name): max error \(worst)/255")
        }
    }

    // MARK: - Clues off (research D5)

    @Test func cluesOffLeaveTheFrameUnchanged() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(Self.rootID, in: curriculum)
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry)
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let roots: [Int: HueGlyphClue] = Self.roots(entry.level)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                       settings: entry.target, look: look,
                                                                       reduceFlashing: false)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let untouched: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(false, roots: roots)
        let off: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(true, roots: roots)
        let on: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(false, roots: roots)
        let offAgain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        PrismSymphonyLitStillTests.finish(host, "clues-off")

        #expect(off == untouched, "setClues(false) leaves the frame bit-identical")
        #expect(offAgain == untouched, "switching clues off again restores the frame")
        #expect(on != untouched, "clues on change the frame")
        let masks: PrismSymphonyLitStillTests.SceneMasks = PrismSymphonyLitStillTests.masks(snapshot, size: Self.size)
        var voicePixels: Int = 0
        var ringPixels: Int = 0
        var otherPixels: Int = 0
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
            guard differs else { continue }
            if masks.allVoices.cells[p] {
                voicePixels += 1
            } else if masks.ringOnly.cells[p] {
                ringPixels += 1
            } else if masks.prismOnly.cells[p] || masks.linkOnly.cells[p] || masks.background.cells[p] {
                otherPixels += 1
            }
        }
        print("PROBE guide-clues-off equal=\(off == untouched) restored=\(offAgain == untouched) "
              + "voice=\(voicePixels) ring=\(ringPixels) other=\(otherPixels) brighter=\(brighter)")
        #expect(brighter == 0, "clues only darken: \(brighter) brighter channels")
        #expect(voicePixels > 0, "the voice clues change voice pixels")
        #expect(ringPixels > 0, "the root clue changes ring pixels")
        #expect(otherPixels == 0, "prisms, links and the background carry no clue: \(otherPixels)")
    }

    // MARK: - Reduce Motion (SC-006, research D9)

    @Test func reduceMotionHoldsTheFrame() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(Self.motionID, in: curriculum)
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry)
        let held: GuideComfort = Self.comfort(clues: true, reduceMotion: true)
        #expect(PrismComfortMapping.beat(Double(Self.halfSecondBeats), comfort: held) == 0, "the beat is held at 0")
        let scene: EffectScene = try PrismSymphonyLitStillTests.presentation(entry, snapshot, settings: entry.target,
                                                                            tier: 0)
        guard let drawing = PrismSymphonyPresentation.litDrawing(of: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
        drawing.setClues(true, roots: Self.roots(entry.level))
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = PrismSymphonyLitStillTests.flashSize
        let later: Double = Double(Self.halfSecondBeats) / 60
        drawing.setComfort(held)
        drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        drawing.setBeat(Self.halfSecondBeats)
        let second: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        #expect(drawing.drawnBeat() == 0, "the drawn beat is held at 0: \(drawing.drawnBeat())")
        drawing.setComfort(nil)
        drawing.setBeat(Self.halfSecondBeats)
        let moving: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        PrismSymphonyLitStillTests.finish(host, "reduce-motion")
        print("PROBE guide-motion equal=\(first == second) animated=\(first != moving) beats=\(Self.halfSecondBeats)")
        #expect(first == second, "Reduce Motion: frames 0.5 s apart are byte-equal")
        #expect(first != moving, "without Reduce Motion the wave and rhythm move")
    }

    // MARK: - Reduced glow graph (analyze A3)

    @Test func reducedGraphIsTheSharedOne() throws {
        var line: String = "PROBE guide-graph"
        for tier in 0...3 {
            let look: PrismLook = try PrismLookTable.standard.tier(tier)
            let graph: EffectGraphDescription = PrismSymphonyPresentation.graph(look: look, reduceFlashing: true)
            if let glow = look.glow {
                let shared: EffectGraphDescription = glow.graph(reduceFlashing: true)
                #expect(graph == shared, "tier \(tier): the iOS graph is the shared reduced graph")
                var ids: [String] = []
                for pass in graph.passes { ids.append(pass.id) }
                #expect(ids.contains(GlowSetting.flashLimitPassID), "tier \(tier): the flash limit runs: \(ids)")
                line += " tier\(tier)=\(ids.joined(separator: ","))"
            } else {
                #expect(graph == PrismSymphonyPresentation.passThroughGraph, "tier \(tier): no glow, pass-through")
                line += " tier\(tier)=pass-through"
            }
        }
        print(line)
    }

    // MARK: - Close-up (SC-008)

    @Test func closeUpCluesShowAVoiceSegment() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(Self.rootID, in: curriculum)
        let level: PrismSymphonyLevel = entry.level
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry)
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        guard let part = Self.part(snapshot, kind: .voice, index: 0) else {
            Issue.record("\(Self.rootID): no voice A to frame")
            return
        }
        // The widest segment of voice A, without its cross-overs.
        let layout: PrismSceneLayout = PrismSceneLayout(level: level)
        let hues: [[HueStep]] = PrismClueSet.segments(level: level, settings: entry.target)
        var widest: Int = 0
        var widestSpan: Double = -1
        let count: Int = hues.isEmpty ? 0 : hues[0].count
        for k in 0..<count {
            let span: (x0: Double, x1: Double) = layout.segment(VoicePosition(voice: 0, k: k))
            if span.x1 - span.x0 > widestSpan {
                widestSpan = span.x1 - span.x0
                widest = k
            }
        }
        #expect(count > 0, "voice A has segments")
        let span: (x0: Double, x1: Double) = layout.segment(VoicePosition(voice: 0, k: widest))
        let piece: Mesh = PrismSymphonyLitStillTests.section(part.mesh, low: span.x0 + look.crossOver,
                                                             high: span.x1 - look.crossOver)
        #expect(!piece.indices.isEmpty, "segment \(widest) of voice A has interior triangles")
        let radius: Double = PrismClueSet.cell / 2
        let distance: Double = Self.closeUpRadii * radius
        let camera: OrbitCamera = OrbitCamera(target: Self.centre(piece.positions), distance: distance, yaw: 0.6,
                                              pitch: 0.35, fovY: Double.pi / 3, near: 0.05 * radius,
                                              far: distance + 60 * radius)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: level,
                                                                       settings: entry.target, look: look,
                                                                       reduceFlashing: false)
        drawing.camera = camera
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(true, roots: Self.roots(level))
        let clued: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        PrismSymphonyLitStillTests.finish(host, "close-up voice A")

        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let covered: [Bool] = ProjectedCoverage.mask([piece], viewProjection: matrix, size: Self.size).cells
        var lit: Int = 0
        var darkened: Int = 0
        var brighter: Int = 0
        for p in 0..<(plain.width * plain.height) {
            let o: Int = p * 4
            var sum: Int = 0
            var darker: Bool = false
            for c in 0..<3 {
                let a: Int = Int(clued.rgba[o + c])
                let b: Int = Int(plain.rgba[o + c])
                sum += b
                if a + 1 < b { darker = true }
                if a > b + 1 { brighter += 1 }
            }
            guard p < covered.count, covered[p], sum > Self.litSum else { continue }
            lit += 1
            if darker { darkened += 1 }
        }
        let step: Int = hues[0].indices.contains(widest) ? hues[0][widest].rawValue : -1
        print("PROBE guide-closeup voice-a segment=\(widest) step=\(step) lit=\(lit) darkened=\(darkened) "
              + "brighter=\(brighter)")
        #expect(brighter == 0, "clues only darken")
        #expect(lit > Self.minimumCloseUpPixels, "the close-up frames the segment (\(lit) lit pixels)")
        #expect(darkened * 10 >= lit, "at least a tenth of the lit tube shows the clue (\(darkened) of \(lit))")
        try Self.publish(clued, name: "guide-\(Self.rootID)-closeup-voice-a", folder: Self.stillsFolder)
    }

    // MARK: - Stills (SC-005, SC-008)

    @Test func guideStills() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let folder: String? = Self.stillsFolder
        var digests: Set<String> = []

        for id in Self.clueStillIDs {
            let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(id, in: curriculum)
            let level: PrismSymphonyLevel = entry.level
            // Two segments carry equal clues exactly when they carry equal hues (SC-005).
            var all: [HueStep] = []
            for voice in PrismClueSet.segments(level: level, settings: entry.target) { all.append(contentsOf: voice) }
            var mismatches: Int = 0
            for a in all {
                for b in all where (PrismClueSet.voice(step: a) == PrismClueSet.voice(step: b)) != (a == b) {
                    mismatches += 1
                }
            }
            #expect(mismatches == 0, "\(id): equal clues exactly for equal hues (\(mismatches) mismatches)")

            let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry)
            let scene: EffectScene = try PrismSymphonyLitStillTests.presentation(entry, snapshot,
                                                                                settings: entry.target, tier: 0)
            guard let drawing = PrismSymphonyPresentation.litDrawing(of: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                continue
            }
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: scene)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setClues(true, roots: Self.roots(level))
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            PrismSymphonyLitStillTests.finish(host, "clue still \(id)")

            let grey: StillImage = Self.greyscale(image)
            let greyPlain: StillImage = Self.greyscale(plain)
            let masks: PrismSymphonyLitStillTests.SceneMasks = PrismSymphonyLitStillTests.masks(snapshot,
                                                                                                size: Self.size)
            var changed: Int = 0
            for p in 0..<(grey.width * grey.height) where masks.allVoices.cells[p] {
                if grey.rgba[p * 4] != greyPlain.rgba[p * 4] { changed += 1 }
            }
            print("PROBE guide-grey \(id) voice-changed=\(changed) words=\(all.count)")
            #expect(changed > 0, "\(id): the clues show in greyscale on the voices")
            let digest: String = try Self.publish(grey, name: "guide-\(id)-clues", folder: folder)
            digests.insert(digest)
        }
        #expect(digests.count == Self.clueStillIDs.count, "the three clue stills differ")

        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(Self.celebrationID, in: curriculum)
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry)
        let scene: EffectScene = try PrismSymphonyLitStillTests.presentation(entry, snapshot, settings: entry.target,
                                                                            tier: 0, reduceFlashing: true)
        guard let drawing = PrismSymphonyPresentation.litDrawing(of: scene) else {
            Issue.record("\(Self.celebrationID): the presentation holds no lit drawing")
            return
        }
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        let rest: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var factor: Double = 1
        var peak: Double = 1
        var end: StillImage = rest
        for frame in 0...Self.celebrationFrames {
            let t: Double = Double(frame) / Double(Self.celebrationFrames)
            factor = GuideCelebration.glowFactor(t: t, reduced: true)
            peak = max(peak, factor)
            Self.celebrate(drawing, factor: factor)
            end = try host.renderOffscreen(width: Self.size, height: Self.size, time: 1 + t)
        }
        #expect(abs(factor - GuideCelebration.glowFactor(t: 1.0, reduced: true)) < 1e-12, "the end factor")
        #expect(abs(factor - Self.celebrationEnd) < 1e-12, "the reduced curve ends at 1.25: \(factor)")
        #expect(peak <= Self.celebrationEnd + 1e-12, "the reduced curve never exceeds 1.25: \(peak)")
        #expect(drawing.fallbackReason == nil, "celebration: \(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "celebration: \(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "celebration: \(String(describing: host.lastError))")
        PrismSymphonyLitStillTests.finish(host, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        try Self.publish(end, name: "guide-\(Self.celebrationID)-celebration", folder: folder)
    }
}
#endif
