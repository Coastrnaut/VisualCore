// WavefrontWeaverInputTests — feature R03-G18-06 T-R03G1806-041, -046 (agent I) (US1 … US5; FR-R03G1806-002, 006 … 011;
// SC-R03G1806-003, 006, 007, 008; contracts/interaction.md §iOS drawing, §Frame driver, §Input view). The iOS side of
// the input, thirteen tests:
//   - testTouchesReachTheController, testKeysReachTheController, testElementsAndTheirActions,
//     testObjectOutsideTheViewHasNoElement: `WavefrontWeaverInputView` on ww-081 (source 0 turns, source 1 moves,
//     source 2 turns, 2 targets, 3 forbidden cells, two layers) in a 390 × 844 point view gives exactly the outputs of
//     a pure `WavefrontWeaverInteraction` fed the same events. Expected actions, texts and cells are written by hand or
//     come from the Core. They draw nothing.
//   - testPictureAndPickingShareTheCamera: 512 × 512 pixels, scale 1, lit drawing without glow. The authored camera
//     set explicitly gives the bytes of nil; after an orbit the inner pixels a source's highlight changes are picked as
//     that source through the same camera.
//   - testFallbackDrawsWithTheControllersCamera: 256 × 256 pixels against `WavefrontWeaverGeometryDrawing`; without a
//     camera the fallback has the digest of R03-G18-04's stored still.
//   - testUnselectedLitFramesAreUnchanged: the five digests of docs/apps/wavefront-weaver/stills-lit/ios27/SHA256SUMS
//     as literals, never written. They were made on iOS 27, so only that major version compares them; every runtime
//     compares the frame before, with gain 0 and after a cleared highlight byte for byte.
//   - testSelectionPendingAndMarkStills: ww-001, ww-061 and ww-081 at their starts, authored camera, tier 0, beat 0,
//     256 × 256 pixels, scale 1, the glowing presentation: `-selection` (sources 0, 0, 1), `-pending` (turn −1, +y, −y
//     of that source, held in the phone's view) and `-mark` (target 0). Written only when `VC_WRITE_STILLS` names a
//     folder; the digests are printed (`PROBE input-still …`), not asserted.
//   - testDrawnChangesAreTenFramesApart, testSettingsReachTheNextFrame, testNewLevelWaitsForItsPicture,
//     testRefusedStateKeepsThePicture, testRenderedScrubStaysCalm: `WavefrontWeaverFrameDriver` by frame numbers.
// The pointer scripts, the sampling, the accessibility probes, the output log, the flash counter and the still
// publishing are the shared kits. A missing GL context throws and fails the test. Every host is destroyed with no
// leaked GPU object. No clock, no random source. Explicit types, plain loops.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
import WavefrontWeaverCore
import XCTest
@testable import WavefrontWeaverExperience
@testable import WavefrontWeaverScene

@MainActor
final class WavefrontWeaverInputTests: XCTestCase {
    /// The outputs an input view delivered, in order.
    typealias OutputLog = SceneOutputLog<WeaveInteractionOutput>
    /// The recorded lit still suite, whose entries, drawings and leak check these tests reuse.
    typealias Lit = WavefrontWeaverLitStillTests

    /// The input view's size, points (a portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The level of the input-view tests.
    static let inputID: String = "ww-081"
    /// The level of the scrub.
    static let scrubID: String = "ww-058"
    /// The edge of the input stills and of the fallback frames, pixels.
    static let stillSize: Int = 256
    /// The edge of the picking-camera frames, pixels.
    static let cameraSize: Int = 512
    /// The edge of the paced frames and of a flash region, pixels.
    static let pacedSize: Int = 128
    static let regionSize: Int = 8
    /// The least element edge, points, and the largest frame difference, points.
    static let touchTarget: Double = 44
    static let frameTolerance: Double = 0.5
    /// The edge margin of a sampled view point, points.
    static let margin: Double = 20
    /// The most triangle centroids tried per pickable.
    static let centroidLimit: Int = 600
    /// The moves of a synthetic drag.
    static let dragMoves: Int = 6
    /// The most pixels picked per source by the camera test.
    static let pickLimit: Int = 64
    /// The standard highlight gain and touch radius.
    static let gain: Double = WeaveInputSettings.standard.drawnGain
    static let touchRadius: Double = WeaveInputSettings.standard.touchRadius
    /// The least frames between two drawn changes, the flash window and the most changes and flashes in it.
    static let spacing: Int = 10
    static let window: Int = 60
    static let mostChanges: Int = 6
    static let mostFlashes: Int = 3
    /// The frames that ask for a new state, and the still frames after them.
    static let askedFrames: Int = 600
    static let restFrames: Int = 20
    /// The frames of the rendered scrub.
    static let scrubFrames: Int = 240
    /// The levels of the input stills with the source and the step each one shows (SC-R03G1806-008).
    static let stillCases: [(id: String, source: Int, step: WeaveStep)] = [
        ("ww-001", 0, .turn(-1)), ("ww-061", 0, .move(.plusY)), ("ww-081", 1, .move(.minusY)),
    ]
    /// The lit stills of R03-G18-05 on iOS 27: docs/apps/wavefront-weaver/stills-lit/ios27/SHA256SUMS.
    static let litDigests: [(id: String, sha256: String)] = [
        ("ww-001", "8d148a6c4c52a73694e2757e97698da106d3ce9ab1d75a7dfcd7d4eca886b576"),
        ("ww-021", "45dadc86a37090cc3feb05f019dffee30ea71a55d88b371d6dbd5942fa0582a7"),
        ("ww-041", "0bf31bbff4aa5896fd408f4bc85168074aaf48674ce3e76694dec04323eca5b7"),
        ("ww-061", "b085b332c685d302e8ab6400111aabdc465d568b1c556f37bfd693c01aa10490"),
        ("ww-081", "0465d20f9fec125df53211a0fb0e654a86ec500f2b18491e74d2422b11599f78"),
    ]
    /// The flat still of ww-081's target of R03-G18-04, the same on iOS 26 and 27: docs/apps/wavefront-weaver/stills.
    static let flatDigest: String = "f4d7eff908cc6b4b617c7030b16cc0a8b2a0d2d4e44789ec063bfc3c9c45e0a4"
    /// The eighteen key titles, in table order.
    static let keyTitles: [String] = [
        "Next source", "Previous source", "Next mark", "Previous mark", "Move right", "Move left", "Move back",
        "Move forward", "Move up", "Move down", "Turn dial clockwise", "Turn dial counterclockwise", "Clear selection",
        "Undo", "Redo", "Restart level", "Check", "Reset view",
    ]
    /// The elements of ww-081 with their labels, selections and cells at the start, read from the stored level.
    static let objects: [(id: Int, label: String, selection: WeaveSelection, place: String)] = [
        (100, "Source 0", .source(0), "at (3, 3, 1)"), (101, "Source 1", .source(1), "at (3, 1, 0)"),
        (102, "Source 2", .source(2), "at (3, 1, 1)"), (400, "Target 0", .mark(.target(0)), "at (1, 1, 0)"),
        (401, "Target 1", .mark(.target(1)), "at (0, 1, 1)"),
        (500, "Forbidden cell 0", .mark(.forbidden(0)), "at (0, 2, 0)"),
        (501, "Forbidden cell 1", .mark(.forbidden(1)), "at (0, 1, 0)"),
        (502, "Forbidden cell 2", .mark(.forbidden(2)), "at (2, 0, 0)"),
    ]

    /// One level at its start play, compiled at tier 0, with its pickables.
    struct Fixture {
        let entry: WeaveCurriculumEntry
        let play: WavefrontWeaverPlay
        let snapshot: WavefrontSceneSnapshot
        let pickables: [Pickable]
        /// The tick of the events (0 before the first action).
        let tick: Int
        /// The level of the entry.
        var level: WavefrontWeaverLevel { entry.level }
        /// The number of sources.
        var sources: Int { entry.level.sourceCells.count }
    }

    /// A source with two controls, which these tests do not use.
    struct UnsuitableFixture: Error {
        /// The source index.
        let source: Int
    }

    // MARK: - Helpers

    /// `id` at its start play.
    static func fixture(_ id: String) throws -> Fixture {
        let entry: WeaveCurriculumEntry = try Lit.entry(id)
        let play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: entry.level)
        let snapshot: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(entry.level, state: play.state,
                                                                                        tier: 0)
        return Fixture(entry: entry, play: play, snapshot: snapshot,
                       pickables: WavefrontWeaverPicking.pickables(snapshot, level: entry.level), tick: play.tick ?? 0)
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: WavefrontWeaverInputView, log: OutputLog) {
        let view: WavefrontWeaverInputView = WavefrontWeaverInputView()
        let log: OutputLog = view.mountForTesting(viewport: viewport)
        view.update(level: fixture.level, snapshot: fixture.snapshot, play: fixture.play)
        return (view, log)
    }

    /// A fresh pure controller over `fixture`, framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture,
                         view: Vec2 = WavefrontWeaverInputTests.viewport) -> WavefrontWeaverInteraction {
        WavefrontWeaverInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                                   aspect: view.x / view.y)
    }

    /// The pure controller's output for `event`.
    static func handle(_ pure: inout WavefrontWeaverInteraction, _ event: PointerEvent, _ fixture: Fixture,
                       view: Vec2 = WavefrontWeaverInputTests.viewport) -> WeaveInteractionOutput {
        pure.handle(event, viewport: view, snapshot: fixture.snapshot, play: fixture.play, tick: fixture.tick)
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [WeaveInteractionOutput]) -> [WavefrontWeaverAction] {
        var out: [WavefrontWeaverAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// The feedback of `outputs`, in order.
    static func feedback(_ outputs: [WeaveInteractionOutput]) -> [WeaveFeedback] {
        var out: [WeaveFeedback] = []
        for output in outputs { out.append(contentsOf: output.feedback) }
        return out
    }

    /// Whether `said` announces a text that holds `words`.
    static func announces(_ said: [WeaveFeedback], _ words: String) -> Bool {
        for item in said {
            if case .announce(let text) = item, text.contains(words) { return true }
        }
        return false
    }

    /// The reading's words for the cell `cell`.
    static func place(_ cell: GridPoint) -> String { "at (\(cell.x), \(cell.y), \(cell.z))" }

    /// Checks that the view and the pure controller agree on every output, the selection, the pending step and the
    /// camera.
    static func checkParity(_ label: String, view: WavefrontWeaverInputView, log: OutputLog,
                            pure: WavefrontWeaverInteraction, outputs: [WeaveInteractionOutput]) {
        XCTAssertEqual(actions(log.outputs), actions(outputs), "\(label): actions")
        XCTAssertTrue(log.outputs == outputs, "\(label): outputs equal the pure controller's")
        XCTAssertEqual(view.interaction?.selection, pure.selection, "\(label): selection")
        XCTAssertEqual(view.interaction?.pending, pure.pending, "\(label): pending step")
        XCTAssertTrue(view.interaction?.camera == pure.camera, "\(label): camera")
    }

    /// The pick of `point` in `view` through `camera`.
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera,
                     view: Vec2 = WavefrontWeaverInputTests.viewport) -> WeavePick {
        WavefrontWeaverPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                    level: fixture.level, touchRadius: touchRadius)
    }

    /// The control of source `source`, one of the fixtures' sources with a single control, from the level's lists.
    static func control(of source: Int, _ fixture: Fixture) throws -> WeaveControl {
        let moves: Bool = !fixture.level.anchored.contains(source)
        let turns: Bool = !fixture.level.locked.contains(source)
        if moves && turns { throw UnsuitableFixture(source: source) }
        if moves { return .ball(source) }
        return turns ? .dial(source) : .fixed(source)
    }

    /// A view point that `pick` names as `control` in `view` through `camera`: the first projected triangle centroid
    /// of the pickables `ids` that is picked so.
    static func point(of control: WeaveControl, ids: [Int], _ fixture: Fixture, camera: OrbitCamera,
                      view: Vec2 = WavefrontWeaverInputTests.viewport) -> Vec2? {
        var worlds: [Vec3] = []
        for pickable in fixture.pickables where ids.contains(pickable.id) {
            guard case .mesh(let mesh) = pickable.shape else { continue }
            worlds.append(contentsOf: PickableSampling.centroids(of: mesh, limit: centroidLimit))
        }
        return PickableSampling.point(
            among: worlds, viewport: view, margin: margin,
            project: { (world: Vec3) -> Vec2? in SceneTestGeometry.screen(world, camera, view) },
            accepts: { (point: Vec2) -> Bool in
                pick(fixture, point, camera: camera, view: view) == .control(control)
            })
    }

    /// A view point that picks source `source` through `camera`.
    static func point(ofSource source: Int, _ fixture: Fixture, camera: OrbitCamera) throws -> Vec2 {
        let ids: [Int] = [WavefrontWeaverPicking.bodyBase + source, WavefrontWeaverPicking.dialBase + source,
                          WavefrontWeaverPicking.wholeBase + source]
        return try XCTUnwrap(point(of: try control(of: source, fixture), ids: ids, fixture, camera: camera),
                             "\(fixture.level.id): a view point picks source \(source)")
    }

    /// A point of a 12 × 12 grid over `view` that picks nothing through `camera`.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = WavefrontWeaverInputTests.viewport) throws -> Vec2 {
        let found: Vec2? = PickableSampling.gridPoint(
            viewport: view, margin: margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                pick(fixture, point, camera: camera, view: view) == .none
            })
        return try XCTUnwrap(found, "\(fixture.level.id): a view point picks nothing")
    }

    /// The cell of source `source` at the start.
    static func cell(_ source: Int, _ fixture: Fixture) -> GridPoint { fixture.play.state.positions[source] }

    /// The events of a drag that starts on source `source` and means `step`: `share` of the drawn step along its axis
    /// for a move, `share` × 1.5 step travels along screen x for a turn (a phone reads every dial as screen x).
    static func drag(_ source: Int, _ step: WeaveStep, _ fixture: Fixture, camera: OrbitCamera, t0: Double,
                     share: Double = 1, release: Bool) throws -> [PointerEvent] {
        let start: Vec2 = try point(ofSource: source, fixture, camera: camera)
        let travel: Vec2
        switch step {
        case .turn(let direction):
            travel = Vec2(Double(direction) * WeaveInputSettings.standard.stepTravel * 1.5 * share, 0)
        case .move(let axis):
            let at: GridPoint = cell(source, fixture)
            let from: Vec3 = WavefrontWeaverSceneCompiler.cellCentre(fixture.level, at)
            let unit: GridPoint = axis.unit
            let next: GridPoint = GridPoint(x: at.x + unit.x, y: at.y + unit.y, z: at.z + unit.z)
            let to: Vec3 = WavefrontWeaverSceneCompiler.cellCentre(fixture.level, next)
            let a: Vec2 = try XCTUnwrap(SceneTestGeometry.screen(from, camera, viewport), "the source is in front")
            let b: Vec2 = try XCTUnwrap(SceneTestGeometry.screen(to, camera, viewport), "the next cell is in front")
            travel = Vec2((b.x - a.x) * share, (b.y - a.y) * share)
        }
        return ScenePointerScript.drag(from: start, to: Vec2(start.x + travel.x, start.y + travel.y),
                                       moves: dragMoves, t0: t0, release: release)
    }

    /// The state after `step` of source `source` from the start by the Core alone.
    static func stepped(_ fixture: Fixture, _ source: Int, _ step: WeaveStep) throws -> WeaveState {
        let move: WeaveMove
        switch step {
        case .move(let axis): move = .move(source: source, axis: axis)
        case .turn(let direction):
            move = .turn(try XCTUnwrap(DialTurn(control: source, direction: direction), "a turn by ±1"))
        }
        return try XCTUnwrap(WavefrontWeaverField.applied(fixture.level, fixture.play.state, move),
                             "\(fixture.level.id): the rules allow the step")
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

    /// The vertices of a mesh, or the eight corners of a box (a mark is framed as a box); empty for other shapes.
    static func vertices(of shape: PickShape) -> [Vec3] {
        switch shape {
        case .mesh(let mesh):
            return mesh.positions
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
        var pure: WavefrontWeaverInteraction = makePure(fixture, view: view)
        let first: OrbitCamera = pure.camera
        let start: Vec2 = try emptyPoint(fixture, camera: first, view: view)
        let dx: Double = start.x < view.x / 2 ? 90 : -90
        for event in ScenePointerScript.drag(from: start, to: Vec2(start.x + dx, start.y), moves: dragMoves, t0: 1) {
            let output: WeaveInteractionOutput = handle(&pure, event, fixture, view: view)
            XCTAssertTrue(output.actions.isEmpty, "\(fixture.level.id): a camera drag sends no action")
        }
        XCTAssertFalse(pure.camera == first, "\(fixture.level.id): the drag moves the camera")
        return pure.camera
    }

    /// One offscreen frame of `host`, `edge` × `edge` pixels.
    static func still(_ host: RenderHost, edge: Int, time: Double = 0) throws -> StillImage {
        try host.renderOffscreen(width: edge, height: edge, time: time)
    }

    /// The SHA-256 of the PNG of `image`; nothing is written.
    static func digest(_ image: StillImage, id: String) throws -> String {
        try StillProbe.record(image, id: id, folder: nil)
    }

    /// The lit drawing of `fixture` at `state` (nil: its start), tier 0, beat 0 (no glow).
    static func litDrawing(_ fixture: Fixture, state: WeaveState? = nil) throws -> WavefrontWeaverLitDrawing {
        try Lit.drawing(fixture.entry, state: state ?? fixture.play.state, look: try Lit.look(0))
    }

    /// The pixel indices whose colour differs between two stills of one size.
    static func changedPixels(_ a: StillImage, _ b: StillImage) -> [Int] {
        var pixels: [Int] = []
        for pixel in 0..<(min(a.rgba.count, b.rgba.count) / 4) where !Lit.same(a, b, pixel) { pixels.append(pixel) }
        return pixels
    }

    /// The pixels of `changed` whose eight neighbours changed too, in an `edge` × `edge` image.
    static func innerPixels(_ changed: [Int], edge: Int) -> [Int] {
        let members: Set<Int> = Set(changed)
        var inner: [Int] = []
        for pixel in changed {
            let x: Int = pixel % edge
            let y: Int = pixel / edge
            guard x > 0, y > 0, x < edge - 1, y < edge - 1 else { continue }
            var whole: Bool = true
            for dy in -1...1 {
                for dx in -1...1 where !members.contains((y + dy) * edge + x + dx) { whole = false }
            }
            if whole { inner.append(pixel) }
        }
        return inner
    }

    // MARK: - Input view (T-R03G1806-041)

    func testTouchesReachTheController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let camera: OrbitCamera = Self.makePure(fixture).camera

        // A tap on each source and on the first mark a view point picks selects and reads it; it sends nothing.
        var taps: [(point: Vec2, selection: WeaveSelection, place: String)] = []
        for k in 0..<fixture.sources {
            taps.append((try Self.point(ofSource: k, fixture, camera: camera), .source(k), Self.objects[k].place))
        }
        var marked: Bool = false
        for object in Self.objects where !marked {
            guard case .mark(let mark) = object.selection else { continue }
            guard let point: Vec2 = Self.point(of: .mark(mark), ids: [object.id], fixture, camera: camera) else {
                continue
            }
            taps.append((point, object.selection, object.place))
            marked = true
        }
        XCTAssertTrue(marked, "a view point picks a mark")
        for tap in taps {
            let mounted: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
            var pure: WavefrontWeaverInteraction = Self.makePure(fixture)
            var outputs: [WeaveInteractionOutput] = []
            for event in ScenePointerScript.tap(at: tap.point, t0: 1) {
                mounted.view.send(event)
                outputs.append(Self.handle(&pure, event, fixture))
            }
            mounted.view.time(now: 3)
            if let timed: WeaveInteractionOutput = pure.deliveredTime(now: 3) { outputs.append(timed) }
            let label: String = "tap \(tap.selection)"
            XCTAssertEqual(mounted.view.interaction?.selection, tap.selection, "\(label): selected")
            XCTAssertTrue(Self.actions(mounted.log.outputs).isEmpty, "\(label): no action")
            XCTAssertTrue(Self.announces(Self.feedback(mounted.log.outputs), tap.place), "\(label): read out")
            Self.checkParity(label, view: mounted.view, log: mounted.log, pure: pure, outputs: outputs)
        }

        // A tap on nothing clears a selection and says nothing.
        let cleared: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
        cleared.view.perform(.nextSource)
        XCTAssertEqual(cleared.view.interaction?.selection, .source(0), "a source is selected first")
        let before: Int = cleared.log.outputs.count
        for event in ScenePointerScript.tap(at: try Self.emptyPoint(fixture, camera: camera), t0: 1) {
            cleared.view.send(event)
        }
        cleared.view.time(now: 3)
        XCTAssertNil(cleared.view.interaction?.selection, "a tap on nothing clears the selection")
        XCTAssertTrue(Self.feedback(Array(cleared.log.outputs.dropFirst(before))).isEmpty, "and says nothing")

        // A drag shows its step and sends it once on release; cancelled before release it sends nothing.
        let drags: [(source: Int, step: WeaveStep, action: WavefrontWeaverAction)] = [
            (1, .move(.minusY), .move(source: "s1", axis: LatticeAxis.minusY.rawValue, tick: 0)),
            (0, .turn(1), .turn(source: "s0", direction: 1, tick: 0)),
        ]
        for item in drags {
            for cancelled in [false, true] {
                let label: String = "drag \(item.source) \(item.step)\(cancelled ? " cancelled" : "")"
                let events: [PointerEvent] = try Self.drag(item.source, item.step, fixture, camera: camera, t0: 10,
                                                           release: !cancelled)
                let want: WeaveState = try Self.stepped(fixture, item.source, item.step)
                let mounted: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
                var pure: WavefrontWeaverInteraction = Self.makePure(fixture)
                var outputs: [WeaveInteractionOutput] = []
                for (index, event) in events.enumerated() {
                    mounted.view.send(event)
                    outputs.append(Self.handle(&pure, event, fixture))
                    guard index == Self.dragMoves else { continue }
                    let held: WeavePendingStep = WeavePendingStep(source: item.source, step: item.step)
                    XCTAssertEqual(mounted.view.interaction?.pending, held, "\(label): pending")
                    XCTAssertEqual(mounted.view.interaction?.previewState(fixture.play), want, "\(label): preview")
                    XCTAssertEqual(mounted.view.interaction?.selection, .source(item.source), "\(label): selected")
                    XCTAssertTrue(Self.actions(mounted.log.outputs).isEmpty, "\(label): nothing sent before release")
                }
                if cancelled {
                    mounted.view.cancelGesture()
                    outputs.append(pure.cancel())
                }
                let sent: [WavefrontWeaverAction] = cancelled ? [] : [item.action]
                XCTAssertEqual(Self.actions(mounted.log.outputs), sent, "\(label): actions")
                XCTAssertNil(mounted.view.interaction?.pending, "\(label): nothing pending afterwards")
                XCTAssertNil(mounted.view.interaction?.previewState(fixture.play), "\(label): no preview afterwards")
                Self.checkParity(label, view: mounted.view, log: mounted.log, pure: pure, outputs: outputs)
            }
        }
        try checkHandBackAndSettings(fixture, camera: camera)
    }

    /// After an applied move the handed-back play and snapshot keep the selection and move the element; new settings
    /// act in the running interaction from the next event.
    func checkHandBackAndSettings(_ fixture: Fixture, camera: OrbitCamera) throws {
        let mounted: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
        let view: WavefrontWeaverInputView = mounted.view
        for event in try Self.drag(1, .move(.minusY), fixture, camera: camera, t0: 1, share: 0.7, release: true) {
            view.send(event)
        }
        let action: WavefrontWeaverAction = try XCTUnwrap(Self.actions(mounted.log.outputs).first,
                                                          "0.7 of a step sends the move")
        let old: SceneFrame = try XCTUnwrap(
            view.elementModel().first { (entry: SceneElement) -> Bool in entry.id == 101 }?.frame, "source 1's frame")
        var play: WavefrontWeaverPlay = fixture.play
        if case .failure(let rejection) = play.apply(action) { XCTFail("the move is refused: \(rejection)") }
        let next: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(fixture.level, state: play.state,
                                                                                    tier: 0)
        view.update(level: fixture.level, snapshot: next, play: play, tick: 1)
        XCTAssertEqual(view.tick, 1, "the caller's tick")
        XCTAssertEqual(view.interaction?.selection, .source(1), "the selection stays")
        let element: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: view)[101]
        let value: String = element?.accessibilityValue ?? ""
        XCTAssertTrue(value.contains(Self.place(GridPoint(x: 3, y: 0, z: 0))), "the new cell is read: \(value)")
        let new: SceneFrame = try XCTUnwrap(
            view.elementModel().first { (entry: SceneElement) -> Bool in entry.id == 101 }?.frame, "source 1's frame")
        XCTAssertFalse(new == old, "the element follows its source")

        let strict: WeaveInputSettings = try WeaveInputSettings(moveFraction: 1)
        let second: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
        second.view.perform(.nextSource)
        second.view.setSettings(strict)
        XCTAssertEqual(second.view.settings, strict, "the view's settings")
        XCTAssertEqual(second.view.interaction?.settings, strict, "the running interaction's settings")
        XCTAssertEqual(second.view.interaction?.selection, .source(0), "the selection stays")
        for event in try Self.drag(1, .move(.minusY), fixture, camera: camera, t0: 1, share: 0.7, release: true) {
            second.view.send(event)
        }
        XCTAssertTrue(Self.actions(second.log.outputs).isEmpty, "0.7 of a step is too short at a fraction of 1")
    }

    func testKeysReachTheController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let mounted: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
        let view: WavefrontWeaverInputView = mounted.view
        XCTAssertEqual(view.accessibilityIdentifier, "wavefront-weaver-input")
        XCTAssertEqual(view.tick, 0, "the tick before the first action")

        // The table: eighteen keys, each with its title.
        let keys: [UIKeyCommand] = view.keyCommands ?? []
        let bindings: [SceneKeyBinding<WeaveKeyCommand>] = WavefrontWeaverInputMap.bindings
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("c", []), ("c", .shift), (UIKeyCommand.inputRightArrow, []),
            (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputUpArrow, []), (UIKeyCommand.inputDownArrow, []),
            ("]", []), ("[", []), (".", []), (",", []), (UIKeyCommand.inputEscape, []), ("z", .command),
            ("z", shiftCommand), ("r", .command), (" ", []), ("0", []),
        ]
        var names: Set<String> = []
        var titles: [String] = []
        for key in keys {
            names.insert(SceneAccessibilityProbe.keyName(key.input ?? "", key.modifierFlags))
            titles.append(key.title)
        }
        XCTAssertEqual(table.count, 18, "eighteen rows")
        XCTAssertEqual(keys.count, table.count, "one key command per row")
        XCTAssertEqual(names, SceneAccessibilityProbe.keyNames(table), "the key table")
        XCTAssertEqual(titles.sorted(), Self.keyTitles.sorted(), "the key titles")
        XCTAssertEqual(WavefrontWeaverInputView.title(.turn(direction: 0)), "Turn dial", "a turn without a direction")

        // Every command through its own key, with the selection expected after it, by hand: source 0 is anchored and
        // turns, source 1 moves and is locked, source 2 is anchored and turns; 2 targets, then 3 forbidden cells.
        let none: WeaveSelection? = nil
        let steps: [(command: WeaveKeyCommand, selection: WeaveSelection?)] = [
            (.move(.plusX), none), (.nextSource, .source(0)), (.move(.plusX), .source(0)),
            (.turn(direction: 1), .source(0)), (.nextSource, .source(1)), (.move(.plusX), .source(1)),
            (.move(.minusX), .source(1)), (.move(.plusY), .source(1)), (.move(.minusY), .source(1)),
            (.move(.plusZ), .source(1)), (.move(.minusZ), .source(1)), (.turn(direction: -1), .source(1)),
            (.nextSource, .source(2)), (.turn(direction: -1), .source(2)), (.nextSource, .source(0)),
            (.previousSource, .source(2)), (.clearSelection, none), (.previousSource, .source(2)),
            (.nextMark, .mark(.target(0))), (.move(.plusX), .mark(.target(0))), (.nextMark, .mark(.target(1))),
            (.nextMark, .mark(.forbidden(0))), (.nextMark, .mark(.forbidden(1))), (.nextMark, .mark(.forbidden(2))),
            (.nextMark, .mark(.target(0))), (.previousMark, .mark(.forbidden(2))), (.clearSelection, none),
            (.previousMark, .mark(.forbidden(2))), (.clearSelection, none), (.undo, none), (.redo, none),
            (.restart, none), (.check, none), (.resetView, none),
        ]
        var pure: WavefrontWeaverInteraction = Self.makePure(fixture)
        var outputs: [WeaveInteractionOutput] = []
        var used: Set<String> = []
        for (index, step) in steps.enumerated() {
            let label: String = "step \(index) \(step.command)"
            guard let key: UIKeyCommand = SceneAccessibilityProbe.key(for: step.command, in: keys, bindings: bindings),
                  let routed: WeaveKeyCommand = SceneKeyCommands.command(of: key, in: bindings) else {
                XCTFail("\(label): no key")
                continue
            }
            XCTAssertEqual(key.title, WavefrontWeaverInputView.title(step.command), "\(label): title")
            used.insert(key.title)
            view.perform(routed)
            outputs.append(pure.command(step.command, play: fixture.play, tick: fixture.tick))
            XCTAssertEqual(view.interaction?.selection, step.selection, "\(label): the selection")
        }
        XCTAssertEqual(used, Set(Self.keyTitles), "every key was used")

        // Source 0 sends its turn, source 1 its six moves (the rules judge them), source 2 its turn; nothing else.
        var wanted: [WavefrontWeaverAction] = [.turn(source: "s0", direction: 1, tick: 0)]
        let axes: [LatticeAxis] = [.plusX, .minusX, .plusY, .minusY, .plusZ, .minusZ]
        for axis in axes { wanted.append(.move(source: "s1", axis: axis.rawValue, tick: 0)) }
        wanted.append(.turn(source: "s2", direction: -1, tick: 0))
        wanted.append(contentsOf: [.undo(tick: 0), .redo(tick: 0), .restart(tick: 0), .commit(tick: 0)])
        XCTAssertEqual(Self.actions(mounted.log.outputs), wanted, "the actions of the key sequence")
        let said: [WeaveFeedback] = Self.feedback(mounted.log.outputs)
        XCTAssertTrue(said.contains(.announce("Select a source first")), "a move without a source says so")
        XCTAssertTrue(said.contains(.announce("Source 0 is anchored")), "a move of an anchored source says so")
        XCTAssertTrue(said.contains(.announce("The dial of source 1 is locked")), "a turn of a locked dial says so")
        var locks: Int = 0
        for item in said where item == .cue(.lockSource) { locks += 1 }
        XCTAssertEqual(locks, 2, "one lock cue for each")
        for object in Self.objects { XCTAssertTrue(Self.announces(said, object.place), "\(object.label) is read out") }
        Self.checkParity("keys", view: view, log: mounted.log, pure: pure, outputs: outputs)
        print("PROBE input-keys \(Self.inputID) keys=\(keys.count) commands=\(steps.count)")
    }

    func testElementsAndTheirActions() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let view: WavefrontWeaverInputView = Self.makeView(fixture).view
        let controls: [ObjectControl] = WavefrontWeaverInputMap.controls(level: fixture.level, play: fixture.play)
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        XCTAssertEqual(controls.count, Self.objects.count, "one control per source and mark")
        XCTAssertEqual(elements.count, Self.objects.count, "one element per source and mark")
        let history: Set<String> = ["Undo", "Redo", "Restart", "Check"]
        let moves: Set<String> = ["Move right", "Move left", "Move back", "Move forward", "Move up", "Move down"]
        for object in Self.objects {
            let element: UIAccessibilityElement = try XCTUnwrap(elements[object.id], "\(object.label) has an element")
            XCTAssertEqual(element.accessibilityLabel, object.label, "element \(object.id): label")
            let value: String = element.accessibilityValue ?? ""
            XCTAssertTrue(value.contains(object.place), "\(object.label): \(value)")
            let names: [String] = SceneAccessibilityProbe.actionNames(of: element)
            let want: Set<String> = object.id == 101 ? history.union(moves) : history
            XCTAssertEqual(Set(names), want, "\(object.label): actions")
            XCTAssertEqual(names.count, want.count, "\(object.label): each action once")
        }
        let failures: [String] = SceneAccessibilityProbe.elementFailures(
            Self.inputID, controls: controls, elements: elements, model: view.elementModel(),
            traits: { (control: ObjectControl) -> UIAccessibilityTraits in
                switch control.id {
                case 100, 102: return .adjustable
                case 101: return .button
                default: return .staticText
                }
            }, touchTarget: Self.touchTarget, tolerance: Self.frameTolerance)
        for failure in failures { XCTFail(failure) }

        // Each action on the UIKit element, through the view's entry and on the pure controller.
        let up: WavefrontWeaverAction = .turn(source: "s0", direction: 1, tick: 0)
        let down: WavefrontWeaverAction = .turn(source: "s0", direction: -1, tick: 0)
        let back: WavefrontWeaverAction = .move(source: "s1", axis: LatticeAxis.plusY.rawValue, tick: 0)
        let raise: WavefrontWeaverAction = .move(source: "s1", axis: LatticeAxis.plusZ.rawValue, tick: 0)
        let cases: [(name: String, control: Int, steps: [ControlAction], sent: [WavefrontWeaverAction],
                     selection: WeaveSelection?)] = [
            ("source 0 both ways", 100, [.increment, .decrement], [up, down], .source(0)),
            ("source 1 moves", 101, [.named("Move back"), .named("Move up")], [back, raise], .source(1)),
            ("source 1 activate", 101, [.activate], [], .source(1)),
            ("target 1 activate", 401, [.activate], [], .mark(.target(1))),
            ("forbidden cell 2 activate", 502, [.activate], [], .mark(.forbidden(2))),
            ("Undo", 101, [.named("Undo")], [.undo(tick: 0)], nil),
            ("Redo", 400, [.named("Redo")], [.redo(tick: 0)], nil),
            ("Restart", 500, [.named("Restart")], [.restart(tick: 0)], nil),
            ("Check", 102, [.named("Check")], [.commit(tick: 0)], nil),
        ]
        for access in cases {
            let byElement: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
            let byEntry: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
            var pure: WavefrontWeaverInteraction = Self.makePure(fixture)
            let driven: (outputs: [WeaveInteractionOutput], trace: [AccessibilityStepTrace]) =
                SceneAccessibilityProbe.driveAccessibility(access.steps, control: access.control,
                                                           byElement: byElement.view, byEntry: byEntry.view,
                                                           pure: &pure, state: fixture.play, tick: fixture.tick)
            for record in driven.trace {
                XCTAssertTrue(record.elementFound, "\(access.name): element \(access.control)")
                if case .named(let name) = record.step {
                    XCTAssertEqual(record.offered, true, "\(access.name): the element offers \(name)")
                }
            }
            XCTAssertEqual(Self.actions(byElement.log.outputs), access.sent, "\(access.name): actions")
            XCTAssertEqual(byElement.view.interaction?.selection, access.selection, "\(access.name): selection")
            Self.checkParity("\(access.name) by element", view: byElement.view, log: byElement.log, pure: pure,
                             outputs: driven.outputs)
            Self.checkParity("\(access.name) by entry", view: byEntry.view, log: byEntry.log, pure: pure,
                             outputs: driven.outputs)
            guard access.steps == [.activate] else { continue }
            for object in Self.objects where object.id == access.control {
                XCTAssertTrue(Self.announces(Self.feedback(byElement.log.outputs), object.place),
                              "\(access.name): the reading is announced")
            }
        }

        // A camera drag sends nothing; the container then offers "Reset view", which returns the authored view.
        let mounted: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
        let pure: WavefrontWeaverInteraction = Self.makePure(fixture)
        XCTAssertFalse(mounted.view.showsResetView, "no Reset view at the authored view")
        let start: Vec2 = try Self.emptyPoint(fixture, camera: pure.camera)
        let dx: Double = start.x < Self.viewport.x / 2 ? 60 : -60
        let events: [PointerEvent] = ScenePointerScript.drag(from: start, to: Vec2(start.x + dx, start.y),
                                                             moves: Self.dragMoves, t0: 20)
        let dragged: CameraDragResult = SceneAccessibilityProbe.checkCameraDrag(
            Self.inputID, events: events, view: mounted.view, log: mounted.log, pure: pure, viewport: Self.viewport,
            snapshot: fixture.snapshot, state: fixture.play, tick: fixture.tick, authored: pure.camera,
            hasAction: { (output: WeaveInteractionOutput) -> Bool in !output.actions.isEmpty })
        for failure in dragged.failures { XCTFail(failure) }
        XCTAssertTrue(dragged.reset, "Reset view is offered after the drag")
        print("PROBE input-elements \(Self.inputID) elements=\(elements.count)")
    }

    func testObjectOutsideTheViewHasNoElement() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let mounted: (view: WavefrontWeaverInputView, log: OutputLog) = Self.makeView(fixture)
        let view: WavefrontWeaverInputView = mounted.view
        var all: Set<Int> = []
        for object in Self.objects { all.insert(object.id) }
        XCTAssertEqual(Set(view.elementIDs), all, "every object has an element at the authored view")

        // Zoomed to the nearest distance, then turned by a drag that starts on anything but a source.
        let authored: OrbitCamera = try XCTUnwrap(view.interaction, "a controller").camera
        let anchor: Vec2 = try Self.emptyPoint(fixture, camera: authored)
        for event in Self.pinch(at: anchor, from: 60, to: 480, t0: 5) { view.send(event) }
        let near: WavefrontWeaverInteraction = try XCTUnwrap(view.interaction, "a controller")
        XCTAssertEqual(near.orbit.distance, near.orbit.limits.distance.lowerBound, "the nearest distance")
        let start: Vec2 = try XCTUnwrap(PickableSampling.gridPoint(
            viewport: Self.viewport, margin: Self.margin, steps: 12, accepts: { (point: Vec2) -> Bool in
                switch Self.pick(fixture, point, camera: near.camera) {
                case .none, .blocker, .control(.mark): return true
                case .control: return false
                }
            }), "a view point that is no source")
        for event in ScenePointerScript.drag(from: start, step: Vec2(20, 30), moves: Self.dragMoves, t0: 10) {
            view.send(event)
        }
        let turned: WavefrontWeaverInteraction = try XCTUnwrap(view.interaction, "a controller")
        XCTAssertFalse(turned.orbit.yaw == near.orbit.yaw, "the drag turns the view")
        XCTAssertTrue(Self.actions(mounted.log.outputs).isEmpty, "looking round sends nothing")

        let kept: Set<Int> = Set(SceneAccessibilityProbe.elements(of: view).keys)
        let outside: Set<Int> = all.subtracting(kept)
        XCTAssertFalse(outside.isEmpty, "the zoom pushes an object out of the view")
        let framing: [Pickable] = WavefrontWeaverPicking.elementPickables(fixture.snapshot, level: fixture.level)
        for object in Self.objects where outside.contains(object.id) {
            // By an own projection, no vertex of an object without an element lies in the view.
            var vertices: Int = 0
            var inside: Int = 0
            for pickable in framing where pickable.id == object.id {
                let corners: [Vec3] = Self.vertices(of: pickable.shape)
                vertices += corners.count
                for vertex in corners {
                    let projected: Vec2? = SceneTestGeometry.screen(vertex, turned.camera, Self.viewport)
                    guard let at: Vec2 = projected else { continue }
                    if SceneTestGeometry.inside(at, Self.viewport, margin: 0) { inside += 1 }
                }
            }
            XCTAssertGreaterThan(vertices, 0, "\(object.label): its own vertices are framed")
            XCTAssertEqual(inside, 0, "\(object.label): \(inside) vertices lie in the view")

            // The keys still reach it and read it; the camera stays, so it still has no element.
            view.perform(.clearSelection)
            var command: WeaveKeyCommand = .nextMark
            if case .source = object.selection { command = .nextSource }
            var presses: Int = 0
            while view.interaction?.selection != object.selection, presses < Self.objects.count {
                view.perform(command)
                presses += 1
            }
            XCTAssertEqual(view.interaction?.selection, object.selection, "\(object.label): reached by key")
            let last: [WeaveFeedback] = mounted.log.outputs.last?.feedback ?? []
            XCTAssertTrue(Self.announces(last, object.place), "\(object.label): read out")
            XCTAssertNil(SceneAccessibilityProbe.elements(of: view)[object.id], "\(object.label): still no element")
        }
        XCTAssertTrue(SceneAccessibilityProbe.containerNames(of: view).contains("Reset view"), "Reset view is offered")
        view.performAccessibility(id: SceneAccessibility.resetViewID, action: .activate)
        XCTAssertTrue(view.interaction?.camera == authored, "Reset view returns the authored view")
        let restored: Set<Int> = Set(SceneAccessibilityProbe.elements(of: view).keys)
        XCTAssertEqual(restored, all, "Reset view brings every element back")
        print("PROBE input-outside \(Self.inputID) outside=\(outside.sorted())")
    }

    // MARK: - One camera (T-R03G1806-041)

    func testPictureAndPickingShareTheCamera() throws {
        let size: Int = Self.cameraSize
        let view: Vec2 = Vec2(Double(size), Double(size))
        for id in ["ww-001", "ww-081"] {
            let fixture: Fixture = try Self.fixture(id)
            let drawing: WavefrontWeaverLitDrawing = try Self.litDrawing(fixture)
            let host: RenderHost = try RenderHost(scene: drawing)
            let unset: StillImage = try Self.still(host, edge: size)
            XCTAssertGreaterThan(StillProbe.litPixels(unset), 0, "\(id): the first frame shows the scene")
            drawing.camera = Self.makePure(fixture, view: view).camera
            let explicit: StillImage = try Self.still(host, edge: size)
            XCTAssertTrue(explicit == unset, "\(id): the controller's first camera gives the bytes of nil")

            let camera: OrbitCamera = try Self.orbitedCamera(fixture, edge: size)
            drawing.camera = camera
            let orbited: StillImage = try Self.still(host, edge: size)
            XCTAssertFalse(orbited == unset, "\(id): an orbited camera changes the picture")
            var seen: Int = 0
            for k in 0..<fixture.sources {
                drawing.setHighlight(WeaveHighlight(.source(k)), gain: Self.gain)
                let lit: StillImage = try Self.still(host, edge: size)
                let changed: [Int] = Self.changedPixels(lit, orbited)
                let inner: [Int] = Self.innerPixels(changed, edge: size)
                let wanted: WeavePick = .control(try Self.control(of: k, fixture))
                let stride: Int = max(1, inner.count / Self.pickLimit)
                var picked: Int = 0
                var wrong: [String] = []
                var index: Int = 0
                while index < inner.count {
                    let x: Double = Double(inner[index] % size) + 0.5
                    let y: Double = Double(inner[index] / size) + 0.5
                    let hit: WeavePick = Self.pick(fixture, Vec2(x, y), camera: camera, view: view)
                    if hit != wanted { wrong.append("(\(x), \(y)) \(hit)") }
                    picked += 1
                    index += stride
                }
                if picked > 0 { seen += 1 }
                print("PROBE input-camera \(id) source=\(k) changed=\(changed.count) picked=\(picked) "
                      + "wrong=\(wrong.count)")
                XCTAssertTrue(wrong.isEmpty, "\(id): source \(k) is picked as something else: \(wrong)")
            }
            XCTAssertGreaterThan(seen, 0, "\(id): a lit source is compared")

            drawing.setHighlight(nil, gain: Self.gain)
            drawing.camera = nil
            let back: StillImage = try Self.still(host, edge: size)
            XCTAssertTrue(back == unset, "\(id): nil restores the authored picture")
            XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
            XCTAssertNil(drawing.codeReason, "\(id): \(drawing.codeReason ?? "")")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            Lit.finish(host, "\(id) camera")
        }
    }

    func testFallbackDrawsWithTheControllersCamera() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let size: Int = Self.stillSize
        let camera: OrbitCamera = try Self.orbitedCamera(fixture, edge: size)
        let next: WeaveState = try Self.stepped(fixture, 1, .move(.minusY))
        let nextSnapshot: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(fixture.level, state: next,
                                                                                           tier: 0)

        // The references: the flat drawing itself with the authored view, and with the orbited camera before and after
        // the step.
        let flat: WavefrontWeaverGeometryDrawing = WavefrontWeaverGeometryDrawing(snapshot: fixture.snapshot)
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let authored: StillImage = try Self.still(flatHost, edge: size)
        flat.camera = camera
        let orbited: StillImage = try Self.still(flatHost, edge: size)
        flat.update(nextSnapshot)
        let orbitedNext: StillImage = try Self.still(flatHost, edge: size)
        XCTAssertNil(flat.failureReason, "\(flat.failureReason ?? "")")
        Lit.finish(flatHost, "flat references")
        XCTAssertGreaterThan(StillProbe.litPixels(orbited), 0, "the flat scene is not empty")
        XCTAssertFalse(orbited == authored, "the flat scene follows the camera")
        XCTAssertFalse(orbitedNext == orbited, "the step changes the flat scene")

        // (a) A fallback that starts after the orbit, and (b) gets a new state after it.
        let late: WavefrontWeaverLitDrawing = try Self.litDrawing(fixture)
        late.failSetupForTesting = true
        late.camera = camera
        let lateHost: RenderHost = try RenderHost(scene: late)
        let made: StillImage = try Self.still(lateHost, edge: size)
        XCTAssertNotNil(late.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertTrue(made == orbited, "a fallback started after the orbit has its camera")
        late.update(state: next)
        let handed: StillImage = try Self.still(lateHost, edge: size)
        XCTAssertTrue(handed == orbitedNext, "a state given after the orbit keeps the camera")
        XCTAssertNil(lateHost.lastError, "\(String(describing: lateHost.lastError))")
        Lit.finish(lateHost, "fallback after the orbit")

        // (c) A fallback that runs already when the camera moves; it draws no highlight.
        let early: WavefrontWeaverLitDrawing = try Self.litDrawing(fixture)
        early.failSetupForTesting = true
        let earlyHost: RenderHost = try RenderHost(scene: early)
        let before: StillImage = try Self.still(earlyHost, edge: size)
        XCTAssertNotNil(early.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertTrue(before == authored, "without a camera the fallback draws the authored view")
        early.camera = camera
        early.setHighlight(WeaveHighlight(.source(1)), gain: Self.gain)
        let after: StillImage = try Self.still(earlyHost, edge: size)
        XCTAssertTrue(after == orbited, "a camera set later reaches the fallback, a highlight does not")
        early.camera = nil
        let back: StillImage = try Self.still(earlyHost, edge: size)
        XCTAssertTrue(back == authored, "nil returns the fallback to the authored view")
        XCTAssertNil(earlyHost.lastError, "\(String(describing: earlyHost.lastError))")
        Lit.finish(earlyHost, "fallback before the orbit")

        // (d) With no camera set, the target's fallback is the picture of R03-G18-04.
        let plain: WavefrontWeaverLitDrawing = try Self.litDrawing(fixture, state: fixture.entry.target)
        plain.failSetupForTesting = true
        let plainHost: RenderHost = try RenderHost(scene: plain)
        let hex: String = try Self.digest(try Self.still(plainHost, edge: size), id: Self.inputID)
        XCTAssertNotNil(plain.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertEqual(hex, Self.flatDigest, "the stored flat still")
        Lit.finish(plainHost, "fallback without a camera")
    }

    // MARK: - Stills (T-R03G1806-041)

    func testUnselectedLitFramesAreUnchanged() throws {
        let runtime: String = UIDevice.current.systemVersion
        let recorded: Bool = runtime == "27" || runtime.hasPrefix("27.")
        for item in Self.litDigests {
            let id: String = item.id
            let entry: WeaveCurriculumEntry = try Lit.entry(id)
            let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
                entry, state: entry.target, tier: 0)
            let host: RenderHost = try RenderHost(scene: final.scene)
            let plain: StillImage = try Self.still(host, edge: Self.stillSize)
            let hex: String = try Self.digest(plain, id: id)
            print("PROBE input-unselected \(id) \(runtime) compared=\(recorded) sha256=\(hex)")
            if recorded { XCTAssertEqual(hex, item.sha256, "\(id): the lit still of R03-G18-05") }
            let source: WeaveHighlight = WeaveHighlight(.source(0))
            final.drawing.setHighlight(source, gain: 0)
            let dark: StillImage = try Self.still(host, edge: Self.stillSize)
            XCTAssertTrue(dark == plain, "\(id): a gain of 0 draws the plain picture")
            final.drawing.setHighlight(source, gain: Self.gain)
            let lit: StillImage = try Self.still(host, edge: Self.stillSize)
            XCTAssertFalse(lit == plain, "\(id): a highlight shows")
            final.drawing.setHighlight(nil, gain: Self.gain)
            let cleared: StillImage = try Self.still(host, edge: Self.stillSize)
            XCTAssertTrue(cleared == plain, "\(id): nothing selected draws the plain picture")
            XCTAssertNil(final.drawing.fallbackReason, "\(id): \(final.drawing.fallbackReason ?? "")")
            XCTAssertNil(final.scene.lastError, "\(id): \(String(describing: final.scene.lastError))")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            Lit.finish(host, "\(id) unselected")
        }
    }

    /// The drawn state the pure controller wants while the drag of `step` on source `source` is held in the phone's
    /// view.
    static func heldState(_ fixture: Fixture, source: Int, step: WeaveStep) throws -> WeaveDrawnState {
        let id: String = fixture.level.id
        var pure: WavefrontWeaverInteraction = makePure(fixture)
        for event in try drag(source, step, fixture, camera: pure.camera, t0: 1, release: false) {
            _ = handle(&pure, event, fixture)
        }
        XCTAssertEqual(pure.pending, WeavePendingStep(source: source, step: step), "\(id): the step is pending")
        let state: WeaveDrawnState = pure.drawnState(fixture.play)
        XCTAssertEqual(state.state, try stepped(fixture, source, step), "\(id): the state after the step")
        XCTAssertEqual(state.highlight, WeaveHighlight(.source(source)), "\(id): the source stays lit")
        XCTAssertEqual(state.levelFingerprint, fixture.level.fingerprint, "\(id): the level's fingerprint")
        return state
    }

    func testSelectionPendingAndMarkStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.stillSize
        for item in Self.stillCases {
            let id: String = item.id
            let fixture: Fixture = try Self.fixture(id)
            let held: WeaveDrawnState = try Self.heldState(fixture, source: item.source, step: item.step)
            let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
                fixture.entry, state: fixture.play.state, tier: 0)
            let host: RenderHost = try RenderHost(scene: final.scene)
            let plain: StillImage = try Self.still(host, edge: size)
            final.drawing.setHighlight(WeaveHighlight(.source(item.source)), gain: Self.gain)
            let selection: StillImage = try Self.still(host, edge: size)
            final.drawing.setHighlight(WeaveHighlight(.mark(.target(0))), gain: Self.gain)
            let mark: StillImage = try Self.still(host, edge: size)
            final.drawing.update(state: held.state)
            final.drawing.setHighlight(held.highlight, gain: Self.gain)
            let pending: StillImage = try Self.still(host, edge: size)
            XCTAssertEqual(final.drawing.snapshot.state, held.state, "\(id): the pending step is drawn")
            XCTAssertNil(final.drawing.sceneReason, "\(id): \(final.drawing.sceneReason ?? "")")
            XCTAssertNil(final.drawing.fallbackReason, "\(id): \(final.drawing.fallbackReason ?? "")")
            XCTAssertNil(final.scene.lastError, "\(id): \(String(describing: final.scene.lastError))")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            Lit.finish(host, "\(id) input stills")

            XCTAssertFalse(pending == selection, "\(id): the pending still shows the step, not only the selection")
            XCTAssertFalse(mark == selection, "\(id): the mark is lit, not the source")
            for lit in [selection, mark] {
                let pixels: [Int] = Self.changedPixels(lit, plain)
                XCTAssertFalse(pixels.isEmpty, "\(id): the highlight shows")
                let high: Double = PixelStatistics.encodedLuminance(lit.rgba, pixels: pixels)
                let low: Double = PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
                print("PROBE input-highlight \(id) rise=\(String(format: "%.4f", high - low)) pixels=\(pixels.count)")
                XCTAssertGreaterThan(high, low, "\(id): the highlight is brighter")
            }
            let stills: [(kind: String, image: StillImage)] = [
                ("selection", selection), ("pending", pending), ("mark", mark),
            ]
            for still in stills {
                let name: String = "\(id)-\(still.kind)"
                XCTAssertTrue(still.image.width == size && still.image.height == size, "\(name): the size")
                let hex: String = try StillProbe.publish(still.image, probe: "input-still", id: name, folder: folder)
                XCTAssertEqual(hex.count, 64, "\(name): a SHA-256 digest")
            }
        }
    }

    // MARK: - Pacing (T-R03G1806-046)

    /// Who asks for the drawn states of a pacing run.
    enum Script: String, CaseIterable {
        /// A finger between two states, a new one on every frame.
        case scrub
        /// A move, then undo and redo, one accepted action on every frame.
        case burst
        /// The stored solution, then restart; the next step only when the driver is ready.
        case replay
        /// Highlights of a hint, one after the other; the next one only when the driver is ready.
        case hint
    }

    /// The requests of one script on ww-058, frame by frame.
    struct Requests {
        let script: Script
        let fixture: Fixture
        /// A controller with source 0 selected.
        let controller: WavefrontWeaverInteraction
        /// The start and the step +x of source 0, both with source 0 lit.
        let ends: [WeaveDrawnState]
        var play: WavefrontWeaverPlay
        var wanted: WeaveDrawnState
        /// The steps a replay or a hint gave, in order.
        var given: [WeaveDrawnState] = []
        private var step: Int = 0

        /// The requests of `script`.
        @MainActor
        init(_ script: Script, _ fixture: Fixture) throws {
            var pure: WavefrontWeaverInteraction = WavefrontWeaverInputTests.makePure(fixture)
            _ = pure.command(.nextSource, play: fixture.play, tick: 0)
            self.script = script
            self.fixture = fixture
            controller = pure
            play = fixture.play
            ends = try WavefrontWeaverInputTests.scrubEnds(fixture)
            wanted = pure.drawnState(fixture.play)
        }

        /// The state wanted on `frame`; `ready` is the driver's answer for that frame.
        @MainActor
        mutating func next(_ frame: Int, ready: Bool) {
            guard frame > 0 else { return }
            switch script {
            case .scrub:
                wanted = ends[frame % 2]
            case .burst:
                let cycle: [WavefrontWeaverAction] = [
                    .move(source: "s0", axis: LatticeAxis.plusX.rawValue, tick: frame), .undo(tick: frame),
                    .redo(tick: frame), .undo(tick: frame),
                ]
                apply(cycle[(frame - 1) % cycle.count])
            case .replay:
                guard ready else { return }
                let moves: [WeaveMove] = fixture.entry.moves
                let slot: Int = step % (moves.count + 1)
                step += 1
                if slot == moves.count {
                    apply(.restart(tick: frame))
                } else {
                    switch moves[slot] {
                    case .move(let source, let axis):
                        apply(.move(source: "s\(source)", axis: axis.rawValue, tick: frame))
                    case .turn(let turn):
                        apply(.turn(source: "s\(turn.control)", direction: turn.direction, tick: frame))
                    }
                }
                given.append(wanted)
            case .hint:
                guard ready else { return }
                let marks: [WeaveMark] = [.target(0), .target(1), .target(2), .forbidden(0), .forbidden(1)]
                let slot: Int = step % (marks.count + 1)
                step += 1
                let selection: WeaveSelection = slot == marks.count ? .source(0) : .mark(marks[slot])
                wanted = WeaveDrawnState(levelFingerprint: fixture.level.fingerprint, state: fixture.play.state,
                                         highlight: WeaveHighlight(selection))
                given.append(wanted)
            }
        }

        /// Applies `action` and wants what the controller then shows.
        @MainActor
        private mutating func apply(_ action: WavefrontWeaverAction) {
            if case .failure(let rejection) = play.apply(action) {
                XCTFail("\(script): \(action) is refused: \(rejection.reason)")
            }
            wanted = controller.drawnState(play)
        }
    }

    /// The start of `fixture` and its step +x of source 0, both with source 0 lit.
    static func scrubEnds(_ fixture: Fixture) throws -> [WeaveDrawnState] {
        let lit: WeaveHighlight = WeaveHighlight(.source(0))
        let level: String = fixture.level.fingerprint
        let step: WeaveState = try stepped(fixture, 0, .move(.plusX))
        return [WeaveDrawnState(levelFingerprint: level, state: fixture.play.state, highlight: lit),
                WeaveDrawnState(levelFingerprint: level, state: step, highlight: lit)]
    }

    /// The input of one frame, with the calm defaults.
    static func input(_ frame: Int, _ wanted: WeaveDrawnState, camera: OrbitCamera, beat: Int? = nil,
                      gain: Double = WavefrontWeaverInputTests.gain, reduceMotion: Bool = false,
                      reduceFlashing: Bool = false) -> WeaveFrameInput {
        WeaveFrameInput(frame: frame, beat: beat ?? frame, wanted: wanted, camera: camera, gain: gain,
                        reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    func testDrawnChangesAreTenFramesApart() throws {
        let fixture: Fixture = try Self.fixture(Self.scrubID)
        for script in Script.allCases {
            for flags in 0..<4 {
                let label: String = "\(script.rawValue) motion=\(flags & 1) flashing=\(flags >> 1)"
                let driver: WavefrontWeaverFrameDriver = WavefrontWeaverFrameDriver(
                    drawing: try Self.litDrawing(fixture))
                var requests: Requests = try Requests(script, fixture)
                let camera: OrbitCamera = requests.controller.camera
                var changes: [Int] = []
                var drawn: [WeaveDrawnState] = []
                var late: Int = 0
                for frame in 0..<(Self.askedFrames + Self.restFrames) {
                    if frame < Self.askedFrames { requests.next(frame, ready: driver.isReady(at: frame)) }
                    let shown: WeaveDrawnState = driver.advance(
                        Self.input(frame, requests.wanted, camera: camera, reduceMotion: flags & 1 == 1,
                                   reduceFlashing: flags >> 1 == 1))
                    if drawn.last != shown {
                        changes.append(frame)
                        drawn.append(shown)
                        XCTAssertEqual(driver.drawing.snapshot.state, shown.state, "\(label): frame \(frame) draws it")
                    }
                    // The last request was made on frame 599.
                    if frame >= Self.askedFrames - 1 + Self.spacing, shown != requests.wanted { late += 1 }
                }
                XCTAssertEqual(changes.first, 0, "\(label): the first request is drawn at once")
                var least: Int = Int.max
                for index in 1..<max(changes.count, 1) { least = min(least, changes[index] - changes[index - 1]) }
                var most: Int = 0
                for start in 0..<Self.askedFrames {
                    var count: Int = 0
                    for change in changes where change >= start && change < start + Self.window { count += 1 }
                    most = max(most, count)
                }
                print("PROBE input-pacing \(label) changes=\(changes.count) least=\(least) most=\(most)")
                XCTAssertGreaterThanOrEqual(changes.count, 50, "\(label): the run really asks for changes")
                XCTAssertGreaterThanOrEqual(least, Self.spacing, "\(label): the smallest gap")
                XCTAssertLessThanOrEqual(most, Self.mostChanges, "\(label): changes in 60 frames")
                XCTAssertEqual(late, 0, "\(label): the last wanted state is drawn at most 10 frames later")
                XCTAssertEqual(drawn.last, requests.wanted, "\(label): the last wanted state is drawn")
                XCTAssertNil(driver.drawing.sceneReason, "\(label): \(driver.drawing.sceneReason ?? "")")
                if script == .replay || script == .hint {
                    XCTAssertEqual(Array(drawn.dropFirst()), requests.given, "\(label): every step is shown, in order")
                }
            }
        }
    }

    func testSettingsReachTheNextFrame() throws {
        let fixture: Fixture = try Self.fixture(Self.scrubID)
        let size: Int = Self.pacedSize
        let ends: [WeaveDrawnState] = try Self.scrubEnds(fixture)
        let first: OrbitCamera = Self.makePure(fixture, view: Vec2(1, 1)).camera
        let orbited: OrbitCamera = try Self.orbitedCamera(fixture, edge: Self.stillSize)
        let driver: WavefrontWeaverFrameDriver = WavefrontWeaverFrameDriver(drawing: try Self.litDrawing(fixture))
        let host: RenderHost = try RenderHost(scene: driver.drawing)
        // The reference is set by hand and always shows the start with source 0 lit.
        let reference: WavefrontWeaverLitDrawing = try Self.litDrawing(fixture)
        let referenceHost: RenderHost = try RenderHost(scene: reference)

        let frames: [(camera: OrbitCamera, beat: Int, gain: Double, motion: Bool, flashing: Bool)] = [
            (first, 0, 0.5, false, false), (first, 0, 1, false, false), (orbited, 0, 1, false, false),
            (orbited, 30, 1, false, false), (orbited, 31, 1, true, false), (orbited, 32, 1, true, true),
            (orbited, 33, 0.5, false, false),
        ]
        var images: [StillImage] = []
        for (frame, item) in frames.enumerated() {
            // From frame 1 on the step +x is wanted and has to wait.
            let shown: WeaveDrawnState = driver.advance(
                Self.input(frame, ends[min(frame, 1)], camera: item.camera, beat: item.beat, gain: item.gain,
                           reduceMotion: item.motion, reduceFlashing: item.flashing))
            XCTAssertEqual(shown, ends[0], "frame \(frame): the state waits")
            XCTAssertEqual(driver.drawing.snapshot.state, ends[0].state, "frame \(frame): the old state is drawn")
            XCTAssertTrue(driver.drawing.camera == item.camera, "frame \(frame): camera")
            XCTAssertEqual(driver.drawing.beat, item.beat, "frame \(frame): beat")
            XCTAssertEqual(driver.drawing.drawnBeat(), item.motion ? 0 : item.beat, "frame \(frame): drawn beat")
            XCTAssertEqual(driver.drawing.reduceMotion, item.motion, "frame \(frame): Reduce Motion")
            XCTAssertEqual(driver.drawing.reduceFlashing, item.flashing, "frame \(frame): Reduce Flashing")
            reference.camera = item.camera
            reference.setBeat(item.beat)
            reference.setReduceMotion(item.motion)
            reference.setHighlight(ends[0].highlight, gain: item.gain)
            let image: StillImage = try Self.still(host, edge: size)
            let want: StillImage = try Self.still(referenceHost, edge: size)
            XCTAssertTrue(image == want, "frame \(frame): the picture has this frame's settings")
            images.append(image)
        }
        XCTAssertFalse(images[1] == images[0], "a new gain shows on the next frame")
        XCTAssertFalse(images[2] == images[1], "a new camera shows on the next frame")
        for frame in frames.count...Self.spacing {
            let shown: WeaveDrawnState = driver.advance(Self.input(frame, ends[1], camera: orbited))
            XCTAssertEqual(shown, ends[frame < Self.spacing ? 0 : 1], "frame \(frame): the step comes on frame 10")
        }
        XCTAssertEqual(driver.drawing.snapshot.state, ends[1].state, "the waiting state is drawn in its turn")
        XCTAssertNil(driver.drawing.fallbackReason, "\(driver.drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Lit.finish(host, "settings")
        Lit.finish(referenceHost, "settings reference")
    }

    func testNewLevelWaitsForItsPicture() throws {
        let old: Fixture = try Self.fixture("ww-001")
        let new: Fixture = try Self.fixture("ww-021")
        let start: WeaveDrawnState = WeaveDrawnState(levelFingerprint: old.level.fingerprint, state: old.play.state)
        let turned: WeaveDrawnState = WeaveDrawnState(levelFingerprint: old.level.fingerprint,
                                                      state: try Self.stepped(old, 0, .turn(-1)))
        let newStart: WeaveDrawnState = WeaveDrawnState(levelFingerprint: new.level.fingerprint,
                                                        state: new.play.state)
        let newStep: WeaveDrawnState = WeaveDrawnState(levelFingerprint: new.level.fingerprint,
                                                       state: try Self.stepped(new, 0, .move(.minusX)))
        let first: WavefrontWeaverLitDrawing = try Self.litDrawing(old)
        let next: WavefrontWeaverLitDrawing = try Self.litDrawing(new)
        let driver: WavefrontWeaverFrameDriver = WavefrontWeaverFrameDriver(drawing: first)
        let view: WavefrontWeaverInputView = Self.makeView(old).view
        view.perform(.nextSource)
        let camera: OrbitCamera = try XCTUnwrap(view.interaction, "a controller").camera

        // Before anything is drawn, a state of another level is not given to the pacer.
        XCTAssertEqual(driver.advance(Self.input(0, newStart, camera: camera)), start, "the drawing's own state")
        XCTAssertNil(driver.pacer.drawn, "nothing is counted as drawn")
        XCTAssertEqual(driver.advance(Self.input(0, start, camera: camera)), start, "the first request at once")
        // The last change of the old level falls on frame 20.
        for frame in 1..<20 { driver.advance(Self.input(frame, start, camera: camera)) }
        XCTAssertEqual(driver.advance(Self.input(20, turned, camera: camera)), turned, "a change on frame 20")

        // Nine frames later the new drawing still waits, and the view keeps the old level.
        for frame in 21..<30 {
            XCTAssertFalse(driver.replace(next, at: frame), "frame \(frame): too early")
            XCTAssertTrue(driver.drawing === first, "frame \(frame): the old drawing stays")
            // A state of the level that waits changes nothing.
            let foreign: WeaveDrawnState = driver.advance(Self.input(frame, newStart, camera: camera))
            XCTAssertEqual(foreign, turned, "frame \(frame): the state drawn last")
            XCTAssertEqual(first.snapshot.state, turned.state, "frame \(frame): the old picture stays")
            let content: WavefrontSceneSnapshot = try XCTUnwrap(driver.drawing.litContent, "a drawn snapshot")
            view.update(level: old.level, snapshot: content, play: old.play)
            XCTAssertEqual(view.level, old.level, "frame \(frame): the view keeps the old level")
            XCTAssertEqual(view.interaction?.selection, .source(0), "frame \(frame): and its selection")
        }

        XCTAssertTrue(driver.replace(next, at: 30), "ten frames after the last change")
        XCTAssertTrue(driver.drawing === next, "the new drawing is taken")
        XCTAssertEqual(driver.pacer.drawn, newStart, "what it shows is counted as drawn")
        XCTAssertFalse(driver.isReady(at: 31), "the interval begins again")
        let content: WavefrontSceneSnapshot = try XCTUnwrap(driver.drawing.litContent, "a drawn snapshot")
        view.update(level: new.level, snapshot: content, play: new.play)
        XCTAssertEqual(view.level, new.level, "the view follows in the same frame")
        XCTAssertNil(view.interaction?.selection, "a new level starts with nothing selected")
        XCTAssertEqual(view.interaction?.level, new.level, "and with its own controller")
        XCTAssertEqual(driver.advance(Self.input(30, newStart, camera: camera)), newStart, "the new level is shown")
        for frame in 31..<40 {
            XCTAssertEqual(driver.advance(Self.input(frame, newStep, camera: camera)), newStart, "frame \(frame) waits")
            XCTAssertEqual(next.snapshot.state, newStart.state, "frame \(frame): the new level's start stays")
        }
        XCTAssertEqual(driver.advance(Self.input(40, newStep, camera: camera)), newStep, "ten frames after the level")
        XCTAssertEqual(next.snapshot.state, newStep.state, "the step is drawn")
        XCTAssertEqual(first.snapshot.state, turned.state, "the old drawing is left alone")
    }

    func testRefusedStateKeepsThePicture() throws {
        let fixture: Fixture = try Self.fixture("ww-001")
        let level: String = fixture.level.fingerprint
        let good: WeaveDrawnState = WeaveDrawnState(levelFingerprint: level, state: fixture.play.state)
        let turned: WeaveDrawnState = WeaveDrawnState(levelFingerprint: level,
                                                      state: try Self.stepped(fixture, 0, .turn(-1)))
        let bad: WeaveDrawnState = WeaveDrawnState(levelFingerprint: level,
                                                   state: WeaveState(positions: [], phases: []))
        let drawing: WavefrontWeaverLitDrawing = try Self.litDrawing(fixture)
        let driver: WavefrontWeaverFrameDriver = WavefrontWeaverFrameDriver(drawing: drawing)
        let host: RenderHost = try RenderHost(scene: drawing)
        let camera: OrbitCamera = Self.makePure(fixture, view: Vec2(1, 1)).camera
        driver.advance(Self.input(0, good, camera: camera, beat: 0))
        let before: StillImage = try Self.still(host, edge: Self.pacedSize)

        driver.advance(Self.input(10, bad, camera: camera, beat: 0))
        XCTAssertNotNil(drawing.sceneReason, "a state without sources is refused")
        XCTAssertEqual(drawing.snapshot.state, good.state, "the drawing keeps its state")
        let kept: StillImage = try Self.still(host, edge: Self.pacedSize)
        XCTAssertTrue(kept == before, "the previous picture stays")
        XCTAssertFalse(driver.isReady(at: 19), "the attempt counts")
        XCTAssertTrue(driver.isReady(at: 20), "for ten frames")

        // An update by hand clears the reason; a repeated attempt would set it again.
        drawing.update(state: good.state)
        XCTAssertNil(drawing.sceneReason, "cleared by hand")
        for frame in 11...30 {
            driver.advance(Self.input(frame, bad, camera: camera, beat: 0))
            XCTAssertNil(drawing.sceneReason, "frame \(frame): the refused state is not tried again")
        }

        // The next good state is drawn; after another refusal it has to wait ten frames.
        driver.advance(Self.input(31, turned, camera: camera, beat: 0))
        XCTAssertEqual(drawing.snapshot.state, turned.state, "a good state is drawn again")
        let moved: StillImage = try Self.still(host, edge: Self.pacedSize)
        XCTAssertFalse(moved == before, "and shows")
        driver.advance(Self.input(41, bad, camera: camera, beat: 0))
        XCTAssertNotNil(drawing.sceneReason, "refused again")
        for frame in 42..<51 {
            driver.advance(Self.input(frame, good, camera: camera, beat: 0))
            XCTAssertEqual(drawing.snapshot.state, turned.state, "frame \(frame): the refused attempt still counts")
        }
        driver.advance(Self.input(51, good, camera: camera, beat: 0))
        XCTAssertEqual(drawing.snapshot.state, good.state, "drawn ten frames after the attempt")
        XCTAssertNil(drawing.sceneReason, "\(drawing.sceneReason ?? "")")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Lit.finish(host, "refused state")
    }

    func testRenderedScrubStaysCalm() throws {
        let fixture: Fixture = try Self.fixture(Self.scrubID)
        let ends: [WeaveDrawnState] = try Self.scrubEnds(fixture)
        let camera: OrbitCamera = Self.makePure(fixture, view: Vec2(1, 1)).camera
        let size: Int = Self.pacedSize
        let regions: Int = (size / Self.regionSize) * (size / Self.regionSize)
        for reduced in [false, true] {
            let label: String = reduced ? "reduced" : "full"
            let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
                fixture.entry, state: fixture.play.state, tier: 0, reduceFlashing: reduced)
            let driver: WavefrontWeaverFrameDriver = WavefrontWeaverFrameDriver(drawing: final.drawing)
            let host: RenderHost = try RenderHost(scene: final.scene)
            var series: [[Double]] = [[Double]](repeating: [], count: regions)
            var changes: Int = 0
            var last: WeaveDrawnState?
            for frame in 0..<Self.scrubFrames {
                let shown: WeaveDrawnState = driver.advance(
                    Self.input(frame, ends[frame % 2], camera: camera, reduceMotion: reduced, reduceFlashing: reduced))
                if shown != last { changes += 1 }
                last = shown
                let image: StillImage = try Self.still(host, edge: size, time: Double(frame) / 60)
                let means: [Double] = FlashCounter.regionMeans(rgba: image.rgba, width: image.width,
                                                               height: image.height, region: Self.regionSize)
                XCTAssertEqual(means.count, regions, "\(label): frame \(frame) has every region")
                for region in 0..<min(means.count, regions) { series[region].append(means[region]) }
            }
            var worst: Int = 0
            var swing: Double = 0
            for values in series {
                worst = max(worst, FlashCounter.mostInWindow(values, window: Self.window))
                guard let low = values.min(), let high = values.max() else { continue }
                swing = max(swing, high - low)
            }
            print("PROBE input-scrub \(Self.scrubID) \(label) changes=\(changes) flashes=\(worst) "
                  + "swing=\(String(format: "%.6f", swing))")
            XCTAssertGreaterThanOrEqual(changes, 20, "\(label): the scrub changes the picture")
            XCTAssertGreaterThan(swing, 0, "\(label): the count measured something")
            XCTAssertLessThanOrEqual(worst, Self.mostFlashes, "\(label): flashes in one region and 60 frames")
            XCTAssertNil(final.drawing.fallbackReason, "\(label): \(final.drawing.fallbackReason ?? "")")
            XCTAssertNil(final.scene.lastError, "\(label): \(String(describing: final.scene.lastError))")
            XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
            Lit.finish(host, "\(label) scrub")
        }
    }
}
#endif
