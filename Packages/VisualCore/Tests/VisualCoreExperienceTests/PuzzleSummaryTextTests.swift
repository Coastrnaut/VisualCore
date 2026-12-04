// PuzzleSummaryTextTests — R03-G04-10 (T-R03G0410-003, research R2 L4/L5/L6). The spoken summary that Ripple
// Clockwork's and Prism Symphony's `describe` each assembled by hand, lifted into VisualCoreExperience. Written
// before the code:
// - one exact Ripple sentence (dial and selector readings, a status sentence and a hint) from fixed inputs;
// - one exact Prism sentence (watching, prism and ring readings, every tail part) from fixed inputs;
// - for all 32 combinations of watching, sentence, tutorial, hint and message, `compose` equals a verbatim copy of
//   the presenters' assembly (the reference below: the order "Prefix Level n of N, id. ", watching, readings, moves
//   and outcome, sentence, " Tutorial: ", " Hint: ", message).
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience

@Suite struct PuzzleSummaryTextTests {
    /// The presenters' assembly, copied in order from their `describe` (the reference `compose` must equal).
    static func reference(prefix: String, number: Int, count: Int, levelID: String,
                          watch: (level: String, step: String)?, readings: [(label: String, value: String)],
                          moves: Int, budget: Int, outcome: String, sentence: String?, instruction: String?,
                          hintText: String?, message: String?) -> String {
        var text: String = "\(prefix) Level \(number) of \(count), \(levelID). "
        if let watch { text += "Watching the kept solution of \(watch.level), \(watch.step). " }
        for row in readings { text += "\(row.label): \(row.value). " }
        text += "Moves \(moves) of \(budget). Outcome: \(outcome)."
        if let sentence { text += " " + sentence }
        if let instruction { text += " Tutorial: " + instruction }
        if let hintText { text += " Hint: " + hintText }
        if let message { text += " " + message }
        return text
    }

    @Test func rippleSentence() {
        let text: String = PuzzleSummaryText.compose(
            prefix: "Ripple Clockwork.", levelNumber: 3, levelCount: 100, levelID: "rc-003", watch: nil,
            readings: [(label: "Phase dial 1, circle", value: "phase step 3 of 16"),
                       (label: "Ratio selector 1", value: "ratio 3, position 2 of 4")],
            moves: 2, budget: 6, outcome: "not solved yet", sentence: "Two gears are out of phase.", tutorial: nil,
            hint: "Turn dial 1.", message: nil)
        let expected: String = "Ripple Clockwork. Level 3 of 100, rc-003. Phase dial 1, circle: phase step 3 of 16. "
            + "Ratio selector 1: ratio 3, position 2 of 4. Moves 2 of 6. Outcome: not solved yet. "
            + "Two gears are out of phase. Hint: Turn dial 1."
        #expect(text == expected)
    }

    @Test func prismSentence() {
        let text: String = PuzzleSummaryText.compose(
            prefix: "Prism Symphony.", levelNumber: 1, levelCount: 100, levelID: "ps-001",
            watch: (level: "ps-001", step: "Step 2 of 4"),
            readings: [(label: "Prism 1", value: "transfer +3, voice A to hue 4"),
                       (label: "Ring 1", value: "sound low")],
            moves: 2, budget: 5, outcome: "solved", sentence: "Every voice arrives.", tutorial: "Turn a prism.",
            hint: "Look at ring 1.", message: "Stop watching first.")
        let expected: String = "Prism Symphony. Level 1 of 100, ps-001. Watching the kept solution of ps-001, "
            + "Step 2 of 4. Prism 1: transfer +3, voice A to hue 4. Ring 1: sound low. Moves 2 of 5. Outcome: solved. "
            + "Every voice arrives. Tutorial: Turn a prism. Hint: Look at ring 1. Stop watching first."
        #expect(text == expected)
    }

    @Test func everyCombinationMatchesTheAssembly() {
        let readings: [(label: String, value: String)] = [(label: "Dial 1", value: "step 1 of 4")]
        for mask in 0..<32 {
            let watch: (level: String, step: String)? = mask & 1 != 0 ? (level: "tt-002", step: "Step 1 of 3") : nil
            let sentence: String? = mask & 2 != 0 ? "Close." : nil
            let tutorial: String? = mask & 4 != 0 ? "Turn." : nil
            let hint: String? = mask & 8 != 0 ? "Try dial 1." : nil
            let message: String? = mask & 16 != 0 ? "That level is locked." : nil
            let made: String = PuzzleSummaryText.compose(
                prefix: "Test Game.", levelNumber: 2, levelCount: 20, levelID: "tt-002", watch: watch,
                readings: readings, moves: 1, budget: 4, outcome: "failed", sentence: sentence, tutorial: tutorial,
                hint: hint, message: message)
            let expected: String = Self.reference(
                prefix: "Test Game.", number: 2, count: 20, levelID: "tt-002", watch: watch, readings: readings,
                moves: 1, budget: 4, outcome: "failed", sentence: sentence, instruction: tutorial, hintText: hint,
                message: message)
            #expect(made == expected, "mask \(mask)")
        }
    }

    @Test func noReadings() {
        let text: String = PuzzleSummaryText.compose(
            prefix: "Test Game.", levelNumber: 0, levelCount: 20, levelID: "tt-000", watch: nil, readings: [],
            moves: 0, budget: 0, outcome: "not solved yet", sentence: nil, tutorial: nil, hint: nil, message: nil)
        #expect(text == "Test Game. Level 0 of 20, tt-000. Moves 0 of 0. Outcome: not solved yet.")
    }
}
