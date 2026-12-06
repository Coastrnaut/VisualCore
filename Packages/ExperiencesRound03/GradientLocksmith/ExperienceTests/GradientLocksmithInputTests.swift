// GradientLocksmithInputTests — feature R03-G06-06 T-R03G0606-029 (agent K2) (FR-R03G0606-001 … 010, 012;
// SC-R03G0606-001, 004, 007, 008; US1 … US4; research D1 … D7, D10; data-model.md §LockKeyCommand, §Accessibility
// elements; contracts/interaction.md §GradientLocksmithExperience (iOS)). The iOS bridge of the pure controller and
// the highlighted and previewed frames, modelled on ColorAlchemySpiresInputTests (R03-G05-06) and
// HarmonicArchipelagoInputTests (R03-G04-06):
//   - inputViewMatchesThePureController (FR-007 … 010; SC-004): `GradientLocksmithInputView` (the shared
//     `SceneInteractionView<GradientLocksmithInteraction>`, lift L9) over gl-001 and gl-041 at their start states,
//     390 × 844 points:
//       - `update(level:snapshot:state:tick:)` stamps the state's last tick, or the given tick;
//       - 14 key commands in table order with the inputs and modifier flags of `GradientLocksmithInputMap.bindings`
//         and of research D7's table spelled with the UIKit constants (↑ ↓, Tab, ⇧Tab, P, ⇧P, → ←, Escape, ⌘Z,
//         ⇧⌘Z, ⌘R, Space, 0), 14 distinct non-empty titles, each routed back by `SceneKeyCommands.command(of:in:)`
//         and by the input map; a sequence that uses all 13 command kinds, each sent through `perform(_:)` after
//         resolving its key, gives the outputs, selection, pending turn and camera of the pure
//         `command(_:state:tick:)`;
//       - one accessibility element per wheel (id w, adjustable) and per pin (id 1000 + p, static text) with the
//         input map's label, value and actions, frames at least the 44-pt touch target holding the view's own model
//         frame; no "Reset view" until a camera drag on empty space, then "Reset view", which returns the authored
//         camera;
//       - by the UIKit element and by `performAccessibility(id:action:)`: increment and decrement of the first free
//         wheel, increment of the first fixed or geared wheel (a refusal), activate of pin 0, and every named action
//         of the first free wheel's control: each the pure `accessibility(_:control:state:tick:)` outputs;
//       - synthetic pointer events through `send(_:)` (the path the touch handlers forward to): a tap on the first
//         wheel and on the first pin a view point picks (the double-tap window run out through `time(now:)`), a
//         twist of 1.5 step travels in the positive sense on the first free wheel (before release the pending turn
//         (w, +1) and `previewOffsets` = `GradientLocksmithLock.turned(level, offsets:, wheel: w, by: 1)`; on
//         release one `.turn(wheel: w, direction: 1, …)`), the same twist cancelled by `cancelGesture()` before
//         release (no action, nothing pending), and a camera drag on empty space: each the pure
//         `handle(_:viewport:snapshot:state:tick:)` and `cancel()` outputs.
//     Prints `PROBE input-view <id> keys=<n> elements=<n> wheels=<n> pins=<n> tap=<selection> pin=<selection>
//     twist=<actions> reset=<bool>`.
//   - highlightOnTheFallbackChangesNothing (spec edge case "Lit drawing fell back to unlit"): with the lit program
//     forced to fail, `setHighlight` leaves the Lambert frame byte-equal.
//   - selectionStills (FR-006, FR-012; SC-007, SC-008): gl-001, gl-041 and gl-081 at their start offsets (the play's
//     first picture), tier 0, beat 0, 512 × 512 px. The measured pixels of a part (or of one pin's code-split
//     triangles of the coded pins part) are those its own mesh covers under the framing camera and no other mesh
//     covers, eroded by 1 px. On the lit drawing alone (no glow): the first wheel with ≥ 20 measured pixels selected
//     at the standard gain raises their mean sRGB-encoded luminance (Rec. 709 weights on the encoded bytes) by
//     ≥ 0.05 and leaves every other wheel's measured pixels byte-equal; the first pin with ≥ 20 measured pixels (an
//     unheld one first) selected raises its pixels by ≥ 0.05 (a held pin's glow ring is already near the fit's top:
//     > 0) and leaves every other pin's measured pixels byte-equal (the code gate); the first geared wheel whose belt
//     shows ≥ 20 measured pixels selected raises the belt's pixels (> 0); the parts draw in the variant classes 5
//     (wheel), 6 (pins) and 7 (belt), no mesh is recoded, two or three variant programs are built, and clearing the
//     highlight restores the plain frame with every part back in its base class. The pure controller at 512 × 512
//     twisting the first free wheel previews `GradientLocksmithLock.turned(…, by: 1)`. Through the presentation (the
//     drawing wrapped in the tier's glow, as `effectScene(...)` builds it) three stills are drawn: the wheel
//     selection, the pin selection and the pending-turn preview (that free wheel selected and `update(offsets:)` at
//     the preview offsets); each prints `PROBE input-still <id>-<kind> sha256=<hex>` (kind wheel, pin or preview)
//     and, when `VC_WRITE_STILLS` names a folder (`RegressionFixtures.stillsFolder`; the runner passes
//     `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>-<kind>.png.
//   - unselectedLitStillsAreUnchanged (SC-007): the five R03-G06-05 lit still levels at their target offsets, tier 0,
//     256 × 256 px, through the presentation drawn as GradientLocksmithLitStillTests draws them: a wheel and a pin
//     highlight set and cleared (and one at gain 0) draws the frame of a presentation that never had one, and its
//     PNG's SHA-256 equals the R03-G06-05 lit still (`pinnedLitStills`, the stored stills of
//     docs/apps/gradient-locksmith/stills-lit, identical on iOS 27 and iOS 26). Prints
//     `PROBE input-unselected <id> sha256=<hex> equal=<bool>`.
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops. Every use
// of an API drafted in parallel (agent K's input view and `setHighlight`, the interaction and the input map) goes
// through one helper of the "Seams" section, so a renamed entry point changes one line.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

/// Collects every output the input view hands to `onOutput` (test only).
@MainActor final class LockOutputLog {
    var outputs: [LockInteractionOutput] = []

    func record(_ output: LockInteractionOutput) {
        outputs.append(output)
    }
}

@Suite(.serialized) @MainActor struct GradientLocksmithInputTests {
    /// The input view's viewport, points (portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The levels of the input-view checks.
    static let inputIDs: [String] = ["gl-001", "gl-041"]
    /// The rows of the key table (13 kinds in 14 bindings, research D7).
    static let keyRows: Int = 14
    /// The command kinds of the key table.
    static let keyKinds: Int = 13
    /// The still edge in pixels.
    static let size: Int = 512
    /// The levels drawn as selection stills (SC-008).
    static let stillIDs: [String] = ["gl-001", "gl-041", "gl-081"]
    /// The least encoded-luminance rise of a highlighted wheel or pin (SC-007).
    static let luminanceRise: Double = 0.05
    /// The largest frame difference between the view's elements and its model, points.
    static let frameTolerance: Double = 0.5
    /// The least element edge: the shared touch target.
    static let touchTarget: Double = 44
    /// The least number of measured pixels of a part in a still.
    static let minimumPartPixels: Int = 20
    /// The smallest pin sample: 6 pixels. A peg sits in front of its wheels, so few of its pixels are covered by no
    /// other part's projection (gl-001 and gl-081 have none with 20; implement round 1).
    static let minimumPinPixels: Int = 6
    /// The edge margin of a usable view point, points.
    static let margin: Double = 20
    /// The least distance of a twist's touch-down from the projected ring centre, points (above the touch radius).
    static let twistClearance: Double = 30
    /// The most mesh vertices tried per part when resolving a view point.
    static let vertexLimit: Int = 400
    /// The moves of a synthetic twist or camera drag.
    static let dragMoves: Int = 6
    /// The step travel share of one twist move: 6 × 0.25 = 1.5 step travels (count clamped to +1).
    static let travelShare: Double = 0.25
    /// The pickable id of the pins part (contract `GradientLocksmithPicking.pinsID`).
    static let pinsID: Int = 200
    /// The accessibility id base of the pins (contract `GradientLocksmithPicking.pinElementBase`).
    static let pinElementBase: Int = 1000
    /// The highlight variant program classes (contract: 5 wheel, 6 pins, 7 belt).
    static let wheelVariant: Int = 5
    static let pinsVariant: Int = 6
    static let beltVariant: Int = 7
    /// The R03-G06-05 lit stills' SHA-256 (docs/apps/gradient-locksmith/stills-lit/ios27 and ios26, equal).
    static let pinnedLitStills: [String: String] = [
        "gl-001": "a9bfb68de0c57d800053328b1e394946e1dbb249b5d5a856f3f47adbf1061c68",
        "gl-021": "21a07e92eeee6ae1b0858d7e2b424c16aab106848f7420c1d885275701b1127f",
        "gl-041": "48b1e79ba440f7557e023291fc74c212009c6e55ea1f9e72f1ad80ab9e84473f",
        "gl-061": "0e4c10595cffdf598c567508922d67d20c930641e45377484d936a750063ac7d",
        "gl-081": "4953f37d09f32ef22f82105e493dbcfe32d32bc695fea1e0fb6cb6afa6e63b8a",
    ]

    /// The curriculum entry, level, start state, start snapshot and pickables of one case.
    struct Fixture {
        let entry: LockCurriculumEntry
        let level: GradientLocksmithLevel
        let state: GradientLocksmithState
        let snapshot: LockSceneSnapshot
        let pickables: [Pickable]
    }

    // MARK: - Seams (the only uses of the APIs drafted in parallel)

    /// A fresh input view (contract: `init(settings: .standard)`).
    static func newView() -> GradientLocksmithInputView {
        GradientLocksmithInputView()
    }

    /// Hands `fixture` to `view` (contract: `update(level:snapshot:state:tick:)`).
    static func update(_ view: GradientLocksmithInputView, _ fixture: Fixture, tick: Int? = nil) {
        view.update(level: fixture.level, snapshot: fixture.snapshot, state: fixture.state, tick: tick)
    }

    /// The view's controller (contract: `SceneInteractionView.driver`).
    static func controller(_ view: GradientLocksmithInputView) -> GradientLocksmithInteraction? {
        view.driver
    }

    /// The view's own element model (contract: `SceneInteractionView.elementModel()`).
    static func viewModel(_ view: GradientLocksmithInputView) -> [SceneElement] {
        view.elementModel()
    }

    /// The pure `time(now:)` output as the view delivers it: nil when the driver calls it quiet
    /// (`GradientLocksmithInteraction.isQuiet`) and the selection and pending turn are unchanged (the view sends
    /// nothing then; the quiet time filter of lift L9).
    static func pureTime(_ pure: inout GradientLocksmithInteraction, now: Double) -> LockInteractionOutput? {
        let selection: LockSelection? = pure.selection
        let pending: LockPendingTurn? = pure.pending
        let output: LockInteractionOutput = pure.time(now: now)
        if GradientLocksmithInteraction.isQuiet(output), output.selection == selection, output.pending == pending {
            return nil
        }
        return output
    }

    /// The lit drawing's highlight (contract: `setHighlight(_:gain:)`).
    static func highlight(_ drawing: GradientLocksmithLitDrawing, _ selection: LockSelection?,
                          gain: Double = LockInputSettings.standard.highlightGain) {
        drawing.setHighlight(selection, gain: gain)
    }

    /// The program class the shared drawing built for part (`kind`, `index`), nil when none is built.
    static func programClass(_ drawing: GradientLocksmithLitDrawing, _ kind: LockPartKind, _ index: Int) -> Int? {
        drawing.programClass(kind, index)
    }

    // MARK: - Helpers

    /// `id` at its start state, compiled at its start offsets and tier 0, with its pickables.
    static func fixture(_ id: String, curriculum: LockCurriculum) throws -> Fixture {
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(id, in: curriculum)
        let play: GradientLocksmithPlay = GradientLocksmithPlay(level: entry.level)
        let snapshot: LockSceneSnapshot = try GradientLocksmithLitStillTests.scene(entry, offsets: play.state.offsets,
                                                                                  tier: 0)
        return Fixture(entry: entry, level: entry.level, state: play.state, snapshot: snapshot,
                       pickables: GradientLocksmithPicking.pickables(snapshot))
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: GradientLocksmithInputView, log: LockOutputLog) {
        let log: LockOutputLog = LockOutputLog()
        let view: GradientLocksmithInputView = newView()
        view.frame = CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: LockInteractionOutput) in
            log.record(output)
        }
        update(view, fixture)
        return (view, log)
    }

    /// A fresh pure controller over `fixture` framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture, view: Vec2 = GradientLocksmithInputTests.viewport)
        -> GradientLocksmithInteraction {
        GradientLocksmithInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                                     aspect: view.x / view.y)
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [LockInteractionOutput]) -> [GradientLocksmithAction] {
        var out: [GradientLocksmithAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// Checks that the view and the pure controller agree on every output, the selection, the pending turn and the
    /// camera.
    static func expectParity(_ label: String, view: GradientLocksmithInputView, log: LockOutputLog,
                             pure: GradientLocksmithInteraction, pureOutputs: [LockInteractionOutput]) {
        #expect(actions(log.outputs) == actions(pureOutputs),
                "\(label): actions \(actions(log.outputs)) vs \(actions(pureOutputs))")
        #expect(log.outputs == pureOutputs, "\(label): outputs equal the pure controller's")
        let mine: GradientLocksmithInteraction? = controller(view)
        #expect(mine?.selection == pure.selection, "\(label): selection")
        #expect(mine?.pending == pure.pending, "\(label): pending turn")
        #expect(mine?.camera == pure.camera, "\(label): camera")
    }

    /// The view point of `world` at `camera` in `view`, or nil behind the camera.
    static func screen(_ world: Vec3, camera: OrbitCamera, view: Vec2) -> Vec2? {
        ScreenProjection.project(world, viewProjection: camera.viewProjection(aspect: view.x / view.y),
                                 viewport: view)?.point
    }

    /// Whether `point` lies at least `margin` inside `view`.
    static func inside(_ point: Vec2, view: Vec2) -> Bool {
        point.x > margin && point.x < view.x - margin && point.y > margin && point.y < view.y - margin
    }

    /// The pick of `point` at `camera` in `view` with the standard touch radius.
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera, view: Vec2) -> LockPick {
        GradientLocksmithPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                      level: fixture.level, touchRadius: LockInputSettings.standard.touchRadius)
    }

    /// The mesh vertices of pickable `id`, at most `vertexLimit`, evenly strided.
    static func points(of id: Int, in pickables: [Pickable]) -> [Vec3] {
        var all: [Vec3] = []
        for pickable in pickables where pickable.id == id {
            if case .mesh(let mesh) = pickable.shape { all = mesh.positions }
            break
        }
        guard all.count > vertexLimit else { return all }
        var out: [Vec3] = []
        let stride: Int = all.count / vertexLimit
        var i: Int = all.count / (2 * vertexLimit)
        while i < all.count && out.count < vertexLimit {
            out.append(all[i])
            i += stride
        }
        return out
    }

    /// A view point of pickable `id` that `GradientLocksmithPicking.pick` names as `wanted` at `camera` in `view`
    /// (with `twist`, at least `twistClearance` from its projected centre), or nil.
    static func partPoint(_ fixture: Fixture, id: Int, wanted: LockPick, camera: OrbitCamera,
                          view: Vec2 = GradientLocksmithInputTests.viewport, twist: RingTwist? = nil) -> Vec2? {
        for world in points(of: id, in: fixture.pickables) {
            guard let point = screen(world, camera: camera, view: view), inside(point, view: view) else { continue }
            if let twist, (point - twist.centre).length <= twistClearance { continue }
            if pick(fixture, point, camera: camera, view: view) == wanted { return point }
        }
        return nil
    }

    /// The first pin p and a view point that picks it at `camera` in `view`, or nil.
    static func pinPoint(_ fixture: Fixture, camera: OrbitCamera,
                         view: Vec2 = GradientLocksmithInputTests.viewport) -> (pin: Int, point: Vec2)? {
        for world in points(of: pinsID, in: fixture.pickables) {
            guard let point = screen(world, camera: camera, view: view), inside(point, view: view) else { continue }
            if case .pin(let pin) = pick(fixture, point, camera: camera, view: view) { return (pin, point) }
        }
        return nil
    }

    /// The first point of a coarse scan of `view` that picks nothing at `camera`, or nil.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = GradientLocksmithInputTests.viewport) -> Vec2? {
        let steps: Int = 8
        for row in 0...steps {
            for column in 0...steps {
                let point: Vec2 = Vec2(margin + (view.x - 2 * margin) * Double(column) / Double(steps),
                                       margin + (view.y - 2 * margin) * Double(row) / Double(steps))
                if pick(fixture, point, camera: camera, view: view) == .none { return point }
            }
        }
        return nil
    }

    /// The twist ring of free wheel `wheel` at `camera` in `view` (contract `GradientLocksmithPicking.twist`).
    static func twist(_ fixture: Fixture, wheel: Int, camera: OrbitCamera,
                      view: Vec2 = GradientLocksmithInputTests.viewport) -> RingTwist? {
        GradientLocksmithPicking.twist(wheel: wheel, level: fixture.level, viewport: view, camera: camera,
                                       minimumExtent: LockInputSettings.standard.touchRadius)
    }

    /// A one-pointer twist from `start`: `moves` moves of `arc` points each, tangential about `twist.centre` in the
    /// direction of positive travel, 1/60 s apart from `t0`, then up (no up when `release` is false).
    static func twistDrag(from start: Vec2, twist: RingTwist, arc: Double, moves: Int, t0: Double,
                          release: Bool = true) -> [PointerEvent] {
        var events: [PointerEvent] = [PointerEvent(id: 1, phase: .began, location: start, timestamp: t0)]
        var p: Vec2 = start
        for i in 1...moves {
            let rx: Double = p.x - twist.centre.x
            let ry: Double = p.y - twist.centre.y
            let length: Double = max((rx * rx + ry * ry).squareRoot(), 1e-9)
            var delta: Vec2 = Vec2(-ry / length * arc, rx / length * arc)
            if twist.travel(at: p, delta: delta) < 0 { delta = Vec2(-delta.x, -delta.y) }
            p = Vec2(p.x + delta.x, p.y + delta.y)
            events.append(PointerEvent(id: 1, phase: .moved, location: p, timestamp: t0 + Double(i) / 60))
        }
        if release {
            events.append(PointerEvent(id: 1, phase: .ended, location: p, timestamp: t0 + Double(moves + 1) / 60))
        }
        return events
    }

    /// A one-pointer straight drag from `start` to `end` in `moves` moves 1/60 s apart from `t0`, then up.
    static func drag(from start: Vec2, to end: Vec2, moves: Int, t0: Double) -> [PointerEvent] {
        var events: [PointerEvent] = [PointerEvent(id: 1, phase: .began, location: start, timestamp: t0)]
        for i in 1...moves {
            let f: Double = Double(i) / Double(moves)
            let p: Vec2 = Vec2(start.x + (end.x - start.x) * f, start.y + (end.y - start.y) * f)
            events.append(PointerEvent(id: 1, phase: .moved, location: p, timestamp: t0 + Double(i) / 60))
        }
        events.append(PointerEvent(id: 1, phase: .ended, location: end, timestamp: t0 + Double(moves + 1) / 60))
        return events
    }

    /// A tap at `point` at time `t0` (down, up 0.05 s later).
    static func tap(_ point: Vec2, t0: Double) -> [PointerEvent] {
        [PointerEvent(id: 1, phase: .began, location: point, timestamp: t0),
         PointerEvent(id: 1, phase: .ended, location: point, timestamp: t0 + 0.05)]
    }

    /// The view's object elements (UIKit elements whose identifier is scene-object-<id>), by id.
    static func elements(_ view: GradientLocksmithInputView) -> [Int: UIAccessibilityElement] {
        var out: [Int: UIAccessibilityElement] = [:]
        let prefix: String = "scene-object-"
        for item in view.accessibilityElements ?? [] {
            guard let element = item as? UIAccessibilityElement,
                  let identifier = element.accessibilityIdentifier, identifier.hasPrefix(prefix),
                  let id = Int(identifier.dropFirst(prefix.count)) else { continue }
            out[id] = element
        }
        return out
    }

    /// The names of the view's container custom actions.
    static func containerNames(_ view: GradientLocksmithInputView) -> [String] {
        var names: [String] = []
        for action in view.accessibilityCustomActions ?? [] { names.append(action.name) }
        return names
    }

    /// Runs the custom action `name` of `element`; whether it was found.
    @discardableResult
    static func runAction(_ name: String, of element: UIAccessibilityElement?) -> Bool {
        for action in element?.accessibilityCustomActions ?? [] where action.name == name {
            if let handler = action.actionHandler { _ = handler(action) }
            return true
        }
        return false
    }

    /// `"<input>#<modifier raw value>"` of a key.
    static func keyName(_ input: String, _ flags: UIKeyModifierFlags) -> String {
        "\(input.debugDescription)#\(flags.rawValue)"
    }

    /// Research D7's key table spelled with the UIKit constants: 14 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            (UIKeyCommand.inputUpArrow, []), (UIKeyCommand.inputDownArrow, []), ("\t", []), ("\t", .shift),
            ("p", []), ("p", .shift), (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []),
            (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand), ("r", .command), (" ", []),
            ("0", []),
        ]
        var out: Set<String> = []
        for (input, flags) in table { out.insert(keyName(input, flags)) }
        return out
    }

    /// The command of a UIKit key command made from the input map's table (the shared `SceneKeyCommands`).
    static func command(of key: UIKeyCommand) -> LockKeyCommand? {
        SceneKeyCommands.command(of: key, in: GradientLocksmithInputMap.bindings)
    }

    /// The view's key command of `command`, or nil.
    static func key(for command: LockKeyCommand, in keys: [UIKeyCommand]) -> UIKeyCommand? {
        for key in keys where Self.command(of: key) == command { return key }
        return nil
    }

    /// The name of a command's kind (13 kinds, research D7).
    static func kindName(_ command: LockKeyCommand) -> String {
        switch command {
        case .selectOutward: return "selectOutward"
        case .selectInward: return "selectInward"
        case .nextFree: return "nextFree"
        case .previousFree: return "previousFree"
        case .nextPin: return "nextPin"
        case .previousPin: return "previousPin"
        case .turn: return "turn"
        case .clearSelection: return "clearSelection"
        case .undo: return "undo"
        case .redo: return "redo"
        case .restart: return "restart"
        case .check: return "check"
        case .resetView: return "resetView"
        }
    }

    /// The expected traits of control `control` of `level` (research D7): a wheel is adjustable, a pin static text.
    static func expectedTraits(_ control: ObjectControl, level: GradientLocksmithLevel) -> UIAccessibilityTraits {
        control.id >= 0 && control.id < level.wheels.count ? .adjustable : .staticText
    }

    // MARK: Still helpers

    /// The PNG of `image`, its probe line and, when `folder` is set, the file <name>.png there.
    static func publish(_ image: StillImage, name: String, folder: String?) throws {
        let hex: String = try StillProbe.record(image, id: name, folder: folder)
        print("PROBE input-still \(name) sha256=\(hex)")
    }

    /// The measured pixel indices of `own` at `size` under `matrix`: covered by `own` and by none of `others`,
    /// eroded by 1 px.
    static func exclusivePixels(_ own: [Mesh], others: [Mesh], matrix: Mat4, size: Int) -> [Int] {
        guard !own.isEmpty else { return [] }
        let mine: ProjectedCoverage = ProjectedCoverage.mask(own, viewProjection: matrix, size: size)
        let rest: ProjectedCoverage = ProjectedCoverage.mask(others, viewProjection: matrix, size: size)
        let count: Int = size * size
        var cells: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count { cells[p] = mine.cells[p] && !rest.cells[p] }
        let eroded: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
        var out: [Int] = []
        for p in 0..<count where eroded.cells[p] { out.append(p) }
        return out
    }

    /// The measured pixels of the coded part (`kind`, `index`), every other part excluded.
    static func partPixels(_ snapshot: LockSceneSnapshot, coded: [LockScenePart], kind: LockPartKind, index: Int,
                           size: Int) -> [Int] {
        var own: [Mesh] = []
        var others: [Mesh] = []
        for part in coded {
            if part.kind == kind && part.index == index { own.append(part.mesh) } else { others.append(part.mesh) }
        }
        return exclusivePixels(own, others: others, matrix: GradientLocksmithLitStillTests.viewProjection(snapshot),
                               size: size)
    }

    /// The measured pixels of pin `pin`: the code-(pin + 1) triangles of the coded pins part, every other pin's
    /// triangles and every other part excluded except the wheels' glass blocks. A pin stands on a wheel, so its cells
    /// over glass count (as in the lit still test's dim-peg rule); excluding the glass left gl-001 and gl-081 with no
    /// measurable pin.
    static func pinPixels(_ snapshot: LockSceneSnapshot, coded: [LockScenePart], pin: Int, size: Int) -> [Int] {
        var own: [Mesh] = []
        var others: [Mesh] = []
        for part in coded {
            if part.kind == .wheel {
                let byCode: [Int: [Int]] = GradientLocksmithLitStillTests.codeTriangles(part.mesh,
                                                                                        scale: LockPartCodes.wheelScale)
                for (code, triangles) in byCode where code == 0 {
                    others.append(GradientLocksmithLitStillTests.subMesh(part.mesh, triangles: triangles))
                }
                continue
            }
            guard part.kind == .pins else {
                others.append(part.mesh)
                continue
            }
            let byCode: [Int: [Int]] = GradientLocksmithLitStillTests.codeTriangles(part.mesh,
                                                                                    scale: LockPartCodes.pinScale)
            for (code, triangles) in byCode {
                let mesh: Mesh = GradientLocksmithLitStillTests.subMesh(part.mesh, triangles: triangles)
                if code == pin + 1 { own.append(mesh) } else { others.append(mesh) }
            }
        }
        return exclusivePixels(own, others: others, matrix: GradientLocksmithLitStillTests.viewProjection(snapshot),
                               size: size)
    }

    /// The mean sRGB-encoded luminance (Rec. 709 weights on the encoded channels) of `pixels` in `image`.
    static func encodedLuminance(_ image: StillImage, pixels: [Int]) -> Double {
        var sum: Double = 0
        var count: Int = 0
        for p in pixels {
            let o: Int = p * 4
            guard o + 2 < image.rgba.count else { continue }
            let r: Double = Double(image.rgba[o]) / 255
            let g: Double = Double(image.rgba[o + 1]) / 255
            let b: Double = Double(image.rgba[o + 2]) / 255
            sum += 0.2126 * r + 0.7152 * g + 0.0722 * b
            count += 1
        }
        return count == 0 ? 0 : sum / Double(count)
    }

    /// The number of `pixels` whose RGBA bytes differ between `a` and `b`.
    static func changedPixels(_ a: StillImage, _ b: StillImage, pixels: [Int]) -> Int {
        var changed: Int = 0
        for p in pixels {
            let o: Int = p * 4
            guard o + 3 < a.rgba.count, o + 3 < b.rgba.count else { continue }
            for c in 0..<4 where a.rgba[o + c] != b.rgba[o + c] {
                changed += 1
                break
            }
        }
        return changed
    }

    /// The printed value of an optional reading.
    static func format(_ value: Double?) -> String {
        guard let value else { return "nil" }
        return String(format: "%.4f", value)
    }

    // MARK: - Input view (FR-007 … 010; SC-001, SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        for id in Self.inputIDs {
            try Self.checkInputView(try Self.fixture(id, curriculum: curriculum))
        }
    }

    /// The input-view checks of the file header on `fixture`.
    static func checkInputView(_ fixture: Fixture) throws {
        let level: GradientLocksmithLevel = fixture.level
        let state: GradientLocksmithState = fixture.state
        let id: String = level.id
        let tick: Int = state.lastTick
        let free: [Int] = level.freeWheels
        var stuck: [Int] = []
        for wheel in 0..<level.wheels.count where level.wheels[wheel].kind != .free { stuck.append(wheel) }
        #expect(!free.isEmpty && !level.pins.isEmpty, "\(id): free wheels and pins")
        guard let firstFree = free.first, !level.pins.isEmpty else { return }

        // Update: the view stamps the state's last tick, or the tick it is given.
        let stamped: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
        #expect(stamped.view.tick == tick, "\(id): the view stamps the state's last tick")
        update(stamped.view, fixture, tick: tick + 7)
        #expect(stamped.view.tick == tick + 7, "\(id): the view stamps the given tick")
        #expect(controller(stamped.view) != nil, "\(id): the view made its interaction on update")

        // Key commands: the table in order, titles, routing, and every kind through its key equals the pure path.
        let keyed: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        let bindings: [SceneKeyBinding<LockKeyCommand>] = GradientLocksmithInputMap.bindings
        #expect(bindings.count == keyRows, "the key table has \(keyRows) rows: \(bindings.count)")
        #expect(commands.count == bindings.count, "\(id): key commands \(commands.count)")
        var keys: Set<String> = []
        var titles: Set<String> = []
        var kinds: Set<String> = []
        for (row, command) in commands.enumerated() {
            keys.insert(keyName(command.input ?? "", command.modifierFlags))
            titles.insert(command.title)
            #expect(!command.title.isEmpty, "row \(row): a discoverability title")
            guard row < bindings.count else { continue }
            let binding: SceneKeyBinding<LockKeyCommand> = bindings[row]
            kinds.insert(kindName(binding.command))
            let want: String = keyName(binding.input, SceneKeyCommands.modifierFlags(binding.modifiers))
            #expect(keyName(command.input ?? "", command.modifierFlags) == want, "row \(row): key \(want)")
            #expect(Self.command(of: command) == binding.command, "row \(row): the key routes to its command")
            #expect(GradientLocksmithInputMap.command(input: binding.input, modifiers: binding.modifiers)
                    == binding.command, "row \(row): the input map routes its own row")
        }
        #expect(keys.count == commands.count, "every key command is unique")
        #expect(keys == expectedKeys(), "key table: \(keys.sorted())")
        #expect(titles.count == keyRows, "\(titles.count) distinct titles")
        #expect(kinds.count == keyKinds, "\(keyKinds) command kinds: \(kinds.sorted())")
        let sequence: [LockKeyCommand] = [
            .selectOutward, .selectInward, .nextFree, .turn(1), .turn(-1), .previousFree, .nextPin, .previousPin,
            .clearSelection, .nextFree, .turn(1), .undo, .redo, .restart, .check, .resetView,
        ]
        var pureKeys: GradientLocksmithInteraction = makePure(fixture)
        var pureKeyOutputs: [LockInteractionOutput] = []
        var unbound: [LockKeyCommand] = []
        var usedKinds: Set<String> = []
        for command in sequence {
            guard let key = Self.key(for: command, in: commands), let routed = Self.command(of: key) else {
                unbound.append(command)
                continue
            }
            usedKinds.insert(kindName(routed))
            keyed.view.perform(routed)
            pureKeyOutputs.append(pureKeys.command(command, state: state, tick: tick))
        }
        #expect(unbound.isEmpty, "\(id): every command of the sequence has a key: \(unbound)")
        #expect(usedKinds.count == keyKinds, "\(id): the sequence uses all \(keyKinds) kinds: \(usedKinds.sorted())")
        #expect(!actions(pureKeyOutputs).isEmpty, "\(id): the key sequence sends actions")
        expectParity("\(id) keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per wheel and pin, labelled, valued, traited and framed.
        let fresh: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
        guard let interaction = controller(fresh.view) else {
            Issue.record("\(id): the view made no interaction on update")
            return
        }
        let authored: OrbitCamera = interaction.camera
        let controls: [ObjectControl] = GradientLocksmithInputMap.controls(level: level, state: state)
        let wanted: Int = level.wheels.count + level.pins.count
        #expect(controls.count == wanted, "\(id): \(controls.count) controls, \(wanted) expected")
        var ids: Set<Int> = []
        for control in controls { ids.insert(control.id) }
        var expectedIDs: Set<Int> = []
        for wheel in 0..<level.wheels.count { expectedIDs.insert(wheel) }
        for pin in 0..<level.pins.count { expectedIDs.insert(pinElementBase + pin) }
        #expect(ids == expectedIDs, "\(id): control ids \(ids.sorted())")
        let before: [Int: UIAccessibilityElement] = elements(fresh.view)
        let model: [SceneElement] = viewModel(fresh.view)
        var visibleIDs: Set<Int> = []
        for entry in model where !entry.isHidden { visibleIDs.insert(entry.id) }
        #expect(Set(before.keys) == visibleIDs, "\(id): one UIKit element per visible model entry")
        for wheel in 0..<level.wheels.count {
            #expect(visibleIDs.contains(wheel), "\(id): wheel \(wheel + 1) is visible at the authored view")
        }
        #expect(!containerNames(fresh.view).contains(SceneAccessibility.resetViewName), "\(id): no Reset view action")
        for control in controls {
            guard let element = before[control.id] else {
                if visibleIDs.contains(control.id) {
                    Issue.record("\(id): control \(control.id) (\(control.label)) has no element")
                }
                continue
            }
            let label: String = element.accessibilityLabel ?? ""
            #expect(label == control.label, "\(id): element \(control.id) label \(label) vs \(control.label)")
            #expect((element.accessibilityValue ?? "") == control.value, "\(id): \(label): value")
            let traits: UIAccessibilityTraits = expectedTraits(control, level: level)
            #expect(element.accessibilityTraits.contains(traits), "\(id): \(label): traits")
            if traits == .staticText {
                #expect(!element.accessibilityTraits.contains(.button), "\(id): \(label): static, not a button")
            }
            var names: [String] = []
            for action in element.accessibilityCustomActions ?? [] { names.append(action.name) }
            #expect(names == control.actions, "\(id): \(label): actions \(names) vs \(control.actions)")
            let frame: CGRect = element.accessibilityFrameInContainerSpace
            for want in model where want.id == control.id && !want.isHidden {
                let f: SceneFrame = want.frame
                let holds: Bool = Double(frame.minX) <= f.x + frameTolerance
                    && Double(frame.minY) <= f.y + frameTolerance
                    && Double(frame.maxX) >= f.x + f.width - frameTolerance
                    && Double(frame.maxY) >= f.y + f.height - frameTolerance
                #expect(holds, "\(id): \(label): element \(frame) holds the model frame \(f)")
                #expect(Double(frame.width) >= touchTarget - frameTolerance
                        && Double(frame.height) >= touchTarget - frameTolerance,
                        "\(id): \(label): frame \(frame) is at least the touch target")
            }
        }

        // Element actions: the UIKit element and the view entry give the pure accessibility outputs.
        var accessCases: [(name: String, control: Int, steps: [ControlAction])] = [
            ("free wheel step", firstFree, [.increment, .decrement, .increment]),
            ("pin", pinElementBase, [.activate]),
        ]
        if let other = stuck.first { accessCases.append(("fixed or geared wheel", other, [.increment])) }
        for control in controls where control.id == firstFree {
            for name in control.actions { accessCases.append(("action \(name)", firstFree, [.named(name)])) }
        }
        for access in accessCases {
            let byElement: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
            let byEntry: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
            var pure: GradientLocksmithInteraction = makePure(fixture)
            var pureOutputs: [LockInteractionOutput] = []
            for step in access.steps {
                let element: UIAccessibilityElement? = elements(byElement.view)[access.control]
                #expect(element != nil, "\(id) \(access.name): element \(access.control)")
                switch step {
                case .increment: element?.accessibilityIncrement()
                case .decrement: element?.accessibilityDecrement()
                case .activate: _ = element?.accessibilityActivate()
                case .named(let name): #expect(runAction(name, of: element), "\(id) \(access.name): offers \(name)")
                case .resetView: break
                }
                byEntry.view.performAccessibility(id: access.control, action: step)
                pureOutputs.append(pure.accessibility(step, control: access.control, state: state, tick: tick))
            }
            expectParity("\(id) accessibility \(access.name) element", view: byElement.view, log: byElement.log,
                         pure: pure, pureOutputs: pureOutputs)
            expectParity("\(id) accessibility \(access.name) entry", view: byEntry.view, log: byEntry.log,
                         pure: pure, pureOutputs: pureOutputs)
            if access.name == "free wheel step" {
                #expect(actions(pureOutputs).count == access.steps.count,
                        "\(id): each step of a free wheel turns it: \(actions(pureOutputs))")
            }
            if access.name == "fixed or geared wheel" {
                #expect(actions(pureOutputs).isEmpty, "\(id): a fixed or geared wheel does not turn")
            }
        }

        // A tap on the first wheel a view point picks: selected once the double-tap window ran out.
        var tapped: String = "none"
        var wheelTap: (wheel: Int, point: Vec2)? = nil
        for wheel in 0..<level.wheels.count where wheelTap == nil {
            if let point = partPoint(fixture, id: wheel, wanted: .wheel(wheel), camera: authored) {
                wheelTap = (wheel, point)
            }
        }
        #expect(wheelTap != nil, "\(id): a view point picks a wheel")
        if let wheelTap {
            let view: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
            var pure: GradientLocksmithInteraction = makePure(fixture)
            var pureOutputs: [LockInteractionOutput] = []
            for event in tap(wheelTap.point, t0: 1) {
                view.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            view.view.time(now: 3)
            if let timed = pureTime(&pure, now: 3) { pureOutputs.append(timed) }
            #expect(pure.selection == .wheel(wheelTap.wheel), "\(id): the tap selects wheel \(wheelTap.wheel + 1)")
            #expect(actions(pureOutputs).isEmpty, "\(id): a tap sends no action")
            expectParity("\(id) wheel tap", view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            tapped = "wheel\(wheelTap.wheel)"
        }

        // A tap on the first pin a view point picks.
        var pinned: String = "none"
        let pinTap: (pin: Int, point: Vec2)? = pinPoint(fixture, camera: authored)
        #expect(pinTap != nil, "\(id): a view point picks a pin")
        if let pinTap {
            let view: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
            var pure: GradientLocksmithInteraction = makePure(fixture)
            var pureOutputs: [LockInteractionOutput] = []
            for event in tap(pinTap.point, t0: 1) {
                view.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            view.view.time(now: 3)
            if let timed = pureTime(&pure, now: 3) { pureOutputs.append(timed) }
            #expect(pure.selection == .pin(pinTap.pin), "\(id): the tap selects pin \(pinTap.pin + 1)")
            #expect(actions(pureOutputs).isEmpty, "\(id): a pin tap sends no action")
            expectParity("\(id) pin tap", view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            pinned = "pin\(pinTap.pin)"
        }

        // A twist of 1.5 step travels on the first free wheel: pending (w, +1) and its preview, then one turn; the
        // same twist cancelled before release sends nothing.
        var twisted: String = "none"
        let ring: RingTwist? = twist(fixture, wheel: firstFree, camera: authored)
        var start: Vec2? = nil
        if let ring {
            start = partPoint(fixture, id: firstFree, wanted: .wheel(firstFree), camera: authored, twist: ring)
        }
        #expect(ring != nil && start != nil, "\(id): a usable view point on free wheel \(firstFree + 1)")
        if let ring, let start {
            let arc: Double = LockInputSettings.standard.stepTravel * travelShare
            let expected: LockOffsets = GradientLocksmithLock.turned(level, offsets: state.offsets, wheel: firstFree,
                                                                     by: 1)
            for cancelled in [false, true] {
                let view: (view: GradientLocksmithInputView, log: LockOutputLog) = makeView(fixture)
                var pure: GradientLocksmithInteraction = makePure(fixture)
                var pureOutputs: [LockInteractionOutput] = []
                let events: [PointerEvent] = twistDrag(from: start, twist: ring, arc: arc, moves: dragMoves, t0: 10,
                                                       release: !cancelled)
                for (i, event) in events.enumerated() {
                    view.view.send(event)
                    pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot,
                                                   state: state, tick: tick))
                    if i == dragMoves {
                        #expect(pure.pending?.wheel == firstFree && pure.pending?.count == 1,
                                "\(id): the twist is pending (\(firstFree), +1): \(String(describing: pure.pending))")
                        #expect(pure.previewOffsets(state) == expected, "\(id): the twist previews the turn")
                        #expect(controller(view.view)?.previewOffsets(state) == expected, "\(id): the view previews")
                    }
                }
                let label: String = cancelled ? "\(id) cancelled twist" : "\(id) twist"
                if cancelled {
                    view.view.cancelGesture()
                    pureOutputs.append(pure.cancel())
                    #expect(actions(pureOutputs).isEmpty, "\(label): no action")
                    #expect(pure.pending == nil, "\(label): nothing pending")
                } else {
                    let sent: [GradientLocksmithAction] = actions(pureOutputs)
                    let control: String = GradientLocksmithAction.controlID(wheel: firstFree)
                    let turn: GradientLocksmithAction = .turn(wheel: firstFree, direction: 1, control: control,
                                                              tick: tick)
                    #expect(sent == [turn], "\(label): one turn: \(sent)")
                    #expect(pure.pending == nil, "\(label): nothing pending after release")
                    twisted = "turn\(firstFree)+1x\(sent.count)"
                }
                expectParity(label, view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            }
        }

        // A camera drag on empty space moves the camera and offers "Reset view"; reset returns the authored view.
        var reset: Bool = false
        let empty: Vec2? = emptyPoint(fixture, camera: authored)
        #expect(empty != nil, "\(id): a point of the view picks nothing")
        if let empty {
            let dx: Double = empty.x < viewport.x / 2 ? 120 : -120
            var pure: GradientLocksmithInteraction = makePure(fixture)
            var pureOutputs: [LockInteractionOutput] = []
            let events: [PointerEvent] = drag(from: empty, to: Vec2(empty.x + dx, empty.y), moves: dragMoves, t0: 20)
            let logged: Int = fresh.log.outputs.count
            for event in events {
                fresh.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            #expect(actions(pureOutputs).isEmpty, "\(id): a camera drag gives no action")
            #expect(Array(fresh.log.outputs.dropFirst(logged)) == pureOutputs, "\(id): camera drag outputs")
            #expect(controller(fresh.view)?.camera == pure.camera, "\(id): camera drag: camera")
            #expect(pure.camera != authored, "\(id): the camera drag moved the camera")
            reset = containerNames(fresh.view).contains(SceneAccessibility.resetViewName)
            #expect(reset, "\(id): Reset view after a camera drag")
            #expect(!elements(fresh.view).isEmpty, "\(id): the elements stay after a camera drag")
            var resetAction: UIAccessibilityCustomAction? = nil
            for action in fresh.view.accessibilityCustomActions ?? []
                where action.name == SceneAccessibility.resetViewName {
                resetAction = action
            }
            if let resetAction, let handler = resetAction.actionHandler { _ = handler(resetAction) }
            _ = pure.command(.resetView, state: state, tick: tick)
            #expect(controller(fresh.view)?.camera == pure.camera, "\(id): Reset view: camera")
            #expect(pure.camera == authored, "\(id): Reset view returns the authored view")
            #expect(!containerNames(fresh.view).contains(SceneAccessibility.resetViewName),
                    "\(id): no Reset view once the camera is back")
        }
        print("PROBE input-view \(id) keys=\(commands.count) elements=\(before.count) wheels=\(level.wheels.count) "
              + "pins=\(level.pins.count) tap=\(tapped) pin=\(pinned) twist=\(twisted) reset=\(reset)")
    }

    // MARK: - Fallback (spec edge case "Lit drawing fell back to unlit")

    @Test func highlightOnTheFallbackChangesNothing() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry("gl-021", in: curriculum)
        let drawing: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(entry)
        drawing.failSetupForTesting = true
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = GradientLocksmithLitStillTests.workSize
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.highlight(drawing, .wheel(0))
        let wheel: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.highlight(drawing, .pin(0))
        let pin: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason != nil, "the forced failure falls back")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(StillProbe.litPixels(plain) > 0, "the Lambert fallback draws the scene")
        #expect(wheel == plain, "a wheel highlight on the fallback changes nothing")
        #expect(pin == plain, "a pin highlight on the fallback changes nothing")
        GradientLocksmithLitStillTests.finish(host, "fallback highlight")
    }

    // MARK: - Selection stills (FR-006, FR-012; SC-007, SC-008)

    @Test func selectionStills() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let look: LockLook = try GradientLocksmithLitStillTests.look(0)
        let gain: Double = LockInputSettings.standard.highlightGain
        let still: Vec2 = Vec2(Double(Self.size), Double(Self.size))
        let size: Int = Self.size
        for id in Self.stillIDs {
            let fixture: Fixture = try Self.fixture(id, curriculum: curriculum)
            let level: GradientLocksmithLevel = fixture.level
            let state: GradientLocksmithState = fixture.state
            let start: LockOffsets = state.offsets
            let snapshot: LockSceneSnapshot = fixture.snapshot
            let coded: [LockScenePart] = GradientLocksmithLitStillTests.coded(snapshot, level: level)
            let held: [Bool] = LockPinUniforms(level: level, offsets: start).held

            // The measured parts: the first wheel that shows, the first pin that shows (unheld first), the first
            // geared wheel's belt that shows.
            var wheelPixels: [Int: [Int]] = [:]
            for wheel in 0..<level.wheels.count {
                wheelPixels[wheel] = Self.partPixels(snapshot, coded: coded, kind: .wheel, index: wheel, size: size)
            }
            var wheel: Int? = nil
            for w in 0..<level.wheels.count where wheel == nil {
                if (wheelPixels[w] ?? []).count >= Self.minimumPartPixels { wheel = w }
            }
            var allPinPixels: [Int: [Int]] = [:]
            for p in 0..<level.pins.count {
                allPinPixels[p] = Self.pinPixels(snapshot, coded: coded, pin: p, size: size)
            }
            var pin: Int? = nil
            for wantHeld in [false, true] {
                for p in 0..<level.pins.count where pin == nil && p < held.count && held[p] == wantHeld {
                    if (allPinPixels[p] ?? []).count >= Self.minimumPinPixels { pin = p }
                }
            }
            var belt: Int? = nil
            var beltPixels: [Int] = []
            for g in 0..<level.wheels.count where belt == nil && level.wheels[g].kind == .geared {
                let pixels: [Int] = Self.partPixels(snapshot, coded: coded, kind: .belt, index: g, size: size)
                if pixels.count >= Self.minimumPartPixels {
                    belt = g
                    beltPixels = pixels
                }
            }
            guard let wheel, let pin, let twistWheel = level.freeWheels.first else {
                let missing: String = "\(id): wheel \(String(describing: wheel)), pin \(String(describing: pin)), "
                    + "free wheels \(level.freeWheels)"
                Issue.record(Comment(rawValue: missing))
                continue
            }
            let preview: LockOffsets = GradientLocksmithLock.turned(level, offsets: start, wheel: twistWheel, by: 1)

            // The pure controller twisting the free wheel at the still's viewport previews `preview`.
            var pure: GradientLocksmithInteraction = Self.makePure(fixture, view: still)
            let camera: OrbitCamera = pure.camera
            if let ring = Self.twist(fixture, wheel: twistWheel, camera: camera, view: still),
               let from = Self.partPoint(fixture, id: twistWheel, wanted: .wheel(twistWheel), camera: camera,
                                         view: still, twist: ring) {
                let arc: Double = LockInputSettings.standard.stepTravel * Self.travelShare
                for event in Self.twistDrag(from: from, twist: ring, arc: arc, moves: Self.dragMoves, t0: 1,
                                            release: false) {
                    _ = pure.handle(event, viewport: still, snapshot: snapshot, state: state, tick: state.lastTick)
                }
                #expect(pure.previewOffsets(state) == preview, "\(id): the twist previews +1 on \(twistWheel + 1)")
                _ = pure.cancel()
            } else {
                Issue.record("\(id): no usable view point of free wheel \(twistWheel + 1) at \(Self.size) px")
            }

            // (1) The lit drawing alone: plain, wheel, pin, belt, cleared.
            let drawing: GradientLocksmithLitDrawing = GradientLocksmithLitDrawing(level: level, offsets: start,
                                                                                   look: look)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let codings: Int = drawing.codings
            let builds: Int = drawing.programBuilds
            Self.highlight(drawing, .wheel(wheel), gain: gain)
            let litWheel: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let wheelClass: Int? = Self.programClass(drawing, .wheel, wheel)
            Self.highlight(drawing, .pin(pin), gain: gain)
            let litPin: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let pinsClass: Int? = Self.programClass(drawing, .pins, 0)
            var litBelt: StillImage? = nil
            var beltClass: Int? = nil
            if let belt {
                Self.highlight(drawing, .wheel(belt), gain: gain)
                litBelt = try host.renderOffscreen(width: size, height: size, time: 0)
                beltClass = Self.programClass(drawing, .belt, belt)
            }
            Self.highlight(drawing, nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(drawing.codings == codings, "\(id): no mesh recoded by the highlight (\(drawing.codings))")
            let variants: Int = drawing.programBuilds - builds
            #expect(variants >= 2 && variants <= 3, "\(id): \(variants) variant programs built (2 or 3)")
            print("PROBE highlight-rebuild \(id) codings=\(drawing.codings - codings) variant-programs=\(variants)")
            #expect(wheelClass == Self.wheelVariant, "\(id): the wheel's variant class")
            #expect(pinsClass == Self.pinsVariant, "\(id): the pins' variant class")
            if belt != nil { #expect(beltClass == Self.beltVariant, "\(id): the belt's variant class") }
            for part in snapshot.parts {
                let built: Int? = Self.programClass(drawing, part.kind, part.index)
                #expect(built == GradientLocksmithShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is back in its base class: \(String(describing: built))")
            }
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(cleared == plain, "\(id): clearing the highlight restores the plain frame")

            // The rises (SC-007) and the untouched neighbours on the lit drawing alone.
            let ownWheel: [Int] = wheelPixels[wheel] ?? []
            let ownPin: [Int] = allPinPixels[pin] ?? []
            let wheelRise: Double = Self.encodedLuminance(litWheel, pixels: ownWheel)
                - Self.encodedLuminance(plain, pixels: ownWheel)
            let pinRise: Double = Self.encodedLuminance(litPin, pixels: ownPin)
                - Self.encodedLuminance(plain, pixels: ownPin)
            var otherWheelsChanged: Int = 0
            for w in 0..<level.wheels.count where w != wheel {
                otherWheelsChanged += Self.changedPixels(plain, litWheel, pixels: wheelPixels[w] ?? [])
            }
            var otherPinsChanged: Int = 0
            for p in 0..<level.pins.count where p != pin {
                otherPinsChanged += Self.changedPixels(plain, litPin, pixels: allPinPixels[p] ?? [])
            }
            var beltRise: Double? = nil
            if let litBelt {
                beltRise = Self.encodedLuminance(litBelt, pixels: beltPixels)
                    - Self.encodedLuminance(plain, pixels: beltPixels)
            }
            let pinHeld: Bool = pin < held.count && held[pin]
            print("PROBE input-selection \(id) wheel=\(wheel) px=\(ownWheel.count) rise=\(Self.format(wheelRise)) "
                  + "others-changed=\(otherWheelsChanged) pin=\(pin) held=\(pinHeld) px=\(ownPin.count) "
                  + "rise=\(Self.format(pinRise)) others-changed=\(otherPinsChanged) "
                  + "belt=\(belt.map { String($0) } ?? "none") rise=\(Self.format(beltRise)) preview=\(twistWheel)")
            #expect(wheelRise >= Self.luminanceRise, "\(id): wheel encoded luminance rose by \(wheelRise)")
            #expect(otherWheelsChanged == 0, "\(id): \(otherWheelsChanged) pixels of other wheels changed")
            if pinHeld {
                #expect(pinRise > 0, "\(id): the held pin brightens: \(pinRise)")
            } else {
                #expect(pinRise >= Self.luminanceRise, "\(id): pin encoded luminance rose by \(pinRise)")
            }
            #expect(otherPinsChanged == 0, "\(id): \(otherPinsChanged) pixels of other pins changed (the code gate)")
            if let beltRise { #expect(beltRise > 0, "\(id): the selected geared wheel's belt brightens: \(beltRise)") }

            // (2) The presentation with the glow: the three stills.
            let shown: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(fixture.entry,
                                                                                               offsets: start)
            shown.setBeat(0)
            let scene: EffectScene = try GradientLocksmithLitStillTests.glowing(shown, tier: 0)
            host.replaceScene(scene)
            let noneStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, .wheel(wheel), gain: gain)
            let wheelStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, .pin(pin), gain: gain)
            let pinStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, .wheel(twistWheel), gain: gain)
            let selectedStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.update(offsets: preview)
            let previewStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(shown.sceneReason == nil, "\(id): \(shown.sceneReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            GradientLocksmithLitStillTests.finish(host, id)

            #expect(wheelStill != noneStill, "\(id): the wheel highlight changes the presented frame")
            #expect(pinStill != noneStill, "\(id): the pin highlight changes the presented frame")
            #expect(previewStill != selectedStill, "\(id): the preview changes the presented frame")
            try Self.publish(wheelStill, name: "\(id)-wheel", folder: folder)
            try Self.publish(pinStill, name: "\(id)-pin", folder: folder)
            try Self.publish(previewStill, name: "\(id)-preview", folder: folder)
        }
    }

    // MARK: - The R03-G06-05 lit stills with nothing selected (SC-007)

    @Test func unselectedLitStillsAreUnchanged() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let gain: Double = LockInputSettings.standard.highlightGain
        let size: Int = GradientLocksmithLitStillTests.size
        for id in GradientLocksmithLitStillTests.stillIDs {
            let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(id, in: curriculum)
            // As GradientLocksmithLitStillTests.measure draws the stored still: the plain drawing first, then the
            // glowing presentation on the same host.
            let plain: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(entry)
            plain.setBeat(0)
            let host: RenderHost = try RenderHost(scene: plain)
            _ = try host.renderOffscreen(width: size, height: size, time: 0)
            let reference: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(entry)
            reference.setBeat(0)
            host.replaceScene(try GradientLocksmithLitStillTests.glowing(reference, tier: 0))
            let never: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)

            let shown: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(entry)
            shown.setBeat(0)
            let scene: EffectScene = try GradientLocksmithLitStillTests.glowing(shown, tier: 0)
            host.replaceScene(scene)
            Self.highlight(shown, .wheel(0), gain: gain)
            let wheel: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, .pin(0), gain: gain)
            let pin: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            for part in shown.snapshot?.parts ?? [] {
                let built: Int? = Self.programClass(shown, part.kind, part.index)
                #expect(built == GradientLocksmithShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is in its base class after clearing")
            }
            Self.highlight(shown, .wheel(0), gain: 0)
            let zeroGain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(scene.lastError == nil && host.lastError == nil, "\(id): the host keeps presenting")
            GradientLocksmithLitStillTests.finish(host, id)

            #expect(wheel != never, "\(id): the wheel highlight shows before it is cleared")
            #expect(pin != never, "\(id): the pin highlight shows before it is cleared")
            #expect(cleared == never, "\(id): a cleared highlight draws the never-selected frame")
            #expect(zeroGain == never, "\(id): gain 0 highlights nothing")
            let hex: String = try StillProbe.record(cleared, id: id, folder: nil)
            let pinnedHex: String = Self.pinnedLitStills[id] ?? ""
            print("PROBE input-unselected \(id) sha256=\(hex) equal=\(hex == pinnedHex)")
            #expect(hex == pinnedHex, "\(id): the unselected still is the R03-G06-05 lit still")
        }
    }
}
#endif
