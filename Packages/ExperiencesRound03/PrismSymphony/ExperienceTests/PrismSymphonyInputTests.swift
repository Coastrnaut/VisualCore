// PrismSymphonyInputTests — feature R03-G03-06 T-R03G0306-022 (agent F) (FR-R03G0306-006, 007, 008, 011, 012;
// SC-R03G0306-004, 007, 008; US4; spec clarifications 3 and 5; research D5, D6; data-model.md §PrismKeyCommand,
// §Accessibility elements; contracts/interaction.md). The iOS bridge of the pure controller and the highlighted and
// previewed frames:
//   - inputViewMatchesThePureController (FR-007, FR-008; SC-004): `PrismSymphonyInputView` over ps-041 (four
//     adjustable prisms, the fixed prism 4, two chord rings) at its start state, 390 × 844 points, tick 1:
//       - 22 key commands, in table order, with the inputs and modifier flags of `PrismSymphonyInputMap.bindings`
//         (and of the data-model table spelled with the UIKit constants); a sequence that uses every command kind,
//         each sent through the view's key command, gives the outputs of the pure
//         `PrismSymphonyInteraction.command(_:state:tick:)`;
//       - one accessibility element per prism and per ring (identifier scene-object-<id>, prism p → p, ring j →
//         100 + j) with the input map's label, value and trait, framed from the shared projection of the part
//         meshes (`SceneControls.elements(pickables:viewProjection:viewport:)`, grown only where smaller than the
//         touch target); a projection shifted by 10 NDC widths hides every element; "Reset view" only after a
//         camera drag on empty space;
//       - incrementing twice and activating the first adjustable prism's element, its "Check" custom action,
//         activating ring 0's element and the fixed prism's element each give the actions, selection, pending count
//         and announcements of the pure `accessibility(_:control:state:tick:)`; accessibility focus on prism 1 and on
//         ring 1 equals `select(prism:state:)` and `select(ring:state:)`;
//       - a synthetic twist on the first adjustable prism of 2.25 step travels, a tap on ring 0 (with the double-tap
//         window run out through `time(now:)`), a camera drag on empty space and the container's "Reset view" each
//         give the pure controller's outputs, selection and orbit.
//     Prints `PROBE input-view keys=<n> elements=<n> …`.
//   - highlightOnTheFallbackChangesNothing (clarification 5): with the lit program forced to fail, `setHighlight`
//     leaves the unlit frame byte-equal.
//   - selectionAndPreviewStills (FR-006, FR-012; SC-007, SC-008): ps-001, ps-041 and ps-081 at their target setting,
//     beat 0, tier 0, 512 × 512 px. The measured pixels of a part are those its own mesh covers under the framing
//     camera and no other part's mesh covers, eroded by 1 px (the masks of PrismSymphonyLitStillTests). On the lit
//     drawing alone (no glow, so the glow cannot tint the part) the first adjustable prism highlighted at
//     `highlightGain` raises its mean sRGB-encoded luminance (Rec. 709 weights on the encoded bytes) by ≥ 0.05 and
//     keeps its mean hue within 15° of the encoded glass role hue; ring 0 highlighted does the same against its
//     encoded chord colour (the hue check is skipped and counted where that colour is nearly grey). Through the
//     presentation (with the glow) three stills are drawn: the prism selection, the ring selection and the preview:
//     the `PrismSceneCache` snapshot at `previewSettings` after selecting the prism and two pending steps up (only
//     that prism's part changes; it equals a fresh compile), with the prism highlight kept. Each still prints
//     `PROBE input-still <id>-<kind> sha256=<hex>` (kind prism, ring or preview) and, when `VC_WRITE_STILLS` names
//     a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>-<kind>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-008 (agent K) (research D9, lift M8): the stills folder is the shared
// `RegressionFixtures.stillsFolder` (VC_WRITE_STILLS, nil when unset or empty, as the publish guard skipped it);
// every PROBE line and written still is unchanged.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import PrismSymphonyExperience

/// Collects every output the input view hands to `onOutput` (test only).
@MainActor final class PrismOutputLog {
    var outputs: [PrismInteractionOutput] = []

    func record(_ output: PrismInteractionOutput) {
        outputs.append(output)
    }
}

@Suite(.serialized) @MainActor struct PrismSymphonyInputTests {
    /// The phone viewport of the input view, points.
    static let viewport: Vec2 = Vec2(390, 844)
    /// The caller tick of every event.
    static let tick: Int = 1
    /// The level of the input-view checks: four adjustable prisms, one fixed prism, two rings.
    static let inputID: String = "ps-041"
    /// The first ring id (ring j has id 100 + j), as `PrismSymphonyPicking` numbers the ring pickables.
    static let ringBase: Int = 100
    /// The rows of the key table.
    static let keyRows: Int = 22
    /// The still edge in pixels.
    static let size: Int = 512
    /// The levels drawn as selection and preview stills.
    static let stillIDs: [String] = ["ps-001", "ps-041", "ps-081"]
    /// The least encoded-luminance rise of the highlighted part (SC-007).
    static let luminanceRise: Double = 0.05
    /// The largest hue distance of the highlighted part from its role or chord hue, degrees (SC-007).
    static let hueTolerance: Double = 15
    /// A reference colour whose encoded channels spread less than this has no stable hue (the check is skipped).
    static let leastSpread: Double = 0.05
    /// The largest frame difference between the view's elements and the pure model, points.
    static let frameTolerance: Double = 0.5
    /// A model frame at least this wide and high is never grown to the touch target (44 pt by default, at most
    /// about 88 pt at the largest text size), so the view's element equals it.
    static let ungrownSize: Double = 88
    /// The least number of measured pixels of a part in a still.
    static let minimumPartPixels: Int = 20
    /// The pending steps of the preview still.
    static let previewSteps: Int = 2

    /// The level, start state, snapshot and pickables of one input-view case.
    struct Fixture {
        let level: PrismSymphonyLevel
        let state: PrismSymphonyState
        let snapshot: PrismSceneSnapshot
        let pickables: [Pickable]
    }

    /// The flattened outputs of a run: actions, announcements and cues, in order.
    struct Flat: Equatable {
        var actions: [PrismSymphonyAction] = []
        var announcements: [String] = []
        var cues: [RejectCue] = []
    }

    // MARK: - Helpers

    /// `id` at its start state, compiled at tier 0, with its pickables.
    static func fixture(_ id: String = PrismSymphonyInputTests.inputID) throws -> Fixture {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(id, in: curriculum)
        let play: PrismSymphonyPlay = PrismSymphonyPlay(level: entry.level)
        let snapshot: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(entry.level,
                                                                                settings: play.state.settings,
                                                                                tier: 0)
        return Fixture(level: entry.level, state: play.state, snapshot: snapshot,
                       pickables: PrismSymphonyPicking.pickables(snapshot))
    }

    /// A fresh input view over `fixture` at the phone viewport, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: PrismSymphonyInputView, log: PrismOutputLog) {
        let log: PrismOutputLog = PrismOutputLog()
        let view: PrismSymphonyInputView = PrismSymphonyInputView()
        view.frame = CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y)
        view.layoutIfNeeded()
        view.onOutput = { (output: PrismInteractionOutput) in
            log.record(output)
        }
        view.update(level: fixture.level, snapshot: fixture.snapshot, state: fixture.state, tick: tick)
        return (view, log)
    }

    /// A fresh pure controller over `fixture`.
    static func makePure(_ fixture: Fixture) -> PrismSymphonyInteraction {
        PrismSymphonyInteraction(level: fixture.level, snapshot: fixture.snapshot)
    }

    /// The actions, announcements and cues of `outputs`, in order.
    static func flat(_ outputs: [PrismInteractionOutput]) -> Flat {
        var out: Flat = Flat()
        for output in outputs {
            out.actions.append(contentsOf: output.actions)
            for item in output.feedback {
                switch item {
                case .announce(let text): out.announcements.append(text)
                case .cue(let cue, _): out.cues.append(cue)
                }
            }
        }
        return out
    }

    /// Checks that the view and the pure controller agree on actions, selection, pending count and orbit, and (with
    /// `feedback`) on the announcements and cues.
    static func expectParity(_ label: String, view: PrismSymphonyInputView, log: PrismOutputLog,
                             pure: PrismSymphonyInteraction, pureOutputs: [PrismInteractionOutput],
                             feedback: Bool = true) {
        let seen: Flat = flat(log.outputs)
        let wanted: Flat = flat(pureOutputs)
        #expect(seen.actions == wanted.actions, "\(label): actions \(seen.actions) vs \(wanted.actions)")
        if feedback {
            #expect(seen.announcements == wanted.announcements,
                    "\(label): announcements \(seen.announcements) vs \(wanted.announcements)")
            #expect(seen.cues == wanted.cues, "\(label): cues \(seen.cues) vs \(wanted.cues)")
        }
        #expect(view.interaction?.selection == pure.selection, "\(label): selection")
        #expect(view.interaction?.pending == pure.pending, "\(label): pending count")
        #expect(view.interaction?.orbit == pure.orbit, "\(label): orbit")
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
    static func pick(_ fixture: Fixture, _ touch: Vec2, camera: OrbitCamera) -> PrismPickTarget {
        PrismSymphonyPicking.target(at: touch, viewport: viewport, camera: camera, pickables: fixture.pickables,
                                    level: fixture.level,
                                    touchRadius: PrismSymphonyInputSettings.standard.touchRadius).target
    }

    /// A view point that picks adjustable prism `prism` at `camera`, with the prism's twist there (nil: screen +x
    /// travel) and, when there is a twist, at least 30 pt from its projected centre.
    static func prismTouch(_ fixture: Fixture, prism: Int,
                           camera: OrbitCamera) -> (touch: Vec2, twist: RingTwist?)? {
        let radius: Double = PrismSymphonyInputSettings.standard.touchRadius
        for world in points(of: prism, in: fixture.pickables, limit: 96) {
            let touch: Vec2 = screen(world, camera: camera)
            guard inside(touch), pick(fixture, touch, camera: camera) == .prism(prism) else { continue }
            let twist: RingTwist? = PrismSymphonyPicking.twist(prism: prism, near: world, level: fixture.level,
                                                               viewport: viewport, camera: camera,
                                                               minimumExtent: radius)
            if let twist {
                guard (touch - twist.centre).length > 30 else { continue }
            }
            return (touch, twist)
        }
        return nil
    }

    /// A view point that picks ring `ring` at `camera`.
    static func ringTouch(_ fixture: Fixture, ring: Int, camera: OrbitCamera) -> Vec2? {
        for world in points(of: ringBase + ring, in: fixture.pickables, limit: 96) {
            let touch: Vec2 = screen(world, camera: camera)
            if inside(touch), pick(fixture, touch, camera: camera) == .ring(ring) { return touch }
        }
        return nil
    }

    /// A view point near a corner or edge that picks nothing at `camera`.
    static func emptyTouch(_ fixture: Fixture, camera: OrbitCamera) -> Vec2? {
        let candidates: [Vec2] = [Vec2(20, 20), Vec2(370, 20), Vec2(20, 824), Vec2(370, 824), Vec2(195, 30),
                                  Vec2(195, 814)]
        for touch in candidates where pick(fixture, touch, camera: camera) == .empty { return touch }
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
    static func elements(_ view: PrismSymphonyInputView) -> [Int: UIAccessibilityElement] {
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
    static func containerNames(_ view: PrismSymphonyInputView) -> [String] {
        var names: [String] = []
        for action in view.accessibilityCustomActions ?? [] { names.append(action.name) }
        return names
    }

    /// `"<input>#<modifier raw value>"` of a key command.
    static func keyName(_ input: String, _ flags: UIKeyModifierFlags) -> String {
        "\(input.debugDescription)#\(flags.rawValue)"
    }

    /// The data-model key table spelled with the UIKit constants: 22 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        var table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("r", []), ("r", .shift), (UIKeyCommand.inputRightArrow, []),
            (UIKeyCommand.inputLeftArrow, []), ("\r", []), (UIKeyCommand.inputEscape, []), ("z", .command),
            ("z", shiftCommand), ("r", .command), (" ", []), ("0", []),
        ]
        for digit in 1...9 { table.append((String(digit), [])) }
        var out: Set<String> = []
        for (input, flags) in table { out.insert(keyName(input, flags)) }
        return out
    }

    /// The view's key command of `command`, or nil.
    static func key(for command: PrismKeyCommand, in keys: [UIKeyCommand]) -> UIKeyCommand? {
        for key in keys where PrismSymphonyInputView.command(of: key) == command { return key }
        return nil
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

    /// The coverage of every part of `snapshot` at `size` × `size` under the framing camera, in part order.
    static func partCovers(_ snapshot: PrismSceneSnapshot, size: Int) -> [[Bool]] {
        let matrix: Mat4 = PrismSymphonyLitStillTests.viewProjection(snapshot)
        var out: [[Bool]] = []
        for part in snapshot.parts {
            out.append(ProjectedCoverage.mask([part.mesh], viewProjection: matrix, size: size).cells)
        }
        return out
    }

    /// The measured pixel indices of part (`kind`, `index`): covered by its own mesh and by no other part's mesh,
    /// eroded by 1 px.
    static func partPixels(_ kind: PrismPartKind, _ index: Int, snapshot: PrismSceneSnapshot, covers: [[Bool]],
                           size: Int) -> [Int] {
        let count: Int = size * size
        var own: [Bool] = [Bool](repeating: false, count: count)
        var others: [Bool] = [Bool](repeating: false, count: count)
        for (i, part) in snapshot.parts.enumerated() where i < covers.count {
            let mine: Bool = part.kind == kind && part.index == index
            let cover: [Bool] = covers[i]
            for p in 0..<min(count, cover.count) where cover[p] {
                if mine { own[p] = true } else { others[p] = true }
            }
        }
        var cells: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count { cells[p] = own[p] && !others[p] }
        let eroded: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
        var out: [Int] = []
        for p in 0..<count where eroded.cells[p] { out.append(p) }
        return out
    }

    /// The mean sRGB-encoded luminance (Rec. 709 weights on the encoded channels) and the mean encoded colour of
    /// `pixels` in `image`.
    static func statistics(_ image: StillImage, pixels: [Int]) -> (encoded: Double, colour: SIMD3<Double>) {
        var encoded: Double = 0
        var colour: SIMD3<Double> = .zero
        for p in pixels {
            let o: Int = p * 4
            guard o + 2 < image.rgba.count else { continue }
            let c: SIMD3<Double> = SIMD3<Double>(Double(image.rgba[o]), Double(image.rgba[o + 1]),
                                                 Double(image.rgba[o + 2])) / 255
            encoded += 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
            colour += c
        }
        guard !pixels.isEmpty else { return (0, .zero) }
        let n: Double = Double(pixels.count)
        return (encoded / n, colour / n)
    }

    /// `linear` encoded to sRGB per channel.
    static func encoded(_ linear: SIMD3<Double>) -> SIMD3<Double> {
        let encode: (Double) -> Double = PrismSymphonyLitStillTests.encode
        return SIMD3<Double>(encode(linear.x), encode(linear.y), encode(linear.z))
    }

    /// The hue of `reference` (sRGB-encoded), or nil when its channels spread less than `leastSpread`.
    static func stableHue(_ reference: SIMD3<Double>) -> Double? {
        let spread: Double = max(reference.x, max(reference.y, reference.z))
            - min(reference.x, min(reference.y, reference.z))
        guard spread >= leastSpread else { return nil }
        return PrismSymphonyLitStillTests.hue(reference)
    }

    /// The rise of the mean encoded luminance of `pixels` from `plain` to `highlighted`, and the hue distance of the
    /// highlighted mean colour from `reference` (nil when either hue is undefined).
    static func highlightChange(plain: StillImage, highlighted: StillImage, pixels: [Int],
                                reference: Double?) -> (rise: Double, hue: Double?) {
        let off: (encoded: Double, colour: SIMD3<Double>) = statistics(plain, pixels: pixels)
        let on: (encoded: Double, colour: SIMD3<Double>) = statistics(highlighted, pixels: pixels)
        var distance: Double? = nil
        if let reference, let measured = PrismSymphonyLitStillTests.hue(on.colour) {
            distance = PrismSymphonyLitStillTests.hueDistance(measured, reference)
        }
        return (on.encoded - off.encoded, distance)
    }

    /// The mean linear colour of `pixels` in `image` (each sRGB-encoded channel decoded first).
    static func linearMean(_ image: StillImage, pixels: [Int]) -> SIMD3<Double> {
        let decode: (UInt8) -> Double = { (byte: UInt8) -> Double in
            let c: Double = Double(byte) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        var sum: SIMD3<Double> = .zero
        var count: Int = 0
        for p in pixels {
            let o: Int = p * 4
            guard o + 2 < image.rgba.count else { continue }
            sum += SIMD3<Double>(decode(image.rgba[o]), decode(image.rgba[o + 1]), decode(image.rgba[o + 2]))
            count += 1
        }
        return count == 0 ? .zero : sum / Double(count)
    }

    /// The hue distance of the highlight's lift (the mean linear colour of `pixels` with the highlight minus the
    /// mean without it) from the hue of `reference` (linear), or nil when either hue is undefined. The glass pixel
    /// also holds the thin film and the specular, so the lift, not the lit pixel, carries the role hue the shading
    /// twin adds (plan.md §Implementation decisions).
    static func liftHueDistance(plain: StillImage, highlighted: StillImage, pixels: [Int],
                                reference: SIMD3<Double>) -> Double? {
        let lift: SIMD3<Double> = linearMean(highlighted, pixels: pixels) - linearMean(plain, pixels: pixels)
        guard let measured = PrismSymphonyLitStillTests.hue(lift),
              let wanted = PrismSymphonyLitStillTests.hue(reference) else { return nil }
        return PrismSymphonyLitStillTests.hueDistance(measured, wanted)
    }

    // MARK: - Input view (FR-007, FR-008; SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let fixture: Fixture = try Self.fixture()
        let level: PrismSymphonyLevel = fixture.level
        let state: PrismSymphonyState = fixture.state
        let adjustable: [Int] = level.adjustablePrisms
        #expect(adjustable.count >= 2, "\(Self.inputID): at least two adjustable prisms: \(adjustable)")
        let fixed: Int? = (0..<level.prisms.count).first { (p: Int) -> Bool in !level.prisms[p].isAdjustable }
        #expect(fixed != nil, "\(Self.inputID): a fixed prism")
        #expect(level.junctions.count >= 2, "\(Self.inputID): two rings")
        guard let first = adjustable.first, adjustable.count >= 2, level.junctions.count >= 2 else { return }

        // Key commands: the table, in order, and every command through its key equals the pure controller.
        let keyed: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        let bindings: [SceneKeyBinding<PrismKeyCommand>] = PrismSymphonyInputMap.bindings
        #expect(bindings.count == Self.keyRows, "the key table has \(Self.keyRows) rows: \(bindings.count)")
        #expect(commands.count == bindings.count, "key commands: \(commands.count)")
        var keys: Set<String> = []
        for (row, command) in commands.enumerated() {
            let name: String = Self.keyName(command.input ?? "", command.modifierFlags)
            keys.insert(name)
            guard row < bindings.count else { continue }
            let binding: SceneKeyBinding<PrismKeyCommand> = bindings[row]
            let want: String = Self.keyName(binding.input, SceneKeyCommands.modifierFlags(binding.modifiers))
            #expect(name == want, "row \(row): \(name) vs \(want)")
            #expect(PrismSymphonyInputView.command(of: command) == binding.command, "row \(row): command")
        }
        #expect(keys.count == commands.count, "every key command is unique")
        #expect(keys == Self.expectedKeys(), "key table: \(keys.sorted())")
        let sequence: [PrismKeyCommand] = [.nextPrism, .pendingUp, .pendingUp, .apply, .nextRing, .previousRing,
                                           .previousPrism, .place(3), .apply, .nextPrism, .pendingDown,
                                           .clearPending, .undo, .redo, .restart, .check, .resetView]
        var pureKeys: PrismSymphonyInteraction = Self.makePure(fixture)
        var pureKeyOutputs: [PrismInteractionOutput] = []
        var unbound: [PrismKeyCommand] = []
        for command in sequence {
            guard let key = Self.key(for: command, in: commands),
                  let routed = PrismSymphonyInputView.command(of: key) else {
                unbound.append(command)
                continue
            }
            keyed.view.perform(routed)
            pureKeyOutputs.append(pureKeys.command(command, state: state, tick: Self.tick))
        }
        #expect(unbound.isEmpty, "every command of the sequence has a key: \(unbound)")
        #expect(Self.flat(pureKeyOutputs).actions.count >= 6, "the key sequence sends actions")
        #expect(keyed.log.outputs == pureKeyOutputs, "keyboard outputs equal the pure controller's")
        Self.expectParity("keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per prism and ring, labelled, valued, framed from the shared projection.
        let fresh: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
        guard let interaction = fresh.view.interaction else {
            Issue.record("the view made no interaction on update")
            return
        }
        let camera: OrbitCamera = interaction.camera
        let viewProjection: Mat4 = camera.viewProjection(aspect: Self.viewport.x / Self.viewport.y)
        let controlList: [ObjectControl] = PrismSymphonyInputMap.controls(level: level, state: state, pending: nil)
        let controls: SceneControls = try SceneControls(controlList)
        let model: [SceneElement] = controls.elements(pickables: fixture.pickables, viewProjection: viewProjection,
                                                      viewport: Self.viewport)
        var wantIDs: Set<Int> = []
        for prism in 0..<level.prisms.count { wantIDs.insert(prism) }
        for ring in 0..<level.junctions.count { wantIDs.insert(Self.ringBase + ring) }
        var modelIDs: Set<Int> = []
        var visible: Int = 0
        for element in model {
            modelIDs.insert(element.id)
            if !element.isHidden { visible += 1 }
        }
        #expect(modelIDs == wantIDs, "one control per prism and ring: \(modelIDs.sorted())")
        #expect(visible == model.count, "every prism and ring is visible at the authored view")
        let before: [Int: UIAccessibilityElement] = Self.elements(fresh.view)
        #expect(Set(before.keys) == wantIDs, "elements \(before.keys.sorted()) for \(wantIDs.sorted())")
        #expect(!Self.containerNames(fresh.view).contains(SceneAccessibility.resetViewName),
                "no Reset view before the camera moves")
        for want in model where !want.isHidden {
            guard let element = before[want.id] else {
                Issue.record("control \(want.id) has no element")
                continue
            }
            let frame: CGRect = element.accessibilityFrameInContainerSpace
            let f: SceneFrame = want.frame
            #expect(frame.width > 0 && frame.height > 0, "control \(want.id): empty frame \(frame)")
            let holds: Bool = Double(frame.minX) <= f.x + Self.frameTolerance
                && Double(frame.minY) <= f.y + Self.frameTolerance
                && Double(frame.maxX) >= f.x + f.width - Self.frameTolerance
                && Double(frame.maxY) >= f.y + f.height - Self.frameTolerance
            #expect(holds, "control \(want.id): element \(frame) holds the projected part \(f)")
            if f.width >= Self.ungrownSize && f.height >= Self.ungrownSize {
                let dx: Double = abs(Double(frame.minX) - f.x)
                let dy: Double = abs(Double(frame.minY) - f.y)
                let dw: Double = abs(Double(frame.width) - f.width)
                let dh: Double = abs(Double(frame.height) - f.height)
                #expect(max(max(dx, dy), max(dw, dh)) <= Self.frameTolerance, "control \(want.id): \(frame) vs \(f)")
            }
            let label: String = element.accessibilityLabel ?? ""
            let value: String = element.accessibilityValue ?? ""
            let traits: UIAccessibilityTraits = element.accessibilityTraits
            if want.id >= Self.ringBase {
                let ring: Int = want.id - Self.ringBase
                #expect(label == PrismSymphonyInputMap.ringLabel(ring, level: level), "ring \(ring): label \(label)")
                // R03-G03-07 T-R03G0307-017: the sound word, then the three arriving hues.
                #expect(value.hasPrefix("sounding, hues ") || value.hasPrefix("silent, hues "),
                        "ring \(ring): value \(value)")
                #expect(traits.contains(.staticText) && !traits.contains(.button),
                        "ring \(ring): a static element, not a button")
            } else {
                #expect(label == PrismSymphonyInputMap.prismLabel(want.id, level: level),
                        "prism \(want.id): label \(label)")
                #expect(value.hasPrefix("transfer +"), "prism \(want.id): value \(value)")
                let adjustableTrait: Bool = traits.contains(.adjustable)
                #expect(adjustableTrait == level.prisms[want.id].isAdjustable, "prism \(want.id): trait")
                if !level.prisms[want.id].isAdjustable {
                    #expect(traits.contains(.staticText) && !traits.contains(.button),
                            "fixed prism \(want.id): a static element, not a button")
                }
            }
            #expect(value == want.value, "control \(want.id): value \(value) vs \(want.value)")
        }

        // A part outside the view gives a hidden element (the projection shifted 10 NDC widths to the right).
        let shifted: Mat4 = Mat4.translation(Vec3(10, 0, 0)) * viewProjection
        let outside: [SceneElement] = controls.elements(pickables: fixture.pickables, viewProjection: shifted,
                                                        viewport: Self.viewport)
        var hidden: Int = 0
        for element in outside where element.isHidden { hidden += 1 }
        #expect(hidden == model.count, "every part outside the view is hidden: \(hidden) of \(model.count)")

        // Increment twice and activate the first adjustable prism: the pure accessibility path.
        if let element = before[first] {
            element.accessibilityIncrement()
            element.accessibilityIncrement()
            _ = element.accessibilityActivate()
        } else {
            Issue.record("prism \(first) has no element")
        }
        var pureA11y: PrismSymphonyInteraction = Self.makePure(fixture)
        var pureA11yOutputs: [PrismInteractionOutput] = []
        pureA11yOutputs.append(pureA11y.accessibility(.increment, control: first, state: state, tick: Self.tick))
        pureA11yOutputs.append(pureA11y.accessibility(.increment, control: first, state: state, tick: Self.tick))
        pureA11yOutputs.append(pureA11y.accessibility(.activate, control: first, state: state, tick: Self.tick))
        let a11yActions: [PrismSymphonyAction] = Self.flat(pureA11yOutputs).actions
        #expect(a11yActions.count == 1, "the accessibility turn is one action: \(a11yActions)")
        Self.expectParity("accessibility prism", view: fresh.view, log: fresh.log, pure: pureA11y,
                          pureOutputs: pureA11yOutputs)

        // The "Check" custom action of the prism's element sends the commit, as the pure named action.
        let named: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
        var check: UIAccessibilityCustomAction? = nil
        for action in Self.elements(named.view)[first]?.accessibilityCustomActions ?? []
            where action.name == PrismSymphonyInputMap.checkAction {
            check = action
        }
        #expect(check != nil, "prism \(first) offers \(PrismSymphonyInputMap.checkAction)")
        if let check, let handler = check.actionHandler { _ = handler(check) }
        var pureNamed: PrismSymphonyInteraction = Self.makePure(fixture)
        let pureNamedOutputs: [PrismInteractionOutput] = [
            pureNamed.accessibility(.named(PrismSymphonyInputMap.checkAction), control: first, state: state,
                                    tick: Self.tick),
        ]
        #expect(Self.flat(pureNamedOutputs).actions == [.commit(tick: Self.tick)], "Check commits")
        Self.expectParity("accessibility check", view: named.view, log: named.log, pure: pureNamed,
                          pureOutputs: pureNamedOutputs)

        // Activating ring 0 selects it and reads it (the pure path announces the ring reading).
        let ringed: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
        _ = Self.elements(ringed.view)[Self.ringBase]?.accessibilityActivate()
        var pureRing: PrismSymphonyInteraction = Self.makePure(fixture)
        let pureRingOutputs: [PrismInteractionOutput] = [
            pureRing.accessibility(.activate, control: Self.ringBase, state: state, tick: Self.tick),
        ]
        #expect(pureRing.selection == .ring(0), "activating ring 0 selects it")
        Self.expectParity("accessibility ring", view: ringed.view, log: ringed.log, pure: pureRing,
                          pureOutputs: pureRingOutputs)

        // Activating the fixed prism announces its fixed text and sends nothing.
        if let fixed {
            let locked: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
            _ = Self.elements(locked.view)[fixed]?.accessibilityActivate()
            var pureFixed: PrismSymphonyInteraction = Self.makePure(fixture)
            let pureFixedOutputs: [PrismInteractionOutput] = [
                pureFixed.accessibility(.activate, control: fixed, state: state, tick: Self.tick),
            ]
            #expect(Self.flat(pureFixedOutputs).announcements == [PrismSymphonyInputMap.fixedText(fixed,
                                                                                                    level: level)],
                    "the fixed prism reads its fixed text")
            Self.expectParity("accessibility fixed prism", view: locked.view, log: locked.log, pure: pureFixed,
                              pureOutputs: pureFixedOutputs)
        }

        // Accessibility focus on prism 1 and on ring 1 selects them, as the pure select paths.
        let focused: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
        let second: Int = adjustable[1]
        var pureFocus: PrismSymphonyInteraction = Self.makePure(fixture)
        focused.view.accessibilityFocus(id: second)
        _ = pureFocus.select(prism: second, state: state)
        #expect(focused.view.interaction?.selection == pureFocus.selection, "focus on prism \(second)")
        focused.view.accessibilityFocus(id: Self.ringBase + 1)
        _ = pureFocus.select(ring: 1, state: state)
        #expect(focused.view.interaction?.selection == pureFocus.selection, "focus on ring 1")
        #expect(pureFocus.selection == .ring(1), "focus selects ring 1")

        // A synthetic twist on the first adjustable prism over 2.25 step travels: one action on that prism.
        let twisted: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
        let touch: (touch: Vec2, twist: RingTwist?)? = Self.prismTouch(fixture, prism: first, camera: camera)
        #expect(touch != nil, "a view point picks prism \(first)")
        var twistAction: String = "none"
        if let touch {
            let arc: Double = PrismSymphonyInputSettings.standard.stepTravel * 0.375
            let events: [PointerEvent] = Self.twistDrag(from: touch.touch, twist: touch.twist, arc: arc, moves: 6)
            var pure: PrismSymphonyInteraction = Self.makePure(fixture)
            var pureOutputs: [PrismInteractionOutput] = []
            for event in events {
                twisted.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: Self.viewport, snapshot: fixture.snapshot,
                                               state: state, tick: Self.tick))
            }
            let sent: [PrismSymphonyAction] = Self.flat(pureOutputs).actions
            #expect(sent.count == 1, "a prism twist gives one action: \(sent)")
            if let action = sent.first {
                switch action {
                case .turn(let prism, _, _), .set(let prism, _, _):
                    #expect(prism == first, "the twist moves prism \(first): \(action)")
                default:
                    Issue.record("the twist sent \(action)")
                }
                twistAction = "\(action)"
            }
            #expect(twisted.log.outputs == pureOutputs, "pointer outputs equal the pure controller's")
            Self.expectParity("pointer twist", view: twisted.view, log: twisted.log, pure: pure,
                              pureOutputs: pureOutputs)
        }

        // A tap on ring 0, with the double-tap window run out: ring 0 selected and read, as the pure controller.
        let tapped: (view: PrismSymphonyInputView, log: PrismOutputLog) = Self.makeView(fixture)
        let ringPoint: Vec2? = Self.ringTouch(fixture, ring: 0, camera: camera)
        #expect(ringPoint != nil, "a view point picks ring 0")
        if let ringPoint {
            let events: [PointerEvent] = [
                PointerEvent(id: 1, phase: .began, location: ringPoint, timestamp: 1),
                PointerEvent(id: 1, phase: .ended, location: ringPoint, timestamp: 1.05),
            ]
            var pure: PrismSymphonyInteraction = Self.makePure(fixture)
            var pureOutputs: [PrismInteractionOutput] = []
            for event in events {
                tapped.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: Self.viewport, snapshot: fixture.snapshot,
                                               state: state, tick: Self.tick))
            }
            tapped.view.time(now: 2)
            pureOutputs.append(pure.time(now: 2))
            #expect(pure.selection == .ring(0), "a tap on ring 0 selects it")
            Self.expectParity("pointer tap", view: tapped.view, log: tapped.log, pure: pure,
                              pureOutputs: pureOutputs)
        }

        // A camera drag on empty space moves the orbit and offers "Reset view"; no action; reset returns the view.
        let empty: Vec2? = Self.emptyTouch(fixture, camera: camera)
        #expect(empty != nil, "a corner of the view picks nothing")
        var reset: Bool = false
        if let empty {
            let dx: Double = empty.x < Self.viewport.x / 2 ? 20 : -20
            var pure: PrismSymphonyInteraction = Self.makePure(fixture)
            var pureOutputs: [PrismInteractionOutput] = []
            for event in Self.drag(from: empty, step: Vec2(dx, 0), moves: 4) {
                fresh.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: Self.viewport, snapshot: fixture.snapshot,
                                               state: state, tick: Self.tick))
            }
            #expect(fresh.view.interaction?.orbit.isMoved == true, "the camera drag moved the orbit")
            #expect(Self.flat(pureOutputs).actions.isEmpty, "a camera drag gives no action")
            #expect(fresh.view.interaction?.orbit == pure.orbit, "camera drag: orbit")
            reset = Self.containerNames(fresh.view).contains(SceneAccessibility.resetViewName)
            #expect(reset, "Reset view after a camera drag")
            var resetAction: UIAccessibilityCustomAction? = nil
            for action in fresh.view.accessibilityCustomActions ?? []
                where action.name == SceneAccessibility.resetViewName {
                resetAction = action
            }
            if let resetAction, let handler = resetAction.actionHandler { _ = handler(resetAction) }
            _ = pure.command(.resetView, state: state, tick: Self.tick)
            #expect(fresh.view.interaction?.orbit == pure.orbit, "Reset view: orbit")
            #expect(fresh.view.interaction?.orbit.isMoved == false, "Reset view returns the authored view")
            #expect(!Self.containerNames(fresh.view).contains(SceneAccessibility.resetViewName),
                    "no Reset view once the camera is back")
        }
        print("PROBE input-view keys=\(commands.count) elements=\(before.count) prisms=\(level.prisms.count) "
              + "rings=\(level.junctions.count) hidden=\(hidden) twist=\(twistAction) reset=\(reset)")
    }

    // MARK: - Fallback (clarification 5)

    @Test func highlightOnTheFallbackChangesNothing() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry("ps-001", in: curriculum)
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry)
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                       settings: entry.target, look: look,
                                                                       reduceFlashing: false)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = PrismSymphonyLitStillTests.workSize
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason != nil, "the forced program failure falls back to the unlit drawing")
        let prism: Int = entry.level.adjustablePrisms.first ?? 0
        drawing.setHighlight(.prism(prism), gain: PrismSymphonyInputSettings.standard.highlightGain)
        let highlighted: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(highlighted == plain, "no highlight is drawn on the fallback")
        print("PROBE input-fallback-highlight equal=\(highlighted == plain)")
        PrismSymphonyLitStillTests.finish(host, "fallback-highlight")
    }

    // MARK: - Selection and preview stills (FR-006, FR-012; SC-007, SC-008)

    @Test func selectionAndPreviewStills() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let gain: Double = PrismSymphonyInputSettings.standard.highlightGain
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let glassHue: Double? = Self.stableHue(Self.encoded(PrismColorRole.prism.linear))
        #expect(glassHue != nil, "the glass role has a hue")
        var skippedHues: Int = 0
        for id in Self.stillIDs {
            let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(id, in: curriculum)
            let level: PrismSymphonyLevel = entry.level
            guard let prism = level.adjustablePrisms.first, !level.junctions.isEmpty else {
                Issue.record("\(id): no adjustable prism or no ring")
                continue
            }
            var cache: PrismSceneCache = PrismSceneCache(level: level)
            let snapshot: PrismSceneSnapshot = try cache.snapshot(settings: entry.target, tier: 0)
            let state: PrismSymphonyState = PrismSymphonyState(levelFingerprint: level.fingerprint,
                                                               settings: entry.target, movesSpent: 0, lastTick: 0,
                                                               status: .playing)

            // The selections and the preview setting from the pure controller.
            var selecting: PrismSymphonyInteraction = PrismSymphonyInteraction(level: level, snapshot: snapshot)
            _ = selecting.select(prism: prism, state: state)
            let prismSelection: PrismSelection? = selecting.selection
            #expect(prismSelection == .prism(prism), "\(id): prism \(prism) is selected")
            for _ in 0..<Self.previewSteps { _ = selecting.command(.pendingUp, state: state, tick: Self.tick) }
            #expect(selecting.pending == PrismPendingStep(prism: prism, steps: Self.previewSteps),
                    "\(id): pending \(String(describing: selecting.pending))")
            let previewSettings: PrismSettings = selecting.previewSettings(state)
            let count: Int = level.prisms[prism].allowed.count
            let wanted: Int = (entry.target.indices[prism] + Self.previewSteps) % count
            #expect(previewSettings.indices[prism] == wanted, "\(id): preview index \(previewSettings.indices)")
            var others: [Int] = previewSettings.indices
            others[prism] = entry.target.indices[prism]
            #expect(others == entry.target.indices, "\(id): only prism \(prism) changes")
            var ringing: PrismSymphonyInteraction = PrismSymphonyInteraction(level: level, snapshot: snapshot)
            _ = ringing.select(ring: 0, state: state)
            let ringSelection: PrismSelection? = ringing.selection
            #expect(ringSelection == .ring(0), "\(id): ring 0 is selected")

            let preview: PrismSceneSnapshot = try cache.snapshot(settings: previewSettings, tier: 0)
            let fresh: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(level, settings: previewSettings,
                                                                                  tier: 0)
            #expect(preview.digest == fresh.digest, "\(id): the cached preview equals a fresh compile")
            let changed: [PrismPartKey]? = PrismSymphonyLitStillTests.changedParts(snapshot, preview)
            #expect(changed == [PrismPartKey(kind: .prism, index: prism)],
                    "\(id): the preview changes only prism \(prism)'s part: \(String(describing: changed))")

            // The measured pixels of the prism and of ring 0.
            let covers: [[Bool]] = Self.partCovers(snapshot, size: Self.size)
            let prismPixels: [Int] = Self.partPixels(.prism, prism, snapshot: snapshot, covers: covers,
                                                     size: Self.size)
            let ringPixels: [Int] = Self.partPixels(.ring, 0, snapshot: snapshot, covers: covers, size: Self.size)
            #expect(prismPixels.count >= Self.minimumPartPixels, "\(id): prism \(prism) has \(prismPixels.count) px")
            #expect(ringPixels.count >= Self.minimumPartPixels, "\(id): ring 0 has \(ringPixels.count) px")
            let states: PrismRingStates = PrismRingStates(level: level, settings: entry.target)
            let chord: SIMD3<Double> = states.chord.isEmpty ? PrismLook.unsoundedGrey : states.chord[0]
            let chordHue: Double? = Self.stableHue(Self.encoded(chord))

            // (1) The lit drawing alone: plain, prism highlighted, ring highlighted.
            let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: level,
                                                                           settings: entry.target, look: look,
                                                                           reduceFlashing: false)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setHighlight(prismSelection, gain: gain)
            let litPrism: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            drawing.setHighlight(ringSelection, gain: gain)
            let litRing: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")

            // (2) The presentation with the glow: prism selection, ring selection, preview.
            let scene: EffectScene = try PrismSymphonyLitStillTests.presentation(entry, snapshot,
                                                                                 settings: entry.target, tier: 0)
            guard let shown = PrismSymphonyLitStillTests.litDrawing(in: scene) else {
                Issue.record("\(id): the presentation holds no lit drawing")
                PrismSymphonyLitStillTests.finish(host, id)
                continue
            }
            shown.setBeat(0)
            host.replaceScene(scene)
            let glowPlain: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            shown.setHighlight(prismSelection, gain: gain)
            let prismStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            shown.setHighlight(ringSelection, gain: gain)
            let ringStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            shown.setHighlight(prismSelection, gain: gain)
            shown.update(snapshot: preview, level: level, settings: previewSettings)
            let previewStill: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            PrismSymphonyLitStillTests.finish(host, id)

            let prismChange: (rise: Double, hue: Double?) = Self.highlightChange(
                plain: plain, highlighted: litPrism, pixels: prismPixels, reference: glassHue)
            let ringChange: (rise: Double, hue: Double?) = Self.highlightChange(
                plain: plain, highlighted: litRing, pixels: ringPixels, reference: chordHue)
            let glowPrism: (rise: Double, hue: Double?) = Self.highlightChange(
                plain: glowPlain, highlighted: prismStill, pixels: prismPixels, reference: glassHue)
            let glowRing: (rise: Double, hue: Double?) = Self.highlightChange(
                plain: glowPlain, highlighted: ringStill, pixels: ringPixels, reference: chordHue)
            let format: (Double?) -> String = { (value: Double?) -> String in
                value.map { (v: Double) -> String in String(format: "%.2f", v) } ?? "nil"
            }
            print("PROBE input-highlight \(id) prism=\(prism) px=\(prismPixels.count) "
                  + "rise=\(String(format: "%.4f", prismChange.rise)) hue=\(format(prismChange.hue)) "
                  + "glow-rise=\(String(format: "%.4f", glowPrism.rise)) ring px=\(ringPixels.count) "
                  + "rise=\(String(format: "%.4f", ringChange.rise)) hue=\(format(ringChange.hue)) "
                  + "glow-rise=\(String(format: "%.4f", glowRing.rise))")
            #expect(prismChange.rise >= Self.luminanceRise,
                    "\(id): prism encoded luminance rose by \(prismChange.rise)")
            #expect(ringChange.rise >= Self.luminanceRise,
                    "\(id): ring 0 encoded luminance rose by \(ringChange.rise)")
            let prismLift: Double? = Self.liftHueDistance(plain: plain, highlighted: litPrism, pixels: prismPixels,
                                                          reference: PrismColorRole.prism.linear)
            print("PROBE input-highlight-lift \(id) prism-hue=\(format(prismLift)) "
                  + "still-hue=\(format(prismChange.hue))")
            if let distance = prismLift {
                #expect(distance <= Self.hueTolerance,
                        "\(id): the prism highlight lift is \(distance)° from the glass hue")
            } else {
                Issue.record("\(id): the highlighted prism has no measurable hue")
            }
            if chordHue == nil {
                skippedHues += 1
            } else if let distance = ringChange.hue {
                #expect(distance <= Self.hueTolerance, "\(id): highlighted ring 0 \(distance)° from its chord hue")
            } else {
                Issue.record("\(id): the highlighted ring has no measurable hue")
            }
            #expect(glowPrism.rise > 0, "\(id): the presented prism brightens: \(glowPrism.rise)")
            #expect(glowRing.rise > 0, "\(id): the presented ring brightens: \(glowRing.rise)")
            #expect(prismStill != glowPlain, "\(id): the prism highlight changes the frame")
            #expect(ringStill != glowPlain, "\(id): the ring highlight changes the frame")
            #expect(previewStill != prismStill, "\(id): the preview at +\(Self.previewSteps) changes the frame")

            try Self.publish(prismStill, name: "\(id)-prism", folder: folder)
            try Self.publish(ringStill, name: "\(id)-ring", folder: folder)
            try Self.publish(previewStill, name: "\(id)-preview", folder: folder)
        }
        print("PROBE input-still-hue skipped=\(skippedHues)")
    }
}
#endif
