// TimeLockLabyrinthSlotStrip — feature R03-G20-06 T-R03G2006-014 (agent H) (FR-R03G2006-004, 008; SC-R03G2006-003;
// contract specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §TimeLockLabyrinthExperience). The
// strip of the selected gate: the shared `PuzzleTimeStrip` with one button per slot of the loop, and below it the
// gate's name with "Earlier" and "Later", so that no tick needs a target below 44 points. Without a selected gate the
// two tick buttons stay alone.
//
// It holds no rules: what it shows is `TimeLockLabyrinthInputMap.strip`, and every press is one command, which the
// caller hands to the input view's `perform(_:)`, so strip, keys and touch share one path. A locked gate's slots stay
// pressable, because the refusal is answered with its cue and text.
#if os(iOS)
import SwiftUI
import TimeLockLabyrinthScene
import VisualCoreUI

/// The strip of the selected gate over the shared `PuzzleTimeStrip`, with name, "Earlier" and "Later" below; without a
/// gate the tick buttons.
///
/// The identifiers are `identifier` for the slots, "<identifier>.slot-<s>" for a slot, and "<identifier>.title",
/// "<identifier>.earlier" and "<identifier>.later". Range: 0 or 2 … 8 slots. Cost: O(slots) views. Deterministic. Main
/// actor.
public struct TimeLockLabyrinthSlotStrip: View {
    private let strip: LabyrinthStrip
    private let identifier: String
    private let increaseContrast: Bool
    private let perform: (LabyrinthKeyCommand) -> Void

    /// A strip that runs `perform` once per press: `.toggleSlot(s)` for slot s, `.moveTick(-1)` for "Earlier" and
    /// `.moveTick(1)` for "Later". Open slots get a strong outline when `increaseContrast`.
    ///
    /// Range: any strip of the input map. Cost: O(1). Deterministic; nothing runs before a press.
    public init(strip: LabyrinthStrip, identifier: String, increaseContrast: Bool,
                perform: @escaping (LabyrinthKeyCommand) -> Void) {
        self.strip = strip
        self.identifier = identifier
        self.increaseContrast = increaseContrast
        self.perform = perform
    }

    /// The slots, then the name with the two tick buttons.
    ///
    /// Range: see the type. Cost: O(slots) views. Deterministic. Main actor.
    public var body: some View {
        PuzzleTimeStrip(title: strip.title, slots: strip.slots.map(Self.puzzleSlot), hasEarlier: strip.hasEarlier,
                        hasLater: strip.hasLater, identifier: identifier, isOutlined: increaseContrast,
                        toggle: { (slot: Int) in perform(.toggleSlot(slot)) },
                        moveTick: { (steps: Int) in perform(.moveTick(steps)) })
    }

    /// The button of a slot: its number, "open" with the tall filled bar or "closed" with the low outline, and for
    /// assistive technology "Slot s" with "open, next".
    ///
    /// Range: any slot of a strip. Cost: O(1). Deterministic.
    static func puzzleSlot(_ slot: LabyrinthStripSlot) -> PuzzleSlot {
        let state: String = slot.isOpen ? "open" : "closed"
        return PuzzleSlot(id: slot.slot, title: "\(slot.slot)", state: state, isOn: slot.isOpen, isMarked: slot.isNext,
                          isFocused: slot.isChosen, label: "Slot \(slot.slot)",
                          value: slot.isNext ? state + ", next" : state)
    }
}
#endif
