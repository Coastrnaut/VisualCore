// GuidePanelView — feature R03-G02-07 T-R03G0207-024 (agent J; research "Implement amendments" item 1, owner reuse
// ruling; contracts/guide.md §iOS), moved without behaviour change from Harmonic Helix's `HarmonicHelixGuideView`
// (R03-G01-07 T-R03G0107-017, agent C). The UIKit guide panel of any puzzle game: one wrapping sentence (the tutorial
// instruction, an idea card or the feedback sentence), an acknowledge button and a hint button. It holds no rules:
// the caller computes the texts (its tutorial and feedback) and handles the buttons through `onAcknowledge` and
// `onHint`. Helix (`HarmonicHelixGuideView`) and Ripple Clockwork (`RippleClockworkGuideView`) are typealiases of it.
//
// - Priority (`show(instruction:card:feedback:)`): a non-empty feedback sentence wins (it answers the player's last
//   action), else a non-empty idea card, else a non-empty instruction; with none the label is hidden. An empty string
//   counts as none (a game's "still playing" feedback sentence is "").
// - Announcements: each newly shown sentence (different from the one shown before) is announced once through
//   `announcer`, which posts `UIAccessibility.Notification.announcement` unless a test replaces it; the same sentence
//   shown again is not repeated. `announce(_:)` announces any non-empty text directly (for example a refusal that is
//   shown again).
// - Dynamic Type: the label (numberOfLines 0) and the button titles use preferred fonts that follow the text size;
//   both buttons are at least the HUD touch target (`HUDScale.touchTarget`, 44 pt at the default size, via
//   `SceneTextSize.minimumTarget(for:)`) in each direction, updated when the text size changes.
// - The hint button reads "Hint"; its accessibility value is the hint level shown (`hintLevel`: "None", or
//   "Level n of 3", 3 = `HintLadder.maximumLevel`).
// - Identifiers: the prefix is the init argument: the panel "<prefix>.guide", the label "<prefix>.guide.text", the
//   buttons "<prefix>.guide.acknowledge" and "<prefix>.guide.hint".
//
// - Note (R03-G03-07 T-R03G0307-007; research D3 of that feature): an optional second wrapping line beneath the
//   sentence, `note`, for a fixed notice such as "Hue marks need the full renderer." It is independent of `show`, which
//   never changes it; a new non-nil note (different from the one shown) is announced once; nil hides it. Identifier
//   "<prefix>.guide.note". While the note stays nil the panel is exactly as before.
//
// Contract additions (kept from R03-G01-07): `announcer`, `hintLevel` and the read-only `shownText`; the contract's
// members are unchanged. `acknowledge()` and `requestHint()` let simulator tests press the buttons without touches.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreSimulation

/// A guide panel: the instruction, idea card or feedback sentence, an acknowledge button and a hint button; new
/// sentences are announced (see the file header).
///
/// Cost: O(text length) per `show`. Deterministic: the same calls give the same text, buttons and announcements.
@MainActor
public final class GuidePanelView: UIView {
    /// The acknowledge button's title: "Got it".
    public static let acknowledgeTitle: String = "Got it"
    /// The hint button's title: "Hint".
    public static let hintTitle: String = "Hint"
    /// The highest hint level: `HintLadder.maximumLevel` (3).
    public static let maximumHintLevel: Int = HintLadder.maximumLevel

    /// The prefix of every accessibility identifier of the panel (see the file header).
    public let identifierPrefix: String

    /// Called when the acknowledge button is pressed (the caller sends the tutorial's acknowledge event or marks the
    /// idea card seen, or reports "Nothing to acknowledge.").
    public var onAcknowledge: (() -> Void)?
    /// Called when the hint button is pressed (the caller raises the hint level and shows the hint sentence).
    public var onHint: (() -> Void)?
    /// Receives every announcement; posts `UIAccessibility.Notification.announcement` by default. Tests replace it
    /// to capture announcements.
    public var announcer: @MainActor (String) -> Void

    /// The sentence shown now, nil when the label is hidden.
    public private(set) var shownText: String?

    /// The hint level shown (0 none … ``maximumHintLevel``), the hint button's accessibility value. Values outside
    /// that range are clamped.
    public var hintLevel: Int = 0 {
        didSet {
            hintLevel = min(max(hintLevel, 0), Self.maximumHintLevel)
            hintButton.accessibilityValue = Self.hintValue(hintLevel)
        }
    }

    /// The sentence label (read by tests).
    public let label: UILabel = UILabel()
    /// The note label beneath the sentence (read by tests); hidden while ``note`` is nil.
    public let noteLabel: UILabel = UILabel()

    /// A fixed notice shown beneath the sentence, nil for none (hidden). Setting a non-empty value different from the
    /// current one shows and announces it once; "" counts as nil. `show(instruction:card:feedback:)` never changes it.
    /// Cost: O(text length). Deterministic.
    public var note: String? {
        get { shownNote }
        set {
            let text: String? = (newValue?.isEmpty ?? true) ? nil : newValue
            let changed: Bool = text != shownNote
            shownNote = text
            noteLabel.text = text
            noteLabel.isHidden = text == nil
            if changed, let text {
                announce(text)
            }
        }
    }

    private var shownNote: String?
    /// The acknowledge button (read by tests).
    public let acknowledgeButton: UIButton = UIButton(type: .system)
    /// The hint button (read by tests).
    public let hintButton: UIButton = UIButton(type: .system)

    private let stack: UIStackView = UIStackView()
    private let buttons: UIStackView = UIStackView()
    private var sizeConstraints: [NSLayoutConstraint] = []

    /// An empty guide panel (no sentence, hint level 0) that announces through the system; its accessibility
    /// identifiers start with `identifierPrefix` (a game's short prefix, e.g. "hh"). Cost: O(1).
    public init(identifierPrefix: String) {
        self.identifierPrefix = identifierPrefix
        announcer = { (text: String) in
            UIAccessibility.post(notification: .announcement, argument: text)
        }
        super.init(frame: .zero)
        accessibilityIdentifier = identifierPrefix + ".guide"
        label.numberOfLines = 0
        label.font = UIFont.preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.isHidden = true
        label.accessibilityIdentifier = identifierPrefix + ".guide.text"
        noteLabel.numberOfLines = 0
        noteLabel.font = UIFont.preferredFont(forTextStyle: .footnote)
        noteLabel.adjustsFontForContentSizeCategory = true
        noteLabel.textColor = .secondaryLabel
        noteLabel.isHidden = true
        noteLabel.accessibilityIdentifier = identifierPrefix + ".guide.note"
        configure(acknowledgeButton, title: Self.acknowledgeTitle, identifier: identifierPrefix + ".guide.acknowledge",
                  action: #selector(acknowledgeTapped))
        configure(hintButton, title: Self.hintTitle, identifier: identifierPrefix + ".guide.hint",
                  action: #selector(hintTapped))
        hintButton.accessibilityValue = Self.hintValue(0)

        buttons.axis = .horizontal
        buttons.spacing = 12
        buttons.alignment = .center
        buttons.addArrangedSubview(acknowledgeButton)
        buttons.addArrangedSubview(hintButton)
        stack.axis = .vertical
        stack.spacing = 8
        stack.alignment = .leading
        stack.addArrangedSubview(label)
        stack.addArrangedSubview(noteLabel)
        stack.addArrangedSubview(buttons)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: layoutMarginsGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: layoutMarginsGuide.bottomAnchor),
            label.widthAnchor.constraint(equalTo: stack.widthAnchor),
            noteLabel.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
        updateTargetSize()
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: GuidePanelView, _: UITraitCollection) in
            view.updateTargetSize()
        }
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("GuidePanelView is made in code only")
    }

    /// Shows the sentence of highest priority: `feedback`, else `card`, else `instruction` (nil and "" count as
    /// none); with none the label is hidden. A sentence different from the one shown before is announced once.
    /// Cost: O(text length).
    public func show(instruction: String?, card: String?, feedback: String?) {
        let text: String? = Self.chosen(instruction: instruction, card: card, feedback: feedback)
        let changed: Bool = text != shownText
        shownText = text
        label.text = text
        label.isHidden = text == nil
        if changed, let text {
            announce(text)
        }
    }

    /// Announces `text` through `announcer`; an empty text is ignored. Cost: O(1).
    public func announce(_ text: String) {
        guard !text.isEmpty else { return }
        announcer(text)
    }

    /// The sentence `show` displays: the first non-empty of `feedback`, `card`, `instruction`, else nil. Cost: O(1).
    /// Deterministic.
    public static func chosen(instruction: String?, card: String?, feedback: String?) -> String? {
        for candidate in [feedback, card, instruction] {
            if let candidate, !candidate.isEmpty { return candidate }
        }
        return nil
    }

    /// The hint button's accessibility value for hint level `level`: "None" for 0 (or less), else "Level n of 3"
    /// with n capped at ``maximumHintLevel``. Cost: O(1). Deterministic.
    public static func hintValue(_ level: Int) -> String {
        level <= 0 ? "None" : "Level \(min(level, maximumHintLevel)) of \(maximumHintLevel)"
    }

    /// Presses the acknowledge button (the button's action calls it; tests call it directly). Cost: O(1).
    public func acknowledge() {
        onAcknowledge?()
    }

    /// Presses the hint button (the button's action calls it; tests call it directly). Cost: O(1).
    public func requestHint() {
        onHint?()
    }

    // MARK: Private

    private func configure(_ button: UIButton, title: String, identifier: String, action: Selector) {
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.preferredFont(forTextStyle: .body)
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.titleLabel?.numberOfLines = 0
        button.accessibilityIdentifier = identifier
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    /// Sets both buttons' minimum width and height to the HUD touch target of the current text size.
    private func updateTargetSize() {
        let target: CGFloat = CGFloat(SceneTextSize.minimumTarget(for: traitCollection.preferredContentSizeCategory))
        NSLayoutConstraint.deactivate(sizeConstraints)
        sizeConstraints = [acknowledgeButton, hintButton].flatMap { (button: UIButton) -> [NSLayoutConstraint] in
            [button.widthAnchor.constraint(greaterThanOrEqualToConstant: target),
             button.heightAnchor.constraint(greaterThanOrEqualToConstant: target)]
        }
        NSLayoutConstraint.activate(sizeConstraints)
    }

    @objc private func acknowledgeTapped() {
        acknowledge()
    }

    @objc private func hintTapped() {
        requestHint()
    }
}
#endif
