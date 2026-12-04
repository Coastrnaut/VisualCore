// RippleClockworkInputTests — feature R03-G02-06 T-R03G0206-023 (agent F) (FR-R03G0206-006, 007, 008, 010, 011;
// SC-R03G0206-004, 007, 008; US4; research D7, D8; contracts/interaction.md). The iOS bridge of the pure controller
// and the highlighted, previewed frames:
//   - inputViewMatchesThePureController (FR-007, FR-008; SC-004): `RippleClockworkInputView` over rc-042 (two dial
//     gears and the selector-only gear 2) at its start state, 390 × 844 points, tick 1:
//       - 13 key commands with the data-model table's inputs and modifier flags; every `ClockKeyCommand` sent through
//         the view gives the outputs of the pure `RippleClockworkInteraction.handle(_:state:tick:)`;
//       - one accessibility element per controllable gear with the data-model label, framed from the shared
//         projection of the ring bounds (`controls(state:).elements(pickables:viewProjection:viewport:)`, grown to
//         the touch target only where smaller); a projection shifted by 10 NDC widths hides every element;
//         "Reset view" only after a camera drag on empty space;
//       - incrementing twice and activating gear 0's element, decrementing the selector gear's element, accessibility
//         focus, and a synthetic twist on ring 0 of 2.25 step travels each give the same actions, selection, pending
//         turn and orbit as the pure controller fed the same inputs.
//     Prints `PROBE input-view keys=<n> elements=<n> …`.
//   - highlightMatchesTheTwinOnEveryCell (research D7): a 64 × 64 ring grid (class 3, the gear role) with
//     `u_highlight` = `highlightGain` (0.5) at the tier-0 look is within 2/255 of
//     `ClockShading.shade(.ring, …, highlight: 0.5)` (the grid of RippleClockworkLookParityTests).
//   - highlightOnTheFallbackChangesNothing (T-R03G0206-022): with the lit program forced to fail, `setHighlight`
//     leaves the unlit frame byte-equal.
//   - selectionAndPreviewStills (FR-006; SC-007, SC-008): rc-001, rc-042 and rc-081 at their target setting, tick 0,
//     tier 0, 256 × 256 px, through the presentation (with the glow). Gear 0 carries dial 0 on all three levels.
//     Ring-0 pixels are the pixels the unlit mask pass of RippleClockworkLitStillTests classes as gear ring that the
//     CPU projection of ring 0's mesh covers and no other ring's mesh covers. With ring 0 highlighted at
//     `highlightGain` their mean sRGB-encoded luminance (Rec. 709 weights on the encoded bytes) rises by ≥ 0.05 and
//     their mean hue moves by ≤ 15°. The preview still draws, with the highlight kept, the `ClockSceneCache` snapshot
//     and the sheet at `previewSettings` after selecting gear 0 and two pending steps up (dial 0 at target + 2 mod
//     steps). Each still prints `PROBE input-still <id>-<kind> sha256=<hex>` (kind select or preview) and, when
//     `VC_WRITE_STILLS` names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as
//     <id>-select.png or <id>-preview.png.
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreShaderSource
import VisualCoreScenes
import VisualCoreUI
@testable import RippleClockworkExperience

/// Collects every output the input view hands to its handler (test only).
@MainActor final class ClockOutputLog {
    var outputs: [ClockInteractionOutput] = []

    func record(_ output: ClockInteractionOutput) {
        outputs.append(output)
    }
}

/// A full-screen pass of the highlight parity fragment with the look uniforms, `u_resolution` and `u_highlight`
/// (test only).
@MainActor final class RippleClockworkHighlightParityScene: RenderScene {
    let fragment: String
    let look: ClockLook
    let highlight: Float
    private(set) var errorMessage: String?
    /// Whether the compiled program kept `u_highlight` (false: the shading function does not read it).
    private(set) var highlightBound: Bool = false
    private var program: ShaderProgram?
    private var size: SIMD2<Float> = SIMD2<Float>(1, 1)

    init(fragment: String, look: ClockLook, highlight: Float) {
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
                                                    fragmentName: "rc-parity-highlight.frag")
            errorMessage = nil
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
        RippleClockworkShaders.setLookUniforms(program, look: look, partClass: .ring)
        highlightBound = program.uniforms[RippleClockworkInputTests.highlightUniform] != nil
        if highlightBound { program.set(RippleClockworkInputTests.highlightUniform, highlight) }
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct RippleClockworkInputTests {
    /// The highlight uniform of research D7.
    static let highlightUniform: String = "u_highlight"
    /// The phone viewport of the input view, points.
    static let viewport: Vec2 = Vec2(390, 844)
    /// The caller tick of every event.
    static let tick: Int = 1
    /// The level of the input-view checks: two dial gears and a selector-only gear.
    static let inputID: String = "rc-042"
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as selection and preview stills.
    static let stillIDs: [String] = ["rc-001", "rc-042", "rc-081"]
    /// The least encoded-luminance rise of the highlighted ring (SC-007).
    static let luminanceRise: Double = 0.05
    /// The largest frame difference between the view's elements and the pure model, points.
    static let frameTolerance: Double = 0.5
    /// A model frame at least this wide and high is never grown to the touch target (44 pt by default, at most
    /// about 88 pt at the largest text size), so the view's element equals it.
    static let ungrownSize: Double = 88
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The least number of ring-0 pixels in a still.
    static let minimumRingPixels: Int = 20
    /// The pending steps of the preview still.
    static let previewSteps: Int = 2

    /// The level, start state, snapshot and pickables of one input-view case.
    struct Fixture {
        let level: RippleClockworkLevel
        let state: RippleClockworkState
        let snapshot: ClockSceneSnapshot
        let pickables: [Pickable]
    }

    // MARK: - Helpers

    /// `id` at its start state, compiled at tick 0 and tier 0, with its pickables.
    static func fixture(_ id: String = RippleClockworkInputTests.inputID) throws -> Fixture {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(id, in: curriculum)
        let play: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(entry.level,
                                                                                   settings: play.state.settings,
                                                                                   tick: 0, tier: 0)
        let pickables: [Pickable] = RippleClockworkPicking.pickables(level: entry.level, snapshot: snapshot)
        return Fixture(level: entry.level, state: play.state, snapshot: snapshot, pickables: pickables)
    }

    /// A fresh input view over `fixture` at the phone viewport, and the log of its handler outputs.
    static func makeView(_ fixture: Fixture) -> (view: RippleClockworkInputView, log: ClockOutputLog) {
        let log: ClockOutputLog = ClockOutputLog()
        let interaction: RippleClockworkInteraction = RippleClockworkInteraction(level: fixture.level,
                                                                                 snapshot: fixture.snapshot)
        let handler: @MainActor (ClockInteractionOutput) -> Void = { (output: ClockInteractionOutput) in
            log.record(output)
        }
        let view: RippleClockworkInputView = RippleClockworkInputView(interaction: interaction, handler: handler)
        view.frame = CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y)
        view.layoutIfNeeded()
        view.update(snapshot: fixture.snapshot, state: fixture.state, tick: tick)
        return (view, log)
    }

    /// A fresh pure controller over `fixture`.
    static func makePure(_ fixture: Fixture) -> RippleClockworkInteraction {
        RippleClockworkInteraction(level: fixture.level, snapshot: fixture.snapshot)
    }

    /// The gears with a dial, a selector or both, in gear order (the Tab order, research D8).
    static func controllableGears(_ level: RippleClockworkLevel) -> [Int] {
        var out: [Int] = []
        for gear in 0..<level.gears.count where hasDial(level, gear) || hasSelector(level, gear) {
            out.append(gear)
        }
        return out
    }

    /// Whether `gear` carries a phase dial.
    static func hasDial(_ level: RippleClockworkLevel, _ gear: Int) -> Bool {
        for dial in level.dials where dial.gear == gear { return true }
        return false
    }

    /// Whether `gear` carries a ratio selector.
    static func hasSelector(_ level: RippleClockworkLevel, _ gear: Int) -> Bool {
        for selector in level.ratios where selector.gear == gear { return true }
        return false
    }

    /// The label of gear `gear`'s element: the Scene's `gearLabel(level:gear:)` (R03-G02-07 T-R03G0207-021, pinned
    /// by the Scene interaction tests).
    static func expectedLabel(_ level: RippleClockworkLevel, _ gear: Int) -> String {
        RippleClockworkInteraction.gearLabel(level: level, gear: gear)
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

    /// A view point that picks ring `gear` at `camera`, at least 20 pt inside the view and 30 pt from the ring's
    /// projected centre, with the ring's twist.
    static func ringTouch(_ fixture: Fixture, gear: Int, camera: OrbitCamera) -> (touch: Vec2, twist: RingTwist)? {
        let radius: Double = RippleClockworkInputSettings.standard.touchRadius
        guard let twist = RippleClockworkPicking.twist(gear: gear, level: fixture.level, snapshot: fixture.snapshot,
                                                       viewport: viewport, camera: camera, minimumExtent: 1) else {
            return nil
        }
        for world in points(of: gear, in: fixture.pickables, limit: 64) {
            let touch: Vec2 = screen(world, camera: camera)
            guard touch.x > 20, touch.x < viewport.x - 20, touch.y > 20, touch.y < viewport.y - 20 else { continue }
            let dx: Double = touch.x - twist.centre.x
            let dy: Double = touch.y - twist.centre.y
            guard (dx * dx + dy * dy).squareRoot() > 30 else { continue }
            let pick: (target: ClockPickTarget, point: Vec3?) = RippleClockworkPicking.target(
                at: touch, viewport: viewport, camera: camera, pickables: fixture.pickables, touchRadius: radius)
            guard pick.target == .gear(gear) else { continue }
            return (touch, twist)
        }
        return nil
    }

    /// A view point near a corner or edge that picks nothing at `camera`.
    static func emptyTouch(_ fixture: Fixture, camera: OrbitCamera) -> Vec2? {
        let candidates: [Vec2] = [Vec2(20, 20), Vec2(370, 20), Vec2(20, 824), Vec2(370, 824), Vec2(195, 30),
                                  Vec2(195, 814)]
        let radius: Double = RippleClockworkInputSettings.standard.touchRadius
        for touch in candidates {
            let pick: (target: ClockPickTarget, point: Vec3?) = RippleClockworkPicking.target(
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

    /// A one-pointer twist around `twist.centre` from `start`: `moves` tangential moves of `arc` points each, every
    /// one in the direction of positive `twist.travel`, 1/60 s apart, then up; and the summed travel.
    static func twistDrag(from start: Vec2, twist: RingTwist, arc: Double,
                          moves: Int) -> (events: [PointerEvent], travel: Double) {
        var events: [PointerEvent] = [PointerEvent(id: 1, phase: .began, location: start, timestamp: 1)]
        var p: Vec2 = start
        var travel: Double = 0
        for i in 1...moves {
            let rx: Double = p.x - twist.centre.x
            let ry: Double = p.y - twist.centre.y
            let length: Double = max((rx * rx + ry * ry).squareRoot(), 1e-9)
            var delta: Vec2 = Vec2(-ry / length * arc, rx / length * arc)
            if twist.travel(at: p, delta: delta) < 0 { delta = Vec2(-delta.x, -delta.y) }
            travel += twist.travel(at: p, delta: delta)
            p = Vec2(p.x + delta.x, p.y + delta.y)
            events.append(PointerEvent(id: 1, phase: .moved, location: p, timestamp: 1 + Double(i) / 60))
        }
        events.append(PointerEvent(id: 1, phase: .ended, location: p, timestamp: 1 + Double(moves + 1) / 60))
        return (events, travel)
    }

    /// Every action of `outputs`, in order.
    static func actions(_ outputs: [ClockInteractionOutput]) -> [RippleClockworkAction] {
        var out: [RippleClockworkAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// Checks that the view and the pure controller agree on actions, selection, pending turn and orbit.
    static func expectParity(_ label: String, view: RippleClockworkInputView, log: ClockOutputLog,
                             pure: RippleClockworkInteraction, pureOutputs: [ClockInteractionOutput]) {
        #expect(actions(log.outputs) == actions(pureOutputs), "\(label): actions")
        #expect(view.interaction.selection == pure.selection, "\(label): selection")
        #expect(view.interaction.pending == pure.pending, "\(label): pending turn")
        #expect(view.interaction.orbit == pure.orbit, "\(label): orbit")
    }

    /// The view's gear elements, and the names of all its elements and container actions.
    static func accessibility(_ view: RippleClockworkInputView) -> (elements: [UIAccessibilityElement],
                                                                    names: [String]) {
        var elements: [UIAccessibilityElement] = []
        var names: [String] = []
        for item in view.accessibilityElements ?? [] {
            guard let element = item as? UIAccessibilityElement else { continue }
            let label: String = element.accessibilityLabel ?? ""
            names.append(label)
            // R03-G02-07: the node and capsule elements (T-R03G0207-022) are not gear controls.
            let isPart: Bool = view.partElements.contains { (part: UIAccessibilityElement) -> Bool in part === element }
            if label != SceneAccessibility.resetViewName && !isPart { elements.append(element) }
        }
        for action in view.accessibilityCustomActions ?? [] { names.append(action.name) }
        return (elements, names)
    }

    /// The element of object `id` among `elements`, by its shared identifier.
    static func element(_ id: Int, in elements: [UIAccessibilityElement]) -> UIAccessibilityElement? {
        for element in elements where element.accessibilityIdentifier == "scene-object-\(id)" { return element }
        return nil
    }

    /// `"<input>#<modifier raw value>"` of a key command.
    static func keyName(_ input: String, _ flags: UIKeyModifierFlags) -> String {
        "\(input.debugDescription)#\(flags.rawValue)"
    }

    /// The data-model key table: 13 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []),
            (UIKeyCommand.inputUpArrow, []), (UIKeyCommand.inputDownArrow, []), ("\r", []),
            (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand), ("r", .command), (" ", []),
            ("0", []),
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

    /// The pixel indices of ring `gear` in a `size` × `size` still of `snapshot`: classed as gear ring by `mask`,
    /// covered by the CPU projection of that ring's mesh and by no other ring's mesh (overlaps are left out).
    static func ringPixels(gear: Int, snapshot: ClockSceneSnapshot, mask: [Int], size: Int) -> [Int] {
        var own: [Bool] = [Bool](repeating: false, count: size * size)
        var others: [Bool] = [Bool](repeating: false, count: size * size)
        let camera: OrbitCamera = ClockSceneFraming.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        for part in snapshot.parts where part.kind == .gear {
            let cover: [Bool] = ProjectedCoverage.mask([part.mesh], viewProjection: matrix, size: size).cells
            for p in 0..<cover.count where cover[p] {
                if part.index == gear { own[p] = true } else { others[p] = true }
            }
        }
        var out: [Int] = []
        for p in 0..<mask.count where mask[p] == RippleClockworkLitStillTests.gearCode && own[p] && !others[p] {
            out.append(p)
        }
        return out
    }

    /// The mean sRGB-encoded luminance (Rec. 709 weights on the encoded channels), the mean linear luminance and the
    /// mean encoded colour of `pixels` in `image`.
    static func ringStatistics(_ image: StillImage,
                               pixels: [Int]) -> (encoded: Double, linear: Double, colour: SIMD3<Double>) {
        var encoded: Double = 0
        var linear: Double = 0
        var colour: SIMD3<Double> = .zero
        for p in pixels {
            let o: Int = p * 4
            let c: SIMD3<Double> = SIMD3<Double>(Double(image.rgba[o]), Double(image.rgba[o + 1]),
                                                 Double(image.rgba[o + 2])) / 255
            encoded += 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
            linear += RippleClockworkLitStillTests.luminance(image.rgba, o)
            colour += c
        }
        guard !pixels.isEmpty else { return (0, 0, .zero) }
        let n: Double = Double(pixels.count)
        return (encoded / n, linear / n, colour / n)
    }

    /// The hue of the gear role encoded to sRGB.
    static func gearRoleHue() -> Double? {
        let l: SIMD3<Double> = ClockColorRole.gear.linear
        let encode: (Double) -> Double = RippleClockworkLitStillTests.encode
        return RippleClockworkLitStillTests.hue(SIMD3<Double>(encode(l.x), encode(l.y), encode(l.z)))
    }

    // MARK: - Input view (FR-007, FR-008; SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let fixture: Fixture = try Self.fixture()
        let gears: [Int] = Self.controllableGears(fixture.level)
        #expect(gears.count == 3, "\(Self.inputID): gears 0 and 1 carry dials, gear 2 a selector: \(gears)")

        // Key commands: the table, and every command through the view equals the pure controller.
        let keyed: (view: RippleClockworkInputView, log: ClockOutputLog) = Self.makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        var keys: Set<String> = []
        for command in commands { keys.insert(Self.keyName(command.input ?? "", command.modifierFlags)) }
        #expect(commands.count == ClockKeyCommand.allCases.count, "key commands: \(commands.count)")
        #expect(commands.count == 13, "the key table has 13 entries")
        #expect(keys == Self.expectedKeys(), "key table: \(keys.sorted())")
        let sequence: [ClockKeyCommand] = [.nextGear, .pendingUp, .pendingUp, .apply, .clearPending, .nextGear,
                                           .nextGear, .slower, .faster, .undo, .redo, .restart, .check,
                                           .previousGear, .pendingDown, .resetView]
        var pureKeys: RippleClockworkInteraction = Self.makePure(fixture)
        var pureKeyOutputs: [ClockInteractionOutput] = []
        var seen: Set<String> = []
        for command in sequence {
            keyed.view.perform(command)
            pureKeyOutputs.append(pureKeys.handle(command, state: fixture.state, tick: Self.tick))
            seen.insert(command.rawValue)
        }
        #expect(seen.count == ClockKeyCommand.allCases.count, "the sequence uses every command")
        #expect(!Self.actions(pureKeyOutputs).isEmpty, "the key sequence sends actions")
        #expect(keyed.log.outputs == pureKeyOutputs, "keyboard outputs equal the pure controller's")
        Self.expectParity("keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per controllable gear, labelled, framed from the shared projection.
        let fresh: (view: RippleClockworkInputView, log: ClockOutputLog) = Self.makeView(fixture)
        let camera: OrbitCamera = fresh.view.interaction.camera
        let viewProjection: Mat4 = camera.viewProjection(aspect: Self.viewport.x / Self.viewport.y)
        let model: [SceneElement] = fresh.view.interaction.controls(state: fixture.state)
            .elements(pickables: fixture.pickables, viewProjection: viewProjection, viewport: Self.viewport)
        var visible: [SceneElement] = []
        for element in model where !element.isHidden { visible.append(element) }
        #expect(model.count == gears.count, "one control per controllable gear: \(model.count)")
        #expect(visible.count == gears.count, "every controllable gear is visible at the authored view")
        let before: (elements: [UIAccessibilityElement], names: [String]) = Self.accessibility(fresh.view)
        #expect(before.elements.count == visible.count, "elements \(before.elements.count) for \(visible.count)")
        #expect(!before.names.contains(SceneAccessibility.resetViewName), "no Reset view before the camera moves")
        for want in visible {
            guard let element = Self.element(want.id, in: before.elements) else {
                Issue.record("gear \(want.id) has no element")
                continue
            }
            let frame: CGRect = element.accessibilityFrameInContainerSpace
            let f: SceneFrame = want.frame
            #expect(frame.width > 0 && frame.height > 0, "gear \(want.id): empty frame \(frame)")
            let inside: Bool = Double(frame.minX) <= f.x + Self.frameTolerance
                && Double(frame.minY) <= f.y + Self.frameTolerance
                && Double(frame.maxX) >= f.x + f.width - Self.frameTolerance
                && Double(frame.maxY) >= f.y + f.height - Self.frameTolerance
            #expect(inside, "gear \(want.id): element \(frame) holds the projected ring \(f)")
            if f.width >= Self.ungrownSize && f.height >= Self.ungrownSize {
                let dx: Double = abs(Double(frame.minX) - f.x)
                let dy: Double = abs(Double(frame.minY) - f.y)
                let dw: Double = abs(Double(frame.width) - f.width)
                let dh: Double = abs(Double(frame.height) - f.height)
                #expect(max(max(dx, dy), max(dw, dh)) <= Self.frameTolerance, "gear \(want.id): \(frame) vs \(f)")
            }
            let label: String = element.accessibilityLabel ?? ""
            #expect(label == Self.expectedLabel(fixture.level, want.id), "gear \(want.id): label \(label)")
            let value: String = element.accessibilityValue ?? ""
            if Self.hasDial(fixture.level, want.id) {
                #expect(value.contains("phase step"), "gear \(want.id): value \(value)")
            } else {
                #expect(value.contains("ratio"), "gear \(want.id): value \(value)")
            }
        }

        // A ring outside the view gives a hidden element (the projection shifted 10 NDC widths to the right).
        let shifted: Mat4 = Mat4.translation(Vec3(10, 0, 0)) * viewProjection
        let outside: [SceneElement] = fresh.view.interaction.controls(state: fixture.state)
            .elements(pickables: fixture.pickables, viewProjection: shifted, viewport: Self.viewport)
        var hidden: Int = 0
        for element in outside where element.isHidden { hidden += 1 }
        #expect(hidden == gears.count, "every ring outside the view is hidden: \(hidden) of \(gears.count)")

        // Accessibility activation equals the pure controller: increment gear 0 twice, then activate it.
        let dialElement: UIAccessibilityElement? = Self.element(0, in: before.elements)
        #expect(dialElement != nil, "gear 0 has an element")
        if let dialElement {
            dialElement.accessibilityIncrement()
            dialElement.accessibilityIncrement()
            _ = dialElement.accessibilityActivate()
        }
        var pureA11y: RippleClockworkInteraction = Self.makePure(fixture)
        var pureA11yOutputs: [ClockInteractionOutput] = [pureA11y.select(gear: 0, state: fixture.state)]
        pureA11yOutputs.append(pureA11y.handle(.pendingUp, state: fixture.state, tick: Self.tick))
        pureA11yOutputs.append(pureA11y.handle(.pendingUp, state: fixture.state, tick: Self.tick))
        pureA11yOutputs.append(pureA11y.handle(.apply, state: fixture.state, tick: Self.tick))
        #expect(Self.actions(pureA11yOutputs).count == 1, "the accessibility turn is one action")
        Self.expectParity("accessibility dial", view: fresh.view, log: fresh.log, pure: pureA11y,
                          pureOutputs: pureA11yOutputs)

        // The selector-only gear: decrement is Slower, one shift of selector 0 by −1.
        let shifting: (view: RippleClockworkInputView, log: ClockOutputLog) = Self.makeView(fixture)
        let selectorGear: Int = fixture.level.ratios[0].gear
        let selectorElement: UIAccessibilityElement? = Self.element(selectorGear,
                                                                    in: Self.accessibility(shifting.view).elements)
        #expect(selectorElement != nil, "the selector gear \(selectorGear) has an element")
        selectorElement?.accessibilityDecrement()
        var pureShift: RippleClockworkInteraction = Self.makePure(fixture)
        var pureShiftOutputs: [ClockInteractionOutput] = [pureShift.select(gear: selectorGear, state: fixture.state)]
        pureShiftOutputs.append(pureShift.handle(.slower, state: fixture.state, tick: Self.tick))
        let shiftActions: [RippleClockworkAction] = Self.actions(pureShiftOutputs)
        #expect(shiftActions == [.shift(selector: 0, by: -1, tick: Self.tick)], "Slower: \(shiftActions)")
        Self.expectParity("accessibility selector", view: shifting.view, log: shifting.log, pure: pureShift,
                          pureOutputs: pureShiftOutputs)

        // Accessibility focus selects a gear and moving off clears the selection it made.
        let focused: (view: RippleClockworkInputView, log: ClockOutputLog) = Self.makeView(fixture)
        focused.view.accessibilityFocus(gear: 1)
        var pureFocus: RippleClockworkInteraction = Self.makePure(fixture)
        let pureFocusOutputs: [ClockInteractionOutput] = [pureFocus.select(gear: 1, state: fixture.state)]
        Self.expectParity("focus", view: focused.view, log: focused.log, pure: pureFocus,
                          pureOutputs: pureFocusOutputs)
        focused.view.accessibilityFocus(gear: nil)
        #expect(focused.view.interaction.selection == nil, "focus leaving the gears clears the selection it made")

        // A synthetic twist on ring 0 over 2.25 step travels equals the pure controller: one turn of dial 0.
        let dragged: (view: RippleClockworkInputView, log: ClockOutputLog) = Self.makeView(fixture)
        let touch: (touch: Vec2, twist: RingTwist)? = Self.ringTouch(fixture, gear: 0, camera: camera)
        #expect(touch != nil, "a view point picks ring 0 away from its centre")
        var turned: Int = 0
        var twistTravel: Double = 0
        if let touch {
            let arc: Double = RippleClockworkInputSettings.standard.stepTravel * 0.375
            let twist: (events: [PointerEvent], travel: Double) = Self.twistDrag(from: touch.touch, twist: touch.twist,
                                                                                 arc: arc, moves: 6)
            twistTravel = twist.travel
            var pure: RippleClockworkInteraction = Self.makePure(fixture)
            var pureOutputs: [ClockInteractionOutput] = []
            for event in twist.events {
                dragged.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: Self.viewport, snapshot: fixture.snapshot,
                                               state: fixture.state, tick: Self.tick))
            }
            let sent: [RippleClockworkAction] = Self.actions(pureOutputs)
            #expect(sent.count == 1, "a ring twist gives one action: \(sent)")
            if let first = sent.first, case .turn(let dial, let by, _) = first {
                #expect(dial == 0, "the twist turns dial 0")
                #expect(by != 0, "the twist turns by a non-zero step count")
                turned = by
            } else {
                Issue.record("the twist sent no turn: \(sent)")
            }
            Self.expectParity("pointer", view: dragged.view, log: dragged.log, pure: pure, pureOutputs: pureOutputs)
        }

        // A camera drag on empty space moves the orbit and offers "Reset view"; no action is sent.
        let empty: Vec2? = Self.emptyTouch(fixture, camera: camera)
        #expect(empty != nil, "a corner of the view picks nothing")
        var afterNames: [String] = []
        if let empty {
            let dx: Double = empty.x < Self.viewport.x / 2 ? 20 : -20
            var pure: RippleClockworkInteraction = Self.makePure(fixture)
            var pureOutputs: [ClockInteractionOutput] = []
            for event in Self.drag(from: empty, step: Vec2(dx, 0), moves: 4) {
                fresh.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: Self.viewport, snapshot: fixture.snapshot,
                                               state: fixture.state, tick: Self.tick))
            }
            #expect(fresh.view.interaction.orbit.isMoved, "the camera drag moved the orbit")
            #expect(Self.actions(pureOutputs).isEmpty, "a camera drag gives no action")
            #expect(fresh.view.interaction.orbit == pure.orbit, "camera drag: orbit")
            afterNames = Self.accessibility(fresh.view).names
            #expect(afterNames.contains(SceneAccessibility.resetViewName), "Reset view after a camera drag")
        }
        let reset: Bool = afterNames.contains(SceneAccessibility.resetViewName)
        print("PROBE input-view keys=\(commands.count) elements=\(before.elements.count) gears=\(gears.count) "
              + "hidden=\(hidden) twist=\(String(format: "%.1f", twistTravel)) turned=\(turned) reset=\(reset)")
    }

    // MARK: - Highlight parity (research D7)

    @Test func highlightMatchesTheTwinOnEveryCell() throws {
        let grid: Int = RippleClockworkLookParityTests.grid
        let gain: Double = RippleClockworkInputSettings.standard.highlightGain
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let role: SIMD3<Double> = ClockColorRole.gear.linear
        let shading: String = RippleClockworkShaders.shadingFunction
        #expect(shading.contains(Self.highlightUniform), "the shading function reads \(Self.highlightUniform)")
        #expect(RippleClockworkShaders.fragment(partClass: .ring).contains(Self.highlightUniform),
                "the ring program reads \(Self.highlightUniform)")
        let literal: (Double) -> String = GLSLLiteral.float
        let roleLiteral: String = "vec3(\(literal(role.x)), \(literal(role.y)), \(literal(role.z)))"
        let halfPi: String = literal(Double.pi / 2)
        let ring: Int = RippleClockworkLookParityTests.classCode(.ring)
        let main: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(literal(Double(grid))) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            vec3 o = rc_shade(\(ring), \(roleLiteral), n, v, 0.0);
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        let fragment: String = RippleClockworkShaders.header + "\n" + shading + "\n" + main
        let scene: RippleClockworkHighlightParityScene = RippleClockworkHighlightParityScene(
            fragment: fragment, look: look, highlight: Float(gain))
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: grid, height: grid)
        host.view.layoutIfNeeded()
        let drawn: Bool = host.renderOneFrame(present: false)
        #expect(drawn, "highlight grid drawn")
        #expect(scene.errorMessage == nil, "\(scene.errorMessage ?? "")")
        #expect(scene.highlightBound, "the parity program keeps \(Self.highlightUniform)")
        let pixels: [UInt8] = host.readPixels()
        let size: (width: Int, height: Int) = host.pixelSize
        RippleClockworkLitStillTests.finish(host, "highlight-parity")
        let w: Int = size.width
        let h: Int = size.height
        let covered: Bool = w * h >= grid * grid && pixels.count == w * h * 4
        #expect(covered, "\(w) × \(h) pixels, \(pixels.count) bytes")
        guard covered else { return }

        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        var raised: Int = 0
        for cy in 0..<grid {
            let v: SIMD3<Double> = RippleClockworkLookParityTests.toViewer(cy)
            for cx in 0..<grid {
                let n: SIMD3<Double> = RippleClockworkLookParityTests.normal(cx)
                let lit: SIMD3<Double> = ClockShading.shade(.ring, role: role, normal: n, toViewer: v, look: look,
                                                            highlight: gain)
                let plain: SIMD3<Double> = ClockShading.shade(.ring, role: role, normal: n, toViewer: v, look: look)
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
        print("PROBE input-highlight-parity gain=\(gain) max=\(worst) raised=\(raised)")
        #expect(raised > 0, "the highlight changes the twin on some cell")
        #expect(cellsSeen.count == grid * grid, "every cell is compared")
        #expect(worst <= Self.toleranceBytes, "max error \(worst)/255")
    }

    // MARK: - Fallback (T-R03G0206-022)

    @Test func highlightOnTheFallbackChangesNothing() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry("rc-001", in: curriculum)
        let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let ripple: ClockRippleSheet = try RippleClockworkLitStillTests.sheet(entry, snapshot: snapshot, look: look)
        let drawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple,
                                                                           look: look, reduceFlashing: false)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.fallbackReason != nil, "the forced program failure falls back to the unlit drawing")
        drawing.setHighlight(gear: 0, gain: RippleClockworkInputSettings.standard.highlightGain)
        let highlighted: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(highlighted == plain, "no highlight is drawn on the fallback")
        print("PROBE input-fallback-highlight equal=\(highlighted == plain)")
        RippleClockworkLitStillTests.finish(host, "fallback-highlight")
    }

    // MARK: - Selection and preview stills (FR-006; SC-007, SC-008)

    @Test func selectionAndPreviewStills() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let gain: Double = RippleClockworkInputSettings.standard.highlightGain
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let roleHue: Double? = Self.gearRoleHue()
        for id in Self.stillIDs {
            let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(id, in: curriculum)
            let level: RippleClockworkLevel = entry.level
            // Gear 0 carries dial 0 on every still level (checked, not assumed).
            guard let dial = level.dials.firstIndex(where: { (d: PhaseDial) -> Bool in d.gear == 0 }) else {
                Issue.record("\(id): gear 0 has no dial")
                continue
            }
            var cache: ClockSceneCache = ClockSceneCache(level: level)
            let snapshot: ClockSceneSnapshot = try cache.snapshot(settings: entry.target, tick: 0, tier: 0)
            let ripple: ClockRippleSheet = try RippleClockworkLitStillTests.sheet(entry, snapshot: snapshot,
                                                                                 look: look)

            // The preview setting from the pure controller: gear 0 selected, two pending steps up.
            let state: RippleClockworkState = RippleClockworkState(levelFingerprint: level.fingerprint,
                                                                   settings: entry.target, movesSpent: 0,
                                                                   lastTick: 0, status: .playing)
            var interaction: RippleClockworkInteraction = RippleClockworkInteraction(level: level,
                                                                                     snapshot: snapshot)
            _ = interaction.select(gear: 0, state: state)
            for _ in 0..<Self.previewSteps { _ = interaction.handle(.pendingUp, state: state, tick: Self.tick) }
            #expect(interaction.selection == 0, "\(id): gear 0 is selected")
            #expect(interaction.pending?.dial == dial && interaction.pending?.steps == Self.previewSteps,
                    "\(id): pending \(String(describing: interaction.pending))")
            let previewSettings: ClockSettings = interaction.previewSettings(state)
            let steps: Int = level.dials[dial].steps
            let wanted: Int = (entry.target.dialSteps[dial] + Self.previewSteps) % steps
            #expect(previewSettings.dialSteps[dial] == wanted, "\(id): preview step \(previewSettings.dialSteps)")
            #expect(previewSettings.ratioIndices == entry.target.ratioIndices, "\(id): ratios unchanged")
            let preview: ClockSceneSnapshot = try cache.snapshot(settings: previewSettings, tick: 0, tier: 0)
            let fresh: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(level, settings: previewSettings,
                                                                                    tick: 0, tier: 0)
            #expect(preview.digest == fresh.digest, "\(id): the cached preview equals a fresh compile")
            let previewSheet: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: previewSettings,
                                                                            tick: 0, look: look, snapshot: preview)

            // The ring-0 pixels: the unlit mask pass and the CPU projection of the ring meshes.
            let plainDrawing: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
            let host: RenderHost = try RenderHost(scene: plainDrawing)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            let mask: [Int] = RippleClockworkLitStillTests.classify(plain)
            let ring: [Int] = Self.ringPixels(gear: 0, snapshot: snapshot, mask: mask, size: Self.size)

            let scene: EffectScene = try RippleClockworkPresentation.scene(snapshot: snapshot, sheet: ripple, tier: 0,
                                                                            reduceFlashing: false)
            guard let drawing = RippleClockworkLitStillTests.litDrawing(in: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                RippleClockworkLitStillTests.finish(host, id)
                continue
            }
            host.replaceScene(scene)
            let unselected: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setHighlight(gear: 0, gain: gain)
            let selected: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.update(snapshot: preview, sheet: previewSheet)
            let previewed: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            RippleClockworkLitStillTests.finish(host, id)

            let off: (encoded: Double, linear: Double, colour: SIMD3<Double>) =
                Self.ringStatistics(unselected, pixels: ring)
            let on: (encoded: Double, linear: Double, colour: SIMD3<Double>) =
                Self.ringStatistics(selected, pixels: ring)
            #expect(ring.count >= Self.minimumRingPixels, "\(id): ring 0 has \(ring.count) visible pixels")
            let rise: Double = on.encoded - off.encoded
            let measured: Double? = RippleClockworkLitStillTests.hue(on.colour)
            let before: Double? = RippleClockworkLitStillTests.hue(off.colour)
            var shift: Double = 360
            if let measured, let before { shift = RippleClockworkLitStillTests.hueDistance(measured, before) }
            var fromRole: Double = 360
            if let measured, let roleHue { fromRole = RippleClockworkLitStillTests.hueDistance(measured, roleHue) }
            var offRole: Double = 360
            if let before, let roleHue { offRole = RippleClockworkLitStillTests.hueDistance(before, roleHue) }
            print("PROBE input-highlight \(id) rise=\(String(format: "%.4f", rise)) "
                  + "linear-rise=\(String(format: "%.4f", on.linear - off.linear)) "
                  + "hue-shift=\(String(format: "%.2f", shift)) hue-role=\(String(format: "%.2f", fromRole)) "
                  + "plain-hue-role=\(String(format: "%.2f", offRole)) "
                  + "pixels=\(ring.count)")
            #expect(rise >= Self.luminanceRise, "\(id): ring-0 encoded luminance rose by \(rise)")
            // SC-007 (implement amendment 3): the 15° role-hue bound is the shading twin's
            // (`ringHighlightRaisesTheRingWithinItsHueAndCap`); in the presented still, glow and the sheet blend tint
            // the ring, so the highlight must move its mean hue towards the gear role hue.
            #expect(fromRole < offRole, "\(id): highlighted ring \(fromRole)° from the role, unselected \(offRole)°")
            #expect(selected != unselected, "\(id): the highlight changes the frame")
            #expect(previewed != selected, "\(id): the preview at dial step + 2 changes the frame")

            try Self.publish(selected, name: "\(id)-select", folder: folder)
            try Self.publish(previewed, name: "\(id)-preview", folder: folder)
        }
    }
}
#endif
