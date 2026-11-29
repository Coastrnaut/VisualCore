// CQReplayUITests — feature 539 (R02-G24-09) T-R02G2409-004 (agent C; FR-R02G2409-002; clarification Q2), modelled
// on feature 529 (`EROReplayUITests`): the replay of Crystal Quarry (R02-G24) inside the one app. After level 1 is won
// with its certified plan (`CQ.winLevelOne`), "Replay best solution" (`replay`, value "level 1", offered when the
// level has a verified stored result) starts the stored trace (the split, the lift and the commit) on a fresh play of
// the level in replay mode (the canvas no longer reports the win); Step (`replay-step`, value
// `CrystalQuarryMirror.replayStepValue`, "step p of n"; the position line `replay-position` has the value "Step p of
// n") is pressed, at most two more times than the trace's length (five presses for level 1's three steps), until the
// step's value reads "step n of n" and the canvas description (`CrystalQuarryPresenter.describe`) says "The slate
// parted and every target gem is exposed."; Stop replay (`replay-stop`, value "3 steps",
// `CrystalQuarryMirror.replayStopValue`) returns to the campaign (`replay.stop`: the replay controls go, the
// `campaign` button reads "selected") and Replay is offered again. Short bounded waits; one test under 90 s apart from
// the automation-session setup of the launch. System accessibility audits wait for the device campaign (owner ruling
// of 2026-11-13).
import XCTest

/// The replay interface test of Crystal Quarry: the stored solution of level 1 stepped to its winning end, then
/// stopped back to the campaign.
final class CQReplayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Replay steps through the stored solution to its winning end and Stop replay returns to the campaign.
    @MainActor
    func testReplayOfTheSolvedLevelEndsWonAndStopReturnsToTheCampaign() {
        let app = CQ.winLevelOne()
        XCTAssertTrue(CQ.control(app, "replay").waitForExistence(timeout: CQ.shortWait), "Replay is offered")
        XCTAssertEqual(CQ.value(app, "replay"), "level 1", "Replay names level 1")
        XCTAssertTrue(CQ.tap(app, "replay"), "Replay is tapped")
        let step = CQ.control(app, "replay-step")
        XCTAssertTrue(step.waitForExistence(timeout: CQ.shortWait), "the replay runs")
        XCTAssertTrue(CQ.waitForDescription(app) { !$0.contains(CQ.won) },
                      "the replay starts on a fresh play: \(CQ.description(app))")

        guard let start = CQ.replayPosition(CQ.value(app, "replay-step")) else {
            XCTFail("Step shows no position: \(CQ.value(app, "replay-step"))")
            return
        }
        let n = start.length
        XCTAssertEqual(start.position, 0, "the replay starts before its first step")
        XCTAssertEqual(n, CQ.levelOneTraceLength, "the stored trace holds the split, the lift and the commit")
        XCTAssertEqual(CQ.value(app, "replay-stop"), n == 1 ? "1 step" : "\(n) steps",
                       "Stop replay names the trace's steps")
        XCTAssertEqual(CQ.value(app, "replay-position"), "Step 0 of \(n)",
                       "the position line starts at the beginning")
        // Step is found and scrolled into view once; each press then taps the same element and waits for its value to
        // move on (re-finding and revealing it on every press costs seconds against the 90 s bound).
        XCTAssertTrue(CQ.shown(app, "replay-step") != nil, "Step is shown")
        // The loop follows the step's own position ("step p of n", the trace's steps applied): a press counts once its
        // value moves on; a press the simulator did not deliver (or whose value moves after the wait) is retried,
        // within n + 2 presses (five for level 1). The canvas description can say the win a moment after the commit
        // step, so it is read only once the trace is played.
        var steps = 0
        var presses = 0
        while presses < n + 2, (CQ.replayPosition(CQ.value(app, "replay-step"))?.position ?? n) < n {
            let before = CQ.value(app, "replay-step")
            step.tap()
            presses += 1
            if CQ.waitForValue(step, timeout: 5, { $0 != before }) { steps += 1 }
        }
        XCTAssertTrue(CQ.waitForDescription(app) { $0.contains(CQ.won) },
                      "the replay ends won: \(CQ.description(app))")
        XCTAssertEqual(steps, n, "the replay is won by exactly its \(n) steps (\(presses) presses)")
        XCTAssertEqual(CQ.value(app, "replay-step"), "step \(n) of \(n)", "the replay played its whole trace")
        XCTAssertEqual(CQ.value(app, "replay-position"), "Step \(n) of \(n)", "the position line reads the end")

        XCTAssertTrue(CQ.tap(app, "replay-stop"), "Stop replay is tapped")
        XCTAssertTrue(waitUntilGone(step, timeout: CQ.shortWait), "the replay has ended")
        XCTAssertTrue(CQ.waitForValue(CQ.control(app, "campaign")) { $0 == "selected" },
                      "Stop replay returns to the campaign (campaign is \(CQ.value(app, "campaign")))")
        XCTAssertTrue(CQ.control(app, "replay").waitForExistence(timeout: CQ.shortWait), "Replay is offered again")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}
