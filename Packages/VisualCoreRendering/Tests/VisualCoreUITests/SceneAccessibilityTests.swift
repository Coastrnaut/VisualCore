// SceneAccessibilityTests — feature R03-F08 T-R03F08-007 (FR-R03F08-007; SC-R03F08-004): from a fixed model of 6
// scene elements, 1 of them behind the camera, the adapter returns 5 UIKit elements in model order whose labels,
// values and hints equal the model; traits follow the control kind; increment, decrement, activate and the named
// actions call the handler with (id, action); `accessibilityFrameInContainerSpace` equals the model frame; the
// container offers "Reset view" only when `showsResetView` is true. With all 6 objects in front of the camera the
// adapter returns 6 of 6. The model comes from the public `SceneControls.elements` API with a fixed camera.
import UIKit
import VisualCoreMath
import VisualCoreScenes
import XCTest
@testable import VisualCoreUI

@MainActor
final class SceneAccessibilityTests: XCTestCase {
    /// One recorded handler call.
    private struct Call: Equatable {
        let id: Int
        let action: ControlAction
    }

    /// Records the handler calls in order (a class, so the main-actor handler closures can share it).
    @MainActor
    private final class Recorder {
        var calls: [Call] = []
        func record(_ id: Int, _ action: ControlAction) { calls.append(Call(id: id, action: action)) }
    }

    /// The viewport in points (aspect 1).
    private let viewport = Vec2(400, 400)

    /// The 6 controls: two buttons, an adjustable, a toggle that is on, a toggle that is off, and object 5.
    private func controls() throws -> SceneControls {
        let list: [ObjectControl] = [
            try ObjectControl(id: 0, label: "Red crystal", value: "Charged", kind: .button,
                              actions: ["Inspect", "Rotate"], hint: "Activates the crystal"),
            try ObjectControl(id: 1, label: "Phase dial", value: "3 of 12", kind: .adjustable,
                              actions: [], hint: "Swipe up or down to turn"),
            try ObjectControl(id: 2, label: "Left mirror", value: "On", kind: .toggle(isOn: true),
                              actions: ["Flip"], hint: nil),
            try ObjectControl(id: 3, label: "Right mirror", value: "Off", kind: .toggle(isOn: false),
                              actions: [], hint: nil),
            try ObjectControl(id: 4, label: "Lens", value: "", kind: .button, actions: [], hint: nil),
            try ObjectControl(id: 5, label: "Far prism", value: "Idle", kind: .button, actions: ["Inspect"],
                              hint: nil),
        ]
        return try SceneControls(list)
    }

    /// 6 unit spheres on the x axis; object 5 sits at z = 20 behind the camera when `sixthBehind` is true.
    private func pickables(sixthBehind: Bool) -> [Pickable] {
        var list: [Pickable] = []
        let xs: [Double] = [-4, -2, 0, 2, 4]
        for index in 0..<xs.count {
            list.append(Pickable(id: index, shape: .sphere(center: Vec3(xs[index], 0, 0), radius: 0.5)))
        }
        let sixth: Vec3 = sixthBehind ? Vec3(0, 0, 20) : Vec3(0, 2, 0)
        list.append(Pickable(id: 5, shape: .sphere(center: sixth, radius: 0.5)))
        return list
    }

    /// The element model seen from a fixed camera: eye on +z at distance 10 looking at the origin, 60° field of view.
    private func model(sixthBehind: Bool) throws -> [SceneElement] {
        let camera = OrbitCamera(target: Vec3(0, 0, 0), distance: 10, yaw: 0, pitch: 0, fovY: .pi / 3)
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        return try controls().elements(pickables: pickables(sixthBehind: sixthBehind),
                                       viewProjection: viewProjection, viewport: viewport)
    }

    private func container() -> UIView {
        UIView(frame: CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y))
    }

    func testAdapterLeavesOutTheHiddenElementAndKeepsOrder() throws {
        let model: [SceneElement] = try model(sixthBehind: true)
        XCTAssertEqual(model.count, 6, "one model element per control")
        XCTAssertTrue(model[5].isHidden, "the object behind the camera is hidden")
        let view = container()
        let elements: [UIAccessibilityElement] = SceneAccessibility.elements(
            for: model, in: view, showsResetView: false, handler: { _, _ in })
        XCTAssertEqual(elements.count, 5)
        for index in 0..<elements.count {
            let element = try XCTUnwrap(elements[index] as? SceneObjectElement)
            XCTAssertEqual(element.objectID, model[index].id, "model order at \(index)")
            XCTAssertTrue(element.accessibilityContainer as? UIView === view, "container at \(index)")
            XCTAssertTrue(element.isAccessibilityElement)
        }
    }

    func testAllSixVisibleObjectsGiveSixElements() throws {
        let model: [SceneElement] = try model(sixthBehind: false)
        var visible: Int = 0
        for element in model where !element.isHidden { visible += 1 }
        XCTAssertEqual(visible, 6)
        let elements: [UIAccessibilityElement] = SceneAccessibility.elements(
            for: model, in: container(), showsResetView: true, handler: { _, _ in })
        XCTAssertEqual(elements.count, 6)
        for index in 0..<elements.count {
            XCTAssertEqual(elements[index].accessibilityLabel, model[index].label, "label at \(index)")
            XCTAssertEqual(elements[index].accessibilityValue, model[index].value, "value at \(index)")
        }
    }

    func testLabelsValuesHintsAndActionNamesEqualTheModel() throws {
        let model: [SceneElement] = try model(sixthBehind: true)
        let elements: [UIAccessibilityElement] = SceneAccessibility.elements(
            for: model, in: container(), showsResetView: false, handler: { _, _ in })
        XCTAssertEqual(elements.count, 5)
        for index in 0..<elements.count {
            let element: UIAccessibilityElement = elements[index]
            let source: SceneElement = model[index]
            XCTAssertEqual(element.accessibilityLabel, source.label, "label at \(index)")
            XCTAssertEqual(element.accessibilityValue, source.value, "value at \(index)")
            XCTAssertEqual(element.accessibilityHint, source.hint, "hint at \(index)")
            var names: [String] = []
            for action in element.accessibilityCustomActions ?? [] { names.append(action.name) }
            XCTAssertEqual(names, source.actions, "action names at \(index)")
        }
    }

    func testTraitsFollowTheControlKind() throws {
        let model: [SceneElement] = try model(sixthBehind: true)
        let elements: [UIAccessibilityElement] = SceneAccessibility.elements(
            for: model, in: container(), showsResetView: false, handler: { _, _ in })
        XCTAssertEqual(elements.count, 5)
        XCTAssertEqual(elements[0].accessibilityTraits, .button, "button")
        XCTAssertEqual(elements[1].accessibilityTraits, .adjustable, "adjustable")
        XCTAssertEqual(elements[2].accessibilityTraits, [.button, .selected], "toggle that is on")
        XCTAssertEqual(elements[3].accessibilityTraits, .button, "toggle that is off")
        XCTAssertEqual(elements[4].accessibilityTraits, .button, "button")
        for index in 0..<elements.count {
            let expected: UIAccessibilityTraits = SceneObjectElement.traits(for: model[index].kind)
            XCTAssertEqual(elements[index].accessibilityTraits, expected, "traits at \(index)")
        }
    }

    /// R03-G03-06: a static element reads as static text, never as a button or an adjustable.
    func testStaticElementTraitsAreStaticText() {
        let traits: UIAccessibilityTraits = SceneObjectElement.traits(for: .staticElement)
        XCTAssertEqual(traits, .staticText, "static element")
        XCTAssertFalse(traits.contains(.button), "no button trait")
        XCTAssertFalse(traits.contains(.adjustable), "no adjustable trait")
    }

    func testIncrementDecrementActivateAndNamedActionsCallTheHandler() throws {
        let model: [SceneElement] = try model(sixthBehind: true)
        let recorder = Recorder()
        let elements: [UIAccessibilityElement] = SceneAccessibility.elements(
            for: model, in: container(), showsResetView: false, handler: { id, action in
                recorder.record(id, action)
            })
        XCTAssertEqual(elements.count, 5)
        elements[1].accessibilityIncrement()
        elements[1].accessibilityDecrement()
        // A button ignores increment and decrement.
        elements[0].accessibilityIncrement()
        elements[0].accessibilityDecrement()
        XCTAssertTrue(elements[0].accessibilityActivate())
        XCTAssertTrue(elements[3].accessibilityActivate())
        let inspect = try XCTUnwrap(elements[0].accessibilityCustomActions?.first)
        let handlerInspect = try XCTUnwrap(inspect.actionHandler)
        XCTAssertTrue(handlerInspect(inspect))
        let flip = try XCTUnwrap(elements[2].accessibilityCustomActions?.first)
        let handlerFlip = try XCTUnwrap(flip.actionHandler)
        XCTAssertTrue(handlerFlip(flip))
        let expected: [Call] = [
            Call(id: 1, action: .increment),
            Call(id: 1, action: .decrement),
            Call(id: 0, action: .activate),
            Call(id: 3, action: .activate),
            Call(id: 0, action: .named("Inspect")),
            Call(id: 2, action: .named("Flip")),
        ]
        XCTAssertEqual(recorder.calls, expected)
    }

    func testFrameInContainerSpaceEqualsTheModelFrame() throws {
        let model: [SceneElement] = try model(sixthBehind: true)
        let elements: [UIAccessibilityElement] = SceneAccessibility.elements(
            for: model, in: container(), showsResetView: false, handler: { _, _ in })
        XCTAssertEqual(elements.count, 5)
        for index in 0..<elements.count {
            let frame: SceneFrame = model[index].frame
            let expected = CGRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height)
            XCTAssertEqual(elements[index].accessibilityFrameInContainerSpace, expected, "frame at \(index)")
            XCTAssertGreaterThan(frame.width, 0, "a visible object has a non-empty frame at \(index)")
        }
    }

    func testResetViewIsAContainerActionOnlyWhenShown() throws {
        let recorder = Recorder()
        let hidden: [UIAccessibilityCustomAction] = SceneAccessibility.containerActions(
            showsResetView: false, handler: { id, action in recorder.record(id, action) })
        XCTAssertTrue(hidden.isEmpty)
        let shown: [UIAccessibilityCustomAction] = SceneAccessibility.containerActions(
            showsResetView: true, handler: { id, action in recorder.record(id, action) })
        XCTAssertEqual(shown.count, 1)
        let reset = try XCTUnwrap(shown.first)
        XCTAssertEqual(reset.name, "Reset view")
        let handler = try XCTUnwrap(reset.actionHandler)
        XCTAssertTrue(handler(reset))
        XCTAssertEqual(recorder.calls, [Call(id: -1, action: .resetView)])
        // The object elements never carry the container action.
        let elements: [UIAccessibilityElement] = SceneAccessibility.elements(
            for: try model(sixthBehind: true), in: container(), showsResetView: true, handler: { _, _ in })
        for index in 0..<elements.count {
            var names: [String] = []
            for action in elements[index].accessibilityCustomActions ?? [] { names.append(action.name) }
            XCTAssertFalse(names.contains("Reset view"), "no reset action on element \(index)")
        }
    }
}
