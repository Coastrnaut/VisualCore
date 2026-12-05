// GuideSentencesTests — feature R03-G05-07 T-R03G0507-032: the shared guide sentences keep their exact wording.
import Testing
import VisualCoreSimulation

@Suite struct GuideSentencesTests {
    /// The two sentences are byte for byte the texts the games showed before the lift.
    @Test func sentencesKeepTheirWording() {
        #expect(GuideSentences.outOfMoves == "Out of moves \u{2014} undo or restart to keep playing")
        #expect(Array(GuideSentences.outOfMoves.utf8).count == 48)
        #expect(GuideSentences.nothingToAcknowledge == "Nothing to acknowledge.")
    }
}
