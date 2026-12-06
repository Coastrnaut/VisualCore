// SceneInteractionViewTests — feature R03-G06-06 T-R03G0606-009 (agent D) (lift L9; research D8; contracts/
// interaction.md, section "VisualCoreUI"): a fake driver behind a small subclass shows that the game's `update` builds
// the driver once per level and sets the scene; `send`, `perform` and `performAccessibility` reach the driver with the
// view's size, the scene and the tick and deliver in order; "Reset view" (id −1) sends the reset command only for
// activate and `.resetView`; `time(now:)` delivers only outputs the driver does not call quiet; `cancelGesture()`
// forgets the touches; synthetic touches go through `SceneInputHost` (oldest first, smallest free id); the key
// commands follow the driver's table; every delivery refreshes the elements before `onOutput` sees the output; a
// layout without a touch down re-frames the driver; leaving the window with a touch down cancels the gesture.
#if os(iOS)
import CoreGraphics
import UIKit
import VisualCoreMath
import VisualCoreScenes
import XCTest
@testable import VisualCoreUI

/// The key commands of the fake driver.
enum FakeSceneCommand: Sendable, Equatable {
    /// Moves the camera (so "Reset view" is offered).
    case apply
    /// Returns the camera to the authored view.
    case resetView
}

/// The output of the fake driver.
struct FakeSceneOutput: Equatable {
    /// What the driver did, empty for nothing.
    var actions: [String] = []
    /// Whether the camera moved.
    var cameraChanged: Bool = false
    /// The selection after the call.
    var selection: Int?
}

/// A pure driver that logs every call; snapshots and states are plain integers.
struct FakeSceneDriver: SceneInteractionDriving {
    typealias Snapshot = Int
    typealias State = Int

    /// The level the driver was made for.
    let level: Int
    /// The camera orbit.
    var orbit: BoundedOrbit
    /// The selected control id, nil for none.
    var selection: Int?
    /// One line per call, in order.
    var log: [String] = []
    /// The viewports of every `reframe(viewport:)`.
    var reframes: [Vec2] = []

    /// A driver for `level` at the authored view, nothing selected.
    init(level: Int) {
        self.level = level
        self.orbit = BoundedOrbit(limits: Self.limits)
    }

    /// Valid limits (authored pitch 0.2, distance 5, around the origin); the force-try cannot trap.
    static let limits: OrbitLimits = try! OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 1...10,
                                                      target: Vec3(0, 0, 0), authoredYaw: 0, authoredPitch: 0.2,
                                                      authoredDistance: 5)

    var camera: OrbitCamera { orbit.camera }

    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Int, state: Int,
                         tick: Int) -> FakeSceneOutput {
        log.append("handle \(event.id) \(event.phase) \(event.location.x),\(event.location.y) "
                   + "\(viewport.x)x\(viewport.y) s\(snapshot) st\(state) t\(tick)")
        return FakeSceneOutput(actions: ["handle"], selection: selection)
    }

    mutating func command(_ command: FakeSceneCommand, state: Int, tick: Int) -> FakeSceneOutput {
        log.append("command \(command) st\(state) t\(tick)")
        switch command {
        case .apply: orbit.orbit(dYaw: 0.25, dPitch: 0)
        case .resetView: orbit.reset()
        }
        return FakeSceneOutput(cameraChanged: true, selection: selection)
    }

    mutating func accessibility(_ action: ControlAction, control id: Int, state: Int, tick: Int) -> FakeSceneOutput {
        log.append("accessibility \(id) \(action) st\(state) t\(tick)")
        if action == .increment { selection = id }
        return FakeSceneOutput(actions: ["accessibility"], selection: selection)
    }

    mutating func time(now: Double) -> FakeSceneOutput {
        log.append("time \(now)")
        if now >= 1 { selection = 7 }
        return FakeSceneOutput(selection: selection)
    }

    mutating func cancel() -> FakeSceneOutput {
        log.append("cancel")
        return FakeSceneOutput(selection: selection)
    }

    mutating func reframe(viewport: Vec2) {
        reframes.append(viewport)
    }

    static func isQuiet(_ output: FakeSceneOutput, before: FakeSceneDriver) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.selection == before.selection
    }

    static var resetViewCommand: FakeSceneCommand { .resetView }

    static var keyBindings: [SceneKeyBinding<FakeSceneCommand>] {
        [SceneKeyBinding(input: "\r", modifiers: [], command: .apply),
         SceneKeyBinding(input: "0", modifiers: [], command: .resetView)]
    }

    static func keyTitle(_ command: FakeSceneCommand) -> String {
        command == .apply ? "Apply" : "Reset view"
    }
}

/// A game view over the fake driver: one adjustable control (id 0, a sphere at the origin) whose value is the
/// selection; focus moves are recorded.
final class FakeSceneInputView: SceneInteractionView<FakeSceneDriver> {
    /// The level of the last update.
    private(set) var level: Int?
    /// Every focus move, in order.
    private(set) var focusRequests: [Int?] = []

    /// A view named "fake-scene-input".
    init() {
        super.init(accessibilityIdentifier: "fake-scene-input")
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("FakeSceneInputView is made in code only")
    }

    /// The game's update: a new driver per level, then the scene.
    func update(level: Int, snapshot: Int, state: Int, tick: Int? = nil) {
        if self.level != level || driver == nil {
            replaceDriver(FakeSceneDriver(level: level))
            self.level = level
        }
        setScene(snapshot: snapshot, state: state, tick: tick ?? state)
    }

    override func elementModel() -> [SceneElement] {
        let value: String = driver?.selection.map { String($0) } ?? "none"
        guard let control = try? ObjectControl(id: 0, label: "Ball", value: value, kind: .adjustable) else {
            return []
        }
        return projectedElements(controls: [control],
                                 framing: [Pickable(id: 0, shape: .sphere(center: Vec3(0, 0, 0), radius: 0.5))])
    }

    override func accessibilityFocus(id: Int?) {
        focusRequests.append(id)
    }
}

@MainActor
final class SceneInteractionViewTests: XCTestCase {
    // MARK: Fixtures

    /// A 320 × 480 view collecting its outputs into `outputs`.
    private func makeView(_ outputs: OutputBox) -> FakeSceneInputView {
        let view = FakeSceneInputView()
        view.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
        view.onOutput = { (output: FakeSceneOutput) in outputs.items.append(output) }
        return view
    }

    /// The delivered outputs, in order.
    private final class OutputBox {
        var items: [FakeSceneOutput] = []
    }

    /// Synthetic touches `keys` at `points` with `times` through the host path.
    private func touch(_ view: FakeSceneInputView, _ phase: PointerPhase, _ keys: [NSObject], _ points: [CGPoint],
                       _ times: [Double]) {
        view.forward(phase, locations: points, timestamps: times, keys: keys.map { ObjectIdentifier($0) })
    }

    // MARK: Update

    func testNothingIsDeliveredBeforeUpdate() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.send(PointerEvent(id: 1, phase: .began, location: Vec2(1, 1), timestamp: 1))
        view.perform(.apply)
        view.performAccessibility(id: 0, action: .activate)
        view.performAccessibility(id: SceneAccessibility.resetViewID, action: .activate)
        view.time(now: 5)
        view.cancelGesture()
        view.refreshAccessibility()
        XCTAssertNil(view.driver)
        XCTAssertTrue(outputs.items.isEmpty)
        XCTAssertTrue(view.accessibilityModel.isEmpty)
        XCTAssertEqual(view.tick, 0)
    }

    func testUpdateBuildsTheDriverOncePerLevel() throws {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        XCTAssertEqual(view.driver?.level, 1)
        XCTAssertEqual(view.snapshot, 10)
        XCTAssertEqual(view.state, 3)
        XCTAssertEqual(view.tick, 3, "nil tick uses the game's default")
        view.perform(.apply)
        view.update(level: 1, snapshot: 11, state: 4, tick: 9)
        XCTAssertEqual(view.driver?.log, ["command apply st3 t3"], "the same level keeps the driver")
        XCTAssertEqual(view.tick, 9)
        touch(view, .began, [NSObject()], [CGPoint(x: 5, y: 5)], [1])
        XCTAssertEqual(view.touchCount, 1)
        view.update(level: 2, snapshot: 12, state: 5)
        let driver: FakeSceneDriver = try XCTUnwrap(view.driver)
        XCTAssertEqual(driver.level, 2)
        XCTAssertTrue(driver.log.isEmpty, "a new level makes a new driver")
        XCTAssertFalse(driver.orbit.isMoved)
        XCTAssertEqual(view.touchCount, 0, "a new driver forgets the live touches")
        XCTAssertEqual(outputs.items.count, 2, "update itself delivers nothing")
    }

    // MARK: Entry points

    func testSendCarriesViewportSceneAndTick() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3, tick: 4)
        view.send(PointerEvent(id: 2, phase: .moved, location: Vec2(5, 6), timestamp: 1))
        XCTAssertEqual(view.driver?.log, ["handle 2 moved 5.0,6.0 320.0x480.0 s10 st3 t4"])
        XCTAssertEqual(outputs.items, [FakeSceneOutput(actions: ["handle"], selection: nil)])
    }

    func testPerformAndAccessibilityRouteToTheDriver() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        view.perform(.apply)
        view.performAccessibility(id: 0, action: .increment)
        view.performAccessibility(id: 0, action: .named("Lift"))
        XCTAssertEqual(view.driver?.log, ["command apply st3 t3", "accessibility 0 increment st3 t3",
                                          "accessibility 0 named(\"Lift\") st3 t3"])
        XCTAssertEqual(outputs.items.count, 3)
        XCTAssertEqual(outputs.items.last?.selection, 0)
    }

    func testResetViewOnTheContainerSendsTheResetCommand() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        view.perform(.apply)
        XCTAssertTrue(view.showsResetView, "a moved orbit offers Reset view")
        let reset: Int = SceneAccessibility.resetViewID
        view.performAccessibility(id: reset, action: .increment)
        view.performAccessibility(id: reset, action: .named("Reset view"))
        XCTAssertEqual(view.driver?.log.count, 1, "other actions on id -1 do nothing")
        view.performAccessibility(id: reset, action: .activate)
        XCTAssertEqual(view.driver?.log.last, "command resetView st3 t3")
        XCTAssertFalse(view.showsResetView)
        view.performAccessibility(id: reset, action: .resetView)
        XCTAssertEqual(view.driver?.log.count, 3)
        XCTAssertEqual(outputs.items.count, 3, "never routed through accessibility(_:control:)")
        XCTAssertFalse(view.driver?.log.contains { $0.hasPrefix("accessibility") } ?? true)
    }

    func testTimeDeliversOnlyOutputsThatAreNotQuiet() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        view.time(now: 0.5)
        XCTAssertTrue(outputs.items.isEmpty, "nothing changed: quiet")
        view.time(now: 1)
        XCTAssertEqual(outputs.items, [FakeSceneOutput(selection: 7)], "the selection changed against before")
        view.time(now: 2)
        XCTAssertEqual(outputs.items.count, 1, "the same selection again: quiet")
        XCTAssertEqual(view.driver?.log, ["time 0.5", "time 1.0", "time 2.0"], "the driver advances either way")
    }

    func testCancelGestureForgetsTouchesAndDelivers() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        touch(view, .began, [NSObject()], [CGPoint(x: 1, y: 1)], [1])
        view.cancelGesture()
        XCTAssertEqual(view.touchCount, 0, "touches are forgotten even without a driver")
        XCTAssertTrue(outputs.items.isEmpty)
        view.update(level: 1, snapshot: 10, state: 3)
        touch(view, .began, [NSObject(), NSObject()], [CGPoint(x: 1, y: 1), CGPoint(x: 2, y: 2)], [2, 3])
        XCTAssertEqual(view.touchCount, 2)
        view.cancelGesture()
        XCTAssertEqual(view.touchCount, 0)
        XCTAssertEqual(view.driver?.log.last, "cancel")
        XCTAssertEqual(outputs.items.count, 3)
    }

    func testApplyWritesTheDriverBackAndDeliversOnlyAnOutput() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        view.apply { (driver: inout FakeSceneDriver, state: Int) -> FakeSceneOutput? in
            driver.selection = state
            return nil
        }
        XCTAssertEqual(view.driver?.selection, 3)
        XCTAssertTrue(outputs.items.isEmpty)
        view.apply { (driver: inout FakeSceneDriver, _: Int) -> FakeSceneOutput? in
            FakeSceneOutput(actions: ["select"], selection: driver.selection)
        }
        XCTAssertEqual(outputs.items, [FakeSceneOutput(actions: ["select"], selection: 3)])
    }

    // MARK: Touches and keys

    func testTouchesGoThroughTheHostOldestFirst() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        let a = NSObject(), b = NSObject()
        touch(view, .began, [a, b], [CGPoint(x: 30, y: 40), CGPoint(x: 7, y: 9)], [2, 1])
        touch(view, .moved, [NSObject()], [CGPoint(x: 1, y: 1)], [3])
        touch(view, .ended, [b], [CGPoint(x: 8, y: 9)], [4])
        XCTAssertEqual(view.driver?.log, [
            "handle 1 began 7.0,9.0 320.0x480.0 s10 st3 t3",
            "handle 2 began 30.0,40.0 320.0x480.0 s10 st3 t3",
            "handle 1 ended 8.0,9.0 320.0x480.0 s10 st3 t3",
        ], "older first, smallest free id, an unknown move gives nothing")
        XCTAssertEqual(view.touchCount, 1)
        XCTAssertEqual(outputs.items.count, 3)
    }

    func testKeyCommandsFollowTheDriverTable() throws {
        let outputs = OutputBox()
        let view = makeView(outputs)
        XCTAssertTrue(view.canBecomeFirstResponder)
        let keys: [UIKeyCommand] = try XCTUnwrap(view.keyCommands)
        XCTAssertEqual(keys.map(\.title), ["Apply", "Reset view"])
        XCTAssertEqual(keys.map(\.input), ["\r", "0"])
        XCTAssertEqual(keys.map { FakeSceneInputView.command(of: $0) }, [.apply, .resetView])
        let foreign = UIKeyCommand(input: "x", modifierFlags: [], action: #selector(UIView.layoutSubviews))
        XCTAssertNil(FakeSceneInputView.command(of: foreign))
        view.handleKeyCommand(keys[0])
        XCTAssertTrue(outputs.items.isEmpty, "a key before update does nothing")
        view.update(level: 1, snapshot: 10, state: 3)
        view.handleKeyCommand(keys[0])
        view.handleKeyCommand(foreign)
        XCTAssertEqual(view.driver?.log, ["command apply st3 t3"])
    }

    // MARK: Accessibility, layout and window

    func testElementsRefreshBeforeEachDelivery() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        XCTAssertEqual(view.accessibilityModel.map(\.value), ["none"])
        XCTAssertEqual(view.elementIDs, [0])
        XCTAssertEqual(view.objectElements.count, 1)
        let frame: SceneFrame? = view.accessibilityModel.first?.frame
        XCTAssertGreaterThanOrEqual(frame?.width ?? 0, 44, "grown to the touch target")
        var seen: [String] = []
        view.onOutput = { [unowned view] (_: FakeSceneOutput) in
            seen.append(view.accessibilityModel.first?.value ?? "")
        }
        view.performAccessibility(id: 0, action: .increment)
        XCTAssertEqual(seen, ["0"], "onOutput sees the refreshed model")
        XCTAssertEqual(view.accessibilityModel.map(\.value), ["0"])
    }

    func testLayoutReframesOnlyWithoutATouchDown() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        view.update(level: 1, snapshot: 10, state: 3)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        XCTAssertEqual(view.driver?.reframes.last, Vec2(320, 480))
        let count: Int = view.driver?.reframes.count ?? 0
        touch(view, .began, [NSObject()], [CGPoint(x: 1, y: 1)], [1])
        view.frame = CGRect(x: 0, y: 0, width: 480, height: 320)
        view.layoutIfNeeded()
        XCTAssertEqual(view.driver?.reframes.count, count, "no re-frame while a touch is down")
    }

    func testLeavingTheWindowWithATouchDownCancels() {
        let outputs = OutputBox()
        let view = makeView(outputs)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        window.addSubview(view)
        view.update(level: 1, snapshot: 10, state: 3)
        touch(view, .began, [NSObject()], [CGPoint(x: 1, y: 1)], [1])
        view.removeFromSuperview()
        XCTAssertEqual(view.touchCount, 0)
        XCTAssertEqual(view.driver?.log.last, "cancel")
        window.addSubview(view)
        view.removeFromSuperview()
        XCTAssertEqual(view.driver?.log.filter { $0 == "cancel" }.count, 1, "no touch down: nothing to cancel")
        XCTAssertTrue(view.focusRequests.isEmpty)
    }
}
#endif
