// HarmonicHelixLevelListView — feature R03-G01-07 T-R03G0107-017 (agent C) (FR-R03G0107-004; US2 scenario 4; spec
// §Replay, invalid actions, UI and limits; research D10; contracts/guide.md, section "Experience (iOS)"). The UIKit
// level list of Harmonic Helix: it shows a `HelixLevelList` and reports choices; it holds no rules and changes no
// progress.
//
// - Layout: one vertical `UIScrollView` with an optional header ("Every braid threaded" once every level is solved),
//   then 5 band sections ("Band b" headers), each a grid of its 20 levels in square cells. The cell side is the HUD
//   touch target of the current text size (`HUDScale.touchTarget`, 44 pt at the default size, via
//   `SceneTextSize.minimumTarget(for:)`); the columns are as many as fit the width (at least 1). A text-size
//   change lays the list out again.
// - Cells: the level number in the preferred body font (scaled with Dynamic Type) above a state symbol drawn in code
//   with `CAShapeLayer` paths (no image asset, no symbol font): a padlock (locked), an open ring (open) or a filled
//   ring (solved), with a second outer ring for a solved level marked unaided. Each cell is one accessibility element
//   with the entry's `accessibilityLabel` ("Level 23, band 2, solved, unaided"), the button trait and the identifier
//   "hh.level.023".
// - Choices: a tap asks the progress (`HelixProgress.open(_:)`), the single source of the opening rule: success calls
//   `onOpen(id)`; a refusal calls `onRefused(refusal)` with the typed reason (the caller shows and announces
//   `refusal.text`). Nothing is applied here: the caller opens the level and calls `update(_:progress:)`.
// - Scroll position: when the view is first laid out and each time it moves onto a window, the list scrolls (without
//   animation) so the cell of `progress.last` (or level 1 when there is none, or it is not listed) is visible.
//   `update` keeps the scroll position.
//
// Contract deviation: the contract's `init(list:)` and `update(_:)` also take the progress, because the refusal of a
// locked level comes from `HelixProgress.open(_:)` and the scroll target from `HelixProgress.last`, neither of which
// the list carries. The internal entry point `select(_:)` lets simulator tests tap a cell without real touches.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import UIKit
import VisualCoreExperience
import VisualCoreUI

/// The level list of Harmonic Helix: 5 bands of 20 level cells with number, state symbol and accessibility label;
/// taps are reported through `onOpen` or `onRefused` (see the file header).
///
/// Cost: O(levels) per update and per layout. Deterministic: the same list, progress, size and text size give the
/// same layout and the same reports.
@MainActor
public final class HarmonicHelixLevelListView: UIView {
    /// The header text shown once every level is solved (spec, edge case "All 100 levels solved").
    public static let allSolvedHeader: String = "Every braid threaded"

    /// The outer margin and the spacing between cells, in points.
    static let margin: CGFloat = 16
    static let spacing: CGFloat = 8

    /// The list shown (the last `init` or `update`).
    public private(set) var list: HelixLevelList
    /// The progress whose opening rule answers taps and whose `last` level is the scroll target.
    public private(set) var progress: HelixProgress

    /// Called with a level id when an open (or solved) level is tapped; the caller opens it.
    public var onOpen: ((String) -> Void)?
    /// Called with the typed refusal when a locked level is tapped; the caller shows and announces its `text`.
    public var onRefused: ((HelixOpenRefusal) -> Void)?

    /// The scroll view holding every section (internal; tests).
    let scrollView: UIScrollView = UIScrollView()
    /// The header label; hidden unless every level is solved (internal; tests).
    let headerLabel: UILabel = UILabel()
    /// The 5 band header labels (internal; tests).
    private(set) var bandLabels: [UILabel] = []
    /// The level cells in list order, band by band (internal; tests).
    private(set) var cells: [HarmonicHelixLevelCell] = []
    /// True until the next layout scrolls to the scroll target.
    private var pendingScroll: Bool = true

    /// A level list showing `list`, answering taps with `progress`. Cost: O(levels).
    public init(list: HelixLevelList, progress: HelixProgress) {
        self.list = list
        self.progress = progress
        super.init(frame: .zero)
        backgroundColor = .systemBackground
        accessibilityIdentifier = "hh.levels"
        scrollView.alwaysBounceVertical = true
        scrollView.accessibilityIdentifier = "hh.levels.scroll"
        addSubview(scrollView)
        headerLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        headerLabel.adjustsFontForContentSizeCategory = true
        headerLabel.numberOfLines = 0
        headerLabel.textAlignment = .center
        headerLabel.accessibilityTraits = .header
        headerLabel.accessibilityIdentifier = "hh.levels.header"
        scrollView.addSubview(headerLabel)
        apply()
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: HarmonicHelixLevelListView, _: UITraitCollection) in
            view.setNeedsLayout()
        }
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("HarmonicHelixLevelListView is made in code only")
    }

    /// Shows `list` and answers later taps with `progress`; the scroll position is kept. Cells are reused while the
    /// level ids are the same, otherwise rebuilt. Cost: O(levels).
    public func update(_ list: HelixLevelList, progress: HelixProgress) {
        self.list = list
        self.progress = progress
        apply()
    }

    /// The id the list scrolls to on display: `progress.last` when the list carries it, else the first entry's id
    /// (level 1); nil for an empty list. Cost: O(levels).
    var scrollTargetID: String? {
        if let last = progress.last, list.entries.contains(where: { $0.id == last }) { return last }
        return list.entries.first?.id
    }

    /// The cell of level `id`, nil when the list has none (internal; tests). Cost: O(levels).
    func cell(id: String) -> HarmonicHelixLevelCell? {
        cells.first { $0.levelID == id }
    }

    /// Answers a tap on level `id` (internal entry point; tests call it directly): `progress.open(id)` succeeds →
    /// `onOpen(id)`; refused → `onRefused(refusal)` (an id the list does not show is refused as `unknownLevel` by the
    /// progress). Exactly one closure is called. Cost: the progress's open check.
    func select(_ id: String) {
        switch progress.open(id) {
        case .success:
            onOpen?(id)
        case .failure(let refusal):
            onRefused?(refusal)
        }
    }

    /// The accessibility identifier of level number `number`: "hh.level." and the number in 3 digits.
    static func identifier(number: Int) -> String {
        let digits: String = String(max(number, 0))
        return "hh.level." + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    // MARK: Layout

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            pendingScroll = true
            setNeedsLayout()
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.frame = bounds
        let category: UIContentSizeCategory = traitCollection.preferredContentSizeCategory
        let side: CGFloat = CGFloat(SceneTextSize.minimumTarget(for: category))
        let margin: CGFloat = Self.margin, spacing: CGFloat = Self.spacing
        let width: CGFloat = max(bounds.width - 2 * margin, side)
        let columns: Int = max(1, Int((width + spacing) / (side + spacing)))
        var y: CGFloat = margin
        if !headerLabel.isHidden {
            let size: CGSize = headerLabel.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
            headerLabel.frame = CGRect(x: margin, y: y, width: width, height: ceil(size.height))
            y += ceil(size.height) + spacing
        }
        var cellIndex: Int = 0
        for (band, entries) in list.bands.enumerated() where band < bandLabels.count {
            let label: UILabel = bandLabels[band]
            let size: CGSize = label.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
            label.frame = CGRect(x: margin, y: y, width: width, height: ceil(size.height))
            y += ceil(size.height) + spacing
            for (position, _) in entries.enumerated() where cellIndex < cells.count {
                let row: Int = position / columns, column: Int = position % columns
                cells[cellIndex].frame = CGRect(x: margin + CGFloat(column) * (side + spacing),
                                                y: y + CGFloat(row) * (side + spacing), width: side, height: side)
                cellIndex += 1
            }
            let rows: Int = (entries.count + columns - 1) / columns
            y += CGFloat(rows) * (side + spacing) + spacing
        }
        scrollView.contentSize = CGSize(width: bounds.width, height: y + margin)
        if pendingScroll, bounds.width > 0, bounds.height > 0 {
            pendingScroll = false
            if let id = scrollTargetID, let target = cell(id: id) {
                scrollView.scrollRectToVisible(target.frame.insetBy(dx: 0, dy: -margin), animated: false)
            }
        }
    }

    // MARK: Private

    /// Brings the header, band labels and cells in line with `list`: cells are reconfigured while the ids match,
    /// otherwise every cell is rebuilt.
    private func apply() {
        headerLabel.text = Self.allSolvedHeader
        headerLabel.isHidden = !list.allSolved
        let bands: [[HelixLevelEntry]] = list.bands
        while bandLabels.count < bands.count {
            let label: UILabel = UILabel()
            label.font = UIFont.preferredFont(forTextStyle: .subheadline)
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
            label.accessibilityTraits = .header
            label.text = "Band \(bandLabels.count + 1)"
            label.accessibilityIdentifier = "hh.band.\(bandLabels.count + 1)"
            scrollView.addSubview(label)
            bandLabels.append(label)
        }
        while bandLabels.count > bands.count {
            bandLabels.removeLast().removeFromSuperview()
        }
        let entries: [HelixLevelEntry] = bands.flatMap { $0 }
        if cells.map(\.levelID) != entries.map(\.id) {
            for cell in cells { cell.removeFromSuperview() }
            cells = entries.map { (entry: HelixLevelEntry) -> HarmonicHelixLevelCell in
                let cell: HarmonicHelixLevelCell = HarmonicHelixLevelCell(levelID: entry.id)
                cell.addTarget(self, action: #selector(cellTapped(_:)), for: .touchUpInside)
                scrollView.addSubview(cell)
                return cell
            }
        }
        for (cell, entry) in zip(cells, entries) {
            cell.configure(entry)
        }
        setNeedsLayout()
    }

    @objc private func cellTapped(_ sender: HarmonicHelixLevelCell) {
        select(sender.levelID)
    }
}

/// One level cell of `HarmonicHelixLevelListView`: the number and a state symbol drawn with `CAShapeLayer` paths;
/// one accessibility element with the entry's label (see the list's file header).
@MainActor
final class HarmonicHelixLevelCell: UIControl {
    /// The state symbol a cell draws.
    enum Symbol: Equatable {
        /// A padlock.
        case lock
        /// An open (stroked) ring.
        case openRing
        /// A filled ring; `unaided` adds a second, outer ring.
        case filledRing(unaided: Bool)
    }

    /// The level id the cell reports.
    let levelID: String
    /// The symbol drawn now (internal; tests).
    private(set) var symbol: Symbol = .lock
    /// The number label (internal; tests).
    let numberLabel: UILabel = UILabel()
    private let symbolLayer: CAShapeLayer = CAShapeLayer()
    private let markLayer: CAShapeLayer = CAShapeLayer()

    init(levelID: String) {
        self.levelID = levelID
        super.init(frame: .zero)
        layer.cornerRadius = 8
        layer.borderWidth = 1
        numberLabel.font = UIFont.preferredFont(forTextStyle: .body)
        numberLabel.adjustsFontForContentSizeCategory = true
        numberLabel.adjustsFontSizeToFitWidth = true
        numberLabel.minimumScaleFactor = 0.5
        numberLabel.textAlignment = .center
        numberLabel.isAccessibilityElement = false
        addSubview(numberLabel)
        symbolLayer.lineWidth = 1.5
        markLayer.lineWidth = 1
        markLayer.fillColor = UIColor.clear.cgColor
        layer.addSublayer(symbolLayer)
        layer.addSublayer(markLayer)
        isAccessibilityElement = true
        accessibilityTraits = .button
        let traits: [UITrait] = [UITraitUserInterfaceStyle.self]
        registerForTraitChanges(traits) { (cell: HarmonicHelixLevelCell, _: UITraitCollection) in
            cell.updateColors()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("HarmonicHelixLevelCell is made in code only")
    }

    /// Shows `entry`: number, symbol, label, identifier and colours. Cost: O(1).
    func configure(_ entry: HelixLevelEntry) {
        numberLabel.text = String(entry.number)
        accessibilityLabel = entry.accessibilityLabel
        accessibilityIdentifier = HarmonicHelixLevelListView.identifier(number: entry.number)
        switch entry.state {
        case .locked:
            symbol = .lock
        case .open:
            symbol = .openRing
        case .solved:
            symbol = .filledRing(unaided: entry.unaided)
        }
        updateColors()
        setNeedsLayout()
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side: CGFloat = min(bounds.width, bounds.height)
        numberLabel.frame = CGRect(x: 2, y: 2, width: bounds.width - 4, height: bounds.height * 0.55 - 2)
        let mark: CGFloat = side * 0.28
        let centre: CGPoint = CGPoint(x: bounds.midX, y: bounds.height * 0.55 + mark * 0.55)
        let paths: (symbol: UIBezierPath, mark: UIBezierPath?) = Self.paths(symbol, centre: centre, size: mark)
        symbolLayer.frame = bounds
        markLayer.frame = bounds
        symbolLayer.path = paths.symbol.cgPath
        markLayer.path = paths.mark?.cgPath
        updateColors()
    }

    /// The symbol path (and the unaided mark, if any) of `symbol` centred at `centre` with diameter `size`: a
    /// padlock is a body rectangle under a half-ring shackle; rings are circles. Cost: O(1). Deterministic.
    static func paths(_ symbol: Symbol, centre: CGPoint,
                      size: CGFloat) -> (symbol: UIBezierPath, mark: UIBezierPath?) {
        let radius: CGFloat = size / 2
        switch symbol {
        case .lock:
            let path: UIBezierPath = UIBezierPath(roundedRect: CGRect(x: centre.x - radius, y: centre.y - radius * 0.1,
                                                                     width: size, height: radius * 1.1),
                                                  cornerRadius: radius * 0.2)
            let shackle: UIBezierPath = UIBezierPath(arcCenter: CGPoint(x: centre.x, y: centre.y - radius * 0.1),
                                                     radius: radius * 0.6, startAngle: .pi, endAngle: 0,
                                                     clockwise: true)
            path.append(shackle)
            return (path, nil)
        case .openRing:
            return (UIBezierPath(arcCenter: centre, radius: radius * 0.8, startAngle: 0, endAngle: 2 * .pi,
                                 clockwise: true), nil)
        case .filledRing(let unaided):
            let ring: UIBezierPath = UIBezierPath(arcCenter: centre, radius: radius * 0.8, startAngle: 0,
                                                  endAngle: 2 * .pi, clockwise: true)
            let mark: UIBezierPath? = unaided
                ? UIBezierPath(arcCenter: centre, radius: radius * 1.15, startAngle: 0, endAngle: 2 * .pi,
                               clockwise: true)
                : nil
            return (ring, mark)
        }
    }

    /// Colours from the system palette (light and dark): locked cells are secondary, others primary; only a
    /// solved ring and the padlock's body are filled.
    func updateColors() {
        let locked: Bool = symbol == .lock
        let ink: UIColor = locked ? .secondaryLabel : .label
        numberLabel.textColor = ink
        layer.borderColor = (locked ? UIColor.separator : UIColor.label).resolvedColor(with: traitCollection).cgColor
        let resolved: CGColor = ink.resolvedColor(with: traitCollection).cgColor
        symbolLayer.strokeColor = resolved
        markLayer.strokeColor = resolved
        switch symbol {
        case .lock:
            symbolLayer.fillColor = UIColor.clear.cgColor
        case .openRing:
            symbolLayer.fillColor = UIColor.clear.cgColor
        case .filledRing:
            symbolLayer.fillColor = resolved
        }
    }
}
#endif
