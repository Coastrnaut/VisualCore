// HarmonicArchipelagoInputTests — feature R03-G04-06 T-R03G0406-022 (agent F) (FR-R03G0406-005, 006, 007, 008, 010,
// 012; SC-R03G0406-004, 007, 008; US4; research D5, D6; data-model.md §ArchipelagoKeyCommand, §Accessibility
// elements; contracts/interaction.md). The iOS bridge of the pure controller and the selected and previewed frames:
//   - inputViewMatchesThePureController (FR-007, FR-008; SC-004): `HarmonicArchipelagoInputView` over ha-001 (one
//     adjustable island, one fixed island, one bridge) and ha-041 (two adjustable islands, two fixed, three bridges)
//     at their start states, 390 × 844 points:
//       - 23 key commands, in table order, with the inputs and modifier flags of
//         `HarmonicArchipelagoInputMap.bindings` (and of the data-model table spelled with the UIKit constants); a
//         sequence that uses all 16 command kinds, each sent through the view's `perform(_:)` after resolving its key
//         with `SceneKeyCommands.command(of:in:)`, gives the outputs of the pure `command(_:state:tick:)`;
//       - one accessibility element per adjustable control ("Island i mode", "Island i phase", adjustable), per
//         island fixed in both ("Island i, fixed", static) and per bridge ("Bridge b, island x to island y",
//         static), numbers 1-based, with the input map's label and value, frames at least the 44-pt touch target and
//         holding the view's own projected model; "Reset view" only after a camera drag on empty space;
//       - incrementing twice and activating the first adjustable mode element, its "Check" custom action, activating
//         the first bridge's element and a fixed island's element, each by the UIKit element and by
//         `performAccessibility(id:action:)`, give the outputs, selection and pending count of the pure
//         `accessibility(_:control:state:tick:)`;
//       - a synthetic crown twist of 2.25 step travels on the first phase control, a rock drag of 2.25 step travels
//         on the first mode control, a tap on a membrane (with the double-tap window run out through `time(now:)`),
//         a camera drag on empty space and the container's "Reset view" each give the pure controller's outputs,
//         selection and camera.
//     Prints `PROBE input-view <id> keys=<n> elements=<n> islands=<n> bridges=<n> …`.
//   - selectionOnTheFallbackChangesNothing (plan §Failure modes, "Lit drawing in fallback"): with the lit program
//     forced to fail, `setSelection` leaves the unlit frame byte-equal.
//   - selectionAndPreviewStills (FR-006, FR-012; SC-007, SC-008): ha-001, ha-041 and ha-081 at their target setting,
//     beat 0, tier 0, 512 × 512 px. The measured pixels of a part are those its own mesh covers under the framing
//     camera and no other part's mesh covers, eroded by 1 px. On the lit drawing alone (no glow) the first
//     adjustable island selected at `highlightGain` raises its mean sRGB-encoded luminance (Rec. 709 weights on the
//     encoded bytes) by ≥ 0.05, and the hue of its lift (the mean linear colour with the selection minus without it,
//     Prism Symphony's implementation decision: the lit pixel also holds the specular) lies within 15° of the island
//     role hue; the first bridge with measurable membrane pixels selected raises its membrane's mean encoded
//     luminance by ≥ 0.05 (its lift hue is printed; the hue bound is checked in the shading twin by
//     HarmonicArchipelagoLookParityTests). Through the presentation (`effectScene`, with the glow) five frames are
//     drawn: nothing selected (equal, pixel for pixel and as PNG bytes, to a fresh R03-G04-05 lit still of the same
//     level and to the frame after the selection is cleared again), the island selection, the bridge selection and
//     the preview: the first island with S > 1 selected and `update(settings:)` at its step + 2 mod S (the pending
//     +2 setting, cross-checked with the pure controller's `previewSettings` when S > 2). Each still prints
//     `PROBE input-still <id>-<kind> sha256=<hex>` (kind none, island, bridge or preview; none must equal the
//     R03-G04-05 `PROBE lit-still <id>` value) and, when `VC_WRITE_STILLS` names a folder (the runner passes
//     `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>-<kind>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops. Every use
// of an API drafted in parallel (agent C's `HarmonicArchipelagoInteraction` and input map, agent E's input view and
// `setSelection`) goes through one helper of the "Seams" section, so a renamed entry point changes one line.
// R03-G05-09 T-R03G0509-007 (agent J): on the shared lift M8: the `VC_WRITE_STILLS` folder is read through
// `RegressionFixtures.stillsFolder` (an empty value now names no folder). Every probe line and still name is
// unchanged.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import HarmonicArchipelagoExperience
@testable import HarmonicArchipelagoScene

/// Collects every output the input view hands to `onOutput` (test only).
@MainActor final class ArchipelagoOutputLog {
    var outputs: [ArchipelagoInteractionOutput] = []

    func record(_ output: ArchipelagoInteractionOutput) {
        outputs.append(output)
    }
}

@Suite(.serialized) @MainActor struct HarmonicArchipelagoInputTests {
    /// The phone viewport of the input view, points.
    static let viewport: Vec2 = Vec2(390, 844)
    /// The levels of the input-view checks.
    static let inputIDs: [String] = ["ha-001", "ha-041"]
    /// The rows of the key table (16 kinds in 23 bindings).
    static let keyRows: Int = 23
    /// The first membrane pickable id (bridge b has id 100 + b; data-model.md §ArchipelagoPickTarget).
    static let membraneBase: Int = 100
    /// The custom action that commits (data-model.md §Accessibility elements).
    static let checkName: String = "Check"
    /// The still edge in pixels.
    static let size: Int = 512
    /// The levels drawn as selection and preview stills.
    static let stillIDs: [String] = ["ha-001", "ha-041", "ha-081"]
    /// The least encoded-luminance rise of the selected part (SC-007).
    static let luminanceRise: Double = 0.05
    /// The largest hue distance of the island's selection lift from the island role hue, degrees (SC-007).
    static let hueTolerance: Double = 15
    /// The largest frame difference between the view's elements and its model, points.
    static let frameTolerance: Double = 0.5
    /// The least element edge: the shared touch target (research D6: frames grown to 44 points).
    static let touchTarget: Double = 44
    /// The least number of measured pixels of a part in a still.
    static let minimumPartPixels: Int = 20
    /// The pending steps of the preview still.
    static let previewSteps: Int = 2
    /// The step travels of a synthetic twist or rock drag: 6 moves of 0.375 travels.
    static let dragMoves: Int = 6
    static let travelShare: Double = 0.375

    /// The level, start state, snapshot and pickables of one input-view case.
    struct Fixture {
        let level: HarmonicArchipelagoLevel
        let state: HarmonicArchipelagoState
        let snapshot: ArchipelagoSceneSnapshot
        let pickables: [Pickable]
    }

    /// The flattened outputs of a run: actions, announcements and cues, in order.
    struct Flat: Equatable {
        var actions: [HarmonicArchipelagoAction] = []
        var announcements: [String] = []
        var cues: [ArchipelagoCue] = []
    }

    // MARK: - Seams (the only uses of the APIs drafted in parallel)

    /// A fresh input view (agent E; `init()` with the standard input settings).
    static func newView() -> HarmonicArchipelagoInputView {
        HarmonicArchipelagoInputView()
    }

    /// Hands `fixture` to `view` (contract: `update(level:snapshot:state:)`).
    static func update(_ view: HarmonicArchipelagoInputView, _ fixture: Fixture) {
        view.update(level: fixture.level, snapshot: fixture.snapshot, state: fixture.state)
    }

    /// The tick the view stamps on its events: the state's last tick (the view's update takes no tick).
    static func tick(_ fixture: Fixture) -> Int {
        fixture.state.lastTick
    }

    /// The view's controller (assumed `interaction: HarmonicArchipelagoInteraction?`, as Prism's view).
    static func controller(_ view: HarmonicArchipelagoInputView) -> HarmonicArchipelagoInteraction? {
        view.interaction
    }

    /// The view's own element model (assumed `accessibilityModel: [SceneElement]`, as Prism's view).
    static func viewModel(_ view: HarmonicArchipelagoInputView) -> [SceneElement] {
        view.accessibilityModel
    }

    /// The pure accessibility path (assumed `accessibility(_:control:state:tick:)`, as Prism's controller; the
    /// transcript fixture's `access` events need it).
    static func pureAccessibility(_ pure: inout HarmonicArchipelagoInteraction, _ action: ControlAction,
                                  control: Int, fixture: Fixture) -> ArchipelagoInteractionOutput {
        pure.accessibility(action, control: control, state: fixture.state, tick: tick(fixture))
    }

    /// The lit drawing's selection (contract: `setSelection(_:gain:)`).
    static func select(_ drawing: HarmonicArchipelagoLitDrawing, _ selection: ArchipelagoSelection?) {
        drawing.setSelection(selection, gain: ArchipelagoInputSettings.standard.highlightGain)
    }

    // MARK: - Helpers

    /// `id` at its start state, compiled at tick 0 and tier 0, with its pickables.
    static func fixture(_ id: String) throws -> Fixture {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(id, in: curriculum)
        let play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: entry.level)
        let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
            entry.level, settings: play.state.settings, tick: 0, tier: 0)
        return Fixture(level: entry.level, state: play.state, snapshot: snapshot,
                       pickables: HarmonicArchipelagoPicking.pickables(snapshot))
    }

    /// A fresh input view over `fixture` at the phone viewport, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) {
        let log: ArchipelagoOutputLog = ArchipelagoOutputLog()
        let view: HarmonicArchipelagoInputView = newView()
        view.frame = CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: ArchipelagoInteractionOutput) in
            log.record(output)
        }
        update(view, fixture)
        return (view, log)
    }

    /// The pure controller's `time(now:)` output as the view delivers it: nil when it carries no action, no camera
    /// change and no feedback and leaves the selection and the pending step as they were (the view sends nothing).
    static func pureTime(_ pure: inout HarmonicArchipelagoInteraction, now: Double) -> ArchipelagoInteractionOutput? {
        let selection: String = text(pure.selection), pending: String = text(pure.pending)
        let output: ArchipelagoInteractionOutput = pure.time(now: now)
        let quiet: Bool = output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
        if quiet, text(output.selection) == selection, text(output.pending) == pending { return nil }
        return output
    }

    /// A fresh pure controller over `fixture`.
    static func makePure(_ fixture: Fixture) -> HarmonicArchipelagoInteraction {
        HarmonicArchipelagoInteraction(level: fixture.level, snapshot: fixture.snapshot,
                                       aspect: viewport.x / viewport.y)
    }

    /// A stable text of any value (selection, pending count, output), so no Equatable conformance is assumed.
    static func text<T>(_ value: T) -> String {
        String(describing: value)
    }

    /// Whether `selection` is `wanted` (compared by text, so no Equatable conformance is assumed).
    static func isSelection(_ selection: ArchipelagoSelection?, _ wanted: ArchipelagoSelection) -> Bool {
        guard let selection else { return false }
        return text(selection) == text(wanted)
    }

    /// The texts of `outputs`, in order.
    static func texts(_ outputs: [ArchipelagoInteractionOutput]) -> [String] {
        var out: [String] = []
        for output in outputs { out.append(text(output)) }
        return out
    }

    /// The actions, announcements and cues of `outputs`, in order.
    static func flat(_ outputs: [ArchipelagoInteractionOutput]) -> Flat {
        var out: Flat = Flat()
        for output in outputs {
            out.actions.append(contentsOf: output.actions)
            for item in output.feedback {
                switch item {
                case .announce(let words): out.announcements.append(words)
                case .cue(let cue, _): out.cues.append(cue)
                }
            }
        }
        return out
    }

    /// Checks that the view and the pure controller agree on outputs, selection, pending count and camera.
    static func expectParity(_ label: String, view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog,
                             pure: HarmonicArchipelagoInteraction, pureOutputs: [ArchipelagoInteractionOutput]) {
        let seen: Flat = flat(log.outputs)
        let wanted: Flat = flat(pureOutputs)
        #expect(seen.actions == wanted.actions, "\(label): actions \(seen.actions) vs \(wanted.actions)")
        #expect(seen.announcements == wanted.announcements,
                "\(label): announcements \(seen.announcements) vs \(wanted.announcements)")
        #expect(seen.cues == wanted.cues, "\(label): cues \(seen.cues) vs \(wanted.cues)")
        #expect(texts(log.outputs) == texts(pureOutputs), "\(label): outputs equal the pure controller's")
        let mine: HarmonicArchipelagoInteraction? = controller(view)
        #expect(text(mine?.selection) == text(pure.selection), "\(label): selection")
        #expect(text(mine?.pending) == text(pure.pending), "\(label): pending count")
        #expect(mine?.camera == pure.camera, "\(label): camera")
    }

    /// `p` projected through `camera` to view points (top-left origin, the `ScreenProjection` convention).
    static func screen(_ p: Vec3, camera: OrbitCamera) -> Vec2 {
        let ndc: Vec3 = camera.project(p, aspect: viewport.x / viewport.y)
        return Vec2((ndc.x + 1) / 2 * viewport.x, (1 - ndc.y) / 2 * viewport.y)
    }

    /// The mesh vertices of pickable `id`, at most `limit`, evenly strided.
    static func points(of id: Int, in pickables: [Pickable], limit: Int) -> [Vec3] {
        var all: [Vec3] = []
        for pickable in pickables where pickable.id == id {
            if case .mesh(let mesh) = pickable.shape { all = mesh.positions }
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

    /// Whether `touch` lies at least 20 pt inside the view.
    static func inside(_ touch: Vec2) -> Bool {
        touch.x > 20 && touch.x < viewport.x - 20 && touch.y > 20 && touch.y < viewport.y - 20
    }

    /// The pick of `touch` at `camera` with the standard touch radius.
    static func pick(_ fixture: Fixture, _ touch: Vec2, camera: OrbitCamera) -> ArchipelagoPickTarget {
        HarmonicArchipelagoPicking.target(at: touch, viewport: viewport, camera: camera,
                                          pickables: fixture.pickables, level: fixture.level,
                                          touchRadius: ArchipelagoInputSettings.standard.touchRadius).0
    }

    /// Whether `target` is the adjustable control (`island`, `kind`).
    static func isControl(_ target: ArchipelagoPickTarget, island: Int, kind: ArchipelagoControlKind) -> Bool {
        if case .control(let control) = target { return control.island == island && control.kind == kind }
        return false
    }

    /// A view point on island `island` that picks its adjustable control `kind` at `camera` (the crown for phase,
    /// the rock for mode); for phase also the crown's twist, and the point lies at least 30 pt from its centre.
    static func controlTouch(_ fixture: Fixture, island: Int, kind: ArchipelagoControlKind,
                             camera: OrbitCamera) -> (touch: Vec2, twist: RingTwist?)? {
        let radius: Double = ArchipelagoInputSettings.standard.touchRadius
        let twist: RingTwist? = kind == .phase
            ? HarmonicArchipelagoPicking.twist(island: island, level: fixture.level, viewport: viewport,
                                               camera: camera, minimumExtent: radius)
            : nil
        for world in points(of: island, in: fixture.pickables, limit: 160) {
            let touch: Vec2 = screen(world, camera: camera)
            guard inside(touch), isControl(pick(fixture, touch, camera: camera), island: island, kind: kind) else {
                continue
            }
            if let twist {
                guard (touch - twist.centre).length > 30 else { continue }
            }
            return (touch, twist)
        }
        return nil
    }

    /// A view point that picks bridge `bridge` (its membrane) at `camera`.
    static func bridgeTouch(_ fixture: Fixture, bridge: Int, camera: OrbitCamera) -> Vec2? {
        for world in points(of: membraneBase + bridge, in: fixture.pickables, limit: 160) {
            let touch: Vec2 = screen(world, camera: camera)
            guard inside(touch) else { continue }
            if case .bridge(let b) = pick(fixture, touch, camera: camera), b == bridge { return touch }
        }
        return nil
    }

    /// A view point near a corner or edge that picks nothing at `camera`.
    static func emptyTouch(_ fixture: Fixture, camera: OrbitCamera) -> Vec2? {
        let candidates: [Vec2] = [Vec2(20, 20), Vec2(370, 20), Vec2(20, 824), Vec2(370, 824), Vec2(195, 30),
                                  Vec2(195, 814)]
        for touch in candidates {
            if case .empty = pick(fixture, touch, camera: camera) { return touch }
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

    /// A one-pointer twist from `start`: `moves` moves of `arc` points each, tangential about `twist.centre` in the
    /// direction of positive travel (screen +x when there is no twist), 1/60 s apart, then up.
    static func twistDrag(from start: Vec2, twist: RingTwist?, arc: Double, moves: Int) -> [PointerEvent] {
        guard let twist else { return drag(from: start, step: Vec2(arc, 0), moves: moves) }
        var events: [PointerEvent] = [PointerEvent(id: 1, phase: .began, location: start, timestamp: 1)]
        var p: Vec2 = start
        for i in 1...moves {
            let rx: Double = p.x - twist.centre.x
            let ry: Double = p.y - twist.centre.y
            let length: Double = max((rx * rx + ry * ry).squareRoot(), 1e-9)
            var delta: Vec2 = Vec2(-ry / length * arc, rx / length * arc)
            if twist.travel(at: p, delta: delta) < 0 { delta = Vec2(-delta.x, -delta.y) }
            p = Vec2(p.x + delta.x, p.y + delta.y)
            events.append(PointerEvent(id: 1, phase: .moved, location: p, timestamp: 1 + Double(i) / 60))
        }
        events.append(PointerEvent(id: 1, phase: .ended, location: p, timestamp: 1 + Double(moves + 1) / 60))
        return events
    }

    /// The view's object elements (UIKit elements whose identifier is scene-object-<id>), by id.
    static func elements(_ view: HarmonicArchipelagoInputView) -> [Int: UIAccessibilityElement] {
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
    static func containerNames(_ view: HarmonicArchipelagoInputView) -> [String] {
        var names: [String] = []
        for action in view.accessibilityCustomActions ?? [] { names.append(action.name) }
        return names
    }

    /// The element id whose label is `label` in `controls`, or nil.
    static func controlID(_ label: String, in controls: [ObjectControl]) -> Int? {
        for control in controls where control.label == label { return control.id }
        return nil
    }

    /// The expected element labels of `level` (data-model.md §Accessibility elements; 1-based numbers), with
    /// whether each is adjustable.
    static func expectedLabels(_ level: HarmonicArchipelagoLevel) -> [String: Bool] {
        var out: [String: Bool] = [:]
        for (i, island) in level.islands.enumerated() {
            if island.hasModeControl { out["Island \(i + 1) mode"] = true }
            if island.hasPhaseControl { out["Island \(i + 1) phase"] = true }
            if !island.isAdjustable { out["Island \(i + 1), fixed"] = false }
        }
        for (b, bridge) in level.bridges.enumerated() {
            out["Bridge \(b + 1), island \(bridge.from + 1) to island \(bridge.to + 1)"] = false
        }
        return out
    }

    /// `"<input>#<modifier raw value>"` of a key command.
    static func keyName(_ input: String, _ flags: UIKeyModifierFlags) -> String {
        "\(input.debugDescription)#\(flags.rawValue)"
    }

    /// The data-model key table spelled with the UIKit constants: 23 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        var table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("b", []), ("b", .shift), (UIKeyCommand.inputRightArrow, []),
            (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputUpArrow, []), (UIKeyCommand.inputDownArrow, []),
            ("\r", []), (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand), ("r", .command),
            (" ", []), ("0", []),
        ]
        for digit in 1...8 { table.append((String(digit), [])) }
        var out: Set<String> = []
        for (input, flags) in table { out.insert(keyName(input, flags)) }
        return out
    }

    /// The view's key command of `command`, or nil.
    static func key(for command: ArchipelagoKeyCommand, in keys: [UIKeyCommand]) -> UIKeyCommand? {
        let bindings: [SceneKeyBinding<ArchipelagoKeyCommand>] = HarmonicArchipelagoInputMap.bindings
        for key in keys where SceneKeyCommands.command(of: key, in: bindings) == command { return key }
        return nil
    }

    /// The named custom action `name` of `element`, run; whether it was found.
    @discardableResult
    static func runAction(_ name: String, of element: UIAccessibilityElement?) -> Bool {
        for action in element?.accessibilityCustomActions ?? [] where action.name == name {
            if let handler = action.actionHandler { _ = handler(action) }
            return true
        }
        return false
    }

    // MARK: Still helpers

    /// The PNG of `image`, its probe line and, when `folder` is set, the file <name>.png there; returns the PNG.
    @discardableResult
    static func publish(_ image: StillImage, name: String, folder: String?) throws -> Data {
        let png: Data = try StillImageEncoder.pngData(image)
        print("PROBE input-still \(name) sha256=\(StableHash.sha256Hex([UInt8](png)))")
        guard let folder, !folder.isEmpty else { return png }
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent("\(name).png"))
        return png
    }

    /// The measured pixel indices of part (`kind`, `index`) of `snapshot` at `size`: covered by its own mesh and by
    /// no other part's mesh under the framing camera, eroded by 1 px.
    static func partPixels(_ kind: ArchipelagoPartKind, _ index: Int, snapshot: ArchipelagoSceneSnapshot,
                           size: Int) -> [Int] {
        let matrix: Mat4 = HarmonicArchipelagoLitStillTests.viewProjection(snapshot)
        var own: [Mesh] = []
        var others: [Mesh] = []
        for part in snapshot.parts {
            if part.kind == kind && part.index == index { own.append(part.mesh) } else { others.append(part.mesh) }
        }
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

    /// The mean linear colour of `pixels` in `image` (each sRGB-encoded channel decoded first).
    static func linearMean(_ image: StillImage, pixels: [Int]) -> SIMD3<Double> {
        let table: [Double] = FlashCounter.decodeTable
        var sum: SIMD3<Double> = .zero
        var count: Int = 0
        for p in pixels {
            let o: Int = p * 4
            guard o + 2 < image.rgba.count else { continue }
            sum += SIMD3<Double>(table[Int(image.rgba[o])], table[Int(image.rgba[o + 1])],
                                 table[Int(image.rgba[o + 2])])
            count += 1
        }
        return count == 0 ? .zero : sum / Double(count)
    }

    /// The hue distance of the selection's lift (mean linear colour of `pixels` with the selection minus without
    /// it) from the hue of `reference` (linear), or nil when either hue is undefined.
    static func liftHueDistance(plain: StillImage, selected: StillImage, pixels: [Int],
                                reference: SIMD3<Double>) -> Double? {
        let lift: SIMD3<Double> = linearMean(selected, pixels: pixels) - linearMean(plain, pixels: pixels)
        guard let measured = HarmonicArchipelagoLookParityTests.hue(lift),
              let wanted = HarmonicArchipelagoLookParityTests.hue(reference) else { return nil }
        return HarmonicArchipelagoLookParityTests.hueDistance(measured, wanted)
    }

    /// The pure controller's preview setting with island `island` selected through the keyboard (Tab until it is
    /// selected) and its phase pending +`previewSteps`; nil when Tab never reaches it.
    static func purePreview(_ level: HarmonicArchipelagoLevel, snapshot: ArchipelagoSceneSnapshot,
                            state: HarmonicArchipelagoState, island: Int) -> ArchipelagoSettings? {
        var pure: HarmonicArchipelagoInteraction = HarmonicArchipelagoInteraction(level: level, snapshot: snapshot)
        var reached: Bool = false
        for _ in 0...level.islands.count {
            _ = pure.command(.nextIsland, state: state, tick: state.lastTick)
            if isSelection(pure.selection, .island(island)) {
                reached = true
                break
            }
        }
        guard reached else { return nil }
        for _ in 0..<previewSteps { _ = pure.command(.phaseUp, state: state, tick: state.lastTick) }
        return pure.previewSettings(state)
    }

    // MARK: - Input view (FR-007, FR-008; SC-004)

    @Test func inputViewMatchesThePureController() throws {
        for id in Self.inputIDs {
            try Self.checkInputView(id)
        }
    }

    /// The input-view checks of the file header on level `id`.
    static func checkInputView(_ id: String) throws {
        let fixture: Fixture = try Self.fixture(id)
        let level: HarmonicArchipelagoLevel = fixture.level
        let state: HarmonicArchipelagoState = fixture.state
        let tick: Int = Self.tick(fixture)
        var adjustable: [Int] = []
        for i in 0..<level.islands.count where level.islands[i].isAdjustable { adjustable.append(i) }
        var fixedIslands: [Int] = []
        for i in 0..<level.islands.count where !level.islands[i].isAdjustable { fixedIslands.append(i) }
        let first: Int? = adjustable.first
        #expect(first != nil, "\(id): an adjustable island")
        #expect(!fixedIslands.isEmpty, "\(id): a fixed island")
        #expect(!level.bridges.isEmpty, "\(id): a bridge")
        guard let first, !level.bridges.isEmpty else { return }

        // Key commands: the table, in order, and every command through its key equals the pure controller.
        let keyed: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        let bindings: [SceneKeyBinding<ArchipelagoKeyCommand>] = HarmonicArchipelagoInputMap.bindings
        #expect(bindings.count == keyRows, "the key table has \(keyRows) rows: \(bindings.count)")
        #expect(commands.count == bindings.count, "\(id): key commands \(commands.count)")
        var keys: Set<String> = []
        for (row, command) in commands.enumerated() {
            let name: String = keyName(command.input ?? "", command.modifierFlags)
            keys.insert(name)
            guard row < bindings.count else { continue }
            let binding: SceneKeyBinding<ArchipelagoKeyCommand> = bindings[row]
            let want: String = keyName(binding.input, SceneKeyCommands.modifierFlags(binding.modifiers))
            #expect(name == want, "row \(row): \(name) vs \(want)")
            #expect(SceneKeyCommands.command(of: command, in: bindings) == binding.command, "row \(row): command")
        }
        #expect(keys.count == commands.count, "every key command is unique")
        #expect(keys == expectedKeys(), "key table: \(keys.sorted())")
        let sequence: [ArchipelagoKeyCommand] = [
            .nextIsland, .phaseUp, .phaseUp, .apply, .nextBridge, .previousBridge, .previousIsland, .modePlace(2),
            .apply, .nextIsland, .modeUp, .modeDown, .phaseDown, .clearPending, .undo, .redo, .restart, .check,
            .resetView,
        ]
        var pureKeys: HarmonicArchipelagoInteraction = makePure(fixture)
        var pureKeyOutputs: [ArchipelagoInteractionOutput] = []
        var unbound: [ArchipelagoKeyCommand] = []
        for command in sequence {
            guard let key = Self.key(for: command, in: commands),
                  let routed = SceneKeyCommands.command(of: key, in: bindings) else {
                unbound.append(command)
                continue
            }
            keyed.view.perform(routed)
            pureKeyOutputs.append(pureKeys.command(command, state: state, tick: tick))
        }
        #expect(unbound.isEmpty, "\(id): every command of the sequence has a key: \(unbound)")
        #expect(flat(pureKeyOutputs).actions.count >= 4, "\(id): the key sequence sends actions")
        expectParity("\(id) keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per adjustable control, fixed island and bridge, labelled and valued.
        let fresh: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
        guard let interaction = controller(fresh.view) else {
            Issue.record("\(id): the view made no interaction on update")
            return
        }
        let authored: OrbitCamera = interaction.camera
        let controls: [ObjectControl] = HarmonicArchipelagoInputMap.controls(level: level, state: state, pending: nil)
        let labels: [String: Bool] = expectedLabels(level)
        var controlLabels: Set<String> = []
        for control in controls { controlLabels.insert(control.label) }
        #expect(controls.count == labels.count, "\(id): \(controls.count) controls, \(labels.count) expected")
        #expect(controlLabels == Set(labels.keys), "\(id): control labels \(controlLabels.sorted())")
        let before: [Int: UIAccessibilityElement] = elements(fresh.view)
        let model: [SceneElement] = viewModel(fresh.view)
        #expect(before.count == labels.count, "\(id): \(before.count) elements, \(labels.count) expected")
        #expect(!containerNames(fresh.view).contains(SceneAccessibility.resetViewName),
                "\(id): no Reset view before the camera moves")
        var visible: Int = 0
        for control in controls {
            guard let element = before[control.id] else {
                Issue.record("\(id): control \(control.id) (\(control.label)) has no element")
                continue
            }
            let label: String = element.accessibilityLabel ?? ""
            let value: String = element.accessibilityValue ?? ""
            let traits: UIAccessibilityTraits = element.accessibilityTraits
            #expect(label == control.label, "\(id): element \(control.id) label \(label) vs \(control.label)")
            #expect(value == control.value, "\(id): element \(control.id) value \(value) vs \(control.value)")
            let wantAdjustable: Bool = labels[control.label] ?? false
            #expect(traits.contains(.adjustable) == wantAdjustable, "\(id): \(label): adjustable trait")
            if !wantAdjustable {
                #expect(traits.contains(.staticText) && !traits.contains(.button), "\(id): \(label): static")
            }
            if label.hasSuffix(" mode") {
                #expect(value.hasPrefix("mode "), "\(id): \(label): value \(value)")
            } else if label.hasSuffix(" phase") {
                #expect(value.hasPrefix("step "), "\(id): \(label): value \(value)")
            } else if label.hasSuffix(", fixed") {
                #expect(value.hasPrefix("mode ") && value.contains(", step "), "\(id): \(label): value \(value)")
            } else if label.hasPrefix("Bridge ") {
                #expect(value.hasPrefix("holds") || value.hasPrefix("unsafe"), "\(id): \(label): value \(value)")
            }
            let frame: CGRect = element.accessibilityFrameInContainerSpace
            for want in model where want.id == control.id && !want.isHidden {
                visible += 1
                let f: SceneFrame = want.frame
                let holds: Bool = Double(frame.minX) <= f.x + frameTolerance
                    && Double(frame.minY) <= f.y + frameTolerance
                    && Double(frame.maxX) >= f.x + f.width - frameTolerance
                    && Double(frame.maxY) >= f.y + f.height - frameTolerance
                #expect(holds, "\(id): \(label): element \(frame) holds the projected part \(f)")
                #expect(Double(frame.width) >= touchTarget - frameTolerance
                        && Double(frame.height) >= touchTarget - frameTolerance,
                        "\(id): \(label): frame \(frame) is at least the touch target")
            }
        }
        #expect(visible == controls.count, "\(id): every element is visible at the authored view: \(visible)")

        // Increment twice and activate the first adjustable control: UIKit element, view entry and pure path agree.
        let modeLabel: String = level.islands[first].hasModeControl
            ? "Island \(first + 1) mode" : "Island \(first + 1) phase"
        guard let modeID = controlID(modeLabel, in: controls) else {
            Issue.record("\(id): no control \(modeLabel)")
            return
        }
        let routed: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
        if let element = before[modeID] {
            element.accessibilityIncrement()
            element.accessibilityIncrement()
            _ = element.accessibilityActivate()
        } else {
            Issue.record("\(id): \(modeLabel) has no element")
        }
        let stepActions: [ControlAction] = [.increment, .increment, .activate]
        for action in stepActions { routed.view.performAccessibility(id: modeID, action: action) }
        var pureA11y: HarmonicArchipelagoInteraction = makePure(fixture)
        var pureA11yOutputs: [ArchipelagoInteractionOutput] = []
        for action in stepActions {
            pureA11yOutputs.append(pureAccessibility(&pureA11y, action, control: modeID, fixture: fixture))
        }
        let a11yActions: [HarmonicArchipelagoAction] = flat(pureA11yOutputs).actions
        #expect(a11yActions.count == 1, "\(id): the accessibility step is one action: \(a11yActions)")
        expectParity("\(id) accessibility element", view: fresh.view, log: fresh.log, pure: pureA11y,
                     pureOutputs: pureA11yOutputs)
        expectParity("\(id) accessibility entry", view: routed.view, log: routed.log, pure: pureA11y,
                     pureOutputs: pureA11yOutputs)

        // The "Check" custom action commits, as the pure named action.
        let named: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
        let found: Bool = runAction(checkName, of: elements(named.view)[modeID])
        #expect(found, "\(id): \(modeLabel) offers \(checkName)")
        var pureNamed: HarmonicArchipelagoInteraction = makePure(fixture)
        let pureNamedOutputs: [ArchipelagoInteractionOutput] = [
            pureAccessibility(&pureNamed, .named(checkName), control: modeID, fixture: fixture),
        ]
        #expect(flat(pureNamedOutputs).actions == [.commit(tick: tick)], "\(id): Check commits")
        expectParity("\(id) accessibility check", view: named.view, log: named.log, pure: pureNamed,
                     pureOutputs: pureNamedOutputs)

        // Activating bridge 1's element selects it and reads it; no action.
        let bridgeLabel: String = "Bridge 1, island \(level.bridges[0].from + 1) to island \(level.bridges[0].to + 1)"
        if let bridgeID = controlID(bridgeLabel, in: controls) {
            let bridged: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
            _ = elements(bridged.view)[bridgeID]?.accessibilityActivate()
            var pureBridge: HarmonicArchipelagoInteraction = makePure(fixture)
            let pureBridgeOutputs: [ArchipelagoInteractionOutput] = [
                pureAccessibility(&pureBridge, .activate, control: bridgeID, fixture: fixture),
            ]
            #expect(isSelection(pureBridge.selection, .bridge(0)),
                    "\(id): activating bridge 1 selects it")
            #expect(flat(pureBridgeOutputs).actions.isEmpty, "\(id): reading a bridge sends no action")
            expectParity("\(id) accessibility bridge", view: bridged.view, log: bridged.log, pure: pureBridge,
                         pureOutputs: pureBridgeOutputs)
        } else {
            Issue.record("\(id): no control \(bridgeLabel)")
        }

        // Activating a fixed island reads its fixed text and sends nothing.
        if let fixed = fixedIslands.first, let fixedID = controlID("Island \(fixed + 1), fixed", in: controls) {
            let locked: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
            _ = elements(locked.view)[fixedID]?.accessibilityActivate()
            var pureFixed: HarmonicArchipelagoInteraction = makePure(fixture)
            let pureFixedOutputs: [ArchipelagoInteractionOutput] = [
                pureAccessibility(&pureFixed, .activate, control: fixedID, fixture: fixture),
            ]
            #expect(flat(pureFixedOutputs).actions.isEmpty, "\(id): a fixed island sends no action")
            expectParity("\(id) accessibility fixed island", view: locked.view, log: locked.log, pure: pureFixed,
                         pureOutputs: pureFixedOutputs)
        }

        // Synthetic drags: a crown twist on the first phase control and a rock drag on the first mode control.
        let arc: Double = ArchipelagoInputSettings.standard.stepTravel * travelShare
        var drags: [String] = []
        let kinds: [ArchipelagoControlKind] = [.phase, .mode]
        for kind in kinds {
            // The first island with this control that the authored view shows (the portrait framing may crop an
            // island at the side; the orbit reaches it).
            var found: (island: Int, touch: Vec2, twist: RingTwist?)? = nil
            for i in adjustable where found == nil {
                let has: Bool = kind == .phase ? level.islands[i].hasPhaseControl : level.islands[i].hasModeControl
                guard has, let hit = controlTouch(fixture, island: i, kind: kind, camera: authored) else { continue }
                found = (i, hit.touch, hit.twist)
            }
            #expect(found != nil, "\(id): a view point picks an adjustable island's \(kind) control")
            guard let found else { continue }
            let island: Int = found.island
            let touch: (touch: Vec2, twist: RingTwist?) = (found.touch, found.twist)
            let dragged: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
            let events: [PointerEvent] = kind == .phase
                ? twistDrag(from: touch.touch, twist: touch.twist, arc: arc, moves: dragMoves)
                : drag(from: touch.touch, step: Vec2(arc, 0), moves: dragMoves)
            var pure: HarmonicArchipelagoInteraction = makePure(fixture)
            var pureOutputs: [ArchipelagoInteractionOutput] = []
            for event in events {
                dragged.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            let sent: [HarmonicArchipelagoAction] = flat(pureOutputs).actions
            #expect(sent.count == 1, "\(id): a \(kind) drag gives one action: \(sent)")
            if let action = sent.first {
                switch action {
                case .tunePhase(let moved, _, _), .setPhase(let moved, _, _):
                    #expect(kind == .phase && moved == island, "\(id): the twist moves island \(island): \(action)")
                case .tuneMode(let moved, _, _), .setMode(let moved, _, _):
                    #expect(kind == .mode && moved == island, "\(id): the drag moves island \(island): \(action)")
                default:
                    Issue.record("\(id): the \(kind) drag sent \(action)")
                }
                drags.append("\(kind)=\(action.controlID)")
            }
            expectParity("\(id) pointer \(kind)", view: dragged.view, log: dragged.log, pure: pure,
                         pureOutputs: pureOutputs)
        }

        // A tap on membrane 0, with the double-tap window run out: bridge 0 selected and read.
        let tapped: (view: HarmonicArchipelagoInputView, log: ArchipelagoOutputLog) = makeView(fixture)
        let bridgePoint: Vec2? = bridgeTouch(fixture, bridge: 0, camera: authored)
        #expect(bridgePoint != nil, "\(id): a view point picks bridge 0")
        if let bridgePoint {
            let events: [PointerEvent] = [
                PointerEvent(id: 1, phase: .began, location: bridgePoint, timestamp: 1),
                PointerEvent(id: 1, phase: .ended, location: bridgePoint, timestamp: 1.05),
            ]
            var pure: HarmonicArchipelagoInteraction = makePure(fixture)
            var pureOutputs: [ArchipelagoInteractionOutput] = []
            for event in events {
                tapped.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            tapped.view.time(now: 2)
            if let timed = pureTime(&pure, now: 2) { pureOutputs.append(timed) }
            #expect(isSelection(pure.selection, .bridge(0)), "\(id): a tap selects bridge 0")
            #expect(flat(pureOutputs).actions.isEmpty, "\(id): a membrane tap sends no action")
            expectParity("\(id) pointer tap", view: tapped.view, log: tapped.log, pure: pure,
                         pureOutputs: pureOutputs)
        }

        // A camera drag on empty space moves the camera and offers "Reset view"; reset returns the authored view.
        let empty: Vec2? = emptyTouch(fixture, camera: authored)
        #expect(empty != nil, "\(id): a corner of the view picks nothing")
        var reset: Bool = false
        if let empty {
            let dx: Double = empty.x < viewport.x / 2 ? 20 : -20
            var pure: HarmonicArchipelagoInteraction = makePure(fixture)
            for event in drag(from: empty, step: Vec2(dx, 0), moves: 4) {
                fresh.view.send(event)
                let output: ArchipelagoInteractionOutput = pure.handle(event, viewport: viewport,
                                                                       snapshot: fixture.snapshot, state: state,
                                                                       tick: tick)
                #expect(output.actions.isEmpty, "\(id): a camera drag gives no action")
            }
            #expect(controller(fresh.view)?.camera == pure.camera, "\(id): camera drag: camera")
            #expect(pure.camera != authored, "\(id): the camera drag moved the camera")
            reset = containerNames(fresh.view).contains(SceneAccessibility.resetViewName)
            #expect(reset, "\(id): Reset view after a camera drag")
            #expect(elements(fresh.view).count == labels.count, "\(id): the elements stay after a camera drag")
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
        print("PROBE input-view \(id) keys=\(commands.count) elements=\(before.count) "
              + "islands=\(level.islands.count) bridges=\(level.bridges.count) "
              + "drags=\(drags.joined(separator: ",")) reset=\(reset)")
    }

    // MARK: - Fallback (plan §Failure modes)

    @Test func selectionOnTheFallbackChangesNothing() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry("ha-001", in: curriculum)
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(0)
        let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        drawing.failSetupForTesting = true
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let edge: Int = HarmonicArchipelagoLitStillTests.workSize
        let plain: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        #expect(drawing.fallbackReason != nil, "the forced program failure falls back to the unlit drawing")
        Self.select(drawing, .island(0))
        let island: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        Self.select(drawing, .bridge(0))
        let bridge: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(island == plain && bridge == plain, "no selection is drawn on the fallback")
        print("PROBE input-fallback-selection equal=\(island == plain && bridge == plain)")
        HarmonicArchipelagoLitStillTests.finish(host, "fallback-selection")
    }

    // MARK: - Selection and preview stills (FR-006, FR-012; SC-007, SC-008)

    @Test func selectionAndPreviewStills() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(0)
        let islandRole: SIMD3<Double> = ArchipelagoColorRole.island.linear
        let membraneRole: SIMD3<Double> = ArchipelagoColorRole.membrane.linear
        let format: (Double?) -> String = { (value: Double?) -> String in
            value.map { (v: Double) -> String in String(format: "%.2f", v) } ?? "nil"
        }
        for id in Self.stillIDs {
            let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(id, in: curriculum)
            let level: HarmonicArchipelagoLevel = entry.level
            var island: Int? = nil
            var previewIsland: Int? = nil
            for i in 0..<level.islands.count {
                if island == nil && level.islands[i].isAdjustable { island = i }
                if previewIsland == nil && level.islands[i].steps > 1 { previewIsland = i }
            }
            guard let island, let previewIsland, !level.bridges.isEmpty else {
                Issue.record("\(id): no adjustable island, no phase ring or no bridge")
                continue
            }
            let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoLitStillTests.scene(entry)
            let state: HarmonicArchipelagoState = HarmonicArchipelagoState(
                levelFingerprint: level.fingerprint, settings: entry.target, movesSpent: 0, lastTick: 0,
                status: .playing)

            // The measured pixels of the island and of the first bridge whose membrane shows enough pixels.
            let islandPixels: [Int] = Self.partPixels(.island, island, snapshot: snapshot, size: Self.size)
            let islandCount: Int = islandPixels.count
            #expect(islandCount >= Self.minimumPartPixels, "\(id): island \(island) has \(islandCount) px")
            var bridge: Int = 0
            var membranePixels: [Int] = []
            for b in 0..<level.bridges.count {
                let pixels: [Int] = Self.partPixels(.membrane, b, snapshot: snapshot, size: Self.size)
                if pixels.count >= Self.minimumPartPixels {
                    bridge = b
                    membranePixels = pixels
                    break
                }
            }
            #expect(membranePixels.count >= Self.minimumPartPixels, "\(id): no membrane shows enough pixels")

            // The preview setting: the phase of `previewIsland` at pending +2 (step + 2 mod S).
            let steps: Int = level.islands[previewIsland].steps
            var preview: ArchipelagoSettings = entry.target
            preview.steps[previewIsland] = (entry.target.steps[previewIsland] + Self.previewSteps) % steps
            if steps > Self.previewSteps {
                let pure: ArchipelagoSettings? = Self.purePreview(level, snapshot: snapshot, state: state,
                                                                  island: previewIsland)
                #expect(pure == preview, "\(id): the pure preview \(String(describing: pure)) vs \(preview)")
            }

            // (1) The lit drawing alone: plain, island selected, bridge selected, cleared.
            let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(
                level: level, settings: entry.target, look: look, reduceFlashing: false)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            Self.select(drawing, .island(island))
            let litIsland: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            Self.select(drawing, .bridge(bridge))
            let litBridge: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            Self.select(drawing, nil)
            let litCleared: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(litCleared == plain, "\(id): clearing the selection restores the unselected frame")

            // (2) The presentation with the glow: the R03-G04-05 still, then the selections and the preview.
            let reference: EffectScene = try HarmonicArchipelagoLitStillTests.effectScene(entry, tier: 0)
            HarmonicArchipelagoLitStillTests.litDrawing(in: reference)?.setBeat(0)
            host.replaceScene(reference)
            let lookStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            let scene: EffectScene = try HarmonicArchipelagoLitStillTests.effectScene(entry, tier: 0)
            guard let shown = HarmonicArchipelagoLitStillTests.litDrawing(in: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                HarmonicArchipelagoLitStillTests.finish(host, id)
                continue
            }
            shown.setBeat(0)
            host.replaceScene(scene)
            Self.select(shown, nil)
            let noneStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            Self.select(shown, .island(island))
            let islandStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            Self.select(shown, .bridge(bridge))
            let bridgeStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            Self.select(shown, .island(previewIsland))
            let previewSelected: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            shown.update(settings: preview)
            let previewStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            Self.select(shown, nil)
            shown.update(settings: entry.target)
            let back: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            HarmonicArchipelagoLitStillTests.finish(host, id)

            // Nothing selected is the R03-G04-05 lit still, pixel for pixel and as PNG bytes.
            #expect(noneStill == lookStill, "\(id): nothing selected equals the R03-G04-05 lit still")
            #expect(back == lookStill, "\(id): clearing the selection and the preview restores the lit still")
            let lookPNG: Data = try StillImageEncoder.pngData(lookStill)
            let nonePNG: Data = try Self.publish(noneStill, name: "\(id)-none", folder: folder)
            #expect(nonePNG == lookPNG, "\(id): the unselected PNG is byte-identical to the lit still's")

            // The selection rises and hues (SC-007) on the lit drawing alone.
            let islandRise: Double = Self.encodedLuminance(litIsland, pixels: islandPixels)
                - Self.encodedLuminance(plain, pixels: islandPixels)
            let bridgeRise: Double = Self.encodedLuminance(litBridge, pixels: membranePixels)
                - Self.encodedLuminance(plain, pixels: membranePixels)
            let islandHue: Double? = Self.liftHueDistance(plain: plain, selected: litIsland, pixels: islandPixels,
                                                          reference: islandRole)
            let bridgeHue: Double? = Self.liftHueDistance(plain: plain, selected: litBridge,
                                                          pixels: membranePixels, reference: membraneRole)
            let glowIsland: Double = Self.encodedLuminance(islandStill, pixels: islandPixels)
                - Self.encodedLuminance(noneStill, pixels: islandPixels)
            let glowBridge: Double = Self.encodedLuminance(bridgeStill, pixels: membranePixels)
                - Self.encodedLuminance(noneStill, pixels: membranePixels)
            print("PROBE input-selection \(id) island=\(island) px=\(islandPixels.count) "
                  + "rise=\(String(format: "%.4f", islandRise)) lift-hue=\(format(islandHue)) "
                  + "glow-rise=\(String(format: "%.4f", glowIsland)) bridge=\(bridge) px=\(membranePixels.count) "
                  + "rise=\(String(format: "%.4f", bridgeRise)) lift-hue=\(format(bridgeHue)) "
                  + "glow-rise=\(String(format: "%.4f", glowBridge)) preview-island=\(previewIsland) S=\(steps)")
            #expect(islandRise >= Self.luminanceRise, "\(id): island encoded luminance rose by \(islandRise)")
            if let distance = islandHue {
                #expect(distance <= Self.hueTolerance, "\(id): the island lift is \(distance)° from its role hue")
            } else {
                Issue.record("\(id): the selected island has no measurable lift hue")
            }
            if membranePixels.count >= Self.minimumPartPixels {
                #expect(bridgeRise >= Self.luminanceRise, "\(id): membrane encoded luminance rose by \(bridgeRise)")
                #expect(glowBridge > 0, "\(id): the presented membrane brightens: \(glowBridge)")
            }
            #expect(glowIsland > 0, "\(id): the presented island brightens: \(glowIsland)")
            #expect(islandStill != noneStill, "\(id): the island selection changes the frame")
            #expect(bridgeStill != noneStill, "\(id): the bridge selection changes the frame")
            if steps > Self.previewSteps {
                let pendingSteps: Int = Self.previewSteps
                #expect(previewStill != previewSelected, "\(id): the preview at +\(pendingSteps) changes the frame")
            }

            try Self.publish(islandStill, name: "\(id)-island", folder: folder)
            try Self.publish(bridgeStill, name: "\(id)-bridge", folder: folder)
            try Self.publish(previewStill, name: "\(id)-preview", folder: folder)
        }
    }
}
#endif
