// PhaseGardenLoopStrip.swift — feature R03-G21-06, task T-R03G2106-014 (agent H) (FR-R03G2106-004, 008; SC-003;
// contracts/interaction.md §PhaseGardenExperience, §Content of the rows). The button rows of Phase Garden: the shared
// `PuzzleSlotStrip` with one button per slot of the loop, and below it the shared `PuzzleTimeStrip` with "Calm" and one
// button per flower for the chosen slot and with "Earlier" and "Later", so that neither a slot nor a tick needs a
// target below 44 points.
//
// It holds no rules: what it shows is `PhaseGardenInputMap.strip`, copied field by field, and every press is one
// command, which the caller hands to the input view's `perform(_:)`, so rows, keys and touch share one path. Every wind
// stays pressable, also on a locked slot, because the refusal is answered with its cue and text.
#if os(iOS)
import PhaseGardenScene
import SwiftUI
import VisualCoreUI

/// The slot row, a `PuzzleSlotStrip`, over the wind row with "Earlier" and "Later", a `PuzzleTimeStrip` without title.
///
/// With no slot chosen the wind row is empty and the tick buttons stay. At accessibility text sizes everything stands
/// in one column. The identifiers are "<identifier>.slots" and "<identifier>.winds"; the shared pieces add ".slot-<id>"
/// for a button and, behind the name of the wind row, ".earlier" and ".later". Range: 2 … 8 slots, 3 … 5 winds. Cost:
/// O(slots + winds) views. Deterministic.
public struct PhaseGardenLoopStrip: View {
    /// The points between the rows, as inside `PuzzleTimeStrip`.
    static let spacing: CGFloat = 6

    private let strip: BloomLoopStrip
    private let identifier: String
    private let increaseContrast: Bool
    private let perform: (BloomKeyCommand) -> Void

    /// Rows that run `perform` once per press: `.selectSlot(s)` for slot s, `.setWind(w)` for wind w, `.moveTick(-1)`
    /// for "Earlier" and `.moveTick(1)` for "Later". Set buttons get a strong outline when `increaseContrast`.
    ///
    /// Range: any strip of `PhaseGardenInputMap.strip`. Cost: O(1). Deterministic.
    public init(strip: BloomLoopStrip, identifier: String, increaseContrast: Bool,
                perform: @escaping (BloomKeyCommand) -> Void) {
        self.strip = strip
        self.identifier = identifier
        self.increaseContrast = increaseContrast
        self.perform = perform
    }

    /// The slots, then the winds with the two tick buttons.
    public var body: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            PuzzleSlotStrip(slots: strip.slots.map(Self.puzzleSlot), identifier: identifier + ".slots",
                            isOutlined: increaseContrast) { (slot: Int) in perform(.selectSlot(slot)) }
            PuzzleTimeStrip(title: nil, slots: (strip.winds ?? []).map(Self.puzzleSlot), hasEarlier: strip.hasEarlier,
                            hasLater: strip.hasLater, identifier: identifier + ".winds", isOutlined: increaseContrast,
                            toggle: { (wind: Int) in perform(.setWind(wind)) },
                            moveTick: { (steps: Int) in perform(.moveTick(steps)) })
        }
    }

    /// The shared button of `button`, field by field.
    ///
    /// Range: any button. Cost: O(1). Deterministic.
    static func puzzleSlot(_ button: BloomStripButton) -> PuzzleSlot {
        PuzzleSlot(id: button.id, title: button.title, state: button.state, isOn: button.isOn,
                   isMarked: button.isMarked, isFocused: button.isFocused, label: button.label, value: button.value,
                   symbols: button.symbols)
    }
}
#endif
