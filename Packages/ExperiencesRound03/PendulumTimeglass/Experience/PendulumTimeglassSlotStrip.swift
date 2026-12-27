// PendulumTimeglassSlotStrip.swift — feature R03-G19-06, task T-R03G1906-022 (FR-R03G1906-004, 008; SC-003;
// contracts/interaction.md §PendulumTimeglassExperience). The strip of the selected pendulum: the shared
// `PuzzleSlotStrip` with one button per slot of the loop, and below it the pendulum's name with "Earlier" and "Later",
// so that no tick needs a target below 44 points. Both rows stack where `PuzzlePanelRow` does.
//
// It holds no rules: what it shows is `PendulumTimeglassInputMap.strip`, and every press is one command, which the
// caller hands to the input view's `perform(_:)`, so strip, keys and touch share one path. A locked pendulum's slots
// stay pressable, because the refusal is answered with its cue and text.
#if os(iOS)
import PendulumTimeglassScene
import SwiftUI
import VisualCoreUI

/// The strip of the selected pendulum over the shared `PuzzleSlotStrip`, with name, "Earlier" and "Later" below.
///
/// The identifiers are `identifier` for the slots, "<identifier>.slot-<s>" for a slot, and "<identifier>.title",
/// "<identifier>.earlier" and "<identifier>.later". Cost: O(slots) views. Deterministic.
public struct PendulumTimeglassSlotStrip: View {
    private let strip: TimeglassStrip
    private let identifier: String
    private let increaseContrast: Bool
    private let perform: (TimeglassKeyCommand) -> Void

    /// A strip that runs `perform` once per press: `.toggleSlot(s)` for slot s, `.moveTick(-1)` for "Earlier" and
    /// `.moveTick(1)` for "Later". Held slots get a strong outline when `increaseContrast`.
    public init(strip: TimeglassStrip, identifier: String, increaseContrast: Bool,
                perform: @escaping (TimeglassKeyCommand) -> Void) {
        self.strip = strip
        self.identifier = identifier
        self.increaseContrast = increaseContrast
        self.perform = perform
    }

    /// The slots, then the name with the two tick buttons.
    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PuzzleSlotStrip(slots: strip.slots.map(Self.puzzleSlot), identifier: identifier,
                            isOutlined: increaseContrast) { (slot: Int) in
                perform(.toggleSlot(slot))
            }
            PuzzlePanelRow {
                Text(strip.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(identifier + ".title")
                PuzzlePanelButton("Earlier", identifier: identifier + ".earlier") { perform(.moveTick(-1)) }
                    .disabled(!strip.hasEarlier)
                PuzzlePanelButton("Later", identifier: identifier + ".later") { perform(.moveTick(1)) }
                    .disabled(!strip.hasLater)
            }
        }
    }

    /// The button of a slot: its number, "held" or "free", and for assistive technology "Slot s" with "held, next".
    ///
    /// Cost: O(1). Deterministic.
    static func puzzleSlot(_ slot: TimeglassStripSlot) -> PuzzleSlot {
        let state: String = slot.isHeld ? "held" : "free"
        return PuzzleSlot(id: slot.slot, title: "\(slot.slot)", state: state, isOn: slot.isHeld, isMarked: slot.isNext,
                          isFocused: slot.isChosen, label: "Slot \(slot.slot)",
                          value: slot.isNext ? state + ", next" : state)
    }
}
#endif
