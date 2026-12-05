// PuzzleGuideText — feature R03-G05-10 (T-R03G0510-005, research R2 P7, UI part). The guide update that the
// `showGuide` of Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago held word for word, lifted
// with the same order of effects:
//
//   1. the hint button's level (`hintLevel`);
//   2. the note beneath the sentence, only for a game that shows one (Prism Symphony and Harmonic Archipelago set it
//      on every refresh; Helix and Ripple never touch it, so their overload leaves it alone);
//   3. `show(instruction:card:feedback:)` with the feedback "message ?? hint ?? watch ?? status".
//
// The caller still computes the tutorial instruction, the idea card (nil once dismissed), the status sentence and the
// note: those are each game's own rules. A note set before the sentence is announced before it, as before.
// `feedback` is platform-free; the panel update is iOS-only, as `GuidePanelView` is.

/// The guide text of a round-three puzzle: the feedback choice and the guide panel update (see the file header).
///
/// Cost: O(1) plus the panel's `show`. Deterministic.
public enum PuzzleGuideText {
    /// The feedback sentence: the last message, else the hint, else the watching text, else the status sentence (nil
    /// when all are nil; an empty string is kept, and the panel treats it as none).
    ///
    /// Cost: O(1). Deterministic.
    public static func feedback(status: String?, message: String?, hint: String?, watch: String?) -> String? {
        message ?? hint ?? watch ?? status
    }
}

#if os(iOS)
extension PuzzleGuideText {
    /// Updates `guide` for a game without a note (Harmonic Helix, Ripple Clockwork): the hint level, then the
    /// sentence of highest priority among the ``feedback(status:message:hint:watch:)``, `card` and `tutorial`.
    /// The note is left as it is.
    ///
    /// - Parameters:
    ///   - guide: the game's guide panel.
    ///   - tutorial: the tutorial instruction, nil when the tutorial is off or finished.
    ///   - card: the open level's idea card, nil when there is none or it was dismissed.
    ///   - status: the shown state's status sentence (nil or "" when there is nothing to report).
    ///   - message: the last refusal or announcement.
    ///   - hint: the hint sentence shown, if any.
    ///   - watch: the watching text ("Step p of n"), if watching.
    ///   - hintLevel: the hint button's level (the core's ladder level; Helix passes its presenter's own).
    ///
    /// Cost: O(text length). Deterministic.
    @MainActor
    public static func show(on guide: GuidePanelView, tutorial: String?, card: String?, status: String?,
                            message: String?, hint: String?, watch: String?, hintLevel: Int) {
        guide.hintLevel = hintLevel
        guide.show(instruction: tutorial, card: card,
                   feedback: feedback(status: status, message: message, hint: hint, watch: watch))
    }

    /// Updates `guide` for a game with a note (Prism Symphony, Harmonic Archipelago): the hint level, then `note`
    /// (nil hides it; a new one is announced), then the sentence as
    /// ``show(on:tutorial:card:status:message:hint:watch:hintLevel:)`` shows it.
    ///
    /// - Parameters: as ``show(on:tutorial:card:status:message:hint:watch:hintLevel:)``, and `note`: the fixed notice
    ///   beneath the sentence (the game's comfort notice), nil for none.
    ///
    /// Cost: O(text length). Deterministic.
    @MainActor
    public static func show(on guide: GuidePanelView, tutorial: String?, card: String?, status: String?,
                            message: String?, hint: String?, watch: String?, hintLevel: Int, note: String?) {
        guide.hintLevel = hintLevel
        guide.note = note
        guide.show(instruction: tutorial, card: card,
                   feedback: feedback(status: status, message: message, hint: hint, watch: watch))
    }
}
#endif
