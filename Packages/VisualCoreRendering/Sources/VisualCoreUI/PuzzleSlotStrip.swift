// PuzzleSlotStrip.swift — feature R03-G19-06, task T-R03G1906-010 (FR-R03G1906-004; contracts/shared.md §3; rulings R5
// and R7). The slots of a loop as a strip of buttons, shared by the round-three games whose loops have 2 to 8 slots.
// `PuzzlePanelRow` with `PuzzlePanelButton` cannot hold eight of them: 394 points against the 366 that
// `PuzzlePanelScaffold` leaves on a 390-point window. So the cells here touch, eight need 352 points, and the space
// between two buttons is drawn inside them: the visible shape is inset by 2 points, the touch area is the whole cell.
//
// A set slot shows a tall filled bar and a clear one a low outline, the slot that acts next a small triangle above its
// number, the chosen slot a frame. No state is told by colour alone. Every text is the game's own; the symbols beside
// the number are decorative and hidden from accessibility.
import SwiftUI
import UIKit

/// One slot of a loop as a button shows it; every text is the game's own.
///
/// Range: `id` is the caller's slot index and must be unique in a strip. Cost: O(1). Deterministic.
public struct PuzzleSlot: Equatable, Sendable, Identifiable {
    /// The slot index.
    public let id: Int
    /// The number shown, "0".
    public let title: String
    /// The word shown, "held" or "free".
    public let state: String
    /// Whether the slot is set (drawn as a tall filled bar; a clear one as a low outline).
    public let isOn: Bool
    /// Whether the slot acts next (drawn as a small triangle above the number).
    public let isMarked: Bool
    /// Whether the slot is the chosen one (drawn as a frame, and "selected" for VoiceOver).
    public let isFocused: Bool
    /// The accessibility label, "Slot 0".
    public let label: String
    /// The accessibility value, "held, next".
    public let value: String
    /// Names of system symbols drawn beside the number, in order; empty for none. An unknown name draws nothing. They
    /// are decorative: `label` and `value` carry the words.
    public let symbols: [String]

    /// A slot with the given texts and marks.
    public init(id: Int, title: String, state: String, isOn: Bool, isMarked: Bool, isFocused: Bool, label: String,
                value: String, symbols: [String] = []) {
        self.id = id
        self.title = title
        self.state = state
        self.isOn = isOn
        self.isMarked = isMarked
        self.isFocused = isFocused
        self.label = label
        self.value = value
        self.symbols = symbols
    }
}

/// Equal square cells side by side without gaps, in as few rows as the width allows.
///
/// Range: any count of subviews. Cost: O(subviews). Deterministic.
public struct PuzzleSlotGrid: Layout {
    /// The smallest cell edge in points, the smallest touch target.
    static let smallestCell: CGFloat = 44
    /// How far a row may exceed the width in points, so that a rounded width does not break a row that fits.
    static let slack: CGFloat = 0.01

    /// The cell edge in points, at least 44.
    public let cell: CGFloat

    /// A grid of cells of `cell` points, raised to 44.
    public init(cell: CGFloat) {
        self.cell = cell > Self.smallestCell ? cell : Self.smallestCell
    }

    /// The columns of `count` cells in `width`: all of them when they fit, else rows of nearly equal length.
    ///
    /// Range: at least 1, also for no cells and for a width below one cell. Cost: O(1). Deterministic.
    public static func columns(count: Int, width: CGFloat, cell: CGFloat) -> Int {
        guard count > 1, cell > 0 else { return 1 }
        let room: CGFloat = (width + slack) / cell
        if room >= CGFloat(count) { return count }
        guard room >= 1 else { return 1 }
        let most: Int = Int(room)
        let rows: Int = (count + most - 1) / most
        return (count + rows - 1) / rows
    }

    /// The size of the grid for the proposed width.
    ///
    /// Range: whole cells; no proposed width gives one row. Cost: O(1). Deterministic.
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let columns: Int = Self.columns(count: subviews.count, width: proposal.width ?? .infinity, cell: cell)
        let rows: Int = (subviews.count + columns - 1) / columns
        return CGSize(width: CGFloat(columns) * cell, height: CGFloat(rows) * cell)
    }

    /// Places the cells row by row.
    ///
    /// Range: from the top leading corner of `bounds`. Cost: O(subviews). Deterministic.
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns: Int = Self.columns(count: subviews.count, width: bounds.width, cell: cell)
        let size: ProposedViewSize = ProposedViewSize(width: cell, height: cell)
        for (index, subview) in subviews.enumerated() {
            let x: CGFloat = bounds.minX + CGFloat(index % columns) * cell
            let y: CGFloat = bounds.minY + CGFloat(index / columns) * cell
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: size)
        }
    }
}

/// One button per slot of a loop, each at least 44 by 44 points.
///
/// The buttons stand in a ``PuzzleSlotGrid``, or in one column of full width where ``PuzzlePanelRow`` stacks too, so
/// that large text is not cut. Cost: O(slots) views.
public struct PuzzleSlotStrip: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var cell: CGFloat = PuzzleSlotGrid.smallestCell

    /// The slots in order.
    public let slots: [PuzzleSlot]
    /// The accessibility identifier; a button's is "<identifier>.slot-<id>".
    public let identifier: String
    /// Whether set slots get a strong outline (Increase Contrast).
    public let isOutlined: Bool
    private let action: (Int) -> Void

    /// A strip that runs `action` with the slot index once per press.
    public init(slots: [PuzzleSlot], identifier: String, isOutlined: Bool = false, action: @escaping (Int) -> Void) {
        self.slots = slots
        self.identifier = identifier
        self.isOutlined = isOutlined
        self.action = action
    }

    /// The strip.
    public var body: some View {
        let stacks: Bool = PuzzlePanelRow<EmptyView>.stacks(at: typeSize)
        let grid: PuzzleSlotGrid = PuzzleSlotGrid(cell: cell)
        let layout: AnyLayout = Self.arrangement(stacks: stacks, grid: grid)
        layout {
            ForEach(slots) { slot in
                button(slot, edge: grid.cell, stacks: stacks)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    /// One column without gaps when `stacks`, else `grid`.
    static func arrangement(stacks: Bool, grid: PuzzleSlotGrid) -> AnyLayout {
        stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(grid)
    }

    /// The button of `slot`, `edge` points square, or at least that high and as wide as the column when `stacks`.
    func button(_ slot: PuzzleSlot, edge: CGFloat, stacks: Bool) -> PuzzleSlotButton {
        PuzzleSlotButton(slot: slot, identifier: "\(identifier).slot-\(slot.id)", edge: edge, stacks: stacks,
                         isOutlined: isOutlined, action: action)
    }
}

/// The button of one slot: the whole cell takes the touch, the visible shape is inset by 2 points.
struct PuzzleSlotButton: View {
    let slot: PuzzleSlot
    let identifier: String
    let edge: CGFloat
    let stacks: Bool
    let isOutlined: Bool
    let action: (Int) -> Void

    var body: some View {
        Button(action: press) {
            PuzzleSlotFace(slot: slot, isOutlined: isOutlined)
                .padding(2)
                .frame(width: stacks ? nil : edge, height: stacks ? nil : edge)
                .frame(minWidth: edge, maxWidth: stacks ? .infinity : edge, minHeight: edge)
                .fixedSize(horizontal: false, vertical: stacks)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(slot.label)
        .accessibilityValue(slot.value)
        .accessibilityAddTraits(slot.isFocused ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    /// Runs the action once with the slot index.
    func press() {
        action(slot.id)
    }
}

/// What a slot shows: the bar at the leading edge, then the mark, the number with its symbols and the word.
struct PuzzleSlotFace: View {
    @ScaledMetric(relativeTo: .caption) private var unit: CGFloat = 1
    let slot: PuzzleSlot
    let isOutlined: Bool

    var body: some View {
        HStack(spacing: 2) {
            bar
            VStack(spacing: 0) {
                Image(systemName: "arrowtriangle.down.fill")
                    .resizable()
                    .frame(width: 7 * unit, height: 5 * unit)
                    .opacity(slot.isMarked ? 1 : 0)
                    .accessibilityHidden(true)
                HStack(spacing: 1) {
                    Text(slot.title).font(.caption.bold()).layoutPriority(1)
                    symbols
                }
                Text(slot.state).font(.caption2)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(Color.primary)
        .padding(3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.primary.opacity(0.08), in: frame)
        .overlay {
            if slot.isFocused { frame.strokeBorder(Color.primary, lineWidth: 2) }
        }
    }

    /// The shape of the button and of the frame of the chosen slot.
    private var frame: RoundedRectangle { RoundedRectangle(cornerRadius: 6) }

    /// Tall and filled for a set slot, with a strong outline when asked for; low and hollow for a clear one.
    @ViewBuilder private var bar: some View {
        let shape: RoundedRectangle = RoundedRectangle(cornerRadius: 2)
        if slot.isOn {
            shape.fill(AccessibleColors.accent)
                .overlay { if isOutlined { shape.strokeBorder(Color.primary, lineWidth: 2) } }
                .frame(width: 6 * unit)
                .frame(maxHeight: .infinity)
        } else {
            shape.strokeBorder(Color.primary, lineWidth: 1)
                .frame(width: 6 * unit, height: 6 * unit)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }

    /// The known symbols in order, each at most as high as the number and narrower when the cell is full.
    private var symbols: some View {
        let known: [String] = Self.known(slot.symbols)
        return ForEach(known.indices, id: \.self) { index in
            Image(systemName: known[index])
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 11 * unit, maxHeight: 11 * unit)
        }
        .accessibilityHidden(true)
    }

    /// The names of `names` that are system symbols, in order; an unknown name is left out.
    ///
    /// Cost: one lookup per name. Deterministic.
    static func known(_ names: [String]) -> [String] {
        names.filter { UIImage(systemName: $0) != nil }
    }
}
