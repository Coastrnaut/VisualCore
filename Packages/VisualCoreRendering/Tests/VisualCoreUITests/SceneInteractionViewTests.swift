// SceneInteractionViewTests — feature R03-G06-06 T-R03G0606-009 (agent D) (lift L9; research D8; contracts/
// interaction.md, section "VisualCoreUI"): a fake driver behind a small subclass shows that the game's `update` builds
// the driver once per level and sets the scene; `send`, `perform` and `performAccessibility` reach the driver with the
// view's size, the scene and the tick and deliver in order; "Reset view" (id −1) sends the reset command only for
// activate and `.resetView`; `time(now:)` delivers only outputs the driver does not call quiet; `cancelGesture()`
// forgets the touches; synthetic touches go through `SceneInputHost` (oldest first, smallest free id); the key
// commands follow the driver's table; every delivery refreshes the elements before `onOutput` sees the output; a
// layout without a touch down re-frames the driver; leaving the window with a touch down cancels the gesture.
//
// R03-G06-06 T-R03G0606-038 (agent Q): the "selected by focus" rule (`selectsOnFocus`: focus selects a control that
// is not selected, focus leaving the controls clears only a selection focus made, an output that clears the selection
// forgets it, off by default) and the trailing read-only elements (`trailingElements()`: one static-text element per
// visible entry after the control elements, the same objects while the entries are unchanged), plus the protocol's
// default focus hooks (`SceneInteractionFocusTrailingTests`, swift-testing).
//
// R03-G07-06 T-R03G0706-007 (agent B2) (lift L5; research D8): the default quiet rule of a "select, then twist"
// driver (`TwistSelectionOutput`, `TwistSelectionState`): quiet only with no action, no camera change, no feedback and
// the same selection and pending step; each of the five fields toggled once is not quiet; a driver that declares its
// own `isQuiet(_:before:)` keeps it (`TwistSelectionQuietTests`, swift-testing).
#if os(iOS)
import CoreGraphics
import Testing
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

    var focusSelection: Int? { selection }

    mutating func selectForFocus(_ id: Int?, state: Int) -> FakeSceneOutput? {
        log.append("focus \(id.map { String($0) } ?? "nil") st\(state)")
        selection = id
        return FakeSceneOutput(actions: ["focus"], selection: selection)
    }

    static func clearsFocusSelection(_ output: FakeSceneOutput) -> Bool {
        output.selection == nil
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

/// A driver that keeps every protocol default (no re-frame, no focus selection): only the requirements without one.
struct MinimalSceneDriver: SceneInteractionDriving {
    typealias Snapshot = Int
    typealias State = Int

    var orbit: BoundedOrbit = BoundedOrbit(limits: FakeSceneDriver.limits)

    var camera: OrbitCamera { orbit.camera }

    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Int, state: Int,
                         tick: Int) -> FakeSceneOutput {
        FakeSceneOutput()
    }

    mutating func command(_ command: FakeSceneCommand, state: Int, tick: Int) -> FakeSceneOutput {
        FakeSceneOutput()
    }

    mutating func accessibility(_ action: ControlAction, control id: Int, state: Int, tick: Int) -> FakeSceneOutput {
        FakeSceneOutput()
    }

    mutating func time(now: Double) -> FakeSceneOutput { FakeSceneOutput() }

    mutating func cancel() -> FakeSceneOutput { FakeSceneOutput() }

    static func isQuiet(_ output: FakeSceneOutput, before: MinimalSceneDriver) -> Bool { true }

    static var resetViewCommand: FakeSceneCommand { .resetView }

    static var keyBindings: [SceneKeyBinding<FakeSceneCommand>] { [] }

    static func keyTitle(_ command: FakeSceneCommand) -> String { "" }
}

/// A game view over the fake driver that keeps the base's focus rule: one adjustable control (id 0, a sphere at the
/// origin) and, after it, the trailing read-only entries "Plate" (id 100, a sphere at the origin) and "Far" (id 101,
/// a sphere far outside the view, so hidden).
final class FocusSceneInputView: SceneInteractionView<FakeSceneDriver> {
    /// The label of the visible trailing entry; a change makes new trailing elements.
    var plateLabel: String = "Plate"

    /// A view named "focus-scene-input" with the "selected by focus" rule on or off.
    init(selectsOnFocus: Bool) {
        super.init(accessibilityIdentifier: "focus-scene-input", selectsOnFocus: selectsOnFocus)
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("FocusSceneInputView is made in code only")
    }

    /// The game's update: a new driver for level 1 once, then the scene.
    func update(snapshot: Int, state: Int) {
        if driver == nil { replaceDriver(FakeSceneDriver(level: 1)) }
        setScene(snapshot: snapshot, state: state, tick: state)
    }

    override func elementModel() -> [SceneElement] {
        guard let control = try? ObjectControl(id: 0, label: "Ball", value: "v", kind: .adjustable) else { return [] }
        return projectedElements(controls: [control],
                                 framing: [Pickable(id: 0, shape: .sphere(center: Vec3(0, 0, 0), radius: 0.5))])
    }

    override func trailingElements() -> [SceneElement] {
        var list: [ObjectControl] = []
        if let plate = try? ObjectControl(id: 100, label: plateLabel) { list.append(plate) }
        if let far = try? ObjectControl(id: 101, label: "Far") { list.append(far) }
        guard let set = try? SceneControls(list) else { return [] }
        let framing: [Pickable] = [
            Pickable(id: 100, shape: .sphere(center: Vec3(0, 0, 0), radius: 0.5)),
            Pickable(id: 101, shape: .sphere(center: Vec3(1_000, 0, 0), radius: 0.5)),
        ]
        return projectedElements(controls: set, framing: framing)
    }
}

/// The delivered outputs of a focus view, in order.
@MainActor
final class FocusOutputLog {
    var items: [FakeSceneOutput] = []
}

@Suite("SceneInteractionView focus rule and trailing elements")
@MainActor
struct SceneInteractionFocusTrailingTests {
    /// A 320 × 480 focus view at its first scene (snapshot 10, state 3), logging its outputs.
    static func makeView(selectsOnFocus: Bool) -> (view: FocusSceneInputView, log: FocusOutputLog) {
        let view: FocusSceneInputView = FocusSceneInputView(selectsOnFocus: selectsOnFocus)
        view.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
        let log: FocusOutputLog = FocusOutputLog()
        view.onOutput = { (output: FakeSceneOutput) in log.items.append(output) }
        view.update(snapshot: 10, state: 3)
        return (view, log)
    }

    @Test("focus selects a control once and leaving the controls clears the selection focus made")
    func focusSelectsAndLeavingClears() {
        let made: (view: FocusSceneInputView, log: FocusOutputLog) = Self.makeView(selectsOnFocus: true)
        let view: FocusSceneInputView = made.view
        #expect(view.selectsOnFocus)
        view.accessibilityFocus(id: 0)
        #expect(view.driver?.selection == 0, "focus selected control 0")
        #expect(view.selectedByFocus, "the selection is marked as made by focus")
        #expect(made.log.items == [FakeSceneOutput(actions: ["focus"], selection: 0)])
        view.accessibilityFocus(id: 0)
        #expect(made.log.items.count == 1, "focus on the selected control delivers nothing")
        view.accessibilityFocus(id: nil)
        #expect(view.driver?.selection == nil, "focus leaving the controls cleared the selection")
        #expect(!view.selectedByFocus)
        #expect(made.log.items.count == 2)
        view.accessibilityFocus(id: nil)
        #expect(made.log.items.count == 2, "a second focus move off the controls delivers nothing")
        #expect(view.driver?.log == ["focus 0 st3", "focus nil st3"])
    }

    @Test("focus leaving the controls keeps a selection that focus did not make")
    func focusKeepsOtherSelections() {
        let made: (view: FocusSceneInputView, log: FocusOutputLog) = Self.makeView(selectsOnFocus: true)
        made.view.performAccessibility(id: 0, action: .increment)
        #expect(made.view.driver?.selection == 0, "increment selected control 0")
        #expect(!made.view.selectedByFocus)
        made.view.accessibilityFocus(id: nil)
        #expect(made.view.driver?.selection == 0, "the selection stays")
        #expect(made.log.items.count == 1, "nothing delivered for the focus move")
    }

    @Test("an output that clears the selection forgets that focus made it")
    func clearingOutputForgetsFocus() {
        let made: (view: FocusSceneInputView, log: FocusOutputLog) = Self.makeView(selectsOnFocus: true)
        made.view.accessibilityFocus(id: 0)
        #expect(made.view.selectedByFocus)
        made.view.apply { (driver: inout FakeSceneDriver, _: Int) -> FakeSceneOutput? in
            driver.selection = nil
            return FakeSceneOutput(actions: ["clear"], selection: nil)
        }
        #expect(!made.view.selectedByFocus, "the cleared selection is no longer focus-made")
        made.view.accessibilityFocus(id: nil)
        #expect(made.log.items.count == 2, "focus leaving delivers nothing more")
    }

    @Test("the rule is off by default and before a scene")
    func ruleOffByDefault() {
        let off: (view: FocusSceneInputView, log: FocusOutputLog) = Self.makeView(selectsOnFocus: false)
        #expect(!off.view.selectsOnFocus)
        off.view.accessibilityFocus(id: 0)
        #expect(off.view.driver?.selection == nil, "no selection without the rule")
        #expect(off.log.items.isEmpty)
        let early: FocusSceneInputView = FocusSceneInputView(selectsOnFocus: true)
        early.selectOnFocus(id: 0)
        #expect(early.driver == nil, "nothing happens before a driver and a state")
        #expect(!early.selectedByFocus)
    }

    @Test("trailing entries become read-only elements after the controls, kept while unchanged")
    func trailingElementsFollowTheControls() throws {
        let view: FocusSceneInputView = Self.makeView(selectsOnFocus: true).view
        #expect(view.trailingObjectElements.count == 1, "the hidden entry has no element")
        let plate: UIAccessibilityElement = try #require(view.trailingObjectElements.first)
        #expect(plate.accessibilityLabel == "Plate")
        #expect(plate.accessibilityTraits == .staticText)
        #expect(plate.accessibilityCustomActions?.isEmpty ?? true, "read-only: no actions")
        let listed: [NSObject] = (view.accessibilityElements ?? []).compactMap { $0 as? NSObject }
        let expected: [NSObject] = view.objectElements + view.trailingObjectElements
        #expect(listed.count == expected.count)
        for (shown, wanted) in zip(listed, expected) {
            #expect(shown === wanted, "controls first, then the trailing elements")
        }
        view.refreshAccessibility()
        #expect(view.trailingObjectElements.first === plate, "unchanged entries keep the same element")
        view.plateLabel = "Plate 2"
        view.refreshAccessibility()
        let renamed: UIAccessibilityElement = try #require(view.trailingObjectElements.first)
        #expect(renamed !== plate, "changed entries make new elements")
        #expect(renamed.accessibilityLabel == "Plate 2")
    }

    @Test("a view without trailing entries lists only its controls")
    func noTrailingByDefault() {
        let view: FakeSceneInputView = FakeSceneInputView()
        view.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
        view.update(level: 1, snapshot: 10, state: 3)
        #expect(view.trailingObjectElements.isEmpty)
        #expect((view.accessibilityElements ?? []).count == view.objectElements.count)
    }

    @Test("the protocol's focus defaults select nothing")
    func protocolFocusDefaults() {
        var driver: MinimalSceneDriver = MinimalSceneDriver()
        #expect(driver.focusSelection == nil)
        #expect(driver.selectForFocus(0, state: 3) == nil)
        #expect(!MinimalSceneDriver.clearsFocusSelection(FakeSceneOutput()))
        let view: SceneInteractionView<MinimalSceneDriver> =
            SceneInteractionView<MinimalSceneDriver>(accessibilityIdentifier: "minimal", selectsOnFocus: true)
        view.replaceDriver(driver)
        view.setScene(snapshot: 1, state: 2, tick: 2)
        var delivered: Int = 0
        view.onOutput = { (_: FakeSceneOutput) in delivered += 1 }
        view.accessibilityFocus(id: 0)
        #expect(delivered == 0, "a nil focus output delivers nothing")
        #expect(!view.selectedByFocus)
    }
}

/// The output of the "select, then twist" fake drivers: every field the L5 quiet rule reads.
struct TwistFakeOutput: TwistSelectionOutput {
    /// What the driver did, empty for nothing.
    var actions: [String] = []
    /// Whether the camera moved.
    var cameraChanged: Bool = false
    /// The cues and announcements, empty for none.
    var feedback: [String] = []
    /// The selection after the call.
    var selection: Int?
    /// The pending step after the call (a signed step count).
    var pending: Int?
}

/// A "select, then twist" driver that takes the default `isQuiet(_:before:)` of `SceneInteractionDriving`.
struct TwistDefaultDriver: SceneInteractionDriving, TwistSelectionState {
    typealias Snapshot = Int
    typealias State = Int

    var orbit: BoundedOrbit = BoundedOrbit(limits: FakeSceneDriver.limits)
    /// The selected control id, nil for none.
    var selection: Int?
    /// The pending step, nil for none.
    var pending: Int?

    var camera: OrbitCamera { orbit.camera }

    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Int, state: Int,
                         tick: Int) -> TwistFakeOutput {
        TwistFakeOutput(selection: selection, pending: pending)
    }

    mutating func command(_ command: FakeSceneCommand, state: Int, tick: Int) -> TwistFakeOutput {
        TwistFakeOutput(selection: selection, pending: pending)
    }

    mutating func accessibility(_ action: ControlAction, control id: Int, state: Int, tick: Int) -> TwistFakeOutput {
        TwistFakeOutput(selection: selection, pending: pending)
    }

    mutating func time(now: Double) -> TwistFakeOutput { TwistFakeOutput(selection: selection, pending: pending) }

    mutating func cancel() -> TwistFakeOutput { TwistFakeOutput(selection: selection, pending: pending) }

    static var resetViewCommand: FakeSceneCommand { .resetView }

    static var keyBindings: [SceneKeyBinding<FakeSceneCommand>] { [] }

    static func keyTitle(_ command: FakeSceneCommand) -> String { "" }
}

/// A "select, then twist" driver that declares its own quiet rule (only actions count), so the default is not used.
struct TwistOwnRuleDriver: SceneInteractionDriving, TwistSelectionState {
    typealias Snapshot = Int
    typealias State = Int

    var orbit: BoundedOrbit = BoundedOrbit(limits: FakeSceneDriver.limits)
    /// The selected control id, nil for none.
    var selection: Int?
    /// The pending step, nil for none.
    var pending: Int?

    var camera: OrbitCamera { orbit.camera }

    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Int, state: Int,
                         tick: Int) -> TwistFakeOutput {
        TwistFakeOutput()
    }

    mutating func command(_ command: FakeSceneCommand, state: Int, tick: Int) -> TwistFakeOutput {
        TwistFakeOutput()
    }

    mutating func accessibility(_ action: ControlAction, control id: Int, state: Int, tick: Int) -> TwistFakeOutput {
        TwistFakeOutput()
    }

    mutating func time(now: Double) -> TwistFakeOutput { TwistFakeOutput() }

    mutating func cancel() -> TwistFakeOutput { TwistFakeOutput() }

    /// The driver's own rule: quiet whenever no action was produced.
    static func isQuiet(_ output: TwistFakeOutput, before: TwistOwnRuleDriver) -> Bool {
        output.actions.isEmpty
    }

    static var resetViewCommand: FakeSceneCommand { .resetView }

    static var keyBindings: [SceneKeyBinding<FakeSceneCommand>] { [] }

    static func keyTitle(_ command: FakeSceneCommand) -> String { "" }
}

@Suite("Default quiet rule of a select-then-twist driver (L5)")
struct TwistSelectionQuietTests {
    /// The quiet rule as `SceneInteractionView` reaches it: through the protocol's witness, in a generic context.
    static func quiet<Driver: SceneInteractionDriving>(_ output: Driver.Output, before: Driver) -> Bool {
        Driver.isQuiet(output, before: before)
    }

    /// A driver with control 2 selected and a pending step of 1, and the output that leaves both unchanged.
    static var before: TwistDefaultDriver { TwistDefaultDriver(selection: 2, pending: 1) }
    static var unchanged: TwistFakeOutput { TwistFakeOutput(selection: 2, pending: 1) }

    @Test("an output with nothing new is quiet")
    func unchangedIsQuiet() {
        #expect(Self.quiet(Self.unchanged, before: Self.before))
        #expect(TwistDefaultDriver.isQuiet(Self.unchanged, before: Self.before))
        #expect(Self.unchanged.isEventless)
        #expect(Self.quiet(TwistFakeOutput(), before: TwistDefaultDriver()), "nothing selected, nothing pending")
    }

    @Test("each field toggled once is not quiet")
    func eachFieldBreaksQuiet() {
        var toggled: [(String, TwistFakeOutput)] = []
        var output: TwistFakeOutput = Self.unchanged
        output.actions = ["twist"]
        toggled.append(("actions", output))
        output = Self.unchanged
        output.cameraChanged = true
        toggled.append(("cameraChanged", output))
        output = Self.unchanged
        output.feedback = ["cue"]
        toggled.append(("feedback", output))
        output = Self.unchanged
        output.selection = 3
        toggled.append(("selection", output))
        output = Self.unchanged
        output.selection = nil
        toggled.append(("selection cleared", output))
        output = Self.unchanged
        output.pending = 2
        toggled.append(("pending", output))
        output = Self.unchanged
        output.pending = nil
        toggled.append(("pending cleared", output))
        for (name, changed) in toggled {
            #expect(!Self.quiet(changed, before: Self.before), "\(name)")
        }
        #expect(toggled.count == 7)
    }

    @Test("isEventless ignores selection and pending step")
    func eventlessIgnoresSelection() {
        #expect(TwistFakeOutput(selection: 9, pending: -4).isEventless)
        #expect(!TwistFakeOutput(feedback: ["announce"]).isEventless)
        #expect(!TwistFakeOutput(cameraChanged: true).isEventless)
        #expect(!TwistFakeOutput(actions: ["a"]).isEventless)
    }

    @Test("a driver that declares its own isQuiet keeps it")
    func ownRuleWins() {
        let before: TwistOwnRuleDriver = TwistOwnRuleDriver(selection: 2, pending: 1)
        let changed: TwistFakeOutput = TwistFakeOutput(cameraChanged: true, feedback: ["cue"], selection: 5,
                                                       pending: nil)
        #expect(Self.quiet(changed, before: before), "own rule: no action is quiet")
        #expect(!changed.isQuiet(before: before), "the shared rule would not call it quiet")
        #expect(!Self.quiet(TwistFakeOutput(actions: ["twist"]), before: before))
    }
}
#endif
