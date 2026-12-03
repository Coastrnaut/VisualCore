// RippleClockworkGuideTests — feature R03-G02-07 T-R03G0207-025 (agent H) (FR-R03G0207-004, 005, 008, 009, 010;
// SC-R03G0207-005, SC-R03G0207-008; US2 … US5; research D5, D9 and "Implement amendments" item 1;
// contracts/guide.md §iOS (Ripple)). Simulator tests of the Ripple guide views, the part elements and the clue drawing,
// modelled on Harmonic Helix's R03-G01-07 guide tests:
//   - levelListShowsEveryLevelAndRefusesLocked (US2): `RippleClockworkLevelListView` (the shared `LevelListView`
//     over `ClockLevelRules`) of a fresh `ClockProgress` holds 100 cells whose accessibility labels are the
//     `ClockLevelList` entries' labels and whose identifiers are "rc.level.001" … "rc.level.100"; every cell's tap is
//     wired to the list; rc-001 reports `onOpen("rc-001")`, the locked rc-002 reports `locked(previous: 1)` with
//     "Locked: solve level 1 first."; after solving rc-001 unaided, `update` shows its filled ring and rc-002 opens.
//     Prints `PROBE guide-view cells=<n> locked=<n> refusal="<text>" first="<label>" second="<label>"`.
//   - guideViewAnnouncesAndReplacesFeedback (US1, US3): `RippleClockworkGuideView()` (prefix "rc") with an injected
//     announcer announces the tutorial instruction, the rc-022 idea card and each new feedback sentence once; a newer
//     sentence replaces the older one in the label; the hint button's value follows `hintLevel`; both buttons are
//     wired and call their hooks. Prints `PROBE guide-feedback …`.
//   - partElementsReadOrderAndShape (US4 scenario 3): `RippleClockworkInputView` over rc-081 (3 nodes, 2 capsules)
//     ends its accessibility elements with one static-text element per node, then per capsule, labelled
//     `RippleClockworkInteraction.nodeLabel(level:node:)` ("Node k of n, shape, tick t") and
//     `capsuleLabel(level:volume:)` ("Capsule v, crosses"). Prints `PROBE guide-parts …`.
//   - clueShadingMatchesTheTwin (SC-005; research D5): the production fragment of each clued part class
//     (`RippleClockworkShaders.fragment(partClass:)`) drawn full-screen by a test vertex stage whose varyings are
//     linear in the screen position, once per clued part of rc-081 (3 nodes, 2 capsules, 3 dial gears) with that
//     part's role, clue and cell (`ClockClueSet.clue(kind:index:level:)`) bound by the production uniform writers.
//     Every pixel is within 2/255 of `ClockShading.shade(…, clue:position:cell:)`; pixels within 1 % of a cell edge
//     (where `fract` wraps) are skipped and counted. Prints `PROBE guide-clue-parity <kind> <index> max=<n> …`.
//   - cluesOffLeaveTheFrameUnchanged (research D5): rc-081 lit with its sheet and no `setClues` equals the frame with
//     `setClues(level:on: false)` byte for byte; clues on only darken and change node, capsule and gear pixels;
//     switching clues off again restores the first frame. Prints `PROBE guide-clues-off …`.
//   - closeUpCluesShowNodeAndCapsule (SC-008): close-ups of node 1 and capsule 1 of rc-081 (lit drawing without the
//     sheet, camera at 3 radii from the part's centre); at least a tenth of the lit pixels the part's projected mesh
//     covers are darkened by the clue, and no channel brightens.
//   - guideStills (SC-005, SC-008): clue frames of rc-002, rc-022 and rc-081 (presentation scene, tier 0, target
//     setting, tick 0, 256 × 256 px, clues on) and the Reduce Flashing celebration end frame of rc-001 (the reduced
//     curve `GuideCelebration.glowFactor(t:reduced: true)` through `setCelebration(factor:)` over 1 s at 60 Hz,
//     ending at 1.25).
// Every still (the close-ups too) prints `PROBE guide-still <name> sha256=<hex>` of its PNG bytes; only when
// `VC_WRITE_STILLS` names a folder is it written there as <name>.png (guide-rc-002-clues, guide-rc-022-clues,
// guide-rc-081-clues, guide-rc-081-closeup-node-1, guide-rc-081-closeup-capsule-1, guide-rc-001-celebration).
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI
@testable import RippleClockworkExperience

/// Records what the Ripple guide views report through their closures (test only).
@MainActor final class ClockGuideLog {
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
/// (0.25 sx, −0.2 sy, 1), `v_uv` = (0.5, 0.5) (sheet height 0; no clued class reads it). Binds the look, the role,
/// `u_highlight` = 0 and the clue uniforms with the production writers of `RippleClockworkShaders`.
@MainActor final class RippleClockworkClueGridScene: RenderScene {
    let look: ClockLook
    let partClass: ClockPartClass
    let role: SIMD3<Double>
    let clue: ClockClue
    let cell: Double
    let span: Double
    let offset: SIMD3<Double>
    private(set) var errorMessage: String?
    private var program: ShaderProgram?

    init(look: ClockLook, partClass: ClockPartClass, role: SIMD3<Double>, clue: ClockClue, cell: Double,
         span: Double, offset: SIMD3<Double>) {
        self.look = look
        self.partClass = partClass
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
        out vec3 v_normal;
        out vec3 v_toViewer;
        out vec2 v_uv;
        out vec3 v_world;
        void main() {
            vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
            vec2 s = p * 2.0 - 1.0;
            v_world = vec3(s * \(Self.literal(span)) + vec2(\(ox), \(oy)), \(oz));
            v_normal = vec3(0.6 * s.x, 0.6 * s.y, 1.0);
            v_toViewer = vec3(0.25 * s.x, -0.2 * s.y, 1.0);
            v_uv = vec2(0.5, 0.5);
            gl_Position = vec4(s, 0.0, 1.0);
        }
        """
    }

    func setup(_ context: RenderContext) throws {
        do {
            program = try context.resources.program(vertex: vertex,
                                                    fragment: RippleClockworkShaders.fragment(partClass: partClass),
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "rc-clue-grid.vert",
                                                    fragmentName: "rc-clue-grid.frag")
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
        RippleClockworkShaders.setRole(program, role: role)
        RippleClockworkShaders.setLookUniforms(program, look: look, partClass: partClass)
        RippleClockworkShaders.setHighlight(program, gain: 0)
        RippleClockworkShaders.setClue(program, clue: clue, cell: cell)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct RippleClockworkGuideTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The parity grid edge in points.
    static let gridPoints: Int = 64
    /// The level of the parity, clues-off, part-element and close-up checks (3 nodes, 2 capsules, 3 dial gears).
    static let largestID: String = "rc-081"
    /// The levels drawn as clue stills (two nodes; a node and a capsule; three nodes, two capsules).
    static let clueStillIDs: [String] = ["rc-002", "rc-022", "rc-081"]
    /// The level drawn as the celebration still.
    static let celebrationID: String = "rc-001"
    /// The reduced celebration's end factor (1 + 0.25 · min(t / 1, 1) at t = 1).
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
    /// The close-up eye distance in part radii.
    static let closeUpRadii: Double = 3
    /// An encoded channel sum above this marks a lit pixel of a close-up.
    static let litSum: Int = 30
    /// The least lit part pixels of a close-up.
    static let minimumCloseUpPixels: Int = 2_000

    // MARK: - Helpers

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

    /// The PNG of `image`, its probe line and, only when `folder` is set, the file <name>.png there.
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
    static func part(_ snapshot: ClockSceneSnapshot, kind: ClockPartKind, index: Int) -> ClockScenePart? {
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

    /// A close-up camera of a part of world radius `radius` whose mesh has `positions`: target the mesh's box centre,
    /// distance `closeUpRadii` radii, yaw 0.6, pitch 0.35 (the still view's angles).
    static func closeUpCamera(positions: [Vec3], radius: Double) -> OrbitCamera {
        let distance: Double = closeUpRadii * radius
        return OrbitCamera(target: centre(positions), distance: distance, yaw: 0.6, pitch: 0.35,
                           fovY: Double.pi / 3, near: 0.05 * radius, far: distance + 60 * radius)
    }

    /// The CPU coverage of `mesh` through `camera` at `size` × `size` (aspect 1), rows top-down like `StillImage`:
    /// every triangle filled where a pixel centre lies inside it (either winding); occlusion is ignored.
    static func coverage(_ mesh: Mesh, camera: OrbitCamera, size: Int) -> [Bool] {
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let scale: Double = Double(size)
        var mask: [Bool] = [Bool](repeating: false, count: size * size)
        var xs: [Double] = []
        var ys: [Double] = []
        var valid: [Bool] = []
        for position in mesh.positions {
            let clip: Vec4 = matrix * Vec4(position, 1)
            let ok: Bool = clip.w > 1e-9
            let w: Double = ok ? clip.w : 1
            xs.append((clip.x / w * 0.5 + 0.5) * scale)
            ys.append((clip.y / w * 0.5 + 0.5) * scale)
            valid.append(ok)
        }
        var t: Int = 0
        while t + 2 < mesh.indices.count {
            let a: Int = Int(mesh.indices[t])
            let b: Int = Int(mesh.indices[t + 1])
            let c: Int = Int(mesh.indices[t + 2])
            t += 3
            guard valid[a], valid[b], valid[c] else { continue }
            let area: Double = RippleClockworkLitStillTests.edge(xs[a], ys[a], xs[b], ys[b], xs[c], ys[c])
            guard abs(area) > 1e-12 else { continue }
            let minX: Int = Int(max(0, min(xs[a], min(xs[b], xs[c])).rounded(.down)))
            let maxX: Int = Int(min(scale - 1, max(xs[a], max(xs[b], xs[c])).rounded(.up)))
            let minY: Int = Int(max(0, min(ys[a], min(ys[b], ys[c])).rounded(.down)))
            let maxY: Int = Int(min(scale - 1, max(ys[a], max(ys[b], ys[c])).rounded(.up)))
            guard minX <= maxX, minY <= maxY else { continue }
            for j in minY...maxY {
                let py: Double = Double(j) + 0.5
                for i in minX...maxX {
                    let px: Double = Double(i) + 0.5
                    let w0: Double = RippleClockworkLitStillTests.edge(xs[b], ys[b], xs[c], ys[c], px, py)
                    let w1: Double = RippleClockworkLitStillTests.edge(xs[c], ys[c], xs[a], ys[a], px, py)
                    let w2: Double = RippleClockworkLitStillTests.edge(xs[a], ys[a], xs[b], ys[b], px, py)
                    let inside: Bool = area > 0 ? (w0 >= 0 && w1 >= 0 && w2 >= 0) : (w0 <= 0 && w1 <= 0 && w2 <= 0)
                    if inside { mask[(size - 1 - j) * size + i] = true }
                }
            }
        }
        return mask
    }

    // MARK: - Level list (US2)

    @Test func levelListShowsEveryLevelAndRefusesLocked() throws {
        let progress: ClockProgress = ClockProgress.fresh
        let list: ClockLevelList = ClockLevelList(progress: progress)
        #expect(list.entries.count == 100, "the list holds 100 entries")
        var locked: Int = 0
        for entry in list.entries where entry.state == .locked { locked += 1 }
        #expect(locked == 99, "a fresh progress opens only rc-001: \(locked) locked")

        let log: ClockGuideLog = ClockGuideLog()
        let view: RippleClockworkLevelListView = RippleClockworkLevelListView(list: list, progress: progress)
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
        #expect(view.accessibilityIdentifier == "rc.levels", "list identifier: \(view.accessibilityIdentifier ?? "")")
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
        #expect(view.identifier(number: 23) == "rc.level.023", "identifier form: \(view.identifier(number: 23))")

        let first = list.entries[0]
        let second = list.entries[1]
        #expect(first.id == "rc-001" && second.id == "rc-002", "the entries are in level order")
        // A package test has no application, so `sendActions` reaches no target: check the wiring, then call the
        // handler the action invokes.
        for cell in cells {
            #expect(cell.actions(forTarget: view, forControlEvent: .touchUpInside)?.isEmpty == false,
                    "\(cell.accessibilityLabel ?? ""): tapping is wired to the list")
        }
        view.select(first.id)
        #expect(log.opened == ["rc-001"], "the open cell reports its id: \(log.opened)")
        #expect(log.refusalTexts.isEmpty, "the open cell is not refused")
        view.select(second.id)
        #expect(log.lockedPrevious == [1], "the locked cell reports locked(previous: 1): \(log.lockedPrevious)")
        #expect(log.otherRefusals == 0, "no other refusal kind")
        #expect(log.opened == ["rc-001"], "the locked cell opens nothing")
        let text: String = log.refusalTexts.first ?? ""
        #expect(text == "Locked: solve level 1 first.", "refusal text: \(text)")

        // Solving rc-001 unaided: the update shows the filled ring with the unaided mark, and rc-002 opens.
        let solved: ClockProgress = progress.recordSolve("rc-001", unaided: true)
        let solvedList: ClockLevelList = ClockLevelList(progress: solved)
        view.update(solvedList, progress: solved)
        view.layoutIfNeeded()
        let solvedLabel: String = solvedList.entries[0].accessibilityLabel
        #expect(view.cell(id: "rc-001")?.accessibilityLabel == solvedLabel, "updated label: \(solvedLabel)")
        #expect(view.cell(id: "rc-001")?.symbol == .filledRing(unaided: true), "rc-001 shows the unaided ring")
        view.select(second.id)
        #expect(log.opened == ["rc-001", "rc-002"], "rc-002 opens after rc-001 is solved: \(log.opened)")
        print("PROBE guide-view cells=\(cells.count) locked=\(locked) refusal=\"\(text)\" "
              + "first=\"\(first.accessibilityLabel)\" second=\"\(second.accessibilityLabel)\" "
              + "solved=\"\(solvedLabel)\"")
    }

    // MARK: - Guide panel (US1, US3)

    @Test func guideViewAnnouncesAndReplacesFeedback() {
        let log: ClockGuideLog = ClockGuideLog()
        let view: RippleClockworkGuideView = RippleClockworkGuideView()
        view.announcer = { (text: String) in log.announcements.append(text) }
        view.onHint = { log.hints += 1 }
        view.onAcknowledge = { log.acknowledgements += 1 }
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 240)
        view.layoutIfNeeded()
        #expect(view.accessibilityIdentifier == "rc.guide", "panel identifier: \(view.accessibilityIdentifier ?? "")")
        #expect(view.hintButton.accessibilityIdentifier == "rc.guide.hint", "hint button identifier")

        let instruction: String = ClockTutorial.text(stepID: "turn")
        let card: String? = ClockTutorial.ideaCard(levelID: "rc-022", progress: ClockProgress.fresh, enabled: true)
        let firstSentence: String = ClockHint.notFound.text
        let secondSentence: String = ClockHint.ready.text
        #expect(!instruction.isEmpty, "the tutorial has a turn step")
        #expect(card != nil, "rc-022 has an idea card")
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
        view.hintLevel = 0
        #expect(view.hintButton.accessibilityValue == "None", "hint value at level 0")
        // No application in a package test: check the wiring, then call what the actions invoke.
        #expect(view.hintButton.allTargets.contains(view), "the Hint button is wired to the guide")
        #expect(view.acknowledgeButton.allTargets.contains(view), "the Got it button is wired to the guide")
        view.requestHint()
        view.acknowledge()
        #expect(log.hints == 1, "the hint button calls onHint once")
        #expect(log.acknowledgements == 1, "the acknowledge button calls onAcknowledge once")
        print("PROBE guide-feedback announcements=\(log.announcements.count) hints=\(log.hints) "
              + "acknowledged=\(log.acknowledgements) shown=\"\(view.shownText ?? "")\"")
    }

    // MARK: - Part elements (US4 scenario 3)

    @Test func partElementsReadOrderAndShape() throws {
        let fixture: RippleClockworkInputTests.Fixture = try RippleClockworkInputTests.fixture(Self.largestID)
        let level: RippleClockworkLevel = fixture.level
        #expect(level.nodes.count == 3 && level.volumes.count == 2, "\(Self.largestID): 3 nodes and 2 capsules")
        let made: (view: RippleClockworkInputView, log: ClockOutputLog) = RippleClockworkInputTests.makeView(fixture)
        let view: RippleClockworkInputView = made.view

        var expected: [String] = []
        var shapes: Set<String> = []
        for n in level.nodes.indices {
            let label: String = RippleClockworkInteraction.nodeLabel(level: level, node: n)
            let order: Int = level.nodes[n].order
            let shape: String = ClockClueSet.node(order: order)?.name ?? ""
            #expect(!shape.isEmpty, "node \(n): order \(order) has a clue")
            #expect(label.hasPrefix("Node \(order + 1) of \(level.nodes.count), \(shape)"), "node label: \(label)")
            #expect(label.hasSuffix(", tick \(level.nodes[n].tick)"), "node label ends with the tick: \(label)")
            shapes.insert(shape)
            expected.append(label)
        }
        for v in level.volumes.indices {
            let label: String = RippleClockworkInteraction.capsuleLabel(level: level, volume: v)
            #expect(label == "Capsule \(v + 1), \(ClockClueSet.capsule.name)", "capsule label: \(label)")
            expected.append(label)
        }
        #expect(shapes.count == level.nodes.count, "every node names a different shape: \(shapes.sorted())")

        // Only the parts visible at the authored camera get an element (FR-R03G0207-007): project them the same way.
        let viewProjection: Mat4 = view.interaction.camera
            .viewProjection(aspect: RippleClockworkInputTests.viewport.x / RippleClockworkInputTests.viewport.y)
        let projected: [SceneElement] = RippleClockworkInputView.partControls(level: level)
            .elements(pickables: fixture.pickables, viewProjection: viewProjection,
                      viewport: RippleClockworkInputTests.viewport)
        var visibleLabels: Set<String> = []
        var visibleNodes: Int = 0
        var visibleCapsules: Int = 0
        for element in projected where !element.isHidden {
            visibleLabels.insert(element.label)
            if element.id < RippleClockworkInputView.capsulePickableBase {
                visibleNodes += 1
            } else {
                visibleCapsules += 1
            }
        }
        #expect(visibleNodes >= 1 && visibleCapsules >= 1,
                "nodes \(visibleNodes), capsules \(visibleCapsules) visible")
        var shown: [String] = []
        for label in expected where visibleLabels.contains(label) { shown.append(label) }
        expected = shown

        var labels: [String] = []
        for element in view.partElements {
            labels.append(element.accessibilityLabel ?? "")
            #expect(element.accessibilityTraits == .staticText, "\(element.accessibilityLabel ?? ""): static text")
            #expect(element.accessibilityCustomActions?.isEmpty ?? true, "part elements carry no actions")
        }
        #expect(labels == expected, "part elements in node order, then capsules: \(labels)")

        // The container reads the gear elements first, then the part elements in the same order.
        let all: [Any] = view.accessibilityElements ?? []
        var tail: [String] = []
        if all.count >= view.partElements.count {
            for i in (all.count - view.partElements.count)..<all.count {
                tail.append((all[i] as? UIAccessibilityElement)?.accessibilityLabel ?? "")
            }
        }
        #expect(tail == expected, "the part elements close the container's elements: \(tail)")
        print("PROBE guide-parts level=\(Self.largestID) elements=\(all.count) parts=\(labels.count) "
              + "labels=\"\(labels.joined(separator: " | "))\"")
    }

    // MARK: - Clue parity (SC-005, research D5)

    @Test func clueShadingMatchesTheTwin() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(Self.largestID, in: curriculum)
        let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        var grids: [String: Int] = [:]
        for part in snapshot.parts {
            guard let found = ClockClueSet.clue(kind: part.kind, index: part.index, level: entry.level) else {
                continue
            }
            let name: String = "\(part.kind.rawValue) \(part.index)"
            grids[part.kind.rawValue, default: 0] += 1
            let partClass: ClockPartClass = RippleClockworkShaders.partClass(part.kind)
            let role: SIMD3<Double> = part.role.linear
            let cell: Double = found.cell
            let span: Double = Self.cellsPerHalf * cell
            let offset: SIMD3<Double> = SIMD3<Double>(0.37 * cell, 0.61 * cell, 0.29 * cell)
            #expect(cell > 0 && cell.isFinite, "\(name): the clue cell is positive: \(cell)")
            let scene: RippleClockworkClueGridScene = RippleClockworkClueGridScene(
                look: look, partClass: partClass, role: role, clue: found.clue, cell: cell, span: span,
                offset: offset)
            let host: RenderHost = try RenderHost(scene: scene)
            host.view.frame = CGRect(x: 0, y: 0, width: Self.gridPoints, height: Self.gridPoints)
            host.view.layoutIfNeeded()
            let drawn: Bool = host.renderOneFrame(present: false)
            #expect(drawn, "\(name): grid drawn")
            #expect(scene.errorMessage == nil, "\(name): \(scene.errorMessage ?? "")")
            let pixels: [UInt8] = host.readPixels()
            let size: (width: Int, height: Int) = host.pixelSize
            RippleClockworkLitStillTests.finish(host, "clue-parity \(name)")
            let w: Int = size.width
            let h: Int = size.height
            let covered: Bool = w >= Self.gridPoints && h >= Self.gridPoints && pixels.count == w * h * 4
            #expect(covered, "\(name): \(w) × \(h) pixels, \(pixels.count) bytes")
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
                    let twin: SIMD3<Double> = ClockShading.shade(partClass, role: role, normal: normal,
                                                                 toViewer: toViewer, look: look,
                                                                 clue: found.clue, position: position, cell: cell)
                    let plain: SIMD3<Double> = ClockShading.shade(partClass, role: role, normal: normal,
                                                                  toViewer: toViewer, look: look)
                    if twin != plain { darkened += 1 }
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 {
                        let byte: Int = Int((min(max(twin[c], 0), 1) * 255).rounded())
                        worst = max(worst, abs(Int(pixels[i + c]) - byte))
                    }
                    compared += 1
                }
            }
            print("PROBE guide-clue-parity \(part.kind.rawValue) \(part.index) shape=\(found.clue.name) max=\(worst) "
                  + "compared=\(compared) skipped=\(skipped) darkened=\(darkened)")
            #expect(darkened > 0, "\(name): the clue darkens some pixel of the twin")
            #expect(skipped * 10 < compared, "\(name): \(skipped) edge pixels skipped of \(compared)")
            #expect(worst <= Self.toleranceBytes, "\(name): max error \(worst)/255")
        }
        let nodes: Int = grids[ClockPartKind.node.rawValue] ?? 0
        let volumes: Int = grids[ClockPartKind.volume.rawValue] ?? 0
        let gears: Int = grids[ClockPartKind.gear.rawValue] ?? 0
        #expect(nodes == 3 && volumes == 2 && gears == 3, "grids: \(nodes) nodes, \(volumes) capsules, \(gears) gears")
    }

    // MARK: - Clues off (research D5)

    @Test func cluesOffLeaveTheFrameUnchanged() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(Self.largestID, in: curriculum)
        let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let ripple: ClockRippleSheet = try RippleClockworkLitStillTests.sheet(entry, snapshot: snapshot, look: look)

        let plainDrawing: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: plainDrawing)
        let unlit: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let mask: [Int] = RippleClockworkLitStillTests.classify(unlit)

        let drawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple,
                                                                           look: look, reduceFlashing: false)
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
        RippleClockworkLitStillTests.finish(host, "clues-off")

        #expect(off == untouched, "setClues(on: false) leaves the frame bit-identical")
        #expect(offAgain == untouched, "switching clues off again restores the frame")
        #expect(on != untouched, "clues on change the frame")
        var changed: [Int] = [Int](repeating: 0, count: RippleClockworkLitStillTests.roles.count)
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
            if differs, code >= 0, code < changed.count { changed[code] += 1 }
        }
        let nodePixels: Int = changed[RippleClockworkLitStillTests.nodeCode]
        let gearPixels: Int = changed[RippleClockworkLitStillTests.gearCode]
        let volumePixels: Int = changed[RippleClockworkLitStillTests.volumeCode]
        let pathPixels: Int = changed[RippleClockworkLitStillTests.pathCode]
        print("PROBE guide-clues-off equal=\(off == untouched) restored=\(offAgain == untouched) "
              + "node=\(nodePixels) gear=\(gearPixels) capsule=\(volumePixels) path=\(pathPixels) brighter=\(brighter)")
        #expect(brighter == 0, "clues only darken: \(brighter) brighter channels")
        #expect(nodePixels > 0, "the node clues change node pixels")
        #expect(volumePixels > 0, "the capsule clues change capsule pixels")
        #expect(gearPixels > 0, "the dial-gear clues change ring pixels")
    }

    // MARK: - Close-ups (SC-008)

    @Test func closeUpCluesShowNodeAndCapsule() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(Self.largestID, in: curriculum)
        let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let level: RippleClockworkLevel = entry.level
        let kinds: [ClockPartKind] = [.node, .volume]
        var digests: Set<String> = []
        for kind in kinds {
            let isNode: Bool = kind == .node
            let radiusGrid: Int = isNode ? level.nodes[0].radius : level.volumes[0].radius
            let radius: Double = Double(radiusGrid) / RippleClockworkSceneCompiler.gridPerWorld
            let label: String = isNode ? "node-1" : "capsule-1"
            guard let part = Self.part(snapshot, kind: kind, index: 0) else {
                Issue.record("\(label): no part to frame")
                continue
            }
            let camera: OrbitCamera = Self.closeUpCamera(positions: part.mesh.positions, radius: radius)
            let drawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: nil,
                                                                               look: look, reduceFlashing: false)
            drawing.camera = camera
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setClues(level: level, on: true)
            let clued: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
            #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
            RippleClockworkLitStillTests.finish(host, "close-up \(label)")

            let covered: [Bool] = Self.coverage(part.mesh, camera: camera, size: Self.size)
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
            print("PROBE guide-closeup \(label) lit=\(lit) darkened=\(darkened) brighter=\(brighter)")
            #expect(brighter == 0, "\(label): clues only darken")
            #expect(lit > Self.minimumCloseUpPixels, "\(label): the close-up frames the part (\(lit) lit pixels)")
            #expect(darkened * 10 >= lit, "\(label): at least a tenth of the lit part shows the clue")
            let digest: String = try Self.publish(clued, name: "guide-\(Self.largestID)-closeup-\(label)",
                                                  folder: folder)
            digests.insert(digest)
        }
        #expect(digests.count == kinds.count, "the two close-ups differ")
    }

    // MARK: - Stills (SC-005, SC-008)

    @Test func guideStills() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        var digests: Set<String> = []

        for id in Self.clueStillIDs {
            let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(id, in: curriculum)
            let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry)
            let ripple: ClockRippleSheet = try RippleClockworkLitStillTests.sheet(entry, snapshot: snapshot,
                                                                                  look: look)
            let scene: EffectScene = try RippleClockworkPresentation.scene(snapshot: snapshot, sheet: ripple, tier: 0,
                                                                           reduceFlashing: false)
            guard let drawing = RippleClockworkPresentation.litDrawing(of: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                continue
            }
            drawing.setClues(level: entry.level, on: true)
            let host: RenderHost = try RenderHost(scene: scene)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            RippleClockworkLitStillTests.finish(host, "clue still \(id)")
            let digest: String = try Self.publish(image, name: "guide-\(id)-clues", folder: folder)
            digests.insert(digest)
        }
        #expect(digests.count == Self.clueStillIDs.count, "the three clue stills differ")

        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(Self.celebrationID, in: curriculum)
        let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry)
        let ripple: ClockRippleSheet = try RippleClockworkLitStillTests.sheet(entry, snapshot: snapshot, look: look)
        let scene: EffectScene = try RippleClockworkPresentation.scene(snapshot: snapshot, sheet: ripple, tier: 0,
                                                                       reduceFlashing: true)
        guard let drawing = RippleClockworkPresentation.litDrawing(of: scene) else {
            Issue.record("\(Self.celebrationID): the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        let rest: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        var factor: Double = 1
        var peak: Double = 1
        var end: StillImage = rest
        for frame in 0...Self.celebrationFrames {
            let t: Double = Double(frame) / Double(Self.celebrationFrames)
            factor = GuideCelebration.glowFactor(t: t, reduced: true)
            peak = max(peak, factor)
            drawing.setCelebration(factor: factor)
            end = try host.renderOffscreen(width: Self.size, height: Self.size, time: 1 + t)
        }
        #expect(abs(factor - Self.celebrationEnd) < 1e-12, "the reduced curve ends at 1.25: \(factor)")
        #expect(peak <= Self.celebrationEnd + 1e-12, "the reduced curve never exceeds 1.25: \(peak)")
        #expect(drawing.fallbackReason == nil, "celebration: \(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "celebration: \(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "celebration: \(String(describing: host.lastError))")
        RippleClockworkLitStillTests.finish(host, "celebration still")
        #expect(end != rest, "the celebration end frame differs from the resting frame")
        _ = try Self.publish(end, name: "guide-\(Self.celebrationID)-celebration", folder: folder)
    }
}
#endif
