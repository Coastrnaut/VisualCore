// GuideSentencesTests — feature R03-G05-07 T-R03G0507-032: the shared guide sentences keep their exact wording.
import Testing
import VisualCoreSimulation

@Suite struct GuideSentencesTests {
    /// The two sentences are byte for byte the texts the games showed before the lift.
    @Test func sentencesKeepTheirWording() {
        #expect(GuideSentences.outOfMoves == "Out of moves \u{2014} undo or restart to keep playing")
        #expect(Array(GuideSentences.outOfMoves.utf8).count == 48)
        #expect(GuideSentences.nothingToAcknowledge == "Nothing to acknowledge.")
        #expect(GuideSentences.notEnoughMoves == "Not enough moves left to reach an answer: undo or restart.")
        #expect(GuideSentences.noAnswerInTime == "No answer was found in time: try undo or restart.")
    }

    /// The marks notice keeps the wording of the three games and shows only with clues on over the fallback.
    @Test func marksNoticeKeepsItsWordingAndCondition() {
        #expect(GuideSentences.marksNeedRenderer("Hue") == "Hue marks need the full renderer.")
        #expect(GuideSentences.marksNeedRenderer("Bridge") == "Bridge marks need the full renderer.")
        for on in [false, true] {
            for fallback in [false, true] {
                let notice: String? = GuideSentences.clueNotice("n", cluesOn: on, fallbackActive: fallback)
                #expect(notice == (on && fallback ? "n" : nil))
            }
        }
    }

    /// A count of one takes the noun, any other count the regular or the given plural (T-R03G0907-003).
    @Test func countedPicksNounOrPlural() {
        #expect(GuideSentences.counted(1, "step") == "1 step")
        #expect(GuideSentences.counted(3, "step") == "3 steps")
        #expect(GuideSentences.counted(2, "child", plural: "children") == "2 children")
        #expect(GuideSentences.counted(0, "turn") == "0 turns")
        #expect(GuideSentences.counted(1, "turn", plural: "turnz") == "1 turn")
    }
}
