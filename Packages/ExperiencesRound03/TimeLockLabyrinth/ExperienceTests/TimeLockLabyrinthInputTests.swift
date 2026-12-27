// TimeLockLabyrinthInputTests — feature R03-G20-06 T-R03G2006-013, -030, -037 (agent H) (US1 … US5;
// FR-R03G2006-001, 002, 004, 006 … 010, 012; SC-R03G2006-003 … 006, 008; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §TimeLockLabyrinthExperience). The iOS side
// of the input, 18 tests, written from the contract:
//   - slotAndTickButtonSizes, pressesSendOneCommand, openIsToldByShapeAndWord: `TimeLockLabyrinthSlotStrip`. The strips
//     of the size test are built by hand, because the curriculum has no loop above 5. SwiftUI shows a test host no view
//     tree, so the shared strip and buttons are read out of the body by reflection (`Pieces`) and each button is
//     measured in the same rows (`MeasuredRows`), which must have exactly the size of the real view.
//   - touchesReachTheController, keysReachTheController, elementsAndTheirActions, objectOutsideTheViewHasNoElement,
//     cameraDragOffersResetView: `TimeLockLabyrinthInputView` on tl-041 (gates 011 and 111, loop 3, horizon 12, first
//     tick 8, nothing locked) in a 390 × 844 point view gives exactly the outputs of a pure
//     `TimeLockLabyrinthInteraction` fed the same events. Expected actions, selections and ticks are written by hand
//     from the stored level; the view of objectOutsideTheViewHasNoElement is a column of 320 × 1366 points. They draw
//     nothing. tl-021, whose gate 1 is locked, gives the lock text.
//     elementsOfEveryLevelAreLargeEnough does the frames of all 100 starts.
//   - pictureAndPickingShareTheCamera: 512 × 512 pixels, scale 1, lit drawing without a glow. The authored camera set
//     explicitly gives the bytes of nil; after an orbit the lit pixels of a gate's frame and dial that no other part
//     covers are picked as that gate through the same camera.
//   - fallbackDrawsWithTheControllersCamera: 256 × 256 pixels against `TimeLockLabyrinthGeometryDrawing`; a variant
//     program part that cannot be built starts the flat scene.
//   - showFollowsThePacer, refusedCutKeepsPictureAndHighlight, cutToAnotherLevelChangesNothing,
//     reduceMotionMidStepShowsTheEnd, fallbackAnswersCutsOnly: `show` against a second drawing set by hand, or against
//     the frames before.
//   - selectionSlotAndScrubStills: tl-001 (gate 0), tl-041 and tl-081 (gate 1) at their starts, authored camera, tier
//     0, beat 0, 256 × 256 pixels, scale 1, the glowing presentation: `-selection` (slot 0) and `-slot` (slot 1) at the
//     first tick with gain 0.16, `-scrub` (nothing selected, inside the step to the next tick). crowdedLevelPictures:
//     gate 0 of tl-098 and gate 1 of tl-082 beside their unselected frames, for the eye. Written only when
//     `VC_WRITE_STILLS` names a folder, the crowded ones into `look` below it; the digests are printed
//     (`PROBE input-still …`, `PROBE input-look …`), not asserted.
// The pointer scripts, the sampling, the accessibility probes, the output log and the still publishing are the shared
// kits, the lit fixture is `LabyrinthLitFixture`. A missing GL context throws and fails the test. Every host is
// destroyed with no leaked GPU object. No clock (the frames of a hosted view are awaited in a bounded number of
// run-loop turns), no random source. Simulator frames are never device evidence.
#if os(iOS)
import Foundation
import SwiftUI
import Testing
import TimeLockLabyrinthCore
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import TimeLockLabyrinthExperience
@testable import TimeLockLabyrinthScene
@testable import VisualCoreUI

@Suite(.serialized) @MainActor struct TimeLockLabyrinthInputTests {
    /// The outputs an input view delivered, in order.
    typealias OutputLog = SceneOutputLog<LabyrinthInteractionOutput>
    typealias Map = TimeLockLabyrinthInputMap

    /// The input view's size, points (a portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The level of the input-view tests with its first tick, its last tick and its start pattern per gate.
    static let inputID: String = "tl-041"
    static let firstTick: Int = 8
    static let lastTick: Int = 12
    static let startGates: [[Int]] = [[0, 1, 1], [1, 1, 1]]
    /// A level whose gate 1 is locked.
    static let lockedID: String = "tl-021"
    /// The least element and button edge, points, and the largest frame difference, points.
    static let touchTarget: Double = 44
    static let frameTolerance: Double = 0.5
    /// The edge margin of a sampled view point, points.
    static let margin: Double = 20
    /// The most triangle centroids tried per pickable.
    static let centroidLimit: Int = 600
    /// The moves of a synthetic drag.
    static let dragMoves: Int = 6
    /// The standard touch radius and points per tick.
    static let touchRadius: Double = LabyrinthInputSettings.standard.twist.touchRadius
    static let stepTravel: Double = LabyrinthInputSettings.standard.twist.stepTravel
    /// The width a panel leaves for the strip on a 390-point window, points.
    static let stripWidth: CGFloat = 366
    /// The four names of the history actions on a gate's element, in order.
    static let historyNames: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The fifteen key titles, in the order of the key table in `keysReachTheController`.
    static let keyTitles: [String] = [
        "Next gate", "Previous gate", "Next slot", "Previous slot", "Open or close chosen slot", "Later", "Earlier",
        "Last tick", "First tick", "Clear selection", "Undo", "Redo", "Restart level", "Check", "Reset view",
    ]

    /// One level at its start play and first tick, compiled at tier 0, with its pickables.
    struct Fixture {
        let entry: LabyrinthCurriculumEntry
        let play: TimeLockLabyrinthPlay
        let focus: Int
        let snapshot: LabyrinthSceneSnapshot
        let state: LabyrinthInputState
        let pickables: [Pickable]

        /// `entry` at its start.
        init(entry: LabyrinthCurriculumEntry) throws {
            let patterns: LabyrinthPatterns = entry.level.startPatterns
            let tick: Int = TimeLockLabyrinthSceneCompiler.focusTick(entry.level, patterns)
            self.entry = entry
            play = TimeLockLabyrinthPlay(level: entry.level)
            focus = tick
            snapshot = try TimeLockLabyrinthSceneCompiler.compile(entry.level, patterns: patterns, tick: tick, tier: 0)
            state = LabyrinthInputState(play: play, present: LabyrinthPresent(tick: tick))
            pickables = try TimeLockLabyrinthInputTests.pickables(
                LabyrinthDrawnScene(lower: snapshot, upper: nil), level: entry.level, present: state.present)
        }

        var level: TimeLockLabyrinthLevel { entry.level }
        var present: LabyrinthPresent { state.present }
        var scene: LabyrinthDrawnScene { LabyrinthDrawnScene(lower: snapshot, upper: nil) }
        /// The element id of each gate, then of the time (16).
        var elementIDs: [Int] { Array(0..<level.gateCount) + [16] }
        /// The readings of the start, from the texts of the contract.
        func gate(_ gate: Int) -> String { Map.gateValue(gate, level: level, patterns: play.patterns) }
        func time(_ tick: Int) -> String { Map.timeValue(tick, level: level, patterns: play.patterns) }
        func body(_ body: Int) -> String { Map.bodyValue(body, tick: focus, level: level, patterns: play.patterns) }
    }

    /// An input view over a fixture and a pure controller that is fed the same events.
    @MainActor
    final class Rig {
        let fixture: Fixture
        let viewport: Vec2
        let view: TimeLockLabyrinthInputView
        let log: OutputLog
        var pure: TimeLockLabyrinthInteraction
        var outputs: [LabyrinthInteractionOutput] = []

        init(_ fixture: Fixture, viewport: Vec2 = TimeLockLabyrinthInputTests.viewport) {
            self.fixture = fixture
            self.viewport = viewport
            view = TimeLockLabyrinthInputView()
            log = view.mountForTesting(viewport: viewport)
            view.update(level: fixture.level, scene: fixture.scene, present: fixture.present, play: fixture.play)
            pure = TimeLockLabyrinthInputTests.makePure(fixture, view: viewport)
        }

        func send(_ events: [PointerEvent]) {
            for event in events {
                view.send(event)
                outputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.scene, state: fixture.state,
                                           tick: 0))
            }
        }

        func time(now: Double) {
            view.time(now: now)
            if let timed: LabyrinthInteractionOutput = pure.deliveredTime(now: now) { outputs.append(timed) }
        }

        func perform(_ command: LabyrinthKeyCommand) {
            view.perform(command)
            outputs.append(pure.command(command, state: fixture.state, tick: 0))
        }

        func cancel() {
            view.cancelGesture()
            outputs.append(pure.cancel())
        }

        /// What the view's controller holds.
        var selection: LabyrinthSelection? { view.interaction?.selection }
        var wantedTick: Int? { view.interaction?.wantedTick }
        var pending: TickScrub? { view.interaction?.pending }
        var actions: [TimeLockLabyrinthAction] { TimeLockLabyrinthInputTests.actions(log.outputs) }
        var feedback: [LabyrinthFeedback] { TimeLockLabyrinthInputTests.feedback(log.outputs) }
        /// The feedback of the last output alone.
        var lastFeedback: [LabyrinthFeedback] { log.outputs.last?.feedback ?? [] }

        /// The view and the pure controller agree on every output, the selection, the tick, the scrub and the camera.
        func checkParity(_ label: String) {
            TimeLockLabyrinthInputTests.checkParity(label, view: view, log: log, pure: pure, outputs: outputs)
        }
    }

    /// A part these tests need is not drawn or not found.
    struct UnsuitableFixture: Error { let what: String }

    // MARK: - Helpers

    /// `id` at its start play and first tick.
    static func fixture(_ id: String) throws -> Fixture {
        for entry in try TimeLockLabyrinthCurriculum.load().entries where entry.level.id == id {
            return try Fixture(entry: entry)
        }
        throw UnsuitableFixture(what: id)
    }

    /// The level of the input-view tests, with the facts these tests state by hand.
    static func inputFixture() throws -> Fixture {
        let fixture: Fixture = try fixture(inputID)
        let level: TimeLockLabyrinthLevel = fixture.level
        guard level.gateCount == 2, level.loop == 3, level.horizon == lastTick, level.locked.isEmpty,
              level.sentinelCount == 1, fixture.focus == firstTick, fixture.play.patterns.gates == startGates else {
            throw UnsuitableFixture(what: "\(inputID) is not the stored level")
        }
        return fixture
    }

    /// The pickables of `scene` at `present`, as the contract cuts them for a pick.
    nonisolated static func pickables(_ scene: LabyrinthDrawnScene, level: TimeLockLabyrinthLevel,
                                      present: LabyrinthPresent) throws -> [Pickable] {
        let look: LabyrinthLook = try LabyrinthLookTable.standard.look(tier: scene.lower.tier)
        let states: LabyrinthStateUniforms = LabyrinthStateUniforms(lower: scene.lower, upper: scene.upper,
                                                                    level: level, present: present, look: look)
        return TimeLockLabyrinthPicking.pickables(
            resting: TimeLockLabyrinthPicking.restingPickables(scene.lower, level: level), snapshot: scene.lower,
            upper: scene.upper, level: level, states: states)
    }

    /// A fresh pure controller over `fixture`, framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture,
                         view: Vec2 = TimeLockLabyrinthInputTests.viewport) -> TimeLockLabyrinthInteraction {
        TimeLockLabyrinthInteraction(level: fixture.level, snapshot: fixture.snapshot, play: fixture.play,
                                     settings: .standard, aspect: view.x / view.y)
    }

    /// Gate `gate` with slot `slot` chosen, as an expected selection.
    static func at(_ gate: Int, _ slot: Int) -> LabyrinthSelection? { LabyrinthSelection(gate: gate, slot: slot) }

    /// The toggle of slot `slot` of gate `gate` at tick `tick`, by the ids of the rules.
    static func toggle(_ gate: Int, _ slot: Int, tick: Int = 0) -> TimeLockLabyrinthAction {
        .toggle(gate: "g\(gate)", slot: slot, tick: tick)
    }

    /// The actions and the feedback of `outputs`, in order.
    static func actions(_ outputs: [LabyrinthInteractionOutput]) -> [TimeLockLabyrinthAction] {
        var out: [TimeLockLabyrinthAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }
    static func feedback(_ outputs: [LabyrinthInteractionOutput]) -> [LabyrinthFeedback] {
        var out: [LabyrinthFeedback] = []
        for output in outputs { out.append(contentsOf: output.feedback) }
        return out
    }

    /// Whether `said` announces a text that holds `words`; no words are never announced.
    static func announces(_ said: [LabyrinthFeedback], _ words: String) -> Bool {
        guard !words.isEmpty else { return false }
        for item in said {
            if case .announce(let text) = item, text.contains(words) { return true }
        }
        return false
    }

    /// See `Rig.checkParity(_:)`.
    static func checkParity(_ label: String, view: TimeLockLabyrinthInputView, log: OutputLog,
                            pure: TimeLockLabyrinthInteraction, outputs: [LabyrinthInteractionOutput]) {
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
                     view: Vec2 = TimeLockLabyrinthInputTests.viewport) -> LabyrinthPick {
        TimeLockLabyrinthPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                      level: fixture.level, touchRadius: touchRadius)
    }

    /// The pickable ids of `control`, by the table of data-model.md: a gate is its hub, frame and pane.
    static func ids(of control: LabyrinthControl, level: TimeLockLabyrinthLevel) -> [Int] {
        typealias Picking = TimeLockLabyrinthPicking
        switch control {
        case .slot(let gate, let slot): return [Picking.dialBase + 16 * gate + slot]
        case .gate(let gate):
            return [Picking.dialBase + 16 * gate + level.loop, Picking.frameBase + gate, Picking.paneBase + gate]
        case .echo(let body, _): return [Picking.echoBase + body]
        case .rail: return [Picking.railID]
        case .traveler: return [Picking.travelerID]
        case .sentinel(let sentinel): return [Picking.sentinelBase + sentinel]
        }
    }

    /// A view point that is picked as `control`: the first projected triangle centroid of its pickables that is, or
    /// nil.
    static func point(of control: LabyrinthControl, _ fixture: Fixture, camera: OrbitCamera) -> Vec2? {
        let wanted: [Int] = ids(of: control, level: fixture.level)
        var worlds: [Vec3] = []
        for pickable in fixture.pickables where wanted.contains(pickable.id) {
            guard case .mesh(let mesh) = pickable.shape else { continue }
            worlds.append(contentsOf: PickableSampling.centroids(of: mesh, limit: centroidLimit))
        }
        return PickableSampling.point(
            among: worlds, viewport: viewport, margin: margin,
            project: { (world: Vec3) -> Vec2? in SceneTestGeometry.screen(world, camera, viewport) },
            accepts: { (point: Vec2) -> Bool in pick(fixture, point, camera: camera) == .control(control) })
    }

    /// The first of `controls` that a view point names, with that point.
    static func firstPoint(_ what: String, _ controls: [LabyrinthControl], _ fixture: Fixture,
                           camera: OrbitCamera) throws -> (control: LabyrinthControl, point: Vec2) {
        for control in controls {
            if let point: Vec2 = point(of: control, fixture, camera: camera) { return (control, point) }
        }
        throw UnsuitableFixture(what: "\(fixture.level.id): no view point picks a \(what)")
    }

    /// The echoes of every body at every tick but the shown one, the traveler's first.
    static func echoes(_ fixture: Fixture) -> [LabyrinthControl] {
        var controls: [LabyrinthControl] = []
        for body in 0...fixture.level.sentinelCount {
            for tick in 0...fixture.level.horizon where tick != fixture.focus {
                controls.append(.echo(body: body, tick: tick))
            }
        }
        return controls
    }

    /// Every slot of every gate.
    static func slots(_ fixture: Fixture) -> [LabyrinthControl] {
        var controls: [LabyrinthControl] = []
        for gate in 0..<fixture.level.gateCount {
            for slot in 0..<fixture.level.loop { controls.append(.slot(gate: gate, slot: slot)) }
        }
        return controls
    }

    /// Every gate.
    static func gates(_ fixture: Fixture) -> [LabyrinthControl] {
        (0..<fixture.level.gateCount).map { (gate: Int) -> LabyrinthControl in .gate(gate) }
    }

    /// A point of a 12 × 12 grid over `view` that picks nothing through `camera`.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = TimeLockLabyrinthInputTests.viewport) throws -> Vec2 {
        let found: Vec2? = PickableSampling.gridPoint(
            viewport: view, margin: margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                pick(fixture, point, camera: camera, view: view) == .none
            })
        return try #require(found, "\(fixture.level.id): a view point picks nothing")
    }

    /// The events of a drag from `start` over `ticks` tick steps along the screen's vertical: up is later.
    static func scrub(from start: Vec2, ticks: Int, t0: Double, release: Bool) -> [PointerEvent] {
        let end: Vec2 = Vec2(start.x, start.y - Double(ticks) * stepTravel)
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

    // MARK: - T-R03G2006-013 strip

    /// The shared pieces inside the strip's body, read by reflection.
    @MainActor
    struct Pieces {
        var strips: [PuzzleSlotStrip] = []
        var times: [PuzzleTimeStrip] = []
        var buttons: [PuzzlePanelButton] = []

        /// The pieces of `view`'s body.
        init(of view: TimeLockLabyrinthSlotStrip) { collect(view.body, depth: 0) }

        /// Walks stored values; a piece is not entered. The depth bound is far above the strip's nesting.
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

        /// Presses the button of slot `slot` once.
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

        /// What the time strip was told: its title, and whether an earlier and a later tick exist.
        func told() throws -> (title: String?, earlier: Bool, later: Bool) {
            guard times.count == 1 else { throw UnsuitableFixture(what: "\(times.count) time strips") }
            let mirror: Mirror = Mirror(reflecting: times[0])
            guard let title: Any = mirror.descendant("title"),
                  let earlier = mirror.descendant("hasEarlier") as? Bool,
                  let later = mirror.descendant("hasLater") as? Bool else {
                throw UnsuitableFixture(what: "the inputs of the time strip")
            }
            return (title as? String, earlier, later)
        }
    }

    /// The frames that a hosted view reported.
    @MainActor
    final class Frames { var named: [String: CGRect] = [:] }

    /// The rows of the real view made of its own pieces, every button measured. The cell and the arrangement of the
    /// slots are the shared strip's.
    struct MeasuredRows: View {
        @Environment(\.dynamicTypeSize) private var typeSize
        @ScaledMetric(relativeTo: .body) private var cell: CGFloat = PuzzleSlotGrid.smallestCell
        let title: String?
        let strip: PuzzleSlotStrip?
        let earlier: PuzzlePanelButton
        let later: PuzzlePanelButton
        let seen: Frames

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                if let strip { row(strip) }
                PuzzlePanelRow {
                    if let title { Text(title).fixedSize(horizontal: false, vertical: true) }
                    measured("Earlier", earlier)
                    measured("Later", later)
                }
            }
        }

        private func row(_ strip: PuzzleSlotStrip) -> some View {
            let stacks: Bool = PuzzlePanelRow<EmptyView>.stacks(at: typeSize)
            let grid: PuzzleSlotGrid = PuzzleSlotGrid(cell: cell)
            let layout: AnyLayout = PuzzleSlotStrip.arrangement(stacks: stacks, grid: grid)
            return layout {
                ForEach(strip.slots) { (slot: PuzzleSlot) in
                    measured("\(slot.id)", strip.button(slot, edge: grid.cell, stacks: stacks))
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

    /// A strip of `count` slots built by hand, with the longest name. Slot 1 is open, acts next and is chosen, so its
    /// button shows everything a button can show; the other odd slots are open too. No slots give no name.
    static func content(_ count: Int) -> LabyrinthStrip {
        var slots: [LabyrinthStripSlot] = []
        for slot in 0..<count {
            slots.append(LabyrinthStripSlot(slot: slot, isOpen: slot % 2 == 1, isNext: slot == 1,
                                            isChosen: slot == 1))
        }
        return LabyrinthStrip(title: count == 0 ? nil : "Gate 5, locked", slots: slots, hasEarlier: true,
                              hasLater: true)
    }

    /// The size `view` takes in the panel's width.
    static func size(of view: some View, at typeSize: DynamicTypeSize) -> CGSize {
        let host: UIHostingController = UIHostingController(rootView: view.dynamicTypeSize(typeSize))
        return host.sizeThatFits(in: CGSize(width: stripWidth, height: 4_000))
    }

    /// The frame of every button of `content` in the panel's width: the view's own pieces in `MeasuredRows`, which must
    /// take exactly the size of the real view.
    static func frames(of content: LabyrinthStrip, at typeSize: DynamicTypeSize) throws -> [String: CGRect] {
        let real: TimeLockLabyrinthSlotStrip = TimeLockLabyrinthSlotStrip(strip: content, identifier: "t",
                                                                          increaseContrast: false) { _ in }
        let pieces: Pieces = Pieces(of: real)
        try #require(pieces.strips.count == (content.slots.isEmpty ? 0 : 1), "one slot strip, or none without a gate")
        let shown: [PuzzleSlot] = pieces.strips.first?.slots ?? []
        #expect(shown.count == content.slots.count, "one button per slot")
        #expect(try pieces.told().title == content.title, "the gate's name")
        let seen: Frames = Frames()
        let copy: MeasuredRows = MeasuredRows(title: content.title, strip: pieces.strips.first,
                                              earlier: try pieces.button("Earlier"),
                                              later: try pieces.button("Later"), seen: seen)
        let own: CGSize = size(of: copy, at: typeSize)
        let whole: CGSize = size(of: real, at: typeSize)
        #expect(abs(own.width - whole.width) <= 0.01, "the measured rows are the view's: \(own) and \(whole)")
        #expect(abs(own.height - whole.height) <= 0.01, "the measured rows are the view's: \(own) and \(whole)")
        #expect(whole.width <= stripWidth + 0.01, "the strip fits the panel: \(whole.width)")

        let host: UIHostingController = UIHostingController(rootView: copy.dynamicTypeSize(typeSize))
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: stripWidth, height: 2_000))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        host.view.layoutIfNeeded()
        // The reports arrive after the layout, on a later turn of the run loop: a bounded number of turns.
        let count: Int = content.slots.count + 2
        for _ in 0..<100 where seen.named.count < count { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
        guard seen.named.count == count else { throw UnsuitableFixture(what: "frames of \(seen.named.keys.sorted())") }
        return seen.named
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

    /// Every slot button and both tick buttons are large enough for a finger, for every loop length.
    @Test func slotAndTickButtonSizes() throws {
        for count in [0] + Array(2...8) {
            let label: String = "\(count) slots"
            let named: [String: CGRect] = try Self.frames(of: Self.content(count), at: .large)
            Self.checkButtons(named, label)
            let earlier: CGRect = try #require(named["Earlier"])
            let later: CGRect = try #require(named["Later"])
            #expect(later.minX >= earlier.maxX - 0.01, "\(label): Later stands beside Earlier")
            #expect(abs(later.minY - earlier.minY) <= 0.01, "\(label): in one row")
            var tops: Set<CGFloat> = []
            var right: CGFloat = 0
            for slot in 0..<count {
                let frame: CGRect = try #require(named["\(slot)"])
                tops.insert(frame.minY)
                #expect(frame.minX >= right - 0.01, "\(label): slot \(slot) stands right of the one before")
                #expect(earlier.minY >= frame.maxY, "\(label): the tick buttons stand below the slots")
                right = frame.maxX
            }
            #expect(tops.count == min(count, 1), "\(label): one row")
            print("PROBE input-strip slots=\(count) slot=\(named["0"]?.size ?? .zero) earlier=\(earlier.size) "
                  + "later=\(later.size)")
        }

        // One column at an accessibility size, in the order slots, "Earlier", "Later".
        let named: [String: CGRect] = try Self.frames(of: Self.content(8), at: .accessibility2)
        Self.checkButtons(named, "one column")
        var order: [String] = []
        for slot in 0..<8 { order.append("\(slot)") }
        order += ["Earlier", "Later"]
        let left: CGFloat = try #require(named["0"]).minX
        var bottom: CGFloat = -.infinity
        for name in order {
            let frame: CGRect = try #require(named[name])
            #expect(frame.minY >= bottom - 0.01, "\(name) stands below the button before it")
            #expect(abs(frame.minX - left) <= 0.01, "\(name): one leading edge")
            bottom = frame.maxY
        }
    }

    /// The commands a strip sent, in order.
    @MainActor
    final class Calls { var made: [LabyrinthKeyCommand] = [] }

    /// The strip over `rig` as a panel shows it now: every press goes through the input view's `perform(_:)`.
    static func strip(_ rig: Rig, calls: Calls, increaseContrast: Bool = false) -> TimeLockLabyrinthSlotStrip {
        let content: LabyrinthStrip = Map.strip(level: rig.fixture.level, play: rig.fixture.play,
                                                selection: rig.selection, wantedTick: rig.wantedTick ?? 0)
        return TimeLockLabyrinthSlotStrip(strip: content, identifier: "time-lock-labyrinth.slots",
                                          increaseContrast: increaseContrast) { (command: LabyrinthKeyCommand) in
            calls.made.append(command)
            rig.perform(command)
        }
    }

    /// Every button sends one command through `perform(_:)`; the tick buttons stay without a gate.
    @Test func pressesSendOneCommand() throws {
        let fixture: Fixture = try Self.inputFixture()
        let name: String = "time-lock-labyrinth.slots"

        // Without a selected gate: no slots and no name, but the tick buttons.
        let bare: Rig = Rig(fixture)
        let ticks: Calls = Calls()
        let open: Pieces = Pieces(of: Self.strip(bare, calls: ticks))
        #expect(open.strips.isEmpty, "no slots without a gate")
        #expect(try open.told().title == nil, "and no name")
        #expect(open.buttons.map(\.identifier) == [name + ".earlier", name + ".later"], "the tick buttons")
        #expect(ticks.made.isEmpty && bare.log.outputs.isEmpty, "nothing is sent before a press")
        try open.press("Earlier")
        #expect(ticks.made == [.moveTick(-1)], "one command")
        #expect(bare.wantedTick == Self.firstTick - 1, "Earlier is one tick back")
        try open.press("Later")
        #expect(ticks.made == [.moveTick(-1), .moveTick(1)], "one command each")
        #expect(bare.wantedTick == Self.firstTick, "Later is one tick on")
        #expect(bare.actions.isEmpty && bare.selection == nil, "the tick buttons send no action and select nothing")
        bare.checkParity("tick buttons")

        // The ends of time disable their button.
        for (command, hasEarlier, hasLater) in [(LabyrinthKeyCommand.firstTick, false, true), (.lastTick, true, false),
                                                (.moveTick(-1), true, true)] {
            bare.perform(command)
            let told: (title: String?, earlier: Bool, later: Bool) = try Pieces(
                of: Self.strip(bare, calls: ticks)).told()
            #expect(told.earlier == hasEarlier && told.later == hasLater, "\(command): the neighbours of the tick")
        }

        // With a gate: its name, its identifiers, and one toggle per press.
        for gate in 0..<fixture.level.gateCount {
            for slot in 0..<fixture.level.loop {
                let label: String = "gate \(gate), slot \(slot)"
                let rig: Rig = Rig(fixture)
                let calls: Calls = Calls()
                for _ in 0...gate { rig.perform(.nextGate) }
                let pieces: Pieces = Pieces(of: Self.strip(rig, calls: calls))
                let shown: PuzzleSlotStrip = try pieces.strip()
                #expect(try pieces.told().title == "Gate \(gate)", "\(label): the gate's name")
                #expect(shown.identifier == name, "\(label): the strip's identifier")
                #expect(shown.slots.map(\.id) == Array(0..<fixture.level.loop), "\(label): one button per slot")
                #expect(shown.button(shown.slots[slot], edge: 44, stacks: false).identifier == name + ".slot-\(slot)")
                try pieces.press(slot: slot)
                #expect(calls.made == [.toggleSlot(slot)], "\(label): one command")
                #expect(rig.actions == [Self.toggle(gate, slot)], "\(label): one toggle")
                #expect(rig.selection == Self.at(gate, slot), "\(label): chosen")
                try pieces.press("Earlier")
                #expect(calls.made == [.toggleSlot(slot), .moveTick(-1)], "\(label): the tick buttons stay")
                #expect(rig.actions.count == 1 && rig.selection == Self.at(gate, slot), "\(label): Earlier only looks")
                rig.checkParity(label)
            }
        }

        // The slots of a locked gate can be pressed: the press is answered, and nothing is sent.
        let locked: Fixture = try Self.fixture(Self.lockedID)
        try #require(locked.level.locked == [1], "gate 1 of \(Self.lockedID) is locked")
        let rig: Rig = Rig(locked)
        let calls: Calls = Calls()
        rig.perform(.previousGate)
        let pieces: Pieces = Pieces(of: Self.strip(rig, calls: calls))
        #expect(try pieces.told().title == "Gate 1, locked", "the name says that it is locked")
        try pieces.press(slot: 2)
        #expect(calls.made == [.toggleSlot(2)], "one command")
        #expect(rig.actions.isEmpty, "a locked gate sends nothing")
        #expect(rig.lastFeedback == [.cue(.lockGate), .announce("Gate 1 is locked")], "cue and text")
        rig.checkParity("locked gate")
    }

    /// The bytes of the strip drawn on white at scale 2.
    static func picture(_ strip: LabyrinthStrip, increaseContrast: Bool) throws -> Data {
        let view: some View = TimeLockLabyrinthSlotStrip(strip: strip, identifier: "t",
                                                         increaseContrast: increaseContrast) { _ in }
            .frame(width: stripWidth).background(Color.white).environment(\.colorScheme, .light)
        return try bytes(of: view)
    }

    /// The pixels of `view` at scale 2, eight bits per channel and without row padding.
    static func bytes(of view: some View) throws -> Data {
        let renderer: ImageRenderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image: CGImage = try #require(renderer.cgImage, "the view is drawn")
        let row: Int = image.width * 4
        var pixels: Data = Data(count: row * image.height)
        let isDrawn: Bool = pixels.withUnsafeMutableBytes { (raw: UnsafeMutableRawBufferPointer) -> Bool in
            guard let context: CGContext = CGContext(
                data: raw.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: row,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
                return false
            }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        try #require(isDrawn, "a bitmap of its pixels")
        return pixels
    }

    /// Whether two drawings differ to the eye: another size, or a channel more than 8 of 255 apart. Two drawings of one
    /// view may differ by 1, because the renderer rounds its first ones differently.
    static func differ(_ a: Data, _ b: Data) -> Bool {
        guard a.count == b.count else { return true }
        for (one, other) in zip(a, b) where abs(Int(one) - Int(other)) > 8 { return true }
        return false
    }

    /// The bytes of the shared strip with one button in the accent-free look of `isOn`, all words left out.
    static func face(isOn: Bool) throws -> Data {
        let slot: PuzzleSlot = PuzzleSlot(id: 0, title: "0", state: "", isOn: isOn, isMarked: false, isFocused: false,
                                          label: "", value: "")
        let view: some View = PuzzleSlotStrip(slots: [slot], identifier: "t") { _ in }
            .grayscale(1).background(Color.white).environment(\.colorScheme, .light)
        return try bytes(of: view)
    }

    /// The labels of the accessibility elements that a hosted view exposes, in order; empty without a tree.
    static func exposedLabels(of view: some View) -> [String] {
        let host: UIHostingController = UIHostingController(rootView: view)
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: stripWidth, height: 400))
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

    /// Open and closed differ in word and shape; an open slot is outlined under Increase Contrast.
    @Test func openIsToldByShapeAndWord() throws {
        let fixture: Fixture = try Self.inputFixture()
        // Gate 0 is closed in slot 0 and open in 1 and 2; at tick 8 slot 2 acts next, slot 0 is chosen.
        let rig: Rig = Rig(fixture)
        rig.perform(.nextGate)
        let shown: [PuzzleSlot] = try Pieces(of: Self.strip(rig, calls: Calls())).strip().slots
        try #require(shown.count == 3, "three slots")
        let values: [String] = ["closed", "open", "open, next"]
        for slot in 0..<3 {
            let button: PuzzleSlot = shown[slot]
            #expect(button.title == "\(slot)" && button.label == "Slot \(slot)", "slot \(slot)")
            #expect(button.isOn == (slot != 0), "slot \(slot): the bar is tall and filled for an open slot")
            #expect(button.state == (slot == 0 ? "closed" : "open"), "slot \(slot): \(button.state)")
            #expect(button.value == values[slot], "slot \(slot): \(button.value)")
            #expect(button.isMarked == (slot == 2) && button.isFocused == (slot == 0), "slot \(slot): next and chosen")
        }
        // The shape alone tells them apart, without a colour and without the word.
        #expect(Self.differ(try Self.face(isOn: true), try Self.face(isOn: false)), "open and closed have two shapes")

        // Increase Contrast outlines the open slots, and only those.
        for contrast in [false, true] {
            let pieces: Pieces = Pieces(of: Self.strip(rig, calls: Calls(), increaseContrast: contrast))
            #expect(try pieces.strip().isOutlined == contrast, "the outline follows Increase Contrast")
        }
        let mixed: LabyrinthStrip = Self.content(3)
        var closed: [LabyrinthStripSlot] = []
        for slot in mixed.slots {
            closed.append(LabyrinthStripSlot(slot: slot.slot, isOpen: false, isNext: slot.isNext,
                                             isChosen: slot.isChosen))
        }
        let shut: LabyrinthStrip = LabyrinthStrip(title: mixed.title, slots: closed, hasEarlier: true, hasLater: true)
        let calm: Data = try Self.picture(mixed, increaseContrast: false)
        #expect(!Self.differ(try Self.picture(mixed, increaseContrast: false), calm), "the drawing repeats")
        #expect(Self.differ(try Self.picture(mixed, increaseContrast: true), calm), "an open slot is outlined")
        let plain: Data = try Self.picture(shut, increaseContrast: false)
        #expect(Self.differ(plain, calm), "closing a slot shows")
        #expect(!Self.differ(try Self.picture(shut, increaseContrast: true), plain), "closed slots stay as they are")

        // Bar, mark and frame add no accessibility element. SwiftUI builds its accessibility tree only while an
        // assistive client runs, so a test host may expose none; the line says which case ran.
        let labels: [String] = Self.exposedLabels(of: TimeLockLabyrinthSlotStrip(strip: mixed, identifier: "t",
                                                                                 increaseContrast: true) { _ in })
        print("PROBE input-exposed-labels \(labels.count)")
        if !labels.isEmpty {
            #expect(labels == ["Slot 0", "Slot 1", "Slot 2", "Gate 5, locked", "Earlier", "Later"], "\(labels)")
        }
    }

    // MARK: - T-R03G2006-030 view, camera and elements

    /// The touches of the view are the events of the controller; a tap reads, a drag from an echo or the rail scrubs.
    @Test func touchesReachTheController() throws {
        let fixture: Fixture = try Self.inputFixture()
        let camera: OrbitCamera = Self.makePure(fixture).camera
        let kinds: [(name: String, controls: [LabyrinthControl])] = [
            ("slot", Self.slots(fixture)), ("gate", Self.gates(fixture)), ("echo", Self.echoes(fixture)),
            ("traveler", [.traveler]), ("sentinel", [.sentinel(0)]), ("rail", [.rail]),
        ]

        // A tap on each kind of part selects or reads it; it sends nothing.
        for kind in kinds {
            let found: (control: LabyrinthControl, point: Vec2) = try Self.firstPoint(kind.name, kind.controls, fixture,
                                                                                      camera: camera)
            var want: LabyrinthSelection?
            var tick: Int = Self.firstTick
            let words: String
            switch found.control {
            case .slot(let gate, let slot): (want, words) = (Self.at(gate, slot), fixture.gate(gate))
            case .gate(let gate): (want, words) = (Self.at(gate, 0), fixture.gate(gate))
            case .echo(_, let shown): (tick, words) = (shown, fixture.time(shown))
            case .rail: words = fixture.time(Self.firstTick)
            case .traveler: words = fixture.body(0)
            case .sentinel(let sentinel): words = fixture.body(1 + sentinel)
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

        try Self.checkOnePick(fixture, camera: camera)

        // A tap on an echo keeps the selection; a tap on nothing clears it, silently.
        let again: Rig = Rig(fixture)
        again.perform(.nextGate)
        let echo: (control: LabyrinthControl, point: Vec2) = try Self.firstPoint("echo", Self.echoes(fixture), fixture,
                                                                                 camera: camera)
        guard case .echo(_, let shown) = echo.control else { throw UnsuitableFixture(what: "an echo") }
        again.send(ScenePointerScript.tap(at: echo.point, t0: 5))
        again.time(now: 7)
        #expect(again.wantedTick == shown, "the echo's tick")
        #expect(again.selection == Self.at(0, 0), "the echo keeps the selection")
        let before: Int = again.feedback.count
        again.send(ScenePointerScript.tap(at: try Self.emptyPoint(fixture, camera: camera), t0: 10))
        again.time(now: 12)
        #expect(again.selection == nil, "a tap on nothing clears the selection")
        #expect(again.wantedTick == shown, "and keeps the tick")
        #expect(again.feedback.count == before, "and says nothing")
        #expect(again.actions.isEmpty, "looking sends nothing")
        again.checkParity("taps in a row")

        try Self.checkScrubs(fixture, from: echo.point)
        try Self.checkScrubs(fixture, from: try Self.firstPoint("rail", [.rail], fixture, camera: camera).point)
        try Self.checkHandBack(fixture)
    }

    /// The path of real touches: one finger down is one event, one output and one pick on the picture of that moment. A
    /// picture handed over before the lift, in which something else lies under the finger, changes nothing.
    static func checkOnePick(_ fixture: Fixture, camera: OrbitCamera) throws {
        let point: Vec2 = try firstPoint("traveler", [.traveler], fixture, camera: camera).point
        let present: LabyrinthPresent = LabyrinthPresent(tick: 0)
        let other: LabyrinthDrawnScene = LabyrinthDrawnScene(
            lower: try TimeLockLabyrinthSceneCompiler.compile(fixture.level, patterns: fixture.play.patterns, tick: 0,
                                                              tier: 0), upper: nil)
        let later: LabyrinthPick = TimeLockLabyrinthPicking.pick(
            at: point, viewport: viewport, camera: camera,
            pickables: try pickables(other, level: fixture.level, present: present), level: fixture.level,
            touchRadius: touchRadius)
        try #require(later != .control(.traveler), "at tick 0 the traveler is elsewhere")

        let real: Rig = Rig(fixture)
        let finger: NSObject = NSObject()
        let place: CGPoint = CGPoint(x: point.x, y: point.y)
        let phases: [(phase: PointerPhase, time: Double)] = [(.began, 1), (.ended, 1.05)]
        for (index, step) in phases.enumerated() {
            real.view.forward(step.phase, locations: [place], timestamps: [step.time], keys: [ObjectIdentifier(finger)])
            #expect(real.log.outputs.count == index + 1, "one output per touch event")
            #expect(real.view.touchCount == 1 - index, "one live touch while it is down")
            if index == 0 {
                real.view.update(level: fixture.level, scene: other, present: present, play: fixture.play)
                #expect(real.view.touchCount == 1, "a new picture keeps the touch")
            }
        }
        #expect(Self.announces(real.feedback, fixture.body(0)), "the traveler of the touch-down is read out")
        #expect(real.selection == nil && real.wantedTick == firstTick, "and nothing else happens")
        #expect(real.actions.isEmpty, "and nothing is sent")
    }

    /// How a scrub ends.
    enum ScrubEnd: String, CaseIterable { case release, cancel, secondFinger, command }

    /// A drag shows its ticks at once, up for later, sends no action, and stays or returns.
    static func checkScrubs(_ fixture: Fixture, from start: Vec2) throws {
        for end in ScrubEnd.allCases {
            for ticks in [2, -3] {
                let label: String = "scrub by \(ticks) from \(start), \(end.rawValue)"
                let rig: Rig = Rig(fixture)
                let events: [PointerEvent] = scrub(from: start, ticks: ticks, t0: 1, release: true)
                rig.send(Array(events.dropLast()))
                let held: TickScrub = try #require(rig.pending, "\(label): a scrub is pending")
                #expect(held.start == firstTick, "\(label): it began on the shown tick")
                #expect(held.steps == ticks, "\(label): 24 points are one tick")
                #expect(rig.wantedTick == firstTick + ticks, "\(label): the wanted tick follows at once")
                var tick: Int = firstTick
                var selection: LabyrinthSelection?
                switch end {
                case .release:
                    tick = firstTick + ticks
                case .cancel:
                    rig.cancel()
                case .secondFinger:
                    rig.send([PointerEvent(id: 2, phase: .began, location: Vec2(start.x + 60, start.y),
                                           timestamp: 1.2)])
                case .command:
                    rig.perform(.nextGate)
                    selection = at(0, 0)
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
    }

    /// The handed-back play, scene and present keep the selection and renew the elements; another level starts anew.
    static func checkHandBack(_ fixture: Fixture) throws {
        let rig: Rig = Rig(fixture)
        let view: TimeLockLabyrinthInputView = rig.view
        view.perform(.nextGate)
        view.perform(.toggleSlot(0))
        #expect(rig.actions == [toggle(0, 0)], "the edit is sent")
        let old: String = SceneAccessibilityProbe.elements(of: view)[0]?.accessibilityValue ?? ""
        #expect(old.contains(fixture.gate(0)), "the element reads the old pattern: \(old)")
        var play: TimeLockLabyrinthPlay = fixture.play
        if case .failure(let rejection) = play.apply(toggle(0, 0)) { throw rejection }
        try #require(play.patterns.gates == [[1, 1, 1], [1, 1, 1]], "slot 0 of gate 0 is open now")
        let next: LabyrinthSceneSnapshot = try TimeLockLabyrinthSceneCompiler.compile(
            fixture.level, patterns: play.patterns, tick: fixture.focus, tier: 0)
        view.update(level: fixture.level, scene: LabyrinthDrawnScene(lower: next, upper: nil), present: fixture.present,
                    play: play, tick: 7)
        #expect(view.tick == 7, "the caller's tick")
        #expect(view.interaction?.selection == at(0, 0), "the selection stays")
        #expect(view.interaction?.wantedTick == firstTick, "the wanted tick stays")
        let new: String = SceneAccessibilityProbe.elements(of: view)[0]?.accessibilityValue ?? ""
        let reading: String = Map.gateValue(0, level: fixture.level, patterns: play.patterns)
        #expect(new != old && !reading.isEmpty && new.contains(reading), "the element reads the new pattern: \(new)")
        view.perform(.undo)
        #expect(rig.actions.last == .undo(tick: 7), "the next action has the caller's tick")

        // The drawn step: tick 7 at rest, then half a step on with the scene after it handed over. The frames are those
        // of the drawn parts; a pane never leaves its gate's box, so no step of the curriculum moves one.
        let lower: LabyrinthSceneSnapshot = try TimeLockLabyrinthSceneCompiler.compile(
            fixture.level, patterns: play.patterns, tick: firstTick - 1, tier: 0)
        let blend: TickBlend = try #require(TickBlend(from: firstTick - 1, to: firstTick, frame: 9, length: 18))
        for present in [LabyrinthPresent(tick: firstTick - 1), LabyrinthPresent(blend: blend)] {
            let scene: LabyrinthDrawnScene = LabyrinthDrawnScene(lower: lower, upper: present.share == 0 ? nil : next)
            view.update(level: fixture.level, scene: scene, present: present, play: play)
            #expect(view.tick == play.tick ?? 0, "without a tick the play's own")
            let isHandedOn: Bool = view.state == LabyrinthInputState(play: play, present: present)
                && view.snapshot?.lower == lower && view.snapshot?.upper == scene.upper
            #expect(isHandedOn, "share \(present.share): the picture of the next touch")
            let want: [Pickable] = TimeLockLabyrinthPicking.elementPickables(
                try pickables(scene, level: fixture.level, present: present), level: fixture.level)
            let isFramed: Bool = view.framing == want
            #expect(isFramed && !want.isEmpty, "share \(present.share): the frames of the drawn parts")
        }

        // Another level has its own controller and forgets the finger that is still down.
        let finger: NSObject = NSObject()
        view.forward(.began, locations: [CGPoint(x: 200, y: 400)], timestamps: [9], keys: [ObjectIdentifier(finger)])
        #expect(view.touchCount == 1, "a finger is down")
        let other: Fixture = try Self.fixture("tl-001")
        view.update(level: other.level, scene: other.scene, present: other.present, play: other.play)
        #expect(view.touchCount == 0, "the touch is forgotten")
        #expect(view.level == other.level, "the new level")
        #expect(view.interaction?.level == other.level, "and its own controller")
        #expect(view.interaction?.selection == nil, "with nothing selected")
        #expect(view.interaction?.wantedTick == other.focus && other.focus == 4, "at its own first tick")
        #expect(view.elementIDs == other.elementIDs, "and its own elements")
        let own: [Pickable] = TimeLockLabyrinthPicking.elementPickables(other.pickables, level: other.level)
        let isReframed: Bool = view.framing == own
        #expect(isReframed && !own.isEmpty, "in its own frames")
    }

    /// The fifteen keys, each one command.
    @Test func keysReachTheController() throws {
        let fixture: Fixture = try Self.inputFixture()
        let rig: Rig = Rig(fixture)
        let view: TimeLockLabyrinthInputView = rig.view
        #expect(view.accessibilityIdentifier == "time-lock-labyrinth-input")
        #expect(view.tick == 0, "the tick before the first action")

        // The table: fifteen keys, each with its title.
        let keys: [UIKeyCommand] = view.keyCommands ?? []
        let bindings: [SceneKeyBinding<LabyrinthKeyCommand>] = Map.bindings
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), (UIKeyCommand.inputUpArrow, []), (UIKeyCommand.inputDownArrow, []),
            ("\r", []), (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []),
            (UIKeyCommand.inputRightArrow, .shift), (UIKeyCommand.inputLeftArrow, .shift),
            (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand), ("r", .command), (" ", []),
            ("0", []),
        ]
        var names: Set<String> = []
        var titles: [String] = []
        for key in keys {
            names.insert(SceneAccessibilityProbe.keyName(key.input ?? "", key.modifierFlags))
            titles.append(key.title)
        }
        #expect(table.count == 15, "fifteen rows")
        #expect(keys.count == table.count, "one key command per row")
        #expect(names == SceneAccessibilityProbe.keyNames(table), "the key table")
        #expect(titles.sorted() == Self.keyTitles.sorted(), "the key titles")
        for (index, row) in table.enumerated() {
            let name: String = SceneAccessibilityProbe.keyName(row.0, row.1)
            let key: UIKeyCommand? = keys.first { (one: UIKeyCommand) -> Bool in
                SceneAccessibilityProbe.keyName(one.input ?? "", one.modifierFlags) == name
            }
            #expect(key?.title == Self.keyTitles[index], "\(name): \(key?.title ?? "none")")
        }
        #expect(TimeLockLabyrinthInputView.title(.toggleSlot(2)) == "Open or close slot 2", "a named slot")

        // Every command through its own key, with the selection and the tick expected after it, by hand.
        let none: LabyrinthSelection? = nil
        let steps: [(command: LabyrinthKeyCommand, selection: LabyrinthSelection?, tick: Int)] = [
            (.moveSlot(1), none, 8), (.moveSlot(-1), none, 8), (.toggleChosen, none, 8),
            (.nextGate, Self.at(0, 0), 8), (.moveSlot(1), Self.at(0, 1), 8), (.toggleChosen, Self.at(0, 1), 8),
            (.moveSlot(-1), Self.at(0, 0), 8), (.moveSlot(-1), Self.at(0, 2), 8), (.toggleChosen, Self.at(0, 2), 8),
            (.moveSlot(1), Self.at(0, 0), 8), (.nextGate, Self.at(1, 0), 8), (.toggleChosen, Self.at(1, 0), 8),
            (.nextGate, Self.at(0, 0), 8), (.previousGate, Self.at(1, 0), 8), (.previousGate, Self.at(0, 0), 8),
            (.clearSelection, none, 8), (.previousGate, Self.at(1, 0), 8), (.moveTick(1), Self.at(1, 0), 9),
            (.moveTick(-1), Self.at(1, 0), 8), (.firstTick, Self.at(1, 0), 0), (.moveTick(-1), Self.at(1, 0), 0),
            (.moveTick(1), Self.at(1, 0), 1), (.lastTick, Self.at(1, 0), 12), (.moveTick(1), Self.at(1, 0), 12),
            (.clearSelection, none, 12), (.undo, none, 12), (.redo, none, 12), (.restart, none, 12),
            (.check, none, 12), (.resetView, none, 12),
        ]
        var used: Set<String> = []
        for (index, step) in steps.enumerated() {
            let label: String = "step \(index) \(step.command)"
            let key: UIKeyCommand = try #require(
                SceneAccessibilityProbe.key(for: step.command, in: keys, bindings: bindings), "\(label): no key")
            #expect(key.title == TimeLockLabyrinthInputView.title(step.command), "\(label): title")
            used.insert(key.title)
            // The press itself: the view's own key action, once on the view and once on the pure controller.
            view.handleKeyCommand(key)
            rig.outputs.append(rig.pure.command(step.command, state: fixture.state, tick: 0))
            #expect(rig.log.outputs.count == index + 1, "\(label): one key press, one command")
            #expect(rig.selection == step.selection, "\(label): the selection")
            #expect(rig.log.outputs.last?.selection == step.selection, "\(label): the selection of the output")
            #expect(rig.wantedTick == step.tick, "\(label): the tick")
        }
        #expect(used == Set(Self.keyTitles), "every key was used")

        // Three toggles and the four history actions; nothing else.
        let wanted: [TimeLockLabyrinthAction] = [
            Self.toggle(0, 1), Self.toggle(0, 2), Self.toggle(1, 0), .undo(tick: 0), .redo(tick: 0),
            .restart(tick: 0), .commit(tick: 0),
        ]
        #expect(rig.actions == wanted, "the actions of the key sequence")
        let said: [LabyrinthFeedback] = rig.feedback
        var asks: Int = 0
        for item in said where item == .announce("Select a gate first") { asks += 1 }
        #expect(asks == 3, "three commands need a gate")
        for gate in 0..<fixture.level.gateCount {
            #expect(Self.announces(said, fixture.gate(gate)), "gate \(gate) is read out")
        }
        for text in ["Slot 0 closed", "Slot 1 open", "Slot 2 open"] {
            #expect(Self.announces(said, text), "\(text) is read out")
        }
        for tick in [0, 1, 8, 9, 12] { #expect(Self.announces(said, fixture.time(tick)), "tick \(tick) is read out") }
        rig.checkParity("keys")
        print("PROBE input-keys \(Self.inputID) keys=\(keys.count) commands=\(steps.count)")
    }

    /// One accessibility case: what is done to an element and what must come of it.
    @MainActor
    struct Access {
        let name: String
        let control: Int
        let steps: [ControlAction]
        var sent: [TimeLockLabyrinthAction] = []
        var selection: LabyrinthSelection?
        var tick: Int = TimeLockLabyrinthInputTests.firstTick
        var said: String = ""
    }

    /// The gates and "Time": their texts, frames and actions, on the element and through the view's entry.
    @Test func elementsAndTheirActions() throws {
        let fixture: Fixture = try Self.inputFixture()
        let rig: Rig = Rig(fixture)
        let view: TimeLockLabyrinthInputView = rig.view
        let timeID: Int = 16
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        #expect(view.elementIDs == fixture.elementIDs, "the gates in order, then the time")
        #expect(elements.count == 3, "two gates and the time")
        for gate in 0..<fixture.level.gateCount {
            let element: UIAccessibilityElement = try #require(elements[gate], "gate \(gate) has an element")
            let value: String = element.accessibilityValue ?? ""
            #expect(element.accessibilityLabel == "Gate \(gate)")
            #expect(!fixture.gate(gate).isEmpty && value.contains(fixture.gate(gate)), "gate \(gate): \(value)")
            #expect(value.contains(gate == 0 ? "Slot 0 closed" : "Slot 0 open"), "gate \(gate): its slot in \(value)")
            #expect(SceneAccessibilityProbe.actionNames(of: element) == ["Open or close slot 0"] + Self.historyNames,
                    "gate \(gate): its actions")
        }
        let time: UIAccessibilityElement = try #require(elements[timeID], "the time")
        #expect(time.accessibilityLabel == "Time")
        #expect(!fixture.time(8).isEmpty && time.accessibilityValue == fixture.time(8), "the shown tick")
        #expect(SceneAccessibilityProbe.actionNames(of: time).isEmpty, "the time is only adjusted")
        let failures: [String] = SceneAccessibilityProbe.elementFailures(
            Self.inputID, controls: Map.controls(level: fixture.level, play: fixture.play, selection: nil,
                                                 wantedTick: Self.firstTick),
            elements: elements, model: view.elementModel(),
            traits: { (_: ObjectControl) -> UIAccessibilityTraits in .adjustable }, touchTarget: Self.touchTarget,
            tolerance: Self.frameTolerance)
        #expect(failures.isEmpty, "\(failures)")

        // Moving focus selects nothing and says nothing.
        view.accessibilityFocus(id: 1)
        #expect(view.interaction?.selection == nil, "focus selects nothing")
        #expect(rig.log.outputs.isEmpty, "focus delivers nothing")

        // Each action on the UIKit element, through the view's entry and on the pure controller.
        let open: String = "Open or close slot "
        let cases: [Access] = [
            Access(name: "gate 1 activate", control: 1, steps: [.activate], selection: Self.at(1, 0),
                   said: fixture.gate(1)),
            Access(name: "gate 0 up", control: 0, steps: [.increment], selection: Self.at(0, 1), said: "Slot 1 open"),
            Access(name: "gate 0 down", control: 0, steps: [.decrement], selection: Self.at(0, 2), said: "Slot 2 open"),
            Access(name: "gate 0 round", control: 0, steps: [.increment, .increment, .increment],
                   selection: Self.at(0, 0), said: "Slot 0 closed"),
            Access(name: "gate 0 toggle", control: 0, steps: [.named(open + "0")], sent: [Self.toggle(0, 0)],
                   selection: Self.at(0, 0)),
            Access(name: "gate 1 toggle", control: 1, steps: [.increment, .named(open + "1")],
                   sent: [Self.toggle(1, 1)], selection: Self.at(1, 1)),
            Access(name: "time both ways", control: timeID, steps: [.decrement, .decrement, .increment], tick: 7,
                   said: fixture.time(7)),
            Access(name: "time activate", control: timeID, steps: [.activate], said: fixture.time(8)),
            Access(name: "Undo", control: 0, steps: [.named("Undo")], sent: [.undo(tick: 0)]),
            Access(name: "Redo", control: 0, steps: [.named("Redo")], sent: [.redo(tick: 0)]),
            Access(name: "Restart", control: 1, steps: [.named("Restart")], sent: [.restart(tick: 0)]),
            Access(name: "Check", control: 1, steps: [.named("Check")], sent: [.commit(tick: 0)]),
        ]
        for access in cases { try Self.check(access, fixture) }
        let locked: Fixture = try Self.fixture(Self.lockedID)
        try Self.check(Access(name: "locked gate", control: 1, steps: [.named(open + "0")], selection: Self.at(1, 0),
                              tick: locked.focus, said: "Gate 1 is locked"), locked)

        // "Reset view" through the shared view is the command: the same output as the key's.
        let camera: OrbitCamera = Self.makePure(fixture).camera
        for action in [ControlAction.activate, .resetView] {
            let moved: Rig = Rig(fixture)
            let start: Vec2 = try Self.emptyPoint(fixture, camera: camera)
            moved.send(ScenePointerScript.drag(from: start, step: Vec2(start.x < 195 ? 10 : -10, 0),
                                               moves: Self.dragMoves, t0: 1))
            let isMoved: Bool = moved.view.interaction?.camera != camera
            #expect(isMoved, "\(action): the drag moves the camera")
            moved.view.performAccessibility(id: SceneAccessibility.resetViewID, action: action)
            moved.outputs.append(moved.pure.command(.resetView, state: fixture.state, tick: 0))
            #expect(moved.log.outputs.last?.cameraChanged == true, "\(action): the camera changed")
            let isBack: Bool = moved.view.interaction?.camera == camera
            #expect(isBack, "\(action): the authored view")
            moved.checkParity("Reset view by \(action)")
        }
        print("PROBE input-elements \(Self.inputID) elements=\(elements.count)")
    }

    /// Runs `access` on the element of one view, through the entry of a second one and on a pure controller.
    static func check(_ access: Access, _ fixture: Fixture) throws {
        let byElement: Rig = Rig(fixture)
        let byEntry: Rig = Rig(fixture)
        var pure: TimeLockLabyrinthInteraction = makePure(fixture)
        let driven: (outputs: [LabyrinthInteractionOutput], trace: [AccessibilityStepTrace]) =
            SceneAccessibilityProbe.driveAccessibility(access.steps, control: access.control, byElement: byElement.view,
                                                       byEntry: byEntry.view, pure: &pure, state: fixture.state,
                                                       tick: 0)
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
            #expect(announces(byElement.lastFeedback, access.said), "\(access.name): \(access.said)")
        }
        checkParity("\(access.name) by element", view: byElement.view, log: byElement.log, pure: pure,
                    outputs: driven.outputs)
        checkParity("\(access.name) by entry", view: byEntry.view, log: byEntry.log, pure: pure,
                    outputs: driven.outputs)
        // The element follows: the chosen slot of the gate, its next action, the shown tick of the time.
        let element: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: byElement.view)[access.control]
        let after: String = element?.accessibilityValue ?? ""
        if let selection = access.selection {
            #expect(after.contains("Slot \(selection.slot) "), "\(access.name): the chosen slot in \(after)")
            #expect(SceneAccessibilityProbe.actionNames(of: element).first == "Open or close slot \(selection.slot)",
                    "\(access.name): the action of the chosen slot")
        } else if access.control == 16 {
            #expect(after == fixture.time(access.tick), "\(access.name): the element's tick")
        }
    }

    /// In the authored view every element of the 100 levels is large enough, and there are at most five.
    @Test func elementsOfEveryLevelAreLargeEnough() throws {
        let view: TimeLockLabyrinthInputView = TimeLockLabyrinthInputView()
        view.placeForTesting(viewport: Self.viewport)
        var levels: Int = 0
        var most: Int = 0
        var least: Double = .infinity
        for entry in try TimeLockLabyrinthCurriculum.load().entries {
            let fixture: Fixture = try Fixture(entry: entry)
            let id: String = fixture.level.id
            view.update(level: fixture.level, scene: fixture.scene, present: fixture.present, play: fixture.play)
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
        #expect(most <= 5, "\(most) elements")
        print("PROBE input-element-sizes levels=\(levels) most=\(most) least=\(String(format: "%.1f", least))")
    }

    /// An object outside the view has no element until it returns; the keys reach it all the time.
    @Test func objectOutsideTheViewHasNoElement() throws {
        let fixture: Fixture = try Self.inputFixture()
        // A narrow column: in a phone's view the nearest camera still shows a part of every object.
        let window: Vec2 = Vec2(320, 1_366)
        let rig: Rig = Rig(fixture, viewport: window)
        let view: TimeLockLabyrinthInputView = rig.view
        let all: Set<Int> = Set(fixture.elementIDs)
        try #require(Set(view.elementIDs) == all, "every object has an element at the authored view")

        // Zoomed to the nearest distance, then turned by a drag that starts on anything but the echoes and the rail.
        let authored: OrbitCamera = try #require(view.interaction, "a controller").camera
        rig.send(Self.pinch(at: try Self.emptyPoint(fixture, camera: authored, view: window), from: 60,
                            to: 480, t0: 5))
        let near: TimeLockLabyrinthInteraction = try #require(view.interaction, "a controller")
        #expect(near.orbit.distance == near.orbit.limits.distance.lowerBound, "the nearest distance")
        let start: Vec2 = try #require(PickableSampling.gridPoint(
            viewport: window, margin: Self.margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                switch Self.pick(fixture, point, camera: near.camera, view: window) {
                case .control(.echo), .control(.rail): return false
                case .none, .blocker, .control: return true
                }
            }), "a view point that does not scrub")
        rig.send(ScenePointerScript.drag(from: start, step: Vec2(90, 0), moves: Self.dragMoves, t0: 10))
        let turned: TimeLockLabyrinthInteraction = try #require(view.interaction, "a controller")
        #expect(turned.orbit.yaw != near.orbit.yaw, "the drag turns the view")
        #expect(rig.actions.isEmpty, "looking round sends nothing")

        let kept: Set<Int> = Set(SceneAccessibilityProbe.elements(of: view).keys)
        let outside: Set<Int> = all.subtracting(kept)
        #expect(!outside.isEmpty, "the zoom pushes an object out of the view")
        let framing: [Pickable] = TimeLockLabyrinthPicking.elementPickables(fixture.pickables, level: fixture.level)
        for id in all.sorted() {
            // By an own projection, no corner of an object without an element lies in the view.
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
            if id == 16 {
                rig.perform(.firstTick)
                #expect(Self.announces(rig.lastFeedback, fixture.time(0)), "\(id): read out")
                rig.perform(.moveTick(Self.firstTick))
            } else {
                for _ in 0...id { rig.perform(.nextGate) }
                #expect(rig.selection == Self.at(id, 0), "\(id): reached by key")
                #expect(Self.announces(rig.lastFeedback, fixture.gate(id)), "\(id): read out")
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
        // An orbit starts on empty space, on a gate, on a slot and on the traveler.
        let gate: (control: LabyrinthControl, point: Vec2) = try Self.firstPoint("gate", Self.gates(fixture), fixture,
                                                                                 camera: camera)
        let slot: (control: LabyrinthControl, point: Vec2) = try Self.firstPoint("slot", Self.slots(fixture), fixture,
                                                                                 camera: camera)
        let traveler: (control: LabyrinthControl, point: Vec2) = try Self.firstPoint("traveler", [.traveler], fixture,
                                                                                     camera: camera)
        let starts: [(name: String, point: Vec2)] = [
            ("empty space", try Self.emptyPoint(fixture, camera: camera)), ("\(gate.control)", gate.point),
            ("\(slot.control)", slot.point), ("\(traveler.control)", traveler.point),
        ]
        for start in starts {
            let rig: Rig = Rig(fixture)
            let pure: TimeLockLabyrinthInteraction = Self.makePure(fixture)
            #expect(!rig.view.showsResetView, "\(start.name): no Reset view at the authored view")
            #expect(!SceneAccessibilityProbe.containerNames(of: rig.view).contains("Reset view"), "\(start.name)")
            let dx: Double = start.point.x < Self.viewport.x / 2 ? 60 : -60
            let events: [PointerEvent] = ScenePointerScript.drag(
                from: start.point, to: Vec2(start.point.x + dx, start.point.y), moves: Self.dragMoves, t0: 20)
            let dragged: CameraDragResult = SceneAccessibilityProbe.checkCameraDrag(
                Self.inputID, events: events, view: rig.view, log: rig.log, pure: pure, viewport: Self.viewport,
                snapshot: fixture.scene, state: fixture.state, tick: 0, authored: pure.camera,
                hasAction: { (output: LabyrinthInteractionOutput) -> Bool in !output.actions.isEmpty })
            #expect(dragged.failures.isEmpty, "\(start.name): \(dragged.failures)")
            #expect(dragged.reset, "\(start.name): Reset view is offered after the drag")
            #expect(!rig.view.showsResetView, "\(start.name): and gone after it was used")
            #expect(!SceneAccessibilityProbe.containerNames(of: rig.view).contains("Reset view"), "\(start.name)")
            #expect(rig.selection == nil, "\(start.name): an orbit selects nothing")
            #expect(rig.wantedTick == Self.firstTick, "\(start.name): and keeps the tick")
        }
    }

    // MARK: - Drawing helpers

    /// The shared lit fixture.
    typealias Lit = LabyrinthLitFixture
    /// The edge of the input stills and of the fallback frames, of the picking-camera frames and of the frames that are
    /// only compared with each other, pixels.
    static let stillSize: Int = 256
    static let cameraSize: Int = 512
    static let pacedSize: Int = 128
    /// The most pixels picked per gate by the camera test.
    static let pickLimit: Int = 64
    /// The standard highlight gain.
    static let gain: Double = LabyrinthInputSettings.standard.gain(increaseContrast: false)
    /// The input stills: the selected gate, the first tick and the drawn frame of the step to the next one (SC-008).
    static let stillCases: [(id: String, gate: Int, focus: Int, frame: Int, length: Int)] = [
        ("tl-001", 0, 4, 8, 16), ("tl-041", 1, 8, 10, 19), ("tl-081", 1, 4, 10, 19),
    ]
    /// The least count of pixels that rise by the least rise of encoded luminance on a still of a selection.
    static let leastRisen: Int = 60
    static let leastRise: Double = 0.05

    /// The start of `fixture` at rest on its first tick, as a shot of the lit fixture.
    static func shot(_ fixture: Fixture) -> LabyrinthLitShot {
        LabyrinthLitShot(entry: fixture.entry, patterns: fixture.play.patterns, tick: fixture.focus, step: nil)
    }

    /// The controller's camera after each event of a drag of 90 points along screen x on empty space of a square view
    /// of `edge` points.
    static func orbitedCameras(_ fixture: Fixture, edge: Int) throws -> [OrbitCamera] {
        let view: Vec2 = Vec2(Double(edge), Double(edge))
        var pure: TimeLockLabyrinthInteraction = makePure(fixture, view: view)
        let first: OrbitCamera = pure.camera
        let start: Vec2 = try emptyPoint(fixture, camera: first, view: view)
        let dx: Double = start.x < view.x / 2 ? 90 : -90
        var cameras: [OrbitCamera] = []
        for event in ScenePointerScript.drag(from: start, to: Vec2(start.x + dx, start.y), moves: dragMoves, t0: 1) {
            let output: LabyrinthInteractionOutput = pure.handle(event, viewport: view, snapshot: fixture.scene,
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

    /// The count of `pixels` whose encoded luminance is at least `leastRise` higher in `lit` than in `plain`.
    static func risen(_ lit: StillImage, _ plain: StillImage, pixels: [Int]) -> Int {
        var count: Int = 0
        for pixel in pixels {
            let high: Double = PixelStatistics.encodedLuminance(lit.rgba, pixels: [pixel])
            let low: Double = PixelStatistics.encodedLuminance(plain.rgba, pixels: [pixel])
            if high - low >= leastRise { count += 1 }
        }
        return count
    }

    /// The picture state of `fixture` with `selection` at `tick` (nil: the first tick), with the calm gain and the
    /// level's own step length.
    static func state(_ fixture: Fixture, _ selection: LabyrinthSelection?, tick: Int? = nil,
                      patterns: LabyrinthPatterns? = nil) throws -> TickState<LabyrinthPictureContent> {
        let length: LabyrinthStepLength = try LabyrinthStepLength(look: try Lit.look(), variety: shot(fixture).variety)
        let content: LabyrinthPictureContent = LabyrinthPictureContent(
            levelID: fixture.level.id, patterns: patterns ?? fixture.play.patterns, selection: selection, gain: gain,
            stepLength: length)
        return TickState(content: content, tick: tick ?? fixture.focus)
    }

    /// The start patterns of `fixture` after one accepted toggle.
    static func edited(_ fixture: Fixture, gate: Int, slot: Int) throws -> LabyrinthPatterns {
        var play: TimeLockLabyrinthPlay = fixture.play
        if case .failure(let rejection) = play.apply(toggle(gate, slot)) { throw rejection }
        guard play.patterns != fixture.play.patterns else { throw UnsuitableFixture(what: "the toggle is a no-op") }
        return play.patterns
    }

    /// Whether `drawing` draws exactly these snapshots.
    static func draws(_ drawing: TimeLockLabyrinthLitDrawing, _ lower: LabyrinthSceneSnapshot,
                      _ upper: LabyrinthSceneSnapshot? = nil) -> Bool {
        drawing.drawnScene.lower == lower && drawing.drawnScene.upper == upper
    }

    // MARK: - T-R03G2006-030 camera of the picture

    /// After an orbit the pixels of a lit frame and dial are picked as that gate through the same camera.
    @Test func pictureAndPickingShareTheCamera() throws {
        let fixture: Fixture = try Self.inputFixture()
        let size: Int = Self.cameraSize
        let view: Vec2 = Vec2(Double(size), Double(size))
        let look: LabyrinthLook = try Lit.look()
        let shot: LabyrinthLitShot = Self.shot(fixture)
        let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(shot, look: look)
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
        let isDrawn: Bool = Self.draws(drawing, fixture.snapshot)
        #expect(isDrawn, "the snapshots to pick in")

        let pieces: [LabyrinthPiece] = LabyrinthFootprint.pieces(
            lower: fixture.snapshot, upper: nil, level: fixture.level, states: try shot.states(look: look))
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let silent: Set<LabyrinthPartKind> = [.ground, .route, .corridors, .verdict]
        var seen: Int = 0
        for gate in 0..<fixture.level.gateCount {
            // The gate's frame and dial, and everything else that can be picked; its own pane is the gate too.
            var own: [Mesh] = []
            var others: [Mesh] = []
            for piece in pieces {
                guard !silent.contains(piece.kind), let mesh = piece.mesh else { continue }
                let isOwn: Bool = (piece.kind == .door || piece.kind == .dial) && piece.index == gate
                if !isOwn { others.append(mesh) } else if !piece.isPane { own.append(mesh) }
            }
            let inner: ProjectedCoverage = ProjectedCoverage.mask(own, viewProjection: matrix, size: size)
                .eroded(radius: 1)
            let covered: ProjectedCoverage = ProjectedCoverage.mask(others, viewProjection: matrix, size: size)
                .dilated(radius: 1)
            drawing.setHighlight(Self.at(gate, 0), gain: Self.gain)
            let changed: [Int] = Self.changedPixels(try Lit.frame(host, size: size), orbited)
            #expect(!changed.isEmpty, "gate \(gate) is lit")
            let bare: [Int] = changed.filter { (pixel: Int) -> Bool in inner.cells[pixel] && !covered.cells[pixel] }
            var asGate: Int = 0
            var wrong: [String] = []
            for index in stride(from: 0, to: bare.count, by: max(1, bare.count / Self.pickLimit)) {
                let point: Vec2 = Vec2(Double(bare[index] % size) + 0.5, Double(bare[index] / size) + 0.5)
                switch Self.pick(fixture, point, camera: camera, view: view) {
                case .control(.gate(gate)), .control(.slot(gate: gate, slot: _)): asGate += 1
                case let other: wrong.append("(\(point.x), \(point.y)) \(other)")
                }
            }
            if asGate > 0 { seen += 1 }
            print("PROBE input-camera \(Self.inputID) gate=\(gate) lit=\(changed.count) bare=\(bare.count) "
                  + "asGate=\(asGate) wrong=\(wrong.count)")
            #expect(wrong.isEmpty, "gate \(gate) is picked as something else: \(wrong)")
        }
        #expect(seen > 0, "a lit frame is picked as its gate")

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
        let look: LabyrinthLook = try Lit.look()
        let cameras: [OrbitCamera] = try Self.orbitedCameras(fixture, edge: size)
        let last: OrbitCamera = try #require(cameras.last)

        // The references: the flat drawing itself with the authored view and with the camera after each event.
        let flat: TimeLockLabyrinthGeometryDrawing = TimeLockLabyrinthGeometryDrawing(snapshot: fixture.snapshot)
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
        let broken: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: look)
        let host: RenderHost = try RenderHost(scene: broken)
        broken.camera = last
        let lit: StillImage = try Lit.frame(host, size: size)
        Lit.expectLit(broken, "before the highlight")
        let isLit: Bool = lit != orbited
        #expect(isLit, "the lit scene is not the flat one")
        broken.failAfterBuildsForTesting = broken.partBuilds
        broken.setHighlight(Self.at(1, 0), gain: Self.gain)
        let fallen: Bool = try Lit.frame(host, size: size) == orbited
        #expect(broken.fallbackReason != nil, "a variant that cannot be built draws the flat scene")
        #expect(fallen, "in the controller's view and without a highlight")
        for (index, camera) in cameras.enumerated() {
            broken.camera = camera
            let isSame: Bool = try Lit.frame(host, size: size) == views[index]
            #expect(isSame, "the view after camera event \(index)")
        }
        broken.camera = nil
        let isAuthored: Bool = try Lit.frame(host, size: size) == authored
        #expect(isAuthored, "nil returns the authored view")
        Lit.finish(host, "broken variant")

        // (b) A fallback that starts after the orbit has its camera too, and keeps it with a new tick.
        let late: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: look)
        late.failSetupForTesting = true
        late.camera = last
        let lateHost: RenderHost = try RenderHost(scene: late)
        let isLate: Bool = try Lit.frame(lateHost, size: size) == orbited
        #expect(isLate, "a fallback started after the orbit")
        #expect(late.fallbackReason != nil, "the forced failure draws the flat scene")
        late.update(patterns: fixture.play.patterns, tick: 0)
        let isOther: Bool = try Lit.frame(lateHost, size: size) != orbited
        #expect(isOther, "tick 0 is another picture")
        late.update(patterns: fixture.play.patterns, tick: fixture.focus)
        let isKept: Bool = try Lit.frame(lateHost, size: size) == orbited
        #expect(isKept, "a new tick keeps the camera")
        Lit.finish(lateHost, "fallback after the orbit")
    }

    // MARK: - T-R03G2006-037 show and stills

    /// `show` does what the pacer answers: nothing, a cut with its highlight, or a frame of a step.
    @Test func showFollowsThePacer() throws {
        let fixture: Fixture = try Self.inputFixture()
        let look: LabyrinthLook = try Lit.look()
        let patterns: LabyrinthPatterns = try Self.edited(fixture, gate: 0, slot: 0)
        let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        // The reference is set by hand with the calls the contract names.
        let reference: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: look)
        let referenceHost: RenderHost = try RenderHost(scene: reference)
        var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()

        // The start with gate 1 lit, from frame 10 one tick back, then a toggle with its slot chosen. A step begins 16
        // frames after a cut, a cut comes 16 frames after a step.
        let back: Int = fixture.focus - 1
        let start: TickState<LabyrinthPictureContent> = try Self.state(fixture, Self.at(1, 0))
        let earlier: TickState<LabyrinthPictureContent> = try Self.state(fixture, Self.at(1, 0), tick: back)
        let changed: TickState<LabyrinthPictureContent> = try Self.state(fixture, Self.at(0, 1), tick: back,
                                                                         patterns: patterns)
        let length: Int = start.content.stepLength.frames
        try #require((16...20).contains(length), "a step of \(length) frames")
        let editFrame: Int = 16 + length + 1
        var cuts: [Int] = []
        var steps: Int = 0
        var holds: Int = 0
        var last: StillImage?
        for frame in 0..<(16 + length + 16 + 10) {
            let wanted: TickState<LabyrinthPictureContent> = frame < 10 ? start
                : (frame < editFrame ? earlier : changed)
            let picture: TickPicture<LabyrinthPictureContent> = pacer.picture(at: frame, wanted: wanted,
                                                                              reduceMotion: false)
            let builds: Int = drawing.partBuilds
            drawing.show(picture)
            switch picture {
            case .hold:
                holds += 1
            case .cut(let state):
                cuts.append(frame)
                reference.update(patterns: state.content.patterns, tick: state.tick)
                reference.setHighlight(state.content.selection, gain: state.content.gain)
            case .step(let from, let to, let at, let of):
                steps += 1
                reference.setTransition(from: from, to: to, frame: at, length: of)
            }
            #expect(drawing.drawnPresent == reference.drawnPresent, "frame \(frame): the present")
            let isDrawn: Bool = Self.draws(drawing, reference.drawnScene.lower, reference.drawnScene.upper)
            #expect(isDrawn, "frame \(frame): the snapshots")
            let isBetween: Bool = drawing.drawnPresent.share != 0
            #expect((drawing.drawnScene.upper != nil) == isBetween, "frame \(frame): the upper snapshot")
            let lit: LabyrinthSelection? = cuts.count == 1 ? Self.at(1, 0) : Self.at(0, 1)
            #expect(drawing.highlighted == lit, "frame \(frame): the gate")
            #expect(drawing.highlightStrength == Self.gain, "frame \(frame): the gain")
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
        #expect(cuts == [0, 32 + length], "the start, and the edit 16 frames after the step")
        #expect(steps == length + 1, "one step with its last frame")
        #expect(holds > 10, "the rest is held")
        #expect(pacer.shown == changed, "the last wanted state is shown")
        #expect(drawing.drawnScene.lower.patterns == patterns, "with the edited pattern")
        #expect(drawing.drawnPresent == LabyrinthPresent(tick: back), "at rest")

        // A hold leaves even a highlight that was changed by hand.
        drawing.setHighlight(nil, gain: Self.gain)
        let dark: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let wasLit: Bool = dark != last
        #expect(wasLit, "the cut had set the highlight")
        drawing.show(.hold)
        let isDark: Bool = try Lit.frame(host, size: Self.pacedSize) == dark
        #expect(isDark && drawing.highlighted == nil, "hold sets nothing")
        Lit.expectLit(drawing, "show")
        Lit.expectLit(reference, "reference")
        Lit.finish(host, "show")
        Lit.finish(referenceHost, "reference")
    }

    /// A cut whose scene is refused leaves the picture and the highlight.
    @Test func refusedCutKeepsPictureAndHighlight() throws {
        let fixture: Fixture = try Self.inputFixture()
        let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: try Lit.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Lit.frame(host, size: Self.pacedSize)
        drawing.show(.cut(try Self.state(fixture, Self.at(1, 0))))
        let before: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let isLit: Bool = before != plain
        #expect(isLit, "the first cut lights gate 1")

        // A tick beyond the horizon is refused by the scene cache.
        drawing.show(.cut(try Self.state(fixture, Self.at(0, 1), tick: Self.lastTick + 1)))
        #expect(drawing.sceneReason != nil, "the cut is refused")
        #expect(drawing.drawnPresent == fixture.present, "the present stays")
        let isKept: Bool = Self.draws(drawing, fixture.snapshot)
        #expect(isKept, "the snapshot stays")
        #expect(drawing.highlighted == Self.at(1, 0), "the lit gate stays")
        let isSame: Bool = try Lit.frame(host, size: Self.pacedSize) == before
        #expect(isSame, "the picture and its highlight stay")

        drawing.show(.cut(try Self.state(fixture, Self.at(0, 1))))
        #expect(drawing.sceneReason == nil, "a good cut clears the reason")
        let moved: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let isMoved: Bool = moved != before && moved != plain
        #expect(isMoved, "and lights gate 0")
        Lit.expectLit(drawing, "refused cut")
        Lit.finish(host, "refused cut")
    }

    /// A cut to another level changes neither picture nor highlight.
    @Test func cutToAnotherLevelChangesNothing() throws {
        let fixture: Fixture = try Self.inputFixture()
        let foreign: Fixture = try Self.fixture(Self.lockedID)
        let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: try Lit.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.show(.cut(try Self.state(fixture, Self.at(1, 0))))
        let before: StillImage = try Lit.frame(host, size: Self.pacedSize)
        // A pattern this level accepts, but under another level's name, so only the name can refuse it.
        let patterns: LabyrinthPatterns = try Self.edited(fixture, gate: 0, slot: 0)
        let own: TickState<LabyrinthPictureContent> = try Self.state(fixture, Self.at(0, 1), tick: 1,
                                                                     patterns: patterns)
        let disguised: LabyrinthPictureContent = LabyrinthPictureContent(
            levelID: foreign.level.id, patterns: patterns, selection: Self.at(0, 1), gain: Self.gain,
            stepLength: own.content.stepLength)
        let pictures: [TickPicture<LabyrinthPictureContent>] = [
            .cut(try Self.state(foreign, nil)), .cut(TickState(content: disguised, tick: 1)),
        ]
        for (index, picture) in pictures.enumerated() {
            let builds: Int = drawing.partBuilds
            drawing.show(picture)
            #expect(drawing.drawnPresent == fixture.present, "case \(index): the present stays")
            let isKept: Bool = Self.draws(drawing, fixture.snapshot)
            #expect(isKept, "case \(index): the snapshot stays")
            #expect(drawing.highlighted == Self.at(1, 0), "case \(index): the lit gate stays")
            #expect(drawing.sceneReason == nil, "case \(index): it is ignored, not refused")
            let isSame: Bool = try Lit.frame(host, size: Self.pacedSize) == before
            #expect(isSame, "case \(index): picture and highlight stay")
            #expect(drawing.partBuilds == builds, "case \(index): nothing is built")
        }
        // The same picture under the level's own name is drawn.
        drawing.show(.cut(own))
        let isShown: Bool = try Lit.frame(host, size: Self.pacedSize) != before
        #expect(isShown, "its own level is shown")
        #expect(drawing.drawnPresent == LabyrinthPresent(tick: 1))
        Lit.expectLit(drawing, "another level")
        Lit.finish(host, "another level")
    }

    /// Reduce Motion switched on during a step shows the step's end at once and until it is switched off.
    @Test func reduceMotionMidStepShowsTheEnd() throws {
        let fixture: Fixture = try Self.inputFixture()
        let look: LabyrinthLook = try Lit.look()
        let end: Int = fixture.focus - 1
        // The two rests, drawn by hand.
        let reference: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: look)
        reference.setHighlight(Self.at(1, 0), gain: Self.gain)
        let referenceHost: RenderHost = try RenderHost(scene: reference)
        let first: StillImage = try Lit.frame(referenceHost, size: Self.pacedSize)
        reference.update(patterns: fixture.play.patterns, tick: end)
        let last: StillImage = try Lit.frame(referenceHost, size: Self.pacedSize)
        Lit.expectLit(reference, "rests")
        Lit.finish(referenceHost, "rests")

        let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.show(.cut(try Self.state(fixture, Self.at(1, 0))))
        for frame in 0...9 { drawing.show(.step(from: fixture.focus, to: end, frame: frame, length: 18)) }
        #expect(drawing.drawnScene.upper != nil && drawing.drawnPresent.share > 0, "the step runs")
        let middle: StillImage = try Lit.frame(host, size: Self.pacedSize)
        let isBetween: Bool = middle != first && middle != last
        #expect(isBetween, "its middle is neither rest")

        drawing.setReduceMotion(true)
        #expect(drawing.drawnPresent == LabyrinthPresent(tick: end), "the end at once")
        #expect(drawing.drawnScene.upper == nil, "at rest")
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

    /// With cuts only, as the caller asks for them while the flat scene draws, two changes lie at least 16 frames
    /// apart, even when the wanted tick changes at every frame.
    @Test func fallbackAnswersCutsOnly() throws {
        let fixture: Fixture = try Self.inputFixture()
        let drawing: TimeLockLabyrinthLitDrawing = try Lit.drawing(Self.shot(fixture), look: try Lit.look())
        drawing.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()
        var changes: [Int] = []
        var cuts: [Int] = []
        var last: StillImage?
        for frame in 0..<120 {
            let isFlat: Bool = drawing.fallbackReason != nil
            // The host sets the drawing up when it is made, so the caller knows of the fallback before the first frame.
            #expect(isFlat, "frame \(frame): the flat scene draws from the first frame on")
            let wanted: TickState<LabyrinthPictureContent> = try Self.state(fixture, nil,
                                                                            tick: fixture.focus - frame % 2)
            let picture: TickPicture<LabyrinthPictureContent> = pacer.picture(at: frame, wanted: wanted,
                                                                              reduceMotion: isFlat)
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
            #expect(after - before >= 16, "frames \(before) and \(after)")
        }
        Lit.finish(host, "fallback cuts")
    }

    /// The picture state the pure controller wants while a finger holds a scrub to the next tick with nothing selected.
    static func heldScrub(_ fixture: Fixture) throws -> TickState<LabyrinthPictureContent> {
        let id: String = fixture.level.id
        var pure: TimeLockLabyrinthInteraction = makePure(fixture)
        let start: Vec2 = try firstPoint("echo", echoes(fixture), fixture, camera: pure.camera).point
        for event in scrub(from: start, ticks: 1, t0: 1, release: false) {
            _ = pure.handle(event, viewport: viewport, snapshot: fixture.scene, state: fixture.state, tick: 0)
        }
        #expect(pure.pending?.steps == 1, "\(id): the scrub is held")
        #expect(pure.wantedTick == fixture.focus + 1, "\(id): its tick")
        #expect(pure.selection == nil, "\(id): nothing is selected")
        return try state(fixture, pure.selection, tick: pure.wantedTick)
    }

    /// The nine input stills.
    @Test func selectionSlotAndScrubStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.stillSize
        #expect(Self.gain == 0.16, "the gain of the stills")
        for item in Self.stillCases {
            let id: String = item.id
            let fixture: Fixture = try Self.fixture(id)
            try #require(fixture.focus == item.focus, "\(id): the first tick is \(fixture.focus)")
            let held: TickState<LabyrinthPictureContent> = try Self.heldScrub(fixture)
            #expect(held.content.stepLength.frames == item.length, "\(id): \(held.content.stepLength.frames) frames")
            let made: (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing) = try Lit.finalScene(
                Self.shot(fixture), look: try Lit.look())
            let host: RenderHost = try RenderHost(scene: made.scene)
            let plain: StillImage = try Lit.frame(host, size: size)
            made.drawing.show(.cut(try Self.state(fixture, Self.at(item.gate, 0))))
            let selection: StillImage = try Lit.frame(host, size: size)
            made.drawing.show(.cut(try Self.state(fixture, Self.at(item.gate, 1))))
            let slot: StillImage = try Lit.frame(host, size: size)
            #expect(made.drawing.drawnPresent == fixture.present, "\(id): the selections stand at the first tick")

            // The scrub through the pacer: the cleared start at rest, then the step up to the frame of the still.
            var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()
            made.drawing.show(pacer.picture(at: 0, wanted: try Self.state(fixture, nil), reduceMotion: false))
            let isCleared: Bool = try Lit.frame(host, size: size) == plain
            #expect(isCleared, "\(id): a cleared selection leaves no trace")
            for frame in 1...(16 + item.frame) {
                made.drawing.show(pacer.picture(at: frame, wanted: held, reduceMotion: false))
            }
            let scrub: StillImage = try Lit.frame(host, size: size)
            let blend: TickBlend = try #require(TickBlend(from: item.focus, to: item.focus + 1, frame: item.frame,
                                                          length: item.length))
            #expect(made.drawing.drawnPresent == LabyrinthPresent(blend: blend), "\(id): the middle of the step")
            Lit.expectLit(made.drawing, id)
            #expect(made.scene.lastError == nil, "\(id): \(String(describing: made.scene.lastError))")
            Lit.finish(host, "\(id) input stills")

            let isDistinct: Bool = selection != slot && scrub != plain
            #expect(isDistinct, "\(id): chosen slot and tick show")
            for (kind, image) in [("selection", selection), ("slot", slot)] {
                let pixels: [Int] = Self.changedPixels(image, plain)
                try #require(!pixels.isEmpty, "\(id): the \(kind) shows")
                let high: Double = PixelStatistics.encodedLuminance(image.rgba, pixels: pixels)
                let low: Double = PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
                let risen: Int = Self.risen(image, plain, pixels: pixels)
                print("PROBE input-highlight \(id)-\(kind) rise=\(String(format: "%.4f", high - low)) "
                      + "pixels=\(pixels.count) risen=\(risen)")
                #expect(high > low, "\(id): the \(kind) is brighter")
                if kind == "selection" { #expect(risen >= Self.leastRisen, "\(id): \(risen) pixels rise") }
            }
            for (kind, image) in [("selection", selection), ("slot", slot), ("scrub", scrub)] {
                let name: String = "\(id)-\(kind)"
                let hex: String = try StillProbe.publish(image, probe: "input-still", id: name, folder: folder)
                #expect(hex.count == 64, "\(name): a SHA-256 digest")
            }
        }
    }

    /// Two crowded levels with and without their selection, square and at phone size, for the eye.
    @Test func crowdedLevelPictures() throws {
        let folder: String? = RegressionFixtures.stillsFolder.map { (path: String) -> String in path + "/look" }
        let cases: [(id: String, gate: Int)] = [("tl-098", 0), ("tl-082", 1)]
        let windows: [(name: String, width: Int, height: Int)] = [("square", 256, 256), ("phone", 390, 844)]
        for item in cases {
            let fixture: Fixture = try Self.fixture(item.id)
            let made: (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing) = try Lit.finalScene(
                Self.shot(fixture), look: try Lit.look())
            let host: RenderHost = try RenderHost(scene: made.scene)
            for window in windows {
                let label: String = "\(item.id)-\(window.name)"
                // The view a player has in a window of this shape.
                let view: Vec2 = Vec2(Double(window.width), Double(window.height))
                made.drawing.camera = Self.makePure(fixture, view: view).camera
                made.drawing.show(.cut(try Self.state(fixture, nil)))
                let plain: StillImage = try host.renderOffscreen(width: window.width, height: window.height, time: 0)
                made.drawing.show(.cut(try Self.state(fixture, Self.at(item.gate, 0))))
                let lit: StillImage = try host.renderOffscreen(width: window.width, height: window.height, time: 0)
                #expect(plain.width == window.width && plain.height == window.height, "\(label): its size")
                let pixels: [Int] = Self.changedPixels(lit, plain)
                try #require(!pixels.isEmpty, "\(label): the selection shows")
                let high: Double = PixelStatistics.encodedLuminance(lit.rgba, pixels: pixels)
                let low: Double = PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
                print("PROBE input-crowded \(label) rise=\(String(format: "%.4f", high - low)) pixels=\(pixels.count) "
                      + "risen=\(Self.risen(lit, plain, pixels: pixels))")
                #expect(high > low, "\(label): the selection is brighter")
                for (kind, image) in [("plain", plain), ("selection", lit)] {
                    let hex: String = try StillProbe.publish(image, probe: "input-look", id: "\(label)-\(kind)",
                                                             folder: folder)
                    #expect(hex.count == 64, "\(label)-\(kind): a SHA-256 digest")
                }
            }
            Lit.expectLit(made.drawing, item.id)
            #expect(made.scene.lastError == nil, "\(item.id): \(String(describing: made.scene.lastError))")
            Lit.finish(host, "\(item.id) crowded")
        }
    }
}
#endif
