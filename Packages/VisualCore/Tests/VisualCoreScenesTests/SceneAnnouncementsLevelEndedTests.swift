// SceneAnnouncementsLevelEndedTests — feature R03-G06-06 T-R03G0606-005 (agent B; research D8 lift L4; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The shared level-ended text: a failed level
// gives the out-of-moves text, any other ended level the solved text — the rule of the five games' input maps
// (`levelEndedText(_:)`: `.failed` → `outOfMoves`, else `solved`). Fixed inputs only, explicit types (CI type-check
// rule); no randomness, no wall-clock asserts.
import Testing
@testable import VisualCoreScenes

@Suite struct SceneAnnouncementsLevelEndedTests {
    @Test func failedGivesOutOfMovesElseSolved() {
        #expect(SceneAnnouncements.levelEnded(failed: true) == SceneAnnouncements.outOfMoves)
        #expect(SceneAnnouncements.levelEnded(failed: false) == SceneAnnouncements.solved)
    }

    @Test func theTextsAreTheFixedSentences() {
        #expect(SceneAnnouncements.levelEnded(failed: true) == "Out of moves \u{2014} undo or restart to keep playing")
        #expect(SceneAnnouncements.levelEnded(failed: false) == "Solved \u{2014} undo or restart to keep playing")
        #expect(SceneAnnouncements.levelEnded(failed: true) != SceneAnnouncements.levelEnded(failed: false))
    }

    /// The games' copy, rebuilt over a stand-in status: `if case .failed = status { outOfMoves } else { solved }`.
    private enum Status { case playing, solved, failed }

    private static func copy(_ status: Status) -> String {
        if case .failed = status { return SceneAnnouncements.outOfMoves }
        return SceneAnnouncements.solved
    }

    @Test func equalsTheInputMapCopies() {
        let statuses: [Status] = [.playing, .solved, .failed]
        for status in statuses {
            let failed: Bool = status == .failed
            #expect(SceneAnnouncements.levelEnded(failed: failed) == Self.copy(status), "status \(status)")
        }
    }
}
