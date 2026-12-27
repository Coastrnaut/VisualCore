// PuzzleTimeStrip.swift — feature R03-G19-06, second lift (FR-R03G1906-004; contracts/shared.md §5). A
// `PuzzleSlotStrip` with a name and the buttons "Earlier" and "Later" below it, for the games whose loops run along a
// time axis: no tick then needs a target below 44 points. The rows stack where `PuzzlePanelRow` does. It holds no rules:
// every press calls the caller once. First used by Pendulum Timeglass, then by Time-Lock Labyrinth.
import SwiftUI
import UIKit

/// The slots of a loop, and below them a name with "Earlier" and "Later".
///
/// Identifiers: `identifier` for the slots, "<identifier>.slot-<id>" for a slot, "<identifier>.title",
/// "<identifier>.earlier" and "<identifier>.later". Range: 0 … 8 slots. Cost: O(slots) views. Deterministic.
public struct PuzzleTimeStrip: View {
    private let title: String?
    private let slots: [PuzzleSlot]
    private let hasEarlier: Bool
    private let hasLater: Bool
    private let identifier: String
    private let isOutlined: Bool
    private let toggle: (Int) -> Void
    private let moveTick: (Int) -> Void

    /// A strip that calls `toggle` with a slot's `id` and `moveTick` with −1 for "Earlier" or 1 for "Later", once per
    /// press. A nil `title` shows no name; without `slots` only the row below is shown. A tick button without a
    /// neighbour is disabled. `isOutlined` as in `PuzzleSlotStrip`.
    public init(title: String?, slots: [PuzzleSlot], hasEarlier: Bool, hasLater: Bool, identifier: String,
                isOutlined: Bool, toggle: @escaping (Int) -> Void, moveTick: @escaping (Int) -> Void) {
        self.title = title
        self.slots = slots
        self.hasEarlier = hasEarlier
        self.hasLater = hasLater
        self.identifier = identifier
        self.isOutlined = isOutlined
        self.toggle = toggle
        self.moveTick = moveTick
    }

    /// The slots, then the name with the two tick buttons.
    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !slots.isEmpty {
                PuzzleSlotStrip(slots: slots, identifier: identifier, isOutlined: isOutlined, action: toggle)
            }
            PuzzlePanelRow {
                if let title {
                    Text(title)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier(identifier + ".title")
                }
                PuzzlePanelButton("Earlier", identifier: identifier + ".earlier") { moveTick(-1) }
                    .disabled(!hasEarlier)
                PuzzlePanelButton("Later", identifier: identifier + ".later") { moveTick(1) }
                    .disabled(!hasLater)
            }
        }
    }
}
