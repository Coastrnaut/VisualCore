// MYCReplayUITests — feature 519 (R02-G22-09) T-R02G2209-004, modelled on feature 509 (`BGReplayUITests`): the replay
// of Mycelium Architect (R02-G22) inside the one app. After level 1 is won with its certified plan (`MYC.winLevelOne`),
// "Replay best solution" (`replay`, value "level 1", offered when the level has a verified stored solution) starts the
// stored trace (the seed and the run) on a fresh play of the level in replay mode (the canvas no longer reports the
// win); Step (`replay-step`, value `MyceliumArchitectMirror.replayStepValue`, "step k of n"; the position line
// `replay-position` reads "Replay: step k of n") is pressed, at most two more times than the trace's length (four
// presses for level 1's two steps), until the step's value reads "step n of n" and the canvas description
// (`MyceliumArchitectPresenter.describe`) says "Every terminal was reached and opened."; Stop (`replay-stop`, value "2
// steps", `MyceliumArchitectMirror.replayStopValue`) returns to the campaign (`replay.stop`: the replay controls go,
// the `campaign` button reads "selected") and Replay is offered again. Short bounded waits; one test under 90 s apart
// from the automation-session setup of the launch. System accessibility audits wait for the device campaign (owner
// ruling of 2026-11-13).
import XCTest

/// The replay interface test of Mycelium Architect: the stored solution of level 1 stepped to its winning end, then
/// stopped back to the campaign.
final class MYCReplayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Replay steps through the stored solution to its winning end and Stop returns to the campaign.
    @MainActor
    func testReplayOfTheSolvedLevelEndsWonAndStopReturnsToTheCampaign() {
        let app = MYC.winLevelOne()
        XCTAssertEqual(MYC.value(app, "replay"), "level 1", "Replay names level 1")
        XCTAssertTrue(MYC.tap(app, "replay"), "Replay is tapped")
        let step = MYC.control(app, "replay-step")
        XCTAssertTrue(step.waitForExistence(timeout: MYC.shortWait), "the replay runs")
        XCTAssertTrue(MYC.waitForDescription(app) { !$0.contains(MYC.won) },
                      "the replay starts on a fresh play: \(MYC.description(app))")

        guard let start = MYC.replayPosition(MYC.value(app, "replay-step")) else {
            XCTFail("Step shows no position: \(MYC.value(app, "replay-step"))")
            return
        }
        let n = start.length
        XCTAssertEqual(start.position, 0, "the replay starts before its first step")
        XCTAssertEqual(n, MYC.levelOneTraceLength, "the stored trace holds the seed and the run")
        XCTAssertEqual(MYC.value(app, "replay-stop"), n == 1 ? "1 step" : "\(n) steps",
                       "Stop names the trace's steps")
        XCTAssertEqual(MYC.control(app, "replay-position").label, "Replay: step 0 of \(n)",
                       "the position line starts at the beginning")
        // Step is found and scrolled into view once; each press then taps the same element and waits for its value to
        // move on (re-finding and revealing it on every press costs seconds against the 90 s bound).
        XCTAssertTrue(MYC.shown(app, "replay-step") != nil, "Step is shown")
        // The loop follows the step's own position ("step k of n", the replay's steps played): a press counts once its
        // value moves on; a press the simulator did not deliver (or whose value moves after the wait) is retried,
        // within n + 2 presses (four for level 1). The canvas description can say the win a moment after the last
        // step, so it is read only once the trace is played.
        var steps = 0
        var presses = 0
        while presses < n + 2, (MYC.replayPosition(MYC.value(app, "replay-step"))?.position ?? n) < n {
            let before = MYC.value(app, "replay-step")
            step.tap()
            presses += 1
            if MYC.waitForValue(step, timeout: 5, { $0 != before }) { steps += 1 }
        }
        XCTAssertTrue(MYC.waitForDescription(app) { $0.contains(MYC.won) },
                      "the replay ends won: \(MYC.description(app))")
        XCTAssertEqual(steps, n, "the replay is won by exactly its \(n) steps (\(presses) presses)")
        XCTAssertEqual(MYC.value(app, "replay-step"), "step \(n) of \(n)", "the replay played its whole trace")
        XCTAssertEqual(MYC.control(app, "replay-position").label, "Replay: step \(n) of \(n)",
                       "the position line reads the end")

        XCTAssertTrue(MYC.tap(app, "replay-stop"), "Stop is tapped")
        XCTAssertTrue(waitUntilGone(step, timeout: MYC.shortWait), "the replay has ended")
        XCTAssertTrue(MYC.waitForValue(MYC.control(app, "campaign")) { $0 == "selected" },
                      "Stop returns to the campaign (campaign is \(MYC.value(app, "campaign")))")
        XCTAssertTrue(MYC.control(app, "replay").waitForExistence(timeout: MYC.shortWait), "Replay is offered again")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}
