// HostedUIView.swift — feature R03-G02-10 T-R03G0210-004 (FR-R03G0210-012): a SwiftUI wrapper for a caller-owned
// UIKit view and a container that shows one view at a time. Lifted from Harmonic Helix (`HarmonicHelixHostedView`,
// `HarmonicHelixInputHost`) so a second game does not copy them.
import SwiftUI
import UIKit

/// Shows a UIKit view made by the caller (typically a presenter) inside SwiftUI.
///
/// The caller owns the view and updates it itself; SwiftUI only places it. Cost: O(1).
@MainActor
public struct HostedUIView: UIViewRepresentable {
    /// The view shown; the caller owns it.
    public let view: UIView

    /// Wraps `view` for SwiftUI. Cost: O(1).
    public init(_ view: UIView) {
        self.view = view
    }

    /// Returns the caller's view unchanged. Cost: O(1).
    public func makeUIView(context: Context) -> UIView { view }

    /// Nothing to update: the caller updates its view itself. Cost: O(1).
    public func updateUIView(_ uiView: UIView, context: Context) {}
}

/// A container that shows one view at a time, pinned to its bounds; installing a view replaces the previous one.
///
/// The host itself is not an accessibility element, so VoiceOver reaches the shown view. Cost: O(1) per call.
@MainActor
public final class SingleViewHost: UIView {
    /// The view shown, nil before the first ``install(_:cancel:)``.
    public private(set) var shown: UIView?

    /// An empty, clear host carrying `identifier` as its accessibility identifier. Cost: O(1).
    public init(identifier: String) {
        super.init(frame: .zero)
        isAccessibilityElement = false
        backgroundColor = .clear
        accessibilityIdentifier = identifier
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("SingleViewHost is made in code only")
    }

    /// Shows `view` in place of the previous one, pinned to the bounds with flexible width and height.
    ///
    /// `cancel` runs once on the previous view (for example to cancel its gesture) before it is removed; it is not
    /// called on the first install. Cost: O(1).
    public func install(_ view: UIView, cancel: ((UIView) -> Void)? = nil) {
        if let old = shown {
            cancel?(old)
            old.removeFromSuperview()
        }
        view.frame = bounds
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(view)
        shown = view
    }
}
