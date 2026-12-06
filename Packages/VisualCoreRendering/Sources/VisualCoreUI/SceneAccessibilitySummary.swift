// SceneAccessibilitySummary.swift — feature R03-G06-06 T-R03G0606-050 (agent Y) (CLAUDE.md rule 13). The
// accessibility readings Harmonic Helix's and Ripple Clockwork's input and session tests each kept privately, lifted
// with unchanged text and order:
//   - `text(status:elements:)`: the spoken text a session checkpoint digests — "status: <status label text>" (empty
//     while the label is hidden), then " | <label>: <value>" per element, nil label or value read as empty;
//   - `names(of:)`: the label of every UIKit element of a view, in order (nil as empty), then the names of the
//     container's custom actions (`SceneAccessibilityProbe.containerNames(of:)`);
//   - `objectElements(of:ids:)`: the object elements of `SceneAccessibilityProbe.elements(of:)` in the order of the
//     given ids (the view's `elementIDs`, its model order), so the games' element lists keep their order.
// Test support (rule R5): compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`, never in a Release app.
#if os(iOS)
#if DEBUG || VISUALCORE_AUTOMATION
import UIKit

/// Reads a scene view's accessibility as text and as ordered element lists, the way the input and session tests do
/// (see the file header).
///
/// Cost: O(n) for n elements or actions. Deterministic.
@MainActor
public enum SceneAccessibilitySummary {
    /// The status label's spoken text and every element's label and value:
    /// `"status: <s>"` followed by `" | <label>: <value>"` for each element of `elements`, in order.
    ///
    /// `<s>` is the label's `text` (empty when nil), or empty while the label is hidden; `UILabel.accessibilityLabel`
    /// is not read (it is nil outside VoiceOver). A nil element label or value reads as empty. The text is digested
    /// by the session checkpoints, so its bytes must not change.
    ///
    /// Range: any label and elements; "status: " alone for a hidden label and no element. Cost: O(n). Deterministic.
    public static func text(status label: UILabel, elements: [UIAccessibilityElement]) -> String {
        let status: String = label.isHidden ? "" : (label.text ?? "")
        var text: String = "status: \(status)"
        for element in elements {
            text += " | \(element.accessibilityLabel ?? ""): \(element.accessibilityValue ?? "")"
        }
        return text
    }

    /// The label of every `UIAccessibilityElement` of `view.accessibilityElements`, in order (nil as ""), followed by
    /// ``SceneAccessibilityProbe/containerNames(of:)``; items that are not `UIAccessibilityElement` are skipped.
    ///
    /// Range: any view; empty for a view without elements or actions. Cost: O(n). Deterministic.
    public static func names(of view: UIView) -> [String] {
        var names: [String] = []
        for item in view.accessibilityElements ?? [] {
            guard let element = item as? UIAccessibilityElement else { continue }
            names.append(element.accessibilityLabel ?? "")
        }
        names.append(contentsOf: SceneAccessibilityProbe.containerNames(of: view))
        return names
    }

    /// The object elements of `view` (``SceneAccessibilityProbe/elements(of:)``, identifier "scene-object-<id>") in
    /// the order of `ids`; an id without an element is skipped, a repeated id repeats its element.
    ///
    /// Range: at most `ids.count` elements. Cost: O(n + ids.count). Deterministic.
    public static func objectElements(of view: UIView, ids: [Int]) -> [UIAccessibilityElement] {
        let byID: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: view)
        var out: [UIAccessibilityElement] = []
        out.reserveCapacity(ids.count)
        for id in ids {
            if let element = byID[id] { out.append(element) }
        }
        return out
    }
}
#endif
#endif
