// SceneInputTestKitTests.swift — feature R03-G06-06 T-R03G0606-039 (agent S). iOS simulator tests of the UIKit
// input-test kit (VisualCoreUI/SceneInputTestKit.swift):
//   - `elements(of:)` keeps only "scene-object-<id>" elements, by id; `containerNames(of:)` lists the view's actions;
//   - `runAction` runs a named action's handler and reports whether it was found (false for a nil element);
//   - `keyName` is "<input debug text>#<modifier raw value>"; `keyNames` collapses equal rows;
//   - `key(for:in:bindings:)` finds the key command a table routes to a command;
//   - `placeForTesting` sets the frame to the viewport at the origin.
// R03-G06-06 T-R03G0606-046 (agent A): the lifted element checks — `frame(_:holds:tolerance:)` at and past the
// tolerance on each edge, `frame(_:meetsTouchTarget:tolerance:)`, `frameDeviation(_:from:)`, `actionNames(of:)`,
// `perform(_:on:)` per step, and `driveAccessibility` over two fake-driver views and a pure fake driver (the element
// log, the entry log and the pure outputs agree; the trace reports a missing element and an action not offered).
// R03-G06-06 T-R03G0606-048, T-R03G0606-049 (agent X): `elementFailures` passes a matching element and names
// each mismatch (label, value, traits, static text that is a button, actions, frame, touch target, a missing element
// unless it is hidden); `checkCameraDrag` over a small orbiting driver passes a drag that moves the camera (with and
// without a log, each style), and names a drag that acts (once, or once per event), a pure driver that stays, a
// wrong element count and a missing log entry.
// R03-G06-06 T-R03G0606-056 (agent W): `checkOrbitDrag` passes a drag that moves the orbit like the pure driver,
// and names, in order and without a prefix, a view orbit that stays, a drag that acts (once) and a pure driver whose
// orbit differs.
// Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import Foundation
import Testing
import UIKit
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreUI

/// Records whether its action ran (a reference, so the handler closure can write it).
@MainActor
private final class KitActionFlag {
    var ran: Bool = false
}

/// The one key command of the orbiting driver.
enum DragProbeCommand: Sendable, Equatable {
    /// Returns the camera to the authored view.
    case resetView
}

/// The output of the orbiting driver: whether it acted, and the yaw after the call.
struct DragProbeOutput: Equatable {
    var acted: Bool
    var yaw: Double
}

/// A pure driver whose moves orbit the camera by `step` radians of yaw each; with `acts` every output acts.
struct DragProbeDriver: SceneInteractionDriving {
    typealias Snapshot = Int
    typealias State = Int

    /// The yaw of one move, radians.
    let step: Double
    /// Whether every output reports an action.
    let acts: Bool
    /// The camera orbit.
    var orbit: BoundedOrbit = BoundedOrbit(limits: FakeSceneDriver.limits)

    var camera: OrbitCamera { orbit.camera }

    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Int, state: Int,
                         tick: Int) -> DragProbeOutput {
        if event.phase == .moved { orbit.orbit(dYaw: step, dPitch: 0) }
        return DragProbeOutput(acted: acts, yaw: orbit.yaw)
    }

    mutating func command(_ command: DragProbeCommand, state: Int, tick: Int) -> DragProbeOutput {
        orbit.reset()
        return DragProbeOutput(acted: false, yaw: orbit.yaw)
    }

    mutating func accessibility(_ action: ControlAction, control id: Int, state: Int, tick: Int) -> DragProbeOutput {
        DragProbeOutput(acted: acts, yaw: orbit.yaw)
    }

    mutating func time(now: Double) -> DragProbeOutput {
        DragProbeOutput(acted: false, yaw: orbit.yaw)
    }

    mutating func cancel() -> DragProbeOutput {
        DragProbeOutput(acted: false, yaw: orbit.yaw)
    }

    static func isQuiet(_ output: DragProbeOutput, before: DragProbeDriver) -> Bool { true }

    static var resetViewCommand: DragProbeCommand { .resetView }

    static var keyBindings: [SceneKeyBinding<DragProbeCommand>] {
        [SceneKeyBinding(input: "0", modifiers: [], command: .resetView)]
    }

    static func keyTitle(_ command: DragProbeCommand) -> String { "Reset view" }
}

/// A view over the orbiting driver with one adjustable control (id 0, a sphere at the origin).
final class DragProbeView: SceneInteractionView<DragProbeDriver> {
    /// A view named "drag-probe".
    init() {
        super.init(accessibilityIdentifier: "drag-probe")
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("DragProbeView is made in code only")
    }

    /// Hands the view `driver` and a scene.
    func update(_ driver: DragProbeDriver) {
        replaceDriver(driver)
        setScene(snapshot: 1, state: 1, tick: 1)
    }

    override func elementModel() -> [SceneElement] {
        guard let control = try? ObjectControl(id: 0, label: "Ball", value: "", kind: .adjustable) else { return [] }
        return projectedElements(controls: [control],
                                 framing: [Pickable(id: 0, shape: .sphere(center: Vec3(0, 0, 0), radius: 0.5))])
    }
}

/// An element with `label`, `value`, `traits`, `actions` and `frame` in a fresh container.
@MainActor
private func kitElement(_ label: String, value: String, traits: UIAccessibilityTraits, actions: [String],
                        frame: CGRect) -> UIAccessibilityElement {
    let element: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: UIView())
    element.accessibilityLabel = label
    element.accessibilityValue = value
    element.accessibilityTraits = traits
    var custom: [UIAccessibilityCustomAction] = []
    for name in actions {
        custom.append(UIAccessibilityCustomAction(name: name) { (_) -> Bool in true })
    }
    element.accessibilityCustomActions = custom
    element.accessibilityFrameInContainerSpace = frame
    return element
}

@MainActor @Suite struct SceneInputTestKitTests {
    @Test func elementsAndContainerNamesReadTheView() {
        let view: UIView = UIView()
        let first: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: view)
        first.accessibilityIdentifier = "scene-object-3"
        let second: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: view)
        second.accessibilityIdentifier = "scene-object-1000"
        let other: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: view)
        other.accessibilityIdentifier = "reset-view"
        view.accessibilityElements = [first, other, second]
        let found: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        #expect(found.count == 2, "two object elements: \(found.keys.sorted())")
        #expect(found[3] === first && found[1000] === second, "by id")
        let reset: UIAccessibilityCustomAction = UIAccessibilityCustomAction(name: "Reset view") { (_) -> Bool in
            true
        }
        view.accessibilityCustomActions = [reset]
        #expect(SceneAccessibilityProbe.containerNames(of: view) == ["Reset view"], "the container action names")
        #expect(SceneAccessibilityProbe.containerNames(of: UIView()).isEmpty, "no actions: no names")
    }

    @Test func runActionRunsTheNamedHandler() {
        let flag: KitActionFlag = KitActionFlag()
        let element: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: UIView())
        let check: UIAccessibilityCustomAction = UIAccessibilityCustomAction(name: "Check") { (_) -> Bool in
            flag.ran = true
            return true
        }
        element.accessibilityCustomActions = [check]
        #expect(!SceneAccessibilityProbe.runAction("Undo", of: element), "an unknown name is not found")
        #expect(!flag.ran, "nothing ran yet")
        #expect(SceneAccessibilityProbe.runAction("Check", of: element), "the named action is found")
        #expect(flag.ran, "its handler ran")
        #expect(!SceneAccessibilityProbe.runAction("Check", of: nil), "a nil element has no action")
    }

    @Test func keyNamesSpellInputAndModifiers() {
        #expect(SceneAccessibilityProbe.keyName("z", .command) == "\"z\"#1048576", "⌘Z")
        #expect(SceneAccessibilityProbe.keyName("\t", []) == "\"\\t\"#0", "Tab")
        let table: [(String, UIKeyModifierFlags)] = [("z", .command), ("z", .command), ("r", [])]
        let names: Set<String> = SceneAccessibilityProbe.keyNames(table)
        #expect(names == ["\"z\"#1048576", "\"r\"#0"], "equal rows collapse: \(names.sorted())")
    }

    @Test func keyForCommandFollowsTheTable() {
        let bindings: [SceneKeyBinding<Int>] = [
            SceneKeyBinding(input: "a", modifiers: [], command: 1),
            SceneKeyBinding(input: "b", modifiers: [], command: 2),
        ]
        let keys: [UIKeyCommand] = SceneKeyCommands.make(table: bindings, action: #selector(UIView.layoutIfNeeded),
                                                          title: { (command: Int) -> String in "Command \(command)" })
        #expect(SceneAccessibilityProbe.key(for: 2, in: keys, bindings: bindings)?.input == "b", "command 2 is b")
        #expect(SceneAccessibilityProbe.key(for: 3, in: keys, bindings: bindings) == nil, "no key for command 3")
    }

    @Test func framePredicatesFollowTheEdges() {
        let model: SceneFrame = SceneFrame(x: 10, y: 20, width: 30, height: 40)
        let same: CGRect = CGRect(x: 10, y: 20, width: 30, height: 40)
        #expect(SceneAccessibilityProbe.frame(same, holds: model, tolerance: 0), "a frame holds itself")
        let inset: CGRect = CGRect(x: 10.5, y: 20.5, width: 29, height: 39)
        #expect(SceneAccessibilityProbe.frame(inset, holds: model, tolerance: 0.5), "half a point in on each edge")
        #expect(!SceneAccessibilityProbe.frame(inset, holds: model, tolerance: 0.25), "past the tolerance")
        let shifted: CGRect = CGRect(x: 11, y: 20, width: 30, height: 40)
        #expect(!SceneAccessibilityProbe.frame(shifted, holds: model, tolerance: 0.5), "the left edge is a point in")
        let grown: CGRect = CGRect(x: 0, y: 0, width: 60, height: 80)
        #expect(SceneAccessibilityProbe.frame(grown, holds: model, tolerance: 0), "a larger frame holds it")
        #expect(SceneAccessibilityProbe.frame(grown, meetsTouchTarget: 44, tolerance: 0.5), "60 × 80 meets 44")
        let small: CGRect = CGRect(x: 0, y: 0, width: 43.5, height: 50)
        #expect(SceneAccessibilityProbe.frame(small, meetsTouchTarget: 44, tolerance: 0.5), "43.5 is within 0.5")
        #expect(!SceneAccessibilityProbe.frame(small, meetsTouchTarget: 44, tolerance: 0.25), "43.5 misses by 0.5")
        #expect(SceneAccessibilityProbe.frameDeviation(same, from: model) == 0, "equal frames: no deviation")
        let off: CGRect = CGRect(x: 9, y: 20.25, width: 33, height: 40)
        #expect(SceneAccessibilityProbe.frameDeviation(off, from: model) == 3, "the width is 3 points off")
    }

    @Test func actionNamesAndPerformFollowTheElement() {
        let flag: KitActionFlag = KitActionFlag()
        let element: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: UIView())
        let first: UIAccessibilityCustomAction = UIAccessibilityCustomAction(name: "Lift") { (_) -> Bool in true }
        let second: UIAccessibilityCustomAction = UIAccessibilityCustomAction(name: "Check") { (_) -> Bool in
            flag.ran = true
            return true
        }
        element.accessibilityCustomActions = [first, second]
        #expect(SceneAccessibilityProbe.actionNames(of: element) == ["Lift", "Check"], "the names, in order")
        #expect(SceneAccessibilityProbe.actionNames(of: nil).isEmpty, "a nil element has no names")
        #expect(SceneAccessibilityProbe.perform(.named("Check"), on: element) == true, "Check is offered")
        #expect(flag.ran, "its handler ran")
        #expect(SceneAccessibilityProbe.perform(.named("Undo"), on: element) == false, "Undo is not offered")
        #expect(SceneAccessibilityProbe.perform(.named("Check"), on: nil) == false, "a nil element offers nothing")
        let plain: [ControlAction] = [.increment, .decrement, .activate, .resetView]
        for step in plain {
            #expect(SceneAccessibilityProbe.perform(step, on: element) == nil, "\(step): no offer to report")
        }
    }

    @Test func driveAccessibilityKeepsElementEntryAndPureInStep() {
        let viewport: Vec2 = Vec2(320, 480)
        let byElement: FakeSceneInputView = FakeSceneInputView()
        let elementLog: SceneOutputLog<FakeSceneOutput> = byElement.mountForTesting(viewport: viewport)
        byElement.update(level: 1, snapshot: 10, state: 3)
        let byEntry: FakeSceneInputView = FakeSceneInputView()
        let entryLog: SceneOutputLog<FakeSceneOutput> = byEntry.mountForTesting(viewport: viewport)
        byEntry.update(level: 1, snapshot: 10, state: 3)
        var pure: FakeSceneDriver = FakeSceneDriver(level: 1)
        let steps: [ControlAction] = [.increment, .activate, .decrement]
        let driven: (outputs: [FakeSceneOutput], trace: [AccessibilityStepTrace]) =
            SceneAccessibilityProbe.driveAccessibility(steps, control: 0, byElement: byElement, byEntry: byEntry,
                                                       pure: &pure, state: 3, tick: 3)
        #expect(driven.outputs.count == steps.count, "one pure output per step")
        #expect(driven.trace.count == steps.count, "one trace per step")
        for (index, record) in driven.trace.enumerated() {
            #expect(record.step == steps[index], "step \(index) in order")
            #expect(record.elementFound, "step \(index): the ball has an element")
            #expect(record.offered == nil, "step \(index): not a named step")
        }
        #expect(elementLog.outputs == driven.outputs, "the element path delivers the pure outputs")
        #expect(entryLog.outputs == driven.outputs, "the entry path delivers the pure outputs")
        #expect(pure.selection == 0, "the increment selected the ball")

        var other: FakeSceneDriver = FakeSceneDriver(level: 1)
        let missing: (outputs: [FakeSceneOutput], trace: [AccessibilityStepTrace]) =
            SceneAccessibilityProbe.driveAccessibility([.named("Undo")], control: 9, byElement: byElement,
                                                       byEntry: byEntry, pure: &other, state: 3, tick: 3)
        let wanted: AccessibilityStepTrace = AccessibilityStepTrace(step: .named("Undo"), elementFound: false,
                                                                    offered: false)
        #expect(missing.trace == [wanted], "no element 9, so Undo is not offered: \(missing.trace)")
        #expect(missing.outputs.count == 1, "the pure path still answers")
    }

    @Test func elementFailuresNameEachMismatch() throws {
        let wheel: ObjectControl = try ObjectControl(id: 0, label: "Wheel 1", value: "3", kind: .adjustable,
                                                     actions: ["Check"])
        let pin: ObjectControl = try ObjectControl(id: 1000, label: "Pin 1", value: "held", kind: .staticElement)
        let traits: (ObjectControl) -> UIAccessibilityTraits = { (control: ObjectControl) -> UIAccessibilityTraits in
            control.kind == .staticElement ? .staticText : .adjustable
        }
        let frame: CGRect = CGRect(x: 10, y: 20, width: 50, height: 50)
        let model: [SceneElement] = [
            SceneElement(id: 0, label: "Wheel 1", value: "3", kind: .adjustable, actions: ["Check"], hint: nil,
                         frame: SceneFrame(x: 10, y: 20, width: 50, height: 50), isHidden: false),
            SceneElement(id: 1000, label: "Pin 1", value: "held", kind: .staticElement, actions: [], hint: nil,
                         frame: SceneFrame(x: 10, y: 20, width: 50, height: 50), isHidden: false),
        ]
        let good: [Int: UIAccessibilityElement] = [
            0: kitElement("Wheel 1", value: "3", traits: .adjustable, actions: ["Check"], frame: frame),
            1000: kitElement("Pin 1", value: "held", traits: .staticText, actions: [], frame: frame),
        ]
        let passed: [String] = SceneAccessibilityProbe.elementFailures(
            "gl-001", controls: [wheel, pin], elements: good, model: model, traits: traits, touchTarget: 44,
            tolerance: 0.5)
        #expect(passed.isEmpty, "matching elements pass: \(passed)")

        let small: CGRect = CGRect(x: 12, y: 20, width: 30, height: 30)
        let bad: [Int: UIAccessibilityElement] = [
            0: kitElement("Wheel one", value: "4", traits: .button, actions: [], frame: small),
            1000: kitElement("Pin 1", value: "held", traits: [.staticText, .button], actions: [], frame: frame),
        ]
        let failed: [String] = SceneAccessibilityProbe.elementFailures(
            "gl-001", controls: [wheel, pin], elements: bad, model: model, traits: traits, touchTarget: 44,
            tolerance: 0.5)
        let modelFrame: SceneFrame = model[0].frame
        let none: [String] = []
        let wanted: [String] = [
            "gl-001: element 0 label Wheel one vs Wheel 1",
            "gl-001: Wheel one: value",
            "gl-001: Wheel one: traits",
            "gl-001: Wheel one: actions \(none) vs [\"Check\"]",
            "gl-001: Wheel one: element \(small) holds the model frame \(modelFrame)",
            "gl-001: Wheel one: frame \(small) is at least the touch target",
            "gl-001: Pin 1: static, not a button",
        ]
        #expect(failed == wanted, "each mismatch in check order: \(failed)")

        let missing: [String] = SceneAccessibilityProbe.elementFailures(
            "gl-001", controls: [wheel, pin], elements: [:], model: model, traits: traits, touchTarget: 44,
            tolerance: 0.5)
        #expect(missing == ["gl-001: control 0 (Wheel 1) has no element",
                            "gl-001: control 1000 (Pin 1) has no element"], "every missing element: \(missing)")
        let hidden: [String] = SceneAccessibilityProbe.elementFailures(
            "gl-001", controls: [wheel, pin], elements: [:], model: model, visible: [0], traits: traits,
            touchTarget: 44, tolerance: 0.5)
        #expect(hidden == ["gl-001: control 0 (Wheel 1) has no element"], "a hidden control may lack one")
    }

    /// A view over `driver` at 390 × 844 points, with its log.
    private func dragView(_ driver: DragProbeDriver) -> (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) {
        let view: DragProbeView = DragProbeView()
        let log: SceneOutputLog<DragProbeOutput> = view.mountForTesting(viewport: Vec2(390, 844))
        view.update(driver)
        return (view, log)
    }

    /// `checkCameraDrag` of a four-move drag on `view` against `pure`.
    private func drag(_ view: DragProbeView, log: SceneOutputLog<DragProbeOutput>?, pure: DragProbeDriver,
                      style: CameraDragStyle = CameraDragStyle()) -> CameraDragResult {
        let events: [PointerEvent] = ScenePointerScript.drag(from: Vec2(30, 30), step: Vec2(20, 0), moves: 4)
        return SceneAccessibilityProbe.checkCameraDrag(
            "t-001", events: events, view: view, log: log, pure: pure, viewport: Vec2(390, 844), snapshot: 1,
            state: 1, tick: 1, authored: pure.camera, style: style,
            hasAction: { (output: DragProbeOutput) -> Bool in output.acted })
    }

    @Test func cameraDragPassesAMovingDrag() {
        let moving: DragProbeDriver = DragProbeDriver(step: 0.05, acts: false)
        let styles: [CameraDragStyle] = [
            CameraDragStyle(),
            CameraDragStyle(checksEachEvent: true, elementCount: 1),
            CameraDragStyle(usesResetFlag: true),
        ]
        for (index, style) in styles.enumerated() {
            let mounted: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(moving)
            #expect(!mounted.view.showsResetView, "style \(index): no Reset view before the drag")
            let result: CameraDragResult = drag(mounted.view, log: mounted.log, pure: moving, style: style)
            #expect(result.reset, "style \(index): Reset view after the drag")
            #expect(result.failures.isEmpty, "style \(index): a moving drag passes: \(result.failures)")
            #expect(mounted.view.driver?.camera == moving.camera, "style \(index): the reset ran on the view")
            #expect(!mounted.view.showsResetView, "style \(index): Reset view gone")
        }
        let unlogged: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(moving)
        #expect(drag(unlogged.view, log: nil, pure: moving).failures.isEmpty, "without a log: no outputs check")
    }

    @Test func cameraDragNamesEachFault() {
        let acting: DragProbeDriver = DragProbeDriver(step: 0.05, acts: true)
        let once: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(acting)
        let whole: CameraDragResult = drag(once.view, log: once.log, pure: acting)
        #expect(whole.failures == ["t-001: a camera drag gives no action"], "one failure for the drag")
        let each: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(acting)
        let perEvent: CameraDragResult = drag(each.view, log: each.log, pure: acting,
                                              style: CameraDragStyle(checksEachEvent: true))
        var six: [String] = []
        for _ in 0..<6 { six.append("t-001: a camera drag gives no action") }
        #expect(perEvent.failures == six, "one failure per acting event: \(perEvent.failures.count)")

        let moving: DragProbeDriver = DragProbeDriver(step: 0.05, acts: false)
        let still: DragProbeDriver = DragProbeDriver(step: 0, acts: false)
        let mounted: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(moving)
        let stayed: CameraDragResult = drag(mounted.view, log: mounted.log, pure: still)
        #expect(stayed.reset, "the view still moved")
        #expect(stayed.failures == ["t-001: camera drag outputs", "t-001: camera drag: camera",
                                    "t-001: the camera drag moved the camera"],
                "a pure driver that stays: \(stayed.failures)")

        let counted: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(moving)
        let wrongCount: CameraDragResult = drag(counted.view, log: counted.log, pure: moving,
                                                style: CameraDragStyle(elementCount: 2))
        #expect(wrongCount.failures == ["t-001: the elements stay after a camera drag"], "two elements wanted")

        let early: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(moving)
        let extra: SceneOutputLog<DragProbeOutput> = SceneOutputLog<DragProbeOutput>()
        let unlogged: CameraDragResult = drag(early.view, log: extra, pure: moving)
        #expect(unlogged.failures == ["t-001: camera drag outputs"], "a log that missed the drag")
    }

    /// `checkOrbitDrag` of a four-move drag on `view` against `pure`.
    private func orbitDrag(_ view: DragProbeView, pure: DragProbeDriver) -> [String] {
        let events: [PointerEvent] = ScenePointerScript.drag(from: Vec2(30, 30), step: Vec2(20, 0), moves: 4)
        return SceneAccessibilityProbe.checkOrbitDrag(
            events: events, view: view, pure: pure, viewport: Vec2(390, 844), snapshot: 1, state: 1, tick: 1,
            hasAction: { (output: DragProbeOutput) -> Bool in output.acted })
    }

    @Test func orbitDragPassesAMovingDrag() {
        let moving: DragProbeDriver = DragProbeDriver(step: 0.05, acts: false)
        let mounted: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(moving)
        let failures: [String] = orbitDrag(mounted.view, pure: moving)
        #expect(failures.isEmpty, "a moving drag passes: \(failures)")
        #expect(mounted.view.driver?.orbit.isMoved == true, "the view's orbit moved")
        #expect(mounted.view.driver?.orbit != moving.orbit, "the start driver is copied, not moved")
    }

    @Test func orbitDragNamesEachFault() {
        let still: DragProbeDriver = DragProbeDriver(step: 0, acts: false)
        let stayed: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(still)
        #expect(orbitDrag(stayed.view, pure: still) == ["the camera drag moved the orbit"], "a view orbit that stays")

        let acting: DragProbeDriver = DragProbeDriver(step: 0.05, acts: true)
        let acted: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(acting)
        #expect(orbitDrag(acted.view, pure: acting) == ["a camera drag gives no action"], "one failure for the drag")

        let moving: DragProbeDriver = DragProbeDriver(step: 0.05, acts: false)
        let mounted: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(moving)
        let differs: [String] = orbitDrag(mounted.view, pure: still)
        #expect(differs == ["camera drag: orbit"], "a pure driver whose orbit differs: \(differs)")

        let all: (view: DragProbeView, log: SceneOutputLog<DragProbeOutput>) = dragView(still)
        let every: [String] = orbitDrag(all.view, pure: DragProbeDriver(step: 0.05, acts: true))
        #expect(every == ["the camera drag moved the orbit", "a camera drag gives no action", "camera drag: orbit"],
                "every fault, in check order: \(every)")
    }

    @Test func placeForTestingSetsTheFrame() {
        let view: UIView = UIView()
        view.placeForTesting(viewport: Vec2(390, 844))
        #expect(view.frame == CGRect(x: 0, y: 0, width: 390, height: 844), "the frame is the viewport")
    }
}
#endif
