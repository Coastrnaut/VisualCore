// HarmonicHelixInputTests — feature R03-G01-06 T-R03G0106-019 (agent D) (FR-R03G0106-005, 006, 007, 011, 012;
// SC-R03G0106-004, 007, 008; US4; research D7, D8; contracts/interaction.md). The iOS bridge of the pure controller:
//   - inputViewMatchesThePureController (FR-006, FR-007, FR-011; SC-004): `HarmonicHelixInputView` over hh-001 at
//     its start state (390 × 844 points, tick 1):
//       - 11 key commands with the data-model table's inputs and modifier flags; every `HelixKeyCommand` sent
//         through the view gives the outputs of the pure `HarmonicHelixInteraction.handle(_:state:tick:)`;
//       - one accessibility element per dial, each frame equal (≤ 0.5 pt) to the shared projection of the spiral
//         bounds (`controls(state:).elements(pickables:viewProjection:viewport:)`), non-empty; "Reset view" only
//         after a camera drag on empty space; a spiral outside the view (the projection shifted by 10 NDC widths)
//         gives a hidden element;
//       - incrementing twice and activating dial 0's element, and a synthetic dial drag from a spiral-0 point of
//         two step travels, each give the same actions, selection, pending turn and orbit as the pure controller.
//     Prints `PROBE input-view keys=<n> elements=<n>`.
//   - highlightMatchesTheTwinOnEveryCell (research D7): a 64 × 64 spiral grid with `u_highlight` = 1.3 at the tier-0
//     look is within 2/255 of `HelixShading.shade(…, highlight: 1.3)` (the grid of HarmonicHelixLookParityTests).
//   - selectionAndPreviewStills (FR-012; SC-007, SC-008): hh-001, hh-061 and hh-081 at their witness setting, tick 0,
//     tier 0, 256 × 256 px, with the glow. Spiral-0 pixels come from the unlit mask of HarmonicHelixLitStillTests
//     (code 0). With spiral 0 highlighted at 1.3 their mean linear luminance rises by ≥ 0.05 and their mean hue
//     stays within 15° of the role hue; the preview still draws the snapshot with dial 0 at step + 2 (mod steps)
//     from a `HelixSceneCache`. Each still prints `PROBE input-still <id>-<kind> sha256=<hex>` and, when
//     `VC_WRITE_STILLS` names a folder, is written there as <id>-select.png or <id>-preview.png.
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops.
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
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

/// Collects every output the input view hands to its handler (test only).
@MainActor final class HelixOutputLog {
    var outputs: [HelixInteractionOutput] = []

    func record(_ output: HelixInteractionOutput) {
        outputs.append(output)
    }
}

/// A full-screen pass of the parity fragment with the look uniforms, `u_resolution` and `u_highlight` (test only).
@MainActor final class HarmonicHelixHighlightParityScene: RenderScene {
    let fragment: String
    let look: HelixLook
    let highlight: Float
    private(set) var errorMessage: String?
    private var program: ShaderProgram?
    private var size: SIMD2<Float> = SIMD2<Float>(1, 1)

    init(fragment: String, look: HelixLook, highlight: Float) {
        self.fragment = fragment
        self.look = look
        self.highlight = highlight
    }

    func setup(_ context: RenderContext) throws {
        size = SIMD2<Float>(Float(max(1, context.pixelWidth)), Float(max(1, context.pixelHeight)))
        do {
            program = try context.resources.program(vertex: FullScreenShaderScene.vertexSource, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "fullscreen.vert",
                                                    fragmentName: "hh-parity-highlight.frag")
            errorMessage = nil
        } catch let ShaderError.compile(diagnostics) {
            errorMessage = diagnostics.first.map { "\($0.file):\($0.line): \($0.message)" } ?? "highlight: compile"
        } catch {
            errorMessage = "highlight: \(error)"
        }
    }

    func resize(_ context: RenderContext) {
        size = SIMD2<Float>(Float(max(1, context.pixelWidth)), Float(max(1, context.pixelHeight)))
    }

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let program else {
            vcglClearColor(0, 0, 0, 1)
            vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
            return
        }
        program.use()
        program.set("u_resolution", size)
        program.set(HarmonicHelixInputTests.highlightUniform, highlight)
        HarmonicHelixShaders.setLookUniforms(program, look: look)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct HarmonicHelixInputTests {
    /// The highlight uniform of research D7.
    static let highlightUniform: String = "u_highlight"
    /// The phone viewport of the input view, points.
    static let viewport: Vec2 = Vec2(390, 844)
    /// The caller tick of every event.
    static let tick: Int = 1
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as selection and preview stills.
    static let stillIDs: [String] = ["hh-001", "hh-061", "hh-081"]
    /// The least luminance rise of the highlighted spiral (SC-007).
    static let luminanceRise: Double = 0.05
    /// The largest hue change of the highlighted spiral, degrees (SC-007).
    static let hueTolerance: Double = 15
    /// The largest frame difference between the view's elements and the pure model, points.
    static let frameTolerance: Double = 0.5
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2

    /// The level, start state, snapshot and pickables of one input-view case.
    struct Fixture {
        let level: HarmonicHelixLevel
        let state: HarmonicHelixState
        let snapshot: HelixSceneSnapshot
        let pickables: [Pickable]
    }

    // MARK: - Helpers

    /// hh-001 at its start state, compiled at tick 0 and tier 0, with its pickables.
    static func fixture() throws -> Fixture {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry("hh-001", in: curriculum)
        let play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: play.state.steps,
                                                                                spinTick: 0, tier: 0)
        let pickables: [Pickable] = HarmonicHelixPicking.pickables(level: entry.level, snapshot: snapshot)
        return Fixture(level: entry.level, state: play.state, snapshot: snapshot, pickables: pickables)
    }

    /// A fresh input view over `fixture` at the phone viewport, and the log of its handler outputs.
    static func makeView(_ fixture: Fixture) -> (view: HarmonicHelixInputView, log: HelixOutputLog) {
        let log: HelixOutputLog = HelixOutputLog()
        let interaction: HarmonicHelixInteraction = HarmonicHelixInteraction(level: fixture.level,
                                                                             snapshot: fixture.snapshot)
        let handler: @MainActor (HelixInteractionOutput) -> Void = { (output: HelixInteractionOutput) in
            log.record(output)
        }
        let view: HarmonicHelixInputView = HarmonicHelixInputView(interaction: interaction, handler: handler)
        view.frame = CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y)
        view.layoutIfNeeded()
        view.update(snapshot: fixture.snapshot, state: fixture.state, tick: tick)
        return (view, log)
    }

    /// A fresh pure controller over `fixture`.
    static func makePure(_ fixture: Fixture) -> HarmonicHelixInteraction {
        HarmonicHelixInteraction(level: fixture.level, snapshot: fixture.snapshot)
    }

    /// `p` projected through `camera` to view points (top-left origin, the `ScreenProjection` convention).
    static func screen(_ p: Vec3, camera: OrbitCamera) -> Vec2 {
        let ndc: Vec3 = camera.project(p, aspect: viewport.x / viewport.y)
        return Vec2((ndc.x + 1) / 2 * viewport.x, (1 - ndc.y) / 2 * viewport.y)
    }

    /// The world points of pickable `id` (tube samples or mesh vertices), at most `limit`, evenly strided.
    static func points(of id: Int, in pickables: [Pickable], limit: Int) -> [Vec3] {
        var all: [Vec3] = []
        for pickable in pickables where pickable.id == id {
            switch pickable.shape {
            case .tube(let samples, _): all = samples.positions
            case .ribbon(let samples, _): all = samples.positions
            case .mesh(let mesh): all = mesh.positions
            default: all = []
            }
            break
        }
        guard all.count > limit else { return all }
        var out: [Vec3] = []
        let stride: Int = all.count / limit
        var i: Int = all.count / (2 * limit)
        while i < all.count && out.count < limit {
            out.append(all[i])
            i += stride
        }
        return out
    }

    /// A view point that picks spiral 0 at the authored camera, its picked world point and its drag direction.
    static func spiralTouch(_ fixture: Fixture, camera: OrbitCamera) -> (touch: Vec2, direction: Vec2)? {
        let radius: Double = HelixInputSettings.standard.touchRadius
        for world in points(of: 0, in: fixture.pickables, limit: 64) {
            let touch: Vec2 = screen(world, camera: camera)
            guard touch.x > 30, touch.x < viewport.x - 30, touch.y > 30, touch.y < viewport.y - 30 else { continue }
            let pick: (target: HelixPickTarget, point: Vec3?) = HarmonicHelixPicking.target(
                at: touch, viewport: viewport, camera: camera, pickables: fixture.pickables, touchRadius: radius)
            guard pick.target == .spiral(0), let point = pick.point else { continue }
            let direction: Vec2 = HarmonicHelixPicking.dragDirection(at: point, viewport: viewport, camera: camera)
            return (touch, direction)
        }
        return nil
    }

    /// A view point near a corner that picks nothing at the authored camera.
    static func emptyTouch(_ fixture: Fixture, camera: OrbitCamera) -> Vec2? {
        let candidates: [Vec2] = [Vec2(20, 20), Vec2(370, 20), Vec2(20, 824), Vec2(370, 824), Vec2(195, 30),
                                  Vec2(195, 814)]
        let radius: Double = HelixInputSettings.standard.touchRadius
        for touch in candidates {
            let pick: (target: HelixPickTarget, point: Vec3?) = HarmonicHelixPicking.target(
                at: touch, viewport: viewport, camera: camera, pickables: fixture.pickables, touchRadius: radius)
            if pick.target == .empty { return touch }
        }
        return nil
    }

    /// A one-pointer drag: down at `start`, `moves` moves of `step` each 1/60 s apart, then up.
    static func drag(from start: Vec2, step: Vec2, moves: Int) -> [PointerEvent] {
        var events: [PointerEvent] = [PointerEvent(id: 1, phase: .began, location: start, timestamp: 1)]
        var p: Vec2 = start
        for i in 1...moves {
            p = Vec2(p.x + step.x, p.y + step.y)
            events.append(PointerEvent(id: 1, phase: .moved, location: p, timestamp: 1 + Double(i) / 60))
        }
        events.append(PointerEvent(id: 1, phase: .ended, location: p, timestamp: 1 + Double(moves + 1) / 60))
        return events
    }

    /// Every action of `outputs`, in order.
    static func actions(_ outputs: [HelixInteractionOutput]) -> [HarmonicHelixAction] {
        var out: [HarmonicHelixAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// Checks that the view and the pure controller agree on actions, selection, pending turn and orbit.
    static func expectParity(_ label: String, view: HarmonicHelixInputView, log: HelixOutputLog,
                             pure: HarmonicHelixInteraction, pureOutputs: [HelixInteractionOutput]) {
        #expect(actions(log.outputs) == actions(pureOutputs), "\(label): actions")
        #expect(view.interaction.selection == pure.selection, "\(label): selection")
        #expect(view.interaction.pending == pure.pending, "\(label): pending turn")
        #expect(view.interaction.orbit == pure.orbit, "\(label): orbit")
    }

    /// The view's accessibility elements, and the names of its elements and container actions.
    static func accessibility(_ view: HarmonicHelixInputView) -> (elements: [UIAccessibilityElement],
                                                                   names: [String]) {
        var elements: [UIAccessibilityElement] = []
        var names: [String] = []
        for item in view.accessibilityElements ?? [] {
            guard let element = item as? UIAccessibilityElement else { continue }
            let label: String = element.accessibilityLabel ?? ""
            names.append(label)
            // R03-G01-07: the read-only ring elements (static text) are not dial controls.
            let isRing: Bool = element.accessibilityTraits.contains(.staticText)
            if label != SceneAccessibilityName.resetView, !isRing { elements.append(element) }
        }
        for action in view.accessibilityCustomActions ?? [] { names.append(action.name) }
        return (elements, names)
    }

    /// `"<input>#<modifier raw value>"` of a key command.
    static func keyName(_ input: String, _ flags: UIKeyModifierFlags) -> String {
        "\(input.debugDescription)#\(flags.rawValue)"
    }

    /// The data-model key table: 11 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []),
            ("\r", []), (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand), ("r", .command),
            (" ", []), ("0", []),
        ]
        var out: Set<String> = []
        for (input, flags) in table { out.insert(keyName(input, flags)) }
        return out
    }

    /// The PNG of `image`, its probe line and, when `folder` is set, the file <name>.png there.
    static func publish(_ image: StillImage, name: String, folder: String?) throws {
        let png: Data = try StillImageEncoder.pngData(image)
        print("PROBE input-still \(name) sha256=\(StableHash.sha256Hex([UInt8](png)))")
        guard let folder, !folder.isEmpty else { return }
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent("\(name).png"))
    }

    /// The mean linear luminance and mean sRGB-encoded colour of the pixels of `image` where `mask` is `code`.
    static func spiralStatistics(_ image: StillImage, mask: [Int],
                                 code: Int) -> (luminance: Double, colour: SIMD3<Double>, count: Int) {
        var luminance: Double = 0
        var colour: SIMD3<Double> = .zero
        var count: Int = 0
        for p in 0..<mask.count where mask[p] == code {
            let o: Int = p * 4
            luminance += HarmonicHelixLitStillTests.luminance(image.rgba, o)
            colour += SIMD3<Double>(Double(image.rgba[o]), Double(image.rgba[o + 1]), Double(image.rgba[o + 2])) / 255
            count += 1
        }
        guard count > 0 else { return (0, .zero, 0) }
        return (luminance / Double(count), colour / Double(count), count)
    }

    // MARK: - Input view (FR-006, FR-007, FR-011; SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let fixture: Fixture = try Self.fixture()
        let dials: Int = fixture.level.dials.count

        // Key commands: the table, and every command through the view equals the pure controller.
        let keyed: (view: HarmonicHelixInputView, log: HelixOutputLog) = Self.makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        var keys: Set<String> = []
        for command in commands { keys.insert(Self.keyName(command.input ?? "", command.modifierFlags)) }
        #expect(commands.count == HelixKeyCommand.allCases.count, "key commands: \(commands.count)")
        #expect(commands.count == 11, "the key table has 11 entries")
        #expect(keys == Self.expectedKeys(), "key table: \(keys.sorted())")
        let sequence: [HelixKeyCommand] = [.nextDial, .pendingUp, .pendingUp, .apply, .clearPending, .undo, .redo,
                                           .restart, .check, .previousDial, .pendingDown, .resetView]
        var pureKeys: HarmonicHelixInteraction = Self.makePure(fixture)
        var pureKeyOutputs: [HelixInteractionOutput] = []
        for command in sequence {
            keyed.view.perform(command)
            pureKeyOutputs.append(pureKeys.handle(command, state: fixture.state, tick: Self.tick))
        }
        #expect(keyed.log.outputs == pureKeyOutputs, "keyboard outputs equal the pure controller's")
        Self.expectParity("keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per dial, frames from the shared projection, no "Reset view" yet.
        let fresh: (view: HarmonicHelixInputView, log: HelixOutputLog) = Self.makeView(fixture)
        let camera: OrbitCamera = fresh.view.interaction.camera
        let viewProjection: Mat4 = camera.viewProjection(aspect: Self.viewport.x / Self.viewport.y)
        let model: [SceneElement] = fresh.view.interaction.controls(state: fixture.state)
            .elements(pickables: HarmonicHelixPicking.dialPickables(level: fixture.level, pickables: fixture.pickables),
                      viewProjection: viewProjection, viewport: Self.viewport)
        var visible: [SceneElement] = []
        for element in model where !element.isHidden { visible.append(element) }
        #expect(model.count == dials, "one control per dial: \(model.count) for \(dials)")
        #expect(visible.count == dials, "every dial is visible at the authored view")
        let before: (elements: [UIAccessibilityElement], names: [String]) = Self.accessibility(fresh.view)
        #expect(before.elements.count == visible.count, "elements \(before.elements.count) for \(visible.count)")
        #expect(!before.names.contains(SceneAccessibilityName.resetView), "no Reset view before the camera moves")
        let pairs: Int = min(before.elements.count, visible.count)
        for i in 0..<pairs {
            let frame: CGRect = before.elements[i].accessibilityFrameInContainerSpace
            let want: SceneFrame = visible[i].frame
            #expect(frame.width > 0 && frame.height > 0, "element \(i): empty frame \(frame)")
            let dx: Double = abs(Double(frame.minX) - want.x)
            let dy: Double = abs(Double(frame.minY) - want.y)
            let dw: Double = abs(Double(frame.width) - want.width)
            let dh: Double = abs(Double(frame.height) - want.height)
            let delta: Double = max(max(dx, dy), max(dw, dh))
            #expect(delta <= Self.frameTolerance, "element \(i): frame \(frame) vs \(want)")
            #expect(!(before.elements[i].accessibilityLabel ?? "").isEmpty, "element \(i): label")
            #expect((before.elements[i].accessibilityValue ?? "").contains("step"), "element \(i): value")
        }

        // A spiral outside the view gives a hidden element (the projection shifted 10 NDC widths to the right).
        let shifted: Mat4 = Mat4.translation(Vec3(10, 0, 0)) * viewProjection
        let outside: [SceneElement] = fresh.view.interaction.controls(state: fixture.state)
            .elements(pickables: HarmonicHelixPicking.dialPickables(level: fixture.level, pickables: fixture.pickables),
                      viewProjection: shifted, viewport: Self.viewport)
        var hidden: Int = 0
        for element in outside where element.isHidden { hidden += 1 }
        #expect(hidden == dials, "every spiral outside the view is hidden: \(hidden) of \(dials)")

        // Accessibility activation equals the pure controller: increment twice, then activate dial 0.
        var dialElement: UIAccessibilityElement? = before.elements.first
        for element in before.elements where element.accessibilityIdentifier == "scene-object-0" {
            dialElement = element
        }
        #expect(dialElement != nil, "dial 0 has an element")
        if let dialElement {
            dialElement.accessibilityIncrement()
            dialElement.accessibilityIncrement()
            _ = dialElement.accessibilityActivate()
        }
        var pureA11y: HarmonicHelixInteraction = Self.makePure(fixture)
        var pureA11yOutputs: [HelixInteractionOutput] = [pureA11y.select(dial: 0, state: fixture.state)]
        pureA11yOutputs.append(pureA11y.handle(.pendingUp, state: fixture.state, tick: Self.tick))
        pureA11yOutputs.append(pureA11y.handle(.pendingUp, state: fixture.state, tick: Self.tick))
        pureA11yOutputs.append(pureA11y.handle(.apply, state: fixture.state, tick: Self.tick))
        #expect(Self.actions(pureA11yOutputs).count == 1, "the accessibility turn is one action")
        Self.expectParity("accessibility", view: fresh.view, log: fresh.log, pure: pureA11y,
                          pureOutputs: pureA11yOutputs)

        // Synthetic pointer drag from spiral 0 over two step travels equals the pure controller.
        let dragged: (view: HarmonicHelixInputView, log: HelixOutputLog) = Self.makeView(fixture)
        let touch: (touch: Vec2, direction: Vec2)? = Self.spiralTouch(fixture, camera: camera)
        #expect(touch != nil, "a view point picks spiral 0")
        if let touch {
            let travel: Double = HelixInputSettings.standard.stepTravel * 2 / 4
            let step: Vec2 = Vec2(touch.direction.x * travel, touch.direction.y * travel)
            var pure: HarmonicHelixInteraction = Self.makePure(fixture)
            var pureOutputs: [HelixInteractionOutput] = []
            for event in Self.drag(from: touch.touch, step: step, moves: 4) {
                dragged.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: Self.viewport, snapshot: fixture.snapshot,
                                               state: fixture.state, tick: Self.tick))
            }
            #expect(Self.actions(pureOutputs).count == 1, "a dial drag gives one action")
            Self.expectParity("pointer", view: dragged.view, log: dragged.log, pure: pure, pureOutputs: pureOutputs)
        }

        // A camera drag on empty space moves the orbit and offers "Reset view"; the play state is never touched.
        let empty: Vec2? = Self.emptyTouch(fixture, camera: camera)
        #expect(empty != nil, "a corner of the view picks nothing")
        var afterNames: [String] = []
        if let empty {
            let dx: Double = empty.x < Self.viewport.x / 2 ? 20 : -20
            var pure: HarmonicHelixInteraction = Self.makePure(fixture)
            var pureOutputs: [HelixInteractionOutput] = []
            for event in Self.drag(from: empty, step: Vec2(dx, 0), moves: 4) {
                fresh.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: Self.viewport, snapshot: fixture.snapshot,
                                               state: fixture.state, tick: Self.tick))
            }
            #expect(fresh.view.interaction.orbit.isMoved, "the camera drag moved the orbit")
            #expect(Self.actions(pureOutputs).isEmpty, "a camera drag gives no action")
            #expect(fresh.view.interaction.orbit == pure.orbit, "camera drag: orbit")
            afterNames = Self.accessibility(fresh.view).names
            #expect(afterNames.contains(SceneAccessibilityName.resetView), "Reset view after a camera drag")
        }
        let shown: Int = Self.accessibility(fresh.view).elements.count
        print("PROBE input-view keys=\(commands.count) elements=\(before.elements.count) dials=\(dials) "
              + "hidden=\(hidden) after-drag=\(shown) reset=\(afterNames.contains(SceneAccessibilityName.resetView))")
    }

    // MARK: - Highlight parity (research D7)

    // MARK: - Tap timing and fallback (T-R03G0106-027, T-R03G0106-029)

    /// R03-G01-07 FR-009, US4 scenario 3: every visible ring is read as "ring k of spiral n, shape", after the dials,
    /// as static text framed inside the view; the labels come from `ringLabel(level:ring:)`.
    @Test func ringsAreReadWithOrderAndShape() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        var checked: Int = 0
        for id in ["hh-001", "hh-041", "hh-061"] {
            let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(id, in: curriculum)
            let play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
            let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(
                entry.level, steps: play.state.steps, spinTick: 0, tier: 0)
            let pickables: [Pickable] = HarmonicHelixPicking.pickables(level: entry.level, snapshot: snapshot)
            let fixture: Fixture = Fixture(level: entry.level, state: play.state, snapshot: snapshot,
                                           pickables: pickables)
            let view: HarmonicHelixInputView = Self.makeView(fixture).view
            // The visible rings of the pure model at the view's camera and size (a ring wholly off-screen has none).
            let viewProjection: Mat4 = view.interaction.camera.viewProjection(aspect: Self.viewport.x / Self.viewport.y)
            let model: [SceneElement] = HarmonicHelixInteraction.ringControls(level: entry.level)
                .elements(pickables: pickables, viewProjection: viewProjection, viewport: Self.viewport)
            #expect(model.count == entry.level.rings.count, "\(id): one ring control per ring")
            let expected: [String] = model.filter { !$0.isHidden }.map(\.label)
            let rings: [UIAccessibilityElement] = view.ringElements
            let labels: [String] = rings.map { $0.accessibilityLabel ?? "" }
            #expect(labels == expected, "\(id): ring labels \(labels) vs \(expected)")
            let all: [Any] = view.accessibilityElements ?? []
            #expect(all.count == view.objectElements.count + rings.count, "\(id): dials then rings")
            let bounds: CGRect = view.bounds.insetBy(dx: -1, dy: -1)
            for ring in rings {
                let frame: CGRect = ring.accessibilityFrameInContainerSpace
                #expect(ring.accessibilityTraits == .staticText, "\(id): a ring is read-only")
                #expect(frame.width > 0 && frame.height > 0 && bounds.contains(frame), "\(id): \(frame)")
            }
            let category: UIContentSizeCategory = view.traitCollection.preferredContentSizeCategory
            let minimum: Double = HarmonicHelixInputView.minimumTarget(for: category)
            for ring in rings {
                let frame: CGRect = ring.accessibilityFrameInContainerSpace
                #expect(Double(frame.width) >= minimum - 1e-6 && Double(frame.height) >= minimum - 1e-6,
                        "\(id): a ring frame is at least the minimum target: \(frame)")
            }
            for element in model {
                let r: Int = element.id - HarmonicHelixPicking.ringBase
                let ring: HelixRing = entry.level.rings[r]
                let clue: String = HelixClueSet.clue(spiral: ring.spiral)?.name ?? "?"
                let want: String = "ring \(ring.order + 1) of spiral \(ring.spiral + 1), \(clue)"
                #expect(element.label == want, "\(id) ring \(r): \(element.label)")
            }
            checked += rings.count
            print("PROBE input-rings \(id) rings=\(rings.count) first=\"\(labels.first ?? "")\"")
        }
        #expect(checked >= 6, "rings were checked: \(checked)")
    }

    @Test func tapResolvesThroughTheViewsTime() throws {
        let fixture: Fixture = try Self.fixture()
        let camera: OrbitCamera = HelixSceneFraming.camera(fixture.snapshot)
        let made: (view: HarmonicHelixInputView, log: HelixOutputLog) = Self.makeView(fixture)
        let view: HarmonicHelixInputView = made.view
        guard let spiral = Self.spiralTouch(fixture, camera: camera),
              let empty = Self.emptyTouch(fixture, camera: camera) else {
            Issue.record("no spiral or empty touch point on hh-001")
            return
        }
        view.send(PointerEvent(id: 1, phase: .began, location: spiral.touch, timestamp: 10.0))
        view.send(PointerEvent(id: 1, phase: .ended, location: spiral.touch, timestamp: 10.05))
        #expect(view.interaction.selection == 0, "a tap on spiral 0 selects dial 0 at release")
        view.time(now: 10.2)
        view.time(now: 10.5)
        #expect(view.interaction.selection == 0, "the double-tap window expiring through time(now:) keeps it")
        view.send(PointerEvent(id: 1, phase: .began, location: empty, timestamp: 11.0))
        view.send(PointerEvent(id: 1, phase: .ended, location: empty, timestamp: 11.05))
        view.time(now: 11.5)
        #expect(view.interaction.selection == nil, "a tap on empty space clears the selection")
        view.send(PointerEvent(id: 1, phase: .began, location: spiral.touch, timestamp: 12.0))
        view.send(PointerEvent(id: 1, phase: .moved, location: spiral.touch + spiral.direction * 30, timestamp: 12.02))
        view.send(PointerEvent(id: 1, phase: .moved, location: spiral.touch + spiral.direction * 48, timestamp: 12.04))
        #expect(view.interaction.pending != nil, "a dial drag holds a pending turn")
        let sent: Int = Self.actions(made.log.outputs).count
        view.cancelGesture()
        #expect(view.interaction.pending == nil, "cancelGesture clears the pending turn")
        #expect(Self.actions(made.log.outputs).count == sent, "cancelGesture sends no action")
        print("PROBE input-tap-timing selected-at-release=true window-expired=true cleared=true cancel=true")
    }

    @Test func highlightOnTheFallbackChangesNothing() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry("hh-001", in: curriculum)
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target,
                                                                                spinTick: 0, tier: 0)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                       camera: HelixSceneFraming.camera(snapshot))
        drawing.failProgramForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.fallbackReason != nil, "the forced program failure falls back to the unlit drawing")
        drawing.setHighlight(spiral: 0, factor: HelixInputSettings.standard.highlightRim)
        let highlighted: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(highlighted == plain, "no highlight is drawn on the fallback")
        print("PROBE input-fallback-highlight equal=\(highlighted == plain)")
        HarmonicHelixLitStillTests.finish(host, "fallback-highlight")
    }

    @Test func highlightMatchesTheTwinOnEveryCell() throws {
        let grid: Int = HarmonicHelixLookParityTests.grid
        let factor: Double = HelixInputSettings.standard.highlightRim
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let role: SIMD3<Double> = HelixColorRole.spiral(0).linear
        let shading: String = HarmonicHelixShaders.shadingFunction
        #expect(shading.contains("hh_shadeHighlighted"), "the shading function takes the highlight factor")
        #expect(HarmonicHelixShaders.fragment(partClass: .spiral).contains(Self.highlightUniform),
                "the spiral program reads \(Self.highlightUniform)")
        let halfPi: Double = Double.pi / 2
        let main: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            vec3 o = hh_shadeHighlighted(\(HelixPartClass.spiral.rawValue), vec3(\(role.x), \(role.y), \(role.z)),
                                         n, v, \(factor));
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        let fragment: String = HarmonicHelixShaders.header + "\n" + shading + "\n" + main
        let scene: HarmonicHelixHighlightParityScene = HarmonicHelixHighlightParityScene(
            fragment: fragment, look: look, highlight: Float(factor))
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: grid, height: grid)
        host.view.layoutIfNeeded()
        let drawn: Bool = host.renderOneFrame(present: false)
        #expect(drawn, "highlight grid drawn")
        #expect(scene.errorMessage == nil, "\(scene.errorMessage ?? "")")
        let pixels: [UInt8] = host.readPixels()
        let size: (width: Int, height: Int) = host.pixelSize
        HarmonicHelixLitStillTests.finish(host, "highlight-parity")
        let w: Int = size.width
        let h: Int = size.height
        let covered: Bool = w * h >= grid * grid && pixels.count == w * h * 4
        #expect(covered, "\(w) × \(h) pixels, \(pixels.count) bytes")
        guard covered else { return }

        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        var raised: Int = 0
        for cy in 0..<grid {
            let v: SIMD3<Double> = HarmonicHelixLookParityTests.toViewer(cy)
            for cx in 0..<grid {
                let n: SIMD3<Double> = HarmonicHelixLookParityTests.normal(cx)
                let lit: SIMD3<Double> = HelixShading.shade(.spiral, role: role, normal: n, toViewer: v, look: look,
                                                            highlight: factor)
                let plain: SIMD3<Double> = HelixShading.shade(.spiral, role: role, normal: n, toViewer: v, look: look)
                if lit != plain { raised += 1 }
                var bytes: SIMD3<Int> = .zero
                for c in 0..<3 { bytes[c] = Int((min(max(lit[c], 0), 1) * 255).rounded()) }
                table[cy * grid + cx] = bytes
            }
        }
        var worst: Int = 0
        var cellsSeen: Set<Int> = []
        for y in 0..<h {
            let cy: Int = Int(((Double(y) + 0.5) * Double(grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let cx: Int = Int(((Double(x) + 0.5) * Double(grid) / Double(w)).rounded(.down))
                let cell: Int = cy * grid + cx
                cellsSeen.insert(cell)
                let i: Int = (y * w + x) * 4
                for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - table[cell][c])) }
            }
        }
        print("PROBE input-highlight-parity factor=\(factor) max=\(worst) raised=\(raised)")
        #expect(raised > 0, "the highlight changes the twin on some cell")
        #expect(cellsSeen.count == grid * grid, "every cell is compared")
        #expect(worst <= Self.toleranceBytes, "max error \(worst)/255")
    }

    // MARK: - Selection and preview stills (FR-012; SC-007, SC-008)

    @Test func selectionAndPreviewStills() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let factor: Double = HelixInputSettings.standard.highlightRim
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        for id in Self.stillIDs {
            let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(id, in: curriculum)
            var cache: HelixSceneCache = HelixSceneCache(level: entry.level)
            let snapshot: HelixSceneSnapshot = try cache.snapshot(steps: entry.target, spinTick: 0, tier: 0)
            var previewSteps: [Int] = entry.target
            previewSteps[0] = (previewSteps[0] + 2) % entry.level.dials[0].steps
            let preview: HelixSceneSnapshot = try cache.snapshot(steps: previewSteps, spinTick: 0, tier: 0)
            let camera: OrbitCamera = HelixSceneFraming.camera(snapshot)

            // The spiral-0 mask from the unlit drawing (code 0 of the lit still tests' classification).
            let plainDrawing: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
            let host: RenderHost = try RenderHost(scene: plainDrawing)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            let mask: [Int] = HarmonicHelixLitStillTests.classify(plain)

            let scene: EffectScene = HarmonicHelixPresentation.scene(snapshot: snapshot, look: look, camera: camera,
                                                                     reduceFlashing: false)
            guard let drawing = HarmonicHelixPresentation.litDrawing(of: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                HarmonicHelixLitStillTests.finish(host, id)
                continue
            }
            host.replaceScene(scene)
            let unselected: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setHighlight(spiral: 0, factor: factor)
            let selected: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.update(snapshot: preview)
            let previewed: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            HarmonicHelixLitStillTests.finish(host, id)

            let off: (luminance: Double, colour: SIMD3<Double>, count: Int) =
                Self.spiralStatistics(unselected, mask: mask, code: 0)
            let on: (luminance: Double, colour: SIMD3<Double>, count: Int) =
                Self.spiralStatistics(selected, mask: mask, code: 0)
            #expect(on.count > 0, "\(id): spiral 0 has no visible pixel")
            let rise: Double = on.luminance - off.luminance
            let measured: Double? = HarmonicHelixLitStillTests.hue(on.colour)
            let wanted: Double? = HarmonicHelixLitStillTests.roleHue(0)
            let before: Double? = HarmonicHelixLitStillTests.hue(off.colour)
            var distance: Double = 360
            if let measured, let wanted { distance = HarmonicHelixLitStillTests.hueDistance(measured, wanted) }
            var shift: Double = 360
            if let measured, let before { shift = HarmonicHelixLitStillTests.hueDistance(measured, before) }
            print("PROBE input-highlight \(id) rise=\(String(format: "%.4f", rise)) "
                  + "hue-role=\(String(format: "%.2f", distance)) hue-shift=\(String(format: "%.2f", shift)) "
                  + "pixels=\(on.count)")
            #expect(rise >= Self.luminanceRise, "\(id): spiral-0 luminance rose by \(rise) < \(Self.luminanceRise)")
            #expect(distance <= Self.hueTolerance, "\(id): highlighted hue \(distance)° from the role hue")
            #expect(previewed != selected, "\(id): the preview at step + 2 changes the frame")

            try Self.publish(selected, name: "\(id)-select", folder: folder)
            try Self.publish(previewed, name: "\(id)-preview", folder: folder)
        }
    }
}

/// The shared "Reset view" name (`SceneAccessibility.resetViewName` of VisualCoreUI, which this test target does not
/// import).
enum SceneAccessibilityName {
    static let resetView: String = "Reset view"
}
#endif
