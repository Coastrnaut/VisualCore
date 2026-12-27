// ColorVaultsGuideTests — feature R03-G16-07 T-R03G1607-011, T-R03G1607-022, T-R03G1607-027 (agent D) (US2, US4, US5;
// FR-R03G1607-004, 008 … 012; SC-R03G1607-005, 006, 008; contracts/experience.md, contracts/scene.md; tasks.md rulings
// P8 … P10). Simulator tests of the guide views, the marks of the lit drawing and the calm visuals.
//
// - Views: `testLevelListAndPanel` and `testLargestTextWraps` read only the public interface of the shared level list
//   and guide panel. They are no system accessibility audit.
// - Mark parity: `testMarksMatchTheTwin` and `testMarksWithHighlightMatchTheTwin` draw the production clue fragments
//   (classes 9 … 12) full-screen behind a test vertex stage whose varyings are linear on the screen
//   (`VaultClueGridScene`), bound as the lit drawing binds them, with the states of catalog levels. Each pixel is
//   compared with `VaultShading.color(…, clueCoverage:)`, at most 2/255 apart. A pixel is skipped and counted when it
//   lies on a cell edge, or when the twin's coverage jumps within 1e-4 of a cell round it (an edge in the pattern).
//   Prints `PROBE mark-parity <case> <worst>`.
// - Frames: `testCluesOffFramesAreUnchanged`, `testCluesReturnAfterRelease`, `testReduceMotionFramesAreEqual` and
//   `testCelebrationFactorOneIsUnchanged` compare whole frames byte for byte.
// - Stills: `testGuideStills` draws the six stills of P8 (tier 0, beat 0, after the glow) and prints `PROBE still <id>
//   <runtime> sha256=<hex>` of the PNG bytes; the files are written only when `VC_WRITE_STILLS` names a folder. Every
//   still is the first frame of its own host, so the flash limiter of a Reduce Flashing graph holds no earlier frame.
//   `PROBE mark-contrast <still> <lowest ratio>` is the lowest (L_off + 0.05) ÷ (L_on + 0.05) over the pixels a mark
//   covers fully (the contrast formula of the planning model, P9).
//
// Memory: a frame here is at most 1,024 × 1,024 pixels and one host is alive at a time, so the render targets of the
// glow stay well inside the 256 MiB resource budget. No clock, no random source, no wall-clock bound.
#if os(iOS)
import ColorVaultsCore
import CVisualCoreGL
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreSimulation
import VisualCoreTestSupport
import VisualCoreUI
import XCTest
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

/// One mark parity grid: which code of which part of a drawn state is shaded, and what the twin shades there.
struct VaultMarkCase {
    /// The two axes the grid spans; the normal leans towards the third.
    enum Facing {
        case up, side, front
    }

    let name: String
    let level: ColorVaultsLevel
    let states: VaultStateUniforms
    /// `.vault` (a floor) or `.targets` (a beacon).
    let kind: VaultPartKind
    /// The part code: the room of a floor, the slot of a beacon.
    let code: Int
    let partClass: VaultPartClass
    let hue: Double
    let clue: VaultClueKind?
    /// The point the mark is centred on: (x, 0, z) of a floor's room, the beacon's centre.
    let centre: SIMD3<Double>
    let radius: Double
    /// Whether the part's codes were refused, so the program is told it has none.
    var uncoded: Bool = false
    var facing: Facing = .up
    /// The highlight strength of the part; above 0 the highlighted clue class is drawn.
    var highlight: Double = 0

    /// The program class that draws the case.
    var program: Int {
        if kind == .targets {
            return highlight > 0 ? ColorVaultsShaders.targetsClueHighlightProgram
                : ColorVaultsShaders.targetsClueProgram
        }
        return highlight > 0 ? ColorVaultsShaders.vaultClueHighlightProgram : ColorVaultsShaders.vaultClueProgram
    }

    /// Half the width of the grid in world units: a floor beyond its rim, a beacon beyond its outline.
    var span: Double { (kind == .vault ? 1.3 : 0.6) * radius }

    /// The world axes of the screen's right and up.
    var axes: (right: SIMD3<Double>, up: SIMD3<Double>, normal: SIMD3<Double>) {
        let x: SIMD3<Double> = SIMD3<Double>(1, 0, 0)
        let y: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let z: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        switch facing {
        case .up: return (x, z, y)
        case .side: return (z, y, x)
        case .front: return (x, y, z)
        }
    }

    /// The highlighted form of the case.
    func highlighted(_ strength: Double) -> VaultMarkCase {
        var copy: VaultMarkCase = self
        copy.highlight = strength
        return copy
    }
}

/// Draws the production clue fragment of a `VaultMarkCase` full-screen: with s = NDC xy, `v_world` = centre +
/// (right · sx + up · sy) · span, `v_normal` = normal + 0.6 · (right · sx + up · sy), `v_toViewer` = (0.25 sx, 1,
/// 0.6 − 0.2 sy), `v_uv` = the case's code. Binds what the lit drawing binds per draw at beat 0.
@MainActor
final class VaultClueGridScene: RenderScene {
    let item: VaultMarkCase
    let look: VaultLook
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(item: VaultMarkCase, look: VaultLook) {
        self.item = item
        self.look = look
    }

    /// The vertex stage: one full-screen triangle whose varyings are linear in s.
    var vertex: String {
        let vec3: (SIMD3<Double>) -> String = GLSLLiteral.vec3
        let float: (Double) -> String = GLSLLiteral.float
        let axes: (right: SIMD3<Double>, up: SIMD3<Double>, normal: SIMD3<Double>) = item.axes
        let code: Double = VertexCode.value(code: item.code, scale: VaultPartCodes.scale)
        return """
        precision highp float;
        out vec3 v_normal;
        out vec3 v_toViewer;
        out vec2 v_uv;
        out vec3 v_world;
        void main() {
            vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
            vec2 s = p * 2.0 - 1.0;
            vec3 across = \(vec3(axes.right)) * s.x + \(vec3(axes.up)) * s.y;
            v_world = \(vec3(item.centre)) + across * \(float(item.span));
            v_normal = \(vec3(axes.normal)) + across * 0.6;
            v_toViewer = vec3(0.25 * s.x, 1.0, 0.6 - 0.2 * s.y);
            v_uv = vec2(\(float(code)), 0.0);
            gl_Position = vec4(s, 0.0, 1.0);
        }
        """
    }

    func setup(_ context: RenderContext) throws {
        let source: LitProgramSource = ColorVaultsShaders.programSource(classIndex: item.program)
        do {
            program = try context.resources.program(vertex: vertex, fragment: source.fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "color-vaults-clue-grid.vert",
                                                    fragmentName: source.fragmentName)
        } catch {
            errorMessage = "\(item.name): \(error)"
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
        ColorVaultsShaders.setLookUniforms(program, look: look, variety: item.states.variety)
        ColorVaultsShaders.setBeat(program, beat: 0, look: look)
        ColorVaultsShaders.setStates(program, states: item.states, kind: item.kind, gate: 1)
        if item.uncoded { ColorVaultsShaders.setCounts(program, states: item.states, uncoded: item.kind) }
        if item.kind == .targets { ColorVaultsShaders.setTargetRooms(program, level: item.level) }
        if item.highlight > 0 {
            HighlightUniforms.set(program, strength: item.highlight, codes: item.code...item.code)
        }
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

/// Compiles the four clue programs once and keeps their uniform vector counts. Draws nothing.
@MainActor
final class VaultClueCountScene: RenderScene {
    private(set) var vectors: [Int: Int] = [:]
    private(set) var names: [Int: [String]] = [:]
    private(set) var failures: [String] = []
    private var programs: [ShaderProgram] = []

    func setup(_ context: RenderContext) throws {
        for classIndex in ColorVaultsShaders.cluePrograms {
            let source: LitProgramSource = ColorVaultsShaders.programSource(classIndex: classIndex)
            do {
                let built: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, library: ShaderBundle.visualCoreIncludes,
                    vertexName: source.vertexName, fragmentName: source.fragmentName)
                programs.append(built)
                vectors[classIndex] = VaultUniformCountScene.count(built)
                names[classIndex] = built.uniforms.keys.sorted()
            } catch {
                failures.append("class \(classIndex): \(error)")
            }
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {}

    func teardown(_ context: RenderContext) {
        for program in programs { context.resources.release(program) }
        programs = []
    }
}

@MainActor
final class ColorVaultsGuideTests: XCTestCase {
    typealias Lit = ColorVaultsLitStillTests

    /// The edge of a parity grid, pixels.
    static let gridSize: Int = 128
    /// The edge of a frame comparison, pixels.
    static let frameSize: Int = 256
    /// The edge of the celebration comparison, pixels (small beacons need pixels).
    static let celebrationSize: Int = 512
    /// The portrait first view, pixels (P8).
    static let portraitWidth: Int = 390
    static let portraitHeight: Int = 844
    /// The least side of a touch target, points.
    static let target: CGFloat = 44
    /// 0.5 s at 60 frames per second.
    static let halfSecondBeats: Int = 30
    /// A pixel this close to a cell edge (|p| up to 1) is skipped.
    static let wrapMargin: Double = 0.99
    /// The step, in cell units, over which the twin's coverage may move at most `edgeJump`.
    static let edgeStep: Double = 1e-4
    static let edgeJump: Double = 0.02
    /// The least luminance ratio of a floor without a mark to the same pixel fully covered by one.
    static let leastContrast: Double = 1.2
    /// The longest status sentence of the planning model (112 characters).
    static let longestSentence: String = "Chamber 1 shows hue 4 (triangle, two marks), wants hue 5 (triangle, "
        + "three marks). The outer vault and chamber 1 also clash."

    // MARK: - Helpers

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

    /// Checks that every accessibility identifier below `root` starts with "cv.".
    static func checkIdentifiers(_ root: UIView, _ label: String) {
        var count: Int = 0
        for view in allViews(root) {
            guard let identifier = view.accessibilityIdentifier, !identifier.isEmpty else { continue }
            count += 1
            XCTAssertTrue(identifier.hasPrefix("cv."), "\(label): identifier \(identifier)")
        }
        XCTAssertGreaterThan(count, 0, "\(label): has identifiers")
    }

    /// Gives `panel` the height it asks for at `width` points and lays it out; twice, because the margins follow the
    /// safe area the panel then covers.
    static func fit(_ panel: ColorVaultsGuideView, width: CGFloat) {
        for _ in 0..<2 {
            let size: CGSize = panel.systemLayoutSizeFitting(CGSize(width: width, height: 0),
                                                             withHorizontalFittingPriority: .required,
                                                             verticalFittingPriority: .fittingSizeLevel)
            panel.frame = CGRect(x: 0, y: 0, width: width, height: size.height)
            panel.setNeedsLayout()
            panel.layoutIfNeeded()
        }
    }

    /// Opens and solves level `number`.
    static func solve(_ progress: VaultProgress, _ number: Int, unaided: Bool) -> VaultProgress {
        let id: String = VaultProgress.id(of: number)
        switch progress.open(id) {
        case .success(let opened):
            return opened.recordSolve(id, unaided: unaided)
        case .failure(let refusal):
            XCTFail("\(id) is refused: \(refusal.text)")
            return progress
        }
    }

    /// The pixels of two frames of one size that differ in any channel.
    static func changedPixels(_ a: StillImage, _ b: StillImage) -> [Int] {
        guard a.rgba.count == b.rgba.count else { return Array(0..<max(a.rgba.count, b.rgba.count) / 4) }
        var out: [Int] = []
        for p in 0..<(a.rgba.count / 4) {
            let o: Int = p * 4
            if a.rgba[o] != b.rgba[o] || a.rgba[o + 1] != b.rgba[o + 1] || a.rgba[o + 2] != b.rgba[o + 2] {
                out.append(p)
            }
        }
        return out
    }

    /// The pixels whose rounded greyscale (Rec. 709 weights on the encoded bytes) differs.
    static func changedInGrey(_ a: StillImage, _ b: StillImage) -> Int {
        guard a.rgba.count == b.rgba.count else { return 0 }
        var changed: Int = 0
        for p in 0..<(a.rgba.count / 4) {
            var grey: [Double] = []
            for image in [a, b] {
                let o: Int = p * 4
                let red: Double = 0.2126 * Double(image.rgba[o])
                let green: Double = 0.7152 * Double(image.rgba[o + 1])
                grey.append((red + green + 0.0722 * Double(image.rgba[o + 2])).rounded())
            }
            if grey[0] != grey[1] { changed += 1 }
        }
        return changed
    }

    static func normalised(_ v: SIMD3<Double>) -> SIMD3<Double> {
        v / (v * v).sum().squareRoot()
    }

    // MARK: - T-R03G1607-011: list and panel (US2)

    func testLevelListAndPanel() {
        // A fresh list: every cell large enough, the first level opens, the second is refused with its reason.
        let fresh: VaultProgress = VaultProgress.fresh
        let list: ColorVaultsLevelListView = ColorVaultsLevelListView(list: VaultLevelList(progress: fresh),
                                                                      progress: fresh)
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 480))
        list.frame = window.bounds
        window.addSubview(list)
        window.isHidden = false
        list.layoutIfNeeded()
        XCTAssertEqual(list.cells.count, 100)
        for cell in list.cells {
            XCTAssertGreaterThanOrEqual(cell.frame.width, Self.target, "\(cell.levelID): width")
            XCTAssertGreaterThanOrEqual(cell.frame.height, Self.target, "\(cell.levelID): height")
        }
        var opened: [String] = []
        var refused: [String] = []
        list.onOpen = { (id: String) in opened.append(id) }
        list.onRefused = { (refusal: LevelOpenRefusal) in refused.append(refusal.text) }
        list.select("cv-001")
        XCTAssertEqual(opened, ["cv-001"])
        XCTAssertTrue(refused.isEmpty)
        list.select("cv-002")
        XCTAssertEqual(opened, ["cv-001"], "a locked level does not open")
        XCTAssertEqual(refused, ["Locked: solve level 1 first."])
        XCTAssertLessThanOrEqual(list.scrollView.contentOffset.y, 0, "a fresh list shows its first level")
        XCTAssertEqual(list.accessibilityIdentifier, "cv.levels")
        XCTAssertEqual(list.cell(id: "cv-037")?.accessibilityIdentifier, "cv.level.037")
        Self.checkIdentifiers(list, "list")
        list.removeFromSuperview()

        // cv-001 … cv-036 solved (even levels unaided), cv-037 opened last: three states and the unaided mark, and the
        // list comes up at cv-037.
        var progress: VaultProgress = fresh
        for number in 1...36 { progress = Self.solve(progress, number, unaided: number % 2 == 0) }
        switch progress.open("cv-037") {
        case .success(let next): progress = next
        case .failure(let refusal): XCTFail("cv-037 is refused: \(refusal.text)")
        }
        XCTAssertEqual(progress.last, "cv-037")
        let later: ColorVaultsLevelListView = ColorVaultsLevelListView(list: VaultLevelList(progress: progress),
                                                                       progress: progress)
        // Lower than the window: at 480 points the row of cv-037 is on screen before any scroll.
        later.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        window.addSubview(later)
        later.layoutIfNeeded()
        XCTAssertEqual(later.cell(id: "cv-001")?.symbol, .filledRing(unaided: false), "solved with a hint")
        XCTAssertEqual(later.cell(id: "cv-002")?.symbol, .filledRing(unaided: true), "solved unaided")
        XCTAssertEqual(later.cell(id: "cv-037")?.symbol, .openRing, "open")
        XCTAssertEqual(later.cell(id: "cv-100")?.symbol, .lock, "locked")
        let visible: CGRect = CGRect(origin: later.scrollView.contentOffset, size: later.scrollView.bounds.size)
        let cell: CGRect = later.cell(id: "cv-037")?.frame ?? .null
        XCTAssertGreaterThan(visible.minY, 0, "the list is scrolled")
        XCTAssertTrue(visible.contains(cell), "cv-037 at \(cell) is on screen \(visible)")
        later.removeFromSuperview()

        // The panel: the instruction, then the sentence in its place, each announced once.
        let panel: ColorVaultsGuideView = ColorVaultsGuideView()
        var announced: [String] = []
        panel.announcer = { (text: String) in announced.append(text) }
        let instruction: String = VaultTutorial.text(stepID: "turn")
        XCTAssertEqual(instruction, "Sweep round a gate to turn it one hue, or select it and use the arrows.")
        panel.show(instruction: instruction, card: nil, feedback: nil)
        window.addSubview(panel)
        Self.fit(panel, width: 390)
        XCTAssertEqual(panel.label.text, instruction)
        XCTAssertFalse(panel.label.isHidden)
        XCTAssertEqual(announced, [instruction])
        panel.show(instruction: instruction, card: nil, feedback: Self.longestSentence)
        XCTAssertEqual(panel.label.text, Self.longestSentence, "the sentence replaces the instruction")
        XCTAssertEqual(announced, [instruction, Self.longestSentence])
        Self.fit(panel, width: 390)
        for button in [panel.acknowledgeButton, panel.hintButton] {
            let name: String = button.accessibilityIdentifier ?? ""
            XCTAssertGreaterThanOrEqual(button.bounds.width, Self.target, "\(name): width")
            XCTAssertGreaterThanOrEqual(button.bounds.height, Self.target, "\(name): height")
        }
        XCTAssertEqual(panel.hintButton.title(for: .normal), "Hint")
        XCTAssertEqual(panel.hintButton.accessibilityValue, "None")
        panel.hintLevel = 2
        XCTAssertEqual(panel.hintButton.accessibilityValue, "Level 2 of 3")
        XCTAssertEqual(panel.accessibilityIdentifier, "cv.guide")
        Self.checkIdentifiers(panel, "panel")
        window.isHidden = true
        print("PROBE guide-view cells=\(list.cells.count) scrolled=\(visible.minY) announced=\(announced.count)")
    }

    func testLargestTextWraps() throws {
        let entries: [VaultCurriculumEntry] = try ColorVaultsCurriculum.load().entries
        var texts: [(name: String, text: String)] = [(name: "longest sentence", text: Self.longestSentence)]
        XCTAssertEqual(Self.longestSentence.count, 123)
        var card: String = ""
        for id in VaultTutorial.cardLevels {
            let note: String = VaultTutorial.ideaCard(levelID: id, progress: VaultProgress.fresh, enabled: true) ?? ""
            XCTAssertFalse(note.isEmpty, "\(id): the level has a card")
            texts.append((name: "card \(id)", text: note))
            if note.count > card.count { card = note }
        }
        texts.append((name: "longest card", text: card))
        for step in ["turn", "check", "ring", "free"] {
            texts.append((name: "step \(step)", text: VaultTutorial.text(stepID: step)))
        }
        var longest: String = ""
        for entry in entries {
            var play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
            XCTAssertNil(VaultGuideFeedback.sentence(for: play), "\(entry.level.id): no sentence before a check")
            if case .failure(let rejected) = play.apply(.commit(tick: 1)) {
                XCTFail("\(entry.level.id): the check is refused: \(rejected.reason)")
            }
            let sentence: String = VaultGuideFeedback.sentence(for: play) ?? ""
            if sentence.count > longest.count { longest = sentence }
        }
        XCTAssertFalse(longest.isEmpty)
        texts.append((name: "longest start", text: longest))
        for hint in [VaultHint.ready, .notEnoughMoves, .impossible] {
            texts.append((name: "hint \(hint)", text: VaultGuideFeedback.hintSentence(hint)))
        }

        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 2000))
        let panel: ColorVaultsGuideView = ColorVaultsGuideView()
        panel.announcer = { (_: String) in }
        window.addSubview(panel)
        window.isHidden = false
        panel.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        panel.updateTraitsIfNeeded()
        let largest: UITraitCollection = UITraitCollection(
            preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let size: CGFloat = UIFont.preferredFont(forTextStyle: .body, compatibleWith: largest).pointSize
        for item in texts {
            panel.show(instruction: nil, card: nil, feedback: item.text)
            Self.fit(panel, width: 390)
            let label: UILabel = panel.label
            XCTAssertEqual(label.font.pointSize, size, accuracy: 0.5, "\(item.name): the largest text size")
            XCTAssertEqual(label.text, item.text, "\(item.name)")
            let line: CGFloat = label.font.lineHeight
            let needed: CGSize = label.sizeThatFits(CGSize(width: label.bounds.width,
                                                           height: CGFloat.greatestFiniteMagnitude))
            XCTAssertEqual(label.numberOfLines, 0, "\(item.name): any number of lines")
            XCTAssertGreaterThanOrEqual(label.bounds.height + 1, needed.height, "\(item.name): cut off")
            XCTAssertLessThanOrEqual(needed.width, label.bounds.width + 1, "\(item.name): too wide")
            let place: CGRect = label.convert(label.bounds, to: panel)
            XCTAssertTrue(panel.bounds.insetBy(dx: -1, dy: -1).contains(place), "\(item.name): inside the panel")
            if item.name.hasPrefix("longest") {
                XCTAssertGreaterThan(label.bounds.height, 1.5 * line, "\(item.name): wraps")
            }
            for button in [panel.acknowledgeButton, panel.hintButton] {
                XCTAssertGreaterThanOrEqual(min(button.bounds.width, button.bounds.height), Self.target,
                                            "\(item.name): button size")
            }
        }
        window.isHidden = true
        print("PROBE guide-largest-text texts=\(texts.count) size=\(size) card=\(card.count) start=\(longest.count)")
    }

    // MARK: - T-R03G1607-022: parity grids (US4)

    /// One catalog level at a setting: its readout and the states the lit drawing would bind (they do not depend on
    /// the tier; tier 3 compiles fastest).
    struct Shown {
        let entry: VaultCurriculumEntry
        let snapshot: VaultSceneSnapshot
        let readout: VaultReadout
        let states: VaultStateUniforms
        let rooms: [VaultRoom]

        init(_ entry: VaultCurriculumEntry, _ setting: VaultSetting) throws {
            self.entry = entry
            snapshot = try ColorVaultsSceneCompiler.compile(entry.level, setting: setting, tier: 3)
            readout = ColorVaultsField.readout(entry.level, setting)
            states = VaultStateUniforms(snapshot: snapshot, level: entry.level,
                                        palette: VaultPalette(name: entry.palette), variety: VaultVariety(entry: entry))
            rooms = ColorVaultsSceneCompiler.layout(entry.level)
        }

        /// The floor of room `c`; `uncoded` shades it as the program does without codes.
        func floor(_ name: String, _ c: Int, uncoded: Bool = false) -> VaultMarkCase {
            let lit: Bool = readout.chambers[c].isLit
            let hue: HueStep = readout.chambers[c].hue
            let room: VaultRoom = rooms[c]
            return VaultMarkCase(name: name, level: entry.level, states: states, kind: .vault, code: c,
                                 partClass: lit && !uncoded ? .floorLit : .floorDark,
                                 hue: uncoded ? 0 : Double(hue.rawValue), clue: lit && !uncoded ? .hue(hue) : nil,
                                 centre: SIMD3<Double>(room.x, 0, room.z), radius: room.radius, uncoded: uncoded)
        }

        /// The beacon of target slot `slot`; `uncoded` shades it as the program does without codes.
        func beacon(_ name: String, _ slot: Int, facing: VaultMarkCase.Facing = .up,
                    uncoded: Bool = false) -> VaultMarkCase {
            let record: VaultTargetRecord = snapshot.targets[slot]
            let star: Bool = record.target == ColorVaultsLevel.darkTarget
            let clue: VaultClueKind = star ? (record.holds ? .starDark : .starLeaks)
                : .hue(HueStep(wrapping: record.target))
            let partClass: VaultPartClass = star ? (record.holds ? .starHeld : .warn)
                : (record.holds ? .beaconHeld : .beaconDim)
            let room: VaultRoom = rooms[record.chamber]
            return VaultMarkCase(name: name, level: entry.level, states: states, kind: .targets, code: slot,
                                 partClass: uncoded ? .beaconDim : partClass,
                                 hue: star || uncoded ? 0 : Double(record.target), clue: uncoded ? nil : clue,
                                 centre: VaultClueSet.beaconCentre(room), radius: room.radius, uncoded: uncoded,
                                 facing: facing)
        }
    }

    /// The parity cases, each from the first catalog level that shows it: 12 lit floors, a dark floor, 12 dim and 12
    /// held beacons, both stars, a solved floor, two beacons seen from the side and an uncoded floor and beacon.
    static func markCases() throws -> [VaultMarkCase] {
        let entries: [VaultCurriculumEntry] = try ColorVaultsCurriculum.load().entries
        var found: [String: VaultMarkCase] = [:]
        var order: [String] = []
        for h in 0..<12 { order.append("floor-lit-\(h)") }
        order.append("floor-dark")
        for h in 0..<12 { order.append("beacon-dim-\(h)") }
        for h in 0..<12 { order.append("beacon-held-\(h)") }
        order.append(contentsOf: ["star-dark", "star-leaks"])
        for entry in entries where found.count < order.count {
            for (setting, atStart) in [(entry.level.startSetting, true), (entry.target, false)] {
                let readout: VaultReadout = ColorVaultsField.readout(entry.level, setting)
                var wanted: [(name: String, room: Int, floor: Bool)] = []
                for c in 1..<entry.level.chamberCount {
                    let chamber: VaultChamberReadout = readout.chambers[c]
                    let floorName: String = chamber.isLit ? "floor-lit-\(chamber.hue.rawValue)" : "floor-dark"
                    if atStart { wanted.append((name: floorName, room: c, floor: true)) }
                    let stored: Int = entry.level.targets[c]
                    if stored == ColorVaultsLevel.darkTarget {
                        wanted.append((name: chamber.isLit ? "star-leaks" : "star-dark", room: c, floor: false))
                    } else if stored >= 0 {
                        let holds: Bool = chamber.isLit && chamber.hue.rawValue == stored
                        wanted.append((name: (holds ? "beacon-held-" : "beacon-dim-") + "\(stored)", room: c,
                                       floor: false))
                    }
                }
                var shown: Shown?
                for want in wanted where found[want.name] == nil {
                    let view: Shown = try shown ?? Shown(entry, setting)
                    shown = view
                    if want.floor {
                        found[want.name] = view.floor(want.name, want.room)
                        continue
                    }
                    for (slot, record) in view.snapshot.targets.enumerated() where record.chamber == want.room {
                        found[want.name] = view.beacon(want.name, slot)
                    }
                }
            }
        }
        var out: [VaultMarkCase] = []
        for name in order {
            guard let item = found[name] else {
                XCTFail("no catalog level shows \(name)")
                continue
            }
            out.append(item)
        }
        let answered: Shown = try Shown(entries[0], entries[0].target)
        XCTAssertTrue(answered.states.solved, "cv-001 is solved at its answer")
        out.append(answered.floor("floor-solved", 1))
        out.append(answered.beacon("beacon-side", 0, facing: .side))
        out.append(answered.beacon("beacon-front", 0, facing: .front))
        out.append(answered.floor("floor-uncoded", 1, uncoded: true))
        out.append(answered.beacon("beacon-uncoded", 0, uncoded: true))
        return out
    }

    /// Draws each case on one host and compares every pixel with the twin; returns the program classes compared.
    static func compare(_ cases: [VaultMarkCase]) throws -> Set<Int> {
        let look: VaultLook = try Lit.look(0)
        let host: RenderHost = try RenderHost(scene: VaultClueCountScene())
        var classes: Set<Int> = []
        for item in cases {
            let scene: VaultClueGridScene = VaultClueGridScene(item: item, look: look)
            host.replaceScene(scene)
            let image: StillImage = try host.renderOffscreen(width: gridSize, height: gridSize, time: 0)
            XCTAssertNil(scene.errorMessage, "\(item.name): \(scene.errorMessage ?? "")")
            if compare(item, image: image, look: look) { classes.insert(item.program) }
        }
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Lit.finish(host, "mark parity")
        return classes
    }

    /// Whether the twin's coverage jumps within `edgeStep` of a cell round `position`.
    static func touchesEdge(_ item: VaultMarkCase, position: SIMD3<Double>, normal: SIMD3<Double>,
                            coverage: Double) -> Bool {
        let point: SIMD3<Double> = VaultClueSet.cluePoint(position, centre: item.centre, radius: item.radius)
        let cell: Double = VaultClueSet.cellShare * item.radius
        let p: SIMD2<Double> = SurfaceClue.cell(position: point, normal: normal, cell: cell)
        if abs(p.x) > wrapMargin || abs(p.y) > wrapMargin { return true }
        // The cell coordinate spans 2 over one cell, so one unit is half a cell in the world.
        let step: Double = edgeStep * cell / 2
        for direction in [item.axes.right, item.axes.up] {
            for sign in [-1.0, 1.0] {
                let near: Double = VaultShading.clueCoverage(item.clue, position: position + direction * (sign * step),
                                                             normal: normal, centre: item.centre, radius: item.radius)
                if abs(near - coverage) > edgeJump { return true }
            }
        }
        return false
    }

    /// Compares one grid with the twin; true when it was compared.
    static func compare(_ item: VaultMarkCase, image: StillImage, look: VaultLook) -> Bool {
        guard image.width == gridSize, image.height == gridSize else {
            XCTFail("\(item.name): \(image.width) × \(image.height) pixels")
            return false
        }
        let axes: (right: SIMD3<Double>, up: SIMD3<Double>, normal: SIMD3<Double>) = item.axes
        var worst: Int = 0
        var compared: Int = 0
        var skipped: Int = 0
        var covered: Int = 0
        for y in 0..<gridSize {
            // Row 0 of a still is its top row.
            let sy: Double = 1 - 2 * (Double(y) + 0.5) / Double(gridSize)
            for x in 0..<gridSize {
                let sx: Double = 2 * (Double(x) + 0.5) / Double(gridSize) - 1
                let across: SIMD3<Double> = axes.right * sx + axes.up * sy
                let position: SIMD3<Double> = item.centre + across * item.span
                let normal: SIMD3<Double> = normalised(axes.normal + across * 0.6)
                let toViewer: SIMD3<Double> = normalised(SIMD3<Double>(0.25 * sx, 1, 0.6 - 0.2 * sy))
                let coverage: Double = VaultShading.clueCoverage(item.clue, position: position, normal: normal,
                                                                 centre: item.centre, radius: item.radius)
                if item.clue != nil, touchesEdge(item, position: position, normal: normal, coverage: coverage) {
                    skipped += 1
                    continue
                }
                let dx: Double = position.x - item.centre.x
                let dz: Double = position.z - item.centre.z
                let q: Double = item.kind == .vault && !item.uncoded
                    ? (dx * dx + dz * dz).squareRoot() / item.radius : 0
                let shaded: SIMD3<Double> = VaultShading.color(
                    class: item.partClass, normal: normal, toViewer: toViewer, look: look, hue: item.hue, q: q,
                    solved: item.states.solved, variety: item.states.variety, highlight: item.highlight,
                    clueCoverage: coverage)
                if coverage > 0.5 { covered += 1 }
                let o: Int = (y * gridSize + x) * 4
                for c in 0..<3 { worst = max(worst, abs(Int(image.rgba[o + c]) - ParityGrid.byte(shaded[c]))) }
                compared += 1
            }
        }
        print("PROBE mark-parity \(item.name) \(worst)")
        print("PROBE mark-parity-cells \(item.name) class=\(item.program) compared=\(compared) skipped=\(skipped) "
              + "covered=\(covered)")
        XCTAssertLessThanOrEqual(worst, ColorVaultsLookParityTests.toleranceBytes, "\(item.name): \(worst)/255")
        XCTAssertGreaterThan(compared, 5 * skipped, "\(item.name): \(skipped) skipped of \(compared)")
        if item.clue == nil {
            XCTAssertEqual(covered, 0, "\(item.name): no mark")
        } else {
            XCTAssertGreaterThan(covered, 0, "\(item.name): the mark covers pixels")
            XCTAssertLessThan(covered, compared, "\(item.name): the mark leaves pixels")
        }
        return true
    }

    func testMarksMatchTheTwin() throws {
        let cases: [VaultMarkCase] = try Self.markCases()
        XCTAssertEqual(cases.count, 44, "39 states, a solved floor, two side views, two uncoded parts")
        let classes: Set<Int> = try Self.compare(cases)
        XCTAssertEqual(classes, [ColorVaultsShaders.vaultClueProgram, ColorVaultsShaders.targetsClueProgram])

        // US4 AC3 (P10): a previewed setting carries the marks and colours of a new drawing at that setting.
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Lit.entry("cv-042", in: curriculum)
        let start: VaultSetting = entry.level.startSetting
        guard let turn = DialTurn(control: 1, direction: 1),
              let next = ColorVaultsField.turned(entry.level, start, turn) else {
            XCTFail("cv-042: gate 1 turns up")
            return
        }
        let drawing: ColorVaultsLitDrawing = try Lit.drawing(entry, setting: start, look: try Lit.look(0))
        drawing.setBeat(0)
        drawing.setClues(true)
        let host: RenderHost = try RenderHost(scene: drawing)
        let before: StillImage = try host.renderOffscreen(width: Self.frameSize, height: Self.frameSize, time: 0)
        drawing.update(setting: next)
        let previewed: StillImage = try host.renderOffscreen(width: Self.frameSize, height: Self.frameSize, time: 0)
        let new: ColorVaultsLitDrawing = try Lit.drawing(entry, setting: next, look: try Lit.look(0))
        new.setBeat(0)
        new.setClues(true)
        host.replaceScene(new)
        let direct: StillImage = try host.renderOffscreen(width: Self.frameSize, height: Self.frameSize, time: 0)
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(new.fallbackReason, "\(new.fallbackReason ?? "")")
        XCTAssertNotEqual(before, previewed, "the preview changes the frame")
        XCTAssertEqual(previewed, direct, "the preview is the frame of its setting")
        Lit.finish(host, "preview")
    }

    func testMarksWithHighlightMatchTheTwin() throws {
        let strength: Double = VaultInputSettings.standard.highlightGain
        var cases: [VaultMarkCase] = []
        for item in try Self.markCases() where !item.uncoded { cases.append(item.highlighted(strength)) }
        let classes: Set<Int> = try Self.compare(cases)
        XCTAssertEqual(classes, [ColorVaultsShaders.vaultClueHighlightProgram,
                                 ColorVaultsShaders.targetsClueHighlightProgram])
    }

    // MARK: - T-R03G1607-022: frames (US4)

    /// The program class of the vault part, the targets part and every other part of `drawing`, checked against the
    /// expected classes; the others keep their base class.
    static func checkClasses(_ drawing: ColorVaultsLitDrawing, vault: Int, targets: Int, _ label: String) {
        for part in drawing.snapshot.parts {
            let built: Int? = drawing.programClass(part.kind, part.index)
            let expected: Int
            switch part.kind {
            case .vault: expected = vault
            case .targets: expected = targets
            default: expected = VaultProgram(kind: part.kind).rawValue
            }
            XCTAssertEqual(built, expected, "\(label): \(part.kind) \(part.index)")
        }
    }

    func testCluesOffFramesAreUnchanged() throws {
        XCTAssertEqual(ColorVaultsShaders.cluePrograms, [9, 10, 11, 12])
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Lit.entry("cv-081", in: curriculum)
        let start: VaultSetting = entry.level.startSetting
        let size: Int = Self.frameSize
        let plain: ColorVaultsLitDrawing = try Lit.drawing(entry, setting: start, look: try Lit.look(0))
        plain.setBeat(0)
        let host: RenderHost = try RenderHost(scene: plain)
        let never: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.checkClasses(plain, vault: 0, targets: 3, "never set")
        XCTAssertFalse(plain.cluesOn, "marks are off until asked for")

        let drawing: ColorVaultsLitDrawing = try Lit.drawing(entry, setting: start, look: try Lit.look(0))
        drawing.setBeat(0)
        drawing.setClues(false)
        host.replaceScene(drawing)
        let off: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.checkClasses(drawing, vault: 0, targets: 3, "set to false")
        drawing.setClues(true)
        let on: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.checkClasses(drawing, vault: 9, targets: 10, "on")
        XCTAssertTrue(drawing.cluesOn)
        drawing.setClues(false)
        let again: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.checkClasses(drawing, vault: 0, targets: 3, "on, then off")
        XCTAssertEqual(off, never, "set to false")
        XCTAssertEqual(again, never, "on, then off")
        XCTAssertNotEqual(on, never, "the marks show")

        // Chamber 3 has a target, so its selection highlights both the vault and the targets part.
        let gain: Double = VaultInputSettings.standard.highlightGain
        drawing.setHighlight(.room(3), gain: gain)
        let selected: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.checkClasses(drawing, vault: 6, targets: 8, "selected")
        drawing.setClues(true)
        let selectedOn: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.checkClasses(drawing, vault: 11, targets: 12, "selected, on")
        drawing.setClues(false)
        let selectedAgain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(selectedAgain, selected, "selected: on, then off")
        XCTAssertNotEqual(selectedOn, selected, "selected: the marks show")
        drawing.setHighlight(nil, gain: gain)
        let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(cleared, never, "nothing selected, marks off")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Lit.finish(host, "clues off")
        print("PROBE marks-off cv-081 changed=\(Self.changedPixels(on, never).count)")
    }

    func testCluesReturnAfterRelease() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Lit.entry("cv-042", in: curriculum)
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Lit.finalScene(
            entry, setting: entry.level.startSetting, tier: 0)
        final.drawing.setClues(true)
        let size: Int = Self.frameSize
        let host: RenderHost = try RenderHost(scene: final.scene)
        let first: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        final.drawing.releaseGPU()
        let released: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(released, first, "after releaseGPU")
        let generation: Int = host.generation
        host.recreateContext()
        XCTAssertNotEqual(host.generation, generation, "a new context")
        let recreated: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(recreated, first, "on the new context")
        Self.checkClasses(final.drawing, vault: 9, targets: 10, "on the new context")
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Lit.finish(host, "clues after release")
    }

    func testClueUniformCounts() throws {
        let expected: [(classIndex: Int, count: Int)] = [
            (classIndex: 9, count: 41), (classIndex: 10, count: 39), (classIndex: 11, count: 44),
            (classIndex: 12, count: 42),
        ]
        let scene: VaultClueCountScene = VaultClueCountScene()
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.gridSize, height: Self.gridSize, time: 0)
        XCTAssertTrue(scene.failures.isEmpty, "program builds: \(scene.failures)")
        for item in expected {
            let count: Int = scene.vectors[item.classIndex] ?? -1
            print("PROBE uniform-vectors \(item.classIndex) \(count)")
            XCTAssertEqual(count, item.count, "class \(item.classIndex): \(scene.names[item.classIndex] ?? [])")
            XCTAssertLessThanOrEqual(count, ColorVaultsLookParityTests.uniformBudget, "class \(item.classIndex)")
        }
        Lit.finish(host, "clue uniform count")
    }

    func testFallbackShowsTheNotice() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Lit.entry("cv-021", in: curriculum)
        let text: String = "Hue marks need the full renderer."
        for (fails, marks) in [(true, true), (true, false), (false, true), (false, false)] {
            let label: String = "failure \(fails), marks \(marks)"
            let drawing: ColorVaultsLitDrawing = try Lit.drawing(entry, setting: entry.level.startSetting,
                                                                 look: try Lit.look(0))
            drawing.failSetupForTesting = fails
            drawing.setClues(marks)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try host.renderOffscreen(width: Self.gridSize, height: Self.gridSize, time: 0)
            XCTAssertGreaterThan(StillProbe.litPixels(image), 0, "\(label): the scene is drawn")
            XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
            let fallback: Bool = drawing.fallbackReason != nil
            XCTAssertEqual(fallback, fails, "\(label): \(drawing.fallbackReason ?? "lit")")
            Lit.finish(host, label)

            let panel: ColorVaultsGuideView = ColorVaultsGuideView()
            var announced: [String] = []
            panel.announcer = { (line: String) in announced.append(line) }
            panel.note = VaultComfortMapping.notice(cluesOn: drawing.cluesOn, fallbackActive: fallback)
            let expected: String? = fails && marks ? text : nil
            XCTAssertEqual(panel.noteLabel.text, expected, label)
            XCTAssertEqual(panel.noteLabel.isHidden, expected == nil, label)
            XCTAssertEqual(announced, expected.map { [$0] } ?? [], label)
        }
    }

    // MARK: - T-R03G1607-027: calm visuals (US5)

    func testReduceMotionFramesAreEqual() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Lit.entry("cv-081", in: curriculum)
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Lit.finalScene(
            entry, setting: entry.level.startSetting, tier: 0)
        let drawing: ColorVaultsLitDrawing = final.drawing
        drawing.setClues(true)
        let size: Int = Self.frameSize
        let later: Double = Double(Self.halfSecondBeats) / 60
        let host: RenderHost = try RenderHost(scene: final.scene)
        drawing.setReduceMotion(true)
        drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        drawing.setBeat(Self.halfSecondBeats)
        let second: StillImage = try host.renderOffscreen(width: size, height: size, time: later)
        XCTAssertEqual(drawing.drawnBeat(), 0, "the beat is held")
        drawing.setReduceMotion(false)
        let moving: StillImage = try host.renderOffscreen(width: size, height: size, time: later)
        XCTAssertEqual(first, second, "Reduce Motion: 0.5 s apart")
        XCTAssertNotEqual(first, moving, "without Reduce Motion the light tubes pulse")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        Lit.finish(host, "reduce motion")
    }

    /// The frames of `entry` at its answer without a factor and at `factors`, from the lit drawing alone.
    static func celebration(_ entry: VaultCurriculumEntry,
                            factors: [Double]) throws -> (rest: StillImage, frames: [StillImage]) {
        let drawing: ColorVaultsLitDrawing = try Lit.drawing(entry, setting: entry.target, look: try Lit.look(0))
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let rest: StillImage = try host.renderOffscreen(width: celebrationSize, height: celebrationSize, time: 0)
        var frames: [StillImage] = []
        for factor in factors {
            drawing.setCelebration(factor: factor)
            frames.append(try host.renderOffscreen(width: celebrationSize, height: celebrationSize, time: 0))
        }
        XCTAssertNil(drawing.fallbackReason, "\(entry.level.id): \(drawing.fallbackReason ?? "")")
        Lit.finish(host, "celebration \(entry.level.id)")
        return (rest, frames)
    }

    func testCelebrationFactorOneIsUnchanged() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        for id in ["cv-001", "cv-042"] {
            let entry: VaultCurriculumEntry = try Lit.entry(id, in: curriculum)
            let factors: [Double] = [1.25, 2, 5, 1, -3, Double.nan, Double.infinity]
            let result: (rest: StillImage, frames: [StillImage]) = try Self.celebration(entry, factors: factors)
            let rest: StillImage = result.rest
            for i in 3..<factors.count { XCTAssertEqual(result.frames[i], rest, "\(id): factor \(factors[i])") }
            XCTAssertEqual(result.frames[2], result.frames[1], "\(id): 5 is 2")
            let bright: StillImage = result.frames[0]

            let snapshot: VaultSceneSnapshot = try Lit.scene(entry, setting: entry.target, tier: 0)
            let states: VaultStateUniforms = Lit.checkedStates(entry, snapshot: snapshot)
            let masks: Lit.VaultMasks = Lit.masks(snapshot, coded: Lit.coded(snapshot, level: entry.level),
                                                  states: states, size: Self.celebrationSize)
            var changed: [Bool] = [Bool](repeating: false, count: rest.rgba.count / 4)
            for p in Self.changedPixels(bright, rest) { changed[p] = true }

            // Outside the floors, held beacons and held stars nothing changes.
            let allowed: ProjectedCoverage = ProjectedCoverage.union(
                [masks.layers[VaultPartClass.floorLit.rawValue], masks.layers[VaultPartClass.beaconHeld.rawValue],
                 masks.layers[VaultPartClass.starHeld.rawValue]], size: Self.celebrationSize).dilated(radius: 1)
            var stray: Int = 0
            for p in changed.indices where changed[p] && !allowed.cells[p] { stray += 1 }
            XCTAssertEqual(stray, 0, "\(id): pixels changed outside the celebrated parts")

            // Each celebrated class brightens and no pixel of it darkens.
            var celebrated: [VaultPartClass] = [.floorLit, .beaconHeld]
            if id == "cv-042" { celebrated.append(.starHeld) }
            for partClass in celebrated {
                let mask: ProjectedCoverage = Lit.measured(masks, [partClass]).eroded(radius: 1)
                var brighter: Int = 0
                var darker: Int = 0
                for p in 0..<mask.cells.count where mask.cells[p] {
                    let change: Double = Lit.luminance(bright.rgba, p * 4) - Lit.luminance(rest.rgba, p * 4)
                    if change > 0 { brighter += 1 }
                    if change < -0.005 { darker += 1 }
                }
                print("PROBE celebration \(id) \(partClass) brighter=\(brighter) of \(mask.count)")
                XCTAssertGreaterThan(brighter, 0, "\(id): \(partClass) brightens")
                XCTAssertEqual(darker, 0, "\(id): \(partClass) darkens somewhere")
            }

            // Every other class keeps its pixels. A raised floor can stand in front of a part, so the floors above the
            // outer vault's are taken out of the masks of the parts; a dark floor is measured by itself.
            var raised: [ProjectedCoverage] = []
            for floor in masks.floors where floor.top > 0.1 + Lit.floorGap { raised.append(floor.mask) }
            var steady: Int = 0
            for partClass in [VaultPartClass.tube, .tileOpen, .tileFilter, .pointerPass, .pointerClosed, .floorDark] {
                var mask: ProjectedCoverage = Lit.measured(masks, [partClass])
                mask = partClass == .floorDark ? mask.eroded(radius: 1) : Lit.without(mask, raised, erode: 1)
                var moved: Int = 0
                for p in 0..<mask.cells.count where mask.cells[p] && changed[p] { moved += 1 }
                print("PROBE celebration \(id) \(partClass) moved=\(moved) of \(mask.count)")
                XCTAssertEqual(moved, 0, "\(id): \(partClass) changes")
                steady += mask.count
            }
            XCTAssertGreaterThan(steady, 0, "\(id): other parts are measured")
        }
    }

    // MARK: - T-R03G1607-027: stills (US5, P8, P9)

    /// One still of P8: 1,024 × 1,024 pixels unless given.
    struct Still {
        let id: String
        let entry: VaultCurriculumEntry
        let setting: VaultSetting
        var marks: Bool = true
        var width: Int = 1024
        var height: Int = 1024
        var camera: OrbitCamera?
        var reduceFlashing: Bool = false
        var factor: Double = 1
    }

    /// The still as the first frame of its own host, with the marks on or off.
    static func draw(_ still: Still, marks: Bool) throws -> StillImage {
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Lit.finalScene(
            still.entry, setting: still.setting, tier: 0, reduceFlashing: still.reduceFlashing)
        final.drawing.camera = still.camera
        final.drawing.setClues(marks)
        final.drawing.setCelebration(factor: still.factor)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let image: StillImage = try host.renderOffscreen(width: still.width, height: still.height, time: 0)
        XCTAssertNil(final.drawing.fallbackReason, "\(still.id): \(final.drawing.fallbackReason ?? "")")
        XCTAssertNil(final.drawing.sceneReason, "\(still.id): \(final.drawing.sceneReason ?? "")")
        XCTAssertNil(final.scene.lastError, "\(still.id): \(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(still.id): \(String(describing: host.lastError))")
        XCTAssertEqual(final.drawing.celebrationFactor, still.factor, "\(still.id): the factor")
        Lit.finish(host, "still \(still.id)")
        return image
    }

    /// `level` at its start with gate 1 turned up `count` times.
    static func turned(_ entry: VaultCurriculumEntry, up count: Int, hues: [Int]) throws -> VaultSetting {
        var setting: VaultSetting = entry.level.startSetting
        for _ in 0..<count {
            guard let turn = DialTurn(control: 1, direction: 1),
                  let next = ColorVaultsField.turned(entry.level, setting, turn) else {
                XCTFail("\(entry.level.id): gate 1 turns up")
                throw MissingVaultLevel(id: entry.level.id)
            }
            setting = next
        }
        var shown: [Int] = []
        for hue in ColorVaultsField.hues(entry.level, setting) { shown.append(hue.rawValue) }
        XCTAssertEqual(shown, hues, "\(entry.level.id): the hues of the still")
        return setting
    }

    /// The least y of the three vertices of triangle `triangle` of `mesh`.
    static func lowest(_ mesh: Mesh, triangle: Int) -> Double {
        var y: Double = Double.infinity
        for corner in 0..<3 { y = min(y, mesh.positions[Int(mesh.indices[triangle * 3 + corner])].y) }
        return y
    }

    /// Per lit depth-1 floor of `still` the lowest ratio (L_off + 0.05) ÷ (L_on + 0.05) over the pixels of its top face
    /// that nothing hides and whose centre the floor's mark covers fully (the twin's coverage is 1, P9), and their
    /// count. A stripe is fully covered only along its middle line, so a pixel is judged at its centre, where the
    /// fragment is shaded.
    static func contrast(_ still: Still, camera: OrbitCamera, off: StillImage,
                         on: StillImage) throws -> [(room: Int, ratio: Double, pixels: Int)] {
        let level: ColorVaultsLevel = still.entry.level
        let snapshot: VaultSceneSnapshot = try Lit.scene(still.entry, setting: still.setting, tier: 0)
        let matrix: Mat4 = camera.viewProjection(aspect: 1)
        let rooms: [VaultRoom] = ColorVaultsSceneCompiler.layout(level)
        let readout: VaultReadout = ColorVaultsField.readout(level, still.setting)
        var others: [Mesh] = []
        var floors: [Int: Mesh] = [:]
        var tops: [Int: Mesh] = [:]
        for part in Lit.coded(snapshot, level: level) {
            guard part.kind == .vault else {
                others.append(part.mesh)
                continue
            }
            let triangles: [Int: [Int]] = Lit.codeTriangles(part.mesh, scale: VaultPartCodes.scale)
            for room in triangles.keys.sorted() {
                let all: [Int] = triangles[room] ?? []
                floors[room] = part.mesh.subMesh(triangles: all)
                // The mark lies on the top face; the side wall of the same floor shows no mark and is not judged.
                guard let top = rooms.first(where: { $0.chamber == room })?.top else { continue }
                var flat: [Int] = []
                for t in all where lowest(part.mesh, triangle: t) > top - Lit.floorGap { flat.append(t) }
                tops[room] = part.mesh.subMesh(triangles: flat)
            }
        }
        let size: Int = still.width
        let hiding: ProjectedCoverage = ProjectedCoverage.mask(others, viewProjection: matrix, size: size)
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        var out: [(room: Int, ratio: Double, pixels: Int)] = []
        for room in rooms where room.depth == 1 && readout.chambers[room.chamber].isLit {
            guard let floor = tops[room.chamber] else { continue }
            var higher: [Mesh] = []
            for other in rooms where other.top > room.top + Lit.floorGap {
                if let mesh = floors[other.chamber] { higher.append(mesh) }
            }
            var masks: [ProjectedCoverage] = [hiding]
            if !higher.isEmpty { masks.append(ProjectedCoverage.mask(higher, viewProjection: matrix, size: size)) }
            let seen: ProjectedCoverage = Lit.without(ProjectedCoverage.mask([floor], viewProjection: matrix,
                                                                             size: size), masks, erode: 1)
            let kind: VaultClueKind = .hue(readout.chambers[room.chamber].hue)
            let centre: SIMD3<Double> = SIMD3<Double>(room.x, 0, room.z)
            var lowest: Double = Double.infinity
            var pixels: Int = 0
            for p in 0..<seen.cells.count where seen.cells[p] {
                let ndc: Vec2 = Vec2(2 * (Double(p % size) + 0.5) / Double(size) - 1,
                                     1 - 2 * (Double(p / size) + 0.5) / Double(size))
                let ray: (origin: Vec3, direction: Vec3) = camera.ray(ndc: ndc, aspect: 1)
                let t: Double = (room.top - ray.origin.y) / ray.direction.y
                let x: Double = ray.origin.x + t * ray.direction.x
                let z: Double = ray.origin.z + t * ray.direction.z
                let dx: Double = x - room.x
                let dz: Double = z - room.z
                let full: Bool = t > 0 && (dx * dx + dz * dz).squareRoot() < room.radius
                    && VaultShading.clueCoverage(kind, position: SIMD3<Double>(x, room.top, z), normal: up,
                                                 centre: centre, radius: room.radius) >= 1
                guard full else { continue }
                pixels += 1
                let plain: Double = Lit.luminance(off.rgba, p * 4) + 0.05
                lowest = min(lowest, plain / (Lit.luminance(on.rgba, p * 4) + 0.05))
            }
            out.append((room: room.chamber, ratio: lowest, pixels: pixels))
        }
        return out
    }

    func testGuideStills() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        let first: VaultCurriculumEntry = try Lit.entry("cv-001", in: curriculum)
        let leak: VaultCurriculumEntry = try Lit.entry("cv-042", in: curriculum)
        let deep: VaultCurriculumEntry = try Lit.entry("cv-081", in: curriculum)
        let start: VaultSetting = try Self.turned(deep, up: 0, hues: [3, 1, 10, 7, 0, 11, 3, 8, 8])
        let snapshot: VaultSceneSnapshot = try Lit.scene(deep, setting: start, tier: 0)
        var close: OrbitCamera = ColorVaultsSceneCompiler.camera(snapshot)
        close.yaw = 0.6
        close.pitch = 1.2
        close.distance = 1.2 * snapshot.boundsRadius
        // The near plane of the game's own orbit camera (`SphereFraming`); the authored 0.5 r would cut the scene here.
        close.near = 0.25 * snapshot.boundsRadius
        let aspect: Double = Double(Self.portraitWidth) / Double(Self.portraitHeight)
        let portrait: OrbitCamera = ColorVaultsInteraction(level: deep.level, snapshot: snapshot,
                                                           aspect: aspect).camera
        let stills: [Still] = [
            Still(id: "cv-001-past-clues", entry: first, setting: try Self.turned(first, up: 4, hues: [3, 7])),
            Still(id: "cv-001-celebration-reduced", entry: first, setting: first.target, reduceFlashing: true,
                  factor: 1.25),
            Still(id: "cv-042-leak-clues", entry: leak, setting: try Self.turned(leak, up: 2, hues: [5, 9, 1, 6])),
            Still(id: "cv-081-start-clues", entry: deep, setting: start),
            Still(id: "cv-081-close-clues", entry: deep, setting: start, camera: close),
            Still(id: "cv-081-portrait", entry: deep, setting: start, marks: false, width: Self.portraitWidth,
                  height: Self.portraitHeight, camera: portrait),
        ]
        var digests: Set<String> = []
        for still in stills {
            let image: StillImage = try Self.draw(still, marks: still.marks)
            XCTAssertEqual(image.width, still.width, still.id)
            XCTAssertEqual(image.height, still.height, still.id)
            XCTAssertGreaterThan(StillProbe.litPixels(image), 0, "\(still.id): shows the scene")
            let hex: String = try StillProbe.record(image, id: still.id, folder: folder)
            print(StillProbe.line(probe: "still", id: "\(still.id) \(runtime)", sha256: hex))
            digests.insert(hex)
            guard still.marks else { continue }
            let bare: StillImage = try Self.draw(still, marks: false)
            let grey: Int = Self.changedInGrey(image, bare)
            print("PROBE mark-grey \(still.id) \(grey)")
            XCTAssertGreaterThan(grey, 0, "\(still.id): the marks show without colour")
            guard still.id == "cv-081-close-clues", let camera = still.camera else { continue }
            let floors: [(room: Int, ratio: Double, pixels: Int)] = try Self.contrast(still, camera: camera, off: bare,
                                                                                      on: image)
            var rooms: [Int] = []
            var lowest: Double = Double.infinity
            for floor in floors {
                rooms.append(floor.room)
                lowest = min(lowest, floor.ratio)
                print("PROBE mark-contrast-room \(still.id) \(floor.room) \(floor.ratio) pixels=\(floor.pixels)")
                XCTAssertGreaterThan(floor.pixels, 0, "\(still.id): room \(floor.room) has covered pixels")
                XCTAssertGreaterThanOrEqual(floor.ratio, Self.leastContrast, "\(still.id): room \(floor.room)")
            }
            XCTAssertEqual(rooms, [1, 7], "the lit floors at depth 1")
            print("PROBE mark-contrast \(still.id) \(lowest)")
        }
        XCTAssertEqual(digests.count, stills.count, "six different stills")
    }
}
#endif
