// SceneInputTestKitTests.swift — feature R03-G06-06 T-R03G0606-039 (agent S). iOS simulator tests of the UIKit
// input-test kit (VisualCoreUI/SceneInputTestKit.swift):
//   - `elements(of:)` keeps only "scene-object-<id>" elements, by id; `containerNames(of:)` lists the view's actions;
//   - `runAction` runs a named action's handler and reports whether it was found (false for a nil element);
//   - `keyName` is "<input debug text>#<modifier raw value>"; `keyNames` collapses equal rows;
//   - `key(for:in:bindings:)` finds the key command a table routes to a command;
//   - `placeForTesting` sets the frame to the viewport at the origin.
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

    @Test func placeForTestingSetsTheFrame() {
        let view: UIView = UIView()
        view.placeForTesting(viewport: Vec2(390, 844))
        #expect(view.frame == CGRect(x: 0, y: 0, width: 390, height: 844), "the frame is the viewport")
    }
}
#endif
