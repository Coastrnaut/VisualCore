// PendulumTimeglassInputTests — feature R03-G19-06 T-R03G1906-037 (agent H) (US1 … US5; FR-R03G1906-002, 004, 006 …
// 010, 012; SC-R03G1906-003, 008; contracts/interaction.md §PendulumTimeglassExperience). The iOS side of the input,
// fourteen tests, written from the contract:
//   - testTouchesReachTheController, testKeysReachTheController, testElementsAndTheirActions,
//     testObjectOutsideTheViewHasNoElement, testCameraDragOffersResetView: `PendulumTimeglassInputView` on pt-081 (4
//     pendulums, pendulum 3 locked, 4 slots, horizon 5, start tick 5) in a 390 × 844 point view gives exactly the
//     outputs of a pure `PendulumTimeglassInteraction` fed the same events. Expected actions, selections and ticks are
//     written by hand from the stored level. They draw nothing.
//   - testPictureAndPickingShareTheCamera: 512 × 512 pixels, scale 1, lit drawing without glow. The authored camera set
//     explicitly gives the bytes of nil; after an orbit every inner pixel that a highlight changes is picked as a part
//     of that pendulum through the same camera, and a pixel of its bob as the pendulum itself.
//   - testFallbackDrawsWithTheControllersCamera: 256 × 256 pixels against `PendulumTimeglassGeometryDrawing`; a variant
//     program part that cannot be built starts the flat scene; without a camera it has the digest of R03-G19-04.
//   - testUncodedDialIsLitWhole, testShowFollowsThePacer, testRefusedCutKeepsPictureAndHighlight,
//     testPictureOfAnotherLevelChangesNothing: `setHighlight` and `show` against a second drawing set by hand.
//   - testStripAndTickButtonSizes, testStripPressSendsOneToggle: `PendulumTimeglassSlotStrip`. SwiftUI exposes no
//     accessibility tree to a test host, so the buttons are read out of the view's body by reflection (`Pieces`); their
//     frames are measured in the same rows, which must have exactly the size of the real strip.
//   - testSelectionSlotAndScrubStills: pt-001, pt-041 and pt-081 at their starts, authored camera, tier 0, beat 0, 256
//     × 256 pixels, scale 1, the glowing presentation: `-selection` (a pendulum at slot 0), `-slot` (another slot of
//     it) and `-scrub` (two ticks earlier, while the finger is down). Written only when `VC_WRITE_STILLS` names a
//     folder; the digests are printed (`PROBE input-still …`), not asserted.
// The pointer scripts, the sampling, the accessibility probes, the output log, the still publishing and the lit fixture
// are the shared kits. A missing GL context throws and fails the test. Every host is destroyed with no leaked GPU
// object. No clock (the frames of a hosted view are awaited in a bounded number of run-loop turns), no random source.
#if os(iOS)
import Foundation
import PendulumTimeglassCore
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import XCTest
@testable import PendulumTimeglassExperience
@testable import PendulumTimeglassScene
@testable import VisualCoreUI

@MainActor
final class PendulumTimeglassInputTests: XCTestCase {
    /// The outputs an input view delivered, in order.
    typealias OutputLog = SceneOutputLog<TimeglassInteractionOutput>
    /// The shared lit fixture and the input map.
    typealias Lit = TimeglassLitFixture
    typealias Map = PendulumTimeglassInputMap

    /// The input view's size, points (a portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The level of the input-view tests, its last tick, which is also its start tick, and its locked pendulum.
    static let inputID: String = "pt-081"
    static let lastTick: Int = 5
    static let lockedPendulum: Int = 3
    /// The edge of the input stills and of the fallback frames, of the picking-camera frames and of the frames that are
    /// only compared with each other, pixels.
    static let stillSize: Int = 256
    static let cameraSize: Int = 512
    static let pacedSize: Int = 128
    /// The least element and button edge, points, and the largest frame difference, points.
    static let touchTarget: Double = 44
    static let frameTolerance: Double = 0.5
    /// The edge margin of a sampled view point, points.
    static let margin: Double = 20
    /// The most triangle centroids tried per pickable, and the most pixels picked per pendulum by the camera test.
    static let centroidLimit: Int = 600
    static let pickLimit: Int = 64
    /// The moves of a synthetic drag.
    static let dragMoves: Int = 6
    /// The standard highlight gain, touch radius and points per tick.
    static let gain: Double = TimeglassInputSettings.standard.gain(increaseContrast: false)
    static let touchRadius: Double = TimeglassInputSettings.standard.twist.touchRadius
    static let stepTravel: Double = TimeglassInputSettings.standard.twist.stepTravel
    /// The width that the panel leaves for the strip on a 390-point window, points.
    static let stripWidth: CGFloat = 366
    /// The levels of the input stills with the pendulum and the second slot each one shows (SC-R03G1906-008).
    static let stillCases: [(id: String, pendulum: Int, slot: Int)] = [
        ("pt-001", 0, 1), ("pt-041", 0, 2), ("pt-081", 1, 2),
    ]
    /// The ticks a `-scrub` still goes back.
    static let scrubSteps: Int = 2
    /// The flat still of pt-081's target of R03-G19-04, the same on iOS 26 and 27: docs/apps/pendulum-timeglass/stills.
    static let flatDigest: String = "759e9510f8a9d9c3ac1edf4f784d30ad4b862fd4753a90430aa5772bf0915b47"
    /// The fifteen key titles.
    static let keyTitles: [String] = [
        "Next pendulum", "Previous pendulum", "Next slot", "Previous slot", "Hold or free chosen slot", "Later",
        "Earlier", "Last tick", "First tick", "Clear selection", "Undo", "Redo", "Restart level", "Check", "Reset view",
    ]

    /// One level at its start play and focus tick, compiled at tier 0, with its pickables.
    struct Fixture {
        let entry: TimeglassCurriculumEntry
        let play: PendulumTimeglassPlay
        let focus: Int
        let snapshot: TimeglassSceneSnapshot
        let pickables: [Pickable]
        /// The level of the entry, its present at rest and the state of every input.
        var level: PendulumTimeglassLevel { entry.level }
        var present: TimeglassPresent { TimeglassPresent(tick: focus) }
        var state: TimeglassInputState { TimeglassInputState(play: play, present: present) }
        /// The start as a shot of the lit fixture.
        var shot: TimeglassLitShot {
            TimeglassLitShot(entry: entry, schedule: play.schedule, tick: focus, step: nil)
        }
        /// The accessibility and element id of each pendulum, then of the time.
        var elementIDs: [Int] {
            (0..<level.pendulumCount).map { PendulumTimeglassPicking.pendulumBase + $0 }
                + [PendulumTimeglassPicking.timeID]
        }
        /// The reading of a pendulum and of a tick, from the texts of the contract.
        func value(_ pendulum: Int) -> String {
            Map.pendulumValue(pendulum, level: level, schedule: play.schedule)
        }
        func time(_ tick: Int) -> String { Map.timeValue(tick, level: level, schedule: play.schedule) }
    }

    /// An input view over a fixture and a pure controller that is fed the same events.
    @MainActor
    final class Rig {
        let fixture: Fixture
        let view: PendulumTimeglassInputView
        let log: OutputLog
        var pure: PendulumTimeglassInteraction
        var outputs: [TimeglassInteractionOutput] = []

        init(_ fixture: Fixture) {
            self.fixture = fixture
            view = PendulumTimeglassInputView()
            log = view.mountForTesting(viewport: PendulumTimeglassInputTests.viewport)
            view.update(level: fixture.level, snapshot: fixture.snapshot, present: fixture.present, play: fixture.play)
            pure = PendulumTimeglassInputTests.makePure(fixture)
        }

        func send(_ events: [PointerEvent]) {
            for event in events {
                view.send(event)
                outputs.append(pure.handle(event, viewport: PendulumTimeglassInputTests.viewport,
                                           snapshot: fixture.snapshot, state: fixture.state, tick: 0))
            }
        }

        func time(now: Double) {
            view.time(now: now)
            if let timed: TimeglassInteractionOutput = pure.deliveredTime(now: now) { outputs.append(timed) }
        }

        func perform(_ command: TimeglassKeyCommand) {
            view.perform(command)
            outputs.append(pure.command(command, state: fixture.state, tick: 0))
        }

        func cancel() {
            view.cancelGesture()
            outputs.append(pure.cancel())
        }

        /// What the view's controller holds.
        var selection: TimeglassSelection? { view.interaction?.selection }
        var wantedTick: Int? { view.interaction?.wantedTick }
        var pending: TickScrub? { view.interaction?.pending }
        var actions: [PendulumTimeglassAction] { PendulumTimeglassInputTests.actions(log.outputs) }
        var feedback: [TimeglassFeedback] { PendulumTimeglassInputTests.feedback(log.outputs) }

        /// The view and the pure controller agree on every output, the selection, the tick, the scrub and the camera.
        func checkParity(_ label: String) {
            PendulumTimeglassInputTests.checkParity(label, view: view, log: log, pure: pure, outputs: outputs)
        }
    }

    /// A part these tests need is not drawn or not found.
    struct UnsuitableFixture: Error { let what: String }

    // MARK: - Helpers

    /// `id` at its start play and focus tick.
    static func fixture(_ id: String) throws -> Fixture {
        let entry: TimeglassCurriculumEntry = try TimeglassLitShot.entry(id)
        let play: PendulumTimeglassPlay = PendulumTimeglassPlay(level: entry.level)
        let focus: Int = PendulumTimeglassSceneCompiler.focusTick(entry.level, play.schedule)
        let snapshot: TimeglassSceneSnapshot = try PendulumTimeglassSceneCompiler.compile(
            entry.level, schedule: play.schedule, tick: focus, tier: 0)
        let pickables: [Pickable] = PendulumTimeglassPicking.pickables(snapshot, level: entry.level,
                                                                       present: TimeglassPresent(tick: focus))
        return Fixture(entry: entry, play: play, focus: focus, snapshot: snapshot, pickables: pickables)
    }

    /// The level of the input-view tests, with the facts these tests state by hand.
    static func inputFixture() throws -> Fixture {
        let fixture: Fixture = try fixture(inputID)
        let level: PendulumTimeglassLevel = fixture.level
        guard level.pendulumCount == 4, level.loop == 4, level.horizon == lastTick, fixture.focus == lastTick,
              level.locked == [lockedPendulum] else {
            throw UnsuitableFixture(what: "\(inputID) is not the stored level")
        }
        return fixture
    }

    /// A fresh pure controller over `fixture`, framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture,
                         view: Vec2 = PendulumTimeglassInputTests.viewport) -> PendulumTimeglassInteraction {
        PendulumTimeglassInteraction(level: fixture.level, snapshot: fixture.snapshot, play: fixture.play,
                                     settings: .standard, aspect: view.x / view.y)
    }

    /// Slot `slot` of pendulum `pendulum`, as an expected selection.
    static func at(_ pendulum: Int, _ slot: Int) -> TimeglassSelection? {
        TimeglassSelection(pendulum: pendulum, slot: slot)
    }

    /// The actions and the feedback of `outputs`, in order.
    static func actions(_ outputs: [TimeglassInteractionOutput]) -> [PendulumTimeglassAction] {
        var out: [PendulumTimeglassAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }
    static func feedback(_ outputs: [TimeglassInteractionOutput]) -> [TimeglassFeedback] {
        var out: [TimeglassFeedback] = []
        for output in outputs { out.append(contentsOf: output.feedback) }
        return out
    }

    /// Whether `said` announces a text that holds `words`; no words are never announced.
    static func announces(_ said: [TimeglassFeedback], _ words: String) -> Bool {
        guard !words.isEmpty else { return false }
        for item in said {
            if case .announce(let text) = item, text.contains(words) { return true }
        }
        return false
    }

    /// See `Rig.checkParity(_:)`.
    static func checkParity(_ label: String, view: PendulumTimeglassInputView, log: OutputLog,
                            pure: PendulumTimeglassInteraction, outputs: [TimeglassInteractionOutput]) {
        XCTAssertFalse(outputs.isEmpty, "\(label): something was sent")
        XCTAssertEqual(actions(log.outputs), actions(outputs), "\(label): actions")
        XCTAssertTrue(log.outputs == outputs, "\(label): outputs equal the pure controller's")
        XCTAssertEqual(view.interaction?.selection, pure.selection, "\(label): selection")
        XCTAssertEqual(view.interaction?.wantedTick, pure.wantedTick, "\(label): wanted tick")
        XCTAssertEqual(view.interaction?.pending, pure.pending, "\(label): scrub")
        XCTAssertTrue(view.interaction?.camera == pure.camera, "\(label): camera")
    }

    /// The pick of `point` in `view` through `camera`.
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera,
                     view: Vec2 = PendulumTimeglassInputTests.viewport) -> TimeglassPick {
        PendulumTimeglassPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                      level: fixture.level, touchRadius: touchRadius)
    }

    /// The pickable id of `control`, by the contract's table.
    static func id(of control: TimeglassControl) -> Int {
        switch control {
        case .slot(let pendulum, let slot): return PendulumTimeglassPicking.slotBase + 8 * pendulum + slot
        case .badge(let pendulum): return PendulumTimeglassPicking.badgeBase + pendulum
        case .pendulum(let pendulum): return PendulumTimeglassPicking.pendulumBase + pendulum
        case .mark(let pendulum): return PendulumTimeglassPicking.markBase + pendulum
        case .echo(let pendulum, let tick): return PendulumTimeglassPicking.echoBase + 128 * pendulum + tick
        case .time: return PendulumTimeglassPicking.timeID
        }
    }

    /// A view point that is picked as `control`: the first projected triangle centroid of its pickable that is, or nil.
    static func point(of control: TimeglassControl, _ fixture: Fixture, camera: OrbitCamera) -> Vec2? {
        let wanted: Int = id(of: control)
        var worlds: [Vec3] = []
        for pickable in fixture.pickables where pickable.id == wanted {
            guard case .mesh(let mesh) = pickable.shape else { continue }
            worlds.append(contentsOf: PickableSampling.centroids(of: mesh, limit: centroidLimit))
        }
        return PickableSampling.point(
            among: worlds, viewport: viewport, margin: margin,
            project: { (world: Vec3) -> Vec2? in SceneTestGeometry.screen(world, camera, viewport) },
            accepts: { (point: Vec2) -> Bool in
                guard case .control(let hit, _) = pick(fixture, point, camera: camera) else { return false }
                return hit == control
            })
    }

    /// The first of `controls` that a view point names, with that point.
    static func firstPoint(_ what: String, _ controls: [TimeglassControl], _ fixture: Fixture,
                           camera: OrbitCamera) throws -> (control: TimeglassControl, point: Vec2) {
        for control in controls {
            if let point: Vec2 = point(of: control, fixture, camera: camera) { return (control, point) }
        }
        throw UnsuitableFixture(what: "\(fixture.level.id): no view point picks a \(what)")
    }

    /// A view point on the bare time field, whose nearest tick is not the shown one, and that tick: points of the bed's
    /// top (y 0.10) at every other tick, nine across the line, are tried in order.
    static func fieldPoint(_ fixture: Fixture, camera: OrbitCamera) throws -> (point: Vec2, tick: Int) {
        func tick(_ point: Vec2) -> Int? {
            guard case .control(.time, let world) = pick(fixture, point, camera: camera) else { return nil }
            return min(max(TimeglassPartCodes.echoTick(z: world.z), 0), fixture.level.horizon)
        }
        var worlds: [Vec3] = []
        for t in 0...fixture.level.horizon where t != fixture.focus {
            for column in 0..<9 {
                let share: Double = (Double(column) + 0.5) / 9 - 0.5
                worlds.append(Vec3(share * Double(fixture.level.width), 0.10, PendulumTimeglassSceneCompiler.tickZ(t)))
            }
        }
        let found: Vec2? = PickableSampling.point(
            among: worlds, viewport: viewport, margin: margin,
            project: { (world: Vec3) -> Vec2? in SceneTestGeometry.screen(world, camera, viewport) },
            accepts: { (point: Vec2) -> Bool in
                guard let met: Int = tick(point) else { return false }
                return met != fixture.focus
            })
        let point: Vec2 = try XCTUnwrap(found, "\(fixture.level.id): a view point picks the time field")
        return (point, try XCTUnwrap(tick(point), "the tick of the field point"))
    }

    /// A point of a 12 × 12 grid over `view` that picks nothing through `camera`.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = PendulumTimeglassInputTests.viewport) throws -> Vec2 {
        let found: Vec2? = PickableSampling.gridPoint(
            viewport: view, margin: margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                pick(fixture, point, camera: camera, view: view) == .none
            })
        return try XCTUnwrap(found, "\(fixture.level.id): a view point picks nothing")
    }

    /// The events of a drag from `start` over `ticks` tick steps along screen x (+x is later).
    static func scrub(from start: Vec2, ticks: Int, t0: Double, release: Bool) -> [PointerEvent] {
        let end: Vec2 = Vec2(start.x + Double(ticks) * stepTravel, start.y)
        return ScenePointerScript.drag(from: start, to: end, moves: dragMoves, t0: t0, release: release)
    }

    /// A two-finger pinch: finger 1 rests at `anchor`, finger 2 goes from `from` to `to` points right of it in eight
    /// moves; both lift.
    static func pinch(at anchor: Vec2, from: Double, to: Double, t0: Double) -> [PointerEvent] {
        let moves: Int = 8
        var events: [PointerEvent] = []
        events.append(PointerEvent(id: 1, phase: .began, location: anchor, timestamp: t0))
        events.append(PointerEvent(id: 2, phase: .began, location: Vec2(anchor.x + from, anchor.y),
                                   timestamp: t0 + 0.01))
        for i in 1...moves {
            let share: Double = Double(i) / Double(moves)
            let distance: Double = from + (to - from) * share
            let time: Double = t0 + 0.02 + Double(i) / 60.0
            events.append(PointerEvent(id: 2, phase: .moved, location: Vec2(anchor.x + distance, anchor.y),
                                       timestamp: time))
        }
        events.append(PointerEvent(id: 2, phase: .ended, location: Vec2(anchor.x + to, anchor.y), timestamp: t0 + 0.3))
        events.append(PointerEvent(id: 1, phase: .ended, location: anchor, timestamp: t0 + 0.32))
        return events
    }

    /// The points of a frame pickable: the vertices of a mesh that a triangle uses, or the eight corners of a box.
    static func corners(of shape: PickShape) -> [Vec3] {
        switch shape {
        case .mesh(let mesh):
            return mesh.indices.map { (index: UInt32) -> Vec3 in mesh.positions[Int(index)] }
        case .box(let low, let high):
            var corners: [Vec3] = []
            for index in 0..<8 {
                corners.append(Vec3(index & 1 == 0 ? low.x : high.x, index & 2 == 0 ? low.y : high.y,
                                    index & 4 == 0 ? low.z : high.z))
            }
            return corners
        default:
            return []
        }
    }

    /// The controller's camera after a drag of 90 points along screen x on empty space of a square view of `edge`
    /// points.
    static func orbitedCamera(_ fixture: Fixture, edge: Int) throws -> OrbitCamera {
        let view: Vec2 = Vec2(Double(edge), Double(edge))
        var pure: PendulumTimeglassInteraction = makePure(fixture, view: view)
        let first: OrbitCamera = pure.camera
        let start: Vec2 = try emptyPoint(fixture, camera: first, view: view)
        let dx: Double = start.x < view.x / 2 ? 90 : -90
        for event in ScenePointerScript.drag(from: start, to: Vec2(start.x + dx, start.y), moves: dragMoves, t0: 1) {
            let output: TimeglassInteractionOutput = pure.handle(event, viewport: view, snapshot: fixture.snapshot,
                                                                 state: fixture.state, tick: 0)
            XCTAssertTrue(output.actions.isEmpty, "\(fixture.level.id): a camera drag sends no action")
        }
        XCTAssertFalse(pure.camera == first, "\(fixture.level.id): the drag moves the camera")
        return pure.camera
    }

    /// The pixel indices whose colour differs between two stills of one size.
    static func changedPixels(_ a: StillImage, _ b: StillImage) -> [Int] {
        var pixels: [Int] = []
        for pixel in 0..<(min(a.rgba.count, b.rgba.count) / 4) {
            let at: Int = pixel * 4
            if a.rgba[at] != b.rgba[at] || a.rgba[at + 1] != b.rgba[at + 1] || a.rgba[at + 2] != b.rgba[at + 2] {
                pixels.append(pixel)
            }
        }
        return pixels
    }

    /// The pixels of `changed` whose eight neighbours changed too, in an `edge` × `edge` image.
    static func innerPixels(_ changed: [Int], edge: Int) -> [Int] {
        var cells: [Bool] = [Bool](repeating: false, count: edge * edge)
        for pixel in changed { cells[pixel] = true }
        let inner: ProjectedCoverage = ProjectedCoverage(size: edge, cells: cells).eroded(radius: 1)
        return changed.filter { (pixel: Int) -> Bool in inner.cells[pixel] }
    }

    /// The silhouette of the bob of pendulum `k` (part code 2) of `fixture` at rest through `camera`, `edge` pixels.
    static func bob(_ k: Int, _ fixture: Fixture, camera: OrbitCamera, edge: Int) throws -> ProjectedCoverage {
        let states: TimeglassStateUniforms = TimeglassStateUniforms(snapshot: fixture.snapshot, level: fixture.level,
                                                                    present: fixture.present)
        for part in fixture.snapshot.parts where part.kind == .pendulum && part.index == k {
            let pieces: [TimeglassPiece] = try TimeglassFootprint.pieces(of: part, snapshot: fixture.snapshot,
                                                                         level: fixture.level, states: states)
            let bobs: [Mesh] = pieces.filter { (piece: TimeglassPiece) -> Bool in piece.code == 2 }.map(\.mesh)
            guard !bobs.isEmpty else { break }
            return ProjectedCoverage.mask(bobs, viewProjection: camera.projection(aspect: 1) * camera.view(),
                                          size: edge)
        }
        throw UnsuitableFixture(what: "\(fixture.level.id): pendulum \(k) has no bob")
    }

    /// The picture state of `fixture` with `selection` at `tick` (nil: the focus tick), with the calm gain.
    static func state(_ fixture: Fixture, _ selection: TimeglassSelection?, tick: Int? = nil,
                      schedule: TimeglassSchedule? = nil) -> TickState<TimeglassPictureContent> {
        let content: TimeglassPictureContent = TimeglassPictureContent(
            levelID: fixture.level.id, schedule: schedule ?? fixture.play.schedule, selection: selection, gain: gain)
        return TickState(content: content, tick: tick ?? fixture.focus)
    }

    /// The start schedule of `fixture` after one accepted toggle of `slot` of pendulum `pendulum`.
    static func toggled(_ fixture: Fixture, pendulum: Int, slot: Int) throws -> TimeglassSchedule {
        var play: PendulumTimeglassPlay = fixture.play
        if case .failure(let rejection) = play.apply(.toggle(pendulum: "p\(pendulum)", slot: slot, tick: 1)) {
            throw rejection
        }
        guard play.schedule != fixture.play.schedule else { throw UnsuitableFixture(what: "the toggle is a no-op") }
        return play.schedule
    }

    // MARK: - Input view

    func testTouchesReachTheController() throws {
        let fixture: Fixture = try Self.inputFixture()
        let camera: OrbitCamera = Self.makePure(fixture).camera
        let pendulums: [Int] = Array(0..<fixture.level.pendulumCount)
        var slots: [TimeglassControl] = []
        var echoes: [TimeglassControl] = []
        for k in pendulums {
            for s in 1..<fixture.level.loop { slots.append(.slot(pendulum: k, slot: s)) }
            for t in 0..<Self.lastTick { echoes.append(.echo(pendulum: k, tick: t)) }
        }
        let kinds: [(name: String, controls: [TimeglassControl])] = [
            ("slot", slots), ("badge", pendulums.map { .badge($0) }), ("pendulum", pendulums.map { .pendulum($0) }),
            ("mark", pendulums.map { .mark($0) }), ("echo", echoes),
        ]

        // A tap on each kind of part selects and reads it; it sends nothing.
        for kind in kinds {
            let found: (control: TimeglassControl, point: Vec2) = try Self.firstPoint(kind.name, kind.controls, fixture,
                                                                                      camera: camera)
            let want: TimeglassSelection
            var tick: Int = Self.lastTick
            var words: [String] = []
            switch found.control {
            case .slot(let k, let s):
                want = TimeglassSelection(pendulum: k, slot: s)
                let isHeld: Bool = fixture.play.schedule.holds[s].contains(k)
                words = [Map.pendulumLabel(k), fixture.value(k), Map.slotText(s, held: isHeld)]
            case .badge(let k), .pendulum(let k), .mark(let k):
                want = TimeglassSelection(pendulum: k, slot: 0)
                words = [Map.pendulumLabel(k), fixture.value(k)]
            case .echo(let k, let t):
                want = TimeglassSelection(pendulum: k, slot: 0)
                tick = t
                words = [fixture.time(t)]
            case .time:
                throw UnsuitableFixture(what: "the field is tapped below")
            }
            let label: String = "tap \(found.control)"
            let rig: Rig = Rig(fixture)
            rig.send(ScenePointerScript.tap(at: found.point, t0: 1))
            rig.time(now: 3)
            XCTAssertEqual(rig.selection, want, "\(label): selected")
            XCTAssertEqual(rig.wantedTick, tick, "\(label): the tick")
            XCTAssertTrue(rig.actions.isEmpty, "\(label): no action")
            for word in words { XCTAssertTrue(Self.announces(rig.feedback, word), "\(label): \(word) is read out") }
            rig.checkParity(label)
        }

        // A tap on the pendulum that is selected already keeps its chosen slot.
        let bob: (control: TimeglassControl, point: Vec2) = try Self.firstPoint(
            "pendulum", pendulums.map { .pendulum($0) }, fixture, camera: camera)
        guard case .pendulum(let k) = bob.control else { throw UnsuitableFixture(what: "a pendulum") }
        let again: Rig = Rig(fixture)
        for _ in 0...k { again.perform(.nextPendulum) }
        again.perform(.moveSlot(2))
        again.send(ScenePointerScript.tap(at: bob.point, t0: 1))
        again.time(now: 3)
        XCTAssertEqual(again.selection, TimeglassSelection(pendulum: k, slot: 2), "the chosen slot is kept")

        // A tap on the bed shows the nearest tick and keeps the selection; a tap on nothing clears it, silently.
        let field: (point: Vec2, tick: Int) = try Self.fieldPoint(fixture, camera: camera)
        again.send(ScenePointerScript.tap(at: field.point, t0: 5))
        again.time(now: 7)
        XCTAssertEqual(again.wantedTick, field.tick, "the nearest tick of the bed")
        XCTAssertTrue(Self.announces(again.feedback, fixture.time(field.tick)), "the tick is read out")
        XCTAssertEqual(again.selection, TimeglassSelection(pendulum: k, slot: 2), "the bed keeps the selection")
        let before: Int = again.log.outputs.count
        again.send(ScenePointerScript.tap(at: try Self.emptyPoint(fixture, camera: camera), t0: 10))
        again.time(now: 12)
        XCTAssertNil(again.selection, "a tap on nothing clears the selection")
        XCTAssertEqual(again.wantedTick, field.tick, "and keeps the tick")
        XCTAssertGreaterThan(again.log.outputs.count, before, "the tap is delivered")
        XCTAssertTrue(Self.feedback(Array(again.log.outputs.dropFirst(before))).isEmpty, "and says nothing")
        XCTAssertTrue(again.actions.isEmpty, "looking sends nothing")
        again.checkParity("taps in a row")

        try checkScrubs(fixture, from: field.point)
        try checkHandBack(fixture)
    }

    /// How a scrub ends.
    enum ScrubEnd: String, CaseIterable { case release, cancel, secondFinger, command }

    /// A drag from the bed three ticks back shows them at once, sends no action, and stays or returns.
    func checkScrubs(_ fixture: Fixture, from start: Vec2) throws {
        for end in ScrubEnd.allCases {
            let label: String = "scrub, \(end.rawValue)"
            let rig: Rig = Rig(fixture)
            let events: [PointerEvent] = Self.scrub(from: start, ticks: -3, t0: 1, release: true)
            rig.send(Array(events.dropLast()))
            let held: TickScrub = try XCTUnwrap(rig.pending, "\(label): a scrub is pending")
            XCTAssertEqual(held.start, Self.lastTick, "\(label): it began on the shown tick")
            XCTAssertEqual(held.steps, -3, "\(label): 24 points are one tick")
            XCTAssertEqual(held.tick, 2, "\(label): its tick")
            XCTAssertEqual(rig.wantedTick, 2, "\(label): the wanted tick follows at once")
            var tick: Int = Self.lastTick
            var selection: TimeglassSelection?
            switch end {
            case .release:
                tick = 2
            case .cancel:
                rig.cancel()
            case .secondFinger:
                rig.send([PointerEvent(id: 2, phase: .began, location: Vec2(start.x + 60, start.y), timestamp: 1.2)])
            case .command:
                rig.perform(.nextPendulum)
                selection = TimeglassSelection(pendulum: 0, slot: 0)
                XCTAssertEqual(rig.wantedTick, Self.lastTick, "\(label): the command runs from the first tick")
                // Moving on changes nothing any more.
                rig.send([PointerEvent(id: ScenePointerScript.pointerID, phase: .moved, location: start,
                                       timestamp: 1.3)])
            }
            if end != .cancel { rig.send([try XCTUnwrap(events.last, "the lift")]) }
            XCTAssertNil(rig.pending, "\(label): nothing pending afterwards")
            XCTAssertEqual(rig.wantedTick, tick, "\(label): the tick afterwards")
            XCTAssertEqual(rig.selection, selection, "\(label): the selection afterwards")
            XCTAssertTrue(rig.actions.isEmpty, "\(label): no action")
            rig.checkParity(label)
        }
    }

    /// The handed-back play, snapshot and present keep the selection and move the elements; another level starts anew.
    func checkHandBack(_ fixture: Fixture) throws {
        let rig: Rig = Rig(fixture)
        let view: PendulumTimeglassInputView = rig.view
        view.perform(.nextPendulum)
        view.perform(.toggleSlot(1))
        let action: PendulumTimeglassAction = try XCTUnwrap(rig.actions.first, "the toggle is sent")
        XCTAssertEqual(action, .toggle(pendulum: "p0", slot: 1, tick: 0))
        let id: Int = PendulumTimeglassPicking.pendulumBase
        let old: String = SceneAccessibilityProbe.elements(of: view)[id]?.accessibilityValue ?? ""
        var play: PendulumTimeglassPlay = fixture.play
        if case .failure(let rejection) = play.apply(action) { XCTFail("the toggle is refused: \(rejection)") }
        let next: TimeglassSceneSnapshot = try PendulumTimeglassSceneCompiler.compile(
            fixture.level, schedule: play.schedule, tick: fixture.focus, tier: 0)
        view.update(level: fixture.level, snapshot: next, present: fixture.present, play: play, tick: 7)
        XCTAssertEqual(view.tick, 7, "the caller's tick")
        XCTAssertEqual(view.interaction?.selection, TimeglassSelection(pendulum: 0, slot: 1), "the selection stays")
        let new: String = SceneAccessibilityProbe.elements(of: view)[id]?.accessibilityValue ?? ""
        XCTAssertFalse(old.isEmpty, "pendulum 0 has a value")
        XCTAssertNotEqual(new, old, "the element reads the new schedule")
        XCTAssertTrue(new.contains("Slot 1 free"), "slot 1 held pendulum 0 at the start and is free now: \(new)")
        view.perform(.undo)
        XCTAssertEqual(rig.actions.last, .undo(tick: 7), "the next action has the caller's tick")

        // The present alone moves the elements: tick 4 at rest, then half a step on in the same snapshot.
        let lower: TimeglassSceneSnapshot = try PendulumTimeglassSceneCompiler.compile(
            fixture.level, schedule: play.schedule, tick: Self.lastTick - 1, tier: 0)
        let blend: TickBlend = try XCTUnwrap(TickBlend(from: Self.lastTick - 1, to: Self.lastTick, frame: 9,
                                                       length: 18))
        view.update(level: fixture.level, snapshot: lower, present: TimeglassPresent(tick: Self.lastTick - 1),
                    play: play)
        XCTAssertEqual(view.tick, play.tick ?? 0, "without a tick the play's own")
        let rest: [SceneFrame] = view.elementModel().map(\.frame)
        view.update(level: fixture.level, snapshot: lower, present: TimeglassPresent(blend: blend), play: play)
        let moving: [SceneFrame] = view.elementModel().map(\.frame)
        XCTAssertEqual(rest.count, fixture.elementIDs.count, "one frame per element")
        XCTAssertEqual(moving.count, rest.count)
        XCTAssertFalse(moving == rest, "the elements follow the drawn step")
        XCTAssertEqual(moving.last, rest.last, "the bed stays")

        let other: Fixture = try Self.fixture("pt-001")
        view.update(level: other.level, snapshot: other.snapshot, present: other.present, play: other.play)
        XCTAssertEqual(view.level, other.level, "the new level")
        XCTAssertEqual(view.interaction?.level, other.level, "and its own controller")
        XCTAssertNil(view.interaction?.selection, "with nothing selected")
        XCTAssertEqual(view.interaction?.wantedTick, other.focus, "at its own start tick")
        XCTAssertEqual(view.elementIDs, other.elementIDs, "and its own elements")
    }

    func testKeysReachTheController() throws {
        let fixture: Fixture = try Self.inputFixture()
        let rig: Rig = Rig(fixture)
        let view: PendulumTimeglassInputView = rig.view
        XCTAssertEqual(view.accessibilityIdentifier, "pendulum-timeglass-input")
        XCTAssertEqual(view.tick, 0, "the tick before the first action")

        // The table: fifteen keys, each with its title.
        let keys: [UIKeyCommand] = view.keyCommands ?? []
        let bindings: [SceneKeyBinding<TimeglassKeyCommand>] = Map.bindings
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), (UIKeyCommand.inputUpArrow, []), (UIKeyCommand.inputDownArrow, []), ("\r", []),
            (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []),
            (UIKeyCommand.inputRightArrow, .shift), (UIKeyCommand.inputLeftArrow, .shift),
            (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand), ("r", .command), (" ", []), ("0", []),
        ]
        var names: Set<String> = []
        var titles: [String] = []
        for key in keys {
            names.insert(SceneAccessibilityProbe.keyName(key.input ?? "", key.modifierFlags))
            titles.append(key.title)
        }
        XCTAssertEqual(table.count, 15, "fifteen rows")
        XCTAssertEqual(keys.count, table.count, "one key command per row")
        XCTAssertEqual(names, SceneAccessibilityProbe.keyNames(table), "the key table")
        XCTAssertEqual(titles.sorted(), Self.keyTitles.sorted(), "the key titles")
        XCTAssertEqual(PendulumTimeglassInputView.title(.toggleSlot(3)), Map.toggleAction(3), "a named slot")

        // Every command through its own key, with the selection and the tick expected after it, by hand.
        let none: TimeglassSelection? = nil
        let steps: [(command: TimeglassKeyCommand, selection: TimeglassSelection?, tick: Int)] = [
            (.moveSlot(1), none, 5), (.moveSlot(-1), none, 5), (.toggleChosen, none, 5),
            (.nextPendulum, Self.at(0, 0), 5),
            (.moveSlot(1), Self.at(0, 1), 5), (.toggleChosen, Self.at(0, 1), 5), (.moveSlot(-1), Self.at(0, 0), 5),
            (.moveSlot(-1), Self.at(0, 3), 5), (.toggleChosen, Self.at(0, 3), 5), (.moveSlot(1), Self.at(0, 0), 5),
            (.nextPendulum, Self.at(1, 0), 5), (.nextPendulum, Self.at(2, 0), 5), (.previousPendulum, Self.at(1, 0), 5),
            (.previousPendulum, Self.at(0, 0), 5), (.previousPendulum, Self.at(3, 0), 5),
            (.toggleChosen, Self.at(3, 0), 5),
            (.nextPendulum, Self.at(0, 0), 5), (.moveTick(1), Self.at(0, 0), 5), (.moveTick(-1), Self.at(0, 0), 4),
            (.firstTick, Self.at(0, 0), 0), (.moveTick(-1), Self.at(0, 0), 0), (.moveTick(1), Self.at(0, 0), 1),
            (.lastTick, Self.at(0, 0), 5), (.clearSelection, none, 5), (.previousPendulum, Self.at(3, 0), 5),
            (.clearSelection, none, 5), (.undo, none, 5), (.redo, none, 5), (.restart, none, 5), (.check, none, 5),
            (.resetView, none, 5),
        ]
        var used: Set<String> = []
        for (index, step) in steps.enumerated() {
            let label: String = "step \(index) \(step.command)"
            guard let key: UIKeyCommand = SceneAccessibilityProbe.key(for: step.command, in: keys, bindings: bindings),
                  let routed: TimeglassKeyCommand = SceneKeyCommands.command(of: key, in: bindings) else {
                XCTFail("\(label): no key")
                continue
            }
            XCTAssertEqual(routed, step.command, "\(label): the routed command")
            XCTAssertEqual(key.title, PendulumTimeglassInputView.title(step.command), "\(label): title")
            used.insert(key.title)
            rig.perform(routed)
            XCTAssertEqual(rig.selection, step.selection, "\(label): the selection")
            XCTAssertEqual(rig.wantedTick, step.tick, "\(label): the tick")
        }
        XCTAssertEqual(used, Set(Self.keyTitles), "every key was used")

        // Two toggles of pendulum 0 and the four history actions; nothing else.
        let wanted: [PendulumTimeglassAction] = [
            .toggle(pendulum: "p0", slot: 1, tick: 0), .toggle(pendulum: "p0", slot: 3, tick: 0), .undo(tick: 0),
            .redo(tick: 0), .restart(tick: 0), .commit(tick: 0),
        ]
        XCTAssertEqual(rig.actions, wanted, "the actions of the key sequence")
        let said: [TimeglassFeedback] = rig.feedback
        var asks: Int = 0
        var locks: Int = 0
        for item in said {
            if item == .announce("Select a pendulum first") { asks += 1 }
            if item == .cue(.lockPendulum) { locks += 1 }
        }
        XCTAssertEqual(asks, 3, "three commands need a pendulum")
        XCTAssertEqual(locks, 1, "one lock cue")
        XCTAssertTrue(said.contains(.announce("Pendulum 3 is locked")), "a locked pendulum says so")
        for k in 0..<fixture.level.pendulumCount {
            XCTAssertTrue(Self.announces(said, fixture.value(k)), "pendulum \(k) is read out")
        }
        for tick in [0, 1, 4, 5] { XCTAssertTrue(Self.announces(said, fixture.time(tick)), "tick \(tick) is read out") }
        rig.checkParity("keys")
        print("PROBE input-keys \(Self.inputID) keys=\(keys.count) commands=\(steps.count)")
    }

    func testElementsAndTheirActions() throws {
        let fixture: Fixture = try Self.inputFixture()
        let rig: Rig = Rig(fixture)
        let view: PendulumTimeglassInputView = rig.view
        let controls: [ObjectControl] = Map.controls(level: fixture.level, play: fixture.play, selection: nil,
                                                     wantedTick: Self.lastTick)
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        XCTAssertEqual(view.elementIDs, fixture.elementIDs, "the pendulums in order, then the time")
        XCTAssertEqual(elements.count, 5, "four pendulums and the time")
        // Slot 0 holds pendulums 0 and 1 at the start.
        let firstSlot: [String] = ["Slot 0 held", "Slot 0 held", "Slot 0 free", "Slot 0 free"]
        let history: Set<String> = ["Undo", "Redo", "Restart", "Check"]
        for (k, slot) in firstSlot.enumerated() {
            let element: UIAccessibilityElement = try XCTUnwrap(elements[PendulumTimeglassPicking.pendulumBase + k],
                                                                "pendulum \(k) has an element")
            XCTAssertEqual(element.accessibilityLabel, "Pendulum \(k)")
            let value: String = element.accessibilityValue ?? ""
            XCTAssertFalse(fixture.value(k).isEmpty, "pendulum \(k) has a reading")
            XCTAssertTrue(value.contains(fixture.value(k)) && value.contains(slot), "pendulum \(k): \(value)")
            XCTAssertEqual(value.contains("locked"), k == Self.lockedPendulum, "pendulum \(k): \(value)")
            let names: [String] = SceneAccessibilityProbe.actionNames(of: element)
            XCTAssertEqual(Set(names), history.union(["Hold or free slot 0"]), "pendulum \(k): actions")
            XCTAssertEqual(names.count, 5, "pendulum \(k): each action once")
        }
        let time: UIAccessibilityElement = try XCTUnwrap(elements[PendulumTimeglassPicking.timeID], "the time")
        XCTAssertEqual(time.accessibilityLabel, "Time")
        XCTAssertFalse(fixture.time(Self.lastTick).isEmpty, "the tick has a reading")
        XCTAssertEqual(time.accessibilityValue, fixture.time(Self.lastTick), "the shown tick")
        let failures: [String] = SceneAccessibilityProbe.elementFailures(
            Self.inputID, controls: controls, elements: elements, model: view.elementModel(),
            traits: { (_: ObjectControl) -> UIAccessibilityTraits in .adjustable }, touchTarget: Self.touchTarget,
            tolerance: Self.frameTolerance)
        for failure in failures { XCTFail(failure) }

        // Moving focus selects nothing and says nothing.
        view.accessibilityFocus(id: PendulumTimeglassPicking.pendulumBase + 1)
        XCTAssertNil(view.interaction?.selection, "focus selects nothing")
        XCTAssertTrue(rig.log.outputs.isEmpty, "focus delivers nothing")

        // Each action on the UIKit element, through the view's entry and on the pure controller.
        let first: Int = PendulumTimeglassPicking.pendulumBase
        let timeID: Int = PendulumTimeglassPicking.timeID
        let cases: [(name: String, control: Int, steps: [ControlAction], sent: [PendulumTimeglassAction],
                     selection: TimeglassSelection?, tick: Int)] = [
            ("pendulum 0 slots", first, [.increment, .increment, .decrement], [], Self.at(0, 1), 5),
            ("pendulum 2 slot down", first + 2, [.decrement], [], Self.at(2, 3), 5),
            ("pendulum 2 activate", first + 2, [.activate], [], Self.at(2, 0), 5),
            ("pendulum 1 toggle", first + 1, [.named("Hold or free slot 0")],
             [.toggle(pendulum: "p1", slot: 0, tick: 0)], Self.at(1, 0), 5),
            ("pendulum 0 next toggle", first, [.increment, .named("Hold or free slot 1")],
             [.toggle(pendulum: "p0", slot: 1, tick: 0)], Self.at(0, 1), 5),
            ("pendulum 3 locked", first + 3, [.named("Hold or free slot 0")], [], Self.at(3, 0), 5),
            ("time both ways", timeID, [.decrement, .decrement, .increment], [], nil, 4),
            ("time activate", timeID, [.activate], [], nil, 5),
            ("Undo", first, [.named("Undo")], [.undo(tick: 0)], nil, 5),
            ("Redo", first + 1, [.named("Redo")], [.redo(tick: 0)], nil, 5),
            ("Restart", first + 2, [.named("Restart")], [.restart(tick: 0)], nil, 5),
            ("Check", first + 3, [.named("Check")], [.commit(tick: 0)], nil, 5),
        ]
        for access in cases {
            let byElement: Rig = Rig(fixture)
            let byEntry: Rig = Rig(fixture)
            var pure: PendulumTimeglassInteraction = Self.makePure(fixture)
            let driven: (outputs: [TimeglassInteractionOutput], trace: [AccessibilityStepTrace]) =
                SceneAccessibilityProbe.driveAccessibility(access.steps, control: access.control,
                                                           byElement: byElement.view, byEntry: byEntry.view,
                                                           pure: &pure, state: fixture.state, tick: 0)
            XCTAssertEqual(driven.trace.count, access.steps.count, "\(access.name): every step ran")
            for record in driven.trace {
                XCTAssertTrue(record.elementFound, "\(access.name): element \(access.control)")
                if case .named(let name) = record.step {
                    XCTAssertEqual(record.offered, true, "\(access.name): the element offers \(name)")
                }
            }
            XCTAssertEqual(byElement.actions, access.sent, "\(access.name): actions")
            XCTAssertEqual(byElement.selection, access.selection, "\(access.name): selection")
            XCTAssertEqual(byElement.wantedTick, access.tick, "\(access.name): tick")
            Self.checkParity("\(access.name) by element", view: byElement.view, log: byElement.log, pure: pure,
                             outputs: driven.outputs)
            Self.checkParity("\(access.name) by entry", view: byEntry.view, log: byEntry.log, pure: pure,
                             outputs: driven.outputs)
            // The element follows: the chosen slot of a pendulum, the shown tick of the time.
            let after: String = SceneAccessibilityProbe.elements(of: byElement.view)[access.control]?
                .accessibilityValue ?? ""
            if access.control == timeID {
                XCTAssertEqual(after, fixture.time(access.tick), "\(access.name): the element's tick")
                XCTAssertTrue(Self.announces(byElement.feedback, fixture.time(access.tick)), "\(access.name): read out")
            } else if let selection = access.selection {
                XCTAssertTrue(after.contains("Slot \(selection.slot) "), "\(access.name): chosen slot in \(after)")
            }
            if access.control == first + 2, access.steps == [.activate] {
                XCTAssertTrue(Self.announces(byElement.feedback, fixture.value(2)), "\(access.name): read out")
            }
            if access.control == first + 3, access.sent.isEmpty {
                let refusal: [TimeglassFeedback] = [.cue(.lockPendulum), .announce("Pendulum 3 is locked")]
                XCTAssertEqual(byElement.feedback, refusal, "\(access.name): the refusal")
            }
        }
        print("PROBE input-elements \(Self.inputID) elements=\(elements.count)")
    }

    func testObjectOutsideTheViewHasNoElement() throws {
        let fixture: Fixture = try Self.inputFixture()
        let rig: Rig = Rig(fixture)
        let view: PendulumTimeglassInputView = rig.view
        let all: Set<Int> = Set(fixture.elementIDs)
        XCTAssertEqual(Set(view.elementIDs), all, "every object has an element at the authored view")

        // Zoomed to the nearest distance, then turned to the left by a drag that starts on anything but the time.
        let authored: OrbitCamera = try XCTUnwrap(view.interaction, "a controller").camera
        rig.send(Self.pinch(at: try Self.emptyPoint(fixture, camera: authored), from: 60, to: 480, t0: 5))
        let near: PendulumTimeglassInteraction = try XCTUnwrap(view.interaction, "a controller")
        XCTAssertEqual(near.orbit.distance, near.orbit.limits.distance.lowerBound, "the nearest distance")
        let start: Vec2 = try XCTUnwrap(PickableSampling.gridPoint(
            viewport: Self.viewport, margin: Self.margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                switch Self.pick(fixture, point, camera: near.camera) {
                case .none, .blocker: return true
                case .control(.time, _), .control(.echo, _): return false
                case .control: return true
                }
            }), "a view point that does not scrub")
        rig.send(ScenePointerScript.drag(from: start, step: Vec2(-25, -20), moves: Self.dragMoves, t0: 10))
        let turned: PendulumTimeglassInteraction = try XCTUnwrap(view.interaction, "a controller")
        XCTAssertFalse(turned.orbit.yaw == near.orbit.yaw, "the drag turns the view")
        XCTAssertTrue(rig.actions.isEmpty, "looking round sends nothing")

        let kept: Set<Int> = Set(SceneAccessibilityProbe.elements(of: view).keys)
        let outside: Set<Int> = all.subtracting(kept)
        XCTAssertFalse(outside.isEmpty, "the zoom pushes an object out of the view")
        let framing: [Pickable] = PendulumTimeglassPicking.elementPickables(fixture.snapshot, level: fixture.level,
                                                                            present: fixture.present)
        for id in outside.sorted() {
            // By an own projection, no corner of an object without an element lies in the view.
            var corners: Int = 0
            var inside: Int = 0
            for pickable in framing where pickable.id == id {
                for corner in Self.corners(of: pickable.shape) {
                    corners += 1
                    let projected: Vec2? = SceneTestGeometry.screen(corner, turned.camera, Self.viewport)
                    guard let at: Vec2 = projected else { continue }
                    if SceneTestGeometry.inside(at, Self.viewport, margin: 0) { inside += 1 }
                }
            }
            XCTAssertGreaterThan(corners, 0, "\(id): it is framed")
            XCTAssertEqual(inside, 0, "\(id): \(inside) corners lie in the view")

            // The keys still reach it and read it; the camera stays, so it still has no element.
            rig.perform(.clearSelection)
            if id == PendulumTimeglassPicking.timeID {
                rig.perform(.firstTick)
                XCTAssertTrue(Self.announces(rig.log.outputs.last?.feedback ?? [], fixture.time(0)), "\(id): read out")
            } else {
                let k: Int = id - PendulumTimeglassPicking.pendulumBase
                for _ in 0...k { rig.perform(.nextPendulum) }
                XCTAssertEqual(rig.selection, TimeglassSelection(pendulum: k, slot: 0), "\(id): reached by key")
                XCTAssertTrue(Self.announces(rig.log.outputs.last?.feedback ?? [], fixture.value(k)), "\(id): read out")
            }
            XCTAssertNil(SceneAccessibilityProbe.elements(of: view)[id], "\(id): still no element")
        }
        rig.checkParity("outside the view")
        XCTAssertTrue(SceneAccessibilityProbe.containerNames(of: view).contains("Reset view"), "Reset view is offered")
        view.performAccessibility(id: SceneAccessibility.resetViewID, action: .activate)
        XCTAssertTrue(view.interaction?.camera == authored, "Reset view returns the authored view")
        XCTAssertEqual(Set(SceneAccessibilityProbe.elements(of: view).keys), all, "and brings every element back")
        print("PROBE input-outside \(Self.inputID) outside=\(outside.sorted())")
    }

    func testCameraDragOffersResetView() throws {
        let fixture: Fixture = try Self.inputFixture()
        let camera: OrbitCamera = Self.makePure(fixture).camera
        // An orbit starts on empty space and on a pendulum.
        let bob: (control: TimeglassControl, point: Vec2) = try Self.firstPoint(
            "pendulum", (0..<fixture.level.pendulumCount).map { .pendulum($0) }, fixture, camera: camera)
        let starts: [(name: String, point: Vec2)] = [
            ("empty space", try Self.emptyPoint(fixture, camera: camera)), ("\(bob.control)", bob.point),
        ]
        for start in starts {
            let rig: Rig = Rig(fixture)
            let pure: PendulumTimeglassInteraction = Self.makePure(fixture)
            XCTAssertFalse(rig.view.showsResetView, "\(start.name): no Reset view at the authored view")
            XCTAssertFalse(SceneAccessibilityProbe.containerNames(of: rig.view).contains("Reset view"), start.name)
            let dx: Double = start.point.x < Self.viewport.x / 2 ? 60 : -60
            let events: [PointerEvent] = ScenePointerScript.drag(
                from: start.point, to: Vec2(start.point.x + dx, start.point.y), moves: Self.dragMoves, t0: 20)
            let dragged: CameraDragResult = SceneAccessibilityProbe.checkCameraDrag(
                Self.inputID, events: events, view: rig.view, log: rig.log, pure: pure, viewport: Self.viewport,
                snapshot: fixture.snapshot, state: fixture.state, tick: 0, authored: pure.camera,
                hasAction: { (output: TimeglassInteractionOutput) -> Bool in !output.actions.isEmpty })
            for failure in dragged.failures { XCTFail("\(start.name): \(failure)") }
            XCTAssertTrue(dragged.reset, "\(start.name): Reset view is offered after the drag")
            XCTAssertFalse(rig.view.showsResetView, "\(start.name): and gone after it was used")
            XCTAssertNil(rig.selection, "\(start.name): an orbit selects nothing")
            XCTAssertEqual(rig.wantedTick, Self.lastTick, "\(start.name): and keeps the tick")
        }
    }

    // MARK: - One camera

    func testPictureAndPickingShareTheCamera() throws {
        let size: Int = Self.cameraSize
        let view: Vec2 = Vec2(Double(size), Double(size))
        for id in ["pt-001", "pt-081"] {
            let fixture: Fixture = try Self.fixture(id)
            let drawing: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: try Lit.look())
            let host: RenderHost = try RenderHost(scene: drawing)
            let unset: StillImage = try Lit.frame(host, size: size)
            XCTAssertGreaterThan(StillProbe.litPixels(unset), 0, "\(id): the first frame shows the scene")
            drawing.camera = Self.makePure(fixture, view: view).camera
            let explicit: StillImage = try Lit.frame(host, size: size)
            XCTAssertTrue(explicit == unset, "\(id): the controller's first camera gives the bytes of nil")

            let camera: OrbitCamera = try Self.orbitedCamera(fixture, edge: size)
            drawing.camera = camera
            let orbited: StillImage = try Lit.frame(host, size: size)
            XCTAssertFalse(orbited == unset, "\(id): an orbited camera changes the picture")
            XCTAssertEqual(drawing.drawnPresent, fixture.present, "\(id): the present to pick at")
            XCTAssertTrue(drawing.drawnSnapshot == fixture.snapshot, "\(id): the snapshot to pick in")
            var seen: Int = 0
            for k in 0..<fixture.level.pendulumCount {
                drawing.setHighlight(TimeglassSelection(pendulum: k, slot: 0), gain: Self.gain)
                let lit: StillImage = try Lit.frame(host, size: size)
                let inner: [Int] = Self.innerPixels(Self.changedPixels(lit, orbited), edge: size)
                XCTAssertFalse(inner.isEmpty, "\(id): pendulum \(k) is lit")
                let bob: ProjectedCoverage = try Self.bob(k, fixture, camera: camera, edge: size)
                let onBob: [Int] = inner.filter { (pixel: Int) -> Bool in bob.cells[pixel] }
                var bobs: Int = 0
                var picked: Int = 0
                var wrong: [String] = []
                for list in [inner, onBob] {
                    for index in stride(from: 0, to: list.count, by: max(1, list.count / Self.pickLimit)) {
                        let x: Double = Double(list[index] % size) + 0.5
                        let y: Double = Double(list[index] / size) + 0.5
                        let hit: TimeglassPick = Self.pick(fixture, Vec2(x, y), camera: camera, view: view)
                        picked += 1
                        switch hit {
                        case .control(.pendulum(k), _): bobs += 1
                        case .control(.slot(k, _), _), .control(.badge(k), _): break
                        default: wrong.append("(\(x), \(y)) \(hit)")
                        }
                    }
                }
                if !onBob.isEmpty, bobs > 0 { seen += 1 }
                print("PROBE input-camera \(id) pendulum=\(k) lit=\(inner.count) bob=\(onBob.count) picked=\(picked) "
                      + "asPendulum=\(bobs) wrong=\(wrong.count)")
                XCTAssertTrue(wrong.isEmpty, "\(id): pendulum \(k) is picked as something else: \(wrong)")
            }
            XCTAssertGreaterThan(seen, 0, "\(id): a lit bob is picked as its pendulum")

            drawing.setHighlight(nil, gain: Self.gain)
            drawing.camera = nil
            let back: StillImage = try Lit.frame(host, size: size)
            XCTAssertTrue(back == unset, "\(id): nil restores the authored picture")
            Lit.expectLit(drawing, id)
            Lit.finish(host, "\(id) camera")
        }
    }

    func testFallbackDrawsWithTheControllersCamera() throws {
        let fixture: Fixture = try Self.inputFixture()
        let size: Int = Self.stillSize
        let look: TimeglassLook = try Lit.look()
        let camera: OrbitCamera = try Self.orbitedCamera(fixture, edge: size)
        let selection: TimeglassSelection = TimeglassSelection(pendulum: 0, slot: 0)

        // The references: the flat drawing itself with the authored view and with the orbited camera.
        let flat: PendulumTimeglassGeometryDrawing = PendulumTimeglassGeometryDrawing(snapshot: fixture.snapshot)
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let authored: StillImage = try Lit.frame(flatHost, size: size)
        flat.camera = camera
        let orbited: StillImage = try Lit.frame(flatHost, size: size)
        XCTAssertNil(flat.failureReason, flat.failureReason ?? "")
        Lit.finish(flatHost, "flat references")
        XCTAssertGreaterThan(StillProbe.litPixels(orbited), 0, "the flat scene is not empty")
        XCTAssertFalse(orbited == authored, "the flat scene follows the camera")

        // (a) The parts of the variant programs cannot be built: the lit scene falls back in the same view.
        let broken: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: look)
        broken.camera = camera
        let brokenHost: RenderHost = try RenderHost(scene: broken)
        let lit: StillImage = try Lit.frame(brokenHost, size: size)
        Lit.expectLit(broken, "before the highlight")
        XCTAssertFalse(lit == orbited, "the lit scene is not the flat one")
        broken.failAfterBuildsForTesting = broken.partBuilds
        broken.setHighlight(selection, gain: Self.gain)
        let fallen: StillImage = try Lit.frame(brokenHost, size: size)
        XCTAssertNotNil(broken.fallbackReason, "a variant that cannot be built draws the flat scene")
        XCTAssertTrue(fallen == orbited, "in the controller's view and without a highlight")
        broken.camera = nil
        XCTAssertTrue(try Lit.frame(brokenHost, size: size) == authored, "nil returns the authored view")
        broken.camera = camera
        XCTAssertTrue(try Lit.frame(brokenHost, size: size) == orbited, "a camera set later reaches the fallback")
        Lit.finish(brokenHost, "broken variant")

        // (b) A fallback that starts after the orbit has its camera too, and keeps it with a new tick.
        let late: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: look)
        late.failSetupForTesting = true
        late.camera = camera
        let lateHost: RenderHost = try RenderHost(scene: late)
        XCTAssertTrue(try Lit.frame(lateHost, size: size) == orbited, "a fallback started after the orbit")
        XCTAssertNotNil(late.fallbackReason, "the forced failure draws the flat scene")
        late.update(schedule: fixture.play.schedule, tick: 0)
        XCTAssertFalse(try Lit.frame(lateHost, size: size) == orbited, "tick 0 is another picture")
        late.update(schedule: fixture.play.schedule, tick: fixture.focus)
        XCTAssertTrue(try Lit.frame(lateHost, size: size) == orbited, "a new tick keeps the camera")
        Lit.finish(lateHost, "fallback after the orbit")

        // (c) With no camera set, the target's fallback is the picture of R03-G19-04.
        let plain: PendulumTimeglassLitDrawing = try Lit.drawing(try TimeglassLitShot.target(Self.inputID), look: look)
        plain.failSetupForTesting = true
        let plainHost: RenderHost = try RenderHost(scene: plain)
        let hex: String = try StillProbe.record(try Lit.frame(plainHost, size: size), id: Self.inputID, folder: nil)
        XCTAssertNotNil(plain.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertEqual(hex, Self.flatDigest, "the stored flat still")
        Lit.finish(plainHost, "fallback without a camera")
    }

    // MARK: - Highlight and pacer answers

    /// `snapshot` whose dial `k` lost its last vertex, so that its codes are refused.
    static func damagedDial(_ snapshot: TimeglassSceneSnapshot, _ k: Int) -> TimeglassSceneSnapshot {
        var parts: [TimeglassScenePart] = []
        for part in snapshot.parts {
            guard part.kind == .dial, part.index == k else {
                parts.append(part)
                continue
            }
            let mesh: Mesh = PendulumTimeglassLitSafetyTests.withoutLastVertex(part.mesh)
            parts.append(TimeglassScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh,
                                            records: part.records))
        }
        return TimeglassSceneSnapshot(
            levelFingerprint: snapshot.levelFingerprint, schedule: snapshot.schedule, tick: snapshot.tick,
            tier: snapshot.tier, detailTier: snapshot.detailTier, parts: parts, echoes: snapshot.echoes,
            pendulums: snapshot.pendulums, verdict: snapshot.verdict, readout: snapshot.readout,
            judgement: snapshot.judgement, vertexCount: snapshot.vertexCount - 1, drawCalls: snapshot.drawCalls,
            boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    func testUncodedDialIsLitWhole() throws {
        let fixture: Fixture = try Self.fixture("pt-041")
        let size: Int = Self.cameraSize
        let look: TimeglassLook = try Lit.look()
        let footprint: TimeglassFootprint = try fixture.shot.footprint(look: look, size: size)
        let drawing: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let first: TimeglassSelection = TimeglassSelection(pendulum: 0, slot: 0)
        let other: TimeglassSelection = TimeglassSelection(pendulum: 0, slot: 2)

        // With codes the chosen slot decides the picture.
        drawing.setHighlight(first, gain: Self.gain)
        let coded: StillImage = try Lit.frame(host, size: size)
        drawing.setHighlight(other, gain: Self.gain)
        XCTAssertFalse(try Lit.frame(host, size: size) == coded, "a coded dial shows its chosen slot")
        Lit.expectLit(drawing, "coded dial")

        // Without them the whole dial is lit in full strength, whatever slot is chosen.
        drawing.setHighlight(nil, gain: Self.gain)
        drawing.useSnapshotForTesting(Self.damagedDial(fixture.snapshot, 0))
        let plain: StillImage = try Lit.frame(host, size: size)
        let reason: String = drawing.codeReason ?? ""
        XCTAssertTrue(reason.contains("dial 0"), "the reason names the part: \(reason)")
        drawing.setHighlight(first, gain: Self.gain)
        let whole: StillImage = try Lit.frame(host, size: size)
        drawing.setHighlight(other, gain: Self.gain)
        XCTAssertTrue(try Lit.frame(host, size: size) == whole, "the chosen slot makes no difference")
        XCTAssertNil(drawing.fallbackReason, drawing.fallbackReason ?? "")
        Lit.finish(host, "uncoded dial")

        // Every slot and the badge rise.
        for code in 0...fixture.level.loop {
            let mask: ProjectedCoverage = footprint.visible(least: Lit.leastPixels) { (piece: TimeglassPiece) -> Bool in
                piece.kind == .dial && piece.index == 0 && piece.code == code
            }.mask
            let before: (mean: Double, pixels: Int) = Lit.mean(plain, mask)
            let after: Double = Lit.mean(whole, mask).mean
            print("PROBE input-uncoded code=\(code) pixels=\(before.pixels) "
                  + "rise=\(String(format: "%.5f", after - before.mean))")
            XCTAssertGreaterThanOrEqual(before.pixels, Lit.leastPixels, "code \(code) is visible")
            XCTAssertGreaterThan(after, before.mean, "code \(code) is lit")
        }
    }

    func testShowFollowsThePacer() throws {
        let fixture: Fixture = try Self.inputFixture()
        let look: TimeglassLook = try Lit.look()
        let length: Int = look.transitionLength(variety: fixture.shot.variety)
        let schedule: TimeglassSchedule = try Self.toggled(fixture, pendulum: 0, slot: 1)
        let selection: TimeglassSelection = TimeglassSelection(pendulum: 0, slot: 1)
        let drawing: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        // The reference is set by hand with the calls the contract names.
        let reference: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: look)
        let referenceHost: RenderHost = try RenderHost(scene: reference)
        let settings: TimeglassInputSettings = .standard
        var pacer: TickPacer<TimeglassPictureContent> = try XCTUnwrap(
            TickPacer(turnRest: settings.turnRest, cutGap: settings.cutGap))

        // Frames 0 … 9 the start with pendulum 0 lit, then one tick back, then a toggle with another slot chosen.
        let start: TickState<TimeglassPictureContent> = Self.state(fixture, TimeglassSelection(pendulum: 0, slot: 0))
        let back: TickState<TimeglassPictureContent> = TickState(content: start.content, tick: fixture.focus - 1)
        let edited: TickState<TimeglassPictureContent> = Self.state(fixture, selection, tick: fixture.focus - 1,
                                                                    schedule: schedule)
        let editFrame: Int = 10 + length + 1
        var cuts: Int = 0
        var steps: Int = 0
        var holds: Int = 0
        var last: StillImage?
        for frame in 0..<(editFrame + 16) {
            let wanted: TickState<TimeglassPictureContent> = frame < 10 ? start : (frame < editFrame ? back : edited)
            let picture: TickPicture<TimeglassPictureContent> = pacer.picture(at: frame, wanted: wanted,
                                                                              stepLength: length)
            let builds: Int = drawing.partBuilds
            drawing.show(picture)
            switch picture {
            case .hold:
                holds += 1
            case .cut(let state):
                cuts += 1
                reference.update(schedule: state.content.schedule, tick: state.tick)
                reference.setHighlight(state.content.selection, gain: state.content.gain)
            case .step(let from, let to, let at, let of):
                steps += 1
                reference.setTransition(from: from, to: to, frame: at, length: of)
            }
            XCTAssertEqual(drawing.drawnPresent, reference.drawnPresent, "frame \(frame): the present")
            XCTAssertTrue(drawing.drawnSnapshot == reference.drawnSnapshot, "frame \(frame): the snapshot")
            let image: StillImage = try Lit.frame(host, size: Self.pacedSize)
            let want: StillImage = try Lit.frame(referenceHost, size: Self.pacedSize)
            XCTAssertTrue(image == want, "frame \(frame): the picture of the calls by hand")
            if case .hold = picture {
                XCTAssertTrue(image == last, "frame \(frame): hold keeps the picture")
                XCTAssertEqual(drawing.partBuilds, builds, "frame \(frame): and builds nothing")
            }
            last = image
        }
        print("PROBE input-show cuts=\(cuts) steps=\(steps) holds=\(holds) length=\(length)")
        XCTAssertEqual(cuts, 2, "the start and the edit")
        XCTAssertEqual(steps, length + 1, "one step with its last frame")
        XCTAssertGreaterThan(holds, 10, "the rest is held")
        XCTAssertEqual(pacer.shown, edited, "the last wanted state is shown")
        XCTAssertEqual(drawing.drawnSnapshot.schedule, schedule, "with the toggled schedule")
        XCTAssertEqual(drawing.drawnPresent, TimeglassPresent(tick: fixture.focus - 1), "at rest")

        // A hold leaves even a highlight that was changed by hand.
        drawing.setHighlight(nil, gain: Self.gain)
        let dark: StillImage = try Lit.frame(host, size: Self.pacedSize)
        XCTAssertFalse(dark == last, "the cut had set the highlight")
        drawing.show(.hold)
        XCTAssertTrue(try Lit.frame(host, size: Self.pacedSize) == dark, "hold sets nothing")
        Lit.expectLit(drawing, "show")
        Lit.expectLit(reference, "reference")
        Lit.finish(host, "show")
        Lit.finish(referenceHost, "reference")
    }

    func testRefusedCutKeepsPictureAndHighlight() throws {
        let fixture: Fixture = try Self.inputFixture()
        let drawing: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: try Lit.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Lit.frame(host, size: Self.pacedSize)
        drawing.show(.cut(Self.state(fixture, TimeglassSelection(pendulum: 0, slot: 0))))
        let before: StillImage = try Lit.frame(host, size: Self.pacedSize)
        XCTAssertFalse(before == plain, "the first cut lights pendulum 0")

        // A tick beyond the horizon is refused by the scene cache.
        let next: TimeglassSelection = TimeglassSelection(pendulum: 1, slot: 0)
        drawing.show(.cut(Self.state(fixture, next, tick: Self.lastTick + 1)))
        XCTAssertNotNil(drawing.sceneReason, "the cut is refused")
        XCTAssertEqual(drawing.drawnPresent, fixture.present, "the present stays")
        XCTAssertTrue(drawing.drawnSnapshot == fixture.snapshot, "the snapshot stays")
        XCTAssertTrue(try Lit.frame(host, size: Self.pacedSize) == before, "the picture and its highlight stay")

        drawing.show(.cut(Self.state(fixture, next)))
        XCTAssertNil(drawing.sceneReason, "a good cut clears the reason")
        let moved: StillImage = try Lit.frame(host, size: Self.pacedSize)
        XCTAssertFalse(moved == before, "and lights pendulum 1")
        XCTAssertFalse(moved == plain, "and lights pendulum 1")
        Lit.expectLit(drawing, "refused cut")
        Lit.finish(host, "refused cut")
    }

    func testPictureOfAnotherLevelChangesNothing() throws {
        let fixture: Fixture = try Self.inputFixture()
        let foreign: Fixture = try Self.fixture("pt-021")
        let drawing: PendulumTimeglassLitDrawing = try Lit.drawing(fixture.shot, look: try Lit.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.show(.cut(Self.state(fixture, TimeglassSelection(pendulum: 0, slot: 0))))
        let before: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let next: TimeglassSelection = TimeglassSelection(pendulum: 1, slot: 1)
        // A schedule this level would accept, but under another level's name, so only the name can refuse it.
        let disguised: TimeglassPictureContent = TimeglassPictureContent(
            levelID: foreign.level.id, schedule: try Self.toggled(fixture, pendulum: 0, slot: 1), selection: next,
            gain: Self.gain)
        let pictures: [TickPicture<TimeglassPictureContent>] = [
            .cut(Self.state(foreign, nil)), .cut(TickState(content: disguised, tick: 1)),
        ]
        for (index, picture) in pictures.enumerated() {
            let builds: Int = drawing.partBuilds
            drawing.show(picture)
            XCTAssertEqual(drawing.drawnPresent, fixture.present, "case \(index): the present stays")
            XCTAssertTrue(drawing.drawnSnapshot == fixture.snapshot, "case \(index): the snapshot stays")
            XCTAssertNil(drawing.sceneReason, "case \(index): it is ignored, not refused")
            XCTAssertTrue(try Lit.frame(host, size: Self.pacedSize) == before, "case \(index): the picture stays")
            XCTAssertEqual(drawing.partBuilds, builds, "case \(index): nothing is built")
        }
        // The same picture under the level's own name is drawn.
        drawing.show(.cut(Self.state(fixture, next, tick: 1, schedule: disguised.schedule)))
        XCTAssertFalse(try Lit.frame(host, size: Self.pacedSize) == before, "its own level is shown")
        XCTAssertEqual(drawing.drawnPresent, TimeglassPresent(tick: 1))
        Lit.expectLit(drawing, "another level")
        Lit.finish(host, "another level")
    }

    // MARK: - Strip

    /// The buttons and texts inside a view's body, read by reflection.
    @MainActor
    struct Pieces {
        var strips: [PuzzleSlotStrip] = []
        var buttons: [PuzzlePanelButton] = []
        var texts: [Text] = []

        /// The pieces of `view`'s body.
        init(of view: PendulumTimeglassSlotStrip) { collect(view.body, depth: 0) }

        /// Walks stored values; a piece is not entered. The depth bound is far above a strip's nesting.
        private mutating func collect(_ value: Any, depth: Int) {
            if let time = value as? PuzzleTimeStrip { collect(time.body, depth: depth + 1); return }
            if let strip = value as? PuzzleSlotStrip { strips.append(strip); return }
            if let button = value as? PuzzlePanelButton { buttons.append(button); return }
            if let text = value as? Text { texts.append(text); return }
            guard depth < 40 else { return }
            for child in Mirror(reflecting: value).children { collect(child.value, depth: depth + 1) }
        }

        /// The one slot strip, and the one button labelled `label`.
        func strip() throws -> PuzzleSlotStrip {
            guard strips.count == 1 else { throw UnsuitableFixture(what: "\(strips.count) slot strips") }
            return strips[0]
        }
        func button(_ label: String) throws -> PuzzlePanelButton {
            let named: [PuzzlePanelButton] = buttons.filter { (one: PuzzlePanelButton) -> Bool in one.label == label }
            guard named.count == 1 else { throw UnsuitableFixture(what: "\(named.count) buttons \(label)") }
            return named[0]
        }

        /// Presses slot `slot` once, through the button that the strip makes for it.
        func press(slot: Int) throws {
            let strip: PuzzleSlotStrip = try strip()
            guard let shown = strip.slots.first(where: { (one: PuzzleSlot) -> Bool in one.id == slot }) else {
                throw UnsuitableFixture(what: "no button of slot \(slot)")
            }
            strip.button(shown, edge: 44, stacks: false).press()
        }

        /// Presses the button labelled `label` once: runs the action it was made with.
        func press(_ label: String) throws {
            let action: Any? = Mirror(reflecting: try button(label)).descendant("action")
            guard let run = action as? () -> Void else { throw UnsuitableFixture(what: "the action of \(label)") }
            run()
        }
    }

    /// The frames that a hosted view reported.
    @MainActor
    final class Frames { var named: [String: CGRect] = [:] }

    /// A strip of `count` slots with slot 0 held and chosen and slot 1 next.
    static func strip(_ count: Int) -> TimeglassStrip {
        var slots: [TimeglassStripSlot] = []
        for slot in 0..<count {
            slots.append(TimeglassStripSlot(slot: slot, isHeld: slot == 0, isNext: slot == 1, isChosen: slot == 0))
        }
        return TimeglassStrip(title: "Pendulum 3, locked", slots: slots, hasEarlier: true, hasLater: true)
    }

    /// The size the view takes in the panel's width.
    static func size(of view: some View, at typeSize: DynamicTypeSize) -> CGSize {
        let host: UIHostingController = UIHostingController(rootView: view.dynamicTypeSize(typeSize))
        return host.sizeThatFits(in: CGSize(width: stripWidth, height: 4_000))
    }

    /// The frames of the slot strip, "Earlier" and "Later" of `strip` in the panel's width: its own pieces in the rows
    /// the contract names, which must take exactly the size of the real view.
    static func frames(of strip: TimeglassStrip, at typeSize: DynamicTypeSize) throws -> [String: CGRect] {
        let real: PendulumTimeglassSlotStrip = PendulumTimeglassSlotStrip(strip: strip, identifier: "t",
                                                                          increaseContrast: false) { _ in }
        let pieces: Pieces = Pieces(of: real)
        let slots: PuzzleSlotStrip = try pieces.strip()
        let earlier: PuzzlePanelButton = try pieces.button("Earlier")
        let later: PuzzlePanelButton = try pieces.button("Later")
        XCTAssertEqual(slots.slots.count, strip.slots.count, "one button per slot")
        XCTAssertEqual(pieces.texts, [Text(strip.title)], "the pendulum's name")
        let seen: Frames = Frames()
        func measured(_ name: String, _ view: some View) -> some View {
            view.onGeometryChange(for: CGRect.self) { (proxy: GeometryProxy) -> CGRect in
                proxy.frame(in: .global)
            } action: { (frame: CGRect) in
                seen.named[name] = frame
            }
        }
        let copy: some View = VStack(alignment: .leading, spacing: 6) {
            measured("slots", slots)
            PuzzlePanelRow {
                Text(strip.title).fixedSize(horizontal: false, vertical: true)
                measured("Earlier", earlier)
                measured("Later", later)
            }
        }
        let own: CGSize = size(of: copy, at: typeSize)
        let whole: CGSize = size(of: real, at: typeSize)
        XCTAssertEqual(own.width, whole.width, accuracy: 0.01, "the measured rows are the strip's")
        XCTAssertEqual(own.height, whole.height, accuracy: 0.01, "the measured rows are the strip's")
        XCTAssertLessThanOrEqual(whole.width, stripWidth, "the strip fits the panel")

        let host: UIHostingController = UIHostingController(rootView: copy.dynamicTypeSize(typeSize))
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: stripWidth, height: 2_000))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        host.view.layoutIfNeeded()
        // The reports arrive after the layout, on a later turn of the run loop: a bounded number of turns.
        for _ in 0..<100 where seen.named.count < 3 { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
        guard seen.named.count == 3 else { throw UnsuitableFixture(what: "frames of \(seen.named.keys.sorted())") }
        return seen.named
    }

    func testStripAndTickButtonSizes() throws {
        let target: CGFloat = CGFloat(Self.touchTarget)
        for count in 2...8 {
            let frames: [String: CGRect] = try Self.frames(of: Self.strip(count), at: .large)
            let slots: CGRect = try XCTUnwrap(frames["slots"])
            let earlier: CGRect = try XCTUnwrap(frames["Earlier"])
            let later: CGRect = try XCTUnwrap(frames["Later"])
            print("PROBE input-strip slots=\(count) strip=\(slots.size) earlier=\(earlier.size) later=\(later.size)")
            // One row of equal cells without gaps (`PuzzleSlotStripTests` measures each of them).
            XCTAssertEqual(PuzzleSlotGrid.columns(count: count, width: Self.stripWidth, cell: target), count)
            XCTAssertGreaterThanOrEqual(slots.width / CGFloat(count), target - 0.01, "\(count) slots: a cell's width")
            XCTAssertGreaterThanOrEqual(slots.height, target - 0.01, "\(count) slots: a cell's height")
            for (name, frame) in [("Earlier", earlier), ("Later", later)] {
                XCTAssertGreaterThanOrEqual(frame.width, target, "\(count) slots: \(name)")
                XCTAssertGreaterThanOrEqual(frame.height, target, "\(count) slots: \(name)")
                XCTAssertGreaterThanOrEqual(frame.minY, slots.maxY, "\(count) slots: \(name) is below the slots")
            }
            XCTAssertGreaterThanOrEqual(later.minX, earlier.maxX, "\(count) slots: Later stands beside Earlier")
        }

        // One column at an accessibility size.
        let count: Int = 8
        let frames: [String: CGRect] = try Self.frames(of: Self.strip(count), at: .accessibility2)
        let slots: CGRect = try XCTUnwrap(frames["slots"])
        let earlier: CGRect = try XCTUnwrap(frames["Earlier"])
        let later: CGRect = try XCTUnwrap(frames["Later"])
        XCTAssertGreaterThanOrEqual(slots.height, CGFloat(count) * target, "the slots stand in one column")
        XCTAssertGreaterThanOrEqual(earlier.minY, slots.maxY, "Earlier below the slots")
        XCTAssertGreaterThanOrEqual(later.minY, earlier.maxY, "Later below Earlier")
        XCTAssertEqual(earlier.minX, slots.minX, accuracy: 0.01, "one leading edge")
        XCTAssertEqual(later.minX, slots.minX, accuracy: 0.01, "one leading edge")
        for frame in [earlier, later] {
            XCTAssertGreaterThanOrEqual(frame.width, target)
            XCTAssertGreaterThanOrEqual(frame.height, target)
        }
    }

    /// The bytes of the strip drawn on white at scale 2.
    static func picture(_ strip: TimeglassStrip, increaseContrast: Bool) throws -> Data {
        let view: some View = PendulumTimeglassSlotStrip(strip: strip, identifier: "t",
                                                         increaseContrast: increaseContrast) { _ in }
            .frame(width: stripWidth).background(Color.white).environment(\.colorScheme, .light)
        let renderer: ImageRenderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image: CGImage = try XCTUnwrap(renderer.cgImage, "the strip is drawn")
        return try XCTUnwrap(image.dataProvider?.data as Data?, "its bytes")
    }

    func testStripPressSendsOneToggle() throws {
        let fixture: Fixture = try Self.inputFixture()
        let loop: Int = fixture.level.loop
        XCTAssertNil(Map.strip(level: fixture.level, play: fixture.play, selection: nil, wantedTick: 0),
                     "no strip without a selection")
        for slot in 0..<loop {
            let rig: Rig = Rig(fixture)
            rig.perform(.nextPendulum)
            let content: TimeglassStrip = try XCTUnwrap(
                Map.strip(level: fixture.level, play: fixture.play, selection: rig.selection,
                          wantedTick: rig.wantedTick ?? 0), "the strip of pendulum 0")
            let strip: PendulumTimeglassSlotStrip = PendulumTimeglassSlotStrip(
                strip: content, identifier: "t", increaseContrast: false) { (command: TimeglassKeyCommand) in
                    rig.perform(command)
                }
            let pieces: Pieces = Pieces(of: strip)
            XCTAssertTrue(rig.actions.isEmpty, "slot \(slot): nothing before the press")
            try pieces.press(slot: slot)
            XCTAssertEqual(rig.actions, [.toggle(pendulum: "p0", slot: slot, tick: 0)], "slot \(slot): one toggle")
            XCTAssertEqual(rig.selection?.pendulum, 0, "slot \(slot): the pendulum stays selected")
            let before: Int = rig.actions.count
            try pieces.press("Earlier")
            XCTAssertEqual(rig.wantedTick, Self.lastTick - 1, "Earlier is one tick back")
            try pieces.press("Later")
            XCTAssertEqual(rig.wantedTick, Self.lastTick, "Later is one tick on")
            XCTAssertEqual(rig.actions.count, before, "the tick buttons send no action")
            rig.checkParity("press of slot \(slot)")

            // What the buttons show: the slots that hold pendulum 0 at the start.
            let shown: PuzzleSlotStrip = try pieces.strip()
            for button in shown.slots {
                let held: Bool = fixture.play.schedule.holds[button.id].contains(0)
                XCTAssertEqual(button.isOn, held, "button \(button.id)")
                XCTAssertEqual(button.label, "Slot \(button.id)")
                XCTAssertTrue(button.value.hasPrefix(held ? "held" : "free"), "button \(button.id): \(button.value)")
            }
        }

        // Increase Contrast outlines held slots, and only those.
        let one: TimeglassStrip = Self.strip(loop)
        for contrast in [false, true] {
            let strip: PendulumTimeglassSlotStrip = PendulumTimeglassSlotStrip(
                strip: one, identifier: "t", increaseContrast: contrast) { _ in }
            XCTAssertEqual(try Pieces(of: strip).strip().isOutlined, contrast, "the outline follows Increase Contrast")
        }
        var free: [TimeglassStripSlot] = []
        for slot in one.slots {
            free.append(TimeglassStripSlot(slot: slot.slot, isHeld: false, isNext: slot.isNext,
                                           isChosen: slot.isChosen))
        }
        let none: TimeglassStrip = TimeglassStrip(title: one.title, slots: free, hasEarlier: true, hasLater: true)
        let calm: Data = try Self.picture(one, increaseContrast: false)
        XCTAssertEqual(try Self.picture(one, increaseContrast: false), calm, "the drawing repeats")
        XCTAssertNotEqual(try Self.picture(one, increaseContrast: true), calm, "a held slot is outlined")
        XCTAssertEqual(try Self.picture(none, increaseContrast: true), try Self.picture(none, increaseContrast: false),
                       "free slots stay as they are")
    }

    // MARK: - Stills

    /// The picture state the pure controller wants with `selection` while a finger holds a scrub two ticks back.
    static func heldScrub(_ fixture: Fixture, _ selection: TimeglassSelection) throws
        -> TickState<TimeglassPictureContent> {
        let id: String = fixture.level.id
        var pure: PendulumTimeglassInteraction = makePure(fixture)
        for _ in 0...selection.pendulum { _ = pure.command(.nextPendulum, state: fixture.state, tick: 0) }
        _ = pure.command(.moveSlot(selection.slot), state: fixture.state, tick: 0)
        let start: Vec2 = try fieldPoint(fixture, camera: pure.camera).point
        for event in scrub(from: start, ticks: -scrubSteps, t0: 1, release: false) {
            _ = pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: fixture.state, tick: 0)
        }
        XCTAssertEqual(pure.pending?.steps, -scrubSteps, "\(id): the scrub is held")
        XCTAssertEqual(pure.wantedTick, fixture.focus - scrubSteps, "\(id): its tick")
        XCTAssertEqual(pure.selection, selection, "\(id): the selection stays")
        return state(fixture, pure.selection, tick: pure.wantedTick)
    }

    func testSelectionSlotAndScrubStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.stillSize
        for item in Self.stillCases {
            let id: String = item.id
            let fixture: Fixture = try Self.fixture(id)
            let first: TimeglassSelection = TimeglassSelection(pendulum: item.pendulum, slot: 0)
            let second: TimeglassSelection = TimeglassSelection(pendulum: item.pendulum, slot: item.slot)
            let held: TickState<TimeglassPictureContent> = try Self.heldScrub(fixture, first)
            let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try Lit.finalScene(
                fixture.shot, look: try Lit.look())
            let host: RenderHost = try RenderHost(scene: made.scene)
            let plain: StillImage = try Lit.frame(host, size: size)
            made.drawing.show(.cut(Self.state(fixture, first)))
            let selection: StillImage = try Lit.frame(host, size: size)
            made.drawing.show(.cut(Self.state(fixture, second)))
            let slot: StillImage = try Lit.frame(host, size: size)
            made.drawing.show(.cut(held))
            let scrub: StillImage = try Lit.frame(host, size: size)
            XCTAssertEqual(made.drawing.drawnPresent, TimeglassPresent(tick: held.tick), "\(id): the scrubbed tick")
            Lit.expectLit(made.drawing, id)
            XCTAssertNil(made.scene.lastError, "\(id): \(String(describing: made.scene.lastError))")
            Lit.finish(host, "\(id) input stills")

            XCTAssertFalse(slot == selection, "\(id): the chosen slot shows")
            XCTAssertFalse(scrub == selection, "\(id): the scrubbed tick shows")
            for lit in [selection, slot] {
                let pixels: [Int] = Self.changedPixels(lit, plain)
                XCTAssertFalse(pixels.isEmpty, "\(id): the highlight shows")
                let high: Double = PixelStatistics.encodedLuminance(lit.rgba, pixels: pixels)
                let low: Double = PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
                print("PROBE input-highlight \(id) rise=\(String(format: "%.4f", high - low)) pixels=\(pixels.count)")
                XCTAssertGreaterThan(high, low, "\(id): the highlight is brighter")
            }
            let stills: [(kind: String, image: StillImage)] = [
                ("selection", selection), ("slot", slot), ("scrub", scrub),
            ]
            for still in stills {
                let name: String = "\(id)-\(still.kind)"
                XCTAssertTrue(still.image.width == size && still.image.height == size, "\(name): the size")
                let hex: String = try StillProbe.publish(still.image, probe: "input-still", id: name, folder: folder)
                XCTAssertEqual(hex.count, 64, "\(name): a SHA-256 digest")
            }
        }
    }
}
#endif
