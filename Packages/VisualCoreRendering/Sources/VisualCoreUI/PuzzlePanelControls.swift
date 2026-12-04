// PuzzlePanelControls.swift — feature R03-G03-10, task T-R03G0310-029 (FR-R03G0310-012; plan A4). The two SwiftUI
// building blocks of a round-three puzzle's control panel: a row that stacks its controls vertically at the
// accessibility text sizes and lays them out horizontally otherwise (spacing 6), and a bordered button at least 44 by
// 44 points with its own accessibility label, identifier and visible title. Lifted from Harmonic Helix, Ripple
// Clockwork and Prism Symphony, whose panels each held the same two functions word for word (owner ruling of
// 2026-12-03: maximal reuse); every identifier and label stays the game's own.
import SwiftUI

/// A row of panel controls: horizontal with spacing 6, or vertical and leading-aligned with spacing 6 when the
/// Dynamic Type size is an accessibility size, so that large text never truncates a control.
public struct PuzzlePanelRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private let content: Content

    /// A row of `content`.
    public init(@ViewBuilder _ content: () -> Content) {
        self.content = content()
    }

    /// Whether a row stacks its controls vertically at `size`: true exactly for the accessibility sizes.
    ///
    /// Cost: O(1). Deterministic.
    public static func stacks(at size: DynamicTypeSize) -> Bool {
        size.isAccessibilitySize
    }

    /// The row: a vertical or horizontal stack (see ``stacks(at:)``).
    public var body: some View {
        let layout: AnyLayout = Self.stacks(at: typeSize)
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 6))
        return layout { content }
    }
}

/// A bordered panel button: the visible `title` (the label when nil) at least 44 by 44 points, the accessibility
/// label `label` and the accessibility identifier `identifier`.
public struct PuzzlePanelButton: View {
    /// The accessibility label (and the visible text when `title` is nil).
    public let label: String
    /// The accessibility identifier, for example "experience.r03-g03.prism-symphony.ps.commit".
    public let identifier: String
    /// The visible text when it differs from the label, for example "+".
    public let title: String?
    private let action: () -> Void

    /// A button labelled `label`, identified by `identifier`, showing `title` (or the label) and running `action`.
    public init(_ label: String, identifier: String, title: String? = nil, action: @escaping () -> Void) {
        self.label = label
        self.identifier = identifier
        self.title = title
        self.action = action
    }

    /// The text the button shows: `title`, or `label` when it is nil.
    public var shownTitle: String { title ?? label }

    /// The button.
    public var body: some View {
        Button(action: action) {
            Text(shownTitle).frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}
