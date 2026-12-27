// PhaseGardenInputTests — feature R03-G21-06 T-R03G2106-013, -029, -035 (agent H) (US1 … US5; FR-R03G2106-001, 002,
// 004, 006 … 010, 012; SC-R03G2106-003 … 006, 008; contracts/interaction.md §PhaseGardenExperience, §Content of the
// rows). The iOS side of the input, 17 tests, written from the contract:
//   - rowAndTickButtonSizes, rowPressesSendOneCommand: `PhaseGardenLoopStrip`. The levels of the size test are built by
//     hand, because the curriculum has no loop of 2 or 6 and no fourth flower. SwiftUI shows a test host no view tree,
//     so the shared strips and buttons are read out of the body by reflection (`Pieces`) and each button is measured in
//     the same rows (`MeasuredRows`), which must have exactly the size of the real view.
//   - touchesReachTheController, keysReachTheController, elementsAndTheirActions, objectOutsideTheViewHasNoElement,
//     cameraDragOffersResetView: `PhaseGardenInputView` on pg-041 (3 flowers, loop 1 0 3 3 2, slots 1 and 2 locked,
//     horizon 7, first tick 5) in a 390 × 844 point view gives exactly the outputs of a pure `PhaseGardenInteraction`
//     fed the same events. Expected actions, selections and ticks are written by hand from the stored level. They draw
//     nothing. elementsOfEveryLevelAreLargeEnough does the frames of all 100 starts. No orbit takes a whole object out
//     of the phone view, so objectOutsideTheViewHasNoElement uses a 320 × 1,366 point column.
//   - pictureAndPickingShareTheCamera: 512 × 512 pixels, scale 1, lit drawing without a glow. The authored camera set
//     explicitly gives the bytes of nil; after an orbit the pixels of a lit head that nothing of another flower covers
//     are picked as that flower through the same camera.
//   - fallbackDrawsWithTheControllersCamera: 256 × 256 pixels against `PhaseGardenGeometryDrawing`; a variant program
//     part that cannot be built starts the flat scene; without a camera it has the digest of R03-G21-04.
//   - showFollowsThePacer, refusedCutKeepsPictureAndHighlight, cutToAnotherLevelChangesNothing,
//     reduceMotionMidStepShowsTheEnd, fallbackAnswersCutsOnly, uncodedDialDrawsNoHighlight: `show` and `setHighlight`
//     against a second drawing set by hand, or against the frames before.
//   - selectionAndScrubStills: pg-001, pg-041 and pg-081 at their starts, authored camera, tier 0, beat 0, 256 × 256
//     pixels, scale 1, the glowing presentation: `-slot` (slot 1, 3 and 4) and `-flower` (flower 1) at the first tick
//     with gain 0.2, `-scrub` (the last tick, nothing selected, while the finger is down). Written only when
//     `VC_WRITE_STILLS` names a folder; the digests are printed (`PROBE input-still …`), not asserted.
// The pointer scripts, the sampling, the accessibility probes, the output log and the still publishing are the shared
// kits, the lit fixture is `PhaseGardenLitFixture`. A missing GL context throws and fails the test. Every host is
// destroyed with no leaked GPU object. No clock (the frames of a hosted view are awaited in a bounded number of
// run-loop turns), no random source. Simulator frames are never device evidence.
#if os(iOS)
import Foundation
import PhaseGardenCore
import SwiftUI
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PhaseGardenExperience
@testable import PhaseGardenScene
@testable import VisualCoreUI

@Suite(.serialized) @MainActor struct PhaseGardenInputTests {
    /// The outputs an input view delivered, in order.
    typealias OutputLog = SceneOutputLog<BloomInteractionOutput>
    /// The shared lit fixture and the input map.
    typealias Lit = PhaseGardenLitFixture
    typealias Map = PhaseGardenInputMap

    /// The input view's size, points (a portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// A narrow iPad column, points: at the nearest distance an orbit pushes a whole flower out of it. In the phone
    /// view none leaves, in no level, at yaws 15 degrees apart and pitches -1.2 ... 1.2.
    static let column: Vec2 = Vec2(320, 1_366)
    /// The level of the input-view tests with its start loop, its first tick and its last tick.
    static let inputID: String = "pg-041"
    static let startLoop: [Int] = [1, 0, 3, 3, 2]
    static let firstTick: Int = 5
    static let lastTick: Int = 7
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
    /// The most triangle centroids tried per pickable, and the most pixels picked per flower by the camera test.
    static let centroidLimit: Int = 600
    static let pickLimit: Int = 64
    /// The moves of a synthetic drag.
    static let dragMoves: Int = 6
    /// The standard highlight gain, touch radius and points per tick.
    static let gain: Double = BloomInputSettings.standard.gain(increaseContrast: false)
    static let touchRadius: Double = BloomInputSettings.standard.twist.touchRadius
    static let stepTravel: Double = BloomInputSettings.standard.twist.stepTravel
    /// The width a panel leaves for the rows on windows of 390, 375 and 320 points, points (research D10).
    static let usableWidths: [CGFloat] = [366, 351, 296]
    /// The input stills with the slot each `-slot` still shows, and the flower of every `-flower` still (SC-008).
    static let stillCases: [(id: String, slot: Int)] = [("pg-001", 1), ("pg-041", 3), ("pg-081", 4)]
    static let stillFlower: Int = 1
    /// The flat still of pg-041's target of R03-G21-04, made on iOS 27: docs/apps/phase-garden/stills/ios27.
    static let flatDigest: String = "abec1eb99fce43918e64fadfddec0038c71d00fc340771460d621449a4b45f28"
    /// The four names of the history actions on an element, in order.
    static let historyNames: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The seventeen key titles.
    static let keyTitles: [String] = [
        "Next slot", "Previous slot", "Next flower", "Previous flower", "Previous wind", "Next wind",
        "Set chosen wind", "Later", "Earlier", "Last tick", "First tick", "Clear selection", "Undo", "Redo",
        "Restart level", "Check", "Reset view",
    ]

    /// One level at its start play and first tick, compiled at tier 0, with its pickables.
    struct Fixture {
        let entry: PhaseGardenCurriculumEntry
        let play: PhaseGardenPlay
        let focus: Int
        let snapshot: BloomSceneSnapshot
        let state: BloomInputState
        let pickables: [Pickable]

        /// `entry` with the picture `snapshot` of its first tick.
        init(entry: PhaseGardenCurriculumEntry, snapshot: BloomSceneSnapshot) {
            self.entry = entry
            play = PhaseGardenPlay(level: entry.level)
            focus = snapshot.tick
            self.snapshot = snapshot
            state = BloomInputState(play: play, present: BloomPresent(tick: snapshot.tick))
            pickables = PhaseGardenPicking.pickables(snapshot, level: entry.level, state: state)
        }

        /// `entry` at its start.
        init(entry: PhaseGardenCurriculumEntry) throws {
            let gusts: GustLoop = entry.level.startGusts
            let tick: Int = PhaseGardenSceneCompiler.focusTick(entry.level, gusts: gusts)
            self.init(entry: entry, snapshot: try PhaseGardenSceneCompiler.compile(entry.level, gusts: gusts,
                                                                                    tick: tick, tier: 0))
        }

        var level: PhaseGardenLevel { entry.level }
        var present: BloomPresent { state.present }
        /// The start as a shot of the lit fixture.
        var shot: PhaseGardenLitShot {
            PhaseGardenLitShot(entry: entry, gusts: play.gusts, tick: focus, step: nil)
        }
        /// The element id of each flower, then of the loop and of the time.
        var elementIDs: [Int] {
            Array(0..<level.flowerCount) + [PhaseGardenInputMap.loopElementID, PhaseGardenInputMap.timeElementID]
        }
        /// The readings of the start loop, from the texts of the contract.
        func slot(_ slot: Int, tick: Int? = nil) -> String {
            PhaseGardenInputMap.slotValue(slot, level: level, gusts: play.gusts, wantedTick: tick ?? focus)
        }
        func flower(_ flower: Int, tick: Int? = nil) -> String {
            PhaseGardenInputMap.flowerValue(flower, level: level, gusts: play.gusts, wantedTick: tick ?? focus)
        }
        func time(_ tick: Int) -> String { PhaseGardenInputMap.timeValue(tick, level: level, gusts: play.gusts) }
    }

    /// An input view over a fixture and a pure controller that is fed the same events.
    @MainActor
    final class Rig {
        let fixture: Fixture
        let viewport: Vec2
        let view: PhaseGardenInputView
        let log: OutputLog
        var pure: PhaseGardenInteraction
        var outputs: [BloomInteractionOutput] = []

        init(_ fixture: Fixture, viewport: Vec2 = PhaseGardenInputTests.viewport) {
            self.fixture = fixture
            self.viewport = viewport
            view = PhaseGardenInputView()
            log = view.mountForTesting(viewport: viewport)
            view.update(level: fixture.level, snapshot: fixture.snapshot, upper: nil, present: fixture.present,
                        play: fixture.play)
            pure = PhaseGardenInputTests.makePure(fixture, view: viewport)
        }

        func send(_ events: [PointerEvent]) {
            for event in events {
                view.send(event)
                follow(event)
            }
        }

        /// Feeds `event` to the pure controller alone.
        func follow(_ event: PointerEvent) {
            outputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: fixture.state,
                                       tick: 0))
        }

        func time(now: Double) {
            view.time(now: now)
            if let timed: BloomInteractionOutput = pure.deliveredTime(now: now) { outputs.append(timed) }
        }

        func perform(_ command: BloomKeyCommand) {
            view.perform(command)
            outputs.append(pure.command(command, state: fixture.state, tick: 0))
        }

        func cancel() {
            view.cancelGesture()
            outputs.append(pure.cancel())
        }

        /// What the view's controller holds.
        var selection: BloomSelection? { view.interaction?.selection }
        var wantedTick: Int? { view.interaction?.wantedTick }
        var pending: TickScrub? { view.interaction?.pending }
        var actions: [PhaseGardenAction] { PhaseGardenInputTests.actions(log.outputs) }
        var feedback: [BloomFeedback] { PhaseGardenInputTests.feedback(log.outputs) }
        /// The feedback of the last output alone.
        var lastFeedback: [BloomFeedback] { log.outputs.last?.feedback ?? [] }

        /// The view and the pure controller agree on every output, the selection, the tick, the scrub and the camera.
        func checkParity(_ label: String) {
            PhaseGardenInputTests.checkParity(label, view: view, log: log, pure: pure, outputs: outputs)
        }
    }

    /// A part these tests need is not drawn or not found.
    struct UnsuitableFixture: Error { let what: String }

    // MARK: - Helpers

    /// `id` at its start play and first tick.
    static func fixture(_ id: String) throws -> Fixture { try Fixture(entry: try PhaseGardenLitShot.entry(id)) }

    /// The level of the input-view tests, with the facts these tests state by hand.
    static func inputFixture() throws -> Fixture {
        let fixture: Fixture = try fixture(inputID)
        let level: PhaseGardenLevel = fixture.level
        guard level.flowerCount == 3, level.gusts == startLoop, level.loop == 5, level.horizon == lastTick,
              fixture.focus == firstTick, level.locked == [1, 2] else {
            throw UnsuitableFixture(what: "\(inputID) is not the stored level")
        }
        return fixture
    }

    /// A fresh pure controller over `fixture`, framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture,
                         view: Vec2 = PhaseGardenInputTests.viewport) -> PhaseGardenInteraction {
        PhaseGardenInteraction(level: fixture.level, snapshot: fixture.snapshot, play: fixture.play,
                               settings: .standard, aspect: view.x / view.y)
    }

    /// Slot `slot` with the candidate `wind`, and flower `flower`, as expected selections.
    static func at(_ slot: Int, _ wind: Int) -> BloomSelection? { .slot(slot, candidate: wind) }
    static func flower(_ flower: Int) -> BloomSelection? { .flower(flower) }

    /// The edit "slot `slot` gets wind `wind`" at tick 0, by the ids of the rules.
    static func edit(_ slot: Int, _ wind: Int) -> PhaseGardenAction {
        .setGust(slot: "s\(slot)", flower: wind == 0 ? "calm" : "f\(wind - 1)", tick: 0)
    }

    /// The actions and the feedback of `outputs`, in order.
    static func actions(_ outputs: [BloomInteractionOutput]) -> [PhaseGardenAction] {
        var out: [PhaseGardenAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }
    static func feedback(_ outputs: [BloomInteractionOutput]) -> [BloomFeedback] {
        var out: [BloomFeedback] = []
        for output in outputs { out.append(contentsOf: output.feedback) }
        return out
    }

    /// Whether `said` announces a text that holds `words`; no words are never announced.
    static func announces(_ said: [BloomFeedback], _ words: String) -> Bool {
        guard !words.isEmpty else { return false }
        for item in said {
            if case .announce(let text) = item, text.contains(words) { return true }
        }
        return false
    }

    /// See `Rig.checkParity(_:)`.
    static func checkParity(_ label: String, view: PhaseGardenInputView, log: OutputLog, pure: PhaseGardenInteraction,
                            outputs: [BloomInteractionOutput]) {
        #expect(!outputs.isEmpty, "\(label): something was sent")
        #expect(actions(log.outputs) == actions(outputs), "\(label): actions")
        let isEqual: Bool = log.outputs == outputs
        #expect(isEqual, "\(label): outputs equal the pure controller's")
        #expect(view.interaction?.selection == pure.selection, "\(label): selection")
        #expect(view.interaction?.wantedTick == pure.wantedTick, "\(label): wanted tick")
        #expect(view.interaction?.pending == pure.pending, "\(label): scrub")
        let isSameView: Bool = view.interaction?.camera == pure.camera
        #expect(isSameView, "\(label): camera")
    }

    /// The pick of `point` in `view` through `camera`.
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera,
                     view: Vec2 = PhaseGardenInputTests.viewport) -> BloomPick {
        PhaseGardenPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                level: fixture.level, state: fixture.state, touchRadius: touchRadius)
    }

    /// The pickable ids of `control`, by the contract's table: sector, badge and mark of a slot.
    static func ids(of control: BloomControl) -> [Int] {
        switch control {
        case .slot(let slot):
            let base: Int = PhaseGardenPicking.dialBase
            return [base + slot, base + 8 + slot, base + 16 + slot]
        case .flower(let flower): return [PhaseGardenPicking.flowerBase + flower]
        case .bead(let flower, let tick): return [PhaseGardenPicking.beadBase + 128 * flower + tick]
        case .time: return [PhaseGardenPicking.fieldID]
        }
    }

    /// A view point that is picked as `control`: the first projected triangle centroid of its pickables that is, or
    /// nil.
    static func point(of control: BloomControl, _ fixture: Fixture, camera: OrbitCamera) -> Vec2? {
        let wanted: [Int] = ids(of: control)
        var worlds: [Vec3] = []
        for pickable in fixture.pickables where wanted.contains(pickable.id) {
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
    static func firstPoint(_ what: String, _ controls: [BloomControl], _ fixture: Fixture,
                           camera: OrbitCamera) throws -> (control: BloomControl, point: Vec2) {
        for control in controls {
            if let point: Vec2 = point(of: control, fixture, camera: camera) { return (control, point) }
        }
        throw UnsuitableFixture(what: "\(fixture.level.id): no view point picks a \(what)")
    }

    /// A view point on the bare trail field, whose nearest tick is not the shown one, and that tick: 36 points round
    /// the field's top at the radius of every other tick are tried in order.
    static func fieldPoint(_ fixture: Fixture, camera: OrbitCamera) throws -> (point: Vec2, tick: Int) {
        func tick(_ point: Vec2) -> Int? {
            guard case .control(.time, let world) = pick(fixture, point, camera: camera) else { return nil }
            return min(max(BloomPartCodes.beadTick(x: world.x, z: world.z), 0), fixture.level.horizon)
        }
        var top: Double?
        for pickable in fixture.pickables where pickable.id == PhaseGardenPicking.fieldID {
            guard case .mesh(let mesh) = pickable.shape else { continue }
            top = mesh.positions.map(\.y).max()
        }
        let height: Double = try #require(top, "\(fixture.level.id): the field is a mesh")
        var worlds: [Vec3] = []
        for t in 0...fixture.level.horizon where t != fixture.focus {
            let radius: Double = PhaseGardenSceneCompiler.tickRadius(t)
            for turn in 0..<36 {
                let angle: Double = (Double(turn) + 0.5) * Double.pi / 18
                worlds.append(Vec3(radius * sin(angle), height, -radius * cos(angle)))
            }
        }
        let found: Vec2? = PickableSampling.point(
            among: worlds, viewport: viewport, margin: margin,
            project: { (world: Vec3) -> Vec2? in SceneTestGeometry.screen(world, camera, viewport) },
            accepts: { (point: Vec2) -> Bool in
                guard let met: Int = tick(point) else { return false }
                return met != fixture.focus
            })
        let point: Vec2 = try #require(found, "\(fixture.level.id): a view point picks the field")
        return (point, try #require(tick(point), "the tick of the field point"))
    }

    /// A point of a 12 × 12 grid over `view` that picks nothing through `camera`.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = PhaseGardenInputTests.viewport) throws -> Vec2 {
        let found: Vec2? = PickableSampling.gridPoint(
            viewport: view, margin: margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                pick(fixture, point, camera: camera, view: view) == .none
            })
        return try #require(found, "\(fixture.level.id): a view point picks nothing")
    }

    /// The events of a drag from `start` over `ticks` tick steps along screen x (+x is later).
    static func scrub(from start: Vec2, ticks: Int, t0: Double, release: Bool) -> [PointerEvent] {
        let end: Vec2 = Vec2(start.x + Double(ticks) * stepTravel, start.y)
        return ScenePointerScript.drag(from: start, to: end, moves: dragMoves, t0: t0, release: release)
    }

    /// A two-finger pinch: finger 1 rests at `anchor`, finger 2 goes from `from` to `to` points below it in eight
    /// moves; both lift.
    static func pinch(at anchor: Vec2, from: Double, to: Double, t0: Double) -> [PointerEvent] {
        let moves: Int = 8
        var events: [PointerEvent] = []
        events.append(PointerEvent(id: 1, phase: .began, location: anchor, timestamp: t0))
        events.append(PointerEvent(id: 2, phase: .began, location: Vec2(anchor.x, anchor.y + from),
                                   timestamp: t0 + 0.01))
        for i in 1...moves {
            let share: Double = Double(i) / Double(moves)
            let distance: Double = from + (to - from) * share
            let time: Double = t0 + 0.02 + Double(i) / 60.0
            events.append(PointerEvent(id: 2, phase: .moved, location: Vec2(anchor.x, anchor.y + distance),
                                       timestamp: time))
        }
        events.append(PointerEvent(id: 2, phase: .ended, location: Vec2(anchor.x, anchor.y + to), timestamp: t0 + 0.3))
        events.append(PointerEvent(id: 1, phase: .ended, location: anchor, timestamp: t0 + 0.32))
        return events
    }

    /// The points of a frame pickable: the eight corners of a box, or the vertices that a triangle uses; none for
    /// another shape.
    static func corners(of shape: PickShape) -> [Vec3] {
        switch shape {
        case .box(let low, let high):
            var points: [Vec3] = []
            for x in [low.x, high.x] {
                for y in [low.y, high.y] {
                    for z in [low.z, high.z] { points.append(Vec3(x, y, z)) }
                }
            }
            return points
        case .mesh(let mesh):
            return mesh.indices.map { (index: UInt32) -> Vec3 in mesh.positions[Int(index)] }
        default:
            return []
        }
    }

    /// The controller's camera after each event of a drag of 90 points along screen x on empty space of a square view
    /// of `edge` points.
    static func orbitedCameras(_ fixture: Fixture, edge: Int) throws -> [OrbitCamera] {
        let view: Vec2 = Vec2(Double(edge), Double(edge))
        var pure: PhaseGardenInteraction = makePure(fixture, view: view)
        let first: OrbitCamera = pure.camera
        let start: Vec2 = try emptyPoint(fixture, camera: first, view: view)
        let dx: Double = start.x < view.x / 2 ? 90 : -90
        var cameras: [OrbitCamera] = []
        for event in ScenePointerScript.drag(from: start, to: Vec2(start.x + dx, start.y), moves: dragMoves, t0: 1) {
            let output: BloomInteractionOutput = pure.handle(event, viewport: view, snapshot: fixture.snapshot,
                                                             state: fixture.state, tick: 0)
            #expect(output.actions.isEmpty, "\(fixture.level.id): a camera drag sends no action")
            cameras.append(pure.camera)
        }
        let isMoved: Bool = pure.camera != first
        try #require(isMoved, "\(fixture.level.id): the drag moves the camera")
        return cameras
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

    /// The picture state of `fixture` with `part` at `tick` (nil: the first tick), with the calm gain.
    static func state(_ fixture: Fixture, _ part: BloomHighlightPart?, tick: Int? = nil,
                      gusts: GustLoop? = nil) -> TickState<BloomPictureContent> {
        let content: BloomPictureContent = BloomPictureContent(
            levelID: fixture.level.id, gusts: gusts ?? fixture.play.gusts, part: part, gain: gain)
        return TickState(content: content, tick: tick ?? fixture.focus)
    }

    /// The start loop of `fixture` after one accepted edit of `slot` to `wind`.
    static func edited(_ fixture: Fixture, slot: Int, wind: Int) throws -> GustLoop {
        var play: PhaseGardenPlay = fixture.play
        if case .failure(let rejection) = play.apply(edit(slot, wind)) { throw rejection }
        guard play.gusts != fixture.play.gusts else { throw UnsuitableFixture(what: "the edit is a no-op") }
        return play.gusts
    }

    // MARK: - T-R03G2106-013 rows

    /// The strips and buttons inside the rows' body, read by reflection.
    @MainActor
    struct Pieces {
        var strips: [PuzzleSlotStrip] = []
        var times: [PuzzleTimeStrip] = []
        var buttons: [PuzzlePanelButton] = []

        /// The pieces of `view`'s body.
        init(of view: PhaseGardenLoopStrip) { collect(view.body, depth: 0) }

        /// Walks stored values; a piece is not entered. The depth bound is far above the rows' nesting.
        private mutating func collect(_ value: Any, depth: Int) {
            if let time = value as? PuzzleTimeStrip {
                times.append(time)
                collect(time.body, depth: depth + 1)
                return
            }
            if let strip = value as? PuzzleSlotStrip { strips.append(strip); return }
            if let button = value as? PuzzlePanelButton { buttons.append(button); return }
            guard depth < 40 else { return }
            for child in Mirror(reflecting: value).children { collect(child.value, depth: depth + 1) }
        }

        /// The one button labelled `label`.
        func button(_ label: String) throws -> PuzzlePanelButton {
            let named: [PuzzlePanelButton] = buttons.filter { (one: PuzzlePanelButton) -> Bool in one.label == label }
            guard named.count == 1 else { throw UnsuitableFixture(what: "\(named.count) buttons \(label)") }
            return named[0]
        }

        /// Presses the button of `id` in row `row` once (0 the slots, 1 the winds).
        func press(row: Int, id: Int) throws {
            guard strips.indices.contains(row),
                  let shown = strips[row].slots.first(where: { (one: PuzzleSlot) -> Bool in one.id == id }) else {
                throw UnsuitableFixture(what: "no button \(id) in row \(row)")
            }
            strips[row].button(shown, edge: 44, stacks: false).press()
        }

        /// Presses the button labelled `label` once: runs the action it was made with.
        func press(_ label: String) throws {
            let action: Any? = Mirror(reflecting: try button(label)).descendant("action")
            guard let run = action as? () -> Void else { throw UnsuitableFixture(what: "the action of \(label)") }
            run()
        }

        /// Whether the time strip was told that an earlier and a later tick exist.
        func ends() throws -> (earlier: Bool, later: Bool) {
            guard times.count == 1 else { throw UnsuitableFixture(what: "\(times.count) time strips") }
            let mirror: Mirror = Mirror(reflecting: times[0])
            guard let earlier = mirror.descendant("hasEarlier") as? Bool,
                  let later = mirror.descendant("hasLater") as? Bool else {
                throw UnsuitableFixture(what: "the ends of the time strip")
            }
            return (earlier, later)
        }
    }

    /// The frames that a hosted view reported.
    @MainActor
    final class Frames { var named: [String: CGRect] = [:] }

    /// The rows of the real view made of its own pieces, every button measured. The cell and the arrangement are the
    /// shared strip's, the spacings those of the rows.
    struct MeasuredRows: View {
        @Environment(\.dynamicTypeSize) private var typeSize
        @ScaledMetric(relativeTo: .body) private var cell: CGFloat = PuzzleSlotGrid.smallestCell
        let strips: [PuzzleSlotStrip]
        let earlier: PuzzlePanelButton
        let later: PuzzlePanelButton
        let seen: Frames

        var body: some View {
            VStack(alignment: .leading, spacing: PhaseGardenLoopStrip.spacing) {
                row(0)
                VStack(alignment: .leading, spacing: 6) {
                    if strips.count > 1 { row(1) }
                    PuzzlePanelRow {
                        measured("Earlier", earlier)
                        measured("Later", later)
                    }
                }
            }
        }

        private func row(_ index: Int) -> some View {
            let strip: PuzzleSlotStrip = strips[index]
            let stacks: Bool = PuzzlePanelRow<EmptyView>.stacks(at: typeSize)
            let grid: PuzzleSlotGrid = PuzzleSlotGrid(cell: cell)
            let layout: AnyLayout = PuzzleSlotStrip.arrangement(stacks: stacks, grid: grid)
            return layout {
                ForEach(strip.slots) { (slot: PuzzleSlot) in
                    measured("\(index)-\(slot.id)", strip.button(slot, edge: grid.cell, stacks: stacks))
                }
            }
        }

        private func measured(_ name: String, _ view: some View) -> some View {
            view.onGeometryChange(for: CGRect.self) { (proxy: GeometryProxy) -> CGRect in
                proxy.frame(in: .global)
            } action: { (frame: CGRect) in
                seen.named[name] = frame
            }
        }
    }

    /// The rows of a level of `loop` slots and `flowers` flowers, built by hand: no flower can bloom within its four
    /// ticks. Slot 1 is locked, acts next, blows and is chosen, so its button shows everything a button can show.
    static func content(loop: Int, flowers: Int) throws -> BloomLoopStrip {
        let zeros: [Int] = [Int](repeating: 0, count: flowers)
        var gusts: [Int] = []
        for slot in 0..<loop { gusts.append(slot == 0 ? 0 : (slot - 1) % flowers + 1) }
        let level: PhaseGardenLevel = try PhaseGardenLevel(
            id: "input-rows", periods: Array([9, 10, 11, 12].prefix(flowers)), phases: zeros, stamina: zeros,
            linkFrom: [], linkTo: [], linkNudge: [], loop: loop, gusts: gusts, locked: [1], hold: 0, horizon: 4,
            budget: 1)
        let strip: BloomLoopStrip = Map.strip(level: level, play: PhaseGardenPlay(level: level),
                                              selection: .slot(1, candidate: flowers), wantedTick: 1)
        let label: String = "loop \(loop), \(flowers) flowers"
        try #require(strip.slots.map(\.id) == Array(0..<loop), "\(label): one button per slot")
        try #require(strip.winds?.map(\.id) == Array(0...flowers), "\(label): calm and one button per flower")
        let shown: BloomStripButton = strip.slots[1]
        try #require(shown.isOn && shown.isMarked && shown.isFocused && shown.symbols.count == 2,
                     "\(label): slot 1 shows everything")
        return strip
    }

    /// The size `view` takes in `width` points.
    static func size(of view: some View, width: CGFloat, at typeSize: DynamicTypeSize) -> CGSize {
        let host: UIHostingController = UIHostingController(rootView: view.dynamicTypeSize(typeSize))
        return host.sizeThatFits(in: CGSize(width: width, height: 4_000))
    }

    /// The frame of every button of `content` in `width` points, and the height of all rows: the view's own pieces in
    /// `MeasuredRows`, which must take exactly the size of the real view.
    static func frames(of content: BloomLoopStrip, width: CGFloat,
                       at typeSize: DynamicTypeSize) throws -> (named: [String: CGRect], height: CGFloat) {
        let real: PhaseGardenLoopStrip = PhaseGardenLoopStrip(strip: content, identifier: "t",
                                                              increaseContrast: false) { _ in }
        let pieces: Pieces = Pieces(of: real)
        try #require(pieces.strips.count == 2 && pieces.buttons.count == 2, "two rows and two tick buttons")
        let seen: Frames = Frames()
        let copy: MeasuredRows = MeasuredRows(strips: pieces.strips, earlier: try pieces.button("Earlier"),
                                              later: try pieces.button("Later"), seen: seen)
        let own: CGSize = size(of: copy, width: width, at: typeSize)
        let whole: CGSize = size(of: real, width: width, at: typeSize)
        #expect(abs(own.width - whole.width) <= 0.01, "the measured rows are the view's: \(own) and \(whole)")
        #expect(abs(own.height - whole.height) <= 0.01, "the measured rows are the view's: \(own) and \(whole)")
        #expect(whole.width <= width + 0.01, "the rows fit \(width) points: \(whole.width)")

        let host: UIHostingController = UIHostingController(rootView: copy.dynamicTypeSize(typeSize))
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 2_000))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        host.view.layoutIfNeeded()
        // The reports arrive after the layout, on a later turn of the run loop: a bounded number of turns.
        let count: Int = content.slots.count + (content.winds?.count ?? 0) + 2
        for _ in 0..<100 where seen.named.count < count { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
        guard seen.named.count == count else { throw UnsuitableFixture(what: "frames of \(seen.named.keys.sorted())") }
        return (seen.named, whole.height)
    }

    /// Every button is at least 44 × 44 points, and no two overlap.
    static func checkButtons(_ named: [String: CGRect], _ label: String) {
        let target: CGFloat = CGFloat(touchTarget)
        let names: [String] = named.keys.sorted()
        for (index, name) in names.enumerated() {
            let frame: CGRect = named[name] ?? .zero
            #expect(frame.width >= target - 0.01 && frame.height >= target - 0.01, "\(label): \(name) \(frame)")
            for other in names[(index + 1)...] {
                let shared: CGRect = frame.intersection(named[other] ?? .zero)
                let isApart: Bool = shared.isNull || shared.width <= 0.01 || shared.height <= 0.01
                #expect(isApart, "\(label): \(name) and \(other) overlap")
            }
        }
    }

    /// Every slot, wind and tick button is large enough for a finger, for every loop, flower count and phone width.
    @Test func rowAndTickButtonSizes() throws {
        for width in Self.usableWidths {
            // The slot row alone, first of all.
            let slots: BloomLoopStrip = try Self.content(loop: 8, flowers: 4)
            let alone: PuzzleSlotStrip = PuzzleSlotStrip(slots: slots.slots.map(PhaseGardenLoopStrip.puzzleSlot),
                                                         identifier: "t") { _ in }
            print("PROBE input-slot-row width=\(width) slots=8 size=\(Self.size(of: alone, width: width, at: .large))")
            for flowers in 2...4 {
                var heights: [String] = []
                for loop in 2...8 {
                    let label: String = "\(width) points, loop \(loop), \(flowers) flowers"
                    let content: BloomLoopStrip = try Self.content(loop: loop, flowers: flowers)
                    let rows: (named: [String: CGRect], height: CGFloat) = try Self.frames(of: content, width: width,
                                                                                          at: .large)
                    heights.append(String(format: "%.1f", Double(rows.height)))
                    Self.checkButtons(rows.named, label)
                    // The winds stand in one line below the slots, the tick buttons in one line below the winds.
                    var tops: Set<CGFloat> = []
                    var lowest: CGFloat = 0
                    for slot in 0..<loop { lowest = max(lowest, try #require(rows.named["0-\(slot)"]).maxY) }
                    for wind in 0...flowers { tops.insert(try #require(rows.named["1-\(wind)"]).minY) }
                    let first: CGRect = try #require(rows.named["1-0"])
                    let earlier: CGRect = try #require(rows.named["Earlier"])
                    let later: CGRect = try #require(rows.named["Later"])
                    #expect(tops.count == 1 && first.minY >= lowest, "\(label): the winds in one line below the slots")
                    #expect(earlier.minY >= first.maxY && later.minX >= earlier.maxX, "\(label): the tick buttons")
                }
                print("PROBE input-rows width=\(width) flowers=\(flowers) heights=\(heights.joined(separator: " "))")
            }
        }

        // One column at an accessibility size, in the order slots, winds, "Earlier", "Later".
        for width in [Self.usableWidths[0], Self.usableWidths[2]] {
            let content: BloomLoopStrip = try Self.content(loop: 8, flowers: 4)
            let rows: (named: [String: CGRect], height: CGFloat) = try Self.frames(of: content, width: width,
                                                                                  at: .accessibility2)
            print("PROBE input-rows-column width=\(width) height=\(String(format: "%.1f", Double(rows.height)))")
            Self.checkButtons(rows.named, "\(width) points, one column")
            var order: [String] = []
            for slot in 0..<8 { order.append("0-\(slot)") }
            for wind in 0...4 { order.append("1-\(wind)") }
            order += ["Earlier", "Later"]
            let left: CGFloat = try #require(rows.named["0-0"]).minX
            var bottom: CGFloat = -.infinity
            for name in order {
                let frame: CGRect = try #require(rows.named[name])
                #expect(frame.minY >= bottom - 0.01, "\(name) stands below the button before it")
                #expect(abs(frame.minX - left) <= 0.01, "\(name): one leading edge")
                bottom = frame.maxY
            }
        }
    }

    /// The commands a hosted row sent, in order.
    @MainActor
    final class Calls { var made: [BloomKeyCommand] = [] }

    /// The rows over `rig` as a panel shows them now: every press goes through the input view's `perform(_:)`.
    static func rows(_ rig: Rig, calls: Calls, increaseContrast: Bool = false) -> PhaseGardenLoopStrip {
        let content: BloomLoopStrip = Map.strip(level: rig.fixture.level, play: rig.fixture.play,
                                                selection: rig.selection, wantedTick: rig.wantedTick ?? 0)
        return PhaseGardenLoopStrip(strip: content, identifier: "phase-garden",
                                    increaseContrast: increaseContrast) { (command: BloomKeyCommand) in
            calls.made.append(command)
            rig.perform(command)
        }
    }

    /// The bytes of the rows drawn on white at scale 2.
    static func picture(_ strip: BloomLoopStrip, increaseContrast: Bool) throws -> Data {
        let view: some View = PhaseGardenLoopStrip(strip: strip, identifier: "t",
                                                   increaseContrast: increaseContrast) { _ in }
            .frame(width: usableWidths[0]).background(Color.white).environment(\.colorScheme, .light)
        let renderer: ImageRenderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image: CGImage = try #require(renderer.cgImage, "the rows are drawn")
        return try #require(image.dataProvider?.data as Data?, "their bytes")
    }

    /// `button` without its symbols, or not set.
    static func changed(_ button: BloomStripButton, symbols: [String]? = nil,
                        isOn: Bool? = nil) -> BloomStripButton {
        BloomStripButton(id: button.id, title: button.title, state: button.state, symbols: symbols ?? button.symbols,
                         isOn: isOn ?? button.isOn, isMarked: button.isMarked, isFocused: button.isFocused,
                         label: button.label, value: button.value)
    }

    /// The labels of the accessibility elements that a hosted view exposes, in order; empty without a tree.
    static func exposedLabels(of view: some View) -> [String] {
        let host: UIHostingController = UIHostingController(rootView: view)
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: usableWidths[0], height: 400))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        host.view.layoutIfNeeded()
        var found: [String] = []
        func visit(_ object: NSObject) {
            if object.isAccessibilityElement { found.append(object.accessibilityLabel ?? "") }
            let count: Int = object.accessibilityElementCount()
            if count != NSNotFound, count > 0 {
                for index in 0..<count {
                    if let element: NSObject = object.accessibilityElement(at: index) as? NSObject { visit(element) }
                }
            } else if let view: UIView = object as? UIView {
                view.subviews.forEach { visit($0) }
            }
        }
        visit(host.view)
        return found
    }

    /// Every button sends one command through `perform(_:)`, and shows what the contract's table says.
    @Test func rowPressesSendOneCommand() throws {
        let fixture: Fixture = try Self.inputFixture()

        // Without a chosen slot there is no wind row, and the tick buttons stay.
        let bare: Rig = Rig(fixture)
        let ticks: Calls = Calls()
        let open: Pieces = Pieces(of: Self.rows(bare, calls: ticks))
        try #require(open.strips.count == 1, "the slot row alone")
        #expect(open.strips[0].identifier == "phase-garden.slots")
        #expect(open.buttons.map(\.identifier) == ["phase-garden.winds.earlier", "phase-garden.winds.later"])
        #expect(ticks.made.isEmpty && bare.log.outputs.isEmpty, "nothing is sent before a press")
        try open.press("Earlier")
        #expect(bare.wantedTick == Self.firstTick - 1, "Earlier is one tick back")
        try open.press("Later")
        #expect(bare.wantedTick == Self.firstTick, "Later is one tick on")
        #expect(ticks.made == [.moveTick(-1), .moveTick(1)], "one command each")
        #expect(bare.actions.isEmpty, "the tick buttons send no action")
        bare.checkParity("tick buttons")

        // The ends of time disable their button.
        for (command, hasEarlier, hasLater) in [(BloomKeyCommand.firstTick, false, true), (.lastTick, true, false),
                                                (.moveTick(-1), true, true)] {
            bare.perform(command)
            let ends: (earlier: Bool, later: Bool) = try Pieces(of: Self.rows(bare, calls: ticks)).ends()
            #expect(ends.earlier == hasEarlier && ends.later == hasLater, "\(command): the neighbours of the tick")
        }

        // The slot buttons of pg-041 at tick 5, by hand: slot 0 acts next, slots 1 and 2 are locked.
        let shapes: [String] = ["circle.fill", "triangle.fill", "square.fill"]
        for slot in 0..<fixture.level.loop {
            let button: PuzzleSlot = open.strips[0].slots[slot]
            let wind: Int = Self.startLoop[slot]
            let isLocked: Bool = slot == 1 || slot == 2
            var symbols: [String] = wind == 0 ? [] : [shapes[wind - 1]]
            if isLocked { symbols.append("lock.fill") }
            #expect(button.id == slot && button.title == "\(slot)" && button.label == "Slot \(slot)", "slot \(slot)")
            #expect(button.state == (wind == 0 ? "calm" : "f \(wind - 1)"), "slot \(slot): \(button.state)")
            #expect(button.symbols == symbols, "slot \(slot): \(button.symbols)")
            #expect(button.isOn == (wind != 0) && button.isMarked == (slot == 0) && !button.isFocused, "slot \(slot)")
            #expect(button.value.contains("locked") == isLocked, "slot \(slot): \(button.value)")
            #expect(button.value.contains("next") == (slot == 0), "slot \(slot): \(button.value)")
        }

        // A slot button selects and reads its slot; every wind button sends one edit, whatever the slot has.
        for slot in 0..<fixture.level.loop {
            let rig: Rig = Rig(fixture)
            let calls: Calls = Calls()
            try Pieces(of: Self.rows(rig, calls: calls)).press(row: 0, id: slot)
            #expect(calls.made == [.selectSlot(slot)], "slot \(slot): one command")
            #expect(rig.selection == Self.at(slot, Self.startLoop[slot]), "slot \(slot): selected with its wind")
            #expect(Self.announces(rig.lastFeedback, fixture.slot(slot)), "slot \(slot): read out")
            #expect(rig.actions.isEmpty, "slot \(slot): no action")

            let pieces: Pieces = Pieces(of: Self.rows(rig, calls: calls))
            try #require(pieces.strips.count == 2, "slot \(slot): the wind row")
            #expect(pieces.strips[1].identifier == "phase-garden.winds")
            #expect(pieces.strips[1].button(pieces.strips[1].slots[0], edge: 44, stacks: false).identifier
                    == "phase-garden.winds.slot-0")
            #expect(pieces.strips[0].slots.filter(\.isFocused).map(\.id) == [slot], "the chosen slot is framed")
            for wind in 0...fixture.level.flowerCount {
                let button: PuzzleSlot = pieces.strips[1].slots[wind]
                let has: Bool = Self.startLoop[slot] == wind
                #expect(button.id == wind && button.title == (wind == 0 ? "calm" : "f \(wind - 1)"), "wind \(wind)")
                #expect(button.label == Map.windAction(wind), "wind \(wind): \(button.label)")
                #expect(button.symbols == (wind == 0 ? [] : [shapes[wind - 1]]), "wind \(wind)")
                #expect(button.isOn == has && button.isFocused == has && !button.isMarked, "wind \(wind)")
                #expect(button.state == (has ? "set" : "") && button.value == (has ? "set" : ""), "wind \(wind)")
                let sent: Int = rig.actions.count
                calls.made = []
                try pieces.press(row: 1, id: wind)
                #expect(calls.made == [.setWind(wind)], "slot \(slot), wind \(wind): one command")
                #expect(Array(rig.actions.dropFirst(sent)) == [Self.edit(slot, wind)], "slot \(slot), wind \(wind)")
                #expect(rig.selection?.part == .slot(slot), "slot \(slot) stays selected")
            }
            rig.checkParity("presses of slot \(slot)")
        }

        // Increase Contrast outlines both rows; only a set button changes by it.
        let rig: Rig = Rig(fixture)
        rig.perform(.selectSlot(0))
        for contrast in [false, true] {
            let pieces: Pieces = Pieces(of: Self.rows(rig, calls: Calls(), increaseContrast: contrast))
            #expect(pieces.strips.map(\.isOutlined) == [contrast, contrast], "the outline follows Increase Contrast")
        }
        let full: BloomLoopStrip = Map.strip(level: fixture.level, play: fixture.play, selection: rig.selection,
                                             wantedTick: Self.firstTick)
        let winds: [BloomStripButton] = try #require(full.winds, "the wind row")
        let clear: BloomLoopStrip = BloomLoopStrip(
            slots: full.slots.map { (one: BloomStripButton) -> BloomStripButton in Self.changed(one, isOn: false) },
            winds: winds.map { (one: BloomStripButton) -> BloomStripButton in Self.changed(one, isOn: false) },
            hasEarlier: true, hasLater: true)
        let calm: Data = try Self.picture(full, increaseContrast: false)
        #expect(try Self.picture(full, increaseContrast: false) == calm, "the drawing repeats")
        #expect(try Self.picture(full, increaseContrast: true) != calm, "a set button is outlined")
        let plain: Data = try Self.picture(clear, increaseContrast: false)
        #expect(try Self.picture(clear, increaseContrast: true) == plain, "a clear one stays as it is")

        // The symbols are seen, and assistive technology is told nothing of them. SwiftUI builds its accessibility tree
        // only while an assistive client runs, so a test host may expose none; the line says which case ran.
        let wordy: BloomLoopStrip = BloomLoopStrip(
            slots: full.slots.map { (one: BloomStripButton) -> BloomStripButton in Self.changed(one, symbols: []) },
            winds: winds.map { (one: BloomStripButton) -> BloomStripButton in Self.changed(one, symbols: []) },
            hasEarlier: true, hasLater: true)
        #expect(try Self.picture(wordy, increaseContrast: false) != calm, "the symbols are drawn")
        let labels: [String] = full.slots.map(\.label) + winds.map(\.label) + ["Earlier", "Later"]
        var exposed: [[String]] = []
        for content in [full, wordy] {
            exposed.append(Self.exposedLabels(of: PhaseGardenLoopStrip(strip: content, identifier: "t",
                                                                       increaseContrast: false) { _ in }))
        }
        print("PROBE input-exposed-labels \(exposed[0].count)")
        #expect(exposed[0] == exposed[1], "the symbols add no accessibility element")
        if !exposed[0].isEmpty { #expect(exposed[0] == labels, "one element per button") }
    }

    // MARK: - T-R03G2106-029 view, camera and elements

    /// The touches of the view are the events of the controller; a tap reads, a drag from the trails scrubs.
    @Test func touchesReachTheController() throws {
        let fixture: Fixture = try Self.inputFixture()
        let camera: OrbitCamera = Self.makePure(fixture).camera
        let flowers: [BloomControl] = (0..<fixture.level.flowerCount).map { (k: Int) -> BloomControl in .flower(k) }
        let slots: [BloomControl] = (0..<fixture.level.loop).map { (s: Int) -> BloomControl in .slot(s) }
        var beads: [BloomControl] = []
        for k in 0..<fixture.level.flowerCount {
            for t in 0...Self.lastTick where t != Self.firstTick { beads.append(.bead(flower: k, tick: t)) }
        }
        let kinds: [(name: String, controls: [BloomControl])] = [("slot", slots), ("flower", flowers), ("bead", beads)]

        // A tap on each kind of part selects and reads it; it sends nothing.
        for kind in kinds {
            let found: (control: BloomControl, point: Vec2) = try Self.firstPoint(kind.name, kind.controls, fixture,
                                                                                  camera: camera)
            let want: BloomSelection
            var tick: Int = Self.firstTick
            let words: String
            switch found.control {
            case .slot(let s): (want, words) = (.slot(s, candidate: Self.startLoop[s]), fixture.slot(s))
            case .flower(let k): (want, words) = (.flower(k), fixture.flower(k))
            case .bead(let k, let t): (want, tick, words) = (.flower(k), t, fixture.flower(k, tick: t))
            case .time: throw UnsuitableFixture(what: "the field is tapped below")
            }
            let label: String = "tap \(found.control)"
            let rig: Rig = Rig(fixture)
            rig.send(ScenePointerScript.tap(at: found.point, t0: 1))
            rig.time(now: 3)
            #expect(rig.selection == want, "\(label): selected")
            #expect(rig.wantedTick == tick, "\(label): the tick")
            #expect(rig.actions.isEmpty, "\(label): no action")
            #expect(Self.announces(rig.feedback, words), "\(label): \(words) is read out")
            rig.checkParity(label)
        }

        // The same through the path of real touches: one finger down is one event, one output and one pick, and the
        // parts it passes afterwards are not picked.
        let head: (control: BloomControl, point: Vec2) = try Self.firstPoint("flower", flowers, fixture,
                                                                             camera: camera)
        guard case .flower(let k) = head.control else { throw UnsuitableFixture(what: "a flower") }
        let real: Rig = Rig(fixture)
        let finger: NSObject = NSObject()
        let place: CGPoint = CGPoint(x: head.point.x, y: head.point.y)
        let phases: [(phase: PointerPhase, time: Double)] = [(.began, 1), (.ended, 1.05)]
        for (index, step) in phases.enumerated() {
            real.view.forward(step.phase, locations: [place], timestamps: [step.time],
                              keys: [ObjectIdentifier(finger)])
            #expect(real.log.outputs.count == index + 1, "one output per touch event")
            #expect(real.view.touchCount == 1 - index, "one live touch while it is down")
        }
        #expect(real.selection == Self.flower(k), "the touch is a tap on flower \(k)")
        #expect(real.actions.isEmpty, "and sends nothing")

        // A tap on the field shows the nearest tick and keeps the selection; a tap on nothing clears it, silently.
        let again: Rig = Rig(fixture)
        again.perform(.selectSlot(3))
        let field: (point: Vec2, tick: Int) = try Self.fieldPoint(fixture, camera: camera)
        again.send(ScenePointerScript.tap(at: field.point, t0: 5))
        again.time(now: 7)
        #expect(again.wantedTick == field.tick, "the nearest tick of the field")
        #expect(Self.announces(again.feedback, fixture.time(field.tick)), "the tick is read out")
        #expect(again.selection == Self.at(3, 3), "the field keeps the selection")
        let before: Int = again.log.outputs.count
        again.send(ScenePointerScript.tap(at: try Self.emptyPoint(fixture, camera: camera), t0: 10))
        again.time(now: 12)
        #expect(again.selection == nil, "a tap on nothing clears the selection")
        #expect(again.wantedTick == field.tick, "and keeps the tick")
        #expect(again.log.outputs.count > before, "the tap is delivered")
        #expect(again.actions.isEmpty, "looking sends nothing")
        again.checkParity("taps in a row")

        try Self.checkScrubs(fixture, from: field.point)
        try Self.checkHandBack(fixture)
    }

    /// How a scrub ends.
    enum ScrubEnd: String, CaseIterable { case release, cancel, secondFinger, command }

    /// A drag from the field three ticks back shows them at once, sends no action, and stays or returns.
    static func checkScrubs(_ fixture: Fixture, from start: Vec2) throws {
        for end in ScrubEnd.allCases {
            let label: String = "scrub, \(end.rawValue)"
            let rig: Rig = Rig(fixture)
            let events: [PointerEvent] = scrub(from: start, ticks: -3, t0: 1, release: true)
            rig.send(Array(events.dropLast()))
            let held: TickScrub = try #require(rig.pending, "\(label): a scrub is pending")
            #expect(held.start == firstTick, "\(label): it began on the shown tick")
            #expect(held.steps == -3, "\(label): 24 points are one tick")
            #expect(held.tick == firstTick - 3, "\(label): its tick")
            #expect(rig.wantedTick == firstTick - 3, "\(label): the wanted tick follows at once")
            var tick: Int = firstTick
            var selection: BloomSelection?
            switch end {
            case .release:
                tick = firstTick - 3
            case .cancel:
                rig.cancel()
            case .secondFinger:
                rig.send([PointerEvent(id: 2, phase: .began, location: Vec2(start.x + 60, start.y), timestamp: 1.2)])
            case .command:
                rig.perform(.nextSlot)
                selection = at(0, startLoop[0])
                #expect(rig.wantedTick == firstTick, "\(label): the command runs from the first tick")
                // Moving on changes nothing any more.
                rig.send([PointerEvent(id: ScenePointerScript.pointerID, phase: .moved, location: start,
                                       timestamp: 1.3)])
            }
            if end != .cancel { rig.send([try #require(events.last, "the lift")]) }
            #expect(rig.pending == nil, "\(label): nothing pending afterwards")
            #expect(rig.wantedTick == tick, "\(label): the tick afterwards")
            #expect(rig.selection == selection, "\(label): the selection afterwards")
            #expect(rig.actions.isEmpty, "\(label): no action")
            rig.checkParity(label)
        }
    }

    /// The handed-back play, snapshots and present keep the selection and renew the elements; another level starts
    /// anew.
    static func checkHandBack(_ fixture: Fixture) throws {
        let rig: Rig = Rig(fixture)
        let view: PhaseGardenInputView = rig.view
        view.perform(.nextSlot)
        view.perform(.setWind(3))
        #expect(rig.actions == [edit(0, 3)], "the edit is sent")
        let id: Int = Map.loopElementID
        let old: String = SceneAccessibilityProbe.elements(of: view)[id]?.accessibilityValue ?? ""
        #expect(!old.isEmpty, "the loop has a value")
        var play: PhaseGardenPlay = fixture.play
        if case .failure(let rejection) = play.apply(edit(0, 3)) { throw rejection }
        let next: BloomSceneSnapshot = try PhaseGardenSceneCompiler.compile(fixture.level, gusts: play.gusts,
                                                                            tick: fixture.focus, tier: 0)
        view.update(level: fixture.level, snapshot: next, upper: nil, present: fixture.present, play: play, tick: 7)
        #expect(view.tick == 7, "the caller's tick")
        #expect(view.interaction?.selection?.part == .slot(0), "the selection stays")
        #expect(view.interaction?.wantedTick == firstTick, "the wanted tick stays")
        let new: String = SceneAccessibilityProbe.elements(of: view)[id]?.accessibilityValue ?? ""
        let reading: String = Map.slotValue(0, level: fixture.level, gusts: play.gusts, wantedTick: firstTick)
        #expect(new != old && !reading.isEmpty && new.contains(reading), "the element reads the new loop: \(new)")
        view.perform(.undo)
        #expect(rig.actions.last == .undo(tick: 7), "the next action has the caller's tick")

        // The drawn step moves the frames: tick 4 at rest, then half a step on, with the scene after it handed over.
        let lower: BloomSceneSnapshot = try PhaseGardenSceneCompiler.compile(
            fixture.level, gusts: play.gusts, tick: firstTick - 1, tier: 0)
        let blend: TickBlend = try #require(TickBlend(from: firstTick - 1, to: firstTick, frame: 9, length: 18))
        for present in [BloomPresent(tick: firstTick - 1), BloomPresent(blend: blend)] {
            let upper: BloomSceneSnapshot? = present.share == 0 ? nil : next
            view.update(level: fixture.level, snapshot: lower, upper: upper, present: present, play: play)
            #expect(view.tick == play.tick ?? 0, "without a tick the play's own")
            let state: BloomInputState = BloomInputState(play: play, present: present, upper: upper)
            let isHandedOn: Bool = view.state == state
            #expect(isHandedOn, "share \(present.share): the state of the next touch")
            let want: [Pickable] = PhaseGardenPicking.elementPickables(lower, level: fixture.level, state: state)
            let isFramed: Bool = view.framing == want
            #expect(isFramed && !want.isEmpty, "share \(present.share): the frames of the drawn parts")
        }

        let other: Fixture = try Self.fixture("pg-001")
        view.update(level: other.level, snapshot: other.snapshot, upper: nil, present: other.present, play: other.play)
        #expect(view.level == other.level, "the new level")
        #expect(view.interaction?.level == other.level, "and its own controller")
        #expect(view.interaction?.selection == nil, "with nothing selected")
        #expect(view.interaction?.wantedTick == other.focus, "at its own first tick")
        #expect(view.elementIDs == other.elementIDs, "and its own elements")
    }

    /// The seventeen keys, each one command.
    @Test func keysReachTheController() throws {
        let fixture: Fixture = try Self.inputFixture()
        let rig: Rig = Rig(fixture)
        let view: PhaseGardenInputView = rig.view
        #expect(view.accessibilityIdentifier == "phase-garden-input")
        #expect(view.tick == 0, "the tick before the first action")

        // The table: seventeen keys, each with its title.
        let keys: [UIKeyCommand] = view.keyCommands ?? []
        let bindings: [SceneKeyBinding<BloomKeyCommand>] = Map.bindings
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("f", []), ("f", .shift), (UIKeyCommand.inputUpArrow, []),
            (UIKeyCommand.inputDownArrow, []), ("\r", []), (UIKeyCommand.inputRightArrow, []),
            (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputRightArrow, .shift),
            (UIKeyCommand.inputLeftArrow, .shift), (UIKeyCommand.inputEscape, []), ("z", .command),
            ("z", shiftCommand), ("r", .command), (" ", []), ("0", []),
        ]
        var names: Set<String> = []
        var titles: [String] = []
        for key in keys {
            names.insert(SceneAccessibilityProbe.keyName(key.input ?? "", key.modifierFlags))
            titles.append(key.title)
        }
        #expect(table.count == 17, "seventeen rows")
        #expect(keys.count == table.count, "one key command per row")
        #expect(names == SceneAccessibilityProbe.keyNames(table), "the key table")
        #expect(titles.sorted() == Self.keyTitles.sorted(), "the key titles")
        #expect(PhaseGardenInputView.title(.setWind(2)) == Map.windAction(2), "a named wind")

        // Every command through its own key, with the selection and the tick expected after it, by hand.
        let none: BloomSelection? = nil
        let steps: [(command: BloomKeyCommand, selection: BloomSelection?, tick: Int)] = [
            (.moveWind(1), none, 5), (.moveWind(-1), none, 5), (.setChosen, none, 5),
            (.nextSlot, Self.at(0, 1), 5), (.moveWind(1), Self.at(0, 2), 5), (.setChosen, Self.at(0, 2), 5),
            (.moveWind(-1), Self.at(0, 1), 5), (.moveWind(-1), Self.at(0, 0), 5), (.moveWind(-1), Self.at(0, 3), 5),
            (.setChosen, Self.at(0, 3), 5), (.moveWind(1), Self.at(0, 0), 5),
            (.nextSlot, Self.at(1, 0), 5), (.nextSlot, Self.at(2, 3), 5), (.setChosen, Self.at(2, 3), 5),
            (.previousSlot, Self.at(1, 0), 5), (.previousSlot, Self.at(0, 1), 5), (.previousSlot, Self.at(4, 2), 5),
            (.nextSlot, Self.at(0, 1), 5), (.nextFlower, Self.flower(0), 5), (.nextFlower, Self.flower(1), 5),
            (.previousFlower, Self.flower(0), 5), (.previousFlower, Self.flower(2), 5),
            (.nextFlower, Self.flower(0), 5), (.setChosen, Self.flower(0), 5), (.nextSlot, Self.at(0, 1), 5),
            (.previousFlower, Self.flower(2), 5), (.previousSlot, Self.at(4, 2), 5),
            (.moveTick(1), Self.at(4, 2), 6), (.moveTick(-1), Self.at(4, 2), 5), (.firstTick, Self.at(4, 2), 0),
            (.moveTick(-1), Self.at(4, 2), 0), (.moveTick(1), Self.at(4, 2), 1), (.lastTick, Self.at(4, 2), 7),
            (.moveTick(1), Self.at(4, 2), 7), (.clearSelection, none, 7), (.undo, none, 7), (.redo, none, 7),
            (.restart, none, 7), (.check, none, 7), (.resetView, none, 7),
        ]
        var used: Set<String> = []
        for (index, step) in steps.enumerated() {
            let label: String = "step \(index) \(step.command)"
            let key: UIKeyCommand = try #require(
                SceneAccessibilityProbe.key(for: step.command, in: keys, bindings: bindings), "\(label): no key")
            #expect(key.title == PhaseGardenInputView.title(step.command), "\(label): title")
            used.insert(key.title)
            // The press itself: the view's own key action, once on the view and once on the pure controller.
            view.handleKeyCommand(key)
            rig.outputs.append(rig.pure.command(step.command, state: fixture.state, tick: 0))
            #expect(rig.log.outputs.count == index + 1, "\(label): one key press, one command")
            #expect(rig.selection == step.selection, "\(label): the selection")
            #expect(rig.wantedTick == step.tick, "\(label): the tick")
        }
        #expect(used == Set(Self.keyTitles), "every key was used")

        // Three edits, also of a locked slot to the wind it has, and the four history actions; nothing else.
        let wanted: [PhaseGardenAction] = [
            Self.edit(0, 2), Self.edit(0, 3), Self.edit(2, 3), .undo(tick: 0), .redo(tick: 0), .restart(tick: 0),
            .commit(tick: 0),
        ]
        #expect(rig.actions == wanted, "the actions of the key sequence")
        let said: [BloomFeedback] = rig.feedback
        let asks: Int = said.filter { (item: BloomFeedback) -> Bool in item == .announce("Select a slot first") }.count
        #expect(asks == 4, "four commands need a slot")
        for slot in [0, 1, 2, 4] {
            #expect(Self.announces(said, fixture.slot(slot)), "slot \(slot) is read out")
        }
        for flower in 0..<fixture.level.flowerCount {
            #expect(Self.announces(said, fixture.flower(flower)), "flower \(flower) is read out")
        }
        for tick in [0, 1, 5, 6, 7] { #expect(Self.announces(said, fixture.time(tick)), "tick \(tick) is read out") }
        rig.checkParity("keys")
        print("PROBE input-keys \(Self.inputID) keys=\(keys.count) commands=\(steps.count)")
    }

    /// Flowers, "Wind loop" and "Time": their texts, frames and actions, on the element and through the view's entry.
    @Test func elementsAndTheirActions() throws {
        let fixture: Fixture = try Self.inputFixture()
        let rig: Rig = Rig(fixture)
        let view: PhaseGardenInputView = rig.view
        let loopID: Int = Map.loopElementID
        let timeID: Int = Map.timeElementID
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        #expect(view.elementIDs == fixture.elementIDs, "the flowers in order, then the loop and the time")
        #expect(elements.count == 5, "three flowers, the loop and the time")
        for k in 0..<fixture.level.flowerCount {
            let element: UIAccessibilityElement = try #require(elements[k], "flower \(k) has an element")
            #expect(element.accessibilityLabel == "Flower \(k)")
            #expect(!fixture.flower(k).isEmpty && element.accessibilityValue == fixture.flower(k), "flower \(k)")
            #expect(SceneAccessibilityProbe.actionNames(of: element).isEmpty, "flower \(k): only its activation")
        }
        let loop: UIAccessibilityElement = try #require(elements[loopID], "the loop")
        let winds: [String] = ["Calm", "Blow on flower 0", "Blow on flower 1", "Blow on flower 2"]
        #expect(loop.accessibilityLabel == "Wind loop")
        #expect(!(loop.accessibilityValue ?? "").isEmpty, "the loop has a value without a chosen slot")
        #expect(SceneAccessibilityProbe.actionNames(of: loop) == winds + Self.historyNames, "the loop's actions")
        let time: UIAccessibilityElement = try #require(elements[timeID], "the time")
        #expect(time.accessibilityLabel == "Time")
        #expect(!fixture.time(5).isEmpty && time.accessibilityValue == fixture.time(5), "the shown tick")
        #expect(SceneAccessibilityProbe.actionNames(of: time).isEmpty, "the time is only adjusted")
        for id in [loopID, timeID] {
            #expect(elements[id]?.accessibilityTraits.contains(.adjustable) == true, "\(id) is adjustable")
        }
        let failures: [String] = SceneAccessibilityProbe.elementFailures(
            Self.inputID, controls: Map.controls(level: fixture.level, play: fixture.play, selection: nil,
                                                 wantedTick: Self.firstTick),
            elements: elements, model: view.elementModel(),
            traits: { (control: ObjectControl) -> UIAccessibilityTraits in
                control.kind == .adjustable ? .adjustable : .button
            }, touchTarget: Self.touchTarget, tolerance: Self.frameTolerance)
        #expect(failures.isEmpty, "\(failures)")

        // Moving focus selects nothing and says nothing.
        view.accessibilityFocus(id: 1)
        #expect(view.interaction?.selection == nil, "focus selects nothing")
        #expect(rig.log.outputs.isEmpty, "focus delivers nothing")

        // Each action on the UIKit element, through the view's entry and on the pure controller.
        let ask: String = "Select a slot first"
        let none: BloomSelection? = nil
        let cases: [(name: String, control: Int, steps: [ControlAction], sent: [PhaseGardenAction],
                     selection: BloomSelection?, tick: Int, said: String)] = [
            ("flower 1 activate", 1, [.activate], [], Self.flower(1), 5, fixture.flower(1)),
            ("loop up", loopID, [.increment], [], Self.at(0, 1), 5, fixture.slot(0)),
            ("loop down", loopID, [.decrement], [], Self.at(0, 1), 5, fixture.slot(0)),
            ("loop round", loopID, [.increment, .decrement], [], Self.at(4, 2), 5, fixture.slot(4)),
            ("loop activate", loopID, [.increment, .increment, .activate], [], Self.at(1, 0), 5, fixture.slot(1)),
            ("loop calm", loopID, [.increment, .named("Calm")], [Self.edit(0, 0)], Self.at(0, 1), 5, ""),
            ("loop blow", loopID, [.increment, .named("Blow on flower 1")], [Self.edit(0, 2)], Self.at(0, 1), 5, ""),
            ("loop locked", loopID, [.increment, .increment, .named("Blow on flower 2")], [Self.edit(1, 3)],
             Self.at(1, 0), 5, ""),
            ("wind without a slot", loopID, [.named("Calm")], [], none, 5, ask),
            ("time both ways", timeID, [.decrement, .decrement, .increment], [], none, 4, fixture.time(4)),
            ("time activate", timeID, [.activate], [], none, 5, fixture.time(5)),
            ("Undo", loopID, [.named("Undo")], [.undo(tick: 0)], none, 5, ""),
            ("Redo", loopID, [.named("Redo")], [.redo(tick: 0)], none, 5, ""),
            ("Restart", loopID, [.named("Restart")], [.restart(tick: 0)], none, 5, ""),
            ("Check", loopID, [.named("Check")], [.commit(tick: 0)], none, 5, ""),
        ]
        for access in cases {
            let byElement: Rig = Rig(fixture)
            let byEntry: Rig = Rig(fixture)
            var pure: PhaseGardenInteraction = Self.makePure(fixture)
            let driven: (outputs: [BloomInteractionOutput], trace: [AccessibilityStepTrace]) =
                SceneAccessibilityProbe.driveAccessibility(access.steps, control: access.control,
                                                           byElement: byElement.view, byEntry: byEntry.view,
                                                           pure: &pure, state: fixture.state, tick: 0)
            #expect(driven.trace.count == access.steps.count, "\(access.name): every step ran")
            for record in driven.trace {
                #expect(record.elementFound, "\(access.name): element \(access.control)")
                if case .named(let name) = record.step {
                    #expect(record.offered == true, "\(access.name): the element offers \(name)")
                }
            }
            #expect(byElement.actions == access.sent, "\(access.name): actions")
            #expect(byElement.selection == access.selection, "\(access.name): selection")
            #expect(byElement.wantedTick == access.tick, "\(access.name): tick")
            if !access.said.isEmpty {
                #expect(Self.announces(byElement.lastFeedback, access.said), "\(access.name): \(access.said)")
            }
            Self.checkParity("\(access.name) by element", view: byElement.view, log: byElement.log, pure: pure,
                             outputs: driven.outputs)
            Self.checkParity("\(access.name) by entry", view: byEntry.view, log: byEntry.log, pure: pure,
                             outputs: driven.outputs)
            // The element follows: the chosen slot of the loop, the shown tick of the time.
            let after: String = SceneAccessibilityProbe.elements(of: byElement.view)[access.control]?
                .accessibilityValue ?? ""
            if access.control == timeID {
                #expect(after == fixture.time(access.tick), "\(access.name): the element's tick")
            } else if case .slot(let slot, _)? = access.selection {
                #expect(after.contains(fixture.slot(slot)), "\(access.name): the chosen slot in \(after)")
            }
        }
        print("PROBE input-elements \(Self.inputID) elements=\(elements.count)")
    }

    /// In the authored view every element of the 100 levels is large enough, and there are at most six.
    @Test func elementsOfEveryLevelAreLargeEnough() throws {
        let view: PhaseGardenInputView = PhaseGardenInputView()
        view.placeForTesting(viewport: Self.viewport)
        var levels: Int = 0
        var most: Int = 0
        var least: Double = .infinity
        for entry in try PhaseGardenCurriculum.load().entries {
            let fixture: Fixture = try Fixture(entry: entry)
            let id: String = fixture.level.id
            view.update(level: fixture.level, snapshot: fixture.snapshot, upper: nil, present: fixture.present,
                        play: fixture.play)
            #expect(view.elementIDs == fixture.elementIDs, "\(id): every object has an element")
            let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
            for element in view.elementModel() {
                let frame: CGRect = try #require(elements[element.id], "\(id): \(element.id)")
                    .accessibilityFrameInContainerSpace
                let isLarge: Bool = SceneAccessibilityProbe.frame(frame, meetsTouchTarget: Self.touchTarget,
                                                                  tolerance: 0.01)
                let isFramed: Bool = SceneAccessibilityProbe.frame(frame, holds: element.frame,
                                                                   tolerance: Self.frameTolerance)
                #expect(isLarge && isFramed, "\(id): \(element.label) \(frame)")
                least = min(least, Double(min(frame.width, frame.height)))
            }
            most = max(most, elements.count)
            levels += 1
        }
        #expect(levels == 100, "\(levels) levels")
        #expect(most <= 6, "\(most) elements")
        print("PROBE input-element-sizes levels=\(levels) most=\(most) least=\(String(format: "%.1f", least))")
    }

    /// An object outside the view has no element until it returns; the keys reach it all the time.
    @Test func objectOutsideTheViewHasNoElement() throws {
        let fixture: Fixture = try Self.inputFixture()
        let window: Vec2 = Self.column
        let rig: Rig = Rig(fixture, viewport: window)
        let view: PhaseGardenInputView = rig.view
        let all: Set<Int> = Set(fixture.elementIDs)
        try #require(Set(view.elementIDs) == all, "every object has an element at the authored view")

        // Zoomed to the nearest distance, then turned by a drag that starts on anything but the trails.
        let authored: OrbitCamera = try #require(view.interaction, "a controller").camera
        rig.send(Self.pinch(at: try Self.emptyPoint(fixture, camera: authored, view: window), from: 60, to: 480, t0: 5))
        let near: PhaseGardenInteraction = try #require(view.interaction, "a controller")
        #expect(near.orbit.distance == near.orbit.limits.distance.lowerBound, "the nearest distance")
        let start: Vec2 = try #require(PickableSampling.gridPoint(
            viewport: window, margin: Self.margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                switch Self.pick(fixture, point, camera: near.camera, view: window) {
                case .none, .blocker: return true
                case .control(.time, _), .control(.bead, _): return false
                case .control: return true
                }
            }), "a view point that does not scrub")
        rig.send(ScenePointerScript.drag(from: start, step: Vec2(40, 10), moves: Self.dragMoves, t0: 10))
        let turned: PhaseGardenInteraction = try #require(view.interaction, "a controller")
        #expect(turned.orbit.yaw != near.orbit.yaw, "the drag turns the view")
        #expect(rig.actions.isEmpty, "looking round sends nothing")

        let kept: Set<Int> = Set(SceneAccessibilityProbe.elements(of: view).keys)
        let outside: Set<Int> = all.subtracting(kept)
        #expect(!outside.isEmpty, "the zoom pushes an object out of the view")
        let framing: [Pickable] = PhaseGardenPicking.elementPickables(fixture.snapshot, level: fixture.level,
                                                                      state: fixture.state)
        for id in all.sorted() {
            // By an own projection, no vertex of an object without an element lies in the view.
            if outside.contains(id) {
                var corners: Int = 0
                var inside: Int = 0
                for pickable in framing where pickable.id == id {
                    for corner in Self.corners(of: pickable.shape) {
                        corners += 1
                        let projected: Vec2? = SceneTestGeometry.screen(corner, turned.camera, window)
                        guard let at: Vec2 = projected else { continue }
                        if SceneTestGeometry.inside(at, window, margin: 0) { inside += 1 }
                    }
                }
                #expect(corners > 0, "\(id): it is framed")
                #expect(inside == 0, "\(id): \(inside) corners lie in the view")
            }

            // The keys still reach and read it; the camera stays, so an object outside still has no element.
            rig.perform(.clearSelection)
            if id == Map.timeElementID {
                rig.perform(.firstTick)
                #expect(Self.announces(rig.lastFeedback, fixture.time(0)), "\(id): read out")
                rig.perform(.moveTick(Self.firstTick))
            } else if id == Map.loopElementID {
                rig.perform(.nextSlot)
                #expect(rig.selection == Self.at(0, 1), "\(id): reached by key")
                #expect(Self.announces(rig.lastFeedback, fixture.slot(0)), "\(id): read out")
            } else {
                for _ in 0...id { rig.perform(.nextFlower) }
                #expect(rig.selection == Self.flower(id), "\(id): reached by key")
                #expect(Self.announces(rig.lastFeedback, fixture.flower(id)), "\(id): read out")
            }
            let isShown: Bool = SceneAccessibilityProbe.elements(of: view)[id] != nil
            #expect(isShown == kept.contains(id), "\(id): the keys do not move the view")
        }
        rig.checkParity("outside the view")
        #expect(SceneAccessibilityProbe.containerNames(of: view).contains("Reset view"), "Reset view is offered")
        view.performAccessibility(id: SceneAccessibility.resetViewID, action: .activate)
        let isAuthored: Bool = view.interaction?.camera == authored
        #expect(isAuthored, "Reset view returns the authored view")
        #expect(Set(SceneAccessibilityProbe.elements(of: view).keys) == all, "and brings every element back")
        print("PROBE input-outside \(Self.inputID) outside=\(outside.sorted())")
    }

    /// "Reset view" is offered on the container while the camera is moved, and only then.
    @Test func cameraDragOffersResetView() throws {
        let fixture: Fixture = try Self.inputFixture()
        let camera: OrbitCamera = Self.makePure(fixture).camera
        // An orbit starts on empty space, on a flower and on a slot.
        let head: (control: BloomControl, point: Vec2) = try Self.firstPoint(
            "flower", (0..<fixture.level.flowerCount).map { (k: Int) -> BloomControl in .flower(k) }, fixture,
            camera: camera)
        let slot: (control: BloomControl, point: Vec2) = try Self.firstPoint(
            "slot", (0..<fixture.level.loop).map { (s: Int) -> BloomControl in .slot(s) }, fixture, camera: camera)
        let starts: [(name: String, point: Vec2)] = [
            ("empty space", try Self.emptyPoint(fixture, camera: camera)), ("\(head.control)", head.point),
            ("\(slot.control)", slot.point),
        ]
        for start in starts {
            let rig: Rig = Rig(fixture)
            let pure: PhaseGardenInteraction = Self.makePure(fixture)
            #expect(!rig.view.showsResetView, "\(start.name): no Reset view at the authored view")
            #expect(!SceneAccessibilityProbe.containerNames(of: rig.view).contains("Reset view"), "\(start.name)")
            let dx: Double = start.point.x < Self.viewport.x / 2 ? 60 : -60
            let events: [PointerEvent] = ScenePointerScript.drag(
                from: start.point, to: Vec2(start.point.x + dx, start.point.y), moves: Self.dragMoves, t0: 20)
            let dragged: CameraDragResult = SceneAccessibilityProbe.checkCameraDrag(
                Self.inputID, events: events, view: rig.view, log: rig.log, pure: pure, viewport: Self.viewport,
                snapshot: fixture.snapshot, state: fixture.state, tick: 0, authored: pure.camera,
                hasAction: { (output: BloomInteractionOutput) -> Bool in !output.actions.isEmpty })
            #expect(dragged.failures.isEmpty, "\(start.name): \(dragged.failures)")
            #expect(dragged.reset, "\(start.name): Reset view is offered after the drag")
            #expect(!rig.view.showsResetView, "\(start.name): and gone after it was used")
            #expect(rig.selection == nil, "\(start.name): an orbit selects nothing")
            #expect(rig.wantedTick == Self.firstTick, "\(start.name): and keeps the tick")
        }
    }

    /// After an orbit the pixels of a lit head are picked as that flower through the same camera.
    @Test func pictureAndPickingShareTheCamera() throws {
        let fixture: Fixture = try Self.inputFixture()
        let size: Int = Self.cameraSize
        let view: Vec2 = Vec2(Double(size), Double(size))
        let look: BloomLook = try Lit.look()
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let unset: StillImage = try Lit.frame(host, size: size)
        #expect(StillProbe.litPixels(unset) > 0, "the first frame shows the scene")
        drawing.camera = Self.makePure(fixture, view: view).camera
        let isEqual: Bool = try Lit.frame(host, size: size) == unset
        #expect(isEqual, "the controller's first camera gives the bytes of nil")

        let camera: OrbitCamera = try #require(try Self.orbitedCameras(fixture, edge: size).last)
        drawing.camera = camera
        let orbited: StillImage = try Lit.frame(host, size: size)
        let isTurned: Bool = orbited != unset
        #expect(isTurned, "an orbited camera changes the picture")
        #expect(drawing.drawnPresent == fixture.present, "the present to pick at")
        let isDrawn: Bool = drawing.drawnSnapshot == fixture.snapshot && drawing.drawnUpper == nil
        #expect(isDrawn, "the snapshots to pick in")

        let pieces: [PhaseGardenPiece] = PhaseGardenPicture.pieces(
            lower: fixture.snapshot, upper: nil, level: fixture.level, states: try fixture.shot.states(look: look))
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let heads: Set<PhaseGardenClass> = [.petalRaised, .petalLow, .petalLit, .corollaDark, .corollaLit]
        let plants: Set<BloomDrawKind> = [.plant, .corolla, .petals]
        var seen: Int = 0
        for k in 0..<fixture.level.flowerCount {
            var own: [Mesh] = []
            var others: [Mesh] = []
            for piece in pieces {
                guard plants.contains(piece.kind), let mesh = piece.mesh else { continue }
                if piece.index != k { others.append(mesh) } else if heads.contains(piece.shown) { own.append(mesh) }
            }
            let head: ProjectedCoverage = ProjectedCoverage.mask(own, viewProjection: matrix, size: size)
                .eroded(radius: 1)
            let covered: ProjectedCoverage = ProjectedCoverage.mask(others, viewProjection: matrix, size: size)
                .dilated(radius: 1)
            drawing.setHighlight(.flower(k), gain: Self.gain)
            let changed: [Int] = Self.changedPixels(try Lit.frame(host, size: size), orbited)
            #expect(!changed.isEmpty, "flower \(k) is lit")
            let bare: [Int] = changed.filter { (pixel: Int) -> Bool in head.cells[pixel] && !covered.cells[pixel] }
            var asFlower: Int = 0
            var wrong: [String] = []
            for index in stride(from: 0, to: bare.count, by: max(1, bare.count / Self.pickLimit)) {
                let point: Vec2 = Vec2(Double(bare[index] % size) + 0.5, Double(bare[index] / size) + 0.5)
                switch Self.pick(fixture, point, camera: camera, view: view) {
                case .control(.flower(k), _): asFlower += 1
                case .control(.bead(k, _), _): break
                case let other: wrong.append("(\(point.x), \(point.y)) \(other)")
                }
            }
            if asFlower > 0 { seen += 1 }
            print("PROBE input-camera \(Self.inputID) flower=\(k) lit=\(changed.count) head=\(bare.count) "
                  + "asFlower=\(asFlower) wrong=\(wrong.count)")
            #expect(wrong.isEmpty, "flower \(k) is picked as something else: \(wrong)")
        }
        #expect(seen > 0, "a lit head is picked as its flower")

        drawing.setHighlight(nil, gain: Self.gain)
        drawing.camera = nil
        let isBack: Bool = try Lit.frame(host, size: size) == unset
        #expect(isBack, "nil restores the authored picture")
        Lit.expectLit(drawing, "camera")
        Lit.finish(host, "camera")
    }

    /// The flat scene of a failed drawing shows the controller's view after each camera event, without a highlight.
    @Test func fallbackDrawsWithTheControllersCamera() throws {
        let fixture: Fixture = try Self.inputFixture()
        let size: Int = Self.stillSize
        let look: BloomLook = try Lit.look()
        let cameras: [OrbitCamera] = try Self.orbitedCameras(fixture, edge: size)
        let last: OrbitCamera = try #require(cameras.last)

        // The references: the flat drawing itself with the authored view and with the camera after each event.
        let flat: PhaseGardenGeometryDrawing = PhaseGardenGeometryDrawing(snapshot: fixture.snapshot)
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let authored: StillImage = try Lit.frame(flatHost, size: size)
        var views: [StillImage] = []
        for camera in cameras {
            flat.camera = camera
            views.append(try Lit.frame(flatHost, size: size))
        }
        let orbited: StillImage = try #require(views.last)
        #expect(flat.failureReason == nil, "\(flat.failureReason ?? "")")
        Lit.finish(flatHost, "flat references")
        #expect(StillProbe.litPixels(orbited) > 0, "the flat scene is not empty")
        let isTurned: Bool = orbited != authored
        try #require(isTurned, "the flat scene follows the camera")

        // (a) The parts of the variant programs cannot be built: the lit scene falls back in the same view.
        for part in [BloomHighlightPart.slot(0), .flower(1)] {
            let broken: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
            let host: RenderHost = try RenderHost(scene: broken)
            broken.camera = last
            let lit: StillImage = try Lit.frame(host, size: size)
            Lit.expectLit(broken, "\(part): before the highlight")
            let isLit: Bool = lit != orbited
            #expect(isLit, "\(part): the lit scene is not the flat one")
            broken.failAfterBuildsForTesting = broken.partBuilds
            broken.setHighlight(part, gain: Self.gain)
            let fallen: Bool = try Lit.frame(host, size: size) == orbited
            #expect(broken.fallbackReason != nil, "\(part): a variant that cannot be built draws the flat scene")
            #expect(fallen, "\(part): in the controller's view and without a highlight")
            for (index, camera) in cameras.enumerated() {
                broken.camera = camera
                let isSame: Bool = try Lit.frame(host, size: size) == views[index]
                #expect(isSame, "\(part): the view after camera event \(index)")
            }
            broken.camera = nil
            let isAuthored: Bool = try Lit.frame(host, size: size) == authored
            #expect(isAuthored, "\(part): nil returns the authored view")
            Lit.finish(host, "\(part): broken variant")
        }

        // (b) A fallback that starts after the orbit has its camera too, and keeps it with a new tick.
        let late: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
        late.failSetupForTesting = true
        late.camera = last
        let lateHost: RenderHost = try RenderHost(scene: late)
        let isLate: Bool = try Lit.frame(lateHost, size: size) == orbited
        #expect(isLate, "a fallback started after the orbit")
        #expect(late.fallbackReason != nil, "the forced failure draws the flat scene")
        late.update(gusts: fixture.play.gusts, tick: 0)
        let isOther: Bool = try Lit.frame(lateHost, size: size) != orbited
        #expect(isOther, "tick 0 is another picture")
        late.update(gusts: fixture.play.gusts, tick: fixture.focus)
        let isKept: Bool = try Lit.frame(lateHost, size: size) == orbited
        #expect(isKept, "a new tick keeps the camera")
        Lit.finish(lateHost, "fallback after the orbit")

        // (c) With no camera set, the target's fallback is the picture of R03-G21-04, recorded on iOS 27.
        let tick: Int = PhaseGardenSceneCompiler.focusTick(fixture.level, gusts: fixture.entry.target)
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target(Self.inputID, tick: tick)
        let scene: PhaseGardenGeometryDrawing = PhaseGardenGeometryDrawing(snapshot: try shot.snapshot())
        let sceneHost: RenderHost = try RenderHost(scene: scene)
        let recorded: StillImage = try Lit.frame(sceneHost, size: size)
        Lit.finish(sceneHost, "flat target")
        let plain: PhaseGardenLitDrawing = try Lit.drawing(shot, look: look)
        plain.failSetupForTesting = true
        let plainHost: RenderHost = try RenderHost(scene: plain)
        let image: StillImage = try Lit.frame(plainHost, size: size)
        #expect(plain.fallbackReason != nil, "the forced failure draws the flat scene")
        let isRecorded: Bool = image == recorded
        #expect(isRecorded, "the flat drawing with its own camera")
        let hex: String = try StillProbe.record(image, id: Self.inputID, folder: nil)
        print("PROBE input-flat \(Self.inputID) \(UIDevice.current.systemVersion) sha256=\(hex)")
        if UIDevice.current.systemVersion.hasPrefix("27.") { #expect(hex == Self.flatDigest, "the stored flat still") }
        Lit.finish(plainHost, "fallback without a camera")
    }

    // MARK: - T-R03G2106-035 show and stills

    /// `show` does what the pacer answers: nothing, a cut with its highlight, or a frame of a step.
    @Test func showFollowsThePacer() throws {
        let fixture: Fixture = try Self.inputFixture()
        let look: BloomLook = try Lit.look()
        let length: Int = look.stepLength(variety: fixture.shot.variety)
        try #require((16...20).contains(length), "a step of \(length) frames")
        let gusts: GustLoop = try Self.edited(fixture, slot: 0, wind: 3)
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        // The reference is set by hand with the calls the contract names.
        let reference: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
        let referenceHost: RenderHost = try RenderHost(scene: reference)
        let settings: BloomInputSettings = .standard
        var pacer: TickPacer<BloomPictureContent> = try #require(
            TickPacer<BloomPictureContent>(turnRest: settings.turnRest, cutGap: settings.cutGap))

        // Frames 0 … 9 the start with flower 0 lit, then one tick back, then an edit with its slot chosen.
        let back: Int = fixture.focus - 1
        let start: TickState<BloomPictureContent> = Self.state(fixture, .flower(0))
        let earlier: TickState<BloomPictureContent> = Self.state(fixture, .flower(0), tick: back)
        let changed: TickState<BloomPictureContent> = Self.state(fixture, .slot(0), tick: back, gusts: gusts)
        let editFrame: Int = 10 + length + 1
        var cuts: Int = 0
        var steps: Int = 0
        var holds: Int = 0
        var last: StillImage?
        for frame in 0..<(editFrame + 16) {
            let wanted: TickState<BloomPictureContent> = frame < 10 ? start : (frame < editFrame ? earlier : changed)
            let picture: TickPicture<BloomPictureContent> = pacer.picture(at: frame, wanted: wanted,
                                                                          stepLength: length)
            let builds: Int = drawing.partBuilds
            drawing.show(picture)
            switch picture {
            case .hold:
                holds += 1
            case .cut(let state):
                cuts += 1
                reference.update(gusts: state.content.gusts, tick: state.tick)
                reference.setHighlight(state.content.part, gain: state.content.gain)
            case .step(let from, let to, let at, let of):
                steps += 1
                reference.setStep(from: from, to: to, frame: at, length: of)
            }
            #expect(drawing.drawnPresent == reference.drawnPresent, "frame \(frame): the present")
            let isDrawn: Bool = drawing.drawnSnapshot == reference.drawnSnapshot
                && drawing.drawnUpper == reference.drawnUpper
            #expect(isDrawn, "frame \(frame): the snapshots")
            #expect((drawing.drawnUpper != nil) == (drawing.drawnPresent.share != 0), "frame \(frame): the upper one")
            let image: StillImage = try Lit.frame(host, size: Self.pacedSize)
            let isEqual: Bool = try Lit.frame(referenceHost, size: Self.pacedSize) == image
            #expect(isEqual, "frame \(frame): the picture of the calls by hand")
            if case .hold = picture {
                let isHeld: Bool = image == last
                #expect(isHeld, "frame \(frame): hold keeps the picture")
                #expect(drawing.partBuilds == builds, "frame \(frame): and builds nothing")
            }
            last = image
        }
        print("PROBE input-show cuts=\(cuts) steps=\(steps) holds=\(holds) length=\(length)")
        #expect(cuts == 2, "the start and the edit")
        #expect(steps == length + 1, "one step with its last frame")
        #expect(holds > 10, "the rest is held")
        #expect(pacer.shown == changed, "the last wanted state is shown")
        #expect(drawing.drawnSnapshot.gusts == gusts, "with the edited loop")
        #expect(drawing.drawnPresent == BloomPresent(tick: back), "at rest")

        // A hold leaves even a highlight that was changed by hand.
        drawing.setHighlight(nil, gain: Self.gain)
        let dark: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let wasLit: Bool = dark != last
        #expect(wasLit, "the cut had set the highlight")
        drawing.show(.hold)
        let isDark: Bool = try Lit.frame(host, size: Self.pacedSize) == dark
        #expect(isDark, "hold sets nothing")
        Lit.expectLit(drawing, "show")
        Lit.expectLit(reference, "reference")
        Lit.finish(host, "show")
        Lit.finish(referenceHost, "reference")
    }

    /// A cut whose scene is refused leaves the picture and the highlight.
    @Test func refusedCutKeepsPictureAndHighlight() throws {
        let fixture: Fixture = try Self.inputFixture()
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: try Lit.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Lit.frame(host, size: Self.pacedSize)
        drawing.show(.cut(Self.state(fixture, .flower(0))))
        let before: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let isLit: Bool = before != plain
        #expect(isLit, "the first cut lights flower 0")

        // A tick beyond the horizon is refused by the scene cache.
        drawing.show(.cut(Self.state(fixture, .flower(1), tick: Self.lastTick + 1)))
        #expect(drawing.sceneReason != nil, "the cut is refused")
        #expect(drawing.drawnPresent == fixture.present, "the present stays")
        let isKept: Bool = drawing.drawnSnapshot == fixture.snapshot
        #expect(isKept, "the snapshot stays")
        let isSame: Bool = try Lit.frame(host, size: Self.pacedSize) == before
        #expect(isSame, "the picture and its highlight stay")

        drawing.show(.cut(Self.state(fixture, .flower(1))))
        #expect(drawing.sceneReason == nil, "a good cut clears the reason")
        let moved: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let isMoved: Bool = moved != before && moved != plain
        #expect(isMoved, "and lights flower 1")
        Lit.expectLit(drawing, "refused cut")
        Lit.finish(host, "refused cut")
    }

    /// A cut to another level changes neither picture nor highlight.
    @Test func cutToAnotherLevelChangesNothing() throws {
        let fixture: Fixture = try Self.inputFixture()
        let foreign: Fixture = try Self.fixture("pg-021")
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: try Lit.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.show(.cut(Self.state(fixture, .flower(0))))
        let before: StillImage = try Lit.frame(host, size: Self.pacedSize)
        // A loop this level would accept, but under another level's name, so only the name can refuse it.
        let gusts: GustLoop = try Self.edited(fixture, slot: 0, wind: 3)
        let disguised: BloomPictureContent = BloomPictureContent(levelID: foreign.level.id, gusts: gusts,
                                                                 part: .slot(0), gain: Self.gain)
        let pictures: [TickPicture<BloomPictureContent>] = [
            .cut(Self.state(foreign, nil)), .cut(TickState(content: disguised, tick: 1)),
        ]
        for (index, picture) in pictures.enumerated() {
            let builds: Int = drawing.partBuilds
            drawing.show(picture)
            #expect(drawing.drawnPresent == fixture.present, "case \(index): the present stays")
            let isKept: Bool = drawing.drawnSnapshot == fixture.snapshot
            #expect(isKept, "case \(index): the snapshot stays")
            #expect(drawing.sceneReason == nil, "case \(index): it is ignored, not refused")
            let isSame: Bool = try Lit.frame(host, size: Self.pacedSize) == before
            #expect(isSame, "case \(index): picture and highlight stay")
            #expect(drawing.partBuilds == builds, "case \(index): nothing is built")
        }
        // The same picture under the level's own name is drawn.
        drawing.show(.cut(Self.state(fixture, .slot(0), tick: 1, gusts: gusts)))
        let isShown: Bool = try Lit.frame(host, size: Self.pacedSize) != before
        #expect(isShown, "its own level is shown")
        #expect(drawing.drawnPresent == BloomPresent(tick: 1))
        Lit.expectLit(drawing, "another level")
        Lit.finish(host, "another level")
    }

    /// Reduce Motion switched on during a step shows the step's end at once and until it is switched off.
    @Test func reduceMotionMidStepShowsTheEnd() throws {
        let fixture: Fixture = try Self.inputFixture()
        let look: BloomLook = try Lit.look()
        let end: Int = fixture.focus - 1
        // The two rests, drawn by hand.
        let reference: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
        reference.setHighlight(.flower(0), gain: Self.gain)
        let referenceHost: RenderHost = try RenderHost(scene: reference)
        let first: StillImage = try Lit.frame(referenceHost, size: Self.pacedSize)
        reference.update(gusts: fixture.play.gusts, tick: end)
        let last: StillImage = try Lit.frame(referenceHost, size: Self.pacedSize)
        Lit.expectLit(reference, "rests")
        Lit.finish(referenceHost, "rests")

        let drawing: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.show(.cut(Self.state(fixture, .flower(0))))
        for frame in 0...9 { drawing.show(.step(from: fixture.focus, to: end, frame: frame, length: 18)) }
        #expect(drawing.drawnUpper != nil && drawing.drawnPresent.share > 0, "the step runs")
        let middle: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let isBetween: Bool = middle != first && middle != last
        #expect(isBetween, "its middle is neither rest")

        drawing.setReduceMotion(true)
        #expect(drawing.drawnPresent == BloomPresent(tick: end) && drawing.drawnUpper == nil, "the end at once")
        let isEnd: Bool = try Lit.frame(host, size: Self.pacedSize) == last
        #expect(isEnd, "the picture of the end, with its highlight")
        for frame in 10...18 {
            drawing.show(.step(from: fixture.focus, to: end, frame: frame, length: 18))
            let isStill: Bool = try Lit.frame(host, size: Self.pacedSize) == last
            #expect(isStill, "frame \(frame): the rest of the step moves nothing")
        }
        drawing.setReduceMotion(false)
        drawing.show(.step(from: end, to: fixture.focus, frame: 9, length: 18))
        #expect(drawing.drawnPresent.share > 0, "switched off, a step is a step again")
        Lit.expectLit(drawing, "Reduce Motion")
        Lit.finish(host, "Reduce Motion")
    }

    /// With step length 0, as the caller passes it while the flat scene draws, two changes lie at least 10 frames
    /// apart, even when the wanted tick changes at every frame.
    @Test func fallbackAnswersCutsOnly() throws {
        let fixture: Fixture = try Self.inputFixture()
        let look: BloomLook = try Lit.look()
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(fixture.shot, look: look)
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let settings: BloomInputSettings = .standard
        var pacer: TickPacer<BloomPictureContent> = try #require(
            TickPacer<BloomPictureContent>(turnRest: settings.turnRest, cutGap: settings.cutGap))
        var changes: [Int] = []
        var cuts: [Int] = []
        var last: StillImage?
        for frame in 0..<90 {
            let isFlat: Bool = drawing.fallbackReason != nil
            // The host sets the drawing up when it is made, so the caller knows of the fallback before the first frame.
            #expect(isFlat, "frame \(frame): the flat scene draws from the first frame on")
            let length: Int = isFlat ? 0 : look.stepLength(variety: fixture.shot.variety)
            let wanted: TickState<BloomPictureContent> = Self.state(fixture, nil, tick: fixture.focus - frame % 2)
            let picture: TickPicture<BloomPictureContent> = pacer.picture(at: frame, wanted: wanted,
                                                                          stepLength: length)
            if case .step = picture { Issue.record("frame \(frame): a step for the flat scene") }
            if case .cut = picture, frame > 0 { cuts.append(frame) }
            drawing.show(picture)
            let image: StillImage = try Lit.frame(host, size: Self.pacedSize)
            if let last, image != last { changes.append(frame) }
            last = image
        }
        print("PROBE input-fallback-cuts \(changes)")
        #expect(changes == cuts, "the flat picture changes on the cuts alone")
        #expect(changes.count >= 5, "and it does change: \(changes)")
        for (before, after) in zip(changes, changes.dropFirst()) {
            #expect(after - before >= settings.cutGap && settings.cutGap >= 10, "frames \(before) and \(after)")
        }
        Lit.finish(host, "fallback cuts")
    }

    /// A dial whose codes were refused is never highlighted; the rows still select and set its slots.
    @Test func uncodedDialDrawsNoHighlight() throws {
        let sound: Fixture = try Self.inputFixture()
        var parts: [BloomScenePart] = []
        for part in sound.snapshot.parts {
            guard part.kind == .loop else {
                parts.append(part)
                continue
            }
            let mesh: Mesh = PhaseGardenLitSafetyTests.withoutLastVertex(part.mesh)
            parts.append(BloomScenePart(kind: part.kind, index: part.index, mesh: mesh, records: part.records,
                                        role: part.role))
        }
        let damaged: BloomSceneSnapshot = PhaseGardenLitSafetyTests.copy(sound.snapshot, parts: parts)
        let drawing: PhaseGardenLitDrawing = try Lit.drawing(sound.shot, look: try Lit.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = Self.stillSize

        // With codes a slot is lit.
        let whole: StillImage = try Lit.frame(host, size: size)
        drawing.setHighlight(.slot(0), gain: Self.gain)
        let isLit: Bool = try Lit.frame(host, size: size) != whole
        #expect(isLit, "a coded dial shows its chosen slot")
        Lit.expectLit(drawing, "coded dial")
        drawing.setHighlight(nil, gain: Self.gain)

        // Without them none is, whatever slot and gain; a flower still is.
        drawing.useSnapshotForTesting(damaged)
        let plain: StillImage = try Lit.frame(host, size: size)
        let reason: String = drawing.codeReason ?? ""
        #expect(reason.contains("loop"), "the reason names the dial: \(reason)")
        for slot in 0..<sound.level.loop {
            drawing.setHighlight(.slot(slot), gain: BloomInputSettings.standard.contrastGain)
            let isDark: Bool = try Lit.frame(host, size: size) == plain
            #expect(isDark, "slot \(slot) of an uncoded dial is not lit")
        }
        drawing.setHighlight(.flower(0), gain: Self.gain)
        let isFlowerLit: Bool = try Lit.frame(host, size: size) != plain
        #expect(isFlowerLit, "a flower is lit as ever")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        Lit.finish(host, "uncoded dial")

        // The picture's dial only blocks; the rows and the selection work.
        let fixture: Fixture = Fixture(entry: sound.entry, snapshot: damaged)
        let dial: Range<Int> = PhaseGardenPicking.dialBase..<(PhaseGardenPicking.dialBase + 24)
        let named: [Int] = fixture.pickables.map(\.id)
        #expect(!named.contains { (id: Int) -> Bool in dial.contains(id) }, "no slot is picked in the picture")
        #expect(named.contains(PhaseGardenPicking.blockerID), "the dial blocks")
        let rig: Rig = Rig(fixture)
        let calls: Calls = Calls()
        try Pieces(of: Self.rows(rig, calls: calls)).press(row: 0, id: 3)
        #expect(rig.selection == Self.at(3, 3), "the slot row selects")
        try Pieces(of: Self.rows(rig, calls: calls)).press(row: 1, id: 0)
        #expect(rig.actions == [Self.edit(3, 0)], "the wind row sends one edit")
        #expect(calls.made == [.selectSlot(3), .setWind(0)], "one command each")
        rig.checkParity("rows over an uncoded dial")
    }

    /// The picture state the pure controller wants while a finger holds a scrub to the last tick with nothing
    /// selected.
    static func heldScrub(_ fixture: Fixture) throws -> TickState<BloomPictureContent> {
        let id: String = fixture.level.id
        let steps: Int = fixture.level.horizon - fixture.focus
        try #require(steps > 0, "\(id): the last tick is later than the first one shown")
        var pure: PhaseGardenInteraction = makePure(fixture)
        let start: Vec2 = try fieldPoint(fixture, camera: pure.camera).point
        for event in scrub(from: start, ticks: steps, t0: 1, release: false) {
            _ = pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: fixture.state, tick: 0)
        }
        #expect(pure.pending?.steps == steps, "\(id): the scrub is held")
        #expect(pure.wantedTick == fixture.level.horizon, "\(id): its tick")
        #expect(pure.selection == nil, "\(id): nothing is selected")
        return state(fixture, pure.selection?.part, tick: pure.wantedTick)
    }

    /// The nine input stills.
    @Test func selectionAndScrubStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.stillSize
        #expect(Self.gain == 0.2, "the gain of the stills")
        for item in Self.stillCases {
            let id: String = item.id
            let fixture: Fixture = try Self.fixture(id)
            let held: TickState<BloomPictureContent> = try Self.heldScrub(fixture)
            let made: (scene: EffectScene, drawing: PhaseGardenLitDrawing) = try Lit.finalScene(
                fixture.shot, look: try Lit.look())
            let host: RenderHost = try RenderHost(scene: made.scene)
            let plain: StillImage = try Lit.frame(host, size: size)
            made.drawing.show(.cut(Self.state(fixture, .slot(item.slot))))
            let slot: StillImage = try Lit.frame(host, size: size)
            made.drawing.show(.cut(Self.state(fixture, .flower(Self.stillFlower))))
            let flower: StillImage = try Lit.frame(host, size: size)
            #expect(made.drawing.drawnPresent == fixture.present, "\(id): the selections stand at the first tick")
            made.drawing.show(.cut(held))
            let scrub: StillImage = try Lit.frame(host, size: size)
            #expect(made.drawing.drawnPresent == BloomPresent(tick: fixture.level.horizon), "\(id): the last tick")
            Lit.expectLit(made.drawing, id)
            #expect(made.scene.lastError == nil, "\(id): \(String(describing: made.scene.lastError))")
            Lit.finish(host, "\(id) input stills")

            let isDistinct: Bool = slot != flower && scrub != plain
            #expect(isDistinct, "\(id): selection and tick show")
            for (kind, image) in [("slot", slot), ("flower", flower)] {
                let pixels: [Int] = Self.changedPixels(image, plain)
                try #require(!pixels.isEmpty, "\(id): the \(kind) shows")
                let high: Double = PixelStatistics.encodedLuminance(image.rgba, pixels: pixels)
                let low: Double = PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
                print("PROBE input-highlight \(id)-\(kind) rise=\(String(format: "%.4f", high - low)) "
                      + "pixels=\(pixels.count)")
                #expect(high > low, "\(id): the \(kind) is brighter")
            }
            for (kind, image) in [("slot", slot), ("flower", flower), ("scrub", scrub)] {
                let name: String = "\(id)-\(kind)"
                let hex: String = try StillProbe.publish(image, probe: "input-still", id: name, folder: folder)
                #expect(hex.count == 64, "\(name): a SHA-256 digest")
            }
        }
    }
}
#endif
