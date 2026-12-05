// ColorAlchemySpiresInputTests — feature R03-G05-06 T-R03G0506-028 (agent K) (FR-R03G0506-004, 006 … 010;
// SC-R03G0506-004, 007, 008; US3, US4; research D5, D6, D7; data-model.md §SpireKeyCommand, §Accessibility elements;
// contracts/interaction.md §ColorAlchemySpiresExperience (iOS)). The iOS bridge of the pure controller and the
// highlighted stills, modelled on HarmonicArchipelagoInputTests (R03-G04-06):
//   - inputViewMatchesThePureController (FR-007 … 010; SC-004): `ColorAlchemySpiresInputView` over cas-001 and cas-041
//     at their start states, 844 × 390 points (landscape, the transcripts' viewport):
//       - 22 key commands in table order with the inputs and modifier flags of `ColorAlchemySpiresInputMap.bindings`
//         and of the data-model table spelled with the UIKit constants, each titled
//         `ColorAlchemySpiresInputView.title(_:)` (22 distinct titles) and routed back by `command(of:)`; a sequence
//         that uses all 14 command kinds, each sent through `perform(_:)` after resolving its key, gives the outputs,
//         selection, armed kind, carry and camera of the pure `command(_:state:tick:)`;
//       - one accessibility element per cell (id c: a plinth adjustable, a rock or fixed spire static text), per tray
//         kind (id 300 + k, a button) and per beam (id 100 + b, static text), with the input map's label and value,
//         frames at least the 44-pt touch target holding the view's own model frame, `elementIDs` in model order; no
//         "Reset view" until a camera drag on empty space, then "Reset view", which returns the authored camera;
//       - by the UIKit element and by `performAccessibility(id:action:)`: increment twice and activate the first
//         plinth; activate tray kind 0, beam 0 and (when the level has one) a rock or fixed spire; "Check" on the first
//         plinth; "Lift top disc" on the first plinth holding discs (when there is one): each the pure
//         `accessibility(_:control:state:tick:)` outputs;
//       - synthetic pointer events through `send(_:)`: a tap on the first plinth a view point picks (the double-tap
//         window run out through `time(now:)`), a carry from tray slot 0 to the first plinth that takes kind 0 (its
//         preview, before release, `ColorAlchemySpiresField.apply` of that place; one `.place` on release) and a
//         camera drag on empty space: each the pure `handle(_:viewport:snapshot:state:tick:)` outputs.
//     View points of a part are projected triangle centroids of its mesh that `ColorAlchemySpiresPicking.pick` names
//     as that part (the host interaction tests' brute force is not repeated here; the picker's own agreement with it is
//     SceneTests' `PROBE picking`). Prints `PROBE input-view <id> keys=<n> elements=<n> cells=<n> kinds=<n> beams=<n>
//     tap=<selection> carry=<action> reset=<bool>`.
//   - highlightStills (FR-006; SC-007, SC-008): cas-001, cas-041 and cas-081 at their start stacks (the play's first
//     picture), tier 0, beat 0, 512 × 512 px. On the lit drawing alone (no glow): the first plinth whose stone shows
//     ≥ 20 measured pixels selected at the standard gain raises the mean sRGB-encoded luminance (Rec. 709 weights on
//     the encoded bytes) of the cell's measured pixels by ≥ 0.05, and the hue of the stone's lift (mean linear colour
//     with the highlight minus without it) lies within 15° of `SpireShading.stoneColor`; the first beam with ≥ 20
//     measured pixels (an unheld one first) selected raises its pixels by ≥ 0.05 (a held beam, already near the fit's
//     top: > 0); kind 0 armed raises its tray slot glass (the tray triangles of code 1) by ≥ 0.05; clearing the
//     highlight restores the plain frame and, after a frame, every part's program class is its base class. The
//     measured pixels of a part are those its own mesh covers under the framing camera and no other part's (or other
//     class's) mesh covers, eroded by 1 px. The pure controller at 512 × 512 carrying tray slot 0 over the preview
//     plinth (the first plinth that takes kind 0) previews `ColorAlchemySpiresField.apply` of that place with kind 0
//     armed. Through the presentation (`effectScene`, with the glow) four stills are drawn: the cell selection, the
//     beam selection, kind 0 armed and the carry preview (the preview stacks with kind 0 armed); each prints
//     `PROBE input-still <id>-<kind> sha256=<hex>` (kind cell, beam, armed or preview) and, when `VC_WRITE_STILLS`
//     names a folder (`RegressionFixtures.stillsFolder`; the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written
//     there as <id>-<kind>.png.
//   - unhighlightedLitStillsAreUnchanged (SC-007): the five R03-G05-05 lit still levels at their target stacks, tier
//     0, 512 × 512 px, through the presentation: a highlight set and cleared (and one at gain 0) draws the frame of a
//     presentation that never had one, and its PNG's SHA-256 equals the R03-G05-05 lit still (`pinnedLitStills`, the
//     stored stills of docs/apps/color-alchemy-spires/stills-lit, identical on iOS 27 and iOS 26). Prints
//     `PROBE input-unhighlighted <id> sha256=<hex> equal=<bool>`.
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops. The only
// use of an internal accessor not yet in the drawing goes through the `programClass` seam below.
#if os(iOS)
import ColorAlchemySpiresCore
import Foundation
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import ColorAlchemySpiresExperience
@testable import ColorAlchemySpiresScene

/// Collects every output the input view hands to `onOutput` (test only).
@MainActor final class SpireOutputLog {
    var outputs: [SpireInteractionOutput] = []

    func record(_ output: SpireInteractionOutput) {
        outputs.append(output)
    }
}

@Suite(.serialized) @MainActor struct ColorAlchemySpiresInputTests {
    /// The input view's viewport, points (landscape, the host transcripts' viewport).
    static let viewport: Vec2 = Vec2(844, 390)
    /// The levels of the input-view checks.
    static let inputIDs: [String] = ["cas-001", "cas-041"]
    /// The rows of the key table (14 kinds in 22 bindings).
    static let keyRows: Int = 22
    /// The still edge in pixels.
    static let size: Int = 512
    /// The levels drawn as highlight stills.
    static let stillIDs: [String] = ["cas-001", "cas-041", "cas-081"]
    /// The least encoded-luminance rise of a highlighted part (SC-007).
    static let luminanceRise: Double = 0.05
    /// The largest hue distance of the cell's lift from the stone role hue, degrees (SC-007).
    static let hueTolerance: Double = 15
    /// The largest frame difference between the view's elements and its model, points.
    static let frameTolerance: Double = 0.5
    /// The least element edge: the shared touch target (research D7: frames grown to 44 points).
    static let touchTarget: Double = 44
    /// The least number of measured pixels of a part in a still.
    static let minimumPartPixels: Int = 20
    /// The edge margin of a usable view point, points.
    static let margin: Double = 20
    /// The most triangle centroids tried per part when resolving a view point.
    static let centroidLimit: Int = 400
    /// The moves of a synthetic carry or camera drag.
    static let dragMoves: Int = 8
    /// The armed kind of the stills and the carry.
    static let armedKind: Int = 0
    /// The R03-G05-05 lit stills' SHA-256 (docs/apps/color-alchemy-spires/stills-lit/ios27 and ios26, equal).
    static let pinnedLitStills: [String: String] = [
        "cas-001": "6216a9f6906f4d4a17c4d8effc64603c55d7448ac8bdf5bbe4523ae117b1f044",
        "cas-021": "e2cf14f23dd907e2ebdc14df25e714ead9afd8a4974e77d962a48da873d32f84",
        "cas-041": "3e4a01c663324cf53fad12d3dd3cfb78913c55ab5830402b55c9ba6625b1435f",
        "cas-061": "27ee8f57d67aba328a2ff1b20822586348c36289eb47d96926fca1a0008e08a7",
        "cas-081": "cfa76317fb012ea97d0db8bbb089ea1063a9b8c522a10e2148e4042ccd6cd42f",
    ]

    /// The level, start state, start snapshot and pickables of one case.
    struct Fixture {
        let entry: SpireCurriculumEntry
        let level: ColorAlchemySpiresLevel
        let state: ColorAlchemySpiresState
        let snapshot: SpireSceneSnapshot
        let pickables: [Pickable]
    }

    // MARK: - Seams

    /// The program class the shared drawing built for part (`kind`, `index`), nil when none is built. ASSUMED
    /// internal accessor of the lit drawing (one line over the private `parts.programClass(for:)`):
    /// `func programClass(_ kind: SpirePartKind, _ index: Int) -> Int?`.
    static func programClass(_ drawing: ColorAlchemySpiresLitDrawing, _ kind: SpirePartKind, _ index: Int) -> Int? {
        drawing.programClass(kind, index)
    }

    // MARK: - Helpers

    /// `id` at its start state, compiled at its start stacks and tier 0, with its pickables.
    static func fixture(_ id: String, curriculum: SpireCurriculum) throws -> Fixture {
        let entry: SpireCurriculumEntry = try ColorAlchemySpiresLitStillTests.entry(id, in: curriculum)
        let play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: entry.level)
        let snapshot: SpireSceneSnapshot = try ColorAlchemySpiresLitStillTests.scene(
            entry, stacks: play.state.stacks, tier: 0)
        return Fixture(entry: entry, level: entry.level, state: play.state, snapshot: snapshot,
                       pickables: ColorAlchemySpiresPicking.pickables(snapshot))
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: ColorAlchemySpiresInputView, log: SpireOutputLog) {
        let log: SpireOutputLog = SpireOutputLog()
        let view: ColorAlchemySpiresInputView = ColorAlchemySpiresInputView()
        view.frame = CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: SpireInteractionOutput) in
            log.record(output)
        }
        view.update(level: fixture.level, snapshot: fixture.snapshot, state: fixture.state)
        return (view, log)
    }

    /// A fresh pure controller over `fixture` framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture, view: Vec2 = ColorAlchemySpiresInputTests.viewport)
        -> ColorAlchemySpiresInteraction {
        ColorAlchemySpiresInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                                      aspect: view.x / view.y)
    }

    /// The pure `time(now:)` output as the view delivers it: nil when quiet and nothing changed (the view sends
    /// nothing then).
    static func pureTime(_ pure: inout ColorAlchemySpiresInteraction, now: Double) -> SpireInteractionOutput? {
        let selection: SpireSelection? = pure.selection
        let armed: Int? = pure.armed
        let carry: SpireCarry? = pure.carry
        let output: SpireInteractionOutput = pure.time(now: now)
        let quiet: Bool = output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
        if quiet, output.selection == selection, output.armed == armed, output.carry == carry { return nil }
        return output
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [SpireInteractionOutput]) -> [ColorAlchemySpiresAction] {
        var out: [ColorAlchemySpiresAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// Checks that the view and the pure controller agree on every output, the selection, the armed kind, the carry
    /// and the camera.
    static func expectParity(_ label: String, view: ColorAlchemySpiresInputView, log: SpireOutputLog,
                             pure: ColorAlchemySpiresInteraction, pureOutputs: [SpireInteractionOutput]) {
        #expect(actions(log.outputs) == actions(pureOutputs),
                "\(label): actions \(actions(log.outputs)) vs \(actions(pureOutputs))")
        #expect(log.outputs == pureOutputs, "\(label): outputs equal the pure controller's")
        let mine: ColorAlchemySpiresInteraction? = view.interaction
        #expect(mine?.selection == pure.selection, "\(label): selection")
        #expect(mine?.armed == pure.armed, "\(label): armed kind")
        #expect(mine?.carry == pure.carry, "\(label): carry")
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
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera, view: Vec2) -> SpirePick {
        ColorAlchemySpiresPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                       level: fixture.level, touchRadius: SpireInputSettings.standard.touchRadius)
    }

    /// Whether part `part` carries pick `wanted` (a cell's plinth, rock or fixed part, a beam's part, the tray for a
    /// slot).
    static func carries(_ part: SpireScenePart, _ wanted: SpirePick) -> Bool {
        switch wanted {
        case .cell(let cell): return part.index == cell && part.kind != .beam && part.kind != .tray
        case .beam(let beam): return part.kind == .beam && part.index == beam
        case .slot: return part.kind == .tray
        case .none: return false
        }
    }

    /// A view point that `ColorAlchemySpiresPicking.pick` names `wanted` at `camera` in `view`: the projected
    /// centroid of one of the part's triangles (at most `centroidLimit`, evenly strided; for a slot only triangles
    /// whose centroid's world x lies in that slot), or nil.
    static func partPoint(_ fixture: Fixture, _ wanted: SpirePick, camera: OrbitCamera,
                          view: Vec2 = ColorAlchemySpiresInputTests.viewport) -> Vec2? {
        for part in fixture.snapshot.parts where carries(part, wanted) {
            let mesh: Mesh = part.mesh
            let count: Int = mesh.triangleCount
            guard count > 0 else { continue }
            let stride: Int = max(1, count / centroidLimit)
            var t: Int = 0
            while t < count {
                let a: Vec3 = mesh.positions[Int(mesh.indices[t * 3])]
                let b: Vec3 = mesh.positions[Int(mesh.indices[t * 3 + 1])]
                let c: Vec3 = mesh.positions[Int(mesh.indices[t * 3 + 2])]
                let centroid: Vec3 = Vec3((a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3, (a.z + b.z + c.z) / 3)
                t += stride
                if case .slot(let kind) = wanted,
                   ColorAlchemySpiresPicking.slot(atWorldX: centroid.x, kinds: fixture.level.tray.count) != kind {
                    continue
                }
                guard let point = screen(centroid, camera: camera, view: view), inside(point, view: view) else {
                    continue
                }
                if pick(fixture, point, camera: camera, view: view) == wanted { return point }
            }
        }
        return nil
    }

    /// The first point of a coarse scan of `view` that picks nothing at `camera`, or nil.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = ColorAlchemySpiresInputTests.viewport) -> Vec2? {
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

    /// A one-pointer drag: down at `start` at time `t0`, `moves` evenly spaced moves to `end` 1/60 s apart, then up
    /// at `end` (no up when `release` is false).
    static func drag(from start: Vec2, to end: Vec2, moves: Int, t0: Double, release: Bool = true) -> [PointerEvent] {
        var events: [PointerEvent] = [PointerEvent(id: 1, phase: .began, location: start, timestamp: t0)]
        for i in 1...moves {
            let f: Double = Double(i) / Double(moves)
            let p: Vec2 = Vec2(start.x + (end.x - start.x) * f, start.y + (end.y - start.y) * f)
            events.append(PointerEvent(id: 1, phase: .moved, location: p, timestamp: t0 + Double(i) / 60))
        }
        if release {
            events.append(PointerEvent(id: 1, phase: .ended, location: end,
                                       timestamp: t0 + Double(moves + 1) / 60))
        }
        return events
    }

    /// The view's object elements (UIKit elements whose identifier is scene-object-<id>), by id.
    static func elements(_ view: ColorAlchemySpiresInputView) -> [Int: UIAccessibilityElement] {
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
    static func containerNames(_ view: ColorAlchemySpiresInputView) -> [String] {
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

    /// The data-model key table spelled with the UIKit constants: 22 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        var table: [(String, UIKeyModifierFlags)] = [
            (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputUpArrow, []),
            (UIKeyCommand.inputDownArrow, []), ("\t", []), ("\t", .shift), ("b", []), ("b", .shift), ("\r", []),
            ("\u{8}", []), (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand), ("r", .command),
            (" ", []), ("0", []),
        ]
        for digit in 1...6 { table.append((String(digit), [])) }
        var out: Set<String> = []
        for (input, flags) in table { out.insert(keyName(input, flags)) }
        return out
    }

    /// The view's key command of `command`, or nil.
    static func key(for command: SpireKeyCommand, in keys: [UIKeyCommand]) -> UIKeyCommand? {
        for key in keys where ColorAlchemySpiresInputView.command(of: key) == command { return key }
        return nil
    }

    /// The name of a command's kind (14 kinds).
    static func kindName(_ command: SpireKeyCommand) -> String {
        switch command {
        case .move: return "move"
        case .nextPlinth: return "nextPlinth"
        case .previousPlinth: return "previousPlinth"
        case .nextBeam: return "nextBeam"
        case .previousBeam: return "previousBeam"
        case .arm: return "arm"
        case .place: return "place"
        case .lift: return "lift"
        case .clear: return "clear"
        case .undo: return "undo"
        case .redo: return "redo"
        case .restart: return "restart"
        case .check: return "check"
        case .resetView: return "resetView"
        }
    }

    /// The expected traits of control `control` of `level` (research D7).
    static func expectedTraits(_ control: ObjectControl, level: ColorAlchemySpiresLevel) -> UIAccessibilityTraits {
        if control.id >= 0, control.id < level.cells.count {
            return level.cells[control.id].kind == .plinth ? .adjustable : .staticText
        }
        if control.id >= ColorAlchemySpiresPicking.trayElementBase { return .button }
        return .staticText
    }

    /// The first plinth (row-major) that takes kind `kind` at `stacks`, or nil.
    static func takingPlinth(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks, kind: Int) -> Int? {
        for cell in 0..<level.cells.count where level.isBuildable(cell) {
            if ColorAlchemySpiresField.apply(.place(cell: cell, kind: kind), to: stacks, in: level) != nil {
                return cell
            }
        }
        return nil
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

    /// The measured pixels of the parts of `snapshot` that `keep` selects (every other part excluded).
    static func partPixels(_ snapshot: SpireSceneSnapshot, size: Int,
                           keep: (SpireScenePart) -> Bool) -> [Int] {
        var own: [Mesh] = []
        var others: [Mesh] = []
        for part in snapshot.parts {
            if keep(part) { own.append(part.mesh) } else { others.append(part.mesh) }
        }
        return exclusivePixels(own, others: others,
                               matrix: ColorAlchemySpiresLitStillTests.viewProjection(snapshot), size: size)
    }

    /// The measured pixels of the code-`code` triangles of the coded part (`kind`, `index`) (`stone` true: of its
    /// stone class instead): every other part and every other code of the part excluded.
    static func codedPixels(_ snapshot: SpireSceneSnapshot, coded: [SpireScenePart], kind: SpirePartKind,
                            index: Int, code: Int?, size: Int) -> [Int] {
        var own: [Mesh] = []
        var others: [Mesh] = []
        for part in coded {
            guard part.kind == kind, part.index == index else {
                others.append(part.mesh)
                continue
            }
            if let code {
                for (c, mesh) in ColorAlchemySpiresLitStillTests.codeSplit(part.mesh) {
                    if c == code { own.append(mesh) } else { others.append(mesh) }
                }
            } else {
                for (partClass, mesh) in ColorAlchemySpiresLitStillTests.split(part.mesh) {
                    if partClass == .stone { own.append(mesh) } else { others.append(mesh) }
                }
            }
        }
        return exclusivePixels(own, others: others,
                               matrix: ColorAlchemySpiresLitStillTests.viewProjection(snapshot), size: size)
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
        let table: [Double] = ColorAlchemySpiresLitStillTests.decodeTable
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

    /// The hue distance of the highlight's lift over `pixels` from the hue of `reference`, or nil when either hue is
    /// undefined.
    static func liftHueDistance(plain: StillImage, lit: StillImage, pixels: [Int],
                                reference: SIMD3<Double>) -> Double? {
        let lift: SIMD3<Double> = linearMean(lit, pixels: pixels) - linearMean(plain, pixels: pixels)
        guard let measured = HueReading.hue(lift), let wanted = HueReading.hue(reference) else { return nil }
        return HueReading.distance(measured, wanted)
    }

    /// The printed value of an optional reading.
    static func format(_ value: Double?) -> String {
        guard let value else { return "nil" }
        return String(format: "%.4f", value)
    }

    // MARK: - Input view (FR-007 … 010; SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        for id in Self.inputIDs {
            try Self.checkInputView(try Self.fixture(id, curriculum: curriculum))
        }
    }

    /// The input-view checks of the file header on `fixture`.
    static func checkInputView(_ fixture: Fixture) throws {
        let level: ColorAlchemySpiresLevel = fixture.level
        let state: ColorAlchemySpiresState = fixture.state
        let id: String = level.id
        let tick: Int = state.lastTick
        var plinths: [Int] = []
        var others: [Int] = []
        for cell in 0..<level.cells.count {
            if level.isBuildable(cell) {
                plinths.append(cell)
            } else if level.grid.contains(cell) {
                others.append(cell)
            }
        }
        #expect(!plinths.isEmpty && !level.tray.isEmpty && !level.beams.isEmpty, "\(id): plinths, tray and beams")
        guard let firstPlinth = plinths.first, !level.tray.isEmpty, !level.beams.isEmpty else { return }

        // Key commands: the table in order, titles, routing, and every kind through its key equals the pure path.
        let keyed: (view: ColorAlchemySpiresInputView, log: SpireOutputLog) = makeView(fixture)
        #expect(keyed.view.tick == tick, "\(id): the view stamps the state's last tick")
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        let bindings: [SceneKeyBinding<SpireKeyCommand>] = ColorAlchemySpiresInputMap.bindings
        #expect(bindings.count == keyRows, "the key table has \(keyRows) rows: \(bindings.count)")
        #expect(commands.count == bindings.count, "\(id): key commands \(commands.count)")
        var keys: Set<String> = []
        var titles: Set<String> = []
        var kinds: Set<String> = []
        for (row, command) in commands.enumerated() {
            let name: String = keyName(command.input ?? "", command.modifierFlags)
            keys.insert(name)
            titles.insert(command.title)
            guard row < bindings.count else { continue }
            let binding: SceneKeyBinding<SpireKeyCommand> = bindings[row]
            kinds.insert(kindName(binding.command))
            let want: String = keyName(binding.input, SceneKeyCommands.modifierFlags(binding.modifiers))
            #expect(name == want, "row \(row): \(name) vs \(want)")
            #expect(ColorAlchemySpiresInputView.command(of: command) == binding.command, "row \(row): command")
            #expect(ColorAlchemySpiresInputMap.command(input: binding.input, modifiers: binding.modifiers)
                    == binding.command, "row \(row): the input map routes its own row")
            #expect(command.title == ColorAlchemySpiresInputView.title(binding.command), "row \(row): title")
            #expect(!command.title.isEmpty, "row \(row): a discoverability title")
        }
        #expect(keys.count == commands.count, "every key command is unique")
        #expect(keys == expectedKeys(), "key table: \(keys.sorted())")
        #expect(titles.count == keyRows, "\(titles.count) distinct titles")
        #expect(kinds.count == 14, "14 command kinds: \(kinds.sorted())")
        let sequence: [SpireKeyCommand] = [
            .move(dx: 1, dy: 0), .move(dx: 0, dy: 1), .move(dx: -1, dy: 0), .move(dx: 0, dy: -1), .nextPlinth,
            .arm(1), .place, .undo, .redo, .lift, .previousPlinth, .nextBeam, .previousBeam, .arm(2), .clear, .clear,
            .restart, .check, .resetView,
        ]
        var pureKeys: ColorAlchemySpiresInteraction = makePure(fixture)
        var pureKeyOutputs: [SpireInteractionOutput] = []
        var unbound: [SpireKeyCommand] = []
        var usedKinds: Set<String> = []
        for command in sequence {
            guard let key = Self.key(for: command, in: commands),
                  let routed = ColorAlchemySpiresInputView.command(of: key) else {
                unbound.append(command)
                continue
            }
            usedKinds.insert(kindName(routed))
            keyed.view.perform(routed)
            pureKeyOutputs.append(pureKeys.command(command, state: state, tick: tick))
        }
        #expect(unbound.isEmpty, "\(id): every command of the sequence has a key: \(unbound)")
        #expect(usedKinds.count == 14, "\(id): the sequence uses all 14 kinds: \(usedKinds.sorted())")
        #expect(actions(pureKeyOutputs).count >= 4, "\(id): the key sequence sends actions")
        expectParity("\(id) keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per cell, tray kind and beam, labelled, valued, traited and framed.
        let fresh: (view: ColorAlchemySpiresInputView, log: SpireOutputLog) = makeView(fixture)
        guard let interaction = fresh.view.interaction else {
            Issue.record("\(id): the view made no interaction on update")
            return
        }
        let authored: OrbitCamera = interaction.camera
        let controls: [ObjectControl] = ColorAlchemySpiresInputMap.controls(level: level, state: state, armed: nil)
        let wanted: Int = level.cells.count + level.tray.count + level.beams.count
        #expect(controls.count == wanted, "\(id): \(controls.count) controls, \(wanted) expected")
        var ids: Set<Int> = []
        for control in controls { ids.insert(control.id) }
        var expectedIDs: Set<Int> = []
        for cell in 0..<level.cells.count { expectedIDs.insert(cell) }
        for kind in 0..<level.tray.count { expectedIDs.insert(ColorAlchemySpiresPicking.trayElementBase + kind) }
        for beam in 0..<level.beams.count { expectedIDs.insert(ColorAlchemySpiresPicking.beamBase + beam) }
        #expect(ids == expectedIDs, "\(id): control ids \(ids.sorted())")
        let before: [Int: UIAccessibilityElement] = elements(fresh.view)
        let model: [SceneElement] = fresh.view.accessibilityModel
        #expect(model.count == controls.count, "\(id): model \(model.count), controls \(controls.count)")
        var visibleIDs: [Int] = []
        for entry in model where !entry.isHidden { visibleIDs.append(entry.id) }
        #expect(fresh.view.elementIDs == visibleIDs, "\(id): elementIDs follow the visible model")
        #expect(visibleIDs.count == controls.count,
                "\(id): every element is visible at the authored view: \(visibleIDs.count) of \(controls.count)")
        #expect(before.count == visibleIDs.count, "\(id): \(before.count) UIKit elements")
        #expect(!fresh.view.showsResetView, "\(id): no Reset view before the camera moves")
        #expect(!containerNames(fresh.view).contains(SceneAccessibility.resetViewName), "\(id): no Reset view action")
        for control in controls {
            guard let element = before[control.id] else {
                Issue.record("\(id): control \(control.id) (\(control.label)) has no element")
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

        // Element activation: the UIKit element and the view entry give the pure accessibility outputs.
        var accessCases: [(name: String, control: Int, steps: [ControlAction])] = [
            ("plinth step", firstPlinth, [.increment, .increment, .activate]),
            ("tray kind", ColorAlchemySpiresPicking.trayElementBase, [.activate]),
            ("beam", ColorAlchemySpiresPicking.beamBase, [.activate]),
            ("check", firstPlinth, [.named(ColorAlchemySpiresInputMap.checkAction)]),
        ]
        if let other = others.first { accessCases.append(("rock or fixed", other, [.activate])) }
        for cell in plinths where !state.stacks.cells[cell].isEmpty {
            accessCases.append(("lift", cell, [.named(ColorAlchemySpiresInputMap.liftAction)]))
            break
        }
        for access in accessCases {
            let byElement: (view: ColorAlchemySpiresInputView, log: SpireOutputLog) = makeView(fixture)
            let byEntry: (view: ColorAlchemySpiresInputView, log: SpireOutputLog) = makeView(fixture)
            var pure: ColorAlchemySpiresInteraction = makePure(fixture)
            var pureOutputs: [SpireInteractionOutput] = []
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
            switch access.name {
            case "tray kind":
                if state.trayLeft[0] > 0 { #expect(pure.armed == 0, "\(id): activating kind 1 arms it") }
            case "beam":
                #expect(pure.selection == .beam(0), "\(id): activating beam 1 selects it")
            case "check":
                #expect(actions(pureOutputs) == [.commit(tick: tick)], "\(id): Check commits")
            case "lift":
                #expect(actions(pureOutputs) == [.lift(cell: access.control, tick: tick)], "\(id): Lift top disc")
            default:
                break
            }
        }

        // A tap on the first plinth a view point picks: selected and read once the double-tap window ran out.
        var tapped: String = "none"
        var tapPlinth: (cell: Int, point: Vec2)? = nil
        for cell in plinths where tapPlinth == nil {
            if let point = partPoint(fixture, .cell(cell), camera: authored) { tapPlinth = (cell, point) }
        }
        #expect(tapPlinth != nil, "\(id): a view point picks a plinth")
        if let tapPlinth {
            let view: (view: ColorAlchemySpiresInputView, log: SpireOutputLog) = makeView(fixture)
            var pure: ColorAlchemySpiresInteraction = makePure(fixture)
            var pureOutputs: [SpireInteractionOutput] = []
            let events: [PointerEvent] = [
                PointerEvent(id: 1, phase: .began, location: tapPlinth.point, timestamp: 1),
                PointerEvent(id: 1, phase: .ended, location: tapPlinth.point, timestamp: 1.05),
            ]
            for event in events {
                view.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            view.view.time(now: 3)
            if let timed = pureTime(&pure, now: 3) { pureOutputs.append(timed) }
            #expect(pure.selection == .cell(tapPlinth.cell), "\(id): the tap selects plinth \(tapPlinth.cell)")
            #expect(actions(pureOutputs).isEmpty, "\(id): a tap with nothing armed sends no action")
            expectParity("\(id) pointer tap", view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            tapped = "cell\(tapPlinth.cell)"
        }

        // A carry from tray slot 0 to the first plinth that takes kind 0 it can reach: the preview, then one place.
        var carried: String = "none"
        let slotPoint: Vec2? = partPoint(fixture, .slot(armedKind), camera: authored)
        var target: (cell: Int, point: Vec2)? = nil
        if state.trayLeft[armedKind] > 0 {
            for cell in plinths where target == nil {
                guard ColorAlchemySpiresField.apply(.place(cell: cell, kind: armedKind), to: state.stacks,
                                                    in: level) != nil,
                      let point = partPoint(fixture, .cell(cell), camera: authored) else { continue }
                target = (cell, point)
            }
        }
        #expect(slotPoint != nil, "\(id): a view point picks tray slot 1")
        #expect(target != nil, "\(id): a view point picks a plinth that takes kind 1")
        if let slotPoint, let target {
            let view: (view: ColorAlchemySpiresInputView, log: SpireOutputLog) = makeView(fixture)
            var pure: ColorAlchemySpiresInteraction = makePure(fixture)
            var pureOutputs: [SpireInteractionOutput] = []
            let events: [PointerEvent] = drag(from: slotPoint, to: target.point, moves: dragMoves, t0: 10)
            let expected: SpireStacks? = ColorAlchemySpiresField.apply(.place(cell: target.cell, kind: armedKind),
                                                                      to: state.stacks, in: level)
            for (i, event) in events.enumerated() {
                view.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
                if i == events.count - 2 {
                    #expect(pure.previewStacks(state) == expected, "\(id): the carry previews the place")
                    #expect(view.view.interaction?.previewStacks(state) == expected, "\(id): the view previews it")
                    #expect(pure.carry == SpireCarry(source: .tray(armedKind), hover: .cell(target.cell)),
                            "\(id): carrying kind 1 over plinth \(target.cell)")
                }
            }
            let sent: [ColorAlchemySpiresAction] = actions(pureOutputs)
            #expect(sent == [.place(cell: target.cell, kind: armedKind, tick: tick)],
                    "\(id): the carry places: \(sent)")
            #expect(pure.carry == nil, "\(id): the carry ends on release")
            expectParity("\(id) pointer carry", view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            carried = sent.map { (action: ColorAlchemySpiresAction) -> String in action.controlID }
                .joined(separator: ",")
        }

        // A camera drag on empty space moves the camera and offers "Reset view"; reset returns the authored view.
        var reset: Bool = false
        let empty: Vec2? = emptyPoint(fixture, camera: authored)
        #expect(empty != nil, "\(id): a point of the view picks nothing")
        if let empty {
            let dx: Double = empty.x < viewport.x / 2 ? 120 : -120
            var pure: ColorAlchemySpiresInteraction = makePure(fixture)
            var pureOutputs: [SpireInteractionOutput] = []
            let events: [PointerEvent] = drag(from: empty, to: Vec2(empty.x + dx, empty.y), moves: dragMoves, t0: 20)
            let logged: Int = fresh.log.outputs.count
            for event in events {
                fresh.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            #expect(actions(pureOutputs).isEmpty, "\(id): a camera drag gives no action")
            #expect(Array(fresh.log.outputs.dropFirst(logged)) == pureOutputs, "\(id): camera drag outputs")
            #expect(fresh.view.interaction?.camera == pure.camera, "\(id): camera drag: camera")
            #expect(pure.camera != authored, "\(id): the camera drag moved the camera")
            reset = fresh.view.showsResetView && containerNames(fresh.view).contains(SceneAccessibility.resetViewName)
            #expect(reset, "\(id): Reset view after a camera drag")
            #expect(!elements(fresh.view).isEmpty, "\(id): the elements stay after a camera drag")
            var resetAction: UIAccessibilityCustomAction? = nil
            for action in fresh.view.accessibilityCustomActions ?? []
                where action.name == SceneAccessibility.resetViewName {
                resetAction = action
            }
            if let resetAction, let handler = resetAction.actionHandler { _ = handler(resetAction) }
            _ = pure.command(.resetView, state: state, tick: tick)
            #expect(fresh.view.interaction?.camera == pure.camera, "\(id): Reset view: camera")
            #expect(pure.camera == authored, "\(id): Reset view returns the authored view")
            #expect(!fresh.view.showsResetView, "\(id): no Reset view once the camera is back")
        }
        print("PROBE input-view \(id) keys=\(commands.count) elements=\(before.count) cells=\(level.cells.count) "
              + "kinds=\(level.tray.count) beams=\(level.beams.count) tap=\(tapped) carry=\(carried) reset=\(reset)")
    }

    // MARK: - Highlight stills (FR-006; SC-007, SC-008)

    @Test func highlightStills() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let look: SpireLook = try ColorAlchemySpiresLitStillTests.look(0)
        let gain: Double = SpireInputSettings.standard.highlightGain
        let still: Vec2 = Vec2(Double(Self.size), Double(Self.size))
        for id in Self.stillIDs {
            let fixture: Fixture = try Self.fixture(id, curriculum: curriculum)
            let level: ColorAlchemySpiresLevel = fixture.level
            let state: ColorAlchemySpiresState = fixture.state
            let start: SpireStacks = state.stacks
            let snapshot: SpireSceneSnapshot = fixture.snapshot
            let coded: [SpireScenePart] = ColorAlchemySpiresLitStillTests.coded(snapshot, level: level)
            let size: Int = Self.size

            // The measured parts: the first plinth whose stone shows, the first beam that shows (unheld first), the
            // tray glass of kind 0, and the preview plinth.
            var cell: Int? = nil
            var cellPixels: [Int] = []
            var stonePixels: [Int] = []
            for c in 0..<level.cells.count where cell == nil && level.isBuildable(c) {
                let stone: [Int] = Self.codedPixels(snapshot, coded: coded, kind: .plinth, index: c, code: nil,
                                                    size: size)
                let whole: [Int] = Self.partPixels(snapshot, size: size) { (part: SpireScenePart) -> Bool in
                    part.kind == .plinth && part.index == c
                }
                if stone.count >= Self.minimumPartPixels && whole.count >= Self.minimumPartPixels {
                    cell = c
                    cellPixels = whole
                    stonePixels = stone
                }
            }
            let held: [Bool] = ColorAlchemySpiresLitStillTests.held(level, start)
            var beam: Int? = nil
            var beamPixels: [Int] = []
            for wantHeld in [false, true] {
                for b in 0..<level.beams.count where beam == nil && held[b] == wantHeld {
                    let pixels: [Int] = Self.partPixels(snapshot, size: size) { (part: SpireScenePart) -> Bool in
                        part.kind == .beam && part.index == b
                    }
                    if pixels.count >= Self.minimumPartPixels {
                        beam = b
                        beamPixels = pixels
                    }
                }
            }
            let slotPixels: [Int] = Self.codedPixels(snapshot, coded: coded, kind: .tray, index: 0,
                                                     code: Self.armedKind + 1, size: size)
            let previewCell: Int? = Self.takingPlinth(level, stacks: start, kind: Self.armedKind)
            #expect(state.trayLeft[Self.armedKind] > 0, "\(id): kind 1 has discs left at the start")
            guard let cell, let beam, let previewCell,
                  let preview = ColorAlchemySpiresField.apply(.place(cell: previewCell, kind: Self.armedKind),
                                                              to: start, in: level) else {
                let missing: String = "\(id): cell \(String(describing: cell)), beam \(String(describing: beam)), "
                    + "preview plinth \(String(describing: previewCell))"
                Issue.record(Comment(rawValue: missing))
                continue
            }
            #expect(slotPixels.count >= Self.minimumPartPixels, "\(id): tray slot 1 shows \(slotPixels.count) px")

            // The pure controller carrying slot 0 over the preview plinth at the still's viewport previews `preview`.
            var pure: ColorAlchemySpiresInteraction = Self.makePure(fixture, view: still)
            let camera: OrbitCamera = pure.camera
            if let from = Self.partPoint(fixture, .slot(Self.armedKind), camera: camera, view: still),
               let to = Self.partPoint(fixture, .cell(previewCell), camera: camera, view: still) {
                for event in Self.drag(from: from, to: to, moves: Self.dragMoves, t0: 1, release: false) {
                    _ = pure.handle(event, viewport: still, snapshot: snapshot, state: state, tick: state.lastTick)
                }
                #expect(pure.previewStacks(state) == preview, "\(id): the carry previews kind 1 on \(previewCell)")
                #expect(pure.armed == Self.armedKind, "\(id): a carry from slot 1 arms kind 1")
                _ = pure.cancel()
            } else {
                Issue.record("\(id): no view point of slot 1 or plinth \(previewCell) at \(Self.size) px")
            }

            // (1) The lit drawing alone: plain, cell, beam, armed, cleared.
            let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
                level: level, stacks: start, look: look, reduceFlashing: false)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            // T-R03G0506-034: a highlight change recodes no mesh and builds only the variant programs it uses.
            let codings: Int = drawing.codings
            let builds: Int = drawing.programBuilds
            drawing.setHighlight(.cell(cell), armed: nil, gain: gain)
            #expect(drawing.highlight(kind: .plinth, index: cell).strength == gain, "\(id): the cell's strength")
            let litCell: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let cellClass: Int? = Self.programClass(drawing, .plinth, cell)
            drawing.setHighlight(.beam(beam), armed: nil, gain: gain)
            let litBeam: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let beamClass: Int? = Self.programClass(drawing, .beam, beam)
            drawing.setHighlight(nil, armed: Self.armedKind, gain: gain)
            #expect(drawing.highlight(kind: .tray, index: 0).code == Self.armedKind + 1, "\(id): the tray code")
            let litArmed: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let trayClass: Int? = Self.programClass(drawing, .tray, 0)
            drawing.setHighlight(nil, armed: nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(drawing.codings == codings, "\(id): no mesh recoded by the highlight (\(drawing.codings))")
            let variants: Int = drawing.programBuilds - builds
            #expect(variants >= 1 && variants <= 3, "\(id): \(variants) variant programs built (at most 3)")
            print("PROBE highlight-rebuild \(id) codings=\(drawing.codings - codings) variant-programs=\(variants)")
            #expect(cellClass == ColorAlchemySpiresShaders.spireHighlightProgram, "\(id): the cell's variant class")
            #expect(beamClass == ColorAlchemySpiresShaders.beamHighlightProgram, "\(id): the beam's variant class")
            #expect(trayClass == ColorAlchemySpiresShaders.spireHighlightProgram, "\(id): the tray's variant class")
            for part in snapshot.parts {
                let built: Int? = Self.programClass(drawing, part.kind, part.index)
                #expect(built == ColorAlchemySpiresShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is back in its base class: \(String(describing: built))")
            }
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(cleared == plain, "\(id): clearing the highlight restores the plain frame")

            // (2) The presentation with the glow: the four stills.
            let scene: EffectScene = try ColorAlchemySpiresLitStillTests.effectScene(fixture.entry, stacks: start,
                                                                                    tier: 0)
            guard let shown = ColorAlchemySpiresLitStillTests.litDrawing(in: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                ColorAlchemySpiresLitStillTests.finish(host, id)
                continue
            }
            shown.setBeat(0)
            host.replaceScene(scene)
            let noneStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.setHighlight(.cell(cell), armed: nil, gain: gain)
            let cellStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.setHighlight(.beam(beam), armed: nil, gain: gain)
            let beamStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.setHighlight(nil, armed: Self.armedKind, gain: gain)
            let armedStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.update(stacks: preview)
            let previewStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(shown.sceneReason == nil, "\(id): \(shown.sceneReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            ColorAlchemySpiresLitStillTests.finish(host, id)

            // The rises and the hue (SC-007) on the lit drawing alone.
            let cellRise: Double = Self.encodedLuminance(litCell, pixels: cellPixels)
                - Self.encodedLuminance(plain, pixels: cellPixels)
            let beamRise: Double = Self.encodedLuminance(litBeam, pixels: beamPixels)
                - Self.encodedLuminance(plain, pixels: beamPixels)
            let slotRise: Double = Self.encodedLuminance(litArmed, pixels: slotPixels)
                - Self.encodedLuminance(plain, pixels: slotPixels)
            let cellHue: Double? = Self.liftHueDistance(plain: plain, lit: litCell, pixels: stonePixels,
                                                        reference: SpireShading.stoneColor)
            print("PROBE input-selection \(id) cell=\(cell) px=\(cellPixels.count) stone-px=\(stonePixels.count) "
                  + "rise=\(Self.format(cellRise)) lift-hue=\(Self.format(cellHue)) beam=\(beam) held=\(held[beam]) "
                  + "px=\(beamPixels.count) rise=\(Self.format(beamRise)) slot-px=\(slotPixels.count) "
                  + "rise=\(Self.format(slotRise)) preview=\(previewCell)")
            #expect(cellRise >= Self.luminanceRise, "\(id): cell encoded luminance rose by \(cellRise)")
            if let distance = cellHue {
                #expect(distance <= Self.hueTolerance, "\(id): the cell's lift is \(distance)° from the stone hue")
            } else {
                Issue.record("\(id): the highlighted cell has no measurable lift hue")
            }
            if held[beam] {
                #expect(beamRise > 0, "\(id): the held beam brightens: \(beamRise)")
            } else {
                #expect(beamRise >= Self.luminanceRise, "\(id): beam encoded luminance rose by \(beamRise)")
            }
            if slotPixels.count >= Self.minimumPartPixels {
                #expect(slotRise >= Self.luminanceRise, "\(id): slot glass encoded luminance rose by \(slotRise)")
            }
            #expect(cellStill != noneStill, "\(id): the cell highlight changes the presented frame")
            #expect(beamStill != noneStill, "\(id): the beam highlight changes the presented frame")
            #expect(armedStill != noneStill, "\(id): the armed slot changes the presented frame")
            #expect(previewStill != armedStill, "\(id): the preview changes the presented frame")

            try Self.publish(cellStill, name: "\(id)-cell", folder: folder)
            try Self.publish(beamStill, name: "\(id)-beam", folder: folder)
            try Self.publish(armedStill, name: "\(id)-armed", folder: folder)
            try Self.publish(previewStill, name: "\(id)-preview", folder: folder)
        }
    }

    // MARK: - The R03-G05-05 lit stills with nothing highlighted (SC-007)

    @Test func unhighlightedLitStillsAreUnchanged() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let gain: Double = SpireInputSettings.standard.highlightGain
        let size: Int = Self.size
        for id in ColorAlchemySpiresLitStillTests.stillIDs {
            let entry: SpireCurriculumEntry = try ColorAlchemySpiresLitStillTests.entry(id, in: curriculum)
            let level: ColorAlchemySpiresLevel = entry.level
            var plinth: Int = 0
            for c in 0..<level.cells.count where level.isBuildable(c) {
                plinth = c
                break
            }
            let reference: EffectScene = try ColorAlchemySpiresLitStillTests.effectScene(entry, tier: 0)
            ColorAlchemySpiresLitStillTests.litDrawing(in: reference)?.setBeat(0)
            let host: RenderHost = try RenderHost(scene: reference)
            let never: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)

            let scene: EffectScene = try ColorAlchemySpiresLitStillTests.effectScene(entry, tier: 0)
            guard let shown = ColorAlchemySpiresLitStillTests.litDrawing(in: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                ColorAlchemySpiresLitStillTests.finish(host, id)
                continue
            }
            shown.setBeat(0)
            host.replaceScene(scene)
            shown.setHighlight(.cell(plinth), armed: 0, gain: gain)
            let highlighted: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.setHighlight(nil, armed: nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            for part in shown.snapshot?.parts ?? [] {
                let built: Int? = Self.programClass(shown, part.kind, part.index)
                #expect(built == ColorAlchemySpiresShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is in its base class after clearing")
            }
            shown.setHighlight(.beam(0), armed: 0, gain: 0)
            let zeroGain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(scene.lastError == nil && host.lastError == nil, "\(id): the host keeps presenting")
            ColorAlchemySpiresLitStillTests.finish(host, id)

            #expect(highlighted != never, "\(id): the highlight shows before it is cleared")
            #expect(cleared == never, "\(id): a cleared highlight draws the never-highlighted frame")
            #expect(zeroGain == never, "\(id): gain 0 highlights nothing")
            let hex: String = try StillProbe.record(cleared, id: id, folder: nil)
            let pinned: String = Self.pinnedLitStills[id] ?? ""
            print("PROBE input-unhighlighted \(id) sha256=\(hex) equal=\(hex == pinned)")
            #expect(hex == pinned, "\(id): the unhighlighted still is the R03-G05-05 lit still")
        }
    }
}
#endif
