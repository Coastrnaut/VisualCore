// SceneInputTestKit.swift — feature R03-G06-06 T-R03G0606-039 (agent S) (CLAUDE.md rule 13). The UIKit input-test
// support the six round-three input tests each kept privately, lifted with unchanged behaviour:
//   - `SceneAccessibilityProbe`: a view's object elements by id (identifier "scene-object-<id>"), its container
//     action names, running a named custom action of an element, the "<input debug text>#<modifier raw value>" name
//     of a key and of a key table, and the key command of a command through `SceneKeyCommands.command(of:in:)`;
//   - `UIView.placeForTesting(viewport:)`: the frame (0, 0, w, h) then `layoutIfNeeded()`, as every `makeView` did;
//   - `SceneInteractionView.mountForTesting(viewport:)`: that placement, then every delivered output into a fresh
//     `SceneOutputLog` (the order of the games' `makeView`: frame, layout, handler, then the game's own update);
//   - `SceneInteractionDriving.deliveredTime(now:)`: the pure `time(now:)` output as the view delivers it, nil when
//     `isQuiet(_:before:)` calls it quiet (the games' `pureTime`).
// R03-G06-06 T-R03G0606-046 (agent A): the accessibility element checks the input tests each kept, lifted with
// unchanged arithmetic:
//   - `SceneAccessibilityProbe.frame(_:holds:tolerance:)`, `frame(_:meetsTouchTarget:tolerance:)` and
//     `frameDeviation(_:from:)`: an element frame against its model frame and the touch target;
//   - `actionNames(of:)`: an element's custom action names, in order;
//   - `perform(_:on:)` and `driveAccessibility(_:control:byElement:byEntry:pure:state:tick:)`: the element–entry–pure
//     parity loop (one step on the UIKit element, the same step through `performAccessibility(id:action:)` of a
//     second view, the pure `accessibility` output), with an `AccessibilityStepTrace` per step for the caller's
//     expectations.
// Test support (rule R5): compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`, never in a Release app.
#if os(iOS)
#if DEBUG || VISUALCORE_AUTOMATION
import UIKit
import VisualCoreMath
import VisualCoreScenes

/// Reads and drives a scene view's accessibility and key commands the way the input tests do (see the file header).
///
/// Cost: O(n) for n elements, actions or keys. Deterministic.
@MainActor
public enum SceneAccessibilityProbe {
    /// The identifier prefix of an object element: "scene-object-".
    public static let objectPrefix: String = "scene-object-"

    /// The UIKit object elements of `view` (identifier "scene-object-<id>"), by id; other elements are left out.
    ///
    /// Range: any view. Cost: O(n). Deterministic.
    public static func elements(of view: UIView) -> [Int: UIAccessibilityElement] {
        var out: [Int: UIAccessibilityElement] = [:]
        for item in view.accessibilityElements ?? [] {
            guard let element = item as? UIAccessibilityElement,
                  let identifier = element.accessibilityIdentifier, identifier.hasPrefix(objectPrefix),
                  let id = Int(identifier.dropFirst(objectPrefix.count)) else { continue }
            out[id] = element
        }
        return out
    }

    /// The names of the container custom actions of `view`, in order.
    ///
    /// Range: any view. Cost: O(n). Deterministic.
    public static func containerNames(of view: UIView) -> [String] {
        var names: [String] = []
        for action in view.accessibilityCustomActions ?? [] { names.append(action.name) }
        return names
    }

    /// Runs the first custom action named `name` of `element` (its handler, when it has one); whether one was found.
    ///
    /// Range: nil element: false. Cost: O(n). Deterministic.
    @discardableResult
    public static func runAction(_ name: String, of element: UIAccessibilityElement?) -> Bool {
        for action in element?.accessibilityCustomActions ?? [] where action.name == name {
            if let handler = action.actionHandler { _ = handler(action) }
            return true
        }
        return false
    }

    /// `"<input debug text>#<modifier raw value>"` of a key, for example `"\"z\"#1048576"` for ⌘Z.
    ///
    /// Range: any input. Cost: O(input length). Deterministic.
    public static func keyName(_ input: String, _ flags: UIKeyModifierFlags) -> String {
        "\(input.debugDescription)#\(flags.rawValue)"
    }

    /// The ``keyName(_:_:)`` of every row of `table`.
    ///
    /// Range: at most `table.count` names (equal rows collapse). Cost: O(n). Deterministic.
    public static func keyNames(_ table: [(String, UIKeyModifierFlags)]) -> Set<String> {
        var out: Set<String> = []
        for (input, flags) in table { out.insert(keyName(input, flags)) }
        return out
    }

    /// The names of the custom actions of `element`, in order; empty for a nil element or one without actions.
    ///
    /// Range: any element. Cost: O(n). Deterministic.
    public static func actionNames(of element: UIAccessibilityElement?) -> [String] {
        var names: [String] = []
        for action in element?.accessibilityCustomActions ?? [] { names.append(action.name) }
        return names
    }

    /// Whether `frame` holds `model` with `tolerance` points of slack on every edge: its left and top edges are at
    /// most `tolerance` right of / below the model's, its right and bottom edges at most `tolerance` short of them.
    ///
    /// Range: finite frames, `tolerance` ≥ 0 points. Cost: O(1). Deterministic.
    public static func frame(_ frame: CGRect, holds model: SceneFrame, tolerance: Double) -> Bool {
        Double(frame.minX) <= model.x + tolerance
            && Double(frame.minY) <= model.y + tolerance
            && Double(frame.maxX) >= model.x + model.width - tolerance
            && Double(frame.maxY) >= model.y + model.height - tolerance
    }

    /// Whether `frame` is at least `target` points wide and high, less `tolerance` points (the touch-target rule).
    ///
    /// Range: finite frames, `target` and `tolerance` ≥ 0 points. Cost: O(1). Deterministic.
    public static func frame(_ frame: CGRect, meetsTouchTarget target: Double, tolerance: Double) -> Bool {
        Double(frame.width) >= target - tolerance && Double(frame.height) >= target - tolerance
    }

    /// The largest absolute difference, in points, between `frame` and `model` over the left edge, the top edge, the
    /// width and the height (`max(max(dx, dy), max(dw, dh))`); 0 for equal frames.
    ///
    /// Range: finite frames; ≥ 0. Cost: O(1). Deterministic.
    public static func frameDeviation(_ frame: CGRect, from model: SceneFrame) -> Double {
        let dx: Double = abs(Double(frame.minX) - model.x)
        let dy: Double = abs(Double(frame.minY) - model.y)
        let dw: Double = abs(Double(frame.width) - model.width)
        let dh: Double = abs(Double(frame.height) - model.height)
        return max(max(dx, dy), max(dw, dh))
    }

    /// Performs `step` on the UIKit `element` as VoiceOver would: `accessibilityIncrement()`,
    /// `accessibilityDecrement()`, `accessibilityActivate()`, or the named custom action (``runAction(_:of:)``);
    /// `.resetView` does nothing (it belongs to the container). Returns whether the named action was found for
    /// `.named`, nil for every other step.
    ///
    /// Range: nil element: nothing happens (`.named` returns false). Cost: O(n) actions. Deterministic.
    @discardableResult
    public static func perform(_ step: ControlAction, on element: UIAccessibilityElement?) -> Bool? {
        switch step {
        case .increment:
            element?.accessibilityIncrement()
            return nil
        case .decrement:
            element?.accessibilityDecrement()
            return nil
        case .activate:
            _ = element?.accessibilityActivate()
            return nil
        case .named(let name):
            return runAction(name, of: element)
        case .resetView:
            return nil
        }
    }

    /// Drives `steps` on control `control` three ways, step by step: on the UIKit object element of `byElement`
    /// (looked up afresh before each step, ``perform(_:on:)``), through `performAccessibility(id:action:)` of
    /// `byEntry`, and through the pure `accessibility(_:control:state:tick:)` of `pure`. Returns the pure outputs in
    /// order and one ``AccessibilityStepTrace`` per step, for the caller to expect on (the views deliver into their
    /// own logs).
    ///
    /// Range: any steps (empty: no outputs). Cost: the drivers' per step plus O(n) elements. Deterministic.
    public static func driveAccessibility<Driver: SceneInteractionDriving>(
        _ steps: [ControlAction], control: Int, byElement: SceneInteractionView<Driver>,
        byEntry: SceneInteractionView<Driver>, pure: inout Driver, state: Driver.State, tick: Int
    ) -> (outputs: [Driver.Output], trace: [AccessibilityStepTrace]) {
        var outputs: [Driver.Output] = []
        var trace: [AccessibilityStepTrace] = []
        for step in steps {
            let element: UIAccessibilityElement? = elements(of: byElement)[control]
            let offered: Bool? = perform(step, on: element)
            byEntry.performAccessibility(id: control, action: step)
            outputs.append(pure.accessibility(step, control: control, state: state, tick: tick))
            trace.append(AccessibilityStepTrace(step: step, elementFound: element != nil, offered: offered))
        }
        return (outputs, trace)
    }

    /// The first key command of `keys` that `bindings` routes to `command` (`SceneKeyCommands.command(of:in:)`),
    /// or nil.
    ///
    /// Range: any keys. Cost: O(n). Deterministic.
    public static func key<Command: Sendable & Equatable>(for command: Command, in keys: [UIKeyCommand],
                                                         bindings: [SceneKeyBinding<Command>]) -> UIKeyCommand? {
        for key in keys where SceneKeyCommands.command(of: key, in: bindings) == command { return key }
        return nil
    }
}

/// One step of ``SceneAccessibilityProbe/driveAccessibility(_:control:byElement:byEntry:pure:state:tick:)``: the
/// step, whether the UIKit element existed before it, and for a `.named` step whether the element offered the action.
///
/// Range: any step. Cost: O(1). Deterministic.
public struct AccessibilityStepTrace: Sendable, Equatable {
    /// The step that was driven.
    public let step: ControlAction
    /// Whether the view had a UIKit object element for the control when the step ran.
    public let elementFound: Bool
    /// For a `.named` step, whether the element offered that custom action; nil for every other step.
    public let offered: Bool?

    /// A trace of `step`. Cost: O(1). Deterministic.
    public init(step: ControlAction, elementFound: Bool, offered: Bool?) {
        self.step = step
        self.elementFound = elementFound
        self.offered = offered
    }
}

extension UIView {
    /// Sets the frame to (0, 0, `viewport.x`, `viewport.y`) points and lays the view out (`layoutIfNeeded()`), as
    /// the input tests place a fresh input view.
    ///
    /// Range: any finite viewport. Cost: one layout pass. Deterministic.
    public func placeForTesting(viewport: Vec2) {
        frame = CGRect(x: 0, y: 0, width: viewport.x, height: viewport.y)
        layoutIfNeeded()
    }
}

extension SceneInteractionView {
    /// Places the view (``UIView/placeForTesting(viewport:)``) and routes every delivered output into a fresh log
    /// (replacing `onOutput`); the caller then hands the view its scene.
    ///
    /// Range: any finite viewport. Cost: one layout pass. Deterministic.
    public func mountForTesting(viewport: Vec2) -> SceneOutputLog<Driver.Output> {
        let log: SceneOutputLog<Driver.Output> = SceneOutputLog<Driver.Output>()
        placeForTesting(viewport: viewport)
        onOutput = { (output: Driver.Output) in
            log.record(output)
        }
        return log
    }
}

extension SceneInteractionDriving {
    /// The `time(now:)` output as `SceneInteractionView.time(now:)` delivers it: nil when `isQuiet(_:before:)`,
    /// judged against the driver as it was before the call, calls it quiet. The driver advances either way.
    ///
    /// Range: any time. Cost: the driver's `time(now:)`. Deterministic.
    public mutating func deliveredTime(now: Double) -> Output? {
        let before: Self = self
        let output: Output = time(now: now)
        return Self.isQuiet(output, before: before) ? nil : output
    }
}
#endif
#endif
