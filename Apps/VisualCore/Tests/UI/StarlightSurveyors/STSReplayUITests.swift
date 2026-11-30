// STSReplayUITests — feature 549 (R02-G25-09) T-R02G2509-005 (agent C; FR-R02G2509-002, 007, 008; clarification Q2;
// research R2), modelled on feature 539 (`CQReplayUITests`): the replay of Starlight Surveyors (R02-G25) inside the one
// app. After level 1 is won with its certified plan (`STS.winLevelOne`), "Replay best solution" (`replay`, value
// "level 1", offered when the level has a verified stored result) starts the stored trace (the two turns, the zoom,
// the lock and the commit) on a fresh play of the level in replay mode (the canvas no longer reports the win); Step
// (`replay-step`, value `StarlightSurveyorsMirror.replayStepValue`, "step p of n"; the position line `replay-position`
// has the value "Step p of n") is pressed until the step's value reads "step 5 of 5" — exactly five presses that move
// it, a lost tap (the value unchanged) retried within seven presses in all — and the canvas description
// (`StarlightSurveyorsPresenter.describe`) says "Every required star lies inside its lens at every checkpoint."; Stop
// replay (`replay-stop`, value "5 steps", `StarlightSurveyorsMirror.replayStopValue`) returns to the campaign
// (`replay.stop`: the replay controls go, the `campaign` button reads "selected") and Replay is offered again. Short
// bounded waits; one test under 90 s apart from the automation-session setup of the launch. System accessibility audits
// wait for the device campaign (owner ruling of 2026-11-13).
import XCTest

/// The replay interface test of Starlight Surveyors: the stored solution of level 1 stepped to its winning end, then
/// stopped back to the campaign.
final class STSReplayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Replay steps through the stored solution to its winning end and Stop replay returns to the campaign.
    @MainActor
    func testReplayOfTheSolvedLevelEndsWonAndStopReturnsToTheCampaign() {
        let app: XCUIApplication = STS.winLevelOne()
        XCTAssertTrue(STS.control(app, "replay").waitForExistence(timeout: STS.shortWait), "Replay is offered")
        XCTAssertEqual(STS.value(app, "replay"), "level 1", "Replay names level 1")
        XCTAssertTrue(STS.tap(app, "replay"), "Replay is tapped")
        let step: XCUIElement = STS.control(app, "replay-step")
        XCTAssertTrue(step.waitForExistence(timeout: STS.shortWait), "the replay runs")
        XCTAssertTrue(STS.waitForDescription(app) { !$0.contains(STS.won) },
                      "the replay starts on a fresh play: \(STS.description(app))")

        guard let start = STS.replayPosition(STS.value(app, "replay-step")) else {
            XCTFail("Step shows no position: \(STS.value(app, "replay-step"))")
            return
        }
        let n: Int = start.length
        XCTAssertEqual(start.position, 0, "the replay starts before its first step")
        XCTAssertEqual(n, STS.levelOneTraceLength,
                       "the stored trace holds the turns, the zoom, the lock and the commit")
        XCTAssertEqual(STS.value(app, "replay-stop"), n == 1 ? "1 step" : "\(n) steps",
                       "Stop replay names the trace's steps")
        XCTAssertEqual(STS.value(app, "replay-position"), "Step 0 of \(n)",
                       "the position line starts at the beginning")
        // Step is found and scrolled into view once; each press then taps the same element and waits for its value to
        // move on (re-finding and revealing it on every press costs seconds against the 90 s bound).
        XCTAssertTrue(STS.shown(app, "replay-step") != nil, "Step is shown")
        // The loop follows the step's own position ("step p of n", the trace's actions applied): a press counts once
        // its value moves on; a press the simulator did not deliver (or whose value moves after the wait) is retried,
        // within n + 2 presses (seven for level 1). The canvas description can say the win a moment after the commit
        // step, so it is read only once the trace is played.
        var steps: Int = 0
        var presses: Int = 0
        while presses < n + 2, (STS.replayPosition(STS.value(app, "replay-step"))?.position ?? n) < n {
            let before: String = STS.value(app, "replay-step")
            step.tap()
            presses += 1
            if STS.waitForValue(step, timeout: 5, { $0 != before }) { steps += 1 }
        }
        XCTAssertTrue(STS.waitForDescription(app) { $0.contains(STS.won) },
                      "the replay ends won: \(STS.description(app))")
        XCTAssertEqual(steps, n, "the replay is won by exactly its \(n) steps (\(presses) presses)")
        XCTAssertEqual(STS.value(app, "replay-step"), "step \(n) of \(n)", "the replay played its whole trace")
        XCTAssertEqual(STS.value(app, "replay-position"), "Step \(n) of \(n)", "the position line reads the end")

        XCTAssertTrue(STS.tap(app, "replay-stop"), "Stop replay is tapped")
        XCTAssertTrue(waitUntilGone(step, timeout: STS.shortWait), "the replay has ended")
        XCTAssertTrue(STS.waitForValue(STS.control(app, "campaign")) { $0 == "selected" },
                      "Stop replay returns to the campaign (campaign is \(STS.value(app, "campaign")))")
        XCTAssertTrue(STS.control(app, "replay").waitForExistence(timeout: STS.shortWait), "Replay is offered again")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}
