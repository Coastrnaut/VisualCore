// EROReplayUITests — feature 529 (R02-G23-09) T-R02G2309-004 (FR-R02G2309-002; clarification Q2), modelled on feature
// 519 (`MYCReplayUITests`): the replay of Erosion Painter (R02-G23) inside the one app. After level 1 is won with its
// certified plan (`ERO.winLevelOne`), "Replay best solution" (`replay`, value "level 1", offered when the level has a
// verified stored solution) starts the stored trace (the spillway and the run) on a fresh play of the level in replay
// mode (the canvas no longer reports the win); Step (`replay-step`, value `ErosionPainterMirror.replayStepValue`,
// "action k of n"; the position line `replay-position` reads "Replay: action k of n") is pressed, at most two more
// times than the trace's length (four presses for level 1's two actions), until the step's value reads "action n of n"
// and the canvas description (`ErosionPainterPresenter.describe`) says "The target canyon was carved."; Stop replay
// (`replay-stop`, value "2 actions", `ErosionPainterMirror.replayStopValue`) returns to the campaign (`replay.stop`:
// the replay controls go, the `campaign` button reads "selected") and Replay is offered again. Short bounded waits; one
// test under 90 s apart from the automation-session setup of the launch. System accessibility audits wait for the
// device campaign (owner ruling of 2026-11-13).
import XCTest

/// The replay interface test of Erosion Painter: the stored solution of level 1 stepped to its winning end, then
/// stopped back to the campaign.
final class EROReplayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Replay steps through the stored solution to its winning end and Stop replay returns to the campaign.
    @MainActor
    func testReplayOfTheSolvedLevelEndsWonAndStopReturnsToTheCampaign() {
        let app = ERO.winLevelOne()
        XCTAssertEqual(ERO.value(app, "replay"), "level 1", "Replay names level 1")
        XCTAssertTrue(ERO.tap(app, "replay"), "Replay is tapped")
        let step = ERO.control(app, "replay-step")
        XCTAssertTrue(step.waitForExistence(timeout: ERO.shortWait), "the replay runs")
        XCTAssertTrue(ERO.waitForDescription(app) { !$0.contains(ERO.won) },
                      "the replay starts on a fresh play: \(ERO.description(app))")

        guard let start = ERO.replayPosition(ERO.value(app, "replay-step")) else {
            XCTFail("Step shows no position: \(ERO.value(app, "replay-step"))")
            return
        }
        let n = start.length
        XCTAssertEqual(start.position, 0, "the replay starts before its first action")
        XCTAssertEqual(n, ERO.levelOneTraceLength, "the stored trace holds the spillway and the run")
        XCTAssertEqual(ERO.value(app, "replay-stop"), n == 1 ? "1 action" : "\(n) actions",
                       "Stop replay names the trace's actions")
        XCTAssertEqual(ERO.control(app, "replay-position").label, "Replay: action 0 of \(n)",
                       "the position line starts at the beginning")
        // Step is found and scrolled into view once; each press then taps the same element and waits for its value to
        // move on (re-finding and revealing it on every press costs seconds against the 90 s bound).
        XCTAssertTrue(ERO.shown(app, "replay-step") != nil, "Step is shown")
        // The loop follows the step's own position ("action k of n", the replay's actions played): a press counts once
        // its value moves on; a press the simulator did not deliver (or whose value moves after the wait) is retried,
        // within n + 2 presses (four for level 1). The canvas description can say the win a moment after the last
        // action, so it is read only once the trace is played.
        var steps = 0
        var presses = 0
        while presses < n + 2, (ERO.replayPosition(ERO.value(app, "replay-step"))?.position ?? n) < n {
            let before = ERO.value(app, "replay-step")
            step.tap()
            presses += 1
            if ERO.waitForValue(step, timeout: 5, { $0 != before }) { steps += 1 }
        }
        XCTAssertTrue(ERO.waitForDescription(app) { $0.contains(ERO.won) },
                      "the replay ends won: \(ERO.description(app))")
        XCTAssertEqual(steps, n, "the replay is won by exactly its \(n) actions (\(presses) presses)")
        XCTAssertEqual(ERO.value(app, "replay-step"), "action \(n) of \(n)", "the replay played its whole trace")
        XCTAssertEqual(ERO.control(app, "replay-position").label, "Replay: action \(n) of \(n)",
                       "the position line reads the end")

        XCTAssertTrue(ERO.tap(app, "replay-stop"), "Stop replay is tapped")
        XCTAssertTrue(waitUntilGone(step, timeout: ERO.shortWait), "the replay has ended")
        XCTAssertTrue(ERO.waitForValue(ERO.control(app, "campaign")) { $0 == "selected" },
                      "Stop replay returns to the campaign (campaign is \(ERO.value(app, "campaign")))")
        XCTAssertTrue(ERO.control(app, "replay").waitForExistence(timeout: ERO.shortWait), "Replay is offered again")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}
