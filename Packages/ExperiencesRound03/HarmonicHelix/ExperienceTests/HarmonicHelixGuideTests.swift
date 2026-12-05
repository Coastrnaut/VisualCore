// HarmonicHelixGuideTests — feature R03-G01-07 T-R03G0107-018 (agent D) (FR-R03G0107-004, 005, 008, 009;
// SC-R03G0107-005, SC-R03G0107-008; research D2, D8, D10, D11; contracts/guide.md). Simulator tests of the guide views
// and the clue drawing:
//   - levelListShowsEveryLevelAndRefusesLocked (FR-004): `HarmonicHelixLevelListView` over the list of a fresh
//     `HelixProgress` holds 100 cells whose accessibility labels are the `HelixLevelList` entries' labels; a tap on
//     the open cell of hh-001 reports `onOpen("hh-001")`, a tap on the locked cell of hh-002 reports
//     `HelixOpenRefusal.locked(previous: 1)` with "Locked: solve level 1 first." Prints
//     `PROBE guide-view cells=<n> locked=<n> refusal="<text>"`.
//   - guideViewAnnouncesAndReplacesFeedback (FR-005): `HarmonicHelixGuideView` with an injected announcer posts a new
//     feedback sentence once, shows only the newest sentence, and its hint and acknowledge buttons call their hooks.
//   - clueShadingMatchesTheTwin (SC-005; research D2): the production spiral fragment
//     (`HarmonicHelixShaders.fragment(partClass: .spiral)`) is drawn full-screen by a test vertex stage whose
//     varyings are linear in the screen position (so every pixel's world position, normal and viewer direction is
//     known exactly), once per spiral of hh-061 with that spiral's clue, `u_clueOn` = 1 and the level's clue cell.
//     Every pixel is within 2/255 of `HelixShading.shade(…, clue:, position:, cell:)`; pixels within 0.5 % of a cell
//     edge (where `fract` wraps) are skipped and counted. Prints `PROBE guide-clue-parity spiral=<s> max=<n>`.
//   - cluesOffLeaveTheFrameUnchanged (research D2): hh-061 lit without `setClues` equals the frame with
//     `setClues(level:on: false)` byte for byte; clues on darken (never brighten) and change every spiral's pixels;
//     switching clues off again restores the first frame.
//   - guideStills (SC-008): clue frames of hh-001, hh-041 and hh-061 (presentation scene, tier 0, witness setting,
//     tick 0, 256 × 256 px, clues on) and the Reduce Flashing celebration end frame of hh-001 (the reduced curve
//     `HelixCelebration.glowFactor(t:reduced: true)` through `setCelebration(factor:)` over 1 s at 60 Hz, ending at
//     1.25). Each still prints `PROBE guide-still <name> sha256=<hex>` and, when `VC_WRITE_STILLS` names a folder, is
//     written there as guide-hh-001-clues.png, guide-hh-041-clues.png, guide-hh-061-clues.png and
//     guide-hh-001-celebration.png.
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-010 (agent M): the stills folder is the shared `RegressionFixtures.stillsFolder` (lift M8,
// VisualCoreTestSupport; an empty `VC_WRITE_STILLS` is no folder, as the publish guard already read it); every
// probe value and still hash is unchanged.
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

/// Records what the guide views report through their closures (test only).
@MainActor final class HelixGuideLog {
    var opened: [String] = []
    var refusals: [HelixOpenRefusal] = []
    var announcements: [String] = []
    var hints: Int = 0
    var acknowledgements: Int = 0
}

/// The production spiral fragment drawn full-screen with varyings linear in the screen position (test only):
/// s = NDC xy, `v_world` = (s · span + offset.xy, offset.z), `v_normal` = (0.6 s, 1), `v_toViewer` = (0.25 sx,
/// −0.2 sy, 1). Binds the look, the role, `u_highlight` = 1 and the clue uniforms of contracts/guide.md.
@MainActor final class HarmonicHelixClueGridScene: RenderScene {
    let look: HelixLook
    let role: SIMD3<Double>
    let clue: HelixClue
    let cell: Double
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: HelixLook, role: SIMD3<Double>, clue: HelixClue, cell: Double, span: Double, offset: SIMD3<Double>) {
        self.look = look
        self.role = role
        self.clue = clue
        self.cell = cell
        self.span = span
        self.offset = offset
    }

    /// `x` as a GLSL float literal.
    static func literal(_ x: Double) -> String {
        String(format: "%.9f", x)
    }

    /// The vertex stage: one full-screen triangle whose varyings are linear in s.
    var vertex: String {
        let ox: String = Self.literal(offset.x)
        let oy: String = Self.literal(offset.y)
        let oz: String = Self.literal(offset.z)
        return """
        precision highp float;
        out vec3 v_world;
        out vec3 v_normal;
        out vec3 v_toViewer;
        void main() {
            vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
            vec2 s = p * 2.0 - 1.0;
            v_world = vec3(s * \(Self.literal(span)) + vec2(\(ox), \(oy)), \(oz));
            v_normal = vec3(0.6 * s.x, 0.6 * s.y, 1.0);
            v_toViewer = vec3(0.25 * s.x, -0.2 * s.y, 1.0);
            gl_Position = vec4(s, 0.0, 1.0);
        }
        """
    }

    func setup(_ context: RenderContext) throws {
        do {
            program = try context.resources.program(vertex: vertex,
                                                    fragment: HarmonicHelixShaders.fragment(partClass: .spiral),
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "hh-clue-grid.vert",
                                                    fragmentName: "hh-clue-grid.frag")
            errorMessage = nil
        } catch let ShaderError.compile(diagnostics) {
            errorMessage = diagnostics.first.map { "\($0.file):\($0.line): \($0.message)" } ?? "clue grid: compile"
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
        HarmonicHelixShaders.setLookUniforms(program, look: look)
        HarmonicHelixShaders.setRole(program, role: role)
        HarmonicHelixShaders.setHighlight(program, factor: 1)
        program.set("u_clueShape", Int32(clue.shape.rawValue))
        program.set("u_cluePattern", Int32(clue.pattern.rawValue))
        program.set("u_clueOn", Float(1))
        program.set("u_clueCell", Float(cell))
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct HarmonicHelixGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level with three spirals used for parity and the clues-off check.
    static let threeSpiralID: String = "hh-061"
    /// The levels drawn as clue stills (1, 2 and 3 spirals).
    static let clueStillIDs: [String] = ["hh-001", "hh-041", "hh-061"]
    /// The level drawn as the celebration still.
    static let celebrationID: String = "hh-001"
    /// The reduced celebration's end factor (research D8: 1 + 0.25 · min(t / 1, 1) at t = 1).
    static let celebrationEnd: Double = 1.25
    /// The frames of the reduced celebration curve (1 s at 60 Hz, both ends included).
    static let celebrationFrames: Int = 60
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// A pixel whose wrapped clue coordinate |p| exceeds this lies on a cell edge and is skipped.
    static let wrapMargin: Double = 0.99
    /// The parity grid spans this many clue cells per half width.
    static let cellsPerHalf: Double = 2.5
    /// The list view's frame, points (tall, so every cell is laid out).
    static let listFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 3000)

    // MARK: - Helpers

    /// The level-list view of `list` drawn from `progress`.
    static func makeListView(_ list: HelixLevelList, progress: HelixProgress) -> HarmonicHelixLevelListView {
        let view: HarmonicHelixLevelListView = HarmonicHelixLevelListView(list: list, progress: progress)
        view.frame = listFrame
        view.layoutIfNeeded()
        return view
    }

    /// A guide view whose announcements go to `log` (adapt here if the announcer is an initialiser argument).
    static func makeGuideView(_ log: HelixGuideLog) -> HarmonicHelixGuideView {
        let view: HarmonicHelixGuideView = HarmonicHelixGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.onHint = { log.hints += 1 }
        view.onAcknowledge = { log.acknowledgements += 1 }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        return view
    }

    /// `root` and every view below it, depth first.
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
            guard let button = view as? UIControl else { continue }
            if (button.accessibilityLabel ?? "").hasPrefix("Level ") { out.append(button) }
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

    /// The PNG of `image`, its probe line and, when `folder` is set, the file <name>.png there.
    static func publish(_ image: StillImage, name: String, folder: String?) throws {
        let png: Data = try StillImageEncoder.pngData(image)
        print("PROBE guide-still \(name) sha256=\(StableHash.sha256Hex([UInt8](png)))")
        guard let folder, !folder.isEmpty else { return }
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent("\(name).png"))
    }

    /// `entry` compiled at its witness setting, tick 0 and tier 0.
    static func witness(_ entry: HelixCurriculumEntry) throws -> HelixSceneSnapshot {
        try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target, spinTick: 0, tier: 0)
    }

    // MARK: - Level list (FR-004)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let list: HelixLevelList = HelixLevelList(progress: HelixProgress.fresh)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only hh-001: \(locked) locked")

        let log: HelixGuideLog = HelixGuideLog()
        let view: HarmonicHelixLevelListView = Self.makeListView(list, progress: HelixProgress.fresh)
        view.onOpen = { (id: String) in log.opened.append(id) }
        view.onRefused = { (refusal: HelixOpenRefusal) in log.refusals.append(refusal) }
        let cells: [UIControl] = Self.levelCells(view)
        var byLabel: [String: UIControl] = [:]
        for cell in cells { byLabel[cell.accessibilityLabel ?? ""] = cell }
        var expected: Set<String> = []
        for entry in list.entries { expected.insert(entry.accessibilityLabel) }
        #expect(cells.count == 100, "100 level cells: \(cells.count)")
        #expect(Set<String>(byLabel.keys) == expected, "the cell labels are the entries' labels")

        let first: HelixLevelEntry = list.entries[0]
        let second: HelixLevelEntry = list.entries[1]
        #expect(first.id == "hh-001" && second.id == "hh-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["hh-001"], "the open cell reports its id: \(log.opened)")
        #expect(log.refusals.isEmpty, "the open cell is not refused")
        view.select(second.id)
        let want: HelixOpenRefusal = HelixOpenRefusal.locked(previous: 1)
        #expect(log.refusals == [want], "the locked cell reports locked(previous: 1): \(log.refusals)")
        #expect(log.opened == ["hh-001"], "the locked cell opens nothing")
        let text: String = log.refusals.first?.text ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" second=\"\(second.accessibilityLabel)\"")
    }

    // MARK: - Guide view (FR-005)

    @Test func guideViewAnnouncesAndReplacesFeedback() {
        let log: HelixGuideLog = HelixGuideLog()
        let view: HarmonicHelixGuideView = Self.makeGuideView(log)
        let instruction: String = "Turn a dial."
        let firstSentence: String = "This braid has no answer."
        let secondSentence: String = "Locked: solve level 1 first."

        view.show(instruction: instruction, card: nil, feedback: nil)
        view.show(instruction: nil, card: nil, feedback: firstSentence)
        #expect(log.announcements.last == firstSentence, "the first sentence is announced: \(log.announcements)")
        let afterFirst: Int = log.announcements.count
        view.show(instruction: nil, card: nil, feedback: firstSentence)
        #expect(log.announcements.count == afterFirst, "an unchanged sentence is not announced again")
        view.show(instruction: nil, card: nil, feedback: secondSentence)
        #expect(log.announcements.last == secondSentence, "the new sentence is announced: \(log.announcements)")
        #expect(log.announcements.count == afterFirst + 1, "one announcement per new sentence")
        view.layoutIfNeeded()
        let texts: [String] = Self.shownTexts(view)
        #expect(texts.contains(secondSentence), "the new sentence is shown: \(texts)")
        #expect(!texts.contains(firstSentence), "the previous sentence is replaced: \(texts)")

        view.show(instruction: instruction, card: nil, feedback: nil)
        view.layoutIfNeeded()
        var hint: UIButton?
        var acknowledge: UIButton?
        for item in Self.allViews(view) {
            guard let button = item as? UIButton else { continue }
            if button.accessibilityLabel == "Hint" || button.title(for: .normal) == "Hint" {
                hint = button
            } else if acknowledge == nil {
                acknowledge = button
            }
        }
        #expect(hint != nil, "the guide view has a Hint button")
        #expect(acknowledge != nil, "the guide view has an acknowledge button")
        // No application in a package test: check the wiring, then call what the actions invoke.
        #expect(hint?.allTargets.contains(view) == true, "the Hint button is wired to the guide")
        #expect(acknowledge?.allTargets.contains(view) == true, "the Got it button is wired to the guide")
        view.requestHint()
        view.acknowledge()
        #expect(log.hints == 1, "the hint button calls onHint once")
        #expect(log.acknowledgements == 1, "the acknowledge button calls onAcknowledge once")
        print("PROBE guide-feedback announcements=\(log.announcements.count) hints=\(log.hints) "
              + "acknowledged=\(log.acknowledgements)")
    }

    // MARK: - Clue parity (SC-005, research D2)

    @Test func clueShadingMatchesTheTwin() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(Self.threeSpiralID, in: curriculum)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let cell: Double = HelixClueSet.cell(for: entry.level)
        let span: Double = Self.cellsPerHalf * cell
        let offset: SIMD3<Double> = SIMD3<Double>(0.37 * cell, 0.61 * cell, 0.29 * cell)
        #expect(cell > 0, "the clue cell is positive: \(cell)")
        #expect(entry.level.spirals.count == 3, "\(Self.threeSpiralID) has three spirals")
        let fragment: String = HarmonicHelixShaders.fragment(partClass: .spiral)
        #expect(fragment.contains("u_clueOn") && fragment.contains("v_world"), "the spiral program draws clues")

        for spiral in 0..<3 {
            guard let clue = HelixClueSet.clue(spiral: spiral) else {
                Issue.record("spiral \(spiral) has no clue")
                continue
            }
            let role: SIMD3<Double> = HelixColorRole.spiral(spiral).linear
            let scene: HarmonicHelixClueGridScene = HarmonicHelixClueGridScene(
                look: look, role: role, clue: clue, cell: cell, span: span, offset: offset)
            let host: RenderHost = try RenderHost(scene: scene)
            host.view.frame = CGRect(x: 0, y: 0, width: Self.gridPoints, height: Self.gridPoints)
            host.view.layoutIfNeeded()
            let drawn: Bool = host.renderOneFrame(present: false)
            #expect(drawn, "spiral \(spiral): grid drawn")
            #expect(scene.errorMessage == nil, "spiral \(spiral): \(scene.errorMessage ?? "")")
            let pixels: [UInt8] = host.readPixels()
            let size: (width: Int, height: Int) = host.pixelSize
            HarmonicHelixLitStillTests.finish(host, "clue-parity \(spiral)")
            let w: Int = size.width
            let h: Int = size.height
            let covered: Bool = w >= Self.gridPoints && h >= Self.gridPoints && pixels.count == w * h * 4
            #expect(covered, "spiral \(spiral): \(w) × \(h) pixels, \(pixels.count) bytes")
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
                    let twin: SIMD3<Double> = HelixShading.shade(.spiral, role: role, normal: normal,
                                                                 toViewer: toViewer, look: look, highlight: 1,
                                                                 clue: clue, position: position, cell: cell)
                    let plain: SIMD3<Double> = HelixShading.shade(.spiral, role: role, normal: normal,
                                                                  toViewer: toViewer, look: look, highlight: 1)
                    if twin != plain { darkened += 1 }
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 {
                        let byte: Int = Int((min(max(twin[c], 0), 1) * 255).rounded())
                        worst = max(worst, abs(Int(pixels[i + c]) - byte))
                    }
                    compared += 1
                }
            }
            print("PROBE guide-clue-parity spiral=\(spiral) shape=\(clue.name) max=\(worst) compared=\(compared) "
                  + "skipped=\(skipped) darkened=\(darkened)")
            #expect(darkened > 0, "spiral \(spiral): the clue darkens some pixel of the twin")
            #expect(skipped * 10 < compared, "spiral \(spiral): \(skipped) edge pixels skipped of \(compared)")
            #expect(worst <= Self.toleranceBytes, "spiral \(spiral): max error \(worst)/255")
        }
    }

    // MARK: - Fallback lightness (research D3)

    @Test func fallbackLightnessSeparatesSpirals() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(Self.threeSpiralID, in: curriculum)
        let snapshot: HelixSceneSnapshot = try Self.witness(entry)
        let drawing: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
        func luminance(_ c: Vec4) -> Double { 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z }
        // Off: exactly the R03-G01-04 role colours.
        for part in snapshot.parts {
            let base: Vec4 = HarmonicHelixGeometryDrawing.color(part.role)
            #expect(drawing.color(of: part) == base, "off keeps the role colour")
        }
        drawing.setClueLightness(true, level: entry.level)
        var checked: Int = 0
        for part in snapshot.parts {
            let color: Vec4 = drawing.color(of: part)
            switch part.kind {
            case .spiral:
                let want: Double = HelixClueSet.fallbackLuminance(spiral: part.index)
                #expect(abs(luminance(color) - want) <= 1e-9, "spiral \(part.index): \(luminance(color)) vs \(want)")
                checked += 1
            case .ring:
                let owner: Int = entry.level.rings[part.index].spiral
                let want: Double = HelixClueSet.fallbackLuminance(spiral: owner)
                #expect(abs(luminance(color) - want) <= 1e-9, "ring \(part.index) of spiral \(owner)")
                checked += 1
            case .volume, .marker:
                #expect(color == HarmonicHelixGeometryDrawing.color(part.role), "volumes and markers are unchanged")
            }
        }
        let targets: [Double] = (0..<3).map { HelixClueSet.fallbackLuminance(spiral: $0) }
        #expect(targets == [0.12, 0.30, 0.55], "three distinct lightness targets: \(targets)")
        drawing.setClueLightness(false)
        for part in snapshot.parts {
            #expect(drawing.color(of: part) == HarmonicHelixGeometryDrawing.color(part.role), "off again restores")
        }
        print("PROBE guide-fallback-lightness parts=\(snapshot.parts.count) checked=\(checked) targets=\(targets)")
    }

    // MARK: - Clues off (research D2)

    @Test func cluesOffLeaveTheFrameUnchanged() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(Self.threeSpiralID, in: curriculum)
        let snapshot: HelixSceneSnapshot = try Self.witness(entry)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let camera: OrbitCamera = HelixSceneFraming.camera(snapshot)

        let plainDrawing: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: plainDrawing)
        let unlit: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let mask: [Int] = HarmonicHelixLitStillTests.classify(unlit)

        let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look, camera: camera)
        host.replaceScene(drawing)
        let untouched: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(level: entry.level, on: false)
        let off: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(level: entry.level, on: true)
        let on: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.setClues(level: entry.level, on: false)
        let offAgain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        HarmonicHelixLitStillTests.finish(host, "clues-off")

        #expect(off == untouched, "setClues(on: false) leaves the frame bit-identical")
        #expect(offAgain == untouched, "switching clues off again restores the frame")
        #expect(on != untouched, "clues on change the frame")
        var changed: [Int] = [0, 0, 0]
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
            let code: Int = mask[p]
            if differs, code >= 0, code <= 2 { changed[code] += 1 }
        }
        print("PROBE guide-clues-off equal=\(off == untouched) restored=\(offAgain == untouched) "
              + "changed=\(changed[0]),\(changed[1]),\(changed[2]) brighter=\(brighter)")
        #expect(brighter == 0, "clues only darken: \(brighter) brighter channels")
        for spiral in HarmonicHelixLitStillTests.spiralIndices(snapshot) {
            #expect(changed[spiral] > 0, "spiral \(spiral): the clue changes its pixels")
        }
    }

    // MARK: - Close-up clue stills (converge)

    /// A close-up of spiral `spiral` of `snapshot`: the camera looks at the middle vertex of the spiral's tube from
    /// `closeUpDistance` world units, so a clue cell (0.24) spans many pixels.
    static func closeUpCamera(_ snapshot: HelixSceneSnapshot, spiral: Int) -> OrbitCamera? {
        for part in snapshot.parts where part.kind == .spiral && part.index == spiral {
            let positions: [Vec3] = part.mesh.positions
            guard !positions.isEmpty else { return nil }
            return OrbitCamera(target: positions[positions.count / 2], distance: closeUpDistance, yaw: 0.6,
                               pitch: 0.35, fovY: Double.pi / 3, near: 0.05, far: 40)
        }
        return nil
    }

    static let closeUpDistance: Double = 1.2

    @Test func closeUpCluesShowEachShape() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(Self.threeSpiralID, in: curriculum)
        let snapshot: HelixSceneSnapshot = try Self.witness(entry)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        var digests: Set<String> = []
        for spiral in HarmonicHelixLitStillTests.spiralIndices(snapshot) {
            guard let camera = Self.closeUpCamera(snapshot, spiral: spiral) else {
                Issue.record("spiral \(spiral): no tube to frame")
                continue
            }
            let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                           camera: camera)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setClues(level: entry.level, on: true)
            let clued: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "spiral \(spiral): \(drawing.fallbackReason ?? "")")
            #expect(host.lastError == nil, "spiral \(spiral): \(String(describing: host.lastError))")
            HarmonicHelixLitStillTests.finish(host, "close-up \(spiral)")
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
                if sum > 30 { lit += 1 }
                if darker { darkened += 1 }
            }
            let png: Data = try StillImageEncoder.pngData(clued)
            digests.insert(StableHash.sha256Hex([UInt8](png)))
            print("PROBE guide-closeup spiral=\(spiral) lit=\(lit) darkened=\(darkened) brighter=\(brighter)")
            #expect(brighter == 0, "spiral \(spiral): clues only darken")
            #expect(lit > 2_000, "spiral \(spiral): the close-up frames the tube (\(lit) lit pixels)")
            #expect(darkened * 10 >= lit, "spiral \(spiral): at least a tenth of the tube shows the clue")
            try Self.publish(clued, name: "guide-hh-061-closeup-spiral-\(spiral + 1)", folder: folder)
        }
        #expect(digests.count == 3, "the three close-ups differ")
    }

    // MARK: - Stills (SC-005, SC-008)

    @Test func guideStills() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        var digests: Set<String> = []

        for id in Self.clueStillIDs {
            let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(id, in: curriculum)
            let snapshot: HelixSceneSnapshot = try Self.witness(entry)
            let scene: EffectScene = HarmonicHelixPresentation.scene(
                snapshot: snapshot, look: look, camera: HelixSceneFraming.camera(snapshot), reduceFlashing: false)
            guard let drawing = HarmonicHelixPresentation.litDrawing(of: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                continue
            }
            drawing.setClues(level: entry.level, on: true)
            let host: RenderHost = try RenderHost(scene: scene)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            HarmonicHelixLitStillTests.finish(host, "clue still \(id)")
            let png: Data = try StillImageEncoder.pngData(image)
            digests.insert(StableHash.sha256Hex([UInt8](png)))
            try Self.publish(image, name: "guide-\(id)-clues", folder: folder)
        }
        #expect(digests.count == Self.clueStillIDs.count, "the three clue stills differ")

        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(Self.celebrationID, in: curriculum)
        let snapshot: HelixSceneSnapshot = try Self.witness(entry)
        let scene: EffectScene = HarmonicHelixPresentation.scene(
            snapshot: snapshot, look: look, camera: HelixSceneFraming.camera(snapshot), reduceFlashing: true)
        guard let drawing = HarmonicHelixPresentation.litDrawing(of: scene) else {
            Issue.record("\(Self.celebrationID): the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        let rest: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var factor: Double = 1
        var end: StillImage = rest
        for frame in 0...Self.celebrationFrames {
            let t: Double = Double(frame) / Double(Self.celebrationFrames)
            factor = HelixCelebration.glowFactor(t: t, reduced: true)
            drawing.setCelebration(factor: factor)
            end = try host.renderOffscreen(width: Self.size, height: Self.size, time: 1 + t)
        }
        #expect(abs(factor - Self.celebrationEnd) < 1e-12, "the reduced curve ends at 1.25: \(factor)")
        #expect(drawing.fallbackReason == nil, "celebration: \(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "celebration: \(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "celebration: \(String(describing: host.lastError))")
        HarmonicHelixLitStillTests.finish(host, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        try Self.publish(end, name: "guide-\(Self.celebrationID)-celebration", folder: folder)
    }
}
#endif
