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

    @Test func placeForTestingSetsTheFrame() {
        let view: UIView = UIView()
        view.placeForTesting(viewport: Vec2(390, 844))
        #expect(view.frame == CGRect(x: 0, y: 0, width: 390, height: 844), "the frame is the viewport")
    }
}
#endif
