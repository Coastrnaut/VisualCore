// SceneAccessibilitySummaryTests.swift — feature R03-G06-06 T-R03G0606-050 (agent Y). iOS simulator tests of
// VisualCoreUI/SceneAccessibilitySummary.swift, every text compared with the literal Harmonic Helix's and Ripple
// Clockwork's session tests built (written out by hand, byte for byte):
//   - `text(status:elements:)`: "status: <text>" then " | <label>: <value>" per element; hidden label and nil
//     label, value and text read as empty;
//   - `names(of:)`: every element label in order (nil as ""), non-elements skipped, then the container actions;
//   - `objectElements(of:ids:)`: the object elements in the order of the ids, trailing and missing ones left out.
// Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import Foundation
import Testing
import UIKit
@testable import VisualCoreUI

/// An element of `view` with `label`, `value` and, when `id` is given, the object identifier "scene-object-<id>".
@MainActor
private func summaryElement(_ view: UIView, label: String?, value: String?, id: Int?) -> UIAccessibilityElement {
    let element: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: view)
    element.accessibilityLabel = label
    element.accessibilityValue = value
    if let id { element.accessibilityIdentifier = "scene-object-\(id)" }
    return element
}

@MainActor @Suite struct SceneAccessibilitySummaryTests {
    @Test func textReadsTheStatusThenEveryElement() {
        let view: UIView = UIView()
        let label: UILabel = UILabel()
        label.text = "Turn the dial"
        let first: UIAccessibilityElement = summaryElement(view, label: "Dial 1", value: "step 2 of 6", id: 0)
        let second: UIAccessibilityElement = summaryElement(view, label: nil, value: nil, id: 1)
        let text: String = SceneAccessibilitySummary.text(status: label, elements: [first, second])
        #expect(text == "status: Turn the dial | Dial 1: step 2 of 6 | : ")
        label.isHidden = true
        #expect(SceneAccessibilitySummary.text(status: label, elements: [first]) == "status:  | Dial 1: step 2 of 6")
        label.isHidden = false
        label.text = nil
        #expect(SceneAccessibilitySummary.text(status: label, elements: []) == "status: ")
    }

    @Test func namesListEveryElementThenTheContainerActions() {
        let view: UIView = UIView()
        let object: UIAccessibilityElement = summaryElement(view, label: "Gear 1", value: "0°", id: 0)
        let ring: UIAccessibilityElement = summaryElement(view, label: "Ring", value: nil, id: nil)
        let unnamed: UIAccessibilityElement = summaryElement(view, label: nil, value: nil, id: nil)
        view.accessibilityElements = [object, "not an element", ring, unnamed]
        #expect(SceneAccessibilitySummary.names(of: view) == ["Gear 1", "Ring", ""])
        let reset: UIAccessibilityCustomAction = UIAccessibilityCustomAction(name: "Reset view") { _ in true }
        view.accessibilityCustomActions = [reset]
        #expect(SceneAccessibilitySummary.names(of: view) == ["Gear 1", "Ring", "", "Reset view"])
        #expect(SceneAccessibilitySummary.names(of: UIView()).isEmpty)
    }

    @Test func objectElementsFollowTheIdOrder() {
        let view: UIView = UIView()
        let two: UIAccessibilityElement = summaryElement(view, label: "Two", value: nil, id: 2)
        let zero: UIAccessibilityElement = summaryElement(view, label: "Zero", value: nil, id: 0)
        let trailing: UIAccessibilityElement = summaryElement(view, label: "Part", value: nil, id: nil)
        view.accessibilityElements = [two, zero, trailing]
        let ordered: [UIAccessibilityElement] = SceneAccessibilitySummary.objectElements(of: view, ids: [2, 0])
        #expect(ordered.count == 2)
        #expect(ordered.first === two && ordered.last === zero, "the order of the ids")
        let reversed: [UIAccessibilityElement] = SceneAccessibilitySummary.objectElements(of: view, ids: [0, 2])
        #expect(reversed.first === zero && reversed.last === two, "the order of the ids")
        let missing: [UIAccessibilityElement] = SceneAccessibilitySummary.objectElements(of: view, ids: [5, 0])
        #expect(missing.count == 1 && missing.first === zero, "an id without an element is skipped")
    }
}
#endif
