// SceneAccessibility.swift — feature R03-F08 T-R03F08-007 (FR-R03F08-007; SC-R03F08-004; clarification 2; contract
// specs/r03-f08-touch-control-camera-and-accessibil/contracts/controls-api.md, section
// VisualCoreUI/SceneAccessibility.swift). The platform adapter of the scene element model: it turns the pure
// `SceneElement` values of `SceneControls.elements(pickables:viewProjection:viewport:)` into UIKit accessibility
// elements, one per visible object in model order, and wires increment, decrement, activate and the named actions to
// the game's action handler. "Reset view" is a container action with id −1. The adapter holds no game state; every
// call builds fresh elements from the model it is given, so the elements never disagree with the frame drawn.
import UIKit
import VisualCoreScenes

/// Builds UIKit accessibility elements and container actions from a scene's element model.
///
/// Cost: O(n + a) for n model elements and a named actions; one `UIAccessibilityElement` per visible element.
/// Deterministic: the same model gives elements with the same labels, values, hints, traits, frames and action names,
/// in the same order.
@MainActor
public enum SceneAccessibility {
    /// The name of the container action that returns the camera to the authored view.
    public static let resetViewName = "Reset view"
    /// The id the handler receives with ``ControlAction/resetView``; no object uses it (object ids are ≥ 0).
    public static let resetViewID = -1

    /// One accessibility element per visible element of `model`, in model order.
    ///
    /// - Hidden elements (`isHidden`) are left out.
    /// - Traits: `button` → `.button`; `adjustable` → `.adjustable`, and increment and decrement call `handler`
    ///   with ``ControlAction/increment`` and ``ControlAction/decrement``; `toggle` → `.button`, plus `.selected`
    ///   when on.
    /// - Activation calls `handler` with ``ControlAction/activate`` for every kind.
    /// - Each named action becomes a `UIAccessibilityCustomAction` of that name calling `handler` with
    ///   ``ControlAction/named(_:)``.
    /// - `accessibilityFrameInContainerSpace` is the element's frame (points, in the container's coordinates).
    ///
    /// `container` becomes each element's `accessibilityContainer` (normally the scene's view). `showsResetView`
    /// does not change the elements: "Reset view" is offered on the container through
    /// ``containerActions(showsResetView:handler:)``.
    /// Cost: O(n + a). Must run on the main actor.
    public static func elements(for model: [SceneElement], in container: Any, showsResetView: Bool,
                                handler: @escaping @MainActor (Int, ControlAction) -> Void)
                                -> [UIAccessibilityElement] {
        var result: [UIAccessibilityElement] = []
        result.reserveCapacity(model.count)
        for element in model where !element.isHidden {
            result.append(SceneObjectElement(element: element, container: container, handler: handler))
        }
        return result
    }

    /// The scene container's custom actions: "Reset view" (``resetViewName``), calling `handler` with id −1 and
    /// ``ControlAction/resetView``, when `showsResetView` is true; otherwise none.
    ///
    /// Cost: O(1). Must run on the main actor.
    public static func containerActions(showsResetView: Bool,
                                        handler: @escaping @MainActor (Int, ControlAction) -> Void)
                                        -> [UIAccessibilityCustomAction] {
        guard showsResetView else { return [] }
        let action = UIAccessibilityCustomAction(name: resetViewName) { _ in
            MainActor.assumeIsolated { handler(resetViewID, .resetView) }
            return true
        }
        return [action]
    }
}

/// The accessibility element of one scene object: label, value, hint, traits and frame from the model, and its
/// actions routed to the game's handler with the object's id.
@MainActor
final class SceneObjectElement: UIAccessibilityElement {
    /// The object's id, passed to the handler with every action.
    let objectID: Int
    /// The object's control kind; only `adjustable` responds to increment and decrement.
    let kind: ControlKind
    /// The game's action handler.
    private let handler: @MainActor (Int, ControlAction) -> Void

    /// An element for `element` inside `container`, calling `handler` for its actions. Cost: O(a) for a named actions.
    init(element: SceneElement, container: Any, handler: @escaping @MainActor (Int, ControlAction) -> Void) {
        self.objectID = element.id
        self.kind = element.kind
        self.handler = handler
        super.init(accessibilityContainer: container)
        isAccessibilityElement = true
        accessibilityIdentifier = "scene-object-\(element.id)"
        accessibilityLabel = element.label
        accessibilityValue = element.value
        accessibilityHint = element.hint
        accessibilityTraits = Self.traits(for: element.kind)
        accessibilityFrameInContainerSpace = CGRect(x: element.frame.x, y: element.frame.y,
                                                    width: element.frame.width, height: element.frame.height)
        let id = element.id
        var custom: [UIAccessibilityCustomAction] = []
        custom.reserveCapacity(element.actions.count)
        for name in element.actions {
            custom.append(UIAccessibilityCustomAction(name: name) { _ in
                MainActor.assumeIsolated { handler(id, .named(name)) }
                return true
            })
        }
        accessibilityCustomActions = custom
    }

    /// The traits of `kind`: `.button`; `.adjustable`; `.button` plus `.selected` for a toggle that is on; or
    /// `.staticText` for a static element.
    static func traits(for kind: ControlKind) -> UIAccessibilityTraits {
        switch kind {
        case .button: return .button
        case .adjustable: return .adjustable
        case .toggle(let isOn): return isOn ? [.button, .selected] : .button
        case .staticElement: return .staticText
        }
    }

    /// Calls the handler with ``ControlAction/increment`` for an adjustable object; other kinds ignore it.
    override func accessibilityIncrement() {
        guard kind == .adjustable else { return }
        handler(objectID, .increment)
    }

    /// Calls the handler with ``ControlAction/decrement`` for an adjustable object; other kinds ignore it.
    override func accessibilityDecrement() {
        guard kind == .adjustable else { return }
        handler(objectID, .decrement)
    }

    /// Calls the handler with ``ControlAction/activate`` and reports the activation as handled.
    override func accessibilityActivate() -> Bool {
        handler(objectID, .activate)
        return true
    }
}
