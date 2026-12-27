// PhotonOrchardInputTests — feature R03-G17-06 T-R03G1706-038, -040, -044, -045 (agent H) (US1 … US4;
// FR-R03G1706-003 … 008 and 012; SC-R03G1706-003, 004 and 007; contracts/interaction.md §Drawing and §Input view).
// The iOS side of the input, ten tests:
//   - testTouchesDriveThePureController, testKeyCommandsDriveThePureController, testElementsPerPrismFruitAndLantern,
//     testElementActionsDriveThePureController, testCameraDragOffersResetView: `PhotonOrchardInputView` on po-081 (4
//     prisms, prism 0 pinned, 2 fruits, 2 lanterns, 4 leaves) in a 390 × 844 point view gives exactly the outputs of a
//     pure `PhotonOrchardInteraction` fed the same events. They draw nothing.
//   - testDrawingCameraIsThePickingCamera: 512 × 512 pixels, scale 1, lit drawing without glow. The authored camera set
//     explicitly gives the bytes of nil; after an orbit the inner pixels a highlight changes are picked as that object
//     through the same camera. Bodies are glass: a pixel another prism may cover is left out, because the pick names
//     the nearer prism there while the highlight shines through it.
//   - testOrbitRenewsThePrismOrder: the six camera scripts (po-001 and po-081: orbit past both pitch limits, pinch past
//     both distance limits, double tap) on a 390 × 844 point view, one 128 × 128 pixel frame, scale 1, per event.
//     `bodyIndices` equals a selection sort of its own here, and no part is built again.
//   - testFallbackAfterAnOrbitUsesTheSameCamera: 256 × 256 pixels, scale 1, against `PhotonOrchardGeometryDrawing`.
//   - testFallbackAndUncodedPartsDrawNoHighlight: 256 × 256 pixels, scale 1, lit drawing without glow and flat drawing.
//   - testSelectionAndPreviewStills: per level po-001, po-041 and po-081 at the start setting, authored camera, tier 0,
//     beat 0, gain 0.5, 256 × 256 pixels, scale 1, three stills of the glowing presentation: `po-<n>-prism` (prism 0, 0
//     and 1), `po-<n>-fruit` (fruit 0) and `po-<n>-preview` (+1 pending on that prism, the prism selected). Written
//     only when `VC_WRITE_STILLS` names a folder; the digests are printed (`PROBE input-still …`), not asserted. The
//     rise of the encoded luminance, at least 0.05, is measured on the lit drawing without the glow, whose halo would
//     add dim pixels, over the pixels the highlight changes (`PROBE input-highlight …`).
// The pointer scripts, the sampling, the accessibility probes, the output log and the still publishing are the shared
// kits. A missing GL context throws and fails the test. Every host is destroyed with no leaked GPU object. No clock,
// no random source. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhotonOrchardCore
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
import XCTest
@testable import PhotonOrchardExperience
@testable import PhotonOrchardScene

@MainActor
final class PhotonOrchardInputTests: XCTestCase {
    /// The outputs an input view delivered, in order.
    typealias OutputLog = SceneOutputLog<OrchardInteractionOutput>
    /// The recorded lit still suite, whose entries, drawings, masks and leak check these tests reuse.
    typealias Still = PhotonOrchardLitStillTests

    /// The input view's size, points (a portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The level of the input-view tests: 4 prisms (0 pinned), 2 fruits, 2 lanterns, 4 leaves.
    static let inputID: String = "po-081"
    /// The view's accessibility identifier.
    static let viewIdentifier: String = "photon-orchard-input"
    /// The least rise of a highlight (SC-007).
    static let leastRise: Double = 0.05
    /// The edge of the input stills, pixels.
    static let stillSize: Int = 256
    /// The edge of the picking-camera frames, pixels.
    static let cameraSize: Int = 512
    /// The edge of the draw-order frames, pixels.
    static let orderSize: Int = 128
    /// The levels of the input stills with the prism each one selects.
    static let stillCases: [(id: String, prism: Int)] = [("po-001", 0), ("po-041", 0), ("po-081", 1)]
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
    /// The most pixels picked per object by the camera test.
    static let pickLimit: Int = 64
    /// The standard highlight gain.
    static let gain: Double = OrchardInputSettings.standard.highlightGain
    /// The picking touch radius, points.
    static let touchRadius: Double = OrchardInputSettings.standard.touchRadius
    /// The fourteen key titles, in table order.
    static let keyTitles: [String] = [
        "Next prism", "Previous prism", "Next fruit", "Previous fruit", "Next lantern", "Previous lantern",
        "Turn prism forward", "Turn prism back", "Clear selection", "Undo", "Redo", "Restart level", "Check",
        "Reset view",
    ]

    /// One level at its start play, compiled at tier 0, with its pickables.
    struct Fixture {
        let entry: PhotonCurriculumEntry
        let play: PhotonOrchardPlay
        let snapshot: PhotonSceneSnapshot
        let pickables: [Pickable]
        /// The tick of the events (0 before the first action).
        let tick: Int
        /// The level of the entry.
        var level: PhotonOrchardLevel { entry.level }
        /// The numbers of prisms, fruits and lanterns.
        var prisms: Int { entry.level.prismCells.count }
        var fruits: Int { entry.level.fruitCells.count }
        var lanterns: Int { entry.level.emitterCells.count }
    }

    // MARK: - Helpers

    /// `id` at its start play.
    static func fixture(_ id: String) throws -> Fixture {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Still.entry(id, in: curriculum)
        let play: PhotonOrchardPlay = PhotonOrchardPlay(level: entry.level)
        let snapshot: PhotonSceneSnapshot = try Still.scene(entry, setting: play.setting, tier: 0)
        return Fixture(entry: entry, play: play, snapshot: snapshot,
                       pickables: PhotonOrchardPicking.pickables(snapshot, level: entry.level), tick: play.tick ?? 0)
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: PhotonOrchardInputView, log: OutputLog) {
        let view: PhotonOrchardInputView = PhotonOrchardInputView()
        let log: OutputLog = view.mountForTesting(viewport: viewport)
        view.update(level: fixture.level, snapshot: fixture.snapshot, play: fixture.play)
        return (view, log)
    }

    /// A fresh pure controller over `fixture`, framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture,
                         view: Vec2 = PhotonOrchardInputTests.viewport) -> PhotonOrchardInteraction {
        let aspect: Double = view.x / view.y
        return PhotonOrchardInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                                        aspect: aspect)
    }

    /// The pure controller's output for `event`.
    static func handle(_ pure: inout PhotonOrchardInteraction, _ event: PointerEvent, _ fixture: Fixture,
                       view: Vec2 = PhotonOrchardInputTests.viewport) -> OrchardInteractionOutput {
        pure.handle(event, viewport: view, snapshot: fixture.snapshot, play: fixture.play, tick: fixture.tick)
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [OrchardInteractionOutput]) -> [PhotonOrchardAction] {
        var out: [PhotonOrchardAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// The feedback of `outputs`, in order.
    static func feedback(_ outputs: [OrchardInteractionOutput]) -> [OrchardFeedback] {
        var out: [OrchardFeedback] = []
        for output in outputs { out.append(contentsOf: output.feedback) }
        return out
    }

    /// Whether `said` announces a text that begins with `prefix`.
    static func announces(_ said: [OrchardFeedback], prefix: String) -> Bool {
        for item in said {
            if case .announce(let text) = item, text.hasPrefix(prefix) { return true }
        }
        return false
    }

    /// Checks that the view and the pure controller agree on every output, the selection, the pending turn and the
    /// camera.
    static func checkParity(_ label: String, view: PhotonOrchardInputView, log: OutputLog,
                            pure: PhotonOrchardInteraction, outputs: [OrchardInteractionOutput]) {
        XCTAssertEqual(actions(log.outputs), actions(outputs), "\(label): actions")
        XCTAssertTrue(log.outputs == outputs, "\(label): outputs equal the pure controller's")
        XCTAssertEqual(view.interaction?.selection, pure.selection, "\(label): selection")
        XCTAssertEqual(view.interaction?.pending, pure.pending, "\(label): pending turn")
        XCTAssertTrue(view.interaction?.camera == pure.camera, "\(label): camera")
    }

    /// The pick of `point` in `view` through `camera`.
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera,
                     view: Vec2 = PhotonOrchardInputTests.viewport) -> OrchardPick {
        PhotonOrchardPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                  level: fixture.level, snapshot: fixture.snapshot, touchRadius: touchRadius)
    }

    /// The meshes of the pickables with the id of `control`; empty for a control the level lacks.
    static func meshes(of control: OrchardControl, _ fixture: Fixture) -> [Mesh] {
        guard let id: Int = PhotonOrchardPicking.id(control, level: fixture.level) else { return [] }
        var out: [Mesh] = []
        for pickable in fixture.pickables where pickable.id == id {
            if case .mesh(let mesh) = pickable.shape { out.append(mesh) }
        }
        return out
    }

    /// A view point that `pick` names as `control` in `view` through `camera`, more than the ring's dead centre from
    /// `centre` when one is given; nil when no sampled triangle centroid of the control does.
    static func point(of control: OrchardControl, _ fixture: Fixture, camera: OrbitCamera,
                      view: Vec2 = PhotonOrchardInputTests.viewport, clearOf centre: Vec2? = nil) -> Vec2? {
        var worlds: [Vec3] = []
        for mesh in meshes(of: control, fixture) {
            worlds.append(contentsOf: PickableSampling.centroids(of: mesh, limit: centroidLimit))
        }
        return PickableSampling.point(
            among: worlds, viewport: view, margin: margin, clearOf: centre,
            clearance: PhotonOrchardPicking.centreReach + 1,
            project: { (world: Vec3) -> Vec2? in SceneTestGeometry.screen(world, camera, view) },
            accepts: { (point: Vec2) -> Bool in
                pick(fixture, point, camera: camera, view: view) == .control(control)
            })
    }

    /// The first control of `list` that some view point picks at `viewport` through `camera`, with the point.
    static func firstPicked(_ list: [OrchardControl], _ fixture: Fixture,
                            camera: OrbitCamera) -> (control: OrchardControl, point: Vec2)? {
        for control in list {
            if let point: Vec2 = point(of: control, fixture, camera: camera) { return (control, point) }
        }
        return nil
    }

    /// A point of an 8 × 8 grid over `view` that picks nothing through `camera`.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = PhotonOrchardInputTests.viewport) -> Vec2? {
        PickableSampling.gridPoint(viewport: view, margin: margin, steps: 8, accepts: { (point: Vec2) -> Bool in
            pick(fixture, point, camera: camera, view: view) == .none
        })
    }

    /// The events of a sweep of 1.5 step travels that starts on prism `prism`, in `direction` (±1): round the prism's
    /// ring where it is usable, else along screen x (right for +1). Nil when no view point picks the prism.
    static func sweep(_ prism: Int, direction: Int, _ fixture: Fixture, camera: OrbitCamera, t0: Double,
                      release: Bool) -> [PointerEvent]? {
        let ring: RingTwist? = PhotonOrchardPicking.twist(prism: prism, level: fixture.level, viewport: viewport,
                                                          camera: camera)
        let clear: Vec2? = point(of: .prism(prism), fixture, camera: camera, clearOf: ring?.centre)
        guard let start: Vec2 = clear ?? point(of: .prism(prism), fixture, camera: camera) else { return nil }
        let arc: Double = OrchardInputSettings.standard.stepTravel * travelShare
        guard let usable: RingTwist = ring?.usable(at: start, touchRadius: PhotonOrchardPicking.centreReach) else {
            let dx: Double = direction < 0 ? -arc : arc
            return ScenePointerScript.drag(from: start, step: Vec2(dx, 0), moves: dragMoves, t0: t0, release: release)
        }
        return ScenePointerScript.twist(from: start, twist: usable, arc: arc, moves: dragMoves, t0: t0,
                                        release: release, direction: direction).events
    }

    /// The start setting of `fixture` with prism `prism` turned by `direction`; nil when the rules refuse the turn.
    static func turned(_ fixture: Fixture, prism: Int, direction: Int) -> PhotonSetting? {
        guard let turn: DialTurn = DialTurn(control: prism, direction: direction) else { return nil }
        return PhotonOrchardField.turned(fixture.level, fixture.play.setting, turn)
    }

    /// A two-finger pinch about `centre` along screen x: finger 1 rests, finger 2 goes from `from` to `to` points away
    /// in eight moves; both lift.
    static func pinch(at centre: Vec2, from: Double, to: Double, t0: Double) -> [PointerEvent] {
        let moves: Int = 8
        var events: [PointerEvent] = []
        events.append(PointerEvent(id: 1, phase: .began, location: centre, timestamp: t0))
        events.append(PointerEvent(id: 2, phase: .began, location: Vec2(centre.x + from, centre.y),
                                   timestamp: t0 + 0.01))
        for i in 1...moves {
            let share: Double = Double(i) / Double(moves)
            let distance: Double = from + (to - from) * share
            let time: Double = t0 + 0.02 + Double(i) / 60.0
            events.append(PointerEvent(id: 2, phase: .moved, location: Vec2(centre.x + distance, centre.y),
                                       timestamp: time))
        }
        events.append(PointerEvent(id: 2, phase: .ended, location: Vec2(centre.x + to, centre.y),
                                   timestamp: t0 + 0.3))
        events.append(PointerEvent(id: 1, phase: .ended, location: centre, timestamp: t0 + 0.32))
        return events
    }

    /// The pixel indices whose colour differs between two stills of one size.
    static func changedPixels(_ a: StillImage, _ b: StillImage) -> [Int] {
        var pixels: [Int] = []
        let count: Int = min(a.rgba.count, b.rgba.count) / 4
        for pixel in 0..<count {
            let k: Int = pixel * 4
            let same: Bool = a.rgba[k] == b.rgba[k] && a.rgba[k + 1] == b.rgba[k + 1]
                && a.rgba[k + 2] == b.rgba[k + 2]
            if !same { pixels.append(pixel) }
        }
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

    /// The mean rise of the encoded luminance of `lit` over `plain` on `pixels`; 0 for no pixel.
    static func rise(_ lit: StillImage, over plain: StillImage, pixels: [Int]) -> Double {
        guard !pixels.isEmpty else { return 0 }
        let high: Double = PixelStatistics.encodedLuminance(lit.rgba, pixels: pixels)
        let low: Double = PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
        return high - low
    }

    /// The lit drawing of `fixture` at its start setting, tier 0, beat 0 (no glow).
    static func startDrawing(_ fixture: Fixture) throws -> PhotonOrchardLitDrawing {
        try Still.drawing(fixture.entry, setting: fixture.play.setting, look: try Still.look(0))
    }

    /// The prism indices of `fixture` from the farthest cell centre to the nearest as seen from `eye`; equal distances
    /// keep the index order. A selection sort of its own, on squared distances.
    static func farToNear(_ fixture: Fixture, eye: Vec3) -> [Int] {
        var squares: [Double] = []
        for prism in fixture.snapshot.prisms {
            let centre: Vec3 = PhotonOrchardSceneCompiler.cellCentre(fixture.level, prism.cell)
            let dx: Double = centre.x - eye.x
            let dy: Double = centre.y - eye.y
            let dz: Double = centre.z - eye.z
            let square: Double = dx * dx + dy * dy + dz * dz
            squares.append(square)
        }
        var left: [Int] = Array(0..<squares.count)
        var order: [Int] = []
        while !left.isEmpty {
            var best: Int = 0
            for slot in 0..<left.count where squares[left[slot]] > squares[left[best]] { best = slot }
            order.append(left.remove(at: best))
        }
        return order
    }

    /// The controller's camera after a drag of 90 points along screen x on empty space of a square view of `edge`
    /// points.
    static func orbitedCamera(_ fixture: Fixture, edge: Int) throws -> OrbitCamera {
        let view: Vec2 = Vec2(Double(edge), Double(edge))
        var pure: PhotonOrchardInteraction = makePure(fixture, view: view)
        let first: OrbitCamera = pure.camera
        let start: Vec2 = try XCTUnwrap(emptyPoint(fixture, camera: first, view: view),
                                        "\(fixture.level.id): a point of the view picks nothing")
        let dx: Double = start.x < view.x / 2 ? 90 : -90
        let end: Vec2 = Vec2(start.x + dx, start.y)
        for event in ScenePointerScript.drag(from: start, to: end, moves: dragMoves, t0: 1) {
            let output: OrchardInteractionOutput = handle(&pure, event, fixture, view: view)
            XCTAssertTrue(output.actions.isEmpty, "\(fixture.level.id): a camera drag sends no action")
        }
        XCTAssertFalse(pure.camera == first, "\(fixture.level.id): the drag moves the camera")
        return pure.camera
    }

    /// `value` with four decimals (a PROBE field).
    static func format(_ value: Double) -> String {
        String(format: "%.4f", value)
    }

    // MARK: - The drawing's camera (T-R03G1706-038)

    func testDrawingCameraIsThePickingCamera() throws {
        let size: Int = Self.cameraSize
        let view: Vec2 = Vec2(Double(size), Double(size))
        for id in ["po-001", "po-081"] {
            let fixture: Fixture = try Self.fixture(id)
            let drawing: PhotonOrchardLitDrawing = try Self.startDrawing(fixture)
            let host: RenderHost = try RenderHost(scene: drawing)
            let unset: StillImage = try Still.still(host, edge: size)
            XCTAssertGreaterThan(StillProbe.litPixels(unset), 0, "\(id): the first frame shows the scene")
            drawing.camera = PhotonOrchardSceneCompiler.camera(fixture.snapshot)
            let explicit: StillImage = try Still.still(host, edge: size)
            XCTAssertTrue(explicit == unset, "\(id): the authored camera gives the bytes of nil")

            let camera: OrbitCamera = try Self.orbitedCamera(fixture, edge: size)
            drawing.camera = camera
            let orbited: StillImage = try Still.still(host, edge: size)
            XCTAssertFalse(orbited == unset, "\(id): an orbited camera changes the picture")

            // The pixels each highlight changes, inside by one pixel and clear of every other prism's glass, are picked
            // as that object through the same camera.
            let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
            var objects: [(control: OrchardControl, selection: OrchardSelection, kind: String)] = []
            for k in 0..<fixture.prisms { objects.append((.prism(k), .prism(k), "prism")) }
            for i in 0..<fixture.fruits { objects.append((.fruit(i), .fruit(i), "fruit")) }
            for e in 0..<fixture.lanterns { objects.append((.lantern(e), .lantern(e), "lantern")) }
            var seen: Set<String> = []
            for object in objects {
                drawing.setHighlight(object.selection, gain: Self.gain)
                let lit: StillImage = try Still.still(host, edge: size)
                let changed: [Int] = Self.changedPixels(lit, orbited)
                var glass: [Mesh] = []
                for part in fixture.snapshot.parts where part.kind == .prism {
                    if object.selection != .prism(part.index) { glass.append(part.mesh) }
                }
                let cover: ProjectedCoverage = ProjectedCoverage.mask(glass, viewProjection: matrix, size: size)
                    .dilated(radius: 1)
                var clear: [Int] = []
                for pixel in Self.innerPixels(changed, edge: size) where !cover.cells[pixel] { clear.append(pixel) }
                let stride: Int = max(1, clear.count / Self.pickLimit)
                var picked: Int = 0
                var wrong: [String] = []
                var index: Int = 0
                while index < clear.count {
                    let x: Double = Double(clear[index] % size) + 0.5
                    let y: Double = Double(clear[index] / size) + 0.5
                    let hit: OrchardPick = Self.pick(fixture, Vec2(x, y), camera: camera, view: view)
                    if hit != .control(object.control) { wrong.append("(\(x), \(y)) \(hit)") }
                    picked += 1
                    index += stride
                }
                if picked > 0 { seen.insert(object.kind) }
                print("PROBE input-camera \(id) \(object.selection) changed=\(changed.count) picked=\(picked) "
                      + "wrong=\(wrong.count)")
                XCTAssertTrue(wrong.isEmpty, "\(id) \(object.selection): picked as something else: \(wrong)")
            }
            let wanted: Set<String> = ["prism", "fruit", "lantern"]
            XCTAssertEqual(seen, wanted, "\(id): an object of every kind is compared")

            drawing.setHighlight(nil, gain: Self.gain)
            drawing.camera = nil
            let back: StillImage = try Still.still(host, edge: size)
            XCTAssertTrue(back == unset, "\(id): nil restores the authored picture")
            XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            Still.finish(host, "\(id) camera")
        }
    }

    func testOrbitRenewsThePrismOrder() throws {
        for id in ["po-001", "po-081"] {
            let fixture: Fixture = try Self.fixture(id)
            let drawing: PhotonOrchardLitDrawing = try Self.startDrawing(fixture)
            let host: RenderHost = try RenderHost(scene: drawing)
            var pure: PhotonOrchardInteraction = Self.makePure(fixture)
            let authored: OrbitCamera = pure.camera
            let limits: OrbitLimits = pure.orbit.limits
            drawing.camera = authored
            _ = try Still.still(host, edge: Self.orderSize)
            let builds: Int = drawing.partBuilds
            XCTAssertEqual(drawing.bodyIndices, Self.farToNear(fixture, eye: authored.eye), "\(id): authored order")
            var orders: Set<[Int]> = [drawing.bodyIndices]
            var changes: Int = 0

            // Feeds events to the controller; after each camera change the drawing takes the camera and draws a frame.
            func run(_ events: [PointerEvent], _ label: String) throws {
                for event in events {
                    let output: OrchardInteractionOutput = Self.handle(&pure, event, fixture)
                    XCTAssertTrue(output.actions.isEmpty, "\(id) \(label): no action")
                    XCTAssertTrue(limits.pitch.contains(pure.orbit.pitch), "\(id) \(label): pitch \(pure.orbit.pitch)")
                    XCTAssertTrue(limits.distance.contains(pure.orbit.distance),
                                  "\(id) \(label): distance \(pure.orbit.distance)")
                    guard output.cameraChanged else { continue }
                    changes += 1
                    drawing.camera = pure.camera
                    _ = try Still.still(host, edge: Self.orderSize)
                    let want: [Int] = Self.farToNear(fixture, eye: pure.camera.eye)
                    XCTAssertEqual(drawing.bodyIndices, want, "\(id) \(label): far to near from the new eye")
                    XCTAssertEqual(drawing.partBuilds, builds, "\(id) \(label): nothing is built again")
                    orders.insert(drawing.bodyIndices)
                }
            }

            // Script 1: up by 420 points (2.2 rad) and down by 900 (4.7 rad), past both pitch limits, and round by
            // 300 points (1.57 rad) to the other side of the orchard.
            let first: Vec2 = try XCTUnwrap(Self.emptyPoint(fixture, camera: pure.camera), "\(id): an empty point")
            try run(ScenePointerScript.drag(from: first, to: Vec2(first.x, first.y - 420), moves: Self.dragMoves,
                                            t0: 10), "orbit one way")
            let oneEnd: Double = pure.orbit.pitch
            let second: Vec2 = try XCTUnwrap(Self.emptyPoint(fixture, camera: pure.camera), "\(id): an empty point")
            try run(ScenePointerScript.drag(from: second, to: Vec2(second.x - 300, second.y + 900),
                                            moves: Self.dragMoves, t0: 20), "orbit the other way")
            let otherEnd: Double = pure.orbit.pitch
            XCTAssertEqual(max(oneEnd, otherEnd), limits.pitch.upperBound, "\(id): the upper pitch limit is reached")
            XCTAssertEqual(min(oneEnd, otherEnd), limits.pitch.lowerBound, "\(id): the lower pitch limit is reached")

            // Script 2: fingers from 60 to 480 points apart (nearer by 8), then from 480 to 24 (farther by 20).
            let centre: Vec2 = Vec2(Self.viewport.x / 2, Self.viewport.y / 2)
            try run(Self.pinch(at: centre, from: 60, to: 480, t0: 30), "pinch out")
            XCTAssertEqual(pure.orbit.distance, limits.distance.lowerBound, "\(id): the nearest distance")
            try run(Self.pinch(at: centre, from: 480, to: 24, t0: 40), "pinch in")
            XCTAssertEqual(pure.orbit.distance, limits.distance.upperBound, "\(id): the farthest distance")

            // Script 3: a double tap on empty space returns the authored view.
            let empty: Vec2 = try XCTUnwrap(Self.emptyPoint(fixture, camera: pure.camera), "\(id): an empty point")
            var taps: [PointerEvent] = ScenePointerScript.tap(at: empty, t0: 50)
            taps.append(contentsOf: ScenePointerScript.tap(at: empty, t0: 50.15))
            try run(taps, "double tap")
            XCTAssertTrue(pure.camera == authored, "\(id): the double tap returns the authored view")
            XCTAssertFalse(pure.orbit.isMoved, "\(id): the orbit is the authored one")

            print("PROBE input-order \(id) changes=\(changes) orders=\(orders.count)")
            // Both drags, both pinches and the double tap move the camera at least once.
            XCTAssertGreaterThanOrEqual(changes, 5, "\(id): the scripts move the camera")
            // From the other side of po-081 its neighbours prism 0 (3, 3, 0) and prism 1 (4, 3, 0) change places.
            if fixture.prisms > 1 { XCTAssertGreaterThan(orders.count, 1, "\(id): the order changes with the eye") }
            XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            Still.finish(host, "\(id) order")
        }
    }

    func testFallbackAfterAnOrbitUsesTheSameCamera() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let size: Int = Self.stillSize
        let camera: OrbitCamera = try Self.orbitedCamera(fixture, edge: size)
        let next: PhotonSetting = try XCTUnwrap(Self.turned(fixture, prism: 1, direction: 1), "prism 1 turns by +1")
        let turnedSnapshot: PhotonSceneSnapshot = try Still.scene(fixture.entry, setting: next, tier: 0)

        // The references: the flat drawing itself with the authored view, and with the orbited camera before and after
        // the turn.
        let flat: PhotonOrchardGeometryDrawing = PhotonOrchardGeometryDrawing(snapshot: fixture.snapshot)
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let authored: StillImage = try Still.still(flatHost, edge: size)
        flat.camera = camera
        let orbited: StillImage = try Still.still(flatHost, edge: size)
        flat.update(turnedSnapshot)
        let orbitedTurned: StillImage = try Still.still(flatHost, edge: size)
        XCTAssertNil(flat.failureReason, "\(flat.failureReason ?? "")")
        Still.finish(flatHost, "flat references")
        XCTAssertGreaterThan(StillProbe.litPixels(orbited), 0, "the flat scene is not empty")
        XCTAssertFalse(orbited == authored, "the flat scene follows the camera")
        XCTAssertFalse(orbitedTurned == orbited, "the turn changes the flat scene")

        // (a) A fallback made after the orbit, and (b) handed a new snapshot after it.
        let late: PhotonOrchardLitDrawing = try Self.startDrawing(fixture)
        late.failSetupForTesting = true
        late.camera = camera
        let lateHost: RenderHost = try RenderHost(scene: late)
        let made: StillImage = try Still.still(lateHost, edge: size)
        XCTAssertNotNil(late.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertTrue(made == orbited, "a fallback made after the orbit has its camera")
        late.update(setting: next)
        let handed: StillImage = try Still.still(lateHost, edge: size)
        XCTAssertTrue(handed == orbitedTurned, "a snapshot handed after the orbit keeps the camera")
        XCTAssertNil(lateHost.lastError, "\(String(describing: lateHost.lastError))")
        Still.finish(lateHost, "fallback after the orbit")

        // (c) A fallback whose camera is set after it was made.
        let early: PhotonOrchardLitDrawing = try Self.startDrawing(fixture)
        early.failSetupForTesting = true
        let earlyHost: RenderHost = try RenderHost(scene: early)
        let before: StillImage = try Still.still(earlyHost, edge: size)
        XCTAssertNotNil(early.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertTrue(before == authored, "without a camera the fallback draws the authored view")
        early.camera = camera
        let after: StillImage = try Still.still(earlyHost, edge: size)
        XCTAssertTrue(after == orbited, "a camera set later reaches the fallback")
        early.camera = nil
        let back: StillImage = try Still.still(earlyHost, edge: size)
        XCTAssertTrue(back == authored, "nil returns the fallback to the authored view")
        XCTAssertNil(earlyHost.lastError, "\(String(describing: earlyHost.lastError))")
        Still.finish(earlyHost, "fallback before the orbit")
    }

    // MARK: - Stills and the cases without a highlight (T-R03G1706-040)

    /// The meshes of prism `prism`'s body and pointer in `fixture`'s snapshot, split by their part codes.
    static func prismPieces(_ prism: Int, _ fixture: Fixture) throws -> (body: Mesh, pointer: Mesh) {
        var found: PhotonScenePart?
        for part in fixture.snapshot.parts where part.kind == .prism && part.index == prism { found = part }
        let part: PhotonScenePart = try XCTUnwrap(found, "\(fixture.level.id): prism \(prism) has a part")
        let copy: (mesh: Mesh, reason: OrchardLookError?) = OrchardPartCodes.coded(part, snapshot: fixture.snapshot,
                                                                                   level: fixture.level)
        XCTAssertNil(copy.reason, "\(fixture.level.id): prism \(prism) is coded")
        let byCode: [Int: [Int]] = Still.codeTriangles(copy.mesh)
        let pointer: [Int] = byCode[OrchardPartCodes.pointerCode] ?? []
        let body: [Int] = byCode[0] ?? []
        XCTAssertFalse(body.isEmpty || pointer.isEmpty, "\(fixture.level.id): prism \(prism) has both pieces")
        return (copy.mesh.subMesh(triangles: body), copy.mesh.subMesh(triangles: pointer))
    }

    /// Checks on `fixture`'s lit drawing (no glow) that selecting prism `prism` and fruit 0 raises each by at least
    /// 0.05 over the pixels it changes, prints the prism's body alone, and that clearing restores the plain frame.
    static func checkRises(_ fixture: Fixture, prism: Int) throws {
        let id: String = fixture.level.id
        let drawing: PhotonOrchardLitDrawing = try startDrawing(fixture)
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Still.still(host, edge: stillSize)
        let codings: Int = drawing.codings

        drawing.setHighlight(.prism(prism), gain: gain)
        let prismLit: StillImage = try Still.still(host, edge: stillSize)
        let prismPixels: [Int] = changedPixels(prismLit, plain)
        let prismRise: Double = rise(prismLit, over: plain, pixels: prismPixels)
        let pieces: (body: Mesh, pointer: Mesh) = try prismPieces(prism, fixture)
        let body: ProjectedCoverage = Still.coverage([pieces.body], fixture.snapshot, size: stillSize)
        let pointer: ProjectedCoverage = Still.coverage([pieces.pointer], fixture.snapshot, size: stillSize)
            .dilated(radius: 1)
        var bodyPixels: [Int] = []
        for pixel in prismPixels where body.cells[pixel] && !pointer.cells[pixel] { bodyPixels.append(pixel) }
        let bodyRise: Double = rise(prismLit, over: plain, pixels: bodyPixels)

        drawing.setHighlight(.fruit(0), gain: gain)
        let fruitLit: StillImage = try Still.still(host, edge: stillSize)
        let fruitPixels: [Int] = changedPixels(fruitLit, plain)
        let fruitRise: Double = rise(fruitLit, over: plain, pixels: fruitPixels)

        print("PROBE input-highlight \(id) prism=\(prism) prism-rise=\(format(prismRise)) "
              + "prism-pixels=\(prismPixels.count) body-rise=\(format(bodyRise)) body-pixels=\(bodyPixels.count) "
              + "fruit-rise=\(format(fruitRise)) fruit-pixels=\(fruitPixels.count)")
        XCTAssertGreaterThan(bodyPixels.count, 0, "\(id): the body's highlight shows")
        XCTAssertGreaterThanOrEqual(prismRise, leastRise, "\(id): prism \(prism) over \(prismPixels.count) pixels")
        XCTAssertGreaterThanOrEqual(fruitRise, leastRise, "\(id): fruit 0 over \(fruitPixels.count) pixels")

        drawing.setHighlight(nil, gain: gain)
        let cleared: StillImage = try Still.still(host, edge: stillSize)
        XCTAssertTrue(cleared == plain, "\(id): clearing restores the plain frame")
        XCTAssertEqual(drawing.codings, codings, "\(id): a highlight codes nothing")
        XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
        XCTAssertNil(drawing.codeReason, "\(id): \(drawing.codeReason ?? "")")
        XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
        Still.finish(host, "\(id) rises")
    }

    /// The drawn state the pure controller wants while a +1 sweep on prism `prism` is held in the phone's view.
    static func previewedState(_ fixture: Fixture, prism: Int) throws -> OrchardDrawnState {
        let id: String = fixture.level.id
        var pure: PhotonOrchardInteraction = makePure(fixture)
        let events: [PointerEvent] = try XCTUnwrap(
            sweep(prism, direction: 1, fixture, camera: pure.camera, t0: 1, release: false),
            "\(id): a view point picks prism \(prism)")
        for event in events { _ = handle(&pure, event, fixture) }
        XCTAssertEqual(pure.pending, OrchardPendingTurn(prism: prism, count: 1), "\(id): +1 is pending")
        XCTAssertEqual(pure.selection, .prism(prism), "\(id): the sweep selects its prism")
        let state: OrchardDrawnState = pure.drawnState(fixture.play)
        XCTAssertEqual(state.setting, turned(fixture, prism: prism, direction: 1), "\(id): the turned setting")
        XCTAssertEqual(state.selection, .prism(prism), "\(id): the preview keeps the selection")
        return state
    }

    func testSelectionAndPreviewStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.stillSize
        for item in Self.stillCases {
            let id: String = item.id
            let fixture: Fixture = try Self.fixture(id)
            try Self.checkRises(fixture, prism: item.prism)
            let previewed: OrchardDrawnState = try Self.previewedState(fixture, prism: item.prism)

            let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Still.finalScene(
                fixture.entry, setting: fixture.play.setting, tier: 0)
            let host: RenderHost = try RenderHost(scene: final.scene)
            let plain: StillImage = try Still.still(host, edge: size)
            final.drawing.setHighlight(.prism(item.prism), gain: Self.gain)
            let prism: StillImage = try Still.still(host, edge: size)
            final.drawing.setHighlight(.fruit(0), gain: Self.gain)
            let fruit: StillImage = try Still.still(host, edge: size)
            final.drawing.update(setting: previewed.setting)
            final.drawing.setHighlight(previewed.selection, gain: Self.gain)
            let preview: StillImage = try Still.still(host, edge: size)
            XCTAssertEqual(final.drawing.snapshot.setting, previewed.setting, "\(id): the preview is drawn")
            XCTAssertNil(final.drawing.sceneReason, "\(id): \(final.drawing.sceneReason ?? "")")
            if id == "po-001" {
                XCTAssertEqual(fixture.snapshot.fruits.first?.state, .dark, "\(id): the fruit is dark at the start")
                XCTAssertEqual(final.drawing.snapshot.fruits.first?.state, .ripe, "\(id): the preview's fruit is ripe")
            }
            final.drawing.update(setting: fixture.play.setting)
            final.drawing.setHighlight(nil, gain: Self.gain)
            let back: StillImage = try Still.still(host, edge: size)
            XCTAssertTrue(back == plain, "\(id): nothing selected or pending draws the plain picture")
            XCTAssertNil(final.drawing.fallbackReason, "\(id): \(final.drawing.fallbackReason ?? "")")
            XCTAssertNil(final.scene.lastError, "\(id): \(String(describing: final.scene.lastError))")
            XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
            Still.finish(host, "\(id) input stills")

            XCTAssertFalse(preview == prism, "\(id): the preview shows the turn, not only the selection")
            let stills: [(kind: String, image: StillImage)] = [
                ("prism", prism), ("fruit", fruit), ("preview", preview),
            ]
            for still in stills {
                let name: String = "\(id)-\(still.kind)"
                XCTAssertTrue(still.image.width == size && still.image.height == size, "\(name): the size")
                XCTAssertFalse(still.image == plain, "\(name) differs from the plain picture")
                let hex: String = try StillProbe.publish(still.image, probe: "input-still", id: name, folder: folder)
                XCTAssertEqual(hex.count, 64, "\(name): a SHA-256 digest")
            }
        }
    }

    func testFallbackAndUncodedPartsDrawNoHighlight() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let size: Int = Self.stillSize
        let next: PhotonSetting = try XCTUnwrap(Self.turned(fixture, prism: 1, direction: 1), "prism 1 turns by +1")
        let choices: [(command: OrchardKeyCommand, selection: OrchardSelection, reading: String)] = [
            (.nextPrism, .prism(0), "Prism 0"), (.nextFruit, .fruit(0), "Fruit 0"),
            (.nextLantern, .lantern(0), "Lantern 0"),
        ]

        // The flat fallback: selections are read out and never drawn; a preview still shows.
        let failed: PhotonOrchardLitDrawing = try Self.startDrawing(fixture)
        failed.failSetupForTesting = true
        let failedHost: RenderHost = try RenderHost(scene: failed)
        let flat: StillImage = try Still.still(failedHost, edge: size)
        XCTAssertNotNil(failed.fallbackReason, "the forced failure draws the flat scene")
        XCTAssertGreaterThan(StillProbe.litPixels(flat), 0, "the flat scene is not empty")
        for choice in choices {
            var pure: PhotonOrchardInteraction = Self.makePure(fixture)
            let output: OrchardInteractionOutput = pure.command(choice.command, play: fixture.play, tick: fixture.tick)
            XCTAssertEqual(pure.selection, choice.selection, "\(choice.reading) is selected")
            XCTAssertTrue(Self.announces(output.feedback, prefix: choice.reading), "\(choice.reading) is read out")
            failed.setHighlight(pure.selection, gain: Self.gain)
            let selected: StillImage = try Still.still(failedHost, edge: size)
            XCTAssertTrue(selected == flat, "\(choice.reading): the flat scene draws no highlight")
        }
        failed.update(setting: next)
        let preview: StillImage = try Still.still(failedHost, edge: size)
        XCTAssertFalse(preview == flat, "the flat scene still shows a preview")
        XCTAssertNil(failedHost.lastError, "\(String(describing: failedHost.lastError))")
        Still.finish(failedHost, "fallback highlight")

        // Merged parts without codes: two fruits and two lanterns, so no single owner can be lit.
        var doctored: PhotonSceneSnapshot = fixture.snapshot
        for kind in [PhotonPartKind.fruits, PhotonPartKind.emitters] {
            let slot: Int = try XCTUnwrap(doctored.parts.firstIndex { (part: PhotonScenePart) -> Bool in
                part.kind == kind
            }, "\(Self.inputID) has a \(kind.rawValue) part")
            doctored = Still.doctored(doctored, slot: slot)
        }
        let drawing: PhotonOrchardLitDrawing = try Self.startDrawing(fixture)
        drawing.useSnapshotForTesting(doctored)
        let host: RenderHost = try RenderHost(scene: drawing)
        let plain: StillImage = try Still.still(host, edge: size)
        XCTAssertNotNil(drawing.codeReason, "the uncoded parts are recorded")
        let merged: [(selection: OrchardSelection, kind: PhotonPartKind)] = [
            (.fruit(0), .fruits), (.fruit(1), .fruits), (.lantern(0), .emitters), (.lantern(1), .emitters),
        ]
        for item in merged {
            drawing.setHighlight(item.selection, gain: Self.gain)
            XCTAssertNil(drawing.highlightCodes(of: item.kind, index: 0), "\(item.selection): no codes to cover")
            let selected: StillImage = try Still.still(host, edge: size)
            XCTAssertTrue(selected == plain, "\(item.selection): an uncoded part draws no highlight")
        }
        drawing.setHighlight(.prism(1), gain: Self.gain)
        let prism: StillImage = try Still.still(host, edge: size)
        XCTAssertFalse(prism == plain, "a coded prism is still highlighted")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Still.finish(host, "uncoded highlight")

        // Play goes on: the turn of the selected prism is sent and the rules take it.
        var pure: PhotonOrchardInteraction = Self.makePure(fixture)
        let tick: Int = fixture.tick + 1
        _ = pure.command(.nextPrism, play: fixture.play, tick: tick)
        _ = pure.command(.nextPrism, play: fixture.play, tick: tick)
        XCTAssertEqual(pure.selection, .prism(1), "the second Tab selects prism 1")
        let turn: OrchardInteractionOutput = pure.command(.turn(direction: 1), play: fixture.play, tick: tick)
        let wanted: PhotonOrchardAction = .turn(prism: "p1", direction: 1, tick: tick)
        XCTAssertEqual(turn.actions, [wanted], "the turn is sent")
        var play: PhotonOrchardPlay = fixture.play
        if case .failure(let rejection) = play.apply(wanted) { XCTFail("the turn is refused: \(rejection)") }
        XCTAssertEqual(play.setting, next, "the rules take the turn")
    }

    // MARK: - Input view (T-R03G1706-044, -045)

    func testTouchesDriveThePureController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let camera: OrbitCamera = Self.makePure(fixture).camera

        // A tap selects a prism, fruit or lantern and reads a leaf; it sends nothing. The double-tap window runs out
        // through `time(now:)`. Per kind the first object that some view point picks is tapped.
        let kinds: [(name: String, controls: [OrchardControl], reading: String)] = [
            ("prism", [.prism(1), .prism(2), .prism(3), .prism(0)], "Prism "),
            ("fruit", [.fruit(0), .fruit(1)], "Fruit "),
            ("lantern", [.lantern(0), .lantern(1)], "Lantern "),
            ("leaf", [.leaf(0), .leaf(1), .leaf(2), .leaf(3)], "Leaf at "),
        ]
        for kind in kinds {
            guard let target = Self.firstPicked(kind.controls, fixture, camera: camera) else {
                XCTFail("no view point picks a \(kind.name)")
                continue
            }
            let wanted: OrchardSelection?
            switch target.control {
            case .prism(let k): wanted = .prism(k)
            case .fruit(let i): wanted = .fruit(i)
            case .lantern(let e): wanted = .lantern(e)
            case .leaf: wanted = nil
            }
            let mounted: (view: PhotonOrchardInputView, log: OutputLog) = Self.makeView(fixture)
            var pure: PhotonOrchardInteraction = Self.makePure(fixture)
            var outputs: [OrchardInteractionOutput] = []
            for event in ScenePointerScript.tap(at: target.point, t0: 1) {
                mounted.view.send(event)
                outputs.append(Self.handle(&pure, event, fixture))
            }
            mounted.view.time(now: 3)
            if let timed: OrchardInteractionOutput = pure.deliveredTime(now: 3) { outputs.append(timed) }
            XCTAssertEqual(pure.selection, wanted, "the tap on \(target.control)")
            XCTAssertTrue(Self.actions(outputs).isEmpty, "a tap on \(target.control) sends no action")
            XCTAssertTrue(Self.announces(Self.feedback(outputs), prefix: kind.reading),
                          "a tap on \(target.control) reads it out")
            Self.checkParity("tap \(target.control)", view: mounted.view, log: mounted.log, pure: pure,
                             outputs: outputs)
        }

        // A sweep on prism 1 previews one step and sends it once on release; cancelled before release it sends nothing.
        for direction in [1, -1] {
            for cancelled in [false, true] {
                let label: String = "sweep \(direction)\(cancelled ? " cancelled" : "")"
                guard let events: [PointerEvent] = Self.sweep(1, direction: direction, fixture, camera: camera, t0: 10,
                                                              release: !cancelled) else {
                    XCTFail("\(label): no view point picks prism 1")
                    continue
                }
                let mounted: (view: PhotonOrchardInputView, log: OutputLog) = Self.makeView(fixture)
                var pure: PhotonOrchardInteraction = Self.makePure(fixture)
                var outputs: [OrchardInteractionOutput] = []
                let want: PhotonSetting? = Self.turned(fixture, prism: 1, direction: direction)
                XCTAssertNotNil(want, "\(label): the rules allow the turn")
                for (index, event) in events.enumerated() {
                    mounted.view.send(event)
                    outputs.append(Self.handle(&pure, event, fixture))
                    guard index == Self.dragMoves else { continue }
                    XCTAssertEqual(pure.pending, OrchardPendingTurn(prism: 1, count: direction), "\(label): pending")
                    XCTAssertEqual(mounted.view.interaction?.previewSetting(fixture.play), want, "\(label): preview")
                    XCTAssertTrue(Self.actions(outputs).isEmpty, "\(label): nothing sent before release")
                }
                if cancelled {
                    mounted.view.cancelGesture()
                    outputs.append(pure.cancel())
                }
                let sent: [PhotonOrchardAction] = cancelled
                    ? [] : [.turn(prism: "p1", direction: direction, tick: fixture.tick)]
                XCTAssertEqual(Self.actions(outputs), sent, "\(label): actions")
                XCTAssertNil(pure.pending, "\(label): nothing pending afterwards")
                XCTAssertNil(pure.previewSetting(fixture.play), "\(label): no preview afterwards")
                Self.checkParity(label, view: mounted.view, log: mounted.log, pure: pure, outputs: outputs)
            }
        }
    }

    func testKeyCommandsDriveThePureController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let mounted: (view: PhotonOrchardInputView, log: OutputLog) = Self.makeView(fixture)
        let view: PhotonOrchardInputView = mounted.view
        XCTAssertEqual(view.accessibilityIdentifier, Self.viewIdentifier)
        XCTAssertEqual(view.tick, 0, "the tick before the first action")

        // The table: fourteen keys, each with its title.
        let keys: [UIKeyCommand] = view.keyCommands ?? []
        let bindings: [SceneKeyBinding<OrchardKeyCommand>] = PhotonOrchardInputMap.bindings
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("f", []), ("f", .shift), ("l", []), ("l", .shift),
            (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputEscape, []),
            ("z", .command), ("z", shiftCommand), ("r", .command), (" ", []), ("0", []),
        ]
        var names: Set<String> = []
        var titles: [String] = []
        for key in keys {
            names.insert(SceneAccessibilityProbe.keyName(key.input ?? "", key.modifierFlags))
            titles.append(key.title)
        }
        XCTAssertEqual(table.count, 14, "fourteen rows")
        XCTAssertEqual(keys.count, table.count, "one key command per row")
        XCTAssertEqual(names, SceneAccessibilityProbe.keyNames(table), "the key table")
        XCTAssertEqual(titles.sorted(), Self.keyTitles.sorted(), "the key titles")
        XCTAssertEqual(PhotonOrchardInputView.title(.turn(direction: 0)), "Turn prism", "a turn without a direction")

        // Every command kind through its own key, with the selection expected after it, by hand: 4 prisms (0 pinned),
        // 2 fruits and 2 lanterns, all wrapping.
        let steps: [(command: OrchardKeyCommand, selection: OrchardSelection?)] = [
            (.turn(direction: 1), nil),
            (.nextPrism, .prism(0)), (.turn(direction: 1), .prism(0)),
            (.nextPrism, .prism(1)), (.turn(direction: 1), .prism(1)), (.turn(direction: -1), .prism(1)),
            (.nextPrism, .prism(2)), (.nextPrism, .prism(3)), (.nextPrism, .prism(0)),
            (.previousPrism, .prism(3)), (.clearSelection, nil), (.previousPrism, .prism(3)), (.clearSelection, nil),
            (.nextFruit, .fruit(0)), (.nextFruit, .fruit(1)), (.nextFruit, .fruit(0)), (.previousFruit, .fruit(1)),
            (.clearSelection, nil), (.previousFruit, .fruit(1)), (.clearSelection, nil),
            (.nextLantern, .lantern(0)), (.nextLantern, .lantern(1)), (.nextLantern, .lantern(0)),
            (.previousLantern, .lantern(1)), (.clearSelection, nil), (.previousLantern, .lantern(1)),
            (.clearSelection, nil),
            (.undo, nil), (.redo, nil), (.restart, nil), (.check, nil), (.resetView, nil),
        ]
        var pure: PhotonOrchardInteraction = Self.makePure(fixture)
        var outputs: [OrchardInteractionOutput] = []
        var used: Set<String> = []
        for (index, step) in steps.enumerated() {
            let label: String = "step \(index) \(step.command)"
            guard let key: UIKeyCommand = SceneAccessibilityProbe.key(for: step.command, in: keys, bindings: bindings),
                  let routed: OrchardKeyCommand = SceneKeyCommands.command(of: key, in: bindings) else {
                XCTFail("\(label): no key")
                continue
            }
            XCTAssertEqual(routed, step.command, "\(label): the key routes to its command")
            XCTAssertEqual(key.title, PhotonOrchardInputView.title(step.command), "\(label): title")
            used.insert(key.title)
            view.perform(routed)
            let output: OrchardInteractionOutput = pure.command(step.command, play: fixture.play, tick: fixture.tick)
            outputs.append(output)
            XCTAssertEqual(pure.selection, step.selection, "\(label): the selection")
        }
        XCTAssertEqual(used, Set(Self.keyTitles), "every key was used")
        // Prism 1 turns both ways; without a prism, and on the pinned prism 0, an arrow sends nothing.
        let tick: Int = fixture.tick
        let wanted: [PhotonOrchardAction] = [
            .turn(prism: "p1", direction: 1, tick: tick), .turn(prism: "p1", direction: -1, tick: tick),
            .undo(tick: tick), .redo(tick: tick), .restart(tick: tick), .commit(tick: tick),
        ]
        XCTAssertEqual(Self.actions(outputs), wanted, "the actions of the key sequence")
        let said: [OrchardFeedback] = Self.feedback(outputs)
        XCTAssertTrue(said.contains(.announce("Select a prism first")), "an arrow without a prism says so")
        XCTAssertTrue(said.contains(.announce("Prism 0 is pinned")), "an arrow on a pinned prism says so")
        XCTAssertTrue(said.contains(.cue(.lockPrism)), "an arrow on a pinned prism gives its cue")
        Self.checkParity("keys", view: view, log: mounted.log, pure: pure, outputs: outputs)
        print("PROBE input-keys \(Self.inputID) keys=\(keys.count) commands=\(steps.count)")
    }

    func testElementsPerPrismFruitAndLantern() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let view: PhotonOrchardInputView = Self.makeView(fixture).view
        let controls: [ObjectControl] = PhotonOrchardInputMap.controls(level: fixture.level, play: fixture.play)
        let labels: [Int: String] = [
            100: "Prism 0", 101: "Prism 1", 102: "Prism 2", 103: "Prism 3", 200: "Fruit 0", 201: "Fruit 1",
            300: "Lantern 0", 301: "Lantern 1",
        ]
        XCTAssertEqual(controls.count, labels.count, "one control per prism, fruit and lantern")
        for control in controls {
            XCTAssertEqual(control.label, labels[control.id], "control \(control.id): label")
            XCTAssertEqual(control.actions, SceneHistoryCommand.actionNames, "\(control.label): actions")
            XCTAssertFalse(control.value.isEmpty, "\(control.label): a value")
            XCTAssertFalse(control.value.contains(control.label), "\(control.label): the value leaves the label out")
            guard control.id < 200 else { continue }
            let state: String = control.id == 100 ? "pinned" : "turnable"
            XCTAssertTrue(control.value.hasSuffix(", \(state)"), "\(control.label) is \(state): \(control.value)")
        }
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        let model: [SceneElement] = view.elementModel()
        XCTAssertEqual(elements.count, 8, "eight elements")
        XCTAssertEqual(Set(elements.keys), Set(labels.keys), "one UIKit element per object")
        XCTAssertEqual(model.count, labels.count, "one model entry per object")
        let failures: [String] = SceneAccessibilityProbe.elementFailures(
            Self.inputID, controls: controls, elements: elements, model: model,
            traits: { (control: ObjectControl) -> UIAccessibilityTraits in
                control.id < 200 ? .adjustable : .staticText
            }, touchTarget: Self.touchTarget, tolerance: Self.frameTolerance)
        for failure in failures { XCTFail(failure) }

        // A zoom to the nearest distance pushes objects out of the narrow view: they have no element.
        let centre: Vec2 = Vec2(Self.viewport.x / 2, Self.viewport.y / 2)
        for event in Self.pinch(at: centre, from: 60, to: 480, t0: 5) { view.send(event) }
        let near: PhotonOrchardInteraction = try XCTUnwrap(view.interaction, "a controller")
        XCTAssertEqual(near.orbit.distance, near.orbit.limits.distance.lowerBound, "the nearest distance")
        let kept: Set<Int> = Set(SceneAccessibilityProbe.elements(of: view).keys)
        let outside: Set<Int> = Set(labels.keys).subtracting(kept)
        XCTAssertFalse(outside.isEmpty, "the zoom pushes an object out of the view")
        // By an own projection, no vertex of an object without an element lies in the view. A cut fruit or lantern keeps
        // every vertex of its merged part, so only the vertices its triangles use are its own.
        let objects: [(id: Int, control: OrchardControl)] = [
            (100, .prism(0)), (101, .prism(1)), (102, .prism(2)), (103, .prism(3)), (200, .fruit(0)), (201, .fruit(1)),
            (300, .lantern(0)), (301, .lantern(1)),
        ]
        for object in objects where outside.contains(object.id) {
            var inside: Int = 0
            for mesh in Self.meshes(of: object.control, fixture) {
                XCTAssertFalse(mesh.indices.isEmpty, "\(labels[object.id] ?? ""): a body")
                for index in Set(mesh.indices) {
                    let vertex: Vec3 = mesh.positions[Int(index)]
                    guard let at: Vec2 = SceneTestGeometry.screen(vertex, near.camera, Self.viewport) else { continue }
                    if SceneTestGeometry.inside(at, Self.viewport, margin: 0) { inside += 1 }
                }
            }
            XCTAssertEqual(inside, 0, "\(labels[object.id] ?? ""): \(inside) vertices lie in the view")
        }
        view.perform(.resetView)
        let restored: Set<Int> = Set(SceneAccessibilityProbe.elements(of: view).keys)
        XCTAssertEqual(restored, Set(labels.keys), "Reset view brings every element back")
        print("PROBE input-elements \(Self.inputID) elements=\(elements.count) outside=\(outside.sorted())")
    }

    func testElementActionsDriveThePureController() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let tick: Int = fixture.tick
        let up: PhotonOrchardAction = .turn(prism: "p1", direction: 1, tick: tick)
        let down: PhotonOrchardAction = .turn(prism: "p1", direction: -1, tick: tick)
        let cases: [(name: String, control: Int, steps: [ControlAction], sent: [PhotonOrchardAction],
                     selection: OrchardSelection?)] = [
            ("prism 1 both ways", 101, [.increment, .decrement], [up, down], .prism(1)),
            ("prism 1 activate", 101, [.activate], [], .prism(1)),
            ("pinned prism 0", 100, [.increment, .decrement], [], .prism(0)),
            ("fruit 0 activate", 200, [.activate], [], .fruit(0)),
            ("lantern 1 activate", 301, [.activate], [], .lantern(1)),
            ("Undo", 101, [.named("Undo")], [.undo(tick: tick)], nil),
            ("Redo", 200, [.named("Redo")], [.redo(tick: tick)], nil),
            ("Restart", 300, [.named("Restart")], [.restart(tick: tick)], nil),
            ("Check", 101, [.named("Check")], [.commit(tick: tick)], nil),
        ]
        for access in cases {
            let byElement: (view: PhotonOrchardInputView, log: OutputLog) = Self.makeView(fixture)
            let byEntry: (view: PhotonOrchardInputView, log: OutputLog) = Self.makeView(fixture)
            var pure: PhotonOrchardInteraction = Self.makePure(fixture)
            let driven: (outputs: [OrchardInteractionOutput], trace: [AccessibilityStepTrace]) =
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
            XCTAssertEqual(pure.selection, access.selection, "\(access.name): selection")
            Self.checkParity("\(access.name) by element", view: byElement.view, log: byElement.log, pure: pure,
                             outputs: driven.outputs)
            Self.checkParity("\(access.name) by entry", view: byEntry.view, log: byEntry.log, pure: pure,
                             outputs: driven.outputs)
            let said: [OrchardFeedback] = Self.feedback(driven.outputs)
            if access.steps == [.activate] { XCTAssertFalse(said.isEmpty, "\(access.name): the reading is announced") }
            if access.control == 100 {
                XCTAssertTrue(said.contains(.announce("Prism 0 is pinned")), "a pinned prism answers with its text")
                XCTAssertTrue(said.contains(.cue(.lockPrism)), "a pinned prism answers with its lock cue")
            }
        }

        // The container's "Reset view": offered once the camera has moved, and the same as the reset command.
        let mounted: (view: PhotonOrchardInputView, log: OutputLog) = Self.makeView(fixture)
        var pure: PhotonOrchardInteraction = Self.makePure(fixture)
        let authored: OrbitCamera = pure.camera
        var outputs: [OrchardInteractionOutput] = []
        let centre: Vec2 = Vec2(Self.viewport.x / 2, Self.viewport.y / 2)
        for event in Self.pinch(at: centre, from: 60, to: 90, t0: 5) {
            mounted.view.send(event)
            outputs.append(Self.handle(&pure, event, fixture))
        }
        XCTAssertFalse(pure.camera == authored, "the pinch moves the camera")
        let offered: [UIAccessibilityCustomAction] = mounted.view.accessibilityCustomActions ?? []
        let reset: UIAccessibilityCustomAction = try XCTUnwrap(
            offered.first { (action: UIAccessibilityCustomAction) -> Bool in action.name == "Reset view" },
            "the container offers Reset view")
        let handler: UIAccessibilityCustomAction.Handler = try XCTUnwrap(reset.actionHandler, "with a handler")
        _ = handler(reset)
        outputs.append(pure.command(.resetView, play: fixture.play, tick: tick))
        XCTAssertTrue(pure.camera == authored, "Reset view returns the authored view")
        XCTAssertTrue(Self.actions(outputs).isEmpty, "the camera sends no action")
        Self.checkParity("Reset view", view: mounted.view, log: mounted.log, pure: pure, outputs: outputs)
        XCTAssertFalse(SceneAccessibilityProbe.containerNames(of: mounted.view).contains("Reset view"),
                       "no Reset view at the authored view")
    }

    func testCameraDragOffersResetView() throws {
        let fixture: Fixture = try Self.fixture(Self.inputID)
        let mounted: (view: PhotonOrchardInputView, log: OutputLog) = Self.makeView(fixture)
        let pure: PhotonOrchardInteraction = Self.makePure(fixture)
        let authored: OrbitCamera = pure.camera
        XCTAssertFalse(mounted.view.showsResetView, "no Reset view at the authored view")
        let start: Vec2 = try XCTUnwrap(Self.emptyPoint(fixture, camera: authored), "a point of the view picks nothing")
        let dx: Double = start.x < Self.viewport.x / 2 ? 120 : -120
        let events: [PointerEvent] = ScenePointerScript.drag(from: start, to: Vec2(start.x + dx, start.y),
                                                             moves: Self.dragMoves, t0: 20)
        let dragged: CameraDragResult = SceneAccessibilityProbe.checkCameraDrag(
            Self.inputID, events: events, view: mounted.view, log: mounted.log, pure: pure, viewport: Self.viewport,
            snapshot: fixture.snapshot, state: fixture.play, tick: fixture.tick, authored: authored,
            hasAction: { (output: OrchardInteractionOutput) -> Bool in !output.actions.isEmpty })
        for failure in dragged.failures { XCTFail(failure) }
        XCTAssertTrue(dragged.reset, "Reset view returns the authored view")
    }
}
#endif
