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
