// GuideSentences — feature R03-G05-07 T-R03G0507-032 (plan: rule 13). The two guide sentences that the rule kernels of
// the round-three puzzle games and the shared stepped controls each held as their own literal, with one owner that
// every Core target can read (VisualCoreSimulation has no UI or scene dependency).

/// The fixed guide sentences shared by every level puzzle (R03-G05-07).
///
/// Range: constant strings. Cost: O(1). Deterministic.
public enum GuideSentences {
    /// The sentence of a level that ran out of moves: "Out of moves — undo or restart to keep playing".
    public static let outOfMoves: String = "Out of moves \u{2014} undo or restart to keep playing"
    /// The answer to an acknowledge with neither an idea card nor a tutorial step waiting: "Nothing to acknowledge.".
    public static let nothingToAcknowledge: String = "Nothing to acknowledge."
}
