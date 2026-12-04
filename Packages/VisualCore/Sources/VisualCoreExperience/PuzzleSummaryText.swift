// PuzzleSummaryText — R03-G04-10 (T-R03G0410-003, research R2 L4/L5/L6). The spoken summary of a round-three puzzle
// presenter, lifted from Ripple Clockwork's and Prism Symphony's `describe`, which assembled it in the same order:
//
//   "<prefix> Level <n> of <count>, <level id>. "
//   "Watching the kept solution of <level>, <step>. "          (while watching)
//   "<label>: <value>. "                                       (per reading, in order)
//   "Moves <m> of <budget>. Outcome: <outcome>."
//   " <sentence>", " Tutorial: <instruction>", " Hint: <hint>", " <message>"   (each when present)
//
// The prefix is the game's ("Ripple Clockwork.", "Prism Symphony."); the readings are the game's own VoiceOver texts.
// String concatenation only; no clock, no random source.

/// The spoken summary of a puzzle's state (see the file header).
///
/// Cost: O(output length). Deterministic.
public enum PuzzleSummaryText {
    /// The summary of level `levelNumber` of `levelCount` (`levelID`), the watched kept solution `watch` (its level
    /// and "Step p of n"), the `readings` (label and value, in order), `moves` of `budget`, the `outcome` in words and
    /// the optional status `sentence`, `tutorial` instruction, `hint` and last `message`, in the order of the file
    /// header.
    ///
    /// Cost: O(output length). Deterministic.
    public static func compose(prefix: String, levelNumber: Int, levelCount: Int, levelID: String,
                               watch: (level: String, step: String)?, readings: [(label: String, value: String)],
                               moves: Int, budget: Int, outcome: String, sentence: String?, tutorial: String?,
                               hint: String?, message: String?) -> String {
        var text: String = "\(prefix) Level \(levelNumber) of \(levelCount), \(levelID). "
        if let watch { text += "Watching the kept solution of \(watch.level), \(watch.step). " }
        for reading in readings { text += "\(reading.label): \(reading.value). " }
        text += "Moves \(moves) of \(budget). Outcome: \(outcome)."
        if let sentence { text += " " + sentence }
        if let tutorial { text += " Tutorial: " + tutorial }
        if let hint { text += " Hint: " + hint }
        if let message { text += " " + message }
        return text
    }
}
