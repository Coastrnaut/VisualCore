// ColorVaultsInputTests — feature R03-G16-06 T-R03G1606-033 (agent G) (US1 … US4; FR-R03G1606-003 … 008;
// SC-R03G1606-007, SC-R03G1606-008; contracts/interaction.md §ColorVaultsExperience (iOS)). The iOS side of the input:
//   - testKeyCommandsDriveThePureController, testElementsPerGateAndRoom, testElementActionsDriveThePureController,
//     testTouchesDriveThePureController, testCameraDragOffersResetView: `ColorVaultsInputView` on cv-081 (9 chambers)
//     in a 390 × 844 view gives exactly the outputs of a pure `ColorVaultsInteraction` fed the same events.
//   - testDrawingCameraIsThePickingCamera: the authored camera set explicitly gives the bytes of nil; an orbited
//     camera changes the picture, and the inner pixels a gate highlight changes are picked as that gate.
//   - testRepeatedSettingAndRefusedPreviewKeepThePicture: the same setting twice codes nothing more; a refused setting
//     keeps the picture and says why.
//   - testFallbackDrawsNoHighlight, testUncodedVaultDrawsNoRoomHighlight (T-R03G1606-047): the flat fallback and a part
//     without codes draw no highlight; the selection is still announced and a preview still shows.
//   - testSelectionAndPreviewStills: per level cv-001, cv-041, cv-081 at the start setting, authored camera, tier 0,
//     three stills of the glowing presentation: `cv-<n>-gate` (gate 1 selected), `cv-<n>-room` (chamber 1 selected)
//     and `cv-<n>-preview` (+1 pending on gate 1, nothing selected), written only when `VC_WRITE_STILLS` names a
//     folder, else compared with `inputStillDigests` where a digest is entered. The rise of each selection over the
//     plain frame on its changed pixels is measured on the lit drawing without the glow (whose halo would add dim
//     pixels): encoded luminance ≥ 0.05, or mean saturation ≥ 0.05 for a class fitted to white (`PROBE
//     input-highlight …`).
//   - testUnselectedLitStillsAreUnchanged: the five R03-G16-05 lit stills, re-rendered with nothing selected, have the
//     digests of docs/apps/color-vaults/stills-lit/ios27/SHA256SUMS (`PROBE input-lit-unchanged …`); never written.
// The pointer scripts, the sampling, the accessibility probes, the output log and the still publishing are the shared
// kits. Every host is destroyed with no leaked GPU object. No clock, no random source. Explicit types, plain loops.
#if os(iOS)
import ColorVaultsCore
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
import XCTest
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

@MainActor
final class ColorVaultsInputTests: XCTestCase {
    /// The outputs an input view delivered, in order.
    typealias OutputLog = SceneOutputLog<VaultInteractionOutput>

    /// The input view's size, points (a portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The level of the input-view tests: 9 chambers, gates 2, 3, 4, 5 and 8 pinned.
    static let inputID: String = "cv-081"
    /// The view's accessibility identifier.
    static let viewIdentifier: String = "color-vaults-input"
    /// The least rise of a highlight (SC-007).
    static let leastRise: Double = 0.05
    /// The edge of the input stills, pixels.
    static let stillSize: Int = 512
    /// The levels of the input stills (SC-008).
    static let stillIDs: [String] = ["cv-001", "cv-041", "cv-081"]
    /// The least element edge, points.
    static let touchTarget: Double = 44
    /// The largest difference between a UIKit frame and its model frame, points.
    static let frameTolerance: Double = 0.5
    /// The edge margin of a sampled view point, points.
    static let margin: Double = 20
    /// The most triangle centroids tried per pickable.
    static let centroidLimit: Int = 600
    /// The moves of a synthetic drag.
    static let dragMoves: Int = 6
    /// The travel of one sweep move in step travels: 6 × 0.25 = 1.5 steps, clamped to one.
    static let travelShare: Double = 0.25
    /// The most pixels picked per level by the camera test.
    static let pickLimit: Int = 64
    /// The standard highlight gain.
    static let gain: Double = VaultInputSettings.standard.highlightGain
    /// The picking touch radius, points.
    static let touchRadius: Double = VaultInputSettings.standard.touchRadius
    /// The twelve key titles, in table order.
    static let keyTitles: [String] = [
        "Next gate", "Previous gate", "Next room", "Previous room", "Turn gate clockwise", "Turn gate counterclockwise",
        "Clear selection", "Undo", "Redo", "Restart level", "Check", "Reset view",
    ]
    /// The PNG digests of the committed input stills, "cv-<n>-<kind>" to lowercase hex, from
    /// docs/apps/color-vaults/stills-input/ios27/SHA256SUMS (T-R03G1606-037). A still
    /// without an entry is printed, not compared.
    static let inputStillDigests: [String: String] = [
        "cv-001-gate": "a61f70c0b189eb27aa9c440d5cae946fe386d26833b6cd6fc6dd92a029e0f424",
        "cv-001-preview": "a59f6405931b4dfc77ee4521118c24bda1146d0f0279751d43d9463402503d31",
        "cv-001-room": "b20f0648f7d777c5d8fb9546f79fc8415c5a4c8ec1b54e25f4ac9abd7016e413",
        "cv-041-gate": "a4ff7a8e2251eee9f647fc36a939ed0ac8f7a9a28a26ef5e9c487b1f98419f93",
        "cv-041-preview": "8f4557f19ab4bf0fc45977cf956bd1b7b9a8d5698bc3c7c8b3c71fa32ea761d4",
        "cv-041-room": "f5ee1020649922ab502f0f477efe5b4d3d35c5da220a741815b7616758a0dc7f",
        "cv-081-gate": "e4a2d6728e98f247e1daeb4623562fdc9bdc29b301d7197fb16f202455d746f8",
        "cv-081-preview": "c5ca98bad9dea1ca1d57c449a301352a45545358773cadd8eb65db14f5a2225f",
        "cv-081-room": "c82f3be2d678b0b251d564dfece58cf6ffa60bd6ccaa5f2ba7c7c16c12575ceb"
    ]
    /// The R03-G16-05 lit stills' PNG digests: docs/apps/color-vaults/stills-lit/ios27/SHA256SUMS.
    static let pinnedLitStills: [String: String] = [
        "cv-001": "b60ade162f4eb8925f28efc51bb8244b69621c68ceee60ca1586fc4c610bec9f",
        "cv-021": "ae92aea14af6378dbad9c7877923822c9832a13586df97548d0f89cc3c5f1bcb",
        "cv-041": "e89962c24bbe7c29c5afe54cfdf1dfe5c12f50a431a2bc1fa7629482fec89125",
        "cv-061": "f797c1d0abb70196268b91912e018332a4ac915ce29edb18010a08f27d74e893",
        "cv-081": "4dc7864653434784f487cb6a3caeafae146505503f8a1f5e3d745d2dd6be71f9",
    ]

    /// One level at its start play, compiled at tier 0, with its pickables.
    struct Fixture {
        let entry: VaultCurriculumEntry
        let play: ColorVaultsPlay
        let snapshot: VaultSceneSnapshot
        let pickables: [Pickable]
        /// The tick of the events (0 before the first action).
        let tick: Int
        /// The level of the entry.
        var level: ColorVaultsLevel { entry.level }
        /// The chambers of the level.
        var chambers: Int { entry.level.parents.count }
    }

    // MARK: - Helpers

    /// `id` at its start play.
    static func fixture(_ id: String) throws -> Fixture {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try ColorVaultsLitStillTests.entry(id, in: curriculum)
        let play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
        let snapshot: VaultSceneSnapshot = try ColorVaultsLitStillTests.scene(entry, setting: play.setting, tier: 0)
        return Fixture(entry: entry, play: play, snapshot: snapshot,
                       pickables: ColorVaultsPicking.pickables(snapshot, level: entry.level), tick: play.tick ?? 0)
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: ColorVaultsInputView, log: OutputLog) {
        let view: ColorVaultsInputView = ColorVaultsInputView()
        let log: OutputLog = view.mountForTesting(viewport: viewport)
        view.update(level: fixture.level, snapshot: fixture.snapshot, play: fixture.play)
        return (view, log)
    }

    /// A fresh pure controller over `fixture`, framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture, view: Vec2 = ColorVaultsInputTests.viewport) -> ColorVaultsInteraction {
        ColorVaultsInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                               aspect: view.x / view.y)
    }

    /// The pure controller's output for `event`.
    static func handle(_ pure: inout ColorVaultsInteraction, _ event: PointerEvent, _ fixture: Fixture,
                       view: Vec2 = ColorVaultsInputTests.viewport) -> VaultInteractionOutput {
        pure.handle(event, viewport: view, snapshot: fixture.snapshot, play: fixture.play, tick: fixture.tick)
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [VaultInteractionOutput]) -> [ColorVaultsAction] {
        var out: [ColorVaultsAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// The feedback of `outputs`, in order.
    static func feedback(_ outputs: [VaultInteractionOutput]) -> [VaultFeedback] {
        var out: [VaultFeedback] = []
        for output in outputs { out.append(contentsOf: output.feedback) }
        return out
    }

    /// Checks that the view and the pure controller agree on every output, the selection, the pending turn and the
    /// camera.
    static func checkParity(_ label: String, view: ColorVaultsInputView, log: OutputLog, pure: ColorVaultsInteraction,
                            outputs: [VaultInteractionOutput]) {
        XCTAssertEqual(actions(log.outputs), actions(outputs), "\(label): actions")
        XCTAssertTrue(log.outputs == outputs, "\(label): outputs equal the pure controller's")
        XCTAssertEqual(view.interaction?.selection, pure.selection, "\(label): selection")
        XCTAssertEqual(view.interaction?.pending, pure.pending, "\(label): pending turn")
        XCTAssertTrue(view.interaction?.camera == pure.camera, "\(label): camera")
    }

    /// The pick of `point` in `view` through `camera`.
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera,
                     view: Vec2 = ColorVaultsInputTests.viewport) -> VaultPick {
        ColorVaultsPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                level: fixture.level, snapshot: fixture.snapshot, touchRadius: touchRadius)
    }

    /// A view point that `pick` names as `control` in `view` through `camera`, more than the touch radius from
    /// `centre` when one is given; nil when no sampled triangle centroid of the control's mesh does.
    static func point(of control: VaultControl, _ fixture: Fixture, camera: OrbitCamera,
                      view: Vec2 = ColorVaultsInputTests.viewport, clearOf centre: Vec2? = nil) -> Vec2? {
        guard let id = ColorVaultsPicking.id(control, snapshot: fixture.snapshot) else { return nil }
        var worlds: [Vec3] = []
        for pickable in fixture.pickables where pickable.id == id {
            guard case .mesh(let mesh) = pickable.shape else { continue }
            worlds.append(contentsOf: PickableSampling.centroids(of: mesh, limit: centroidLimit))
        }
        return PickableSampling.point(
            among: worlds, viewport: view, margin: margin, clearOf: centre, clearance: touchRadius + 1,
            project: { (world: Vec3) -> Vec2? in SceneTestGeometry.screen(world, camera, view) },
            accepts: { (point: Vec2) -> Bool in
                pick(fixture, point, camera: camera, view: view) == .control(control)
            })
    }

    /// The events of a sweep of 1.5 step travels that starts on gate `gate`, in `direction` (±1): round the gate's
    /// ring where it is usable, else along screen x (right for +1, research D3). Nil when no view point picks the gate.
    static func sweep(_ gate: Int, direction: Int, _ fixture: Fixture, camera: OrbitCamera,
                      view: Vec2 = ColorVaultsInputTests.viewport, t0: Double, release: Bool) -> [PointerEvent]? {
        let ring: RingTwist? = ColorVaultsPicking.twist(gate: gate, level: fixture.level, viewport: view,
                                                        camera: camera, minimumExtent: touchRadius)
        guard let start = point(of: .gate(gate), fixture, camera: camera, view: view, clearOf: ring?.centre) else {
            return nil
        }
        let arc: Double = VaultInputSettings.standard.stepTravel * travelShare
        guard let usable = ring?.usable(at: start, touchRadius: touchRadius) else {
            let dx: Double = direction < 0 ? -arc : arc
            return ScenePointerScript.drag(from: start, step: Vec2(dx, 0), moves: dragMoves, t0: t0, release: release)
        }
        return ScenePointerScript.twist(from: start, twist: usable, arc: arc, moves: dragMoves, t0: t0,
                                        release: release, direction: direction).events
    }

    /// The start setting of `fixture` with gate `gate` turned by `direction`; nil when the rules refuse the turn.
    static func turned(_ fixture: Fixture, gate: Int, direction: Int) -> VaultSetting? {
        guard let turn = DialTurn(control: gate, direction: direction) else { return nil }
        return ColorVaultsField.turned(fixture.level, fixture.play.setting, turn)
    }

    /// The pixel indices whose colour differs between two stills of one size.
    static func changedPixels(_ a: StillImage, _ b: StillImage) -> [Int] {
        var pixels: [Int] = []
        let count: Int = min(a.rgba.count, b.rgba.count) / 4
        for pixel in 0..<count {
            let k: Int = pixel * 4
            if a.rgba[k] != b.rgba[k] || a.rgba[k + 1] != b.rgba[k + 1] || a.rgba[k + 2] != b.rgba[k + 2] {
                pixels.append(pixel)
            }
        }
        return pixels
    }

    /// The HSV saturation of the encoded colour at byte offset `k` of `rgba` (0 for black).
    static func saturation(_ rgba: [UInt8], _ k: Int) -> Double {
        let high: Double = Double(max(rgba[k], rgba[k + 1], rgba[k + 2]))
        let low: Double = Double(min(rgba[k], rgba[k + 1], rgba[k + 2]))
        return high > 0 ? (high - low) / high : 0
    }

    /// The mean rise of `lit` over `plain` on their changed pixels: the encoded luminance and the saturation (both 0
    /// when no pixel changed).
    static func rise(_ lit: StillImage, over plain: StillImage) -> (luminance: Double, saturation: Double,
                                                                    pixels: Int) {
        let pixels: [Int] = changedPixels(lit, plain)
        guard !pixels.isEmpty else { return (0, 0, 0) }
        let luminance: Double = PixelStatistics.encodedLuminance(lit.rgba, pixels: pixels)
            - PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
        var sum: Double = 0
        for pixel in pixels { sum += saturation(lit.rgba, pixel * 4) - saturation(plain.rgba, pixel * 4) }
        return (luminance, sum / Double(pixels.count), pixels.count)
    }

    /// Whether `selection` highlights a class fitted to white: the solved lit floor or a held beacon or star of the
    /// room (research D6); never for a gate.
    static func isWhiteFitted(_ selection: VaultSelection, drawing: ColorVaultsLitDrawing) -> Bool {
        guard case .room(let room) = selection else { return false }
        let states: VaultStateUniforms = drawing.states
        let floor: VaultPartClass = VaultShading.partClass(kind: .vault, code: room, states: states)
        if floor == .floorLit && states.solved { return true }
        for (index, target) in drawing.snapshot.targets.enumerated() where target.chamber == room {
            let lamp: VaultPartClass = VaultShading.partClass(kind: .targets, code: index, states: states)
            if lamp == .beaconHeld || lamp == .starHeld { return true }
        }
        return false
    }

    /// The program class part (`kind`, `index`) draws in under `selection` (data-model.md §Highlight coverage): the
    /// selected gate 7, the vault 6 and the targets 8 for a selected room (8 only with a target), else the base class.
    static func expectedClass(_ kind: VaultPartKind, _ index: Int, _ selection: VaultSelection?,
                              snapshot: VaultSceneSnapshot) -> Int {
        let base: Int = VaultProgram(kind: kind).rawValue
        guard let selection else { return base }
        switch selection {
        case .gate(let gate):
            return kind == .gate && index == gate ? 7 : base
        case .room(let room):
            if kind == .vault { return 6 }
            guard kind == .targets else { return base }
            for target in snapshot.targets where target.chamber == room { return 8 }
            return base
        }
    }

    /// Checks every part's drawn program class under `selection`.
    static func checkClasses(_ drawing: ColorVaultsLitDrawing, _ selection: VaultSelection?, label: String) {
        for part in drawing.snapshot.parts {
            let want: Int = expectedClass(part.kind, part.index, selection, snapshot: drawing.snapshot)
            XCTAssertEqual(drawing.programClass(part.kind, part.index), want,
                           "\(label): class of \(part.kind) \(part.index)")
        }
    }

    /// The lit drawing of `fixture` at its start setting, tier 0, beat 0 (no glow).
    static func startDrawing(_ fixture: Fixture) throws -> ColorVaultsLitDrawing {
        let drawing: ColorVaultsLitDrawing = try ColorVaultsLitStillTests.drawing(
            fixture.entry, setting: fixture.play.setting, look: try ColorVaultsLitStillTests.look(0))
        drawing.setBeat(0)
        return drawing
    }

    /// `value` with four decimals (a PROBE field).
    static func format(_ value: Double) -> String {
        String(format: "%.4f", value)
    }

    // MARK: - Input view (US4)

    func testKeyCommandsDriveThePureController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let mounted: (view: ColorVaultsInputView, log: OutputLog) = Self.makeView(fixture)
        let view: ColorVaultsInputView = mounted.view
        XCTAssertEqual(view.accessibilityIdentifier, Self.viewIdentifier)
        XCTAssertEqual(view.tick, 0, "the tick before the first action")

        // The table: research D7's twelve keys, each with its title.
        let keys: [UIKeyCommand] = view.keyCommands ?? []
        let bindings: [SceneKeyBinding<VaultKeyCommand>] = ColorVaultsInputMap.bindings
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("c", []), ("c", .shift), (UIKeyCommand.inputRightArrow, []),
            (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand),
            ("r", .command), (" ", []), ("0", []),
        ]
        var names: Set<String> = []
        var titles: [String] = []
        for key in keys {
            names.insert(SceneAccessibilityProbe.keyName(key.input ?? "", key.modifierFlags))
            titles.append(key.title)
        }
        XCTAssertEqual(keys.count, table.count, "one key command per row")
        XCTAssertEqual(names, SceneAccessibilityProbe.keyNames(table), "the key table")
        XCTAssertEqual(titles.sorted(), Self.keyTitles.sorted(), "the key titles")

        // Every command through its own key: once with no gate selected, then round the gates and rooms.
        var sequence: [VaultKeyCommand] = [.turn(direction: 1), .nextGate, .turn(direction: 1), .turn(direction: -1)]
        sequence += [.previousGate, .turn(direction: 1), .clearSelection, .undo, .redo, .restart, .check, .resetView]
        for _ in 1..<fixture.chambers { sequence.append(.nextGate) }
        sequence.append(.clearSelection)
        for _ in 0..<fixture.chambers { sequence.append(.nextRoom) }
        sequence.append(.previousRoom)
        var pure: ColorVaultsInteraction = Self.makePure(fixture)
        var outputs: [VaultInteractionOutput] = []
        var used: Set<String> = []
        var gates: [Int] = []
        var rooms: [Int] = []
        for command in sequence {
            guard let key = SceneAccessibilityProbe.key(for: command, in: keys, bindings: bindings),
                  let routed = SceneKeyCommands.command(of: key, in: bindings) else {
                XCTFail("no key for \(command)")
                continue
            }
            XCTAssertEqual(routed, command, "\(command): the key routes to its command")
            XCTAssertEqual(key.title, ColorVaultsInputView.title(command), "\(command): title")
            used.insert(key.title)
            view.perform(routed)
            outputs.append(pure.command(command, play: fixture.play, tick: fixture.tick))
            if command == .nextGate, case .gate(let gate)? = pure.selection { gates.append(gate) }
            if command == .nextRoom, case .room(let room)? = pure.selection { rooms.append(room) }
        }
        XCTAssertEqual(used, Set(Self.keyTitles), "every key was used")
        // Tab from nothing is gate 1; after the clear the eight Tabs visit gates 1 … 8, pinned ones included.
        XCTAssertEqual(gates, [1] + Array(1..<fixture.chambers), "Tab visits every gate in chamber order")
        XCTAssertEqual(rooms, Array(0..<fixture.chambers), "C visits every room in chamber order")
        XCTAssertEqual(pure.selection, .room(fixture.chambers - 2), "Shift-C goes back one room")
        // Gate 1 turns both ways; gate 8, reached by Shift-Tab from gate 1, is pinned and sends nothing.
        let tick: Int = fixture.tick
        let wanted: [ColorVaultsAction] = [
            .turn(gate: "g1", direction: 1, tick: tick), .turn(gate: "g1", direction: -1, tick: tick),
            .undo(tick: tick), .redo(tick: tick), .restart(tick: tick), .commit(tick: tick),
        ]
        XCTAssertEqual(Self.actions(outputs), wanted, "the actions of the key sequence")
        let said: [VaultFeedback] = Self.feedback(outputs)
        XCTAssertTrue(said.contains(.announce("Select a gate first")), "an arrow without a gate says so")
        XCTAssertTrue(said.contains(.announce("Gate 8 is pinned")), "an arrow on a pinned gate says so")
        Self.checkParity("keys", view: view, log: mounted.log, pure: pure, outputs: outputs)
        print("PROBE input-keys \(Self.inputID) keys=\(keys.count) commands=\(sequence.count)")
    }

    func testElementsPerGateAndRoom() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let view: ColorVaultsInputView = Self.makeView(fixture).view
        let controls: [ObjectControl] = ColorVaultsInputMap.controls(level: fixture.level, play: fixture.play)
        var labels: [Int: String] = [:]
        for gate in 1..<fixture.chambers { labels[200 + gate] = "Gate \(gate)" }
        labels[100] = "Outer vault"
        for room in 1..<fixture.chambers { labels[100 + room] = "Chamber \(room)" }
        XCTAssertEqual(labels.count, 17, "8 gates and 9 rooms")
        XCTAssertEqual(controls.count, labels.count, "one control per gate and room")
        for control in controls {
            XCTAssertEqual(control.label, labels[control.id], "control \(control.id): label")
            XCTAssertEqual(control.actions, SceneHistoryCommand.actionNames, "\(control.label): actions")
            XCTAssertFalse(control.value.contains(control.label), "\(control.label): the value leaves the label out")
            let gate: Int = control.id - 200
            if gate > 0 {
                let state: String = fixture.level.pinned.contains(gate) ? "pinned" : "turnable"
                XCTAssertTrue(control.value.hasPrefix("into chamber \(gate): shift "), "\(control.label): value")
                XCTAssertTrue(control.value.hasSuffix(", \(state)"), "\(control.label) is \(state): \(control.value)")
            } else {
                let lit: Bool = control.value.contains("lit") || control.value.contains("dark")
                XCTAssertTrue(lit, "\(control.label) is lit or dark: \(control.value)")
                XCTAssertTrue(control.value.contains("target"), "\(control.label) names its target: \(control.value)")
            }
        }
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        let model: [SceneElement] = view.elementModel()
        XCTAssertEqual(Set(elements.keys), Set(labels.keys), "one UIKit element per gate and room")
        XCTAssertEqual(model.count, labels.count, "one model entry per gate and room")
        let failures: [String] = SceneAccessibilityProbe.elementFailures(
            Self.inputID, controls: controls, elements: elements, model: model,
            traits: { (control: ObjectControl) -> UIAccessibilityTraits in
                control.id > 200 ? .adjustable : .staticText
            }, touchTarget: Self.touchTarget, tolerance: Self.frameTolerance)
        for failure in failures { XCTFail(failure) }
        print("PROBE input-elements \(Self.inputID) elements=\(elements.count)")
    }

    func testElementActionsDriveThePureController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let tick: Int = fixture.tick
        let up: ColorVaultsAction = .turn(gate: "g1", direction: 1, tick: tick)
        let down: ColorVaultsAction = .turn(gate: "g1", direction: -1, tick: tick)
        let cases: [(name: String, control: Int, steps: [ControlAction], sent: [ColorVaultsAction])] = [
            ("gate 1 both ways", 201, [.increment, .decrement], [up, down]),
            ("gate 1 activate", 201, [.activate], []),
            ("pinned gate 2", 202, [.increment, .decrement], []),
            ("chamber 3 activate", 103, [.activate], []),
            ("Undo", 201, [.named("Undo")], [.undo(tick: tick)]),
            ("Redo", 201, [.named("Redo")], [.redo(tick: tick)]),
            ("Restart", 103, [.named("Restart")], [.restart(tick: tick)]),
            ("Check", 103, [.named("Check")], [.commit(tick: tick)]),
        ]
        for access in cases {
            let byElement: (view: ColorVaultsInputView, log: OutputLog) = Self.makeView(fixture)
            let byEntry: (view: ColorVaultsInputView, log: OutputLog) = Self.makeView(fixture)
            var pure: ColorVaultsInteraction = Self.makePure(fixture)
            let driven: (outputs: [VaultInteractionOutput], trace: [AccessibilityStepTrace]) =
                SceneAccessibilityProbe.driveAccessibility(access.steps, control: access.control,
                                                           byElement: byElement.view, byEntry: byEntry.view,
                                                           pure: &pure, state: fixture.play, tick: tick)
            for record in driven.trace {
                XCTAssertTrue(record.elementFound, "\(access.name): element \(access.control)")
                if case .named(let name) = record.step {
                    XCTAssertEqual(record.offered, true, "\(access.name): the element offers \(name)")
                }
            }
            XCTAssertEqual(Self.actions(driven.outputs), access.sent, "\(access.name): actions")
            Self.checkParity("\(access.name) by element", view: byElement.view, log: byElement.log, pure: pure,
                             outputs: driven.outputs)
            Self.checkParity("\(access.name) by entry", view: byEntry.view, log: byEntry.log, pure: pure,
                             outputs: driven.outputs)
            if access.control == 202 {
                let said: [VaultFeedback] = Self.feedback(driven.outputs)
                XCTAssertTrue(said.contains(.announce("Gate 2 is pinned")), "a pinned gate answers with its text")
                XCTAssertTrue(said.contains(.cue(.lockGate)), "a pinned gate answers with its lock cue")
            }
        }
    }

    func testTouchesDriveThePureController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let camera: OrbitCamera = Self.makePure(fixture).camera

        // A tap selects a gate or a room and sends nothing; the double-tap window runs out through `time(now:)`.
        let taps: [(control: VaultControl, selection: VaultSelection)] = [(.gate(1), .gate(1)), (.room(0), .room(0))]
        for tap in taps {
            guard let point = Self.point(of: tap.control, fixture, camera: camera) else {
                XCTFail("no view point picks \(tap.control)")
                continue
            }
            let mounted: (view: ColorVaultsInputView, log: OutputLog) = Self.makeView(fixture)
            var pure: ColorVaultsInteraction = Self.makePure(fixture)
            var outputs: [VaultInteractionOutput] = []
            for event in ScenePointerScript.tap(at: point, t0: 1) {
                mounted.view.send(event)
                outputs.append(Self.handle(&pure, event, fixture))
            }
            mounted.view.time(now: 3)
            if let timed = pure.deliveredTime(now: 3) { outputs.append(timed) }
            XCTAssertEqual(pure.selection, tap.selection, "the tap selects \(tap.selection)")
            XCTAssertTrue(Self.actions(outputs).isEmpty, "a tap on \(tap.control) sends no action")
            Self.checkParity("tap \(tap.control)", view: mounted.view, log: mounted.log, pure: pure, outputs: outputs)
        }

        // A sweep on gate 1 previews one step and sends it once on release; cancelled before release it sends nothing.
        for direction in [1, -1] {
            for cancelled in [false, true] {
                let label: String = "sweep \(direction)\(cancelled ? " cancelled" : "")"
                guard let events = Self.sweep(1, direction: direction, fixture, camera: camera, t0: 10,
                                              release: !cancelled) else {
                    XCTFail("\(label): no view point picks gate 1")
                    continue
                }
                let mounted: (view: ColorVaultsInputView, log: OutputLog) = Self.makeView(fixture)
                var pure: ColorVaultsInteraction = Self.makePure(fixture)
                var outputs: [VaultInteractionOutput] = []
                let want: VaultSetting? = Self.turned(fixture, gate: 1, direction: direction)
                XCTAssertNotNil(want, "\(label): the rules allow the turn")
                for (index, event) in events.enumerated() {
                    mounted.view.send(event)
                    outputs.append(Self.handle(&pure, event, fixture))
                    guard index == Self.dragMoves else { continue }
                    XCTAssertEqual(pure.pending, VaultPendingTurn(gate: 1, count: direction), "\(label): pending")
                    XCTAssertEqual(mounted.view.interaction?.previewSetting(fixture.play), want, "\(label): preview")
                    XCTAssertTrue(Self.actions(outputs).isEmpty, "\(label): nothing sent before release")
                }
                if cancelled {
                    mounted.view.cancelGesture()
                    outputs.append(pure.cancel())
                }
                let sent: [ColorVaultsAction] = cancelled
                    ? [] : [.turn(gate: "g1", direction: direction, tick: fixture.tick)]
                XCTAssertEqual(Self.actions(outputs), sent, "\(label): actions")
                XCTAssertNil(pure.pending, "\(label): nothing pending afterwards")
                XCTAssertNil(pure.previewSetting(fixture.play), "\(label): no preview afterwards")
                Self.checkParity(label, view: mounted.view, log: mounted.log, pure: pure, outputs: outputs)
            }
        }
    }

    func testCameraDragOffersResetView() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let mounted: (view: ColorVaultsInputView, log: OutputLog) = Self.makeView(fixture)
        let pure: ColorVaultsInteraction = Self.makePure(fixture)
        let authored: OrbitCamera = pure.camera
        XCTAssertFalse(mounted.view.showsResetView, "no Reset view at the authored view")
        let empty: Vec2? = PickableSampling.gridPoint(
            viewport: Self.viewport, margin: Self.margin, steps: 8,
            accepts: { (point: Vec2) -> Bool in Self.pick(fixture, point, camera: authored) == .none })
        let start: Vec2 = try XCTUnwrap(empty, "a point of the view picks nothing")
        let dx: Double = start.x < Self.viewport.x / 2 ? 120 : -120
        let events: [PointerEvent] = ScenePointerScript.drag(from: start, to: Vec2(start.x + dx, start.y),
                                                             moves: Self.dragMoves, t0: 20)
        let dragged: CameraDragResult = SceneAccessibilityProbe.checkCameraDrag(
            Self.inputID, events: events, view: mounted.view, log: mounted.log, pure: pure, viewport: Self.viewport,
            snapshot: fixture.snapshot, state: fixture.play, tick: fixture.tick, authored: authored,
            hasAction: { (output: VaultInteractionOutput) -> Bool in !output.actions.isEmpty })
        for failure in dragged.failures { XCTFail(failure) }
        XCTAssertTrue(dragged.reset, "Reset view returns the authored view")
    }

    // MARK: - The drawing's camera (FR-R03G1606-005)

    func testDrawingCameraIsThePickingCamera() throws {
        let size: Int = Self.stillSize
        let view: Vec2 = Vec2(Double(size), Double(size))
        for id in ["cv-001", "cv-041"] {
            let fixture: Fixture = try Self.fixture(id)
            let drawing: ColorVaultsLitDrawing = try Self.startDrawing(fixture)
            let host: RenderHost = try RenderHost(scene: drawing)
            let unset: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            drawing.camera = ColorVaultsSceneCompiler.camera(fixture.snapshot)
            let explicit: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertTrue(explicit == unset, "\(id): the authored camera gives the bytes of nil")

            // The controller's camera after a drag on empty space.
            var pure: ColorVaultsInteraction = Self.makePure(fixture, view: view)
            let first: OrbitCamera = pure.camera
            let empty: Vec2? = PickableSampling.gridPoint(
                viewport: view, margin: Self.margin, steps: 8,
                accepts: { (point: Vec2) -> Bool in Self.pick(fixture, point, camera: first, view: view) == .none })
            let start: Vec2 = try XCTUnwrap(empty, "\(id): a point of the view picks nothing")
            let end: Vec2 = Vec2(start.x + (start.x < view.x / 2 ? 90 : -90), start.y)
            for event in ScenePointerScript.drag(from: start, to: end, moves: Self.dragMoves, t0: 1) {
                _ = Self.handle(&pure, event, fixture, view: view)
            }
            XCTAssertFalse(pure.camera == first, "\(id): the drag moves the camera")
            drawing.camera = pure.camera
            let orbited: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertFalse(orbited == unset, "\(id): an orbited camera changes the picture")

            // The pixels the highlight of gate 1 changes, inside by one pixel, are picked as gate 1.
            drawing.setHighlight(.gate(1), gain: Self.gain)
            let lit: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let changed: [Int] = Self.changedPixels(lit, orbited)
            let members: Set<Int> = Set(changed)
            var inner: [Int] = []
            for pixel in changed {
                let x: Int = pixel % size
                let y: Int = pixel / size
                guard x > 0, y > 0, x < size - 1, y < size - 1 else { continue }
                var whole: Bool = true
                for dy in -1...1 {
                    for dx in -1...1 where !members.contains((y + dy) * size + x + dx) { whole = false }
                }
                if whole { inner.append(pixel) }
            }
            XCTAssertFalse(inner.isEmpty, "\(id): the orbited view shows gate 1")
            let stride: Int = max(1, inner.count / Self.pickLimit)
            var picked: Int = 0
            var wrong: [String] = []
            var index: Int = 0
            while index < inner.count {
                let point: Vec2 = Vec2(Double(inner[index] % size) + 0.5, Double(inner[index] / size) + 0.5)
                let hit: VaultPick = Self.pick(fixture, point, camera: pure.camera, view: view)
                if hit != .control(.gate(1)) { wrong.append("(\(point.x), \(point.y)) \(hit)") }
                picked += 1
                index += stride
            }
            print("PROBE input-camera \(id) changed=\(changed.count) picked=\(picked) wrong=\(wrong.count)")
            XCTAssertTrue(wrong.isEmpty, "\(id): highlighted pixels picked as something else: \(wrong)")

            drawing.setHighlight(nil, gain: Self.gain)
            drawing.camera = nil
            let back: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertTrue(back == unset, "\(id): nil restores the authored picture")
            XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            ColorVaultsLitStillTests.finish(host, "\(id) camera")
        }
    }

    func testRepeatedSettingAndRefusedPreviewKeepThePicture() throws {
        let fixture: Fixture = try Self.fixture("cv-041")
        let size: Int = ColorVaultsLitStillTests.size
        let drawing: ColorVaultsLitDrawing = try Self.startDrawing(fixture)
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        let next: VaultSetting = try XCTUnwrap(Self.turned(fixture, gate: 1, direction: 1), "gate 1 turns by +1")

        drawing.update(setting: next)
        let preview: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        let codings: Int = drawing.codings
        XCTAssertFalse(preview == plain, "a turned gate changes the picture")
        drawing.update(setting: next)
        let again: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(drawing.codings, codings, "the same setting twice codes nothing more")
        XCTAssertTrue(again == preview, "the same setting twice draws the same picture")

        // Three settings that are not boards of the level: no shifts, a turned outer vault, a turned pinned gate.
        var outer: [Int] = fixture.play.setting.shifts
        outer[0] = 1
        var pinned: [Int] = fixture.play.setting.shifts
        let gate: Int = try XCTUnwrap(fixture.level.pinned.first, "cv-041 has a pinned gate")
        pinned[gate] = (pinned[gate] + 1) % 12
        for shifts in [[], outer, pinned] {
            drawing.update(setting: VaultSetting(shifts: shifts))
            XCTAssertNotNil(drawing.sceneReason, "\(shifts): the refusal is reported")
            let kept: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertTrue(kept == preview, "\(shifts): a refused preview keeps the picture")
            XCTAssertEqual(drawing.codings, codings, "\(shifts): a refused preview codes nothing")
        }
        drawing.update(setting: fixture.play.setting)
        XCTAssertNil(drawing.sceneReason, "a drawn setting clears the reason")
        let back: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertTrue(back == plain, "the start setting draws the first picture again")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        ColorVaultsLitStillTests.finish(host, "repeated and refused settings")
    }

    // MARK: - Drawings without a highlight (edge cases, T-R03G1606-047)

    func testFallbackDrawsNoHighlight() throws {
        let fixture: Fixture = try Self.fixture("cv-041")
        let size: Int = ColorVaultsLitStillTests.size
        let drawing: ColorVaultsLitDrawing = try Self.startDrawing(fixture)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNotNil(drawing.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertGreaterThan(StillProbe.litPixels(plain), 0, "the flat scene is not empty")

        var pure: ColorVaultsInteraction = Self.makePure(fixture)
        for (command, wanted) in [(VaultKeyCommand.nextGate, VaultSelection.gate(1)), (.nextRoom, .room(0))] {
            let output: VaultInteractionOutput = pure.command(command, play: fixture.play, tick: fixture.tick + 1)
            XCTAssertEqual(pure.selection, wanted, "\(command)")
            XCTAssertFalse(output.feedback.isEmpty, "\(wanted): the selection is announced")
            drawing.setHighlight(pure.selection, gain: Self.gain)
            let selected: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertTrue(selected == plain, "\(wanted): the flat scene draws no highlight")
        }
        let next: VaultSetting = try XCTUnwrap(Self.turned(fixture, gate: 1, direction: 1), "gate 1 turns by +1")
        drawing.update(setting: next)
        let preview: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertFalse(preview == plain, "the flat scene still shows a preview")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        ColorVaultsLitStillTests.finish(host, "fallback highlight")
    }

    func testUncodedVaultDrawsNoRoomHighlight() throws {
        let fixture: Fixture = try Self.fixture("cv-041")
        let size: Int = ColorVaultsLitStillTests.size
        let base: VaultSceneSnapshot = fixture.snapshot
        var parts: [VaultScenePart] = base.parts
        let slot: Int = try XCTUnwrap(parts.firstIndex { $0.kind == .vault }, "a vault part")
        let vault: VaultScenePart = parts[slot]
        parts[slot] = VaultScenePart(kind: .vault, index: vault.index, role: vault.role,
                                     mesh: ColorVaultsLitStillTests.withoutLastVertex(vault.mesh),
                                     records: vault.records)
        let doctored: VaultSceneSnapshot = VaultSceneSnapshot(
            levelFingerprint: base.levelFingerprint, setting: base.setting, tier: base.tier,
            detailTier: base.detailTier, parts: parts, chambers: base.chambers, gates: base.gates,
            lights: base.lights, targets: base.targets, clashes: base.clashes, judgement: base.judgement,
            vertexCount: base.vertexCount - 1, drawCalls: base.drawCalls, boundsCentre: base.boundsCentre,
            boundsRadius: base.boundsRadius)
        let drawing: ColorVaultsLitDrawing = try Self.startDrawing(fixture)
        drawing.useSnapshotForTesting(doctored)
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNotNil(drawing.codeReason, "the uncoded vault part is recorded")

        // A room without a target is highlighted by its floor alone, which has no codes here.
        var bare: Int?
        for chamber in 0..<fixture.chambers where bare == nil {
            if fixture.level.target(of: chamber) == .none { bare = chamber }
        }
        let room: Int = try XCTUnwrap(bare, "cv-041 has a chamber without a target")
        drawing.setHighlight(.room(room), gain: Self.gain)
        XCTAssertEqual(drawing.highlight(.vault, 0).strength, 0, "no highlight on an uncoded part")
        let selected: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertTrue(selected == plain, "chamber \(room): the picture stays")
        drawing.setHighlight(.gate(1), gain: Self.gain)
        let gate: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertFalse(gate == plain, "a coded gate is still highlighted")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        ColorVaultsLitStillTests.finish(host, "uncoded vault highlight")
    }

    // MARK: - Stills (SC-007, SC-008)

    /// Checks the rises, the classes and the clearing of gate 1 and chamber 1 on `fixture`'s lit drawing (no glow).
    static func checkRises(_ fixture: Fixture) throws {
        let id: String = fixture.level.id
        let drawing: ColorVaultsLitDrawing = try startDrawing(fixture)
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try host.renderOffscreen(width: stillSize, height: stillSize, time: 0)
        let codings: Int = drawing.codings
        checkClasses(drawing, nil, label: "\(id) plain")
        let selections: [(name: String, selection: VaultSelection)] = [("gate", .gate(1)), ("room", .room(1))]
        var texts: [String] = []
        for item in selections {
            drawing.setHighlight(item.selection, gain: gain)
            let lit: StillImage = try host.renderOffscreen(width: stillSize, height: stillSize, time: 0)
            checkClasses(drawing, item.selection, label: "\(id) \(item.name)")
            let r: (luminance: Double, saturation: Double, pixels: Int) = rise(lit, over: plain)
            let white: Bool = isWhiteFitted(item.selection, drawing: drawing)
            texts.append("\(item.name)-rise=\(format(r.luminance)) \(item.name)-saturation=\(format(r.saturation)) "
                         + "\(item.name)-white=\(white) \(item.name)-pixels=\(r.pixels)")
            XCTAssertGreaterThan(r.pixels, 0, "\(id): the \(item.name) highlight shows")
            let enough: Bool = r.luminance >= leastRise || (white && r.saturation >= leastRise)
            XCTAssertTrue(enough, "\(id) \(item.name): luminance \(r.luminance), saturation \(r.saturation)")
        }
        print("PROBE input-highlight \(id) " + texts.joined(separator: " "))
        drawing.setHighlight(nil, gain: gain)
        let cleared: StillImage = try host.renderOffscreen(width: stillSize, height: stillSize, time: 0)
        XCTAssertTrue(cleared == plain, "\(id): clearing restores the plain frame")
        XCTAssertEqual(drawing.codings, codings, "\(id): a highlight codes nothing")
        checkClasses(drawing, nil, label: "\(id) cleared")
        XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
        ColorVaultsLitStillTests.finish(host, "\(id) rises")
    }

    /// The setting the pure controller previews while a +1 sweep on gate 1 is held in the still's square view. (The
    /// controller also selects the gate it sweeps; the preview still draws the pending turn alone.)
    static func previewedSetting(_ fixture: Fixture) throws -> VaultSetting {
        let id: String = fixture.level.id
        let view: Vec2 = Vec2(Double(stillSize), Double(stillSize))
        var pure: ColorVaultsInteraction = makePure(fixture, view: view)
        let events: [PointerEvent] = try XCTUnwrap(
            sweep(1, direction: 1, fixture, camera: pure.camera, view: view, t0: 1, release: false),
            "\(id): a view point picks gate 1")
        for event in events { _ = handle(&pure, event, fixture, view: view) }
        XCTAssertEqual(pure.pending, VaultPendingTurn(gate: 1, count: 1), "\(id): +1 is pending on gate 1")
        let setting: VaultSetting = try XCTUnwrap(pure.previewSetting(fixture.play), "\(id): a preview")
        XCTAssertEqual(setting, turned(fixture, gate: 1, direction: 1), "\(id): the preview is the turned setting")
        return setting
    }

    func testSelectionAndPreviewStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.stillSize
        for id in Self.stillIDs {
            let fixture: Fixture = try Self.fixture(id)
            try Self.checkRises(fixture)
            let previewed: VaultSetting = try Self.previewedSetting(fixture)

            let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try ColorVaultsLitStillTests.finalScene(
                fixture.entry, setting: fixture.play.setting, tier: 0)
            let host: RenderHost = try RenderHost(scene: final.scene)
            let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            final.drawing.setHighlight(.gate(1), gain: Self.gain)
            let gate: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            final.drawing.setHighlight(.room(1), gain: Self.gain)
            let room: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            final.drawing.setHighlight(nil, gain: Self.gain)
            final.drawing.update(setting: previewed)
            let preview: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertNil(final.drawing.sceneReason, "\(id): \(final.drawing.sceneReason ?? "")")
            final.drawing.update(setting: fixture.play.setting)
            let back: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            XCTAssertTrue(back == plain, "\(id): nothing selected or pending draws the plain picture")
            XCTAssertNil(final.drawing.fallbackReason, "\(id): \(final.drawing.fallbackReason ?? "")")
            XCTAssertNil(final.scene.lastError, "\(id): \(String(describing: final.scene.lastError))")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            ColorVaultsLitStillTests.finish(host, "\(id) input stills")

            let stills: [(kind: String, image: StillImage)] = [("gate", gate), ("room", room), ("preview", preview)]
            for still in stills {
                let name: String = "\(id)-\(still.kind)"
                XCTAssertFalse(still.image == plain, "\(name) differs from the plain picture")
                let hex: String = try StillProbe.publish(still.image, probe: "input-still", id: name, folder: folder)
                if folder == nil, let want = Self.inputStillDigests[name] {
                    XCTAssertEqual(hex, want, "\(name): the committed still")
                }
            }
        }
    }

    func testUnselectedLitStillsAreUnchanged() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let ids: [String] = ColorVaultsLitStillTests.stillIDs
        XCTAssertEqual(Set(Self.pinnedLitStills.keys), Set(ids), "a digest per R03-G16-05 lit still")
        for id in ids {
            let entry: VaultCurriculumEntry = try ColorVaultsLitStillTests.entry(id, in: curriculum)
            let image: StillImage = try ColorVaultsLitStillTests.finalStill(entry, setting: entry.target)
            let hex: String = try StillProbe.record(image, id: id, folder: nil)
            print("PROBE input-lit-unchanged \(id) sha256=\(hex)")
            XCTAssertEqual(hex, Self.pinnedLitStills[id], "\(id): the R03-G16-05 lit still, byte for byte")
        }
    }
}
#endif
