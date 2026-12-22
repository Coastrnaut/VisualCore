// GuideSentences — feature R03-G05-07 T-R03G0507-032, 034 and 035 (plan: rule 13). The guide sentences that the rule
// kernels, presenters and clue mappings of the round-three puzzle games and the shared stepped controls each held as
// their own literal, with one owner that every Core and Scene target can read (VisualCoreSimulation has no UI or scene
// dependency).

/// The fixed guide sentences shared by every level puzzle (R03-G05-07).
///
/// Range: constant strings. Cost: O(1). Deterministic.
public enum GuideSentences {
    /// The sentence of a level that ran out of moves: "Out of moves — undo or restart to keep playing".
    public static let outOfMoves: String = "Out of moves \u{2014} undo or restart to keep playing"
    /// The answer to an acknowledge with neither an idea card nor a tutorial step waiting: "Nothing to acknowledge.".
    public static let nothingToAcknowledge: String = "Nothing to acknowledge."
    /// The hint when the moves left cannot reach any answer: "Not enough moves left to reach an answer: undo or
    /// restart." (T-R03G0507-035).
    public static let notEnoughMoves: String = "Not enough moves left to reach an answer: undo or restart."
    /// The hint when the bounded search found no answer in time: "No answer was found in time: try undo or restart."
    /// (T-R03G0507-035).
    public static let noAnswerInTime: String = "No answer was found in time: try undo or restart."

    /// The notice of clue marks the unlit fallback cannot draw (T-R03G0507-034): `subject` + " marks need the full
    /// renderer.", so "Hue marks need the full renderer." for `subject` "Hue".
    ///
    /// Range: any subject; the result ends in the fixed phrase. Cost: O(n) in the subject length. Deterministic.
    public static func marksNeedRenderer(_ subject: String) -> String {
        subject + " marks need the full renderer."
    }

    /// The marks notice a guide panel shows: `text` when clues are on and the unlit fallback is active, else nil
    /// (T-R03G0507-034; `GuideComfort.clueNotice` resolves `cluesOn` from the comfort settings).
    ///
    /// Range: `text` or nil. Cost: O(1). Deterministic.
    public static func clueNotice(_ text: String, cluesOn: Bool, fallbackActive: Bool) -> String? {
        cluesOn && fallbackActive ? text : nil
    }

    /// A count and its noun (R03-G09-07 T-R03G0907-003): "\(count) \(noun)" when `count` is 1, else
    /// "\(count) \(plural ?? noun + "s")", so `counted(3, "step")` is "3 steps" and `counted(2, "child", plural:
    /// "children")` is "2 children". The step count of a level-3 hint that seven puzzle games wrote inline.
    ///
    /// Range: any Int (zero and negative counts take the plural); the result is the count's decimal digits, one space
    /// and the noun or the plural. Cost: O(n) in the result length. Deterministic: pure, no locale.
    public static func counted(_ count: Int, _ noun: String, plural: String? = nil) -> String {
        "\(count) \(count == 1 ? noun : (plural ?? noun + "s"))"
    }
}
