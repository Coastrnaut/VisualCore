// PuzzleInputHosting — feature R03-G06-10 (T-R03G0610-002, research R2 Q3; contracts/api.md §VisualCoreUI). The
// input-view swap that Prism Symphony, Harmonic Archipelago and Color Alchemy Spires each wrote in `refreshScene`
// when the shown level changed, lifted so Gradient Locksmith and later games share one copy:
//
// - the new view's `onOutput` is set to the caller's delivery closure (the caller captures itself weakly, as before);
// - the view is installed in the `SingleViewHost` in place of the old one; on the old view, if it is of the same
//   type, `onOutput` is cleared first and then its gesture is cancelled (the old view's cancel output belongs to the
//   level left and is not delivered), then it is removed; the first install cancels nothing.
//
// The caller sets its interaction level id before calling, as the games did ("set before the swap"). Every
// `SceneInteractionView` is a `PuzzleInputHosting` (conformance below), so a game's input view subclass needs no code.
// Helix and Ripple Clockwork pass their delivery closure at init and never clear `onOutput`; they keep their own swap
// (research R2: adopting would change their behaviour).
#if os(iOS)
import UIKit

/// A panel input view that hands its outputs to a closure and can cancel the gesture in progress: what
/// ``SingleViewHost/installInput(_:deliver:)`` needs of a game's input view.
///
/// Cost: O(1) per member plus the view's own cancel. Deterministic.
@MainActor
public protocol PuzzleInputHosting: AnyObject {
    /// The output the view delivers (the game's interaction output).
    associatedtype Output
    /// Receives every delivered output, in order; nil drops them.
    var onOutput: ((Output) -> Void)? { get set }
    /// Cancels the gesture in progress; may deliver a cancel output through ``onOutput``.
    func cancelGesture()
}

/// Every scene interaction view (the panel input views of the scene games) hosts puzzle input with its driver's
/// output.
extension SceneInteractionView: PuzzleInputHosting {}

extension SingleViewHost {
    /// Shows `view` as the panel input view: `view.onOutput` becomes `deliver`; the previous view, when it is a
    /// `View`, has its `onOutput` cleared and then its gesture cancelled (so its cancel output is not delivered)
    /// before it is removed. The first install cancels nothing (see ``install(_:cancel:)``).
    ///
    /// Cost: O(1) plus the old view's cancel. Deterministic.
    public func installInput<View: UIView & PuzzleInputHosting>(_ view: View,
                                                                deliver: @escaping (View.Output) -> Void) {
        view.onOutput = deliver
        install(view, cancel: { (old: UIView) in
            guard let old = old as? View else { return }
            // The old view's cancel belongs to the level left: it is not delivered.
            old.onOutput = nil
            old.cancelGesture()
        })
    }
}
#endif
